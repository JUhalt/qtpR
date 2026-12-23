# What the internal helpers return when there is nothing to work on. The
# exported functions stop or skip before most of these cases, so the helpers
# are called directly.

test_that("the helpers of qtp_check() return nothing for no rows", {
  none <- data.frame(relation = character(), source_id = character(), year = integer(),
                     estimate = numeric(), se = numeric())
  expect_identical(chk_ks(numeric()), c(D = NA_real_, p = NA_real_))
  expect_null(chk_coverage(c(NA_real_, NA_real_), c("x", "x"), "commitment"))
  expect_identical(check_duplicate_tables(none), list(pairs = NULL, links = NULL))
  expect_null(check_sign_table(none, NULL, 5L, 2))
  expect_null(check_tau_table(none, none, .95, "DL"))
  expect_null(check_trend_table(none, NULL, 10L, 10L))
  expect_null(check_effect_type_table(data.frame(relation = "x", effect_type = "observed", .scored = FALSE),
                                      "effect_type"))
})

test_that("the PIT of independent rows needs no shared SDs", {
  z <- stats::qnorm((1:20 - .5) / 20)
  alone <- chk_pit(z, seq_along(z), 0, NULL, "x")
  given <- chk_pit(z, seq_along(z), 0, NULL, "x", sd = rep(1, 20), shared_sd = rep(0, 20), shared = 1:20)
  expect_equal(alone, given)
})

test_that("a missing column counts as blank when commitments without an SE are sought", {
  d <- data.frame(included = TRUE, estimate = .3, se = .1, delta = .2)
  expect_identical(blank_commitment_se_rows(d), integer())
  expect_identical(blank_commitment_se_rows(cbind(d, anchor_tau_share = 0)), 1L)
  expect_identical(blank_commitment_se_rows(cbind(d, anchor_tau_share = 0, delta_se = .05)), integer())
})

test_that("a missing number of qtp_progress() prints as NA", {
  expect_identical(progress_num(NA_real_), "NA")
})

test_that("qtp_versions() needs two versions", {
  d <- data.frame(relation = c("x", "y"), source_id = c("a", "b"), year = 2001:2002, estimate = c(.2, .3), se = .1,
                  delta = .25, delta_se = 0, anchor_id = "external", theory = "A")
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .1))
  expect_error(qtp_versions(fit, by = "theory"), "found only 'A' with commitments in column 'theory'", fixed = TRUE)
})

test_that("the column names of samples must be given as text", {
  expect_error(build_samples(data.frame(relation = "x"), columns = c(relation = NA_character_)),
               "Specify one column name for each field")
})

test_that("a commitment from an unnamed source is called that", {
  d <- data.frame(relation = "x", source_id = letters[1:4], year = 2001:2004, estimate = c(.1, .3, .5, .2),
                  se = .1, delta = .8, delta_se = 0, anchor_id = "e")
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  fit$rows$anchor_id <- NA_character_
  f <- qtp_check(fit, checks = "comparability", B = 0)$flags
  expect_match(f$message[f$check == "founder_deviation"], "(0.800, from an unnamed source)", fixed = TRUE)
})

test_that("arguments that decide the scores have no default", {
  expect_error(qtp_accuracy(.4, .1, .3), "qtp_accuracy() needs tau", fixed = TRUE)
  expect_error(qtp_compare(.4, .1, .3, .35), "qtp_compare() needs tau", fixed = TRUE)
  expect_error(qtp(small_program()), "Choose commitment = 'provided'")
  expect_error(qtp_founders(small_program()), "Choose commitment = 'provided'")
  # A stated value gives the scores, by name or by position.
  expect_equal(qtp_accuracy(.4, .1, .3, 0, 0), qtp_accuracy(.4, .1, .3, tau = 0))
  expect_equal(qtp_founders(small_program(), "provided"), qtp_founders(small_program(), commitment = "provided"))
  expect_error(qtp_founders(small_program(), "first"), "should be one of")
})

test_that("uses that ended in version 1.0.0 stop instead of being ignored", {
  d <- small_program()
  expect_error(qtp(d, commitment = "provided", exclude_founders = TRUE), "exclude_founders")
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  expect_error(qtp_check(fit, B = 0, ci_tol = .01), "Unknown argument(s) to qtp_check(): ci_tol", fixed = TRUE)
  for (old in c("sens_coverage", "sens_skill_se", "pit_serious", "dev_serious", "flip_serious"))
    expect_error(qtp_check(fit, B = 0, thresholds = stats::setNames(list(1), old)),
                 paste0("Unknown threshold(s): '", old, "'"), fixed = TRUE)
  expect_error(qtp_sensitivity(fit, thresholds = .01), "no other settings than error_rates")
  expect_false("policy" %in% names(qtp_sensitivity(fit)))
  # The whole list of defaults can be passed back, with one entry changed.
  expect_no_error(qtp_check(fit, checks = "integrity", B = 0,
                            thresholds = replace(qtp_check_thresholds(), "rstudent", 2.5)))
})

