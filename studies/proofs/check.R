# Checks the formulas of README.md in this folder. The script stops if a difference exceeds its limit.
# Each line of the first table compares a formula ("value") with something else ("check").
# The column "against" says what the check is:
#   integral     the package's function, integrated numerically over the distribution of the estimate
#   simulation   the package's function on simulated estimates. The limit is four Monte Carlo SEs.
#   package      a value that a function of the package returns
#   calculation  a second calculation, or a simulation, without the package. It checks the algebra only.
# Run from the root of a checkout (one process, about 90 seconds of processor time):
#   Rscript --vanilla studies/proofs/check.R > studies/proofs/output.txt
suppressMessages(pkgload::load_all(".", quiet = TRUE))
set.seed(20261224)
CUT <- log(.95 / .05)                       # Wald's bound for alpha = beta = .05
Z95 <- qnorm(.975)
Z50 <- qnorm(.75)

# ---- the table of checks -------------------------------------------------------------------------------------------
rows <- list()

# value and check may be vectors. The printed pair is the one that comes closest to its limit.
compare <- function(entry, formula, value, check, limit, against) {
  value <- unname(value)
  check <- unname(check)
  gap <- abs(value - check)
  limit <- pmax(rep_len(limit, length(gap)), 1e-12)
  worst <- which.max(gap / limit)
  rows[[length(rows) + 1L]] <<- data.frame(entry, formula, against, cases = length(gap), value = value[worst],
                                           check = check[worst], difference = gap[worst], limit = limit[worst])
}

# A statement that must hold in every case: value = number of cases, check = cases in which it holds.
holds <- function(entry, statement, ok, against) {
  n <- length(ok)
  true <- sum(ok %in% TRUE)
  rows[[length(rows) + 1L]] <<- data.frame(entry, formula = statement, against, cases = n, value = n, check = true,
                                           difference = n - true, limit = 0)
}

# Limit of a simulated share (four Monte Carlo SEs, plus one count for rare events) and of a simulated mean.
mc <- function(p, n) 4 * sqrt(p * (1 - p) / n) + 1 / n
mc_mean <- function(x) 4 * sd(x) / sqrt(length(x))

# ---- the formulas --------------------------------------------------------------------------------------------------
# b: commitment minus true mean. v: variance of an estimate (SE^2 + tau^2). s2: variance of the forecast.
mean_abs <- function(m, w) 2 * sqrt(w) * dnorm(m / sqrt(w)) + m * (2 * pnorm(m / sqrt(w)) - 1)
e_crps <- function(b, s2, v) mean_abs(b, s2 + v) - sqrt(s2 / pi)
e_log <- function(b, s2, v) -log(2 * pi * s2) / 2 - (v + b^2) / (2 * s2)
e_cover <- function(b, s2, v, z = Z95) pnorm((b + z * sqrt(s2)) / sqrt(v)) - pnorm((b - z * sqrt(s2)) / sqrt(v))
e_hq <- function(theta, delta) (theta^2 - (delta - theta)^2) / 2

# Mean of h(Y) for Y ~ N(mean, sd^2), by numerical integration. h may jump at `breaks`.
expect <- function(h, mean, sd, breaks = NULL) {
  low <- mean - 12 * sd
  high <- mean + 12 * sd
  ends <- c(low, sort(breaks[breaks > low & breaks < high]), high)
  f <- function(y) h(y) * dnorm(y, mean, sd)
  piece <- function(i) integrate(f, ends[i], ends[i + 1], rel.tol = 1e-9, abs.tol = 1e-13, subdivisions = 500L)$value
  sum(vapply(seq_len(length(ends) - 1L), piece, 0))
}

# ---- entries 1 to 3: scores of a normal forecast, propriety, ignoring tau -------------------------------------------
entry_1 <- function() {
  g <- expand.grid(theta = .3, delta = c(.10, .30, .45), se = c(.04, .12), tau = c(0, .1, .2), said = c(0, .1),
                   u = c(0, .05))
  v <- g$se^2 + g$tau^2
  s2 <- g$se^2 + g$said^2 + g$u^2
  b <- g$delta - g$theta
  integral <- function(column) vapply(seq_len(nrow(g)), function(i) {
    x <- g[i, ]
    h <- function(y) as.numeric(column(qtp_accuracy(y, x$se, x$delta, x$u, x$said)))
    edge <- x$delta + c(-1, 1) * Z95 * sqrt(s2[i])
    expect(h, x$theta, sqrt(v[i]), edge)
  }, 0)
  compare("1", "expected CRPS = M(b, sigma^2 + v) - sigma/sqrt(pi)", e_crps(b, s2, v),
          integral(function(a) a$crps), 1e-7, "integral")
  compare("1", "expected log score", e_log(b, s2, v), integral(function(a) a$log_score), 1e-7, "integral")
  compare("1", "coverage of the 95% interval", e_cover(b, s2, v), integral(function(a) a$covered_95), 1e-7, "integral")
  compare("1", "expected z^2 = (v + b^2)/sigma^2", (v + b^2) / s2, integral(function(a) a$z^2), 1e-6, "integral")
  # An honest forecast: y - delta ~ N(0, sigma^2), so delta = 0 and an estimate with the whole spread sigma.
  sigma <- c(.05, .1, .2, .4)
  honest <- function(column) {
    vapply(sigma, function(s) expect(function(e) column(qtp_accuracy(e, s, 0, 0, 0)), 0, s), 0)
  }
  compare("1", "honest forecast: CRPS sigma/sqrt(pi)", sigma / sqrt(pi), honest(function(a) a$crps), 1e-8, "integral")
  compare("1", "honest forecast: log score", -log(2 * pi * exp(1) * sigma^2) / 2,
          honest(function(a) a$log_score), 1e-7, "integral")
  # Coverage given one commitment, averaged over commitments that miss with SD u and state it.
  u <- c(.02, .05, .15)
  average <- vapply(u, function(x) expect(function(b) e_cover(b, .0164 + x^2, .0164), 0, x), 0)
  compare("1", "coverage averaged over honest commitments = .95", rep(.95, 3), average, 1e-8, "calculation")
}

# Two programs with different studies: the first is right, the second is off by .05.
two_programs <- data.frame(program = c("right, SE .12, tau .15", "error .05, SE .05, tau .05"), se = c(.12, .05),
                           tau = c(.15, .05), b = c(0, .05))

entry_2 <- function() {
  # The truth is a skewed mixture of two normals, the forecast is normal.
  G <- function(x) .7 * pnorm(x, .2, .08) + .3 * pnorm(x, .5, .15)
  mix <- function(h) .7 * expect(h, .2, .08) + .3 * expect(h, .5, .15)
  area <- function(f) integrate(f, -2, 3, rel.tol = 1e-10, subdivisions = 2000L)$value
  g <- expand.grid(delta = c(.1, .29, .5), sd = c(.05, .17, .4))
  found <- mapply(function(d, s) mix(function(y) qtp_accuracy(y, s, d, 0, 0)$crps), g$delta, g$sd)
  formula <- mapply(function(d, s) area(function(x) (pnorm(x, d, s) - G(x))^2), g$delta, g$sd) +
    area(function(x) G(x) * (1 - G(x)))
  compare("2", "expected CRPS = area (F - G)^2 + area G(1 - G), G not normal", formula, found, 1e-7, "integral")
  # Best commitment and best stated SD for estimates from N(.3, .15^2), found by a search over the package's scores.
  best <- function(loss) optim(c(.2, log(.1)), function(p) {
    expect(function(y) loss(qtp_accuracy(y, exp(p[2]), p[1], 0, 0)), .3, .15)
  }, control = list(reltol = 1e-13, maxit = 2000))$par
  crps <- best(function(a) a$crps)
  logs <- best(function(a) -a$log_score)
  compare("2", "best commitment and SD by the CRPS: the true ones", c(.3, .15), c(crps[1], exp(crps[2])), 1e-4,
          "integral")
  compare("2", "best commitment and SD by the log score: the true ones", c(.3, .15), c(logs[1], exp(logs[2])), 1e-4,
          "integral")
  p <- two_programs
  v <- p$se^2 + p$tau^2
  score <- function(column) {
    mapply(function(s, t, b) expect(function(y) qtp_accuracy(y, s, b, 0, t)[[column]], 0, sqrt(s^2 + t^2)),
           p$se, p$tau, p$b)
  }
  compare("2", "example with two programs: CRPS and log score", c(e_crps(p$b, v, v), e_log(p$b, v, v)),
          c(score("crps"), score("log_score")), 1e-7, "integral")
}

