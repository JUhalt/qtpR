# SIM-028. Notes

Simulated review sheets are complete and error-free. These notes go with `protocol.md`, `run.R` and `verdict.R` in this folder. Rewritten 2026-12-18 after the repair that followed two reviews. The notes of the version before the repair are in `before-repair/NOTES.md`.

## 1. History

- 2026-12-11. A first designer wrote `protocol.md`, `run.R` and `verdict.R`, ran a pilot, and was cut off. Everything found then is in `interrupted/`.
- 2026-12-18, until 15:55. A second designer checked and completed the three files, ran a pilot (`pilot/`) and a cross-check of one cell. That version is in `before-repair/`.
- 2026-12-18, 16:00 to 16:50. Two independent reviews: statistical validity (`review-stats/`) and code and reproducibility (`review-code/`).
- 2026-12-18, 16:50 to 18:00. The repair (these notes). The four main files were first copied unchanged to `before-repair/`. Every finding was checked before it was acted on (section 2). `verdict.R`, `run.R` and `protocol.md` were rewritten; the decision rule was fixed and saved (`repair/protocol-before-pilot2.md`, 17:22) before the second pilot started (17:23). The second pilot is in `pilot2/`.
- The repair was interrupted once and resumed from its own files. Nothing was lost.
- No full run has been made, and no cell of the full run has been run.
- **What has been seen of results, for the record.** No rejection rate of a perturbed path. In detail: the cross-check prints the p-values of the pilot's programs of cell 13 (12 before the repair, 3 after). A reviewer's script gave the baseline's two rates on 340 programs of the published `stable` scenario, which is the control and was published before (`review-stats/flipC-output.txt`). From `pilot2/` only the check, manipulation and timing columns were read (`repair/pilot-checks.R`, `repair/timing.R`); its rates (3 or 5 programs per cell) were not read. The console of the pilot's stage 2 shows how many cells the rule leaves undecided with 3 programs (83 of 84), which says nothing. No threshold, factor, level, size or metric was chosen from any of this. The sizes come from binomial arithmetic at a true rate of .05 (`repair/checks.R`, part A), the levels from the code and the bundled sheets, and the rung of the timing rule from the pilot's seconds per program.

## 2. The review findings, the check of each, and what was done

Output of the checks: `repair/checks-A-output.txt` (arithmetic of the old and the new rule), `repair/checks-B-output.txt` (design, branches, identities, implied sizes, design point B, bundled sheets), `repair/np.R` and `repair/pk.R` (paths, pkgload), `repair/ferand-ratio.R`.

**Statistical review.**

| Finding | Check and result | Done |
|---|---|---|
| The control fails by chance and voids the run (major). | Right. With both true rates at .05 and 1,200 programs the first rule gave CONTROL FAILED with probability .013 to .026 (design effect 1) and .034 to .067 (1.18). | Control is the unit of paths 1, 6, 11 (6,600 programs); it fails only as a LIMIT; undecided goes to stage 2. Chance failure now below 1 in 10,000. |
| The rule is stricter than the register on one side, asymmetric, and leaves outcomes without a next step (major). | Right. P(fit, one test, true .05, 1,200 programs) was .987, .966, .957 for design effects 1, 1.18, 1.25. A rate of .076 was a LIMIT, a rate of .074 was NOT CONFIRMED. | Two-stage rule: the guard is symmetric and only sends a unit to stage 2 (6,000 programs), where the rate decides. Two verdicts only. Summaries (A) to (C) replaced by counts. N1 sized from the rule. |
| The verdicts of the c > 0 cells follow from arithmetic (major). | Right. Implied size of the change test for `pub`/`full`: .123 (c = .5), .288 (c = 1); for `fixed`/`full`: .079 and .162. | Null cells with c > 0 keep the register's 400 programs. Section 7 says what is known before the run and that "fit" is not attainable for units 21 and 41. |
| A blank tau with full membership is the published branch (major). | Right. 25 programs: `tau_star`, U and `change_p` differ by at most 4.5e-13 between `pub`/`full`, `drop50`/`full` and `drop100`/`full`. | Units (step 0), V4, and the text says these paths are not tests of the back-solve. The "coverage 1" example of section 8 is gone. |
| The branch `"as stated (k unknown)"` is never run (major). | Right. It needs a blank k and no member in the data; no path of the first design had both. | Paths 75 and 76. 18 reviews took the branch in the check. Path 75 turned out to be the analysis of path 68 (identity 2; unit 68). |
| The levels do not resemble the bundled sheets (major). | Right. In the 14 bundled rows tau is blank only in the fixed-effect row, k is never blank, no row has `model = "other"`, and seven TPB rows are bare-bones means entered as random-effects. | Levels `ferand` and `hkother` (full and rem25; both also at B). `other` renamed `dlother`. Section 9 lists the levels without a bundled counterpart. |
| One design point (major). | Right. At point A the paper correlation used is 0 and tau is one median SE. TPB: .66 and 3.5 median SEs; ITT: .80 and .70, 1.55 and 1.27. | Design point B, 8 paths. Verdicts are cited with their design point. |
| The error c is a different disturbance for a fixed-effect review (minor). | Right. Stated SE / null SD is .60 for `fixed`, .97 for `pub`. | Columns `se_u`, `err_u`; stated in section 3. |
| "Fix and rerun the cell" cannot work, and the order of the instructions was wrong (minor). | Right. A cell is reproduced exactly by a rerun. | V3: extension, then a second test. V1, V2, V4: new instructions (section 7). |
| Section 8 offered `commitment = "recomputed"` as a remedy without evidence on incomplete member lists (minor). | Right. Only complete lists were checked before (`stable_recomputed`). | Wording: an alternative that this test does not examine. No recomputed paths (see below). |
| Membership error is random and early; `add25` does not reach 25% (minor). | Right. Coverage 1.20 to 1.24. | Scope sentence printed with every membership path; `add25` described as it is; level name kept. |
| Notes: 1,000 draws against the default 2,000; per-pair rates for every path; N from the rule. | Right. | Stated in section 3; per-pair table with marks; section 10. |

