# Progress of review checkpoints: qtp_progress() and its methods. Pairs of
# checkpoints of a relation are compared on the samples neither could have
# pooled, conditionally (both values taken as fixed), against what their
# precision alone predicts, and unconditionally under a stable-effect null
# model whose draws are linear in the samples (fit$linear; see the comment at
# the top of R/reviews.R). Only qtp_progress() draws random numbers.

#' Test whether later checkpoints forecast new samples better
#'
#' Compares the checkpoints of each relation of a review fit, pair by pair,
#' on the samples that neither could have pooled, and compares each
#' checkpoint with the reference forecaster (the running meta-analysis).
#' For every pair it answers four questions: did the later checkpoint
#' forecast these samples better, taking both values as given; how much
#' better should it be from its greater precision alone; is the gain larger
#' than precision explains when both checkpoints are treated as estimates of
#' a stable effect; and did the pooled estimate itself move.
#'
#' @section Pairs:
#' Within each relation, checkpoints are ordered by their dates (cutoff
#' year, then publication year). Checkpoints with identical dates are
#' concurrent and never paired. Pairs are built within three blocks:
#' * `reviews`: reviews against reviews, as `pairs` says: `"successive"`
#'   (default) pairs each review with every review of the immediately
#'   preceding date, `"first"` with every review of the earliest date, and
#'   `"all"` every ordered pair.
#' * `theory`: theory values against theory values, paired the same way.
#' * `theory_vs_review`: every review against every theory value, whatever
#'   their dates. Positive gains favor the theory value.
#'
#' Theory values never break the chain of reviews, and only the `reviews`
#' block enters the pooled test of each relation. Checkpoints without a
#' commitment in the fit (no published estimate, or no members to recompute)
#' are left out. A pair is scored on its common eligible samples: the
#' samples scored for both checkpoints under the fit's `holdout` (with the
#' default `"after_cutoff"`, the samples that neither pooled, that share no
#' paper with a member of either, and that were published after both cutoff
#' years). Pairs without such samples are kept for the change test.
#'
#' @section The four answers:
#' 1. *Did the later checkpoint forecast these new samples better, taking
#'    both values as given?* `crps_gain`, with `crps_gain_se` and
#'    `crps_gain_p`. This is about these two values and these samples only.
#' 2. *How much better should it be from its greater precision alone?*
#'    `expected_crps_gain`. A more precise checkpoint is expected to win
#'    slightly even if nothing changed.
#' 3. *Is the gain larger than precision explains, treating both checkpoints
#'    as estimates of a stable effect?* `p_stable_crps`. A small value says
#'    that the gain does not fit a stable effect. It points to progress only
#'    when `excess_crps_gain` is positive, and a drifting effect, selective
#'    publication or a wrong published value can also cause it.
#' 4. *Did the pooled estimate move?* `change` and `change_p`. This is about
#'    the estimates and needs no new samples, but it has little power when
#'    the effect drifts.
#'
#' And for each checkpoint: *does it beat pooling all earlier samples,
#' beyond its precision?* `$reviews`, `skill_crps` and `p_stable_crps`.
#'
#' The same columns exist for the log score (`log_gain`, ...). Answers 1 and
#' 3 can disagree: answer 1 is conditional on the two published values and
#' rejects often under a stable effect when the later checkpoint is more
#' precise, so it is not a test of change; answer 3 is.
#'
#' @section Formulas:
#' **1. Conditional gain.** For each common sample \eqn{j}, the gain is
#' \eqn{CRPS_{a,j} - CRPS_{b,j}} (and \eqn{\log f_{b,j} - \log f_{a,j}} for
#' the log score), where checkpoint \eqn{c} predicts
#' \eqn{N(\delta_c, s_j^2 + u_{cj}^2 + \tau_j^2)}, as computed by
#' [qtp_compare()] with the heterogeneity folded into the commitments' SDs.
#' The mean gain gets a standard error clustered by paper, and
#' `crps_gain_p` uses a t distribution with \eqn{G - 1} degrees of freedom
#' for \eqn{G} papers (none for one paper, or when every paper has the same
#' mean gain, so that the SE is 0). It takes both published values
#' as fixed (Diebold & Mariano, 1995). Checkpoints estimated from
#' overlapping data are not fixed, and ignoring their estimation error
#' distorts such tests (West, 1996; Clark & McCracken, 2001); test 3 allows
#' for it.
#'
#' **2. Precision-only expectation.** With \eqn{P_c = s_j^2 + u_{cj}^2 +
#' \tau_j^2}, `expected_crps_gain` is the mean of
#' \eqn{(\sqrt{P_a} - \sqrt{P_b}) / \sqrt{\pi}} and `expected_log_gain` the
#' mean of \eqn{\log(P_a / P_b) / 2}: the gains two calibrated checkpoints of
#' a stable effect would show from their precision alone. `excess_*` is the
#' gain minus its expectation. A checkpoint that states more uncertainty
#' than it has promises little, so it makes `excess_*` and `p_stable_*`
#' look better. Do not read them as evidence for a theory value without its
#' mean \eqn{z^2}, which is about 1 if the stated uncertainty is right.
#'
#' **3. Stable-effect test.** Under the null hypothesis, the mean effect of
#' the relation is stable and every checkpoint is an unbiased estimate of it
#' with its stated variance. Each of `draws` draws simulates every usable
#' sample once, \eqn{y^*_i = a_{p(i)} + b_i + e_i} with paper effects
#' \eqn{a_p \sim N(0, \rho_p \tau_g^2)}, sample effects
#' \eqn{b_i \sim N(0, (1 - \rho_p) \tau_g^2)} and sampling errors
#' \eqn{e_i \sim N(0, s_i^2)}, where \eqn{\rho_p} is `fit$paper_cor_used`
#' and \eqn{\tau_g} is the between-sample SD, as described under "The tau of
#' the tests" below. The samples thus have covariance \eqn{\Sigma} with \eqn{\Sigma_{ii} = s_i^2 +
#' \tau_g^2}, \eqn{\Sigma_{il} = \rho_p \tau_g^2} for two samples of one
#' paper and 0 otherwise. The null variance \eqn{U_c} of checkpoint \eqn{c}
#' is its \eqn{u^2} from [qtp_reviews()] evaluated at \eqn{\tau_g} instead
#' of \eqn{\tau_j} (\eqn{a' \Sigma a} for a recomputed review with weights
#' \eqn{a}; \eqn{SE_c^2} for a review taken as stated; \eqn{se^2} for a
#' theory value). Each checkpoint is then drawn from
#' the simulated samples: a recomputed review is the weighted mean of its
#' members, \eqn{\theta^*_c = \sum_i a_i y^*_i}; a published review with
#' members is \eqn{\theta^*_c = \pi_c \sum_i a_i y^*_i + r_c Z_c} with
#' \eqn{a} its normalized weights, \eqn{Q_c = a' \Sigma a},
#' \eqn{\pi_c = \min(1, m_c/k_c, \sqrt{U_c/Q_c})},
#' \eqn{r_c^2 = U_c - \pi_c^2 Q_c} and \eqn{Z_c \sim N(0, 1)}, so its
#' variance is exactly its null variance \eqn{U_c} and it shares as much
#' with its members as its coverage allows; a review without members, or a
#' theory value, is \eqn{\sqrt{U_c} Z_c}. The reference forecasts are
#' recomputed from the simulated samples with the fitted weights. Every
#' draw gives each pair's mean gain, each checkpoint's mean skill and each
#' relation's pooled gain, so shared members, shared papers, samples used
#' in several pairs and the recursive reference are all accounted for. The
#' two-sided p-value is
#' \eqn{\min(1, 2 \min((1 + \#\{T^* \ge T\}) / (D + 1),
#'   (1 + \#\{T^* \le T\}) / (D + 1)))} for \eqn{D} draws, so it is at least
#' \eqn{2 / (D + 1)}. It doubles a tail proportion \eqn{q = p/2}, so its
#' Monte Carlo SE, printed as `MC SE`, is about \eqn{2\sqrt{q(1-q)/D} =
#' \sqrt{p(2-p)/D}}. When two or more draws of a statistic do not vary,
#' there is no test and `p_stable_*` is `NA`. This happens for a pair of theory values
#' with SE 0: the null takes each to equal the stable effect exactly, so both
#' forecast every simulated sample identically and the null gain is always 0,
#' whatever the two values are. It also happens for two reviews that the model
#' takes to be the same weighted mean of the same samples: two recomputed
#' reviews with the same members and weights, or two published ones that also
#' have the same SE, when their members imply at least that SE. Use the
#' conditional gain (answer 1) for such pairs. Draws that differ by less than
#' 1e-12 of the predictive SDs (of 1 for the log score) count as equal, because
#' such differences are rounding error.
#' `null_mean_*` is the mean of the draws. It equals the precision-only
#' expectation, up to Monte Carlo error, when `tau` was supplied and no
#' review is scored on its own members (any `holdout` but `"none"`). With an
#' estimated \eqn{\tau} it differs, and with two or three samples it is
#' unstable.
#'
#' **4. Change test.** `change` is \eqn{\delta_b - \delta_a}, with
#' \eqn{SE = \sqrt{U_a + U_b - 2 C_{ab}}}, where \eqn{C_{ab}} is the
#' covariance of the two checkpoints through their shared members. With
#' \eqn{a} and \eqn{b} the members' weights in the two checkpoints' draws
#' above (\eqn{\pi_c} times the normalized weights for a published review,
#' the normalized weights for a recomputed one, 0 without members) and
#' \eqn{A_p}, \eqn{B_p} their sums within paper \eqn{p},
#' \deqn{C_{ab} = a' \Sigma b = \sum_i a_i b_i (s_i^2 + \tau_g^2) +
#'   \rho_p \tau_g^2 \left(\sum_p A_p B_p - \sum_i a_i b_i\right).}
#' `change_se` is this SE at `fit$tau_gen`, and `change_z` the change
#' divided by it. `change_p` is \eqn{2 \Phi(-|z|)} when \eqn{\tau_g} is taken
#' as known or the SE does not depend on it (two theory values), and otherwise
#' the mean of this p-value over the values of \eqn{\tau_g} described below, so
#' it can differ from the p-value of `change_z` alone. When the SE is 0,
#' `change_z` and `change_p` are `NA`, as for the pairs without a test under 3.
#' With an estimated \eqn{\tau} of 0, the SE can be 0 for a pair that has a test
#' under 3. When two published reviews pooled the same samples
#' and their members imply at least their SEs, only the difference between the
#' two SEs is left: SEs of .030 and .031 then give the change a very small SE
#' and a very small p-value. Read this as a sign that the two reviews analyzed
#' the same data differently, not as evidence of change. The print says so for
#' reviews with the same members in the data (counting those with an estimate
#' and SE).
#' `overlap_cor` is \eqn{C_{ab} / \sqrt{U_a U_b}} (`NA` when one of the two
#' variances is 0). When a
#' review has no members in the data its overlap is unknown
#' (`overlap_known = FALSE`) and taken as 0, which gives the largest SE.
#' `change_se_min` \eqn{= \sqrt{|U_a - U_b|}} and `change_p_max` give the
#' SE and p-value if the less precise review's samples were nested in the
#' more precise review's and the more precise review pooled them
#' efficiently (with weights optimal for \eqn{\tau_g} and \eqn{\rho_p}), so
#' that \eqn{C_{ab} = \min(U_a, U_b)}. This is a reference case, not a
#' bound: when the more precise review pools inefficiently (for example a
#' fixed-effect review when \eqn{\tau_g > 0}, weights that ignore
#' \eqn{\rho_p > 0}, or a published SE smaller than its members imply),
#' \eqn{C_{ab}} can exceed \eqn{\min(U_a, U_b)}, up to
#' \eqn{\sqrt{U_a U_b}}, and the p-value with the overlap known can then lie
#' outside the range from `change_p_max` to `change_p`.
#'
#' **The tau of the tests.** A supplied `tau` is the \eqn{\tau_g} of tests 3
#' and 4. Otherwise \eqn{\tau_g} was estimated from the usable samples of the
#' relation (`fit$tau_gen`, the DerSimonian-Laird estimate), and a few samples
#' estimate it badly. Taken as known, it makes the tests reject a stable
#' effect too often when the reviews pooled samples that are not in the data.
#' The tests therefore use the confidence distribution of \eqn{\tau^2} that
#' the samples give. Its quantile at the probability \eqn{q} is the
#' \eqn{\tau^2} at which the generalized Q statistic of the samples has the
#' upper-tail probability \eqn{q}, and 0 if there is none. When no two samples
#' share a paper, or \eqn{\rho_p = 0}, the quantiles at .025 and .975 are the
#' Q-profile interval that [qtp_check()] reports (Viechtbauer, 2007).
#' Otherwise Q is compared with a scaled chi-squared variable with the mean and
#' variance that \eqn{\rho_p} implies, and the interval differs from that of
#' [qtp_check()], which treats the samples as independent.
#'
#' Draw \eqn{d} of test 3 uses the quantile at \eqn{(d - .5) / D}, for the
#' samples and for \eqn{U_c}. The forecasts keep the \eqn{\tau_j} with which
#' they were scored. `change_p` averages over the same distribution. When the
#' SEs are small against \eqn{\tau} and no two samples share a paper (or
#' \eqn{\rho_p = 0}), it is the p-value of a *t* test on \eqn{n - 1} df for
#' \eqn{n} samples; samples that share papers count for fewer df. Nagashima et
#' al. (2019) use a confidence distribution of \eqn{\tau^2} in the same way
#' for prediction intervals. The print shows the middle 95% of the values
#' (`settings$tau_lo`, `settings$tau_hi`). They can lie far from
#' `fit$tau_gen` when a few very precise samples dominate the
#' DerSimonian-Laird estimate (the check `tau_dl_outside_ci` of
#' [qtp_check()]). The p-values then follow the interval, while the scores and
#' `change_z` use `fit$tau_gen`.
#'
#' When all members of the reviews are in the data, these tests are
#' conservative with few samples. If the SEs are small against \eqn{\tau} and
#' no two samples share a paper, the change test at .05 rejects a stable effect
#' in .012 of cases with 10 samples, .032 with 20 and .041 with 40, so that not
#' rejecting is weak evidence.
#'
#' Three kinds of \eqn{\tau_g} are taken as known besides a supplied one. A
#' relation with fewer than two usable samples takes the median of the other
#' relations, or 0 when no relation has two. A relation whose samples all come
#' from one paper keeps its estimate when `paper_cor` is 1, because samples
#' that share one true effect say nothing about \eqn{\tau}.
#' `settings$tau_source` names the source for each relation.
#'
#' @section Random numbers:
#' All draws happen inside `qtp_progress()`, in chunks of at most 500 (fewer
#' for relations with many samples, to save memory). With `seed = NULL` one
#' integer is drawn from the current random-number stream (so an earlier
#' [set.seed()] reproduces the result) and stored in `settings$seed`; with a
#' whole number that seed is used. Either way the draws run under that seed
#' and the caller's random-number state is restored afterwards: a call with
#' a seed leaves `.Random.seed` unchanged, and a call without one moves the
#' stream on by that single integer. When no draw is made (`draws = 0`, or
#' no pair or checkpoint has a statistic to test), the stream is not moved,
#' `settings$seed` is `NA` even if a seed was supplied, and the print says
#' "no null draws". [print()], [summary()] and [plot()] never draw.
#'
#' @section Limitations:
#' These apply to [qtp_reviews()] fits and to the tests here.
#'
#' 1. **Plug-in heterogeneity.** The predictive distributions take
#'    \eqn{\tau} and `paper_cor` as known. With few samples their intervals
#'    can be wrong in either direction. With `tau = "relation"`, a forecast
#'    made from the samples of the same relation (the reference, or a review
#'    whose members are all in the data) has intervals that are too wide,
#'    because its own misses widen \eqn{\tau}. A theory value, or a review
#'    with few or none of its members in the data, can have intervals that are
#'    too narrow. With `tau = "prequential"` the intervals are often too
#'    narrow. See "Relations with few rows" in [qtp()]. The intervals are
#'    normal, not the t intervals that allow for the uncertainty in
#'    \eqn{\tau} (IntHout et al., 2016). Tests 3 and 4 allow for the
#'    uncertainty of a \eqn{\tau} estimated from the relation's samples, but
#'    take a supplied \eqn{\tau} and `paper_cor` as known. A `paper_cor`
#'    estimated from few papers is noisy (an issue then suggests refits with
#'    `paper_cor = 0` and `1`). With few papers it is often too low, and the
#'    tests then reject too often. The refit with `paper_cor = 1` is usually
#'    the conservative one.
#'
#'     *Measured error rates.* In `studies/sim12-few-samples/` (one relation,
#'     three reviews of a stable effect, one sample per paper, \eqn{\tau} of
#'     0, .05 and .15), no test at .05 rejected in more than .067 of cases
#'     with 5 samples, .068 with 10, .058 with 20 and .060 with 40. Tests
#'     that take the estimated \eqn{\tau} as known, as in versions before
#'     1.0.0, rejected in up to .148, .108, .080 and .069. In
#'     `studies/sim13-paper-reviews/` (three samples per paper, `paper_cor`
#'     estimated, reviews whose SEs allow for the dependence), the largest rate
#'     was .074 with 6 papers and .064 with 12. With 3 papers and \eqn{\tau} at
#'     three times the SE, the stable-effect tests rejected in up to .102 (CRPS)
#'     and .081 (log score); the change test stayed at .061. Four and five
#'     papers were not tested. So do not rely on a stable-effect p-value near
#'     .05 when the samples come from fewer than 6 papers with several samples
#'     each. When the reviews ignored the dependence, the tests rejected in up
#'     to .143 (sim12); see limitation 10.
#'
#'     The tests pay for this with power when all members of the reviews are in
#'     the data. They detected a change of the mean from .10 to .30 less often
#'     than tests that take \eqn{\tau} as known: with 10 samples by up to .28
#'     (.54 against .82), with 20 by up to .07 (.39 against .46), with 40 by up
#'     to .02.
#' 2. **Hindsight \eqn{\tau}.** With `tau = "relation"`, \eqn{\tau} comes
#'    from all samples, including later ones, so a drifting effect is partly
#'    absorbed as heterogeneity and coverage looks better than it was. Every
#'    forecaster gets the same \eqn{\tau}, so comparisons stay fair.
#'    `tau = "prequential"` uses only earlier samples but is noisier.
#' 3. **Normal model on the analysis scale.** Correlations must be entered
#'    as Fisher z and ratios as logs, and published values converted the
#'    same way ([qtp_fisher_z()], [qtp_se_from_ci()]). The discrepancy
#'    between published and recomputed values catches only gross errors.
#' 4. **Membership errors.** A member missing from `pooled_in` is treated as
#'    a sample the review did not pool: published after the cutoff year (in
#'    press at the search), it becomes a forecast of the review's own data;
#'    published earlier, it counts as missed. The issues name candidate
#'    unrecorded members only among samples published before the cutoff
#'    year. When `k` is blank they also report a review that missed most of
#'    the earlier samples. They do not name samples published after the cutoff
#'    year, although these are the ones that are scored. If a review lists
#'    fewer members than its `k`, check those samples by hand, above all the
#'    ones published between the cutoff and the review.
#'    `holdout = "after_review"` leaves these out and is a stricter
#'    sensitivity analysis.
#' 5. **Scope mismatch.** New samples may fall outside a review's inclusion
#'    criteria, so define relations narrowly. The selection component of
#'    [qtp_decompose()] reflects the remaining mismatch.
#' 6. **Right-censoring.** The latest checkpoints have few eligible samples,
#'    and their tests little power. The conditional standard errors are
#'    unreliable with fewer than 10 papers; with 2 papers, read the results
#'    as an illustration of the method rather than as evidence.
#' 7. **Multiplicity.** Each pair, checkpoint and relation is tested
#'    separately. `p_holm_*` adjusts the pooled tests for the number of
#'    relations (Holm, 1979); nothing adjusts across pairs.
#' 8. **Composites.** Several effects of one sample are averaged with
#'    `effect_cor` (.8 by default, a common convention), which is an
#'    assumption.
#' 9. **Whole years.** Ties in years are handled by policy: samples from a
#'    review's cutoff year are not scored by default, references use only
#'    samples from strictly earlier years, and checkpoints with the same
#'    dates are never paired.
#' 10. **The stable null** assumes the stated SEs, normal effects and
#'    errors, the generating model above, and that members missing from the
#'    data are independent across reviews.
#'
#'     *Effects that are not normal, and wrong SEs* (`studies/sim17-distributions`,
#'     one relation, three reviews with 10, 20 and 30 samples of their own, and
#'     18 or 36 later samples). With normal effects and SEs that were all half
#'     as large or a quarter too large, no test at .05 rejected a stable effect in more than 6% of
#'     programs. With strong skew, or when a tenth of the samples came from a
#'     second population, `p_stable_crps` and the CRPS test by relation
#'     rejected in up to 11%. The tests of the log score are not settled there:
#'     they rejected in up to 9%. With heavy tails, two populations (30% and
#'     70%), gross errors in 2% of the samples, or SEs that were wrong in half
#'     of the samples it is not settled: rates of up to 10%, 8%, 9% and 8% are
#'     possible.
#'
#'     *Reviews that ignore dependence.* A review that pools several samples
#'     per paper as if they were independent states an SE that is too small,
#'     and the tests then reject too often. With three samples per paper whose
#'     true effects correlate .5, no members in the data and a known
#'     \eqn{\tau}, the change test at .05 rejects a stable effect in .110 of
#'     cases when \eqn{\tau} equals the SE of a sample, and in .155 when it is
#'     three times as large. Prefer estimates and SEs of reviews that allowed
#'     for the dependence.
#'
#'     *Reviews that share unseen members.* For the change test, and for the
#'     stable-effect test of a single pair, shared members that are not in the
#'     data make the test conservative. This is not always so for the test of a
#'     relation (`$relations`), which adds up several pairs. When the later
#'     reviews share unseen members with each other but not with the first
#'     review, it rejected at .05 in up to .070 of cases with 3 reviews, .097
#'     with 5 and .138 with 8 with `pairs = "first"`; in .058, .074 and .077
#'     with `pairs = "successive"`; and in at most .055 with `pairs = "all"`
#'     (`studies/sim12-few-samples/`, \eqn{\tau} known, a first review of 10 to
#'     50 samples). These are not upper limits: with a first review much larger
#'     than the later ones, a calculation gives .09, .13 and .18 for `"first"`.
#'     When each review contained the unseen members of
#'     the smaller ones, the rates were at most .026 with `"successive"`, .039
#'     with `"all"` and .066 with `"first"`.
#'
#'     *Selective publication and growing samples.* When the mean effect over
#'     conducted studies is stable, but studies that are not significant in
#'     the expected direction are published less often and sample sizes grow,
#'     the stable-effect test can detect change in the published literature
#'     rather than in the true effect. In test SIM-012 of
#'     `studies/sim3-defaults/` (10,000 simulated programs per condition; one
#'     relation, 93 samples, reviews in 2008, 2015 and 2022, true mean .30,
#'     \eqn{\tau} = .10), such studies were published with probability .2 and
#'     sample sizes grew 5% a year, so that the SEs were drawn from
#'     U(.072, .216) in 2000 and from U(.035, .104) in 2030. There
#'     `p_stable_crps` rejected at .05 in .085 of review pairs (Monte Carlo
#'     SE .002) and in .085 of relation-level tests (.003), against a limit
#'     of .075; the tests of the reviews against the reference rejected in
#'     .073 (.002). It did not exceed .075 with probability .5, with constant
#'     sample sizes, or with the growth anchored at 2000 (the default SE range
#'     in 2000, smaller SEs later). Single tests above .075 in conditions that
#'     did not exceed: the 2008 review against the reference at a true mean
#'     of .10 and probability .2 (.077, MC SE .003), and the 2008 and 2015
#'     reviews at a true mean of .20 and probability .05 (.080 and .081; that
#'     condition was reported only and is not settled). The selection tested
#'     gives a correlation of -.06 to -.19 between published estimate and
#'     precision; stronger selection, other selection mechanisms and real
#'     literatures are untested. The rates that exceeded do not use a
#'     reference, so another reference would not lower them. Why the package has
#'     no reference that corrects for selective publication is in
#'     `vignette("when-to-use", package = "qtpR")`.
#'
#'     *Sheets that differ from the generator's.* The simulations behind the
#'     size of these tests, except those of limitation 1, use the idealized
#'     sheets of [qtp_simulate_reviews()]. SIM-012 and SIM-028 were run before version
#'     1.0.0, when the tests took the estimated tau as known; with the 93
#'     samples of these sheets the difference is small. On perturbed sheets (test SIM-028 of
#'     `studies/sim3-defaults/`, at a stable effect, \eqn{\tau} = .10, one
#'     sample per paper, three reviews seven years apart), two limits were
#'     found. A published value off by .5 or 1 of its SEs makes the tests
#'     reject too often: with every member listed, the change test rejected
#'     in .126 (MC SE .007) and .292 (.010) of pairs, and the stable-effect
#'     test in .087 (.007, not separated from .075) and .210 (.009). With 25%
#'     of the members missing at random from `pooled_in` (published up to the
#'     cutoff year and kept in the samples sheet) and correct published
#'     values, the change test rejects too rarely: in .009 to .015 of pairs,
#'     and .002 to .004 with 75% or all members missing, so that a
#'     non-rejection is weak evidence. See
#'     "Idealized sheets" in [qtp_simulate_reviews()] for the scope and the
#'     paths that were shown fit for use.
#'
#' 11. **Computation.** The rows table has one row per review and sample of
#'    its relation, and the null draws grow with `draws` times the scored
#'    rows times the pool sizes. Draws are made in chunks to limit memory;
#'    use `draws = 0` while checking the data.
#'
#' Strata (`by`) are descriptive and have no stable-effect test: the
#' checkpoints estimate the mean of all samples, so a stable null within a
#' stratum would be misspecified when the mix of samples changes. Gains in
#' new-method samples only point to a change in methods or measures; gains
#' in every stratum point to a change in the effect. The reference stays the
#' pool of all kinds of samples. To give each kind a reference of its own, split
#' the relation: write for example `paste(relation, method)` as `relation` in
#' the samples sheet, and give every review one row per kind, with the value
#' that it states for this kind. If it states none, use
#' `commitment = "recomputed"`, which pools the review's members of that kind.
#' The scores are then no longer about the value that the review stated, and a
#' review without members of a kind has no score there.
#'
#' @param fit A fit returned by [qtp_reviews()].
#' @param pairs Which checkpoints are paired within a block: `"successive"`
#'   (default), `"first"` or `"all"`; see Pairs.
#' @param by `NULL` (default) or the name of a column of `fit$rows` (for
#'   example a moderator, or `"paper_id"`) by which the gains of every pair
#'   are also described in `$strata`.
#' @param draws Number of draws of the stable-effect null model; `0` skips
#'   these tests (`p_stable_*` and `null_mean_*` are then `NA`).
#' @param seed `NULL` (default) or one whole number; see Random numbers.
#' @param object,x A `qtp_progress` object (for `print()`, a summary).
#' @param row.names,optional Unused; for compatibility with
#'   [as.data.frame()].
#' @param ... Unused.
#' @return An object of class `qtp_progress`, a list with:
#'   * `pairs`: one row per pair, with `relation`, `block`, `review_a`,
#'     `review_b` (the earlier and later checkpoint; for `theory_vs_review`,
#'     the review and the theory value), `year_a`, `year_b`, `cutoff_a`,
#'     `cutoff_b`; `n` (common samples) from `clusters` papers; the overlap
#'     of their members from [qtp_overlap()]: `shared`, `added`,
#'     `dropped`, `first_seen` (members of `review_b` that no earlier review
#'     of the block pooled; reviews without a commitment do not count) and
#'     `jaccard` (`NA` unless both have members in
#'     the data), `overlap_cor` and `overlap_known`; the gains `crps_gain`,
#'     `crps_gain_se`, `crps_gain_p`, `log_gain`, `log_gain_se`,
#'     `log_gain_p`, `expected_crps_gain`, `expected_log_gain`,
#'     `excess_crps_gain`, `excess_log_gain`, `null_mean_crps`,
#'     `null_mean_log`; and the tests `p_stable_crps`, `p_stable_log`,
#'     `change`, `change_se`, `change_z`, `change_p`, `change_se_min` and
#'     `change_p_max` (`NA` when the overlap is known; `change_p_max` also
#'     when `change_se_min` is 0). Positive gains favor `review_b`.
#'   * `reviews`: one row per checkpoint (in the order of `fit$reviews`)
#'     with its skill against the reference on its scored samples that have
#'     one (`ref_status == "ok"`): `relation`, `review_id`, `kind`, `n`,
#'     `clusters`, `skill_crps`, `skill_crps_se`, `expected_skill_crps`,
#'     `null_mean_crps`, `p_stable_crps`, and the same for the log score.
#'     `n` is 0 with `reference = "none"`.
#'   * `relations`: one row per relation with the `reviews` block pooled
#'     over its pairs, weighting every review-sample row equally: `relation`,
#'     `pairs` (those with a common sample), `n` (rows), `clusters`, `crps_gain`, `crps_gain_se`,
#'     `expected_crps_gain`, `p_stable_crps`, the same for the log score,
#'     and `p_holm_crps` and `p_holm_log` (Holm-adjusted across relations).
#'   * `strata`: `NULL` without `by`; otherwise one row per pair and value of
#'     `by` (taken from `review_b`'s row of each sample), with `relation`,
#'     `block`, `review_a`, `review_b`, `stratum`, `n`, `clusters`,
#'     `crps_gain`, `crps_gain_se`, `crps_gain_p`, `expected_crps_gain`,
#'     `log_gain`, `log_gain_se` and `expected_log_gain`.
#'   * `gains`: the per-sample gains of every pair, a [qtp_compare()] table
#'     with the columns `relation`, `block`, `review_a`, `review_b` and
#'     `sample_id` in front; `summary()` gives clustered means.
#'   * `settings`: `pairs`, `by`, `draws`, `seed` (`NA` when no draws were
#'     made), and the fit's `commitment`, `holdout`, `reference`,
#'     `paper_cor_used` and `tau_gen`; and for each relation `tau_source`
#'     (`"relation"` when its own samples estimated tau, `"supplied"`,
#'     `"other relations"`, `"none (0)"` or `"one paper"`), `tau_samples`, the
#'     number of samples that estimated it, and `tau_lo` and `tau_hi`, the
#'     middle 95% of the values that the tests use. The last three are `NA`
#'     when the tests take tau as known.
#'
#'   `summary()` returns `relations` (class `qtp_progress_summary`) and
#'   `as.data.frame()` returns `pairs`; neither draws again.
#' @references Clark, T. E., & McCracken, M. W. (2001). Tests of equal
#'   forecast accuracy and encompassing for nested models. *Journal of
#'   Econometrics, 105*(1), 85-110. \doi{10.1016/S0304-4076(01)00071-9}
#'
#'   Diebold, F. X., & Mariano, R. S. (1995). Comparing predictive accuracy.
#'   *Journal of Business & Economic Statistics, 13*(3), 253-263.
#'   \doi{10.1080/07350015.1995.10524599}
#'
#'   Gneiting, T., & Raftery, A. E. (2007). Strictly proper scoring rules,
#'   prediction, and estimation. *Journal of the American Statistical
#'   Association, 102*(477), 359-378. \doi{10.1198/016214506000001437}
#'
#'   Holm, S. (1979). A simple sequentially rejective multiple test
#'   procedure. *Scandinavian Journal of Statistics, 6*(2), 65-70.
#'
#'   IntHout, J., Ioannidis, J. P. A., Rovers, M. M., & Goeman, J. J.
#'   (2016). Plea for routinely presenting prediction intervals in
#'   meta-analysis. *BMJ Open, 6*(7), e010247.
#'   \doi{10.1136/bmjopen-2015-010247}
#'
#'   Konstantopoulos, S. (2011). Fixed effects and variance components
#'   estimation in three-level meta-analysis. *Research Synthesis Methods,
#'   2*(1), 61-76. \doi{10.1002/jrsm.35}
#'
#'   Nagashima, K., Noma, H., & Furukawa, T. A. (2019). Prediction intervals
#'   for random-effects meta-analysis: A confidence distribution approach.
#'   *Statistical Methods in Medical Research, 28*(6), 1689-1702.
#'   \doi{10.1177/0962280218773520}
#'
#'   Viechtbauer, W. (2007). Confidence intervals for the amount of
#'   heterogeneity in meta-analysis. *Statistics in Medicine, 26*(1), 37-52.
#'   \doi{10.1002/sim.2514}
#'
#'   West, K. D. (1996). Asymptotic inference about predictive ability.
#'   *Econometrica, 64*(5), 1067-1084. \doi{10.2307/2171956}
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' progress <- qtp_progress(fit, draws = 200, seed = 1)
#' progress
#' progress$pairs[c("review_a", "review_b", "n", "crps_gain", "expected_crps_gain",
#'                  "p_stable_crps", "change", "change_p")]
#' progress$reviews[c("review_id", "n", "skill_crps", "p_stable_crps")]
#' @export
qtp_progress <- function(fit, pairs = c("successive", "first", "all"), by = NULL, draws = 2000,
                         seed = NULL) {
  check_review_fit(fit)
  pairs <- match.arg(pairs)
  d <- fit$rows
  if (!is.null(by)) {
    if (!is.character(by) || length(by) != 1L || is.na(by))
      stop("by must be NULL or the name of one column of fit$rows (for example a moderator)",
           call. = FALSE)
    if (!by %in% names(d)) {
      near <- near_match(by, names(d))
      stop("Column '", by, "' not found in fit$rows",
           if (nzchar(near)) paste0(" (", near, ")") else moderator_hint(fit, by), call. = FALSE)
    }
  }
  if (!is.numeric(draws) || length(draws) != 1L || !is.finite(draws) || draws < 0 ||
      draws != trunc(draws))
    stop("draws must be one whole number, 0 or more (0 skips the stable-effect tests)",
         call. = FALSE)
  if (!is.null(seed) && (!is.numeric(seed) || length(seed) != 1L || !is.finite(seed) ||
                         seed != trunc(seed) || abs(seed) > .Machine$integer.max))
    stop("seed must be NULL or one whole number", call. = FALSE)
  if (!length(fit$linear))
    stop("The fit has no relation with both usable samples and reviews, so there is nothing ",
         "to compare", call. = FALSE)

  if (any(vapply(fit$linear, function(l) is.null(l$tau_source), NA)))
    stop("This fit comes from a version of qtpR before 1.0.0 and lacks what the tests need. ",
         "Run qtp_reviews() again", call. = FALSE)

  plan <- lapply(fit$linear, progress_plan, d = d, pairs = pairs,
                 recomputed = fit$commitment == "recomputed")
  parts <- lapply(plan, progress_relation, d = d, reference = fit$reference, by = by)

  # The stable-effect null draws, under the seed; the caller's state is restored.
  # Without a statistic to test, nothing is drawn and no seed is taken or stored.
  tested <- any(vapply(parts, function(p) length(p$tests$obs) > 0L, logical(1)))
  drawn <- draws > 0 && tested
  if (drawn) {
    if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
    seed <- as.integer(seed)
    genv <- globalenv()
    had_state <- exists(".Random.seed", envir = genv, inherits = FALSE)
    old_state <- if (had_state) get(".Random.seed", envir = genv, inherits = FALSE)
    on.exit(if (had_state) assign(".Random.seed", old_state, envir = genv) else
      if (exists(".Random.seed", envir = genv, inherits = FALSE))
        rm(".Random.seed", envir = genv), add = TRUE)
    set.seed(seed)
    for (r in names(parts)) {
      if (!length(parts[[r]]$tests$obs)) next
      null <- progress_null(plan[[r]], parts[[r]]$tests, d, fit$reference, draws)
      parts[[r]] <- progress_fill(parts[[r]], null, draws)
    }
  }
  seed <- if (drawn) as.integer(seed) else NA_integer_

  pair_table <- progress_null_sd(progress_bind(lapply(parts, `[[`, "pairs"),
                                               progress_pair_template()))
  relations <- progress_null_sd(progress_bind(lapply(parts, `[[`, "relation"),
                                              progress_relation_template()))
  relations$table$p_holm_crps <- stats::p.adjust(relations$table$p_stable_crps, "holm")
  relations$table$p_holm_log <- stats::p.adjust(relations$table$p_stable_log, "holm")
  review_table <- progress_null_sd(progress_review_table(fit, parts))
  strata <- if (is.null(by)) NULL else
    progress_bind(lapply(parts, `[[`, "strata"), progress_strata_template())
  gains <- progress_bind(lapply(parts, `[[`, "gains"), progress_gain_template())
  class(gains) <- c("qtp_comparison", "data.frame")
  # The middle 95% of the tau values that the tests use, NA for a tau taken as known
  range <- vapply(fit$linear, function(l) if (is.na(l$tau_samples)) c(NA_real_, NA_real_) else
    sqrt(progress_tau2(l, c(.025, .975))), numeric(2))
  structure(list(pairs = pair_table$table, reviews = review_table$table,
                 relations = relations$table, strata = strata, gains = gains,
                 settings = list(pairs = pairs, by = by, draws = draws, seed = seed,
                                 commitment = fit$commitment, holdout = fit$holdout,
                                 reference = fit$reference, paper_cor_used = fit$paper_cor_used,
                                 tau_gen = fit$tau_gen,
                                 tau_source = vapply(fit$linear, `[[`, "", "tau_source"),
                                 tau_samples = vapply(fit$linear, `[[`, 1L, "tau_samples"),
                                 tau_lo = range[1L, ], tau_hi = range[2L, ])),
            class = "qtp_progress",
            null_sd = list(pairs = pair_table$sd, reviews = review_table$sd,
                           relations = relations$sd))
}

