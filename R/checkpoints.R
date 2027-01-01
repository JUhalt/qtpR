# A member is an independent sample contributing one harmonized estimate.
checkpoint_ids <- function(x, label, empty = FALSE) {
  if (is.factor(x)) x <- as.character(x)
  if (!is.character(x) || (!empty && !length(x)) || anyNA(x) ||
      any(!nzchar(trimws(x))) || anyDuplicated(trimws(x)))
    stop(label, " must contain distinct, nonmissing sample IDs", call. = FALSE)
  trimws(x)
}

# The values of the samples `ids` in the argument `label`, a vector named by
# sample ID; `whose` says in errors which samples these are.
checkpoint_values <- function(x, ids, label, whose, positive = FALSE) {
  if (!is.numeric(x) || is.null(names(x)))
    stop(label, " must be a numeric vector with the sample IDs as names", call. = FALSE)
  names(x) <- trimws(names(x))
  samples <- function(id) list_items(paste0("'", id, "'"))
  twice <- unique(names(x)[duplicated(names(x))])
  if (length(twice))
    stop(label, " must name each sample once (repeated: ", samples(twice), ")", call. = FALSE)
  absent <- setdiff(ids, names(x))
  if (length(absent))
    stop(label, " must have a value for every sample of ", whose, " (missing: ",
         samples(absent), ")", call. = FALSE)
  y <- x[ids]
  bad <- !is.finite(y) | (positive & y <= 0)
  if (any(bad))
    stop(label, " must be finite", if (positive) " and positive", " (check: ",
         samples(ids[bad]), ")", call. = FALSE)
  y
}

#' Compare two checkpoints of a literature
#'
#' Describes which independent samples two successive reviews (for example
#' two meta-analyses of the same relation) share, add and drop. With
#' sampling variances, also returns the sampling covariance between the two
#' pooled estimates implied by the shared samples, and with effects, the
#' pooled estimates and the estimate from samples never seen before.
#'
#' Ignoring overlap overstates the precision of an average of the two
#' checkpoints and understates the precision of their difference. The
#' formulas assume one independent estimate per sample ID and fixed weights.
#'
#' `qtp_overlap()` is the low-level calculator for two lists of sample
#' IDs. With a samples sheet and a reviews sheet, [qtp_reviews()] scores
#' every review on the samples it did not pool, and [qtp_progress()]
#' computes the same overlap counts and the covariance of each pair of
#' reviews with their own weights, samples clustered in papers and
#' between-sample heterogeneity.
#'
#' @param previous,current Character vectors of sample IDs contributing the
#'   specific relation at each checkpoint. Several reports of one cohort
#'   should share one ID.
#' @param history IDs seen at any earlier checkpoint (default `previous`);
#'   pass the union of all earlier checkpoints for a third or later review.
#' @param effects Optional named vector of sample effects.
#' @param variances Optional named vector of sample sampling variances.
#' @param previous_weights,current_weights Optional named weights; the
#'   default is inverse-variance weighting. With raw correlations it favors
#'   the higher estimates, so use Fisher z ([qtp_fisher_z()]).
#' @return A list with `shared`, `added`, `dropped`, `first_seen`, `counts`,
#'   `jaccard`, `reused_fraction` and, when computable, `sampling`
#'   (variances, covariance, correlation and SE of the change), `pooled`
#'   and `first_seen_summary`.
#' @family checkpoints
#' @examples
#' earlier <- paste0("s", 1:6)
#' later <- paste0("s", c(1, 3, 4, 5, 7:10))
#' qtp_overlap(earlier, later)$first_seen
#' v <- setNames(rep(.04, 10), paste0("s", 1:10))
#' qtp_overlap(earlier, later, variances = v)$sampling
#' @export
qtp_overlap <- function(previous, current, history = previous, effects = NULL,
                           variances = NULL, previous_weights = NULL, current_weights = NULL) {
  previous <- checkpoint_ids(previous, "previous")
  current <- checkpoint_ids(current, "current")
  history <- checkpoint_ids(history, "history")
  if (!all(previous %in% history)) stop("history must include the previous checkpoint", call. = FALSE)
  shared <- intersect(previous, current)
  ids <- union(previous, current)
  fresh <- setdiff(current, history)
  out <- list(shared = shared, added = setdiff(current, previous),
              dropped = setdiff(previous, current), first_seen = fresh,
              counts = c(previous = length(previous), current = length(current),
                         shared = length(shared), union = length(ids), first_seen = length(fresh)),
              jaccard = length(shared) / length(ids), reused_fraction = length(shared) / length(current))
  if (is.null(variances)) {
    if (!is.null(effects) || !is.null(previous_weights) || !is.null(current_weights))
      stop("Supply sampling variances for quantitative calculations", call. = FALSE)
    return(out)
  }
  v <- checkpoint_values(variances, ids, "variances", "previous and current", TRUE)
  weights <- function(w, members, whose) {
    selected <- if (is.null(w)) 1 / v[members] else
      checkpoint_values(w, members, paste0(whose, "_weights"), whose, TRUE)
    full <- stats::setNames(numeric(length(ids)), ids)
    full[members] <- selected / sum(selected)
    full
  }
  w1 <- weights(previous_weights, previous, "previous")
  w2 <- weights(current_weights, current, "current")
  covariance <- sum(w1 * w2 * v)
  var1 <- sum(w1^2 * v)
  var2 <- sum(w2^2 * v)
  out$sampling <- c(previous_variance = var1, current_variance = var2, covariance = covariance,
                    correlation = covariance / sqrt(var1 * var2), change_se = sqrt(sum((w2 - w1)^2 * v)))
  if (!is.null(effects)) {
    y <- checkpoint_values(effects, ids, "effects", "previous and current")
    out$pooled <- c(previous = sum(w1 * y), current = sum(w2 * y), change = sum((w2 - w1) * y))
    out$first_seen_summary <- c(estimate = NA_real_, se = NA_real_)
    if (length(fresh)) {
      wf <- w2[fresh] / sum(w2[fresh])
      out$first_seen_summary <- c(estimate = sum(wf * y[fresh]), se = sqrt(sum(wf^2 * v[fresh])))
    }
  }
  out
}

