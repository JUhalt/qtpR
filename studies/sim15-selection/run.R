# sim15-selection: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim15-selection/run.R OUT
# SIM15_WORKERS = number of worker processes (4 when it is not set).
# SIM15_TRY = blocks per cell (2 or more), for a test of the code with other programs and fewer cells.
# Writes to OUT: calculated.csv and exact.csv (part A), scores.csv, intervals.csv and rivals.csv (part B), checks.csv,
# cutoffs.csv and model.csv (part C), gate2.csv, times.csv and verdict.txt. Finished tasks are kept in OUT/blocks, so a
# stopped run goes on where it was. In times.csv `elapsed` belongs to the last start and `processor` to all tasks.
dest <- commandArgs(TRUE)[1L]
stopifnot(!is.na(dest))
dir.create(file.path(dest, "blocks"), showWarnings = FALSE, recursive = TRUE)
cores <- as.integer(Sys.getenv("SIM15_WORKERS", "4"))
TRY <- as.integer(Sys.getenv("SIM15_TRY", "0"))
stopifnot(cores >= 1L, TRY != 1L)
START <- if (TRY) 16e7 else 15e7                    # seeds: START + 1e5 * cell + block
BLOCKS <- if (TRY) TRY else 60L                     # blocks per cell in part B
SIZE <- 100L                                        # programs per block that share their founding studies; as many
                                                    # again have founding studies of their own
PER <- if (TRY) 2L else 10L                         # programs per task in part C
R <- 6L                                             # relations per program
CRIT <- stats::qnorm(.975)

# ---- the design --------------------------------------------------------------------------------------------------

# mu: true mean; w: probability that a nonsignificant study is published; n: published later studies per relation
cells <- function(...) expand.grid(..., stringsAsFactors = FALSE)
MU <- c(0, .1, .2, .3)
CELL <- rbind(
  cbind(arm = "size", cells(mu = MU, w = c(.5, .2, .05), n = c(5L, 10L, 20L, 40L), tau = .1, sides = 1L)),
  cbind(arm = "tau", cells(mu = c(.1, .3), w = .2, n = c(10L, 20L), tau = c(0, .2), sides = 1L)),
  cbind(arm = "two-sided", cells(mu = c(0, .1), w = c(.2, .05), n = 20L, tau = .1, sides = 2L)),
  cbind(arm = "growth", cells(mu = c(.1, .3), w = c(.5, .2, .05), n = 20L, tau = .1, sides = 1L)),
  cbind(arm = "size", cells(mu = MU, w = .8, n = c(10L, 20L, 40L), tau = .1, sides = 1L)))
NUMBER <- 98e6 + 15e7                               # seeds of the calculation: NUMBER + number of the cell, always the
                                                    # same, so that the calculated signs do not change
CELL$cell <- seq_len(nrow(CELL))
if (TRY) CELL <- CELL[CELL$n <= 20L, ]

# Part C. programs: these get the checks for selection. package: so many of them also go through qtp_check() with a
# right theory. other: so many with the other commitments. w = 1: no selection, for the chance rates.
seen <- CELL[CELL$arm %in% c("size", "growth") & CELL$n %in% c(10L, 20L) & CELL$w != .8, names(CELL) != "cell"]
in_table <- seen$arm == "size" & seen$n == 20L      # the cells of the table with all checks
seen$programs <- 200L
seen$package <- ifelse(seen$w >= .2, 150L, ifelse(in_table, 100L, 0L))
seen$other <- ifelse(seen$w == .2 & seen$mu %in% c(.1, .3) & in_table, 100L, 0L)
LAYOUT <- data.frame(arm = c("size", "size", "growth"), n = c(10L, 20L, 20L))
chance <- function(mu, package, other)
  data.frame(arm = LAYOUT$arm, mu = mu, w = 1, n = LAYOUT$n, tau = .1, sides = 1L, programs = 2000L,
             package = package, other = other)
SEEN <- rbind(seen, chance(.2, 400L, c(0L, 100L, 0L)), chance(0, 0L, 0L), chance(.1, 0L, 0L), chance(.3, 0L, 0L))
# CUT: programs without selection, with their own seeds, that set the cut-off of the selection model
CUT <- cbind(cells(layout = 1:3, mu = MU), programs = 2000L)
if (TRY) {
  CUT$programs <- 100L
  SEEN <- SEEN[SEEN$w == 1 | SEEN$w == .2 & SEEN$mu %in% c(.1, .3), ]
  few <- TRY * ifelse(SEEN$w == 1, 10L, 2L)
  for (k in c("programs", "package", "other")) SEEN[[k]] <- pmin(SEEN[[k]], few)
}
CUT_PER <- 100L                                     # programs per task
rownames(CELL) <- rownames(SEEN) <- NULL

EXACT <- cells(mu = MU, w = c(.8, .5, .2, .05), sides = 1:2, setting = 1:5, F = c(FALSE, TRUE), R = c(FALSE, TRUE),
               T = c(FALSE, TRUE), k = c(5, 20))
SETTINGS <- data.frame(s = c(.10, .05, .15, .10, .10), tau = c(.1, .1, .1, 0, .2))
EXACT <- cbind(EXACT, SETTINGS[EXACT$setting, ])
EXACT <- EXACT[EXACT$sides == 1L | EXACT$mu < .15, setdiff(names(EXACT), "setting")]
if (TRY) EXACT <- EXACT[seq(7L, nrow(EXACT), by = 64L), ]
rownames(EXACT) <- NULL

high <- function(mu) if (mu == 0) .2 else 1.4 * mu  # the value of a theory that promises too much

# ---- part A: exact results for a known tau and equal SEs ---------------------------------------------------------

# One study that was done: y ~ N(mu, v), v = s^2 + tau^2. It is published when significant, otherwise with probability
# w. rate: share of studies that are published. lambda, second, kappa: mean, mean square and variance of
# z = (y - mu) / sqrt(v) in published studies. off, off2: mean and mean square of z in studies that are not published.
pick15 <- function(mu, s, tau, w, sides = 1L) {
  v <- s^2 + tau^2
  a <- (CRIT * s - mu) / sqrt(v)
  b <- if (sides == 2L) (-CRIT * s - mu) / sqrt(v) else -Inf
  power <- stats::pnorm(a, lower.tail = FALSE) + stats::pnorm(b)
  rate <- w + (1 - w) * power
  lambda <- (1 - w) * (stats::dnorm(a) - stats::dnorm(b)) / rate
  low <- if (sides == 2L) b * stats::dnorm(b) else 0
  second <- 1 + (1 - w) * (a * stats::dnorm(a) - low) / rate
  list(mu = mu, s = s, v = v, w = w, a = a, b = b, power = power, rate = rate, lambda = lambda, second = second,
       kappa = second - lambda^2, off = -lambda * rate / (1 - rate), off2 = (1 - rate * second) / (1 - rate))
}

# P(z > q) and E(z; z > q) of a published study
tail15 <- function(p, q) {
  sig0 <- stats::pnorm(pmax(q, p$a), lower.tail = FALSE) + pmax(0, stats::pnorm(p$b) - stats::pnorm(q))
  sig1 <- stats::dnorm(pmax(q, p$a)) + ifelse(q < p$b, stats::dnorm(q) - stats::dnorm(p$b), 0)
  list(p0 = (p$w * stats::pnorm(q, lower.tail = FALSE) + (1 - p$w) * sig0) / p$rate,
       p1 = (p$w * stats::dnorm(q) + (1 - p$w) * sig1) / p$rate)
}

STEP <- 5e-4
GRID <- STEP * c(0:4095, -4096:-1)                  # errors from -2 to 2, in the order that fft() needs
UP <- order(GRID)

# Probabilities on the grid of (y - mu) / k - shift for one published estimate y
mass15 <- function(p, k = 1, shift = 0) {
  above <- function(x) tail15(p, k * (x + shift) / sqrt(p$v))$p0
  above(GRID - STEP / 2) - above(GRID + STEP / 2)
}
# Law of the forecast error, test minus forecast, from the Fourier transforms of both
minus15 <- function(test, forecast) pmax(0, Re(stats::fft(test * Conj(forecast), inverse = TRUE)) / length(GRID))

# Scores of the forecast N(m, sd^2) when the forecast error y - m has the probabilities `mass`
score15 <- function(mass, sd) {
  upto <- cumsum(mass[UP])
  at <- function(x) stats::approx(GRID[UP] + STEP / 2, upto, x)$y
  z <- GRID / sd
  c(bias = sum(mass * GRID), coverage = at(CRIT * sd) - at(-CRIT * sd),
    crps = sum(mass * sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z))) - sd / sqrt(pi),
    log = -log(sd) - log(2 * pi) / 2 - sum(mass * z^2) / 2)
}

# Expected signed HQ (0 between the Wald limits) of commitments `delta` in published tests
hq15 <- function(p, delta) {
  cut <- function(l) ((delta / 2 + l * p$s^2 / delta) - p$mu) / sqrt(p$v)
  mean_of <- function(p0, p1) delta * ((p$mu - delta / 2) * p0 + sqrt(p$v) * p1) / p$s^2
  hi <- tail15(p, cut(log(19)))
  lo <- tail15(p, cut(-log(19)))
  up <- delta > 0
  above <- mean_of(ifelse(up, hi$p0, lo$p0), ifelse(up, hi$p1, lo$p1))
  below <- mean_of(1 - ifelse(up, lo$p0, hi$p0), p$lambda - ifelse(up, lo$p1, hi$p1))
  ifelse(delta == 0, 0, above + below)
}

