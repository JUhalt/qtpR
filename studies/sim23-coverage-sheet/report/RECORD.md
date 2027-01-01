# sim23-coverage-sheet: record

Run 2027-01-01 at commit 1002de2 (the protocol, fixed before the run): cells 2926 to 3044 of the design of [`sim7-coverage-release`](../../sim7-coverage-release/protocol.md), with 50,000 programs each, in 15 minutes on 7 cores. The other 2,925 cells are those of sim7. None of the eleven functions of `R/check.R` behind them has changed since. All gates passed.

## Record: COVERED

The coverage checks of `qtp_check()` keep both promises for the present sheet (323 scored rows), if the SDs are right and tau is known:

| | sim7 | now |
|---|---|---|
| Within a relation, chance finds "too narrow" in at most | .0250 | .0250 |
| Within a relation, chance finds "too wide" in at most | .0249 | .0249 |
| In a program, chance gives a warning per direction in at most (without the correction) | .0247 (.716) | .0247 (.716) |
| Layouts of 92 in which the check cannot warn in some direction | 18 | 18 |

These largest values come from layouts that do not depend on the sheet, so they could not become smaller. The run shows that no layout of the present sheet makes them larger. The list of layouts in which the check cannot warn is the same as in sim7. The one entry that was open stays in it ("too wide" at r^2 = .80 with 50 relations).

**This is not a warrant.** It carries the evidence and the limits of the earlier tests to the sheet that the package ships. It does not show that this test or this correction is the best one.

## The bundled sheet

| | Commitments | Reference |
|---|---|---|
| Scored rows; tested relations | 323; 15 | 322; 14 |
| Within a relation, chance finds "too narrow" / "too wide" in at most | .0241 / .0232 | .0226 / .0236 |
| In a program, chance gives a warning without the correction | .199 / .142 | .169 / .143 |
| The same with the correction, upper bound | .0171 / .0103 | .0183 / .0132 |
| A relation whose intervals are 40% too narrow (3 of them are) gets a warning, without and with the correction | .136, .025 | .548, .360 |

- **The check can warn on this sheet,** in both directions and for both forecasters.
- **It seldom does.** A relation of the commitments with intervals that are 40% too narrow gets a warning in only 2.5% of programs, and in 3.4% with the sheet of sim7. The main reason is that 5 of the 15 tested relations now have only five rows (2 of 12 before). A relation with fewer than 10 rows can get a note but never a warning. So no warning is no evidence that the intervals are right.

These numbers describe the test with a known tau. In `qtp_check()` it gives a warning only in some cases. With an estimated tau the checks for intervals that are too narrow give at most a note, and `coverage_wide` always gives at most a note.

## What follows

`?qtp_check` gives the numbers of this run. No code, no default and no result of a check changes.

## Files

- `verdict.txt`: the printout of the rule. It was written for sim7. Where it says "sim7" or "the repository's at 1d9a567" it means the present run, and "CHA-044" in the lines "C2" means the list of sim7.
- `cells-sheet.csv`: the 119 cells. `manifest.txt`, `session.txt`: the run. Folder names are replaced by `<out>` and `<repo>`.
