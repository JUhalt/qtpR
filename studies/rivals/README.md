# Should the package offer an adjusted reference, or take one from the user?

The skill of a commitment compares it with a running meta-analysis of the earlier estimates, the reference. Two things can make this reference a weak rival. Selective publication inflates it, and a changed mix of samples makes it lag behind. Should the package offer a reference that corrects for small-study effects, or one that allows for moderators? Or should it take a reference from the user?

Some results here are proofs, some are calculations and some are simulations. Each part says which. No protocol was fixed beforehand. An independent check redid most of the work with its own code and corrected parts of it (part 4).

**Answer: no new reference. The help pages now say what to do instead.**

1. **A correction for selective publication has the wrong target** as long as the later studies are selected as strongly as the earlier ones. The later published estimates are inflated too. PET-PEESE, a common correction, forecast them worse than the plain pool in all 50 simulated settings with such selection. A worse reference makes every commitment look better.
2. **If selection became weaker or ended, the plain pool is a weak rival, and a correction can help.** Whether it does depends on the strength of selection, the size of the true effect, the number of earlier studies and the range of their sizes. A user with such data can enter a corrected estimate as a rival.
3. **A changed mix of samples can move the skill by more than a right commitment earns.** Splitting the relation repairs this. For one categorical moderator it gives exactly the reference of a meta-regression with the same tau.
4. **A rival forecast from any model can be entered today,** with `qtp_compare()` or as a second theory version. Both give the same gain and SE.

All changes of the CRPS are in the units of the estimates. For comparison: with one kind of sample, an SE and a tau of .10 and 20 later studies, a right commitment earns a skill of .002, .001 and .001 after 10, 20 and 40 earlier studies (calculated, `numbers.csv`).

| Symbol | Meaning |
|---|---|
| s, tau | the SE of an estimate, and the SD of the true effects |
| w | the probability that a result is published if it is not significant in the expected direction. Significant results are always published |
| B(s) | the **inflation**: the mean of the published estimates with SE s, minus the true mean. Formula: statement 1 of [`sim15-selection`](../sim15-selection/protocol.md) |
| B_e, B_l | the inflation of the earlier pool, and that of a later published estimate |

## 1. Selective publication

**The target.** The scores compare a forecast with the later estimates in the data. If those are selected, their mean is not the true mean but the true mean plus B_l. This is the value that a reference has to forecast.

### The rule of two (proved)

Apart from sampling error, a *perfect* correction, which forecasts the true mean, has the smaller mean squared error only if the earlier pool is inflated by more than twice the mean inflation of the later estimates: B_e > 2 E(B_l).

*Proof.* The perfect correction misses a later estimate by -B_l on average, and the pool by B_e - B_l. So E(B_e - B_l)² - E(B_l²) = B_e (B_e - 2 E(B_l)). With B_e > 0 this is positive exactly if B_e > 2 E(B_l). ∎

- This holds for any form of selection and any sizes of the later studies.
- It is about the squared error of the forecast mean. The pool also has sampling error, and the true mean has none. So the true mean can have the better CRPS although the ratio is below 2. With a true mean of .10, tau .10, w = .8 and 20 earlier studies the ratio is 1.0, and the true mean is still better by .0017. A correction like PET-PEESE has no such advantage: it is estimated from the same studies and has more sampling error than the pool, not less.
- A correction that removes only the share r of the inflation needs B_e > 2 E(B_l) / (2 - r), by the same algebra, and more to pay for its larger sampling error.

### Nothing changes between earlier and later studies

*Proved for tau = 0 and a true mean of 0 or more.* Let the earlier and the later studies have the same sizes and the same selection. Then on average the pool is not more inflated than the later estimates, so no downward correction brings it closer to them on average.

