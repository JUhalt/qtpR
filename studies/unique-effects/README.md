# Can a unique (partial) effect be scored with the functions that exist?

Some theories say what one variable adds beyond another, for example that workload tells nothing more about turnover intention among people who are equally exhausted. The guide on [unique effects](../../vignettes/unique-effects.Rmd) scores such a claim as a partial correlation. This folder holds the proofs and the calculations behind it.

Some results here are proved, most are calculated and a few are simulated. Each part says which. No rules were fixed beforehand. An independent check redid the work with its own code and corrected parts of it (part 8).

**Answer: yes, without new code.** Four things matter.

1. **The sample size is `n - q`.** A partial correlation from n people with q covariates varies like a plain correlation from n - q people (part 1).
2. **A unique effect of 0 should not be entered as 0 if the covariate is measured with error.** A part of its effect is left over, and more studies do not remove it (part 2).
3. **The studies must control for the same variables, and the partial correlation must come from one sample.** Betas, pooled correlations and corrected correlations need another SE (parts 3 and 4).
4. **Several relations are scored one by one.** A joint score would often gain little, and it needs values that are hardly ever known (part 6).

| Symbol | Meaning |
|---|---|
| X, Y, M | the predictor, the outcome and the covariate |
| XY, XM, MY | their plain correlations |
| n, q | the number of people in a study, and the number of covariates |
| reliability | the share of the variance of a score that is not error |
| between-study SD | how much the true effects of the studies differ (tau, on the Fisher z scale) |

## 1. The SE of a partial correlation

**Proved.** Take n independent people and q covariates. Suppose that X and Y depend on the covariates along straight lines, and that what remains of them is normal, with the same spread and the same correlation for everybody. Then the partial correlation is distributed exactly like a plain correlation from n - q people.

*Proof.* The partial correlation is the plain correlation between two columns of residuals: what is left of X and of Y after a regression on the covariates.

- The regression uses up q + 1 dimensions of the n: one for the mean and one for each covariate. In the n - q - 1 dimensions that remain, choose axes at right angles. On these axes the residuals of X and Y become n - q - 1 pairs of numbers. Turning normal data to new axes keeps them normal and independent. So these are independent normal pairs with mean 0, all with the same spread and correlation. The partial correlation is the sum of their products, divided by the root of the product of their sums of squares.
- A plain correlation from m people is the same with one dimension used up, for the mean. It is computed in the same way from m - 1 such pairs.
- The two have the same distribution if m - 1 = n - q - 1, so if m = n - q. The values of the covariates play no role, so they can have any distribution. ∎

**From a regression.** The *t* value of the predictor with df = n - q - 2 gives the partial correlation t / √(t² + df), because *t* = r √df / √(1 - r²) holds for the two columns of residuals. So n - q = df + 2.

**How good is the SE 1 / √(n - q - 3)? (calculated, `sampling-exact.csv`)** For n - q from 20 to 200 and true partial correlations from 0 to .50, the real SD of Fisher's z is .996 to 1.000 times this SE. The 95% interval holds the true value in 94.9% to 95.0% of samples. The mean is too high by at most .06 SE.

**With raw data, and if a condition fails (simulated, `sampling-simulated.csv`).** 20,000 samples of 40 people with 3 covariates. The true partial correlation is .30.

| Data | Mean partial correlation | SD / SE | 95% interval holds .30 in |
|---|---|---|---|
| Normal scores | .30 | 1.00 | 94.9% |
| Covariates that are only yes or no | .30 | 1.00 | 95.0% |
| Skewed X and Y | .31 | 1.07 | 93.5% |
| The spread of X and Y grows with a covariate | .31 | 1.42 | 83.7% |
| A covariate acts along a curve, the same for X and Y | .46 | 1.10 | 78.7% |

In the last row the partial correlation itself is off, not only its SE. If a straight line cannot describe what the covariate does, controlling for it leaves a part of it in the partial correlation.

## 2. What is left over if the covariate is measured with error

**Proved.** Let the theory be right for perfect measures: the true unique effect is 0, so XY = XM × MY. Let the errors of the scales be unrelated. Then the partial correlation of the measured scores is 0 only if the covariate is measured without error (or if XM or MY is 0).

*Proof.* Error makes correlations smaller by a known factor. The measured ones are XY × √(rel. X × rel. Y), XM × √(rel. X × rel. M) and MY × √(rel. M × rel. Y). The top of the partial correlation is the first minus the product of the other two. With XY = XM × MY this is

