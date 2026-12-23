# API review before 1.0 (issue #13)

For the maintainer, 2026-12-21. It describes qtpR 0.2.0 at commit 1d9a567. Every rename, removal or changed default below was written as a proposal; the next paragraph says what was decided.

**Done since, on the same branch as this file** (none of it renames or removes anything, or changes a score): the defect of section 5; the help text of decision 3 (a); decision 8 (a); decision 9 (a); four of the five smaller points; and, from section 4, `cran-comments.md` (a draft) and the README links. **Decided 2026-12-22:** the maintainer accepted decisions 1, 2, 4, 5, 6, 7, 10 and 11 as recommended, and in decision 3 that `?qtp` promises the columns it names for 1.x (pull request 59).

Sources: `NAMESPACE`, `_pkgdown.yml`, `R/`, `man/`, the vignettes, the tests, and the earlier rulings in `tools/decisions-v0.1.0.md` (D2, D6, D7, D10). No file in `tools/` is named release plan or has a section 5.1. For the scope of this review I used the text on #13 in the plan of issue #48.

Line numbers refer to 0.2.0. "Seen" means that I ran the code; the last section lists the runs.

## 1. Summary

* The package exports 33 functions. 15 are "keep" with no change to the interface (one of them has a defect, see section 5). The other 18 are touched by at least one of the 11 decisions below. Many of those keep their name and change one argument, one message or one help page.
* The first decisions to take are the default `tau = 0` of `qtp_accuracy()` (1), the rule for old names (2), which the other removals and renames depend on, and what is promised about a fit (3).
* Two proposals reopen D7, which keeps the legacy functions exported: the three `hq_*()` wrappers (5) and `qtp_plot()` and `qtp_table()` (6). The scores themselves stay in `qtp_hq()`.
* All 33 functions have a help page with an example and a return section. `hq_original()` is the only one that no example calls.
* `qtp_report()` had a defect, found on the way: for review fits with more than one relation the table was malformed (section 5; fixed).
* For CRAN, two examples take more than 5 seconds (section 4). I found no undeclared package.

## 2. Decisions

### Decision 1. Should `qtp_accuracy()` keep the default `tau = 0`?

**Now.** `R/accuracy.R:44` has `delta_se = 0, tau = 0`. The help says so and advises an estimate (lines 25-29). `qtp()` uses `tau = "relation"` (`R/program.R:598`), and `qtp_compare()` has had no default since 2026-12-19: it stops and points to `qtp_tau()` (`R/checkpoints.R:236-242`).

**Problem.** A user who leaves `tau` out scores as if there were no heterogeneity, and gets no message. Seen:

| Data | `tau` | 95% coverage | Mean z² | Mean CRPS | Mean log score |
|---|---|---|---|---|---|
| TPB sheet, 267 scored rows, `delta_se` of the sheet | left out | .434 | 77.02 | .1007 | −36.020 |
| the same | tau of the `qtp()` fit | .888 | 1.42 | .0884 | .430 |
| 2,000 simulated estimates, true tau .1, SE .08, exact commitment | left out | .764 | 2.71 | .0781 | .250 |
| the same | .1 | .943 | 1.06 | .0745 | .607 |

The simulated rows are one seeded run, as an illustration. (`qtp()` itself gives .963 on the TPB rows, because it also adds the anchor's share of tau² to the commitment's uncertainty.)

**Warrant.** Row SCO-017 of `tools/decision-register.csv` finds no warrant for the default. It cites Higgins, Thompson and Spiegelhalter (2009), who put tau² into the predictive distribution, and derives that coverage falls below .95 whenever tau > 0. It proposes a required argument, or an estimate with a message. The simulation REV-056 led to the removal of the same default in `qtp_compare()`; it did not test `qtp_accuracy()`.

No simulation is needed, because the size of the error follows from the model. Let v be the variance that the interval uses (se² + `delta_se`²) and τ² the true between-study variance. The true predictive variance is v + τ², so a nominal 95% interval covers 2Φ(1.96·√(v / (v + τ²))) − 1. This is .95 when τ = 0, lower for every τ > 0, and falls as τ grows: .87 when τ is .8 times √v, .83 when they are equal, .62 when τ is twice √v.

**Options.**
* (a) No default: stop with the message that `qtp_compare()` gives.
* (b) Default to `qtp_tau(estimate, se)` with a message. The function would then depend on which rows are passed together, and one row gives `NA`.
* (c) Keep 0.

