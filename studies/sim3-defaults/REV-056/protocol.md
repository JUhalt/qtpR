# REV-056. `qtp_compare()` scores with `tau = 0` by default

Protocol of the simulation test.

- Sections 1 to 9 were written on 2026-12-11, before any simulation result existed. That work was interrupted before anything had been run.
- On 2026-12-18 the sections were checked against the package code and amended, still before any run. A first pilot was then run and section 10 was written from its timing.
- Later on 2026-12-18 two independent reviews were made: one of the statistics, one of the code and its reproducibility. The reviewers ran small simulations of their own, with seeds that are neither the pilot's nor the full run's, and one of them read the first pilot's `cells.csv`. Their numbers were known when the amendments of section 11 were written.
- The thresholds and outcomes of the decision rule (sections 7.2 to 7.5) were not changed by any of this. Section 11 lists every change after review and says which were prompted by numbers.
- The full run has not been made.

## 1. The default

**What the code does.** `R/checkpoints.R:142-143` defines

```r
qtp_compare <- function(estimate, se, predecessor, revised, predecessor_se = 0, revised_se = 0,
                        tau = 0, cluster = NULL)
```

- Lines 147-148 pass `tau` to `qtp_accuracy()` for each commitment.
- `R/accuracy.R:51` then sets the predictive SD to `sqrt(se^2 + delta_se^2 + tau^2)`.
- With the default, commitment c forecasts sample i as N(delta_c, s_i^2 + u_c^2). No heterogeneity enters.
- Two columns depend on it: `log_score_gain` (line 158) and `crps_gain` (line 159). The absolute-error gain, the squared-error gain and the log likelihood ratio do not use `tau`.
- `summary.qtp_comparison()` (lines 168-177) reports the mean of each gain and its cluster-robust SE (`cluster_se()`, `R/accuracy.R:121-130`). There is no print method; the object prints as a data frame.
- Nothing tells the user that `tau` was left at 0.

Line numbers were checked at commits a9ca985 and e0c31f2. `R/` is identical in both.

**When a user meets it.** In any direct call that omits `tau`. The package's own pipeline does not rely on the default: `progress_compare()` (`R/progress.R:605-610`) folds an estimated tau into both SDs and passes `tau = 0` explicitly. Every documented example passes `tau` (`?qtp_compare`, README, both vignettes) and uses equal stated SDs. One unit test uses the default (`tests/testthat/test-checkpoints.R:30`).

**Why it matters.** In a heterogeneous literature a new sample is distributed N(mu, s^2 + tau^2), so a correct forecast needs tau^2 (Higgins, Thompson and Spiegelhalter 2009, cited in the register). Leaving it out makes both commitments overconfident. If both state the same SD, the sign of the expected gain does not depend on tau (derivation in the register). If they state different SDs, the sharper one is penalized more, and the verdict can reverse.

## 2. The question

A user compares two fixed commitments on new samples and leaves `tau` at its default. The true between-study SD is not 0.

1. Does the mean gain have the sign it has under the correct predictive distribution?
2. When the two commitments are truly equally good, does the test of the mean gain keep its level?
3. Does a DerSimonian-Laird estimate from the same samples (`qtp_tau()`) repair what the default gets wrong?
4. If it does: which of the register's two remedies does the evidence support, a DL default or a required `tau`?

## 3. Data-generating process

### 3.1 Samples

One replication is one comparison. It follows the study level of Study 2c (`gen_revision()`, `studies/sim2-validation/R/generators.R:224-251`, with one checkpoint per relation and no overlap).

- J relations. Relation j has mean mu_j ~ U(.2, .5).
- K new samples per relation.
- Sample size n ~ uniform on the integers 60 to 400. Sampling SE s = 1 / sqrt(n - 3).
- True effect theta = mu_j + N(0, tau^2). Estimate y = theta + N(0, s^2).
- So y ~ N(mu_j, s^2 + tau^2), independently across samples.

The mean range, the sample sizes and the SE formula are those of Study 2c (lines 228 and 232). Study 2c fixed tau = .10 and 10 samples per checkpoint; here tau and K are factors.

**Earlier samples.** For one procedure (`dle`, section 5) every relation also has K earlier samples. They come from the same model, with the same mu_j and tau, and are independent of the new samples. They are never scored. They are drawn after the new samples of the replication, so the new samples do not depend on them.

### 3.2 Commitments

Both commitments are fixed before the samples, as in Study 2c (lines 247-249).

- Predecessor: delta_a = mu_j + b_a, stated SD u_a.
- Revision: delta_b = mu_j + b_b, stated SD u_b.
- The biases and SDs are the same in every relation of a cell.

This is the situation `?qtp_compare` describes: two fixed values, scored on samples collected after both were fixed.

### 3.3 Truth

The truth is the expected mean gain when both commitments are scored with the true tau. It is known exactly.

For one sample with sampling variance s^2, write v_t = s^2 + tau^2 (true variance) and v_c = s^2 + u_c^2 + tau_s^2 (forecast variance of commitment c when scored with tau_s). Then

- E log score = -log(2 pi v_c) / 2 - (v_t + b_c^2) / (2 v_c);
- E CRPS = w sqrt(2/pi) exp(-b_c^2 / (2 w^2)) + |b_c| (2 Phi(|b_c| / w) - 1) - sqrt(v_c / pi), with w = sqrt(v_c + v_t).

The second line is E|X - y| - E|X - X'| / 2 for a normal forecast X (Gneiting and Raftery 2007). The expected mean gain is the average of the per-sample expectation over the 341 equally likely sample sizes, a finite sum. Gains are oriented as in `qtp_compare()`: log gain = revision minus predecessor; CRPS gain = predecessor minus revision. Positive favors the revision.

- `eg_log`, `eg_crps`: expected mean gains with tau_s = tau. They define the truth.
- `eg0_log`, `eg0_crps`: expected mean gains with tau_s = 0. They are reported only.

The expectation does not depend on J, K or mu_j.

**What the algebra already shows.** The design (section 4) has 1,368 cells with true tau > 0 that are not null cells for a score. In 552 of them `eg0_log` and `eg_log` differ in sign; for the CRPS the number is 252. With equal stated SDs the number is 0. These counts are exact and were computed from the formulas above, before any run. So the default has the wrong sign in expectation in many cells. The simulation adds what the algebra cannot give: how often the sign is wrong and the test misleads in samples of 10 to 800, and whether a DL estimate repairs it.

### 3.4 Where the values come from

