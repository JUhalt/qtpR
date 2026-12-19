# qtpR 0.0.1.9006

## Breaking changes before the first release

These renames make the names say what the functions do. No computed value changes.

* `qtp_score()` is now `qtp_hq()`. The new name shows that it computes Witte's HQ, a legacy index of evidence against zero.
* `qtp_checkpoint()` is now `qtp_overlap()`, because "checkpoint" now means a review.
* `qtp(founder = )` and `qtp_founders(founder = )` are now `commitment =`, matching `qtp_reviews(commitment = )`.
* `qtp(framework = )` is now `evidence = c("both", "signed", "bayes")`. `"signed"` replaces `"frequentist"`.
* Fits store these settings under the new names: `fit$commitment` instead of `fit$founder`, and `fit$evidence` instead of `fit$framework`. `qtp_reviews()` fits no longer carry `founder = "reviews"`, and their `framework` element (`"none"`) is now `evidence`. Code that reads the old names gets `NULL`.
* `qtp_calibration()` is removed. It returned prediction errors, not calibration. `qtp_hq()` already returns `signed_error` and `absolute_error`, and `qtp_accuracy()` scores calibration.
* The raw review-level extractions `ch_meta.csv` and `itt_meta.csv` moved from `inst/extdata` to `data-raw/review-level/`. They were not in qtpR's format, so they are no longer installed. Both are retired and must not be used for analysis: an audit against the source PDFs found the integrated threat table unusable (`tools/data-audit-itt.md`), and the intergroup contact table has the same origin.
* qtpR now requires R 4.2.0 or later.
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

## Defaults changed after the simulation tests of 2026-12-18

Six defaults were tested by simulations whose decision rules were frozen before they ran (`studies/sim3-defaults/`; the joint report is in `studies/sim3-defaults/report/`). On 2026-12-19 the maintainer accepted the changes below.

* **`qtp_check()`: `tau_sensitivity` and `tau_hindsight` are notes.** They give the 95% coverage, mean z² and mean skill of the fit and of the rescored model, and say that no threshold is warranted; they no longer give a warning, so `print()` and `summary()` count them as NOTE. Under a correctly specified model the former rule warned in .33 (Paule-Mandel) and .17 (leave-one-out) of simulated programs with the layout of the TPB sheet, and no tested threshold kept the false-warning rate at or below .075 in every layout (test CHB-016). The thresholds `sens_coverage` and `sens_skill_se` no longer have an effect; they stay in `qtp_check_thresholds()` so that existing code runs.
* **`qtp_check()`: a new coverage rule.** Within a group, "too narrow" is now one exact test of the joint count of rows inside the 50% and 95% intervals (`p_narrow` in `x$coverage`), instead of the smaller of two p-values, which exceeded the level `cov_p` (up to .045 against .025). Across groups, a coverage finding is a warning only when its Holm-adjusted p (`p_narrow_holm`, `p_wide_holm`; one family per forecaster and direction) is below `cov_p`, and a note otherwise. Without this cap a program got at least one false warning in a direction with a probability up to .72; with it, at most .025. The cost is fewer correct warnings: in the TPB commitment layout, a relation whose intervals are 40% too narrow gets a warning with probability .04 instead of .19. In 18 of the 92 layouts computed, mostly many small groups or rows that share much of their forecast's error, no data can produce a warning in one direction; `?qtp_check` lists them and explains how to tell. Both rules were computed with known loadings; programs with a fitted tau were not tested (test CHA-044).
* **`qtp_compare()`: `tau` has no default.** A call without `tau` stops and points to `qtp_tau()`; `tau = 0` still works when it is stated. The former default of 0 failed, where a DerSimonian-Laird (DL) estimate per relation did not, in 841 of 3,312 simulated comparisons with true tau above 0: the sign of the mean gain was wrong in more than .05 of replications, or the test of equally good commitments rejected in more than .075 (test REV-056). Both estimated defaults had shortfalls of their own (122 for a DL estimate per relation, 486 for one DL estimate from all rows), so neither replaces it. `?qtp_compare` has a new section, "Choosing tau", with what `tau` does to the two gains, the measured shortfalls and the scope. Code that omitted `tau` must now state it; the package's own calls already did.
* **A blank commitment SE is an error for most commitments.** In `qtp()`, a blank `delta_se` on a scored row whose commitment is neither theory-derived nor copied from an estimate in the data (`anchor_tau_share` 0) stops with an error that names the rows; before, it was read as 0 and listed among the issues. Enter `delta_se = 0` for an exact prediction. In simulated programs with such commitments, reading the blank as 0 changed the accuracy label of .06 to .42 of programs (against a limit of .02) as the unstated SD went from .05 to .20 (test SCO-016). The run cannot choose between an error and a warning; the error was chosen so that an unstated uncertainty is never read as 0, as with `tau` above. Theory-derived commitments and commitments copied from the data keep the former reading, because the run did not test a rule for them; rows without a commitment are not affected. The same rule applies where the package rescores a fit (`qtp_check()` and its founder table). `qtp_accuracy()` and `qtp_compare()`, which have no anchor information, stop on any missing commitment SD of an observation they score; `delta_se = 0` (or `predecessor_se = 0`, `revised_se = 0`) stays available. None of the bundled data uses a blank `delta_se` on a scored row.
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
