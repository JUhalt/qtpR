# qtpR (development version)

## A check for selective publication

* **`qtp_check()` has the new check `significance_line`.** It asks whether too many results lie just above the line of significance (z = 1.96). This happens when results below the line are published less often. It gives at most a note. It runs by default for `qtp_reviews()` fits, whose samples are single studies. For a `qtp()` fit whose rows are single studies set the new argument `single_studies = TRUE`.
* It looks only at results close to the line. A count of *all* significant results would blame skewed effects.
* It needs many studies. With 120 studies, exact values and SEs of .05 to .15 it found strong selection (1 in 5 results below the line published) in .58 to .86 of simulated programs. With two decimals it found less (.49 to .69), and with smaller SEs, too. Weaker selection is often missed. The message of a clean result says how often strong selection would at least be found in a record like yours; `print(x, detail = TRUE)` shows it.
* Stopping a study once its result is significant gives a note in most records, too. So a note does not show that results are missing.
* Estimates with two decimals need care, because an estimate of .10 with an SE of .05 is always z = 2.00. The check takes this into account. It also finds correlations again that were typed and then changed to Fisher z, and it leaves out results just at p = .05 and p = .01, because "p < .05" is often entered as p = .05. It is skipped if equal values of z are so frequent that they can shift the test. Some ways of entering or converting results still give false findings, for example results entered as 0 because they were "n.s.". `?qtp_check` lists them (`studies/sim24-selection-line` to `studies/sim27-converted-results`).

## Advice about odd studies

* **The advice of the check `outliers` in `qtp_check()` was wrong.** It told you to compare the scores with and without an odd study "in the influence checks". These checks leave out only the scores of a study and keep it in the running average of all later ones. So they can hide that an advantage comes from one study. The advice is now: keep the study in your main result, then leave it out of the data, run `qtp()` or `qtp_reviews()` again, and report both results. The advice of the influence checks says the same for a row, a source, a sample and a paper. No score and no verdict changed.
* `print(qtp_check(fit), detail = TRUE)` names studies that lie far from the rest also when `outliers` passes. A single odd study never sets off this check, but it can move the running average.
* `vignette("when-to-use")` has a new paragraph on one odd study among the earlier ones, and `?qtp_check` says what the influence values leave out.
* The package gets no robust running average. With one earlier study, or two of equal precision, it would be the same as the ordinary one, and there an odd first study does most of its harm (`studies/robust-reference`).

# qtpR 1.2.0

The new function `qtp_test()` asks whether a stated number is right, with a *t* test and a Bayes factor side by side. Two new guides show how to use it. No score, interval or check of 1.1.0 changed.

## A Bayes factor beside the t test

* **`qtp_test()` asks twice whether a stated number is right.** For each commitment it gives the *t* test of the check `commitment_off` and a Bayes factor. The Bayes factor compares the number with other values. Unlike the *t* test it can also support a number. The column `reading` puts both together: off, holds, mixed or not decided. It is the default Bayes factor of a *t* test (Rouder et al., 2009) with the width of the R package BayesFactor, and with one mean per source. Values above 1 favor the number.
* A number needs at least 9 later sources before it can be supported, and about 20 before this happens in most cases. The column `bf_max` says what your data could have shown at best.
* Numbers that were copied from an estimate (`commitment = "earliest"`) are tested only with `copied = TRUE`. Such an estimate does not claim to be the average.
* The new guide `vignette("stated-number")` shows how to read and report the two answers. `qtp_report()` has the new argument `test`.
* The help of `qtp_hq()` now warns against adding its Bayes factors over studies to test a number. When true effects differ, the sum can favor a stated .20 by more than 10 to 1 although the average is 0. The function itself did not change.
* The new guide `vignette("two-theories")` follows two theories that state a number, loss aversion and inequality aversion, from the plan to the report. The data for inequality aversion are in `inst/extdata/inequality-beta.csv`, a short version of an open data set by Nunnari and Pozzi (2026). The data for loss aversion show no license and are not included. The record is in `studies/theory-numbers`.

# qtpR 1.1.0

`qtp_check()` can now test directly whether a commitment is off, and whether a supplied tau fits. Its checks for drift over time (`trend`) and for dependence between estimates (`icc_z`) have new tests, and `coverage_wide` gives a note where it gave a warning. The texts say more exactly what the scores show and what they do not. With your own data, no score or interval of earlier versions changed; the p-values of `trend` and `icc_z` did. The bundled planned-behavior sheet `tpb.csv` changed, and its results changed with it.

## Two new tests in `qtp_check()`

* **Is a commitment off?** The new check `commitment_off` tests each commitment against the mean of its later estimates: a t test with one mean per source, from 3 sources on, corrected for the number of commitments. It gives at most a note, because a commitment that is off is a result. The table `founder` has the new columns `sources`, `source_mean`, `source_lo`, `source_hi`, `commitment_sd`, `p_off` and `p_holm`. This test was chosen by rules fixed before the run (`studies/sim18-direct-test`). With independent sources and normal effects it keeps its level for any SEs and any number of estimates per source. The Knapp-Hartung test of a random-effects meta-analysis rejected right commitments in up to .24 of programs (3 sources, one of them much more precise). With strongly skewed effects the new test rejects too often as well (up to .11). For reviews it uses the SD that `qtp_reviews()` scores with, because the stated SE of a fixed-effect review is too small for this question (`studies/direct-test-reviews`). In the intention-behavior example it rejects one of eight reviews, Van den Putte (1993).
* **Does a supplied tau fit?** The new check `tau_supplied` compares the spread of the estimates with a tau that you supply, and gives the values of one common tau that would fit. The table `tau` then has the columns `Q_supplied` and `p_supplied`.
* `pet` now says in its message how often chance alone gives a finding with your number of relations (about 26% with six). If the estimates are raw correlations, it also says that this alone can give a finding or hide one, because their SE depends on the correlation.

## Unique (partial) effects

* The new guide `vignette("unique-effects")` shows how to score what one variable adds beyond another: as a partial correlation, with the sample size minus the number of covariates, with the functions that exist. It also shows why a unique effect of 0 should be stated for measured scores. If the covariate is measured with error, a part of its effect is left over, and a commitment of 0 is then wrong although the theory is right. The texts no longer say that such effects cannot be scored.
* `qtp_check()`, check `effect_type`: a note when a relation compares partial correlations, semipartial correlations and betas with each other. Before, this passed.

## A new guide: from Lakatos to a score

* `vignette("lakatos")` shows which part of Lakatos's question about progress the package can answer and which part stays your judgment. It explains why a failed prediction counts against the theory together with the assumptions behind the number, and how to state such an assumption as a number. A worked example with made-up studies compares four reactions to one failed prediction. It also says what the scores miss: a correct new prediction earns little, and the first study of a new relation is not scored (`studies/lakatos-example`).

## New pictures

* `plot(fit, type = "benchmark")` draws each commitment of a `qtp()` fit as a line from its year on, with the estimates it had to forecast, and marks those outside their 95% predictive interval.
* `plot()` works on the result of `qtp_check()`. It draws the new test `commitment_off`: each commitment next to the mean of its later sources.
* In the default plot of a review fit the names of the reviews no longer cover each other.

## Two checks that found too much

Two checks of `qtp_check()` gave findings too often although nothing was wrong.

* **`coverage_wide` gives at most a note.** With effects that are not normal, or with SEs that are too large, it warned about a right commitment in up to .61 of programs (`studies/sim17-distributions`). When effects are not normal, a supplied tau does not help: by calculation the rate is up to .68 with the true tau. And the warning seldom came when a stated uncertainty was too wide: in at most .015 of programs with 6 relations of 20 studies and the true tau (`studies/stated-uncertainty`). `ref_coverage_wide` can still warn. It is about the model that both forecasters share, and it finds a supplied tau that is much too large about as often (`studies/supplied-tau-too-large`).
* **`trend` has a new test.** It sorts the sources by year, pairs early with late ones and tests the differences, with one mean per source. For independent sources and normal effects it keeps its error rate with any SEs and any number of estimates per source. It needs 5 pairs. The old test, a meta-regression, found drift that was not there in up to .19 of simulated programs when a few sources were much more precise than the others, and in up to .34 with several correlated estimates per source. With 12 relations it gave a false warning in up to .53 and .85 (`studies/sim19-trend-sources`). The new test finds less: for a drift of .10 per decade over two decades .20 on average instead of .35. So a clean result says little. Sources from the same year are ordered by name and not by SE, because the SE of a correlation or a *d* depends on its value (`studies/trend-ties`). The table `trend` has the new columns `sources`, `pairs`, `pair_trend_per_decade` and `pair_trend_p`. The old columns stay as a description. In `x$flags` the `statistic` of this check is now `pair_trend_per_decade`, and `value` is the new slope. The threshold `min_k_trend_flag` now counts the sources that stand in a pair.

In the bundled planned-behavior data one warning of `coverage_wide` (`PBC_to_Int`) is now a note. `trend` now warns about `SN_to_PBC` (.13 per decade, p = .002; a note before) and gives notes for `SN_to_Beh` and `SN_to_Int`. The completed sheet adds to this: with the sheet of 1.0.0 the new test gives three notes. In the intention-behavior example `trend` still gives a warning (p = .002).

## A better test of dependence

* **`icc_z` has a new test** of whether a source errs in the same direction in different relations. It looks at how far each estimate lies above or below the mean of its relation, swaps above and below for whole relations at random, and counts how often chance gives as much agreement within sources. The old F test passed its cut-off of .025 in up to .158 of programs with independent rows. The new one keeps its level of .05, also with an estimated tau and with few estimates per relation, as long as small studies do not give larger estimates: by proof, and in a simulation with rules fixed before the run (`studies/sim20-check-levels`). `icc_p` is now .05. The check still gives at most a note, because the test is not reliable when small studies give larger estimates.
* **The new test needs at least six relations that are linked by shared sources.** Six are enough to compute it but not to find much: a correlation of .3 was found in .15 to .30 of programs with six relations of five estimates, and in .61 to .90 with 32. With fewer, `icc_z` says that it could not be tested. If the design effect is above 1.25, this is a note that gives it. Otherwise the check is N/A, and the design effect is in `x$dependence`. So it no longer tests the dependence of rows within one relation. In the intergroup-threat example the old test was past its cut-off (p < 1e-6), and in the intention-behavior example it was not (p = .08). Both now give only the design effect (3.4 and 8.1), because they have two relations and one. The bundled planned-behavior data stay past the cut-off (p = .002).
* `pit_commitment` stays at most a note, also with a supplied tau. The same study showed that the test blames right commitments in up to .79 of programs when the supplied tau is 1.5 times the true one. To ask which commitments are off, use `commitment_off`. With few estimates per relation it finds little. If all commitments may be off in the same direction, a t test of the mean error of each source finds more (see `?qtp_check`).
* The random numbers of `qtp_check()` no longer depend on the generator that you have chosen with `RNGkind()`.
* Run `qtp_check()` again on results that you saved with version 1.0.0. The new texts and `plot()` need the new columns.

## The bundled planned-behavior data

`tpb.csv` has 556 rows instead of 501. Eleven rows were corrected and 55 were added. 323 rows are scored instead of 267, in 46 relations instead of 35. The main message stays the same: the first published averages forecast later ones worse than a running meta-analysis does.

| | 1.0.0 | now |
|---|---|---|
| Mean absolute error | .119 | .108 |
| CRPS skill (SE) | −.0209 (.0024) | −.0184 (.0018) |
| Log-score skill (SE) | −.279 (.028) | −.272 (.025) |
| 95% coverage | .963 | .969 |
| Mean z, mean z^2 | −.34, .83 | −.29, .77 |
| Variance-scaled signed TQ | 17.59 | 20.99 |

TQ rises mainly because it is a sum and there are more rows.

These changes were decided in two steps on one day. After the corrections and additions of the first step the CRPS skill was −.0219 (.0021), the coverage .962 and TQ 20.26, with 319 scored rows. The second step is the next three points. Their effects on the scores were known before they were decided.

