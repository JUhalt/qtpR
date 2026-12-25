# Results of qtp_check() that must not depend on the unit of the effects, on
# rounding error, or on the version that made the fit.

flags_of <- function(chk, check) chk$flags[chk$flags$check %in% check, , drop = FALSE]
quiet_check <- function(d, ..., tau = "relation", commitment = "provided")
  suppressWarnings(qtp_check(qtp(d, commitment = commitment, tau = tau), B = 0, ...))

test_that("qtp_check() gives the same verdicts in every unit", {
  set.seed(1)
  d <- data.frame(source_id = paste0("s", 1:12), relation = "x", year = 2001:2012,
                  estimate = round(rnorm(12, .3, .08), 3), se = round(seq(.031, .092, length.out = 12), 4),
                  metric = "mg")
  scaled <- function(u) transform(d, estimate = estimate * u, se = se * u)
  one <- quiet_check(d, commitment = "earliest")
  expect_false(is.na(one$trend$pet_p))
  for (unit in c("1e-9", "1e9")) {
    u <- as.numeric(unit)
    chk <- quiet_check(scaled(u), commitment = "earliest")
    expect_equal(chk$trend[c("trend_p", "pet_p")], one$trend[c("trend_p", "pet_p")], info = unit)
    expect_equal(chk$trend$pet_slope, one$trend$pet_slope, info = unit)
    expect_identical(chk$flags$severity, one$flags$severity, info = unit)
    # Before, every very small SE counted as one from a rounded interval
    expect_equal(chk$se_rounding$scored_rel_err_25, one$se_rounding$scored_rel_err_25, info = unit)
  }
})

test_that("the weighted regression is that of lm()", {
  set.seed(2)
  x <- stats::rnorm(15)
  y <- .2 * x + stats::rnorm(15)
  w <- stats::rexp(15)
  s <- summary(stats::lm(y ~ x, weights = w))$coefficients
  r <- chk_wls(y, x, w)
  expect_equal(unname(r[c("intercept", "slope", "se_slope", "t", "p")]), unname(c(s[1, 1], s[2, ])))
  expect_equal(chk_wls(y, x * 1e-12, w * 1e20)[["p"]], r[["p"]])
})

test_that("SEs from intervals of one width count as equal", {
  # They differ in the last bit, which stopped qtp_check()
  y <- c(.27, .31, .26, .38, .32, .26, .32, .34, .33, .28, .38, .32, .27, .19)
  se <- qtp_se_from_ci(round(y - .05, 2), round(y + .05, 2))
  expect_gt(length(unique(se)), 2L)
  d <- data.frame(source_id = paste0("s", 1:14), relation = "x", year = 2001:2014, estimate = y, se = se)
  chk <- quiet_check(d, commitment = "earliest")
  expect_identical(chk$trend$pet_p, NA_real_)
  expect_false(is.na(chk$trend$trend_p))
})

test_that("an influence check reports a changed sign only when the mean changes sides", {
  # Without c, the only row left has a skill of 0
  d <- data.frame(source_id = c("a", "b", "c"), relation = "x", year = 2001:2003,
                  estimate = c(.2, .3, .45), se = c(.05, .06, .04))
  chk <- quiet_check(d, checks = "influence", commitment = "earliest")
  f <- flags_of(chk, "influence_source")
  f <- f[startsWith(f$message, "skill_crps"), ]
  expect_identical(as.character(f$severity), "skipped")
  expect_match(f$message, "was not judged")
  expect_false(any(grepl("sign", f$message)))
  # All later rows in one year: the reference is the commitment, and every
  # skill is 0 up to rounding error
  set.seed(4)
  e <- expand.grid(source_id = paste0("s", 1:5), relation = c("p", "q"), stringsAsFactors = FALSE)
  e$year <- ifelse(e$source_id == "s1", 2001, 2003)
  e$estimate <- round(stats::rnorm(10, .3, .1), 2)
  e$se <- round(stats::runif(10, .03, .09), 3)
  chk <- quiet_check(e, checks = c("influence", "dependence"), commitment = "earliest")
  x <- chk$influence[chk$influence$score != "z", ]
  expect_identical(unique(x$mean), 0)
  expect_identical(unique(x$n_sign_flip), 0L)
  expect_false(any(flags_of(chk, "influence_relation")$severity[1:2] > "ok"))
})

