# Less common branches of qtp_progress(), qtp_versions(), qtp_overlap(),
# qtp_compare(), qtp_report() and the tau estimators. Expected values are
# worked out in the tests, not taken from the package.

# CRPS of a normal forecast N(m, s^2) at y (Gneiting & Raftery, 2007).
crps_by_hand <- function(y, m, s) {
  z <- (y - m) / s
  s * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi))
}

# The printed object as one line, whatever the width.
printed <- function(x) gsub("\\s+", " ", paste(utils::capture.output(print(x)), collapse = " "))

sample_rows <- function(id, year, estimate, pooled_in = NA, paper = id, relation = "r", se = .05) {
  data.frame(sample_id = id, paper_id = paper, relation = relation, year = year,
             estimate = estimate, se = se, pooled_in = pooled_in, stringsAsFactors = FALSE)
}

review_rows <- function(id, year, estimate, se, k, relation = "r") {
  data.frame(review_id = id, relation = relation, year = year, cutoff_year = year,
             estimate = estimate, se = se, tau = NA, k = k, model = "fixed", kind = "review",
             stringsAsFactors = FALSE)
}

# R1 (2005) pools a and b, R2 (2010) also c. With tau = 0 and fixed-effect
# reviews, a review predicts N(estimate, se_sample^2 + se_review^2).
pooled_samples <- sample_rows(c("a", "b", "c"), c(2001, 2003, 2008), c(.30, .20, .26),
                              c("R1;R2", "R1;R2", "R2"))
two_reviews <- review_rows(c("R1", "R2"), c(2005, 2010), c(.25, .24), c(.035, .030), 2:3)

exact_tau_fit <- function(new, reviews = two_reviews, tau = 0, ...) {
  suppressWarnings(qtp_reviews(rbind(pooled_samples, new), reviews, tau = tau, paper_cor = 0, ...))
}

new_samples <- sample_rows(c("d", "e"), 2012, c(.22, .28))

test_that("a pair scored on one paper has a gain but no conditional SE", {
  new <- sample_rows(c("d", "e"), 2012, c(.22, .28), paper = "D")
  x <- qtp_progress(exact_tau_fit(new), draws = 0)
  p <- x$pairs
  sd_a <- sqrt(.05^2 + .035^2)
  sd_b <- sqrt(.05^2 + .030^2)
  expect_identical(c(p$n, p$clusters), 2:1)
  gain <- mean(crps_by_hand(c(.22, .28), .25, sd_a) - crps_by_hand(c(.22, .28), .24, sd_b))
  expected <- (sd_a - sd_b) / sqrt(pi)
  expect_equal(p$crps_gain, gain)
  expect_equal(p$expected_crps_gain, expected)
  # The same two numbers in the print below.
  expect_equal(signif(c(gain, expected), 2), c(-.00022, .0015))
  expect_true(is.na(p$crps_gain_se) && is.na(p$crps_gain_p))
  out <- capture.output(print(x))
  expect_true(all(c(
    "r  R1 (2005) -> R2 (2010): 2 new samples from 1 paper both could not have pooled",
    "  1. R2 forecast them worse by 0.00022 CRPS (conditional SE needs 2 or more papers)",
    "  2. Expected from R2's greater precision alone: 0.0015",
    "  Note: 1 paper. Treat this as an illustration of the method, not as evidence.") %in% out))
})

test_that("a less precise later review is expected to lose", {
  vague <- transform(two_reviews, se = c(.03, .06))
  x <- qtp_progress(exact_tau_fit(new_samples, vague), draws = 0)
  loss <- (sqrt(.05^2 + .03^2) - sqrt(.05^2 + .06^2)) / sqrt(pi)
  expect_equal(x$pairs$expected_crps_gain, loss)
  expect_equal(round(loss, 3), -.011)
  expect_true("  2. Expected from R2's lower precision alone: -0.011" %in% capture.output(print(x)))
})

test_that("a pair without common samples keeps only the change test", {
  # c and d are new to R1 (2005) but not to R2 (2010), so nothing is scored for both.
  x <- qtp_progress(exact_tau_fit(sample_rows("d", 2009, .22)), draws = 50, seed = 1)
  p <- x$pairs
  expect_identical(c(p$n, p$clusters), c(0L, 0L))
  expect_true(all(is.na(p[c("crps_gain", "expected_crps_gain", "p_stable_crps")])))
  # R1's SE is below that of its two members (.05 / sqrt(2)), so its draws are
  # its members' mean shrunk to that SE; R2's (.03) is above .05 / sqrt(3).
  covariance <- .035 / (.05 / sqrt(2)) * 2 * (1 / 2) * (1 / 3) * .05^2
  se <- sqrt(.035^2 + .03^2 - 2 * covariance)
  expect_equal(p$change, -.01)
  expect_equal(p$change_se, se)
  expect_equal(p$change_p, 2 * stats::pnorm(-.01 / se))
  out <- capture.output(print(x))
  first <- which(startsWith(out, "r  R1"))
  expect_identical(out[first + 0:3], c(
    "r  R1 (2005) -> R2 (2010): no sample is scored for both",
    "  1-3. No forecasts to compare.",
    paste0("  4. Pooled estimate moved by -0.010 (overlap-aware SE 0.022, overlap r = .79): ",
           "z = -0.46, p = .65"), ""))
  # Only R1 has scored samples (c and d) to compare with the reference.
  expect_identical(x$reviews$n, c(2L, 0L))
  expect_true("  No sample with a comparable reference: R2" %in% out)

  skip_if_not_installed("ggplot2")
  expect_error(plot(x), "No pair of checkpoints shares a scored sample, so there is no gain to plot",
               fixed = TRUE)
})

