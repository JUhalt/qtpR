test_that("the archived TPB calculation is reproduced under each holdout policy", {
  # The archived calculation used the data before the corrections of issue #8.
  fit <- suppressWarnings(qtp(tpb_original(), commitment = "provided"))
  policy <- subset(qtp_sensitivity(fit), alpha == .05 & beta == .05)
  expect_identical(policy$holdout, c("none", "source", "later"))
  expect_identical(policy$signed_scored, c(478L, 341L, 339L))
  expect_equal(round(policy$signed_total, 5), c(32.06845, 20.11276, 19.91345))
  expect_equal(round(policy$bayes_total, 5), c(35.89686, 23.82790, 23.59609))
  s <- summary(fit)
  expect_s3_class(s, "qtp_summary")
  expect_identical(s$included, 369L)
  expect_identical(s$accuracy_n, 341L)
  expect_lt(s$skill_log, 0)
  expect_lt(s$skill_crps, 0)
})

test_that("founder must be chosen explicitly and earliest mode does not silently overwrite", {
  d <- small_program()
  expect_error(qtp(d), "commitment")
  expect_warning(qtp(d, commitment = "earliest"), "replaces the supplied delta")
})

test_that("tied earliest estimates are pooled by default or dropped on request", {
  d <- data.frame(source_id = c("A", "B", "C", "D"), relation = "r", year = c(2000, 2000, 2001, 2002),
                  estimate = c(.2, .4, .3, .35), se = c(.05, .10, .05, .05))
  pooled <- suppressWarnings(qtp(d, commitment = "earliest"))
  w <- 1 / c(.05, .10)^2
  expect_equal(pooled$rows$delta[1], sum(w * c(.2, .4)) / sum(w))
  expect_identical(pooled$rows$included, c(FALSE, FALSE, TRUE, TRUE))
  expect_error(suppressWarnings(qtp(d, commitment = "earliest", ties = "drop")), "No observation")
  same <- d; same$source_id[2] <- "A"
  expect_identical(suppressWarnings(qtp(same, commitment = "earliest"))$rows$founder_status[1], "resolved")
})

test_that("anchor identity is resolved, defaulted and checked", {
  d <- small_program()
  d$anchor_id <- NULL
  d$anchor_type <- "historical"
  expect_error(qtp(d, commitment = "provided"), "unknown anchor")
  d$anchor_type <- "theory_derived"
  expect_identical(qtp(d, commitment = "provided")$rows$included, rep(TRUE, 4))
  d$anchor_type <- "historical"
  d$anchor_id <- "a"
  expect_warning(qtp(d, commitment = "provided"), "did you mean 'A'")
  d$anchor_id <- "A"
  expect_identical(qtp(d, commitment = "provided")$rows$included, c(FALSE, TRUE, TRUE, TRUE))
})

test_that("retrodictions are excluded and later holdout drops same-year rows", {
  d <- small_program()
  d$anchor_year <- 2011
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  expect_identical(fit$rows$included, c(FALSE, TRUE, TRUE, TRUE))
  later <- suppressWarnings(qtp(d, commitment = "provided", holdout = "later"))
  expect_identical(later$rows$included, c(FALSE, FALSE, TRUE, TRUE))
  all <- suppressWarnings(qtp(d, commitment = "provided", holdout = "none"))
  expect_true(all(all$rows$included))
})

test_that("data columns named like arguments do not change the scores", {
  d <- small_program()
  masked <- d; masked$alpha <- .9; masked$beta <- .9; masked$a <- 1; masked$b <- 1
  expect_identical(qtp(masked, commitment = "provided")$rows$hq_signed,
                   qtp(d, commitment = "provided")$rows$hq_signed)
  expect_identical(qtp_sensitivity(qtp(masked, commitment = "provided"))$signed_total,
                   qtp_sensitivity(qtp(d, commitment = "provided"))$signed_total)
})

test_that("column names can be bare, quoted, or held in variables", {
  d <- small_program()
  names(d)[names(d) == "estimate"] <- "r"
  column <- "r"
  wrapper <- function(data, effect_column) qtp(data, commitment = "provided", effect = effect_column)
  expect_identical(summary(qtp(d, commitment = "provided", effect = r))$included, 4L)
  expect_identical(summary(qtp(d, commitment = "provided", effect = "r"))$included, 4L)
  expect_identical(summary(qtp(d, commitment = "provided", effect = column))$included, 4L)
  expect_identical(summary(wrapper(d, "r"))$included, 4L)
  expect_error(qtp(d, commitment = "provided"), "looked for 'estimate'")
  expect_error(qtp(d, commitment = "provided", effect = r, delta = .3), "column names, not values")
})

