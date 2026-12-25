# sim15: selective publication in the main scoring procedure

Written on 2026-12-24, before the full run of `run.R`. Revised on the same day after an independent review, and on 2026-12-25 after a second one and a check of its repairs. Pilots and numbers of the reviewers had been seen (last four sections). The rules below are fixed.

## Question

`qtp()` scores commitments on published studies. Significant results are published more often than others. This selection can act at three places:

- **F**, the founding study. A commitment that is copied from it is then too large.
- **R**, the earlier studies that feed the running reference.
- **T**, the later studies that serve as tests.

In real use R and T go together: a later study is first a test and then part of the reference. We call both together **L**, the later studies. So far this project has studied selection only for the tests of reviews (`sim3-defaults/SIM-012`).

**In which direction do published records mislead about a commitment, and can a user see it?**

Two effects must be kept apart. Selection of the founding study changes the *commitment*: it promises too much, and a complete later record shows that rightly. Selection of the later studies changes the *yardstick*. "Misleading" therefore means: the same commitments score differently on the published later studies than on all later studies that were done.

**The two records.** Later studies are done one after another until n of them are published. The **published record** holds these n studies. The **complete record** holds all N studies that were done up to then. N is random. Its mean is n / A, where A is the share of studies that are published. The last study of both records is the same published one. Every comparison "published minus complete" in this study uses these two records.

The published record differs from the complete one in two ways: its studies are selected, and there are fewer of them. So we split the difference:

- **selection part**: the published record minus a record of the same number n of studies without selection
- **length part**: this record of n studies without selection minus the complete record

The total difference is the sum of the two. The proofs below about a given number of earlier studies belong to the selection part.

## Selection and its severity

A study gives y ~ N(mu, v), with v = s² + tau². It is published when y > 1.96 s (significant, in the expected direction), and otherwise with probability w. This is the mechanism of SIM-012, with its weights w = .5, .2 and .05. The two-sided form (|y| > 1.96 s) is a side condition. Hedges and Vevea (1996) also model selection by the one-tailed p-value.

