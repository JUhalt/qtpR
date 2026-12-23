# sim8-check-severity: record

Run 2026-12-22 at commit e13b0a5 (the frozen protocol): 60,000 programs in 30 cells, no failed program. All gates passed. The run took 3.1 hours on 11 workers for 59,200 programs, after a first part of 800 programs on fewer workers.

## Record: two checks may warn again, five stay notes

| Check | Record | Rule that qualifies |
|---|---|---|
| `pit_commitment` | **W-ALT** | twice the median p below .05 (now: the median p itself) |
| `icc_z` | **W-ALT** | F test of source after relation, p below .025 (now: design effect above 2) |
| `pit_reference`, `tails`, `tau_dl_outside_ci`, `tau_estimator_ratio`, `tau_influential_row` | **N** | none |

**Where the two hold:** `qtp()` fits with the default tau of each relation and B > 0; the run used B = 1000. Not for `qtp_reviews()`, a supplied or prequential tau, or another estimator (protocol, section 6.2).

No outcome changes the package by itself. The maintainer decides.

**Later (2026-12-22): both stay notes.** Runs made after this record found sound programs in which chance passes the two rules far more often than .05. For `icc_z` see [`sim11-small-relations`](../../sim11-small-relations/report/RECORD.md); for `pit_commitment` see "Found afterwards: relations with few estimates" below.

## The three conditions

A check may warn when chance alone passes it in at most .05 of sound programs in every layout (C1), when it finds the violation it is for in at least .80 of TPB programs (C2), and when that violation changes a number that the package reports (C3).

| Check | Rule | Chance, TPB layout | Chance, worst layout | Found, TPB | Matters |
|---|---|---|---|---|---|
| `pit_commitment` | current | .036 | **.063** | .998 | yes |
| | **alternative** | .018 | .030 | .978 | yes |
| `icc_z` | current | .002 | **.158** | .946 | yes |
| | **alternative** | .015 | .032 | .998 | yes |
| `pit_reference` | current | .000 | .064 (unresolved) | **.002** | no |
| | alternative | .000 | .040 (unresolved) | **.000** | no |
| `tails` | current | .329 | **.808** | .884 | yes |
| `tau_dl_outside_ci` | current | .840 | **.968** | **.614** | yes |
| `tau_estimator_ratio` | current | .734 | **.794** | **.048** | yes |
| `tau_influential_row` | current | .994 | **1.000** | .846 | yes |

Bold numbers fail their condition. Monte Carlo SEs are at most .007 for the chance rates of the first two checks, .010 for their detection, and .022 for all others (`chance.csv`, `detection.csv`).

**The size of each violation.** A bias of one predictive SD in every commitment; a correlation of .3 between the errors of rows from one source; errors with a t distribution (3 df) for `pit_reference`; commitments whose stated predictive SD is .8 of the true one for `tails`; one row 3.4 SDs off with an SE ten times too small for the tau checks.

- **On a sheet like TPB, chance alone often passes the cut-offs of `tails` and the three tau checks.** There, such a finding describes the data and says little about an error. In other layouts it can say more:

| Check | Smallest and largest share of sound programs past the cut-off, 18 layouts |
|---|---|
| `tails` | .000 to .808 |
| `tau_dl_outside_ci` | .000 (in 16 layouts) to .968 |
| `tau_estimator_ratio` | .000 to .794 |
| `tau_influential_row` | .082 to 1.000 |

- **`pit_reference` found heavy tails in 1 of 500 programs.** They changed neither 95% coverage nor mean CRPS skill beyond the bounds of the protocol. Coverage of the 50% intervals rose by .066, for which no bound was set.
- **Estimating tau makes the current rule of `pit_commitment` too liberal.** With one row per source and a known tau, its level is .04998 by calculation (protocol, section 3.2). The run gave .063 (SE .004). Twice the median has a level of .025 there, and the run gave .030 (SE .003).

## What the two warnings would and would not say

- **`pit_commitment` finds a bias in one direction.** When the same bias points up in some relations and down in others, it is found in .420 of TPB programs, not .978. Judged by that bias the record would be N.
- **In smaller programs a pass says little.** With 4 relations of 12 rows the alternatives find a one-directional bias in .558 and dependence in .518 of programs.
- **`icc_z` says that tests on all rows are wrong.** With dependence, the PIT test of the reference on all rows rejects .192 more often. For the commitments the rise is .044 and unresolved. Coverage and skill themselves stay as they are.
- **Practice will differ from these shares.** Each program had one violation of one size, normal errors and known SEs. Under bias only the commitment moved. When the first study itself is off, tau grows and hides part of the miss, so detection is lower (`sim5-fitted-tau`).
- **`pit_commitment` must not give FAIL.** So `pit_serious` has to go in the same change. Otherwise a median p below .01 gives FAIL again as soon as the check may warn (protocol, section 8). In sound programs this came up in at most .012.

On the bundled TPB sheet, `icc_z` would warn (F test p < .001) and `pit_commitment` would pass (twice the median p = .18).

## A side result: the coverage checks with an estimated tau

The four coverage checks can warn now. Their support comes from calculations with a known tau, which promise at most .025 false warnings per direction (`sim3-defaults/CHA-044`, `sim7-coverage-release`). This is the first frozen run with an estimated tau; small runs before the freeze had pointed the same way.

- **`ref_coverage_narrow` fails.** It warned in **.088 (SE .013)** of sound programs in the TPB layout.
- **`coverage_narrow` was open** in the layout with uneven SEs: .060 (SE .011), as was `ref_coverage_narrow` there: .050 (SE .010). A frozen follow-up with 6,000 programs settled both: .066 and .064 (SE .003). Both fail (`studies/sim9-coverage-uneven`).
- `coverage_wide` and `ref_coverage_wide` stay at or below .020 in every layout.

