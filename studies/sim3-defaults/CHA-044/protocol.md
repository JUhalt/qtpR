# CHA-044. Coverage verdict rule of `qtp_check()`: protocol

Written 2026-12-11, before any run of `run.R`. Repaired on 2026-12-18 after two independent reviews (statistics, code), before any full run. No full run has been made.
Package: qtpR 0.0.1.9006. The code under `R/`, `inst/`, `DESCRIPTION` and `NAMESPACE` is the same at commits a9ca985, e0c31f2 and 5ae7789 (`git diff`).
The decision rule of 2026-12-11 was fixed before the first pilot. The repair changed it. The last section, "Changes after review", lists every change and says what was known when it was made.
The first version of the four files is kept in `before-repair/`.

## 1. The default

**What the code does.** `qtp_check()` tests, for each group, whether the 50% and 95% predictive intervals cover too few or too many rows.
A group is a relation in a `qtp()` fit and a review x relation in a `qtp_reviews()` fit.

- `chk_coverage()` (`R/check.R:1090-1117`) counts, per group, the rows with |z| <= qnorm(.75) (`x50`) and with |z| <= qnorm(.975) (`x95`).
- It returns three one-sided p-values (`R/check.R:1102-1111`):
  - `p_narrow50` = P(X50 <= x50), `p_wide50` = P(X50 >= x50), `p_narrow95` = P(X95 <= x95).
  - With no shared forecast error the counts are binomial (n, .5) and (n, .95).
  - Otherwise the null distribution comes from `chk_count_dist()` (`R/check.R:1060-1085`): Poisson-binomial given each shared error, integrated over it on 281 nodes.
  - The shared-error model is z_i = sqrt(1 - r_i^2) e_i - r_i c_b, with loading r_i = shared SD / predictive SD (`chk_loading()`, `R/check.R:957-962`). The mean of r_i^2 is reported as `shared_r2`.
- `chk_verdict()` (`R/check.R:1119-1122`) gives the verdict:
  - "too narrow" if min(`p_narrow50`, `p_narrow95`) < `cov_p`;
  - else "too wide" if `p_wide50` < `cov_p`;
  - else "ok".
- `cov_p` defaults to .025 (`qtp_check_thresholds()`, `R/check.R:458`).
- `check_run()` applies the verdict to groups with at least `cov_min_n` = 5 rows (`R/check.R:1921`).
- Each verdict other than "ok" becomes a finding: a warning with at least `cov_warn_n` = 10 rows, a note otherwise (`R/check.R:1932-1955`).
- The rule runs twice: for the commitments (`coverage_narrow`, `coverage_wide`) and for the reference forecaster (`ref_coverage_narrow`, `ref_coverage_wide`).

**When a user meets it.** In every `qtp_check()` call that includes the calibration checks, which is the default (`checks = "all"`).

**Why it matters.**
- "Too narrow" takes the smaller of two p-values and compares it with the level of one test. The register shows that its size then exceeds `cov_p` for most n when rows are independent.
- Nothing adjusts for the number of groups. A warning in any group gives the calibration assumption a WARN.
- The shared-error null has never been examined for this rule.

## 2. The question

1. Under a correctly specified null with known loadings, does the per-group rate of "too narrow" (and of "too wide") stay at or below `cov_p`?
2. If not, do the register's two remedies restore it: `cov_p`/2 for each narrow test, and one test of the joint count? What does each cost in power?
3. Under the same null, how often does a program get at least one false coverage warning? Does a Holm cap across groups hold that rate at `cov_p`? Does the cap leave a warning possible? What does it cost in power?

The test does not ask what happens when tau is estimated from the same rows (section 9).

## 3. Data-generating process

**Model.** The test draws z directly from the null model of the check itself (`R/check.R:946-953`):

z_i = lambda_g x ( sqrt(1 - r_i^2) e_i - r_i c_b(i) ), with e_i and c_b independent N(0, 1).

- i is a row, g its group, b(i) its forecast block (the rows scored against one forecast).
- r_i is the loading. r_i^2 is the share of the row's predictive variance that it shares with its block. The loadings are known: they are the ones passed to `chk_coverage()`.
- lambda_g is the ratio of the true predictive SD to the stated one. lambda_g = 1 is the null. Blocks and groups are independent.
- Why this represents the use of the default: the check assumes exactly this model for a calibrated forecaster. It is the model under which `cov_p` is meant to hold.
- What it does not represent: a fitted program, in which tau is estimated from the rows that are then checked. There the loadings and z depend on the estimate (section 9).
- The simulator is written from this formula. It does not call the package's own null sampler (`chk_null_z()`), so the two are independent.

**True values.** Under lambda the true coverage of the stated intervals is 2 Phi(q / lambda) - 1:

| Scenario | lambda | Stated SD / true SD | True 50% coverage | True 95% coverage |
|---|---|---|---|---|
| null | 1 | 1 | .5000 | .9500 |
| narrow_125 | 1.25 | .80 | .4105 | .8831 |
| narrow_167 | 1/.6 | .60 | .3143 | .7604 |
| wide_080 | .8 | 1.25 | .6008 | .9857 |
| wide_060 | .6 | 1.67 | .7391 | .9989 |

- The two narrow levels are "intervals 20% and 40% too narrow", the range named in the register's entry CHA-075. The two wide levels mirror them on the log scale.
- Mixed scenarios: `mixed_narrow` and `mixed_wide` give lambda = 1/.6 (or .6) to 20% of the tested groups (rounded up) and lambda = 1 to the rest.

**Layouts.**

| Layout | Groups | Rows per group | Blocks | Loading |
|---|---|---|---|---|
| `single` (exact arm) | 1 | n | 1 | the same r^2 for every row |
| `equal` | G | n | 1 per group | the same r^2 for every row |
| `tpbsizes` | G | drawn per program, with replacement, from 45, 44, 42, 42, 32, 25, 23, 12, 12, 9 | 1 per group | the same r^2 for every row |
| `tpb_commitment` | 33 (10 tested) | as in the TPB fit | as in the TPB fit: 1 per relation | each row's own r_i from the fit |
| `tpb_reference` | 32 (10 tested) | as in the TPB fit | as in the TPB fit: one per relation and year of evidence | each row's own r_i from the fit |

