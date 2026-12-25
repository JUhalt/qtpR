# hq-comparison: how well do HQ and TQ rank programs by the accuracy of their predictions?

Written on 2026-12-24, before `analysis.R` compared any program. The rules below are fixed.

**This is a reanalysis, not a confirmatory study.** It uses the simulated programs of [`sim2-validation`](../sim2-validation/PROTOCOL-AMENDMENT.md). The authors know earlier tables of the same output. In particular they know that HQ ranked large programs with poor predictions above small programs with good ones in .88 to .999 of matched sets, and the CRPS in .01 (`sim2-validation/RESULTS.md`, "Rank reversals"). That table shows only the pairing that is worst for HQ. This study adds the pairings that are fair to HQ or favor it, and trends, without any label or cut-off.

## Question

Take two research programs. One predicts more accurately. How often does each score rank it higher? And if the predictions of one program improve more over time, how often does the trend of each score show it?

HQ was made for another question: does the evidence favor the prediction over an effect of zero? A low rate here is no fault in answering that one. The study asks what a reader may conclude about accuracy.

**Witte's own reading.** The help pages and the README of the package record the following about Witte (2025), <https://doi.org/10.1027/2151-2604/a000606>; the article was not read again for this study. HQ is the likelihood ratio of the predicted effect against zero, once it passes Wald's criterion. TQ is the sum of HQ over the hypotheses of a theory. Rising TQ over time is one of five marks of a progressive program. Two others are how close the predicted effects come to the observed ones, and how well the theory predicts future events. So accuracy has marks of its own in his framework, and he does not offer rising TQ as a measure of accuracy. This study tests what rising TQ adds about accuracy, not his framework as a whole.

## What needs no simulation

`exact.R` calculates this part. One row has the true effect θ, the prediction δ, the error b = δ - θ, the SE s and the between-study SD τ. The estimate is y ~ N(θ, V) with V = s² + τ². The criterion is left out until point 6. "Scaled" means times s².

1. **On the same data, scaled HQ is an accuracy score.** Scaled HQ is y²/2 - (y - δ)²/2. For two predictions of the same estimates the first term cancels. The difference in scaled HQ is then exactly half the difference in squared error. HQ can mislead only when the programs have different data.
2. **Two programs, different data.** The expected scaled HQ is (θ² - b²)/2. Let program A be the more accurate one, with equal SEs.
   - Equal effects: the expected HQ always ranks A higher.
   - A has the larger effects: the same.
   - A has the smaller effects: the expected HQ ranks A lower whenever θ_B² - θ_A² > b_B² - b_A². An exact prediction of an effect of .20 gets .0200. A prediction of .74 for an effect of .40 gets .0222.
3. **Unscaled HQ** is divided by s². It can rank A lower even with equal effects, when the studies of A are less precise.
4. **Accuracy scores** of a row depend on b, s, τ and the stated uncertainty, never on θ. With equal s, τ and stated uncertainty, the expected CRPS, log score and squared error always rank A higher. They have a weakness of their own: with unequal s or τ they can rank A lower, because a right prediction in a noisy field has an expected CRPS of √(V/π).
5. **Trends.** The expected scaled HQ changes by half of (change of θ² minus change of b²).
   - Constant effects and revised predictions: HQ moves the right way.
   - A prediction δ > 0 that is never revised: expected HQ is δ(θ - δ/2), which rises with θ. If the effect moves away from a prediction toward zero, HQ falls, which is right. If it moves away from the prediction upward, HQ rises while the error grows, which is wrong.
   - Cumulative TQ rises in expectation as long as the prediction does better than zero (|b| < |θ|). That says nothing about whether the error changes.
6. **The criterion** gives a row the score 0 when the log likelihood ratio is within ±2.944. In studies with θ = 2s and no heterogeneity the expected HQ is then highest for a prediction 1.22 times the true effect (1.38 times if refuted predictions are not subtracted). From θ = 4s on the best prediction is within 1% of the true effect.
7. **Noise, equal effects.** The variance of scaled HQ is δ²V, that of half the squared error V²/2 + b²V. So HQ ranks two programs with equal effects *more* reliably than the squared error if and only if θ² + θ(b_A + b_B) < V/2: small effects, noisy studies, predictions that are too low. With 30 rows per program, errors of .05 and -.10, s = .12 and τ = .15, HQ is right in .831 of cases at θ = .05 and the CRPS in .686. At θ = .40 HQ is right in .578 and the CRPS still in .686.

The reanalysis covers what this leaves open: how much this matters in whole programs with many relations, unequal SEs, estimated τ, the criterion, revisions and drift.

## Programs

The first 20 programs of each cell of sim2: 960 cells of study 2b (ten scenarios), 384 cells of 2bh (four scenarios held out in sim2) and 144 cells of 2a (constant accuracy, or true effects that drift toward zero or away from it). In all 29,760 programs.

