# sim26-hidden-grids: record

Run on 2 January 2027 at commit 45321c0 (protocol and code, fixed before the run): 242 cells in 34 minutes. `verdict.txt` has the printout of the rules, `cells.csv` all rates. No rule was changed.

## Verdict

| Rule | Result | |
|---|---|---|
| 1. On exact values and two decimals it is the test of sim25 | largest difference in z .015 | passed |
| 2. Stored with 4 bytes, divided by 100, times 1000, as whole numbers: the same z | largest difference 5.5e-07 | passed |
| 3. Decimals that differ within a sheet: false findings at most .075 in each of 24 cells | largest .064 | passed |
| 4. Hidden rounding, test skipped above a repeated share of .10: at most .075 in each of 176 cells | largest .058 (without the limit up to .624) | the limit is .10 |
| 5. Stated chance to find strong selection: at most .05 too high and .15 too low | typed estimates: .085 too low to .000 too high. Correlations changed to Fisher z: up to .112 too high | **failed for Fisher z from typed correlations** when the true mean is 0 |

**What rule 5 means.** For such correlations the message may not give the stated chance. [sim27](../../sim27-typed-correlations/protocol.md) looks at a repair: the typed correlation can be found again from Fisher z.

## How often the test is skipped

| Values | Sample sizes or SEs | Share skipped |
|---|---|---|
| Correlations with two decimals, then Fisher z | All studies have the same n | .90 to 1.00 |
| | 2 or 5 different n | .91 to .99 |
| | 197 to 203; 180 to 220 | .86; .40 |
| | 120 to 280; 30 to 300 | .03; .02 |
| | The same spread as in the last line, 600 studies | .36 |
| r and SE typed, then Fisher z | SEs of .03 to .06; .10 to .30 | .92; .41 |
| Estimate and SE typed, then times .5513 | SEs of .03 to .06; .10 to .30 | .95; .72 |

With 600 studies the test is skipped more often than necessary: in those cells it gave at most .063 false findings without the limit, too.
