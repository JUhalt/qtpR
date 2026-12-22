# sim7-coverage-release. Does the record of CHA-044 cover the bundled sheet? Protocol

Written 2026-12-21, before any full run. Revised the same day after two reviews (section 16). Issue #37. Register row CHA-044 (coverage verdict rule).
Package: qtpR 0.2.0, the repository at commit 1d9a567, with no uncommitted change under `R/`, `inst/`, `DESCRIPTION` or `NAMESPACE`.

This study repeats the frozen test CHA-044 (`studies/sim3-defaults/CHA-044/`) with two things changed: the groups of the bundled sheet, and the current package code. `run.R` and `verdict.R` are copies of CHA-044's. The decision rule, the seeds, the numbers of programs and the mapping from verdict to record are CHA-044's. So are the gates, with conditions added to gate G1 for the functions the package has gained since. Section 13 lists every difference and its reason.

**What the verdict decides.** Whether the record of CHA-044 covers the bundled sheet (`inst/extdata/tpb.csv`, md5 7b26e1ad2c1bf1606216d6fd38805517). The answer is one line, `COVERAGE:`, with one of three outcomes (section 11). COVERED carries CHA-044's record C to the bundled sheet. It is not a warrant (section 15). Most of the answer can be foreseen; section 14 says which part is open. The study does not reopen the choice of the joint test and the Holm cap, which the maintainer made on 2026-12-19.

**Why the question is open.**
- CHA-044's record is the verdict line `1-EITHER ; B: 2-CAP-BLIND ; J: 2-CAP-BLIND`, record C (`studies/sim3-defaults/PROTOCOL.md`, section 5).
- Three of its layouts depend on the sheet: `tpb_commitment`, `tpb_reference`, and the group sizes of `tpbsizes`. Its design fixes the sheet of 2026-12-18 (md5 712943f1407979d6cf5dc97d5f955787): 324 scored rows in 33 relations, 10 tested.
- The bundled sheet has merged relation labels, and three rows gained an SE. Its fit has 267 scored rows in 35 relations, 12 tested.
- The rule-5 rerun of CHA-044 stopped at its pin of the tested sizes (`studies/sim3-defaults/report/RERUN-RULE5.md`). The maintainer recorded this and released 0.1.0. `?qtp_check` says that CHA-044's TPB numbers describe the earlier sheet (`R/check.R:331-335`).
- Question N1 of `studies/sim3-defaults/RULINGS.md` lists a rerun on the release package with every pin updated as option (c), and calls it a new test. This study is that test, pre-registered on its own.
- 0.2.0 was released before this study ran. Its sheet and its files under `R/` are those of commit c6166f1 (0.1.0.9000), on which this protocol was first written; only the version in `DESCRIPTION` differs among the pinned files (`git diff c6166f1 1d9a567`).

## 1. The rule in the current code

**Is the rule CHA-044 tested still the rule the code applies? No.** CHA-044 was set up to test the default D. The code now applies two of the procedures CHA-044 compared: the joint test J within a group, and the Holm cap H1 across groups. The wide verdict is unchanged.

| Part | CHA-044's default D (code of 2026-12-18) | The code at 1d9a567 |
|---|---|---|
| Narrow p-value | min(`p_narrow50`, `p_narrow95`) | `p_narrow`, the joint test of both counts: `chk_joint_p()` on `chk_joint_dist()` (`R/check.R:1292-1395`), returned by `chk_coverage()` (`:1402-1434`) |
| "Too narrow" | min(`p_narrow50`, `p_narrow95`) < `cov_p` (`chk_verdict()`) | `p_narrow` < `cov_p` (`chk_verdict_joint()`, `:1447-1449`) |
| "Too wide" | not narrow and `p_wide50` < `cov_p` | the same |
| Severity | a warning when n >= `cov_warn_n`, a note otherwise | a warning when n >= `cov_warn_n` and the Holm-adjusted p < `cov_p`, a note otherwise (`check_run()`, `:2296-2345`) |
| Holm family | none | the tested groups (n >= `cov_min_n`) of one forecaster, one family per direction (`chk_coverage_holm()`, `:1454-1464`) |
| Columns added to `x$coverage` | none | `p_narrow`, `verdict`, `p_narrow_holm`, `p_wide_holm` |

- `p_narrow` is CHA-044's procedure J: the count pairs are ordered by min(p50(a), p95(b)), the p-value is the null probability of the pairs whose minimum is at most the observed one, on the 281 nodes of `chk_count_dist()`, and minima are compared to 12 significant digits, so ties count.
- The thresholds are unchanged: `cov_p` = .025, `cov_min_n` = 5, `cov_warn_n` = 10 (`R/check.R:635`).
- `chk_count_dist()`, `chk_loading()`, `chk_verdict()`, `chk_commitment_sd()` and `chk_sort()` have the same text as in CHA-044's frozen copy. `p_narrow50`, `p_wide50` and `p_narrow95` are the same numbers.
- `chk_verdict()` (D) is kept for the frozen scripts. `qtp_check()` does not call it.
- The four coverage checks still give a warning, with warrant "simulation" (`R/check.R:663`; `tools/check-warrants.md`, line 24). Issue #45 did not change them.

**Consequence for this study.** CHA-044 computed J and H1 in every cell from its own tables. This study computes them again and checks the package's own functions against its tables. Section 6 says where each function is checked: `chk_joint_dist()` and `p_narrow` in the tables of every group type, `chk_verdict_joint()` on every count pair, and `chk_coverage_holm()` in the direct path of the 644 simulated cells and in the coverage table of the TPB fit.

## 2. The question

1. With the groups of the bundled sheet in the three layouts that depend on the sheet, does the decision rule of CHA-044 give the same verdict line for the whole design? (The cells that do not depend on the sheet already give that line. The question is whether the others break it; section 14.)
2. Are the same layouts that depend on the sheet blind under the cap?
3. Reported: in the two TPB layouts of the bundled sheet, what are the per-group rates, the rates of at least one false warning with and without the cap, and the price of the cap, under the current rule (J with H1)?

