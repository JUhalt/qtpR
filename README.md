# qtpR

How well does a published effect hold up as a quantitative prediction for the next study? **qtpR** compares an observed estimate with two commitments: a specified effect and a null effect of zero. It reports the likelihood evidence alongside the size and direction of the prediction error.

The package grew out of Joshua Uhalt's analysis of the Theory of Reasoned Action, Theory of Planned Behavior, and Reasoned Action Approach (TRA/TPB/RAA). In that application the first eligible meta-analytic estimate for each relation supplied a historical benchmark. A researcher with a prospectively specified prediction can enter it directly.

## Try the published-effect benchmark

Install the development version with `remotes::install_github("JUhalt/qtpR", dependencies = TRUE, build_vignettes = TRUE)`. Access to the private repository requires an authenticated GitHub account with permission to read it.

```r
library(qtpR)

effects <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
scores <- with(effects, qtp_score(estimate, se, delta, delta_se))
annual <- qtp_periods(effects$year, scores$signed_scaled)

qtp_table(subset(annual, year %in% c(1988, 1996, 2010)))
qtp_plot(annual)
```

| Year | Rows | Scored | Signed TQ | Mean per scored row |
|---|---:|---:|---:|---:|
| 1988 | 13 | 13 | 2.018 | 0.155 |
| 1996 | 5 | 0 | — | — |
| 2010 | 20 | 20 | −0.327 | −0.016 |

The five estimates from 1996 lack usable scores. The negative contribution in 2010 has a different meaning: the scores that year favored zero in aggregate. Across the full series, 478 of 519 rows contributed to a signed, variance-scaled TQ of 32.06845.

![Annual signed contributions in the TRA/TPB/RAA benchmark, showing missing scores in 1996 and a negative total in 2010.](figures/tpb-annual.png)

A year can contribute more total evidence simply because it contains more estimates. Read the annual total alongside the mean and the number scored. When a whole observed period lacks scores, the strict cumulative column is missing from that point forward.

## What happens when the founding evidence is held out?

The manuscript includes the founding estimates in its historical total. To reproduce that calculation, keep the supplied commitments and include their sources. To evaluate a commitment on a subsequent publication, compare the same model under a stricter inclusion rule.

```r
fit <- qtp(effects, founder = "provided", exclude_founders = FALSE, framework = "both")
summary(fit)
audit <- diagnostics(fit)
subset(sensitivity(fit), alpha == .05 & beta == .05)
plot(fit, type = "calibration")
```

| Evaluation against the archived commitments | Eligible rows | Scored | Signed TQ | Bayesian TQ |
|---|---:|---:|---:|---:|
| All observations | 519 | 478 | 32.068 | 35.897 |
| Different source from the anchor | 375 | 341 | 20.113 | 23.828 |
| Later publication and different source | 367 | 339 | 19.913 | 23.596 |

Both totals use variance-scaled scores. Mean signed contribution per scored row falls from 0.067 to 0.059 in the last comparison. The remaining publications can still share primary studies. The benchmark lacks the membership lists needed to quantify that overlap.

![Observed correlations against their archived founding commitments, with the identity line marking perfect agreement.](figures/tpb-calibration.png)

Distance from the line shows the prediction error. The likelihood score asks how well the commitment fits relative to zero. For a commitment of .30, an observation of .60 can strongly favor the commitment over zero even though it overshoots by .30.

For a new program, `qtp(data, effect = r, founder = "earliest")` uses each relation's earliest eligible estimate and excludes its source from evaluation. Tied first-year candidates require an explicit choice. Use `hq_original()`, `hq_signed()` and `hq_bayes()` for individual evidence calculations. The Bayesian function returns the natural log of the predictive Bayes factor against zero.

## Input sheet

A founding value can be implied by a formal theory (`theory_derived`), fixed from earlier evidence before evaluation (`prospective_empirical`), or reconstructed from the historical record (`historical`). Record how and when the numerical value was chosen. The bundled TPB commitments are historical. For a quantitative revision of an earlier theory, use `qtp_compare()` on common held-out outcomes for which both versions specify a value.

Two meta-analyses can report different estimates while drawing on many of the same participants. Use `qtp_checkpoint()` with complete, relation-specific sample IDs to identify what entered, disappeared or returned. With aligned primary effects, sampling variances and fixed weights, it also computes the sampling covariance and estimates the effect among samples first seen at the current checkpoint. See the [checkpoint example](vignettes/getting-started.Rmd#repeated-samples).

Download the [blank CSV](inst/extdata/qtp-template.csv) or copy it from an installed package. Open it in Excel or LibreOffice Calc, enter one estimate per row, and save as **UTF-8 CSV** with comma separators. Files can live anywhere on your computer.

```r
file.copy(system.file("extdata", "qtp-template.csv", package = "qtpR"), "my-effects.csv")
# Fill in the sheet, save it, then:
my_effects <- qtp_read("my-effects.csv")
```

| Column | What to enter |
|---|---|
| `source_id`, `relation` | A stable study or meta-analysis ID and the relationship tested |
| `year` | Publication year |
| `estimate`, `se` | Observed effect and its positive standard error on the same scale |
| `delta`, `delta_se` | Predicted effect and the standard deviation of its normal prior. Leave `delta_se` blank for likelihood-only scoring; zero specifies a point prior. |

Add columns such as `anchor_source`, `anchor_year`, outcome, subgroup, or a primary-study identifier to preserve the extraction record. The importer retains them. If one study supplies both the anchor and the observation, flag that comparison before interpreting it as evidence of predictive performance.

## Data and methods

The [TPB scoring data](inst/extdata/tpb.csv) contain the inputs and source identifiers used in the manuscript benchmark. The [integrated threat](inst/extdata/itt_meta.csv) and [intergroup contact](inst/extdata/ch_meta.csv) sheets preserve the earlier extractions in their original schema. Read those with `read.csv()`, select comparable effects and document an anchor before scoring. Their relation definitions and effect metrics differ.

The TPB file preserves the archived standard errors, including 12 estimates converted from Hedges' *g* whose interval widths remained on the original scale. The [methods audit](AUDIT.md) reports the sensitivity to transforming those endpoints and explains the treatment of founding estimates, missing years and overlapping samples. A high likelihood score can accompany a large prediction error; the [worked example](vignettes/getting-started.Rmd) shows how to inspect both.

[Witte's original framework](https://doi.org/10.1027/2151-2604/a000606) · [Manuscript research materials](https://osf.io/ks8wp/)

## Methodological validation

The [study and results](studies/sim1-trajectory-labels/SUMMARY.md) examine how well HQ trajectories distinguish improving, stable, and worsening predictions. The [protocol](studies/sim1-trajectory-labels/PROTOCOL.md) records the generating models, cutoff choices, and independent criteria. Run the [base R analysis](studies/sim1-trajectory-labels/run.R) from the repository root. The [classification figure](studies/sim1-trajectory-labels/outputs/trajectory-recovery.png) compares the rules on the same simulated programs.