**Recommendation: (a).** Two functions that score the same quantity then ask for the same thing, and a stated `tau = 0` still works.

**Cost.** Calls without `tau` stop. In the repository these are `R/program.R:371` and the calls in `tests/testthat/test-accuracy.R` at lines 10, 15, 21, 26 and 27. The README, the vignettes and the scripts under `studies/` and `tools/` all pass `tau`. Way: one version warns and uses 0, then 1.0.0 stops.

**Not proposed.** `delta_se = 0` here, and `predecessor_se = 0` and `revised_se = 0` in `qtp_compare()`, can stay. Zero is the right statement for an exact theory value, and a blank cell already gives `NA`. SCO-016 tested blank cells in `qtp()`; no simulation tested these defaults. `qtp_hq()` differs, with `delta_se = NA` (`R/qtp.R:107`).

### Decision 2. How do old names leave the package?

**Now.** D6 says that renames after the first release need a deprecation cycle, but not how long it is. `exclude_founders` in `qtp()` still works with a warning (`R/program.R:602, 614-620`).

**Problem.** Without a rule, old names stay for years, or go without notice.

**Options.**
* (a) One version before 1.0 (for example 0.3.0) warns with base R's `.Deprecated()`, and 1.0.0 removes.
* (b) Remove at once in 0.3.0.
* (c) Keep the old names with a warning during 1.x.

**Recommendation: (a).** It follows D6 and needs no new package. The first version on CRAN then carries no old names. `exclude_founders` has warned since before 0.1.0 (`NEWS.md:272`), so it could go at 1.0.0 too.

**Cost.** One extra version, and a test of the warning for each old name. For `exclude_founders`: the code named above, its help entry (line 583) and one test (`test-program.R:463`). Frozen study scripts that use an old name need the package version they were run with, as `tools/decisions-v0.1.0.md:65` already says for the changes of 2026-12-19.

### Decision 3. Which parts of a fit are promised to stay?

**Done.** `?qtp` now names every column, and a test compares the columns with a fixed list and with the help page. The other four pages name what they had left out. Decided 2026-12-22: the columns that `?qtp` names keep their names and meaning in all versions 1.x.

**Now.** `?qtp` describes the result as "`rows` (the data with commitments, inclusion flags and all scores) and the settings" (`R/program.R:585-589`). `?qtp_reviews` names every column.

**Problem.** The help tells users to work with `fit$rows` (for example `?qtp_compare`), so its columns are part of the interface. Seen:
* `qtp()` adds 35 columns to `rows`. `?qtp` does not name 25 of them. `crps`, `included`, `skill_crps` and `signed_error` are among those.
* `ref_delta`, `ref_delta_se`, `ref_log_score` and `ref_crps` are also not named in the pages of `qtp_founders()`, `qtp_hq()`, `qtp_accuracy()`, `qtp_aggregate()` and `qtp_trajectory()`.
* `?qtp_check` does not name the column `untested_cutoff` of `flags` (`R/check.R:498-505`).
* `?qtp_aggregate` does not name `anchor_type`, `skill_log_se` and `skill_crps_se`.
* `?qtp_compare` does not name `measure`, `clusters` and `total`, which `summary()` returns.

**Options.**
* (a) Name every column in the help. State which are promised for 1.x and which are internal (`fit$linear` is marked internal only in a code comment, `R/reviews.R:5`).
* (b) Promise only the output of functions, and tell users not to read `fit$rows`.
* (c) Leave it.

**Recommendation: (a).** Users already read `fit$rows`, and the package's own examples do.

**Cost.** Help text only, and nothing breaks. A test could compare the column names with a fixed list, so that a later change is noticed.

### Decision 4. Should five thresholds without a use be removed?

**Now.** `qtp_check_thresholds()` lists `sens_coverage` and `sens_skill_se` (`R/check.R:629`), `pit_serious` (633), `dev_serious` (637) and `flip_serious` (639). The help says that they have no effect and are kept so that existing code runs (lines 268, 322-324, 612-614).

**Problem.** A user can set them, gets no message, and may think that a check was made stricter or looser. Seen on the TPB fit:
* `sens_*`: 0 and 100 give the same result as the defaults. No code reads them.
* `dev_serious`: 0, 2.01 and 100 give the same result. The code first skips every value up to `dev_warning` (line 2416), and both levels then give the same note.
* `pit_serious`: no effect while it is stricter than `pit_warning`. If it is looser, it does turn "ok" into a note, which the help does not say. (Corrected 2026-12-22: `flip_serious` was named here too, but `flip_warning` must be passed first.)

