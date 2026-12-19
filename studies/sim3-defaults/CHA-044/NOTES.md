# CHA-044. Coverage verdict rule of `qtp_check()`: notes

Written 2026-12-18, after the repair that followed two independent reviews (statistics, code).
Package: qtpR 0.0.1.9006. The code under `R/`, `inst/`, `DESCRIPTION` and `NAMESPACE` is the same at commits a9ca985, e0c31f2 and 5ae7789 (checked with `git diff`). The pilot ran against 5ae7789 (branch `label-audit`), no uncommitted change in those paths.
No full run has been made. Section 5 says which final values of the full run have been seen all the same.

## 1. State of the work

| File or folder | State |
|---|---|
| `protocol.md` | Repaired. Sections 1 to 9 and the rule were written before the second pilot. The last part of section 10 was completed after it, from timing only. The last section lists the changes after review. |
| `run.R` | Repaired. Pilot ran clean. |
| `verdict.R` | Repaired. Refuses pilot output. Tested on 57 synthetic tables. |
| `before-repair/` | The four files as they were before the repair. |
| `pilot2/` | Pilot of the repaired code (26 cells, mode = pilot in every file). |
| `pilot2_attempt1/` | A first run of the same pilot, made before the last change to `run.R`, with its logs. Same numbers. |
| `pilot/` | The pilot of the first version (45 cells). Used here only for the regression comparison of section 6. |
| `checks/` | Scripts and logs of the checks in section 6. `checks/superseded/` has the scripts and logs that belong to the first version. `checks/protocol_at_pilot2.md` is the protocol as it stood when the pilot ran. |
| `interrupted/`, `scratch/` | Records of the first designer's unfinished work. Unchanged. |
| `review-stats/`, `review-code/` | The reviewers' working files. Not part of the test. Unchanged. |

