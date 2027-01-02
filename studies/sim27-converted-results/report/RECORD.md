# sim27-converted-results: record

Run on 2 January 2027 at commit aedb289 (protocol and code, fixed before the run): 221 cells in 2.1 hours. `verdict.txt` has the printout of the rules, `cells.csv` all rates. No rule was changed.

## Verdict

| Rule | Result | |
|---|---|---|
| 1. Without the changes it is the test of sim26 | largest difference in z 5.6e-08, in the stated chance 5.8e-05 | passed |
| 2. False findings at most .075 in every cell. Typed correlations (A) | .030 to .060 in 54 cells | passed: change A is used |
| Known steps (B), limits of *p* (E), several rows per source (H), not normal (S) | at most .061, .045, .049, .063 | passed |
| Hidden steps (C) | one of 24 cells at .077 | **named in the help** |
| Other conversions (F) | 3 of 26 cells: .076, .122, .185 | **named in the help** |
| 3. Gaps at *p* = .05 and .01 | results known as "p < .05": up to 1.00 false findings without gaps, at most .045 with them | gaps are used |
| 4. Skipped without need: at most .05 (A, B, E, H, S) | at most .011 in 125 cells | passed |
| Conversions in which the test does no harm | 2 of 23 cells at .92 and 1.00 | reported |
| 5. Stated chance at most .05 too high, .15 too low | .100 too low to .084 too high | **too high in 2 of 42 cells: no number for such values** |
| 7. The check gives at most a note | | |

The gaps cost little: strong selection was found in .564 of programs on average, and in .572 without gaps.

## The cells that exceed a limit

| Values | SEs | False findings with 20 and 50 studies per relation |
|---|---|---|
| *g* computed from a *d* with two decimals. *g* has all its decimals, the SE has two | .05 to .15 | .122 and .185 |
| The estimate has two decimals, the SE was computed from a *p* with three | .05 to .15 | .062 and .076 |
| Estimate and SE typed, then times .5513, with four decimals | .05 to .15 | .077 and .024 |

**The label of the first row is misleading in the code.** It says "Hedges g with two decimals", but only the SE is rounded there. So `extra.R` looked at four forms after the run. It gave .169 for this form. With *g* and SE both exact, both with two or both with three decimals it gave .039 to .058. So *g* itself is not the problem. The problem is an estimate that comes from a rounded number but has many decimals: the check cannot see the rounding. Each study has its own factor, so equal values of *z* do not betray it either.

**Skipped without need.** Log odds ratios from odds ratios and SEs with two decimals, SEs of .03 to .06. Their steps are so coarse that the test could be wrong, but in these two cells it was not.

## The stated chance to find strong selection

A clean result comes with the chance that the test would have found strong selection. In part D this number was too high only for typed correlations of studies that all have n = 200, with a true mean of 0 (.765 against .681, and .962 against .878). There 30% and 71% of the sheets are skipped, and these have the strongest signs of selection: tested anyway, .91 and .98 of them would give a finding. The number does not take this into account.

`extra.R` and `extra-half.R` looked further after the run:

| Values | Stated chance minus share found |
|---|---|
| Typed correlations, 5 other sets of sample sizes | -.135 to +.030 |
| Half of the correlations typed, all n = 200 | -.082 to -.002 |
| Exact values or two decimals, all SEs .07 or SEs of .06 to .08 | -.263 to -.041 |

So the number can be much too low when the SEs are nearly equal. It starts from the mean and tau of the selected record. Two rules follow:

- **No number if more than half of the results near the line are typed correlations.** The protocol says "no number for such values". This is the wide reading: it also drops the number where sizes differ, where it was right.
- **Otherwise the message says "at least about".** The protocol asks for this if the number is more than .15 too low. In part D it was not, in the extra settings it was.

## Results that are not significant and were coded (part G, no rule)

| Share coded | Coded as 0 | Coded as *p* = .50 |
|---|---|---|
| 20% | .149 | .145 |
| 50% | .461 | .457 |

This cannot be repaired: such coding removes results from the range below the line, as selective publication does. The help says to leave them out.

## How much strong selection it finds

One in 5 results below the line published, tau = .10. The true means are 0, .15 and .30.

| Values | SEs or sizes | 120 studies | 240 studies |
|---|---|---|---|
| Exact | .05 to .15 | .82, .86, .58 | .97, .99, .84 |
| Exact | .03 to .06 | .69, .46, .00 | .95, .74, .00 |
| Two decimals | .05 to .15 | .69, .68, .49 | .89, .92, .73 |
| Two decimals | .03 to .06 | .37, .25, .00 | .53, .39, .00 |
| Typed *r*, then Fisher z | n of 60 to 600 | .73, .68, .22 | .93, .91, .56 |
| | n of 180 to 220 | .79, .65, .05 | .96, .92, .44 |
| | all n = 200 | .48, .49, .01 | .25, .48, .31 |

Where it finds nothing, nearly all results are significant, so too few lie near the line. With equal sizes many sheets are skipped (up to .71), because selection itself makes equal values of *z* more frequent.

Weaker selection, half of the results below the line published (`extra-half.R`, after the run; SEs of .05 to .15):

| Values | 120 studies | 240 studies |
|---|---|---|
| Exact | .25, .33, .26 | .39, .55, .40 |
| Two decimals | .20, .26, .20 | .30, .42, .32 |

## What changed in the package

- The check uses typed correlations, gaps and the new rule for skipping, as tested here. `agree.R` compares the function of the package with the code of this study.
- Its message gives the stated chance as "at least about", and not at all for typed correlations.
- `?qtp_check` names the conversions that still give too many findings, and the rates for results coded as 0.
