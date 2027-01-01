# Three questions about several commitments at once: are their stated SDs right,
# are they too high or too low on average, and which of two programs is more
# accurate? See README.md.
# From the top folder of the repository, about ten minutes with one process:
#   Rscript --vanilla studies/stated-sds-together/run.R [part ...]
# Parts: exact, shared, shape, chi, mean, size, programs, package (default: all)
part <- commandArgs(TRUE)
if (!length(part)) part <- c("exact", "shared", "shape", "chi", "mean", "size", "programs", "package")
OUT <- "studies/stated-sds-together"
options(width = 170)
save_csv <- function(x, file, digits = 4) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  utils::write.csv(x, file.path(OUT, file), row.names = FALSE)
}
section <- function(x) cat("\n==== ", x, "\n", sep = "")
show <- function(x, digits = 3) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  print(x, row.names = FALSE)
}
var_mean <- function(y) rowSums((y - rowMeans(y))^2) / (ncol(y) - 1) / ncol(y)   # squared SE of each row mean

# Notation. One relation has k later sources, each with one mean. M is the mean
# of their errors (source mean minus commitment), V its squared SE from the
# spread of the sources, u the stated SD. T2 = M^2 / (u^2 + V). The check
# commitment_off takes p = 2 pt(-sqrt(T2), k - 1).
# holm        smallest p times the number of relations (in the package)
# sum_narrow  sum of qnorm(p / 2)^2 against the upper chi-square point: are the
#             misses of all relations together larger than stated?
# sum_wide    sum of T2 against the lower chi-square point: smaller than stated?
joint <- function(T2, k) {
  R <- ncol(T2)
  p <- 2 * stats::pt(-sqrt(T2), k - 1)
  c(holm = mean(do.call(pmin, as.data.frame(p)) * R < .05),
    sum_narrow = mean(rowSums(stats::qnorm(p / 2)^2) > stats::qchisq(.95, R)),
    sum_wide = mean(rowSums(T2) < stats::qchisq(.05, R)))
}

