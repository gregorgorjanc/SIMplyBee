# Reading guide: colony variance calibration

Start with the practical example, then read the theory, and finally inspect the
prototype. The main question throughout is: **which colony variance do we want
to match, and in which population?**

This work is on `colonyVar_calibration`, in the
`SIMplyBee_wt_colonyVar_calibration` worktree. The calibration helpers are a
prototype in `dev/`; they have not been added to the public package API.

**1. Start with the F quantitative genetics vignette — about 10 minutes.**

Open the [rendered F vignette](../../colonyVar_calibration-artifacts/F_Quantitative_Genetics.html)
or its [R Markdown source](../vignettes/F_Quantitative_Genetics.Rmd).
The rendered copy is a local review artifact; the source travels with the branch.

Read these sections in order:

- **Base population quantitative genetic parameters:** we specify colony
  components, use `mapColonyToIndVar()` to obtain individual trait parameters,
  and check the implied expectations with `mapIndToColonyVar()`.
- **MultiColony values:** we generate the apiary with explicit mating packages.
- **Calibrating the realised colony genetic variance:** we measure the shortfall,
  update QTL effects through `SP$rescaleTraits()`, and refresh existing bees.

You can skim the intervening familiar material about accessing and plotting bee
values. The later two-trait and colony-strength examples are not the new
calibration demonstration.

In this small honey-yield example, the target genetic variance is **1.0**.
The realised value is **0.239061** before calibration and **1.0** afterwards.
The founder means are preserved; an exact realised colony mean is not imposed.

As you read, check whether the progression still feels like your teaching style:
set the target, simulate, inspect, discover the discrepancy, and correct it.

**2. Keep this numerical example beside you.**

The development experiment uses a different target and a larger reference:
40 colonies, 60 workers each, six fathers per queen, and two DPQs. Here we use
the design in which the colonies share those two DPQs, with workers' effects
summed. The requested queen and worker-group genetic variances are both 1,
with correlation −0.3. Thus:

```text
Target colony genetic variance = 1 + 1 + 2 × (−0.3) = 1.4
Realised before calibration    = 0.784189
Variance multiplier            = 1.4 / 0.784189 = 1.785283
QTL-effect multiplier          = sqrt(1.785283)
```

| Individual genetic variance | Initial input | After common scaling |
| --- | ---: | ---: |
| Queen effect | 1.000000 | 1.785283 |
| Worker effect | 0.000651466 | 0.001163051 |

`rescaleTraits()` takes the new **individual founder-scale variances**. It does
not take the desired colony variance directly. Updating these QTL effects also
changes the genetic model inherited by future offspring.

| Population evaluated | Realised colony genetic variance |
| --- | ---: |
| Original reference colonies | 0.784189 |
| Same bees after refreshing genetic values | 1.400000 |
| Colonies recreated with the same saved state and random draws | 1.400000 |
| Fresh offspring draws from the same base population | 1.749239 |

That last row is one new sample, not an estimate of the long-run expected
variance. It illustrates why exact reference calibration and performance in
new samples are different questions.

The most important distinction for our next iteration is:

| Genetic quantity | Requested | Common scaling | Separate component scaling |
| --- | ---: | ---: | ---: |
| Queen variance | 1.000 | 1.463 | 1.000 |
| Worker-group variance | 1.000 | 1.025 | 1.000 |
| Correlation | −0.300 | −0.444 | −0.444 |
| Total colony variance | 1.400 | 1.400 | 1.111 |

Common scaling fixes the total. Separate scaling fixes the two component
variances. Both preserve the realised correlation. Matching all three genetic
components requires an additional adjustment beyond positive rescaling.

**3. Read F2 for where the coefficients come from — about 15–20 minutes.**

Open the [rendered F2 vignette](../../colonyVar_calibration-artifacts/F2_Variance_calculations.html)
or its [R Markdown source](../vignettes/F2_Variance_calculations.Rmd).

Follow your original A/B/C decomposition:

- **A: Queen variance.** There is one queen contribution per colony.
- **B: Worker-group variance.** Add individual variances and the covariances
  between distinct workers. The relationship coefficients are 3/4 for the
  same father, 1/2 for different fathers from the same DPQ, and 1/4 for
  fathers from unrelated DPQs. The diagonal must not be counted twice.
- **C: Queen–worker covariance.** The queen transmits half her genome to each
  worker. The covariance multiplier is therefore `nW / 2` for sums and
  `1 / 2` for means; total colony variance includes twice that covariance.

Then read **SIMplyBee implementation**, the **sum** and **mean** examples, and
**Two mating designs: what have we actually simulated?**

