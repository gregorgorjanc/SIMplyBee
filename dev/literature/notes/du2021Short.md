# Du, Bernstein, Hoppe and Bienefeld (2021)

Status: existing project reading notes reorganised on 2026-12-23. Scientific
claims and equation references have not been rechecked against the PDF in this
organisation task; these notes do not validate the implementation.

[Paper PDF](../../../../local-literature/du2021Short.pdf) ·
[Bibliography](../../../inst/REFERENCES.bib) · [Index](../README.md)

## Existing source notes and interpretation

**Short-term effects of controlled mating and selection on the genetic variance
of honeybee populations.** Key: `du2021Short`; DOI `10.1038/s41437-021-00411-2`.

The additive infinitesimal model uses individual maternal/direct covariance V_A.
Eqs. 6–8 express inheritance on a transmitted haploid drone scale, V_A/2 without
selection, versus diploid queen covariance V_A. Worker means assume equal mate
contributions and sufficiently many workers to average maternal segregation.

Unselected, unrelated drones give worker-mean covariance
`[1/4+1/(2*n_D)]*V_A` (Eqs. 13–15). With controlled mating (Eqs. 16–18):

```text
C = [p+(1-p)*a_DPQ]/4
W = 1/4 + 1/(2*n_D) + [(n_D-1)/n_D]*C
Var(worker-group mean) = W*V_A
```

Here p concerns two **distinct mating drones**, unlike worker-pair p2 above.
For n_D=12,p=0.125,a_DPQ=0.32, worker-group variance increases about 31.8%.
This redistributes worker variation between/within colonies without increasing
unselected individual variance. Single-drone and infinitely many unrelated-drone
limits are 3*V_A/4 and V_A/4 for large worker groups (Eqs. 23–24).

| Criterion | Sum of genetic values |
| --- | --- |
| Inheritance | Maternal + direct values of an individual queen |
| Selection | Maternal + direct values of a worker-group mean |
| Performance | Queen maternal value + worker-group direct mean |

Eqs. 19–22 and appendices include selection-induced variance/covariance changes
and the Bulmer effect. Controlled mating can offset reductions in performance
and selection variance without increasing inheritance variance. BeeSim used
500 colonies/year, 20 years, 12 mates, eight DPQs/station, and 200 replicates
for 54 scenarios. Effects depended on mating-station number; a station is a
group of DPQs. These simulations do not establish arbitrary finite-worker,
inbreeding, long-term drift, or selected finite-genome formulas for SIMplyBee.

Numerical reproduction of the unselected benchmark and full notation/scale
reconciliation remain on the plan. Do not substitute these formulas into the
public API as though those extensions were already validated.

## SIMplyBee connections and open work

Consult the [working model](../../variance_ind_col_model_specification.md),
[research plan](../../variance_ind_col_plan.md), and
[calibration reading guide](../../colonyVar_calibration_reading_guide.md).
The public mappings live in [Functions_L0_auxilary.R](../../../R/Functions_L0_auxilary.R)
and their regression coverage in [test-variance-mapping.R](../../../tests/testthat/test-variance-mapping.R).
Before changing an equation, verify its cited source and distinguish source
results from SIMplyBee-specific assumptions and numerical validation.
