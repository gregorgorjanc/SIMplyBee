# Brascamp and Bijma (2019)

Status: existing project reading notes reorganised on 2026-12-23. Scientific
claims and equation references have not been rechecked against the PDF in this
organisation task; these notes do not validate the implementation.

[Paper PDF](../../../../local-literature/brascamp2019Note.pdf) ·
[Bibliography](../../../inst/REFERENCES.bib) · [Index](../README.md)

## Existing source notes and interpretation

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

## SIMplyBee connections and open work

Consult the [working model](../../variance_ind_col_model_specification.md),
[research plan](../../variance_ind_col_plan.md), and
[calibration reading guide](../../colonyVar_calibration_reading_guide.md).
The public mappings live in [Functions_L0_auxilary.R](../../../R/Functions_L0_auxilary.R)
and their regression coverage in [test-variance-mapping.R](../../../tests/testthat/test-variance-mapping.R).
Before changing an equation, verify its cited source and distinguish source
results from SIMplyBee-specific assumptions and numerical validation.
