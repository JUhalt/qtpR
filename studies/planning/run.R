# How many later studies does one need? Power of the tests of one or more commitments.
# See README.md. Run from the root of a checkout:
#   Rscript --vanilla studies/planning/run.R [programs per simulated cell] [parts]
# Parts: tables (writes planning.csv), equal, unequal (check 1), one (check 2), right (check 3, reads
# planning.csv), package (checks 4 and 5, example) and compare (stored results, typical values). Default: 4000
# programs and all parts. output.txt joins the printouts of the seven parts, which were run separately. The
# results do not depend on that, because every part sets its own seed.
#
# Unit of every calculation: the SD of one study result, sqrt(SE^2 + tau^2), is 1. The scores
# grow in proportion to this SD, so one calculation serves every SE and tau.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
arg <- commandArgs(TRUE)
PROGRAMS <- if (length(arg)) as.integer(arg[1]) else 4000L
PARTS <- if (length(arg) > 1) arg[-1] else c("tables", "equal", "unequal", "one", "right", "package", "compare")
GOAL <- .80
FILE <- "studies/planning/planning.csv"
SE <- .10                                      # correlation (Fisher z) with about 100 participants
options(width = 120)
started <- proc.time()[["elapsed"]]
say <- function(...) cat(sprintf(...), "\n", sep = "")
title <- function(text) cat("\n== ", text, "\n", sep = "")

# ---------------------------------------------------------------- 1. scores and quadrature

# Loss of the forecast N(m, s^2) at error e = y - m. Skill and gain are differences of losses.
LOSS <- list(
  crps = function(e, s) {
    z <- e / s
    s * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
  },
  log = function(e, s) log(s) + e^2 / (2 * s^2))

# Nodes and weights for the mean of a function of a standard normal variable (Gauss-Hermite)
normal_nodes <- function(n) {
  i <- seq_len(n - 1)
  J <- matrix(0, n, n)
  J[cbind(i, i + 1)] <- sqrt(i)
  J[cbind(i + 1, i)] <- sqrt(i)
  e <- eigen(J, symmetric = TRUE)
  list(x = e$values, w = e$vectors[1, ]^2)
}

# Hermite polynomials He_1 .. He_P, one column each
hermite <- function(z, P) {
  H <- matrix(1, length(z), P + 1)
  H[, 2] <- z
  for (p in seq_len(P - 1)) H[, p + 2] <- z * H[, p + 1] - p * H[, p]
  H[, -1, drop = FALSE]
}

# ---------------------------------------------------------------- 2. skill against the running mean

# Later study i is scored against the mean of K = k + i - 1 earlier results. Its skill is
#   D_i = loss(y_i - m_i, sqrt(1 + 1/K)) - loss(y_i - h, sqrt(1 + u^2)),
# h the error and u the stated SD of the commitment. Returned for i = 1 .. n: the mean and variance
# of D and D^2 and, summed over all pairs of studies, the covariances that the shared reference
# creates. m_i and m_j (i < j) are normal, and given study i the mean of He_p(m_j) is
# (K_(i+1) / K_j)^(p/2) He_p(m_(i+1)) (Mehler), so the pairs need no double loop.
skill_moments <- function(k, h, n, u = 0, score = "crps", P = 8, nodes = c(16, 40)) {
  A <- normal_nodes(nodes[1])
  B <- normal_nodes(nodes[2])
  g <- expand.grid(m = seq_len(nodes[1]), y = seq_len(nodes[2]))
  w <- A$w[g$m] * B$w[g$y]
  y <- B$x[g$y]
  z <- A$x[g$m]
  f <- LOSS[[score]]
  own <- f(y - h, sqrt(1 + u^2))
  Hz <- hermite(z, P)
  p <- seq_len(P)
  out <- matrix(0, n, 8)
  past1 <- past2 <- numeric(P)
  for (i in seq_len(n)) {
    K <- k + i - 1
    D <- f(y - z / sqrt(K), sqrt(1 + 1 / K)) - own
    e <- c(sum(w * D), sum(w * D^2), sum(w * D^3), sum(w * D^4))
    a1 <- colSums(w * D * Hz) / factorial(p) * K^(-p / 2)
    a2 <- colSums(w * D^2 * Hz) / factorial(p) * K^(-p / 2)
    out[i, ] <- c(e, sum(a1 * past1), sum(a1 * past2), sum(a2 * past1), sum(a2 * past2))
    Hn <- hermite((sqrt(K) * z + y) / sqrt(K + 1), P)
    past1 <- past1 + colSums(w * D * Hn) * (K + 1)^(p / 2)
    past2 <- past2 + colSums(w * D^2 * Hn) * (K + 1)^(p / 2)
  }
  out
}

# Moments of the gain of a new over an old number, D = loss(y - old) - loss(y - new). The studies
# are independent here. `sd`: SDs of the studies (more than one value: studies differ in size).
gain_moments <- function(old, new, n, score = "crps", sd = 1) {
  B <- normal_nodes(60)
  f <- LOSS[[score]]
  e <- rowMeans(vapply(sd, function(s) {
    D <- f(s * B$x - old, s) - f(s * B$x - new, s)
    c(sum(B$w * D), sum(B$w * D^2), sum(B$w * D^3), sum(B$w * D^4))
  }, numeric(4)))
  cbind(matrix(e, n, 4, byrow = TRUE), 0, 0, 0, 0)
}

# ---------------------------------------------------------------- 3. power of the t test

