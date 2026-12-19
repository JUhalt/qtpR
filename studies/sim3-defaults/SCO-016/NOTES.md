# SCO-016. Notes

Design notes for the simulation test of the default "a blank `delta_se` is read as 0".
The protocol is `protocol.md`. These notes record how each review finding was checked and decided, what changed, what was tested, how long the code takes, and what the maintainer has to decide.

## 1. Status

- The design was repaired on 2026-12-18 after two independent reviews (statistics: "unsound"; code: "needs fixes"). The version that was reviewed is in `before-repair/`.
- The pilot of the repaired code ran clean (`pilot2/`).
- **The full run has not been started. No result exists.** The seed of the full run, 4160160, has not been used. The pilot's numbers decide nothing, and `verdict.R` refuses them.
- The thresholds (.02, 5%) and the 3-MCSE convention did not change. The first deciding quantity, the handling of Monte Carlo error and the scope of the verdict did (section 5).
- `FREEZE.txt` was written at the end of the repair. It matches the present `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R` and the package code. The maintainer has to record its content before the run (section 9).
- **The register row has to be updated before the run** (section 9, item 1). I cannot write to the repository.
- The repository was only read. `git status` is clean at commit 5ae7789.

## 2. The reviews, finding by finding

**Disclosure.** The statistics review quoted results of the reviewer's own small runs (480 and 160 programs; reviewer seeds 20261218 to 20261220; never the pilot's or the full run's seed). I saw them as part of the review text. The changes below are justified by arguments from the design and by generation-only checks, which are given. No threshold was moved. I did not open the numbers of any pilot output (`pilot/`, `review-code/pilot/`, `pilot2/`): the pilot checks print only whether values agree, counts, and timing.

**The text of the code review reached me cut off** inside its last visible finding (number 16 below). If it held further findings, I did not see them.

