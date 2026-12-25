# sim17-distributions: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim17-distributions/run.R OUT
# SIM17_WORKERS = number of worker processes (4 when it is not set).
# SIM17_TRY = blocks per cell (2 or more), for a test of the code with other programs and fewer cells.
# Writes to OUT: exact.csv (part A), scores.csv, tests.csv, blame.csv and references.csv (part B), checks.csv (part C),
# forecasts.csv (part D), progress.csv (part E), guide.csv (part F), gate2.csv, times.csv and verdict.txt. Finished
# tasks are kept in OUT/blocks, so a stopped run goes on where it was, but only with the same code and the same R.
dest <- commandArgs(TRUE)[1L]
stopifnot(!is.na(dest))
dir.create(file.path(dest, "blocks"), showWarnings = FALSE, recursive = TRUE)
cores <- as.integer(Sys.getenv("SIM17_WORKERS", "4"))
TRY <- as.integer(Sys.getenv("SIM17_TRY", "0"))
stopifnot(cores >= 1L, TRY != 1L)
START <- if (TRY) 18e8 else 17e8                    # seeds: START + 1e5 * cell + block, and an offset for each part
BLOCKS <- if (TRY) TRY else 100L                    # blocks per cell in part B
SIZE <- 100L                                        # programs per block; they share their founding studies
PER <- if (TRY) 2L else 10L                         # programs per task in part C
R <- 6L                                             # relations per program
MU <- .3                                            # the true mean of every relation
CRIT <- stats::qnorm(.975)
HALF <- stats::qnorm(.75)
LEVEL <- .025                                       # level of the tests of coverage in qtp_check(), per direction

# ---- the design --------------------------------------------------------------------------------------------------

# shape: law of the true effects. tau: their SD. n: studies per relation, the founding study included.
# se: what is wrong with the reported SEs. shared: one source reports a study of every relation.
# rho, size, scale: samples with a correlation, analyzed as r or as Fisher z. seed: cells with one number get the same
# samples.
cells <- function(...) expand.grid(..., stringsAsFactors = FALSE)
SHAPES <- c("normal", "t5", "t3", "skew1", "skew2", "two", "few", "wild")
EXTREME <- c("t3", "few", "wild")                   # shapes with single extreme results
SE_KINDS <- c("half", "eighty", "large", "mixed")
arm <- function(name, d, shape = d$shape, tau = d$tau, n = 20L, se = "right", shared = FALSE, rho = NA, size = NA,
                scale = "d") {
  data.frame(arm = name, shape = shape, tau = tau, n = n, se = se, shared = shared, rho = rho, size = size,
             scale = scale)
}
d1 <- cells(shape = SHAPES, tau = c(.1, .25), n = c(10L, 20L, 40L))
d2 <- cells(se = c("right", SE_KINDS), tau = c(0, .1, .25), n = c(10L, 20L, 40L))
d2 <- d2[d2$se != "right" | d2$tau == 0, ]
d3 <- cells(shape = c("t3", "few"), tau = c(.1, .25), se = c("half", "mixed"))
d4 <- cells(shape = c("normal", "t3", "skew2", "few"), tau = c(.1, .25))
d5 <- cells(rho = c(.3, .5), tau = c(.1, .25), size = c("small", "large"), scale = c("r", "z"))
CELL <- rbind(arm("shape", d1, n = d1$n), arm("se", d2, shape = "normal", n = d2$n, se = d2$se),
              arm("both", d3, se = d3$se), arm("shared", d4, shared = TRUE),
              arm("correlation", d5, shape = "normal", rho = d5$rho, size = d5$size, scale = d5$scale))
CELL$seed <- seq_len(nrow(CELL))
CELL$seed[CELL$scale == "z"] <- CELL$seed[CELL$scale == "r"]
if (TRY) CELL <- CELL[CELL$n == 20L & CELL$shape %in% c("normal", "t3", "skew2", "wild"), ]
rownames(CELL) <- NULL

# Part C. Cells of part B whose programs go through qtp_check(), and the number of programs
seen <- CELL[CELL$n == 20L & CELL$arm %in% c("shape", "se") & CELL$shape != "skew1", ]
long <- CELL[CELL$n == 40L & CELL$arm == "shape" & CELL$tau == .25, ]
long <- long[long$shape %in% c("normal", "t3", "skew2", "few"), ]
raw <- CELL[CELL$arm == "correlation" & CELL$size == "small" & CELL$rho %in% .5 & CELL$tau == .1, ]
SEEN <- rbind(seen, long, raw)
control17 <- function(d) d$shape == "normal" & d$se == "right" & d$scale != "r"    # every assumption holds
SEEN$programs <- ifelse(control17(SEEN), 200L, 100L)
if (TRY) SEEN$programs <- TRY * PER
rownames(SEEN) <- NULL

# Part D. k earlier studies forecast a new one
AHEAD <- cells(shape = SHAPES, tau = c(.1, .25), k = c(9L, 19L, 39L))
DATASETS <- if (TRY) 60L else 600L                  # per block
AHEAD_BLOCKS <- if (TRY) TRY else 4L
if (TRY) AHEAD <- AHEAD[AHEAD$k == 19L, ]
rownames(AHEAD) <- NULL

# Part E. Reviews and new samples of one relation
e1 <- cells(shape = c("normal", "t3", "skew2", "two", "few", "wild"), tau = .25, n = c(18L, 36L), se = "right")
e1 <- e1[e1$n == 18L | !e1$shape %in% c("two", "wild"), ]
e2 <- cells(shape = "normal", tau = c(.1, .25), n = 18L, se = c("right", "half", "large", "mixed"))
GROW <- rbind(e1, e2[!(e2$se == "right" & e2$tau == .25), ])
GROUP <- if (TRY) 5L else 20L                       # programs per task: each is one relation of a common fit
GROW_PROGRAMS <- if (TRY) TRY * GROUP else 1200L
if (TRY) GROW <- GROW[GROW$n == 18L & GROW$tau == .25, ]
rownames(GROW) <- NULL

# Part F. Which index to trust when single results are extreme (rule 4)
GUIDE <- cells(shape = c("normal", EXTREME), tau = c(.1, .25), n = c(10L, 20L, 40L))
if (TRY) GUIDE <- GUIDE[GUIDE$n == 20L, ]
rownames(GUIDE) <- NULL

# ---- the laws of the true effects ---------------------------------------------------------------------------------

SHARE <- .8                                         # mixtures: share of the variance that lies between the populations
UPPER <- c(two = .3, few = .1)                      # share of the upper population
WILD <- .02                                         # share of rows with a gross error ...
JUMP <- 5                                           # ... of so many predictive SDs
gap17 <- function(shape) sqrt(SHARE / (UPPER[[shape]] * (1 - UPPER[[shape]])))

# True effects as (effect - mean) / tau: mean 0 and variance 1 in every shape
effects17 <- function(shape, size) {
  mixture <- function() {
    upper <- stats::runif(size) < UPPER[[shape]]
    gap17(shape) * (upper - UPPER[[shape]]) + sqrt(1 - SHARE) * stats::rnorm(size)
  }
  switch(shape, normal = , wild = stats::rnorm(size), t5 = stats::rt(size, 5) * sqrt(3 / 5),
         t3 = stats::rt(size, 3) * sqrt(1 / 3), skew1 = (stats::rgamma(size, 4) - 4) / 2,
         skew2 = stats::rexp(size) - 1, two = , few = mixture())
}
# The same law as points u with weights w. shift: a gross error in units of the predictive SD.
law17 <- function(shape, points = 2001L) {
  t <- seq(-40, 40, length.out = points)
  p <- stats::plogis(-abs(t))                       # the smaller tail
  w <- p * (1 - p) * (t[2L] - t[1L])
  both <- function(low, high) ifelse(t < 0, low, high)
  z <- both(stats::qnorm(p), -stats::qnorm(p))
  student <- function(df) both(stats::qt(p, df), -stats::qt(p, df)) * sqrt((df - 2) / df)
  gamma <- function(k) (both(stats::qgamma(p, k), stats::qgamma(p, k, lower.tail = FALSE)) - k) / sqrt(k)
  if (shape %in% names(UPPER)) {
    q <- UPPER[[shape]]
    from <- rep(c(-q, 1 - q), each = points) * gap17(shape)
    return(list(u = from + sqrt(1 - SHARE) * z, w = c((1 - q) * w, q * w), shift = 0))
  }
  if (shape == "wild")
    return(list(u = c(z, z), w = c((1 - WILD) * w, WILD * w), shift = rep(c(0, JUMP), each = points)))
  list(u = switch(shape, normal = z, t5 = student(5), t3 = student(3), skew1 = gamma(4), skew2 = gamma(1)), w = w,
       shift = 0)
}
centre17 <- function(law, rho) sqrt(rho) * law$u + law$shift  # mean of (y - mu) / sigma, given the true effect

# ---- part A: exact results for a known tau -------------------------------------------------------------------------

# Share inside the central interval with half width q, for a commitment that is b predictive SDs too high.
# rho = tau^2 / (s^2 + tau^2).
inside17 <- function(centre, rho, q, b = 0) {
  sd <- sqrt(1 - rho)
  stats::pnorm((q + b - centre) / sd) - stats::pnorm((-q + b - centre) / sd)
}
coverage17 <- function(law, rho, q, b = 0) sum(law$w * inside17(centre17(law, rho), rho, q, b))
# The same for a commitment that is a first estimate with the same SE
first_coverage17 <- function(shape, rho, q) {
  law <- law17(shape, 401L)
  c1 <- centre17(law, rho) / sqrt(2)
  sum(outer(law$w, law$w) * inside17(outer(c1, c1, "-"), rho, q))
}
# Smallest and largest coverage over ALL shapes with this rho: laws with two values of u^2 are enough
bounds17 <- function(rho, q) {
  low <- seq(0, 1, length.out = 801L)[-801L]
  high <- exp(seq(1e-6, log(1e4), length.out = 1500L))
  g <- function(t) inside17(sqrt(rho * t), rho, q)
  weight <- outer(low, high, function(x, y) (1 - x) / (y - x))                 # weight of the larger value
  value <- g(low) * (1 - weight) + rep(g(high), each = length(low)) * weight
  range(value, g(1))
}
# Expected CRPS of N(m, s^2) when the outcome is N(m + a, v)
ecrps17 <- function(a, s, v) {
  b <- sqrt(s^2 + v)
  b * sqrt(2 / pi) * exp(-a^2 / (2 * b^2)) + a * (1 - 2 * stats::pnorm(-a / b)) - s / sqrt(pi)
}
crps17 <- function(law, rho, m = 0, s = 1) sum(law$w * ecrps17(centre17(law, rho) - m, s, 1 - rho))