# Power for 1 .. nrow(x) later studies in each of R relations; all studies come from different
# sources, so the clustered SE is the ordinary one, with N - 1 degrees of freedom, N = R n.
# The claim is side * mean - t * se > 0. Its mean and variance are taken with se linear in the
# squares of the scores (exact variances and covariances); then a normal approximation. It is made for a
# power near .80. Far below that it can be poor: for a right number in one relation it gives .14 where the
# simulation of part "one" gives .05. Do not use it there.
t_power <- function(x, side, R = 1) {
  n <- seq_len(nrow(x))
  N <- R * n
  m <- cumsum(x[, 1]) / n
  var1 <- cumsum(x[, 2] - x[, 1]^2 + 2 * x[, 5])
  var2 <- cumsum(x[, 4] - x[, 2]^2 + 2 * x[, 8])
  cov12 <- cumsum(x[, 3] - x[, 1] * x[, 2] + x[, 6] + x[, 7])
  s2 <- pmax(R * cumsum(x[, 2]) - R * var1 / N - N * m^2, 0) / pmax(N - 1, 1)
  se <- sqrt(s2 / N)
  t <- suppressWarnings(qt(.975, N - 1))
  b <- -t / (2 * se * N)                       # weight of the squared deviations in the claim
  a <- side - 2 * b * m
  var <- R * (a^2 * var1 + 2 * a * b * cov12 + b^2 * var2) / N^2
  power <- pnorm((side * m - t * se * (1 - 1 / (4 * pmax(N - 1, 1)))) / sqrt(var))
  data.frame(n = n, mean = m, sd = sqrt(R * var1) / N, se = se, power = power)
}

# Smallest number from which on the power stays at the goal; NA if it is not reached
smallest <- function(power, goal = GOAL) {
  low <- which(!(power >= goal))
  first <- if (length(low)) max(low) + 1L else 1L
  if (first > length(power)) NA_integer_ else as.integer(first)
}

skill_n <- function(k, h, u = 0, score = "crps", most = 1000, side = -1) {
  for (n in c(100, 300, most)) {
    found <- smallest(t_power(skill_moments(k, h, n, u, score), side)$power[-(1:2)]) + 2L
    if (!is.na(found) && found < n) return(found)
  }
  NA_integer_
}
gain_n <- function(old, new, score = "crps", most = 5000) {
  smallest(t_power(gain_moments(old, new, most, score), 1)$power[-(1:2)]) + 2L
}
# Relations needed with n later studies in each
skill_relations <- function(k, h, n, score = "crps", side = 1, most = 5000) {
  x <- skill_moments(k, h, n, 0, score)
  power <- function(R) t_power(x, side, R)$power[n]
  if (is.na(power(most)) || power(most) < GOAL) return(NA_integer_)
  R <- ceiling(uniroot(function(r) power(r) - GOAL, c(2 / n + .5, most))$root)
  as.integer(R)
}

# Right numbers, to first order in 1 / k (k earlier results, known tau, equal SEs). Study i follows
# K_i = k + i - 1 results with mean m_i. Its skill is about
#   D_i = -(2 pnorm(y_i) - 1) m_i + dnorm(y_i) m_i^2 + (2 dnorm(y_i) - 1 / sqrt(pi)) / (2 K_i),
# with mean 1 / (2 sqrt(pi) K_i) and variance 1 / (3 K_i). For i < j the skills share earlier results:
#   cov(D_i, D_j) = cov(D_i, m_j^2) / (2 sqrt(pi)) = 1 / (2 pi K_j^2) - 1 / (pi K_j^2) = -1 / (2 pi K_j^2).
# The sums over the n later studies, with x = n / k and L = log(1 + x), are returned. var_in_test is the
# sum of the variances alone. The SE clustered by source estimates that sum, not var.
first_order <- function(k, n) {
  x <- n / k
  L <- log(1 + x)
  var <- L / 3 - (L - x / (1 + x)) / pi
  relations <- 4 * pi / L * (1.96 / sqrt(3) + .84 * sqrt(var / L))^2
  data.frame(mean = L / (2 * sqrt(pi)), var = var, var_in_test = L / 3, relations = relations)
}

# Pooled test. R = 1: t test of the errors. R > 1: joint F test, one mean error per relation.
# Exact for equal SEs, whatever tau is and whether it is known or not. Claims in both directions count;
# both = FALSE (one relation): only claims in the right direction.
pooled_power <- function(h, n, R = 1, both = TRUE) {
  if (!both) return(1 - pt(qt(.975, n - 1), n - 1, ncp = sqrt(n) * h))
  df2 <- R * (n - 1)
  1 - pf(qf(.95, R, df2), R, df2, ncp = R * n * h^2)
}
pooled_n <- function(h, R = 1, both = TRUE) smallest(c(0, pooled_power(h, 2:5000, R, both)))

# Stated spread. q = stated SD / true SD of one result, mean right. Exact. Claims in both directions count;
# both = FALSE: only "too small" if q < 1 and only "too large" if q > 1.
z2_power <- function(q, n, both = TRUE) {
  too_large <- pchisq(q^2 * qchisq(.025, n), n)
  too_small <- pchisq(q^2 * qchisq(.975, n), n, lower.tail = FALSE)
  if (both) too_large + too_small else if (q < 1) too_small else too_large
}
# Exact two-sided binomial test of the share inside the 95% intervals (each tail at most .025)
hits_power <- function(q, n, both = TRUE) {
  inside <- 2 * pnorm(qnorm(.975) * q) - 1
  low <- qbinom(.025, n, .95) - 1
  high <- qbinom(.025, n, .95, lower.tail = FALSE) + 1
  too_small <- pbinom(low, n, inside)
  too_large <- pbinom(high - 1, n, inside, lower.tail = FALSE)
  if (both) too_small + too_large else if (q < 1) too_small else too_large
}

# ---------------------------------------------------------------- 4. simulated programs