* **One starting value was set apart.** The commitment for attitude and intention was .65, from Kim and Hunter (1993b). About a quarter of the data behind it, and possibly more, are multiple correlations, by our comparison with an earlier review. They are another kind of statistic and are never smaller than simple correlations. The row stays in the data but is not scored. The next review, Van den Putte (1993), now gives the commitment: .60. This step alone changes the skill from −.0219 to −.0194, and the forecasts for this relation now miss by .12 on average instead of .16.
* **Five rows of Godin and Kok (1996) got an SE.** The review prints none, but it prints the correlations that it averaged. Their SD divided by the square root of their number is, by proof, a right SE for a simple average if the studies are independent and share one mean. These rows could not be scored before. Two of them are now the commitments for perceived behavioral control with intention (.46) and with behavior (.39). They replace values from a review of exercise alone. This step alone gives −.0210.
* **Three SEs of Zaremohzzabieh et al. (2019) were replaced.** These are rows that were added in the first step. Their SEs were five to six times too small, because they left out the differences between studies. The review's own method, applied to its table of studies, gives .087, .081 and .068. This step alone gives −.0218. The review prints some entries in a way that leaves their meaning open; `data-raw/README.md` has a note on eight of its rows.
* **Five corrected rows.** The rows of Hagger and Hamilton (2024) held correlations adjusted for study characteristics. They now hold the unadjusted correlations that the paper prints in its supplement, as the rows of other reviews do. They are .11 lower. With this step alone the CRPS skill is −.0218 and the coverage .959. See `data-raw/tpb-corrections-11.csv`.
* **55 added rows.** The maintainer decided that every printed average over a review's full set of studies belongs in the sheet if it has a usable SE and fits the label rules. 38 such averages were known from an earlier audit, ten come from that supplement, and seven come from other reviews from 2015 on, which were searched on the same day. Each was checked against the page. See `data-raw/tpb-additions-23.csv`; `data-raw/README.md` says what was searched and what was left out.
* **New relations.** Past behavior with attitude, subjective norm and perceived behavioral control (`PastBeh_to_Att`, `PastBeh_to_SN`, `PastBeh_to_PBC`). They and `Altruism_to_Int` start from an added row. With the three changes above (`Att_to_Int`, `PBC_to_Int` and `PBC_to_Beh`) these are all starting points that are new or changed.
* **Two choices about labels are ours,** not statements of the papers. Self-efficacy for starting a business counts as self-efficacy when it predicts intention. Altruism counts as one construct in a review of blood donation and a review of organ donation.
* **Starting points from one kind of behavior.** 25 of the 46 relations start from a review of a single behavior domain (19 of 35 before). Such a start stays the commitment. Over these relations together it adds little (at most .012 to the miss rate in a simulation, at most .016 by calculation for the present sheet), because most later reviews are about one behavior each, too. This does not say that the theory is right. In seven relations it can add more; the README names them (`studies/sim21-one-behavior-start`).
* **Shared primary studies.** 79 of the 323 scored rows share at least one listed study with their starting point, and for 71 a study list is missing. Without the 79 rows the CRPS skill is −.021 and the coverage .959. See `data-raw/tpb-overlap`.
* **On what the SEs of the starting points rest** is now in a file, `data-raw/tpb-benchmark-se-basis.csv`. 27 of the 46 leave out the differences between studies. With an SE that includes them, in the 25 relations where the review prints enough, the skill would be −.0186 and the coverage the same.
* **`qtp_check()` finds other things in this sheet than in the one of 1.0.0.** `coverage_wide` has a new note, for `PBC_to_Beh`: all 22 forecasts lie inside their intervals. `icc_skill` and `skill_log_tails` no longer give a note. `influence_relation` no longer gives one for `Att_to_Int`; for the CRPS skill it now names `SN_to_Beh`. The notes about tau now name partly other relations. For `trend` see above.
* **The test behind the coverage checks was repeated for this sheet,** with the same result (`studies/sim23-coverage-sheet`). Chance gives a warning in at most .0247 of programs per direction if tau is known. `?qtp_check` has the new numbers.
* **Three points about the data are still open.** They need data or papers that are not at hand. `tools/data-open-decisions.md` lists them.
* The studies keep their published numbers. `studies/README.md` says which commit holds the sheet they used.
* The regression fixture of the tests was made again from the new sheet. With the sheet of 1.0.0 the code still gives the old fixture.

## What the texts now say

* **Progress in forecasting.** The README and the guides call what qtpR measures one mark of scientific progress and not a definition of it.
* **HQ and TQ measure the gain over a prediction of zero,** which mixes accuracy with the size of the effect. "Not a measure of accuracy" was too strong: among simulated programs with equal effects, HQ per test ranked the more accurate program higher in .81 of pairs (CRPS .90). When the more accurate one had the smaller effects, it did so in .10 of pairs (CRPS .91). See `studies/hq-comparison`.
* **Simpler methods are often the better test.** In `studies/sim14-simple-methods`, with rules fixed before the run, the scores found more than the best simple method in none of seven comparisons. To ask whether a number is off, use a t test of the mean error (the check `commitment_off`). The scores say how well a commitment forecasts.
* **Comparing two programs on different studies.** `?qtp_aggregate` has the code for a measure that does not count noisy studies as errors: the squared error of each later mean minus its squared SE. It needs 10 to 20 later sources per relation in both programs. See `studies/stated-sds-together`.
* **Are commitments of one kind too high or too low on average?** `?qtp` shows a *t* interval for this, with its conditions.
* **Are the stated SDs right?** `commitment_off` shows when a commitment misses by more than it states. Nothing in the package shows reliably that a stated SD is too wide. A chi-square test of the pooled errors, which the README recommended for a while, rejected right SDs in up to .84 of simulated programs.
* **How many studies one needs** is in `vignette("when-to-use")`, with tables in `studies/planning`.
* **A rival of your own.** `?qtp_compare` shows how to compare a commitment with another forecast than the running meta-analysis, for example a meta-regression. `vignette("when-to-use")` says when to split a relation by a feature of the studies. It also says why the package has no reference that corrects for selective publication: if the later studies are selected as strongly as the earlier ones, a correction usually forecasts them worse. If selection became weaker or ended, a correction can help, and you can enter it as a rival (`studies/rivals`).
* **Dates and stated uncertainties.** The procedure guide says how to date a theory value and why its stated uncertainty has to be reported. A stated SD twice as wide as it should be can cost little skill. See `studies/stated-uncertainty`.

## Limits that the help pages now state

* `coverage_wide` can hardly show that a commitment states too much uncertainty.
* `qtp_versions()`: when the paired tests reject too often, with an estimated tau or with versions that state different uncertainties. Clustered by relation they can also do so when the same sources report several relations.
* `qtp_progress()`: `excess_*` and `p_stable_*` look better for a checkpoint that states too much uncertainty.
* `qtp_trajectory()`: a trend in the skill alone does not show that commitments got better or worse, because the running meta-analysis changes too.
* `qtp_hq()`: the Bayes factor does not include tau, so a commitment can raise it by stating too much uncertainty.
* `qtp()`: `anchor_id` can list studies that the authors of a theory value knew.
* `qtp_founders()`: an imprecise first estimate is a fair commitment, but expect a negative skill from it. The page says how to enter the pooled estimate of a later date instead. A rule that waits until the first estimate is precise enough was examined and not added (`studies/start-rule`).
* `qtp_check()`, "When a right commitment gets a finding": skewed or heavy-tailed effects, selective publication and, above all when tau is near 0, wrong SEs can cause a finding although the commitment is right, in some simulated settings in most programs. The messages of these checks now say so. A wrong commitment gives the same findings, so this is no reason to dismiss one. A clean `pet` does not show that a record is free of selection.
* `skill_log_tails` no longer says that the CRPS skill "is robust". When two commitments are compared, one extreme result has a limited effect on the CRPS, but skewed effects can still mislead it. Against the running reference extreme results can distort the CRPS skill as well.
* `qtp()`: how the 95% intervals hold when effects are not normal, and when the interval of the log skill misses too often.
* `qtp()`: the interval of the mean skill is about the commitments that were scored. Read as an interval for commitments of their kind it missed in up to 80% of simulated programs with normal errors, and none of the five intervals that were tested for this mean is right for that question. See `studies/sim16-new-commitments`.
* `qtp_aggregate()`: its standard errors, too, are about the scored commitments only.
* `qtp_versions()` and `qtp_compare()`: how the paired tests do when effects are not normal. The CRPS test keeps its error rate with more kinds of effects when two commitments err as often upwards as downwards. With skewed effects both tests take a side between commitments on opposite sides of the mean.
* Use Fisher z for correlations. `qtp_accuracy()` asked for it only with samples below about 100. Now it says how far off the reference is with raw correlations, and why weights by sample size do not repair everything. `qtp_tau()`, `qtp_hq()`, `qtp_founders()`, `qtp_overlap()` and the check `pet` say what raw correlations do to them (`studies/reference-forms`).
* `qtp()`: why the intervals of `tau = "prequential"` are often too narrow, and why one should then read the CRPS skill and not the log skill (`studies/few-earlier-studies`).
* `qtp_progress()`: how often the tests of a stable effect reject when effects are not normal.

## Studies

* Also new: `studies/proofs`, `studies/planning`, `studies/stated-uncertainty`, `studies/hq-comparison`, `studies/sim14-simple-methods`, `studies/sim15-selection`, `studies/sim16-new-commitments`, `studies/sim17-distributions`, `studies/stated-sds-together`, `studies/reference-forms`, `studies/few-earlier-studies` and `studies/size-of-a-miss`. `studies/REPORTING.md` describes sim2 to sim13 in one common form.

# qtpR 1.0.0

The first version whose interface is fixed. In all versions 1.x, the exported functions, their arguments and the columns of `fit$rows` that `?qtp` names keep their names and their meaning.

If you update from 0.3.0:

- **The tests of `qtp_progress()` changed.** They now allow for the uncertainty of an estimated tau, so their p-values are usually larger, above all when a relation has few samples. See the next section.
- **Run `qtp_reviews()` again before `qtp_progress()`.** Fits saved with 0.3.0 lack what the new tests need.
- **Scores change in two cases only:** with `commitment = "earliest"`, when a founding row has the same source, year, estimate and SE as another; and with any commitment, when one estimate is about 10^7 times as precise as the others or more. All other scores are the same.
- **The old names are gone**, as 0.3.0 announced. See "What ended".

## Checks of this version

* `tools/check-release.sh` (`R CMD check --as-cran`) gives Status OK on Windows (R 4.6.2), run locally on 2026-12-23.
* The full set of GitHub checks passed on 2026-12-23 (run 51451217068), each with Status OK: macOS and Windows with the current R, and Ubuntu with R-devel, the current R, the previous minor version and R 4.5.0, the declared minimum.
* The incoming checks of CRAN, run locally on 2026-12-23, gave no error and no warning, and two notes: this is a new submission; and the rendering of formulas in the HTML manual was not checked, because the package V8 is not installed there.
* The tests run 100% of the lines of code (run 51451223593).
* The scores of the bundled sheets equal those of 0.3.0 up to rounding error.

## The tests of `qtp_progress()` when few samples estimate tau

The stable-effect tests and the change test took the between-sample SD, tau, as known, also when a few samples had estimated it. When the reviews had pooled samples that are not in the data, they rejected a stable effect too often. For the change test this can be calculated: with no members of the reviews in the data and SEs that are small against tau, a test at .05 rejects in .189 of cases with 3 samples, .122 with 5, .082 with 10, .065 with 20 and .060 with 30.

Each null draw now has its own tau, taken from the confidence distribution that the samples give (the calculation of the interval for tau in `qtp_check()`, extended to samples that share papers), and `change_p` averages over it. With one sample per paper and SEs that are small against tau, the change test is then a *t* test. "The tau of the tests" in `?qtp_progress` has the formulas.

Two simulations tested this, with rules fixed before each run. In `studies/sim12-few-samples` the new tests rejected a stable effect in at most .068 of cases at .05 with 5 to 40 samples from as many papers; the old tests rejected in up to .148 with 5 samples and .108 with 10. That study did not meet its rule for adopting the new tests: with three samples per paper they rejected in up to .143, because the simulated reviews stated SEs that ignored the dependence of their samples. `studies/sim13-paper-reviews` repeats this layout with reviews that state right SEs. There the new tests stay at or below .074 with 6 or 12 papers. With only 3 papers the stable-effect tests still reject in up to .102, so do not rely on a p-value near .05 there.