To run the test:

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10
Rscript verdict.R --out=<out>
```

`<repo>` is the package source, `<out>` a new, empty folder. About 2 to 2.5 hours on this machine (section 7).

(Superseded by section 10, "Make-ready pass, 2026-12-18", which gives the current sums.) md5 sums of the design files as tested by the repair: `run.R` 4a374d73c583efed1b4bebcbfd85d8a3, `verdict.R` f812100ebb89ba1ddceec62c8ad64805, `protocol.md` bc27416bb328ba956c11407dada56546. The pilot's manifest shows another sum for `protocol.md` (17fa4220ba970ac17b1894904e04a91d), because the timing part of section 10 was written after the pilot. `run.R` writes all three into the manifest of the full run.

## 2. The review findings and what was done

Each finding was checked against the files before it was accepted. "Right" means the check confirmed it.

### Statistics review

| Finding | Judgment | Action |
|---|---|---|
| S1 (major). The only data-generating process has known loadings. In a fitted program tau is estimated from the same rows. The two remedies differ exactly there. | Right. `sim_cell()` draws z from the null with the loadings it is given. The reviewer's outputs (`review-stats/r4_minisim.out`, `r5_minisim_J.out`) were read: in one TPB relation with 12 rows the joint test's rate with an estimated tau is .037 (Monte Carlo SE .003), Bonferroni's .019. | The reviewer's option (b). The scope is stated in protocol sections 2, 3, 7 and 9 and printed by `verdict.R`. The test no longer chooses between B and J: new outcome 1-EITHER. The fitted-program question is recorded as open under PRG-019. Section 9 below has the text proposed for the register. **Not done:** the reviewer's option (a), a deciding arm with fitted programs. Reasons in section 4, deviation 10. |
| S2 (major). Every condition of the rule but one is settled by a theorem or by arithmetic. The one live condition is MARGIN = .02, which has no source. | Right. No simulated number enters Step 1 or Step 2. B holds by Bonferroni's inequality, J by construction, Holm by theorem. | Protocol section 7 now says what can happen in each step and that Step 1 is a verification by derivation and exact computation. MARGIN is kept at .02 as written, printed as an indication, and decides nothing. It was not retuned. |
| S3 (major). "Cap" is chosen whatever the run shows, because W is above 1.5 x `cov_p` for any program with a few groups. Where the capped rule cannot warn, the bound of 0 is met vacuously. | Right. 1 - (1 - p)^5 is above .0375 as soon as p is above .0076. | New exact columns say what a group can reach (`ex_att_`, `ex_poss_`). New outcomes 2-CAP-HOLDS and 2-CAP-BLIND; the condition has no threshold and covers all 92 layouts, not only the TPB ones. The band up to LIBERAL is printed as an indication and the protocol says it cannot bind. The price of the cap is printed for each kept procedure. **Not done:** a minimum of retained power. The reviewer says any such threshold must be the maintainer's and must be labelled as set after pilot values were visible. None is set here (section 8, item 3). **Not done:** a second Holm family (groups with n >= 10 only). The family stays as fixed on 2026-12-11. A new family chosen now would be chosen after the pilot values quoted in the review (section 8, item 4). |
| S4 (minor). The pilots exposed final values of deciding metrics. NOTES said "nothing below is a result". Section 8.1 invited a change of MARGIN. | Right. | Section 5 below records the exposure. The old section 8.1 is struck. MARGIN and the 960-cell mean are frozen as written and no longer decide. Pilot mode now leaves every `ex_` column of `cells.csv` blank. The new check scripts print none of these values. |
| S5 (minor). `chk_verdict()` was never called in the 2,400 exact cells that decide. | Right. The first `type_tables()` compared `pN < cov_p` itself. | `type_tables()` calls `chk_verdict()` on every valid count pair at `cov_p` and `cov_p`/2. The D verdicts and the narrow verdicts of B are taken from it. The cell stops if they differ from the simulation's comparison. `n_verdict_pairs` is stored and gate G1 requires it. |
| S6 (minor). `verdict.R` dropped missing values silently. | Right. `add()` skipped rows with NA and M was never compared with 10,764. | Fixed (see C1). |
| S7 (minor). A chance failure of gate G3 had no way out: a rerun repeats the seed. | Right. | Pre-set path: one recomputation of the failing cells with seed base 4404402 (`run.R --reseed`). A second failure is a real discrepancy. Tested on a copy of the pilot. |
| S8 (note). Two loading levels and G = 50 do not occur in the bundled data. Groups of a reviews fit are dependent. | Right. | `verdict.R` prints the gain of J over B also for r^2 <= .5 and for the TPB layouts. Protocol section 9 has both limits. |

### Code review

| Finding | Judgment | Action |
|---|---|---|
| C1 (major). `verdict.R` does not treat missing values as the protocol says. `run.R` filled absent columns with NA. | Right. | `verdict.R`: every compared value must be present exactly where the design has it; M must be 10,764; every exact value that Steps 1 and 2 read must be present. Otherwise "invalid run", status 3. `run.R`: a cell stops if a value that its arm and scenario require is missing. The test has the reviewer's cases C1, C2, C4b, C5 and four more. |
| C2 (major). Outputs could not be tied to the design files; a resumed run could mix code versions. | Right. | Code stamp (md5 of `run.R`, md5 of the hashed package files) in every cell and required by a resume. Manifest block at the start. md5 of `verdict.R` and `protocol.md` in the manifest. Package files hashed again after the workers loaded them and at the end. `verdict.R` prints the md5 of `cells.csv` and of itself, and refuses a table with more than one stamp. |
| C3 (minor). The projection assumed ten cores as fast as a pilot core. The safety factor is unstable. | Right. The machine has 2 performance and 8 efficiency cores (i5-1334U). | The size rule was applied to the corrected projection: 50,000 programs. The projection is redone with the core mix and a stated allowance. The tables of each group type are now computed once and stored. The reviewer's remark on the unstable factor was confirmed by the second pilot (section 7). |
| C4 (minor). The pilot is not blind for the exact arm. | Right. | As S4. |
| C5 (minor). The manifest reported "uncommitted changes: none" when git gave no answer. | Right. | "unknown (git gave no answer)" unless a 40-character hash came back; time limit of 60 s; `--no-optional-locks`. |
| C6 (minor). `load_all()` also sourced the test helpers and attached testthat. | Right. pkgload 1.5.3 has both arguments. | `helpers = FALSE, attach_testthat = FALSE` in the main process and the workers. The numbers did not change (section 6). |
| C7 (minor). Failure messages and worker warnings were lost. | Right. | A warning inside a cell is an error. Messages go to the manifest. Warnings of the main process are printed when they occur. |
| C8 (minor). No column dictionary; timing columns in `cells.csv`. | Right. | Dictionary in protocol section 6. Timing in `timing.csv` and `tables_timing.csv`. |
| C9 (note). Leftovers of an interrupted run were not handled. | Right. | Stray temporary files are removed at the start. `cells.csv` and `timing.csv` are removed as soon as a cell is to be recomputed, and written through a temporary file. |

## 3. Ambiguities and how they were resolved

The register's rule names remedies but no trigger. Items 3 and 7 changed in the repair. The others stand as fixed on 2026-12-11.

1. **Trigger within a group.** The default's exact per-group rate of "too narrow" under the null is above `cov_p` + 1e-6 in at least one of 482 null cells (480 exact cells and the two TPB layouts). One cell is enough.
2. **"Per-group rate at most cov_p".** Read per direction: "too narrow" at most `cov_p`, and "too wide" at most `cov_p`. The stricter reading, either verdict at most `cov_p`, cannot be met by any remedy the register names. The rate of either verdict is reported.
3. **Which remedy when both hold the rate.** The register says "Bonferroni, or one test of the joint count" and gives no criterion. Since the repair the test gives none either: outcome 1-EITHER, and the maintainer chooses. The tie-break of 2026-12-11 (J if it gains .02 in mean power over 960 cells) is printed as an indication.
4. **"One test of the joint count".** The exact test that orders the count pairs by min(p_narrow50, p_narrow95): procedure J. The score statistic S is reported. The rule cannot choose S.
5. **"Loading (0, .5, .8)".** Read both as a share of variance (r^2 = 0, .50, .80) and as the loading r (r^2 = 0, .25, .64). Both are run.
6. **"n per group (5-100)".** Every integer from 5 to 100 in the exact arm. Five levels in the simulation.
7. **Trigger across groups, and "report ... or cap ...".** An adjustment is required when W, the largest exact probability of at least one false warning over the 92 null cells and both directions, is above `cov_p`. Since the repair the test does not choose between reporting and capping. It certifies whether the cap holds the rate (U at most `cov_p` in all 276 null and mixed cells) and whether it leaves a warning possible in every layout.
8. **The program-level bound.** `cov_p` itself, per direction and per forecaster.
9. **Warnings, not findings.** The program-level rate is that of warnings (n >= 10). The rate of any finding is reported.
10. **The Holm family.** All tested groups (n >= 5) of one forecaster in one direction. H2 (both directions) is reported only.
11. **"Simulation in the TPB layout".** z is drawn from the check's own null model, with the group sizes, forecast blocks and loadings of the bundled TPB fit as known numbers. No studies are generated and no tau is estimated.
12. **Shared error in the exact arm.** One forecast block per group. The reference layout of the TPB fit covers many small blocks.
13. **What "too narrow" and "too wide" mean as alternatives.** A stated predictive SD of .8 and .6 times the true one, and the mirror images 1.25 and 1.67.
14. **"The cap switches the warning off"** (new). A layout is blind in a direction when some group with n >= 10 can get the verdict, and no count pair of any tested group has a p-value with p x m < `cov_p`, m being the number of tested groups. Holm can then reject nothing. This is a sufficient condition, checked exactly. A layout in which Holm can reject something but no group can reach a capped warning on its own evidence is counted and printed, and does not decide.

## 4. Deviations from the register's proposed test

1. **The simulation draws z, not studies.** The register asks for "a simulation in the TPB layout". Here the program is simulated at the level of z, under the model that the check assumes. Reason: the null must hold exactly. Cost: deviation 10.
2. **The exact values decide, the simulation confirms.** The simulation checks the exact values (gate G3) and supplies the realized rates and the power under the cap.
3. **More loading levels.** Five instead of three.
4. **More layouts.** `equal` and `tpbsizes` give the register's 5, 20 and 50 groups; the TPB fit has 10 tested groups.
5. **Alternatives added.** Five scenarios of miscalibration and two mixed ones.
6. **Two procedures added, reported only.** The score test S and Holm across directions H2.
7. **No factor level was cut.**
8. **(Repair) The test does not choose between Bonferroni and the joint test.** The register's rule reads as if the test would settle the remedy. With known loadings both hold by derivation, and the only criterion the first version had was an unsourced margin. The maintainer chooses.
9. **(Repair) The test does not choose between "report" and "cap".** It certifies that the cap holds the rate and says where the cap switches the warning off. The maintainer chooses, with the price printed.
10. **(Repair) The result is certified for known loadings only; no arm with fitted programs.** The reviewer offered such an arm as one of two options. It was not added because:
    - PRG-019 (tau = "relation", high priority) is the register's entry for exactly this, with its own proposed test. It is not among the tests of this batch.
    - The register's factors for CHA-044 (n, number of groups, loading) describe a null with known loadings.
    - A deciding criterion for the arm (a Monte Carlo allowance, the cells, what "holds" means) would have been written after the reviewer's numbers for three TPB relations were seen. The reviewer asks that it be set without reference to them. That cannot be shown for a criterion written now by someone who has read them.
    - J in a fitted program needs the joint null distribution for each replication (0.3 to 0.7 s for a TPB relation), which is many core-hours for a grid of n.
    - Cost: the test cannot say whether B or J holds the rate in fitted programs. `verdict.R` prints this with every verdict.
11. **(Repair) 50,000 programs per simulated cell, not 100,000.** The pre-set size rule, applied to the first pilot's projection with the machine's real mix of cores. Cost: Monte Carlo SEs larger by 1.41; the deciding values are exact.
12. **(Repair) The decision rule was changed after pilots had been run.** Deviations 8 and 9, the scope statement, the new outcomes and the gates were written on 2026-12-18. Section 5 says what was known then. No pilot value is used as a threshold, and the repaired rule has no threshold other than `cov_p`, TOL, NUM and GATE of 2026-12-11.

## 5. What is known before the run

Stated so that nobody reads these as findings of the full run, and so that the exposure is on record.

**Known by derivation or from the register.**
- The register's exact computation gives the default a rate of .0353 at n = 20 for independent rows. The exact arm contains that cell, and `run.R` reproduces the register's five sizes (`checks/dev1.R`). So 1-KEEP cannot occur unless that computation was wrong.
- Bonferroni and the joint test hold the per-group rate with known loadings (Bonferroni's inequality; an exact test). Holm holds the family rate when the per-group p-values are valid.
- With five or more independent groups each tested at up to `cov_p`, the chance of at least one false warning is above `cov_p` by arithmetic.
- So the expected verdict is 1-EITHER, and for B and J either 2-CAP-HOLDS or 2-CAP-BLIND.

**Seen in pilot output.** Exact values use no random numbers, so the exact values of a pilot cell are final values of the full run.
- `pilot/cells.csv` and `interrupted/pilot/cells.csv` (45 cells) hold 15 of the 482 Step 1 values, 15 of the 960 power values, and the W and U of 8 of the 276 Step 2 cells.
- `checks/crosscheck.log` prints nine deciding values (null rates and power of D, B and J at n = 20, r^2 = .5).
- The statistics review quotes: the exact bound under the cap is 0 for D, B and J in cells 2475 (`equal`, n = 100, G = 50, r^2 = .80, null) and 3015 (`tpbsizes`, G = 50, r^2 = .80); and simulated power of a correct warning with and without the cap in four pilot cells.
- It follows that 2-CAP-BLIND is expected for B and for J, if the default severity rule can warn in the layout of cell 2475.
- Treat every one of these values as seen by both designers, both reviewers and the author of the repair.

**Seen outside the test.** The statistics review's simulation of fitted programs on three TPB relations (protocol section 9).

**What the repair did about it.** `pilot2/cells.csv` has no exact value. The per-cell files of `pilot2/` keep them for the code checks; `checks/pilot_checks.R`, `compare_cells.R`, `project.R` and `reseed_compare.R` print none. The old section 8.1 of these notes, which invited a change of MARGIN before the full run, is struck: MARGIN is frozen at .02 as written on 2026-12-11 and decides nothing.

**What the run adds.** The rates under shared forecast error for every n from 5 to 100; the check that the guarantees hold in the package's actual computations (281 nodes, discrete counts, unequal loadings); the size of the default's excess; the power of each remedy; the complete list of layouts in which the cap switches the warning off; and the price of the cap elsewhere.

## 6. Checks made on the code

All of 2026-12-18, on the repaired files, unless marked.

| Check | Script and log | Result |
|---|---|---|
| The repaired functions, on cells that are not in the design | `checks/dev3_repair.R`, `.log` | All pass. The package loads without the test helpers. The tables from `chk_verdict()` equal the simulation's comparisons, and the regions are nested B, J, D. A changed `chk_verdict()` stops the tables. Every cell returns the 285 + 6 columns. The attainability columns agree with `p.adjust(method = "holm")`. The Holm bound is 0 exactly when the flag says Holm cannot reject. A missing required value stops a cell. A warning inside a cell fails it with its message. The table store: computed once, read afterwards; an unreadable or foreign file is recomputed. 500 group types in the full design. `git_info()` answers "unknown" for a folder that is no repository. |
| `verdict.R` applies section 7 | `checks/test_verdict.R`, `.log` | 57 synthetic full-design tables with invented numbers. Every Step 1 outcome; the wide defect; one deciding cell; values at the bound +/- TOL; every Step 2 outcome, alone and mixed across procedures; the indication line at a gain of .0199 and .0201; G1, G2 and G3 failures; the reseed message and the "real discrepancy" after a reseed; eight cases of missing or misplaced values; 13 G0 refusals (pilot rows, missing or duplicated cells, 100,000 programs, another threshold, two stamps, no stamp, the pilot's seed base, a changed factor, wrong group counts, a missing column). All as section 7 says. The tables are deleted after the test. |
| Pilot runs clean | `checks/pilot2_run1.log`, `pilot2/manifest.txt` | 26 cells, 57 group types, 0 failures, no warning, exit status 0. |
| Pilot output | `checks/pilot_checks.R`, `.log` | 26 checks pass. 285 documented columns; mode = pilot in every file; the 60 `ex_` columns blank in `cells.csv`; one code stamp, that of this `run.R`; 52,799 count pairs through `chk_verdict()`; 1,300 group verdicts recomputed through the package with 0 mismatches; quadrature error 2.9e-12; 287 comparisons of simulated and exact values, smallest tail probability .011 against a limit of 3.5e-5; all orderings that must hold do hold; every cell read its tables from the store. |
| A rerun skips finished cells | `checks/pilot2_rerun.log`, second block of `pilot2/manifest.txt` | 26 requested, 0 to run. `cells.csv`, `timing.csv` and `tables_timing.csv` have the same md5 sums as before. |
| One cell alone gives the same numbers | `checks/rerun_one.log`, `checks/compare_cells.R`, `checks/compare_rerun_one.log`, `checks/rerun_one/` | Cells 198, 2401, 2694, 3015 and 3042 recomputed on 1 core in a new folder (one exact; four simulated with 1, 2 and 3 chunks; `equal`, `tpbsizes` and a TPB layout). All 285 columns identical to the 2-core pilot, the stamp included. |
| `verdict.R` refuses pilot output | `checks/verdict_on_pilot2.log` | "STOP: this is pilot output (mode = pilot) ...", exit status 2. |
| The reseed path | `checks/reseed_test.log`, `checks/reseed_compare.R`, `checks/reseed_test/` (a copy of `pilot2/`) | Two cells recomputed with base 9404402. The first results are in `cells/seed1/`. Exact values, stamp and sizes are unchanged, simulated values differ, the other 24 cells are untouched. A second reseed of the same cell is refused, and so is the reseed of an exact cell. A plain rerun afterwards skips all 26 cells. |
| The repair changed no number | `checks/compare_old_pilot.log` | The 24 cells that the first pilot and `pilot2/` share are identical in all 259 columns that both versions have (timing and stamp aside). So the checks made on the first version still hold for the numbers: the TPB facts and the register's sizes (`checks/dev1.R`), the quadrature against a third grid (`checks/dev2_quadrature.R`), and the independent cross-check of one exact and one simulated cell (`checks/crosscheck.R`, 2e-15 and within 4 Monte Carlo SE). They were not run again. |
| The two runs of the second pilot agree | `checks/compare_attempt1.log` | All 26 cells identical in every value. |

**How the null is known to hold.** By construction (z is drawn from the model the check assumes); by the moments stored in every cell; by the agreement of simulation and quadrature, which share no code; and by the two independent cross-checks of the first version.

## 7. Run time

**Pilot** (`pilot2/`, 2 cores, other jobs running): 26 cells and 57 group types. 154.4 s elapsed, 161 s with the start of R. 102 core-seconds in the tables, 141 in the cells, about 33 s of start-up.

| Cell | Programs | Rows | Draws, s | Tables read + exact, s | Direct path, s |
|---|---|---|---|---|---|
| equal, n 5, G 5 | 2,000 | 50,000 | 0.38 | 0.00 | 0.5 |
| equal, n 20, G 20, r^2 .5 | 2,000 | 800,000 | 0.79 | 0.16 | 3.8 |
| equal, n 10, G 50, r^2 .64 | 2,000 | 1,000,000 | 1.20 | 0.06 | 1.9 |
| equal, n 50, G 20, r^2 .8 | 2,000 | 2,000,000 | 1.46 | 0.61 | 8.6 |
| equal, n 100, G 50, r^2 0 | 2,000 | 10,000,000 | 10.72 | 0.43 | 0.4 |
| tpbsizes, G 20, r^2 .5 | 2,000 | 1,151,880 | 0.86 | 2.7 | 4.7 |
| tpbsizes, G 50, r^2 .8, mixed | 2,000 | 2,859,848 | 3.56 | 4.7 | 5.4 |
| tpb_commitment, null | 2,000 | 648,000 | 0.53 | 43.8 | 6.0 |
| tpb_reference, mixed | 2,000 | 644,000 | 0.72 | 6.3 | 3.7 |

- Tables of one group type: 0.1 to 0.5 s without shared error; with it 0.2 s (n = 5), 0.7 s (n = 20), 4.3 s (n = 50), 21 s (n = 100). Nearly all of it is the package's `chk_count_dist()`, called for each of the n + 1 counts. In the first version every cell computed them again; now each of the 500 group types is computed once.
- Draws: 1.05 s per million rows plus 1.29 s per million group verdicts.
- The machine's load matters. The first run of the same pilot took 112.4 s; the draws of the largest cell took 6.5 s there and 10.7 s here.

**Projection of the full run on 10 cores** (`checks/project.R`, `checks/project.log`; timing files only). Ten workers count as 8.67 pilot cores for the draws and 5.64 for the rest; the wall time has an allowance of 1.25.

| Projection | Pilot run | 50,000 programs | 100,000 programs |
|---|---|---|---|
| As defined before the pilot (factors: largest ratio over all cells) | `pilot2/` | 72.4 core-h, 12.2 h | 19.4 h |
| | first run | 15.8 core-h, 2.7 h | 4.2 h |
| Factors from the cells of at least 1 second (defined after the timing was seen) | `pilot2/` | 13.5 core-h, 2.3 h | 3.7 h |
| | first run | 8.7 core-h, 1.5 h | 2.4 h |

- The projection as defined before the pilot is not stable. Its factors come from cells of 0.4 s: 5.8 for the draws and 43 for the fixed part in `pilot2/`, 1.8 and 13 in the first run. This is the instability the code review had pointed out in the first version's factor of 1.77. The factors should have been taken from cells of measurable length from the start.
- The estimate is the second line of the lower half: about 2.3 hours, of which 9.7 core-hours are draws, 0.8 tables, 1.1 the exact arm, 0.6 the fixed part and 1.4 the direct path of the simulated cells. Without the allowance 1.8 hours. The largest cell takes about 7 minutes on an efficiency core.
- The run is resumable by cell if it has to be stopped.

**The size rule.** Settled at 50,000 before the second pilot (protocol section 10). For 100,000 programs the projection defined before the pilot is above 4 hours in both runs; the variant with stable factors is below (3.7 and 2.4 hours). See section 8, item 6.

**Compute used for the pilot work of the repair.** First run of the pilot 112 s and the final run 154 s, both on 2 cores; two reruns that skipped every cell, 10 s and 14 s on 2 cores; five cells alone, 82 s on 1 core; the reseed test, about 110 s on 1 core. About 8 minutes of wall time and at most 13 core-minutes. That is over the 10 minutes allowed if counted in core-minutes, because the pilot had to be run a second time after the last change to `run.R`. The other checks (development checks, verdict test) ran on one core and are not pilot runs.

## 8. For the maintainer to decide

1. **Bonferroni or the joint test.** After 1-EITHER the test does not choose. `verdict.R` prints the power of each, also for r^2 <= .5, for the TPB layouts and under the cap. Bonferroni is the smaller change and has slack; the joint test has more power with known loadings and no slack. The review's small simulation of fitted programs suggests that the slack may be needed (protocol section 9).
2. **Fitted programs.** This test certifies the per-group rate for known loadings only. Either wait for the test of PRG-019, or commission an arm with fitted programs for CHA-044. Its criterion should be written by someone who has not seen the review's numbers for the three TPB relations.
3. **Report the adjusted p, or cap.** The test says whether the cap holds the rate and where it switches the warning off, and prints its price. If a minimum of retained power is wanted as a criterion, it has to be set by the maintainer and labelled as set after pilot values were visible.
4. **The Holm family.** All tested groups, per direction and per forecaster, as fixed on 2026-12-11. A family of the groups with n >= `cov_warn_n` only would cost less power and also bounds the warning rate. It is not computed here. Adopting it needs its own register entry. With four coverage checks the chance of any false coverage warning in a program is bounded by 4 x `cov_p`, not by `cov_p`.
5. **Per direction or either verdict** (ambiguity 2). If the intended bound is on either verdict, no remedy in the register reaches it and the entry needs a new rule.
6. **50,000 or 100,000 programs.** 50,000 stands. With the tables stored, 100,000 would probably fit in 4 hours on a quiet machine. The deciding values are exact, so the gain is smaller Monte Carlo SEs of the reported power only. To switch before the run: `reps_full` in `run.R`, `REPS` in `verdict.R`, protocol sections 4, 7 (G0) and 10, and the case "100,000 programs refused" in `checks/test_verdict.R`. The code stamp changes with it.
7. **The joint test is the min-p test.** If the score test S turns out clearly stronger, the rule still cannot choose it. Adopting S would need a new register entry.
8. **n above 100.** The register found the default's largest size at n = 201. The two remedies hold for every n by derivation, so this matters only for the description of the default.
9. **Where and when to run.** The output folder is not chosen here. The package source must not change during the run: `run.R` hashes it at the start and at the end and writes no `cells.csv` if it changed. The working tree moved from e0c31f2 to 5ae7789 during this work (no change under `R/`). Run from a checkout that nobody edits meanwhile.
10. **The register text.** Section 9 below. The repository was read-only for this work, so nothing was entered.

## 9. Text proposed for the register (not entered)

For CHA-044, to be completed with the numbers of the full run:

> Proposed test designed and frozen (work/2026-12-11/defaults/CHA-044). The data-generating process is the check's own null with known loadings. With known loadings, cov_p/2 for each narrow test and one test of the joint count both hold the per-group rate of "too narrow" at cov_p: by derivation (Bonferroni's inequality; an exact test on the package's null distribution), verified by exact computation over n = 5 to 100, five loadings and the two TPB layouts. A Holm cap across groups holds the program-level rate of false warnings at cov_p by theorem (Holm 1979) when the per-group p-values are valid; the run reports in which layouts the cap leaves no warning possible, and what it costs in power. The test does not choose between the two remedies, nor between reporting the adjusted p and capping: the maintainer does. Not certified: fitted programs, in which tau is estimated from the same rows (open under PRG-019).

For PRG-019, one line:

> CHA-044's remedies for the coverage verdict are certified for known loadings only. Whether cov_p/2 or the joint test holds the per-group rate when tau is estimated from the scored rows is open and belongs to this entry's test.

## 10. Make-ready pass, 2026-12-18

Made after the repair and the critic, to prepare the freeze. The files as they were before this pass are in `before-ready/` (`protocol.md`, `run.R`, `verdict.R`, `NOTES.md`, `crosscheck.R` from `checks/`, `test_verdict.R`, `pilot_checks.R`). No design choice, threshold, deciding cell set or step of the decision rule was changed.

**Findings of both reviews checked against the current files.** Statistics S1 to S8 and code C1 to C9 as in section 2. Fixed in the files and confirmed here by reading and by the fixtures: C1 (missing values, M = 10,764, run.R stops on a missing required value), C2 (code stamp, started manifest, resume requires the stamp), S5, S6, S7, C5 to C9, note 9 items 1 (seed base in G0) and 2 (MARGIN no longer decides). Still open, and not changed here because each needs a design decision: S1 option (a) (fitted-program arm), S2 (the deciding outcome is foreseeable; the repair made the choices the maintainer's instead of making the rule turn on quantities the run can move), S3 parts (ii) (minimum of retained power) and the alternative Holm family. Left as minor: C3 (the projection variant used was defined after the timing was seen); note 9 item 4 (`verdict.R` prints to the console only; redirect its output to a file when it is run).

**Changes.**
1. `run.R`: pin of the TPB sheet. `K$tpb_md5 = 712943f1407979d6cf5dc97d5f955787`, the md5 of `inst/extdata/tpb.csv` in the frozen copy `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`. The run stops before it loads the package if the sheet of `--repo` has another md5, and `tpb_layouts()` checks the md5 of the file it actually reads (`system.file()` under `load_all()`) once more. No override option. The "started" block of `manifest.txt` records the md5 of the sheet with the pinned value; the "ended" block records the path and md5 of the sheet the TPB layouts read.
2. `run.R`: pin of the package part of the code stamp. `K$pkg_stamp = a5c0bfccb4679c5994df2e8ec30d7f81`, computed on the frozen copy with the script's own `package_md5()` and `writeLines()` (20 files: `DESCRIPTION`, `NAMESPACE`, `R/`, `data/` if present, `inst/extdata/tpb.csv`). It equals the package part of the stamp of `pilot2/` (run from the working tree at 5ae7789), so the frozen copy holds the same package files. The run stops before loading if the stamp of `--repo` differs. No override option. The value depends on the line endings `writeLines()` uses, so on another platform the run stops; that is intended.
3. `run.R`: header comment on the pins.
4. `verdict.R`: reports the package part of the stamp against the pin, and which TPB sheet the TPB cells describe. It reads `package_md5.txt` next to `cells.csv` only if its md5 is the package part of the stamp, and prints the md5 of `inst/extdata/tpb.csv` from it, with "the frozen copy's sheet" or "NOT the frozen copy's sheet", or "cannot be identified". These lines decide nothing.
5. `verdict.R`: the Step 1 rates (largest "too narrow" and "too wide" rate) are printed with 7 decimals instead of 5, so that a rate that exceeds the bound by more than TOL no longer prints as 0.02500 (code review, note 9, item 3). Printing only.
6. `protocol.md`, section 10: one bullet on the pins. Nothing else in the protocol changed.
7. `checks/test_verdict.R`: six new cases (sheet identified as the frozen one; another sheet named as such; list file not that of the stamp; no list file; stamp equal to the pin; Step 1 rate printed with 7 decimals). The cleanup also removes the synthetic tables in subfolders.
8. `checks/pilot_checks.R`: the manifest check accepts, instead of a git commit, the two pinned values reported as "same" (the frozen copy is no git checkout, so `git_info()` answers "unknown").

**Checks after the changes.**
- Pilot from the frozen copy into `pilot-freeze/`: `Rscript run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=.../CHA-044/pilot-freeze --mode=pilot --cores=2`. Exit 0, 26 cells, 57 group types, 0 failures, 103.3 s (log `checks/pilot_freeze_run.log`). Manifest: stamp `run:f8fb704194160d4891e28ef806397e58 pkg:a5c0bfccb4679c5994df2e8ec30d7f81`, both pins "same", sheet read `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg/inst/extdata/tpb.csv`, md5 712943f1407979d6cf5dc97d5f955787; git "unknown" (no checkout). An earlier run of the same pilot, made before a comment-only change to `run.R`, was deleted.
- `checks/compare_cells.R pilot2 pilot-freeze old`: all 26 cells identical in the 284 columns other than timing and stamp (`checks/compare_pilot_freeze.log`).
- `checks/pilot_checks.R` on `pilot-freeze/`: all code checks pass (`checks/pilot_checks_freeze.log`).
- `verdict.R --out=pilot-freeze`: "STOP: this is pilot output", exit 2 (`checks/verdict_on_pilot_freeze.log`).
- `checks/test_verdict.R`: all 63 cases pass (57 earlier, 6 new; `checks/test_verdict_ready.log`).
- The pins trip: on byte copies of the frozen package in a scratch folder, one with a newline added to `tpb.csv` and one with a comment added to `R/accuracy.R`, `run.R` stopped before loading with the sheet message and the stamp message respectively, exit 1, an "aborted" block in the manifest, and no cell file. `--accept-code` and other unknown options are refused.
- Not run again: `checks/crosscheck.R` (unchanged; the numbers are identical to those it was run on), `checks/dev*.R`.

**md5 sums at the end of this pass.** `protocol.md` a81657d602579eef51ef5ece5e19bd9d, `run.R` f8fb704194160d4891e28ef806397e58, `verdict.R` 9e4edacc9c8df9996f43f9b9917589ab, `checks/crosscheck.R` d9ae12d0edad134d69b1cf296bcd58b3 (unchanged). No script pins the md5 of another; there is no FREEZE file in this folder.

**Full run.** `"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" C:/qtpR-sim/work/2026-12-11/defaults/CHA-044/run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/CHA-044/ --mode=full --cores=10`, then `verdict.R --out=C:/qtpR-sim/out-sim3/CHA-044/`. Expected about 2.3 hours (section 7; 1.5 to 2.7).

**Register.** The text proposed in section 9 stands. Add to it, when entered: "The TPB cells describe inst/extdata/tpb.csv with md5 712943f1407979d6cf5dc97d5f955787 (the sheet before the label merges proposed in commit 5ae7789), run from the frozen copy sim3-2026-12-18."
