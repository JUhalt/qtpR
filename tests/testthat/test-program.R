test_that("the archived TPB calculation is reproduced under each holdout policy", {
  fit <- suppressWarnings(qtp(tpb_data(), founder = "provided"))
  policy <- subset(qtp_sensitivity(fit), alpha == .05 & beta == .05)
  expect_identical(policy$policy, c("none", "source", "later"))
  expect_identical(policy$signed_scored, c(478L, 341L, 339L))
  expect_equal(round(policy$signed_total, 5), c(32.06845, 20.11276, 19.91345))
  expect_equal(round(policy$bayes_total, 5), c(35.89686, 23.82790, 23.59609))
  s <- summary(fit)
  expect_s3_class(s, "qtp_summary")
  expect_identical(s$included, 369L)
  expect_lt(s$skill_log, 0)
})

test_that("founder must be chosen explicitly and earliest mode does not silently overwrite", {
  d <- small_program()
  expect_error(qtp(d), "founder")
  expect_warning(qtp(d, founder = "earliest"), "replaces the supplied delta")
})

test_that("tied earliest estimates are pooled by default or dropped on request", {
  d <- data.frame(source_id = c("A", "B", "C", "D"), relation = "r", year = c(2000, 2000, 2001, 2002),
                  estimate = c(.2, .4, .3, .35), se = c(.05, .10, .05, .05))
  pooled <- suppressWarnings(qtp(d, founder = "earliest"))
  w <- 1 / c(.05, .10)^2
  expect_equal(pooled$rows$delta[1], sum(w * c(.2, .4)) / sum(w))
  expect_identical(pooled$rows$included, c(FALSE, FALSE, TRUE, TRUE))
  expect_error(suppressWarnings(qtp(d, founder = "earliest", ties = "drop")), "No observation")
  same <- d; same$source_id[2] <- "A"
  expect_identical(suppressWarnings(qtp(same, founder = "earliest"))$rows$founder_status[1], "resolved")
})

test_that("anchor identity is resolved, defaulted and checked", {
  d <- small_program()
  d$anchor_id <- NULL
  d$anchor_type <- "historical"
  expect_error(qtp(d, founder = "provided"), "unknown anchor")
  d$anchor_type <- "theory_derived"
  expect_identical(qtp(d, founder = "provided")$rows$included, rep(TRUE, 4))
  d$anchor_type <- "historical"
  d$anchor_id <- "a"
  expect_warning(qtp(d, founder = "provided"), "did you mean 'A'")
  d$anchor_id <- "A"
  expect_identical(qtp(d, founder = "provided")$rows$included, c(FALSE, TRUE, TRUE, TRUE))
})

test_that("retrodictions are excluded and later holdout drops same-year rows", {
  d <- small_program()
  d$anchor_year <- 2011
  fit <- suppressWarnings(qtp(d, founder = "provided"))
  expect_identical(fit$rows$included, c(FALSE, TRUE, TRUE, TRUE))
  later <- suppressWarnings(qtp(d, founder = "provided", holdout = "later"))
  expect_identical(later$rows$included, c(FALSE, FALSE, TRUE, TRUE))
  all <- suppressWarnings(qtp(d, founder = "provided", holdout = "none"))
  expect_true(all(all$rows$included))
})

test_that("data columns named like arguments do not change the scores", {
  d <- small_program()
  masked <- d; masked$alpha <- .9; masked$beta <- .9; masked$a <- 1; masked$b <- 1
  expect_identical(qtp(masked, founder = "provided")$rows$hq_signed,
                   qtp(d, founder = "provided")$rows$hq_signed)
  expect_identical(qtp_sensitivity(qtp(masked, founder = "provided"))$signed_total,
                   qtp_sensitivity(qtp(d, founder = "provided"))$signed_total)
})