test_that("a checkpoint that equals its reference gets no stable-effect test", {
  # Each review pooled everything available to it, so its recomputed value is
  # the reference, in the data and in every null draw. R1 is scored on c, d, e.
  fit <- exact_tau_fit(new_samples, tau = .05, commitment = "recomputed", reference = "available")
  x <- qtp_progress(fit, draws = 50, seed = 1)
  expect_equal(x$reviews$skill_crps, c(0, 0))
  expect_equal(x$reviews$null_mean_crps, c(0, 0))
  expect_true(all(is.na(x$reviews[c("p_stable_crps", "p_stable_log")])))
  # The two reviews pooled different samples, so their pair is tested.
  expect_false(is.na(x$pairs$p_stable_crps))
  # Rounding error can leave a skill of -7e-18, which prints as zero.
  expect_true(paste0("  R1: skill +0.0000, expected +0.0000, no test (its null draws do not vary); ",
                     "3 samples from 3 papers") %in% capture.output(print(x)))
  expect_identical(progress_skill(c(-7e-18, 0, -.00004, -.00006, .0123)),
                   c("+0.0000", "+0.0000", "+0.0000", "-0.0001", "+0.0123"))
  untested <- capture.output(print(qtp_progress(fit, draws = 0)))
  expect_match(untested, "^  R1: skill .*, not tested \\(draws = 0\\); 3 samples from 3 papers$",
               all = FALSE)
})

# R1 and R2 pooled a and b; d and e are new to both.
twice_pooled <- function(se, u = 1, ...) {
  samples <- sample_rows(c("a", "b", "d", "e"), c(2001, 2003, 2020, 2021), c(.30, .20, .22, .28) * u,
                         c("R1;R2", "R1;R2", NA, NA), se = c(.05, .10, .05, .05) * u)
  reviews <- review_rows(c("R1", "R2"), c(2005, 2010), c(.25, .24) * u, se * u, 2)
  suppressWarnings(qtp_reviews(samples, reviews, tau = .05 * u, ...))
}

test_that("two reviews with the same samples and SE get no test from rounding error", {
  # Their members imply an SE of sqrt(.0037 - .0017) = .0447 or more, so with a
  # smaller SE both are the same weighted mean of a and b, scaled to that SE.
  # The rest of the variance is 0, but came out as 4e-19 with some of these SEs.
  for (se in c(.020, .025, .030, .033, .035, .040, .044)) {
    x <- qtp_progress(twice_pooled(se), draws = 50, seed = 1)
    expect_identical(x$pairs$change_se, 0, label = paste("change_se at", se))
    expect_true(all(is.na(x$pairs[c("change_z", "change_p", "p_stable_crps", "p_stable_log")])),
                label = paste("no test at", se))
    expect_true(all(is.na(x$relations[c("p_stable_crps", "p_stable_log", "p_holm_crps")])))
    # The reviews are still tested against the reference.
    expect_false(anyNA(x$reviews$p_stable_crps))
  }
  out <- capture.output(print(qtp_progress(twice_pooled(.03), draws = 50, seed = 1)))
  expect_true(all(c("  3. Stable-effect test: none (its null draws do not vary)",
                    "  4. Pooled estimate moved by -0.010 (SE 0, so no test)") %in% out))
  # With a larger SE each review also has a part of its own, and both tests.
  x <- qtp_progress(twice_pooled(.05), draws = 50, seed = 1)$pairs
  expect_equal(x$change_se, sqrt(2 * (.05^2 - .0020)))
  expect_false(anyNA(x[c("change_p", "p_stable_crps", "p_stable_log")]))
})

test_that("recomputed reviews of the same members have an exact SE of zero", {
  # Papers with several samples: U_a + U_b - 2 C_ab left an SE of 1e-9.
  for (seed in 1:8) {
    set.seed(seed)
    samples <- sample_rows(letters[1:9], c(2001:2006, 2015:2017), round(stats::rnorm(9, .25, .1), 2),
                           rep(c("R1;R2", NA), c(6, 3)), paper = rep(c("A", "B", "C", "D", "E", "F"),
                                                                   c(3, 2, 1, 1, 1, 1)),
                           se = round(stats::runif(9, .04, .12), 3))
    fit <- suppressWarnings(qtp_reviews(samples, two_reviews, tau = .1, paper_cor = .5,
                                        commitment = "recomputed"))
    p <- qtp_progress(fit, draws = 0)$pairs
    expect_identical(p$change_se, 0, label = paste("change_se of seed", seed))
    expect_identical(p$change_p, NA_real_, label = paste("change_p of seed", seed))
  }
  # With equal SEs every tau gives equal weights, but computed from the two
  # tau of prequential reviews they differ by rounding, as do the forecasts.
  for (seed in 1:8) {
    set.seed(seed)
    samples <- sample_rows(letters[1:8], c(2001:2005, 2015:2017), round(stats::rnorm(8, .25, .15), 2),
                           rep(c("R1;R2", NA), c(5, 3)), se = .07)
    fit <- suppressWarnings(qtp_reviews(samples, transform(two_reviews, cutoff_year = c(2003, 2010)),
                                        tau = "prequential", commitment = "recomputed"))
    x <- qtp_progress(fit, draws = 20, seed = 1)
    p <- x$pairs
    expect_identical(unlist(p[c("change", "change_se", "crps_gain", "crps_gain_se", "log_gain",
                                "expected_crps_gain", "expected_log_gain")], use.names = FALSE),
                     rep(0, 7), label = paste("differences of seed", seed))
    expect_true(all(is.na(p[c("change_p", "crps_gain_p", "log_gain_p", "p_stable_crps")])))
  }
  expect_true(all(c("  1. R2 forecast them as well as R1 (conditional SE 0; t on 2 df, p not available)",
                    "  4. Pooled estimate moved by 0 (SE 0, so no test)") %in% capture.output(print(x))))
})