# B programs of one relation: k earlier and n later studies, true mean 0, one study a year
draw <- function(B, k, n, tau, se) {
  size <- B * (k + n)
  s <- matrix(if (length(se) == 1) se else runif(size, se[1], se[2]), B, k + n)
  list(y = matrix(rnorm(size), B) * sqrt(s^2 + tau^2), s = s, k = k, n = n)
}
# DerSimonian-Laird tau^2 of each program, from all its rows, as in qtp()
default_tau2 <- function(d) {
  w <- 1 / d$s^2
  W <- rowSums(w)
  m <- rowSums(w * d$y) / W
  Q <- rowSums(w * (d$y - m)^2)
  pmax(0, (Q - (ncol(w) - 1)) / (W - rowSums(w^2) / W))
}
# Loss of the running mean in each later study (programs x studies)
reference_loss <- function(d, tau2, score = "crps") {
  v <- d$s^2 + tau2
  w <- 1 / v
  W <- rowSums(w[, seq_len(d$k), drop = FALSE])
  S <- rowSums((w * d$y)[, seq_len(d$k), drop = FALSE])
  out <- matrix(0, nrow(v), d$n)
  for (i in seq_len(d$n)) {
    j <- d$k + i
    out[, i] <- LOSS[[score]](d$y[, j] - S / W, sqrt(v[, j] + 1 / W))
    W <- W + w[, j]
    S <- S + w[, j] * d$y[, j]
  }
  out
}
# Loss of the number `delta` in each later study
own_loss <- function(d, tau2, delta, score = "crps") {
  j <- d$k + seq_len(d$n)
  LOSS[[score]](d$y[, j, drop = FALSE] - delta, sqrt(d$s^2 + tau2)[, j, drop = FALSE])
}
# Mean score and its SE in each program (each row from its own source)
mean_se <- function(sum1, sum2, N) {
  m <- sum1 / N
  list(mean = m, se = sqrt(pmax(sum2 / N - m^2, 0) / (N - 1)), t = qt(.975, N - 1))
}
claims <- function(x, side) mean(side * x$mean > x$t * x$se)
row_test <- function(D) mean_se(rowSums(D), rowSums(D^2), ncol(D))

# ---------------------------------------------------------------- 5. part "tables"

show_n <- function(n, most) ifelse(is.na(n), paste0(">", most), as.character(n))
# One line of planning.csv. All errors and SDs are in units of the SD of one result.
line <- function(question, score, h, n, new = NA, stated = 0, ratio = NA, earlier = NA, relations = 1L,
                 most = 5000, error = NA, tau = NA) {
  data.frame(question = question, score = score, error_in_sd = h, new_error_in_sd = new, stated_sd_in_sd = stated,
             stated_over_true_spread = ratio, earlier = earlier, relations = relations, later_per_relation = n,
             searched_up_to = most, power = GOAL, error_r = error, tau_r = tau, se_r = if (is.na(tau)) NA else SE)
}

# Table 1: one relation
table_one <- function() {
  g <- expand.grid(error = c(.05, .10, .15), tau = c(.05, .10, .15, .30))
  g$h <- g$error / sqrt(SE^2 + g$tau^2)
  lines <- list()
  for (i in seq_len(nrow(g))) {
    h <- g$h[i]
    add <- function(...) lines[[length(lines) + 1L]] <<- line(..., h = h, error = g$error[i], tau = g$tau[i])
    g$off[i] <- pooled_n(h)
    add("number is off", "t test of the errors", n = g$off[i])
    for (s in c("crps", "log")) {
      half <- gain_n(h, h / 2, s)
      right <- gain_n(h, 0, s)
      worse <- c(skill_n(5, h, score = s), skill_n(20, h, score = s))
      g[i, paste0(c("half_", "right_", "worse5_", "worse20_"), s)] <- c(half, right, worse)
      add("new number halves the error", s, n = half, new = h / 2)
      add("new number is right", s, n = right, new = 0)
      add("worse than the running mean", s, n = worse[1], earlier = 5, most = 1000)
      add("worse than the running mean", s, n = worse[2], earlier = 20, most = 1000)
    }
    g$honest[i] <- skill_n(5, h, u = h)
    add("worse than the running mean", "crps", n = g$honest[i], stated = h, earlier = 5, most = 1000)
  }
  title("Table 1. Later studies of one relation for a power of .80")
  say("r: Fisher z, SE .10 (about 100 participants). d: the same numbers for doubled values (SE .20).")
  print(data.frame(tau_r = g$tau, tau_d = 2 * g$tau, error_r = g$error, error_d = 2 * g$error,
                   error_in_sd = round(g$h, 2), number_is_off = g$off, new_halves_error = g$half_crps,
                   new_is_right = g$right_crps, worse_than_mean_5 = show_n(g$worse5_crps, 1000),
                   worse_than_mean_20 = show_n(g$worse20_crps, 1000)), row.names = FALSE)
  say("\nThe same with the log score, and with the CRPS when the stated SD of the number is as large as its error:")
  print(data.frame(tau_r = g$tau, error_r = g$error, halves_log = g$half_log, right_log = g$right_log,
                   worse5_log = show_n(g$worse5_log, 1000), worse20_log = show_n(g$worse20_log, 1000),
                   worse5_stated_sd = show_n(g$honest, 1000)), row.names = FALSE)
  rule <- function(distance) ceiling(7.85 / distance^2 + 2)
  cat("\nRule 7.85 / distance^2 + 2 against the table: smallest and largest ratio of table to rule\n")
  ratio <- list(number_is_off = g$off / rule(g$h), new_halves_error = g$half_crps / rule(.75 * g$h),
                new_is_right = g$right_crps / rule(g$h / 2), worse_5 = g$worse5_crps / rule(g$h / 2),
                worse_20 = g$worse20_crps / rule(g$h / 2))
  print(round(vapply(ratio, range, c(0, 0), na.rm = TRUE), 2))
  one_side <- vapply(g$h, pooled_n, 0L, both = FALSE)
  say("number_is_off counts claims in both directions. With the right direction only, %d of its 12 entries change.",
      sum(one_side != g$off))
  do.call(rbind, lines)
}

