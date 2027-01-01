# Should a first estimate count as a commitment only once it is precise enough?

This is a calculation, not a test. No protocol was fixed beforehand. Nothing is simulated: the results are proofs, closed forms, numerical integration and the bundled data. It answers the question that [`tools/literature-app-2026-12-11.md`](../../tools/literature-app-2026-12-11.md) left open, before its simulation of 72 cells is built: does a start rule still make sense for this package?

**Answer: no. Drop the rule as an option, keep one piece of advice, and do not build the simulation.**

1. **What a start rule was meant to repair is repaired already.** An imprecise first estimate that states its uncertainty has a wide forecast. Its 95% coverage and its mean z² are right on average, however imprecise it is.
2. **What the rule adds is an average of more studies, and the package scores that average already.** A pooled start is the running reference, frozen at one date. For a stable mean, a known tau and no selection, its expected skill is never above 0.
3. **It does not remove the bias of a selected literature.** Example: true mean .10, n = 230, tau .10, and a filter that persists. Nonsignificant results are published with probability w.
   - Mild selection (w = .8): the bias is small (.01) for any number of studies. Waiting for 10 studies lowers the median error by two thirds (.083 to .027), and the benchmark's own 95% interval stays nearly honest (.94).
   - Severe selection (w = .2): the bias is .071 for 1 study and for 10. The median error falls only from .094 to .072, and the benchmark looks more certain than it is: its interval holds the true mean in .94 of cases with 1 study and in .52 with 10.
4. **On the bundled data the result depends on the guessed tau.** In the TPB sheet, S2 with f = .10 leaves 0, 22 or 29 of 35 relations without a commitment when tau is guessed as .05, .10 or .20. Most of these series are short.
5. **No rule meets the criteria of the approved design in all its conditions.** We judge that what is left for a simulation would not change this answer.

## The rules

The commitment is the random-effects pool of all estimates up to the first date that meets the rule. Everything in the pool is no longer scored.

| Rule | Start when |
|---|---|
| S0 | at the first estimate (`commitment = "earliest"`) |
| S1 | 1.96 / √(Σ 1/s²) ≤ f. Sampling error only; on Fisher z this is the minimum N of the a priori procedure |
| S2 | 1.96 / √(Σ 1/(s² + τ²)) ≤ f, with a planning tau |
| S3 | 5 or 10 samples are known |

## 1. What the present scoring already gives

**The claim behind a start rule:** "An imprecise first estimate is an unfair or useless benchmark. Waiting gives a benchmark that deserves the test."

Setting: normal effects, known SEs and tau, a stable mean, no selection. v = s² + τ² is the variance of a new estimate. u² is the variance of the commitment: s₁² + τ² for one study, V₀ = 1/Σ(1/vᵢ) for a pool. V is the variance of the reference, which pools everything before the new estimate.

**A. Calibration does not depend on the start.** The error of an honest commitment at a new estimate is N(0, v + u²), and v + u² is the variance that the forecast states. So coverage is .95 and the expected z² is 1 for every u.

