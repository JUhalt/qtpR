# hq-comparison: the exact part, for known tau. See protocol.md, section "What needs no simulation".
#   Rscript studies/hq-comparison/exact.R OUT
# Writes OUT/exact-ranking.csv, OUT/exact-noise.csv and OUT/exact-criterion.csv. Takes a few seconds; no random numbers
# except in the last check.
dest <- commandArgs(TRUE)[1]; stopifnot(!is.na(dest)); dir.create(dest, showWarnings = FALSE, recursive = TRUE)
save <- function(d, f) utils::write.csv(d, file.path(dest, f), row.names = FALSE)
show <- function(d) print(format(d, digits = 3), row.names = FALSE)

# One row: true effect theta, prediction delta, SE s, between-study SD tau. y ~ N(theta, V), V = s^2 + tau^2.
hq <- function(theta, delta) delta * (2 * theta - delta) / 2             # expected scaled HQ without the criterion = (theta^2 - b^2) / 2
folded <- function(b, sd) sd * sqrt(2 / pi) * exp(-b^2 / (2 * sd^2)) + b * (1 - 2 * stats::pnorm(-b / sd))   # E|N(b, sd^2)|
crps <- function(b, V) folded(b, sqrt(2 * V)) - sqrt(V / pi)             # expected CRPS of N(delta, V)
logs <- function(b, V) -.5 * log(2 * pi * V) - (V + b^2) / (2 * V)       # expected log score of N(delta, V)

# Table 1. Two programs, A more accurate than B. Which one does each score rank higher, in expectation?
pair <- function(case, theta, b, s, tau = .10) {                         # theta, b, s: c(A, B)
  V <- s^2 + tau^2; d <- theta + b
  data.frame(case, theta_A = theta[1], theta_B = theta[2], error_A = b[1], error_B = b[2], se_A = s[1], se_B = s[2],
             hq_scaled_A = hq(theta[1], d[1]), hq_scaled_B = hq(theta[2], d[2]), hq_A = hq(theta[1], d[1]) / s[1]^2, hq_B = hq(theta[2], d[2]) / s[2]^2,
             crps_A = crps(b[1], V[1]), crps_B = crps(b[2], V[2]), log_A = logs(b[1], V[1]), log_B = logs(b[2], V[2]))
}
r <- rbind(pair("equal effects", c(.30, .30), c(.05, .15), c(.08, .08)),
           pair("the more accurate has the larger effect", c(.40, .20), c(.05, .15), c(.08, .08)),
           pair("the more accurate has the smaller effect", c(.20, .40), c(.05, .15), c(.08, .08)),
           pair("the same, small difference in effects", c(.29, .30), c(.05, .15), c(.08, .08)),
           pair("the same, exact against far off", c(.20, .40), c(0, .34), c(.08, .08)),
           pair("equal effects, the more accurate is less precise", c(.30, .30), c(.05, .15), c(.12, .06)),
           pair("equal effects and nearly equal errors, the more accurate is much less precise", c(.30, .30), c(.05, .08), c(.20, .06)))
r$hq_scaled_right <- r$hq_scaled_A > r$hq_scaled_B; r$hq_right <- r$hq_A > r$hq_B
r$crps_right <- r$crps_A < r$crps_B; r$log_right <- r$log_A > r$log_B
save(r, "exact-ranking.csv"); show(r[c(1:7, 8:13, 16:19)])

