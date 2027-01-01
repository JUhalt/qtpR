# sim18: a direct test of whether a commitment is off

Fixed by a commit before the full run. Code: `run.R`. Results go into `report/`.

## Question

`studies/sim14-simple-methods` found that a meta-analysis of the later errors is the best test of whether a commitment is off (.858 of biased programs, the best score .583). `qtp_check()` prints the pooled later mean without an interval or a test. Which test can it print, from how many sources on, and how should it combine several relations?

sim14 does not settle this. There all relations had one tau, every source gave the same number of estimates, SEs differed by a factor of 5 at most, commitments were exact in the question about bias, and effects were normal.

## Tests

The errors of one relation (estimate minus commitment) are first averaged per source. e_j is the mean error of source j, and v_j the sum of its SE² divided by the squared number of its estimates. k is the number of sources, w_j = 1/(v_j + tau²) with tau by Paule and Mandel (1982), W the sum of the w_j, and h_j = w_j/W.

| Name | Mean M | Variance V of the mean | df |
|---|---|---|---|
| `t_mean` | of the e_j, each source the same | s²/k, the one-sample t test | k - 1 |
| `t_z` | of e_j·sqrt(w_j) | the same, for these values | k - 1 |
| `cr2` | sum of h_j e_j, as in a meta-analysis | robust, sum of h_j²(e_j - M)²/(1 - h_j) (Tipton, 2015) | Satterthwaite, 1/(sum of h_j² + (sum of a_j)² - sum of a_j²), a_j = h_j²/(1 - h_j) |
| `kh_pm` | sum of h_j e_j | Knapp and Hartung (2003), sum of w_j(e_j - M)²/((k - 1)W) | k - 1 |

All are two-sided at .05: t = M/sqrt(V). `kh_pm` is the usual meta-analysis and is here for comparison only. If the commitment states an SD u, t = M/sqrt(u² + V) with the same df (not for `t_z`, whose mean is not on the scale of u).

Several relations: the smallest p times the number of relations R (`min_p`).

## What needs no simulation

1. **`t_mean` keeps its level whatever the SEs and tau are.** If the e_j are independent and normal with mean 0, the two-sided t test at a level of .05 or less rejects in at most that share of programs, for any variances (Bakirov & Székely, 2005, *Zapiski Nauchnykh Seminarov POMI, 328*, 5-19; used in this way by Ibragimov & Müller, 2010, *Journal of Business & Economic Statistics, 28*, 453-468). So it does not matter how many estimates a source gives, or how strongly they correlate. The theorem covers scale mixtures of normals, so also effects with a t distribution.
2. **With equal variances all four tests are the same test, and its level is exact.** All weights are then equal, whatever tau is estimated to be.
3. **`min_p` keeps its level with `t_mean` and exact commitments,** also when relations share sources: Bonferroni's bound needs the single tests only at the level .05/R, and statement 1 covers every level up to .05.
4. **With a stated SD and equal variances, the level is at most alpha, for every alpha.** Let σ² be the variance of the e_j, S = s²/σ² and r = (σ²/k)/(u² + σ²/k). M has variance u² + σ²/k and is independent of S. So the test rejects with probability E f(1 - r + rS) with f(x) = 2Φ(-c·sqrt(x)) and c the critical value. f is convex, S has mean 1, and 1 - r + rS = r·S + (1 - r)·1, so E f(1 - r + rS) is at most r·E f(S) + (1 - r)·f(1). E f(S) is alpha, the level of the t test, and f(1) is at most E f(S) by Jensen's inequality. So the level is at most alpha. With `min_p` it is then at most .05 as well.
5. **Welch's df are not used for a stated SD.** With (k - 1)(u² + V)²/V² df the exact level (numerical integration over S, worst r) is up to .078 with 3 sources, .059 with 5 and .052 with 10. For `min_p` of six relations it is up to .197, .093 and .059.
6. **Fisher's sum of log p is not used for several relations.** It needs independent p-values, and relations often share sources. In pilots with shared sources it rejected right commitments in .09 (6 relations) and .12 (12 relations).

## What is open

Whether `t_z` and `cr2`, which estimate tau, keep their level, and how much power they win over `t_mean` when SEs differ. Whether the test for a stated SD keeps its level when SEs differ, alone and in `min_p`. What skewed effects do.

## Arms

10,000 programs per cell. SE patterns: `equal` (.10), `uneven` (.03 to .30, evenly spaced on the log scale), `precise` (one source with .02, the others .15).

- **A. Level, one estimate per source.** k = 3, 4, 5, 7, 10, 20, 40; tau 0, .05, .10, .25; three SE patterns: 84 cells.
- **B. Level, several estimates per source** (1, 1, 1, 2, 5, repeated). k = 5, 10, 20, 40; correlation of the true effects in a source 0, .9; of the sampling errors 0, .5; tau .05, .15; SE .10 per estimate: 32 cells.
- **D. Power, one relation, bias .10.** k = 3, 5, 10, 20, 40; tau .05, .15; three SE patterns: 30 cells.
- **C. Joint level, exact commitments.** R = 2, 6, 12; k = 3, 5, 10, or from 3 to 40; tau .10 in all relations, or from .25 in the first relation to 0 in the last (so with unequal k the largest tau is in the relation with the fewest sources); sources of their own, or the same sources in all relations (true effects and sampling errors correlate .5). SE `uneven`, shifted by one source from relation to relation: 48 cells.
- **E. Effects that are not normal, right commitment.** k = 3, 5, 10, 20, 40; tau .10, .25; SE .10 or .03 in all sources; t with 3 df, skewness 2 (exponential), and one study in ten from a second population 3 SDs away (skewness .8); all scaled to mean 0 and SD tau: 60 cells. The true mean is the mean of all effects.
- **F. Stated SD, one relation.** The commitment misses the true mean by a normal error with SD u = .03 or .10; k = 3, 4, 5, 10, 20, 40; tau .05, .15; three SE patterns: 72 cells.
- **G. Stated SD, several relations.** As F with tau .10; R = 6, 12; k = 3, 5, 10, 20; three SE patterns; independent relations: 48 cells.