Questions 1 and 2 decide (section 11). Question 3 is reported. As in CHA-044, the test does not ask what happens when tau is estimated from the same rows (section 9).

## 3. Data-generating process

The model, the true values and the scenarios are CHA-044's (its `protocol.md`, section 3).

**Model.** z_i = lambda_g x ( sqrt(1 - r_i^2) e_i - r_i c_b(i) ), with e_i and c_b independent N(0, 1). i is a row, g its group, b(i) its forecast block, r_i its loading (known). lambda_g = 1 is the null. The simulator is written from this formula and does not call `chk_null_z()`.

**True values.**

| Scenario | lambda | Stated SD / true SD | True 50% coverage | True 95% coverage |
|---|---|---|---|---|
| null | 1 | 1 | .5000 | .9500 |
| narrow_125 | 1.25 | .80 | .4105 | .8831 |
| narrow_167 | 1/.6 | .60 | .3143 | .7604 |
| wide_080 | .8 | 1.25 | .6008 | .9857 |
| wide_060 | .6 | 1.67 | .7391 | .9989 |

Mixed scenarios: `mixed_narrow` and `mixed_wide` give lambda = 1/.6 (or .6) to 20% of the tested groups, rounded up, and lambda = 1 to the rest. In the TPB layouts that is 3 of 12 groups.

**Layouts.**

| Layout | Groups | Rows per group | Blocks | Loading |
|---|---|---|---|---|
| `single` (exact arm) | 1 | n | 1 | the same r^2 for every row |
| `equal` | G | n | 1 per group | the same r^2 for every row |
| `tpbsizes` | G | drawn per program, with replacement, from 35, 35, 33, 31, 19, 16, 15, 13, 12, 12, 5, 5 | 1 per group | the same r^2 for every row |
| `tpb_commitment` | 35 (12 tested) | as in the TPB fit | as in the TPB fit: 1 per relation | each row's own r_i from the fit |
| `tpb_reference` | 35 (12 tested) | as in the TPB fit | as in the TPB fit: one per relation and reference forecast (its value and its SE) | each row's own r_i from the fit |

**Values taken from the bundled sheet** (`inst/extdata/tpb.csv`, md5 7b26e1ad2c1bf1606216d6fd38805517, read by `qtp_read()`, fitted by `qtp(commitment = "provided")`), computed by `run.R --mode=pins`:
- Commitments: 267 scored rows in 35 relations. Twelve have 5 or more rows: Att_to_Int 35, SN_to_Int 35, PBC_to_Int 33, Int_to_Beh 31, PBC_to_Beh 19, SN_to_Beh 16, Att_to_Beh 15, Att_to_PBC 13, Att_to_SN 12, SN_to_PBC 12, DescNorm_to_Int 5, SE_to_Beh 5. These are the `tpbsizes` sizes. One block per relation. Mean r^2 per tested relation .417 to .549; .460 over all rows.
- Reference: 266 rows with skill in 35 relations, 184 blocks. The same twelve are tested, with Att_to_Int at 34 rows. Tested relations have 4 to 20 blocks, the largest block 4 rows. Mean r^2 per tested relation 0 (a relation whose 5 rows are each a block of one) to .146; .054 over all rows.
- `run.R` rebuilds the two layouts at run time from the fit. It stops if the scored rows, the groups, or the tested groups with their sizes differ from the pins, or if its rebuilt inputs do not reproduce the `coverage` table of `qtp_check(fit, checks = "calibration", B = 0)` exactly. That table now includes `p_narrow`, `verdict`, `p_narrow_holm` and `p_wide_holm`.
- The two TPB layouts use the fit's loadings as fixed, known numbers. They are not a simulation of fitted programs.
- Two tested groups have 5 rows. They are in the Holm family but can only give notes. CHA-044's smallest tested group had 9 rows.

**How the null is known to hold.** As in CHA-044: by construction; by the program means of z0, z0^2 and -z0 c in every simulated cell; and by comparing simulated per-group rates with the quadrature, which shares no code with the simulator (gate G3).

## 4. Factors and cells

The design of CHA-044, with G = 12 in the two TPB layouts. Cell ids are CHA-044's.

**Exact arm** (one group, no random numbers): n = 5 to 100 (96 levels) x r^2 in {0, .25, .50, .64, .80} x the five scenarios. 2,400 cells, ids 1-2400.

**Simulation arm** (programs):

| Layout | n | G (tested groups) | loading r^2 | scenarios | Cells | Ids |
|---|---|---|---|---|---|---|
| `equal` | 5, 10, 20, 50, 100 | 5, 20, 50 | 0, .25, .50, .64, .80 | 7 | 525 | 2401-2925 |
| `tpbsizes` | bundled sheet's sizes | 5, 20, 50 | 0, .25, .50, .64, .80 | 7 | 105 | 2926-3030 |
| `tpb_commitment` | TPB | 12 | TPB | 7 | 7 | odd ids 3031-3043 |
| `tpb_reference` | TPB | 12 | TPB | 7 | 7 | even ids 3032-3044 |

- 3,044 cells. Cells 1-2925 do not depend on the sheet. With the same seeds and the same functions they reproduce CHA-044's numbers; section 10 reports the comparison.
- 50,000 programs per simulated cell; 2,000 in the pilot. Monte Carlo SE at most .0022 for a program-level rate, .0007 at p = .025.
- The deciding metrics are exact. Monte Carlo error enters only through the gates.

## 5. Procedures compared

CHA-044's (its `protocol.md`, section 5). A group is tested when n >= `cov_min_n` = 5.

**Within a group:** D, the former default (min(p_narrow50, p_narrow95) < `cov_p`); B, Bonferroni (< `cov_p`/2); J, the joint count, now the package's rule; S, a score test, reported only. "Too wide" in all four: not narrow and `p_wide50` < `cov_p`.

**Across groups:** none (a warning when n >= 10); H1, Holm within direction, the cap, now the package's rule; H2, Holm across directions, reported only.

## 6. Metrics

