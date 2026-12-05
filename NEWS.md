# qtpR 0.0.1.9005

## Prediction accuracy

* New `qtp_accuracy()` scores each commitment as a forecast with the CRPS, the log score, standardized errors and interval coverage. Its predictive distribution `N(delta, se^2 + delta_se^2 + tau^2)` includes between-study heterogeneity, estimated by the new `qtp_tau()`.
* `qtp()` adds these scores to every fit and, with `reference = "cumulative"` (default), compares each commitment with a random-effects meta-analysis of all earlier years (`skill_crps`, `skill_log`).
* A commitment copied from an estimate in the data carries that estimate's share of between-study variance (`anchor_tau_share` from `qtp_founders()`, `commitment_sd` in fits), as the reference forecaster does for the same estimate. Without it, empirical benchmarks looked miscalibrated and lost skill because of how heterogeneity was counted.
* `tau = "relation"` (default) estimates heterogeneity from all usable rows of each relation, whatever the holdout policy. `tau = "prequential"` uses only earlier rows. Fallbacks to other relations' median or to 0 are reported in `tau_source`, `qtp_diagnostics()` and the fit's issues. Supplied `tau` accepts `tapply()` and `qtp_tau()` output.
* Repeated identical rows (for example, observations stacked once per theory version) count once in the reference forecaster and in `tau`.
* `summary()` and `qtp_aggregate()` report mean CRPS, calibration and skill with source-clustered standard errors next to the evidence-against-zero (HQ/TQ) totals, which are now labelled as such.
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
* `qtp_read()` keeps unlabelled columns (dropping them when empty), chooses the separator that finds the required columns, accepts old Mac line endings, and explains UTF-16 files without a byte-order mark.
* Clustered standard errors ignore empty factor levels; `qtp_compare()` rejects missing cluster IDs.
* Blank (logical `NA`) columns no longer make `qtp_score()` fail.
* `qtp_sensitivity()` re-scores the positive-only HQ columns as well.
* Diagnostics report `founder_status` and give `NA` rather than 0 later sources when the commitment year is unknown. Warnings are consolidated into one message and count only scored rows.
* `qtp_score()` flags Bayes factors that favour a commitment although the observation is closer to zero (`bf_misleading`).
* New `print()` method for fits, so printing no longer dumps every row.

## Other

* Documentation moved to roxygen2, with one help page per function, formulas and references. Tests moved to testthat. New `qtp_template()`. The README and vignette were rewritten, and the README figures are now generated by `tools/readme-figures.R`.
