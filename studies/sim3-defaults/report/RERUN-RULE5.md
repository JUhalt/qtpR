# Rule-5 rerun of CHB-016 and CHA-044 on the release sheet (2026-12-20)

Rule 5 (`PROTOCOL.md`, section 2): "The two tests that use the TPB layout describe the sheet before the label changes. They are rerun once on the release sheet when the data are final, with the frozen scripts and only the sheet's checksum changed." Ruling N1 (`RULINGS.md`; decided as option (b), `DECISIONS.md`, X-2) adds that CHB-016's pinned row counts are updated together with the checksum.

The release sheet is `inst/extdata/tpb.csv` with md5 2c77c69f21412861083a8e4d2a231774: the sheet of pull request 35, with the 93 moderator-level rows set apart. The first runs described md5 712943f1407979d6cf5dc97d5f955787. The maintainer asked for the rerun on 2026-12-20 ("Merge and rerun").

**Result.**
- **CHB-016** was rerun. Its verdict is the same as in the first run, line for line: both checks are UNRESOLVED (layout-dependent), with the same readings and the same cells above .075.
- **CHA-044** could not be rerun with its frozen design. Its frozen design fixes the ten tested groups of the earlier sheet, and the release sheet has twelve. The maintainer decided on 2026-12-20 to record this and release 0.1.0 ("Record it, finish 0.1.0"). Its TPB cells describe the earlier sheet only.
- **What follows.** No default changes. The help text of `qtp_check()` now gives CHB-016's rates on the release sheet.

## What was run

All files are in `rule5/`.

- **Package.** A copy of the frozen package (`C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`) with only `inst/extdata/tpb.csv` replaced by the release sheet. `pkg.md5` lists the md5 of all 337 files of the copy. Every file except `tpb.csv` has the md5 of the frozen copy.
- **Scripts.** Copies of the frozen scripts of both tests. They differ from the frozen files only by the 11 lines of `rerun-vs-frozen.diff`, all of them pins:
  - CHB-016 `run.R`: the sheet's md5, and the scored rows and rows with skill, 324 and 322 → 264 and 263 (ruling N1 (b)).
  - CHB-016 `verdict.R`: the sheet's md5; the md5 of the edited `run.R`, 8b5bfecb90fc3a25509335aafbf9f885; and the same two counts in cells 1, 9 and 15.
  - CHA-044 `run.R` and `verdict.R`: the sheet's md5, and the stamp of the package files, a5c0bfccb4679c5994df2e8ec30d7f81 → 863dd55a47e22d122a719ab8b18be750.

  The protocols and crosscheck scripts are byte-identical to the frozen ones (`scripts.md5`). One comment in CHA-044 `run.R` still says "324 scored rows"; it was left unchanged so that only pins differ.
- **How the new values were read.** `pins.R` read the counts and the stamp with the frozen code. Its method first reproduces the frozen stamp, a5c0bfcc…, on the frozen copy.
- **Driver.** `run-rule5.sh` runs the tests in the frozen order (FREEZE.md, section 8), CHB-016 first. Before and after each run it checks every script and package file against `scripts.md5` and `pkg.md5`, and it runs `verdict.R` only if nothing changed. The commands are those of FREEZE.md, sections 1 and 2, with the rerun folders. The driver's own log is `run-rule5.log`.
- **Machine.** Windows, R 4.6.2, 10 cores. CHB-016 ran from 20:47 to 22:23 UTC.

## CHB-016

**Step 0 (validity) passed.** That covers:
- 15 cells with the design of the protocol;
- the planned 34,600 programs, with no error;
- row counts as pinned;
- oracle coverage, z² and skill within 4 Monte Carlo SEs of their expectations in the 11 null cells.

**Verdict.** It is the same as the first run's (`report/sections/`), line for line:
- tau_sensitivity (Paule-Mandel tau): UNRESOLVED (layout-dependent). Readings: A unresolved, B move to RB, C unresolved, D move to R95. Missed flips: 1 under R95 and 3 under RB. Transfer or prequential cells above .075: 10 and 11 under R95, 11 under RB.
- tau_hindsight (leave-one-out tau): UNRESOLVED (layout-dependent). Readings: A unresolved, B move to RB, C and D move to R95. No missed flips. Cells above .075: 7, 10 and 11 under R95, 11 under RB.
- The two-sided reading is UNRESOLVED for both, as before.

The protocol leaves a choice between the readings to the maintainer, so a verdict of UNRESOLVED warrants no threshold. The package already gives both checks as a note (decided 2026-12-19), so nothing changes.

**Numbers in the TPB layout.** These are false-warning rates in cell 1: correct-model programs with the layout of the sheet, 4,000 for the whole check and 2,000 for the evaluation halves. Monte Carlo SEs are in parentheses.