# Table 2. Noise. Equal effects, equal V, n rows per program, errors of opposite sign (.05 against -.10) or the same sign.
# The mean scaled HQ of a program is normal, so its probability is exact. For the CRPS and the squared error the mean and the
# variance of one row are exact, and the mean of n rows is taken as normal.
crps1 <- function(y, m, sd) { z <- (y - m) / sd; sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)) }
crps_var <- function(b, V) {
  sd <- sqrt(V); f <- function(p) stats::integrate(function(y) crps1(y, b, sd)^p * stats::dnorm(y, 0, sd), -10 * sd, 10 * sd, rel.tol = 1e-10)$value
  f(2) - f(1)^2
}
g <- expand.grid(theta = c(.05, .10, .15, .20, .30, .40), se = c(.05, .12), tau = c(.05, .15), signs = c("opposite", "both too high", "both too low"), n = 30, stringsAsFactors = FALSE)
noise <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
  x <- g[i, ]; V <- x$se^2 + x$tau^2
  b <- switch(x$signs, opposite = c(.05, -.10), `both too high` = c(.05, .10), `both too low` = c(-.05, -.10)); d <- x$theta + b
  p <- function(gain, v) stats::pnorm(gain / sqrt(sum(v) / x$n))
  data.frame(x, hq_better_by_formula = x$theta^2 + x$theta * sum(b) < V / 2,
             p_hq = p((b[2]^2 - b[1]^2) / 2, d^2 * V), p_squared_error = p((b[2]^2 - b[1]^2) / 2, V^2 / 2 + b^2 * V),
             p_crps = p(crps(abs(b[2]), V) - crps(abs(b[1]), V), c(crps_var(b[1], V), crps_var(b[2], V))))
}))
stopifnot(identical(noise$hq_better_by_formula, noise$p_hq > noise$p_squared_error))   # the inequality of the protocol
save(noise, "exact-noise.csv"); show(noise)

# Table 3. The criterion. Expected signed HQ of one row, in units of the SE (theta/s, delta/s, tau/s), when values of L between
# -2.944 and 2.944 count as 0. Which prediction gets the highest expected score?
cut <- log(.95 / .05)
gated <- function(delta, theta, tau, positive = FALSE) {                 # L ~ N(delta (theta - delta / 2), delta^2 (1 + tau^2)), s = 1
  m <- delta * (theta - delta / 2); sd <- abs(delta) * sqrt(1 + tau^2)
  upper <- m * stats::pnorm((m - cut) / sd) + sd * stats::dnorm((cut - m) / sd)          # E[L; L > cut]
  lower <- m * stats::pnorm((-cut - m) / sd) - sd * stats::dnorm((-cut - m) / sd)        # E[L; L < -cut]
  if (positive) upper else upper + lower
}
best <- function(theta, tau, positive) {
  d <- seq(.01, 20, by = .01); v <- gated(d, theta, tau, positive); d[which.max(v)]
}
k <- expand.grid(theta_over_se = c(.5, 1, 1.5, 2, 3, 4, 6), tau_over_se = c(0, 1, 2))
k$best_signed <- mapply(best, k$theta_over_se, k$tau_over_se, FALSE); k$best_positive <- mapply(best, k$theta_over_se, k$tau_over_se, TRUE)
k$ratio_signed <- k$best_signed / k$theta_over_se; k$ratio_positive <- k$best_positive / k$theta_over_se
save(k, "exact-criterion.csv"); show(k)

# Check of the closed forms by simulation (one million draws each).
set.seed(20261225)
y <- stats::rnorm(1e6, .3, sqrt(.08^2 + .10^2)); V <- .08^2 + .10^2; L <- .4 * (y - .2); z <- stats::rnorm(1e6, 2, sqrt(2)); l <- 3 * (z - 1.5)
check <- data.frame(what = c("scaled HQ", "CRPS", "variance of the CRPS", "log score", "signed HQ with the criterion", "HQ without subtraction"),
                    exact = c(hq(.3, .4), crps(.1, V), crps_var(.1, V), logs(.1, V), gated(3, 2, 1), gated(3, 2, 1, TRUE)),
                    simulated = c(mean(L), mean(crps1(y, .4, sqrt(V))), stats::var(crps1(y, .4, sqrt(V))), mean(stats::dnorm(y, .4, sqrt(V), log = TRUE)),
                                  mean(l * (abs(l) >= cut)), mean(l * (l >= cut))))
show(check); stopifnot(all(abs(check$exact / check$simulated - 1) < .02))
