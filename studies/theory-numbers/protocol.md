# Two theories that state a number: the plan

Fixed by a commit on 2027-01-01, before any estimate in the two data files was read. Section 6 says what was known.

## 1. Question

The bundled data of this package show how well *first estimates* forecast later reviews. The theory behind them states no numbers. Here two theories do:

- **Inequality aversion** (Fehr & Schmidt, 1999). People dislike having more than others. The parameter *beta* says how much. The table of 1999 implies an average beta of **.315**. A simpler version, used by the authors from 2004 on, implies **.24**.
- **Loss aversion** (Tversky & Kahneman, 1992). Losses weigh more than gains, by the factor **2.25**.

Do later studies average these numbers? Do the numbers forecast later studies better than the running average of earlier ones? And did the change from .315 to .24 make the forecasts better?

## 2. What kind of numbers these are

None of them was deduced from the theory.

- .315 is *our* calculation from four types of persons in Table III of 1999 (shares .3, .3, .3, .1; beta 0, .25, .6, .6). The authors chose the types to agree with earlier experiments, mostly the ultimatum game. Those experiments allow other averages as well, from about .27 to .62.
- .24 is the average of 40% fair persons with beta .6 and 60% selfish ones with 0. The authors made this change to simplify the analysis and not because of new evidence.
- 2.25 is the median of 25 persons in one study. Later work uses it as the standard value of the theory. This is why it is tested here as a claim about the average study. As an estimate it never made this claim.

So a result says how well *the number* forecasts. It does not say whether the theory is right.

## 3. Data

| | Inequality aversion | Loss aversion |
|---|---|---|
| Source | Nunnari and Pozzi, *Meta-analysis of distributional preferences* | Brown, Imai, Vieider and Camerer, *Meta-analysis of empirical estimates of loss aversion* |
| File | `data/raw_dataset.csv` in `3-replication-package.zip`, https://doi.org/10.5281/zenodo.20206066 (md5 of the archive 2a5b3f740ac8d5e56f910569312b69c6) | `Data loss aversion.csv`, https://osf.io/9un34 (md5 087426e85f2e3d803763e2aeab037cf2) |
| License | CC BY 4.0 | None shown. So the file is not copied here; only our results are |
| Rows | 153 from 41 articles | 607 from 150 articles |

**The main rows:**

- *Loss aversion:* studies with people after 1992; the median over persons, as in 1992; the definition of 1992 (`la_def` is `Tversky-Kahneman`); an SE that the source calls reported, which includes SEs it calculated. Scale: the logarithm, with SE = se / estimate.
- *Inequality aversion:* articles after 1999 for .315 and after 2004 for .24; every kind of average (mean of persons, mean of a mixture of types, one value for all persons) and no medians; an SE that the source calls reported, calculated ones included. Games in which others react (`strategic_beta` 1) and individual decisions (0) are separate relations, because both the source and the critics of the theory say that games measure more than beta.
- **One row per article and relation:** the mean of its estimates, with the mean of their SEs. This is the largest SE that the mean can have.
- An article is one title. Its year is the earliest year in the file.
- **No row is removed because of its value.** The source of the inequality data left two studies out of some averages. We keep them.

**Counts, seen before this plan was fixed** (articles): loss aversion 32; .315 in games 13 and in individual decisions 17; .24 in games 10 and in individual decisions 17. For .24 in games a right number gets "holds" in about a third of cases, and one that is off by a whole spread gets "off" in about two thirds (help of `qtp_test()`). So that test is weak.

## 4. Analysis

