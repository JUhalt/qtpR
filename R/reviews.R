# Study-level review checkpoints. qtp_reviews() scores each review of a
# relation (meta-analysis, systematic review, data evaluation) as a forecast
# of the primary samples it did not pool.
#
# Structure of fit$linear (internal; read by qtp_progress() for the null draws
# of the stable-effect tests and for the change test). Everything a forecaster
# does with the samples is linear in their estimates, so the null model can be
# drawn as matrix products. fit$linear is a named list with one element per
# relation that has both usable samples and at least one review row, in the
# order of fit$samples. The element for relation r is a list:
#   relation    the relation label.
#   sample_id   the usable samples of r (estimate and se present), in
#               fit$samples order (year, sample_id). The null model draws one
#               value y*_i per entry; every index below refers to this order.
#   paper_id    their paper IDs; paper: paper indices 1..G (match() order).
#   year, se, estimate   their years, sampling SEs s_i and estimates.
#   tau         their scoring tau_j (as fit$samples$tau).
#   tau_gen, paper_cor   the generating tau and paper correlation of the null
#               model: Sigma_ii = s_i^2 + tau_gen^2, Sigma_il = paper_cor *
#               tau_gen^2 when i and l share a paper, 0 otherwise.
#   tau_source  where tau_gen comes from: "relation" (estimated from the usable
#               samples of r), "supplied", "other relations", "none (0)" or "one
#               paper" (samples that share one true effect, paper_cor = 1).
#   tau_samples the number of usable samples behind a tau_gen from "relation", NA
#               otherwise. The tests allow for the uncertainty of such a tau_gen
#               only.
#   cum         integer positions (sorted) of the targets of the cumulative
#               reference: the samples scored in at least one review row of r
#               that have a non-empty pool. The pool of target j is every
#               sample i with year[i] < year[j] and paper[i] != paper[j],
#               weighted 1 / (se[i]^2 + tau[j]^2) and normalized.
#               linear_weights(l, cum) gives these weights as a dense
#               targets x samples matrix (rows sum to 1), so the references
#               are drop(linear_weights(l, cum) %*% y). Weights are stored as
#               rules, not matrices, to keep the fit small (a dense matrix per
#               review is about 30 MB for 2,000 samples); build them once per
#               relation, in blocks of targets for large relations.
#   reviews     named list by review_id, in fit$reviews order, of lists:
#     review_id, kind, year, cutoff_year
#     members   integer positions (in sample_id) of the review's usable
#               members M_c, in sample order (integer(0) for none).
#     m, k      m_c = length(members) and the k used: k_c or, when k is
#               blank, the number of members in the data, also those without
#               an estimate or SE (NA when no member has both, or for theory
#               rows).
#     published list(defined, delta, a, U, Q, pi): normalized weights a over
#               the members (tau* weights; the recomputation weights for
#               model = "other"; numeric(0) without members), U = U_c, the
#               null variance at tau_gen (5.5), Q = a' Sigma a (0 without
#               members), pi = min(1, m/k, sqrt(U/Q)) (0 without members).
#               defined = FALSE (U NA) without a published estimate and SE.
#     recomputed list(defined, delta, tau_w, a, U): the random-effects pool of
#               the members with tau_w: normalized weights a and U = a' Sigma a
#               (defined = FALSE, a = numeric(0) without members).
#     theta     the commitment this fit scores, as a linear form:
#               list(defined, delta, weight, resid_var, var, a, cover, base,
#               share). Under H0 (mu = 0)
#               theta* = sum(weight * y*[members]) + sqrt(resid_var) * Z with
#               Z ~ N(0, 1) independent, so Var(theta*) = var (U_c of the
#               change test). Published: weight = pi * a, resid_var =
#               max(0, U - pi^2 Q). Recomputed: weight = a, resid_var = 0.
#               No members or theory: weight = 0, resid_var = U. The overlap
#               covariance of two reviews is weight_a' Sigma weight_b over the
#               union of their members. For another tau, var = base + share *
#               tau^2, and pi follows from it, a and cover = m/k (1 for a
#               recomputed review); see progress_checkpoint().
#     avail     list(target, pool): target = sorted positions of the samples
#               in the scored rows of the review with a non-empty available
#               pool (integer(0) for none); pool = positions of the review's
#               available samples (members and the unpooled samples with year
#               < cutoff_year). The pool of target j is pool minus paper[j],
#               weighted as for `cum`: linear_weights(l, avail$target,
#               avail$pool).

