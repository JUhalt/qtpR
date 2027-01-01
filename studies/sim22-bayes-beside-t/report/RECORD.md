# sim22-bayes-beside-t: record

Run 2027-01-01 at commit 4abc85f: 1,392 cells with 20,000 programs each, in five minutes with 8 workers. All gates passed. The protocol was fixed before in commit 4711693, and none of its rules was changed. **This is the second full run. The first one does not count** (see [The first run](#the-first-run)).

**Record: `qtp_test()` may print a Bayes factor beside the *t* test and combine both into a reading. With the cut-off 3, a number that is off by one spread is called "holds" in at most .017 of programs. A right number is called "off" in at most .038 if effects are normal. With strongly skewed effects this rises to .092.**

*Words.* A *number* is what a theory states for the average effect. A *source* is one later study or review. The *spread* is the standard deviation between the source means. A *miss* is the distance between the number and the true average. A *program* is one simulated set of sources. A *cell* is one combination of settings, for example 20 sources with equal SEs. A *gate* is a check of the simulation itself: if one fails, the run does not count.

## What a user should know

1. **"Holds" is rarely wrong by much.** A number that is off by a whole spread got it in at most .017 of programs (10 sources, skewed effects). With normal effects it was at most .005.
2. **"Holds" means close, not exact.** With 20 sources a number that is off by a quarter of a spread got it in .37 to .39 of programs, and one that is off by half a spread in about .09. A right number got it in .61 to .63.
3. **Fewer than 9 sources cannot support a number.** With 9 sources a right number got "holds" in about .2 of programs, with 10 in .3, with 20 in .6, with 40 in .76 and with 100 in .87. The other right numbers stayed "not decided", apart from a few.
4. **"Off" keeps the error rate of the *t* test or less.** For right numbers and normal effects it was at most .038 with 3 sources and .010 with 100. It asks for more than p < .05, so it also misses more. With 20 sources it finds a number that is off by a whole spread in .95 to .97 of programs, and one that is off by half a spread in .39 to .44.
5. **Strong skew is the weak point, as for the *t* test alone.** With skewness 2 a right number was called "off" in up to .092 of programs (5 sources), .068 (10), .047 (20) and .029 (40). Heavy tails and a tenth of the studies from a second population did no harm (at most .038).
6. **A stated uncertainty makes support hard.** With 20 sources a right number got "holds" in .57 of programs if its stated SD was a tenth of the spread, in .37 with two tenths and in .05 with three tenths.
7. **Unequal SEs did not raise the error rates.** With one very precise source, or with SEs from .03 to .30, a right number was called "off" no more often than with equal SEs, apart from differences of at most .0015, which are within chance. It got "holds" less often by at most .03. How often a miss was found differed more: between .30 and .42 for a miss of a whole spread and 5 sources.

## The rules

**Rule 1, "holds": the cut-off is 3.** The largest share of "holds" for a number that is off by one spread was .014, .017, .010, .006, .004 and .004 with 9, 10, 15, 20, 40 and 100 sources. The limit was .05. With the cut-off 10 the share was 0 in every cell.

**Rule 2, where "holds" is printed: everywhere.** With fewer than 9 sources it cannot occur.

**Rule 3, "off".** Largest rate for a right number:

| Sources | Normal | *t*, 3 df | Second population | Skewness 2 | Stated SD |
|---|---|---|---|---|---|
| 3 | .038 | .036 | .038 | .089 | .031 |
| 5 | .035 | .031 | .038 | .092 | .029 |
| 10 | .026 | .022 | .031 | .068 | .022 |
| 20 | .021 | .019 | .024 | .047 | .018 |
| 40 | .016 | .013 | .018 | .029 | .019 |
| 100 | .010 | .008 | .010 | .016 | .019 |

Of 336 cells with a right number, 13 were above .05, all with skewed effects.

**Rule 4, the price (normal effects).** Smallest and largest share over tau and the patterns of SEs:

| Sources | Right: holds | Off by ¼: holds | Off by ½: holds | Off by 1: holds | Off by ½: off | Off by 1: off | Off by 2: off |
|---|---|---|---|---|---|---|---|
| 5 | 0 | 0 | 0 | 0 | .10–.14 | .30–.42 | .83–.85 |
| 10 | .29–.32 | .22–.24 | .10 | .002–.005 | .19–.25 | .68–.72 | .99–1.00 |
| 20 | .61–.63 | .37–.39 | .09–.10 | under .001 | .39–.44 | .95–.97 | 1.00 |
| 40 | .76–.77 | .34–.36 | .02–.03 | 0 | .72–.73 | 1.00 | 1.00 |
| 100 | .87 | .16–.17 | under .001 | 0 | .99 | 1.00 | 1.00 |

A number that is off by half a spread is called "holds" most often with about 13 sources: .115 by exact calculation, and .11 to .12 in the simulation with 15 sources. The protocol said "at most about .10". No rule depends on it.

"Mixed" came up in at most .043 of programs with a right number. The open contradiction, p < .05 together with a Bayes factor of 3 or more, never came up. By calculation it needs more than 520 sources.

**Rule 5, other widths.** With the width .5 a right number got "holds" in .33 of programs with 20 sources instead of .62, and never with 15 or fewer. With the width 1 it was .75. But then a number that is off by one spread got "holds" in up to .061 (5 sources, skewed effects), which is above the limit of rule 1. So a width of 1 should not be used with few sources. The function prints the range of the Bayes factor over the three widths.

*A note on the source.* Rouder et al. (2009) recommended the width 1. The width √2/2, which the protocol calls usual, is the later default of the R package BayesFactor (Morey & Rouder).

## The first run

The first full run ended with a failed gate. The simulation does not compute each Bayes factor anew but reads it from a table. That table interpolated the cut-offs in a straight line. In one program with a stated SD the Bayes factor was .0977, and the table placed it above the cut-off of .10. The protocol says that such a run does not count.

The corrected table interpolates the Bayes factor itself. Its largest error is .007 on the log scale. Two more errors were corrected. Gate 3 could draw the same program several times and now draws 300 different ones. And loading the functions of `sim18` changed the output folder.

The random numbers stayed the same, so the two runs can be compared. The verdict is the same, and the printed rates differ by at most .006 ([verdict of the first run](first-run-not-counted.txt)).

## Limits

The study assumes known SEs, independent sources and no selective publication. The misses are made up. So the study says how often a reading is wrong for a miss of a given size. It does not say how often the numbers of real theories are right, or how likely a theory is true after a reading.

## Files

`verdict.txt` is the printed result. `rates.csv` has the rates of every cell, width and cut-off.