# ------------------------------------------------------------ exact
# Equal variances within a relation: V = V0 S, and S has a chi-square law / df.
# P(T2 <= q) if the error of the commitment is N(beta, omega^2): integral over S
NODES <- local({                                   # Gauss-Legendre on (0, 1)
  n <- 60; i <- seq_len(n - 1); b <- i / sqrt(4 * i^2 - 1)
  J <- matrix(0, n, n); J[cbind(i, i + 1)] <- b; J[cbind(i + 1, i)] <- b
  e <- eigen(J, symmetric = TRUE)
  list(x = (e$values + 1) / 2, w = e$vectors[1, ]^2)
})
cdf_T2 <- function(q, k, u, V0, omega = u, beta = 0) {
  s <- stats::qchisq(NODES$x, k - 1) / (k - 1); sd <- sqrt(omega^2 + V0); out <- numeric(length(q))
  for (i in seq_along(s)) {
    h <- sqrt(q * (u^2 + V0 * s[i]))
    out <- out + NODES$w[i] * (stats::pnorm((h - beta) / sd) - stats::pnorm((-h - beta) / sd))
  }
  out
}
as_T2 <- function(w, k) stats::qt(stats::pnorm(-sqrt(w)), k - 1)^2      # T2 that belongs to qnorm(p / 2)^2 = w
# P(sum of independent terms <= cut), by convolution. `cdfs`: one cdf per kind, `times`: how many of each
p_sum <- function(cdfs, times, cut, n = 2^12) {
  h <- 1.02 * cut / n; L <- 2 * n
  conv <- function(a, b) Re(stats::fft(stats::fft(c(a, numeric(n))) * stats::fft(c(b, numeric(n))), inverse = TRUE))[seq_len(n)] / L
  tot <- NULL
  for (j in which(times > 0)) {
    a <- pmax(0, diff(cdfs[[j]](h * (0:n)))); m <- times[j]
    while (m > 0) {
      if (m %% 2 == 1) tot <- if (is.null(tot)) a else conv(tot, a)
      m <- m %/% 2
      if (m > 0) a <- conv(a, a)
    }
  }
  stats::approx((seq_len(n) - 1 + sum(times) / 2) * h + h / 2, cumsum(tot), cut, rule = 2)$y
}
# `bad` relations have an error N(beta, omega^2), the others N(0, u^2)
exact <- function(k, R, u, V0, omega = u, beta = 0, bad = R) {
  n <- c(bad, R - bad)
  T2 <- list(function(q) cdf_T2(q, k, u, V0, omega, beta), function(q) cdf_T2(q, k, u, V0))
  z2 <- lapply(T2, function(f) function(w) f(as_T2(w, k)))
  one <- stats::qt(.05 / (2 * R), k - 1)^2
  c(holm = 1 - T2[[1]](one)^n[1] * T2[[2]](one)^n[2],
    sum_narrow = 1 - p_sum(z2, n, stats::qchisq(.95, R)),
    sum_wide = p_sum(T2, n, stats::qchisq(.05, R)),
    known_se = 1 - p_sum(T2, n, stats::qchisq(.95, R)))   # sum of T2, as if the SE of the mean were known
}
if ("exact" %in% part) {
  # Checks: no later noise gives chi-square(1), an exact commitment gives F(1, k - 1), and the sums are right
  q <- c(.001, .1, 1, 4, 10)
  stopifnot(abs(cdf_T2(q, 3, 1, 0) - stats::pchisq(q, 1)) < 1e-10, abs(cdf_T2(q, 3, 0, 1) - stats::pf(q, 1, 2)) < 1e-4)
  for (R in c(2, 12, 35)) stopifnot(abs(p_sum(list(function(q) stats::pchisq(q, 1)), R, stats::qchisq(.05, R)) - .05) < 2e-4)

  section("Every stated SD is right: share of programs with a finding at .05. rho: share of the later mean in the variance")
  level <- expand.grid(rho = c(0, .1, .25, .5, .75, .9, 1), R = c(2, 6, 12, 35), k = c(3, 5, 10, 20, 40))[3:1]
  level <- cbind(level, t(mapply(function(k, R, rho) exact(k, R, sqrt(1 - rho), rho), level$k, level$R, level$rho)))
  save_csv(level, "level.csv", 5)
  show(stats::aggregate(cbind(holm, sum_narrow, sum_wide, known_se) ~ k, level, max), 4)

  section("All stated SDs wrong by the same factor. SE .10, tau .10")
  power <- expand.grid(real_by_stated = c(2, .5), k = c(5, 10, 20, 40), R = c(6, 12), u = c(.05, .10))[4:1]
  power <- cbind(power, t(mapply(function(k, R, u, f) exact(k, R, u, .02 / k, f * u), power$k, power$R, power$u,
                                 power$real_by_stated))[, 1:3])
  save_csv(power, "power.csv")
  show(power)

  section("One commitment off. SE, tau and stated SD .10. exactly: by that many stated SDs; plus chance: on average, with its own N(0, .10^2)")
  off <- expand.grid(k = c(10, 20, 40), R = c(6, 12), miss = c(2, 3, 4, 5), how = c("exactly", "plus chance"), stringsAsFactors = FALSE)[4:1]
  off <- cbind(off, t(mapply(function(k, R, miss, how)
    exact(k, R, .1, .02 / k, if (how == "exactly") 1e-9 else .1, miss * .1, 1), off$k, off$R, off$miss, off$how))[, 1:2])
  save_csv(off, "one-off.csv")
  show(off[off$miss > 2, ])
}

# ------------------------------------------------------------ shared
if ("shared" %in% part) {
  section("Right SDs, the same sources in all relations. same: correlation of the errors of one source in two relations")
  set.seed(1)
  N <- 20000L
  cells <- expand.grid(k = c(5, 10, 20), R = c(6, 12, 23), u = c(.03, .05, .10), same = c(0, .5, .9),
                       se = c("equal", "uneven"), stringsAsFactors = FALSE)[5:1]
  shared <- cbind(cells, t(mapply(function(se, same, u, R, k) {
    s <- if (se == "equal") rep(.10, k) else exp(seq(log(.03), log(.30), length.out = k))
    sd <- rep(sqrt(s^2 + .15^2), each = N)
    S <- matrix(stats::rnorm(N * k), N)
    T2 <- vapply(seq_len(R), function(r) {
      y <- stats::rnorm(N, 0, u) + sd * (sqrt(same) * S + sqrt(1 - same) * matrix(stats::rnorm(N * k), N))
      rowMeans(y)^2 / (u^2 + var_mean(y))
    }, numeric(N))
    joint(T2, k)
  }, cells$se, cells$same, cells$u, cells$R, cells$k)))
  save_csv(shared, "shared.csv")
  show(stats::aggregate(cbind(holm, sum_narrow, sum_wide) ~ same + R, shared, max))
}

