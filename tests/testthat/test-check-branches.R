# Tests of qtp_check() and of the printed view on small programs whose results
# can be worked out by hand: no reference forecast, one source, one row per
# relation, blank or unusual columns, supplied and prequential tau, study-level
# fits without optional columns.

# One relation x with one row per source and year (from 2001), SE .05 and a
# theory commitment of .3 stated as exact; `...` replaces or adds columns.
branch_data <- function(estimate, ...) {
  n <- length(estimate)
  d <- data.frame(source_id = sprintf("S%02d", seq_len(n)), relation = "x", year = 2000 + seq_len(n),
                  estimate = estimate, se = .05, delta = .3, delta_se = 0,
                  anchor_type = "theory_derived", anchor_id = "external", anchor_year = 2000)
  new <- list(...)
  d[names(new)] <- new
  d
}

branch_fit <- function(d, ...) suppressWarnings(qtp(d, commitment = "provided", ...))

# Samples of relation x, one per year from 2001, and reviews of the samples up
# to 2003, for qtp_reviews().
branch_samples <- function(estimate, ...) {
  n <- length(estimate)
  d <- data.frame(sample_id = sprintf("s%02d", seq_len(n)), relation = "x", year = 2000 + seq_len(n),
                  estimate = estimate, se = .05)
  new <- list(...)
  d[names(new)] <- new
  d
}

branch_reviews <- function(review_id, estimate = .3, ...) {
  data.frame(review_id = review_id, relation = "x", year = 2004, cutoff_year = 2003,
             estimate = estimate, se = .03, tau = .05, k = 3, model = "random", ...)
}

branch_review_fit <- function(...) suppressWarnings(qtp_reviews(...))

# The findings of some checks, with severities as text and a note past an
# untested cut-off as "past cut-off".
branch_flags <- function(chk, check) {
  f <- chk$flags[chk$flags$check %in% check, ]
  f$word <- ifelse(f$untested_cutoff, "past cut-off", as.character(f$severity))
  f
}

branch_error <- function(code) tryCatch({
  force(code)
  "no error"
}, error = conditionMessage)

# The detailed view as one string, unwrapped.
branch_detail <- function(chk)
  paste(utils::capture.output(print(chk, detail = TRUE, width = 1000)), collapse = "\n")

# ------------------------------------------------------------- arguments

test_that("surplus arguments without a name are reported", {
  fit <- branch_fit(branch_data(c(.3, .28, .35)))
  check <- function(...) qtp_check(fit, "all", 0, NULL, "PM", .95, "auto", "effect_type",
                                   c("ci_lower", "ci_upper"), NULL, list(), ...)
  expect_identical(branch_error(check(5)), "Unknown argument(s) to qtp_check(): <unnamed>")
  expect_identical(branch_error(check(5, foo = 1)), "Unknown argument(s) to qtp_check(): <unnamed>, foo")
})

test_that("an object with the class of a fit but no rows is refused", {
  expect_identical(branch_error(qtp_check(structure(list(rows = NULL), class = "qtp_fit"))),
                   "Supply a fit returned by qtp()")
  expect_identical(branch_error(qtp_check(structure(list(rows = NULL), class = c("qtp_review_fit", "qtp_fit")))),
                   "Supply a fit returned by qtp_reviews()")
})

test_that("the threshold ci_tol works for review fits", {
  # s2 lies .02 below its interval, whose width fits its SE (.18 / 3.92 = .046)
  s <- branch_samples(c(.30, .30, .30, .30), ci_lower = c(.20, .32, .20, .20), ci_upper = c(.40, .50, .40, .40))
  fit <- branch_review_fit(s, branch_reviews("R1"), membership = FALSE)
  ci <- function(...) branch_flags(qtp_check(fit, checks = "integrity", B = 0, thresholds = list(...)), "ci_consistency")
  for (f in list(ci(), ci(ci_tol = .01), ci(ci_tol = 0))) {
    expect_identical(f$id, "s02 x")
    expect_identical(f$word, "past cut-off")
  }
  f <- ci(ci_tol = .03)
  expect_identical(f$word, "ok")
  expect_identical(f$message, "Every estimate lies inside its interval and SEs match the widths.")
})

# ------------------------------------------------------------- effect scale

test_that("the effect scale follows the metric column, then the scale argument", {
  run <- function(metric, ...) {
    d <- branch_data(rep(.3, 4), se = .1)
    d$metric <- metric
    qtp_check(branch_fit(d), checks = c("integrity", "calibration"), B = 0, ...)
  }
  # Implied N at r = .3 and SE .1: (.91 / .1)^2 + 1 = 83.81 for r, and
  # 1 / .1^2 + 3 = 103 for Fisher z.
  for (m in c("r", " COR ")) {
    chk <- run(m)
    expect_identical(chk$settings$scale, "r")
    expect_equal(chk$implied_n$q50, 83.81)
  }
  # The scale was stated, not guessed from the values
  expect_match(branch_flags(chk, "scale_bounds")$message, "^Correlations: in 0 of 4 scored rows")
  expect_match(branch_flags(run(NULL), "scale_bounds")$message,
               "^Treated as correlations because every estimate and commitment lies in \\(-1, 1\\): in 0 of 4")
  for (m in c("z", "Fisher z")) {
    chk <- run(m)
    expect_identical(chk$settings$scale, "fisher_z")
    expect_equal(chk$implied_n$q50, 103)
    expect_null(chk$scale)
    expect_identical(branch_flags(chk, "scale_bounds")$message,
                     sprintf("Not a correlation scale (metric '%s'): the bounds of r were not checked.", m))
  }
  # Another metric, and relations on two scales, are neither
  two <- branch_data(rep(.3, 4), relation = rep(c("a", "b"), each = 2), metric = rep(c("r", "z"), each = 2))
  two <- qtp_check(branch_fit(two), checks = c("integrity", "calibration"), B = 0)
  other <- list("metric 'd'" = run("d"), "metric 'r', 'z'" = two, "scale = 'other'" = run("r", scale = "other"))
  for (why in names(other)) {
    chk <- other[[why]]
    expect_identical(chk$settings$scale, "other")
    expect_null(chk$implied_n)
    f <- branch_flags(chk, c("implied_n", "scale_bounds"))
    expect_identical(f$word, c("skipped", "skipped"))
    # The metric that was found is named with the argument that overrules it
    advice <- if (why == "scale = 'other'") c("", "") else
      c(" If the values are correlations or Fisher z, set scale = 'r' or scale = 'fisher_z'.",
        " If the values are correlations, set scale = 'r'.")
    expect_identical(f$message, paste0(c(
      sprintf("Not a correlation or Fisher z scale (%s): implied sample sizes were not checked.", why),
      sprintf("Not a correlation scale (%s): the bounds of r were not checked.", why)), advice))
  }
  expect_identical(run("d", scale = "r")$settings$scale, "r")
  # Without a metric column, a value of 1 or more cannot be a correlation
  f <- branch_flags(qtp_check(branch_fit(branch_data(c(.3, .4, 1.1))), checks = c("integrity", "calibration"), B = 0),
                    c("implied_n", "scale_bounds"))
  expect_identical(f$message, c(
    paste("Not a correlation or Fisher z scale (an estimate or commitment lies outside (-1, 1)): implied sample sizes",
          "were not checked. If the values are Fisher z, set scale = 'fisher_z'."),
    "Not a correlation scale (an estimate or commitment lies outside (-1, 1)): the bounds of r were not checked."))
})

test_that("common names of the two metrics are recognized", {
  scale_of <- function(metric) check_scale("auto", data.frame(metric = metric, estimate = .3), data.frame(delta = .3))$scale
  for (m in c("r", "Cor", "Corr.", "correlation", "pearson", "Pearson r", "Pearson's r"))
    expect_identical(scale_of(m), "r", label = m)
  for (m in c("z", "z_r", "zr", "fz", "Fisher z", "Fisher's z", "fisher_z", "Fisher r-to-z"))
    expect_identical(scale_of(m), "fisher_z", label = m)
  # A squared correlation is not a correlation
  for (m in c("d", "beta", "log OR", "1", "r2", "R\u00b2")) expect_identical(scale_of(m), "other", label = m)
})

test_that("without a metric column, a value outside (-1, 1) rules out correlations", {
  scale_of <- function(...) qtp_check(branch_fit(branch_data(...)), checks = "integrity", B = 0)$settings$scale
  expect_identical(scale_of(c(.3, .4, .9)), "r")
  expect_identical(scale_of(c(.3, .4, 1.1)), "other")
  expect_identical(scale_of(c(.3, .4, .9), delta = 1), "other")
})

test_that("scale_bounds gives the normal mass outside [-1, 1]", {
  run <- function(se) {
    fit <- branch_fit(branch_data(rep(.9, 4), se = se, delta = .9, metric = "r"), reference = "none")
    qtp_check(fit, checks = "calibration", B = 0)
  }
  # tau is 0 and the commitment exact, so the predictive SD is the SE and the
  # upper bound lies 2 SDs above the commitment: more than 1%, less than 5%
  chk <- run(.05)
  expect_identical(chk$scale$forecaster, "commitment")
  expect_equal(chk$scale$max, stats::pnorm(-2), tolerance = 1e-8)
  expect_identical(c(chk$scale$gt_01, chk$scale$gt_05), c(4L, 0L))
  f <- branch_flags(chk, "scale_bounds")
  expect_identical(f$word, "note")
  expect_identical(f$value, 0)
  expect_match(f$message, paste("in 0 of 4 scored rows (0%) the commitment's normal predictive puts more than 5% of its",
                                "mass outside [-1, 1] (more than 1% in 4 rows; maximum 2%, x)"), fixed = TRUE)
  # 1 SD above it: 16% in every row
  chk <- run(.1)
  expect_equal(chk$scale$max, stats::pnorm(-1), tolerance = 1e-8)
  f <- branch_flags(chk, "scale_bounds")
  expect_identical(f$word, "past cut-off")
  expect_identical(f$value, 1)
  expect_match(f$message, paste("Correlations: in 4 of 4 scored rows (100%) the commitment's normal predictive puts",
                                "more than 5% of its mass outside [-1, 1] (more than 1% in 4 rows; maximum 16%, x);",
                                "4 rows have |r| > .5."),
               fixed = TRUE)
})

# ------------------------------------------------------------- integrity

test_that("ci_consistency names the rows of a qtp() fit", {
  est <- c(.30, .28, .35, .25)
  d <- branch_data(est, ci_lower = est - .098, ci_upper = est + .098)
  chk <- qtp_check(branch_fit(d), checks = "integrity", B = 0)
  f <- branch_flags(chk, "ci_consistency")
  expect_identical(f$word, "ok")
  expect_identical(f$message, "Every estimate lies inside its interval and SEs match the widths.")
  expect_equal(chk$ci$se_ratio, rep(.05 / (.196 / (2 * stats::qnorm(.975))), 4))
  expect_null(chk$ci$table)

  # Swapped bounds, a missing bound, and a shifted interval of half the width
  d$ci_lower[1:3] <- c(.9, NA, .5)
  d$ci_upper[c(1, 3)] <- c(.1, .6)
  f <- branch_flags(qtp_check(branch_fit(d), checks = "integrity", B = 0), "ci_consistency")
  expect_identical(f$statistic, c("reversed", "estimate", "one_bound_missing", "se_ci_mismatch"))
  expect_identical(f$word, c("serious", "past cut-off", "past cut-off", "note"))
  expect_identical(f$id, c("S01 x", "S03 x", NA, NA))
  expect_identical(f$message, c(
    "S01 x: the lower bound 0.900 exceeds the upper bound 0.100; columns may be swapped or shifted.",
    "S03 x: estimate 0.350 lies outside its own interval [0.500, 0.600]; columns may be shifted.",
    "1 row(s) report only one CI bound: S02 x.",
    "1 row(s) have an SE that does not match the width of their 95% CI (SE / (width / 3.92) outside [0.75, 1.33]): S03 x."))
})

test_that("blank CI columns are not taken for a passed check", {
  d <- branch_data(c(.30, .28, .35), ci_lower = "", ci_upper = NA)
  chk <- qtp_check(branch_fit(d), checks = "integrity", B = 0)
  f <- branch_flags(chk, "ci_consistency")
  expect_identical(f$word, "skipped")
  expect_identical(f$message, "The CI columns are empty: estimates were not checked against their intervals.")
  expect_null(chk$ci)
})

test_that("CI bounds and sample sizes stored as factors are read as numbers", {
  est <- c(.30, .28, .35, .25)
  d <- branch_data(est, ci_lower = est - .098, ci_upper = est + .098, n = c(331, 340, 308, 352))
  chk <- qtp_check(branch_fit(d), checks = "integrity", B = 0)
  d[c("ci_lower", "ci_upper", "n")] <- lapply(d[c("ci_lower", "ci_upper", "n")], factor)
  expect_equal(qtp_check(branch_fit(d), checks = "integrity", B = 0), chk)
  expect_identical(branch_flags(chk, c("ci_consistency", "implied_n"))$word, c("ok", "ok"))
  # The formula in the message is the one used: ((1 - .3^2) / .05)^2 + 1 = 332
  expect_equal(chk$implied_n$q100, ((1 - .25^2) / .05)^2 + 1)
  expect_match(branch_flags(chk, "implied_n")$message, "^Implied N from \\(\\(1 - r\\^2\\)/SE\\)\\^2 \\+ 1: median")
})

test_that("CI bounds and sample sizes that are not numbers are named", {
  est <- c(.30, .28, .35, .25)
  d <- branch_data(est, ci_lower = c("(.2)", est[2:4] - .098), ci_upper = est + .098,
                   n = c("1,200", "-", "", "352"))
  chk <- qtp_check(branch_fit(d), checks = "integrity", B = 0)
  expect_identical(is.na(chk$ci$ci_lower), c(TRUE, FALSE, FALSE, FALSE))
  expect_false(any(chk$ci$one_missing))
  f <- branch_flags(chk, c("ci_consistency", "implied_n"))
  expect_identical(f$word, c("note", "note"))
  expect_identical(f$value, c(1, 2))
  expect_identical(f$message[1], paste("1 row(s) have a CI bound that is not a number, so it was not compared:",
                                       "S01 x ('(.2)'). Enter a plain number, or leave the cell blank."))
  expect_match(f$message[2], paste("2 row(s) have a reported n that is not a number, so it was not compared: S01 x",
                                   "('1,200'), S02 x ('-'). Enter a plain number (1200, not 1,200), or leave the cell blank."),
               fixed = TRUE)
  d$ci_lower <- d$ci_upper <- "n/a"
  f <- branch_flags(qtp_check(branch_fit(d), checks = "integrity", B = 0), "ci_consistency")
  expect_identical(f$word, "skipped")
  expect_match(f$message, "^The CI columns hold no number \\('n/a'\\)")
  # A blank column was not compared, and the message does not say that it was
  implied <- function(n) branch_flags(qtp_check(branch_fit(branch_data(est, n = n)), checks = "integrity", B = 0), "implied_n")
  expect_match(implied(c(331, NA, NA, NA))$message, "No row implies fewer than 10 participants or more than 2 times its reported n\\.$")
  expect_match(implied(NA)$message, "No row implies fewer than 10 participants\\.$")
})

test_that("within_relation_duplicates counts exact copies apart from stacked theory versions", {
  dup <- function(d) branch_flags(qtp_check(branch_fit(d), checks = "integrity", B = 0),
                                  "within_relation_duplicates")
  d <- branch_data(c(.30, .28, .35, .25))
  f <- dup(rbind(d, d[c(2, 2), ]))
  expect_identical(f$value, 2)
  expect_identical(f$word, "note")
  copied <- paste("row(s) repeat another row of their relation exactly (same source, year, estimate and SE).",
                  "Tau, the reference and commitment = 'earliest' count them once, but each copy that is a test row is scored.")
  expect_identical(f$message, paste("2", copied))

  stacked <- rbind(cbind(d, theory_version = "v1"), cbind(d, theory_version = "v2"))
  stacked$delta[5:8] <- .2
  versions <- paste("4 further row(s) repeat an observation under another theory version (stacked versions),",
                    "as intended; each version scores its own copy.")
  f <- dup(stacked)
  expect_identical(f$value, 0)
  expect_identical(f$word, "ok")
  expect_identical(f$message, paste("No row repeats another row of its relation and theory version exactly.",
                                    versions))
  f <- dup(rbind(stacked, stacked[6, ]))
  expect_identical(f$value, 1)
  expect_identical(f$word, "note")
  expect_identical(f$message, paste("1", copied, versions))
})