#' Score reviews as forecasts of the samples they did not pool
#'
#' Treats each review of a relation (a meta-analysis, systematic review,
#' data evaluation or adjustment) as a dated checkpoint of what the field's
#' evidence says, and scores its pooled estimate as a forecast of the
#' primary samples it did not pool and could not have pooled. Rows are
#' primary samples, so every sample enters once: overlapping reviews are not
#' double counted, and heterogeneity is estimated from samples rather than
#' from the spread of reviews. Each review is scored with the proper scoring
#' rules of [qtp_accuracy()] and compared with a running meta-analysis of the
#' samples published earlier.
#'
#' The forecast target is the published sample estimates, not the true
#' effects: a review that anticipates publication bias is right about the
#' literature it forecasts.
#'
#' @section Data:
#' `samples` has one row per effect estimate of a primary sample (see
#' [qtp_samples()] and `qtp_template(type = "samples")`). `reviews` has one
#' row per review and relation, with the fixed column names of
#' `qtp_template(type = "reviews")`: `review_id`, `relation`, `year` (of
#' publication), `cutoff_year` (the last year searched; blank means `year`),
#' `estimate`, `se` and `tau` (the published pooled estimate, its standard
#' error and the between-sample SD, on the samples' analysis scale), `k` (the
#' number of independent samples pooled), `model`, `kind` (`review` or
#' `theory`), `corrected`, `metric` and `label`. Which samples each review
#' pooled comes from the samples' `pooled_in` column and from `membership`.
#'
#' `metric` names the scale of the estimate. Within a relation, all metrics
#' that samples and reviews state must be the same text; otherwise the fit
#' stops. A blank `metric` is read as that of the relation's other rows, and an
#' issue names these rows, because a review on another scale would be scored
#' as it stands. State `metric` for every sample and every review. An optional
#' column `se_metric`, in the samples or the reviews, names the scale of the
#' SE; the fit stops when it differs from `metric`. A table made by
#' [qtp_samples()] does not keep `se_metric`, so state `metric` for the samples
#' as well.
#'
#' What to enter for common kinds of review:
#'
#' | What the review reports | `estimate` | `se` | `tau` | `model` |
#' |---|---|---|---|---|
#' | Random-effects mean with a Wald 95% CI (DL, REML, PM) | on the analysis scale (log OR, Fisher z, ...) | `qtp_se_from_ci(lower, upper, transform = )` | reported tau, transformed (not I^2) | `random` |
#' | Fixed- or common-effect mean | as above | as above | blank | `fixed` |
#' | Hartung-Knapp-Sidik-Jonkman interval | as above | `qtp_se_from_ci(..., df = k - 1)` | reported tau | `other` |
#' | Multilevel or robust-variance meta-analysis | as above | its SE | reported total tau | `other` |
#' | Hunter-Schmidt bare-bones (r-bar, SD_r, SD_rho) | `atanh(r_bar)` | about `SD_r / (sqrt(k) * (1 - r_bar^2))` | about `SD_rho / (1 - r_bar^2)` | `random` |
#' | Psychometric (artifact-corrected) estimate | prefer the bare-bones values; otherwise set `corrected = TRUE` | | | |
#' | Bayesian meta-analysis | posterior mean | posterior SD | posterior median tau | `other` |
#' | PDG average with scale factor S | the average | the quoted error (already multiplied by S) | blank | `other` |
#' | CODATA recommended value | the value | its standard uncertainty | blank | `other` |
#' | A theory or model prediction | the predicted value | its stated uncertainty (0 = exact) | blank | `kind = theory` |
#'
#' Convert correlations with [qtp_fisher_z()] and confidence intervals with
#' [qtp_se_from_ci()]. A theory row is a dated external commitment with no
#' members; its `year` and `cutoff_year` give when the value was fixed.
#'
#' @section Which samples are scored:
#' Each sample \eqn{j} of a review's relation gets one status relative to
#' review \eqn{c}, with publication year \eqn{T_c} and cutoff \eqn{L_c}; the
#' first that applies wins:
#'
#' | Status | Condition |
#' |---|---|
#' | `pooled` | the review lists the sample as a member |
#' | `same_paper` | not pooled, but from the paper of a listed member |
#' | `missed` (`retrodiction` for theory rows) | published before the cutoff, \eqn{t_j < L_c} |
#' | `cutoff_year` | published in the cutoff year, \eqn{t_j = L_c} |
#' | `after_cutoff` | \eqn{L_c < t_j \le T_c} |
#' | `after_review` | \eqn{t_j > T_c} |
#'
#' `holdout` decides which statuses are scored: `"after_cutoff"` (default)
#' scores `after_cutoff` and `after_review` samples, `"after_review"` only
#' `after_review` samples, `"outside"` every sample except `pooled` and
#' `same_paper` ones (adding retrodictions), and `"none"` every sample,
#' including members scored in-sample. Members are never forecasts, a
#' sample from a member's paper shares that paper's effect, missed samples
#' were available but left out (perhaps for reasons tied to their effect),
#' and cutoff-year samples may or may not have been searchable. Rows without
#' a commitment are never scored.
#'
#' @section Commitments:
#' Notation: usable samples \eqn{i} with estimate \eqn{y_i}, sampling SE
#' \eqn{s_i} and paper \eqn{p_i}; \eqn{M_c} the usable members of review
#' \eqn{c} in the data, \eqn{m_c} their number, \eqn{k_c} the number of
#' samples it pooled (when `k` is blank, the number of its members in the
#' data, also those without an estimate or SE, as long as one member has
#' both; as with a given `k`, the \eqn{m_c} usable members then stand in for
#' all, so \eqn{u} is right only if their SEs are typical); \eqn{W = \sum w} for
#' weights \eqn{w}; and the paper cross term
#' \deqn{X(a) = \sum_p \left(\sum_{i \in p} a_i\right)^2 - \sum_i a_i^2.}
#' A forecaster with mean \eqn{\delta} and uncertainty \eqn{u} predicts
#' sample \eqn{j} with \eqn{N(\delta, s_j^2 + u^2 + \tau_j^2)}.
#'
#' **Published** (`commitment = "published"`): \eqn{\delta_c} is the
#' published estimate and `delta_se` its stated SE. Its uncertainty
#' \eqn{u} (column `commitment_sd`) adds the heterogeneity its weights carry.
#' The review's own heterogeneity \eqn{\tau_*} is 0 for `model = "fixed"` or
#' \eqn{k_c = 1}, the published `tau` when given, and otherwise the
#' \eqn{t \ge 0} that solves
#' \eqn{m_c / (k_c \sum_{i \in M_c} 1 / (s_i^2 + t^2)) = SE_c^2}
#' (back-solved from the published SE; 0 when the SE is not above that of
#' \eqn{t = 0}, the fixed-effect SE). With \eqn{w_i = 1/(s_i^2 + \tau_*^2)}
#' over \eqn{M_c},
#' \deqn{h_c = \min\left(1, \frac{m_c}{k_c} \frac{\sum w_i^2}{W^2}\right), \quad
#'   g_c = \min\left(\frac{m_c}{k_c} \frac{X(w)}{W^2}, 1 - h_c\right)}
#' (\eqn{h_c = 1/k_c} and \eqn{g_c = 0} without members). The caps keep
#' \eqn{h_c \le 1} and \eqn{h_c + g_c \le 1}, as for any weighted mean of
#' \eqn{k_c} samples; they bind only when the data hold more members than
#' \eqn{k_c} (so \eqn{k_c = 1} always gives \eqn{h_c = 1} and
#' \eqn{g_c = 0}). Then
#' \deqn{u_{cj}^2 = \max(0, SE_c^2 - \tau_*^2 h_c) + \tau_j^2 h_c +
#'   \rho_p \tau_j^2 g_c,}
#' where \eqn{\rho_p} is `paper_cor`. For a random-effects SE whose \eqn{\tau}
#' matches, this is the variance of the pooled estimate about the mean
#' effect; a fixed-effect SE receives the missing \eqn{\tau^2 h_c}, and a
#' one-sample review gets \eqn{SE^2 + \tau^2}. With `model = "other"`, or a
#' random-effects review without `tau` and without members in the data,
#' \eqn{u = SE_c} as stated. A theory row has \eqn{u} = its `se` (blank
#' means 0).
#'
#' **Recomputed** (`commitment = "recomputed"`): the random-effects pool of
#' the members in the data, with weights \eqn{w_i = 1/(s_i^2 + \tau_w^2)},
#' \eqn{\delta_c = \sum w_i y_i / W} and `delta_se` \eqn{= \sqrt{1/W}}, where
#' \eqn{\tau_w} is the relation's \eqn{\tau} (with `tau = "prequential"`, the
#' estimate from the samples published up to the cutoff year). Its
#' uncertainty is the variance of the weighted mean when the true effects
#' vary with \eqn{\tau_j} and correlate \eqn{\rho_p} within papers:
#' \deqn{u_{cj}^2 = \frac{\sum w_i^2 (s_i^2 + \tau_j^2) + \rho_p \tau_j^2
#'   X(w)}{W^2}.}
#' Reviews without members in the data cannot be recomputed.
#'
#' @section Heterogeneity:
#' \eqn{\tau_j} is estimated from the samples table, where every sample
#' counts once (DerSimonian-Laird; see `tau`). `paper_cor` is the correlation
#' of the true effects of two samples from one paper. With
#' `paper_cor = "estimate"`, it is estimated per relation from the papers
#' with at least two usable samples, by a pooled within-paper
#' DerSimonian-Laird step with \eqn{w = 1/s^2} and \eqn{\bar y_p} the paper's
#' weighted mean:
#' \deqn{\tau_s^2 = \max\left(0, \frac{\sum_p Q_p - \sum_p (n_p - 1)}
#'   {\sum_p (W_p - \sum_{i \in p} w_i^2 / W_p)}\right), \quad
#'   Q_p = \sum_{i \in p} w_i (y_i - \bar y_p)^2,}
#' and `paper_cor` \eqn{= \min(1, \max(0, 1 - \tau_s^2 / \tau^2))} (0 when no
#' paper has two usable samples or \eqn{\tau = 0}). It matters only for
#' papers with several samples.
#'
#' @section References and skill:
#' The **cumulative** reference for sample \eqn{j} pools, with weights
#' \eqn{1/(s_i^2 + \tau_j^2)}, every usable sample published in an earlier
#' year from another paper. Its variance is the formula for \eqn{u_{cj}^2}
#' of a recomputed commitment; with `paper_cor = 0` it is \eqn{1/W}. The
#' **available** reference for review \eqn{c} pools what the review could
#' have pooled: its members and the samples it did not pool that were
#' published before its cutoff year, leaving out every sample of \eqn{j}'s
#' paper. Skill compares the review with the chosen reference
#' (`skill_crps = ref_crps - crps`, `skill_log = log_score - ref_log_score`;
#' positive favors the review) only where the reference is an equally or
#' better informed forecaster (`ref_status = "ok"`): for the cumulative
#' reference, samples published after the cutoff year; for the available
#' reference, every sample the review did not pool and that is not from a
#' member's paper. `expected_skill_crps` \eqn{= (\sqrt{P_{ref}} - \sqrt{P}) /
#' \sqrt{\pi}} and `expected_skill_log` \eqn{= \log(P_{ref}/P)/2}, with
#' \eqn{P} and \eqn{P_{ref}} the two predictive variances, are the skills
#' expected from the difference in precision alone when both forecasters are
#' calibrated and the effect is stable.
#'
#' Conditional standard errors of mean skill (as in [qtp_aggregate()]) take
#' the published values as fixed and cluster by paper; [qtp_progress()]
#' tests whether reviews beat the reference, and each other, beyond their
#' precision. Problems that do not stop the fit are collected in
#' `fit$issues` and raised as one warning. Sections 7 and 8 of
#' `vignette("getting-started", package = "qtpR")` walk through an example
#' and a simulation; the limitations are listed in [qtp_progress()].
#'
#' @param samples A data frame with one row per effect estimate of a primary
#'   sample (passed to [qtp_samples()] with the column arguments,
#'   `moderators` and `effect_cor`), or a table returned by [qtp_samples()]
#'   (the column arguments and `effect_cor` are then ignored, and its extra
#'   columns are kept as moderators unless `moderators` names some).
#' @param reviews A data frame with one row per review and relation and the
#'   columns of `qtp_template(type = "reviews")`; see Data. Further columns
#'   are kept in `fit$reviews`, unless they have the name of a column that
#'   the fit adds there (for example `included` or `coverage`; see Value):
#'   these are computed anew, and an issue names them. `fit$reviews` itself
#'   can be edited and passed back. It shows a blank `cutoff_year` as the
#'   publication year, so change both when you change `year` there.
#' @param membership `NULL` (default) to read membership from the samples'
#'   `pooled_in` column; `FALSE` to declare that no sample in the data was
#'   pooled by any review; or a data frame with columns `review_id`, either
#'   `sample_id` or `paper_id` (a paper stands for all its samples), and
#'   optionally `relation` (blank: every relation of the review), as in
#'   `qtp_template(type = "membership")`. It is combined with `pooled_in`.
#'   Without a `pooled_in` column, `NULL` is an error, because members scored
#'   as forecasts of themselves would flatter the reviews. A `pooled_in`
#'   column that is blank in every row is read as "no sample was pooled",
#'   with a warning.
#' @param commitment `"published"` (default) scores the published estimates;
#'   `"recomputed"` scores a random-effects pool of each review's members in
#'   the data. See Commitments.
#' @param holdout Which samples are scored: `"after_cutoff"` (default),
#'   `"after_review"`, `"outside"` or `"none"`; see Which samples are scored.
#' @param tau Between-sample SD of true effects. `"relation"` (default)
#'   estimates one value per relation from all its usable samples, each
#'   counted once; `"prequential"` estimates it for each sample from the
#'   samples published in strictly earlier years; or a nonnegative number,
#'   or a named vector with one value per relation. Fallbacks for relations
#'   with too few samples are those of [qtp()].
#' @param reference `"cumulative"` (default), `"available"` or `"none"`; see
#'   References and skill.
#' @param paper_cor Correlation of the true effects of two samples from one
#'   paper: `"estimate"` (default; see Heterogeneity) or a number between 0
#'   and 1.
#' @param effect_cor,moderators Passed to [qtp_samples()]: the correlation
#'   between the sampling errors of several effects from one sample, and
#'   the columns kept as moderators (copied to `fit$rows`).
#' @param relation,year,effect,se,sample,paper,pooled_in Column names in
#'   `samples`, as strings, variables holding strings, or bare names; see
#'   [qtp_samples()]. The reviews sheet has fixed column names.
#' @return An object of class `c("qtp_review_fit", "qtp_fit")`: a list with
#'   * `rows`: one row per review and sample of the review's relation, with
#'     columns `review_id`, `relation`, `kind`, `sample_id`, `paper_id`,
#'     `source_id` (= `paper_id`, the cluster for standard errors), `year`
#'     (the sample's), `review_year`, `cutoff_year`, `anchor_id`,
#'     `anchor_year`; `status`, `included`, `ref_status` (`ok`,
#'     `no_earlier_sample`, `not_comparable`, `in_sample`; `NA` with
#'     `reference = "none"`); `estimate`, `se`, `effects` and the
#'     moderators; `delta`, `delta_se` (the stated SE), `commitment_sd`
#'     (\eqn{u}), `anchor_type` (`published_review`, `recomputed_review` or
#'     `theory_derived`), `tau`, `tau_source`; the scores of
#'     [qtp_accuracy()] (`pred_sd`, `z`, `pit`, `log_score`, `crps`,
#'     `covered_50`, `covered_80`, `covered_95`), `signed_error`,
#'     `absolute_error`; the chosen reference `ref_delta`, `ref_delta_se`,
#'     `ref_log_score`, `ref_crps`, `skill_log`, `skill_crps`,
#'     `expected_skill_log`, `expected_skill_crps`; and the mean, SD, CRPS
#'     and log score of every forecaster: `pub_*` (published), `rec_*`
#'     (recomputed), `avail_*` and `cum_*` (the two references).
#'   * `samples`: the samples table with `tau`, `tau_source`, `cum_delta`
#'     and `cum_sd`, sorted by relation, year and `sample_id`.
#'   * `reviews`: the reviews, sorted by relation, cutoff year, publication
#'     year and `review_id`, with `cutoff_year`, `model`, `kind` and
#'     `corrected` filled in, plus `cutoff_supplied` and `corrected_supplied`
#'     (`FALSE` where the cell was blank), `members_in_data`,
#'     `k_used`, `coverage` (`members_in_data / k`, `NA` when `k` is blank),
#'     `tau_star`, `tau_star_source`, `h_published`, `g_published`,
#'     `rec_estimate`, `rec_se`, `rec_tau`, `discrepancy` (published minus
#'     recomputed), `discrepancy_se_units` (in published SEs),
#'     `commitment_status` (`ok`, `no_published_estimate`,
#'     `no_members_in_data` or `no_eligible_samples`), the counts of samples
#'     by status (`n_pooled`, `n_same_paper`, `n_missed`, `n_retrodiction`,
#'     `n_cutoff_year`, `n_after_cutoff`, `n_after_review`), `included`,
#'     `scored` and `scored_papers`.
#'   * `membership`: the resolved membership, one row per review, relation
#'     and pooled sample, with `paper_id` and `via` (`pooled_in`,
#'     `membership` or `membership (paper)`).
#'   * `paper_cor_used` and `tau_gen`: per relation, the paper correlation
#'     and the \eqn{\tau} of the null model of [qtp_progress()].
#'   * `sheet`: the effect rows of `samples`, one per row and in its order,
#'     with the `relation`, `sample_id`, `paper_id` and `year` of their
#'     sample, `sheet_row` (the row, as in `sheet_rows` of
#'     [qtp_samples()]), the effect's own `estimate` and `se`, and the
#'     sheet's other columns. [qtp_check()] reads the CI bounds, sample sizes
#'     and effect types there, so they need not be moderators. `NULL` when
#'     `samples` is a table returned by [qtp_samples()].
#'   * `linear`: internal quantities for [qtp_progress()].
#'   * the settings `commitment`, `holdout`, `tau`, `reference`,
#'     `paper_cor`, `effect_cor`, `moderators`, `evidence` (`"none"`), and
#'     `issues`.
#'
#'   [qtp_aggregate()] and [qtp_trajectory()] work on the fit; their
#'   program rows weight review-sample pairs. See also
#'   [summary()][summary.qtp_review_fit()] (accuracy and skill per review),
#'   [qtp_progress()] (did later checkpoints forecast better, beyond their
#'   precision?), [qtp_membership()] (the status grid), [qtp_decompose()] (why a review
#'   beat or trailed the running meta-analysis),
#'   [qtp_diagnostics()][qtp_diagnostics.qtp_review_fit()],
#'   [qtp_sensitivity()][qtp_sensitivity.qtp_review_fit()] and
#'   [plot()][plot.qtp_review_fit()].
#' @references Borenstein, M., Hedges, L. V., Higgins, J. P. T., &
#'   Rothstein, H. R. (2009). *Introduction to meta-analysis*. Wiley.
#'   \doi{10.1002/9780470743386}
#'
#'   DerSimonian, R., & Laird, N. (1986). Meta-analysis in clinical trials.
#'   *Controlled Clinical Trials, 7*(3), 177-188.
#'   \doi{10.1016/0197-2456(86)90046-2}
#'
#'   Gneiting, T., & Raftery, A. E. (2007). Strictly proper scoring rules,
#'   prediction, and estimation. *Journal of the American Statistical
#'   Association, 102*(477), 359-378. \doi{10.1198/016214506000001437}
#'
#'   Konstantopoulos, S. (2011). Fixed effects and variance components
#'   estimation in three-level meta-analysis. *Research Synthesis Methods,
#'   2*(1), 61-76. \doi{10.1002/jrsm.35}
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' fit
#' fit$issues
#' scored <- fit$rows[fit$rows$included, ]
#' scored[c("review_id", "sample_id", "status", "delta", "commitment_sd", "crps",
#'          "skill_crps")]
#' qtp_aggregate(fit, "review_id")[c("group", "accuracy_n", "mean_crps", "skill_crps")]
#' @export
qtp_reviews <- function(samples, reviews, membership = NULL,
                        commitment = c("published", "recomputed"),
                        holdout = c("after_cutoff", "after_review", "outside", "none"),
                        tau = "relation", reference = c("cumulative", "available", "none"),
                        paper_cor = "estimate", effect_cor = 0.8, moderators = NULL,
                        relation = "relation", year = "year", effect = "estimate", se = "se",
                        sample = "sample_id", paper = "paper_id", pooled_in = "pooled_in") {
  commitment <- match.arg(commitment)
  holdout <- match.arg(holdout)
  reference <- match.arg(reference)
  check_unit_interval(effect_cor, "effect_cor")
  if (!identical(paper_cor, "estimate")) check_unit_interval(paper_cor, "paper_cor", "'estimate' or ")
  columns <- NULL
  if (is.data.frame(samples) && !inherits(samples, "qtp_samples")) {
    env <- parent.frame()
    columns <- list(relation = substitute(relation), year = substitute(year),
                    effect = substitute(effect), se = substitute(se), sample = substitute(sample),
                    paper = substitute(paper), pooled_in = substitute(pooled_in))
    columns <- unlist(Map(function(expr, label) column_arg(expr, env, samples, label, "qtp_reviews()"),
                          columns, names(columns)))
  }
  prepared <- review_samples(samples, columns, moderators, effect_cor)
  s <- prepared$samples
  moderators <- prepared$moderators
  rv <- prepare_reviews(reviews)
  check_review_metrics(s, rv)
  if (!inherits(samples, "qtp_samples") && "se_metric" %in% names(samples))
    check_se_metrics(s, rv, blank_to_na(samples[[columns[["relation"]]]]), blank_to_na(samples$se_metric)) else
      check_se_metrics(s, rv)
  mem <- prepare_membership(membership, s, rv, prepared$has_pooled_in)

  # Heterogeneity: tau_j for scoring, tau_gen and paper_cor for the null model.
  tau_values <- resolve_tau(tau, s, s$usable)
  s$tau <- tau_values$tau
  s$tau_source <- tau_values$source
  first <- which(!duplicated(s$relation))
  own <- if (is.numeric(tau)) list(tau = s$tau[first], source = s$tau_source[first]) else
    tau_from(s$usable, s, first)
  tau_gen <- stats::setNames(own$tau, s$relation[first])
  tau_origin <- stats::setNames(own$source, s$relation[first])
  paper_cor_used <- paper_correlation(s, tau_gen, paper_cor)$value

  # Cumulative reference of every sample: earlier usable samples of other papers.
  s$cum_delta <- NA_real_
  s$cum_sd <- NA_real_
  for (r in names(tau_gen)) {
    idx <- which(s$relation == r)
    ref <- reference_pools(s, idx, idx[s$usable[idx]], paper_cor_used[[r]], earlier = TRUE)
    s$cum_delta[idx] <- ref$mean
    s$cum_sd[idx] <- ref$sd
  }

  parts <- info <- lin <- vector("list", nrow(rv))
  for (c in seq_len(nrow(rv))) {
    x <- rv[c, , drop = FALSE]
    r <- x$relation
    theory <- x$kind == "theory"
    idx <- which(s$relation == r)
    n <- length(idx)
    has_samples <- r %in% names(tau_gen)
    tg <- if (has_samples) tau_gen[[r]] else NA_real_
    pc <- if (has_samples) paper_cor_used[[r]] else 0
    listed <- s$sample_id[idx] %in% mem$table$sample_id[mem$table$review_id == x$review_id &
                                                          mem$table$relation == r]
    status <- sample_status(listed, s$paper_id[idx], s$year[idx], x$cutoff_year, x$year, theory)
    M <- idx[listed & s$usable[idx]]
    m <- length(M)
    k <- if (theory) NA_real_ else if (!is.na(x$k)) x$k else if (m) sum(listed) else NA_real_
    tau_j <- s$tau[idx]
    tau_w <- if (!m || theory) NA_real_ else if (identical(tau, "prequential"))
      tau_from(s$usable & s$year <= x$cutoff_year, s, idx[1L])$tau else s$tau[idx[1L]]
    rec <- recomputed_commitment(s$estimate[M], s$se[M], s$paper_id[M], tau_w, tau_j, tg, pc)
    pub <- published_commitment(x, s$se[M], s$paper_id[M], k, tau_j, tg, pc, rec$a)
    chosen <- if (commitment == "published" || theory) pub else rec
    included <- holdout_statuses(status, holdout) & chosen$defined
    pool <- idx[s$usable[idx] & (listed | s$year[idx] < x$cutoff_year)]
    avail <- reference_pools(s, idx, pool, pc)
    anchor <- if (theory) "theory_derived" else paste0(commitment, "_review")
    part <- data.frame(review_id = rep(x$review_id, n), relation = rep(r, n),
                       kind = rep(x$kind, n), sample_id = s$sample_id[idx],
                       paper_id = s$paper_id[idx], source_id = s$paper_id[idx],
                       year = s$year[idx], review_year = rep(x$year, n),
                       cutoff_year = rep(x$cutoff_year, n), anchor_id = rep(x$review_id, n),
                       anchor_year = rep(x$year, n), status = status, included = included,
                       estimate = s$estimate[idx], se = s$se[idx], effects = s$effects[idx],
                       delta = rep(chosen$delta, n), delta_se = rep(chosen$stated, n),
                       commitment_sd = chosen$u, anchor_type = rep(anchor, n), tau = tau_j,
                       tau_source = s$tau_source[idx], pub_delta = rep(pub$delta, n),
                       pub_sd = pub$u, rec_delta = rep(rec$delta, n), rec_sd = rec$u,
                       avail_delta = avail$mean, avail_sd = avail$sd,
                       cum_delta = s$cum_delta[idx], cum_sd = s$cum_sd[idx],
                       stringsAsFactors = FALSE)
    if (length(moderators)) {
      extra <- s[idx, moderators, drop = FALSE]
      rownames(extra) <- NULL
      part <- cbind(part, extra)
    }
    parts[[c]] <- part
    status_text <- if (chosen$defined) "ok" else if (commitment == "published" || theory)
      "no_published_estimate" else "no_members_in_data"
    discrepancy <- x$estimate - rec$delta
    info[[c]] <- data.frame(members_in_data = m, k_used = k,
                            coverage = if (theory || is.na(x$k)) NA_real_ else m / x$k,
                            tau_star = pub$tau_star, tau_star_source = pub$source,
                            h_published = pub$h, g_published = pub$g,
                            rec_estimate = rec$delta, rec_se = rec$stated, rec_tau = rec$tau_w,
                            discrepancy = discrepancy,
                            discrepancy_se_units = if (x$se %in% 0) NA_real_ else discrepancy / x$se,
                            commitment_status = status_text, stringsAsFactors = FALSE)
    pub_part <- pub[c("defined", "delta", "a", "U", "Q", "pi")]
    rec_part <- rec[c("defined", "delta", "tau_w", "a", "U")]
    theta <- if (commitment == "recomputed" && !theory) {
      list(defined = rec$defined, delta = rec$delta, weight = rec$a, resid_var = 0, var = rec$U,
           a = rec$a, cover = 1, base = sum(rec$a^2 * s$se[M]^2),
           share = sum(rec$a^2) + pc * paper_cross(rec$a, s$paper_id[M]))
    } else {
      weight <- if (pub$pi > 0) pub$pi * pub$a else numeric(m)
      share <- if (is.na(pub$h)) 0 else pub$h + pc * pub$g
      list(defined = pub$defined, delta = pub$delta, weight = weight,
           resid_var = if (pub$defined) max(0, pub$U - pub$pi^2 * pub$Q) else NA_real_,
           var = pub$U, a = pub$a, cover = if (m) m / k else 0, base = pub$sampling,
           share = share)
    }
    lin[[c]] <- list(review_id = x$review_id, relation = r, kind = x$kind, year = x$year,
                     cutoff_year = x$cutoff_year, members = M, m = m, k = k,
                     published = pub_part, recomputed = rec_part, theta = theta,
                     avail = pool)
  }
  d <- do.call(rbind, parts)
  rownames(d) <- NULL
  info <- do.call(rbind, info)
  usable_row <- !is.na(d$estimate) & !is.na(d$se)
  if (commitment == "recomputed" && any(rv$kind == "review") &&
      !any(info$members_in_data[rv$kind == "review"] > 0L))
    stop("commitment = 'recomputed' pools each review's members in the data, but no review has ",
         "a usable member among the samples (", list_items(paste0("'", rv$review_id, "'")), "). ",
         "Record which samples each review pooled (pooled_in or membership =), with their estimate ",
         "and se, or use commitment = 'published'.", call. = FALSE)
  if (!any(d$included & usable_row))
    stop(no_review_rows_message(d, rv, info, s, holdout, commitment), call. = FALSE)

  # Scores of the commitment and of every forecaster.
  acc <- qtp_accuracy(d$estimate, d$se, d$delta, d$commitment_sd, d$tau)
  d[names(acc)] <- acc
  d$signed_error <- d$estimate - d$delta
  d$absolute_error <- abs(d$signed_error)
  for (f in c("pub", "rec", "avail", "cum")) {
    sc <- qtp_accuracy(d$estimate, d$se, d[[paste0(f, "_delta")]], d[[paste0(f, "_sd")]], d$tau)
    d[[paste0(f, "_crps")]] <- sc$crps
    d[[paste0(f, "_log")]] <- sc$log_score
  }
  d <- add_reference(d, reference)
  d <- d[c(review_row_columns[1:17], moderators, review_row_columns[-(1:17)])]

  # Review summaries.
  key <- factor(paste(d$review_id, d$relation, sep = "\r"),
                levels = paste(rv$review_id, rv$relation, sep = "\r"))
  groups <- split(seq_len(nrow(d)), key)
  scored <- d$included & usable_row
  counts <- table(key, factor(d$status, review_statuses))
  for (st in review_statuses) info[[paste0("n_", st)]] <- as.integer(counts[, st])
  info$included <- vapply(groups, function(i) sum(d$included[i]), integer(1), USE.NAMES = FALSE)
  info$scored <- vapply(groups, function(i) sum(scored[i]), integer(1), USE.NAMES = FALSE)
  info$scored_papers <- vapply(groups, function(i) length(unique(d$paper_id[i][scored[i]])),
                               integer(1), USE.NAMES = FALSE)
  info$commitment_status[info$commitment_status == "ok" & info$scored == 0L] <-
    "no_eligible_samples"
  reviews_out <- cbind(rv[setdiff(names(rv), ".row")], info)
  rownames(reviews_out) <- NULL

  linear <- review_linear(s, d, lin, tau_gen, paper_cor_used, tau_origin)
  samples_out <- s
  rownames(samples_out) <- NULL
  attributes(samples_out)[c("class", "effect_cor", "composites", "has_pooled_in", "issues")] <-
    list(c("qtp_samples", "data.frame"), prepared$effect_cor, sum(s$effects > 1L),
         prepared$has_pooled_in, prepared$issues)
  fit <- structure(list(rows = d, samples = samples_out, reviews = reviews_out,
                        membership = mem$table, linear = linear,
                        paper_cor_used = paper_cor_used, tau_gen = tau_gen,
                        sheet = prepared$sheet, commitment = commitment, holdout = holdout,
                        tau = tau, reference = reference, paper_cor = paper_cor,
                        effect_cor = prepared$effect_cor, moderators = moderators,
                        evidence = "none"),
                   class = c("qtp_review_fit", "qtp_fit"))
  fit$issues <- c(prepared$issues, review_issues(fit, mem$issues, attr(rv, "not_kept"),
                                                 declared_none = isFALSE(membership)))
  if (length(fit$issues))
    warning("qtp_reviews() found ", length(fit$issues), " issue(s) to review ",
            "(see qtp_diagnostics(fit)):\n", paste0("* ", fit$issues, collapse = "\n"),
            call. = FALSE)
  fit
}