**Code review.** Its text reached the repair cut off inside its first finding (the timing). The other findings below were reconstructed from the reviewer's test files in `review-code/` and may be incomplete.

| Finding | Check and result | Done |
|---|---|---|
| The pilot's time does not replicate (0.617 s against the reviewer's 0.374 s). | Right. Third measurement: 0.590 s (section 5). The machine's load decides. | N1 no longer depends on the time. The time decides only the drift cells (section 10). |
| A cell with missing tests or missing rates passed the validity check. | Right by reading `verdict.R`. | V2: two tests per program, rates present in every cell (cases 26, 27 of `repair/synthetic/`). |
| Duplicate or foreign cells stopped `verdict.R` with an R error; the drift column was not checked. | Right. | V1 (cases 13 to 18). |
| An MC SE of 0 for the bias passed V3. | Right. | Fails V3 (case 12). |
| A truncated `run-state.rds` crashed the next invocation. | Right: `readRDS()` on the reviewer's truncated file fails. | Atomic writes; an unreadable state is rebuilt (`repair/behaviour-tests.txt`, test 8). |
| `--out` could be inside the source through `..` or be created before the source was checked. | Right. | Resolved first; source checked first (tests 1 to 4). |
| `load_all()` read the test helpers and exported internals. | Right (pkgload 1.5.3 has the three arguments). | Loaded as `tools/review-simulation.R` loads it. |
| The fingerprint left out `DESCRIPTION` and `NAMESPACE`. | Right. | Included. |
| Cell files of the other mode in the folder. | Right. | Refused (test 5). |

**Not acted on, with the reason.**

| Finding | Why not |
|---|---|
| A level in which the review's per-study variances differ from the samples sheet, so that the back-solve is inexact with full membership (offered as optional). | It needs a second error model (how the variances differ) that neither the register nor the bundled sheets specify. The back-solve is tested under membership error (27 paths, 11 of them without a published-value error). Stated as a limit; question 4 below. |
| A path with in-press members: missing from `pooled_in` and published after the cutoff year (offered as optional). | It changes which samples are scored, so it is a test of limitation 4 of `?qtp_progress`, not of the sheet's bookkeeping, and `rows_ok` could not hold. Stated as a limit, printed as a scope sentence with every membership verdict; question 4. |
| Paths with `commitment = "recomputed"` on incomplete member lists. | The reviewer offered the wording as the other remedy; the wording was taken. Such paths would test another default than the one SIM-028 is about. |
| Renaming `add25`. | The name is the register's level; the text and the column `coverage` say what it does. |
| Any code finding that is in the lost part of the review and left no test file. | Cannot be judged without its text. Question 1. |

## 3. Ambiguities in the register, and how they were resolved

1. **Monte Carlo error.** The register gives the band and no rule for Monte Carlo error. Now: the rate decides, and a rate within 3 MC SEs of an edge first gets more programs (stage 2). The first version made the guard part of the verdict; the review showed that this changed the register's rule.
2. **Which rate.** The register names two rates. Both must be in the band. Each is pooled over the two successive pairs; per-pair rates are reported.
3. **What counts as "null".** Drift 0 and unbiased published values. Cells where the stated SE is wrong by construction (c > 0, `ferand`, `hkother`) count as null cells: a user reads a rejection there as change in the field.
4. **What a "path" is.** Each combination of levels, except that paths that are the same procedure share one verdict (units).
5. **"Drop tau from a share of reviews (.5)".** Each review independently with probability .5.
6. **"Set model = 'fixed' with a fixed-effect SE".** A real fixed-effect pool: estimate and SE both, tau blank.
7. **"Remove or add a share of members".** Two kinds of level, never both. floor(q k + .5) members per review. Added samples are samples up to the cutoff year that the review did not pool. `k` stays the true k.
8. **"Published-value error N(0, (c SE)^2)".** SE is the SE on the sheet. Errors are independent across reviews. The SE is not changed.
9. **"True DL tau".** The review's own DL tau from its true members, not the generating tau.
10. **"Document the limit".** In both directions: too many rejections and too few.
11. **"400 programs per cell".** Read as the size of a cell before the rule asks for more. Section 4 of these notes.

