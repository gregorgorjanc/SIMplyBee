# Extra prototype validation, excluded from package builds with dev/.
# Run: Rscript dev/validate_colonyVar_calibration.R
library(testthat)
devtools::load_all()
source("dev/colonyVar_calibration.R")

result <- runCalibration("sum", "shared")
SP <- result$SP
apiary <- result$apiary

# Independent prediction directly from QTL genotypes and effects, including
# doubled-haploid drones/fathers, instead of trusting cached gv values.
checkQtlValues <- function(pop, SP) {
  if (is.null(pop) || pop@nInd == 0L) {
    return(invisible(NULL))
  }
  for (i in seq_len(SP$nTraits)) {
    genotypes <- AlphaSimR::pullQtlGeno(pop, trait = i, simParam = SP)
    predicted <- as.numeric((genotypes - 1) %*% SP$traits[[i]]@addEff) +
      SP$traits[[i]]@intercept
    expect_equal(as.numeric(pop@gv[, i]), predicted, tolerance = 1e-10)
  }
  if (length(pop@misc$fathers)) {
    for (father in pop@misc$fathers) {
      checkQtlValues(father, SP)
    }
  }
}

test_that("every retained caste and nested father uses the calibrated QTL", {
  checkQtlValues(result$basePop, SP)
  for (colony in apiary@colonies) {
    for (caste in c("queen", "workers", "drones", "virginQueens")) {
      checkQtlValues(slot(colony, caste), SP)
    }
  }
})

test_that("refresh preserves genomes, IDs and residuals and clears EBVs", {
  SP <- unserialize(serialize(result$SP, NULL))
  colony <- addVirginQueens(apiary@colonies[[1]], nInd = 3, simParamBee = SP)
  colony@virginQueens@ebv <- matrix(1, nrow = 3, ncol = 2)
  # Change the actual model once more to ensure this is not an identity test.
  SP$rescaleTraits(
    mean = c(10, 10 / 60),
    var = result$calibratedVar * 0.49,
    varEnv = rep(0, 2),
    varGxE = rep(1e-6, 2)
  )
  updated <- refreshBees(colony, SP)
  for (caste in c("queen", "workers", "drones", "virginQueens")) {
    old <- slot(colony, caste)
    new <- slot(updated, caste)
    expect_identical(new@geno, old@geno)
    expect_identical(new@id, old@id)
    expect_identical(new@mother, old@mother)
    expect_identical(new@father, old@father)
    expect_equal(new@pheno - new@gv, old@pheno - old@gv, tolerance = 1e-10)
    expect_equal(ncol(new@ebv), 0L)
    checkQtlValues(new, SP)
  }
  expect_null(refreshBees(NULL, SP))
  expect_error(refreshBees(1, SP), "Expected Pop")
})

test_that("fresh offspring inherit rescaled effects, not just refreshed caches", {
  # Restore separate full state for each arm; use the same meioses.
  snapshot <- serialize(result, NULL)
  scaled <- unserialize(snapshot)
  original <- unserialize(snapshot)
  original$SP$rescaleTraits(
    mean = c(10, 10 / 60),
    var = result$initialVar,
    varEnv = rep(0, 2),
    varGxE = rep(1e-6, 2)
  )
  parentOriginal <- refreshBees(original$apiary@colonies[[1]], original$SP)
  parentScaled <- refreshBees(scaled$apiary@colonies[[1]], scaled$SP)
  set.seed(701)
  offspringOriginal <- createWorkers(
    parentOriginal,
    nInd = 100,
    simParamBee = original$SP
  )
  set.seed(701)
  offspringScaled <- createWorkers(
    parentScaled,
    nInd = 100,
    simParamBee = scaled$SP
  )
  offspringOriginal <- offspringOriginal$workers
  offspringScaled <- offspringScaled$workers
  expect_identical(offspringOriginal@geno, offspringScaled@geno)
  factor <- result$effectFactor
  traitMean <- c(10, 10 / 60)
  for (i in 1:2) {
    expect_equal(
      as.numeric(offspringScaled@gv[, i]),
      traitMean[i] +
        factor[i] *
          (as.numeric(offspringOriginal@gv[, i]) - traitMean[i]),
      tolerance = 1e-10
    )
  }
})