**Can the warnings of `ref_coverage_narrow` be called right?** By the protocol they are false: a warning caused by the noise in tau is a false warning (section 2, after ruling B2 of `sim3-defaults/RULINGS.md`). We looked afterwards at what lay behind them (`ref-coverage.R`; exploratory).

| TPB layout | With the warning | All relations with 10 or more rows (with the true tau: .01) |
|---|---|---|
| The reference's 95% intervals really cover less than .90 | 44 of 46 relations | .33 of relations |

- **When it warns, it is usually right about the relation.** The estimated tau was too small there (median .61 of the true tau). With the true tau none of these programs had the warning.
- **But it says nothing about the other relations.** Of the programs without the warning, .985 also have a relation that really covers less than .90.
- **So this does not rescue the warning.** The frozen reading and the later one disagree, and a reading that was made after the numbers and makes it easier to keep a default does not decide alone (rule 3 of `sim3-defaults`).

**The roll-up** (at most .10 of sound programs with a warning on one assumption) holds for the two checks alone: .030 and .032. With the coverage checks included, calibration is at .132 now and would reach .150, both in the TPB layout. This strict reading would hold `pit_commitment` back. For that case the protocol says: decide the coverage checks first, then let the new check warn. Without the warnings of `ref_coverage_narrow`, the largest share would be .078 (SE .012, uneven SEs; .066 in the TPB layout), and without those of both "narrow" checks .046 (SE .009).

## What follows, for the maintainer to decide

In this order (protocol, section 8):

1. **Coverage checks.** By the rule of issue 45, a check without support gives a note. For fits with an estimated tau that concerns `coverage_narrow` and `ref_coverage_narrow`. The two "wide" checks keep to .05 in every layout.
2. **`pit_commitment` and `icc_z`** may then warn with the alternative rules. Remove `pit_serious` in the same change, and keep the design effect as a description.
3. **The five notes stay.** The help should say how often chance passes their cut-offs. The study also suggests to consider dropping `tau_estimator_ratio` (it found the wrong row in .048) in favor of `tau_sensitivity`.
4. **One wording of the levels** in the help and in the printed legend (CHA-013), and a note when a user sets a cut-off that is easier to pass than the tested one (CHA-011).

## Found afterwards: relations with few estimates

In 17 of the 18 layouts of sound programs the commitment is an estimate with its own SE, and in the synthetic ones every relation has at least 5 estimates. Programs with exact commitments and fewer estimates were run after the record, with the whole package and the default tau: 300 programs per cell, one row per source, SEs from .03 to .12, B = 100 (`small-relations.R`, `small-relations.csv`). The commitments are the true means. Share of these sound programs with twice the median p of `pit_commitment` below .05:

| Estimates per relation | 60 scored rows, true tau 0 / .05 / .15 | 150 scored rows, true tau 0 / .05 / .15 |
|---|---|---|
| 2 | .017 / .037 / **.447** | **.080** / .040 / **.850** |
| 3 | .013 / .013 / **.177** | .047 / .033 / **.373** |
| 5 | .017 / .040 / **.077** | .020 / .027 / **.117** |

SEs are at most .029. When the first of k + 1 estimates is the commitment, the share is at most .070, except .180 with two scored estimates per relation, 150 rows and a true tau of .15.

- **Why.** The PIT uses the estimated tau. With few estimates that tau is often 0 or far too large, so z is not standard normal although every commitment is right. The test finds this misfit.
- **An exact commitment makes it worse.** The SE of an estimated commitment adds to the predictive SD, so the error of tau counts less. Its own row also gives tau one more estimate.
- **More relations make it worse.** The misfit stays the same and the number of rows grows. So a minimum number of estimates per relation cannot give a level that holds in every program.
- **What follows.** By the rule of issue 45, `pit_commitment` gives at most a note, as `coverage_narrow` does when tau is estimated. With a known tau and exact commitments, twice the median p keeps its level (protocol, section 3.2); a warning for a supplied tau was not tested here.

## Against what was foreseen

The five N and the W-ALT of `icc_z` came out as foreseen in section 6.6. `pit_commitment` was open. The frozen rule decided it.

## Deviations

- **The run was interrupted once.** It was stopped after 16 of 1,200 chunks to use more workers, and continued with the same command. Finished chunks were kept, as the protocol provides.
- **A merge touched the folder of the run for a moment.** During the first part another branch was merged into the same working folder as a preview and undone at once. The workers had loaded the package before. The fingerprint of the code was the same before and after, and the second part checked it again when it started (6b6f6fbb1ec0a8ca3664bc1a19a921f7). No output is known to be affected.

## Files

- `verdict.txt`: the printout of the frozen rule. `records.csv`: the records.
- `chance.csv` (C1), `detection.csv` (C2), `effects.csv` (C3), `rollup.csv`, `truth-check.csv` (gate G4), `curves.csv` (other cut-offs), `cells.csv` (design), `truth-tpb.csv` (the true means and tau of the TPB layout).
- `ref-coverage.R`, `ref-coverage.csv`, `ref-coverage-base.csv`: the exploratory look at `ref_coverage_narrow`.
- `small-relations.R`, `small-relations.csv`: programs of relations with few estimates, made afterwards.
- `session.txt`, `times.txt`: the run.
- The figures of the single programs are not in the repository because of their size (26 MB).
