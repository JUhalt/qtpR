# Heterogeneity estimators and rescoring under an alternative tau. Used by
# qtp_check(); tau_stats() and score_rows() are written so that qtp_tau(),
# resolve_tau() and the scoring tail of qtp() can call them later.

# Generalized Q statistic Q(t2) = sum w_i(t2) (y_i - mu(t2))^2, decreasing in t2.
tau_q_gen <- function(y, v, t2) {
  w <- 1 / (v + t2)
  sum(w * (y - sum(w * y) / sum(w))^2)
}

# The t2 >= 0 that solves Q(t2) = target (0 when Q(0) is already at or below it).
# Starting values and tolerances are shares of the variances (mean(v) is positive),
# here and in tau_reml(), so the units of the effects do not matter.
tau_q_solve <- function(y, v, target) {
  if (tau_q_gen(y, v, 0) <= target) return(0)
  hi <- max(stats::var(y), mean(v))
  for (i in seq_len(200L)) if (tau_q_gen(y, v, hi) > target) hi <- 2 * hi else break
  stats::uniroot(function(t) tau_q_gen(y, v, t) - target, c(0, hi), tol = 1e-10 * hi,
                 maxiter = 1000L)$root
}

# Restricted log-likelihood of t2 for the random-effects model.
tau_reml_ll <- function(y, v, t2) {
  w <- 1 / (v + t2)
  W <- sum(w)
  m <- sum(w * y) / W
  -0.5 * (sum(log(v + t2)) + log(W) + sum(w * (y - m)^2))
}

tau_reml <- function(y, v) {
  ll <- function(t2) tau_reml_ll(y, v, t2)
  # U is above the maximum. With w_i = 1 / (v_i + t2), the slope of ll is
  # -(W - sum(w^2) / W - sum(w^2 (y - m)^2)) / 2. For t2 >= U / 2, var(y) and
  # mean(v) are at most t2 / 5, so sum(w^2 (y - m)^2) <= (k - 1) / (5 t2), and
  # W - sum(w^2) / W >= W - max(w) >= (5 / 7) (k - 1) / t2 (Cauchy-Schwarz):
  # the slope is negative from U / 2 on.
  U <- 10 * max(stats::var(y), mean(v))
  # The likelihood can have two maxima when very precise and very imprecise
  # estimates come together. The points on a log scale find one near 0.
  grid <- sort(unique(c(U * ((0:40) / 40)^2, exp(seq(log(min(v) / 100), log(U), length.out = 60L)))))
  j <- which.max(vapply(grid, ll, numeric(1)))
  interval <- c(grid[max(1L, j - 1L)], grid[min(length(grid), j + 1L)])
  opt <- stats::optimize(ll, interval, maximum = TRUE, tol = 1e-10 * U)
  if (ll(0) >= opt$objective) 0 else opt$maximum
}

# Cochran's Q and the denominator of the DerSimonian-Laird estimate, W - sum(w^2) / W.
# One estimate far more precise than the others makes both a small difference of
# large terms. So the estimates are taken from the most precise one, and the
# denominator is a sum of w_i (W - w_i) / W, with W - w_i free of cancellation.
dl_parts <- function(y, v) {
  w <- 1 / v
  W <- sum(w)
  j <- which.max(w)
  others <- W - w
  others[j] <- sum(w[-j])
  y <- y - y[j]
  c(Q = sum(w * (y - sum(w * y) / W)^2), denominator = sum(w * (others / W)))
}

tau_dl2 <- function(y, v) {
  x <- dl_parts(y, v)
  max(0, (x[["Q"]] - (length(y) - 1)) / x[["denominator"]])
}

# Usable pairs of estimates and sampling variances.
tau_usable <- function(y, v) {
  ok <- !is.na(y) & !is.na(v) & v > 0
  list(y = y[ok], v = v[ok])
}

# One between-study variance estimate by method (NA for fewer than 2 rows).
tau2_estimate <- function(y, v, method = c("DL", "PM", "REML")) {
  method <- match.arg(method)
  u <- tau_usable(y, v)
  if (length(u$y) < 2L) return(NA_real_)
  switch(method, DL = tau_dl2(u$y, u$v), PM = tau_q_solve(u$y, u$v, length(u$y) - 1),
         REML = tau_reml(u$y, u$v))
}

