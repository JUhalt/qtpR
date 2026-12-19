# CHB-016. Notes

Test of the `tau_sensitivity` and `tau_hindsight` triggers of `qtp_check()`. These notes record the order of events, what the repair after the two reviews changed and why, each review finding with what was done about it, the ambiguities resolved, the deviations from the register's proposed test, the checks made, the run time, and what the maintainer must decide.

No full run has been made. No result exists. The two pilots exercised and timed the code only.

## 1. Order of events

**2026-12-11 (first designer, interrupted by an outage after about half an hour).**

- 19:24 to 19:49: exploration and design scripts (`dev/explore1.R`, `explore2.R`, `design_calc.R`, `design_values.R`, `time_reg.R`). They read the package and the bundled sheet and compute layout facts, analytic design values and single-program timings.
- 19:45:44: `run.R` saved (`interrupted/run.R`), with the cell table, the sizes 4,000 and 6,000, cell 3 as a deciding cell and both percentile levels.
- 19:46:36 to 19:48:19: a development test of cells 2, 3, 8 and 14 with the **pilot** base seed (20 to 40 programs per cell; `interrupted/dev/test1`).
- 19:51:59: `protocol.md` saved (`interrupted/protocol.md`). The band, the 3 and 4 MC SE multipliers and STAY / MOVE appear only there. No `verdict.R`, no `NOTES.md`, no `pilot/`.
- So the first protocol was saved 3.5 minutes after a development test. What the first designer looked at in that test cannot be established. The only inspection script in the folder (`dev/inspect_invariants.R`) prints code invariants and which severities occurred, not rates or percentiles. Twenty to forty programs cannot locate a false-warning rate or a 95th percentile. The numbers in the decision rule (.05, [.025, .075], 3 and 4 MC SEs, the 95th and 98.33rd percentiles) come from the register and from the earlier validation study.

**2026-12-18, continuation (second designer).**

1. Copied the folder as found to `interrupted/` (never changed afterwards).
2. Read the protocol, `run.R`, the package code they rest on, the register and the earlier study's conventions. Changed the rule in two places (missed flips no longer swap the sign rule; stricter validity), wrote `verdict.R`, `crosscheck.R` and the notes, and ran the first pilot (`pilot/`).

**2026-12-18, two independent reviews** (`review-stats/`, `review-code/`). The statistical reviewer ran a mini-run of 6,800 programs with a seed of its own and looked at null rates and percentiles; the review discloses this.

**2026-12-18, repair (these notes).**

1. Copied `protocol.md`, `run.R`, `verdict.R`, `NOTES.md` and `crosscheck.R` to `before-repair/` before changing anything.
2. Checked every finding (section 2). Read the reviewers' scripts. From the reviewer's stored mini-run I computed only calibration means (mean z² and coverage of oracle, fit and PM) and the exclusion rate of the fit's interval, to verify two structural claims (`dev2/verify_s1_s8.R`). I did not compute or read any rate, percentile or threshold from it myself. I did read the review, which quotes such numbers.
3. Rewrote the aggregation, the provenance code and the main function of `run.R`; added two per-program quantities to `one_program()`; rewrote `verdict.R`; extended `crosscheck.R`. **The rule was final in code before the second pilot:** `run.R` was last saved at 16:54 and `verdict.R` at 17:08; the pilot started at 17:13:38.
4. Ran the second pilot (`pilot2/`) and the tests of section 5. Neither `run.R` nor `verdict.R` nor `crosscheck.R` was changed afterwards; `run.R` has the md5 that `pilot2/manifest.txt` records.
5. Wrote the new text of the protocol (sections 3.1 and 5 to 11) and these notes **after** the pilot, from the code as it stood. The text describes the rule that `verdict.R` already applied; the only pilot numbers in it are the run times of section 10. One descriptive number of section 3.2 was corrected from the invariants printout (the rows with skill lie in 32 relations).

**The repository moved during the repair.** At the start the head was e0c31f2 (`fix/usable-valid-core`). At 14:12 that branch was merged (89740c6), and at 16:54 a commit 5ae7789 was made on a branch `label-audit` (two new files under `data-raw/` and `tools/`). `R/`, `DESCRIPTION`, `NAMESPACE` and `inst/extdata/tpb.csv` are identical in all three (the hash check of `run.R` passed on 5ae7789; `git diff --stat e0c31f2 5ae7789` lists only the two new files). The pilot's manifest therefore names 5ae7789. The local branch `main` is older (58264cc, version 0.0.1.9004) and is not the package of this protocol.

## 2. The review findings, one by one

"Checked" says how I verified the finding myself. Nothing was taken on trust.

### 2.1 Statistical review