# The checkpoints of one relation (element l of fit$linear): their scored
# rows in sample order, and the pairs to compare.
progress_plan <- function(l, d, pairs, recomputed) {
  scored <- d$included & !is.na(d$estimate) & !is.na(d$se)
  reviews <- lapply(l$reviews, function(x) {
    rows <- which(scored & d$relation == l$relation & d$review_id == x$review_id)
    pos <- match(d$sample_id[rows], l$sample_id)
    o <- order(pos)
    rows <- rows[o]
    list(review_id = x$review_id, kind = x$kind, year = x$year, cutoff = x$cutoff_year,
         members = x$members, theta = x$theta, pool = x$avail$pool, rows = rows, pos = pos[o],
         ok = !is.na(d$skill_crps[rows]))
  })
  list(l = l, reviews = reviews, pairs = progress_pairs(reviews, pairs), recomputed = recomputed)
}

# Pairs (a, b) of positions in `reviews`, by block. Checkpoints without a
# commitment are left out, and concurrent ones (same cutoff and year) are
# never paired.
progress_pairs <- function(reviews, pairs) {
  defined <- vapply(reviews, function(x) isTRUE(x$theta$defined), logical(1))
  kind <- vapply(reviews, `[[`, "", "kind")
  cutoff <- vapply(reviews, `[[`, numeric(1), "cutoff")
  year <- vapply(reviews, `[[`, numeric(1), "year")
  dated <- function(i) i[order(cutoff[i], year[i])]
  chain <- function(i) {
    i <- dated(i)
    key <- paste(cutoff[i], year[i])
    g <- match(key, unique(key))
    out <- list()
    for (b in seq_along(i)) for (a in seq_along(i)) {
      take <- switch(pairs, successive = g[a] == g[b] - 1L, first = g[a] == 1L && g[b] > 1L,
                     all = g[a] < g[b])
      if (take) out[[length(out) + 1L]] <- c(i[a], i[b])
    }
    out
  }
  review <- dated(which(defined & kind == "review"))
  theory <- dated(which(defined & kind == "theory"))
  versus <- list()
  for (b in theory) for (a in review) versus[[length(versus) + 1L]] <- c(a, b)
  blocks <- list(reviews = chain(review), theory = chain(theory), theory_vs_review = versus)
  ab <- do.call(rbind, c(list(matrix(integer(0), 0L, 2L)), unlist(blocks, recursive = FALSE)))
  data.frame(block = rep(names(blocks), lengths(blocks)), a = as.integer(ab[, 1L]),
             b = as.integer(ab[, 2L]), stringsAsFactors = FALSE)
}