entry_3 <- function() {
  se <- .08
  tau <- c(.02, .05, .1, .2, .4)
  found <- vapply(tau, function(x) {
    edge <- .3 + c(-1, 1) * Z95 * se
    expect(function(y) as.numeric(qtp_accuracy(y, se, .3, 0, 0)$covered_95), .3, sqrt(se^2 + x^2), edge)
  }, 0)
  compare("3", "coverage with tau = 0: 2 Phi(1.96/sqrt(1 + tau^2/SE^2)) - 1",
          2 * pnorm(Z95 / sqrt(1 + (tau / se)^2)) - 1, found, 1e-7, "integral")
  log_score <- function(true, said) {
    expect(function(y) qtp_accuracy(y, se, .3, 0, said)$log_score, .3, sqrt(se^2 + true^2))
  }
  loss <- vapply(tau, function(x) log_score(x, x) - log_score(x, 0), 0)
  ratio <- (tau / se)^2
  compare("3", "loss in log score = [tau^2/SE^2 - log(1 + tau^2/SE^2)]/2", (ratio - log(1 + ratio)) / 2, loss, 1e-7,
          "integral")
  g <- expand.grid(b = seq(0, .4, .01), tau = seq(0, .5, .01))
  g$cover <- e_cover(g$b, se^2, se^2 + g$tau^2)
  holds("3", "coverage with tau = 0 is below .95 for every error when tau > 0", g$cover[g$tau > 0] < .95, "calculation")
  falls <- function(b) all(diff(g$cover[g$b == b]) < 0)
  small <- unique(g$b)[unique(g$b) <= Z95 * se]
  holds("3", "it falls as tau grows if the error is at most 1.96 SE", vapply(small, falls, NA), "calculation")
  holds("3", "it can rise with tau if the error is larger (error 3 SE)",
        e_cover(3 * se, se^2, 2 * se^2) > e_cover(3 * se, se^2, se^2), "calculation")
}

# ---- entries 4 to 8: HQ and TQ -------------------------------------------------------------------------------------
entry_4 <- function() {
  n <- 2000L
  y <- runif(n, -.6, .9)
  se <- runif(n, .03, .3)
  A <- runif(n, -.6, .9)
  B <- runif(n, -.6, .9)
  a <- qtp_hq(y, se, A)
  b <- qtp_hq(y, se, B)
  compare("4", "SE^2 (L_A - L_B) = [(y - B)^2 - (y - A)^2]/2", ((y - B)^2 - (y - A)^2) / 2,
          (a$log_lr - b$log_lr) * se^2, 1e-10, "package")
  closer <- abs(y - A) < abs(y - B)
  holds("4", "one estimate: the zero zone never puts the closer value lower",
        ifelse(closer, a$hq_signed >= b$hq_signed, a$hq_signed <= b$hq_signed), "package")
  holds("4", "one estimate: L is at most y^2/(2 SE^2)", a$log_lr <= y^2 / (2 * se^2) + 1e-9, "package")
  # Two estimates, .25 and .15, SE .10: A = .20 has half the squared error of B = .25, but the lower HQ sum.
  two <- c(.25, .15)
  a <- qtp_hq(two, .1, .20)
  b <- qtp_hq(two, .1, .25)
  compare("4", "example with zone: squared errors .005, .010; HQ sums 3, 3.125", c(.005, .010, 3, 3.125),
          c(sum(a$absolute_error^2), sum(b$absolute_error^2), sum(a$hq_signed), sum(b$hq_signed)), 1e-10, "package")
  # Estimates .30 (SE .05) and .10 (SE .20): A = .20 has the smaller squared error, but the lower unscaled sum.
  two <- c(.30, .10)
  se <- c(.05, .20)
  a <- qtp_hq(two, se, .20)
  b <- qtp_hq(two, se, .28)
  compare("4", "example, no zone: squared errors .0200, .0328; sums of L 16, 17.64", c(.0200, .0328, 16, 17.64),
          c(sum(a$absolute_error^2), sum(b$absolute_error^2), sum(a$log_lr), sum(b$log_lr)), 1e-10, "package")
  holds("4", "in that example the sum of scaled HQ keeps the order", sum(a$log_lr * se^2) > sum(b$log_lr * se^2),
        "package")
}

# Expected log likelihood ratio of qtp_hq() without the zero zone, times SE^2 if `scaled`.
hq_integral <- function(theta, delta, se, tau = 0, scaled = TRUE) {
  mapply(function(t, d, s, h) {
    L <- expect(function(y) qtp_hq(y, s, d)$log_lr, t, sqrt(s^2 + h^2))
    if (scaled) L * s^2 else L
  }, theta, delta, se, tau)
}

entry_5 <- function() {
  g <- expand.grid(theta = c(.1, .3, .6), delta = c(-.2, .15, .3, .8), se = c(.05, .12), tau = c(0, .15))
  compare("5", "expected scaled HQ = (theta^2 - b^2)/2", e_hq(g$theta, g$delta),
          hq_integral(g$theta, g$delta, g$se, g$tau), 1e-8, "integral")
  compare("5", "commitment .30: .045 for a true mean of .30 and .135 for .60", c(.045, .135),
          hq_integral(c(.3, .6), .3, .08), 1e-8, "integral")
}

# The examples of entry 6.
hq_pairs <- data.frame(case = c("exact, small effect", "off by .34, larger effect", "error .05, SE .12",
                                "error .15, SE .06"),
                       theta = c(.2, .4, .3, .3), delta = c(.2, .74, .35, .45), se = c(.08, .08, .12, .06))