| # | Finding | Checked | Done |
|---|---|---|---|
| S1 (major) | A correct model is not a null for what `tau_sensitivity` reports: with unequal SEs the DL fit is itself miscalibrated and PM is not. | Confirmed. In the reviewer's stored programs the fit's mean z² is 1.11 (cell 1), 1.17 (cell 10) and 1.82 (cell 11) against 1.00 for the oracle and .98 to 1.03 for PM (`dev2/verify_s1_s8.R`). It also follows from the estimator: DL is unbiased but noisy when one row dominates the weights, and z² is convex in the estimate. | (1) The ruling is the maintainer's; it is question 1 of section 8, stated in protocol section 9, and `verdict.R` prints the branch under both answers (readings A and B). (2) `verdict.R` prints mean z² and coverage of oracle, fit and the rescored model, the paired fit-minus-oracle z², and the mean signed change in coverage beside the rates of CS, R95 and RB in every null cell. (3) Step 5 and section 8 are reworded as the reviewer asked. |
| S2 (major) | The null cells that test whether the thresholds carry over could not stop adoption; the statistics are not pivotal; SE_pd is not a standard error of the change. | Correct by construction: step 5 only "listed a limitation", and thresholds that are percentiles in three layouts have no stated rate in a fourth. | Transfer cells 4-7, 10, 11 are now part of the criterion; new outcome "UNRESOLVED (layout-dependent)". Secondary rules S (scaled coverage) and G (paired SEs clustered by relation) are computed and printed; they need no new programs. `verdict.R` prints which cell set each threshold. The dependence on S1 is handled by reading B. |
| S3 (major) | Asymmetric acceptance: CS judged by a two-sided band, R95 and RB by "at most .075". | Correct: it was in protocol section 7 (steps 2 and 3) and in `verdict.R`. | One criterion: every rule holds at a rate of at most .075; below .025 is printed as conservative for every rule. The reason for the upper edge is in protocol section 7. This is a choice between the reviewer's two options, and it can decide the verdict (section 8, question 3). |
| S4 (major) | R95 is judged on the whole check, where three 5% triggers give about 10%, so the R95 branch is reached only by luck; companion entries read the percentile per threshold. | The structural part is arithmetic (a union of three events of probability .05 has probability .05 only if they coincide). | The protocol now says that R95 is expected to fail and that RB is a registered rule. The whole-check reading stays binding, because CHB-016's own text says "per-program false-warning rate". The per-trigger reading is printed as reading C. The ruling is question 2 of section 8. |
| S5 (minor) | The MC SE of the R95 and RB rates ignored the noise of the thresholds. | Correct: `rate()` was the binomial SE on the evaluation half. | A joint bootstrap (calibration and evaluation programs resampled, thresholds recomputed) gives `_mcsej`; the "not separated" mark uses it. I kept 3 MC SEs, not the reviewer's 2 (see 2.3). |
| S6 (minor) | The literal power criterion may be met by no program in the deciding cells. | Plausible from the design (a fixed share of one half); not checked on numbers. | Added the top-decile comparison in every null cell. The literal criterion is kept. |
| S7 (minor) | The run does not apply the registered tests of CHA-062 and CHA-063. | Confirmed in `tools/decision-register.csv`: CHA-062 names k 3-30, τ 0-.3, 1-10 rows per source; CHA-063's rule is "check that 1 lies at or above its 95th percentile". | The sentence is dropped. `verdict.R` prints CHA-063's own criterion per deciding cell and check (95th percentile of |change|/SE_fit over all programs, against 1). |
| S8 (minor) | The CR2 interval of the sign rule is not a 95% interval under the simulated null; the protocol said the rows are independent and that CR2 "only reflects the cluster sizes". | Confirmed: in the reviewer's stored programs of cell 3 (expected `skill_crps` exactly 0) the fit's interval excludes 0 in .12 (crps) and .14 (log). The cause is in the design: the rows of a relation share δ and the reference pool; clustering is by source. | Sections 3.1 and 9 corrected. The exclusion rate is in `cells.csv` (`excl0_*_fit`) and printed for cells 3, 6, 7. Section 5 says that RB bounds only the magnitude triggers. The SE ratio is reported in section 8 below as a package observation. |
| S9 (minor) | Generator choices decide single thresholds; the proposed defaults (rounded, merged) were not evaluated; small programs are not covered. | Correct as a description of the design. | The proposed defaults are now rules M95 and MB with their own rates. R95 and RB without each deciding cell in turn are computed (thresholds and rates). Section 9 names the uncovered small programs and the generator choices. The optional TPB cell with DL-based truth was not added (2.3). |
| note | Order of events of the first draft. | Timestamps verified on the files. | Added to section 1. |
| note | The reviewer's mini-run looked at rates. | | Disclosed in the protocol's header and in section 8 below. |

### 2.2 Code review