# All commitments for one setting. F, R, T: selection acts on the founding study, on the later studies of the
# reference, and on the test. k: number of earlier estimates in the reference. Columns with "long" use the tau that
# qtp() estimates from very many published studies instead of the true one.
exact15 <- function(g) {
  part <- function(on) pick15(g$mu, g$s, g$tau, if (on) g$w else 1, g$sides)
  f <- part(g$F)
  r <- part(g$R)
  t <- part(g$T)
  k <- g$k
  founder <- mass15(f)
  some <- founder > 1e-13
  hq_first <- sum(founder[some] * hq15(t, g$mu + GRID[some]))
  test <- stats::fft(mass15(t))
  later <- stats::fft(mass15(r, k))                 # one later study in a reference of k studies
  own_reference <- stats::fft(mass15(f, k)) * later^(k - 1)
  same <- g$R == g$T                                # only then the long record has one tau
  v_long <- max(g$s^2, t$kappa * t$v)
  one <- function(kind) {
    delta <- switch(kind, right = g$mu, high = high(g$mu), NA)
    law <- if (is.na(delta)) minus15(test, stats::fft(founder)) else mass15(t, 1, delta - g$mu)
    law_ref <- minus15(test, if (kind == "first") own_reference else later^k)
    skills <- function(v) {                         # scores of the commitment, and skill, for the variance v
      x <- score15(law, sqrt(switch(kind, first = 2 * v, provided = v + g$s^2, v)))
      y <- score15(law_ref, sqrt(v * (1 + 1 / k)))
      c(x, skill_crps = y[["crps"]] - x[["crps"]], skill_log = x[["log"]] - y[["log"]])
    }
    long <- if (same) skills(v_long) else rep(NA_real_, 6L)
    data.frame(g, row.names = NULL, commitment = kind, power = t$power,
               inflation = sqrt(t$v) * pick15(g$mu, g$s, g$tau, g$w, g$sides)$lambda, as.list(skills(t$v)),
               hq = if (is.na(delta)) hq_first else hq15(t, delta),
               tau_long = if (same) sqrt(v_long - g$s^2) else NA_real_, coverage_long = long[[2L]],
               skill_crps_long = long[[5L]], skill_log_long = long[[6L]])
  }
  do.call(rbind, lapply(c("first", "provided", "right", "high"), one))
}

# ---- part A: published against complete record, a right theory ---------------------------------------------------

EVEN <- .05 + (seq_len(200L) - .5) / 200 * .1       # 200 equally likely SEs of the design, before selection

# Only the founding study is selected, and it is not in the data ("provided"): change of the log score, and with it of
# the log skill, for a known tau and the SEs of the design. error: the mean error of the commitment. Sums over the SEs
# of the founding study, and means over the SEs and years of the tests.
founder15 <- function(g) {
  factors <- factor15(g)
  p <- pick15(g$mu, EVEN * factors[1L], g$tau, g$w, g$sides)
  share <- p$rate / sum(p$rate)                     # published founding studies have smaller SEs
  test <- as.vector(outer(EVEN, factors[-1L]))^2 + g$tau^2                     # variances of the later studies
  score <- function(second) vapply(seq_along(EVEN), function(i) {
    sd2 <- test + p$s[i]^2
    mean(-log(sd2) / 2 - (test + second[i] * p$v[i]) / sd2 / 2)
  }, 0)
  c(change = sum(share * score(p$second)) - mean(score(rep(1, length(EVEN)))),
    error = sum(share * sqrt(p$v) * p$lambda))
}
# Later studies with the SEs of the design. done: mean number of studies done until n are published. error: mean error
# of a right theory on the published record. Both do not depend on how tau is estimated.
later15 <- function(g) {
  p <- lapply(factor15(g)[-1L], function(f) pick15(g$mu, EVEN * f, g$tau, g$w, g$sides))
  c(done = sum(vapply(p, function(x) 1 / mean(x$rate), 0)),
    error = mean(vapply(p, function(x) sum(x$rate * sqrt(x$v) * x$lambda) / sum(x$rate), 0)))
}
# Skill of a right theory on the three records of the same programs: total difference and selection part, one row per
# program. The scores use `tau`, or the estimated tau when it is NULL.
parts15 <- function(g, programs, tau) {
  x <- records15(g, programs, shared = FALSE)
  k <- commitment15(x, arm15("right L"), g)
  skill <- lapply(c(L = "L", same = "0", C = "C"), function(r)
    program15(forecast15(x$later[[r]], tau), k)[, c("skill_crps", "skill_log")])
  cbind(total = skill$L - skill$C, selection = skill$L - skill$same)
}
CALCULATED <- 4000L                                 # programs per cell for the calculated differences
CLOSE <- c(log = .02, crps = .001, z2 = .01)        # a smaller calculated difference is taken as close to 0
sign15 <- function(x, name) if (abs(x) < CLOSE[[name]]) 0 else sign(x)

# The calculated differences for a right theory: the true tau is known, and the SEs are those of the design. There is no
# closed form with mixed SEs, so they are means over programs. selection: published record minus as many studies without
# selection. length: these minus the complete record.
# For s = .10: power, kappa, the TQ values, and z2, the mean squared z in a very long published record, where
# s^2 + tau^2 is estimated as kappa * v, or as s^2 when that is larger.
calculated15 <- function(l) {
  g <- CELL[l, ]
  set.seed(NUMBER + g$cell, kind = "L'Ecuyer-CMRG")
  parts <- do.call(rbind, replicate(CALCULATED / 500L, parts15(g, 500L, g$tau), simplify = FALSE))
  m <- colMeans(parts)
  se <- apply(parts, 2L, stats::sd) / sqrt(nrow(parts))
  p <- pick15(g$mu, .1, g$tau, g$w, g$sides)
  z2 <- p$second * p$v / max(p$s^2, p$kappa * p$v)
  all <- pick15(g$mu, .1, g$tau, 1, g$sides)
  tq <- function(p) if (g$mu == 0) 0 else R * g$n * p$s^2 * hq15(p, g$mu)      # TQ if all R * n studies were like p
  range <- c(.05, .15) * factor15(g)[1L]            # SEs of the founding study
  founder <- founder15(g)
  later <- later15(g)
  data.frame(g, power = p$power, done = later[["done"]],
             log_total = m[[2L]], log_total_se = se[[2L]], log_selection = m[[4L]], log_selection_se = se[[4L]],
             log_length = m[[2L]] - m[[4L]], log_sign = sign15(m[[2L]], "log"),
             log_selection_sign = sign15(m[[4L]], "log"),
             crps_total = m[[1L]], crps_total_se = se[[1L]], crps_selection = m[[3L]], crps_selection_se = se[[3L]],
             crps_length = m[[1L]] - m[[3L]], crps_sign = sign15(m[[1L]], "crps"),
             crps_selection_sign = sign15(m[[3L]], "crps"),
             tq_published = tq(p), tq_same = tq(all), tq_complete = tq(all) / p$rate,
             kappa = p$kappa, spread = p$kappa * p$v / p$s^2, z2 = z2, z2_sign = sign15(z2 - 1, "z2"),
             low_power = min(1, max(0, (range[2L] - g$mu / CRIT) / diff(range))),
             founder_change = founder[["change"]], founder_error = founder[["error"]],
             published_error = later[["error"]], row.names = NULL)
}

# For gate 2: equal SEs and a known tau. Log skill of a fixed theory with the error e (in units of sqrt(v)), summed over
# the studies 2 to N of a relation, when N studies were done until n were published. The last one is published, and the
# n - 1 other published ones have random places among the first N - 1.
sum_log15 <- function(N, n, p, e = 0) {
  k <- seq_len(N - 1L)                              # number of earlier studies
  q <- (n - 1) / (N - 1)                            # share of published studies among the first N - 1
  off <- if (N == n) c(0, 0) else c(p$off, p$off2)
  m1 <- q * p$lambda + (1 - q) * off[1L]
  m2 <- q * p$second + (1 - q) * off[2L]
  pairs <- c((n - 1) * (n - 2), 2 * (n - 1) * (N - n), (N - n) * (N - n - 1)) / ((N - 1) * (N - 2))
  product <- sum(pairs * c(p$lambda^2, p$lambda * off[1L], off[1L]^2))         # mean product of two studies
  reference <- m2 / k + (k - 1) / k * product       # mean square of the reference
  last <- k == N - 1L
  test1 <- ifelse(last, p$lambda, m1)
  test2 <- ifelse(last, p$second, m2)
  cross <- ifelse(last, p$lambda * m1, product)
  own <- test2 - 2 * e * test1 + e^2
  sum(log(1 + 1 / k) / 2 - own / 2 + (test2 - 2 * cross + reference) / 2 / (1 + 1 / k))
}
# Mean over the scored studies of a program when the sum over a relation with N studies has the mean f(N). N has a
# negative binomial distribution. The other relations of the program together have M studies.
over_program15 <- function(f, n, rate) {
  largest <- function(n) n + stats::qnbinom(1 - 1e-12, n, rate)
  N <- n:largest(n)
  others <- (R - 1L) * n
  M <- others:largest(others)
  p_M <- stats::dnbinom(M - others, others, rate)
  inverse <- vapply(N, function(x) sum(p_M / (x + M - R)), 0)
  R * sum(stats::dnbinom(N - n, n, rate) * vapply(N, f, 0) * inverse)
}

# ---- gate 1: closed forms against numerical integration, proved statements against the grid ----------------------

SETTING <- cells(mu = c(0, .1, .3), s = c(.05, .15), tau = c(0, .1), w = c(.5, .05), sides = 1:2)
if (TRY) SETTING <- SETTING[c(5L, 20L, 34L), ]
worst <- function(...) max(abs(c(...)))