entry_6 <- function() {
  A <- expand.grid(theta = seq(.05, .8, .15), b = c(0, .05, -.1))
  B <- expand.grid(theta = seq(.05, .8, .15), b = c(.06, -.15, .34))
  A$hq <- hq_integral(A$theta, A$theta + A$b, .08)
  B$hq <- hq_integral(B$theta, B$theta + B$b, .08)
  pair <- expand.grid(A = seq_len(nrow(A)), B = seq_len(nrow(B)))
  A <- A[pair$A, ]
  B <- B[pair$B, ]
  gap <- (B$theta^2 - A$theta^2) - (B$b^2 - A$b^2)
  keep <- abs(A$b) < abs(B$b) & abs(gap) > 1e-6       # A more accurate, ties left out
  holds("6", "HQ puts A higher exactly when theta_B^2 - theta_A^2 < b_B^2 - b_A^2",
        (A$hq > B$hq)[keep] == (gap < 0)[keep], "integral")
  x <- hq_pairs
  compare("6", "table of examples, scaled and unscaled HQ",
          c(e_hq(x$theta, x$delta), e_hq(x$theta, x$delta) / x$se^2),
          c(hq_integral(x$theta, x$delta, x$se), hq_integral(x$theta, x$delta, x$se, scaled = FALSE)), 1e-7, "integral")
  # Two programs of 30 rows, effect .15. How often does the mean score rank them rightly?
  N <- 20000L
  draw <- function(delta) {
    y <- rnorm(N * 30L, .15, sqrt(.12^2 + .15^2))
    x <- qtp_hq(y, .12, delta)
    cbind(hq = rowMeans(matrix(x$log_lr * .12^2, N)), error = rowMeans(matrix(x$absolute_error^2, N)))
  }
  p <- rbind(noise_example(b = c(-.05, -.10)), noise_example(b = c(.05, .10)))
  found <- t(vapply(c(-1, 1), function(sign) {
    a <- draw(.15 + sign * .05)
    b <- draw(.15 + sign * .10)
    c(mean(a[, "hq"] > b[, "hq"]), mean(a[, "error"] < b[, "error"]))
  }, c(0, 0)))
  compare("6", "noise: share of right rankings by HQ, both signs of the errors", p[, "hq"], found[, 1],
          mc(p[, "hq"], N), "simulation")
  compare("6", "noise: the same by the squared error (normal approximation)", p[, "error"], found[, 2],
          .01 + mc(p[, "error"], N), "simulation")
  g <- expand.grid(theta = seq(.01, .6, .01), A = c(-.05, .05), B = c(-.15, -.1, .1, .15))
  share <- mapply(function(t, a, b) noise_example(t, c(a, b)), g$theta, g$A, g$B)
  limit <- g$theta^2 + g$theta * (g$A + g$B) - (.12^2 + .15^2) / 2
  holds("6", "HQ is less noisy exactly when theta^2 + theta (b_A + b_B) < v/2", (share["hq", ] > share["error", ]) ==
          (limit < 0), "calculation")
}

# Share of right rankings: exact for HQ, normal approximation for the squared error. Equal effects theta, n rows each.
noise_example <- function(theta = .15, b = c(-.05, -.10), se = .12, tau = .15, n = 30) {
  v <- se^2 + tau^2
  gain <- (b[2]^2 - b[1]^2) / 2
  c(hq = pnorm(gain / sqrt(v * sum((theta + b)^2) / n)), error = pnorm(gain / sqrt(sum(v^2 / 2 + b^2 * v) / n)))
}

# Largest effect for which HQ is less noisy than the squared error, given the sum of the two errors.
noise_limit <- function(errors, v = .12^2 + .15^2) (sqrt(errors^2 + 2 * v) - errors) / 2

# Share of programs whose sum of n log likelihood ratios is above 0 (no zero zone).
tq_above_0 <- function(n, theta = .2, delta = .3, se = .08, tau = .1) {
  pnorm(sqrt(n) * (theta - delta / 2) / sqrt(se^2 + tau^2))
}

entry_7 <- function() {
  N <- 10000L
  for (n in c(10L, 40L)) {
    x <- qtp_hq(rnorm(N * n, .2, sqrt(.08^2 + .1^2)), .08, .3)
    total <- rowSums(matrix(x$log_lr, N))
    p <- tq_above_0(n)
    compare("7", paste("share of programs with TQ > 0 after", n, "studies"), p, mean(total > 0), mc(p, N), "simulation")
    m <- n * .3 * (.2 - .15) / .08^2
    compare("7", paste("mean TQ after", n, "studies, no zero zone"), m, mean(total), mc_mean(total), "simulation")
  }
}

# Expected HQ with the zero zone. L ~ N(m, s^2): mean of L over L >= upper and over L <= lower.
# n = 1: one estimate. n > 1: the zone is applied once, to the sum of L over n studies with equal SEs.
zone <- function(theta, delta, se = 1, tau = 0, alpha = .05, beta = .05, positive = FALSE, n = 1) {
  m <- n * delta * (theta - delta / 2) / se^2
  s <- sqrt(n) * abs(delta) * sqrt(se^2 + tau^2) / se^2
  upper <- log((1 - beta) / alpha)
  lower <- log(beta / (1 - alpha))
  above <- m * pnorm((m - upper) / s) + s * dnorm((upper - m) / s)
  below <- m * pnorm((lower - m) / s) - s * dnorm((lower - m) / s)
  if (positive) above else above + below
}

# Chance that L falls into the zero zone (one estimate, alpha = beta = .05).
zero_share <- function(theta, delta, se = 1, tau = 0) {
  m <- delta * (theta - delta / 2) / se^2
  s <- abs(delta) * sqrt(se^2 + tau^2) / se^2
  pnorm((CUT - m) / s) - pnorm((-CUT - m) / s)
}

# The commitment with the highest expected HQ, as a multiple of the true effect (theta and tau in SEs).
best_commitment <- function(theta, tau = 0, positive = FALSE, n = 1) {
  value <- function(ratio) zone(theta, ratio * theta, tau = tau, positive = positive, n = n)
  grid <- seq(.05, 8, .05)
  start <- grid[which.max(value(grid))]
  optimize(value, start + c(-.05, .05), maximum = TRUE, tol = 1e-8)$maximum
}

# The package's HQ of one estimate, integrated. L passes a bound at the two edges.
zone_integral <- function(theta, delta, se = 1, tau = 0, column = "hq_signed") {
  edge <- delta / 2 + c(-1, 1) * CUT * se^2 / delta
  expect(function(y) qtp_hq(y, se, delta)[[column]], theta, sqrt(se^2 + tau^2), edge)
}

entry_8 <- function() {
  g <- expand.grid(theta = c(.1, .3), delta = c(.1, .25, .5), se = c(.05, .15), tau = c(0, .1))
  integral <- function(column) mapply(zone_integral, g$theta, g$delta, g$se, g$tau, column)
  signed <- mapply(zone, g$theta, g$delta, g$se, g$tau)
  positive <- mapply(zone, g$theta, g$delta, g$se, g$tau, MoreArgs = list(positive = TRUE))
  compare("8", "expected signed HQ with the zero zone", signed, integral("hq_signed"), 1e-6, "integral")
  compare("8", "expected HQ without subtraction, with the zero zone", positive, integral("hq_positive"), 1e-6,
          "integral")
  search <- function(theta, tau, column) {
    value <- function(ratio) zone_integral(theta, ratio * theta, tau = tau, column = column)
    optimize(value, c(.9, 2.5), maximum = TRUE, tol = 1e-5)$maximum
  }
  compare("8", "best commitment: theta 2, tau 0, signed and not; theta 4, tau 2, not signed",
          c(best_commitment(2), best_commitment(2, positive = TRUE), best_commitment(4, 2, TRUE)),
          c(search(2, 0, "hq_signed"), search(2, 0, "hq_positive"), search(4, 2, "hq_positive")), 1e-3, "integral")
  k <- expand.grid(theta = seq(-1, 6, .25), delta = c(.5, 1, 2, 4))
  k <- k[abs(k$theta - k$delta / 2) > 1e-9, ]
  holds("8", "alpha = beta: expected signed HQ > 0 exactly when theta > delta/2",
        (mapply(zone, k$theta, k$delta) > 0) == (k$theta > k$delta / 2), "calculation")
  holds("8", "alpha .05, beta .50: this fails (theta = .52 delta)", zone(1.04, 2, beta = .5) < 0, "calculation")
  N <- 100000L
  x <- qtp_hq(rnorm(N, 1, 1), 1, 1)
  p <- zero_share(1, 1)
  compare("8", "share of zeros, exact commitment, true effect 1 SE", p, mean(x$hq_signed == 0), mc(p, N), "simulation")
  entry_8_sum()
}