| | First run (md5 712943f1…, 324 scored rows) | Rerun (md5 2c77c69f…, 264 scored rows) |
|---|---|---|
| tau_sensitivity, whole check (former rule) | .333 (.008) | .302 (.007) |
| tau_sensitivity, current thresholds with the replacement sign rule | .333 (.008) | .302 (.007) |
| tau_sensitivity, R95 | .114 (.010) | .099 (.010) |
| tau_sensitivity, RB | .034 (.006) | .035 (.006) |
| tau_hindsight, whole check (former rule) | .172 (.006) | .462 (.008) |
| tau_hindsight, current thresholds with the replacement sign rule | .170 (.006) | .461 (.008) |
| tau_hindsight, R95 | .058 (.007) | .108 (.008) |
| tau_hindsight, RB | .016 (.003) | .059 (.006) |
| Fit's mean z² (oracle: 1.0) | 1.12 | 1.11 |
| R95 threshold for the change in coverage, set by cell 1 | 18 of 324 scored rows | 16 of 264 scored rows |

On the release sheet, the leave-one-out check warns far more often on data that follow its model: .46 of programs under the former rule, against .17 before. The leave-one-out check now warns more than .075 even under R95 in the TPB layout. The cells that do not use the sheet (2 to 8 and 10 to 14) ran with the same seeds and gave the same rates under the former rule as in the first run (for example .0327 and .0513 in cell 2). Their rates under R95 and RB moved only because those thresholds are set jointly by cells 1 to 3, which include the TPB cell. That supports the decision to report both checks as a note: no threshold of the tested form controls their false-warning rate in every layout. The full log is `rule5/CHB-016/CHB-016-verdict.log`. The cells are in `cells.csv` (md5 fe9b4e13239f5dbcf61c29ddeec22f5d) and the verdict record in `verdict.csv` (md5 fb82e91be5697a397b43fe72b94699b6).

## CHA-044

`run.R` stopped 14 seconds after it started, before anything was computed. Its message (`rule5/CHA-044/CHA-044-run.log`):

> the tested group sizes of the TPB fit differ from the protocol's (section 3): commitment 34 34 32 31 19 16 15 13 12 12 5 5; reference 34 33 32 31 19 16 15 13 12 12 5 5

`verdict.R` then refused, as designed (exit 2, no cells).

**Why the frozen scripts cannot follow the sheet.** CHA-044's frozen design depends on the earlier sheet in three places:

1. `run.R` pins the sizes of the TPB fit's tested groups (relations with 5 or more scored rows): `tpb_sizes` = 45, 44, 42, 42, 32, 25, 23, 12, 12, 9 and `tpb_ref_sizes` = 44, 44, 42, 42, 32, 25, 23, 12, 12, 9.
2. `verdict.R` hard-codes ten tested groups for the two TPB-fit layouts: in the expected design (`G = 10`) and in the count of miscalibrated groups (`Gt`).
3. The `tpbsizes` layout (15 layouts × 7 scenarios = 105 cells) draws its group sizes from `tpb_sizes` (protocol, section 3).

The release sheet has twelve tested groups. Following it would change the design of the 14 TPB-fit cells and of the 105 `tpbsizes` cells. Ruling N1 calls a rerun with a changed design a new test (option (c)). It also says what holds when the frozen scripts cannot follow the release sheet: the rerun is not made, the TPB cells describe the earlier sheet only, and a new pre-registered test is needed for the release sheet. `DECISIONS.md` (section "Per test", CHA-044, the row on the rule-5 rerun) said of CHA-044 that "no ruling was needed for it". That was wrong: the group sizes are a second pin on the sheet, which N1 did not list.

**Decided.** The maintainer was told the cause and given two options:
- **A (recommended):** record that the rerun cannot be made with the frozen design and finish 0.1.0.
- **B:** also change the sizes and the ten groups in `verdict.R` and run, which would change the design of 119 cells after the first run's numbers were seen.

The maintainer answered "Record it, finish 0.1.0".

**What CHA-044's verdict covers for the release sheet.**
- *Covered.* The exact arm computes the rule's rates for one group of every size from 5 to 100, which includes all twelve group sizes of the release sheet. The `equal` layouts do not depend on the sheet.
- *Not covered.* The program-level rates of the two TPB-fit layouts (14 cells) and the `tpbsizes` layout describe the earlier sheet's ten groups. A program with twelve tested groups has more chances to warn than one with ten. CHA-044's verdict (C, the default rule kept) therefore describes the TPB layout of the earlier sheet. A new pre-registered test of the release sheet's TPB layout is on the list for 1.0.

## Files

`rule5/`:
- `rerun-vs-frozen.diff`, `scripts.md5`, `pkg.md5`, `pins.R`, `run-rule5.sh` and `run-rule5.log`;
- `CHB-016/`: the run and verdict logs, `cells.csv`, `verdict.csv`, `manifest.txt`, `run_log.txt`, `timing.csv`, `truth_tpb.csv`, `failures.csv`, `sessionInfo.txt` and `MODE.txt`;
- `CHA-044/`: the run and verdict logs, and the `manifest.txt` that `run.R` wrote before it stopped.

The outputs were written to `C:/qtpR-sim/out-rule5/`. The first runs' outputs in `C:/qtpR-sim/out-sim3/` and the frozen scripts in `C:/qtpR-sim/work/2026-12-11/defaults/` were not changed.