test_that("rows with a rounded SE that hold most of HQ pass both cut-offs", {
  # At estimate = delta, HQ is delta^2 / (2 se^2), so a row's share of HQ is
  # its share of 1 / se^2. The first SE is that of a CI of width .02, which
  # may be off by half.
  se <- c(.02 / 3.92, rep(.0521, 3))
  fit <- branch_fit(branch_data(rep(.3, 4), se = se), reference = "none")
  chk <- qtp_check(fit, checks = c("integrity", "hq"), B = 0)
  share <- (1 / se[1]^2) / sum(1 / se^2)
  expect_equal(share, .972, tolerance = 1e-3)
  expect_equal(chk$se_rounding$hq_share, share)
  expect_identical(c(chk$se_rounding$rounded, chk$se_rounding$rel_err_25), c(1L, 1L))
  f <- branch_flags(chk, c("se_rounding", "hq_se_rounding"))
  expect_identical(f$word, c("past cut-off", "past cut-off"))
  expect_equal(f$value, c(.25, share))
  expect_identical(f$message, c(
    paste("25.0% of SEs look back-computed from 2-decimal CIs (SE x 3.92 is a multiple of .01); 1 of them",
          "(1 scored) could be off by 25% or more. They hold 97.2% of unscaled HQ (absolute values)."),
    "Rows whose SE could be off by 25% or more from CI rounding hold 97.2% of unscaled HQ (absolute values)."))
  # The first is an ordinary note when those rows hold little of HQ
  chk <- qtp_check(fit, checks = "integrity", B = 0, thresholds = list(se_hq_share = .98))
  expect_identical(branch_flags(chk, "se_rounding")$word, "note")
})

# ------------------------------------------------------------- heterogeneity

test_that("relations with one estimate each leave nothing to check about tau and signs", {
  fit <- branch_fit(branch_data(c(.3, .4), relation = c("a", "b")))
  chk <- qtp_check(fit, checks = c("integrity", "heterogeneity"), B = 0)
  expect_null(chk$tau)
  expect_null(chk$sign)
  f <- branch_flags(chk, c("tau_dl_outside_ci", "tau_estimator_ratio", "tau_influential_row", "tau_k_small"))
  expect_identical(f$word, rep("skipped", 4))
  expect_identical(unique(f$message), "No relation has two or more estimates: tau cannot be estimated.")
  f <- branch_flags(chk, c("sign_suspect", "outliers"))
  expect_identical(f$word, rep("skipped", 2))
  expect_identical(unique(f$message), "No relation has 4 or more estimates for leave-one-out residuals.")
  # Three estimates are still too few, and the limit in the message is the one used
  fit <- branch_fit(branch_data(c(.30, .28, .35)))
  expect_null(qtp_check(fit, checks = "integrity", B = 0)$sign)
  chk <- qtp_check(fit, checks = "integrity", B = 0, thresholds = list(min_k_sign = 3))
  expect_identical(nrow(chk$sign), 3L)
})

test_that("two tau estimates of zero agree", {
  chk <- qtp_check(branch_fit(branch_data(rep(.3, 4))), checks = "heterogeneity", B = 0)
  expect_equal(c(chk$tau$tau_DL, chk$tau$tau_PM), c(0, 0))
  expect_identical(chk$tau$pm_dl_ratio, 1)
  expect_identical(branch_flags(chk, "tau_estimator_ratio")$word, "ok")
})

test_that("the level of the Q-profile interval is printed as given", {
  fit <- branch_fit(branch_data(c(.30, .28, .35, .25)))
  for (level in c(.975, .999, .95)) {
    chk <- qtp_check(fit, checks = "heterogeneity", B = 0, level = level)
    text <- paste0("Q-profile ", 100 * level, "% CI")
    expect_identical(branch_flags(chk, "tau_dl_outside_ci")$message,
                     sprintf("The DL tau of every relation lies inside its %s.", text))
    expect_match(check_collapse_labels(chk)[["tau_dl_outside_ci"]], text, fixed = TRUE)
  }
})

test_that("tau_fallback says where a prequential tau comes from", {
  fallback <- function(anchor_year) {
    d <- branch_data(c(.30, .28, .35, .25, .33), anchor_year = anchor_year)
    chk <- qtp_check(branch_fit(d, tau = "prequential"), checks = "heterogeneity", B = 0)
    branch_flags(chk, "tau_fallback")
  }
  # The rows of 2001 and 2002 precede the commitment: evidence, but not scored
  f <- fallback(2003)
  expect_identical(f$word, "ok")
  expect_identical(f$message, "Every scored row used its own relation's tau from strictly earlier years.")
  # Scored, they have fewer than two earlier rows
  f <- fallback(2000)
  expect_identical(f$value, 2)
  expect_identical(f$message, "2 scored row(s) borrowed tau from other relations or used 0.")
})

# ------------------------------------------------------------- dependence

test_that("a design effect between the two levels is an ordinary note", {
  # Three sources with means .2, .3 and .4 and two rows each .05 from the mean:
  # MSB = 2 x .02 / 2 = .02 and MSW = 6 x .0025 / 3 = .005, so ICC = .015 / .025
  # = .6 and the design effect is 1 + .6 x (12 / 6 - 1) = 1.6. z is linear in
  # the estimate with one slope, so it has the same ICC.
  d <- branch_data(c(.15, .25, .25, .35, .35, .45), source_id = rep(c("A", "B", "C"), each = 2))
  chk <- qtp_check(branch_fit(d), checks = "dependence", B = 0)
  z <- chk$dependence[chk$dependence$score == "z", ]
  expect_equal(c(z$icc, z$deff, z$n_eff), c(.6, 1.6, 3.75))
  f <- branch_flags(chk, "icc_z")
  expect_identical(f$word, "note")
  expect_match(f$message, paste("ICC of z within one source = 0.60, design effect 1.60: the 6 scored rows carry the",
                                "information of about 4 independent rows"), fixed = TRUE)
  # One relation cannot show whether estimates of one source are alike in several
  expect_match(f$message, paste("^Whether estimates of one source are alike could not be tested: the test needs 6 or more",
                                "relations that are linked by shared sources, and here 1 relation has rows of several sources\\."))
  expect_identical(f$value, NA_real_)
})

# 6 relations with rows of the same four sources, and the flag of icc_z
flip_rows <- function(R = 6L, ...) {
  y <- rep(c(.10, .25, .40, .55), R) + rep(c(-.02, 0, .02, .01, -.01, .03, -.03, .04), length.out = 4L * R)
  branch_data(y, source_id = rep(LETTERS[1:4], R), relation = rep(sprintf("r%02d", seq_len(R)), each = 4), year = 2010, ...)
}
flip_flag <- function(d, ...) branch_flags(qtp_check(branch_fit(d, ...), checks = "dependence", B = 0), "icc_z")

# The sign-flip test by its definition: standardized residuals of the
# relations' weighted means; every change of signs of whole relations; a common
# slope on the SE fitted anew each time
flip_by_lm <- function(d, tau2) {
  sd <- sqrt(tau2 + d$se^2)
  w <- 1 / sd
  g <- factor(d$relation)
  r <- stats::resid(stats::lm(I(d$estimate / sd) ~ 0 + w:g))
  o <- stats::resid(stats::lm(I(d$se / sd) ~ 0 + w:g))
  stat <- function(sign) {
    e <- sign[as.integer(g)] * r
    if (sum(o^2) > 1e-12) e <- stats::resid(stats::lm(e ~ 0 + o))
    sum(tapply(e, as.character(d$source_id), sum)^2)
  }
  T <- apply(expand.grid(rep(list(c(1, -1)), nlevels(g))), 1L, stat)
  mean(T >= stat(rep(1, nlevels(g))) - 1e-9)
}

test_that("the sign-flip test of icc_z is that of its definition", {
  p <- function(d, tau2, ...) chk_source_flip(d$estimate, d$se, tau2, d$source_id, d$relation, ...)$p
  data <- unlist(lapply(5:7, function(seed) {
    set.seed(seed)
    d <- expand.grid(source_id = 1:5, relation = letters[1:6])[-c(2, 9, 17, 30), ]
    d$se <- stats::runif(nrow(d), .03, .2)
    d$estimate <- .3 + stats::rnorm(nrow(d), 0, d$se)
    list(d, transform(d, se = .1), transform(d, se = c(.05, .1, .2)[1 + as.integer(relation) %% 3]))
  }), recursive = FALSE)
  for (x in data) {
    one <- p(x, .01)
    expect_equal(one, flip_by_lm(x, .01))
    expect_gt(one, 1 / 32)   # the smallest p would hide every error
    # The unit, the mean of a relation, its name and the order of rows do not matter
    y <- x[sample(nrow(x)), ]
    y$relation <- rev(letters)[as.integer(y$relation)]
    y$source_id <- 9 - y$source_id
    y$estimate <- 100 * (y$estimate + match(y$relation, letters))
    y$se <- 100 * y$se
    expect_equal(p(y, 100), one)
    # A relation with the rows of one source says nothing about sources
    expect_equal(p(rbind(x, data.frame(source_id = 1, relation = "z", se = .1, estimate = c(.1, .9))), .01), one)
  }
})

test_that("icc_z takes one tau2, the mean over the relations", {
  set.seed(14)
  d <- expand.grid(source_id = paste0("S", 1:6), relation = letters[1:6], stringsAsFactors = FALSE)[-c(4:6, 10:12), ]
  d <- cbind(d, year = 2010, se = stats::runif(30, .03, .15), delta = .3, delta_se = 0, anchor_type = "theory_derived")
  d$estimate <- .3 + stats::rnorm(30, 0, sqrt(d$se^2 + rep(c(0, 0, .1, .2, .05, .3)^2, c(3, 3, 6, 6, 6, 6))))
  s <- branch_fit(d)$rows
  p <- flip_flag(d)$value
  expect_equal(p, flip_by_lm(s, mean(tapply(s$tau^2, as.character(s$relation), mean))))
  # Another tau2 would be seen here
  for (other in c(mean(s$tau^2), mean(tapply(s$tau, as.character(s$relation), mean))^2, 0)) expect_false(flip_by_lm(s, other) == p)
})

test_that("icc_z is not tested when less than a tenth is left after the slope", {
  left <- function(d, tau2) {
    sd <- sqrt(tau2 + d$se^2)
    w <- 1 / sd
    g <- factor(d$relation)
    P <- diag(nrow(d)) - outer(w, w) * outer(g, g, `==`) / as.vector(tapply(w^2, g, sum))[g]
    o <- as.vector(P %*% (d$se / sd))
    M <- diag(nrow(d)) - outer(o, o) / sum(o^2)
    K <- P %*% outer(d$source_id, d$source_id, `==`) %*% P
    apart <- outer(g, g, `!=`)
    sum((M %*% K %*% M)[apart]^2) / sum(K[apart]^2)
  }
  seen <- vapply(seq(.1, .5, .02), function(v) {
    set.seed(1)
    d <- expand.grid(row = 1:2, source_id = 1:2, relation = letters[1:6])
    d$se <- c(.05, .1)[d$source_id] * stats::runif(24, 1 - v, 1 + v)
    d$estimate <- stats::rnorm(24)
    x <- left(d, .001)
    expect_identical(chk_source_flip(d$estimate, d$se, .001, d$source_id, d$relation)$why, if (x < .10) "left" else "")
    x
  }, 0)
  expect_true(any(seen > .05 & seen < .10) && any(seen > .10 & seen < .15))
})

test_that("the order of rows does not change icc_z with more than 10 relations", {
  set.seed(3)
  d <- data.frame(s = rep(1:4, 12), r = rep(sprintf("r%02d", 1:12), each = 4), y = stats::rnorm(48, 0, .1), se = .05)
  p <- function(d) chk_source_flip(d$y, d$se, .01, d$s, d$r)$p
  expect_gt(p(d), .05)
  expect_identical(p(d[48:1, ]), p(d))
})

test_that("the sign changes of icc_z form a group and leave the random numbers alone", {
  same <- function(R, set = rep(1L, R), ...) chk_signs(R, set, ...)
  key <- function(S) apply(S, 1L, paste, collapse = " ")
  S <- same(6L)
  expect_identical(dim(S), c(32L, 6L))
  expect_true(all(S[1L, ] == 1) && all(S[, 1L] == 1))
  set.seed(1)
  before <- .Random.seed
  S <- same(14L, seed = 1L)
  expect_identical(.Random.seed, before)
  expect_identical(same(14L, seed = 1L), S)
  expect_identical(dim(S), c(512L, 14L))
  expect_true(all(S[1L, ] == 1))
  # The product of two changes is one of the changes
  expect_true(all(key(S[rep(c(2L, 77L, 300L), each = 512L), ] * S[rep(1:512, 3L), ]) %in% key(S)))
  # Few changes turn only whole sets of linked relations
  set <- rep(c(1L, 8L), each = 7L)
  S <- same(14L, set, seed = 1L)
  expect_lt(mean(rowSums(S != S[, set]) == 0), .05)
  # All changes up to 10 relations, a random group above
  S <- same(10L, seed = 1L)
  expect_identical(nrow(unique(S)), 512L)
  expect_true(all(S[, 1L] == 1))
  expect_false(all(same(11L, seed = 1L)[, 1L] == 1))
  # With five links some first draws have to be drawn again
  set <- c(rep(1L, 6L), 7:11)
  turn <- vapply(1:40, function(i) { S <- same(11L, set, seed = i); mean(rowSums(S != S[, match(set, set)]) == 0) }, 0)
  expect_lt(max(turn), .05)
  # Without five links no draw would do
  expect_error(same(11L, 1:11))
})

test_that("a commitment that is off does not look like dependence", {
  # Independent rows; a source has one SE in all relations; every commitment is .3 too high
  set.seed(1)
  d <- data.frame(source_id = rep(paste0("s", 1:12), 6), relation = rep(letters[1:6], each = 12), year = 2010,
                  se = rep(seq(.02, .13, by = .01), 6), delta_se = 0, anchor_type = "theory_derived")
  d$estimate <- .3 + stats::rnorm(72, 0, d$se)
  off <- flip_flag(cbind(d, delta = .6))
  expect_gt(off$value, .05)
  expect_equal(off$value, flip_flag(cbind(d, delta = .3))$value)
  # The F test of z, which the check used before, gives p < .001
  z <- branch_fit(cbind(d, delta = .6))$rows
  a <- stats::anova(stats::lm(z ~ relation, z), stats::lm(z ~ relation + source_id, z))
  expect_lt(a$`Pr(>F)`[2], .001)
})

