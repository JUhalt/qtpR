# What if the stated uncertainty or the date of a commitment is wrong?

This is a calculation, not a test. No protocol was fixed beforehand. Most results are formulas, checked against `qtp_accuracy()`. A few points were run through the package itself.

**Short answers**

1. **A stated SD that is too wide** never gains on average in the CRPS skill or the log skill, if the theorist's own SD is right. The price of a doubled SD in the main example is .0005 CRPS per study for a true SD of .05 and .0034 for a true SD of .10. The first is small. The second is as large as the whole expected skill of the exact truth (.0033). The 95% coverage hides a too wide SD. The mean z² shows it best, but only with many relations: to find a doubled SD with a chance of .80 it takes 23 relations of 20 studies (true SD .05) or 13 (true SD .10). The check `coverage_wide` of `qtp_check()` can hardly find it with any number of relations.
2. **Two groups of outputs can reward a too wide SD.** The columns `excess_*` and `p_stable_*` compare a value with what its own stated SD promises, and a wide SD promises little. The Bayes factor sum uses the stated SD but not τ, so a too wide SD can stand in for the missing τ.
3. **No stated SD (SE 0)** costs .0001, .0009 and .0077 CRPS per study for a true SD of .05, .10 and .20. With a spread of a single study of .141 the 95% coverage falls to .94, .89 and .74.
4. **A wrong date can create false skill.** If a number was fitted to more than half of the scored studies, it earns more expected skill than the exact truth would. qtpR cannot check whether a date is true. Leaving out the studies that the number had seen removes all of the false skill. In `qtp()` a user can do this by listing them in `anchor_id`.
5. **Two versions with a stated SD:** with equal SDs the paired test asks which value is closer, and the SDs do not change its level. With unequal SDs "no improvement" means equal scores, not equal closeness.
6. **Unfavorable: the paired test of `qtp_versions()` rejects too often in two situations.**
   - Unequal SDs. With one relation and a known τ, in one example, the log-score test rejects in 17%, 13%, 10% and 8% instead of 5% with 5, 10, 20 and 40 studies, nearly always in favor of the narrower version. The CRPS test rejects in 9%, 6%, 6% and 5%. With 6 or 35 relations and a known τ the rates are 5% to 8% (log) and 5% (CRPS). With an estimated τ neither score is safe in every case. In the worst stored cells with one relation the CRPS test rejects in 9%, 10% and 11% with 10, 30 and 100 studies, the log-score test in 8%, 6% and 6%.
   - Several relations, τ estimated for each (the default) and SEs clustered by source (also the default). For the log score with equal SDs the rates are 6% to 10% with 5 to 30 studies per relation. With unequal SDs the worst of 42 stored cells (8 relations with the same errors, 10 studies each) has 26% for the CRPS and 22% for the log score. Clustered by relation the rates are 2% to 6%.

## Assumptions and symbols

- A later study reports y ~ N(θ, V) with V = s² + τ². The studies are independent. τ is known, unless the text says otherwise.
- A commitment has a value δ, an error b = δ − θ and a stated SD u. It forecasts N(δ, P) with P = V + u².
- "Honest" means: over the errors that the theorist expects, b ~ N(0, u₀²), and u = u₀. Then y − δ has the variance T = V + u₀².
- The reference is the mean of the k earlier studies, updated after each study: P_ref = V(1 + 1/K) with K studies so far. All studies have the same V here.
- Main example: s = .10 and τ = .10 (V = .02, so one study has an SD of .141), k = 5 earlier and n = 20 later studies.

Here φ and Φ are the density and the distribution function of the standard normal, and q = 1.96 or .674. A(b, w) is the mean of |x| for x ~ N(b, w): A = √w·2φ(b/√w) + b(2Φ(b/√w) − 1).

| Quantity | For a given error b | Averaged over b ~ N(0, u₀²) |
|---|---|---|
| Expected CRPS | A(b, V + P) − √(P/π) | √(2(T + P)/π) − √(P/π) |
| Expected log score | −½ log(2πP) − (V + b²)/(2P) | −½ log(2πP) − T/(2P) |
| Mean z² | (V + b²)/P | T/P |
| Coverage, half-width q√P | Φ((q√P − b)/√V) − Φ((−q√P − b)/√V) | 2Φ(q√(P/T)) − 1 |

The formulas for the scores and z² agree with `qtp_accuracy()`, integrated numerically over y, to within 1e-15. The 95% coverage agrees to within .002, which is the error of the grid; the script stops if a difference is larger. The 50% coverage has the same formula and was not compared in this way.

## 1. A stated SD that is too wide or too narrow

### The price

The expected score is best for u = u₀. This is propriety (Gneiting & Raftery, 2007). The price of any other u is

- log score: ½(ρ − 1 − log ρ) with ρ = T/P;
- CRPS: √(2(T + P)/π) − √(P/π) − √(T/π).