The text of the code review that reached me was cut off inside its seventh finding ("run.R touches more of the repository than its header says", at "evidence: Lines 640-642"). Findings after that point, if there were any, are not answered here. I read the reviewer's working folder (`review-code/`) to see what else had been tested: failure paths (`failtest/`), resume tests and verdict fixtures. Section 5 repeats those tests on the repaired code.

| # | Finding | Checked | Done |
|---|---|---|---|
| C1 (major) | The change in coverage was carried as a difference of two means; the same number of rows appeared as two doubles, and the R95 / RB coverage trigger depended on rounding noise. | Confirmed: `142/148 - 140/148` and `141/148 - 139/148` differ in the last bits (`dev2/env_check.R`). | Rows changed are stored as whole numbers (`drows_*`), divided once, and compared in whole numbers (d × n* > k* × n). The threshold is written as rows and scored rows. Ratio thresholds are cut to 12 significant digits before use, so the stored number is the applied number. After the pilot, the thresholds read back from `cells.csv` reproduce every count of firing programs (560 counts, 0 differ; `dev2/reapply_check.R`). |
| C2 (major) | Provenance was recorded per invocation at its end; a resumed run could mix code versions; a no-op invocation rewrote the manifest. | Confirmed in `pilot/manifest.txt` ("cells run in this invocation: 2,15") against the notes ("thirteen cells were computed by the first invocation"). | A fingerprint is computed at the start and stored in every part and cell; another fingerprint stops the run and names the file. The manifest is appended to, with a per-cell table at the end. A no-op invocation changes no result file. The source hash is in the protocol and in `run.R`. The workers report the md5 of the script they sourced. |
| C3 (minor) | Timing columns made `cells.csv` irreproducible. | Correct. | Timing is in `timing.csv`. The md5 of `cells.csv` is in the manifest and printed by `verdict.R`. Two runs gave byte-identical files (section 5). |
| C4 (minor) | An unreadable part or cell file stopped every rerun without naming the file. | Reproduced with a zero-length part. | An unreadable part is logged, deleted and recomputed. An unreadable cell file stops with its name. |
| C5 (minor) | Step 0 of `verdict.R` was weaker than the protocol: design columns, denominators, unexpected warnings, an NA role. | Reviewer's four fixtures rebuilt. | All four fixed (fixtures M, N, I, O in `dev2/verdict_test`). Unexpected warnings are printed per cell and are, by protocol section 7, not a validity condition. |
| C6 (minor) | Same as S5. | | Joint bootstrap; both SEs are printed with their names. |
| C7 (minor) | (a) `dir.create` ran before the test that `--out` is outside the repository; (b) `git status` may rewrite `.git/index`; (c) `load_all()` sources the test helpers and attaches testthat. | (a) and (c) read in the code; (b) is git's documented behaviour. | (a) The path is resolved and tested before anything is created (unit test, nothing created in the repository). (b) `git --no-optional-locks`. (c) `load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)`; the header and protocol section 10 list everything that is read. |

### 2.3 Not done, and why

- **The maintainer's rulings (S1, S4).** I cannot obtain them. Both answers to each are pre-specified and printed; the binding reading follows the register's own words.
- **"2 joint SEs" for "not separated" (S5).** The protocol's convention is 3 MC SEs (from the earlier study). Using the joint SE with the existing multiplier makes the mark wider than before, and adds no new number to the rule.
- **A secondary TPB cell with DL-based truth (S9, marked optional by the reviewer).** It would add 2,000 TPB programs (about 1.7 core-hours) and one more design choice (which truth). The rules without cell 1 show how much the TPB cell decides; section 9 names the limit.
- **Unexpected warnings as a validity condition (C5c).** The reviewer offered two options. One warning in 34,600 programs would otherwise void the run although every program's numbers are still tied to the package's own table. They are printed per cell with their first message.
- **Findings of the code review after the cut** (2.2).

## 3. Ambiguities resolved

