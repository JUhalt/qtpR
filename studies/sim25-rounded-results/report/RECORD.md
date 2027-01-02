# sim25-rounded-results: record

Run in the night from 1 to 2 January 2027 at commit 9f06268 (protocol and code, fixed before the run): 277 cells in 1.7 hours with one process on a busy computer. `verdict.txt` has the printout of the rules, `cells.csv` all rates. No rule was changed.

## Verdict: the repair goes into the check

| Rule | Result | |
|---|---|---|
| 1. On exact values with one row per source it is the test of sim24 | largest difference 4.5e-14 | passed |
| 2. Values typed with few decimals: false findings at most .075 in each of 146 cells | largest .060 (the test of sim24: up to .907) | typed values stay in the check |
| 3. Several rows per source: false findings at most .075 in each of 32 cells | largest .058 (rows taken as independent: up to .159) | the variance by source is used |
| 4. Stated chance to find strong selection: at most .05 too high and .15 too low | .099 too low to .001 too high with exact values, .096 too low to .001 too high with typed ones | the message may give it |
| 5. Severity | | at most a note |

The maintainer decides whether the check enters the package, where, and under which name.

## False findings without selection

| Values | SEs | Test of sim24 | Repaired test |
|---|---|---|---|
| Both with two decimals | .03 to .06 | up to .907 | up to .056 |
| Both with two decimals | .03 to .10 | up to .560 | up to .055 |
| Both with two decimals | .05 to .15 | up to .152 | up to .057 |
| Both with two decimals | .10 to .30 | up to .050 | up to .056 |
| Both with two decimals | .02 to .40 | up to .349 | up to .060 |
| Half of the rows with two decimals | .03 to .06 | up to .261 | up to .057 |
| Both with one decimal | .3 to .6 | up to .681 | up to .053 |
| Both with three decimals | .003 to .006 | up to .662 | up to .052 |
| Both with two decimals, skewed effects or two groups | .03 to .06 and .05 to .15 | up to .739 | up to .059 |

If only the estimate or only the SE was typed with two decimals, both tests stayed at or below .055.

In 16 of the 146 cells fewer than half of the programs could be tested, because nearly all results were significant. Their low rates say little about the repair. The largest rate does not change without them.

## Strong selection is harder to find in typed values

Share of programs with a finding when 1 in 5 results below the line were published, for true means of 0 and .15 (6 relations of 20, tau .10):

| SEs | Exact values | Both with two decimals |
|---|---|---|
| .03 to .06 | .74, .50 | .36, .20 |
| .03 to .10 | .82, .73 | .49, .41 |
| .05 to .15 | .85, .87 | .67, .71 |

So two decimals hide much of what the check could find. Estimates and SEs with three or more decimals are worth the effort. With a true mean of .3 and small SEs nearly all results are significant, and nothing can be found.

## Two limits

- **A first study that had to be significant** gives a finding, although all later studies were published: in .28 of programs with 20 relations of 5 studies, .19 with 20 of 10, .13, .12 and .10 with 6 relations of 6, 10 and 20. The check leaves out the study that the commitment was taken from. It does not know of other first studies of this kind.
- **Selection by one of several results.** If a source reports three results and only the first decides on publication, the check found strong selection in .20 to .44 of programs, but stated .69 to .99. So the stated chance holds only if each result decides for itself.

## Limits of the study

Effects were normal in parts B to E. Tau and the mean were the same in all relations of a program. Journals selected by the exact z. The trial runs and what was known before are in section 5 of the protocol.

## After the run

A second review found two gaps. Both are outside the cells of this study, and [sim26](../../sim26-hidden-grids/protocol.md) is about them.

- **Typed values that the code does not recognize:** numbers stored with 4 bytes, four decimals, or seconds changed to milliseconds.
- **Values that were typed with two decimals and then converted,** for example correlations changed to Fisher z when many studies have the same sample size.

And one sentence of the protocol goes too far. For estimates with a trailing zero (.20 in a sheet with two decimals) the probabilities of section 3 are approximate and not exact. The simulations show no harm.

## Checks of the code

- The function of the package gives the same p and the same stated chance as the code of this study: largest difference 2e-12 in 79 random records (1e-12 in 120 more records of the second review; the scripts are not kept here) (exact, typed, with one or three rows per source, with and without selection). 41 more records could not be tested in either.
- A test of the package lists all numbers with at most two decimals one by one and gets the same p.
