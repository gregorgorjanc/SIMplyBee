# Paper notes: individual and colony variances

These are condensed notes on the three core papers, not validation of the
SIMplyBee implementation. Keys refer to [inst/REFERENCES.bib](../inst/REFERENCES.bib);
PDF sources and licences are recorded in [literature/README.md](../literature/README.md).
The [model](variance_ind_col_model_specification.md) holds our working equations.

## Brascamp and Bijma (2014)

**Methods to estimate breeding values in honey bees.** Key:
`brascamp2014Methods`; DOI `10.1186/s12711-014-0053-9`.

- Eq. 1 combines queen effect, worker-group mean, and a colony residual.
  Queens, groups of DPQs, and workers have distinct relationship-matrix roles.
- Clonal drone sperm correlates Mendelian-sampling terms; ordinary diploid
  pedigree sampling with diagonal covariance is insufficient.
- Eqs. 21–23 use p1 (shared father) and p2 (shared DPQ); the general contribution
  formulation precedes its Poisson specialisation. Eq. 24 includes parental
  inbreeding and dam–sire relationship.
- Large-worker approximations omit finite-worker sampling. The colony residual
  does not identify individual queen/worker environmental variances or corE.

## Brascamp and Bijma (2019)

**A note on genetic parameters and accuracy of estimated breeding values in
honey bees.** Key: `brascamp2019Note`; DOI `10.1186/s12711-019-0510-6`.

- Individual genetic variance parameters remain individual-scale even when
  phenotypes are colony records. Eq. 3 scales worker variance by
  `[1+(n-1)*a_ii]/n`, approaching a_ii for large worker groups.
- Eq. 4 gives `a_ii=1/4+p1/2+(p2-p1)/4+(1-p2)*a_ss/4`, where a_ss describes
  distinct DPQ relationships. Unrelated/equilibrium limits are
  `(1+p1+p2)/4` and `(1+p1+p2)/(3+p2)` (Eqs. 5u,5e).
- The 0.32/0.40 examples depend on mating and ancestry assumptions. Equilibrium
  family relatedness is not simply ten generations of population inbreeding.
- Eq. 6a uses queen–worker relationship 1/2. Distinguish colony genetic variance
  and variance-based heritability from heritable variation relevant to selection.

## Du, Bernstein, Hoppe and Bienefeld (2021)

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
