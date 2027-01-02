# The check significance_line: the test of studies/sim24-selection-line, with
# the parts for typed values and rows of one source of studies/sim25-rounded-results,
# and for converted and coded values of studies/sim27-converted-results

# Values of x = z - 1.96 that count: not within .03 of p = .05 or p = .01
counts <- function(x) abs(x) < 1 & abs(x) >= .03 & abs(x - stats::qnorm(.995) + stats::qnorm(.975)) >= .03

line_data <- function() {
  set.seed(4)
  d <- data.frame(relation = rep(c("a", "b"), each = 300), se = stats::runif(600, .05, .15))
  d$estimate <- .2 + .1 * stats::rnorm(600) + d$se * stats::rnorm(600)
  below <- d$estimate < stats::qnorm(.975) * d$se
  # Of the results below the line, every fifth one is published
  d <- d[!below | cumsum(below) %% 5 == 0, ]
  d <- d[stats::ave(seq_len(nrow(d)), d$relation, FUN = seq_along) <= 60, ]
  d$source_id <- paste0("s", seq_len(nrow(d)))
  d$year <- 2000 + seq_len(nrow(d)) %/% 10
  d$delta <- .2
  d$anchor_type <- "theory_derived"
  d$metric <- "d"
  d
}
line_flag <- function(d, ...) {
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  f <- suppressWarnings(qtp_check(fit, checks = "comparability", B = 0, ...))$flags
  f$severity <- as.character(f$severity)
  f[f$check == "significance_line", ]
}

test_that("significance_line agrees with its definition, worked out by numerical integration", {
  d <- line_data()
  got <- check_significance_line(d$estimate, d$se, d$relation)
  line <- stats::qnorm(.975)
  rows <- lapply(split(d, d$relation), function(r) {
    Q <- function(t) sum((r$estimate - stats::weighted.mean(r$estimate, 1 / (r$se^2 + t)))^2 / (r$se^2 + t)) - nrow(r) + 1
    t2 <- stats::uniroot(Q, c(0, 1), tol = 1e-14)$root
    m <- stats::weighted.mean(r$estimate, 1 / (r$se^2 + t2))
    x <- r$estimate / r$se - line
    do.call(rbind, lapply(which(counts(x)), function(i) {
      f <- function(u) stats::dnorm(u + line, m / r$se[i], sqrt(1 + t2 / r$se[i]^2))
      part <- function(g, lo, hi) stats::integrate(function(u) g(u) * f(u), lo, hi, rel.tol = 1e-11)$value
      p1 <- stats::qnorm(.995) - line
      int <- function(g, lo) (if (lo < 0) part(g, -1, -.03) else 0) + part(g, .03, p1 - .03) + part(g, p1 + .03, 1)
      W <- int(function(u) 1 + 0 * u, -1)
      e <- int(identity, -1) / W
      p <- int(function(u) 1 + 0 * u, 0) / W
      c(x = x[i], p = p, e = e, V = int(function(u) (u - e)^2, -1) / W, c = int(identity, 0) / W - p * e)
    }))
  })
  r <- as.data.frame(do.call(rbind, rows))
  b <- sum(r$c) / sum(r$V)
  z <- (sum((r$x > 0) - r$p) - b * sum(r$x - r$e)) / sqrt(sum(r$p * (1 - r$p)) - b * sum(r$c))
  expect_equal(got$p, stats::pnorm(-z), tolerance = 1e-7)
  expect_identical(got$above + got$below, nrow(r))
  expect_lt(got$p, .01)
  expect_true(got$power > .3 && got$power < 1)
})