| # | Severity | Finding | How I checked it | Decision |
|---|---|---|---|---|
| 1 | blocker | The scenario class is not a valid truth for BA at u > 0. | `dev/check-realized.R`, generation only, development seed 7160162, 960 programs. The frozen `latent_truth()` and `latent_class()` of the validation study, applied to the realized commitments. Share of programs whose realized class equals the scenario's class: 1.00 everywhere at u = 0; at u = .05: P1 .52, P2 .70, S2 .74, D2 .83; at u = .20: S1 .00, P2 .01, P1 .26, S2 .31, D2 .34, P3 .73, D1 .90. Analytic example: in P2 at u = .20 the realized RMS bias of the six new commitments is at least kappa with probability .96. | **Right. Fixed.** The first deciding quantity is now the label-change share L (the reviewer's repair a). The realized class is added as a reported check (`real_same`, `real_indet`). Protocol sections 3, 6, 7. |
| 2 | blocker | \|ΔBA\| is the residual of opposite label flows and is sign-blind. | Analytically. Expected excess z² is (b² + u²)/(s² + tau²) under the default and b²/(s² + tau² + u²) under the reference. With n = 200, tau = .15, u = .20: S1 (b = .15) has .33 under the reference (maturing, below the cut .5) and 2.3 under the default (stagnant); M (b = 0) has 0 and 1.4. So M moves away from its scenario class and S1 moves toward it. `rule_ac()` in `run.R` separates the two labels by this one feature. | **Right. Fixed** by the same change: L cannot cancel. Signed ΔBA and per-class recall changes are printed as a secondary table with a caveat (table S3). |
| 3 | major | The 12 flip quantities cannot come near their threshold. | By argument only: a program's mean skill is a mean over 100 to 1,300 rows and is far from 0. I did not look at pilot values to confirm it. | **Accepted as stated.** Protocol sections 4 and 9 say that the flip quantities have almost no power. Added as secondary metrics with fixed readings: paired change in mean skill, relation-level flip share (new columns `relflip_*`), coverage by scenario. The criterion itself is the register's and is kept; changing it needs the maintainer (section 9, item 5). |
| 4 | major | Monte Carlo error alone can decide the verdict; "unresolved" counted as triggered; the number of programs came from run time. | The first version's own table: with 80 programs the unresolved band of \|ΔBA\| was up to ±.016 around .02. | **Right. Fixed.** Unresolved now means: add a block, up to a cap. The cap comes from a precision target. Only at the cap does unresolved count as "not shown harmless". Protocol section 7. I use blocks of 50 with a cap of 150 where the reviewer suggested 80 and 320: the target (3 MCSE at the threshold at most one tenth of the threshold) is met at 147 programs for L, whose indicator has a smaller variance near its threshold than the worst case of ΔBA. |
| 5 | major | Only one layout is simulated; the verdict text is not limited to it; the justification of `u` cites the wrong quantity. | `dev/repair-check.R`, part A: all 324 scored rows of `tpb.csv` have `anchor_tau_share` = 1 and `anchor_type` historical. Their commitment SD has quartiles .076, .115, .247, almost exactly the quartiles of tau (.076, .115, .246). Their stated `delta_se` has median .015, 95th percentile .043, maximum .074. | **Right. Fixed by restriction.** The verdict text, the proposed change and the warrant are limited to commitments from outside the data. Section 3 now cites the stated `delta_se`. **Not done:** a second arm with commitments anchored in the data (section 5, item 6). |
| 6 | minor | **tau** and **fse** are evaluated where neither can be right. | `generate_program()`: the commitment error `eps` is drawn independently of the samples and of tau. | **Right. Fixed by labelling.** Both are called fixed proxies in the protocol and in the output of `verdict.R`. The sentence that they inform the choice of remedy is deleted. **Not done:** an arm in which the benchmark is the founding estimate. |
| 7 | minor | The rule is stricter than the register in four ways; RUN INVALID and "or warn" had no defined consequence. | By reading. | **Right. Fixed.** Section 7 lists the tightenings (five now, with L) for the maintainer to accept or reject, and says what follows an invalid run. Section 8 says what discharges TRIGGERED. |
| 8, 11 | minor | 80 programs per cell predates the timing rule; the rule's last detail was fixed after timings were seen; the load factor rested on a wrong hardware assumption. | `before-repair/NOTES.md`, section 7, says so itself. The processor is a 13th Gen Intel Core i5-1334U: 2 performance and 8 efficiency cores, 12 logical. The earlier full run of the validation study on this machine: 3.6 hours projected from a short run, 4.4 hours by its own per-program times (`C:/qtpR-sim/run-dev.log`, `run-full.log`). | **Right. Fixed.** New block-size rule with all programs counted and a load factor of 2.0; fixed before the pilot of the repaired code; gives 50. The total is set by the precision target. The maintainer decides (section 9, item 3). The hardware statement is corrected (section 7). |
| 9 | minor | Pooled coverage cannot be read against .95. | Section 3 of the protocol: only M and M_scope have unbiased commitments on all scored rows. | **Right. Fixed.** Coverage is printed by scenario; M and M_scope are marked as the scenarios with target .95 (table S5). |
| 10 | note | `holdout = "later"` is not the default; the classification is not a package function; SCO-008's interaction test is not done. | `dev/check-realized.R`, part C: 768 rows dated in the anchor year against 328,550 scored rows (0.2%). `rule_ac()` is in `studies/`, not in `R/`. Register row SCO-008 read. | **Right. Recorded** in protocol sections 5 and 9, and in sections 5 and 9 below. |
| 12 | minor | Nothing ties a verdict to the frozen code. | `before-repair/verdict.R` read only `cells.csv`, which carried no fingerprint. | **Right. Fixed.** `freeze.R` writes `FREEZE.txt`. `run.R --mode=full` stops unless it matches. `cells.csv` carries the design version, the fingerprint and the md5 of `run.R`; `verdict.R` requires them and its own md5 to match. I read the identifiers from `cells.csv` itself and not from `manifest.txt`, so that a `cells.csv` that was moved can still be checked. |
| 13 | minor | A missing value in a validity or deciding column gave an R error, not RUN INVALID. | The reviewer's test log, and the code: `if (any(NA != 0))` is an error. | **Right. Fixed.** Every test treats a missing value as a failure; the deciding columns are checked. Self-test cases 18, 20, 23, 26, 27. |
| 14 | minor | `cells.csv` was not reproducible byte for byte; the reported check compared a file with its own rewrite. | The first version wrote three timing columns into `cells.csv` (`unit_program_seconds`, its MCSE, `seconds`). | **Right. Fixed.** Timing is in `timing.csv`. The md5 of `cells.csv` is in the manifest. Three separate computations give the same file (section 6). |
| 15 | minor | An interrupted invocation left no record. | By reading the first version. | **Right. Fixed.** The invocation is recorded before its first unit runs; `run-state.rds` is written atomically; the manifest lists invocations that did not finish. Tested by stopping a run (section 6). |
| 16 | minor | Warnings raised outside `qtp()` were lost on the workers. | By reading the first version. The proposed fix was cut off in the text I received. | **Right. Fixed.** A handler around each unit of work records every warning not raised inside `qtp()`. They are counted (`warn_other`), listed as "outside qtp(): ..." in `warnings.csv`, and flagged in the manifest. Tested with a forced warning. |
| - | - | From the code reviewer's test log: a `cells.csv` with a shuffled `class` column was accepted. | `review-code/logs/`. | **Fixed.** `verdict.R` compares the factor columns of every cell with its own copy of the design grid. Self-test cases 37 to 40. |

