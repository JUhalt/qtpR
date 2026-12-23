# sim10-dependence-test: protocol

Frozen on 2026-12-22, before the run. It repairs a gap in `studies/sim8-check-severity`: that study found `icc_z` fit to warn, but its sound programs all had commitments that were right on average.

## The fault

`icc_z` asks whether rows from one source resemble each other. Since sim8 it does so by an F test of the standardized errors z = (estimate - commitment) / predictive SD: do sources differ once differences between relations are taken out? We call this **test Z**.

Write y for an estimate, mu for the mean of its relation, sd for its own SD, sqrt(tau^2 + SE^2), s for its predictive SD and delta for the commitment. With independent rows, y = mu + sd x e, where the e are independent N(0, 1). Then

z = (sd / s) e + (mu - delta) / s.

The second term is the bias of the commitment in units of s. Within a relation it is constant only when the commitment is right or when all SEs are equal. Otherwise it is large for rows with small SEs. A source with one sample has about the same SE in every relation, so the term gives that source large values in every relation. Test Z then finds "dependence" in independent rows. A commitment that is off is what the package is made to find, so this is an ordinary case and not a rare one. A review of version 0.3.0 found it: with 10 sources in 4 relations, one SE per source and commitments that were off by .1, Z warned in .16 (tau .05) and .43 (tau 0) of 400 programs.

## The repair

**Test E.** Divide the model by the known sd: y / sd = mu x (1 / sd) + e. This is a linear model with independent N(0, 1) errors, one regressor 1 / sd for each relation. E compares two such models by the usual F test of nested linear models. Both have the regressors 1 / sd of the relations and an intercept. The larger one adds an effect of each source.

**What needs no simulation.** For known sd:

1. *E is exact.* Under independence the smaller model holds (its intercept is 0), and the F statistic of two nested normal linear models has the F distribution, whatever the layout and the SEs.
2. *E does not depend on the commitments.* No commitment enters it. So a wrong commitment cannot trigger it, and an observation that is entered for several theory versions counts once, whichever version it is taken from.
3. *E and Z are the same test* (up to the variance of the commitment in s, which is then constant too) when all SEs within a relation are equal: 1 / sd is then a dummy variable of the relation.

**What is left for simulation:** tau is estimated, so sd is not known. How often does E pass p < .025 by chance then? Does it still find dependence?

The intercept is there so that the test is about differences between sources. Without it, a shift that all sources share, such as small-study effects, would count as an effect of sources.

## Design

The generator is that of sim8 (`run.R` there, `simulate()` and `refit()`), with new programs: numbers 20,001 to 30,000. Tau is estimated by `qtp()` in each relation (DerSimonian-Laird). E is `chk_source_f()` of the package on the scored rows, with sd = sqrt(tau^2 + SE^2). Z is the F test of sim8.

**Layouts (24).** The 18 sound layouts of sim8, and six in which each source has one SE, the same in all its relations: 4 or 16 relations of 12 rows, true tau 0, .05 or .15, SEs from .02 to .15 in even steps. As in sim8, a source reports one row in each of 4 neighboring relations and row 1 is the commitment.

**Arms.**

| Arm | Rows | Commitments | Layouts | Programs |
|---|---|---|---|---|
| none | independent | right on average | all 24 | 10,000 each |
| bias | the same rows | all moved up by 1 predictive SD, as in sim8 | all 24 | 10,000 each |
| source | errors within a source correlate .3, as in sim8 | right on average | TPB; R4-k12-tau.15; the one-SE layout with 16 relations and tau .05 | 2,000 each |
| small-study | independent, each estimate raised by 1 SE | right on average | TPB; the one-SE layout with 16 relations and tau .05 | 2,000 each |

The Monte Carlo SE is .0016 at .025 and .0022 at .05 (10,000 programs), and .0089 at .80 (2,000 programs).

A test that cannot be computed (each source has one scored row) counts as not passed, as in sim8. A program that stops with an error counts against the test: as passed in the arms none and bias, as not passed in the arm source.

## Gates

The run is void unless all hold.

1. For one program of every layout and arm, E agrees to 1e-6 with the comparison of two `lm()` fits, in F, df and p. The SDs, Z and E of the full fit agree to 1e-10 with the short calculation that the run uses.
2. In every program, the arms none and bias have the same estimates and SEs. The run then computes tau and E once for both.
3. For programs 1 to 100 of the TPB layout and of R16-k12-tau.15, Z is the same as in sim8's stored output, to 1e-8.

## Rule

C1 and C2 of sim8, with its bounds:

- **C1, rare by chance:** share + 2 SE at or below .05, in every one of the 24 layouts, arms none and bias.
- **C2, found when present:** share - 2 SE at or above .80 in the TPB layout, arm source.

C3 (the violation matters) concerns the violation and not the test. sim8 answered it, and that answer stands.

| Result | Record |
|---|---|
| Z meets C1 in both arms | The fault is no fault in these layouts. Keep Z |
| Z fails C1, E meets C1 and C2 | E replaces Z, and `icc_z` may warn where it may now |
| Z fails C1, E misses C1 or C2 | `icc_z` gives at most a note, with E as its figure |

"Fails" means that share - 2 SE is above .05 in some layout and arm. If Z neither meets C1 nor fails it, Z has no support, and the second or third row applies.

The arm small-study and the other two layouts of the arm source are reported and decide nothing.

## Expected

E passes at .02 to .035 by chance, because an estimated tau makes sd a little wrong, and finds the dependence of the TPB layout as often as Z did in sim8 (.998). Z fails in the one-SE layouts under bias.

Seen before the freeze: the review's simulation above, E on the bundled TPB sheet (F(46, 185) = 5.01, p < .001, as Z), the comparison of E with `lm()` on random numbers, and two tests of this code with 200 other programs per cell (numbers 70,001 to 70,200). In the first of them Z passed in up to .90 of the programs with one SE per source and a bias, E in .005 to .055 of the sound programs of any layout (SE up to .016), and in .99 of the programs of the TPB layout with dependence. The rule was written before that and has not been changed since. No program of the study itself has been drawn.

## Limits

Normal errors, known SEs, tau from the relation's own rows, and one size of bias and of dependence. For review fits, other kinds of tau and other levels than .025, `icc_z` stays at most a note, as now.
