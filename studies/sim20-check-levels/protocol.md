# sim20: may `icc_z` and `pit_commitment` warn?

To be fixed by a commit before the full run. Code: `run.R`. Results go into `report/`. Issue 64.

## Question

Two checks of `qtp_check()` have a cut-off but give at most a note, because chance passes the cut-off too often when tau is estimated.

- **`icc_z`**: do the estimates of one source resemble each other? An F test at .025. With independent rows it passed in up to .095 of programs with five estimates per relation when all rows of the founding source were left out, the default of `qtp()` (`studies/sim11-small-relations`).
- **`pit_commitment`**: do the commitments' predictive distributions fit? Twice the median Anderson-Darling p at .05. It passed in up to .850 of sound programs with two estimates per relation and .117 with five (`studies/sim8-check-severity`).

For each: which rule, and may it warn?

## Why `icc_z` passes more often without the founding source

The ideas to be checked were: an error of the commitment, the centering on relation means, and tau. **It is none of the first two.** No commitment enters the test, and with the true tau the test is exact with any centering. The cause is that two sources are left and that tau is estimated.

1. **With two sources, the test has nothing to test.** The test divides each row by its SD. It asks whether sources differ beyond a mean for each relation (the regressor 1/SD) and an intercept. Let each source have one SE, different from the others, and let tau be the same in all relations. The sum of all regressors 1/SD is then a combination of the source indicators, and so is the intercept. So S sources leave S - 2 df. With five estimates per relation from sources with 2, 2 and 1 rows, leaving out the founding source leaves S = 2 and **0 df**: sources and SEs cannot be told apart.
2. **The estimated taus open a df of their own.** They differ between relations, so the combination no longer holds exactly, and the test gets 1 df. This df compares relations with a large estimated tau to those with a small one. It says nothing about sources.
3. **Along this df the test is too liberal.** A relation gets a tau above 0 because its residuals are large, and the same relations carry the weight of this df. With SEs of .04, .08 and .12 and no heterogeneity, .59 of relations have an estimated tau of 0. The others have .86 of the leverage and larger squared residuals. Along the df the variance is 1.85 times the error variance of the test. So with many relations p < .025 comes in P(chi-square with 1 df > 5.02 / 1.85) = **.0996** of programs (numerical integration over the three independent parts of Q, `limit20()`). The .095 of sim11, with 32 relations, is a little below this limit.

Arm C checks the explanation with variants of the cell of sim11. In the pilot (400 programs, SE at most .016):

| Variant | Share of p < .025 | Explanation |
|---|---|---|
| Founding source left out | .088 | |
| All rows, but from two sources only | .113 | the number of sources matters, not the founder |
| All rows, three sources | .043 | one sound df beside the false one |
| Tau estimated from other, independent data | .015 | the link between tau and the residuals is needed |
| Equal SEs | .020 | 1/SD cannot stand in for a source |
| True tau, or one estimated tau for all relations | no test | 0 df |

With one precise source (.02, the others .15) the limit is **.161**. So .095 was not the worst case.

## What needs no simulation: `icc_z`

**The sign-flip test (`flip`).** r_i is the residual of a scored row from the weighted mean of the scored rows of its relation (weights 1 / (tau² + SE²)), divided by sqrt(tau² + SE²). E_rs is the sum of the r_i of source s in relation r. T is the sum over sources of (sum over r of E_rs)². Up to a constant this is the sum of the products of all pairs of rows that share a source and lie in different relations: the score statistic for a common correlation. For the reference distribution, all residuals of a relation change sign together, relation by relation. p is the share of flips with a T at least as large. tau² is the mean of the relations' tau², one for the program.