# Integrals over the density of a published estimate, in pieces, because it jumps at the critical values
integral15 <- function(g, p) {
  sd <- sqrt(p$v)
  density <- function(y) {
    significant <- y > CRIT * g$s | (g$sides == 2L & y < -CRIT * g$s)
    ifelse(significant, 1, g$w) * stats::dnorm(y, g$mu, sd) / p$rate
  }
  function(f, more = NULL) {
    ends <- g$mu + c(-10, 10) * sd
    x <- sort(unique(c(ends, c(-1, 1) * CRIT * g$s, more)))
    x <- x[x >= ends[1L] & x <= ends[2L]]
    piece <- function(j)
      stats::integrate(function(y) f(y) * density(y), x[j - 1L], x[j], rel.tol = 1e-10, abs.tol = 1e-13)$value
    sum(vapply(seq_along(x)[-1L], piece, 0))
  }
}
gate1 <- function(i) {
  g <- SETTING[i, ]
  p <- pick15(g$mu, g$s, g$tau, g$w, g$sides)
  sd <- sqrt(p$v)
  int <- integral15(g, p)
  m <- int(identity)
  d <- g$mu + .07                                   # a theory with an error of .07
  x <- score15(mass15(p, 1, .07), sd)
  lr <- function(y) {
    l <- d * (y - d / 2) / g$s^2
    ifelse(abs(l) >= log(19), l, 0)
  }
  at <- function(F, R, T, column = "skill_log") {
    e <- exact15(data.frame(g, F = F, R = R, T = T, k = 5))
    stats::setNames(e[[column]], e$commitment)
  }
  zero <- at(FALSE, FALSE, FALSE)
  founder <- at(TRUE, FALSE, FALSE)
  all <- at(TRUE, TRUE, TRUE)
  e <- c(0, high(g$mu) - g$mu) / sd                 # errors of the right and of the high theory
  long <- if (p$kappa * p$v < g$s^2) 0 else at(TRUE, TRUE, TRUE, "skill_log_long")[c("first", "right", "high")] -
    c(log(1.2 / 2) / 2, log(1.2) / 2 - (p$lambda - e)^2 / 2 / p$kappa)
  power <- if (g$sides == 2L) 0 else vapply(c(.5, .8, .95), function(level) {  # must not be negative
    q <- stats::qnorm(.5 + level / 2)
    min(0, (tail15(p, -q)$p0 - tail15(p, q)$p0 - level) * (p$power - .5))
  }, 0)
  c(moments = worst(int(function(y) 1) - 1, m - g$mu - sd * p$lambda, int(function(y) (y - m)^2) - p$v * p$kappa),
    crps = worst(int(function(y) normal_crps(y, d, sd)) - x[["crps"]]),
    coverage = worst(int(function(y) abs(y - d) <= CRIT * sd, d + c(-1, 1) * CRIT * sd) - x[["coverage"]]),
    hq = worst(int(lr, d / 2 + c(-1, 1) * log(19) * g$s^2 / d) - hq15(p, d)),
    founder = worst(founder[["first"]] - zero[["first"]] + (p$second - 1) / 2 * (1 / 2 - 1 / 30)),
    uniform = worst(all[["first"]] - log(1.2 / 2) / 2, zero[["first"]] - log(1.2 / 2) / 2),
    theory = worst(all[c("right", "high")] - log(1.2) / 2 + (p$lambda - e)^2 / 2),
    long = worst(long), power = worst(power))
}

# ---- part B: programs scored as qtp() does it --------------------------------------------------------------------

# New studies are done for every place of a record until one is published. factor: SE factor of each place.
# y, s: the published study of each place. done: all studies, in the order in which they were done at their place.
draw15 <- function(factor, g, w, se = c(.05, .15)) {
  y <- s <- numeric(length(factor))
  open <- seq_along(factor)
  rounds <- list()
  while (length(open)) {
    u <- stats::runif(length(open), se[1L], se[2L]) * factor[open]
    x <- stats::rnorm(length(open), g$mu, sqrt(u^2 + g$tau^2))
    keep <- x > CRIT * u | (g$sides == 2L & x < -CRIT * u) | stats::runif(length(open)) < w
    rounds[[length(rounds) + 1L]] <- data.frame(place = open, y = x, s = u)
    y[open[keep]] <- x[keep]
    s[open[keep]] <- u[keep]
    open <- open[!keep]
  }
  list(y = y, s = s, done = do.call(rbind, rounds))
}
years15 <- function(g) {                            # years of the founding study and of the published later ones
  if (g$arm == "growth") as.integer(round(seq(1980, 2010, length.out = g$n + 1L))) else 1980L + 0:g$n
}
factor15 <- function(g) if (g$arm == "growth") 1.05^(-(years15(g) - 1995) / 2) else rep(1, g$n + 1L)

# A record: the studies of each relation in order of time. The first `relations` places are the first year, and so on.
record15 <- function(place, y, s, relations) {
  relation <- (place - 1L) %% relations + 1L
  o <- order(relation, place)                       # studies at the same place keep their order
  list(y = y[o], s = s[o], relation = relation[o])
}
# The studies of `programs` programs. Founding studies: F selected, 0 not selected. Later studies: L published with
# selection, 0 the same number without selection, C complete (all that were done until those of L were published).
records15 <- function(g, programs, shared = TRUE, se = c(.05, .15)) {
  factors <- factor15(g)
  sets <- if (shared) 1L else programs              # shared: all programs have the same founding studies
  relations <- R * programs
  founders <- lapply(c(F = g$w, `0` = 1), function(w) {
    d <- draw15(rep(factors[1L], R * sets), g, w, se)
    list(y = rep(d$y, times = programs / sets), s = rep(d$s, times = programs / sets))
  })
  draw_later <- function(w) draw15(rep(factors[-1L], each = relations), g, w, se)
  l <- draw_later(g$w)
  o <- draw_later(1)
  later <- list(L = record15(seq_along(l$y), l$y, l$s, relations),
                `0` = record15(seq_along(o$y), o$y, o$s, relations),
                C = record15(l$done$place, l$done$y, l$done$s, relations))
  list(founders = founders, later = later)
}

# The arms: which commitment is scored on which record. Two letters: founding study, later studies.
ARMS <- rbind(cells(record = c("FL", "F0", "0L", "00", "FC"), commitment = c("first", "provided")),
              cells(record = c("L", "0", "C"), commitment = c("right", "high")))
arm_names <- paste(ARMS$commitment, ARMS$record)
arm15 <- function(name) ARMS[match(name, arm_names), ]
later_as <- function(name, to) sub(".$", to, name)  # the same commitments on another record of later studies

# The studies that are in the data. The founding study belongs to them only for the commitment "first".
used15 <- function(a) if (a$commitment == "first") a$record else sub("^.*(.)$", "\\1", a$record)
data15 <- function(x, used) {
  if (nchar(used) == 1L) return(x$later[[used]])
  f <- x$founders[[substr(used, 1L, 1L)]]
  d <- x$later[[substr(used, 2L, 2L)]]
  relation <- c(seq_along(f$y), d$relation)
  o <- order(relation)
  list(y = c(f$y, d$y)[o], s = c(f$s, d$s)[o], relation = relation[o])
}
# One commitment per relation. share: 1 when tau is part of its uncertainty. own: its study is in the data.
commitment15 <- function(x, a, g) {
  own <- a$commitment == "first"
  if (own || a$commitment == "provided") {
    f <- x$founders[[substr(a$record, 1L, 1L)]]
    return(list(delta = f$y, delta_se = f$s, share = as.numeric(own), own = own))
  }
  relations <- length(x$founders[[1L]]$y)
  value <- if (a$commitment == "right") g$mu else high(g$mu)
  list(delta = rep(value, relations), delta_se = numeric(relations), share = 0, own = FALSE)
}

# CRPS and log score of the forecasts N(mean, sd^2)
both_scores15 <- function(y, mean, sd) {
  z <- (y - mean) / sd
  log_phi <- -z^2 / 2 - log(2 * pi) / 2
  list(z = z, crps = sd * (z * (2 * stats::pnorm(z) - 1) + 2 * exp(log_phi) - 1 / sqrt(pi)), log = log_phi - log(sd))
}
# Adds to a record what does not depend on the commitment: tau (DerSimonian-Laird from all studies of the relation, as
# with tau = "relation", or the value given), and the scores of the reference from the earlier studies.
forecast15 <- function(d, tau = NULL) {
  at <- d$relation
  n <- tabulate(at)
  w <- 1 / d$s^2
  total <- rowsum(cbind(w, w * d$y, w^2), at)
  W <- total[, 1L]
  q <- rowsum(w * (d$y - (total[, 2L] / W)[at])^2, at)[, 1L]
  t2 <- if (is.null(tau)) pmax(0, (q - (n - 1)) / (W - total[, 3L] / W)) else rep(tau^2, length(n))
  d$t2 <- t2[at]
  d$v <- d$s^2 + d$t2
  first <- which(!duplicated(at))
  before <- function(x) {                           # sum over the earlier studies of the same relation
    sums <- cumsum(x) - x
    sums - sums[first][at]
  }
  d$later <- !(seq_along(at) %in% first)
  precision <- before(1 / d$v)[d$later]
  mean <- before(d$y / d$v)[d$later] / precision
  d$reference <- both_scores15(d$y[d$later], mean, sqrt(d$v[d$later] + 1 / precision))
  d
}
# Scores of the programs of one arm: means over the studies of R relations, and the SE of the mean skill (one row per
# source). tq is a sum, tq_each the same per study. The first study of a relation has no reference and so no skill.
program15 <- function(d, k) {
  at <- d$relation
  delta <- k$delta[at]
  own <- both_scores15(d$y, delta, sqrt(d$v + k$delta_se[at]^2 + k$share * d$t2))
  lr <- delta * (d$y - delta / 2) / d$s^2           # log likelihood ratio against 0
  hq <- ifelse(abs(lr) >= log(19), lr, 0)
  rows <- cbind(error = d$y - delta, z = own$z, z2 = own$z^2, coverage = abs(own$z) <= CRIT, crps = own$crps,
                log = own$log, hq = hq, tq_each = hq * d$s^2, lr = lr)
  skill <- cbind(skill_crps = d$reference$crps - own$crps[d$later], skill_log = own$log[d$later] - d$reference$log)
  program <- (at - 1L) %/% R + 1L
  tested <- d$later | !k$own                        # a founding study in the data is no test
  n <- tabulate(program[tested])
  m <- tabulate(program[d$later])
  total <- rowsum(rows[tested, ], program[tested])
  sums <- rowsum(skill, program[d$later])
  squares <- rowsum(skill^2, program[d$later])
  se <- sqrt(pmax(squares - sums^2 / m, 0) / (m - 1) / m)
  cbind(total / n, sums / m, tq = total[, "tq_each"], studies = n, se_crps = se[, 1L], se_log = se[, 2L], df = m - 1)
}
score_arms15 <- function(x, g, tau = NULL) {        # one table of programs per arm
  arms <- lapply(arm_names, arm15)
  used <- vapply(arms, used15, "")
  records <- lapply(stats::setNames(nm = unique(used)), function(u) forecast15(data15(x, u), tau))
  out <- Map(function(a, u) program15(records[[u]], commitment15(x, a, g)), arms, used)
  stats::setNames(out, arm_names)
}