# ------------------------------------------------------------ shape
if ("shape" %in% part) {
  set.seed(2)
  N <- 20000L
  # All have mean 0 and SD 1
  two <- function(n, p) { far <- stats::runif(n) < p; gap <- sqrt(.9 / (p * (1 - p))); far * gap - p * gap + sqrt(.1) * stats::rnorm(n) }
  draw <- function(shape, n) switch(shape, normal = stats::rnorm(n), "t, 3 df" = stats::rt(n, 3) / sqrt(3),
    "skewness 2" = stats::rexp(n) - 1, "a tenth far to one side" = two(n, .1),
    "one in five larger" = stats::rnorm(n) * sqrt(ifelse(stats::runif(n) < .2, 4.2, .2)),
    "one in twenty far off" = stats::rnorm(n) * sqrt(ifelse(stats::runif(n) < .05, 10, .5 / .95)))
  one <- function(R, k, u, tau, se, error, effect) {
    T2 <- vapply(seq_len(R), function(r) {
      y <- u * draw(error, N) + matrix(tau * draw(effect, N * k) + stats::rnorm(N * k, 0, se), N)
      rowMeans(y)^2 / (u^2 + var_mean(y))
    }, numeric(N))
    joint(T2, k)
  }
  a <- expand.grid(R = c(6, 12, 35), k = c(10, 20), u = .10, tau = .10, se = .10,
                   error = c("one in five larger", "t, 3 df", "one in twenty far off"), effect = "normal", stringsAsFactors = FALSE)
  b <- expand.grid(R = c(6, 12), k = c(5, 10, 20), u = c(.03, .10), tau = .25, se = .05, error = "normal",
                   effect = c("skewness 2", "t, 3 df", "a tenth far to one side"), stringsAsFactors = FALSE)
  shape <- rbind(a, b)
  shape <- cbind(shape, t(mapply(one, shape$R, shape$k, shape$u, shape$tau, shape$se, shape$error, shape$effect)))
  save_csv(shape, "not-normal.csv")
  section("Right SDs, but errors of the commitments or true effects that are not normal")
  show(shape)
}

# ------------------------------------------------------------ chi
dl <- function(y, v) {                             # DerSimonian-Laird tau^2, one relation per row
  w <- 1 / v; W <- rowSums(w); m <- rowSums(w * y) / W
  pmax(0, (rowSums(w * (y - m)^2) - ncol(y) + 1) / (W - rowSums(w^2) / W))
}
if ("chi" %in% part) {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  set.seed(3)
  cells <- expand.grid(k = c(3, 5, 10, 20), u = c(.03, .10), tau_by = c("DL", "PM"), stringsAsFactors = FALSE)[3:1]
  n <- 2000L
  chi <- cbind(cells, finding = mapply(function(by, u, k) {
    s2 <- c(.02, rep(.15, k - 1))^2
    mean(replicate(n, sum(replicate(12, {
      y <- stats::rnorm(1, 0, u) + stats::rnorm(k, 0, sqrt(s2 + .15^2))
      w <- 1 / (s2 + tau2_estimate(y, s2, by))
      (sum(w * y) / sum(w))^2 / (u^2 + 1 / sum(w))
    })) > stats::qchisq(.95, 12)))
  }, cells$tau_by, cells$u, cells$k))
  save_csv(chi, "chi-square.csv")
  section("The chi-square test of 12 pooled errors against right SDs, its SE taken as known. One SE of .02 among .15, tau .15")
  show(chi)
}