**Values taken from the bundled TPB data** (`inst/extdata/tpb.csv`, read by `qtp_read()`, fitted by `qtp(commitment = "provided")`):
- 324 scored rows in 33 relations. Ten relations have 5 or more rows: 45, 44, 42, 42, 32, 25, 23, 12, 12 and 9. These are the `tpbsizes` sizes.
- Commitments: one block per relation. Mean r^2 per tested relation is .45 to .52 (`shared_r2` over all rows .458).
- Reference: 322 rows. Tested relations have 9 to 44 rows in 8 to 21 blocks, the largest block 6 rows. Mean r^2 per tested relation is .035 to .084.
- `run.R` rebuilds these layouts at run time from the fit. It stops if the tested sizes differ from the ones above, or if its rebuilt inputs do not reproduce the `coverage` table of `qtp_check(fit, checks = "calibration", B = 0)` exactly.
- The two TPB layouts use the fit's loadings as fixed, known numbers. They are not a simulation of fitted programs.

**Values taken from the earlier validation study** (`studies/sim2-validation`): none numeric. Its generators produce estimates for whole programs with an estimated tau, so the z they give do not satisfy the check's null exactly. Its conventions are used: the program as the experimental unit, binomial Monte Carlo SEs, one L'Ecuyer-CMRG stream per cell, equal cell weights, and "within 4 MCSE" for analytic expectations (`PROTOCOL-AMENDMENT.md` sections 1, 7 and 8).

**How the null is known to hold.**
- By construction: z is drawn from the model that defines the null.
- By check: in every simulated cell the program means of z0, z0^2 and -z0 c (z0 is z before scaling by lambda) are compared with 0, 1 and the mean loading.
- By an independent route: the simulated per-group rates are compared with rates computed by quadrature, which shares no code with the simulator (section 7, gates).
- The quadrature itself was checked before the first pilot against a third grid (6,401 nodes on [-10, 10]) for n = 5, 20, 100 and every loading and scenario: verdict probabilities agree to 2e-15 (`checks/dev2_quadrature.R`; only differences were printed).

## 4. Factors and cells

**Exact arm** (no random numbers): one group.

| Factor | Levels |
|---|---|
| n | every integer 5 to 100 (96 levels) |
| loading r^2 | 0, .25, .50, .64, .80 |
| scenario | null, narrow_125, narrow_167, wide_080, wide_060 |

96 x 5 x 5 = 2,400 cells.

**Simulation arm**: programs.

| Layout | n | G (tested groups) | loading r^2 | scenarios | Cells |
|---|---|---|---|---|---|
| `equal` | 5, 10, 20, 50, 100 | 5, 20, 50 | 0, .25, .50, .64, .80 | 7 | 525 |
| `tpbsizes` | TPB sizes | 5, 20, 50 | 0, .25, .50, .64, .80 | 7 | 105 |
| `tpb_commitment` | TPB | 10 | TPB | 7 | 7 |
| `tpb_reference` | TPB | 10 | TPB | 7 | 7 |

The 7 scenarios are the 5 above plus `mixed_narrow` and `mixed_wide`. 644 cells. 3,044 cells in all.

