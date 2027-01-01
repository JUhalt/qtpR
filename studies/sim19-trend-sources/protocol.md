# sim19: a test of drift that keeps its level

Fixed by a commit before the full run. Code: `run.R`. Results go into `report/`.

## Question

The check `trend` of `qtp_check()` regresses the estimates of a relation on time, with random-effects weights, and warns when p < .05/R (R relations with 10 or more estimates from 3 or more years). It treats estimates of one source as independent. With two correlated estimates per source, chance passed the cut-off in up to .157 of sound programs (`studies/sim14-simple-methods`). So the finding is now at most a note where a source gives several estimates.

Which test keeps its level with sources of different size and precision, also when precision changes with time? From how many sources on? May it warn? And does the present warning hold with one estimate per source? sim14 tested that only with SEs that differ by a factor of 4 or less.

## Tests

The estimates of a source are first averaged. y_j is the mean of source j, x_j its year, v_j the sum of its SE² divided by the squared number of its estimates, n the number of sources. d_j = x_j minus the mean year, h_j the leverage of source j. Sound means: no drift.

| Name | Test (two-sided) |
|---|---|
| `now` | The present test: all estimates, weights 1/(SE² + tau²), tau by Paule and Mandel, residual scaling (Knapp & Hartung, 2003), t(k - 2) |
| `now_means` | The same on the y_j, with v_j |
| `wls_cr2` | The same slope of the y_j, with the variance CR2 (Bell & McCaffrey, 2002) and the df of Satterthwaite, as in Pustejovsky and Tipton (2018). The sources are the clusters |
| `ols` | Least squares on the y_j, usual t test |
| `hc2` | The same slope with CR2 (here equal to HC2) and the df of Satterthwaite |
| `hc2_df4` | `hc2`, not used when the df are below 4 (advice of Tipton, 2015) |
| `hc3` | The same slope with the variance HC3, t(n - 2) |
| `pairs` | Sort the sources by year (ties: by SE) and cut the list in the middle. Source i of the early half is paired with source i of the late half. One-sample t test of the differences late minus early. Pairs from one year are dropped. The idea of pairs is that of Cox and Stuart (1955) |
| `perm` | Permutation of the years, slope of `ols` (499 permutations) |
| `rank` | The same with ranks (Spearman) |

Left out: CR2 on all estimates instead of source means, because a source has one year, so its mean holds all it says about time. A sign-flip test of the pair differences is exact without normality, but needs 6 pairs for p < .05 and 9 pairs for p < .05/12.

Other ways to pair (first with last, first with last third) and to weight the pairs (by their distance in years, or by their SEs) are fixed by design too, so the proof below covers them. `run.R` calculates their mean power in arm D. None is more than .011 above `pairs` (.213 against .202), so they are not candidates.

## What needs no simulation

Source means are independent and normal here, with variances that depend on tau, the SEs, the number of estimates and their correlation. So the number and the correlation of the estimates of a source matter for a test of source means only through these variances.

1. **`pairs` keeps its level for any variances, any relation of precision to time, and any number of estimates per source.** The pairs share no source, so without drift their differences are independent and normal with mean 0. For such variables the two-sided t test at a level of .05 or less never rejects too often, whatever the variances (Bakirov & Székely, 2005; used in this way by Ibragimov & Müller, 2010). The pairing uses years and SEs only, never the estimates. Bonferroni's bound then holds for R relations, also if they share sources.
2. **The number of pairs** is the smaller of n/2 (rounded down) and n minus the number of sources in the fullest year. No other pairing gives more.
3. **`ols` is exact for equal variances, and not conservative for unequal ones.** This differs from the t test of a mean. Proof: let one source have a variance much larger than the others. Then t² tends to (n - 2)(h - 1/n)/(1 - h), a constant. If that is above the critical value, the test always rejects. With one early source and the others 15 to 20 years later this constant is 94 for n = 10 (critical value 5.3). With evenly spaced years it is 3 for an end source, for every n, so one noisy source does no harm there. Two do: with noisy first and last sources the level is .31 for n = 10 and .39 for n = 40. The limit for large n is 2 arccos(.8)/π = .41 (with the normal critical value 1.96 rounded).
4. **`perm` and `rank` are exact if the source means are exchangeable** (equal variances will do). If not, they are not: in the example with one noisy early source, the slope of `perm` is largest in size only when that source gets the early year, so p tends to 1/n. For n above 20 the test then always rejects.
5. **`now_means` is exact if the weights are right up to a factor.** So with one estimate per source its errors come from the estimate of tau alone.
6. **With equal SEs and one estimate per source, all weights are equal** whatever tau is estimated to be. Then `now` is `ols` and `wls_cr2` is `hc2`.
7. **The levels and the power of `pairs`, `ols`, `hc2`, `hc2_df4` and `hc3` can be calculated exactly.** p < alpha means that a quadratic form in normal variables is above 0. `run.R` calculates that probability by the method of Imhof (1961). These numbers have no simulation error.

