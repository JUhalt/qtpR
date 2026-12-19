# REV-056: notes

Test: `qtp_compare()` scores with `tau = 0` by default. Folder: `C:/qtpR-sim/work/2026-12-11/defaults/REV-056`. Written 2026-12-18, after the repair that followed two reviews.

## 1. State of the work

- 2026-12-11: the work was started and interrupted. It left `protocol.md` (sections 1 to 9), `run.R` and `verdict.R`. Kept unchanged in `interrupted/`.
- 2026-12-18, designer: the three files were checked against the package, completed and piloted (`pilot/`). That version is kept unchanged in `before-repair/` (with its checksums).
- 2026-12-18, reviews: one of the statistics (`review-stats/`), one of the code and its reproducibility (`review-code/`). Both said "needs fixes".
- 2026-12-18, repair (this version): every finding was checked. All were right, in whole or in the main. The code and the protocol were changed, a second pilot was run (`pilot2/`), and `verdict.R` was tested on hand-made tables of every branch.
- The decision rule of sections 7.2 to 7.5 is as it was. The full run has not been made.

Files:

| File | Contents |
|---|---|
| `protocol.md` | The protocol, sections 1 to 11. Section 11 lists the changes after review. |
| `run.R` | The simulation (`--mode=pilot`, `full`, or `followup`). |
| `verdict.R` | Applies section 7 to a full run. |
| `crosscheck.R` | Independent recomputation of two cells (protocol 6.4). Loads neither qtpR nor `run.R`. Writes `crosscheck.txt` (gate 5). |
| `reversal-table.R`, `reversal-table.txt` | The analytic table of protocol 3.4 and its output. No simulation. |
| `FREEZE-sha256.txt` | sha256 of the five files above, for the register (section 7 below). |
| `pilot2/` | Output of the second pilot (the code as it is now). |
| `pilot/` | Output of the first pilot (the code of `before-repair/`). |
| `before-repair/`, `interrupted/` | Earlier versions. Not changed. |
| `dev2/` | Check scripts and console output of the repair. Nothing in it is needed for the full run. |
| `dev/`, `review-stats/`, `review-code/` | The designer's and the reviewers' scripts and outputs. Not changed. |

## 2. The review findings, one by one

Each finding was checked before anything was changed: against the code, against the reviewers' own output files, and where possible by a run or a computation of my own.

### Statistics review

