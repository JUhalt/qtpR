# Which reference forecasts later estimates best when studies that are not
# significant are published less often? Calculations only, no random numbers.
# Base R. From the top folder of the repository, up to 4 minutes:
#   Rscript --vanilla studies/rivals/target.R [output folder]
# Writes same-filter.csv, growth-needed.csv, forecasters.csv and skill.csv
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
options(width = 150)
CRIT <- qnorm(.975)
save_csv <- function(x, file, digits = 5) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  write.csv(x, file.path(OUT, file), row.names = FALSE, na = "")
}

# A study with SE s has the estimate y ~ N(mu, s^2 + tau^2). It is published
# when y > 1.96 s, and otherwise with probability w (statement 1 of
# studies/sim15-selection/protocol.md).
# A: share published; B: mean of the published estimates minus mu (the
# inflation); V: their variance
published <- function(s, mu, tau, w) {
  sd <- sqrt(s^2 + tau^2)
  a <- (CRIT * s - mu) / sd
  A <- w + (1 - w) * pnorm(-a)
  l <- (1 - w) * dnorm(a) / A
  list(A = A, B = sd * l, V = sd^2 * (1 + a * l - l^2), a = a, sd = sd)
}
# n evenly spaced quantiles of the SEs of published studies, when the SEs of
# all studies are uniform between two values
se_points <- function(n, lo, hi, mu, tau, w) {
  g <- seq(lo, hi, length.out = 4001L)
  d <- published(g, mu, tau, w)$A
  approx(cumsum(d) / sum(d), g, (seq_len(n) - .5) / n, rule = 2)$y
}
cdf <- function(y, s, mu, tau, w) {
  k <- published(s, mu, tau, w)
  z <- (y - mu) / k$sd
  ifelse(z <= k$a, w * pnorm(z), w * pnorm(k$a) + pnorm(z) - pnorm(k$a)) / k$A
}
# Mean of |X|, X ~ N(m, v)
mean_abs <- function(m, v) 2 * sqrt(v) * dnorm(m / sqrt(v)) + m * (2 * pnorm(m / sqrt(v)) - 1)
# Expected CRPS, for a published estimate, of a normal forecast with SD sigma
# whose own mean is N(centre, spread2)
crps_of <- function(centre, spread2, sigma, s, mu, tau, w) {
  sd <- sqrt(s^2 + tau^2)
  y <- seq(mu - 8 * sd, mu + 8 * sd, length.out = 4001L)
  h <- y[2L] - y[1L]
  p <- diff(cdf(c(y - h / 2, max(y) + h / 2), s, mu, tau, w))
  sum(p * mean_abs(y - centre, spread2 + sigma^2)) - sigma / sqrt(pi)
}
# CRPS of the best possible forecast, the distribution of published estimates
crps_best <- function(s, mu, tau, w) {
  sd <- sqrt(s^2 + tau^2)
  y <- seq(mu - 8 * sd, mu + 8 * sd, length.out = 8001L)
  f <- cdf(y, s, mu, tau, w)
  sum(f * (1 - f)) * (y[2L] - y[1L])
}
# Inflation of a pool with the weights 1 / (s^2 + tau^2)
pool_inflation <- function(s, mu, tau, w) {
  W <- 1 / (s^2 + tau^2)
  sum(W * published(s, mu, tau, w)$B) / sum(W)
}

# ---- 1. The same filter and the same sizes: inflation of the pool over that
# ---- of later estimates
g <- expand.grid(mu = seq(0, .6, .05), tau = c(0, .05, .1, .15, .2, .3), w = c(.8, .5, .2, .05, 0),
                 lo = c(.03, .05, .10), hi = c(.15, .20, .30))
g$ratio <- mapply(function(mu, tau, w, lo, hi) {
  s <- se_points(200L, lo, hi, mu, tau, w)
  pool_inflation(s, mu, tau, w) / mean(published(s, mu, tau, w)$B)
}, g$mu, g$tau, g$w, g$lo, g$hi)
same <- do.call(rbind, by(g, list(g$tau, g$w), function(x)
  data.frame(tau = x$tau[1L], w = x$w[1L], cells = nrow(x), lowest = min(x$ratio), highest = max(x$ratio),
             above_1 = sum(x$ratio > 1), above_2 = sum(x$ratio > 2))))
save_csv(same, "same-filter.csv")
cat("== 1. Same filter, same sizes: ", nrow(g), " cells, ratio ", paste(round(range(g$ratio), 2), collapse = " to "),
    ", above 1 in ", sum(g$ratio > 1), ", above 2 in ", sum(g$ratio > 2), "\n", sep = "")

# ---- 2. How much must samples grow before the true mean has the smaller bias?
need <- expand.grid(mu = c(0, .1, .2, .3), w = c(.8, .5, .2), tau = c(0, .1))
need$times <- mapply(function(mu, w, tau) {
  pool <- pool_inflation(se_points(200L, .10, .20, mu, tau, w), mu, tau, w)
  gap <- function(r) pool - 2 * mean(published(se_points(200L, .10 * r, .20 * r, mu, tau, w), mu, tau, w)$B)
  if (gap(.05) < 0) NA else 1 / uniroot(gap, c(.05, 1))$root^2
}, need$mu, need$w, need$tau)
save_csv(need, "growth-needed.csv", 2)
cat("\n== 2. Later samples as a multiple of earlier ones (SE .10 to .20) from which the true mean is less biased\n",
    "   (empty: not up to 400 times)\n", sep = "")
print(round(xtabs(times ~ paste("tau", tau, "w", w) + mu, need, addNA = TRUE), 1))