#' Compare a revised commitment with its predecessor
#'
#' Scores two fixed commitments on exactly the same observations, which
#' should be samples collected after both commitments were fixed. To compare
#' a commitment with a forecast that is made again for every observation, such
#' as a meta-regression, see "A rival of your own". On the
#' observations that produced the revision the comparison is not a test: if
#' the revision is their mean, the mean squared-error gain can never be
#' negative. Positive
#' gains favor the revision. `log_score_gain` uses the predictive
#' distributions of [qtp_accuracy()], including the commitments'
#' uncertainty and between-study heterogeneity; with `tau = 0` and
#' `delta_se = 0` it equals `log_lr_revised_vs_predecessor`. Summing gains
#' over observations from the same participants overstates the evidence;
#' [summary()][summary.qtp_comparison] reports means with standard errors
#' clustered by `cluster`.
#'
#' These standard errors hold for the two scored commitments only. Clustered
#' by source, they also assume that different sources share no primary
#' studies. When meta-analytic rows reused 50% or 80% of the earlier samples,
#' a 5% test clustered by source rejected in 19% and 38% of simulated programs
#' without a difference. Clustered by relation, with 4 to 16 relations, it
#' rejected in about 5% (`studies/sim2-validation`, study 2c, in the package's
#' repository). For such rows pass the relations as `cluster`, unless the same
#' sources report several relations: then this can reject too often as well (see
#' [qtp_versions()]). See [qtp_progress()] for tests that treat checkpoints as
#' estimates.
#'
#' @section Choosing tau:
#' `tau` has no default. A call without it stops and points to [qtp_tau()];
#' state `tau = 0` to assume no heterogeneity. (Before 2026-12-19 the
#' default was 0, and nothing told the user.)
#'
#' **What `tau` does.** Each commitment forecasts an observation with
#' sampling SE \eqn{s} as \eqn{N(\delta, s^2 + u^2 + \tau^2)}, where
#' \eqn{u} is its stated SD (`predecessor_se` or `revised_se`). Only
#' `log_score_gain` and `crps_gain` depend on `tau`; the absolute-error and
#' squared-error gains and the log likelihood ratio do not. When the two
#' stated SDs are equal, the sign of the expected gain does not depend on
#' `tau`. When they differ, a `tau` that is too small penalizes the sharper
#' commitment too much, and the sign of the expected gain can reverse.
#'
#' **Evidence (test REV-056).** A simulation whose decision rule was frozen
#' before it ran compared `tau = 0` with DerSimonian-Laird (DL) estimates of
#' tau. The test and its report are in the source repository, under
#' `studies/sim3-defaults/` (report section `REV-056` in `report/sections/`);
#' every number below comes from there. It scored two fixed commitments on
#' simulated new samples in 2,484 cells of 4,000 replications: 1 or 8
#' relations, 10, 30 or 100 new samples per relation, true tau 0, .1 or .2,
#' stated SDs from 0 to .15 and biases from -.15 to .15. A *shortfall* is a
#' comparison in which a way of choosing tau gets the sign of the mean gain
#' right in fewer than .95 of replications, or makes the test of
#' [summary()][summary.qtp_comparison] at .05 reject equally good
#' commitments in more than .075 of them, while scoring with the true tau
#' does not, and the two differ by more than 3 Monte Carlo SEs.
#' * `tau = 0` when the true tau is above 0 failed where a DL estimate per
#'   relation did not in 841 of 3,312 comparisons. Four of them had equal
#'   stated SDs (of 504 comparisons); in each of them `tau = 0` was within
#'   3 Monte Carlo SEs of the .95 threshold. With unequal stated SDs and
#'   equally good commitments, the median rejection rate under `tau = 0`
#'   was .41 to .99, against about .05 with the DL estimate. By exact computation, the
#'   expected gain under `tau = 0` has the wrong sign in 552 (log score) and
#'   252 (CRPS) of the 1,368 cells with true tau above 0. In the cells
#'   that were checked independently, the expected log-score gain was .756
#'   under `tau = 0` and 0 under the true tau.
#' * An estimated tau is no safe default either. Shortfalls: 122 for a DL
#'   estimate per relation from the scored samples
#'   (`qtp_tau(estimate, se, relation)`; 107 of them at true tau 0); 486
#'   for one DL estimate from all rows of the call (463 of them with 8
#'   relations); and 329 for a tau fixed in advance by DL from as many
#'   earlier samples per relation (112, 98 and 119 with 10, 30 and 100
#'   samples). The run is evidence for removing the default; it warrants no
#'   value or method for `tau`.
#' * How often the default misled in practice was not measured. By exact
#'   computation over 25 pairs of biases, the expected log-score gain under
#'   `tau = 0` has the wrong sign in 1 pair when the stated SDs are 0 and
#'   .015 (a point value against the median `delta_se` of the bundled TPB
#'   sheet when the test was written), in 6 to 10 pairs at 0 and .056, and
#'   in 18 to 20 pairs at .010 and .255 (true tau .1 and .2).
#'
#' Not tested: checkpoint rows, overlapping samples, other numbers of
#' relations, non-normal effects, estimated sampling SEs, estimators of tau
#' other than DL, a tau taken from a published review, and estimated
#' benchmarks. For successive reviews [qtp_progress()] is the right test. A
#' rival that is fitted again for every observation was tested separately: see
#' "A rival of your own".
#'
#' @inheritParams qtp_hq
#' @param predecessor,revised The two commitments (scalars or aligned
#'   vectors).
#' @param predecessor_se,revised_se Their uncertainties (SDs). Use 0 for an
#'   exact value. A missing value on an observation that is scored gives
#'   `NA` for `log_score_gain` and `crps_gain` of that observation, as in
#'   [qtp_accuracy()]; [summary()][summary.qtp_comparison] leaves those
#'   observations out of the two measures (its column `n`).
#' @param tau Between-study SD of true effects: a nonnegative scalar or a
#'   vector aligned with `estimate`. Required: there is no default. Estimate
#'   it with [qtp_tau()], or state `tau = 0` to assume no heterogeneity. A
#'   missing value (`NA`) gives `NA` for the two gains that depend on it. See
#'   "Choosing tau" below. [qtp_tau()] returns one value per relation; with
#'   several relations, index it by each observation's relation, as in
#'   `qtp_tau(estimate, se, relation)[as.character(relation)]`.
#' @param cluster Optional IDs (for example sources or samples) used for
#'   clustered standard errors in the summary. Without `cluster`, each
#'   observation is its own cluster.
#' @section Comparing commitments scored in a fit:
#' `qtp_compare()` takes vectors, not a fit. For theory versions stacked in
#' one [qtp()] fit (a `theory_version` column), [qtp_versions()] makes the
#' paired comparison directly. To compare a fixed revised value with the
#' commitments of a [qtp()] fit, take the vectors from `fit$rows`: the
#' scored rows (`included` and a non-missing `crps`), with `estimate`,
#' `se`, `delta` as the predecessor, `commitment_sd` as its uncertainty
#' (the uncertainty `qtp()` scored, in which a blank theory-derived
#' `delta_se` counts as 0 and a commitment copied from the data keeps its
#' share of \eqn{\tau^2}), `tau`, and `source_id` as `cluster`; the second
#' example shows this. Do not pass `fit$rows$delta_se` itself: its blank
#' cells give `NA` for `log_score_gain` and `crps_gain`, and
#' [summary()][summary.qtp_comparison] then leaves those observations out.
#' @section A rival of your own:
#' The skill of a fit compares commitments with a running meta-analysis of the
#' earlier estimates. You can compare them with any other forecast, for example
#' a meta-regression, an estimate corrected for selective publication or the
#' forecast of an expert. Take the vectors from `fit$rows` as above. Give the
#' rival as `predecessor` and the commitment as `revised`. Positive gains then
#' favor the commitment. The last example shows this. If you enter the running
#' meta-analysis itself (`ref_delta` and `ref_delta_se`), you get the skill of
#' the fit.
#'
#' * **Every forecast must be older than the estimate it is scored on.** The
#'   rival may change from row to row, so fit it again for every row, to
#'   earlier years only. A rival that has seen later data is too strong. The
#'   function cannot check this. The result is about these forecasts and not
#'   about the method that made them.
#' * **Choose the rival before you see the scores,** and report the comparison
#'   whatever it shows.
#' * **`predecessor_se` is the uncertainty of the rival's mean.** `tau` adds the
#'   spread between studies to both forecasts. If the rival has a spread of its
#'   own, set `tau = 0` and give `sqrt(rival_se^2 + rival_tau^2)` for the rival
#'   and `sqrt(commitment_sd^2 + tau^2)` for the commitment.
#' * **The test.** Divide the `mean` of `crps_gain` by its `se` and use a *t*
#'   distribution with `clusters - 1` degrees of freedom. Cluster by source. In
#'   simulations with two equally good forecasts and a nominal 5%, this test
#'   rejected in 3% to 6% of programs when the rival was fitted again for every
#'   row, and in up to 7% when the same sources reported all relations. The test
#'   of `log_score_gain` rejected in up to 7% and 9%. Clustering by relation
#'   failed when the relations shared their sources: 30% to 36%
#'   (`studies/rivals`). A rival that is one fixed value is another case. If it
#'   states another SD than the commitment, the CRPS test clustered by source
#'   can reject in up to 26%; see [qtp_versions()].
#' * **With a p-value.** [qtp_versions()] gives the same gain and SE, and the
#'   test. Stack two copies of the rows. In the first set
#'   `theory_version = "theory"`. In the second set `theory_version = "rival"`
#'   and `anchor_type = "theory_derived"`, put the rival's forecast in `delta`
#'   and `delta_se`, and keep the `anchor_year` of the commitment. Score both
#'   with `qtp(commitment = "provided")` and compare them with
#'   `versions = c("rival", "theory")`: positive differences favor the
#'   commitment.
#' @section Effects that are not normal:
#' When two commitments err as often upwards as downwards, a test of the mean
#' CRPS gain keeps its error rate with more kinds of effects than one of the
#' mean log score gain. With skewed effects the CRPS favors commitments between
#' the mean and the median, so a small difference between two commitments on
#' opposite sides of the mean is no evidence that one is closer to the mean.
#' The test of the log score takes a side there too. See [qtp_versions()] for
#' the reasons and the numbers.
#' @return A data frame of class `qtp_comparison` with one row per
#'   observation and columns `estimate`, `predecessor`, `revised`,
#'   `absolute_error_gain`, `squared_error_gain`,
#'   `log_lr_revised_vs_predecessor`, `log_score_gain`, `crps_gain` and
#'   `cluster`. `summary()` gives one row per gain: `measure`, `n`
#'   observations, `clusters`, the `mean` gain, its clustered `se`, and the
#'   `total`.
#' @family checkpoints
#' @examples
#' # tau = .05 is assumed here for illustration; with real data, estimate it
#' # with qtp_tau() or take it from other evidence.
#' x <- qtp_compare(estimate = c(.32, .20, .28), se = c(.06, .07, .05),
#'                  predecessor = .20, revised = .30, tau = .05)
#' x
#' summary(x)
#'
#' # From a qtp() fit: the benchmark of a simulated program against a revised
#' # value of .35 fixed in 2004, on the scored rows published after 2004
#' set.seed(1)
#' fit <- qtp(qtp_simulate(tau = .05), commitment = "provided")
#' r <- fit$rows
#' r <- r[r$included & !is.na(r$crps) & r$year > 2004, ]
#' y <- qtp_compare(r$estimate, r$se, predecessor = r$delta, revised = .35,
#'                  predecessor_se = r$commitment_sd, tau = r$tau,
#'                  cluster = r$source_id)
#' summary(y)
#'
#' # A rival of your own: a regression on the months between two measurements.
#' # Later studies waited longer, and effects are smaller after a longer wait.
#' set.seed(2)
#' d <- data.frame(source_id = paste0("s", 1:40), relation = "r1", year = 1981:2020,
#'                 months = c(sample(1:6, 20, TRUE), sample(4:12, 20, TRUE)),
#'                 se = runif(40, .06, .12))
#' d$estimate <- rnorm(40, .45 - .02 * d$months, sqrt(.05^2 + d$se^2))
#' d <- transform(d, delta = .30, delta_se = 0, anchor_type = "theory_derived",
#'                anchor_year = 2000)
#' r <- suppressWarnings(qtp(d, commitment = "provided"))$rows
#' r <- r[r$included & r$year > 2000, ]
#' # Fit the rival again for every row, to earlier years only. Both forecasts use
#' # the tau of the fit, which comes from all rows, later ones too. With
#' # qtp(tau = "prequential") it comes from earlier rows only.
#' r$rival <- r$rival_se <- NA
#' for (i in seq_len(nrow(r))) {
#'   earlier <- d[d$relation == r$relation[i] & d$year < r$year[i], ]
#'   earlier$w <- 1 / (earlier$se^2 + r$tau[i]^2)
#'   p <- predict(lm(estimate ~ months, earlier, weights = w), r[i, ], se.fit = TRUE)
#'   r$rival[i] <- p$fit
#'   r$rival_se[i] <- p$se.fit / p$residual.scale   # the SE for known SEs and tau
#' }
#' z <- qtp_compare(r$estimate, r$se, predecessor = r$rival, predecessor_se = r$rival_se,
#'                  revised = r$delta, revised_se = r$commitment_sd, tau = r$tau,
#'                  cluster = r$source_id)
#' mean(r$skill_crps)   # an advantage over the running meta-analysis ...
#' summary(z)           # ... that is gone against the regression (crps_gain)
#' @export
qtp_compare <- function(estimate, se, predecessor, revised, predecessor_se = 0, revised_se = 0,
                        tau, cluster = NULL) {
  if (missing(tau))
    stop("qtp_compare() needs tau, the between-study SD of true effects; it has no default. ",
         "Estimate it with qtp_tau() (for example ",
         "qtp_tau(estimate, se, relation)[as.character(relation)], ",
         "one value per observation) or take it from other evidence, or state tau = 0 to ",
         "assume no heterogeneity (see ?qtp_compare).", call. = FALSE)
  if (!is.numeric(estimate) || !length(estimate))
    stop("Supply numeric estimates: qtp_compare() takes vectors of estimates, SEs and the two ",
         "commitments, not a fit (for theory versions stacked in a qtp() fit, use qtp_versions())",
         call. = FALSE)
  # The scorers below name their own arguments (delta, delta_se) in errors;
  # report the arguments of qtp_compare() instead. Only the wording changes.
  # qtp_hq() is called without a commitment SE, so for it se_name is NULL and
  # its joint "se ... delta_se" message is cut to the part that applies.
  renamed <- function(expr, delta_name, se_name) tryCatch(expr, error = function(e) {
    msg <- conditionMessage(e)
    if (is.null(se_name)) {
      msg <- sub("se must be positive and delta_se nonnegative", "se must be positive", msg,
                 fixed = TRUE)
      msg <- sub("^delta must", paste(delta_name, "must"), msg)
      stop(msg, call. = FALSE)
    }
    msg <- sub("^delta_se must", paste(se_name, "must"), msg)
    msg <- sub("^delta must", paste(delta_name, "must"), msg)
    msg <- sub("delta_se and tau nonnegative", paste(se_name, "and tau nonnegative"), msg,
               fixed = TRUE)
    msg <- sub("and delta_se nonnegative", paste("and", se_name, "nonnegative"), msg, fixed = TRUE)
    stop(msg, call. = FALSE)
  })
  old <- renamed(qtp_hq(estimate, se, predecessor), "predecessor", NULL)
  new <- renamed(qtp_hq(estimate, se, revised), "revised", NULL)
  old_acc <- renamed(qtp_accuracy(estimate, se, predecessor, predecessor_se, tau),
                     "predecessor", "predecessor_se")
  new_acc <- renamed(qtp_accuracy(estimate, se, revised, revised_se, tau), "revised", "revised_se")
  n <- length(estimate)
  if (is.null(cluster)) cluster <- seq_len(n)
  if (length(cluster) != n || anyNA(cluster))
    stop("cluster must align with estimate and contain no missing IDs", call. = FALSE)
  out <- data.frame(estimate = estimate, predecessor = rep_len(predecessor, n),
                    revised = rep_len(revised, n),
                    absolute_error_gain = old$absolute_error - new$absolute_error,
                    squared_error_gain = old$signed_error^2 - new$signed_error^2,
                    log_lr_revised_vs_predecessor = new$log_lr - old$log_lr,
                    log_score_gain = new_acc$log_score - old_acc$log_score,
                    crps_gain = old_acc$crps - new_acc$crps, cluster = cluster)
  class(out) <- c("qtp_comparison", "data.frame")
  out
}

#' @rdname qtp_compare
#' @param object A `qtp_comparison`.
#' @param ... Unused.
#' @export
summary.qtp_comparison <- function(object, ...) {
  cluster <- if ("cluster" %in% names(object)) object$cluster else seq_len(nrow(object))
  measures <- c("absolute_error_gain", "squared_error_gain", "log_score_gain", "crps_gain")
  do.call(rbind, lapply(measures, function(m) {
    x <- object[[m]]
    data.frame(measure = m, n = sum(!is.na(x)), clusters = length(unique(cluster[!is.na(x)])),
               mean = if (any(!is.na(x))) mean(x, na.rm = TRUE) else NA_real_,
               se = cluster_se(x, cluster), total = sum(x, na.rm = TRUE))
  }))
}
