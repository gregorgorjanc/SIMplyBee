.libPaths(c(Sys.getenv("REVIEW_LIB", "review-634-current/library"), "review-634-artifacts/library", .libPaths()))
library(SIMplyBee)
options(future.rng.onMisuse = "error")
probe <- function(label, expr) {
  cat("\nPROBE:", label, "\n")
  tryCatch(print(force(expr)), error = function(e) cat("ERROR:", conditionMessage(e), "\n"))
}
for (backend in c("sequential", "multisession")) {
  if (backend == "sequential") future::plan(future::sequential) else future::plan(future::multisession, workers = 2)
  cat("\nBACKEND:", backend, "\n")
  set.seed(634)
  g <- quickHaplo(nInd = 6, nChr = 1, segSites = 100)
  sp <- SimParamBee$new(g, csdChr = NULL)
  sp$nThreads <- 1L
  sp$setTrackRec(TRUE)
  q <- createVirginQueens(g, simParamBee = sp)
  d <- createDrones(q[1:2], nInd = 10, simParamBee = sp)
  a <- createMultiColony(q[3:4], simParamBee = sp)
  probe("two colonies: IDs and lastColonyId", list(ids=getId(a), last=sp$lastColonyId))
  a <- cross(a, drones = list(d[1:10], d[11:20]), simParamBee = sp)
  b <- buildUp(a, nWorkers=10, nDrones=3, simParamBee=sp)
  probe("duplicate caste records", sum(duplicated(names(sp$caste))))
  probe("duplicate caste survives caste transition", {
    s <- sp$clone(deep=TRUE)
    id <- getWorkers(b[[1]], simParamBee=s)@id[1]
    s$changeCaste(id=id, caste="virginQueens")
    s$caste[names(s$caste)==id]
  })
  probe("buildUp top-up at same target", nWorkers(buildUp(b,nWorkers=10,nDrones=3,new=FALSE,simParamBee=sp),simParamBee=sp))
  probe("buildUp mixed top-up", nWorkers(buildUp(b,nWorkers=c(10,12),nDrones=3,new=FALSE,simParamBee=sp),simParamBee=sp))
  probe("buildUp decrease target", nWorkers(buildUp(b,nWorkers=5,nDrones=2,new=FALSE,simParamBee=sp),simParamBee=sp))
  probe("swarm locations", {
    z <- b; z[[1]]@location <- c(100,200); z[[2]]@location <- c(300,400)
    getLocation(swarm(z,p=0.5,sampleLocation=FALSE,simParamBee=sp)$swarm)
  })
  probe("single colony swarm location", {
    z <- b[[1]]; z@location <- c(100,200)
    getLocation(swarm(z,p=.5,sampleLocation=FALSE,simParamBee=sp)$swarm)
  })
  probe("supersede sampler without global SP", {
    s <- sp$clone(deep=TRUE); s$nVirginQueens <- function(...) stop("CONFIGURED SAMPLER CALLED")
    supersede(b,simParamBee=s)
    "sampler not called"
  })
  probe("supersede sampler with global SP", {
    SP <- sp
    s <- sp$clone(deep=TRUE); s$nVirginQueens <- function(...) stop("CONFIGURED SAMPLER CALLED")
    supersede(b,simParamBee=s)
    rm(SP)
    "sampler not called"
  })
  if (exists("SP")) rm(SP)
  probe("swarm sampler", {
    s <- sp$clone(deep=TRUE); s$nVirginQueens <- nVirginQueensPoisson
    swarm(b,p=.5,simParamBee=s)
    "success"
  })
  probe("thread restoration after error", {
    s <- sp$clone(deep=TRUE); s$nThreads <- 2L
    try(createWorkers(createColony(simParamBee=s),nInd=3,simParamBee=s),silent=TRUE)
    s$nThreads
  })
}
future::plan(future::sequential)