# ---- 3. Expected CRPS of four forecasts of later published estimates: the
# ---- pool, the true mean (nobody knows it), PEESE and the best possible one.
# ---- tau is known, and the SEs are evenly spaced quantiles.
filters <- data.frame(w = c(1, .8, .5, .2, .05, .8, .5, .2, .05, .2, .2, .5, .05),
                      w_later = c(1, .8, .5, .2, .05, 1, 1, 1, 1, .5, .8, .8, .2))
grid <- merge(filters, expand.grid(mu = c(0, .1, .2, .3), tau = c(0, .1, .2), K = c(10L, 20L, 40L),
                                   sizes = c("same", "4 times"), stringsAsFactors = FALSE))
grid <- grid[grid$sizes == "same" | (grid$w == grid$w_later & grid$w < 1), ]
linear <- function(peese, s, tau) {      # weights of the earlier estimates, and the SE
  X <- if (peese) cbind(1, s^2) else cbind(rep(1, length(s)))
  W <- 1 / (s^2 + tau^2)
  C <- solve(crossprod(X * W, X))
  list(w = drop(C[1L, ] %*% t(X * W)), se = sqrt(C[1L, 1L]))
}
res <- do.call(rbind, lapply(seq_len(nrow(grid)), function(i) {
  g <- grid[i, ]
  range <- if (g$sizes == "same") c(.05, .15) else c(.10, .20)
  s0 <- se_points(g$K, range[1L], range[2L], g$mu, g$tau, g$w)
  range <- if (g$sizes == "same") range else range / 2
  s1 <- se_points(7L, range[1L], range[2L], g$mu, g$tau, g$w_later)
  e <- published(s0, g$mu, g$tau, g$w)
  crps <- function(f) mean(vapply(s1, function(s)
    crps_of(g$mu + sum(f$w * e$B), sum(f$w^2 * e$V), sqrt(s^2 + g$tau^2 + f$se^2), s, g$mu, g$tau, g$w_later), 0))
  pool <- crps(linear(FALSE, s0, g$tau))
  earlier <- pool_inflation(s0, g$mu, g$tau, g$w)
  later <- mean(published(s1, g$mu, g$tau, g$w_later)$B)
  data.frame(g[c("sizes", "mu", "tau", "w", "w_later", "K")], inflation_pool = earlier, inflation_later = later,
             crps_pool = pool, true_mean = crps(list(w = 0 * s0, se = 0)) - pool,
             peese = crps(linear(TRUE, s0, g$tau)) - pool,
             best_possible = mean(vapply(s1, crps_best, 0, mu = g$mu, tau = g$tau, w = g$w_later)) - pool)
}))
save_csv(res[do.call(order, res[c("sizes", "w", "w_later", "tau", "mu", "K")]), ], "forecasters.csv")
res$filter <- ifelse(res$w == 1, "none", ifelse(res$w == res$w_later, "unchanged", ifelse(res$w_later == 1, "ends", "weakens")))
res$filter <- paste0(res$filter, ", ", res$sizes, ifelse(res$filter == "weakens", paste0(" (", res$w, " to ", res$w_later, ")"), ""))
count <- function(k, name) tapply(res[[name]] < 0, list(res$filter, K = res$K), sum)
cat("\n== 3. Cells in which a forecast of later published estimates beats the pool. Cells in each entry:\n")
print(table(res$filter, K = res$K))
cat("the true mean\n"); print(count(res, "true_mean")); cat("PEESE\n"); print(count(res, "peese"))
cat("\nRatio of the inflations, 20 earlier studies, tau .10\n")
x <- res[res$K == 20 & res$tau == .1 & res$w < 1 & res$w_later < 1, ]
print(round(xtabs(inflation_pool / inflation_later ~ paste(filter, "w", w) + mu, x), 1))
cat("\nChange of the CRPS (negative = better than the pool), tau .10: the true mean, 20 earlier studies\n")
x <- res[res$K == 20 & res$tau == .1, ]
print(round(xtabs(true_mean ~ paste(filter, "w", w) + mu, x), 4))
cat("the same for PEESE, 40 earlier studies\n")
print(round(xtabs(peese ~ paste(filter, "w", w) + mu, res[res$K == 40 & res$tau == .1, ]), 4))
x <- res[res$K == 20 & res$filter == "unchanged, same", ]
cat("\nBest possible forecast, 20 earlier studies, same filter and sizes: gain over the pool by w\n")
print(tapply(-x$best_possible, x$w, function(v) paste(round(range(v), 4), collapse = " to ")))

# ---- 4. CRPS skill of a right commitment and of one 1.4 times too high,
# ---- against the pool and against the true mean. Same filter and sizes.
sk <- expand.grid(mu = c(.1, .2, .3), w = c(.8, .5, .2), K = c(10L, 20L))
sk <- cbind(sk, t(mapply(function(mu, w, K) {
  tau <- .1
  s0 <- se_points(K, .05, .15, mu, tau, w)
  s1 <- se_points(7L, .05, .15, mu, tau, w)
  e <- published(s0, mu, tau, w)
  f <- linear(FALSE, s0, tau)
  fixed <- function(d) mean(vapply(s1, function(s) crps_of(d, 0, sqrt(s^2 + tau^2), s, mu, tau, w), 0))
  pool <- mean(vapply(s1, function(s)
    crps_of(mu + sum(f$w * e$B), sum(f$w^2 * e$V), sqrt(s^2 + tau^2 + f$se^2), s, mu, tau, w), 0))
  c(right_vs_pool = pool - fixed(mu), high_vs_pool = pool - fixed(1.4 * mu),
    right_vs_true_mean = 0, high_vs_true_mean = fixed(mu) - fixed(1.4 * mu))
}, sk$mu, sk$w, sk$K)))
save_csv(sk, "skill.csv")
cat("\n== 4. CRPS skill against the pool and against the true mean, tau .10\n")
print(round(sk, 4), row.names = FALSE)
