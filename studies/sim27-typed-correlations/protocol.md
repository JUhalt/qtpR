# sim27-typed-correlations: protocol

Fixed on 2027-01-02, before the run. The code is in `functions.R` and `run.R`.

## 1. Question

The check `significance_line` asks whether too many results lie just above the line of significance. [sim26](../sim26-hidden-grids/report/RECORD.md) found two weak points with correlations that were typed with two decimals and then changed to Fisher z:

- The test must be skipped when many studies have the same sample size, and it is often skipped in large records.
- If the true mean is 0, the message promises too much: the stated chance to find strong selection was up to .11 too high.

Can the check use the typed correlation instead?

## 2. The change

Fisher z is atanh(r), so tanh(z) gives the typed r back. If tanh(z) has few decimals in the sense of sim26, the estimate counts as a **typed correlation**. Then:

- The values that it could have taken are atanh(k x 10^-j) for whole numbers k, and the probability of each is that of the interval from atanh((k - .5) x 10^-j) to atanh((k + .5) x 10^-j). This is the calculation of sim25 on the scale of r.
- Behind the typed r lie exact values in an interval of width 10^-j / (1 - r^2). The stated chance uses this width.
- Values that show how they were typed no longer count for the repeated share of sim26, neither estimates nor correlations. This also holds for steps between 1/100 and 1/10,000 of the SE, which are too small to do harm (a correlation with three decimals in a study of 100 persons). The limit of .10 stays for all other values.

An exact value is taken for a typed correlation about once in 20,000. Estimates above 3 never count as Fisher z.

**What is proved.** Given the sample sizes, the typed correlation is a number on a known list, and its probabilities follow from the normal model. So with known mean, tau and SEs the level is exact for many studies, as in sim24 and sim25. The SE must be exact: 1 / sqrt(n - 3).

## 3. What was known before

A trial with 500 programs in each of 20 settings: .000 to .066 false findings and none skipped. Under strong selection the stated chance was .135 too low to .005 too high.

## 4. Settings

As in sim26, with a tau of .10 unless another is named. Values are correlations with two decimals changed to Fisher z, if nothing else is said.

| Part | Settings | Programs per cell |
|---|---|---|
| G | Gate: exact values, two decimals, and values typed and multiplied by .5513 | 1,200 in all |
| A | 12 sets of sample sizes; means of 0, .15, .3; 6 relations of 10, 20 or 50 studies. Also a tau of 0 or .25, one relation of 30, and correlations with three decimals | 2,000 |
| B | Six relations of 100 studies | 1,000 |
| C | Half of the studies typed, the others exact; and r and SE both typed (the SE is then not exact) | 2,000 |
| D | Strong selection (1 in 5 results below the line published), 6 relations of 20 or 40 studies | 1,000 |

## 5. Rules

1. **Gate.** On values that are no typed correlations the test gives the z and the stated chance of sim26. Largest difference allowed: .02.
2. **Parts A, B and the mixed sheets of part C:** at most .075 false findings in every cell. Otherwise the change is not used, and the verdict of sim26 stands.
3. **r and SE both typed:** at most .075 in every cell. Otherwise the limit of sim26 for the repeated share also counts typed correlations whose SE is not 1 / sqrt(n - 3) for a whole n.
4. **Part D.** The stated chance is at most .05 higher and .15 lower than the share of findings. If it is too high in a cell, the message gives no number for such values. If it is only too low, the message says "at least".
5. The check gives at most a note, whatever comes out.
