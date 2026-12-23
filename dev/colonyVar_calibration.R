# Prototype, deliberately not a public API. Run from the package root with:
# Rscript dev/colonyVar_calibration.R
# Additive queen/worker traits; fixed colony size; var() throughout.

# resetPop clears phenotypes and EBVs. Preserve the realised environmental
# deviations, but deliberately leave EBVs cleared. Refresh nested mating drones
# as well as every caste; other live populations must be refreshed separately.
refreshBees <- function(x, SP) {
  if (is.null(x)) {
    return(x)
  }
  if (is(x, "MultiColony")) {
    x@colonies <- lapply(x@colonies, refreshBees, SP = SP)
  } else if (is(x, "Colony")) {
    for (caste in c("queen", "workers", "drones", "virginQueens")) {
      slot(x, caste) <- refreshBees(slot(x, caste), SP)
    }
  } else if (is(x, "Pop")) {
    residual <- x@pheno - x@gv
    if (x@nInd > 0L) {
      x <- AlphaSimR::resetPop(x, simParam = SP)
      x@pheno <- x@gv + residual
    }
    if (length(x@misc$fathers)) {
      x@misc$fathers <- lapply(x@misc$fathers, refreshBees, SP = SP)
    }
  } else {
    stop("Expected Pop, Colony, MultiColony, or NULL")
  }
  x
}

colonyComponents <- function(x, workersFUN, SP) {
  # Bind SP explicitly: calcColonyValue does not forward it to FUN.
  gvMap <- function(x, ...) mapCasteToColonyGv(x, simParamBee = SP, ...)
  phenoMap <- function(x, ...) mapCasteToColonyPheno(x, simParamBee = SP, ...)
  aggregate <- if (workersFUN == "sum") colSums else colMeans
  q <- as.numeric(calcColonyGv(
    x,
    FUN = gvMap,
    simParamBee = SP,
    queenTrait = 1,
    workersTrait = NULL
  ))
  w <- as.numeric(calcColonyGv(
    x,
    FUN = gvMap,
    simParamBee = SP,
    queenTrait = NULL,
    workersTrait = 2,
    workersFUN = aggregate
  ))
  p <- as.numeric(calcColonyPheno(
    x,
    FUN = phenoMap,
    simParamBee = SP,
    queenTrait = 1,
    workersTrait = 2,
    workersFUN = aggregate
  ))
  c(
    queen = var(q),
    workers = var(w),
    covariance = cov(q, w),
    correlation = cor(q, w),
    colony = var(q + w),
    environment = var(p - q - w),
    phenotype = var(p)
  )
}

# Each queen mates to six distinct drones, three from each of two DPQs.
# The DPQs are either shared across colonies or distinct for every colony.
makeReference <- function(basePop, SP, design, nColonies = 40L) {
  packages <- lapply(seq_len(nColonies), function(i) {
    dpq <- if (design == "shared") {
      nColonies + 1:2
    } else {
      nColonies + 2L * (i - 1L) + 1:2
    }
    createDrones(basePop[dpq], nInd = 3, simParamBee = SP)
  })
  apiary <- createMultiColony(basePop[seq_len(nColonies)], simParamBee = SP)
  apiary <- cross(apiary, drones = packages, simParamBee = SP)
  buildUp(apiary, nWorkers = 60, nDrones = 2, simParamBee = SP)
}

