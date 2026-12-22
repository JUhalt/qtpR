test_that("CRPS matches numerical integration and reduces to absolute error", {
  a <- qtp_accuracy(.45, se = .1, delta = .3, delta_se = .05, tau = .08)
  sd <- sqrt(.1^2 + .05^2 + .08^2)
  integrand <- function(x) (pnorm(x, .3, sd) - (x >= .45))^2
  numeric_crps <- integrate(integrand, -3, .45)$value + integrate(integrand, .45, 4)$value
  expect_equal(a$crps, numeric_crps, tolerance = 1e-6)
  expect_equal(a$pred_sd, sd)
  expect_equal(a$z, .15 / sd)
  expect_equal(a$log_score, dnorm(.45, .3, sd, log = TRUE))
  tiny <- qtp_accuracy(c(.2, .5), se = 1e-8, delta = .3, tau = 0)
  expect_equal(tiny$crps, c(.1, .2), tolerance = 1e-6)
})

test_that("coverage indicators follow the predictive interval", {
  a <- qtp_accuracy(c(.3, .3 + 1.9 * .1, .3 + 2 * .1), se = .1, delta = .3, tau = 0)
  expect_identical(a$covered_95, c(TRUE, TRUE, FALSE))
  expect_true(all(c("covered_50", "covered_80") %in% names(a)))
})

test_that("a missing commitment uncertainty gives NA scores; a stated 0 is a point prediction", {
  one <- qtp_accuracy(.4, .1, .3, NA, tau = 0)
  expect_true(all(is.na(unlist(one))))
  x3 <- qtp_accuracy(c(.4, .2, .3), .1, .3, c(.05, NA, NA), tau = .05)
  expect_true(all(is.na(unlist(x3[2:3, ]))))
  expect_equal(x3[1, ], qtp_accuracy(.4, .1, .3, .05, tau = .05))
  expect_false(isTRUE(all.equal(qtp_accuracy(.4, .1, .3, NA, 0)$crps, qtp_accuracy(.4, .1, .3, 0, 0)$crps)))
  point <- qtp_accuracy(.4, .1, .3, 0, tau = 0)
  expect_equal(point$pred_sd, .1)
  expect_equal(point$crps, normal_crps(.4, .3, .1))
  # Elements that are not scored may be missing, and keep their former values.
  x <- qtp_accuracy(c(.4, .2, NA), .1, c(.3, NA, .3), c(0, NA, NA), tau = .05)
  expect_equal(x$pred_sd, rep(sqrt(.1^2 + .05^2), 3))
  expect_true(all(is.na(x$crps[2:3])))
  expect_equal(x[1, ], qtp_accuracy(.4, .1, .3, 0, tau = .05)[1, ])
})

test_that("DerSimonian-Laird tau matches a hand calculation", {
  y <- c(.2, .35, .5, .3); s <- c(.05, .06, .04, .05)
  w <- 1 / s^2; mu <- sum(w * y) / sum(w); q <- sum(w * (y - mu)^2)
  expected <- sqrt(max(0, (q - 3) / (sum(w) - sum(w^2) / sum(w))))
  expect_equal(unname(qtp_tau(y, s)), expected)
  by <- qtp_tau(c(y, .1), c(s, .05), c(rep("a", 4), "b"))
  expect_equal(unname(by["a"]), expected)
  expect_true(is.na(by["b"]))
})

test_that("the reference forecaster only uses strictly earlier years", {
  year <- c(2001, 2001, 2002, 2003); y <- c(.2, .4, .3, .9); s <- rep(.05, 4)
  ref <- qtpR:::reference_forecast(year, y, s, rep("r", 4), rep(0, 4))
  expect_true(all(is.na(ref$ref_delta[1:2])))
  expect_equal(ref$ref_delta[3], .3)
  changed <- qtpR:::reference_forecast(year, replace(y, 4, -5), s, rep("r", 4), rep(0, 4))
  expect_equal(changed$ref_delta[1:4], ref$ref_delta[1:4])
})

test_that("cluster-robust SE treats rows from one cluster as one unit", {
  x <- c(1, 1, 1, -1)
  expect_true(is.na(qtpR:::cluster_se(x, rep("a", 4))))
  g <- c("a", "a", "b", "c")
  d <- tapply(x - mean(x), g, sum)
  expect_equal(qtpR:::cluster_se(x, g), sqrt(3 / 2 * sum(d^2)) / 4)
  expect_equal(qtpR:::cluster_se(x, factor(g, levels = c("a", "b", "c", "d"))), qtpR:::cluster_se(x, g))
  expect_equal(qtpR:::cluster_se(c(x, 9), c(g, NA)), qtpR:::cluster_se(x, g))
})

test_that("coverage columns carry the level as given", {
  a <- qtp_accuracy(.3, .1, .2, tau = 0, levels = c(.5, .95, .954, .975, .995))
  expect_identical(grep("^covered_", names(a), value = TRUE),
                   paste0("covered_", c("50", "95", "95.4", "97.5", "99.5")))
})

test_that("qtp_tau() says what it leaves out", {
  x <- c(.2, .35, .5, .3)
  expect_warning(t0 <- qtp_tau(x, c(.05, .05, 0, -.1)), "2 observation(s) with an SE of 0 or less", fixed = TRUE)
  expect_equal(t0, qtp_tau(x[1:2], .05))
  expect_silent(qtp_tau(c(x, NA), .05))
  expect_error(qtp_tau(as.character(x), .05), "must be numeric")
})