CHA-044's (its `protocol.md`, section 6), unchanged in name, meaning and computation. `cells.csv` has the same 285 columns. `timing.csv` and `tables_timing.csv` are as in CHA-044. In pilot mode every `ex_` column of `cells.csv` is blank.

Three checks are wider than in CHA-044 (section 13, rows 7 to 9). They say where each of the package's current functions is checked:
- **Tables of a group type** (every group type, so also those of the exact arm). `chk_joint_dist()` must equal the tabulated joint null distribution within 1e-12. `p_narrow` of `chk_coverage()` must equal the tabulated J p-value within 1e-12 at the n + 1 count pairs with x50 = x95. `chk_verdict_joint()`, given the tabulated J p-values, must give the tabulated J verdict on every valid count pair. Otherwise the cell stops. The package's `p_narrow` at pairs with x50 < x95 is not compared here.
- **Direct path** (the 644 simulated cells only). The first programs of the cell (at least 100 group verdicts) also go through `chk_coverage()`, `chk_verdict()`, `chk_verdict_joint()` and `chk_coverage_holm()`. `p_narrow`, at the count pairs that were simulated, and the Holm-adjusted p-values must equal the tabulated ones within 1e-12, the verdicts exactly, and untested groups must have no verdict and no adjusted p. A program with any difference counts in `n_direct_mismatch`.
- **TPB fit.** The rebuilt inputs, put through `chk_coverage()`, `chk_verdict_joint()` and `chk_coverage_holm()`, must reproduce the coverage table of `qtp_check()` exactly (section 3).

## 7. Decision rule

The rule of CHA-044 (its `protocol.md`, section 7), unchanged. It is restated here with the values of this design.

**Fixed numbers.** `cov_p` = .025, `cov_min_n` = 5, `cov_warn_n` = 10 (`R/check.R:635`). TOL = 1e-6: an exact rate exceeds a bound b when it is above b + TOL. NUM = 1e-8: the largest quadrature error allowed. GATE = .01: the family-wise level of the consistency gate. MARGIN = .02 and LIBERAL = .0375 decide nothing; they are used for the printed indication line only.

**Step 0. Gates.** `verdict.R` gives no verdict unless all hold.
- G0. One full run of this design by one version of the code: mode "full" in every row; the 3,044 cells of section 4, compared factor by factor, with G = 12 in the TPB layouts; 50,000 programs in each simulated cell; the three thresholds; the numbers of true-null and miscalibrated groups the design implies (12/0, 9/3 and 0/12 in the TPB layouts); one code stamp; seed base 4404401, or 4404402 in a cell recomputed under the reseed rule.
- G1. Package path: in every cell the verdicts of the count pairs were taken from `chk_verdict()` (and checked against `chk_verdict_joint()`, section 6); at least 100 group verdicts recomputed by the direct path in every simulated cell, with no mismatch in any cell; the TPB identity of section 3 recorded in the 14 TPB cells. This is CHA-044's gate plus the comparisons of section 6. They can stop a cell or fail the gate. They cannot change an outcome.
- G2. Numerical: `num_err` <= NUM and `marg_err` <= NUM in every cell.
- G3. Consistency of simulation and exact values: M = 10,764 comparisons, as in CHA-044 (4 x (6 x 276 + 552) + 3 x 644). The gate fails if any tail probability is below GATE / M = 9.3e-7, if a compared value is missing or stands where the design has none, or if the number of comparisons is not 10,764.
- Every exact value that Steps 1 and 2 read must be present. A missing one fails the gates.
- If a gate fails, the run is invalid. No decision is made.
- If only the consistency comparisons of G3 fail and no error is found: the failing cells are recomputed once with seed base 4404402 (`run.R --out=<out> --mode=full --cores=<N> --reseed=<cells>`; the first results are kept in `cells/seed1/`), and `verdict.R` is run again. A cell that fails again makes the run invalid. There is no third seed.

**Step 1. Within a group.** Cells: the 480 null cells of the exact arm and the null cells of the two TPB layouts (largest value over their 12 tested groups); 482 cells. Metric: the exact per-group probability of "too narrow", and of "too wide", under the null.

| Outcome | Condition |
|---|---|
| 1-KEEP | D's "too narrow" rate does not exceed `cov_p` in any cell |
| 1-EITHER | D exceeds in at least one cell; neither B nor J exceeds in any cell |
| 1-BONFERRONI | D exceeds; B in no cell; J in at least one |
| 1-JOINT | D exceeds; J in no cell; B in at least one |
| 1-NONE | D exceeds; B and J each exceed in at least one cell |

- Kept for Step 2: D after 1-KEEP and 1-NONE, B after 1-BONFERRONI, J after 1-JOINT, B and J after 1-EITHER.
- Wide check: if a kept procedure's "too wide" rate exceeds `cov_p` in any of the 482 cells, the verdict adds 1-WIDE-DEFECT with its letter.

**Step 2. Across groups**, for each kept procedure P.
- Trigger cells: the 92 simulated null cells (75 `equal`, 15 `tpbsizes`, 2 TPB).
- W: the largest exact probability of at least one false warning for P without adjustment, over the 92 cells and the two directions.
- U: the largest exact upper bound under H1 for P, over the 92 null cells, the 184 mixed cells and the two directions.
- A layout is blind in a direction when the default severity rule can produce a warning there (`ex_att_.._P_none` > 0) and Holm can reject nothing (`ex_poss_.._P_H1` = 0).

| Outcome | Condition |
|---|---|
| 2-NONE-NEEDED | W does not exceed `cov_p` |
| 2-CAP-UNCONFIRMED | W exceeds `cov_p` and U exceeds `cov_p` |
| 2-CAP-BLIND | W exceeds, U does not, and at least one of the 92 layouts is blind in a direction |
| 2-CAP-HOLDS | W exceeds, U does not, and no layout is blind |

**The verdict line.** `VERDICT: <Step 1 outcome>[ + 1-WIDE-DEFECT(..)] ; <P>: <Step 2 outcome> ; ...`. Below it, the indication line of 2026-12-11, not deciding. Below that, the coverage reading of section 11.

