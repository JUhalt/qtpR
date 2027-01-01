# Could the package print a 95% interval for the typical size of a miss? See README.md.
# From the top folder of the repository, one to two minutes with one process:
#   Rscript --vanilla studies/size-of-a-miss/run.R [part ...]
# Parts: level, width, shared, programs, sheet (default: all)
part <- commandArgs(TRUE)
if (!length(part)) part <- c("level", "width", "shared", "programs", "sheet")
OUT <- "studies/size-of-a-miss"
options(width = 170)
save_csv <- function(x, file, digits = 5) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  utils::write.csv(x, file.path(OUT, file), row.names = FALSE, na = "")
}
section <- function(x) cat("\n==== ", x, "\n", sep = "")
show <- function(x, digits = 3) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  print(x, row.names = FALSE)
}
cells_of <- function(...) expand.grid(..., stringsAsFactors = FALSE)

# Notation. R relations with k later sources each. Commitment r is off by b_r.
# M_r is the mean error of its sources: N(b_r, V0). V_r is the squared SE of M_r,
# from the spread of the k sources: V0 times a chi-square / df, with k - 1 df.
# The b_r are N(beta, omega^2). The typical size of a miss is m = sqrt(beta^2 + omega^2).
# An interval for m^2 holds all values x for which a sum over the relations lies
# between the 2.5% and the 97.5% point of chi-square(R). The sums fall in x. So
# the interval misses m exactly if a sum is beyond its limit at x = m^2.
#   plain     sum of M_r^2 / (x + V_r) for both limits, as if V_r were the true variance
#   two sums  the same for the upper limit. For the lower limit each term is first turned
#             from a squared t into a squared normal value (studies/stated-sds-together)
#   pooled    one variance for all relations: the mean of the V_r
HIGH <- function(R) stats::qchisq(.975, R)
LOW <- function(R) stats::qchisq(.025, R)
normal_from_t <- function(T2, k) stats::qnorm(stats::pt(-sqrt(T2), k - 1))^2
t_from_normal <- function(W, k) stats::qt(stats::pnorm(-sqrt(W)), k - 1)^2

# ------------------------------------------------------------ level
# Unit: V0 = 1. g = m^2 / V0, x = share of beta^2 in m^2
NODES <- local({                                   # Gauss-Legendre on (0, 1)
  n <- 40; i <- seq_len(n - 1); b <- i / sqrt(4 * i^2 - 1)
  J <- matrix(0, n, n); J[cbind(i, i + 1)] <- b; J[cbind(i + 1, i)] <- b
  e <- eigen(J, symmetric = TRUE)
  list(x = (e$values + 1) / 2, w = e$vectors[1, ]^2)
})
cdf_T2 <- function(q, k, g, x) {                   # P(M^2 / (m^2 + V) <= q)
  s <- stats::qchisq(NODES$x, k - 1) / (k - 1); beta <- sqrt(x * g); sd <- sqrt((1 - x) * g + 1); out <- numeric(length(q))
  for (i in seq_along(s)) {
    h <- sqrt(q * (g + s[i]))
    out <- out + NODES$w[i] * (stats::pnorm((h - beta) / sd) - stats::pnorm((-h - beta) / sd))
  }
  out
}
p_sum <- function(cdf, R, cut, n = 2^11) {         # P(sum of R independent terms <= cut), by convolution
  h <- 1.02 * cut / n; L <- 2 * n
  conv <- function(a, b) Re(stats::fft(stats::fft(c(a, numeric(n))) * stats::fft(c(b, numeric(n))), inverse = TRUE))[seq_len(n)] / L
  a <- pmax(0, diff(cdf(h * (0:n)))); total <- NULL; m <- R
  while (m > 0) {
    if (m %% 2 == 1) total <- if (is.null(total)) a else conv(total, a)
    m <- m %/% 2
    if (m > 0) a <- conv(a, a)
  }
  stats::approx((seq_len(n) - 1 + R / 2) * h + h / 2, cumsum(total), cut, rule = 2)$y
}
miss_rates <- function(R, k, g, x) {
  too_low <- p_sum(function(q) cdf_T2(q, k, g, x), R, LOW(R))                           # upper limit below m
  plain <- 1 - p_sum(function(q) cdf_T2(q, k, g, x), R, HIGH(R))                        # lower limit above m
  repaired <- 1 - p_sum(function(w) cdf_T2(t_from_normal(w, k), k, g, x), R, HIGH(R))
  # pooled: the sum of M^2 is a scaled noncentral chi-square, and the mean of V has R (k - 1) df
  df <- R * (k - 1); sd2 <- 1 + (1 - x) * g; mean_V <- stats::qchisq(NODES$x, df) / df
  below <- function(cut) sum(NODES$w * stats::pchisq(cut * (g + mean_V) / sd2, R, ncp = R * x * g / sd2))
  c(plain = plain + too_low, plain_lower_limit = plain, two_sums = repaired + too_low, pooled = 1 - below(HIGH(R)) + below(LOW(R)))
}
if ("level" %in% part) {
  # Checks: with (nearly) known variances and beta = 0 the level is exact; m = 0 gives F(1, k - 1)
  for (R in c(5, 20)) stopifnot(abs(miss_rates(R, 1e7, 1, 0)[c("plain", "pooled")] - .05) < 2e-3)
  stopifnot(abs(cdf_T2(c(.1, 1, 4), 5, 0, 0) - stats::pf(c(.1, 1, 4), 1, 4)) < 1e-4)
  level <- cells_of(mean_error_share = c(0, .5, 1), m2_by_V0 = c(.1, .5, 2, 10), k = c(3, 5, 10, 20), R = c(5, 10, 20))[4:1]
  level <- cbind(level, t(mapply(miss_rates, level$R, level$k, level$m2_by_V0, level$mean_error_share)))
  save_csv(level, "level.csv")
  section("Independent relations, normal errors, the same true variance: share of intervals that miss (nominal .05). Worst case over m^2 / V0 and the share of the mean error")
  show(stats::aggregate(cbind(plain, plain_lower_limit, two_sums, pooled) ~ k + R, level, max))
}

