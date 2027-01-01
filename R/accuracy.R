#' Score the accuracy of quantitative commitments
#'
#' Treats each commitment as a forecast of the next observed effect and
#' scores it with proper scoring rules. The forecast for an observation with
#' sampling standard error \eqn{s} is the normal predictive distribution
#' \eqn{N(\delta, s^2 + u^2 + \tau^2)}, where \eqn{u} is the uncertainty of
#' the commitment (`delta_se`) and \eqn{\tau} is the between-study standard
#' deviation of true effects. Ignoring \eqn{\tau} makes almost any commitment
#' look miscalibrated in heterogeneous literatures.
#'
#' The SE and \eqn{\tau} are taken as known, and the intervals use normal, not
#' *t*, quantiles. The SE is also taken as unrelated to the estimate. For a raw
#' correlation this does not hold: the SE is computed from the correlation, so
#' a sample that overestimates it gets too small an SE and too much weight in
#' the reference. Use Fisher z ([qtp_fisher_z()]), whose SE depends on the
#' sample size only. At a correlation of .30 and a small tau the reference is
#' too high by about .02 with 50 people per sample and .005 with 200. More
#' studies do not repair this. In a simulation with raw correlations, paired
#' tests took the side of the higher one of two equally wrong commitments: with
#' 20 to 100 people per sample in up to 47% of programs by the log score and
#' 16% by the CRPS, and with 100 to 400 people in up to 16% and 13%
#' (`studies/sim17-distributions`). Weights by sample size would repair most of
#' the reference, but not the comparison of two commitments. Fisher z repairs
#' most of both, so the package offers no such weights
#' (`studies/reference-forms`).
#'
#' The continuous ranked probability score (CRPS) is in effect-size units,
#' lower is better, and reduces to the absolute error when the predictive
#' spread is zero. The log score is the log predictive density, higher is
#' better. The standardized error \eqn{z = (y - \delta) / \sigma} should have
#' mean near 0 (no bias) and mean square near 1 (honest uncertainty) when
#' the commitments are calibrated; `covered_95` should then be near .95. The
#' mean square checks the variance of the forecasts and not the shape of the
#' distribution. The coverage of a 50% interval depends on the shape as well.
#'
#' @inheritParams qtp_hq
#' @param delta_se Uncertainty (SD) of each commitment. Use 0 for an exact
#'   (point) prediction. A missing value on an element that is scored (one
#'   with an estimate, an SE and a commitment) gives `NA` in every column
#'   for that element: since 2026-12-19 it is no longer read as 0. This
#'   applies to theory values too, since the function cannot tell where a
#'   commitment came from. See "Missing commitment uncertainty" in [qtp()].
#' @param tau Between-study SD of true effects: a nonnegative scalar or a
#'   vector aligned with `estimate`: an estimate from [qtp_tau()] or from
#'   other evidence, or 0 to state that there is no heterogeneity. It has
#'   no default, as in [qtp_compare()]: with any heterogeneity, 0 makes the
#'   intervals too narrow. With several relations, use
#'   `qtp_tau(estimate, se, relation)[as.character(relation)]`; `qtp_tau()`
#'   gives `NA` for a relation with fewer than two estimates.
#' @param levels Central predictive-interval levels whose coverage is
#'   reported.
#' @return A data frame with columns `pred_sd`, `z`, `pit` (probability
#'   integral transform), `log_score`, `crps`, and one `covered_<level>`
#'   indicator per level (for example `covered_95`, or `covered_97.5` for
#'   the level .975).
#' @references Gneiting, T., & Raftery, A. E. (2007). Strictly proper
#'   scoring rules, prediction, and estimation. *Journal of the American
#'   Statistical Association, 102*(477), 359-378.
#'   \doi{10.1198/016214506000001437}
#' @family scoring
#' @examples
#' # The same .30 commitment scored against .30 and .60
#' qtp_accuracy(estimate = c(.30, .60), se = .05, delta = .30, tau = .10)
#' @export
qtp_accuracy <- function(estimate, se, delta, delta_se = 0, tau,
                         levels = c(.50, .80, .95)) {
  if (missing(tau))
    stop("qtp_accuracy() needs tau, the between-study SD of true effects; it has no default. ",
         "Estimate it with qtp_tau() (for example tau = qtp_tau(estimate, se) for two or more ",
         "estimates of one relation) or take it from other evidence, or state tau = 0 to ",
         "assume no heterogeneity (see ?qtp_accuracy).", call. = FALSE)
  if (is.logical(estimate) && all(is.na(estimate))) estimate <- as.numeric(estimate)
  n <- length(estimate)
  estimate <- as_score_input(estimate, "estimate", n)
  se <- as_score_input(se, "se", n)
  delta <- as_score_input(delta, "delta", n)
  delta_se <- as_score_input(delta_se, "delta_se", n)
  tau <- as_score_input(tau, "tau", n)
  if (any(se <= 0, na.rm = TRUE) || any(delta_se < 0, na.rm = TRUE) || any(tau < 0, na.rm = TRUE))
    stop("se must be positive; delta_se and tau nonnegative", call. = FALSE)
  if (!is.numeric(levels) || !length(levels) || any(!is.finite(levels)) ||
      any(levels <= 0 | levels >= 1)) stop("levels must lie strictly between 0 and 1", call. = FALSE)
  # A missing delta_se on a scored element (estimate, SE and commitment
  # present) gives NA scores (test SCO-016 of studies/sim3-defaults, the
  # policy of qtp_hq()). Elements that are not scored keep the former
  # replacement by 0, so their pred_sd is unchanged.
  scored <- !is.na(estimate) & !is.na(se) & !is.na(delta)
  delta_se <- ifelse(is.na(delta_se) & !scored, 0, delta_se)
  sd <- sqrt(se^2 + delta_se^2 + tau^2)
  z <- (estimate - delta) / sd
  out <- data.frame(pred_sd = rep_len(sd, n), z = z, pit = stats::pnorm(z),
                    log_score = stats::dnorm(estimate, delta, sd, log = TRUE),
                    crps = normal_crps(estimate, delta, sd))
  for (level in levels) {
    # the level as given: rounding would name .975 "covered_98" and give two
    # close levels one column
    out[[paste0("covered_", format(100 * level, digits = 10, trim = TRUE, scientific = FALSE))]] <- abs(z) <= stats::qnorm(.5 + level / 2)
  }
  out
}