test_that("a fit whose rows were all taken out by hand has nothing to check or report", {
  fit <- suppressWarnings(qtp(small_program(), commitment = "provided", tau = .05))
  fit$rows$included <- FALSE
  expect_error(qtp_check(fit, B = 0), "^The fit has no scored rows, so there is nothing to check$")
  report <- qtp_report(fit)
  expect_identical(report$report[report$topic == "Accuracy and skill"], "No scored rows.")
  expect_match(report$report[report$topic == "Scoring settings"], "tau = supplied.", fixed = TRUE)
  fit$rows$delta <- NA_real_
  fit$rows$theory_version <- "a"
  expect_error(qtp_versions(fit), "two or more theory versions; found none with commitments")
})

test_that("a review fit without the parts that qtp_progress() reads stops with a reason", {
  s <- data.frame(sample_id = c("a", "b", "c"), relation = "x", year = 2001:2003, estimate = c(.2, .3, .25),
                  se = .05, pooled_in = c("R", "", ""))
  r <- data.frame(review_id = "R", relation = "x", year = 2002, cutoff_year = 2001, estimate = .2, se = .05)
  fit <- suppressWarnings(qtp_reviews(s, r, tau = .05))
  fit$linear <- list()
  expect_error(qtp_progress(fit, draws = 0), "The fit has no relation with both usable samples and reviews")
  fit$rows$included <- FALSE
  expect_error(qtp_check(fit, B = 0), "^The fit has no scored rows, so there is nothing to check$")
})

test_that("a seed leaves a session without random numbers as it was", {
  env <- globalenv()
  old <- get0(".Random.seed", envir = env, inherits = FALSE)
  on.exit(if (!is.null(old)) assign(".Random.seed", old, envir = env))
  if (!is.null(old)) rm(".Random.seed", envir = env)
  first <- chk_with_seed(1, stats::runif(2))
  expect_false(exists(".Random.seed", envir = env, inherits = FALSE))
  set.seed(5)
  before <- get(".Random.seed", envir = env)
  expect_identical(chk_with_seed(1, stats::runif(2)), first)
  expect_identical(get(".Random.seed", envir = env), before)
  # without a draw there is no state to take away
  rm(".Random.seed", envir = env)
  expect_identical(chk_with_seed(1, { rm(".Random.seed", envir = env); "none" }), "none")
})

test_that("the REML search never needs a higher upper limit", {
  # The proof is in tau_reml(): the restricted likelihood falls from U / 2 on.
  # One precise estimate far from many imprecise ones is the hardest case.
  cases <- list(list(y = c(0, 100), v = c(1e-6, 1e4)), list(y = c(5, 0, 0, 0), v = c(1e-8, 1, 1, 1)),
                list(y = c(5, rep(0, 9)), v = c(25, rep(1e-6, 9))), list(y = c(1, 1), v = c(.1, 10)))
  for (x in cases) {
    U <- 10 * max(var(x$y), mean(x$v))
    t2 <- U * 2^(-1:20)
    expect_true(all(diff(vapply(t2, function(t) tau_reml_ll(x$y, x$v, t), 0)) < 0))
    expect_lt(tau_reml(x$y, x$v), U / 2)
  }
})

test_that("tau_reml() finds the higher of two maxima of the likelihood", {
  y <- c(.03, .03, 4.74, -.03)
  v <- c(.01, .04, 1.14, .02)^2
  best <- max(vapply(exp(seq(log(1e-8), log(100), length.out = 5000)), function(t2) tau_reml_ll(y, v, t2), 0))
  expect_gte(tau_reml_ll(y, v, tau_reml(y, v)), best - 1e-6)
  expect_lt(sqrt(tau_reml(y, v)), .1)
})

test_that("an exact copy of a founding row does not change the commitment", {
  d <- data.frame(source_id = paste0("s", 1:6), relation = "r", year = 2000:2005,
                  estimate = c(.30, .25, .41, .18, .35, .28), se = c(.10, .08, .09, .10, .07, .08))
  columns <- c("source_id", "delta", "delta_se", "anchor_tau_share", "commitment_sd", "crps", "skill_crps")
  one <- suppressWarnings(qtp(d, commitment = "earliest"))$rows
  founder <- suppressWarnings(qtp(rbind(d, d[1, ]), commitment = "earliest"))$rows
  expect_equal(founder[1:6, columns], one[columns])
  twice <- suppressWarnings(qtp(rbind(d, d), commitment = "earliest"))$rows
  expect_equal(twice[1:6, columns], one[columns])
  # Two different estimates of the founding year are still pooled.
  other <- suppressWarnings(qtp(rbind(d, transform(d[1, ], estimate = .34)), commitment = "earliest"))$rows
  expect_equal(other$delta[2], .32)
  expect_equal(other$delta_se[2], .10 / sqrt(2))
})