1. **It is exact with an estimated tau.** Let the error vectors of the relations be independent, each with a distribution that is symmetric about 0. Flipping relation r leaves its squared residuals, and so the estimated tau and all weights, as they are. It only changes the sign of its row of E. So all flips have the same distribution given the absolute values. A set of flips that is a group then gives P(p <= a) <= a (Hemerik & Goeman, 2018, *TEST, 27*, 811-825). Normal errors with any SEs and any tau satisfy this. It does not matter whether rows were left out, how few estimates a relation has, or how tau is estimated, if the estimator is an even function of the residuals of each relation. DerSimonian-Laird, Paule-Mandel and REML are. Commitments do not enter.
2. **It needs enough linked relations.** Let R be the number of relations with at least two scored rows, and C the number of separate groups that they form through shared sources. Flipping a whole group changes no T. So p is at least 2^(C - R), and p < .05 needs **R - C >= 5**: six relations if all are linked. For the two tests with a slope (statements 4 and 5) this is not a bound, because there a flip of a whole group changes the slope. For them it only says that there are enough links. With more than 10 relations only 512 flips are used; they are drawn again if 5% or more of them turn whole groups only.
3. **It does not see dependence within one relation.** Products of two rows of the same relation are the same in all flips.
4. **The slope (`flip_se`).** If small studies give larger estimates, the rows of an imprecise source are all too high and look dependent. `flip_se` takes out a slope on the SE that all relations share, again after every flip. If there is no such slope, this is linear in the signs and statement 1 holds. **If there is one, the test has no proof.** The observed T is free of the slope, but the flips turn it round in some relations only, so one common slope no longer takes it out. The test is then too cautious when the relations have similar weight (arm M), and it rejects too often when one relation dominates the fitted slope (arm U). Statement 3 does not hold for `flip_se`: the slope changes with the flips, and with it the products within a relation. With sources that link no relations it would still give p-values, some of them small, with nothing to test. So the condition of statement 2 is part of both tests.
5. **Flipping what the slope leaves (`flip_res`).** Take out the fitted slope, flip these residuals, fit the slope again. T is divided by the residual sum of squares, because the second fit shortens the flipped residuals but not the observed ones. The observed T is then free of the slope, and the flipped ones nearly so. This has **no proof**. The argument is for many relations of which none dominates the fitted slope, so that the error of the slope vanishes (the idea of Hemerik, Goeman & Finos, 2020, *Journal of the Royal Statistical Society B, 82*, 841-864). If one relation dominates, its noise sets the slope of all, and the error of the slope looks like an error of the source that is in all relations.
6. **Too little may be left after the slope.** With two scored sources of one SE each, nothing is left for `flip_se` and `flip_res`, for the reason given above for the F test. This is the layout in which sim11 found .095. **There the new test replaces a false alarm by "could not be tested", not by a sound test.** `flip` does test there, but cannot tell a shared source from a shared SE. In real data the SEs of a source differ a little. Then something is left, but so little that the test has almost no power, and the user would read "ok". So the share that is left is measured. Without a slope, T is z'Kz for independent standardized errors z, with K = PGG'P (G: the indicators of the sources; P takes out the means of the relations). With a slope, K becomes MKM (M takes out the slope). The share is the sum of the squared entries of the second matrix for pairs of rows from different relations, divided by the same sum for the first (`left20()`). **Below .10 the two tests are not done.** The .10 is a judgment: in the layout of sim11 the share is at most .0007 if the SEs of a source vary by up to 5%, .02 to .12 with 20%, and .24 to .90 with 50%; it is .97 in the TPB layout and .22 or more in all layouts of arms L, S, M and D in which it is not 0.

**Other repairs of the F test.** With one tau for the program (`f_one`) the false df is gone. But the test has no proof, and it is no better: in the pilot up to .105 with relations of different sizes and taus, and less power than the flip tests from 12 relations on. A parametric bootstrap has no proof either, because the distribution of F depends on the true taus. It would only repair the level of a test that has no information there. It is not run.

## What needs no simulation: `pit_commitment`

1. **Supplied tau, right:** twice the median p has a level of at most .05 (sim8, section 3.2).
2. **Supplied tau, wrong: no level holds.** Every z then has an SD other than 1, and the Anderson-Darling test finds any fixed difference if there are enough rows. The share goes to 1 as the program grows. How fast is open.
3. **Estimated tau: a parametric bootstrap does not repair it.** Take two estimates per relation, equal SEs, and commitments that are right and exact. As the number of relations grows, the PIT values settle on one distribution, and so do those of the bootstrap programs. Per row the Anderson-Darling distances from a uniform distribution are (`distance20()`, error at most .0002):

   | True tau / SE | 0 | 0.5 | 1 | 1.5 | 2 | 3 |
   |---|---|---|---|---|---|---|
   | True program | .0073 | .0030 | .0009 | .0073 | .0189 | .0459 |
   | Its bootstrap programs | .0028 | .0019 | .0006 | .0010 | .0034 | .0122 |

   The true distance is larger everywhere. So with many relations the bootstrap rejects **every** sound program of this kind. More relations do not help, because each brings its own unknown tau (the problem of Neyman & Scott, 1948, *Econometrica, 16*, 1-32).