runCalibration <- function(
  workersFUN = "sum",
  design = "shared",
  seed = 49L,
  mode = "total"
) {
  stopifnot(
    workersFUN %in% c("sum", "mean"),
    design %in% c("shared", "distinct"),
    mode %in% c("total", "components")
  )
  set.seed(seed)
  founderGenomes <- quickHaplo(nInd = 120, nChr = 4, segSites = 200)
  SP <- SimParamBee$new(
    founderGenomes,
    nWorkers = 60,
    nFathers = 6,
    csdChr = NULL
  )
  SP$nThreads <- 1L
  target <- mapColonyToIndVar(
    varAQueen = 1,
    varAWorkerGroup = 1,
    corAQueenWorkerGroup = -0.3,
    varEQueen = 1.5,
    varEWorkerGroup = 1.5,
    corEQueenWorkerGroup = 0,
    nW = 60,
    nF = 6,
    nDPQ = 2,
    workersFUN = workersFUN
  )
  individualVar <- c(target$varAQueen, target$varAWorker)
  traitMean <- c(10, if (workersFUN == "sum") 10 / 60 else 10)
  SP$addTraitA(
    100,
    mean = traitMean,
    var = individualVar,
    corA = matrix(c(1, target$corAQueenWorker, target$corAQueenWorker, 1), 2),
    name = c("queenTrait", "workersTrait")
  )
  SP$setVarE(varE = c(target$varEQueen, target$varEWorker))
  initialArgs <- target[names(formals(mapIndToColonyVar))]
  initialArgs$corEQueenWorker <- 0 # within-bee correlation is a separate assumption
  initialPrediction <- do.call(mapIndToColonyVar, initialArgs)
  basePop <- createVirginQueens(founderGenomes, simParamBee = SP)
  # Serialisation saves counters, caste registry, QTL, and pedigree together.
  # rm(apiary) alone would not reset the mutable SimParamBee object.
  checkpoint <- serialize(
    list(SP = SP, basePop = basePop, rng = .Random.seed),
    NULL
  )
  apiary <- makeReference(basePop, SP, design)
  before <- colonyComponents(apiary, workersFUN, SP)
  desired <- c(
    queen = target$varAQueen,
    workers = target$varAWorkerGroup,
    covariance = target$covAQueenWorkerGroup,
    correlation = target$corAQueenWorkerGroup,
    colony = target$varAColony,
    environment = target$varEColony,
    phenotype = target$varAColony + target$varEColony
  )
  observed <- if (mode == "total") {
    rep(before["colony"], 2)
  } else {
    before[c("queen", "workers")]
  }
  wanted <- if (mode == "total") {
    rep(desired["colony"], 2)
  } else {
    desired[c("queen", "workers")]
  }
  stopifnot(all(is.finite(observed)), all(observed > 0))
  varianceFactor <- unname(wanted / observed)
  calibratedVar <- individualVar * varianceFactor
  SP$rescaleTraits(
    mean = traitMean,
    var = calibratedVar,
    varEnv = rep(0, 2),
    varGxE = rep(1e-6, 2)
  )
  retained <- refreshBees(apiary, SP)
  refreshedBase <- refreshBees(basePop, SP)
  after <- colonyComponents(retained, workersFUN, SP)
  # Means on the founder scale are preserved; fixed group sizes therefore
  # make the intercept shift constant across colonies.
  stopifnot(isTRUE(all.equal(before["environment"], after["environment"])))
  stopifnot(identical(
    apiary@colonies[[1]]@workers@geno,
    retained@colonies[[1]]@workers@geno
  ))
  if (mode == "total") {
    stopifnot(abs(after["colony"] - desired["colony"]) < 1e-10)
  } else {
    stopifnot(
      max(abs(after[c("queen", "workers")] - desired[c("queen", "workers")])) <
        1e-10
    )
  }
  stopifnot(abs(after["correlation"] - before["correlation"]) < 1e-10)

  # Restart from the SAME base population and replay the same random draws.
  saved <- unserialize(checkpoint)
  replaySP <- saved$SP
  replaySP$rescaleTraits(
    mean = traitMean,
    var = calibratedVar,
    varEnv = rep(0, 2),
    varGxE = rep(1e-6, 2)
  )
  replayBase <- refreshBees(saved$basePop, replaySP)
  assign(".Random.seed", saved$rng, envir = .GlobalEnv)
  replay <- makeReference(replayBase, replaySP, design)
  replayValues <- colonyComponents(replay, workersFUN, replaySP)
  stopifnot(isTRUE(all.equal(after, replayValues, tolerance = 1e-10)))
  stopifnot(identical(
    retained@colonies[[1]]@workers@geno,
    replay@colonies[[1]]@workers@geno
  ))

  # Independent offspring sampling, still from the same founder genomes/QTL.
  # This is a transfer diagnostic, NOT an exact-target assertion.
  saved <- unserialize(checkpoint)
  freshSP <- saved$SP
  freshSP$rescaleTraits(
    mean = traitMean,
    var = calibratedVar,
    varEnv = rep(0, 2),
    varGxE = rep(1e-6, 2)
  )
  freshBase <- refreshBees(saved$basePop, freshSP)
  set.seed(seed + 10000L)
  fresh <- makeReference(freshBase, freshSP, design)
  freshValues <- colonyComponents(fresh, workersFUN, freshSP)

  # Mapping the calibrated individual parameters is now a marginal prediction;
  # it need not equal the exact target in this particular reference apiary.
  calibratedArgs <- initialArgs
  calibratedArgs$varAQueen <- calibratedVar[1]
  calibratedArgs$varAWorker <- calibratedVar[2]
  calibratedPrediction <- do.call(mapIndToColonyVar, calibratedArgs)
  list(
    results = rbind(
      target = desired,
      before = before,
      retained = after,
      replay = replayValues,
      fresh = freshValues
    ),
    varianceFactor = varianceFactor,
    effectFactor = sqrt(varianceFactor),
    initialVar = individualVar,
    calibratedVar = calibratedVar,
    initialPrediction = initialPrediction,
    calibratedPrediction = calibratedPrediction,
    SP = SP,
    basePop = refreshedBase,
    apiary = retained
  )
}

if (sys.nframe() == 0L) {
  devtools::load_all()
  rows <- list()
  for (design in c("shared", "distinct")) {
    for (aggregation in c("sum", "mean")) {
      for (mode in c("total", "components")) {
        result <- runCalibration(aggregation, design, mode = mode)
        cat("\n", design, aggregation, mode, "\n")
        print(signif(result$results, 6))
        cat("Individual variances before/after:\n")
        print(rbind(before = result$initialVar, after = result$calibratedVar))
        rows[[length(rows) + 1L]] <- data.frame(
          design,
          aggregation,
          mode,
          stage = rownames(result$results),
          result$results,
          row.names = NULL
        )
      }
    }
  }
  write.csv(
    do.call(rbind, rows),
    "dev/colonyVar_calibration_results.csv",
    row.names = FALSE
  )
}