XM × MY × √(rel. X × rel. Y) × (1 - rel. M). ∎

- The number of people and of studies does not appear in it. So more data do not remove what is left over. They only make it easier to see.
- It has the sign of XM × MY.
- Unreliable scales for X and Y alone leave nothing.

**How much is left? (calculated, `leftover.csv`)** Three scales with the same reliability, and XM = MY:

| XM and MY | Reliability .90 | .80 | .70 |
|---|---|---|---|
| .30 | .009 | .015 | .020 |
| .50 | .028 | .048 | .060 |
| .70 | .073 | .114 | .135 |

**How often is a right theory called off? (calculated, `called-off.csv`)** The commitment is 0, and .114 is left (reliabilities .80, correlations .70). Each study has 100 people. The table gives how often a *t* test of the mean at .05 says that the commitment is off.

| Studies | Between-study SD 0 | .05 | .10 | .15 | .20 |
|---|---|---|---|---|---|
| 5 | 48% | 41% | 28% | 20% | 14% |
| 10 | 88% | 81% | 62% | 43% | 30% |
| 15 | 98% | 95% | 82% | 63% | 45% |
| 20 | 100% | 99% | 93% | 77% | 58% |
| 30 | 100% | 100% | 99% | 92% | 77% |
| 50 | 100% | 100% | 100% | 99% | 94% |

**If the scales share errors (calculated, `shared-errors.csv`).** The function of the guide assumes unrelated errors. Scales from one questionnaire often share some, for example through the mood of the day. All true unique effects are 0 and the reliabilities are .80. The errors named in the table correlate .30 (the file also has .10 and .20).

| XM and MY | The guide's function | Right if X and Y share errors | if X and M do | if all three do | X and Y share errors, M is perfect |
|---|---|---|---|---|---|
| .30 | .015 | .079 | .000 | .046 | .065 |
| .50 | .048 | .119 | .020 | .061 | .075 |
| .70 | .114 | .202 | .069 | .110 | .099 |

So the number from the function can be too low or too high, and a perfect covariate no longer leaves 0.

## 3. Another set of covariates is another quantity

**Calculated, `second-covariate.csv`.** XY = .40 and XM = MY = .50, so the partial correlation given M is .20. What does a second covariate C make of it?

| C with X | C with Y | C with M | Given M and C |
|---|---|---|---|
| 0 | 0 | 0 | .20 |
| 0 | .40 | 0 | .23 |
| .30 | .30 | .20 | .15 |
| .40 | .40 | .30 | .12 |
| .50 | .10 | .30 | .25 |
| .50 | -.10 | .20 | .36 |

These are six examples, not limits. A covariate that is unrelated to X changes the value too (second row).

## 4. Where 1 / √(n - q - 3) is the wrong SE

**Standardized betas (calculated, `beta.csv`).** A beta is the partial correlation times √((1 - MY²) / (1 - XM²)). So one partial correlation of .20 goes with different betas:

| XM | MY | Beta | Its SE with 100 people |
|---|---|---|---|
| .10 | .20 | .197 | .095 |
| .40 | .20 | .214 | .103 |
| .70 | .20 | .274 | .132 |
| .10 | .50 | .174 | .084 |
| .40 | .50 | .189 | .091 |
| .70 | .50 | .243 | .117 |

The sample size alone would give .102 in every row.

**Correlations that do not come from one sample (calculated, `se-pooled.csv`).** The right SE, divided by 1 / √(n - q - 3) or, for pooled correlations, by 1 / √(N - q - 3) with the total N. In a pooled matrix each of the three correlations is a mean over 20 studies, and its true value varies between the studies with an SD of .10.

| XY | XM | MY | Three correlations from different people | Pooled, 100 people per study: they vary independently | they vary together (.50) | Pooled, 300 people per study: independently | together (.50) |
|---|---|---|---|---|---|---|---|
| .09 | .30 | .30 | 1.17 | 1.54 | 1.34 | 2.26 | 1.85 |
| .25 | .50 | .50 | 1.44 | 1.75 | 1.43 | 2.68 | 2.05 |
| .40 | .50 | .50 | 1.31 | 1.64 | 1.38 | 2.47 | 1.93 |
| .42 | .60 | .45 | 1.38 | 1.70 | 1.41 | 2.59 | 2.00 |
| .49 | .70 | .70 | 1.79 | 2.05 | 1.61 | 3.25 | 2.41 |
| .60 | .70 | .70 | 1.55 | 1.84 | 1.49 | 2.86 | 2.15 |

