# Score estimates on a common scale against an explicit founding commitment.
qtp_score <- function(estimate, se, delta, delta_se = NA_real_, alpha = .05, beta = .05) {
  n <- length(estimate)
  inputs <- list(estimate = estimate, se = se, delta = delta, delta_se = delta_se)
  for (name in names(inputs)) {
    x <- inputs[[name]]
    if (!is.numeric(x) || !is.null(dim(x)) || !length(x) ||
        !length(x) %in% c(1L, n) || any(is.infinite(x))) {
      stop(name, " must be a finite numeric vector or NA, of length 1 or length(estimate)")
    }
  }
  for (p in list(alpha, beta)) {
    if (!is.numeric(p) || length(p) != 1L || !is.finite(p) || p <= 0 || p >= 1)
      stop("alpha and beta must be probabilities strictly between zero and one")
  }
  if (alpha + beta >= 1) stop("alpha + beta must be less than one")
  if (any(se <= 0, na.rm = TRUE) || any(delta_se < 0, na.rm = TRUE))
    stop("se must be positive and delta_se nonnegative")
  lr <- (delta / se) * ((estimate - delta / 2) / se)
  upper <- log1p(-beta) - log(alpha)
  lower <- log(beta) - log1p(-alpha)
  corroborated <- ifelse(lr >= upper, lr, 0)
  signed <- ifelse(lr <= lower, lr, corroborated)
  bf <- stats::dnorm(estimate, delta, sqrt(se^2 + delta_se^2), log = TRUE) -
    stats::dnorm(estimate, 0, se, log = TRUE)
  bf <- ifelse(rep_len(delta_se, n) == 0, lr, bf)
  data.frame(log_lr = lr, hq_positive = corroborated, hq_signed = signed,
             log_bf = bf, positive_scaled = corroborated * se^2,
             signed_scaled = signed * se^2, bf_scaled = bf * se^2,
             signed_error = estimate - delta, absolute_error = abs(estimate - delta))
}

# Preserve missing periods explicitly; a cumulative series requires complete periods.
qtp_periods <- function(year, score) {
  if (!is.numeric(year) || any(!is.finite(year)) || any(year != trunc(year)) ||
      !is.numeric(score) || any(is.infinite(score)) || length(year) != length(score) ||
      !length(year)) stop("supply aligned integer years and numeric scores")
  years <- sort(unique(year))
  rows <- lapply(years, function(y) {
    x <- score[year == y]
    complete <- x[!is.na(x)]
    data.frame(year = y, rows = length(x), scored = length(complete),
               total = if (length(complete)) sum(complete) else NA_real_,
               mean_score = if (length(complete)) mean(complete) else NA_real_)
  })
  out <- do.call(rbind, rows)
  out$cumulative <- cumsum(out$total)
  out
}