test_that("estimates with two decimals are compared with the values they can take", {
  set.seed(6)
  d <- data.frame(relation = rep(c("a", "b"), each = 60), s = stats::runif(120, .03, .06))
  d$y <- .1 + .1 * stats::rnorm(120) + d$s * stats::rnorm(120)
  published <- check_significance_line(d$y, d$s, d$relation)
  d$y <- round(d$y, 2)
  d$s <- round(d$s, 2)
  got <- check_significance_line(d$y, d$s, d$relation)
  # The same by listing every number with at most two decimals
  line <- stats::qnorm(.975)
  all <- (-300:300) / 100
  short <- vapply(all, function(v) nchar(sub("^-?[0-9]+\\.?", "", format(v, drop0trailing = TRUE))), 0L)
  need <- vapply(d$y, function(v) nchar(sub("^-?[0-9]+\\.?", "", format(v, drop0trailing = TRUE))), 0L)
  r <- do.call(rbind, lapply(split(seq_len(120), d$relation), function(i) {
    t2 <- tau2_estimate(d$y[i], d$s[i]^2, "PM")
    m <- stats::weighted.mean(d$y[i], 1 / (d$s[i]^2 + t2))
    do.call(rbind, lapply(i[counts(d$y[i] / d$s[i] - line)], function(j) {
      v <- all[short == need[j] & counts(all / d$s[j] - line)]
      half <- .5 * 10^-need[j]
      P <- stats::pnorm(v + half, m, sqrt(t2 + d$s[j]^2)) - stats::pnorm(v - half, m, sqrt(t2 + d$s[j]^2))
      P <- P / sum(P)
      u <- v / d$s[j] - line
      data.frame(x = d$y[j] / d$s[j] - line, p = sum(P[u > 0]), e = sum(P * u), V = sum(P * u^2) - sum(P * u)^2,
                 c = sum((P * u)[u > 0]) - sum(P[u > 0]) * sum(P * u))
    }))
  }))
  b <- sum(r$c) / sum(r$V)
  z <- (sum((r$x > 0) - r$p) - b * sum(r$x - r$e)) / sqrt(sum(r$p * (1 - r$p)) - b * sum(r$c))
  expect_equal(got$p, stats::pnorm(-z), tolerance = 1e-9)
  expect_equal(got$expected, sum(r$p) + b * sum(r$x - r$e))
  # Nothing is unpublished here. Read as exact values, they would speak more for selection
  expect_gt(got$p, .05)
  expect_lt(check_significance_line(d$y + 1e-7, d$s, d$relation, max_shift = Inf)$p, got$p)
  # Selection is harder to see in typed values, and the stated chance says so
  expect_lt(got$power, published$power)
})

test_that("the printed numbers never contradict the finding", {
  # More above than expected is a z above 0. The slope belongs to both
  for (i in 1:30) {
    set.seed(i)
    g <- rep(1:3, each = 30)
    s <- stats::runif(90, .05, .15)
    got <- check_significance_line(.15 + .1 * stats::rnorm(90) + s * stats::rnorm(90), s, g)
    expect_identical(got$p < .5, got$above > got$expected)
  }
  # This record had 58 above the line, 59 expected without the slope, and p = .024
  set.seed(120)
  g <- rep(1:6, each = 50)
  s <- stats::runif(300, .05, .15)
  got <- check_significance_line(.15 + .1 * stats::rnorm(300) + s * stats::rnorm(300), s, g)
  expect_lt(got$p, .05)
  expect_identical(got$above, 58L)
  expect_lt(got$expected, 57)
})

test_that("typed values are recognized on every scale and in every storage format", {
  set.seed(6)
  d <- data.frame(relation = rep(c("a", "b"), each = 60), s = round(stats::runif(120, .03, .06), 2))
  d$y <- round(.1 + .1 * stats::rnorm(120) + d$s * stats::rnorm(120), 2)
  test <- function(y, s) unlist(check_significance_line(y, s, d$relation)[c("p", "power", "expected", "same", "shift", "hidden")])
  got <- test(d$y, d$s)
  expect_false(anyNA(got))
  float <- function(x) readBin(writeBin(x, raw(), size = 4L), "double", length(x), size = 4L)
  expect_equal(test(float(d$y), float(d$s)), got, tolerance = 1e-5)
  for (k in c(1e-3, 10, 1000)) expect_equal(test(d$y * k, d$s * k), got, tolerance = 1e-6)
  # Large numbers with decimals that do not matter count as exact, and the test stays quick
  s <- stats::runif(40, 5e3, 1.5e4)
  y <- 2e4 + 1e4 * stats::rnorm(40) + s * stats::rnorm(40)
  money <- function(y, s) check_significance_line(y, s, rep(1:2, each = 20))$p
  expect_lt(system.time(typed <- money(round(y, 2), round(s, 2)))[["elapsed"]], 5)
  expect_equal(typed, money(y, s), tolerance = 1e-4)
})