test_that("a small but real difference between reviews keeps its tests", {
  # R2 adds one sample to the n of R1. With SEs s and r s, it gets the weight
  # w = 1 / r^2 against 1 for the others, and the change has the variance
  # s^2 w / (n (n + w)): the difference of the variances of nested reviews.
  added <- function(n, r) {
    id <- paste0("s", seq_len(n + 3))
    samples <- sample_rows(id, c(rep(2001, n), 2009, 2015, 2016), .2 + .1 * sin(seq_len(n + 3)),
                           c(rep("R1;R2", n), "R2", NA, NA), se = .1 * c(rep(1, n), r, 1, 1))
    fit <- suppressWarnings(qtp_reviews(samples, two_reviews, tau = 0, paper_cor = 0,
                                        commitment = "recomputed"))
    qtp_progress(fit, draws = 20, seed = 1)$pairs
  }
  for (case in list(c(400, 1), c(60, 1e4), c(60, 1e6))) {
    n <- case[1]
    w <- case[2]^-2
    p <- added(n, case[2])
    expect_equal(p$change_se / (.1 * sqrt(w / (n * (n + w)))), 1, tolerance = 1e-6,
                 label = paste("change_se of", n, "samples, r =", case[2]))
    expect_false(anyNA(p[c("change_p", "p_stable_crps", "p_stable_log")]))
  }
  # Published SEs that differ in the fifth or the ninth decimal place. With
  # tau = 0 both reviews are the same mean, scaled to the two SEs.
  for (d in c(1e-5, 1e-9)) {
    p <- qtp_progress(suppressWarnings(qtp_reviews(
      sample_rows(c("a", "b", "d", "e"), c(2001, 2003, 2020, 2021), c(.30, .20, .22, .28),
                  c("R1;R2", "R1;R2", NA, NA), se = c(.05, .10, .05, .05)),
      review_rows(c("R1", "R2"), c(2005, 2010), c(.25, .24), c(.03, .03 + d), 2), tau = 0)),
      draws = 20, seed = 1)$pairs
    expect_equal(p$change_se / d, 1, tolerance = 1e-6, label = paste("change_se at", d))
    expect_false(anyNA(p[c("change_p", "p_stable_crps", "p_stable_log")]))
  }
})

test_that("equal variances of reviews without members leave nothing for the nested case", {
  # Both have the variance .04^2 when tau = .05 is taken out and put back, but
  # .0016 - .05^2 / 7 + .05^2 / 7 differs from .0016 by 2e-19 in the computer.
  reviews <- transform(review_rows(c("R1", "R2"), c(2005, 2010), c(.25, .24), .04, 7),
                       model = c("random", "other"), tau = .05)
  fit <- suppressWarnings(qtp_reviews(transform(new_samples, pooled_in = NULL), reviews, tau = .05,
                                      membership = FALSE))
  p <- qtp_progress(fit, draws = 0)$pairs
  expect_identical(p$change_se_min, 0)
  expect_identical(p$change_p_max, NA_real_)
  expect_equal(p$change_se, .04 * sqrt(2))
  expect_false(is.na(p$change_p))
  # The predictive SDs of .07 with k = 12 differ by 1e-17: no gain is expected.
  fit <- suppressWarnings(qtp_reviews(transform(new_samples, pooled_in = NULL),
                                      transform(reviews, se = .07, k = 12), tau = .05,
                                      membership = FALSE))
  x <- qtp_progress(fit, draws = 0)
  expect_identical(unlist(x$pairs[c("expected_crps_gain", "expected_log_gain")], use.names = FALSE),
                   c(0, 0))
  expect_true("  2. Expected from precision alone: 0" %in% capture.output(print(x)))
})

test_that("equal forecasts have no gain and no conditional test from rounding error", {
  # Both state .25 with SE .07. For R1, tau = .05 is taken out of the variance
  # and put back, which can change the last digit of its SD. The gains of about
  # -5e-18 had a conditional p-value of .008.
  new <- sample_rows(letters[1:8], 2012:2019, c(.22, .28, .24, .27, .25, .23, .26, .29))
  reviews <- transform(review_rows(c("R1", "R2"), c(2005, 2010), .25, .07, 12),
                       model = c("random", "other"), tau = .05)
  fit <- suppressWarnings(qtp_reviews(transform(new, pooled_in = NULL), reviews, tau = .05,
                                      membership = FALSE))
  x <- qtp_progress(fit, by = "relation", draws = 0)
  zero <- c("crps_gain", "crps_gain_se", "log_gain", "log_gain_se", "expected_crps_gain")
  expect_identical(unlist(x$pairs[zero], use.names = FALSE), rep(0, 5))
  expect_identical(unlist(x$strata[zero], use.names = FALSE), rep(0, 5))
  expect_identical(c(x$pairs$crps_gain_p, x$pairs$log_gain_p, x$strata$crps_gain_p), rep(NA_real_, 3))
  expect_true("  1. R2 forecast them as well as R1 (conditional SE 0; t on 7 df, p not available)" %in%
                capture.output(print(x)))
})

