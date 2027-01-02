# sim27-typed-correlations: protocol

Fixed on 2027-01-02, before the run. The code is in `functions.R` and `run.R`.

*Three earlier versions were started and stopped after some minutes. No result of these runs was read.*

- *Commit d00cc3b: it found a typed correlation only if Fisher z had all its decimals. The bundled sheet has six decimals, as most real sheets have few.*
- *Commit bd0c5f0: a mistake in the code. All settings with 3, 4 or 6 decimals had 4. A test of the package found it.*
- *Commit eadf934: with three decimals, a correlation of .08 becomes a Fisher z of .080. The code took this for a typed .08 and not for a correlation. So up to 4 of 10 sheets were skipped without need in a trial.*

## 1. Question

The check `significance_line` asks whether too many results lie just above the line of significance. [sim26](../sim26-hidden-grids/report/RECORD.md) found weak points with values that were typed and then converted:

- Correlations with two decimals changed to Fisher z: the test must be skipped when many studies have the same sample size. And if the true mean is 0, the stated chance to find strong selection was up to .11 too high.
- If converted values are rounded again, for example to three decimals, the code of sim26 takes this last rounding for the only one. Then it misses the coarse steps behind it.

Can the check use the typed correlation, and can it notice hidden steps in a better way?

## 2. The changes

**A. Find the typed correlation.** Fisher z is atanh(r), so tanh(z) gives r back. A correlation r with up to four decimals *fits* an estimate if atanh(r) differs from it by no more than the last decimal of the estimate allows. (An estimate has at least as many decimals as most of its record: .51 is .510 if the others have three. The correlation must have fewer decimals than the estimate.) Some fits are luck: an estimate with three decimals fits a correlation with two decimals in about 1 of 10 cases. So a fit counts only if luck gives it in at most .02 of values, or if more than half of the record fits and luck gives it in at most .25. Then:

- The values that the estimate could have taken are atanh(k x 10^-j) for whole numbers k. The probability of each is that of the interval from atanh((k - .5) x 10^-j) to atanh((k + .5) x 10^-j). This is the calculation of sim25 on the scale of r.
- Behind the typed r lie exact values in an interval of width 10^-j / (1 - r^2). The stated chance uses this width.

**B. Compare the repeated z values with the number that the known steps explain.** Typed values repeat, too. For each result in the window the normal model gives the chance that another study has the same z: 1 - exp(-sum of the chances of the others). Steps are *hidden* if the results that share their z with another source are more than

explained number + .10 x number in the window + 2 standard deviations.

The standard deviation is sqrt(2 x sum of e(1 - e)), with e the chance for each result; the 2 is there because repeated values come at least in pairs. If steps are hidden, the test is skipped. For exact values the explained number is 0, and the rule is that of sim26.

**What is proved.** Given the sample sizes, a typed correlation is a number on a known list, and its probabilities follow from the normal model. So with known mean, tau and SEs the level is right for many studies, as in sim24 and sim25. Without typed correlations the test statistic is that of sim26 (rule 1 checks the code).

## 3. What was known before

Four trials with 300 to 600 programs in each of 65 settings. False findings: .000 to .070 in the settings with typed correlations. A trial of all settings with 40 programs each and other random numbers: no sheet was skipped without need. The repeated share and the explained share were alike where all steps are known (.97 and .97; .74 and .72), and no such program was skipped. With hidden steps .16 to 1.00 were skipped. The share was low where the steps were small beside the SEs, and there the test gave few false findings without skipping, too. The stated chance was .135 too low to .005 too high.

## 4. Settings

Programs have 6 relations of 10, 20, 50 or 100 studies, or one relation of 30. Tau is .10 unless another is named.

| Part | Values | Programs per cell |
|---|---|---|
| G | Gate: exact values and values with two decimals | 800 in all |
| A | Correlations with two decimals, then Fisher z with four decimals, for 12 sets of sample sizes. For three of them also Fisher z with 3, 6 and all decimals, correlations with three decimals, half of the correlations typed, other means and taus, and 100 studies per relation | 2,000 |
| B | No correlations, all steps known: exact, two decimals, mixed decimals, 3 or 4 decimals | 2,000 |
| C | Hidden steps: values times .5513 with all, 3 or 4 decimals; r and SE both typed, then Fisher z | 2,000 |
| D | Strong selection (1 in 5 results below the line published): correlations as in part A | 1,000 |

## 5. Rules

1. **Gate.** On values that are no typed correlations the test gives the z and the stated chance of sim26. Largest difference allowed: 1e-6. Records in which a value fits a correlation by luck are left out and counted (in a trial 4 of 48,000 exact values, in 4 of 800 records; the largest change of z there was .03).
2. **False findings** (parts A, B and C): at most .075 in every cell. If a cell of part A fails, change A is not used. If a cell of part B or C fails, the help names it.
3. **Skipped without need** (parts A and B): at most .05 of programs in every cell. Otherwise the help names the cells.
4. **Part D.** The stated chance is at most .05 higher and .15 lower than the share of findings. If it is too high in a cell, the message gives no number for such values. If it is only too low, the message says "at least".
5. The check gives at most a note, whatever comes out.