# Table 2: right numbers in several relations
table_two <- function() {
  g <- expand.grid(later = c(5, 10, 20, 40), earlier = c(2, 5, 10, 20), h = c(0, .2))
  g$R <- mapply(function(k, n, h) skill_relations(k, h, n), g$earlier, g$later, g$h)
  title("Table 2. Relations needed to show that numbers beat the running mean (power .80)")
  for (h in c(0, .2)) {
    x <- g[g$h == h, ]
    say("Error of the numbers: %.1f SD of one result. Columns: later studies per relation.", h)
    print(tapply(x$R, x[c("earlier", "later")], function(R) show_n(R, 5000)), quote = FALSE)
  }
  x <- g[g$h == 0, ]
  rule <- 30 / log(1 + x$later / x$earlier)
  say("Rule 30 / log(1 + later / earlier) for right numbers: table / rule from %.2f to %.2f", min(x$R / rule),
      max(x$R / rule))
  formula <- first_order(x$earlier, x$later)$relations
  say("First-order formula (see first_order) for right numbers: largest difference from the table %.2f relations",
      max(abs(formula - x$R)))
  show_variance()
  line("better than the running mean", "crps", g$h, g$later, earlier = g$earlier, relations = g$R)
}

# Variance of the total skill of one relation with a right number: quadrature against the formula
show_variance <- function() {
  g <- data.frame(earlier = rep(c(5, 100), each = 3), later = c(10, 100, 2000, 100, 400, 800))
  exact <- mapply(function(k, n) (n * t_power(skill_moments(k, 0, n), 1)$sd[n])^2, g$earlier, g$later)
  f <- first_order(g$earlier, g$later)
  cat("Variance of the total skill of one relation, right number:\n")
  print(data.frame(g, quadrature = round(exact, 3), formula = round(f$var, 3),
                   sum_of_single_variances = round(f$var_in_test, 3)), row.names = FALSE)
}

# Table 3: several numbers that are off by the same amount in an unknown direction
table_three <- function() {
  g <- expand.grid(relations = c(1, 6, 12, 35), h = c(.9, .7, .5, .35, .25))
  g$n <- mapply(pooled_n, g$h, g$relations)
  title("Table 3. Later studies per relation that show that numbers are off (joint F test, power .80)")
  print(tapply(g$n, g[c("h", "relations")], sum))
  line("numbers are off", "joint F test", g$h, g$n, relations = g$relations)
}

# Table 4: the mean is right, the stated spread is wrong
table_four <- function() {
  g <- data.frame(tau = c(.05, .10, .15, .30), factor = rep(c(0, .5, 2), each = 4))
  g$stated <- g$tau * g$factor
  g$ratio <- sqrt((SE^2 + g$stated^2) / (SE^2 + g$tau^2))
  need <- function(f, both = TRUE) vapply(g$ratio, function(q) smallest(c(0, 0, f(q, 3:3000, both))), 0L)
  g$z2 <- need(z2_power)
  g$hits <- need(hits_power)
  title("Table 4. Later studies that show a wrong stated spread (mean right, power .80)")
  print(data.frame(tau_r = g$tau, stated_tau_r = g$stated, stated_over_true_sd = round(g$ratio, 2), by_z2 = g$z2,
                   by_95_hits = show_n(g$hits, 3000)), row.names = FALSE)
  changed <- sum(need(z2_power, FALSE) != g$z2) + sum(need(hits_power, FALSE) != g$hits)
  say("Both directions count. With the right direction only, %d of the 24 entries change.", changed)
  both <- list(`mean z^2` = g$z2, `95% hits` = g$hits)
  do.call(rbind, lapply(names(both), function(s)
    do.call(rbind, lapply(seq_len(nrow(g)), function(i)
      line("stated spread is wrong", s, 0, both[[s]][i], ratio = g$ratio[i], most = 3000, error = 0, tau = g$tau[i])))))
}

# Table 5: wrong numbers against the running mean, several relations
table_five <- function() {
  g <- expand.grid(later = c(5, 10, 20), earlier = c(5, 20), h = c(.9, .7, .5, .35))
  g$R <- mapply(function(k, n, h) skill_relations(k, h, n, side = -1, most = 1000), g$earlier, g$later, g$h)
  title("Table 5. Relations needed to show that numbers forecast worse than the running mean (power .80)")
  for (k in c(5, 20)) {
    x <- g[g$earlier == k, ]
    say("%d earlier studies per relation. Rows: error in SDs of one result. Columns: later studies per relation.", k)
    print(tapply(x$R, x[c("h", "later")], function(R) show_n(R, 1000)), quote = FALSE)
  }
  line("worse than the running mean", "crps", g$h, g$later, earlier = g$earlier, relations = g$R, most = 1000)
}

part_tables <- function() {
  all <- rbind(table_one(), table_two(), table_three(), table_four(), table_five())
  write.csv(all, FILE, row.names = FALSE, na = "")
  say("\nplanning.csv written: %d lines", nrow(all))
}

# ---------------------------------------------------------------- 6. parts "equal" and "unequal"

# Error at which the calculation promises a power of .80 with n later studies
error_for <- function(test, n, k = NA) {
  power <- switch(test,
    worse = function(h) t_power(skill_moments(k, h, n), -1)$power[n],
    half = function(h) t_power(gain_moments(h, h / 2, n), 1)$power[n],
    off = function(h) pooled_power(h, n))
  uniroot(function(h) power(h) - GOAL, c(.02, 8), tol = 1e-6)$root
}
# Error at which the expected skill over n later studies is 0
error_even <- function(k, n) {
  uniroot(function(h) mean(skill_moments(k, h, n)[, 1]), c(0, 5), tol = 1e-8)$root
}
either <- function(x) claims(x, -1) + claims(x, 1)    # claims in both directions