- `p_stable_*`, `p_holm_*`, `null_mean_*`, `change_p` and `change_p_max` change for fits with an estimated tau. The gains, their expected values, `change`, `change_se` and `change_z` do not. With a `tau` that you supply, nothing changes.
- With many samples the difference is usually small. For the bundled intention-behavior sheet (140 samples) the pooled stable-effect p-value goes from .20 to .26. The conclusions in the README and the guides stay the same, but single tests near .05 can change sides: from Sheppard et al. to Kim and Hunter, `p_stable_crps` goes from .036 to .053 (20,000 draws).
- The difference can be large when the DerSimonian-Laird tau lies outside its own interval (the check `tau_dl_outside_ci`), because the scores use that tau and the tests use the interval. In all samples of the bundled threat sheets tau is .10 and .08, and its intervals are .22 to .35 and .19 to .30. With `pairs = "all"`, the changes from Riek et al. to Knez go from p < .001 and p = .013 to p = .21 and p = .39.
- When all members of the reviews are in the data, the tests are now conservative with few samples: the change test at .05 then rejects a stable effect in about .01 of cases with 10 samples and .03 with 20. Before, it was .04 and .05. The price is power: the tests found a real change less often than before, by up to .28 with 10 samples (.54 against .82), .07 with 20 and .02 with 40.
- The printed result shows each tau, the number of samples behind it and its 95% interval. `settings` has the new entries `tau_source`, `tau_samples`, `tau_lo` and `tau_hi`.

## What ended

0.3.0 announced the end of each of these uses. They stop now, with a message or as unknown to R. The one exception is the column `policy` of `qtp_sensitivity()`: `x$policy` is now `NULL`, so a filter on it returns no rows, without a message.

| Gone | Use |
|---|---|
| `qtp_accuracy()` without `tau` | Give `tau`; `tau = 0` states that there is no heterogeneity |
| `qtp_founders()` without `commitment` | `"provided"` or `"earliest"` |
| `qtp_sensitivity(thresholds = )` and its column `policy` | `error_rates =` and the column `holdout` |
| `hq_original()`, `hq_signed()`, `hq_bayes()` | The columns `hq_positive`, `hq_signed` and `log_bf` of `qtp_hq()` |
| `qtp_plot()`, `qtp_table()` | `plot()` on the result of `qtp_trajectory()` or `qtp_periods()`; `knitr::kable()` |
| `qtp_check(ci_tol = )` | `qtp_check(thresholds = list(ci_tol = ))` |
| The thresholds `sens_coverage`, `sens_skill_se`, `pit_serious`, `dev_serious` and `flip_serious` | None. They had no effect |
| `qtp(exclude_founders = )` | `holdout =` |

## Clearer output and help

- `summary()` of a `qtp()` fit and the printed `qtp_versions()` say that their standard errors assume that the sources share no primary studies. The help of `qtp()`, `qtp_compare()` and `qtp_versions()` called these standard errors exact for fixed theory values. That is wrong when the rows are meta-analyses that pool the same studies. The help now says so, and what to do.
- The summary of a review fit says when its last line mixes reviews and theory values.
- `qtp_reviews()` suggests refits with other values of `paper_cor` when fewer than 6 papers have several samples (before: fewer than 5). sim13 found 6 enough and 3 too few.
- New issues name inputs that are often mistakes. No value or score changes. `qtp()` names relations with several commitments, such as a column that the spreadsheet filled down, and rows without a `metric` beside rows that state one. `qtp_reviews()` names random-effects reviews whose `tau` is far too large for their `se`, such as an I² entered as tau: a random-effects mean of k samples has an SE of at least tau / √k, and the issue appears when this is more than twice the `se`. `qtp_samples()` names rows of a sample that are the same in every column.
- `qtp()` names the rows with an SE of 0 or a year that is not whole. `qtp_progress()`, `qtp_decompose()` and `qtp_aggregate()` say how to use a column of the samples sheet that the fit does not hold.
- `qtp_report()` asks for more of what only you know: how the commitments and studies were found, who coded them, how each issue was resolved, and what was decided before the scores were seen.
- The help and the guides no longer call the stable-effect test a test of learning. A small p-value says that the gain does not fit a stable effect. A drifting effect or selective publication can cause it as well.
- The 30 choices in `tools/decision-register.md` that had not been researched now have a warrant or a stated gap.

## Corrections

- With `commitment = "earliest"`, a founding row that repeats the source, year, estimate and SE of another no longer makes the commitment look more precise. Scores change only for sheets that have such rows.
- The REML estimate of tau in `qtp_check()` could stop at a lower maximum of the likelihood when a relation held very precise and very imprecise estimates. It now searches small values more closely. No score changes.
- `qtp_read()` took the optional column `se_metric` for a misspelled `metric` and advised renaming it. It no longer does. `qtp_samples()` and `qtp_reviews()` now stop when `metric` and `se_metric` disagree. `qtp_reviews()` also compares the two sheets; a table made by `qtp_samples()` keeps only `metric`.
- `qtp_reviews()` was silent about a blank `metric` in a relation whose other rows state one, although a value on another scale would then be scored as it stands. An issue now names these samples and reviews.
- Printed scores in very small units no longer show as 0 in `summary()`, `qtp_decompose()`, `qtp_versions()`, `qtp_report()`, `qtp_check()` and `qtp_trajectory()`.
- The influence checks of `qtp_check()` divided by an SE of 0, or of rounding error, when the sources left without a row or source all have the same mean. The message then gave a shift of `Inf` or of 10^16 SEs. It now says what happened.
- `founder_deviation` in `qtp_check()` compared only the first of several commitments that have the same value but another `delta_se` or `anchor_year`, so its result depended on the order of the rows. It now compares each of them. The table `founder` has the new columns `delta_se` and `anchor_year`.
- One estimate about 10^7 times as precise as the others, or more, made the DerSimonian-Laird tau wrong or infinite. Scores change for such sheets.
- `qtp_check()` stopped with an unreadable error for a fit whose scored rows were all taken out by hand. It now says that the fit has no scored rows.
- The tests run every line of the package. Lines that could never run were removed. One of them was a step in the REML estimate of tau that would have raised the upper limit of the search; a proof beside the code shows that the limit is always high enough.

# qtpR 0.3.0

The version before 1.0.0. If you update from 0.2.0, three points matter:

- **Some results were wrong.** Fit again if you passed a column name as a named string, such as `se = cols["se"]`; if your effects are in very small units; or if `k` is blank in your reviews sheet and some listed members have no estimate or SE. The section "Results that were wrong" lists all cases. The scores of the bundled examples do not change.
- **Some old names and defaults end at 1.0.0.** They still work and give a warning that names the new use.
- **`qtp_check()` warns only where a published source or a simulation supports the rule.** Two more of its checks give at most a note when tau is estimated, which is the default.

## Checks of this version

* `tools/check-release.sh` (`R CMD check --as-cran`) gives Status OK on Windows (R 4.6.2), run locally on 2026-12-23.
* The full set of GitHub checks passed on 2026-12-23 (run 51259744096), each with Status OK: macOS and Windows with the current R, and Ubuntu with R-devel, the current R, the previous minor version and R 4.5.0, the declared minimum.
* The incoming checks of CRAN, run locally on 2026-12-23, gave no error and no warning. The notes: this is a new submission; five examples took 5 to 9 seconds while another check ran beside it (at most 4 seconds of computing time); and the rendering of formulas in the HTML manual was not checked, because the package V8 is not installed there.
* The tests run 99.7% of the lines of code.

## Old names and defaults that end

These uses still work, with a warning, and give the same results with the exceptions below. Version 1.0.0 will not have them.

| Old | New |
|---|---|
| `qtp_accuracy()` without `tau` | Give `tau`; `tau = 0` states that there is no heterogeneity. Left out, it made the intervals too narrow: .434 of the scored TPB rows lay inside their 95% interval, against .888 with the fitted tau |
| `qtp_founders()` without `commitment` | Choose `"provided"` or `"earliest"`, as in `qtp()` |
| `qtp_sensitivity(thresholds = )` and its column `policy` | `error_rates =` and the column `holdout`, the name that `qtp()` and `qtp_reviews()` use. Both columns are there until 1.0.0; the column gives no warning |
| `hq_original()`, `hq_signed()`, `hq_bayes()` | The columns `hq_positive`, `hq_signed` and `log_bf` of `qtp_hq()` |
| `qtp_plot()`, `qtp_table()` | `plot()` on the result of `qtp_trajectory()`, which now names the score on its axis, or of `qtp_periods()`; `knitr::kable()` |
| `qtp_check(ci_tol = )` | `qtp_check(thresholds = list(ci_tol = ))` |
| The thresholds `sens_coverage`, `sens_skill_se`, `pit_serious`, `dev_serious` and `flip_serious` | None. They have no effect |
| `qtp(exclude_founders = )`, deprecated since before 0.1.0 | `holdout =` |

The exceptions: `pit_warning` alone now decides the two PIT checks. Before, a `pit_serious` looser than `pit_warning` (its default .01 included, when you set `pit_warning` below that) gave a note of its own. In the same way, `flip_warning` alone now decides about sign flips. Before, a `flip_warning` above `flip_serious` (default 1.96) worked as 1.96; this shows only when `infl_se` is loosened as well. A shortened name, such as `qtp_sensitivity(fit, threshold = .02)`, stops.

`?qtp` now promises that the columns of `fit$rows` that it names stay the same in all versions 1.x.

## Results that were wrong

- `qtp()`, `qtp_prepare()`, `qtp_samples()` and `qtp_reviews()` ignored a column name given as a named string, such as `se = cols["se"]`, and used the default column without a message. If you passed names this way, fit again: the scores may be wrong.
- `qtp_progress()` could report p < .001 for the change and for the stable-effect test when two published reviews had pooled the same samples and had the same SE. The SE of the change is 0 then, and rounding error was read as a tiny SE. Such pairs have no test now, also in the pooled and Holm-adjusted results. The SE of the change between two reviews that are almost the same is now exact. The conditional test had the same fault: a gain that was the same in every paper gave p < .001 from an SE of 1e-18, and now has no test.
- Effects in very small units (below about 1e-6, such as physical constants in SI units) gave wrong values: `tau_star` and the scores of `qtp_reviews()`, the p-values of `qtp_progress()` and `qtp_versions()`, and the Paule-Mandel and REML estimates of tau and the interval for tau in `qtp_check()`. `qtp_check()` stopped with "system is computationally singular", and counted every SE as one from a rounded interval. Results no longer depend on the unit, except in the checks for rounded SEs, which look for intervals printed with two decimals. Scores in ordinary units do not change. The simulated p-values of `qtp_progress()` (`p_stable_*`, `p_holm_*`) and the values `null_mean_*` can change at the same seed for reviews whose uncertainty comes entirely from their members in the data, because rounding error no longer decides which random numbers are drawn. In the bundled data this happens for the integrated threat example when all samples are scored.
- When `k` is blank in the reviews sheet, `qtp_reviews()` now uses the number of members listed in the data, also those without an estimate or SE. It used the number with both, which made the back-solved tau too small and, for a review whose members are alike, the commitment look less certain than it was. As with a given `k`, the members with an estimate and SE stand in for all. If the missing ones are much less precise, the commitment now looks too certain. The scores of reviews with `k`, of reviews without any usable member, and of the bundled examples do not change. An issue now names listed members without an estimate or SE. In `qtp_diagnostics()` they count as recorded, so `candidate_unrecorded` is empty when all `k` members are listed.
- `qtp_reviews()` read a column such as `corrected_rho` as the flag `corrected` when the sheet had no column of that name. A column of the sheet with the name of a computed column, such as `included`, appeared twice in `fit$reviews`, and the issues read the user's values. `fit$reviews` now holds the computed values and can be edited and passed back.
- `qtp_se_from_ci()` returned `Inf` or `NaN` for an infinite confidence limit, and `qtp_fisher_z()` an SE of 0 for an infinite sample size. Both now stop and name the positions.
- `plot(fit, type = "calibration")` showed rows without an SE and counted them as scored rows. For the TPB example it said 291; it now says 267, as `summary()` does.
- `qtp_report()` counted reviews without a published estimate, and theory values, as commitments from reviews, and could leave out the years of some samples.

## `qtp_check()`

- `qtp_check()` stopped with an error when the SEs of 10 or more estimates of a relation came from intervals of one width, for example by `qtp_se_from_ci()`. The error was "system is computationally singular".

