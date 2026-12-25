# sim14: do the package's scores find more than simpler methods?

Written on 2026-12-24 and 25, before the full run of `run.R`. The rules below are fixed by the commit that adds this file. Small pilots with other seeds had been seen, and two reviews changed the design (last section but one).

## Question

A commitment is a number that later studies test. A reader can analyze the errors of these studies with standard tools: a meta-analysis, a meta-regression, a count of hits. Why use the CRPS, the log score and the skill against a running meta-analysis? This study asks which method finds

1. a biased commitment,
2. a commitment that is right but states too little or too much uncertainty (a: about the spread of the true effects, b: about the commitments themselves),
3. an improvement by a revision (a: of the value, b: of the stated spread),
4. a drift of the true effect,
5. nothing, when nothing is wrong and nothing changed (error rate),
6. the better of two programs that differ in accuracy, and also in effect size, heterogeneity, study size and number of studies.

If a meta-analysis of the errors does the job, the record must say so.

## Two classifications of the methods

**The side, used for the verdict.** A method is on the side "scores" only if it calculates the CRPS, the log score or a skill from the studies as they were reported. Every other method is on the side "simple", in every question. So the chi-square test of the sum of squared standardized errors (Cochran's Q around the commitment), the mean z², the hit counts and the test of the PIT values are simple methods.

**Identity rule.** If a score test is proved to be the same test as a simple test, it is entered on both sides. If such a test is the best score, the verdict can only be `equal` or `simple`. Four score tests are of this kind (results 3 and 5): `log_sum` is `z2`, `joint_log` is `joint_z2`, `log_mean` is `z2_mean`, and `compare_log` is `mid_t`. In question 6, `excess_log` ranks programs exactly as `z2` does. Gate 5 checks these identities in every simulated program.

The side is a rule about names. With normal distributions, any two-sided z or chi-square test can also be written as a test of a log score once the data are pooled: the log score of a pooled error depends only on its squared z. We do not count this as a score, because the pooling is the meta-analysis itself. If it counted, questions 1 (one relation) and 2b would be `equal` by the identity rule.

**What the package prints now, reported and never used for the verdict.**

| Method | Printed now? |
|---|---|
| `skill_crps`, `skill_log` | Yes: mean and SE |
| `compare_crps`, `compare_log` (= `mid_t`) | Yes: `qtp_versions()` with a p-value, `qtp_compare()` with mean and SE |
| `hits95`, `hits50`, `coverage` | Yes: `coverage_95` in the summary. `qtp_check()` tests hits for each relation: `coverage_wide` is the test of the 50% hits, `coverage_narrow` a joint test of the 50% and 95% hits. `coverage` here is both, as the package runs them |
| `pit`, `pit_commitment` | Yes, in `qtp_check()`, as a note |
| `trend` | Yes, in `qtp_check()`, for each relation: a regression of the estimates on time. The joint test over relations (`signed_time`) is not printed |
| Mean absolute error, CRPS, log score, TQ | Yes, without a test |
| `z2`, `z2_mean` | The statistic (mean z²), but no test |
| `log_sum`, `log_mean`, `crps_sum`, `crps_mean` | The means of the log score and the CRPS, but not their expected values and no test |
| `q_test` | `qtp_check()` gives the Q-profile interval of τ for each relation. It compares the interval with the estimated τ, not with a stated one |
| `pooled` | Yes, without a test: the table `founder` of `qtp_check()` has the pooled later mean of each relation (`later_mean`), the commitment minus this mean (`dev`) and `dev_z`, which divides it by a predictive SD that contains τ. The single errors are in `signed_error` of `qtp()` |
| `founder_deviation` | Yes: the finding of `qtp_check()` if \|`dev_z`\| is above 2 |
| `excess_crps`, `excess_log` | For pairs of reviews in `qtp_progress()`, not in `qtp()` |
| All others: `pooled_u`, `joint_z2`, `midpoint`, `q_rev`, `q_mid`, `mid_abs`, `log_lr`, `constant`, the slopes of absolute errors and of scores, Meehl's index | No |

## Methods

y is a later estimate with SE s, δ the commitment, e = y - δ its error, τ the SD of the true effects, σ² = s² + τ² (plus the square of the commitment's own SD, if it states one), z = e/σ. All tests are two-sided at .05. A claim counts only in the right direction. `pooled`, `signed_time`, `pit` and `trend` have no direction here, so each of their rejections counts.

**Simple methods.** Those for revisions are described with question 3.

| Name | Form used here (its best form) |
|---|---|
| `pooled` | Pooled later error: random effects, REML (Viechtbauer, 2005), test of Knapp and Hartung (2003); several relations: joint F test |
| `founder_deviation` | The package's own check of the pooled error, on all studies: a finding if one relation has \|commitment - pooled later mean\| above 2·√(τ² + the variance of the mean). It asks whether the commitment looks like one more true effect of the field, and not whether it equals the mean. So it has little power for a bias when τ is large, whatever the number of studies. It is not adjusted for the number of relations |
| `signed_time`, `trend` | Meta-regression of the signed error on time, a slope for each relation and a joint F test; `trend` as in the package |
| `abs_time`, `absz_time`, `sq_time` | One slope on time of \|e\|, of \|z\|, and of e² - σ² with weights 1/σ⁴ (its mean is b² whatever σ is) |
| `hits95`, `hits50`, `coverage` | Exact binomial tests of the hit rates of the 95% and 50% prediction intervals, and the package's own coverage checks |
| `z2` | Chi-square test of Σz² |
| `q_test` | Test of the stated τ: generalized Q statistic, the weighted sum of squares around the fitted mean of each relation, chi-square with n minus the number of relations degrees of freedom, two-sided. A stated τ is rejected exactly if it lies outside the Q-profile interval (Viechtbauer, 2007) |
| `pit` | Anderson-Darling test of the PIT values |
| `constant` | t test, is the absolute error larger than that of the constant .20? (Mean correlation in social psychology: .21; Richard et al., 2003) |
| `meehl_time` | Slope on time of Meehl's (1990, pp. 128-130) index |
| HQ and TQ | t test of the mean HQ, its slope on time, and the reading "TQ never falls". Reported; they count for neither side |

**Scores.** `skill_crps` and `skill_log`: does the 95% interval of the mean skill, clustered by source, lie below 0? `log_sum`: the sum of the log scores against its expected value. `crps_sum`: the sum of CRPS/σ against its exact null distribution, which depends only on n. It is calculated by convolution for each n, not approximated. `compare_crps` and `compare_log`: paired t test of two commitments, clustered by source. `log_lr`: likelihood ratio test (result 9). `crps_time`, `excess_time`, `skill_time`: slopes on time of the CRPS, of the CRPS minus its expected value σ/√π, and of the skill. τ is the package's default (DerSimonian-Laird, per relation), except where a commitment states its own spread. `trend` and `founder_deviation` use the same τ here. `qtp_check()` uses the estimate of Paule and Mandel for them unless `aux_tau = "DL"` is set; with equal SEs the two are the same.

**Meehl's index** is Ci = (1 - D/S)(1 - I/S), averaged over studies. I is the width of the predicted range and D the distance of the result from its edge. S, the *Spielraum*, is the range of values that are plausible beforehand, as in the package's README. We use S = 2, the full range of a correlation, because simulated programs give no reason for a narrower one. No comparison here depends on S: for point predictions the index is 1 - |e|/S, so the order of programs and the test of its slope are the same for every S. By design the index gives credit for a narrow prediction, because a narrow prediction is a risky one. It gives this credit whether or not the narrowness is warranted (result 7).

## What is known without a simulation

**1. No unbiased test at the same level, and so no such test based on a score, beats the pooled test for a bias or the regression for a linear drift.** Take one relation, and let τ be known and the errors normal. The weighted mean of e is then sufficient for a constant bias, and its z test is the uniformly most powerful unbiased test. For a linear drift the same holds for the test of the slope (Lehmann & Romano, 2005, ch. 4).

**2. Methods that use only y, s, δ and time, and never compare their own τ with the stated one, cannot see a wrong stated uncertainty.** The stated uncertainty does not enter them, so they reject equally often whatever it is. This holds for `pooled`, the regressions of raw errors, `constant` and HQ. It does not hold for a meta-analysis as such: `q_test` compares the stated τ with the data.

**3. For a wrong stated spread, the test of Σz² is the best one, and the log score is the same test.** If the mean is right and every z has variance r², Σz² is sufficient for r, and its one-sided test is uniformly most powerful. The sum of log scores minus its expected value is -(Σz² - n)/2. The same algebra holds for the joint log score of studies that share an error (`joint_log`) and for the mean (`log_mean`). `q_test` has fewer degrees of freedom and so a little less power, but it stays right when the commitment is biased.

**4. A 95% hit rate cannot show too much uncertainty with fewer than 72 studies.** Even if all n studies are hits, the exact test needs .95ⁿ ≤ .025.

**5. The paired log score test compares the later results with a middle between A and B.** The gain of B over A in one study is log(σA/σB) + (zA² - zB²)/2.

- *Same spread, different values:* it is (B - A)(y - (A + B)/2)/σ². If σ is equal in all studies, its t test is the t test of the later mean against the midpoint of A and B.
- *Same value, different spreads:* it is (1/σA² - 1/σB²)(e² - m)/2, with m = log(σA²/σB²)/(1/σB² - 1/σA²), a number between the two variances. Its t test asks whether the squared errors are nearer to what A or to what B expects.

`mid_t` is this t test, written with the errors and the middles only. When σ differs between studies, the weights shown above apply. We enter it as a simple method in 3a and 3b, so that the identity rule is the same everywhere. The middle in 3b is less natural than the midpoint in 3a. The difference of two HQ values without Wald's criterion gives the same test in 3a, with s² for σ².

**6. HQ and the comparison with a constant mix accuracy with effect size.** With θ the true mean and b = θ - δ, the expected scaled log likelihood ratio of HQ is θ²/2 - b²/2. The gain in squared error over a constant c is (θ - c)² - b².

**7. Meehl's index falls when a theory states more uncertainty.** If a theory widens its range by h on each side, the index falls whenever the mean distance D is below S/2.
Proof: the derivative of (1 - 2h/S)(1 - E D/S) is at most (2 E D/S - 1)/S. The largest mean distance of a program here is .20 (question 6), so this holds for every S above .40. So the index cannot judge question 2, and it has no reference value for question 1.

**8. The noise in the scores.** The expected CRPS is close to σ/√π + b²/(2√π σ), and the expected z² is 1 + b²/σ². So the CRPS mixes b with the noise of the field, and the slope of |e| or CRPS on time is not 0 when later studies are larger. The mean of e estimates b whatever σ is, and so does e² - σ² for b².

**9. What the log score is best for.** Let A and B state complete predictive distributions for the same later studies. The sum of the differences of their log scores is the log likelihood ratio of A and B. So by the lemma of Neyman and Pearson (Lehmann & Romano, 2005, ch. 3), no test of the same size has more power for "A is true" against "B is true". The CRPS does not have this property.

This is about one decision only. Its limits:

- One of the two must be true, with its value and its spread. In the condition `lateral` neither is true: A and B miss by the same amount on opposite sides. A test with the null "A is true" then rejects A, rightly, but B is no better than A. The calculated rate is .460 to 1.000 (table below).
- For this reason the package compares two commitments by a t test of the mean gain, whose null is "no gain". This costs power. With 20 later studies and τ = .15, a revision from an error of .10 to 0 is found in .239 by the t test and in .749 by the likelihood ratio test.
- The best test need not be calculated from scores. In 3a it is the one-sided z test of the pooled error of A towards B, for any SEs. In 3b it is the one-sided chi-square test of Σz² of A if σ is equal in all studies. Any method can be applied to the same data.

`log_lr` is this test, at .025 because it is one-sided. It is entered as a score in question 3, and rule 1 judges it. In 3a it is also a simple test for any SEs: B - A is constant, so the sum depends on the data only through Σe/σ², and the test is the one-sided z test of the precision-weighted pooled error of A. By the identity rule it would belong to both sides there. It is listed once, as a score, because we do not expect it to qualify.

**10. "A is rejected and B is not" does not mean that B is better.** The difference between a significant and a nonsignificant result is not itself tested (Gelman & Stern, 2006). `q_rev`, `hits50_rev` and `hits95_rev` have this form. In `lateral` both commitments state the same spread, so `q_rev` can make no claim there, and this condition cannot show the error. The condition `swap` can: A states half the true τ and B 2.1 times the true τ. With SEs of .08, B is then farther from the truth than A by the expected log score, by the expected CRPS and by the ratio of the SDs. So "B improved on A" is wrong by each of the three.

Why 2.1 and not 2, the factor of all other conditions: with twice the true τ the three criteria do not agree when τ = .15. The expected log score then calls B slightly better (its distance from the truth is .252 for B and .263 for A), while the CRPS and the ratio of the SDs call it worse. 2.1 is the first round value at which all three agree. The distances by the log score are:

| τ | A, half | B, twice | B, 2.1 times |
|---|---|---|---|
| .05 | .015 | .077 | .091 |
| .15 | .263 | .252 | .285 |

So the margin is small with τ = .15 and large with τ = .05. That `q_rev` fails in `swap` does not depend on the small margin: with τ = .05 its calculated rate is .090, .132 and .111 (10, 20 and 60 later studies), all above the limit of rule 1.

## Calculations with a known τ

One relation, SEs .08, except where a table says more. `~`: normal approximation, or 20,000 draws for t tests (SE at most .004). All values are in `exact-detect.csv`, `exact-uncertainty.csv`, `exact-revision.csv` and `exact-ranking.csv`.

**Bias .10, or a drift from 0 to .20 (questions 1 and 4):**

| τ | Studies | Bias: pooled | z² (= log score) | CRPS sum | 95% hits | Drift: signed slope | slope of \|e\| ~ | slope of CRPS ~ | pooled |
|---|---|---|---|---|---|---|---|---|---|
| .05 | 10 | .918 | .493 | .510 | .278 | .486 | .352 | .330 | .918 |
| .05 | 20 | .997 | .756 | .772 | .522 | .780 | .610 | .577 | .997 |
| .05 | 40 | 1.000 | .955 | .961 | .777 | .972 | .887 | .862 | 1.000 |
| .15 | 10 | .460 | .126 | .127 | .055 | .188 | .099 | .099 | .460 |
| .15 | 20 | .749 | .184 | .187 | .101 | .329 | .149 | .149 | .749 |
| .15 | 40 | .961 | .300 | .304 | .149 | .574 | .252 | .252 | .961 |

The pooled test finds that a drifting commitment is wrong sooner than the slope does, but it cannot tell drift from bias. The package's check `founder_deviation` finds the bias of .10 with τ = .05 in .291, .343 and .385 (10, 20 and 40 studies) and in .984 with 12 relations; with τ = .15 in .000 everywhere. Without a bias it has at most .001 if τ is known. If τ is estimated as 0 for a relation, its limit is the usual one of a 5% test. So with 12 relations we expect it to find something by chance too often, and not to qualify.

**A right mean with half or twice the true SD of the effects (question 2a):**

| τ | Studies | Half: z² (= log score) | Q test | CRPS sum | 95% hits | 50% hits | Twice: z² (= log score) | Q test | CRPS sum | 95% hits | 50% hits |
|---|---|---|---|---|---|---|---|---|---|---|---|
| .05 | 20 | .142 | .138 | .138 | .075 | .061 | .391 | .370 | .389 | .000 | .218 |
| .05 | 40 | .215 | .211 | .209 | .104 | .077 | .730 | .717 | .726 | .000 | .390 |
| .15 | 20 | .819 | .803 | .808 | .615 | .287 | .957 | .944 | .955 | .000 | .742 |
| .15 | 40 | .973 | .970 | .969 | .860 | .513 | 1.000 | 1.000 | 1.000 | .000 | .961 |
| Mean of 8 cells, 10 to 120 studies | | .539 | .526 | .533 | .414 | .270 | .736 | .719 | .735 | .220 | .569 |

Over both directions: z² .637, CRPS sum .634, Q test .623, 50% hits .420, the package's coverage checks .416, 95% hits .317.

**12 commitments that miss with an SD of .10 (question 2b), 10 studies each:**

| τ | Stated SD | `pooled_u` | `joint_z2` (= `joint_log`) | `z2_mean` ~ (= `log_mean`) | `crps_mean` ~ |
|---|---|---|---|---|---|
| .05 | .05 | .840 | .373 | .252 | .290 |
| .05 | .10 (right, both directions) | .050 | .050 | .116 | .102 |
| .05 | .20 | .832 | .090 | .979 | .972 |
| .15 | .05 | .638 | .202 | .115 | .134 |
| .15 | .10 (right, both directions) | .050 | .050 | .077 | .067 |
| .15 | .20 | .739 | .086 | .936 | .924 |

**Revision of the value (question 3a): how often is B called better?** A misses by .10, B by 0 (`improve`) or by .10 to the other side (`lateral`):

| τ | Later studies | `improve`: `log_lr` | `midpoint` (z test) | t test of the log score ~ (= `mid_t`) | t test of the CRPS ~ | `lateral`: `log_lr` | t test of the log score ~ |
|---|---|---|---|---|---|---|---|
| .05 | 10 | .918 | .388 | .317 | .329 | .918 | .024 |
| .05 | 20 | .997 | .659 | .609 | .602 | .997 | .026 |
| .05 | 60 in 12 relations | 1.000 | .984 | .981 | .977 | 1.000 | .026 |
| .15 | 10 | .460 | .152 | .130 | .137 | .460 | .024 |
| .15 | 20 | .749 | .260 | .239 | .238 | .749 | .026 |
| .15 | 60 in 12 relations | .995 | .625 | .609 | .593 | .995 | .026 |

**Revision of the spread (question 3b): how often is B called better?**

| τ | Later studies | A states | B states | `q_rev` | `hits50_rev` | `hits95_rev` | `q_mid` | `mid_abs` ~ | t test of the log score ~ (= `mid_t`) | t test of the CRPS ~ | `log_lr` |
|---|---|---|---|---|---|---|---|---|---|---|---|
| .05 | 10 | twice | right | .139 | .066 | .000 | .068 | .164 | .291 | .161 | .183 |
| .05 | 10 | half | right | .066 | .012 | .031 | .050 | .017 | .004 | .020 | .095 |
| .05 | 10 | right | half | .014 | .006 | .000 | .017 | .038 | .096 | .040 | .025 |
| .05 | 10 | half | 2.1 times | .090 | .022 | .042 | .005 | .002 | .001 | .002 | .095 |
| .15 | 10 | twice | right | .538 | .313 | .000 | .160 | .388 | .482 | .353 | .629 |
| .15 | 10 | half | right | .518 | .090 | .329 | .198 | .051 | .025 | .065 | .578 |
| .15 | 10 | right | half | .024 | .010 | .000 | .005 | .014 | .029 | .013 | .025 |
| .15 | 10 | half | 2.1 times | .361 | .081 | .341 | .005 | .001 | .002 | .001 | .578 |
| .15 | 20 | twice | right | .919 | .715 | .000 | .361 | .623 | .617 | .551 | .957 |
| .15 | 20 | half | right | .778 | .266 | .599 | .326 | .121 | .097 | .142 | .819 |
| .15 | 20 | right | half | .025 | .020 | .000 | .002 | .004 | .006 | .003 | .025 |
| .15 | 20 | half | 2.1 times | .027 | .091 | .615 | .003 | .000 | .002 | .000 | .819 |
| Mean of the 12 cells in which B is right | | | | .527 | .319 | .172 | .261 | .292 | .320 | .281 | .581 |

In the rows "right, half" and "half, 2.1 times" the claim is wrong. Three things follow.

- `q_rev` finds a right revision most often, but where B is no better it calls B better in up to .361.
- The t test of the log score calls the narrower commitment better in .096 of cases when the wider one is right (τ = .05, 10 later studies), instead of .025. Squared errors are skewed, and this matters with few studies. With 20 studies the rate is .058, with 60 it is .018. Its high rate for "twice" with few studies comes from the same skewness. The t test of the CRPS has .040, .024 and .009.
- No method here has both the power of `q_rev` and a small error rate in all conditions.

**Claims of a change over time when nothing changes, but SEs fall from about .14 to .04** (τ = .05, `~`):

| Studies | \|e\| | CRPS | CRPS - σ/√π with a constant bias of .10 | HQ | \|z\| with a constant bias of .10 | e² - σ², with or without a bias |
|---|---|---|---|---|---|---|
| 10 | .156 | .169 | .061 | .800 | .105 | .050 |
| 20 | .266 | .291 | .072 | .977 | .162 | .050 |
| 40 | .471 | .514 | .094 | 1.000 | .278 | .050 |
| 12 relations of 10 | .903 | .931 | .183 | 1.000 | .655 | .050 |

Without a bias, the slopes of |z| and of CRPS - σ/√π claim a change in .050.

**Ranking (question 6).** In the 51 pairs of programs below, the expected values put the better program first in: pooled error 51, CRPS minus its expected value 51, CRPS skill 49, log score, z² (= log score minus its expected value) and hit rate 47 each, log skill 45, CRPS 43, absolute error and Meehl's index 39, gain over the constant 27, HQ and TQ 24.

## What is left to simulate

Estimated τ, few studies, unequal precision and shared sources. Estimates are normal. 10,000 programs per cell, 417 cells, and 48 cells with a known τ for gate 2.

- **Layouts:** one relation with 5, 10, 20 or 40 studies, or 12 relations of 10. τ = .05, .15. The commitment is .30, or .15 to .45 over the 12 relations.
- **SEs:** `equal` (.08), `unequal` (uniform from .03 to .15), `growing` (about .14 falling to .04).
- **Shared sources:** two studies per source, true effects correlated .5 (20 or 40 studies, or the 12 relations; equal SEs). Regressions then use the mean of each source, tests that count, square or add scores use one study per source, and t tests are clustered. `trend` and `coverage` run as in the package, on all studies.
- **Direction:** errors point up in half of the relations and down in the others, or at random for one relation.
- **Questions 1, 4, 5:** `null`; `bias` .10; `drift` 0 to .20; `through` -.10 to .10, so that the mean error is 0. In `through` the absolute error falls and rises again. With equal SEs the slope of |e|, |z|, e², Meehl's index and the CRPS is then 0 by symmetry, and these methods find `through` in .05, as often as nothing. This is settled by the design. So the results of `drift` and `through` are also given separately.
- **Question 2a:** the commitment states half, all or twice the true τ. No shared sources. `pooled` cannot see the difference by construction.
- **Question 2b:** 12 commitments miss with an SD of .10 and state .05, .10 or .20. Simple methods: `pooled_u`, the chi-square test of the 12 pooled errors against the stated SDs; `joint_z2`, the same for all studies of a relation with the error that they share; `z2_mean`, the t test of mean z² against 1, clustered by relation; the hit rate, tested both ways; and `pit_commitment`, the package's own PIT check for a shared error, at .05 on all studies. Scores: `joint_log`, `log_mean`, and `crps_mean`, the t test of the mean of CRPS/σ against 1/√π, clustered by relation.
  The package simulates the null of `pit_commitment` anew for each program. Here it is simulated once, 10,000 programs at each of 11 values of the share of the predictive variance that the commitment has, and the limit is interpolated between them. In a test with 240 programs this gave the package's own decision in 239. The coverage checks are left out of 2b, because their null must be integrated anew for each program.
- **Question 3a:** commitment A holds in the first half, B in the second. Errors of A and B: `improve` .10 and 0; `partly` .10 and .05; `lateral` .10 and -.10, which is no improvement. Both state the default τ. `midpoint` is the pooled test of the later studies against the midpoint of A and B. `abs_gain`, `hits_gain` and `hq_gain` compare A and B on the same later studies. The time methods compare the commitment in force before and after.
- **Question 3b:** both values are right, and each commitment states its own τ. B states the right one, A twice (`wide`) or half (`narrow`). The verdict uses the mean of both directions, as in 2a. `none`, in which A states no spread, is reported only. `swap` is defined in result 10; it has equal SEs and no shared sources.
  Simple methods that use the stated spreads: `q_rev`, the Q test of the later studies rejects A's τ and does not reject B's; `hits50_rev` and `hits95_rev`, the same with the hit tests; `q_mid`, the Q test against the geometric mean of both variances; `mid_t`; and `mid_abs`, the t test of |e| against the middle between the mean absolute errors that A and B expect.
  Cannot see the difference by construction: `abs_gain`, `abs_time`, `sq_time`, HQ and TQ. `hits_gain` cannot see it in `wide`, where every hit of B is a hit of A. `absz_time` makes the opposite claim there. All of them stay in the table.
- **Question 6:** two programs of 6 relations. Simple measures: the mean absolute pooled error, its square without noise, the mean absolute error (the same order as Meehl's index), the hit rate, z² and the gain over the constant. Scores: CRPS, log score, both skills, and the CRPS and the log score minus their expected values. True errors 0 and .10, .05 and .10, or .05 and .15. The better program has the high or the low value of effect size (.15, .45), τ (.05, .15), SE (.05, .12) and number of studies per relation (10, 40), in all 16 combinations, plus one pair with equal middle values. So each factor helps the better program as often as it hurts. "Better" means a smaller true error.

**The word "better" in question 6.** This definition is what the pooled error estimates, so it suits the simple method. Another definition is that the stated distribution was closer to the results. For two commitments *on the same studies*, a proper score is right about this by its definition (Gneiting & Raftery, 2007), and nothing has to be tested. For two programs with *different* studies this is false, because the expected score also contains the noise of the field. Example with values of question 6: program 1 states its distribution perfectly (error 0, SE .12, τ .15), program 2 misses by .05 (SE .05, τ .05). The expected CRPS is .108 against .050 (lower is better), and the expected log score .231 against .980 (higher is better). Both scores prefer the wrong program.

Between programs, only the divergence has the property: the expected score minus the expected score of the *true* distribution. For the CRPS it is 0 for program 1 and .010 for program 2. `excess_crps` and `excess_log` subtract the expected score of the *stated* distribution. This is the divergence only if the stated spread is right, as it is in question 6 apart from the error of the estimated τ.

## What we expect

This follows from the proofs and tables above, so it holds for a known τ and mostly for equal SEs.

**In most questions this is no open contest.** The verdict `scores` is excluded, or nearly excluded, before the run:

- Questions 1 and 4: result 1 proves that no unbiased test beats the simple one when τ is known.
- Question 2a: the best score test is the chi-square test (result 3), and the only other strong one has .634 against .637.
- Question 3a: the log score comparison is the t test against the midpoint (result 5).
- Question 6: "better" is defined by what the pooled error estimates.

There the simulation only checks whether this still holds with an estimated τ, few studies and shared sources. Questions 2b and 3b are the only ones in which a score could have won by the calculations, and 3b is the only one in which a score is close.

| Question | Expected | Why | Best method printed now? |
|---|---|---|---|
| 1 bias | `simple` (`pooled`) | result 1; mean calculated power for 10 or more studies .885, best score (`crps_sum`) .567 with equal SEs; .878 and .551 with growing SEs | yes, but without a test |
| 2a stated spread | `equal` (`z2` = `log_sum`) | result 3 and the identity rule; `crps_sum` .634 against .637. `q_test` is .014 behind | the statistics, not the tests |
| 2b stated uncertainty of commitments | `simple` (`pooled_u`) | mean calculated power .762, `joint_log` .188. `log_mean` (.571) and `crps_mean` (.580) have calculated error rates of .116 and .102, above the limit of rule 1 | no |
| 3a revision of the value | `equal` (`midpoint` or `mid_t` against `compare_log` or `compare_crps`) | result 5; mean calculated power: `midpoint` .620 (z test), `mid_t` = `compare_log` .585, `compare_crps` .584. The difference of .036 is not far from the limit of .05. `log_lr` does not qualify (result 9) | the comparisons yes, `midpoint` no |
| 3b revision of the spread | `equal` (`mid_abs` and `compare_crps`) | calculated power .292 and .281. `q_rev`, the hit tests and `log_lr` do not qualify because of `swap`; `compare_log` = `mid_t` does not because of its wrong claims with 10 later studies | `compare_crps` yes, `mid_abs` no |
| 4 drift | `simple` (`signed_time`) | result 1. Equal SEs: mean calculated power .625, best score slope .267; in `drift` alone .625 against .484, in `through` alone .625 against .050. Growing SEs: .595 against .303 (`excess_time`); in `drift` alone .595 against .544, in `through` alone .595 against .062. We expect no slope of a score to qualify, because they claim a change in up to .931 (CRPS) and .183 (CRPS - σ/√π) when only the SEs change. The output then gives the gap to the best of them, which is no part of the verdict | in part (`trend`, per relation) |
| 6 ranking | `equal` (`pooled` and `excess_crps`) | both 51 of 51; the best score that `qtp()` prints, the CRPS skill, 49 | `pooled` yes; `excess_crps` for pairs of reviews only |

So we expect no question in which a score is ahead. In 3b the result depends on the condition `swap`: without it, `q_rev` would be ahead by .25 and the verdict `simple`. The result also depends on `mid_abs`. With an estimated τ, a trial with 2,000 programs in each of the 48 cells gave `mid_abs` .285, `compare_crps` .280 and `q_mid` .232. So without `mid_abs` the score would be ahead by about .048, at the limit of .05, and chance would decide between `equal` and `scores`. The output gives the verdict without `swap`, without `mid_abs` and without both; the verdict is the one with both.

One more reason for the small gap in 3b: with shared sources the Q tests and the hit tests use one study per source, so half of the studies, and the t tests use all. In these cells `q_mid` had .114 and `compare_crps` .237, in the other cells .272 and .294.

## Rules

1. **Qualified.** A method qualifies for a question if its error rate is not above .075 (rate minus two Monte Carlo SEs) in any of these cells: question 1 `null`; 2 the right statement; 3a `lateral`; 3b `lateral` and `swap`; 4 `null` and `bias`. In `swap` only the claim that B is better is an error. In questions 2 and 3, a claim in the wrong direction is also an error in the cells with something to find (for example "A is better" when B is right). For methods that compare with a reference (`constant`, skill, mean HQ), "better than the reference" is no error. In question 6 a method qualifies if it is not below .5 (rate plus two Monte Carlo SEs) in any pair.
2. **Verdict.** For each question, take the qualified method with the highest mean power on each side (question 6: the highest mean share of right rankings). `simple` if the simple method is ahead by .05 or more, `scores` if the score is, otherwise `equal`. If only one side has a qualified method, that side wins. If neither has one, the verdict is `none`. The identity rule needs no extra step: a test on both sides cannot be ahead of itself.
3. **Question 5** has no winner. The record lists every method with its mean and largest error rate.
4. The record says for each verdict whether the best methods are printed by the package now.

Cells with 5 studies are reported only.

Conventions, without a further warrant: the level .05, the limit .075 (as in sim12 and sim13), the difference .05 (as in rule 3 of sim12), and the sizes of errors, SEs and τ.

## What follows

- `simple`: the documentation names the simple method as the first choice for this question, and the record proposes that the package print it.
- `equal`: no text may claim an advantage of the scores for this question.
- `scores`: the texts may claim it for this question, with the size of the gain.
- If the scores are ahead in no question, the README says that they describe forecasts, and that this study found no question in which they find more than the best simple method. It must add that in most of these questions a score could not have won, by proof, by identity or by the definition of the target. It may add result 9 with its limits.

If the expected methods win, the record proposes this for the package (proposals only; the maintainer decides):

| Question | Proposal |
|---|---|
| 1 | Add the Knapp-Hartung interval and p-value of the pooled later error to the table `founder` of `qtp_check()`, which already has the error itself, and the joint F test for several relations |
| 2a | Print a p-value with the mean z² (chi-square). If a τ is supplied, say whether it lies inside the Q-profile interval that `qtp_check()` already calculates |
| 2b | If commitments state an SD, print the chi-square test of the pooled errors against the stated SDs |
| 3a | Nothing new. The help page says that the log score comparison is a test of the later mean against the midpoint when σ is equal |
| 3b | The help page warns that with few later studies the t test of the log score favors the narrower commitment too often |
| 4 | Add the joint test over relations to `trend` |
| 6 | Name the pooled error (`founder`, `dev`) as the measure for comparing programs. If scores are compared between programs, print the score minus its expected value |

If another method wins, the same rule applies to that method. If a score wins or ties only through a measure that the package does not print, the record says so.

## Gates

1. No block of programs stops with an error.
2. With a known τ, `pooled`, `signed_time`, `hits95`, `z2` and `crps_sum` meet their exact power in 48 cells. In each of the 240 comparisons the two-sided exact binomial p-value must be at least 6.3e-5 (as for |z| = 4). Then a correct program fails this gate with a probability of at most .015. A normal approximation would not do: with a power near 1 a single miss gives a large |z|.
3. In 12 programs, the scores, the skill, its test, the paired tests of the CRPS and of the log score, HQ, the trend test, `dev_z` and the coverage checks equal those of the package's functions to 1e-8, and `q_test` rejects a stated τ exactly if it lies outside the package's Q-profile interval.
4. The REML code gives the published results for the 13 BCG vaccine trials, alone and with latitude as moderator, within .0001. For one relation it also equals the package's own REML.
5. The five score methods of the identity rule and their simple forms make the same claims in every program.

The published values of gate 4 are those that the documentation of the R package metafor prints (REML; read on 2026-12-24): the readme file (τ² .3132, mean -.7145, p .0019 with the Knapp-Hartung test; with latitude τ² .0764, slope -.0291, p .0046), the help page `rma.uni` (SE of the mean .1798) and the page "Computing Adjusted Effects" (SE of the slope .0072). The package metafor is not installed here.

If a gate fails, the record is void.

## Limits

Normal effects and errors, known SEs, no selective publication, one τ for all relations, exact commitments except in 2b. The errors of the relations are equal in size, which suits the joint F test. A linear drift and a single step suit the regressions. In 3b, "no better" can be defined without choosing a score only where all criteria agree. So `swap` is one such pair and not a representative one. In 3a `log_lr` uses the estimated τ as if it were known.

## Sources

Gelman & Stern (2006), *The American Statistician* 60, 328-331. Gneiting & Raftery (2007), *JASA* 102, 359-378. Imhof (1961), *Biometrika* 48, 419-426 (used for the distribution of `log_lr` when σ differs between studies). Knapp & Hartung (2003), *Statistics in Medicine* 22, 2693-2710. Lehmann & Romano (2005), *Testing Statistical Hypotheses*, 3rd ed. Meehl (1990), *Psychological Inquiry* 1, 108-141. Richard, Bond & Stokes-Zoota (2003), *Review of General Psychology* 7, 331-363. Viechtbauer (2005), *Journal of Educational and Behavioral Statistics* 30, 261-293. Viechtbauer (2007), *Statistics in Medicine* 26, 37-52. BCG trials: Colditz et al. (1994), *JAMA* 271, 698-702. metafor: `github.com/wviechtb/metafor`, `wviechtb.github.io/metafor` and `metafor-project.org`.

## Pilots and the review

The simulated programs of all pilots used seeds that the full run does not use. Two things use the same fixed seeds everywhere: the null of `pit_commitment` and the draws behind the calculations marked `~`.

**Before the review.** The first calculations showed that |z| on time also fails with a constant bias and growing studies, so `sq_time` was added. A first pilot stopped where every HQ of a program was 0; such a program now counts as "no claim". Two pilots with 40 programs per cell gave the verdicts simple, scores, simple, equal, scores, simple, equal for questions 1, 2a, 2b, 3a, 3b, 4 and 6. With 40 programs the rates have Monte Carlo SEs of up to .08, so these verdicts were no result. But they had been seen when the present version was written.

**The review** (another reader, with own calculations) found that two of these verdicts, 2a and 3b, came from the choice and the names of the methods. It changed this:

- One rule for the sides, and the identity rule. Before, the test of Σz² counted as a score in 2a, and a test of the same kind as simple in 2b.
- 2a: `q_test`, `coverage`, `log_sum` and `crps_sum` were added.
- 3b: the direction "A too narrow" was added, and simple methods that use the stated spread. Before, no simple method in the set could show the improvement.
- 2b: `pit_commitment` was added. Question 4: `drift` and `through` are also given separately.
- The table of what the package prints, the proposals, `log_lr` with result 9, the source of the BCG values, one definition of Meehl's S, and a correction of the text on proper scores in question 6.

**Added by the author while working the review in,** not asked for by the review:

- The condition `swap`. It works against `q_rev`, a rival that the review proposed. The reason is result 10.
- Claims in the wrong direction count as errors in questions 2 and 3. This works against the package's `compare_log`.
- The methods `crps_mean`, `excess_time`, `excess_log` and `q_mid`.
- `mid_abs`, after a pilot with 20 programs per cell. That pilot gave `scores` for 3b (`compare_crps` ahead of `q_mid` by .052, SE .013). `mid_abs` is the simple method that resembles the CRPS comparison most, and it was missing from the set. It can only move the verdict towards the simple side.

So the expectations differ from those of the first version in 2a and in 3b (`equal` instead of `scores` in both). The limits .075 and .05 were never changed.

**The last pilot before the second review** had 20 programs in each of the 417 cells. All five gates passed. Its verdicts for questions 1, 2a, 2b, 3a, 3b, 4 and 6 were simple, equal, simple, equal, equal, simple, equal, as expected above. With 20 programs a rate has a Monte Carlo SE of up to .11, so this is a test of the code and no result.

**One cell was checked with more programs** (4,000; `lateral`, 12 relations, growing studies, τ = .15), because `compare_log` stood out there in a pilot. It called one of two equally wrong commitments better in .096 of programs, and `compare_crps` in .059. So `compare_log` may fail to qualify in 3a as well. With the true τ in place of the estimated one, the same programs gave .044 and .048. So the error comes from the τ that is estimated for each relation, and the calculations above cannot show it. The rules and the expectations were not changed after this.

**The second review** (a third reader, again with own calculations) confirmed the tables and the results above. It changed this:

- The first version said that the package does not print the pooled error. It does, in the table `founder` of `qtp_check()`. The table of what is printed and the proposals are corrected, and the package's check `founder_deviation` is entered as a simple method in question 1. The reviewer's own trial with an estimated τ and one relation had shown that it cannot change the verdict. In a pilot with 20 programs per cell after this change it made a claim by chance in up to .50 (12 relations).
- Gate 2 uses an exact binomial p-value. With the normal approximation a correct run would have failed with a probability of .088.
- Question 3b is also given without `mid_abs`.
- The reason for the factor 2.1, the list of questions in which no score can win, and the values for growing SEs were added.
- A stop cannot leave half a file, and a failed block is tried again.

The rules, the limits and the expected verdicts were not changed. Afterwards the long lines of `run.R` were broken; the parsed code is the same.

## Running it

From the root of the repository:

```sh
SIM14_WORKERS=9 Rscript studies/sim14-simple-methods/run.R OUT
```

`SIM14_WORKERS` is the number of worker processes (2 if it is not set). Finished calculations and blocks of 500 programs are kept in OUT. After a stop, the same command goes on with the missing ones. A block that failed is not kept and is tried again. The program refuses an OUT that was made with other code, another version of R or another number of programs. The full run has 9,300 blocks and needs about 115 minutes of processor time, extrapolated from one timed block of 500 programs for each kind of cell, plus about 5 minutes for the calculations and gate 3. With 9 free workers this is about 15 to 20 minutes. When the computer is busy with other programs it can take 2 hours or more.