# Rates of all tests in one cell. known: with the true tau; default: with the tau of qtp()
simulate_cell <- function(aim, tau, se) {
  n <- aim$n
  sd <- sqrt((if (length(se) == 1) se^2 else mean(se)^2 + diff(se)^2 / 12) + tau^2)  # mean variance
  out <- list()
  for (k in c(5, 20)) {
    d <- draw(PROGRAMS, k, n, tau, se)
    for (version in c("known", "default")) {
      tau2 <- if (version == "known") rep(tau^2, PROGRAMS) else default_tau2(d)
      reference <- reference_loss(d, tau2)
      x <- row_test(reference - own_loss(d, tau2, aim[[paste0("worse", k)]] * sd))
      out[[paste("worse", k, version)]] <- claims(x, -1)
      x <- row_test(reference - own_loss(d, tau2, aim[[paste0("even", k)]] * sd))
      out[[paste("even", k, version)]] <- either(x)
      if (k == 20) next
      old <- own_loss(d, tau2, aim$half * sd)
      out[[paste("half", version)]] <- claims(row_test(old - own_loss(d, tau2, aim$half * sd / 2)), 1)
      out[[paste("lateral", version)]] <- either(row_test(old - own_loss(d, tau2, -aim$half * sd)))
    }
    if (k == 5) out$off <- either(row_test(d$y[, k + seq_len(n)] - aim$off * sd))
  }
  data.frame(n = n, tau = tau, test = names(out), rate = unlist(out))
}

part_one_relation <- function(se) {
  n <- c(5, 10, 20, 40, 80)
  over <- function(f) vapply(n, f, 0)
  aim <- data.frame(n = n, off = over(function(m) error_for("off", m)), half = over(function(m) error_for("half", m)),
                    worse5 = over(function(m) error_for("worse", m, 5)),
                    worse20 = over(function(m) error_for("worse", m, 20)),
                    even5 = over(function(m) error_even(5, m)), even20 = over(function(m) error_even(20, m)))
  title(paste("Check 1. One relation, SEs", if (length(se) == 1) "all .10" else "uniform from .05 to .15"))
  say("Share of %d programs with a claim. off, half, worse: the calculation promises .80.", PROGRAMS)
  say("lateral, even: nothing is to be found (.05). Monte Carlo SE at most %.3f.", sqrt(.25 / PROGRAMS))
  cat("Errors, in SDs of one result, for a calculated power of .80 (even5, even20: for an expected skill of 0):\n")
  print(round(aim, 2), row.names = FALSE)
  set.seed(20261223 + length(se))
  cells <- expand.grid(i = seq_along(n), tau = c(.05, .10, .30))
  x <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) simulate_cell(aim[cells$i[j], ], cells$tau[j], se)))
  versions <- c("known", "default")
  x$test <- factor(x$test, c("off", paste("half", versions), paste("worse 5", versions), paste("worse 20", versions),
                             paste("lateral", versions), paste("even 5", versions), paste("even 20", versions)))
  span <- function(r) sprintf("%.3f-%.3f", min(r), max(r))
  cat("\nSmallest and largest rate over tau = .05, .10 and .30, by number of later studies:\n")
  print(tapply(x$rate, x[c("test", "n")], span), quote = FALSE)
}

# ---------------------------------------------------------------- 7. parts "one" and "right"

# One relation with a right number and 5 earlier studies: power of the skill test, simulated. The mean, the
# SD and the SE used by the test are those of the total skill of the relation, in SDs of one result.
one_right <- function(n, B, tau = .10, k = 5, chunk = 1000) {
  sums <- lapply(seq_len(ceiling(B / chunk)), function(b) {
    d <- draw(chunk, k, n, tau, SE)
    own <- lapply(list(known = rep(tau^2, chunk), default = default_tau2(d)), function(tau2)
      reference_loss(d, tau2) - own_loss(d, tau2, 0))
    vapply(own, function(D) c(rowSums(D), rowSums(D^2)), numeric(2 * chunk))
  })
  test <- function(version) {
    x <- do.call(rbind, lapply(sums, function(s) matrix(s[, version], ncol = 2)))
    list(total = x[, 1], test = mean_se(x[, 1], x[, 2], n))
  }
  known <- test("known")
  unit <- sqrt(SE^2 + tau^2)
  calculated <- t_power(skill_moments(k, 0, n), 1)[n, ]
  data.frame(later = n, programs = length(known$total), known_tau = claims(known$test, 1),
             default_tau = claims(test("default")$test, 1), normal_approximation = calculated$power,
             mean = mean(known$total) / unit, sd = sd(known$total) / unit,
             se_in_test = n * sqrt(mean(known$test$se^2)) / unit, sd_calculated = n * calculated$sd,
             se_calculated = n * calculated$se, se_over_sd = calculated$se / calculated$sd)
}
part_one <- function() {
  set.seed(20261228)
  x <- rbind(one_right(10, 10 * PROGRAMS), one_right(100, 10 * PROGRAMS), one_right(2000, 5 * PROGRAMS))
  title("Check 2. One relation, right number, 5 earlier studies: power to show that it beats the running mean")
  mc <- sqrt(x$known_tau * (1 - x$known_tau) / x$programs)
  say("Simulated, SE .10, tau .10. Monte Carlo SE of the power %.3f, %.3f and %.3f.", mc[1], mc[2], mc[3])
  say("mean, sd: of the total skill, in SDs of one result. se_in_test: its SE as the t test takes it.")
  say("se_over_sd: from the two calculated columns (quadrature), which have no Monte Carlo error.")
  print(data.frame(x[1:2], round(x[-(1:2)], 3)), row.names = FALSE)
}

