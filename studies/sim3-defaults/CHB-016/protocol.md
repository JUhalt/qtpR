# CHB-016. The tau_sensitivity and tau_hindsight triggers of qtp_check()

Protocol of one pre-specified simulation test. Package: qtpR 0.0.1.9006. The protocol was written for commit e0c31f2 of branch `fix/usable-valid-core`. The code under `R/` and the bundled data are those of a9ca985, and they are unchanged in the later commits 89740c6 and 5ae7789 (the head on 2026-12-18). `run.R` checks the package source by hash (section 10), not by commit.

Begun 2026-12-11, interrupted by an outage, completed 2026-12-18, and repaired on 2026-12-18 after two independent reviews (section 11). No full run has been made and no result exists. The decision rule in section 7 is fixed before any full run. NOTES.md gives the order of events.

One fact must be said plainly. The statistical review included a reviewer's own mini-run (6,800 programs, its own seed), which looked at null rates and percentiles. The repair was written after reading that review. Each amendment of section 7 is argued from the form of the rule, not from those numbers (section 11), but section 11 also says which amendments decide the verdict. Two of them need the maintainer's ruling before the run (section 9, first two items). `verdict.R` prints the outcome under both answers to each.

## 1. The default

**What the code does.** `qtp_check()` rescores a `qtp()` fit under two other heterogeneity estimates and warns when the program scores move.

- `check_tau_sensitivity()` (R/check.R, lines 1278-1302) rescores every row:
  - with Paule-Mandel (PM) tau, in the fit's tau mode (`tau_rows()` and `score_rows()`, R/tau-methods.R, lines 116-152);
  - with leave-one-out (LOO) tau: each scored row gets the DerSimonian-Laird (DL) tau of the other evidence rows of its relation. A row with fewer than two other rows gets the median fit tau of the scored rows.
- It returns four program scores per model: 95% coverage, mean z², mean `skill_crps`, mean `skill_log`.
- `check_run()` (R/check.R, lines 1749-1779) compares the PM row (check `tau_sensitivity`) and the LOO row (check `tau_hindsight`) with the fit. It gives a **warning** when any of five triggers fires (lines 1764-1767), and **ok** otherwise:
  1. |change in 95% coverage| > `sens_coverage`;
  2. |change in mean `skill_crps`| > `sens_skill_se` × SE, where SE is the CR2 standard error of the fit's mean `skill_crps`, clustered by source (`chk_cr2()`, lines 828-851; computed at lines 1749-1750);
  3. the same for `skill_log`;
  4. the sign of mean `skill_crps` changes;
  5. the sign of mean `skill_log` changes.
- Defaults: `sens_coverage = .05`, `sens_skill_se = 1` (`qtp_check_thresholds()`, R/check.R, line 452).
- `tau_sensitivity` runs for every `qtp()` fit. `tau_hindsight` runs only for `tau = "relation"` fits (the default); it is skipped for prequential and supplied tau (lines 1758-1762). Mean z² is printed but not used.
- Both checks are skipped for `qtp_reviews()` fits (lines 1742-1744), so the register's "clustered by source or paper" is in practice "by source".

**When a user meets it.** Every call of `qtp_check(fit)` with `checks = "all"` or `"heterogeneity"` on a `qtp()` fit. `print(x, detail = TRUE)` and `summary(x)` then give the advice: "Conclusions change with the tau estimator: report both sets of results ..." or "Scores change when a row is left out of its own tau, so hindsight tau is informing the score ..." (R/check-print.R, lines 39-40).

**Why it matters.** The warning tells users that their conclusions depend on the tau estimator or on hindsight tau. The register finds no warrant for .05, for 1 SE, or for "any sign change". It also notes two defects of form: the skill trigger compares a change with the SE of the mean, not with the SE of the paired change, and the sign trigger fires for a change from +.0001 to -.0001.

## 2. The question

1. How often does each check warn when the data follow the model that `qtp()` assumes? (The false-warning rate, per trigger and for the whole check.)
2. Which thresholds would give a false-warning rate of .05, and do they keep it in other layouts?
3. How does the register's replacement sign rule behave?
4. How often does each rule warn when the fit's DL tau is 50% or more away from the true tau? (Power.)

## 3. Data-generating process

One replication is one research program: a data set given to `qtp(data, commitment = "provided")` with all other arguments at their defaults, except `tau = "prequential"` in two cells.

### 3.1 The correctly specified model (the null)

For row *i* of relation *r*, with known sampling SE *s_i*:

- true effect θ_i = μ_r + τ_r u_i, with u_i ~ N(0, 1);
- estimate y_i = θ_i + s_i e_i, with e_i ~ N(0, 1);
- all u and e are independent, within and across relations and sources.

This is the normal random-effects model behind `qtp()`'s predictive distribution N(δ, s² + u_δ² + τ²). Commitments are generated so that the stated uncertainty is exactly right (3.2, 3.3). With the true τ, each standardized error z is N(0, 1): mean z² is 1 and 95% coverage is .95.

The estimates of different rows are independent. The **scores** of the rows of one relation are not: they share the commitment δ_r and the reference pool. The CR2 standard errors are clustered by source, so they do not see this dependence (section 9).

"Correct model" does not mean "calibrated fit". The fit uses the DL estimate of τ. Where the SEs of a relation are very unequal, the DL estimate is noisy and the fit's own mean z² lies above 1 although the model is correct. The PM rescoring is then closer to the truth, and the change that `tau_sensitivity` reports is real. Section 9 says what "false warning" means in that case, and `verdict.R` prints the calibration of the fit beside every rate.

### 3.2 TPB design

The layout of the bundled sheet `inst/extdata/tpb.csv` (md5 712943f1407979d6cf5dc97d5f955787) and of its default fit. `run.R` reads this file from the repository at run time, through `system.file()`. What else `run.R` reads from the repository is listed in section 10.