## 4. Deviations from the register's proposed test

| Deviation | Reason | Cost |
|---|---|---|
| Null cells without a published-value error have 2,200 programs, not 400. | With 400 programs a rate is clear of both edges only in [.042, .047]; no path could be settled. 2,200 makes a test at .05 clear with probability .999. | 44 x 2,200 = 96,800 programs against 17,600. |
| A second stage: null cells of undecided units go to 6,000 programs. | The register's rule judges the rate; near an edge the rate of 400 or 2,200 programs is noise. | 5.6 or 8.3 minutes per extended cell on 10 cores; unknown number of cells (section 5). |
| ~~Drift cells: 200 programs for the 44 paths with c = 0, none for the 40 paths with c > 0.~~ Withdrawn in the make-ready pass: every path has a drift cell of 400 programs, as in the register. | (Was: the timing rule of protocol section 10, rung 2.) | None now. |
| Factors (a) and (b) are one factor (`pub`, `drop50`, `drop100`, `fixed`). | A fixed-effect review has no tau to drop. | None: 4 x 5 x 3 = 60 paths, the register's crossing. |
| 16 added paths at design point A: `fixed50`, `dlother`, `rem75`, `rem100`, blank k, `ferand`, `hkother`. | The register's gap text, the bundled sheets and the code contain them; the factor list does not reach them. | 16 x 2,200 null programs. Reported apart from the register set. Run at c = 0 only. |
| 8 paths at design point B. | The first point cannot show the paper terms or a large tau (section 2). | 8 x 2,200 null programs. Judged by the same rule, reported apart. |
| Paths that are the same procedure share one verdict (1/6/11, 21/26/31, 41/46/51, 68/75). | Two identities, checked numerically and re-checked in the run (V4). | None. |
| Both tests must be in the band for "fit". | The register names both rates. | None. |
| `qtp_reviews()` without the `method` moderator; `qtp_progress(draws = 1000)`. | As `tools/review-simulation.R`; the moderator adds strata that no test uses. | Attainable size .04995 against .04998. |
| Perturbation of the generator's output, not new generator arguments. | The package may not be changed. | None. |
| No corrected or metric-discrepant reviews. | They are biases and break the substantive null. | Stated in Limits. |

The rule itself (band, the two rates, "document the limit", the unconditional help-page text) is the register's.

## 5. Run time

- First pilot (before the repair), 2 workers, 420 programs: 0.617 s per program. A reviewer's pilot: 0.374 s.
- Second pilot, 2026-12-18 17:23 to 17:32, 2 workers. Stage 1: 504 programs, 249 s wall, 0.537 s per program (median of cell means 0.51 s; 11 cells above 0.9 s). Stage 2: 166 programs, 154 s wall, 0.749 s per program. Both: t = 395.1 / 670 = 0.590 s. The stage-2 programs are the same code as stage 1 and were slower, so the difference is the machine's load and the first calls of two fresh workers (`repair/timing-output.txt`).
- Timing rule (protocol section 10, fixed before the pilot): rung 2. The margin is small: rung 2 needs t of at most 0.592 s. With the reviewer's 0.374 s rung 0 would have been taken.
- **What rung 2 costs.** No drift cells for the 40 paths with c > 0, and 200 instead of 400 programs in the other 44 drift cells. No null cell and no verdict is affected.
- Stage 1 of the full run: 121,600 programs. On 10 cores 3.0 h expected (factor 1.5), 4.0 h cautious (factor 2).
- Stage 2: 3,800 more programs per extended cell with c = 0 (5.6 min expected), 5,600 per cell with c > 0 (8.3 min). Twenty cells (12 + 8): 2.2 h. Upper bound, all 84 null cells: 9.6 h. By the arithmetic of protocol section 7 the five `fixed` paths with c = .5 are near the upper edge and will probably be extended; nothing else is known.
- The projections are for this test alone on 10 cores.
- A rerun of the finished pilot skips all cells in about 15 s per stage and leaves both csv files byte-identical.

## 6. What the second pilot and the other tests showed about the code