part_right <- function() {
  B <- ceiling(PROGRAMS / 2)
  rate <- function(g, tau, default) {
    k <- g$earlier
    n <- g$later_per_relation
    total <- matrix(0, B, 2)
    for (r in seq_len(g$relations)) {
      d <- draw(B, k, n, tau, SE)
      tau2 <- if (default) default_tau2(d) else rep(tau^2, B)
      D <- reference_loss(d, tau2) - own_loss(d, tau2, g$error_in_sd * sqrt(SE^2 + tau^2))
      total <- total + cbind(rowSums(D), rowSums(D^2))
    }
    side <- if (g$question == "better than the running mean") 1 else -1
    claims(mean_se(total[, 1], total[, 2], g$relations * n), side)
  }
  csv <- read.csv(FILE)
  better <- csv$question == "better than the running mean" & csv$error_in_sd == 0
  worse <- csv$question == "worse than the running mean" & csv$error_in_sd == .7 & is.na(csv$tau_r)
  small <- csv$question == "better than the running mean" & csv$error_in_sd == .2
  design <- paste(csv$earlier, csv$later_per_relation)
  main <- (better | worse) & design %in% c("5 5", "5 10", "5 20", "20 10")
  more <- (small & design == "5 10") | (better & design == "2 5")
  csv <- rbind(csv[main, ], csv[more, ])
  set.seed(20261225)
  x <- do.call(rbind, lapply(seq_len(nrow(csv)), function(i) {
    by_tau <- vapply(c(.05, .10, .30), function(tau) rate(csv[i, ], tau, TRUE), 0)
    data.frame(claim = sub(" than.*", "", csv$question[i]), error_in_sd = csv$error_in_sd[i], earlier = csv$earlier[i],
               later = csv$later_per_relation[i], relations = csv$relations[i], known_tau = rate(csv[i, ], .10, FALSE),
               default_tau.05 = by_tau[1], default_tau.10 = by_tau[2], default_tau.30 = by_tau[3])
  }))
  title("Check 3. Several relations against the running mean: power where the calculation promises .80")
  say("%d programs per cell, SE .10. Monte Carlo SE about .009.", B)
  print(data.frame(x[1:5], round(x[-(1:5)], 3)), row.names = FALSE)
}

# ---------------------------------------------------------------- 8. part "package"

as_sheet <- function(d, i, delta) {
  N <- d$k + d$n
  data.frame(source_id = paste0("s", seq_len(N)), relation = "r", year = 2000 + seq_len(N), estimate = d$y[i, ],
             se = d$s[i, ], delta = delta, delta_se = 0, anchor_type = "theory_derived", anchor_id = "external",
             anchor_year = 2001 + d$k)
}
check_package <- function() {
  largest <- off <- 0
  set.seed(20261226)
  for (g in list(c(5, 12), c(20, 30))) {
    d <- draw(3, g[1], g[2], .10, c(.05, .15))
    tau2 <- default_tau2(d)
    skill <- row_test(reference_loss(d, tau2) - own_loss(d, tau2, .10))
    gain <- row_test(own_loss(d, tau2, .10) - own_loss(d, tau2, .05))
    for (i in 1:3) {
      fit <- suppressWarnings(qtp(as_sheet(d, i, .10), commitment = "provided"))
      s <- summary(fit)
      r <- fit$rows[fit$rows$included, ]
      x <- summary(qtp_compare(r$estimate, r$se, predecessor = .10, revised = .05, tau = r$tau, cluster = r$source_id))
      x <- x[x$measure == "crps_gain", ]
      ours <- c(skill$mean[i], skill$se[i], gain$mean[i], gain$se[i])
      largest <- max(largest, abs(ours - c(s$skill_crps, s$skill_crps_se, x$mean, x$se)))
      dep <- qtp_check(fit, checks = "dependence", B = 0)$dependence
      off <- max(off, abs(dep$p_cr2[dep$score == "z"] - t.test(r$z)$p.value))
    }
  }
  title("Check 4. The simulated scores against qtp() and qtp_compare()")
  say("6 programs, means and SEs: largest difference %.1e", largest)
  say("p-value of the mean z, qtp_check(fit)$dependence against t.test(): largest difference %.1e", off)
  stopifnot(largest < 1e-10, off < 1e-10)
}

# The test of the stated spread in README.md: tau is the stated one, the number itself is right
spread_test <- function(data, tau) {
  s <- summary(suppressWarnings(qtp(data, commitment = "provided", tau = tau)))
  p <- pchisq(s$accuracy_n * s$mean_z2, s$accuracy_n)
  2 * min(p, 1 - p)
}
check_spread <- function(n = 31, tau = .10) {
  set.seed(20261229)
  ours <- function(d) {
    z2 <- (d$y[, d$k + seq_len(n)] / d$s[, d$k + seq_len(n)])^2          # stated tau 0
    p <- pchisq(rowSums(z2), n)
    2 * pmin(p, 1 - p)
  }
  few <- draw(6, 5, n, tau, SE)
  package <- vapply(1:6, function(i) spread_test(as_sheet(few, i, 0), tau = 0), 0)
  largest <- max(abs(package - ours(few)))
  power <- mean(ours(draw(10 * PROGRAMS, 5, n, tau, SE)) < .05)
  title("Check 5. The test of the stated spread")
  say("p-values from summary() of qtp() with the stated tau, 6 programs: largest difference %.1e", largest)
  say("Stated tau 0, true tau %.2f, %d later studies, %d programs: power %.3f, calculated %.3f", tau, n, 10L * PROGRAMS,
      power, z2_power(SE / sqrt(SE^2 + tau^2), n))
  stopifnot(largest < 1e-10)
}