test_that("se_metric is read from samples and reviews, and is not taken for a misspelled metric", {
  samples <- data.frame(sample_id = paste0("s", 1:5), relation = "r", year = 2001:2005,
                        estimate = c(.2, .3, .25, .35, .28), se = .08, metric = "fisher_z", se_metric = "fisher_z")
  reviews <- data.frame(review_id = "R1", relation = "r", year = 2002, estimate = .28, se = .04, k = 4, tau = .05,
                        metric = "fisher_z", se_metric = "fisher_z")
  fit <- function(s = samples, r = reviews) suppressWarnings(qtp_reviews(s, r, membership = FALSE))
  expect_s3_class(fit(), "qtp_review_fit")
  expect_error(fit(transform(samples, se_metric = "r")), "Effect and SE scales disagree \\(metric and se_metric\\): 'fisher_z and r'")
  expect_error(fit(r = transform(reviews, se_metric = "r")), "Effect and SE scales disagree")
  expect_error(qtp_samples(transform(samples, se_metric = c("r", rep("fisher_z", 4)))), "\\(samples row 1\\)")
  expect_error(fit(r = transform(reviews, se_metric = "r")), "\\(reviews row 1\\)")
  # One sheet states only the scale of the SEs, and the other states another scale.
  without <- function(d, column) d[setdiff(names(d), column)]
  between <- "Relation 'r': the scales of the two sheets disagree \\(metric and se_metric\\): the samples state %s, the reviews %s"
  expect_error(fit(without(samples, "metric"), transform(without(reviews, "se_metric"), metric = "r")), sprintf(between, "fisher_z", "r"))
  expect_error(fit(without(samples, "se_metric"), transform(without(reviews, "metric"), se_metric = "r")), sprintf(between, "fisher_z", "r"))
  expect_error(fit(without(samples, "metric"), transform(without(reviews, "metric"), se_metric = "R")), sprintf(between, "fisher_z", "R"))
  expect_error(fit(transform(without(samples, "metric"), se_metric = "SMD"), transform(without(reviews, "metric"), se_metric = "smd")),
               "SMD.*smd")
  expect_s3_class(fit(without(samples, "metric"), without(reviews, "se_metric")), "qtp_review_fit")
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  for (type in c("samples", "effects")) {
    sheet <- samples[setdiff(names(samples), "metric")]
    if (type == "effects") names(sheet)[1] <- "source_id"
    utils::write.csv(sheet, path, row.names = FALSE)
    expect_no_warning(qtp_read(path, type = type))
    # another way to write it is a misspelled se_metric, and "checked" is no misspelled se_checked
    names(sheet)[names(sheet) == "se_metric"] <- "SE Metric"
    sheet$checked <- "yes"
    utils::write.csv(sheet, path, row.names = FALSE)
    expect_warning(qtp_read(path, type = type), "template: 'SE Metric' \\(did you mean 'se_metric'\\?\\)\\. Rename")
  }
})

test_that("qtp() names blank metrics and several commitments of one relation", {
  d <- data.frame(source_id = paste0("s", 1:6), relation = "trust", year = 2001:2006, estimate = c(.2, .3, .25, .35, .28, .31),
                  se = .08, delta = .3, delta_se = 0, anchor_id = "e", anchor_year = 2000, metric = "r")
  found <- function(d, text, ...) grep(text, suppressWarnings(qtp(d, commitment = "provided", ...))$issues, value = TRUE)
  expect_length(found(d, "no metric|several commitments"), 0)
  expect_match(found(transform(d, metric = c("r", "", "r", NA, "r", "r")), "no metric"),
               "^2 row\\(s\\) state no metric, while the relation uses r; .*: 's2', 's4'$")
  filled <- transform(d, delta = .30 + 0:5 / 100)
  expect_match(found(filled, "several commitments"), "^1 relation\\(s\\) have several .*: 'trust' \\(6 values, 0.3 to 0.35\\)$")
  # Rounding is no second value, and versions of a theory may differ.
  expect_length(found(transform(d, delta = c(.3, .1 + .2, .3, .3, .3, NA)), "several commitments"), 0)
  versions <- rbind(transform(d, theory_version = "A"), transform(d, theory_version = "B", delta = .4))
  expect_length(found(versions, "several commitments"), 0)
  versions$delta[1] <- .03
  expect_match(found(versions, "several commitments"), "'trust, version A' \\(2 values, 0.03 to 0.3\\)", fixed = FALSE)
  # Two values that agree in four digits are shown with the digits that differ.
  expect_match(found(transform(d, delta = c(.3095, rep(atanh(.3), 5))), "several commitments"), "\\(2 values, 0.3095 to 0.30952\\)")
  expect_length(grep("several commitments", suppressWarnings(qtp(filled, commitment = "earliest"))$issues), 0)
})

