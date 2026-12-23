# Run from the SIMplyBee_wt_review_634 package root in a fresh R session:
# devtools::load_all(".")
# source("dev/variance_ind_col_testing.R")
# load_all() uses the current mappings rather than an older installed package.
library(SIMplyBee)
library(tidyr)
library(ggplot2)
library(dplyr)

# Test the function through reps

# First - set individual components and see how they translate into colony-level values
# Realised and computed (mapIndToColony) colony-values
nRep <- 20
variances0 <- data.frame()

for (rep in 1:nRep) {
  for (fun in c("mean", "sum")) {
    print(paste(fun, ", rep ", rep))

    founderGenomes <- quickHaplo(nInd = 20, nChr = 16, segSites = 1000)
    SP <- SimParamBee$new(founderGenomes)
    SP$nWorkers <- 100
    SP$nFathers <- 15
    nQtlPerChr <- 100

    mean <- c(0, 0)
    if (fun == "mean") {
      varA <- c(1, 1)
      varE <- c(3, 3)
    } else if (fun == "sum") {
      varA <- c(1, 1 / SP$nWorkers)
      varE <- c(3, 3 / SP$nWorkers)
    }

    corA <- matrix(data = c(1.0, -0.5, -0.5, 1.0), nrow = 2, byrow = TRUE)
    SP$addTraitA(
      nQtlPerChr = nQtlPerChr,
      mean = mean,
      var = varA,
      corA = corA,
      name = c("queenTrait", "workersTrait")
    )

    corE <- matrix(data = c(1.0, 0.3, 0.3, 1.0), nrow = 2, byrow = TRUE)
    SP$setVarE(varE = varE, corE = corE)
    basePop <- createVirginQueens(founderGenomes, n = 20)
    head(basePop@gv)
    head(basePop@pheno)
    drones <- createDrones(x = basePop[1:5], nInd = 3)
    colony <- createColony(x = basePop[6])
    colony <- cross(x = colony, drones = drones, checkCross = "warning")
    colony <- addWorkers(x = colony, nInd = 50)
    colony <- buildUp(colony)
    apiary <- createMultiColony(basePop[7:20])
    drones <- createDrones(basePop[1:5], nInd = 100)
    apiary <- cross(
      x = apiary,
      drones = drones,
      crossPlan = "create",
      checkCross = "warning"
    )
    apiary <- buildUp(apiary)
    colonyGv <- calcColonyGv(apiary)

    # Get the real number of fathers and DPQs
    nW <- round(mean(nWorkers(apiary)), 0)
    nF <- round(mean(nFathers(apiary)), 0)
    nDPQ <- round(
      mean(sapply(getFathers(apiary), function(x) length(unique(x@mother)))),
      0
    )

    if (fun == "mean") {
      workersFUN <- colMeans
    } else if (fun == "sum") {
      workersFUN <- colSums
    }

    # When the function to summarise worker effects is SUM
    calcVar <- mapIndToColonyVar(
      varAQueen = varA[1],
      varAWorker = varA[2],
      corAQueenWorker = corA[1, 2],
      varEQueen = varE[1],
      varEWorker = varE[2],
      corEQueenWorker = corE[1, 2],
      nW = nW,
      nF = nF,
      nDPQ = nDPQ,
      workersFUN = fun
    )

    real_A_q <- calcColonyGv(
      apiary,
      FUN = mapCasteToColonyGv,
      queenTrait = 1,
      workersTrait = NULL
    )
    real_A_wbar <- calcColonyGv(
      apiary,
      FUN = mapCasteToColonyGv,
      queenTrait = NULL,
      workersTrait = 2,
      workersFUN = workersFUN
    )
    real_P_wbar <- calcColonyPheno(
      apiary,
      FUN = mapCasteToColonyPheno,
      queenTrait = NULL,
      workersTrait = 2,
      workersFUN = workersFUN
    )
    real_E_wbar <- real_P_wbar - real_A_wbar
    real_varEWorkerGroup <- popVar(real_E_wbar)
    real_covAQueenWorkerGroup <- popVar(cbind(real_A_q, real_A_wbar))[1, 2]
    real_corAQueenWorkerGroup <- cor(real_A_q, real_A_wbar)

    real_varAWorkerGroup <- popVar(real_A_wbar)

    real_A_c <- calcColonyGv(
      apiary,
      FUN = mapCasteToColonyGv,
      workersFUN = workersFUN
    )
    real_varAColony <- popVar(real_A_c)
    real_P_c <- calcColonyPheno(
      apiary,
      FUN = mapCasteToColonyPheno,
      workersFUN = workersFUN
    )
    real_E_c <- real_P_c - real_A_c
    real_varEColony <- popVar(real_E_c)

    variances0 <- rbind(
      variances0,
      data.frame(
        rep = rep,

        calc_var_wbar = calcVar$varAWorkerGroup,
        calc_var_c = calcVar$varAColony,
        real_var_wbar = real_varAWorkerGroup[1, 1],
        real_var_c = real_varAColony[1, 1],

        component = "A",
        fun = fun
      )
    )

    variances0 <- rbind(
      variances0,
      data.frame(
        rep = rep,

        calc_var_wbar = calcVar$varEWorkerGroup,
        calc_var_c = calcVar$varEColony,
        real_var_wbar = real_varEWorkerGroup[1, 1],
        real_var_c = real_varEColony[1, 1],

        component = "E",
        fun = fun
      )
    )
  }
}

