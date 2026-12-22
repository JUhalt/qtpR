# sim7-coverage-release: record

Run 2026-12-21 and 22 at commit 8928387 (the frozen protocol): 3,044 cells, 50,000 programs in each of the 644 simulated ones, 4.7 hours on 8 cores. All gates passed.

## Record: COVERED, BLIND LIST CHANGED

The record of CHA-044 (C) now covers the bundled sheet (md5 7b26e1ad2c1bf1606216d6fd38805517). The verdict line is the same: `1-EITHER ; B: 2-CAP-BLIND ; J: 2-CAP-BLIND`. One entry was added to the list of layouts in which the capped rule cannot warn.

**This is not a warrant.** It carries the evidence and the limits of CHA-044 to the sheet that the package ships. It does not show that the joint test or the cap is the best rule.

| | CHA-044 | This run |
|---|---|---|
| Largest rate of "too narrow" within a group (joint test; bound .025) | .02499 | .02499 |
| Largest rate of "too wide" within a group | .02500 | .02491 |
| Largest probability of a false warning in a program, no adjustment | .716 | .716 |
| The same under the cap, upper bound | .0247 | .0247 |
| Layouts of 92 in which the capped rule cannot warn in some direction | 18 | 18 |

## The bundled sheet

| | Commitments | Reference |
|---|---|---|
| Scored rows; tested groups | 267; 12 | 266; 12 |
| Largest rate within a group, "too narrow" / "too wide" | .0248 / .0247 | .0227 / .0205 |
| Probability of a false warning without the cap, "too narrow" / "too wide" | .196 / .162 | .179 / .144 |
| The same under the cap, upper bound | .0185 / .0115 | .0180 / .0101 |
| Correct warning for a relation whose intervals are 40% too narrow (3 of the 12 are), without and with the cap | .168, .034 | .564, .357 |

- **The check can warn on the bundled sheet**, in both directions and for both forecasters.
- **It seldom does.** A relation of the commitments with intervals 40% too narrow gets a correct warning in 3.4% of programs. A note, which needs no adjustment across groups, comes more often. No warning is therefore no evidence that the intervals are right.

## What was open before the run

Section 14 of the protocol foresaw the verdict line and left four entries of the blind list open. One of them is now in the list: 50 groups with the sizes of the bundled sheet and r^2 = .80, in the "too wide" direction. The other three are not. No bundled fit has such a layout.

The 2,925 cells that do not depend on the sheet equal those of CHA-044 in all 284 columns.

## What follows

- `?qtp_check` gives the numbers of this run for the TPB layouts, and the new entry in the table of blind layouts.
- No code changes, no default changes, and no check result changes.

Not covered: fits whose tau is estimated from the same rows (`studies/sim5-fitted-tau` shows that this matters in small relations), a sheet with other groups, and other families or levels for the adjustment.

## Files

- `verdict.txt`: the printout of the frozen rule. `manifest.txt`, `session.txt`: the run. Folder names are replaced by `<out>` and `<repo>`.
- `cells-sheet.csv`: the 119 cells that depend on the sheet. The full `cells.csv` (md5 0312b3ac5fd094f97af4d6412ab75a09) is not in the repository because of its size; its other cells equal those of CHA-044.