| Source (what was opened) | What it says | Weight |
|---|---|---|
| Mathur and VanderWeele, [abstract](https://econpapers.repec.org/RePEc:osf:osfxxx:p3xyd): how much more often are significant results in the expected direction published than all others? | all 63 meta-analyses: 1.20 times (95% interval .94 to 1.53) | .83 (.65 to 1.06) |
| | PLOS One: .82 | 1.22 (selection against such results) |
| | top medical journals: 1.23 | .81 |
| | top psychology journals: 1.54 | .65 |
| | one collection of meta-analyses in developmental psychology (Metalab): 4.68 | .21 |
| Carter, Schönbrodt, Gervais and Hilgard (2019), [simulation code](https://raw.githubusercontent.com/nicebread/meta-showdown/master/sim-studies/censorFunc.R), expected direction (two-sided p) | p below .05: always published. From .05 to .10 the probability falls to .20 ("medium") or .05 ("strong"), and it stays there above .10 | .20, .05 |
| The same, wrong direction | p below .001: .50 ("medium"), .20 ("strong"). From .001 to .01 the probability falls to .05 ("medium") or .00 ("strong"), and it stays there above .01 | .05, .00 |
| Franco, Malhotra and Simonovits (2014), [report of the authors' university](https://www.gsb.stanford.edu/insights/neil-malhotra-why-no-news-still-important-news-research) | more than 60% of studies with strong results and 20% of those with null results were published | about .33 |
| Vevea and Woods (2005), as listed on a [help page of metafor](https://wviechtb.github.io/metafor/reference/selmodel.html) | one-tailed selection: weights fall from .80 to .50 (moderate) and from .75 to .10 (severe) as p rises from .05 to 1 | .8 to .1 |

The abstract of the first source also reports that measures based on significance did not show more publication bias in the earliest studies on a topic than in later ones. So the case "only the founding study is selected" (rule 1f) is a way to separate the effects. It does not describe a situation that is known to be common.

The average of the first source corresponds to a weight of about .83, and its interval includes no selection. So the weights .5, .2 and .05 are all more severe than that average. We add the mild weight **w = .8** to part A and to the main cells of part B. The other weights are found in single fields or in simulations of others: .5 lies between top psychology journals (.65) and Franco and others (.33), .2 is close to Metalab and to "medium", and .05 is "strong". None of them is the strongest form in use: Carter and others publish no wrong-signed result with p above .01 in "strong".

One difference to "medium" and "strong" matters. Our weight is the same for all nonsignificant and wrong-signed results. With a true mean of 0, half of all studies have the wrong sign, and Carter and others suppress those more.

The rules below rest on the weights .8, .5 and .2 where they speak about the package.

Two sources give the size of the inflation. In 100 replications the effects were half as large as in the original studies (Open Science Collaboration, 2015, [abstract](https://researchonline.lse.ac.uk/id/eprint/65159)). Meta-analyses in psychology overestimate the effect by a factor of 1.39 (Bartoš and others, [2208.12334](https://ar5iv.labs.arxiv.org/html/2208.12334)). In this study the published mean is 1.03 to 2.49 times the true one (table below). The papers of McShane, Böckenholt and Hansen (2016) and of Hedges and Vevea (1996) could not be opened in full. Of the second only the [abstract](https://ideas.repec.org/a/sae/jedbes/v21y1996i4p299-332.html) was read, and the first is not used.

## What is proved

Let a = (1.96 s - mu) / √v. Q = 1 - Phi(a) is the **power**: the probability that a study is significant in the expected direction, tau included. A = w + (1 - w) Q is the share of studies that are published. Phi and phi are the normal distribution function and density.

**1. Mean and variance of published estimates.** With lambda = (1 - w) phi(a) / A:

- mean = mu + √v lambda
- variance = v kappa, kappa = 1 + a lambda - lambda²

*Proof.* The published density is a mixture: [w phi(z) + (1 - w) phi(z) 1(z > a)] / A. The integral of z phi over z > a is phi(a), and that of z² phi is Q + a phi(a). The two-sided form adds the lower tail in the same way.

**2. One-sided selection pushes everything that rises with y upward.** Let the publication probability never fall as y rises. Then for every function h that never falls, the mean of h(y) over published studies is at least its mean over all studies. *Proof.* Published mean minus mean = Cov(weight, h) / E(weight), and the covariance of two functions that both never fall is never negative (Chebyshev). This needs no normal distribution.

*Mixed SEs.* For the error of a fixed commitment the statement also holds when the SEs differ. The mean of y is mu for every SE, so published studies have a mean of mu or more and unpublished ones a mean of mu or less, whatever their SEs are. For other functions h it holds for studies of a given SE only: published studies have other SEs than all studies, and h can depend on the SE.

The same holds against the complete record. Of its N studies n are published, so published minus complete = (1 - n / N) times (mean of h over published studies minus mean of h over unpublished ones), and this is never negative. For studies of a given SE it follows:

- the error y - delta of a fixed commitment rises, so a right theory looks too low (also with mixed SEs);
- the log likelihood ratio of a commitment above 0, HQ (also with its zero zone) and TQ **per study** rise. With the same number of studies the mean log likelihood ratio rises by delta √v lambda / s² per study.

**TQ is a sum, and the two records have different lengths. So it needs its own proof.** *For a commitment delta above 0 and one-sided selection, TQ on the published record is never below TQ on the complete record. This holds in every single record, not only on average, and with any SEs.* The published studies are part of the complete record. So the difference is minus the sum of what the unpublished studies would add. An unpublished study has y ≤ 1.96 s. Its log likelihood ratio is l = delta (y - delta / 2) / s², and TQ adds s² l for it.

- If y is above 0, l is at most y² / (2 s²), whatever delta is, and so at most 1.96² / 2 = 1.92. This is below log 19 = 2.94. The zero zone sets l to 0, or leaves it when it is -2.94 or less.
- If y is 0 or below, l is negative. It stays negative or becomes 0.

So an unpublished study never adds a positive amount (within the zero zone it adds 0). What is lost is only evidence against the commitment: the unpublished studies with l of -2.94 or less. With two-sided selection every unpublished study has |y| ≤ 1.96 s, and the proof holds for commitments of either sign.

Three limits of this statement:

- *It needs the zero zone.* The sum of the log likelihood ratios without the zone can fall. Example: delta = .10, mu = .30, s = tau = .10. An unpublished study then adds +.64 on average, so leaving it out lowers the sum.
- *It needs a commitment above 0* when selection is one-sided. A strongly negative estimate remains unpublished, and it would have supported a commitment below 0. A first estimate can be below 0.
- *It says nothing about TQ divided by the number of studies in one record.* That rises on average (above), but not in every record.

**To be fair to TQ:** as a sum it depends little on the unpublished studies when effects are large. For a right theory, s = tau = .10 and weight .2, the calculated rise from the complete to the published record is 17% (mean .10), 8% (.20) and 3% (.30). Per study it is 192%, 77% and 27%. For a theory that is 1.4 times too high the sums rise by 60%, 31% and 17%. We report the sum and the value per study.

**3. The power rule.** Selection makes |z| = |y - mu| / √v of published studies smaller in distribution when Q > .5 and larger when Q < .5, for every w < 1. *Proof.* Compare P(|z| ≤ t | z > a) with P(|z| ≤ t). For a < 0 and t < |a| the first is the second divided by Q, so it is larger. For a > 0 and t < a it is 0. For t ≥ |a| it is 1 - Phi(-t) / Q, against 1 - 2 Phi(-t). So the comparison turns on Q against .5.

- **A right theory's own accuracy (coverage of any central interval, CRPS, log score) looks better than it is when the studies have power above one half, and worse below.** This is for a known tau. It is a statement per study, so the length of the record does not matter.
- **A founding estimate is closer to the truth after selection when the power is above one half, and further away below.** E(delta - mu)² = v (1 + a lambda).

**4. Skill by the log score, for equal SEs, a known tau and a given number k of earlier studies in the reference (selection part).** Write M and V for the mean and variance of the test (T), the commitment (C) and the reference (R), and S² for the predictive variance of a forecast. Then

skill = ½ log(S_R² / S_C²) - [V_T + V_C + (M_T - M_C)²] / (2 S_C²) + [V_T + V_R + (M_T - M_R)²] / (2 S_R²).

Three cases matter:

- **First estimate as commitment, F, R and T selected alike: skill = ½ log((1 + 1/k) / 2), as without selection.** *Proof.* All variances shrink by kappa and all means move together, so the two quadratic terms are kappa / 2 each and cancel.
- **Theory with a fixed value, R and T selected alike: skill = ½ log(1 + 1/k) - (lambda - e)² / 2**, where e = (delta - mu) / √v is the true error of the theory. A right theory loses lambda² / 2 per study. Its skill, always positive without selection, turns negative when k > 1 / (exp(lambda²) - 1). The theory that wins is the one that is too high by the inflation of the literature.
- **First estimate, only F selected:** the skill changes by -(a lambda / 2) (½ - 1 / (k (k + 1))). By the power rule it falls below power .5 and rises above. If the founding study is not in the data (`provided`), the change is -v a lambda / (2 (v + s²)), with the same sign.

**5. Selection that acts alike everywhere cannot be seen in the errors.** If founding and later studies have the same SEs, power and w, then the published pairs (estimate, SE) of a relation are independent draws from one distribution. The founding study is exchangeable with the later ones. So the mean error of a first estimate is exactly 0, and no trend over time is expected. This holds for mixed SEs, any distribution and any weights. Only the *shape* of the record can show the selection: too few results just below significance, and larger estimates in smaller studies. With selection at F only, the mean error of the commitment is √v lambda.

**6. What an estimated tau changes.** `qtp()` estimates tau from the published studies. This estimate follows the spread around the *published* mean. With equal SEs and very many studies it settles where s² + tau² = kappa v, or at tau = 0 when kappa v < s². So it depends on kappa v against s², cell by cell.

*If kappa v is at least s²:*

- The skill of a first estimate stays ½ log((1 + 1/k) / 2) when everything is selected alike.
- A fixed theory has skill ½ log(1 + 1/k) - (lambda - e)² / (2 kappa).
- The mean z² of a right theory is 1 + lambda² / kappa. That is above 1 at any power (known tau: 1 + a lambda, which follows the power rule). The reason is the shift of the published mean. The estimated variance fits the spread around the shifted mean, and nothing in it covers the shift.

The reason is not that tau shrinks. Selection can widen the spread or narrow it. For s = tau = .10 it widens it at a mean of 0 (all weights) and of .10 (weights .8, .5 and .2). There tau is overestimated: with weight .2 it settles at .136 and .103 instead of .10. With power above one half kappa is below 1 and tau is underestimated. The mean z² is above 1 in both cases.

*If kappa v is below s²:* tau is estimated as 0, and the mean z² of a right theory is (kappa + lambda²) v / s². With a true tau of 0 this is the power rule. Two kinds of deciding cells of part B belong here, for s = .10: mean .30 with tau = 0 and weight .2 (kappa v / s² = .74; mean z² = .78, so the misses look too *small*), and mean .20 with tau = .10 and weight .05 (kappa v / s² = .96; mean z² = 1.96). Cells with a mean of .10, tau = 0 and weight .2 do not belong here (kappa v / s² = 1.22): their tau settles at .046 although the true one is 0, and their mean z² at 1.30.

Values for s = tau = .10. "Published" is the share A. "Loss" is lambda² / 2. "Turns" is the k above which a right theory has negative log skill. "Coverage" is that of a right theory's 95% interval with the known tau. "Mean z²" is that with the tau of a very long published record.

| mu | Power | w | Published | Inflation √v lambda | Published / true mean | Loss | Turns | Coverage | kappa | Mean z² |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | .083 | .8 | .82 | .005 | | .001 | 714.5 | .945 | 1.05 | 1.00 |
| | | .5 | .54 | .020 | | .010 | 49.8 | .931 | 1.18 | 1.02 |
| | | .2 | .27 | .065 | | .105 | 4.3 | .887 | 1.43 | 1.15 |
| | | .05 | .13 | .159 | | .635 | 0.4 | .796 | 1.29 | 1.98 |
| .10 | .249 | .8 | .85 | .011 | 1.11 | .003 | 179.3 | .947 | 1.05 | 1.01 |
| | | .5 | .62 | .036 | 1.36 | .032 | 15.0 | .940 | 1.11 | 1.06 |
| | | .2 | .40 | .090 | 1.90 | .202 | 2.0 | .925 | 1.03 | 1.39 |
| | | .05 | .29 | .149 | 2.49 | .553 | 0.5 | .908 | .61 | 2.82 |
| .20 | .511 | .8 | .90 | .013 | 1.06 | .004 | 127.5 | .950 | .99 | 1.01 |
| | | .5 | .76 | .037 | 1.19 | .035 | 13.9 | .950 | .92 | 1.08 |
| | | .2 | .61 | .074 | 1.37 | .137 | 3.2 | .951 | .71 | 1.39 |
| | | .05 | .54 | .100 | 1.50 | .250 | 1.5 | .951 | .48 | 1.96 |
| .30 | .769 | .8 | .95 | .009 | 1.03 | .002 | 244.9 | .953 | .95 | 1.00 |
| | | .5 | .88 | .024 | 1.08 | .015 | 33.3 | .958 | .84 | 1.04 |
| | | .2 | .82 | .042 | 1.14 | .045 | 10.7 | .963 | .69 | 1.13 |
| | | .05 | .78 | .052 | 1.17 | .069 | 6.8 | .966 | .59 | 1.23 |

## Published against complete record: where does a right theory gain?

Statement 4 speaks about a given number of earlier studies. The complete record has more of them. That matters, because the reference learns: without selection, with a known tau and equal SEs, the log skill of a right theory after k earlier studies is ½ log(1 + 1/k), which falls as k grows. Its mean over the studies 2 to n is ½ log(n) / (n - 1). **So with a known tau every theory with a fixed value looks better against the reference when the record is shorter.** The length part is then above 0, the selection part of the log skill of a right theory is below 0, and the total can have either sign.

*This need not hold with an estimated tau.* On a short record the estimated tau is often too small, and a forecast that is too narrow is punished more for a large miss. So a wrong theory can lose log skill on a short record. The second reviewer found this for `high` at a true mean of 0 (2,000 programs with the code of this study): with n = 20 and weight .2 the length part of its log skill was -.071 (Monte Carlo SE .006), against +.046 (.004) with a known tau.

**The calculation.** `run.R` calculates the total and both parts for every cell of part B before part B is simulated (`calculated.csv`). It takes the SEs of the design (uniform from .05 to .15; growth cells: with their growth) and the true tau. With mixed SEs there is no closed form. So each calculated value is a mean over 4,000 programs of 6 relations, scored with the true tau. These programs have seeds of their own, which are the same in every run, so the calculated signs are fixed. The largest Monte Carlo SE is .004 for the log skill and .0004 for the CRPS skill (.002 and .0002 in the cells with n of 10 or more and weights of .2 or more). For equal SEs the log skill has a closed form, and gate 2 compares the same code with it. A separate calculation from the SEs alone, made once before the run, gave the same total log skill in 35 cells (largest difference .006 in a cell with n = 5 and weight .05, where the Monte Carlo SE is .004; at most .0024 in the other cells).

**Close to 0.** A calculated total or part is taken as close to 0 when it is below **.02 in log skill or .001 in CRPS skill**. These limits are the size of what the calculation leaves out, the effect of the estimated tau, in the cells where the calculated value is near 0. We measured that in all 16 cells with 10 later studies and weights .8, .5 and .2 (4,000 programs per cell, scored with the true and with the estimated tau; table in the section on the second review). Where the calculated total was close to 0, the estimated tau moved it by -.020 to +.0003 in log skill (9 cells) and by -.0004 to -.00003 in CRPS skill (7 cells). In the other cells it moved the total by up to -.190 and -.0052, but no sign changed.

Five calculated totals of deciding cells lie within three Monte Carlo SEs of a limit. Judged: mean .30, w = .2, n = 20 (log skill -.0211) and mean 0, w = .8, n = 20 (CRPS skill +.00101). Not judged, all for the CRPS skill: mean 0, w = .5, n = 40 (+.00099), mean .20, w = .5, n = 10 (-.00100) and mean .30, w = .2, n = 10 with tau = 0 (-.00095). With other seeds of the calculation these cells could change between judged and not judged. Their signs would not change.

Calculated total difference in log skill of a right theory, published minus complete, tau = .10, one-sided selection. `*`: close to 0. The weight .8 is not simulated with n = 5.

| mu | n | w = .8 | w = .5 | w = .2 | w = .05 |
|---|---|---|---|---|---|
| 0 | 5 |  | +.056 | +.004* | -.462 |
|  | 10 | +.016* | +.033 | -.037 | -.515 |
|  | 20 | +.010* | +.017* | -.069 | -.554 |
|  | 40 | +.006* | +.006* | -.087 | -.579 |
| .10 | 5 |  | +.024 | -.088 | -.328 |
|  | 10 | +.011* | +.005* | -.116 | -.369 |
|  | 20 | +.006* | -.009* | -.139 | -.398 |
|  | 40 | +.003* | -.017* | -.154 | -.417 |
| .20 | 5 |  | +.006* | -.048 | -.110 |
|  | 10 | +.006* | -.004* | -.062 | -.134 |
|  | 20 | +.003* | -.012* | -.077 | -.150 |
|  | 40 | .000* | -.017* | -.086 | -.161 |
| .30 | 5 |  | +.005* | -.010* | -.024 |
|  | 10 | +.003* | .000* | -.016* | -.031 |
|  | 20 | +.001* | -.004* | -.021 | -.037 |
|  | 40 | .000* | -.006* | -.025 | -.041 |

The same for the CRPS skill.

| mu | n | w = .8 | w = .5 | w = .2 | w = .05 |
|---|---|---|---|---|---|
| 0 | 5 |  | +.0068 | +.0046 | -.0359 |
|  | 10 | +.0017 | +.0039 | -.0003* | -.0414 |
|  | 20 | +.0010 | +.0021 | -.0038 | -.0451 |
|  | 40 | +.0006* | +.0010* | -.0057 | -.0475 |
| .10 | 5 |  | +.0027 | -.0084 | -.0330 |
|  | 10 | +.0011 | +.0007* | -.0111 | -.0357 |
|  | 20 | +.0006* | -.0007* | -.0131 | -.0375 |
|  | 40 | +.0002* | -.0015 | -.0143 | -.0386 |
| .20 | 5 |  | -.0003* | -.0070 | -.0144 |
|  | 10 | +.0004* | -.0010* | -.0075 | -.0152 |
|  | 20 | +.0001* | -.0016 | -.0083 | -.0155 |
|  | 40 | .0000* | -.0019 | -.0088 | -.0159 |
| .30 | 5 |  | -.0006* | -.0032 | -.0052 |
|  | 10 | .0000* | -.0007* | -.0029 | -.0047 |
|  | 20 | -.0001* | -.0008* | -.0028 | -.0045 |
|  | 40 | -.0001* | -.0009* | -.0028 | -.0045 |

What this says, for a known tau:

- **A right theory gains on the published record** when selection is weak and the true mean is near 0. In the deciding cells (n of 10 or more) the log skill rises beyond the limit in one cell: mean 0, w = .5, n = 10. The CRPS skill rises beyond its limit in five: mean 0 with w = .5 (n = 10 and 20) and w = .8 (n = 10 and 20), and mean .10 with w = .8 and n = 10.
- **It loses** with w = .2 and .05 in all deciding cells, except where the difference is close to 0. For the log skill these exceptions are mean .30 with w = .2 (n = 10, and n = 20 with growth) and mean .30 with tau = 0. For the CRPS skill they are mean 0 with w = .2 and n = 10, and mean .30 with tau = 0. With w = .5 the CRPS skill falls beyond the limit in three cells: mean .10 with n = 40, and mean .20 with n = 20 and 40.
- In the 62 deciding cells with one-sided selection the calculated total for the log skill is below 0 in 32, above 0 in 1 and close to 0 in 29. For the CRPS skill the numbers are 36, 5 and 21. In no cell do the two scores have opposite signs beyond their limits.
- With 5 later studies (reported, not judged) both scores rise with w = .5 at a mean of 0 and .10. With w = .2 and a mean of 0 only the CRPS skill rises beyond its limit. **The log skill of a right theory can fall in such cells when tau is estimated.** The second reviewer found this in the design (8,000 programs): -.027 (mean .10, w = .5) and -.109 (mean 0, w = .2). For mean 0 and w = .5 a small rise remained (+.011).
- With two-sided selection and a true mean of 0 the published mean is not shifted, so almost only the length part remains and a right theory gains (log skill +.043 and +.055).

**In plain words: with weak selection (weight .5 or more), few published studies and a true mean near 0, a right theory can look better on the published record than on the complete one. The theory has not earned this. Its competitor, the running meta-analysis, had fewer studies to learn from.** With strong selection (weight .2 or .05) and 10 or more later studies a right theory does not gain in any cell of the calculation with one-sided selection beyond the limit.

The selection part of the log skill is below 0 for equal SEs and a known tau (statement 4). With the SEs of the design its calculated value is below 0 in all 62 deciding cells: in 41 beyond the limit, and in 21 it is close to 0. For the CRPS skill it is below 0 beyond the limit in 47 and close to 0 in 15. Nothing is proved for the CRPS skill: at a mean of 0 with w = .8 its calculated selection part lies between -.00002 and +.0002, with Monte Carlo SEs of up to .0001.

## Part A: exact calculation

The CRPS, the coverage of uncertain commitments and HQ with its zero zone need a one-dimensional integral. `run.R` calculates the law of the forecast error on a grid (`exact.csv`). It covers F, R and T selected alone and in every combination, w = .8, .5, .2 and .05, mu = 0, .1, .2 and .3, k = 5 and 20, one- and two-sided selection (two-sided for mu = 0 and .1), and (s, tau) = (.10, .10), (.05, .10), (.15, .10), (.10, 0) and (.10, .20). That makes 1,920 settings. It also gives the results with the tau that `qtp()` finds in a very long record, √max(0, v kappa - s²). These results are per study, for a given k.

**Commitments:** `first`, the founding estimate, which is in the data (`commitment = "earliest"`); `provided`, the founding estimate from outside the data, with its own SE as `delta_se`; `right`, a theory that states mu exactly; `high`, a theory that states 1.4 mu (the factor of Bartoš and others), or .20 when mu is 0.

## What is left for simulation

An estimated tau, few studies, the interval of the mean skill, and the checks. Mixed SEs are simulated too, with a known tau in the calculated differences and with an estimated tau in part B.

**Part B, scores.** Programs of 6 relations. Each has a founding study and n = 5, 10, 20 or 40 published later ones, one per year, each from its own source. SEs are uniform from .05 to .15 and tau = .10, as in SIM-012. mu = 0, .1, .2, .3 crossed with w = .5, .2, .05, and with w = .8 for n = 10, 20 and 40. Side conditions with n = 20 (the first also with 10):

- `tau`: tau = 0 and .20, for mu = .1 and .3, w = .2
- `two-sided`: mu = 0 and .1, w = .2 and .05
- `growth`: samples grow by 5% a year over 30 years, as in SIM-012, for mu = .1 and .3 and w = .5, .2 and .05

That makes 78 cells. In every year studies are done until one is published. The complete record holds all of them in the order in which they were done, and all studies of a year have the sample sizes of that year. The third record has n studies without selection.

The four commitments are scored on the same later studies. `first` and `provided` come from a selected founding study and are scored on all three records. They also come from a founding study that was not selected. Those are scored on the published record and on n studies without selection, but not on the complete record, because no rule needs that. Scores are those of `qtp()` with its defaults (tau from the relation by DerSimonian-Laird, cumulative reference, `holdout = "later"`). Each cell has two sets of 6,000 programs:

- Programs with founding studies of their own give the mean scores, that is, for commitments of this kind.
- 60 blocks of 100 programs that share their founding studies give the results on intervals and signs. There the block mean is the expected skill *of these commitments*.

Blocks are the unit of the Monte Carlo SE.

**Part C, checks.** The 30 cells of `size` and `growth` with n = 10 or 20 and w = .5, .2 or .05. The weight .8 is not covered. A finding is a note or a warning.

- *Checks for selection* (`pet` and the rivals, below): 200 programs per cell, for `first` with everything selected and for `right`. The statistic of the selection model is kept for every program (`model.csv`).
- *`qtp_check()`* (groups `comparability` and `calibration`) with `right`: 150 programs in each of the 20 cells with w = .5 and .2, and 100 in the four cells with w = .05, n = 20 and constant sample sizes. The other commitments (`first` with everything or only the founding study selected, and `high`) get 100 programs in two cells (mu = .1 and .3, w = .2, n = 20), for the table only. For first estimates only the group `comparability` runs: the exact coverage test takes seconds there, and no rule needs it.
- *Chance rates*: programs without selection in each of the three layouts (n = 10, n = 20, growth). 2,000 programs at each true mean (0, .1, .2, .3) for the checks for selection. 400 at a mean of .2 for `qtp_check()` with `right`, and 100 for the other commitments (n = 20).
- *Cut-off of the selection model*: 2,000 more programs without selection for each of the 12 combinations of layout and true mean, with seeds of their own (`cutoffs.csv`).

With one row per source there is nothing to choose within a source, so one draw (`B = 1`) differs from many only by the simulation noise of the p-values. n = 40 is left out to save time.

*Why other chance rates are needed at one true mean only.* Without selection an estimate is mu plus a deviation whose distribution does not depend on mu. If all estimates and the commitment move by the same amount, then the estimated tau, the errors, the z values, the distances from the reference and the slopes on SE and on time do not change. `pet`, its two variants with slopes and all checks of `qtp_check()` used here depend only on these. So their chance rates for `first` and `right` do not depend on the true mean (gate 5 confirms this on programs). The selection model is different: it asks which estimates exceed 1.96 s, and moving all estimates changes that. So it is simulated at every true mean of the design.

**Rivals in their best form**

- *HQ and TQ.* They ask whether a commitment does better than 0. So they should keep their sign when effects are large, and they are judged on that: how often does an index have another sign than its mean on the complete record? The same question is put to skill. For two fixed theories the sum of the log likelihood ratios, without a zero zone, is a proper comparison when tau is 0. So we also count how often each index puts the right theory before the high one. By statement 4 every index should fail here once the inflation exceeds half the error of the high theory.
- *Checks for selection.* Only `pet` is meant to show selection: its text says that a small-study pattern suggests publication bias. It gives a note when any relation has p < .05 (two-sided). With 6 relations chance alone does so in 1 - .95⁶ = .265, which needs no simulation. We add three rivals: a rule for the smallest p (one-sided p < .05 / 6), one pooled slope for all relations (one-sided, .05), and the likelihood-ratio test of the one-step selection model that made the data (one-sided, .05). The last one knows the form of the selection, so it shows about how much can be seen at best.
- *Two cut-offs for the selection model.* The statistic is twice the gain in log likelihood when the weight is free, and 0 when the best weight is 1 or more. The usual cut-off is 2.71, the 90% point of chi-square with one degree of freedom. **It was known before the run that this version fails the limit for chance findings:** at a true mean of 0 with 10 later studies the reviewers found chance rates of .073 and .082. Only the cut-off is wrong there, not the model. So the **judged version** (`rival.step_simulated`) takes its cut-off from simulation: for each layout the largest 95% point of the statistic over the four true means, from programs without selection that are used for nothing else. The largest is taken because a user does not know the true mean. The points come from the records of the n later studies. The same cut-off is used for `first`, whose records hold one more study per relation; the chance rate is measured for both. The chi-square version (`rival.step_chisq`) is reported next to it with its own chance rate. It is not judged.
- *Checks of the commitment.* `founder_deviation`, `pit_commitment`, `coverage_narrow` and `tails` (commitment) say that the commitment is off. When the theory is right and the record is selected, such a finding blames the wrong party.

## Rules

Cells with 10 or more published later studies decide. `sim5-fitted-tau` found that the default tau can be trusted from 20 rows by its frozen rule, and from about 10 in practice: 10 missed the limit by one cell of 56 (coverage .9746 against .975). That study judged prediction intervals, not the interval of the mean skill. **Taking 10 here is our choice.** Rule 2 is therefore also reported for the cells with 20 or more. Cells with 5 are reported.

1. **Do the calculated directions hold in practice?** Practice means here: tau is estimated, and there are few studies. A statement stands when no deciding cell with one-sided selection contradicts it by more than four Monte Carlo SEs (the limit of the checks in SIM-012). Published minus complete record, unless the statement says otherwise. A calculated difference that is close to 0 gives no sign, and the cell is reported but not judged. "Close to 0" means less than .02 in log skill and .001 in CRPS skill, the size of the effect of an estimated tau where the calculated value is near 0 (section above), and less than .01 in mean z². The last limit is a convention.
   - 1a. *Total:* the skill of a right theory (CRPS and log score) moves in the calculated direction, up or down (tables above). *Selection part:* it has the calculated sign too. In every deciding cell in which the calculation is not close to 0, that sign is below 0, for both scores. With w = .8 the log skill is close to 0 everywhere, so for this weight only the total of the CRPS skill is judged, in three cells. The judged cells with a rise are few: one for the log skill and five for the CRPS skill.
   - 1b. *Not judged.* The mean error of a fixed theory rises. This follows from statement 2 for this design, with mixed SEs and without any use of tau. It is gate 7.
   - 1c. For a fixed theory above 0 TQ **per study** rises. Statement 2 proves this for studies of a given SE only. *Not judged:* that the sum rises too. That is proved for every single record, and it is gate 6.
   - 1d. The mean z² of a right theory moves as statement 6 calculates for s = .10. It rises in all judged cells except one kind: mean .30 with tau = 0, where kappa v is below s² and the power rule holds, falls.
   - 1e. A first estimate has the same log skill when everything is selected as when nothing is, for the same number of studies: the change is at most .02 (plus two Monte Carlo SEs) in every cell without growth. The limit .02 is a convention. This is a statement about the selection part. Against the complete record the length part comes on top, and it is reported.
   - 1f. Only the founding study is selected (`first` and `provided`, scored on n later studies without selection, against the same with a founding study that was not selected). The log skill falls when the power of the founding study is below one half and rises when it is above (statement 4). *Mixed power:* the SEs differ, so the founding studies of a cell can have power on both sides. The sign counts when at least .95 of the possible SEs lie on one side. That is a convention. It holds for true means of 0 (all below), .10 (.99 or all below) and .30 without growth (all above). Cells with a mean of .20 (.48 below), and of .30 with growth (.44 below), are reported and not judged. For these the calculation with a known tau and the SEs of the design gives a small rise for `provided` (+.003 to +.049). The reason is that published founding studies have smaller SEs: with the SEs of all founding studies the change would be -.016 to +.003. In the judged cells the same calculation has the sign of the power rule everywhere (-.013 to -.460, and +.013 to +.079). The verdict prints the difference with its Monte Carlo SE, and the mean error of the commitment.

   A statement that stands may go into the help page as a statement about practice. One that does not is stated only for the conditions of its calculation: a known tau (1a and 1f), or equal SEs and a very long record (1d). If 1a stands, the help page must name both directions: with weak selection (weight .5 or more), few studies and a true mean near 0 the published record can flatter a right theory.
2. **Is the 95% interval of the mean CRPS skill right?** It is right for a record when no deciding cell misses the mean skill of the same commitments in more than .075 (rate minus two Monte Carlo SEs). This is the upper limit of sim12 and sim13. Each printed row also shows how often the interval of the same cell and commitment misses its own mean when nothing is selected, and the verdict counts the cells in which that rate exceeds .075 too. So a failure that is there anyway is not put down to selection. It is judged against the published record (all weights) and against the complete record (weights .8, .5 and .2). The largest miss against the same number of studies without selection is given as well. If only the first holds, the help page says that the interval is about published studies and gives the largest miss rate. The same tables are given for cells with 20 or more later studies. They do not decide.
3. **Can a user see it?** Commitments: `first` with everything selected, and `right`.
   - 3a. `pet` or a rival check *works* when chance alone gives a finding in at most .05 of programs (rate minus two Monte Carlo SEs) and it finds selection with weight .2 in at least .80 of programs in at least half of the cells. The chance limit must hold in each of the three layouts, and for the selection model also at each of the four true means. The limits .05 and .80 are conditions C1 and C2 of `sim8-check-severity`; "half of the cells" is a convention. `pet` as it stands fails the first condition by calculation in programs like these. The selection model is judged with the simulated cut-off. The Monte Carlo SE of its chance rate includes the error of that cut-off. The condition is strict for it: it must pass 24 comparisons (12 layouts and means, two commitments). At the true mean that sets the cut-off of a layout the true chance rate is about .05. One such comparison fails by bad luck in about .02 of runs, so with three layouts and two commitments at least one fails in about .07 to .13. The rates are therefore printed. The version with the chi-square cut-off is put through the same rule for the report. Its result decides nothing, because it was known before the run. If a rival works, it is proposed as a check. If nothing works, the help page says that a clean `qtp_check()` is no evidence against selective publication.
   - 3b. A right theory is *blamed* in a cell when the share of programs with a finding on the commitment is more than .05 (a convention) above chance, by two Monte Carlo SEs. If this happens in any cell with weight .5 or .2, the help page says that these findings can come from the record and not from the theory.
4. **Rivals.** No decision. The report gives both tables, and (from `rivals.csv`) it names the cells in which TQ keeps its sign more often than skill. The sign of an index is compared with its mean on the complete record.

**Size.** A difference from the complete record counts as large enough to matter when it exceeds .025 for coverage (half of the band .925 to .975 of sim5) or .005 for the CRPS skill by more than two Monte Carlo SEs. The second is a convention: an estimated tau alone moves the skill by .004 to .006 with 2 or 3 rows (sim5). The verdict counts these cells. They decide nothing.

No outcome changes a default. The maintainer decides about texts and new checks.

## Gates

1. The closed forms agree with numerical integration, and statements 3, 4 and 6 with the grid, within .0001. So do the results for a long record (statement 6). This limit is the accuracy of the grid (all 48 settings were tried beforehand; the largest deviation was .00002).
2. Programs with equal SEs and a known tau meet part A within 4.5 Monte Carlo SEs (180 comparisons). For the complete record these include the error, the coverage, the CRPS and HQ of all commitments, and the log skill of the two fixed theories.
3. For one program of every cell and every commitment on every record the fast code of part B gives what `qtp()` and `qtp_aggregate()` give (1e-8), and `first` is the same with `commitment = "earliest"` and `"provided"`. The fast code for `pet` gives as many findings as `qtp_check()` in every group of 10 programs (one task of part C) that went through both, and there is at least one such group.
4. No program of part C stops with an error.
5. Without selection, moving all studies of a program (and the theory) by .3 changes no finding, except possibly that of the selection model (5 programs in each of the three layouts).
6. In no program of part B with founding studies of its own is TQ of a theory above 0 larger on the complete than on the published record. This is proved (statement 2, the sum in rule 1c).
7. In every cell the mean error of a right theory on published records agrees with the calculated one within 4.5 Monte Carlo SEs. The calculation integrates over the SEs of the design and needs no tau. With one-sided selection the error is not below that on complete records by more than 4.5 SEs. This is proved (statement 2, rule 1b).

Gates 6 and 7 check the code. They are no evidence about practice: apart from chance beyond the limit of gate 7, a correct program cannot break them.

## Limits

Normal effects, right SEs that do not depend on the estimate, and one source per row. Selection is a single step at p = .05, and the same weight holds for all results below it, wrong-signed ones included. There is no p-hacking, no selection by the size of a study and none by the authors of reviews. The complete record ends when n studies are published. Studies that were done later are not counted. All relations of a program share mu, tau and w, which helps the pooled tests of rule 3. The commitments of a program are all of one kind.

The calculated signs of rule 1a assume a known tau, and those of rule 1d equal SEs of .10 and a very long record. In part B tau is estimated from few studies. A cell that contradicts a sign is a finding about these conditions and not an error of the calculation.

## What changed after the pilots

Pilots with other seeds tested the code on 2026-12-24 (2 blocks per cell, 4 programs per cell in part C). Their printouts were read. They led to these changes, all made before the full run:

- Rule 1d was about coverage and followed the power rule. In the first pilot, coverage of a right theory fell also with high power. The calculation of statement 6 explains this, so 1d now follows statement 6. **This rule was therefore written after its direction had been seen in a pilot.** Its warrant is the calculation.
- Rule 3 counted every check. In the first pilot `pit_commitment` met it, but by blaming a right theory. So 3a now takes only checks that are about selection, and 3b counts the blame. Rule 3b is new, and so is its limit of .05.
- The pooled slope is now one regression, not an average of six slopes.
- Mean scores now come from programs with founding studies of their own, because few shared ones made the means of `first` too noisy.
- First estimates no longer go through the group `calibration`, to save time.
- The limit of gate 1 is .0001 instead of .00001. The grid is not more accurate than that.
- The verdict also counts the cells in which TQ keeps its sign more often than skill.

The other limits (.02, .025, .005 for the size of a CRPS skill, .075, .80, and .05 for chance) are those from before the pilots.

## What changed after the first review

An independent review read the protocol and the code on the same day, before the full run. The reviewer also ran a pilot and other simulations. **So the rules below were written after pilot printouts had been seen, and after the reviewer had reported numbers on them. Their warrant is the calculation or the proof that is given with each.** The review found these errors, and they were repaired:

- *The complete record.* The first version defined it as all studies that were done, but the code compared with the same number of studies without selection. Rule 1a then said that a right theory always loses skill. For the record that was defined this is wrong: with w = .5 and a true mean of 0 the reviewer found a gain. All comparisons now use the complete record, the difference is split into two parts, and rule 1a takes its sign from the calculation. The limits for "close to 0" are new.
- *TQ.* The first version proved the rise per study only. The proof for the sum, its limits and the comparison for the sum and per study are new. Against the same number of studies the rise of the sum had been overstated.
- *Rule 1f* is new. The first version did not test the selection of the founding study alone.
- *Chance rates* of the selection model are now simulated at every true mean. The reviewer had found .073 at a mean of 0 (10 later studies).
- *Statement 6* gave a wrong reason (a narrower spread and a smaller tau) and excluded cells by tau = 0. It now decides by kappa v against s². Rule 1d judges the cells with tau = 0 as well.
- *Severity.* The first version quoted two of five figures of one source and called .5 mild to moderate and .05 the strongest form in use. All figures are now given, and the weight .8 is new.
- *sim5.* The reason for 10 studies was stated too strongly. The results for 20 or more are new.

Three changes save time: 80 blocks per cell instead of 100, fewer programs of part C for commitments and cells that no rule needs, and one program per cell in gate 3 instead of two. The code was rewritten in shorter steps. Where the design is the same, the old and the new code gave the same results on the same seeds. One detail was repaired in the rewriting: the search for the best weight of the selection model is now one search over all parameters. It finds the same maximum or a slightly better one.

After these changes one more small pilot tested the code from an empty folder, with 2 blocks per cell. Its printout was read. Afterwards only the number of printed digits in one table was changed.

## What changed after the second review

A second independent review read the repaired version, before the full run, and made simulations of its own. **So the changes below were also made after numbers had been seen.** They are:

- *Rule 1a.* The signs had been calculated for equal SEs of .10, with limits for "close to 0" of .005 (log skill) and .0004 (CRPS skill). The reviewer found two judged cells with 10 later studies in which the design gives another sign: mean 0 with w = .2 (CRPS skill calculated +.0008, found -.0007) and mean .30 with tau = 0 (log skill calculated -.012, found +.001). The calculation now uses the SEs of the design. The limits are .02 and .001, the size of the effect of an estimated tau. Both cells are now close to 0 for the score in question.
- *The new signs were compared with pilot programs before this version was fixed.* The table shows all 16 cells with 10 later studies and weights .8, .5 and .2 (4,000 programs each, made with the function `parts15()` of `run.R`; the seed is 220,000,000 plus the number of the cell). **No judged sign was contradicted, neither for the total (7 cells for the log skill, 9 for the CRPS skill) nor for the selection part (9 and 11).** The cells with 20 and 40 later studies and those with w = .05 are not in this table (the last section names those that were compared later). So for the cells of the table the outcome of rule 1a is largely known before the full run.

| mu | w | tau | Log skill: calculated | Found, estimated tau (SE) | CRPS skill: calculated | Found, estimated tau (SE) |
|---|---|---|---|---|---|---|
| 0 | .8 | .10 | +.016* | +.011 (.0005) | +.0017 | +.0016 (.00004) |
| .10 | .8 | .10 | +.011* | +.005 (.0005) | +.0011 | +.0009 (.00004) |
| .20 | .8 | .10 | +.006* | +.004 (.0004) | +.0004* | +.0004 (.00003) |
| .30 | .8 | .10 | +.003* | +.002 (.0003) | .0000* | .0000 (.00003) |
| 0 | .5 | .10 | +.033 | +.022 (.0009) | +.0039 | +.0037 (.00007) |
| .10 | .5 | .10 | +.005* | -.015 (.0010) | +.0007* | +.0002 (.00007) |
| .20 | .5 | .10 | -.004* | -.018 (.0009) | -.0010* | -.0013 (.00006) |
| .30 | .5 | .10 | .000* | -.005 (.0006) | -.0007* | -.0008 (.00005) |
| 0 | .2 | .10 | -.037 | -.063 (.0019) | -.0003* | -.0009 (.00013) |
| .10 | .2 | .10 | -.116 | -.218 (.0023) | -.0111 | -.0131 (.00014) |
| .20 | .2 | .10 | -.062 | -.116 (.0016) | -.0075 | -.0087 (.00010) |
| .30 | .2 | .10 | -.016* | -.029 (.0009) | -.0029 | -.0031 (.00006) |
| .10 | .2 | 0 | -.079 | -.070 (.0012) | -.0047 | -.0045 (.00008) |
| .30 | .2 | 0 | +.001* | +.001 (.0005) | -.0010* | -.0011 (.00004) |
| .10 | .2 | .20 | -.129 | -.317 (.0034) | -.0207 | -.0256 (.00023) |
| .30 | .2 | .20 | -.045 | -.098 (.0015) | -.0085 | -.0100 (.00013) |

- *The selection model* is judged with a cut-off from simulation. The version with the chi-square cut-off had been the judged one, and its chance rates of .073 and .082 were known. The second reviewer had also seen that a cut-off of 3.55 still finds selection with weight .2 in .80 to .94 of programs with 10 later studies (200 programs per cell). A trial of our own (300 to 1,000 programs per cell) gave 95% points between 2.0 and 3.9. **So it is likely that the judged version works by rule 3a.** The reason for the change is fairness to this rival, and the chi-square version stays in the report.
- *Rules 1b and the sum in 1c* follow from proofs. They are now gates 7 and 6 and no longer count as evidence.
- *Texts.* The statement that every fixed theory looks better on a shorter record is limited to a known tau. The plain sentence on a gain now names weak selection. The section on severity mentions what the first source found about the earliest studies. "Size" says that a difference must exceed its limit by two Monte Carlo SEs, as the code does.
- *Rule 2* prints, in each printed row, the rate with nothing selected, and counts the cells in which that rate is too high.
- *Saving.* Tasks of part C in which a program failed are not kept, so that the next start tries them again. A folder with results of another version of the code is refused.
- *Size.* The calculation and the cut-offs need extra time. In exchange part B has 60 blocks per cell instead of 80, and `qtp_check()` with `right` gets 150 programs per cell instead of 200 (400 instead of 500 for the chance rates). The numbers of programs for the checks for selection are unchanged.

One more pilot tested the final code from an empty folder (2 blocks per cell, cells with 5, 10 and 20 later studies). Its printout was read. It said that rule 1f was contradicted in 1 of 70 cells, but with 2 blocks a Monte Carlo SE rests on two values and can be far too small (there .0001). All other judged statements of rule 1 stood, rule 1a also in the cells with 20 later studies and with w = .05. Of the cells with 40 later studies only three were tried, with one block each and for the running time. The pilots are too small to answer the questions of this study, and no number from them goes into the report. The table above is part of this protocol and not a result of the study.

## What a check of these changes found

A third check, made by another reviewer, tested only what had changed after the second review, before the full run, with other seeds. It changed no rule.

- *Rule 1a, calculation.* Separate code repeated the calculated differences (known tau) in 14 cells (10,000 or 20,000 programs each). The largest of the 56 deviations was 2.9 Monte Carlo SEs, and no value had another sign. One total crossed a limit: mean .20, w = .5, n = 10, with -.00107 instead of -.00100 for the CRPS skill.
- *Rule 1a, estimated tau.* The function `parts15()` ran in 22 cells with 2,000 or 3,000 programs each. No judged sign was contradicted, neither for the total nor for the selection part, and every judged value was at least 18 Monte Carlo SEs from 0. Eleven of these cells are not in the table above. With n = 10: mean 0 with w = .05. With n = 20: mean 0 with w = .8, .5 and .2; mean .10 and .20 with w = .5; mean .30 with w = .2, with and without growth; mean .10 with tau = 0. With n = 40: mean .10 and .20 with w = .5. **So the outcome of rule 1a is largely known for these cells too.**
- *Selection model.* A separate fit gave the same statistic in 22 programs (largest difference .0009). With 10 later studies, a true mean of 0 and no selection the 95% point was 3.42 (1,000 programs), and the chi-square cut-off gave a chance rate of .075. With the cut-off 3.42 selection with weight .2 was found in .85 to .97 of programs (200 at each true mean). Changed copies of the results of a pilot showed that the judged version can work and can fail, and that the two versions can get different results.
- *Gate 3.* The comparison of `pet` was made by cell. Since `qtp_check()` gets fewer programs than the checks for selection, the full run would have compared no cell at all. The comparison is now made by groups of 10 programs.
- *Rule 1f.* The contradiction in the pilot was chance. With 6,000 programs the change in that cell was -.012 (Monte Carlo SE .0025), in the calculated direction.
- *Pilot.* The pilot was repeated from an empty folder. It was stopped five times and continued. All gates passed, and its results were those of the pilot above. Then the verdict was made again with the changed gate 3, and nothing else in it changed.
- *Texts.* The five totals near a limit are named, and three sentences now say what the code does (gate 6, the printed rows of rule 2, the reason for the limits).
