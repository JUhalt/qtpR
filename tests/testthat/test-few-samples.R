# The tests of qtp_progress() when tau was estimated: every null draw has its own
# tau, from the confidence distribution that the samples give (progress_tau2()).

few <- function(n, tau = .15, se = .05, seed = 1) {
  set.seed(seed)
  s <- rep_len(se, n)
  list(estimate = stats::rnorm(n, .3, sqrt(tau^2 + s^2)), se = s, paper = seq_len(n), paper_cor = 0,
       tau_gen = tau, tau_samples = n)
}
few_sheets <- function(n = 6, papers = seq_len(n), relation = "r") {
  set.seed(3)
  samples <- data.frame(sample_id = paste0("s", 1:n), paper_id = paste0("p", papers), relation = relation,
                        year = 2010 + papers, estimate = stats::rnorm(n, .3, .15), se = .05, metric = "fisher_z")
  reviews <- data.frame(review_id = c("R1", "R2", "R3"), relation = relation, year = c(2000, 2004, 2008),
                        cutoff_year = c(2000, 2004, 2008), estimate = c(.10, .35, .32), se = c(.06, .04, .03),
                        tau = c(.15, .14, .15), k = c(8, 16, 30), metric = "fisher_z")
  list(samples = samples, reviews = reviews)
}
few_fit <- function(sheets, ...)
  suppressWarnings(qtp_reviews(sheets$samples, sheets$reviews, membership = FALSE, ...))

test_that("the quantiles of tau^2 are exact with equal SEs and invert Q otherwise", {
  p <- c(.0005, .025, .3, .5, .8, .975, .9995)
  for (n in c(2, 3, 5, 12, 60)) {
    l <- few(n)
    exact <- pmax(0, sum((l$estimate - mean(l$estimate))^2) / stats::qchisq(1 - p, n - 1) - .05^2)
    expect_equal(progress_tau2(l, p) + .05^2, exact + .05^2, tolerance = 1e-3)
  }
  l <- few(15, se = seq(.02, .2, length.out = 15))
  solved <- vapply(p, function(q) tau_q_solve(l$estimate, l$se^2, stats::qchisq(1 - q, 14)), 0)
  expect_equal(progress_tau2(l, p), solved, tolerance = 1e-4)
  # The Q-profile interval that qtp_check() reports is the middle 95%.
  ci <- tau_stats(l$estimate, l$se^2)
  expect_equal(sqrt(progress_tau2(l, c(.025, .975))), sqrt(c(ci[["tau2_lo"]], ci[["tau2_hi"]])), tolerance = 1e-4)
  # Estimates that agree give no heterogeneity at any probability.
  l$estimate[] <- .3
  expect_identical(progress_tau2(l, p), numeric(length(p)))
})

test_that("samples that share papers count for less in the quantiles of tau^2", {
  l <- few(12, se = seq(.03, .1, length.out = 12))
  l$paper <- c(1, 1, 1, 2, 2, 3, 4, 4, 4, 4, 5, 6)
  l$paper_cor <- .6
  # Mean and variance of Q at a given tau^2, from the full matrices
  q <- function(t2) {
    w <- 1 / (l$se^2 + t2)
    a <- diag(w) - tcrossprod(w) / sum(w)
    m <- a %*% (diag(l$se^2 + .4 * t2) + .6 * t2 * outer(l$paper, l$paper, `==`))
    mean <- sum(diag(m))
    variance <- 2 * sum(m * t(m))
    stats::pchisq(sum(l$estimate * (a %*% l$estimate)) * 2 * mean / variance, 2 * mean^2 / variance)
  }
  p <- c(.1, .5, .9)
  expect_equal(1 - vapply(progress_tau2(l, p), q, 0), p, tolerance = 1e-3)
  wide <- progress_tau2(l, .9)
  l$paper_cor <- 0
  expect_gt(wide, progress_tau2(l, .9))
})

test_that("the change test is a t test when the SEs are small against tau", {
  for (n in c(3, 5, 10, 40)) for (z in c(.5, 2, 5)) {
    l <- few(n, se = 1e-6)
    s <- stats::sd(l$estimate)
    expect_equal(progress_change_p(l, z * s / 4, function(t2) t2 / 16), 2 * stats::pt(-z, n - 1), tolerance = 2e-3)
    # a supplied tau is taken as known
    l$tau_samples <- NA_integer_
    l$tau_gen <- s
    expect_equal(progress_change_p(l, z * s / 4, function(t2) t2 / 16), 2 * stats::pnorm(-z))
  }
  expect_identical(progress_change_p(few(5), 0, function(t2) t2), 1)
})

test_that("an estimated tau widens the null of every test, a supplied one does not", {
  sheets <- few_sheets()
  fit <- few_fit(sheets)
  known <- few_fit(sheets, tau = fit$tau_gen[["r"]])
  expect_identical(fit$linear$r$tau_samples, 6L)
  expect_identical(known$linear$r$tau_samples, NA_integer_)
  expect_equal(fit$rows$crps, known$rows$crps)
  a <- qtp_progress(fit, draws = 2000, seed = 1)
  b <- qtp_progress(known, draws = 2000, seed = 1)
  expect_equal(a$pairs$crps_gain, b$pairs$crps_gain)
  expect_equal(a$pairs$change_se, b$pairs$change_se)
  expect_equal(b$pairs$change_p, 2 * stats::pnorm(-abs(b$pairs$change_z)))
  expect_gt(a$pairs$change_p[1], 1.5 * b$pairs$change_p[1])
  expect_gt(a$pairs$p_stable_crps[1], b$pairs$p_stable_crps[1])
  expect_gt(a$relations$p_stable_crps, b$relations$p_stable_crps)
  expect_gt(a$pairs$change_p_max[1], b$pairs$change_p_max[1])
  # The same draws of the random numbers: with one tau for all draws the results agree.
  known$linear$r$estimate[] <- .3
  expect_identical(qtp_progress(known, draws = 50, seed = 1)$pairs, qtp_progress(few_fit(sheets, tau = fit$tau_gen[["r"]]),
                                                                                 draws = 50, seed = 1)$pairs)
  expect_identical(a$settings$tau_samples, c(r = 6L))
  expect_output(print(a), "tau r = 0\\.[0-9]+ \\(from 6 samples\\); tests 3 and 4 allow for its uncertainty")
  expect_output(print(b), "tau r = 0\\.[0-9]+ \\(supplied\\)\\n")
})

test_that("a tau taken from other relations is used as it is", {
  one <- few_sheets(1, relation = "one")
  six <- few_sheets(6)
  fit <- few_fit(list(samples = rbind(one$samples, six$samples), reviews = rbind(one$reviews, six$reviews)))
  expect_identical(fit$linear$one$tau_samples, NA_integer_)
  x <- qtp_progress(fit, draws = 50, seed = 1)
  expect_equal(x$pairs$change_p[x$pairs$relation == "one"],
               2 * stats::pnorm(-abs(x$pairs$change_z[x$pairs$relation == "one"])))
  expect_output(print(x), "one = 0\\.[0-9]+ \\(from other relations\\), r = 0\\.[0-9]+ \\(from 6 samples\\)")
})