test_that("a variable naming a column wins over a column with the variable's name", {
  d <- small_program()
  d$se_adj <- .10
  d$delta_v2 <- .25
  run <- function(data, se) qtp(data, commitment = "provided", se = se, tau = 0)
  expect_equal(run(d, "se_adj")$rows$pred_sd, rep(sqrt(.10^2 + .02^2), 4))
  crps <- vapply(c(v1 = "delta", v2 = "delta_v2"), function(delta)
    summary(qtp(d, commitment = "provided", delta = delta, tau = 0))$mean_crps, numeric(1))
  expect_false(crps[["v1"]] == crps[["v2"]])
  cols <- c(se = "se_adj")
  expect_equal(qtp(d, commitment = "provided", se = cols[["se"]], tau = 0)$rows$pred_sd[1], sqrt(.10^2 + .02^2))
})

test_that("results do not depend on row order", {
  fit <- suppressWarnings(qtp(tpb_data(), commitment = "earliest"))
  set.seed(1)
  tpb <- tpb_data()
  shuffled <- suppressWarnings(qtp(tpb[sample(nrow(tpb)), ], commitment = "earliest"))
  expect_equal(summary(shuffled), summary(fit))
  expect_equal(qtp_trajectory(shuffled), qtp_trajectory(fit))
})

test_that("cumulative trajectories survive unscorable years", {
  fit <- suppressWarnings(qtp(tpb_data(), commitment = "provided"))
  evidence <- qtp_trajectory(fit, "signed_scaled")
  started <- cumsum(evidence$scored) > 0
  expect_true(all(is.na(evidence$cumulative[!started])))
  expect_false(anyNA(evidence$cumulative[started]))
  expect_equal(tail(evidence$cumulative, 1), sum(fit$rows$signed_scaled[fit$rows$included], na.rm = TRUE))
  expect_identical(evidence$unscored[evidence$year == 1998], 5L)
  strict <- qtp_trajectory(fit, "signed_scaled", missing = "propagate")
  expect_true(all(is.na(strict$cumulative[strict$year >= 1998])))
  expect_false(anyNA(strict$cumulative[strict$year < 1998 & started]))
  expect_identical(attr(qtp_trajectory(fit), "score"), "skill_crps")
})

test_that("rows without earlier evidence are not counted as unscored skill rows", {
  set.seed(1)
  fit <- qtp(qtp_simulate(), commitment = "provided")
  skill <- qtp_trajectory(fit)
  expect_identical(skill$no_reference[1], 1L)
  expect_identical(sum(skill$unscored), 0L)
  expect_true(is.na(skill$cumulative[1]))
  expect_false(anyNA(qtp_trajectory(fit, missing = "propagate")$cumulative[-1]))
})

test_that("skill scores require a reference forecaster", {
  fit <- qtp(small_program(), commitment = "provided", reference = "none", tau = .05)
  expect_error(qtp_trajectory(fit, "skill_log"), "reference = 'none'")
  expect_identical(attr(qtp_trajectory(fit), "score"), "crps")
})

test_that("aggregates by any column add up to the program", {
  fit <- suppressWarnings(qtp(tpb_data(), commitment = "provided"))
  by_relation <- qtp_aggregate(fit, "relation")
  expect_equal(sum(by_relation$signed_total, na.rm = TRUE), summary(fit)$signed_total)
  expect_identical(sum(by_relation$included), summary(fit)$included)
  by_year <- qtp_aggregate(fit, "anchor_year")
  expect_true("<NA>" %in% by_year$group)
  expect_identical(sum(by_year$rows), nrow(fit$rows))
  expect_error(qtp_aggregate(fit, "nonexistent"), "not found")
})