MEANS <- c("error", "z", "z2", "coverage", "crps", "log", "skill_crps", "skill_log", "hq", "tq", "tq_each", "studies")
INDEX <- c("skill_crps", "skill_log", "tq")

# How often does the 95% interval of the mean skill miss the mean skill of the same commitments: on this record, on as
# many studies without selection, and on the complete record? better, worse: the interval lies above or below 0.
interval15 <- function(p, arm, score) {
  m <- p[[arm]]
  column <- paste0("skill_", score)
  est <- m[, column]
  half <- stats::qt(.975, m[, "df"]) * m[, paste0("se_", score)]
  far <- function(record) {
    other <- p[[later_as(arm, record)]]
    if (is.null(other)) NA_real_ else mean(abs(est - mean(other[, column])) > half)
  }
  own <- abs(est - mean(est)) * sqrt(SIZE / (SIZE - 1))                        # this mean contains the program itself
  c(miss_record = mean(own > half), miss_same = far("0"), miss_complete = far("C"),
    better = mean(est - half > 0), worse = mean(est + half < 0))
}
blockB <- function(l, b) {
  g <- CELL[l, ]
  set.seed(START + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  # Programs with founding studies of their own: means over commitments of this kind
  p <- score_arms15(records15(g, SIZE, shared = FALSE), g)
  means <- vapply(p, function(m) colMeans(m[, MEANS]), numeric(length(MEANS)))
  # Which of two theories does an index put first on the same record? The share of programs with the right one first
  first <- vapply(c(L = "L", `0` = "0", C = "C"), function(r) {
    a <- p[[paste("right", r)]]
    h <- p[[paste("high", r)]]
    c(crps = mean(a[, "crps"] < h[, "crps"]), log = mean(a[, "log"] > h[, "log"]), lr = mean(a[, "lr"] > h[, "lr"]),
      tq = mean(a[, "tq"] > h[, "tq"]))
  }, numeric(4L))
  # Statement 2: TQ of a theory above 0 is never larger on the complete record than on the published one
  larger <- function(k) sum(p[[paste(k, "C")]][, "tq"] > p[[paste(k, "L")]][, "tq"] + 1e-9)
  broken <- larger("right") + larger("high")
  # The same statement for the error of a fixed theory: its mean on published records, and its rise from the complete
  # record, with the variances over programs (gate 7)
  error <- p[["right L"]][, "error"]
  rise <- error - p[["right C"]][, "error"]
  errors <- c(mean = mean(error), var = stats::var(error), rise = mean(rise), rise_var = stats::var(rise))
  # Programs that share their founding studies: the block mean is the expected skill of these commitments
  p <- score_arms15(records15(g, SIZE, shared = TRUE), g)
  same <- vapply(p, function(m) colMeans(m[, INDEX]), numeric(3L))
  rates <- vapply(arm_names, function(a) {
    c(crps = interval15(p, a, "crps"), log = interval15(p, a, "log"), positive = colMeans(p[[a]][, INDEX] > 0))
  }, numeric(13L))
  list(l = l, means = means, first = first, same = same, rates = rates, broken = broken, errors = errors)
}

# ---- part C: do the checks show the selection? -------------------------------------------------------------------

in_program <- function(d, p) which((d$relation - 1L) %/% R + 1L == p)

# Program p of an arm as a sheet for qtp(). The studies of a complete record get a year each.
sheet15 <- function(x, a, g, p) {
  d <- data15(x, used15(a))
  k <- commitment15(x, a, g)
  i <- in_program(d, p)
  relation <- d$relation[i]
  place <- seq_along(i) - match(relation, relation) + if (k$own) 0L else 1L    # 0 is the founding study
  year <- if (endsWith(a$record, "C")) 1980L + place else years15(g)[place + 1L]
  name <- paste0("r", (relation - 1L) %% R + 1L)
  fixed <- a$commitment %in% c("right", "high")
  out <- data.frame(relation = name, year = year, estimate = d$y[i], se = d$s[i], delta = k$delta[relation],
                    delta_se = k$delta_se[relation], metric = "d", anchor_year = 1980L,
                    source_id = paste0(name, "-", year), anchor_type = if (fixed) "theory_derived" else "historical",
                    anchor_id = if (k$own) paste0(name, "-1980") else "external")
  out <- out[order(place, relation), ]
  rownames(out) <- NULL
  out
}
fit15 <- function(sheet, commitment = "provided") {
  suppressWarnings(qtp(sheet, commitment = commitment, holdout = "later"))
}

# The one-step selection model that made the data: a mean and a tau for each relation and one weight for all. Minus log
# likelihood without its constant, or its gradient. q: R means, R logs of tau, and the log of the weight. member: 1 when
# a study (row) belongs to a relation (column).
loss15 <- function(q, y, s, relation, member, gradient = FALSE) {
  w <- exp(q[2L * R + 1L])
  t2 <- exp(2 * q[R + relation])
  v <- s^2 + t2
  e <- y - q[relation]
  u <- (q[relation] - CRIT * s) / sqrt(v)
  power <- stats::pnorm(u)
  share <- w + (1 - w) * power                      # share of studies like this one that are published
  hidden <- sum(y <= CRIT * s)                      # number of nonsignificant studies
  if (!gradient) return(sum(log(v) / 2 + e^2 / v / 2 + log(share)) - hidden * log(w))
  slope <- (1 - w) * stats::dnorm(u) / share
  c(crossprod(member, slope / sqrt(v) - e / v), crossprod(member, t2 * (1 / v - e^2 / v^2 - slope * u / v)),
    w * sum((1 - power) / share) - hidden)
}
# The likelihood ratio statistic for "no selection" against a weight below 1 (0 when the estimated weight is 1 or more),
# and the estimated weight. The best of two starting points counts.
step15 <- function(y, s, relation) {
  member <- outer(relation, seq_len(R), "==") + 0
  loss <- function(q) loss15(q, y, s, relation, member)
  gradient <- function(q) loss15(q, y, s, relation, member, gradient = TRUE)
  steps <- c(sqrt(colSums(member / (s^2 + .01))), rep(2, R), 3)                # scale of the search, for speed only
  fit <- function(start, w) {                       # w: the smallest and the largest weight
    stats::nlminb(c(start, mean(log(w))), loss, gradient, scale = steps,
                  control = list(iter.max = 500, eval.max = 1000),
                  lower = c(rep(-2, R), rep(log(.001), R), log(w[1L])),
                  upper = c(rep(2, R), rep(log(2), R), log(w[2L])))
  }
  parts <- split(seq_along(y), relation)
  m <- vapply(parts, function(i) mean(y[i]), 0)
  tau <- vapply(parts, function(i) sqrt(max(.03^2, stats::var(y[i]) - mean(s[i]^2))), 0)
  none <- fit(c(m, log(tau)), c(1, 1))
  a <- fit(none$par[seq_len(2L * R)], c(.005, 5))
  b <- fit(c(m / 2, log(tau)), c(.005, 5))
  best <- if (a$objective < b$objective) a else b
  weight <- exp(best$par[2L * R + 1L])
  statistic <- if (weight < 1) max(0, 2 * (none$objective - best$objective)) else 0
  stopifnot(is.finite(statistic))
  c(statistic = statistic, weight = weight)
}
model15 <- function(d, p) {                         # the same for program p of a record
  i <- in_program(d, p)
  step15(d$y[i], d$s[i], (d$relation[i] - 1L) %% R + 1L)
}
# Programs without selection that set the cut-off: the statistics of CUT_PER records of later studies
cutoff15 <- function(l, b) {
  g <- data.frame(LAYOUT[CUT$layout[l], ], mu = CUT$mu[l], w = 1, tau = .1, sides = 1L)
  set.seed(START + 7e7 + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  d <- records15(g, CUT_PER, shared = FALSE)$later$L
  data.frame(l = l, statistic = vapply(seq_len(CUT_PER), function(p) model15(d, p)[["statistic"]], 0))
}

# Regression of the estimates on their SEs in each relation, with the weights of the check `pet`, and one slope for
# all relations, each with its own mean. Returns p-values.
slopes15 <- function(y, s, relation, tau) {
  w <- 1 / (s^2 + tau[relation]^2)
  total <- function(x) rowsum(x, relation)[, 1L]
  centre <- function(x) x - (total(w * x) / total(w))[relation]
  x <- centre(s)
  y <- centre(y)
  xx <- total(w * x^2)
  b <- total(w * x * y) / xx
  df <- tabulate(relation) - 2
  t <- b / sqrt(total(w * (y - b[relation] * x)^2) / df / xx)
  b1 <- sum(w * x * y) / sum(xx)
  df1 <- length(y) - length(tau) - 1L
  t1 <- b1 / sqrt(sum(w * (y - b1 * x)^2) / df1 / sum(xx))
  list(two_sided = 2 * stats::pt(-abs(t), df), one_sided = stats::pt(t, df, lower.tail = FALSE),
       pooled = stats::pt(t1, df1, lower.tail = FALSE))
}
SLOPES <- c("pet", "rival.pet_holm", "rival.pet_pooled")
# The checks for selection in program p of a record, and the selection model, whose cut-offs are applied later. The
# check `pet` uses the Paule-Mandel tau.
detect15 <- function(d, p) {
  i <- in_program(d, p)
  y <- d$y[i]
  s <- d$s[i]
  relation <- (d$relation[i] - 1L) %% R + 1L
  tau <- sqrt(vapply(split(seq_along(y), relation), function(j) tau2_estimate(y[j], s[j]^2, "PM"), 0))
  slope <- slopes15(y, s, relation, tau)
  found <- c(any(slope$two_sided < .05), min(slope$one_sided) < .05 / R, slope$pooled < .05)
  c(stats::setNames(found, SLOPES), model15(d, p))
}

CHECKS <- c("founder_deviation", "trend", "pet", "pit_commitment", "pit_reference", "tails", "coverage_narrow",
            "coverage_wide", "ref_coverage_narrow", "ref_coverage_wide")
BLAME <- c("founder_deviation", "pit_commitment", "coverage_narrow", "tails")  # these speak against the commitment
PACKAGE <- c(paste0("found.", CHECKS), paste0("warned.", CHECKS), "blame")
# The findings of qtp_check() for one sheet. The group "calibration" is left out for a first estimate: its exact
# coverage test takes seconds there, and no rule needs it.
package15 <- function(sheet, own, p) {
  groups <- c("comparability", if (!own) "calibration")
  f <- qtp_check(fit15(sheet), checks = groups, B = 1, seed = p)$flags
  f <- f[!(f$check == "tails" & f$id %in% "reference"), ]
  has <- function(levels) vapply(CHECKS, function(x) any(f$severity[f$check == x] %in% levels), NA)
  found <- has(c("note", "warning", "serious"))
  warned <- has(c("warning", "serious"))
  if (own) found[-(1:3)] <- warned[-(1:3)] <- NA
  stats::setNames(c(found, warned, if (own) NA else any(found[BLAME])), PACKAGE)
}

# One column per program of a task, with the values `names`. one: the values of program p. NA: the program failed.
each15 <- function(names, one) {
  try_one <- function(p) tryCatch(one(p)[names] + 0, error = function(e) rep(NA_real_, length(names)))
  m <- vapply(seq_len(PER), try_one, numeric(length(names)))
  rownames(m) <- names
  m
}
# Counts of findings by arm and check
count15 <- function(l, arm, m) {
  data.frame(l = l, arm = arm, rule = rownames(m), programs = rowSums(!is.na(m)), hits = rowSums(m, na.rm = TRUE),
             failed = sum(is.na(m[1L, ])), row.names = NULL)
}
blockC <- function(l, b) {                          # PER programs, each with its own founding studies
  g <- SEEN[l, ]
  set.seed(START + 5e7 + 1e5 * l + b, kind = "L'Ecuyer-CMRG")
  x <- records15(g, PER, shared = FALSE)
  model <- NULL
  selection <- lapply(c("first FL", "right L"), function(name) {
    d <- data15(x, used15(arm15(name)))
    m <- each15(c(SLOPES, "statistic", "weight"), function(p) detect15(d, p))
    model <<- rbind(model, data.frame(l = l, arm = name, program = (b - 1L) * PER + seq_len(PER),
                                      statistic = m["statistic", ], weight = m["weight", ]))
    count15(l, name, m[SLOPES, ])
  })
  goes <- function(programs) (b - 1L) * PER < programs
  others <- c("first FL", if (g$w < 1) "first F0", "high L")                   # with w = 1 "first F0" is "first FL"
  package <- lapply(c(if (goes(g$package)) "right L", if (goes(g$other)) others), function(name) {
    a <- arm15(name)
    count15(l, name, each15(PACKAGE, function(p) package15(sheet15(x, a, g, p), a$commitment == "first", p)))
  })
  list(counts = do.call(rbind, c(selection, package)), model = model)
}

# ---- gates 2, 3 and 5 --------------------------------------------------------------------------------------------

# Exact means of the scores of one arm of gate 2. tables: results of part A by record; p: the selection.
exact_arm15 <- function(a, g, p, tables) {
  per_study <- c(error = "bias", coverage = "coverage", crps = "crps", hq = "hq")
  founder <- if (nchar(a$record) == 1L) "0" else substr(a$record, 1L, 1L)
  record <- sub("^.*(.)$", "\\1", a$record)
  rows <- function(later) {
    e <- tables[[paste0(founder, later)]]
    e[e$commitment == a$commitment, ]
  }
  each <- function(later) stats::setNames(unlist(rows(later)[1L, per_study]), names(per_study))
  if (record != "C") {
    k <- if (a$commitment == "first") 1:5 else 1:4  # numbers of earlier studies
    return(c(each(record), colMeans(rows(record)[k, c("skill_crps", "skill_log")])))
  }
  # Complete record: a mixture of published studies and of those that were not published
  hidden <- (each("0") - p$rate * each("L")) / (1 - p$rate)
  n <- R * g$n
  all <- n + 0:stats::qnbinom(1 - 1e-12, n, p$rate)                            # studies done in a program
  published <- sum(stats::dnbinom(all - n, n, p$rate) * n / all)               # their mean share in the record
  out <- published * each("L") + (1 - published) * hidden
  if (a$commitment %in% c("first", "provided")) return(out)
  e <- if (a$commitment == "high") (high(g$mu) - g$mu) / sqrt(p$v) else 0
  c(out, skill_log = over_program15(function(N) sum_log15(N, g$n, p, e), g$n, p$rate))
}
# Programs with equal SEs and a known tau meet part A
gate2 <- function(i) {
  g <- data.frame(arm = "gate", mu = c(.1, .3)[i], w = .2, n = 5L, tau = .1, sides = 1L)
  set.seed(START + 9e7 + i, kind = "L'Ecuyer-CMRG")
  m <- score_arms15(records15(g, if (TRY) 2000L else 20000L, shared = FALSE, se = c(.1, .1)), g, tau = .1)
  exact <- function(F, L) do.call(rbind, lapply(1:5, function(k)
    exact15(data.frame(g[c("mu", "w", "tau", "sides")], s = .1, F = F, R = L, T = L, k = k))))
  tables <- list(FL = exact(TRUE, TRUE), F0 = exact(TRUE, FALSE), `0L` = exact(FALSE, TRUE), `00` = exact(FALSE, FALSE))
  p <- pick15(g$mu, .1, .1, g$w)
  do.call(rbind, lapply(arm_names, function(name) {
    want <- exact_arm15(arm15(name), g, p, tables)
    got <- m[[name]][, names(want)]
    data.frame(mu = g$mu, arm = name, measure = names(want), exact = want, programs = colMeans(got),
               mc_se = apply(got, 2L, stats::sd) / sqrt(nrow(got)), row.names = NULL)
  }))
}
# The fast code gives what qtp() and qtp_aggregate() give: one program of cell l, every arm
gate3 <- function(l) {
  g <- CELL[l, ]
  set.seed(START + 95e6 + l, kind = "L'Ecuyer-CMRG")
  x <- records15(g, 1L, shared = FALSE)
  m <- score_arms15(x, g)
  ours <- c("z", "z2", "coverage", "crps", "log", "skill_crps", "se_crps", "skill_log", "se_log", "tq")
  theirs <- c("mean_z", "mean_z2", "coverage_95", "mean_crps", "mean_log_score", "skill_crps", "skill_crps_se",
              "skill_log", "skill_log_se", "signed_total")
  max(vapply(arm_names, function(name) {
    sheet <- sheet15(x, arm15(name), g, 1L)
    q <- qtp_aggregate(fit15(sheet))
    if (name == "first FL") {
      earliest <- qtp_aggregate(fit15(sheet, "earliest"))
      stopifnot(isTRUE(all.equal(q[-1L], earliest[-1L])))
    }
    max(abs(m[[name]][1L, ours] - unlist(q[theirs])))
  }, 0))
}
# Without selection only the selection model depends on the true mean: the same studies, moved by .3, give the same
# findings of all other checks. Returns the number of findings that differ, for one program of layout i.
gate5 <- function(i, b) {
  g <- data.frame(arm = LAYOUT$arm[i], mu = 0, w = 1, n = LAYOUT$n[i], tau = .1, sides = 1L)
  set.seed(START + 97e6 + 100 * i + b, kind = "L'Ecuyer-CMRG")
  x <- records15(g, 1L, shared = FALSE)
  up <- function(d) {
    d$y <- d$y + .3
    d
  }
  moved <- list(founders = lapply(x$founders, up), later = lapply(x$later, up))
  look <- function(x, mu, name) {
    a <- arm15(name)
    g$mu <- mu
    c(detect15(data15(x, used15(a)), 1L)[SLOPES], package15(sheet15(x, a, g, 1L), a$commitment == "first", 1L))
  }
  sum(vapply(c("first FL", "right L"), function(name)
    sum(!mapply(identical, look(x, 0, name), look(moved, .3, name))), 0))
}

# ---- run ---------------------------------------------------------------------------------------------------------

# Every finished task is kept, so a stopped run goes on. A result is written under a temporary name in the same folder
# and then renamed: a stop never leaves half a file under a final name. Temporary files of a stopped run are removed.
keep15 <- function(out, file) {
  part <- paste0(file, ".", Sys.getpid(), ".part")
  saveRDS(out, part)
  if (!file.rename(part, file)) unlink(part)        # then the task is done again after a stop
}
blocks <- file.path(dest, "blocks")
unlink(list.files(blocks, "[.]part$", full.names = TRUE))
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
code <- readLines(script)
code <- code[seq_len(grep("^# ---- run ---", code))]                           # everything that makes a block
design <- list(code = code, TRY = TRY)
kept <- file.path(blocks, "design.rds")
if (!file.exists(kept)) keep15(design, kept)
if (!identical(readRDS(kept), design)) stop("OUT holds blocks of another design or code. Use an empty folder.")

task15 <- function(t) {
  file <- file.path(blocks, sprintf("%s-%04d-%04d.rds", t$part, t$l, t$b))
  if (file.exists(file)) return(readRDS(file))
  used <- system.time(out <- switch(t$part, gate1 = gate1(t$l), gate2 = gate2(t$l), gate3 = gate3(t$l),
                                    gate5 = gate5(t$l, t$b), calculated = calculated15(t$l),
                                    A = exact15(EXACT[t$l, ]), B = blockB(t$l, t$b), cutoff = cutoff15(t$l, t$b),
                                    C = blockC(t$l, t$b)))
  attr(out, "cpu") <- sum(used[1:2])
  if (t$part == "C" && any(out$counts$failed > 0)) return(out)                 # not kept: the next start tries again
  keep15(out, file)
  out
}
tasks <- function(part, l, b = 1L) cells(part = part, l = l, b = b)
plan <- rbind(
  tasks("gate1", seq_len(nrow(SETTING))), tasks("gate2", 1:2),
  tasks("gate3", if (TRY) c(2L, 20L, nrow(CELL)) else seq_len(nrow(CELL))),
  tasks("gate5", 1:3, seq_len(if (TRY) 1L else 5L)),
  tasks("calculated", seq_len(nrow(CELL))), tasks("A", seq_len(nrow(EXACT))),
  tasks("B", seq_len(nrow(CELL)), seq_len(BLOCKS)),
  tasks("cutoff", seq_len(nrow(CUT)), seq_len(CUT$programs[1L] / CUT_PER)),
  do.call(rbind, lapply(seq_len(nrow(SEEN)), function(l) tasks("C", l, seq_len(ceiling(SEEN$programs[l] / PER))))))

cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(folder) {
  setwd(folder)
  suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
  NULL
}, getwd()))
parallel::clusterExport(cl, setdiff(ls(), c("cl", "plan", "design", "kept", "seen", "code")))
TIMES <- NULL
run <- function(part) {
  mine <- plan[plan$part == part, ]
  elapsed <- system.time(out <- parallel::clusterApplyLB(cl, split(mine, seq_len(nrow(mine))), task15))[["elapsed"]]
  processor <- sum(vapply(out, attr, 0, "cpu"))     # also counts the tasks that a stopped run had finished
  TIMES <<- rbind(TIMES, data.frame(part = part, tasks = nrow(mine), elapsed = elapsed, processor = processor))
  out
}
G1 <- do.call(pmax, run("gate1"))
G2 <- do.call(rbind, run("gate2"))
G3 <- max(unlist(run("gate3")))
G5 <- sum(unlist(run("gate5")))
P <- do.call(rbind, run("calculated"))
A <- do.call(rbind, run("A"))
B <- run("B")
cut <- do.call(rbind, run("cutoff"))
C <- run("C")
parallel::stopCluster(cl)
MODEL <- do.call(rbind, lapply(C, `[[`, "model"))
COUNTS <- lapply(C, `[[`, "counts")                 # one table per task
C <- do.call(rbind, COUNTS)

