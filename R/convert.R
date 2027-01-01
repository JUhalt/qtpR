#' Convert correlations to Fisher z
#'
#' Study-level checkpoints ([qtp_samples()], [qtp_reviews()]) need every
#' sample and every review of a relation on one analysis scale. For
#' correlations that scale is Fisher's z, \eqn{z = \tanh^{-1}(r)}, whose
#' sampling SE \eqn{1/\sqrt{n - 3}} depends only on the sample size.
#' Convert a review's pooled correlation the same way, and its confidence
#' limits with [qtp_se_from_ci()] (`transform = "fisher_z"`).
#'
#' A **partial correlation** from `n` people with `q` covariates varies like a
#' plain correlation from `n - q` people (for normal scores, straight-line
#' effects of the covariates and the same spread at all their values), so
#' `qtp_fisher_z(partial_r, n - q)` gives its
#' SE, \eqn{1/\sqrt{n - q - 3}} (see van Aert, 2023, for meta-analyses of
#' partial correlations on this scale). A regression that prints the t value
#' of the predictor and the residual degrees of freedom gives the partial
#' correlation \eqn{t/\sqrt{t^2 + df}}, with `n - q = df + 2`. This does not
#' hold for a standardized beta, for a partial correlation computed from
#' pooled correlations, or for correlations corrected for unreliability.
#' `vignette("unique-effects", package = "qtpR")` shows the steps.
#'
#' This SE is the sampling error of **one** correlation from `n` independent
#' pairs. It is not the SE of a review's pooled correlation: with the total
#' sample size as `n` it would leave out the spread between studies and be
#' far too small. See "Where a standard error comes from" in
#' [qtp_se_from_ci()].
#'
#' @param r Correlations, strictly between -1 and 1. Missing values are
#'   kept.
#' @param n Optional sample sizes, finite and greater than 3: one value, or
#'   one per correlation. Missing values (also an all-`NA` column) give a
#'   missing `se`.
#' @return A data frame with columns `estimate` (Fisher z) and `se` (`NA`
#'   when `n` is not given or missing).
#' @references Borenstein, M., Hedges, L. V., Higgins, J. P. T., &
#'   Rothstein, H. R. (2009). *Introduction to meta-analysis*. Wiley.
#'   \doi{10.1002/9780470743386}
#'
#'   van Aert, R. C. M. (2023). Meta-analyzing partial correlation
#'   coefficients using Fisher's *z* transformation. *Research Synthesis
#'   Methods, 14*(5), 768-773. \doi{10.1002/jrsm.1654}
#' @family conversion
#' @examples
#' qtp_fisher_z(c(.30, .45), n = c(103, 60))
#'
#' # A partial correlation from 120 people with 2 covariates
#' qtp_fisher_z(.20, n = 120 - 2)
#' # The same from a regression: t and its residual degrees of freedom
#' qtp_fisher_z(2.19 / sqrt(2.19^2 + 116), n = 116 + 2)
#' @export
qtp_fisher_z <- function(r, n = NULL) {
  if (is.logical(r) && all(is.na(r))) r <- as.numeric(r)
  if (!is.numeric(r) || !length(r)) stop("r must be a numeric vector of correlations", call. = FALSE)
  if (any(abs(r) >= 1, na.rm = TRUE))
    stop("Correlations must lie strictly between -1 and 1 (positions ",
         paste(utils::head(which(abs(r) >= 1), 5L), collapse = ", "), ")", call. = FALSE)
  se <- rep(NA_real_, length(r))
  if (!is.null(n)) {
    # An all-missing n (a blank column read as logical) gives missing SEs.
    if (is.logical(n) && all(is.na(n))) n <- as.numeric(n)
    if (!is.numeric(n)) stop("n must be numeric sample sizes", call. = FALSE)
    if (!length(n) %in% c(1L, length(r)))
      stop("n must be one sample size or one per correlation", call. = FALSE)
    if (any(n <= 3, na.rm = TRUE))
      stop("Sample sizes must exceed 3 for the Fisher z standard error (positions ",
           paste(utils::head(which(n <= 3), 5L), collapse = ", "), ")", call. = FALSE)
    if (any(is.infinite(n)))
      stop("Sample sizes must be finite (positions ",
           paste(utils::head(which(is.infinite(n)), 5L), collapse = ", "), ")", call. = FALSE)
    se <- 1 / sqrt(rep_len(n, length(r)) - 3)
  }
  data.frame(estimate = atanh(r), se = se)
}