## 3. What changed in the files

**protocol.md.** See its last section, "Changes after review".

**run.R.**

| Change | Reason |
|---|---|
| Blocks: `--blocks=K`; block k holds programs (k - 1) × 50 + 1 to k × 50; one file per cell and block; `cells.csv` has one row per cell and look | Finding 4. |
| `BLOCK` (50 full, 4 pilot) and `MAX_BLOCKS` (3 full, 2 pilot) replace `REPS` | Findings 4, 8, 11. |
| Full mode stops unless `FREEZE.txt` matches `run.R`, the package code and the design version; `design`, `r_md5`, `script_md5` in every row of `cells.csv` | Finding 12. |
| Timing moved to `timing.csv`; md5 of `cells.csv` in the manifest | Finding 14. |
| The invocation is recorded as "started" before any unit runs; `run-state.rds` written atomically; the manifest lists unfinished invocations | Finding 15. |
| Warnings outside `qtp()` are captured, counted and listed | Finding 16. |
| `realized_class()`, columns `real_same` and `real_indet` | Finding 1 (reported check). |
| Relation-level mean skills from both computing routes; columns `relflip_log_<a>`, `relflip_crps_<a>` | Finding 3. |
| The full-package check also compares the relation-level skills of `qtp_aggregate(fit, "relation")` | Follows from the previous line. |
| Built-in check "deciding columns complete" | Finding 13. |

Not changed: the generator, the sheet, the seeds, the scoring, the features, the classification rule, the definition of every metric that existed. `diff` shows the generator and sheet code identical to `before-repair/run.R`, and the per-program values that both versions compute are identical in the pilots (section 6).

**verdict.R.** Rewritten: the freeze and its own md5; validity checks that treat a missing value as a failure; the design grid; the looks; L in place of \|ΔBA\|; the outcomes "no verdict yet" (exit status 3) and "not shown harmless at the cap"; the scope in the consequence text; secondary tables S1 to S8 with the fixed readings.

**crosscheck.R.** Reads the block files; recomputes the label-change share in place of the paired change in recall; compares with the row of `cells.csv` at the last look.

**New.** `freeze.R`, `FREEZE.txt`; in `dev/`: `check-realized.R`, `repair-check.R`, `freeze-check.R`, and new versions of `check-columns.R`, `compare-cell.R`, `projection.R`, `verdict-selftest.R`. The first version's development scripts and logs are in `before-repair/dev/`.

## 4. Ambiguities in the register entry, and how they are resolved

