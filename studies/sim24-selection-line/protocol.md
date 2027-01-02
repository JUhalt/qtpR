# sim24-selection-line: can a check near the line of significance show selective publication?

Written on 2027-01-01. Fixed by a commit before the full run. Results go into `report/`.

**In short.** When results that are not significant are published less often, there are too few of them in the record. One can count all significant results and compare the count with the number expected. But effects that are skewed or come in two groups give the same excess without any selection. This study tests a count that looks only at results *close to the line of significance*. Selection makes a jump there. A harmless shape does not.

Much was known before the rules were fixed. The section [What was seen before](#what-was-seen-before-the-rules-were-fixed) lists it. Only the simulated rates of the run are new.

## Words

- *z*: an estimate divided by its standard error (SE), with the sign turned so that the direction of the commitment is up.
- *The line*: z = 1.96. A result above it is significant (two-sided p < .05) in the expected direction.
- *The window*: all results with z between .96 and 2.96, so at most 1 from the line.
- *Weight w*: the chance that a result below the line is published, if one above it always is. w = 1 means no selection.
- *Finding*: the test says that there are too many results just above the line. *False finding*: a finding without any selection.
- *Tau*: the SD of the true effects of one relation.
- *Program*: all studies of a theory. 6x20 means 6 relations with 20 published studies each.
- *Monte Carlo SE*: the error of a simulated rate that comes from a limited number of programs.

## The test

1. Each relation gets its weighted mean and its tau (Paule and Mandel). They say how the z of a study should be distributed if effects are normal and nothing is selected.
2. Keep the results in the window. For each, the model gives the chance p to lie above the line, the mean e and the variance V of its distance x = z - 1.96, and the covariance c between "above" and x.
3. S is 1 above the line and 0 below. Over all kept results of all relations: b = sum(c) / sum(V), T = sum(S - p) - b sum(x - e), I = sum(p (1 - p)) - b sum(c).
4. A finding is T / sqrt(I) > 1.645 (one-sided, .05).
5. *Cannot be tested:* when T would stay below this cut-off even if all results in the window lay above the line (each at its expected distance). With a flat distribution this needs at least 11 results in the window. Such a program counts as one without a finding.

The idea of comparing counts just above and just below the line is published as the caliper test (Gerber and Malhotra, 2008, doi 10.1177/0049124108318973). That the distribution of z is smooth without selection, and jumps with it, is also published (Andrews and Kasy, 2019, doi 10.1257/aer.20180310). New here, as far as we know, are two additions: the fitted model gives the expected share, and the slope b takes up what the model gets wrong. We did not search the literature for this form in depth.

## What is proved

1. **Without selection the distribution of z has no jump, whatever the true effects are.** For a study with a given SE, z is normal with variance 1 around its true effect divided by the SE. So its density is an average of normal curves. Such an average is smooth, for every distribution of true effects, also if it depends on the SE.
2. **One step of selection makes a jump.** Results below the line are kept with chance w. So the density just below the line is w times what it would be, and the ratio of both sides at the line is 1/w.
3. **An error of the model that is a straight line in x does not move T** (to first order). If the true log density in the window differs from that of the model by a + d x, the mean of T changes by d (sum(c) - b sum(V)) = 0. So small errors in the estimated mean do little harm.
4. **For a flat density a quadratic error does not move T either, and a cubic one moves it by -d h³ / 240 per result,** if d is the third derivative of the error and h the half width of the window. The reason: with x uniform on -h to h, cov(S, x³) = h³/8, E(x⁴) = h⁴/5 and b = 3/(4h), so the mean changes by (d/6)(h³/8 - 3h³/20). The information is 1/4 - 3/16 = 1/16 per result. So false findings grow fast with the width of the window and slowly with the number of results.

## What is calculated

`calculate.R` gives the rate of findings for very large records, where the estimated mean and tau are at their limits (`report/calculated.csv`; true means 0 to .5, tau .10, .25 and .40, SEs from .05 to .15).

**The half width 1 comes from this calculation.** Of the widths .75, 1, 1.25, 1.5, 1.75 and 1.95 it is the largest at which no form gives more than .075 false findings with 300 studies:

| Half width | .75 | 1 | 1.25 | 1.5 | 1.75 | 1.95 |
|---|---|---|---|---|---|---|
| Largest rate, 300 studies | .058 | .073 | .105 | .166 | .275 | .403 |
| Largest rate, 600 studies | .062 | .085 | .137 | .246 | .436 | .631 |

The worst form is always the same: studies whose size was planned for a power of .80. Without it the largest rate at half width 1 is .066 with 300 studies.

For selection with w = .2 the calculation gives .53 to .90 findings with 120 studies and .78 to .99 with 240 (means 0 to .3, tau .10 and .25). For w = .5 it gives .22 to .37 and .35 to .58.

## The simulation

It asks what the calculation leaves open: small relations, an estimated mean and tau, several estimates per source, and SEs with errors.

| Part | What | Programs per cell |
|---|---|---|
| A | No selection, normal effects: 6x10, 6x20, 6x50, 1x40, 20x5; tau 0, .10, .25; means 0, .2, .5 | 10,000 |
| B | No selection, other shapes: skewed both ways (skewness 1.75), two groups both ways, heavy tails (t with 3 df), larger effects in small studies (correlation .3); 6x20 and 6x50; tau .10, .25; means 0 to .5 | 10,000 and 20,000 |
| C | No selection, harder cases: correlation .6 between effect and SE, planned sizes, estimates and SEs rounded to .01, 3 rows per source, the same sources in all relations (sampling errors correlated .8 in both), *d* with its own SE, Fisher z of correlations with a symmetric distribution | 10,000 |
| D | Selection with w = .5 and .2, normal effects: 6x10, 6x20, 6x40; tau .10, .25; means 0 to .3 | 2,000 |
| E | Other forms, 6x20: skewed effects, selection in both directions, SEs with errors of 10%, whole studies selected by another result (correlation .8, w = .03), two steps (weights .306 and .017), stopping when significant with nothing unpublished | 2,000 |
| F | The layouts of the two bundled sheets with published samples | 2,000 |

Shapes and weights come from the literature where it gives them: skewness and groups from Sui and Tipton (2026, arXiv 2604.27887), w = .2 from the group with the strongest selection in Mathur and VanderWeele (2021, doi 10.1002/jrsm.1464), the two steps from Andrews and Kasy (2019), rows per source from Pustejovsky and others (doi 10.31222/osf.io/qg5x6_v1). The correlations of .3, .6 and .8 and the SE error of 10% are our choices.

## Rules

1. **False findings.** In every cell of parts A and B the rate plus two Monte Carlo SEs is at most .075. This limit is the convention of sim12, sim13 and sim20. One cell above it: no check.
2. **Several estimates per source.** If all cells of "3 rows per source" and "same sources" meet the same limit, rows count as independent. If not, but they do with the variance summed by source (the larger of I and the sum over sources of the squared sum of (S - p) - b(x - e)), this variance is used. If that fails too, a check takes one estimate per source.
3. **Harder cases.** Every other form of part C that exceeds the limit is named in the help with its largest rate. This does not stop the check.
4. **Use.** Selection with w = .2 is found in at least .80 of programs in at least half of the 16 cells with 20 or 40 studies per relation. This is rule 3a of sim15. If not: no check.
5. **Stated power.** The check can calculate for the user's own record how often w = .2 would be found. It may print this only if its mean differs by at most .10 from the share found in each of these 16 cells. The .10 is our convention.
6. **Severity.** At most a note, whatever the result. The text says "more results just above the line of significance than just below it". It names selective publication and stopping at significance as causes, and says that no finding does not show a complete record.
7. Nothing else is tried after the run: no other width, cut-off or statistic.

If rules 1 and 4 are met, the check is *proposed*. The maintainer decides whether it enters the package, where, and under which name.

## What was seen before the rules were fixed

- A pilot with half widths 1 and 1.5 by another reader, with 300 to 2,000 programs per cell. At half width 1 it gave .03 to .08 false findings without planned sizes, up to .08 or .09 with them, and .63 to .88 (tau .10) and .53 to .72 (tau .25) findings for w = .2 with 6x20.
- The whole calculation. **The width was chosen after the table above was known.** Rules 1 and 4 would also have been met by calculation with widths that we did not take. By calculation w = .2 is found often enough in 10 of the 16 cells of rule 4.
- A first try of this code with 1,500 programs for 17 settings, and a trial of all cells with 1% of the programs and another seed (at most 200 programs per cell, too few to read a rate). In the first try, estimates and SEs rounded to .01 gave .091 false findings, and planned sizes .084.
- **The bundled sheets.** Their results were counted before: 12 and 26 lie within 1.5 of the line. In the first try the intention-behavior layout could be tested in .64 of programs without selection, and the threat layout in .03. Most of their results are significant by far. So this check will hardly ever say anything about them, whatever this study finds.

## Limits

The test is for single studies, not for rows that are averages over studies. It takes the z of the sheet as the z of the published test. Where the paper used another test, or the estimate was converted or corrected, the jump is blurred. It cannot see selection that does not follow this result, such as a choice of the best of several outcomes. And it says nothing about how much a selection has moved the mean.