# ---- tables ------------------------------------------------------------------------------------------------------

save15 <- function(d, file) {
  number <- vapply(d, is.double, NA)
  d[number] <- lapply(d[number], signif, 6L)
  utils::write.csv(d, file.path(dest, file), row.names = FALSE)
}
se_of <- function(x) stats::sd(x) / sqrt(length(x)) # x: one value per block, because its programs belong together

number <- vapply(A, is.double, NA)
A[number] <- lapply(A[number], round, 4)            # the accuracy of the grid

# The selection model with two cut-offs. simulated (judged): for each layout the largest 95% point over the true means,
# from programs without selection with their own seeds. chisq (reported): the 90% point of chi-square with 1 df.
points <- stats::aggregate(statistic ~ l, cut, function(x) stats::quantile(x, .95))
CUTOFFS <- data.frame(layout = CUT$layout, LAYOUT[CUT$layout, ], mu = CUT$mu, programs = CUT$programs,
                      point = points$statistic[match(seq_len(nrow(CUT)), points$l)], row.names = NULL)
CUTOFFS$cutoff <- stats::ave(CUTOFFS$point, CUTOFFS$layout, FUN = max)
CUTOFFS$chisq <- stats::qchisq(.90, 1)
row_of <- match(paste(SEEN$arm, SEEN$n), paste(CUTOFFS$arm, CUTOFFS$n))
MODEL <- MODEL[!is.na(MODEL$statistic), ]
MODEL$cutoff <- CUTOFFS$cutoff[row_of[MODEL$l]]
STEP_MODEL <- c("rival.step_simulated", "rival.step_chisq")
over <- function(rule, limit) data.frame(MODEL[c("l", "arm")], rule = rule, programs = 1, failed = 0,
                                         hits = as.numeric(MODEL$statistic > limit))
