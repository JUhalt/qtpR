# SIM-012 notes

Test: do the size results for `qtp_progress()` hold when the simulated literature has publication selection and growing precision? Protocol: `protocol.md`. No full run has been made. No result exists.

## 1. Order of work

- **2026-12-11.** A first designer wrote `protocol.md`, `run.R`, `verdict.R` and `crosscheck.R`, hashed them (19:40), ran two pilots (19:41 and 19:47), and was cut off by an outage at about 19:51. There was no NOTES.md.
- **2026-12-18, continuation.** It copied the folder to `interrupted/`, read every file and the package code they call, fixed ten points (section 2), hashed the files (`prepilot/sha256.txt`), and ran the pilot afresh into `pilot/`.
- **2026-12-18, two reviews.** A statistics review and a code review read that version. Their working files are in `review-stats/` and `review-code/`. They were not changed here.
- **2026-12-18, repair (this version).**
  1. Copied `protocol.md`, `run.R`, `verdict.R`, `NOTES.md`, `crosscheck.R`, `design-values.R` and `design-values.txt` to `before-repair/` (hashes in `before-repair-sha256.txt`; they equal the hashes the earlier NOTES.md recorded).
  2. Checked every finding again: by numerical integration (`design-values.R`), by reading the package code, and by reading the old scripts (section 3).
  3. Fixed the decision rule in the protocol and the scripts before any run of the new code.
  4. Ran the pilot into `pilot2/` and the confirmations of section 8.
- **What was read of any pilot, old or new.** Timings, the layout of `cells.csv`, counts of errors and warnings, generator checks, hashes, and equality between runs. No rejection rate, gain or other result was printed or read, at any time. The scripts that compare runs print no result value. `run.R` prints rates in full mode only.
- **No pilot result shaped the rule.** Every threshold, factor and cell of the repair comes from the reviews' arguments, from numerical integration of the data-generating process, or from the package code.

## 2. What the continuation had found in the interrupted files (kept for the record)

| # | Finding | What was done |
|---|---|---|
| 1 | `protocol.md` said 4,000 programs per cell; the scripts said 10,000. The scripts were changed after the first pilot and the protocol was not. | Resolved to 10,000 everywhere. The protocol header now says that this raise lies outside the pre-pilot rule. |
| 2 | Section 10 of the protocol held a placeholder for the timing. | Filled from the pilot. |
| 3 | `run.R` created the output folder before it checked that the folder is outside the package source. | The check comes first and ignores letter case. See section 9 for what this bug did during testing. |
| 4 | `run.R` kept the warnings of `qtp_reviews()` only. | One handler covers all four calls. |
| 5 | No check that growth is applied as the protocol says. | Check 5. |
| 6 | `verdict.R` did not check that the cells of the file are those of the protocol. | It does. |
| 7 | `crosscheck.R` compared the SD of the null draws with a normal-theory standard error. The null gains have kurtosis 7 to 13. | The SE of the SD uses the kurtosis of the draws. |
| 8 | `crosscheck.R` did not tie its numbers to what `run.R` stores. | It compares the stored gains and rejection indicators with the recomputed ones. Its text reports agreement only. |
| 9 | The protocol named commit a9ca985. | The code is now named by its fingerprint. |
| 10 | Section 7 did not say how to read an exceeding cell with selection and growth when selection alone or growth alone also exceeds. | Attribution lines (now qualification 1 of section 7, step 4). |

## 3. The reviews, finding by finding

"S" is the statistics review, "C" the code review. Each finding was checked here before it was acted on.

