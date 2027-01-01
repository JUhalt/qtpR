# The Bayes factor of a one-sample t test (Rouder et al., 2009), number
# against another value, on the log scale and without underflow
jzs_log <- function(t, k, width) {
  v <- k - 1
  y <- seq(-9, 60, length.out = 20001)
  a <- 1 + k * exp(y) * width^2
  f <- -.5 * log(a) - k / 2 * log1p(t^2 / (a * v)) - .5 * log(2 * pi) - .5 * y - .5 * exp(-y)
  -k / 2 * log1p(t^2 / v) - max(f) - log(sum(exp(f - max(f))) * (y[2] - y[1]))
}
theory <- function(estimate, delta = .30, se = .05, source = seq_along(estimate), delta_se = 0, ...)
  data.frame(source_id = paste0("s", source), relation = "A_to_B", year = 2000 + seq_along(estimate),
             estimate = estimate, se = se, delta = delta, delta_se = delta_se, anchor_type = "theory_derived",
             anchor_year = 2000, ...)
fit_of <- function(d) suppressWarnings(qtp(d, commitment = "provided"))

test_that("the Bayes factor is the published one for a t test", {
  # Paired sleep data, width sqrt(2)/2: 17.259 against an effect of 0 in the
  # manual of the package BayesFactor (with more digits 17.25888)
  y <- with(datasets::sleep, extra[group == 1] - extra[group == 2])
  b <- commitment_bf(mean(y), stats::sd(y), 10, 0)
  expect_equal(1 / exp(b$other), 17.25888, tolerance = 1e-6)
  # The formula, from a perfect hit to a miss by 900 standard errors
  for (k in c(3, 12, 300)) for (t in c(0, 1, 4, 30, 900)) {
    b <- commitment_bf(.3, .1, k, .3 - t * .1 / sqrt(k), 0, c(.5, 1))
    expect_equal(b$other, c(jzs_log(t, k, .5), jzs_log(t, k, 1)), tolerance = 1e-8)
  }
  # Very narrow and very wide other values
  for (w in c(1e-4, .003, 50)) expect_equal(commitment_bf(.3, .1, 20, .3, 0, w)$other, jzs_log(0, 20, w), tolerance = 1e-5)
  # Against zero there is a closed form
  t0 <- .3 / (.1 / sqrt(8))
  t1 <- (.3 - .25) / (.1 / sqrt(8))
  expect_equal(commitment_bf(.3, .1, 8, .25)$zero, 4 * log((1 + t0^2 / 7) / (1 + t1^2 / 7)), tolerance = 1e-8)
})

test_that("a stated uncertainty enters as an integral over the mean", {
  m <- .30; s <- .10; k <- 5; delta <- .42; u <- .05; w <- sqrt(2) / 2
  lik <- function(sigma, centre, extra)
    stats::dnorm(m, centre, sqrt(extra + sigma^2 / k)) * (sigma / s)^-(k - 1) * exp(-.5 * (k - 1) * (s^2 / sigma^2 - 1))
  over_sigma <- function(f) stats::integrate(function(x) vapply(x, function(z) f(exp(z)), 0), log(s) - 3, log(s) + 10,
                                             rel.tol = 1e-9, subdivisions = 1000L)$value
  number <- over_sigma(function(sigma) lik(sigma, delta, u^2))
  miss <- function(sigma) sum(vapply(list(c(-pi / 2, -.5), c(-.5, .5), c(.5, pi / 2)), function(r)
    stats::integrate(function(a) lik(sigma, delta + tan(a) * w * sigma, u^2) / pi, r[1], r[2], rel.tol = 1e-9)$value, 0))
  b <- commitment_bf(m, s, k, delta, u, w)
  expect_equal(b$other, log(number / over_sigma(miss)), tolerance = 1e-6)
  expect_equal(b$zero, log(number / over_sigma(function(sigma) lik(sigma, 0, 0))), tolerance = 1e-6)
})