test_that("gains that cancel have a mean of zero, not of 1e-17", {
  # .22 is as far from .20 as .28 is from .30, so the two gains cancel.
  theory <- transform(review_rows(c("T1", "T2"), c(2000, 2003), c(.30, .20), 0, NA), kind = "theory")
  fit <- suppressWarnings(qtp_reviews(transform(new_samples, pooled_in = NULL), theory, tau = .05,
                                      membership = FALSE))
  x <- qtp_progress(fit, draws = 0)
  expect_identical(c(x$pairs$crps_gain, x$pairs$log_gain), c(0, 0))
  expect_gt(x$pairs$crps_gain_se, .01)
  expect_identical(x$pairs$crps_gain_p, 1)
  expect_match(capture.output(print(x)), "  1. T2 forecast them as well as T1 (conditional SE",
               fixed = TRUE, all = FALSE)
  # R3 repeats R1 (stated as in the test above), so what R2 gains or loses is
  # taken back.
  back <- transform(review_rows(c("R1", "R2", "R3"), c(2005, 2010, 2011), c(.25, .31, .25),
                                c(.07, .05, .07), 12), model = c("random", "other", "other"), tau = .05)
  fit <- suppressWarnings(qtp_reviews(transform(new_samples, pooled_in = NULL), back, tau = .05,
                                      membership = FALSE))
  r <- qtp_progress(fit, draws = 0)$relations
  expect_identical(unlist(r[c("crps_gain", "log_gain", "expected_crps_gain", "expected_log_gain")],
                          use.names = FALSE), rep(0, 4))
})

test_that("papers with the same mean gain have an SE of zero and no conditional test", {
  # Every paper reports .19, .27 and .17. An SE of 6e-19 gave p = 2e-66.
  new <- sample_rows(paste0("s", 1:15), 2015, rep(c(.19, .27, .17), 5),
                     paper = rep(paste0("P", 1:5), each = 3))
  reviews <- review_rows(c("R1", "R2"), c(2005, 2010), c(.25, .30), .04, 5)
  progress <- function(new) qtp_progress(suppressWarnings(qtp_reviews(
    transform(new, pooled_in = NULL), reviews, tau = 0, membership = FALSE)), by = "relation", draws = 0)
  gain <- function(y) crps_by_hand(y, .25, sqrt(.05^2 + .04^2)) - crps_by_hand(y, .30, sqrt(.05^2 + .04^2))
  x <- progress(new)
  expect_equal(x$pairs$crps_gain, mean(gain(c(.19, .27, .17))))
  for (table in list(x$pairs, x$strata)) {
    expect_identical(c(table$crps_gain_se, table$log_gain_se), c(0, 0))
    expect_identical(table$crps_gain_p, NA_real_)
  }
  expect_identical(x$pairs$log_gain_p, NA_real_)
  # A difference in the sixth decimal of one estimate is enough for a test.
  new$estimate[1] <- .190001
  means <- colMeans(matrix(gain(new$estimate), 3))
  p <- progress(new)$pairs
  expect_equal(p$crps_gain_se, stats::sd(means) / sqrt(5), tolerance = 1e-6)
  expect_equal(p$crps_gain_p, 2 * stats::pt(-abs(mean(means)) / (stats::sd(means) / sqrt(5)), 4),
               tolerance = 1e-4)
})

test_that("the tests of checkpoints do not depend on the units of the effects", {
  tests <- function(u) {
    x <- qtp_progress(twice_pooled(c(.06, .05), u), draws = 200, seed = 1)
    list(x$pairs[c("p_stable_crps", "p_stable_log", "change_p", "crps_gain_p")],
         x$reviews[c("p_stable_crps", "p_stable_log")], x$relations["p_holm_crps"],
         x$pairs[c("crps_gain", "expected_crps_gain", "change_se")] / u)
  }
  unit <- tests(1)
  expect_false(anyNA(unlist(unit)))
  for (u in c(1e-15, 1e-11, 1e-9, 1e6))
    expect_equal(tests(u), unit, tolerance = 1e-8, label = paste("tests in units of", u))
  # Two exact copies have no test in any unit.
  for (u in c(1e-15, 1e6)) {
    p <- qtp_progress(twice_pooled(.03, u), draws = 50, seed = 1)$pairs
    expect_true(all(is.na(p[c("p_stable_crps", "p_stable_log", "change_p")])))
  }
})

test_that("the pooled line averages every review-sample row and says why it has no test", {
  three <- rbind(two_reviews, review_rows("R3", 2011, .23, .025, 3))
  samples <- transform(pooled_samples, pooled_in = paste0(pooled_in, ";R3"))
  fit <- suppressWarnings(qtp_reviews(rbind(samples, new_samples), three, tau = 0, paper_cor = 0))
  x <- qtp_progress(fit, draws = 0)
  # Both pairs are scored on d and e, so R2 cancels from the mean of the four rows.
  crps <- function(m, se) crps_by_hand(c(.22, .28), m, sqrt(.05^2 + se^2))
  r <- x$relations
  expect_identical(c(r$pairs, r$n, r$clusters), c(2L, 4L, 2L))
  expect_equal(r$crps_gain, mean(crps(.25, .035) - crps(.23, .025)) / 2)
  expect_equal(r$expected_crps_gain,
               (sqrt(.05^2 + .035^2) - sqrt(.05^2 + .025^2)) / sqrt(pi) / 2)
  expect_equal(signif(c(r$crps_gain, r$expected_crps_gain), 2), c(-.00088, .0014))
  expect_true(paste0("  r: gain -0.00088 CRPS over 2 pairs (4 rows from 2 papers), expected 0.0014, ",
                     "not tested (draws = 0)") %in% capture.output(print(x)))

  # Three recomputed reviews of the same samples are one forecaster.
  samples$pooled_in <- "R1;R2;R3"
  same <- suppressWarnings(qtp_reviews(rbind(samples, new_samples), three, tau = .05, paper_cor = 0,
                                       commitment = "recomputed"))
  y <- qtp_progress(same, draws = 50, seed = 1)
  expect_identical(y$relations$crps_gain, 0)
  expect_true(is.na(y$relations$p_stable_crps) && is.na(y$relations$p_holm_crps))
  expect_true(paste0("  r: gain 0 CRPS over 2 pairs (4 rows from 2 papers), expected 0, no test (its ",
                     "null draws do not vary)") %in% capture.output(print(y)))
})