test_that("icc_z goes past its cut-off by the sign-flip test and never warns", {
  d <- flip_rows()
  word <- function(fit, ...) branch_flags(qtp_check(fit, checks = "dependence", B = 0, ...), "icc_z")$word
  f <- flip_flag(d)
  expect_identical(f$word, "past cut-off")
  # The smallest p that 6 relations allow
  expect_identical(f$value, 1 / 32)
  expect_match(f$message, paste("^Sign-flip test of whether estimates of one source are alike in different relations: p 0\\.031",
                                "\\(6 relations with rows of several sources\\)\\. It is not reliable when small studies give larger estimates\\."))
  expect_identical(word(branch_fit(d, tau = .05)), "past cut-off")
  # Past the threshold no longer: what is left is the design effect's note
  expect_identical(word(branch_fit(d), thresholds = list(icc_p = .025)), "note")
  expect_error(word(branch_fit(d), thresholds = list(icc_p = 1)), "probability below 1")
  # More than 10 relations: a random set of sign changes with a fixed seed
  many <- flip_flag(flip_rows(12L))
  expect_identical(many$word, "past cut-off")
  expect_identical(flip_flag(flip_rows(12L))$value, many$value)
  # Prequential fits and review fits
  expect_identical(flip_flag(rbind(d, transform(d, year = year + 20)), tau = "prequential")$word, "past cut-off")
  s <- branch_samples(d$estimate, paper_id = d$source_id, relation = d$relation, year = d$year)
  rv <- data.frame(review_id = paste0("R", 1:6), relation = unique(d$relation), year = 2000, estimate = .3, se = .02)
  f <- branch_flags(qtp_check(suppressWarnings(qtp_reviews(s, rv, membership = FALSE)), checks = "dependence", B = 0), "icc_z")
  expect_identical(f$word, "past cut-off")
  expect_match(f$message, "estimates of one paper are alike in different relations: p 0.031", fixed = TRUE)
})

test_that("icc_z says why sources could not be tested", {
  says <- function(d, text, word = "note", ...) {
    f <- flip_flag(d, ...)
    expect_identical(f$word, word)
    expect_identical(f$value, NA_real_)
    expect_match(f$message, paste0("could not be tested: ", text), fixed = TRUE)
  }
  needs <- "the test needs 6 or more relations that are linked by shared sources, and here "
  d <- flip_rows()
  says(d[d$relation != "r06", ], paste0(needs, "5 relations have rows of several sources."))
  # Rows of one source each: also when the estimates follow their SEs
  se <- seq(.03, .2, length.out = 10)
  slopes <- branch_data(c(.1 + 2 * se, .6 - 2 * se) + rep(c(.01, -.01), 10), source_id = rep(c("A", "B"), each = 10),
                        relation = rep(c("p", "q"), each = 10))
  slopes$se <- rep(se, 2)
  says(slopes, paste0(needs, "no relation has rows of several sources."), "skipped")
  # Two sets of relations without a shared source
  says(transform(d, source_id = paste0(source_id, relation < "r04")), paste0(needs, "6 relations form 2 separate groups (relations minus groups must be at least 5)."))
  # Each source with one SE: taking out the slope takes out most of two sources
  two <- d[d$source_id %in% c("A", "D"), ]
  two$se <- ifelse(two$source_id == "A", .05, .1)
  says(two, "sources can hardly be told apart from their SEs.")
  # Copies of one estimate
  flat <- transform(d, estimate = .3, delta = .2, se = seq(.05, .1, length.out = 24))
  says(flat, "the estimates do not vary within relations.", flip_flag(flat)$word)
  # One of six relations has nothing to turn: no p below .05 exists. Either its
  # estimates are equal, or the slope on the SE takes out all that it has
  pair <- branch_data(rep(c(.2, .6), 6), se = .1, source_id = rep(c("A", "B"), 6), relation = rep(letters[1:6], each = 2), year = 2010)
  expect_identical(flip_flag(pair)$value, 1 / 32)
  few <- "with these estimates and SEs no p-value below .05 is possible."
  says(transform(pair, estimate = replace(estimate, 1:2, .4)), few)
  says(transform(pair, se = replace(se, 1L, .05)), few)
})

test_that("the seed gives the same result with any random number generator of the user", {
  kind <- RNGkind()
  on.exit(suppressWarnings(RNGkind(kind[1L], kind[2L], kind[3L])))
  p <- function() flip_flag(transform(flip_rows(12L), estimate = estimate + rep(c(0, .3, .1), 16)))$value
  draws <- function() chk_with_seed(4L, c(stats::runif(2), stats::rnorm(2), sample(1000L, 2L)))
  usual <- list(p(), draws())
  RNGkind("L'Ecuyer-CMRG", "Box-Muller")
  set.seed(1)
  before <- .Random.seed
  expect_identical(list(p(), draws()), usual)
  expect_identical(.Random.seed, before)
  expect_identical(RNGkind()[1:2], c("L'Ecuyer-CMRG", "Box-Muller"))
})

test_that("icc_z counts an observation once when theory versions are stacked", {
  # Independent rows, one per source: the copies of a row are no dependence
  y <- c(.35, .22, .41, .28, .33, .19, .38, .30, .26, .44)
  two <- function(d) rbind(cbind(d, theory_version = "v1"), cbind(transform(d, delta = .4), theory_version = "v2"))
  k <- qtp_check(branch_fit(two(branch_data(y))), checks = "dependence", B = 0)
  f <- branch_flags(k, "icc_z")
  expect_false(f$word %in% c("warning", "past cut-off"))
  expect_match(f$message, "^Whether estimates of one source are alike could not be tested: each source has one observation\\.")
  expect_match(check_advice_for("icc_z", k), "does not show, or could not test, that rows of one source are correlated")
  # Several rows per source: the test is the one without the second version
  set.seed(8)
  d <- data.frame(source_id = rep(paste0("s", 1:12), 6), relation = rep(letters[1:6], each = 12),
                  year = 2010, delta_se = .02, anchor_type = "theory_derived")
  d$se <- round(stats::runif(72, .03, .12), 3)
  d$estimate <- .3 + rep(stats::rnorm(12, 0, .06), 6) + stats::rnorm(72, 0, .08)
  v1 <- cbind(d, delta = .3)
  v2 <- cbind(d, delta = rep(c(.1, .3, .5), each = 24), theory_version = "v2")
  one <- flip_flag(v1)
  expect_false(is.na(one$value))
  stacked <- rbind(cbind(v1, theory_version = "v1"), v2)
  expect_equal(flip_flag(stacked)$value, one$value)
  expect_equal(flip_flag(stacked[sample(144), ]), flip_flag(stacked))
  # Also when the versions share only some relations, or a version is blank
  part <- cbind(v1, theory_version = ifelse(d$relation == "a", "", "v1"))
  expect_equal(flip_flag(rbind(part, v2[d$relation != "a", ]))$value, one$value)
  expect_false(grepl("NA", flip_flag(rbind(part, v2[d$relation != "a", ]))$message))
})

test_that("icc_z counts a sample once when it is scored for several reviews", {
  # Independent samples, one per paper, scored for three reviews
  set.seed(4)
  s <- branch_samples(.3 + stats::rnorm(20, 0, .1), paper_id = paste0("p", 1:20), year = rep(2005:2009, 4))
  rv <- data.frame(review_id = c("R1", "R2", "R3"), relation = "x", year = 2001:2003, estimate = c(.2, .3, .4), se = .02)
  icc <- function(s, rv) branch_flags(qtp_check(suppressWarnings(qtp_reviews(s, rv, membership = FALSE)),
                                                checks = "dependence", B = 0), "icc_z")
  f <- icc(s, rv)
  expect_identical(f$word, "note")
  expect_match(f$message, "^Whether estimates of one paper are alike could not be tested: each paper has one sample\\.")
  # Papers with samples of six relations, each scored for two reviews
  s <- branch_samples(.3 + stats::rnorm(36, 0, .1), paper_id = rep(paste0("p", 1:6), 6), relation = rep(letters[1:6], each = 6),
                      year = 2005)
  rv <- data.frame(review_id = paste0("R", 1:12), relation = letters[1:6], year = rep(2001:2002, each = 6),
                   estimate = rep(c(.2, .4), each = 6), se = .02)
  f <- icc(s, rv)
  expect_equal(f$value, icc(s, rv[1:6, ])$value)
  expect_match(f$message, "are alike in different relations, each sample once: p ", fixed = TRUE)
})

test_that("icc_z says when the design effect is too low", {
  # Relations in a ring, each with two sources, and each source in two relations
  set.seed(1)
  s <- c(sapply(1:6, function(r) rep(c(r, r %% 6 + 1), 2)))
  d <- branch_data(.3 + stats::rnorm(6, 0, .15)[s] + stats::rnorm(24, 0, .05), source_id = paste0("S", s),
                   relation = rep(letters[1:6], each = 4), year = 2010)
  # The ring links all relations, although no source reports in more than two
  expect_false(is.na(flip_flag(d)$value))
  expect_match(flip_flag(d)$message, "(too low if rows of one source are correlated, because taking out the differences between relations also takes out differences between sources): the 24 scored rows carry the information of at most about", fixed = TRUE)
  # Sources that report in all relations
  expect_no_match(flip_flag(flip_rows())$message, "too low")
  # Sources that report in several relations keep their differences, also when
  # sets of them share no relation: 5 sets of 4 sources x 3 relations
  g <- expand.grid(source = 1:4, relation = 1:3, set = 1:5)
  expect_equal(chk_icc_expected(paste(g$set, g$source), paste(g$set, g$relation), .3), .3, tolerance = .1)
  # The expected mean squares by matrix algebra, for an unbalanced layout
  cl <- c(1, 1, 2, 2, 2, 3, 3, 4, 4, 4, 4)
  gr <- c(1, 2, 1, 1, 3, 2, 3, 1, 2, 2, 3)
  P <- function(x) { Z <- outer(x, unique(x), "==") + 0; Z %*% (t(Z) / colSums(Z)) }
  M <- diag(11) - P(gr)
  V <- M %*% (.8 * diag(11) + .2 * outer(cl, cl, "==")) %*% M
  msb <- sum(P(cl) * V) / 3
  msw <- sum((diag(11) - P(cl)) * V) / 7
  n0 <- (11 - sum(table(cl)^2) / 11) / 3
  expect_equal(chk_icc_expected(cl, gr, .2), (msb - msw) / (msb + (n0 - 1) * msw))
})

test_that("pit_commitment compares twice the median p with its threshold", {
  y <- .12 + c(.30, .28, .35, .25, .33, .41, .22, .37, .29, .44)
  fit <- branch_fit(branch_data(y))
  at <- function(x) branch_flags(qtp_check(fit, checks = "calibration", B = 20, seed = 1,
                                           thresholds = list(pit_warning = x)), "pit_commitment")
  p <- at(.05)$value
  expect_lt(p, .025)
  expect_identical(at(.05)$word, "past cut-off")
  expect_identical(at(2 * p + 1e-6)$word, "past cut-off")
  # Between the median and twice the median: past the former cut-off
  expect_false(at(1.5 * p)$word %in% c("warning", "past cut-off"))
  # Other fits
  other <- qtp_check(branch_fit(branch_data(y), tau = .05), checks = "calibration", B = 20, seed = 1)
  expect_identical(branch_flags(other, "pit_commitment")$word, "past cut-off")
  s <- branch_samples(y + .3, year = 2001:2010)
  rv <- data.frame(review_id = "R", relation = "x", year = 2000, estimate = .3, se = .02)
  other <- qtp_check(suppressWarnings(qtp_reviews(s, rv, membership = FALSE)), checks = "calibration", B = 20, seed = 1)
  expect_identical(branch_flags(other, "pit_commitment")$word, "past cut-off")
  # The reference follows the same rule
  far <- branch_fit(branch_data(c(rep(.1, 3), rep(.6, 17)), se = .02))
  chk <- qtp_check(far, checks = "calibration", B = 20, seed = 1)
  f <- branch_flags(chk, "pit_reference")
  expect_lt(f$value, .025)
  expect_identical(f$word, "past cut-off")
  # The interpretation goes by the same rule
  expect_identical(branch_flags(chk, "pit_interpretation")$threshold, "twice the median p >= 0.05")
  # The commitments fail and the reference passes: only an estimated tau can be the cause as well
  say <- function(...) branch_flags(qtp_check(branch_fit(branch_data(y), ...), checks = "calibration", B = 20, seed = 1),
                                    "pit_interpretation")$message
  expect_match(say(), paste("points to a finding about the commitments, or to effects that are not normal. Selective",
                            "publication can cause it too. When relations have few estimates, the error of"), fixed = TRUE)
  expect_match(say(tau = .05), "Selective publication can cause it too\\.$")
})

test_that("sources with several rows but one row per relation leave dependence open", {
  # Centering on the relation makes every value 0, so there is no ICC although
  # each source has two rows
  d <- branch_data(c(.30, .45, .20, .33, .30, .45, .20, .33), source_id = rep(c("A", "A", "B", "B"), 2),
                   relation = rep(c("p", "q", "r", "s"), 2), year = rep(2001:2002, each = 4))
  chk <- qtp_check(branch_fit(d[1:4, ], tau = .05), checks = "dependence", B = 0)
  z <- chk$dependence[chk$dependence$score == "z", ]
  expect_identical(z$largest_cluster, 2L)
  expect_true(is.na(z$icc))
  f <- branch_flags(chk, "icc_z")
  expect_identical(f$word, "skipped")
  expect_identical(f$message, paste("Each relation has one scored row, so dependence within sources cannot be",
                                    "separated from differences between relations."))
  # Two rows per relation, but a reference forecast for the second only
  f <- branch_flags(qtp_check(branch_fit(d, tau = .05), checks = "dependence", B = 0), c("icc_z", "icc_skill"))
  expect_identical(f$word[2], "skipped")
  expect_match(f$message[2], "^Each relation has one row with skill, so dependence within sources")
})

test_that("icc_skill does not compare its ICC with that of z", {
  # One row per source: nothing to estimate
  chk <- qtp_check(branch_fit(branch_data(c(.30, .28, .35, .25, .33))), checks = "dependence", B = 0)
  f <- branch_flags(chk, c("icc_z", "icc_skill"))
  expect_identical(f$word, c("ok", "ok"))
  expect_identical(f$message, paste("No source contributes two", c("scored rows:", "rows with skill:"),
                                    "there is no within-source dependence to estimate."))
  # Skill differences more clustered than z
  y <- c(.36, .21, .30, .29, .41, .24, .20, .33, .26, .38, .31, .17)
  chk <- qtp_check(branch_fit(branch_data(y, source_id = rep(LETTERS[1:4], 3), delta_se = .02)),
                   checks = "dependence", B = 0)
  icc <- stats::setNames(chk$dependence$icc, chk$dependence$score)
  expect_gt(min(icc[c("skill_crps", "skill_log")]), icc[["z"]])
  expect_match(branch_flags(chk, "icc_skill")$message, sprintf(
    "^Clustering of the skill differences by source: ICC %.3f for skill_crps, %.3f for skill_log \\(design effects",
    icc[["skill_crps"]], icc[["skill_log"]]))
})

test_that("rows from one source say nothing about dependence between sources", {
  # z = 0, 1, 2, 3 with tau 0
  fit <- branch_fit(branch_data(c(.30, .35, .40, .45), source_id = "A"), tau = 0)
  chk <- qtp_check(fit, checks = c("dependence", "influence"), B = 0)
  z <- chk$dependence[chk$dependence$score == "z", ]
  expect_equal(c(z$n, z$clusters, z$largest_cluster, z$G_eff, z$mean), c(4, 1, 4, 1, 1.5))
  expect_equal(z$se_naive, sqrt(5 / 3) / 2)
  expect_true(is.na(z$se_cr2) && is.na(z$df_satt) && is.na(z$p_cr2))
  f <- branch_flags(chk, c("icc_z", "icc_skill", "cluster_df", "few_clusters_relation"))
  expect_identical(f$word, rep("skipped", 4))
  expect_identical(f$message, c(
    "All scored rows come from one source: dependence between sources cannot be estimated.",
    rep("All skill rows come from one source.", 3)))
  f <- branch_flags(chk, c("influence_source", "influence_relation"))
  expect_identical(f$word, rep("skipped", 6))
  expect_identical(f$message[5:6], c("z: fewer than two source units, so leaving one out is undefined.",
                                     "z: fewer than two relation units, so leaving one out is undefined."))
})

