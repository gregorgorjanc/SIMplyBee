# Brascamp and Bijma (2014)

Status: existing project reading notes reorganised on 2026-12-23. Scientific
claims and equation references have not been rechecked against the PDF in this
organisation task; these notes do not validate the implementation.

[Paper PDF](../../../../local-literature/brascamp2014Methods.pdf) ·
[Bibliography](../../../inst/REFERENCES.bib) · [Index](../README.md)

## Existing source notes and interpretation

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

## SIMplyBee connections and open work

Consult the [working model](../../variance_ind_col_model_specification.md),
[research plan](../../variance_ind_col_plan.md), and
[calibration reading guide](../../colonyVar_calibration_reading_guide.md).
The public mappings live in [Functions_L0_auxilary.R](../../../R/Functions_L0_auxilary.R)
and their regression coverage in [test-variance-mapping.R](../../../tests/testthat/test-variance-mapping.R).
Before changing an equation, verify its cited source and distinguish source
results from SIMplyBee-specific assumptions and numerical validation.