test_that("the t test is the one of qtp_check()", {
  set.seed(3)
  # Several estimates of a source count once
  d <- theory(rnorm(12, .38, .08), source = c(1, 1, 1, 2:10), delta_se = .02)
  fit <- fit_of(d)
  a <- qtp_test(fit)
  f <- qtp_check(fit, checks = "all", B = 0)$founder
  expect_equal(c(a$p, a$p_holm), c(f$p_off, f$p_holm))
  expect_equal(c(a$mean, a$lo, a$hi), c(f$source_mean, f$source_lo, f$source_hi))
  expect_equal(a$sources, 10)
  expect_equal(a$commitment_sd, .02)
  y <- c(mean(d$estimate[1:3]), d$estimate[4:12])
  expect_equal(c(a$next_lo, a$next_hi), mean(y) + c(-1, 1) * stats::qt(.975, 9) * stats::sd(y) * sqrt(1.1))
  # A review fit: one commitment per review, its samples after the cutoff
  set.seed(2)
  ex <- qtp_simulate_reviews()
  r <- suppressWarnings(qtp_reviews(ex$samples, ex$reviews))
  b <- qtp_test(r)
  g <- qtp_check(r, checks = "comparability", B = 0)$founder
  i <- match(g$anchor, b$anchor)
  expect_equal(b$p[i], g$p_off)
  expect_equal(b$sources[i], g$sources)
})

# n sources with an exact mean and standard deviation
exact_sources <- function(n, mean, sd = .1) mean + sd * as.vector(scale(stats::qnorm(stats::ppoints(n))))

test_that("the reading needs both answers", {
  at <- function(shift, n, ...) qtp_test(fit_of(theory(exact_sources(n, .30 + shift))), ...)
  t_shift <- function(p, n) stats::qt(1 - p / 2, n - 1) * .1 / sqrt(n)        # a miss with this p
  expect_identical(at(0, 30)$reading, "holds")
  expect_identical(at(.10, 30)$reading, "off")
  expect_identical(at(.02, 8)$reading, "not decided")
  # p just below .05 is never clear evidence for the Bayes factor
  weak <- at(t_shift(.044, 30), 30)
  expect_lt(weak$p, .05)
  expect_identical(weak$reading, "mixed")
  expect_true(weak$bf_low <= weak$bf && weak$bf <= weak$bf_high && weak$bf < weak$bf_max)
  # With very many sources the two can contradict each other
  many <- at(t_shift(.04, 3000), 3000)
  expect_gt(many$bf, 3)
  expect_identical(many$reading, "mixed")
  expect_identical(at(0, 30, bf_cut = 10)$reading, "not decided")
})

test_that("bf_max says when a number could not have been supported", {
  hit <- function(n) qtp_test(fit_of(theory(exact_sources(n, .30))))
  # 9 sources are needed for a Bayes factor of 3
  expect_lt(hit(8)$bf_max, 3)
  expect_gt(hit(9)$bf_max, 3)
  expect_equal(hit(9)$bf, hit(9)$bf_max)
  expect_output(print(hit(8)), "Even a perfect hit would have stayed below 3")
  # With a stated SD there is a ceiling however many sources there are
  erfcx <- function(x) 2 * exp(x^2) * stats::pnorm(-x * sqrt(2))
  expect_equal(exp(commitment_bf(.3, .1, 4000, .3, .05)$other), 1 / erfcx(1), tolerance = .003)
})

test_that("several relations are corrected as in qtp_check()", {
  n <- 20
  one <- theory(exact_sources(n, .30 + stats::qt(1 - .017 / 2, n - 1) * .1 / sqrt(n)))
  expect_identical(qtp_test(fit_of(one))$reading, "off")
  more <- do.call(rbind, lapply(c("A_to_B", "A_to_C", "A_to_D"), function(r) transform(one, relation = r)))
  more$estimate[more$relation != "A_to_B"] <- exact_sources(n, .31)
  a <- qtp_test(fit_of(more))
  expect_equal(a$p_holm[1], 3 * a$p[1])
  expect_identical(a$reading[1], "mixed")
  expect_output(print(a), "Readings: 2 holds, 1 mixed")
  # One row of this result still shows the corrected p that its reading uses
  expect_output(print(a[1, ]), "p_holm")
  expect_match(qtp_report(fit_of(more), test = a[1, ])$report[8], "Holm's correction")
})

