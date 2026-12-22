# sim11: how many estimates must a relation have for the F test of `icc_z`?

Written on 2026-12-22, before `run.R` ran. The rule below is fixed.

## Question

`icc_z` of `qtp_check()` warns when an F test finds that the estimates of one source are alike (p < .025, see `sim10-dependence-test`). The test divides each estimate by sqrt(tau² + SE²), with the DerSimonian-Laird tau of its relation. In a relation with two estimates and a tau above 0, this tau makes the standardized difference of the two exactly 1, whatever the data. The residuals of such relations then differ in sign only, and the F test does not hold its level. sim10 had no small program with fewer than five estimates per relation.

A trial with 800 programs per layout (other seeds, not used here) gave p < .025 in up to .138 of programs with independent rows for two estimates per relation, .054 for three, .045 for four, .045 for five and .036 for eight (Monte Carlo SE about .007).

## Candidates

E(K) is the test of sim10 on the scored rows of the relations whose tau rests on at least K estimates, for K = 2, 3, 4, 5 and 8. E(2) is the present test: a relation with one scored row adds nothing to it.

## Programs with independent rows

Estimates are normal with mean 0 and variance tau² + SE². The mean is the same in all relations, which does not matter, because the test takes out the mean of each relation.

- Estimates per relation: k = 2, 3, 4, 5, 8. Relations: R = 1, 2, 4, 8. True tau: 0, .05, .15.
- SEs: `uneven`, evenly spaced from .005 to .10 and shuffled within each relation; `one-se`, from .04 to .12, the same for all rows of a source.
- Sources: `across`, each source has one row in every relation; `pairs`, each source has two rows in every relation (the last one has one if k is odd). R = 1 has `pairs` only.
- Three mixed layouts with tau .05 and .15 and SEs `uneven`: relations with 2, 2, 2, 2, 5, 5 estimates; with 2, 3, 4, 5, 8, 12; and with 2, 2, 3, 3, 4, 4, 5, 5. Sources are `across`.
- In each program the test is done twice: with all rows scored (`all`), and without the first row of each relation, as when the commitment is the earliest estimate (`later`). Tau always rests on all rows.

Stage 1 has 3,000 programs per layout. Where the share of p < .025 is then within two Monte Carlo SEs of .05, stage 2 adds 17,000 programs to that layout, and all 20,000 count. A program without a p-value counts as p >= .025.

The layout of the bundled TPB data comes from sim10, with its functions: 4,000 programs of the arm `none` and 2,000 of the arm `source` (errors within a source correlate .3), programs 80001 and following.

## Rule

E(K) holds its level when the share of p < .025 plus two Monte Carlo SEs is at most .05 (the bound of sim8 and sim10) in every layout with at least K estimates in each relation, in the mixed layouts and in the TPB layout with independent rows, for `all` and for `later`.

1. The smallest K that holds its level and finds dependence in the TPB layout at least .9 times as often as E(2) is adopted: `icc_z` uses the relations with at least K estimates.
2. If no K does, `icc_z` uses the relations with at least five estimates, and gives at most a note in programs with fewer than four of them, the smallest program of sim10.

## Gates

1. In 20 programs of each mixed layout, tau is that of `qtp()` to 1e-10.
2. E(2) in the TPB layout equals the test of sim10 to 1e-10.
3. No program stops with an error.