# Heterogeneity statistics for estimates y with sampling variances v:
# Cochran's Q, I^2, H^2, tau^2 by DerSimonian-Laird, Paule-Mandel and REML,
# the Q-profile confidence interval for tau^2 (Viechtbauer 2007) and the
# fixed-effect mean.
tau_stats <- function(y, v, level = .95) {
  u <- tau_usable(y, v)
  y <- u$y
  v <- u$v
  k <- length(y)
  out <- c(k = k, Q = NA_real_, df = NA_real_, p_Q = NA_real_, I2 = NA_real_, H2 = NA_real_,
           tau2_DL = NA_real_, tau2_PM = NA_real_, tau2_REML = NA_real_, tau2_lo = NA_real_,
           tau2_hi = NA_real_, mu_FE = NA_real_)
  if (k < 2L) return(out)
  w <- 1 / v
  W <- sum(w)
  mu <- sum(w * y) / W
  Q <- sum(w * (y - mu)^2)
  df <- k - 1
  a <- 1 - level
  out[] <- c(k, Q, df, stats::pchisq(Q, df, lower.tail = FALSE),
             if (Q > 0) max(0, (Q - df) / Q) else 0, Q / df,
             tau_dl2(y, v), tau_q_solve(y, v, df), tau_reml(y, v),
             tau_q_solve(y, v, stats::qchisq(1 - a / 2, df)),
             tau_q_solve(y, v, stats::qchisq(a / 2, df)), mu)
  out
}

# Random-effects mean and its variance for a given tau.
re_mean <- function(y, v, tau) {
  w <- 1 / (v + tau^2)
  c(mu = sum(w * y) / sum(w), var = 1 / sum(w))
}

# Tau (SD scale) per group by method; NA for groups with fewer than 2 rows.
# For method = "DL" this equals qtp_tau().
tau_by_group <- function(estimate, se, group, method = "DL") {
  group <- as.character(group)
  idx <- split(seq_along(estimate), factor(group, levels = unique(group)))
  vapply(idx, function(i) sqrt(tau2_estimate(estimate[i], se[i]^2, method)), numeric(1))
}

# Per-row tau under `method` from the rows flagged in `keep`, with the
# fallbacks of tau_from(): the median over other relations, then 0.
tau_rows_from <- function(keep, d, rows, method) {
  est <- if (any(keep)) tau_by_group(d$estimate[keep], d$se[keep], d$relation[keep], method) else numeric()
  own <- unname(est[d$relation[rows]])
  pooled <- if (any(!is.na(est))) stats::median(est, na.rm = TRUE) else NA_real_
  list(tau = ifelse(!is.na(own), own, if (is.na(pooled)) 0 else pooled),
       source = ifelse(!is.na(own), "relation", if (is.na(pooled)) "none (0)" else "other relations"))
}

# Per-row tau under `method`, in the fit's mode: "relation" uses all evidence
# rows of the relation, "prequential" the evidence rows of strictly earlier
# years. A supplied numeric tau is replaced by "relation" mode.
tau_rows <- function(d, evidence, mode, method) {
  n <- nrow(d)
  if (!identical(mode, "prequential")) return(tau_rows_from(evidence, d, seq_len(n), method))
  value <- numeric(n)
  source <- character(n)
  for (y in unique(d$year)) {
    rows <- which(d$year == y)
    r <- tau_rows_from(evidence & d$year < y, d, rows, method)
    value[rows] <- r$tau
    source[rows] <- r$source
  }
  list(tau = value, source = source)
}

# The scoring tail of qtp(): given per-row tau (and its source), recomputes
# commitment_sd, the accuracy scores, the cumulative reference forecast and
# skill, in the column order qtp() creates them. With the fit's own tau it
# reproduces fit$rows exactly.
score_rows <- function(d, tau, tau_source, evidence, reference = "cumulative") {
  d$tau <- tau
  d$tau_source <- tau_source
  stop_blank_commitment_se(blank_commitment_se_rows(d))
  stated <- ifelse(is.na(d$delta_se), 0, d$delta_se)
  d$commitment_sd <- ifelse(is.na(d$delta), NA_real_, sqrt(stated^2 + d$anchor_tau_share * d$tau^2))
  a <- qtp_accuracy(d$estimate, d$se, d$delta, d$commitment_sd, d$tau)
  d[names(a)] <- a
  d$ref_delta <- d$ref_delta_se <- d$ref_log_score <- d$ref_crps <- NA_real_
  if (reference == "cumulative") {
    ref <- reference_forecast(d$year, d$estimate, d$se, d$relation, d$tau, evidence)
    d[names(ref)] <- ref
    r <- qtp_accuracy(d$estimate, d$se, d$ref_delta, d$ref_delta_se, d$tau)
    d$ref_log_score <- r$log_score
    d$ref_crps <- r$crps
  }
  d$skill_log <- d$log_score - d$ref_log_score
  d$skill_crps <- d$ref_crps - d$crps
  d
}