## What is open

The level and power of the tests with an estimated tau (`now`, `now_means`, `wls_cr2`) and of `perm` and `rank`. What effects that are not normal do. Whether a joint test over relations finds more.

## Arms

10,000 programs per cell, 50,000 in arm E. Years span two decades. Layouts: `even`; `shared` (n/4 different years, at least 3); `growth` (more and more sources per year); `founder` (one source at year 0, the others from year 15 to 20).

SE patterns: `equal` (.10); `uneven` (.03 to .30, in a mixed order that is unrelated to time); `later_small` and `later_large` (the same SEs; later studies smaller or larger); `precise_first` and `precise_last` (one source .02, the others .15); `vague_first` (first source .50, the others .10); `ends` (first and last quarter .30, middle .03).

- **A. Level, one estimate per source.** n = 4, 6, 8, 10, 15, 20, 40; four layouts; eight SE patterns; tau 0, .05, .15: 672 cells.
- **B. Level, several estimates per source** (1, 1, 1, 2, 5, repeated). n = 6, 10, 20, 40; `even`, `shared`, `founder`; SE `equal`, `uneven`, `later_large`; more estimates unrelated to time, later, or earlier; true effects of a source correlated 0 or .9, or .9 with sampling errors correlated .5; tau .05, .15: 648 cells. The tests get the SEs, not the correlation.
- **P. Level, one or two precise sources,** one estimate per source. SE .02 for the sources at one and three quarters of the list (`quarters`), for the second and the last (`second_last`), or for the first; the others .15 or .30 (`first` only .30, because A has .15). n = 6, 10, 20, 40; `even`, `shared`; tau .05, .10: 80 cells.
- **R. Level, random designs,** so that the result does not rest on chosen patterns. n = 6, 10, 20, 40, 50 designs each: years bunched early or late, SEs from .01 to .50 that may grow or shrink with time, tau 0 to .25: 200 cells.
- **W. Search for the worst case** of `pairs`, `ols` and `hc2` by exact calculation: SDs of 1 or 10 for each source, n = 6, 10, 20, four layouts: 36 searches.
- **D. Power,** drift .10 per decade. n = 10, 15, 20, 40; four layouts; SE `equal`, `uneven`, `later_large`, `precise_last`; tau .05, .15: 128 cells.
- **E. Level, effects that are not normal.** n = 10, 20, 40; `even`, `founder`; SE `equal`, `later_large`; tau .10, .25; t with 3 df, exponential (skewness 2), one study in ten from a second population 3 SDs away: 72 cells.
- **J. Several relations.** R = 3, 6, 12; n = 10, 20; `even`, `uneven`; tau .05, .15; sources of their own, or the same sources in all relations (effects and errors correlated .5); no drift, .10 in all, .10 in half, +.10 and -.10 in turn, .20 in one: 120 cells.

`perm` and `rank` run in arms A and D only. That is enough to drop them, not to choose them.

In A, B, D, E, P and R each test is judged at .05 (one relation) and at .05/12. From the rate at .05/12 follows the chance that one or more of 12 independent relations pass.