#' @export
print.qtp_review_fit <- function(x, ...) {
  d <- x$rows
  s <- x$samples
  rv <- x$reviews
  plural <- function(n, word) paste0(n, " ", word, if (n != 1L) "s")
  relations <- length(unique(rv$relation))
  n_theory <- length(unique(rv$review_id[rv$kind == "theory"]))
  cat("<qtp_review_fit> ", nrow(s), " samples (", plural(length(unique(s$paper_id)), "paper"),
      "), ", plural(length(unique(rv$review_id[rv$kind == "review"])), "review"),
      if (n_theory) paste0(" and ", plural(n_theory, "theory value")), " of ",
      plural(relations, "relation"), "\n", sep = "")
  cat("  commitment = '", x$commitment, "', holdout = '", x$holdout, "', reference = '",
      x$reference, "', tau = ", tau_label(x$tau), "\n", sep = "")
  reviewed <- intersect(names(x$paper_cor_used), rv$relation)
  if (identical(x$paper_cor, "estimate")) {
    papers <- paper_correlation(s, x$tau_gen, x$paper_cor)$papers
    text <- sprintf("%s %.2f from %s", reviewed, x$paper_cor_used[reviewed],
                    vapply(papers[reviewed], plural, character(1), word = "multi-sample paper"))
    cat("  paper_cor: estimated (", list_items(text), ")\n", sep = "")
  } else {
    cat("  paper_cor: ", format(x$paper_cor), " (supplied)\n", sep = "")
  }
  scored <- d$included & !is.na(d$estimate) & !is.na(d$se)
  reason <- ifelse(is.na(d$delta), "no commitment",
                   ifelse(d$included, "no estimate or SE", gsub("_", " ", d$status)))
  reasons <- c(gsub("_", " ", review_statuses), "no commitment", "no estimate or SE")
  counts <- table(factor(reason[!scored], reasons))
  cat("  scored: ", sum(scored), " review-sample pair", if (sum(scored) != 1L) "s", " from ",
      plural(length(unique(d$paper_id[scored])), "paper"), "; not scored: ",
      format_counts(stats::setNames(as.integer(counts), reasons)), "\n", sep = "")
  if (length(x$issues))
    cat("  ", length(x$issues), " issue(s): see fit$issues and qtp_diagnostics()\n", sep = "")
  cat("Use summary(), qtp_progress(), qtp_decompose(), qtp_membership() and plot() for results.\n")
  invisible(x)
}