# Density and distribution function of (y - mu) / sigma at the points y. With t effects the integral runs over the
# sampling error, because a grid over the effects is too coarse in the tails.
outcome17 <- function(shape, rho, y) {
  if (shape %in% c("t3", "t5")) {
    df <- c(t3 = 3, t5 = 5)[[shape]]
    e <- law17("normal", 401L)
    unit <- sqrt(rho * (df - 2) / df)
    at <- outer(y, sqrt(1 - rho) * e$u, "-") / unit
    return(list(f = as.vector(stats::dt(at, df) %*% e$w) / unit, F = as.vector(stats::pt(at, df) %*% e$w)))
  }
  law <- law17(shape, 501L)
  at <- outer(y, centre17(law, rho), "-") / sqrt(1 - rho)
  list(f = as.vector(stats::dnorm(at) %*% law$w) / sqrt(1 - rho), F = as.vector(stats::pnorm(at) %*% law$w))
}
# The best normal forecast by the CRPS, and what the normal forecast N(mu, sigma^2) loses to the true law. The log loss
# is E log f(Y) + log(2 pi) / 2 + 1 / 2, because Y has the variance 1. t(3) and t(5) have long tails, so their grid is
# y = sinh(x) up to 11,000 SDs. The other laws have light tails: beyond -15 and 30 nothing is left.
loss17 <- function(shape, rho) {
  law <- law17(shape)
  best <- stats::optim(c(0, 1), function(p) crps17(law, rho, p[1L], p[2L]), method = "L-BFGS-B", lower = c(-1, .2),
                       upper = c(1, 2), control = list(factr = 1e4))
  long <- shape %in% c("t3", "t5")
  x <- if (long) seq(-10, 10, by = .01) else seq(-15, 30, by = .02)
  y <- if (long) sinh(x) else x
  width <- (x[2L] - x[1L]) * (if (long) cosh(x) else 1)
  at <- outcome17(shape, rho, y)
  own <- sum(at$F * (1 - at$F) * width)
  c(best_mean = best$par[1L], best_sd = best$par[2L], crps_loss = crps17(law, rho) / own - 1,
    log_loss = sum(at$f * log(pmax(at$f, 1e-300)) * width) + log(2 * pi) / 2 + .5)
}
# Two close commitments with the same predictive SD. The CRPS gain then acts like 2 Phi((y - m) / sigma) - 1.
# centre: the m at which its mean is 0. efficiency: against the mean of y, which the log score uses (both squared
# slopes over variances).
close17 <- function(shape, rho) {
  law <- law17(shape)
  c1 <- centre17(law, rho)
  mean <- function(m) sum(law$w * (2 * stats::pnorm((c1 - m) / sqrt(2 - rho)) - 1))
  m <- stats::uniroot(mean, c(-1, 1), tol = 1e-10)$root
  slope <- 2 * sum(law$w * stats::dnorm(c1 - m, 0, sqrt(2 - rho)))
  e <- law17("normal", 201L)                        # the sampling errors
  square <- vapply(e$u, function(x) sum(law$w * (2 * stats::pnorm(c1 + sqrt(1 - rho) * x - m) - 1)^2), 0)
  spread <- sum(law$w * c1^2) + 1 - rho - sum(law$w * c1)^2
  c(centre = m, efficiency = slope^2 / sum(e$w * square) * spread)
}
# The tests of coverage of qtp_check() for n rows that share no error. narrow: is the verdict `too narrow`, by the
# numbers of rows inside the 50% (rows, from 0) and inside the 95% interval (columns, from 0)? wide: the p value of `too
# wide` by the number inside the 50% interval. The package gives the verdict `too narrow` first.
CACHE <- new.env()
look17 <- function(n) {
  key <- as.character(n)
  if (is.null(CACHE[[key]])) {
    P0 <- chk_joint_dist(numeric(n), seq_len(n))
    low50 <- stats::pbinom(0:n, n, .5)
    low95 <- stats::pbinom(0:n, n, .95)
    p <- matrix(1, n + 1L, n + 1L)
    can <- which(outer(0:n, 0:n, "<="), arr.ind = TRUE)
    p[can] <- apply(can - 1L, 1L, function(x) chk_joint_p(P0, low50, low95, x[1L], x[2L]))
    wide <- stats::pbinom(-1:(n - 1L), n, .5, lower.tail = FALSE)
    assign(key, list(narrow = p < LEVEL, wide = wide), envir = CACHE)
  }
  CACHE[[key]]
}
# `coverage_wide` for a right theory and a known tau: P(any of the R relations gets the finding), and the warning, from
# the joint law of the two counts. p50, p95: coverage of the two intervals.
wide17 <- function(p50, p95, n) {
  look <- look17(n)
  joint <- outer(0:n, 0:n, function(a, b) ifelse(a <= b, stats::dbinom(b, n, p95) * stats::dbinom(a, b, p50 / p95), 0))
  level <- findInterval(-look$wide, -LEVEL / seq_len(R), left.open = TRUE)  # largest m with p < LEVEL / m, or 0
  share <- function(m, narrow) sum(joint[look$narrow == narrow & level == m])
  narrow <- vapply(0:R, share, 0, TRUE)
  every <- narrow + vapply(0:R, share, 0, FALSE)
  finding <- 1 - (1 - sum(joint[!look$narrow & level > 0]))^R
  c(finding = finding, warning = 1 - no_warning17(R, R, narrow, every))
}
# P(Holm's rule rejects no relation but those that are `too narrow`), for `left` relations with levels up to m, when all
# others are rejected already. narrow, every: probability of the levels 0, 1, ... for one relation.
no_warning17 <- function(left, m, narrow, every) {
  if (left == 0L) return(1)
  if (m < left) return(sum(every[seq_len(m + 1L)])^left)            # the smallest p value left is not rejected
  s <- 0:left
  rest <- vapply(left - s, no_warning17, 0, m - 1L, narrow, every)
  sum(choose(left, s) * narrow[m + 1L]^s * rest)
}
# Expected mean skill of two theories with equal SEs, normal effects and a known tau (CRPS in units of sigma): `right`,
# and `wrong`, which is .6 predictive SDs off
sign_of17 <- function(n) {
  v <- 1 + 1 / seq_len(n - 1L)
  reference <- mean(ecrps17(0, sqrt(v), v))
  c(right_crps = reference - ecrps17(0, 1, 1), right_log = mean(log(v)) / 2,
    wrong_crps = reference - ecrps17(.6, 1, 1), wrong_log = mean(log(v)) / 2 - .6^2 / 2)
}
# An error of D predictive SDs is added to one result, at place j of n; equal SEs. Expected mean skill of a right theory
# over the studies 2 to n, for a known tau.
extreme17 <- function(n, j, D) {
  k <- seq_len(n - 1L)
  own <- ifelse(k + 1L == j, D, 0)
  a <- ifelse(k + 1L == j, D, ifelse(k + 1L > j, -D / k, 0))
  v <- 1 + 1 / k
  c(crps = mean(ecrps17(a, sqrt(v), v) - ecrps17(own, 1, 1)),
    log = mean(log(v) / 2 + (v + a^2) / v / 2 - (1 + own^2) / 2))
}
# The same with tau estimated from the same rows, when D grows without limit: skill_crps / D, and skill_log
limit17 <- function(n, j) {
  y <- as.numeric(seq_len(n) == j)
  sd <- stats::sd(y)
  k <- seq_len(n - 1L)
  m <- cumsum(y)[k] / k
  own <- both_scores17(y[-1L], 0, sd)
  ref <- both_scores17(y[-1L], m, sd * sqrt(1 + 1 / k))
  c(crps = mean(ref$crps - own$crps), log = mean(own$log - ref$log))
}
# Wrong SEs, r = factor * s. known: tau is right. long: tau from very many studies (its value before truncation at 0 is
# exact for any number of studies up to terms in 1 / n, and it does not depend on the shape).
FACTORS <- list(right = 1, half = .5, eighty = .8, large = 1.25, mixed = c(1, .5))
wrong17 <- function(se, tau) {
  s <- seq(.05, .15, length.out = 1001L)
  d <- cells(s = s, factor = FACTORS[[se]])
  r <- d$s * d$factor
  w <- 1 / r^2
  t2 <- max(0, tau^2 + sum(w * (d$s^2 - r^2)) / sum(w))
  look <- function(t2) {
    z2 <- (d$s^2 + tau^2) / (r^2 + t2)
    c(mean(z2), mean(2 * stats::pnorm(CRIT / sqrt(z2)) - 1))
  }
  known <- look(tau^2)
  long <- look(t2)
  c(z2_known = known[1L], coverage_known = known[2L], tau_long = sqrt(t2), z2_long = long[1L],
    coverage_long = long[2L])
}

# Density of a correlation from a normal sample of size N
density17 <- function(r, rho, N) {
  x <- (1 + rho * r) / 2
  term <- total <- 1
  for (j in 0:60) {
    term <- term * (.5 + j)^2 / (N - .5 + j) / (j + 1) * x
    total <- total + term
  }
  front <- log(N - 2) + lgamma(N - 1) - lgamma(N - .5) - log(2 * pi) / 2
  exp(front + (N - 1) / 2 * log(1 - rho^2) + (N - 4) / 2 * log(1 - r^2) - (N - 1.5) * log(1 - rho * r)) * total
}
# Raw r and Fisher z with samples of one size N and a known tau (on the z scale, normal). bias: the weighted mean of
# very many samples minus the mean correlation, in units of r and of the SD of r. z2, coverage: of the right theory.
correlation17 <- function(rho, tau, N) {
  step <- .001
  x <- seq(-.9995, .9995, by = step)
  law <- law17("normal", 401L)
  zeta <- atanh(rho) + tau * law$u
  keep <- abs(law$u) < 8
  d <- as.vector(vapply(tanh(zeta[keep]), function(p) density17(x, p, N), x) %*% law$w[keep])
  d <- d / sum(d)
  mean <- sum(law$w * tanh(zeta))
  v <- (1 - x^2)^2 / (N - 1) + sum(law$w * (tanh(zeta) - mean)^2)
  sd <- sqrt(sum(d * (x - sum(d * x))^2))
  bias <- sum(d * x / v) / sum(d / v) - mean
  q <- (x - mean)^2 / v
  z <- (atanh(x) - atanh(rho))^2 / (1 / (N - 3) + tau^2)
  c(bias_r = bias, bias_r_sd = bias / sd, z2_r = sum(d * q), coverage_r = sum(d[q <= CRIT^2]),
    bias_z_sd = (sum(d * atanh(x)) - atanh(rho)) / sqrt(1 / (N - 3) + tau^2), z2_z = sum(d * z),
    coverage_z = sum(d[z <= CRIT^2]))
}

table17 <- function(what) {
  long <- function(name, d, f) {                    # f: named numbers for each row of d
    values <- lapply(seq_len(nrow(d)), function(i) do.call(f, unname(as.list(d[i, , drop = FALSE]))))
    key <- do.call(paste, c(Map(function(k, v) paste(k, v, sep = " "), names(d), d), sep = ", "))
    data.frame(table = name, case = rep(key, lengths(values)), measure = names(unlist(unname(values))),
               value = unlist(values), row.names = NULL)
  }
  shapes <- cells(shape = SHAPES, rho = c(.25, .5, .85, .95))
  some <- shapes[shapes$rho %in% c(.5, .85), ]
  switch(what,
    coverage = long(what, shapes, function(shape, rho) {
      law <- law17(shape)
      c(coverage95 = coverage17(law, rho, CRIT), coverage50 = coverage17(law, rho, HALF),
        first95 = first_coverage17(shape, rho, CRIT), first50 = first_coverage17(shape, rho, HALF))
    }),
    bounds = long(what, cells(rho = c(.25, .5, .85, .95)), function(rho)
      stats::setNames(c(bounds17(rho, CRIT), bounds17(rho, HALF)), c("low95", "high95", "low50", "high50"))),
    loss = long(what, some[some$shape != "wild", ], loss17),
    close = long(what, some, close17),
    wide = long(what, cells(shape = SHAPES, rho = c(.5, .85), n = c(10L, 20L, 40L)), function(shape, rho, n)
      wide17(coverage17(law17(shape), rho, HALF), coverage17(law17(shape), rho, CRIT), n)),
    wrong_theory = long(what, cells(n = c(10L, 20L, 40L)), sign_of17),
    extreme = long(what, cells(n = c(10L, 20L, 40L), D = c(0, 3, 5, 10)), function(n, D) {
      all <- rowMeans(vapply(seq_len(n), function(j) extreme17(n, j, D), numeric(2L)))
      c(any = all, first = extreme17(n, 1L, D), last = extreme17(n, n, D))
    }),
    limit = long(what, cells(n = c(10L, 20L, 40L)), function(n) {
      all <- rowMeans(vapply(seq_len(n), function(j) limit17(n, j), numeric(2L)))
      c(any = all, first = limit17(n, 1L), last = limit17(n, n))
    }),
    wrong = long(what, cells(se = names(FACTORS), tau = c(0, .1, .25)), wrong17),
    correlation = long(what, cells(rho = c(.3, .5), tau = c(0, .1, .25), N = c(20, 50, 100, 200, 400)),
                       correlation17))
}
TABLES <- c("coverage", "bounds", "loss", "close", "wide", "wrong_theory", "extreme", "limit", "wrong", "correlation")

# ---- part B: programs scored as qtp() does it ----------------------------------------------------------------------

# Matrices: one row per study in order of time, one column per relation; the R relations of a program come together.
# A record: estimates y, reported SEs r, true variances v (without gross errors), and the value of a right theory.
record17 <- function(g, programs, founders = FALSE) {
  fill <- function(f) matrix(f(g$n * R * programs), g$n)
  x <- if (g$arm == "correlation") samples17(g, fill) else effects_of17(g, fill, programs)
  if (founders) {                                   # all programs of a block have the same founding studies
    first <- rep(seq_len(R), programs)
    x$y[1L, ] <- x$y[1L, first]
    x$r[1L, ] <- x$r[1L, first]
  }
  x
}
# fill(f): a matrix of random numbers f(size)
effects_of17 <- function(g, fill, programs) {
  same <- rep(seq_len(programs), each = R)          # the program of a column
  s <- fill(function(m) stats::runif(m, .05, .15))
  if (g$shared) s <- s[, (same - 1L) * R + 1L]      # one sample size per source
  u <- fill(function(m) effects17(g$shape, m))
  if (g$shared) {                                   # half of the pairs of rows of a source have the same true deviation
    of_source <- matrix(effects17(g$shape, g$n * programs), g$n)[, same]
    take <- fill(stats::runif) < sqrt(.5)
    u[take] <- of_source[take]
  }
  e <- fill(stats::rnorm)
  factor <- if (g$se == "mixed") ifelse(fill(stats::runif) < .5, .5, 1) else FACTORS[[g$se]]
  y <- MU + g$tau * u + s * e
  if (g$shape == "wild") y <- y + (fill(stats::runif) < WILD) * JUMP * sqrt(s^2 + g$tau^2)
  list(y = y, r = s * factor, right = MU, error = .4 * sqrt(mean(seq(.05, .15, length.out = 1001L)^2) + g$tau^2))
}
# Correlations: true effects are normal on the z scale, and r comes from a normal sample of size N
samples17 <- function(g, fill) {
  range <- if (g$size == "small") c(20, 100) else c(100, 400)
  N <- fill(function(m) floor(stats::runif(m, range[1L], range[2L] + 1)))
  zeta <- atanh(g$rho) + g$tau * fill(stats::rnorm)
  chi <- function(df) sqrt(stats::rchisq(length(df), df))
  t <- (sinh(zeta) * chi(N - 1) + stats::rnorm(length(N))) / chi(N - 2)
  r <- t / sqrt(1 + t^2)
  all <- range[1L]:range[2L]
  if (g$scale == "z") {
    error <- .4 * sqrt(mean(1 / (all - 3)) + g$tau^2)
    return(list(y = atanh(r), r = 1 / sqrt(N - 3), right = atanh(g$rho), error = error, N = N))
  }
  law <- law17("normal", 401L)
  list(y = r, r = (1 - r^2) / sqrt(N - 1), right = sum(law$w * tanh(atanh(g$rho) + g$tau * law$u)),
       error = .4 * (1 - g$rho^2) * sqrt(mean(1 / (all - 1)) + g$tau^2), N = N)
}