C <- rbind(C, over(STEP_MODEL[1L], MODEL$cutoff), over(STEP_MODEL[2L], stats::qchisq(.90, 1)))
C <- stats::aggregate(cbind(programs, hits, failed) ~ l + arm + rule, C, sum)
FAILED <- sum(C$failed[C$rule %in% c("pet", "found.pet")])                     # each failed program counts once
MODEL <- data.frame(SEEN[MODEL$l, c("arm", "mu", "w", "n")], record = MODEL$arm,
                    MODEL[c("program", "statistic", "weight", "cutoff")], row.names = NULL)
names(MODEL)[1L] <- "layout"
C <- data.frame(layout = SEEN$arm[C$l], SEEN[C$l, c("mu", "w", "n")], record = C$arm, C[c("rule", "programs", "hits")],
                row.names = NULL)
C <- C[C$programs > 0L, ]
C$rate <- C$hits / C$programs
# The rate of the simulated cut-off has a second error, because the cut-off comes from a limited number of programs
C$mc_se <- sqrt(C$rate * (1 - C$rate) / C$programs +
                  ifelse(C$rule == STEP_MODEL[1L] & C$w == 1, .05 * .95 / CUT$programs[1L], 0))

commitment_of <- function(arm) sub(" .*", "", arm)
record_of <- function(arm) sub(".* ", "", arm)

# Means of one arm, and four differences. total: published minus complete record. selection: published minus as many
# studies without selection. length: these minus the complete record. founder: selected minus unselected founding
# study, on the same later studies.
scores_B <- function(M, g, arm) {
  difference <- function(applies, a, b) {
    if (!applies || !b %in% arm_names) return(matrix(NA_real_, length(MEANS), 2L))
    d <- M[, a, ] - M[, b, ]
    cbind(rowMeans(d), apply(d, 1L, se_of))
  }
  published <- endsWith(arm, "L")
  same <- later_as(arm, "0")
  complete <- later_as(arm, "C")
  total <- difference(published, arm, complete)
  selection <- difference(published, arm, same)
  length <- difference(published, same, complete)
  founder <- difference(grepl(" F", arm), arm, sub(" F", " 0", arm))
  data.frame(g, commitment = commitment_of(arm), record = record_of(arm), measure = MEANS, mean = rowMeans(M[, arm, ]),
             mc_se = apply(M[, arm, ], 1L, se_of), total = total[, 1L], total_se = total[, 2L],
             selection = selection[, 1L], selection_se = selection[, 2L], length = length[, 1L],
             length_se = length[, 2L], founder = founder[, 1L], founder_se = founder[, 2L], row.names = NULL)
}
# The mean of an index over complete records with the same commitments: of each block, or of the cell when all blocks
# share the commitments
complete_mean <- function(same, name, arm) {
  if (!later_as(arm, "C") %in% arm_names) return(rep(NA_real_, BLOCKS))
  x <- same[name, later_as(arm, "C"), ]
  if (commitment_of(arm) %in% c("right", "high")) rep(mean(x), length(x)) else x
}
intervals_B <- function(Q, same, g, arm) {
  what <- c("miss_record", "miss_same", "miss_complete", "better", "worse")
  one <- function(s) {
    x <- Q[paste0(s, ".", what), arm, ]
    positive <- complete_mean(same, paste0("skill_", s), arm) > 0
    x <- rbind(x, ifelse(positive, x[5L, ], x[4L, ]))                          # misled: on the wrong side of zero
    data.frame(g, commitment = commitment_of(arm), record = record_of(arm), score = s, rate_of = c(what, "misled"),
               rate = rowMeans(x), mc_se = apply(x, 1L, se_of), row.names = NULL)
  }
  rbind(one("crps"), one("log"))
}
# How often has an index another sign than its mean on the complete record?
signs_B <- function(Q, same, g, arm) {
  one <- function(name) {
    if (name == "tq" && commitment_of(arm) == "right" && g$mu == 0) return(NULL)  # there TQ is 0 by construction
    full <- complete_mean(same, name, arm)
    if (anyNA(full)) return(NULL)
    x <- Q[paste0("positive.", name), arm, ]
    x <- ifelse(full > 0, 1 - x, x)
    data.frame(g, commitment = commitment_of(arm), record = record_of(arm), question = "sign", index = name,
               complete = mean(full), rate = mean(x), mc_se = se_of(x))
  }
  do.call(rbind, lapply(INDEX, one))
}
orders_B <- function(first, g) {
  one <- function(r) data.frame(g, commitment = "right or high", record = r, question = "puts the right theory first",
                                index = rownames(first), complete = rowMeans(first[, "C", ]),
                                rate = rowMeans(first[, r, ]), mc_se = apply(first[, r, ], 1L, se_of), row.names = NULL)
  do.call(rbind, lapply(c("L", "0", "C"), one))
}
tables_B <- function(l) {
  b <- B[vapply(B, `[[`, 0L, "l") == l]
  g <- CELL[l, ]
  rownames(g) <- NULL
  pull <- function(name) simplify2array(lapply(b, `[[`, name))
  Q <- pull("rates")
  same <- pull("same")
  each <- function(f, ...) do.call(rbind, lapply(arm_names, function(arm) f(..., g, arm)))
  list(S = each(scores_B, pull("means")), I = each(intervals_B, Q, same),
       V = rbind(each(signs_B, Q, same), orders_B(pull("first"), g)))
}
TABLES <- lapply(seq_len(nrow(CELL)), tables_B)
S <- do.call(rbind, lapply(TABLES, `[[`, "S"))
I <- do.call(rbind, lapply(TABLES, `[[`, "I"))
V <- do.call(rbind, lapply(TABLES, `[[`, "V"))
RESULTS <- list(calculated = P, exact = A, scores = S, intervals = I, rivals = V, checks = C, cutoffs = CUTOFFS,
                model = MODEL, gate2 = G2, times = TIMES)