| True SD | Stated / true | Price, CRPS | Price, log | 95% coverage | 50% coverage | Mean z² |
|---:|---:|---:|---:|---:|---:|---:|
| .05 | 0 | .0001 | .004 | .935 | .475 | 1.13 |
| .05 | 1 | 0 | 0 | .950 | .500 | 1.00 |
| .05 | 2 | .0005 | .019 | .976 | .564 | .75 |
| .05 | 4 | .0063 | .178 | .999 | .729 | .38 |
| .10 | 0 | .0009 | .047 | .890 | .418 | 1.50 |
| .10 | 1 | 0 | 0 | .950 | .500 | 1.00 |
| .10 | 2 | .0034 | .097 | .994 | .660 | .50 |
| .10 | 4 | .0286 | .479 | 1.000 | .901 | .17 |

How large is that? There are two yardsticks.

- The whole CRPS. The honest commitment has an expected CRPS of .085 (true SD .05) or .098 (true SD .10). A doubled SD costs 0.6% or 3.5% of it.
- The skill. The exact truth earns only .0033 per study in this example. A doubled SD costs a seventh of that (.0005) if the true SD is .05, and all of it (.0034) if the true SD is .10.

Propriety holds. But it protects little against a doubled SD when the true SD is small against the spread of a single study. All ratios are in `stated-sd.csv`.

### When a wide SD helps

For one value with a given error, the wider of two stated SDs u₁ < u₂ has the better expected log score exactly when

b² > P₁P₂ log(P₂/P₁)/(P₂ − P₁) − V.

The best SD in hindsight is |b| itself for the log score, and a little more than |b| for the CRPS (.051, .105, .224, .470 for errors of .05, .10, .20, .40).

| Honest SD | Wide SD | The wide SD scores better above an error of (log / CRPS) | How often the honest theorist misses by that much (log / CRPS) |
|---:|---:|---:|---:|
| .05 | .10 | .077 / .075 | .125 / .132 |
| .05 | .20 | .124 / .125 | .013 / .013 |
| .10 | .20 | .147 / .140 | .142 / .161 |

So the wide SD scores better only when the value missed by more than 1.4 to 2.5 times its true SD. **This is what a proper score must do:** it rewards the wide SD when the miss was large. In 12% to 16% of cases the honest SD was right and the miss was chance, and a doubled SD still scores better. On average the honest SD wins. A wide SD does not make a wrong value good. An error of .20 has negative expected skill for every stated SD (`stated-sd-by-error.csv`), and the mean z keeps the sign of the error.

A too wide SD also covers an error in the 95% coverage. An error of .10 with a stated SD of .10 gives a coverage of .954 and a mean z² of 1.00. The mean z of −.58 still shows the miss.

### What shows a too wide SD, and what hides it

| Output | A too wide SD |
|---|---|
| Mean z² (`summary(fit)`, `qtp_report()`) | Shows it best: its expected value T/P falls below 1. But it needs many relations (next table), because all studies of a relation share one error. If the stated SD is right, the mean z² of one relation of 20 studies has an SD of .56 (stated .10) or .97 (stated .20) |
| 50% coverage | Shows it better than the 95% coverage, with the same limit. `summary(fit)` does not print it; `fit$rows$covered_50` has it |
| Log skill | Shows it in part. One number cannot tell a wide SD from a wrong value |
| CRPS skill | Nearly hides a doubled SD if the true SD is .05: with six relations the chance that the 95% interval of the skill lies below zero rises from .08 to .10. If the true SD is .10, it rises from .68 to .93 (one relation: .21 to .36). Like the log skill, it does not say why the skill is low |
| `coverage_wide` of `qtp_check()` | Can hardly show it, with any number of relations (next table) |
| 95% coverage, and the sentence on it in "In plain words" | Hides it. It can only rise to 1 |
| `founder_deviation` of `qtp_check()` | Hides it. The stated SD is part of its denominator |
| Bayes factor sum (`summary(fit)`; columns `log_bf`, `bf_scaled`) | Can reward it (below). It uses the stated SD, but not τ |
| HQ and TQ | Do not use the stated SD. A wide SD gives them no gain. An honest one gets no credit |

How often a stated SD is found too wide, with 1 / 6 / 12 relations of 20 studies (exact, known τ, `too-wide-found.csv`). `coverage_wide` gives a note if one relation has p < .025, and a warning if this also holds after Holm's adjustment. The mean z² counts as too low when it lies below the 2.5% point of its distribution under the stated SD.

| True SD | Stated / true | `coverage_wide`: a note or a warning | `coverage_wide`: a warning | Mean z² too low |
|---:|---:|---:|---:|---:|
| .05 | 1 | .024 / .136 / .254 | .024 / .010 / .020 | .025 / .025 / .025 |
| .05 | 2 | .030 / .165 / .303 | .030 / .011 / .021 | .041 / .186 / .443 |
| .05 | 4 | .072 / .363 / .594 | .072 / .014 / .028 | .076 / .909 / 1.000 |
| .05 | 10 | 0 / 0 / 0 | 0 / 0 / 0 | .180 / 1.000 / 1.000 |
| .10 | 1 | .018 / .105 / .199 | .018 / .006 / .013 | .025 / .025 / .025 |
| .10 | 2 | .045 / .242 / .426 | .045 / .009 / .017 | .047 / .367 / .798 |
| .10 | 4 | 0 / 0 / 0 | 0 / 0 / 0 | .091 / .993 / 1.000 |
| .10 | 10 | 0 / 0 / 0 | 0 / 0 / 0 | .221 / 1.000 / 1.000 |