**Reported with the verdict, not deciding.** As in CHA-044 (its section 7, last list), with the TPB numbers for 12 tested groups and 3 miscalibrated ones in the mixed cells. Added: the two TPB layouts of the bundled sheet under the current rule (J with H1): largest per-group null rates, the exact probability of at least one false warning without adjustment, the exact upper bound under the cap, the simulated rate under the cap, whether each layout is blind, and the share of groups with n >= 10 that can reach a warning without and with the cap. Also added: the line that the same rule gives for a part of the cells (those that do not depend on the sheet, those that do, and the two TPB layouts alone), with the largest rates, bounds and numbers of blind layouts in the cells that depend on the sheet.

**Scope.** As in CHA-044: the bound is certified for the check's own null with known loadings. Fitted programs, in which tau is estimated from the same rows, are not covered (register entry PRG-019). `verdict.R` prints this with every verdict.

## 8. From the verdict line to the record

The mapping of `studies/sim3-defaults/PROTOCOL.md`, section 5, row CHA-044: exit 2 (stop) and exit 3 (invalid run) give no record; 1-KEEP with 2-NONE-NEEDED gives W; any other combination gives C.

The mapping is applied to the bundled sheet only under COVERED (with or without a changed blind list), where the record is CHA-044's C. Under NOT COVERED there is no record until the cause is known (section 11).

CHA-044's proposals for each outcome (its section 8) were proposals for a change away from D. The maintainer has made that change (J with the cap). The proposals of this study follow from the coverage reading (section 12).

## 9. Limits

CHA-044's limits hold (its `protocol.md`, section 9): known loadings only, with the illustration from fitted programs given there; the reference forecaster's blocks treated as independent; miscalibration as a misstated SD only; groups independent; one forecaster at a time; thresholds at their defaults; n up to 100; one Holm family.

Specific to this study:
- The design goes beyond the bundled sheet: r^2 of .64 and .80, 50 tested groups and n = 100 do not occur in its fit (12 tested groups, 5 to 35 rows, mean r^2 about .46 for the commitments and .05 for the reference).
- The other 2,925 cells repeat CHA-044's. If the code still computes the same numbers, only the layouts that depend on the sheet can change the coverage reading. An error or a change of the code could change it through any cell; section 11 says how this is told apart.
- The reading covers the sheet with md5 7b26e1ad2c1bf1606216d6fd38805517. Another sheet needs another run.
- A user's own sheet has its own groups. Neither CHA-044 nor this study covers it, except through the `equal` and `tpbsizes` layouts.

## 10. Run plan

**Commands** (from any folder; `--repo` defaults to the repository that holds the script):
- Pins: `Rscript --vanilla studies/sim7-coverage-release/run.R --mode=pins`. Prints each pinned value beside the value computed from the checkout. Exit 0 when all are equal. Writes nothing.
- Pilot: `Rscript --vanilla studies/sim7-coverage-release/run.R --out=<pilot folder> --mode=pilot --cores=6`.
- Full run: `Rscript --vanilla studies/sim7-coverage-release/run.R --out=<out> --mode=full --cores=10`.
- Verdict: `Rscript --vanilla studies/sim7-coverage-release/verdict.R --out=<out> --cha044=<cells.csv of the CHA-044 full run>`.
- `--out` may instead be set by the environment variable `QTPR_SIM7_OUT`, and `--cha044` by `QTPR_CHA044_CELLS`. `<out>` is a new, empty folder outside the repository.

**Pins.** `run.R` stops before it computes anything unless:
- the md5 of `inst/extdata/tpb.csv` is 7b26e1ad2c1bf1606216d6fd38805517;
- the package part of the code stamp is 24290368ebc596cc54d53ed6ef371a7e;
- the fit gives 267 scored rows in 35 groups (commitments) and 266 rows in 35 groups (reference), with the tested groups and sizes of section 3, in that order.
- No option overrides a pin.
- The stamp is CHA-044's: the md5 of the list of md5 sums of `DESCRIPTION`, `NAMESPACE`, the files under `R/` and `data/`, and `inst/extdata/tpb.csv` (22 files), written with `writeLines()`. It depends on the line endings of the checkout. The pin is the value for a Windows checkout of 1d9a567 with `core.autocrlf = true`, where those files have CRLF endings. On a checkout with LF endings the stamp differs and `run.R` stops. Then run `--mode=pins` there, and amend the pin before the freeze.

**Identity of a run.** As in CHA-044: the code stamp (md5 of `run.R` and the package part) in every cell file and in `cells.csv`; `manifest.txt` with a "started" block (mode, arguments, stamp, md5 of `run.R`, `verdict.R` and `protocol.md`, R version, package version, git commit and uncommitted changes) and an "ended" or "aborted" block; the package files hashed again after the workers have loaded them and at the end. A warning inside a cell is an error.

**Resuming.** An interrupted run is continued by the same command with the same `--out`. `run.R` skips a cell when its file carries the same code stamp, mode, number of programs and seed base, and it reads the finished tables of group types from `tables/`. A cell that was being computed at the interruption starts again. The number of cores may change; the numbers do not depend on it. `run.R` and the pinned package files must not change in between: then the stamp differs, and `run.R` stops or computes every cell again. Before the second start, no process of the first may be left. Tested on the pilot: the run was stopped by ending its processes after 145 s, with 23 of 26 cells finished; the second start computed the other 3; `cells.csv` has the md5 of an uninterrupted pilot (ef84e8f8ddabfd39b53cb864b0163b33).

**Seeds.** CHA-044's: L'Ecuyer-CMRG; `set.seed(4404401)` for the full run and 9404401 for the pilot; `nextRNGStream()` once per cell index; `nextRNGSubStream()` once per chunk; chunk size floor(1e6 / rows per program); reseed base + 1.

**Reproduction of the cells that do not depend on the sheet.** The verdict command is always given with `--cha044` (or `QTPR_CHA044_CELLS`). `verdict.R` then compares cells 1-2925 with that file, every column but the code stamp. It prints the file's md5 and whether it is the CHA-044 full run (`cells.csv`, md5 8e58a1e29076584a4a68d617481308e5) or not, the number of values that differ, how many of them are exact values, the cells, and the largest difference. Equal values are expected: the design, the seeds and the functions that compute these numbers are the same. The comparison does not decide. Section 11 uses it to say whether NOT COVERED is a statement about the sheet. Without the option, or with another file, `verdict.R` says so and still prints the verdict.