- **Clean.** Stage 1: 168 of 168 cells, 0 failed programs. Stage 2: 83 of 83 planned cells, 0 failed. `truth_ok`, `manip_ok`, `rows_ok` are 1 in every cell of both files. Two tests per program in every cell.
- **Mode.** `pilot` is in both csv files, `manifest.txt`, the first line of `sessionInfo.txt`, every line of `progress.log` and every cell file name (`repair/final-checks.txt`).
- **Resume.** A rerun of both stages ran 0 cells and skipped 168 and 83; `cells.csv` and `cells-stage2.csv` kept their md5 sums. Repeated with the final files.
- **One cell alone.** Cells 13, 76 and 184 (stage 1) and cells 13 and 84 (stage 2), rerun with 1 core in other folders, reproduce the pilot's cell files exactly (68 quantities per program; `repair/compare-alone.R`). Cell 13 again with the final files (`repair/alone3/`).
- **verdict.R refuses pilot output:** exit status 1, "This file is not from a full run (mode = pilot)" (`repair/verdict-on-pilot2.txt`).
- **verdict.R on hand-made full-mode files:** 39 cases with made-up numbers, one per branch (`repair/synthetic/make-and-run.R`, `results.txt`, `cases/`). All 39 give the exit status and the text written down beforehand: fit at stage 1; limits in both directions; undecided, then stage 2 with fit, fit near the edge, and limits; the component flag; pooled units; the control failed at stage 1, failed at stage 2, and saved at stage 2; V3 extended, passed and failed twice; ten V1 cases; five V2 cases; three V4 cases; wrong mode in either file; wrong or missing stage column; the two-file form; missing files.
- **Refusals of run.R** (`repair/behaviour-tests.txt`): an output folder inside the source, also through `..` and through a missing folder, with nothing created; a `--repo` that is not the package, with nothing created; a folder of the other mode; an unknown cell; stage 2 before stage 1 is finished. A truncated `run-state.rds` is rebuilt and noted in the manifest.
- **Full-mode code path** (`repair/fullpath/`): copies of the two scripts with 12 programs per cell and their own seed ran cells 1, 13 and 177; the full design has 128 cells there, and cell 121 (a drift cell with c > 0) is refused. The full run's seed was not used.
- **Design and branches** (`repair/checks-B-output.txt`): 84 paths; units as in the protocol; on 3 programs per null path (252 fits) every review took its intended branch, and six of the seven branches of `published_commitment()` were reached; the seventh, a back-solve without a root, occurred once in the identity check; the new levels agree with independent formulas (3e-17).
- **Manipulation columns of the pilot:** coverage .90, .75, .25, 0 for `rem10` to `rem100`; 1.10 and 1.22 for `add10`, `add25`; paper correlation used 0 at A and .49 at B; relation tau .12 at A and .29 at B; slope -.0098 in the drift cells.
- **The repository was not changed.** `git status` is clean. Its HEAD moved during the day through other work, from e0c31f2 to 5ae7789 (branch `label-audit`); `git diff --stat e0c31f2 5ae7789` is empty for `R/`, `DESCRIPTION`, `NAMESPACE`, `inst/extdata/`, `studies/` and `tools/review-simulation.R`.

## 7. Cross-check of one cell

`crosscheck.R` recomputes cell 13 (`drop100-rem25-e000`, null) from the two sheets with formulas written from the help pages. Before the repair, on 12 programs (`crosscheck-output.txt`): relation tau, back-solved tau_star, null variance, CRPS gain, `change_z` and overlap correlation agree within 3e-12; the change test rejects in the same pairs; the stable-effect p-values from 20,000 own null draws agree within 2.4 MC SEs. `before-repair/NOTES.md`, section 7, has the full account, including one tolerance that was first set too tight.

The repair changed two lines of the script (where it finds the design; how it loads the package). Rerun on the 3 pilot programs against `pilot2/`: 16 of 16 lines pass, and the cell's values are those of the first pilot (`repair/crosscheck-after-repair-output.txt`). So the repair did not change what cell 13 computes.

## 8. For the maintainer to decide

1. **The code review.** Its text was cut off after the first finding when it reached the repair. *The make-ready pass worked through the complete code review (last section).*
2. **The drift cells.** *Settled in the make-ready pass: the register's crossing is restored (last section).* Rung 2 was taken by a margin of 0.002 s on a loaded machine. If a stage 1 of 3.6 h expected (4.8 h cautious) is acceptable, the register's crossing can be restored before the run: `drift = 400L` and `drift_err = TRUE` in `RULE` of `verdict.R`, and section 4 of the protocol. This changes no null cell and no verdict. It must be done before the run starts; `run.R` refuses to mix sizes in one folder.
3. **Stage 2 can be longer than stage 1.** Between 0 and 9.6 hours, in a second command. N2 = 6,000 can be lowered only before the full run; a lower N2 widens the zone in which a verdict is flagged "near edge".
4. **Three tests that were not added:** a back-solve with mismatched per-study variances, in-press members, and `commitment = "recomputed"` on incomplete member lists (section 2). Each would be a further pre-specified test.
5. **Design point B** uses tau = .30 (three median SEs) with the clustered arguments of `tools/review-simulation.R`. If its baseline (path 77) is a LIMIT, that is a finding about `qtp_progress()` at that design point, not about the sheets, and needs its own test.
6. **Cells with a published-value error** will mostly be liberal limits by arithmetic. They are documented as limits of the stated-SE assumption, not as defects.
7. **The commit.** The full run records the commit and the fingerprint of the source it loads. The package code is the same at e0c31f2 and 5ae7789. Run it from a clean tree.
8. **The register's line reference** for `sim_pool()` (`R/simulate-reviews.R:212-216`) is out of date; in the current code it is lines 199-203. The register was not touched.
9. **Output folder of the full run.** `run.R` writes only under `--out` and refuses a folder inside the package source.

