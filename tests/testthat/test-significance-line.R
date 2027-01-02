# The check significance_line: the test of studies/sim24-selection-line, with
# the parts for typed values and rows of one source of studies/sim25-rounded-results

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
    do.call(rbind, lapply(which(abs(x) < 1), function(i) {
      f <- function(u) stats::dnorm(u + line, m / r$se[i], sqrt(1 + t2 / r$se[i]^2))
      int <- function(g, lo) stats::integrate(function(u) g(u) * f(u), lo, 1, rel.tol = 1e-11)$value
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
    do.call(rbind, lapply(i[abs(d$y[i] / d$s[i] - line) < 1], function(j) {
      v <- all[short == need[j] & abs(all / d$s[j] - line) < 1]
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
  expect_equal(got$expected, sum(r$p))
  # Nothing is unpublished here. Read as exact values, they would speak more for selection
  expect_gt(got$p, .05)
  expect_lt(check_significance_line(d$y + 1e-7, d$s, d$relation)$p, got$p)
  # Selection is harder to see in typed values, and the stated chance says so
  expect_lt(got$power, published$power)
})

test_that("rows of one source add to the variance and never lower it", {
  d <- line_data()
  one <- check_significance_line(d$estimate, d$se, d$relation)
  expect_identical(check_significance_line(d$estimate, d$se, d$relation, d$source_id), one)
  # Each result three times under one source: no more evidence than once
  i <- rep(seq_len(nrow(d)), 3)
  three <- check_significance_line(d$estimate[i], d$se[i], d$relation[i], d$source_id[i])
  apart <- check_significance_line(d$estimate[i], d$se[i], d$relation[i])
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
  expect_match(f$message, "Left out: 1 of 2 relations (fewer than 5 estimates, or commitments of 0 or of both signs).", fixed = TRUE)
  d$delta <- 0
  f <- fit(d, commitment = "provided")
  expect_identical(as.character(f$severity), "skipped")
  expect_match(f$message, "no relation can be used. Left out: 2 of 2 relations", fixed = TRUE)
  # The study that gave the commitment
  f <- fit(line_data()[c("source_id", "relation", "year", "estimate", "se", "metric")], commitment = "earliest")
  expect_match(f$message, "Left out: [0-9]+ studies that a commitment was taken from\\.")
})

test_that("significance_line runs for single studies and gives at most a note", {
  d <- line_data()
  f <- line_flag(d)
  expect_identical(f$severity, "skipped")
  expect_match(f$message, "single_studies = TRUE", fixed = TRUE)
  f <- line_flag(d, single_studies = TRUE)
  expect_identical(f$severity, "note")
  expect_match(f$message, "\\(about [0-9]+ expected\\) and [0-9]+ just below it: more above than expected")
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
  expect_match(clean$message, "this test would find it in (about|more than) [0-9]+% of such records, provided that")
  expect_match(clean$message, "This does not show that the record is complete.", fixed = TRUE)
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
  expect_true(as.character(f$severity) %in% c("ok", "note"))
  f <- suppressWarnings(qtp_check(fit, checks = "comparability", B = 0, single_studies = FALSE))$flags
  expect_identical(as.character(f$severity[f$check == "significance_line"]), "skipped")
})