**Options.**
* (a) Keep them.
* (b) Warn in one version when one is given, and remove them at 1.0.0.
* (c) Remove them now.

**Recommendation: (b).** An unknown threshold already stops with "Unknown threshold(s)", so after removal the user gets a clear answer. If a later simulation supports a second level, it can come back with a warrant.

**Cost.** This changes the choice of 2026-12-19 to keep `sens_*`, which is listed there as open for confirmation (`tools/decisions-v0.1.0.md:54`). Tests at `test-check.R:735, 741, 748, 1036`, the table and text in `?qtp_check`, and three lines of code that choose the severity. `studies/sim3-defaults/CHB-016/verdict.R` only prints the two `sens_*` names.

### Decision 5. Keep `hq_original()`, `hq_signed()` and `hq_bayes()`?

**Now.** Three wrappers (`R/program.R:835, 841, 847`) each return one column of `qtp_hq()`. They are the only exported functions without the `qtp` prefix.

**Problem.** Seen:
* They equal the columns `hq_positive`, `hq_signed` and `log_bf`. `hq_original` and `hq_positive` are two names for one score.
* The fourth argument is `alpha` in `hq_original()` and `hq_signed()`, but `delta_se` in `qtp_hq()`. For example `hq_original(.2, .1, .2, .2)` gives 2, and `qtp_hq(.2, .1, .2, .2)$hq_positive` gives 0.
* `hq_bayes()` without `delta_se` stops, while `qtp_hq()` returns `NA`.
* No test calls the first two.

**Options.**
* (a) Keep them.
* (b) Deprecate all three and point to the columns of `qtp_hq()`.
* (c) Rename them to `qtp_hq_*()`.

**Recommendation: (b).** `qtp_hq()` gives the same numbers, so no legacy score is lost, and there is one name less to learn per score.

**Cost.** This reopens D7. Changes: the advice text of `qtp_check()` (`R/check-print.R:70`) and its test (`test-check-print.R:134-145`), README lines 194, 197 and 205, `tools/validate-notebook.R:36-38`, and `_pkgdown.yml`. No script under `studies/` calls them.

### Decision 6. Replace `qtp_plot()` and `qtp_table()` by a `plot()` method?

**Now.** `qtp_plot()` (`R/workflow.R:399`) and `qtp_table()` (432) take the output of `qtp_periods()` (`R/qtp.R:153`) or `qtp_trajectory()` (`R/program.R:1004`). The class `qtp_trajectory` has a print method but no plot method.

**Problem.** Seen:
* `plot(qtp_trajectory(fit))` draws a scatterplot matrix of all nine columns, because the method for data frames is used.
* `qtp_plot(fit)` stops, although the name suggests that it plots any qtpR object.
* The y axis says "Sum of scores" for every score, also for CRPS skill.
* `qtp_table()` is `knitr::kable()` on six columns.
* Neither is used in a vignette or in the README. Each has one test.

**Options.**
* (a) Keep them.
* (b) Add a `plot()` method for `qtp_trajectory` that names the score. Give the output of `qtp_periods()` a class with the same method. Deprecate `qtp_plot()` and `qtp_table()`. Keep `qtp_periods()`.
* (c) As (b), and deprecate `qtp_periods()` as well.

**Recommendation: (b).** `plot(x)` is what R users try first. `qtp_periods()` is the only function that sums scores by year without a fit, and `tools/reproduce.R` uses it.

**Cost.** This also touches D7, because the three functions are in the legacy section of the reference. One new method with its test, a class for the output of `qtp_periods()`, and changes to `test-workflow.R:72-77` and `_pkgdown.yml`.

### Decision 7. Align the names in `qtp_sensitivity()`?

**Now.** For `qtp()` fits the first column is `policy` (`R/program.R:1206`). For review fits the same thing is called `holdout` (`R/review-methods.R:449`), which is also the argument name in `qtp()` and `qtp_reviews()`. The argument `thresholds` (line 1190) is a vector of error rates, while `thresholds` in `qtp_check()` is a named list of cut-offs.

**Problem.** Code written for one fit type fails on the other, and one argument name has two meanings.

**Options.**
* (a) Rename the column to `holdout` and the argument, for example to `error_rates`.
* (b) Rename only the column.
* (c) Leave both.