1. **"changes BA", compared with what?** With the same programs scored with the true `u` stated (procedure "ref"). At u = 0 the two are the same by construction.
2. **Which BA?** The register's criterion is tested on the class-weighted share of programs whose label changes, with the weights of the validation study's balanced accuracy (equal class weights, equal cell weights within a class). It is an upper bound of the absolute change in BA. The labels are those of the validation study's primary accuracy-core rule (bias variant, a priori thresholds). *Changed after review.*
3. **Which "mean skill"?** Both the mean log-score skill and the mean CRPS skill of a program, as `qtp_aggregate()` reports them. Either one can trigger the rule.
4. **"flips the sign":** positive under one scoring and not positive under the other.
5. **"in more than 5% of programs":** the share of programs, pooled over cells with equal weights, at one level of `u`.
6. **Which `u`?** Each of .05, .10 and .20 is tested. One level above a threshold triggers the rule. u = 0 is the null condition and a validity check.
7. **Which programs?** Two sets: all scenarios (A), and the scenarios whose commitments are all non-theory (B). One set above a threshold triggers the rule.
8. **"coverage"** is in the register's list of metrics, not in its decision sentence. It is reported by scenario.
9. **"NA -> error/warning."** An error gives no scores. It enters as the share of programs stopped. A warning changes no number, so its scores are those of the default.
10. **"the relation's tau":** the DerSimonian-Laird tau that `qtp()` estimates with `tau = "relation"`.
11. **"the founding SE":** the inverse-variance SE of the relation's estimates in its earliest year, the package's own rule for `commitment = "earliest"`.
12. **"non-theory commitments":** `anchor_type` other than `"theory_derived"`. The verdict covers those that come from outside the data (`anchor_tau_share` = 0), the layout simulated. *Scope added after review.*
13. **Monte Carlo error.** The register gives none. A quantity counts as above or below its threshold only by 3 MCSE. In between, a block of programs is added, up to three blocks. Unresolved at the cap counts as "not shown harmless". *Changed after review.*
14. **"(or warn)".** `qtp()` already lists blank cells among its issues. The rule is read as asking for more: an error, or a dedicated warning for the rows concerned. *Added after review.*

## 5. Deviations from the register entry

1. **The label-change share replaces \|ΔBA\|** as the quantity behind "changes BA by more than .02". It is at least \|ΔBA\|, so the reading is stricter. Reasons: protocol section 7.
2. **Three levels of `u` and two sets; one of 18 quantities is enough.** The register states one comparison.
3. **Two skill metrics** (log score and CRPS); either triggers.
4. **Monte Carlo error:** 3 MCSE; up to three blocks of 50 programs per cell; unresolved at the cap counts as not shown harmless.
5. **The commitments' errors are new.** Each commitment is its target plus `u` × N(0, 1). A benchmark's error is therefore independent of the founding samples. The D2 revision takes the mean of the true means as its target.
6. **One layout: commitments from outside the data** (`anchor_tau_share` = 0). The verdict, the proposed change and the warrant are limited to it. A second arm with commitments anchored in the data was not added: it needs the validation study's meta-level sheet and its own row selection, which is a second design with its own checks and about twice the run time, and the reviewer named the restriction as a sufficient alternative.
7. **One `qtp()` fit per program, then `qtp_accuracy()`** for every `u` and procedure. The full route is run for the first program of every scenario × factor combination and must agree to 1e-9.
8. **The imputations** leave theory commitments blank, and they are fixed proxies unrelated to `u`. The register lists them as alternatives to compare; this design can show what they do to labels and signs, not which one is right.
9. **Not included: the Bayes-factor series under "skip"** that register row SCO-008 proposes to add to this test. SCO-008's interaction test stays open.
10. **`holdout = "later"`**, the validation study's holdout, not the package default "source" (0.2% of rows differ).
11. **Programs per cell.** The register gives no number. Blocks of 50, at most 150.
12. **Coverage** is reported by scenario and does not enter the rule.

## 6. Checks made

None of these prints a simulated label, skill or coverage value from a pilot. Seeds: 555, 7160160, 7160161 and 7160162 for development; 9160160 for the pilot. The seed of the full run has not been used.

