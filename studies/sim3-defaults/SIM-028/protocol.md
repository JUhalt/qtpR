# SIM-028. Simulated review sheets are complete and error-free

Protocol of one pre-specified simulation test. Written 2026-12-11, completed 2026-12-18 by a second designer, and repaired on 2026-12-18 after two independent reviews (statistical validity; code and reproducibility). The section "Changes after review" lists what the repair changed and why; the last section, "Make-ready pass, 2026-12-18", lists what changed after that (the register's drift cells restored; script hashes, timing and warnings in the output; `verdict.R --out=`). No full run has been made, and no rejection rate of a perturbed path has been computed by anyone. The first version is kept in `before-repair/`.

Package: qtpR 0.0.1.9006. The full run uses the frozen byte copy `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg` (working tree at commit 5ae7789) as `--repo`; its code fingerprint as `run.R` computes it is 40bf29354f6e570879d7b34a1ee43fe0. The code was read at commits a9ca985 and e0c31f2 (branch `fix/usable-valid-core`, since merged). On 2026-12-18 the repository stood at commit 5ae7789 (branch `label-audit`). Nothing under `R/`, `DESCRIPTION`, `NAMESPACE`, `inst/extdata/`, `studies/` or `tools/review-simulation.R` differs between e0c31f2 and 5ae7789 (`git diff --stat`).

Files: `run.R` (simulation), `verdict.R` (design and decision rule), `NOTES.md` (ambiguities, deviations, timing, questions), `pilot-freeze/` (pilot output of the present scripts from the frozen copy; `pilot2/` is the pilot of the repair), `crosscheck.R` (independent recomputation of one cell), `repair/` (checks made during the repair), `ready/` (checks of the make-ready pass; `ready/synthetic/` holds the made-up files that test the present `verdict.R`), `review-stats/` and `review-code/` (the reviewers' files), `before-repair/`, `interrupted/`.

## 1. The default

**What the code does.** `qtp_simulate_reviews()` writes review sheets that are complete and error-free.

- `R/simulate-reviews.R:157-163`: each review is a DerSimonian-Laird (DL) pool of its members (`sim_pool()`, lines 199-203).
- Line 164: `pooled_in` lists every pooled sample, and only those.
- Lines 165-166 and 184-185: the sheet reports the pool's `estimate`, `se`, `tau` and `k`. None is ever blank.
- Line 186: `model` is always `"random"`.
- So the published value equals the DL recomputation from the listed members, exactly.

**Which code this keeps out of every simulation.** `published_commitment()` (`R/reviews.R:1019-1087`) sets a review's own heterogeneity `tau_star` and its source. With the generator's sheets only one branch runs: `"published"` (lines 1042-1044). The other branches run on real sheets only:

| Branch | Lines | When |
|---|---|---|
| `"as stated (model other)"` | 1036-1038 | `model = "other"` |
| `"fixed"` (tau_star = 0) | 1039-1041 | `model = "fixed"` |
| `"back-solved"` | 1045-1047, `backsolve_tau()` 1006-1013 | random, `tau` blank, members in the data |
| `"0 (SE below the members' fixed-effect SE)"` | 1048-1051 | the back-solve has no root |
| `"as stated (no tau, no members)"` | 1052-1054 | random, `tau` blank, no member in the data |
| `"as stated (k unknown)"` | 1055 | `k` blank, no member in the data, and a fixed-effect model or a reported `tau` |

A blank `k` with members uses the number of members as `k` (`R/reviews.R:412`). Partial membership (members in the data fewer than `k`) scales the weights by m/k (lines 1064-1065) and caps the share of a review's null draw that comes from its members (`pi`, line 1084). The paper cross term `g` (line 1065) and the `same_paper` status (line 934) act only when papers report several samples.

**When a user meets it.** Every simulation that supports `qtp_reviews()` and `qtp_progress()` uses these sheets: `tools/review-simulation.R` (line 155) and the reviews arm of `studies/sim2-validation` (SUPPLEMENT-REVIEWS-ARM.md, section 3.1). A user who calls `qtp_simulate_reviews()` to learn what `qtp_progress()` reports also sees only this case.

**Why it matters.** The two bundled real sheets leave the idealized path. Computed from the bundled files with `qtp_reviews()` (`repair/checks.R`, part B6; `dev/facts.R`):

- `inst/extdata/tpb-ib-reviews.csv`: 8 reviews. Members in the data as a share of `k`: 1.00, 1.00, .66, 1.00, .63, .16, .29, .08. Published values differ from the recomputed pools by up to 6.3 published SEs. One review is fixed-effect with a blank `tau` (Notani1998). The other seven are sample-size-weighted or fixed-effect means entered as `model = "random"` with a derived SE and tau, as the Data table of `?qtp_reviews` tells users to do for bare-bones results (`R/reviews.R:101`; the labels in the file say which). The relation tau is 3.5 median SEs. 18 of 119 papers report several samples; the paper correlation used is .66.
- `inst/extdata/itt-reviews.csv`: 6 review rows. Shares: .21, 1.00, 1.00, .15, 1.00, 1.00. The relation tau is 1.55 and 1.27 median SEs. 44 of 57 papers report several samples; the paper correlation used is .80 and .70.
- In the 14 rows `k` is never blank, `tau` is blank only in the fixed-effect row, and no row has `model = "other"`.

So the size of the tests on real sheets rests on code that no simulation has run.

## 2. The question

When the effect is stable, do the stable-effect test (`p_stable_crps`) and the change test (`change_p`) of `qtp_progress()` keep their size on sheets that are incomplete, reported differently, or wrong, as real sheets are? Secondary: how accurate is the back-solved `tau_star`, what does the analysis component of `qtp_decompose()` show, and is power under drift kept?

## 3. Data-generating process

**Step 1: an idealized program** from the package generator, `qtp_simulate_reviews()`, at one of two design points.

*Design point A* (76 paths): `qtp_simulate_reviews(drift = d)`, all other arguments at their defaults. These are the settings of `tools/review-simulation.R` (its header, lines 28-34; scenarios `stable` and `drift10`).

- Years 2000 to 2030, 3 papers a year, 1 sample per paper: 93 samples.
- Sampling SE: s_i ~ Uniform(.05, .15).
- True effect: theta_i = mu + d (year_i - 2000) + b_i, with mu = .30, b_i ~ N(0, tau^2), tau = .10.
- Estimate: y_i ~ N(theta_i, s_i^2).
- Method label: "new" with a probability rising from 0 to .9. `method_effect = 0`, so the label changes nothing.
- Reviews R2008, R2015, R2022. Cutoff year = year - 1. Each review includes each paper published up to its cutoff year with probability .8, independently of the other reviews. Each reports the DL estimate, SE, tau and k of its members.

*Design point B* (8 paths): `qtp_simulate_reviews(drift = d, papers_per_year = 1, per_paper = 3, tau = .30, paper_cor = .5)`. These are the clustered arguments of `tools/review-simulation.R` (lines 44-45), with tau = .30 in place of sqrt(.0098).

- 31 papers of 3 samples: 93 samples. theta_i = mu + d (year_i - 2000) + a_p + b_i, with a_p ~ N(0, .5 tau^2) shared by the samples of a paper and b_i ~ N(0, .5 tau^2), tau = .30. SEs, estimates and reviews as at A. A review includes a paper with all its samples.
- Why: tau is 3 median SEs and papers are clustered, as in the TPB sheet (3.5 median SEs, paper correlation .66). At A the paper terms of the code never act (the paper correlation used is 0) and tau is 1 median SE. Checked on 12 programs (`repair/checks.R`, B5): mean k 19.5, 36.8, 52.2; paper correlation used .51 on average.

*True values.* mu = .30 at both points; tau = .10 (A) or .30 (B). For review c, the true member set M_c, k_c = |M_c|, and its DL values (estimate, SE, tau_DL,c) are known from the generator's output before any perturbation.

**Step 2: perturbation of the output.** `run.R` changes the two sheets. The package is not changed. Random numbers are always drawn in this order, whether used or not: u_fixed (one uniform per review), u_drop (one per review), a random order of each review's members, a random order of each review's candidates for addition, z (one standard normal per review). Below, y_i and s_i are the estimates and SEs of the true members of a review and k their number.

*Analysis factor* (register factors (a) and (b), plus added levels):

| Level | What changes on the reviews sheet |
|---|---|
| `pub` | Nothing. |
| `drop50` | Each review's `tau` is blanked if u_drop < .5. |
| `drop100` | Every review's `tau` is blanked. |
| `fixed` | Every review becomes a fixed-effect pool of its true members: estimate = sum(y/s^2) / sum(1/s^2), SE = 1/sqrt(sum(1/s^2)), `tau` blank, `model = "fixed"`. |
| `fixed50` (added) | As `fixed`, for each review with u_fixed < .5. |
| `dlother` (added) | "A DL SE entered as other": `model = "other"` for every review. Estimate, SE and tau stay the DL values. |
| `hkother` (added) | The DL estimate and tau with the Hartung-Knapp SE: with w_i = 1/(s_i^2 + tau_DL^2), SE = sqrt(sum w_i (y_i - estimate)^2 / ((k - 1) sum w_i)). `model = "other"`. This is an entry for which the Data table of `?qtp_reviews` reserves `other` (`R/reviews.R:99`). |
| `ferand` (added) | A bare-bones mean entered as random-effects, as the Data table says (`R/reviews.R:101`): with w_i = 1/s_i^2, estimate = sum(w_i y_i) / sum(w_i); V = sum w_i (y_i - estimate)^2 / sum(w_i); SE = sqrt(V / k); tau = sqrt(max(0, V - k / sum(w_i))), where k / sum(w_i) is the weighted mean of the s_i^2. `model = "random"`. |

*Membership factor* (register factor (c), plus two added levels). `k` on the sheet stays the true k_c.

| Level | What changes in `pooled_in` |
|---|---|
| `full` | Nothing. |
| `rem10`, `rem25` | For each review, floor(q k_c + .5) members (q = .10, .25), the first in its random order, lose the review's ID. |
| `add10`, `add25` | For each review, floor(q k_c + .5) samples gain the review's ID. They are the first in the random order of its candidates: the samples published up to its cutoff year that it did not pool. If there are fewer candidates, all are added. With inclusion .8 the candidates number about a quarter of k_c, so `add25` in effect lists nearly every sample up to the cutoff year (members listed / k is 1.20 to 1.24 on average, not 1.25). The realized share is the column `coverage`. |
| `rem75` (added) | As `rem25` with q = .75. |
| `rem100` (added) | No sample lists any review. |

*Error factor* (register factor (d)): estimate_c + c SE_c z_c, with c in {0, .5, 1}. SE_c is the SE on the sheet (the fixed-effect SE for a fixed-effect review). The SE on the sheet is not changed. The same c is a smaller error for a fixed-effect review, because the package adds heterogeneity to its SE: the column `err_u` gives c SE_c in units of the null SD of the checkpoint (for `fixed` with `full` membership the stated SE is .60 of that SD, for `pub` it is .97; `repair/checks.R`, B4).

*Blank k* (added): `k` is blanked for every review.

**Two identities** (they define the units of section 7).

1. *A blank tau with every member listed changes nothing.* The back-solve seeks t with m / (k sum 1/(s_i^2 + t^2)) = SE^2. With m = k and the DL SE, SE^2 = 1 / sum 1/(s_i^2 + tau_DL^2), so t = tau_DL exactly (when tau_DL = 0 the branch without a root gives 0 as well). So `drop50` and `drop100` with `full` membership are the `pub` procedure on other random numbers, for every c. Checked on 25 programs: `tau_star`, the null variance and `change_p` agree within 5e-13 (`repair/checks.R`, B3). They are not tests of the back-solve. The back-solve differs from the published tau only under a membership error.
2. *Without members, "no tau" and "no k" are the same analysis.* Both use the SE as stated (`R/reviews.R:1057-1059`), with no member weights. So `pub`/`rem100`/blank k is the analysis of `drop100`/`rem100`. Checked on 25 programs: no difference.

**Step 3: the analysis under test.** `qtp_reviews(samples, reviews)` with its defaults (published commitments, `holdout = "after_cutoff"`, `tau = "relation"`, cumulative reference, `paper_cor = "estimate"`). Then `qtp_progress(fit, draws = 1000)` (default `pairs = "successive"`) and `qtp_decompose(fit, "program")`. These are the calls of `tools/review-simulation.R`, without the `method` moderator, which affects no test. `draws = 1000` follows that script and differs from the package default of 2,000: the attainable size of the stable-effect test is 50/1001 = .04995 here and 100/2001 = .04998 with the default.

**The null, exactly.**

- *What holds in every null cell:* d = 0, so the mean effect is .30 in every year and for both method labels; and every published value is an unbiased estimate of .30. (A DL, fixed-effect or bare-bones pool is unbiased here: SEs are independent of the effects, and the normal model is symmetric. The published-value error has mean 0.)
- *What the test examines:* whether the variance that the package gives each checkpoint under its null (U_c) is the true variance of the published value, on a sheet that is incomplete or reported differently. The diagnostic `theta_z2` (mean of (published - .30)^2 / U_c) reports it.
- *Levels where the stated SE is the estimator's SE under its own model:* `pub`, `drop50`, `drop100`, `dlother` (DL), and `fixed` as the package reads it (stated SE^2 plus the heterogeneity its weights carry; `?qtp_reviews`, Commitments).
- *Levels where the stated SE differs from the true SD by construction:* c > 0 (the published value has variance SE^2 (1 + c^2)); `ferand` (the bare-bones SE understates the variance of a 1/s^2-weighted mean when tau > 0 and the SEs differ); `hkother` (the SE is itself an estimate with k - 1 degrees of freedom, which the package uses as known).
- A rejection in any null cell is counted as a rejection under the null. The field has not changed, and a user reads the rejection as change.

**How the null is checked in the run.**

1. Every replication records whether `truth` equals mu + d (year - 2000) in every row (`truth_ok`).
2. Every null cell reports the mean of (published estimate - .30) for each review with its MC SE. It must be within 4 MC SEs of 0 (section 7, V3).
3. Every null cell reports `theta_z2`. About 1 means the package's null variance is right for that checkpoint. Reported, not tested.
4. The baseline is a positive control. It repeats the `stable` scenario of `tools/review-simulation.R` (published rates .050 and .055 for the stable-effect test, .053 and .040 for the change test, 400 programs).
5. Every cell reports the mean over samples of (estimate - truth), which is 0 in every cell, and the least-squares slope of the estimates on the year, which is the cell's drift (0 or -.01). Both are reported with MC SEs, not tested.
6. Outside the run, for design point A (`dev/check-perturb.R`, own seed, 3,000 generator programs with drift 0, no fit and no test): mean of (estimate - truth) .00004 (MC SE .00027); slope .00001 (.00003); the DL pool and the fixed-effect pool of each review minus .30 all within 1.1 MC SEs of 0. For design point B no such check was made outside the run; checks 1, 2 and 5 cover it in the run.
7. `perturb()` of `run.R` was compared with independent formulas: the levels of the first version on 40 programs and all 70 paths (`dev/check-perturb.R`); `ferand`, `hkother` and `dlother` at both design points on 10 programs, largest difference 3e-17; every review of every path took the intended branch of `published_commitment()` on 3 programs per path (`repair/checks.R`, B2).

## 4. Factors and cells

A *path* is one combination of levels at one design point. There are 84 paths. Each has a null cell (d = 0) and a drift cell (d = -.01), as in the register's design. That makes 168 cells.

**Register set (paths 1-60, design point A): the register's full crossing.** Paths are numbered with the error level slowest, then the analysis level, then the membership level.

| Paths | Error c | Analysis (5 paths each, in this order) | Membership (in this order) |
|---|---|---|---|
| 1-20 | 0 | pub, drop50, drop100, fixed | full, rem10, rem25, add10, add25 |
| 21-40 | .5 | pub, drop50, drop100, fixed | full, rem10, rem25, add10, add25 |
| 41-60 | 1 | pub, drop50, drop100, fixed | full, rem10, rem25, add10, add25 |

So path 1 is pub/full/c = 0, the baseline (the generator's own sheets); path 13 is drop100/rem25/c = 0; path 21 is pub/full/c = .5. Register factors (a) and (b) share the analysis factor, because a fixed-effect review has no tau to drop.

**Added set (paths 61-76, design point A, c = 0).** Levels that the register's gap text, the bundled sheets or `published_commitment()` contain and its factor list does not reach.

| Path | Analysis | Membership | Blank k | Why |
|---|---|---|---|---|
| 61 | fixed50 | full | no | a mixed sheet |
| 62, 63 | dlother | full, rem25 | no | `model = "other"` |
| 64, 65, 66 | pub, drop100, fixed | rem75 | no | low coverage (TPB .08 to .66, ITT .15 and .21) |
| 67, 68 | pub, drop100 | rem100 | no | no member in the data |
| 69, 70 | pub, drop100 | rem25 | yes | blank k with members: m stands in for k |
| 71, 72 | ferand | full, rem25 | no | the commonest entry of the TPB sheet |
| 73, 74 | hkother | full, rem25 | no | an SE for which `other` is meant |
| 75 | pub | rem100 | yes | the branch `"as stated (k unknown)"` |
| 76 | fixed | rem100 | yes | the same branch with a fixed-effect SE, which omits tau^2 h |

**Second design point (paths 77-84, design point B, c = 0).** The single-factor paths and two combinations: 77 pub/full (the baseline of B), 78 pub/rem25, 79 pub/rem75, 80 drop100/rem25, 81 fixed/full, 82 fixed/rem75, 83 ferand/full, 84 hkother/full. Path names at B start with `B.`.

**Cell numbers.** Null cell = path number (1-84). Drift cell = path number + 100 (101-184).

**Programs per cell (stage 1).**

| Cells | Programs | Why |
|---|---|---|
| Null, c = 0 (44 cells) | 2,200 | Sized from the decision rule (section 10). |
| Null, c > 0 (40 cells) | 400 | The register's size. These cells measure a limit that is known in advance (section 7, "What is known before the run"). |
| Drift, every path (84 cells) | 400 | Power only. The register's size. |

Stage 1 has 44 x 2,200 + 40 x 400 + 84 x 400 = 146,400 programs. Stage 2 (section 7) extends some null cells to 6,000 programs. Each program gives two successive pairs (R2008 to R2015, R2015 to R2022), so a cell of n programs has 2n pair tests.

**Monte Carlo SE of the deciding metric** (a rejection rate pooled over the two pairs, clustered by program) at a true rate of .05, by the design effect D of the clustering (D = 1: pairs independent; D = 2: fully dependent; a reviewer measured 1.18 and 1.04 for the two tests on 340 baseline programs, `review-stats/flipC-output.txt`):

| Programs | D = 1 | D = 1.25 | D = 2 |
|---|---|---|---|
| 400 | .0077 | .0086 | .0109 |
| 2,200 | .0033 | .0037 | .0046 |
| 6,000 (stage 2) | .0020 | .0022 | .0028 |
| 6,600 (the control unit) | .0019 | .0021 | .0027 |

The band's half-width is .025. A power from the 400 programs of a drift cell has an MC SE of at most .020 (D = 1.25).

## 5. Procedures compared

There is one procedure, the package's own: `qtp_reviews()`, `qtp_progress()` and `qtp_decompose()` as called in section 3, step 3. Nothing is reimplemented in `run.R`. The package is loaded with `pkgload::load_all(repo, quiet = TRUE, export_all = FALSE, helpers = FALSE, attach_testthat = FALSE)`, as `tools/review-simulation.R` loads it (line 226): only exported functions are used, and no test helper is read.

What is compared is the sheet the procedure receives:

- **Default (path 1):** the generator's idealized sheets.
- **Alternatives (paths 2-84):** sheets of programs from the same generator after the perturbations of section 3. Cells use independent random-number streams.

A rejection is p < .05, as in `tools/review-simulation.R` (line 169).

## 6. Metrics

Every metric is a mean over the programs of a cell, with its MC SE, in `cells.csv` (stage 1) and `cells-stage2.csv` (extended cells, all their programs pooled). These two files hold no timing, so that they are reproduced byte for byte from the same seed; times are in `timing.csv` and `timing-stage2.csv`. Warnings raised in the programs are recorded per cell in `warnings.csv` and `warnings-stage2.csv` and counted in `manifest.txt`.

**Primary (the decision rule uses them; null cells).**

- `stab`: share of successive review pairs with `p_stable_crps < .05`, both pairs pooled.
- `change`: share of successive review pairs with `change_p < .05`, both pairs pooled.
- MC SE of both: programs are clusters. With t_i rejections among m_i tests in program i, R = sum t_i / sum m_i and MC SE = sqrt(n/(n-1) sum (t_i - R m_i)^2) / sum m_i. This is the rule of `studies/sim2-validation` ("Rejection rates are clustered by program", SUPPLEMENT-REVIEWS-ARM.md, section 3.4) and the formula of the package's `cluster_se()` (`R/accuracy.R:121-130`).

**Secondary (reported only).**

- The same two rates per pair (`stab12`, `stab23`, `change12`, `change23`), and in the drift cells (power).
- `stablog` (`p_stable_log`), `rev` (each checkpoint against the cumulative reference, `$reviews`), `rel` (relation-level pooled test), `cond` (conditional gain test `crps_gain_p`, known to reject often; descriptive).
- Null-model diagnostics: mean `change_z`^2 (`change_z2`), mean squared standardized excess gain (`stab_z2`), the checkpoint's standardized squared error (`theta_z2`, null cells), its bias (`bias1` to `bias3`, null cells), `overlap_cor` per pair (`ocor12`, `ocor23`), the stated SE and the published-value error in units of the null SD (`se_u`, `err_u`), the paper correlation used (`pcor`).
- Sample-level checks of the data: `ybar`, the mean of (estimate - truth) over the samples, and `slope`, the least-squares slope of the estimates on the year.
- **tau_star accuracy:** for reviews whose `tau` was blanked and whose path attempts the back-solve, tau_star minus the review's own DL tau: bias and RMSE, pooled and per review (`tauerr_*`); the share for which the back-solve had no root (`tau_zero`); mean tau_star and mean DL tau. With `full` membership the error is 0 by identity 1, so these numbers inform only under `rem*` and `add*`.
- **Analysis component** of `qtp_decompose(fit, "program")`: its mean (`dec_analysis`), its precision-only expectation (`dec_analysis_exp`), its z = value / clustered SE (`dec_analysis_z`), the share with |z| > 1.96 (`dec_analysis_sig`); the total, selection and recency components. A program without members in the data cannot be decomposed (`dec_valid` = 0 for the `rem100` paths).
- Calibration of the scored rows: 95% coverage and mean z^2.
- What the package tells the user: mean number of issues and the share of programs with each relevant issue.
- Checks: `truth_ok`, `manip_ok` (every review took the intended branch and has the intended number of members in the data; the member lists rebuild the generator's `pooled_in`), `rows_ok` (first 3 programs of each cell: the scored rows are those of the unperturbed sheets), `udev` (largest relative difference between the null variance and the stated SE^2), the number of failed programs, seconds per program.

**Columns of the csv files.** One row per cell. Every metric `x` has a column `x` (the mean over programs) and `x_mcse` (its MC SE). Metrics marked (n) also have `x_n`, the number of tests or reviews behind them.

| Columns | Meaning |
|---|---|
| `mode`, `stage` | `pilot` or `full`; 1 (`cells.csv`) or 2 (`cells-stage2.csv`). |
| `cell`, `hyp`, `drift`, `path`, `name`, `set`, `point`, `analysis`, `membership`, `err`, `kblank`, `unit` | Cell number, `null` or `drift`, the drift, and the path's levels (section 4). `unit`: the path it is judged with (section 7, step 0). |
| `reps`, `n_error` | Programs in the row, programs that failed. |
| `stab` (n), `change` (n) | **Primary.** Rejection rates of `p_stable_crps` and `change_p`, both successive pairs pooled, MC SE clustered by program. |
| `stab_deff`, `change_deff` | Their design effect: clustered variance / binomial variance (no MC SE; blank at a rate of 0 or 1). |
| `stab12`, `stab23`, `change12`, `change23` | The same rates per pair (1 = R2008, 2 = R2015, 3 = R2022). |
| `stablog`, `rev`, `rel`, `cond` | Rejection rates of `p_stable_log` (pairs), of each checkpoint against the reference, of the relation-level test, and of `crps_gain_p` (pairs). |
| `change_z2`, `stab_z2`, `theta_z2` | Mean `change_z`^2; mean squared (gain - null mean) / null SD; mean (published estimate - .30)^2 / U_c (null cells). |
| `bias1`, `bias2`, `bias3` | Mean published estimate - .30 per review (null cells). |
| `se_u`, `err_u`, `udev`, `pcor` | Mean SE_c / sqrt(U_c); c times that; mean over programs of the largest \|U_c / SE_c^2 - 1\|; mean paper correlation used. |
| `ybar`, `slope` | Mean of (estimate - truth) over samples; slope of the estimates on the year. |
| `ocor12`, `ocor23`, `n12`, `n23` | `overlap_cor` and the number of common samples per pair. |
| `coverage` | Members listed in the data / true k, mean over reviews. |
| `tauerr_bias` (n), `tauerr_rmse`, `tauerr_bias1` to `3`, `tauerr_rmse1` to `3` | tau_star - the review's DL tau, for back-solved reviews: bias and RMSE, pooled and per review. |
| `tau_zero`, `taustar`, `taudl` | Share of back-solves without a root; mean tau_star; mean DL tau of the reviews. |
| `dec_total`, `dec_analysis`, `dec_analysis_exp`, `dec_selection`, `dec_recency` | Components of `qtp_decompose(fit, "program")` (CRPS) and the precision-only expectation of the analysis component. |
| `dec_analysis_z`, `dec_analysis_sig`, `dec_valid` | Mean of analysis / its clustered SE; share with absolute z above 1.96; share of programs that can be decomposed. |
| `cov95`, `z2rows`, `tau_gen` | 95% coverage and mean z^2 of the scored rows; the relation's tau. |
| `n_issues`, `flag_partial`, `flag_backsolved`, `flag_small_se`, `flag_discrepancy`, `flag_no_members`, `flag_as_stated` | Mean number of issues; share of programs with each issue. |
| `truth_ok`, `manip_ok`, `rows_ok` | Shares of programs that pass each check (1 = all). |
| `run_md5`, `verdict_md5`, `package_md5`, `base_seed`, `r_version` | The identity of the run: md5 of the `run.R` and `verdict.R` that made the cell, md5 fingerprint of the package code, base seed, R version. Every row of a run carries the same values. |

`timing.csv` and `timing-stage2.csv`: `mode`, `stage`, `cell`, `hyp`, `name`, `reps`, `cell_seconds` (wall seconds of the cell), `check_seconds` and `seconds` (seconds of the rows check; seconds per program without it) with their MC SEs. `warnings.csv` and `warnings-stage2.csv`: one row per cell and kind of warning, with `kind` (`issue`: the issue warning of `qtp_reviews()`, whose content is also in the `flag_*` columns; `other`: any other warning, message kept verbatim), `programs` (programs that raised it), `count` and `first_rep`.

## 7. Decision rule

**The register's rule (binding):** "the path is fit for use if the null rejection rate stays in Bradley's [.025, .075]. If not, document the limit. Also document on the help page that the sheets are idealized, and that analysis ≈ 0 only because published = DL(members) and the review tau ≈ the relation tau."

**Operational form.** `verdict.R` applies it to a full run's `cells.csv` and, after stage 2, `cells-stage2.csv`. It has no other input. Before any rule is applied it checks that the files come from a full run (`mode`) and were made by the `run.R` and `verdict.R` that lie beside it (the md5 of both in every row), with the full run's base seed and one package code; otherwise it stops with exit status 1 and gives no verdict. This is a check of identity, not part of the rule. The register judges the rate and is silent on Monte Carlo error, as is rule R1 of the earlier study ("Valid if the rate lies in [.025, .075]", SUPPLEMENT-REVIEWS-ARM.md, section 4). Here the rate decides too. Monte Carlo error enters in one way only: a path whose rate is within 3 MC SEs of an edge of the band gets more programs before its rate decides.

*Step 0. Units.* A unit is a set of paths that are the same procedure by the identities of section 3. Their null cells are independent replicates and are judged together, on the pooled programs.

| Unit | Paths | Programs at stage 1 |
|---|---|---|
| 1 (the control) | 1, 6, 11 (pub, drop50, drop100 with full membership, c = 0) | 6,600 |
| 21 | 21, 26, 31 (the same with c = .5) | 1,200 |
| 41 | 41, 46, 51 (the same with c = 1) | 1,200 |
| 68 | 68, 75 (no members: tau blank; k blank) | 4,400 |
| every other path | itself | 2,200 (c = 0) or 400 (c > 0) |

There are 77 units. For a unit, R is the share of rejections among all its tests, S its MC SE (cells are independent: S^2 = sum (n_i S_i)^2 / (sum n_i)^2), and n its number of tests.

*Validity of the run (as rule R0 of SUPPLEMENT-REVIEWS-ARM.md, section 4). If V1, V2 or V4 fails, `verdict.R` prints "NOT INTERPRETABLE", names the cells, and gives no verdict.*

- V1. Every cell of the design is present once, with mode `full`, the levels of section 4 and its number of programs (2,200 and 400 in the null cells, 400 in the drift cells at stage 1; 6,000 for an extended cell at stage 2). No other cell is present. Stage 2 holds exactly the cells that this rule sends there.
- V2. No program failed (`n_error` = 0). `truth_ok`, `manip_ok` and `rows_ok` equal 1 in every cell. Both primary rates are present in every cell and rest on two tests per program.
- V3. In every null cell and for each of the three reviews, the mean of (published estimate - .30) is within 4 MC SEs of 0. (The 4 MC SE convention for analytic expectations: PROTOCOL-AMENDMENT.md, section 8, item 3.) There are 252 such checks, so one fails by chance with probability .016. Therefore a null cell that fails V3 at stage 1 is not a failure yet: it is extended to 6,000 programs in stage 2, and V3 is applied once more to all its programs. If it fails again, the run is NOT INTERPRETABLE. A verdict reached at stage 1 is not changed by programs added for V3.
- V4. The identities hold in the run: in the cells with a blank tau and full membership the RMSE of tau_star - DL tau is below 1e-6, and in the cells of unit 68 the null variance equals the stated SE^2 within 1e-6 (`udev`). 1e-6 is a numerical tolerance (observed: 5e-13 and 0).

*What to do after NOT INTERPRETABLE.* V1: finish the run (`run.R` resumes it). V2, V4, or V3 failing twice: a defect of `run.R` or of the package, not chance. A rerun of a cell reproduces it exactly, so it cannot help. After the defect is found and repaired, the whole run is repeated in a new output folder with the same seeds, and NOTES.md records the repair. Nothing from the invalid run is reported as a result.

*Step 1. Stage 1: status of each test (`stab`, `change`) in each unit.* D = max(1, S^2 / (R (1 - R) / n)) is the unit's design effect (1 if R is 0 or 1). The edge SEs are E_lo = sqrt(.025 x .975 x D / n) and E_hi = sqrt(.075 x .925 x D / n): the SE the rate would have if the true rate were at the edge.

| Status | Condition |
|---|---|
| FIT | .025 + 3 E_lo <= R <= .075 - 3 E_hi |
| LIMIT, liberal | R > .075 + 3 E_hi |
| LIMIT, conservative | R < .025 - 3 E_lo |
| UNDECIDED | otherwise |

The guard of 3 MC SEs is the multiple that `studies/sim2-validation` uses for claims beyond Monte Carlo error (rules R2 and R5; `tools/review-simulation.R` flags at 3 MC SEs). It is applied on both sides of both edges, so that Monte Carlo error alone can make a path neither fit nor a limit.

*Step 2. Verdict of each unit after stage 1.* The first condition that holds:

| Order | Verdict | Condition |
|---|---|---|
| 1 | LIMIT | At least one test is LIMIT. |
| 2 | FIT FOR USE | Both tests are FIT. |
| 3 | UNDECIDED | Otherwise. |

Both tests must be in the band because the register names both rates and does not say that one suffices. A LIMIT or FIT FOR USE reached at stage 1 is final.

*Stage 2. Every UNDECIDED unit is extended.* Each null cell of the unit gets the replications after its last one of stage 1, from its own random-number stream, up to 6,000 programs. Nothing is redrawn and nothing is dropped. Then, on all 6,000 programs per cell, the rate decides, as the register says:

| Status at stage 2 | Condition |
|---|---|
| FIT | .025 <= R <= .075 |
| LIMIT, liberal | R > .075 |
| LIMIT, conservative | R < .025 |

The unit is a LIMIT if a test is LIMIT, else FIT FOR USE. A status within 3 edge SEs of an edge (|R - .075| < 3 E_hi or |R - .025| < 3 E_lo) is flagged "near edge": the verdict stands, and the documentation quotes the rate and its MC SE. There is no third stage. Every unit, and so every path, ends as FIT FOR USE or LIMIT.

`verdict.R` on a finished stage 1 prints the final verdicts and, if a unit is UNDECIDED or a cell fails V3, "STAGE 2 REQUIRED" with the cells and the command, and stops with exit status 2. `run.R --stage=2` takes the cells from the same function of `verdict.R`. The caller names no cell.

*Step 3. Components (a flag, not a verdict).* The components of a path are the paths at the same design point that carry one of its non-baseline levels alone: its analysis level with `full` membership and c = 0; its membership level with `pub` and c = 0; its error level with `pub` and `full`. A blank tau alone and a blank k alone change nothing (step 0), so they have no component. A path that is FIT FOR USE while one of its components is a LIMIT keeps its verdict and is flagged "in the band although a single-factor component is a LIMIT".

*Step 4. Control.* Unit 1 (the generator's own sheets) must be FIT FOR USE. If it is a LIMIT, `verdict.R` prints "CONTROL FAILED" above the table and marks every verdict as not interpretable until the difference from `tools/review-simulation.R` (scenario `stable`) and rule R1 of the earlier study is explained. If it is UNDECIDED after stage 1, stage 2 extends it like any other unit. `verdict.R` then ends with exit status 3. With true rates of .05 the control fails by chance with a probability below 1 in 10,000: its pooled rate would have to leave the clear zone at stage 1, more than 8 MC SEs from .05, and then lie above .075 or below .025 on 18,000 programs.

*Step 5. Mixed results.* Each unit is judged alone. One path's limit does not change another path's verdict. `verdict.R` lists the paths by verdict and counts them for the register set, the added set and design point B. Design point B has no control of its own: path 77 is judged like any path, and if it is a LIMIT, the verdicts of paths 78-84 are read as verdicts about that design point, not about the sheet.

*Step 6. Unconditional part.* Whatever steps 1-5 give, the help page of `qtp_simulate_reviews()` is to say that the sheets are idealized, and that the analysis component is about 0 only because the published value is the DL pool of the listed members and the review's tau is close to the relation's tau. `verdict.R` prints the numbers for that text: the analysis component of the baseline and of each path.

*Scope printed with every verdict.* A verdict holds for the levels as constructed in section 3. For every path with a membership level `verdict.R` adds: "membership error here is random and among samples published up to the cutoff year only". For paths 77-84 it adds the design point.

*Reported with the verdict, without changing it.*

- Per-pair rates of every path, each marked `in`, `OUT` (beyond 3 binomial edge SEs) or `edge`.
- Power, for all 84 paths (each has a drift cell). For each test, "detects drift" if the drift cell's rate exceeds the null cell's rate by more than 3 combined MC SEs (rule R2 of SUPPLEMENT-REVIEWS-ARM.md). The difference from the power of the baseline of the same design point is printed in combined MC SEs. Where the null rate is itself out of the band, the power says little.
- tau_star accuracy and the diagnostics of section 6.
- The sample-level checks: over all cells, the largest absolute value of `ybar` and of (`slope` - drift) in units of their MC SEs. Values far above 4 would mean that the data are not what section 3 says. They are printed; V1-V4 are the validity conditions.

**What is known before the run** (arithmetic, no simulated rejection; `repair/checks.R`, B4, and `review-stats/structA.R`).

- With c > 0, `pub` and `full` membership, the change statistic has variance V + c^2 (SE_a^2 + SE_b^2) against the model's V. Its size is 2 pnorm(-1.96 / sqrt(1 + c^2 (SE_a^2 + SE_b^2) / V)): about .12 to .13 for c = .5 and .29 to .30 for c = 1. So units 21 and 41 will be a LIMIT, liberal. FIT FOR USE is not attainable for them. These cells measure the size of a known limit, and that is why they keep the register's 400 programs.
- For `fixed` with `full` membership the same arithmetic gives about .078 (c = .5) and .16 (c = 1). The c = .5 fixed-effect paths sit at the upper edge. Stage 2 will decide them by the rate, probably with the flag "near edge".
- For `ferand` the stated SE^2 is on average .78 of the variance of the weighted mean at design point A and .40 at B, where papers are clustered (`repair/ferand-ratio.R`, 400 generated programs per point, no fit). The package adds heterogeneity through its own weights, so what it makes of this is open; a liberal result would not surprise.
- The size is increasing in c. A published value that is off by several SEs, as in the bundled sheets, is further out than c = 1.

**How often Monte Carlo error decides** (one test; exact binomial at stage 1, simulation of the two stages; D = 1.25; `repair/checks.R`, part A):

| True rate | FIT at stage 1 | LIMIT at stage 1 | Goes to stage 2 | Ends as FIT |
|---|---|---|---|---|
| .020 | .000 | .116 | .884 | .000 |
| .0225 | .000 | .014 | .986 | .055 |
| .025 | .002 | .001 | .997 | .51 |
| .0275 | .030 | .000 | .970 | .94 |
| .030 | .164 | .000 | .836 | .999 |
| .040 | .987 | .000 | .013 | 1.000 |
| .050 | .999 | .000 | .001 | 1.000 |
| .060 | .676 | .000 | .324 | 1.000 |
| .070 | .027 | .000 | .974 | .973 |
| .0725 | .006 | .000 | .994 | .83 |
| .075 | .001 | .002 | .997 | .51 |
| .0775 | .000 | .010 | .990 | .19 |
| .080 | .000 | .038 | .962 | .036 |
| .090 | .000 | .643 | .357 | .000 |

So a test whose true rate is at least .0025 inside the band ends as FIT with probability .83 or more, and at least .005 inside with .97 or more. A test whose true rate is .005 outside ends as FIT with probability .04 or less. Between these, the verdict is flagged "near edge". For a cell that starts with 400 programs the last column is the same; nearly all such cells go to stage 2 unless their rate is far out (a true rate of .127 is a LIMIT at stage 1 with probability .95).

No number in `verdict.R` is free: alpha .05, band [.025, .075], guard 3 MC SEs, null check 4 MC SEs, detection 3 combined MC SEs, tolerance 1e-6, sizes 2,200, 400 (null cells with c > 0 and all drift cells) and 6,000.

**Exit status of `verdict.R`.** 0: every path has its verdict. 2: stage 2 must be run first. 3: CONTROL FAILED. 1: the input is not a full run, a file is missing, the files were not made by the present `run.R` and `verdict.R` with the full run's seed, or the run is NOT INTERPRETABLE.

## 8. What each outcome would change in the package

These are proposals. The maintainer decides.

**In every outcome** (step 6): add a paragraph "Idealized sheets" to `?qtp_simulate_reviews`. It says what the generator never produces (blank tau, fixed-effect or other models, bare-bones means entered as random-effects, blank k, partial or wrong membership, published values that differ from their members), and that the analysis component of `qtp_decompose()` is near 0 for that reason. This text states facts about the generator and does not depend on the run.

**After an interpretable run** (the control is FIT FOR USE): change the register entry SIM-028 from "none" to "own simulation", with the verdict of each path, for the levels as constructed. Any citation of a verdict names the design point: "at tau = one median SE, one sample per paper, three reviews seven years apart" for paths 1-76, and "at tau = three median SEs, three samples per paper, paper correlation .5" for paths 77-84.

**A path is FIT FOR USE.** No code change. The limitations list of `?qtp_progress` and the Commitments section of `?qtp_reviews` can cite the test for that path, with its scope (for example: the back-solved tau keeps the size of both tests when a quarter of the members is missing at random). Paths 6, 11, 26, 31, 46 and 51 are not cited as tests of the back-solve (identity 1). A flag "near edge" adds the rate and its MC SE to the citation. A flag "component is a LIMIT" is mentioned where that component's limit is documented.

**A path is a LIMIT, liberal.** A rejection on such a sheet may come from the sheet and not from the field.

- Published-value error (paths 21-60): extend limitation 10 of `?qtp_progress` ("The stable null assumes the stated SEs") with the measured rates. `commitment = "recomputed"` does not use the published value, so this error cannot reach it; its size on complete member lists was checked in `tools/review-simulation.R` (scenario `stable_recomputed`, 400 programs). On incomplete member lists it has not been examined, by this test or any other, so it is named as an alternative and not as a verified remedy. Consider showing the discrepancy between published and recomputed values in `print()` of `qtp_progress()` for reviews with full coverage.
- `dlother` (paths 62, 63): this measures a DL SE taken as stated, without the heterogeneity term. The text is limited to that case: consider treating an entry with `model = "other"` and a reported tau like a random-effects entry, or say in the Data table that `other` is not for DL results.
- `hkother` (73, 74, 84): say in the Data table of `?qtp_reviews` that an SE used as stated is not calibrated by the test, with the rate.
- `ferand` (71, 72, 83): the Data table's bare-bones row would need a warning, or a different derived SE (for example the variance of the weighted mean, 1/sum(w) + tau^2 sum(w^2)/sum(w)^2). This is the entry of seven TPB rows, so the worked example would carry the caveat.
- Back-solve, fixed-effect or blank-k paths: document the limit in the Commitments section, and consider a warning in the "back-solved", "Partial coverage" or "used as stated" issue text.

**A path is a LIMIT, conservative.** The tests reject too rarely on such a sheet, so a non-rejection is weak evidence and power is lost (the drift cells give the size of the loss).

- Partial or missing membership (paths 2-5, 64, 67 and their combinations): put the measured rates and power next to limitation 10 of `?qtp_progress`, which already calls this case conservative, and next to the "Partial coverage" and "no members in the data" issues. The text says that this is random omission among samples published up to the cutoff year, and that a member missing from `pooled_in` that was published after the cutoff year works the other way (limitation 4), which this test does not measure.

**Design point B.** If path 77 (idealized sheets at B) is a LIMIT, that is a finding about `qtp_progress()` under strong heterogeneity and clustered papers, beyond the sheets. It would need its own test before any wording.

**CONTROL FAILED.** No limit and no fitness is documented, and the register entry stays as it is. Find the cause first. The unconditional paragraph above stands.

**Optional, in every outcome:** add the perturbations of this test to `qtp_simulate_reviews()` as arguments (blank tau, model, coverage, published-value error), so that users can simulate sheets like their own.

## 9. Limits

- **Two design points.** A: tau = .10 (one median SE), one sample per paper. B: tau = .30, three samples per paper, paper correlation .5, for eight paths only. Both have 93 samples, SEs in [.05, .15], three reviews seven years apart, inclusion .8, k about 19, 36 and 53. The bundled sheets have k from 3 to 237 and up to 8 reviews with cutoffs 0 to 13 years apart. Other design points are untested. The published-value error and most combinations are run at A only.
- **Levels without a counterpart in the bundled sheets.** A blank tau on a random-effects review, `model = "other"`, a blank k, and more listed members than k occur in none of the 14 bundled rows. They are in the design because the register names them and the code has branches for them.
- **Error model.** Published-value errors are normal, unbiased, independent across reviews, and at most one SE. The bundled sheets show discrepancies of 4 to 6 SEs. The limit grows with c (section 7), so larger errors are further out, not differently behaved. Artifact corrections and metric errors are biases, and they break the substantive reading of the null too. They are not tested.
- **Membership errors are random and early.** Members are removed or added at random, independently of their effects and across reviews, among samples published up to the cutoff year. So no membership level changes which samples are scored (`rows_ok` requires it). A review that drops samples because of their effects is the `exclusion = "outlier"` case of `tools/review-simulation.R`, not this test.
- **No in-press members.** On real sheets a member that is missing from `pooled_in` and was published after the cutoff year is scored as a forecast of the review's own data (limitation 4 of `?qtp_progress`). That is the one way a membership error is known to make the tests liberal, and it is not in the design. A FIT or a conservative LIMIT of a membership path says nothing about it.
- **Missing members stay in the data.** `rem*` unmarks samples but keeps them in the samples sheet. In the TPB sheet most missing members are absent from the data. The two cases give the same m/k but different reference pools.
- **The back-solve is tested under membership error only.** With every member listed it is exact (identity 1). A review whose per-study variances differ from those in the samples sheet, which also makes the back-solve inexact, is not generated.
- **`fixed`, `ferand`, `hkother` and `dlother` reviews** reuse the true member set and the samples' own SEs. A real review of that kind may also select and weight differently.
- **Defaults only.** `commitment = "published"`, `holdout = "after_cutoff"`, `tau = "relation"`, cumulative reference, alpha = .05; 1,000 null draws (the package default is 2,000). `commitment = "recomputed"` is not run.
- **The band is wide.** A path with a true rate of .03 or .07 is "fit" by the register's rule. The rates and MC SEs are reported so that readers can apply a narrower band.
- **77 units, one verdict each.** Nothing adjusts for their number. A unit whose true rates are within about .005 of an edge can end on either side (section 7); it is then flagged "near edge".
- **Stage 2 reuses stage 1.** The rate that decides at stage 2 includes the stage-1 programs that sent the unit there. The selection is two-sided and symmetric about each edge, and stage 1 holds at most 37% of the final programs (7% for c > 0), so the effect on the final rate is small; it is not zero.
- **Independent streams.** Each cell has its own programs. A difference between two paths carries the Monte Carlo error of both.
- **Power at one drift.** Every path has a drift cell of 400 programs at d = -.01 only. For paths that are a liberal LIMIT the power says little.
- **A simulation of size cannot show** that a rejection on a real sheet reflects learning.

## 10. Run plan

**Sizes come from the rule, not from the timing.**

- N1 = 2,200 programs for a null cell with c = 0. It is the smallest multiple of 200 at which a test with a true rate of .05 and a design effect of 1.25 is FIT at stage 1 with probability at least .999 (.99907; with 2,000 it is .9974). The clear zone is then [.033, .062]. The design effect of 1.25 is a planning value above the reviewer's baseline measurement (1.18 and 1.04, 340 programs of the published `stable` scenario). The rule itself estimates D in each unit, so a wrong planning value changes how often stage 2 is needed, not the validity.
- 400 programs for a null cell with c > 0: the register's size. A drift cell for every path, with the register's 400 programs (rung 0 of the table below). This is the design of the full run.
- N2 = 6,000 programs for an extended null cell. Three edge SEs are then .005 (lower edge) and .008 (upper edge) at D = 1.25.

**Timing rule, fixed before the second pilot (timing only); superseded.** The rule below took rung 2 at t = 0.590 s by a margin of 0.002 s. In the make-ready pass of 2026-12-18 the register's crossing (rung 0) was restored on the coordinator's instruction: the drift cells were cut on a timing margin, and the register's design is to be run. The rule and its table are kept as the record of what the repair did. t is the "mean seconds per program" of `pilot2/manifest.txt` after both pilot stages. The cautious projection of stage 1 on 10 cores is programs x t x 2 / 10; the expected projection is programs x t x 1.5 / 10. The factor 1.5 is the slowdown from one idle process to 10 workers on this loaded machine that the earlier study measured (5.7 s against 8.6 s; SUPPLEMENT-REVIEWS-ARM.md, section 3.4); 2 leaves a margin. The first rung whose cautious projection is at most 4 hours is taken. The null cells with c = 0, which carry the open verdicts, are cut last.

| Rung | Stage-1 design | Programs | Taken if t is at most |
|---|---|---|---|
| 0 | 84 null cells as in section 4, and a drift cell of 400 programs for each of the 84 paths | 146,400 | 0.491 s |
| 1 | no drift cells for the 40 paths with c > 0 | 130,400 | 0.552 s |
| 2 | rung 1, and 200 programs in the remaining 44 drift cells | 121,600 | 0.592 s |
| 3 | rung 2 with N1 = 2,000 | 112,800 | 0.638 s |
| 4 | rung 2 with N1 = 1,800 | 104,000 | 0.692 s |
| 5 | rung 2 with N1 = 1,600 | 95,200 | 0.756 s |
| none | no full run is started; the maintainer decides what to cut | | above 0.756 s |

The repair wrote rung 2 into section 4 and `RULE` of `verdict.R`; the make-ready pass replaced it by rung 0 (`n1 = c(null = 2200, null_err = 400, drift = 400)`, `drift_err = TRUE`). Stage 2 is not part of this projection, because its size depends on the result. Its cost per extended cell is (6,000 - N1) x t x 1.5 / 10 seconds, expected.

**Commands.**

```
Rscript run.R --repo="<repo>" --out="<out>" --mode=full --cores=10
Rscript verdict.R --out="<out>"
```

If `verdict.R` prints "STAGE 2 REQUIRED" (exit status 2):

```
Rscript run.R --repo="<repo>" --out="<out>" --mode=full --stage=2 --cores=10
Rscript verdict.R --out="<out>"
```

`verdict.R` must lie in the folder of `run.R`, and both must be the files that made stage 1: `run.R --stage=2` and `verdict.R` stop otherwise. `<repo>` is the frozen copy `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`.

**Seeds.** L'Ecuyer-CMRG streams, as in `studies/sim2-validation` (PROTOCOL-AMENDMENT.md, section 7). `set.seed(base)` under `RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")`; the stream of cell j is `parallel::nextRNGStream()` applied j times; the state of replication i of that cell is `parallel::nextRNGSubStream()` applied i times to the cell's stream. Base seed: 20261211 (full), 91120261 (pilot). Stage 2 runs replications N1 + 1 to 6,000 of a cell. A replication's numbers do not depend on the worker, the order, the stage, or which other cells run. `qtp_progress()` takes its seed from the replication's stream.

**Resuming.** One file per finished cell and stage. A rerun skips finished cells and refuses to mix modes, seeds, sizes, scripts (the md5 of `run.R` and of `verdict.R`), R versions or package code (an md5 fingerprint of `DESCRIPTION`, `NAMESPACE` and `R/*.R`) in one output folder; the stage-2 command checks every stage-1 cell file for the same identity before it runs. Each invocation is recorded in `run-state.rds` and `manifest.txt` before its first cell (status `running`, updated after every cell); an invocation that was killed is marked `interrupted` by the next one. Each invocation writes its own `sessionInfo-NN.txt`. Cell files, csv files and the run state are written to a temporary name and renamed, so a killed run leaves no half-written file under a final name.

**Files read from the repository at run time.** The package source through `pkgload::load_all()` without test helpers (`DESCRIPTION`, `NAMESPACE`, `R/*.R`), and the same files again for the fingerprint and the version. `git rev-parse HEAD` and `git status --porcelain` are called with `--no-optional-locks` to record the commit; they change nothing. No data file is read. `run.R` refuses an output folder inside the package source before it creates anything, and writes only under `--out`.

**Pilot.** 3 programs in each of the 168 cells on 2 workers, with its own base seed; then stage 2 of the pilot, which extends to 5 programs the null cells that the rule leaves undecided with 3 (nearly all of them, by construction). It exercises the code of every cell and of both stages, and times them. Its results decide nothing.

**Measured pilot time and projection** (written after the second pilot; timing only).

- Second pilot, 2026-12-18 17:23 to 17:32, 2 workers. Stage 1: 168 cells, 504 programs, 249 s of wall time. Stage 2: 83 cells, 166 programs, 154 s. No program failed.
- t = 395.1 s / 670 programs = 0.590 s per program. Stage 1 alone gave 0.537 s and the stage-2 programs 0.749 s. The machine ran other jobs, and the time varies with them: the first pilot of 2026-12-18 gave 0.617 s, a reviewer's pilot 0.374 s.
- The rule then took rung 2, by a small margin. The make-ready pass restored rung 0 (above).
- Pilot of the make-ready pass (`pilot-freeze/`, from the frozen copy), 2026-12-18 18:39 to 18:43, 2 workers: 670 programs, 0.305 s per program. The time varies with the machine's load; the planning figure stays at the larger 0.590 s.
- Stage 1 of the full run: 146,400 programs. On 10 cores: 3.6 hours expected (146,400 x 0.590 x 1.5 / 10 s), 4.8 hours cautious; at the 0.305 s of `pilot-freeze/` 1.9 and 2.5 hours.
- Stage 2: 5.6 minutes expected for each extended null cell with c = 0 (3,800 more programs) and 8.3 minutes for each with c > 0 (5,600 more). How many cells are extended depends on the result. Twenty cells (12 and 8) would take 2.2 hours. All 84 null cells, which is the upper bound, would take 9.6 hours.
- The projection is for this test alone on 10 cores.

## Changes after review

Two reviews (statistical validity; code and reproducibility) were made of the version in `before-repair/`. Each finding was checked before it was acted on; NOTES.md, section 2, gives the check and the evidence for each. No full run existed, and no rejection rate of a perturbed path had been computed. The decision rule was rewritten before the second pilot, and the pilot's results were not read.

**Decision rule (section 7).**

| Change | Why |
|---|---|
| A path is judged by its rate, as the register says. The guard of 3 MC SEs no longer makes a verdict; it sends a unit to a second stage of 6,000 programs per cell, where the rate decides. The guard is the same on both sides of both edges and uses the SE at the edge with the design effect of clustering. | The first rule called "fit" only what lay 3 MC SEs inside the band and called a "limit" anything outside it. That was stricter than the register on one side only, and left paths as NOT CONFIRMED with no next step. With 1,200 programs a path with true rates of .05 was "fit" with probability .96 to .99 per test. |
| The verdicts NOT CONFIRMED and IN BAND, COMPONENT OUT are gone. Every path ends as FIT FOR USE or LIMIT. A component that is a LIMIT is a flag on a fit path. Summaries (A) to (C) became counts by set. | The register knows two outcomes. The summaries rested on the removed verdicts. |
| The control is the unit of paths 1, 6 and 11 (6,600 programs). It fails only as a LIMIT; an undecided control goes to stage 2 like any unit. | With the first rule the control failed by chance in 1% to 7% of runs with true rates of .05 (two tests, 1,200 programs, design effect 1 to 1.18, by how far the two tests go together), and voided the run. |
| Paths that are the same procedure are judged together (units, step 0), and V4 checks the two identities in the run. | A blank tau with full membership gives the published branch exactly (checked: differences below 5e-13). The first design counted these paths as tests of the back-solve and would have given the same procedure up to three different verdicts. |
| V3 (bias of the published value within 4 MC SEs) no longer voids the run at its first failure: the cell is extended and tested once more. | 252 checks at 4 MC SEs fail by chance in 1.6% of runs. A rerun of the same cell reproduces the same numbers, so the first instruction ("fix and rerun") could not work. |
| V2 also requires two tests per program and non-missing rates in every cell; V1 checks the drift column and rejects duplicate and foreign cells with a message. | A cell with missing tests had passed. A duplicated or foreign row had stopped the script with an R error. |
| `verdict.R` holds the design and the rule, and `run.R` reads them from it. Exit status 2 (stage 2 required) and 3 (control failed) are new. | One copy of the design. A pipeline can tell the outcomes apart. |

**Design (sections 3 and 4).**

| Change | Why |
|---|---|
| Null cells without a published-value error have 2,200 programs (was 1,200). The size comes from the rule: a test at .05 is clear at stage 1 with probability .999. Null cells with c > 0 have the register's 400 (was 1,200). | The first size came from the time left over. The c > 0 cells measure a limit whose size follows from arithmetic (about .12 and .29 for the change test with c = .5 and 1), so "fit" was not attainable there and the programs were better spent elsewhere. |
| New levels `ferand` (a bare-bones mean entered as random-effects) and `hkother` (a Hartung-Knapp SE entered as `other`); `other` is now called `dlother`. | Seven of the eight TPB rows are of the `ferand` kind, and no level of the first design resembled them. `dlother` is an entry the help page does not intend for `other`. |
| Paths 75 and 76: blank k without members. | The branch `"as stated (k unknown)"` was named in the first protocol and never run. |
| Design point B (paths 77-84): tau = .30, three samples per paper, paper correlation .5. | At the first design point the paper terms of the code never act, and tau is one median SE. The TPB sheet has tau at 3.5 median SEs and a paper correlation of .66. |
| Columns `se_u`, `err_u`, `udev`, `pcor`, `stab_deff`, `change_deff`, `stage`, `point`, `unit`. | The published-value error is a smaller disturbance for a fixed-effect review (its stated SE is .60 of the null SD); the first text did not say so. The others serve V4 and the two stages. |
| Drift cells: 200 programs for the 44 paths with c = 0, none for c > 0 (was 400 for every path). Reversed in the make-ready pass (last section). | The timing rule of section 10, fixed before the second pilot, at t = 0.590 s. |

**Text (sections 1, 3, 8, 9).**

- Section 1 states what the bundled sheets contain and what they do not (no blank tau on a random-effects row, no `other`, no blank k).
- Section 3 states which levels break the null model by construction, and the two identities.
- Section 7 states what is known before the run and how often Monte Carlo error decides.
- Section 8 no longer cites a "coverage 1" back-solve result, names `commitment = "recomputed"` as an alternative that this test does not examine, limits the `dlother` wording to that case, and ties every citation to its design point.
- Section 9 adds: no in-press members, levels without a bundled counterpart, the back-solve is tested under membership error only, 1,000 null draws against the default of 2,000, stage 2 reuses stage 1.

**Code (`run.R`).**

| Change | Why |
|---|---|
| The package is loaded with `export_all = FALSE, helpers = FALSE, attach_testthat = FALSE`. | The first version loaded the test helpers and every internal function; a helper file in the source could have changed the run. |
| The fingerprint covers `DESCRIPTION` and `NAMESPACE` as well as `R/*.R`. | A change of imports or exports between two invocations went unnoticed. |
| `--out` is resolved through its existing parent before anything is created, and the package source is checked first. | A path with `..` or a short name could pass the "not inside the source" test; a wrong `--repo` left an empty output folder. |
| Cell files, csv files and the run state are written to a temporary name and renamed. An unreadable run state is rebuilt. | A killed run could leave a truncated `run-state.rds`, and the next invocation crashed on it. |
| A folder with cell files of the other mode is refused. | Mixing was refused through the run state only. |
| `--stage=2`; stage-2 cell files; `cells-stage2.csv`. | The second stage of the rule. |

**Not changed, with the reason** (details in NOTES.md, section 2): no level for a back-solve with mismatched per-study variances; no in-press (late) member path; no path with `commitment = "recomputed"`. Each is outside the register's factor list, and each is stated as a limit and put to the maintainer.

**One thing the repair could not do.** The text of the code review reached the repair cut off after its first finding. The other code findings were reconstructed from the reviewer's test files in `review-code/` and addressed (table above). The maintainer should compare that table with the full code review.

## Make-ready pass, 2026-12-18

After a critic marked the test not ready, a make-ready pass changed the following. The decision rule (band, guard, stages, units, control, sizes of the null cells) is unchanged; no rate of any run was read. The files as they stood before are in `before-ready/`; NOTES.md, section "Make-ready pass, 2026-12-18", lists every change and check.

| Change | Why |
|---|---|
| Drift cells restored to the register's crossing: a drift cell of 400 programs for every one of the 84 paths (168 cells; `RULE$n1["drift"] = 400`, `RULE$drift_err = TRUE`). Stage 1 has 146,400 programs. | Rung 2 of the timing rule had removed the 40 drift cells with c > 0 and halved the others on a margin of 0.002 s per program on a loaded machine. The register's design is to be run. No null cell and no verdict depends on the drift cells. |
| `run.R` writes the md5 of `run.R` and `verdict.R`, the package fingerprint, the base seed and the R version into every cell file, `run-state.rds` and every row of `cells.csv` and `cells-stage2.csv`. A resumed run and the stage-2 command stop if any differs; `verdict.R` stops if the files were not made by the `run.R` and `verdict.R` beside it with the full run's seed. | Nothing tied the output to the scripts that made it (code review, major finding 2). Stage 2 is a second command hours later. |
| Timing columns moved from `cells.csv` to `timing.csv` (and `timing-stage2.csv`). | `cells.csv` was not byte-reproducible (code review, finding 8). |
| Warnings raised in the programs are recorded per cell (`warnings.csv`, `warnings-stage2.csv`) and counted in `manifest.txt`; `suppressWarnings()` around the generator and `qtp_reviews()` is gone. | Warnings on the workers were suppressed or lost. |
| `qtp_decompose()` is skipped only for the `rem100` paths; anywhere else its error fails the program (counted in `n_error`, so V2 refuses the run). | The `tryCatch()` hid every error of the decomposition (code review, finding 4). |
| Each invocation is recorded before its first cell and after every cell; a killed invocation is marked `interrupted`. `sessionInfo-NN.txt` per invocation. `run.R` ends with exit status 1 if a program failed. | Code review, findings 3, 10 and 11. |
| `verdict.R --out=<folder>`. | The common interface of the six tests. |