test_that("a tau that cannot belong to the SE of its review is named", {
  samples <- data.frame(sample_id = paste0("s", 1:5), relation = "r", year = 2001:2005, estimate = c(.2, .3, .25, .35, .28), se = .08)
  reviews <- data.frame(review_id = c("R1", "R2"), relation = "r", year = 2002, estimate = .28, se = c(.04, .03), k = c(60, 90), tau = c(.12, .1))
  found <- function(r) grep("not I^2", suppressWarnings(qtp_reviews(samples, r, membership = FALSE))$issues, value = TRUE, fixed = TRUE)
  expect_length(found(reviews), 0)
  expect_match(found(transform(reviews, tau = c(62, .1))),
               "^1 review\\(s\\) state a tau .*: 'R1' \\(tau 62 with k = 60 gives an SE of at least 8.0, not 0.04\\)$")
  # A blank k is the number of members in the data, so the k can be at fault.
  samples$pooled_in <- c(rep("R1", 4), NA)
  found <- function(r) grep("not I^2", suppressWarnings(qtp_reviews(samples, r))$issues, value = TRUE, fixed = TRUE)
  blank <- transform(reviews[1, ], k = NA, se = .02, tau = .12, year = 2004)
  expect_match(found(blank), "'R1' \\(tau 0.12 with the 4 member\\(s\\) in the data gives .*, not 0.02; k is blank, so fill it in first\\)$")
  expect_length(found(transform(blank, k = 60)), 0)
  # A common-effect review has no tau in its SE, and a blank SE or tau is no conflict.
  expect_length(found(transform(reviews, tau = c(62, .1), model = "fixed")), 0)
  expect_length(found(transform(reviews, tau = c(62, NA), se = c(NA, .03))), 0)
})

test_that("a sample row entered twice is named", {
  d <- data.frame(sample_id = c("a", "a", "b"), relation = "r", year = 2001, estimate = c(.2, .3, .3), se = .1)
  same <- function(x) grep("entered twice", attr(suppressWarnings(qtp_samples(x)), "issues"), value = TRUE)
  expect_length(same(d), 0)
  expect_match(same(d[c(1, 2, 3, 2), ]), "^1 of these sample.*: 'a' \\(r; rows 2, 4\\)$")
  expect_length(same(cbind(d[c(1, 2, 3, 2), ], measure = 1:4)), 0)
})

test_that("printed log scores of effects in large units are not taken for rounding error", {
  set.seed(4)
  d <- data.frame(source_id = paste0("s", 1:40), relation = "r", year = 2001:2040, estimate = 1e7 * (5 + stats::rnorm(40, 0, .1)), se = 1e6)
  d <- rbind(transform(d, theory_version = "A", delta = 5e7), transform(d, theory_version = "B", delta = 5.05e7))
  d <- transform(d, delta_se = 0, anchor_type = "theory_derived", anchor_id = "t", anchor_year = 2000)
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = 0))
  x <- qtp_versions(fit, score = "skill_log")
  out <- capture.output(print(x))
  text <- function(...) gsub("\\s+", " ", paste(capture.output(print(...)), collapse = " "))
  expect_true(any(grepl(sprintf(" %.3f +%.3f ", x$pairs$difference, x$pairs$se), out)) && x$pairs$se > .0005)
  # The note on shared studies: one relation cannot be a cluster of its own.
  expect_match(text(x), "name a column in cluster that groups the sources", fixed = TRUE)
  expect_match(text(qtp_versions(fit, after = "each")), "assume that the sources share no primary studies", fixed = TRUE)
})

test_that("a blank metric beside a stated one is named", {
  samples <- data.frame(sample_id = paste0("s", 1:5), relation = "r", year = 2001:2005,
                        estimate = c(.2, .3, .25, .35, .28), se = .08, metric = "fisher_z")
  reviews <- data.frame(review_id = c("R1", "R2"), relation = "r", year = c(2001, 2002), estimate = .28, se = .04,
                        k = 4, tau = .05, metric = "fisher_z")
  issues <- function(s, r) suppressWarnings(qtp_reviews(s, r, membership = FALSE))$issues
  blank <- function(x) grep("state no metric", x, value = TRUE)
  expect_length(blank(issues(samples, reviews)), 0)
  expect_length(blank(issues(transform(samples, metric = NA), transform(reviews, metric = NA))), 0)
  expect_match(blank(issues(samples, transform(reviews, metric = c("fisher_z", "")))),
               "^1 review\\(s\\) or theory value\\(s\\) state no metric, while the relation uses fisher_z; .*: 'R2'$")
  expect_match(blank(issues(transform(samples, metric = NA), reviews)), "^5 sample\\(s\\) state no metric")
})

