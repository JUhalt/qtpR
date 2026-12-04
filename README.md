# qtpR · Quantifying Theoretical Progress in R

How well does a theory’s numerical prediction hold up in the next study? **qtpR** scores a predicted effect against a null effect of zero, measures how far the observation falls from the prediction, and tracks both quantities across a research program.

The worked example follows the Theory of Reasoned Action, Theory of Planned Behavior, and Reasoned Action Approach (TRA/TPB/RAA). Each relation has its own historical benchmark. You can also supply a value derived from a theory or fixed before a new study.

[Quick start](#quick-start) · [Scoring formulas](#scoring-formulas) · [Use your own data](#use-your-own-data) · [Repeated samples and theory revisions](#repeated-samples-and-theory-revisions) · [Data and validation](#data-and-validation)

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

Let $y$ be an observed effect, $s>0$ its sampling standard error, and $\delta$ the predicted effect, all on the same scale. The following scores use natural logarithms.

### Original and signed hypothesis quality (HQ)

Under a normal sampling model, the log likelihood ratio for the prediction $\delta$ against zero is

$$
L = \frac{y^2-(y-\delta)^2}{2s^2}.
$$

The upper and lower decision bounds are $U=\log((1-\beta)/\alpha)$ and $D=\log(\beta/(1-\alpha))$. At the defaults $\alpha=\beta=.05$, the bounds are approximately $+2.944$ and $-2.944$.

| Function | Returned score |
|---|---|
| `hq_original()` | Keep $L$ when $L \ge U$. Return zero otherwise. |
| `hq_signed()` | Keep $L$ when $L \ge U$ or $L \le D$. Return zero between the bounds. |

A negative signed HQ favors zero over the prediction. A zero signed HQ means the observation crossed neither bound. A missing score means required input was unavailable.

### Informed Bayesian HQ

Give the predicted effect a normal prior with mean $\delta$ and standard deviation $u$ (the `delta_se` column). The predictive variance under that model is $s^2+u^2$. `hq_bayes()` returns the **log Bayes factor** against the point null:

$$
\log BF_{10} = \frac12 \left[\log\left(\frac{s^2}{s^2+u^2}\right)
+ \frac{y^2}{s^2} - \frac{(y-\delta)^2}{s^2+u^2}\right].
$$

This score is continuous. Set $u=0$ for a point prediction, in which case the log Bayes factor equals $L$. Leave $u$ missing when the prior width is unknown.

### Scaling, accumulation, and prediction error

For a row with score $H_i$, the variance-scaled contribution is $s_i^2 H_i$. A period’s TQ sums those contributions over its scorable rows. Read the total alongside its row count and mean contribution, since the total also reflects publication volume. Bayesian TQ sums **scaled** log Bayes factors and has no direct interpretation as a joint Bayes factor.

Consider a theory that predicts a correlation of .30. What happens if a study observes twice that value?

```r
example_scores <- qtp_score(estimate = c(.30, .60), se = .05, delta = .30)
example_scores[c("signed_scaled", "absolute_error")]
```

| Observed correlation | Scaled signed HQ | Absolute prediction error |
|---:|---:|---:|
| .30 | .045 | .00 |
| .60 | .135 | .30 |

The second observation favors .30 over zero more strongly, even though the theory missed it by .30. This is why qtpR reports prediction error alongside HQ. Signed error is $y-\delta$ and absolute error is $|y-\delta|$.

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