## 9. Files

| File | What it is |
|---|---|
| `protocol.md` | The protocol. Section 7 is the decision rule; the last section lists the changes after review. |
| `run.R` | The simulation. `--mode=pilot` or `full`, `--stage=1` or `2`. Needs `verdict.R` beside it. |
| `verdict.R` | The design and the rule. Applies section 7 to a full run. Refuses pilot output. |
| `NOTES.md` | These notes. |
| `pilot2/` | Second pilot, both stages (six invocations in `manifest.txt`: the two runs and four reruns that skipped every cell). |
| `crosscheck.R`, `crosscheck-output.txt` | Independent recomputation of cell 13; the output is from before the repair. |
| `repair/` | The repair's checks: `checks.R` and outputs; `pilot-checks.R`, `timing.R`; console logs of the pilot; `behaviour-tests.txt`; `final-checks.txt`; `synthetic/` (made-up files for `verdict.R`, not results); `alone/`, `alone2/`, `alone3/`, `try1/`, `fullpath/` (a few cells of 3 to 12 programs from code tests, not results; `fullpath/run.R` and `fullpath/verdict.R` are development copies, not for the full run); `fakerepo/`, `notapackage/` (empty stand-ins for the refusal tests); `protocol-before-pilot2.md`, `run-before-pilot2.R`, `verdict-before-pilot2.R` and `md5-before-pilot2.txt` (the files as they stood when the second pilot started). |
| `before-repair/` | The four main files and the cross-check as they were reviewed. |
| `review-stats/`, `review-code/` | The reviewers' scripts and outputs. Not changed. |
| `pilot/`, `dev/`, `scratch/`, `interrupted/` | The first pilot, the second designer's checks, the first designer's scratch files, and everything as found on 2026-12-18. Not changed by the repair. They belong to the version in `before-repair/`. |

Changes to `run.R` and `verdict.R` after the second pilot started: the rung (`drift = 200L`, `drift_err = FALSE` in `RULE`), exit status 3 for a failed control, and a clearer message for a wrong `--repo`. None touches what a cell computes; the reruns in section 6 were made with the final files.

**Compute used by the repair.** The second pilot: 6.7 minutes of wall time on 2 workers. The other tests (branch and identity checks 2.2 minutes; a smoke test; reruns that skipped every cell; single cells alone; the full-mode code path; the refusal tests; the cross-check on 3 programs) add about 7 minutes in one or two processes. Together this is more than the "about 10 minutes" allowed for a pilot; the excess is package loading in the refusal and resume tests. Never more than 2 working processes at once.

## Make-ready pass, 2026-12-18

A critic marked SIM-028 not ready (code review cut off on its way to the repair; no script hashes, timing in `cells.csv`, warnings not captured; the drift-cell decision open; `verdict.R` did not accept `--out=`). This pass worked through the complete text of both reviews (taken from `C:/qtpR-sim/work/2026-12-18/defaults/wf-results.json` with a JSON parser) and made the test ready. Before any change, `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R` and `NOTES.md` were copied to `before-ready/` (there was no FREEZE file). All new check files are in `ready/`. The decision rule (band, guard, stages, units, control, V1-V4, null-cell sizes, N2) is unchanged. No rate of any run was read, except as recorded under "What was seen" below.

### Changes