| Check | What it shows | Outcome |
|---|---|---|
| `dev/check-generator.R` (qtpR not loaded) | 6,018 assertions of protocol section 3 on generated programs; scenario M is calibrated with the true tau at every `u` within 4 MCSE | passed on the repaired `run.R` (`dev/check-generator-output.txt`) |
| `dev/check-realized.R` (generation only) | `realized_class()` equals the frozen class functions; how often the realized class equals the scenario class; rows affected by the holdout | 3,840 of 3,840 equal; see section 2, findings 1 and 10 (`dev/check-realized-output.txt`) |
| `dev/repair-check.R` | The TPB facts of protocol section 3. Blocks of 2 + 2 programs give the same per-program values as one block of 4. A forced warning outside `qtp()` is counted 16 of 16 times. | passed (`dev/repair-check-output.txt`) |
| Pilot, `pilot2/` | 40 cells × 4 programs on 2 cores, exit status 0. All seven built-in checks ok. No warning outside `qtp()`. No category outside the expected list. | clean (`dev/pilot2-console-1.log`) |
| Rerun of the pilot command | "40 already done, 0 to run"; cell files untouched; `cells.csv` md5 unchanged | passed (`dev/pilot2-console-2-rerun.log`) |
| A second, separate pilot run with `--blocks=2`, `dev/pilot2-blocks/` | Two blocks and two looks. Its look-1 rows are byte for byte the `cells.csv` of `pilot2/` (md5 9dcb739ee81f3b30bf330fa18200c9ec): two computations, one file. | passed |
| A pilot run stopped after 4 of 10 units and resumed, `dev/pilot2-interrupted/` | The manifest lists invocation 1 as "NOT FINISHED"; the resumed run skips the 16 finished cells; `cells.csv` has the same md5 as `pilot2/`. | passed |
| One cell alone (`--cells=2143` into `dev/pilot2-one-cell/`), `dev/compare-cell.R` | Header, per-program values, full-package check and warning categories identical to the cell of `pilot2/` | passed |
| `pilot2/` against the first version's `pilot/`, `dev/compare-cell.R` | Same seed and cells. The 49 per-program columns that both versions compute (all of the first version's except its timing column) are identical in the 10 cells compared (one per scenario). The repair did not change the generator, the scoring or the labels. | identical |
| `dev/check-columns.R` on both pilot outputs | Exactly the 199 documented columns; 74 means with MCSE; missing values only where documented; identities, among them the bound of section 7 in every cell | passed (`dev/check-columns-output.txt`) |
| `crosscheck.R` on `pilot2/` (3 cells) and `dev/pilot2-blocks/` (19 cells, 8 programs each) | See below | all agree to 1e-9 |
| `verdict.R` on `pilot2/` | "applies the decision rule to a FULL run only", exit status 1 | passed (`dev/pilot2-verdict-refusal.log`) |
| `dev/verdict-selftest.R` | The frozen `verdict.R` on 53 hand-made full-mode files: TRIGGERED by each criterion and in each set; NOT TRIGGERED; no verdict yet at looks 1 and 2; decisions at looks 2 and 3; not shown harmless at the cap; a later look cannot overturn a decided rule; 28 kinds of invalid run, among them missing values, a shuffled class column and a file from another `run.R`; pilot files; a missing, incomplete or outdated freeze | 53 of 53 as the protocol says (`dev/verdict-selftest-output.txt`, `dev/verdict-test/`) |
| `run.R --mode=full` without `FREEZE.txt` | Stops before any cell: "a full run needs the frozen design" | passed (`dev/full-mode-without-freeze.log`) |
| `dev/freeze-check.R` | `run.R` matches `FREEZE.txt`; a `run.R` with one added line refuses a full run and writes nothing; the real `verdict.R` with the real `FREEZE.txt` gives a verdict on a hand-made file that carries the frozen identifiers, and RUN INVALID when the file names another `run.R` | passed (`dev/freeze-check-output.txt`) |

**The cross-check.** `crosscheck.R` regenerates a cell's programs from the recorded seed and recomputes, without loading qtpR: the DerSimonian-Laird tau, the rows that count as tests under holdout "later", the cumulative reference forecast, the log score and the CRPS in closed form, the mean skills under "zero" and "ref", the two flip indicators, and the coverage. For M, S1 and D1 it also recomputes the labels and the share of programs whose label changes. It shares the generator with `run.R` (which `dev/check-generator.R` tests separately) and nothing else.

