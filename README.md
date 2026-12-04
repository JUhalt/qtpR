# qtpR

Estimate how much more closely an observed effect agrees with a specified quantitative commitment than with zero. Inspect the prediction errors and the contribution of each period to the research-program total.

Development prototype for Joshua Uhalt's *Quantifying Theoretical Progress*. The empirical benchmark uses the TRA/TPB/RAA analysis. The scoring functions also work with commitments supplied prospectively by a researcher.

```r
library(qtpR)
scores <- qtp_score(estimate = c(.30, .00, .15), se = .05,
                    delta = .30, delta_se = .04)
scores[c("hq_signed", "log_bf", "absolute_error")]
qtp_periods(c(2020, 2021, 2021), scores$signed_scaled)
```

The three signed HQ scores are 18, -18 and 0. In the third case the observation lies halfway between the point predictions and fits both equally well. A zero thresholded score can also arise when one prediction fits better but the evidence falls inside the decision bounds.

Install a source archive with `install.packages("qtpR_0.0.1.9000.tar.gz", repos = NULL, type = "source")`. From a source checkout use `R CMD INSTALL .`.

## Empirical benchmark

Of 519 primary-tier rows from 60 meta-analyses, 478 supplied usable scores. The normalized signed and Bayesian sums across those rows were 32.06845 and 35.89686. Exact regression checks compare the original and signed HQ, the log Bayes factor, and the three scaled scores with the archived row-level columns. Run `Rscript tools/reproduce.R path/to/Data` from the source root using the accompanying manuscript data.

Keep effect estimates, intervals, anchor predictions, and standard errors on a common scale. Choose an independent anchor for a predictive test. The caller supplies the anchor explicitly. A large score can coincide with poor absolute calibration; comparing scores with prediction errors makes that visible.

[Methods audit and release milestones](AUDIT.md) � [Original framework](https://doi.org/10.1027/2151-2604/a000606) � [Author's research materials](https://osf.io/ks8wp/)