# ------------------------------------------------------------ simulation
# One cell with N programs. same: correlation of the errors of one source in two
# relations, if every source reports all relations. SD of a source: .1414 (SE and tau .10 each)
draw_programs <- function(N, R, k, m, misses = "normal", same = 0, se = "equal") {
  z <- matrix(stats::rnorm(N * R), N)
  b <- switch(misses, normal = z * m, "normal with a mean error" = (z + 1) * m * sqrt(.5),
              "one in five has an SD eight times as large" = z * ifelse(stats::runif(N * R) < .2, 8, 1) * m / sqrt(.2 * 64 + .8))
  spread <- if (se == "equal") rep(1, R) else exp(seq(-1, 1, length.out = R))           # largest SD 7.4 times the smallest
  sd <- sqrt(.02) * spread / sqrt(mean(spread^2))
  S <- matrix(stats::rnorm(N * k), N); M <- V <- matrix(0, N, R)
  for (r in seq_len(R)) {
    y <- b[, r] + sd[r] * (sqrt(same) * S + sqrt(1 - same) * matrix(stats::rnorm(N * k), N))
    M[, r] <- rowMeans(y); V[, r] <- rowSums((y - M[, r])^2) / (k - 1) / k
  }
  list(b = b, M = M, V = V)
}
outside <- function(low_sum, high_sum, R) mean(low_sum > HIGH(R) | high_sum < LOW(R))

# ------------------------------------------------------------ width
if ("width" %in% part) {
  no_noise <- data.frame(R = c(5, 10, 20, 35))
  no_noise$lower <- sqrt(no_noise$R / HIGH(no_noise$R)); no_noise$upper <- sqrt(no_noise$R / LOW(no_noise$R)); no_noise$ratio <- no_noise$upper / no_noise$lower
  section("No noise in the later studies: limits as a multiple of the root mean squared miss")
  show(no_noise, 2)
  save_csv(no_noise, "width-no-noise.csv", 4)

  set.seed(81); N <- 4000L
  limit <- function(f, target, top) {               # the x >= 0 at which a falling sum reaches its target, by bisection
    lo <- numeric(N); hi <- rep(top, N); zero <- f(lo) <= target
    for (i in 1:24) { mid <- (lo + hi) / 2; up <- f(mid) > target; lo[up] <- mid[up]; hi[!up] <- mid[!up] }
    ifelse(zero, 0, (lo + hi) / 2)
  }
  width <- cells_of(R = c(5, 10, 20), k = c(3, 10), m = c(.05, .10))[3:1]
  width <- cbind(width, t(mapply(function(m, k, R) {
    d <- draw_programs(N, R, k, m); top <- max(rowSums(d$M^2)) / LOW(R); T2 <- function(x) d$M^2 / (x + d$V)
    lower <- limit(function(x) rowSums(matrix(normal_from_t(T2(x), k), N)), HIGH(R), top); upper <- limit(function(x) rowSums(T2(x)), LOW(R), top)
    c(median_lower = stats::median(sqrt(lower)), median_upper = stats::median(sqrt(upper)), lower_is_0 = mean(lower == 0), misses = mean(lower > m^2 | upper < m^2))
  }, width$m, width$k, width$R)))
  save_csv(width, "width.csv", 4)
  section("The interval of the two sums with noise: normal misses of typical size m, independent sources, SD of a source .14")
  show(width)
}