**What was not tested.** A full-mode unit of work has not been run, because that would use the full seed. Full mode differs from pilot mode in constants only (cells, block size, cap, seed, default cores) and in the freeze test, which was tested without running a cell. Ten workers have not been started together.

**Compute used in the repair.** Runs that load the package, never more than 2 cores: `repair-check.R` 45 seconds; `pilot2/` 71 seconds; the two-block pilot 69 seconds; the single cell 9 seconds; the stopped run 69 seconds and its resumption 49 seconds. About 5 minutes of wall time in all. Generation-only scripts, 1 core: about 3 minutes. The verdict self-test reads hand-made files only (two runs of 8 minutes on 1 core).

## 7. Run time

**Hardware.** 13th Gen Intel Core i5-1334U: 10 cores (2 performance, 8 efficiency), 12 logical. The first version's notes spoke of "ten workers on ten physical cores"; eight of them are efficiency cores, and the pilot uses two workers. Other jobs run on the machine.

**Measured (pilot of the repaired code, 2 cores, `pilot2/manifest.txt`).** 71 seconds of wall time, 78 worker seconds: 57 in the full-package check, 21 for the 40 programs (0.52 seconds per program). The first version's pilot and the code reviewer's pilot, earlier the same day, took 0.93 and 0.98 seconds per program.

**Projection (`dev/projection.R`; outputs `dev/projection-before-pilot2.txt` and `dev/projection-pilot2.txt`).** Worker hours through sheet rows (larger of a line and a proportional form), divided by 10, times 2.0, plus 5 minutes.

| Programs per block | By the earlier pilots | By `pilot2` |
|---|---|---|
| 40 | 3.1 to 3.2 hours | 1.8 hours |
| **50** | **3.7 to 3.9 hours** | **2.1 to 2.2 hours** |
| 60 | 4.3 to 4.5 hours | 2.4 to 2.5 hours |
| 80 | 5.5 to 5.8 hours | 3.1 to 3.2 hours |

- The block-size rule (protocol section 10) was fixed before `pilot2` and applied to the earlier timings: 50.
- By the timing of `pilot2` the rule would allow 80. I did not change the block size: the two sets of timings differ by a factor of 1.8 on the same day, and the factor 2.0 contains a part that is not measured.
- A further block has no full-package check: 3.1 to 3.3 hours by the earlier timings, 1.8 hours by `pilot2`.
- If the rule asks for all three blocks: about 10 hours by the earlier timings, about 5.7 hours by `pilot2`.
- **How sure this is.** The factor 2.0 is 1.22 (measured, sustained load) times about 1.6 (not measured, 2 to 10 workers on this processor). With 1.7 to 2.2 the first block is 3.2 to 4.2 hours by the earlier timings. A run that is stopped resumes with the same command.

## 8. Earlier history

- `interrupted/` is the folder as it was found on 2026-12-18 after the interruption of 2026-12-11, unchanged.
- `before-repair/` is the version that was reviewed: `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R`, `NOTES.md` and its `dev/`. Its `NOTES.md`, sections 2 and 3, describe what was found on 2026-12-18 and what was changed then.
- `pilot/` is the pilot of that version (old file format). It is kept as the reference for the comparison in section 6. `pilot2/` replaces it.
- `review-stats/` and `review-code/` are the reviewers' folders. I read them and changed nothing in them.

## 9. Decisions for the maintainer

**Before the run.**