The number of studies hardly matters for these ratios. The size of the studies does. If the three correlations come from the same people the ratio is 1.000, as part 1 demands. This also checks the formula.

**Correlations corrected for unreliability (calculated, and checked by simulation, `se-corrected.csv`).** The right SE of the corrected partial correlation, divided by 1 / √(n - q - 3). The true unique effect is 0 and the reliabilities are known exactly.

| XM and MY | Reliability .90 | .80 | .70 |
|---|---|---|---|
| .30 | 1.13 | 1.30 | 1.51 |
| .50 | 1.19 | 1.42 | 1.72 |
| .70 | 1.34 | 1.77 | 2.32 |

20,000 simulated samples of 2,000 people gave the same values to within .02.

## 5. Which relation shows a revision first?

**Calculated, `studies-needed.csv`.** A revision moves XM, and XY and MY stay. So the unique effect goes from .20 to 0. The new version is right, and both versions state the same uncertainty. Each study has 150 people. How many studies until a paired *t* test of the log scores, at .05, shows in 80% of cases that the new version forecasts better?

| MY | Between-study SD | Scoring XM | Scoring the unique effect |
|---|---|---|---|
| .50 | none | 4 | 8 |
| .50 | .10 in each of the two relations | 5 to 7 | 15 |
| .50 | .10 in XY, XM and MY | 5 to 7 | 21 to 30 |
| .80 | none | 8 to 11 | 8 |
| .80 | .10 in each of the two relations | 15 to 24 | 15 |
| .80 | .10 in XY, XM and MY | 15 to 24 | 37 to 41 |

The ranges are over new values of XM of .30, .50 and .70. With MY = .50 the plain correlation needed fewer studies. With MY = .80 it depended on how much the effects vary. So this is no general rule.

If XY, XM and MY each vary with an SD of .10, independently, the unique effect varies more: with an SD of .13 to .17 here, and of .20 to .21 with MY = .80.

## 6. Why there is no joint score for several relations

The errors of the unique effect, XM and MY in one study are related, because they come from the same people. A joint score would forecast the relations together and use this. The package scores them one by one. There are three reasons.

**It needs values that are hardly ever known.** To score three relations together one has to state how much each true effect varies between studies, and how these true effects vary together. That is three SDs and three correlations.

**With the right values no such score does better. With wrong values this is lost (proved).** *Proof.* Take two versions that state the same uncertainty. The log score compares them by a weighted sum of the errors. The weights depend on the stated variances and correlations. For weights w, a distance d between the versions and the true covariance matrix S, the *t* test over k studies has the noncentrality √(kJ) / 2, with J = (w'd)² / (w'Sw). So a larger J means fewer studies. By the Cauchy-Schwarz inequality J is at most d'S⁻¹d, and it reaches this value only for the weights S⁻¹d (or a multiple of them). These are the weights of the joint score with the true S. ∎ Scoring one by one usually has other weights, and so has a joint score with a wrong S.

**The gain is often small (calculated for random revisions, `joint.csv`).** In about 16,000 random revisions one of XY, XM and MY moved by .10 to .35. We kept those that the best joint score can show with 30 studies or fewer. How many *more* studies did the other scores need?

| Relations | Score | Median | 90% need at most | 99% need at most | Most | More than 3 |
|---|---|---|---|---|---|---|
| Unique effect, XM, MY | one by one | 0 | 3 | 9 | 29 | 7% |
| Unique effect, XM, MY | joint, without the spread between studies | 1 | 6 | 21 | 74 | 18% |
| XY, XM, MY | one by one | 1 | 6 | 12 | 24 | 19% |
| XY, XM, MY | joint, without the spread between studies | 1 | 5 | 16 | 48 | 17% |

The second and the fourth row are for effects that vary between studies. A joint score that leaves this out was worse than scoring one by one in 36% and 35% of these revisions.

So scoring one by one usually costs few studies, but not always. A joint score would also be the only way to test a theory that states how true effects vary together. We know of no such theory.

