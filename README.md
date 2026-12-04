# qtpR · Quantifying Theoretical Progress in R

How well does a theory’s numerical prediction hold up in the next study? **qtpR** scores a predicted effect against a null effect of zero, measures how far the observation falls from the prediction, and tracks both quantities across a research program.

The worked example follows the Theory of Reasoned Action, Theory of Planned Behavior, and Reasoned Action Approach (TRA/TPB/RAA). Each relation has its own historical benchmark. You can also supply a value derived from a theory or fixed before a new study.

[Quick start](#quick-start) · [Scoring formulas](#scoring-formulas) · [Choosing a starting point](#choosing-a-starting-point) · [Use your own data](#use-your-own-data) · [Repeated samples and theory revisions](#repeated-samples-and-theory-revisions) · [Data and validation](#data-and-validation)

## Quick start

Install the development package from an R session authenticated to this private repository. The installation includes the plotting and table packages and builds the worked vignette.

```r
# Run once if needed: install.packages("remotes")
remotes::install_github("JUhalt/qtpR", dependencies = TRUE, build_vignettes = TRUE)
```

Start with the supplied benchmark. This example holds out every observation from its own founding source.

```r
library(qtpR)

tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
fit <- qtp(tpb, founder = "provided", exclude_founders = TRUE, framework = "both")

summary(fit)                    # Counts, evidence totals, and mean absolute error
head(diagnostics(fit))          # Inspect individual relations
plot(fit, type = "calibration") # Observed effects against their predictions
```

The fit retains **375** eligible rows. **341** have enough information for signed HQ, giving a variance-scaled signed total of **20.113**. Expect diagnostic warnings on these historical data, including relations with few later sources and converted effects that need their standard errors reviewed.

![Observed correlations plotted against the historical prediction for each relation in the archived benchmark. The diagonal marks exact agreement.](figures/tpb-calibration.png)

### How much does the founder policy matter?

```r
subset(sensitivity(fit), alpha == .05 & beta == .05)
```

| Observations included | Eligible | Scored | Signed TQ | Bayesian TQ |
|---|---:|---:|---:|---:|
| All observations, including the founding sources | 519 | 478 | 32.068 | 35.897 |
| Different source from the founder | 375 | 341 | 20.113 | 23.828 |
| Different source, published after the founding year | 367 | 339 | 19.913 | 23.596 |

TQ here is the sum of variance-scaled scores. The first row reproduces the historical manuscript calculation. The third row also drops different sources published in the same year as the founder. Even a later publication can reuse earlier participants.

## Scoring formulas

The scores use three inputs on the same effect scale: the observation `y`, its positive sampling standard error `s`, and the predicted effect `δ` (`delta` in R). All logs are natural logs.

### Original and signed hypothesis quality (HQ)

Compare two normal models for the same observation. One predicts `δ` and the other predicts zero. Their log likelihood ratio is

```text
L = [y² − (y − δ)²] / (2s²)
```

The two decision bounds are `U = log((1 − β) / α)` and `D = log(β / (1 − α))`. With the defaults `α = β = .05`, they are approximately +2.944 and −2.944.

| Function | Returned score |
|---|---|
| `hq_original()` | Keep L when L ≥ U. Return zero otherwise. |
| `hq_signed()` | Keep L when L ≥ U or L ≤ D. Return zero between the bounds. |

A negative signed HQ favors zero over the prediction. A zero signed HQ means the observation crossed neither bound. A missing score means required input was unavailable.

### Informed Bayesian HQ

How much uncertainty surrounds the prediction itself? Supply `u` (`delta_se` in R), the standard deviation of a normal prior centered on `δ`. The predicted observation then has variance `v = s² + u²`. Under the point null, its variance is `s²`. The function `hq_bayes()` compares the predictive densities at the observed value and returns their **log Bayes factor**.

```text
v = s² + u²

log(BF₁₀) = ½ × [log(s² / v) + y² / s² − (y − δ)² / v]
```

A positive value favors the informed prediction over zero. For example, an observed correlation of .30 with SE .10 gives the following result for a prediction of .20 with prior SD .10:

```r
hq_bayes(estimate = .30, se = .10, delta = .20, delta_se = .10)
# 3.903426 on the natural-log scale
```

Set `u = 0` for a point prediction, in which case the log Bayes factor equals L. Leave `u` missing when the prior width is unknown.

### Scaling, accumulation, and prediction error

Multiply each row’s score by its sampling variance, `s²`, to obtain its scaled contribution. A period’s TQ sums those contributions over its scorable rows. Read the total alongside its row count and mean contribution, since the total also reflects publication volume. Bayesian TQ sums **scaled** log Bayes factors and has no direct interpretation as a joint Bayes factor.

Consider a theory that predicts a correlation of .30. What happens if a study observes twice that value?

```r
example_scores <- qtp_score(estimate = c(.30, .60), se = .05, delta = .30)
example_scores[c("signed_scaled", "absolute_error")]
```

| Observed correlation | Scaled signed HQ | Absolute prediction error |
|---:|---:|---:|
| .30 | .045 | .00 |
| .60 | .135 | .30 |

The second observation favors .30 over zero more strongly, even though the theory missed it by .30. This is why qtpR reports prediction error alongside HQ. Signed error is `y − δ` and absolute error is `abs(y − δ)`.

## Choosing a starting point

Suppose a theory says attitudes should predict intentions. The first primary study reports a correlation of .15, and a later meta-analysis reports .30. Those numbers give you two different historical questions. How well did the first study anticipate subsequent observations? How well did the pooled estimate anticipate evidence collected after the review? If the theory specified only a positive association, both numerical values came from data.

| Starting point | What a later comparison can tell you |
|---|---|
| A numerical prediction derived from the theory | How closely later observations match the magnitude the theory specified. Record the derivation and date. |
| An early primary study | How well that study’s estimate generalizes to later samples. Retain its sampling uncertainty. |
| A dated meta-analysis | How well the pooled estimate predicts subsequent evidence for the same relation and population. Record which samples supplied the estimate. |
| A dated theory revision | Whether the revised prediction improves on the predecessor when both are scored on the same eligible outcomes. |

The TPB example starts with meta-analyses because those are the records in its scoring sheet. In `founder = "earliest"`, *earliest* means the first eligible estimate **in the supplied data for that relation**. An earlier primary study may exist outside the sheet. A pooled estimate can be more precise, but that precision alone cannot establish that the theory committed to its value.

To compare starting points fairly, fix each prediction, then score both on the same observations collected after the later benchmark was set. Exclude samples used to form either estimate. In the example above, studies already pooled into the .30 estimate cannot supply an independent test of it. Use `founder = "provided"` for dated commitments and `qtp_compare()` for paired predictions. The founder policies in `sensitivity(fit)` change which observations are scored against the existing commitment. Trying a different founding value requires supplying that value or fitting a new anchor.

## Use your own data

Open the [blank CSV template](inst/extdata/qtp-template.csv) in Excel or LibreOffice Calc. Use one row per effect estimate and save as comma-separated UTF-8. The template can live anywhere on your computer.

| Columns | What to record |
|---|---|
| `source_id`, `relation`, `year` | Stable study or meta-analysis ID, relationship tested, and publication year |
| `estimate`, `se` | Effect and positive sampling standard error on the same scale |
| `delta`, `delta_se` | Supplied numerical prediction and its prior SD. Keep these column headers even when the values are blank. |
| `anchor_type`, `anchor_id`, `anchor_year` | Origin of the commitment, its source ID, and the year it was fixed |
| `theory_version`, `anchor_rationale` | Theory version and how the numerical commitment was chosen |

Choose `founder = "provided"` for a supplied commitment. Record its origin as `theory_derived`, `prospective_empirical`, or `historical`. To exclude a founding source, give it the same ID it has in `source_id`. For a prediction external to the dataset, give it its own distinct ID. Unknown anchor identities are excluded by the source-holdout policy.

Choose `founder = "earliest"` to take the earliest scorable estimate for each relation as its benchmark. This mode fills in the commitment from the data. Tied earliest candidates require an explicit choice. After filling in the sheet, the analysis is:

```r
my_effects <- qtp_read("my-effects.csv")
my_fit <- qtp(my_effects, founder = "earliest")
summary(my_fit)
```

## Repeated samples and theory revisions

Suppose a 2020 review includes six samples. A 2026 review retains four, drops two, and adds four. Use IDs for samples that contributed to the **specific relation** being scored. Multiple articles about the same cohort may need the same sample ID.

```r
earlier <- paste0("s", 1:6)
later <- paste0("s", c(1, 3, 4, 5, 7:10))
checkpoint <- qtp_checkpoint(earlier, later)
checkpoint$first_seen  # s7, s8, s9, s10
```

Half of the later review’s samples were reused. With primary effects, sampling variances, and fixed weights, `qtp_checkpoint()` also computes sampling covariance and a fresh-sample estimate. For a third or later review, pass the union of earlier sample IDs as `history`. To test a revision, use `qtp_compare()` to score the old and revised predictions on the same held-out observations. [Worked checkpoint and revision examples](vignettes/getting-started.Rmd#repeated-samples)

## Data and validation

- **Empirical benchmark.** The [TPB scoring sheet](inst/extdata/tpb.csv) retains the archived SEs. Twelve effects converted from Hedges’ *g* retained interval widths on the original scale. The [methods audit](AUDIT.md) reports what changes when the interval endpoints are transformed. The [integrated threat](inst/extdata/itt_meta.csv) and [intergroup contact](inst/extdata/ch_meta.csv) extractions retain their original schemas and can be opened with `read.csv()`.
- **Annual evidence.** The [annual benchmark figure](figures/tpb-annual.png) distinguishes a year with five unscorable rows (1996) from a year with negative net evidence (2010). The [R Markdown vignette](vignettes/getting-started.Rmd) reproduces the table and plot.
- **Methodological validation.** In the 256-condition simulation, the cumulative nondecrease rule called 61.0% of programs with worsening predictions consistently progressive. qtpR therefore exposes the underlying scores and diagnostics. The trajectory labels remain research hypotheses. [Protocol](studies/sim1-trajectory-labels/PROTOCOL.md) · [R code](studies/sim1-trajectory-labels/run.R) · [Study results](studies/sim1-trajectory-labels/SUMMARY.md) · [Classification figure](studies/sim1-trajectory-labels/outputs/trajectory-recovery.png)
- **Sources.** [Witte’s original HQ framework](https://doi.org/10.1027/2151-2604/a000606) · [Manuscript research materials on OSF](https://osf.io/ks8wp/)