1. **Update the register row SCO-016.** The row's decision sentence speaks of BA. Proposed addition: "Operational reading (protocol after review, 2026-12-18): 'changes BA by more than .02' is tested on the class-weighted share of programs whose accuracy-core label changes between NA -> 0 and u stated, an upper bound of the change in BA, because at u > 0 the scenario classes are not the classes of the realized programs and the change in BA nets out opposite label flows. Tested at u = .05, .10 and .20, for all scenarios and for the benchmark-only scenarios, on log-score and CRPS skill, by 3 MCSE, in blocks of 50 programs per cell, at most three; unresolved at the cap counts as not shown harmless. Scope: commitments from outside the data (anchor_tau_share = 0). The Bayes-factor interaction test of SCO-008 is not part of this test."
2. **Accept or reject each tightening** (protocol section 7): L in place of \|ΔBA\|; any one level of `u`; set B next to set A; CRPS skill next to log-score skill; unresolved at the cap counts as not shown harmless. A rejected point means a change to section 7 and `verdict.R`, and a renewed freeze, before the run.
3. **Programs per cell.** Blocks of 50 with a cap of 150. The first look resolves a quantity unless its true value lies within about .002 to .004 of its threshold (protocol section 4). Alternatives, to be fixed before the run: blocks of 80 with a cap of 160 (first block 3.1 to 5.8 hours); or one look only, at 50 or 80, with "unresolved" final.
4. **The skill criterion.** In this design the sign-flip criterion can hardly trigger. If the criterion should say something about the size of the effect on skill, the register row has to be amended before the run, for example with a threshold on the paired change in mean skill. I did not add one: it would be a new rule, not a reading of the present one.
5. **Record `FREEZE.txt`** in the repository or the register before the run. If any of the four frozen files or the package code changes, run `freeze.R --repo=<repo> --renew` and record it again.
6. **Scope.** The test covers commitments from outside the data. If the layout of the bundled data (commitments copied from a source in the data) should be covered too, a second arm has to be designed and reviewed.

**After the run, if the rule triggers or is not shown harmless.**

7. **Error or dedicated warning.** Either discharges the verdict (protocol section 8). The simulation does not choose between them.
8. **Theory commitments.** If only set A is above, the harm comes through theory-derived commitments, which the register's consequence does not cover. `verdict.R` prints this case.
9. **The low-level functions.** `qtp_accuracy()`, `qtp_compare()`, `score_rows()` and the founder table of `qtp_check()` read a missing `delta_se` as 0 without a message. `qtp_hq()` returns a missing value (SCO-008). One policy for all is proposed in protocol section 8.

**To be aware of.**

10. **"Maturing" has a calibration clause.** A blank read as 0 raises z² whenever u > 0, and the classification separates maturing from stagnant by excess z². A change of labels at large `u` follows from the design. u = .10 and .20 are larger than any stated `delta_se` of a scored row in the bundled data.
11. **SCO-008.** Its interaction test (the Bayes-factor series under "skip") is still open.
12. **Exit status 3** of `verdict.R` means "no verdict yet, run the next block". It is not a failure.

## 10. Files

| File | Content |
|---|---|
| `protocol.md` | The protocol: ten sections and "Changes after review". |
| `run.R` | The simulation. `Rscript run.R --repo=<repo> --out=<out> --mode=pilot` or `full`, with `--cores=N`, `--blocks=K` and `--cells=<ids>` optional. |
| `verdict.R` | Applies the rule of protocol section 7 to the `cells.csv` of a full run. |
| `crosscheck.R` | The independent cross-check of single cells. |
| `freeze.R`, `FREEZE.txt` | The freeze and the script that writes it. |
| `NOTES.md` | These notes. |
| `pilot2/` | Output of the pilot of the repaired code. Every file carries `mode = pilot`. |
| `dev/` | Checks of the repair and their output: `check-generator.R`, `check-realized.R`, `repair-check.R`, `check-columns.R`, `compare-cell.R`, `projection.R`, `verdict-selftest.R`, `freeze-check.R`, `env.R`, `parse.R`, with their output files; the console logs of the pilot runs; `pilot2-blocks/` (two blocks), `pilot2-interrupted/` (stopped and resumed), `pilot2-one-cell/` (one cell alone); `verdict-test/` (the output of `verdict.R` for each self-test case). |
| `before-repair/` | The version that was reviewed, unchanged. |
| `pilot/`, `interrupted/` | The first version's pilot; the folder as found on 2026-12-18. |
| `review-stats/`, `review-code/` | The reviewers' folders, unchanged. |