**Pilot.** 26 cells of the full grid with CHA-044's pilot ids: 13 exact and 13 simulated with 2,000 programs each, every layout, all seven scenarios, and both TPB layouts. Its `ex_` columns are blank. It is read for its structure, its checks and its timing only. `verdict.R` refuses pilot output (exit 2).

**Run time.** Estimated from CHA-044's timing tables. The factors are new cost divided by old cost. They were measured on 2026-12-21 by running CHA-044's frozen code and this code in turn in one process, in processor time, for group sizes of 5 to 100 rows. The factors for the TPB rows come from the pilots.

| Part | CHA-044, core-seconds | Factor | This study, core-seconds |
|---|---|---|---|
| draws, `equal` | 22,723 | 1 | 22,700 |
| draws, `tpbsizes` | 3,416 | .76 to .79 (mean size 19.25 against 28.6) | 2,600 to 2,700 |
| draws, TPB | 265 | .8 to 1.2 | 210 to 320 |
| exact values, cells that do not depend on the TPB fit | 1,819 | 1 | 1,820 |
| exact values, TPB | 433 | .5 to 1 | 220 to 430 |
| direct path, `equal` and `tpbsizes` | 3,530 | 1.2 to 3.1; 7.9 for 100 independent rows (10 core-seconds) | 7,800 to 8,800 |
| direct path, TPB | 62 | 3.2 to 5.8 | 200 to 360 |
| tables, group types without TPB | 2,182 | 1.8 to 2.7; 5 to 7.5 for 50 to 100 independent rows (19 core-seconds; elapsed time) | 4,000 to 5,900 |
| tables, TPB group types | 22 | 7 to 9.5 | 160 to 210 |
| **Total** | **34,452** | | **39,700 to 43,200** |

- The direct path and the tables cost more because `chk_coverage()` now computes the joint null distribution of every group.
- An earlier measurement, in elapsed time and with the first pilot, gave 43,000 to 48,800 core-seconds. The estimate uses the whole range, 39,700 to 48,800.
- **10 cores.** CHA-044's full run took 3,493 s on 10 cores of the same computer, 9.86 core-seconds per second. At that rate: 67 to 82 minutes. With CHA-044's allowance of 1.25: 84 to 103 minutes. Plan for 2 hours.
- **8 cores.** Scaled by 10/8: 84 to 103 minutes, and 105 to 129 minutes with the allowance. Plan for 2.5 hours. No run on 8 cores was timed.
- These times assume that no other large job runs. The pilots of 2026-12-21 ran beside about ten other R processes, and the draws of the pilot cells, whose code has not changed, took 2.3 to 4.9 times as long as in CHA-044's pilot.

## 11. What the verdict decides: the coverage reading

The reading is made only when `verdict.R` gives a verdict: the gates pass and the output is a full run. It compares the outcome of the rule of section 7 with CHA-044's record.

- **C1.** The verdict line equals CHA-044's, character for character: `1-EITHER ; B: 2-CAP-BLIND ; J: 2-CAP-BLIND`. It is the line of the whole design, not of the sheet's groups alone.
- **C2.** Read only when C1 holds. For B and for J, the layouts that depend on the sheet (the 15 `tpbsizes` and 2 TPB trigger cells of Step 2) and are blind in a direction are those of CHA-044: "too narrow" in `tpbsizes` with G = 20 and G = 50 at r^2 = .80; none in the "too wide" direction; neither TPB layout. CHA-044's list was read from its `cells.csv` (md5 8e58a1e29076584a4a68d617481308e5). For J it agrees with the table in `?qtp_check` (`R/check.R:390-408`), which lists the layouts of J only.

| Outcome | Condition | What it says |
|---|---|---|
| **COVERED** | C1 and C2 | With the bundled sheet's groups in the three layouts that depend on the sheet, the verdict line of the whole design is the same, and the same layouts that depend on the sheet are blind. The record of CHA-044 (C) covers the bundled sheet. |
| **COVERED, BLIND LIST CHANGED** | C1, not C2 | The verdict line of the whole design is the same, so the record of CHA-044 (C) covers the bundled sheet. The list of blind layouts differs for J, for B, or for both. `verdict.R` names the procedure, the layouts that became blind and those that stopped being blind. If only B's list differs, the list of the rule in use (J with the cap) is the same. |
| **NOT COVERED** | not C1 | The verdict line differs. There is no record for the bundled sheet until the cause is known: neither CHA-044's record nor this run's verdict line is entered for it. |

- `verdict.R` prints `COVERAGE: <outcome>` below the indication line, and exits 0 under all three.
- C1 and C2 compare outcomes of the rule of section 7. They add no threshold to `cov_p`, TOL, NUM and GATE.
- The `equal` layouts are not part of C2. They do not depend on the sheet; their reproduction is reported (section 10).
- C2 reads B as well as J, because CHA-044's record names both. A change for B alone gives "BLIND LIST CHANGED" although the package does not use B. This makes the reading harder to pass, not easier. No past work or simulation asks for it; it follows the wording of the record.
- Section 14 names the only changes of the list that CHA-044's published layouts leave open. `verdict.R` marks any other change, among them a blind TPB layout, as one to check for a computation error first.

**What COVERED does not say.** The cells that do not depend on the sheet already give CHA-044's verdict line. The cells that depend on it can only break the line, by a rate or a bound above `cov_p`. COVERED says that they did not. It does not say that the rule, applied to the 12 groups alone, gives the same line: in CHA-044 neither TPB layout was blind, so on those two layouts alone the rule would have given 2-CAP-HOLDS. `verdict.R` prints the line of each part of the cells (reported, not deciding).