- 494 rows, 131 relations, the sheet's sources, years and SEs. 451 rows have an SE; 43 do not and are never evidence or scored (their estimates are left as they are).
- Each of 127 relations has one founding row. In the sheet, δ is that row's estimate and `delta_se` is its SE, and `qtp()` sets `anchor_tau_share = 1`. The simulation keeps this: δ_r is the *simulated* estimate of the founding row. So y_i − δ_r ~ N(0, s_i² + s_f² + 2τ_r²), which is the package's predictive variance.
- The fit scores 324 rows (322 with skill) from 48 sources; the rows with skill lie in 32 relations; the largest source has 50 scored rows. 286 scored rows lie in the 10 relations with 10 or more evidence rows; 14 lie in relations with 2 evidence rows. Every simulated program must score exactly these rows; `run.R` stops the program otherwise.
- Scored SEs run from .0026 to .146 (median .031).
- **True values.** μ_r and τ_r are fixed across replications. τ_r is the PM tau of the relation's evidence rows in the bundled sheet (the rows from which the fit estimates tau, the founding row included), and μ_r is the random-effects mean at that tau. The register's scratch script `s3_null.R` (design A) makes the same choice from the scored rows only; see NOTES.md. For the 33 relations with two or more evidence rows, τ_r runs from 0 to .279 (median .079; 0 in 5 relations) and μ_r from .07 to .55. Relations with fewer than two evidence rows have no scored row; they get their own estimate as mean and the median τ. `run.R` writes the table to `truth_tpb.csv`.

### 3.3 The s3 regular design

Design B of the register's scratch script (`C:/qtpR-sim/work/2026-12-11/warrant/work/chb/s3_null.R`, function `mkB`, `set.seed(1)`), rebuilt exactly:

- 9 relations with k = 4, 5, 6, 8, 10, 15, 20, 30, 50 rows (148 rows);
- SE ~ U(.02, .08), drawn once and then fixed (sum of the 148 SEs: 7.50883570695762, checked at start-up);
- one row per source; years 2001, 2002, ...; μ = .30 and τ = .10 in every relation.

The scratch design has no commitments. Two commitment models are used; both are correctly specified:

- **F (founder, as in TPB).** The first row of each relation (year 2001) is the founding row. δ is its simulated estimate, `delta_se` its SE, `anchor_id` its source, `anchor_type = "historical"`. `qtp()` scores the other 139 rows, all with skill. The expected mean skill is far below 0 (values in 3.5), because the reference pools more and more rows.
- **X (external, zero expected skill).** δ_r ~ N(μ, u0²) with `delta_se = u0`, `anchor_id = "external"`, `anchor_year = 2000`, `anchor_type = "prospective_empirical"` (so `anchor_tau_share = 0`). All 148 rows are scored, 139 with skill. u0 is the value at which the expected mean `skill_crps` is 0 under the true τ: the root of Σ_i [√(s_i² + R_i² + τ²) − √(s_i² + u0² + τ²)] = 0 over the rows with skill, where R_i² = 1 / Σ_j 1/(s_j² + τ²) over the earlier rows of the relation. u0 = .02914939 (τ = .05), .04745640 (τ = .10), .08800909 (τ = .20). This is the least favourable case for a sign trigger: the commitment and the reference are equally good, so the sign of the mean skill is noise. The bundled TPB sheet has no commitment of this type (all 324 scored rows are "historical"); the model stands for a user who supplies prospective values.

Transfer cells use τ = .05 and τ = .20 (the two levels of the earlier validation study are .05 and .15, `studies/sim2-validation/R/design.R`; the register's related entry CHA-062 names 0 to .3).

### 3.4 Layouts with precise rows, and the two contaminations (power)

A DL estimate is unbiased under 3.1, so it is far from the truth either by chance or because the model fails. The package's own advice names the main failure: "often one row with a tiny SE dominates" (R/check-print.R, line 34).

- **REGP1.** The regular design, but the last row of each relation has SE .005 (the 5th percentile of the scored SEs of the TPB sheet is .0051).
- **REGP2.** The regular design, but the last two rows of each relation have SE .0025 (the smallest scored SE of the TPB sheet is .00255).
- **Outlier (DL too large).** The precise row's true effect is fixed at μ ± c τ (sign drawn with probability ½ per relation), instead of μ + τu. c = 3.5 is the median distance, in PM-tau units, of the nine rows that the package flagged as outliers in the pre-correction TPB sheet (`tests/testthat/fixtures/tpb-original.csv`: 2.8 to 5.1). c = 2 is the boundary case. Expected DL error (exact, from the expectation of Cochran's Q): √E(τ̂²_DL)/τ is 1.45 to 1.58 for c = 2 and 2.28 to 2.56 for c = 3.5, depending on the relation.
- **Outlier in the TPB layout.** In each of the 10 relations with 10 or more evidence rows, the most precise evidence row that is not the founder (SE .0026 to .0051) is set to μ_r ± 3.5 τ_r. √E(τ̂²_DL)/τ is 1.63 to 2.23 in these relations.
- **Twin (DL too small).** In REGP2 the two precise rows share one true effect (two reports of one very large sample). √E(τ̂²_DL)/τ is .13 to .51.

In the regular layouts the precise rows are the last rows of their relation, so they enter no reference forecast; a contamination there acts through tau and through the row's own score. In the TPB layout the contaminated row keeps its year and also enters the reference forecasts of later rows.

In all three the true τ of the population is unchanged and known, and the PM estimate is affected far less than DL. A twin cell cannot be built from the TPB layout without changing its SEs (the same computation gives .86 to .97 there), so there is none.

### 3.5 Known truth used in the metrics