test_that("correlations that were typed and changed to Fisher z are found again", {
  # All studies have 200 persons, so only a few values of z are possible
  set.seed(8)
  s <- 1 / sqrt(197)
  r <- round(tanh(.15 + .1 * stats::rnorm(120) + stats::rnorm(120) * s), 2)
  got <- check_significance_line(atanh(r), rep(s, 120), rep("a", 120))
  # The same by listing every correlation with at most two decimals
  line <- stats::qnorm(.975)
  t2 <- tau2_estimate(atanh(r), rep(s^2, 120), "PM")
  m <- mean(atanh(r))
  d <- do.call(rbind, lapply(r[counts(atanh(r) / s - line)], function(v) {
    k <- if (round(v * 100) %% 10 == 0) 1:9 / 10 else setdiff(1:99, 10 * 1:9) / 100
    h <- if (round(v * 100) %% 10 == 0) .05 else .005
    k <- k[counts(atanh(k) / s - line)]
    P <- stats::pnorm(atanh(k + h), m, sqrt(t2 + s^2)) - stats::pnorm(atanh(k - h), m, sqrt(t2 + s^2))
    P <- P / sum(P)
    u <- atanh(k) / s - line
    data.frame(x = atanh(v) / s - line, p = sum(P[u > 0]), e = sum(P * u), V = sum(P * u^2) - sum(P * u)^2,
               c = sum((P * u)[u > 0]) - sum(P[u > 0]) * sum(P * u))
  }))
  b <- sum(d$c) / sum(d$V)
  z <- (sum((d$x > 0) - d$p) - b * sum(d$x - d$e)) / sqrt(sum(d$p * (1 - d$p)) - b * sum(d$c))
  expect_equal(got$p, stats::pnorm(-z), tolerance = 1e-9)
  expect_false(got$hidden)
  # The chance to find strong selection is not stated for them: it was too high in sim27
  expect_true(is.na(got$power))
  few <- ifelse(seq_along(r) %% 3 == 0, atanh(r), .15 + .1 * stats::rnorm(120) + stats::rnorm(120) * s)
  expect_false(is.na(check_significance_line(few, rep(s, 120), rep("a", 120))$power))
  d <- data.frame(relation = "a", source_id = paste0("s", 1:120), year = 2001, estimate = atanh(r), se = s, delta = .2,
                  delta_se = 0, anchor_type = "theory_derived", anchor_year = 2000, metric = "fisher_z")
  f <- line_flag(d, single_studies = TRUE)
  expect_identical(f$severity, "ok")
  expect_match(f$message, "How often this test would find strong selection is not stated, because that calculation is not reliable for correlations with few decimals.", fixed = TRUE)
  # Also if Fisher z was rounded to 3, 4 or 6 decimals
  for (k in c(3, 4, 6)) expect_equal(check_significance_line(round(atanh(r), k), rep(s, 120), rep("a", 120))$p, got$p, tolerance = .005)
  # Estimates with three decimals are not taken for correlations with two. A few fit one
  # with one decimal by luck (.203 is atanh(.2)), at most 2 in 100
  y <- round(stats::rnorm(2000, .2, .1), 3)
  found <- typed_r_decimals(y, rep(.08, 2000))
  expect_true(all(found %in% c(1, 99)))
  expect_lt(mean(found == 1), .02)
  expect_identical(typed_r_decimals(round(atanh(c(.37, -.37, .2, .123)), 6), rep(.08, 4)), c(2, 2, 1, 3))
  # A correlation of .08 gives .080. Among values with two decimals, .08 is no correlation
  r <- c(.08, .09, .37, .41, .22)
  expect_identical(typed_r_decimals(round(atanh(r), 3), rep(.07, 5)), rep(2, 5))
  expect_identical(typed_r_decimals(r, rep(.07, 5)), rep(99, 5))
})

