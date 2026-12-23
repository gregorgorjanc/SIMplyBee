# Finite-genome validation design

This is a proposed experiment, not an implemented or completed validation.
See the [plan](variance_ind_col_plan.md) for status and the
[model](variance_ind_col_model_specification.md) for equations.

## Replicate and measurements

Use 100 focal colonies and five available drone-producing queens (DPQs) per
independent replicate. DPQs are separate from the focal queens. Generate fresh
populations between replicates; retaining the same realised DPQs changes the
conditional quantity being tested. Evaluate sums and means on the same bees.

Record each queen's worker count `N`, contributing DPQs, distinct mates per DPQ
`K_j`, total mates `F`, and realised workers per father/DPQ (including zeroes).
Available parents, mates, and parents represented among workers are different
counts. Never reuse a drone ID between focal queens.

Record seed, ancestry, generation, QTL/effects, reference allele frequencies,
requested and realised founder covariance, and each queen/worker contribution.
Measure genetic and environmental variances, queen–worker covariance, and total
genetic/phenotypic variance. Use consistent `var()` or `popVar()` denominators.
Disable or document selection, csd survival, and phenotype-production gating.

## Worker counts and mating

| Factor | Definition |
| --- | --- |
| W0 | Exactly 100 workers |
| W1 | Independent Poisson(100) worker counts |
| M0 | All five DPQs, exactly three distinct mates each: 15 fathers |
| M1 | Uniformly choose 1–5 DPQs, without replacement; three mates each: mean nine fathers |
| M2 | All five DPQs; independent `1 + Poisson(2)` mates each: mean 15 fathers |
| M3 | Independent Poisson(3) mates per available DPQ, conditional on at least one mate |

For paired sum/mean analyses, reject a zero-worker count vector before generating
bees, redraw, and record the rejection. This conditions W1 on positive counts;
it is not an exactly unconditioned Poisson design. M3 similarly conditions on
positive total mates. Do not rescale counts to force realised means.

Use uniform father probabilities and multinomial worker counts conditional on
`N,F`. Equal mates per DPQ do not imply equal realised worker families.
Construct explicit per-queen mate packages; a pooled drone sample need not match
these scenarios. Verify the realised pedigrees and the simulator's allocation.

M1 changes mean father number as well as participation. Compare it with a
matched reference of exactly three randomly chosen DPQs and nine fathers.
Fixed 15 fathers with variable contributing DPQs is a separate sensitivity case.

For a deterministic family-count diagnostic at N=100, allocate 20 workers per
DPQ and 7,7,6 per father. This is not the API's exactly balanced allocation;
that API requires N divisible by F (use N=120,F=15 for that case).
With Poisson N and conditional multinomial assignment, paternal family counts
are already independent Poisson conditional on mate probabilities; do not draw
an extra set of Poisson families.

## Relatedness stages

- **R0:** five DPQs and 100 focal queens from distinct, unrelated pedigree
  founders. Record genomic relationships rather than assuming realised zeroes.
- **R1:** five sister DPQs reared from one unrelated founder queen mated to
  15 distinct drones, three from each of five unrelated ancestral DPQs. Focal
  queens retain independent ancestry. Record the DPQs' actual fathers. Their
  expected pair relationship is 19/60 under this design, not a universal 0.40.
- **R2, later:** randomly choose 20 parental colonies; rear five focal queens
  per parent and an additional daughter from each of five families as DPQs.
  Begin with M0 and no kinship exclusions. Track queen–queen, queen–DPQ,
  DPQ–DPQ relationships and inbreeding. This needs the general matrix model.

Do not substitute the old ten-generation generic diploid `randCross()` snippet:
it overwrites a population, mixes drift/inbreeding with DPQ effects, and can
lose pedigree reference information. Use recorded bee reproduction; equilibrium
and small-population stress tests are separate experiments.

## Predictions and acceptance

Use realised designs or integrate over their specified distributions. Do not
insert rounded average counts into nonlinear coefficients. Shared DPQs induce
between-colony covariance, so marginal predictions cannot be compared directly
with a single apiary's sample variance. The model note gives the centred
covariance calculation. Start with zero means; later use nonzero worker means
to test the additional variance from random worker sums.

Run diagnostics, W0–M0–R0, variable mating, variable workers, R1, then R2.
The initial W × M × R0/R1 design has 16 cells, with both aggregation methods
applied to each replicate. Keep trait parameters fixed between sum and mean;
calibration to a common colony target is a separate experiment.

Use five replicates to check construction, then a 100-replicate pilot to set a
fixed final run size. Predeclare comparisons and a family-wise 1% Bonferroni
adjusted two-sided t threshold. Report replicate-wise observed-minus-predicted
errors, Monte Carlo standard errors, and intervals. Target MCSE at most 1% of
predicted variance, or 1% of the geometric mean of component variances for
covariance. Use absolute scales near zero and deterministic zero-variance checks.
Do not increase final replication until a failing result happens to pass.

## Refactor starting point

`variance_ind_col_testing.R` is exploratory material. Replace its global loops,
14-colony examples, rounded counts, and duplicated/commented calculations with
explicit scenario construction, replicate measurement, and saved summaries.
Pass `simParamBee` explicitly; use fixed seeds and one thread. Save raw family
and colony records before plotting. Compare finite-genome results, pedigree
expectations, and genotype/effect aggregation separately; freeze effects across
generations. Construction failures must not be silently dropped.