- **`coverage_narrow` and `ref_coverage_narrow` give at most a note when tau is estimated**, which is the default. In simulations with a rule fixed before they ran, they warned in up to .088 of sound programs, because an estimated tau is often too small in some relation. With a supplied tau they can still warn. With the default settings this changes one case in the bundled data: when all ITT samples are scored, both go from a warning to a note. With another `holdout`, or with `commitment = "recomputed"`, it changes `coverage_narrow` in more cases. The finding says that tau was estimated.
- **`icc_z` and `pit_commitment` have new rules and still give at most a note.** In simulations, chance passed the old cut-offs too often. It also passes the new ones too often for a warning in some programs, mostly when relations have few estimates. `?qtp_check` says in which, under "The dependence and calibration rules and their evidence".
- **`pit_commitment` and `pit_reference`** are past their cut-off when twice the median p is below .05; before, the median p itself had to be. `pit_serious` has no effect.
- **`icc_z`** is past its cut-off when an F test finds that estimates of one source are alike (p < .025, new threshold `icc_p`). Its design effect stays as a description, and `deff_warning` no longer affects it. The test takes no commitment, so a commitment that is off does not look like dependence, and an observation scored for several theory versions or reviews counts once. The bundled TPB data stay past the cut-off: rows from one source are correlated. The intention-behavior example no longer is: with each sample counted once, the test does not show that samples of one paper are alike (p = .076). In `x$flags` its `statistic` is now `cluster_p`, the p-value, and no longer `deff`; the design effect is in `x$dependence`. The check is N/A when the test cannot be computed and the design effect is low, and still passes when no source has two scored rows. The finding says when the design effect would be too low, which happens when relations have few sources that report in few other relations.
- The HQ shares in `hq_concentration`, `hq_se_rounding` and `se_rounding` divided by a signed sum, so rows for and against the theory cancelled out, and the shares could be negative or above 100%. They are now shares of absolute values. **On the bundled TPB data, rows with rounded SEs hold 45.7% of unscaled HQ (17.6% before), so `hq_se_rounding` is now a note, and the note of `se_rounding` is now past its untested cut-off.** No score changes. `x$hq` has a new column, `hq_unscaled_top5_abs_share`. In `x$flags` the `statistic` of `hq_concentration` is now `top5_abs_share`. The check no longer applies a cut-off that so few rows would pass whatever their values.
- `qtp_check()` stopped with an error when the HQ or TQ of the scored rows summed to 0, for example when every row was in the dead zone.
- `effect_type` passed although nothing was compared. Blank types, and commitments whose type is missing or not recognized, are now notes. In `qtp()` fits, a blank `delta_effect_type` is now read from the rows of the founding source, relation by relation. A mismatch that the blank hid before now gives FAIL. For `qtp_reviews()` fits the check uses the column `corrected` of the reviews sheet, so a stated type that does not match can now give FAIL. A blank counts as `FALSE` (observed); where no scored row is observed it gives a note instead of FAIL. `fit$reviews` has a new column, `corrected_supplied`, like `cutoff_supplied`.
- Other checks passed, or gave a wrong reason, when they could not judge: the influence checks when only one source is left, `published_vs_recomputed` for reviews without members in the data, and `icc_z` and `icc_skill` when each relation has one row. They now say what was not judged.
- CI bounds and sample sizes stored as factors were read as level codes. Entries that are not numbers, such as `1,200`, are now named, and so are cells of `primary_studies` with commas instead of semicolons.
- `labels_case` treated unrelated labels in other scripts as duplicates and missed labels that differ only in a period. Reviews and relations whose joined names are equal are no longer merged.
- The influence checks reported a changed sign when the mean went to 0, and named huge shifts when all skill was rounding error, for example when all later estimates are from one year.
- `outliers` names its rows. The advice for `icc_z` and `skill_log_tails` no longer claims more than the finding shows.
- `trend` could warn about identical estimates because of rounding error, and `min_k_trend_flag` and `min_k_pet` had no effect below `min_k_trend`.
- More names of metrics are recognized, such as `Pearson r` and `Fisher's z`; `r2` is no longer read as a correlation.
- Several messages were wrong, among them the formula for implied N, the level of the Q-profile interval and the clustering of skill.

## Input rules

- `qtp()` stops when the SE of a row with a blank `metric` is on another scale than its relation (`se_metric`), and when the SEs of a relation are on several scales. Both were scored without a message.
- `qtp()`, `qtp_samples()` and `qtp_reviews()` raise an issue for correlations outside [-1, 1] when `metric` says that they are correlations, and for years after 2100 or with fewer than four digits (beside years with four). These are nearly always typing errors: one 18 typed for .18 could make a program look better than its reference, with a confidence interval that left out zero. The values are still scored as entered.
- `qtp_reviews()` stops when the reviews of a relation state different metrics and the samples sheet has no `metric` column. Before, it stopped only when the samples had that column, and otherwise scored one of the reviews on the wrong scale.
- `qtp_check()` warns about shared primary studies also when other rows leave `primary_studies` blank. Before, one blank cell turned the warning into a note.
- In the `relations` table of `qtp_progress()`, `pairs` counts the pairs of reviews that have a common sample. It counted all pairs, so the print could say "over 2 pairs" when one of them had no sample.
- The print of `qtp_progress()` says when two reviews pooled the same samples (counting those with an estimate and SE), because the change between them then comes from the analysis, or from other samples.

## Messages and small fixes

- A review whose SE equals the fixed-effect SE of its members, up to the rounding of the printed SE, is no longer reported as having an SE that is too small.
- `qtp_reviews()` checks a table from `qtp_samples()` that was changed by hand. `qtp_samples()` and `qtp_reviews()` raise an issue when a sample with a blank paper cell is linked to the paper of other samples because its `sample_id` is their `paper_id`.
- Messages of `qtp()`, `qtp_reviews()` and `qtp_overlap()` that gave advice that could not work, or did not say which rows or samples to look at, were corrected. Metric labels that differ only in upper and lower case, or that are names of one metric (`Pearson r` and `r`), are named as such. Review IDs joined by commas instead of semicolons get a hint. Long lists of rows are cut after five rows per entry, so that the end of a message is shown.
- `did you mean` suggestions ignored letters outside a-z, so different names in other scripts or with different accents looked alike.
- `qtp_tau()` returned a list for empty input, and left out observations with a missing group without saying so. It now returns a numeric vector and warns.
- `qtp_template()` with a folder as its path and `overwrite = TRUE` wrote a file into the folder. `qtp_template()` and `qtp_read()` now ask for the name of one file, and `qtp_read()` recognizes membership sheets.
- The printed summary now says that the 95% CI of the skill is about the scored commitments only. A calculation (`studies/skill-interval`) shows that it is right for them, and far too narrow for commitments of their kind in general: with the layout of the TPB sheet it misses their average in 50% of programs instead of 5%.
- Printed summaries showed a small skill as 0.000 in their plain words, and a checkpoint that equals its reference as `skill -0.0000`. Printing part of a decomposition ignored `digits`.
- Tests now run nearly every line of the package. They found most of the errors above.
- Fixed: `qtp_report()` returned a fifth column and a misplaced settings text for `qtp_reviews()` fits with more than one relation, such as the integrated threat example. It now lists the within-paper correlation of each relation, and it counts commitments and reviews separately.
- Error messages name the argument to use: when `qtp()` or `qtp_prepare()` does not find a column, the message says, for example, `effect = "its name"`. `qtp_template("samples")` and `qtp_read(path, "samples")` stop and point to `type =`; the first used to write the effects template to a file called "samples".
- `qtp_tau()` warns when it leaves out observations with an SE of 0 or less, which it did without a message, and stops for text input, which gave `NA` or an unclear error.
- `qtp_accuracy()` names coverage columns after the level as given: `covered_97.5` for .975 (`covered_98` before). Two close levels now give two columns.
- `?qtp` names every column of `fit$rows` and says what it holds, and a test fails when a column is added without one. `?qtp_check` names the column `untested_cutoff`, and `?qtp_aggregate` and `?qtp_compare` name the columns they had left out. `?qtp_reviews` and the README said that missing membership always stops; a `pooled_in` column that is blank in every row gives a warning.
- Folder paths of the maintainer's computer were removed from three archived extraction scripts and one review record. No result changes.

# qtpR 0.2.0