1. **"The s3 regular design."** It exists: design B of the register's scratch script `C:/qtpR-sim/work/2026-12-11/warrant/work/chb/s3_null.R` (9 relations, k 4 to 50, SE ~ U(.02, .08) under `set.seed(1)`, mu .30, tau .10). Rebuilt exactly; `run.R` checks the sum of the 148 SEs at start-up.
2. **Commitments in the regular design.** The scratch design has none. Two correctly specified models are used: F (the first row is the founding row, as in TPB) and X (external commitments whose expected skill is exactly 0, the least favourable case for a sign trigger). Both are deciding cells, so the regular design must pass twice.
3. **"Per-program false-warning rate."** Read as the rate of one check as a whole (all its triggers), separately for `tau_sensitivity` and `tau_hindsight`, because they are separate findings with separate advice. The rate at which either warns is reported.
4. **"Set thresholds at the 95th percentile, so that the per-program false-warning rate is .05."** Three triggers each at its 95th percentile give a whole-check rate between .05 and .15. R95 takes the first half of the sentence literally and is expected to fail the second. RB (98.33rd percentiles, a Bonferroni split) is the registered rule that aims at the second half. *After review:* the per-trigger reading is printed as reading C.
5. **When do the current thresholds stay?** The register only says "set". They stay if the whole-check rate, with the register's sign rule in place (CS), is at most .075 in every deciding and transfer cell. *After review:* one-sided, as for R95 and RB (before: inside [.025, .075] in the deciding cells).
6. **Designs that disagree.** The threshold is the largest percentile over the deciding cells, so each trigger's rate is at most .05 in every deciding design.
7. **"SE_CR2(paired difference)."** `chk_cr2()` on the per-row differences (rescored minus fit) over the rows with skill, clustered by source. |change in coverage| stays absolute, as the register writes it; its scaled form is the secondary rule S.
8. **"The CR2 interval."** The 95% interval with the Satterthwaite df that `chk_cr2()` returns (the default `level` of `qtp_check()`).
9. **"Programs whose true tau differs from the DL estimate by 50% or more."** Three views, all reported: (a) literally, within null cells, programs in which at least half of the scored rows have a fit tau 50% or more from the truth; (b) the same without the fixed share (top decile); (c) designed contaminations in which the expected DL tau is 50% or more off while the population tau is known. Power does not enter the branch, because the register sets no power requirement.
10. **Monte Carlo error.** As in the earlier study: the point estimate decides; the MC SE is printed; within 3 MC SEs of .075 is "not separated"; power differences need 3 MC SEs; validity needs 4 MC SEs. *After review:* the joint MC SE for calibrated rules.
11. **A sign change with both intervals excluding 0.** The register's wording does not fire on it. Kept as written; counted ("missed flips").
12. **Which correct-model cells count for "false warning".** *After review.* Deciding cells 1-3 and transfer cells 4-7, 10, 11 (relation mode). The prequential cells 8 and 9 are reported.

## 4. Deviations from the register's proposed test

1. **Programs.** 4,000 (TPB) and 6,000 (each regular deciding cell) instead of 1,000, so that thresholds come from one half and are judged on the other, with 2,000 or more programs per half.
2. **Three deciding cells**, not two designs (ambiguity 2).
3. **A STAY branch and RB** (ambiguities 4 and 5). The register's literal recalibration is the branch "MOVE to R95".
4. **Thresholds judged out of sample**, pooled by the maximum (ambiguity 6).
5. **Transfer cells** that the register does not name: τ .05 and .20, and the two layouts with precise rows. *After review they are part of the criterion* (before: reported only). This makes adoption harder, never easier.
6. **The upper edge only.** *After review.* Every rule is judged by "at most .075", not by the two-sided band of the earlier study. The reason is in protocol section 7.
7. **Power** on designed contaminations and on the top decile, in addition to the literal criterion (ambiguity 9). The cell with c = 2 is a boundary case (expected DL tau 45% to 58% too large).
8. **TPB truth.** PM tau and random-effects mean of all evidence rows per relation (33 relations with two or more rows). The scratch script uses the scored rows only (19 relations; median absolute difference in tau .006, largest .127).
9. **Secondary rules** (M, S, G, and R95 / RB without one deciding cell) that the register does not name. Reported only.
10. **Run time.** Nothing was cut; the projection is inside 4 hours.

## 5. Checks made after the repair (code and design; no result was used)