test_that("the text on log skill separates tails from a sign", {
  tails <- function(d) {
    chk <- quiet_check(d, checks = "influence")
    list(flag = flags_of(chk, "skill_log_tails"), row = chk$influence[chk$influence$score == "skill_log", ][1L, ],
         advice = check_advice_for("skill_log_tails", chk))
  }
  base <- data.frame(source_id = paste0("s", 1:9), relation = "x", year = 2001:2009, se = .05, delta = .3,
                     delta_se = 0, anchor_type = "theory_derived")
  seen <- c(sign = FALSE, tails = FALSE)
  for (seed in 1:40) {
    set.seed(seed)
    r <- tails(transform(base, estimate = round(stats::rnorm(9, .3, .08), 2)))
    if (r$flag$severity != "note") next
    if (abs(r$row$mean - r$row$median) > r$row$se_cr2) {
      seen[["tails"]] <- TRUE
      expect_match(r$flag$message, "driven by tails")
      expect_match(r$advice, "^Mean and median log skill disagree")
    } else {
      seen[["sign"]] <- TRUE
      expect_match(r$flag$message, "the direction of log skill is unclear")
      expect_match(r$advice, "^The direction of log skill is unclear")
    }
  }
  expect_true(all(seen))
})

test_that("the advice of icc_z does not claim a correlation that the test does not show", {
  set.seed(5)
  hits <- 0L
  for (i in 1:40) {
    d <- expand.grid(source_id = paste0("s", 1:6), relation = letters[1:4], stringsAsFactors = FALSE)
    d <- transform(d, year = 2005, estimate = stats::rnorm(24, .3, .1), se = .05, delta = .3, delta_se = .02,
                   anchor_type = "theory_derived")
    chk <- quiet_check(d, checks = "dependence")
    f <- flags_of(chk, "icc_z")
    if (f$severity == "note" && !f$untested_cutoff) {
      hits <- hits + 1L
      expect_match(check_advice_for("icc_z", chk), "^The F test does not show")
    }
    if (f$untested_cutoff) expect_match(check_advice_for("icc_z", chk), "^Rows from the same source look correlated")
  }
  expect_gt(hits, 0L)
})

test_that("intervals of a commitment that are too wide give a warning only with a supplied tau", {
  # Half of the estimates lie at the commitment and a few far off, so the
  # estimated tau is large and the 50% intervals hold nearly all of them
  d <- data.frame(source_id = paste0("s", 1:40), relation = "r", year = 2001:2040,
                  estimate = .3 + c(rep(c(0, .01, -.01, .02, -.02), 7), .9, -.9, .8, -.8, .7), se = .04,
                  delta = .3, delta_se = 0, anchor_type = "theory_derived")
  estimated <- flags_of(quiet_check(d, checks = "calibration"), c("coverage_wide", "ref_coverage_wide"))
  wide <- estimated[estimated$check == "coverage_wide", ]
  expect_identical(as.character(wide$severity), "note")
  expect_true(wide$untested_cutoff)
  expect_match(wide$message, paste("; a note, not a warning, because effects that are not normal or SEs that are",
                                   "too large can cause it although the commitment is right"), fixed = TRUE)
  expect_match(wide$threshold, "at most a note with an estimated tau", fixed = TRUE)
  # The finding about the reference concerns the shared model: still a warning
  reference <- estimated[estimated$check == "ref_coverage_wide", ]
  expect_identical(as.character(reference$severity), "warning")
  expect_false(reference$untested_cutoff)
  supplied <- flags_of(quiet_check(d, checks = "calibration", tau = .2), "coverage_wide")
  expect_identical(as.character(supplied$severity), "warning")
  expect_false(supplied$untested_cutoff)
  expect_match(supplied$threshold, "a warning needs 10 or more rows", fixed = TRUE)
})