test_that("a relation with nothing to test does not change the draws of the others", {
  alone <- qtp_progress(exact_tau_fit(new_samples), draws = 50, seed = 1)
  # "early" sorts before "r" and has no sample after its review.
  other <- rbind(new_samples, sample_rows(c("y", "z"), 2001:2002, c(.30, .31), "Q1", relation = "early"))
  reviews <- rbind(two_reviews, review_rows("Q1", 2005, .30, .04, 2, relation = "early"))
  x <- qtp_progress(exact_tau_fit(other, reviews), draws = 50, seed = 1)
  expect_identical(x$pairs, alone$pairs)
  expect_false(is.na(x$pairs$p_stable_crps))
  expect_identical(x$relations$relation, c("early", "r"))
  expect_identical(x$relations$n, c(0L, 2L))
  expect_identical(x$relations$p_stable_crps, c(NA, alone$pairs$p_stable_crps))
  expect_true("  No sample with a comparable reference: early Q1" %in% capture.output(print(x)))
})

test_that("references of relations too large to store are rebuilt in blocks", {
  # The weights are stored up to 4e6 cells, which takes some 2,000 samples to
  # exceed; a budget of 0 takes the same path with few. Papers 1 to 300 have
  # an earlier and a later sample, so each later one has weights of its own;
  # papers 301 to 320 have one sample each and share one row of weights.
  paper <- c(rep(1:300, 2), 301:320)
  n <- length(paper)
  l <- list(sample_id = paste0("s", seq_len(n)), paper = paper,
            year = c(2000 + 1:300 %% 10, 2010 + 1:300 %% 9, rep(2019, 20)),
            se = rep_len(c(.05, .08, .1), n), tau = rep(.1, n))
  y <- matrix(sin(seq_len(2 * n)), n, 2L)
  targets <- 301:n
  by_hand <- function(use) t(vapply(targets, function(j) {
    i <- which(use(j) & paper != paper[j])
    w <- 1 / (l$se[i]^2 + l$tau[j]^2)
    colSums(w * y[i, ]) / sum(w)
  }, numeric(2)))

  cumulative <- progress_operator(l, targets, NULL, budget = 0)
  expect_null(cumulative$w)
  expect_length(cumulative$rows, 301L)
  expect_equal(progress_reference(l, cumulative, y), by_hand(function(j) l$year < l$year[j]))
  pool <- c(5:290, 601:603)
  available <- progress_operator(l, targets, pool, budget = 0)
  expect_null(available$w)
  expect_equal(progress_reference(l, available, y), by_hand(function(j) seq_len(n) %in% pool))
  stored <- progress_operator(l, targets, pool, budget = Inf)
  expect_false(is.null(stored$w))
  expect_equal(unname(progress_reference(l, stored, y)), progress_reference(l, available, y))
})

test_that("a misspelled stratum column gets a suggestion that works", {
  fit <- exact_tau_fit(new_samples)
  expect_error(qtp_progress(fit, by = "Paper ID", draws = 0),
               "Column 'Paper ID' not found in fit$rows (did you mean 'paper_id'?)", fixed = TRUE)
  expect_identical(qtp_progress(fit, by = "paper_id", draws = 0)$strata$stratum, c("d", "e"))
  expect_error(qtp_progress(fit, by = "region", draws = 0),
               "Column 'region' not found in fit\\$rows\\. To use a column .* moderators = \"region\"\\)$")
})

test_that("a progress object without its parts prints as a list and is not plotted", {
  x <- qtp_progress(exact_tau_fit(new_samples), draws = 0)
  for (part in c("settings", "pairs", "relations")) {
    y <- x
    y[[part]] <- NULL
    out <- capture.output(shown <- withVisible(print(y)))
    expect_identical(out, capture.output(print(unclass(y))), label = paste("print without", part))
    expect_identical(shown, list(value = y, visible = FALSE))
  }
  y <- x
  y$pairs <- NULL
  expect_error(plot(y), "Supply a result of qtp_progress()", fixed = TRUE)
  # As if ggplot2 were not installed.
  no_ggplot2 <- plot.qtp_progress
  environment(no_ggplot2) <- list2env(list(requireNamespace = function(...) FALSE),
                                      parent = environment(plot.qtp_progress))
  expect_error(no_ggplot2(x), "Install ggplot2 to plot progress", fixed = TRUE)
})

# Version A commits to r1 and r2, version B to r1 only.
version_rows <- function(b_r1 = .30) {
  obs <- data.frame(source_id = paste0("s", 1:12), year = rep(2001:2006, 2),
                    relation = rep(c("r1", "r2"), each = 6),
                    estimate = c(.30, .32, .28, .31, .29, .33, .10, .12, .08, .11, .09, .13),
                    se = .05, delta_se = 0, anchor_type = "theory_derived", anchor_year = 2001)
  rbind(transform(obs, theory_version = "A", delta = ifelse(relation == "r1", .30, .40)),
        transform(obs, theory_version = "B", delta = ifelse(relation == "r1", b_r1, NA)))
}

version_fit <- function(rows, ...) suppressWarnings(qtp(rows, commitment = "provided", ...))

test_that("the arguments of qtp_versions() are checked by name", {
  fit <- version_fit(version_rows())
  for (after in list(TRUE, NULL, NA))
    expect_error(qtp_versions(fit, after = after), "after must be 'latest', 'each' or a single year",
                 fixed = TRUE)
  for (column in list(1, c("theory_version", "year"), NA_character_))
    expect_error(qtp_versions(fit, by = column), "^by must be a single column name$")
  expect_error(qtp_versions(fit, cluster = NULL), "^cluster must be a single column name$")
  for (versions in list(c("A", "A"), c("A", NA), c("A", "B", "A")))
    expect_error(qtp_versions(fit, versions = versions), "versions must be distinct version labels",
                 fixed = TRUE)
})