for (name in names(RESULTS)) save15(RESULTS[[name]], paste0(name, ".csv"))

# ---- verdict: the rules of protocol.md ---------------------------------------------------------------------------

show <- function(d) print(format(d, digits = 3), row.names = FALSE)
say <- function(...) cat(..., "\n")
main <- function(d, least = 10L) d[d$n >= least, ]  # cells with 10 or more later estimates decide
key <- function(d) do.call(paste, d[names(CELL)])
pull <- function(kind, record, measure) {           # scores of one arm in the deciding cells, with the calculation
  d <- main(S[S$commitment == kind & S$record == record & S$measure == measure, ])
  cbind(d, P[match(key(d), key(P)), setdiff(names(P), names(CELL))])
}
one_sided <- function(d) d[d$sides == 1L, ]
wide <- function(d, id, time) stats::reshape(d, idvar = id, timevar = time, direction = "wide")

# In how many groups of programs do our `pet` and that of qtp_check() count differently? The groups are those of the
# tasks: there both saw the same programs. Over a whole cell qtp_check() gets fewer programs than our code.
pet_differs <- function() {
  one <- function(d) {
    ours <- d[d$rule == "pet", ]
    theirs <- d[d$rule == "found.pet" & d$arm %in% ours$arm, ]
    i <- match(theirs$arm, ours$arm)
    same <- ours$programs[i] == theirs$programs     # FALSE only when a program failed
    c(sum(ours$hits[i][same] != theirs$hits[same]), sum(same))
  }
  rowSums(vapply(COUNTS, one, numeric(2L)))
}
# Statement 2 for the error of a fixed theory. It holds for any SEs and does not use tau, so it checks the code: the
# mean error on published records is the calculated one, and with one-sided selection it is not below that on complete
# records. Both in Monte Carlo SEs, from programs with founding studies of their own.
gate7 <- function() {
  e <- vapply(seq_len(nrow(CELL)), function(l) {
    b <- vapply(B[vapply(B, `[[`, 0L, "l") == l], `[[`, numeric(4L), "errors")
    rowMeans(b)
  }, numeric(4L))
  z <- function(x, var) x / sqrt(var / (BLOCKS * SIZE))
  c(size = max(abs(z(e["mean", ] - P$published_error, e["var", ]))),
    fall = max(-z(e["rise", ], e["rise_var", ])[CELL$sides == 1L]))
}
print_gates <- function() {
  off <- max(abs(G2$programs - G2$exact) / G2$mc_se)
  pet <- pet_differs()
  broken <- sum(vapply(B, `[[`, 0, "broken"))
  proof <- gate7()
  ok <- c(all(G1 < 1e-4), off <= 4.5, G3 < 1e-8 && !pet[1L] && pet[2L] > 0, !FAILED, !G5, !broken, all(proof <= 4.5))
  word <- ifelse(ok, "passed", "FAILED")
  say("Gate 1, closed forms, largest deviation:", paste(names(G1), formatC(G1, format = "e", digits = 1)), word[1L])
  say("Gate 2, programs with a known tau meet part A: largest deviation", round(off, 2), "Monte Carlo SEs in", nrow(G2),
      "comparisons,", word[2L])
  say("Gate 3, the fast code equals qtp(): largest difference", format(G3, digits = 2), "and pet differs in", pet[1L],
      "of", pet[2L], "groups of", PER, "programs,", word[3L])
  say("Gate 4, failed programs in part C:", FAILED, word[4L])
  say("Gate 5, findings that change when all studies move by .3:", G5, word[5L])
  say("Gate 6, programs in which TQ is larger on the complete than on the published record:", broken, word[6L])
  say("Gate 7, mean error of a fixed theory on published records: largest deviation from the calculation",
      round(proof[["size"]], 2), "Monte Carlo SEs; largest fall against the complete record",
      round(max(0, proof[["fall"]]), 2), "SEs,", word[7L])
  say("Blocks per cell:", BLOCKS, "of", SIZE, "programs;", cores, "workers. Seconds:")
  show(TIMES)
  all(ok)
}

# Does the difference x have the given sign? A sign of NA or 0: not judged. TRUE when no cell contradicts it.
judge <- function(label, x, se, sign) {
  use <- !is.na(sign) & sign != 0
  x <- (sign * x)[use]
  se <- se[use]
  against <- x < -4 * se
  clear <- x > 4 * se
  say(sprintf("%-72s as calculated %2d, unresolved %2d, against %2d of %2d; not judged %d", label, sum(clear),
              sum(!clear & !against), sum(against), sum(use), sum(!use)))
  !any(against)
}
rule1a <- function() {
  crps <- one_sided(pull("right", "L", "skill_crps"))
  log <- one_sided(pull("right", "L", "skill_log"))
  ok <- c(
    "1a CRPS" = judge("1a right theory, CRPS skill: total difference", crps$total, crps$total_se, crps$crps_sign),
    "1a log" = judge("1a right theory, log skill: total difference", log$total, log$total_se, log$log_sign),
    "1a CRPS selection" = judge("1a right theory, CRPS skill: selection part", crps$selection,
                                crps$selection_se, crps$crps_selection_sign),
    "1a log selection" = judge("1a right theory, log skill: selection part (below 0)", log$selection,
                               log$selection_se, log$log_selection_sign))
  say("Right theory, published minus complete record: calculated (known tau, SEs of the design; sign 0: close to 0)",
      "and found.\ndone: mean number of studies done per relation")
  d <- data.frame(log[c("arm", "mu", "w", "n", "tau", "done")], log_calculated = log$log_total, sign = log$log_sign,
                  log_total = log$total, se = log$total_se, log_selection = log$selection, log_length = log$length,
                  crps_calculated = crps$crps_total, sign = crps$crps_sign, crps_total = crps$total,
                  se = crps$total_se, crps_selection = crps$selection, crps_length = crps$length, check.names = FALSE)
  show(d[order(-d$w, d$mu, d$n), ])
  better <- log$total > 4 * log$total_se & crps$total > 4 * crps$total_se
  say("Cells in which a right theory looks better on the published than on the complete record (both scores):",
      sum(better), "of", nrow(log))
  ok
}
rule1cd <- function() {
  both <- function(m) {                             # theories above 0
    d <- rbind(one_sided(pull("right", "L", m)), one_sided(pull("high", "L", m)))
    d[d$mu > 0 | d$commitment == "high", ]
  }
  tq <- both("tq")
  each <- both("tq_each")
  z2 <- one_sided(pull("right", "L", "z2"))
  ok <- c("1c" = judge("1c every fixed theory above 0: TQ per study rises", each$total, each$total_se,
                       rep(1, nrow(each))),
          "1d" = judge("1d right theory: mean squared z moves as calculated", z2$total, z2$total_se, z2$z2_sign))
  say("Mean squared z of a right theory. power, spread, z2: for s = .10. spread: kappa v / s^2; below 1 the estimated",
      "tau of a long record is 0")
  z2$found <- z2$mean
  columns <- c("arm", "mu", "w", "n", "tau", "power", "spread", "z2", "z2_sign", "found", "total", "total_se")
  show(z2[order(-z2$w, z2$mu, z2$n), columns])
  say("TQ of a right theory, 20 later estimates, tau .10, published against complete record. The rise of the sum",
      "follows from a proof (gate 6)")
  shown <- function(d) d[d$arm == "size" & d$n == 20L & d$commitment == "right", ]
  d <- shown(tq)
  e <- shown(each)
  show(data.frame(d[c("mu", "w")], published = d$mean, same_number = d$mean - d$selection, complete = d$mean - d$total,
                  rise = d$total / (d$mean - d$total), rise_calculated = d$tq_published / d$tq_complete - 1,
                  rise_per_study = e$total / (e$mean - e$total)))
  ok
}
rule1e <- function() {
  a <- one_sided(pull("first", "FL", "skill_log"))
  b <- one_sided(pull("first", "00", "skill_log"))
  use <- a$arm != "growth"
  change <- (a$mean - b$mean)[use]
  se <- sqrt(a$mc_se^2 + b$mc_se^2)[use]
  out <- abs(change) - 2 * se > .02
  say("1e first estimate, everything selected against nothing selected, same number of studies: log skill moves by",
      "more than .02 in", sum(out), "of", length(out), "cells; largest move", round(change[which.max(abs(change))], 4))
  c("1e" = !any(out))
}
# Power below one half: a first estimate loses when only its study was selected. Above: it gains. The sign counts when
# at least .95 of the SEs that a founding study can have lie on one side.
founder_sign <- function(d) ifelse(d$low_power >= .95, -1, ifelse(d$low_power <= .05, 1, NA))
rule1f <- function() {
  both <- function(m) rbind(one_sided(pull("first", "F0", m)), one_sided(pull("provided", "F0", m)))
  d <- both("skill_log")
  error <- both("error")
  ok <- judge("1f only the founding study selected: log skill follows the power rule", d$founder, d$founder_se,
              founder_sign(d))
  say("low_power: share of the founding SEs with power below .5. founder: what the selection of the founding study",
      "adds to the log skill (calculated: known tau).\nerror: mean error of the commitment; error_added: what the",
      "selection adds to it")
  show(data.frame(d[c("commitment", "arm", "mu", "w", "n", "tau", "low_power")], skill = d$mean,
                  calculated = ifelse(d$commitment == "provided", d$founder_change, NA), founder = d$founder,
                  founder_se = d$founder_se, error = -error$mean, error_added = -error$founder,
                  error_added_se = error$founder_se))
  c("1f" = ok)
}
print_scores <- function() {
  say("\nPublished record, 20 later estimates, tau .10, one-sided selection. Mean (published minus complete =",
      "selection + length)")
  d <- S[S$arm == "size" & S$n == 20L & S$record %in% c("L", "FL"), ]
  d <- d[d$measure %in% c("coverage", "skill_crps", "skill_log", "tq_each"), ]
  digits <- ifelse(d$measure %in% c("coverage", "skill_log"), 3L, 4L)
  d$pair <- sprintf("%.*f (%+.*f = %+.*f %+.*f)", digits, d$mean, digits, d$total, digits, d$selection,
                    digits, d$length)
  show(wide(d[c("commitment", "mu", "w", "measure", "pair")], c("commitment", "mu", "w"), "measure"))
  say("\nSize. Differences from the complete record beyond the smallest that count (coverage .025, CRPS skill .005),",
      "10 or more estimates")
  d <- main(S)
  d <- d[d$record %in% c("L", "FL") & d$measure %in% c("coverage", "skill_crps"), ]
  limit <- ifelse(d$measure == "coverage", .025, .005)
  d$up <- d$total - 2 * d$total_se > limit
  d$down <- d$total + 2 * d$total_se < -limit
  d$cells <- 1
  show(stats::aggregate(cbind(up, down, cells) ~ measure + commitment + w, d, sum))
}