# ------------------------------------------------------------ shared
# The variance V0 is known, and every source reports all relations. Given the
# shared part z of the means, the M_r are independent N(z sqrt(c V0), m^2 + (1 - c) V0)
if ("shared" %in% part) {
  known <- cells_of(R = c(5, 10, 20, 50, 200, 1000), m = c(.05, .10), same = c(0, .5, .9), k = 3)[4:1]
  z <- seq(-8, 8, by = .01); pz <- stats::dnorm(z) / sum(stats::dnorm(z))
  known$misses <- mapply(function(k, same, m, R) {
    V0 <- .02 / k; own <- m^2 + (1 - same) * V0
    below <- function(cut) stats::pchisq(cut * (m^2 + V0) / own, R, ncp = R * same * V0 * z^2 / own)
    sum(pz * (1 - below(HIGH(R)) + below(LOW(R))))
  }, known$k, known$same, known$m, known$R)
  stopifnot(abs(known$misses[known$same == 0] - .05) < 1e-8)
  save_csv(known, "shared-known.csv", 4)
  section("Known variances, all sources report all relations, 3 sources: share of intervals that miss. same: correlation of the errors of one source")
  show(stats::reshape(known, idvar = c("k", "same", "m"), timevar = "R", direction = "wide"))
}

# ------------------------------------------------------------ programs
# typical: the two sums, against m. these: an interval for the root mean squared miss
# of THESE commitments, from noncentral F with the mean of V in the place of V0. ratio: the interval for m^2 / V0 from F.
# spread: the SD of the misses alone, from the deviations of the M_r from their mean,
# if (1 - same) V0 is known. Each column is the share that misses
if ("programs" %in% part) {
  set.seed(82); N <- 5000L
  shapes <- c("normal", "normal with a mean error", "one in five has an SD eight times as large")
  cells <- rbind(cells_of(m = c(.05, .10), k = c(3, 10), R = c(5, 10, 20), misses = shapes, same = 0, se = "equal"),
                 cells_of(m = c(.05, .10), k = c(3, 10), R = c(5, 10, 20), misses = "normal", same = 0, se = "uneven"),
                 cells_of(m = c(.05, .10), k = c(3, 10), R = c(5, 10, 20), misses = shapes[1:2], same = c(.5, .9), se = "equal"))[6:1]
  programs <- cbind(cells, t(mapply(function(se, same, misses, R, k, m) {
    d <- draw_programs(N, R, k, m, misses, same, se); T2 <- d$M^2 / (m^2 + d$V); df <- R * (k - 1)
    f <- rowMeans(d$M^2) / rowMeans(d$V); p <- stats::pf(f, R, df, ncp = R * rowMeans(d$b^2) / rowMeans(d$V))
    own <- rowSums((d$M - rowMeans(d$M))^2) / (m^2 + (1 - same) * .02 / k)
    c(typical = outside(rowSums(matrix(normal_from_t(T2, k), N)), rowSums(T2), R), these = mean(p < .025 | p > .975),
      ratio = if (misses == "normal" && se == "equal") mean(abs(stats::pf(f / (1 + m^2 * k / .02), R, df) - .5) > .475) else NA,
      spread = if (misses == "normal" && se == "equal") outside(own, own, R - 1) else NA)
  }, cells$se, cells$same, cells$misses, cells$R, cells$k, cells$m)))
  save_csv(programs, "programs.csv", 4)
  section("Share of intervals that miss, largest over 3 or 10 sources and m = .05 or .10 (Monte Carlo SE .003 at .05)")
  show(stats::aggregate(cbind(typical, these, ratio, spread) ~ R + same + se + misses, programs, max, na.action = stats::na.pass))
}

# ------------------------------------------------------------ sheet
if ("sheet" %in% part) {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
  fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
  s <- fit$rows[fit$rows$included & !is.na(fit$rows$crps), ]
  relations <- tapply(s$relation, s$source_id, function(x) length(unique(x)))
  founder <- suppressWarnings(qtp_check(fit, checks = "comparability", B = 0))$founder
  founder <- founder[!is.na(founder$source_lo), ]
  sheet <- data.frame(what = c("rows", "scored rows", "scored relations", "sources of scored rows", "of these with two or more relations",
                               "relations with 3 or more later sources", "fewest later sources among them", "median", "most"),
                      value = c(nrow(tpb), nrow(s), length(unique(s$relation)), length(relations), sum(relations > 1),
                                nrow(founder), min(founder$sources), stats::median(founder$sources), max(founder$sources)))
  save_csv(sheet, "sheet.csv")
  section("The bundled sheet")
  show(sheet)
}