| File | Change |
|---|---|
| `verdict.R` | `RULE$n1["drift"]` 200 -> 400 and `RULE$drift_err` FALSE -> TRUE: a drift cell of 400 programs for every path (168 cells, 146,400 stage-1 programs), the register's crossing. The coordinator's instruction on the critic's decision 18; the drift cells give power only and no verdict depends on them. |
| `verdict.R` | New constant `FULL_SEED = 20261211`. Before the rule, `check_identity()` stops (exit 1) unless every row of `cells.csv` (and of `cells-stage2.csv`) carries the md5 of the `run.R` and `verdict.R` that lie beside it, the full-run seed and one package fingerprint; the two files must have the same package fingerprint. The md5 columns are read as text (`read_cells()`). The output names both md5, the seed and the package fingerprint. |
| `verdict.R` | Accepts `--out=<folder>` as well as a bare folder or one or two csv files; anything else gives the usage. |
| `run.R` | Identity: the md5 of `run.R` (the file being run) and `verdict.R`, the package fingerprint, the base seed and `R.version.string` are part of every cell file's signature, of `run-state.rds` (`state$ident`) and are columns `run_md5`, `verdict_md5`, `package_md5`, `base_seed`, `r_version` of every row of `cells.csv` and `cells-stage2.csv`. A resume stops if any differs (message names the field); `--stage=2` checks every stage-1 cell file first; the stage-1 and stage-2 files of a cell must agree. `run.R` stops if its full-run seed is not `FULL_SEED` of `verdict.R`. |
| `run.R` | Timing (`cell_seconds`, `check_seconds`, `seconds` and their MC SEs) moved from `cells.csv` to `timing.csv` / `timing-stage2.csv`. `cells.csv` now has 144 columns. |
| `run.R` | Warnings: `suppressWarnings()` around `qtp_simulate_reviews()` and `qtp_reviews()` removed; `one_rep()` records every warning of a program (`withCallingHandlers`, muffled, no random number drawn) into the cell file; `warnings.csv` / `warnings-stage2.csv` hold one row per cell and kind (`issue`: the issue warning of `qtp_reviews()`, whose content is also in `flag_*`; `other`: verbatim); `manifest.txt` counts both and lists every distinct other message; `progress.log` shows other warnings per cell. |
| `run.R` | `qtp_decompose()` is skipped only for membership `rem100`; anywhere else an error is an error of the program (`n_error`, so V2 refuses the run). Before, `tryCatch(..., error = NULL)` hid it (code review, finding 4). In both pilots `dec_valid` was 0 exactly in the eight `rem100` cells and 1 elsewhere. |
| `run.R` | Each invocation is written to `run-state.rds` and `manifest.txt` before its first cell (status `running`, with the command line), `run-state.rds` is updated after every cell, a killed invocation is marked `interrupted` by the next; each cell file records cores, commit and tree; each invocation writes `sessionInfo-NN.txt` (and `sessionInfo.txt` as the latest); `manifest.txt` is written atomically and names `run.R` and `verdict.R` with their md5. Exit status 1 if any program failed. The first lines print the md5 and the cells of this invocation. The git message for a folder that is not a git working tree (the frozen copy) now says so. |
| `protocol.md` | Header (frozen copy, fingerprint, files), section 4 (168 cells, 400 programs per drift cell, 146,400 programs, power MC SE .020), section 6 (identity columns, timing and warnings files), section 7 (identity check before the rule, power for 84 paths, exit status 1, sizes), section 9 (power), section 10 (timing rule superseded, rung 0, commands with `--out=`, resuming, pilot, projection), "Changes after review" (drift row marked reversed), new last section "Make-ready pass, 2026-12-18". The edits are scripted in `ready/edit-protocol.py`. |
| fixtures | `ready/synthetic/make-and-run.R`: a copy of `repair/synthetic/make-and-run.R` adapted to 168 cells and the identity columns; case 17 uses a cell outside the design (185); case 18 is now the reduced design of the repair (40 cells missing); new cases 40-49 (other `run.R`, other `verdict.R`, pilot seed in a full file, no identity columns, stage-2 file from another script, other package in stage 2, two packages in stage 1, `--out=`, `--out=` not a folder, `--out=` with a second argument). `repair/synthetic/` is left as the record of the repair. |
| `crosscheck.R` | Not changed. |
| `FREEZE.txt` | New: a record of the md5 of `protocol.md` (8ebff93b7c935cb81f34851253a38cd8), `run.R` (bb391e0473d87a91589d3a96d9a83f9b), `verdict.R` (62f982c076446050f2f0ab9b55fcd2d3) and `crosscheck.R` (7ce5f44434c4b31acf8f4f4b5100e60f), the package fingerprint and the seeds. Not enforced by the scripts. |

### The complete code review, finding by finding

