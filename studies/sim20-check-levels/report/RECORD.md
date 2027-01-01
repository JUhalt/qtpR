# sim20-check-levels: record

Run 2027-01-01 at commit f298ae3 (the frozen protocol): 608 cells in 28 minutes with 6 workers. All seven gates passed. No rule was changed.

**Record: neither check may warn. `icc_z` gets a better test, a sign-flip test across relations (`flip_se`), and stays at most a note. `pit_commitment` stays at most a note, also with a supplied tau.**

## What a user should know

1. **The old F test of `icc_z` was too liberal in some programs, and the cause is now known.** With two scored sources it has nothing to test, and the estimated taus open a false comparison (protocol, "Why `icc_z` passes more often"). Chance passed its cut-off of .025 in up to .158 of programs with independent rows. By calculation the limit is .100 in the layout of sim11 and .161 with one precise source.
2. **The sign-flip test keeps its level of .05 when estimates do not depend on their SEs.** With independent relations and symmetric errors this is then a theorem, whatever the SEs, tau and number of estimates. In the 189 cells of arms L and S with a test the largest rate was .054, also with skewed effects.
3. **It needs six linked relations.** With fewer there is no test. It does not see dependence between rows of one source within a relation. The F test could see that when sources have several rows in a relation (hardly in the layouts of arm D: .018 to .070), so programs with few relations lose a test and keep the design effect, which is an estimate without an error rate.
4. **Small studies with larger estimates are its weak point.** It then finds less, and if one relation also has far more rows than the others, chance passes it in up to .269 of programs.
5. **With few relations it finds little.** A correlation of .3 was found in .15 to .30 of programs with 6 relations, .39 to .68 with 12 and .61 to .90 with 32 (five estimates per relation, means over tau). With three estimates per relation it was .05 to .13, .18 to .34 and .37 to .57. In the layout of the bundled TPB sheet it was found in .988.
6. **`pit_commitment` cannot tell a wrong commitment from a wrong tau.** With a supplied tau of 1.5 times the true one it was past its cut-off in up to .785 of programs with right commitments, with two thirds of it in up to .716, and with the true tau in at most .027.

## The rules

**Rule 1, `icc_z`: no test qualifies, so the check stays at most a note, and `flip_se` gives it.** Limit: rate + 2 Monte Carlo SEs at most .075. Largest rate (number of cells not within the limit, of the cells with a test):

| Arm | `flip` | `flip_se` | `flip_res` |
|---|---|---|---|
| L: normal effects | .055 (0 of 145) | .054 (0 of 109) | .066 (0 of 109) |
| S: skewed effects | .053 (0 of 96) | .053 (0 of 80) | .061 (0 of 80) |
| M: each estimate raised by 1 or 2 SEs | 1.000 (41 of 62) | .049 (0 of 54) | .064 (0 of 54) |
| U: one relation dominates | 1.000 (8 of 12) | .269 (4 of 6) | .287 (6 of 6) |

`flip_res` found more than `flip_se` when estimates were raised (.193 on average), but it failed arm U also without any small-study effect. The finding says that the test is not reliable when small studies give larger estimates.

**"Could not be tested"** is given with fewer than five links (relations minus separate groups of linked relations), or if less than .10 of the information is left after the slope.

**Rule 2, `pit_commitment` with an estimated tau: at most a note.** The test passed in up to .970 of sound programs and its parametric bootstrap in up to .556.

**Rule 3, `pit_commitment` with a supplied tau: at most a note.** 23 of 72 cells were not within the limit.

**Rule 4, where the reader is sent: `commitment_off` (`min_p`) for single commitments, a t test of the source means (`t_source`) for all together.** With 3 or 5 estimates per relation and all commitments off in the same direction, `min_p` finds little (.11 and .27) and `t_source` much (.92 and .97). The PIT found more than both direct tests only for errors in both directions, one row per source, and 3 or 5 estimates per relation, and there it had the true tau: .37 against .12, and .45 against .32.

**Rule 5, power.** Means over tau .05 and .15, correlation .3, five estimates per relation. "-": no test.

| Sources | SEs | 6 relations | 12 | 32 |
|---|---|---|---|---|
| one row in every relation | one per source | .25 | .57 | .80 |
| | uneven | .30 | .68 | .90 |
| one row in each of 4 relations | one per source | .15 | .47 | .84 |
| | uneven | .17 | .50 | .86 |
| two rows in every relation | one per source | - | - | - |
| | uneven | .17 | .39 | .61 |

With each estimate raised by 1 or 2 SEs (tau .05), the same test with 32 relations:

| Sources | SEs | not raised | 1 SE | 2 SEs |
|---|---|---|---|---|
| one row in every relation | one per source | .80 | .80 | .80 |
| | uneven | .89 | .82 | .59 |
| one row in each of 4 relations | one per source | .85 | .74 | .39 |
| | uneven | .86 | .26 | .00 |

## What the package does

- `icc_z` uses `flip_se` with the cut-off `icc_p` = .05. With more than 10 relations it uses 512 flips, drawn with a fixed seed, so the p-value does not depend on `seed`.
- **Three differences from the study.** (a) Relations in which all rows come from one source are left out. They say nothing about sources, and in the protocol's count they would pass for links. This choice does not use the estimates, so the theorem covers it. The layouts of the arms that decide have no such relation. (b) If no change of signs gives a p below .05, for example because one of six relations has equal estimates, the check says that it could not be tested. The set of values of the statistic is the same for every change of signs, so this choice leaves the test exact. (c) A departure from rule 1: when no source has two scored rows the check says "ok", as before, and not "could not be tested". There is then no dependence within a source to look for.
- p does not depend on the random number generator that the user has chosen. With more than 10 relations it depends on the names of the relations, because these decide which relation gets which signs: about .01 near .05.
- The package code gives the p-values of `run.R` in random small programs, apart from (b) (see the pull request).

## Limits

Those of the protocol. `qtp_reviews()` was not simulated; the theorem holds there if samples of different relations are linked only by papers. The old F test was not studied for a program with a single relation, where the reason for its failure, taus that differ between relations, does not exist. Whether it could serve there is open.

## Files

`verdict.txt` is the printed output of the run, `rates.csv` has every cell.
