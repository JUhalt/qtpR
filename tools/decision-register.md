# Decision register (2026-12-11)

*Note, 2026-12-11:* counts quoted from the TPB data in this register (for example 340 scored rows) were computed before the second round of data corrections; the sheet now has 338 scored rows (324 before the label changes of 2026-12-18).

The rule for this project: no default, threshold or method choice counts as settled unless it is documented in the literature or tested by our own simulation. This register lists every such choice in the package code and says what each one currently rests on.

**How it was built.** Eight readers went through `R/` and listed each default argument, numeric threshold, fixed rule and design choice (414 in all). For each, a researcher looked for a warrant and proposed a test where one was missing. Two independent checkers then tried to refute every warrant. A completeness pass found 30 more choices, mostly design choices that are not a single line of code; these are listed at the end and have not been researched yet.

**The full register** is [`decision-register.csv`](decision-register.csv): one row per choice, with its location, value, what it controls, the warrant, whether the source supports the exact value, the checkers' notes, the gap and a proposed test. This page is a summary.

## Warrant types

- **literature**: a published source supports the choice.
- **own_simulation**: one of the project's simulations (mainly `studies/sim2-validation`) tested it.
- **derivation**: it follows from algebra or from the definition of the quantity.
- **convention**: a common default (such as .05 or a 95% interval) with no evidence that this value is better than its neighbors.
- **mixed**: parts of the choice rest on different kinds of warrant, or the two checkers classified it differently.
- **none**: no warrant was found.

A warrant for the method is not always a warrant for the number. The CSV column `supports_exact_value` says whether the source supports the exact value used.

## Counts

| Area | literature | own_simulation | derivation | convention | mixed | none | Total |
|---|---|---|---|---|---|---|---|
| **SCO** Scoring (HQ/TQ, CRPS and log score, tau, conversions) | 11 | 2 | 15 | 11 | 6 | 6 | 51 |
| **PRG** Program fit: `qtp()` and its summaries | 10 | 1 | 6 | 20 | 5 | 7 | 49 |
| **CHA** Assumption checks, first half of `qtp_check()` | 16 | 1 | 28 | 25 | 4 | 19 | 93 |
| **CHB** Assumption checks, second half, and their printing | 18 | 1 | 17 | 13 | 1 | 7 | 57 |
| **REV** Reviews as checkpoints: `qtp_reviews()` | 15 | 7 | 14 | 10 | 6 | 6 | 58 |
| **PRO** Progress tests: `qtp_progress()` | 5 | 11 | 7 | 8 | 2 | 1 | 34 |
| **VWS** Theory versions, samples and workflow helpers | 3 | 4 | 10 | 11 | 5 | 3 | 36 |
| **SIM** Simulation helpers | 5 | 3 | 9 | 5 | 4 | 10 | 36 |
| **All** | 83 | 30 | 106 | 103 | 33 | 59 | 414 |

**Check outcomes.** Both checkers upheld 288 warrants as written. 122 were corrected: at least one checker found the warrant overstated or misclassified, and the register carries the corrected version. 4 are disputed: a checker judged the warrant wrong, so treat those as having none until they are resolved.

**Scratch checks.** 13 warrants cite a quick derivation or simulation that a researcher or checker ran while building the register (column `scratch_check`). Those scripts are kept with the working files, not in this repository. Treat such a warrant as provisional until the check is rerun as a script under `studies/` or `tools/`.

**Priority** (how much the choice can change results or verdicts): 86 high, 166 medium, 162 low.

## Disputed warrants

### SCO: Scoring (HQ/TQ, CRPS and log score, tau, conversions)

- **SCO-011. Missing and blank scoring inputs propagate as unscored rows** (convention; medium priority). Value: An all-NA logical column is coerced to numeric NA. NA values pass through, so the row's scores are NA; there is no imputation and no error. Infinite values stop. Inputs must have length 1 or length(estimate).
  - Gap: Whether unscored rows bias TQ or labels when missingness is related to the result (for example missing SEs in small or non-significant studies) has not been tested.
  - Proposed test: Simulation: on sim2 2b draws, delete estimate or se under MCAR and under MNAR (probability rising with p-value) at 5% and 20%. Metrics: TQ bias, CRPS-skill bias, accuracy-core BA. Decision: if BA drops by more than .02 or TQ is biased by more than 5% under MNAR, make unscored rows a prominent warning in summary() and report the scored share beside every total.
- **SCO-037. Missing values and missing cluster IDs dropped from the SE** (none; low priority). Value: Rows with NA x or NA cluster are removed before the SE is computed. Callers' means (for example R/decompose.R:103) may still include rows with a missing cluster.
  - Gap: In qtp_compare and versions, the mean and n can include rows that the SE excludes, and nothing warns the user.
  - Proposed test: No simulation needed. Unit test: give qtp_compare a cluster with NA and check that mean, n and SE refer to the same rows, either by dropping NA-cluster rows from the mean or by stopping or warning.

### CHB: Assumption checks, second half, and their printing

- **CHB-003. ci_consistency containment rule** (derivation; high priority). Value: An estimate outside [L - ci_tol, U + ci_tol] (ci_tol = .005), or L > U, is serious, one finding per row. Exactly one bound missing gives a single program-level warning; a missing bound is simply skipped in the containment test. Default CI columns are c("ci_lower","ci_upper"). Review fits also check the reviews sheet.
  - Gap: The tolerance does not use the precision actually reported. Legitimately asymmetric or non-Wald intervals (back-transformed, profile-likelihood, or credibility intervals centered on a corrected rho) are not distinguished from column shifts. No test of how often the rule flags correct rows in real sheets with CI columns.
  - Proposed test: Make the tolerance per row: count the decimals d_y, d_L and d_U actually printed and use tol = .5 x 10^-d_y + .5 x 10^-d_bound. Run the current and the rounding-aware rules on every bundled sheet with CI columns (TPB-IB samples and reviews, ITT) and on the pre-#8 McEachan rows. Confirm each flagged row against the source PDF. Keep 'serious' if at least 90% of flags are confirmed errors; otherwise make single-row flags warnings.

### REV: Reviews as checkpoints: `qtp_reviews()`

- **REV-019. few-papers paper_cor flag** (literature; low priority). Value: Flag when paper_cor is estimated from 1 to 4 multi-sample papers (papers > 0 and < 5) and tau_gen > 0
  - Gap: The threshold is arbitrary.
  - Proposed test: Set the threshold from simulation: the number of multi-sample papers at which the SD of paper_cor falls to .15 or less, or at which change_p's size with estimated paper_cor stays in band. Alternatively, always report a bootstrap interval for paper_cor.

## High-priority choices with no warrant

### SCO: Scoring (HQ/TQ, CRPS and log score, tau, conversions)