*Proof.* B(s) rises with s. Put r = mu/s and a = 1.96 - r. Then B(s) = (1 - w) s φ(a) / A with A = w + (1 - w) Φ(r - 1.96). The derivative of s φ(a) is φ(a) (1 - r (1.96 - r)). It is positive, because r (1.96 - r) is at most .9604. And A does not rise with s. The weights 1/s² of the pool fall with s. A mean of rising values with falling weights is at most their plain mean (Chebyshev's sum inequality). The plain mean has the expectation E(B_l). ∎ The statement is about the mean error, averaged over the sets of earlier SEs.

*Calculated for tau above 0,* where B(s) does not always rise. In 3,510 cells (true mean 0 to .6, tau 0 to .3, w 0 to .8, nine ranges of SEs) the ratio of the two inflations was .14 to 1.10. It was above 1 in 239 cells and above 2 in none (`same-filter.csv`).

*How much is there to gain?* PEESE, a real correction, had a better expected CRPS than the pool in none of 144 calculated cells. And even a forecast that knows the true mean, tau and the form of the selection gains only .001 to .006 there (20 earlier studies, w from .8 to .2; `forecasters.csv`).

### Samples grow

Later estimates are then less inflated. How many times larger must the later samples be before the true mean has the smaller bias? Calculated for a very large pool and earlier SEs of .10 to .20 (`growth-needed.csv`):

| | True mean 0 | .1 | .2 | .3 |
|---|---|---|---|---|
| tau 0, w .8 / .5 / .2 | 4.7 / 4.7 / 4.7 | 12.4 / 9.4 / 5.7 | 3.6 / 3.1 / 2.6 | 2.1 / 2.0 / 1.9 |
| tau .10, w .8 / .5 / .2 | none up to 400 | none / 110 / 14.4 | 7.1 / 5.2 / 3.7 | 2.8 / 2.6 / 2.3 |

With later samples 4 times as large, PEESE had a better expected CRPS than the pool in 17 of 144 calculated cells (`forecasters.csv`).

### Selection gets weaker, or ends

Here a correction has something to gain. Change of the expected CRPS against the pool if one in five nonsignificant results was published earlier (w = .2), tau .10, same sizes. Negative is better. Calculated with a known tau (`forecasters.csv`):

| Later | Forecast | Earlier studies | True mean 0 | .1 | .2 | .3 |
|---|---|---|---|---|---|---|
| w = .2, no change | the true mean | 20 | +.0066 | +.0144 | +.0079 | +.0013 |
| w = .5 | the true mean | 20 | -.0055 | -.0025 | -.0002 | -.0008 |
| w = .8 | the true mean | 20 | -.0095 | -.0108 | -.0057 | -.0027 |
| all published | the true mean | 20 | -.0110 | -.0143 | -.0085 | -.0038 |
| w = .2, no change | PEESE | 40 | +.0025 | +.0035 | +.0061 | +.0060 |
| w = .5 | PEESE | 40 | +.0033 | -.0007 | +.0008 | +.0033 |
| w = .8 | PEESE | 40 | +.0035 | -.0028 | -.0028 | +.0010 |
| all published | PEESE | 40 | +.0036 | -.0037 | -.0047 | -.0004 |

- From w = .2 to .8 the ratio of the inflations is 3.9 to 12, so the rule of two favors a correction.
- The gains of PEESE are smaller than those of the true mean, because it has to estimate the inflation from the sizes of few studies.
- If the later studies are not selected, the pool is worse than the true mean by .0038 to .0143. A part of this, .0019, is the sampling error of 20 studies and is there without any selection too. So selection makes the skill too high by about .002 to .012.

### Real corrections (simulated)

PET-PEESE with an estimated tau against the plain pool. "Better" and "worse" mean a difference of more than two Monte Carlo SEs.

| Later estimates | Settings | Better | Worse | Of |
|---|---|---|---|---|
| Published, selection unchanged | first work (`adjusted.csv`) | 0 | 50 | 50 |
| The same | check (`petpeese.csv`), same sizes | 0 | 36 | 36 |
| The same | check, later samples 4 times as large | 1 (by .0001) | 67 | 72 |
| All, such as registered replications | first work | 3 | 43 | 50 |
| All, such as registered replications | check | 24 | 9 | 36 |
| The same with 20 or 40 earlier studies | check | 21 | 1 | 24 |

The last three rows differ because the settings differ, and both are right for their settings. In 28 of the 50 settings of the first work all earlier studies had similar sizes (SE .05 to .15 or .10 to .20). PET-PEESE then has to guess far outside its data, and it was worse in all 28. The check used 20 to 1,000 people, true means of .05 to .2 and strong selection (w = .05 or .2).

The size of the true effect matters too. Take the 32 settings of both works with strong selection, 20 or 40 earlier studies and 20 to 1,000 people. With a true mean of .05 or .1 PET-PEESE was better in 18 of 18. With .2 or .3 it was better in 6 of 14 and worse in 3.

**So for later studies that are not selected there is no general answer.** PET-PEESE needs strong selection, a small true effect, 20 or more earlier studies and a wide range of sizes.

`adjusted.csv` also has two other corrections:

- *A selection model that knows the form of the selection.* Its estimate of the true mean forecast later published estimates worse in 48 of 50 settings. For all later estimates it was better in 26 and worse in 14. Used as a forecast of *published* estimates it was better in 35 and worse in 6. This needs the right form of the selection, which a user cannot check ([`sim15-selection`](../sim15-selection/report/RECORD.md)).
- *The pool divided by 1.39,* the factor by which meta-analyses in psychology overestimate effects according to a source of [`sim15-selection`](../sim15-selection/protocol.md). For published estimates it was worse in 45 of 50 settings, for all later estimates better in 33 and worse in 15.

### What a corrected reference does to the skill

**It lifts every commitment (calculated, `skill.csv`).** True mean .10, w = .2, tau .10, 20 earlier studies, selection unchanged: a commitment that is 1.4 times too high has a skill of -.003 against the pool and of +.011 against the true mean. A right commitment goes from -.014 to 0.

**On the same rows it cannot change the order of two commitments (proved).** Skill is the score of the reference minus the score of the commitment. In the difference of two skills the reference drops out. ∎ So no reference repairs the wrong order of two commitments that `sim15-selection` found.

This is different if two theories commit to *different* relations. `qtp_versions()` scores a theory that is silent on a relation as the reference, so the reference matters. Example (`package.csv`): theory A commits to one relation and theory B to another, and B minus A is -.0035. If the reference were worse by .01 in B's relation only, it would be +.0015.

## 2. A changed mix of samples

**How far off is the skill? (calculated, `two-kinds.csv`)** Two kinds of samples differ in their means. SE and tau are .10. There are 20 earlier and 20 later studies.

| Difference | Share of the new kind, earlier to later | Skill too high by | A commitment that is right for the new kind only: against the pool | after a split |
|---|---|---|---|---|
| .05 | .1 to .7 | -.002 | +.002 | +.003 |
| .10 | .1 to .7 | .004 | +.003 | -.001 |
| .15 | .1 to .7 | .013 | **+.006** | **-.008** |
| .20 | .1 to .7 | .025 | +.009 | -.017 |
| .15 | .4 to .4 | .009 | -.013 | -.023 |

A commitment that is right for both kinds earns .005 after the split in the first four rows. With a difference of .15 the pool can turn the sign of the skill (row 3). The skill is also too high when the mix does not change (last row). *Simulated* with an estimated tau and unequal SEs, the skill of row 3 was too high by .013 (`simulated.csv`).

**A split is a meta-regression (proved).** Let a relation have one categorical moderator and let the same tau be used. Then the reference of the split relations is the forecast of a weighted regression with one mean per level, with the same SE.

*Proof.* With one indicator per level, every study has exactly one 1. The equations of the regression then fall apart into one for each level. Its solution is the weighted mean of that level, and the variance is 1 over the sum of its weights. An intercept with contrasts describes the same means. ∎ `tests/testthat/test-rival-forecast.R` checks this with the package. With the default, each part of a split relation estimates its own tau from fewer rows. With fewer than 10 rows, supply `tau`.

**When does a split pay? (calculated, `break-even.csv`)** It costs precision, because each kind is forecast from fewer studies. With equal SEs the kinds must differ by more than

| Earlier studies | a tenth of them new | half of them new |
|---|---|---|
| 10 | .60 to .61 | .48 to .49 |
| 20 | .48 to .50 | .38 |
| 40 | .38 to .40 | .29 |

times √(s² + tau²), the SD of one estimate. This SD is .141 if both are .10. (Half or 70% of the later studies are new.) In these units the value is the same for every SE and tau, because the whole problem scales with this SD. In units of tau alone it is not: .5 to 2.1 tau for SEs and tau of .05 to .20 (`numbers.csv`).

**What a regression adds (calculated, `continuous.csv`).** With a continuous moderator, a slope of .10 per SD and 20 earlier studies, a split at the median is worse than the regression by .0065, and the pool by .0156. With a slope of .05 these are .0016 and .0027. So for a strong continuous moderator a regression is worth its effort. Which moderators to use, and in what form, is for the user to decide.

## 3. A rival of your own

`?qtp_compare`, section "A rival of your own", explains both routes. The tests of the package check that `qtp_compare()` and `qtp_versions()` give the same gain and SE, and so the same p-value, and that the running meta-analysis entered as a rival gives back the skill of the fit.

**The gain over any rival rewards an honest commitment (proved).** The score of the rival does not depend on what the commitment states. So the expected gain is highest when the commitment states the true distribution, also if the rival is bad or has seen later data. A bad rival only shifts the level. ∎ This needs a tau that does not depend on the commitment, as in `qtp()`.

**Does the paired test keep its level? (simulated)** The rival was fitted again for every row, and the commitment was off by just so much that both forecasts were equally good. How often did the test at .05 reject?

| Setting | CRPS, clustered by source | CRPS, by relation | Log score, by source | Log score, by relation |
|---|---|---|---|---|
| Known tau, equal SEs, 24 settings (`level-known-tau.csv`) | .030 to .051 | | | |
| Estimated or known tau, independent relations (`level.csv`) | .028 to .058 | .042 to .068 | .022 to .072 | .045 to .110 |
| The same 8 relations in every source (`level.csv`) | .055 to .065 | .30 to .36 | .061 to .090 | .29 to .37 |

So use the CRPS, clustered by source. Clustering by relation fails when the relations share their sources.

This holds for two *fixed* commitments as well (`shared-sources.csv`; one value .05 too high and one .05 too low in every relation, known tau):

| Correlation of the errors within a source | By source | By relation: 4 relations | 8 | 16 |
|---|---|---|---|---|
| 0 | .047 to .052 | .050 | .051 to .052 | .051 to .053 |
| .2 | .050 to .053 | .106 to .115 | .207 to .210 | .345 to .346 |
| .5 | .052 to .055 | .243 to .245 | .438 to .446 | .586 to .611 |

If each commitment is too high in half of the relations and too low in the others, clustering by relation rejects too rarely instead (.021 to .025 with a correlation of .5).

The rates of the first table do not hold for two fixed forecasts that state different SDs. There the CRPS test clustered by source rejected in up to .26 ([`stated-uncertainty`](../stated-uncertainty/README.md)).

**Three mistakes.** In one simulated record (`package.csv`), a rival fitted to all years, later ones too, moved the gain of the commitment from -.0049 to -.0091. If the rival's rows in `qtp_versions()` are dated one year before each estimate, instead of at the year of the commitment, 4 rows are scored instead of 40. And if the commitment came from the data, the rival's rows need `anchor_type = "theory_derived"`. Otherwise `qtp()` adds a share of tau² to the SD of the rival, and the two routes differ (the tests of the package check this).

**The help example** has a skill of +.012 against the running meta-analysis, and a gain of -.002 (SE .004) over the regression. Its seed is typical: over the seeds 1 to 200 the means are +.011 and -.002.

**Why no argument for a supplied reference.** It would give nothing that the two routes do not give. And it would not fit the rest of the package: `qtp_progress()` draws new estimates and calculates the reference from them, which is impossible for a forecast that comes from outside, and the printed texts call the reference a running meta-analysis.

## 4. What the independent check changed

| First work | After the check |
|---|---|
| The rule of two without the words "apart from sampling error" | The condition is needed: see the example with a ratio of 1.0 |
| "A corrected reference misses later estimates by more" | Only if selection stays as strong. The cases in which it gets weaker were added |
| "If later studies are not selected, PET-PEESE was worse in 43 of 50 settings, and no method helps reliably" | The count holds for those settings only. In the settings of the check it was better in 24 of 36. The true effect matters as well |
| Against the true mean the skill is too high by .004 to .014 | .0019 of this is sampling error and not selection |
| No reference can change the order of two commitments | Only on the same rows |
| A split pays from half to three quarters of tau | True only if the SE equals tau. The rule is now in SDs of one estimate |
| The paired test rejects in 3% to 5% | Extended to an estimated tau, unequal SEs and shared sources, and limited to the CRPS |
| A rival entered as a theory version always gives the numbers of `qtp_compare()` | Only with `anchor_type = "theory_derived"` in its rows |

It confirmed the other proofs, and the other calculations that it repeated.

## Limits

- One form of selection: one step at p = .05 in the expected direction. The rule of two and the proofs about the skill hold for every form. The calculations and simulations do not.
- RoBMA, p-uniform* and limit meta-analysis were not run.
- PET-PEESE was simulated for unchanged and for ended selection, not for selection that gets weaker. That case was calculated for PEESE with a known tau.
- The effects are normal.
- How often moderators in practice are as strong as in part 2 was not studied.

## Literature

- Li, Tan, Margoni, Frank and Mathur (2026), *Forecasting replication study results from meta-analyses*, [arXiv:2611.10943](https://arxiv.org/abs/2611.10943), a preprint. By its abstract, a correction for publication bias improved the calibration of prediction intervals for replications, more so with stronger bias, and the authors recommend it as the default there. This fits part 1: replications are not selected by their results. They correct with a method that weights studies, and not with PET-PEESE.
- The Cochrane Handbook, [section 10.11.4](https://www.cochrane.org/authors/handbooks-and-manuals/handbook/current/chapter-10), advises against meta-regression with fewer than ten studies.

We found no study that asks how well a corrected estimate forecasts later *published* estimates. We did not search systematically.

## Files

Run each script from the top folder of the repository, for example

```sh
Rscript --vanilla studies/rivals/target.R [output folder]
```

Only `package.R` needs the package and pkgload. Times are for a busy laptop.

| Script | Kind | Writes | Time |
|---|---|---|---|
| `target.R` | calculated | `same-filter.csv`, `growth-needed.csv`, `forecasters.csv`, `skill.csv` | 4 minutes |
| `adjusted.R` | simulated | `adjusted.csv` | 11 minutes |
| `petpeese.R` | simulated, the check | `petpeese.csv` | 7 minutes |
| `moderator.R` | calculated, part 5 simulated | `two-kinds.csv`, `break-even.csv`, `continuous.csv`, `numbers.csv`, `simulated.csv` | under a minute |
| `level.R` | simulated, part 2 by the check | `level-known-tau.csv`, `level.csv` | 13 minutes |
| `shared-sources.R` | simulated, the check | `shared-sources.csv` | seconds |
| `package.R` | runs the package | `package.csv` | under a minute |
