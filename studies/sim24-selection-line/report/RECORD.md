# sim24-selection-line: record

Run 2027-01-01 at commit 01c4627 (the protocol, fixed before the run): 413 cells in 44 minutes on 6 cores. `verdict.txt` has the printout of the rules, `cells.csv` all rates.

## Verdict: the check may be proposed, as a note

| Rule | Result | |
|---|---|---|
| 1. False findings at most .075, in each of 189 cells | largest .069 (two groups of effects, 6x50) | met |
| 2. Several estimates per source | largest .056 | rows count as independent |
| 3. Harder cases above .075 | estimates **and** SEs rounded to .01: up to .114; planned sizes: up to .076 | the help must name both |
| 4. Strong selection (w = .2) found in at least .80 of programs, in at least 8 of 16 cells | 10 of 16 | met |
| 5. The power that the check states differs by at most .10 from the share found | .006 to .082 too low | it may be printed |
| 6. Severity | | at most a note |

The maintainer decides whether the check enters the package, where, and under which name.

## What it finds

Share of programs with a finding, for true means of 0, .1, .2 and .3:

| Programs | Tau | Strong selection (w = .2) | Weaker selection (w = .5) |
|---|---|---|---|
| 6 relations of 10 | .10 | .62, .67, .58, .28 | .18, .23, .23, .18 |
| 6 relations of 10 | .25 | .45, .43, .32, .12 | .15, .18, .16, .10 |
| 6 relations of 20 | .10 | .86, .91, .83, .62 | .27, .36, .36, .28 |
| 6 relations of 20 | .25 | .71, .68, .61, .52 | .25, .26, .24, .22 |
| 6 relations of 40 | .10 | .99, 1.00, .98, .89 | .45, .58, .53, .46 |
| 6 relations of 40 | .25 | .94, .91, .87, .78 | .38, .40, .37, .36 |

- **It needs many studies near the line.** About 120 studies with small true effects are enough for strong selection. Weaker selection is mostly missed, even with 240.
- **Stopping when significant gives a finding, too** (.75 to .98), although nothing is unpublished. So a finding does not say that results are missing.
- **It does not see whole studies that were selected by another result** (.04 to .07), even if that result correlates .8 with ours.
- **It needs the z of the published test.** With random errors of 10% in the SEs it finds strong selection in only .21 to .40 of programs.

## Why not count all significant results?

`all-results.R` calculates this for a record without any selection, where effects are not normal. Counting all results above the line and comparing with normal effects gives false findings in up to .78 of records with 120 studies and .98 with 300 (tau .25). With the sample sizes of the two bundled sheets it is .81 and .57 when effects are skewed to the right, and .78 and .46 with a few large effects. Close to the line the same shapes give at most .07.

## The bundled sheets

These data were looked at before the rules were fixed. So this is an example and no evidence.

- **Threat and attitudes:** 8 results lie in the window. This cannot be tested. In programs with the same layout it could be tested in 3% of cases.
- **Intention and behavior:** 14 results just above the line and 2 just below it, T / sqrt(I) = 1.75, p = .040. By the rule this is a finding. The check would find strong selection in about .32 of such records.

## Checks of the code

- The code of the earlier pilot, by another reader, gave the same test values for the same 2,000 programs in five settings (largest difference 2e-14).
- The formulas of the model agree with 4 million simulated results.
- The simulated rates agree with the calculation for large records: for 6 relations of 20 and of 40, w = .2, the same 10 of 16 cells reach .80.

## Limits

Tau and the mean were the same in all relations of a program. The SEs lay between .05 and .15, except in the layouts of the two sheets. With a true mean of .5 and a tau of .10 or less nearly all results are significant. Then the test often cannot be done, and the rates of false findings are near 0. That makes the average rate look better than it is, so read the largest ones.