- The true τ of every row (for the oracle scores and for the register's power criterion).
- Under 3.1 and oracle scoring: E(z²) = 1, E(coverage) = .95, and E(mean skill) has a closed form, because a calibrated normal forecast with predictive SD σ has E(CRPS) = σ/√π and E(log score) = −log σ − ½ log 2π − ½. `run.R` computes it without package functions (`expected_oracle_skill()`). Values: mean `skill_crps` −.01700 (TPB), −.02083 (REG-F, τ = .10), 0 (REG-X, by construction); mean `skill_log` −.234, −.267, −.004.

### 3.6 How the null was checked

- **Before any run** (`dev/null_check.R`; generator only, formulas written out, no package scoring, 4,000 data sets per cell, a seed of its own). In cells 1, 2, 3, 6, 7, 10 and 11, at the true τ: mean z² of the commitments was 1, their 95% coverage .95, and mean z² of the reference forecasts 1, each within 1.3 MC SEs. The untruncated DL τ² was unbiased in every relation with four or more rows (largest deviation 3.0 MC SEs among 68 relation means). In cells 12 to 15 the mean untruncated DL τ² equalled the exact expectations of 3.4 (within 2.9 MC SEs).
- **In every run.** Step 0 of section 7 requires oracle coverage, oracle mean z² and oracle mean `skill_crps` (the package's scoring at the true τ) to lie within 4 MC SEs of .95, 1 and the analytic expectation in every null cell.
- This establishes that the **model** is the null. It does not make the DL **fit** calibrated (3.1). `cells.csv` holds the mean z² and coverage of the fit, of PM and of LOO, and their paired differences from the oracle, for every cell.

## 4. Factors and cells

"Programs" is the number of replications. In the three deciding cells the first half of the replications is the calibration half and the second half the evaluation half (section 5). "Use" is the cell's part in the decision rule (section 7).

| Cell | Label | Use | Layout | Commitment | True τ | Fit tau mode | Contamination | Programs | Matched null |
|---|---|---|---|---|---|---|---|---|---|
| 1 | TPB-F | null, deciding | TPB | F | per relation | relation | none | 4,000 | |
| 2 | REG-F τ .10 | null, deciding | REG | F | .10 | relation | none | 6,000 | |
| 3 | REG-X τ .10 | null, deciding | REG | X | .10 | relation | none | 6,000 | |
| 4 | REG-F τ .05 | null, transfer | REG | F | .05 | relation | none | 2,000 | |
| 5 | REG-F τ .20 | null, transfer | REG | F | .20 | relation | none | 2,000 | |
| 6 | REG-X τ .05 | null, transfer | REG | X | .05 | relation | none | 2,000 | |
| 7 | REG-X τ .20 | null, transfer | REG | X | .20 | relation | none | 2,000 | |
| 8 | REG-F prequential | null, reported | REG | F | .10 | prequential | none | 2,000 | |
| 9 | TPB-F prequential | null, reported | TPB | F | per relation | prequential | none | 600 | |
| 10 | REGP1-F | null, transfer | REGP1 | F | .10 | relation | none | 2,000 | |
| 11 | REGP2-F | null, transfer | REGP2 | F | .10 | relation | none | 2,000 | |
| 12 | REGP1-F outlier c 2 | power | REGP1 | F | .10 | relation | outlier, c = 2 | 1,000 | 10 |
| 13 | REGP1-F outlier c 3.5 | power | REGP1 | F | .10 | relation | outlier, c = 3.5 | 1,000 | 10 |
| 14 | REGP2-F twin | power | REGP2 | F | .10 | relation | twin | 1,000 | 11 |
| 15 | TPB-F outlier c 3.5 | power | TPB | F | per relation | relation | outlier, c = 3.5 | 1,000 | 1 |

34,600 programs. The register asks for 1,000 programs in each of two designs; the deciding cells have 4,000 and 6,000 so that each half has at least 2,000. (In `run.R` and `cells.csv` the column `role` has `null_deciding`, `null_secondary` and `power`; "transfer" and "reported" are the uses that section 7 gives the secondary null cells.)

**Monte Carlo standard error of the deciding metric** (a warning rate; binomial, given the thresholds):

| Programs | At a rate of .05 | At the edge .075 |
|---|---|---|
| 6,000 (cells 2, 3, all programs) | .0028 | .0034 |
| 4,000 (cell 1, all programs) | .0034 | .0042 |
| 3,000 (cells 2, 3, evaluation half) | .0040 | .0048 |
| 2,000 (cell 1, evaluation half; cells 4-8, 10, 11, all programs) | .0049 | .0059 |
| 1,000 (power cells) | at most .0158 at any rate | |
| 600 (cell 9) | .0089 | .0108 |

A 95th percentile estimated from 2,000 (3,000) calibration programs has a true exceedance rate of .05 with standard error .0049 (.0040). The rate of a calibrated rule carries both errors. For one trigger in cell 1 that is about √(.0049² + .0049²) = .0069. `run.R` computes this joint error by bootstrap (section 6), and `verdict.R` uses it.

## 5. Procedures compared

Notation for one program and one model m (PM or LOO): Δcov, Δcrps, Δlog are the changes in 95% coverage, mean `skill_crps` and mean `skill_log` from the fit to model m. SE_fit is the CR2 SE of the fit's mean skill. SE_pd is the CR2 SE of the **paired difference**: `chk_cr2()` applied to the per-row differences (model m minus fit) over the rows with skill, clustered by source. A ratio with a change of exactly 0 is 0.

**The change in coverage is a whole number of rows.** `run.R` carries it as rows changed (covered rows under model m minus covered rows under the fit) and divides once by the number of scored rows. Every comparison with a calibrated coverage threshold is made in whole numbers: the threshold is k* rows of the n* scored rows of the cell that set it, and a program with d rows changed out of n fires when d × n* > k* × n. (The package's own comparison with .05 uses the difference of the two coverage means; .05 is no whole number of rows in these layouts, so there is no tie.)

- **CUR, the default.** The package's own verdict: `qtp_check(fit, checks = "heterogeneity", B = 0)`, severity of the `tau_sensitivity` and `tau_hindsight` findings. Warn if |Δcov| > .05, or |Δcrps| > 1 × SE_fit, or |Δlog| > 1 × SE_fit, or either mean skill changes sign.
- **Replacement sign rule (register).** For one skill score: the sign of the mean changes **and** the 95% CR2 interval of the mean (mean ± t × SE, Satterthwaite df, as `chk_cr2()` computes them) excludes 0 under one model but not under the other. The rule fires if it holds for `skill_crps` or for `skill_log`.
- **CS.** The current thresholds with the replacement sign rule: |Δcov| > .05, or |Δcrps| > SE_fit, or |Δlog| > SE_fit, or the replacement sign rule.
- **R95, the register's recalibrated rule.** |Δcov| > C, or |Δcrps|/SE_pd > S_crps, or |Δlog|/SE_pd > S_log, or the replacement sign rule. C, S_crps and S_log are 95th percentiles of the null distributions (section 7, step 3), separately for PM and for LOO.
- **RB.** As R95, with the 98.33rd percentiles (1 − .05/3, a Bonferroni split over the three magnitude triggers).

**R95 is expected to fail, and RB is a registered rule.** The register says "set thresholds at the 95th percentile, so that the per-program false-warning rate is .05". Three triggers joined by "or", each at its own 95th percentile, warn in more than .05 of programs unless they always fire together; the whole-check rate lies between .05 and .15, plus the sign rule. So R95 reaches a whole-check rate of at most .075 only if the triggers are almost perfectly dependent. RB is the rule that aims at the register's per-program rate: it bounds the three magnitude triggers together at .05. The replacement sign rule is outside that bound and adds its own rate. Section 7 judges both rules on the whole check and prints the per-trigger reading as a pre-specified alternative.

**Secondary rules (reported only, no new programs).** They show whether a rule of another form would carry over to other layouts. They never change a branch.

- **M95, MB: the proposed defaults** of section 8. R95 or RB with each threshold rounded up to two significant digits and one skill threshold (the larger of the two rounded ones). The rounded coverage threshold is a share, compared with d/n with a tolerance of 1e-9.
- **S95, SB: scaled coverage.** As R95 or RB, but the coverage trigger is |Δcov| / SE_pd(coverage) > its percentile. SE_pd(coverage) is `chk_cr2()` on the per-row differences of the coverage indicator over the scored rows, clustered by source.
- **G95, GB: paired SEs clustered by relation.** All three changes are divided by the CR2 SE of the paired difference clustered by relation instead of source (all rows of a relation share the change in tau). The sign rule is unchanged.
- **R95 and RB without one deciding cell.** The thresholds are the largest percentile of the two other deciding cells. Three versions (without cell 1, 2 or 3). They show how much one design decides.

All scoring uses the package's functions. For the paired SEs the rows of each rescored model are needed, which `check_tau_sensitivity()` does not return. `run.R` therefore calls `tau_rows()`, `score_rows()`, `tau2_estimate()` and `chk_cr2()` itself, with the LOO loop copied from lines 1286-1296. In every program it requires that its program means equal the package's `tau_sensitivity` table and that the five triggers recomputed from them give the package's severity.

**Percentile.** The smallest observed value x such that at least the stated share of the programs have a statistic ≤ x (`quantile(type = 1)`). The share of calibration programs above a threshold is then at most .05. Ratio thresholds are cut to 12 significant digits before they are applied and written, so `cells.csv` holds exactly the numbers that were applied; coverage thresholds are written as rows and scored rows.

**Calibration and evaluation halves.** Thresholds are estimated from the calibration halves of the deciding cells only. In the deciding cells, rates of every calibrated rule are computed on the evaluation halves, so no program both sets a threshold and is judged by it. All other cells give no threshold: their percentiles and their rates of the calibrated rules use all programs. Rates of CUR and CS use all programs in every cell.

## 6. Metrics

**Primary (used by the decision rule), per cell and per check (PM, LOO):**

- warning rate of CS, R95 and RB (false-warning rate in null cells);
- 95th and 98.33rd percentiles of |Δcov|, |Δcrps|/SE_pd and |Δlog|/SE_pd in the calibration half (deciding cells);
- the validity quantities of step 0.

**Secondary (reported only):**

- the rate of each single magnitude trigger of R95 and RB;
- the warning rates of the secondary rules of section 5, and their thresholds;
- mean z² and 95% coverage under the true τ (oracle), the fit, PM and LOO; the paired differences from the oracle; the mean signed changes;
- the number of "missed flips" of each rule: programs in which the sign of a mean skill changes, both CR2 intervals of that skill exclude 0, and the rule gives no warning (counted over the programs on which the rule's rate is computed);
- warning rate of CUR, and of each of its five triggers; the share of programs in which only a sign trigger fires;
- rate of the replacement sign rule and of its inclusive variant ("... excludes 0 under at least one model");
- the share of programs in which the fit's CR2 interval of the mean skill excludes 0;
- 95th percentiles of |Δcrps|/SE_fit and |Δlog|/SE_fit over all programs (the current yardstick; the criterion of the register's entry CHA-063);
- percentiles of every statistic of the secondary rules;
- the rate at which either check warns;
- power: the warning rate in each power cell minus the rate of the same rule in the matched null cell;
- **the register's power criterion.** A scored row is "off" when its fit tau differs from its true τ by 50% or more (|τ̂/τ − 1| ≥ .5; for τ = 0, τ̂ > 0). A program meets the criterion when at least half of its scored rows are off. It is "high" when the mean relative error of the fit tau over its scored rows (those with τ > 0) is positive, and "low" otherwise. Warning rates of CUR, CS, R95 and RB are reported for criterion programs, for the others, and by direction, in every cell;
- **the same without a fixed share.** In each cell, the "top decile" is the set of programs whose share of rows that are off is at or above the cell's 90th percentile of that share. Warning rates in the top decile and in the rest.

**Monte Carlo error.** The unit is the program.

- Rates: √(p(1 − p)/N). Means: SD/√N. Percentiles: the SD over 200 bootstrap resamples of the programs within the cell. These are the conventions of the earlier validation study (`studies/sim2-validation/PROTOCOL-AMENDMENT.md`, section 7).
- **Joint MC SE of a calibrated rule's rate.** The binomial SE takes the thresholds as given. The joint SE does not: 200 bootstrap replicates; in each, the calibration half and the evaluation half of every deciding cell and the programs of every other cell are resampled with replacement, the pooled thresholds are recomputed from the resampled calibration halves, and every rate is recomputed. The joint SE is the SD over the replicates. `cells.csv` has both (`_mcse` given the thresholds, `_mcsej` joint).
- The MC SE of a power difference: for CUR and CS, √(SE₁² + SE₀²); for calibrated rules, the SD of the difference over the same bootstrap replicates (the two rates share the thresholds).

## 7. Decision rule

**The register's rule (binding):** "Run a simulation on the TPB design and the s3 regular design under a correctly specified model (1,000 programs each). Compute the null distribution of |delta coverage|, |delta skill|/SE_CR2(paired difference) and the sign-change rate for PM-versus-DL and LOO rescoring. Set thresholds at the 95th percentile, so that the per-program false-warning rate is .05. Replace the sign rule with 'the sign changes and the CR2 interval of the skill excludes 0 under one model but not the other'. Check power on programs whose true tau differs from the DL estimate by 50% or more."

**Operational form.** `verdict.R` applies it to `cells.csv` of a full run. The two checks (PM = `tau_sensitivity`, LOO = `tau_hindsight`) are decided separately.

- **Deciding cells:** 1, 2 and 3 (the register's two designs; the regular design under both commitment models).
- **Transfer cells:** 4 to 7, 10 and 11. These are the other correct-model cells fitted in relation mode, the mode in which both checks run and from which the thresholds come.
- **One criterion for every rule (CS, R95, RB).** A rule **holds** in a cell if its false-warning rate there is at most .075. That is the upper edge of the band [.025, .075] (Bradley, 1978; the band of the earlier validation study, `studies/sim2-validation/SUPPLEMENT-REVIEWS-ARM.md`, section 4).
- **Why only the upper edge.** The earlier study used both edges for one test with one nominal level. Here the null is a family of layouts and one threshold must serve all of them. A threshold that is right in the layout with the largest percentile is conservative in the others; step 3 builds the thresholds that way. So "the false-warning rate is .05" can only mean "at most about .05 in every correct-model layout". A rate below .025 is printed as "conservative in this design" for every rule alike. It fails no rule. What a conservative rule costs is read from the power in step 4.
- **Monte Carlo error.** As in the earlier study, the point estimate decides and its MC SE is printed. A rate within 3 MC SEs of .075 is marked "not separated from .075 by Monte Carlo error" without changing the branch. For R95 and RB the joint MC SE is used (section 6). If this mark appears on R95 or RB in a deciding or transfer cell, the verdict adds that the step from one rule to the next is not separated; both threshold sets are always printed.

**Step 0. Validity.** The results are interpreted only if all of these hold in every cell; otherwise the verdict is INVALID and names the cell (rule R0 of the earlier study's reviews arm):

- the file holds the 15 cells of section 4, with their layout, commitment, true τ, tau mode, contamination, c and matched null cell; every cell has its planned number of programs, and every program finished without error;
- the reconstructed program means equal the package's table (largest difference ≤ 1e-9), and the recomputed current rule equals the package's severity in every program;
- every program has the scored rows and the rows with skill of its layout (324 and 322 in the TPB layout; 139 and 139 with commitment F and 148 and 139 with commitment X in the regular layouts);
- in null cells: oracle 95% coverage is within 4 MC SEs of .95, oracle mean z² within 4 MC SEs of 1, and oracle mean `skill_crps` within 4 MC SEs of its analytic expectation (3.5). ("Analytic expectations within 4 MCSE": `PROTOCOL-AMENDMENT.md`, section 8.);
- each deciding cell has a calibration half and an evaluation half of half its programs; every rate of CUR and CS rests on all planned programs of its cell, and every rate of R95 and RB, and of their single triggers, on the evaluation half (deciding cells) or on all planned programs (other cells);
- the rates of CS, R95 and RB and their MC SEs are present in every deciding and transfer cell;
- each pooled threshold in `cells.csv` equals the largest of the three deciding cells' percentiles, and each coverage threshold is a whole number of rows of the cell that set it.

A program in which `qtp()` or `qtp_check()` gives a warning other than `qtp()`'s own issue summary is not an error and not a validity failure. The number of such programs is printed per cell, and `failures.csv` holds the first message of each.

**Step 1. Sign rule.** The register says to replace it, so the replacement sign rule, in the register's wording, is part of every rule below (CS, R95, RB) and of every outcome. No result changes its wording. For the rule adopted for each check (after UNRESOLVED: R95 and RB both), the number of missed flips (section 6) is printed for every cell. If it is above 0 in any cell, the verdict adds: "the register's wording misses reversals in which both intervals exclude 0". That line is a report for the maintainer and changes no branch.

**Step 2. Do the current thresholds stay?** For each check:

- **STAY** if CS holds in each deciding cell and each transfer cell (all programs).
- **MOVE** otherwise (one cell is enough).

**Step 3. Where do they move?** Only after MOVE. For each of the three statistics, the threshold is the **largest** of the three deciding cells' calibration-half percentiles. So when the designs disagree, the false-warning rate of each trigger is at most .05 in every deciding design.

- **R95** is adopted if it holds in each deciding cell (evaluation half) and each transfer cell (all programs).
- Otherwise **RB** is adopted if it holds in each of them.
- Otherwise the check is **UNRESOLVED**. If RB holds in the three deciding cells but not in a transfer cell, the verdict reads "UNRESOLVED (layout-dependent)": thresholds of this form do not carry over to other layouts. If RB fails in a deciding cell, it reads "UNRESOLVED": no rule of this form has the register's false-warning rate.

**Step 4. Power.** The register sets no power requirement, so power does not change steps 2-3. For the rule adopted for each check (after UNRESOLVED: R95 and RB both) and for CUR:

- in each power cell, the rule **detects** the contamination if its warning rate exceeds the rate of the same rule in the matched null cell by more than 3 MC SEs of the difference (rules R2 and R5 of the earlier study's reviews arm; the MC SE of section 6);
- in every null cell, the warning rate among criterion programs (section 6) is printed beside the rate among the others, with the label "higher" when the difference exceeds 3 combined MC SEs. This is the register's "power on programs whose true tau differs from the DL estimate by 50% or more", read literally. Where no program meets the criterion, the line says so;
- in every null cell, the same comparison for the top decile against the rest.

**Step 5. Prequential cells.** Cells 8 and 9 are fitted in another tau mode (`tau_hindsight` is skipped there). For `tau_sensitivity`, the rate of the adopted rule is printed with the mean z² of the fit and of PM, in the words "warns in x of correct-model programs; in this layout the fit's mean z² is a and PM's is b". A rate above .075 is a limitation for the help text; it does not change steps 2-3.

**Two questions that only the maintainer can settle, and how the verdict handles them.** `verdict.R` prints four readings for each check. Reading A is the verdict. B, C and D are pre-specified, printed in full, and never binding.

- **A (binding).** Transfer cells 4-7, 10 and 11; R95 and RB judged on the whole check. This follows the register to the letter: every warning under a correctly specified model is false, and the false-warning rate is per program.
- **B.** As A, but the transfer cells are 4-7 only. Cells 10 and 11 are the layouts with precise rows, in which the DL fit is expected to be miscalibrated under the correct model (3.1, 3.4). Under B a warning there is not counted as false.
- **C.** As A, but R95 is adopted when each single magnitude trigger holds (at most .075) in each deciding and transfer cell. This is the wording of the companion entry CHA-062 ("set each threshold at its 95th null percentile").
- **D.** B and C together.

If the four readings give the same branch, the two questions do not matter for this run. If they differ, the verdict says so and names the ruling that is needed (section 9).

**Two readings of the band (added 2026-12-18, make-ready pass; the maintainer rules before the run which one binds).** The register asks for a per-program false-warning rate of .05. The rule above reads the band [.025, .075] one-sidedly. A second, two-sided reading is pre-specified beside it:

- **One-sided reading** (the criterion stated above). A rule holds in a cell if its false-warning rate is at most .075. A rate below .025 is labelled "conservative in this design" and fails nothing. `verdict.R` prints the outcome of this reading as the VERDICT of each check.
- **Two-sided reading.** A rule holds in a cell only if its rate lies inside [.025, .075], edges included. Steps 2 and 3 are applied unchanged otherwise: the same deciding and transfer cells, the same order (CS, then R95, then RB), the same outcomes, the same readings A to D. So a rule that is conservative in one cell is not adopted there: if RB lies below .025 in a deciding cell the check ends UNRESOLVED; if it lies below .025 only in a transfer cell, UNRESOLVED (layout-dependent).
- In both readings the point estimate decides. For every deciding and transfer cell and each of CS, R95 and RB, `verdict.R` prints whether the rate lies below, inside or above [.025, .075] and whether it lies within 3 MC SEs (the joint MC SE for R95 and RB) of .025 or of .075. That mark changes no branch.
- `verdict.R` prints the two-sided outcome of each check on its own line ("two-sided reading: ..."), for readings A to D, and writes both readings to its record file (`verdict.csv`, section 10) as separate fields. The two-sided reading never alters the one-sided verdict that `verdict.R` prints.
- **The maintainer rules before the full run which reading binds**, and writes the ruling with its date into the register entry. Without a ruling the one-sided reading binds, as written above. If the ruling is for the two-sided reading, the line "two-sided reading" (under the reading A to D that the other rulings select) is the verdict; `verdict.R` needs no change for that. Why the one-sided reading was written first is said in section 11, item 1; the earlier validation study used both edges.

**Every outcome.** Per check: STAY; MOVE to R95; MOVE to RB; UNRESOLVED (layout-dependent); UNRESOLVED. Each comes with the register's sign rule, a count of missed flips, a detects / does not detect label per power cell, the calibration of the fit beside every rate, the branch under readings B, C and D, and the branch under the two-sided reading. INVALID replaces all of them. The two checks may end in different branches (section 8, "Split result").

## 8. What each outcome would change in the package

Proposals. The maintainer decides.

- **In every valid outcome.** Replace the two sign triggers (R/check.R, line 1767) by the register's replacement sign rule. State the measured false-warning rates and power in the help text (R/check.R, lines 86-94). Record the test as the warrant of CHB-016.
- **CHA-063 and CHA-062.** This run does not apply the registered tests of those entries. CHA-063 has its own criterion ("check that 1 lies at or above its 95th percentile" of |change in skill| / SE of the fit's mean); `verdict.R` prints that percentile against 1 for each deciding cell and check, and only that line is to be recorded for CHA-063. CHA-062 names other factors (k 3 to 30, τ 0 to .3, 1 to 10 rows per source) and is not tested here.
- **Missed flips above 0.** The maintainer may consider the inclusive wording ("the sign changes and the interval excludes 0 under at least one model"). It is outside the register's rule. Its false-warning rate is the adopted rule's rate plus the share of missed flips; the rate of the inclusive sign rule alone is in `cells.csv`.
- **STAY.** `sens_coverage = .05` and `sens_skill_se = 1` remain, with the SE of the fit's mean as yardstick.
- **MOVE to R95 or RB.** `check_tau_sensitivity()` keeps the rescored rows, so that `check_run()` can scale each skill change by the CR2 SE of the paired difference (lines 1749-1750 and 1765-1766). New defaults: the adopted thresholds, rounded up to two significant digits, with one skill threshold for both scores (the larger). The rates of exactly this rounded rule are in the run (rules M95 and MB), and `verdict.R` prints them. If the rounded thresholds of the two checks differ, `tau_hindsight` gets its own threshold entries.
- **UNRESOLVED, of either kind.** The check reports its numbers as a note, not a warning, until another statistic is tested. The secondary rules S and G of this run are the first candidates; CHA-062 names a paired cluster bootstrap test of the change. A new rule needs its own pre-specified test.
- **Split result** (for example STAY for PM and MOVE for LOO). Each check follows its own outcome, which needs separate threshold entries.
- **A rule that does not detect a contamination.** The help text says so: the check then cannot be relied on to notice a DL tau that is 50% off in that situation.
- **A transfer or prequential cell above .075** (it can occur with an adopted rule only in cells 8 and 9, or under readings B and D). The help text names the layout and gives the numbers: "warns in x of correct-model programs; in this layout the DL fit's mean z² is a and PM's is b". It does not say that the thresholds "are not calibrated" there: where the fit's mean z² is far from 1, the warning describes the fit correctly.
- **The readings differ.** Nothing is changed in the package until the maintainer has ruled on the question that separates them (section 9).
- **INVALID.** Nothing changes; the failure is fixed first (in `run.R`, or reported as a package defect with the cell and replication).

## 9. Limits

- **What a false warning of `tau_sensitivity` is (needs the maintainer's ruling).** The register counts every warning under a correctly specified model as false, and reading A follows it. But a correct model is not a null for what `tau_sensitivity` reports. Where the SEs are very unequal (the TPB layout, cells 10 and 11), the DL fit is itself miscalibrated under the correct model and PM is not, so the scores really do change with the estimator. A warning there is a correct statement, and the register's own power criterion asks for it. Reading A can therefore end in "UNRESOLVED (layout-dependent)" for a check that behaves sensibly. Reading B answers the question the other way for cells 10 and 11. The TPB cell stays a deciding cell under both readings, because the register names it; the rules "without cell 1" show what it contributes. The ruling is: is a `tau_sensitivity` warning false when PM is closer to the oracle than the fit?
- **Which rate the 95th percentile controls (needs the maintainer's ruling).** The register's sentence has two halves that three triggers cannot both satisfy (section 5). Reading A takes "per-program false-warning rate" as binding; reading C takes "thresholds at the 95th percentile" as binding.
- **What a false warning of `tau_hindsight` is.** A convention as well. Hindsight exists under every model: with few rows per relation, a row always informs its own tau, and the LOO change has a non-zero mean under every correct model. The test measures how often the check fires when nothing is wrong with the model; whether it should fire for small-sample hindsight alone is for the maintainer.
- **The interval of the sign rule is not a 95% interval here.** The scores of the rows of a relation share the commitment and the reference pool, and the CR2 SE is clustered by source. So SE_fit is not the sampling SE of the mean skill, and the fit's "95%" interval excludes 0 more often than .05 where the expected skill is exactly 0 (cells 3, 6, 7; the rate is in `cells.csv` and is printed). The same holds for SE_pd: all rows of a relation share the change in tau. The ratios |change|/SE_pd are statistics with a simulated null distribution, not t statistics. Rule G shows what clustering by relation changes. That the package's CR2 SE of the mean skill understates its sampling SD under this model is an observation about the package, outside this test (NOTES.md).
- **RB bounds only the three magnitude triggers.** The sign rule's rate comes on top.
- **The null and the power criterion overlap.** Under a correct model the DL estimate is sometimes 50% off by chance, often so in layouts with precise rows. Both views are reported. With the fixed share of one half, few or no programs of the deciding cells may meet the literal criterion; the top-decile comparison does not depend on that share.
- PM and DL are both 0 exactly when Cochran's Q ≤ k − 1. A DL estimate of 0 can therefore never be detected by the PM comparison.
- **Three deciding designs and six transfer cells are not all layouts.** The statistics are not pivotal: their null distributions depend on the layout. An absolute coverage threshold also depends on the number of scored rows (139 or 148 and 324 here): k rows of 139 are a larger share than the same k rows of 324. Not covered: programs with fewer than about 100 scored rows, sources with correlated estimates, other numbers of relations.
- **Generator choices.** Cell 3 uses a commitment type that the bundled sheet does not have. The TPB truth is one set of plausible values (the PM estimates of the bundled sheet), not the truth about that literature; no cell uses a DL-based truth. The rules without one deciding cell show how much each design decides.
- Two contaminations, both built on precise rows, and one direction each. Other failures of DL (skewed or heavy-tailed effects, misreported SEs) are not tested. No twin cell exists for the TPB layout.
- Only `qtp()` fits with DL tau, `commitment = "provided"`, `holdout = "source"` and `reference = "cumulative"`. Fits with a supplied tau (where PM in relation mode is compared with the supplied value) are not simulated. Prequential fits are reported and do not decide.
- The CR2 interval of the replacement sign rule is the 95% interval (the default `level` of `qtp_check()`), with the Satterthwaite degrees of freedom of `chk_cr2()`. The register names no level; other levels are not simulated.
- STAY can hold although one trigger alone is far from .05, because step 2 reads the whole check. The rates of the single triggers are printed.
- A percentile from 2,000 to 3,000 programs fixes the false-warning rate of one trigger to about ± .01. The step from R95 to RB can depend on Monte Carlo error; the joint MC SE and the "not separated" mark show when.

## 10. Run plan

- **Full run.** 15 cells, 34,600 programs (section 4). Base seed 1601601.
  `Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10`, then `Rscript verdict.R --out=<out>`.
  Resumable by cell and, within a cell, by part (20 programs in the TPB layout, 50 in the regular layouts).
- **Pilot.** The same 15 cells with 6 to 30 programs each (246 programs), base seed 9901601, 2 cores. Its only purposes are to exercise the code and to time it. `verdict.R` refuses its output.
- **Seeds.** L'Ecuyer-CMRG. Cell *c* uses stream *c* of the base seed; replication *r* uses substream *r* of the cell's stream. A program draws random numbers only to generate its data. The bootstraps use fixed Mersenne-Twister seeds (in `manifest.txt`).
- **What `run.R` reads from the repository.** (1) `DESCRIPTION`, `NAMESPACE` and the files under `R/`, through `pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)` on the master and on every worker (the test helpers are not sourced), and once more as bytes for the hash below. (2) `inst/extdata/tpb.csv`. (3) Through git, read only: the commit and the state of the working tree. Nothing else. It writes only under `--out` and refuses an `--out` inside the repository before it creates anything.
- **The package source is fixed by hash.** `run.R` stops unless the md5 of `tpb.csv` is the one of 3.2 and the hash of `DESCRIPTION`, `NAMESPACE` and `R/` (carriage returns removed) is **3d5437feb034eb179f6e151854a8afdc**, the value at commits e0c31f2 to 5ae7789. If the package has changed, the protocol is amended first (its line references and sizes may no longer hold), and the run is started with `--accept-code=<new hash>`, which the manifest records.
- **Provenance.** Every part file and every cell file stores a fingerprint (the md5 of `run.R`, the source hash, the md5 of `tpb.csv`, mode, base seed, R version) and the invocation that computed it. A part or cell with another fingerprint is never reused; the run stops and names the file. An unreadable part is recomputed; an unreadable cell file stops the run. `manifest.txt` gets one block per invocation and a closing block with a per-cell table and the md5 of `cells.csv`. `cells.csv` holds no timing (that is in `timing.csv`), so two runs of the same fingerprint give the same file, byte for byte. An invocation that finds nothing to do changes no result file.
- **The verdict is tied to the run (make-ready pass, 2026-12-18).** `cells.csv` ends with five columns: `run_md5` (md5 of the `run.R` that wrote it), `base_seed`, `code_hash` (the source hash above), `tpb_md5` and `fingerprint`. Each manifest block also records the md5 of `protocol.md`, `verdict.R` and `crosscheck.R` beside `run.R` when the invocation started, the command line, the machine and the part size. `verdict.R` pins the md5 of the present `run.R`, the full-run base seed 1601601, the source hash and the md5 of `tpb.csv`; it refuses (exit 2, no verdict) a `cells.csv` whose columns differ from these, and, when `manifest.txt` lies beside `cells.csv`, one whose manifest names another `run.R` md5 or another `cells.csv` md5. `verdict.R` prints its own md5 and that of `protocol.md`. It writes one file, the verdict record `verdict.csv` beside `cells.csv` (fields: provenance, validity, the branch of each check under every reading, and per cell and rule the rate, its MC SE, the one-sided status and the two-sided position and mark).
- **Sizes.** Section 4's sizes were set on 2026-12-11 from single-process timings of one program per layout, before any result existed: about 0.6 s (regular), 1.6 s (regular, prequential), 2.8 s (TPB) and 4.5 s (TPB, prequential).
- **Measured pilot time (timing only).** Two pilots of 246 programs on 2 workers, on a machine that other jobs were using. Per program, first pilot (before the repair) and second pilot (after it): regular layouts with relation tau 0.79 and 0.47 s (cell means 0.36 to 1.85 s over both); regular prequential 1.72 and 1.65 s; TPB with relation tau 3.8 and 3.1 s (2.4 to 4.4 s); TPB prequential 3.9 and 3.7 s. Summed over programs: 287 s and 208 s. The repair added six small computations per program; the second pilot was faster because the machine was less busy.
- **Projection of the full run.** 27,000 regular programs with relation tau, 2,000 regular prequential, 5,000 TPB with relation tau, 600 TPB prequential. At the second pilot's means: 9.4 core-hours; at the first pilot's: 12.8 core-hours. So about **1.0 to 1.3 hours on 10 cores**; with every class at its slowest pilot cell, 2.2 hours. Start-up (loading the package on each worker) takes about a minute, and the final tables 1.2 minutes (measured at full size on stand-in data). This is inside the 4-hour aim, so no cell and no replication is cut.

## 11. Changes after review

Two independent reviews (statistical validity; code and reproducibility) were made on 2026-12-18, before any full run. The first version of the files is kept in `before-repair/`. The amended rule was fixed in `run.R` and `verdict.R` before the second pilot; the text of this protocol was brought into line with that code afterwards (NOTES.md, section 1). The reviewer's mini-run is described in the header; its numbers are not used anywhere in this protocol, in `run.R` or in `verdict.R`.

**Changes to the decision rule (section 7).**

1. **One criterion for every rule.** Before: the current thresholds (CS) were rejected by a two-sided band [.025, .075], while R95 and RB were accepted by "at most .075". The adopted rule could then fail the test that had removed the current thresholds. Now every rule "holds" at a rate of at most .075, and a rate below .025 is printed as conservative for every rule. Reason for the upper edge: the pooled threshold is the largest percentile over the designs, which is conservative by construction wherever the designs differ; a two-sided test of such a threshold could not be passed. *This choice can decide the verdict.* With the two-sided band for every rule, a conservative RB would end in UNRESOLVED instead of MOVE to RB.
2. **Transfer cells.** Before: the null cells 4 to 11 were reported and could not stop a rule from being proposed as a package default. Now a rule must also hold in cells 4-7, 10 and 11, and the new outcome "UNRESOLVED (layout-dependent)" exists. Reason: a default is used in every layout, and the statistics are not pivotal. *This choice can decide the verdict*, in particular through cells 10 and 11; see the next item.
3. **The meaning of a false warning in cells 10 and 11** is left to the maintainer and is not decided by this repair. The binding reading A follows the register's definition. Reading B is printed beside it.
4. **R95 and RB.** RB is now called a registered rule, and the protocol says that R95 is expected to fail the whole-check test. The per-trigger reading of the register's sentence is printed as reading C. The binding reading is unchanged.
5. **Monte Carlo error of R95 and RB.** A joint MC SE (thresholds and rates resampled together) replaces the binomial SE in the "not separated" mark. The reviewer suggested 2 joint SEs; the protocol keeps the earlier study's 3 MC SEs, so that no new number enters.
6. **Power.** Detection uses the MC SE of the difference, with the shared thresholds resampled. A top-decile comparison is added beside the register's literal criterion, which may be met by no program in the deciding cells.
7. **Step 0** is stricter: the design columns, the number of programs behind every rate, and the form of the coverage thresholds are checked.

**Changes to the design and the metrics.**

8. No cell, no size and no seed changed. The per-program numbers that the first version computed are unchanged (checked against the first pilot: identical in every shared column).
9. New per-program numbers: the change in coverage in whole rows; paired SEs clustered by relation.
10. New secondary rules, reported only: the proposed defaults (M), scaled coverage (S), relation-clustered SEs (G), and R95 and RB without one deciding cell.
11. New printed numbers: the calibration of the fit, PM and LOO beside every rate; which cell set each threshold; the fit's interval exclusion rate in cells 3, 6 and 7; the criterion of CHA-063.

**Changes to the text.**

12. Sections 3.1 and 9 no longer say that the CR2 SE "only reflects the layout's cluster sizes". The scores of a relation's rows are dependent, and the interval of the sign rule is not a 95% interval here.
13. Section 8 no longer records the test as the warrant of CHA-062 and CHA-063, and no longer says "the thresholds are not calibrated" of a layout in which the fit itself is miscalibrated.
14. Section 9 names the two rulings, the uncovered small programs, and the generator choices.

**Changes to the code (no effect on the design).**

15. The coverage change is carried as rows and compared in whole numbers. Before, the same number of rows could appear as two different doubles, and programs exactly at the threshold could fire or not by rounding noise.
16. Fingerprints per part and per cell; an append-only manifest; the source hash; timing moved out of `cells.csv`; unreadable parts recomputed; the output folder checked before anything is created; git queried without touching the index; the test helpers no longer sourced.

**Not done.** A secondary TPB cell with DL-based truth (the reviewer marked it optional; it would add about 1.7 core-hours and is named in section 9). The reviewer's "2 joint SEs" (item 5).

**Make-ready pass, 2026-12-18 (no change to the design, the thresholds, the deciding cells or the one-sided rule).**

17. Section 7 states the two-sided reading of the band beside the one-sided one and says that the maintainer rules before the run which binds. `verdict.R` prints and records it; it does not alter the one-sided verdict.
18. `run.R` writes its own md5, the base seed, the source hash, the md5 of `tpb.csv` and the fingerprint into `cells.csv`, and the md5 of `protocol.md`, `verdict.R` and `crosscheck.R`, the command line, the machine and the part size into each manifest block. The per-program numbers and every earlier column of `cells.csv` are unchanged (pilot checked column by column). `verdict.R` refuses output of another `run.R`, seed, package source or sheet, and writes its record file `verdict.csv` (section 10).