# Observed statistics of one relation: the pairs table, the per-sample gains,
# the strata, the pooled relation line, each checkpoint's skill, and the
# statistics the null draws must reproduce.
progress_relation <- function(x, d, reference, by) {
  l <- x$l
  reviews <- x$reviews
  out <- lapply(seq_len(nrow(x$pairs)), function(k)
    progress_pair(x, d, x$pairs$block[k], x$pairs$a[k], x$pairs$b[k], by))
  pair_rows <- do.call(rbind, c(list(progress_pair_template()), lapply(out, `[[`, "row")))
  rownames(pair_rows) <- NULL

  # Statistics tested by the null draws, stacked: review skill, pair gains,
  # then the pooled gain of the reviews block.
  tested_reviews <- if (reference == "none") integer(0) else
    which(vapply(reviews, function(r) any(r$ok), logical(1)))
  skill <- lapply(tested_reviews, function(i) {
    rows <- reviews[[i]]$rows[reviews[[i]]$ok]
    ref_sd <- sqrt(d$se[rows]^2 + d$ref_delta_se[rows]^2 + d$tau[rows]^2)
    c(crps = mean(d$skill_crps[rows]), log = mean(d$skill_log[rows]),
      scale = max(d$pred_sd[rows], ref_sd))
  })
  tested_pairs <- which(pair_rows$n > 0L)
  chain <- intersect(tested_pairs, which(pair_rows$block == "reviews"))
  chain_gains <- do.call(rbind, lapply(out[chain], `[[`, "gains"))
  # What rounding error is relative to: for the CRPS, which has the units of the
  # estimates, the largest predictive SD behind a statistic; 1 for the log score.
  pair_scale <- vapply(out[tested_pairs], `[[`, 0, "scale")
  chain_scale <- if (length(chain)) max(pair_scale[match(chain, tested_pairs)])
  pooled <- if (length(chain))
    c(crps = progress_zero(mean(chain_gains$crps_gain), chain_scale),
      log = progress_zero(mean(chain_gains$log_score_gain), 1))
  obs_crps <- c(vapply(skill, `[[`, 0, "crps"), pair_rows$crps_gain[tested_pairs], pooled["crps"])
  obs_log <- c(vapply(skill, `[[`, 0, "log"), pair_rows$log_gain[tested_pairs], pooled["log"])
  scale <- c(vapply(skill, `[[`, 0, "scale"), pair_scale, chain_scale)
  tests <- list(reviews = tested_reviews, pairs = tested_pairs, chain = chain,
                a = x$pairs$a[tested_pairs], b = x$pairs$b[tested_pairs],
                common = lapply(out[tested_pairs], `[[`, "common"),
                n = pair_rows$n[tested_pairs], obs = unname(c(obs_crps, obs_log)),
                scale = c(scale, rep(1, length(scale))))

  relation <- progress_relation_template()
  relation[1L, "relation"] <- l$relation
  relation$pairs <- length(chain)
  relation$n <- if (length(chain)) nrow(chain_gains) else 0L
  relation$clusters <- if (length(chain)) length(unique(chain_gains$cluster)) else 0L
  if (length(chain)) {
    expected <- do.call(rbind, lapply(out[chain], `[[`, "expected"))
    relation$crps_gain <- pooled[["crps"]]
    relation$crps_gain_se <- progress_zero(cluster_se(chain_gains$crps_gain, chain_gains$cluster),
                                           chain_scale)
    relation$expected_crps_gain <- progress_zero(mean(expected[, "crps"]), chain_scale)
    relation$log_gain <- pooled[["log"]]
    relation$log_gain_se <- progress_zero(cluster_se(chain_gains$log_score_gain, chain_gains$cluster), 1)
    relation$expected_log_gain <- progress_zero(mean(expected[, "log"]), 1)
  }
  review_rows <- lapply(seq_along(reviews), function(i) {
    r <- reviews[[i]]
    rows <- r$rows[r$ok]
    if (!i %in% tested_reviews) rows <- integer(0)
    paper <- d$paper_id[rows]
    mean_na <- function(v) if (length(v)) mean(v) else NA_real_
    data.frame(relation = l$relation, review_id = r$review_id, kind = r$kind,
               n = length(rows), clusters = length(unique(paper)),
               skill_crps = mean_na(d$skill_crps[rows]),
               skill_crps_se = cluster_se(d$skill_crps[rows], paper),
               expected_skill_crps = mean_na(d$expected_skill_crps[rows]),
               null_mean_crps = NA_real_, p_stable_crps = NA_real_,
               skill_log = mean_na(d$skill_log[rows]),
               skill_log_se = cluster_se(d$skill_log[rows], paper),
               expected_skill_log = mean_na(d$expected_skill_log[rows]),
               null_mean_log = NA_real_, p_stable_log = NA_real_, null_sd_crps = NA_real_,
               null_sd_log = NA_real_, stringsAsFactors = FALSE)
  })
  list(pairs = pair_rows, reviews = do.call(rbind, review_rows), relation = relation,
       gains = do.call(rbind, c(list(progress_gain_template()), lapply(out, `[[`, "gains"))),
       strata = if (!is.null(by))
         do.call(rbind, c(list(progress_strata_template()), lapply(out, `[[`, "strata"))),
       tests = tests)
}