**B. Expected skill.** By [entry 13 of the proofs](../proofs/README.md#13-a-first-estimate-that-is-never-revised), with a pool in place of the first study:

- CRPS: [√(v + V) - √(v + u²)] / √π
- log score: ½ log((v + V) / (v + u²))

**C. No start rule can make the expected skill positive.** The pool is a part of the reference, so V ≤ V₀, and both formulas are 0 or less. At the next estimate the pool *is* the reference, and the skill is exactly 0 (checked with the package's code).

**D. The gain of waiting is a known number.** On the same later estimates it is [√(v + u₁²) - √(v + V₀)] / √π, whatever the reference. With equal precision and a start after k₀ studies that is (√2 - √(1 + 1/k₀)) / √π predictive SDs (√v). It is what averaging k₀ studies gains. It says nothing about a theory.

**E. A wrong tau is not repaired either.** With equal precision the mean z² is v(1 + 1/k₀) / [v'(1 + 1/k₀)] = v/v', where v' uses the wrong tau. The start cancels.

Equal precision, 20 studies (CRPS in predictive SDs):

| Start after | Rows scored | Mean expected CRPS skill | Same rows, first estimate | Gain | Cumulative skill at the end | Same rows, first estimate | SD of the log skill between relations |
|---|---|---|---|---|---|---|---|
| 1 | 19 | -.185 | -.185 | 0 | -3.52 | -3.52 | .354 |
| 3 | 17 | -.055 | -.201 | .146 | -.93 | -3.42 | .177 |
| 5 | 15 | -.027 | -.207 | .180 | -.41 | -3.10 | .118 |
| 10 | 10 | -.008 | -.214 | .206 | -.08 | -2.14 | .064 |

A very small first study is no exception. With n = 30, later studies of n = 200 and tau .10, its predictive SD is .249 against .147 for a pool of 3. Both have a coverage of .95.

**The curve of cumulative skill falls in a sound literature.** This is the plot `plot(fit, type = "accuracy")`. For a first estimate the expected skill per row goes from 0 at the second study to -.219 at the last of 20, with a constant truth and no filter. So the curve falls by about .2 predictive SDs per row. A pooled start removes most of this fall (table). The fall is not a decline of the theory. It is the reference that learns while the commitment stands still.

**What waiting still buys:**

- **Less luck** (last column; for a reference that knows the mean). One first study can be far off by chance, and all its later rows share this error. This matters with few relations.
- **A sharper test** of one value, because a smaller u makes misses visible.
- **A flatter curve** of cumulative skill, as above.

All three belong to *another* commitment: the pooled estimate of a later date. A user can already enter one with `commitment = "provided"`, or as a dated review in `qtp_reviews()`.

**The better remedy for "the first estimate looks bad" is its expected skill,** not another start. In the setting above, the observed skill minus the expected skill has mean 0 at every row, however imprecise the first estimate is. So a cumulative curve of this difference does not fall in a sound literature, and no row is lost. In the TPB sheet the curve of the first estimates ends at -4.8, and -6.4 is expected. `qtp_reviews()` prints this value and `qtp()` does not. From a fit:

```r
r <- subset(fit$rows, included & !is.na(skill_crps))
v <- r$se^2 + r$tau^2
mean((sqrt(v + r$ref_delta_se^2) - sqrt(v + r$commitment_sd^2)) / sqrt(pi))
```

**Does S2 with an estimated tau bias the benchmark?** The literature page feared it. Without selection it does not, if the rule uses the estimates only through an estimate of tau such as DerSimonian-Laird. Turn all errors around (y - θ becomes θ - y): tau, the weights and the start stay the same, and the error of the pool changes its sign. So its mean is 0. This needs symmetric errors and SEs that do not depend on the estimates. It fails under selection, and for rules that look at the size of the estimate.

## 2. Selective publication

A result that is not significant in the expected direction is published with probability w. By [`sim15-selection`](../sim15-selection/protocol.md), statement 1, a published estimate with SE s has the mean μ + B(s), where B(s) = √v (1 - w) φ(a) / A, a = (1.96 s - μ)/√v and A = w + (1 - w)(1 - Φ(a)).

**F. The bias of every pool lies between the smallest and the largest B(s) of its studies.** S1, S3 and S2 with a planning tau look at SEs only. Given the SEs, each estimate has the mean μ + B(s), so the pool has a weighted mean of them. More studies with the same filter and the same SEs change nothing. The bias falls only if later studies are larger or less filtered, and the pool keeps the early ones.

How strong is selection? `sim15-selection` takes w = .8 as the mild case, close to the average of its first source (.83). The weights .5 and .2 of the approved design are more severe.

| True mean (tau .10) | w | B, n = 70 | n = 230 | n = 340 |
|---|---|---|---|---|
| .10 | .8 | .010 | .011 | .010 |
| .10 | .5 | .036 | .033 | .031 |
| .10 | .2 | .097 | .071 | .062 |
| .20 | .2 | .094 | .042 | .031 |
| .35 | .2 | .049 | .007 | .004 |

**G. The stated uncertainty shrinks and the bias stays.** How much this matters depends on w. True mean .10, n = 230, tau .10, the filter persists:

| Pool of | w | Bias | Median absolute error | Own 95% interval holds the true mean | Coverage of later studies: published | all that were done |
|---|---|---|---|---|---|---|
| 1, 3, 5, 10 | 1 | 0 | .081, .047, .036, .026 | .950 | .950 | .950 |
| 1 | .8 | .011 | .083 | .949 | .949 | .949 |
| 3 | .8 | .011 | .048 | .946 | .949 | .949 |
| 10 | .8 | .011 | .027 | .940 | .949 | .949 |
| 1 | .5 | .033 | .087 | .946 | .950 | .947 |
| 10 | .5 | .033 | .037 | .860 | .949 | .942 |
| 1 | .2 | .071 | .094 | .942 | .963 | .943 |
| 3 | .2 | .071 | .078 | .861 | .962 | .926 |
| 5 | .2 | .071 | .074 | .758 | .961 | .920 |
| 10 | .2 | .071 | .072 | .524 | .959 | .915 |

The error falls, but only towards the bias. With mild selection that is a large gain, and it is again the gain of averaging. And the published record cannot show the problem: if the filter persists and sizes do not change, the mean later error of any start is 0.

**H. A start rule does not change the trend of the errors.** The slope of y - δ over time is the slope of y. So on the same rows the trend of the errors is the same for every start, whatever δ is. The same holds for the sign of the slope of scaled HQ without its zero zone, δ(y - δ/2), for every δ above 0. A later start changes the result of a trend test only because it *drops the early rows*. H is about the errors. It does not hold for the curve of cumulative skill, which a later start makes flatter (part 1).

## 3. The bundled data

Each rule was applied by year with the package's own scoring (`score_rows()`), and compared with the first estimate **on the same rows**. The start S0 reproduces `qtp(commitment = "earliest")` exactly. Moderator levels are left out of the TPB sheet. The study-level examples were scored with one row per sample; for integrated threat only published samples.

"Never" is the number of relations that never meet the rule. Arrows go from the first estimate to the rule.

| Data and rule | Moved | Never | Rows lost | Mean CRPS skill | Change (expected) | 95% coverage | Mean z² |
|---|---|---|---|---|---|---|---|
| **TPB sheet** (35 relations, 266 rows), S0 | | | | -.018 (expected -.024) | | .962 | .80 |
| S1, f .20 | 1 | 0 | .00 | -.018 → -.018 | .000 (.000) | .962 → .962 | .80 → .79 |
| S1, f .10 | 6 | 0 | .03 | -.019 → -.017 | .002 (.000) | .965 → .973 | .79 → .75 |
| S1, f .05 | 10 | 2 | .07 | -.019 → -.014 | .005 (.001) | .964 → .980 | .77 → .64 |
| S2, f .20, tau .10 | 14 | 0 | .06 | -.019 → -.015 | .005 (.001) | .964 → .976 | .78 → .65 |
| S2, f .10, tau .05 | 26 | 0 | .12 | -.020 → -.010 | .011 (.008) | .962 → .970 | .79 → .65 |
| S2, f .10, tau .10 | 13 | 22 | .31 | -.020 → -.005 | .016 (.025) | .973 → .978 | .71 → .68 |
| S2, f .10, tau .20 | 6 | 29 | .73 | -.014 → -.001 | .013 (.028) | 1.000 → .986 | .47 → .58 |
| S2, f .10, own tau | 16 | 7 | .41 | -.020 → -.006 | .014 (.014) | .943 → .968 | .97 → .90 |
| S2, f .05, tau .10 | 6 | 29 | .77 | -.013 → -.001 | .012 (.027) | 1.000 → .984 | .49 → .65 |
| S3, 5 estimates | 13 | 22 | .33 | -.020 → -.004 | .016 (.026) | .972 → .978 | .73 → .70 |
| S3, 10 estimates | 10 | 25 | .53 | -.023 → -.003 | .020 (.029) | .960 → .960 | .78 → .74 |
| **Integrated threat** (2 relations, 128 rows), S0 | | | | -.001 (expected -.021) | | .977 | .89 |
| S1, f .10; S2, f .10, tau .05; S3, 5 samples | 2 | 0 | .05 | -.001 → .003 | .004 (.012) | .975 → .967 | .90 → .98 |
| S1, f .05; S3, 10 samples | 2 | 0 | .12 | -.003 → -.003 | -.001 (.018) | .973 → .929 | .92 → 1.16 |
| S2, f .10, tau .20 | 2 | 0 | .24 | -.003 → .003 | .006 (.021) | .990 → .948 | .89 → 1.07 |
| S2, f .10, own tau | 2 | 0 | .45 | -.006 → .000 | .006 (.022) | .986 → .930 | .96 → 1.18 |
| **Intention-behavior** (1 relation, 139 rows), S0 | | | | -.199 (expected -.066) | | .871 | 2.09 |
| S1, f .10; S2, f .20, tau .10 | 1 | 0 | .01 | -.200 → -.047 | .153 (.031) | .870 → .978 | 2.09 → 1.18 |
| S2, f .10, tau .05; S3, 5 samples | 1 | 0 | .04 | -.207 → -.154 | .053 (.055) | .866 → .761 | 2.15 → 2.61 |
| S1, f .05; S3, 10 samples | 1 | 0 | .10 | -.215 → -.035 | .180 (.064) | .856 → .952 | 2.17 → 1.42 |
| S2, f .10, tau .20 | 1 | 0 | .13 | -.216 → -.017 | .198 (.065) | .860 → .959 | 2.16 → 1.26 |
| S2, f .10, own tau | 1 | 0 | .28 | -.235 → -.019 | .216 (.067) | .850 → .960 | 2.21 → 1.12 |

All rules are in `data-rules.csv`.

- **S2 depends on the guessed tau.** The own taus of the 35 TPB relations have the median .053, and 26% are .10 or more. With tau .05 every relation starts and 12% of the rows are lost. With tau .10, 22 relations never start. These are the 22 relations with at most 4 rows in the whole sheet (`tpb-series.csv`). So the number shows short series as much as a fault of the rule.
- **The gain in skill is close to the gain of averaging.** In the TPB sheet and for integrated threat the observed change is at most .004 above what D predicts.
- **The TPB benchmarks lie on average .07 above the later estimates.** With S2 and tau .10 the mean error of the remaining rows goes from -.059 to .000, so this finding is no longer in the report. With tau .05 it goes from -.069 to -.058.
- **Intention-behavior is the case for a start rule, and it also shows its danger.** The first sample (1956, r = .80) lies above the mean of the later ones (r = .51) by 1.75 SDs of the difference, p = .08. That is high, but within what it stated. Its skill is -.199 where -.066 is expected. Waiting for 10 samples helps a lot. Waiting for 5 makes coverage and z² *worse*, because the early samples are all high and the pool is more certain. It is one relation, looked at after the data were known.
- **The published reviews** (`reviews.csv`): with f = .10 on their stated SE, the review of 3 studies in the integrated-threat example fails for both threats and Ouellette and Wood (1998) fails. With at least 5 studies only the first fails. Dropping it loses 30 of 140 scored pairs. It is one of three reviews there, and one of two that can be scored.

## 4. The criteria of the approved design

**Unit.** A program has 6 relations, as in the design. Only criterion (b) depends on this.

**Cells.** The cells of the design with a constant truth and a filter were calculated, with a known tau and the middle of each range of sample sizes: three true means, four values of tau, w = .5 and .2, sizes that rise (70, then 340) or stay (230), and a filter that persists or ends after period 3. That is 96 cells per layout. We added w = .8 (48 cells per layout).

**Layouts.** The design says "as in sim2". There the first pool has 3 or 10 studies and each later period adds 10: 53 or 60 studies per relation. We added two short series of 18 studies, one by one and 3 per period.

| Criterion | Result | Decided? |
|---|---|---|
| (a) median error at least 25% lower | Met when enough studies are averaged. It needs no filter: the error of k studies falls with 1/√k. With a severe filter it gets harder. From 3 to 6 equal studies the root mean square error falls by 25% only if the bias is below .22 SDs of a published estimate | Yes, calculated. It shows averaging, not a remedy for selection |
| (b) halve the false declines, or .05 | For a trend of the errors a rule works only by dropping rows (H). If "decline" means a negative slope, no rule halves the rate of S0 in any cell. If it means a test at .05, S0 meets the criterion (.06 with the Monte Carlo margin) in 114 of 384 cells, S3 (5) in 229. For the slope of cumulative skill only the mean is known: it falls for a sound first estimate, and a later start makes it flatter (part 1) | For the errors yes. For the skill curve the mean is proved, the rate of false declines is not known |
| (c) no harm to the labels | The package prints no trajectory labels, so there is nothing to protect. The price is known: a real decline of .15 over 18 studies (tau .10) is found in one relation with a chance of .39, in .25 if 20% of the rows are lost and in .15 if 40% are. For a program of 6 relations these are .96, .77 and .44 | The criterion has lost its subject |
| (d) coverage of .93 to .97 | Without a filter .95 for every start (A). With w = .8 every pool that leaves rows to score holds it. With the weights of the design waiting does not help: S0 holds it for the published later studies in 324 of 384 cells, S2 (f .10) in 302 and S3 (5) in 299. For all later studies that were done: 302, 275 and 274 | Yes, proved and calculated |
| (e) at most 30% of the rows lost | Depends on the length of the series. S3 with 10 loses 53 or 60% of 18 studies, 20% of 53, and 10 and 12% of the study-level examples. In the TPB sheet S2 loses 6 to 77%, by f and tau | Yes, by counting. No rule passes or fails everywhere, except S3 with 5 and S1 with f .20 or .10, which always pass in these cells |

Cells in which a rule meets (a), (b), (d) and (e) together (`criteria.csv`):

| | 18, one by one | 18, 3 per period | 53: 3, then 10 | 60: 10 per period | Of 384 | w = .8, of 192 |
|---|---|---|---|---|---|---|
| S1, f .20 | 0 | 0 | 0 | 0 | 0 | 5 |
| S1, f .10 | 46 | 7 | 23 | 0 | 76 | 67 |
| S1, f .05 | 0 | 0 | 19 | 0 | 19 | 15 |
| S2, f .10, right tau | 23 | 6 | 25 | 1 | 55 | 52 |
| S2, f .10, half the tau | 33 | 7 | 26 | 0 | 66 | 58 |
| S2, f .10, twice the tau | 18 | 8 | 19 | 2 | 47 | 39 |
| S2, f .05, right tau | 0 | 0 | 12 | 4 | 16 | 12 |
| S3, 5 studies | 47 | 21 | 42 | 0 | 110 | 96 |
| S3, 10 studies | 0 | 0 | 42 | 0 | 42 | 31 |

- No rule meets them in all cells, and none in more than 47 of the 96 cells of one layout. The best overall is the plain count of 5 studies.
- **S2 with a planning tau is a count of studies.** With equal SEs it starts at k ≥ 3.84 (τ² + s²) / f². So it adds a tau that one must guess and an f that no source warrants. By the design's own rule the simpler S3 would be preferred.

**What only a simulation could still show:**

- the size of these effects when tau is estimated from few rows. A to D assume a known tau, and E covers a wrong tau for equal precision only;
- the bias of S2 with an estimated tau under selection;
- how often the curve of cumulative skill is read as a false decline.

We judge that none of them would turn the answer. The first two change sizes, but what a rule adds stays an average of more studies. For the third, the expected skill removes the fall without losing rows. This is a judgement and not a proof.

## 5. Recommendation

| Option | Recommendation | Reason |
|---|---|---|
| S1 as an option | Drop | Does little where first estimates are meta-analyses. Ignores tau |
| S2 as an option | Drop | A count of studies in disguise. f and tau have no warrant. What it gains is the gain of averaging (D). In the TPB sheet 0 to 29 of 35 relations stay without a commitment, by the guessed tau |
| S3 as an option | Drop | Averaging, which the reference already does. Can make things worse (intention-behavior, 5 samples) |
| The simulation of 72 cells | Do not build | See part 4 |
| Advice in the help page | Write | A possible text is below |
| Expected skill of a first estimate in `summary()` of `qtp()` | Consider as an issue of its own | It answers the worry behind this issue and explains the falling curve, and it loses no rows. The formula is proved, and all its columns are in `fit$rows` |

Possible text for `?qtp_founders`:

> An imprecise first estimate is a fair commitment: its uncertainty widens its forecasts. Expect a negative skill from it, and a falling curve of cumulative skill, also when nothing is wrong. To ask how well the evidence of a later date did, enter the pooled estimate of that date as a commitment of its own. Put its sampling SE in `delta_se`: the square root of the sum of a²s², where a are the weights of the pool (they sum to 1) and s the SEs of its estimates. Do not enter the random-effects SE, because `qtp()` adds the share of τ² itself. Put all sources of the pool in `anchor_id` and its last year in `anchor_year`. Fix the date before you see the scores. Waiting for more studies does not remove the bias of a selected literature.

Checked with the intention-behavior data and the start at 10 samples (a gate of `run.R`). With the sampling SE the package gives a `commitment_sd` of .080 and the skill and coverage of this study. With the random-effects SE τ² counts twice: `commitment_sd` is .110 and coverage .960 in place of .952. The package gives a pool of k sources the share 1/k of τ². That is exact for equal weights only. This study used the exact share Σw²/(Σw)².

## Limits

- Made after the data were known. The data results describe three examples. They are no test of the rules.
- Parts 1 and 2 use normal effects, known SEs and a known tau. Part 2 has one form of selection (one-sided, at p = .05).
- Part 4 takes the middle of each range of sample sizes, so it does not reproduce the design draw by draw. The design's check of the slope of cumulative HQ or accuracy was replaced by a trend test of the errors. HQ is a legacy index, and for the slope of cumulative skill only the mean was calculated.
- The cells with a changing truth were not calculated for (a), (d) and (e). There a pool also mixes old and new values, which speaks against waiting.
- The contrast S4 of the design (only studies with enough power) was not examined. It aims at bias and not at precision, so it is another question.
- The pools treat the estimates as independent. The TPB rows are meta-analyses that share studies, and some papers of the other examples give several samples. So the stated uncertainty of the pools is too small there.
- In the TPB sheet tau comes from few rows in most relations. "Own tau" also looks at later rows.

## Files

`run.R` makes every number and takes under two minutes with 3 processes. It installs nothing. Its 14 gates compare the formulas with `qtp_accuracy()`, the grid with closed forms, the start S0 with `qtp()`, and the advice with this study. All passed.

```sh
Rscript --vanilla studies/start-rule/run.R [output folder] [workers]
```

| File | Content |
|---|---|
| `expected-skill.csv`, `small-first-study.csv` | Part 1 |
| `inflation.csv`, `waiting.csv`, `price.csv` | Part 2: B(s), pools of 1 to 17 studies, the chance to find a real decline |
| `selection-cells.csv`, `criteria.csv` | Part 4: every cell with a filter and every start, and the counts |
| `data-rules.csv`, `tpb-series.csv`, `first-estimates.csv`, `reviews.csv` | Part 3 |
| `numbers.csv` | Single numbers of this text that stand in no other table |
| `gates.csv` | The gates |