- Loading levels: the register lists "loading (0, .5, .8)". Read as a share of variance (r^2, the code's `shared_r2`) this is 0, .50, .80. Read as the code's loading r it is r^2 = 0, .25, .64. Both readings are run.
- **Replications:** 50,000 programs per simulated cell (the pre-set size rule, section 10).
- **Monte Carlo SE:** for a program-level rate p it is sqrt(p(1 - p) / 50,000): .0007 at p = .025 and at most .0022. For a per-group rate near .025, pooled over the true-null groups of a program (4 to 50 of them), it is at most .00035.
- The deciding metrics are exact (section 7), so Monte Carlo error enters the decision only through the gates.

## 5. Procedures compared

All use the three p-values of the package's `chk_coverage()`. A group is tested when n >= `cov_min_n` = 5.

**Within a group** (verdict):

| Code | "Too narrow" when | "Too wide" when |
|---|---|---|
| **D** default | min(p_narrow50, p_narrow95) < cov_p. Taken from the package's `chk_verdict(cv, cov_p)`. | not narrow and p_wide50 < cov_p. Also from `chk_verdict(cv, cov_p)`. |
| **B** Bonferroni | min(p_narrow50, p_narrow95) < cov_p / 2. Taken from the package's `chk_verdict(cv, cov_p / 2)`. | not narrow and p_wide50 < cov_p |
| **J** joint count | p_J < cov_p, where p_J = P0( min(PN50(X50), PN95(X95)) <= observed minimum ). P0 is the joint null distribution of (X50, X95) under the shared-error model, on the package's 281 nodes. | not narrow and p_wide50 < cov_p |
| **S** score (reported only) | p_S < cov_p, where p_S = P0(T >= observed T), T = -0.8573 n_in + 0.4435 n_mid + 4.5820 n_out. n_in, n_mid, n_out count rows inside the 50% interval, between the two limits, and outside the 95% interval. The weights are the derivatives of the log cell probabilities with respect to lambda at lambda = 1 (the locally most powerful test for independent rows). | not narrow and p_wide50 < cov_p |

- The per-group narrow p-value is min(p_narrow50, p_narrow95) for D, twice that (at most 1) for B, p_J for J and p_S for S. The wide p-value is p_wide50.
- B and J are the two remedies the register names. S is a second joint-count statistic. It is reported and cannot be chosen by the rule.
- The rejection regions are nested: B inside J inside D. J orders the count pairs as D does and stops at the largest region whose null probability is below `cov_p`.

**Across groups** (severity):

| Code | A finding is a warning when |
|---|---|
| **none** (default) | n >= cov_warn_n = 10 |
| **H1** Holm within direction ("the cap") | n >= 10 and the Holm-adjusted p < cov_p. The family is the narrow p-values (or the wide p-values) of all tested groups of one forecaster. |
| **H2** Holm across directions (reported only) | as H1, with one family of the narrow and wide p-values of all tested groups |

Otherwise the finding is a note. H1 is the register's "cap at a note unless the Holm-adjusted p < cov_p".

## 6. Metrics

**Primary** (read by the decision rule; all exact):
- `ex_null_narrow_P`, `ex_null_wide_P`: per-group probability of each verdict under the null, for procedure P. For the TPB layouts the largest value over the tested groups (`ex_null_narrow_max_P`, `ex_null_wide_max_P`).
- `ex_p_narrow_warn_P_none`, `ex_p_wide_warn_P_none`: probability that a program has at least one false warning in that direction, without adjustment. It is 1 - prod(1 - p_g) over the true-null groups with n >= 10.
- `ex_ub_narrow_P_H1`, `ex_ub_wide_P_H1`: exact upper bound on the same probability under H1. It is 1 - prod(1 - P(p_g < cov_p / m0)) over the m0 true-null tested groups. Holm rejects a true null only if one of them has p < cov_p / m0.
- `ex_att_narrow_P_none`, `ex_att_wide_P_none`: the share of the groups with n >= 10 that can reach the verdict at all: some count pair gives it.
- `ex_poss_narrow_P_H1`, `ex_poss_wide_P_H1`: 1 if Holm can reject anything in a family of all m tested groups, 0 if not. It is 1 when some count pair of some tested group has a p-value with p x m < cov_p. If it is 0, no data can produce a warning under H1.
- In the mixed cells of the two TPB layouts the miscalibrated groups are drawn at random, so the program-level values are the mean over all choices of those groups. In the `tpbsizes` layout they are computed for groups whose sizes are independent draws.

**Reported, exact:**
- `ex_alt_correct_P`: per-group probability of the correct verdict under an alternative (power).
- `ex_att_narrow_P_H1`, `ex_att_wide_P_H1`: the share of the groups with n >= 10 that can reach a capped warning on their own evidence: some count pair gives the verdict with p x m < cov_p.

**Reported, simulated** (with Monte Carlo SEs, unit = program):
- Simulated counterparts of the primary rates and of the power.
- Per-group power of a correct warning, and the probability of at least one correct warning, under none, H1 and H2. This is the price of the cap.
- Program-level rates of at least one false finding of any severity.
- The mean number of false warnings per program.
- The S procedure, and H2, throughout.

**Checks stored per cell:**
- `num_err`, the quadrature error: the largest difference between a verdict probability on the package's 281 nodes and on the 1,281 nodes.
- `marg_err`, the agreement with the package: the largest difference between the margins of the joint null distribution and the p-values that `chk_coverage()` returns.
- `n_verdict_pairs`: the number of count pairs whose verdict was taken from `chk_verdict()`.
- The number of group verdicts recomputed by the direct path and the number of programs with a mismatch.

**How the exact values are computed.**
- For each group type, the package's p-values are tabulated for every count by calling `chk_coverage()` on z vectors that realize each count.
- The verdicts of D, and the narrow verdicts of B, are taken from `chk_verdict()` itself, called on every valid count pair (x50 <= x95) at `cov_p` and at `cov_p`/2. The cell stops if they differ from the comparisons that the simulation applies.
- The joint distribution of (X50, X95) is computed by quadrature over the shared error (1,281 nodes on [-8, 8]): a trinomial mixture when the block has one loading, a dynamic program over rows otherwise, convolved over blocks.
- A verdict's probability is the sum of that distribution over the counts that give the verdict.
- The tables of a group type are the same in every cell that has the type. They are computed once per code stamp, stored under `tables/` in the output folder, and read by the cells. A cell that finds no usable file computes them itself, with the same numbers.

**How the simulation uses the package.**
- The same tables give the verdict of every simulated group.
- In every cell, the first programs (at least 100 group verdicts) are also passed as z to `chk_coverage()` and `chk_verdict()`. Their p-values and verdicts must equal the tabulated ones.

**Columns of `cells.csv`** (285; one row per cell). P is D, B, J or S. L is none, H1 or H2.

| Columns | Meaning |
|---|---|
| `cell`, `mode`, `arm`, `layout`, `n`, `G`, `loading`, `scenario`, `reps` | the cell: id, pilot or full, exact or sim, and the factors of section 4; `reps` is the number of programs (0 in the exact arm) |
| `lambda_alt`, `n_null_groups`, `n_alt_groups` | lambda of the miscalibrated groups; tested groups with lambda = 1; tested groups with another lambda |
| `cov_p`, `cov_min_n`, `cov_warn_n` | the package defaults found at run time |
| `ex_null_narrow_P`, `ex_null_wide_P` | exact per-group probability of the verdict in a true-null group (mean over the cell's group types) |
| `ex_null_narrow_max_P`, `ex_null_wide_max_P` | the largest of these over the cell's group types |
| `ex_alt_correct_P` | exact per-group probability of the correct verdict in a miscalibrated group |
| `ex_p_narrow_warn_P_none`, `ex_p_wide_warn_P_none` | exact probability of at least one false warning, no adjustment (simulated cells with true-null groups) |
| `ex_ub_narrow_P_H1`, `ex_ub_wide_P_H1` | exact upper bound on that probability under H1 |
| `ex_att_narrow_P_none`, `ex_att_wide_P_none`, `ex_att_narrow_P_H1`, `ex_att_wide_P_H1` | shares of the groups with n >= 10 that can reach the warning, without and with the cap (simulated cells; empty when no group has n >= 10) |
| `ex_poss_narrow_P_H1`, `ex_poss_wide_P_H1` | 1 if Holm can reject anything in the family of all tested groups (simulated cells) |
| `num_err`, `marg_err`, `n_verdict_pairs` | the checks above |
| `g_null_narrow_P`, `g_null_wide_P` | simulated share of true-null groups with the verdict |
| `g_alt_correct_P` | simulated share of miscalibrated groups with the correct verdict |
| `p_null_narrow_flag_P`, `p_null_wide_flag_P`, `p_null_any_flag_P` | simulated rate of at least one false finding of any severity |
| `g_alt_warn_P_L`, `p_alt_warn_P_L` | simulated share of miscalibrated groups with a correct warning; rate of at least one |
| `p_null_narrow_warn_P_L`, `p_null_wide_warn_P_L`, `p_null_any_warn_P_L` | simulated rate of at least one false warning |
| `n_null_warn_P_L` | mean number of false warnings per program |
| `chk_mean_z`, `chk_mean_z2`, `chk_load`, `chk_load_exp` | program means of z0, z0^2 and -z0 c; the expected mean loading |
| every simulated column with `_mcse` | its Monte Carlo SE (SD over programs / sqrt(programs)) |
| `n_direct`, `n_direct_mismatch`, `tpb_identity` | direct path: group verdicts recomputed, programs with a mismatch; TRUE when the TPB inputs reproduced `qtp_check()` |
| `rows_simulated`, `chunks`, `chunk_programs`, `seed_base` | size of the simulation and its seed base |
| `stamp` | the code stamp: md5 of `run.R` and md5 of the list of package file hashes |

- A column has a value exactly where the design gives it a meaning. A cell cannot finish without the values its arm and scenario require.
- `timing.csv` has the run time of each cell (`secs_tables`, `secs_exact`, `secs_sim`, `secs_direct`, `secs_total`, `tables_cached`). `tables_timing.csv` has the run time of each group type's tables. Neither is part of the results, so the md5 sum of `cells.csv` identifies the numbers of a run.
- In pilot mode every `ex_` column of `cells.csv` is left blank. The exact values of a pilot cell are final values of the full run, and the pilot is for the code and the timing only.

## 7. Decision rule

**The register's rule (binding):**

> use cov_p/2 for each narrow test (Bonferroni), or one test of the joint count, so that the per-group rate is at most cov_p; report Holm-adjusted p across groups, or cap at a note unless the Holm-adjusted p < cov_p.

**Fixed numbers.**
- `cov_p` = .025 (`R/check.R:458`); `cov_min_n` = 5; `cov_warn_n` = 10.
- TOL = 1e-6: an exact rate "exceeds" a bound b when it is above b + TOL.
- NUM = 1e-8: the largest quadrature error allowed.
- GATE = .01: the family-wise level of the consistency gate.
- Two numbers of the rule of 2026-12-11 no longer decide anything. They are kept as written and used for one printed line, the "indication": MARGIN = .02 (the gain in mean power that the joint test had to show over Bonferroni) and LIBERAL = 1.5 x cov_p = .0375 (the upper limit of Bradley's liberal band applied to `cov_p`).

**Step 0. Gates.** `verdict.R` gives no verdict unless all hold.
- G0. The output is one full run of this design by one version of the code: mode "full" in every row; the 3,044 cells of section 4, compared factor by factor; 50,000 programs in each simulated cell; the three thresholds; the numbers of true-null and miscalibrated groups that the design implies; one code stamp, the same in every cell; the seed base 4404401, or 4404402 in a cell recomputed under the rule below.
- G1. Package path: in every cell the verdicts of the count pairs were taken from `chk_verdict()`; at least 100 group verdicts recomputed by the direct path in every simulated cell, no mismatch in any cell; and the TPB identity of section 3 recorded in the 14 TPB cells.
- G2. Numerical: `num_err` <= NUM and `marg_err` <= NUM in every cell.
- G3. Consistency of simulation and exact values. The comparisons are:
  - per-group rates of "too narrow" and "too wide" among true-null groups, and of the correct verdict among miscalibrated groups, for D, B, J and S (two-sided);
  - the rate of at least one false narrow warning, and of at least one false wide warning, without adjustment, in null and mixed cells, for D, B, J and S (two-sided);
  - the same rates under H1 against their exact upper bounds (one-sided);
  - the three moments of section 3 (two-sided, normal).
  - Each simulated count is compared with the binomial distribution given by the exact value. The design has M = 10,764 comparisons: 4 x (6 x 276 + 552) + 3 x 644. The gate fails if any tail probability is below GATE / M = 9.3e-7, about 4.9 MCSE for a two-sided comparison.
  - Every compared value must be present exactly where the design has it. The gate fails if one is missing, if one stands where the design has none, or if the number of comparisons that can be made is not 10,764.
  - The per-group counts of the two TPB layouts are sums over groups with unequal probabilities. Their variance is at most the binomial one, so the gate's chance of a false alarm stays below GATE; it is a little less sensitive in those 14 cells.
- The exact values that Steps 1 and 2 read must all be present. A missing one fails the gates. It is never skipped.
- If a gate fails the verdict is "invalid run". No decision is made. Find the error and rerun.
- **If only the consistency comparisons of G3 fail and no error is found.** The gate has a chance of up to .01 to fail by chance, and a rerun with the same seeds repeats the same numbers. For this case only: the failing cells are recomputed once with the second seed base 4404402 (`run.R --reseed=<cells>`; the first results are kept in `cells/seed1/`), and `verdict.R` is run again. A cell that fails again is a real discrepancy and the run is invalid. There is no third seed. The price: a true discrepancy that one pass detects with probability q is now detected with probability q^2.

**Step 1. Within a group.**
- Cells: the 480 null cells of the exact arm, and the null cells of `tpb_commitment` and `tpb_reference` (largest value over their tested groups). 482 cells.
- Metric: the exact per-group probability of "too narrow", and of "too wide", under the null with known loadings.
- No Monte Carlo error enters. One cell above `cov_p` by more than TOL is enough.

| Outcome | Condition | What the rule says |
|---|---|---|
| **1-KEEP** | D's "too narrow" rate does not exceed cov_p in any cell | Keep the default verdict rule. |
| **1-EITHER** | D exceeds cov_p in at least one cell; neither B nor J exceeds it in any cell | A remedy is required. Both remedies of the register hold the per-group rate. The test does not choose between them. The maintainer chooses. |
| **1-BONFERRONI** | D exceeds in at least one cell, B in none, J in at least one | Use cov_p/2 for each narrow test. Check the computation of J first: the result contradicts its construction. |
| **1-JOINT** | D exceeds in at least one cell, J in none, B in at least one | Use one test of the joint count (J). Check the computation of B first: the result contradicts Bonferroni's inequality. |
| **1-NONE** | D exceeds in at least one cell, and B and J each exceed in at least one cell | Neither remedy of the register restores the rate. No change follows from this test. The maintainer decides. |

- **Procedures kept for Step 2:** D after 1-KEEP and 1-NONE, B after 1-BONFERRONI, J after 1-JOINT, both B and J after 1-EITHER.
- **Wide check.** If a kept procedure's "too wide" rate exceeds cov_p in any of the 482 cells, the verdict adds **1-WIDE-DEFECT** with the procedure's letter: a single test does not hold its level, which is a defect of the null distribution and not of the verdict rule. No remedy of the register applies. The maintainer decides.
- The remedy applies to every group. No outcome makes the rule depend on n or on the loading.
- **What can happen.** This step is a verification by exact computation. It is not an open test.
  - The register's own computation gives D a rate of .0353 at n = 20 for independent rows, and `run.R` reproduces it. So 1-KEEP cannot occur unless that computation is wrong.
  - B holds the rate by Bonferroni's inequality: P(p50 < a/2 or p95 < a/2) <= a/2 + a/2 when each p-value is valid. J holds it by construction: it is an exact test on the package's own null distribution.
  - So 1-EITHER is expected. 1-BONFERRONI, 1-JOINT and 1-NONE can occur only if a computation is wrong or the package's null distribution is not what its code says.
  - What the run adds: the check that these guarantees hold in the package's actual computations (281 nodes, discrete counts, shared error, unequal loadings), the size of D's excess, and the power of each remedy.
- **Scope of the result.** The bound is certified for the check's own null with known loadings, by derivation and exact computation. It is not certified for fitted programs, in which tau is estimated from the same rows (section 9; register entry PRG-019). `verdict.R` prints this with every verdict.
- **Why the test no longer chooses between B and J.** The rule of 2026-12-11 took J when its mean power over the 960 exact cells with intervals too narrow was higher by MARGIN = .02, and B otherwise. Reasons against letting that decide:
  - No source gives .02, and it was the one condition of the rule that the run could move.
  - The mean runs over loadings and group sizes that the bundled data do not have (r^2 of .64 and .80; n up to 100).
  - It compares verdicts without the cap, while Step 2 may cap the warnings.
  - The comparison is made with known loadings. Which remedy holds the rate in a fitted program is open (section 9), and that may matter more than a power difference.
- For the maintainer's choice `verdict.R` prints: mean power of D, B, J and S over the 960 cells; the gain of J over B there, in the 576 cells with r^2 <= .5, and in the two TPB layouts; and the simulated gain in correct warnings with and without the cap.

**Step 2. Across groups.** Evaluated for every procedure P that Step 1 keeps.
- Cells for the trigger: the 92 simulated null cells (75 `equal`, 15 `tpbsizes`, 2 TPB). They are the 92 layouts of the simulation arm.
- W: the largest exact probability of at least one false warning, for P without adjustment, over the 92 cells and the two directions.
- U: the largest exact upper bound under H1 for P, over the 92 null cells, the 184 mixed cells and the two directions.
- A layout is **blind** in a direction when the default severity rule can produce a warning there (`ex_att_.._P_none` > 0) and Holm can reject nothing (`ex_poss_.._P_H1` = 0). Under the cap no data can then produce a warning. Layouts in which no group has 10 rows cannot warn under any rule and are not blind.

| Outcome | Condition | What the rule says |
|---|---|---|
| **2-NONE-NEEDED** | W does not exceed cov_p | No adjustment across groups is required. |
| **2-CAP-UNCONFIRMED** | W exceeds cov_p and U exceeds cov_p | An adjustment is required, and the cap does not hold the program-level rate with P. Report the Holm-adjusted p as information only. The maintainer decides. |
| **2-CAP-BLIND** | W exceeds cov_p, U does not, and at least one of the 92 layouts is blind in a direction | An adjustment is required. The cap holds the rate, but in the layouts listed it switches the warning off. The maintainer decides. |
| **2-CAP-HOLDS** | W exceeds cov_p, U does not, and no layout is blind | An adjustment is required. The cap holds the rate and a warning stays possible in every layout. The maintainer chooses between reporting the adjusted p (the rate stays at W) and the cap, with its price printed. |

- Mixed results across cells are resolved by the maximum: one cell decides. One blind layout decides.
- The bound is per direction and per forecaster. Each of the four coverage checks is one family.
- The Holm family is all tested groups (n >= 5) of one forecaster in one direction, as fixed on 2026-12-11. Groups with 5 to 9 rows are in the family although they can only give notes.
- The rate that is controlled is that of warnings. Notes stay uncontrolled under every outcome, because the register's remedy is a cap at a note.
- **What can happen.**
  - With five or more independent groups each tested at up to `cov_p`, W is above `cov_p` by arithmetic for D. It is expected for B and J too. So 2-NONE-NEEDED is not expected.
  - Holm's procedure holds the family rate when the per-group p-values are valid (Holm, 1979). The narrow p-values of B and J and the wide p-value are valid with known loadings. So U at most `cov_p` is expected for B and J. D's narrow p-value is not valid, so 2-CAP-UNCONFIRMED can occur for D.
  - That leaves 2-CAP-HOLDS against 2-CAP-BLIND, and this too is known in part: the first pilot showed a layout in which no data can produce a narrow warning under the cap (see "Changes after review"). 2-CAP-BLIND is therefore expected. What the run adds is the full list of blind layouts, among them whether any has the size of the bundled data, and the price of the cap in the others.
- **Why the test no longer chooses between "report" and "cap".** The rule of 2026-12-11 capped when W was above LIBERAL = .0375 and reported the adjusted p when W lay between `cov_p` and .0375. With five or more groups W is far above .0375 by arithmetic, so that band could never bind. The register names both actions and gives no criterion for the power that a cap may cost. This test sets none: a threshold written now would be written after pilot values had been seen. The test certifies what can be certified without one (the cap holds the rate; a warning stays possible or not) and reports the price.

**The verdict line.** `verdict.R` prints one line: the Step 1 outcome, a wide defect if any, and the Step 2 outcome of each kept procedure. Its form: `VERDICT: 1-EITHER ; B: 2-CAP-HOLDS ; J: 2-CAP-BLIND`.

**The indication line.** Below it `verdict.R` prints what the two tie-breaks of 2026-12-11 would have said (MARGIN and LIBERAL, exactly as written then), marked "INDICATION, not deciding". It keeps the first version of the rule visible. Nothing follows from it.

**Reported with the verdict, not deciding.**
- The largest and mean per-group rates of D, B, J and S, by loading: "too narrow", "too wide", and either verdict.
- The largest per-group rates in the two TPB layouts, and the exact power there.
- Mean per-group power of D, B, J and S, by scenario and loading, and the loss of B and J against D.
- For each kept procedure, the price of the cap: per-group power of a correct warning and the probability of at least one correct warning under none, H1 and H2, by G and for the two TPB layouts; the shares of groups that can reach a warning with and without the cap; and the number of layouts in which no group can reach a capped warning on its own evidence.
- Simulated rates of at least one false warning and of any false finding; the mean number of false warnings per program.
- The Step 2 numbers for D when D is not kept.

## 8. What each outcome would change in the package

These are proposals. The maintainer decides.

| Outcome | Code | Documentation |
|---|---|---|
| 1-KEEP | none | State the exact per-group size in the Thresholds section of `?qtp_check`. Record CHA-044 as warranted by exact computation. |
| 1-EITHER | The maintainer chooses one. Bonferroni: `chk_verdict()` (`R/check.R:1120`) compares the narrow minimum with `cov_p / 2`; threshold text at `R/check.R:1950`. Joint test: a new internal function for the joint null distribution of (x50, x95), extending `chk_count_dist()`; `chk_coverage()` returns one `p_narrow`; `chk_verdict()` uses it; `p_narrow50` and `p_narrow95` stay as descriptive columns. | `?qtp_check` lines on `coverage_narrow` (`R/check.R:155-162`) and the Thresholds table (`:238`). NEWS entry. Regenerate the README check output if a TPB verdict changes. Record in the register that the bound is certified by derivation and exact computation for known loadings, and that fitted programs are open under PRG-019. |
| 1-BONFERRONI | Check the computation of J first. Then the Bonferroni change above. | As above. |
| 1-JOINT | Check the computation of B first. Then the joint-test change above. | As above, plus a description of the joint test. |
| 1-NONE | none | Record in the register that both remedies failed. Open an issue. |
| 1-WIDE-DEFECT | none from this test | Open an issue on `chk_count_dist()`. |
| 2-NONE-NEEDED | none | State the program-level rate in `?qtp_check`. |
| 2-CAP-HOLDS | The maintainer chooses. Cap: in `check_run()` (`R/check.R:1951`) a warning needs n >= `cov_warn_n` and a Holm-adjusted p < `cov_p`, otherwise a note; add the adjusted p to the table and the message. Report only: add `p_narrow_holm` and `p_wide_holm` to the `coverage` table and to the finding's message; severity unchanged. | Cap: describe the cap and its price with the numbers of this run; NEWS entry. Report only: state the program-level rate W in `?qtp_check`. |
| 2-CAP-BLIND | The maintainer decides. As 2-CAP-HOLDS. A cap with another family (for example the groups with n >= `cov_warn_n`) or another level is a new choice and needs its own register entry. | If the cap is taken, name the layouts in which the capped rule cannot warn. |
| 2-CAP-UNCONFIRMED | Add the adjusted p as information only. | Record in the register that the cap is not confirmed. |

## 9. Limits

- **Known loadings only.** The null is the check's own model with known loadings. In a real fit tau is estimated from the same rows, so the loadings and z depend on the estimate, and z is not a draw from this model. The test says nothing about that. It is the subject of register entry PRG-019 (tau = "relation"), which has its own proposed test, and of CHA-035.
  - This limit is material. During the review a small simulation of fitted programs was run on three TPB relations (`review-stats/r4_minisim.R`, `r5_minisim_J.R`; 1,000 and 3,000 replications; not part of this test). In one relation with 12 rows and a large tau, the rate of "too narrow" with an estimated tau was .048 for the default (Monte Carlo SE .004), .037 for the joint test (.003) and .019 for Bonferroni (.003); with the known tau it was .031, .020 and .011. The first run, with 1,000 replications, gave .069 for the default and .028 for Bonferroni with an estimated tau. In the other two relations no rate was clearly above `cov_p`. These are illustrations. They show that the ranking of the remedies under known loadings need not carry over, and that the joint test has no slack to absorb an estimated tau.
  - No arm with fitted programs was added. Reasons: PRG-019 is its own entry with its own test; the register's factors for CHA-044 (n, G, loading) describe known loadings; a deciding criterion for such an arm would have been written after the review's numbers were seen; and J in a fitted program needs the joint distribution for each replication, which is many core-hours.
- The reference forecaster's blocks are treated as independent, as the check assumes. Successive cumulative references are correlated (CHA-035).
- Miscalibration is a misstated predictive SD, with the dependence structure unchanged. A biased commitment, a misstated share of the shared error, and non-normal errors are not studied.
- Groups are independent. In a `qtp_reviews()` fit the groups are review x relation, and groups that share studies or a forecast are dependent. Holm's bound does not need independence. The unadjusted rate W and the simulated power are for independent groups. The review layout is not simulated; it uses the same functions.
- One forecaster is studied at a time. The four coverage checks are not combined into one family, and the program verdict over all checks (CHB-051) is out of scope.
- `cov_p`, `cov_min_n` and `cov_warn_n` are held at their defaults. Their values are separate entries (CHA-075, CHA-076, CHA-077).
- The design goes beyond the bundled data: r^2 of .64 and .80, 50 tested groups and n = 100 do not occur in the TPB fit (10 tested groups, 9 to 45 rows, mean r^2 about .5 for the commitments). Averages over the design weigh these cells like the others.
- n stops at 100, the register's range. The register's earlier scan found a larger size of the default at n = 201 for independent rows.
- The missing test of "too wide" at the 95% level (CHB-027) is not examined.
- Power is reported for the alternatives of section 3 only.
- One Holm family is examined: all tested groups. A family of the groups with n >= `cov_warn_n` only is not computed.

## 10. Run plan

- Full run: 2,400 exact cells and 644 simulated cells with 50,000 programs each. 3,044 cells.
- Commands:
  - `Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10`
  - `Rscript verdict.R --out=<out>`
- `<repo>` is the package source. `<out>` is a new, empty folder. Two invocations must not write to one folder at the same time.
- `run.R` is resumable by cell. A cell file counts as finished only if it carries the code stamp of the invocation, its mode, cell id, number of programs and one of the two seed bases. `--only=<cell ids>` recomputes single cells with the same numbers.
- **Identity of a run.** The code stamp is the md5 sum of `run.R` and the md5 sum of the list of hashes of the package files that are loaded (`DESCRIPTION`, `NAMESPACE`, every file under `R/` and `data/`, `inst/extdata/tpb.csv`). It is in every cell file and in `cells.csv`. `manifest.txt` gets a "started" block at once (mode, arguments, stamp, md5 of `run.R`, `verdict.R` and `protocol.md`, R version, package version, git commit and uncommitted changes) and an "ended" or "aborted" block. The package files are hashed again after every worker has loaded them and at the end. If they changed, `cells.csv` is not written.
- **Pins (make-ready pass, 2026-12-18).** `<repo>` is the frozen byte copy `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`. `run.R` stops before it loads anything unless the md5 of `inst/extdata/tpb.csv` is 712943f1407979d6cf5dc97d5f955787 and the package part of the code stamp is a5c0bfccb4679c5994df2e8ec30d7f81, the values of that copy; the function that builds the TPB layouts checks the md5 of the sheet it reads once more. No option overrides either pin. Both values and the path of the sheet read go into `manifest.txt`. `verdict.R` reports which sheet the TPB cells describe (from `package_md5.txt`, the file whose md5 is the package part of the stamp) and whether the stamp is the pinned one; it decides nothing on them. The TPB cells therefore describe the sheet whose fit gives 324 scored rows in 33 groups (10 tested), before the label merges proposed in commit 5ae7789.
- The package source must not change during the run. Run from a checkout that nobody edits meanwhile.
- Files read from the repository at run time: the package code (`pkgload::load_all()`, without the test helpers); the bundled `inst/extdata/tpb.csv` through the loaded package (section 3); and, for the identity of the run, `DESCRIPTION`, the hashes above, and the git commit and status (read-only git calls).
- A warning inside a cell is an error. A failed cell is named in `manifest.txt` with its message, and `cells.csv` is not written.
- Seeds: L'Ecuyer-CMRG. `set.seed(base)`, then `nextRNGStream()` applied once per cell index; within a cell, `nextRNGSubStream()` once per chunk of programs. Base 4404401 for the full run and 9404401 for the pilot; the second base of `--reseed` is the base + 1. The chunk size is floor(1e6 / rows per program) programs, so it depends only on the layout. Programs are generated in order within a chunk.
- **Pre-set rule for the size** (2026-12-11): 100,000 programs per cell; if the projection from the pilot exceeds 4 hours on 10 cores, 50,000.
  - Outcome: 50,000.
  - The first pilot's projection was 33.0 core-hours, read as 3.3 hours on ten cores as fast as the pilot's two. The code review showed that the machine has 2 performance and 8 efficiency cores, and measured the efficiency cores as slower by 1.1 to 1.3 for the draws and by 2.1 to 2.4 for the tables and the direct path. With those factors the same 33.0 core-hours take 4.1 to 4.5 hours, before any allowance for other jobs. That exceeds 4 hours, so the rule gives 50,000.
  - This was settled before the second pilot and before the tables were stored. It is not reopened by the second pilot's projection, whichever way that falls. The maintainer can ask for 100,000 before the run: it changes one constant in `run.R` and one in `verdict.R`.
  - Cost: every Monte Carlo SE is larger by 1.41. The deciding values are exact and do not change. The consistency gate is less sensitive by the same factor. The register's factors are all kept; no level was cut.
- **Pilot of the repaired code** (`pilot2/`, 2 cores): 26 cells of the full grid with the same cell ids, 13 exact and 13 simulated with 2,000 programs each, and the 57 group types they need. It covers every layout, all seven scenarios, cells of 1, 2, 3 and 10 chunks, and both TPB layouts.
- **Projection of the run time.** `checks/project.R` computes it from the pilot's timing files only. Its definition was written before the second pilot was run:
  - time of the tables of each of the 500 group types, and of each exact-arm cell, by power-law interpolation in n between the pilot's values;
  - fixed part and direct path of each simulated cell from the same values, scaled by the largest ratio of measured to projected time in the pilot;
  - draws by least squares on rows and group verdicts, scaled by the largest ratio of measured to fitted time;
  - ten workers count as 2 + 8 / 1.2 = 8.67 pilot cores for the draws and 2 + 8 / 2.2 = 5.64 for the rest (the middle of the review's benchmark);
  - wall time = 1.25 x (draws / 8.67 + rest / 5.64) + start-up. The factor 1.25 allows for other jobs on the machine and for idle workers at the end of each phase.
- **The pilot as run** (2026-12-18, 2 cores, other jobs running on the machine). This part was written after the pilot, from its timing files only.
  - 26 cells and 57 group types, no failure, no warning. 154.4 s elapsed: 102 core-seconds in the tables, 141 in the cells, about 33 s of start-up (loading the package in each process and fitting the TPB data).
  - The same pilot had been run once before a last change to `run.R` (a read of files that did not exist yet raised 26 harmless warnings). That run took 112.4 s and is kept in `pilot2_attempt1/`. Every value of its 26 cells is identical to `pilot2/`. The machine was busier during the second run: the draws of the largest cell took 6.5 s in the first run and 10.7 s in the second.
  - Tables of one group type: 0.1 to 0.5 s without shared error; with it 0.2 s at n = 5, 0.7 s at n = 20, 4.3 s at n = 50 and 21 s at n = 100. The 20 TPB relations: 36 s in all.
  - Draws: 1.05 s per million rows plus 1.29 s per million group verdicts (first run: 0.59 and 5.8). Direct path: up to 11 s per cell.
- **Projection for 50,000 programs on 10 cores.**
  - As defined before the pilot: 12.2 hours from `pilot2/` and 2.7 hours from the first run of the same pilot. The definition is not stable. Its three "largest ratio" factors are set by cells that take a fraction of a second: 5.8 for the draws and 43 for the fixed part in `pilot2/`, 1.8 and 13 in the first run. Its result is not used as the estimate.
  - With the three factors taken from the cells of at least 1 second, and nothing else changed: 13.5 core-hours, 2.3 hours with the allowance and 1.8 without (first run: 1.5 and 1.2 hours). The largest cell takes about 7 minutes on an efficiency core. This variant was defined after the timing was seen. Timing is not a result of the test, and the variant decides nothing.
  - Estimate: about 2 to 2.5 hours while other jobs run on the machine. The run can be stopped and resumed.
- **The size rule and the second pilot, for the record.** For 100,000 programs the projection defined before the pilot gives 19.4 hours from `pilot2/` and 4.2 hours from its first run, both above 4 hours. The variant with stable factors gives 3.7 and 2.4 hours. The size stays at 50,000, as settled before the second pilot.

## Changes after review

Made on 2026-12-18, before any full run. The first version of every file is in `before-repair/`. `NOTES.md` gives the judgment on each review finding.

**What was known when the rule was changed.** The rule of 2026-12-11 was fixed before any run. The changes below were made later. By then:
- two pilots had been run, and their `cells.csv` held exact values of pilot cells, which are final values of the full run. The designers and both reviewers could see them;
- the statistics review had reported from the first pilot that the exact bound under the cap was 0 for D, B and J in two cells with 50 groups and r^2 = .80. One of them is a null cell (`equal`, n = 100). In that layout no data can produce a narrow warning under the cap. If the default severity rule can produce one there, which is expected, the outcome is 2-CAP-BLIND for B and for J;
- the same review had quoted simulated power with and without the cap from four pilot cells;
- the statistics review had run the small simulation of fitted programs described in section 9.

No change uses a pilot value as a threshold. The repaired rule has no threshold beyond `cov_p`, TOL, NUM and GATE, all of 2026-12-11.

**Decision rule.**
1. The test no longer chooses between Bonferroni and the joint test when both hold the rate. New outcome 1-EITHER; the maintainer chooses. MARGIN = .02 is printed as an indication only. Why: section 7, Step 1.
2. The scope of the Step 1 result is stated: known loadings. Fitted programs are recorded as open under PRG-019. Why: the only data-generating process has known loadings.
3. Section 7 now says which outcomes can occur, and that Step 1 is a verification by derivation and exact computation. Why: the first version presented outcomes as open that a theorem or arithmetic had settled.
4. Step 2 no longer chooses between "report" and "cap". The band up to LIBERAL = .0375 could never bind and is printed as an indication only. New outcomes 2-CAP-HOLDS and 2-CAP-BLIND replace 2-REPORT and 2-CAP. The new condition, a layout in which the cap switches the warning off, has no threshold. Why: where the capped rule cannot warn, its bound of 0 was met vacuously.
5. Step 2 is evaluated for each procedure that Step 1 keeps. Why: Step 1 can keep two.
6. Gates: one code stamp and the design factor by factor (G0); the `chk_verdict()` check of every count pair (G1); every compared and every deciding value present, and exactly 10,764 comparisons (G3); a pre-set path for a failure of the consistency comparisons by chance (one reseed). Why: a missing value shrank the gate silently, and a chance failure had no way out.

**Design and metrics.**
7. 50,000 programs per simulated cell instead of 100,000. Why: the pre-set size rule with the real mix of cores (section 10).
8. New exact columns: what a group can reach with and without the cap (`ex_att_`, `ex_poss_`). Why: change 4 needs them.
9. Section 9: the limit to known loadings is spelled out; dependence of review x relation groups; the design's reach beyond the bundled data.

**Code.**
10. The D and B verdicts behind the exact values come from `chk_verdict()` itself, on every count pair. Why: the function under test was not called in the cells that decide.
11. `verdict.R` treats a missing value as a failed gate. It never skips one.
12. Identity of a run: code stamp in every cell, manifest written at the start, package files hashed and rechecked, a git status that cannot report "none" by mistake.
13. Pilot output: the `ex_` columns are blank in `cells.csv`. The pilot is smaller (26 cells). Why: exact values of pilot cells are final values.
14. The package is loaded without the test helpers. Warnings inside a cell are errors. Failure messages go to the manifest.
15. The tables of each group type are computed once and stored. Timing is in its own files. A column dictionary is in section 6.