# One pair of checkpoints a (earlier, or the review) and b (later, or the
# theory value): its row of the pairs table, per-sample gains and strata.
progress_pair <- function(x, d, block, a, b, by) {
  l <- x$l
  reviews <- x$reviews
  ra <- reviews[[a]]
  rb <- reviews[[b]]
  common <- intersect(ra$pos, rb$pos)
  ia <- match(common, ra$pos)
  ib <- match(common, rb$pos)
  rows_a <- ra$rows[ia]
  rows_b <- rb$rows[ib]
  row <- progress_pair_template()
  row[1L, c("relation", "block", "review_a", "review_b")] <-
    list(l$relation, block, ra$review_id, rb$review_id)
  row[c("year_a", "year_b", "cutoff_a", "cutoff_b")] <- list(ra$year, rb$year, ra$cutoff, rb$cutoff)
  row$n <- length(common)
  paper <- d$paper_id[rows_a]
  row$clusters <- length(unique(paper))

  # Overlap of the members. A theory value has none, so its overlap is known.
  theory <- block != "reviews"
  row$overlap_known <- theory || (length(ra$members) > 0L && length(rb$members) > 0L)
  if (!theory && row$overlap_known) {
    # The history: members of the earlier checkpoints of the block (reviews
    # with a commitment), so a review without one adds nothing.
    earlier <- vapply(reviews, function(r) r$kind == "review" && isTRUE(r$theta$defined) &&
                        (r$cutoff < rb$cutoff || (r$cutoff == rb$cutoff && r$year < rb$year)),
                      logical(1))
    history <- unique(c(ra$members, unlist(lapply(reviews[earlier], `[[`, "members"))))
    overlap <- qtp_overlap(l$sample_id[ra$members], l$sample_id[rb$members],
                              history = l$sample_id[history])
    row[c("shared", "added", "dropped", "first_seen")] <-
      as.list(lengths(overlap[c("shared", "added", "dropped", "first_seen")]))
    row$jaccard <- overlap$jaccard
  }

  # 4. Change test with the overlap covariance.
  ta <- ra$theta
  tb <- rb$theta
  covariance <- progress_covariance(l, ra$members, ta$weight, rb$members, tb$weight)
  row$change <- tb$delta - ta$delta
  row$change_se <- sqrt(progress_change_var(l, ra, rb, l$tau_gen^2))
  # Recomputed reviews with the same weights on the same samples are one
  # forecast; their values and SDs can still differ by rounding.
  same <- x$recomputed && block == "reviews" && row$change_se == 0
  if (same) row$change <- 0
  if (row$change_se > 0) {
    row$change_z <- row$change / row$change_se
    row$change_p <- progress_change_p(l, row$change, function(t2)
      progress_change_var(l, ra, rb, t2))
  }
  if (ta$var > 0 && tb$var > 0) row$overlap_cor <- covariance / sqrt(ta$var * tb$var)
  if (!row$overlap_known) {
    row$change_se_min <- sqrt(progress_zero(abs(ta$var - tb$var), ta$var + tb$var))
    if (row$change_se_min > 0)
      row$change_p_max <- progress_change_p(l, row$change, function(t2)
        abs(progress_checkpoint(l, ra, t2)$var - progress_checkpoint(l, rb, t2)$var))
  }
  result <- list(row = row, gains = NULL, strata = NULL, common = list(a = ia, b = ib))
  if (!length(common)) return(result)

  # 1. Conditional gains (both values fixed) and 2. precision-only expectations.
  forecast_b <- if (same) rows_a else rows_b
  gains <- progress_compare(d, rows_a, forecast_b)
  p_a <- d$pred_sd[rows_a]^2
  p_b <- d$pred_sd[forecast_b]^2
  expected <- cbind(crps = (sqrt(p_a) - sqrt(p_b)) / sqrt(pi), log = 0.5 * log(p_a / p_b))
  result$scale <- sqrt(max(p_a, p_b))
  stats <- progress_gain_stats(gains, expected, result$scale)
  row[names(stats)] <- stats
  row$excess_crps_gain <- row$crps_gain - row$expected_crps_gain
  row$excess_log_gain <- row$log_gain - row$expected_log_gain
  result$row <- row
  result$expected <- expected
  result$gains <- cbind(data.frame(relation = l$relation, block = block, review_a = ra$review_id,
                                   review_b = rb$review_id, sample_id = d$sample_id[rows_a],
                                   stringsAsFactors = FALSE),
                        as.data.frame(gains))
  if (!is.null(by)) {
    value <- as.character(d[[by]][rows_b])
    value[is.na(value)] <- "<NA>"
    keys <- sort(unique(value), method = "radix")
    result$strata <- do.call(rbind, lapply(keys, function(k) {
      i <- value == k
      s <- progress_gain_stats(gains[i, , drop = FALSE], expected[i, , drop = FALSE],
                               sqrt(max(p_a[i], p_b[i])))
      cbind(data.frame(relation = l$relation, block = block, review_a = ra$review_id,
                       review_b = rb$review_id, stratum = k, stringsAsFactors = FALSE),
            as.data.frame(s[c("n", "clusters", "crps_gain", "crps_gain_se", "crps_gain_p",
                              "expected_crps_gain", "log_gain", "log_gain_se",
                              "expected_log_gain")]))
    }))
  }
  result
}