test_that("a copied estimate is tested only on request, as a claim about the average", {
  d <- data.frame(source_id = paste0("s", 1:12), relation = "A_to_B", year = 2001:2012, se = .03,
                  estimate = .30 + c(.15, rep(c(-.1, .1), length.out = 11)))
  fit <- suppressWarnings(qtp(d, commitment = "earliest"))
  no <- qtp_test(fit)
  expect_identical(no$reading, "not tested: copied")
  expect_true(is.na(no$p) && is.na(no$bf))
  expect_output(print(no), "use copied = TRUE")
  yes <- qtp_test(fit, copied = TRUE)
  y <- d$estimate[-1]
  expect_equal(yes$commitment_sd, .03)
  expect_equal(yes$p, 2 * stats::pt(-abs(mean(y) - .45) / sqrt(.03^2 + stats::var(y) / 11), 10))
  expect_identical(yes$reading, "off")
  note <- "says nothing against a theory"
  flat <- function(x) paste(trimws(capture.output(print(x))), collapse = " ")
  expect_match(flat(yes), note)
  # The number of a theory is no copy, whatever `copied` says
  own <- qtp_test(fit_of(theory(exact_sources(30, .45))), copied = TRUE)
  expect_identical(c(own$reading, own$copied), c("off", "FALSE"))
  expect_no_match(flat(own), note)
  # Both kinds in one fit: the note names the copied one
  both <- rbind(own, yes)
  both$relation <- c("A_to_T", "A_to_P")
  expect_match(flat(both), "The numbers of A_to_P were copied")
})

test_that("the settings, the stated SD and the place in the table reach the result", {
  d <- rbind(transform(theory(c(.3, .2)), relation = "A_to_A"), theory(exact_sources(20, .33), delta_se = .04))
  a <- qtp_test(fit_of(d), width = 1.5, level = .8)[2, ]
  b <- commitment_bf(.33, .1, 20, .30, .04, c(1.5, .5, sqrt(2) / 2, 1))
  expect_equal(c(a$bf, a$bf_low, a$bf_high, a$bf_zero), exp(c(b$other[1], range(b$other[-1]), b$zero)))
  expect_equal(a$bf_max, exp(commitment_bf(.30, .1, 20, .30, .04, 1.5)$other))
  half <- stats::qt(.9, 19) * .1
  expect_equal(c(a$lo, a$hi, a$next_lo, a$next_hi), .33 + half * c(-1, 1, -1, 1) * sqrt(rep(c(1 / 20, 21 / 20), each = 2)))
  expect_output(print(a), "ci_80")
})

test_that("samples that are not later than the review do not count", {
  set.seed(2)
  ex <- qtp_simulate_reviews()
  r <- suppressWarnings(qtp_reviews(ex$samples, ex$reviews, holdout = "none"))
  a <- qtp_test(r)
  expect_equal(a$sources, qtp_check(r, checks = "comparability", B = 0)$founder$sources)
  expect_output(print(a), "scored_sd")
})

test_that("commitments that cannot be tested stay in the table, with the reason", {
  two <- qtp_test(fit_of(theory(c(.31, .28))))
  expect_true(is.na(two$p) && is.na(two$bf))
  expect_identical(two$reading, "not tested: too few sources")
  expect_equal(two$sources, 2)
  expect_output(print(two), "Not tested: 1 \\(too few sources\\)")
  same <- qtp_test(fit_of(theory(rep(.31, 5))))
  expect_identical(same$reading, "not tested: no spread")
  # Three estimates of two sources are not enough, next to a relation that is tested
  d <- rbind(theory(c(.3, .2, .4), source = c(1, 1, 2)), transform(theory(exact_sources(12, .3)), relation = "A_to_C"))
  a <- qtp_test(fit_of(d))
  expect_identical(a$reading[a$relation == "A_to_B"], "not tested: too few sources")
  expect_equal(a$mean[a$relation == "A_to_C"], .3)
  expect_false(is.na(a$p[a$relation == "A_to_C"]))
})