test_that("the overlap table and message cover blank, undeclared and unchecked studies", {
  chk <- qtp_check(branch_fit(branch_data(c(.30, .28, .35), primary_studies = c("", " ", NA))),
                   checks = "dependence", B = 0)
  expect_identical(as.data.frame(chk, what = "overlap"),
                   data.frame(state = "unknown", detail = "primary_studies is empty"))
  f <- branch_flags(chk, "overlap")
  expect_identical(f$word, "note")
  expect_match(f$message, "^Primary-study overlap between sources is unknown \\(primary_studies is empty\\)\\.")
  # IDs are separated by semicolons: a cell with commas only is read as one ID
  studies <- function(x) branch_flags(qtp_check(branch_fit(branch_data(c(.30, .28, .35), primary_studies = x)),
                                                checks = "dependence", B = 0), "overlap")
  f <- studies(c("a,b", "b,c", "d"))
  expect_identical(f$word, "note")
  expect_identical(f$message, paste("No primary study appears under more than one source. 2 cell(s) of",
                                    "primary_studies hold a comma but no semicolon and were read as one ID each",
                                    "(row(s) 1, 2); separate several IDs with semicolons."))
  expect_identical(studies(c("Li, 2001; Wu, 2003", "b", "d"))$word, "ok")
  # A shared study is known to be shared, also when another row lists nothing
  f <- studies(c("a;b", "b;c", NA))
  expect_identical(f$word, "warning")
  expect_match(f$message, "2 of 3 scored rows list primary studies; 1 studies appear under more than one source")
  expect_identical(studies(c("a;b", "c", NA))$word, "note")
  chk <- qtp_check(branch_fit(branch_data(c(.30, .28, .35))), checks = "comparability", B = 0)
  expect_identical(branch_error(as.data.frame(chk, what = "overlap")),
                   "x$overlap is empty: its check was skipped or not run (see x$flags)")

  fit <- branch_review_fit(branch_samples(c(.30, .28, .35, .25, .33)), branch_reviews("R1"), membership = FALSE)
  chk <- qtp_check(fit, checks = "dependence", B = 0)
  expect_identical(chk$overlap$state, "declared_none")
  f <- branch_flags(chk, "overlap")
  expect_identical(f$word, "ok")
  expect_identical(f$message, paste("No sample is listed as pooled by a review; the scored rows are distinct primary",
                                    "samples, so primary-study double counting is resolved by design."))
})

# ------------------------------------------------------------- calibration

test_that("without a reference forecaster its checks are skipped", {
  fit <- branch_fit(branch_data(c(.30, .28, .35, .25, .33, .22)), reference = "none")
  chk <- qtp_check(fit, checks = c("dependence", "calibration"), B = 0)
  skill <- chk$dependence[chk$dependence$score %in% c("skill_crps", "skill_log"), ]
  expect_equal(c(skill$n, skill$clusters), rep(0, 4))
  expect_true(all(is.na(skill[c("G_eff", "icc", "mean", "se_naive", "se_cr2", "df_satt", "p_cr2")])))
  expect_identical(chk$calibration$forecaster, "commitment")
  expect_identical(chk$coverage$forecaster, "commitment")
  expect_identical(chk$scale$forecaster, "commitment")
  skipped <- chk$flags[chk$flags$severity == "skipped", ]
  expect_identical(stats::setNames(skipped$message, skipped$check), c(
    icc_skill = "No rows with skill (no reference forecast).",
    cluster_df = "No rows with skill (no reference forecast).",
    few_clusters_relation = "No rows with skill (no reference forecast).",
    pit_reference = "No rows with skill: the reference forecaster was not fitted or has no earlier evidence.",
    pit_interpretation = paste("Without the reference forecaster, commitment calibration cannot be separated",
                               "from model adequacy."),
    ref_coverage_narrow = "No rows with skill: the reference forecaster's coverage was not checked.",
    ref_coverage_wide = "No rows with skill: the reference forecaster's coverage was not checked."))
  expect_identical(branch_flags(chk, "tails")$id, "commitment")
})

test_that("a failing reference is a note about the shared model", {
  # Estimates alternate 6.7 SEs below and above the commitment, with tau
  # supplied as 0: z = -20/3 and 20/3 in turn
  fit <- branch_fit(branch_data(rep(c(.1, .5), 10), se = .03), tau = 0)
  chk <- qtp_check(fit, checks = "calibration", B = 5, seed = 1)
  expect_equal(c(chk$calibration$mean_z[1], chk$calibration$sd_z[1]), c(0, 20 / 3 * sqrt(20 / 19)))
  expect_lt(max(chk$calibration$src_ad_p_median), .01)
  f <- branch_flags(chk, c("pit_commitment", "pit_reference"))
  expect_identical(f$word, rep("past cut-off", 2))
  expect_identical(f$statistic, rep("src_ad_p_median", 2))
  expect_match(f$message[2], "^Reference forecaster's \\(model check\\) PIT: .* on all 19 rows; with one row per source")
  f <- branch_flags(chk, "pit_interpretation")
  expect_identical(f$word, "note")
  expect_match(f$message, "^Both fail: the shared predictive model")
})

test_that("a few extreme rows on both sides are a note, not a heavy tail", {
  # z = 4, 3.6 and -4 among 12 rows with tau 0: neither tail holds the 5 rows
  # that its cut-off needs, but .0027 x 12 = .03 rows beyond 3 are expected
  fit <- branch_fit(branch_data(c(.50, .48, .10, rep(c(.29, .30, .31), 3))), tau = 0, reference = "none")
  chk <- qtp_check(fit, checks = "calibration", B = 0)
  f <- branch_flags(chk, "tails")
  expect_identical(f$word, "note")
  expect_equal(f$value, 2 / 12)
  expect_identical(f$message, paste("Commitments: 8.3% of rows below the 2.5% predictive quantile and 16.7% above the",
                                    "97.5% quantile (2.5% each expected); 3 rows with |z| > 3 (0.0 expected)."))
  # With tail_min = 2 the upper tail is past its cut-off
  chk <- qtp_check(fit, checks = "calibration", B = 0, thresholds = list(tail_min = 2))
  expect_identical(branch_flags(chk, "tails")$word, "past cut-off")
})

test_that("a fit without commitment_sd recovers it from the predictive variance", {
  # commitment SD .1, SE .05 and tau .05: the rows share .01 / .015 of their
  # predictive variance
  fit <- branch_fit(branch_data(c(.30, .28, .35, .25, .33, .22), delta_se = .1), tau = .05)
  old <- fit
  old$rows$commitment_sd <- NULL
  chk <- qtp_check(old, checks = "calibration", B = 0)
  expect_equal(chk$calibration$shared_r2[1], 2 / 3)
  expect_equal(chk, qtp_check(fit, checks = "calibration", B = 0))
})

# ------------------------------------------------------------- comparability

test_that("effect_type compares the commitment's type with that of the scored rows", {
  # The commitment comes from source F, whose own row gives its type
  d <- branch_data(c(.30, .28, .35), source_id = c("F", "A", "B"), anchor_type = "historical", anchor_id = "F",
                   anchor_year = 2001, effect_type = c("corrected", "observed", "observed"))
  run <- function(d, ...) qtp_check(branch_fit(d), checks = "comparability", B = 0, ...)
  chk <- run(d)
  expect_identical(chk$effect_type, data.frame(relation = "x", scored = 2L, scored_types = "observed",
                                               commitment_type = "corrected", mixed = FALSE, mismatch = TRUE))
  f <- branch_flags(chk, "effect_type")
  expect_identical(f$word, "serious")
  expect_identical(f$id, "x")
  expect_identical(f$message, "x: the commitment is a corrected effect but the scored rows are observed.")
  d$effect_type <- "observed"
  f <- branch_flags(run(d), "effect_type")
  expect_identical(f$word, "ok")
  expect_identical(f$message, "Each relation uses one effect type, matching its commitment.")
  # delta_effect_type comes before the type of the founding row
  d$delta_effect_type <- "observed"
  d$effect_type <- "corrected"
  expect_identical(branch_flags(run(d), "effect_type")$message,
                   "x: the commitment is an observed effect but the scored rows are corrected.")
  # A founding source with two types leaves the commitment's type open
  d <- branch_data(c(.30, .32, .28, .35), source_id = c("F", "F", "A", "B"), anchor_type = "historical",
                   anchor_id = "F", anchor_year = 2002, effect_type = c("corrected", "observed", "observed", "observed"))
  et <- run(d)$effect_type
  expect_identical(et$commitment_type, "mixed")
  expect_false(et$mismatch)
  expect_match(branch_flags(run(d), "effect_type")$message, "not compared with the scored rows: x (several types).",
               fixed = TRUE)

  chk <- run(d, effect_type = NULL)
  expect_null(chk$effect_type)
  f <- branch_flags(chk, "effect_type")
  expect_identical(f$word, "skipped")
  expect_identical(f$message, "effect_type = NULL: effect types were not checked.")
})

test_that("effect_type passes only when every commitment and row was compared", {
  run <- function(...) qtp_check(branch_fit(branch_data(c(.30, .28, .35), ...)), checks = "comparability", B = 0)
  # An external commitment has no type unless delta_effect_type states it
  unknown <- function(why) paste0(
    "The effect type of the commitment is not known in 1 of 1 relations, so it was not compared with the scored rows: ",
    "x (", why, "). State it in a column delta_effect_type (observed, corrected or partial).")
  f <- branch_flags(run(effect_type = "observed"), "effect_type")
  expect_identical(f$word, "note")
  expect_identical(f$message, unknown("no type"))
  expect_match(branch_detail(run(effect_type = "observed")), "Try: Some effect types are not known, so it is open whether", fixed = TRUE)
  expect_match(branch_detail(run(effect_type = "observed", delta_effect_type = "corrected")),
               "Try: Observed, corrected and partial effects are not comparable", fixed = TRUE)
  chk <- run(effect_type = "observed", delta_effect_type = "dissatenuated")
  expect_identical(chk$effect_type$commitment_type, "unrecognized")
  f <- branch_flags(chk, "effect_type")
  expect_identical(f$word, "note")
  expect_identical(f$message, unknown("type not recognized"))
  expect_identical(branch_flags(run(effect_type = "observed", delta_effect_type = "observed"), "effect_type")$word, "ok")
  # Blank types, in all rows and in one
  f <- branch_flags(run(effect_type = " "), "effect_type")
  expect_identical(f$word, "note")
  expect_match(f$message, "^The column effect_type is blank in every scored row: ")
  f <- branch_flags(run(effect_type = c("observed", "", "observed"), delta_effect_type = "observed"), "effect_type")
  expect_identical(f$word, "note")
  expect_identical(f$message, paste("1 of 3 scored rows have a blank effect_type and were not compared (x).",
                                    "Fill it with observed, corrected or partial."))
  # Where delta_effect_type is blank, the founding source's rows give the type
  d <- branch_data(rep(c(.30, .28, .35), 2), relation = rep(c("a", "b"), each = 3), effect_type = "observed",
                   source_id = rep(c("F", "A", "B"), 2), anchor_year = 2001, year = rep(2001:2003, 2),
                   delta_effect_type = rep(c("corrected", NA), each = 3), anchor_id = rep(c("external", "F"), each = 3),
                   anchor_type = rep(c("theory_derived", "historical"), each = 3))
  chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  expect_identical(chk$effect_type$commitment_type, c("corrected", "observed"))
  f <- branch_flags(chk, "effect_type")
  expect_identical(f$word, "serious")
  expect_identical(f$id, "a")
})

test_that("effect_type takes the type of a review from the column corrected", {
  type_of <- function(type, corrected, ...) {
    s <- branch_samples(c(.30, .28, .35, .25, .33), effect_type = type)
    rv <- branch_reviews(paste0("R", seq_along(corrected)), corrected = corrected)
    qtp_check(branch_review_fit(s, rv, membership = FALSE, ...), checks = "comparability", B = 0)
  }
  chk <- type_of("observed", c(TRUE, FALSE))
  expect_identical(chk$effect_type$commitment_type, "mixed")
  expect_true(chk$effect_type$mismatch)
  f <- branch_flags(chk, "effect_type")
  expect_identical(f$word, "serious")
  expect_identical(f$id, "R1 x")
  expect_match(f$message, "^R1 x: the commitment is a corrected effect but the scored rows are observed\\. ")
  f <- branch_flags(type_of("corrected", FALSE), "effect_type")
  expect_identical(f$word, "serious")
  expect_match(f$message, "^R1 x: the commitment is an observed effect but the scored rows are corrected\\. ")
  # A blank cell is no evidence of a mismatch, but it does not pass either
  f <- branch_flags(type_of("corrected", c(NA, NA)), "effect_type")
  expect_identical(f$word, "note")
  expect_match(f$message, "R1 x (corrected is blank), R2 x (corrected is blank). Where the column corrected of the reviews sheet is blank, enter TRUE or FALSE.", fixed = TRUE)
  expect_identical(branch_flags(type_of("observed", NA), "effect_type")$word, "ok")
  expect_identical(branch_flags(type_of("observed", FALSE), "effect_type")$word, "ok")
  # R1 is compared with observed samples only; the mix in its relation, which
  # R2 is scored on, has a finding of its own
  s <- branch_samples(c(.30, .28, .35, .25, .33), pooled_in = c("R1", "R1", "R1", "", ""),
                      effect_type = rep(c("corrected", "observed"), c(3, 2)))
  rv <- branch_reviews(c("R1", "R2"), corrected = TRUE)
  rv$cutoff_year <- c(2003, 2001)
  f <- branch_flags(qtp_check(branch_review_fit(s, rv), checks = "comparability", B = 0), "effect_type")
  expect_identical(f$word, c("serious", "warning"))
  expect_identical(f$id, c("R1 x", "x"))
  # The column does not tell observed from partial correlations
  f <- branch_flags(type_of("partial", FALSE), "effect_type")
  expect_identical(f$word, "note")
  expect_match(f$message, paste("not known in 1 of 1 review x relation groups, so it was not compared with the scored",
                                "rows: R1 x (no type)."), fixed = TRUE)
  # A recomputed commitment has the type of its members (samples 1 to 3)
  s <- branch_samples(c(.30, .28, .35, .25, .33), pooled_in = c("R1", "R1", "R1", "", ""),
                      effect_type = rep(c("corrected", "observed"), c(3, 2)))
  chk <- qtp_check(branch_review_fit(s, branch_reviews("R1"), commitment = "recomputed"), checks = "comparability", B = 0)
  expect_identical(chk$effect_type$commitment_type, "corrected")
  expect_identical(branch_flags(chk, "effect_type")$word, "serious")
  s$effect_type <- c("corrected", "observed", "observed", "observed", "observed")
  chk <- qtp_check(branch_review_fit(s, branch_reviews("R1"), commitment = "recomputed"), checks = "comparability", B = 0)
  expect_match(branch_flags(chk, "effect_type")$message, paste(
    "R1 x (several types). The reviews sheet states only whether a published estimate is corrected, and a recomputed",
    "one needs members of one type; compare the others yourself."), fixed = TRUE)
})