test_that("sensitivity rows equal refits under each holdout policy", {
  fit <- suppressWarnings(qtp(tpb_data(), commitment = "provided"))
  s <- subset(qtp_sensitivity(fit), alpha == .05 & beta == .05)
  columns <- c("included", "accuracy_n", "mean_crps", "coverage_95", "mean_z2", "skill_log",
               "skill_crps", "signed_total", "bayes_total")
  for (policy in c("none", "source", "later")) {
    direct <- summary(suppressWarnings(qtp(tpb_data(), commitment = "provided", holdout = policy)))
    expect_equal(unlist(s[s$holdout == policy, columns]), unlist(direct[columns]))
  }
})

test_that("sensitivity re-scores every threshold-dependent column", {
  fit <- qtp(small_program(), commitment = "provided")
  s <- qtp_sensitivity(fit, error_rates = .01)
  strict <- qtp_hq(small_program()$estimate, .05, .30, .02, .01, .01)
  expect_equal(s$signed_total[s$alpha == .01 & s$holdout == "source"], sum(strict$signed_scaled))
})

test_that("diagnostics report founder status and later sources honestly", {
  d <- data.frame(source_id = c("A", "B", "C", "D"), relation = "r", year = c(2000, 2000, 2001, 2002),
                  estimate = c(.2, .4, .3, .35), se = .05)
  diag <- qtp_diagnostics(suppressWarnings(qtp(d, commitment = "earliest")))
  expect_identical(diag$founder_status, "pooled")
  expect_identical(diag$later_sources, 2L)
  expect_identical(diag$scored_sources, 2L)
})

test_that("printing a fit is short and separates included, scored and excluded rows", {
  fit <- suppressWarnings(qtp(tpb_data(), commitment = "provided"))
  out <- capture.output(print(fit))
  expect_lt(length(out), 10L)
  expect_true(any(grepl("included: 344 rows (323 scored)", out, fixed = TRUE)))
  expect_true(any(grepl("13 no commitment, 199 founding source$", out)))
  expect_output(print(summary(fit)), "323 scored rows from 49 sources")
  s <- summary(fit)
  expect_output(print(s[c("mean_crps", "skill_log")]), "mean_crps")
  later <- capture.output(print(suppressWarnings(qtp(tpb_data(), commitment = "provided", holdout = "later"))))
  expect_true(any(grepl("1 not after the commitment year", later, fixed = TRUE)))
  # A commitment that is later than two of the estimates
  late <- data.frame(source_id = letters[1:4], relation = "r", year = 2001:2004, estimate = .3, se = .1,
                     delta = .3, delta_se = .05, anchor_year = 2003, anchor_type = "theory_derived")
  early <- capture.output(print(suppressWarnings(qtp(late, commitment = "provided"))))
  expect_true(any(grepl("2 retrodiction", early, fixed = TRUE)))
})

test_that("plots are built for programs with and without unscorable years", {
  skip_if_not_installed("ggplot2")
  set.seed(1)
  fits <- list(suppressWarnings(qtp(tpb_data(), commitment = "provided")),
               qtp(qtp_simulate(), commitment = "provided"),
               suppressWarnings(qtp(data.frame(source_id = LETTERS[1:4], relation = "r", year = 2000:2003,
                                               estimate = c(.2, .4, .3, .35), se = .05), commitment = "earliest")))
  for (fit in fits) for (type in c("accuracy", "calibration", "evidence", "trajectory"))
    expect_s3_class(ggplot2::ggplot_build(plot(fit, type = type)), "ggplot_built")
})

test_that("commitments copied from an estimate carry its share of tau", {
  two <- data.frame(source_id = c("A", "B"), relation = "r", year = c(2000, 2001),
                    estimate = c(.30, .50), se = .05)
  row <- suppressWarnings(qtp(two, commitment = "earliest", tau = .10))$rows[2, ]
  expect_equal(row$commitment_sd, sqrt(.05^2 + .10^2))
  expect_equal(row$commitment_sd, row$ref_delta_se)
  expect_equal(row$skill_log, 0)
  fit <- suppressWarnings(qtp(tpb_data(), commitment = "provided"))
  expect_true(all(fit$rows$anchor_tau_share[!is.na(fit$rows$delta)] == 1))
  expect_identical(qtp(small_program(), commitment = "provided")$rows$anchor_tau_share, rep(0, 4))
  tied <- data.frame(source_id = c("A", "B", "C"), relation = "r", year = c(2000, 2000, 2001),
                     estimate = c(.2, .4, .3), se = c(.05, .10, .05))
  w <- 1 / c(.05, .10)^2
  expect_equal(suppressWarnings(qtp_founders(tied, "earliest"))$anchor_tau_share[1], sum(w^2) / sum(w)^2)
})