# CRPS and log score of the forecasts N(mean, sd^2)
both_scores17 <- function(y, mean, sd) {
  z <- (y - mean) / sd
  log_phi <- -z^2 / 2 - log(2 * pi) / 2
  list(z = z, crps = sd * (z * (2 * stats::pnorm(z) - 1) + 2 * exp(log_phi) - 1 / sqrt(pi)), log = log_phi - log(sd))
}
dl17 <- function(y, r) {                            # DerSimonian-Laird tau^2 of every column
  w <- 1 / r^2
  W <- colSums(w)
  m <- colSums(w * y) / W
  q <- colSums(w * (y - rep(m, each = nrow(y)))^2)
  pmax(0, (q - (nrow(y) - 1)) / (W - colSums(w^2) / W))
}
# The reference forecast for the studies 2 to n, from the earlier studies of the same relation
earlier17 <- function(y, v) {
  w <- 1 / v
  n <- nrow(y)
  mean <- variance <- y[-1L, , drop = FALSE]
  W <- 0
  sum <- 0
  for (i in seq_len(n - 1L)) {
    W <- W + w[i, ]
    sum <- sum + w[i, ] * y[i, ]
    mean[i, ] <- sum / W
    variance[i, ] <- 1 / W
  }
  list(mean = mean, variance = variance)
}
forecast17 <- function(x, tau = NULL) {
  x$t2 <- if (is.null(tau)) dl17(x$y, x$r) else rep(tau^2, ncol(x$y))
  x$v <- x$r^2 + rep(x$t2, each = nrow(x$y))
  e <- earlier17(x$y, x$v)
  x$reference <- both_scores17(x$y[-1L, ], e$mean, sqrt(x$v[-1L, ] + e$variance))
  x
}
# Commitments, one value per relation. off: errors in turn up and down. mirror: the same the other way round. near: half
# of these errors. wrong: 1.5 times these errors. high and low: all errors on one side. first: the first estimate, with
# the variance of its study and tau^2.
sign17 <- function(k) rep(c(1, -1), length.out = k)
values17 <- function(x) {
  k <- ncol(x$y)
  up <- x$error * sign17(k)
  list(right = rep(x$right, k), off = x$right + up, mirror = x$right - up, low = rep(x$right - x$error, k),
       high = rep(x$right + x$error, k), first = x$y[1L, ], near = x$right + up / 2, wrong = x$right + 1.5 * up)
}
score17 <- function(x, name, value) {
  n <- nrow(x$y)
  u2 <- if (name == "first") x$v[1L, ] else numeric(ncol(x$y))
  own <- both_scores17(x$y, rep(value, each = n), sqrt(x$v + rep(u2, each = n)))
  out <- list(skill_crps = x$reference$crps - own$crps[-1L, ], skill_log = own$log[-1L, ] - x$reference$log)
  if (name == "first") own <- lapply(own, function(m) m[-1L, ])
  c(own, out)
}

# Mean of the rows of each program (columns of m), with its SE clustered by source
mean17 <- function(m, shared) {
  N <- nrow(m)
  mean <- colMeans(m)
  d <- m - rep(mean, each = N)
  if (shared) d <- rowsum(d, rep(seq_len(N / R), times = R))
  G <- nrow(d)
  list(mean = mean, se = sqrt(G / (G - 1) * colSums(d^2)) / N, df = G - 1L, sources = d)
}
# Order of the numbers within each column, and the columns in this order
order17 <- function(m) order(rep(seq_len(ncol(m)), each = nrow(m)), m, method = "radix")
sort17 <- function(m) matrix(m[order17(m)], nrow(m))
medians17 <- function(m) {
  N <- nrow(m)
  x <- sort17(m)
  (x[(N + 1L) %/% 2L, ] + x[N %/% 2L + 1L, ]) / 2
}
# The rule of `skill_log_tails`: mean and median differ in sign or by more than one SE
note17 <- function(a, median) abs(a$mean - median) > a$se | sign(a$mean) != sign(median)
# Does one row decide the sign of the mean?
flip17 <- function(m) {
  total <- colSums(m)
  x <- sort17(m)
  ifelse(total > 0, total - x[nrow(x), ] < 0, total - x[1L, ] > 0)
}

# Scores of one commitment in the programs of a block: means over the programs
single17 <- function(s, n, shared) {
  crps <- mean17(rows17(s$skill_crps), shared)
  log <- mean17(rows17(s$skill_log), shared)
  # Does the 95% interval miss the mean over the programs? That mean contains the program itself.
  miss <- function(a) {
    from_mean <- abs(a$mean - mean(a$mean)) * sqrt(length(a$mean) / (length(a$mean) - 1))
    mean(from_mean > stats::qt(.975, a$df) * a$se)
  }
  c(coverage95 = mean(abs(s$z) <= CRIT), coverage50 = mean(abs(s$z) <= HALF),
    coverage_t = mean(abs(s$z) <= stats::qt(.975, n - 1)), z = mean(s$z), z2 = mean(s$z^2), crps = mean(s$crps),
    log = mean(s$log), skill_crps = mean(crps$mean), skill_log = mean(log$mean), miss_crps = miss(crps),
    miss_log = miss(log))
}
rows17 <- function(m) matrix(m, nrow(m) * R)        # all rows of a program in one column

# Two-sided p values of the signed-rank and the sign test, for the source sums in the columns of d
ranks17 <- function(d) {
  G <- nrow(d)
  place <- d
  place[order17(abs(d))] <- rep(seq_len(G), ncol(d))
  V <- colSums(place * (d > 0))
  if (G <= 40L) return(pmin(1, 2 * pmin(stats::psignrank(V, G), stats::psignrank(V - 1, G, lower.tail = FALSE))))
  2 * stats::pnorm(-abs(V - G * (G + 1) / 4) / sqrt(G * (G + 1) * (2 * G + 1) / 24))
}
signs17 <- function(d) {
  G <- nrow(d)
  V <- colSums(d > 0)
  pmin(1, 2 * pmin(stats::pbinom(V, G, .5), stats::pbinom(V - 1, G, .5, lower.tail = FALSE)))
}
# Commitment b against a on the same rows. The rivals work on the log gains.
pair17 <- function(a, b, shared) {
  gain <- function(what) rows17(b[[what]] - a[[what]])
  crps <- mean17(gain("skill_crps"), shared)
  d <- gain("skill_log")
  log <- mean17(d, shared)
  by_source <- if (shared) rowsum(d, rep(seq_len(nrow(d) / R), times = R)) else d
  p <- function(m) ifelse(m$se > 0, 2 * stats::pt(-abs(m$mean / m$se), m$df), 1)
  test <- function(p, better) c(b = mean(p < .05 & better), a = mean(p < .05 & !better))
  middle <- medians17(by_source)
  c(crps = test(p(crps), crps$mean > 0), log = test(p(log), log$mean > 0), ranks = test(ranks17(by_source), middle > 0),
    signs = test(signs17(by_source), middle > 0), gain_crps = mean(crps$mean), gain_log = mean(log$mean))
}

# Paule-Mandel tau^2 of every column: Newton steps from 0, where Q is above its df
pm17 <- function(y, r) {
  n <- nrow(y)
  t2 <- numeric(ncol(y))
  for (i in 1:100) {
    w <- 1 / (r^2 + rep(t2, each = n))
    m <- colSums(w * y) / colSums(w)
    e <- (y - rep(m, each = n))^2
    step <- pmax(0, (colSums(w * e) - (n - 1)) / colSums(w^2 * e))
    t2 <- t2 + step
    if (max(step) < 1e-14) break
  }
  t2
}
# p value of the test of the PIT in qtp_check(), for sources with one row. z: one program per column
pit17 <- function(z) {
  N <- nrow(z)
  sorted <- sort17(z)
  terms <- stats::pnorm(sorted, log.p = TRUE) + stats::pnorm(sorted[N:1, ], lower.tail = FALSE, log.p = TRUE)
  chk_ad_p(-N - colSums((2 * seq_len(N) - 1) * terms) / N)
}
# The findings of qtp_check() about a right theory from outside, for all programs at once (part C compares them with the
# package). z: its standardized errors. One column per program. The package draws rows for the tests of the PIT when
# sources report several, so these are left out then. misled: `pit_interpretation` says that the result points to a
# finding about the commitments (twice the p value is below .05 for the commitments, and not for the reference).
ON_THEORY <- c("founder_deviation", "pit_commitment", "tails_commitment", "coverage_narrow", "coverage_wide")
blame17 <- function(x, z, shared) {
  n <- nrow(z)
  look <- look17(n)
  inside50 <- colSums(abs(z) <= HALF)
  inside95 <- colSums(abs(z) <= CRIT)
  narrow <- matrix(look$narrow[cbind(inside50 + 1L, inside95 + 1L)], R)
  p <- matrix(look$wide[inside50 + 1L], R)
  wide <- !narrow & p < LEVEL
  holm <- function(j) any(wide[, j]) && any(wide[, j] & stats::p.adjust(p[, j], "holm") < LEVEL)
  t2 <- pm17(x$y, x$r)
  w <- 1 / (x$r^2 + rep(t2, each = n))
  off <- (x$right - colSums(w * x$y) / colSums(w)) / sqrt(t2 + 1 / colSums(w))
  all <- rows17(z)
  N <- nrow(all)
  tail <- function(count) count / N > .05 & count >= 5
  far <- colSums(abs(all) > 3)
  own <- if (shared) NA else pit17(all)
  reference <- if (shared) NA else pit17(rows17(x$reference$z))
  found <- rbind(founder_deviation = colSums(matrix(abs(off) > 2, R)) > 0, pit_commitment = own < .05,
                 tails_commitment = tail(colSums(all < -CRIT)) | tail(colSums(all > CRIT)) |
                   far >= 3 & far >= 3 * N * 2 * stats::pnorm(-3),
                 coverage_narrow = colSums(narrow) > 0, coverage_wide = colSums(wide) > 0)
  rbind(found, warned = vapply(seq_len(ncol(p)), holm, NA), any = colSums(found) > 0, pit_reference = reference < .05,
        misled = 2 * own < .05 & 2 * reference >= .05)
}

# Four references for the correlations of a record on the scale of r, from the same samples: random effects on r;
# weights by sample size on r; UWLS+3 (r and its SE with three more degrees of freedom); random effects on Fisher z.
# All use the DerSimonian-Laird tau. error: forecast mean minus the true mean correlation. log: log score per result.
references17 <- function(x) {
  n <- nrow(x$y)
  sums <- function(m) apply(m, 2L, cumsum)[-n, ]
  forecast <- function(y, w) {
    mean <- sums(w * y) / sums(w)
    variance <- sums(w^2 * x$v) / sums(w)^2
    list(mean = mean, log = both_scores17(x$y[-1L, ], mean, sqrt(x$v[-1L, ] + variance))$log)
  }
  df <- x$N - 2
  t <- x$y * sqrt(df / (1 - x$y^2))
  r3 <- t / sqrt(t^2 + df + 3)
  z <- list(y = atanh(x$y), r = 1 / sqrt(x$N - 3))
  t2 <- dl17(z$y, z$r)
  z$v <- z$r^2 + rep(t2, each = n)
  e <- earlier17(z$y, z$v)
  far <- sqrt(3 * rep(t2, each = n - 1L))           # the mean of tanh() over normal effects: three points
  on_r <- (tanh(e$mean - far) + 4 * tanh(e$mean) + tanh(e$mean + far)) / 6
  z_log <- both_scores17(z$y[-1L, ], e$mean, sqrt(z$v[-1L, ] + e$variance))$log - log(1 - x$y[-1L, ]^2)
  all <- list(random = forecast(x$y, 1 / x$v), size = forecast(x$y, x$N), uwls3 = forecast(r3, (df + 3) / (1 - r3^2)),
              fisher = list(mean = on_r, log = z_log))
  c(error = vapply(all, function(a) mean(a$mean) - x$right, 0), log = vapply(all, function(a) mean(a$log), 0))
}

KINDS <- c("right", "off", "first")
PAIRS <- list(equal = c("mirror", "off"), side = c("low", "high"), better = c("off", "right"))
blockB <- function(l, b) {
  g <- CELL[l, ]
  set.seed(START + 1e5 * g$seed + b, kind = "L'Ecuyer-CMRG")
  x <- forecast17(record17(g, SIZE, founders = TRUE))
  k <- values17(x)[c("right", "off", "mirror", "low", "high", "first")]
  s <- Map(function(name, value) score17(x, name, value), names(k), k)
  one <- vapply(KINDS, function(name) single17(s[[name]], g$n, g$shared), numeric(11L))
  two <- vapply(PAIRS, function(p) pair17(s[[p[1L]]], s[[p[2L]]], g$shared), numeric(10L))
  list(l = l, one = one, two = two, blame = rowMeans(blame17(x, s$right$z, g$shared)),
       references = if (g$scale == "r") references17(x))
}

# ---- part C: the checks of qtp_check() on a right theory -----------------------------------------------------------

# Program p of a record as a sheet for qtp(), with one commitment per relation
sheet17 <- function(x, p, value, g, first = FALSE) {
  i <- (p - 1L) * R + seq_len(R)
  n <- nrow(x$y)
  relation <- rep(paste0("r", seq_len(R)), each = n)
  year <- 1980L + rep(seq_len(n) - 1L, R)
  source <- if (g$shared) paste0("s", year) else paste0(relation, "-", year)
  founding <- if (g$shared) "s1980" else paste0(relation, "-1980")
  data.frame(relation = relation, year = year, estimate = as.vector(x$y[, i]), se = as.vector(x$r[, i]),
             delta = rep(value, each = n), delta_se = if (first) rep(x$r[1L, i], each = n) else 0,
             metric = c(d = "d", r = "r", z = "fisher_z")[[g$scale]], source_id = source,
             anchor_year = if (first) 1980L else 1979L, anchor_type = if (first) "historical" else "theory_derived",
             anchor_id = if (first) founding else "external")
}
fit17 <- function(sheet) suppressWarnings(qtp(sheet, commitment = "provided", holdout = "later"))