test_that("values that hide how they were typed are not tested", {
  # Log odds ratios with two decimals, changed to d
  set.seed(8)
  s <- round(stats::runif(120, .03, .06), 2)
  y <- round(.15 + .1 * stats::rnorm(120) + stats::rnorm(120) * s, 2)
  test <- function(y, s, source = seq_along(y)) check_significance_line(y, s, rep("a", length(y)), source)
  k <- sqrt(3) / pi
  got <- test(y * k, s * k)
  expect_true(got$hidden)
  expect_true(is.na(got$p))
  # As typed, the same values repeat as often, and their decimals explain it
  expect_equal(test(y, s)$same, got$same)
  expect_false(test(y, s)$hidden)
  expect_true(test(round(y * k, 4), round(s * k, 4))$hidden)
  # Equal rows of one source are no sign of rounding
  y2 <- .1 + .1 * stats::rnorm(60) + stats::runif(60, .05, .15)
  s2 <- stats::runif(60, .05, .15)
  expect_identical(test(rep(y2, 2), rep(s2, 2), rep(1:60, 2))$same, 0)
  expect_true(test(rep(y2, 2), rep(s2, 2))$hidden)
  d <- data.frame(relation = "a", source_id = paste0("s", 1:120), year = 2001, estimate = y * k, se = s * k, delta = .2,
                  delta_se = 0, anchor_type = "theory_derived", anchor_year = 2000, metric = "d")
  f <- line_flag(d, single_studies = TRUE)
  expect_identical(f$severity, "skipped")
  expect_match(f$message, "pairs from different sources have the same z.*Use three or more decimals at every step")
})

test_that("results known only as p < .05 or p < .01 do not count", {
  set.seed(1)
  n <- round(exp(stats::runif(300, log(50), log(400))))
  s <- 1 / sqrt(n - 3)
  g <- rep(c("a", "b", "c"), each = 100)
  y <- rep(c(0, .15, .3), each = 100) + .1 * stats::rnorm(300) + s * stats::rnorm(300)
  # One in three significant results is coded as p = .05 or p = .01
  k <- y / s > stats::qnorm(.975) & seq_len(300) %% 3 == 0
  q <- stats::qt(ifelse(y / s > stats::qnorm(.995), .995, .975), n - 2)
  coded <- ifelse(k, atanh(q / sqrt(q^2 + n - 2)), y)
  expect_lt(check_significance_line(coded, s, g, gap = 0)$p, .03)
  got <- check_significance_line(coded, s, g)
  expect_gt(got$p, .05)
  expect_gte(got$at_limit, sum(k))
  d <- data.frame(relation = g, source_id = paste0("s", 1:300), year = 2001, estimate = coded, se = s, delta = .2, delta_se = 0,
                  anchor_type = "theory_derived", anchor_year = 2000, metric = "z")
  expect_match(line_flag(d, single_studies = TRUE)$message, paste("Not counted:", got$at_limit, "result(s) within .03 of z = 1.96 or 2.58"), fixed = TRUE)
  # With 22 or more persons the z of d computed from p = .05 lies in the gap
  for (n in c(22, 100)) expect_true(stats::qt(.975, n - 2) / sqrt(1 + stats::qt(.975, n - 2)^2 / (2 * n)) - stats::qnorm(.975) < .03)
})

test_that("rows of one source add to the variance and never lower it", {
  d <- line_data()
  one <- check_significance_line(d$estimate, d$se, d$relation)
  expect_identical(check_significance_line(d$estimate, d$se, d$relation, d$source_id), one)
  # Each result three times under one source: no more evidence than once
  i <- rep(seq_len(nrow(d)), 3)
  three <- check_significance_line(d$estimate[i], d$se[i], d$relation[i], d$source_id[i])
  apart <- check_significance_line(d$estimate[i], d$se[i], d$relation[i], max_shift = Inf)
  expect_lt(apart$p, one$p / 10)
  expect_gt(three$p, apart$p * 10)
  expect_gt(three$p, one$p / 5)
})

test_that("significance_line says what it left out", {
  d <- line_data()
  fit <- function(d, ...) {
    f <- suppressWarnings(qtp_check(suppressWarnings(qtp(d, ...)), checks = "comparability", B = 0, single_studies = TRUE))$flags
    f[f$check == "significance_line", ]
  }
  d$delta[d$relation == "b"] <- 0
  f <- fit(d, commitment = "provided")
  expect_match(f$message, "Left out: 1 of 2 relations (fewer than 5 estimates, or commitments that are missing, 0 or of both signs).", fixed = TRUE)
  d$delta <- 0
  f <- fit(d, commitment = "provided")
  expect_identical(as.character(f$severity), "skipped")
  expect_match(f$message, "no relation can be used. Left out: 2 of 2 relations", fixed = TRUE)
  # The study that gave the commitment
  f <- fit(line_data()[c("source_id", "relation", "year", "estimate", "se", "metric")], commitment = "earliest")
  expect_match(f$message, "Left out: 18 estimate\\(s\\) from studies that a commitment was taken from\\.")
})