| Check | Script or file | Outcome |
|---|---|---|
| `one_program()` after the repair against the first pilot (same seeds, cells 1, 2, 3, 8) | `dev2/dev_one_program.R` | all 51 shared columns identical (difference 0); new columns: rows changed are whole numbers, relation-clustered SEs finite |
| The output-folder guard, without creating anything | `dev2/smoke/unit_guard.R` | paths inside the repository are refused in every spelling tried; nothing was created |
| The source hash | `dev2/code_hash.R`, `unit_guard.R` | equals the value in the protocol |
| Second pilot: 246 programs, 2 cores | `pilot2/`, `dev2/pilot2_run1.stdout.txt` | 0 failed, 0 unexpected warnings; package table reproduced (largest difference 0); recomputed current rule equals the package's severity in every program; row counts as in the protocol (`dev2/invariants.R`) |
| Rerun skips finished cells | `dev2/pilot2_run2_rerun.stdout.txt`, `pilot2_md5_*.txt` | "nothing to do"; every output file has the same md5 before and after |
| One cell alone reproduces (cells 2 and 15, 1 core, fresh folder) | `dev2/repro2/`, `repro2_compare.R` | per-program numbers, seeds, severities and example data identical; fingerprint equal |
| `cells.csv` is reproducible | `dev2/repro2/` | with the other 13 cell files copied in and aggregated: byte-identical to `pilot2/cells.csv` (md5 31ac5929...) |
| Thresholds read from `cells.csv` reproduce the firings | `dev2/reapply_check.R` | 560 counts of firing programs, 0 differ; whole-row comparison and stored share agree in every program |
| Independent cross-check of cells 2 and 3 (no package, no `run.R`), now with rows changed and relation-clustered SEs | `crosscheck.R` | 25 per-program statistics agree to 8e-12; 0 disagreements with the package's verdict in 60 programs; 26 cell numbers agree to 7e-10 |
| A zero-length part file; a stray temporary file | `dev2/smoke/t3.txt` | logged, deleted, recomputed; numbers identical to the uninterrupted run |
| A cell file of another fingerprint; an unreadable cell file; the other mode into a pilot folder | `dev2/smoke/t4.txt`, `t5.txt`, `t6.txt` | each stops and names the file or the mode |
| `verdict.R` refuses pilot output and a synthetic fixture | | exit status 2, clear message |
| Every branch of `verdict.R` on synthetic fixtures built from the `pilot2` column layout | `dev2/verdict_test/` | STAY (A, I); MOVE to R95 (B, F); MOVE to RB (C pm, G, H); UNRESOLVED (C loo); UNRESOLVED (layout-dependent) (D pm); split (E); readings B, C, D differ from A where they should (C, D, G); "not separated" note (H); INVALID for seven kinds of defect (K to Q), exit 3 |
| The aggregation at full size (stand-in data) | `dev2/dev_aggregate.R --big` | 73 s; two aggregations identical |
| Run-time classes of both pilots | `dev2/timing_classes.R` | the numbers of section 6 |

Earlier checks that still hold, because the generators, the seeds and the scoring are unchanged: the design values, the layout facts, the null check of the generator (`dev/null_check.R`), the CR2 closed form (`dev/cr2_check.R`).

**The synthetic fixtures** (`dev2/verdict_test/SYNTHETIC_*.csv`) carry `mode = full` so that the verdict code can run. Every metric in them is made up. They have a column `synthetic`, and `verdict.R` refuses them unless `--test-fixture` is given, in which case it marks its output as not a result.

**What was seen of pilot results.** From `pilot2` I looked at: the log, the manifest, `timing.csv`, `failures.csv` (empty), the invariants printout (counts, row numbers, the form of the columns), the agreement counts of the re-application and of the cross-check, and md5 sums. I did not open `pilot2/cells.csv` to read a rate, percentile or threshold. The fixtures of `dev2/verdict_test` take only the column layout from it and overwrite every metric and threshold with made-up values. `run.R` and `verdict.R` were not changed after the pilot; the protocol text was (section 1, step 5).

**What was known of other results when the rule was amended.** The statistical review quotes rates and percentiles of its mini-run, and I read it. The amendments are argued from the form of the rule. Still, the reader should know which of them can decide the verdict: the one-sided criterion (S3) and the transfer cells, above all cells 10 and 11 (S2 with S1). By the reviewer's quoted numbers, reading A is likely to end in UNRESOLVED (layout-dependent) for both checks and reading B in MOVE to RB. I chose A as binding because it is the register's wording and the reviewer's recommendation, not because of where it leads; the choice between A and B is the maintainer's (section 8).

## 6. Run time

- First pilot (before the repair), 2 workers, other jobs running: 246 programs, 287 s summed over programs. Per program: regular with relation tau 0.79 s; regular prequential 1.72; TPB with relation tau 3.8; TPB prequential 3.9.
- Second pilot (after the repair), 2 workers: 246 programs, 208 s summed over programs, 120 s wall summed over cells, about 3 minutes in all. Per program: 0.47, 1.65, 3.1 and 3.7 s. Start-up about 25 s; the final tables 39 s at pilot size.
- Full run: 34,600 programs. 9.4 core-hours at the second pilot's means, 12.8 at the first pilot's: **about 1.0 to 1.3 hours on 10 cores**; 2.2 hours if every class ran at its slowest pilot cell. Ten workers on a 12-thread machine that others are using will be slower per program than two; I would allow 2 to 2.5 hours. The final tables take 73 s at full size.
- Compute used by the repair: about 4.5 minutes of simulated programs (second pilot 208 s, the two-cell reproduction 35 s, smoke tests and development checks about 30 s), on at most 2 cores.