4. **A direct test needs no tau.** `t_source`: average the errors of each source over all its relations, then a one-sample t test of these means. If commitments are exact, the means are independent and normal. The two-sided test then has a level of at most .05 for any SEs and taus (Bakirov & Székely, 2005, *Zapiski Nauchnykh Seminarov POMI, 328*, 5-19). `min_p` (`sim18-direct-test`): a t test of the source means in each relation with at least three sources, and the smallest p times the number of these relations. It has the level by Bonferroni's bound. Relations with fewer sources are not tested.

So with an estimated tau `pit_commitment` stays at most a note, whatever the run gives.

## What is open

Whether the flip tests keep their level when effects are skewed, and `flip_res` at all. How far the level is off when one relation dominates. Whether the tests find dependence, also when small studies give larger estimates. How large the error of a supplied tau may be. Whether the direct tests find what the PIT finds.

## Tests

| Name | Rule |
|---|---|
| `flip`, `flip_se`, `flip_res` | p < .05; all flips up to 10 relations, else a group of 512 flips; no test if R - C < 5; for the last two also if less than .10 is left |
| `f_now` | the F test of the package, p < .025, in relations with at least five estimates |
| `f_one` | the same with one tau for the program, in all relations |
| `pit_f` | twice the median p < .05, tau supplied as f times the true one, f = .5, 2/3, 1, 1.5, 2 |
| `pit_now`, `pit_boot` | tau estimated: twice the median p < .05; a parametric bootstrap with 99 draws, p <= .05 |
| `t_source`, `min_p` | p < .05 |

## Arms

608 cells. Arms L, S, M, U and P, which decide about levels, have 10,000 programs per cell, arms C, N, D and Q have 4,000, and arm B has 500. The F tests have 500 outside arm C: they are slow and decide nothing. k: estimates per relation; "mixed": 2, 3, 4, 5 in turn. SEs: `one-se` (one SE per source, .04 to .12), `precise` (one source with .02, the others .15), `uneven` (.03 to .30, in another order in each relation), `equal` (.10). Sources: `across` (one row in every relation), `ring` (one row in each of 4 neighboring relations), `pairs` (two rows in every relation), `own` (one row in all). In arms L, S, M, U, N and D all rows of the founding source are left out, but tau uses them.

- **C. The cause.** The cell of sim11 and five variants: 6 cells.
- **L. Level of the tests for `icc_z`.** k = 3, 5, mixed; 8 or 32 relations; tau 0, .15, or 0 to .25; three SE patterns; `across`, `ring`: 108. `pairs` with k = 5: 18. k = 2 with all rows scored: 18. The layout of the bundled TPB sheet: 1. Together 145 cells.
- **S. Skewed effects.** Skewness 2 (exponential), and one study in ten from a second population 3 SDs away; tau .10, .25; k = 3, 5; 8 or 32 relations; three SE patterns; `across`, `ring`: 96 cells.
- **M. Each estimate raised by 1 or 2 of its SEs.** Tau .05; 8 or 32 relations; three SE patterns; `across` and `ring` with k = 5 and mixed, `pairs` with k = 5; TPB: 62 cells.
- **U. One relation dominates.** One precise source (SE .02) has a row in every relation. Relation 1 has 13 more scored rows, 3 with SE .02 and 10 with SE .10, the others have 1, 2 or 3 more with SE .10, and each of these rows is the only one of its source. Tau .3 in relation 1 and 0 in the others, or .2 and .05. 8 or 32 relations; estimates raised by 0, 1 or 2 SEs: 12 cells. In programs without `flip_se` and `flip_res` these count as not rejected; the share of such programs is reported.
- **N. Other small-study effects.** Each estimate raised by 10 SE², or a true mean of .10 and only one in five of the estimates below 1.96 SEs published. k = 5, otherwise as M with `across` and `ring`: 24 cells. Decides nothing.
- **D. Power.** Errors of the rows of one source correlate .3. k = 3, 5, mixed; 6, 12 or 32 relations; tau .05, .15; `one-se`, `uneven`: 72. `pairs`, with the correlation between all rows of a source or only within a relation: 24. Estimates also raised by 1 or 2 SEs, k = 5, tau .05, three SE patterns: 36. TPB, raised by 0, 1, 2 SEs: 3. Together 135 cells.
- **P. `pit_commitment`, right commitments, supplied tau.** k = 3, 5; 8 or 32 relations; tau .05, .15; `equal`, `precise`, `uneven`; `own`: 24 cells.
- **Q. Commitments that are off.** By .10 in one direction, or by a normal error with SD .10 (so they are also too certain). k = 3, 5, 12; 8 or 32 relations; tau .05, .15; `equal`, `precise`; `own`, `across`: 96. TPB: 2. Together 98 cells. The PIT gets the true tau, its best case.
- **B. `pit_commitment`, right commitments, estimated tau .15.** k = 2, 3, 5; 30 or 75 relations: 6 cells.