# qtp_compare() of the two checkpoints on aligned rows, with tau folded into
# the commitments' SDs (the identical predictive distributions).
progress_compare <- function(d, rows_a, rows_b) {
  qtp_compare(d$estimate[rows_a], d$se[rows_a], d$delta[rows_a], d$delta[rows_b],
              predecessor_se = sqrt(d$commitment_sd[rows_a]^2 + d$tau[rows_a]^2),
              revised_se = sqrt(d$commitment_sd[rows_b]^2 + d$tau[rows_b]^2), tau = 0,
              cluster = d$paper_id[rows_a])
}

# Mean gains with paper-clustered SEs and t p-values on G - 1 df. Rounding error
# counts as 0: the gain and the expected gain of two equal forecasts, and the SE
# when every paper has the same mean gain. With an SE of 0 there is no test.
# `sd` is the largest predictive SD, the size of the terms of the CRPS.
progress_gain_stats <- function(gains, expected, sd) {
  paper <- gains$cluster
  g <- length(unique(paper))
  t_p <- function(estimate, se) if (g >= 2L && !is.na(se) && se > 0)
    2 * stats::pt(-abs(estimate / se), g - 1L) else NA_real_
  crps <- progress_zero(mean(gains$crps_gain), sd)
  crps_se <- progress_zero(cluster_se(gains$crps_gain, paper), sd)
  log <- progress_zero(mean(gains$log_score_gain), 1)
  log_se <- progress_zero(cluster_se(gains$log_score_gain, paper), 1)
  list(n = nrow(gains), clusters = g, crps_gain = crps, crps_gain_se = crps_se,
       crps_gain_p = t_p(crps, crps_se), log_gain = log, log_gain_se = log_se,
       log_gain_p = t_p(log, log_se),
       expected_crps_gain = progress_zero(mean(expected[, "crps"]), sd),
       expected_log_gain = progress_zero(mean(expected[, "log"]), 1))
}

# A difference smaller than this share of the terms it is computed from is
# rounding error: double precision (2.2e-16) times up to 4,500 operations.
progress_rounding <- 1e-12

# x, with 0 for values that are only rounding error of terms of the size `size`.
progress_zero <- function(x, size) {
  x[abs(x) <= progress_rounding * size] <- 0
  x
}

# The linear form of a checkpoint in the null model with between-sample variance
# t2 (a vector): its null variance U, the share pi of its members' weights a, and
# the variance of the independent residual, U - pi^2 Q. The residual is 0 in exact
# arithmetic when the members imply all of U, and then rounding error.
progress_checkpoint <- function(l, r, t2) {
  theta <- r$theta
  var <- theta$base + theta$share * t2   # both terms are at least 0
  pi <- q <- numeric(length(t2))
  if (length(theta$a)) {
    q <- sum(theta$a^2 * l$se[r$members]^2) +
      t2 * (sum(theta$a^2) + l$paper_cor * paper_cross(theta$a, l$paper[r$members]))
    pi <- ifelse(q > 0, pmin(1, theta$cover, sqrt(var / q)), 0)
  }
  resid <- pmax(0, var - pi^2 * q)
  resid[resid <= progress_rounding * var] <- 0
  list(var = var, pi = pi, resid_var = resid)
}

# Variance of the change from checkpoint a to b in the null model with
# between-sample variance t2 (a vector). It equals Ua + Ub - 2 Cab, but is
# computed from the differences of the weights: a sum of squares, so that a
# small variance is not lost in the rounding error of three large terms.
progress_change_var <- function(l, a, b, t2) {
  ca <- progress_checkpoint(l, a, t2)
  cb <- progress_checkpoint(l, b, t2)
  v <- ca$resid_var + cb$resid_var
  ids <- union(a$members, b$members)
  if (length(ids)) {
    weights <- function(r) {
      w <- numeric(length(ids))
      if (length(r$theta$a)) w[match(r$members, ids)] <- r$theta$a
      w
    }
    w <- outer(weights(b), cb$pi) - outer(weights(a), ca$pi)
    shared <- l$paper_cor * t2
    v <- v + colSums(w^2 * outer(l$se[ids]^2, t2 - shared, `+`)) +
      shared * colSums(rowsum(w, l$paper[ids])^2)
  }
  # v is made of squares of the weights' differences, so its share is squared too.
  ifelse(v > progress_rounding^2 * (ca$var + cb$var), v, 0)
}

# Quantiles, at the probabilities p, of the confidence distribution of the
# between-sample variance of a relation whose tau was estimated: the values t2 at
# which the generalized Q statistic of its samples has the upper-tail probability
# p. At p = .025 and .975 these are the Q-profile limits (Viechtbauer, 2007). Q(t2)
# is chi-squared on n - 1 df when the samples are independent. Samples that share
# papers are correlated; Q is then compared with a scaled chi-squared variable that
# has the mean and variance of Q under the null model (Satterthwaite).
progress_tau2 <- function(l, p) {
  y <- l$estimate
  v <- l$se^2
  n <- length(y)
  linked <- l$paper_cor > 0 && anyDuplicated(l$paper) > 0L
  # The normal quantile of the lower-tail probability of Q at t2 (a vector).
  z <- function(t2) {
    w <- 1 / outer(v, t2, `+`)
    total <- colSums(w)
    q <- colSums(w * (y - rep(colSums(w * y) / total, each = n))^2)
    scale <- 1
    df <- n - 1
    if (linked) {
      shared <- l$paper_cor * t2
      paper <- rowsum(w, l$paper)
      # Row i: element i of Sigma w, with w the weights at one t2.
      sw <- w * outer(v, t2 - shared, `+`) + rep(shared, each = n) * paper[as.character(l$paper), ]
      middle <- colSums(w * sw)
      mean <- n - middle / total
      square <- n + shared^2 * (colSums(paper^2) - colSums(w^2))
      variance <- 2 * (square - 2 * colSums(w * sw^2) / total + (middle / total)^2)
      scale <- variance / (2 * mean)
      df <- 2 * mean^2 / variance
    }
    low <- stats::pchisq(q / scale, df, log.p = TRUE)
    high <- stats::pchisq(q / scale, df, lower.tail = FALSE, log.p = TRUE)
    ifelse(low < high, stats::qnorm(low, log.p = TRUE), -stats::qnorm(high, log.p = TRUE))
  }
  target <- -stats::qnorm(p)
  start <- z(0)
  out <- numeric(length(p))
  above <- target < start
  if (!any(above)) return(out)
  lowest <- min(target)
  top <- max(stats::var(y), mean(v))
  while (isTRUE(z(top) > lowest)) top <- 4 * top
  # Interpolated in log(t2 + smallest sampling variance), in which it is smooth.
  shift <- min(v)
  grid <- seq(log(shift), log(top + shift), length.out = 200L)
  at <- cummin(z(pmax(0, exp(grid) - shift)))
  keep <- !duplicated(at) & is.finite(at)
  curve <- stats::splinefun(rev(at[keep]), rev(grid[keep]), method = "monoH.FC")
  out[above] <- pmax(0, exp(curve(target[above])) - shift)
  out
}

