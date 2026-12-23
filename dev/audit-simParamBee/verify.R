# Historical defect reproducer, not a regression test for an accepted fix.
# Requires the source snapshot identified by source-fingerprints.txt.
# Assertions expect defects and may stop on repaired or changed source.
# Run from the package root in a fresh process:
# Rscript dev/audit-simParamBee/verify.R
# Sources the audited checkout; assertions deliberately document current defects.
suppressPackageStartupMessages(library(AlphaSimR))
suppressPackageStartupMessages(library(R6))
suppressPackageStartupMessages(library(future.apply))
future::plan(future::sequential)
e <- globalenv()
# Constructor metadata only, since this source checkout need not be installed.
e$packageDescription <- function(pkg) {
  if (pkg == 'SIMplyBee') {
    return(list(Version = read.dcf('DESCRIPTION')[1, 'Version']))
  }
  utils::packageDescription(pkg)
}
for (f in sort(list.files('R', pattern = '\\.R$', full.names = TRUE))) {
  sys.source(f, e)
}
stopifnot(!exists('SP', .GlobalEnv, inherits = FALSE))
local({
  set.seed(1)
  founders <- quickHaplo(nInd = 6, nChr = 1, segSites = 10)
  sp <- e$SimParamBee$new(founders, csdChr = NULL)
  sp$nThreads <- 1L
  bees <- newPop(founders, simParam = sp)
  sp$addToCaste(bees@id, 'queen')
  bees@misc$pHomBrood <- as.list(rep(0, 6))
  bees@misc$nHomBrood <- as.list(rep(0, 6))
  colony <- e$createColony(bees[1], simParamBee = sp)
  multi <- e$createMultiColony(bees[1:2], simParamBee = sp)
  fail <- function(label, expr, pattern = "object 'SP' not found") {
    err <- tryCatch(
      {
        force(expr)
        NULL
      },
      error = identity
    )
    stopifnot(
      inherits(err, 'error'),
      grepl(pattern, conditionMessage(err), fixed = TRUE)
    )
    cat('CONFIRMED:', label, '->', conditionMessage(err), '\n')
  }
  fail(
    'mapCasteToColonyValue queen guard',
    e$mapCasteToColonyValue(colony, simParamBee = sp)
  )
  fail(
    'mapCasteToColonyValue workers guard',
    e$mapCasteToColonyValue(colony, queenTrait = NULL, simParamBee = sp)
  )
  fail(
    'mapCasteToColonyValue drones guard',
    e$mapCasteToColonyValue(
      colony,
      queenTrait = NULL,
      workersTrait = NULL,
      dronesTrait = 1,
      simParamBee = sp
    )
  )
  fail(
    'calcInheritanceCriterion MultiColony',
    e$calcInheritanceCriterion(multi, simParamBee = sp)
  )
  fail('calcColonyPheno callback', e$calcColonyPheno(colony, simParamBee = sp))
  fail('calcColonyGv callback', e$calcColonyGv(colony, simParamBee = sp))
  fail('splitPColonyStrength', e$splitPColonyStrength(colony))
  fail('show Colony', methods::show(colony))
  fail(
    'createCastePop phenotype callback',
    e$createCastePop(
      colony,
      caste = 'workers',
      nInd = e$nWorkersColonyPhenotype,
      simParamBee = sp
    )
  )
  fail(
    'addCastePop phenotype callback',
    e$addCastePop(
      colony,
      caste = 'workers',
      nInd = e$nWorkersColonyPhenotype,
      simParamBee = sp
    )
  )
  fail(
    'buildUp phenotype callback',
    e$buildUp(
      colony,
      nWorkers = e$nWorkersColonyPhenotype,
      nDrones = 0,
      simParamBee = sp
    )
  )
  fail(
    'buildUp Colony resetEvents',
    e$buildUp(
      colony,
      nWorkers = 0,
      nDrones = 0,
      resetEvents = TRUE,
      simParamBee = sp
    )
  )
  sp$nVirginQueens <- e$nVirginQueensColonyPhenotype
  fail('supersede count dispatch', e$supersede(colony, simParamBee = sp))
  sp$nVirginQueens <- 10
  colony@workers <- bees[5:6]
  fail(
    'split strength callback',
    e$split(colony, p = e$splitPColonyStrength, simParamBee = sp)
  )
  virgin <- bees[3]
  sp$changeCaste(virgin@id, 'virginQueens')
  drones <- bees[4]
  sp$changeCaste(drones@id, 'drones')
  plan <- setNames(list(as.character(e$getId(multi))), virgin@id)
  fail(
    'cross selectColonies',
    e$cross(
      virgin,
      crossPlan = plan,
      droneColonies = multi,
      nDrones = 1,
      simParamBee = sp
    )
  )
  virginColony <- e$createColony(virgin, simParamBee = sp)
  virginMulti <- new('MultiColony', colonies = list(virginColony))
  plan <- setNames(
    list(as.character(e$getId(multi))),
    as.character(e$getId(virginMulti))
  )
  fail(
    'cross getVirginQueens',
    e$cross(
      virginMulti,
      crossPlan = plan,
      droneColonies = multi,
      nDrones = 1,
      simParamBee = sp
    )
  )
  probe <- function(..., simParamBee = NULL) {
    stop(
      if (is.null(simParamBee)) {
        'callback parameter missing'
      } else {
        'callback parameter received'
      }
    )
  }
  fail(
    'createCrossPlan custom callback',
    e$createCrossPlan(
      virgin,
      drones = drones,
      nDrones = probe,
      simParamBee = sp
    ),
    'callback parameter missing'
  )
  fail(
    'createMatingStationDCA custom callback',
    e$createMatingStationDCA(colony, nDronePerDPQ = probe, simParamBee = sp),
    'callback parameter missing'
  )
  fail(
    'pullDroneGroupsFromDCA custom callback',
    e$pullDroneGroupsFromDCA(drones, n = 1, nDrones = probe, simParamBee = sp),
    'callback parameter missing'
  )
  fail(
    'cross custom callback',
    e$cross(virgin, drones = drones, nDrones = probe, simParamBee = sp),
    'callback parameter missing'
  )
  fail(
    'swarm custom callback',
    e$swarm(colony, p = probe, simParamBee = sp),
    'callback parameter missing'
  )
  sp$downsizeP <- probe
  fail(
    'downsize default custom callback',
    e$downsize(colony, simParamBee = sp),
    'callback parameter missing'
  )
  assign('SP', 'wrong simulation', .GlobalEnv)
  callback <- function(x, simParamBee = NULL) {
    if (is.null(simParamBee)) {
      simParamBee <- get('SP', .GlobalEnv)
    }
    identical(simParamBee, sp)
  }
  stopifnot(identical(
    e$calcColonyValue(colony, FUN = callback, simParamBee = sp),
    FALSE
  ))
  rm('SP', envir = .GlobalEnv)
  cat('CONFIRMED: calcColonyValue callback selects conflicting global SP\n')
  stopifnot(identical(unname(e$pHomBrood(multi, simParamBee = sp)), c(0, 0)))
  stopifnot(identical(unname(e$nHomBrood(multi, simParamBee = sp)), c(0, 0)))
  stopifnot(e$nWorkers(colony, simParamBee = sp) == 2)
  empty <- e$createColony(simParamBee = sp)
  stopifnot(is.na(suppressWarnings(e$calcQueensPHomBrood(
    empty,
    simParamBee = sp
  ))))
  cat(
    'PASS: 4 explicit-parameter positive controls, including corrected brood functions\n'
  )
})