# The zone applied once, to the sum of L over 20 studies.
entry_8_sum <- function() {
  N <- 20000L
  g <- data.frame(theta = c(1, 1, .5), delta = c(1, 1.5, .5), tau = c(0, 0, 1))
  found <- mapply(function(theta, delta, tau) {
    L <- qtp_hq(rnorm(20L * N, theta, sqrt(1 + tau^2)), 1, delta)$log_lr
    total <- rowSums(matrix(L, N))
    total <- ifelse(abs(total) >= CUT, total, 0)
    c(mean(total), mc_mean(total))
  }, g$theta, g$delta, g$tau)
  compare("8", "zone on the sum of 20 studies: expected value", mapply(zone, g$theta, g$delta, tau = g$tau, n = 20),
          found[1, ], found[2, ], "simulation")
  g <- expand.grid(theta = c(.5, 1, 2), delta = c(.5, 1, 3), tau = c(0, 1, 2), n = c(2, 5, 20))
  one <- mapply(zone, g$theta, g$delta, 1 / sqrt(g$n), g$tau / sqrt(g$n))
  compare("8", "it equals one study with SE/sqrt(n) and tau/sqrt(n)", one,
          mapply(zone, g$theta, g$delta, tau = g$tau, n = g$n), 1e-9, "calculation")
}

# ---- entries 9 to 13: a commitment against the running meta-analysis -----------------------------------------------
# x = V/v: variance of the pooled mean over the variance of the new estimate. Bars in units of sqrt(v).
bar_log <- function(x) sqrt(log(1 + x))
bar_crps <- function(x) {
  uniroot(function(b) mean_abs(b, 2) - (1 + sqrt(1 + x)) / sqrt(pi), c(0, 1.01 * sqrt(x)), tol = 1e-13)$root
}
# Right side of the condition for a commitment that states u: r = u^2/v. No win is possible where it is negative.
room <- function(x, r) (1 + r) * (1 + log((1 + x) / (1 + r))) - 1
bar_stated <- function(x, r) sqrt(pmax(0, room(x, r)))
# Whole program: n later studies, equal precision, the reference starts with k0 studies.
bar_program <- function(n, k0 = 1) sqrt(log(1 + n / k0) / n)

# One relation scored by qtp() with tau = .10: the reference forecasts of the package.
example_fit <- function(commitment, se = c(.08, .05, .12, .10, .04, .15, .07, .09), year = 2000 + seq_along(se)) {
  n <- length(se)
  d <- data.frame(relation = "a", year = year, source_id = paste0("s", seq_len(n)), se = se,
                  estimate = rep_len(c(.31, .22, .45, .18, .27, .52, .20, .33), n))
  if (commitment == "provided") {
    d <- data.frame(d, delta = .25, delta_se = 0, anchor_type = "theory_derived", anchor_id = "theory",
                    anchor_year = 2000)
  }
  holdout <- if (commitment == "provided") "later" else "source"
  suppressWarnings(qtp(d, commitment = commitment, holdout = holdout, tau = .10))$rows
}

# Expected score of an honest forecast with SD u of its centre: the error y - delta ~ N(0, SE^2 + tau^2 + u^2).
honest_score <- function(se, u, column) {
  mapply(function(s, x) {
    expect(function(e) qtp_accuracy(e, s, 0, x, .10)[[column]], 0, sqrt(s^2 + .10^2 + x^2))
  }, se, u)
}

# Expected score of a commitment with the error b that states the SD u.
own_score <- function(se, b, column, u = 0) {
  mapply(function(s, b, x) {
    expect(function(y) qtp_accuracy(y, s, b, x, .10)[[column]], 0, sqrt(s^2 + .10^2))
  }, se, b, u)
}

W <- .08^2 + .10^2                          # variance of an estimate in the examples with equal precision

entry_9 <- function() {
  k <- c(1, 2, 3, 5, 10, 20, 50)
  pool <- function(column) honest_score(.08, sqrt(W / k), column)
  compare("9", "log skill is 0 at error sqrt(log(1 + 1/k)), k = 1 to 50", rep(0, 7),
          own_score(.08, bar_log(1 / k) * sqrt(W), "log_score") - pool("log_score"), 1e-7, "integral")
  compare("9", "CRPS skill is 0 at the root of its equation, k = 1 to 50", rep(0, 7),
          pool("crps") - own_score(.08, vapply(1 / k, bar_crps, 0) * sqrt(W), "crps"), 1e-8, "integral")
  square <- function(delta, sd) vapply(sd, function(s) {
    expect(function(y) qtp_hq(y, .08, delta)$absolute_error^2, 0, s)
  }, 0)
  own <- vapply(sqrt(W / k), square, 0, sd = sqrt(W))
  compare("9", "squared errors are equal at error 1/sqrt(k), k = 1 to 50", own, square(0, sqrt(W * (1 + 1 / k))), 1e-9,
          "integral")
  compare("9", "log skill of an exact, right number = log(1 + 1/k)/2", log(1 + 1 / k) / 2,
          own_score(.08, 0, "log_score") - pool("log_score"), 1e-7, "integral")
  x <- 10^seq(-4, 3, .1)
  middle <- vapply(x, bar_crps, 0)
  holds("9", "order of the bars: log score < CRPS < sqrt(V/v)", bar_log(x) < middle & middle < sqrt(x), "calculation")
}

entry_10 <- function() {
  d <- example_fit("provided")
  v <- d$se^2 + .10^2
  V <- 1 / cumsum(1 / v)
  compare("10", "variance of the reference of qtp() = 1/sum of weights", V[-8], d$ref_delta_se[-1]^2, 1e-12, "package")
  x <- V[-8] / v[-1]
  se <- d$se[-1]
  ref <- d$ref_delta_se[-1]
  compare("10", "log skill is 0 at error sqrt(v log(1 + V/v)), unequal SEs", rep(0, 7),
          own_score(se, sqrt(v[-1]) * bar_log(x), "log_score") - honest_score(se, ref, "log_score"), 1e-7, "integral")
  compare("10", "CRPS skill is 0 at sqrt(v) times the root for V/v, unequal SEs", rep(0, 7),
          honest_score(se, ref, "crps") - own_score(se, sqrt(v[-1]) * vapply(x, bar_crps, 0), "crps"), 1e-8, "integral")
  g <- expand.grid(V = c(.0005, .005, .05), v = seq(.002, .1, .002))
  bar <- sqrt(g$v * log(1 + g$V / g$v))
  holds("10", "the bar is below the SE of the pooled mean", bar < sqrt(g$V), "calculation")
  rises <- apply(matrix(bar, 3), 1, function(b) all(diff(b) > 0))
  holds("10", "and it rises with v", rises, "calculation")
  # Two numerical steps in the proof of the order of the bars.
  r <- seq(.001, 4, .001)
  holds("10", "step of the proof: r^2 <= 6 log(1 + r^2) for r up to 4", r^2 <= 6 * log(1 + r^2), "calculation")
  holds("10", "step of the proof: the integral of exp(-r^2/4) from 0 to 4 is above 1.76",
        integrate(function(r) exp(-r^2 / 4), 0, 4)$value > 1.76, "calculation")
}

# Stated SDs u/sqrt(v) beyond which the bar is harder than for an exact number, and beyond which there is no winning.
stated_limits <- function(k) {
  x <- 1 / k
  harder <- uniroot(function(r) room(x, r) - log(1 + x), c(x, 50), tol = 1e-12)$root
  never <- uniroot(function(r) room(x, r), c(x, 50), tol = 1e-12)$root
  sqrt(c(harder = harder, never = never))
}