The version prepared for the public release on R-universe. It fixes the flaws that the 1.0 plan (issue #48, phase A) lists as blocking that release: a page on when qtpR applies (`vignette("when-to-use")`), a statement of what the scores measure and what they do not, results in plain words, warnings for inputs that were silently ignored, notes in place of warnings for checks without a tested cut-off, a caution for relations with few rows (tested by simulation, `studies/sim5-fitted-tau` and `studies/sim6-tau-by-size`), the reporting table `qtp_report()`, and the last data points of the TPB re-read. The bundled TPB sheet is final for this version (md5 7b26e1ad2c1bf1606216d6fd38805517). The sections below list the changes since 0.1.0.

## Checks of this version

* `tools/check-release.sh` (`R CMD check --as-cran`) gives Status OK on Windows (R 4.6.2), run locally on 2026-12-21.
* The full set of GitHub checks passed on 2026-12-21 (run 50921489334): macOS and Windows with the current R, and Ubuntu with R-devel, the current R, the previous minor version and R 4.5.0, the declared minimum (issue #44).

## Reporting table (issue #41)

- New `qtp_report(fit, check)` returns the twelve items of the reporting checklist (Step 9 of `vignette("procedure")`) as a data frame. It fills in what the fit and its checks hold: data, issues, settings, check verdicts, accuracy and skill, versions. It marks the items only the analyst can give.

## Bundled TPB data (issue #16)

- Three more rows of `tpb.csv` are scored (267 instead of 264). The rows of Rich et al. (2015) had no SE, because the copy read before lacked Table 1; the SEs now come from the confidence intervals of the published paper. CRPS skill is −.0209 (−.0207 before), coverage .963 (.962) and variance-scaled signed TQ 17.59 (17.36). No conclusion changes.
- Row 336 (Schlaegel & Koenig, 2013, perceived feasibility with intention) stores the observed r .33 instead of the corrected .41. The paper prints two candidates, and the new rule takes the analysis that pools the most studies. The row is not scored. `data-raw/tpb-corrections-10.csv` gives the evidence for every changed cell.

## Relations with few rows (issue #46)

- Two frozen simulations tested the default `tau = "relation"` when tau is estimated from few rows (`studies/sim5-fitted-tau`, `studies/sim6-tau-by-size`). The 95% intervals were calibrated with 20 rows per relation and in 55 of 56 conditions with 10, but in 23 of 56 with 5 and in none with 2 or 3. `tau = "prequential"` was calibrated in 11 of 56 with 10 rows and 16 of 56 with 20. No alternative tested was safe as a default, so the default stays and no score changes.
- `?qtp` has a new section, "Relations with few rows". The printed `summary()` counts the scored rows that come from relations with fewer than 10 estimates and says that coverage says little there; for a prequential fit it says that the intervals were often too narrow. `tau_k_small` in `qtp_check()` now covers relations with up to 9 estimates (it was 4) and scored relations with fewer than 2, which it missed, and is skipped when `tau` was supplied; it is still a note.

## Records and help pages (issue #43)

- `?qtp_se_from_ci` has a new section, "Where a standard error comes from": an SE printed in a paper, one recovered from an interval and one computed from a sample size rest on different assumptions, with the size of the error when an interval is read wrongly.
- `studies/README.md` (new) lists the simulation studies, what each settled, and the package version each script needs. The records that still said no release was tagged, or that the moderator-level simulation had not been run, are corrected.

## Results in plain words (issue #39)

- The printed summaries of `qtp()` and `qtp_reviews()` fits have a part "In plain words". It says how far later results fell from the commitments, and whether the commitments forecast them better or worse than the running meta-analysis, with a 95% interval. It states direction and uncertainty only: it does not grade a difference or label a program, and with fewer than 10 sources it gives no interval. No stored value changes.
- The README opens with the three questions the package answers and one worked result, before any score is named. The getting-started vignette explains its result in plain words first.

## Checks without a tested cut-off give notes (issue #45)

- A check of `qtp_check()` gives a warning or a failure only when published work or a frozen simulation of this project supports its rule. These are `coverage_narrow`, `coverage_wide` and their two reference versions, `overlap`, `effect_type`, `trend` and `cluster_df` (below 4 degrees of freedom). `ci_consistency` still fails an interval whose lower bound lies above its upper bound, which is an error by definition.
- Every other check gives at most a note. When its figure is past the cut-off, the note says "past an untested cut-off" and comes first in the printed result. Its figures and advice are unchanged. `x$flags` and `summary(x)` have a new column, `untested_cutoff`, that marks these notes.
- On the intention-behavior example this turns four of five warnings into notes; the time trend still warns. `tools/check-warrants.md` lists every changed check with its reason.
- An effect-type label that is not recognized no longer counts as a mismatch or a mix; it has its own note. The message about repeated values no longer says that chance cannot produce them.

## Before you start

- New page `vignette("when-to-use")`: what the method needs, the cases it does not handle yet, and the decisions a user makes, each with its default (issue #38).
- New README section "What the scores measure", with a paragraph in `?qtpR`: the premise and its sources, what the scores do not measure, and why HQ and TQ remain only as a legacy index (issue #40).
- The README's comparison of the TPB benchmarks with a constant commitment of .25, and Witte's unscaled TQ, are recomputed on the release sheet; `tools/naive-commitment.R` computes them.

## Inputs that were ignored without a message (issue #42)

- `qtp_read()` warns about a column whose name is close to an absent template column, such as `deltase` or `Delta SE` for `delta_se`.
- `qtp()` warns when `tau` is one value with a name that does not cover every relation, since that value is applied to every relation. The name `"all"`, which `qtp_tau()` gives a pooled value, is exempt.
- `qtp()` adds an issue line counting the scored rows whose commitment has no `anchor_year`, because rows published before such a commitment cannot be held out as retrodictions.
- `qtp_prepare()` accepts bare column names, as `qtp()` does.
- `qtp_trajectory()` returns an object of class `qtp_trajectory` (still a data frame). Its print method shows as 0 values that differ from 0 only by rounding error, such as a skill of 5.6e-17 where the commitment and the reference coincide. The stored values are unchanged.
- The duplicate check of `qtp_check()` counts copies of an observation stacked once per theory version apart, and no longer flags them.

None of these changes a computed score.

# qtpR 0.1.0

The first tagged version. It is not on R-universe or CRAN. qtpR scores the quantitative commitments of a research program as forecasts: each commitment is a predictive distribution, and proper scoring rules (CRPS and log score) compare it with later evidence and with a running meta-analysis of that evidence. Witte's HQ and TQ are kept as legacy indices of evidence against zero. The bundled TPB sheet is final for this version (md5 2c77c69f21412861083a8e4d2a231774). The sections below list the changes since 0.0.1.9005.

## Checks of this version

* `tools/check-release.sh` (`R CMD check --as-cran`) gives Status OK on Windows (R 4.6.2) and on macOS (Intel, R 4.6.2). Not run yet: Linux, and the declared minimum, R 4.5.0.
* Two simulation tests of `studies/sim3-defaults/` were run on the sheet before its labels were merged, and rule 5 of that study reruns them once on the release sheet (`report/RERUN-RULE5.md`). CHB-016 was rerun, and its verdict is unchanged: no threshold of the tested form is warranted for `tau_sensitivity` or `tau_hindsight`, so both stay a note. In the layout of the release sheet, the former rule warned in .30 (Paule-Mandel) and .46 (leave-one-out) of programs that follow the model, against .33 and .17 before; `?qtp_check` gives the new figures.
* CHA-044 could not be rerun. Its frozen design fixes the ten tested groups of the earlier sheet, and the release sheet has twelve. Its numbers for the TPB layout describe the earlier sheet; a new test of the release sheet's layout is planned for 1.0.

## The TPB sheet sets its moderator levels apart

* The 93 rows of `tpb.csv` that are levels of a moderator (one type of behavior, for example, or one category of a review) are set apart, as the maintainer decided on 2026-12-20 (issue 22, entry 22-1 of `tools/data-open-decisions.md`, option c2). The moderator-level simulation (`studies/sim4-moderator-levels/`, record C) found that scoring them as tests of an overall benchmark makes the stated SE of the CRPS skill too small; setting all 93 apart passed every check. Each row now sits alone under its own label, `<relation>_Level_<source_id>_<n>`, and is its own commitment (the 12 without an SE have none), so it stays in the data and is never scored, as the `_PooledOutcome` rows are. `data-raw/tpb-corrections-9.csv` lists the 465 changed cells in 93 rows. It is applied as the last step of the rebuild, which still reproduces the sheet byte for byte. No other row changed, and no benchmark.
* `tpb.csv` has 208 relation labels instead of 115 (35 with scored rows, as before), 291 included and 264 scored rows instead of 380 and 345. CRPS skill is −.021 (SE .002) instead of −.023 (.003), 95% coverage .962 instead of .959, mean z −.34 instead of −.31, mean z² .83 instead of .88, and variance-scaled signed TQ 17.36 instead of 23.08. `qtp()` now reports 14 rows without a commitment (2 before) and 2 retrodictions (6 before), and no longer reports repeated sources within a relation. The regression fixture, the README figures and the README's numbers were regenerated.

## Documentation and messages for new users

A walk through the README, the help pages and the vignettes as a new user found places where the text was wrong, an example did not run, or a message named the wrong argument. No default, rule, formula, function or argument name changed, and no computed value changed.

* `?qtp_check` now shows its seven sections by group of checks (Group 1, data integrity, to Group 7, legacy HQ/TQ). roxygen had dropped them because each title began with a number.
* The README section "Use your own data" now runs as written: it writes the template, adds five example rows in place of the spreadsheet step, and fits them. Before, it read back the empty template and `qtp()` stopped.
* The `itt` vignette creates `diag` in a visible chunk, so its shown code runs in a reader's session.
* The getting-started vignette computes how much scoring the founding estimates against themselves raises TQ (about 42 percent), instead of saying "by half", and it states both cases in which a blank `delta_se` is accepted.
* Errors reached through `qtp_compare()` name its own arguments (`predecessor`, `revised`, `predecessor_se`, `revised_se`) instead of `delta` and `delta_se`. Its error without `tau` shows how to index `qtp_tau()` by relation, and its error for a fit points to `qtp_versions()`. `?qtp_compare` shows how to take its vectors from a `qtp()` fit.
* `qtp()` says when the data have no rows. `qtp_read()` names the rows and the column of a bad year, SE or `delta_se` in an effects sheet, suggests `type = "samples"` or `"reviews"` when a sheet looks like one, and points to `read.csv()` and column mapping when required columns are missing. The errors for an unknown `anchor_type` and for an incomplete named `tau` list the allowed values and the missing relations.
* The legend of `print(qtp_check())`, the README and the procedure vignette describe a NOTE as worth reading (descriptive, a known limitation, or a finding too weak for a warning), not as a pass.
* Other help text: `?qtp` documents that without `anchor_year` no row counts as a retrodiction, and how column names may be given; `?qtp_prepare`, `?qtp_read`, `?qtp_template`, `?qtp_trajectory`, `?qtp_accuracy`, `?qtp_check_thresholds`, `?qtp_progress` and `?qtp_simulate_reviews` were corrected or completed. The README glosses the terms of its first output, names the fit that `qtp_check()` is run on, shows the full printed output, and corrects several pointers.

## Breaking changes before the first release

These renames make the names say what the functions do. No computed value changes.

* `qtp_score()` is now `qtp_hq()`. The new name shows that it computes Witte's HQ, a legacy index of evidence against zero.
* `qtp_checkpoint()` is now `qtp_overlap()`, because "checkpoint" now means a review.
* `qtp(founder = )` and `qtp_founders(founder = )` are now `commitment =`, matching `qtp_reviews(commitment = )`.
* `qtp(framework = )` is now `evidence = c("both", "signed", "bayes")`. `"signed"` replaces `"frequentist"`.
* Fits store these settings under the new names: `fit$commitment` instead of `fit$founder`, and `fit$evidence` instead of `fit$framework`. `qtp_reviews()` fits no longer carry `founder = "reviews"`, and their `framework` element (`"none"`) is now `evidence`. Code that reads the old names gets `NULL`.
* `qtp_calibration()` is removed. It returned prediction errors, not calibration. `qtp_hq()` already returns `signed_error` and `absolute_error`, and `qtp_accuracy()` scores calibration.
* The raw review-level extractions `ch_meta.csv` and `itt_meta.csv` moved from `inst/extdata` to `data-raw/review-level/`. They were not in qtpR's format, so they are no longer installed. Both are retired and must not be used for analysis: an audit against the source PDFs found the integrated threat table unusable (`tools/data-audit-itt.md`), and the intergroup contact table has the same origin.
* qtpR now requires R 4.5.0 or later.
* The bundled effect-size extractions are licensed CC BY 4.0. The code stays GPL-3. See `LICENSE.note`.
* The documentation, messages and data notes now use American English. Published titles keep their original spelling.
* The scripts under `studies/` ran against earlier versions and keep the old names.

## Corrected TPB data

The flagged rows of the TPB example (`tpb.csv`) were checked against the source PDFs, and 113 values in 85 rows were corrected (issue #8). `data-raw/tpb-corrections.csv` lists every correction with the table, page and printed numbers it rests on, and `tools/data-corrections-8.md` explains each group.

* McEachan et al. (2011): 22 rows held another relation's values, because one page of Table 2 was never transcribed. Another 26 SEs were on the scale of the disattenuated correlation instead of the estimate.
* Hausenblas et al. (1997): seven estimates converted from Hedges' *g* kept SEs from the *g* scale.
* Kim and Hunter (1993a, b): three rows, two of them founders, held correlations corrected for attenuation. They now hold the observed correlations the papers print.
* Trafimow et al. (2002) and Sandberg and Conner (2008): 22 printed "95% CIs" are r ± 1.96 × the between-study SD, not confidence intervals of the mean. The SEs now come from the printed chi-square, N and k.
* Schlaegel and Koenig (2013): "PD" is perceived desirability there and perceived difficulty in Trafimow et al. (2002). Five rows are relabeled from `PD` to `PDes` (`PDes_to_Int` and four `*_to_PDes` rows), and the desirability–intention row is now its own founder instead of being scored against Trafimow's difficulty value.
* A commitment copied from a corrected founding estimate (`delta`, `delta_se`) changed with it, in 195 rows besides the corrected founding rows themselves. 158 of them were not otherwise corrected, so 243 rows changed in all.
* The other rows were not re-extracted in this round (the second round, below, did that). Descriptive norms still appear under two labels (`DescNorm_*` and `DescriptiveNorm_*`), which splits their relations to intention and to behavior; that is left for a later decision.

The TPB results change accordingly: 340 scored rows instead of 341, mean CRPS .097 instead of .136, 95% coverage .971 instead of .903, mean z −.23 instead of −.38, CRPS skill −.024 instead of −.051, and variance-scaled signed TQ 23.93 instead of 20.11. The benchmarks still forecast later evidence worse than the running meta-analysis. `qtp_check()` no longer gives a FAIL on the TPB fit: the repeated-value and founder-deviation checks, which pointed to the McEachan and Kim and Hunter errors, now give a note and a warning. The README and the regression fixture were regenerated. The tests that reproduce the archived analysis, or check the values the `qtp_check()` specification derived, now read a copy of the data before correction (`tests/testthat/fixtures/tpb-original.csv`), so they still test what they were written for. `tools/prepare-data.R` rebuilds `tpb.csv` from the original analysis table, so rerun `tools/apply-tpb-corrections.R apply` after it.

## Second round of TPB data corrections

The 417 rows that the first round did not check were re-extracted from their source PDFs. Two coders read each paper, one of them without seeing the stored values; a third reader reconciled them against the page images; and two more tried to refute each proposed change. The maintainer accepted every group on 2026-12-11. `tools/data-corrections-2.md` is the review, and `tools/data-corrections-2-details.md` gives the reasoning per group.

* 187 values in 104 rows were corrected (`data-raw/tpb-corrections-2.csv`):
  * 46 rows held a correlation corrected for attenuation although the paper prints the uncorrected one.
  * 19 rows took their SE from N although the paper prints a 95% confidence interval of the mean.
  * 12 rows held a mean Fisher z as if it were a correlation.
  * 8 rows had swapped subgroups or wrong labels.
  * The five Notani (1998) rows did not hold the paper's pooled correlations (one held a mean Fisher z left on the z scale). They now hold the back-transformed weighted mean z and no SE, so they are no longer scored.
  * 4 rows had the wrong sign for the paper's declared coding direction.
  * Smaller groups concern Van den Putte (1993), Hagger and Hamilton (2024) and Sheeran and Taylor (1999).
* 25 rows were removed, because their statistic does not fit the dataset and the source prints no replacement: all rows of Guo et al. (2016) and Zhuang et al. (2021), which print only correlations corrected for unreliability; three vote-count estimates from Ouellette and Wood (1998); and one row of Leong et al. (2023). `data-raw/tpb-removals-2.csv` keeps every removed row's values, and the new `remove` step of `tools/apply-tpb-corrections.R` drops them after checking those values. Ten more rows that were questioned (Geiger et al., 2019; Rich et al., 2015) stay: their statistic fits, and the caveat on each is recorded in that file.
* A commitment copied from a corrected founding estimate changed with it, in 58 rows besides the corrected ones (56 after the removals).
* `tpb.csv` now has 494 rows from 58 sources, instead of 519 from 60.

The TPB results change again: 322 scored rows instead of 340, mean CRPS .095 instead of .097, 95% coverage .966 instead of .971, mean z −.22 instead of −.23, mean z² .85 instead of .89, CRPS skill −.026 instead of −.024, log-score skill −.32 instead of −.26, and variance-scaled signed TQ 21.91 instead of 23.93. The reading does not change: the benchmarks overpredict later effects and forecast them worse than the running meta-analysis. `qtp_check()` still gives no FAIL on the TPB fit. The README numbers, its two TPB figures, the text of the getting-started vignette and the regression fixture were regenerated. `tools/prepare-data.R` still rebuilds `tpb.csv` from the original analysis table, so after it the two rounds must be rerun, then the second round's removals, and then the two later steps described below. No correction or removal runs twice on the same data, and the removals stop unless both rounds have been applied.

Not done: the 102 rows that the first round examined (in ten papers) were not re-extracted in full.

## After the second round

* **A figure of the benchmark design.** The README now shows, for the four TPB relations with the most scored estimates, the founding value, the later estimates and the predictive interval each is scored against (`man/figures/tpb-benchmark.png`). `tools/benchmark-figure.R` draws it, computes the caption's numbers from the data, and stops if a claim about a particular row no longer holds.
* **Two spellings of the descriptive-norm label are merged.** `DescriptiveNorm_to_Int` and `DescriptiveNorm_to_Beh` (Bednall et al., 2013; Tang and Li, 2025) are now `DescNorm_to_Int` and `DescNorm_to_Beh`, like the rows of Manning (2009), McEachan et al. (2016) and Geiger et al. (2019). The three rows take their commitment from the first row with that label, Manning (2009), so the two Bednall et al. rows are now scored as tests instead of being held out as founding rows (`data-raw/tpb-corrections-3.csv`; 15 cells in 3 rows). `tpb.csv` has 131 relation labels instead of 133. Descriptive norms still appear under a third label, `DN_*` (Sheeran and Taylor, 1999; Sheeran et al., 1999; Rivis and Sheeran, 2003), which has its own benchmark, and several other constructs also have more than one label (moral norm, past behavior, anticipated regret, self-efficacy, self-identity; one row is labeled `PBC_to_int` instead of `PBC_to_Int`). Each such split hides tests, and merging one changes which estimate is the benchmark, so the labels need an audit against the sources before any further merge.
* **Checked conversions are marked.** `tpb.csv` has a new column, `se_checked`, set to `TRUE` for the twelve rows converted from Hedges' *g* (`data-raw/tpb-se-checked.csv`). Their SEs were checked in the first round, so `qtp()` no longer asks for that check, and the `converted_rows` check of `qtp_check()` passes instead of giving a note. The new `checked` step of `tools/apply-tpb-corrections.R` adds the column; it runs last.
* The TPB results move slightly: 324 scored rows instead of 322, mean z −.23 instead of −.22, mean z² .84 instead of .85, CRPS skill −.025 instead of −.026, and variance-scaled signed TQ 21.92 instead of 21.91. The README numbers, its figures and the regression fixture were regenerated.
* **Notani (1998) in the intention–behavior example.** The interval this review prints equals z ± 1.96/√(k − 3), which depends only on its number of tests. The example had read it as the spread of the studies and derived an SE (.0228) and a τ (.126) from it. The row is now entered as a fixed-effect mean with no τ and an approximate SE of .0129, the fixed-effect value at the review's median sample size (`inst/extdata/tpb-ib/derivations.md`). The example's results are the same to the digits the README prints, with three exceptions outside its table: the pooled stable-effect p value (.20 instead of .19), one more finding in `qtp_check()` (the review's estimate against the pool of its few members in the data), and the calibration check, which now fails in 4 instead of 5 of the nine combinations of `B` and seed that the README reports.

## Relation labels audited

* **Labels that denote one relation are merged.** Two independent readers checked the relation labels of `tpb.csv` against the source papers for seven families of constructs (`tools/data-labels-19.md`; `data-raw/tpb-label-audit.csv`). Eighteen merges that both readers support are applied: descriptive norm, moral and personal norm, past behavior, anticipated regret, perceived control and autonomy, self-efficacy and capacity, role identity, affective and experiential attitude, the partner's attitude, and the typing error `PBC_to_int`. One row moves from the label for perceived behavioral control to the one for self-efficacy. Each merged relation takes its commitment from its earliest estimate with a standard error. For descriptive norm and past behavior that is now a 1999 review instead of a 2009 or 2019 one.
* **Rows with a pooled outcome are set apart.** The seven rows of Geiger et al. (2019) pool intention with behavior in their outcome. They now carry labels ending in `_PooledOutcome` and are no longer scored as tests of a relation with behavior. Six of them had been kept, with a caveat, in the second round; five of those were scored as tests.
* `data-raw/tpb-corrections-4.csv` lists the 192 changed cells in 55 rows; no estimate or standard error changed. `tpb.csv` has 115 relation labels instead of 131. 338 rows are scored instead of 324, from 49 sources instead of 48. Mean z stays at −.23, mean z² is .86 instead of .84, coverage .962 instead of .966, CRPS skill −.024 instead of −.025, and variance-scaled signed TQ 22.99 instead of 21.92. The conclusion is the same. The README numbers, the figures and the regression fixture were regenerated.
* **Left open.** Whether injunctive norm joins the theory's subjective norm waits for an audit of the subjective-norm labels. Cases that the papers do not settle stay apart. The audit page also records that 99 rows are levels of a moderator scored like overall estimates, and that the outcome of the Tang and Li (2025) rows may pool intention with behavior.
* `tools/benchmark-figure.R` reports the lowest coverage among relations with ten or more scored estimates, and no longer requires its four panels to rank in a fixed order.
* `tools/apply-tpb-corrections.R` accepts a correction to a cell that was blank.

## First-round papers re-read; subjective-norm labels audited

* **Observed correlations for Schlaegel and Koenig (2013).** The 111 rows of the ten papers that the first round had examined were re-read in full by two independent readers and an adjudicator; 99 are confirmed as stored (`tools/data-corrections-16.md`). Twelve rows of Schlaegel and Koenig (2013) stored a correlation corrected for unreliability where the paper also prints the observed one. On 2026-12-19 the maintainer accepted the change for eleven of them, with the printed SE rescaled by r / rc (`data-raw/tpb-corrections-5.csv`, 22 cells). Which of the paper's tables to use for the twelfth, row 336, is deferred; it keeps its stored values, and its two lines are kept undecided in `data-raw/tpb-corrections-5-deferred.csv`.
* **Subjective-norm labels.** The 119 rows whose label has a subjective, injunctive or partner norm were audited against the papers (`tools/data-labels-21.md`; `data-raw/tpb-label-audit-21.csv`). On 2026-12-19 the maintainer accepted the four groups proposed (`data-raw/tpb-corrections-6.csv`, 64 cells in 24 rows; labels and benchmark columns only). Injunctive norm joins subjective norm, as a choice under the audit's first rule for joining labels, not as a statement of the papers. The three rows of Xiao and Wong (2020), whose norm measure pools descriptive with injunctive norms, are set apart under labels ending in `_PooledNorm`. `PBC_to_SN` joins `SN_to_PBC`, with a flag on the row of Topa and Moriano (2010), whose sign is in question. Names left over from earlier merges are aligned.
* `tpb.csv` keeps 115 relation labels, 373 included and 338 scored rows. Mean CRPS is .092 instead of .093, coverage .964 instead of .962, mean z −.26 instead of −.23, mean z² .86, CRPS skill −.024 as before, log-score skill −.307 instead of −.304, and variance-scaled signed TQ 22.62 instead of 22.99 (22.85 with the first change alone, 22.76 with the second alone). The conclusion is the same. The README numbers, the figures and the regression fixture were regenerated. The rebuild of the sheet from the original data now has eight recorded steps.
* **Left open.** The table for row 336; whether row 476 (Widman et al., 2025) is a descriptive norm; whether the subset rows of Rivis and Sheeran (2003) take the `_TPB` labels; the value of the Topa and Moriano row; and the questions recorded on the two pages.

## Earlier estimates added to the TPB sheet

* **Seven earlier benchmarks.** A sweep of the sources for pooled estimates that the sheet lacks (`tools/data-design-22.md`, item 4) found correlations printed with an SE by Albarracín et al. (2001) and Bamberg and Möser (2007) that are earlier than the benchmarks of their relations. On 2026-12-19 the maintainer accepted adding the seven of groups C, D and E (`data-raw/tpb-additions-22.csv`): attitude with subjective norm, attitude with PBC and subjective norm with PBC from Albarracín et al.; moral norm with behavior, attitude, subjective norm and PBC from Bamberg and Möser. They are appended as rows 495 to 501, so every existing row keeps its number. Under the sheet's existing rule, that the earliest row with an SE is the benchmark, each becomes the benchmark of its relation, and 44 existing rows take their commitment from them instead of from Rivis and Sheeran (2003), Rivis et al. (2009), Bednall et al. (2013) or White et al. (2023). Both reviews cover one behavior domain (condom use; pro-environmental behavior), and the three intervals of Albarracín et al. appear to have fixed-effect width (an inference from their width); these caveats are recorded beside the rows in the additions file.
* `tools/apply-tpb-corrections.R` has a new step, `add`, which appends the accepted lines of an additions file, re-anchors every row of the relations they join by the benchmark rule, and stops if the anchor columns stated in the file differ from what the rule gives. `add-preview` shows the effect without writing. The rebuild of the sheet from the original data now has nine recorded steps.
* `tpb.csv` has 501 rows, 115 relation labels, 380 included and 345 scored rows (494, 373 and 338 before). Mean CRPS is .092 as before, coverage .959 instead of .964, mean z −.31 instead of −.26, mean z² .88 instead of .86, CRPS skill −.023 (SE .003) instead of −.024, log-score skill −.308 instead of −.307, and variance-scaled signed TQ 23.08 instead of 22.62. CRPS skill stays negative and coverage stays near 95%. With every row scored (holdout `"none"`, as in `AUDIT.md`), the 2010 signed total is now negative (−0.17458), so the signed cumulative total falls in that year, as it did on the data before correction. The README numbers, the figures and the regression fixture were regenerated.
* **Not decided:** the other estimates of the sweep (groups F to J, kept in `data-raw/tpb-additions-22-draft.csv` with empty decisions); the Rivis and Sheeran (2003) rows (`data-raw/tpb-corrections-7-draft.csv`, groups A and B); whether moderator levels may count as tests; a rule about behavior domains; row 336; row 476; the polarity of row 445.

## Flags and caveats of issue 22

* **Moderator levels.** On 2026-12-19 the maintainer accepted recording the rows that are levels of a moderator in a column (`tools/data-design-22.md`, item 1). `tpb.csv` has a new column, `moderator_level`, which marks 93 rows: 50 of McEachan et al. (2011), 27 of Somoray et al. (2024), 12 of Ouellette and Wood (1998) and 4 of Li et al. (2019), whose rows pool one category, or a sub-block of one, with no overall value printed. The README said 99; the six Han and Stoel (2017) rows that the original coding file also marked are that paper's overall values. The rows are listed in `data-raw/tpb-moderator-levels.csv`, and a new `levels` step of `tools/apply-tpb-corrections.R` writes the column as the last of the ten recorded steps of the rebuild. `qtp()` does not use the column, so no score changes; whether these rows may count as tests is not decided.
* **Flags.** The rows of Tang and Li (2025), whose outcome may pool intention with behavior; the benchmarks whose SE is small against the spread their paper prints; and the four rows of Topa and Moriano (2010), whose correlations with perceived behavioral control are negative, are flagged in `data-raw/tpb-design-audit-22.csv`. A flag changes no value and no score. On the present sheet 17 benchmarks have a small SE: the decision counted 18 on the 494-row sheet, and the rows added on the same day replaced three of those benchmarks (the Rivis and Sheeran, 2003, rows) and brought two new ones (Albarracín et al., 2001). With the four Topa and Moriano rows set apart, coverage would be .921 instead of .959.
* **Single-domain benchmarks.** The README ("Choosing a starting point") and `?qtpR` now say that 19 of the 35 relations with scored rows take their benchmark from a review of one behavior domain. The decision counted 13 of 33 on the 494-row sheet; the seven rows added on the same day made six more relations single-domain and gave two of them their first scored rows. No rule about behavior domains is decided.
* Every summary figure is unchanged: 501 rows, 345 scored, CRPS skill −.023 (SE .003), coverage .959, variance-scaled signed TQ 23.08. The regression fixture was regenerated and differs from the previous one only by the new column.

## Rules, flags and notes of the TPB sheet (Part 1 of the open data points)

* On 2026-12-19 the maintainer accepted the twelve recommendations of Part 1 of `tools/data-open-decisions.md`. No value, label or row changed, and no score changed.
* **Two rules of the sheet are stated** in the README, `?qtpR` and `data-raw/README.md`. Direction: positive means more of the predictor goes with more of the behavior, and a sign is reversed only where the paper states that its coding runs the other way. Earlier estimates: a pooled correlation over a review's main set, printed with an SE that the sheet's conventions accept and earlier than a relation's present benchmark, belongs in the sheet. Notani (1998), Godin and Kok (1996) and Ouellette and Wood (1998, Table 1) print no usable SE and are left out as benchmarks.
* **Flags and notes** are recorded in the audit files: row 476 (Widman et al., 2025) stays under subjective norm with a flag; the four Topa and Moriano (2010) values are kept as printed and none is reversed; five rows of Cooke et al. (2016) and McEachan et al. (2016) carry sign flags; the Tang and Li (2025) rows keep their flag and are not set apart; the value flags of rows 354, 245 to 249, 235 to 244, 136 and 138 need no correction; Sheeran (2002) row 360 and Manning (2009) rows 141, 144 and 145 stay as documented exceptions; and two notes on Topa and Moriano and one on Sandberg and Conner (2008) are recorded. The five draft lines that would have moved row 476 are marked `reject`.
* What stays open, Parts 2 and 3 of the list (39 entries), is not decided.

## Defaults changed after the simulation tests of 2026-12-18

Six defaults were tested by simulations whose decision rules were frozen before they ran (`studies/sim3-defaults/`; the joint report is in `studies/sim3-defaults/report/`). On 2026-12-19 the maintainer accepted the changes below (`tools/decisions-v0.1.0.md`; `studies/sim3-defaults/report/DECISIONS.md`). The runs are cited as evidence for these changes; they do not make the new behavior a tested default, and each help page says what was measured and what is untested. The first two changes can break existing code.

* **`qtp_compare()`: `tau` has no default.** A call without `tau` stops and points to `qtp_tau()`; `tau = 0` still works when it is stated. The former default of 0 failed, where a DerSimonian-Laird (DL) estimate per relation did not, in 841 of 3,312 simulated comparisons with true tau above 0: the sign of the mean gain was wrong in more than .05 of replications, or the test of equally good commitments rejected in more than .075 (test REV-056). Both estimated defaults had shortfalls of their own (122 for a DL estimate per relation, 486 for one DL estimate from all rows), so neither replaces it. `?qtp_compare` has a new section, "Choosing tau", with what `tau` does to the two gains, the measured shortfalls and the scope. Code that omitted `tau` must now state it; the package's own calls already did.
* **A blank commitment SE is an error for most commitments.** In `qtp()`, a blank `delta_se` on a scored row whose commitment is neither theory-derived nor copied from an estimate in the data (`anchor_tau_share` 0) stops with an error that names the rows; before, it was read as 0 and listed among the issues. Enter `delta_se = 0` for an exact prediction. In simulated programs with such commitments, reading the blank as 0 changed the accuracy label of .06 to .42 of programs (against a limit of .02) as the unstated SD went from .05 to .20 (test SCO-016). The run cannot choose between an error and a warning; the error was chosen so that an unstated uncertainty is never read as 0, as with `tau` above. Theory-derived commitments and commitments copied from the data keep the former reading, because the run did not test a rule for them; rows without a commitment are not affected. The same rule applies where the package rescores a fit (`qtp_check()` and its founder table). `qtp_accuracy()` and `qtp_compare()`, which have no anchor information, no longer read a missing commitment SD as 0: an element or observation they score gets `NA` scores (in `qtp_compare()`, `NA` for `log_score_gain` and `crps_gain`), the form that SCO-016 names for them; `delta_se = 0` (or `predecessor_se = 0`, `revised_se = 0`) stays available. None of the bundled data uses a blank `delta_se` on a scored row.
* **`qtp_check()`: `tau_sensitivity` and `tau_hindsight` are notes.** They give the 95% coverage, mean z² and mean skill of the fit and of the rescored model, and say that no threshold is warranted; they no longer give a warning, so `print()` and `summary()` count them as NOTE. Under a correctly specified model the former rule warned in .33 (Paule-Mandel) and .17 (leave-one-out) of simulated programs with the layout of the TPB sheet, and no tested threshold kept the false-warning rate at or below .075 in every layout (test CHB-016). The thresholds `sens_coverage` and `sens_skill_se` no longer have an effect; they stay in `qtp_check_thresholds()` so that existing code runs.
* **`qtp_check()`: a new coverage rule.** Within a group, "too narrow" is now one exact test of the joint count of rows inside the 50% and 95% intervals (`p_narrow` in `x$coverage`), instead of the smaller of two p-values, which exceeded the level `cov_p` (up to .045 against .025). Across groups, a coverage finding is a warning only when its Holm-adjusted p (`p_narrow_holm`, `p_wide_holm`; one family per forecaster and direction) is below `cov_p`, and a note otherwise. Without this cap a program got at least one false warning in a direction with a probability up to .72; with it, at most .025. The cost is fewer correct warnings: in the TPB commitment layout, a relation whose intervals are 40% too narrow gets a warning with probability .04 instead of .19. In 18 of the 92 layouts computed, mostly many small groups or rows that share much of their forecast's error, no data can produce a warning in one direction; `?qtp_check` lists them and explains how to tell. Both rules were computed with known loadings; programs with a fitted tau were not tested (test CHA-044).
* **`qtp_progress()`: a documented limit of the stable-effect test.** Limitation 10 of `?qtp_progress` and the README now say that when the mean effect over conducted studies is stable, but studies not significant in the expected direction are published less often and sample sizes grow, the test can detect change in the published literature rather than in the true effect. In the one simulated condition that exceeded the limit (publication probability .2, sample sizes growing 5% a year, true mean .30), `p_stable_crps` rejected in .085 of review pairs at a nominal .05, against a limit of .075; the single tests above .075 in other conditions are listed (test SIM-012). A bias-adjusted reference (issue #12) is to be given priority, although the rates that exceeded do not use a reference. `qtp_simulate_reviews()` gains no arguments.
* **`qtp_simulate_reviews()`: the sheets are documented as idealized.** A new section, "Idealized sheets", says what the generator never writes (a blank `tau` or `k`, fixed-effect or `"other"` models, missing or wrong members, published values that differ from their members) and what a test on perturbed sheets found (test SIM-028): of 84 perturbations, 21 were shown fit for use at their design point, 44 are limits and 19 are not shown fit for use. The two main limits, also in limitation 10 of `?qtp_progress`: a published value off by .5 or 1 SE makes the change test reject too often (.126 and .292 with every member listed), and with correct published values, 25% of the members missing from `pooled_in` make the change test reject too rarely (.009 to .015; less often still with more missing). No computed value changes.
* In the intention-behavior example of the README, `coverage_narrow` and `ref_coverage_narrow` now give notes instead of warnings; the printed block was regenerated. In the integrated threat vignette, the running meta-analysis's 95% intervals for Cowling et al. (symbolic threat) are no longer found too narrow (joint p .035; the smaller of the two single p-values is .0247), so the vignette no longer names that check.

## Checked against Witte (2025)

* The HQ and TQ formulas were checked line by line against Witte (2025) and the worked examples of Witte and Zenker (2017). They match: the likelihood ratio of the commitment against zero, the Wald criteria (1 − β)/α and (1 − α)/β, HQ equal to the likelihood ratio once it passes the criterion, and the default α = β. No computed value changed.
* The documentation now says which parts are Witte's and which are qtpR's or the original analysis scripts'. `hq_signed()` implements Witte's own rule for subtracting refuted hypotheses; it is not a qtpR variant. The `s²`-scaled TQ that `summary()` reports, and the informed Bayes factor, come from the original analysis scripts. Witte's TQ, as qtpR reads it, is the unscaled sum (`qtp_trajectory(fit, "hq_signed")`). `?qtp_hq` has a new section, "Correspondence with Witte (2025)". It covers the paper's two readings of the aggregate HQ*, the log base, and the five criteria.
* `summary()` now prints "signed TQ, variance-scaled" and "Bayes factor sum, variance-scaled" under "legacy HQ/TQ".
* The README reports the results of the validation simulation.

## Release preparation

* Examples for every exported topic, including `qtp_aggregate()`, `qtp_diagnostics()`, `qtp_founders()`, `qtp_sensitivity()`, `qtp_trajectory()`, `qtp_plot()`, `qtp_table()`, `summary()` and `plot()`. The slow `qtp_check()` example is now in `\donttest{}`.
* README figures are in `man/figures`. Also new: a spelling wordlist and a pkgdown configuration.

## A second worked example, and contributing

* New vignette `vignette("itt")`: a second worked example on integrated threat theory (realistic and symbolic threat and attitudes toward migrants). It uses three reviews (2006, 2019, 2020) and 159 samples. The data are bundled as `itt-samples.csv`, `itt-reviews.csv` and `itt-membership.csv`, with their provenance in `inst/extdata/itt/`. Every sample comes from the latest review, so only the two earlier reviews can be scored, and the vignette says what the data cannot show.
* When `qtp()` flags a repeated source because an observation is copied under the same commitment, and the copies differ in other columns, the message now names those columns. If they label theory versions, it says to put the label in a `theory_version` column. `qtp_versions(by = )` with another column warns once in the same case. Flags and scores are unchanged.
* New `CITATION` (`citation("qtpR")`), `CITATION.cff`, `CONTRIBUTING.md` and a code of conduct.

## Theory revisions and the procedure

* New `qtp_versions()` scores theory versions on the union of the relations any of them commits to. A version that is silent on a relation is scored as the reference forecast there (skill 0), so, when the versions are scored on the same observations (`after = "latest"` or a year), dropping a relation changes a version's score only by what the dropped commitment did against the accumulated evidence, and that part is reported separately. Paired differences get clustered SEs and are split exactly into the parts from shared relations and from each version's own relations (`from_shared`, `from_a_only`, `from_b_only`). `after = "latest"` scores every version on observations published after the latest version was fixed; `after = "each"` gives descriptive differences only.
* New vignette `vignette("procedure")`: nine steps (state the question, date the commitments, record membership and moderators, check assumptions, score, test change, sensitivity, theory revisions, report), each with what to decide, record, run and report, worked on the bundled TPB intention-behavior reviews, with answers to common objections and a reporting checklist.

## Fixes before the validation runs

* `qtp_progress()`: when the null draws of a statistic do not vary, its `p_stable_*` is now `NA` and the print says why. This happens for two theory values with SE 0, which the stable-effect null takes to equal the effect exactly; before, any nonzero difference got the minimum p-value, 2/(draws + 1). Use the conditional test (`crps_gain_p`) for such pairs.
* `qtp_check()` on `qtp_reviews()` fits now reads the CI, sample-size and `effect_type` columns of the samples sheet, effect by effect: estimates outside their own CI, implausible implied N and mixed effect types are found for review fits too, and the reviews' own CIs are checked. The fit keeps the effect-level sheet as `fit$sheet`; scores are unchanged.
* `qtp()` no longer warns about repeated sources when observations are stacked once per theory version: `qtp_diagnostics()`'s `repeated_source` counts an observation stacked with a different `theory_version` label in each copy once. A row copied under the same commitment is still a repeated source.
* The regression test of `qtp()` on the TPB data allows a relative difference of 1e-10, because platforms differ in the last digits of the CRPS.

## Study-level checkpoints

* New `qtp_reviews()` scores each review of a relation (a meta-analysis, systematic review or data evaluation) as a forecast of the primary samples it did not pool and could not have pooled. Rows are samples, so every sample counts once: overlapping reviews are not double counted, and heterogeneity comes from the samples rather than from the spread of reviews. It scores the published estimates (default) or a recomputation from each review's members, compares each review with a running meta-analysis of the earlier samples (`reference = "cumulative"`) or of the samples the review could have pooled (`"available"`), and allows for samples clustered in papers (`paper_cor`). The holdouts `"after_cutoff"` (default), `"after_review"`, `"outside"` and `"none"` decide which samples count as forecasts. Problems are collected in `fit$issues` and raised as one warning that names the reviews and samples.
* New `qtp_samples()` prepares a samples sheet: several effects from one sample are averaged into one composite (`effect_cor = .8`), and errors name the samples and sheet rows.
* New `qtp_progress()` answers, for each pair of successive reviews: did the later one forecast the new samples better, taking both values as given; how much better should it be from its precision alone; is the gain larger than precision explains when both are treated as estimates of a stable effect (a simulation test whose seed is stored, leaving the caller's random-number stream as it was); and did the pooled estimate move (a change test that allows for shared samples). It also tests each review against the running meta-analysis, pools the pairs of each relation (Holm-adjusted across relations), and describes gains within strata (`by =`). Methods: `print()`, `summary()`, `plot()` and `as.data.frame()`.
* New `qtp_decompose()` splits a review's skill against the running meta-analysis into analysis, selection and recency, each with the value precision alone would give.
* New `qtp_membership()` shows which samples each review pooled and which it was scored on.
* `summary()`, `plot()`, `qtp_diagnostics()` and `qtp_sensitivity()` have methods for review fits; `qtp_aggregate()` and `qtp_trajectory()` work on them unchanged.
* Theory values enter the reviews sheet as rows with `kind = "theory"`; their comparisons with reviews are kept apart from the chain of reviews.
* New `qtp_simulate_reviews()` simulates primary samples and the reviews that pooled them, with a stable or drifting effect, a change in methods, or several samples per paper.
* New `qtp_fisher_z()` and `qtp_se_from_ci()` convert correlations and confidence intervals to the analysis scale.
* `qtp_read()` and `qtp_template()` gain `type = c("effects", "samples", "reviews", "membership")`. The `"effects"` layout reads and writes exactly as before. Templates for the new sheets and a hypothetical example (`checkpoint-example-samples.csv`, `checkpoint-example-reviews.csv`) are bundled.
* `qtp_diagnostics()` and `qtp_sensitivity()` are now S3 generics. Their methods for `qtp()` fits keep the previous behavior, and positional arguments still work.
* `qtp()` results are unchanged: a new regression test compares fits of the bundled TPB data, their summaries, aggregates, trajectories, diagnostics and sensitivity tables, and `qtp_read()` and `qtp_template()` output, with a snapshot taken before these changes (`tools/make-regression-snapshot.R`), to a relative tolerance of 1e-10; `qtp_read()` and `qtp_template()` output must be identical.
* The help pages of `qtp()` and `qtp_compare()` now say that clustered standard errors are conditional on the commitments: exact for fixed theory values, conditional for estimated benchmarks such as meta-analyses, with `qtp_progress()` for unconditional tests of estimated checkpoints. `?qtp_diagnostics` points from `known_overlap` to `qtp_reviews()`.
* The README has a new section, "Reviews as checkpoints", and the vignette new sections 7 ("Reviews as checkpoints", replacing "Repeated samples") and 8 (a simulation of stable, drifting and changing programs). `qtp_overlap()` remains the low-level overlap calculator.

## Assumption checks

* New `qtp_check()` runs about 40 checks on `qtp()` and `qtp_reviews()` fits, grouped by assumption: data integrity, heterogeneity (DL, Paule-Mandel and REML tau with Q-profile intervals), independence (ICC, design effect, CR2 standard errors with Satterthwaite df), normality and calibration (PIT tests with one row per cluster resampled, coverage, scale bounds), exchangeability (effect types, founder deviation, trends, labels), influence and the legacy HQ/TQ assumptions. `qtp_check_thresholds()` returns the default thresholds.
* `print()` gives an overview with one verdict per assumption (FAIL, WARN, NOTE, PASS, N/A). `print(x, detail = TRUE)` shows each test's statistic and threshold with a recommendation of what to try next, and `summary()` returns one row per check with its verdict and advice.

## Fixes from an adversarial review (2026-12-05)

* `qtp_check()`: the PIT and coverage tests now include the error that rows scored against one commitment (or one reference forecast) share. Before, correctly specified programs failed `pit_commitment` most of the time; in simulation the rejection rate is now close to nominal (5.9%, MC SE 0.8%), while biased commitments are still flagged. On the bundled TPB fit, `pit_commitment` changes from serious to ok.
* `qtp_check()`: `tau_influential_row` picks the row that changes tau most by factor; `founder_deviation` judges stacked theory versions against their own anchor; `tau_hindsight` is skipped for prequential and supplied tau; advice texts depend on the overlap state, the effect scale and the fit's clustering unit; the detailed view lists checks that passed for some scores.
* `qtp_reviews()`: a review whose data hold more members than its `k` no longer gets a variance larger than a k-sample pool can have (a one-sample review gets SE^2 + tau^2 exactly); issues name the relation of multi-relation reviews; a membership entry for a sample of another relation says so; numeric sample and paper IDs are no longer written in scientific notation.
* `qtp_progress()`: the printed Monte Carlo SE of the stable-effect p-value is that of a doubled tail, sqrt(p(2 - p)/D); the nested-overlap SE is no longer described as a bound; no seed is reported when no draws were made; `first_seen` ignores reviews without a commitment.
* `qtp_fisher_z()` gives missing SEs for missing sample sizes; `qtp_se_from_ci()` names missing df; `qtp_simulate_reviews()` returns plain row names.

## Real worked example

* `inst/extdata/tpb-ib-*.csv`: dual-coded study-level data for TPB intention -> behavior (140 samples from 119 papers, 8 reviews 1988-2011), with provenance, derivations and validation notes in `inst/extdata/tpb-ib/`. The README uses it as a worked example, after a new section on the history of the approach.

# qtpR 0.0.1.9005

## Prediction accuracy

* New `qtp_accuracy()` scores each commitment as a forecast with the CRPS, the log score, standardized errors and interval coverage. Its predictive distribution `N(delta, se^2 + delta_se^2 + tau^2)` includes between-study heterogeneity, estimated by the new `qtp_tau()`.
* `qtp()` adds these scores to every fit and, with `reference = "cumulative"` (default), compares each commitment with a random-effects meta-analysis of all earlier years (`skill_crps`, `skill_log`).
* A commitment copied from an estimate in the data carries that estimate's share of between-study variance (`anchor_tau_share` from `qtp_founders()`, `commitment_sd` in fits), as the reference forecaster does for the same estimate. Without it, empirical benchmarks looked miscalibrated and lost skill because of how heterogeneity was counted.
* `tau = "relation"` (default) estimates heterogeneity from all usable rows of each relation, whatever the holdout policy. `tau = "prequential"` uses only earlier rows. Fallbacks to other relations' median or to 0 are reported in `tau_source`, `qtp_diagnostics()` and the fit's issues. Supplied `tau` accepts `tapply()` and `qtp_tau()` output.
* Repeated identical rows (for example, observations stacked once per theory version) count once in the reference forecaster and in `tau`.
* `summary()` and `qtp_aggregate()` report mean CRPS, calibration and skill with source-clustered standard errors next to the evidence-against-zero (HQ/TQ) totals, which are now labeled as such.
* `qtp_compare()` adds log-score and CRPS gains that allow for heterogeneity; its new `summary()` method averages gains with clustered standard errors.

## Breaking changes

* `qtp()` requires `founder`. The old default (`"earliest"`) silently replaced supplied commitments.
* `holdout = c("source", "later", "none")` replaces `exclude_founders`, which still works with a deprecation warning. The default `"source"` now also excludes rows published before their commitment (retrodictions). On the bundled TPB data this excludes 6 more rows, all of them unscorable, so the totals are unchanged.
* The generic exports `diagnostics()` and `sensitivity()` were removed (they clashed with other packages); use `qtp_diagnostics()` and `qtp_sensitivity()`. Sensitivity policies are named `none`, `source` and `later`.
* `qtp_periods()` and `qtp_trajectory()` accumulate available scores by default instead of making every later cumulative value missing after one unscorable year. `missing = "propagate"` makes the cumulative value missing from the first year containing any unscored row. Cumulative values are `NA` before the first year with a score. `qtp_trajectory()` reports `unscored` rows per year, and, for skill scores, `no_reference` rows that have no earlier evidence and so cannot have skill.
* `plot.qtp_fit()` types are `"accuracy"` (default, cumulative CRPS skill), `"calibration"` and `"evidence"` (also `"trajectory"`). The evidence plot shows the cumulative series as well as the annual totals.
* Rows without a commitment are never included. `print()`, `summary()` and `qtp_aggregate()` distinguish included rows from scored rows (with an estimate and SE) and report the sources behind each; excluded rows are counted by reason.

## Bug fixes

* `qtp_read()` no longer drops rows silently when a CSV is saved in Excel's default Windows-1252 encoding. It also reads semicolon/decimal-comma and tab-separated files, treats whitespace-only cells as missing, and no longer requires `delta`/`delta_se` columns.
* With `founder = "provided"`, missing anchor IDs no longer produce an empty fit. Theory-derived commitments without an anchor are treated as external, and a fit with nothing to score is an error that explains why. Anchor IDs that match no `source_id` trigger a warning that suggests near matches.
* With `founder = "earliest"`, tied first-year estimates are pooled by default (`ties = "pool"`). Previously a tie silently dropped the relation, including the main attitude-intention relation of the bundled data. Several estimates from one source are always pooled.
* Data columns named `alpha`, `beta`, `a` or `b` no longer override the function arguments.
* Column arguments accept strings, bare names and variables holding names; a variable naming a column wins over a column with the variable's own name, so wrappers such as `function(data, se) qtp(data, se = se)` work. `source`, `delta` and `delta_se` columns can be mapped; errors name the missing column.
* `qtp_sensitivity()` rows equal refits with each holdout policy; previously they reused the fitted policy's heterogeneity estimates.
* `qtp_aggregate(by = )` keeps rows with a missing grouping value as the group `"<NA>"`.
* Skill scores are unavailable, rather than 0, when `reference = "none"`.
* Plots no longer fail when no year lacks a score.
* `anchor_id = "external"` no longer triggers the unmatched-ID warning. A `source_id` containing `;` is an error, because `;` separates pooled anchor IDs.
* `qtp_read()` keeps unlabeled columns (dropping them when empty), chooses the separator that finds the required columns, accepts old Mac line endings, and explains UTF-16 files without a byte-order mark.
* Clustered standard errors ignore empty factor levels; `qtp_compare()` rejects missing cluster IDs.
* Blank (logical `NA`) columns no longer make `qtp_score()` fail.
* `qtp_sensitivity()` re-scores the positive-only HQ columns as well.
* Diagnostics report `founder_status` and give `NA` rather than 0 later sources when the commitment year is unknown. Warnings are consolidated into one message and count only scored rows.
* `qtp_score()` flags Bayes factors that favor a commitment although the observation is closer to zero (`bf_misleading`).
* New `print()` method for fits, so printing no longer dumps every row.

## Other

* Documentation moved to roxygen2, with one help page per function, formulas and references. Tests moved to testthat. New `qtp_template()`. The README and vignette were rewritten, and the README figures are now generated by `tools/readme-figures.R`.