- **`coverage_wide` tests each relation by itself, so more relations do not make it stronger.** They give more notes, but they also give more notes when the SD is right. For a warning, the smallest p-value is multiplied by the number of relations.
- **With 20 studies per relation, it can never find an SD that is far too wide.** The test allows for the shared error that the stated SD claims. A very wide SD claims a very large shared error, and then even 20 of 20 studies inside the 50% interval are no surprise. The smallest possible p-value is .14 for a stated SD of .50, .07 for .40 and .32 for 1.00.
- **More studies per relation help only a little.** With unlimited studies one relation gives a note in .050, .100 or .246 of cases for an SD that is 2, 4 or 10 times too wide (.025 for an honest SD). Six relations then give a warning in .049, .096 or .225. With 100 studies per relation a tenfold SD of .50 gives a note in .178 of relations, but no warning with six relations. A tenfold SD of 1.00 is still never found.
- The rule was checked against `qtp_check()` itself: in 130 programs with a supplied τ it gave the same answer as the package. In 45 of them the stated SD was tenfold. The package never gave a note there, not even in the 5 programs in which all 20 studies of one relation lay exactly on the commitment.
- A test that qtpR does not have would add the counts of all relations and test the sum. It would find a doubled SD in .115 and .262 of programs with 6 and 12 relations (true SD .05) and in .299 and .686 (true SD .10).
- **The mean z² uses all relations, but qtpR prints no test of it.** If the stated SD u is right, the mean z² of R relations of n studies is distributed as [V·χ²(R(n − 1)) + (V + n·u²)·χ²(R)]/(R·n·P), with two independent chi-squared variables. To find a doubled SD with a chance of .50 it takes 14 relations of 20 studies (true SD .05) or 8 (true SD .10). For a chance of .80 it takes 23 or 13. With 5 relations the chances are .15 and .28.

### Where a wide or a narrow SD does pay

- **`excess_crps_gain`, `null_mean_crps`, `p_stable_crps` and their log versions.** They ask: is the score better than the stated uncertainties promise? This difference is not a proper score. For the value alone its mean is 2√(P/π) − √(2(T + P)/π) for the CRPS, which grows without limit in u, and ½ − T/(2P) for the log score. A useless SD of .50 has an expected excess of .155 CRPS (true SD .05). In draws with a known τ, `p_stable_crps` against the reference then calls the value better than expected in 2.4%, 4.1%, 7.1% and 12.9% (stated 1, 2, 4 and 10 times the true SD, n = 20; 2.5% is right). With n = 100: 2.5%, 4.4%, 8.3%, 20.7%. A too wide SD never counts against the value here: the opposite result falls from 2.6% to 0. This is correct by the definition of these columns, but it must not be read as "the theory did well".
- **The Bayes factor sum.** `qtp_hq()` compares N(δ, s² + u²) with N(0, s²). This is a difference of two log scores, but without τ. Its mean per study is −½ log((s² + u²)/s²) − (V + u₀²)/(2(s² + u²)) + (θ² + V)/(2s²). It is highest for s² + u² = V + u₀², that is for u = √(τ² + u₀²) and not for the honest u = u₀. Only without heterogeneity (τ = 0) is the honest SD the best. Main example with a true effect of .30: for a true SD of .05 the best stated SD is .112. The honest SD has a mean log Bayes factor of 4.49 per study, the doubled SD 4.59, so doubling pays. For a true SD of .10 the best is .141, and the honest and the doubled SD have nearly the same mean, 4.40. A far too wide SD loses (tenfold: 3.83 and 3.18). The column `bf_misleading` marks one effect of a wide SD, a Bayes factor in favor of δ although the study is closer to zero. In this example it marks few rows: .7% for the honest and 1.7% for the doubled SD (true SD .05), 2.3% and 3.1% (true SD .10).
- **The verdict "the 95% interval of the skill lies above zero".** Here a too narrow SD pays. With one relation and a true SD of .10 the chance is 2.0% for SE 0, .3% for the honest SD and 0 for the fourfold SD. With six relations it is at most .1% in all three cases. A rule that counts only who wins is not proper, even when the score is. Witkowski et al. (2021, section 3.2) show the same for contests that only the best forecaster wins.

## 2. No stated SD (SE 0)

Then P = V. With x = u₀²/V the price is ½(x − log(1 + x)) for the log score and √(2(T + V)/π) − √(V/π) − √(T/π) for the CRPS. The mean z² is 1 + x.

| True SD | Price, CRPS | Price, log | 95% coverage | 50% coverage | Mean z² | Chance that SE 0 scores better than the honest SD (CRPS / log) |
|---:|---:|---:|---:|---:|---:|---:|
| .05 | .0001 | .004 | .935 | .475 | 1.13 | .51 / .51 |
| .10 | .0009 | .047 | .890 | .418 | 1.50 | .49 / .49 |
| .20 | .0077 | .451 | .742 | .303 | 3.00 | .45 / .43 |

SE 0 is better in about half of the single cases, by a little, and worse in the other half, by more. So one good score with SE 0 says nothing about whether SE 0 was honest.