entry_11 <- function() {
  g <- expand.grid(k = c(1, 5, 20), r = c(.02, .05, .2, .5))
  g$bar <- bar_stated(1 / g$k, g$r)
  g <- g[g$bar > 0, ]
  pool <- function(k, column) honest_score(.08, sqrt(W / k), column)
  log_skill <- function(k, b, u) own_score(.08, b * sqrt(W), "log_score", u * sqrt(W)) - pool(k, "log_score")
  compare("11", "log skill is 0 at the bar of a commitment that states SD u", rep(0, nrow(g)),
          log_skill(g$k, g$bar, sqrt(g$r)), 1e-7, "integral")
  k <- c(1, 2, 3, 5, 10, 20, 50)
  limits <- vapply(k, stated_limits, c(0, 0))
  compare("11", "at the 'harder' SD: log skill is 0 at the bar of an exact number", rep(0, 7),
          log_skill(k, bar_log(1 / k), limits["harder", ]), 1e-7, "integral")
  compare("11", "at the 'no win' SD: log skill is 0 without any error", rep(0, 7), log_skill(k, 0, limits["never", ]),
          1e-7, "integral")
  widest <- function(k) optimize(function(r) bar_stated(1 / k, r), c(0, 3 / k), maximum = TRUE)$objective
  compare("11", "the widest bar is 1/sqrt(k)", 1 / sqrt(k), vapply(k, widest, 0), 1e-7, "calculation")
  # Honest commitments: the error really has the SD u.
  h <- expand.grid(k = c(1, 5, 20), ratio = c(.5, .9, 1.1, 2))
  u <- sqrt(h$ratio * W / h$k)
  by_log <- honest_score(.08, u, "log_score") - pool(h$k, "log_score")
  by_crps <- pool(h$k, "crps") - honest_score(.08, u, "crps")
  holds("11", "honest commitments win on average exactly when u^2 < V, both scores",
        c(by_log > 0, by_crps > 0) == rep(h$ratio < 1, 2), "integral")
}

entry_12 <- function() {
  d <- example_fit("provided")
  v <- d$se^2 + .10^2
  P <- cumsum(1 / v)
  cost <- function(d) sum(log(1 + d$ref_delta_se[-1]^2 / (d$se[-1]^2 + .10^2))) / 2
  compare("12", "summed cost of the reference of qtp() = log(P_end/P_1)/2, unequal SEs", log(P[8] / P[1]) / 2, cost(d),
          1e-12, "package")
  equal <- example_fit("provided", se = rep(.08, 101))
  compare("12", "the same with equal precision = log(n + 1)/2, n = 1 to 100", log(2:101) / 2,
          cumsum(log(1 + equal$ref_delta_se[-1]^2 / W)) / 2, 1e-10, "package")
  # Total expected log skill at the bar.
  total <- function(se, b, ref) sum(own_score(se, b, "log_score") - honest_score(se, ref, "log_score"))
  b <- sqrt(log(P[8] / P[1]) / (P[8] - P[1]))
  compare("12", "total log skill is 0 at b^2 (P_end - P_1) = log(P_end/P_1), unequal SEs", 0,
          total(d$se[-1], b, d$ref_delta_se[-1]), 1e-7, "integral")
  g <- expand.grid(n = c(1, 5, 20), k0 = c(1, 3))
  at_bar <- mapply(function(n, k0) {
    total(rep(.08, n), bar_program(n, k0) * sqrt(W), sqrt(W / (k0 + seq_len(n) - 1)))
  }, g$n, g$k0)
  compare("12", "total log skill is 0 at sqrt(log(1 + n/k0)/n), k0 = 1 and 3", rep(0, 6), at_bar, 1e-7, "integral")
  same_year <- example_fit("provided", year = c(2001, 2002, 2002, 2003, 2003, 2004, 2004, 2005))
  holds("12", "studies of the same year: the summed cost is larger", cost(same_year) > cost(d), "package")
}

entry_13 <- function() {
  d <- example_fit("earliest")
  v <- d$se^2 + .10^2
  V <- 1 / cumsum(1 / v)
  compare("13", "stated variance of a first estimate in qtp() = SE^2 + tau^2", rep(v[1], 7),
          d$commitment_sd[-1]^2, 1e-12, "package")
  first <- function(column) honest_score(d$se[-1], d$commitment_sd[-1], column)
  pool <- function(column) honest_score(d$se[-1], d$ref_delta_se[-1], column)
  compare("13", "log skill of a first estimate = log((v + V)/(v + v1))/2",
          log((v[-1] + V[-8]) / (v[-1] + v[1])) / 2, first("log_score") - pool("log_score"), 1e-7, "integral")
  compare("13", "CRPS skill = [sqrt(v + V) - sqrt(v + v1)]/sqrt(pi)",
          (sqrt(v[-1] + V[-8]) - sqrt(v[-1] + v[1])) / sqrt(pi), pool("crps") - first("crps"), 1e-8, "integral")
  # The same in simulated relations: 1 founding study, then 5 later ones, equal SEs.
  N <- 40000L
  y <- matrix(rnorm(6L * N, .3, sqrt(W)), N)
  a <- qtp_accuracy(y[, 6], .08, y[, 1], sqrt(W), .10)
  b <- qtp_accuracy(y[, 6], .08, rowMeans(y[, 1:5]), sqrt(W / 5), .10)
  x <- a$log_score - b$log_score
  compare("13", "log skill of a first estimate, k = 5", log((1 + 1 / 5) / 2) / 2, mean(x), mc_mean(x), "simulation")
}

# ---- entries 14 to 18: tests ---------------------------------------------------------------------------------------
log_normal <- function(y, mean, cov) {                             # log density of a multivariate normal
  R <- chol(cov)
  -sum(log(diag(R))) - length(y) * log(2 * pi) / 2 - sum(backsolve(R, y - mean, transpose = TRUE)^2) / 2
}

# Law of the sum of n independent values h(y), y ~ N(law[1], law[2]^2), on a grid from n * low to n * high.
# Discrete convolution by the fast Fourier transform. A value between two grid points is split between them.
sum_law <- function(h, law, n, low, high, size = 2^17) {
  edge <- seq(law[1] - 9 * law[2], law[1] + 9 * law[2], length.out = 100001)
  p <- diff(pnorm(edge, law[1], law[2]))
  place <- (h((edge[-1] + edge[-length(edge)]) / 2) - low) / (n * (high - low)) * (size - 2 * n)
  cell <- floor(place)
  part <- rowsum(c(p * (1 - place + cell), p * (place - cell)), c(cell, cell + 1))
  mass <- numeric(size)
  mass[as.integer(rownames(part)) + 1L] <- part
  cummax(cumsum(Re(fft(fft(mass)^n, inverse = TRUE)) / size))
}

# Power of tests on the sum of h(y) over n studies. null and other: mean and SD of one estimate.
# "both" rejects .025 in each tail, "large" rejects the largest .05. The critical values are returned as well.
sum_power <- function(h, null, other, n) {
  reach <- range(h(seq(-9, 9, .001) * null[2] + null[1]), h(seq(-9, 9, .001) * other[2] + other[1]))
  low <- reach[1] - 1e-6
  high <- reach[2] + 1e-6
  under_null <- sum_law(h, null, n, low, high)
  under_other <- sum_law(h, other, n, low, high)
  level <- c(.025, .95, .975)
  below <- approx(under_null, under_other, level, ties = "ordered")$y
  value <- n * low + n * (high - low) * (seq_along(under_null) - 1) / (length(under_null) - 2 * n)
  list(power = c(both = below[1] + 1 - below[3], large = 1 - below[2]),
       cut = approx(under_null, value, level, ties = "ordered")$y)
}

# Entry 14. A: N(.30, .16^2), B: N(.20, .13^2). Each test decides for A when its sum over 10 studies is large.
LAW_A <- c(.30, .16)
LAW_B <- c(.20, .13)
gains <- list(
  log = function(y) qtp_accuracy(y, .16, .30, 0, 0)$log_score - qtp_accuracy(y, .13, .20, 0, 0)$log_score,
  error = function(y) qtp_hq(y, 1, .20)$absolute_error^2 - qtp_hq(y, 1, .30)$absolute_error^2,
  crps = function(y) qtp_accuracy(y, .13, .20, 0, 0)$crps - qtp_accuracy(y, .16, .30, 0, 0)$crps,
  absolute = function(y) qtp_hq(y, 1, .20)$absolute_error - qtp_hq(y, 1, .30)$absolute_error)