test_that("one cluster gives the difference between versions but no test", {
  rows <- transform(version_rows(), lab = "one")
  fit <- version_fit(rows)
  by_source <- qtp_versions(fit)$pairs
  p <- qtp_versions(fit, cluster = "lab")$pairs
  expect_identical(p$clusters, 1L)
  expect_gt(p$difference, 0)
  expect_identical(p[c("n", "difference", "from_shared", "from_a_only", "from_b_only")],
                   by_source[c("n", "difference", "from_shared", "from_a_only", "from_b_only")])
  expect_true(all(is.na(p[c("se", "t", "df", "p_value")])))
  expect_identical(p$note, "fewer than two clusters")
  expect_true(is.na(by_source$note))
})

test_that("clusters with the same mean difference give an SE of zero and no test", {
  # The estimates .28 and .24 once in each lab: the differences vary within
  # labs, but their means do not vary between labs.
  rows <- version_rows(b_r1 = .20)
  rows <- rows[rows$relation == "r1" & rows$year < 2006, ]
  rows$estimate <- rep(c(.30, .28, .24, .28, .24), 2)
  rows$lab <- rep(c("L0", "L1", "L1", "L2", "L2"), 2)
  fit <- version_fit(rows, tau = 0)
  p <- qtp_versions(fit, cluster = "lab")$pairs
  gain <- crps_by_hand(c(.28, .24), .30, .05) - crps_by_hand(c(.28, .24), .20, .05)
  expect_gt(diff(gain), .01)
  expect_identical(c(p$n, p$clusters), c(4L, 2L))
  expect_equal(p$difference, mean(gain))
  expect_identical(p$se, 0)
  expect_true(all(is.na(p[c("t", "df", "p_value")])))
  expect_identical(p$note, "zero clustered SE")
  # Clustered by source, the four differences have an ordinary SE and a t test.
  s <- qtp_versions(fit)$pairs
  expect_equal(s$se, stats::sd(rep(gain, 2)) / sqrt(4))
  expect_equal(s$p_value, 2 * stats::pt(-abs(mean(gain) / s$se), 3))
  expect_true(is.na(s$note))
})

test_that("the versions print says how many observations were not scored, and why", {
  rows <- version_rows()
  all_scored <- printed(qtp_versions(version_fit(rows)))
  expect_match(all_scored, paste("10 of 10 observations scored: published after 2001 (the latest",
                                 "commitment date) and included for every version committing to their",
                                 "relation."), fixed = TRUE)
  # B's value for r1 comes from s2 (2002) and s5 (2005), so they cannot test
  # it. After 2003, r1 and r2 each lose 2002 and 2003; s2 counts once, there.
  rows$anchor_id <- "external"
  b <- rows$theory_version == "B"
  rows$anchor_type[b] <- "prospective_empirical"
  rows$anchor_id[b] <- "s2;s5;external"
  x <- qtp_versions(version_fit(rows), after = 2003)
  expect_identical(x$counts, c(union = 10L, not_after = 4L, excluded = 1L, scored = 5L))
  expect_match(printed(x), paste("5 of 10 observations scored: published after 2003 and included for",
                                 "every version committing to their relation (4 not later, 1",
                                 "excluded)."), fixed = TRUE)
})

test_that("qtp_overlap() refuses incomplete or impossible inputs", {
  a <- c("s1", "s2")
  b <- c("s2", "s3")
  v <- c(s1 = .01, s2 = .02, s3 = .04)
  expect_error(qtp_overlap(a, b, history = "s2"), "history must include the previous checkpoint",
               fixed = TRUE)
  # Effects or weights without variances would otherwise be ignored.
  for (extra in list(list(effects = v), list(previous_weights = v), list(current_weights = v)))
    expect_error(do.call(qtp_overlap, c(list(a, b), extra)),
                 "Supply sampling variances for quantitative calculations", fixed = TRUE)
  # Every message names the argument, and the samples to look at.
  for (x in list(unname(v), c(s1 = "x", s2 = "y", s3 = "z")))
    expect_error(qtp_overlap(a, b, variances = x),
                 "^variances must be a numeric vector with the sample IDs as names$")
  expect_error(qtp_overlap(a, b, variances = c(v, " s3" = .05)),
               "variances must name each sample once (repeated: 's3')", fixed = TRUE)
  expect_error(qtp_overlap(a, b, variances = v[1:2]),
               "variances must have a value for every sample of previous and current (missing: 's3')",
               fixed = TRUE)
  expect_error(qtp_overlap(a, b, variances = v, current_weights = v[c("s1", "s2")]),
               "current_weights must have a value for every sample of current (missing: 's3')",
               fixed = TRUE)
  expect_error(qtp_overlap(a, b, variances = v, previous_weights = v["s3"]),
               "previous_weights must have a value for every sample of previous (missing: 's1', 's2')",
               fixed = TRUE)
  for (x in c(0, -.01, NA, Inf))
    expect_error(qtp_overlap(a, b, variances = replace(v, "s3", x)),
                 "variances must be finite and positive (check: 's3')", fixed = TRUE)
  expect_error(qtp_overlap(a, b, variances = v, current_weights = replace(v, "s2", 0)),
               "current_weights must be finite and positive (check: 's2')", fixed = TRUE)
  expect_error(qtp_overlap(a, b, variances = v, effects = replace(v, "s1", NA)),
               "effects must be finite (check: 's1')", fixed = TRUE)
  # An effect of 0 or below is a value like any other.
  ok <- qtp_overlap(a, b, variances = v, effects = c(s1 = 0, s2 = -.3, s3 = .3))
  expect_equal(ok$pooled, c(previous = -.1, current = -.1, change = 0))
})