The stored files hold scaled HQ, the CRPS and skill, but not unscaled HQ (Witte's own form), the log score, or the mean absolute error of the predictions. So the programs are drawn again from their stored seeds with the unchanged generators of sim2, and scored with the current package. Gate 2 checks that they are the same programs.

- **Rows.** `study`: each primary sample counts once. `meta`: each review (checkpoint) is a row, as in the original analyses. In both, a prediction is scored only on rows that came after it and did not set it (holdout `later`).
- **True accuracy.** The mean of |δ - true mean effect| over the scored rows of a program. Its trend is the least-squares slope of the period means over the periods. Pairs with equal truth do not count.

## Scores

Higher is better in all of them; error scores are reversed.

- **HQ, mean per test:** `hq` (signed, unscaled: Witte's form with his subtraction), `hq_positive` (without the subtraction), `hq_scaled` (as `hq`, times s²), `hq_no_criterion` (scaled, without the criterion).
- **TQ:** `tq` and `tq_scaled` (sum over all rows), `tq_slope` and `tq_scaled_slope` (slope of the cumulative TQ over the periods: "rising TQ"), `tq_accumulated` (log likelihood ratios summed per relation, then the criterion, as in the worked example of Witte and Zenker, 2017). For trends also `tq_change` and `tq_scaled_change`: does TQ rise faster over time?
- **Accuracy:** `crps`, `skill_crps`, `log_score`, `skill_log`, `absolute_error`, `squared_error`.
- `similarity`: the share of rows with a predicted effect of .80 to 1.20 times the observed one, the index of closeness of Witte, Stanciu and Zenker (2022) as recorded in row SCO-052 of `tools/decision-register.csv`. It has no rule.
- For explanation only: `expected_hq` and `expected_crps`, the expected scores for the true effects (points 2 and 4), and `crps_true_tau`.

## Pairs

- `same setting`: both programs have the same τ, precision, number of reviews and overlap. All pairs of all ten scenarios, both sizes of effects and both kinds of founders. `any setting`: programs of all settings in random order.
- **Three sets that together hold every pair**, by the root mean square of the true effects over the scored rows. `equal effects`: they differ by at most .01. `better has larger effects`: the pairing that favors HQ. `better has smaller effects`: the adverse one. For trends the sets use the change of the effects over the five steps between periods, with the same .01.
- The size of the true difference: below .02, .02 to .05, .05 to .10, above .10. The limits .01 and these are conventions.

**Measures.** The share of pairs in which the score ranks the better program higher (ties count one half; .5 is chance), and the Spearman correlation with the truth inside a setting, both for levels and for trends. Twice the share minus one is Kendall's rank correlation over the same pairs, without the tied truths. Monte Carlo SEs come from ten independent tenths of the programs.

**Two other truths, chosen to suit HQ:** `relative`, the error divided by the size of the effects, and `gain`, the mean of θ² - b². HQ should win on `gain`, because that is what it estimates.

**Study 2a:** pairs of scenarios (constant, toward zero, away from zero) within a cell of the other factors.

**Check:** programs 21 to 220 of each 2b cell, from the stored columns only (review rows, scaled HQ and TQ, CRPS, skill, absolute error). The truth there is the root mean square error, the only one stored.

## Rules

1. *Does HQ mix accuracy with the size of the effects?* For each HQ and TQ form, same setting. It carries information on accuracy if its share is above .5 in pairs with equal effects (minus two SEs). The size of the effects turns its ranking round if its share is below .5 in pairs in which the better program has smaller effects (plus two SEs). The claim "it mixes accuracy with the size of the effects" stands for a form only if both hold. If only the second holds, the form carries no such information. If the second fails, the claim is dropped for that form.
2. *Which ranks accuracy better?* In each set of pairs the best HQ or TQ form, chosen after the run, meets one accuracy score chosen now: `crps` in the same setting, `skill_crps` in any setting. This choice favors HQ. A difference counts if it exceeds .02 (a convention) and two SEs. Every set in which HQ wins is named at the top of the RECORD.
3. Rules 1 and 2 apply to levels and to trends, and to `study` and `meta` rows, separately. Study 2b decides. 2bh shows whether the result holds in other scenarios.
4. If the check gives another verdict under rule 1 for scaled HQ, the RECORD says so and rule 1 is open for that form.

This study decides no default of the package. It decides which sentences on HQ and TQ the documentation and a paper may use.

**Expected from the calculation:** HQ above .5 with equal effects, but below the CRPS where the effects are large; HQ level with the CRPS or above it where the better program has larger effects; scaled HQ below .5 where it has smaller ones; in 2a the trend of HQ right for drift toward zero and wrong for drift away; the slope of cumulative TQ near .5 for trends; HQ best on `gain`.

## Gates

1. No cell fails.
2. Every redrawn program gives the stored values of 18 quantities (scaled HQ, TQ, CRPS, skill, errors and coverage, as means and by period) within 1e-9, with the same missing values.
3. In every scenario, the means of `hq_no_criterion` and of the CRPS with the true τ meet their expected values for the true effects (|z| < 4, study rows).
4. A planted score equal to the truth is right in all pairs, and a random one in half of them (within four SEs), in each of the three sets.

If a gate fails, no table is made.

## What was seen before

The code was tested with programs of the calibration streams of sim2, which this study does not use. That test printed the gates and the time. Its tables used scores shuffled over the programs, so that they showed nothing.