entry_14 <- function() {
  d <- example_fit("provided")
  v <- d$se^2 + .10^2
  y <- d$estimate
  own <- log_normal(y[-1], rep(.25, 7), diag(v[-1]))
  pool <- log_normal(y[-1], rep(y[1], 7), diag(v[-1]) + v[1])       # joint forecast of studies 2 to 8, given study 1
  compare("14", "total log skill in qtp() = log ratio of two joint densities", own - pool, sum(d$skill_log[-1]), 1e-10,
          "package")
  ratio <- log_normal(y, rep(.25, 8), diag(d$se^2)) - log_normal(y, rep(0, 8), diag(d$se^2))
  compare("14", "tau = 0: sum of L in qtp_hq() = log ratio of 'exactly .25' to 'exactly 0'", ratio,
          sum(qtp_hq(y, d$se, .25)$log_lr), 1e-10, "package")
  tests <- lapply(gains, sum_power, null = LAW_B, other = LAW_A, n = 10)
  power <- vapply(tests, function(x) x$power[["large"]], 0)
  # Two of the four have a closed form: the log score is a noncentral chi-square, the squared error is normal.
  c0 <- (.20 / .13^2 - .30 / .16^2) / (1 / .13^2 - 1 / .16^2)
  limit <- qchisq(.95, 10, 10 * ((.20 - c0) / .13)^2) * .13^2 / .16^2
  exact <- c(pchisq(limit, 10, 10 * ((.30 - c0) / .16)^2, lower.tail = FALSE),
             pnorm((.10 * sqrt(10) - qnorm(.95) * .13) / .16))
  compare("14", "power of log score and squared error: closed form", exact, power[c("log", "error")], 1e-4,
          "calculation")
  N <- 40000L
  simulate <- function(law) {
    y <- rnorm(10L * N, law[1], law[2])
    vapply(names(gains), function(j) rowSums(matrix(gains[[j]](y), N)), numeric(N))
  }
  cut <- vapply(tests, function(x) x$cut[2], 0)
  a <- simulate(LAW_A)
  b <- simulate(LAW_B)
  compare("14", "power of the four tests", power, colMeans(sweep(a, 2, cut) > 0), mc(power, N), "simulation")
  compare("14", "their level", rep(.05, 4), colMeans(sweep(b, 2, cut) > 0), mc(.05, N), "simulation")
  holds("14", "no other of the four has more power than the log score", power[["log"]] > power[-1], "calculation")
  chance <- mean(b[, "log"] >= log(20))
  holds("14", "under B, A leads by log(20) in at most 1/20 of programs", chance <= .05 + mc(.05, N), "simulation")
  power
}

# In which results x (hits out of n) does the test of a nominal hit rate reject? Two-sided: .025 in each tail.
hit_reject <- function(x, n, nominal = .95) {
  pbinom(x, n, nominal) <= .025 | pbinom(x - 1, n, nominal, lower.tail = FALSE) <= .025
}
hit_power <- function(p, n, nominal = .95) sum(dbinom(0:n, n, p)[hit_reject(0:n, n, nominal)])

# Entry 15. Power of tests at .05 for a constant bias b, n studies of equal variance v (SE .08).
# "both": .025 in each tail. "bias only": the tests of the scores reject for large values (hits: for few) only.
bias_power <- function(b, v, n) {
  lambda <- abs(b) * sqrt(n / v)
  crps <- sum_power(function(e) qtp_accuracy(e, .08, 0, 0, sqrt(v - .08^2))$crps, c(0, sqrt(v)), c(-b, sqrt(v)), n)
  z2_low <- pchisq(qchisq(.025, n), n, lambda^2)
  z2_high <- pchisq(qchisq(c(.975, .95), n), n, lambda^2, lower.tail = FALSE)
  p <- e_cover(b, v, v)
  few <- pbinom(0:n, n, .95) <= .05
  pooled <- pnorm(lambda - Z95) + pnorm(-lambda - Z95)
  power <- rbind(both = c(pooled = pooled, z2 = z2_low + z2_high[1], crps = crps$power[["both"]],
                          hits95 = hit_power(p, n)),
                 `bias only` = c(pooled, z2_high[2], crps$power[["large"]], sum(dbinom(0:n, n, p)[few])))
  list(power = power, cut = crps$cut)
}

entry_15 <- function() {
  # The step of the proof: exp(m x - m^2/2) lies above the line through x = -c and x = c exactly outside [-c, c].
  g <- expand.grid(m = c(-3, -1, .2, 2), x = seq(-5, 5, .01))
  curve <- exp(g$m * g$x)
  line <- cosh(g$m * Z95) + g$x * sinh(g$m * Z95) / Z95
  holds("15", "the curve lies above the chord exactly outside +-1.96", (curve > line) == (abs(g$x) > Z95),
        "calculation")
  N <- 40000L
  n <- 20L
  v <- .08^2 + .15^2
  found <- bias_power(.10, v, n)
  a <- qtp_accuracy(rnorm(n * N, 0, sqrt(v)), .08, .10, 0, .15)
  total <- function(x) rowSums(matrix(x, N))
  z <- total(a$z) / sqrt(n)
  z2 <- total(a$z^2)
  crps <- total(a$crps)
  hits <- total(a$covered_95)
  both <- c(mean(abs(z) > Z95), mean(z2 < qchisq(.025, n) | z2 > qchisq(.975, n)),
            mean(crps < found$cut[1] | crps > found$cut[3]), mean(hit_reject(hits, n)))
  large <- c(mean(z2 > qchisq(.95, n)), mean(crps > found$cut[2]), mean(pbinom(hits, n, .95) <= .05))
  compare("15", "power for a bias, .025 in each tail: pooled z, z^2, CRPS, 95% hits", found$power["both", ], both,
          mc(found$power["both", ], N), "simulation")
  compare("15", "the same, one tail only: large z^2, large CRPS, few 95% hits", found$power["bias only", -1], large,
          mc(found$power["bias only", -1], N), "simulation")
  # The convolution, tested on the sum of z^2, for which the noncentral chi-square gives the exact power.
  by_grid <- sum_power(function(e) qtp_accuracy(e, 1, 0, 0, 0)$z^2, c(0, 1), c(.10 / sqrt(v), 1), n)$power
  compare("15", "the calculation behind the CRPS power, tested on z^2", found$power[, "z2"], by_grid, 1e-4,
          "calculation")
  # A commitment that states u: SD of the weighted mean error, unequal precision.
  se <- c(.05, .10, .15, .20)
  w <- 1 / (se^2 + .10^2)
  delta <- rnorm(N, .3, .06)
  error <- vapply(se, function(s) qtp_hq(rnorm(N, .3, sqrt(s^2 + .10^2)), s, delta)$signed_error, numeric(N))
  pooled <- as.vector(error %*% w) / sum(w)
  formula <- sqrt(1 / sum(w) + .06^2)
  compare("15", "SE of the pooled error when the commitment states u", formula, sd(pooled), 4 * formula / sqrt(2 * N),
          "simulation")
  found$power
}