# ------------------------------------------------------------ mean
if ("mean" %in% part) {
  section("t interval of the mean error, one error per relation, normal errors with unequal variances: share that misses")
  set.seed(4)
  N <- 40000L
  sds <- list(equal = function(R) rep(1, R), "one precise" = function(R) c(.05, rep(.3, R - 1)),
              "one imprecise" = function(R) c(1, rep(.1, R - 1)), spread = function(R) exp(seq(log(.05), log(1), length.out = R)))
  cells <- expand.grid(R = c(2, 3, 5, 12, 35), sds = names(sds), stringsAsFactors = FALSE)[2:1]
  cells$misses <- mapply(function(s, R) {
    d <- matrix(stats::rnorm(N * R), N) * rep(sds[[s]](R), each = N)
    mean(abs(rowMeans(d)) > stats::qt(.975, R - 1) * sqrt(var_mean(d)))
  }, cells$sds, cells$R)
  save_csv(cells, "mean-error.csv")
  show(cells)
}

# ------------------------------------------------------------ size
if ("size" %in% part) {
  # Interval for the typical size m of the misses: the values m for which neither
  # sum finds a stated variance of m wrong. Both sums fall in m, so the interval
  # misses the true m if a sum is beyond its limit there.
  section("Interval for the typical size of the misses: share that misses (SD of a source .15)")
  set.seed(5)
  N <- 20000L
  size <- list("the same in all relations" = .10, "half exact, half .20" = c(0, .2), "one in five .40, the rest .05" = c(.4, rep(.05, 4)))
  cells <- expand.grid(k = c(3, 10), R = c(5, 12, 35), same = c(0, .5, .9), misses_of = names(size), stringsAsFactors = FALSE)[4:1]
  cells <- cells[cells$same == 0 | cells$misses_of == names(size)[1], ]
  cells$misses <- mapply(function(of, same, R, k) {
    om <- rep_len(size[[of]], R); S <- matrix(stats::rnorm(N * k), N); low <- high <- numeric(N)
    for (r in seq_len(R)) {
      y <- stats::rnorm(N, 0, om[r]) + .15 * (sqrt(same) * S + sqrt(1 - same) * matrix(stats::rnorm(N * k), N))
      T2 <- rowMeans(y)^2 / (mean(om^2) + var_mean(y))
      low <- low + stats::qnorm(stats::pt(-sqrt(T2), k - 1))^2; high <- high + T2
    }
    mean(low > stats::qchisq(.975, R) | high < stats::qchisq(.025, R))
  }, cells$misses_of, cells$same, cells$R, cells$k)
  save_csv(cells, "typical-size.csv")
  show(cells)
}