test_that("a coverage note says why it is not a warning", {
  set.seed(6)
  d <- data.frame(source_id = paste0("s", 1:40), relation = "r", year = 2001:2040,
                  estimate = stats::rnorm(40, .55, .05), se = .04, delta = .3, delta_se = .01,
                  anchor_type = "theory_derived")
  estimated <- flags_of(quiet_check(d, checks = "calibration"), "coverage_narrow")
  expect_identical(as.character(estimated$severity), "note")
  expect_true(estimated$untested_cutoff)
  expect_match(estimated$message, "a note, not a warning, because tau was estimated")
  expect_match(estimated$threshold, "at most a note, because tau was estimated")
  supplied <- flags_of(quiet_check(d, checks = "calibration", tau = .05), "coverage_narrow")
  expect_identical(as.character(supplied$severity), "warning")
  expect_match(supplied$threshold, "a warning needs 10 or more rows")
  expect_no_match(supplied$message, "a note, not a warning")
  # Holm over two tested relations takes a weak finding above the level
  y <- .3 + c(-.22, .21, .2, -.19, .05, -.04, .11, -.1, .09, .02)
  w <- data.frame(source_id = paste0("t", 1:20), relation = rep(c("a", "b"), each = 10), year = 2001:2010,
                  estimate = c(y, .3 + (y - .3) / 3), se = .05, delta = .3, delta_se = 0,
                  anchor_type = "theory_derived")
  for (tau in seq(.02, .09, .005)) {
    f <- flags_of(quiet_check(w, checks = "calibration", tau = tau), "coverage_narrow")
    if (identical(as.character(f$severity), "note")) break
  }
  expect_match(f$message, "a note, not a warning, because the Holm-adjusted p is not below 0.025", fixed = TRUE)
})

test_that("review fits of version 0.2.0 get no false effect_type finding", {
  set.seed(2)
  x <- qtp_simulate_reviews()
  x$samples$effect_type <- "corrected"
  x$reviews$corrected <- NULL
  fit <- suppressWarnings(qtp_reviews(x$samples, x$reviews))
  new <- flags_of(qtp_check(fit, "comparability", B = 0), "effect_type")
  old <- fit
  old$reviews$corrected_supplied <- NULL            # not in version 0.2.0
  f <- flags_of(qtp_check(old, "comparability", B = 0), "effect_type")
  expect_identical(as.character(f$severity), "note")
  expect_identical(f$severity, new$severity)
  expect_match(f$message, "corrected may be blank")
  expect_match(f$message, "so fit again")
  expect_no_match(new$message, "fit again")
  # A stated TRUE still matches
  old$reviews$corrected <- TRUE
  expect_identical(as.character(flags_of(qtp_check(old, "comparability", B = 0), "effect_type")$severity), "ok")
  # Its reviews can be passed back: they are read as the sheet they came from
  again <- suppressWarnings(qtp_reviews(x$samples, fit$reviews[names(fit$reviews) != "corrected_supplied"]))
  expect_identical(again$issues, fit$issues)
  expect_identical(again$reviews$corrected_supplied, fit$reviews$corrected_supplied)
  expect_identical(again$reviews$cutoff_supplied, fit$reviews$cutoff_supplied)
})

test_that("the outliers check names its rows", {
  d <- data.frame(source_id = paste0("s", 1:12), relation = "x", year = 2001:2012,
                  estimate = c(.30, .32, .28, .31, .29, .33, .27, .30, 18, .31, .29, .30), se = .05)
  f <- flags_of(quiet_check(d, checks = "integrity", commitment = "earliest"), "outliers")
  expect_match(f$message, "expected): s9 x (18.00).", fixed = TRUE)
})