test_that("significance_line runs for single studies and gives at most a note", {
  d <- line_data()
  f <- line_flag(d)
  expect_identical(f$severity, "skipped")
  expect_match(f$message, "single_studies = TRUE", fixed = TRUE)
  f <- line_flag(d, single_studies = TRUE)
  expect_identical(f$severity, "note")
  expect_match(f$message, "\\(about [0-9]+ expected without selection\\) and [0-9]+ just below it: more above than expected")
  expect_match(f$message, "Chance alone does it in up to 7 of 100 records.", fixed = TRUE)
  # The direction of the commitment counts, not the sign of the estimates
  turned <- d
  turned$estimate <- -d$estimate
  turned$delta <- -.2
  expect_equal(line_flag(turned, single_studies = TRUE)$value, f$value)
  turned$delta <- .2
  expect_identical(line_flag(turned, single_studies = TRUE)$severity, "skipped")
  # Without the surplus just above the line
  x <- d$estimate / d$se - stats::qnorm(.975)
  clean <- line_flag(d[!(x > 0 & x < 1 & seq_along(x) %% 5 > 0), ], single_studies = TRUE)
  expect_identical(clean$severity, "ok")
  expect_match(clean$message, "this test would find it in (at least about|more than) [0-9]+% of such records, provided that")
  expect_match(clean$message, "This does not show that the record is complete.", fixed = TRUE)
  # The detailed view prints this message although the check passes
  fit <- suppressWarnings(qtp(d[!(x > 0 & x < 1 & seq_along(x) %% 5 > 0), ], commitment = "provided"))
  out <- paste(utils::capture.output(print(suppressWarnings(qtp_check(fit, checks = "comparability", B = 0, single_studies = TRUE)),
                                           detail = TRUE, width = 800)), collapse = "\n")
  expect_match(out, "\\[PASS\\] Within 1 of z = 1.96, .*This does not show that the record is complete")
  expect_no_match(out, "\\[PASS\\][^\n]*, significance_line")
})

test_that("significance_line is skipped for raw correlations, small relations and few results", {
  d <- line_data()
  expect_match(line_flag(d, single_studies = TRUE, scale = "r")$message, "Use Fisher z (see ?qtp_fisher_z).", fixed = TRUE)
  expect_match(line_flag(d[names(d) != "metric"], single_studies = TRUE)$message, "name their metric", fixed = TRUE)
  few <- d
  few$relation <- paste0("r", rep(1:30, each = 4))
  expect_match(line_flag(few, single_studies = TRUE)$message, "no relation can be used. Left out: 30 of 30 relations", fixed = TRUE)
  expect_match(line_flag(d[1:8, ], single_studies = TRUE)$message, "too few results to test", fixed = TRUE)
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  expect_error(qtp_check(fit, single_studies = NA), "single_studies must be TRUE or FALSE", fixed = TRUE)
  expect_error(qtp_check(fit, single_study = TRUE), "Unknown argument", fixed = TRUE)
})

test_that("reviews of single samples run significance_line by default", {
  ex <- function(f) utils::read.csv(system.file("extdata", f, package = "qtpR"))
  fit <- suppressWarnings(qtp_reviews(ex("tpb-ib-samples.csv"), ex("tpb-ib-reviews.csv"), ex("tpb-ib-membership.csv")))
  f <- suppressWarnings(qtp_check(fit, checks = "comparability", B = 0))$flags
  f <- f[f$check == "significance_line", ]
  expect_identical(nrow(f), 1L)
  # Nearly all results are significant here, so the check cannot say anything
  expect_match(f$message, "too few results to test (15 within 1 of z = 1.96)", fixed = TRUE)
  f <- suppressWarnings(qtp_check(fit, checks = "comparability", B = 0, single_studies = FALSE))$flags
  expect_match(f$message[f$check == "significance_line"], "for single studies only", fixed = TRUE)
})
