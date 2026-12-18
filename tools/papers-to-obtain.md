# Papers to obtain (paywalled; listed 2026-12-06)

These papers have no verified free copy. Every DOI was checked through Crossref, and access status comes from OpenAlex. The reasons each one matters are in `literature-2026-12-06.md`.

## Status (2026-12-10)

**Update, later on 2026-12-10: all 19 articles are now in hand.** Uanhoro (2023) is the accepted manuscript, 31 pages, complete. For Borenstein et al. (2009), what came instead is Borenstein's chapter "Effect-size estimation" (ch. 6, pp. 129–146) in the *APA Handbook of Research Methods in Psychology* (2nd ed., Vol. 3, 2023). That chapter gives the Fisher z conversion and its variance. It does not give the composite-effect variance that `samples.R` cites from the book's chapter 24. That formula is the variance of a mean of correlated estimates. The code (`R/samples.R:182-192`) matches it exactly, so the book is not needed.

The earlier status follows. The maintainer had a local copy of 18 of the 19 articles. Every copy was checked against the citation: authors, title, journal, volume(issue), pages, and whether the text is complete. The PDFs stay outside the repository.

- **Version of record (13):** Aloe & Becker; Cheung & Chan; Coburn & Vevea; Dawid (1984); Dawid & Sebastiani; DerSimonian & Laird; Gneiting, Balabdaoui & Raftery; Gneiting & Raftery; Olkin & Finn; Rücker et al.; Vevea & Hedges; West; Witte (2025).
- **Earlier version of the same paper (5).** These are fine for the content. Take page numbers and quotations from the published version.
  - Ferro: accepted manuscript ("R1", June 2017).
  - Gneiting et al. (2008): University of Washington Statistics Technical Report 537 (June 2008).
  - Roth et al.: in-press accepted manuscript, from SSRN (abstract 3075432).
  - Konstantopoulos: IZA Discussion Paper 5678 (April 2011).
  - Stanley & Doucouliagos: a 2011 working paper, the earliest of the five versions. Get the 2014 version of record if its equations are used.
- **Still needed (1), now obtained: Uanhoro (2023).** The copy obtained is a different paper by the same author: Uanhoro, J. O. (2024). Modeling misspecification as a parameter in Bayesian structural equation models. *Educational and Psychological Measurement, 84*(2), 245–270. https://doi.org/10.1177/00131644231165306. This is low priority. The author's code (bayesianmasem) is free.
- **Borenstein et al. (2009):** optional; not obtained.

## For issue #10 (partial-effect and multivariate commitments)

Aloe, A. M., & Becker, B. J. (2012). An effect size for regression predictors in meta-analysis. *Journal of Educational and Behavioral Statistics, 37*(2), 278–297. https://doi.org/10.3102/1076998610396901

Cheung, M. W.-L., & Chan, W. (2005). Meta-analytic structural equation modeling: A two-stage approach. *Psychological Methods, 10*(1), 40–64. https://doi.org/10.1037/1082-989X.10.1.40

Dawid, A. P., & Sebastiani, P. (1999). Coherent dispersion criteria for optimal experimental design. *The Annals of Statistics, 27*(1), 65–81. https://doi.org/10.1214/aos/1018031101

Ferro, C. A. T. (2017). Measuring forecast performance in the presence of observation error. *Quarterly Journal of the Royal Meteorological Society, 143*(708), 2665–2676. https://doi.org/10.1002/qj.3115

Gneiting, T., Stanberry, L. I., Grimit, E. P., Held, L., & Johnson, N. A. (2008). Assessing probabilistic forecasts of multivariate quantities, with an application to ensemble predictions of surface winds. *TEST, 17*(2), 211–235. https://doi.org/10.1007/s11749-008-0114-x

Olkin, I., & Finn, J. D. (1995). Correlations redux. *Psychological Bulletin, 118*(1), 155–164. https://doi.org/10.1037/0033-2909.118.1.155

Roth, P. L., Le, H., Oh, I.-S., Van Iddekinge, C. H., & Bobko, P. (2018). Using beta coefficients to impute missing correlations in meta-analysis research: Reasons for caution. *Journal of Applied Psychology, 103*(6), 644–658. https://doi.org/10.1037/apl0000293

Uanhoro, J. O. (2023). Hierarchical covariance estimation approach to meta-analytic structural equation modeling. *Structural Equation Modeling: A Multidisciplinary Journal, 30*(4), 532–546. https://doi.org/10.1080/10705511.2022.2142128

## For issue #12 (moderated and small-study-adjusted references)

Coburn, K. M., & Vevea, J. L. (2015). Publication bias as a function of study characteristics. *Psychological Methods, 20*(3), 310–330. https://doi.org/10.1037/met0000046

Rücker, G., Schwarzer, G., Carpenter, J. R., Binder, H., & Schumacher, M. (2011). Treatment-effect estimates adjusted for small-study effects via a limit meta-analysis. *Biostatistics, 12*(1), 122–142. https://doi.org/10.1093/biostatistics/kxq046

Stanley, T. D., & Doucouliagos, H. (2014). Meta-regression approximations to reduce publication selection bias. *Research Synthesis Methods, 5*(1), 60–78. https://doi.org/10.1002/jrsm.1095

Vevea, J. L., & Hedges, L. V. (1995). A general linear model for estimating effect size in the presence of publication bias. *Psychometrika, 60*(3), 419–435. https://doi.org/10.1007/BF02294384

## Core methods, including sources qtpR already cites

Dawid, A. P. (1984). Present position and potential developments: Some personal views: Statistical theory: The prequential approach. *Journal of the Royal Statistical Society: Series A (General), 147*(2), 278–292. https://doi.org/10.2307/2981683

DerSimonian, R., & Laird, N. (1986). Meta-analysis in clinical trials. *Controlled Clinical Trials, 7*(3), 177–188. https://doi.org/10.1016/0197-2456(86)90046-2

Gneiting, T., Balabdaoui, F., & Raftery, A. E. (2007). Probabilistic forecasts, calibration and sharpness. *Journal of the Royal Statistical Society: Series B (Statistical Methodology), 69*(2), 243–268. https://doi.org/10.1111/j.1467-9868.2007.00587.x

Gneiting, T., & Raftery, A. E. (2007). Strictly proper scoring rules, prediction, and estimation. *Journal of the American Statistical Association, 102*(477), 359–378. https://doi.org/10.1198/016214506000001437

Konstantopoulos, S. (2011). Fixed effects and variance components estimation in three-level meta-analysis. *Research Synthesis Methods, 2*(1), 61–76. https://doi.org/10.1002/jrsm.35

West, K. D. (1996). Asymptotic inference about predictive ability. *Econometrica, 64*(5), 1067–1084. https://doi.org/10.2307/2171956

Witte, E. H. (2025). What is a well-developed empirical research program in psychology and how to measure it. *Zeitschrift für Psychologie, 233*(4), 284–285. https://doi.org/10.1027/2151-2604/a000606

Optional (a book, likely held by the library):

Borenstein, M., Hedges, L. V., Higgins, J. P. T., & Rothstein, H. R. (2009). *Introduction to meta-analysis*. Wiley. https://doi.org/10.1002/9780470743386

## Not needed: free copies exist

- Kvarven et al. (2020): OSF preprint, https://osf.io/brzwt
- Meehl (1990): free copy from the author's estate (link in `literature-2026-12-06.md`)
- Diebold & Mariano (1995): SMU repository
- Clark & McCracken (2001): SSRN
- Cowling et al. (2019): OSF preprint
- Riek et al. (2006): already in the project's source PDFs