test_that("printed scores in small units are not zeros, and rounding error is", {
  d <- data.frame(source_id = paste0("s", 1:12), relation = "r", year = 2001:2012, delta = .3, delta_se = .02,
                  anchor_type = "theory_derived",
                  estimate = c(.2, .3, .25, .35, .28, .31, .4, .22, .27, .33, .29, .36), se = .08)
  zeros <- function(x) grepl("CRPS [-+]?0\\.0+ ", x)
  for (u in c(1, 1e-4)) {
    small <- d
    for (column in c("estimate", "se", "delta", "delta_se")) small[[column]] <- u * small[[column]]
    fit <- suppressWarnings(qtp(small, commitment = "provided"))
    out <- capture.output(print(summary(fit)))
    expect_false(any(zeros(out)))
    expect_true(any(grepl("SEs assume that the sources share no primary studies", out)))
    expect_false(zeros(qtp_report(fit)$report[7]))
  }
  expect_identical(decimals(drop_rounding(c(1e-18, 2e-5), .1), 3), c("0.000", "2e-05"))
  # The scores of a trajectory have the unit of the estimates, or its square.
  tiny <- transform(d, estimate = 1e-9 * estimate, se = 1e-9 * se, delta = 1e-9 * delta, delta_se = 1e-9 * delta_se)
  fit <- suppressWarnings(qtp(tiny, commitment = "provided"))
  for (score in c("crps", "signed_scaled", "skill_log")) {
    x <- qtp_trajectory(fit, score)
    out <- utils::read.table(text = capture.output(print(x, width = 200)))
    expect_equal(out$total, x$total, tolerance = 1e-4)
    expect_identical(out$total != 0, x$total != 0)
  }
  one <- qtp_trajectory(fit, "crps")
  one$total[1] <- 1e-25
  expect_match(capture.output(print(one))[2], " 0\\.0+(e[+]00)? ")
  # A result without the attribute prints as before.
  attr(one, "size") <- NULL
  expect_output(print(one), "2001")
  # The checks write their values with the digits they need.
  drift <- transform(d, estimate = 1e-5 * (.2 + .02 * (0:11) + c(0, .01, -.01)), se = 1e-6, delta = 1e-6, delta_se = 0)
  messages <- suppressWarnings(qtp_check(qtp(drift, commitment = "provided")))$flags$message
  expect_match(messages[grepl("estimates drift", messages)], "drift \\+2e-06 per decade")
  expect_false(any(grepl("(CRPS|crps|commitment|tau) [(-]*0\\.0+[ ,)]", messages[grepl("influence|dropping|lies", messages)])))
  # Rounding error of the average error is shown as 0.
  d <- transform(d, estimate = .3 + c(0, 1, -1) * 1e-17, delta = .1 + .2, delta_se = 0)
  expect_match(paste(capture.output(print(summary(suppressWarnings(qtp(d, commitment = "provided"))))), collapse = " "),
               "differed from\\s+the\\s+commitments\\s+by 0\\.000")
})

test_that("one estimate that is far more precise than the others does not break tau", {
  y <- c(.1, .5, .3)
  tau <- function(tiny) unname(qtp_tau(y, c(.05, .05, tiny)))
  # In the limit the precise value is the mean: tau^2 = (sum of w (y - y3)^2 - 2) / (2 x sum of the other w).
  limit <- sqrt((2 * (.2 / .05)^2 - 2) / (4 / .05^2))
  expect_equal(vapply(10^-c(6, 8, 9, 10, 20, 40), tau, 0), rep(limit, 6), tolerance = 1e-8)
  expect_equal(within_paper_tau2(rep(y, 2), rep(c(.05, .05, 1e-20), 2), rep(1:2, each = 3)), list(tau2 = limit^2, papers = 2L))
  samples <- data.frame(sample_id = paste0("s", 1:3), relation = "r", year = 2001:2003, estimate = y, se = c(.05, .05, 1e-10))
  reviews <- data.frame(review_id = "R", relation = "r", year = 2001, estimate = .3, se = .05)
  expect_equal(suppressWarnings(qtp_reviews(samples, reviews, membership = FALSE))$tau_gen[["r"]], limit)
})

test_that("a paper correlation that is only rounding error is 0", {
  for (u in c(1, 3, 1 / 3, 100, 7)) {
    y <- u * c(.21, .43, .3, .17, .38, .55)
    s <- data.frame(relation = "r", usable = TRUE, estimate = y, se = u * .05, paper_id = "p")
    expect_identical(paper_correlation(s, c(r = unname(qtp_tau(y, u * .05))), "estimate")$value, c(r = 0))
  }
})