# ------------------------------------------------------------ programs
crps <- function(z, sd) sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi))
if ("programs" %in% part) {
  set.seed(6)
  N <- 10000L
  SE <- function(se, k) if (se == "uneven") exp(seq(log(.03), log(.30), length.out = k)) else rep(as.numeric(se), k)
  # Four numbers per program of 6 relations with k studies each. Every commitment is off by b and stated as exact
  program <- function(k, b, se, tau) {
    out <- 0
    for (r in 1:6) {
      v <- matrix(SE(se, k)^2, N, k, byrow = TRUE); y <- matrix(stats::rnorm(N * k, b, sqrt(v + tau^2)), N)
      t2 <- dl(y, v); w <- 1 / (v + t2); W <- rowSums(w); m <- rowSums(w * y) / W; sd <- sqrt(v + t2)
      out <- out + cbind(absolute = abs(m), squared = rowMeans(y)^2 - var_mean(y), squared_pooled = m^2 - 1 / W,
                         crps = rowMeans(crps(y / sd, sd)), crps_minus_expected = rowMeans(crps(y / sd, sd) - sd / sqrt(pi))) / 6
    }
    out
  }
  better <- list("noisy field, right" = list(b = 0, se = ".12", tau = .15), "same field, right" = list(b = 0, se = ".10", tau = .10),
                 "uneven SEs, right" = list(b = 0, se = "uneven", tau = .10), "precise field, right, many studies" = list(b = 0, se = ".05", tau = .05))
  worse <- list("precise field, off by .05" = list(b = .05, se = ".05", tau = .05), "same field, off by .05" = list(b = .05, se = ".10", tau = .10),
                "uneven SEs, off by .05" = list(b = .05, se = "uneven", tau = .10), "noisy field, off by .05" = list(b = .05, se = ".12", tau = .15))
  pairs <- do.call(rbind, lapply(1:4, function(i) {
    few_right <- i < 4                             # which of the two programs has few studies
    many <- with(if (few_right) worse[[i]] else better[[i]], program(40, b, se, tau))
    do.call(rbind, lapply(c(3, 5, 10, 20, 40), function(k) {
      few <- with(if (few_right) better[[i]] else worse[[i]], program(k, b, se, tau))
      first <- if (few_right) few < many else many < few
      data.frame(more_accurate = names(better)[i], less_accurate = names(worse)[i],
                 k_more_accurate = if (few_right) k else 40, k_less_accurate = if (few_right) 40 else k, t(colMeans(first)))
    }))
  }))

  # SEs computed from the estimate pull the random-effects mean, and hardly the mean of the sources
  M <- 20000L; k <- 20L
  cells <- expand.grid(tau = c(0, .1), people = c(30, 60, 150), measure = c("r", "d"), stringsAsFactors = FALSE)[3:1]
  own <- cbind(cells, t(mapply(function(measure, n, tau) {
    if (measure == "r") {
      z <- atanh(.4) + tau * matrix(stats::rnorm(M * k), M); true <- mean(tanh(atanh(.4) + tau * stats::qnorm(stats::ppoints(4001))))
      y <- tanh(z + matrix(stats::rnorm(M * k), M) / sqrt(n - 3)); v <- (1 - y^2)^2 / (n - 1)
    } else {
      true <- .8; mu <- .8 + tau * matrix(stats::rnorm(M * k), M)
      y <- matrix(stats::rnorm(M * k, mu, sqrt(4 / n)), M) / sqrt(matrix(stats::rchisq(M * k, n - 2), M) / (n - 2)) * (1 - 3 / (4 * n - 9))
      v <- 4 / n + y^2 / (2 * n)
    }
    w <- 1 / (v + dl(y, v))
    c(random_effects = mean(rowSums(w * y) / rowSums(w)) - true, mean_of_sources = mean(y) - true)
  }, cells$measure, cells$people, cells$tau)))
  save_csv(own, "own-se.csv")
  section("Mean error of the later mean when each SE is computed from its estimate (r = .40, d = .80, 20 studies)")
  show(own, 4)

  # The pairs again, with k later studies per relation in both programs
  both <- do.call(rbind, lapply(1:4, function(i) do.call(rbind, lapply(c(3, 5, 10, 20), function(k) {
    first <- with(better[[i]], program(k, b, se, tau)) < with(worse[[i]], program(k, b, se, tau))
    data.frame(more_accurate = names(better)[i], less_accurate = names(worse)[i], k_more_accurate = k, k_less_accurate = k, t(colMeans(first)))
  }))))
  pairs <- rbind(pairs, both)
  save_csv(pairs, "programs.csv")
  section("Share of pairs of programs (6 relations each) in which the more accurate one has the lower value")
  show(pairs[-(1:2)]); print(unique(pairs[1:2]), row.names = FALSE)

  # Expected CRPS minus the value that the forecast expects. Real variance of an estimate V, stated P, error b
  absmean <- function(b, w) sqrt(w) * 2 * stats::dnorm(b / sqrt(w)) + b * (2 * stats::pnorm(b / sqrt(w)) - 1)
  minus <- function(b, P, V = .02) absmean(b, V + P) - 2 * sqrt(P / pi)
  wide <- expand.grid(off_by = c(0, .05, .10), stated = c("right tau, exact", "SD .10", "SD .20", "tau .15", "tau .20", "SEs a quarter too large"),
                      stringsAsFactors = FALSE)[2:1]
  P <- c(.02, .03, .06, .01 + .15^2, .01 + .20^2, .125^2 + .01)[match(wide$stated, unique(wide$stated))]
  wide$crps_minus_expected <- minus(wide$off_by, P)
  save_csv(wide, "crps-minus-expected.csv")
  section("CRPS minus its expected value (real SE .10 and tau .10, commitment exact unless it states an SD). Lower looks better; a right program has 0")
  show(wide, 4)
}