| Parameter | Values | Source |
|---|---|---|
| mu_j, n, s | U(.2, .5); 60 to 400; 1/sqrt(n - 3) | Study 2c, `generators.R:228, 232` |
| true tau | 0, .1, .2 | register |
| stated SDs | 0, .05, .10, .15 | register |
| biases | -.15 to .15 | register; Study 2c used +.10, -.10 and +.06 |

For comparison with the bundled data (`qtp_tau()` and quantiles at commit e0c31f2):

- `inst/extdata/tpb.csv`: 33 of its 131 relations have two or more usable rows. Their DL tau has quartiles .04, .10 and .14, and a maximum of .37.
- `inst/extdata/tpb-ib-samples.csv`: 140 primary samples of one relation. DL tau = .30. Sample SEs: 5th percentile .03, median .08, 95th percentile .16.
- `inst/extdata/itt-samples.csv`: DL tau = .08 and .10 for its two relations. Sample SEs: 5th percentile .005, median .06.
- `tpb.csv`, sample SEs: 5th percentile .005, median .03. The design's SEs run from .050 to .132, so many bundled samples are more precise than the design's. A smaller s makes the omitted tau a larger share of the predictive variance.
- `tpb.csv`, column `delta_se` (the stated SD of a commitment): median .015, 95th percentile .056. Study 2c's programs used a theory SD of .05 (`generators.R:9`).
- Review SEs, which are the commitment SDs when reviews are the commitments: .013 to .065 in `tpb-ib-reviews.csv` (8 reviews); .010 to .024 in `itt-reviews.csv`, plus .105 and .255 for two reviews of 3 samples each.

So the tau levels lie inside the range of the bundled data. The stated SDs .10 and .15, and a gap of .10 between two stated SDs, are larger than almost all of the bundled data; a gap of that size occurs there only with a review of 3 samples. The values come from the register.

**How far the reversal carries (exact, no simulation).** `reversal-table.R` counts, for a pair of stated SDs and a true tau, in how many of the 25 grid bias pairs of section 4 the expected gain under the default has the wrong sign. The pairs of SDs were fixed here: the register's two, and four at the scale of the bundled data.

| Stated SDs | Stands for | Reversed, log (tau .1 / .2) | Reversed, CRPS (tau .1 / .2) |
|---|---|---|---|
| (0, .10) | register | 11 / 12 | 3 / 6 |
| (.05, .15) | register | 9 / 15 | 2 / 8 |
| (0, .015) | point value against the median `delta_se` of `tpb.csv` | 1 / 1 | 1 / 1 |
| (0, .056) | point value against its 95th percentile | 6 / 10 | 1 / 2 |
| (.013, .065) | smallest against largest review SE, `tpb-ib-reviews.csv` | 6 / 10 | 1 / 2 |
| (.010, .255) | smallest against largest review SE, `itt-reviews.csv` | 18 / 20 | 2 / 14 |

The table is part of the report. It does not enter the decision rule. Its output is in `reversal-table.txt`.

## 4. Factors and cells

| Factor | Levels | Number |
|---|---|---|
| True tau | 0, .1, .2 | 3 |
| New samples per relation, K | 10, 30, 100 | 3 |
| Relations, J | 1, 8 | 2 |
| Stated SDs (u_a, u_b) | (0, 0), (0, .1), (.1, 0), (.05, .15) | 4 |
| Biases (b_a, b_b) | grid cells and solved null cells, below | 21 or 39 |
| Scored tau | 0 (the default), DL, true; and two more DL estimates (section 5) | 5, within cell |

The procedures score the same samples in every replication. They are not separate cells.

**J.** The register does not name the number of relations. J = 1 is the call shown in every example of the package (scalar commitments, one relation). J = 8 is the middle level of Study 2c.

**Bias grid.** b_a and b_b each take the values -.15, -.10, -.05, 0, .05, .10, .15. The model is symmetric under a change of sign of y - mu, so (b_a, b_b) and (-b_a, -b_b) give the same distribution of every metric. Only one of each such pair is run: b_a in {0, .05, .10, .15} with b_b in the seven values, and for b_a = 0 only b_b >= 0. That is 25 pairs. With equal stated SDs the four pairs b_b = b_a are left out: the two commitments are identical and every gain is 0. This leaves 21.

**Equal expected loss.** A cell is a null cell for a score when its expected mean gain under the true tau (section 3.3) is exactly 0.

- *Equal stated SDs.* b_b = -b_a, for b_a in {.05, .10, .15}: the lateral revision of Study 2c. The expected gain is 0 for both scores, for every sample, and for every scored tau. These three pairs are grid cells.
- *Unequal stated SDs.* No grid pair is a null. Null cells are constructed. The wider commitment (the larger stated SD) gets a bias g in {0, .05, .10, .15}. The bias magnitude b* of the sharper one is solved so that the two expected scores under the true tau are equal. b* differs between the log score and the CRPS, so each such cell is a null for one score only. For g > 0 two cells are run: biases on the same side (+b*) and on opposite sides (-b*). That is 7 cells per score, 14 per pair of SDs. All solved b* lie between .015 and .147, inside the register's range.
- In these constructed cells the expected gain is 0 on average over the distribution of s, not for each s.
- How the null is checked: section 6.4.

| Stated SDs | Grid cells | of which null (both scores) | Solved null cells, log | Solved null cells, CRPS | Cells |
|---|---|---|---|---|---|
| (0, 0) | 21 | 3 | 0 | 0 | 21 |
| (0, .1) | 25 | 0 | 7 | 7 | 39 |
| (.1, 0) | 25 | 0 | 7 | 7 | 39 |
| (.05, .15) | 25 | 0 | 7 | 7 | 39 |

- 138 cells for each of the 18 combinations of tau, K and J: **2,484 cells**.
- 1,656 cells have true tau > 0. Only these enter the decision rule.
- Per score: 432 null cells (288 with tau > 0) and 2,052 other cells (1,368 with tau > 0).
- The exact biases of every cell are written to `design.csv` in the output folder.

**Mirror cells.** (.1, 0) is (0, .1) with the two commitments exchanged. Exchanging them changes the sign of every gain and of the truth. Sign agreement and two-sided rejection are therefore the same in distribution for a (.1, 0) cell and its mirror among the (0, .1) cells. Both are run because the register lists both. The pairs serve as a replication check (section 7.6).

**Replications.** 4,000 per cell, independent across cells. (The first plan had 6,000; see sections 10.5 and 11.) Monte Carlo standard errors:

| Quantity | MC SE |
|---|---|
| Rejection rate at .05 | .0034 |
| Rejection rate at the band edges .025 and .075 | .0025 and .0042 |
| Sign agreement at .95 | .0034 |
| Any rate, worst case (.5) | .0079 |
| Difference between two procedures in one cell | SD of the per-replication difference / sqrt(4,000); at most sqrt(q / 4,000), where q is the share of replications on which they differ |

Study 2c used 1,000 replications per cell (MC SE .0069 at .05).

## 5. Procedures compared

All call `qtp_compare(estimate, se, predecessor, revised, predecessor_se = u_a, revised_se = u_b, ...)` on the same new samples.

| Name | Call | Meaning |
|---|---|---|
| `tau0` | `tau` omitted | The default under test. |
| `dl` | `tau = qtp_tau(estimate, se, relation)[relation]` | DL estimate of each relation from its own scored samples, as in Study 2c (`studies/sim2-validation/R/metrics.R:313-314`). This is the "DL" of the register's rule. |
| `true` | `tau` = the true tau | Oracle. It shows what is attainable. A user cannot run it. |
| `dle` | `tau = qtp_tau(earlier estimate, earlier se, relation)[relation]` | DL estimate of each relation from its K earlier samples (section 3.1). A tau fixed before the new samples, from evidence of the same size. |
| `dlp` | `tau = qtp_tau(estimate, se)` | One DL estimate from all scored rows of the call, without relation labels. This is what a DL default would compute as `qtp_compare()` is now: the function has no relation argument, and `qtp_tau()` without `group` pools all rows (`R/accuracy.R:84`). With J = 1 it is the same computation as `dl`; the `dlp` columns then repeat the `dl` columns. |

`tau0`, `dl` and `true` are the procedures of the decision rule. `dle` and `dlp` serve section 8 only.

**The test.** `summary()` of the comparison gives the mean gain and its cluster-robust SE. The statistic is mean / SE, referred to t on G - 1 df, two-sided at .05, where G is the number of clusters. This is the Study 2c test (`PROTOCOL-AMENDMENT.md`, section 5.3; `metrics.R:321`).

- *Sample clusters* (`cluster = NULL`, the default): G = J K.
- *Relation clusters* (`cluster = relation`): G = J. Not available for J = 1.

**Primary test.** For J = 1, sample clusters. For J = 8, relation clusters. A DL estimate is shared by the samples of a relation, so their gains are dependent; Study 2c found the relation-clustered test at its nominal level and the sample-clustered log-gain test slightly liberal (register, REV-055 and REV-058). The sample-clustered test at J = 8 is secondary. Note that it, not the primary test, is what `summary()` gives at J = 8 when the user names no cluster.

**How the scores are computed.** `qtp_compare()` and `qtp_tau()` score the stacked rows of a batch of replications. The mean and cluster-robust SE per replication are then computed in vectorized form. The first 5 replications of every cell are also run one at a time through `qtp_tau()`, `qtp_compare()` and `summary()`, as a user would, for all five procedures. A cell fails if the two paths differ by more than 1e-9 (relative for values above 1). This is the fast-path convention of the earlier study (`PROTOCOL-AMENDMENT.md`, section 8, item 1).

## 6. Metrics

Each is computed per cell, per procedure and per score (log-score gain, CRPS gain).

### 6.1 Primary

- **Sign agreement.** The share of replications in which the mean gain has the sign of the true expected gain. Defined in cells that are not null cells for the score. A mean gain of exactly 0 counts as disagreement.
- **Rejection under equal expected loss.** The share of replications in which the primary test rejects. Defined in null cells for the score.

### 6.2 Secondary (reported, not used by the rule)

- **Power.** The share of replications in which the primary test rejects and the mean gain has the true sign. Cells that are not null.
- **Wrong-direction rejection.** The share in which the test rejects and the mean gain has the wrong sign.
- The same three rates for the sample-clustered test at J = 8.
- The mean of the mean gain, next to `eg_*` and `eg0_*` (how much the default inflates the gain).
- For each of the three DL estimates: its mean, and the share of estimates equal to 0.
- Paired differences between procedures (dl - tau0, dl - true, tau0 - true, dle - true, dlp - true) in sign agreement and in rejection, with MC SEs.

### 6.3 Monte Carlo standard errors

- A rate p: sqrt(p (1 - p) / R).
- A mean: SD / sqrt(R).
- A paired difference of two rates: SD of the per-replication difference of the two indicators / sqrt(R).

### 6.4 How the truth and the nulls are checked

