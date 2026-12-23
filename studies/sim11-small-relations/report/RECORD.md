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

**The TPB data.** 13 of the 35 scored relations have five or more estimates, with 235 of the 267 scored rows. The warning stands: F(45, 176) = 5.23, p < 1e-6; with all relations F(46, 185) = 5.01.

**Checked afterwards, not part of the rule.** The study stops at 8 relations, and for three and four estimates the share grew with the number of relations. So the worst layout for five estimates (true tau 0, one SE per source, two rows of each source in every relation, all rows scored) was run again with more relations, 20,000 programs each:

| Relations of five estimates | 8 | 16 | 32 |
|---|---|---|---|
| Share of p < .025 (SE .0015) | .045 | .050 | .051 |

The share levels off at the bound. In 21 more layouts with 8, 16 or 32 relations (3,000 programs each: tau 0 or .05, both kinds of sources, all rows or later rows) it was at most .042, apart from the repeats of the worst layout. A program in which every relation has exactly five estimates, nothing varies between studies, and each source has one SE is thus the limit of what this rule covers.

**Limits.** Normal errors, known SEs, DerSimonian-Laird tau in each relation, up to 8 relations in the study and 32 in the check afterwards. Review fits and other kinds of tau were not tested; there `icc_z` stays at most a note.

**Files.** `verdict.txt`: the printout. `shares.csv`: the share for every layout, set of scored rows and K. `tpb.csv`: the shares for the TPB layout.
