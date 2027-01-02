# Columns of NA read from a blank spreadsheet column arrive as logical; treat
# them as missing numeric values rather than as invalid input.
as_score_input <- function(x, name, n) {
  if (is.logical(x) && all(is.na(x))) x <- as.numeric(x)
  if (!is.numeric(x) || !is.null(dim(x)) || !length(x) ||
      !length(x) %in% c(1L, n) || any(is.infinite(x))) {
    stop(name, " must be a finite numeric vector or NA, of length 1 or length(estimate)",
         call. = FALSE)
  }
  x
}

check_error_rates <- function(alpha, beta) {
  for (p in list(alpha, beta)) {
    if (!is.numeric(p) || length(p) != 1L || !is.finite(p) || p <= 0 || p >= 1)
      stop("alpha and beta must be probabilities strictly between zero and one", call. = FALSE)
  }
  if (alpha + beta >= 1) stop("alpha + beta must be less than one", call. = FALSE)
}

#' Score observations against a quantitative commitment and against zero
#'
#' Computes, for each observation, the likelihood-based hypothesis-quality
#' (HQ) scores of Witte's framework, an informed log Bayes factor, and the
#' prediction error. These scores compare the commitment `delta` with a
#' prediction of zero. They answer "is the effect closer to `delta` than to
#' zero?", not "how accurate was `delta`?". Use [qtp_accuracy()] for the
#' accuracy of a commitment.
#'
#' With observation \eqn{y}, sampling standard error \eqn{s} and commitment
#' \eqn{\delta}, the log likelihood ratio of \eqn{N(\delta, s^2)} against
#' \eqn{N(0, s^2)} is \eqn{L = [y^2 - (y - \delta)^2] / (2 s^2)}. The Wald
#' bounds are \eqn{U = \log((1-\beta)/\alpha)} and
#' \eqn{D = \log(\beta/(1-\alpha))}. Original HQ keeps \eqn{L} when
#' \eqn{L \ge U} and is zero otherwise; signed HQ also keeps \eqn{L} when
#' \eqn{L \le D}. The informed log Bayes factor compares
#' \eqn{N(\delta, s^2 + u^2)} with \eqn{N(0, s^2)} at \eqn{y}, where
#' \eqn{u} is `delta_se`; with \eqn{u = 0} it equals \eqn{L}.
#'
#' With raw correlations a high estimate has a small SE, which makes \eqn{L}
#' too large on average. For a right commitment of .30 and no heterogeneity
#' its mean is 37% above the exact one with 50 people per sample, and 20%
#' with 200 (`studies/reference-forms`). Use Fisher z ([qtp_fisher_z()]).
#'
#' The variance-scaled scores multiply by \eqn{s^2}. Outside the Wald dead
#' zone, scaled signed HQ equals \eqn{y^2/2 - (y - \delta)^2/2}: half the
#' reduction in squared error achieved by \eqn{\delta} relative to a forecast
#' of zero. It therefore rises when an observation overshoots a positive
#' commitment, and its sum grows with the number of observations.
#'
#' @section The sum of log Bayes factors:
#' Adding `log_bf` over studies does not test whether the average effect is
#' the stated number. With \eqn{u > 0} the sum compares "the average is
#' exactly \eqn{\delta} and true effects differ between studies with SD
#' \eqn{u}" with "every true effect is exactly 0". If true effects do differ,
#' the second claim can lose although the average is 0. Example: ten studies
#' with SE .05, an average of 0 and true effects with an SD of .15. Then the sum
#' favors a stated .20 (SD .10) by more than 10 to 1 in about 74% of cases. To
#' test a stated number, use [qtp_test()].
#'
#' @section Correspondence with Witte (2025):
#' * \eqn{L} is the natural log of Witte's likelihood ratio
#'   \eqn{L(d = \delta)/L(d = 0)}, computed under a normal model with known
#'   standard error on the scale of `estimate`. Witte writes the hypotheses
#'   for \eqn{d}; on another scale (such as Fisher's z) the values differ.
#'   Witte and Zenker (2017) report decimal logs, which equal
#'   \eqn{L / \log 10}.
#' * \eqn{U} and \eqn{-D} are the logs of his Wald criteria
#'   \eqn{(1-\beta)/\alpha} and \eqn{(1-\alpha)/\beta}. He asks that
#'   \eqn{\alpha = \beta}, as in the defaults.
#' * `hq_positive` is his HQ (the likelihood ratio when it reaches the
#'   criterion, otherwise zero), on the log scale. `hq_signed` adds his rule
#'   that a refuted hypothesis is subtracted. qtpR applies it to each
#'   observation, subtracting the observed log inverse ratio once it reaches
#'   \eqn{(1-\alpha)/\beta}. Subtracting the criterion itself is another
#'   reading.
#' * Witte prints the aggregate over studies as \eqn{HQ^* = \log \sum_i LR_i},
#'   but he justifies it by noting that likelihood ratios multiply and
#'   add only as logs. qtpR follows the justification: it sums log ratios.
#'   It applies the Wald criterion to each observation before summing.
#'   Witte and Zenker (2017) apply it to the accumulated evidence.
#' * The variance-scaled columns, the totals that [summary()][summary.qtp_fit]
#'   and [qtp_aggregate()] report, and the informed Bayes factor are not in
#'   Witte (2025). They come from the original analysis scripts. The Bayes
#'   factor uses the stated uncertainty of the commitment but not tau. With
#'   heterogeneity, a commitment can therefore raise it on average by stating
#'   more uncertainty than it has (`studies/stated-uncertainty`). Scaling by
#'   \eqn{s^2} removes each study's precision from the size of its score
#'   (precision still decides whether it passes the criterion), whereas
#'   Witte's likelihood ratio grows with it. Witte's TQ, as qtpR reads the
#'   paper, is the unscaled sum: the `cumulative` column of
#'   `qtp_trajectory(fit, "hq_signed")`, or of `"hq_positive"` without the
#'   subtraction (not available when `evidence = "bayes"`).
#' * Witte (2025) proposes five criteria. qtpR computes HQ (b), TQ (c) and
#'   the TQ series for (d). The closeness of predicted to observed effects
#'   (a) and the prediction of future events (e) are measured here by the
#'   accuracy and skill scores of [qtp_accuracy()] and [qtp()], not by
#'   Witte's similarity index.
#'
#' @param estimate Observed effects.
#' @param se Positive sampling standard errors, on the scale of `estimate`.
#' @param delta Quantitative commitments (predicted effects).
#' @param delta_se Nonnegative uncertainty (prior SD) of each commitment;
#'   `NA` when unknown, in which case the Bayes factor is `NA`.
#' @param alpha,beta Wald error probabilities defining the decision bounds.
#' @return A data frame with one row per observation and columns `log_lr`,
#'   `hq_positive`, `hq_signed`, `log_bf`, `positive_scaled`,
#'   `signed_scaled`, `bf_scaled`, `signed_error` (`estimate - delta`),
#'   `absolute_error`, and `bf_misleading` (`TRUE` when the Bayes factor
#'   favors `delta` although the observation lies closer to zero than to
#'   `delta`, which happens when the commitment's prior is wide).
#' @references Witte, E. H. (2025). What is a well-developed empirical
#'   research program in psychology and how to measure it. *Zeitschrift fuer
#'   Psychologie, 233*(4), 284-285. \doi{10.1027/2151-2604/a000606}
#'
#'   Witte, E. H., & Zenker, F. (2017). From discovery to justification:
#'   Outline of an ideal research program in empirical psychology.
#'   *Frontiers in Psychology, 8*, 1847. \doi{10.3389/fpsyg.2017.01847}
#' @seealso [qtp_accuracy()] for proper scoring of the commitment's accuracy.
#' @family scoring
#' @examples
#' # A prediction of .30; observations at the prediction and at twice it
#' qtp_hq(estimate = c(.30, .60), se = .05, delta = .30)
#' @export
qtp_hq <- function(estimate, se, delta, delta_se = NA_real_, alpha = .05, beta = .05) {
  if (is.logical(estimate) && all(is.na(estimate))) estimate <- as.numeric(estimate)
  n <- length(estimate)
  estimate <- as_score_input(estimate, "estimate", n)
  se <- as_score_input(se, "se", n)
  delta <- as_score_input(delta, "delta", n)
  delta_se <- as_score_input(delta_se, "delta_se", n)
  check_error_rates(alpha, beta)
  if (any(se <= 0, na.rm = TRUE) || any(delta_se < 0, na.rm = TRUE))
    stop("se must be positive and delta_se nonnegative", call. = FALSE)
  lr <- (delta / se) * ((estimate - delta / 2) / se)
  upper <- log1p(-beta) - log(alpha)
  lower <- log(beta) - log1p(-alpha)
  corroborated <- ifelse(lr >= upper, lr, 0)
  signed <- ifelse(lr <= lower, lr, corroborated)
  bf <- stats::dnorm(estimate, delta, sqrt(se^2 + delta_se^2), log = TRUE) -
    stats::dnorm(estimate, 0, se, log = TRUE)
  bf <- ifelse(rep_len(delta_se, n) %in% 0, lr, bf)
  error <- estimate - delta
  out <- data.frame(log_lr = lr, hq_positive = corroborated, hq_signed = signed,
                    log_bf = bf, positive_scaled = corroborated * se^2,
                    signed_scaled = signed * se^2, bf_scaled = bf * se^2,
                    signed_error = error, absolute_error = abs(error))
  out$bf_misleading <- out$log_bf > 0 & abs(error) > abs(estimate)
  out
}