test_that("the printed table explains itself", {
  set.seed(1)
  a <- qtp_test(fit_of(theory(rnorm(12, .30, .10))))
  out <- paste(capture.output(print(a)), collapse = " ")
  expect_match(out, "how many times as likely")
  expect_no_match(out, "p_holm")
  expect_match(out, "stated_sd")
  # A value just below the cut-off does not look like the cut-off
  a[c("bf", "reading")] <- list(2.98, "not decided")
  expect_output(print(a), "2.98 +not decided")
  a$bf <- 12.66
  expect_output(print(a), "12.7 ")
  # A part of the columns prints as an ordinary table
  expect_output(print(a[c("relation", "bf")]), "relation")
  expect_no_match(paste(capture.output(print(a[c("relation", "bf")])), collapse = " "), "how many times")
})

test_that("wrong arguments stop with a clear message", {
  fit <- fit_of(theory(c(.3, .2, .4, .35)))
  expect_error(qtp_test(data.frame()), "Supply a fit")
  expect_error(qtp_test(fit, copied = NA), "copied")
  expect_error(qtp_test(fit, width = 0), "width")
  expect_error(qtp_test(fit, width = c(1, 2)), "width")
  expect_error(qtp_test(fit, bf_cut = 1), "bf_cut")
  expect_error(qtp_test(fit, level = 1), "level")
})

test_that("the planning table of the guide is right", {
  edge <- function(k, level) stats::uniroot(function(t) commitment_bf(t / sqrt(k), 1, k, 0)$other - log(level), c(0, 40), tol = 1e-6)$root
  inside <- function(cut, miss, k) diff(stats::pt(c(-cut, cut), k - 1, miss * sqrt(k)))
  for (r in list(c(10, 32, 24, 10, 3, 19, 68), c(20, 62, 39, 9, 2, 39, 96), c(40, 76, 35, 3, 1, 72, 100))) {
    k <- r[1]
    t05 <- stats::qt(.975, k - 1)
    support <- min(edge(k, 3), t05)
    against <- max(edge(k, 1 / 3), t05)
    holds <- vapply(c(0, .25, .5), function(m) inside(support, m, k), 0)
    off <- vapply(c(0, .5, 1), function(m) 1 - inside(against, m, k), 0)
    expect_true(all(abs(100 * c(holds, off) - r[-1]) <= .5))
  }
})

test_that("qtp_report() adds the readings when it gets them", {
  set.seed(7)
  d <- data.frame(relation = rep(c("A_to_B", "A_to_C"), each = 12), source_id = rep(paste0("s", 1:12), 2),
                  year = rep(2001:2012, 2), estimate = c(stats::rnorm(12, .60, .1), stats::rnorm(12, .30, .1)), se = .05,
                  delta = .30, delta_se = 0, anchor_type = "theory_derived", anchor_year = 2000)
  fit <- qtp(d, commitment = "provided")
  test <- qtp_test(fit)
  r <- qtp_report(fit, test = test)
  expect_identical(r$item, 1:13)
  expect_identical(r$topic[8], "Test of the stated numbers")
  expect_match(r$report[8], "^2 numbers tested: 1 off, ")
  expect_match(r$report[8], "width of 0.71 standard deviations; clear from 3 or 1/3 on", fixed = TRUE)
  expect_identical(r[-8, "report"], qtp_report(fit)$report)
  expect_error(qtp_report(fit, test = data.frame()), "qtp_test")
  fit <- suppressWarnings(qtp(d, commitment = "earliest"))
  expect_match(qtp_report(fit, test = qtp_test(fit))$report[8], "^0 numbers tested; 2 not tested\\.")
})