# The two-sided p-value of a change with variance variance(t2). With a supplied
# tau it is that of a normal deviate; with an estimated one it is the mean over the
# confidence distribution of tau^2 (midpoint rule in the cube root of the tail
# probability, which resolves the long upper tail). For samples of different papers
# whose SEs are small against tau it is the p-value of a t test on n - 1 df.
progress_change_p <- function(l, change, variance) {
  if (change == 0) return(1)
  p <- function(v) 2 * stats::pnorm(-abs(change) / sqrt(v))
  if (is.na(l$tau_samples)) return(p(variance(l$tau_gen^2)))
  x <- (seq_len(400L) - .5) / 400
  sum(p(variance(progress_tau2(l, 1 - x^3))) * 3 * x^2) / sum(3 * x^2)
}

# Covariance of two checkpoints drawn as linear forms wa' y* and wb' y* over
# their members (positions ma and mb) under the generating model.
progress_covariance <- function(l, ma, wa, mb, wb) {
  ids <- union(ma, mb)
  if (!length(ids) || !length(wa) || !length(wb)) return(0)
  x <- y <- numeric(length(ids))
  x[match(ma, ids)] <- wa
  y[match(mb, ids)] <- wb
  tau2 <- l$tau_gen^2
  paper <- l$paper[ids]
  cross <- sum(rowsum(x, paper) * rowsum(y, paper)) - sum(x * y)
  sum(x * y * (l$se[ids]^2 + tau2)) + l$paper_cor * tau2 * cross
}

# The stable-effect null draws of one relation. Returns, for each stacked
# statistic of `tests`, the counts of draws at or above and at or below the
# observed value, and the sum and sum of squares of the draws. Draws come in
# chunks of at most 500, fewer for large relations (to bound memory).
progress_null <- function(x, tests, d, reference, draws) {
  l <- x$l
  reviews <- x$reviews
  n_rev <- length(tests$reviews)
  n_pair <- length(tests$pairs)
  k <- n_rev + n_pair + (length(tests$chain) > 0L)
  needed <- sort(unique(c(tests$reviews, tests$a, tests$b)))
  # The between-sample variance of each draw: that of the fit, or evenly spaced
  # quantiles of its confidence distribution when tau was estimated.
  tau2 <- if (is.na(l$tau_samples)) rep(l$tau_gen^2, draws) else
    progress_tau2(l, (seq_len(draws) - .5) / draws)
  rows_max <- max(length(l$sample_id), vapply(reviews, function(r) length(r$rows), 1L))
  chunk <- as.integer(max(50, min(500, floor(2.5e5 / rows_max))))
  # Weight matrices are stored up to a total of 4e6 cells (32 MB).
  budget <- 4e6
  operator <- function(targets, pool) {
    op <- progress_operator(l, targets, pool, budget)
    if (!is.null(op$w)) budget <<- budget - length(op$w)
    op
  }
  ref_sd <- function(rows) sqrt(d$se[rows]^2 + d$ref_delta_se[rows]^2 + d$tau[rows]^2)
  # The cumulative reference of a sample does not depend on the review, so
  # its scores are computed once per chunk for all targets.
  cumulative <- NULL
  if (n_rev && reference == "cumulative") {
    pos <- unlist(lapply(reviews[tests$reviews], function(r) r$pos[r$ok]))
    rows <- unlist(lapply(reviews[tests$reviews], function(r) r$rows[r$ok]))
    keep <- which(!duplicated(pos))
    keep <- keep[order(pos[keep])]
    cumulative <- operator(pos[keep], NULL)
    cumulative$sd <- ref_sd(rows[keep])
  }
  prep <- vector("list", length(reviews))
  for (i in needed) {
    r <- reviews[[i]]
    p <- list(test = match(i, tests$reviews), pairs = list())
    ok <- if (is.na(p$test)) integer(0) else which(r$ok)
    # Pairs in which this checkpoint is a (gain + its score) or b (gain - its score).
    for (q in seq_len(n_pair)) {
      if (tests$a[q] == i)
        p$pairs[[length(p$pairs) + 1L]] <- list(q = q, sign = 1, idx = tests$common[[q]]$a)
      if (tests$b[q] == i)
        p$pairs[[length(p$pairs) + 1L]] <- list(q = q, sign = -1, idx = tests$common[[q]]$b)
    }
    # Only the rows used by a test are scored.
    use <- sort(unique(c(ok, unlist(lapply(p$pairs, `[[`, "idx")))))
    p$pos <- r$pos[use]
    p$sd <- d$pred_sd[r$rows[use]]
    p$ok <- match(ok, use)
    for (j in seq_along(p$pairs)) p$pairs[[j]]$idx <- match(p$pairs[[j]]$idx, use)
    if (length(ok)) {
      if (is.null(cumulative)) {
        p$op <- operator(r$pos[ok], r$pool)
        p$ref_sd <- ref_sd(r$rows[ok])
      } else {
        p$ref <- match(r$pos[ok], cumulative$targets)
      }
    }
    prep[[i]] <- p
  }
  obs <- matrix(tests$obs, k, 2L)
  tol <- progress_rounding * pmax(abs(obs), tests$scale)
  acc <- list(ge = matrix(0, k, 2L), le = matrix(0, k, 2L), sum = matrix(0, k, 2L),
              sq = matrix(0, k, 2L), lo = matrix(Inf, k, 2L), hi = matrix(-Inf, k, 2L))
  done <- 0
  while (done < draws) {
    size <- min(chunk, draws - done)
    t2 <- tau2[done + seq_len(size)]
    y <- progress_draw_samples(l, t2)
    theta <- vector("list", length(reviews))
    for (i in needed) theta[[i]] <- progress_draw_theta(l, reviews[[i]], y, t2)
    if (!is.null(cumulative))
      ref <- progress_scores(y[cumulative$targets, , drop = FALSE],
                             progress_reference(l, cumulative, y), cumulative$sd)
    crps_null <- log_null <- matrix(NA_real_, k, size)
    pair_crps <- pair_log <- matrix(0, max(n_pair, 1L), size)
    for (i in needed) {
      p <- prep[[i]]
      yi <- y[p$pos, , drop = FALSE]
      s <- progress_scores(yi, rep(theta[[i]], each = nrow(yi)), p$sd)
      if (length(p$ok)) {
        rs <- if (is.null(p$op))
          list(crps = ref$crps[p$ref, , drop = FALSE], log = ref$log[p$ref, , drop = FALSE]) else
            progress_scores(yi[p$ok, , drop = FALSE], progress_reference(l, p$op, y), p$ref_sd)
        crps_null[p$test, ] <- colMeans(rs$crps - s$crps[p$ok, , drop = FALSE])
        log_null[p$test, ] <- colMeans(s$log[p$ok, , drop = FALSE] - rs$log)
      }
      for (q in p$pairs) {
        pair_crps[q$q, ] <- pair_crps[q$q, ] + q$sign * colSums(s$crps[q$idx, , drop = FALSE])
        pair_log[q$q, ] <- pair_log[q$q, ] - q$sign * colSums(s$log[q$idx, , drop = FALSE])
      }
    }
    if (n_pair) {
      crps_null[n_rev + seq_len(n_pair), ] <- pair_crps[seq_len(n_pair), , drop = FALSE] / tests$n
      log_null[n_rev + seq_len(n_pair), ] <- pair_log[seq_len(n_pair), , drop = FALSE] / tests$n
    }
    if (length(tests$chain)) {
      chain <- match(tests$chain, tests$pairs)
      total <- sum(tests$n[chain])
      crps_null[k, ] <- colSums(pair_crps[chain, , drop = FALSE]) / total
      log_null[k, ] <- colSums(pair_log[chain, , drop = FALSE]) / total
    }
    for (m in 1:2) {
      v <- if (m == 1L) crps_null else log_null
      acc$ge[, m] <- acc$ge[, m] + rowSums(v >= obs[, m] - tol[, m])
      acc$le[, m] <- acc$le[, m] + rowSums(v <= obs[, m] + tol[, m])
      acc$sum[, m] <- acc$sum[, m] + rowSums(v)
      acc$sq[, m] <- acc$sq[, m] + rowSums(v^2)
      acc$lo[, m] <- pmin(acc$lo[, m], apply(v, 1L, min))
      acc$hi[, m] <- pmax(acc$hi[, m], apply(v, 1L, max))
    }
    done <- done + size
  }
  acc
}

# CRPS and log score of normal forecasts, as normal_crps() and dnorm(),
# sharing the standardized errors.
progress_scores <- function(y, mean, sd) {
  z <- (y - mean) / sd
  log_phi <- -0.5 * z^2 - 0.5 * log(2 * pi)
  list(crps = sd * (z * (2 * stats::pnorm(z) - 1) + 2 * exp(log_phi) - 1 / sqrt(pi)),
       log = log_phi - log(sd))
}

# One chunk of null draws of the usable samples of a relation (samples x
# draws, with between-sample variance t2 in each draw): paper effects, sample
# effects and sampling errors around mu = 0.
progress_draw_samples <- function(l, t2) {
  n <- length(l$sample_id)
  size <- length(t2)
  papers <- max(l$paper)
  y <- matrix(stats::rnorm(n * size), n, size) * sqrt(outer(l$se^2, (1 - l$paper_cor) * t2, `+`))
  if (l$paper_cor > 0 && any(t2 > 0))
    y <- y + (matrix(stats::rnorm(papers * size), papers, size) *
                rep(sqrt(l$paper_cor * t2), each = papers))[l$paper, , drop = FALSE]
  y
}

# Null draws of a checkpoint: its weights on its members plus an
# independent residual, so that its variance is its null variance U. A
# residual variance that is only rounding error takes no random numbers, so
# that the results at a given seed do not depend on rounding.
progress_draw_theta <- function(l, r, y, t2) {
  form <- progress_checkpoint(l, r, t2)
  out <- if (any(form$pi > 0))
    form$pi * drop(crossprod(r$theta$a, y[r$members, , drop = FALSE])) else numeric(length(t2))
  if (any(form$resid_var > 0)) out <- out + sqrt(form$resid_var) * stats::rnorm(length(t2))
  out
}