## Rules

A rate is *within the limit* if rate + 2 Monte Carlo SEs is at most .075, *above* it if rate - 2 SEs is more than .075, and otherwise *not settled*. The limit .075 is the convention of the earlier studies. Not settled counts as not shown.

1. **Single test.** `t_mean` qualifies by statement 1, from 3 sources on. `t_z` or `cr2` qualifies if there is a k0 of 5 or less from which on every cell of arms A and B is within the limit. Of those that qualify, the one with the larger mean power over the 20 cells of arm D with unequal SEs replaces `t_mean` if this mean is more than .05 above that of `t_mean`. (With equal SEs they are the same test.) It is then printed from k0 sources on. Otherwise `t_mean` is chosen: it has a proof and needs no estimate of tau.
2. **Joint test.** `min_p` of the chosen test. If that is not `t_mean`, every cell of arm C from k0 on must be within the limit. If one is not, `t_mean` is chosen in rule 1 after all.
3. **Stated SD.** k1 is the smallest k from which on every cell of arm F is within the limit, k2 the same for arm G. With the chosen test, the p-value for a commitment with a stated SD is printed from k1 sources on, and it enters `min_p` from max(k1, k2) sources on. If k1 or k2 is above 10, that part is left out. If `t_z` is chosen, commitments with a stated SD use `t_mean`.
4. **Not normal.** Arm E decides no default. If a cell with skewness 2 or with the second population is not within the limit, the help page says so, with the largest rate, its k and its SE.
5. **The price.** The help page or the record gives the power of the chosen test next to that of the others, by k and SE pattern, and the level of `kh_pm` in the same patterns.
6. **Severity.** A commitment that is off is a result and not a violated assumption. So the finding is at most a note, whatever the rates are.

The test needs 3 sources. The table `founder` needs 3 later estimates. So for 3 or more estimates from fewer than 3 sources the test is blank. The table must also print the mean that was tested, because its column `later_mean` is another mean.

If a rule leads to a choice that later looks worse, the record says so and the rule stands.

## Gates

The run is invalid if one fails. p is an exact binomial p-value and must be at least 1e-5 in each cell.

1. `t_mean` rejects in no more than .05 (one-sided) in every cell of arms A and B, in the cells of arm E with t effects, and with `min_p` in arm C if `t_mean` is chosen. In the cells of arm A with equal SEs the level is .05 (two-sided).
2. In arm D with equal SEs, `t_mean` has the power of the noncentral t test (two-sided).
3. In arm F with equal SEs the level is that of the integral in statement 4 (two-sided).
4. For 200 random relations: tau as in the package (`tau2_estimate()` with `PM`) and the mean as in `re_mean()`, within 1e-5. The p-value of `t_mean` as in `t.test()`, of `t_z` as in `t.test()` of the scaled errors, of `kh_pm` as in `lm()` with weights, and of `cr2` as from its matrix definition, within 1e-8.
5. No missing values.

## Known before the run

- A first draft had only weighted tests. In a pilot with 200 programs per cell every one of them rejected a right commitment in .11 to .25 of programs with the pattern `precise`, with up to 40 sources. So it is known that `kh_pm` fails there.
- A pilot of the second draft with 400 programs per cell chose `t_mean` (`cr2` was not in it).
- An independent reader tried the second draft with up to 20,000 programs per cell. `cr2` had a level of .027 to .049 in 12 cells and, against `t_mean`, more power with `uneven` from 10 sources on (.742 and .495) and less with `precise` (.390 and .469). Skewed effects with SE .03 gave `t_mean` a level of .109 to .115 with 3 to 5 sources. Arms E (k = 3, SE .03), F (k = 4) and G, the test `cr2`, statement 4 and the gates 3 and 4 came from this reading.
- A pilot of this version with 400 programs per cell (Monte Carlo SE of a rate of .05: .011), made to test the code. All gates passed. Mean power with unequal SEs: `t_mean` .447, `t_z` .445, `cr2` .471, `kh_pm` .581. Largest level in arm A: `cr2` .113 (3 sources, `precise`), `kh_pm` .258. The stated-SD test rejected in at most .063, and with u = .10 and 3 to 5 sources in at most .013: it is very cautious there. Skewness 2 gave up to .120. So `t_mean` is the likely choice. No rule was changed after this pilot. The full run uses other random numbers than the pilots.

## Limits

Known SEs, no selective publication, a bias that does not depend on the study, sources that are independent of each other. Arm C has only one correlation, and arm G none. In arms F and G the commitment's error is normal and its SD is right. `t_mean` is about the mean error of the sources, each counted once. A meta-analysis weights them.