test_that("influence without an SE is described and does not depend on the unit", {
  # Every z is 1.2, so no value is influential; the last row of skill breaks the tie.
  even <- function(u) {
    delta <- c(.1, .2, .3, .15, .25, .35)
    d <- data.frame(source_id = paste0("s", 1:6), relation = paste0("r", 1:6), year = 2001, estimate = u * (delta + .06),
                    se = u * .05, delta = u * delta, delta_se = 0, anchor_type = "theory_derived")
    x <- suppressWarnings(qtp_check(qtp(d, commitment = "provided", tau = 0), checks = "influence"))
    x$flags[x$flags$statistic %in% "shift_se_z", ]
  }
  expect_identical(even(1)[c("value", "severity")], even(10)[c("value", "severity")])
  s <- data.frame(.cluster = letters[1:4], .unit = letters[1:4], .skill = TRUE, skill_crps = c(0, 0, 0, -.03),
                  skill_log = c(0, 0, 1e-17, .2), z = c(1, 1, 1, 1))
  x <- check_influence_tables(s, list(row = ".unit"))
  expect_identical(x$summary$top_unit, c("d", "d", "a"))
  expect_identical(x$summary$top_shift_se, c(Inf, -Inf, 0))
  expect_identical(x$units$t_without[4], NA_real_)
  # Two units without which the values left are equal: the larger shift is named.
  s$skill_crps <- c(0, 0, 0, 0)
  s <- s[c(1, 2, 4), ]
  s$z <- c(1, 1, 2)
  expect_identical(check_influence_tables(s, list(row = ".unit"))$summary$top_unit[3], "d")
  # In a fit: the first later year has skill 0, because the reference is the founding estimate.
  d <- data.frame(source_id = paste0("s", 1:5), relation = "r", year = c(2000, 2001, 2001, 2001, 2002),
                  estimate = c(.3, .25, .4, .35, .1), se = .05)
  f <- suppressWarnings(qtp_check(qtp(d, commitment = "earliest"), checks = "influence"))$flags
  text <- f$message[f$statistic %in% "shift_se_skill_crps" & f$scope == "row"]
  expect_match(text, "without the row s5 r \\(2002\\), the sources left all have the same mean \\(0\\.0000\\), so no SE measures the shift of the mean \\(.*; range")
  expect_false(any(grepl("Inf|e[+]1", f$message)))
})

test_that("commitments that differ only in their uncertainty or year are each compared", {
  d <- data.frame(source_id = paste0("s", 1:5), relation = "r", year = 2001:2005, estimate = c(.10, .12, .08, .11, .09), se = .03,
                  delta = .3, anchor_type = "theory_derived")
  d <- rbind(transform(d, theory_version = "v1", delta_se = .15), transform(d, theory_version = "v2", delta_se = 0))
  check <- function(d) {
    x <- suppressWarnings(qtp_check(qtp(d, commitment = "provided"), checks = "comparability"))
    list(table = x$founder[order(x$founder$delta_se), c("delta_se", "dev_z")], text = x$flags$message[x$flags$check == "founder_deviation"])
  }
  a <- check(d)
  b <- check(d[nrow(d):1, ])
  expect_equal(a$table, b$table, ignore_attr = TRUE)
  expect_identical(a$table$delta_se, c(0, .15))
  expect_identical(a$text, b$text)
  expect_match(a$text, "the commitment (0.300, delta_se 0.000, from theory)", fixed = TRUE)
  d$delta_se[d$theory_version == "v1"] <- NA
  expect_match(check(d)$text[1], "the commitment (0.300, delta_se ", fixed = TRUE)
})

test_that("the advice on a missing column fits the way the samples were given", {
  samples <- data.frame(sample_id = paste0("s", 1:5), relation = "r", year = 2001:2005, estimate = c(.2, .3, .25, .35, .28),
                        se = .08, design = c("a", "b", "a", "b", "a"))
  reviews <- data.frame(review_id = "R1", relation = "r", year = 2002, estimate = .28, se = .04, k = 4, tau = .05)
  advice <- function(s) tryCatch(qtp_aggregate(suppressWarnings(qtp_reviews(s, reviews, membership = FALSE)), "design"), error = conditionMessage)
  expect_match(advice(samples), "when fitting: qtp_reviews(..., moderators = \"design\")", fixed = TRUE)
  expect_match(advice(qtp_samples(samples)), "making the samples table: qtp_samples(..., moderators = \"design\")", fixed = TRUE)
  expect_s3_class(qtp_aggregate(suppressWarnings(qtp_reviews(qtp_samples(samples, moderators = "design"), reviews, membership = FALSE)), "design"),
                  "data.frame")
})

test_that("only columns that a sheet can use are suggested", {
  file <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(sample_id = "s", relation = "r", year = 2001, estimate = .2, se = .1, `Original Metric` = "d",
                              `SE checked` = "yes", check.names = FALSE), file, row.names = FALSE)
  expect_no_warning(qtp_read(file, type = "samples"))
  utils::write.csv(data.frame(sample_id = "s", relation = "r", year = 2001, estimate = .2, se = .1, `SE Metric` = "r",
                              check.names = FALSE), file, row.names = FALSE)
  expect_warning(qtp_read(file, type = "samples"), "se_metric")
})

test_that("the summary says when its program line mixes reviews and theory values", {
  samples <- data.frame(sample_id = paste0("s", 1:5), relation = "r", year = 2001:2005,
                        estimate = c(.2, .3, .25, .35, .28), se = .08)
  reviews <- data.frame(review_id = c("R1", "T1"), relation = "r", year = 2002, estimate = c(.28, .3), se = c(.04, 0),
                        k = c(4, NA), tau = c(.05, NA), kind = c("review", "theory"))
  out <- function(r) capture.output(print(summary(suppressWarnings(qtp_reviews(samples, r, membership = FALSE)))))
  expect_true(any(grepl("take reviews and theory values together", out(reviews))))
  expect_false(any(grepl("take reviews and theory values together", out(reviews[1, ]))))
  # A theory value without a scored sample adds nothing to that line.
  expect_false(any(grepl("take reviews and theory values together", out(transform(reviews, year = c(2002, 2005))))))
})