# The fitted reference weights of a set of targets (linear_weights()).
# Targets with the same tau (and year, for the cumulative reference) share
# one row of weights unless a candidate comes from their own paper, so only
# the distinct rows are kept, and stored when they fit in `budget` cells.
progress_operator <- function(l, targets, pool, budget) {
  earlier <- is.null(pool)
  cols <- if (earlier) seq_along(l$sample_id) else pool
  first <- rep(Inf, max(l$paper))
  years <- tapply(l$year[cols], l$paper[cols], min)
  first[as.integer(names(years))] <- years
  own <- first[l$paper[targets]] < if (earlier) l$year[targets] else Inf
  key <- paste(sprintf("%.17g", l$tau[targets]), if (earlier) l$year[targets],
               ifelse(own, targets, 0L))
  distinct <- !duplicated(key)
  op <- list(targets = targets, pool = pool, cols = cols, rows = targets[distinct],
             map = match(key, key[distinct]), w = NULL)
  if (sum(distinct) * length(cols) <= budget)
    op$w <- linear_weights(l, op$rows, pool)[, cols, drop = FALSE]
  op
}

# Reference forecasts of the targets of an operator from the null draws y,
# with the fitted weights (rebuilt in blocks of rows when not stored).
progress_reference <- function(l, op, y) {
  yc <- y[op$cols, , drop = FALSE]
  if (!is.null(op$w)) return((op$w %*% yc)[op$map, , drop = FALSE])
  out <- matrix(0, length(op$rows), ncol(y))
  for (block in split(seq_along(op$rows), (seq_along(op$rows) - 1L) %/% 256L))
    out[block, ] <- linear_weights(l, op$rows[block], op$pool)[, op$cols, drop = FALSE] %*% yc
  out[op$map, , drop = FALSE]
}

# Fills the null means, p-values and null SDs of one relation.
progress_fill <- function(part, null, draws) {
  tests <- part$tests
  n_rev <- length(tests$reviews)
  n_pair <- length(tests$pairs)
  p <- pmin(2 * pmin((1 + null$ge) / (draws + 1), (1 + null$le) / (draws + 1)), 1)
  # A statistic whose null draws never vary (two theory values with SE 0, which the
  # null takes to equal the stable effect exactly, or two reviews with the same
  # weights on the same samples) has no test: its p-value would be the minimum for
  # any nonzero difference. A single draw cannot vary, so the rule needs two or more.
  if (draws > 1)
    p[null$hi - null$lo <= progress_rounding * pmax(abs(null$hi), tests$scale)] <- NA_real_
  mean <- null$sum / draws
  sd <- if (draws > 1) sqrt(pmax((null$sq - null$sum^2 / draws) / (draws - 1), 0)) else
    matrix(NA_real_, nrow(p), 2L)
  put <- function(table, rows, at, columns, value) {
    table[rows, columns[1L]] <- value[at, 1L]
    table[rows, columns[2L]] <- value[at, 2L]
    table
  }
  fill <- function(table, rows, at) {
    table <- put(table, rows, at, c("p_stable_crps", "p_stable_log"), p)
    if ("null_mean_crps" %in% names(table))
      table <- put(table, rows, at, c("null_mean_crps", "null_mean_log"), mean)
    put(table, rows, at, c("null_sd_crps", "null_sd_log"), sd)
  }
  part$reviews <- fill(part$reviews, tests$reviews, seq_len(n_rev))
  part$pairs <- fill(part$pairs, tests$pairs, n_rev + seq_len(n_pair))
  if (length(tests$chain)) part$relation <- fill(part$relation, 1L, nrow(p))
  part
}

# Rows of $reviews in the order of fit$reviews; checkpoints of relations
# without usable samples get n = 0.
progress_review_table <- function(fit, parts) {
  rv <- fit$reviews
  tested <- do.call(rbind, lapply(parts, `[[`, "reviews"))
  at <- match(paste(rv$relation, rv$review_id, sep = "\r"),
              paste(tested$relation, tested$review_id, sep = "\r"))
  out <- tested[at, , drop = FALSE]
  absent <- is.na(at)
  out[absent, c("relation", "review_id", "kind")] <- rv[absent, c("relation", "review_id", "kind")]
  out$n[absent] <- 0L
  out$clusters[absent] <- 0L
  rownames(out) <- NULL
  out
}

# Binds the per-relation tables (NULL entries skipped) onto a template.
progress_bind <- function(tables, template) {
  out <- do.call(rbind, c(list(template), unname(tables[!vapply(tables, is.null, logical(1))])))
  rownames(out) <- NULL
  out
}

progress_pair_template <- function() {
  num <- NA_real_
  data.frame(relation = NA_character_, block = NA_character_, review_a = NA_character_,
             review_b = NA_character_, year_a = num, year_b = num, cutoff_a = num,
             cutoff_b = num, n = NA_integer_, clusters = NA_integer_, shared = NA_integer_,
             added = NA_integer_, dropped = NA_integer_, first_seen = NA_integer_,
             jaccard = num, overlap_cor = num, overlap_known = NA, crps_gain = num,
             crps_gain_se = num, crps_gain_p = num, log_gain = num, log_gain_se = num,
             log_gain_p = num, expected_crps_gain = num, expected_log_gain = num,
             excess_crps_gain = num, excess_log_gain = num, null_mean_crps = num,
             null_mean_log = num, p_stable_crps = num, p_stable_log = num, change = num,
             change_se = num, change_z = num, change_p = num, change_se_min = num,
             change_p_max = num, null_sd_crps = num, null_sd_log = num,
             stringsAsFactors = FALSE)[0L, ]
}

progress_relation_template <- function() {
  num <- NA_real_
  data.frame(relation = NA_character_, pairs = NA_integer_, n = NA_integer_,
             clusters = NA_integer_, crps_gain = num, crps_gain_se = num,
             expected_crps_gain = num, p_stable_crps = num, log_gain = num, log_gain_se = num,
             expected_log_gain = num, p_stable_log = num, p_holm_crps = num, p_holm_log = num,
             null_sd_crps = num, null_sd_log = num, stringsAsFactors = FALSE)[0L, ]
}

# The SDs of the null draws are kept out of the documented tables: they are
# stored in attr(x, "null_sd") (used to check the null model's calibration).
progress_null_sd <- function(table) {
  columns <- c("null_sd_crps", "null_sd_log")
  sd <- table[columns]
  names(sd) <- c("crps", "log")
  table[columns] <- NULL
  list(table = table, sd = sd)
}

progress_strata_template <- function() {
  num <- NA_real_
  data.frame(relation = NA_character_, block = NA_character_, review_a = NA_character_,
             review_b = NA_character_, stratum = NA_character_, n = NA_integer_,
             clusters = NA_integer_, crps_gain = num, crps_gain_se = num, crps_gain_p = num,
             expected_crps_gain = num, log_gain = num, log_gain_se = num,
             expected_log_gain = num, stringsAsFactors = FALSE)[0L, ]
}

progress_gain_template <- function() {
  num <- NA_real_
  data.frame(relation = NA_character_, block = NA_character_, review_a = NA_character_,
             review_b = NA_character_, sample_id = NA_character_, estimate = num,
             predecessor = num, revised = num, absolute_error_gain = num,
             squared_error_gain = num, log_lr_revised_vs_predecessor = num,
             log_score_gain = num, crps_gain = num, cluster = NA_character_,
             stringsAsFactors = FALSE)[0L, ]
}

#' @rdname qtp_progress
#' @export
print.qtp_progress <- function(x, ...) {
  s <- x$settings
  if (is.null(s) || !is.data.frame(x$pairs) || !is.data.frame(x$relations)) {
    print(unclass(x), ...)
    return(invisible(x))
  }
  relations <- x$relations$relation
  cat("Progress of checkpoints (", progress_count(length(relations), "relation"), "; ",
      progress_draws(s), "; paper_cor ",list_items(sprintf("%s = %.2f", relations, s$paper_cor_used[relations])),
      ")\n", sep = "")
  cat("  ", s$commitment, " commitments, holdout '", s$holdout, "', pairs = '", s$pairs, "'\n",
      sep = "")
  p <- x$pairs
  cat(progress_tau_lines(s, relations, numbered = nrow(p) > 0L), sep = "\n")
  if (!nrow(p)) cat("\nNo two checkpoints of one relation can be paired (each needs a",
                    "commitment, and concurrent ones are not paired).\n")
  for (k in seq_len(nrow(p)))
    cat("\n", paste0(progress_pair_lines(p[k, ], s), "\n"), sep = "")
  progress_review_lines(x$reviews, s, several = length(relations) > 1L)
  progress_relation_lines(x$relations, s)
  invisible(x)
}

# Where the tau of each relation comes from, and what the tests make of it.
progress_tau_lines <- function(s, relations, numbered) {
  source <- s$tau_source[relations]
  if (is.null(source)) return(character())
  own <- source == "relation"
  text <- c(supplied = "supplied", "other relations" = "from other relations, taken as known",
            "none (0)" = "no relation has two samples to estimate it, so it was set to 0",
            "one paper" = "from the samples of one paper with paper_cor = 1, taken as known")[source]
  text[own] <- sprintf("from %d samples, 95%% interval %s to %s", s$tau_samples[relations],
                       progress_num(s$tau_lo[relations]), progress_num(s$tau_hi[relations]))[own]
  c(paste0("  tau ", list_items(sprintf("%s = %s (%s)", relations, progress_num(s$tau_gen[relations]), text))),
    if (any(own)) paste0("  The stable-effect ", if (numbered) "and change tests allow" else "tests allow",
                         " for the uncertainty of an estimated tau",
                         if (numbered) ", so the p under 4 can differ from that of its z alone", "."))
}

# "1 paper", "2 papers".
progress_count <- function(n, word) paste0(n, " ", word, if (n != 1L) "s")

# Skill with its sign and four decimals; zero is +0.0000 also when rounding
# error or rounding to four decimals leaves a minus.
progress_skill <- function(x) sub("^-(0\\.0+)$", "+\\1", sprintf("%+.4f", x))

# "2000 null draws, seed 1", or "no null draws" when none were made (the seed
# is then NA, also with draws > 0 when nothing could be tested).
progress_draws <- function(s) {
  if (s$draws > 0 && !is.na(s$seed)) paste0(s$draws, " null draws, seed ", s$seed) else
    "no null draws"
}

# Numbers with two significant digits (keeping trailing zeros), p-values and
# their Monte Carlo SEs without a leading zero.
progress_num <- function(x) {
  ifelse(is.na(x), "NA", sub("\\.$", "", formatC(signif(x, 2L), digits = 2L, format = "fg", flag = "#")))
}

progress_p <- function(p) {
  if (is.na(p)) return("p not available")
  if (p < .001) return("p < .001")
  paste("p =", sub("^0\\.", ".", progress_num(p)))
}

# The SE of a doubled tail proportion: 2 * sqrt(q * (1 - q) / D) with q = p / 2.
progress_mc_se <- function(p, draws) {
  sub("^0\\.", ".", formatC(sqrt(p * (2 - p) / draws), digits = 1L, format = "fg"))
}