variances0Long <- pivot_longer(
  variances0,
  cols = c("calc_var_wbar", "calc_var_c", "real_var_c", "real_var_wbar"),
  names_to = "VarType",
  values_to = "Var"
)
meanRealVar <- variances0Long %>%
  group_by(fun, component, VarType) %>%
  summarise(meanVar = mean(Var))

variances0Long %>%
  dplyr::mutate(rep = as.factor(rep)) %>%
  dplyr::mutate(
    VarType = factor(
      VarType,
      levels = c(
        "calc_var_wbar",
        "calc_var_c",
        "real_var_wbar",
        "real_var_c",
        "real_varP_c"
      )
    )
  ) %>%
  ggplot(aes(x = rep, y = Var, color = VarType)) +
  geom_point(size = 3, aes(colour = VarType)) +
  geom_hline(
    data = meanRealVar,
    aes(yintercept = meanVar, colour = VarType),
    linewidth = 3
  ) +
  facet_wrap(. ~ fun + component, scales = "free") +
  theme_bw(base_size = 20) +
  scale_colour_manual(
    values = c(
      "#D55E00", # vermillion
      "#084159", # blue
      "#32c237",
      "#b560b4",
      "#a80805", # reddish purple
      "#0f77a3", # bluish green
      "#1a5e1d",
      "#610b60"
    )
  )

variances0 |> filter(rep == 1)

# Test the function through reps
# Set the desired colony-level values, then compute individual level-values
# and see hoe they compare
nRep <- 20
variances <- data.frame()