## Rules

A rate is *within the limit* if rate + 2 Monte Carlo SEs is at most .075, *above* it if rate - 2 SEs is more than .075, and otherwise *not settled*. The limit .075 is the convention of the earlier studies. Exact values have an SE of 0. Not settled counts as not shown.

A cell is within the limit if its rates for one and for 12 relations both are. One exception, for rules 1 and 2 only: with 10,000 programs the simulated rate for 12 relations has an SE of about .008, so even an exact test would often be *not settled*. There it counts against a test only if it is above. Rule 4 has no exception, because the warning uses the cut-off .05/R.

1. **The present test.** If a cell of arms A, P or R with 10 or more sources is not within the limit for `now`, the present test may give at most a note, also with one estimate per source.
2. **Which test.** For each test, n0 is the smallest n from which on every cell of arms A, B, P and R is within the limit. `pairs` has a proof and is the default. Another test replaces it only if its n0 is 10 or less and its mean power over arm D is more than .05 higher. If several do, the one with the highest mean power is chosen.
3. **From how many sources on.** The smallest n from which on the chosen test has a power of .50 or more for a drift of 3 SDs of the source means from the first to the last source (one relation, even years, equal SDs; exact), but at least n0, and at least 10 for a test without a proof, because not every arm has smaller n. For `pairs` the minimum is the number of usable pairs at that n (statement 2), so that many sources in one year do not count as information on time. The package counts sources or pairs and no longer estimates. The condition of 3 or more years stays.
4. **May it warn.** The chosen test warns below .05/R if, from that n on, every cell of arms A, B, E, P and R is within the limit for one and for 12 relations. If not, the finding is at most a note. p < .05 gives a note in both cases.
5. **Joint test.** `common` tests one slope for all relations. To add it to the smallest p (`min`) without raising the level, each gets half the level (`both`). It is added only if `both` is within the limit in all cells without drift and its mean power over the four kinds of drift is more than .05 above that of `min`. Both are built from the chosen test (from `pairs` if it is neither `pairs` nor `wls_cr2`).
6. **The price.** The help page gives the mean power of the chosen test in arm D next to that of the present test, its power at .05/R next to that at .05, and says for which layouts it finds almost nothing.
7. **What the finding reports.** With `pairs`: the mean difference of the pairs divided by their mean distance in decades. Its sign is that of the test. The weighted slope can have the other sign, so it stays in the table as a description only. With another test: the slope that was tested.

If a rule leads to a choice that later looks worse, the record says so and the rule stands.

## Gates

The run is invalid if one fails.

1. The exact level of `pairs` is at most .05 in every cell of arms A, B, P and R and in every search of arm W, also times 12 at .05/12 (rounding error 1e-7). Its joint tests do not reject too often without drift (one-sided exact binomial p of at least 1e-5 in each cell).
2. The simulated rates of the five tests with exact values agree with them (two-sided p of at least 1e-7 in each of 8640 comparisons).
3. With equal SDs the exact values of `ols` are those of the central and the noncentral t distribution within 1e-7.
4. For 200 random relations the fast code gives the tau² (within 1e-5) and the p-value (within 1e-4) of `check_trend_table()`; the p-values with CR2 are those of a separate calculation with matrices, which for a mean gives the p-value of the package's `chk_cr2()` (within 1e-8); `pairs` and `ols` give the p-values of `t.test()` and `lm()`, and the number of pairs is that of statement 2 (within 1e-8).
5. No missing values.

## Known before the run

