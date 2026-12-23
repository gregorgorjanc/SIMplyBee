# Jana Future review — 23 December 2026

Reviewed `4ca28157176c95b136247ca02c7f146fdd09ffde` (upstream PR #634),
including the Claude optimisations merged through Jana fork PR #3.
Recommendation: request changes before merging. No review was posted to GitHub.
No package source was edited.

## Confirmed findings

### P1 — single-Colony virgin queens stay registered as workers

`R/Functions_L1_Pop.R:539` calls worker creation, then changes only the returned
record list rather than the owning SP caste registry. The changeCaste call is
commented out. With CSD disabled and explicit simParamBee, two newly created
virgin queens have caste "workers" and isVirginQueen returns FALSE. Both
createColony(vq[1]) and createDrones(vq) reject them. See virgin-queen-probe.R
and its log. Update the owning registry for the ordinary single-Colony path,
while retaining returned-record handling for worker tasks; test both paths.

The fresh full package check fails during vignette rebuilding in
A_Honeybee_biology.Rmd:371–377 and D_Crossing.Rmd:460–463 with the corresponding
queen/caste validation errors. It never reaches R CMD check. This is a current
local build blocker, independently of the unexplained GitHub workflow failures.

### P1 — MultiColony buildUp(new = FALSE) still fails for valid targets

`R/Functions_L2_Colony.R:654` computes additions per colony, but then calls
`addWorkers()` whenever the sum of target counts is positive. Creation rejects
zero counts (`R/Functions_L1_Pop.R:420`) and negative counts reach invalid
repetition lengths. Two colonies with 10 workers and 3 drones each fail when
requested to retain those targets, reach mixed worker targets c(10, 12), or
reduce to 5 workers and 2 drones. Reproduced sequentially and with two
multisession workers. The single-Colony branch handles these cases separately.
Handle positive, zero and negative differences per colony and caste; add
regression tests for retain, mixed addition and reduction.

### P2 — failed creation changes the caller's native thread setting

`R/Functions_L1_Pop.R:463` saves nThreads and sets it to 1, but restoration at
line 590 occurs only on successful return. Starting with nThreads=2, requesting
workers from a queenless Colony raises Missing queen and leaves nThreads=1.
Reproduced with both future plans. Register on.exit restoration before any
operation that can fail, and test error paths and recursive queen creation.

## Improvements confirmed

The probes now show one colony-counter increment per colony, no duplicate caste
records, correctly preserved nonzero swarm locations for Colony and MultiColony,
and invocation of configured supersede/swarm queen samplers. The intentional
CONFIGURED SAMPLER CALLED errors in the probe log are positive sentinel results.

Source and tests support the intended optimisation: slimClone strips historical
records and founder genomes, workers receive selected populations, and core
MultiColony paths use future_mapply. Ordinary package tests: 1132 assertions
passed, one dependency-version warning and one expected load_all parallel skip.
The installed-package parallel test file was run separately with NOT_CRAN=true:
114 assertions passed, zero skips/failures, five future/R patch-version warnings.
Its CSD case deliberately excludes caste comparison, so this does not establish
complete backend equivalence for discarded homozygous brood.

## Reproduction

An isolated installation is in `jana-library/`. From the workspace container:

```sh
REVIEW_LIB="$PWD/review-2026-12-23/jana-library" \
R_LIBS="$PWD/review-2026-12-23/jana-library" \
Rscript review-2026-12-23/regression-probes.R

R_LIBS="$PWD/review-2026-12-23/jana-library" NOT_CRAN=true Rscript -e \
'library(SIMplyBee); testthat::test_file("SIMplyBee_wt_jana_review/tests/testthat/test-parallel_future.R", stop_on_failure=TRUE)'
```

The probe script was retained from the September review and rerun against this
exact installation. `extra-probes.R` is historical and was NOT run: its old
cross-plan assumptions and file paths need updating before reuse.

GitHub's latest R-CMD-check and coverage runs report failure, but both job-list
endpoints return zero jobs. This review therefore does not attribute those
remote failures to a code defect. The full local check failed during the vignette build as described above. No Windows, Eddie/HPC or fresh performance benchmark was run;
previously reported timings are not independently verified here.