| # | Finding (severity) | State before this pass | Now |
|---|---|---|---|
| 1 | N_null rests on a pilot timing that does not replicate (major) | Dealt with by the repair: N1 = 2,200 from the rule; timing decided only the drift cells | Timing now decides nothing: the drift cells follow the register. |
| 2 | Nothing ties the output to the script that made it (major) | Not dealt with | Fixed (identity, above). |
| 3 | An interrupted invocation leaves no record (minor) | Not dealt with | Fixed: kill test, `ready/killtest/` (killed after 6 cells: `status: running`; the resume marks it `interrupted`, runs the other 34; all 40 equal `pilot-freeze/`). |
| 4 | `tryCatch` hides `qtp_decompose()` errors (minor) | Not dealt with | Fixed. |
| 5 | A missing p-value silently leaves the primary rate; V1/V2 do not check `stab_n`, `change_n` or drift rates (minor) | Dealt with by the repair (V2) | Unchanged; fixtures 26 and 27 pass. |
| 6 | `load_all()` with helpers and `export_all`; fingerprint without NAMESPACE (minor) | Dealt with by the repair | Unchanged. |
| 7 | No path reaches "as stated (k unknown)" (minor) | Dealt with by the repair (paths 75, 76) | Unchanged. |
| 8 | Timing columns make `cells.csv` irreproducible (minor) | Not dealt with | Fixed; shown below. |
| 9 | `--out` through a junction (note) | Dealt with by the repair (`canonical_path()` resolves the existing ancestor) | Unchanged; a junction was not tested in this pass. |
| 10 | State, csv and manifest not atomic; `sessionInfo.txt` overwritten; R version not in the signature (note) | Atomic writes by the repair | R version in the signature and identity; `sessionInfo-NN.txt` per invocation; manifest atomic. |
| 11 | First console line; exit status 0 after failed programs (note) | Not dealt with | Fixed. |

The statistical review (14 findings) was checked against the current files: its seven major findings are dealt with as section 2 says (control unit, two-stage rule, c > 0 sizes and text, identity units and V4, paths 75-76, `ferand` and `hkother`, design point B); of its minor findings that touch reproducibility, identity or the rule, the V3 extension and the order of instructions (finding 9) are in section 7. Left as limits or questions, as before: published-value errors above one SE (finding 6, part 4), a back-solve with mismatched per-study variances, in-press members, `commitment = "recomputed"` on incomplete lists, paper-level membership tables (critic).

### Checks (all with the present scripts, from the frozen copy, at most 2 cores)

