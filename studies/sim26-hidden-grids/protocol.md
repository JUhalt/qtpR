# sim26-hidden-grids: protocol

Fixed on 2027-01-02, before the run. The code is in `functions.R` and `run.R`.

## 1. Question

The check `significance_line` asks whether too many results lie just above the line of significance. [sim25](../sim25-rounded-results/protocol.md) repaired it for values that were typed with up to three decimals. A review then found values that hide how they were typed:

- **The typed values are still there, but the code did not see them.** They were stored with 4 bytes (.10 becomes .100000001), have four decimals, or were multiplied by 1000. False findings: .24 to .59 in the cells of the review.
- **The typed values are gone.** Correlations with two decimals were changed to Fisher z. If all studies have the same sample size, only a few values of z are possible, and some lie just above the line. False findings: .24 to .51.

Two changes should repair this. Do they?

## 2. The two changes

**A. Find typed values relative to their SE.** A value counts as typed with j decimals if it is a multiple of 10^-j up to a relative error of 1e-7. Here j can be -8 to 8, and the smallest j counts. If 10^-j is less than 1/100 of the SE, the value counts as exact, because rounding that small does no harm.

**B. Skip the test if many exact values repeat.** Values from a continuous distribution never repeat. So if exact values of different sources have the same z, they were typed before they were converted. The *repeated share* is the number of such results in the window (within 1 of z = 1.96) divided by all results in the window. If it is above **.10**, the test is not done.

## 3. What is proved

- **Change A does nothing else.** Divide all estimates and SEs by the same number. Then z, the weights, and tau divided by the SE stay the same, and so does every probability in the test. So for values typed with two decimals and then multiplied by a power of ten the test gives the same p, and the results of sim25 hold. Rules 1 and 2 check the code.
- **Change B does nothing to exact values and to typed ones.** For exact values the repeated share is 0 with probability 1. Typed values are not counted.

What is left needs a simulation: decimals that differ within a sheet, and how well change B works.

## 4. What was known before

A trial with 400 programs in each of 108 settings chose the limit of .10. Findings without selection, by repeated share: .03 to .06 up to a share of .15, .065 from .15 to .30, .08 from .30 to .40, .24 above .70. The largest rate in a setting was .065 with a limit of .10, .075 with .15, and .09 with .25. With sample sizes from 60 to 600 the limit of .10 skipped .02 of programs. The run uses other seeds and mostly other settings.

## 5. Settings

Programs have 6 relations of 10, 20 or 50 studies, or one relation of 30. Effects are normal with means of 0, .15 and .3 and a tau of 0, .1 or .25.

| Part | Values | Selection | Programs per cell |
|---|---|---|---|
| G | Gates: exact values, two decimals, and the same values stored with 4 bytes, divided by 100, times 1000, and as whole numbers | none and half | 1,200 in all |
| A | Estimates with 2 and SEs with 3 decimals; 1 to 4 decimals mixed | none | 2,000 |
| B | Correlations typed with two decimals, then Fisher z, for 12 sets of sample sizes; r and SE typed, then Fisher z; estimate and SE typed, then multiplied by .5513 (log odds ratios to *d*) | none | 2,000 |
| C | The same with sample sizes that vary widely and 100 studies per relation | none | 1,000 |
| D | Parts A and B under selection: 1 in 5 results below the line published | strong | 1,000 |

## 6. Rules

1. **Gate.** On exact values and on two decimals the test gives the z of sim25. Largest difference allowed: .02 (an exact value is taken for a typed one about once in 20,000).
2. **Gate.** On the four other forms of the two-decimal values the test gives the same z as on the values themselves. Largest difference allowed: .001.
3. **Part A.** At most .075 false findings in every cell. Otherwise the help names the cells.
4. **Parts B and C.** With the limit of .10, at most .075 false findings in every cell. If a cell has more and all cells stay at .075 or below with a limit of .05, the limit is .05. Otherwise the help names the cells.
5. **Part D.** Among the programs that are tested, the stated chance to find strong selection is at most .05 higher and .15 lower than the share of findings. Otherwise the message gives no number for such values.
6. The check gives at most a note, whatever comes out.

Reported without a rule: how often the test is skipped.