test_that("founder_deviation words theory-derived and empirical commitments differently", {
  # Later estimates .1, .3 and .5 with SE .1: mean .3, tau^2 = .04 - .01 = .03
  # and variance of the mean .04 / 3. The commitment of .8 is exact.
  run <- function(...) qtp_check(branch_fit(branch_data(...)), checks = "comparability", B = 0)
  chk <- run(c(.1, .3, .5), se = .1, delta = .8)
  expect_equal(unlist(chk$founder[c("k_later", "later_mean", "tau_later", "dev", "dev_tau", "dev_z")], use.names = FALSE),
               c(3, .3, sqrt(.03), .5, .5 / sqrt(.03), .5 / sqrt(.03 + .04 / 3)), tolerance = 1e-6)
  f <- branch_flags(chk, "founder_deviation")
  expect_identical(f$word, "note")
  expect_identical(f$message, paste(
    "x: the commitment (0.800, from external) lies 2.4 predictive SDs above the random-effects mean of the 3 later",
    "estimates (0.300; 2.9 tau units). For a theory-derived value this is a finding, not a violation."))
  # A theory-derived commitment without an anchor_id has the same later evidence
  none <- run(c(.1, .3, .5), se = .1, delta = .8, anchor_id = NA)
  same <- setdiff(names(chk$founder), "anchor")
  expect_identical(none$founder[same], chk$founder[same])
  f <- branch_flags(none, "founder_deviation")
  expect_identical(f$word, "note")
  expect_match(f$message, "^x: the commitment \\(0\\.800, from theory\\) lies 2\\.4 predictive SDs above")

  # The same distance for an estimate of .8 taken from the data
  chk <- run(c(.8, .1, .3, .5), source_id = c("F", "A", "B", "C"), se = .1, delta = .8, delta_se = NA,
             anchor_type = "historical", anchor_id = "F", anchor_year = 2001)
  expect_equal(chk$founder$dev_z, .5 / sqrt(.03 + .04 / 3), tolerance = 1e-6)
  expect_identical(branch_flags(chk, "founder_deviation")$word, "past cut-off")

  # The founder's own estimate .1 (SE .1) against three later ones of .5:
  # their tau is 0, and -.4 / sqrt(.01 / 3 + .01) = -3.46
  empirical <- function(...) run(c(.1, .5, .5, .5), source_id = c("F", "A", "B", "C"), se = .1, delta = .1,
                                 delta_se = .1, anchor_type = "historical", anchor_id = "F", anchor_year = 2001, ...)
  chk <- empirical()
  expect_equal(chk$founder$dev_z, -.4 / sqrt(.01 / 3 + .01), tolerance = 1e-6)
  f <- branch_flags(chk, "founder_deviation")
  expect_identical(f$word, "past cut-off")
  far <- paste("x: the commitment (0.100, from F) lies 3.5 predictive SDs below the random-effects mean of the 3",
               "later estimates (0.500; their tau is 0). An empirical founder this far out is not exchangeable",
               "with later estimates (different scale, population or era")
  expect_identical(f$message, paste0(far, "; effect_type unknown)."))
  chk <- empirical(effect_type = "observed")
  expect_identical(branch_flags(chk, "founder_deviation")$message, paste0(far, ")."))
})

test_that("founder_deviation, trend and pet are skipped with too few estimates or years", {
  chk <- qtp_check(branch_fit(branch_data(c(.30, .35))), checks = "comparability", B = 0)
  expect_null(chk$founder)
  expect_null(chk$trend)
  f <- branch_flags(chk, c("founder_deviation", "trend", "pet"))
  expect_identical(f$word, rep("skipped", 3))
  expect_identical(f$message, c("No commitment has 3 or more later estimates to compare it with.",
                                paste("No relation has 5 or more pairs of an early and a late source and",
                                      "estimates from 3 or more years."),
                                paste("PET: no relation has 10 or more estimates from 3 or more years with",
                                      "3 or more different SEs.")))
  # Twelve estimates, but from two years only; then from three
  est <- c(.28, .30, .33, .27, .31, .29, .30, .34, .28, .32, .31, .35)
  se <- seq(.04, .062, by = .002)
  trend <- function(year)
    qtp_check(branch_fit(branch_data(est, year = year, se = se)), checks = "comparability", B = 0)
  chk <- trend(rep(c(2001, 2002), 6))
  expect_null(chk$trend)
  expect_identical(branch_flags(chk, c("trend", "pet"))$word, rep("skipped", 2))
  year <- rep(c(2001, 2002, 2003), each = 4)
  chk <- trend(year)
  expect_identical(chk$trend$k, 12L)
  expect_identical(chk$trend$years, "2001-2003")
  # The estimates vary less than their SEs, so tau is 0 and the slopes are
  # those of the least squares fits with weights 1 / se^2
  expect_identical(chk$trend$tau_aux, 0)
  slope <- function(x) stats::coef(summary(stats::lm(est ~ x, weights = 1 / se^2)))["x", ]
  expect_equal(unlist(chk$trend[c("trend_per_decade", "trend_se", "trend_p")], use.names = FALSE),
               unname(slope(year / 10)[c(1, 2, 4)]))
  expect_equal(unlist(chk$trend[c("pet_slope", "pet_se", "pet_p")], use.names = FALSE),
               unname(slope(se)[c(1, 2, 4)]))
  f <- branch_flags(chk, c("trend", "pet"))
  expect_identical(f$word, c("ok", "ok"))
  expect_identical(f$message[1],
                   paste("No drift over time was found (p >= 0.05) in 1 relation(s) with 5 or more pairs of an early",
                         "and a late source. With few pairs the test finds only strong drift."))
  expect_equal(f$value[2], slope(se)[[4]])
})

test_that("trend and pet follow their own minimum number of estimates", {
  fit <- branch_fit(branch_data(c(.30, .28, .35, .25), se = c(.04, .05, .06, .07)))
  chk <- qtp_check(fit, checks = "comparability", B = 0, thresholds = list(min_k_trend_flag = 4, min_k_pet = 4))
  expect_identical(chk$trend$k, 4L)
  f <- branch_flags(chk, c("trend", "pet"))
  expect_identical(f$word, c("ok", "ok"))
  expect_equal(f$value[2], chk$trend$pet_p)
  expect_null(qtp_check(fit, checks = "comparability", B = 0)$trend)
})

test_that("trend compares early with late sources in pairs", {
  # Twelve sources in mixed order; two estimates from S03 and three from S10
  m <- c(.21, .30, .25, .28, .19, .33, .31, .42, .36, .40, .29, .45)
  year <- c(1990, 1991, 1991, 1993, 1994, 1996, 1997, 1999, 2000, 2002, 2002, 2003)
  se <- c(.05, .09, .04, .05, .06, .03, .05, .08, .04, .07, .02, .05)
  d <- branch_data(m, source_id = sprintf("S%02d", 1:12), year = year, se = se)
  more <- d[c(3, 10, 10), ]
  more$estimate <- c(.35, .44, .50)
  d <- rbind(d, more)[c(7, 15, 2, 9, 4, 13, 1, 12, 6, 3, 14, 5, 8, 10, 11), ]
  mean_of <- replace(m, c(3, 10), c((.25 + .35) / 2, (.40 + .44 + .50) / 3))
  # Sources of one year stand in the order of their names, whatever their SEs
  late_minus_early <- mean_of[7:12] - mean_of[1:6]
  chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  tr <- chk$trend
  expect_identical(c(tr$k, tr$sources, tr$pairs), c(15L, 12L, 6L))
  expect_equal(tr$pair_trend_p, stats::t.test(late_minus_early)$p.value)
  expect_equal(tr$pair_trend_per_decade, 10 * mean(late_minus_early) / mean(year[7:12] - year[1:6]))
  f <- branch_flags(chk, "trend")
  # Several estimates per source do not limit the finding any more
  expect_identical(c(f$id, f$word), c("x", "warning"))
  expect_equal(f$value, tr$pair_trend_per_decade)
  expect_identical(f$threshold, "p >= 0.05 (warning below 0.05/1)")
  expect_match(f$message, "x: estimates drift +0.1", fixed = TRUE)
  expect_match(f$message, "per decade (6 pairs of an early and a late source, p = 5.6e-04)", fixed = TRUE)
  expect_match(f$message, "; both forecasters assume a stable target.", fixed = TRUE)
  # A second relation without drift: the cut-off of the warning is .05 / 2
  flat <- transform(branch_data(.3 + rep(c(.01, -.01), 6)), relation = "y")
  two <- branch_flags(qtp_check(branch_fit(rbind(d, flat)), checks = "comparability", B = 0), "trend")
  expect_identical(c(two$id, two$threshold), c("x", "p >= 0.05 (warning below 0.05/2)"))
})

test_that("trend leaves out the middle source and pairs from one year", {
  p <- function(y, year, source = sprintf("S%02d", seq_along(y))) check_trend_pairs(y, year, source)
  # Five sources: the third is in no pair
  y <- c(.1, .3, 9, .2, .6)
  expect_equal(p(y, 2001:2005), c(pairs = 2, trend = 10 * .2 / 3, p = stats::t.test(c(.1, .3))$p.value))
  # Six sources, four of them from 2003: two pairs are left
  y <- c(.1, .3, .2, .5, .4, .6)
  year <- c(2001, 2002, 2003, 2003, 2003, 2003)
  expect_equal(p(y, year), c(pairs = 2, trend = 10 * .25 / 1.5, p = stats::t.test(c(.4, .1))$p.value))
  # Too few pairs for a test; a single source; years that are all the same
  expect_identical(p(c(.1, .2), c(2001, 2002)), c(pairs = 1, trend = NA, p = NA))
  expect_identical(p(c(.1, .2), c(2001, 2002), c("a", "a")), c(pairs = 0, trend = NA, p = NA))
  expect_identical(p(y, rep(2001, 6)), c(pairs = 0, trend = NA, p = NA))
  # A source with estimates from several years stands at its mean year: here
  # a (2003), b (2002), c (2004), d (2005)
  expect_equal(p(c(.1, .3, .5, .6, .9), c(2001, 2005, 2002, 2004, 2005), c("a", "a", "b", "c", "d")),
               c(pairs = 2, trend = 10 * .4 / 2, p = stats::t.test(c(.6 - .5, .9 - .2))$p.value))
  # Equal differences up to rounding error are no drift
  expect_identical(p(c(.3, .1 + .2, .3, .3 + 1e-16, .3, .1 + .2), 2001:2006), c(pairs = 3, trend = 0, p = 1))
  # Ties are sorted by name in the same way in every language: "C" before "a".
  # testthat runs in the C locale, which would hide a difference
  collate <- Sys.getlocale("LC_COLLATE")
  on.exit(Sys.setlocale("LC_COLLATE", collate), add = TRUE)
  suppressWarnings(Sys.setlocale("LC_COLLATE", "en_US.UTF-8"))  # no change where it does not exist
  expect_equal(p(c(.1, .2, .7, .3, .5, .6), c(2001, 2001, 2001, 2004, 2004, 2004), c("b", "a", "C", "f", "e", "d")),
               c(pairs = 3, trend = 10 * mean(c(.6 - .7, .5 - .2, .3 - .1)) / 3, p = stats::t.test(c(-.1, .3, .2))$p.value))
  # The order of the rows does not matter, also with equal years
  y <- c(.1, .3, .2, .5, .4, .6, .35)
  year <- c(2001, 2001, 2001, 2004, 2004, 2004, 2004)
  s <- c("b", "a", "C", "d", "f", "e", "g")
  i <- c(5, 2, 7, 1, 4, 6, 3)
  expect_identical(p(y[i], year[i], s[i]), p(y, year, s))
})

test_that("trend does not sort sources of one year by an SE that depends on the estimate", {
  # Raw correlations of 40 equal samples without drift, 24 from one year. In
  # the order of their SEs the largest come first, and p was below .05 in about
  # a third of such programs (other layouts: studies/trend-ties)
  set.seed(2)
  r <- tanh(atanh(stats::rnorm(40, .5, .15)) + stats::rnorm(40) / sqrt(147))
  d <- branch_data(r, source_id = sprintf("S%02d", sample(40)), year = 2000 + c(1:8, rep(9, 24), 10:17), se = (1 - r^2) / sqrt(149))
  chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  by_name <- d[order(d$year, d$source_id), "estimate"]
  by_se <- d[order(d$year, d$se), "estimate"]
  year <- sort(d$year)
  apart <- year[21:40] > year[1:20]
  expect_equal(chk$trend$pair_trend_p, stats::t.test((by_name[21:40] - by_name[1:20])[apart])$p.value)
  expect_lt(stats::t.test((by_se[21:40] - by_se[1:20])[apart])$p.value, .01)
  expect_identical(branch_flags(chk, "trend")$word, "ok")
})

test_that("trend needs enough pairs, not enough estimates", {
  trend <- function(d, ...) {
    chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0, ...)
    list(table = chk$trend, flag = branch_flags(chk, "trend"))
  }
  est <- c(.20, .24, .21, .26, .23, .31, .34, .33, .35, .36)
  # Twenty estimates from ten sources, of which seven are from the last year
  late <- branch_data(c(est, est + .01), source_id = rep(sprintf("S%02d", 1:10), 2), year = rep(c(2001, 2002, 2003, rep(2004, 7)), 2))
  x <- trend(late)
  expect_identical(c(x$table$k, x$table$sources, x$table$pairs), c(20L, 10L, 3L))
  expect_identical(x$flag$word, "skipped")
  expect_identical(x$flag$message, "No relation has 5 or more pairs of an early and a late source and estimates from 3 or more years (the most: 3 pair(s) from 10 source(s) in x).")
  # Twelve sources with one estimate per year each have the same mean year
  inside <- trend(branch_data(rep(seq(.1, .4, by = .1), 12) + rep(c(.01, -.01), each = 4), source_id = rep(sprintf("S%02d", 1:12), each = 4),
                              year = rep(2001:2004, 12)))
  expect_match(inside$flag$message, "(the most: 0 pair(s) from 12 source(s) in x).", fixed = TRUE)
  # A huge minimum is no integer, and the check is skipped
  huge <- trend(late, thresholds = list(min_k_trend_flag = 1e10))$flag
  expect_identical(huge$word, "skipped")
  expect_match(huge$message, "No relation has 5000000000 or more pairs", fixed = TRUE)
  # A relation with too few pairs is not tested, so it does not count in the
  # cut-off of the warning
  both <- trend(rbind(late, transform(branch_data(c(est, .37, .41)), relation = "y")))
  expect_identical(both$table$pairs, c(3L, 6L))
  expect_identical(c(both$flag$id, both$flag$threshold), c("y", "p >= 0.05 (warning below 0.05/1)"))
  expect_match(trend(late, thresholds = list(min_k_trend_flag = 6))$flag$message, "3 pairs of an early and a late source", fixed = TRUE)
  # An uneven number is rounded up to whole pairs
  expect_identical(trend(late, thresholds = list(min_k_trend_flag = 7))$flag$word, "skipped")
})

test_that("trend counts the papers of a fit of reviews", {
  ex <- function(f) utils::read.csv(system.file("extdata", f, package = "qtpR"))
  trend <- function(samples) {
    fit <- suppressWarnings(qtp_reviews(samples, ex("tpb-ib-reviews.csv"), membership = ex("tpb-ib-membership.csv")))
    chk <- qtp_check(fit, checks = "comparability", B = 0)
    list(table = chk$trend, flag = branch_flags(chk, "trend"))
  }
  samples <- ex("tpb-ib-samples.csv")
  x <- trend(samples)
  expect_identical(c(x$table$k, x$table$sources, x$table$pairs), c(140L, 119L, 59L))
  expect_identical(x$flag$word, "warning")
  expect_match(x$flag$message, "59 pairs of an early and a late paper", fixed = TRUE)
  # A sample without a paper counts as a paper of its own (see the help page)
  samples$paper_id <- NULL
  expect_identical(trend(samples)$table$sources, 140L)
})

test_that("equal estimates have no trend", {
  # Rounding left residuals of 1e-17 here, with p = .011 and .044 for the slope
  for (est in c(.3, .17)) {
    fit <- branch_fit(branch_data(rep(est, 12), se = seq(.04, .062, by = .002)))
    chk <- qtp_check(fit, checks = "comparability", B = 0)
    expect_identical(unlist(chk$trend[c("pair_trend_per_decade", "pair_trend_p", "trend_per_decade", "trend_se", "trend_p",
                                        "pet_slope", "pet_p")], use.names = FALSE),
                     c(0, 1, 0, 0, 1, 0, 1))
    expect_identical(branch_flags(chk, c("trend", "pet"))$word, c("ok", "ok"))
  }
})

test_that("labels that differ only in punctuation or spacing are named", {
  d <- branch_data(rep(.3, 8), relation = rep(c("A_to_B", "A-to-B", "A to B", "C"), each = 2))
  chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  expect_identical(chk$labels$label[chk$labels$normalized_duplicate], c("A to B", "A-to-B", "A_to_B"))
  expect_false(any(chk$labels$case_duplicate))
  f <- branch_flags(chk, "labels_case")
  expect_identical(f$word, "past cut-off")
  expect_identical(f$value, 3)
  expect_identical(f$id, "A to B / A-to-B / A_to_B")
  expect_identical(f$message, paste("Labels differing only in punctuation or spacing are scored as separate",
                                    "relations: A to B vs A-to-B vs A_to_B."))
})