LIMIT <- .075                                       # the largest acceptable miss rate
rule2 <- function(least) {
  d <- main(I, least)
  d <- d[d$score == "crps", ]
  # The same cell and commitment when nothing is selected: how often does the interval miss its own mean skill?
  free <- d[d$rate_of == "miss_record" & d$record %in% c("0", "00"), ]
  same <- match(paste(key(d), d$commitment), paste(key(free), free$commitment))
  d$nothing_selected <- free$rate[same]
  d$nothing_selected_se <- free$mc_se[same]
  top <- function(what, records) {
    x <- d[d$rate_of == what & d$record %in% records, ]
    x[order(-x$rate), setdiff(names(x), c("cell", "score", "rate_of"))]
  }
  beyond <- function(x) x$rate - 2 * x$mc_se > LIMIT
  anyway <- function(x) {
    also <- x$nothing_selected - 2 * x$nothing_selected_se > LIMIT
    say("  With nothing selected the same cells and commitments miss their own mean in more than", LIMIT, ":",
        sum(also), "of", nrow(x), "; of the failing ones above:", sum(also & beyond(x)), "of", sum(beyond(x)))
  }
  published <- c("L", "FL")
  own <- top("miss_record", published)
  complete <- top("miss_complete", published)
  complete <- complete[complete$w >= .2, ]
  say("\nRule 2 with", least, "or more later estimates. The 95% interval of the mean CRPS skill")
  say("Misses the mean skill on published records in more than", LIMIT, ":", sum(beyond(own)), "of", nrow(own))
  anyway(own)
  show(utils::head(own, 4L))
  say("Misses the mean skill of the same commitments on complete records (weights .8, .5 and .2):",
      sum(beyond(complete)), "of", nrow(complete))
  anyway(complete)
  show(utils::head(complete, 6L))
  say("The same against as many studies without selection, largest miss:",
      round(max(top("miss_same", published)$rate), 3))
  say("Excludes zero on the wrong side, largest shares")
  show(utils::head(top("misled", published), 6L))
  say("With nothing selected, largest miss:", round(max(free$rate), 3))
  c(record = !any(beyond(own)), complete = !any(beyond(complete)))
}

DETECT <- c(SLOPES, STEP_MODEL)
JUDGED <- setdiff(DETECT, "rival.step_chisq")       # known to fail before the run, so it is only reported
rule3a <- function() {
  d <- C[C$rule %in% DETECT, ]
  # By chance in at most .05: the selection model at every true mean, the others at .2 (they do not depend on it)
  free <- d[d$w == 1 & (d$mu == .2 | d$rule %in% STEP_MODEL), ]
  too_often <- function(x) any((free$rate - 2 * free$mc_se)[free$rule == x] > .05)
  finds <- function(x) mean(d$rate[d$rule == x & d$w == .2] >= .8) >= .5
  ok <- vapply(DETECT, function(x) !too_often(x) && finds(x), NA)
  line <- function(x, w) {
    rate <- d$rate[d$rule == x & d$w == w]
    data.frame(rule = x, w = w, cells = length(rate), chance = max(free$rate[free$rule == x]), smallest = min(rate),
               median = stats::median(rate), largest = max(rate), found_in_.80 = sum(rate >= .8))
  }
  say("\nRule 3. Can a user see it? Shares of programs with a finding, first estimate and right theory")
  grid <- cells(w = unique(d$w[d$w < 1]), x = DETECT)
  show(do.call(rbind, unname(Map(line, grid$x, grid$w))))
  say("Cut-offs of the selection model: the 95% point without selection at each true mean, the largest of a layout,",
      "and the chi-square value")
  e <- CUTOFFS[c("arm", "n", "mu", "point", "cutoff", "chisq")]
  show(wide(e, c("arm", "n", "cutoff", "chisq"), "mu"))
  say("Chance rates by true mean (Monte Carlo SE). The rates at 0, .1 and .3 decide only for the selection model")
  e <- d[d$w == 1, ]
  e$rate <- sprintf("%.3f (%.3f)", e$rate, e$mc_se)
  show(wide(e[c("rule", "layout", "n", "record", "mu", "rate")], c("rule", "layout", "n", "record"), "mu"))
  say("Work by the rule:", if (any(ok[JUDGED])) paste(JUDGED[ok[JUDGED]], collapse = ", ") else "none")
  say("The selection model with the chi-square cut-off (reported, not judged):",
      if (ok[["rival.step_chisq"]]) "works" else "does not work")
  ok
}
rule3b <- function() {
  e <- C[C$rule == "blame" & C$record == "right L", ]
  free <- e[e$w == 1, ]
  i <- match(paste(e$layout, e$n), paste(free$layout, free$n))
  e$chance <- free$rate[i]
  e$chance_se <- free$mc_se[i]
  e <- e[e$w < 1, ]
  e$blamed <- e$rate - e$chance - 2 * sqrt(e$mc_se^2 + e$chance_se^2) > .05
  decides <- e$w >= .2
  say("Findings that speak against a RIGHT theory: more than .05 above chance in", sum(e$blamed & decides), "of",
      sum(decides), "cells with weight .5 or .2")
  show(e[order(e$n, e$layout, e$mu, -e$w), c("layout", "mu", "w", "n", "rate", "mc_se", "chance")])
  say("All checks of qtp_check(), 20 later estimates, constant sample sizes. first F0: only the founding study was",
      "selected; high L: a theory that promises too much. No selection: true mean .2")
  a <- C[C$layout == "size" & C$n == 20L & startsWith(C$rule, "found"), ]
  a$cell <- ifelse(a$w == 1, "no selection", sprintf("mean %.1f, w %.2f", a$mu, a$w))
  a$rate <- round(a$rate, 2)
  show(wide(a[c("record", "rule", "cell", "rate")], c("record", "rule"), "cell"))
  any(e$blamed & decides)
}

rule4 <- function() {
  say("\nRule 4. Rivals. Another sign than the mean on the complete record, 20 later estimates, tau .10")
  v <- V[V$arm == "size" & V$n == 20L, ]
  v$rate <- round(v$rate, 3)
  q <- v[v$question == "sign" & v$record %in% c("L", "FL", "F0"), ]
  show(wide(q[c("commitment", "record", "mu", "w", "index", "rate")], c("commitment", "record", "mu", "w"), "index"))
  d <- main(V)
  d <- d[d$question == "sign" & d$record %in% c("L", "FL"), ]
  by <- c(names(CELL), "commitment")
  both <- merge(d[d$index == "tq", ], d[d$index == "skill_crps", c(by, "rate")], by = by)
  both$better <- both$rate.x < both$rate.y
  both$worse <- both$rate.x > both$rate.y
  both$cells <- 1
  say("Cells (10 or more estimates) in which TQ keeps its sign more often than the CRPS skill, by true mean")
  show(stats::aggregate(cbind(better, worse, cells) ~ commitment + mu, both, sum))
  say("Share of programs in which an index puts the right theory before the one that promises too much")
  q <- v[v$question != "sign", ]
  show(wide(q[c("record", "mu", "w", "index", "rate")], c("record", "mu", "w"), "index"))
}

options(width = 200)
sink(file.path(dest, "verdict.txt"), split = TRUE)
valid <- print_gates()
say("\nRule 1. Do the calculated directions hold with an estimated tau and few studies? Published minus complete",
    "record.\n1b (error of a fixed theory) and the sum in 1c (TQ) follow from proofs. They are gates 7 and 6 and no",
    "evidence")
r1 <- c(rule1a(), rule1cd(), rule1e(), rule1f())
print_scores()
r2 <- rule2(10L)
invisible(rule2(20L))
r3 <- rule3a()
blamed <- rule3b()
rule4()
first <- if (all(r1)) "all judged statements stand" else paste("against:", paste(names(r1)[!r1], collapse = ", "))
second <- paste0(if (r2[["record"]]) "interval right" else "interval wrong even", " for the published record, ",
                 if (r2[["complete"]]) "and for the complete one" else "not for the complete one")
third <- if (any(r3[JUDGED])) paste(JUDGED[r3[JUDGED]], collapse = ", ") else "nothing"
model <- function(x) if (r3[[x]]) "works" else "does not work"
fourth <- if (blamed) "more often than by chance" else "no more than by chance"
say("\nRECORD:", if (!valid) "void" else paste0("rule 1: ", first, "; rule 2: ", second,
                                                "; rule 3: selection is shown by ", third,
                                                "; the selection model with the simulated cut-off ",
                                                model(STEP_MODEL[1L]), ", with the chi-square cut-off (not judged) ",
                                                model(STEP_MODEL[2L]),
                                                "; a right theory is blamed ", fourth))
sink()