The two mating designs are shared versus distinct DPQs across colonies. Both
use random worker allocation to fathers; this is not a comparison of random
versus exactly balanced worker allocation.

Pay particular attention to the final coefficient table. It distinguishes:

- the coefficient from expected family counts;
- the coefficient from actual simulated worker parentage in one colony;
- the empirical worker-group variance ratio across the apiary.

Knowing the pedigree exactly does not make its coefficient an exact realised
finite-genome variance. Shared DPQs also induce covariance between colonies,
which affects sample variance within the apiary. This is why the analytical
mapping provides starting values and the calibration measures the actual design.

Environmental deviations are independent between bees in these examples.
Within-bee environmental correlation does not create environmental covariance
between the colony queen and her workers.

**4. Inspect the prototype — follow the functions in this order.**

Open [colonyVar_calibration.R](colonyVar_calibration.R).

| Function | What to look for |
| --- | --- |
| `runCalibration()` | The complete sequence: targets → mapping → traits → colonies → measurement → scaling → comparison. Start here. |
| `makeReference()` | The explicit mating packages and the shared/distinct-DPQ choice. |
| `colonyComponents()` | Queen variance, worker-group variance, covariance, correlation, total genetic variance, and environmental and phenotypic diagnostics. |
| `refreshBees()` | Refreshing all castes and the fathers stored inside queens while preserving environmental deviations. |

Within `runCalibration()`, compare the three state-management routes:

- **Retained:** keep genomes and colony membership, change QTL effects, then
  recompute stored genetic values. Environmental deviations are retained and
  EBVs are cleared.
- **Replay:** restore a checkpoint containing `SP`, the base population and the
  random-number state; rescale and repeat the same colony-generation steps.
- **Fresh:** restore the same base state, rescale, and use different random draws.

Deleting colony variables alone would leave counters and caste information in
mutable `SP`. The checkpoint restores that state too. Any other live populations
used later must also have their genetic values refreshed.

The prototype assumes additive traits, fixed worker counts and CSD switched off.
It calibrates genetic variance. It does not force exact realised environmental
or phenotypic variance, and it should not be applied repeatedly through selection
generations to erase the changes caused by selection and drift.

**5. Check the evidence, then decide what to change next.**

The [results CSV](colonyVar_calibration_results.csv) contains eight scenarios:
two aggregations × two mating designs × two calibration objectives. For each,
compare `target`, `before`, `retained`, `replay` and `fresh` rows.

The [validation script](validate_colonyVar_calibration.R) checks that refreshed
values agree with direct QTL-genotype calculations, that genomes/IDs/residuals
are preserved, and that new offspring inherit the rescaled effects. This checks
the underlying model as well as the reported colony summaries.

The [plan and verification record](colonyVar_calibration_plan.md) records the
scope and checks: both vignettes rendered, 790 package assertions passed, and
the full package check had zero errors, zero warnings and three notes. F2 and
`dev/` are excluded from package builds, so their separate checks matter.

For review, I suggest deciding these points first:

1. Should the first public helper target total genetic variance, separate
   component variances, or offer both explicitly?
2. Should the default reference be the actual starting colonies or a larger
   calibration population followed by fresh starting colonies?
3. Is preserving environmental deviations and clearing EBVs the right default
   when retaining existing bees?
4. Does F2 retain the teaching progression you want, and where should we show
   more intermediate numerical calculations?
5. Should joint calibration of variances and correlation be the next scientific
   extension, or should we first package and document the current workflow?

The older [aspiration notes](variance_ind_col_aspiration_goal.md) and
[model specification](variance_ind_col_model_specification.md) provide deeper
background. They can wait until after this first reading; the current calibration
plan is the implementation record for this pass.

**To run an example yourself**, start R in the task worktree's package root:

```r
devtools::load_all()
source("dev/colonyVar_calibration.R")

example <- runCalibration(
  workersFUN = "sum", design = "shared", seed = 49L, mode = "total"
)
round(example$results, 4)
rbind(initial = example$initialVar, calibrated = example$calibratedVar)

# Compare the alternative objective using the same simulation seed.
components <- runCalibration(
  workersFUN = "sum", design = "shared", seed = 49L, mode = "components"
)
round(components$results, 4)
```

Each result returns its own calibrated `SP`, refreshed base population and
reference apiary together. Keep these together when continuing a simulation.
To run all scenarios and the additional validation from the shell:

```sh
Rscript dev/colonyVar_calibration.R
Rscript dev/validate_colonyVar_calibration.R
```

The first command also regenerates the results CSV. Local rendered HTML copies
are outside the repository; instructions to render F2 again are in
[dev/README.md](README.md).