entry_16 <- function() {
  y <- rnorm(200, .3, .2)
  se <- runif(200, .05, .2)
  a <- qtp_accuracy(y, se, .3, .05, .10)
  compare("16", "sum of log scores = constant - (sum of z^2)/2",
          sum(-log(2 * pi * a$pred_sd^2) / 2) - sum(a$z^2) / 2, sum(a$log_score), 1e-9, "package")
  N <- 20000L
  n <- 20L
  for (said in c(.30, .075)) {
    exact <- spread_power(.15, said)
    a <- qtp_accuracy(rnorm(n * N, .3, sqrt(.08^2 + .15^2)), .08, .3, 0, said)
    z <- matrix(a$z, N)
    q0 <- rowSums(z^2)
    q1 <- rowSums((z - rowMeans(z))^2)
    found <- c(mean(q0 < qchisq(.025, n) | q0 > qchisq(.975, n)),
               mean(q1 < qchisq(.025, n - 1) | q1 > qchisq(.975, n - 1)),
               mean(hit_reject(rowSums(matrix(a$covered_50, N)), n, .5)),
               mean(hit_reject(rowSums(matrix(a$covered_95, N)), n)))
    compare("16", paste0("power, true tau .15, stated tau ", said, ": z^2, Q, 50% hits, 95% hits"), exact, found,
            mc(exact, N), "simulation")
  }
}

# Power at .05 (.025 in each tail) when the stated tau is `said` and the true one `tau`, right mean, SE se, n studies.
spread_power <- function(tau, said, se = .08, n = 20) {
  r2 <- (se^2 + tau^2) / (se^2 + said^2)
  chi <- function(df) pchisq(qchisq(.025, df) / r2, df) + pchisq(qchisq(.975, df) / r2, df, lower.tail = FALSE)
  hit <- function(z) 2 * pnorm(z / sqrt(r2)) - 1
  c(z2 = chi(n), q = chi(n - 1), hits50 = hit_power(hit(Z50), n, .5), hits95 = hit_power(hit(Z95), n))
}

# Entry 17, the worst cases of the proof. With probability q, `small` random draws out of B get p-values that are
# uniform on (0, edge). All others are uniform on (edge, 1). Each p-value is valid when q * small / B = edge.
worst_case <- function(N, B, small, edge) {
  hit <- runif(N) < edge * B / small
  p <- matrix(runif(N * B, edge, 1), N)
  p[hit, seq_len(small)] <- runif(sum(hit) * small, 0, edge)         # the order of the draws does not matter
  p
}

entry_17 <- function() {
  x <- seq(.001, .999, .001)
  chance <- function(edge) edge * punif(x, 0, edge) + (1 - edge) * punif(x, edge, 1)
  compare("17", "worst cases: each p-value is valid, P(p <= x) = x", rep(x, 2), c(chance(.025), chance(.05)), 1e-12,
          "calculation")
  N <- 20000L
  B <- 40L
  lower_median <- function(p) apply(p, 1, function(row) sort(row, partial = B / 2)[B / 2])
  found <- c(mean(2 * lower_median(worst_case(N, B, B / 2, .025)) <= .05),
             mean(2 * apply(worst_case(N, B, B / 2 + 1, .025), 1, median) <= .05),
             mean(lower_median(worst_case(N, B, B / 2, .05)) <= .05))
  value <- c(.05, .05 * B / (B + 2), .10)
  compare("17", "worst cases, B = 40: twice the lower median, twice the median, lower median", value, found,
          mc(value, N), "calculation")
  # The package's draws of one row per source: 12 sources, 4 dependent rows each, 21 draws.
  cluster <- rep(1:12, each = 4)
  p_values <- function(bias, programs) replicate(programs, {
    z <- bias + sqrt(.8) * rnorm(12)[cluster] + sqrt(.2) * rnorm(48)
    chk_resample(z, cluster, 21L, sample.int(1e6, 1))["ad", ]
  })
  right <- p_values(0, 1000)
  rate <- mean(2 * apply(right, 2, median) < .05)
  holds("17", "the package's test: twice the median p rejects in at most .05", rate <= .05 + mc(.05, 1000),
        "simulation")
  biased <- p_values(.7, 100)
  holds("17", "power: the median is <= .05 at most twice as often as a single p",
        mean(apply(biased, 2, median) <= .05) <= 2 * mean(biased <= .05), "simulation")
  rate
}

# Entry 18. Power of the hit counts when the stated SD is `factor` times the true one, right mean.
STUDIES <- c(20, 40, 71, 72, 100, 200)
wide_power <- function(factor, z, nominal) {
  vapply(STUDIES, function(m) hit_power(2 * pnorm(z * factor) - 1, m, nominal), 0)
}

entry_18 <- function() {
  n <- 1:200
  exact <- vapply(n, function(m) binom.test(m, m, .95, alternative = "greater")$p.value, 0)
  compare("18", "chance that all n are hits = .95^n", .95^n, exact, 1e-10, "calculation")
  compare("18", "smallest n with .95^n <= .025 and <= .05", c(72, 59),
          c(which(exact <= .025)[1], which(exact <= .05)[1]), .5, "calculation")
  holds("18", "with fewer than 72 studies the test never finds too wide intervals",
        vapply(1:71, function(m) all(pbinom((0:m) - 1, m, .95, lower.tail = FALSE) > .025), NA), "calculation")
  N <- 5000L
  for (factor in c(2, 1.25)) {
    a <- qtp_accuracy(rnorm(200L * N, .3, .1 / factor), .1, .3, 0, 0)
    share <- function(column, nominal) {
      hits <- matrix(a[[column]], N)
      vapply(STUDIES, function(m) mean(hit_reject(rowSums(hits[, seq_len(m)]), m, nominal)), 0)
    }
    value <- c(wide_power(factor, Z95, .95), wide_power(factor, Z50, .5))
    compare("18", paste("power, stated SD", factor, "times too large: 95% and 50% hits, 20 to 200 studies"), value,
            c(share("covered_95", .95), share("covered_50", .5)), mc(value, N) + 1e-3, "simulation")
  }
}

# ---- run and print -------------------------------------------------------------------------------------------------
start <- proc.time()
for (f in list(entry_1, entry_2, entry_3, entry_4, entry_5, entry_6, entry_7, entry_8, entry_9, entry_10, entry_11,
               entry_12, entry_13)) f()
power_14 <- entry_14()
power_15 <- entry_15()
entry_16()
rate_17 <- entry_17()
entry_18()
table <- do.call(rbind, rows)
table$ok <- table$difference <= table$limit
number <- function(x) formatC(x, digits = 5, format = "g")
shown <- data.frame(table["entry"], formula = format(table$formula, justify = "left"),
                    against = format(table$against, justify = "left"), table["cases"],
                    value = number(table$value), check = number(table$check),
                    difference = formatC(table$difference, digits = 1, format = "e"),
                    limit = formatC(table$limit, digits = 1, format = "e"), table["ok"])
options(width = 200)
cat("Checks of the formulas in README.md. The printed case is the one closest to its limit.\n")
cat("A line that counts cases shows the number of cases (value) and of those in which the statement holds (check).\n")
cat("against: integral = the package's function, integrated. simulation = the package's function on simulated data.\n")
cat("         package = a value that the package returns. calculation = without the package (algebra only).\n\n")
print(shown, row.names = FALSE)

section <- function(title) cat("\n", title, "\n", sep = "")
two <- function(x) formatC(x, digits = 2, format = "f")
three <- function(x) formatC(x, digits = 3, format = "f")

section("Entry 1. Coverage of 95% intervals")
cat("  off by one predictive SD:", three(e_cover(1, 1, 1)), "\n")
cat("  right value, stated SD .8 of the true one:", three(e_cover(0, .64, 1)), "\n")
wide <- uniroot(function(s) e_cover(1, s^2, 1) - .95, c(1, 3), tol = 1e-10)$root
cat("  off by one true predictive SD and coverage .950: stated SD", two(wide), "times the true one\n")