#' Standard error from a confidence interval
#'
#' Recovers the standard error of an estimate on its analysis scale from a
#' reported symmetric confidence interval:
#' \eqn{SE = (g(upper) - g(lower)) / (2 q)}, where \eqn{g} is the
#' transformation to the analysis scale and \eqn{q} the quantile of the
#' normal distribution (`df = Inf`) or of the t distribution with `df`
#' degrees of freedom at \eqn{(1 + level) / 2}.
#'
#' Use `transform = "fisher_z"` for intervals reported for correlations,
#' `"log"` for ratios (odds, risk or hazard ratios), and `df = k - 1` for
#' Hartung-Knapp-Sidik-Jonkman intervals of a meta-analysis of `k`
#' samples. The interval must be symmetric on the analysis scale, as Wald
#' intervals are.
#'
#' @section Where a standard error comes from:
#' Every score uses the SE of the estimate. One that is too small makes the
#' intervals too narrow: forecasts miss more often than they should. One that
#' is too large makes them too wide, which inflates coverage. On average,
#' either error worsens the CRPS and the log score. An SE can come from three places. They rest on different assumptions and
#' are not interchangeable:
#'
#' | Source | What it assumes | What goes wrong otherwise |
#' |---|---|---|
#' | The SE a paper prints | It belongs to this estimate, on this scale. For a pooled estimate, you know whether it includes the spread between studies (random effects) or not (fixed effect) | A fixed-effect SE of a varied literature is too small. Some reviews print the SD of the correlations, which is not an SE |
#' | A confidence interval (this function) | The level, the quantile (normal, or t with `df`) and the scale on which the interval is symmetric are the ones you state | See the sizes below |
#' | The sample size ([qtp_fisher_z()]) | One sample of `n` independent pairs; a correlation that is not corrected for unreliability. For a partial correlation with `q` covariates, enter `n - q` | It holds sampling error only, so it is too small for a pooled estimate, for clustered data and for a corrected correlation |
#'
#' How large the error is when an interval is read wrongly:
#' * a 90% interval read as 95%: the SE is 16% too small; a 99% interval,
#'   31% too large;
#' * a Hartung-Knapp-Sidik-Jonkman interval of 5 studies read with the
#'   normal quantile: 42% too large (15% for 10 studies);
#' * correlation limits of .40 and .60 without `transform = "fisher_z"`: .051
#'   instead of .069, which is 26% too small on the z scale;
#' * limits rounded to 2 decimals: off by up to .0026, which matters when
#'   the SE itself is about .01.
#'
#' Keep one scale within an analysis: an SE of r goes with r, and an SE of z
#' with z. Where a paper gives more than one source, prefer the printed SE,
#' then an interval with 3 or more decimals, then (for a single sample only)
#' the sample size, and note which you used. This order is a judgment, not a tested rule. qtpR does not
#' record or check how each SE was obtained; [qtp_check()] only looks for
#' signs of trouble (`ci_consistency`, `se_rounding`, `implied_n`).
#'
#' @param lower,upper Lower and upper confidence limits, as reported. Both
#'   must be finite: an interval that is open on one side gives no SE. Enter
#'   `NA` for a limit that is not reported.
#' @param level Confidence level, strictly between 0 and 1.
#' @param df Degrees of freedom of the t quantile; `Inf` (default) uses the
#'   normal quantile. One value, or one per interval, never missing (missing
#'   limits give a missing SE, but a missing `df` stops with its positions).
#' @param transform `"identity"` (default), `"fisher_z"` (limits are
#'   correlations) or `"log"` (limits are ratios).
#' @return A numeric vector of standard errors on the analysis scale.
#' @references Higgins, J. P. T., Li, T., & Deeks, J. J. (2024). Choosing
#'   effect measures and computing estimates of effect. In *Cochrane Handbook
#'   for Systematic Reviews of Interventions* (version 6.5, chapter 6).
#' @family conversion
#' @examples
#' qtp_se_from_ci(.18, .32, transform = "fisher_z")   # correlation CI
#' qtp_se_from_ci(.8, 1.5, transform = "log")          # odds-ratio CI
#' qtp_se_from_ci(.10, .30, df = 9)                    # HKSJ interval, k = 10
#' @export
qtp_se_from_ci <- function(lower, upper, level = .95, df = Inf,
                           transform = c("identity", "fisher_z", "log")) {
  transform <- match.arg(transform)
  if (is.logical(lower) && all(is.na(lower))) lower <- as.numeric(lower)
  if (is.logical(upper) && all(is.na(upper))) upper <- as.numeric(upper)
  n <- max(length(lower), length(upper))
  if (!is.numeric(lower) || !is.numeric(upper) || !length(lower) || !length(upper) ||
      !all(c(length(lower), length(upper)) %in% c(1L, n)))
    stop("lower and upper must be numeric vectors of the same length", call. = FALSE)
  lower <- rep_len(lower, n)
  upper <- rep_len(upper, n)
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 || level >= 1)
    stop("level must be a single number strictly between 0 and 1", call. = FALSE)
  positions <- function(bad) paste(utils::head(which(bad), 5L), collapse = ", ")
  if ((is.numeric(df) || is.logical(df)) && anyNA(df))
    stop("df is missing at position(s) ", positions(is.na(df)), ": give each interval's ",
         "degrees of freedom (Inf for a normal interval)", call. = FALSE)
  if (!is.numeric(df) || !length(df) %in% c(1L, n) || any(df <= 0))
    stop("df must be positive (Inf for a normal interval): one value or one per interval",
         call. = FALSE)
  either <- function(test) (!is.na(lower) & test(lower)) | (!is.na(upper) & test(upper))
  reversed <- !is.na(lower) & !is.na(upper) & lower > upper
  if (any(reversed))
    stop("lower is above upper at position(s) ", positions(reversed), call. = FALSE)
  outside <- either(function(x) abs(x) >= 1)
  if (transform == "fisher_z" && any(outside))
    stop("Correlation limits must lie strictly between -1 and 1 (position(s) ",
         positions(outside), ")", call. = FALSE)
  nonpositive <- either(function(x) x <= 0)
  if (transform == "log" && any(nonpositive))
    stop("Ratio limits must be positive for transform = 'log' (position(s) ",
         positions(nonpositive), ")", call. = FALSE)
  open <- either(is.infinite)
  if (any(open))
    stop("An interval with an infinite limit gives no SE (position(s) ", positions(open),
         "): enter NA for its limits", call. = FALSE)
  g <- switch(transform, identity = identity, fisher_z = atanh, log = log)
  (g(upper) - g(lower)) / (2 * stats::qt(.5 + level / 2, rep_len(df, n)))
}