**NOT COVERED: finding the cause.** `verdict.R` prints each condition of CHA-044's line that fails, the cells that break it, and how many of them depend on the sheet.
- If a cell that does not depend on the sheet breaks C1, or a condition that such cells met in CHA-044 is met by no cell, the result is not a statement about the sheet. It points to an error in the computation or a change of the code.
- It can be a statement about the sheet only when every breaking cell depends on the sheet and the exact values of cells 1-2925 equal those of the CHA-044 run. The derivations of section 14 exclude this for every layout with known loadings, so an error must be ruled out first.
- If the cause is an error, the run gives no record. The repaired script is a new freeze and a new run.
- If the cause is the sheet's groups, the maintainer decides what follows. This run's verdict line is then the record for the bundled sheet, by the mapping of section 8.

## 12. What each coverage outcome would change

These are proposals. The maintainer decides.

| Outcome | Code | Documentation and register |
|---|---|---|
| COVERED | none | Record that CHA-044's record covers the sheet with md5 7b26e1ad2c1bf1606216d6fd38805517. In `?qtp_check` (`R/check.R:360-417`), check every number against this run and replace those that describe the earlier sheet: the largest "too wide" rate, set by `tpb_commitment` in CHA-044 (`:365`); the price of the cap in the two TPB layouts, with "3 of the 12" (`:372-376`); the means over the 77 layouts that include `tpbsizes` (`:376-379`); the sizes of the TPB-sizes layout (`:393`); "12 tested groups" (`:408`). Drop the sentence that CHA-044's TPB numbers describe the earlier sheet (`:332-335`). |
| COVERED, BLIND LIST CHANGED, for J | none from this test | As for COVERED, and change the count of blind layouts (`R/check.R:390`) and their table (`:395-406`). If a TPB layout is blind for J, check the computation first (section 14). If it is right, `?qtp_check` must say that this coverage check cannot warn in that direction on the bundled sheet. A cap with another family or level is a new choice and needs its own register entry. |
| COVERED, BLIND LIST CHANGED, for B only | none from this test | As for COVERED. Enter B's list in the register row of CHA-044. The count and the table in `?qtp_check` describe J and stay as they are. |
| NOT COVERED | none from this test | No record is entered. Find the cause as section 11 says. The maintainer decides what follows. |

## 13. Differences from CHA-044

Unchanged: the decision rule (Steps 1 and 2, the outcomes, TOL, NUM, GATE, and MARGIN and LIBERAL as indication only); gates G2 and G3, and G0 but for the numbers of row 6; the gate counts (482, 960, 92, 276, 10,764); the seeds (4404401, 4404402, 9404401) and the stream and chunk scheme; 50,000 and 2,000 programs; the cell grid and its ids; the procedures D, B, J, S and the layers none, H1, H2; the 285 columns of `cells.csv`; the 26 pilot cells; the exit codes; the mapping to a record. Gate G1 is CHA-044's plus the conditions of rows 7 to 9, which can stop a cell or fail the gate and cannot change an outcome.

| # | File | What changed | CHA-044 | This study | Why |
|---|---|---|---|---|---|
| 1 | run.R | Package source | the frozen byte copy of 2026-12-18 (qtpR 0.0.1.9006) | the repository at 1d9a567 (qtpR 0.2.0), loaded with `pkgload::load_all()` | The question is about the current code and the bundled sheet. |
| 2 | run.R, verdict.R | Package stamp pin | a5c0bfccb4679c5994df2e8ec30d7f81 | 24290368ebc596cc54d53ed6ef371a7e | Other package files. Same definition, computed by `--mode=pins`. |
| 3 | run.R, verdict.R | Sheet pin | 712943f1407979d6cf5dc97d5f955787 | 7b26e1ad2c1bf1606216d6fd38805517 | The bundled sheet. |
| 4 | run.R | Pins of the fit | the sorted tested sizes only (45 ... 9; 44 ... 9) | the tested groups by label with their sizes, the scored rows (267, 266) and the groups (35, 35) | Computed from the bundled sheet, not copied. Labels and counts make a change of the sheet visible in the message. |
| 5 | run.R | `tpbsizes` sizes | 45, 44, 42, 42, 32, 25, 23, 12, 12, 9 | 35, 35, 33, 31, 19, 16, 15, 13, 12, 12, 5, 5 | The commitment sizes of the bundled sheet, as CHA-044 used those of its sheet. |
| 6 | run.R, verdict.R | TPB layouts | 10 tested groups of 33 (commitments) and 32 (reference); 2 miscalibrated in the mixed cells | 12 tested of 35 and 35; 3 miscalibrated | The bundled sheet; the rule ceil(.2 G) is CHA-044's. |
| 7 | run.R | Identity check of the TPB inputs against `qtp_check()` | verdict from `chk_verdict()` | verdict from `chk_verdict_joint()`, plus `chk_coverage_holm()` | `qtp_check()`'s coverage table now has these columns; the check compares the whole table at tolerance 0. |
| 8 | run.R | Checks of the tables of a group type | `chk_verdict()` on every count pair | also `chk_joint_dist()`, `p_narrow` and `chk_verdict_joint()` against the tabulated J (section 6) | The code applies J with H1 (section 1). The run must show that the package's functions give the numbers the rule reads. |
| 9 | run.R | Direct path and self-test | `chk_coverage()` and `chk_verdict()` | also `p_narrow`, `chk_verdict_joint()` and `chk_coverage_holm()` against the tables; self-test of `chk_joint_dist()` against the run's own joint distribution | As row 8. A mismatch fails gate G1. |
| 10 | run.R | `--mode=pins` | none | prints the computed values beside the pins; writes nothing | The pins are computed by the script, not copied, and can be checked on any checkout. |
| 11 | run.R, verdict.R | Paths | `--repo` required; a machine path in comments and messages | `--repo` defaults to the repository that holds the script; `--out` from `QTPR_SIM7_OUT`; `--cha044` from `QTPR_CHA044_CELLS`; no machine path | No personal paths in repository files. |
| 12 | run.R, verdict.R | Labels | "CHA-044 run", "CHA-044 verdict", "frozen copy" | "sim7 run", "sim7-coverage-release verdict", "repository at 1d9a567", "release sheet" | Identification of the output. |
| 13 | run.R | Group types of the TPB tables | indices from the commitment list for both layouts | indices from each layout's own list | Both lists have the same length here (12), so nothing changes; the change prevents an error if they differ. |
| 14 | verdict.R | G of the TPB layouts and printed counts | 10; "2 of 10" | 12, and counts read from the data ("3 of 12") | The bundled sheet. |
| 15 | verdict.R | Coverage reading | none | C1, C2 and the `COVERAGE:` line; CHA-044's verdict line and blind list as constants; the cells that break C1; which procedure's list changed (section 11) | The question of this study. |
| 16 | verdict.R | "What to do next" | proposals for a change away from D (CHA-044, section 8) | proposals for each coverage outcome (section 12) | The change away from D has been made. |
| 17 | verdict.R | Reported block on the two TPB layouts under J with H1 | none | added (section 7) | `?qtp_check` cites these numbers; they must come from the bundled sheet. |
| 18 | verdict.R | Reproduction of cells 1-2925 | none | reported with `--cha044`, with the md5 of the CHA-044 run as a constant (section 10) | Shows whether the current code repeats CHA-044's numbers where the sheet plays no part. Not deciding; section 11 uses it to read NOT COVERED. |
| 19 | verdict.R | Option names | letters only | letters and digits | For `--cha044`. |
| 20 | folder | Files not copied | `NOTES.md`, `checks/` | none | `NOTES.md` records CHA-044's review. `checks/crosscheck.R` reads exact values of cells; reading them before the freeze would show final values of the TPB cells. |
| 21 | folder | `.gitattributes` | covered by `studies/sim3-defaults/.gitattributes`, with the same line `* -text` | its own `.gitattributes` with `* -text`; the files have LF line endings | The files are stored byte for byte, so the md5 sums in the manifest match any checkout. |
| 22 | protocol.md | Sections | CHA-044's 1-10 and "Changes after review" | sections 1 (the current rule), 11 to 16 added; the review history not copied; sections 5 and 6 refer to CHA-044's | The question of this study. The review history is CHA-044's. |
| 23 | (run time) | Cost per cell | | direct path: 1.2 to 3.1 times as much, 7.9 for 100 independent rows, 3.2 to 5.8 in the TPB layouts; tables: 1.8 to 2.7 times, 5 to 7.5 for 50 to 100 independent rows, 7 to 9.5 for the TPB group types (section 10) | `chk_coverage()` now computes the joint distribution of each group. Not a design change. |
| 24 | protocol.md | Blocks of `tpb_reference` | "one per relation and year of evidence" | "one per relation and reference forecast (its value and its SE)" | Wording only. The block key in the code (relation, `ref_delta`, `ref_delta_se`) is the same in both files. |
| 25 | protocol.md | The register's rule | quoted at the head of section 7 | quoted in section 15 | Section 7 restates the operational rule only. |
| 26 | verdict.R | The rule applied to a part of the cells | none | reported (sections 7 and 11) | Shows which cells fix the verdict line. Not deciding. |

