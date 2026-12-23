# Colony variance calibration: first review

Branch: `colonyVar_calibration`, based on local `review/jana-polish-update`
(commit `1d6010b`, which contains the mapping implementation).

## Plan and acceptance criteria

1. Restore the committed F2 teaching narrative; correct its mathematics and
   old mapping calls without replacing the step-by-step derivations.
2. Initialise the first F quantitative-genetics example from colony targets
   through `mapColonyToIndVar()`, and check expectations with `mapIndToColonyVar()`.
3. Prototype in `dev/colonyVar_calibration.R` before choosing a public API.
   Use additive traits, fixed worker counts, explicit mating packages, CSD off,
   `var()` consistently, sums and means, shared versus distinct DPQs.
4. Measure queen, worker-group, covariance, correlation, total genetic,
   environmental and phenotypic components. Show common scaling for exact
   total genetic variance and separate scaling for exact component variances.
5. Verify retained genomes refreshed with `resetPop()` and a saved-state replay
   give the same calibrated reference. Check fresh offspring separately.
6. Execute both vignettes, prototype assertions, package tests and full check;
   record actual results and limitations before review.

## What is being calibrated?

A fixed reference apiary's realised genetic sample variance. The analytical
mappings initialise marginal expectations under their stated assumptions.
Shared DPQs change between-colony covariance, so their marginal prediction is
not automatically the expected sample variance within one apiary.

Common scaling fixes the total, preserving realised correlation and relative
components. Separate scaling fixes the two component variances, preserving the
realised correlation, which need not equal the requested correlation. Neither
promises all three genetic components simultaneously. Joint QTL-effect adjustment
is a possible later project; it is not `rescaleTraits()`.

Environmental targets specify distributions. Retained bees keep their realised
environmental deviations; new bees sample fresh ones. No exact phenotype or
residual variance is promised. Fixed worker counts matter when intercepts are
restored to founder means; variable sizes need separate treatment.

## State options

- Retain: update QTL through `rescaleTraits()`, then refresh all live populations,
  every caste and queens' nested fathers; preserve residuals, clear EBVs.
- Replay: restore a serialised checkpoint (SP plus basePop plus RNG), rescale,
  refresh basePop and replay the identical design. This restores IDs/caste and
  pedigree state too. Deleting R population variables alone is insufficient.
- Fresh: restore the same checkpoint, rescale and use another RNG seed. This
  tests transfer to another offspring sample, not exact calibration.

Keep this as a prototype until the target (total or components), refresh policy,
trait selection, degenerate cases and state ownership are agreed. A future public
wrapper should return updated SP/populations and diagnostics together.

Origin push is deferred until the user's review, as requested.

## Completed first pass (2026-10-01)

All six steps above are implemented and checked. F2 retains its original
introduction and A/B/C teaching derivation, with the incorrect terms fixed;
obsolete duplicated mapping examples are replaced with the current API and
explicit sum/mean, shared/distinct-DPQ experiments. The original checkout's
local F2 rewrite was discarded as requested. Its F edits and existing development
notes were carried into the new worktree; unrelated files were left alone.

Seed 49, 40 reference colonies, six fathers from two DPQs, 60 workers,
CSD off, four chromosomes and 100 QTL per chromosome:

| Mating design | Aggregation | Before total | Target | Retained | Replayed | Fresh offspring |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Shared DPQs | sum and mean | 0.784189 | 1.4 | 1.4 | 1.4 | 1.749239 |
| Distinct DPQs | sum and mean | 0.873445 | 1.4 | 1.4 | 1.4 | 1.578249 |

Separate component scaling gives queen and worker-group variances of 1 each.
The unchanged correlations are about -0.444347 and -0.433548 respectively,
so total variances are about 1.111307 and 1.132903, not 1.4. This is the
concrete reason to decide between total and component targets before a public API.
Fresh-offspring results are single conditional diagnostics from the same base
queens/DPQs, not a Monte Carlo validation of expected variance in new apiaries.

The first F vignette's small reference apiary goes from genetic variance
0.239061 to its target 1.0. Its environmental variance remains stochastic.

### Verification

- `Rscript dev/colonyVar_calibration.R`: all eight scenarios pass exact-reference,
  replay, correlation-preservation and residual-preservation assertions.
- `Rscript dev/validate_colonyVar_calibration.R`: all three tests pass. Direct
  QTL-genotype predictions verify every retained caste and nested father;
  additional virgin queens test refresh and EBV clearing; paired new offspring
  verify inheritance of the calibrated effects.
- Both F and F2 execute and render in separate fresh R sessions. Use
  `envir = globalenv()` because the original examples use global `SP` lookup.
  F2 remains excluded from package builds and was rendered explicitly.
- `Rscript -e 'devtools::test()'`: 790 passed, zero failures/skips, one warning
  that the installed `future` package was built under R 4.5.2.
- `Rscript -e 'devtools::check(document = FALSE, error_on = "never")'`:
  full check including vignette rebuild, zero errors, zero warnings, three notes:
  current time could not be verified; existing top-level
  `TestingVarianceComponents.R`; unused `future` import.
- Air formatting, Jarl on both new development R scripts, and
  `git diff --check` pass. Jarl reports its existing deprecated `assignment`
  configuration syntax. No package API/source behavior changed, so package
  coverage and roxygen regeneration were not needed.

Rendered HTML and execution logs are in the sibling
`../colonyVar_calibration-artifacts/` directory, outside package sources.
No files are staged, committed or pushed. Review the prototype and target choice
before promoting a helper into `R/` or pushing the branch to origin.