test_that("a comparison without its cluster column is summarized by observation", {
  z <- qtp_compare(c(.32, .20, .28, .40), .05, .20, .30, tau = .05, cluster = c("A", "A", "B", "B"))
  expect_identical(summary(z)$clusters, rep(2L, 4))
  z$cluster <- NULL
  s <- summary(z)
  expect_identical(s$clusters, rep(4L, 4))
  # Absolute errors .12, 0, .08, .20 against .02, .10, .02, .10.
  gain <- c(.10, -.10, .06, .10)
  first <- s[s$measure == "absolute_error_gain", ]
  expect_equal(first$mean, .04)
  expect_equal(first$se, stats::sd(gain) / 2)
})

test_that("qtp_report() gives accuracy without skill when there is no reference", {
  fit <- suppressWarnings(qtp(small_program(), commitment = "provided", tau = .05,
                              reference = "none"))
  # Errors 0, -.02, .05 and -.05 with predictive variance .05^2 + .02^2 + .05^2.
  sd <- sqrt(.0054)
  crps <- mean(crps_by_hand(c(.30, .28, .35, .25), .30, sd))
  expect_identical(qtp_report(fit)$report[7], sprintf(paste(
    "4 scored; mean absolute error 0.030, mean CRPS %.3f, 95%% coverage 1.000, mean z %.3f,",
    "mean z^2 0.250."), crps, -.02 / 4 / sd))
  with_reference <- suppressWarnings(qtp(small_program(), commitment = "provided", tau = .05))
  expect_match(qtp_report(with_reference)$report[7], "mean z^2 0.250. Skill against the reference: CRPS ",
               fixed = TRUE)
})

test_that("qtp_report() asks what was done only about checks that need it", {
  fit <- suppressWarnings(qtp(small_program(), commitment = "provided", tau = .05))
  clean <- qtp_check(fit, checks = "calibration", B = 0)
  w <- summary(clean)
  expect_true(all(w$severity == "ok"))
  expect_identical(qtp_report(fit, clean)$report[6],
                   sprintf("%d checks: 0 FAIL, 0 WARN, 0 NOTE, %d PASS, 0 N/A.", nrow(w), nrow(w)))
  # Four sources: the cluster check fails, the notes without a cut-off are not listed.
  open <- qtp_check(fit, checks = "dependence", B = 0)
  w <- summary(open)
  expect_identical(w$check[w$severity == "serious"], "cluster_df")
  expect_true(any(w$severity == "note"))
  expect_match(qtp_report(fit, open)$report[6], "N/A. Say what was done about: cluster_df.", fixed = TRUE)
})

test_that("qtp_report() of a review fit counts samples and says what was not tested", {
  fit <- suppressWarnings(qtp_reviews(rbind(pooled_samples, new_samples), two_reviews))
  # c, d and e are scored for R1, d and e for R2.
  expect_match(qtp_report(fit)$report[7], paste(
    "All 5 rows come from relations with fewer than 10 samples. Their intervals can be far too wide",
    "or too narrow, so the share inside them says little (see \"Relations with few rows\" in ?qtp).",
    "That was tested for qtp(), not for reviews."), fixed = TRUE)
})

test_that("heterogeneity statistics are missing for fewer than two usable estimates", {
  # qtp_check() skips such relations before it gets here.
  names_of <- names(tau_stats(c(.1, .2), c(.01, .01)))
  one <- tau_stats(c(.3, NA, .2), c(.01, .01, NA))
  expect_identical(names(one), names_of)
  expect_identical(one[["k"]], 1)
  expect_true(all(is.na(one[-1])))
  expect_identical(tau_stats(numeric(), numeric())[["k"]], 0)
})

test_that("heterogeneity estimates do not depend on the units of the effects", {
  y <- c(.10, .50, .30, .62, .20)
  v <- c(.05, .08, .06, .07, .10)^2
  unit <- tau_stats(y, v)
  free <- c("k", "Q", "df", "p_Q", "I2", "H2")
  squared <- c("tau2_DL", "tau2_PM", "tau2_REML", "tau2_lo", "tau2_hi")
  expect_true(all(unit[squared] > 0))
  # REML maximizes a flat function, which fixes tau^2 to about 1e-8 of its size.
  for (u in 10^c(-15, -13, -11, -9, -6, 3, 6)) {
    x <- tau_stats(y * u, v * u^2)
    expect_equal(x[free], unit[free], label = paste("Q and I2 in units of", u))
    expect_equal(x[squared] / u^2, unit[squared], tolerance = 1e-6, label = paste("tau2 in units of", u))
    expect_equal(x[["mu_FE"]] / u, unit[["mu_FE"]])
    # Paule and Mandel: the generalized Q at tau^2 equals its degrees of freedom.
    w <- 1 / (v * u^2 + x[["tau2_PM"]])
    expect_equal(sum(w * (y * u - sum(w * y * u) / sum(w))^2), 4, tolerance = 1e-6)
  }
  # Without heterogeneity every estimate is 0, in any unit.
  same <- tau_stats(c(.30, .31, .29) * 1e-12, rep(.05e-12, 3)^2)
  expect_identical(unname(same[c("tau2_DL", "tau2_PM", "tau2_REML", "tau2_lo")]), rep(0, 4))
})