Scores of related relations are not independent confirmations. Compare versions with the SE clustered by source ([`rivals`](../rivals/README.md), part 3).

## 7. The data of the guide

- **The made-up studies (`made-up-studies.csv`).** In this made-up world workload acts on turnover intention only through exhaustion. The true XM and MY of each study are near .70, and every reliability is .80. The guide prints the same numbers.
- **The integrated-threat data (`threats.csv`).** 89 samples, 70 of them with both threats. The data hold two relations, each of one threat with attitudes, so none gives the correlation between the threats. The pooled values of Riek, Mania and Gaertner (2006) are .42 and .45.

## 8. What the independent check changed

| First work | After the check |
|---|---|
| With a perfect covariate nothing is left over, whatever the other scales | Only if the errors are unrelated. The shared errors of part 2 were added |
| Scoring the unique effect, XM and MY one by one is almost the joint score | Often, but not always: see part 6. If XY is large, the errors of XM and MY are related too |
| The correlation that moved shows a small revision with fewer studies if MY is below .71 | Only if the unique effect is near 0. Part 5 gives examples and no rule |
| The SE holds for normal scores | Data with a growing spread and with a curve were added to part 1 |

It confirmed the results of parts 1 and 2 with other formulas, and the other calculations that it repeated.

## Where the numbers of the guide come from

| In the guide | File |
|---|---|
| The table of what is left over, .01 to .14 | `leftover.csv` |
| Called off in four of five cases, and in 19 of 20 | `called-off.csv` |
| Shared errors: .05 where .12 was right | `shared-errors.csv` |
| `n - q`, and the SE 1 / √(n - q - 3) | the proof in part 1, `sampling-exact.csv` |
| 4 to 7 studies against 8 to 30, and 8 to 24 against 8 to 41 | `studies-needed.csv` |
| A second covariate: .12 to .36 | `second-covariate.csv` |
| Betas from .17 to .27 | `beta.csv` |
| Pooled matrix: 1.3 to 2.0. Different people: 1.2 to 1.8 | `se-pooled.csv` |
| Corrected estimates: 1.1 to 2.3 | `se-corrected.csv` |
| The made-up studies | `made-up-studies.csv` |
| 89 samples, 70 with both threats | `threats.csv` |

The guide computes its other numbers itself. The beta of .24 for negative stereotypes is a quote from Riek et al. (2006).

## Limits

- The calculations assume normal scores. Parts 4 to 6 use large-sample formulas.
- X is measured, not set by an experimenter.
- Parts 2, 4, 5 and 6 have one covariate. The proof of part 1 holds for any number.
- Most tables are examples. The ranges hold for the values that were tried.
- In practice reliabilities are estimates. What their own error adds to a corrected correlation was not studied.
- Parts 5 and 6 use the log score, and both versions state the same, right uncertainty. The default score of the package, the CRPS, was not tried here.
- A joint score with an *estimated* covariance matrix was not tried. By the proof it cannot beat the best one.

## Literature

- The result of part 1 is not new. It is credited to Fisher (1924), *The distribution of the partial correlation coefficient*. We did not read the text, so the proof is our own.
- Westfall and Yarkoni (2016, [10.1371/journal.pone.0152719](https://doi.org/10.1371/journal.pone.0152719)) show that unreliable covariates lead to wrong claims that a variable adds something, and more often in larger samples. This fits part 2.
- Becker and Wu (2007, [10.1214/07-STS243](https://doi.org/10.1214/07-STS243)) warn against pooling regression slopes from models with different predictors. This fits part 3.

## Files

Run the script from the top folder of the repository:

```sh
Rscript --vanilla studies/unique-effects/run.R [output folder]
```

It needs base R only and about a minute.

| File | Kind | Part |
|---|---|---|
| `run.R` | the script | |
| `sampling-exact.csv` | calculated | 1 |
| `sampling-simulated.csv` | simulated | 1 |
| `leftover.csv`, `called-off.csv`, `shared-errors.csv` | calculated | 2 |
| `second-covariate.csv` | calculated | 3 |
| `beta.csv`, `se-pooled.csv` | calculated | 4 |
| `se-corrected.csv` | calculated, with a simulated check | 4 |
| `studies-needed.csv` | calculated | 5 |
| `joint.csv` | calculated for random revisions | 6 |
| `made-up-studies.csv` | made up | 7 |
| `threats.csv` | counted in the bundled data | 7 |