test_that("prequential tau ignores later evidence", {
  d <- small_program()
  d <- rbind(d, transform(d[4, ], source_id = "E", year = 2014))
  first <- suppressWarnings(qtp(d, commitment = "provided", tau = "prequential"))
  d$estimate[5] <- .9
  second <- suppressWarnings(qtp(d, commitment = "provided", tau = "prequential"))
  expect_equal(second$rows$skill_log[1:4], first$rows$skill_log[1:4])
  expect_equal(second$rows$tau[1:4], first$rows$tau[1:4])
  hindsight <- suppressWarnings(qtp(d, commitment = "provided"))
  expect_false(isTRUE(all.equal(hindsight$rows$tau[1:4], first$rows$tau[1:4])))
})

test_that("tau fallbacks, blank delta_se and missing commitments are reported", {
  d <- data.frame(source_id = paste0("S", 1:3), relation = paste0("rel", 1:3), year = 2015:2017,
                  estimate = c(.2, .3, .25), se = .03, delta = c(.2, .3, .25),
                  anchor_type = "theory_derived", anchor_year = 2014)
  expect_warning(fit <- qtp(d, commitment = "provided"), "set to 0")
  expect_match(fit$issues, "blank delta_se", all = FALSE)
  expect_identical(qtp_diagnostics(fit)$tau_fallback, rep(1L, 3))
  d$delta[2:3] <- NA
  expect_warning(qtp(d, commitment = "provided", tau = .05), "2 row\\(s\\) have no commitment")
})

test_that("a blank delta_se stops qtp() for commitments neither theory-derived nor copied from the data", {
  # Rows 1-2: retrodictions (not scored); rows 3-6 scored against an external benchmark.
  d <- data.frame(source_id = paste0("S", 1:6), relation = "r", year = c(2005, 2006, 2011:2014),
                  estimate = c(.30, .28, .25, .32, .27, .35), se = .05, delta = .30,
                  delta_se = NA_real_, anchor_type = "historical", anchor_id = "external",
                  anchor_year = 2010)
  expect_error(qtp(d, commitment = "provided", tau = .05),
               "4 scored row\\(s\\) have a blank delta_se.*row\\(s\\) 3, 4, 5, 6\\. ")
  expect_error(qtp(d, commitment = "provided", tau = .05), "enter delta_se = 0", fixed = TRUE)
  d$delta_se[c(3, 5, 6)] <- .02
  expect_error(qtp(d, commitment = "provided", tau = .05), "1 scored row\\(s\\).*row\\(s\\) 4\\. ")
  # The same holds for an unspecified anchor type and for prospective benchmarks.
  u <- d
  u$anchor_type <- NA
  expect_error(qtp(u, commitment = "provided", tau = .05), "row\\(s\\) 4\\. ")
  u$anchor_type <- "prospective_empirical"
  expect_error(qtp(u, commitment = "provided", tau = .05), "row\\(s\\) 4\\. ")
  # A stated 0 is accepted and scored as an exact value; blanks on rows that
  # are not scored (rows 1-2) are not caught.
  d$delta_se[4] <- 0
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  expect_identical(which(fit$rows$included), 3:6)
  expect_equal(fit$rows$commitment_sd[3:6], c(.02, 0, .02, .02))
  expect_equal(fit$rows$pred_sd[4], sqrt(.05^2 + .05^2))
  # Rows without a commitment are not caught, whatever their delta_se.
  e <- d
  e$delta[1:2] <- NA
  expect_warning(qtp(e, commitment = "provided", tau = .05), "2 row\\(s\\) have no commitment")
})

