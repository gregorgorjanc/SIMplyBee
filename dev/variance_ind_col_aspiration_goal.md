# Aspiration: control between-colony variances

Discussion recorded on 2026-09-29; updated on 2026-09-30 after reviewing the
current mappings and exploratory simulation. This document captures the intended goal and
proposed calibration function; it does not describe an implemented feature.
The [plan](variance_ind_col_plan.md) tracks implementation status, and the
[model](variance_ind_col_model_specification.md) holds the analytical equations.

## The goal

Users specify desired variances between colonies, while AlphaSimR defines
traits and their variances on individual bees. SIMplyBee should bridge these
levels so that the starting simulation has a declared, controlled colony-level
variance structure. This is the motivation behind the F and F2 vignettes.

The existing mapping functions help by accounting for worker relatedness,
aggregation, and queen–worker covariance. They provide initial individual
parameters for a supported baseline. Their successful round trips demonstrate
analytical consistency, not that simulated colonies attain the desired variance.

Three goals must be distinguished:

1. Convert colony components into individual trait parameters.
2. Achieve desired between-colony variances on average across simulated apiaries.
3. Achieve desired variances exactly in a particular realised reference apiary.

The mappings address the first under their assumptions. The second needs
matched simulation validation. The third requires empirical calibration.

## What the exploratory comparison tells us

The older review's missing mother–offspring factor has already been corrected.
Both mappings include queen–own-worker-group genetic covariance: the multiplier
on individual trait covariance is 1/2 for worker means and nW/2 for sums.
Colony genetic variance includes twice this covariance. Between-bee environmental
covariance is zero under the current model. The one-worker example with unit
variances, genetic correlation 0.5, and within-bee environmental correlation 0.3
now returns genetic colony variance 2.5 and environmental colony variance 2.
Do not add the queen–own-worker covariance again.

The current exploratory script uses 14 focal colonies sharing five DPQs,
pooled drone sampling, finite genomes, and realised environmental deviations.
Its `popVar()` measurements are not automatically the marginal quantities
predicted by the mapping functions:

- Shared DPQs create covariance between colonies and can reduce the spread
  within an apiary relative to marginal colony variance.
- Pooled mates need not yield equal father counts per DPQ as assumed by the API.
- `popVar()` and `var()` use different denominators. Even for independent,
  identically distributed colonies, expected `popVar()` with 14 observations
  is 13/14 of population variance.
- CSD filtering can change worker counts and family contributions. Rounded
  average counts do not fully describe the realised design.
- Realised founder covariance, sampled genomes, and environmental deviations
  introduce additional variation.

Agreement of set and calculated values mainly demonstrates the inverse/forward
conversion. Disagreement with realised values needs diagnosis; the plot alone
neither proves the mappings wrong nor establishes the simulation as calibrated.

### Current diagnostic evidence

A diagnostic rerun of the first experiment in `variance_ind_col_testing.R`,
using the local package, seed 634, and 20 replicates per aggregation, gave these
mean genetic components (rounded):

| Component | Mean: predicted | Mean: realised | Sum: predicted | Sum: realised |
| --- | ---: | ---: | ---: | ---: |
| Queen variance | 1.000 | 1.047 | 1.000 | 1.032 |
| Worker-group variance | 0.324 | 0.279 | 31.747 | 28.119 |
| Twice queen–worker covariance | -0.500 | -0.522 | -4.953 | -4.462 |
| Colony variance | 0.824 | 0.803 | 27.795 | 24.690 |

The realised components sum to realised colony variance in every replicate.
In this run, the sum-mode shortfall comes from worker-group variance; the
less-negative queen–worker covariance partly offsets it. Monte Carlo standard
errors for realised colony variance were 0.057 (mean) and 1.768 (sum).
These results diagnose components, not the causal contribution of each design
mismatch, and do not establish full finite-genome validation. They need not
reproduce an earlier unseeded plot.

### Match the prediction to the apiary target before scaling