test_that("qtp_report() counts the commitments that exist and dates all samples", {
  samples <- rbind(sample_rows(letters[1:8], 2001:2008, .2 + .01 * 1:8, c("R1", "R1", rep(NA, 6))),
                   sample_rows("z", 1950, .1, relation = "q"))
  reviews <- review_rows(c("R1", "R2", "T1"), c(2003, 2005, 2002), c(.25, NA, .30), c(.03, NA, 0),
                         c(2, NA, NA))
  reviews$kind[3] <- "theory"
  r <- qtp_report(suppressWarnings(qtp_reviews(samples, reviews, tau = .05)))$report
  # R2 has no published estimate, and q has no review.
  expect_match(r[2], "^2 commitments from 1 review and 1 theory value in 1 relation\\.")
  # R1 is scored on the samples of 2004 to 2008, T1 on those of 2003 to 2008.
  expect_match(r[3], paste("9 samples from 9 papers, 1950-2008; 11 review-sample pairs scored",
                           "(6 samples, 6 papers). Add: the definition of a sample"), fixed = TRUE)
  expect_match(r[4], "issue\\(s\\): .* Add: how each issue was resolved, and where the membership of each review comes from\\.$")
  # Recomputed, R2 has no members to pool; a theory value alone is a commitment.
  r <- qtp_report(suppressWarnings(qtp_reviews(samples, reviews, tau = .05,
                                               commitment = "recomputed")))$report
  expect_match(r[2], "^2 commitments from 1 review and 1 theory value in 1 relation\\.")
  only <- qtp_report(suppressWarnings(qtp_reviews(samples[1:8, ], reviews[3, ], tau = .05)))$report
  expect_match(only[2], "^1 commitment from 1 theory value in 1 relation\\.")
})

test_that("qtp_report() uses the singular and says when an SE is not available", {
  fit <- suppressWarnings(qtp(small_program()[1:2, ], commitment = "provided", tau = .05))
  r <- qtp_report(fit)$report
  expect_match(r[3], "^2 rows from 2 sources, 2010-2011, in 1 relation; 2 included, 2 scored \\(from 2 sources\\)\\. Add: ")
  # Only the second row has an earlier one as reference.
  s <- summary(fit)
  expect_identical(s$skill_sources, 1L)
  expect_match(r[7], sprintf(paste(" Skill against the reference: CRPS %.3f, log score %.3f, from 1 cluster",
                                   "(an SE needs 2 or more)."), s$skill_crps, s$skill_log), fixed = TRUE)
  one <- qtp_report(suppressWarnings(qtp(small_program()[1, ], commitment = "provided", tau = .05)))$report
  expect_match(one[3], "^1 row from 1 source, 2010, in 1 relation; 1 included, 1 scored \\(from 1 source\\)\\. Add: ")
})

test_that("the paired tests of versions do not depend on the units of the effects", {
  scaled <- function(u, b_r1, score = "skill_crps") {
    rows <- version_rows(b_r1)
    for (column in c("estimate", "se", "delta")) rows[[column]] <- rows[[column]] * u
    qtp_versions(version_fit(rows, tau = 0), score = score)$pairs
  }
  for (score in c("skill_crps", "skill_log")) {
    size <- function(u) if (score == "skill_crps") u else 1
    unit <- scaled(1, .20, score)
    expect_false(is.na(unit$p_value))
    for (u in c(1e-15, 1e-12, 1e-11, 1e6)) {
      p <- scaled(u, .20, score)
      expect_equal(p[c("t", "df", "p_value")], unit[c("t", "df", "p_value")], tolerance = 1e-8,
                   label = paste(score, "in units of", u))
      expect_equal(p$se / size(u), unit$se)
      expect_true(is.na(p$note))
    }
  }
})

test_that("the print says when two reviews pooled the same samples", {
  # The same two samples with published SEs of .030 and .031, below what they
  # imply (.035): the change has an SE of sqrt(.031^2 - .030^2) only.
  same <- review_rows(c("R1", "R2"), c(2005, 2010), c(.25, .24), c(.031, .030), 2)
  s <- rbind(sample_rows(c("a", "b"), c(2001, 2003), c(.30, .20), "R1;R2"), new_samples)
  x <- qtp_progress(suppressWarnings(qtp_reviews(s, same, tau = 0, paper_cor = 0)), draws = 0)
  text <- "that one of them pooled, the other pooled too: the difference comes from the analysis"
  expect_true(x$pairs$change_p < .25 && grepl(text, printed(x), fixed = TRUE))
  expect_false(grepl(text, printed(qtp_progress(exact_tau_fit(new_samples), draws = 0)), fixed = TRUE))
  # Also when equal SEs leave no test, but not when nothing changed.
  pair <- function(estimates) printed(qtp_progress(suppressWarnings(qtp_reviews(
    s, review_rows(c("R1", "R2"), c(2005, 2010), estimates, .030, 2), tau = 0, paper_cor = 0)), draws = 0))
  expect_match(pair(c(.25, .24)), paste0("SE 0, so no test.*", text))
  expect_false(grepl(text, pair(c(.25, .25)), fixed = TRUE))
})

test_that("p-values at a seed do not depend on the unit when tau is back-solved", {
  # The variance that a back-solved tau leaves over is 0 up to rounding error
  set.seed(3)
  x <- qtp_simulate_reviews(years = 2000:2016, papers_per_year = 1, review_years = c(2006, 2012), tau = .1)
  x$reviews$tau <- NA
  x$samples$se <- round(x$samples$se, 3)
  x$samples$estimate <- round(x$samples$estimate, 2)
  x$reviews$se <- round(x$reviews$se, 3)
  p <- function(u) {
    s <- transform(x$samples, estimate = estimate * u, se = se * u)
    r <- transform(x$reviews, estimate = estimate * u, se = se * u)
    pr <- qtp_progress(suppressWarnings(qtp_reviews(s, r)), draws = 1500, seed = 1)
    list(pr$reviews$p_stable_crps, pr$pairs$p_stable_crps, pr$relations$p_stable_crps)
  }
  one <- p(1)
  for (u in c(1000, 1e-3, 7)) expect_equal(p(u), one)
})
