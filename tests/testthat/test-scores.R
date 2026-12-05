test_that("HQ scores match the closed forms and Wald bounds", {
  s <- qtp_score(c(.3, 0, .15, NA), .05, .3, 0)
  expect_equal(s$hq_signed, c(18, -18, 0, NA))
  expect_equal(s$hq_positive, c(18, 0, 0, NA))
  expect_identical(s$log_bf, s$log_lr)
  x <- qtp_score(.5, .2, .3, .15)
  expect_equal(x$log_bf, dnorm(.5, .3, .25, log = TRUE) - dnorm(.5, 0, .2, log = TRUE))
  y <- c(-.4, .1, .3, .7); d <- c(.3, -.2, .3, .5)
  expect_equal(qtp_score(y, .1, d)$log_lr * .1^2, y^2 / 2 - (y - d)^2 / 2)
})

test_that("scaled signed HQ rewards overshooting, as documented", {
  s <- qtp_score(c(.30, .60), .05, .30)
  expect_equal(s$signed_scaled, c(.045, .135))
  expect_equal(s$absolute_error, c(0, .30))
})

test_that("blank (logical NA) inputs are treated as missing, not errors", {
  expect_true(is.na(qtp_score(.3, .05, .3, NA)$log_bf))
  expect_true(is.na(qtp_score(NA, .05, .3)$log_lr))
  expect_error(qtp_score(1:3, 1:2, 1), "length")
  expect_error(qtp_score(.3, -1, .3), "positive")
})

test_that("Bayes factors favouring a commitment the data contradict are flagged", {
  s <- qtp_score(c(.3, .3), .05, c(.3, -.3), .5)
  expect_gt(s$log_bf[2], 0)
  expect_identical(s$bf_misleading, c(FALSE, TRUE))
})

test_that("periods accumulate available scores or propagate missing ones", {
  p <- qtp_periods(c(2021, 2020, 2021, 2022), c(2, 1, NA, NA))
  expect_identical(p$total, c(1, 2, NA_real_))
  expect_identical(p$unscored, c(0L, 1L, 1L))
  expect_identical(p$cumulative, c(1, 3, 3))
  expect_identical(qtp_periods(c(2021, 2020, 2021, 2022), c(2, 1, NA, NA), "propagate")$cumulative,
                   c(1, NA_real_, NA_real_))
  expect_identical(qtp_periods(c(2020, 2021), c(NA, 1))$cumulative, c(NA_real_, 1))
})
