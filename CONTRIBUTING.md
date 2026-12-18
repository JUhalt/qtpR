# Contributing to qtpR

Thanks for helping. qtpR is a research tool, so a report that a result is wrong is as welcome as new code.

## Reporting a problem

Open an [issue](https://github.com/JUhalt/qtpR/issues) with:

- a small example that shows the problem (the [reprex](https://reprex.tidyverse.org) package helps);
- the output of `packageVersion("qtpR")` and `R.version.string`;
- for an assumption check, the output of `print(qtp_check(fit), detail = TRUE)`.

## Reporting a data problem

Each bundled data set documents where its values come from (`inst/extdata/tpb-ib/README.md`, `inst/extdata/itt/README.md`, and the build scripts in `data-raw/`). To report a wrong value, give the source, page, table and row. The maintainer checks the source before changing anything, and every correction is listed in `NEWS.md`. Bundled values are never changed silently.

## Proposing a change

1. Open an issue first for anything beyond a small fix, so the approach can be agreed.
2. Fork the repository and work on a branch. Open the pull request against `main`.
3. Add tests (testthat, 3rd edition) for the change. Run them with `devtools::test()`.
4. Document new or changed arguments with roxygen2 and run `devtools::document()`.
5. Add a line to `NEWS.md`, under the development version at the top.
6. `R CMD check --as-cran` must give 0 errors and 0 warnings.

Keep the package light: it imports only `stats` and `utils`, and new hard dependencies need a strong reason.

## Changes that alter scores

`tests/testthat/test-regression.R` keeps a snapshot of `qtp()` results and checks them to a relative tolerance of 1e-10. A change that moves any score must:

- say why in the pull request and in `NEWS.md`;
- update the snapshot in the same pull request.

The validation simulation in `studies/sim2-validation` ran on a frozen build, named by the git tags `sim2-validation-2026-12-05` and `sim2-reviews-2026-12-05`. Its results describe that build. A later change to a function it covers is a new version, and `NEWS.md` says so. It never changes the frozen code or its results.

## Code of conduct

Please note that this project is released with a [Contributor Code of Conduct](CODE_OF_CONDUCT.md). By contributing to this project, you agree to abide by its terms.