section("Entry 2. Two programs with different studies: raw scores can prefer the worse one")
v <- two_programs$se^2 + two_programs$tau^2
print(data.frame(two_programs["program"], crps = three(e_crps(two_programs$b, v, v)),
                 log_score = three(e_log(two_programs$b, v, v))), row.names = FALSE)

section("Entry 3. A right commitment scored with tau = 0")
ratio <- c(.5, 1, 1.25, 2, 3)
print(data.frame(tau_over_se = ratio, coverage = three(e_cover(0, 1, 1 + ratio^2)), mean_z2 = two(1 + ratio^2),
                 log_score_loss = three((ratio^2 - log(1 + ratio^2)) / 2)), row.names = FALSE)

section("Entry 6. Two programs, scaled and unscaled HQ (tau does not matter)")
scaled <- e_hq(hq_pairs$theta, hq_pairs$delta)
print(data.frame(hq_pairs, scaled = formatC(scaled, digits = 4, format = "f"), unscaled = two(scaled / hq_pairs$se^2)),
      row.names = FALSE)
cat("  Share of right rankings, 30 rows per program, SE .12, tau .15:\n")
noise <- data.frame(effect = c(.15, .15, .40), error_1 = c(-.05, .05, -.05), error_2 = c(-.10, .10, -.10))
share <- mapply(function(t, a, b) noise_example(t, c(a, b)), noise$effect, noise$error_1, noise$error_2)
print(data.frame(noise, hq = three(share["hq", ]), squared_error = three(share["error", ])), row.names = FALSE)
cat("  HQ is the less noisy one for effects below", two(noise_limit(c(-.15, 0, .15))),
    "when the errors add up to -.15, 0, .15\n")

section("Entry 7. Share of programs with TQ above 0, commitment .30, true mean .20, SE .08, tau .10")
print(data.frame(studies = c(5, 10, 20, 40), share = three(tq_above_0(c(5, 10, 20, 40)))), row.names = FALSE)

section("Entry 8. The zero zone applied to each study, alpha = beta = .05. True effect and tau in SEs")
theta <- c(1, 2, 3, 4, 6)
print(data.frame(theta, passes = three(pnorm(theta / 2 - CUT / theta)), zero = three(zero_share(theta, theta)),
                 hq_no_zone = two(theta^2 / 2), hq_signed = three(zone(theta, theta))), row.names = FALSE)
cat("  Best commitment as a multiple of the true effect:\n")
best <- function(tau, positive, n = 1) three(vapply(theta, best_commitment, 0, tau, positive, n))
print(data.frame(theta, signed_tau0 = best(0, FALSE), signed_tau1 = best(1, FALSE), signed_tau2 = best(2, FALSE),
                 positive_tau0 = best(0, TRUE), positive_tau1 = best(1, TRUE), positive_tau2 = best(2, TRUE)),
      row.names = FALSE)
cat("  smallest estimate that can give a positive HQ:", three(sqrt(2 * CUT)), "SEs\n")
cat("  The criterion applied once, to the sum over n studies. True effect 1 SE:\n")
several <- expand.grid(tau = c(0, 2), n = c(5, 20, 100))
column <- function(f) unname(mapply(f, several$tau, several$n))
print(data.frame(several[c("n", "tau")], tq_no_zone = two(several$n / 2),
                 zone_on_sum = two(column(function(tau, n) zone(1, 1, tau = tau, n = n))),
                 zone_per_study = two(column(function(tau, n) n * zone(1, 1, tau = tau))),
                 best_on_sum = three(column(function(tau, n) best_commitment(1, tau, FALSE, n))),
                 best_on_sum_positive = three(column(function(tau, n) best_commitment(1, tau, TRUE, n)))),
      row.names = FALSE)

section("Entries 9, 11 and 12. Bars in predictive SDs. n = k later studies in the last column")
k <- c(1, 2, 3, 5, 10, 20, 50)
limits <- vapply(k, stated_limits, c(0, 0))
print(data.frame(k, log_score = two(bar_log(1 / k)), crps = two(vapply(1 / k, bar_crps, 0)), widest = two(1 / sqrt(k)),
                 harder_above = two(limits["harder", ]), no_win_above = two(limits["never", ]),
                 most_log_skill = three(log(1 + 1 / k) / 2), whole_program = two(bar_program(k))),
      row.names = FALSE)
cat("  SE .08, tau .10, k = 5: bar by the log score in effect units", three(bar_log(1 / 5) * sqrt(W)), "\n")

section("Entry 13. Expected skill of a first estimate, equal precision (CRPS in predictive SDs)")
print(data.frame(k = c(k, Inf), log_skill = three(log((1 + 1 / c(k, Inf)) / 2) / 2),
                 crps_skill = three((sqrt(1 + 1 / c(k, Inf)) - sqrt(2)) / sqrt(pi))), row.names = FALSE)

section("Entry 13. The bundled TPB data: mean skill, and the value expected if the estimated tau were the true one")
sheet <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
tpb <- suppressWarnings(qtp(sheet, commitment = "provided"))$rows
tpb <- tpb[tpb$included & !is.na(tpb$skill_crps), ]
P <- tpb$pred_sd^2
P_ref <- tpb$se^2 + tpb$ref_delta_se^2 + tpb$tau^2
print(data.frame(score = c("CRPS", "log score"), estimates = nrow(tpb),
                 observed = three(c(mean(tpb$skill_crps), mean(tpb$skill_log))),
                 expected = three(c(mean(sqrt(P_ref) - sqrt(P)) / sqrt(pi), mean(log(P_ref / P)) / 2))),
      row.names = FALSE)

section("Entry 14. Power of four tests for A against B, 10 studies, level .05 (calculated)")
print(three(power_14), quote = FALSE)

section("Entry 15. Power for a bias of .10, SE .08, tau .15, 20 studies, level .05 (calculated)")
cat("  both: .025 in each tail. bias only: z^2 and CRPS reject for large values, hits for few; pooled z as above.\n")
print(array(three(power_15), dim(power_15), dimnames(power_15)), quote = FALSE)
few <- function(level) max(which(pbinom(0:20, 20, .95) <= level)) - 1
cat("  The hit count rejects at", few(.025), "(both) and", few(.05), "(bias only) hits or fewer. Chance under a right",
    "forecast:", three(pbinom(few(.05), 20, .95)), "\n")

section("Entry 16. Power for a wrong stated tau, right mean, true tau .15, SE .08, 20 studies, .025 in each tail")
print(rbind(`stated tau .30` = three(spread_power(.15, .30)), `stated tau .075` = three(spread_power(.15, .075))),
      quote = FALSE)

section("Entry 17. Twice the median p in the package's test, right forecast (1,000 simulated programs)")
cat("  share of rejections:", three(rate_17), " Monte Carlo SE:", three(sqrt(rate_17 * (1 - rate_17) / 1000)), "\n")

section("Entry 18. Power of the hit counts when the stated SD is too large, right mean")
print(data.frame(n = STUDIES,
                 hits95_twice = three(wide_power(2, Z95, .95)), hits50_twice = three(wide_power(2, Z50, .5)),
                 hits95_1.25 = three(wide_power(1.25, Z95, .95)), hits50_1.25 = three(wide_power(1.25, Z50, .5))),
      row.names = FALSE)
all_hits <- vapply(1:120, function(m) binom.test(m, m, .95)$p.value, 0)
cat("  binom.test() of R (two-sided, another rule for the second tail) rejects from n =",
    max(which(all_hits > .05)) + 1, "on when all n are hits\n")

used <- proc.time() - start
message("seconds of processor time: ", round(sum(used[1:2]), 1), ", elapsed: ", round(used[[3]], 1))
if (any(!table$ok)) stop("a limit is broken: ", paste(table$formula[!table$ok], collapse = "; "))
cat("\nAll", nrow(table), "limits hold.\n")