ON_MODEL <- c("pit_reference", "tails_reference", "ref_coverage_narrow", "ref_coverage_wide", "outliers", "trend")
CHECKS <- c(ON_THEORY, ON_MODEL)
FINDINGS <- c(paste0("found.", CHECKS), paste0("warned.", CHECKS), "shapiro", "differ")
MISLEADS <- "this points to a finding about the commitments"
# Shapiro-Wilk test of all standardized residuals around the pooled means: what a meta-analyst could use for the shape
shapiro17 <- function(y, r) {
  v <- r^2 + rep(dl17(y, r), each = nrow(y))
  m <- colSums(y / v) / colSums(1 / v)
  stats::shapiro.test(as.vector((y - rep(m, each = nrow(y))) / sqrt(v)))$p.value
}
# fast: what blame17() says about the same program. differ: does the package say something else?
findings17 <- function(sheet, y, r, seed, fast) {
  f <- qtp_check(fit17(sheet), checks = c("integrity", "comparability", "calibration"), B = 1, seed = seed)$flags
  name <- ifelse(f$check == "tails", paste0("tails_", f$id), f$check)
  has <- function(levels) vapply(CHECKS, function(k) any(f$severity[name == k] %in% levels), NA)
  found <- has(c("note", "warning", "serious"))
  warned <- has(c("warning", "serious"))
  misled <- grepl(MISLEADS, f$message[f$check == "pit_interpretation"], fixed = TRUE)
  same <- c(ON_THEORY, "pit_reference")
  differ <- any(found[same] != fast[same]) || warned[["coverage_wide"]] != fast[["warned"]] ||
    misled != fast[["misled"]]
  out <- c(found, warned, shapiro17(y, r) < .05, differ)
  stats::setNames(out + 0, FINDINGS)
}
# Programs of one task: a column of numbers for each, NA after an error. Returns sums for the tables.
many17 <- function(l, names, one) {
  m <- vapply(seq_len(PER), function(p) tryCatch(one(p), error = function(e) rep(NA_real_, length(names))),
              numeric(length(names)))
  sums17(l, names, m, colSums(!is.na(m)) == 0)
}
sums17 <- function(l, names, m, failed) {
  data.frame(l = l, rule = names, programs = rowSums(!is.na(m)), sum = rowSums(m, na.rm = TRUE),
             square = rowSums(m^2, na.rm = TRUE), failed = sum(failed), row.names = NULL)
}
blockC <- function(l, b) {
  g <- SEEN[l, ]
  set.seed(START + 5e7 + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  x <- forecast17(record17(g, PER))
  right <- rep(x$right, R)
  fast <- blame17(x, (x$y - x$right) / sqrt(x$v), g$shared)
  many17(l, FINDINGS, function(p) {
    i <- (p - 1L) * R + seq_len(R)
    findings17(sheet17(x, p, right, g), x$y[, i], x$r[, i], p, fast[, p])
  })
}

# ---- part D: other forecasts of a new study from k earlier ones ----------------------------------------------------

# Log density and CRPS of m + s * t(df)
t_scores17 <- function(y, m, s, df) {
  z <- (y - m) / s
  f <- stats::dt(z, df)
  spread <- 2 * sqrt(df) / (df - 1) * exp(lbeta(.5, df - .5) - 2 * lbeta(.5, df / 2))
  list(log = stats::dt(z, df, log = TRUE) - log(s), inside = abs(z) <= stats::qt(.975, df),
       crps = s * (z * (2 * stats::pt(z, df) - 1) + 2 * f * (df + z^2) / (df - 1) - spread))
}
# A model with a t law for the whole error (not for the true effects alone): y ~ m + sqrt(s^2 + tau^2) * t(df), by
# maximum likelihood with df from 2 to 200
robust17 <- function(y, r, t2) {
  loss <- function(q) {
    v <- r^2 + exp(2 * q[2L])
    df <- exp(q[3L])
    length(y) * (lgamma(df / 2) + log(df) / 2 - lgamma((df + 1) / 2)) + sum(log(v)) / 2 +
      (df + 1) / 2 * sum(log1p((y - q[1L])^2 / v / df))
  }
  start <- c(stats::median(y), log(max(sqrt(t2), .02)), log(8))
  q <- stats::nlminb(start, loss, lower = c(-Inf, log(.001), log(2)), upper = c(Inf, log(5), log(200)))$par
  df <- exp(q[3L])
  v <- r^2 + exp(2 * q[2L])
  c(m = q[1L], t2 = exp(2 * q[2L]), df = df, var = 1 / sum((df + 1) / (df + 3) / v))
}
FORECASTS <- c("normal", "t with k - 2 df", "robust t")
AHEAD_NAMES <- as.vector(outer(c("log", "crps", "inside"), FORECASTS, paste, sep = "."))
blockD <- function(l, b) {
  g <- AHEAD[l, ]
  k <- g$k
  set.seed(START + 7e7 + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  x <- record17(data.frame(arm = "ahead", g, n = k + 1L, se = "right", shared = FALSE), DATASETS / R)
  y <- x$y[seq_len(k), ]
  r <- x$r[seq_len(k), ]
  new <- x$y[k + 1L, ]
  r2 <- x$r[k + 1L, ]^2
  t2 <- dl17(y, r)
  w <- 1 / (r^2 + rep(t2, each = k))
  m <- colSums(w * y) / colSums(w)
  sd <- sqrt(r2 + t2 + 1 / colSums(w))
  normal <- both_scores17(new, m, sd)
  usual <- t_scores17(new, m, sd, k - 2)
  none <- c(m = NA_real_, t2 = NA, df = NA, var = NA)
  q <- vapply(seq_along(new), function(j) tryCatch(robust17(y[, j], r[, j], t2[j]), error = function(e) none), none)
  robust <- t_scores17(new, q["m", ], sqrt(r2 + q["t2", ] + q["var", ]), q["df", ])
  one <- rbind(normal$log, normal$crps, abs(normal$z) <= CRIT, usual$log, usual$crps, usual$inside, robust$log,
               robust$crps, robust$inside)
  gains <- rbind(usual$log - normal$log, normal$crps - usual$crps, robust$log - normal$log, normal$crps - robust$crps)
  all <- rbind(one, gains)
  names <- c(AHEAD_NAMES, as.vector(outer(c("gain.log", "gain.crps"), FORECASTS[-1L], paste, sep = ".")))
  sums17(l, names, all, colSums(is.na(all)) > 0)
}

# ---- part E: qtp_progress() with reviews and samples of a stable effect --------------------------------------------

# Three reviews pool 10, 20 and 30 samples of their own (random effects, tau by DerSimonian-Laird, reported SEs).
# n later samples test them. The true mean never changes.
DRAWS <- 400L
TESTS <- c("relation_crps", "relation_log", "pair_crps", "pair_log", "change", "reference_crps", "reference_log")
samples_of17 <- function(g, n) {
  g$n <- n
  x <- record17(g, 1L)
  list(y = x$y[, 1L], r = x$r[, 1L])
}
# One program: the sheets of the samples and of the reviews of one relation with the name id
sheets17 <- function(g, id) {
  n <- g$n
  x <- samples_of17(g, n)
  data <- data.frame(sample_id = paste0(id, "-s", seq_len(n)), paper_id = paste0(id, "-p", seq_len(n)), relation = id,
                     year = 2017 + seq_len(n) %% 4, estimate = x$y, se = x$r)
  year <- c(2000, 2008, 2016)
  reviews <- lapply(1:3, function(j) {
    x <- samples_of17(g, 10L * j)
    t2 <- dl17(cbind(x$y), cbind(x$r))
    w <- 1 / (x$r^2 + t2)
    data.frame(review_id = paste0(id, "-R", j), relation = id, year = year[j], cutoff_year = year[j],
               estimate = sum(w * x$y) / sum(w), se = sqrt(1 / sum(w)), tau = sqrt(t2), k = 10L * j, model = "random",
               kind = "review")
  })
  list(data = data, reviews = do.call(rbind, reviews))
}
# The tests of several programs in one fit. Each relation has its own tau and its own papers, so a program gets the same
# tests as alone (gate 3); only its random draws differ. This saves two thirds of the time.
progress17 <- function(sheets, seed) {
  bind <- function(what) do.call(rbind, lapply(sheets, `[[`, what))
  fit <- suppressWarnings(qtp_reviews(bind("data"), bind("reviews"), membership = FALSE))
  qtp_progress(fit, draws = DRAWS, seed = seed)
}
names_of17 <- function(count) sprintf("r%02d", seq_len(count))
blockE <- function(l, b) {
  g <- data.frame(arm = "progress", GROW[l, ], shared = FALSE)
  set.seed(START + 8e7 + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  id <- names_of17(GROUP)
  sheets <- lapply(id, function(k) sheets17(g, k))
  rate <- function(table, column) {                 # share of a program's pairs or reviews with p <= .05
    as.vector(tapply(table[[column]] <= .05, factor(table$relation, id), mean, na.rm = TRUE))
  }
  m <- tryCatch({
    q <- progress17(sheets, b)
    rbind(rate(q$relations, "p_stable_crps"), rate(q$relations, "p_stable_log"), rate(q$pairs, "p_stable_crps"),
          rate(q$pairs, "p_stable_log"), rate(q$pairs, "change_p"), rate(q$reviews, "p_stable_crps"),
          rate(q$reviews, "p_stable_log"))
  }, error = function(e) matrix(NA_real_, length(TESTS), GROUP))
  sums17(l, TESTS, m, colSums(is.na(m)) > 0)
}

# ---- part F: which index to trust when single results are extreme --------------------------------------------------

# All programs have founding studies of their own. Theories: right; near, .2 predictive SDs off; wrong, .6 off, so that
# its expected skill against the reference is below 0 without gross errors (table wrong_theory of part A).
# An index errs when its sign is wrong (right, wrong), or when it puts `near` before `right` (pair).
# noted: errors in programs with the note of `skill_log_tails`. all: errors in all programs.
guide17 <- function(a, above) {
  wrong <- cbind(crps = a$crps > 0, log = a$log > 0, median = a$median > 0) != above
  c(note = mean(a$note), noted = colMeans(wrong & a$note), all = colMeans(wrong))
}
blockF <- function(l, b) {
  g <- data.frame(arm = "guide", GUIDE[l, ], se = "right", shared = FALSE)
  set.seed(START + 6e7 + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  x <- forecast17(record17(g, SIZE))
  k <- values17(x)[c("right", "near", "wrong")]
  s <- Map(function(name, value) score17(x, name, value), names(k), k)
  each <- lapply(s, function(a) {
    m <- rows17(a$skill_log)
    log <- mean17(m, FALSE)
    median <- medians17(m)
    list(crps = colMeans(rows17(a$skill_crps)), log = log$mean, median = median, note = note17(log, median))
  })
  gain <- rows17(s$right$skill_log - s$near$skill_log)
  pair <- list(crps = each$right$crps - each$near$crps, log = colMeans(gain), median = medians17(gain),
               note = each$right$note | each$near$note)
  signs <- cbind(right = guide17(each$right, TRUE), wrong = guide17(each$wrong, FALSE), pair = guide17(pair, TRUE))
  a <- each$right
  size <- c(crps = mean(a$crps), log = mean(a$log), crps2 = mean(a$crps^2), log2 = mean(a$log^2),
            wrong_crps = mean(each$wrong$crps), wrong_log = mean(each$wrong$log),
            flip_crps = mean(flip17(rows17(s$right$skill_crps))), flip_log = mean(flip17(rows17(s$right$skill_log))))
  list(l = l, signs = signs, size = size)
}

# ---- gates --------------------------------------------------------------------------------------------------------

worst <- function(...) max(abs(c(...)))
# loss17() by a second method: nested integrals for t(3), the closed form of an exponential plus a normal variable for
# skew2. The two values for the best forecast are not computed again (NA).
second_loss17 <- function(shape, rho) {
  a <- sqrt(rho)
  b <- sqrt(1 - rho)
  int <- function(f, from, to) stats::integrate(f, from, to, rel.tol = 1e-9, subdivisions = 5000L)$value
  if (shape == "t3") {
    unit <- a / sqrt(3)
    f <- function(y) vapply(y, function(v) int(function(e) stats::dt((v - b * e) / unit, 3) / unit * stats::dnorm(e),
                                               -10, 10), 0)
    F <- function(y) vapply(y, function(v) int(function(e) stats::pt((v - b * e) / unit, 3) * stats::dnorm(e),
                                               -10, 10), 0)
    crps <- function(u) stats::dt(u * sqrt(3), 3) * sqrt(3) * ecrps17(a * u, 1, b^2)
    ends <- c(0, 1, 3, 10, 30, 100, 1000, 1e4)
    lower <- -rev(ends)
  } else {                                          # y = a (E - 1) + b e, E exponential
    f <- function(y) exp(b^2 / a^2 / 2 - (y + a) / a + stats::pnorm((y + a) / b - b / a, log.p = TRUE)) / a
    F <- function(y) stats::pnorm((y + a) / b) - a * f(y)
    crps <- function(u) stats::dexp(u + 1) * ecrps17(a * u, 1, b^2)
    ends <- c(0, 1, 3, 10, 40)
    lower <- c(-10, -3, -1, 0)
  }
  whole <- function(g, points) sum(vapply(seq_along(points)[-1L], function(i) int(g, points[i - 1L], points[i]), 0))
  points <- c(lower, ends[-1L])
  own <- whole(function(y) F(y) * (1 - F(y)), points)
  loss <- whole(function(y) f(y) * log(pmax(f(y), 1e-300)), points) + log(2 * pi) / 2 + .5
  expected <- whole(crps, if (shape == "t3") c(-1e5, points, 1e5) else c(-1, ends))
  c(NA, NA, expected / own - 1, loss)
}
# The four references for one relation with plain loops
check_references17 <- function() {
  g <- data.frame(arm = "correlation", tau = .25, n = 6L, rho = .5, size = "small", scale = "r")
  x <- forecast17(record17(g, 1L))
  mine <- references17(x)
  z <- list(y = atanh(x$y), r = 1 / sqrt(x$N - 3))
  t2 <- dl17(z$y, z$r)
  each <- NULL
  for (j in seq_len(R)) for (i in 2:g$n) {
    past <- seq_len(i - 1L)
    y <- x$y[past, j]
    v <- x$v[past, j]
    df <- x$N[past, j] - 2
    r3 <- y / sqrt(y^2 + (1 - y^2) * (df + 3) / df)
    one <- function(y, w) {
      m <- stats::weighted.mean(y, w)
      c(m, stats::dnorm(x$y[i, j], m, sqrt(x$v[i, j] + sum(w^2 * v) / sum(w)^2), log = TRUE))
    }
    w <- 1 / (z$r[past, j]^2 + t2[j])
    m <- stats::weighted.mean(z$y[past, j], w)
    density <- stats::dnorm(z$y[i, j], m, sqrt(z$r[i, j]^2 + t2[j] + 1 / sum(w)), log = TRUE) - log(1 - x$y[i, j]^2)
    on_r <- sum(c(1, 4, 1) / 6 * tanh(m + c(-1, 0, 1) * sqrt(3 * t2[j])))
    each <- rbind(each, c(one(y, 1 / v), one(y, df + 2), one(r3, (df + 3) / (1 - r3^2)), on_r, density))
  }
  plain <- colMeans(each)[c(1, 3, 5, 7, 2, 4, 6, 8)] - rep(c(x$right, 0), each = 4L)
  worst(mine - plain)
}
# Closed forms against numerical integration, and proved statements. One number per statement; 0 is right.
gate1 <- function(i) {
  set.seed(START + 9e7, kind = "L'Ecuyer-CMRG")
  int <- function(f, a = -Inf, b = Inf) stats::integrate(f, a, b, rel.tol = 1e-9, subdivisions = 2000L)$value
  moments <- vapply(setdiff(SHAPES, "wild"), function(k) {
    law <- law17(k)
    worst(sum(law$w) - 1, sum(law$w * law$u), if (k != "t3") sum(law$w * law$u^2) - 1)
  }, 0)
  # Coverage and CRPS with t(5), t(3) and exponential effects, by integration over their density
  dens <- list(t5 = function(u) stats::dt(u * sqrt(5 / 3), 5) * sqrt(5 / 3),
               t3 = function(u) stats::dt(u * sqrt(3), 3) * sqrt(3), skew2 = function(u) stats::dexp(u + 1))
  shapes <- vapply(names(dens), function(k) {
    from <- if (k == "skew2") -1 else -Inf
    law <- law17(k)
    c(int(function(u) dens[[k]](u) * inside17(sqrt(.85) * u, .85, CRIT), from) - coverage17(law, .85, CRIT),
      int(function(u) dens[[k]](u) * ecrps17(sqrt(.85) * u - .1, .9, .15), from) - crps17(law, .85, .1, .9))
  }, numeric(2L))
  loss <- c(loss17("t3", .85) - second_loss17("t3", .85), loss17("t3", .5) - second_loss17("t3", .5),
            loss17("skew2", .85) - second_loss17("skew2", .85))
  y <- stats::rnorm(1L)
  by_cdf <- function(cdf) int(function(x) cdf(x)^2, -Inf, y) + int(function(x) (1 - cdf(x))^2, y, Inf)
  crps <- c(normal_crps(y, .2, .7) - by_cdf(function(x) stats::pnorm(x, .2, .7)),
            t_scores17(y, .2, .7, 4)$crps - by_cdf(function(x) stats::pt((x - .2) / .7, 4)),
            int(function(x) stats::dnorm(x, .3, .6) * normal_crps(x, .2, .7)) - ecrps17(.1, .7, .36))
  inside <- vapply(c(.25, .5, .85, .95), function(rho) {     # every shape lies between the bounds
    c1 <- vapply(setdiff(SHAPES, "wild"), function(k) coverage17(law17(k), rho, CRIT), 0)
    limits <- bounds17(rho, CRIT)
    max(0, limits[1L] - c1, c1 - limits[2L])
  }, 0)
  # The sum of the log skills of an exact theory, for a known tau and any numbers
  n <- 12L
  x <- list(y = matrix(stats::rnorm(n * R), n), r = matrix(stats::runif(n * R, .05, .15), n))
  f <- forecast17(x, .1)
  w <- 1 / f$v
  W <- colSums(w)
  identity <- log(W / w[1L, ]) / 2 + w[1L, ] * (x$y[1L, ] - .3)^2 / 2 - W * (colSums(w * x$y) / W - .3)^2 / 2
  log_skill <- colSums(score17(f, "right", rep(.3, R))$skill_log)
  # The CRPS gain of one forecast over another has a limit
  m <- matrix(stats::rnorm(4e4, 0, 2), ncol = 4L)
  s <- exp(m[, 3:4] / 2)
  y <- stats::rnorm(1e4, 0, 10)
  gain <- abs(normal_crps(y, m[, 1L], s[, 1L]) - normal_crps(y, m[, 2L], s[, 2L]))
  over <- max(0, gain - abs(m[, 1L] - m[, 2L]) - abs(s[, 1L] - s[, 2L]) / sqrt(pi))
  # Fast code against the package: tau by two methods, in relations with and without heterogeneity
  x <- list(y = cbind(x$y, x$r * stats::rnorm(n * R)), r = cbind(x$r, x$r))
  method <- function(k) vapply(seq_len(2L * R), function(j) tau2_estimate(x$y[, j], x$r[, j]^2, k), 0)
  tau <- c(dl17(x$y, x$r) - method("DL"), pm17(x$y, x$r) - method("PM"))
  # The rank tests against those of R, with an exact and with an approximate p value
  tests <- vapply(c(30L, 60L), function(G) {
    d <- matrix(stats::rnorm(4L * G, .1), G)
    each <- function(j) {
      v <- d[, j]
      c(stats::wilcox.test(v, exact = G <= 40L, correct = FALSE)$p.value, stats::binom.test(sum(v > 0), G)$p.value)
    }
    worst(vapply(1:4, each, numeric(2L)) - rbind(ranks17(d), signs17(d)))
  }, 0)
  wide <- c(coverage17(law17("normal"), .5, CRIT) - .95, close17("normal", .5) - c(0, 3 / pi))
  c(moments = worst(moments), shapes = worst(shapes), loss = worst(loss[!is.na(loss)]), crps = worst(crps),
    bounds = worst(inside),
    identity = worst(log_skill - identity), limit = over, tau = worst(tau), references = check_references17(),
    ranks = worst(tests), normal = worst(wide))
}
# Programs with a known tau and equal SEs meet part A; correlations meet their density
gate2 <- function(i) {
  g <- G2_CELLS[i, ]
  set.seed(START + 91e6 + i, kind = "L'Ecuyer-CMRG")
  programs <- if (TRY) 1000L else 10000L
  if (g$shape == "r") {
    x <- samples17(list(size = "small", rho = .5, tau = 0, scale = "r"), function(f) f(6e4))
    N <- (1 - x$y^2)^2 / x$r^2 + 1
    want <- vapply(20:100, function(n) {
      y <- seq(-.9995, .9995, by = .001)
      d <- density17(y, .5, n)
      sum(d * y) / sum(d)
    }, 0)[round(N) - 19L]
    d <- x$y - want
    return(data.frame(shape = "r", tau = 0, measure = "mean", exact = 0, programs = mean(d),
                      mc_se = stats::sd(d) / sqrt(length(d))))
  }
  n <- 10L
  s <- .1
  u <- matrix(effects17(g$shape, n * R * programs), n)
  y <- MU + g$tau * u + s * stats::rnorm(length(u))
  if (g$shape == "wild") y <- y + (stats::runif(length(u)) < WILD) * JUMP * sqrt(s^2 + g$tau^2)
  x <- forecast17(list(y = y, r = matrix(s, n, ncol(y)), right = MU, error = 0), g$tau)
  right <- score17(x, "right", rep(MU, ncol(y)))
  first <- score17(x, "first", y[1L, ])
  law <- law17(g$shape)
  rho <- g$tau^2 / (s^2 + g$tau^2)
  sigma <- sqrt(s^2 + g$tau^2)
  k <- seq_len(n - 1L)
  each <- function(m) colMeans(matrix(m, ncol = programs))
  got <- cbind(coverage95 = each(abs(right$z) <= CRIT), coverage50 = each(abs(right$z) <= HALF),
               crps = each(right$crps), first95 = each(abs(first$z) <= CRIT), first50 = each(abs(first$z) <= HALF),
               z2 = each(right$z^2), skill_log = each(right$skill_log))
  want <- c(coverage17(law, rho, CRIT), coverage17(law, rho, HALF), sigma * crps17(law, rho),
            first_coverage17(g$shape, rho, CRIT), first_coverage17(g$shape, rho, HALF), 1, mean(log(1 + 1 / k)) / 2)
  # t(3) effects have no fourth moment, so squares have no Monte Carlo SE. Gross errors change the mean and variance.
  use <- if (g$shape %in% c("t3", "wild")) 1:5 else 1:7
  data.frame(shape = g$shape, tau = g$tau, measure = colnames(got)[use], exact = want[use],
             programs = colMeans(got)[use], mc_se = (apply(got, 2L, stats::sd) / sqrt(programs))[use], row.names = NULL)
}
G2_CELLS <- rbind(cells(shape = SHAPES, tau = c(.1, .25)), data.frame(shape = "r", tau = 0))
# The fast code gives what qtp(), qtp_aggregate(), qtp_versions() and the check `skill_log_tails` give
gate3 <- function(l) {
  g <- CELL[l, ]
  set.seed(START + 92e6 + l, kind = "L'Ecuyer-CMRG")
  x <- forecast17(record17(g, 1L))
  k <- values17(x)[c(KINDS, "near")]
  s <- Map(function(name, value) score17(x, name, value), names(k), k)
  fits <- lapply(KINDS, function(name) fit17(sheet17(x, 1L, k[[name]], g, name == "first")))
  theirs <- c("mean_z", "mean_z2", "coverage_95", "mean_crps", "mean_log_score", "skill_crps", "skill_crps_se",
              "skill_log", "skill_log_se")
  scores <- Map(function(name, fit) {
    a <- s[[name]]
    crps <- mean17(rows17(a$skill_crps), g$shared)
    log <- mean17(rows17(a$skill_log), g$shared)
    ours <- c(mean(a$z), mean(a$z^2), mean(abs(a$z) <= CRIT), mean(a$crps), mean(a$log), crps$mean, crps$se, log$mean,
              log$se)
    worst(ours - unlist(qtp_aggregate(fit)[theirs]))
  }, KINDS, fits)
  sheet <- rbind(cbind(sheet17(x, 1L, k$off, g), theory_version = "a"),
                 cbind(sheet17(x, 1L, k$right, g), theory_version = "b"))
  both <- fit17(sheet)
  pairs <- vapply(c("skill_crps", "skill_log"), function(what) {
    p <- qtp_versions(both, score = what, versions = c("a", "b"))$pairs
    m <- mean17(rows17(s$right[[what]] - s$off[[what]]), g$shared)
    worst(m$mean - p$difference, m$se - p$se, 2 * stats::pt(-abs(m$mean / m$se), m$df) - p$p_value)
  }, 0)
  m <- rows17(s$right$skill_log)
  flags <- qtp_check(fits[[1L]], checks = "influence", seed = 1)$flags
  theirs <- flags$severity[flags$check == "skill_log_tails"] == "note"
  c(largest = worst(unlist(scores), pairs), notes = theirs != note17(mean17(m, g$shared), medians17(m)))
}
# Programs that share a fit get the tests of qtp_progress() that they get alone: the same change tests, and the same
# stable-effect tests for the first one, which has the same random draws
gate5 <- function(i) {
  set.seed(START + 93e6, kind = "L'Ecuyer-CMRG")
  g <- data.frame(arm = "progress", GROW[1L, ], shared = FALSE)
  sheets <- lapply(names_of17(4L), function(k) sheets17(g, k))
  alone <- lapply(sheets, function(s) progress17(list(s), 1))
  common <- progress17(sheets, 1)
  first <- function(q) c(q$relations$p_stable_crps[1L], q$relations$p_stable_log[1L], q$pairs$p_stable_crps[1:2],
                         q$pairs$p_stable_log[1:2], q$reviews$p_stable_crps[1:3], q$reviews$p_stable_log[1:3])
  worst(unlist(lapply(alone, function(q) q$pairs$change_p)) - common$pairs$change_p, first(alone[[1L]]) - first(common))
}

# ---- run ----------------------------------------------------------------------------------------------------------

# Finished blocks count only for the same design, the same code (this script and the package) and the same R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
script <- gsub("~+~", " ", script, fixed = TRUE)    # R writes a blank in the path of a script as ~+~
code <- c("DESCRIPTION", "NAMESPACE", sort(list.files("R", full.names = TRUE)), script)
stopifnot(file.exists(code))
CODE <- paste(c(basename(code[-length(code)]), "run.R"), unname(tools::md5sum(code)))
STAMP <- unname(tools::md5sum(bytes = charToRaw(paste(CODE, collapse = "\n"))))
VERSION <- read.dcf("DESCRIPTION", "Version")[1L]
COMMIT <- tryCatch(system2("git", c("rev-parse", "--short", "HEAD"), stdout = TRUE, stderr = FALSE)[1L],
                   error = function(e) "unknown", warning = function(w) "unknown")
design <- list(TRY = TRY, BLOCKS = BLOCKS, SIZE = SIZE, PER = PER, CELL = CELL, SEEN = SEEN, AHEAD = AHEAD,
               DATASETS = DATASETS, AHEAD_BLOCKS = AHEAD_BLOCKS, GROW = GROW, GROW_PROGRAMS = GROW_PROGRAMS,
               GUIDE = GUIDE, CODE = CODE, R = R.version.string)
kept <- file.path(dest, "blocks", "design.rds")
if (!file.exists(kept)) saveRDS(design, kept)
if (!identical(readRDS(kept), design)) stop("OUT holds blocks of another design or of other code. Use an empty folder.")

task17 <- function(t) {                             # results are kept, so a stopped run goes on
  file <- file.path(dest, "blocks", sprintf("%s-%04d-%04d.rds", t$part, t$l, t$b))
  if (file.exists(file)) return(readRDS(file))
  used <- system.time(out <- switch(t$part, gate1 = gate1(t$l), gate2 = gate2(t$l), gate3 = gate3(t$l),
                                    gate5 = gate5(t$l), A = table17(TABLES[t$l]), B = blockB(t$l, t$b),
                                    C = blockC(t$l, t$b),
                                    D = blockD(t$l, t$b), E = blockE(t$l, t$b), F = blockF(t$l, t$b)))
  attr(out, "cpu") <- sum(used[1:2])
  saveRDS(out, paste0(file, ".part"))               # a stopped run leaves no half file under the final name
  file.rename(paste0(file, ".part"), file)
  out
}
tasks <- function(part, l, b = 1L) cells(part = part, l = l, b = b)
plan <- rbind(
  tasks("gate1", 1L), tasks("gate2", seq_len(nrow(G2_CELLS))), tasks("gate3", seq_len(nrow(CELL))), tasks("gate5", 1L),
  tasks("A", seq_along(TABLES)), tasks("B", seq_len(nrow(CELL)), seq_len(BLOCKS)),
  do.call(rbind, lapply(seq_len(nrow(SEEN)), function(l) tasks("C", l, seq_len(SEEN$programs[l] / PER)))),
  tasks("D", seq_len(nrow(AHEAD)), seq_len(AHEAD_BLOCKS)),
  tasks("E", seq_len(nrow(GROW)), seq_len(GROW_PROGRAMS / GROUP)), tasks("F", seq_len(nrow(GUIDE)), seq_len(BLOCKS)))

cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(folder) {
  setwd(folder)
  suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
  NULL
}, getwd()))
parallel::clusterExport(cl, setdiff(ls(), c("cl", "plan", "design", "kept")))
TIMES <- NULL
run <- function(part) {
  mine <- plan[plan$part == part, ]
  elapsed <- system.time(out <- parallel::clusterApplyLB(cl, split(mine, seq_len(nrow(mine))), task17))[["elapsed"]]
  processor <- sum(vapply(out, attr, 0, "cpu"))     # also counts the tasks that a stopped run had finished
  TIMES <<- rbind(TIMES, data.frame(part = part, tasks = nrow(mine), elapsed = elapsed, processor = processor))
  out
}
G1 <- run("gate1")[[1L]]
G2 <- do.call(rbind, run("gate2"))
G3 <- do.call(rbind, run("gate3"))
G5 <- run("gate5")[[1L]]
A <- do.call(rbind, run("A"))
B <- run("B")
C <- do.call(rbind, run("C"))
D <- do.call(rbind, run("D"))
E <- do.call(rbind, run("E"))
FF <- run("F")
parallel::stopCluster(cl)

# ---- tables -------------------------------------------------------------------------------------------------------

se_of <- function(x) stats::sd(x) / sqrt(length(x)) # x: one value per block
of_cell <- function(blocks, l) blocks[vapply(blocks, `[[`, 0L, "l") == l]
# Means over the blocks, and differences that the rules need, taken within blocks
means_B <- function(l, what, extra) {
  b <- simplify2array(lapply(of_cell(B, l), function(k) rbind(k[[what]], extra(k[[what]]))))
  d <- expand.grid(measure = dimnames(b)[[1L]], of = dimnames(b)[[2L]], stringsAsFactors = FALSE)
  data.frame(CELL[l, setdiff(names(CELL), "seed")], of = d$of, measure = d$measure,
             value = as.vector(apply(b, 1:2, mean)), mc_se = as.vector(apply(b, 1:2, se_of)), row.names = NULL)
}
# The same for a vector of numbers per block
means_V <- function(blocks, l, what, table) {
  mine <- of_cell(blocks, l)
  b <- vapply(mine, `[[`, mine[[1L]][[what]], what)
  data.frame(table[l, setdiff(names(table), "seed")], measure = rownames(b), value = rowMeans(b),
             mc_se = apply(b, 1L, se_of), row.names = NULL)
}
each_cell <- function(l, f, ...) do.call(rbind, lapply(l, f, ...))
S <- each_cell(seq_len(nrow(CELL)), means_B, "one", function(m) NULL)
V <- each_cell(seq_len(nrow(CELL)), means_B, "two", function(m)
  rbind(crps = m["crps.a", ] + m["crps.b", ], log = m["log.a", ] + m["log.b", ],
        ranks = m["ranks.a", ] + m["ranks.b", ], signs = m["signs.a", ] + m["signs.b", ],
        power_crps_log = m["crps.b", ] - m["log.b", ]))
K <- each_cell(seq_len(nrow(CELL)), function(l) means_V(B, l, "blame", CELL))
LOST <- sum(is.na(K$value) & !K$shared)             # should be 0: only `shared` leaves out the PIT
K <- K[!is.na(K$value), ]
REF <- each_cell(which(CELL$scale == "r"), function(l) means_V(B, l, "references", CELL))
total <- function(x, table) {                       # parts C to E: means over programs
  x <- stats::aggregate(cbind(programs, sum, square, failed) ~ l + rule, x, sum)
  x$rate <- x$sum / x$programs
  x$mc_se <- sqrt(pmax(0, x$square / x$programs - x$rate^2) / x$programs)
  cell <- table[x$l, setdiff(names(table), c("seed", "programs"))]
  data.frame(cell, x[c("rule", "programs", "failed", "rate", "mc_se")], row.names = NULL)
}
C <- total(C, SEEN)
D <- total(D, AHEAD)
E <- total(E, GROW)
# Part F as arrays: block, cell, number (and theory or pair)
F_CELL <- vapply(FF, `[[`, 0L, "l")
SIGNS <- vapply(seq_len(nrow(GUIDE)), function(l) simplify2array(lapply(FF[F_CELL == l], `[[`, "signs")),
                array(0, c(7L, 3L, BLOCKS)))
SIZES <- vapply(seq_len(nrow(GUIDE)), function(l) vapply(FF[F_CELL == l], `[[`, numeric(8L), "size"),
                matrix(0, 8L, BLOCKS))
guide_table <- function() {
  a <- expand.grid(measure = dimnames(SIGNS)[[1L]], of = dimnames(SIGNS)[[2L]], l = seq_len(nrow(GUIDE)),
                   stringsAsFactors = FALSE)
  signs <- data.frame(GUIDE[a$l, ], of = a$of, measure = a$measure, value = as.vector(apply(SIGNS, c(1:2, 4L), mean)),
                      mc_se = as.vector(apply(SIGNS, c(1:2, 4L), se_of)))
  b <- expand.grid(measure = dimnames(SIZES)[[1L]], l = seq_len(nrow(GUIDE)), stringsAsFactors = FALSE)
  size <- data.frame(GUIDE[b$l, ], of = "skill", measure = b$measure, value = as.vector(apply(SIZES, c(1L, 3L), mean)),
                     mc_se = as.vector(apply(SIZES, c(1L, 3L), se_of)))
  rbind(signs, size)
}
save17 <- function(d, file) {
  number <- vapply(d, is.double, NA)
  d[number] <- lapply(d[number], signif, 6L)
  utils::write.csv(d, file.path(dest, file), row.names = FALSE)
}
RESULTS <- list(exact = A, scores = S, tests = V, blame = K, references = REF, checks = C, forecasts = D, progress = E,
                guide = guide_table(), gate2 = G2, times = TIMES)
for (name in names(RESULTS)) save17(RESULTS[[name]], paste0(name, ".csv"))

# ---- verdict: the rules of protocol.md ----------------------------------------------------------------------------

LIMIT <- .075                                       # the largest acceptable rate of errors at a level of .05
show <- function(d) print(format(d, digits = 3), row.names = FALSE)
say <- function(...) cat(..., "\n")
yes <- function(x) if (x) "yes" else "no"
some <- function(x) if (length(x)) paste(x, collapse = "; ") else "none"
where <- c("arm", "shape", "tau", "n", "se", "rho", "size", "scale")
get17 <- function(d, measure, of) d[d$measure == measure & d$of == of, c(where, "of", "value", "mc_se")]
wide17v <- function(d, id, time) {
  d <- stats::reshape(d, idvar = id, timevar = time, direction = "wide")
  names(d) <- sub("^(value|cell|rate)[.]", "", names(d))
  d
}
condition <- function(d) {
  ifelse(d$arm == "correlation", paste(ifelse(d$scale == "r", "raw r,", "Fisher z,"), d$size, "samples"),
         paste0(d$shape, " effects, ", d$se, " SEs", ifelse(d$arm == "shared", ", shared sources", "")))
}

# The words for a rate of errors, always by two Monte Carlo SEs. fails: above the limit, and above the control (normal
# effects with right SEs, the same tau, n and sources). as normal effects: above the limit, but not above the control.
# holds: below the limit. The rest is not settled.
WORDS <- c("fails", "as normal effects", "not settled", "holds")
judge <- function(rate, se, control = rate, control_se = se) {
  above <- rate - 2 * se > LIMIT
  more <- rate - control > 2 * sqrt(se^2 + control_se^2)
  below <- rate + 2 * se < LIMIT
  ifelse(above & more, "fails", ifelse(above, "as normal effects", ifelse(below, "holds", "not settled")))
}
# A condition has the worst word of its cells
by_condition <- function(d, words = WORDS) {
  worst_of <- tapply(match(d$word, words), d$condition, min)
  lapply(stats::setNames(words, words), function(w) names(worst_of)[words[worst_of] == w])
}
say_words <- function(label, d, words = WORDS) {
  a <- by_condition(d, words)
  say(label)
  for (w in words) say("    ", paste0(w, ":"), some(a[[w]]))
}
control_of <- function(d, key) {                    # the row of the control of each row
  free <- which(control17(d) & d$scale == "d")
  free[match(key, key[free])]
}

print_gates <- function() {
  off <- max(abs(G2$programs - G2$exact) / G2$mc_se)
  failed <- c(checks = sum(C$failed[C$rule == "differ"]), forecasts = sum(D$failed[D$rule == "log.normal"]),
              progress = sum(E$failed[E$rule == "change"]))
  differ <- C[C$rule == "differ", ]
  wrong <- sum(differ$rate * differ$programs)
  same <- all(G3[, "largest"] < 1e-8) && !any(G3[, "notes"] > 0) && wrong == 0 && G5 < 1e-8
  ok <- c(all(G1 < 1e-5), off <= 4.5, same, !any(failed > 0))
  word <- ifelse(ok, "passed", "FAILED")
  say("Code:", STAMP, "(md5 of the md5 sums of DESCRIPTION, NAMESPACE, R/*.R and run.R). At the start: commit",
      COMMIT, "; package version", VERSION, ";", R.version.string)
  say("Gate 1, closed forms and statements, largest deviations:",
      paste(names(G1), formatC(G1, format = "e", digits = 1)), word[1L])
  say("Gate 2, programs with a known tau meet part A: largest deviation", round(off, 2), "Monte Carlo SEs in", nrow(G2),
      "comparisons,", word[2L])
  say("Gate 3, the fast code equals the package: largest difference", format(max(G3[, "largest"]), digits = 2),
      "and", sum(G3[, "notes"]), "other notes in", nrow(G3), "cells;", wrong, "programs of", sum(differ$programs),
      "with other findings on the commitment; tests of programs in one fit and alone differ by", format(G5, digits = 2),
      word[3L])
  say("Gate 4, failed programs:", paste(names(failed), failed), word[4L])
  say("Blocks per cell:", BLOCKS, "of", SIZE, "programs;", cores, "workers. Seconds:")
  show(TIMES)
  all(ok)
}

# Rule 1. Coverage of the 95% intervals of a right theory
BAND <- c("outside", "not settled", "passes")
rule1 <- function() {
  d <- get17(S, "coverage95", "right")
  d$z2 <- get17(S, "z2", "right")$value
  d$coverage50 <- get17(S, "coverage50", "right")$value
  d$with_t <- get17(S, "coverage_t", "right")$value
  half <- 2 * d$mc_se
  outside <- d$value + half < .925 | d$value - half > .975
  d$word <- ifelse(outside, "outside", ifelse(d$value - half >= .925 & d$value + half <= .975, "passes", "not settled"))
  d$control <- d$value[control_of(d, paste(d$tau, d$n, d$arm == "shared"))]
  d$condition <- condition(d)
  say("\nRule 1. 95% intervals of a right theory. Band .925 to .975, by two Monte Carlo SEs. Outside:", sum(outside),
      ", not settled:", sum(d$word == "not settled"), "of", nrow(d), "cells")
  show(d[d$word != "passes", c("condition", "rho", "tau", "n", "value", "mc_se", "word", "control", "coverage50", "z2",
                               "with_t")])
  say("All cells, by condition: smallest and largest coverage (95%, 50%, 95% with t quantiles) and mean squared z")
  m <- stats::aggregate(cbind(c95 = value, c50 = coverage50, t95 = with_t, z2) ~ condition, d, function(x)
    paste(formatC(range(x), format = "f", digits = 3), collapse = " to "))
  show(m)
  d
}
# Rules 2 and 3. Rates of errors against the limit, and against the control
errors <- function(d, label) {
  d$condition <- condition(d)
  i <- control_of(d, paste(d$of, d$score, d$tau, d$n, d$arm == "shared"))
  d$control <- d$value[i]
  d$word <- judge(d$value, d$mc_se, d$control, d$mc_se[i])
  d$above <- d$word %in% WORDS[1:2]
  free <- control17(d) & d$scale == "d"
  say(label, ":", paste(vapply(WORDS, function(w) paste(w, sum(d$word == w)), ""), collapse = ", "), "of", nrow(d),
      "rates. Normal effects with right SEs above", LIMIT, "in", sum(d$above & free), "of", sum(free))
  bad <- d[d$above, ]
  shown <- c("condition", "rho", "tau", "n", "of", "score", "value", "mc_se", "control", "word")
  if (nrow(bad)) show(utils::head(bad[order(-bad$value), shown], 25L))
  d
}
# Several measures of a table, one below the other. measures: named by the score
stack17 <- function(table, measures, of) {
  one <- function(k) do.call(rbind, Map(function(m, s) cbind(get17(table, m, k), score = s), measures, names(measures)))
  d <- do.call(rbind, lapply(of, one))
  rownames(d) <- NULL
  d
}
largest <- function(d) {
  m <- stats::aggregate(value ~ condition + of + score, d, max)
  show(wide17v(m, c("condition", "of"), "score"))
}
rule2 <- function() {
  say("\nRule 2. The 95% interval of the mean skill misses the expected skill of the same commitments")
  d <- errors(stack17(S, c(crps = "miss_crps", log = "miss_log"), KINDS), "Miss rates")
  d$too_wide <- d$value + 2 * d$mc_se < .025
  say("Largest miss rate by condition")
  largest(d)
  say("Cells in which the interval is too wide (miss rate below .025 by two Monte Carlo SEs), of all cells")
  d$kind <- paste(d$of, d$score)
  m <- stats::aggregate(cbind(too_wide, cells = 1) ~ kind, d, sum)
  m$smallest <- as.vector(tapply(d$value, d$kind, min))
  m$largest <- as.vector(tapply(d$value, d$kind, max))
  show(m)
  d
}
rule3 <- function() {
  say("\nRule 3. Paired tests of two commitments with the same absolute errors, p < .05")
  say("equal: errors in turn up and down, so no score prefers one. side: one theory is always too low, the other",
      "always too high")
  tests <- c(crps = "crps", log = "log", ranks = "ranks", signs = "signs")
  a <- errors(stack17(V, tests, "equal"), "Findings, equal")
  b <- errors(stack17(V, tests, "side"), "Findings, side")
  say("Largest rate by condition")
  largest(rbind(a, b))
  say("side: share of findings that favor the theory that is too high (the others favor the one that is too low)")
  h <- stack17(V, c(crps = "crps.b", log = "log.b"), "side")
  h$condition <- condition(h)
  h$all <- stack17(V, tests[1:2], "side")$value
  h <- h[h$all > LIMIT, ]
  h$value <- h$value / h$all
  if (nrow(h)) show(h[order(h$condition), c("condition", "rho", "tau", "n", "score", "all", "value")])
  rbind(a, b)
}

# Rule 4. Differences of the errors of two indices in part F, among programs with a note, over the cells i.
# Against the reference it is the mean over a right and a wrong theory. Positive: index a errs less than index b.
theories4 <- function(setting) if (setting == "pair") "pair" else c("right", "wrong")
share4 <- function(o, i) mean(SIGNS["note", o, , i])
rate4 <- function(setting, index, i, theories = theories4(setting)) {
  mean(vapply(theories, function(o) mean(SIGNS[paste0("noted.", index), o, , i]) / share4(o, i), 0))
}
gap4 <- function(setting, a, b, i) {
  parts <- lapply(theories4(setting), function(o)
    (SIGNS[paste0("noted.", b), o, , i] - SIGNS[paste0("noted.", a), o, , i]) / share4(o, i))
  d <- matrix(Reduce(`+`, parts) / length(parts), BLOCKS)
  c(value = mean(d), mc_se = sqrt(sum(apply(d, 2L, se_of)^2)) / ncol(d))
}
# Typical error of the mean skill of a right theory: root mean square distance from the expected skill without gross
# errors, as a share of that skill. log minus CRPS, with an SE by leaving out one block at a time. l: a cell of GUIDE.
size4 <- function(l) {
  source <- if (GUIDE$shape[l] == "wild")
    which(GUIDE$shape == "normal" & GUIDE$tau == GUIDE$tau[l] & GUIDE$n == GUIDE$n[l]) else l
  f <- function(own, target) {
    m <- rowMeans(SIZES[1:4, own, l, drop = FALSE])
    t <- rowMeans(SIZES[1:2, target, source, drop = FALSE])
    unname(sqrt(m[3:4] - 2 * t * m[1:2] + t^2) / abs(t))
  }
  all <- seq_len(BLOCKS)
  spread <- function(values) (BLOCKS - 1) / BLOCKS * sum((values - mean(values))^2)
  gap <- function(own, target) diff(f(own, target))
  v <- if (source == l) spread(vapply(all, function(b) gap(all[-b], all[-b]), 0)) else
    spread(vapply(all, function(b) gap(all[-b], all), 0)) + spread(vapply(all, function(b) gap(all, all[-b]), 0))
  c(f(all, all), gap(all, all), sqrt(v))
}
# The word for the first index: by more than `least`, and by more than in the control
word4 <- function(x, control, least) {
  side <- if (x[[1L]] - 2 * x[[2L]] > least) 1 else if (x[[1L]] + 2 * x[[2L]] < -least) -1 else 0
  if (side == 0) return("no difference shown")
  beyond <- side * (x[[1L]] - control[[1L]]) > 2 * sqrt(x[[2L]]^2 + control[[2L]]^2)
  paste0(if (side > 0) "better" else "worse", if (!beyond) ", as with normal effects")
}
number4 <- function(x) sprintf("%.4f (%.4f)", x[[1L]], x[[2L]])
rule4 <- function() {
  say("\nRule 4. Is the CRPS the better guide when single results are extreme? Programs with the note of",
      "`skill_log_tails`")
  say("Errors of the indices. pair: the near theory comes before the right one. reference: mean of a right theory with",
      "a skill below 0 and a wrong one with a skill above 0")
  sets <- c(list(extreme = which(GUIDE$shape %in% EXTREME)),
            stats::setNames(lapply(c(EXTREME, "normal"), function(s) which(GUIDE$shape == s)), c(EXTREME, "normal")))
  out <- NULL
  for (setting in c("pair", "reference")) for (name in names(sets)) {
    i <- sets[[name]]
    r <- vapply(c("crps", "log", "median"), function(k) rate4(setting, k, i), 0)
    crps <- gap4(setting, "crps", "log", i)
    median <- gap4(setting, "median", "log", i)
    word <- function(x, a) if (name == "normal") "control" else word4(x, gap4(setting, a, "log", sets$normal), .01)
    out <- rbind(out, data.frame(setting, shapes = name, note = mean(vapply(theories4(setting), share4, 0, i)),
                                 crps = r[[1L]], log = r[[2L]], median = r[[3L]], crps_ahead = number4(crps),
                                 crps_word = word(crps, "crps"), median_ahead = number4(median),
                                 median_word = word(median, "median")))
  }
  show(out)
  say("The two parts of `reference`: errors with the right and with the wrong theory")
  part <- expand.grid(index = c("crps", "log", "median"), theory = c("right", "wrong"), stringsAsFactors = FALSE)
  parts <- vapply(sets, function(i) mapply(function(k, o) rate4("reference", k, i, o), part$index, part$theory),
                  numeric(6L))
  show(cbind(part, parts))
  expected <- apply(SIZES[c("crps", "log", "wrong_crps", "wrong_log"), , , drop = FALSE], c(1L, 3L), mean)
  say("Simulated expected skill over all cells, smallest and largest. right:",
      number_range(expected[1L, ]), "(CRPS),", number_range(expected[2L, ]), "(log); wrong:",
      number_range(expected[3L, ]), "(CRPS),", number_range(expected[4L, ]), "(log)")
  above <- function(j) some(paste0(GUIDE$shape, " ", GUIDE$tau, " n ", GUIDE$n)[expected[j, ] > 0])
  say("Cells in which that of `wrong` is above 0: CRPS,", above(3L), "; log,", above(4L))
  size <- vapply(seq_len(nrow(GUIDE)), size4, numeric(4L))
  pool <- function(i) c(mean(size[3L, i]), sqrt(sum(size[4L, i]^2)) / length(i))
  say("Size: typical error of the mean skill of a right theory, as a share of its expected skill without gross errors")
  sizes <- do.call(rbind, lapply(names(sets), function(name) {
    i <- sets[[name]]
    x <- pool(i)
    data.frame(shapes = name, crps = mean(size[1L, i]), log = mean(size[2L, i]), crps_ahead = number4(x),
               crps_word = if (name == "normal") "control" else word4(x, pool(sets$normal), 0))
  }))
  show(sizes)
  say("Share of programs in which one row decides the sign of the mean skill of a right theory: CRPS, log")
  show(data.frame(shapes = names(sets), t(vapply(sets, function(i)
    rowMeans(SIZES[c("flip_crps", "flip_log"), , i, drop = FALSE]), numeric(2L)))))
  decide4(out, sizes)
}
number_range <- function(x) paste(formatC(range(x), format = "f", digits = 3), collapse = " to ")
# The branch of rule 4, in the words of the protocol
decide4 <- function(out, sizes) {
  word <- function(setting, shapes, what) out[out$setting == setting & out$shapes %in% shapes, what]
  shapes <- word("pair", EXTREME, "crps_word")
  ahead <- list("the CRPS" = EXTREME[shapes == "better"], "the log score" = EXTREME[shapes == "worse"])
  often <- lengths(ahead) >= 2L
  one <- lengths(ahead) == 1L
  limited <- if (any(one)) some(paste0("limited to `", unlist(ahead[one]), "`: ", names(ahead)[one]))
  general <- if (any(often)) paste("general advice: compare two commitments by", names(ahead)[often])
  pair <- if (any(often | one)) some(c(general, limited)) else "no advice, only the limit of statement 6"
  median <- c(word("pair", "extreme", "median_word"), word("reference", "extreme", "median_word"))
  keep <- any(startsWith(median, "better")) && !any(startsWith(median, "worse"))
  list(pair = pair, pair_word = word("pair", "extreme", "crps_word"),
       sign = word("reference", "extreme", "crps_word"), size = sizes$crps_word[sizes$shapes == "extreme"],
       median = median, median_text = if (keep) "the advice to report it stays" else "a description, no advice")
}

rule5 <- function() {
  say("\nRule 5. Power: a right theory against one that is off by .4 predictive SDs. Share of programs with p < .05",
      "for the right one")
  one <- function(m) cbind(get17(V, paste0(m, ".b"), "better"), test = m)
  d <- do.call(rbind, lapply(c("crps", "log", "ranks", "signs"), one))
  d$condition <- condition(d)
  d$value <- round(d$value, 3)
  show(wide17v(d[c("condition", "rho", "tau", "n", "test", "value")], c("condition", "rho", "tau", "n"), "test"))
  p <- get17(V, "power_crps_log", "better")
  p <- p[p$arm == "shape", ]
  more <- p$value - 2 * p$mc_se > .05
  less <- p$value + 2 * p$mc_se < -.05
  extreme <- p$shape %in% EXTREME
  say("CRPS more than .05 above the log score:", sum(more & extreme), "of", sum(extreme), "cells with extreme results,",
      sum(more & !extreme), "of", sum(!extreme), "others. More than .05 below:", sum(less & extreme), "and",
      sum(less & !extreme))
  rank_wins <- function(m) {                        # a rank test ahead of both t tests, and with its level kept
    v <- function(k) get17(V, paste0(k, ".b"), "better")
    use <- v(m)$arm == "shape" & v(m)$shape %in% EXTREME
    ahead <- v(m)$value - pmax(v("crps")$value, v("log")$value) > .05
    e <- get17(V, m, "equal")
    mean(ahead[use]) >= .5 && !any(e$value - 2 * e$mc_se > LIMIT)
  }
  ranks <- vapply(c(ranks = "ranks", signs = "signs"), rank_wins, NA)
  say("Rank tests more than .05 ahead of both in at least half of the cells with extreme results, at or below", LIMIT,
      "for equal errors:", some(names(ranks)[ranks]))
  c(gain = mean(more[extreme]) >= .5, cost = any(less[p$shape == "normal"]), ranks = any(ranks))
}

# Rule 6. Checks on a right theory. Rates above chance: more than .05 (blames), less (does not blame), or not settled
BLAME <- c("blames", "not settled", "does not blame")
above_chance <- function(d) {                       # d: value, mc_se, and a key of the control
  i <- control_of(d, d$key)
  d$chance <- d$value[i]
  d$above <- d$value - d$chance
  half <- 2 * sqrt(d$mc_se^2 + d$mc_se[i]^2)
  d$word <- ifelse(d$above - half > .05, "blames", ifelse(d$above + half < .05, "does not blame", "not settled"))
  d$most <- d$above + half
  d$condition <- condition(d)
  d[!is.na(i) & i != seq_len(nrow(d)), ]
}
rule6 <- function() {
  say("\nRule 6. Checks on a RIGHT theory. Share of programs with a finding")
  k <- K
  k$rule <- k$measure
  k$key <- paste(k$tau, k$n, k$arm == "shared", k$rule)
  d <- above_chance(k)
  say("6a. Findings about the commitment (part B, all programs). any: at least one of the five. * blames: more than",
      ".05 above chance, by two Monte Carlo SEs. ? not settled. Rates missing outside `shared`:", LOST)
  d$cell <- paste0(formatC(d$value, format = "f", digits = 3), c("*", "?", " ")[match(d$word, BLAME)])
  id <- c("condition", "rho", "tau", "n")
  six <- c(ON_THEORY, "any")
  show(wide17v(d[d$rule %in% six, c(id, "rule", "cell")], id, "rule"))
  say("Chance: normal effects and right SEs")
  f <- k[control17(k) & k$scale == "d", ]
  f$cell <- formatC(f$value, format = "f", digits = 3)
  f$shared <- f$arm == "shared"
  show(wide17v(f[f$rule %in% six, c("shared", "tau", "n", "rule", "cell")], c("shared", "tau", "n"), "rule"))
  a <- d[d$rule %in% ON_THEORY & d$word == "blames", ]
  open <- setdiff(d$rule[d$rule %in% ON_THEORY & d$word == "not settled"], a$rule)
  say("6b. `coverage_wide`: share of programs with a WARNING on a right theory")
  w <- k[k$rule == "warned", ]
  w$condition <- condition(w)
  w$word <- judge(w$value, w$mc_se, 0, 0)
  w$most <- w$value + 2 * w$mc_se
  show(utils::head(w[order(-w$value), c(id, "value", "mc_se", "word")], 20L))
  say_words("By condition:", w, WORDS[-2L])
  cell <- function(x) do.call(paste, x[id])
  blamed <- cell(w) %in% cell(a[a$rule == "coverage_wide", ])
  other <- C[C$rule %in% paste0("warned.", ON_THEORY[-5L]) & C$rate > 0, ]
  say("Other checks about the commitment that gave a warning in part C (none is expected):", some(unique(other$rule)))
  m <- C
  m$value <- m$rate
  m$key <- paste(m$tau, m$n, m$rule)
  m <- above_chance(m)
  say("Findings about the shared model, and the Shapiro-Wilk test of all residuals (part C). Marks as above")
  m$cell <- paste0(formatC(m$value, format = "f", digits = 2), c("*", "?", " ")[match(m$word, BLAME)])
  seen <- m[m$rule %in% c(paste0("found.", ON_MODEL), "shapiro"), ]
  seen$rule <- sub("found.", "", seen$rule, fixed = TRUE)
  show(wide17v(seen[c("condition", "tau", "n", "programs", "rule", "cell")], c("condition", "tau", "n", "programs"),
               "rule"))
  f <- C[control17(C) & C$scale == "d" & C$rule %in% c(paste0("found.", ON_MODEL), "shapiro"), ]
  f$cell <- round(f$rate, 3)
  say("Chance: normal effects and right SEs")
  show(wide17v(f[c("tau", "n", "rule", "cell")], c("tau", "n"), "rule"))
  x <- d[d$rule == "misled", ]
  say("6c. `pit_interpretation` says of a right theory that the result `points to a finding about the commitments`",
      "(part B). The ten largest rates")
  show(utils::head(x[order(-x$above), c(id, "value", "mc_se", "chance", "word")], 10L))
  say("The message misleads in", sum(x$word == "blames"), "of", nrow(x),
      "cells, not settled in", sum(x$word == "not settled"),
      "; largest excess over chance that is still possible:", round(max(x$most), 3))
  shape <- C[C$arm == "shape" & C$shape != "normal" & C$n == 20L, ]
  shape <- shape[shape$rule %in% c(paste0("found.", ON_MODEL), "shapiro"), ]
  works <- tapply(shape$rate - 2 * shape$mc_se >= .8, shape$rule, mean)
  say("6d. Share of the shape cells with 20 studies in which a check of the shared model or the Shapiro-Wilk test has",
      "a finding in at least .80 of programs, by two Monte Carlo SEs")
  show(data.frame(rule = names(works), share = as.vector(works)))
  list(blames = unique(a$rule), open = unique(open), warns = any(w$word == "fails" & blamed),
       holds = all(w$word == "holds"), rate = max(w$value), most = max(w$most), misled = any(x$word == "blames"),
       clear = all(x$word == "does not blame"), sees = names(works)[works >= .5])
}

rule7 <- function(r1, r2, r3) {
  say("\nRule 7. Raw correlations against Fisher z, the same samples")
  cell <- function(d) paste(d$rho, d$tau, d$size, d$scale)
  d <- r1[r1$arm == "correlation", ]
  rates <- rbind(r2[names(r3)], r3)
  rates <- rates[rates$arm == "correlation" & rates$score %in% c("crps", "log"), ]
  # Raw r: above the limit and above Fisher z. Fisher z: above the limit and above normal effects with right SEs.
  same <- paste(rates$rho, rates$tau, rates$size, rates$of, rates$score)
  z <- which(rates$scale == "z")[match(same, same[rates$scale == "z"])]
  against_z <- judge(rates$value, rates$mc_se, rates$value[z], rates$mc_se[z])
  rates$fails <- ifelse(rates$scale == "r", against_z, rates$word) == "fails"
  has <- function(f, of = unique(rates$of)) {
    vapply(cell(d), function(k) f(rates[cell(rates) == k & rates$of %in% of, ]), 0)
  }
  top <- function(x) max(x$value)
  d$miss <- has(top, KINDS)
  d$equal <- has(top, "equal")
  d$side <- has(top, "side")
  skill <- get17(S, "skill_log", "right")
  i <- match(cell(d), cell(skill))
  j <- match(paste(d$rho, d$tau, d$size, "z"), cell(skill))
  d$skill <- skill$value[i]
  d$lost <- skill$value[j] - skill$value[i]
  half <- 2 * sqrt(skill$mc_se[i]^2 + skill$mc_se[j]^2)
  fails <- d$word == "outside" | has(function(x) sum(x$fails)) > 0 | d$lost - half > .02
  holds <- d$word == "passes" & has(function(x) sum(x$word != "holds")) == 0 & d$lost + half < .02
  d$result <- ifelse(fails, "fails", ifelse(holds, "holds", "not settled"))
  d <- d[order(d$size, d$rho, d$tau, d$scale), ]
  names(d)[names(d) == "value"] <- "coverage"
  show(d[c("size", "rho", "tau", "scale", "coverage", "z2", "miss", "equal", "side", "skill", "lost", "result")])
  one <- function(scale, size) {
    w <- d$result[d$scale == scale & d$size == size]
    if (any(w == "fails")) "fails" else if (all(w == "holds")) "holds" else "not settled"
  }
  c(small = one("r", "small"), large = one("r", "large"), z_small = one("z", "small"), z_large = one("z", "large"))
}
# Rule 7b. Four references for correlations: is a reference on raw r as good as Fisher z?
rule7b <- function() {
  say("\nRule 7b. References for correlations: mean error of the forecast mean (in r), and log score per result on the",
      "scale of r minus that of Fisher z")
  pick <- function(what) REF[REF$measure == what, ]
  z <- pick("error.fisher")
  z_log <- pick("log.fisher")
  d <- z[c("size", "rho", "tau")]
  d$z_error <- number(z)
  d$z_log <- 0
  # near: the mean error is not shown to be larger. close: the log score is not lower by more than .02 (as it is)
  near <- close <- NULL
  for (k in c("random", "size", "uwls3")) {
    e <- pick(paste0("error.", k))
    l <- pick(paste0("log.", k))
    d[[paste0(k, "_error")]] <- number(e)
    d[[paste0(k, "_log")]] <- round(l$value - z_log$value, 4)
    near <- cbind(near, abs(e$value) - abs(z$value) <= 2 * sqrt(e$mc_se^2 + z$mc_se^2))
    close <- cbind(close, l$value - z_log$value > -.02)
  }
  show(d[order(d$size, d$rho, d$tau), names(d) != "z_log"])
  small <- z$size == "small"
  all_small <- function(ok) {
    some(c("random effects on r", "weights by sample size", "UWLS+3")[colSums(!ok[small, , drop = FALSE]) == 0])
  }
  list(both = all_small(near & close), error = all_small(near), log = all_small(close))
}
number <- function(d) sprintf("%.4f (%.4f)", d$value, d$mc_se)

rule8 <- function() {
  say("\nRule 8. Other forecasts of a new study from k earlier ones. Gains over the normal forecast (log score, and",
      "CRPS as a share of the normal CRPS), and 95% coverage")
  id <- c("shape", "tau", "k")
  pick <- function(rule) D[D$rule == rule, ]
  base <- pick("crps.normal")
  d <- data.frame(base[id], normal95 = pick("inside.normal")$rate)
  win <- lose <- logical(2L)
  for (j in 1:2) {
    name <- FORECASTS[j + 1L]
    log <- pick(paste0("gain.log.", name))
    crps <- pick(paste0("gain.crps.", name))
    d[[paste(name, "log")]] <- log$rate
    d[[paste(name, "crps")]] <- crps$rate / base$rate
    d[[paste(name, "95")]] <- pick(paste0("inside.", name))$rate
    up <- log$rate - 2 * log$mc_se > .02
    down <- log$rate + 2 * log$mc_se < -.02
    win[j] <- mean(up[log$shape %in% EXTREME]) >= .5
    lose[j] <- any(down[log$shape == "normal"])
  }
  show(d[order(d$tau, d$k), ])
  ok <- FORECASTS[-1L][win & !lose]
  say("Gains more than .02 (log score) in at least half of the cells with extreme results, and does not lose more than",
      "that with normal effects:", some(ok))
  ok
}
rule9 <- function() {
  d <- E
  d$condition <- paste0(d$shape, " effects, ", d$se, " SEs")
  free <- d$shape == "normal" & d$se == "right"
  key <- paste(d$tau, d$n, d$rule)
  i <- which(free)[match(key, key[free])]
  d$word <- judge(d$rate, d$mc_se, d$rate[i], d$mc_se[i])
  say("\nRule 9. qtp_progress(): tests of a stable effect at .05.",
      paste(vapply(WORDS, function(w) paste(w, sum(d$word == w)), ""), collapse = ", "), "of", nrow(d))
  mark <- c("*", "=", "?", " ")[match(d$word, WORDS)]
  d$cell <- paste0(formatC(d$rate, format = "f", digits = 3), mark)
  id <- c("shape", "se", "tau", "n", "programs")
  say("* fails, = above the limit but not above normal effects with right SEs, ? not settled")
  show(wide17v(d[c(id, "rule", "cell")], id, "rule"))
  say("Largest Monte Carlo SE:", round(max(d$mc_se), 4), ". Largest rate that is still possible (rate plus two SEs) by",
      "condition")
  d$most <- d$rate + 2 * d$mc_se
  show(stats::aggregate(most ~ condition, d, max))
  d
}

main <- function(d) d[d$arm != "correlation", ]
print_record <- function(r1, r2, r3, r4, r5, r6, r7, r7b, r8, r9) {
  part <- function(d, score, of) main(d)[main(d)$score == score & main(d)$of %in% of, ]
  say_words("1  95% coverage in the band .925 to .975:", main(r1), BAND)
  say_words("2  interval of the mean CRPS skill:", part(r2, "crps", KINDS))
  say_words("2  interval of the mean log skill:", part(r2, "log", KINDS))
  wide <- function(score) with(part(r2, score, "right"), paste(sum(too_wide), "of", length(too_wide)))
  say("2  too wide for a right theory (miss rate below .025): CRPS", wide("crps"), "cells, log", wide("log"), "cells")
  say_words("3a paired CRPS test, equal errors in turn:", part(r3, "crps", "equal"))
  say_words("3a paired log test, equal errors in turn:", part(r3, "log", "equal"))
  say("3b one theory too low and one too high. `fails`: the test takes a side")
  say_words("   paired CRPS test:", part(r3, "crps", "side"))
  say_words("   paired log test:", part(r3, "log", "side"))
  say("4  in every branch: the words `which is robust` go for skill against the reference (statement 6)")
  say("4a two commitments, CRPS against log after a note:", r4$pair_word, ". Text:", r4$pair)
  say("4b against the reference, CRPS against log after a note: sign", r4$sign, "; size", r4$size)
  say("4c median against mean log skill after a note: two commitments,", r4$median[1L], "; against the reference,",
      r4$median[2L], ". Text:", r4$median_text)
  say("5  CRPS test more powerful with extreme results:", yes(r5[["gain"]]), "; less powerful with normal effects:",
      yes(r5[["cost"]]), "; a rank test beats both:", yes(r5[["ranks"]]))
  say("6a blames a right theory:", some(r6$blames), "; not settled:", some(r6$open))
  say("6b `coverage_wide` warns about a right theory that it blames in more than", LIMIT, "of programs:", yes(r6$warns),
      "; below the limit in all cells:", yes(r6$holds), "; largest rate", round(r6$rate, 3),
      ", largest rate that is still possible", round(r6$most, 3))
  say("6c the message about the commitments misleads:", yes(r6$misled), "; shown not to in all cells:", yes(r6$clear))
  say("6d finds the shape:", some(r6$sees))
  say("7  raw r, samples of 20 to 100:", r7[["small"]], "; of 100 to 400:", r7[["large"]], ". Fisher z:",
      r7[["z_small"]], "and", r7[["z_large"]])
  say("7b references on raw r that are as good as Fisher z in all cells with small samples:", r7b$both,
      ". By the mean error alone:", r7b$error, "; by the log score alone:", r7b$log)
  say("8  better forecast with extreme results:", some(r8))
  say_words("9  qtp_progress() tests of a stable effect:", r9)
}
options(width = 200)
sink(file.path(dest, "verdict.txt"), split = TRUE)
valid <- print_gates()
r1 <- rule1()
r2 <- rule2()
r3 <- rule3()
r4 <- rule4()
r5 <- rule5()
r6 <- rule6()
r7 <- rule7(r1, r2, r3)
r7b <- rule7b()
r8 <- rule8()
r9 <- rule9()
say("\nRECORD:", if (!valid) "void")
if (valid) print_record(r1, r2, r3, r4, r5, r6, r7, r7b, r8, r9)
sink()