test_that("theory-derived and copied commitments with a blank delta_se are scored as before", {
  d <- data.frame(source_id = paste0("S", 1:5), relation = "r", year = 2011:2015,
                  estimate = c(.30, .25, .32, .27, .35), se = .05, delta = .30,
                  delta_se = NA_real_, anchor_type = "theory_derived", anchor_id = "external",
                  anchor_year = 2010)
  zero <- transform(d, delta_se = 0)
  expect_warning(theory <- qtp(d, commitment = "provided", tau = .05), "blank delta_se")
  exact <- suppressWarnings(qtp(zero, commitment = "provided", tau = .05))
  cols <- c("commitment_sd", "pred_sd", "z", "log_score", "crps", "skill_log", "skill_crps")
  expect_identical(theory$rows[cols], exact$rows[cols])
  # A theory-derived commitment without anchor_id is external, and is also scored.
  expect_warning(qtp(transform(d, anchor_id = NA), commitment = "provided", tau = .05), "blank delta_se")
  # A commitment copied from a source in the data keeps its share of tau.
  copied <- transform(d, anchor_type = "historical", anchor_id = "S1", anchor_year = 2011)
  expect_warning(fit <- qtp(copied, commitment = "provided", tau = .05), "blank delta_se")
  s <- fit$rows[fit$rows$included, ]
  expect_equal(s$anchor_tau_share, rep(1, 4))
  expect_equal(s$commitment_sd, rep(.05, 4))
  # The issue line describes both readings, not only "exact".
  expect_match(fit$issues, "copied from an estimate in the data keeps its share of tau", all = FALSE)
  expect_false(any(grepl("treat their commitments as exact", fit$issues, fixed = TRUE)))
})

test_that("the rescoring and the founder table of qtp_check() follow the same rule", {
  d <- data.frame(source_id = paste0("S", 1:5), relation = "r", year = 2011:2015,
                  estimate = c(.30, .25, .32, .27, .35), se = .05, delta = .30,
                  delta_se = .02, anchor_type = "historical", anchor_id = "external",
                  anchor_year = 2010)
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  rows <- fit$rows
  rows$delta_se[c(2, 4)] <- NA
  expect_error(score_rows(rows, rows$tau, rows$tau_source, evidence_rows(rows)),
               "2 scored row\\(s\\).*row\\(s\\) 2, 4\\. ")
  rows$delta_se[c(2, 4)] <- 0
  expect_silent(score_rows(rows, rows$tau, rows$tau_source, evidence_rows(rows)))
  key <- list(relation = "r", anchor = "external", anchor_type = "historical", delta = .3,
              delta_se = NA, anchor_tau_share = 0, rows = c(1, 2, 3), estimate = c(.1, .3, .5),
              se = rep(.1, 3), source = 1:3, label = "r")
  expect_error(check_founder_table(list(key), "PM", .95), "row\\(s\\) 1, 2, 3\\. ")
  key$delta_se <- 0
  expect_s3_class(check_founder_table(list(key), "PM", .95), "data.frame")
  key$delta_se <- NA
  for (k in list(replace(key, "anchor_type", "theory_derived"), replace(key, "anchor_tau_share", 1)))
    expect_equal(check_founder_table(list(k), "PM", .95)$dev_z,
                 check_founder_table(list(replace(k, "delta_se", 0)), "PM", .95)$dev_z)
  # A doctored fit is stopped by qtp_check() too.
  bad <- fit
  bad$rows$delta_se[3] <- NA
  expect_error(qtp_check(bad, B = 0), "row\\(s\\) 3\\. ")
})

test_that("supplied tau accepts tapply and qtp_tau output and names missing relations", {
  set.seed(1)
  sim <- qtp_simulate()
  taus <- tapply(rep(.05, nrow(sim)), sim$relation, mean)
  expect_equal(qtp(sim, commitment = "provided", tau = taus)$rows$tau, rep(.05, nrow(sim)))
  expect_equal(qtp(sim, commitment = "provided", tau = c(all = .07))$rows$tau, rep(.07, nrow(sim)))
  expect_error(qtp(sim, commitment = "provided", tau = c(simulated = NA_real_)), "missing for 1 relation")
})

test_that("unscorable programs explain why, including holdout = 'later'", {
  d <- small_program()
  d$anchor_year <- NULL
  expect_error(qtp(d, commitment = "provided", holdout = "later"), "supply anchor_year")
  only_founder <- small_program()
  only_founder$delta <- c(.30, NA, NA, NA)
  only_founder$anchor_type <- "historical"
  only_founder$anchor_id <- "A"
  expect_error(qtp(only_founder, commitment = "provided"), "3 no commitment")
})

test_that("the external marker and ';' in source IDs are handled", {
  d <- small_program()
  d$anchor_type <- "historical"
  expect_silent(qtp(d, commitment = "provided", tau = .05))
  d$source_id[1] <- "Smith;Jones2000"
  expect_error(qtp(d, commitment = "provided"), "cannot contain ';'")
})

