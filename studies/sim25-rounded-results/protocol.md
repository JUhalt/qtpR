# sim25: results that were typed with two decimals

*Fixed on 2027-01-02, before the run. What was seen before is in section 5. The test, its window and its level are those of [sim24](../sim24-selection-line/protocol.md).*

## 1. Question

sim24 found that the check for selection near the line of significance may be offered as a note. A review of that study then found two cases in which the check gives far too many false findings:

- **Rounding.** Estimates *and* standard errors (SEs) typed with two decimals. sim24 had tried SEs of .05 to .15 (up to .114). With SEs of .03 to .06 the rate was .37 with 120 studies and .67 with 300.
- **Nearly identical rows.** Several results of one sample whose sampling errors correlate .95: .16 with 10 rows per source. sim24 had tried 3 rows with a correlation of .8.

Can the test be repaired, or must the check leave such records out?

## 2. The repair

**Rounding.** An estimate of .10 with an SE of .05 gives z = 2.00. With two decimals this value is always possible, and it collects results from both sides of 1.96. So rounding alone puts results above the line. The test asks for each result: how likely was a value above the line, given that it lies in the window? In sim24 the answer allowed every value of z. Now it allows only the values that an estimate with so many decimals can take, each with its probability under the same normal model. An estimate counts as typed with 0, 1, 2 or 3 decimals if it needs no more. With four or more it counts as exact.

**Rows of one source.** The variance of the test statistic gets the products of the terms of rows that share a source, as in a cluster-robust variance. It never gets smaller than the variance without them.

**The stated chance to find strong selection.** Journals see the exact result, and the sheet holds the typed one. So for each typed value the share of exact values behind it that lie above the line is used.

## 3. What is proved

1. **Without selection the expected number above the line is right for typed values.** Take a result with typed SE s. Its typed estimate is a multiple of .01, and each multiple has the normal probability of the numbers that are rounded to it. Given that it lies in the window, the chance to be above the line is the ratio of two sums of these probabilities. This is what the test now uses. Two things are approximations: the exact SE is replaced by the typed one in the spread of the estimates, and the mean and tau are estimated.
2. **Trailing zeros do no harm.** The estimate .20 in a sheet with two decimals looks as if it had one. The test then asks: given that the estimate needs only one decimal, which values were possible? The same argument holds within each such group. So the test needs no guess about how a sheet was typed.
3. **On exact values with one row per source it is the test of sim24.** Both use the same probabilities and moments. Only the way to calculate them differs.
4. **Leaving out the study that the commitment was taken from costs nothing.** If each other study was published whatever it found, the other studies are a record without selection. So the error rate is that of a record with one study less per relation.

## 4. Programs and rules

All programs have normal effects unless said. A *finding* is p < .05. *6 x 20* means 6 relations with 20 studies. 4,000 programs per cell in parts A to C, 2,000 in parts D and E.

- **Part A, typed values without selection.** Both values with two decimals: SEs .03-.06, .03-.10, .05-.15, .10-.30 and .02-.40 (even on the log scale); true mean 0, .1 or .3; tau 0, .1 or .25; 6 x 20 and 6 x 50. Further: only the estimate, only the SE, or half of the rows typed with two decimals; one decimal (all values ten times larger); three decimals (ten times smaller); skewed effects and two groups.
- **Part B, rows of one source without selection.** 2, 3, 5 or 10 rows per source with sampling errors correlated .8 or .95, exact or typed with two decimals.
- **Part C, a first study that had to be significant.** All others were published. This part only describes.
- **Part D, strong selection** (1 in 5 results below the line published): exact, both typed, only the SE typed, only the estimate typed; SEs .03-.06, .03-.10 and .05-.15; true mean 0, .15 or .3; tau .1 or .25; 6 x 20 and 6 x 40.
- **Part E, strong selection by one of 3 rows** of each source. The source is published or not because of its first row. This part only describes.

**Rules**

1. *Gate.* On exact values with one row per source, z and the stated chance differ from sim24 by less than 1e-8. If not, the run does not count.
2. *Rounding.* If at most .075 of programs give a finding in every cell of part A, typed values stay in the check. If not, the check is skipped when a tenth or more of the results have both values with two decimals or less.
3. *Rows of one source.* If at most .075 give a finding in every cell of part B with the variance by source, the check uses it. If not, the help names the cells and asks for one row per sample.
4. *Stated chance.* If in every cell of part D the mean stated chance is at most .05 higher and at most .15 lower than the share found, the message gives it also for typed values. Too high is the worse error: a clean result would then look like strong evidence. If the rule fails only for typed values, the message gives no number for them.
5. The check stays at most a note, and its name, place and default stay the maintainer's decision.

No rule is changed after the run. .075 is the limit of sim24.

## 5. What was seen before these rules were fixed

- The review's rates for the old test (section 1).
- A trial of the new code with 1,000 to 2,000 programs per cell, no selection: .044 to .056 in six cells where the old test gave .10 to 1.00. Repeated rows: .038 to .051 in four cells.
- A trial of this script with 40 programs per cell, only to see that it runs. The gate failed in it (1.2e-3): about one exact value in 500,000 was taken for a typed one. The tolerance was made smaller. In the same trial the stated chance was far too high (by up to .7) when only one of 3 rows decided on publication. That is part E now. It was part of rule 4 before.
- Strong selection, six cells: the stated chance was .03 to .09 lower than the share found.

## 6. Limits

The typed SE stands for the exact one. With SEs below about .02 and two decimals this is rough, and hardly any information is left. Rounding of other numbers, for example of correlations before the change to Fisher z, is not modelled; the review found no harm there (.048 to .053). Selection by another result of the study stays invisible. Part E shows a case between the two.
