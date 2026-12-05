# A member is an independent sample contributing one harmonized estimate.
checkpoint_ids <- function(x, label, empty = FALSE) {
  if (is.factor(x)) x <- as.character(x)
  if (!is.character(x) || (!empty && !length(x)) || anyNA(x) ||
      any(!nzchar(trimws(x))) || anyDuplicated(trimws(x)))
    stop(label, " must contain distinct, nonmissing sample IDs", call. = FALSE)
  trimws(x)
}

checkpoint_values <- function(x, ids, label, positive = FALSE) {
  if (!is.numeric(x) || is.null(names(x))) stop(label, " needs a named value for every relevant sample",
                                                call. = FALSE)
  names(x) <- trimws(names(x))
  if (anyDuplicated(names(x)) || !all(ids %in% names(x)))
    stop(label, " needs a named value for every relevant sample", call. = FALSE)
  y <- x[ids]
  if (any(!is.finite(y)) || (positive && any(y <= 0))) stop("Invalid ", label, call. = FALSE)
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
#' `qtp_checkpoint()` is the low-level calculator for two lists of sample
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
#'   default is inverse-variance weighting.
#' @return A list with `shared`, `added`, `dropped`, `first_seen`, `counts`,
#'   `jaccard`, `reused_fraction` and, when computable, `sampling`
#'   (variances, covariance, correlation and SE of the change), `pooled`
#'   and `first_seen_summary`.
#' @family checkpoints
#' @examples
#' earlier <- paste0("s", 1:6)
#' later <- paste0("s", c(1, 3, 4, 5, 7:10))
#' qtp_checkpoint(earlier, later)$first_seen
#' v <- setNames(rep(.04, 10), paste0("s", 1:10))
#' qtp_checkpoint(earlier, later, variances = v)$sampling
#' @export
qtp_checkpoint <- function(previous, current, history = previous, effects = NULL,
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
  v <- checkpoint_values(variances, ids, "variances", TRUE)
  weights <- function(w, members) {
    selected <- if (is.null(w)) 1 / v[members] else checkpoint_values(w, members, "weights", TRUE)
    full <- stats::setNames(numeric(length(ids)), ids)
    full[members] <- selected / sum(selected)
    full
  }
  w1 <- weights(previous_weights, previous)
  w2 <- weights(current_weights, current)
  covariance <- sum(w1 * w2 * v)
  var1 <- sum(w1^2 * v)
  var2 <- sum(w2^2 * v)
  out$sampling <- c(previous_variance = var1, current_variance = var2, covariance = covariance,
                    correlation = covariance / sqrt(var1 * var2), change_se = sqrt(sum((w2 - w1)^2 * v)))
  if (!is.null(effects)) {
    y <- checkpoint_values(effects, ids, "effects")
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
#' should be samples collected after both commitments were fixed. Positive
#' gains favour the revision. `log_score_gain` uses the predictive
#' distributions of [qtp_accuracy()], including the commitments'
#' uncertainty and between-study heterogeneity; with `tau = 0` and
#' `delta_se = 0` it equals `log_lr_revised_vs_predecessor`. Summing gains
#' over observations from the same participants overstates the evidence;
#' [summary()][summary.qtp_comparison] reports means with standard errors
#' clustered by `cluster`.
#'
#' These clustered standard errors are conditional on the two commitments:
#' exact for fixed theory values, conditional for estimated benchmarks
#' such as meta-analyses. See [qtp_progress()] for unconditional tests of
#' estimated checkpoints.
#'
#' @inheritParams qtp_score
#' @param predecessor,revised The two commitments (scalars or aligned
#'   vectors).
#' @param predecessor_se,revised_se Their uncertainties (SDs).
#' @param tau Between-study SD of true effects; see [qtp_tau()].
#' @param cluster Optional IDs (for example sources or samples) used for
#'   clustered standard errors in the summary.
#' @return A data frame of class `qtp_comparison` with one row per
#'   observation and columns `estimate`, `predecessor`, `revised`,
#'   `absolute_error_gain`, `squared_error_gain`,
#'   `log_lr_revised_vs_predecessor`, `log_score_gain`, `crps_gain` and
#'   `cluster`.
#' @family checkpoints
#' @examples
#' x <- qtp_compare(estimate = c(.32, .20, .28), se = c(.06, .07, .05),
#'                  predecessor = .20, revised = .30, tau = .05)
#' x
#' summary(x)
#' @export
qtp_compare <- function(estimate, se, predecessor, revised, predecessor_se = 0, revised_se = 0,
                        tau = 0, cluster = NULL) {
  if (!is.numeric(estimate) || !length(estimate)) stop("Supply numeric estimates", call. = FALSE)
  old <- qtp_score(estimate, se, predecessor)
  new <- qtp_score(estimate, se, revised)
  old_acc <- qtp_accuracy(estimate, se, predecessor, predecessor_se, tau)
  new_acc <- qtp_accuracy(estimate, se, revised, revised_se, tau)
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