**Recommendation: (a).** Both changes are in one function and can be announced together.

**Cost.** A column cannot warn. For one version both columns could be returned, with a line in `NEWS.md`. The old argument can warn. Uses: `test-program.R:4-8, 151, 157, 159, 481`, `test-review-methods.R:358`, `vignettes/getting-started.Rmd:79, 83`, and the saved snapshot of `test-regression.R`, which has to be rebuilt.

### Decision 8. Name the argument in the "column not found" messages, or rename `effect`?

**Done as (a).** The message now ends with, for example, `effect = "its name"`.

**Now.** `qtp()`, `qtp_prepare()`, `qtp_samples()` and `qtp_reviews()` take the column name of the estimate as `effect =`. The default column, the template and the vector functions say `estimate`. Likewise `source`, `sample` and `paper` stand for `source_id`, `sample_id` and `paper_id`.

**Problem.** Seen: `qtp()` on a sheet with the effect in column `r` stops with "Column(s) not found: estimate (looked for 'estimate')". Following that text, `estimate = "r"` stops with "unused argument". `effect = "r"` works. The same happens with `source_id`. `qtp_samples()` already prints the argument name ("effect (looked for 'estimate')").

**Options.**
* (a) Keep the names, and let `qtp_prepare()` (`R/program.R:98-104`) print the argument and how to use it, for example `effect = "your column"`.
* (b) Rename `effect` to `estimate` in the four functions, with `effect` as a deprecated name.

**Recommendation: (a).** The message is what misleads. The short names form one pattern (`effect`, `source`, `sample`, `paper` name columns), and renaming only `effect` would leave the other three.

**Cost.** (a): one message. `test-program.R:78` expects "looked for 'estimate'" in it. Nothing breaks. (b): four signatures, about 25 test lines, the help and README line 647.

### Decision 9. Guard against a sheet type given as a path?

**Done as (a).**

**Now.** `type` is the third argument of `qtp_read(path, encoding, type)` (`R/workflow.R:70`) and `qtp_template(path, overwrite, type)` (372).

**Problem.** Seen: `qtp_template("samples")` writes the *effects* template to a file named `samples` in the working directory, without a message. `qtp_read(path, "samples")` stops with a message about encodings.

**Options.**
* (a) Stop when `path` in `qtp_template()` is one of the four type names, and say `type = "samples"`. Let `qtp_read()` say the same.
* (b) Move `type` to the second place in both.
* (c) Leave it.

**Recommendation: (a).** It prevents the mistake and changes no call that works as meant. (b) would not help `qtp_template("samples")`.

**Cost.** Two checks and two tests. A file named exactly `samples`, without an extension, would need another name.

### Decision 10. Should `qtp_founders()` ask for the commitment rule?

**Now.** `qtp_founders()` uses `commitment = "provided"` when nothing is given (`R/program.R:198`). `qtp()` stops and asks for a choice (603-605).

**Problem.** The same argument is required in one function and silent in the other. A user needs the function only to look at commitments before scoring. Seen on the TPB sheet: every column it returns is also in `qtp(...)$rows`, with the same values. No vignette or README example calls it.

**Options.**
* (a) Keep it, and require `commitment` as `qtp()` does.
* (b) Stop exporting it, and move its help text to `?qtp`.
* (c) Leave it.

**Recommendation: (a).** Its help page holds the rules for ties and for the anchor's share of tau², which other pages link to, and `studies/sim3-defaults/SCO-016/run.R` calls it.

**Cost.** Calls without `commitment` warn in one version and stop at 1.0.0. The example, the test and the study script all pass it.

### Decision 11. Drop the argument `ci_tol` of `qtp_check()`?

**Now.** `ci_tol` can be given as an argument and as `thresholds = list(ci_tol = )`. The argument wins when both are given (`R/check.R:487-490, 719-723`). No other threshold has its own argument.

**Problem.** Two ways to set one number, and a rule to remember about which one counts.

**Options.** (a) Deprecate the argument. (b) Keep it.

**Recommendation: (a).** `qtp_check()` has 11 arguments besides the fit. This one has a full replacement.

**Cost.** Two tests (`test-check.R:734, 768`) and the help. The other arguments can stay. `B` (rows drawn for the PIT tests) and `draws` in `qtp_progress()` (draws of a null model) count different things, and the help says that `level` is only for the interval of tau.

### Smaller points, no decision needed