test_that("one huge log score does not hide the values left without it", {
  d <- data.frame(source_id = paste0("s", 1:8), relation = "r", year = 2001:2008, estimate = c(.31, .25, .36, .28, .40, .22, .35, .40),
                  se = c(rep(.05, 7), 1e-5), delta = .3, delta_se = 0, anchor_type = "theory_derived")
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = 0))
  x <- suppressWarnings(qtp_check(fit, checks = "influence"))
  left <- fit$rows$skill_log[2:7]
  u <- x$influence_units[x$influence_units$score == "skill_log" & x$influence_units$unit == "s8 r (2008)", ]
  expect_equal(c(u$mean_without, u$se_without), c(mean(left), sd(left) / sqrt(6)), tolerance = 1e-6)
  expect_false(any(grepl("same mean", x$flags$message)))
  expect_match(grep("^skill_log: dropping one row", x$flags$message, value = TRUE), "the sign flips without s8 r (2008)", fixed = TRUE)
})

test_that("years tell commitments apart", {
  d <- data.frame(source_id = paste0("s", 1:9), relation = "r", year = 2001:2009, estimate = c(.10, .13, .08, .11, .09, .26, .32, .31, .29), se = .04,
                  delta = .45, delta_se = .03, anchor_type = "theory_derived")
  d <- rbind(transform(d, theory_version = "a", anchor_year = 1999), transform(d, theory_version = "b", anchor_year = 2005))
  for (rows in list(seq_len(nrow(d)), rev(seq_len(nrow(d))))) {
    x <- suppressWarnings(qtp_check(qtp(d[rows, ], commitment = "provided"), checks = "comparability", thresholds = list(dev_warning = 1)))
    k <- x$founder[order(x$founder$k_later), ]
    expect_identical(k$k_later, c(5L, 9L))
    expect_identical(k$anchor_year, c(2005, 1999))
    text <- x$flags$message[x$flags$check == "founder_deviation"]
    expect_length(text, 2)
    expect_match(text, "(0.450, anchor_year (1999|2005), from theory)")
  }
})

test_that("influence, tau and sensitivity messages show small units", {
  u <- 1e-7
  d <- data.frame(source_id = paste0("s", 1:12), relation = "r", year = 2001:2012, estimate = u * c(.2, .22, .21, .19, .2, .7, .24, .3, .18, .2, .1, .26),
                  se = u * .05, delta = u * .2, delta_se = u * .01, anchor_type = "theory_derived")
  zero <- "[^0-9]-?0\\.0+([^0-9]|$)"
  x <- suppressWarnings(qtp_check(qtp(d, commitment = "provided"), checks = c("influence", "heterogeneity"), B = 0))$flags
  m <- x$message[grepl("^skill_crps", x$message) | x$check == "tau_influential_row"]
  expect_length(m, 4)
  expect_false(any(grepl(zero, sub("to 0\\.000\\.$", "", m))))
  sens <- x$message[x$check %in% c("tau_sensitivity", "tau_hindsight")]
  expect_length(sens, 2)
  expect_false(any(grepl("skill_crps -?0\\.0+ ", sens)))
  few <- suppressWarnings(qtp_check(qtp(d[4:7, ], commitment = "provided"), checks = "heterogeneity", B = 0))$flags
  expect_match(few$message[few$check == "tau_k_small"], "reach [1-9.]+e-0[0-9]+")
  two <- transform(d[1:4, ], source_id = c("P", "P", "Q", "Q"), relation = c("m", "n", "m", "n"), year = c(2001, 2001, 2003, 2003))
  two <- suppressWarnings(qtp_check(qtp(two, commitment = "provided"), checks = "influence", B = 0))$flags$message
  two <- two[grepl("^skill_crps.*was not judged", two)]
  expect_length(two, 2)
  expect_false(any(grepl(zero, two)))
})

test_that("a DL tau outside its interval is shown in small units", {
  u <- 1e-7
  y <- c(.4, .4, .4 + .3 * rep(c(1, -1), 5))
  d <- data.frame(source_id = paste0("s", seq_along(y)), relation = "r", year = 2000 + seq_along(y), estimate = u * y, se = u * c(.005, .005, rep(.05, 10)),
                  delta = u * .4, delta_se = u * .01, anchor_type = "theory_derived")
  f <- suppressWarnings(qtp_check(qtp(d, commitment = "provided"), checks = "heterogeneity", B = 0))$flags
  m <- f$message[f$check == "tau_dl_outside_ci"]
  expect_match(m, "lies outside")
  expect_false(grepl("[^0-9]0\\.000", m))
})