check_review_fit <- function(fit) {
  if (!inherits(fit, "qtp_review_fit")) stop("Supply a fit returned by qtp_reviews()", call. = FALSE)
}

review_statuses <- c("pooled", "same_paper", "missed", "retrodiction", "cutoff_year",
                     "after_cutoff", "after_review")

review_row_columns <- c(
  "review_id", "relation", "kind", "sample_id", "paper_id", "source_id", "year", "review_year",
  "cutoff_year", "anchor_id", "anchor_year", "status", "included", "ref_status", "estimate", "se",
  "effects", "delta", "delta_se", "commitment_sd", "anchor_type", "tau", "tau_source",
  "pred_sd", "z", "pit", "log_score", "crps", "covered_50", "covered_80", "covered_95",
  "signed_error", "absolute_error", "ref_delta", "ref_delta_se", "ref_log_score", "ref_crps",
  "skill_log", "skill_crps", "expected_skill_log", "expected_skill_crps", "pub_delta", "pub_sd",
  "pub_crps", "pub_log", "rec_delta", "rec_sd", "rec_crps", "rec_log", "avail_delta",
  "avail_sd", "avail_crps", "avail_log", "cum_delta", "cum_sd", "cum_crps", "cum_log")

# Columns added to the samples table by qtp_reviews().
sample_fit_columns <- c("tau", "tau_source", "cum_delta", "cum_sd")

# Columns added to the reviews sheet by qtp_reviews().
review_fit_columns <- c(
  "cutoff_supplied", "corrected_supplied", "members_in_data", "k_used", "coverage",
  "tau_star", "tau_star_source", "h_published", "g_published", "rec_estimate", "rec_se", "rec_tau", "discrepancy",
  "discrepancy_se_units", "commitment_status", paste0("n_", review_statuses), "included",
  "scored", "scored_papers")

check_unit_interval <- function(x, name, alternative = "") {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 0 || x > 1)
    stop(name, " must be ", alternative, "a single number between 0 and 1", call. = FALSE)
}

# The samples table of a fit: built with build_samples() from effect rows, or
# taken from a qtp_samples table. Sorted by relation, year and sample_id.
review_samples <- function(samples, columns, moderators, effect_cor) {
  if (inherits(samples, "qtp_samples")) {
    absent <- setdiff(setdiff(sample_table_columns, "metric"), names(samples))
    if (length(absent))
      stop("samples lacks column(s) ", paste(absent, collapse = ", "), " of a qtp_samples ",
           "table; recreate it with qtp_samples()", call. = FALSE)
    issues <- attr(samples, "issues")
    used_cor <- attr(samples, "effect_cor")
    s <- as.data.frame(samples, stringsAsFactors = FALSE)
    if (is.null(moderators)) {
      moderators <- setdiff(names(s), c(sample_table_columns, sample_fit_columns,
                                        review_row_columns))
    } else {
      if (!is.character(moderators) || anyNA(moderators) || anyDuplicated(moderators))
        stop("moderators must be a character vector of distinct column names", call. = FALSE)
      absent <- setdiff(moderators, names(s))
      if (length(absent))
        stop("Moderator column(s) not found in samples: ", paste0("'", absent, "'", collapse = ", "),
             call. = FALSE)
    }
    # The checks of build_samples(), for a table that was changed since.
    stop_rows <- function(bad, text, ids = s$sample_id[bad]) if (length(bad))
      stop(text, ": ", describe_rows(bad, ids, "row"), "; recreate it with qtp_samples()",
           call. = FALSE)
    for (col in c("relation", "sample_id")) {
      s[[col]] <- blank_to_na(s[[col]])
      stop_rows(which(is.na(s[[col]])), paste("samples has a blank", col), NULL)
    }
    for (col in c("year", "estimate", "se"))
      s[[col]] <- as_numeric_column(s[[col]], paste0("samples: column '", col, "'"))
    stop_rows(which(is.na(s$year) | s$year != trunc(s$year)),
              "samples needs a whole year in every row")
    stop_rows(which(s$se <= 0),
              "samples has an se that is not positive (use NA if the SE is unknown)")
    if ("metric" %in% names(s)) {
      s$metric <- blank_to_na(s$metric)
      check_sample_metrics(s$metric, s$relation)
    }
    s$paper_id <- blank_to_na(s$paper_id)
    issues <- c(issues, blank_paper_issue(s$relation, s$sample_id, s$paper_id))
    s$paper_id[is.na(s$paper_id)] <- s$sample_id[is.na(s$paper_id)]
    s$pooled_in <- blank_to_na(s$pooled_in)
    s$pooled_in[is.na(s$pooled_in)] <- ""
    s$usable <- !is.na(s$estimate) & !is.na(s$se)
    key <- paste(s$relation, s$sample_id, sep = "\r")
    stop_rows(which(duplicated(key) | duplicated(key, fromLast = TRUE)),
              "samples has several rows for one sample and relation")
    # Review IDs that were filled in after qtp_samples() count as well.
    has_pooled_in <- isTRUE(attr(samples, "has_pooled_in")) ||
      any(lengths(split_ids(s$pooled_in)) > 0L)
    if (is.null(used_cor)) used_cor <- effect_cor
    sheet <- NULL
  } else if (is.data.frame(samples)) {
    s <- build_samples(samples, columns, moderators, effect_cor)
    issues <- attr(s, "issues")
    has_pooled_in <- attr(s, "has_pooled_in")
    used_cor <- effect_cor
    s <- as.data.frame(s, stringsAsFactors = FALSE)
    sheet <- review_sheet(samples, columns, s)
  } else {
    stop("samples must be a data frame with one row per effect estimate (see ",
         "qtp_template(type = \"samples\")) or a table returned by qtp_samples()", call. = FALSE)
  }
  if (!length(moderators)) moderators <- NULL
  clash <- intersect(moderators, review_row_columns)
  if (length(clash))
    stop("Moderator columns cannot share a name with a column of fit$rows (",
         paste(clash, collapse = ", "), "); rename them in samples", call. = FALSE)
  s <- s[order(s$relation, s$year, s$sample_id, method = "radix"), , drop = FALSE]
  rownames(s) <- NULL
  list(samples = s, moderators = moderators, issues = if (is.null(issues)) character() else issues,
       has_pooled_in = isTRUE(has_pooled_in), effect_cor = used_cor, sheet = sheet)
}

# The effect rows of a samples sheet, kept for the integrity checks of
# qtp_check() (CI bounds, sample size, effect type), which concern single
# effects rather than the composites of fit$samples. One row per row of
# `data`, in its order: the relation, sample_id, paper_id and year of the
# row's sample, sheet_row (the row of `data`, as in sheet_rows), the effect's
# estimate and se, then every other column of `data`. `s` is the table
# build_samples() made from `data` with `columns`.
review_sheet <- function(data, columns, s) {
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  columns <- c(columns, sample_defaults[setdiff(names(sample_defaults), names(columns))])
  rows <- lapply(strsplit(s$sheet_rows, ";", fixed = TRUE), as.integer)
  of <- integer(nrow(data))
  of[unlist(rows)] <- rep(seq_len(nrow(s)), lengths(rows))
  out <- data.frame(relation = s$relation[of], sample_id = s$sample_id[of],
                    paper_id = s$paper_id[of], year = s$year[of], sheet_row = seq_len(nrow(data)),
                    estimate = as_numeric_column(data[[columns[["effect"]]]], "estimate"),
                    se = as_numeric_column(data[[columns[["se"]]]], "se"), stringsAsFactors = FALSE)
  for (col in setdiff(names(data), c(columns, names(out)))) out[[col]] <- data[[col]]
  out
}

# Validates the reviews sheet, fills cutoff_year, model, kind and corrected,
# and sorts the rows by relation and date. Column .row keeps the input row.
# Columns with the name of one that the fit adds are dropped, because the fit
# computes them. A sheet with all of them is fit$reviews passed back (without
# corrected_supplied if the fit was made before version 0.3.0); in any other
# sheet they are the user's own, and the attribute "not_kept" names them.
prepare_reviews <- function(reviews) {
  if (!is.data.frame(reviews) || !nrow(reviews) || anyDuplicated(names(reviews)))
    stop("reviews must be a nonempty data frame with unique column names (see ",
         "qtp_template(type = \"reviews\"))", call. = FALSE)
  rv <- as.data.frame(reviews, stringsAsFactors = FALSE)
  not_kept <- intersect(names(rv), review_fit_columns)
  passed_back <- all(setdiff(review_fit_columns, "corrected_supplied") %in% not_kept)
  filled <- if (passed_back) as.character(rv$cutoff_supplied) %in% "FALSE"
  unflagged <- passed_back & as.character(rv[["corrected_supplied"]] %||% FALSE) %in% "FALSE"
  rv <- rv[setdiff(names(rv), not_kept)]
  absent <- setdiff(c("review_id", "relation", "year"), names(rv))
  if (length(absent))
    stop("reviews is missing column(s): ", paste(absent, collapse = ", "),
         ". See qtp_template(type = \"reviews\") for the expected layout.", call. = FALSE)
  rows <- seq_len(nrow(rv))
  for (col in c("review_id", "relation")) {
    rv[[col]] <- blank_to_na(rv[[col]])
    if (anyNA(rv[[col]]))
      stop(col, " is missing in reviews ", describe_rows(which(is.na(rv[[col]])), label = "row"),
           call. = FALSE)
  }
  id <- rv$review_id
  fail <- function(bad, text) if (length(bad))
    stop(text, ": ", describe_rows(bad, id[bad], "row"), call. = FALSE)
  fail(which(grepl(";", id, fixed = TRUE)),
       "review_id cannot contain ';', which separates review IDs in pooled_in")
  for (col in c("year", "cutoff_year", "estimate", "se", "tau", "k")) {
    rv[[col]] <- if (col %in% names(rv)) review_number(rv[[col]], col, id) else NA_real_
  }
  fail(which(is.na(rv$year) | rv$year != trunc(rv$year)),
       "year (the publication year) must be a whole year in every row of reviews")
  fail(which(rv$cutoff_year != trunc(rv$cutoff_year)), "cutoff_year must contain whole years")
  key <- paste(id, rv$relation, sep = "\r")
  dup <- unique(key[duplicated(key)])
  if (length(dup)) {
    text <- vapply(dup, function(k) {
      i <- which(key == k)
      paste0("'", id[i[1L]], "' for relation ", rv$relation[i[1L]], " (rows ",
             paste(i, collapse = ", "), ")")
    }, character(1))
    stop("Each review has one row per relation, but reviews repeats ", list_items(text),
         call. = FALSE)
  }
  fail(which(rv$cutoff_year > rv$year),
       "cutoff_year (the last year searched) cannot be later than year (the publication year)")
  fail(which(rv$se < 0), "se must be zero or positive (0 marks an exact theory value)")
  fail(which(rv$tau < 0), "tau must be zero or positive")
  fail(which(rv$k < 1 | rv$k != trunc(rv$k)),
       "k (the number of samples pooled) must be a positive whole number")
  for (col in c("model", "kind")) {
    allowed <- if (col == "model") c("random", "fixed", "other") else c("review", "theory")
    value <- if (col %in% names(rv)) tolower(blank_to_na(rv[[col]])) else rep(NA_character_, nrow(rv))
    bad <- which(!is.na(value) & !value %in% allowed)
    if (length(bad))
      stop(col, " must be ", paste(allowed, collapse = ", "), " or blank (blank means ", allowed[1L],
           "): ", list_items(paste0("'", id[bad], "' (row ", bad, ", ", col, " '",
                                    rv[[col]][bad], "')")), call. = FALSE)
    value[is.na(value)] <- allowed[1L]
    rv[[col]] <- value
  }
  stated <- if (is.null(rv[["corrected"]])) logical(nrow(rv)) else
    !is.na(blank_to_na(rv[["corrected"]]))
  rv$corrected <- review_flag(rv[["corrected"]], id)
  rv$corrected_supplied <- stated & !(unflagged & !rv$corrected)
  for (col in c("metric", "label"))
    rv[[col]] <- if (col %in% names(rv)) blank_to_na(rv[[col]]) else NA_character_
  # A blank cutoff year that the earlier fit filled in stays marked as blank,
  # like a blank flag above.
  if (passed_back) rv$cutoff_year[which(filled & rv$cutoff_year == rv$year)] <- NA
  if ("se_metric" %in% names(rv))
    check_metrics(data.frame(relation = rv$relation, metric = rv$metric,
                             se_metric = blank_to_na(rv$se_metric), stringsAsFactors = FALSE),
                  label = "reviews row")
  rv$cutoff_supplied <- !is.na(rv$cutoff_year)
  rv$cutoff_year[!rv$cutoff_supplied] <- rv$year[!rv$cutoff_supplied]
  rv$.row <- rows
  standard <- c("review_id", "relation", "year", "cutoff_year", "estimate", "se", "tau", "k",
                "model", "kind", "corrected", "metric", "label")
  added <- c("cutoff_supplied", "corrected_supplied", ".row")
  rv <- rv[c(standard, setdiff(names(rv), c(standard, added)), added)]
  rv <- rv[order(rv$relation, rv$cutoff_year, rv$year, rv$review_id, method = "radix"), ,
           drop = FALSE]
  rownames(rv) <- NULL
  attr(rv, "not_kept") <- if (!passed_back) not_kept
  rv
}

