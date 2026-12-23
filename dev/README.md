# Development work

`dev/` is excluded from R package builds.
Keep automated tests in `tests/testthat/` and
user-facing examples in `vignettes/`.

## Individual and colony variances

- [Aspiration and calibration proposal](variance_ind_col_aspiration_goal.md):
  the colony-level target, scaling options, and proposed trait-initialisation function.
- [Plan](variance_ind_col_plan.md): completed work and remaining tasks.
- [Model](variance_ind_col_model_specification.md): equations, assumptions,
  benchmarks, and proposed extensions beyond the current API.
- [Simulation design](variance_ind_col_experimental_design.md): the planned
  finite-genome validation experiment; not implemented yet.
- [Paper notes](variance_ind_col_paper_summaries.md): source-specific findings.
- [Independent model checks](variance_ind_col_validate_model.R) and
  [recorded results](variance_ind_col_model_checks.txt): algebra and Gaussian
  moment checks, separate from package tests and genome-based validation.
- [Exploratory script](variance_ind_col_testing.R): Jana's simulation starting
  point; it does not implement the planned validation experiment.

Run from the package root:

```sh
Rscript -e "devtools::test(filter = 'variance-mapping')"
Rscript dev/variance_ind_col_validate_model.R
```

The [F2 vignette](../vignettes/F2_Variance_calculations.Rmd) demonstrates the
supported mappings. References live in [inst/REFERENCES.bib](../inst/REFERENCES.bib);
PDF provenance lives in [literature/README.md](../literature/README.md).

F2 is also currently excluded from package builds. Render it explicitly from a
fresh R session at the package root (choose an output directory outside sources):

```r
devtools::load_all()
rmarkdown::render(
  "vignettes/F2_Variance_calculations.Rmd",
  output_dir = tempdir(), envir = new.env()
)
```