The same coverage formula, averaged over the settings of the stored simulation `sim3-defaults/SCO-016`, gives .928, .869 and .718. The simulation found .928, .867 and .715 with a tau estimated by default.

## 3. A wrong date

The commitment is the mean of M = k + m studies: all k earlier ones and the first m of the n later ones. It is dated before those m. Its stated SD is the right SE of that mean, √(V/M). A seen study is closer to the mean than a new one: y − δ has the variance V(1 − 1/M) for a seen study and V(1 + 1/M) for a new one.

Expected log skill per study, with equal V and known τ:

m/(n(M + 1)) + log((k + n)/k)/(2n) − ½ log(1 + 1/M).

The exact truth (b = 0, SE 0) earns log((k + n)/k)/(2n). An exact value with an error b earns b²/(2V) less. So the wrongly dated number beats the exact truth when m/n > ½(M + 1) log(1 + 1/M), which is a little more than ½. If the number is stated with SE 0, the limit is m > n/2 exactly. For the CRPS the smallest such m is n/2 or n/2 + 1 in all nine layouts that were calculated (n = 10, 20, 40 and k = 2, 5, 20).

Expected CRPS skill, k = 5, n = 20 (the exact truth earns .0033):

| Seen studies m | Skill, all 20 | Same as an exact value, rightly dated, with an error of | First m studies | Studies after them | 95% interval above zero, 1 relation | 6 relations |
|---:|---:|---:|---:|---:|---:|---:|
| 0 (honest) | −.0043 | .44 SD | – | −.0043 | .012 | .003 |
| 1 | −.0025 | .38 SD | .0140 | −.0033 | – | – |
| 2 | −.0011 | .33 SD | .0125 | −.0026 | .032 | .037 |
| 5 | .0013 | .22 SD | .0096 | −.0014 | .071 | .239 |
| 10 | .0033 | 0 | .0071 | −.0006 | .127 | .760 |
| 20 | .0049 | none is good enough | .0049 | – | .192 | .994 |

"SD" is the SD of one study, .141 here. The last two columns are 10,000 draws. More k and n are in `dates.csv`.

- **The gain is small per study but systematic.** With one relation it is rarely "significant". With six relations tuned to half of the studies, it is in 76% of cases.
- **More earlier evidence makes it smaller.** With k = 20 and all 20 later studies seen, the false skill is .0024.
- **The skill falls after the seen studies, but this pattern is no proof.** With five seen studies the expected skill is .0096 in them and −.0014 after them. The exact truth stays positive in both parts (.0057 and .0025). But the skill of every honest value falls too, because the running meta-analysis improves with every study. An honest exact value with an error of .25 to .38 SDs of one study shows the same signs: with .30 it earns .0022 in the first 5 studies and −.0011 in the next 15. Of theory values with an honest SD of .05, 20% have such an error (18% for a split after 10 studies). The expected fall is larger for the tuned number: .0110 against .0033 for every honest value. In one relation this difference is hard to see, because the fall has an SD of .009 (tuned) and .014 (exact truth).
- **HQ suffers less in relative terms.** The expected log likelihood ratio per study, before any threshold, changes from (θ² − V/M)/(2s²) for a new study to (θ² + V/M)/(2s²) for a seen one: from 4.30 to at most 4.54 for θ = .30. It is large with either date, so it does not show whether a number was tuned.

**What the package records and checks now.** `anchor_year` (or `year` and `cutoff_year` in a reviews sheet) is typed in by the user. qtpR checks that it is a whole, plausible year, and it names scored rows whose commitment has no year. It cannot check that a year is true. For the studies that a number had seen, `qtp()` and `qtp_reviews()` differ:

- **`qtp()` can leave them out, also for a theory value.** `anchor_id` takes several source IDs, separated by semicolons. The listed sources are not scored under `holdout = "source"` (the default) or `"later"`. This was run (part 3g of the printout): a theory value dated 2005 with `anchor_id = "s6;s7;s8;s9;s10"` lost exactly these five studies, and its commitment SD stayed the same. For an empirical commitment the SD does change, because it then takes a share of τ². A misspelled ID gives a warning for an empirical commitment but none for a theory value: the study is then scored.
- **`qtp()` has a column for the document.** `anchor_rationale` is meant for documentation. qtpR does not check it. A reviews sheet has no such column, but it keeps further columns that a user adds.
- **`qtp_reviews()` can do it only for a published review.** There `pooled_in` lists the seen studies, and they are not scored. For a theory row `pooled_in` is ignored, with an issue, and `cutoff_year` cannot be later than `year`.

**What a user can do.**

1. In `qtp()`, list the later studies that the authors knew in `anchor_id`, separated by semicolons. They are then not scored. This removes the false skill and costs no other study. Then compare the number of rows under "founding source" in the printed fit with the number of listed studies, because a misspelled ID gives no warning.
2. Date a value by the first public document that prints it, and record that document and the page in `anchor_rationale`.
3. Set `holdout = "later"` for theory values. The default `"source"` also scores studies of the commitment's own year.
4. If it is not known which studies the authors had seen, or in a reviews sheet, use the year of the last study they could have known. This also drops studies that they did not know.
5. As a sensitivity check, move the date forward by the usual delay between a result and its publication. A tuned value loses its false skill if the new date lies after the last study it had seen. The skill of an honest value is then still an honest forecast score, but it is expected to be lower: .0033 for the exact truth with all 20 studies, .0025 after the first 5, .0021 after the first 10. So a lower skill alone does not show that a value was tuned.
6. Report the skill before and after the document appeared, with the same limit.

