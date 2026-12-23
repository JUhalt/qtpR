# sim10-dependence-test: record

Run 2026-12-22 at commit 1df0252 (the frozen protocol): 490,000 programs in 53 cells, none failed. All gates passed. The run took 16 minutes on 8 workers.

**Record: E replaces Z, and `icc_z` may warn where it may now.** Z is the F test of the standardized errors, which `icc_z` used. E is the F test of the estimates, which takes no commitment.

| Share of programs in which the test passes p < .025 | Z | E | Bound |
|---|---|---|---|
| Independent rows, commitments right on average: largest share of 24 layouts | .033 | .036 | .05 |
| Independent rows, commitments off by one predictive SD: largest share of 24 layouts | **.874** | .036 | .05 |
| Errors within a source correlate .3, TPB layout | .990 | .989 | at least .80 |

Monte Carlo SEs in this table are at most .004. The largest share of E is .0362 (SE .0019), with 4 relations of 5 rows and tau .15.

**Where Z fails.** Its share under a bias is above .05 by more than two SEs in five layouts. Four have one SE per source: .874 and .356 with a true tau of 0, .487 and .171 with .05 (16 and 4 relations). The fifth is a regular layout of sim8 (16 relations of 25 rows, tau .05): .075. sim8 did not see this, because all its sound programs had commitments that were right on average.

**Reported, not decisive:**

- With 4 relations of 12 rows, E finds the dependence in .516 of programs (Z .544; SE .011 each). With 16 relations and one SE per source it finds it in .952 (Z .959).
- When every estimate is raised by one SE (small-study effects), E passes in .036 (TPB layout) and .051 of programs with independent rows, Z in .095 and .155.
- In the two layouts in which each source has one scored row, there is nothing to test.

**What follows.** The third condition of sim8, that dependence changes a number the package reports, concerns the violation and stands. The maintainer accepted a warning by the F test of sim8 on 2026-12-22. This record supports the same warning with the test that does what was meant.

**Later (2026-12-22): `icc_z` stays a note.** Programs of small relations were not part of this study. `sim11-small-relations` and the check in its record found that chance passes E too often there. The test itself, E in place of Z, stays.

**Limits.** Normal errors, known SEs, tau estimated in each relation (DerSimonian-Laird), one size of bias and one of dependence. Review fits, other kinds of tau and levels above .025 were not tested; there `icc_z` stays at most a note.

**Files.** `verdict.txt`: the printout. `shares.csv`: its table. The p-values of all programs (31 MB) are not in the repository; `run.R` makes them again.