# The four answers for one pair (a one-row data frame of $pairs).
progress_pair_lines <- function(p, s) {
  versus <- p$block == "theory_vs_review"
  a <- p$review_a
  b <- p$review_b
  head <- paste0(p$relation, "  ", if (p$block == "theory") "theory ", a, " (", p$year_a, ")",
                 if (versus) " vs theory " else " -> ", b, " (", p$year_b, "): ")
  lead <- if (versus) paste0(b, " differs from ", a, " by ") else
    if (p$block == "theory") "Theory value moved by " else "Pooled estimate moved by "
  change <- if (is.na(p$change_p)) {
    paste0("4. ", lead, progress_num(p$change),
           if (p$block == "theory") " (SE 0: both values are exact, so no test)" else
             # A tau estimated as 0 leaves no SE where a larger tau would
             if (s$tau_gen[p$relation] %in% 0 && !is.na(p$p_stable_crps))
               " (SE 0 at the estimated tau of 0, so no test)" else " (SE 0, so no test)")
  } else {
    se <- if (p$block == "reviews" && p$overlap_known) {
      paste0("overlap-aware SE ", progress_num(p$change_se), if (!is.na(p$overlap_cor))
        paste0(", overlap r = ", sub("^0\\.", ".", sprintf("%.2f", p$overlap_cor))))
    } else if (!p$overlap_known) {
      paste0("SE ", progress_num(p$change_se), " if they share no samples; overlap unknown")
    } else {
      paste0("SE ", progress_num(p$change_se))
    }
    text <- paste0("4. ", lead, progress_num(p$change), " (", se, "): z = ",
                   sprintf("%.2f", p$change_z), ", ", progress_p(p$change_p))
    if (!p$overlap_known && !is.na(p$change_p_max))
      text <- c(text, paste0("     if one review's samples were nested in the other's and ",
                             "efficiently pooled: SE ",
                             progress_num(p$change_se_min), ", ", progress_p(p$change_p_max)))
    text
  }
  # The same usable members: the change compares two analyses of the same samples
  if (p$block == "reviews" && p$jaccard %in% 1 && p$change != 0)
    change <- c(change, paste0("     all samples with an estimate and SE that one of them pooled, the other pooled ",
                               "too: the difference comes from the analysis or from other samples"))
  if (p$n == 0L)
    return(c(paste0(head, "no sample is scored for both"),
             "  1-3. No forecasts to compare.", paste0("  ", change)))
  new <- p$block == "reviews" && s$holdout %in% c("after_cutoff", "after_review")
  head <- paste0(head, progress_count(p$n, if (new) "new sample" else "sample"), " from ",
                 progress_count(p$clusters, "paper"),
                 if (new) " both could not have pooled" else " scored for both")
  gain <- p$crps_gain
  first <- if (gain == 0) paste0("1. ", b, " forecast them as well as ", a) else
    paste0("1. ", b, " forecast them ", if (gain > 0) "better" else "worse", " by ",
           progress_num(abs(gain)), " CRPS")
  first <- paste0(first, if (is.na(p$crps_gain_se)) " (conditional SE needs 2 or more papers)" else
    paste0(" (conditional SE ", progress_num(p$crps_gain_se), "; t on ", p$clusters - 1L,
           " df, ", progress_p(p$crps_gain_p), ")"))
  expected <- if (p$expected_crps_gain == 0) "2. Expected from precision alone: 0" else
    paste0("2. Expected from ", b, "'s ", if (p$expected_crps_gain > 0) "greater" else "lower",
           " precision alone: ", progress_num(p$expected_crps_gain))
  stable <- if (is.na(p$p_stable_crps)) {
    if (s$draws == 0) {
      "3. Stable-effect test: not run (draws = 0)"
    } else if (p$block == "theory" && isTRUE(p$change_se == 0)) {
      paste0("3. Stable-effect test: none, because both values are exact (SE 0) and its null ",
             "takes each to equal the stable effect",
             if (!is.na(p$crps_gain_p)) "; use 1")
    } else {
      "3. Stable-effect test: none (its null draws do not vary)"
    }
  } else
    paste0("3. Stable-effect test (gain beyond precision, both values treated as estimates): ",
           progress_p(p$p_stable_crps), " (MC SE ", progress_mc_se(p$p_stable_crps, s$draws),
           ")")
  note <- if (p$clusters < 5L) {
    paste0("Note: ", progress_count(p$clusters, "paper"), ". Treat this as an illustration of ",
           "the method, not as evidence.")
  } else if (p$clusters < 10L) {
    paste0("Note: ", p$clusters, " papers, so the conditional SE in 1 is unreliable.")
  }
  c(head, paste0("  ", c(first, expected, stable, change, note)))
}

# The stable-effect tests of each checkpoint against the reference.
progress_review_lines <- function(r, s, several) {
  if (s$reference == "none") {
    cat("\nNo reference was fitted (reference = 'none'), so the checkpoints are not tested",
        "against one.\n")
    return(invisible())
  }
  reference <- if (s$reference == "cumulative") "cumulative meta-analysis" else
    "the samples available to each review"
  cat("\nCheckpoints vs ", reference, " (stable-effect test of skill beyond precision):\n",
      sep = "")
  tested <- r$n > 0L
  label <- if (several) paste(r$relation, r$review_id) else r$review_id
  for (i in which(tested)) {
    test <- if (is.na(r$p_stable_crps[i])) {
      if (s$draws > 0) "no test (its null draws do not vary)" else "not tested (draws = 0)"
    } else
      paste0(progress_p(r$p_stable_crps[i]), " (MC SE ",
             progress_mc_se(r$p_stable_crps[i], s$draws), ")")
    cat("  ", label[i], ": skill ", progress_skill(r$skill_crps[i]), ", expected ",
        progress_skill(r$expected_skill_crps[i]), ", ", test, "; ",
        progress_count(r$n[i], "sample"), " from ", progress_count(r$clusters[i], "paper"),
        "\n", sep = "")
  }
  if (any(!tested))
    cat("  No sample with a comparable reference: ", list_items(label[!tested]), "\n", sep = "")
  invisible()
}

# The pooled test of each relation, when it adds to the pair lines.
progress_relation_lines <- function(r, s) {
  show <- nrow(r) > 1L || any(r$pairs > 1L)
  if (!show) return(invisible())
  cat("\nPooled over the review pairs of each relation (stable-effect test",
      if (nrow(r) > 1L) ", Holm-adjusted across relations", "):\n", sep = "")
  for (i in seq_len(nrow(r))) {
    if (r$n[i] == 0L) {
      cat("  ", r$relation[i], ": no pair of reviews shares a scored sample\n", sep = "")
      next
    }
    test <- if (is.na(r$p_stable_crps[i])) {
      if (s$draws > 0) "no test (its null draws do not vary)" else "not tested (draws = 0)"
    } else
      paste0(progress_p(r$p_stable_crps[i]),
             if (nrow(r) > 1L) paste0(" (Holm ", sub("^p ", "", progress_p(r$p_holm_crps[i])),
                                      ")"))
    cat("  ", r$relation[i], ": gain ", progress_num(r$crps_gain[i]), " CRPS over ",
        progress_count(r$pairs[i], "pair"), " (", r$n[i], " rows from ",
        progress_count(r$clusters[i], "paper"), "), expected ",
        progress_num(r$expected_crps_gain[i]), ", ", test, "\n", sep = "")
  }
  invisible()
}

#' @rdname qtp_progress
#' @export
summary.qtp_progress <- function(object, ...) {
  structure(object$relations, class = c("qtp_progress_summary", "data.frame"),
            settings = object$settings)
}

#' @rdname qtp_progress
#' @export
print.qtp_progress_summary <- function(x, ...) {
  s <- attr(x, "settings")
  if (!is.null(s)) {
    cat("Progress pooled over the review pairs of each relation (pairs = '", s$pairs, "'; ",
        progress_draws(s), ")\n", sep = "")
  }
  print(structure(as.data.frame(x), settings = NULL), row.names = FALSE, ...)
  invisible(x)
}

#' @rdname qtp_progress
#' @export
as.data.frame.qtp_progress <- function(x, row.names = NULL, optional = FALSE, ...) {
  x$pairs
}

#' Plot the gains of checkpoint pairs
#'
#' Draws, for each pair of checkpoints compared by [qtp_progress()], the
#' mean gain of the later checkpoint (for `theory_vs_review` pairs, of the
#' theory value) on their common samples, with its conditional 95%
#' t-interval (\eqn{G - 1} degrees of freedom for \eqn{G} papers; no
#' interval with one paper). A tick marks the gain expected from the
#' difference in precision alone, and the marker is filled when the
#' stable-effect test gives \eqn{p < .05}. One panel per relation; pairs
#' without common samples are left out.
#'
#' @param x A `qtp_progress` object.
#' @param y Unused.
#' @param measure `"crps"` (default) for the CRPS gain or `"log"` for the
#'   log-score gain.
#' @param ... Unused.
#' @return A ggplot object (ggplot2 must be installed).
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' progress <- qtp_progress(fit, draws = 50, seed = 1)
#' \donttest{
#' if (requireNamespace("ggplot2", quietly = TRUE)) plot(progress)
#' }
#' @export
plot.qtp_progress <- function(x, y, measure = c("crps", "log"), ...) {
  measure <- match.arg(measure)
  if (!inherits(x, "qtp_progress") || !is.data.frame(x$pairs))
    stop("Supply a result of qtp_progress()", call. = FALSE)
  if (!requireNamespace("ggplot2", quietly = TRUE))
    stop("Install ggplot2 to plot progress", call. = FALSE)
  p <- x$pairs[x$pairs$n > 0L, , drop = FALSE]
  if (!nrow(p))
    stop("No pair of checkpoints shares a scored sample, so there is no gain to plot",
         call. = FALSE)
  gain <- p[[paste0(measure, "_gain")]]
  se <- p[[paste0(measure, "_gain_se")]]
  half <- ifelse(p$clusters >= 2L & !is.na(se), stats::qt(.975, pmax(p$clusters - 1L, 1L)) * se,
                 NA_real_)
  label <- paste0(p$review_a, ifelse(p$block == "theory_vs_review", " vs ", " -> "), p$review_b)
  tested <- p[[paste0("p_stable_", measure)]]
  data <- data.frame(relation = p$relation, pair = factor(label, rev(unique(label))),
                     gain = gain, lower = gain - half, upper = gain + half,
                     expected = p[[paste0("expected_", measure, "_gain")]],
                     kind = ifelse(p$block == "reviews", "reviews", "with a theory value"),
                     test = factor(ifelse(is.na(tested), "not tested",
                                          ifelse(tested < .05, "stable-effect p < .05",
                                                 "stable-effect p >= .05")),
                                   c("stable-effect p < .05", "stable-effect p >= .05",
                                     "not tested")))
  draws <- progress_draws(x$settings)
  colours <- stats::setNames(review_colours, c("reviews", "with a theory value"))
  aes <- ggplot2::aes
  intervals <- data[!is.na(data$lower), , drop = FALSE]
  ggplot2::ggplot(data, aes(x = .data$gain, y = .data$pair, colour = .data$kind)) +
    ggplot2::geom_vline(xintercept = 0, colour = "grey50") +
    ggplot2::geom_segment(data = intervals, aes(x = .data$lower, xend = .data$upper,
                                                yend = .data$pair)) +
    ggplot2::geom_point(aes(x = .data$expected), shape = 124, size = 5) +
    ggplot2::geom_point(aes(shape = .data$test), size = 2.5, fill = "white") +
    ggplot2::scale_shape_manual(values = c("stable-effect p < .05" = 16,
                                           "stable-effect p >= .05" = 21, "not tested" = 4),
                                name = NULL) +
    ggplot2::scale_colour_manual(values = colours, name = NULL) +
    ggplot2::facet_wrap(~relation, scales = "free_y") +
    ggplot2::labs(x = paste(if (measure == "crps") "CRPS" else "Log-score",
                            "gain (positive favors the second checkpoint)"),
                  y = NULL,
                  caption = paste0("Bars: conditional 95% t-intervals. Ticks: gain expected ",
                                   "from precision alone.\nStable-effect test: ", draws, ".")) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom", legend.box = "vertical")
}