## 7. How to run

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10
Rscript verdict.R --out=<out>
Rscript crosscheck.R --out=<out> --mode=full --max=200     (optional: recheck the first 200 programs of cells 2 and 3)
Rscript dev2/reapply_check.R <out>                         (optional: thresholds of cells.csv against the cell files)
```

- `<repo>` is the package source with the hash of protocol section 10 (the working tree at commits e0c31f2 to 5ae7789). `run.R` stops if the source or `inst/extdata/tpb.csv` differs.
- `<out>` is a new folder outside the repository.
- An interrupted run is resumed by the same command. Extra options: `--cells=1,2,...` (only these cells) and `--keep-data=K` (store the data of the first K programs per cell; default 3).
- **Do not edit `run.R` between the start and the end of a run.** A resumed run with another `run.R` stops by design.
- Outputs: `cells/cell_XX.rds` (per-program numbers), `cells.csv`, `timing.csv`, `manifest.txt`, `sessionInfo.txt`, `failures.csv`, `truth_tpb.csv`, `run_log.txt`, `MODE.txt`.
- `cells.csv` columns: design columns; counts (`n_*`, `*_n`, `*_missed_flip_*`); the analytic expectations; pooled thresholds `thr_<rule>_<statistic>_<check>` with the cell that set each (`_cell_`) and, for coverage, rows and scored rows (`_rows_`, `_n_`); and the metrics, each with `_mcse` (calibrated rules also `_mcsej`). Suffix `_pm` is `tau_sensitivity`, `_loo` is `tau_hindsight`. Rules: `cur`, `cs`, `r95`, `rB`; secondary `m95`, `mB`, `s95`, `sB`, `g95`, `gB`, `x1_95` ... `x3_B`.

## 8. For the maintainer to decide

**Before the full run.**

1. **Is a `tau_sensitivity` warning false when the DL fit is itself miscalibrated under the correct model and PM is closer to the truth?** If yes (the register's wording): reading A, transfer cells 4-7, 10, 11. If no: reading B, transfer cells 4-7. `verdict.R` prints both, so the run need not wait; but the answer should be written into the register entry with its date before the results are read.
2. **Which half of the register's sentence binds: "thresholds at the 95th percentile" (each trigger, reading C) or "per-program false-warning rate .05" (the whole check, reading A)?** Same handling.
3. **Confirm the one-sided criterion** ("at most .075" for every rule). The alternative is the two-sided band for every rule; then a rule that is conservative in one design is not adopted and the check ends UNRESOLVED.
4. **Go-ahead for the full run** (about 1 to 2.5 hours on 10 cores), from a working tree whose package source has the hash of protocol section 10.
5. **The TPB sheet may change.** Commit 5ae7789 ("Audit the relation labels of the TPB sheet against the papers; propose merges") suggests that `inst/extdata/tpb.csv` will change. This protocol is written for the present sheet (131 relations, 324 scored rows; md5 in section 3.2), and `run.R` stops on any other. Either run before the sheet changes, or amend section 3.2 and the row counts first.

**After the run, depending on the outcome.**

6. **Cell 3 as a deciding cell.** External commitments with zero expected skill are a correct model and the hardest case for a sign rule, but the bundled sheet has no such commitment. The rules "without cell 3" show what it contributes.
7. **What a "false warning" of `tau_hindsight` is.** Under a correct model with few rows per relation, a row always informs its own tau. If the maintainer wants the check to fire on small-sample hindsight, a calibration to .05 is the wrong target for it.
8. **After MOVE:** one set of thresholds or separate entries for `tau_hindsight`. The proposed defaults (rounded up, one skill threshold) have their own rates in the run.
9. **After UNRESOLVED:** whether to test rule S or G, or the paired cluster bootstrap of CHA-062, in a new pre-specified test.
10. **Missed flips.** If any occur, whether to use the inclusive wording. Outside the register's rule.
11. **The register's text for CHB-016** says the check is clustered "by source or paper". Both checks are skipped for `qtp_reviews()` fits (R/check.R, lines 1742-1744), so only "by source" applies.

**Observations about the package, outside this test.**

12. The CR2 SE of the mean skill is clustered by source, but the skill scores of the rows of one relation share the commitment and the reference pool. Under the simulated model the fit's "95%" interval of the mean skill therefore excludes 0 more often than 5% where the expected skill is 0. The run will give the rate (`excl0_crps_fit`, `excl0_log_fit`, cells 3, 6, 7). This concerns the dependence check and every use of that interval, not only CHB-016.
13. `qtp()` takes about 2.3 s on the bundled TPB sheet (494 rows).

## 9. Make-ready pass, 2026-12-18

Before any change, `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R` and `NOTES.md` were copied to `before-ready/` (md5 of the scripts there: run.R c7b4a254dd5d9f18323f06f28ad16b2a, verdict.R 1a2a60938cd95a4f12e1063fed9e920a, protocol.md 9e5ebf5725537783402a0f674303ea54, crosscheck.R 01e0f1ab46551b0f9523a7d50076e9a0). The test has no FREEZE file. No design choice, threshold, deciding cell or step of the one-sided rule was changed.

**The full reviews against the repair.** Both reviews were read in full from `wf-results.json` (the repair had received the code review cut off inside its finding 7). Every blocker and major finding of both reviews, and every minor one about reproducibility, identity checks or the decision rule, was checked against the current files. Findings after the cut: code finding 8 (the freeze of the rule could not be checked: no md5 of `protocol.md` or `verdict.R` recorded, `verdict.R` printed neither its own md5 nor tied itself to `run.R`) was not dealt with and is fixed below; note 9 (manifest without command line, machine and part size) is fixed below; notes 10 and 11 need no change (a rerun after a code fix is forced into a new folder by the fingerprint). The critic's point that `verdict.R` checked no package fingerprint is fixed below.

**Changes.**

1. `run.R` (md5 now 36f78def8763f81385b7d5f18bbbc2b8): `cells.csv` ends with five provenance columns, `run_md5`, `base_seed`, `code_hash`, `tpb_md5`, `fingerprint`. Each manifest block records the md5 of `protocol.md`, `verdict.R` and `crosscheck.R` beside the script at the start of the invocation, the command line, the machine (system, physical and logical cores) and the part size, and says that `sessionInfo.txt` describes the master only. Nothing else changed: the per-program numbers and all 744 earlier columns of `cells.csv` are identical to `pilot2` (checked column by column).
2. `verdict.R` (md5 now 974a5bbfeb676e8b3a727b8f0130558f):
   - pins the md5 of the present `run.R` (36f78def...), the full-run base seed 1601601, the source hash 3d5437feb034eb179f6e151854a8afdc and the md5 of `tpb.csv` 712943f1407979d6cf5dc97d5f955787, and refuses (exit 2) a `cells.csv` that lacks the provenance columns or differs from them; when `manifest.txt` lies beside `cells.csv`, it also refuses if any invocation names another `run.R` md5 or if the recorded `cells.csv` md5 is not the file's;
   - prints its own md5 and that of `protocol.md`;
   - adds the **two-sided reading** of the band (maintainer decision 12 of the critic): for each deciding and transfer cell and each of CS, R95 and RB, the position of the rate against [.025, .075] (below / inside / above, point estimate) and the 3-MC-SE mark against each edge (joint MC SE for R95 and RB); and the outcome under the same branch logic for readings A to D, printed as "two-sided reading: ..." beside each check's verdict. It does not replace or alter the verdict (checked: every line of the 16 earlier fixture outputs is unchanged apart from the header lines);
   - writes a record file, `verdict.csv` beside `cells.csv` (for a fixture `<name>_verdict.csv`; `--record=` overrides), with provenance, validity (and the failures if INVALID), the one-sided and two-sided branch of each check under readings A to D as separate fields, and per check, rule and cell the rate, MC SE, one-sided status and mark, two-sided position and mark. No record is written when the input is refused.
3. `protocol.md` (md5 now 580d5d7a5147a8fc73fd9bc3e832fcac): section 7 gains "Two readings of the band", which states both readings and that the maintainer rules before the run which binds (without a ruling the one-sided reading, as written, binds); "Every outcome" names the two-sided branch; section 10 describes the provenance columns, the pins and the record file; section 11 items 17 and 18.
4. `crosscheck.R`: unchanged (md5 01e0f1ab46551b0f9523a7d50076e9a0).

**Checks.**

- Pilot from the frozen copy, `run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=.../CHB-016/pilot-freeze --mode=pilot --cores=2`: exit 0; source hash 3d5437feb034eb179f6e151854a8afdc "equal to the protocol's"; tpb.csv md5 712943f1407979d6cf5dc97d5f955787; 246 programs, 0 failed, 0 unexpected warnings; 144 s summed over programs; `cells.csv` md5 5c3e2708f8a6aa8fe841b76e65e78642. The git lines read "not available" / "unknown" because the frozen copy has no `.git`. A first pilot with the same `run.R`, started before the last edits of `verdict.R` and `protocol.md`, is kept as `pilot-freeze-superseded/` (its manifest records the older md5 of those two files); its `cells.csv` is byte-identical.
- `verdict.R --out=pilot-freeze`: refused, "this is PILOT output", exit 2.
- `crosscheck.R` on `pilot-freeze` (cells 2 and 3): passed, per-program statistics agree to 1.4e-12 (`dev3/crosscheck_pilot-freeze.txt`). `dev2/reapply_check.R`: 560 counts, 0 differ (`dev3/reapply_check_pilot-freeze.txt`).
- Fixtures, `dev3/verdict_test/` (made-up numbers; `make_cases.R`, `run_cases.sh`, `run_cases.log`): the 16 fixtures of `dev2` rebuilt on the new column layout give the same branches and the same lines as before; new fixtures R (one-sided MOVE to RB, two-sided UNRESOLVED), S (one-sided STAY, two-sided MOVE to R95; marks "not separated from .025" and "from .075"), T (one-sided MOVE to RB, two-sided UNRESOLVED (layout-dependent)), U (reading C differs between the two readings); refusals with exit 2 and no record for another `run.R` md5 (V), the pilot seed (W), another source hash (Y), no `run_md5` column (Z, and the old `dev2` fixtures), a run folder whose `cells.csv` changed after the manifest was written; a consistent run folder with a manifest (verdict and record written); a fixture without `--test-fixture`; the pilot.

**Still open (for the maintainer, before the run).** The rulings of section 8, items 1 to 3; item 3 (one-sided or two-sided band) can now be read off the verdict under both answers, but it must be ruled on the wording before results are read. Also: under reading B the TPB cell, where the fit is also miscalibrated, stays a deciding cell (the statistical review asked that this be decided before the run). The register entry below is not yet entered in the repository.

**Proposed register amendment for CHB-016** (none was proposed before; it states the rule as `verdict.R` applies it):

> CHB-016, amended 2026-12-18 (protocol.md 580d5d7a5147a8fc73fd9bc3e832fcac, run.R 36f78def8763f81385b7d5f18bbbc2b8, verdict.R 974a5bbfeb676e8b3a727b8f0130558f). The test simulates `qtp(data, commitment = "provided")` fits checked with `qtp_check(checks = "heterogeneity", B = 0)` under a correctly specified normal random-effects model, 34,600 programs in 15 cells, base seed 1601601, package source hash 3d5437feb034eb179f6e151854a8afdc and tpb.csv md5 712943f1407979d6cf5dc97d5f955787. The deciding cells are the TPB layout with founder commitments (4,000 programs) and the s3 regular design with founder commitments and with external commitments of zero expected skill (6,000 each). The transfer cells are the regular design at tau .05 and .20 under both commitment models and two layouts with one or two very precise rows per relation (2,000 each). tau_sensitivity (PM) and tau_hindsight (LOO) are decided separately. Three rules are compared, each with the replacement sign rule: CS (the current thresholds .05 and 1 SE of the fit's mean), R95 (|change in coverage| and |change in skill| / CR2 SE of the paired difference above their 95th null percentiles) and RB (the same at the 98.33rd percentiles). Each threshold is the largest calibration-half percentile of the three deciding cells, and R95 and RB are judged on the evaluation halves. A rule holds in a cell when its whole-check false-warning rate is at most .075; the point estimate decides. The thresholds STAY if CS holds in every deciding and transfer cell. Otherwise they MOVE to R95 if R95 holds in all of them, else to RB if RB holds in all of them. Otherwise the check is UNRESOLVED (layout-dependent) if RB holds in the deciding cells only, and UNRESOLVED if not. The run is INVALID if any validity check of protocol section 7, step 0 fails. Power is reported and does not change the branch.
>
> Departures from the register's wording: (1) 4,000 and 6,000 programs instead of 1,000 per design, so that thresholds are set on one half and judged on the other; (2) three deciding cells instead of two designs, the regular design under two commitment models; (3) a STAY branch for the current thresholds, and the Bonferroni rule RB beside the literal rule R95, which is expected to fail the whole-check rate; (4) "the per-program false-warning rate is .05" is read as a whole-check rate of at most .075 in every deciding and transfer cell, one-sided: a rate below .025 fails no rule; (5) transfer cells that the register does not name are part of the criterion; (6) thresholds are pooled by the maximum over the deciding cells; (7) a rate within 3 Monte Carlo SEs of .075 (joint SEs for R95 and RB) is marked and does not decide; (8) power is also measured on designed contaminations and on a top-decile split, beside the literal 50% criterion; (9) the TPB truth is the PM tau of all evidence rows of each relation; (10) secondary rules (rounded proposed defaults, scaled coverage, relation-clustered SEs, leave-one-design-out) are reported only; (11) the test is not a warrant for CHA-062 or CHA-063, and only CHA-063's own criterion is printed; (12) "clustered by source or paper" applies as "by source", because both checks are skipped for `qtp_reviews()` fits.
>
> Rulings to be entered here, with their date, before results are read: (a) whether a tau_sensitivity warning is false where the DL fit is itself miscalibrated (reading A: transfer cells 4-7, 10, 11; reading B: 4-7); (b) whether the 95th percentile controls the whole check (reading A) or each trigger (reading C); (c) whether the band is read one-sided, as above, or two-sided (a rule holds only inside [.025, .075]). `verdict.R` prints the branch under every combination. The rule was amended after a reviewer's mini-run had shown null rates and percentiles; that run was not used to set any number. Scope: DL-tau `qtp()` fits with holdout by source and about 100 or more scored rows, on the present tpb.csv.