## 14. What is foreseeable, and what was seen before the freeze

**C1 can be predicted without the run.**
- D exceeds `cov_p` in the exact arm, which does not depend on the sheet (CHA-044: 314 of the 480 exact cells, and both TPB cells). B holds the rate by Bonferroni's inequality and J by construction. So Step 1 gives 1-EITHER.
- W exceeds `cov_p` and blind layouts exist among the 75 `equal` layouts, which do not depend on the sheet (CHA-044: 20 for B, 16 for J). U is at most `cov_p` for B and J by Holm's bound. So Step 2 gives 2-CAP-BLIND for B and for J.
- C1 can fail only if a computation fails, or a cell gives a rate that the derivations exclude.

**Most of C2 can be predicted too**, from CHA-044's published layouts and the pinned group sizes.
- A layout is blind in a direction when none of its m tested groups can reach a p below .025/m. The smallest p a group can reach is the null probability that no row lies inside the 95% interval for J, twice that for B, and the null probability that all rows lie inside the 50% interval for "too wide".
- Given the shared error of a block, its rows are independent. A further row multiplies by a factor of at most 1. For the first probability every row's factor rises with the size of the shared error; for the second every factor falls. A larger loading makes a row more likely to be large, or small, together with the shared error. So the smallest p never rises when a row is added, never falls when a loading rises, and never rises when a block is split. This is an argument made for this protocol, not a cited result. Computed with the package's functions on 300 random groups of 3 to 9 rows, for both probabilities, each of the three statements held every time. None of these groups is in the design.

| Layouts that depend on the sheet | What follows | From CHA-044's published layouts |
|---|---|---|
| `tpb_commitment`, `tpb_reference` (12 tested groups; the largest has 35 rows; the largest row r^2 in a tested group is .603 and .500) | not blind for B or J in either direction | `equal`, n = 20, G = 20, r^2 = .64 is not blind for B or J in either direction |
| `tpbsizes`, r^2 = 0, .25, .50 | not blind | `equal`, n = 20, at the same r^2, is not blind at any G |
| `tpbsizes`, r^2 = .64 | "too wide": not blind. "Too narrow": not blind for J, nor for B with G = 5 and 20 | `equal`, n = 20, r^2 = .64 |
| `tpbsizes`, r^2 = .80, "too narrow" | G = 5: not blind. G = 20 and 50: blind for B and J | `equal`, n = 20, G = 5 is not blind; `tpbsizes` with sizes up to 45 is blind at G = 20 and 50, and sizes up to 35 reach no smaller p; the uncapped rule can warn at n = 20 |
| **Open:** `tpbsizes`, r^2 = .80, "too wide", G = 5, 20 and 50 (the same p for B and J) | not known | `equal` is blind at n = 20 and not at n = 50 |
| **Open:** `tpbsizes`, r^2 = .64, "too narrow", G = 50, B only | not known | `equal` is blind for B at n = 20 and not at n = 50 |