test_that("observations stacked for two theory versions count once as evidence", {
  post <- data.frame(source_id = LETTERS[1:6], relation = "r", year = 2014:2019,
                     estimate = c(.22, .28, .25, .31, .27, .30), se = .04, delta_se = 0,
                     anchor_type = "theory_derived", anchor_year = 2013)
  stacked <- rbind(transform(post, theory_version = "v1", delta = .20),
                   transform(post, theory_version = "v2", delta = .30))
  both <- suppressWarnings(qtp(stacked, commitment = "provided"))
  one <- qtp(transform(post, delta = .30), commitment = "provided")
  expect_equal(both$rows$ref_delta_se[7:12], one$rows$ref_delta_se)
  expect_equal(both$rows$tau[7:12], one$rows$tau)
  # Stacking is not a repeated source; a second estimate from one source is.
  expect_false(qtp_diagnostics(both)$repeated_source)
  expect_false(any(grepl("repeated sources", both$issues)))
  again <- rbind(post, transform(post[1, ], year = 2020, estimate = .26))
  expect_warning(repeated <- qtp(transform(again, delta = .30), commitment = "provided"),
                 "repeated sources")
  expect_true(qtp_diagnostics(repeated)$repeated_source)
  # A row copied under the same commitment is a repeated source, stacked or not.
  expect_warning(copied <- qtp(transform(rbind(post, post[1, ]), delta = .30), commitment = "provided"),
                 "repeated sources")
  expect_true(qtp_diagnostics(copied)$repeated_source)
  copied_stack <- suppressWarnings(qtp(rbind(stacked, stacked[1, ]), commitment = "provided"))
  expect_true(qtp_diagnostics(copied_stack)$repeated_source)
})

test_that("copies labeled in another column are flagged with a hint naming the column", {
  post <- data.frame(source_id = LETTERS[1:6], relation = "r", year = 2014:2019,
                     estimate = c(.22, .28, .25, .31, .27, .30), se = .04, delta_se = 0,
                     anchor_type = "theory_derived", anchor_year = 2013)
  base <- "1 relation(s) contain repeated sources or shared primary studies; scores are not independent"
  # Two versions making the same commitment, labeled in 'model' (issue #14).
  model <- rbind(transform(post, model = "v1", delta = .30), transform(post, model = "v2", delta = .30))
  expect_warning(fit <- qtp(model, commitment = "provided"),
                 "differ in column 'model': if it labels theory versions", fixed = TRUE)
  expect_true(qtp_diagnostics(fit)$repeated_source)
  hint <- fit$issues[startsWith(fit$issues, base)]
  expect_length(hint, 1L)
  expect_match(hint, "in a column named theory_version, so that the copies are not counted as repeated sources",
               fixed = TRUE)
  # The same stack labeled in theory_version is one observation per row.
  tv <- rbind(transform(post, theory_version = "v1", delta = .30),
              transform(post, theory_version = "v2", delta = .30))
  expect_silent(fit_tv <- qtp(tv, commitment = "provided"))
  expect_false(qtp_diagnostics(fit_tv)$repeated_source)
  expect_identical(fit_tv$rows$crps, fit$rows$crps)
  # A true duplicate row, identical in every input column, keeps the plain message.
  dup <- suppressWarnings(qtp(transform(rbind(post, post[1, ]), delta = .30), commitment = "provided"))
  expect_true(base %in% dup$issues)
  expect_false(any(grepl("theory_version", dup$issues)))
  dup_tv <- suppressWarnings(qtp(rbind(tv, tv[1, ]), commitment = "provided"))
  expect_true(base %in% dup_tv$issues)
  # A second distinct estimate from one source is still flagged, without a hint.
  again <- rbind(post, transform(post[1, ], year = 2020, estimate = .26))
  repeated <- suppressWarnings(qtp(transform(again, delta = .30), commitment = "provided"))
  expect_true(qtp_diagnostics(repeated)$repeated_source)
  expect_true(base %in% repeated$issues)
  # Only input columns are named: copies that differ in anchor_year also differ
  # in the computed before_anchor and later, which are not named, also when a
  # fit's rows (with their computed columns) are scored again.
  mixed <- rbind(transform(post, model = "v1", delta = .30),
                 transform(post, model = "v2", delta = .30, anchor_year = NA))
  for (data in list(mixed, suppressWarnings(qtp(mixed, commitment = "provided"))$rows)) {
    issues <- suppressWarnings(qtp(data, commitment = "provided"))$issues
    expect_match(issues, "differ in columns 'anchor_year', 'model': if one of them labels",
                 fixed = TRUE, all = FALSE)
    expect_false(any(grepl("later|before_anchor|crps", issues)))
  }
  # Columns the copies agree on by definition are not named, even when their
  # raw values are written differently: the commitment (0.1 + 0.2 and 0.3) or
  # an effect column mapped through qtp()'s column arguments ("0.22", "0.220").
  sums <- rbind(transform(post, model = "v1", delta = .1 + .2), transform(post, model = "v2", delta = .3))
  expect_warning(qtp(sums, commitment = "provided"), "differ in column 'model': if it labels", fixed = TRUE)
  text <- transform(post, r = as.character(estimate), delta = .30)
  text$estimate <- NULL
  text <- rbind(text, text[1, ])
  text$r[7] <- "0.220"
  mapped <- suppressWarnings(qtp(text, commitment = "provided", effect = "r"))
  expect_true(base %in% mapped$issues)
  # Likely labels (few distinct values) are named before row IDs, and at most
  # five columns are named.
  noise <- data.frame(row_id = 1:6, coder = "x", note = "n", batch = 1, post)
  noisy <- rbind(transform(noise, model = "v1", delta = .30),
                 transform(noise, model = "v2", delta = .30, row_id = 7:12, coder = "y", note = "m",
                           batch = 2))
  expect_warning(qtp(noisy, commitment = "provided"),
                 "differ in columns 'coder', 'note', 'batch', 'model', 'row_id': if one", fixed = TRUE)
  noisy$site <- rep(c("a", "b"), each = 6)
  expect_warning(qtp(noisy, commitment = "provided"),
                 "differ in columns 'coder', 'note', 'batch', 'model', 'site' and 1 more: if one",
                 fixed = TRUE)
})