- **SCO-016. Missing commitment uncertainty scored as an exact point prediction** (none; high priority). Value: delta_se defaults to 0, and NA is replaced by 0
  - Gap: Real data (TPB, ITT, user files) can leave delta_se blank for empirical commitments. They are then scored overconfident, which lowers log-score skill and coverage and can trigger check flags.
  - Proposed test: Simulation: give commitments true but unstated uncertainty u in {0, .05, .10, .20}. Compare NA -> 0, NA -> error/warning, and NA -> imputed (the relation's tau, or the founding SE). Metrics: accuracy-core BA, coverage, sign of mean skill. Decision: if NA -> 0 changes BA by more than .02 or flips the sign of mean skill in more than 5% of programs, require delta_se for non-theory commitments (or warn) instead of defaulting to 0.

### CHA: Assumption checks, first half of `qtp_check()`

- **CHA-044. coverage verdict rule** (none; high priority). Value: "too narrow" if min(p_narrow50, p_narrow95) < cov_p; else "too wide" if p_wide50 < cov_p; else "ok". No adjustment for the two narrow tests or for multiple groups.
  - Gap: There is no correction for two correlated narrow tests or for many groups, and no simulation under shared forecast error.
  - Proposed test: Exact computation, extending size.R to the shared-error null by quadrature over the joint (x50, x95) count, and a simulation in the TPB layout. Factors: n per group (5-100), number of groups (5, 20, 50), loading (0, .5, .8). Metric: per-group and program-level 'too narrow'/'too wide' rates. Decision rule: use cov_p/2 for each narrow test (Bonferroni), or one test of the joint count, so that the per-group rate is at most cov_p; report Holm-adjusted p across groups, or cap at a note unless the Holm-adjusted p < cov_p.

### CHB: Assumption checks, second half, and their printing

- **CHB-016. tau_sensitivity / tau_hindsight trigger** (none; high priority). Value: A warning if |change in coverage_95| > sens_coverage (.05), |change in mean skill_crps| > sens_skill_se (1) x the CR2 SE of the fit's mean skill_crps (clustered by source or paper), the same for skill_log, or the sign of either mean skill changes. Otherwise ok. PM is always tested; LOO only in relation mode (tau_hindsight is skipped for prequential or supplied tau). Mean z^2 is reported but not used.
  - Gap: This check decides whether users are told their conclusions depend on the tau estimator or on hindsight tau, but its false-alarm rate under correct models and its power are unknown.
  - Proposed test: Run a simulation on the TPB design and the s3 regular design under a correctly specified model (1,000 programs each). Compute the null distribution of |delta coverage|, |delta skill|/SE_CR2(paired difference) and the sign-change rate for PM-versus-DL and LOO rescoring. Set thresholds at the 95th percentile, so that the per-program false-warning rate is .05. Replace the sign rule with 'the sign changes and the CR2 interval of the skill excludes 0 under one model but not the other'. Check power on programs whose true tau differs from the DL estimate by 50% or more.

### REV: Reviews as checkpoints: `qtp_reviews()`

- **REV-056. qtp_compare tau** (none; high priority). Value: 0: no between-study heterogeneity
  - Gap: When the two commitments state different uncertainties, the default can silently reverse the log-score verdict and inflates log-gain magnitudes about 14x in the example. The package's own pipeline estimates tau, so the low-level default disagrees with the high-level one.
  - Proposed test: Extend sim2 2c. Factors: true tau in {0, .1, .2}; scored tau in {0, DL, true}; stated SDs (u_a, u_b) in {(0,0), (0,.1), (.1,0), (.05,.15)}; biases from -.15 to .15; new samples per relation in {10, 30, 100}. Ground truth: the sign of the expected gain under the correct predictive distribution (true tau). Metrics: sign agreement of the mean gains, rejection under equal expected loss, and power. Decision rule: if scoring with tau = 0 gives sign agreement below .95, or rejection outside [.025, .075], in any cell with true tau > 0 where DL does not, require tau (pointing to qtp_tau()) or default to a DL estimate with a message.

### SIM: Simulation helpers

- **SIM-012. SE distribution: uniform, i.i.d., unrelated to effect, year or method** (none; high priority). Value: s_i ~ U(se[1], se[2]) independently of true effect, year and method
  - Gap: Neither the package's simulations nor sim2 test qtp_progress when the published literature is biased while the true effect is stable, or when precision rises over time. Bias that fades as samples grow would look like learning, and the README names publication practice as a rival explanation.
  - Proposed test: Add (i) Vevea-Hedges step-function selection (publication weight .2 or .5 for p > .05; the selection design of Carter et al., 2019, doi:10.1177/2515245919847196) and (ii) n growing 5% a year, crossed with a stable true effect. 400 programs per cell. Metrics: p_stable_crps rejection, change_p, the qtp_decompose shares, and the stratum gains by SE tercile. Decision: if rejection exceeds .075, document that the stable-effect test detects change in the published literature rather than in the true effect, and prioritise bias-adjusted references (issue #12).
- **SIM-028. Simulated review sheets are complete and error-free** (none; high priority). Value: pooled_in lists every pooled sample; tau and k always reported; model = 'random'; published value equals the DL recomputation from members
  - Gap: The generator never produces a missing tau (the back-solve path), model 'other' or 'fixed', a missing k (the 'as stated' paths), incomplete or wrong pooled_in, corrected or metric-discrepant reviews, or published values that differ from the members. So no simulation in the repository (sim2 reviews arm, tools/review-simulation.R) tests the calibration of qtp_reviews()/qtp_progress() on these real-data paths, or what qtp_decompose()'s analysis component recovers. The help page does not say the sheets are idealized, and the doc claim 'analysis is about 0' holds only approximately (it is not exactly 0, and is clearly nonzero under outlier exclusion).
  - Proposed test: Add optional error arguments to a copy of the generator, or perturb its output. Factors: (a) drop tau from a share of reviews (0, .5, 1), forcing the back-solve; (b) set model = 'fixed' with a fixed-effect SE; (c) membership error: remove or add a share of members from pooled_in (0, .1, .25); (d) add a published-value error of N(0, (c*SE)^2) with c in {0, .5, 1}; crossed with drift {0, -.01} and the defaults of tools/review-simulation.R (400 programs per cell). Metrics: rejection rate of p_stable_crps and change_p (successive pairs), the analysis component and its z, and tau_star accuracy (back-solved vs true DL tau). Decision rule: the path is fit for use if the null rejection rate stays in Bradley's [.025, .075]. If not, document the limit. Also document on the help page that the sheets are idealized, and that analysis ≈ 0 only because published = DL(members) and the review tau ≈ the relation tau.

## Other high-priority choices

### SCO: Scoring (HQ/TQ, CRPS and log score, tau, conversions)

- **SCO-001. Wald error probabilities for HQ** (mixed; high priority). Value: alpha = 0.05, beta = 0.05, giving U = log(.95/.05) = 2.944 and D = -2.944; each must lie strictly between 0 and 1, and alpha + beta < 1 (so U > 0 > D)
  - Gap: No evidence on how much HQ/TQ results and verdicts change with the threshold, and the labels 'error probabilities' overstate what the per-row decision controls.
- **SCO-002. Evidence score: normal known-SE likelihood ratio of delta against a point zero** (mixed; high priority). Value: L = [y^2 - (y - delta)^2] / (2 s^2), natural log, normal likelihood with s treated as known, computed on the scale of `estimate`; the competing hypothesis is fixed at 0
  - Gap: Which effect scale the likelihood should be computed on is not warranted, and neither is whether a normal known-SE likelihood is adequate for small-n correlations. Results differ by scale.
- **SCO-003. Wald criterion applied per observation, then log ratios summed** (literature; high priority). Value: The criterion is applied to each row before aggregation, and TQ = sum of per-row log ratios. It is not log(sum of LR), and it is not the criterion applied to accumulated evidence.
  - Gap: Witte's two readings give different TQ. A large share of rows can fall in the dead zone, and no source or simulation chooses between the readings.
- **SCO-005. Signed HQ subtracts the observed log ratio, not the criterion** (convention; high priority). Value: hq_signed = L if L <= D (L is negative there), else hq_positive
  - Gap: Signed TQ for degenerating programs depends heavily on which reading is used, and no source settles it.
- **SCO-006. Variance scaling of HQ and BF by s^2** (derivation; high priority). Value: Each scaled column is the score times se^2, the observation's sampling variance only (not s^2 + u^2)
  - Gap: The headline totals of summary() and qtp_aggregate() rest on a scaling with no literature warrant, and the gate makes it an inconsistent score.
- **SCO-014. Normal predictive distribution with additive variance** (mixed; high priority). Value: y ~ N(delta, s^2 + u^2 + tau^2): normal tails, independent additive components, and the target is the observed estimate (its own sampling variance included), not the true effect
  - Gap: Robustness to non-normal true effects, small k, bounded scales and correlated components has not been tested, and scores are confounded with precision across programs.
- **SCO-015. Scoring rules and calibration summaries** (literature; high priority). Value: CRPS (closed form for the normal, effect-size units, lower is better); log score = natural-log predictive density (higher is better); z = (y - delta)/sigma; PIT = Phi(z)
  - Gap: None for the formulas.
- **SCO-020. Heterogeneity estimator for scoring: DerSimonian-Laird truncated at zero** (literature; high priority). Value: tau^2 = max(0, (Q - (k-1)) / (W - sum(w^2)/W)) with w = 1/s^2; tau = sqrt. The internal defaults are never relied on, because callers always pass method.
  - Gap: The tau behind every accuracy and skill score uses an estimator the literature disfavours, especially with few rows per relation or very unequal SEs.
- **SCO-029. Random-effects pooling with plug-in tau** (derivation; high priority). Value: Weights 1/(s^2 + tau^2), mean = weighted mean, variance = 1/sum(w). The uncertainty in tau is ignored, and there is no Hartung-Knapp or t adjustment.
  - Gap: sim2 covered only tau = 'relation' (RESULTS.md, Scope), so the prequential plug-in and small-k behaviour of the reference (and of the studentized leave-one-out residuals in qtp_check) are unvalidated. In the check above, the reference undercovers badly with few earlier rows.
- **SCO-030. Reference forecaster: cumulative meta-analysis of earlier evidence in the same relation** (literature; high priority). Value: For each row, a random-effects pool of the rows in the same relation (group) that callers flag as evidence (`use`), with non-missing estimate and se and an earlier year. NA when there is no earlier row or tau is NA. Default 'cumulative'; the alternative is 'none'.
  - Gap: Rows whose reference rests on 1-3 earlier rows get an overconfident reference (SCO-029, check C). They are scored with the same weight as well-supported rows, which can inflate skill early in a programme. No alternative reference (for example a naive domain mean or a no-pooling last estimate) was compared.
- **SCO-032. Reference forecaster's predictive spread** (derivation; high priority). Value: Uses the target row's own tau (not one estimated from the prior rows) and treats the pooled mean's SE as its delta_se. Predictive variance = s^2 + 1/sum(w) + tau_i^2.
  - Gap: No test of whether misestimated tau (DL bias, prequential noise) shifts mean skill systematically, and so whether it creates spurious progress or regress.
- **SCO-033. Commitment SD includes the anchor's share of tau^2** (derivation; high priority). Value: commitment_sd = sqrt(u^2 + anchor_tau_share * tau^2), with u = 0 when NA and commitment_sd = NA when delta is NA
  - Gap: The 1/k rule for provided anchors, and the double-counting risk when the user's delta_se already includes tau (for example a published RE SE), are untested. Plug-in tau adds noise.
- **SCO-034. Skill as a score difference** (derivation; high priority). Value: skill_log = log_score - ref_log_score; skill_crps = ref_crps - crps. Positive favours the commitment. Skill is a raw difference, not a relative skill score such as 1 - CRPS/CRPS_ref.
  - Gap: None for propriety. Interpretation: raw CRPS skill is in effect-size units, so it is not comparable across scales. The README already warns that log skill can be dominated by one outlier.
- **SCO-035. Cluster-robust SE of a mean** (own simulation; high priority). Value: sqrt(g/(g-1) * sum over clusters of (sum of x - mean(x))^2) / n: a CR1-type small-sample factor g/(g-1) without an (n-1)/(n-p) term, used with normal reference inference
  - Gap: sim2 clusters were balanced, while real programmes have very unequal paper and source sizes. Decomposition and summary SEs are printed without a t reminder, so users may apply ±1.96.
- **SCO-038. Fisher z as the analysis scale for correlations** (literature; high priority). Value: estimate = atanh(r), with no small-sample bias correction of r. NA r is kept as NA.
  - Gap: In programmes with many small samples (n < 20), the z bias of about .02-.035 is systematic and may tilt skill slightly toward commitments that overstate |r|. This was not tested in sim2, which generated estimates directly on the z scale.
- **SCO-039. Fisher z sampling SE and minimum n** (literature; high priority). Value: se = 1/sqrt(n - 3); n <= 3 stops with an error; a missing n gives NA se
  - Gap: None material. At n = 10 with rho = .6, 1/(n-3) overstates the variance by about 4%, which is conservative.

### PRG: Program fit: `qtp()` and its summaries

- **PRG-010. anchor_tau_share: share of tau^2 carried by a commitment taken from the data** (derivation; high priority). Value: 'earliest': sum(w^2)/(sum w)^2, which is 1 for a single founding estimate. 'provided', non-theory, with at least one anchor ID among sources reporting the relation: 1/k for k anchor IDs. Otherwise 0 (theory-derived, external or unmatched).
  - Gap: The 1/k rule for unequally weighted multi-anchor commitments. Counting unmatched IDs in k. Every TPB scored row uses share 1 (work/program-fit/k2.out).
- **PRG-011. holdout = 'source' by default** (literature; high priority). Value: 'source' (alternatives 'later', 'none')
  - Gap: 'source' versus 'later' as the default has never been tested. sim2 cannot separate them.
- **PRG-019. tau = 'relation' by default** (own simulation; high priority). Value: 'relation' (alternatives 'prequential', a number, or a named vector)
  - Gap: No evidence on how the tau option affects skill. Calibration checks are uninformative for small relations.
- **PRG-025. Commitment predictive SD** (mixed; high priority). Value: commitment_sd = sqrt(delta_se^2 + anchor_tau_share * tau^2), with blank delta_se read as 0. The total predictive variance in qtp_accuracy is se^2 + commitment_sd^2 + tau^2.
  - Gap: Uncertainty in tau is ignored when k is small.
- **PRG-027. Normal predictive distribution for both forecasters** (literature; high priority). Value: N(delta, se^2 + u^2 + tau^2) for the commitment, and the same form with the reference mean and SE; CRPS and log score in closed form
  - Gap: No check under non-normal random effects, skewed or bounded effect scales, or uncertainty in tau. Partlett & Riley (2017) show that conventional random-effects prediction intervals under-cover when heterogeneity is small or study sizes vary. On TPB, 74 of 338 skill rows have a reference built on 4 or fewer earlier rows (chk2.out). For anchors in the data, the commitment adds anchor_tau_share x tau^2 (all 340 TPB scored rows have share 1). That is a derived consistency choice, not a tested one.
- **PRG-029. Reference forecaster design** (mixed; high priority). Value: For each row: a random-effects pooled mean of usable rows of the same relation from strictly earlier years, using all sources (founding rows, excluded rows, rows without a commitment, the row's own source's earlier rows). Weights are 1/(se^2 + tau_i^2) with the target row's tau; ref_delta_se = sqrt(1/sum w); same-year rows are excluded. A row with no earlier evidence has no reference and no skill.
  - Gap: With one or few earlier rows the reference is a single-study forecast whose tau may come from later data. Partlett & Riley expect under-coverage there, which inflates the log-score skill of any commitment against it. The literature file (Kvarven et al. 2020) shows that uncorrected meta-analytic pools overestimate later effects, so the baseline itself may be biased (issue #12). Same-year exclusion and the choice of tau are untested.
- **PRG-030. Skill defined as a per-row score difference** (derivation; high priority). Value: skill_log = log_score - ref_log_score; skill_crps = ref_crps - crps; positive favours the commitment. This is a difference, not a ratio skill score.
  - Gap: No gap for the choice of a difference. The magnitude depends on the effect scale and precision, which matters if users compare skill across programs measured on different scales.
- **PRG-032. Equal weighting of scored rows in program summaries** (convention; high priority). Value: Unweighted mean over scored rows (accuracy) or over rows with skill. Each row counts once, whatever its source, relation or precision.
  - Gap: Users read the program mean as a property of the theory, yet it is dominated by heavily studied relations. Neither sim1 nor sim2 varied relation size against accuracy, and ?qtp_aggregate does not state the weighting.
- **PRG-033. Skill standard errors clustered by source** (literature; high priority). Value: CR1-type cluster-robust SE of a mean, with clusters = source_id and factor G/(G-1); NA with fewer than 2 clusters; no degrees of freedom or test reported
  - Gap: Users get an SE about half as large as relation-level or two-way clustering gives on TPB. The simulation shows this choice over-rejects under overlap, and the package reports no df. The 2c test concerns qtp_compare gains, not qtp() skill against the cumulative reference, so qtp() skill SEs themselves have not been tested.

### CHA: Assumption checks, first half of `qtp_check()`

- **CHA-002. B (number of one-row-per-source draws)** (convention; high priority). Value: 1000; B = 0 skips the draws and the simulated shared-error null
  - Gap: 1. No simulation chooses B or M. 2. The Thresholds-section claim that the median one-row-per-source p rejects at most at its nominal level has no derivation or simulation. General theory requires twice the median for arbitrarily dependent p-values: Meinshausen, Meier & Buhlmann (2009), JASA 104(488):1671-1681, doi:10.1198/jasa.2009.tm08647. Exchangeable p-values allow only partial improvement: Gasparin, Wang & Ramdas (2025), PNAS 122(11):e2410849122, doi:10.1073/pnas.2410849122. 3. The @examples comment (check.R:388) says the checks refit the program B times. The code only resamples rows. 4. The message reports no Monte Carlo SE.
- **CHA-011. thresholds override mechanism** (mixed; high priority). Value: list() -> all defaults of qtp_check_thresholds(); overrides must be named, finite, nonnegative and of the default's length; ranges must be increasing; p-type entries must be < 1
  - Gap: 1. Every verdict depends on unvalidated cut-offs. 2. The validator does not enforce the order of paired thresholds: pit_serious <= pit_warning, deff_note <= deff_warning, df_serious <= df_warning <= df_note, dev_warning <= dev_serious, hq_top5_note <= hq_top5_warning, flip_warning <= flip_serious, cov_min_n <= cov_warn_n, and min_k_trend <= min_k_trend_flag. For example, pit_serious = .10 with pit_warning = .05 turns p = .07 into 'serious' (check.R:1867-1869). 3. ?qtp_check_thresholds says each default is justified in the Thresholds section, which is untrue.
- **CHA-017. cluster and group units** (literature; high priority). Value: qtp fits: cluster = source_id, group = relation. Review fits: cluster = paper_id (falls back to source_id in rows, to sample_id in the samples table and sheet), group = review_id x relation.
  - Gap: The 2c evidence concerns revision-gain tests, not the checks' ICC/DEFF, CR2 skill SE, one-row-per-source PIT draws or source influence. But it shows the same mechanism: dependence across sources through shared studies, which source clusters cannot capture. No study evaluates the checks' cluster choice.
- **CHA-028. ICC estimator and design effect** (literature; high priority). Value: One-way ANOVA ICC (MSB-MSW)/(MSB+(n0-1)MSW), n0 = (n - sum m^2/n)/(G-1), after centring on group (relation) means; truncated at 0; NA if G < 2, n <= G or denominator <= 0 (then DEFF = 1); DEFF = 1 + ICC(sum m^2/n - 1)
  - Gap: The point estimate of DEFF is compared with fixed cut-offs without accounting for its sampling noise, which is large when one cluster holds many rows. Centring removes the relation means, but the G-1 and n-G degrees of freedom are not adjusted for the relation parameters. n and m in check_dependence_table are counted before NA rows are dropped (see CHA-041).
- **CHA-029. cluster-robust inference for mean scores (CR2 + Satterthwaite)** (literature; high priority). Value: Intercept-only model, equal row weights, working independence. V = (1/n^2) sum S_c^2/(1-p_c); df = 1/(sum p^2 + (sum q)^2 - sum q^2), q = p^2/(1-p); two-sided t(df) p against mu0. Also CR1 = sqrt(G/(G-1) sum S^2)/n and G_eff = n^2/sum m^2. SE NA if G < 2.
  - Gap: Small: equal row weighting and G_eff are not justified in the help.
- **CHA-033. one-row-per-cluster subsampling as the independence fix** (literature; high priority). Value: Each draw takes one row per cluster, with equal probability within the cluster; draws are independent; clusters in radix-sorted order
  - Gap: These papers combine draws by averaging estimates or statistics, not by taking the median p-value (see CHA-034). Independence across sources through overlapping primary studies is not modelled.
- **CHA-034. median p over draws as the PIT decision statistic** (own simulation; high priority). Value: median of the B per-draw AD p-values, compared with pit_warning/pit_serious
  - Gap: The help's claim ('rejects at most at its nominal level') rests on no file in studies/, and theory does not guarantee it. The NEWS 5.9% simulation is not reproducible from the repository. Cells with many sources sharing few forecasts, or with a few very large clusters, are untested.
- **CHA-035. shared-forecast-error null model** (derivation; high priority). Value: z_i = sqrt(1-r_i^2) e_i - r_i c_g with e, c iid N(0,1). r_i = shared_sd/sd clipped to [0,1]; 0 if NA, if sd <= 0, or if the row is alone in its forecast group. Forecast groups: commitment = (group, delta), reference = (relation, ref_delta, ref_delta_se); groups are independent. NULL arguments -> all loadings 0 (independent rows).
  - Gap: Correlation between the reference forecasts of successive years is ignored, and no simulation checks the size of pit_reference under a realistic cumulative reference.
- **CHA-052. rstudent** (convention; high priority). Value: 3
  - Gap: The sign_suspect warning fires in most correctly specified programs with moderate heterogeneity. There, opposite-sign rows are genuine heterogeneity, not reverse coding. On TPB it fires for 5 rows.
- **CHA-059. tau_ratio** (mixed; high priority). Value: c(2/3, 3/2)
  - Gap: One band serves two statistics with very different null spreads. The tau_influential_row warnings, which fire for 6 TPB relations, cannot be told apart from sampling noise.
- **CHA-070. pit_warning** (convention; high priority). Value: .05
  - Gap: The headline calibration verdict rests on an untracked simulation, and the median rule's level is not guaranteed.
- **CHA-071. pit_serious** (convention; high priority). Value: .01
  - Gap: The severity boundary sits where Monte Carlo noise decides the verdict.
- **CHA-080. dev_warning** (derivation; high priority). Value: 2
  - Gap: The nominal .046 assumes known tau. There is no multiplicity adjustment: with R empirical commitments, about .046R false warnings are expected even when tau is known. There is no own-simulation test.
- **CHA-081. dev_serious** (derivation; high priority). Value: 3
  - Gap: The help's probability (.0027) holds only asymptotically. For k_later <= 10 with tau > 0, exchangeable empirical founders get 'serious' 2-23 times too often, while with tau = 0 the rate is about nominal. There is no adjustment for the number of commitments. The serious verdict says to fix the data or model before reporting, so these false flags directly affect users.

### CHB: Assumption checks, second half, and their printing

- **CHB-002. duplicate_values severity rule** (derivation; high priority). Value: Serious, per source, when a relation-pair link has shared >= dup_serious_shared (3), or shared >= 2 (hard-coded) and share_smaller >= dup_serious_share (.5). Every other link is pooled into one program-level note ("plausible at 2-decimal rounding").
  - Gap: The chance rate depends on the reported decimals, rows per relation and the spread of values. A fixed count threshold is not calibrated across datasets, and no literature gives one. The 'plausible at 2-decimal rounding' text of the note is asserted, not computed. The binomial model assumes equal match probability for every comparison.
- **CHB-020. cluster_df rule** (literature; high priority). Value: The smallest Satterthwaite df of the two mean skills: < df_serious (4) is serious, < df_warning (10) a warning, < df_note (30) a note. The message reports the skill_log row and recommends t(df) intervals.
  - Gap: The check takes the minimum df over skill_crps and skill_log but the message reports skill_log. No simulation confirms how the CR2-Satterthwaite test of mean skill performs at df 4-30 with TPB's cluster structure (one cluster holds 50 of 340 rows).
- **CHB-023. Shared-forecast-error grouping for PIT and coverage** (derivation; high priority). Value: Commitment rows share an error when they have the same group (relation, or review x relation) and the same delta (to 15 significant digits), with SD .commitment_sd. Reference rows share an error when they have the same (relation, ref_delta, ref_delta_se), with SD ref_delta_se.
  - Gap: There is no source-level (anchor-level) shared-error component across commitment groups.
- **CHB-024. PIT (pit_commitment, pit_reference) severity rule** (literature; high priority). Value: With B > 0 (default 1000): median one-row-per-cluster AD p < pit_serious (.01) is serious and < pit_warning (.05) a warning; otherwise an all-row AD p < .05 is a note. With B = 0: all-row AD p < .05 gives at most a note. The reference forecaster is capped at a warning. The KS p is reported but never decides.
  - Gap: The median p is not calibrated, and the README states that a median p of about .01 'is the FAIL threshold' as if it were a calibrated p-value.
- **CHB-027. Coverage verdict and severity (coverage_narrow/wide, ref_coverage_narrow/wide)** (literature; high priority). Value: Per group (relation, or review x relation) with n >= cov_min_n (5): 'too narrow' if min(p_narrow50, p_narrow95) < cov_p (.025); otherwise 'too wide' if p_wide50 < .025 (the 95% interval is never tested for being too wide). A warning if n >= cov_warn_n (10), else a note. Commitments and reference are run separately. There is no adjustment for the number of groups or for taking the smaller of two p-values.
  - Gap: No warrant for the level, the min-of-two combination, the missing 95%-too-wide test or the absence of multiplicity control. In a program with many relations, a WARN is close to certain even when every forecaster is calibrated.
- **CHB-030. effect_type rules** (literature; high priority). Value: Column 'effect_type' by default. The commitment's type comes from delta_effect_type, else from same_source rows. A single commitment type that differs from any scored type is serious per group; scored rows of more than one type give a warning; unrecognized labels a note; a missing column a note; effect_type = NULL means skipped.
  - Gap: A mismatch is serious (FAIL) whatever its size. A corrected commitment with reliabilities near .95 differs little from an observed one, while one near .6 differs a lot. Synonym coverage is untested.
- **CHB-031. founder_deviation statistic** (derivation; high priority). Value: Commitments need >= 3 later evidence rows (hard-coded) and a non-missing delta. tau_L uses aux_tau (PM); mu_L and V_L = 1/sum w come from the later rows; dev_z = (delta - mu_L)/sqrt(tau_L^2 + V_L + delta_se^2), with a missing delta_se set to 0. For qtp_fit, later rows are other sources, not before the anchor year, each repeated row once. For review fits they are the group's scored samples.
  - Gap: The reference distribution ignores the uncertainty in tau, a missing delta_se is silently set to 0, and the variance model is not adapted to pooled (review) commitments.
- **CHB-032. founder_deviation severity** (derivation; high priority). Value: A finding when |dev_z| > dev_warning (2). anchor_type 'theory_derived' gets a note. Otherwise |dev_z| > dev_serious (3) is serious, else a warning. No adjustment for the number of commitments.
  - Gap: A single serious finding gives a program FAIL. That can come from plug-in error with few later studies or from multiplicity, not from non-exchangeability.
- **CHB-040. Influence severity** (convention; high priority). Value: Serious if a sign flip has strength >= flip_serious (1.96). A warning if |top shift_se| > infl_se (1), or a flip has strength >= flip_warning (1). Group units (relation; review) are capped at a note. One finding per score x unit type.
  - Gap: The warning rate depends strongly on the number of clusters. Power against one contaminated source is unknown. The serious rule uses a normal critical value with few clusters.
- **CHB-051. Severity ordering and verdict aggregation** (convention; high priority). Value: Ordered skipped < ok < note < warning < serious. A check's verdict is its worst finding; an assumption's verdict is its worst check. A check with ok and skipped findings shows PASS; only all-skipped shows N/A.
  - Gap: Under a correctly specified data-generating process, almost every program gets at least one assumption verdict of WARN, because the worst finding is taken over many relation-level tests with no allowance for multiplicity. As a result the per-assumption verdicts users read carry no stated false-alarm rate. PASS for partly skipped checks hides untested parts in summary() and in the overview.

### REV: Reviews as checkpoints: `qtp_reviews()`

- **REV-001. membership source and resolution** (derivation; high priority). Value: NULL = read pooled_in; NULL with no pooled_in column = error; FALSE = no sample pooled; a data frame is unioned with pooled_in; a paper_id row expands to every sample of that paper in the relation; unknown review/sample IDs and entries for theory rows are dropped with an issue; differing pooled_in across a sample's effect rows = union
  - Gap: No study measures how membership errors (omitted or wrongly added members) change scores, skill or the size of the tests. rv2b had perfect membership: as_review_sheets() stops on any mismatch.
- **REV-002. commitment** (own simulation; high priority). Value: "published" (alternative "recomputed"); theory rows always use their stated value
  - Gap: Published and recomputed have not been compared where they differ: scale errors, artifact correction, other estimators (REML, HKSJ) or transcription noise. The stop rule under 'recomputed' is also untested.
- **REV-003. holdout** (own simulation; high priority). Value: "after_cutoff": scores after_cutoff and after_review samples (alternatives after_review, outside, none)
  - Gap: When members published after the cutoff are missing from pooled_in, after_cutoff scores the review against its own data (qtp_progress Limitation 4). No simulation quantifies how often this happens or how large the effect is.
- **REV-011. tau default** (own simulation; high priority). Value: "relation": one tau per relation from all its usable samples, including samples published after each review
  - Gap: No head-to-head comparison of tau = 'relation' and 'prequential' on calibration, skill, or test size and power.
- **REV-012. tau estimator** (literature; high priority). Value: DerSimonian-Laird moment estimator, w = 1/s^2, truncated at 0, at least 2 usable samples; samples treated as independent, so one tau covers both the paper and sample levels
  - Gap: DL vs REML or PM has not been compared in the reviews arm, and multi-sample papers were not simulated.
- **REV-017. paper_cor default** (derivation; high priority). Value: "estimate" (or a supplied number in [0, 1])
  - Gap: No simulation of test size and power with multi-sample papers for paper_cor = estimate vs 0 vs 1.
- **REV-021. normal predictive distribution and scores** (literature; high priority). Value: N(delta, s_j^2 + u^2 + tau_j^2) on the analysis scale; closed-form CRPS, log score, z, PIT, coverage at .50/.80/.95 (qtp_accuracy default levels, not settable from qtp_reviews)
  - Gap: Untested: normal vs t coverage for relations with few samples. The coverage levels cannot be set from qtp_reviews().
- **REV-022. forecast target** (literature; high priority). Value: The observed sample estimate y_j, with its sampling SE in the predictive variance; not the true effect
  - Gap: Changes in sample precision over time move scores independently of the review's accuracy (Ferro's second problem). This is only partly handled by expected skill.
- **REV-024. tau* route for published commitments** (mixed; high priority). Value: model other: SE as stated; fixed or k = 1: tau* = 0; published tau: tau* = tau; members in data: back-solved; else SE as stated (no tau, no members); tau* set but k unknown: as stated
  - Gap: No simulation of the back-solved, as-stated and model-other routes.
- **REV-026. published predictive variance** (derivation; high priority). Value: u_cj^2 = max(0, SE^2 - tau*^2 h) + tau_j^2 h + paper_cor * tau_j^2 g
  - Gap: Simulation covers only DL reviews with matching tau, full coverage and paper_cor = 0 (SUPPLEMENT-REVIEWS-ARM.md §3.1, §7). Untested: tau* from REML, PM or a published tau that differs from tau_j; partial coverage; papers with several samples; the floor. The default tau_j (tau = 'relation') is estimated from all samples, including the scored ones. Every forecaster shares this look-ahead, but it helps absolute calibration.
- **REV-029. reference forecaster (cumulative, default)** (own simulation; high priority). Value: "cumulative" (alternatives available, none). For sample j: random-effects mean of all usable samples of the relation from strictly earlier years and other papers, w = 1/(s_i^2 + tau_j^2), with variance [sum w^2 (s^2 + tau_j^2) + paper_cor * tau_j^2 * X(w)]/W^2
  - Gap: Untested: papers with several samples, paper_cor > 0, behaviour with 1-5 earlier samples, and the tau look-ahead. The arm does not report the reference's own calibration (mean z^2 or coverage).
- **REV-031. reference comparability (ref_status)** (mixed; high priority). Value: pooled/same_paper: in_sample. Cumulative compares only after_cutoff/after_review. Available compares missed, retrodiction, cutoff_year, after_cutoff, after_review. Empty pool: no_earlier_sample. Otherwise ok
  - Gap: The in-press exception, and the untested statuses for the available reference.
- **REV-032. skill definition** (literature; high priority). Value: skill_crps = ref_crps - crps; skill_log = log_score - ref_log_score; raw differences (not relative skill scores); positive favours the review
  - Gap: Not material. Raw CRPS skill is in effect-size units, so it cannot be compared across relations on different scales. This should be documented.
- **REV-055. qtp_compare commitment uncertainty** (convention; high priority). Value: 0 for both: commitments treated as exact
  - Gap: No simulation covers estimated commitments scored with u = 0. The default is right only for theory values, but nothing warns users who pass meta-analytic estimates without their SEs.
- **REV-057. qtp_compare clustering** (own simulation; high priority). Value: NULL: each observation its own cluster
  - Gap: The default is the setting that sim2 found invalid under review overlap (2c) and when samples share relation-level deviations (2b S2: .078 at overlap 0). The function cannot detect either situation.

### PRO: Progress tests: `qtp_progress()`

- **PRO-001. Pairing rule within a block (pairs)** (own simulation; high priority). Value: "successive" (alternatives "first", "all"). successive: g[a] == g[b] - 1, so each checkpoint is paired with every checkpoint of the immediately preceding date group. first: every checkpoint of the earliest date group. all: g[a] < g[b].
  - Gap: sim2 never ran 'first' or 'all'. The scratch check is small and was not preregistered. The three rules estimate different things: the mean step-to-step gain, the gain since the founding review, and an average over all lags that is weighted toward long lags. Nothing tells users which one to report, and TPB shows that the choice flips the sign.
- **PRO-006. Normal predictive distributions with plug-in tau** (literature; high priority). Value: Checkpoint c predicts N(delta_c, s_j^2 + u_cj^2 + tau_j^2), with tau folded into the commitment SD and tau = 0 passed to qtp_compare. The reference predicts N(ref_delta, s^2 + ref_delta_se^2 + tau^2). Both use the closed-form normal CRPS and log score.
  - Gap: No check at small k, where a plug-in tau makes the predictive too narrow (Partlett & Riley, 2017, https://doi.org/10.1002/sim.7140, report under-coverage). Every score, expectation and null draw depends on this distribution.
- **PRO-007. Conditional gain test (answer 1): paper-clustered SE, t on G-1 df** (own simulation; high priority). Value: The mean gain weights every common sample equally. SE = sqrt(G/(G-1) * sum_p (sum_{i in p} (x_i - xbar))^2) / n: CR1-type with only the G/(G-1) factor, and rows with a missing cluster dropped. The p-value is two-sided t on G - 1 df. It is NA when G < 2 or SE <= 0.
  - Gap: No evidence for clusters of unequal size (TPB has 140 samples from 119 papers, and its last pair has n = 5 from 4 papers, so t on 3 df). The documentation gives no citation for G - 1 or G/(G-1).
- **PRO-009. Generating model of the stable-effect null** (own simulation; high priority). Value: y*_i = a_p + b_i + e_i around mu = 0, with a_p ~ N(0, rho_p tau_g^2), b_i ~ N(0, (1 - rho_p) tau_g^2) and e_i ~ N(0, s_i^2), where tau_g = fit$tau_gen and rho_p = fit$paper_cor_used. Draws of a published review with members: pi_c * sum(a_i y*_i) + r_c Z, with pi_c = min(1, m_c/k_c, sqrt(U_c/Q_c)). Recomputed: sum(a_i y*_i). No members, or a theory value: sqrt(U_c) Z. mu = 0 is without loss of generality because the scores and the references are location invariant.
  - Gap: The paper-level component rests on a unit test and a 300-program scratch check. The m/k sharing rule, which also drives C_ab in the change test, is untested.
- **PRO-010. Null holds tau, predictive SDs and reference weights at fitted values** (own simulation; high priority). Value: In each null draw only the means are redrawn: the checkpoint draws theta* and the reference means, through the fitted weights. tau_j, pred_sd, ref_delta_se and the reference weights are not re-estimated.
  - Gap: Every p_stable value is conditional on tau and paper_cor. The risk is greatest for relations with few samples or few multi-sample papers.
- **PRO-012. Pooled relation test** (own simulation; high priority). Value: Only reviews-block pairs with n > 0 enter. Review-sample rows are stacked across pairs, every row weighs 1 (a sample in several pairs counts several times), and the SE is clustered by paper over the stacked rows. The test is the stable-effect test only; there is no conditional p.
  - Gap: The weighting decides what 'the relation progressed' means, and it was not compared with alternatives. Pairs late in the chain with few samples (TPB's last pair has n = 5) hardly count.
- **PRO-023. Checkpoint-vs-reference test** (own simulation; high priority). Value: Run only if fit$reference != 'none' and the checkpoint has rows with ref_status == 'ok'. skill = mean over those rows. skill_crps_se is clustered by paper and conditional, with no p. p_stable recomputes the reference from each draw: the cumulative reference once per sample, the available reference from the review's pool.
  - Gap: The 'available' reference is unvalidated, and the conservativeness of the log variant is not explained.
- **PRO-026. Few-papers notes in the print** (mixed; high priority). Value: clusters < 5: 'Treat this as an illustration of the method, not as evidence.' 5 to 9 clusters: 'the conditional SE in 1 is unreliable.'
  - Gap: The note tells users to discount every answer of a pair, whatever its block. For review pairs, answer 3 is the primary test and stays valid with few papers; the real problem there is low power. For theory pairs, answer 1 is primary, and its reliability depends on how balanced the papers are, not only on how many there are. rv2b has only single-sample papers, and sim2 does not tabulate results by number of papers. The 5 and 10 cutoffs were never tested in advance.
- **PRO-033. Two-sided alternatives for all tests** (convention; high priority). Value: The conditional t, the change z and the stable-effect Monte Carlo p-values are all two-sided.
  - Gap: The print reports one p per pair with no direction. A two-sided rejection driven by 'later worse than expected' can be read as progress. The Rd states two-sided tests but does not say why.
- **PRO-034. Inherited fit settings (cross-reference to the qtp_reviews inventory)** (own simulation; high priority). Value: holdout = 'after_cutoff', reference = 'cumulative', tau = 'relation' (tau_gen = supplied tau or the DL estimate from all usable samples), paper_cor = 'estimate', commitment = 'published', effect_cor = .8
  - Gap: Every progress test conditions on paper_cor_used and tau_gen. The default paper_cor = 'estimate' and the multi-sample-paper case, which is common in real data such as TPB, have no simulation evidence. This decision belongs to the qtp_reviews inventory.

### VWS: Theory versions, samples and workflow helpers

- **VWS-001. Silent relation scored as the reference forecaster** (mixed; high priority). Value: skill = 0 on every observation of a union relation the version does not commit to
  - Gap: No sim1/sim2 table exercises qtp_versions or silent relations. A revision can gain only by withdrawing commitments that did worse than the reference, without predicting anything better. The from_a_only split shows this descriptively, but the paired test does not separate it.
- **VWS-013. Clustering unit for standard errors** (own simulation; high priority). Value: "source_id". Every scored observation must have a cluster value.
  - Gap: No simulation runs qtp_versions itself. In the README example the verdict changes from p < .001 to p = .053 with the clustering choice, and the documentation does not warn about overlap.
- **VWS-014. Cluster-robust SE estimator** (literature; high priority). Value: SE = sqrt(G/(G-1) * sum over g of (sum over i in g of (x_i - mean))^2) / n. Rows with a missing value or cluster are dropped.
  - Gap: Relations in real data have very different k, so relation clusters (the valid choice under overlap, VWS-013) are usually unbalanced, and there CR1 + t(G-1) is badly liberal.
- **VWS-015. t test on G - 1 df, two-sided** (own simulation; high priority). Value: t = difference / SE, df = G - 1, p = 2 * pt(-|t|, G - 1)
- **VWS-027. Dating rule and whole years** (mixed; high priority). Value: A sample's year is the year of its first report and must be the same on all its rows. year and cutoff_year must be whole numbers, and a missing year is an error.
  - Gap: No simulation dates samples continuously and then coarsens them to years. It is unknown how many forecastable samples the cutoff_year exclusion removes, or how much power p_stable_crps and change_p lose. Every sim2 sample has an unambiguous integer year. No rule says which date counts as the 'first report'. The repo's own ITT notes already needed a sensitivity year for an online-first paper (Cowling et al.: Crossref DOI record 2018, online 2019).

## Medium- and low-priority choices with no warrant

| ID | Choice | Value | Priority |
|---|---|---|---|
| SCO-012 | Cumulative series with unscored rows | "skip" (default): available-case running sum. "propagate": the cumulative value is NA from the first year that contains an unscored row. | medium |
| SCO-017 | Default between-study SD in standalone accuracy scoring | tau = 0. A missing tau gives NA scores; the standalone function has no fallback. qtp() always passes a per-row tau (R/program.R:521). | medium |
| SCO-024 | Tau fallback for relations without an estimate | Use the relation's own estimate. If it is NA, use the median (na.rm) of the other relations' estimates; if there are none, use 0. tau_source records 'relation',… | medium |
| SCO-048 | Equal weight per review-sample pair | Each component is the unweighted mean over pairs. Reviews with more later samples, and papers with more samples, weigh more, and a sample scored against several… | medium |
| PRG-002 | qtp_founders() silently defaults to commitment = 'provided' | 'provided' (first element of match.arg) | low |
| PRG-007 | ties = 'pool' for tied earliest estimates | 'pool' (alternative 'drop') | low |
| PRG-009 | Unmatched anchor IDs are treated as external commitments | Non-theory anchor IDs not found among source_id are treated as external: founding rows then count as tests and get anchor_tau_share 0. IDs beginning 'external' … | medium |
| PRG-021 | tau fallback: median of other relations, then 0 | Own relation's tau if estimable; else the median of the other relations' estimates (equal weight per relation, zeros included); else 0. tau_source records 'rela… | medium |
| PRG-026 | Blank delta_se treated as an exact prediction | NA delta_se -> 0 for accuracy and skill; the Bayes factor is NA; an issue is raised | medium |
| PRG-034 | 'Fewer than 10 sources' reliability note | note printed when skill_sources < 10 (only when reference = 'cumulative') | medium |
| PRG-036 | Headline evidence-against-zero totals are variance-scaled sums | signed_total = sum of signed_scaled (s^2 x signed HQ); bayes_total = sum of bf_scaled. Witte's unscaled TQ is not shown in summary(). | medium |
| CHA-006 | scale and the "auto" detection rule | "auto": metric column (lower-cased, non-letters removed) all in {r, cor, correlation} -> r; all in {z, fisherz, zr, fz} -> fisher_z; anything else (including a … | medium |
| CHA-010 | n (sample-size column) and auto-detection order | NULL -> first present of "n", "N", "N_effective"; FALSE skips | low |
| CHA-021 | founder evidence for review fits | Evidence = the scored samples of each review x relation group. anchor_type defaults to "published_review" (treated as empirical) when the column is absent. delt… | low |
| CHA-038 | share of draws with p < .05 | .05 hard-coded (does not follow th$pit_warning) | low |
| CHA-054 | se_rounded_share | .20 | low |
| CHA-056 | se_hq_share | .25 | low |
| CHA-062 | sens_coverage | .05 | medium |
| CHA-064 | deff_note | 1.25 | low |
| CHA-073 | tail_min | 5 | low |
| CHA-076 | cov_min_n | 5 | medium |
| CHA-077 | cov_warn_n | 10 | medium |
| CHA-079 | scale_share | .10 | medium |
| CHA-083 | min_k_trend | 5 | low |
| CHA-086 | min_k_sign | 4 | medium |
| CHA-088 | flip_warning | 1 | low |
| CHA-091 | hq_changed | .20 | low |
| CHA-092 | hq_top5_note | .25 | low |
| CHA-093 | hq_top5_warning | .50 | low |
| CHB-011 | tau_estimator_ratio rule | A warning per relation when PM/DL falls outside [2/3, 3/2]. Only active relations (k >= 3, scored > 0) whose fit tau lies inside its CI are tested. DL = 0 with … | low |
| CHB-025 | pit_interpretation decision table | fail = (median AD p if B > 0, else all-row AD p) < pit_warning (.05). Five fixed messages: commitments fail and reference passes gives 'a finding about the comm… | medium |
| CHB-036 | Relation-label checks (labels_case, labels_variants, labels_single) | labels_case: labels equal after lowercasing, or after lowercasing and removing every character except a-z, 0-9 and '.', give a warning. labels_variants: a label… | medium |
| CHB-038 | published_vs_recomputed | Review fits only. \|discrepancy_se_units\| > 2 published SEs (hard-coded, not a threshold) gives a warning per review x relation. A missing column means skipped | medium |
| CHB-044 | HQ flag rules | For framework both/signed: hq_dead_zone is a note if the dead share > hq_dead (.25); hq_tau_decisions a warning if the share of decisions changed by the fit's t… | medium |
| CHB-046 | se_rounding severity | A note if the hit share >= se_rounded_share (.20) and at least 1 big row exists. A warning if, in addition, hq_share >= se_hq_share (.25). Otherwise ok. The hq_… | medium |
| REV-036 | program-line weighting | "pairs": every review-sample pair weighted equally across all reviews and relations (alternative "samples": average over reviews first, then weight samples equa… | medium |
| REV-040 | missed-share flag | k blank and n_missed/(n_missed + n_pooled) > .5 | low |
| REV-041 | partial coverage and candidate unrecorded members | Flag when members_in_data != k (or k blank with members). Candidates are samples with status missed or same_paper and year < cutoff_year, listed only when membe… | low |
| REV-042 | members dated after the cutoff or the review | Member with cutoff < t <= review year: flagged 'in press at the search?'. t > review year: flagged 'likely a year or membership error'. Both stay members and in… | low |
| REV-049 | scope of the review sensitivity table | 4 holdouts x 2 commitments; tau, paper_cor and reference held at the fit's values; no other settings | low |
| PRO-027 | Verbal labels of pair results | 'better'/'worse' by the sign of the gain, whatever its SE. 'as well as' only when the gain is exactly 0. 'greater'/'lower precision' by the sign of the expectat… | medium |
| VWS-008 | Commitment date of a version | The date is the maximum anchor_year over the version's commitments. Where anchor_year is missing, the latest year of the founding rows (same_source TRUE) for th… | medium |
| VWS-011 | All pairs tested, with no multiplicity adjustment | Every one of the k(k-1)/2 pairs is tested separately, with unadjusted p-values | medium |
| VWS-019 | relations_positive count | The number of committed relations whose mean skill is > 0 (strictly), with no uncertainty and no minimum n | low |
| SIM-001 | Publication span of the simulated review program | years = 2000:2030 (31 annual steps) | low |
| SIM-013 | Review inclusion probability | inclusion = .8 (0 is rejected) | low |
| SIM-016 | Final share of new-method papers | method_share = .9 | low |
| SIM-017 | Method adoption model | P(new) = method_share * (year - first)/(last - first); Bernoulli per paper; all samples of a paper share it; additive constant shift with no interaction with dr… | low |
| SIM-020 | Minimum k for outlier trimming | 4 samples | low |
| SIM-030 | Years of qtp_simulate | years = 2000:2009 (10 observations, one per year) | medium |
| SIM-032 | Heterogeneity of qtp_simulate | tau = 0 (homogeneous by default); study effects N(truth, tau) | medium |
| SIM-033 | Commitment equals the first-year truth | delta column = delta = true effect in years[1] | medium |

## Choices found by the completeness pass (not yet researched)

| ID | Choice | Where |
|---|---|---|
| DES-001 | No program-level trajectory classification (progressive / maturing / stagnant / degenerative) | README.md:578 (Status: 'reports scores and diagnostics, not verdicts'); R/program.R:806-809 (qtp_trajectory docs); no classifier anywhere in… |
| DES-002 | Operational definition of progress | vignettes/procedure.Rmd:45-51; vignettes/getting-started.Rmd:106; vignettes/procedure.Rmd:498; implemented by R/progress.R (answers 2-3, p_s… |
| SCO-052 | Witte's similarity index (criterion a) and future-event criterion (e) replaced by proper scoring rules | R/qtp.R:76-80 (?qtp_hq, Correspondence with Witte); README.md:95-115 |
| SCO-053 | Commitments are point values with a normal uncertainty; symmetric loss | R/accuracy.R:51-55 (N(delta, sd)); R/program.R:211-212 (a numeric delta column is required); R/qtp.R:117; README.md:170 |
| SCO-055 | Predictive distributions are normal with plug-in tau (no t distribution, no tau-uncertainty inflation) | R/accuracy.R:51-58 (sd, z, pit, coverage via qnorm). Used for commitments (R/program.R:521, R/reviews.R:483), for references (R/program.R:52… |
| SCO-054 | Analysis scale left to the user; sampling SE treated as known and independent of the estimate | R/qtp.R:117 and R/accuracy.R:51-55 (no transformation); man/qtp_progress.Rd:280-283 (limitation 3); vignettes/procedure.Rmd:125; R/reviews.R… |
| PRG-050 | qtp(): rows conditionally independent given the forecasts; no within-source or overlap term | R/program.R:515-532 (qtp scoring); R/accuracy.R:102-117 (reference_forecast); compare R/reviews.R:957-964 (paper_cor exists only in qtp_revi… |
| SCO-057 | Reference forecaster gives all earlier evidence equal standing; one rival only | R/accuracy.R:109-113 (qtp reference); R/reviews.R:1107-1111 (pool_weights); README.md:366; man/qtp_progress.Rd:320-324 ('planned') |
| REV-059 | Unrecorded members are treated as not pooled | R/reviews.R:407-409 ('listed' comes only from the membership table and pooled_in); R/reviews.R:930-936 (sample_status); man/qtp_progress.Rd:… |
| PRG-051 | qtp(): a row is dated by its publication year; there is no search cutoff | R/program.R:99-100 (whole years), 251-252 (before_anchor, later); R/accuracy.R:109 (earlier years only); README.md:185-190 |
| REV-060 | Status sets scored under each qtp_reviews() holdout | R/reviews.R:939-945 (holdout_statuses) |
| PRO-035 | Unseen members independent across reviews in the stable-effect null | R/reviews.R:459-461 (resid_var); R/progress.R:779-787 (progress_draw_theta); man/qtp_progress.Rd:307-311 |
| REV-061 | Review fits compute no evidence-against-zero scores | R/reviews.R:523 (evidence = 'none'); R/check.R:741 |
| REV-062 | The 'all' line of summary.qtp_review_fit pools theory values with reviews | R/review-methods.R:64 (program line = qtp_aggregate(object)); R/program.R:718 |
| PRG-052 | Program summary pools stacked theory versions | R/program.R:714-744 (qtp_aggregate by = 'program'), 1051-1056 (summary.qtp_fit); compare evidence_rows at R/program.R:308-311 |
| REV-064 | qtp_compare() applies no holdout or date rule | R/checkpoints.R:142-162 (qtp_compare); docs at R/checkpoints.R:108-109 |
| DES-003 | Commitment type determines the claim a score supports | vignettes/procedure.Rmd:79-104 (Step 1 table), :41; README.md:168-181, 448 |
| DES-004 | Relation is the unit of forecasting; no borrowing across relations | R/accuracy.R:107 (split by group); R/program.R:525; R/reviews.R:390-395; man/qtp_progress.Rd:290-293 (scope mismatch) |
| DES-007 | Recommended set of sensitivity analyses | vignettes/procedure.Rmd:386-490 (Step 7; settings list at :454); R/review-methods.R:402-439 (qtp_sensitivity varies only holdout x commitmen… |
| DES-005 | Calibration failures of commitments are findings, not data errors | vignettes/procedure.Rmd:252 (verdict table); README.md:493-499 |
| PRG-053 | 'earliest' pooling neither deduplicates nor models within-source dependence | R/program.R:192-206 (qtp_founders, 'earliest') |
| SCO-056 | Numerical solution of PM, REML and the back-solved tau* | R/tau-methods.R:12-18 (tau_q_solve), 28-37 (tau_reml); R/reviews.R:1006-1013 (backsolve_tau) |
| REV-063 | Reviews and samples of a relation must share one metric | R/reviews.R:375, 778-791 (check_review_metrics) |
| REV-066 | moderators = NULL means different things for the two kinds of samples input | R/reviews.R:607-609 (qtp_samples input) vs R/reviews.R:642 and R/samples.R:77 |
| DES-006 | Reporting checklist | vignettes/procedure.Rmd:541-560 (Step 9) |
| VWS-038 | Fields offered by the data-entry templates | R/workflow.R:259-288; inst/extdata/qtp-template.csv, qtp-samples-template.csv, qtp-reviews-template.csv, qtp-membership-template.csv |
| REV-065 | Row order of review fits | R/reviews.R:647 (samples ordered by relation, year, sample_id; radix); R/reviews.R:741 (reviews ordered by relation, cutoff_year, year, revi… |
| CHB-058 | Number formats in check messages | R/check.R:1509-1517 (chk_f, chk_pf, chk_pf6, chk_pct); R/check.R:1051 (PIT deciles); R/check-print.R:255 |
| PRG-054 | Print precision and plot styling defaults | R/program.R:1066 (print.qtp_summary digits = 3); R/decompose.R:134 (digits = 5); R/versions.R:371, 405-406 (digits = 3; p '<.001'); R/workfl… |
| VWS-037 | Default sheet types and views | R/workflow.R:59 (qtp_read type = 'effects'); R/workflow.R:304 (qtp_template type = 'effects'); R/review-methods.R:476 (plot.qtp_review_fit t… |

## Limits

- This is a first pass. The warrants were checked by two readers each, but the proposed tests have not been run, and the register does not rank them.
- Line numbers refer to the code on 2026-12-11 and will drift.
- A "convention" is not a fault. It marks a value that the results should be shown not to depend on, for example with `qtp_sensitivity()`.
- The simulation generators under `studies/` are frozen and were not inventoried; only the package's own simulation helpers were.
