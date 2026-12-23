# Individual and colony variance: plan

Reviewed against the current source on 2026-09-29. This is the single task list;
model equations, experimental design, and paper notes have separate files.

## Goal and current scope

Map individual queen-effect and worker-effect variance components to colony
components and back, using worker sums or means. The fixed baseline is
implemented. Its successful round trips establish API consistency; they do
not establish agreement with finite-genome simulation or arbitrary ancestry.

## Completed

- [x] Establish the shared bibliography and archive the three core papers;
  retain concise [paper notes](variance_ind_col_paper_summaries.md).
- [x] Specify the additive model, finite-worker pair counts, covariance
  conventions, and marginal versus sample variance distinction in the
  [model](variance_ind_col_model_specification.md).
- [x] Implement `calcColonyAndIndCoefficients()` for random and exactly balanced
  worker allocation, with equal father counts per DPQ.
- [x] Implement both variance mappings, including the queen–worker factor 1/2,
  independent between-bee environments, and inverse feasibility checks.
- [x] Use matching flat return lists containing individual components, colony
  components, and design settings; document argument selection for `do.call()`.
- [x] Share one help topic via `@describeIn`. Explain that the inverse returns
  `NA` for within-bee environmental covariance/correlation.
- [x] Test both round-trip directions for sum/mean, random/balanced allocation,
  and within-bee environmental correlations 0 and 0.7.
- [x] Provide a separate algebra/Gaussian-moment validation script and results.
  This script does not call the package mappings or simulate genomes.
- [x] Specify the staged [finite-genome experiment](variance_ind_col_experimental_design.md).
- [x] Integrate help, references, and NEWS; run full package checks during
  mapping implementation. Remaining package notes are listed below.
- [x] Replace the mixed historical F2 draft with a focused baseline tutorial:
  assumptions, equations, forward/inverse examples, and limitations.
- [x] Execute and render the cleaned F2 vignette in a fresh R session;
  all three displayed numerical comparisons return `TRUE`.

## Next work, in order

1. **Independent package assertions.** The current mapping test file contains
   two round-trip tests with some fixed-value assertions. Earlier notes claimed
   broader tests that are no longer present. Add direct tests against independent
   pair enumeration/relationship matrices, plus one-worker, zero-variance,
   invalid-design, and infeasible-inverse cases. Round trips can share a bug.
2. **Validate the supported baseline with genomes.** Refactor
   `variance_ind_col_testing.R` into scenario, replicate, measurement, and summary
   functions. Start with fixed counts and unrelated ancestry. Record actual
   parent/family IDs, nominal and realised founder covariance, and the variance
   estimator. Use independent replicates and report Monte Carlo uncertainty.
3. **Extend only after that baseline passes.** Add explicit unequal family
   counts/probabilities and relationship-based coefficients; then random worker
   counts, shared-DPQ sample covariance, and related/inbred ancestry. These are
   model/design proposals, not current public mapping capabilities.
4. **Reproduce literature benchmarks.** Reconcile Du et al.'s unselected,
   large-worker-group case with the finite-worker model. Test equilibrium
   relatedness only under the paper's stated mating/ancestry assumptions.
5. **Publish the tutorial.** Decide when to remove F2's `.Rbuildignore`
   exclusion and include it in regular build checks. Add a matched simulation
   example only after its validation is complete.

## Deferred decisions

- A total colony residual needs an explicit queen/worker allocation. A total
  genetic variance alone also needs additional compatible assumptions.
- Optional QTL-effect calibration needs a declared target and fresh-offspring
  validation; it must not conceal an aggregation error.
- Shared colony environment, non-additive effects, nonlinear mappings, and
  long-term selection/inbreeding experiments are outside the fixed baseline.

## Verification after cleanup (2026-09-29)

- `devtools::test(filter = 'variance-mapping')`: 180 assertions passed,
  no warnings or failures.
- `Rscript dev/variance_ind_col_validate_model.R`: all 43 deterministic
  checks and 16 Gaussian moment comparisons passed again.
- F2 was executed and rendered in a fresh R session against the local package.
  Its table matches the baseline; all three numerical comparisons return TRUE;
  both citations resolve. Local Markdown links and `git diff --check` pass.
- `devtools::check(document = FALSE, error_on = 'never')`: zero errors and
  warnings, four notes: unavailable time verification, top-level `AGENTS.md`,
  undeclared `future` use in vignettes, and duplicated “Multiple colonies” title.
  This ran package examples, tests, and included vignettes. F2 remains excluded
  from package builds, so its separate render is essential.

Package functions, exploratory simulation code, and test behavior were not
changed by this documentation cleanup.

## Update: 2026-10-01

The user requested restoring the original F2 teaching narrative. The earlier
focused rewrite has been discarded; corrections and explicit simulation
examples are now made within that teaching structure. The active calibration
work and review decisions are in [colonyVar_calibration_plan.md](colonyVar_calibration_plan.md).