- **Pilot** `pilot-freeze/`, `--repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`, 2 workers: stage 1 168 cells and stage 2 83 cells, 670 programs, 0 failed, 0 other warnings, issue warnings in 589 programs; 0.305 s per program; 18:39 to 18:43. Package fingerprint 40bf29354f6e570879d7b34a1ee43fe0 (the frozen copy has no git, so the commit is recorded as unknown). The test has no pinned package value and no freeze check of its own; nothing tripped.
- **Same numbers as the repair's pilot.** All 251 cell files of `pilot-freeze/` equal those of `pilot2/` in all 68 non-timing quantities (`ready/compare-cells.R`). So the changes did not change what a cell computes, and the frozen copy gives what the repository gave.
- **Byte reproducibility.** Cells 13 and 113 run alone on 1 core into `ready/repro-a/` and `ready/repro-b/`: their `cells.csv` rows (written by `run.R`'s own `cell_table()` and `write.csv()`) have the same md5 in both and in `pilot-freeze/` (2 workers): 8710cb7802cb1965e2cfd18476b65987. `warnings.csv` rows also identical; `timing.csv` rows differ, as they should (`ready/repro-csv.R`, `ready/repro-output.txt`).
- **Resume.** Rerunning both stages on `pilot-freeze/` ran 0 cells and left all six csv files byte-identical (`ready/pilot-freeze-rerun-console.txt`). A resume after an edit of `run.R` stopped with "Identity: run_md5 differ(s)" (`ready/smoke/`).
- **verdict.R refuses the pilot**, with `--out=` and with the bare folder: exit 1, "This file is not from a full run (mode = pilot)" (`ready/verdict-on-pilot-freeze.txt`).
- **Fixtures** `ready/synthetic/`: 49 of 49 cases pass (`results.txt`), with the present `verdict.R`.
- **Cross-check** of cell 13 against `pilot-freeze/` (3 programs): CROSS-CHECK PASSED (`ready/crosscheck-on-pilot-freeze.txt`).
- **Warnings probe** (`ready/warn-probe.R`, own seed 777028, 30 programs): with the old `suppressWarnings()` lifted, the only warnings are the issue warnings of `qtp_reviews()`.

**What was seen of results, for the record.** The stage-2 console line of the pilot (76 units undecided and 9 cells for V3 with 3 programs per cell, which says nothing), and the cross-check's print of cell 13's pilot rates over 3 programs. No full-run seed was used.

### Run time (projection for this test alone on 10 cores)

Stage 1: 146,400 programs. At the protocol's planning figure t = 0.590 s: 3.6 h expected (factor 1.5), 4.8 h cautious (factor 2). At the 0.305 s of `pilot-freeze/`: 1.9 and 2.5 h. Stage 2 unchanged: 5.6 min per extended cell with c = 0, 8.3 min with c > 0 (at 0.590 s); 0 to 9.6 h; 2.2 h for an illustrative 20 cells. Stage 1 plus that illustration: 5.8 h.

### Commands of the full run

```
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" C:/qtpR-sim/work/2026-12-11/defaults/SIM-028/run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-028/ --mode=full --cores=10
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" C:/qtpR-sim/work/2026-12-11/defaults/SIM-028/verdict.R --out=C:/qtpR-sim/out-sim3/SIM-028/
# only if verdict.R prints STAGE 2 REQUIRED (exit status 2):
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" C:/qtpR-sim/work/2026-12-11/defaults/SIM-028/run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-028/ --mode=full --stage=2 --cores=10
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" C:/qtpR-sim/work/2026-12-11/defaults/SIM-028/verdict.R --out=C:/qtpR-sim/out-sim3/SIM-028/
```

Exit status of `verdict.R`: 0 verdicts given; 2 stage 2 required; 3 CONTROL FAILED; 1 not a full run, not made by the present scripts and seed, a file missing, or NOT INTERPRETABLE.

### Proposed register amendment for SIM-028

No register text was proposed before this pass. Proposed text (operational rule as `verdict.R` applies it):

> SIM-028, operational rule (2026-12-18). The test perturbs the sheets written by `qtp_simulate_reviews()` and analyses them with `qtp_reviews()`, `qtp_progress(draws = 1000)` and `qtp_decompose()`. It has 84 paths: the register's crossing of published-value error c (0, .5, 1) by analysis (published values; tau dropped from each review with probability .5; tau dropped from every review; fixed-effect pool with tau blank) by membership (full; 10% or 25% of members removed; 10% or 25% of earlier samples added), 16 added paths with c = 0 (a mixed fixed and random sheet; a DL SE entered as "other"; a Hartung-Knapp SE entered as "other"; a bare-bones mean entered as random-effects; 75% and 100% of members removed; a blank k with and without members), and 8 paths at a second design point (tau = .30, three samples per paper, paper correlation .5). Every path has a null cell (no drift) and a drift cell (drift -.01 a year, 400 programs, power only). A null cell has 2,200 programs when c = 0 and 400 when c > 0. Two rates decide: the share of successive review pairs with `p_stable_crps` below .05 and the share with `change_p` below .05, each pooled over the two pairs, with a Monte Carlo SE clustered by program. Paths that are the same procedure by algebra are judged as one unit on their pooled programs: a blank tau with every member listed is the published branch (paths 1, 6 and 11; 21, 26 and 31; 41, 46 and 51), and paths 68 and 75 are one analysis. At the first stage a rate is fit if it lies inside [.025, .075] by at least three edge SEs, a limit if it lies outside by more than three edge SEs, and undecided otherwise; an edge SE is the binomial SE at .025 or .075 multiplied by the unit's clustering design effect. A unit is a limit if either rate is a limit, fit for use if both are fit, and undecided otherwise. The null cells of an undecided unit are extended to 6,000 programs with the next replications of their own random-number streams; the rates of all 6,000 programs then decide: inside [.025, .075] is fit for use, outside is a limit, and a rate within three edge SEs of an edge is flagged "near edge". Every path ends as fit for use or as a limit, liberal or conservative, and a limit is documented in either direction. The unit of path 1, the generator's own sheets, is the control: if it is a limit, no verdict is interpretable and this entry is not changed. A run is not interpretable if a cell is missing or duplicated, a program failed, a truth, manipulation or row check fails, an algebraic identity fails by more than 1e-6, or the mean published estimate of a null cell is more than four Monte Carlo SEs from the truth both before and after the cell is extended. In every outcome the help page of `qtp_simulate_reviews()` says that its sheets are idealized and that the analysis component is about 0 for that reason. A verdict holds for the levels as constructed and is cited with its design point.
>
> Departures from the register's wording: null cells with c = 0 have 2,200 programs instead of 400; a second stage of 6,000 programs per cell settles rates within three Monte Carlo SEs of an edge, on which the register is silent; both rates must lie in the band; the register's factors "drop tau" and "fixed-effect model" form one analysis factor with four levels; 16 added paths and 8 paths at a second design point are judged by the same rule and reported apart; paths that are the same procedure share one verdict; the control and the "near edge" flag are added; "document the limit" is read as covering conservative as well as liberal rates; `qtp_progress()` uses 1,000 null draws instead of the default 2,000; the sheets are perturbed outside the package instead of through new generator arguments. Not covered: corrected or metric-discrepant reviews, published values off by more than one SE, members published after the cutoff year, paper-level membership tables, and a back-solve whose per-study variances differ from the samples sheet. The drift cells follow the register: 400 programs for every path.

### Open for the maintainer (unchanged by this pass)

The questions of section 8, items 3 to 9, still stand: the budget of stage 2 (0 to 9.6 h) and N2 = 6,000; stage 2 decides by the point estimate, unlike SIM-012; the conditions not covered (critic's decision 20); design point B; the register line reference.

**Compute used by this pass.** About 14 minutes of R time in one or two processes: the pilot (3.6 min on 2 workers), the fixtures (two runs of about 2.3 min each, one process), the smoke, kill, single-cell and resume runs, the cross-check, the probe. Never more than 2 working processes.
