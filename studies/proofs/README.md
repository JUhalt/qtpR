# Formulas and proofs behind the scores

This file collects the results that need no simulation. Each entry gives the statement, all assumptions, a proof, what it means for a user, where the package uses it, and the source.

**None of these results is claimed as new.** Most are standard. "Elementary" means that a few lines of algebra are enough; we did not search for a source. "Opened" means that we read the passage. What we know only from memory or from another text is marked.

`check.R` checks the formulas and examples and stops if one is off. `output.txt` is its printout. Its column `against` says what each line is compared with:

- `integral`, `simulation`, `package`: the package's own function, integrated numerically, applied to simulated estimates, or called directly.
- `calculation`: a second calculation or a simulation without the package. Such a line checks the algebra, not the package.

**What the script cannot check.** Some statements hold for all forecasts, all tests or all kinds of dependence. They rest on the proofs alone: that no forecast is better than the truth (entry 2; the script only searches among normal forecasts), that no other test is better (entries 14 to 16; it only compares a few tests), and that twice the median is valid for any dependence (entry 17; it only tries the worst cases and one example).

The numbers below come from the printout, or they follow from the formula beside them in one step, or a link names their source.

```sh
Rscript --vanilla studies/proofs/check.R
```

It uses one process and about 90 seconds of processor time. (The last run took 7 minutes by the clock, because other programs used the computer at the same time.)