Distinguish covariance of a queen with her own workers (already included) from
covariance between different colonies sharing ancestry (not included in the
current mappings' variance target).

With m colonies having equal expected values, let V_bar be their average
marginal variance and C_bar their average covariance over distinct colony pairs:

```text
E[var(C)]    = V_bar - C_bar
E[popVar(C)] = (m - 1)/m * (V_bar - C_bar)
```

Different expected colony values require an additional between-mean term.
The general matrix expression and assumptions are in the
[model specification](variance_ind_col_model_specification.md#general-ancestry-and-sample-variance-not-implemented-in-the-api).
Changing from `popVar()` to `var()` fixes the denominator difference only;
it does not remove shared-ancestry covariance.

Retain the current marginal mappings as the baseline. Develop an apiary-aware
prediction layer using actual queen, father and DPQ identities, family
contributions, worker counts and the selected estimator. Counts alone cannot
distinguish shared from independent DPQs. Any inverse for this target must use
the same apiary-aware coefficients as its forward prediction.

Before fitting scale factors, record nominal and realised founder covariance,
queen variance, worker-group variance, twice their covariance, and total colony
variance. Validate a matched baseline (fixed counts, CSD off, explicit mating
allocation), then test shared-DPQ apiaries with replicate uncertainty. This
separates a variance-target mismatch from an inheritance or aggregation error.
A complete arbitrary-ancestry predictor is not required before prototyping
empirical calibration, but the target and component diagnostics are required.

## Proposed SIMplyBee trait-initialisation function

Build a SIMplyBee-specific layer on top of AlphaSimR's `addTraitX()` machinery.
The user proposed generating founder genomes, virgin queens, DPQs, drones,
mated colonies and workers, then measuring the colony variances to determine
how much the underlying simulation needs to be scaled.

Proposed workflow:

1. Accept founder genomes, colony-level targets, trait settings, and colony
   design. Reuse the mappings' design inputs (`nW`, `nF`, `nDPQ`,
   `workersFUN`, `workerAllocation`) where applicable, and specify the number
   of reference colonies, DPQ sharing/mating design, seed, and variance estimator.
2. Use the inverse mapping for provisional individual parameters where its
   assumptions apply; create provisional traits through AlphaSimR.
3. Generate distinct focal virgin queens and DPQs, then drones, mating packages,
   colonies and workers. Retain actual parent identities and family counts.
4. Apply the colony-value mapping intended for the subsequent simulation.
   Measure queen and worker-group genetic variances, covariance, and total
   colony genetic variance using the chosen denominator consistently.
5. Calibrate underlying genetic effects and recompute genetic values on the
   **same genomes and reference colonies**. Do not redraw the reference
   population between measuring a scale factor and checking its effect.
6. Set environmental parameters and generate final phenotypes after genetic
   calibration. Provisional phenotypes may exist during construction, but must
   be updated consistently. Check environmental and phenotypic components too.
7. Return calibrated simulation settings, targets, before/after measurements,
   scale factors, reference design and seed, and optionally reference colonies.
   Freeze settings before the subsequent breeding experiment.

The function name, exact signature, and reference-population defaults remain
open. This is a proposal, not an existing public API.

## Scaling and the target it can achieve

Choose the target statistic first: marginal variance, expected within-apiary
variance, or exact realised variance in a reference apiary. A lower within-apiary
variance caused by shared ancestry is not by itself a reason to rescale toward a
marginal prediction. Calibrate to the user-selected target and mating design.

For positive realised reference genetic variance V_observed and target V_target,

```text
s_A = sqrt(V_target / V_observed)
```

In the additive, fixed-worker-count case, multiplying both queen-effect and
worker-effect QTL effects by s_A multiplies total colony genetic variance by
s_A^2. Preserve or restore means separately. Update the genetic model and all
relevant population values so future offspring inherit the calibrated effects;
rescaling only reported colony outputs does not accomplish this.

| Target | Calibration needed |
| --- | --- |
| Total colony genetic variance | One common scale factor for queen and worker effects |
| Separate queen and worker-group variances | Separate scale factors; realised correlation is unchanged |
| Both component variances and their correlation | Joint effect-structure adjustment; scaling alone is insufficient |

Thus matching component variances does not guarantee matching total variance
when covariance remains off target. Degenerate reference variances and
incompatible targets need explicit handling. Do not promise all component and
total targets independently without checking their covariance relationship.

AlphaSimR's `rescaleTraits()` scales traits relative to founder means/variances;
it is not itself a colony calibration function. `resetPop()` recalculates genetic
values and resets phenotypes/EBVs. A SIMplyBee wrapper must manage all relevant
bee populations and phenotype regeneration consistently. Verify the supported
trait-update route when implementing the wrapper.

Sources: [SimParam documentation](https://gaynorr.github.io/AlphaSimR/reference/SimParam.html#method-rescaletraits)
and [resetPop documentation](https://gaynorr.github.io/AlphaSimR/reference/resetPop.html).

## Environmental and phenotypic targets

Recommended default: calibrate environmental variance parameters and allow
sampling variation in generated phenotypes. Setting a residual variance and
drawing fresh deviations controls the distribution, not exact sample variance.

An optional exact-reference mode could rescale realised environmental deviations.
That conditions the reference sample and must be labelled separately. Future
independently sampled environments would still vary. Within-bee environmental
correlation remains an explicit assumption; the inverse cannot recover it.

Genetic and environmental variance targets do not by themselves guarantee exact
realised phenotypic variance: finite samples may have nonzero genetic–environmental
covariance. A promise of exact phenotype variance would need to address that too.

## Which reference population?

- **Actual starting colonies:** exact calibration for the selected reference
  statistic in the population that starts the experiment.
- **Larger calibration population:** more stable settings, followed by separately
  generated starting colonies whose realised variances fluctuate around the
  intended target; verify performance on independent replicates.

Report the choice explicitly. Calibrating each replicate separately is a
conditional experimental design, different from using one fixed architecture
across replicates. Do not rescale every generation: selection, mating, drift,
and changing colony structure should be allowed to change variances naturally.

## Recommended first version and remaining decisions

Start with additive traits (`addTraitA()`), fixed worker counts, and an explicit
mating design. Aim first at total colony genetic and environmental variance,
with a stated queen/worker allocation for initial parameters. Treat that split
as an assumption unless component targets are also calibrated. Return all
component diagnostics, even if only totals are targeted.

Demonstrate this workflow before adding dominance/epistasis or exact joint
covariance calibration. The analytical mappings remain useful starting values
and a comparison; we need not implement every general ancestry formula before
prototyping empirical colony calibration.

Before implementation, settle:

- total-only versus component-and-correlation targets;
- `var()` versus `popVar()` and reference population size/design;
- actual starting colonies versus a separate calibration population;
- expected environmental variance versus exact reference residual scaling;
- how calibrated effects and refreshed genetic/phenotypic values propagate
  through all bee populations while preserving the intended means.

These choices define what the new function can honestly guarantee.