test_that("copy_differences() finds the columns in which copies differ", {
  d <- data.frame(included = TRUE, crps = 1, relation = "r", source_id = c("a", "a", "b", "b", "c"),
                  year = 2000, estimate = c(.1, .1, .2, .2, .3), se = .1, delta = .3, delta_se = 0,
                  anchor_id = "x", theory_version = NA,
                  u = c(NA, 1, 2, 2, 5), w = c(NA, NA, 3, 3, 6), v = c("x", "y", "z", "z", "q"),
                  k = c("p", "q", "p", "q", "r"))
  d$l <- I(list(1, 2, 3, 3, 4))
  # Copies are rows 1-2 and rows 3-4; row 5 has no copy. k differs in both
  # copies with two values, so it comes first.
  expect_identical(copy_differences(d, c("u", "w", "v", "k", "l")), c("k", "u", "v", "l"))
  d$crps[2] <- NA
  expect_identical(copy_differences(d, c("u", "w", "v", "k", "l")), "k")
  d$crps[4] <- NA
  expect_identical(copy_differences(d, c("u", "k")), character())
})

test_that("every column qtp() adds is an input field or a computed column", {
  fields <- c("relation", "year", "estimate", "se", "source_id", "delta", "delta_se",
              "anchor_id", "anchor_type", "anchor_year")
  d <- small_program()
  for (founder in c("provided", "earliest")) for (reference in c("cumulative", "none")) {
    fit <- suppressWarnings(qtp(d, commitment = founder, reference = reference, tau = .05))
    expect_identical(setdiff(names(fit$rows), c(names(d), fields, computed_columns())),
                     character(), label = paste(founder, reference))
  }
  expect_false(any(c(names(d), fields) %in% computed_columns()))
})

test_that("simulated programs with heterogeneity are scored", {
  set.seed(2)
  sim <- qtp_simulate(years = 2000:2019, tau = .05)
  fit <- qtp(sim, commitment = "provided")
  expect_true(all(fit$rows$included))
  expect_gt(fit$rows$tau[1], 0)
})