| Entry | Result in one line |
|---|---|
| [1](#1-expected-scores-of-a-normal-forecast) | Expected CRPS, log score, coverage and z² of a normal forecast |
| [2](#2-both-scores-are-best-at-the-truth) | On the same studies, no forecast has better expected scores than the true distribution |
| [3](#3-what-ignoring-tau-does) | With tau set to 0, the coverage of an exact number is too low whenever studies differ |
| [4](#4-hq-on-the-same-studies) | For two commitments on the same studies, scaled HQ without its zero zone is an accuracy score |
| [5](#5-the-expected-value-of-hq) | HQ without its zero zone estimates the gain over a prediction of zero |
| [6](#6-when-hq-ranks-two-programs-by-accuracy) | The expected scaled HQ (without the zero zone) ranks two programs by accuracy when their effects are equal, and can fail when they are not |
| [7](#7-tq-grows-with-the-number-of-studies) | The expected TQ (without the zero zone) rises with every study as long as the commitment beats zero |
| [8](#8-the-zero-zone-of-hq) | Wald's zero zone, applied to each study as in `qtp_hq()`, favors commitments that are too large when studies are small. Applied to the sum of many studies it does not |
| [9](#9-the-bar-how-accurate-must-a-commitment-be-to-beat-an-average-of-earlier-studies) | How accurate a commitment must be to beat an average of k earlier studies |
| [10](#10-the-bar-with-unequal-precision) | The same with unequal precision |
| [11](#11-the-bar-for-a-commitment-that-states-its-uncertainty) | The same for a commitment that states its uncertainty |
| [12](#12-the-bar-over-a-whole-program) | The same summed over all later studies |
| [13](#13-a-first-estimate-that-is-never-revised) | A first estimate that is never revised has negative expected skill, even if nothing is wrong |
| [14](#14-the-log-score-is-a-log-likelihood-ratio) | The log score is the best test between two completely stated forecasts |
| [15](#15-the-best-test-for-a-constant-bias-is-not-a-score) | A pooled z test finds a constant bias better than any score |
| [16](#16-the-best-test-for-a-wrong-spread) | The sum of z² is the best test of a wrong spread, and the log score is the same test |
| [17](#17-twice-the-median-p-value) | Twice the median of dependent p-values is a valid p-value, if each of them is valid |
| [18](#18-what-a-95-hit-rate-cannot-show) | With fewer than 72 studies, a 95% hit rate cannot show that intervals are too wide |

Selective publication changes many of these results. The proofs for it are in [`sim15-selection`](../sim15-selection/protocol.md) and are not repeated here.

## Symbols and the standard setting

| Symbol | Meaning |
|---|---|
| y, s | a later estimate and its standard error (SE) |
| θ, τ | mean and SD of the true effects of the studies of one relation |
| v = s² + τ² | variance of y |
| δ, b = δ - θ | the commitment and its error. (The column `signed_error` of the package is y - δ. Its mean is -b.) |
| u | the uncertainty (SD) that the commitment states; 0 for an exact number |
| σ² | variance of the forecast. In the package σ² = s² + u² + τ² |
| z | (y - δ)/σ |
| k, V | number of earlier studies, and variance of their pooled mean |
| Φ, φ | distribution function and density of the standard normal distribution |
| M(m, w) | mean of \|X\| when X is normal with mean m and variance w |

A **predictive SD** is √v. A forecast is **honest** when y - δ has mean 0 and exactly the variance σ² that the forecast states.

**The standard setting** has five parts. Each entry names those that it needs.

- *Normal:* y ~ N(θ, v).
- *Known spread:* s and τ are known. The package estimates τ, so its results differ from these formulas, most of all with few studies ([`sim5-fitted-tau`](../sim5-fitted-tau/report/RECORD.md)).
- *Stable mean:* θ is the same in all studies of the relation.
- *Independent:* the estimates are independent of each other and of the commitment.
- *No selection:* the record holds all studies, or a random part of them.

---

## 1. Expected scores of a normal forecast

**Statement.** The forecast is N(δ, σ²) and the estimate is y ~ N(θ, v). Then

- expected CRPS = M(b, σ² + v) - σ/√π, with M(m, w) = 2√w φ(m/√w) + m(2Φ(m/√w) - 1);
- expected log score = -½ log(2πσ²) - (v + b²)/(2σ²);
- share of estimates inside δ ± cσ = Φ((b + cσ)/√v) - Φ((b - cσ)/√v);
- expected z² = (v + b²)/σ².

For an honest forecast the expected CRPS is σ/√π, the expected log score is -½ log(2πeσ²), and coverage is nominal. So two honest forecasts of the same study differ by (σ₁ - σ₂)/√π in CRPS and by log(σ₁/σ₂) in log score.

**Assumptions.** Normal, known spread, y independent of δ. The formulas for the log score and z² need only the mean and variance of y.

**Proof.**

1. The CRPS of a forecast F at y is E|X - y| - ½ E|X - X'|, where X and X' are independent draws from F.
2. X - y is normal with mean b and variance σ² + v. So the first term is M(b, σ² + v).
3. X - X' is N(0, 2σ²), and the mean of its absolute value is 2σ/√π. Half of it is σ/√π.
4. M: write X = m + √w Z. Then E|X| = E X - 2 E[X; X < 0], and E[X; X < 0] = mΦ(-m/√w) - √w φ(m/√w). Insert it.
5. Log score and z²: E(y - δ)² = v + b².
6. Coverage: y - δ is N(-b, v).
7. Honest forecast: put b = 0 and v = σ². Then M(0, 2σ²) = 2σ/√π.

**What it means for a user.**

- Commitments that are off by one predictive SD have a coverage of .830. A right value with a stated SD of .8 times the true one has .883.
- Coverage of .95 does not show that both the value and the spread are right. A commitment that is off by one true predictive SD and states 1.35 times the true SD also has .950.
- A right forecast has a worse CRPS in a field with more noise (σ/√π). Do not compare raw CRPS values between fields.
- An honest commitment with u > 0 has a coverage of .95 *on average over such commitments*. All studies of one relation share the error of one commitment, so a single relation can be far from .95 although nothing is misstated.

**Where the package uses it.** `qtp_accuracy()` scores each study with the formulas for one observation. The differences between two honest forecasts are the "expected" columns of `qtp_reviews()`, `qtp_progress()` and `qtp_decompose()`. [`skill-interval`](../skill-interval/README.md) uses the first formula.

**Source.** Known results. Step 1 and the CRPS of a normal forecast at one observation: Gneiting and Raftery (2007), section 4.2, eq. 21 (opened). The expected CRPS between two normal distributions: Fishkov et al. (2025), appendix B.1, eq. 42 (opened).

## 2. Both scores are best at the truth

**Statement.** Two forecasts are scored on the same studies. If one of them is the true distribution, its expected CRPS and its expected log score are at least as good as those of the other. They are equal only if the other is the same distribution.

**Assumptions.** Nothing about normality. For the CRPS both distributions have finite means. For the log score the truth has a density g with a finite mean of |log g(y)|.

**Proof.**

- *CRPS.* The CRPS is the integral over x of (F(x) - 1{y ≤ x})². For y from G the mean of the term under the integral is F² - 2FG + G = (F - G)² + G(1 - G). So the expected CRPS is ∫(F - G)² dx + ∫G(1 - G) dx. The second part does not depend on F. The first is 0 only for F = G.
- *Log score.* For a forecast density f, E log f(y) - E log g(y) = E log(f/g) ≤ log E(f/g) ≤ log 1 = 0 by Jensen's inequality. Equality needs f = g almost everywhere.

**What it means for a user.**

- Stating another value or another uncertainty than the one you believe in gives no expected gain, if you are right.
- **This holds for forecasts of the same studies only.** Two programs with different studies also differ in noise. Program 1 states its distribution perfectly (s = .12, τ = .15). Program 2 is off by .05 (s = .05, τ = .05). The expected CRPS is .108 for program 1 and .050 for program 2, and the expected log score .231 and .980. Both raw scores prefer the wrong program.
- The scores judge the numbers. They say nothing about the explanation behind them.
- HQ without its zero zone is also best at the true *value* on the same studies ([entry 4](#4-hq-on-the-same-studies)). It does not see the stated uncertainty.

**Where the package uses it.** It is the reason for using these two scores in `qtp_accuracy()`, `qtp_compare()` and `qtp_versions()`.

**Source.** Known result: Gneiting and Raftery (2007), sections 4.1 and 4.2 (opened).

## 3. What ignoring tau does

**Statement.** A right, exact commitment is scored with τ = 0, but studies differ with an SD of τ > 0. Its interval δ ± cs then covers only 2Φ(c/√(1 + τ²/s²)) - 1 of the estimates. This is always below the nominal level and falls toward 0 as τ/s grows. The expected z² is 1 + τ²/s², and the expected log score falls short of that of the right statement by ½[τ²/s² - log(1 + τ²/s²)].

With an error b the coverage is still below nominal for every τ > 0. It falls as τ grows as long as |b| ≤ cs. With a larger error it can first rise.

**Assumptions.** Normal, known s, y independent of δ, u = 0. If commitments state u and are honest apart from τ, the first formula holds on average over commitments with s² + u² in place of s².

**Proof.** Put σ² = s² into entry 1. For the error b, coverage is P(|X| ≤ cs) for X ~ N(b, v). It is symmetric in b. For b > 0 its slope in b is [φ((b + cs)/√v) - φ((b - cs)/√v)]/√v, which is negative. So the largest value is that at b = 0, which is below nominal because v > s². For the last sentence write the coverage as Φ((cs - b)/√v) + Φ((cs + b)/√v) - 1. If |b| ≤ cs, neither numerator is negative, one is positive, and so the sum falls as v grows. With b = 3s the coverage of the 95% interval is higher at τ = s than at τ = 0.

**What it means for a user.**

| τ/s | .5 | 1 | 1.25 | 2 | 3 |
|---|---|---|---|---|---|
| Coverage of a right commitment (nominal .95) | .920 | .834 | .779 | .619 | .465 |
| Expected z² | 1.25 | 2.00 | 2.56 | 5.00 | 10.00 |

A right commitment looks wrong when real differences between studies are left out. This is worst for large studies, because their s is small.

**Where the package uses it.** `qtp_accuracy()` and `qtp_compare()` have no default for `tau`; the user must state it. `qtp()` estimates it.

**Source.** Follows from entry 1. Elementary.

## 4. HQ on the same studies

**Statement.** HQ is built on L, the log likelihood ratio of N(δ, s²) against N(0, s²). The scaled form is s²L. Without the zero zone

s²L = y²/2 - (y - δ)²/2 = δ(y - δ/2).

So for two commitments A and B on the same study, s²(L_A - L_B) = ½[(y - B)² - (y - A)²]: **the difference in scaled HQ is half the difference in squared error.** For unscaled HQ each study has the weight 1/s².

**Assumptions.** None about distributions, τ or bias. The two commitments are scored on the same studies, and the zero zone is left out.

**Proof.** L = [y² - (y - δ)²]/(2s²). In the difference y² cancels.

**The zero zone** sets HQ to 0 when L lies between Wald's bounds, which are -2.944 and 2.944 at α = β = .05. `qtp_hq()` applies it to each study, and so does this entry. [Entry 8](#8-the-zero-zone-of-hq) also treats the zone on the sum.

- *One study:* HQ never falls when L rises. So the zone never puts the closer commitment lower. It can only make the two equal.
- *Several studies:* the order can turn round. Example: estimates .25 and .15, both with SE .10. A = .20 has a sum of squared errors of .005 and B = .25 has .010. The HQ sums are 3.000 for A and 3.125 for B.

**What it means for a user.** If two commitments are scored on the same studies, summed scaled HQ without the zone orders them as the squared error does. It is then an accuracy score for the value. Scaled HQ can mislead about accuracy only when the studies differ or through the zone. HQ does not see the stated uncertainty u, and it treats τ as 0.

**Unscaled HQ** (Witte's form) orders two commitments by the squared errors weighted by 1/s². In one set of studies this order can differ from that of the plain squared errors, also without the zone. Example: estimates .30 (SE .05) and .10 (SE .20). A = .20 has a sum of squared errors of .0200 and B = .28 has .0328. The sums of L are 16.00 for A and 17.64 for B. In expectation over studies with a common mean the order stays right, because the expected sum is (θ² - b²)/2 times Σ 1/s² (entry 5). The weights are not wrong in themselves: they give more weight to precise studies.

**Where the package uses it.** `qtp_hq()`: `log_lr` is L, `signed_scaled` is s²L with the zone.

**Source.** Elementary.

## 5. The expected value of HQ

**Statement.** Without the zero zone the expected scaled HQ of one study is

δ(θ - δ/2) = θ²/2 - b²/2.

It is half the gain in expected squared error over a prediction of zero.

**Assumptions.** Only that y has the mean θ and a finite variance. Neither normality nor τ matters.

**Proof.** By entry 4, s²L = δ(y - δ/2), which is linear in y. With δ = θ + b, δ(θ - δ/2) = (θ + b)(θ - b)/2.

**What it means for a user.**

- **Without the zone, HQ answers the question "does the commitment do better than zero?"** Its expected value is positive exactly when |b| < |θ|, that is when the commitment has the smaller expected squared error. For δ > 0 this means θ > δ/2. We do not show that no other score answers this question better. Entry 14 gives such a result only for τ = 0, unscaled HQ and no zone.
- It mixes two things, the size of the effect and the error of the commitment. For a fixed δ > 0 it keeps rising when the effect moves beyond δ. With δ = .30 the expected scaled HQ is .045 when θ = .30 and .135 when θ = .60, although the commitment is then wrong by .30.

**Where the package uses it.** `qtp_hq()`, and the TQ totals of `summary()`. The help page of `qtp_hq()` names this property.

**Source.** Elementary. The definition of HQ follows Witte (2025) as recorded in the help page of `qtp_hq()`; the article was not opened for this file.

## 6. When HQ ranks two programs by accuracy

**Statement.** Program A is more accurate than program B: |b_A| < |b_B|. Their studies are different. The expected scaled HQ ranks A higher exactly when

θ_B² - θ_A² < b_B² - b_A².

- *Right:* always when the effects are equal in size, or when A has the larger effects.
- *Wrong:* when the effects of B are larger by more than this limit.

**Assumptions.** As in entry 5, without the zero zone.

**Proof.** Compare θ_A² - b_A² with θ_B² - b_B². The right side of the inequality is positive. The left side is 0 or negative in the first case.

**Examples.**

| Program | θ | δ | Error | s | Expected scaled HQ | Expected unscaled HQ |
|---|---|---|---|---|---|---|
| Exact, small effect | .20 | .20 | 0 | .08 | .0200 | 3.13 |
| Far off, larger effect | .40 | .74 | .34 | .08 | .0222 | 3.47 |
| Error .05, less precise studies | .30 | .35 | .05 | .12 | .0437 | 3.04 |
| Error .15, more precise studies | .30 | .45 | .15 | .06 | .0337 | 9.37 |

In the first pair HQ prefers the program that is off by .34. In the second pair the effects are equal. Scaled HQ is right and unscaled HQ is wrong, because unscaled HQ is divided by s².

**Noise can favor HQ.** Let the effects be equal, with the same v and the same number of independent studies. For the mean over studies, the ratio of the expected difference to its SD is larger for scaled HQ than for the squared error if and only if θ² + θ(b_A + b_B) < v/2.

*Proof.* The expected differences are equal by entry 5. Scaled HQ of one study is δ(y - δ/2) and has the variance δ²v. Half the squared error of one study has the variance v²/2 + b²v (y normal). HQ has the smaller total variance when δ_A² + δ_B² < v + b_A² + b_B². Insert δ = θ + b.

**This needs commitments that are too low, or very small effects.** Share of right rankings with s = .12, τ = .15 and 30 studies per program (normal approximation for the squared error):

| True mean θ | Errors of the two programs | Scaled HQ | Squared error |
|---|---|---|---|
| .15 | -.05 and -.10 (too low) | .831 | .685 |
| .15 | +.05 and +.10 (too high) | .631 | .685 |
| .40 | -.05 and -.10 (too low) | .592 | .685 |

In this setting, with θ > 0, HQ is ahead for effects below .23 if the two errors add up to -.15, below .14 if they add up to about 0, and below .08 if they add up to +.15. In the simulated programs of [`hq-comparison`](../hq-comparison/report/RECORD.md) this advantage was seen in none of 16 groups of pairs with equal effects (an exploratory look, made after that run).

**What it means for a user.** The sentence "HQ says nothing about accuracy" is false. The right sentence is: HQ mixes accuracy with the size of the effects and, in its unscaled form, with the precision of the studies. How much this matters in simulated programs is in [`hq-comparison`](../hq-comparison/report/RECORD.md).

**Where the package uses it.** It is the reason why the README calls HQ and TQ evidence against zero and not a measure of accuracy.

**Source.** Elementary.

## 7. TQ grows with the number of studies

**Statement.** TQ is the sum of HQ over n studies. Without the zero zone the expected TQ is Σ δ(θ - δ/2)/s_i², or n δ(θ - δ/2) in the scaled form. For δ > 0 and θ > δ/2 this expected value rises with every study, whatever the error b is. (The TQ of one program can still fall at a single study.) With equal s the chance that TQ is above 0 after n studies is Φ(√n (θ - δ/2)/√v), which goes to 1. If refuted hypotheses are not subtracted (`hq_positive`), TQ can never fall, for any commitment.

**Assumptions.** Stable mean and a fixed commitment for the expected value. Normal, known s and independent studies for the chance.

**Proof.** The expected value is the sum of entry 5. L is normal with mean m = δ(θ - δ/2)/s² and variance δ²v/s⁴. The sum of n such terms has mean nm and variance nδ²v/s⁴, and √n m s²/(δ√v) is the value given. `hq_positive` is never negative.

**With the zero zone applied to each study** the expected signed HQ of one study is still positive exactly when θ > δ/2, if α = β. *Proof.* The zone is then symmetric around 0. If m > 0, the normal density of L is higher at every ℓ > 0 than at -ℓ, so the positive part outweighs the negative part. If m < 0 it is the reverse. For α ≠ β this fails: with α = .05, β = .50, τ = 0, δ = 2s and θ = .52 δ, the expected signed HQ is below 0.

**What it means for a user.** Take a commitment of .30 and a true mean of .20 (s = .08, τ = .10). It is too high by a half and never gets better. Without the zero zone TQ is above 0 in .892 of programs after 10 studies and in .993 after 40.

- A rising TQ says that the commitment does better than zero. It does not say that it is accurate or that it improves.
- Without the zero zone, a TQ that stops rising or falls over many studies says that the commitment does no better than zero. **With the zone a flat TQ can also come from small studies** (entry 8). Example: the true effect is 1 SE, τ = 0, and the commitment is exactly right. Without the zone the expected HQ is .50 per study. With it, .992 of the studies get 0, and the expected signed HQ is .023 per study.
- TQ values of programs with different numbers of studies are not comparable. Unscaled TQ also grows with the precision of the studies.

**Where the package uses it.** `summary()`, `qtp_aggregate()` and `qtp_trajectory()` print TQ. The package's notes record that Witte (2025) counts rising TQ as one of five marks of a progressive program and has other marks for accuracy. So this result limits what TQ alone can show. It does not refute his framework.

**Source.** Elementary.

## 8. The zero zone of HQ

**Which zone?** `qtp_hq()` applies the zone to each study and then sums. This is the package's reading of the method. Another reading applies the criterion once, to the sum over the studies. It is treated at the end of this entry, and the result below does not hold for it when many studies are summed.

**Statement (zone per study).** Let U = log((1 - β)/α) and D = log(β/(1 - α)) be Wald's bounds, and let L be normal with mean m = δ(θ - δ/2)/s² and SD q = |δ|√v/s². The expected signed HQ of one study is

mΦ((m - U)/q) + qφ((U - m)/q) + mΦ((D - m)/q) - qφ((D - m)/q).

Without subtraction only the first two terms count. **When studies are small, the highest expected HQ belongs to a commitment that is larger than the true effect.** And no commitment gets a positive HQ from an estimate with |y| < √(2U) s. This is 2.43 SEs at α = β = .05.

**Assumptions.** Normal, known s. For the sum of several studies also: independent studies, stable mean, equal s.

**Proof.** Count L where L ≥ U and 0 elsewhere. The mean of this is mΦ((m - U)/q) + qφ((U - m)/q). The part with L ≤ D follows in the same way. For the last sentence: by entry 4, L is y²/(2s²) - (y - δ)²/(2s²), so it is at most y²/(2s²). The place of the best commitment was calculated from the formula, not proved in general.

**In words and numbers.** The zone gives 0 to every result that does not separate the commitment clearly from zero. In a small study a right commitment therefore mostly gets 0. A larger commitment passes the bound more often. One study, τ = 0, α = β = .05:

| True effect in SEs | 1 | 2 | 3 | 4 | 6 |
|---|---|---|---|---|---|
| Chance that an exact commitment passes the bound U | .007 | .318 | .698 | .897 | .994 |
| Its expected HQ without the zone | .50 | 2.00 | 4.50 | 8.00 | 18.00 |
| Its expected signed HQ with the zone | .02 | 1.33 | 4.16 | 7.88 | 17.99 |

The commitment with the highest expected HQ, as a multiple of the true effect. Studies usually differ, so the table also has τ > 0:

| True effect in SEs | 1 | 2 | 3 | 4 | 6 |
|---|---|---|---|---|---|
| Signed HQ, τ = 0 | 1.569 | 1.213 | 1.035 | .996 | .999 |
| Signed HQ, τ = s | 1.427 | 1.144 | 1.039 | 1.007 | .999 |
| Signed HQ, τ = 2s | 1.251 | 1.066 | 1.020 | 1.007 | 1.001 |
| Without subtraction, τ = 0 | 2.573 | 1.373 | 1.065 | 1.003 | .999 |
| Without subtraction, τ = s | 2.792 | 1.530 | 1.180 | 1.063 | 1.008 |
| Without subtraction, τ = 2s | 3.464 | 1.923 | 1.449 | 1.240 | 1.077 |

(The protocol of `hq-comparison` gives 1.22 and 1.38 for 2 SEs and τ = 0, from a search in steps of .01 SE.)

**The criterion on the sum.** Witte and Zenker (2017) compare a single experiment with the criterion directly. In their example with nine studies they first add the log likelihood ratios and then compare the sum with the criterion. (They use a stricter criterion there, because the total sample is large. The numbers here keep α = β = .05.) **With this reading the effect of the zone fades as studies accumulate.**

*Proof.* The sum of L over n studies with equal s has the mean nm and the SD √n q. These are the values of one study with the SE s/√n and the SD τ/√n of the true effects. So the tables above also hold for the sum, if the true effect is counted in units of s/√n (τ/s stays the same). For θ ≠ 0 it grows with √n in these units. That the best commitment then comes close to θ was calculated, not proved in general.

For a true effect of 1 SE and an exact commitment:

| Studies n | τ/s | Expected TQ, no zone | Zone on the sum | Zone per study | Best commitment, zone on the sum | The same without subtraction |
|---|---|---|---|---|---|---|
| 5 | 0 | 2.50 | 1.90 | .11 | 1.155 | 1.261 |
| 5 | 2 | 2.50 | 2.39 | 1.59 | 1.049 | 1.768 |
| 20 | 0 | 10.00 | 9.93 | .46 | .995 | .999 |
| 20 | 2 | 10.00 | 9.96 | 6.36 | 1.004 | 1.182 |
| 100 | 0 | 50.00 | 50.00 | 2.28 | 1.000 | 1.000 |
| 100 | 2 | 50.00 | 50.00 | 31.79 | 1.000 | 1.007 |

**What it means for a user.**

- With the zone per study, HQ favors commitments that are too large in a literature of small studies, and a low TQ can come from small studies alone.
- With τ = 0, or for the signed form, the zone hardly matters from about 4 SEs on. Without subtraction it still does when studies differ: with τ = 2s the best commitment is 1.24 times the true effect at 4 SEs.
- With the criterion on the sum, many small studies count like one large study. So the favor for commitments that are too large belongs to the zone per study and to few studies, not to HQ as such. Without subtraction it fades slowly when studies differ (last column). The per-study scores of `qtp_hq()` do not give this form. Sum `log_lr` and apply the criterion to the total.
- The zone comes from Wald's sequential test, where it stands for "not decided yet". That is a sensible reading of one study or of one sum. It becomes a problem when zeros of single studies are summed as if they were results.

**Where the package uses it.** `qtp_hq()`; `alpha` and `beta` set the bounds, and `qtp_sensitivity()` varies them.

**Source.** Elementary (mean of a truncated normal distribution). The criterion on the sum: Witte and Zenker (2017), the example with nine studies in the section "Gauging the Psi-effect" (opened).

## 9. The bar: how accurate must a commitment be to beat an average of earlier studies?

**Statement.** The commitment is an exact number with error b. The reference is the mean of k earlier studies of the same precision, and it forecasts with the variance v + v/k. By the expected log score the commitment wins exactly when

|b|/√v < √(log(1 + 1/k)).

By the expected CRPS it wins exactly when |b|/√v is below the root β of M(β, 2) = (1 + √(1 + 1/k))/√π. By the squared error of the forecast's center alone it wins when |b|/√v < 1/√k.

**Assumptions.** All five parts of the standard setting. In addition u = 0, equal precision of all studies, and τ known to both forecasters. "Expected" means the average over the new study and over the k earlier studies.

**Proof.**

1. The error of the commitment is y - δ ~ N(-b, v). By entry 1 its expected log score is -½ log(2πv) - ½ - b²/(2v).
2. The error of the reference is N(0, v + v/k). The forecast is honest, so its expected log score is -½ log(2πv(1 + 1/k)) - ½.
3. The expected skill is the difference: **½ log(1 + 1/k) - b²/(2v)**. It is 0 at the bar.
4. CRPS: the commitment has M(b, 2v) - √(v/π), the reference √(v(1 + 1/k)/π). Divide by √v. M(β, 2) rises with β > 0, so there is one root.
5. Squared error: v + b² against v + v/k.

**The bar in predictive SDs**

| Earlier studies k | 1 | 2 | 3 | 5 | 10 | 20 | 50 |
|---|---|---|---|---|---|---|---|
| Log score | .83 | .64 | .54 | .43 | .31 | .22 | .14 |
| CRPS | .93 | .68 | .56 | .44 | .31 | .22 | .14 |
| Squared error, 1/√k | 1.00 | .71 | .58 | .45 | .32 | .22 | .14 |
| Expected log skill of an exactly right number | .347 | .203 | .144 | .091 | .048 | .024 | .010 |

The three bars always have this order ([entry 10](#10-the-bar-with-unequal-precision)).

**What it means for a user.**

- The error that a commitment can afford shrinks as studies accumulate. With s = .08 and τ = .10 the predictive SD is .128. Against 5 earlier studies a commitment wins by the log score only if its error is below .055.
- **Negative skill does not refute a theory.** It says that averaging the known studies forecast better. In the same example a theory that is off by .05 loses, on average, to ten earlier studies.
- An exactly right number can gain only ½ log(1 + 1/k) per study on average. A small positive skill late in a program can be all there is to gain.
- The bar needs no cut-off that we chose. The reference is a choice. Another reference has another bar.
- It is about averages. In a single study the worse forecast can win.

**Where the package uses it.** `qtp()` prints the skill, not the bar.

**Source.** Known. The cost of the reference, ½ log(1 + 1/k), is printed by Mukherjee and Johnstone (2012), Lemma 1.1a, with r = k (opened). George, Liang and Xu (2012, sections 2 and 4) treat the same setting, the mean of n observations that predicts the next one, and state that this cost does not depend on the true mean (opened; they do not print the formula). The bar follows in one line. For the squared error, the condition is a special case of one for leaving out predictors that Shmueli (2010, appendix, eq. 6) quotes from Wu, Harris and McAuley (2007) (Shmueli opened, the other not). Known only through later texts: Toro-Vizcarrondo and Wallace (1968) and Wallace (1972), on restricted estimators. In a short search we found neither a published form of the CRPS bar nor this use as a bar for a dated number of a theory. The search was too short to say that there is none.

## 10. The bar with unequal precision

**Statement.** Let the earlier studies have variances v_i = s_i² + τ², and let the reference pool them with the weights 1/v_i. Its mean has the variance V = 1/Σ(1/v_i). Then entry 9 holds with V/v in place of 1/k. In units of the effect, an exact commitment wins by the log score when

|b| < √(v log(1 + V/v)).

This is always below √V, the SE of the pooled mean, and comes closer to it the larger v is. For the CRPS the bar lies between the two. **So for both scores an exact commitment must be closer to the true mean than one SE of the pooled mean.**

**Assumptions.** As in entry 9, without equal precision.

**Proof.** The error of the reference is N(0, v + V). The rest is as in entry 9.

*Order of the bars.* Let x = V/v and β = |b|/√v. Multiply the CRPS equation by √π. The commitment wins when h(β) < 1 + √(1 + x), where h(β) = √π M(β, 2). Its derivative is h'(β) = ∫₀^β exp(-r²/4) dr, and h(0) = 2.

- *At the log bar the commitment still wins by the CRPS.* There β² = log(1 + x), and the right side is 1 + exp(β²/2). It equals h at β = 0, and its derivative β exp(β²/2) is larger than β, while h'(β) is smaller than β.
- *At β = √x it loses.* There the right side is 1 + √(1 + β²), with the derivative ∫₀^β (1 + r²)^(-3/2) dr. For r ≤ 4 we have r² ≤ 6 log(1 + r²), so exp(-r²/4) ≥ (1 + r²)^(-3/2). Hence h' is larger for β ≤ 4. For β > 4, h' is above 1.76 and the other derivative is below 1.

*The log bar in effect units.* log(1 + x) < x gives v log(1 + V/v) < V. The derivative of v log(1 + V/v) in v is log(1 + x) - x/(1 + x), which is positive. The limit for large v is V.

**What it means for a user.** The bar can be calculated for each row of a fit: V is `ref_delta_se^2` and v is `se^2 + tau^2` in `fit$rows`. It takes the estimated τ as the true one.

**Where the package uses it.** `qtp()` weights the reference in this way.

**Source.** As entry 9.

## 11. The bar for a commitment that states its uncertainty

**Statement.** The commitment has the error b and states the SD u. Let r = u²/v and x = V/v (x = 1/k with equal precision). By the expected log score it wins exactly when

b²/v < (1 + r)[1 + log((1 + x)/(1 + r))] - 1.

The bar is widest at r = x, that is u² = V, and there it is √x (1/√k with equal precision). **Stating uncertainty makes the bar easier only while the stated uncertainty is small. A large one makes it harder, and beyond a limit the commitment cannot win at all.**

If the commitment is honest, so that its error really has the SD u, it wins on average over such commitments exactly when u² < V. This holds for both scores.

**Assumptions.** As in entry 10. The first part is about one given error b and the log score. The same formula for the CRPS was not derived.

**Proof.** The expected log score of the commitment is -½ log(2πv(1 + r)) - (1 + b²/v)/(2(1 + r)). That of the reference is -½ log(2πv(1 + x)) - ½. Solve for b²/v. The derivative of the right side in r is log((1 + x)/(1 + r)). It is positive for r < x and negative for r > x. At r = x the right side is x. The second part follows from entry 1, because the more precise of two honest forecasts wins.

**In numbers.** Stated SD in predictive SDs:

| Earlier studies k | 1 | 2 | 3 | 5 | 10 | 20 | 50 |
|---|---|---|---|---|---|---|---|
| Bar for an exact number | .83 | .64 | .54 | .43 | .31 | .22 | .14 |
| Widest bar, when the stated SD is 1/√k | 1.00 | .71 | .58 | .45 | .32 | .22 | .14 |
| Harder than for an exact number above a stated SD of | 1.49 | 1.03 | .83 | .64 | .45 | .32 | .20 |
| No win possible above a stated SD of | 1.82 | 1.37 | 1.18 | .98 | .78 | .62 | .48 |

**What it means for a user.** With equal precision an honest commitment beats the average of k studies, on average, while it is worth more than k studies: v/u² > k. Stating a very large uncertainty does not help a wrong commitment.

**Where the package uses it.** `delta_se` is u. `qtp()` adds τ² to u² when the commitment is a copy of an estimate in the data.

**Source.** Derivation as in entry 9. That a normal prior with the variance v/n₀ is worth n₀ observations is standard: Neuenschwander et al. (2019), section 2.1 (opened).

## 12. The bar over a whole program

**Statement.** The reference starts after the first study. Then n later studies come one after the other. Each is first forecast and then pooled. Let P be the sum of 1/v_i over the pooled studies, P₁ at the start and P_end at the end. The summed expected cost of the reference in log score, against the true distribution, is ½ log(P_end/P₁). An exact number with a constant error b that is never revised wins the total on average exactly when

b²(P_end - P₁) < log(P_end/P₁).

With equal precision this is |b|/√v < √(log(n + 1)/n). If the reference starts with k₀ studies, it is √(log(1 + n/k₀)/n).

**Assumptions.** As in entry 10, for every later study, and one study at a time. The package scores studies of the same year separately, without using one for the other. The sum is then larger.

**Proof.** The cost at a study with variance v is ½ log(1 + V/v) with V = 1/P. Now 1 + V/v = (P + 1/v)/P, the new sum over the old one. So the logs add up to the log of the last sum over the first. The commitment loses b²/(2v) at each study, together b²(P_end - P₁)/2.

| Later studies n | 1 | 2 | 3 | 5 | 10 | 20 | 50 |
|---|---|---|---|---|---|---|---|
| Largest error that still wins the total, in predictive SDs | .83 | .74 | .68 | .60 | .49 | .39 | .28 |

**What it means for a user.** A commitment can gain most in the first studies, when the reference knows little. log(n) grows more slowly than n, so a number with any fixed error loses in the end. Give the number of later studies together with a mean or total skill.

**Where the package uses it.** For one relation the mean log skill of `qtp()` is the total skill divided by n. `plot(fit)` shows the cumulative skill of the CRPS, for which we have no such simple sum.

**Source.** Follows from entry 9. That predicting with one estimated parameter costs about half the log of the number of observations is well known (from memory; no source opened).

## 13. A first estimate that is never revised

**Statement.** The commitment is the estimate of the first study. It states its own variance v₁ = s₁² + τ² and is never revised. The reference pools this study and all others published before the new one, with the variance V. The expected skill at a new study with variance v is

- log score: ½ log((v + V)/(v + v₁));
- CRPS: [√(v + V) - √(v + v₁)]/√π.

**Both are 0 while the first study is the only earlier one and negative from then on, although the commitment is unbiased and honest.** With equal precision the log skill is ½ log((1 + 1/k)/2).

**Assumptions.** All five parts of the standard setting. "Expected" is the average over first studies of this kind. For one given first study the skill depends on its error.

**Proof.** y - y₁ is N(0, v + v₁), and the error of the reference is N(0, v + V). Both forecasts are honest, so entry 1 gives the differences. The first study is in the pool, so 1/V is 1/v₁ plus something that is never negative. Hence V ≤ v₁.

| Earlier studies k, the first one included | 1 | 2 | 3 | 5 | 10 | 20 | 50 | no limit |
|---|---|---|---|---|---|---|---|---|
| Expected log skill | 0 | -.144 | -.203 | -.255 | -.299 | -.322 | -.337 | -.347 |
| Expected CRPS skill, in predictive SDs | 0 | -.107 | -.146 | -.180 | -.206 | -.220 | -.228 | -.234 |

**What it means for a user.** Negative skill of a benchmark that was copied from the first study is what a sound literature produces. It is no evidence against the first study or against a theory. Compare the skill with this expected value and not with 0.

In the bundled TPB data (266 estimates with skill) the mean CRPS skill is -.021. The value expected for never-revised honest first estimates is -.025, if the estimated τ of each relation is taken as true. For the log score the two are -.279 and -.231. So by the CRPS these benchmarks did not do worse than such estimates are expected to do, and by the log score somewhat worse. This is a description, not a test.

**Where the package uses it.** `qtp(commitment = "earliest")` scores such commitments. `qtp()` does not print the expected value. `qtp_reviews()` prints the one for its reviews ("expected").

**Source.** Follows from entry 1. The protocol of [`CHB-016`](../sim3-defaults/CHB-016/protocol.md) (section 3.5) already used it.

## 14. The log score is a log likelihood ratio

**Statement.** Two forecasts A and B state the complete joint distribution of the same later studies. The sum of the log-score differences is then log(f_A/f_B), the log likelihood ratio. Of all tests of "B is true" with the same error rate, the one that decides for A when this sum is large has the highest chance to find that A is true. If B is true, the sum reaches log(c) in at most 1/c of programs.

**Assumptions.** Both forecasts are fixed before the studies, and nothing in them is estimated from the scored studies. The joint density is the product of the densities that are scored. This holds in two cases: the studies are independent under the forecast, or each forecast is conditional on the earlier studies. For the test, one of the two forecasts is exactly true. Normality is not needed.

**Proof (Neyman-Pearson lemma).** Let f and g be the joint densities under A and B. Let φ* = 1 where f > cg and 0 elsewhere, with the error rate α = ∫φ*g. Let φ be any other test with ∫φg ≤ α. Then (φ* - φ)(f - cg) ≥ 0 everywhere. Integrate: ∫φ*f - ∫φf ≥ c(α - ∫φg) ≥ 0. For the last sentence of the statement: the mean of f/g under B is at most 1, so f/g reaches c with a probability of at most 1/c (Markov's inequality).

**Example.** A is N(.30, .16²), B is N(.20, .13²), there are 10 studies, and the level is .05. The chance to find A is .786 with the log score, .739 with the squared error, .739 with the CRPS and .616 with the absolute error. (Calculated by numerical convolution. 40,000 simulated programs agree within four Monte Carlo SEs.)

**What it means for a user.**

- For two versions of a theory that both state an exact value and τ, the log score uses all the information in the data.
- The total log skill of an exact commitment against the running meta-analysis is also a log likelihood ratio, if τ is known and each study has its own year: the product of the reference's forecasts is a joint density of the later studies, given the first one. If the commitment is exactly right, the reference leads by log(20) = 3.0 or more in at most .05 of programs.
- If τ = 0, unscaled HQ without the zero zone is this ratio for "exactly δ" against "exactly zero". So unscaled TQ without the zone is then the best test between these two.

**Limits.**

- If neither forecast is true, nothing here says that the test is best. The sum still favors, on average, the one with the larger expected log score.
- If a commitment states u > 0 and is scored on several studies, these share its error. The sum of the single log scores is then not the log of the joint density, and the result does not apply.
- With an estimated τ it holds only approximately.
- One estimate far outside a narrow forecast can decide the sum.
- "Best" is about deciding between these two forecasts. For other questions other tests are better (entry 15).

**Where the package uses it.** The log score of `qtp_compare()` and `qtp_versions()`, and `skill_log`. The package tests mean differences with clustered SEs and not with this test, which would need a known τ and independent sources.

**Source.** Known results. Neyman-Pearson lemma: Mao (2022), Theorem 1.1 (opened). Log score and Bayes factor: Gneiting and Raftery (2007), section 7.1, eq. 51 (opened).

## 15. The best test for a constant bias is not a score

**Statement.** Is a commitment too high or too low by a constant amount? Take the weighted mean of the errors e_i = y_i - δ with the weights 1/v_i, and compare it with its SE:

z = Σ(e_i/v_i)/√(Σ 1/v_i).

The two-sided z test is the uniformly most powerful unbiased test. So no unbiased test with the same error rate finds a bias of any size more often, whether it uses the CRPS, the log score, a hit rate or anything else.

**Assumptions.** All five parts of the standard setting, and an exact commitment. "Unbiased" means that the test finds a real bias at least as often as it gives a false alarm.

**Proof.**

1. Let the errors have the mean μ = -b. Their weighted mean is sufficient for μ. For any test there is one that uses only this mean and has the same power: its conditional expectation. So take T = z ~ N(m, 1) with m = μ√(Σ 1/v_i).
2. The power of a test φ(T) is a smooth function of m. For an unbiased test it is α at m = 0 and has its minimum there. So E₀[φ] = α and, from the derivative, E₀[Tφ] = 0.
3. Fix m ≠ 0. The density ratio of N(m, 1) to N(0, 1) is R(t) = exp(mt - m²/2). It is convex in t. Let k₀ + k₁t be the line that meets R at t = -c and t = c, with c = 1.96 for α = .05. Then R lies above the line exactly when |t| > c.
4. Let φ* reject when |t| > c. It also meets the two conditions of step 2. For any φ that meets them, (φ* - φ)(R - k₀ - k₁t) ≥ 0 everywhere. Take the mean under N(0, 1). The terms with k₀ and k₁ cancel, and what is left says that φ* has at least the power of φ at m.
5. φ* does not depend on m, so this holds for every m. The test that rejects at random with probability α also meets the conditions. So the power of φ* is never below α, and φ* is unbiased.

**Its power** is Φ(λ - 1.96) + Φ(-λ - 1.96) with λ = |b|√(Σ 1/v_i).

**In numbers.** Bias .10, s = .08, τ = .15, 20 studies, level .05:

| Test of the score | Pooled z test (two-sided) | Σz² (the same test as the log score, entry 16) | Mean CRPS | 95% hits |
|---|---|---|---|---|
| Two-sided, .025 in each tail | .749 | .184 | .187 | .101 |
| Only in the direction in which a bias moves the score | .749 | .269 | .272 | .101 |

A constant bias can only raise the expected z² and CRPS and lower the expected number of hits. So a user who tests one of these scores only to find a bias should reject in that direction only (second row). Σz² and the CRPS have about the same power. The pooled z test is far ahead of both in either row. (All values are calculated: normal, noncentral chi-square and binomial distributions, and numerical convolution for the CRPS. 40,000 simulated programs agree within four Monte Carlo SEs. The hit count rejects at 16 hits or fewer in both rows. A right forecast gets there in .016 of programs, not .05.)

**What it means for a user.** If your question is "is the number too high or too low?", use the pooled mean of the signed errors and its SE. That is an ordinary meta-analysis of the errors. The scores answer another question: how good was the forecast as a whole? For an exact commitment and equal predictive SDs, z is √n times the mean z that `summary()` prints. If the commitment states u, use √(1/Σ(1/v_i) + u²) as the SE. The test then asks whether the error is larger than stated.

**Limits.** If the direction of the bias is fixed in advance, the one-sided z test is better still. With an estimated τ the result is not exact; [`sim14-simple-methods`](../sim14-simple-methods/protocol.md) studies that case. A drift, or errors that differ between relations, need other tests.

**Where the package uses it.** It prints `mean_z` and the signed errors, but no test of them.

**Source.** Known result: lecture notes of the University of Washington (Statistics 581, chapter 6, Theorem 2.1, part 4) prove it for one-parameter exponential families (opened), and Mao (2022, section 3.3.3) gives the same argument (opened). The standard textbook is Lehmann and Romano, *Testing Statistical Hypotheses* (not opened).

## 16. The best test for a wrong spread

**Statement.** The value of a commitment is right, but every true predictive SD is ρ times the stated one. Then the test that rejects when Σz² is large is the most powerful test of ρ = 1 against every ρ > 1. For ρ < 1 it is the one that rejects when Σz² is small. The sum of the log scores is a constant minus ½Σz². So a test of the log score against its expected value is the same test.

**Assumptions.** Normal, independent, no selection, b = 0, u = 0, and one common factor ρ.

**Proof.** Each z_i is N(0, ρ²). The likelihood ratio of ρ against 1 is ρ⁻ⁿ exp(½(1 - 1/ρ²)Σz²). For ρ > 1 it rises with Σz², and for ρ < 1 it falls. By entry 14 the test that rejects for large (small) Σz² is most powerful, and it is the same test for every such ρ. The log score of a study is -½ log(2πσ_i²) - ½z_i².

**In numbers.** True τ .15, s = .08, 20 studies, level .05 with .025 in each tail:

| Stated τ | Σz² | Q with a pooled mean (n - 1 df) | 50% hits | 95% hits |
|---|---|---|---|---|
| .30 (too large) | .957 | .944 | .742 | .000 |
| .075 (too small) | .819 | .803 | .287 | .615 |

**What it means for a user.** The log score has no special advantage here. Σz² is Cochran's Q around the commitment instead of around the pooled mean. An ordinary Q test of the stated spread, with the pooled mean, finds nearly as much, and it stays right when the value is wrong. What counts is that the stated spread enters the test. Methods that never use the stated spread cannot find a wrong one.

**Where the package uses it.** `summary()` prints the mean z² (about 1 is right), without a test. `qtp_check()` tests hit rates and the shape of the distribution of z.

**Source.** Known result for one-sided tests when the likelihood ratio rises with one statistic: Mao (2022), Theorem 1.2 (opened).

## 17. Twice the median p-value

**Statement.** A test is repeated on B random draws from the same data, and each draw gives a valid p-value. Reject when twice the median of the B p-values is at most α. This happens by chance with a probability of at most α, however the draws depend on each other. The factor 2 cannot be made smaller in general, and the median itself is not a valid p-value.

**Assumptions.** For each draw P(p_b ≤ x) ≤ x at x = α/2 when nothing is wrong (on average over the draws is enough). Nothing about dependence.

**Proof.** Let N be the share of the draws with p_b ≤ α/2. Its mean is at most α/2. If twice the median is at most α, at least half of the draws have p_b ≤ α/2. (With an even B the median is the mean of the two middle values, and the lower of them is at most α/2.) So N ≥ ½. By Markov's inequality this has a probability of at most (α/2)/(½) = α.

*The factor 2 is needed.* Let B be even, and take the lower of the two middle values as the median. With probability α let a random half of the draws have p-values that are uniform on (0, α/2). Let all other p-values be uniform on (α/2, 1). Then each single p-value is uniform on (0, 1), so it is valid. Twice this median is at most α with probability exactly α. (For an odd B more than half of the draws are needed. For the mean of the two middle values let B/2 + 1 draws be small in the construction. The probability is then αB/(B + 1) or αB/(B + 2). In both cases it comes close to α when B is large.)

*The median itself is not valid.* Use (0, α) in place of (0, α/2), and the probability 2α in place of α. Each p-value is again valid, but the lower median is at most α with probability 2α.

**The same bound for power.** The proof uses only the mean share. So the median is at or below x with a probability of at most twice the average chance that a single draw is.

**What it means for a user.** The PIT tests of `qtp_check()` draw one row per source many times. The result does not depend on one lucky draw, and the level holds for any kind of dependence inside sources, **but only if each p-value is valid. With an estimated τ, the normal case, this can fail badly (see Limits).** The price is power. We checked the Anderson-Darling test with a known τ, 21 draws and 12 sources of 4 dependent rows each. It rejected a right forecast in .020 of 1,000 programs (Monte Carlo SE .004), where .05 is allowed.

**Limits.** Each p-value must be valid. This needs a known τ and rightly stated uncertainties.

- **With the default estimated τ the rule failed in small relations.** With 2 estimates per relation, 150 scored rows and a true τ of .15, .850 of sound programs were rejected, the highest share found. With 5 estimates per relation it was still .117. The commitments were exact and right ([record of `sim8-check-severity`](../sim8-check-severity/report/RECORD.md#found-afterwards-relations-with-few-estimates), 300 programs per cell). In the 18 layouts of the main run of sim8, 17 of them with estimated commitments, the share was at most .030. Because of the failures `pit_commitment` gives at most a note.
- The package's p-values are partly asymptotic and then only close to valid ([protocol of sim8](../sim8-check-severity/protocol.md), section 3.2).

**Where the package uses it.** `pit_commitment` and `pit_reference` in `qtp_check()`.

**Source.** Known result. Rüger (1978) gave the general rule for the k-th smallest of K p-values, as quoted by Vovk and Wang (2019), eq. 2 (Vovk and Wang opened, Rüger not). They add that for the median the factor is 2, exactly for an even K and approximately for a large odd K. Meinshausen, Meier and Bühlmann (2009, proof of Theorem 3.1) use the same step with Markov's inequality in a proof about variable selection. Their theorem is asymptotic and is not the statement of this entry (opened).

## 18. What a 95% hit rate cannot show

**Statement.** Suppose that all n later estimates fall inside the 95% interval. Under a right forecast the chance of this is .95ⁿ. It is above .025 for n ≤ 71 and above .05 for n ≤ 58. **So an exact two-sided test at .05, with .025 in each tail, can never show that intervals are too wide with fewer than 72 studies, however wide they are.** A one-sided test at .05 needs 59.

**Assumptions.** Independent studies and an exact commitment (or hits that are independent for another reason).

**Proof.** No result is more extreme in this direction than n hits out of n. log(.025)/log(.95) = 71.9 and log(.05)/log(.95) = 58.4. (`binom.test()` in R defines the second tail in another way. It rejects n hits out of n from n = 76 on.)

**In numbers.** Power of the two-sided test when the value is right and the stated SD is too large:

| Studies | 20 | 40 | 71 | 72 | 100 | 200 |
|---|---|---|---|---|---|---|
| Stated SD twice the true one: 95% hits | .000 | .000 | .000 | .994 | .991 | 1.000 |
| The same: 50% hits | .872 | .993 | 1.000 | 1.000 | 1.000 | 1.000 |
| Stated SD 1.25 times the true one: 95% hits | .000 | .000 | .000 | .355 | .237 | .679 |
| The same: 50% hits | .129 | .215 | .330 | .386 | .469 | .794 |

(The power can fall a little as n grows, because hits are whole numbers.)

**What it means for a user.** "All 20 later results fell inside the 95% interval" is no evidence that the stated uncertainty is right, and none that it is too large. To find intervals that are too wide, look at the 50% interval, at the mean z² or at the log score (entry 16). For intervals that are too narrow the 95% hit rate does better (entry 16, last row of the table).

**Where the package uses it.** `coverage_wide` in `qtp_check()` tests the 50% interval, not the 95% interval. When rows share the error of a commitment, it uses the distribution that follows from this and not the binomial one.

**Source.** Elementary.

---

## What these results do not cover

- **An estimated τ.** All formulas take it as known, except where they say that it does not matter. See [`sim5-fitted-tau`](../sim5-fitted-tau/report/RECORD.md), [`sim6-tau-by-size`](../sim6-tau-by-size/report/RECORD.md) and [`sim12-few-samples`](../sim12-few-samples/report/RECORD.md).
- **Selective publication.** See [`sim15-selection`](../sim15-selection/protocol.md).
- **Dependent studies**, for example meta-analyses that share primary studies, except in entry 17.
- **Estimates that are not normal**, except in entries 2, 4, 5, 6 (first part), 7 (expected value), 14 and 17.
- **Whole programs** with many relations, revisions and drift. See [`hq-comparison`](../hq-comparison/report/RECORD.md) and [`sim2-validation`](../sim2-validation/README.md).

Some proofs concern one study only and stay with it: the F test for dependence ([`sim10-dependence-test`](../sim10-dependence-test/protocol.md)), Meehl's index and the time trends ([`sim14-simple-methods`](../sim14-simple-methods/protocol.md)).

## Sources

**Opened** (the parts named above)

- Fishkov, A., Schweighofer, K., Ielanskyi, M., Kotelevskii, N., Guizani, M., & Panov, M. (2025). Uncertainty quantification for regression using proper scoring rules. [arXiv 2509.26610](https://arxiv.org/abs/2509.26610).
- George, E. I., Liang, F., & Xu, X. (2012). From minimax shrinkage estimation to minimax shrinkage prediction. *Statistical Science, 27*(1), 82-94. [arXiv 1203.5617](https://arxiv.org/abs/1203.5617).
- Gneiting, T., & Raftery, A. E. (2007). Strictly proper scoring rules, prediction, and estimation. *Journal of the American Statistical Association, 102*(477), 359-378. [doi 10.1198/016214506000001437](https://doi.org/10.1198/016214506000001437).
- Mao, C. (2022). *Hypothesis testing*. Lecture notes, MATH 6263, Georgia Tech. [PDF](https://cheng-mao.github.io/pdf/testing.pdf).
- Meinshausen, N., Meier, L., & Bühlmann, P. (2009). p-values for high-dimensional regression. *Journal of the American Statistical Association, 104*, 1671-1681. Read as [arXiv 0811.2177](https://arxiv.org/abs/0811.2177).
- Mukherjee, G., & Johnstone, I. M. (2012). On the within-family Kullback-Leibler risk in Gaussian predictive models. [arXiv 1212.0325](https://arxiv.org/abs/1212.0325).
- Neuenschwander, B., Weber, S., Schmidli, H., & O'Hagan, A. (2019). Predictively consistent prior effective sample sizes. [arXiv 1907.04185](https://arxiv.org/abs/1907.04185).
- Shmueli, G. (2010). To explain or to predict? *Statistical Science, 25*(3), 289-310. [arXiv 1101.0891](https://arxiv.org/abs/1101.0891).
- University of Washington, Statistics 581. Chapter 6, Testing. Lecture notes. [PDF](https://sites.stat.washington.edu/people/jaw/COURSES/580s/581/LECTNOTES/ch6.pdf).
- Vovk, V., & Wang, R. (2019). Combining p-values via averaging. [arXiv 1212.4966](https://arxiv.org/abs/1212.4966), version 5.
- Witte, E. H., & Zenker, F. (2017). From discovery to justification: Outline of an ideal research program in empirical psychology. *Frontiers in Psychology, 8*, 1847. [doi 10.3389/fpsyg.2017.01847](https://doi.org/10.3389/fpsyg.2017.01847).

**Not opened** (named from memory, from the package's notes or from a later text)

- Lehmann, E. L., & Romano, J. P. (2005). *Testing statistical hypotheses* (3rd ed.).
- Rüger, B. (1978). Das maximale Signifikanzniveau des Tests "Lehne H₀ ab, wenn k unter n gegebenen Tests zur Ablehnung führen". *Metrika, 25*, 171-178, as quoted by Vovk and Wang (2019).
- Toro-Vizcarrondo, C., & Wallace, T. D. (1968), and Wallace, T. D. (1972), on restricted estimators in regression.
- Witte, E. H. (2025). See `?qtp_hq`.
- Wu, S., Harris, T., & McAuley, K. (2007), as quoted by Shmueli (2010).