| # | Severity | Finding (short) | Own check | What was done |
|---|---|---|---|---|
| S1 | major | The sign of estimate minus .075 decides; no second stage; rates near .075 compound over many rates. | Exact binomial probabilities recomputed (`design-values.txt`, part 6): .025 at a true .07, .033 at .08, as the review says. | Two-stage rule with 3 Monte Carlo SEs and an INDETERMINATE outcome with a fixed action (protocol 7, steps 1, 2 and 4; section 8). Its error rates are in `design-values.txt`, part 7. `run.R --stage=2`; `verdict.R` pools. |
| S2 | major | The anchor of the growth trend (2015) is a free choice that sets the size of the fading bias. | Integration gives falls of .034, .059, .083 (w = .2) and .019, .029, .033 (w = .5) for anchors 2000, 2015, 2030 (`design-values.txt`, part 3). `R/simulate-reviews.R` anchors its trends at `years[1]` (lines 132, 142). 32% of the SEs of 2000 to 2007 exceed .156 with anchor 2015 (`repair/tpb-check.txt`). | Cells 11, 12, 13 with anchor 2000. They count like the cells anchored at 2015. SE ranges are in `cells.csv` and in every documented sentence. |
| S3 | major | The cells depart little from "SE unrelated to effect"; a non-firing verdict would be a warrant that does not cover the register's worry. | Integration gives cor(estimate, 1/SE^2) of -.09, -.09, -.18, -.19, -.01, -.01, -.09, -.10 for cells 3 to 10, as the review's simulation does; -.28 at w = 0, mu = .30; -.43 at w = 0, mu = .20. TPB: -.005 with the SE. | The correlations are stored per program and stated in the protocol (3.6). Section 8, row 1, states the warrant by the induced correlation and says that -.45 was not reached. Cell 14 (mu = .20, w = .05, -.34) added, reported only. |
| S4 | major | The action (issue #12) is issued whichever rate exceeds, but a reference enters only one of the three tests; no bias-adjusted reference is run. | Read `R/progress.R`: reference only at lines 458 to 463 and 721 to 726; pairs and relation at 603 to 610 and 728 to 742. `tools/literature-2026-12-06.md`, line 51, defines issue #12. | `verdict.R` names the tests that exceed in each cell and prints the note of section 8. The register's action is kept. |
| S5 | minor | Four choices that decide the outcome were left "for the maintainer" with no deadline. | NOTES.md of the earlier version, section 9. | All four are now decided in the protocol (section 6 below, items 1 to 4) and listed again in section 10 for the maintainer to confirm before the full run. See section 4, item 1. |
| S6 | minor | The control band is wide; a cell can fire without differing from the control. | Read old `verdict.R`: the control passed on the band alone. | Qualification 2, and a finding when the control is more than 3 Monte Carlo SEs from .04995 (protocol 7, steps 1 and 4). The absolute threshold is kept. |
| S7 | minor | Branch B asserts a cause without checking its premise; in cell 8 the estimates do not fall; the test is two-sided. | `design-values.txt`: cell 8 falls by .0030 (pooled .0037). | Premise check: fall of the pooled published mean of at least .01 by design, and `rel_excess` positive by more than 3 Monte Carlo SEs. Otherwise a neutral sentence. |
| S8 | minor | Selection also selects on true effects; "the true effect is stable" holds for conducted studies only; theta was not stored. | Integration and a seeded draw of 4 million studies: .3245 in 2000 and .3114 in 2030 in cell 6 (`design-values.txt`, parts 2 and 5). | theta is stored; `pubtheta*` metrics; `true_pub_theta_*` in `cells.csv`; check 6; wording "the mean effect over conducted studies is stable". |
| S9 | minor | With growing n the SE tercile is largely a year stratum. | Integration: cor(SE, year) is -.55 to -.59 in the growth cells. | Strata by the tercile of the base SE, from `progress$gains` (no second call); check 7 shows the code equals `progress$strata` for the same moderator. Both are reported. |
| S10 | minor | Pooled rates are not "the more conservative reading": a single pair or review can exceed while the pooled rate does not. | Arithmetic: .095 and .050 give .0725. | The claim is dropped (section 5, item 1). `verdict.R` lists single pair and review rates above .075 in cells that do not exceed. The three pooled rates stay the rule. |
| S note | note | The raise to 10,000 lies outside the pre-pilot rule. | The pre-pilot protocol allowed only a cut. | Said in the protocol header. |
| S note | note | (1) 1,000 draws is not the default; (2) the TPB slope is by all years; (3) the form of the cited selection design is unchecked. | Sizes 50/1001 and 100/2001. Slopes .016, .034, .048, .092 recomputed (`repair/tpb-check.txt`). | Protocol 5, 3.5 and 3.4. |
| C1 | major | With D alone, `verdict.R` printed the warrant proposal and the defect report together. | Read old `verdict.R`, lines 222 to 226: the else branch did not test D. | The warrant is proposed only when the rule does not fire and D does not hold. Fixtures 07, 08, 17, 63. |
| C2 | minor | Up to 1% failed programs were tolerated with no bound on their effect. | Arithmetic: (.070 × 9900 + 100) / 10000 = .0793. | Step 0 computes both bounds and gives no verdict if a status could move. Fixtures 21, 22. The optional extra pilot was not run (section 4, item 2). |
| C3 | minor | `cells.csv` was not reproducible (timing columns); no hashes. | The review's md5s differ between runs of the same seeds. | Run times moved to `timing.csv`. Hashes in the manifest and in the output of `verdict.R`. Confirmed: a resumed run gave a byte-identical `cells.csv` (section 8). |
| C4 | minor | Full mode did not pin the code; workers were not compared. | Read old `main()`. | Expected version and fingerprint in `run.R`, `verdict.R` and the protocol. Full mode stops on other code or on modified package files. Each worker reports its fingerprint. Tested (`repair/logs/test-pin.log`). |
| C5 | minor | A program lacking one pair or review still counted in the pooled rate. | Read old `derive()`: `na.rm = TRUE`. | A pooled rate is missing when one of its tests is missing. `verdict.R` also requires each single test on at least 99% of the programs. Tested on stubs (`repair/logs/test-internals.log`); fixture 24. |
| C6 | minor | Warnings and error messages were visible only inside the cell files. | Read old `run_cell()` and the manifest. | Counted in `cells.csv` (`warned_programs`, `warning_kinds`); kinds and first errors printed to the console and the manifest. Tested on stubs. |
| C7 | minor | A stale `cells.csv` survived an incomplete folder. | Read old `main()`. | It is deleted when a cell is missing or is run again, and written through a temporary file. Tested (section 8). |
| C8 | minor | Four decimals hide by how much a rate exceeds. | - | Five decimals for primary rates. |
| C9 | minor | Step 0 did not check draws, alpha or tau; CONTROL FAILED ended with exit status 0. **The text of this finding was cut off in the task that reached the repair** (after "Fixtures 21, 23 and 24 ("). | The review's fixture folder shows that 21, 23 and 24 are control failures with exit status 0. | Step 0 checks draws, alpha, tau, base seed, anchor, package version, fingerprint and the md5 of `run.R`. Exit statuses 0, 1, 2 and 3. Fixtures 11, 12c, 27, 28, 29, 58. Anything the cut-off text asked beyond this was not seen (section 4, item 3). |

Also done after reading the code review's fixture folder: a missing count of failed programs gives a clear message, not an R error (fixture 57); a comparison at the threshold allows 1e-9 for floating-point error, in both scripts.

## 4. Findings not acted on, or acted on in part

1. **S5, in part.** The review asks to "record the maintainer's decision on each item". The repair cannot make the maintainer's decision. It did the part it can: each choice is now fixed in the protocol, implemented, and hashed, so that nothing is left open at the time of the run. The four items are listed in section 10 for the maintainer to confirm or change **before** the full run. A change after the run would be a deviation.
2. **C2, optional part.** The review suggests running a few hundred programs of cells 9 and 10 under the pilot seed to bound the failure rate. Not done. Reason: the pilot may use about 10 minutes of compute, and the repair used about 9 (section 9). It is also no longer needed for a safe verdict: step 0 now refuses a verdict whenever failed programs could move a status, whatever their number. The failure rate is still known only to be below about 2% (0 of 168 distinct pilot programs, plus 12 of stage 2).
3. **C9, the cut-off part.** See the table. If the cut-off text, or a finding after it, asked for more, it was not acted on because it was not seen.
4. **Full-size generator checks.** Not rerun at full size (4 to 7 minutes on one core, outside the pilot budget). What is known is in protocol section 10: both reviews passed the 41 checks of the earlier design under the full run's seed; the batches of cells 1 to 10 are the same draws now; checks 1, 4 and 7 pass under the full run's seeds; 36 conditions are new and have a chance of about .002 of one false stop.

Nothing else was declined. No finding was judged wrong. One "checked" statement of the statistics review needs a correction, which makes its finding no weaker: location invariance does not hold exactly for the draw-dependent quantities (section 11).

## 5. Ambiguities resolved

The register is silent on each point.

1. **Which rejection rate.** `p_stable_crps` appears in three tables. All three count: review pairs, reviews against the reference, relation level. They mirror the trio the register row cites from the validation study. This is not the most severe reading: the rates are pooled over the two pairs and over the three reviews, and a single test can exceed while its pooled rate does not. The verdict lists such tests; they do not decide.
2. **"Exceeds .075".** A rate exceeds when it is above .075 by more than 3 Monte Carlo SEs, and does not exceed when it is below by more than 3. A cell in between gets a second stage, and may end INDETERMINATE. The earlier version compared the estimate itself.
3. **Selection.** A study with z >= 1.96 in the expected direction is always published. Every other study, wrong-signed significant ones included, is published with probability w. The register writes "for p > .05".
4. **Growth.** Deterministic: the SE of year t is the base SE times 1.05^(-(t - anchor)/2). Two anchors are run: 2015 (the average precision stays near the default's) and 2000 (the package's convention; the first review sees the default's SEs). Both count.
5. **Unpublished studies.** Replaced by a new study of the same year until the slot is filled. Every program has 93 published samples.
6. **True effect.** The generator's default .30 decides. .10 is an added level, reported beside. .20 occurs in cell 14 only.
7. **Selection without growth.** If such a cell exceeds, the rule fires, with a sentence of its own, because the register's sentence would be false there (the literature does not change).
8. **Growth without selection.** Branch D, with its own action. It does not fire the register's rule, whose action (bias-adjusted references) does not address it. Read literally, "if rejection exceeds .075" would cover it; the statistics review reads the register as here.
9. **Control.** Each of the three rates of cell 1 must lie in [.025, .075], by estimate. A rate near a limit gets the second stage first.
10. **When the register's sentence applies.** Only when its premise holds: the published mean falls by at least .01 (a tenth of tau) by design, and the excess gain is positive by more than 3 Monte Carlo SEs. The cutoff .01 was fixed from the design values alone: the falls are .016 to .047 in the cells that decide and .004 in cell 8.
11. **SE terciles.** Thirds of the 93 published samples of a program, and thirds of their base SEs.
12. **Shares of the decomposition.** Ratios of cell means, with delta-method SEs. They can be unstable under a stable effect. Reported only.
13. **Null draws.** 1,000, as in `tools/review-simulation.R`. The function's default is 2,000; the size is the same.

## 6. Deviations from the register's proposed test

| # | Register | Here | Reason | Cost |
|---|---|---|---|---|
| 1 | 400 programs per cell | 10,000, and 40,000 more in cells that are not settled | With 400 the Monte Carlo SE at .075 is .013. A true rate of .06 would exceed with probability .09. With 10,000 and the point-estimate rule a true rate of .07 still exceeded with probability .025 per rate. | About 2 to 3.5 hours on 10 cores, and 0.6 to 1 hour per cell of stage 2. |
| 2 | "if rejection exceeds .075" | Exceeds by more than 3 Monte Carlo SEs; INDETERMINATE when 50,000 programs cannot tell | Statistics review, finding 1. The register does not say how Monte Carlo error enters. | A true rate between about .0715 and .0785 mostly ends INDETERMINATE: the register's action is then not triggered and the warrant is not recorded. |
| 3 | One anchor implied, none named | Growth cells with anchor 2015 and with anchor 2000; both count | Statistics review, finding 2. | 3 more cells. The rule can fire from either anchor. |
| 4 | Selection and growth crossed with a stable effect (one effect size implied) | A second effect size, mu = .10 (cells 7 to 10), **reported beside the verdict** | At mu = .30 selection removes 12 to 19% of studies; at .10 it removes 36 to 58%. In the earlier version these cells could fire the rule; the statistics review (finding 5) reads that as widening the register's rule. | 4 more cells. They no longer decide. |
| 5 | - | Cell 14 (mu = .20, w = .05), reported only | Statistics review, finding 3: a dependence nearer the -.45 the register cites. | 1 more cell. |
| 6 | Weight for p > .05 | Weight for every result that is not significant in the expected direction | It selects at least as hard. The register's wording allows both. | Almost none at mu = .30 (.0002 to .0005 of studies). |
| 7 | One rule, one action | Branches B, C and D; a control step; a usability step; a premise check for the register's sentence; qualifications | Every outcome needs a defined reading, and the register's sentence names a cause. | None for the register's case when its premise holds. |
| 8 | "p_stable_crps rejection" | Three pooled rates; a cell exceeds if any of them does | Ambiguity 1. | The rule fires more easily than with one rate, less easily than with single tests. |
| 9 | Not stated | 1,000 null draws, package defaults otherwise | As in the existing size study. | Attainable size .04995. |
| 10 | Stratum gains by SE tercile | Also by the tercile of the base SE | Statistics review, finding 9. | None. |

No level of the register's design was cut.

**Changes of the operational rule made by the repair** (all before any full run): items 1 (second stage), 2, 3, 4 (which cells decide) and 7 (premise check, qualifications) above; and step 0 (failure bounds, checks of the input). They are listed in the protocol's last section.

## 7. Run-time measurements

| Run | Cores | Programs | Seconds per program | Whole run |
|---|---|---|---|---|
| Pilots of 2026-12-11 (logs under `interrupted/scratch/`) | 2 | 120 | 0.52 (cells 2 to 10) | not recorded |
| Pilot of 2026-12-18, 14:36 (`scratch/pilot-before-out-fix/`) | 2 | 120 | 0.60 | 129 s |
| Pilot of 2026-12-18, 15:11 (`pilot/`) | 2 | 120 | 0.58 (0.44 to 0.75) | 213 s, of which 128 s start-up |
| **Pilot after the repair, 2026-12-18, 16:56 (`pilot2/`)** | 2 | 168 | 0.34 (cells 2 to 14; cell means 0.31 to 0.37) | 108 s: about 55 s start-up, 44 s for the 14 cells |
| Cell 6 alone, after the repair | 1 | 12 | 0.33 | 49 s |
| Stage 2 of the pilot, cells 2 and 6 | 2 | 12 | 0.34 (cell 6) | 18 s |

- The first programs of each worker take 2 to 4 s (start-up). Cell 1 carries this in stage 1, so it is left out of the mean.
- The per-program code is the same in all pilots (the per-program numbers of cells 1 to 10 are identical; section 8). The differences in speed are the machine's load.
- **Projection, stage 1, 10 cores.** 140,000 × seconds per program / 10 × 1.5. With 0.34 s: 2.0 hours. With 0.60 s, the slowest pilot: 3.5 hours. The factor 1.5 is from SUPPLEMENT-REVIEWS-ARM.md, section 3.4. The scaling from 2 to 10 workers was not measured, because a pilot may use 2 cores.
- **Stage 2.** 40,000 × seconds per program / 10 × 1.5 per flagged cell: 0.6 hours (0.34 s) to 1.0 hour (0.60 s).
- Within the 4-hour aim for stage 1 at either speed. 10,000 programs per cell stands.

## 8. What the pilot after the repair showed about the code

All with the final `run.R` (md5 `ba5e981c039ee762a279d3fde419fd61`). Logs are in `repair/logs/`.

- **It ran clean.** 14 cells × 12 programs, no failed program, no warning, no issue raised by `qtp_reviews()`. All 80 generator checks passed (`pilot2/checks.txt`).
- `cells.csv` has 14 rows and 423 columns: 33 design columns and 130 metrics, each with `_mcse` and `_n`. No metric is missing in any cell. Only the high SE tercile of the later pair has fewer programs than the cell (it is empty in some programs with growing n).
- Every output file carries `mode = pilot`.
- **A rerun skipped all 14 cells** (8 s) and left `cells.csv` unchanged.
- **One cell alone reproduces.** Cell 6 on one core gave the same per-program numbers as in `pilot2/` on two cores (same md5 of the results, `4be5f5a3a1c15f36d145bfdad32cd01b`).
- **The simulation is unchanged for the old cells.** For cells 1 to 10 the 77 quantities that the earlier `run.R` stored are identical, program by program, in `pilot/` and `pilot2/` (`repair/compare-runs.R`).
- **Resuming.** With one cell file deleted, `cells.csv` was removed at once and the manifest said so. The next run computed that cell only. The new `cells.csv` is byte-identical to that of `pilot2/` (md5 `1237f78ac1b3f6a36dbc6abc18ebb61e`).
- **Stage 2.** In pilot mode it refuses to run without `--cells`. With `--cells=2,6` it ran both cells through the workers and wrote `stage2.csv`, which names the md5 of `cells.csv`. `cells.csv` was not changed.
- **Stage 2 in full mode.** The branch that finds its cells from `cells.csv` was run on a fabricated full-mode folder: the pilot's cell files relabelled, with made-up primary rates (cell 4 near the threshold), 2 programs and a test seed that no run uses. It named cell 4, ran it alone and wrote `stage2.csv` (`repair/test-stage2-full.R`, `repair/logs/test-stage2-full.log`). No seed of the full run was used.
- **`verdict.R` refused the pilot output** (exit status 1, "from a pilot run").
- **`verdict.R` on hand-made full-mode files.** 65 cases with made-up rates, built on the layout of `pilot2/cells.csv` (`repair/verdict-fixtures.R`; files and outputs in `repair/verdict-fixtures/`, overview in `summary.txt`). Each case states the exit status and the text that section 7 requires, and the script compares. All 65 are as required. They cover: nominal; B with the premise met and not met; C; B with its matching C; B with D; D alone (both anchors); D indeterminate; extension alone; anchor 2000; control failed; control near a limit, before and after stage 2; stage 2 required; stage 2 ending above, below and indeterminate; exactly .075; exactly 3 Monte Carlo SEs; not distinguished from the control; only the pair test above; a hidden single test; failure bounds; too many failures; a thin single test; conservative rates; cell 14; shuffled rows; and 24 unusable inputs (pilot or mixed mode, wrong programs, draws, alpha, seed, package code, `run.R`, cells, weight, anchor, missing values, a foreign or incomplete `stage2.csv`).
- **The two scripts agree on stage 2.** For every case, the cells that `run.R` sends to stage 2 are those `verdict.R` names.
- **The code pin.** With a wrong expected fingerprint, full mode stopped before any check or program (`repair/logs/test-pin.log`).
- **Internals on stubs** (`repair/logs/test-internals.log`): failed programs, programs with warnings, kinds of warning, and the count of programs behind a pooled rate.
- **The package source was not changed.** `git status --porcelain --ignored` was empty after the runs. HEAD moved from e0c31f2 to 5ae7789 during the day through someone else's commit (data and tools files); the code fingerprint is the same.

## 9. Cross-check, compute used, and one incident

**Cross-check** (`crosscheck.R`, output in `crosscheck-pilot2/`; the earlier output is in `crosscheck/`). The stable-effect test of the two review pairs was recomputed with independent base-R code for the 12 pilot programs of cells 1, 6 and 13 (72 tests): its own DL tau, commitment variance, normal CRPS and 4,000 null draws.

- Observed gain and precision-only expectation: equal to 1e-9 in 72 of 72.
- Mean and SD of the null draws, and p-values: within 4 Monte Carlo SEs in 72 of 72.
- Decision at .05: the same in 72 of 72.
- The gains and rejection indicators stored by `run.R`: equal to the recomputed package values in 72 of 72.
- One line of `crosscheck.R` was changed in the repair: it passes the cell's anchor to the generator. Without it cell 13 would have been generated with the wrong anchor.
- Not cross-checked independently: the reviews-against-reference test and the relation-level test.

**Compute of the repair.** Never more than 2 cores. About 9 minutes of wall time with the package loaded: development runs of 2 programs per cell (about 3 minutes), the pilot (108 s), the rerun, stage 2, cell 6 alone, the resumed run, the cross-check, and the three deterministic checks under the full run's seeds. `design-values.R` (integration in base R, no program) takes about one minute. The verdict fixtures load no package.

**The earlier continuation** used about 16 minutes, above the 10 asked for; its NOTES.md (in `before-repair/`) explains why.

**Incident of the earlier continuation.** To test that `run.R` refuses an output folder inside the package source, it was called once with `--out=<repository>/zzz-should-not-exist`. Because of finding 3 of section 2 the old code created that empty folder before refusing. The folder was removed at once. Nothing else in the repository was touched. The repair wrote nothing to the repository.

## 10. For the maintainer to decide, before the full run

The protocol fixes each point one way. A change is free before the run and a deviation after it.

1. **Which cells decide.** Now: cells 3, 4, 5, 6, 12, 13. The cells at mu = .10 are reported beside. To let them fire the rule, add 7 to 10 to `register_cells` in `verdict.R` and to `stage2_test_cells` in both scripts.
2. **Branch D.** Now: its own action; it does not fire the register's rule.
3. **Do the cells with anchor 2000 count?** Now: yes, like those with anchor 2015.
4. **The action when the verdict is INDETERMINATE.** Now: document the rates as at the upper limit of the liberal band; no priority for issue #12 from this run; warrant not recorded; no further programs.
5. **The cutoff .01** for "the published mean falls" in the premise of the register's sentence.
6. **Cell 14.** Now: run and reported only. It costs about 7% of the run time.
7. **10,000 programs per cell.** The protocol hashed before the first pilot said 4,000. The raise lies outside its rule.
8. **Issue #12.** The repair took its content from `tools/literature-2026-12-06.md`, line 51 ("Moderated and small-study-adjusted references"). The issue itself could not be read.
9. **The cited selection design.** The paper could not be consulted (no web access). The protocol makes no claim about its form.
10. **A failed generator check at the start of the full run** (chance about .002): the cause is examined; a chance failure is settled by a new base seed, recorded as a deviation.
11. **Running several tests at once.** The projection assumes this test has 10 cores to itself.
12. **The package point of section 11.**

## 11. A package point found during the repair

- **What.** `progress_draw_theta()` in `R/progress.R` adds residual noise to the null draw of a review when `isTRUE(theta$resid_var > 0)`, with no tolerance. For a published review whose own tau and k are used, that variance is 0 in exact arithmetic. It comes out as exactly 0 or as about 1e-19 (`repair/dev-residvar.R`). When it is positive, one more `rnorm()` per chunk is consumed, with an SD of about 3e-10.
- **Effect.** None on the distribution of the null draws, so none on the validity of the test. But the null draws under a fixed seed then depend on rounding. A development run showed it: the same program at mu = .30 and at mu = .10 (one seed, no selection) had equal data-dependent quantities to 1e-16 and different means of the null draws (by up to 7e-5) in cells 2 and 11.
- **Consequences here.** Check 4 compares the draw-free quantities only and reports whether the draws were the same. Exact reproduction of `cells.csv` is claimed for the same machine, R build and code only (protocol section 9). The statistics review's "checked" note that location invariance holds for cell 2 with a largest gap of 4e-12 was true for its seed; it is not true for every seed.
- **Proposal for the maintainer** (not part of this test): compare `resid_var` with a small tolerance relative to the review's variance, or always consume the draw. This would change the null draws of existing results at fixed seeds, so it belongs in its own change.

## 12. Files

| File | What it is |
|---|---|
| `protocol.md` | The protocol; its last section lists the changes after review |
| `run.R` | The simulation. `--repo`, `--out`, `--mode=pilot` or `full`, optional `--cores`, `--cells`, `--stage=1` or `2` |
| `verdict.R` | The decision rule, applied to a full run's `cells.csv` (and `stage2.csv`). Exit status 0, 1, 2 or 3 |
| `crosscheck.R`, `crosscheck-pilot2/` | Independent recomputation and its output for `pilot2/` (`crosscheck/`: the earlier output) |
| `design-values.R`, `design-values.txt` | What the data-generating process and the two-stage rule imply; no result of any run |
| `pilot2/` | The pilot after the repair (mode = pilot), with a pilot stage 2 of cells 2 and 6 |
| `repair/` | Scripts and logs of the repair: verdict fixtures, comparisons between runs, tests of internals and of the code pin, TPB check |
| `before-repair/`, `before-repair-sha256.txt` | The version the reviews read |
| `review-stats/`, `review-code/` | The reviewers' working files, unchanged |
| `pilot/`, `prepilot/`, `interrupted/`, `interrupted-sha256.txt` | The earlier pilot, the pre-pilot hashes, and the interrupted work of 2026-12-11 |
| `scratch/` | Logs and development output: the development runs of the repair (`dev-out/`, `dev-fixtures/`), cell 6 alone, the resumed run, earlier scratch files |

sha256 of the final files:

```
a9f17e8511bfe0bb2668842cd9a1ddd32b503f3e7283da02ac323a6270ffc64a  protocol.md
5f4f82fa8c76dd9463105dab80f0e4c7b478c5d784cf2240d10f3de4de371016  run.R
e8f1ada974d17242c55225b7900650bf07559626af5e52c75491f29015b43323  verdict.R
a5aa1a6891590a4f8533fe43589af289d35330feea988e818d8b3a8423a42093  crosscheck.R
6d6a9d54beb4f453d29f143028530f533f2d9c108adb6c6634caede0cc18bd17  design-values.R
854cc810233756d6324ce1b91b2cee417307d4a3aac08c5df81bb881cf16af6b  design-values.txt
```

Full run, when the maintainer starts it:

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10
Rscript verdict.R <out>
```

If `verdict.R` answers STAGE 2 REQUIRED:

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --stage=2 --cores=10
Rscript verdict.R <out>
```

`<repo>` is the package source, `<out>` a new empty folder outside it.

## 13. Make-ready pass, 2026-12-18

No change to `protocol.md`, `run.R`, `verdict.R` or `crosscheck.R` (so no `before-ready/` copy was needed). Hashes as at the end of this pass (md5): `protocol.md` dfc5710b02fc2d93abca0eddef3f0373, `run.R` ba5e981c039ee762a279d3fde419fd61 (the value pinned in `verdict.R` and `protocol.md`), `verdict.R` fbbe0a7ccc852dc568c66346ee5fe2e9, `crosscheck.R` a65889614766584b74319442274b078e. Working files are in `make-ready/`.

- **Both reviews were read in full** (from wf-results.json, not the cut-off text the repair saw). Every blocker and major finding is dealt with in the current files. The cut-off part of C9 asked that `verdict.R` print the base seed and *not refuse* another base seed, because a rerun under a new seed is foreseen. `verdict.R` refuses any base seed other than 512000000; a reseed also changes `run.R` and its pinned md5, so it is in any case a recorded deviation with new pins. Left as it is; listed for the maintainer.
- **Not dealt with (minor or note):** C10 (secondary rates carry no "differs from control" mark although protocol section 6 says rates are compared with the control; section 6 still promises a relation-level null mean, which the package does not provide); the robustness notes of the code review (`file.rename()` results unchecked; `invocations.txt` and the manifest written only at the end of an invocation; the R version is not part of the cell signature, so a resume under another R build would be accepted although exact reproduction holds only on the same build, section 11; orphan `.part` files not removed; full mode prints per-cell rates as cells finish).
- **Frozen copy.** `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg` has version 0.0.1.9006 and code fingerprint e1aaef2710d7cae1fd12c9c11de36fae, the pinned values (`make-ready/fingerprint.R`). It is not a git repository, so `run.R` records the git state as "unknown (git not available)" and its stop on modified files under `R/`, `NAMESPACE`, `DESCRIPTION` cannot act; the fingerprint pin (R/ and NAMESPACE) and the version string still act.
- **Pilot from the frozen copy** into `pilot-freeze/` (2 cores, 60 s wall): exit 0, 80 of 80 generator checks ok, 14 cells x 12 programs, no failed program, no warning. Its `cells.csv` is byte-identical to that of `pilot2/` (md5 1237f78ac1b3f6a36dbc6abc18ebb61e). `verdict.R` refuses it (exit 1, "from a pilot run"; `make-ready/verdict-on-pilot-freeze.txt`).
- **Independence of the number of cores** (the critic's point). Cells 2 and 6 were run with `--cells=2,6` on 1 core (`make-ready/cores-1/`, serial `lapply`) and on 2 cores (`make-ready/cores-2/`, `parLapplyLB` with chunks of 4), and compared with `pilot-freeze/` (2 cores, all cells): the per-program results, the `cells.csv` rows (423 columns, no timing column) and their CSV md5 are identical in all three (`make-ready/compare-cores.R`, `.txt`). Every program calls `RNGkind()` and `set.seed(base + 100000 x cell + replication)` itself, so its seed is a function of cell and replication only. No change was needed. The remaining limit is the one of section 11: exact reproduction across machines or R builds is not claimed.
- **Verdict fixtures rerun** against the current scripts with the `pilot-freeze/` layout (`repair/verdict-fixtures.R`, output in `make-ready/verdict-fixtures/`): 65 cases, all as required.
- Nothing was read of any rate, gain or other result.

### Proposed register amendment (SIM-012)

No earlier section of this file proposed register text. Proposed, stating the rule as `verdict.R` applies it, with each departure from the register's wording named:

> SIM-012, operational rule (amended 2026-12-18 before any full run). The test simulates 14 cells of 10,000 programs each (the register proposed 400 per cell), with 1,000 null draws, alpha .05, base seed 512000000, qtpR 0.0.1.9006 with code fingerprint e1aaef2710d7cae1fd12c9c11de36fae, and the run.R whose md5 is ba5e981c039ee762a279d3fde419fd61. Selection publishes every study significant in the expected direction and every other study with probability w (the register writes "for p > .05"). Growth makes the SE of year t the base SE times 1.05^(-(t - anchor)/2), with anchor 2015 or 2000 (the register names no anchor). "Rejection" is read for three pooled rates of p_stable_crps < .05: the two review pairs, the three reviews against the reference, and the relation level; a cell exceeds when any one of them exceeds. No verdict is given when more than 1% of a cell's programs failed or when counting the failed programs as rejections or as non-rejections could change a status. The control cell (no selection, constant n) must have each rate inside [.025, .075]; otherwise the outcome is CONTROL FAILED and no other step applies. A rate exceeds .075 only when it is above .075 by more than 3 Monte Carlo SEs, and does not exceed only when it is below by more than 3 (the register compares the rate with .075 directly). A cell of the register's design that is neither gets 40,000 further programs under base seed 612000000 and is classed again on the pooled 50,000; a cell still unsettled is INDETERMINATE (the register has no second stage and no indeterminate outcome). The rule is decided by the six selection cells at mu = .30: weights .5 and .2 with constant n and with growing n from either anchor (cells 3, 4, 5, 6, 12, 13). Cells at mu = .10 and the cell at mu = .20 with weight .05 are reported beside the verdict and do not decide (the register names no effect size). The rule fires when at least one of the six cells exceeds. Then the behaviour is documented and bias-adjusted references (issue #12) are prioritised; the documentation names which of the three tests exceeded and states that a reference can change only the rate of the reviews against the reference. The register's sentence ("detects change in the published literature rather than in the true effect") is used only for a cell with selection and growing n whose pooled published mean falls by at least .01 by design and whose relation-level excess gain is positive by more than 3 Monte Carlo SEs; otherwise a neutral sentence is used (the register attaches its sentence to every exceedance). When none of the six exceeds and at least one is indeterminate, the outcome is INDETERMINATE: the rates are documented as at the upper limit of the liberal band, issue #12 gets no priority from this run, and no warrant is recorded. When all six do not exceed, the rule does not fire. Growing n without selection (cells 2 and 11) does not fire the rule (read literally, "if rejection exceeds .075" would include it); if it exceeds, the over-rejection under trending precision is documented and a defect report for the null model is opened. This run is recorded as the warrant of the row only when the rule does not fire and both cells of growing n without selection are below .075 by more than 3 Monte Carlo SEs (neither exceeding nor unsettled); the warrant then covers selection that induces a correlation of -.06 to -.19 between published estimate and 1/SE^2, not the -.45 the register cites.