test_that("diagnostics and sensitivity are generics, and summaries guard other fit types", {
  fit <- qtp(small_program(), commitment = "provided")
  expect_error(qtp_diagnostics(list()), "Supply a fit returned by qtp()", fixed = TRUE)
  expect_error(qtp_sensitivity(data.frame()), "Supply a fit returned by qtp()", fixed = TRUE)
  expect_identical(qtp_sensitivity(fit, .05), qtp_sensitivity(fit, error_rates = .05))
  expect_identical(qtp_diagnostics(fit), qtp_diagnostics.qtp_fit(fit))
  other <- fit
  other$evidence <- "none"
  other$reference <- "available"
  expect_false(any(c("signed_total", "bayes_total") %in% names(qtp_aggregate(other))))
  expect_false(any(c("signed_scaled", "bf_scaled") %in% score_choices(other)))
  expect_identical(default_score(other), "skill_crps")
})

test_that("evidence = 'signed' and 'bayes' keep only their own series", {
  for (ev in c("signed", "bayes")) {
    fit <- qtp(small_program(), commitment = "provided", evidence = ev)
    expect_identical(fit$evidence, ev)
    agg <- names(qtp_aggregate(fit))
    choices <- score_choices(fit)
    chk <- qtp_check(fit, checks = "hq", B = 0)
    status <- stats::setNames(as.character(chk$flags$severity), chk$flags$check)
    message <- stats::setNames(chk$flags$message, chk$flags$check)
    if (ev == "signed") {
      expect_true("signed_total" %in% agg)
      expect_false("bayes_total" %in% agg)
      expect_true("signed_scaled" %in% choices)
      expect_false(any(c("bf_scaled", "log_bf") %in% choices))
      expect_identical(default_evidence(fit), "signed_scaled")
      expect_identical(status[["hq_bf_tau"]], "skipped")
      expect_match(message[["hq_bf_tau"]], "evidence = 'signed'", fixed = TRUE)
      expect_false(status[["hq_dead_zone"]] == "skipped")
    } else {
      expect_true("bayes_total" %in% agg)
      expect_false("signed_total" %in% agg)
      expect_true("bf_scaled" %in% choices)
      expect_false(any(c("signed_scaled", "hq_signed", "positive_scaled", "hq_positive") %in% choices))
      expect_identical(default_evidence(fit), "bf_scaled")
      for (k in c("hq_dead_zone", "hq_tau_decisions", "hq_concentration", "hq_se_rounding")) {
        expect_identical(status[[k]], "skipped")
        expect_match(message[[k]], "evidence = 'bayes'", fixed = TRUE)
      }
      expect_false(status[["hq_bf_tau"]] == "skipped")
    }
  }
  expect_error(qtp(small_program(), commitment = "provided", evidence = "frequentist"))
})

test_that("the columns of a fit are fixed and every one is named in ?qtp", {
  d <- data.frame(source_id = letters[1:4], relation = "x", year = 2000:2003,
                  estimate = c(.2, .3, .25, .4), se = .1)
  fit <- suppressWarnings(qtp(d, commitment = "earliest"))
  added <- c("anchor_type", "anchor_year", "delta_se", "delta", "anchor_id", "anchor_tau_share",
             "founder_status", "ambiguous_founder", "same_source", "before_anchor", "later", "included",
             "log_lr", "hq_positive", "hq_signed", "log_bf", "positive_scaled", "signed_scaled", "bf_scaled",
             "signed_error", "absolute_error", "bf_misleading", "tau", "tau_source", "commitment_sd",
             "pred_sd", "z", "pit", "log_score", "crps", "covered_50", "covered_80", "covered_95",
             "ref_delta", "ref_delta_se", "ref_log_score", "ref_crps", "skill_log", "skill_crps")
  expect_setequal(setdiff(names(fit$rows), names(d)), added)
  # man/ when the sources are loaded, else the installed help
  file <- test_path("..", "..", "man", "qtp.Rd")
  text <- if (file.exists(file)) readLines(file, warn = FALSE) else
    as.character(tools::Rd_db("qtpR")[["qtp.Rd"]])
  text <- paste(text, collapse = "")
  expect_gt(nchar(text), 5000)
  named <- vapply(c(added, names(fit)), function(x) grepl(paste0("(^|[^A-Za-z_])", x, "([^A-Za-z_0-9]|$)"), text), logical(1))
  expect_identical(names(named)[!named], character())
})