- So CHA-044's list cannot lose an entry. Only the four open entries can be added. For J, the rule in use, these are the three "too wide" entries.
- None of the four is a layout of the bundled sheet. Its fit has 12 tested groups, and no row of a tested group has an r^2 above .603.
- A blind TPB layout, a lost entry or any other added entry would point to a computation error. Sections 11 and 12 keep a branch for them.

**What the run adds.** The four open entries. The check that the current code repeats CHA-044's numbers in cells 1-2925 and passes the gates. The numbers of the two TPB layouts for the bundled sheet, which `?qtp_check` cites; they are reported and do not decide. The maintainer can weigh this against the run time (section 10) before the full run starts.

**Seen before the freeze.**
- CHA-044's published results: its report section, its verdict log, its `cells.csv` (read for the blind list and for timing) and its timing tables.
- The fit of the bundled sheet: the inputs of the two TPB layouts (rows, groups, sizes, blocks, mean loadings) and, while checking the columns of the coverage table, that table for the observed data.
- The first pilot of this study, on commit c6166f1 with its stamp (4 cores, 241.6 s; manifest and timing). Its `ex_` columns are blank. Its simulated values in the TPB and `tpbsizes` cells were not printed. Read: the structure (G and group counts of the TPB cells, missing values), the checks (`n_direct_mismatch` 0, `num_err` and `marg_err` at most 2.3e-12), and a count of differing values between its 21 cells that do not depend on the sheet and the same cells of CHA-044's pilot (0 of 284 columns).
- The final pilot of this study, on commit 1d9a567 with the pins of section 10: once interrupted and resumed, once without interruption, and four of its cells alone (6, 6 and 4 cores). Read: the manifest, the timing, the structure, the checks (`n_direct_mismatch` 0, `num_err` at most 2.4e-12, `marg_err` at most 3.0e-14) and counts of differing values: none between the runs, and none between its 21 cells that do not depend on the sheet and the same cells of CHA-044's last pilot (284 columns, and the exact values in the cell files). No simulated or exact value of a TPB or `tpbsizes` cell was printed.
- A comparison of run times between CHA-044's code and this code. It printed times only.
- `verdict.R` run on files made from CHA-044's `cells.csv` with the TPB cells relabelled to 12 groups and single values changed, to exercise its outcomes. These files are not results of this study.
- Two reviews of 2026-12-21. One of them reports a yes/no answer on this design: in the 14 TPB cells and in 12 `tpbsizes` cells the exact upper bounds of B and J under the cap are at most .025. A script among the scratch files of the other review asks whether any p that C2 reads lies within 1% of its threshold and prints yes or no; its answer is not in the findings and was not read for this version. No value of a TPB or `tpbsizes` cell, and none of the four open entries, was reported.
- For the revision after the reviews: CHA-044's `cells.csv` again (its blind lists, the counts quoted above); the largest row r^2 of the two TPB layouts; the random groups named above. The pilot was then run once more and read as before. Its result is in `README.md`.
- No threshold was set after any of this. The reading adds none.

## 15. The five rules of sim3-defaults

`studies/sim3-defaults/PROTOCOL.md`, section 2, has five rules that the maintainer accepted on 2026-12-18. They apply here as follows.

- **Rule 1** (the register's wording binds). The register's rule for CHA-044 is: "use cov_p/2 for each narrow test (Bonferroni), or one test of the joint count, so that the per-group rate is at most cov_p; report Holm-adjusted p across groups, or cap at a note unless the Holm-adjusted p < cov_p." The code applies the second and the fourth of these. The decision rule of section 7 is CHA-044's reading of these words, unchanged.
- **Rules 2 and 3** (harder amendments stand; an easier one made after numbers were visible does not decide alone, and both readings are reported). The new elements were written after all numbers of CHA-044 were visible, and before any number of this study was. "Easier" means easier for the present rule to keep CHA-044's record.
  - The 119 cells with the bundled sheet's groups: no direction was chosen. Every value is read from the sheet by CHA-044's definitions. This is the redesign of 119 cells that the rule-5 rerun did not make (`report/RERUN-RULE5.md`, option B), here as a test of its own.
  - C1 asks for the same line, not only for the same record letter: harder.
  - C2 reads B as well as J: harder.
  - The conditions added to gate G1: harder.
  - C1 without C2 still counts as covered: easier than asking for both. So both readings are in the outcome's name. COVERED means that both hold. COVERED, BLIND LIST CHANGED means that the reading that asks for both fails.
- **Rule 4** (a comparison the simulation cannot resolve is never a warrant). The deciding values are exact. Monte Carlo error enters only through the gates.
- **Rule 5** (the rerun on the release sheet with only the checksum changed). That rerun could not be made for CHA-044. This is a new test, option (c) of question N1 in `RULINGS.md`. Its answer holds for the sheet with md5 7b26e1ad2c1bf1606216d6fd38805517 only.

**A record is not a warrant.** The register cites CHA-044's run "as evidence for this record, not as a warrant for the former default or for the new behavior". The mapping of section 8 gives a warrant (W) only for 1-KEEP with 2-NONE-NEEDED, that is, only for the former default D. COVERED carries record C, with its evidence and its limits, to the bundled sheet. It is not a warrant for the joint test or for the cap.

## 16. Changes after the reviews of 2026-12-21

Two reviews examined the first version before the freeze. The rule, C1, C2, the gates, the design and `run.R` did not change. `verdict.R` and the text changed:

- `verdict.R` stopped with an error when no layout that depends on the sheet was blind for B or for J. It now treats this as an empty list.
- NOT COVERED was entered as the record for the sheet, whatever its cause. It now gives no record until the cause is known, and `verdict.R` names the cells that break C1.
- COVERED was worded as if the rule had been applied to the sheet's groups alone. It now speaks of the verdict line of the whole design, and `verdict.R` prints the line of each part of the cells.
- A changed list for B alone was said to change `?qtp_check`. It does not.
- `verdict.R` checks the md5 of the CHA-044 file.
- Corrected in the text: the cell ids of the two TPB layouts (section 4); where the package's functions are checked (sections 1 and 6); what is foreseeable of C2 (section 14); rows 21 and 23 of section 13. Added: rows 24 to 26, and section 15.