test_that("labels in every script are compared, one group per label", {
  labels_of <- function(...) {
    x <- c(...)
    d <- data.frame(relation = x, .scored = TRUE)
    tab <- check_label_table(d)
    list(case = tab$label[tab$case_duplicate], punctuation = tab$label[tab$normalized_duplicate])
  }
  none <- list(case = character(), punctuation = character())
  # Two unrelated labels each: Chinese, accented, and punctuation only
  expect_identical(labels_of("\u614b\u5ea6", "\u610f\u5411"), none)
  expect_identical(labels_of("\u00e9galit\u00e9", "\u00e0galit\u00e0"), none)
  expect_identical(labels_of("+", "-"), none)
  expect_length(labels_of("\u614b_\u5ea6", "\u614b \u5ea6")$punctuation, 2)
  expect_identical(labels_of("A.to.B", "A_to_B")$punctuation, c("A.to.B", "A_to_B"))

  case_flags <- function(...) {
    d <- branch_data(rep(.3, 2 * length(c(...))), relation = rep(c(...), each = 2))
    branch_flags(qtp_check(branch_fit(d), checks = "comparability", B = 0), "labels_case")
  }
  f <- case_flags("A_to_B", "a_to_b", "A-to-B")
  expect_identical(f$id, c("A_to_B / a_to_b", "A-to-B / A_to_B / a_to_b"))
  f <- case_flags("A_B", "A-B", "C_D", "C-D", "E", "e", "F", "f")
  expect_identical(f$value, c(4, 4))
  expect_identical(f$id, c("E / e; F / f", "A-B / A_B; C-D / C_D"))
  expect_identical(f$message, c(
    "Labels differing only in case are scored as separate relations: E vs e; F vs f.",
    "Labels differing only in punctuation or spacing are scored as separate relations: A-B vs A_B; C-D vs C_D."))
})

test_that("label variants matter less when none of their rows is scored", {
  d <- branch_data(rep(.3, 8), relation = rep(c("A_to_B", "A_to_B_sub"), c(6, 2)))
  variants <- function(d) branch_flags(qtp_check(branch_fit(d), checks = "comparability", B = 0), "labels_variants")
  f <- variants(d)
  expect_identical(f$word, "past cut-off")
  expect_identical(f$value, 1)
  expect_match(f$message, paste("subgroup or moderator variants of another label (2 rows, 2 scored),",
                                "e.g. A_to_B_sub (of A_to_B)."), fixed = TRUE)
  d$delta[7:8] <- NA
  f <- variants(d)
  expect_identical(f$word, "note")
  expect_match(f$message, "(2 rows, 0 scored)", fixed = TRUE)
})

# ------------------------------------------------------------- influence

test_that("influence checks need two rows with a value", {
  chk <- qtp_check(branch_fit(branch_data(.3)), checks = "influence", B = 0)
  expect_null(chk$influence)
  expect_null(chk$influence_units)
  expect_true(all(chk$flags$severity == "skipped"))
  f <- branch_flags(chk, "influence_row")
  expect_identical(f$message[3], "z: fewer than two rows with a value.")
  expect_identical(branch_flags(chk, "skill_log_tails")$message, "No rows with skill_log.")
  # The second of two rows is the only one with a reference forecast
  chk <- qtp_check(branch_fit(branch_data(c(.30, .35))), checks = "influence", B = 0)
  f <- branch_flags(chk, "influence_row")
  expect_identical(f$message[1:2], c("skill_crps: fewer than two rows with a value.",
                                     "skill_log: fewer than two rows with a value."))
  expect_identical(branch_flags(chk, "skill_log_tails")$message, "Fewer than two rows with skill_log.")
  expect_identical(unique(chk$influence$score), "z")
})

test_that("with two sources, leaving one out gives the mean of the other", {
  # z = 2, 3, 1, 2 for source A and -1, 0 for B: means 2, -.5 and 7/6
  d <- branch_data(c(.40, .45, .35, .40, .25, .30), source_id = rep(c("A", "B"), c(4, 2)))
  chk <- qtp_check(branch_fit(d, tau = 0, reference = "none"), checks = "influence", B = 0)
  x <- chk$influence[chk$influence$score == "z" & chk$influence$unit_type == "source", ]
  expect_equal(c(x$mean, x$median, x$min_without, x$max_without), c(7 / 6, 1.5, -.5, 2))
  # The CR2 SE of a mean of two clusters is sqrt(p_A p_B) |mean_A - mean_B|
  expect_equal(x$se_cr2, sqrt(4 / 6 * 2 / 6) * 2.5)
  # One source left has no cluster-robust SE, so the larger shift decides
  expect_identical(x$top_unit, "A")
  expect_equal(x$top_shift, -.5 - 7 / 6)
  expect_true(is.na(x$top_se_without) && is.na(x$top_shift_se))
  expect_identical(c(x$n_sign_flip, x$n_over_1se), c(1L, 0L))
  expect_identical(x$sign_flip_units, "A")
  u <- chk$influence_units[chk$influence_units$score == "z" & chk$influence_units$unit_type == "source", ]
  expect_identical(u$n_unit, c(4L, 2L))
  expect_equal(u$shift, c(-.5, 2) - 7 / 6)
  expect_true(all(is.na(u$se_without)))
  # The sign flips without A, with |m| / SE = (7/6) / 1.1785 = .99: below 1, so
  # nothing can be judged; past the cut-off when that is lower
  expect_equal(x$max_flip_strength, (7 / 6) / x$se_cr2)
  f <- branch_flags(chk, "influence_source")
  expect_identical(f$word[3], "skipped")
  expect_identical(f$message[3], paste(
    "z: the influence of one source was not judged: without it, the rows left come from one source, so the shift",
    "has no SE (mean 1.1667; range over sources -0.5000 to 2.0000; the sign flips without A)."))
  chk <- qtp_check(branch_fit(d, tau = 0, reference = "none"), checks = "influence", B = 0,
                   thresholds = list(flip_warning = .9))
  f <- branch_flags(chk, "influence_source")
  expect_identical(f$word[3], "past cut-off")
  expect_identical(f$statistic[3], "flip_strength_z")
  expect_equal(f$value[3], x$max_flip_strength)
  expect_identical(f$message[3], paste(
    "z: the mean (1.1667, SE 1.1785) changes its sign without A (range over sources -0.5000 to 2.0000). Without it,",
    "the rows left come from one source, so the shift has no SE."))
})

test_that("a unit whose shift has no SE is named", {
  # z = 4, 3, 5, 3.6 and 4.4 for source A and -6 for B: without the row of B,
  # which moves the mean most, only A is left
  d <- branch_data(c(.50, .45, .55, .48, .52, 0), source_id = rep(c("A", "B"), c(5, 1)))
  chk <- qtp_check(branch_fit(d, tau = 0, reference = "none"), checks = "influence", B = 0)
  f <- branch_flags(chk, "influence_row")
  expect_identical(f$word[3], "note")
  expect_identical(f$id[3], "A x (2003)")
  expect_match(f$message[3], paste("range over rows 1.8000 to 4.0000); not judged in SE units, because the rows left come",
                                   "from one source: B x (2006) (mean without it 4.0000)."), fixed = TRUE)
  # One source: no shift of a row has an SE
  chk <- qtp_check(branch_fit(d[1:5, ], tau = 0, reference = "none"), checks = "influence", B = 0)
  expect_identical(branch_flags(chk, "influence_row")$word[3], "skipped")
  # Equal values: the mean does not move, and its SE is 0
  chk <- qtp_check(branch_fit(branch_data(rep(.3, 4)), reference = "none"), checks = "influence", B = 0)
  expect_identical(chk$influence$top_shift_se[1:2], c(0, 0))
  expect_identical(branch_flags(chk, "influence_row")$word[3], "ok")
  expect_false(any(grepl("NA SE|NaN", chk$flags$message)))
})

# ------------------------------------------------------------- HQ/TQ

test_that("HQ decisions under the auxiliary tau use each relation's own tau when tau was supplied", {
  # LR = .3 (y - .15) / v with v = .01: -1.5, 4.5, 10.5 and 1.5 against the
  # limits +-2.94, so two rows corroborate. The estimates' variance is .0292,
  # the total variance under the relation's tau (equal SEs): the second LR
  # falls to 1.54 and the third to 3.6.
  fit <- branch_fit(branch_data(c(.1, .3, .5, .2), se = .1), tau = 0, reference = "none")
  chk <- qtp_check(fit, checks = "hq", B = 0)
  h <- chk$hq
  expect_identical(c(h$witte_corroborate, h$witte_disconfirm, h$witte_dead), c(2L, 0L, 2L))
  expect_identical(c(h$fit_tau_corroborate, h$fit_tau_changed), c(2L, 0L))
  expect_identical(c(h$aux_tau_corroborate, h$aux_tau_dead, h$aux_tau_changed), c(1L, 3L, 1L))
  f <- branch_flags(chk, "hq_tau_decisions")
  expect_identical(f$word, "ok")
  expect_identical(f$message, paste(
    "HQ assumes no heterogeneity. With the fit's tau in both hypotheses, 0 of 4 decisions change (2 / 0 / 2",
    "corroborate / disconfirm / dead zone; with PM tau 1 change). 1 rows corroborate although |z| > 1.96."))
})

test_that("HQ shares are skipped when no row corroborates or disconfirms", {
  # Imprecise rows in the dead zone, and a commitment of 0
  for (d in list(branch_data(c(.05, .22, .18, .12, .09), se = .2), branch_data(c(.05, .22, .18, .12, .09), delta = 0))) {
    fit <- branch_fit(d)
    expect_true(all(fit$rows$hq_signed == 0))
    chk <- qtp_check(fit, B = 0)
    expect_true(is.na(chk$se_rounding$hq_share))
    expect_true(is.na(chk$hq$top5_share) && is.na(chk$hq$top5_abs_share))
    f <- branch_flags(chk, c("hq_concentration", "hq_se_rounding"))
    expect_identical(f$word, c("skipped", "skipped"))
    expect_identical(f$message, c(
      "HQ is 0 in every scored row (no row corroborates or disconfirms), so there is no TQ to hold.",
      "HQ is 0 in every scored row, so no row holds a share of it."))
    expect_match(branch_detail(chk), "HQ is 0 in every scored row", fixed = TRUE)
  }
})

test_that("HQ shares use absolute values, so that signs do not cancel", {
  # With one SE, HQ is proportional to delta (y - delta / 2): estimates .3 and
  # 0 give values of equal size and opposite sign. The SE of the first row
  # may be off by half, and its HQ is 1 / se^2 like that of the others.
  se <- c(.02 / 3.92, rep(.0212, 3))
  chk <- qtp_check(branch_fit(branch_data(c(0, .3, .3, .3), se = se), reference = "none"),
                   checks = c("integrity", "hq"), B = 0)
  share <- (1 / se[1]^2) / sum(1 / se^2)
  expect_equal(chk$se_rounding$hq_share, share)
  expect_equal(branch_flags(chk, "hq_se_rounding")$value, share)

  # Six rows on each side: the signed sum is 0, the 5 largest of 12 hold 5/12
  run <- function(estimate, ...)
    qtp_check(branch_fit(branch_data(estimate, ...), reference = "none"), checks = "hq", B = 0)
  chk <- run(rep(c(.3, 0), each = 6))
  expect_equal(chk$hq$tq_signed, 0)
  expect_equal(c(chk$hq$top5_abs_share, chk$hq$hq_unscaled_top5_abs_share), c(5, 5) / 12)
  f <- branch_flags(chk, c("hq_concentration", "hq_se_rounding"))
  expect_identical(f$word, c("ok", "ok"))
  expect_equal(f$value, c(5 / 12, 0))
  expect_identical(f$message[1], paste(
    "The 5 largest of the 12 rows with an HQ other than 0 hold 41.7% of variance-scaled TQ and 41.7% of unscaled HQ",
    "(absolute values; 5 equal rows would hold 41.7%). Signed TQ is 0.00."))
  # Five disconfirming rows with an SE of a fifth hold 125 of 132 parts of
  # HQ. Their share of the signed sum is negative, which used to pass.
  chk <- run(rep(c(0, .3), c(5, 7)), se = rep(c(.01, .05), c(5, 7)))
  expect_lt(chk$hq$hq_unscaled_top5_share, 0)
  f <- branch_flags(chk, "hq_concentration")
  expect_identical(f$word, "past cut-off")
  expect_equal(f$value, 125 / 132)
})

test_that("hq_concentration is not read when any few rows would pass its cut-offs", {
  # n equal rows: the 5 largest hold 5/n
  word <- function(n, ...) {
    fit <- branch_fit(branch_data(rep(.3, n), year = 2001, ...), reference = "none")
    f <- branch_flags(qtp_check(fit, checks = "hq", B = 0), "hq_concentration")
    # A cut-off that is not applied is not stated either
    expect_identical(f$threshold, if (n <= 10) NA_character_ else if (n <= 20) "<= 0.5" else "<= 0.25 ok, <= 0.5 note")
    stats::setNames(f$word, if (f$severity == "skipped") "" else sprintf("%.3f", f$value))
  }
  expect_identical(unname(word(4)), "skipped")
  expect_identical(unname(word(10)), "skipped")
  expect_identical(word(11), c("0.455" = "ok"))
  expect_identical(word(21), c("0.238" = "ok"))
  # Unequal rows: with 20 rows any data pass .25, with 21 that says something
  expect_identical(unname(word(20, se = rep(c(.04, .05), c(5, 15)))), "ok")
  expect_identical(unname(word(21, se = rep(c(.04, .05), c(5, 16)))), "note")
  expect_identical(unname(word(11, se = rep(c(.02, .05), c(5, 6)))), "past cut-off")
  message <- function(n, ...) {
    fit <- branch_fit(branch_data(rep(.3, n)), reference = "none")
    branch_flags(qtp_check(fit, checks = "hq", B = 0, ...), "hq_concentration")$message
  }
  few <- paste("Only %d scored row(s) have an HQ other than 0. The 5 largest of so few rows hold %s of TQ whatever their",
               "values, so concentration was not checked%s.")
  expect_identical(message(4), sprintf(few, 4L, "all", " (it takes at least 11 such rows)"))
  expect_identical(message(9), sprintf(few, 9L, "at least 5/9", " (it takes at least 11 such rows)"))
  # A cut-off of 0 is passed by any number of rows
  expect_identical(message(12, thresholds = list(hq_top5_warning = 0)), sprintf(few, 12L, "at least 5/12", ""))
})

test_that("a fit without the columns of its commitments is refused", {
  fit <- branch_fit(branch_data(c(.30, .28, .35, .25), delta_se = c(0, 0, 0, NA)), tau = .05)
  for (col in c("anchor_type", "anchor_id")) {
    bad <- fit
    bad$rows[[col]] <- NULL
    expect_identical(branch_error(qtp_check(bad, B = 0)),
                     sprintf("fit$rows lacks column(s) %s; refit the model", col))
  }
})

test_that("a fit without HQ/TQ columns is checked without them", {
  fit <- branch_fit(branch_data(c(.30, .28, .35, .25), se = .02 / 3.92))
  fit$rows[c("log_lr", "signed_scaled", "hq_signed")] <- NULL
  chk <- qtp_check(fit, checks = c("integrity", "hq"), B = 0)
  expect_null(chk$hq)
  f <- chk$flags[chk$flags$assumption == "hq", ]
  expect_identical(f$check, "hq")
  expect_identical(as.character(f$severity), "skipped")
  expect_identical(f$message, "No evidence-against-zero (HQ/TQ) scores in this fit.")
  expect_true(is.na(chk$se_rounding$hq_share))
  f <- branch_flags(chk, "se_rounding")
  expect_identical(f$word, "note")
  expect_match(f$message, "4 of them \\(4 scored\\) could be off by 25% or more\\.$")
})

# ------------------------------------------------------------- review fits