## 4. Two versions with a stated uncertainty

### Equal stated SDs (and equal SEs)

The gain of version B over version A in the log score is, for one study, (δ_B − δ_A)(2y − δ_A − δ_B)/(2P). It is linear in y. So:

- the paired test is exactly the t test of "the mean of the later studies equals the midpoint of the two values". The run shows the same t for both (−.247);
- the stated SD cancels from t. It only shrinks the printed gain by the factor V/P;
- the test keeps its level exactly, for one relation and normal effects;
- "no improvement" means that both values are equally far from the truth, |b_A| = |b_B|.

The CRPS gain is not linear, but its level is close: .061, .054, .052, .051 with 5, 10, 20, 40 studies (50,000 draws).

### Unequal stated SDs

- Expected gain if both SDs are honest: ½ log(P_A/P_B) for the log score and (√P_A − √P_B)/√π for the CRPS. This is `expected_*_gain` of `qtp_progress()`. `qtp_versions()` does not print it.
- "No improvement" is now a curve. Closeness can be traded for precision. Main example: a predecessor that was exactly right with an SD of .10 scores the same as a revision with SE 0 that is wrong by .038 (log) or .021 (CRPS). An error of .10 with SD .10 equals an error of .090 or .097 with SE 0 (`same-score.csv`).
- **With one relation, the log-score test does not keep its level in small samples.** The gain is skewed. This is not new. The protocol of `sim3-defaults/REV-056` (section 9) reports it for one relation, 10 samples, a τ of .2 and the true τ: the log-score test rejected in .117 to .148 in 12 of 21 null cells, and the CRPS test in at most .093. It gives the skewed gains as the reason. This calculation adds 5, 20 and 40 studies and the direction of the errors. Share of p < .05 when both versions truly score the same: known τ, one relation, 50,000 draws, predecessor with error .10 and SD .10, revision with an error on the same side and SE 0:

| Score | n = 5 | 10 | 20 | 40 | Of these, in favor of the narrower version (n = 10) |
|---|---:|---:|---:|---:|---:|
| Log | .166 | .135 | .103 | .083 | 99% |
| CRPS | .090 | .063 | .055 | .053 | 79% |

For errors of 0, .05 and .15 the rates at n = 10 are .12 to .14 (log) and .06 to .08 (CRPS). With 6 or 35 relations and the true τ the rates are .050 to .075 (log) and .049 to .053 (CRPS; `version-rates.csv`).

**With a known τ the CRPS test is closer to its level. With an estimated τ neither score is safe in every case.** The stored cells of REV-056 with one relation and unequal SDs, τ estimated (42 cells per column, `rev056-null-cells.csv`):

| One relation, unequal SDs | n = 10: median (highest) | n = 30 | n = 100 |
|---|---:|---:|---:|
| CRPS | .049 (.093) | .045 (.102) | .043 (.107) |
| Log | .054 (.077) | .041 (.058) | .027 (.058) |

The highest CRPS rate does not fall with n. It belongs to errors of .14 and .15 on the same side.

**To ask "is the new value closer?", use `squared_error_gain` of `qtp_compare()`.** It uses neither the stated SDs nor τ. It is linear in y, like the log gain with equal SDs. `summary()` prints its mean and SE, but no test. The test is t = mean/se with clusters − 1 degrees of freedom: `p <- 2 * pt(-abs(mean / se), clusters - 1)`. With equally close versions this test rejected in .047 to .058 (1, 6 and 35 relations, 5 and 20 studies each). The squared error gives every study the same weight, whatever its SE. `qtp_versions()` has no such score.

### Several relations and the default τ