test_that("HQ of commitments of 0 has no effective number of rows", {
  d <- data.frame(source_id = paste0("s", 1:4), relation = "r", year = 2001:2004, estimate = c(.1, .2, .1, .3), se = .05, delta = 0, delta_se = 0, anchor_type = "theory_derived")
  h <- suppressWarnings(qtp_check(qtp(d, commitment = "provided"), checks = "hq", B = 0))$hq
  expect_true(is.na(h$n_eff_tq) && !is.nan(h$n_eff_tq))
})

test_that("a trajectory without scored rows prints", {
  d <- data.frame(source_id = paste0("s", 1:4), relation = "r", year = 2001:2004, estimate = c(.1, .2, .1, .3), se = .05, delta = .2, delta_se = 0, anchor_type = "theory_derived")
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  fit$rows$included <- FALSE
  expect_output(print(qtp_trajectory(fit, "crps")), "2004")
})

test_that("an overlap that is not defined is not printed", {
  s <- data.frame(sample_id = paste0("s", 1:12), relation = "r", year = 2001:2012, estimate = .3 + c(1, -1) * .01, se = .06,
                  pooled_in = c(rep("R1;R2", 5), rep("R2", 3), rep(NA, 4)))
  r <- data.frame(review_id = c("R1", "R2"), relation = "r", year = c(2005, 2008), estimate = c(.25, .33), se = c(.03, .04), k = c(5, 8), tau = c(.1, .01))
  x <- suppressWarnings(qtp_progress(qtp_reviews(s, r), draws = 50, seed = 1))
  expect_true(is.na(x$pairs$overlap_cor) && !is.na(x$pairs$change_z))
  out <- capture.output(print(x))
  expect_true(any(grepl("overlap-aware SE", out)))
  expect_false(any(grepl("overlap r|r = NA", out)))
})

test_that("the reviews sheet has no near misses among columns it cannot use", {
  file <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(review_id = "R", relation = "r", year = 2001, estimate = .2, se = .1, `Original Metric` = "d", `SE checked` = "yes", check.names = FALSE), file, row.names = FALSE)
  expect_no_warning(qtp_read(file, type = "reviews"))
})

test_that("copied blocks are listed copy by copy", {
  d <- data.frame(sample_id = c("a", "a", "b", "a", "a"), relation = "r", year = 2001, estimate = c(.2, .3, .3, .3, .2), se = .1)
  expect_match(grep("entered twice", attr(suppressWarnings(qtp_samples(d)), "issues"), value = TRUE), "'a' (r; rows 1, 5; rows 2, 4)", fixed = TRUE)
})

test_that("a year that changes no comparison does not repeat a finding", {
  d <- data.frame(source_id = paste0("s", 1:6), relation = "r", year = 2001:2006, estimate = c(.10, .13, .08, .11, .09, .12), se = .04,
                  delta = .45, delta_se = .02, anchor_type = "theory_derived", anchor_year = c(2000, rep(NA, 5)))
  x <- suppressWarnings(qtp_check(qtp(d, commitment = "provided"), checks = "comparability"))
  expect_identical(nrow(x$founder), 1L)
  text <- x$flags$message[x$flags$check == "founder_deviation"]
  expect_length(text, 1)
  expect_match(text, "(0.450, from theory)", fixed = TRUE)
})

test_that("a mean of 0 up to rounding error does not change its sign", {
  flips <- function(u) {
    d <- data.frame(source_id = paste0("s", 1:5), relation = "r", year = 2001:2005, estimate = u * c(.31, .32, .33, .34, .70), se = u * .05,
                    delta = u * .4, delta_se = 0, anchor_type = "theory_derived")
    x <- suppressWarnings(qtp_check(qtp(d, commitment = "provided", tau = 0), checks = "influence"))$influence
    x$n_sign_flip[x$score == "z" & x$unit_type == "row"]
  }
  expect_identical(vapply(c(1, 5, .3, 2, 7, .1), flips, 1L), rep(0L, 6))
})

test_that("selected columns of a trajectory keep the size of the scores", {
  d <- data.frame(source_id = paste0("s", 1:4), relation = "r", year = 2001:2004, estimate = 1e-9 * c(.1, .2, .1, .3), se = 1e-9 * .05,
                  delta = 1e-9 * .2, delta_se = 0, anchor_type = "theory_derived")
  x <- qtp_trajectory(suppressWarnings(qtp(d, commitment = "provided")), "crps")
  for (part in list(x[c("year", "total")], subset(x, year > 2001), x[2:4, ], x[2:4, c("year", "total")]))
    expect_identical(attributes(part)[c("score", "size", "class")], attributes(x)[c("score", "size", "class")])
  expect_identical(x[, "total"], x$total)
  shown <- utils::read.table(text = capture.output(print(x[c("year", "total")])))
  expect_equal(shown$total, x$total, tolerance = 1e-4)
})
