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
#' The variance-scaled scores multiply by \eqn{s^2}. Outside the Wald dead
#' zone, scaled signed HQ equals \eqn{y^2/2 - (y - \delta)^2/2}: half the
#' reduction in squared error achieved by \eqn{\delta} relative to a forecast
#' of zero. It therefore rises when an observation overshoots a positive
#' commitment, and its sum grows with the number of observations.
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
#'   favours `delta` although the observation lies closer to zero than to
#'   `delta`, which happens when the commitment's prior is wide).
#' @references Witte, E. H. (2025). What is a well-developed empirical
#'   research program in psychology and how to measure it. *Zeitschrift fuer
#'   Psychologie, 233*(4), 284-285. \doi{10.1027/2151-2604/a000606}
#' @seealso [qtp_accuracy()] for proper scoring of the commitment's accuracy.
#' @family scoring
#' @examples
#' # A prediction of .30; observations at the prediction and at twice it
#' qtp_score(estimate = c(.30, .60), se = .05, delta = .30)
#' @export
qtp_score <- function(estimate, se, delta, delta_se = NA_real_, alpha = .05, beta = .05) {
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
#' @return A data frame with columns `year`, `rows`, `scored`, `unscored`,
#'   `total` (`NA` when no row in the year was scored), `mean_score` and
#'   `cumulative` (`NA` before the first year with a score).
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