None changes a score. Done: the first three (`qtp_tau()` now warns about what it leaves out and stops for text; `qtp_accuracy()` names the columns `covered_97.5` and `covered_99.5`), and the fifth through decision 3. The fourth needs nothing.

* `qtp_diagnostics()` and `qtp_sensitivity()` say "Supply a fit returned by qtp()", but also accept `qtp_reviews()` fits (`R/program.R:928-930`). The same text is used by `qtp_aggregate()` and `qtp_trajectory()`. `qtp_check()` names both.
* `qtp_tau()` drops rows with a negative or zero SE without a message, and returns `NA` for text input (`R/accuracy.R:95-108`). `qtp_accuracy()` stops for a negative SE.
* `qtp_accuracy(levels = .975)` would name its column `covered_98`, and `.995` becomes `covered_100`. The names are rounded, so two close levels give one column: `levels = c(.95, .954)` returns only `covered_95`.
* `cluster` is a vector in `qtp_compare()` and a column name in `qtp_versions()`. Both help pages say so.
* The mean log-score difference is called `skill_log`, `log_gain`, `log_score_gain` or `log` in different tables. Naming them in the help (decision 3) may be enough.

## 3. All exported functions

"Tests" is the number of direct calls in `tests/`. "Shown in" lists vignettes (gs = getting-started, itt, proc = procedure, when = when-to-use) and the README when the function is named there. "Result" is "keep" or the number of the decision.

| Function | Tests | Shown in | Result |
|---|---|---|---|
| `hq_bayes()` | 2 | README | 5 |
| `hq_original()` | 0 | README | 5 |
| `hq_signed()` | 0 | README | 5 |
| `qtp()` | 160 | gs, proc, when, README | keep the name; 2 (`exclude_founders`), 3, 8 |
| `qtp_accuracy()` | 13 | proc, README | keep the name; 1 |
| `qtp_aggregate()` | 22 | gs, itt, proc, README | keep; 3 (help) |
| `qtp_check()` | 70 | itt, proc, when, README | keep the name; 3 (help), 11 |
| `qtp_check_thresholds()` | 4 | proc | keep the name; 4 |
| `qtp_compare()` | 22 | gs, proc, README | keep; 3 (help) |
| `qtp_decompose()` | 18 | gs, itt, proc, README | keep |
| `qtp_diagnostics()` | 27 | gs, itt, proc, README | keep |
| `qtp_fisher_z()` | 13 | gs, proc, README | keep |
| `qtp_founders()` | 1 | when (text) | 10 |
| `qtp_hq()` | 11 | proc, README | keep |
| `qtp_membership()` | 15 | gs, proc, README | keep |
| `qtp_overlap()` | 8 | gs, README | keep |
| `qtp_periods()` | 4 | none | 6 (kept, with a class) |
| `qtp_plot()` | 1 | none | 6 |
| `qtp_prepare()` | 8 | none | keep the name; 8 |
| `qtp_progress()` | 53 | gs, itt, proc, README | keep |
| `qtp_read()` | 52 | gs, itt, proc, README | keep the name; 9 |
| `qtp_report()` | 7 | proc | keep; see section 5 |
| `qtp_reviews()` | 37 | gs, itt, proc, when, README | keep |
| `qtp_samples()` | 31 | itt | keep |
| `qtp_se_from_ci()` | 13 | gs, proc, README | keep |
| `qtp_sensitivity()` | 17 | gs, README | keep the name; 7 |
| `qtp_simulate()` | 7 | none | keep |
| `qtp_simulate_reviews()` | 46 | gs, README | keep |
| `qtp_table()` | 1 | none | 6 |
| `qtp_tau()` | 6 | gs, README | keep |
| `qtp_template()` | 20 | gs, proc, README | keep the name; 9 |
| `qtp_trajectory()` | 20 | gs, README | keep the name; 6 |
| `qtp_versions()` | 45 | proc, README | keep |

`qtp_prepare()` could be internal, because `qtp()` calls it. I propose to keep it: it checks a sheet before scoring, as `qtp_samples()` does for study-level sheets. `qtp_simulate()` is not shown in a vignette, but the examples of eight other help pages use it.

## 4. What is left for CRAN

**Files.** `cran-comments.md` did not exist; a draft is now in place, to be completed with the runs on the submitted version. `.Rbuildignore` already lists it. The maintainer address (D2) is settled.

**Examples.** From the log of the last release check of 0.2.0 (`R CMD check --as-cran`, R 4.6.2, Windows, Status OK), which I read and did not repeat:

| Part | Time | Remark |
|---|---|---|
| examples | 44 s | one above 5 s: `plot.qtp_fit`, 9.1 s elapsed, 2.5 s of processor time (it loads ggplot2 for the first time) |
| examples with `--run-donttest` | 61 s | also `qtp_check`: 14.8 s elapsed, about 9 s of processor time. It is in `\donttest{}` |
| tests, with those skipped on CRAN | 11 min | |
| rebuilding the vignettes | 142 s | |

A smaller example in `plot.qtp_fit` and a smaller `B` or data set in `qtp_check` would bring both below 5 seconds or closer to it.

**Tests as CRAN runs them.** I ran the test files one by one with the 13 `skip_on_cran()` calls active: 256 s of processor time in all, with no failure. `test-check.R` takes 64 s, `test-program.R` 48 s and `test-progress.R` 21 s. The computer was busy, so elapsed times say little. Running the code of the four vignettes took 86 s of processor time, of which `procedure.Rmd` took 50 s. As I remember it, CRAN asks for short checks and its Windows check comments on a total above ten minutes; the current policy page should be read before submission. If the total has to fall, more tests in `test-check.R` and `test-program.R` could be skipped on CRAN, and `procedure.Rmd` could use fewer draws.

**Packages.** I found no use of an undeclared package. R's own check functions report none for the code and the tests, and the release check passed the same step for the vignettes. `ggplot2` and `knitr` are suggested packages and are asked for before use. `clubSandwich` appears only in a comment in a test.

**Links in the README.** 37 of the 46 relative links in `README.md` (34 distinct files) point to `tools/`, `studies/`, `data-raw/` and other files that are not in the built package. The incoming check of R 4.6.2 has a step that lists such links. Done: they are now full GitHub addresses.

**Spelling.** With the package's word list, six words are reported in the help and `NEWS.md`: Cochrane, Deeks, robumeta, README's, fd and md. None is a typing error.

**Not yet done, and not done here.**
* The CRAN incoming checks (links, spelling of DESCRIPTION, size) are switched off in `tools/check-release.sh`, so they have not been run. They need a network.
* The coverage gate of D10. Done: `test-coverage.yaml` now fails below 85%, as D10 decided. The tests run 99.7% of the lines; most of the 15 that are left are guards that no input reaches.
* The full set of GitHub checks, started by hand on the version to be submitted. It passed for 0.2.0 on 2026-12-21, according to `NEWS.md`.
* A statement in `cran-comments.md` on the two licenses (GPL-3 for the code, CC BY 4.0 for the data; `LICENSE.note`), since `DESCRIPTION` names only GPL-3.

## 5. A defect found on the way

`qtp_report()` returns a malformed table for review fits with more than one relation. `fit$paper_cor_used` has one value per relation, so the settings text in `R/report.R:52` becomes a vector and `rbind()` (line 89) adds a column. Seen on the bundled integrated threat example: the result has five columns, the last with the name `NA`; in row 5 the column `from` holds a second settings text; and R warns that "number of columns of result is not a multiple of vector length". The test in `test-report.R` for review fits gives this warning and passes, because it does not check the names of the result. **Fixed:** the values are listed with their relations, and the tests check the shape of the table.

## 6. What was run

All runs used a copy of the 0.2.0 sources, loaded with `pkgload::load_all()` under R 4.6.2 on Windows.

* `qtp_accuracy()` with and without `tau`, on the TPB rows and on simulated rows (decision 1).
* The columns of the returned objects against the words in the matching help pages, for the main functions (decision 3). A name counted as documented when it occurs anywhere in the page.
* `qtp_check()` on the TPB fit (the sheet before the corrections, from the test fixtures), with extreme values for the five thresholds, and for `flip_serious` and `pit_serious` also in the wrong order (decision 4).
* The three `hq_*()` wrappers against `qtp_hq()`; `plot()`, `qtp_plot()` and `qtp_table()`; the messages for a renamed column; `qtp_template("samples")`; `qtp_founders()` against `qtp(...)$rows` (decisions 5, 6, 8, 9, 10).
* Every test file without the tests skipped on CRAN, and the code of the four vignettes, for their times. The spelling check, the links in the README, and R's check for undeclared packages.

Not run: `R CMD check` (its log was read), test coverage, the incoming checks, any other operating system or R version, and a search for other packages that use qtpR.