**Cells without a test.** `flip_se` and `flip_res` have none in 60 of the 303 cells of arms L, S and M (36, 16 and 8) and in 26 of arm D: two scored sources of one SE each (`pairs` with k = 5, `across` with k = 3, and k = 2), and in arm D the mixed layout with 6 relations, of which 4 have two scored rows. They are reported as "no test", and enter no mean and no condition. In arm U with 32 relations less than .10 is left in nearly all programs, so there only `flip` is tested.

## Rules

A rate is *within the limit* if rate + 2 Monte Carlo SEs is at most .075, *above* it if rate - 2 SEs is more than .075, and otherwise *not settled*. The limit is the convention of the earlier studies. Not settled counts as not shown.

1. **`icc_z`.** A flip test qualifies if every cell of arms L, S, M and U in which it exists is within the limit, and if it finds the dependence in the TPB layout in at least .80 of programs (rate - 2 SEs; condition C2 of sim8). `flip_se` is taken if it qualifies, because of its proof for programs without a slope. `flip_res` is taken instead if it qualifies and `flip_se` does not, or if its mean power in the 38 cells of arm D with raised estimates is more than .05 higher. `flip` is taken if only it qualifies. The one that is taken replaces the F test, and `icc_z` may warn at p < .05. If none qualifies, `icc_z` stays at most a note, and `flip_se` replaces the F test for this note, because it is exact without a slope. The note then says that it is not reliable when small studies give larger estimates.
   **"Could not be tested"** is a result of its own, never "ok". It is given if R - C < 5 (statement 2), or if less than .10 is left after the slope (statement 6), with the reason.
2. **`pit_commitment`, estimated tau.** At most a note (statement 3). Arm B only shows the size of the problem in programs of ordinary size.
3. **`pit_commitment`, supplied tau.** It may warn only if every cell of arm P is within the limit for a supplied tau of 2/3, 1 and 1.5 times the true one. Otherwise at most a note. The range is a judgment. It is stricter than the standard for `coverage_narrow`, which may warn with a supplied tau because its level holds when that tau is right. The reason is specific to this check: its message blames the commitments although only tau is wrong, and `t_source` and `min_p` answer the question without tau. Whether `coverage_narrow` should meet the same demand is a question for another study.
4. **Where the reader is sent.** The help page names `t_source` and `min_p` as the tests of the question "is the commitment off?". If the PIT finds more than both (by more than .05 in mean power) for a kind of error, a layout of sources and a number of estimates per relation in arm Q, the page names this case, with the number of estimates, as what the note adds.
5. **Power.** The help page gives the power of the chosen test for 6, 12 and 32 relations, for `pairs` by SE pattern, and with raised estimates. It says that the test does not see dependence within one relation, and that two scored sources of one SE each cannot be tested.

If a rule leads to a choice that later looks worse, the record says so and the rule stands.

## Gates

The run is invalid if one fails.

1. In arm L, and in arm U without raised estimates, `flip` and `flip_se` reject in no more than .05 (one-sided exact binomial p of at least 1e-5 in each cell).
2. With 8 relations and all 128 flips, `flip` has the level 6/128 (`across` and `pairs`, k = 3 and 5; two-sided p of at least 1e-5).
3. `f_now` gives the .095 of sim11 in its cell, within 4 SEs of the difference.
4. With right commitments `t_source`, `min_p` and the PIT with the true tau reject in no more than .05 (as in gate 1).
5. For 200 random small programs: tau² as `tau2_estimate()`, the p-values of the flip tests as from `lm()` residuals and explicit pairs of rows, the PIT p as `chk_ad_p(chk_ad_stat())`, the t test as `t.test()`; all within 1e-8.
6. No missing values, except for the F tests (0 df), in the cells without a flip test, and for `flip_se` and `flip_res` in arm U. Layouts that must have no test have none: sources within one relation, one row per source, 8 relations in 4 linked pairs, and for the two tests with a slope `pairs` with `one-se`.
7. Finer grids change the two calculations by less than .0005 (level) and .0002 (distance).

## Known before the run

All pilots had at most 400 programs per cell, except for one table of an earlier version with 1,200, which arm C replaces, and a timing test with 1,000 whose rates nobody looked at. The full run uses other random numbers than the pilots.