1. `run.R` stops unless |expected gain| <= 1e-12 in every constructed null cell, and unless it exceeds 1e-9 in every other cell.
2. `run.R` integrates the output of `qtp_compare()` itself over y (trapezoid rule on 161 points for each of the 341 sampling variances) for every distinct combination of tau, SDs and biases. It stops unless the result equals the formulas of section 3.3 within 1e-9, for the true tau and for the default call.
3. Two cells are recomputed with independent code (`crosscheck.R`). The code uses no qtpR function: its own normal log density, its own CRPS (written from E|X - y| - E|X - X'| / 2, and checked on 200 rows against numerical integration of the squared difference between the forecast CDF and the step function at y), its own DL estimate and its own clustered SE.
   - *The cells.* For J = 1 and for J = 8: the lowest-numbered cell of the run that has true tau > 0 and is a constructed null cell for the log score. In the full run these are cells 185 and 1427; in the pilot, 269 and 1609. They are fixed by this rule, not by their results. The J = 8 cell brings the relation-clustered test under the check.
   - *Truth.* 2,000,000 simulated samples per cell. The mean log and CRPS gains must lie within 4 MC SEs of `eg_*` (scored with the true tau) and of `eg0_*` (scored with tau = 0). The multiplier is the earlier study's convention for analytic expectations (`PROTOCOL-AMENDMENT.md`, section 8, item 3).
   - *Metrics.* The replications of the cell are regenerated from the seed scheme. For all five procedures the mean gain and the primary metric (rejection for the log gain, sign agreement for the CRPS gain) are recomputed and must equal the values in `cells.csv` (means within 1e-10, rates within 1e-12).
   - *Record.* `crosscheck.R` writes `crosscheck.txt` into the output folder: the cells, the md5 of the `cells.csv` it checked, and the result. Passing it is a validity gate (section 7.6).
4. For true tau = 0 the default call and the oracle are the same computation; their metrics must be identical.

## 7. Decision rule

### 7.1 The register's rule

> "Decision rule: if scoring with tau = 0 gives sign agreement below .95, or rejection outside [.025, .075], in any cell with true tau > 0 where DL does not, require tau (pointing to qtp_tau()) or default to a DL estimate with a message."

### 7.2 Cells and criteria

The rule is applied to the 1,656 cells with true tau > 0, to both scores, with the primary test of section 5. "DL" is the procedure `dl`.

| Criterion | Where it applies | A procedure fails when |
|---|---|---|
| S, sign agreement | cell is not a null cell for the score | sign agreement < .95 |
| R, rejection | cell is a null cell for the score | rejection rate < .025 or > .075 |

- Pass and fail are decided by the point estimate. This is how the earlier study applied the same band (`SUPPLEMENT-REVIEWS-ARM.md`, section 4, rules R1 and R4; band of Bradley 1978).
- A cell and score give one comparison: S or R, never both. There are 2 x 1,656 = 3,312 comparisons: 2,736 of S and 576 of R.

### 7.3 Triggers and Monte Carlo error

- A comparison is a **trigger** when `tau0` fails and `dl` does not.
- A trigger is **confirmed** when the two procedures differ on that metric by more than 3 MC SEs of their paired difference: |metric(dl) - metric(tau0)| > 3 x MC SE. The multiplier is the earlier study's convention for a difference between two rates (`SUPPLEMENT-REVIEWS-ARM.md`, section 4, rules R2 and R5). The paired SE is used because both procedures score the same replications.
- A trigger that is not confirmed is **unconfirmed**. The two point estimates fall on opposite sides of a threshold, but the procedures cannot be told apart at this precision.
- What the confirmation step does and does not do. It shows that `tau0` and `dl` differ on the metric. It does not show that `tau0` truly fails and `dl` truly passes. If the true value of `tau0` lies at its threshold and `dl` is truly a little better, the estimate of `tau0` falls on the failing side about half the time, and the trigger is then confirmed. Section 7.7 therefore also counts the triggers that are clear on both sides.

### 7.4 Outcomes

| Outcome | Condition | What the rule says |
|---|---|---|
| **A. The rule fires.** | At least one confirmed trigger, in any cell, for either score and either criterion. | "Require tau (pointing to qtp_tau()) or default to a DL estimate with a message." |
| **B. The rule does not fire.** | No trigger of either kind. | The default stays. The register records REV-056 as tested by own simulation. |
| **C. Not resolved.** | One or more unconfirmed triggers and no confirmed trigger. | Run the follow-up of section 7.5. |

Mixed results across cells:

- One confirmed trigger is enough for A. Cells without a trigger do not offset it.
- A comparison in which both procedures fail is not a trigger. Neither is one in which only `dl` fails. Both kinds are counted and reported.
- How to read those two counts. "Both fail" includes comparisons that no procedure can pass (section 9). "Only `dl` fails" includes comparisons in which the default passes because its inflated gain happens to point the right way, while the correctly scored gain is too small to detect. `verdict.R` prints both counts with the number in which the oracle fails too (section 7.7). Neither count is evidence for the default.
- With confirmed and unconfirmed triggers together, the outcome is A. The unconfirmed ones are listed.

**What is expected.** Outcome A is expected. B and C are not. The reasons are known before the run:

- the algebra of section 3.3: where the default's expected gain has the wrong sign, its sign agreement falls toward 0 as the samples grow;
- the statistics reviewer's runs of five such cells (600 replications, own seed): sign agreement of the default 0 to .008, of `dl` .975 to 1.

With equal stated SDs, the only configuration in the package's documented examples, no clear trigger is predicted. The full run is therefore made for three things: where and how strongly the default fails, the choice of remedy (section 8), and the tables of the report. B and C stay defined, because the rule must say what happens in every outcome.

### 7.5 Follow-up for outcome C

- Rerun exactly the cells with an unconfirmed trigger at 60,000 replications, with the follow-up base seed (`run.R --mode=followup --cells=<list>`, in a folder of its own).
- Apply 7.2 and 7.3 to those cells, for the same score and criterion.
- If any is a confirmed trigger: outcome A.
- Otherwise: outcome B. The cells are reported as a limit: `tau0` and `dl` differ there by less than 3 MC SEs at 60,000 replications.
- There is no second follow-up.
- The size of this step. A trigger on point estimates that stays unconfirmed at 60,000 replications ends in B, where the register's wording alone would fire. At 60,000 replications a difference stays unconfirmed up to 3 sqrt(q / 60,000): .0012, .0027 and .0039 when the two procedures disagree on 1%, 5% and 10% of replications. So differences in sign agreement or rejection below about .004 are treated as no difference. This favors the default, within that margin only.

### 7.6 Validity gates

`verdict.R` gives no verdict unless all of these hold.

1. The file is the full run of this protocol: `mode = full`; cells 1 to 2,484 with the factor levels and cell counts of section 4; 4,000 replications each; the full run's base seed; 5 replications of every cell through the package path. Every cell was written by one `run.R`, which is the `run.R` next to `verdict.R` (checksum), and with one package source. No t statistic is non-finite (`n_bad_t = 0` in every cell; such a statistic would have been counted as not rejected). No warning was raised inside any cell.
2. In every cell the fast path equals `qtp_tau()`, `qtp_compare()` and `summary()` within 1e-9.
3. In every cell with true tau = 0, each primary metric of `tau0` equals that of `true` exactly.
4. Mirror check: for every (.1, 0) cell and its (0, .1) mirror, each primary metric of each procedure differs by at most 5 combined MC SEs. There are 6,318 such comparisons: 702 mirror pairs, two scores, four procedures, plus `dlp` in the 351 pairs with J = 8. Under exact symmetry the chance that any exceeds 5 is below .01.
5. The independent cross-check of section 6.4, item 3, passed for cells 185 and 1427 on exactly this `cells.csv` (`crosscheck.txt`).

A failed gate is not a result. Gates 1, 2, 3 and 5 are exact: a failure means a defect in the code, or a file that is not the run of this protocol. A defect is fixed, the change is recorded, and the full run is repeated with the same seeds in a new output folder. (`run.R` refuses to continue a folder whose cells were written by another `run.R` or another package source.)

Gate 4 is statistical, so it can fail without a defect (chance below .01). If it fails, a defect is looked for first. If none is found:

- Both cells of every failing mirror pair are rerun at 60,000 replications (`run.R --mode=followup --cells=<list>`, in a folder of its own).
- Gate 4 is applied to those pairs with the rerun numbers (`verdict.R --mirror-followup=<folder>`), with the same limit of 5 combined MC SEs. Every comparison of every rerun pair is tested: both scores and all procedures, not only the comparison that failed.
- If every comparison passes, the verdict is computed from the full run as it stands.
- If any still fails, no verdict is given. The asymmetry is reported to the maintainer as an unexplained defect.

### 7.7 Reported with the verdict (these do not change the outcome)

- **The oracle split.** Every comparison is classed by whether `true` passes its criterion. Where the oracle fails, the criterion cannot be met even with the correct tau: for S the true gain is too small for the sample, for R the reference test does not hold its level (section 9). Confirmed triggers, unconfirmed triggers, "both fail" and "only `dl` fails" are printed separately for the two classes, by criterion and score.
- **The support for outcome A.** Three nested counts: the confirmed triggers; those in which the oracle passes the same criterion; and of these the **clear** ones, in which `tau0` is beyond its threshold by more than 3 of its own MC SEs and `dl` is inside its threshold by more than 3 of its own (sign agreement below .95 - 3 MC SEs against above .95 + 3 MC SEs; rejection below .025 - 3 MC SEs or above .075 + 3 MC SEs against inside [.025 + 3 MC SEs, .075 - 3 MC SEs]). The last count is the headline: it rests neither on a threshold that is straddled nor on a criterion that the correct tau fails.
- The same counts for equal stated SDs and for unequal stated SDs.
- The rule with the sample-clustered test at J = 8.
- The rule on point estimates alone (every trigger counted, confirmed or not).
- "Only `dl` fails": the count, the number in which the oracle fails too, and for the sign-agreement comparisons among them the median of |`eg0` / `eg`|.
- "Both fail": the count and the number in which the oracle fails too.
- The number of confirmed triggers by score, criterion, tau, K, J and pair of SDs, and the size of the confirmed differences (minimum, median, maximum).

## 8. What each outcome would change in the package

These are proposals. The maintainer decides.

**Outcome A.** The register names two remedies: require `tau`, or default to a DL estimate with a message. Three procedures of the run stand for what a user would then get.

| Procedure | Stands for |
|---|---|
| `dlp` | A DL default as `qtp_compare()` is now: one estimate from all rows of the call. |
| `dl` | A DL default with a new relation argument. Also a required `tau` that the user computes with `qtp_tau(estimate, se, relation)` from the scored samples: the same numbers. |
| `dle` | A required `tau` that the user fixes in advance from other evidence, here K earlier samples per relation. |

- A comparison is a **shortfall** of a procedure when the procedure fails its criterion, `true` does not, and the two differ by more than 3 MC SEs of their paired difference. All 2,484 cells are examined, including true tau = 0, with the primary test.
- A shortfall is of one of three kinds: **S** (sign agreement below .95), **R high** (rejection above .075), **R low** (rejection below .025).
- S and R high mislead the user: a wrong sign, or too many false rejections. They count for the proposal.
- R low is a conservative test. It costs power and does not mislead. It is reported with the power columns and does not count. The reason is the statistics reviewer's finding (section 9): with a tau estimated from the scored samples, the sample-clustered test rejects far too rarely. That is a property of the test with a plug-in tau (REV-057, REV-058), not a sign of a noisy estimate, and a user who is pointed to `qtp_tau()` gets the same numbers.

The proposal, in this order:

1. *`dlp` has no S or R-high shortfall:* propose `tau = NULL`, meaning one DL estimate from all rows of the call, with a message that names the estimate and points to `qtp_tau()`.
2. *Otherwise, `dl` has none:* propose `tau = NULL` together with a new relation argument: a DL estimate per relation, with the same message. If the maintainer does not want the argument, 3 applies.
3. *Otherwise:* propose that `tau` has no default. A call without it stops with a message that points to `qtp_tau()` and says that `tau = 0` must be stated to assume no heterogeneity.

- In every case the report lists the shortfalls of `dle` by K, J and tau. They say what the help page can promise for a tau fixed in advance from K earlier samples.
- The standard is strict: one shortfall decides, as one trigger decides in section 7. `verdict.R` also prints how many of the shortfalls are clear (the procedure beyond its threshold by more than 3 of its own MC SEs, the oracle inside by more than 3 of its own). The maintainer may weigh them.
- In all cases: `?qtp_compare` says what `tau` does to the two gains and when it does not matter (equal stated SDs); `tests/testthat/test-checkpoints.R:30` states `tau = 0`; `progress_compare()` already passes `tau = 0` and is unaffected; `NEWS.md` records the change; the register row is updated.

**Outcome B.** The default stays at 0. The register row REV-056 changes its warrant to own simulation and cites the run. `?qtp_compare` states the conditions the simulation covered. If cells exist in which both procedures fail, the help page says so.

**Outcome C** leads to A or B through section 7.5.

**Secondary results** go to the help page in either case: the size of the inflation of the log gain under the default, the cells where the default and the oracle disagree in sign in expectation (`eg0_*` against `eg_*`), and the table of section 3.4, which shows that at the stated SDs of most bundled data the reversal is rare.

## 9. Limits

- True effects and sampling errors are normal, and s is treated as known. Heavy tails and small-sample SEs are not tested.
- The stated SDs are taken at face value. The test asks whether the stated forecasts are scored correctly, not whether a stated SD is honest.
- The truth averages over the design's distribution of sampling variances. In the constructed null cells the expected gain is 0 on average over s; with another distribution of sample sizes those bias pairs are not nulls.
- Biases are the same in every relation. K is the same in every relation. Samples are independent; there are no papers contributing several samples.
- **The reference test does not hold its level everywhere, even with the true tau.** The design has few clusters in part of it: 10 or 30 at J = 1, and 8 at J = 8. With unequal stated SDs the gains are skewed. The statistics reviewer ran `run.R`'s own cell code with a separate seed (2,000 replications; `review-stats/c_sim.out`, `d_sim2.out`). At J = 1, K = 10, tau = .2 the oracle rejected in .117 to .148 of replications in 12 of the 21 constructed log-score null cells, and above .075 in 13. One such cell gave .085 at K = 30 and .067 at K = 100. For the CRPS, 3 of 21 were above .075 (largest .093). The nulls themselves hold: the mean oracle gain was within 2.2 MC SEs of 0 in all 45 null cells examined. So at J = 1 with K = 10 or 30, criterion R does not isolate tau. The rule of 7.2 to 7.4 is applied as the register wrote it; section 7.7 separates the comparisons in which the oracle fails.
- **With a tau estimated from the scored samples, the sample-clustered test is conservative.** Same reviewer runs, one same-side null cell at J = 1, tau = .2: `dl` rejected in .005, .001 and 0 of replications at K = 10, 30 and 100, against .135, .085 and .067 for the oracle. Such a cell cannot be a trigger on criterion R, because `dl` fails low, although the default rejects in 30% to 100% of replications there. This makes the rule slower to fire, not faster. With relation clusters at J = 8, three null cells of the same kind gave .055 to .056 for `dl` (800 to 1,500 replications).
- **Some comparisons cannot be passed by any procedure.** The true expected gain is below .001 in 216 of the 1,368 CRPS comparisons and in 24 of the 1,368 log comparisons with true tau > 0 (exact; smallest 6.5e-05). No sample of 10 to 800 reaches a sign agreement of .95 there. These comparisons can only be counted as "both fail".
- Only the DL estimator is compared. Other estimators (for example REML or Paule-Mandel) may do better with few samples.
- `dle` uses as many earlier samples as there are new ones, from the same model. Other sizes, and a tau taken from a published review, are not tested.
- `dlp` pools relations whose means differ. How much that inflates the estimate depends on the spread of the relation means, which here is that of Study 2c (U(.2, .5), SD .087).
- The commitments are fixed. For estimated benchmarks the conditional test is not the right test (`?qtp_compare`); that case belongs to `qtp_progress()`.
- **The result depends on the gap between the two stated SDs.** The register's gaps are .10. At the gaps of most bundled data the expected sign reverses in about 1 of 25 bias pairs, against 9 to 15 at the register's gaps (section 3.4). A verdict A says what the default can do, not how often it does it in practice. With equal stated SDs the sign of the expected gain cannot reverse at all.
- The rule is a threshold rule. A small real difference between `tau0` and `dl` can fire it if it straddles .95 or a band edge. `verdict.R` therefore prints the size of every confirmed difference and the count of clear triggers.
- Monte Carlo error. A confirmed trigger needs point estimates on opposite sides of a threshold and a paired difference beyond 3 MC SEs. If the two procedures are in truth equal on the metric, that has a chance below .0014 per comparison. If `dl` is in truth a little better and `tau0` sits at its threshold, it has a chance near one half (section 7.3). The reviewer's exact per-sample moments predict 29 log and 31 CRPS comparisons in which `tau0` lies within 3 MC SEs of .95 at 6,000 replications (the interval is a fifth wider at 4,000). They cannot change an outcome A that rests on clear triggers; they do enter the count of confirmed triggers.
- The oracle column shows what is attainable with the true tau. It is not a procedure a user can run.

## 10. Run plan

*(First written on 2026-12-18 from the first pilot's timing, and rewritten the same day from the second pilot's timing after the review. No pilot result was used to choose a threshold, a factor or a metric.)*

### 10.1 Size of the full run

- 2,484 cells x 4,000 replications = 9.9 million replications.
- 2.09 x 10^9 sample rows. Each is scored four times (J = 1) or five times (J = 8) by `qtp_compare()`.
- Base seeds: full run 5602026, pilot 5609001, follow-up 5605001. One L'Ecuyer-CMRG stream per cell (`nextRNGStream()` applied cell-number times to `set.seed(base)`); one substream per replication. This is the stream convention of the earlier study (`studies/sim2-validation/R/design.R`, `cell_seed()`), with substreams added so that a single replication can be regenerated.

### 10.2 Commands

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10
Rscript crosscheck.R --out=<out>
Rscript verdict.R <out>
Rscript reversal-table.R
```

- An interrupted run continues when the same command is repeated. Finished cells are skipped. One invocation at a time may use a folder.
- A folder holds one mode, one design, one `run.R` and one package source. `run.R` refuses to continue a folder whose cells were written by anything else. After any change to `run.R` or to the package, use a new folder.
- `--cells=17` or `--cells=1,5,20:30` runs some cells only.
- `verdict.R` needs `crosscheck.txt`, which `crosscheck.R` writes into `<out>` (gate 5).
- Outcome C or a failed gate 4 (sections 7.5 and 7.6): `run.R --mode=followup --cells=<list>` into a new folder, then `verdict.R <out> --followup=<new folder>` or `--mirror-followup=<new folder>`.
- `<repo>` should be a frozen copy of the commit, not a working tree that may change during the run (see `NOTES.md`).

### 10.3 Output files

| File | Contents |
|---|---|
| `cells/cell_NNNNN.rds` | One file per finished cell: its row of `cells.csv`, seed, timing, the checksums of `run.R` and of the package source, the commit, the number of warnings and the first warning. Written when the cell finishes. |
| `cells.csv` | One row per cell. Written when every cell of the mode is finished. It holds no time stamp and no timing, so two runs of the same code give the same file byte for byte. |
| `timing.csv` | Seconds per cell and per stage. Written with `cells.csv`. |
| `design.csv` | The cells of the mode with their exact biases and expected gains. |
| `manifest.txt` | Mode, first start, last end, cores, seed scheme, checks, totals of non-finite t statistics and of warnings, md5 of `cells.csv`, R version, qtpR version, git commit of `--repo` at the start and at the end of the invocation, checksum of the package source, path and checksum of `run.R`, and one block per invocation (start, end, cores, arguments, cells run, commit). |
| `crosscheck.txt` | Written by `crosscheck.R`: the cells checked, the md5 of the `cells.csv` checked, the result. |
| `sessionInfo.txt`, `logs/`, `run-state.rds` | Session, one log line per cell and worker, the list of invocations. |

Every file carries the mode (`mode = pilot` in all pilot output).

What `run.R` reads from the repository: the package through `pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)`; the files that `load_all()` reads (`DESCRIPTION`, `NAMESPACE`, `R/`) once more for a checksum; and the commit through `git` (read-only). Nothing else.

Checksums: sha256 of the text with line endings normalised to LF (for a file with LF endings this is the sha256 of the file). The package checksum is the sha256 of the list of those checksums for `DESCRIPTION`, `NAMESPACE` and every file under `R/`.

Columns of `cells.csv`, in this order:

- `mode`, `cell`;
- factor levels: `n_rel` (J), `k_new` (K), `true_tau`, `u_a`, `u_b`, `b_a`, `b_b`;
- `cell_type` (`grid`, `null_log`, `null_crps`), `null_log`, `null_crps` (is the cell a null cell for the score);
- truth: `eg_log`, `eg_crps`, `eg0_log`, `eg0_crps` (section 3.3);
- `primary_cluster` (`sample` or `relation`; section 5);
- `reps`, `pkg_reps`, `pkg_maxdiff` (fast path against the package path);
- metrics, each followed by its MC SE in a column with the suffix `_mcse`. `<score>` is `log` or `crps`; `<proc>` is `tau0`, `dl`, `true`, `dle` or `dlp`; `<cl>` is `smp` (sample clusters) or `rel` (relation clusters); `<pair>` is `dl_tau0`, `dl_true`, `tau0_true`, `dle_true` or `dlp_true`:
  - `mean_<score>_<proc>`: mean of the mean gain;
  - `sa_<score>_<proc>`: sign agreement (missing in null cells);
  - `rej_<score>_<cl>_<proc>`: rejection rate;
  - `pow_<score>_<cl>_<proc>`, `wrong_<score>_<cl>_<proc>`: rejection with the true sign and with the wrong sign (missing in null cells);
  - `dsa_<score>_<pair>`, `drej_<score>_<cl>_<pair>`: paired difference, first procedure minus second;
  - `dl_tau_mean`, `dl_tau_zero`, and the same for `dle` and `dlp`: mean estimate and share of estimates equal to 0;
  - every `rel` column is missing when J = 1; every `dlp` column equals its `dl` column when J = 1;
- `n_bad_t` (t statistics that are not finite), `n_warnings` (warnings raised inside the cell);
- `seed_base`, `design_md5`, `run_hash`, `pkg_hash` (which seed, design, `run.R` and package source produced the cell).

### 10.4 Pilots (2026-12-18)

**First pilot** (before the review; `pilot/`): 38 cells, 500 replications, three procedures, 2 workers, 118 s. The machine was heavily loaded by other jobs.

**Second pilot** (after the repair; `pilot2/`): `run.R --mode=pilot --cores=2`. Every 67th cell of the design (38 cells, six or seven for each combination of J and K), 500 replications each, five procedures, pilot base seed.

- Wall time 97 s on 2 workers; 105 cell-seconds (generate 5.5, DL 8.3, `qtp_compare()` 73.0, statistics 1.4, package path 16.3). Other jobs were running, fewer than during the first pilot.
- What the second pilot showed about the code:
  - all 38 cells finished without error; no warning was raised inside any cell (now counted per cell); no t statistic was non-finite;
  - `cells.csv` has the 258 columns listed above, in that order, with the documented pattern of missing values;
  - the columns of `tau0`, `dl` and `true` are identical, to the last digit, to those of the first pilot (156 shared columns; `pkg_maxdiff` differs at 2e-16 because it now covers five procedures);
  - fast path against the package path: largest difference 6.3e-16;
  - analytic expected gains against quadrature of `qtp_compare()`: largest difference 8.9e-16 over the 38 combinations;
  - constructed null cells: largest |expected gain| 1.7e-16;
  - with true tau = 0 the default and the oracle columns are identical (13 cells); with J = 1 the `dlp` and `dl` columns are identical (19 cells);
  - a second call skipped all 38 cells in 8 s, started no worker, and rewrote `cells.csv` with the same md5;
  - one cell (1274) rerun alone on one core in another folder gave an identical row and seed;
  - a changed copy of `run.R` was refused by the folder ("produced by a different run"); the old cells were not reused;
  - `verdict.R` refused the pilot output;
  - `crosscheck.R` passed on cells 269 and 1609: the independent code reproduced the 40 means, rejection rates and sign agreements of the five procedures, and the eight expected gains lay within 2.9 MC SEs of the independent Monte Carlo values (limit 4);
  - `--mode=followup` refused an unknown cell without leaving a cell list behind, then ran one cell at 60,000 replications (14 s for the smallest cell).
- `verdict.R` was exercised on hand-made tables (made-up numbers in the layout of `cells.csv`, deleted afterwards): outcomes A, B and C, the three proposals of section 8, both follow-up paths, and every gate (54 checks; `dev2/test-verdict-console.txt`).

Measured time per replication in the second pilot (four or five `qtp_compare()` calls, the DL estimates and the generator), and the projection to 4,000 replications:

| J | K | Rows per replication | Time per replication | Fixed time per cell | Time per full cell | CPU hours, 414 cells |
|---|---|---|---|---|---|---|
| 1 | 10 | 10 | 0.29 ms | 0.29 s | 1.5 s | 0.17 |
| 1 | 30 | 30 | 0.64 ms | 0.29 s | 2.9 s | 0.33 |
| 8 | 10 | 80 | 2.04 ms | 0.41 s | 8.6 s | 0.99 |
| 1 | 100 | 100 | 1.88 ms | 0.32 s | 7.8 s | 0.90 |
| 8 | 30 | 240 | 5.52 ms | 0.51 s | 22.6 s | 2.60 |
| 8 | 100 | 800 | 16.24 ms | 0.81 s | 65.8 s | 7.56 |
| | | | | | **Total** | **12.5** |

- `qtp_compare()` takes 70% of the time.
- The two pilots measured the machine at two loads. One `qtp_compare()` call on the same rows took 1.73 times longer in the first pilot than in the second.
- At equal machine speed a replication of the present design costs 1.68 times one of the first design (1.3 times at J = 1, 1.7 times at J = 8), because of the two added procedures.

### 10.5 Projected time of the full run on 10 cores

| Machine | 10 workers against the pilot's 2 | Wall time |
|---|---|---|
| As in the second pilot | each as fast | 1.3 h |
| As in the second pilot | 1.5 times slower each | **1.9 h** |
| As in the second pilot | 2.5 times slower each | 3.1 h |
| Loaded as in the first pilot | 1.5 times slower each | 3.3 h |
| Loaded as in the first pilot | 2.5 times slower each | 5.4 h |

- The factor 1.5 is what the earlier study measured on this machine between one idle process and 10 workers under full load (5.7 s against 8.6 s per program; `SUPPLEMENT-REVIEWS-ARM.md`, section 3.4).
- The factor 2.5 is a guess at a worst case. The processor has 2 performance cores and 8 efficiency cores: two pilot workers can sit on fast cores, ten workers cannot. It has no measurement behind it. The code reviewer judged it as likely as 1.5 if other jobs keep running.
- **Working projection: about 2 hours if the machine is otherwise as free as during the second pilot, and about 3.3 hours if other jobs load it as during the first.** Both are below the 4-hour target. The last line of the table is above it: heavy other load and the worst-case factor together.
- **Replications were cut from 6,000 to 4,000 to stay below the target.** The rule used, from timing only: the largest multiple of 1,000 for which both adverse lines stay within 4 hours (the loaded machine with the measured factor 1.5, and the freer machine with the factor 2.5). 4,000 gives 3.3 h and 3.1 h. 5,000 would give 4.1 h and 3.9 h; 6,000 would give 4.9 h and 4.7 h. No factor level was cut.
- What the cut costs: every MC SE is 22% larger (.0034 instead of .0028 at a rate of .05). The earlier study worked with .0069. The run costs about 12% more computing than the first plan (4,000 x 1.68 against 6,000).
- If the run is slower than projected it is not cut further. It is resumable and is left to finish.
- Start-up takes about 1 to 1.5 minutes per call (loading on every worker, building the design, the quadrature check of 414 combinations). A call that finds every cell finished takes about 10 seconds.
- A follow-up cell (60,000 replications) costs 15 times a full cell: from about 20 s (J = 1, K = 10) to about 16 minutes (J = 8, K = 100) of CPU time at the second pilot's speed.
- Disk: about 2.5 kB per cell file; under 10 MB in all.

## 11. Changes after review (2026-12-18)

Two reviews were made of the version kept in `before-repair/`: one of the statistics, one of the code and its reproducibility. Each finding was checked against the code, the design and the reviewers' own outputs (`review-stats/`, `review-code/`) before anything was changed. `NOTES.md`, section 2, gives the finding-by-finding record. The statistics reviewer's runs used separate seeds (9056777, 9056778). The code reviewer reran the pilot with the pilot seed, which reproduces the pilot's numbers. Nobody has used the full run's seed.

**Not changed.** The thresholds, the cells, the criteria, the trigger, the confirmation step, the outcomes A, B and C and the follow-up of sections 7.2 to 7.5. The factor levels and the cells of section 4. The seeds and the seed scheme. The numbers of `tau0`, `dl` and `true` in the pilot cells (identical before and after).

**Changed, with the reason.**

| Section | Change | Reason | Prompted by numbers? |
|---|---|---|---|
| 5, 3.1, 6 | Two procedures added within every cell: `dle` (DL from K earlier samples per relation) and `dlp` (one DL estimate from all scored rows). | The first version tested both remedies of the register only with a per-relation DL from the scored samples. `qtp_compare()` has no relation argument, so a DL default would pool all rows. And a user who is required to give tau and takes it from the scored samples gets the same numbers as a DL default, so the run could not separate the two remedies. | The argument is from the code. The reviewer also showed the pooled estimate is larger (.081, .128, .216 against .013, .098, .198 for true tau 0, .1, .2). |
| 8 | The proposal under outcome A is rewritten: three procedures stand for the remedies; only S and R-high shortfalls count; R-low is reported. | In the first version a DL rejection rate near 0 counted as "DL too noisy" and selected "tau has no default". The reviewer showed that it is a property of the sample-clustered test with a tau estimated from the scored samples. | Yes: the reviewer's runs (section 9). The amendment was written knowing them. It changes a proposal to the maintainer, not the rule. |
| 7.7, 7.4 | New reported counts: every comparison split by whether the oracle passes; the support for A as three nested counts ending in "clear with the oracle passing"; equal against unequal SDs; "only `dl` fails" and "both fail" with the oracle. A sentence in 7.4 on how to read the last two. | The band of criterion R assumes the reference test has level .05 with the correct tau. It does not at J = 1 with K = 10 or 30. The old margin line was one-sided. | Yes: the reviewer's runs. Reported only; the outcome rule is untouched. |
| 7.3, 9 | The claim that noise alone can neither fire the rule nor acquit the default is withdrawn and replaced by an exact statement. | The 3-MC-SE step tests a difference, not a pass and a fail. | No: probability argument. |
| 7.4 | "What is expected": outcome A is expected, and why the run is made all the same. | The verdict is foreseeable from the algebra and from DL's behaviour in the decisive cells. | Yes: the reviewer's 600-replication runs of five cells. |
| 7.5 | The size of the region in which the follow-up favors the default is stated (below about .004). | It was listed as a deviation without its size. | No. |
| 7.6 | Gate 1 now checks the design, the seed, the package-path replications, one `run.R` (by checksum) and one package source, no non-finite t statistic, and no warning. New gate 5: the cross-check. Gate 4 counts 6,318 comparisons and, in a rerun, tests every comparison of the rerun pairs. A repeat after a fix goes to a new folder. | Undefined outcomes and gaps found by both reviewers: a table from a changed design passed; a failed cross-check had no consequence; non-finite t statistics were counted silently; the rerun tested only the comparison that had failed. | No: reading the code and hand-made tables. |
| 6.4 | Two cross-check cells fixed by rule (J = 1 and J = 8), all five procedures, result written to `crosscheck.txt`. | The cell of the full run differed from the pilot's, and the relation-clustered test was never cross-checked. | No. |
| 3.4, 8, 9 | More bundled-data figures; the analytic table of sign reversals by pair of stated SDs (`reversal-table.R`); the limit on the gap between stated SDs. | The first version did not show how far the result carries to stated SDs of the size found in the bundled data. | Exact arithmetic only. |
| 9 | New limits: the reference test's level, the conservative test with an in-sample tau, comparisons no procedure can pass, `dle` and `dlp`. The sentence that few-cluster behaviour "is not tested here" is removed. | G = 10, 30 and 8 are in the design. | Yes: the reviewer's runs. |
| 4, 10 | 4,000 replications per cell instead of 6,000. Section 10 rewritten from the second pilot. | The two added procedures raise the cost of a replication by 68%. | Timing only. |
| 10.3 | `cells.csv` without the column `seconds` (now in `timing.csv`), with `n_warnings`, `seed_base`, `design_md5`, `run_hash`, `pkg_hash`. Manifest with one block per invocation and with checksums. | `cells.csv` was not reproducible byte for byte; the manifest described only the last call and named no code. | No. |

**Changes to the code that do not change the design** (`NOTES.md`, section 2): cells written by another `run.R` or package source are refused instead of silently reused; warnings inside cells are counted; `load_all()` no longer sources the test helpers; the follow-up cell list is checked before it is written; `run-state.rds` is written atomically and an unreadable one no longer blocks a rerun; leftover temporary files are removed; a call with nothing to run starts no workers.