for (rep in 1:nRep) {
  print(rep)
  varAQueen <- 5
  varAWorkerGroup <- 10
  corAQueenWorkerGroup <- -0.5

  varEQueen <- 10
  varEWorkerGroup <- 20
  # The supported model assumes independent environments between bees.
  corEQueenWorkerGroup <- 0
  # The inverse cannot identify within-bee environmental correlation.
  # Choose zero explicitly for this simulation and its forward mapping.
  corEQueenWorker <- 0

  nW <- 100
  nF <- 15
  nDPQ <- 5

  for (fun in c("mean", "sum")) {
    indVarComp <- mapColonyToIndVar(
      varAQueen = varAQueen,
      varAWorkerGroup = varAWorkerGroup,
      corAQueenWorkerGroup = corAQueenWorkerGroup,
      varEQueen = varEQueen,
      varEWorkerGroup = varEWorkerGroup,
      corEQueenWorkerGroup = corEQueenWorkerGroup,
      nW = nW,
      nF = nF,
      nDPQ = nDPQ,
      workersFUN = fun
    )
    calc_var_c <- mapIndToColonyVar(
      varAQueen = indVarComp$varAQueen,
      varAWorker = indVarComp$varAWorker,
      corAQueenWorker = indVarComp$corAQueenWorker,
      varEQueen = indVarComp$varEQueen,
      varEWorker = indVarComp$varEWorker,
      corEQueenWorker = corEQueenWorker,
      nW = nW,
      nF = nF,
      nDPQ = nDPQ,
      workersFUN = fun
    )

    print(paste0(fun, ", rep ", rep))
    founderGenomes <- quickHaplo(nInd = 20, nChr = 16, segSites = 1000)
    SP <- SimParamBee$new(founderGenomes)
    SP$nWorkers <- nW
    SP$nFathers <- nF
    nQtlPerChr <- 100
    mean <- c(0, 0)
    varA <- c(indVarComp$varAQueen, indVarComp$varAWorker)
    corA <- matrix(
      data = c(
        1.0,
        indVarComp$corAQueenWorker,
        indVarComp$corAQueenWorker,
        1.0
      ),
      nrow = 2,
      byrow = TRUE
    )
    SP$addTraitA(
      nQtlPerChr = nQtlPerChr,
      mean = mean,
      var = varA,
      corA = corA,
      name = c("queenTrait", "workersTrait")
    )
    varE <- c(indVarComp$varEQueen, indVarComp$varEWorker)
    corE <- matrix(
      data = c(1.0, corEQueenWorker, corEQueenWorker, 1.0),
      nrow = 2,
      byrow = TRUE
    )
    SP$setVarE(varE = varE, corE = corE)
    basePop <- createVirginQueens(founderGenomes, n = 20)

    drones <- createDrones(x = basePop[1:nDPQ], nInd = 3)
    colony <- createColony(x = basePop[nDPQ + 1])
    colony <- cross(x = colony, drones = drones, checkCross = "warning")
    colony <- addWorkers(x = colony, nInd = 50)
    colony <- buildUp(colony)
    apiary <- createMultiColony(basePop[7:20])
    drones <- createDrones(basePop[1:nDPQ], nInd = 100)
    apiary <- cross(
      x = apiary,
      drones = drones,
      crossPlan = "create",
      checkCross = "warning"
    )
    apiary <- buildUp(apiary)

    if (fun == "sum") {
      workersFUN <- colSums
    } else if (fun == "mean") {
      workersFUN <- colMeans
    }

    # Get the real number of fathers and DPQs
    real_A_wbar <- calcColonyGv(
      apiary,
      mapCasteToColonyGv,
      queenTrait = NULL,
      workersTrait = 2,
      workersFUN = workersFUN
    )
    real_varAWorkerGroup <- popVar(real_A_wbar)
    real_A_c <- calcColonyGv(
      apiary,
      mapCasteToColonyGv,
      queenTrait = 1,
      workersTrait = 2,
      workersFUN = workersFUN
    )
    real_varAColony <- popVar(real_A_c)
    real_P_wbar <- calcColonyPheno(
      apiary,
      mapCasteToColonyPheno,
      queenTrait = NULL,
      workersTrait = 2,
      workersFUN = workersFUN
    )
    real_E_wbar <- real_P_wbar - real_A_wbar
    real_varEWorkerGroup <- popVar(real_E_wbar)
    real_P_c <- calcColonyPheno(
      apiary,
      mapCasteToColonyPheno,
      queenTrait = 1,
      workersTrait = 2,
      workersFUN = workersFUN
    )
    real_E_c <- real_P_c - real_A_c
    real_varEColony <- popVar(real_E_c)

    variances <- rbind(
      variances,
      data.frame(
        rep = rep,
        set_var_wbar = varAWorkerGroup,

        calc_var_wbar = calc_var_c$varAWorkerGroup,
        calc_var_c = calc_var_c$varAColony,
        real_var_wbar = real_varAWorkerGroup[1, 1],
        real_var_c = real_varAColony[1, 1],

        component = "A",

        fun = fun
      )
    )

    variances <- rbind(
      variances,
      data.frame(
        rep = rep,
        set_var_wbar = varEWorkerGroup,

        calc_var_wbar = calc_var_c$varEWorkerGroup,
        calc_var_c = calc_var_c$varEColony,
        real_var_wbar = real_varEWorkerGroup[1, 1],
        real_var_c = real_varEColony[1, 1],

        component = "E",
        fun = fun
      )
    )
  }
}


variancesLong <- variances |>
  pivot_longer(
    cols = c(
      "set_var_wbar",
      "calc_var_wbar",
      "calc_var_c",
      "real_var_wbar",
      "real_var_c"
    ),
    names_to = "VarType",
    values_to = "Var"
  )

meanRealVar <- variancesLong %>%
  group_by(fun, component, VarType) %>%
  summarise(meanVar = mean(Var))

variancesLong %>%
  dplyr::mutate(rep = as.factor(rep)) %>%
  dplyr::mutate(
    VarType = factor(
      VarType,
      levels = c(
        "set_var_wbar",
        "calc_var_wbar",
        "real_var_wbar",
        "calc_var_c",
        "real_var_c"
      )
    )
  ) %>%
  ggplot(aes(x = rep, y = Var, color = VarType)) +
  geom_point(size = 3, alpha = 0.7) +
  geom_hline(
    data = meanRealVar,
    aes(yintercept = meanVar, colour = VarType),
    linewidth = 3
  ) +
  facet_wrap(. ~ fun + component, scales = "free") +
  theme_bw(base_size = 20) +
  scale_colour_manual(
    values = c(
      # Cool tones
      "#1B4965", # deep blue
      "#048BA8", # cyan-blue
      "#16DB93", # green-teal

      # Warm tones
      "#F4A261", # sand orange
      "#D62828", # red
      "#9D4EDD" # purple
    )
  )