# The example of README.md
one_run <- function(later, error, earlier = 5, se = .10, tau = .10) {
  d <- qtp_simulate(years = seq_len(earlier + later), delta = .30, se = se, tau = tau)
  d$delta <- .30 + error           # the number under test; the true mean stays at .30
  d$anchor_year <- earlier + 1     # it was stated after the earlier studies
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  s <- summary(fit)
  r <- fit$rows[fit$rows$included, ]
  gain <- summary(qtp_compare(r$estimate, r$se, predecessor = .30 + error, revised = .30 + error / 2, tau = r$tau))
  gain <- gain[gain$measure == "crps_gain", ]
  t <- qt(.975, later - 1)
  c(number_is_off = t.test(r$signed_error)$p.value < .05,
    new_number_is_better = gain$mean - t * gain$se > 0,
    worse_than_running_mean = s$skill_crps + t * s$skill_crps_se < 0)
}
example <- function() {
  title("Example. The power of one design with functions that the package has")
  set.seed(1)
  began <- proc.time()
  power <- rowMeans(replicate(400, one_run(later = 40, error = .10)))
  used <- sum((proc.time() - began)[1:2])
  say("400 programs, 40 later studies, 5 earlier, error .10, SE .10, tau .10 (Monte Carlo SE at most .025):")
  print(round(power, 3))
  h <- .10 / sqrt(.02)
  say("calculated: %.3f, %.3f, %.3f. Processor time %.0f s", pooled_power(h, 40),
      t_power(gain_moments(h, h / 2, 40), 1)$power[40], t_power(skill_moments(5, h, 40), -1)$power[40], used)
  B <- 10 * PROGRAMS
  d <- draw(B, 5, 40, .10, SE)
  tau2 <- rep(.10^2, B)
  old <- own_loss(d, tau2, .10)
  say("The same design with %d programs and the true tau: %.3f, %.3f, %.3f", as.integer(B),
      either(row_test(d$y[, 5 + 1:40] - .10)), claims(row_test(old - own_loss(d, tau2, .05)), 1),
      claims(row_test(reference_loss(d, tau2) - old), -1))

  need <- function(distance) {
    n <- power.t.test(delta = distance, sd = sqrt(.10^2 + .10^2), power = .80, type = "one.sample")$n
    ceiling(n)
  }
  say("Base R, power.t.test(): %d studies for an error of .05, %d for the change .05 -> .025 (log score),",
      as.integer(need(.05)), as.integer(need((.05 + .025) / 2)))
  say("%d for .05 -> 0 (log score). Table 1: %d, %d, %d", as.integer(need(.025)), pooled_n(.05 / sqrt(.02)),
      gain_n(.05 / sqrt(.02), .025 / sqrt(.02), "log"), gain_n(.05 / sqrt(.02), 0, "log"))
}

# ---------------------------------------------------------------- 9. part "compare": stored results

distinct <- function(overlap, reviews) 10 + (10 - round(overlap * 10)) * (reviews - 1)
compare_sim2 <- function() {
  folder <- "studies/sim2-validation/results"
  sd <- sqrt(.10^2 + 1 / (60:400 - 3))
  gains <- lapply(c(crps = "crps", log = "log"), function(s) gain_moments(.10, .06, 120, s, sd))
  x <- read.csv(file.path(folder, "reviews/tables/rv2c-rejection-by-cell.csv"))
  x <- x[x$revision == "improving" & x$test %in% c("crps_gain_p", "log_gain_p"), ]
  x$score <- sub("_gain_p", "", x$test)
  x$studies <- distinct(x$overlap, x$mas)
  one <- aggregate(cbind(hits = rate * tests, tests) ~ studies + score, x, sum)
  stored <- one$hits / one$tests
  calculated <- mapply(function(n, s) t_power(gains[[s]], 1)$power[n], one$studies, one$score)
  title("Comparison with sim2-validation, study 2c (error .10 -> .06, tau .10, N 60 to 400)")
  say("One relation at a time (reviews arm, qtp_progress()). studies: distinct later samples.")
  print(data.frame(one[c("studies", "score", "tests")], stored = round(stored, 3), calculated = round(calculated, 3),
                   mc_se = round(sqrt(stored * (1 - stored) / one$tests), 4)), row.names = FALSE)

  x <- read.csv(file.path(folder, "full/tables/2c-rejection.csv"))
  x <- x[x$revision == "improving" & x$level == "study" & x$cluster == "relation", ]
  x$studies <- distinct(x$overlap, x$mas)
  say("\nAll relations of a program, clustered by relation (study rows), 27 cells each:")
  for (s in c(crps = "crps_gain", log = "log_score_gain")) {
    y <- x[x$gain == s, ]
    e <- gains[[if (s == "crps_gain") "crps" else "log"]][1, ]
    ncp <- sqrt(y$relations * y$studies) * e[1] / sqrt(e[2] - e[1]^2)
    calculated <- pt(qt(.975, y$relations - 1), y$relations - 1, ncp = ncp, lower.tail = FALSE)
    d <- y$reject_t - calculated
    i <- which.min(y$reject_t)
    say("%-14s stored - calculated: mean %.3f, %.3f to %.3f. Lowest stored power %.3f (%d relations, %d studies): %.3f",
        s, mean(d), min(d), max(d), y$reject_t[i], y$relations[i], as.integer(y$studies[i]), calculated[i])
    for (R in c(4, 8, 16)) say("    %2d relations: %.3f to %.3f", R, min(d[y$relations == R]), max(d[y$relations == R]))
  }
  say("\nThe lowest cell simulated here (4 relations of 14 studies, %d programs), by the tau used:", PROGRAMS)
  print(round(few_relations(PROGRAMS), 3))
}

