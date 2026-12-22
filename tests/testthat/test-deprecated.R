# Old names, and arguments left out, that still work until version 1.0.0:
# each gives a warning of class deprecatedWarning and the result of the new
# form. In 1.0.0 this file goes, with the code that it tests.

expect_deprecated <- function(old, new, text) {
  expect_warning(x <- old, text, fixed = TRUE, class = "deprecatedWarning")
  expect_equal(x, new)
}

test_that("the three HQ wrappers return the columns of qtp_hq()", {
  y <- c(.30, .24, 0)
  new <- qtp_hq(y, .1, .3, alpha = .10, beta = .05)
  expect_deprecated(hq_original(y, .1, .3, .10, .05), new$hq_positive, "use qtp_hq()$hq_positive")
  expect_deprecated(hq_signed(y, .1, .3, .10, .05), new$hq_signed, "use qtp_hq()$hq_signed")
  expect_deprecated(hq_bayes(.30, .10, .20, .10), qtp_hq(.30, .10, .20, .10)$log_bf, "use qtp_hq()$log_bf")
})

test_that("tau left out of qtp_accuracy() is read as 0 with a warning", {
  expect_deprecated(qtp_accuracy(.4, .1, .3), qtp_accuracy(.4, .1, .3, tau = 0),
                    "tau was not given, so 0 was used, which assumes no heterogeneity")
  expect_no_warning(qtp_accuracy(.4, .1, .3, 0, 0))
})

test_that("a commitment rule left out of qtp_founders() is 'provided' with a warning", {
  d <- small_program()
  expect_deprecated(qtp_founders(d), qtp_founders(d, commitment = "provided"),
                    "Choose commitment = 'provided' or 'earliest'")
})

test_that("qtp_sensitivity() takes its old argument and returns its old column", {
  fit <- qtp(small_program(), commitment = "provided", tau = .05)
  new <- qtp_sensitivity(fit, error_rates = .01)
  expect_deprecated(qtp_sensitivity(fit, thresholds = .01), new, "is now called error_rates")
  expect_identical(new$policy, new$holdout)
  expect_error(qtp_sensitivity(fit, .05, thresholds = .01), "give error_rates only")
  # A shortened old name no longer matches, so it stops instead of being ignored.
  expect_error(qtp_sensitivity(fit, threshold = .01), "no other settings than error_rates")
})

test_that("qtp_plot() and qtp_table() still work", {
  periods <- qtp_periods(2001:2002, c(1, 2))
  skip_if_not_installed("knitr")
  expect_warning(x <- qtp_table(periods), "use knitr::kable()", fixed = TRUE, class = "deprecatedWarning")
  expect_s3_class(x, "knitr_kable")
  skip_if_not_installed("ggplot2")
  expect_warning(p <- qtp_plot(periods), "use plot()", fixed = TRUE, class = "deprecatedWarning")
  expect_equal(ggplot2::layer_data(p, 2)$y, c(1, 2))
})

test_that("thresholds without an effect and the argument ci_tol give a warning", {
  fit <- suppressWarnings(qtp(small_program(), commitment = "provided", tau = .05))
  check <- function(...) qtp_check(fit, checks = c("integrity", "calibration", "comparability", "heterogeneity",
                                                      "influence"), B = 0, ...)
  plain <- check()
  for (key in unused_thresholds) {
    old <- stats::setNames(list(4.5), key)
    expect_warning(x <- check(thresholds = old), paste0("Threshold '", key, "' has no effect"),
                   fixed = TRUE, class = "deprecatedWarning")
    expect_identical(x$flags, plain$flags)
  }
  # The whole list of defaults can be passed back, with one entry changed.
  expect_no_warning(check(thresholds = replace(qtp_check_thresholds(), "rstudent", 2.5)))
  expect_warning(x <- check(ci_tol = .01), "use thresholds = list(ci_tol = )", fixed = TRUE,
                 class = "deprecatedWarning")
  expect_identical(x$flags, check(thresholds = list(ci_tol = .01))$flags)
})
