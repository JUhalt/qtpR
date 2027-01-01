# Partial correlations as relations of their own (issue 10)

residual_r <- function(d, q) {
  e <- stats::resid(stats::lm(as.matrix(d[1:2]) ~ as.matrix(d[2 + seq_len(q)])))
  stats::cor(e)[1, 2]
}

test_that("the t value of a regression gives the partial correlation and n - q", {
  set.seed(1)
  d <- as.data.frame(matrix(stats::rnorm(60 * 5), 60, dimnames = list(NULL, c("x", "y", "a", "b", "c"))))
  d$y <- d$y + .3 * d$x + .4 * d$a
  m <- summary(stats::lm(y ~ x + a + b + c, d))
  t <- m$coefficients["x", "t value"]
  expect_equal(t / sqrt(t^2 + m$df[2]), residual_r(d, 3), tolerance = 1e-12)
  expect_identical(m$df[2] + 2, 60 - 3)
})

test_that("the Fisher z SE with n - q matches simulated partial correlations", {
  skip_on_cran()
  set.seed(11)
  n <- 30
  q <- 5
  z <- replicate(4000, {
    Z <- matrix(stats::rnorm(n * q), n)
    x <- Z[, 1] + stats::rnorm(n)
    y <- Z[, 1] + .3 * (x - Z[, 1]) + stats::rnorm(n)
    atanh(residual_r(data.frame(x, y, Z), q))
  })
  # Monte Carlo SE of the ratio: 1 / sqrt(8000) = .011. With n it would be 1.11
  expect_equal(stats::sd(z) / qtp_fisher_z(0, n - q)$se, 1, tolerance = .045)
})

test_that("two versions that differ only in a unique effect are compared", {
  r <- c(.18, .12, .09, .08, -.04, .18, .20, .17, .13, .07)
  z <- qtp_fisher_z(r, n = rep(c(150, 250), 5) - 1)
  rows <- function(version, year, delta) {
    data.frame(relation = "x_to_y_given_m", source_id = paste0("s", 1:10), year = 2006:2015,
               estimate = z$estimate, se = z$se, theory_version = version, anchor_year = year,
               anchor_type = "theory_derived", delta = atanh(delta), delta_se = 0, metric = "fisher_z",
               effect_type = "partial", delta_effect_type = "partial")
  }
  fit <- suppressWarnings(qtp(rbind(rows("v1", 1995, .22), rows("v2", 2005, .11)), commitment = "provided"))
  p <- qtp_versions(fit)$pairs
  expect_identical(p$n, 9L)   # the first study has no earlier evidence for the reference
  expect_gt(p$difference, 0)
  f <- qtp_check(fit, checks = "comparability", B = 0)$flags
  expect_identical(as.character(f$severity[f$check == "effect_type"]), "ok")
})

test_that("effect_type notes partial effects of different kinds", {
  d <- data.frame(relation = "x_to_y_given_m", source_id = paste0("s", 1:6), year = 2001:2006,
                  estimate = c(.07, .12, .15, .10, .08, .13), se = .08, delta = .1, delta_se = 0,
                  anchor_year = 2000, anchor_type = "theory_derived", metric = "fisher_z",
                  effect_type = "partial", delta_effect_type = "partial")
  found <- function(d, commitment = "provided", ...) {
    fit <- suppressWarnings(qtp(d, commitment = commitment, ...))
    f <- qtp_check(fit, checks = "comparability", B = 0)$flags
    f[f$check == "effect_type", ]
  }
  expect_note <- function(f, text) {
    expect_identical(as.character(f$severity), "note")
    expect_identical(f$statistic, "partial_kinds")
    expect_match(f$message, text, fixed = TRUE)
  }
  expect_note(found(transform(d, effect_type = rep(c("partial_r", "beta"), 3))),
              "1 relation (x_to_y_given_m: beta, partial r; commitment: partial r)")
  # All rows are of one kind, but the commitment is of another
  expect_note(found(transform(d, effect_type = "beta")), "(x_to_y_given_m: beta; commitment: partial r)")
  expect_note(found(transform(d, effect_type = " SR ")), "(x_to_y_given_m: semipartial r; commitment: partial r)")
  # Synonyms of one kind are no difference
  expect_identical(as.character(found(transform(d, effect_type = rep(c("partial_r", "pr"), 3)))$severity), "ok")
  expect_identical(as.character(found(transform(d, effect_type = "beta", delta_effect_type = "standardized_beta"))$severity), "ok")
  # A commitment without a label has the kind of the founding source
  first <- d[setdiff(names(d), c("delta", "delta_se", "anchor_year", "anchor_type", "delta_effect_type"))]
  expect_note(found(transform(first, effect_type = rep(c("partial_r", "beta"), c(1, 5))), "earliest"),
              "(x_to_y_given_m: beta; commitment: partial r)")
  expect_identical(as.character(found(transform(first, effect_type = "beta"), "earliest")$severity), "ok")
  # Two relations
  two <- rbind(transform(d, effect_type = "beta"), transform(d, relation = "a_to_b", effect_type = "sr"))
  expect_note(found(two), "2 relations (a_to_b: semipartial r; commitment: partial r")
})
