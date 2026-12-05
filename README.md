# qtpR · Evaluating the quantitative commitments of research programs

A research program commits to numbers: attitudes should correlate about .45 with intentions, an intervention should move behaviour by about a fifth of a standard deviation. **qtpR** asks how well those commitments anticipate the evidence that follows, and whether revisions improve them.

It reports two families of scores that answer different questions:

| Question | Scores | Use for |
|---|---|---|
| How accurate was the commitment, and did it beat simply pooling the evidence available at the time? | Proper scoring rules (CRPS, log score), calibration (standardized error, interval coverage), skill against a running meta-analysis, paired comparisons of revisions | Appraising predictions and theory revisions |
| Does the evidence favour the commitment over an effect of zero? | Witte's hypothesis quality (HQ) and theory quality (TQ), a signed variant, an informed Bayes factor | Reproducing earlier HQ/TQ analyses |

The second family is **not** a measure of accuracy or progress (see [why](#why-evidence-against-zero-is-not-accuracy)).

[Install](#install) · [Quick start](#quick-start) · [Why evidence against zero is not accuracy](#why-evidence-against-zero-is-not-accuracy) · [Scoring formulas](#scoring-formulas) · [Commitments and holdout](#commitments-and-holdout) · [Choosing a starting point](#choosing-a-starting-point) · [Your own data](#use-your-own-data) · [Revisions and repeated samples](#theory-revisions-and-repeated-samples) · [Status](#status-and-validation)

## Install

```r
# install.packages("remotes")
remotes::install_github("JUhalt/qtpR", dependencies = TRUE, build_vignettes = TRUE)
```

While the repository is private, installation needs a GitHub personal access token with access to it (set `GITHUB_PAT`).

## Quick start

The bundled example holds 519 effects from 60 meta-analyses of the Theory of Reasoned Action, Theory of Planned Behavior and Reasoned Action Approach (1988–2025). Each relation's commitment is a historical benchmark: the first meta-analytic estimate of that relation.

```r
library(qtpR)

tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
fit <- qtp(tpb, founder = "provided")   # warns about issues to review
summary(fit)
```

```text
Program summary (founder = 'provided', holdout = 'source', tau = 'relation')
369 rows included from 56 sources; commitments: historical

Prediction accuracy (341 scored rows from 51 sources)
  mean absolute error 0.184   mean CRPS 0.136   95% coverage 0.903
  mean z -0.377 (bias)   mean z^2 1.248 (about 1 if calibrated)
  skill vs cumulative meta-analysis of earlier years (339 rows from 51 sources; positive favours the commitments):
    CRPS -0.051 (SE 0.003)   log score -0.423 (SE 0.047)

Evidence against zero (Witte HQ/TQ; not a measure of accuracy)
  signed TQ 20.113 over 341 rows
  Bayesian TQ 23.828 over 341 rows
```

A row counts as a test of its commitment only if it comes from another source and was not published before the commitment. Here 150 of 519 rows are held out: 137 from the founding meta-analyses themselves, 6 retrodictions and 7 without a commitment. Of the 369 included rows, 341 have the estimate and SE needed for a score.

Allowing for between-study heterogeneity, including that of the founding estimate itself, 90% of later effects fall inside the benchmarks' 95% predictive intervals, so their stated uncertainty is about right (mean z² = 1.25). They do overpredict later effects (mean z = −0.38). They also predict later evidence worse than a meta-analysis of the rows published before each observation, by .051 CRPS per observation (SE .003, clustered by source). Meanwhile their evidence-against-zero TQ keeps rising:

```r
plot(fit, type = "accuracy")   # cumulative CRPS skill against the running meta-analysis
plot(fit, type = "evidence")   # Witte's cumulative TQ
```

![Cumulative CRPS skill of the TPB benchmarks against a running meta-analysis, falling over time](figures/tpb-accuracy.png)

![Cumulative evidence-against-zero TQ for the same rows, rising over time](figures/tpb-evidence.png)

`fit$issues` and `qtp_diagnostics(fit)` list, per relation, how its commitment was resolved, how many independent later sources it has, its heterogeneity, converted effect sizes and shared sources. `qtp_trajectory(fit, score)` gives any score by year. `qtp_sensitivity(fit)` repeats the summary under each holdout policy and Wald threshold; each row equals a refit with that `holdout`:

| Holdout policy | Included | Scored | Signed TQ | Bayesian TQ | Mean CRPS | 95% coverage |
|---|---:|---:|---:|---:|---:|---:|
| `"none"` (founders scored against themselves) | 512 | 478 | 32.068 | 35.897 | .107 | .93 |
| `"source"` (default) | 369 | 341 | 20.113 | 23.828 | .136 | .90 |
| `"later"` (published after the commitment's year) | 367 | 339 | 19.913 | 23.596 | .136 | .90 |

The first row reproduces the TQ of the original manuscript analysis. More than a third of that TQ (11.96 of 32.07) comes from founding estimates scored against themselves. Skill is the same under every policy (CRPS −.051), because the founding rows have no earlier evidence to compare with.

## Why evidence against zero is not accuracy

Outside its inconclusive zone, the variance-scaled signed HQ of an observation `y` against commitment `δ` is exactly

```text
s² × log LR = y²/2 − (y − δ)²/2
```

That is half the reduction in squared error achieved by `δ` relative to a forecaster that always predicts zero. Any commitment of the right sign that beats "zero" earns credit, and observations that overshoot the commitment earn more:

```r
qtp_score(estimate = c(.30, .60), se = .05, delta = .30)[c("signed_scaled", "absolute_error")]
qtp_accuracy(estimate = c(.30, .60), se = .05, delta = .30, tau = .10)[c("z", "crps", "covered_95")]
```

| Observed | Scaled signed HQ | Absolute error | CRPS | Inside 95% interval |
|---:|---:|---:|---:|:---:|
| .30 | .045 | .00 | .026 | yes |
| .60 | .135 | .30 | .237 | no |

Summed over a literature, TQ also grows with publication volume, and it cannot tell a program whose predictions improve from one whose predictions deteriorate. It does not reward theory-specific content either. On the TPB rows above, a commitment of .25 for every relation, with no theory behind it, earns a higher signed TQ (22.75) than the real benchmarks (20.11). The accuracy scores rank the two about equal on CRPS (.134 vs .136) and favour the benchmarks on log-score skill (−.42 vs −.79). Neither beats the running meta-analysis, which is the comparison that asks whether a commitment added anything to the evidence already available.

## Scoring formulas

All scores use the observation `y`, its sampling standard error `s`, the commitment `δ` (`delta`) and its uncertainty `u` (`delta_se`), on one effect scale. Logs are natural.

**Prediction accuracy** (`qtp_accuracy()`). A commitment is a forecast of the next observed effect. Its predictive distribution is `N(δ, σ²)` with `σ² = s² + u² + τ²`, where `τ` is the between-study SD of true effects. A commitment copied from an estimate in the data is itself one draw from the heterogeneous literature, so `qtp()` adds that estimate's share of `τ²` to `u²` (column `commitment_sd`). Scores:

- **CRPS:** in effect-size units, lower is better; it equals the absolute error when `σ` is zero.
- **Log score:** `log φ(y; δ, σ)`, higher is better.
- **Standardized error:** `z = (y − δ)/σ`, with mean near 0 and mean square near 1 when calibrated.
- **Coverage:** of the 50/80/95% predictive intervals.

With `reference = "cumulative"` each observation is also forecast by a random-effects meta-analysis of all rows of its relation from earlier years. **Skill** is the difference in CRPS or log score, positive when the commitment wins. Its mean has a standard error clustered by source. `plot(fit)` shows its cumulative sum over years. The log-score skill rewards honest uncertainty more sharply, but one observation far outside a narrow forecast can dominate it. Rows published in the same year are scored separately, so its sum is not a Bayes factor.

By default `τ` is estimated once per relation (`qtp_tau()`, DerSimonian–Laird) from all its rows, and both forecasters use it. That gives them the same, stable spread, but it uses evidence published after each forecast. `tau = "prequential"` uses only earlier rows, so no forecast sees later evidence. With few earlier rows that estimate is noisy, and an estimate of zero makes both forecasters overconfident. A relation with too few rows borrows the median of the other relations, or 0, and `fit$issues` says how many scored rows did so.

**Evidence against zero** (`qtp_score()`). The log likelihood ratio of `N(δ, s²)` against `N(0, s²)` is

```text
L = [y² − (y − δ)²] / (2s²)
```

Its Wald bounds are `U = log((1 − β)/α)` and `D = log(β/(1 − α))`, which are ±2.944 at the default `α = β = .05`. `hq_original()` keeps `L ≥ U`, and `hq_signed()` also keeps `L ≤ D`; otherwise the score is zero. `hq_bayes()` is the log Bayes factor of `N(δ, s² + u²)` against `N(0, s²)`:

```r
hq_bayes(estimate = .30, se = .10, delta = .20, delta_se = .10)   # 3.903426
```

A wide `u` lets the Bayes factor favour `δ` even when `y` is closer to zero than to `δ`; such rows are flagged in `bf_misleading`. TQ sums `s²`-scaled scores. The scaled Bayesian sum is a descriptive index, not a Bayes factor.

## Commitments and holdout

`founder` must be chosen explicitly:

- **`founder = "provided"`** scores the `delta` column. Record where each commitment came from:
  - **`anchor_type`:** `theory_derived` (a formal model implies the value), `prospective_empirical` (fixed before the evaluation data), `historical` (a retrospective benchmark) or `unspecified`.
  - **`anchor_id`:** the source it came from. Use the row's own `source_id` when that source is in the data, or `external` otherwise. Theory-derived commitments without an `anchor_id` are treated as external, and other unmatched IDs trigger a spelling check.
  - **`anchor_year`:** the year the commitment was fixed.
- **`founder = "earliest"`** uses the first estimate of each relation in the data. Tied earliest estimates from different sources are pooled (`ties = "pool"`) or dropped (`ties = "drop"`). The earliest estimate in a spreadsheet is an empirical benchmark, not a theoretical prediction, and not necessarily the earliest in the literature.

`holdout = "source"` (default) scores only rows from other sources that do not predate the commitment. `"later"` also drops rows from the commitment's own year. `"none"` scores everything, including founders against themselves. Rows without a commitment are never scored.

Leave `delta_se` blank only for exact predictions; the accuracy scores then treat the commitment as a point value. For an empirical commitment from outside the data, record its full uncertainty in `delta_se`, including between-study heterogeneity if it is a single study's estimate.

## Choosing a starting point

Suppose a theory says attitudes should predict intentions. The first primary study reports a correlation of .15, and a later meta-analysis reports .30. A subsequent study finding .16 is close to the first study, below the pooled benchmark and consistent with the theory's directional prediction. All three statements can be true. Each starting point asks a different historical question: how well did the first study anticipate later samples, and how well did the pooled estimate anticipate evidence collected after the review? If the theory specified only a positive association, both numbers came from data.

| Starting point | What a later comparison can tell you |
|---|---|
| A numerical prediction derived from the theory | How closely later observations match the magnitude the theory specified. Record the derivation and date. |
| An early primary study | How well that study's estimate generalizes to later samples. Retain its sampling uncertainty. |
| A dated meta-analysis | How well the pooled estimate predicts subsequent evidence for the same relation and population. Record which samples supplied the estimate. |
| A dated theory revision | Whether the revised prediction improves on the predecessor when both are scored on the same eligible outcomes. |

The TPB example uses the first eligible meta-analysis of each relation as a **historical benchmark**. That supports a precise claim: how well early pooled estimates anticipated later findings. The stronger claim that the theory itself predicted a particular magnitude needs a source showing where the theory committed to that number. In `founder = "earliest"`, *earliest* means the first eligible estimate **in the supplied data for that relation**. An earlier primary study may exist outside the sheet. A pooled estimate can be more precise, but that precision alone cannot establish that the theory committed to its value.

To compare starting points fairly, fix each prediction, then score both on the same observations collected after the later benchmark was set. Exclude samples used to form either estimate: in the example above, studies already pooled into the .30 estimate cannot supply an independent test of it. Use `founder = "provided"` for dated commitments and `qtp_compare()` for paired predictions. The holdout policies in `qtp_sensitivity(fit)` change which observations are scored against the existing commitment. Trying a different founding value requires supplying that value.

## Use your own data

```r
qtp_template("my-effects.csv")          # write the blank template, fill it in, save as CSV
my_effects <- qtp_read("my-effects.csv")
my_fit <- qtp(my_effects, founder = "provided")
summary(my_fit)
qtp_diagnostics(my_fit)
```

`qtp_read()` accepts Excel's default Windows encoding, semicolon- or tab-separated files, decimal commas, blank cells and unlabelled columns. It needs one row per effect estimate:

| Columns | What to record |
|---|---|
| `source_id`, `relation`, `year` | Stable study or meta-analysis ID, relationship tested, publication year (required) |
| `estimate`, `se` | Effect and positive sampling standard error on one scale (required) |
| `delta`, `delta_se` | Commitment and its uncertainty (for `founder = "provided"`; leave `delta_se` blank only for exact predictions) |
| `anchor_type`, `anchor_id`, `anchor_year` | Origin, source and year of the commitment |
| `theory_version`, `anchor_rationale` | Version of the theory and how the value was chosen. `qtp_aggregate(fit, by = "theory_version")` summarizes by version |
| `primary_studies`, `metric` | Semicolon-separated primary-study IDs (for overlap checks) and effect metric |

Column names can be mapped: `qtp(d, founder = "provided", effect = "r", se = "r_se", source = "study")`. To score two theory versions on the same observations, stack the rows once per version with a `theory_version` column. The reference forecaster and `τ` count each observation once, and `qtp_aggregate(fit, by = "theory_version")` compares the versions. `qtp_compare()` gives paired gains with clustered standard errors.

## Theory revisions and repeated samples

**Revisions.** `qtp_compare()` scores a predecessor and a revised commitment on the same observations, which should be collected after both were fixed. `summary()` averages the gains with clustered standard errors:

```r
rev <- qtp_compare(estimate = c(.32, .20), se = c(.06, .07),
                   predecessor = .20, revised = .30, tau = .05)
summary(rev)
```

**Repeated samples.** Successive meta-analyses reuse samples. `qtp_checkpoint()` lists shared, added and first-seen samples, the sampling covariance between two pooled estimates, and the estimate from samples never seen before:

```r
earlier <- paste0("s", 1:6)
later <- paste0("s", c(1, 3, 4, 5, 7:10))
qtp_checkpoint(earlier, later)$first_seen   # s7, s8, s9, s10
```

The vignette (`vignette("getting-started", package = "qtpR")`) walks through these steps.

## Status and validation

- **Validated arithmetic.** The HQ, signed HQ and Bayes scores reproduce the original analysis scripts to 1e-10 on the archived TPB table (`studies/sim1-trajectory-labels/audit.R`, `tools/reproduce.R`). The accuracy scores are standard proper scoring rules and are tested against closed forms and numerical integration.
- **Trajectory labels are not validated.** In the 256-condition simulation in [`studies/sim1-trajectory-labels`](studies/sim1-trajectory-labels/PROTOCOL.md), a rule labelling programs "consistently progressive" when cumulative TQ never decreases did so for 61.0% of programs whose predictions worsened. qtpR therefore reports scores and diagnostics, not verdicts.
- **Data.** In the [TPB scoring sheet](inst/extdata/tpb.csv), twelve effects converted from Hedges' *g* keep interval widths from the original scale; see the [methods audit](AUDIT.md). The bundled [integrated threat](inst/extdata/itt_meta.csv) and [intergroup contact](inst/extdata/ch_meta.csv) extractions keep their original layouts and are not yet in qtpR's format.
- **Sources.** [Witte (2025)](https://doi.org/10.1027/2151-2604/a000606) · [Witte & Zenker (2017)](https://doi.org/10.3389/fpsyg.2017.01847) · [Gneiting & Raftery (2007) on proper scoring rules](https://doi.org/10.1198/016214506000001437) · [Project materials on OSF](https://osf.io/ks8wp/)
