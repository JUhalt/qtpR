# sim12: do the tests of `qtp_progress()` hold their level when few samples inform tau?

Written on 2026-12-23, before `run.R` ran. The rules below are fixed.

## Question

The stable-effect test and the change test of `qtp_progress()` need the between-sample SD, tau. Up to version 0.3.0 they took the estimated tau as known (row PRO-010 of `tools/decision-register.csv`, which proposed this test). With few samples that estimate is poor. The repair proposed for version 1.0.0: each null draw has its own tau, from the confidence distribution that the generalized Q statistic of the samples gives (Q-profile), and the change test averages its p-value over the same distribution. This study asks three things: how large was the error, does the repair remove it, and what does it cost?

## What is known without a simulation

Let the SEs be negligible against tau, let one relation have n samples in the data, and let the reviews' members be other samples. The change then has an SE proportional to tau, and the estimated tau² is independent of it, with n - 1 degrees of freedom.

- With tau taken as known, a test at .05 rejects with probability P(|t| > 1.96), t on n - 1 df: .189 with 3 samples, .122 with 5, .091 with 8, .082 with 10, .070 with 15, .065 with 20, .060 with 30.
- The repaired test is then the t test, so its rate is .05.
- When all members are in the data, the change is a contrast of the samples that estimate tau. Its square, divided by the estimated variance, is n - 1 times a Beta(1/2, (n - 2)/2) variable. With tau taken as known the test then rejects in 0 with 3 samples, .003 with 5, .041 with 10 and .047 with 20, so it errs in the safe direction.

The simulation covers what this leaves open: tau near the SEs or 0, unequal SEs, the tests of the forecasts, members partly in the data, papers with several samples, and power.

## Part A: few samples

One relation, reviews in 2000, 2008 and 2016. Each review is a random-effects pool that states its own DerSimonian-Laird tau. The package's defaults apply (tau from the relation, cumulative reference, `paper_cor` estimated), with 400 null draws.

- Members: `none`, the reviews pooled 10, 20 and 30 samples that are not in the data, drawn anew for each review, and all n samples of the data are later. `all`, about a third of the n samples (at least 2) are later, and the reviews pooled the first third, two thirds and all of the earlier ones. `half`, as `all`, but each review also pooled as many samples that are not in the data.
- n = 3 (`none` only), 5, 10, 20, 40 samples; tau = 0, .05, .15; SEs `equal` (.05) or `unequal` (uniform from .02 to .15). The true mean is .30.
- `papers`: three samples per paper with a correlation of .5 between their true effects; n = 9, 18, 36; tau = .05, .15; members `none` and `all`.
- `change`: as `size`, but the samples of the first review have a mean of .10; n = 10, 20, 40; tau = .05, .15. This arm measures power.

Each program is tested twice, with the same draws: with tau taken as known at its estimate (`known`) and with the repaired tests (`estimated`). A p-value of .05 or less is a rejection. The rate of a pair-level or review-level test is the mean over the program's pairs or reviews, and programs are the unit of the Monte Carlo SE.

Seven tests: the pooled stable-effect test of the relation, the stable-effect test of a pair and the test of a review against the reference, each for the CRPS and the log score, and the change test.

1,200 programs per cell. A cell of the `size` and `papers` arms with 5 or more samples in which a repaired test is not clearly below .075 (rate plus two Monte Carlo SEs) gets 4,800 more, and all 6,000 count.

## Part B: reviews that share unseen members

The null model takes members that are not in the data as independent across reviews. When reviews share them, the help page says that all tests are conservative. A calculation on 2026-12-23 suggested that this is wrong for the pooled test of a relation. Part B measures it with a known tau (.10, SEs .10), 24 later samples and no members in the data.

- 3, 5 or 8 reviews; sizes `growing` (10 to 30), `equal` (20) or `first large` (50, then 15 to 25).
- Shares: `nested`, each review contains the members of the smaller ones; `later only`, the same, except that the first review shares none.
- `pairs` = successive, first and all. 1,200 programs per cell.

## Rules

1. The error was real if a test with tau taken as known exceeds .075 (rate minus two Monte Carlo SEs) in any cell with 10 or more samples. The exact result above already settles this for the change test.
2. The repair is adopted if no repaired test exceeds .075 (rate minus two Monte Carlo SEs) in any cell of the `size` and `papers` arms with 5 or more samples. If it fails only with fewer than 10 samples, it is adopted and the help page states the smallest number of samples. If it fails with 10 or more, it is not adopted as it stands.
3. The cost is acceptable if no test loses more than .05 of power (difference plus two Monte Carlo SEs below -.05) with 20 or more samples. Otherwise the loss is stated and the maintainer decides.
4. Part B has no decision rule about the package. The help page will state the largest rates by number of reviews and value of `pairs`.

Cells with 3 samples are reported only.

## Gates

1. No program stops with an error.
2. With SEs of .0001 and tau = .15 the change test meets the exact rates above within three Monte Carlo SEs, for n = 5, 10 and 20 (4,800 programs each).
3. In three programs of every cell of Part A, a supplied tau equal to the estimate gives the p-values of the version `known`.
