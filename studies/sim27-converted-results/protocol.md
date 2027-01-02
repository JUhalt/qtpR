# sim27-converted-results: protocol

Fixed on 2027-01-02, before the run. The code is in `functions.R` and `run.R`.

*Four earlier versions were started and stopped. No result of these runs was read.*

- *Commit d00cc3b: it found a typed correlation only if Fisher z had all its decimals. Most real sheets give few.*
- *Commit bd0c5f0: a mistake in the code. All settings with 3, 4 or 6 decimals had 4. A test of the package found it.*
- *Commit eadf934: with three decimals, a correlation of .08 becomes a Fisher z of .080. The code took this for a typed .08.*
- *Commit 8cd02d4: an independent reviewer of the package found two more problems (parts B and C of section 2). Both change the test, so the run would have tested an outdated form.*

## 1. Question

The check `significance_line` asks whether too many results lie just above the line of significance (z = 1.96). It compares the results within 1 of the line with a normal model. [sim26](../sim26-hidden-grids/report/RECORD.md) and a review found weak points. All concern values that were converted or coded before they came into the sheet:

- Correlations with two decimals that were changed to Fisher z.
- Results known only as "p < .05". A usual advice is to compute the estimate from p = .05. This puts all of them just above the line.
- Sheets that are skipped without need, because many results share their z by chance.

Does the changed check hold for such sheets?

## 2. The changes

**A. Find the typed correlation.** Fisher z is atanh(r), so tanh(z) gives r back. A correlation r with up to four decimals *fits* an estimate if atanh(r) differs from it by no more than the last decimal of the estimate allows. (An estimate has at least as many decimals as most of its record: .51 is .510 if the others have three. The correlation must have fewer decimals than the estimate.) Some fits are luck. So a fit counts only if luck gives it in at most .02 of values, or if more than half of the record fits and luck gives it in at most .25. Then:

- The values that the estimate could have taken are atanh(k x 10^-j) for whole numbers k. The probability of each is that of the interval from atanh((k - .5) x 10^-j) to atanh((k + .5) x 10^-j).
- Behind the typed r lie exact values in an interval of width 10^-j / (1 - r^2). The stated chance uses this width.

**B. Leave gaps at the usual limits of p.** Results within .03 of z = 1.960 (p = .05) or z = 2.576 (p = .01) do not count, and the model leaves out the same values. An estimate computed from p = .05 and the t distribution has a z slightly above 1.960. By calculation it lies at most .03 above it with 22 or more persons for *d*, and always for a correlation with 8 or more. For p = .01 this needs 30 or more persons.

**C. Skip a sheet only if repeated values can shift the test.** Let c be the chance that two results of different sources have the same z. If the results lie on a hidden grid with K equally likely values, c = 1/K. The line can lie anywhere between two grid points. So the share above the line can be wrong by up to c/2. The standard deviation of this share, after the correction for the slope, is about 1/(4 sqrt(n)) for n results in the window (exact for a flat density). So the hidden grid can shift the test by up to about 2c sqrt(n) standard deviations. A shift of .2 raises a rate of .050 to .074. This gives the limit:

skip if c sqrt(n) > .1.

c is estimated by the share of pairs with the same z, minus the share that the known decimals explain. The chance of each pair under the known decimals follows from the normal model. So the difference has mean 0 if nothing is hidden. Two standard deviations of chance are taken off: the variance of the number of pairs is at most the expected number.

**What is proved.** Given the sample sizes, a typed correlation is a number on a known list, and its probabilities follow from the normal model. Leaving out a fixed range of z changes the list, not the argument. So with known mean, tau and SEs the level is right for many studies, as in sim24 and sim25. The rule for skipping is an approximation, and the run tests it.

## 3. What was known before

- The reviewer's trials with the older form (400 sheets per setting). If 10% of the significant correlations were coded as p = .05, .44 to .76 of the sheets gave a finding. With 3% it was .12 to .21. And up to 1.00 of some harmless sheets were skipped.
- Trials of the older form with 300 to 600 programs in 65 settings: false findings of .000 to .070 with typed correlations.
- A trial of this protocol with 60 programs in each of the 221 cells and other random numbers. It showed that the code runs, and it led to the limits of rule 1. No setting and no other rule was changed after it. Part E without gaps: false findings up to 1.00; with gaps up to .05. Mean share of strong selection found: .57 with gaps, .59 without. Parts A, B, E, H and S: no sheet was skipped. In part F only odds ratios and SEs with two decimals and SEs of .03 to .06 were skipped (.93 and 1.00). Their steps are so coarse that they can shift the test.

## 4. Settings

Programs have 6 relations of 20, 40 or 50 studies, or one relation of 30. The true mean is .15 and tau .10 unless others are named.

| Part | Values | Cells | Programs per cell |
|---|---|---|---|
| Gate | Exact values and values with two decimals | | 800 in all |
| A | Correlations with few decimals, then Fisher z, for 12 sets of sample sizes | 54 | 2,000 |
| B | No correlations, all steps known: exact, two decimals, mixed decimals, 3 or 4 decimals | 30 | 2,000 |
| C | Hidden steps: values times .5513 with all, 3 or 4 decimals; r and SE both typed, then Fisher z | 24 | 2,000 |
| D | Strong selection (1 in 5 results below the line published) | 42 | 1,000 |
| E | 5%, 20% or 50% of the significant results are known only by a limit: always "p < .05", or "p < .05", "p < .01" and "p < .001". Correlations and *d* | 32 | 2,000 |
| F | Other conversions: odds ratios with intervals, SEs from t or p, Hedges' *g*, *r* to *d*, means of two correlations, and others | 26 | 2,000 |
| G | 20% or 50% of the results that are not significant are coded as 0 or as p = .50 | 4 | 2,000 |
| H | Three rows per source, with errors that correlate .5 | 4 | 2,000 |
| S | Effects that are not normal | 5 | 2,000 |

## 5. Rules

1. **Gate.** Without gaps and without the rule for skipping, the test gives the z and the stated chance of sim26. Largest difference allowed: 1e-6 in z and .001 in the stated chance. (With an SE that looks typed the stated chance is a sum over steps, and the two versions place their points differently.) Records in which a value fits a correlation by luck are left out and counted.
2. **False findings** (all parts but D and G): at most .075 in every cell. If a cell of part A fails, change A is not used. If another cell fails, the help names it.
3. **Gaps.** They are used if part E passes rule 2 with them and fails without them.
4. **Skipped without need** (parts A, B, E, H and S): at most .05 of programs in every cell. Otherwise the help names the cells. Part F is reported for the cells in which the test does no harm without skipping.
5. **Stated chance** (part D): at most .05 higher and .15 lower than the share of findings. If it is too high in a cell, the message gives no number for such values. If it is only too low, the message says "at least".
6. **Part G has no rule.** Coding such results as 0 removes them from the range below the line, as selective publication does. The help says so and names the rates.
7. The check gives at most a note, whatever comes out.