1. **`flip_se` was shaped by pilots.** It first took out an intercept and used each relation's own tau. Both rejected too often in arm M. So it became a slope on the SE with one tau for the program, and arm M became a condition of rule 1.
2. **An independent reader** showed that `flip_se` loses its power when estimates rise with the SE, that it "tested" layouts without links, and that the PIT loses its advantage in rule 4 with 12 estimates per relation. `flip_res`, the condition R - C >= 5, arm N, the raised cells of arm D and k = 12 in arm Q came from this reading.
3. **`flip_res` was shaped by a pilot too.** Without the division by the residual sum of squares it rejected too often with 8 relations of two scored rows.
4. **A second independent reader tried to break `flip_res` and did.** If one relation has most of the information about the slope, and one source is in all relations, `flip_res` rejected in .27 to .32 of sound programs with normal effects and no small-study effect, and `flip_se` rejected too often once estimates rose with the SE. Arm U, the share that is left after the slope and its cut-off of .10 came from this reading. Arm U was built to show the failure, so its rates are not typical.
5. **The final version with 400 programs per cell** (SE of a rate of .05: .011). All gates passed.

| | `f_now` | `f_one` | `flip` | `flip_se` | `flip_res` |
|---|---|---|---|---|---|
| Arm L, largest rate (mean) | .193 (.032) | .105 (.026) | .073 (.046) | .075 (.047) | .090 (.048) |
| Arm S, largest rate (mean) | | | .085 (.048) | .073 (.047) | .080 (.048) |
| Arm M, largest rate (mean) | | | 1.000 (.379) | .060 (.019) | .068 (.045) |
| Arm N, largest rate (mean) | | | 1.000 (.327) | .073 (.029) | .080 (.043) |
| Arm U, 8 relations: not raised; raised | | | .065; .785 | .065; .260 | .298; .305 |
| Power, TPB layout | .993 | .980 | .998 | .998 | .998 |
| Power, `ring`, k = 5; 6, 12, 32 relations | .15, .39, .72 | .16, .40, .76 | .18, .53, .85 | .17, .51, .84 | .15, .51, .85 |
| The same, three SE patterns, tau .05, raised by 1 SE | | | (.30, .62, .85) | .09, .24, .42 | .15, .50, .85 |
| The same, raised by 2 SEs | | | (.43, .61, .67) | .04, .08, .15 | .15, .48, .86 |
| Power, `ring`, k = 3; 6, 12, 32 relations | | .05, .10, .23 | .07, .22, .42 | .06, .18, .38 | .08, .20, .41 |
| Power, `pairs`, `uneven` | .21, .36, .57 | .23, .36, .56 | .18, .41, .61 | .18, .41, .59 | .24, .43, .61 |
| Power, `pairs`, `one-se` | .06, .15, .31 | no test | .21, .42, .64 | no test | no test |

- So rule 1 is expected to find that **no test qualifies**: `flip` fails in arms M and U (so its power with raised estimates, in brackets, means nothing), and `flip_se` and `flip_res` fail in arm U. `icc_z` then stays at most a note, and `flip_se` gives it. The full run can still show how far the levels are off, and whether `flip_se` and `flip_res` keep their level in arms L, S and M.
- With 32 relations in arm U less than .10 was left after the slope in every program, so the two tests with a slope were not done.
- `pit_boot` rejected up to .552 of sound programs and `pit_now` up to .970 (arm B).
- With a supplied tau of 1.5 times the true one the PIT rejected right commitments in up to .800, with 2/3 in up to .743, with the true tau in up to .035. So rule 3 is expected to give "at most a note".
- Rule 4: the PIT found more only for errors in either direction, one row per source, and 3 or 5 estimates per relation (.367 and .460; the better direct test .124 and .320). With 12 estimates `min_p` was better (.855 against .624), and in the TPB layout too (.998 against .803).

## Limits

- Known SEs and independent relations apart from shared sources. Arm S is the only test of effects that are not symmetric, and it decides only for these shapes and sizes.
- In arm M the shift is exactly in line with the SE, the form that the slope takes out. Arm N has two other forms, each in one size.
- The flip tests look for a positive correlation that is alike in all relations. If the errors of a source go up in some relations and down in others, they find less.
- `t_source` needs commitments that are stated as exact. The error of an estimated commitment is shared by all its sources.
- Arm P has one row per source. When sources have several rows, each draw of the PIT has fewer rows, so a wrong tau should be found less often. This is not tested.
- `qtp_reviews()` is not simulated. Statement 1 holds there if samples of different relations are linked only by papers.
