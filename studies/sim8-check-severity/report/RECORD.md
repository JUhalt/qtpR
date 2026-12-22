# sim8-check-severity: record

Run 2026-12-22 at commit e13b0a5 (the frozen protocol): 60,000 programs in 30 cells, no failed program, about 3.5 hours on 11 workers beside other work. All gates passed.

## Record: two checks may warn again, five stay notes

| Check | Record | Rule that qualifies |
|---|---|---|
| `pit_commitment` | **W-ALT** | twice the median p below .05 (now: the median p itself) |
| `icc_z` | **W-ALT** | F test of source after relation, p below .025 (now: design effect above 2) |
| `pit_reference`, `tails`, `tau_dl_outside_ci`, `tau_estimator_ratio`, `tau_influential_row` | **N** | none |

**Where the two hold:** `qtp()` fits with the default tau of each relation and B > 0. Not for `qtp_reviews()`, a supplied or prequential tau, or another estimator (protocol, section 6.2).

No outcome changes the package by itself. The maintainer decides.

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

- **`tails` and the three tau checks pass their cut-offs in sound programs all the time.** In the TPB layout a finding of `tau_influential_row` appears in 99 of 100 sound programs. These findings describe the data. They are no sign that something is wrong.
- **`pit_reference` never found heavy tails**, and heavy tails changed neither coverage nor skill by a relevant amount.

## What the two warnings would and would not say

- **`pit_commitment` finds a bias in one direction.** When the same bias points up in some relations and down in others, it is found in .420 of TPB programs, not .978. Judged by that bias the record would be N.
- **In smaller programs a pass says little.** With 4 relations of 12 rows the alternatives find a one-directional bias in .558 and dependence in .518 of programs.
- **`icc_z` says that tests on all rows are wrong.** With dependence, the PIT test of the reference on all rows rejects .192 more often. For the commitments the rise is .044 and unresolved. Coverage and skill themselves stay as they are.
- **Neither can give FAIL.** The former FAIL of `pit_commitment` (median p below .01) came up in .012 of sound programs in the worst layout, but a miscalibrated commitment does not make the result unreadable (protocol, section 2).

On the bundled TPB sheet, `icc_z` would warn (F test p < .001) and `pit_commitment` would pass (twice the median p = .18).

## A side result: one coverage check warns more often than .05

`ref_coverage_narrow`, which can warn now, did so in **.088 (SE .013)** of sound programs in the TPB layout. That is resolved above .05. Its warrant comes from a simulation with a known tau (`sim3-defaults/CHA-044`, `sim7-coverage-release`), and this is the first figure for an estimated one. In the layout with uneven SEs, `coverage_narrow` (.060) and `ref_coverage_narrow` (.050) are unresolved. In all other layouts the four coverage checks stay at or below .02.

**Most of these warnings were right.** The simulated data were sound, but the fit was not: tau was estimated too small. We made the programs with such a warning again and compared the estimated tau with the true one (`ref-coverage.R`, `ref-coverage.csv`).

| Layout | Programs (relations) with the warning | Estimated tau as a share of the true tau, median | Real coverage of the reference's 95% intervals, median | Real coverage below .90 (relations) | Warning with the true tau |
|---|---|---|---|---|---|
| TPB | 44 (46) | .61 | .80 | 44 of 46 | 0 |
| Uneven SEs | 25 (25) | .56 | .78 | 21 of 25 | 2 |

The check says "the reference forecaster is overconfident here, so tau is probably too small for this relation". That is what happened. This look at the programs came after the results and follows no frozen rule, so it is exploratory.

The warrant of `ref_coverage_narrow` from the earlier studies holds for a known tau only, and the protocol (section 8) asks the maintainer to consider what issue 45 asks of a check without a warrant. The table above is an argument for keeping the warning.

**The roll-up** (at most .10 of sound programs with a warning on one assumption) holds for the two checks alone: .030 and .032. With the coverage checks included, calibration reaches .150, and the strict reading would hold `pit_commitment` back. For that case the protocol suggests to decide the coverage checks first.

## Against what was foreseen

The five N and the W-ALT of `icc_z` came out as foreseen in section 6.6. `pit_commitment` was open. The frozen rule decided it.

## Deviations

- **The run was interrupted once.** It was stopped after 16 of 1,200 chunks to use more workers, and continued with the same command. Finished chunks were kept, as the protocol provides.
- **A merge touched the folder of the run for a moment.** During the first part another branch was merged into the same working folder as a preview and undone at once. The workers had loaded the package before. The fingerprint of the code was the same before and after, and the second part checked it again when it started (6b6f6fbb1ec0a8ca3664bc1a19a921f7). No output is known to be affected.

## Files

- `verdict.txt`: the printout of the frozen rule. `records.csv`: the records.
- `chance.csv` (C1), `detection.csv` (C2), `effects.csv` (C3), `rollup.csv`, `truth-check.csv` (gate G4).
- `ref-coverage.R`, `ref-coverage.csv`: the exploratory look at `ref_coverage_narrow`.
- `session.txt`, `times.txt`: the run.
- The figures of the single programs are not in the repository because of their size (26 MB).