| # | Finding (severity) | Checked how | Right? | What was done |
|---|---|---|---|---|
| S1 | The band [.025, .075] assumes the reference test has level .05 with the correct tau. It does not at J = 1, K = 10 or 30, unequal SDs (major). | `review-stats/c_sim.out`, `d_sim2.out`: the oracle rejects .117 to .148 in 12 of 21 log-null cells; the nulls hold (mean oracle gain within 2.2 MC SEs of 0). Plausible on its face: the log gain is a difference of two quadratic forms with unequal variances, so it is skewed, and there are 10 clusters. | Yes | Sections 7.2 to 7.4 untouched. `verdict.R` classes every comparison by whether the oracle passes and prints triggers, "both fail" and "only dl fails" for both classes (I extended the split from R to S, where the same logic holds). The support for A is three nested counts. Section 9 names the limit with the numbers. The sentence "not tested here" is gone. |
| S2 | At J = 1 the sample-clustered test is invalid for a tau estimated from the scored samples; DL's rejection collapses toward 0; the "DL shortfall" then selects the wrong remedy and cannot separate the two remedies (major). | Same files: DL .005, .001, 0 at K = 10, 30, 100 against oracle .135, .085, .067; with relation clusters at J = 8, .055. The mechanism is clear: the estimate absorbs the dispersion of the very samples that are scored. | Yes | Section 8 rewritten. The procedure `dle` (DL from K earlier samples per relation) was added, as proposed. One point is done differently from the proposed fix, see below. |
| S3 | Both remedies are tested only with a per-relation DL, but `qtp_compare()` has no relation argument and `qtp_tau()` without `group` pools all rows (major). | Read `R/checkpoints.R:142-143` and `R/accuracy.R:83-84`: correct. | Yes | Procedure `dlp` added (one DL estimate from all scored rows). Section 8 uses it for "a DL default as the function is now". At J = 1 it is the same computation as `dl`; the package path of `run.R` checks that on 5 replications per cell, through `qtp_tau()` without a group. |
| S4 | The Monte Carlo safeguard is overstated (minor). | The argument is elementary: an estimate whose true value sits on a threshold falls on either side half the time. `review-stats/e_prob.out` gives .485. | Yes | Sentences corrected in protocol 7.3 and 9 and in section 3 below. The margin count is now two-sided ("clear") and is the headline of the support lines. |
| S5 | The verdict is fixed before the run: A is certain; it rests on unequal SDs (note). | `c_sim.out` (5 cells: default 0 to .008, DL .975 to 1); the algebra of protocol 3.3. | Yes | Protocol 7.4, "What is expected". `verdict.R` prints confirmed and clear triggers for equal and for unequal SDs. The register entry is not mine to edit: wording proposed in section 7 below. |
| S6 | The comparison with the bundled data is incomplete; the result depends on the gap between the stated SDs (minor). | Recomputed every figure from the CSV files (`dev2/env2.R`): review SEs, sample SEs, `delta_se`. All as the reviewer says. | Yes | Protocol 3.4 extended. `reversal-table.R` gives the exact table (its counts equal the reviewer's for the pairs both computed). Limit added in section 9. |
| S7 | The count "dl fails and tau0 does not" is printed without the oracle and reads as evidence for the default (minor). | `e_prob.out`: predicted 239 log and 159 CRPS comparisons, median inflation 52 and 7.5. | Yes | `verdict.R` prints the count with the number in which the oracle fails too, and the median of \|eg0 / eg\| in the sign-agreement comparisons. Sentence in protocol 7.4. |
| S8 | A trigger that stays unconfirmed at 60,000 replications ends in B; the size of that loosening is not stated (minor). | 3 sqrt(q / 60,000) recomputed: .0012, .0027, .0039. | Yes | Stated in protocol 7.5 and in section 4 below. |
| S9 | The cross-check is not a gate; `n_bad_t` is not looked at (minor). | `grep n_bad_t` in the old `verdict.R`: nothing. | Yes | Gate 5 (cross-check, tied to the md5 of `cells.csv`). `n_bad_t = 0` is part of gate 1. |
| S10 | The primary test at J = 8 is not what `summary()` gives by default; nothing is frozen (note). | Read the code. | Yes | Said in protocol 5 and in the sensitivity line of `verdict.R`. Checksums in `FREEZE-sha256.txt`; the freeze itself is the maintainer's (section 7). |

**S2, where I did not follow the proposed fix to the letter.** The reviewer proposed that a DL shortfall on criterion R count only at J = 8 (relation clusters). I count shortfalls by their direction instead: sign agreement and rejection above the band count (they mislead the user), rejection below the band is reported and does not count (a conservative test), at every J. Reasons: (1) what the reviewer showed is that the low rejection rates are a property of the test, and that is a statement about direction, not about J; (2) the J-based rule would also drop a liberal test at J = 1, which is a real shortfall of an estimate (for example a DL estimate that is biased upward at true tau = 0), and it would keep a conservative one at J = 8, which is not a reason against a DL default either; (3) the rule is stated without reference to which cells showed what. This is a choice made knowing the reviewer's numbers. It concerns the proposal of section 8, not the decision rule.

### Code review

| # | Finding (severity) | Checked how | Right? | What was done |
|---|---|---|---|---|
| C1 | A finished cell is accepted whatever `run.R` or package wrote it; the commit is read after the run (major). | Read `read_cell()` and the driver of the old `run.R`: correct. | Yes | Every cell file and every row of `cells.csv` carries a checksum of `run.R` and one of the package source (`DESCRIPTION`, `NAMESPACE`, `R/`). Both are read before the package is loaded. `read_cell()` stops when either differs. Tested: a changed copy of `run.R` into a copy of `pilot2/` stops with "produced by a different run (run.R differ)" (`dev2/stale-console.txt`). The commit is read at the start and at the end and both are in the manifest. Protocol 7.6 and 10.2 say that a repeat goes to a new folder. Two points differ from the proposed fix, see below. |
| C2 | The manifest describes only the last call and names no code (minor). | `pilot/manifest.txt`. | Yes | `manifest.txt` lists every invocation (start, end, cores, arguments, cells run, commit) and holds the checksums of `run.R`, of the package source and of `cells.csv`. `verdict.R` prints the checksums of `cells.csv`, `run.R`, itself and the package source. |
| C3 | `cells.csv` is not reproducible byte for byte because of `seconds` (minor). | Old `run.R`, line 359. | Yes | `seconds` moved to `timing.csv`. Tested: a second call rewrote `cells.csv` with the same md5. |
| C4 | Warnings raised inside a cell are lost (minor). | Old `run_cell_safe()` caught errors only. | Yes | Warnings are counted per cell (`n_warnings` in `cells.csv`, first message in the cell file, totals in the manifest, a flag in the log). Gate 1 requires 0. Tested with 20 forced warnings (`dev2/test-warnings.R`). The package's scoring functions raise no warning by design, so any warning is a fault. |
| C5 | Non-finite t statistics are counted as not rejected, silently (minor). | As S9. | Yes | Gate 1. |
| C6 | Gate 1 checks cell numbers and replications, not the design; gate 2 does not check that any replication went through the package path (minor). | Old `verdict.R`, lines 79-83. | Yes | Gate 1 checks the factor levels, 138 cells per (J, K, tau), 1,656 cells with tau > 0, 2,736 S and 576 R comparisons, the base seed, `pkg_reps = 5`, one `run.R` (equal to the one next to `verdict.R`), one package source. Gate 4 requires 6,318 mirror comparisons. Tested on hand-made tables (true tau = 0 everywhere; `pkg_reps = 0`; another `run.R`). One point differs, see below. |
| C7 | The mirror rerun tests only the comparisons that failed; the protocol says "those pairs" (minor). | Old `verdict.R`, line 135. | Yes | All comparisons of every rerun pair are tested; the protocol says so. Tested. |
| C8 | The follow-up cell list is written before it is validated (minor). | Old `run.R`, lines 438-444. | Yes | Validated first. Tested: `--cells=99999` stops and leaves no file. |
| C9 | The cross-check cell of the full run is not the pilot's; the relation-clustered test is never cross-checked (minor). | Old `crosscheck.R`, line 33. | Yes | Two cells by rule, J = 1 and J = 8 (full run: 185 and 1427; pilot: 269 and 1609), all five procedures. |
| C10 | `load_all()` also sources `tests/testthat/helper.R` (note). | `pilot/sessionInfo.txt` lists testthat. | Yes | `helpers = FALSE, attach_testthat = FALSE`. `pilot2/sessionInfo.txt` no longer lists testthat. |
| C11 | The 2.9 h line rests on an optimistic factor (note). | My two pilots differ by a factor of 1.73 in speed, which bears the reviewer out. | Yes | Protocol 10.5 rewritten with both machine loads. |
| C12 | ".148" and "28 s" (note). | `dev2/design-facts.R`: .0154 to .1470. | Yes | Corrected (.147; about 20 s). |
| C13 | Temporary files are never removed; `run-state.rds` is not written atomically (note). | Read the code. | Yes | Both fixed. An unreadable `run-state.rds` no longer blocks a rerun (tested); the manifest then says the list of earlier invocations was lost. |
| C14 | Many sign-agreement comparisons cannot be passed by any procedure (note). | `dev2/design-facts.R`: \|expected gain\| < .001 in 216 CRPS and 24 log comparisons. | Yes | Limit in protocol 9; the oracle split of `verdict.R` separates them. |

**C1, two points done differently.** (1) The reviewer asked that the run stop if HEAD moved during it. It reports both commits instead. Reason: the identity that matters is the source that `load_all()` reads, and that is what the checksum covers. A commit that leaves `R/` unchanged changes no result (e0c31f2 against a9ca985 is such a case), and a change of `R/` without a commit is not seen by HEAD at all. If the source changed after it was loaded, the manifest says so and the folder accepts no further invocation. This happened during the repair: another process committed to the repository on another branch while I worked (section 6). HEAD moved, `R/` did not, and no result was affected; a run that stopped on a moved HEAD would have been lost for nothing. (2) A frozen copy of the commit is the safer source. I may not create one in or from the repository's state; the command is in section 7.

**C6, one point done differently.** The reviewer proposed to compare `design_md5` with a frozen value. `design_md5` is written into `cells.csv`, but `verdict.R` does not compare it with a constant. It ties the cells to `run.R` by checksum instead, and the design is a function of `run.R`. Reason: the md5 of `design.csv` depends on how the platform prints the solved biases, so a frozen value could fail on another machine without any defect.

## 3. Ambiguities in the register, and how they were resolved

All were fixed before any run unless marked.

1. **Number of relations.** The register gives "new samples per relation" but no number of relations. Chosen: J = 1 (the call in every example of the package) and J = 8 (the middle level of Study 2c).
2. **Bias grid.** "From -.15 to .15" became seven values in steps of .05 for each commitment. Mirror images under a change of sign are run once. Identical commitments are left out.
3. **Equal expected loss.** Equal stated SDs: b_b = -b_a. Unequal stated SDs: null cells are constructed by solving for the bias of the sharper commitment, separately for the two scores. Checks: |expected gain| at most 1.7e-16 in every constructed null; quadrature of `qtp_compare()` itself (difference at most 8.9e-16); independent Monte Carlo in two cells; and the reviewer's own quadrature (1.3e-15).
4. **Which test.** Mean gain over the cluster-robust SE of `summary()`, t on G - 1 df, two-sided .05: the Study 2c test. Primary: sample clusters at J = 1, relation clusters at J = 8.
5. **Which score.** Both. A confirmed trigger for either fires the rule.
6. **Sign agreement.** The share of replications in which the mean gain has the sign of the exact expected gain under the true tau.
7. **"Where DL does not".** Decided on point estimates, as the earlier study applied its band.
8. **Monte Carlo error.** The register is silent. A trigger counts only if the default and DL differ on the metric by more than 3 paired MC SEs. Unconfirmed triggers are rerun at 60,000 replications if no trigger is confirmed. This step shows a difference between the two procedures. It does not show that the default truly fails and DL truly passes (corrected after review; protocol 7.3).
9. **Mixed results.** One confirmed trigger fires the rule. "Both fail" and "only DL fails" are counted and reported, not triggers.
10. **True tau = 0.** Run, outside the rule, used for gate 3 and for section 8.
11. **Which DL.** In the rule: one estimate per relation from its own scored samples (`dl`), as in Study 2c. After review two more DL estimates are scored for section 8 only: from all scored rows (`dlp`) and from K earlier samples per relation (`dle`).
12. **How many earlier samples** (after review). K, the number of new samples: earlier evidence of the same size. A choice without a source; other sizes are a limit (protocol 9).
13. **Power.** Reported, not used by the rule.

## 4. Deviations from the register's proposed test

1. **A factor was added: J in {1, 8}.**
2. **Cells were added: 14 constructed null cells per pair of unequal SDs.** Their biases are not multiples of .05 (between .015 and .147).
3. **Cells were left out by symmetry.** No information is lost.
4. **"Extend sim2 2c" covers the sample level only.** No checkpoint rows and no sample overlap: they concern clustering (REV-058), not tau.
5. **The rule has a Monte Carlo step and a follow-up.** The register's rule has neither. They do not change its thresholds. In one narrow region they favor the default: a trigger on point estimates that stays unconfirmed at 60,000 replications ends in "does not fire". That needs a difference in sign agreement or rejection below about .004. It is not expected to occur.
6. **Validity gates** (protocol 7.6, now five). A failed gate blocks the verdict.
7. **Two scored-tau procedures were added to the register's three** (`dle`, `dlp`). They do not enter the rule. They serve the choice between the register's two remedies (after review).
8. **Both the log-score gain and the CRPS gain are tested.** The register's gap statement speaks of the log score.
9. **Replications: 4,000 per cell** (the register names no number; the first plan had 6,000). Cut for time after the two procedures were added. Cost: every MC SE is 22% larger (.0034 against .0028 at a rate of .05). No factor level was cut.
10. **The proposal of section 8 is the designer's and mine, not the register's.** The register says "require tau or default to DL" and leaves the choice open.

## 5. Run-time measurements (2026-12-18)

Machine: the development laptop, 12 logical cores (2 performance cores, 8 efficiency cores), other jobs running.

- First pilot (old code, 3 procedures): 38 cells x 500 replications, 2 workers, 118 s; 112 cell-seconds. Heavy other load.
- Second pilot (present code, 5 procedures): the same cells and seeds, 2 workers, 97 s; 105 cell-seconds (generate 5.5, DL 8.3, `qtp_compare()` 73.0, statistics 1.4, package path 16.3). Console: `dev2/pilot2-console-1.txt`.
- One `qtp_compare()` call on the same rows took 1.73 times longer in the first pilot than in the second (`dev2/load-factor.R`). The machine's speed for this job varies that much with its other load.
- At equal machine speed a replication now costs 1.68 times what it cost before the two procedures were added.
- Full run, 4,000 replications: 12.5 CPU hours at the second pilot's speed. On 10 workers: 1.9 h (factor 1.5) to 3.1 h (factor 2.5); with the first pilot's load 3.3 h to 5.4 h. Table in protocol 10.5; script `dev2/check-pilot2.R`.
- A call that finds every cell finished: 8 s (no workers are started).
- Smallest follow-up cell at 60,000 replications: 14 s.
- Compute used for the repair (second pilot, reruns, cross-check, code tests): about 9 CPU minutes, never more than 2 workers.

## 6. Checks made in the repair

| Check | Result | Where |
|---|---|---|
| Line numbers of the default and of what it calls | Confirmed again at e0c31f2 (`R/checkpoints.R:142-162`, `168-177`; `R/accuracy.R:51`, `83-84`, `121-130`; `R/progress.R:605-610`) | protocol 1 |
| Citations of the earlier study | Confirmed (`PROTOCOL-AMENDMENT.md` 5.3 and 8; `SUPPLEMENT-REVIEWS-ARM.md` 3.4 and 4; `generators.R:224-251`; `metrics.R:313-321`) | protocol 5 to 7 |
| Design facts quoted in the protocol | 2,484 cells; 1,656 with tau > 0; 552 and 252 sign reversals; 702 mirror pairs; 6,318 mirror comparisons; solved biases .0154 to .1470 | `dev2/design-facts-console.txt` |
| Second pilot ran clean | 38 of 38 cells, no error, 0 warnings, 0 non-finite t statistics | `pilot2/manifest.txt` |
| The repair changed no number of the old procedures | 156 shared columns identical to the first pilot, to the last digit | `dev2/check-pilot2-console.txt` |
| `cells.csv` has the documented columns | 258 columns, order and missing-value pattern as in protocol 10.3 | same |
| Mode in every file | `cells.csv`, `design.csv`, `timing.csv`, `manifest.txt`, `sessionInfo.txt`, `crosscheck.txt`, `run-state.rds`, every cell file, every log line | same |
| Fast path against the package path, five procedures | Largest difference 6.3e-16 | `pilot2/manifest.txt` |
| A rerun skips finished cells | 38 already finished, 0 to run; `cells.csv` md5 unchanged | `dev2/pilot2-console-2.txt` |
| One cell rerun alone reproduces its numbers | Cell 1274, 1 core, another folder: identical row and seed | `dev2/compare-recheck.R` |
| Cells of another `run.R` are refused | Stops; nothing reused | `dev2/stale-console.txt` |
| Follow-up mode | Unknown cell refused, no list left behind; one cell at 60,000 replications ran | `dev2/followup-console-*.txt` |
| Warnings are counted | 20 forced warnings: counted, stored, logged; metrics unchanged | `dev2/test-warnings.R` |
| `verdict.R` refuses pilot and follow-up output | "This is PILOT output (mode = pilot) ... no verdict is given." | console |
| `verdict.R`, every branch and gate | 54 checks on hand-made tables: outcomes A, B, C; the three proposals of section 8; both follow-ups; gates 1 to 5 | `dev2/test-verdict.R`, `dev2/test-verdict-console.txt` |
| Independent recomputation of two cells | Cells 269 and 1609: 40 means, rejection rates and sign agreements of the five procedures equal; expected gains within 2.9 MC SEs (limit 4) | `dev2/crosscheck-pilot2-console.txt`, `pilot2/crosscheck.txt` |
| The Monte Carlo check of the truth is centred | Cell 1609 gave z up to 2.84 with one sample; four other seeds gave \|z\| <= 1.4 | `dev2/truth-mc.R` |
| Repository not touched by me | Working tree clean before and after. I ran only `git status`, `log`, `diff`, `branch`, `rev-parse` and `config --get`, all with `--no-optional-locks`. | |
| The repository moved under me | At 16:54 another process checked out branch `label-audit` and committed 5ae7789 (two new files under `data-raw/` and `tools/`; nothing under `R/`, `DESCRIPTION`, `NAMESPACE` or `inst/`). The second pilot (16:36 to 16:38) ran at e0c31f2. The package source checksum is the same before and after, and the cells of `pilot2/` still match it. | `dev2/fingerprint-now-console.txt` |

**What I saw of results.** I read the two reviews, which quote numbers from the reviewers' runs and from the first pilot, and the reviewers' output files. Of the second pilot I read structure, equality and timing only; the cross-check console was reduced to its equal / different lines and the z values of the truth check. The seeds of the full run have been used by nobody. The follow-up seed was used once by the designer and once by me for one cell with true tau = 0 and equal SDs (cell 1), which can enter neither a follow-up of the rule nor a mirror rerun.

## 7. For the maintainer

1. **Freeze before the full run.** `FREEZE-sha256.txt` holds the sha256 of `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R` and `reversal-table.R`. Record them in the register entry (or commit the files) before `--mode=full` is started. `run.R` writes its own checksum into every cell, and `verdict.R` refuses cells written by another `run.R`.
2. **Run from a frozen copy of the package.** A working tree can change during a run of several hours; it did during this repair (the repository is now on branch `label-audit` at 5ae7789, not at e0c31f2). For example: `git -C <repo> archive --format=tar --prefix=qtpR-e0c31f2/ e0c31f2 | tar -x -C <somewhere outside the repository>` and then `--repo=<somewhere>/qtpR-e0c31f2`. The manifest then shows no commit (the copy is not a git repository), but it shows the checksum of the package source. For the present source that checksum is `sha256:f072ffbe0eee72242905851b6a0b3acfaf8e1e6dc408f72939566f7cd1864c35` (line endings normalised, so a copy with other line endings gives the same value).
3. **The outcome is foreseeable: A.** See protocol 7.4. The run is worth making for the remedy and the tables. Suggested addition to the register entry before the run: "Outcome A is expected from the exact expectations (552 of 1,368 log comparisons have the wrong expected sign under tau = 0) and from DL's behaviour in the decisive cells in a reviewer's small runs; the run is made for the choice of remedy and for the size of the problem by cell. With equal stated SDs no clear trigger is predicted."
4. **Section 8 is strict.** One S or R-high shortfall of a DL procedure against the oracle selects "tau has no default". An estimate from 10 samples will hardly match the oracle in every one of 4,968 comparisons, so that proposal is the likely one. `verdict.R` prints the clear shortfalls and where they lie; weigh them. If you want another standard for the proposal (for example clear shortfalls only), say so before the run.
5. **K earlier samples for `dle`** is a choice without a source (section 3, point 12). If "a required tau" should rather mean the tau of a published review, that is another procedure and is not tested.
6. **J and the primary test** are the first designer's choices, kept. The primary test at J = 8 uses relation clusters, which is not what `summary()` gives when no cluster is named; the sample-clustered result is a sensitivity line.
7. **A relation argument.** `qtp_compare()` has none. Proposal 2 of section 8 needs one.
8. **Stated SDs.** The register's .10 and .15 are large beside the bundled data. `reversal-table.txt` shows how the reversal shrinks at smaller gaps. The test shows what can happen, not how often it happens in practice.
9. **The task text** speaks of the "summary and print methods" of `qtp_compare()`. There is no print method.

## 8. Make-ready pass, 2026-12-18

Done by a make-ready agent after the critic's review. Copies of `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R`, `NOTES.md` and `FREEZE-sha256.txt` as they were before this pass are in `before-ready/` (with `sha256.txt`).

**Review findings checked against the files.** Every blocker and major finding of both reviews (S1, S2, S3, C1) and every minor one on reproducibility, identity checks or the decision rule (S4, S8, S9, C2 to C9, C13) was checked in the present `run.R`, `verdict.R`, `crosscheck.R` and `protocol.md`. All are dealt with, except the parts the repair declared in section 2 (S2 by direction rather than by J; C1 no stop on a moved HEAD; C6 no frozen `design_md5`). Those stay questions for the maintainer; C1's "run from a frozen copy" is now met by the frozen copy below.

**Changes.**

1. `verdict.R` accepts the full run as `--out=<folder or cells.csv>` as well as the bare argument (the critic found that only the bare form worked, while gate 5's message prints the `--out=` form). Exactly one of the two must be given; both together, or neither, give the usage error. Nothing else in `verdict.R` changed. New sha256 `2693de02ee6f58c47853f0af1073f8e46c0c5c10bf4f22fc3e12889a8dd3b108` (was `2b26801d...`).
2. `FREEZE-sha256.txt` renewed for `verdict.R`; it now also says that the package fingerprint is recorded, not enforced, and that the frozen copy matches it.
3. `dev3/test-verdict.R`: copy of `dev2/test-verdict.R` with six checks of the `--out=` form added (same verdict and identical output as the bare form; `--out=<cells.csv>`; both forms together refused; no folder refused; pilot output refused in the `--out=` form). Run after the change: 60 checks passed, hand-made tables deleted (`dev3/test-verdict-console.txt`).
4. No change to `protocol.md`, `run.R` or `crosscheck.R`. No threshold, cell, procedure or rule changed.

**Pilot from the frozen package copy.** `run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=.../REV-056/pilot-freeze --mode=pilot --cores=2`: exit 0, 38 of 38 cells, 0 warnings, 0 non-finite t, fast path against package path 6.3e-16, 50 s wall (`dev2/pilot-freeze-console.txt`). Package source fingerprint `sha256:f072ffbe0eee72242905851b6a0b3acfaf8e1e6dc408f72939566f7cd1864c35`, the value recorded in `FREEZE-sha256.txt`. `cells.csv` md5 `357b68e0e4016a4c2564b8b7bbd94043`, byte-identical to `pilot2/cells.csv`. `crosscheck.R --out=pilot-freeze` passed (cells 269 and 1609). `verdict.R` refuses this pilot output with exit status 1, in the bare form and in the `--out=` form (`dev3/verdict-pilot-freeze-*.txt`).

**Section 8 standard, quantified (question for the maintainer; the standard is unchanged).** A shortfall is defined by a mix: the arm fails its criterion by point estimate, the oracle passes by point estimate, and the two differ by more than 3 MC SEs of their paired difference. It is not "beyond a Monte Carlo band around the threshold"; the clear count of `verdict.R` (both beyond / inside the threshold by 3 of their own MC SEs) is printed but does not decide. `dev3/shortfall-chance.R` (`dev3/shortfall-chance-console.txt`) estimates, from the 76 pilot comparisons per arm and the pilot MC SEs scaled to 4,000 replications, the chance of a shortfall by Monte Carlo error alone when an arm is in truth exactly as good as the oracle: about 6e-5 per comparison on average (up to about 1.4e-3 for a comparison whose true value sits on .95 or .075; at most .00135 by the normal bound). Over 4,968 comparisons that is about 0.26 to 0.35 expected spurious shortfalls per arm, so P(at least one) is about .23 (`dle`), .26 (`dlp`) and .29 (`dl`). At J = 1 `dlp` and `dl` are the same computation, so one spurious J = 1 shortfall counts against both and moves the proposal to "tau has no default". The worst case, every comparison on a threshold and independent, gives .9988. Rough: 76 pilot comparisons, 500 replications as truth, normal approximation, independence across comparisons.

**Proposed register amendment for REV-056** (section 7, item 3 above, plus the operational rule as `verdict.R` applies it):

> Operational rule (protocol.md sections 7.2 to 7.6, frozen 2026-12-18). The rule is applied to the 1,656 simulated cells with true tau > 0, to the log-score gain and to the CRPS gain, with the cluster-robust t test of `summary()` on G - 1 df: sample clusters at J = 1 relation, relation clusters at J = 8. In a cell that is not a null for the score, a procedure fails if its sign agreement is below .95. In a constructed null cell, a procedure fails if its rejection rate is below .025 or above .075. Pass and fail are decided on point estimates from 4,000 replications. A trigger is a comparison in which tau = 0 fails and the per-relation DL estimate from the scored samples does not. A trigger is confirmed if the two differ on the metric by more than 3 Monte Carlo SEs of their paired difference. One confirmed trigger fires the rule. If there are only unconfirmed triggers, those cells are rerun at 60,000 replications; a confirmed trigger there fires the rule, otherwise it does not fire. No verdict is given unless five validity gates hold (run identity, fast path equals package path, default equals oracle at tau = 0, mirror symmetry, independent cross-check). Departures from the register's wording: the factor J in {1, 8} and the constructed null cells were added; both scores are tested; the Monte Carlo confirmation step and the single follow-up were added (a difference below about .004 that stays unconfirmed at 60,000 replications counts as no trigger, which favours the default); the validity gates were added; 4,000 replications were chosen. Outcome A is expected from the exact expectations (552 of 1,368 log comparisons have the wrong expected sign under tau = 0) and from DL's behaviour in the decisive cells in a reviewer's small runs; the run is made for the choice of remedy and for the size of the problem by cell. With equal stated SDs no clear trigger is predicted. Under outcome A the choice of remedy follows protocol.md section 8, which is a proposal for the maintainer, not part of the rule.