#' Summarize scores by period
#'
#' Sums scores within each year and accumulates them over years.
#'
#' @param year Whole-number years.
#' @param score Numeric scores aligned with `year`; `NA` marks a row that
#'   could not be scored.
#' @param missing How the cumulative series treats rows without a score.
#'   `"skip"` (the default) accumulates the available scores and reports how
#'   many rows were unscored in each year. `"propagate"` makes the
#'   cumulative value missing from the first year containing an unscored row
#'   onwards, which is appropriate only when every row should be scorable.
#' @return A data frame of class `qtp_periods` with columns `year`, `rows`,
#'   `scored`, `unscored`, `total` (`NA` when no row in the year was scored),
#'   `mean_score` and `cumulative` (`NA` before the first year with a score).
#'   [plot()][plot.qtp_trajectory] draws the yearly totals.
#' @family trajectories
#' @examples
#' qtp_periods(c(2020, 2021, 2021, 2022), c(1, 2, NA, -.5))
#' @export
qtp_periods <- function(year, score, missing = c("skip", "propagate")) {
  missing <- match.arg(missing)
  if (is.logical(score) && all(is.na(score))) score <- as.numeric(score)
  if (!is.numeric(year) || any(!is.finite(year)) || any(year != trunc(year)) ||
      !is.numeric(score) || any(is.infinite(score)) || length(year) != length(score) ||
      !length(year)) stop("supply aligned integer years and numeric scores", call. = FALSE)
  years <- sort(unique(year))
  rows <- lapply(years, function(y) {
    x <- score[year == y]
    complete <- x[!is.na(x)]
    data.frame(year = y, rows = length(x), scored = length(complete),
               unscored = sum(is.na(x)),
               total = if (length(complete)) sum(complete) else NA_real_,
               mean_score = if (length(complete)) mean(complete) else NA_real_)
  })
  out <- do.call(rbind, rows)
  out$cumulative <- accumulate(out$total, out$unscored > 0, missing)
  class(out) <- c("qtp_periods", "data.frame")
  out
}

# Available-case or complete-case running sum of period totals, missing
# before the first period with a total.
accumulate <- function(total, incomplete, missing) {
  running <- cumsum(ifelse(is.na(total), 0, total))
  running[cumsum(!is.na(total)) == 0] <- NA_real_
  if (missing == "propagate") running[cumsum(incomplete) > 0] <- NA_real_
  running
}