review_number <- function(x, col, ids) {
  if (is.factor(x)) x <- as.character(x)
  if (is.logical(x) && all(is.na(x))) return(as.numeric(x))
  if (is.character(x)) {
    value <- suppressWarnings(as.numeric(blank_to_na(x)))
    bad <- which(!is.na(blank_to_na(x)) & is.na(value))
    if (length(bad))
      stop(col, " in reviews must be a number: ", describe_rows(bad, ids[bad], "row"), call. = FALSE)
    x <- value
  }
  if (!is.numeric(x)) stop(col, " in reviews must be numeric", call. = FALSE)
  bad <- which(is.infinite(x))
  if (length(bad))
    stop(col, " in reviews must be finite: ", describe_rows(bad, ids[bad], "row"), call. = FALSE)
  as.numeric(x)
}

# Reads the `corrected` column: TRUE/FALSE, yes/no, 1/0 or blank (FALSE).
review_flag <- function(x, ids) {
  if (is.null(x)) return(rep(FALSE, length(ids)))
  if (is.logical(x)) return(x %in% TRUE)
  value <- tolower(blank_to_na(x))
  yes <- value %in% c("true", "t", "yes", "y", "1")
  bad <- which(!is.na(value) & !yes & !value %in% c("false", "f", "no", "n", "0"))
  if (length(bad))
    stop("corrected must be TRUE, FALSE or blank: ", describe_rows(bad, ids[bad], "row"),
         call. = FALSE)
  yes
}

# Stops when the samples and reviews of a relation use different metrics.
check_review_metrics <- function(s, rv) {
  if (all(is.na(rv$metric))) return(invisible())
  for (r in intersect(unique(s$relation), rv$relation)) {
    sm <- unique(stats::na.omit(s[["metric"]][s$relation == r]))
    rows <- which(rv$relation == r & !is.na(rv$metric))
    if (length(union(sm, rv$metric[rows])) < 2L) next
    if (length(sm) == 1L) rows <- rows[rv$metric[rows] != sm]
    alike <- same_metric_advice(c(sm, rv$metric[rows]))
    stop("Relation '", r, "' mixes effect metrics: ",
         if (length(sm)) paste0("the samples use ", paste(sm, collapse = ", "), " but "), "the reviews use ",
         describe_rows(rv$.row[rows], paste0(rv$review_id[rows], ": ", rv$metric[rows]), "row"),
         if (nzchar(alike)) alike else
           ". Put the reviews on the samples' analysis scale (for correlations, Fisher z; see qtp_fisher_z())",
         ".", call. = FALSE)
  }
}

# Stops when the scale of the SEs (se_metric) in one sheet of a relation differs
# from what the other sheet states. Each sheet alone was checked before.
# `relation` and `se_metric` are those of the samples' rows, when they have any.
check_se_metrics <- function(s, rv, relation = character(), se_metric = character()) {
  theirs <- if ("se_metric" %in% names(rv)) blank_to_na(rv$se_metric) else rep(NA_character_, nrow(rv))
  if (all(is.na(c(se_metric, theirs)))) return(invisible())
  for (r in intersect(unique(s$relation), rv$relation)) {
    use <- function(x, of) unique(stats::na.omit(x[of == r]))
    samples <- union(use(s[["metric"]], s$relation), use(se_metric, relation))
    reviews <- union(use(rv$metric, rv$relation), use(theirs, rv$relation))
    if (length(union(samples, reviews)) < 2L) next
    alike <- same_metric_advice(c(samples, reviews))
    stop("Relation '", r, "': the scales of the two sheets disagree (metric and se_metric): the samples state ",
         paste(samples, collapse = ", "), ", the reviews ", paste(reviews, collapse = ", "),
         if (nzchar(alike)) alike else
           ". Put them on one scale before scoring (for correlations, Fisher z; see qtp_fisher_z())",
         call. = FALSE)
  }
  invisible()
}

# Resolves membership (pooled_in and the membership data frame) into one row
# per review, relation and pooled sample, and the issue texts it raises.
prepare_membership <- function(membership, s, rv, has_pooled_in) {
  if (is.null(membership) && !has_pooled_in)
    stop("No membership information: add a pooled_in column, supply membership =, or set ",
         "membership = FALSE to declare that no sample in the data was pooled by any review",
         call. = FALSE)
  if (!is.null(membership) && !isFALSE(membership) && !is.data.frame(membership))
    stop("membership must be NULL (use the pooled_in column), FALSE (no sample in the data was ",
         "pooled by any review) or a data frame (see qtp_template(type = \"membership\"))",
         call. = FALSE)
  ids <- split_ids(s$pooled_in)
  n_ids <- lengths(ids)
  e <- data.frame(review_id = unlist(ids), relation = rep(s$relation, n_ids),
                  sample_id = rep(s$sample_id, n_ids), via = rep("pooled_in", sum(n_ids)),
                  origin = rep(paste("pooled_in of", s$sample_id), n_ids), stringsAsFactors = FALSE)
  issues <- list()
  if (isFALSE(membership)) {
    if (nrow(e))
      issues$ignored <- paste0("membership = FALSE declares that no sample was pooled, so the ",
                               "pooled_in entries of ", sum(n_ids > 0L), " sample(s) were ignored")
    e <- e[0L, , drop = FALSE]
  }
  unknown_review <- e[0L, c("review_id", "relation", "origin"), drop = FALSE]
  unknown_sample <- papers <- character()
  if (is.data.frame(membership)) {
    m <- as.data.frame(membership, stringsAsFactors = FALSE)
    if (!"review_id" %in% names(m) || !any(c("sample_id", "paper_id") %in% names(m)))
      stop("membership needs a review_id column and a sample_id or paper_id column. See ",
           "qtp_template(type = \"membership\") for the expected layout.", call. = FALSE)
    column <- function(name) if (name %in% names(m)) blank_to_na(m[[name]]) else
      rep(NA_character_, nrow(m))
    rid <- column("review_id")
    sid <- column("sample_id")
    pid <- column("paper_id")
    rel <- column("relation")
    if (anyNA(rid))
      stop("review_id is missing in membership ", describe_rows(which(is.na(rid)), label = "row"),
           call. = FALSE)
    bad <- which(is.na(sid) & is.na(pid))
    if (length(bad))
      stop("Each membership row needs a sample_id or a paper_id: ",
           describe_rows(bad, rid[bad], "row"), call. = FALSE)
    bad <- which(!is.na(sid) & !is.na(pid))
    if (length(bad))
      stop("Each membership row names either one sample (sample_id) or every sample of one ",
           "paper (paper_id), not both: ", describe_rows(bad, rid[bad], "row"), call. = FALSE)
    added <- list()
    for (i in seq_len(nrow(m))) {
      origin <- paste("membership row", i)
      rels <- if (is.na(rel[i])) unique(rv$relation[rv$review_id == rid[i]]) else rel[i]
      if (!any(rv$review_id == rid[i] & rv$relation %in% rels)) {
        unknown_review[nrow(unknown_review) + 1L, ] <- c(rid[i], rel[i], origin)
        next
      }
      hit <- if (!is.na(sid[i])) which(s$sample_id == sid[i] & s$relation %in% rels) else
        which(s$paper_id == pid[i] & s$relation %in% rels)
      if (!length(hit)) {
        what <- if (!is.na(sid[i])) c("sample", sid[i]) else c("paper", pid[i])
        ids <- if (!is.na(sid[i])) s$sample_id else s$paper_id
        # The exact ID under another relation (a wrong relation in the
        # membership sheet or in the samples), else a near match.
        other <- unique(s$relation[ids %in% what[2L] & !s$relation %in% rels])
        near <- if (length(other))
          paste0("in the data for relation ", paste(other, collapse = ", "), ", not ",
                 paste(rels, collapse = ", ")) else near_match(what[2L], ids)
        unknown_sample <- c(unknown_sample, paste0(what[1L], " '", what[2L], "' (", rid[i], "; ",
                                                   origin, if (nzchar(near)) "; ", near, ")"))
        next
      }
      added[[length(added) + 1L]] <-
        data.frame(review_id = rid[i], relation = s$relation[hit], sample_id = s$sample_id[hit],
                   via = if (is.na(sid[i])) "membership (paper)" else "membership",
                   origin = origin, stringsAsFactors = FALSE)
      if (is.na(sid[i]))
        papers <- c(papers, paste0("'", pid[i], "' (", rid[i], ": ",
                                   paste(s$sample_id[hit], collapse = ", "), ")"))
    }
    e <- do.call(rbind, c(list(e), added))
  }
  known <- paste(e$review_id, e$relation, sep = "\r") %in% paste(rv$review_id, rv$relation, sep = "\r")
  unknown_review <- rbind(unknown_review, e[!known, c("review_id", "relation", "origin")])
  e <- e[known, , drop = FALSE]
  if (nrow(unknown_review)) {
    labels <- unique(unknown_review$review_id)
    text <- vapply(labels, function(r) {
      x <- unknown_review[unknown_review$review_id == r, , drop = FALSE]
      parts <- trimws(strsplit(r, ",", fixed = TRUE)[[1L]])
      near <- if (r %in% rv$review_id) "" else if (length(parts) > 1L && all(parts %in% rv$review_id))
        "separate review IDs with semicolons" else near_match(r, rv$review_id)
      rels <- unique(stats::na.omit(x$relation))
      known <- if (r %in% rv$review_id) paste0(" for relation ", paste(rels, collapse = ", "))
      paste0("'", r, "'", known, " (", list_items(unique(x$origin), 3L),
             if (nzchar(near)) "; ", near, ")")
    }, character(1))
    issues$unknown_review <- paste0(length(labels), " review ID(s) in pooled_in or membership have ",
                                    "no row in reviews for that relation and were ignored: ",
                                    list_items(text))
  }
  if (length(unknown_sample))
    issues$unknown_sample <- paste0(length(unknown_sample), " membership entr(ies) name samples or ",
                                    "papers that are not in the data for the review's relation and ",
                                    "were ignored: ",
                                    list_items(unknown_sample))
  if (length(papers))
    issues$papers <- paste0(length(papers), " membership entr(ies) name a paper and were expanded ",
                            "to every sample of that paper in the relation: ", list_items(papers))
  theory <- paste(e$review_id, e$relation, sep = "\r") %in%
    paste(rv$review_id, rv$relation, sep = "\r")[rv$kind == "theory"]
  if (any(theory)) {
    x <- e[theory, , drop = FALSE]
    text <- vapply(unique(x$review_id), function(r) paste0("'", r, "' (",
      list_items(unique(x$sample_id[x$review_id == r]), 3L), ")"), character(1))
    issues$theory <- paste0("Theory rows have no members, so ", sum(theory), " membership ",
                            "entr(ies) for them were ignored: ", list_items(text))
    e <- e[!theory, , drop = FALSE]
  }
  key <- paste(e$review_id, e$relation, e$sample_id, sep = "\r")
  via <- vapply(split(e$via, factor(key, unique(key))),
                function(v) paste(sort(unique(v)), collapse = ";"), character(1))
  e <- e[!duplicated(key), , drop = FALSE]
  e$via <- unname(via)
  e$paper_id <- s$paper_id[match(paste(e$relation, e$sample_id, sep = "\r"),
                                 paste(s$relation, s$sample_id, sep = "\r"))]
  e <- e[order(e$relation, e$review_id, e$sample_id, method = "radix"),
         c("review_id", "relation", "sample_id", "paper_id", "via"), drop = FALSE]
  rownames(e) <- NULL
  list(table = e, issues = issues)
}