normal_crps <- function(y, mean, sd) {
  z <- (y - mean) / sd
  sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi))
}

#' Estimate between-study heterogeneity
#'
#' DerSimonian-Laird estimate of the between-study SD \eqn{\tau} of true
#' effects, optionally within groups such as relations.
#'
#' With raw correlations from small samples it finds differences that are not
#' there, because the SE depends on the correlation
#' (`studies/reference-forms`). Use Fisher z ([qtp_fisher_z()]).
#'
#' @inheritParams qtp_hq
#' @param group Optional grouping vector; one estimate is returned per group.
#' @return A named numeric vector of \eqn{\tau} estimates (`NA` for groups
#'   with fewer than two usable observations). Observations with a missing
#'   estimate or SE are left out. So are those with an SE of 0 or less and
#'   those with a missing `group`, with a warning.
#' @references DerSimonian, R., & Laird, N. (1986). Meta-analysis in
#'   clinical trials. *Controlled Clinical Trials, 7*(3), 177-188.
#'   \doi{10.1016/0197-2456(86)90046-2}
#' @family scoring
#' @examples
#' qtp_tau(c(.2, .35, .5, .3), se = .05)
#' @export
qtp_tau <- function(estimate, se, group = NULL) {
  if (is.null(group)) group <- rep("all", length(estimate))
  if (length(se) == 1L) se <- rep(se, length(estimate))
  if (length(se) != length(estimate) || length(group) != length(estimate))
    stop("estimate, se and group must be aligned", call. = FALSE)
  for (x in list(estimate, se)) if (!is.numeric(x) && !all(is.na(x)))
    stop("estimate and se must be numeric", call. = FALSE)
  bad <- sum(!is.na(estimate) & !is.na(se) & se <= 0)
  if (bad) warning(bad, " observation(s) with an SE of 0 or less were left out", call. = FALSE)
  ungrouped <- sum(is.na(group) & !is.na(estimate) & !is.na(se))
  if (ungrouped) warning(ungrouped, " observation(s) with a missing group were left out", call. = FALSE)
  vapply(split(seq_along(estimate), as.character(group)), function(i) {
    ok <- i[!is.na(estimate[i]) & !is.na(se[i]) & se[i] > 0]
    if (length(ok) < 2L) return(NA_real_)
    sqrt(tau_dl2(estimate[ok], se[ok]^2))
  }, numeric(1))
}

# Reference forecast: for every row, a random-effects pooled estimate of the
# rows of the same group from strictly earlier years (those flagged in `use`),
# weighted with the row's own tau.
reference_forecast <- function(year, estimate, se, group, tau, use = NULL) {
  n <- length(year)
  mean <- se_mean <- rep(NA_real_, n)
  usable <- !is.na(estimate) & !is.na(se)
  if (!is.null(use)) usable <- usable & use
  for (idx in split(seq_len(n), as.character(group))) {
    for (i in idx) {
      prior <- idx[usable[idx] & year[idx] < year[i]]
      if (!length(prior) || is.na(tau[i])) next
      w <- 1 / (se[prior]^2 + tau[i]^2)
      mean[i] <- sum(w * estimate[prior]) / sum(w)
      se_mean[i] <- sqrt(1 / sum(w))
    }
  }
  data.frame(ref_delta = mean, ref_delta_se = se_mean)
}

# Cluster-robust standard error of a mean; clusters are typically sources.
# Rows with a missing cluster ID are dropped.
cluster_se <- function(x, cluster) {
  cluster <- as.character(cluster)
  keep <- !is.na(x) & !is.na(cluster)
  x <- x[keep]
  cluster <- cluster[keep]
  g <- length(unique(cluster))
  if (g < 2L) return(NA_real_)
  deviations <- rowsum(x - mean(x), cluster)
  sqrt(g / (g - 1) * sum(deviations^2)) / length(x)
}