# ------------------------------------------------------------ package
if ("package" %in% part) {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  quiet <- suppressWarnings
  file <- function(x) system.file("extdata", x, package = "qtpR")
  out <- NULL
  note <- function(what, value) out <<- rbind(out, data.frame(what = what, value = value))
  founder <- function(fit) quiet(qtp_check(fit, checks = "comparability", B = 0))$founder
  # The code of ?qtp_aggregate and ?qtp
  measure <- function(f) { se <- (f$source_hi - f$source_lo) / (2 * stats::qt(.975, f$sources - 1)); mean((f$delta - f$source_mean)^2 - se^2, na.rm = TRUE) }

  tpb <- qtp_read(file("tpb.csv"))
  fit <- quiet(qtp(tpb, commitment = "earliest")); s <- fit$rows[fit$rows$included & !is.na(fit$rows$crps), ]
  f <- founder(fit)
  per_source <- tapply(s$relation, s$source_id, function(x) length(unique(x)))
  note("TPB sheet, earliest: scored relations", length(unique(s$relation)))
  note("TPB sheet, earliest: relations in the table founder", length(unique(f$relation)))
  note("TPB sheet, earliest: fewest sources of a relation in founder", min(f$sources))
  note("TPB sheet, earliest: commitments with a p-value", sum(!is.na(f$p_off)))
  note("TPB sheet, earliest: scored sources", length(per_source))
  note("TPB sheet, earliest: of these with two or more relations", sum(per_source > 1))
  note("TPB sheet, earliest: mean squared error of the commitments (noise taken out)", measure(f))
  note("TPB sheet, earliest: mean absolute pooled error", mean(abs(f$dev)))
  note("TPB sheet, earliest: CRPS minus its expected value", mean(s$crps - s$pred_sd / sqrt(pi)))
  for (x in c("tpb-ib", "itt")) {
    r <- quiet(qtp_reviews(qtp_read(file(paste0(x, "-samples.csv")), type = "samples"), qtp_read(file(paste0(x, "-reviews.csv")), type = "reviews"),
                           qtp_read(file(paste0(x, "-membership.csv")), type = "membership")))
    f <- founder(r)
    note(paste(x, "reviews: commitments tested"), sum(!is.na(f$p_off)))
    note(paste(x, "reviews: smallest Holm-corrected p"), min(f$p_holm, na.rm = TRUE))
  }

  # A sheet made by hand: the code of the help pages against the rows
  set.seed(7)
  sheet <- function(relation, k, delta, delta_se) data.frame(relation, source_id = paste0(relation, "_", seq_len(k)), year = 2000 + seq_len(k),
    estimate = stats::rnorm(k, .3, .1), se = .08, delta, delta_se, anchor_type = "theory_derived", anchor_year = 1999, anchor_id = NA)
  d <- rbind(sheet("a", 10, .30, .05), sheet("b", 10, .35, .05), sheet("c", 2, .80, .05))
  f <- founder(quiet(qtp(d, commitment = "provided")))
  e <- split(d$estimate - d$delta, d$relation)[c("a", "b")]
  stopifnot(identical(f$relation, c("a", "b")),    # relation c has 2 later estimates: left out without a message
            all.equal(measure(f), mean(vapply(e, function(x) mean(x)^2 - stats::var(x) / length(x), 0))),
            all.equal(as.vector(stats::t.test(f$delta - f$source_mean)$conf.int), as.vector(stats::t.test(-vapply(e, mean, 0))$conf.int)))

  # Twelve commitments that state an SD of .60 and miss by about .01
  d <- do.call(rbind, lapply(sprintf("r%02d", 1:12), sheet, k = 20, delta = .30, delta_se = .60)); d$delta <- d$delta + rep(stats::rnorm(12, 0, .01), each = 20)
  fit <- quiet(qtp(d, commitment = "provided")); x <- quiet(qtp_check(fit, B = 0))
  worst <- function(check) as.character(x$flags$severity[x$flags$check == check])
  stopifnot(identical(worst("commitment_off"), "ok"), identical(worst("coverage_wide"), "ok"))
  note("12 stated SDs of .60, misses of about .01: commitment_off and coverage_wide pass, smallest Holm-corrected p", min(x$founder$p_holm))
  note("12 stated SDs of .60, misses of about .01: mean z^2", qtp_aggregate(fit)$mean_z2)
  save_csv(out, "package.csv", 6)
  section("With the package")
  print(out, digits = 3, right = FALSE, row.names = FALSE)
}