# "did you mean 'X'?" when a candidate differs from `id` only in case,
# spaces or punctuation; "" otherwise.
near_match <- function(id, candidates) {
  candidates <- unique(candidates[!is.na(candidates) & candidates != id])
  hit <- candidates[normalized_id(candidates) == normalized_id(id)]
  if (length(hit)) paste0("did you mean '", hit[1L], "'?") else ""
}

# Status of each sample of a review's relation (in the order of 5.2).
sample_status <- function(listed, paper_id, year, cutoff, review_year, theory) {
  out <- ifelse(year > review_year, "after_review", "after_cutoff")
  out[year == cutoff] <- "cutoff_year"
  out[year < cutoff] <- if (theory) "retrodiction" else "missed"
  out[paper_id %in% paper_id[listed]] <- "same_paper"
  out[listed] <- "pooled"
  as.character(out)
}

holdout_statuses <- function(status, holdout) {
  switch(holdout,
         after_cutoff = status %in% c("after_cutoff", "after_review"),
         after_review = status == "after_review",
         outside = !status %in% c("pooled", "same_paper"),
         none = rep(TRUE, length(status)))
}

# Sum over ordered pairs i != l of samples from one paper of a_i * a_l.
paper_cross <- function(a, paper) {
  multi <- paper %in% paper[duplicated(paper)]
  if (!any(multi)) return(0)
  sum(rowsum(a[multi], paper[multi], reorder = FALSE)^2) - sum(a[multi]^2)
}

# Weighted mean of y with weights 1 / (s^2 + w_tau^2), and its variance about
# the mean effect when the true effects vary with SD tau and correlate
# paper_cor within papers.
pool_samples <- function(y, s, paper, tau, paper_cor, w_tau = tau) {
  w <- 1 / (s^2 + w_tau^2)
  total <- sum(w)
  list(mean = sum(w * y) / total,
       var = sum(w^2 * (s^2 + tau^2)) / total^2 +
         paper_cor * tau^2 * paper_cross(w, paper) / total^2,
       weights = w / total)
}

# a' Sigma a under the generating model (tau_gen, paper_cor).
null_quad <- function(a, s, paper, tau_gen, paper_cor) {
  sum(a^2 * (s^2 + tau_gen^2)) + paper_cor * tau_gen^2 * paper_cross(a, paper)
}

# Pooled within-paper DerSimonian-Laird estimate of the sample-level variance
# tau_s^2, from the papers with at least two samples.
within_paper_tau2 <- function(y, s, paper) {
  multi <- paper %in% paper[duplicated(paper)]
  if (!any(multi)) return(list(tau2 = NA_real_, papers = 0L))
  papers <- split(which(multi), paper[multi])
  x <- vapply(papers, function(i) dl_parts(y[i], s[i]^2), numeric(2))
  list(tau2 = max(0, (sum(x["Q", ]) - (sum(multi) - length(papers))) / sum(x["denominator", ])),
       papers = length(papers))
}

# paper_cor per relation (supplied, or estimated as in section 5.3) and the
# number of papers with several usable samples.
paper_correlation <- function(s, tau_gen, paper_cor) {
  rels <- names(tau_gen)
  value <- stats::setNames(numeric(length(rels)), rels)
  papers <- stats::setNames(integer(length(rels)), rels)
  for (r in rels) {
    u <- s$relation == r & s$usable
    within <- within_paper_tau2(s$estimate[u], s$se[u], s$paper_id[u])
    papers[[r]] <- within$papers
    value[[r]] <- if (is.numeric(paper_cor)) paper_cor else
      if (!within$papers || tau_gen[[r]] == 0) 0 else
        # A share that is only rounding error would decide which random numbers are drawn
        drop_rounding(min(1, max(0, 1 - within$tau2 / tau_gen[[r]]^2)), 1)
  }
  list(value = value, papers = papers)
}

# The tau t >= 0 at which a random-effects pool of the members (SEs s),
# extrapolated to k samples, has the published SE: m / (k sum 1/(s^2 + t^2))
# = se^2. It is solved in units of se, so the units of the effects do not
# matter. The left side is at least t^2 / k, so the root is at most
# sqrt(k) * se. 0 when se is the SE at t = 0 (the fixed-effect SE) up to its
# rounding, or above it by floating-point error only; NA when it is smaller.
backsolve_tau <- function(se, s, k) {
  if (se == 0) return(NA_real_)
  m <- length(s)
  f <- function(t) m / (k * sum(1 / ((s / se)^2 + t^2))) - 1
  below <- sqrt(f(0) + 1) * se - se
  if (below > rounding_error(se)) return(NA_real_)
  if (below >= -floating_error * se) return(0)
  se * stats::uniroot(f, c(0, 2 * sqrt(k)), tol = 1e-12)$root
}

# How far a positive number read from a sheet can be from the number meant:
# half a unit in its last printed decimal place, plus floating-point error. A
# number carries 15 significant digits; the zeros at its end are not known to
# have been printed (.050 is read as .05), but those before the decimal point
# are.
rounding_error <- function(x) {
  text <- formatC(x, digits = 14L, format = "e", decimal.mark = ".")
  text <- strsplit(text, "e", fixed = TRUE)[[1L]]
  places <- nchar(sub("0+$", "", sub("^[^.]*\\.", "", text[1L]))) - as.integer(text[2L])
  .5 * 10^-max(0, places) + floating_error * x
}

# The published commitment of review row x (section 5.5), given its usable
# members (SEs se_m, papers paper_m), the k used, the scoring tau of each row
# (tau_j), the null model (tau_gen, paper_cor) and the weights used for
# model = "other" reviews with members (a_other). `sampling` is the part of its
# variance that does not depend on tau.
published_commitment <- function(x, se_m, paper_m, k, tau_j, tau_gen, paper_cor, a_other) {
  m <- length(se_m)
  out <- list(defined = FALSE, delta = NA_real_, stated = NA_real_,
              u = rep(NA_real_, length(tau_j)), tau_star = NA_real_, source = NA_character_,
              h = NA_real_, g = NA_real_, a = numeric(0), U = NA_real_, Q = 0, pi = 0,
              sampling = NA_real_)
  if (x$kind == "theory") {
    out$source <- "theory"
    if (is.na(x$estimate)) return(out)
    stated <- if (is.na(x$se)) 0 else x$se
    out[c("defined", "delta", "stated", "U", "sampling")] <-
      list(TRUE, x$estimate, stated, stated^2, stated^2)
    out$u[] <- stated
    return(out)
  }
  if (is.na(x$estimate) || is.na(x$se)) return(out)
  out[c("defined", "delta", "stated")] <- list(TRUE, x$estimate, x$se)
  a <- numeric(0)
  tau_star <- NA_real_
  if (x$model == "other") {
    source <- "as stated (model other)"
    a <- a_other
  } else if (x$model == "fixed" || k %in% 1) {
    tau_star <- 0
    source <- if (k %in% 1) "k = 1" else "fixed"
  } else if (!is.na(x$tau)) {
    tau_star <- x$tau
    source <- "published"
  } else if (m) {
    tau_star <- backsolve_tau(x$se, se_m, k)
    source <- "back-solved"
    if (is.na(tau_star)) {
      tau_star <- 0
      source <- "0 (SE below the members' fixed-effect SE)"
    }
  } else {
    source <- "as stated (no tau, no members)"
  }
  if (!is.na(tau_star) && is.na(k)) source <- "as stated (k unknown)"
  out$source <- source
  if (startsWith(source, "as stated")) {
    out$u[] <- x$se
    out$U <- out$sampling <- x$se^2
  } else {
    if (m) {
      w <- 1 / (se_m^2 + tau_star^2)
      total <- sum(w)
      h <- (m / k) * sum(w^2) / total^2
      g <- (m / k) * paper_cross(w, paper_m) / total^2
      # A weighted mean of k samples has h <= 1 and h + g <= 1. The m / k
      # extrapolation can exceed this only when the data hold more members
      # than k (m > k; for k = 1 it gives exactly h = 1, g = 0).
      h <- min(1, h)
      g <- min(g, 1 - h)
      a <- w / total
    } else {
      h <- 1 / k
      g <- 0
    }
    sampling <- max(0, x$se^2 - tau_star^2 * h)
    out$u <- sqrt(sampling + tau_j^2 * h + paper_cor * tau_j^2 * g)
    out[c("tau_star", "h", "g", "U", "sampling")] <-
      list(tau_star, h, g, sampling + tau_gen^2 * h + paper_cor * tau_gen^2 * g, sampling)
  }
  if (length(a)) {
    out$a <- a
    out$Q <- null_quad(a, se_m, paper_m, tau_gen, paper_cor)
    if (out$Q > 0) out$pi <- min(1, m / k, sqrt(out$U / out$Q))
  }
  out
}

# The random-effects pool of the usable members with tau_w (section 5.6).
recomputed_commitment <- function(y_m, se_m, paper_m, tau_w, tau_j, tau_gen, paper_cor) {
  if (!length(y_m))
    return(list(defined = FALSE, delta = NA_real_, stated = NA_real_,
                u = rep(NA_real_, length(tau_j)), tau_w = NA_real_, a = numeric(0), U = NA_real_))
  pool <- pool_samples(y_m, se_m, paper_m, tau_w, paper_cor)
  taus <- unique(tau_j)
  v <- vapply(taus, function(t) pool_samples(y_m, se_m, paper_m, t, paper_cor, w_tau = tau_w)$var,
              numeric(1))
  list(defined = TRUE, delta = pool$mean, stated = sqrt(1 / sum(1 / (se_m^2 + tau_w^2))),
       u = sqrt(v[match(tau_j, taus)]), tau_w = tau_w, a = pool$weights,
       U = null_quad(pool$weights, se_m, paper_m, tau_gen, paper_cor))
}

# Unnormalized reference weights: one row per target (tau, year, paper), one
# column per candidate (se, year, paper). A candidate gets 1 / (se^2 + tau^2)
# with the target's tau if it comes from another paper and, with earlier =
# TRUE, an earlier year; otherwise 0.
pool_weights <- function(se, year, paper, t_tau, t_year, t_paper, earlier) {
  keep <- outer(t_paper, paper, `!=`)
  if (earlier) keep <- keep & outer(t_year, year, `>`)
  keep / outer(t_tau^2, se^2, `+`)
}

# For each target sample (indices into s), pools the candidates in `pool`
# (indices into s) that come from another paper and, with earlier = TRUE,
# were published in an earlier year, with the target's tau: the mean and SD
# of pool_samples(), computed for blocks of targets at once. NA for a target
# with an empty pool.
reference_pools <- function(s, targets, pool, paper_cor, earlier = FALSE) {
  n <- length(targets)
  mean <- sd <- rep(NA_real_, n)
  if (!n || !length(pool)) return(list(mean = mean, sd = sd))
  y <- s$estimate[pool]
  se <- s$se[pool]
  paper <- s$paper_id[pool]
  multi <- paper %in% paper[duplicated(paper)]
  for (block in split(seq_len(n), (seq_len(n) - 1L) %/% 256L)) {
    j <- targets[block]
    tau <- s$tau[j]
    w <- pool_weights(se, s$year[pool], paper, tau, s$year[j], s$paper_id[j], earlier)
    total <- rowSums(w)
    w2 <- w^2
    v <- drop(w2 %*% se^2) + tau^2 * rowSums(w2)
    cross <- if (any(multi))
      colSums(rowsum(t(w[, multi, drop = FALSE]), paper[multi], reorder = FALSE)^2) -
        rowSums(w2[, multi, drop = FALSE]) else 0
    empty <- !is.na(total) & total == 0
    mean[block] <- ifelse(empty, NA_real_, drop(w %*% y) / total)
    sd[block] <- ifelse(empty, NA_real_, sqrt(v / total^2 + paper_cor * tau^2 * cross / total^2))
  }
  list(mean = mean, sd = sd)
}

# The reference weights of the targets `target` (positions in l$sample_id) of
# an element l of fit$linear: a targets x samples matrix whose rows sum to 1,
# so the references are drop(linear_weights(l, target) %*% y). pool = NULL
# gives the cumulative reference (earlier years, other papers); otherwise the
# candidates are the positions in pool, minus the target's paper (the
# available reference of a review). Build it in blocks of targets for large
# relations.
linear_weights <- function(l, target, pool = NULL) {
  candidates <- if (is.null(pool)) seq_along(l$sample_id) else pool
  w <- pool_weights(l$se[candidates], l$year[candidates], l$paper[candidates], l$tau[target],
                    l$year[target], l$paper[target], earlier = is.null(pool))
  out <- matrix(0, length(target), length(l$sample_id),
                dimnames = list(l$sample_id[target], l$sample_id))
  out[, candidates] <- w / rowSums(w)
  out
}

