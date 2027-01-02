# The check significance_line: the test of studies/sim24-selection-line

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

test_that("significance_line runs for single studies and gives at most a note", {
  d <- line_data()
  f <- line_flag(d)
  expect_identical(f$severity, "skipped")
  expect_match(f$message, "single_studies = TRUE", fixed = TRUE)
  f <- line_flag(d, single_studies = TRUE)
  expect_identical(f$severity, "note")
  expect_match(f$message, "more above than expected", fixed = TRUE)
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
  expect_match(clean$message, "this test would find it in about [0-9]+% of such records")
})

test_that("significance_line is skipped for raw correlations, small relations and few results", {
  d <- line_data()
  expect_match(line_flag(d, single_studies = TRUE, scale = "r")$message, "Use Fisher z (see ?qtp_fisher_z).", fixed = TRUE)
  expect_match(line_flag(d[names(d) != "metric"], single_studies = TRUE)$message, "name their metric", fixed = TRUE)
  few <- d
  few$relation <- paste0("r", rep(1:30, each = 4))
  expect_match(line_flag(few, single_studies = TRUE)$message, "too few results to test (0 within", fixed = TRUE)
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