`qtp_versions()` clusters by source unless told otherwise, and `qtp()` estimates one τ per relation. All studies of a relation share the error of that estimate, so their gains are not independent. If each source reports one relation, clustering by source cannot see this. Share of p < .05 when both versions truly score the same (4,000 programs per cell, Monte Carlo SE .003 to .005, 3 earlier studies per relation, τ = .10, predecessor's error ±.05, sides drawn per relation):

| Relations × later studies | Equal SDs (.05), CRPS: source / relation | Log: source / relation | SDs .10 and 0, CRPS: source / relation | Log: source / relation |
|---|---:|---:|---:|---:|
| 1 × 5 | .070 / – | .049 / – | .061 / – | .103 / – |
| 1 × 20 | .053 / – | .054 / – | .033 / – | .042 / – |
| 6 × 5 | .065 / .055 | .079 / .046 | .054 / .020 | .073 / .040 |
| 6 × 20 | .051 / .049 | .056 / .045 | .052 / .023 | .044 / .036 |
| 35 × 5 | .054 / .048 | .074 / .049 | .057 / .045 | .077 / .046 |
| 35 × 20 | .056 / .051 | .069 / .051 | .051 / .046 | .046 / .045 |

With the true τ and equal SDs the log rates by source are .046 to .056, so for equal SDs the estimated τ is the cause.

The stored null cells of `sim3-defaults/REV-056` show the same, and worse. The protocol of that study already names the cause and uses relation clusters as its main test; the rates by sample were its secondary result. There the errors are the same in all 8 relations, and the equal SDs are 0 (`rev056-null-cells.csv`):

| 8 relations, n = 10 | By sample: median (highest) | Cells above .075 | By relation: median (highest) |
|---|---:|---:|---:|
| Log, equal SDs | .099 (.101) | 6 of 6 | .038 (.042) |
| Log, unequal SDs | .081 (.224) | 24 of 42 | .048 (.065) |
| CRPS, equal SDs | .061 (.064) | 0 of 6 | .048 (.054) |
| CRPS, unequal SDs | .057 (.256) | 8 of 42 | .048 (.057) |

These cells were made with `qtp_compare()`, not with `qtp_versions()`. The highest rate for each score belongs to a predecessor with SE 0 and a revision with SD .10, both wrong on the same side by .12 and .15 (log) or .14 and .15 (CRPS). With 30 studies per relation the highest rates by sample are .125 (log) and .169 (CRPS), with 100 studies .065 and .131. In both sources, some rates are also far too low: with one relation, unequal SDs and 100 studies the median is .027 for the log score.

### "These two values" or "revisions of this kind"

The paired test speaks about the two values that were scored. Suppose both SDs are honest and equal, and the errors are drawn anew with correlation r. Then neither version is better by design, but one of the two values is always a little closer, and the test finds it with probability

2·P(t < −c/√(1 + n u²(1 + r)/(2V))), t with n − 1 degrees of freedom and c its 97.5% point.

With u = .05, r = 0 and n = 10, 20, 40 this is .11, .18, .29. With u = .10 it is .26, .40, .55. Draws agree to within .016. These are not false alarms about the two values. They are false alarms if the result is read as "revisions like this one improve". For that question, cluster by relation and have many relations: with 4, 12 and 35 relations of 10 studies the rejection rate is then .02, .04 and .04 to .05.

### The stable-effect test and the change test for theory values

`p_stable_*` and `change_p` of `qtp_progress()` draw the errors of two theory values from their stated SDs, **independently of each other**. Known τ, n = 20, CRPS:

| Case | Stable-effect test, p < .05 | Change test, p < .05 |
|---|---:|---:|
| Honest SDs .05 and .05, independent errors | .050 | .050 |
| The same, correlation .5 | .024 | .005 |
| The same, correlation .9 | .001 | .000 |
| Honest SDs, correlation −.5 | .053 | .112 |
| Revision states .20 but is as uncertain as before (.05) | .057, always in its favor | .000 |

- A revision usually keeps part of its predecessor's error. Then the tests are too cautious.
- With equal SDs, an exactly right revision and unlimited data, the predecessor must have missed by more than 2.09 of its stated SDs before `p_stable_log` falls below .05. For `p_stable_crps` it is 2.03 to 2.08, depending on the SD (.50 to .05). So this test has little power for theory values with a wide stated SD.
- "No improvement" means here: the gain is no larger than two honest, independent values of this precision would show by luck.

## 5. Checks with the package and its default tau

Six relations, k = 5, n = 20, τ = .10, SEs of correlations from samples of 60 to 400, the default τ of `qtp()`, 100 programs. The true SD of the commitments is .05. The wrongly dated values are the means of all k + m studies. In brackets: the difference in Monte Carlo SEs.

| Case | Mean CRPS skill: package / formula | Mean z²: package / formula | 95% coverage: package / formula |
|---|---:|---:|---:|
| SE 0 | −.0015 / −.0019 (1.5) | 1.13 / 1.14 (−1.0) | .933 / .933 (−.1) |
| Honest SD .05 | −.0014 / −.0018 (1.7) | .96 / .98 (−2.4) | .956 / .952 (2.4) |
| Stated .10 | −.0022 / −.0026 (1.5) | .67 / .69 (−3.7) | .987 / .982 (5.1) |
| Stated .20 | −.0098 / −.0098 (.3) | .31 / .32 (−3.1) | 1.000 / .999 (1.2) |
| Pooled value, right date | −.0038 / −.0038 (.2) | .98 / 1.00 (−1.8) | .954 / .950 (2.1) |
| 5 of 20 studies seen | .0011 / .0012 (−.4) | .94 / .95 (−1.9) | .959 / .955 (2.4) |
| 20 of 20 seen | .0042 / .0042 (−.8) | .91 / .92 (−1.6) | .963 / .959 (3.6) |

- **The formula for the first four rows was changed after a gap was seen.** The first formula averages over the errors that the theorist expects. It was off by 2.1 to 3.2 SEs in the skill, by −2.3 to −4.3 SEs in the mean z² and by up to 5.9 SEs in the coverage. The drawn errors happened to be smaller than expected (mean square .00214 instead of .0025). The table therefore uses the formula for the errors that were drawn. With it, all gaps in the skill are at most 1.7 SEs. The gaps in the mean z² and in the coverage are larger.
- **A part of these gaps comes from the default τ.** The formulas use the true τ. The default takes τ from the same studies that are scored. Its effect was calculated in plain R with 100,000 relations. This code gave the scores of the package in the four cases with a stated SD in all 100 programs. Change by the default τ:

| Case | Skill | Mean z² | 95% coverage |
|---|---:|---:|---:|
| SE 0 | −.00018 | .022 | −.002 |
| Honest SD .05 | −.00013 | .004 | .001 |
| Stated .10 | −.00010 | −.007 | .002 |
| Stated .20 | −.00021 | −.004 | .000 |
| Pooled value, right date | .00000 | −.011 | .004 |
| 5 of 20 studies seen | −.00001 | −.006 | .003 |
| 20 of 20 seen | −.00001 | −.002 | .003 |

- **The formulas are thus good approximations for the default τ in this setting:** at most .0002 off in the skill, .022 in the mean z² and .004 in the coverage. After this change the 100 programs still differ from the formulas by up to 2.9 SEs (mean z², SE 0), and by up to 2.2 SEs in the skill. In this row the code for the 100,000 relations gave the same scores as the package, so this rest should be chance in the 100 programs.
- The 95% interval of the skill lay above zero in 1%, 27% and 100% of the programs with 0, 5 and 20 seen studies.
- `qtp_versions()` was run on 100 programs in each of eight settings. The plain R code behind the table with 4,000 programs gave the same gains and p-values as the package in all of them, to the four digits that are stored.
- `qtp_progress()` with two theory values, one relation and 150 programs per case (Monte Carlo SE about .02): `p_stable_crps` below .05 in .080 (honest, independent errors), .013 (errors correlated .8) and .060 (revision states four times its true SD). `change_p` below .05 in .033, 0 and 0. The conditional test rejected in .240, .293 and .453. For the honest pairs and the correlated pairs the formula of section 4 gives about .21 and .30 with the mean V of these studies. The mean `excess_crps_gain` was 0, 0 and .050: a revision that only states a wider SD, and in fact scores worse (gain −.008), looks better than promised.

## 6. What is left for a simulation

- The level of the paired test when sources report several relations and share samples, with an estimated τ and unequal SDs. REV-056 has one sample per source and four pairs of SDs; the table above has two pairs.
- Whether clustering by source and relation at once, or a τ shared by all relations, repairs the level without the loss of power that clustering by relation brings.
- A fix for that level (a studentized bootstrap or a permutation of signs) was not tried.
- Selective publication together with a wrong date.
- A theorist who used only those later studies that favored the number. The calculation assumes that the first m studies were used, whatever their results.
- The chance to find a too wide SD with an estimated τ. The table in section 1 takes τ as known.

Not left: price, coverage, mean z², the chance to find a too wide SD and the false skill of a wrong date. They are exact for a known τ.

## 7. Proposed sentences

These are proposals. No text of the package was changed.

| Place | Proposed text |
|---|---|
| `README.md`, "Forecast evaluation", now "which cannot be gamed by hedging" | "which gives no expected gain for stating more or less uncertainty than the forecaster believes. The price can be small, so read the mean z² (about 1 if the uncertainty is right) next to the skill. With few relations the mean z² cannot show that an uncertainty is too wide." |
| `summary()` of a `qtp()` fit, "In plain words", after the sentence on 95% coverage | "Coverage above 95% can also mean that the stated uncertainty is too wide; the mean z² then tends to lie below 1." |
| `summary()` of a `qtp_reviews()` fit | Print the mean z² and the 50% coverage next to `cover95` and `mean_z`. |
| `?qtp_progress`, at `excess_*` and `p_stable_*` | "They compare the gain with what the stated uncertainties promise. A too wide stated uncertainty promises little, so it makes these columns look better. Do not read them as evidence for a theory value without its mean z²." |
| `?qtp_progress`, theory values | "The null draws the errors of two theory values independently. If a revision keeps part of its predecessor's error, the test is too cautious." |
| `?qtp_versions`, on `cluster` | "With several relations and a tau estimated for each, a 5% test clustered by source rejected in 6% to 10% of simulated programs for the log score when the versions state equal uncertainties (5 to 30 studies per relation). When they state different ones, the CRPS test rejected in up to 26%, in the worst of 42 stored cells (8 relations with the same errors, 10 studies each; `studies/sim3-defaults`, REV-056). Clustered by relation the rates were 2% to 6%. Report both, and rely on a difference only if it holds with both." |
| `?qtp_versions` and `?qtp_compare` | "If the versions state different uncertainties, no gain means equal scores, not equal closeness. With few studies the test of the log-score gain then favors the narrower version too often. With one relation and a known tau, in one example, it rejects in 17%, 13%, 10% and 8% instead of 5% with 5, 10, 20 and 40 studies. With 6 or 35 relations and a known tau it rejected in 5% to 8%. With an estimated tau neither score is safe in every case: in the worst stored cells with one relation the CRPS test rejected in 11% and the log-score test in 8%." |
| `?qtp_compare`, on `summary()` | "To ask which value is closer, whatever its stated uncertainty, use `squared_error_gain`: `p <- 2 * pt(-abs(mean / se), clusters - 1)`. It gives every observation the same weight, whatever its SE." |
| Guide, Step 1, after "makes a good score cheap" | "A stated uncertainty twice as wide as it should be can cost little skill (`studies/stated-uncertainty`). Report where the uncertainty comes from." |
| Guide, Step 2, "Record" | "Date a theory value by the first public document that prints it, and note the document and the page. In `qtp()`, list later studies that its authors knew when they fixed it in `anchor_id`, separated by semicolons: they are then not scored. Check the number of founding sources in the printed fit, because a misspelled ID of a theory value gives no warning. If you do not know which studies they had seen, or in a reviews sheet, use the year of the last study they could have known." |
| Guide, Step 2, after the dating rule | "qtpR cannot check a date. A number that was tuned to more than half of the scored studies earns more expected skill than the exact truth." |
| Guide, Step 8, "Report" | Add: "the result when the dates are moved forward by a few years. The skill of an honest value is also expected to fall then, because the running meta-analysis improves. So a lower skill alone does not show that a value was tuned." |
| `?qtp_check`, `coverage_wide` | "This check can hardly find a stated uncertainty that is too wide, with any number of commitments, because it tests each relation by itself and all studies of a relation share one error. With 20 studies per relation, an uncertainty that is ten times too wide is never found." |
| `?qtp_hq` and `?qtp_aggregate`, on the Bayes factor | "The Bayes factor uses the stated uncertainty but not tau. With heterogeneity, a commitment can raise it on average by stating more uncertainty than it has." |
| `?qtp_founders`, on `anchor_id` | "For a theory-derived value, `anchor_id` can also list later studies that its authors knew when they fixed it. They are then not scored, and the uncertainty of the commitment does not change." |
| `?qtp`, "Missing commitment uncertainty" | "If the theorist was not sure, SE 0 lowers the 95% coverage, to .94, .89 and .74 for a true SD of 0.35, 0.7 and 1.4 times the SD of one study." |
| `studies/README.md`, "Calculations" | "[`stated-uncertainty`](stated-uncertainty/README.md): what happens when the stated uncertainty or the date of a commitment is wrong, and what the paired tests mean for versions with a stated uncertainty." |

Proposed changes of the code, not of the texts:

- `qtp()` could warn about an ID in `anchor_id` that matches no source also for a theory value.
- `qtp_reviews()` could accept the samples that the authors of a theory value knew in `pooled_in`, and not score them.
- `summary(fit)` or `qtp_check()` could compare the mean z² with its distribution under the stated SDs (section 1). With an estimated τ this would need a test first.

## How it was done

`run.R` has ten parts. Parts 1 to 4 are the formulas and draws with a known τ. Part 0 compares the rule of `coverage_wide` in part 1 with `qtp_check()`. Parts 5 to 7 run the package. Part 8 repeats part 6 in plain R with more programs. Part 9 reads the stored cells of `sim3-defaults/REV-056` again; that file is not in the repository. Each part has its own seed, so the parts can be run one by one. `output.txt` holds the printouts of the parts, run one by one and joined in this order: 1, 0, 2 to 9.

```sh
Rscript --vanilla studies/stated-uncertainty/run.R 10234
Rscript --vanilla studies/stated-uncertainty/run.R 56 100
Rscript --vanilla studies/stated-uncertainty/run.R 7 150
Rscript --vanilla studies/stated-uncertainty/run.R 8
Rscript --vanilla studies/stated-uncertainty/run.R 9 0 0 cells.csv
```

The parts 5 to 7 keep one row per case and program in `package-check.csv`, `package-versions.csv` and `package-progress.csv`, and run only the programs that are missing there. To run them anew, delete these files first. On a busy computer that took about 18, 43 and 14 minutes for parts 5, 6 and 7; the rows were the same as the stored ones. All ten parts with these files in place take about 30 minutes of processor time. Nothing is installed.

## Limits

- Known τ, normal effects, equal SEs and independent studies in parts 1 to 4. Selective publication and shared samples are left out.
- One main example (V = .02, k = 5, n = 20). The formulas hold for other values; the numbers do not.
- The checks in parts 5 to 7 are small. They can show errors of several percentage points in a rejection rate, not smaller ones.
- A wrong date is studied for the pooled mean of all studies known at the time. A number fitted only to the scored studies earns more false skill: with all 20 seen, SE 0 and k = 5 its expected log skill is log((k + n)/k)/(2n) + 1/(2n) = .065 per study. The pooled mean earns .060 with SE 0 and .059 with its right SE.

## Sources

- Gneiting, T., & Raftery, A. E. (2007). Strictly proper scoring rules, prediction, and estimation. *Journal of the American Statistical Association, 102*(477), 359–378. Read for this calculation: section 1 (propriety) and section 4.2 (CRPS, its form for a normal forecast).
- Jordan, A., Krüger, F., & Lerch, S. (2018). Evaluating probabilistic forecasts with scoringRules. arXiv:1709.04743v2. Read: section 2.1.
- Witkowski, J., Freeman, R., Wortman Vaughan, J., Pennock, D. M., & Krause, A. (2021). Incentive-compatible forecasting competitions. arXiv:2101.01816. Read: abstract, sections 1 and 3.2.