# Power of the gain test clustered by relation, for 4 relations of 14 studies as in study 2c.
# The tau of the scores is the true one or, as in study 2c, estimated in each relation.
few_relations <- function(B, R = 4, n = 14) {
  set.seed(20261227)
  size <- B * R * n
  s <- matrix(1 / sqrt(sample(60:400, size, TRUE) - 3), B * R, n)
  d <- list(y = matrix(rnorm(size), B * R) * sqrt(s^2 + .10^2), s = s, k = 0, n = n)
  power <- function(tau2, score) {
    D <- own_loss(d, tau2, .10, score) - own_loss(d, tau2, .06, score)
    claims(row_test(matrix(rowMeans(D), B, R)), 1)
  }
  tau2 <- list(true = rep(.10^2, B * R), estimated = default_tau2(d))
  sapply(tau2, function(x) c(crps = power(x, "crps"), log = power(x, "log")))
}

# Change test of sim12 with a known tau. raised: with the tau that the estimate aims at, which
# contains the change itself when the members of the reviews are in the data
change_power <- function(n, tau, members, raised = FALSE) {
  v <- .05^2 + tau^2
  if (members == "none") {
    change <- c(.2, 0)
    var <- v * c(1 / 10 + 1 / 20, 1 / 20 + 1 / 30)
  } else {
    before <- n - max(2, round(n / 3))
    top <- ceiling(before * (1:3) / 3)
    change <- diff(.3 - .2 * top[1] / top)
    if (raised) v <- v + .2^2 * top[1] * (n - top[1]) / (n * (n - 1))
    var <- v * (1 / top[1:2] - 1 / top[2:3])
  }
  z <- change / sqrt(var)
  mean(pnorm(z - qnorm(.975)) + pnorm(-z - qnorm(.975)))
}
compare_sim12 <- function() {
  x <- read.csv("studies/sim12-few-samples/report/rates.csv")
  x <- x[x$arm == "change" & x$test == "change", ]
  y <- x[x$version == "known", c("members", "tau", "n")]
  y$calculated <- mapply(change_power, y$n, y$tau, y$members)
  y$calculated_raised_tau <- mapply(change_power, y$n, y$tau, y$members, TRUE)
  y$stored_known <- x$rate[x$version == "known"]
  y$stored_estimated <- x$rate[x$version == "estimated"]
  title("Comparison with sim12: change test of successive reviews (the mean goes from .10 to .30)")
  say("Mean rate of two pairs of reviews. known: the estimated tau taken as known; estimated: the test of 1.0.0")
  y[-(1:3)] <- round(y[-(1:3)], 3)
  print(y[order(y$members, y$tau, y$n), ], row.names = FALSE)
}

# ---------------------------------------------------------------- 10. part "compare": typical values

typical <- function() {
  five <- function(x) paste(sprintf("%.3f", quantile(x, c(.25, .5, .75))), collapse = " / ")
  get <- function(f) system.file("extdata", f, package = "qtpR")
  title("Typical SEs, tau and errors in the bundled data")
  x <- read.csv(get("tpb-ib-samples.csv"))
  say("Primary samples, intention-behavior: %d, SE quartiles %s, median N %.0f, tau %.3f", nrow(x), five(x$se),
      median(x$N), qtp_tau(x$estimate, x$se))
  x <- read.csv(get("itt-samples.csv"))
  say("Primary samples, threat-attitude: %d, SE quartiles %s, tau %s", nrow(x), five(x$se),
      paste(sprintf("%.3f", qtp_tau(x$estimate, x$se, x$relation)), collapse = " and "))
  fit <- suppressWarnings(qtp(qtp_read(get("tpb.csv")), commitment = "provided"))
  r <- fit$rows[fit$rows$included & !is.na(fit$rows$crps), ]
  often <- names(which(table(r$relation) >= 10))
  say("Rows of tpb.csv, averages from meta-analyses, r scale: %d scored in %d relations, SE quartiles %s", nrow(r),
      length(unique(r$relation)), five(r$se))
  say("  %d relations with 10 or more scored rows: tau quartiles %s", length(often),
      five(tapply(r$tau, r$relation, mean)[often]))
  say("  their mean errors without sign, quartiles %s", five(abs(tapply(r$signed_error, r$relation, mean)[often])))
  rule <- function(se, tau) ceiling(7.85 * (se^2 + tau^2) / .05^2 + 2)
  say("  rule 7.85 (SD / error)^2 + 2 for an error of .05: %.0f later rows of this kind (SE .028, tau .129),",
      rule(.028, .129))
  say("  %.0f single studies with SE .10 and tau .15", rule(.10, .15))
  dep <- qtp_check(fit, B = 20, seed = 1)$dependence
  deff <- function(s) dep$deff[dep$score == s]
  say("  design effect of sources that report several relations: CRPS skill %.2f, z %.2f (%d sources)",
      deff("skill_crps"), deff("z"), dep$clusters[dep$score == "z"])
}

part_package <- function() {
  check_package()
  check_spread()
  example()
}
part_compare <- function() {
  compare_sim2()
  compare_sim12()
  typical()
}

# ---------------------------------------------------------------- run

for (part in PARTS) switch(part, tables = part_tables(), equal = part_one_relation(SE),
                           unequal = part_one_relation(c(.05, .15)), one = part_one(), right = part_right(),
                           package = part_package(), compare = part_compare(), stop("unknown part: ", part))
say("\nPart(s) %s: elapsed %.0f s, processor %.0f s", paste(PARTS, collapse = ", "),
    proc.time()[["elapsed"]] - started, sum(proc.time()[1:2]))