- **Exact values.** Largest levels found at .05 in arm W (SDs of 1 or 10): `pairs` .050, `ols` .82, `hc2` .15. Over arms A, B, P and R, `hc2` is above the limit in 83 of 1600 cells, `hc2_df4` in 15, and `hc3` in 477 (level up to .15 for one relation and .63 for 12). So rule 2 does not choose them. Rule 3 gives 10 sources for `pairs` (power .52), which is 5 pairs. At the cut-off of the warning this power is .27 with 3 relations, .16 with 6 and .09 with 12; with 20 sources .71, .58 and .45.
- **Earlier pilots.** After two pilots arm R was added, arm B got SE patterns, the joint test was also built from `wls_cr2`, and the exception for 12 relations was made. A third one (400 programs per cell, without arm P) found no cell above the limit for `wls_cr2`, and we expected the full run to choose it.
- **An independent reader** then found designs with two precise sources where `wls_cr2` fails. We repeated this with the functions of `run.R` (20,000 programs per cell, `even` years, not part of `run.R`). With `quarters`, .30, tau .10 and 10 sources `wls_cr2` rejected in .087 and the present test in .159. With `second_last`, .30, tau .10 and 20 sources the present test rejected in .191, and in .46 for 12 relations. So arm P was added, with these cells in it. Also from this reading: the strict rule 4 and more programs in arm E, the minimum in pairs, rule 7, a new order for `uneven` (the old one was related to time), and the code for `hc3` and the other ways to pair.
- **A pilot of this version** with 400 programs per cell, also in arm E (Monte Carlo SE of a rate of .05: .011). All gates passed.
  - `now`, one estimate per source: 46 of 594 cells above the limit, largest rate .205 for one relation and .54 for 12. With several correlated estimates up to .357.
  - `wls_cr2`: 1 of 1600 cells above, 257 not settled, largest rate .112. Mean rate with `quarters` and .30: .085.
  - Mean power in arm D: `now` .348, `wls_cr2` .272, `pairs` .202.
  - Verdicts: rule 1 at most a note; rule 2 `pairs`; rule 4 not shown (17 of 72 cells of arm E within, too few programs); rule 5 no joint test (gain .034 with `pairs`).
- So we expect `pairs`, from 5 pairs on. Open is above all rule 4. No rule was changed after this pilot.

## Limits

Known SEs, no selective publication, independent sources. Sources of one year are independent too: a shock that is common to all studies of a year is not covered by any of these tests. The proof for `pairs` needs normal effects; for others there is only arm E. `wls_cr2` was not tried with a bound on the ratio of the SEs: it has no proof at any ratio, and a bound would need a second test beyond it. Drift is a straight line. The joint test was tried only with separate sources or with the same sources in all relations, not with partly shared ones. A test of drift cannot tell time from anything that changes with time, such as methods or populations. With one early source and the others much later (`founder`), a test that keeps its level finds almost no drift, because one source carries all information on time.

## Sources

- Bakirov, N. K., & Székely, G. J. (2005). Student's t-test for Gaussian scale mixtures. *Zapiski Nauchnykh Seminarov POMI, 328*, 5-19.
- Bell, R. M., & McCaffrey, D. F. (2002). Bias reduction in standard errors for linear regression with multi-stage samples. *Survey Methodology, 28*(2), 169-181.
- Cox, D. R., & Stuart, A. (1955). Some quick sign tests for trend in location and dispersion. *Biometrika, 42*, 80-95.
- Ibragimov, R., & Müller, U. K. (2010). t-statistic based correlation and heterogeneity robust inference. *Journal of Business & Economic Statistics, 28*, 453-468.
- Imhof, J. P. (1961). Computing the distribution of quadratic forms in normal variables. *Biometrika, 48*, 419-426.
- Knapp, G., & Hartung, J. (2003). Improved tests for a random effects meta-regression with a single covariate. *Statistics in Medicine, 22*, 2693-2710.
- Paule, R. C., & Mandel, J. (1982). Consensus values and weighting factors. *Journal of Research of the National Bureau of Standards, 87*, 377-385.
- Pustejovsky, J. E., & Tipton, E. (2018). Small-sample methods for cluster-robust variance estimation and hypothesis testing in fixed effects models. *Journal of Business & Economic Statistics, 36*, 672-683.
- Tipton, E. (2015). Small sample adjustments for robust variance estimation with meta-regression. *Psychological Methods, 20*, 375-393.
