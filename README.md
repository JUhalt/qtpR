# qtpR · Evaluating the quantitative commitments of research programs

A research program commits to numbers: attitudes should correlate about .45 with intentions, an intervention should move behaviour by about a fifth of a standard deviation. **qtpR** asks how well those commitments anticipate the evidence that follows, and whether revisions improve them.

It reports two families of scores that answer different questions:

| Question | Scores | Use for |
|---|---|---|
| How accurate was the commitment, and did it beat simply pooling the evidence available at the time? | Proper scoring rules (CRPS, log score), calibration (standardized error, interval coverage), skill against a running meta-analysis, paired comparisons of revisions | Appraising predictions and theory revisions |
| Does the evidence favour the commitment over an effect of zero? | Witte's hypothesis quality (HQ) and theory quality (TQ), a signed variant, an informed Bayes factor | Reproducing earlier HQ/TQ analyses |

The second family is **not** a measure of accuracy or progress (see [why](#why-evidence-against-zero-is-not-accuracy)).

[Install](#install) · [Quick start](#quick-start) · [Why evidence against zero is not accuracy](#why-evidence-against-zero-is-not-accuracy) · [Scoring formulas](#scoring-formulas) · [Commitments and holdout](#commitments-and-holdout) · [Your own data](#use-your-own-data) · [Revisions and repeated samples](#theory-revisions-and-repeated-samples) · [Status](#status-and-validation)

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
Program summary (founder = 'provided', holdout = 'source')
369 scored rows from 56 sources; commitments: historical

Prediction accuracy (341 rows)
  mean absolute error 0.184   mean CRPS 0.145   95% coverage 0.730
  mean z -0.710 (bias)   mean z^2 3.353 (about 1 if calibrated)
  skill vs cumulative meta-analysis of earlier years (339 rows; positive favours the commitments):
    log score -1.118 (SE 0.103)   CRPS -0.061 (SE 0.004)

Evidence against zero (Witte HQ/TQ; not a measure of accuracy)
  signed TQ 20.113 over 341 rows
  Bayesian TQ 23.828 over 341 rows
```

By default, rows from a commitment's own source, rows whose source cannot be determined, and rows published before the commitment are held out (150 of 519 here). The founding benchmarks overpredict later effects (mean z = −0.71). Only 73% of later effects fall inside their 95% predictive intervals, even after allowing for between-study heterogeneity. They also predict later evidence worse than a meta-analysis of the studies published before each observation. Meanwhile their evidence-against-zero TQ keeps rising:

```r
plot(fit, type = "accuracy")   # cumulative skill against the running meta-analysis
plot(fit, type = "evidence")   # Witte's cumulative TQ
```

![Cumulative log-score skill of the TPB benchmarks against a running meta-analysis, falling over time](figures/tpb-accuracy.png)

![Cumulative evidence-against-zero TQ for the same rows, rising over time](figures/tpb-evidence.png)

`qtp_diagnostics(fit)` lists, per relation, how its commitment was resolved, how many independent later sources it has, its heterogeneity, converted effect sizes and shared sources. `qtp_trajectory(fit, score)` gives any score by year. `qtp_sensitivity(fit)` repeats the summary under each holdout policy and Wald threshold:

| Holdout policy | Scored rows | Signed TQ | Bayesian TQ | Mean CRPS | 95% coverage |
|---|---:|---:|---:|---:|---:|
| `"none"` (founders scored against themselves) | 478 | 32.068 | 35.897 | .112 | .81 |
| `"source"` (default) | 341 | 20.113 | 23.828 | .145 | .73 |
| `"later"` (published after the commitment's year) | 339 | 19.913 | 23.596 | .145 | .73 |

The first row reproduces the TQ of the original manuscript analysis. More than a third of that TQ (11.96 of 32.07) comes from founding estimates scored against themselves.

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

Summed over a literature, TQ also grows with publication volume, and it cannot tell a program whose predictions improve from one whose predictions deteriorate. On the TPB rows above, a "know-nothing" commitment of .25 for every relation earns a higher signed TQ (22.75) than the real benchmarks (20.11). The accuracy scores do not have these problems.

## Scoring formulas

All scores use the observation `y`, its sampling standard error `s`, the commitment `δ` (`delta`) and its uncertainty `u` (`delta_se`), on one effect scale. Logs are natural.

**Prediction accuracy** (`qtp_accuracy()`). A commitment is a forecast of the next observed effect. Its predictive distribution is `N(δ, σ²)` with `σ² = s² + u² + τ²`, where `τ` is the between-study SD of true effects (`qtp_tau()`; by default estimated per relation). Scores:

- **CRPS:** in effect-size units, lower is better; it equals the absolute error when `σ` is zero.
- **Log score:** `log φ(y; δ, σ)`, higher is better.
- **Standardized error:** `z = (y − δ)/σ`, with mean near 0 and mean square near 1 when calibrated.
- **Coverage:** of the 50/80/95% predictive intervals.

With `reference = "cumulative"` each observation is also forecast by a random-effects meta-analysis of all rows of its relation from earlier years. **Skill** is the difference in log score or CRPS, positive when the commitment wins. Its mean has a standard error clustered by source, and its cumulative sum over years (`plot(fit)`) is a prequential log Bayes factor of the commitments against the reference.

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
  - **`anchor_id`:** the source it came from. Use the row's own `source_id` when that source is in the data, or a distinct ID such as `external` otherwise. Theory-derived commitments without an `anchor_id` are treated as external, and unmatched IDs trigger a spelling check.
  - **`anchor_year`:** the year the commitment was fixed.
- **`founder = "earliest"`** uses the first estimate of each relation in the data. Tied earliest estimates from different sources are pooled (`ties = "pool"`) or dropped (`ties = "drop"`). The earliest estimate in a spreadsheet is an empirical benchmark, not a theoretical prediction, and not necessarily the earliest in the literature.

`holdout = "source"` (default) scores only rows from other sources that do not predate the commitment. `"later"` also drops rows from the commitment's own year. `"none"` scores everything, including founders against themselves.

To compare starting points fairly, fix each commitment, then score them on the same observations collected after both were set. Exclude samples used to form either estimate.

## Use your own data

```r
qtp_template("my-effects.csv")          # write the blank template, fill it in, save as CSV
my_effects <- qtp_read("my-effects.csv")
my_fit <- qtp(my_effects, founder = "provided")
summary(my_fit)
qtp_diagnostics(my_fit)
```

`qtp_read()` accepts Excel's default Windows encoding, semicolon-separated files with decimal commas, and blank cells. It needs one row per effect estimate:

| Columns | What to record |
|---|---|
| `source_id`, `relation`, `year` | Stable study or meta-analysis ID, relationship tested, publication year (required) |
| `estimate`, `se` | Effect and positive sampling standard error on one scale (required) |
| `delta`, `delta_se` | Commitment and its uncertainty (for `founder = "provided"`) |
| `anchor_type`, `anchor_id`, `anchor_year` | Origin, source and year of the commitment |
| `theory_version`, `anchor_rationale` | Version of the theory and how the value was chosen. `qtp_aggregate(fit, by = "theory_version")` summarizes by version |
| `primary_studies`, `metric` | Semicolon-separated primary-study IDs (for overlap checks) and effect metric |

Column names can be mapped: `qtp(d, founder = "provided", effect = "r", se = "r_se", source = "study")`.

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
