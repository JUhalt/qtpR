# sim11-small-relations: record

Run 2026-12-22 at commit 5079c8f (the frozen protocol): 869,000 programs in 216 layouts, 13 of them in stage 2, and 6,000 programs with the layout of the TPB data. None failed. All gates passed. The run took 137 minutes on 9 workers.

**Record: rule 1, K = 5. `icc_z` uses the relations whose tau rests on at least five estimates.**

| Relations used | Independent rows: largest share of p < .025 | Plus two SEs (bound .05) | TPB layout, independent rows | TPB layout, dependence found |
|---|---|---|---|---|
| all (K = 2, the test until now) | **.152** | .165 | .019 | .992 |
| K = 3 | **.152** | .165 | .019 | .992 |
| K = 4 | **.083** | .087 | .020 | .992 |
| **K = 5** | .041 | .049 | .018 | .991 |
| K = 8 | .034 | .041 | .022 | .988 |

**Why small relations fail.** The DerSimonian-Laird tau of two estimates makes their standardized difference exactly 1 whenever it is above 0. With three or four estimates a tau that fits the sample too closely has the same effect in weaker form. The residuals of the F test are then too even, and small differences between sources look large. The largest share by the number of estimates in each relation is .147, .152, .083, .041 and .034 for 2, 3, 4, 5 and 8. In the mixed layouts, where large relations stand beside small ones, no K gave more than .040.

**The TPB data.** 13 of the 35 scored relations have five or more estimates, with 235 of the 267 scored rows. They stay past the cut-off: F(45, 176) = 5.23, p < 1e-6; with all relations F(46, 185) = 5.01.

## Checked afterwards: at most a note

The study stops at 8 relations and scores all rows or the later rows. `qtp()` leaves out all rows of the founding source by default (`holdout = "source"`), which the study did not cover. So the worst layout for five estimates (true tau 0, one SE per source, two rows of each source in every relation) was run again with this third set of rows, more relations and other sizes (`afterwards.R`, 4,000 programs per layout; `afterwards.csv`). Share of p < .025 in programs with independent rows, by the number of relations (4 / 8 / 16 / 32):

| Estimates per relation | All rows scored | Founding source left out |
|---|---|---|
| 5 | .039 / .047 / .049 / **.060** | .043 / **.074** / **.091** / **.095** |
| 6 | .034 / .035 / .043 / .040 | .045 / **.061** / **.075** / **.081** |
| 8 | .028 / .031 / .030 / .026 | .037 / .038 / .038 / .046 |
| 12 | .026 / .025 / .025 / .034 | .029 / .030 / .030 / .036 |

SEs are at most .005. With later rows only, the share is at most .041. An earlier run of the first row, with all rows scored and 20,000 programs per layout, gave .045, .050 and .051 (SE .0015) for 8, 16 and 32 relations, so the .060 is partly chance.

- **Why** the share is higher without the founding source was not studied.
- **What follows.** K = 5 is what the frozen rule gives, and `icc_z` uses it. But the largest share under the default setting is .095, above the bound of .05. By the rule of issue 45 the check therefore gives at most a note. A larger K was not chosen, because it would rest on numbers seen before the rule.
- **Later (2027-01-01): another test.** [`sim20-check-levels`](../../sim20-check-levels/report/RECORD.md) found why the share is higher without the founding source: two scored sources leave nothing to test, and the estimated taus open a false comparison. `icc_z` now uses a sign-flip test, and the minimum of five estimates is gone.

**Limits.** Normal errors, known SEs, DerSimonian-Laird tau in each relation, up to 8 relations in the study and 32 in the check afterwards. Review fits and other kinds of tau were not tested.

**Files.** `verdict.txt`: the printout. `afterwards.R`, `afterwards.csv`: the check made afterwards. `shares.csv`: the share for every layout, set of scored rows and K. `tpb.csv`: the shares for the TPB layout.