test_that("a review fit without its optional columns and tables gives the same findings", {
  # Two samples share paper P5; two reviews, so that each sample has two rows
  s <- branch_samples(c(.30, .28, .35, .25, .33, .22, .31, .27), paper_id = paste0("P", c(1:5, 5:7)),
                      pooled_in = c("R1;R2", "R1", "R2", rep("", 5)))
  fit <- branch_review_fit(s, branch_reviews(c("R1", "R2"), c(.30, .34)))
  full <- qtp_check(fit, B = 0)
  expect_identical(full$dependence$clusters[1], 4L)
  old <- fit
  old$rows[c("paper_id", "ref_status", "anchor_type")] <- NULL
  old["samples"] <- list(NULL)
  old["sheet"] <- list(NULL)
  expect_equal(qtp_check(old, B = 0), full)
  # Without papers in the samples table each sample is its own paper there
  old <- fit
  old$samples$paper_id <- NULL
  chk <- qtp_check(old, B = 0)
  expect_identical(chk$sign$source_id, s$sample_id)
  expect_identical(full$sign$source_id, s$paper_id)
  expect_identical(chk$tau[names(chk$tau) != "loo_row"], full$tau[names(full$tau) != "loo_row"])

  old <- fit
  old$reviews$discrepancy_se_units <- NULL
  f <- branch_flags(qtp_check(old, checks = "comparability", B = 0), "published_vs_recomputed")
  expect_identical(f$word, "skipped")
  expect_identical(f$message, "fit$reviews has no discrepancy_se_units column.")
})

test_that("published_vs_recomputed says which reviews were not compared", {
  est <- c(.30, .28, .35, .25, .33)
  pub <- function(s, ...) branch_flags(qtp_check(branch_review_fit(s, ...), checks = "comparability", B = 0),
                                       "published_vs_recomputed")
  f <- pub(branch_samples(est), branch_reviews("R1", .9), membership = FALSE)
  expect_identical(f$word, "skipped")
  expect_match(f$message, "^No published estimate was compared with the pool of its members")
  s <- branch_samples(est, pooled_in = c("R1", "R1", "R1", "", ""))
  f <- pub(s, branch_reviews(c("R1", "R2"), c(.31, .9)))
  expect_identical(f$word, "ok")
  expect_identical(f$message, paste(
    "1 of 2 published estimates agree with the pool of their members in the data within 2 published SEs; the others",
    "have no members in the data, or no published estimate or SE, and were not compared: R2 x."))
  expect_identical(pub(s, branch_reviews("R1", .31))$message, paste(
    "Every published estimate agrees with the pool of its members in the data within 2 published SEs."))
})

test_that("reviews and relations whose joined names are equal stay apart", {
  expect_identical(chk_labels(c("A", "A b", "A", "R1"), c("b c", "c", "b c", "x")),
                   c("'A' 'b c'", "'A b' 'c'", "'A' 'b c'", "R1 x"))
  est <- c(.30, .28, .35, .25, .33)
  s <- rbind(branch_samples(est, relation = "b c"), branch_samples(est + .1, relation = "c"))
  rv <- branch_reviews(c("A", "A b"))
  rv$relation <- c("b c", "c")
  chk <- qtp_check(branch_review_fit(s, rv, membership = FALSE), checks = "calibration", B = 0)
  expect_identical(chk$settings$relations, 2L)
  expect_identical(chk$coverage$n[chk$coverage$forecaster == "commitment"], c(2L, 2L))
})

test_that("a samples sheet without papers or row numbers is labeled by sample and position", {
  s <- branch_samples(c(.30, .28, .35, .25, .33), paper_id = paste0("P", 1:5))
  s$ci_lower <- s$estimate - .098
  s$ci_upper <- s$estimate + .098
  s[4, c("ci_lower", "ci_upper")] <- c(.6, .8)
  fit <- branch_review_fit(s, branch_reviews("R1"), membership = FALSE)
  outside <- function(fit) {
    f <- branch_flags(qtp_check(fit, checks = "integrity", B = 0), "ci_consistency")
    f$message[f$statistic %in% "estimate"]
  }
  expect_identical(outside(fit), paste("P4 x (samples row 4): estimate 0.250 lies outside its own interval",
                                       "[0.600, 0.800]; columns may be shifted."))
  fit$sheet[c("paper_id", "sheet_row")] <- NULL
  expect_identical(outside(fit), paste("s04 x (samples row 4): estimate 0.250 lies outside its own interval",
                                       "[0.600, 0.800]; columns may be shifted."))
})

test_that("tau_k_small says that its limit was not tested for reviews", {
  fit <- branch_review_fit(branch_samples(c(.30, .28, .35, .25, .33)), branch_reviews("R1"), membership = FALSE)
  chk <- qtp_check(fit, checks = "heterogeneity", B = 0)
  f <- branch_flags(chk, "tau_k_small")
  expect_identical(f$statistic, "relations_k3")
  expect_match(f$message, "^1 relation\\(s\\) \\(2 scored rows\\) estimate tau from 3-9 estimates")
  expect_match(f$message, "(see \"Relations with few rows\" in ?qtp; not tested for reviews).", fixed = TRUE)
})

test_that("ref_coverage_wide of a review names the tau findings of its relation", {
  # One very precise outlier inflates DL tau, so 10 of the 11 later samples lie
  # inside the reference's 50% interval: p = (11 + 1) / 2^11 = .0059
  est <- c(rep(c(.30, .31, .29), 4), .30, .75)
  s <- branch_samples(est, se = c(rep(.05, 13), .005))
  # The space in the review's ID is not the end of the ID
  fit <- branch_review_fit(s, branch_reviews("Li 2003"), membership = FALSE)
  chk <- qtp_check(fit, checks = "calibration", B = 0)
  cv <- chk$coverage[chk$coverage$forecaster == "reference", ]
  expect_equal(c(cv$n, cv$cov50, cv$p_wide50), c(11, 10 / 11, 12 / 2^11))
  f <- branch_flags(chk, "ref_coverage_wide")
  expect_identical(f$word, "warning")
  expect_identical(f$id, "Li 2003 x")
  expect_identical(f$message, paste(
    "Li 2003 x: reference intervals too wide (n 11; 50% coverage 0.91, 95% coverage 1.00; p 0.006, Holm-adjusted over 1",
    "tested review x relation group 0.006; tau there is flagged: DL tau lies outside its CI, one estimate moves tau)."))
})

# ------------------------------------------------------------- printed view

test_that("the detailed view collapses the same finding in more than three relations or reviews", {
  # Members .30, .28 and .35 (equal SEs) pool to .31; the published SE is .03
  s <- branch_samples(c(.30, .28, .35, .25, .33, .22), pooled_in = rep(c("R1;R2;R3;R4", ""), each = 3))
  fit <- branch_review_fit(s, branch_reviews(paste0("R", 1:4), c(.61, .52, .70, .55)))
  det <- branch_detail(qtp_check(fit, checks = "comparability", B = 0))
  expect_match(det, paste("[NOTE] Published estimate differs from its members in 4 groups (untested cut-off):",
                          "R1 x (discrepancy_se_units 10.00), R2 x (discrepancy_se_units 7.00),",
                          "R3 x (discrepancy_se_units 13.00), R4 x (discrepancy_se_units 8.00)."), fixed = TRUE)
  # A finding of a tested check carries no such remark
  d <- branch_data(rep(c(.30, .28, .35), 4), source_id = rep(c("F", "A", "B"), 4), year = rep(2001:2003, 4),
                   relation = rep(paste0("r", 1:4), each = 3), anchor_type = "historical", anchor_id = "F",
                   anchor_year = 2001, effect_type = rep(c("corrected", "observed", "observed"), 4))
  det <- branch_detail(qtp_check(branch_fit(d), checks = "comparability", B = 0))
  expect_match(det, paste("[FAIL] Effect types differ in 4 relations: r1 (mismatch 1.00), r2 (mismatch 1.00),",
                          "r3 (mismatch 1.00), r4 (mismatch 1.00)."), fixed = TRUE)
  # Three are listed one by one
  det <- branch_detail(qtp_check(branch_fit(d[d$relation != "r4", ]), checks = "comparability", B = 0))
  expect_false(grepl("Effect types differ", det, fixed = TRUE))
  expect_match(det, "[FAIL] r3: the commitment is a corrected effect but the scored rows are observed.", fixed = TRUE)
})

test_that("a result whose findings were all filtered out still has a summary", {
  chk <- qtp_check(branch_fit(branch_data(c(.30, .28, .35))), checks = "comparability", B = 0)
  s <- summary(chk)
  chk$flags <- chk$flags[chk$flags$severity == "serious", ]
  expect_identical(summary(chk), s[0, ])
  out <- utils::capture.output(print(chk, width = 200))
  expect_true("0 checks: 0 FAIL, 0 WARN, 0 NOTE, 0 PASS, 0 N/A (0 findings in x$flags)" %in% out)
  expect_match(branch_detail(chk), "0 checks: 0 FAIL", fixed = TRUE)
})

test_that("a refit of fit$reviews still knows which flags were blank", {
  s <- branch_samples(c(.30, .28, .35, .25, .33), effect_type = "corrected")
  rv <- branch_reviews(c("R1", "R2"), corrected = c(NA, FALSE))
  fit <- branch_review_fit(s, rv, membership = FALSE)
  words <- function(fit) {
    f <- branch_flags(qtp_check(fit, checks = "comparability", B = 0), "effect_type")
    f$word[order(f$word)]
  }
  expect_identical(words(fit), c("note", "serious"))
  expect_identical(words(branch_review_fit(s, fit$reviews, membership = FALSE)), c("note", "serious"))
  # An entry made in fit$reviews counts as stated
  edited <- fit$reviews
  edited$corrected <- TRUE
  expect_identical(words(branch_review_fit(s, edited, membership = FALSE)), "ok")
})

test_that("tau_dl_outside_ci does not depend on the units of the effects", {
  ev <- data.frame(relation = "r", source_id = letters[1:12], year = 2001:2012,
                   estimate = c(.33, .3, .26, .61, .23, .53, .31, .18, .05, .49, .5, .24),
                   se = c(.009, .018, .074, .133, .018, .115, .01, .131, .087, .142, .107, .101))
  for (u in c(1, 1e-9, 1e-11, 1e-15, 1e6)) {
    x <- transform(ev, estimate = estimate * u, se = se * u)
    expect_true(check_tau_table(x, x, .95, "DL")$dl_outside_ci, label = paste("in units of", u))
  }
})

test_that("the default CI columns may be given as a named vector", {
  fit <- branch_fit(branch_data(c(.1, .3, .5), se = .1, delta = .3))
  expect_s3_class(qtp_check(fit, ci = c(l = "ci_lower", u = "ci_upper"), checks = "integrity", B = 0), "qtp_check")
  expect_error(qtp_check(fit, ci = c(l = "low", u = "high"), checks = "integrity", B = 0), "CI column(s) not found: low, high", fixed = TRUE)
})

test_that("a sign that flips when only one source is left is a finding without an SE", {
  # Two sources; the mean z changes its sign without A, and by relation when
  # each relation has one source.
  d <- branch_data(c(.52, .50, .54, .20, .22, .18), source_id = rep(c("A", "B"), each = 3), year = rep(2001:2003, 2))
  flips <- function(d) {
    f <- branch_flags(qtp_check(branch_fit(d, tau = 0), checks = "influence", B = 0, thresholds = list(flip_warning = .1)),
                      c("influence_source", "influence_relation"))
    f[f$statistic %in% "flip_strength_z", ]
  }
  one <- flips(d)
  expect_identical(one$check, "influence_source")
  expect_identical(one$word, "past cut-off")
  d$relation <- rep(c("x", "y"), each = 3)
  two <- flips(d)
  expect_identical(two$check, c("influence_source", "influence_relation"))
  expect_identical(two$word, c("past cut-off", "note"))
  expect_match(two$message, "the rows left come from one source, so the shift has no SE", fixed = TRUE)
})

test_that("a supplied tau is tested against the spread of the estimates", {
  # Equal SEs: Q = sum of squares / (se^2 + tau^2), so the limits are exact
  y <- c(.10, .20, .30, .40, .50, .15, .25, .36, .30)
  d <- branch_data(y, se = .05, source_id = LETTERS[1:9], relation = rep(c("x", "y"), c(5, 4)),
                   year = c(2001:2005, 2001:2004))
  ss <- c(x = .1, y = sum((y[6:9] - mean(y[6:9]))^2))
  tested <- function(tau, ...) qtp_check(branch_fit(d, tau = tau), checks = "heterogeneity", B = 0, ...)
  chk <- tested(.1)
  f <- branch_flags(chk, "tau_supplied")
  q <- sum(ss) / .0125
  expect_equal(f$value, 2 * stats::pchisq(q, 7, lower.tail = FALSE), tolerance = 1e-12)
  expect_identical(f$word, "ok")
  expect_equal(chk$tau$Q_supplied, unname(ss) / .0125, tolerance = 1e-12)
  expect_equal(chk$tau$p_supplied, 2 * c(stats::pchisq(8, 4, lower.tail = FALSE), stats::pchisq(ss[["y"]] / .0125, 3)),
               tolerance = 1e-12)
  limits <- sprintf("%.3f", sqrt(pmax(0, sum(ss) / stats::qchisq(c(.975, .025), 7) - .0025)))
  expect_match(f$message, sprintf("The supplied tau (0.100) fits the estimates: they spread about as much as it says (Q = %.1f, df = 7, p = %.3f). One tau for all relations fits if it lies in [%s, %s] (95%% interval).",
                                  q, f$value, limits[1L], limits[2L]), fixed = TRUE)
  # The interval and the p-value agree at another level too
  wide <- branch_flags(tested(.1, level = .5), "tau_supplied")
  expect_identical(wide$threshold, "p >= 0.5")
  # Both directions are at most a note, without an untested cut-off
  large <- branch_flags(tested(.5), "tau_supplied")
  expect_identical(large$word, "note")
  expect_match(large$message, "does not fit the estimates: they spread less than it says", fixed = TRUE)
  small <- branch_flags(tested(0), "tau_supplied")
  expect_identical(small$word, "note")
  expect_match(small$message, "does not fit the estimates: they spread more than it says", fixed = TRUE)
})

test_that("a supplied tau for each relation is tested with its own value", {
  y <- c(.10, .20, .30, .40, .50, .29, .30, .31, .30)
  d <- branch_data(y, se = .05, source_id = LETTERS[1:9], relation = rep(c("x", "y"), c(5, 4)),
                   year = c(2001:2005, 2001:2004))
  tested <- function(tau) qtp_check(branch_fit(d, tau = tau), checks = "heterogeneity", B = 0)
  chk <- tested(c(y = 0, x = .15))
  q <- c(.1 / .025, .0002 / .0025)
  expect_equal(chk$tau$Q_supplied, q, tolerance = 1e-12)
  f <- branch_flags(chk, "tau_supplied")
  expect_equal(f$value, 2 * stats::pchisq(sum(q), 7), tolerance = 1e-12)
  expect_match(f$message, "The supplied values of tau (0.000 to 0.150) fit the estimates: they spread about as much as they say", fixed = TRUE)
  expect_match(f$message, "x$tau has the test of each relation (p_supplied).", fixed = TRUE)
  f <- branch_flags(tested(c(x = .6, y = .4)), "tau_supplied")
  expect_identical(f$word, "note")
  expect_match(f$message, "(0.400 to 0.600) do not fit the estimates: they spread less than they say", fixed = TRUE)
})