1. **Is the number right?** `qtp_test()` with its defaults, for the five numbers together (Holm's correction for five). The stated SD is 0, because none was stated. The result is the column `reading`, with the mean and its 95% interval.
2. **Does it forecast better than the running average?** `qtp(commitment = "provided")` with its defaults. The result is the mean CRPS skill with its SE, and the log skill beside it. The running average begins with the first later article. It never contains the study that gave the number. This is a disadvantage for the average.
3. **Did the revision forecast better?** `qtp_compare()` of .24 with .315 on the articles after 2004, with the CRPS, in games and in individual decisions (Holm's correction for two). Only p < .05 counts as an answer.
4. **Against the simplest rival:** 2.25 against 1 (no loss aversion), and .315 against 0 (pure self-interest). This is described only.
5. **Witte's index** (signed HQ and TQ) is described only. It asks whether the number beats zero and not whether it is right.

**What will be written for each reading:** *off*: "the later studies do not average this number", with the distance. *Holds*: "the later studies support a value close to this number". *Mixed* and *not decided*: "the later studies leave the question open". Nothing will be called a confirmation or a refutation of a theory.

## 5. Checks

Each repeats the main analysis with one change. The report names every check that changes a reading.

- **A.** Loss aversion with any definition; inequality without the values for all persons together.
- **B.** Every kind of estimate, medians and means alike.
- **C.** Also rows whose SE the source imputed.
- **D.** Smaller SEs for the loss aversion medians whose SE comes from an interquartile range. The source prints the formula SE = 1.35 × IQR / √n. For normal data it would be IQR / (1.35 √n). This changes only the scores.
- **E.** Leave out one article at a time, and count how often the reading changes.

## 6. What was known before

This is an illustration and not a blind test. Published averages were known:

- Loss aversion: 1.96 over all estimates, and 1.71 to 1.73 for medians over persons. The authors already say that 2.25 seems a bit too high.
- beta: about .22 to .26 in games and .39 in individual decisions.

So we expect "off" for 2.25. For beta we expect .24 to do better in games and .315 in individual decisions.

Not known: the order in time, the averages with one row per article, and all scores. The script was tested with random numbers in place of every estimate and SE (`run.R ... random`). Before that, only design columns were read, and for the estimates only whether a cell is filled and how the number is written.

## Amendments after the first run

The first run (script of commit 7d469fb) gave an average beta of 769. The reason: two articles estimated only the other parameter of the theory, and the file marks the missing beta with the number 9999. The run does not count for beta. Two corrections were fixed by a commit before the second run:

1. **Rows with 9999 are left out.** The code of the source does the same in every analysis, and its count of 148 estimates of beta is the 153 rows without these 5. The counts change to 12 articles for .315 in games, 9 for .24 in games, and 16 for both numbers in individual decisions.
2. **Check C takes the imputed SEs from `data/dataset.xlsx`** of the same archive. The raw file still holds the values that the source replaced. This changes only the scores of check C.

No other rule changed. What the first run had already shown: all results for loss aversion, which the corrections do not touch, and check A for individual decisions, which has no row with 9999. There .24 got "holds" and .315 "not decided", with a mean of .23 from 12 articles.

**Added after the record:** this list was not complete. Check E of the first run leaves out one article at a time. Without the article with the code 9999 it gave the corrected result. So its table already showed the final p values, Bayes factors and readings of all four tests of beta. The corrections do not depend on them: 9999 is a code for a missing value, and the source leaves these rows out, too.

## References

Brown, A. L., Imai, T., Vieider, F. M., & Camerer, C. F. (2024). Meta-analysis of empirical estimates of loss aversion. *Journal of Economic Literature, 62*(2), 485–516. https://doi.org/10.1257/jel.20221698

Fehr, E., & Schmidt, K. M. (1999). A theory of fairness, competition, and cooperation. *Quarterly Journal of Economics, 114*(3), 817–868. https://doi.org/10.1162/003355399556151

Fehr, E., & Schmidt, K. M. (2004). Fairness and incentives in a multi-task principal–agent model. *Scandinavian Journal of Economics, 106*(3), 453–474. https://doi.org/10.1111/j.0347-0520.2004.00372.x (added after the record)

Fehr, E., & Schmidt, K. M. (2010). On inequity aversion: A reply to Binmore and Shaked. *Journal of Economic Behavior & Organization, 73*(1), 101–108. https://doi.org/10.1016/j.jebo.2009.12.001 (added after the record; the version of 2009, https://epub.ub.uni-muenchen.de/13296/, has the two distributions and the reason for the change on p. 9)

Nunnari, S., & Pozzi, M. (2026). *Replication package for "Meta-analysis of distributional preferences"* [Data set]. Zenodo. https://doi.org/10.5281/zenodo.20206066

Tversky, A., & Kahneman, D. (1992). Advances in prospect theory: Cumulative representation of uncertainty. *Journal of Risk and Uncertainty, 5*(4), 297–323. https://doi.org/10.1007/BF00122574