# Adds ref_status, the chosen reference, skill and the precision-only
# expectations (section 5.8).
add_reference <- function(d, reference) {
  d$ref_delta <- d$ref_delta_se <- d$ref_log_score <- d$ref_crps <- NA_real_
  d$ref_status <- NA_character_
  if (reference != "none") {
    f <- if (reference == "cumulative") "cum" else "avail"
    comparable <- if (reference == "cumulative") c("after_cutoff", "after_review") else
      c("missed", "retrodiction", "cutoff_year", "after_cutoff", "after_review")
    d$ref_status <- ifelse(d$status %in% c("pooled", "same_paper"), "in_sample",
                           ifelse(!d$status %in% comparable, "not_comparable",
                                  ifelse(is.na(d[[paste0(f, "_delta")]]), "no_earlier_sample", "ok")))
    ok <- d$ref_status == "ok"
    d$ref_delta[ok] <- d[[paste0(f, "_delta")]][ok]
    d$ref_delta_se[ok] <- d[[paste0(f, "_sd")]][ok]
    d$ref_log_score[ok] <- d[[paste0(f, "_log")]][ok]
    d$ref_crps[ok] <- d[[paste0(f, "_crps")]][ok]
  }
  d$skill_log <- d$log_score - d$ref_log_score
  d$skill_crps <- d$ref_crps - d$crps
  skill <- !is.na(d$skill_crps)
  p <- d$pred_sd^2
  p_ref <- d$se^2 + d$ref_delta_se^2 + d$tau^2
  d$expected_skill_log <- ifelse(skill, 0.5 * log(p_ref / p), NA_real_)
  d$expected_skill_crps <- ifelse(skill, (sqrt(p_ref) - sqrt(p)) / sqrt(pi), NA_real_)
  d
}

# Message for a fit without any scorable review-sample pair.
no_review_rows_message <- function(d, rv, info, s, holdout, commitment) {
  start <- paste0("No review-sample pair can be scored with holdout = '", holdout, "'")
  if (!nrow(d))
    return(paste0(start, ": no relation of the reviews has samples in the data (reviews: ",
                  list_items(unique(rv$relation)), "; samples: ", list_items(unique(s$relation)),
                  "). Check that the relation labels of the two sheets match."))
  usable <- !is.na(d$estimate) & !is.na(d$se)
  reason <- ifelse(is.na(d$delta), "no commitment", gsub("_", " ", d$status))
  reasons <- c(gsub("_", " ", review_statuses), "no commitment")
  counts <- table(factor(reason[!d$included], reasons))
  lacking <- sum(d$included & !usable)
  status <- table(info$commitment_status[info$commitment_status != "ok"])
  # Reviews and theory rows without a commitment, among those with samples
  blank <- info$commitment_status != "ok" & rv$relation %in% d$relation
  theory <- rv$kind == "theory"
  listed <- paste(rv$review_id, rv$relation, sep = "\r") %in%
    paste(d$review_id, d$relation, sep = "\r")[d$status == "pooled"]
  # Another holdout helps only for pairs with a commitment, an estimate and an SE.
  scorable <- function(statuses) any(d$status %in% statuses & !is.na(d$delta) & usable)
  advice <- c(
    if (any(blank & !theory) && commitment == "published")
      paste0("fill in each review's estimate and se",
             if (any(blank & !theory & info$members_in_data > 0L))
               ", or use commitment = 'recomputed'"),
    if (any(blank & !theory & !listed) && commitment == "recomputed")
      "record which samples each review pooled (pooled_in or membership =)",
    if (any(blank & theory)) "fill in the estimate of the theory rows",
    if (holdout == "after_review" && scorable("after_cutoff"))
      "use holdout = 'after_cutoff' to also score samples published between the cutoff and the review",
    if (holdout %in% c("after_cutoff", "after_review") &&
        scorable(c("missed", "retrodiction", "cutoff_year")))
      "use holdout = 'outside' to score samples the reviews did not pool (retrodictions)",
    if (holdout != "none" && scorable(c("pooled", "same_paper")))
      "holdout = 'none' scores members in-sample (not a test of forecasts)")
  # A review can be recomputed once its listed members have an estimate and SE.
  if (lacking || (commitment == "recomputed" && any(blank & !theory & listed)) ||
      (!length(advice) && !all(usable)))
    advice <- c(advice, "supply estimate and se for the samples")
  if (all(s$year < 1000) != all(rv$year < 1000))
    advice <- c(paste0("check the years: those of the ", if (all(s$year < 1000)) "samples" else "reviews",
                       " have fewer than four digits"), advice)
  paste0(start, ". Excluded review-sample pairs: ",
         format_counts(stats::setNames(as.integer(counts), reasons)),
         if (lacking) paste0("; included pairs lacking an estimate or SE: ", lacking),
         if (length(status)) paste0("; reviews: ", paste(as.integer(status), names(status),
                                                          collapse = ", ")),
         ". ", if (length(advice)) paste0("To score samples, ", paste(advice, collapse = "; "), "."))
}

# The internal linear representation of the fit for qtp_progress(); see the
# comment at the top of this file.
review_linear <- function(s, d, lin, tau_gen, paper_cor_used, tau_origin) {
  scored <- d$included & !is.na(d$estimate) & !is.na(d$se)
  relations <- intersect(names(tau_gen), vapply(lin, `[[`, "", "relation"))
  out <- list()
  for (r in relations) {
    use <- which(s$relation == r & s$usable)
    if (!length(use)) next
    position <- integer(nrow(s))
    position[use] <- seq_along(use)
    targets <- function(rows) sort(unique(match(d$sample_id[rows], s$sample_id[use])))
    in_r <- scored & d$relation == r
    paper_id <- s$paper_id[use]
    reviews <- list()
    for (x in lin[vapply(lin, function(l) l$relation == r, logical(1))]) {
      rows <- in_r & d$review_id == x$review_id & !is.na(d$avail_delta)
      x$avail <- list(target = targets(rows), pool = position[x$avail])
      x$members <- position[x$members]
      x$relation <- NULL
      reviews[[x$review_id]] <- x
    }
    # Samples of one paper with paper_cor = 1 share one true effect, so they say
    # nothing about tau; its estimate is then taken as known.
    origin <- tau_origin[[r]]
    if (origin == "relation" && paper_cor_used[[r]] == 1 && length(unique(paper_id)) == 1L)
      origin <- "one paper"
    out[[r]] <- list(relation = r, sample_id = s$sample_id[use], paper_id = paper_id,
                     paper = match(paper_id, unique(paper_id)), year = s$year[use],
                     se = s$se[use], estimate = s$estimate[use], tau = s$tau[use],
                     tau_gen = tau_gen[[r]], paper_cor = paper_cor_used[[r]],
                     tau_source = origin,
                     tau_samples = if (origin == "relation") length(use) else NA_integer_,
                     cum = targets(in_r & !is.na(d$cum_delta)), reviews = reviews)
  }
  out
}

