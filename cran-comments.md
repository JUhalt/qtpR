# Submission of qtpR

This is a new submission.

## Test environments

All on 2026-12-23, with version 1.0.0:

* Windows 11, R 4.6.2 (local, `tools/check-release.sh`)
* GitHub Actions: Windows, macOS and Ubuntu with the released R; Ubuntu with the development version, the previous release and R 4.5.0, the declared minimum

## R CMD check results

0 errors, 0 warnings, 0 notes in the local run and on GitHub Actions.

The CRAN incoming checks, run locally, gave two notes:

* New submission.
* Math rendering in the HTML manual was not checked, because V8 is not installed on that computer.

## Notes for the reviewer

* **Licenses.** The code is under GPL-3. The bundled data (`inst/extdata`) are effect sizes that were extracted from published articles; they are offered under CC BY 4.0, as `LICENSE.note` says. No text, table or figure of an article is included.
* **Words that a spelling check may report.** Names (Witte, Cochrane, Deeks) and terms of the field: "prequential" (each forecast uses earlier data only), "CRPS" (continuous ranked probability score), "hypothesis-quality" and "theory-quality" (the names of the indices of the cited article).
* **Run time.** Tests that take long are skipped on CRAN with `skip_on_cran()`. They run on GitHub Actions and before each release.
* **Files.** The package writes a file only where the user gives a path (`qtp_template()`). Examples, tests and vignettes write to the temporary folder only.
* **Internet.** No function uses the internet.

## Reverse dependencies

There are none.
