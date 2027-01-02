# sim24-selection-line: record

Run 2027-01-01 at commit 01c4627 (the protocol, fixed before the run): 413 cells in 44 minutes on 6 cores. `verdict.txt` has the printout of the rules, `cells.csv` all rates.

**Read this first.** A review after the run found that the test gives far more false findings than .114 when estimates and SEs have two decimals and the SEs are smaller than here: .67 with 300 studies and SEs of .03 to .06. [sim25](../../sim25-rounded-results/report/RECORD.md) repairs this: at most .060 in 146 settings. The sentences marked *(review)* come from the same review. Its scripts are not kept here, so their numbers cannot be checked from this folder. No rule and no result of this study was changed.

## Verdict: the check may be proposed, as a note

| Rule | Result | |
|---|---|---|
| 1. False findings at most .075, in each of 189 cells | largest .069 (two groups of effects, 6x50) | met |
| 2. Several estimates per source | largest .056 | rows count as independent *(review: tried with 3 rows per source only; with 10 nearly identical rows it was .16)* |
| 3. Harder cases above .075 | estimates **and** SEs rounded to .01: up to .114; planned sizes: up to .076 | the help must name both |
| 4. Strong selection (w = .2) found in at least .80 of programs, in at least 8 of 16 cells | 10 of 16 | met |
| 5. The power that the check states differs by at most .10 from the share found | .006 to .082 too low | it may be printed |
| 6. Severity | | at most a note |

Rounding and planned sizes had already given more than .075 in the first try. The protocol put them under rule 3, so rule 1 did not test them. *(review)*

The rates hold for records of up to about 300 studies. With more studies they grow: for planned sizes the calculation gives .085 with 600 studies, .098 with 1,000 and .126 with 2,000. *(review)*

Rule 5 covers the 16 cells of part D. In part E the stated power was .25 to .47 too high when the SEs had errors of 10%, and .41 to .86 too high when studies were selected by another result. It was also too high by up to .09 when all true effects were 0, and by .13 when all were -.05. *(review)*

Rule 6 fixed the words "more results just above the line of significance than just below it". The check says "more above than expected", because a finding is possible with fewer results above than below. *(review)*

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

- **It needs many studies near the line.** About 120 studies are enough for strong selection if true effects are small and tau is about .10. With tau .25 about 240 are needed. Weaker selection was found in .22 to .36 of programs with 120 studies and in .36 to .58 with 240. With SEs below .05 fewer results lie near the line, and the check finds less.
- **Stopping when significant gives a finding, too** (.75 to .98), although nothing is unpublished. So a finding does not say that results are missing.
- **It does not see whole studies that were selected by another result** (.04 to .07), even if that result correlates .8 with ours.
- **It needs the z of the published test.** With random errors of 10% in the SEs it finds strong selection in only .21 to .40 of programs.

## Why not count all significant results?

*Calculated after the run; not part of the protocol.* `all-results.R` calculates this for a record without any selection, where effects are not normal. Counting all results above the line and comparing with normal effects gives false findings in up to .78 of records with 120 studies and .98 with 300 (tau .25). With the sample sizes of the two bundled sheets it is .81 and .57 when effects are skewed to the right, and .78 and .46 with a few large effects. Close to the line the same shapes give at most .07.

## The bundled sheets

These data were looked at before the rules were fixed. So this is an example and no evidence.

- **Threat and attitudes:** 8 results lie in the window. This cannot be tested. In programs with the same layout it could be tested in 3% of cases.
- **Intention and behavior:** 14 results just above the line and 2 just below it, T / sqrt(I) = 1.75, p = .040. By the rule this is a finding. The check would find strong selection in about .32 of records with the same 16 results in the window. In programs with this layout .050 had a finding with strong selection and .034 without. With selection only .13 could be tested at all. These cells take the published mean as the true mean, although selection would have moved it. With a true mean that is .06 lower the .050 becomes .14. The protocol did not expect a finding here. *(review)*

## Checks of the code

- The code of the earlier pilot, by another reader, gave the same test values for the same 2,000 programs in five settings (largest difference 2e-14).
- The formulas of the model agree with 4 million simulated results.
- The simulated rates agree with the calculation for large records: for 6 relations of 20 and of 40, w = .2, the same 10 of 16 cells reach .80.
- The scripts of the first two checks are not kept here.
- The review wrote the test a third time from the protocol. It gave the same values (largest difference 3e-14) and, in six cells, the same rates within chance.
- Proof 3 of the protocol needs the same slope in all results, or a nearly flat density. For errors of the estimated means it holds only roughly. The simulation shows that they do little harm. *(review)*

## Limits

Tau and the mean were the same in all relations of a program. The SEs lay between .05 and .15, except in the layouts of the two sheets. With a true mean of .5 and a tau of .10 or less nearly all results are significant. Then the test often cannot be done, and the rates of false findings are near 0. That makes the average rate look better than it is, so read the largest ones.