test_that("a supplied tau: no value fits, nothing to test, and an estimated tau", {
  d <- branch_data(c(.30, .30, .30, .30, .30, .30, .30, .301), se = .1)
  f <- branch_flags(qtp_check(branch_fit(d, tau = 0), checks = "heterogeneity", B = 0), "tau_supplied")
  expect_identical(f$word, "note")
  expect_match(f$message, "No tau fits: even with a tau of 0 they would spread less than their SEs say.", fixed = TRUE)
  one <- branch_data(c(.30, .35), relation = c("x", "y"))
  f <- branch_flags(qtp_check(branch_fit(one, tau = .1), checks = "heterogeneity", B = 0), "tau_supplied")
  expect_identical(f$word, "skipped")
  expect_match(f$message, "cannot be tested", fixed = TRUE)
  chk <- qtp_check(branch_fit(d), checks = "heterogeneity", B = 0)
  expect_match(branch_flags(chk, "tau_supplied")$message, "no supplied tau to test", fixed = TRUE)
  expect_false("Q_supplied" %in% names(chk$tau))
})

test_that("pet says how often chance gives a finding", {
  set.seed(5)
  d <- branch_data(stats::rnorm(20, .3, .1), se = rep(seq(.05, .15, length.out = 10), 2),
                   source_id = paste0("S", 1:20), relation = rep(c("x", "y"), each = 10), year = rep(2001:2010, 2))
  say <- function(d) branch_flags(qtp_check(branch_fit(d), checks = "comparability", B = 0), "pet")$message
  expect_match(say(d), "Chance alone gives one or more in about 10% of programs with 2 such relation(s).", fixed = TRUE)
  expect_match(say(d[1:10, ]), "Chance alone gives one or more in about 5% of programs with 1 such relation(s).", fixed = TRUE)
})

test_that("pet warns when the estimates are raw correlations", {
  # Their SE depends on the estimate (studies/reference-forms)
  set.seed(5)
  d <- branch_data(stats::rnorm(20, .3, .1), se = rep(seq(.05, .15, length.out = 10), 2),
                   source_id = paste0("S", 1:20), relation = rep(c("x", "y"), each = 10), year = rep(2001:2010, 2))
  pet <- function(...) branch_flags(qtp_check(branch_fit(transform(d, ...)), checks = "comparability", B = 0), "pet")
  why <- ", whose SE depends on the correlation itself: that alone can give a finding or hide one, so use Fisher z here (see ?qtp_fisher_z)."
  r <- pet(metric = "r")
  expect_match(r$message, paste0("The estimates are raw correlations", why), fixed = TRUE)
  # Without a metric column the scale is a guess, and the message says so
  guess <- pet()
  expect_match(guess$message, paste0("The estimates are read as raw correlations (every estimate and commitment lies in (-1, 1))", why), fixed = TRUE)
  for (metric in c("Fisher z", "g", "d")) {
    other <- pet(metric = metric)
    expect_no_match(other$message, "raw correlations", fixed = TRUE)
    # Text only: the value and the status do not depend on the scale
    expect_identical(other[c("word", "value")], r[c("word", "value")])
  }
  expect_no_match(pet(delta = 1.3)$message, "raw correlations", fixed = TRUE)
  # Also when the check finds a slope
  d$estimate <- d$estimate + 3 * d$se
  found <- pet(metric = "r")
  expect_identical(found$word, "note")
  expect_match(found$message, why, fixed = TRUE)
})

test_that("commitment_off is the t test of one mean per source", {
  # Source A gives three estimates; the others one each
  y <- c(.20, .26, .14, .10, .24, .31, .18, .05)
  d <- branch_data(y, source_id = c("A", "A", "A", "B", "C", "D", "E", "F"), year = c(2001, 2001, 2001, 2002:2006),
                   se = c(.05, .1, .2, .05, .02, .1, .1, .05))
  chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  m <- c(mean(y[1:3]), y[4:8])
  t <- stats::t.test(m, mu = .3)
  fd <- chk$founder
  expect_identical(fd$sources, 6L)
  expect_equal(fd$source_mean, mean(m), tolerance = 1e-12)
  expect_equal(c(fd$source_lo, fd$source_hi), as.vector(t$conf.int), tolerance = 1e-12)
  expect_equal(fd$p_off, t$p.value, tolerance = 1e-12)
  f <- branch_flags(chk, "commitment_off")
  expect_identical(f$word, "note")
  expect_equal(f$value, t$p.value, tolerance = 1e-12)
  expect_match(f$message, sprintf("rejects 1 of 1 commitment(s) (t test of one mean per source): x: commitment 0.300 (from external), mean %.3f [%.3f, %.3f] from 6 sources, p = %.3f.",
                                  mean(m), t$conf.int[1L], t$conf.int[2L], t$p.value), fixed = TRUE)
  # level sets the interval, not the cut-off
  wide <- qtp_check(branch_fit(d), checks = "comparability", B = 0, level = .99)
  expect_equal(c(wide$founder$source_lo, wide$founder$source_hi),
               as.vector(stats::t.test(m, conf.level = .99)$conf.int), tolerance = 1e-12)
  expect_identical(branch_flags(wide, "commitment_off")$word, "note")
  # A stated SD enters the SE of the difference, with the same df
  s <- branch_fit(transform(d, delta_se = .08))
  p <- 2 * stats::pt(-abs(mean(m) - .3) / sqrt(.08^2 + stats::var(m) / 6), 5)
  chk <- qtp_check(s, checks = "comparability", B = 0)
  expect_equal(chk$founder$p_off, p, tolerance = 1e-12)
  expect_identical(branch_flags(chk, "commitment_off")$word, "ok")
  expect_match(branch_flags(chk, "commitment_off")$message, "rejects none of 1 commitment(s)", fixed = TRUE)
})

test_that("commitment_off corrects for the number of commitments and names those that fail", {
  one <- c(.30, .36, .24, .33, .27, .31)
  shift <- c(a = 0, b = -.2, c = -.052, d = -.15, e = -.18)
  d <- do.call(rbind, lapply(names(shift), function(r)
    branch_data(one + shift[[r]], relation = r, source_id = paste0(r, 1:6))))
  chk <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  p <- vapply(shift, function(x) stats::t.test(one + x, mu = .3)$p.value, 0)
  h <- stats::p.adjust(p, "holm")
  expect_lt(p[["c"]], .05)
  expect_gt(h[["c"]], .05)
  f <- branch_flags(chk, "commitment_off")
  expect_equal(f$value, min(h), tolerance = 1e-12)
  expect_match(f$message, "rejects 3 of 5 commitment\\(s\\) \\(t test of one mean per source, p corrected for 5 commitments\\): b: .*, e: .*, d: ")
  expect_false(grepl("c: commitment", f$message, fixed = TRUE))
})

test_that("commitment_off leaves the p-value blank where it has nothing to test", {
  off <- function(d, ...) {
    chk <- qtp_check(branch_fit(d, ...), checks = "comparability", B = 0)
    list(table = chk$founder[c("sources", "source_lo", "p_off")], flag = branch_flags(chk, "commitment_off"))
  }
  # Four estimates from two sources: no interval either
  two <- off(branch_data(c(.1, .2, .1, .2), source_id = c("A", "A", "B", "B"), year = rep(2001:2002, each = 2)))
  expect_identical(two$table$sources, 2L)
  expect_true(is.na(two$table$source_lo) && is.na(two$table$p_off))
  expect_identical(two$flag$word, "skipped")
  # Source means without any spread
  same <- off(branch_data(c(.2, .2, .2, .2)))
  expect_true(is.na(same$table$source_lo) && is.na(same$table$p_off))
  # A commitment copied from the first estimate: an interval, but no p-value
  d <- branch_data(c(.30, .10, .15, .20, .12))
  first <- qtp_check(suppressWarnings(qtp(d[setdiff(names(d), c("delta", "delta_se", "anchor_type", "anchor_id", "anchor_year"))],
                                          commitment = "earliest")), checks = "comparability", B = 0)
  expect_identical(first$founder$sources, 4L)
  expect_false(is.na(first$founder$source_lo))
  expect_true(is.na(first$founder$p_off))
  expect_match(branch_flags(first, "commitment_off")$message, "not itself an estimate from the data", fixed = TRUE)
})

test_that("commitment_off averages the samples of a paper in a review fit", {
  s <- branch_samples(c(.30, .32, .28, .10, .14, .22, .18, .05), paper_id = c("a", "b", "c", "d", "d", "e", "f", "g"),
                      year = c(2001, 2002, 2003, 2005, 2005, 2006, 2007, 2008))
  fit <- branch_review_fit(s, branch_reviews("R1"), membership = FALSE)
  chk <- qtp_check(fit, checks = "comparability", B = 0)
  m <- c(.12, .22, .18, .05)
  expect_identical(chk$founder$sources, 4L)
  expect_equal(chk$founder$source_mean, mean(m), tolerance = 1e-12)
  # The SD of the review is the one it was scored with, not its stated SE
  u <- unique(fit$rows$commitment_sd[fit$rows$included])
  expect_gt(u, .03)
  expect_equal(chk$founder$commitment_sd, u, tolerance = 1e-12)
  expect_equal(chk$founder$p_off, 2 * stats::pt(-abs(mean(m) - .3) / sqrt(u^2 + stats::var(m) / 4), 3), tolerance = 1e-12)
  expect_match(branch_flags(chk, "commitment_off")$message, "one mean per paper", fixed = TRUE)
})

test_that("commitment_off tests a review with later samples only, whatever the holdout", {
  s <- branch_samples(c(.30, .32, .28, .10, .14, .22, .18, .05))
  tested <- function(holdout, rv = branch_reviews("R1"), d = s)
    qtp_check(branch_review_fit(d, rv, membership = FALSE, holdout = holdout), checks = "comparability", B = 0)
  new <- c("sources", "source_mean", "source_lo", "source_hi", "p_off", "p_holm")
  later <- tested("after_cutoff")
  expect_identical(later$founder$sources, 5L)
  all <- tested("none")
  expect_identical(all$founder$k_later, 8L)
  expect_equal(all$founder[new], later$founder[new], tolerance = 1e-12)
  expect_equal(tested("outside")$founder[new], later$founder[new], tolerance = 1e-12)
  # With a prequential tau the SD differs between samples: that of the later ones counts
  spread <- branch_samples(c(.05, .60, .28, .30, .31, .22, .25, .27), year = c(1998, 1999, 2000, 2005, 2006, 2007, 2008, 2009))
  running <- lapply(c("after_cutoff", "outside", "none"), function(holdout) {
    fit <- branch_review_fit(spread, branch_reviews("R1"), membership = FALSE, holdout = holdout, tau = "prequential")
    list(fit = fit, founder = qtp_check(fit, checks = "comparability", B = 0)$founder)
  })
  sds <- running[[3]]$fit$rows$commitment_sd
  expect_gt(max(sds), max(sds[running[[3]]$fit$rows$status %in% c("after_cutoff", "after_review")]))
  for (i in 2:3) expect_equal(running[[i]]$founder[c(new, "commitment_sd")], running[[1]]$founder[c(new, "commitment_sd")], tolerance = 1e-12)
  # No sample is later than this review
  old <- tested("none", transform(branch_reviews("R1"), year = 2009, cutoff_year = 2009))
  expect_identical(old$founder$sources, 0L)
  expect_true(all(is.na(old$founder[setdiff(new, "sources")])))
  expect_identical(branch_flags(old, "commitment_off")$word, "skipped")
})

test_that("commitment_off counts one value tested against the same estimates once", {
  d <- branch_data(c(.20, .14, .10, .24, .31, .18, .05, .16))
  one <- qtp_check(branch_fit(d), checks = "comparability", B = 0)
  twice <- rbind(d, transform(d, anchor_id = "external2"), transform(d, delta_se = NA))
  many <- qtp_check(branch_fit(twice), checks = "comparability", B = 0)
  expect_identical(nrow(many$founder), 3L)
  expect_equal(many$founder$p_holm, rep(one$founder$p_off, 3L), tolerance = 1e-12)
  expect_false(".test" %in% names(many$founder))
  f <- branch_flags(many, "commitment_off")
  expect_equal(f$value, one$founder$p_off, tolerance = 1e-12)
  expect_match(f$message, "of 1 commitment(s) (t test of one mean per source)", fixed = TRUE)
  # Two reviews with one value and the same later samples are one test, also
  # when holdout = "outside" scores other earlier samples for each
  s <- branch_samples(c(.30, .32, .28, .10, .14, .22, .18, .05))
  rv <- rbind(branch_reviews("R1"), branch_reviews("R2"))
  members <- data.frame(review_id = c("R1", "R1", "R1", "R2"), relation = "x", sample_id = c("s01", "s02", "s03", "s03"))
  for (holdout in c("after_cutoff", "outside", "none")) {
    both <- qtp_check(branch_review_fit(s, transform(rv, model = "other"), membership = members, holdout = holdout),
                      checks = "comparability", B = 0)$founder
    expect_equal(both$p_holm, both$p_off, tolerance = 1e-12)
  }
  # Another stated SD or another year is another commitment, and is named
  versions <- rbind(d, transform(d[5:8, ], anchor_year = 2004, delta_se = .02))
  chk <- qtp_check(branch_fit(versions), checks = "comparability", B = 0)
  expect_identical(chk$founder$sources, c(8L, 5L))
  expect_equal(chk$founder$p_holm, stats::p.adjust(chk$founder$p_off, "holm"), tolerance = 1e-12)
  expect_match(branch_flags(chk, "commitment_off")$message, "x: commitment 0.300 (delta_se 0.000, anchor_year 2000, from external), mean",
               fixed = TRUE)
})

test_that("the plot of the checks shows each commitment next to its later sources", {
  skip_if_not_installed("ggplot2")
  off <- branch_data(c(.10, .14, .12, .09, .11, .13))
  right <- transform(branch_data(c(.28, .33, .30, .26, .34, .31)), relation = "y")
  few <- transform(branch_data(c(.2, .3)), relation = "z")
  chk <- qtp_check(branch_fit(rbind(off, right, few)), checks = "comparability", B = 0)
  p <- plot(chk)
  # The relation with two later sources has no interval and is left out
  expect_identical(as.character(p$data$name), c("x (external)\n6 later sources", "y (external)\n6 later sources"))
  expect_identical(as.character(p$data$state), c("rejected", "not rejected"))
  bars <- ggplot2::layer_data(p, 1)
  expect_equal(bars$xmin, chk$founder$source_lo[1:2])
  expect_equal(bars$xmax, chk$founder$source_hi[1:2])
  expect_equal(ggplot2::layer_data(p, 2)$x, chk$founder$source_mean[1:2])
  expect_equal(ggplot2::layer_data(p, 4)$x, c(.3, .3))
  expect_match(p$labels$caption, "mean of the later sources with its 95% interval", fixed = TRUE)
  # Two versions of one commitment are told apart by year, equal ones by number
  two <- rbind(off, transform(off[3:6, ], anchor_year = 2002), transform(off, delta_se = .01))
  names <- as.character(plot(qtp_check(branch_fit(two), checks = "comparability", B = 0))$data$name)
  expect_identical(anyDuplicated(names), 0L)
  expect_setequal(sub("\n.*", "", names), c("x (external) 2000", "x (external) 2000 #2", "x (external) 2002"))
  # A copied commitment is drawn but not tested
  copied <- qtp_check(suppressWarnings(qtp(off[c("relation", "source_id", "year", "estimate", "se")], commitment = "earliest")),
                      checks = "comparability", B = 0)
  expect_identical(as.character(plot(copied)$data$state), "not tested (copied from an estimate)")
  # Reviews carry their own names and have papers
  s <- branch_samples(c(.30, .32, .28, .10, .14, .22, .18, .05))
  rv <- plot(qtp_check(branch_review_fit(s, branch_reviews("R1"), membership = FALSE), checks = "comparability", B = 0))
  expect_match(as.character(rv$data$name), "^R1 .*\n5 later papers$")
  expect_error(plot(qtp_check(branch_fit(few), checks = "comparability", B = 0)), "^The result has no commitment with later estimates")
  expect_error(plot(qtp_check(branch_fit(off), checks = "integrity", B = 0)), "The check group 'comparability' makes this table.", fixed = TRUE)
  bare <- plot.qtp_check
  environment(bare) <- list2env(list(requireNamespace = function(...) FALSE), parent = environment(bare))
  expect_error(bare(chk), "^Install ggplot2 to plot checks$")
})