test_that("column names can be bare, quoted, or held in variables", {
  d <- small_program()
  names(d)[names(d) == "estimate"] <- "r"
  column <- "r"
  wrapper <- function(data, effect_column) qtp(data, founder = "provided", effect = effect_column)
  expect_identical(summary(qtp(d, founder = "provided", effect = r))$included, 4L)
  expect_identical(summary(qtp(d, founder = "provided", effect = "r"))$included, 4L)
  expect_identical(summary(qtp(d, founder = "provided", effect = column))$included, 4L)
  expect_identical(summary(wrapper(d, "r"))$included, 4L)
  expect_error(qtp(d, founder = "provided"), "looked for 'estimate'")
})

test_that("results do not depend on row order", {
  fit <- suppressWarnings(qtp(tpb_data(), founder = "earliest"))
  set.seed(1)
  shuffled <- suppressWarnings(qtp(tpb_data()[sample(519), ], founder = "earliest"))
  expect_equal(summary(shuffled), summary(fit))
  expect_equal(qtp_trajectory(shuffled), qtp_trajectory(fit))
})

test_that("cumulative trajectories survive unscorable years", {
  fit <- suppressWarnings(qtp(tpb_data(), founder = "provided"))
  evidence <- qtp_trajectory(fit, "signed_scaled")
  expect_false(anyNA(evidence$cumulative))
  expect_equal(tail(evidence$cumulative, 1), sum(fit$rows$signed_scaled[fit$rows$included], na.rm = TRUE))
  expect_identical(evidence$unscored[evidence$year == 1996], 3L)
  strict <- qtp_trajectory(fit, "signed_scaled", missing = "propagate")
  expect_true(all(is.na(strict$cumulative[strict$year >= 1996])))
  expect_identical(attr(qtp_trajectory(fit), "score"), "skill_log")
})

test_that("aggregates by any column add up to the program", {
  fit <- suppressWarnings(qtp(tpb_data(), founder = "provided"))
  by_relation <- qtp_aggregate(fit, "relation")
  expect_equal(sum(by_relation$signed_total, na.rm = TRUE), summary(fit)$signed_total)
  expect_identical(sum(by_relation$included), summary(fit)$included)
  expect_error(qtp_aggregate(fit, "nonexistent"), "not found")
})

test_that("sensitivity re-scores every threshold-dependent column", {
  fit <- qtp(small_program(), founder = "provided")
  s <- qtp_sensitivity(fit, thresholds = .01)
  strict <- qtp_score(small_program()$estimate, .05, .30, .02, .01, .01)
  expect_equal(s$signed_total[s$alpha == .01 & s$policy == "source"], sum(strict$signed_scaled))
})

test_that("diagnostics report founder status and later sources honestly", {
  d <- data.frame(source_id = c("A", "B", "C", "D"), relation = "r", year = c(2000, 2000, 2001, 2002),
                  estimate = c(.2, .4, .3, .35), se = .05)
  diag <- qtp_diagnostics(suppressWarnings(qtp(d, founder = "earliest")))
  expect_identical(diag$founder_status, "pooled")
  expect_identical(diag$later_sources, 2L)
  expect_identical(diag$scored_sources, 2L)
})

test_that("printing a fit is short and plots are built", {
  fit <- suppressWarnings(qtp(tpb_data(), founder = "provided"))
  expect_lt(length(capture.output(print(fit))), 10L)
  expect_output(print(summary(fit)), "Prediction accuracy")
  skip_if_not_installed("ggplot2")
  for (type in c("accuracy", "calibration", "evidence", "trajectory"))
    expect_s3_class(ggplot2::ggplot_build(plot(fit, type = type)), "ggplot_built")
})

test_that("the deprecated exclude_founders argument still works", {
  expect_warning(fit <- qtp(small_program(), founder = "provided", exclude_founders = FALSE),
                 "deprecated")
  expect_identical(fit$holdout, "none")
})

test_that("simulated programs with heterogeneity are scored", {
  set.seed(2)
  sim <- qtp_simulate(years = 2000:2019, tau = .05)
  fit <- qtp(sim, founder = "provided")
  expect_true(all(fit$rows$included))
  expect_gt(fit$rows$tau[1], 0)
})