# The issues of section 6.5 raised by the reviews, the membership and the
# scored rows, in the order of that section (the samples' own issues come
# first and are added by the caller). `not_kept` names the user's columns of
# the reviews sheet that the fit computes; `declared_none` is TRUE for
# membership = FALSE.
review_issues <- function(fit, membership_issues, not_kept, declared_none) {
  d <- fit$rows
  s <- fit$samples
  info <- fit$reviews
  issues <- character()
  add <- function(condition, text) if (isTRUE(condition)) issues <<- c(issues, text)
  quoted <- function(x) paste0("'", x, "'")
  usable_row <- !is.na(d$estimate) & !is.na(d$se)
  scored <- d$included & usable_row
  review <- info$kind == "review"
  # info has one row per review and relation: name a row by its review_id,
  # plus its relation when the review has rows for several relations.
  multi <- info$review_id %in% info$review_id[duplicated(info$review_id)]
  name <- ifelse(multi, paste0(info$review_id, " (", info$relation, ")"), info$review_id)
  label <- ifelse(multi, paste0(quoted(info$review_id), " (", info$relation, ")"),
                  quoted(info$review_id))
  multi_row <- d$review_id %in% info$review_id[multi]
  row_review <- ifelse(multi_row, paste0(d$review_id, ", relation ", d$relation), d$review_id)

  sample_metric <- if ("metric" %in% names(s)) s$metric else rep(NA_character_, nrow(s))
  every <- data.frame(metric = c(sample_metric, info$metric), relation = c(s$relation, info$relation),
                      stringsAsFactors = FALSE)
  metric_issues <- c(
    blank_metric_issue(info$metric, info$relation, name, "review(s) or theory value(s)", every),
    blank_metric_issue(sample_metric, s$relation, s$sample_id, "sample(s)", every))
  # A blank metric is that of the relation's other reviews and samples
  metric <- fill_metric(c(info$metric, s[["metric"]]), c(info$relation, if ("metric" %in% names(s)) s$relation))[seq_len(nrow(info))]
  metric[info$corrected %in% TRUE] <- NA
  # build_samples() checks the samples by their own sheet. What it could not
  # see is checked here: the metric of a relation that only the reviews state,
  # a metric added to a qtp_samples table, and years of samples that are all
  # short. The effect rows are checked when the fit has them.
  own <- if ("metric" %in% names(s)) fill_metric(s$metric, s$relation) else rep(NA_character_, nrow(s))
  stated <- fill_metric(c(own, info$metric), c(s$relation, info$relation))[seq_len(nrow(s))]
  same <- s$estimate == attr(s, "judged")[paste(s$relation, s$sample_id, sep = "\r")]
  stated[if (is.null(fit$sheet)) which(same) else !is.na(own)] <- NA
  effects <- if (is.null(fit$sheet)) s else fit$sheet
  if (!is.null(fit$sheet)) stated <- stated[match(effects$relation, s$relation)]
  several <- s$sample_id[duplicated(s$sample_id)]
  named <- function(x) ifelse(x$sample_id %in% several, paste0(x$sample_id, " (", x$relation, ")"), x$sample_id)
  issues <- c(outside_r_issue(effects$estimate, stated, named(effects),
                              "sample estimate(s)", if (!is.null(fit$sheet)) "row"),
              if (!any(s$year >= 1000)) odd_year_issue(s$year, named(s), "sample year", NULL, info$year),
              outside_r_issue(info$estimate, metric, name, "published estimate(s)", NULL),
              odd_year_issue(info$year, name, "review year", NULL, s$year),
              odd_year_issue(ifelse(info$cutoff_supplied, info$cutoff_year, NA), name, "cutoff_year", NULL, s$year),
              metric_issues,
              membership_issues$unknown_sample, membership_issues$unknown_review)
  only_reviews <- setdiff(unique(info$relation), s$relation)
  add(length(only_reviews) > 0L, paste0(
    length(only_reviews), " relation(s) of the reviews have no samples, so their reviews were ",
    "not scored: ", list_items(vapply(only_reviews, function(r) {
      near <- near_match(r, s$relation)
      paste0(quoted(r), if (nzchar(near)) paste0(" (", near, ")"))
    }, character(1)))))
  only_samples <- setdiff(unique(s$relation), info$relation)
  add(length(only_samples) > 0L, paste0(
    length(only_samples), " relation(s) have samples but no review; their samples were used for ",
    "tau and the references only: ", list_items(vapply(only_samples, function(r) {
      near <- near_match(r, info$relation)
      paste0(quoted(r), if (nzchar(near)) paste0(" (", near, ")"))
    }, character(1)))))
  issues <- c(issues, membership_issues$papers, membership_issues$theory, membership_issues$ignored)
  add(length(not_kept) > 0L, paste0(
    length(not_kept), " column(s) of reviews have the name of a column that qtp_reviews() ",
    "computes, so fit$reviews holds the computed values and not yours; rename them to keep them: ",
    list_items(quoted(not_kept), 10L)))

  blank_cutoff <- !info$cutoff_supplied
  add(any(blank_cutoff), paste0(
    "cutoff_year is blank for ", sum(blank_cutoff), " review(s), so their publication year was ",
    "used as the last year searched (samples published between the search and the publication ",
    "then count as missed): ", list_items(label[blank_cutoff])))

  # Listed members that lack an estimate or SE count as pooled, but not as
  # members in the data.
  unusable <- d$status == "pooled" & !usable_row
  lacks <- info$n_pooled > info$members_in_data
  add(any(unusable), paste0(
    sum(unusable), " listed member(s) have no estimate or SE in samples, so their reviews are ",
    "computed without them: ",
    list_items(paste0(quoted(d$sample_id[unusable]), " (", row_review[unusable], ")"))))

  # Coverage, with candidate unrecorded members: samples published before the
  # cutoff that the review did not pool.
  partial <- which(review & ((!is.na(info$k) & info$members_in_data != info$k) |
                              (is.na(info$k) & info$members_in_data > 0L)))
  if (length(partial)) {
    sheet <- any(grepl("membership", fit$membership$via, fixed = TRUE))
    text <- vapply(partial, function(c) {
      x <- info[c, ]
      rows <- d$review_id == x$review_id & d$relation == x$relation
      candidates <- d$sample_id[rows & d$status %in% c("missed", "same_paper") &
                                  d$year < x$cutoff_year]
      complete <- if (lacks[c]) " with an estimate and SE"
      lead <- if (is.na(x$k)) {
        paste0(name[c], ": k is blank, so the number of its members in the data was used, ", x$k_used,
               if (lacks[c]) paste0(" (", x$members_in_data, " of them with an estimate and SE)"))
      } else {
        paste0(name[c], ": ", x$members_in_data, " of ", x$k, " members in the data", complete,
               if (x$members_in_data > x$k) ", more than k (check k and the membership)")
      }
      # With all k members listed, none is unrecorded.
      show <- length(candidates) > 0L && (is.na(x$k) || x$n_pooled < x$k)
      paste0(lead, if (show)
        paste0(" (earlier unpooled samples ", list_items(candidates), ": if ", x$review_id,
               " pooled them, ", if (declared_none) "leave out membership = FALSE and ", "add ",
               x$review_id, " to their pooled_in",
               if (sheet || declared_none) " or to membership", ")"))
    }, character(1))
    issues <- c(issues, paste0("Partial coverage (the members in the data stand in for all k ",
                               "samples a review pooled): ",
                               paste(utils::head(text, 5L), collapse = "; "),
                               if (length(text) > 5L) paste0("; and ", length(text) - 5L, " more")))
  }
  none <- review & info$members_in_data == 0L & !lacks
  add(any(none), paste0(
    sum(none), " review(s) have no members in the data: they cannot be recomputed, their ",
    "overlap with other reviews is unknown, and the null model of qtp_progress() treats them ",
    "as independent of the samples: ", list_items(label[none])))
  none <- review & info$members_in_data == 0L & lacks
  add(any(none), paste0(
    sum(none), " review(s) have only members without an estimate or SE: they cannot be ",
    "recomputed, and the null model of qtp_progress() treats them as independent of the ",
    "samples: ", list_items(label[none])))
  solved <- which(info$tau_star_source %in% "back-solved")
  add(length(solved) > 0L, paste0(
    "tau was back-solved from the published SE for ", length(solved), " random-effects ",
    "review(s) without a tau: ",
    list_items(paste0(label[solved], " (", decimals(info$tau_star[solved], 4), ")"))))
  stated <- which(info$tau_star_source %in% c("as stated (no tau, no members)",
                                              "as stated (k unknown)"))
  add(length(stated) > 0L, paste0(
    length(stated), " review(s) have no tau and no members with an estimate and SE in the data ",
    "(or no k), so their SE was used as stated and may omit heterogeneity: ",
    list_items(label[stated])))
  small <- which(grepl("^0 \\(SE below", info$tau_star_source))
  fixed_se <- function(c) {
    l <- fit$linear[[info$relation[c]]]
    r <- l$reviews[[info$review_id[c]]]
    sqrt(r$m / (r$k * sum(1 / l$se[r$members]^2)))
  }
  add(length(small) > 0L, paste0(
    length(small), " review(s) report an SE smaller than the fixed-effect SE of their members ",
    "in the data, so tau* = 0 was used; check the scale and the membership, unless rounding ",
    "explains the difference: ", list_items(vapply(small, function(c) {
      se <- decimals_pair(info$se[c], fixed_se(c), 4)
      paste0(label[c], " (SE ", se[1L], ", fixed-effect SE ", se[2L], ")")
    }, character(1)))))
  coverage <- info$members_in_data / info$k_used
  off <- which(review & !is.na(info$discrepancy_se_units) & abs(info$discrepancy_se_units) > 2 &
                 coverage >= .8)
  add(length(off) > 0L, paste0(
    length(off), " review(s) differ from the random-effects pool of their members in the data ",
    "by more than 2 published SEs (check the scale, corrections and membership): ",
    list_items(vapply(off, function(c) {
      values <- decimals_pair(info$estimate[c], info$rec_estimate[c], 3)
      paste0(label[c], " (published ", values[1L], ", recomputed ", values[2L], ")")
    }, character(1)))))
  corrected <- review & info$corrected
  add(any(corrected), paste0(
    sum(corrected), " review(s) report artifact-corrected estimates (corrected = TRUE), which ",
    "forecast corrected rather than observed effects; prefer the bare-bones values or use ",
    "commitment = 'recomputed': ", list_items(label[corrected])))
  late <- d$status == "pooled" & d$kind == "review" & d$year > d$cutoff_year
  in_press <- late & d$year <= d$review_year
  add(any(in_press), paste0(
    sum(in_press), " member(s) were published after their review's cutoff year (in press at ",
    "the search?): ", list_items(paste0(quoted(d$sample_id[in_press]), " (", row_review[in_press],
                                        ")"))))
  after <- late & d$year > d$review_year
  add(any(after), paste0(
    sum(after), " member(s) were published after their review's publication year, which is ",
    "likely a year or membership error: ",
    list_items(paste0(quoted(d$sample_id[after]), " (", row_review[after], ")"))))
  # No random-effects mean of k samples has an SE below tau / sqrt(k). The factor
  # 2 allows for rounded values. I^2 in the column tau is the usual reason, and a
  # blank k is then the number of members in the data, which can be far too small.
  floor <- info$tau / sqrt(info$k_used)
  odd_tau <- review & info$model %in% "random" & info$k_used > 1 & floor > 2 * info$se
  add(any(odd_tau, na.rm = TRUE), paste0(
    sum(odd_tau, na.rm = TRUE), " review(s) state a tau that does not fit their se, so the se has no ",
    "effect; check that tau is the between-sample SD on the analysis scale, not I^2, and that k is ",
    "the number of samples pooled: ",
    list_items(sprintf("%s (tau %s with %s gives an SE of at least %s, not %s%s)", label, format_each(info$tau),
                       ifelse(is.na(info$k), sprintf("the %s member(s) in the data", format_each(info$k_used)),
                              paste("k =", format_each(info$k_used))),
                       progress_num(floor), format_each(info$se),
                       ifelse(is.na(info$k), "; k is blank, so fill it in first", ""))[which(odd_tau)])))
  one <- review & info$k_used %in% 1
  add(any(one), paste0(
    sum(one), " review(s) pooled a single sample (k = 1), so they forecast with that sample's ",
    "SE plus tau: ", list_items(label[one])))
  missing <- info$commitment_status == "no_published_estimate"
  pool <- info$members_in_data > 0L
  add(any(missing & review & pool), paste0(
    sum(missing & review & pool), " review(s) have no published estimate or SE and were not ",
    "scored; use commitment = 'recomputed' to score the pool of their members: ",
    list_items(label[missing & review & pool])))
  add(any(missing & review & !pool), paste0(
    sum(missing & review & !pool), " review(s) have no published estimate or SE, and no members ",
    "with an estimate and SE in the data, and were not scored: ",
    list_items(label[missing & review & !pool])))
  add(any(missing & !review), paste0(
    sum(missing & !review), " theory row(s) have no estimate and were not scored: ",
    list_items(label[missing & !review])))
  blank_se <- !review & is.na(info$se) & !is.na(info$estimate)
  add(any(blank_se), paste0(
    sum(blank_se), " theory row(s) have a blank se, read as 0 (an exact prediction): ",
    list_items(label[blank_se])))
  empty <- info$commitment_status == "no_eligible_samples"
  add(any(empty), paste0(
    sum(empty), " review(s) have no sample that can be scored with holdout = '", fit$holdout, "': ",
    list_items(label[empty])))
  missed_share <- info$n_missed / (info$n_missed + info$n_pooled)
  high <- which(review & is.na(info$k) & missed_share > .5)
  add(length(high) > 0L, paste0(
    length(high), " review(s) without k did not pool most of the samples published before ",
    "their cutoff; check pooled_in or supply k: ",
    list_items(paste0(label[high], sprintf(" (%d missed, %d pooled)", info$n_missed[high],
                                           info$n_pooled[high])))))
  usable <- s[s$usable, , drop = FALSE]
  dup_key <- paste(usable$relation, usable$paper_id, usable$year, usable$estimate, usable$se,
                   sep = "\r")
  repeated <- unique(dup_key[duplicated(dup_key)])
  add(length(repeated) > 0L, paste0(
    length(repeated), " group(s) of samples share relation, paper, year, estimate and se and may ",
    "be duplicates (give one cohort one sample_id): ", list_items(vapply(repeated, function(k) {
      x <- usable[dup_key == k, ]
      paste0(paste(quoted(x$sample_id), collapse = ", "), " (", x$relation[1L], ")")
    }, character(1)))))
  borrowed <- sum(scored & d$tau_source == "other relations")
  add(borrowed > 0L, paste0(
    "tau was taken from other relations for ", borrowed, " scored row(s) whose relation had ",
    "fewer than two usable ", if (identical(fit$tau, "prequential")) "earlier ", "samples"))
  zero <- sum(scored & d$tau_source == "none (0)")
  add(zero > 0L, paste0(
    "tau could not be estimated for ", zero, " scored row(s) and was set to 0, so their ",
    "forecasts ignore heterogeneity; supply tau to override"))
  estimated_zero <- scored & d$tau_source == "relation" & d$tau == 0
  add(any(estimated_zero), paste0(
    "tau was estimated as 0 for ", sum(estimated_zero), " scored row(s) (",
    list_items(unique(d$relation[estimated_zero])), "), so their forecasts ignore heterogeneity ",
    "and log scores are fragile; supply tau or rely on CRPS"))
  if (identical(fit$paper_cor, "estimate")) {
    papers <- paper_correlation(s, fit$tau_gen, fit$paper_cor)$papers
    few <- names(papers)[papers > 0L & papers < 6L & fit$tau_gen[names(papers)] > 0 &
                           names(papers) %in% info$relation]
    add(length(few) > 0L, paste0(
      "paper_cor was estimated from fewer than 6 papers with several samples (",
      list_items(sprintf("%s: %.2f from %d papers", few, fit$paper_cor_used[few], papers[few])),
      "); check the sensitivity with paper_cor = 0 and paper_cor = 1 (usually the conservative one)"))
  }
  clusters <- vapply(split(d$paper_id[scored], d$relation[scored]),
                     function(p) length(unique(p)), integer(1))
  few <- clusters[clusters < 10L]
  add(length(few) > 0L, paste0(
    length(few), " relation(s) are scored on fewer than 10 papers (",
    list_items(paste0(names(few), ": ", few)), "), so their conditional standard errors are ",
    "unreliable (qtp_progress() uses t with G - 1 df)"))
  lacking <- sum(d$included & !usable_row)
  add(lacking > 0L, paste0(lacking, " included row(s) lack an estimate or SE and have no score"))
  if (fit$reference != "none") {
    no_ref <- scored & d$ref_status != "ok"
    counts <- table(d$ref_status[no_ref])
    add(any(no_ref), paste0(
      sum(no_ref), " scored row(s) have no comparable ", fit$reference, " reference, so their ",
      "skill is NA: ", paste(as.integer(counts), names(counts), collapse = ", ")))
  }
  in_sample <- sum(scored & d$status %in% c("pooled", "same_paper"))
  add(fit$holdout == "none" && in_sample > 0L, paste0(
    "holdout = 'none' scores ", in_sample, " in-sample row(s) (members of the review or samples ",
    "from a member's paper); they do not test forecasts, and their skill is NA"))
  retro <- sum(scored & d$status %in% c("missed", "retrodiction", "cutoff_year"))
  add(fit$holdout %in% c("outside", "none") && retro > 0L, paste0(
    "holdout = '", fit$holdout, "' scores ", retro, " row(s) published up to the cutoff year ",
    "that the review did not pool (retrodictions)",
    if (fit$reference == "cumulative") "; their cumulative skill is NA" else
      if (fit$reference == "available") "; their available reference leaves their paper out"))
  other <- review & info$model == "other" & !is.na(info$estimate) & !is.na(info$se)
  add(any(other), paste0(
    sum(other), " review(s) with model = 'other' use their SE as stated: ",
    list_items(label[other])))
  issues
}
