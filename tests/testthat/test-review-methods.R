# Spec tests 14-16 and the review-fit parts of test 27: summary(), print(),
# qtp_membership(), qtp_diagnostics(), qtp_sensitivity(), qtp_decompose()
# and plot() on fits returned by qtp_reviews(). Expected values were
# computed by the prototype of the specification; unless stated, fits use
# tau = .05 on the bundled hypothetical example.

example_sheets <- local({
  sheets <- NULL
  function() {
    if (is.null(sheets)) {
      path <- function(file) system.file("extdata", file, package = "qtpR")
      sheets <<- list(samples = qtp_read(path("checkpoint-example-samples.csv"), type = "samples"),
                      reviews = qtp_read(path("checkpoint-example-reviews.csv"), type = "reviews"))
    }
    sheets
  }
})

fit_example <- function(samples = NULL, reviews = NULL, ...) {
  ex <- example_sheets()
  if (is.null(samples)) samples <- ex$samples
  if (is.null(reviews)) reviews <- ex$reviews
  suppressWarnings(qtp_reviews(samples, reviews, ...))
}

# The example plus s13, an unpooled sample published in 2015.
plus_s13 <- function() {
  rbind(example_sheets()$samples,
        data.frame(sample_id = "s13", paper_id = "P13", relation = "att_int", year = 2015,
                   estimate = .26, se = .07, pooled_in = NA, metric = "fisher_z", notes = NA))
}

# The example reviews plus the theory value T1 (2015, .25, se 0).
plus_theory <- function() {
  rv <- example_sheets()$reviews
  rbind(rv, transform(rv[1, ], review_id = "T1", year = 2015, cutoff_year = 2015, estimate = .25,
                      se = 0, tau = NA, k = NA, kind = "theory"))
}

# A second relation, att_beh, pooled by R1 only.
two_relations <- function() {
  ex <- example_sheets()
  extra <- data.frame(sample_id = paste0("b", 1:5), paper_id = c("P1", "Q2", "Q3", "Q4", "Q5"),
                      relation = "att_beh", year = c(2009, 2012, 2019, 2022, 2024),
                      estimate = c(.40, .35, .30, .28, .33), se = c(.10, .08, .07, .09, .06),
                      pooled_in = c("R1", "R1", NA, NA, NA), metric = "fisher_z", notes = NA)
  reviews <- rbind(ex$reviews, transform(ex$reviews[1, ], relation = "att_beh", estimate = .37,
                                         se = .06, tau = .05, k = 3))
  fit_example(rbind(ex$samples, extra), reviews, tau = .05)
}

test_that("summary() gives one line per review and a program line (test 14)", {
  fit <- fit_example(tau = .05, paper_cor = 0)
  s <- summary(fit)
  expect_s3_class(s, c("qtp_review_summary", "data.frame"), exact = TRUE)
  expect_identical(s$review_id, c("R1", "R2", NA))
  expect_identical(s$kind, c("review", "review", NA))
  expect_identical(s$k, c(7, 9, NA))
  expect_identical(s$members_in_data, c(6L, 8L, NA))
  agg <- qtp_aggregate(fit, "review_id")
  expect_identical(s$review_id[1:2], agg$group)
  plain <- function(x) structure(as.data.frame(x), settings = NULL)
  expect_identical(plain(s)[1:2, names(agg)[-1]], agg[-1])
  expect_equal(s$mean_crps, c(.04495353, .02246296, .03933089), tolerance = 1e-6)
  expect_equal(s$mean_log_score[1], 1.140651, tolerance = 1e-6)
  expect_equal(s$skill_crps, c(-.01136682, .008356804, -.006435916), tolerance = 1e-6)
  expect_equal(s$skill_crps_se, c(.003471901, .004580399, .001634898), tolerance = 1e-6)
  expect_equal(s$skill_log[1:2], c(-.2093175, .1482945), tolerance = 1e-6)
  expect_equal(s$mean_z[1], -.8863638, tolerance = 1e-6)
  expect_identical(c(s$accuracy_n[3], s$scored_sources[3]), c(8L, 6L))
  expect_identical(plain(s)[3, names(agg)[-1]], `rownames<-`(qtp_aggregate(fit)[-1], 3L))
  rows <- fit$rows[fit$rows$included, ]
  expect_equal(s$expected_skill_crps,
               c(tapply(rows$expected_skill_crps, rows$review_id, mean),
                 mean(rows$expected_skill_crps)), ignore_attr = TRUE)

  # Each sample once: averaged over the reviews that scored it.
  samples <- summary(fit, weight = "samples")
  expect_equal(samples$skill_crps[3], -.006819436, tolerance = 1e-6)
  expect_identical(plain(samples)[1:2, ], plain(s)[1:2, ])
  per_sample <- tapply(rows$skill_crps, rows$sample_id, mean)
  expect_equal(samples$skill_crps[3], mean(per_sample))
  expect_equal(samples$mean_crps[3], mean(tapply(rows$crps, rows$sample_id, mean)))
  expect_identical(c(samples$rows[3], samples$included[3], samples$accuracy_n[3]), c(12L, 6L, 6L))
  expect_identical(attr(samples, "settings")$weight, "samples")
  expect_error(summary(fit, weight = "papers"), "should be one of")

  default <- summary(fit_example(tau = .05))
  expect_equal(default$skill_crps[1:2], c(-.01126522, .008404598), tolerance = 1e-6)
})

# The printed summary up to its part "In plain words" (see test-plain-words.R)
above_plain_words <- function(out) out[seq_len(match("In plain words", out) - 2L)]

test_that("the summary prints the review lines of section 6.3", {
  out <- above_plain_words(capture.output(print(summary(fit_example(tau = .05)))))
  expect_identical(out, c(
    paste("Review checkpoints: published commitments, holdout 'after_cutoff',",
          "reference = cumulative meta-analysis"),
    paste0(" review  year  cutoff  k  in_data  scored  papers    CRPS    log  cover95  mean_z",
           "   skill CRPS (SE)  expected"),
    paste0(" R1      2020    2020  7        6       6       6  0.0449  1.139     1.00   -0.87",
           "  -0.0113 (0.0034)   -0.0011"),
    paste0(" R2      2026    2026  9        8       2       2  0.0225  1.558     1.00   -0.27",
           "   0.0084 (0.0045)    0.0004"),
    paste0(" all                                    8       6  0.0393  1.244     1.00   -0.72",
           "  -0.0063 (0.0016)   -0.0008"),
    "expected: the skill that greater precision alone would give if the effect were stable.",
    "Skill SEs are conditional on the published values (fewer than 10 papers: unreliable).",
    paste("qtp_progress() tests whether checkpoints beat the reference, and each other, beyond",
          "their precision.")))

  samples <- above_plain_words(capture.output(print(summary(fit_example(tau = .05), weight = "samples"))))
  expect_match(samples[5], "^ all +6 +6 ")
  expect_identical(utils::tail(samples, 1),
                   paste("The 'all' line weights each sample equally, averaged over the reviews",
                         "that scored it."))
  none <- capture.output(print(summary(fit_example(tau = .05, reference = "none"))))
  expect_match(none[1], "holdout 'after_cutoff', no reference$")
  expect_false(any(grepl("skill CRPS", none)))
  expect_match(none, "so there is no skill", all = FALSE)
  rec <- capture.output(print(summary(fit_example(tau = .05, commitment = "recomputed"))))
  expect_match(rec[1], "^Review checkpoints: recomputed commitments")
  expect_match(rec, "conditional on the recomputed values", all = FALSE)

  two <- capture.output(print(summary(two_relations())))
  expect_identical(two[2:3], c(
    paste0(" review  relation  year  cutoff  k  in_data  scored  papers    CRPS    log  cover95",
           "  mean_z   skill CRPS (SE)  expected"),
    paste0(" R1      att_beh   2020    2020  3        2       2       2  0.0416  1.120     1.00",
           "   -0.58  -0.0108 (0.0030)   -0.0025")))
  # A subset without the summary columns prints as a data frame.
  s <- summary(fit_example(tau = .05))
  expect_output(print(s[c("review_id", "mean_crps")]), "review_id")
})

test_that("a theory value is scored outside the review chain (test 16)", {
  fit <- fit_example(reviews = plus_theory(), tau = .05, paper_cor = 0)
  d <- fit$rows
  t1 <- d[d$review_id == "T1", ]
  expect_identical(t1$status[1:3], rep("retrodiction", 3))
  expect_identical(t1$status[4:12], rep("after_review", 9))
  expect_identical(sum(t1$included), 9L)
  expect_equal(mean(t1$crps[t1$included]), .02928941, tolerance = 1e-6)
  expect_equal(mean(t1$skill_crps[t1$included]), .003981792, tolerance = 1e-6)
  s <- summary(fit)
  expect_identical(s$review_id, c("T1", "R1", "R2", NA))
  expect_equal(s$mean_crps[1], .02928941, tolerance = 1e-6)
  expect_equal(s$skill_crps[1], .003981792, tolerance = 1e-6)
  expect_match(capture.output(print(s))[3], "^ T1      2015    2015                   9       8 ")

  # theory_vs_review gains, from the rows (qtp_progress() reports them as pairs).
  gain <- function(review) {
    a <- d[d$review_id == review & d$included, ]
    b <- t1[t1$included, ]
    common <- intersect(a$sample_id, b$sample_id)
    a <- a[match(common, a$sample_id), ]
    b <- b[match(common, b$sample_id), ]
    cmp <- qtp_compare(a$estimate, a$se, a$delta, b$delta, sqrt(a$commitment_sd^2 + a$tau^2),
                       sqrt(b$commitment_sd^2 + b$tau^2), tau = 0, cluster = a$paper_id)
    c(n = length(common), crps_gain = mean(cmp$crps_gain),
      expected = mean((a$pred_sd - b$pred_sd) / sqrt(pi)))
  }
  expect_equal(gain("R1"), c(n = 6, crps_gain = .01103009, expected = .003731905), tolerance = 1e-6)
  expect_equal(gain("R2")[1:2], c(n = 2, crps_gain = -.01527401), tolerance = 1e-6)

  # Theory values have no members and are not decomposed.
  grid <- qtp_membership(fit)
  expect_identical(grid$T1, c(rep("T", 3), rep("R*", 9)))
  diag <- qtp_diagnostics(fit)
  expect_identical(diag$candidate_unrecorded, c(NA, "", "s2;s6"))
  expect_identical(diag$n_retrodiction, c(3L, 0L, 0L))
  expect_identical(unique(qtp_decompose(fit)$group), c("R1", "R2"))
  expect_identical(qtp_decompose(fit, "program")$n, rep(8L, 4))
  sens <- qtp_sensitivity(fit)
  expect_identical(sens$anchor_type[sens$commitment == "recomputed"],
                   rep("recomputed_review, theory_derived", 4))
})

test_that("the skill against the running meta-analysis is decomposed (test 15)", {
  fit <- fit_example(tau = .05, paper_cor = 0)
  x <- qtp_decompose(fit, "program")
  expect_s3_class(x, c("qtp_decomposition", "data.frame"), exact = TRUE)
  expect_identical(names(x), c("group", "component", "n", "clusters", "crps", "crps_se",
                               "expected_crps", "log", "log_se", "expected_log"))
  expect_identical(x$component, c("total", "analysis", "selection", "recency"))
  expect_identical(x$n, rep(8L, 4))
  expect_identical(x$clusters, rep(6L, 4))
  expect_equal(x$crps, c(-.006435916, .0004370873, .001127767, -.008000771), tolerance = 1e-6)
  expect_equal(x$expected_crps, c(-.0005665733, .0004846800, -.0001071073, -.0009441460),
               tolerance = 1e-6)
  expect_equal(x$log, c(-.1199145, .01023871, .01883197, -.1489851), tolerance = 1e-6)
  for (column in c("crps", "expected_crps", "log", "expected_log"))
    expect_equal(x[[column]][1], sum(x[[column]][2:4]), tolerance = 1e-12)
  # The total is the published review's skill against the cumulative reference.
  program <- qtp_aggregate(fit)
  expect_equal(x$crps[1], program$skill_crps, tolerance = 1e-12)
  expect_equal(x$log[1], program$skill_log, tolerance = 1e-12)
  expect_equal(x$crps_se[1], program$skill_crps_se, tolerance = 1e-12)
  # The row identity.
  d <- fit$rows[fit$rows$included, ]
  expect_equal(d$cum_crps - d$pub_crps, (d$rec_crps - d$pub_crps) + (d$avail_crps - d$rec_crps) +
                 (d$cum_crps - d$avail_crps), tolerance = 1e-12)

  by_review <- qtp_decompose(fit)
  expect_identical(attr(by_review, "by"), "review_id")
  expect_identical(by_review$group, rep(c("R1", "R2"), each = 4))
  expect_identical(by_review$n, rep(c(6L, 2L), each = 4))
  expect_equal(by_review$crps[c(1, 5)], c(-.01136682, .008356804), tolerance = 1e-6)
  # R1's members are everything it could have pooled: no selection.
  expect_identical(by_review$crps[3], 0)
  expect_identical(qtp_decompose(fit, "relation")$group, rep("att_int", 4))
  years <- qtp_decompose(fit, "year")
  expect_identical(unique(years$group), c("2021", "2023", "2025", "2026", "2027", "2028"))
  expect_identical(years$n[years$component == "total"], c(1L, 1L, 1L, 1L, 2L, 2L))
  out <- capture.output(print(by_review))
  expect_match(out[2], "total = analysis + selection + recency", fixed = TRUE)
  expect_match(out, "analysis  = S(published)  - S(recomputed)", fixed = TRUE, all = FALSE)
  expect_match(out, "positive values", all = FALSE)
  expect_match(out, "favor the first-named forecaster", all = FALSE)

  ex <- example_sheets()
  s <- ex$samples
  s$method <- rep(c("old", "new"), 6)
  moderated <- fit_example(s, moderators = "method", tau = .05, paper_cor = 0)
  m <- qtp_decompose(moderated, "method")
  expect_identical(unique(m$group), c("new", "old"))
  expect_identical(sum(m$n[m$component == "total"]), 8L)
  expect_error(qtp_decompose(fit, "nonsense"), "Column 'nonsense' not found in fit\\$rows")
  expect_error(qtp_decompose(fit, c("a", "b")), "by must be a single string")
  none <- fit_example(s[names(s) != "pooled_in"], membership = FALSE, tau = .05)
  expect_error(qtp_decompose(none), paste0("No review-sample pair can be decomposed: of the 8 ",
                                           "review-sample pair\\(s\\) scored after the cutoff, 8 ",
                                           "lack a recomputed forecast"))
  late <- fit_example(reviews = transform(ex$reviews, year = 2028, cutoff_year = 2028),
                      tau = .05, holdout = "outside")
  expect_error(qtp_decompose(late), paste0("no review \\(as opposed to a theory value\\) is ",
                                           "scored on a sample published after its cutoff ",
                                           "year with holdout = 'outside'"))
})

test_that("the membership grid shows each sample's status for each review", {
  fit <- fit_example(tau = .05)
  grid <- qtp_membership(fit)
  expect_identical(names(grid), c("relation", "sample_id", "paper_id", "year", "R1", "R2"))
  expect_identical(grid$sample_id, paste0("s", 1:12))
  expect_identical(grid$R1, rep(c("P", "R*"), each = 6))
  expect_identical(grid$R2, c("P", "S", "P", "P", "P", "S", "P", "P", "P", "P", "R*", "R*"))
  outside <- qtp_membership(fit_example(plus_s13(), tau = .05, holdout = "outside"))
  expect_identical(outside$R1[outside$sample_id == "s13"], "M*")
  expect_identical(outside$R2[outside$sample_id == "s13"], "M*")
  none <- qtp_membership(fit_example(tau = .05, holdout = "none"))
  expect_identical(none$R2[1:2], c("P*", "S*"))
  cutoff <- function(first, holdout) {
    rv <- example_sheets()$reviews
    rv$cutoff_year[1] <- first
    grid <- qtp_membership(fit_example(plus_s13(), rv, tau = .05, holdout = holdout))
    grid$R1[grid$sample_id == "s13"]
  }
  expect_identical(cutoff(2015, "outside"), "C*")
  expect_identical(cutoff(2015, "after_cutoff"), "C")
  expect_identical(cutoff(2014, "after_cutoff"), "A*")
  expect_identical(cutoff(2014, "after_review"), "A")

  two <- two_relations()
  grid <- qtp_membership(two)
  expect_identical(grid$relation, rep(c("att_beh", "att_int"), c(5, 12)))
  expect_identical(grid$R1[1:5], c("P", "P", "M", "R*", "R*"))
  expect_identical(grid$R2[1:5], rep("-", 5))
  only <- qtp_membership(two, "att_beh")
  expect_identical(names(only), c("relation", "sample_id", "paper_id", "year", "R1"))
  expect_identical(nrow(only), 5L)
  expect_error(qtp_membership(two, "att-beh"), "'att-beh' \\(did you mean 'att_beh'\\?\\)")
  expect_error(qtp_membership(two, 1), "relation must be NULL or a character vector")
  expect_error(qtp_membership(suppressWarnings(qtp(small_program(), commitment = "provided"))),
               "Supply a fit returned by qtp_reviews\\(\\)")
  # A review named like an identification column keeps the grid intact.
  rv <- example_sheets()$reviews
  rv$review_id[1] <- "year"
  s <- example_sheets()$samples
  s$pooled_in <- gsub("R1", "year", s$pooled_in)
  odd <- qtp_membership(fit_example(s, rv, tau = .05))
  expect_identical(names(odd)[4:6], c("year", "year (review)", "R2"))
  expect_identical(odd$year, s$year)
})

test_that("review diagnostics describe membership, commitments and scoring", {
  fit <- fit_example(tau = .05)
  diag <- qtp_diagnostics(fit)
  expect_identical(names(diag), c(
    "review_id", "relation", "kind", "year", "cutoff_year", "cutoff_supplied", "k",
    "members_in_data", "coverage", "tau_star", "tau_star_source", "h_published", "g_published",
    "rec_estimate", "discrepancy", "discrepancy_se_units", "n_pooled", "n_same_paper",
    "n_missed", "n_retrodiction", "n_cutoff_year", "n_after_cutoff", "n_after_review",
    "members_after_cutoff", "members_after_review", "candidate_unrecorded", "included",
    "scored", "scored_papers", "no_reference", "commitment_status", "tau", "tau_fallback",
    "paper_cor"))
  expect_identical(diag$review_id, c("R1", "R2"))
  expect_identical(diag$candidate_unrecorded, c("", "s2;s6"))
  expect_identical(diag$n_same_paper, c(0L, 2L))
  expect_identical(diag$scored, c(6L, 2L))
  expect_identical(diag$no_reference, c(0L, 0L))
  expect_identical(diag$tau, c(.05, .05))
  expect_identical(diag$tau_fallback, c(0L, 0L))
  expect_identical(diag$paper_cor, c(1, 1))
  expect_identical(diag$commitment_status, c("ok", "ok"))
  shared <- setdiff(intersect(names(fit$reviews), names(diag)), "tau")
  expect_identical(diag[shared], fit$reviews[shared])
  expect_identical(qtp_diagnostics(fit_example(plus_s13(), tau = .05))$candidate_unrecorded,
                   c("s13", "s2;s13;s6"))
  # Members published after the cutoff (in press) or after the review.
  s <- example_sheets()$samples
  s$pooled_in[7:8] <- c("R1;R2", "R1;R2")
  late <- qtp_diagnostics(fit_example(s, transform(example_sheets()$reviews,
                                                   cutoff_year = c(2019, 2026)), tau = .05))
  expect_identical(late$members_after_cutoff, c(0L, 0L))
  expect_identical(late$members_after_review, c(2L, 0L))
  late <- qtp_diagnostics(fit_example(s, transform(example_sheets()$reviews,
                                                   cutoff_year = c(2018, 2026)), tau = .05))
  expect_identical(late$members_after_cutoff, c(2L, 0L))
  expect_identical(late$members_after_review, c(2L, 0L))
  none <- qtp_diagnostics(fit_example(tau = .05, reference = "none"))
  expect_identical(none$no_reference, c(NA_integer_, NA_integer_))
  outside <- qtp_diagnostics(fit_example(plus_s13(), tau = .05, holdout = "outside"))
  expect_identical(outside$no_reference, c(1L, 1L))
  # qtp() fits keep their own diagnostics.
  expect_true("founder_status" %in% names(qtp_diagnostics(suppressWarnings(
    qtp(small_program(), commitment = "provided")))))
})

test_that("review sensitivity re-flags rows without refitting (test 27)", {
  ex <- example_sheets()
  fit <- fit_example(plus_s13(), tau = .05)
  sens <- qtp_sensitivity(fit)
  expect_identical(nrow(sens), 8L)
  expect_identical(sens$holdout,
                   rep(c("after_cutoff", "after_review", "outside", "none"), each = 2))
  expect_identical(sens$commitment, rep(c("published", "recomputed"), 4))
  expect_identical(names(sens), c("holdout", "commitment", names(qtp_aggregate(fit))))
  expect_identical(sens$included, c(8L, 8L, 8L, 8L, 10L, 10L, 26L, 26L))
  for (i in seq_len(8)) {
    refit <- fit_example(plus_s13(), tau = .05, holdout = sens$holdout[i],
                         commitment = sens$commitment[i])
    expect_identical(sens[i, -(1:2)], `rownames<-`(qtp_aggregate(refit), i),
                     label = paste(sens$holdout[i], sens$commitment[i]))
  }
  # Theory values and a review without members in the data.
  s <- ex$samples
  s$pooled_in <- sub("^;", "", gsub("R1;?", "", s$pooled_in))
  partial <- fit_example(s, plus_theory(), tau = .05)
  sens <- qtp_sensitivity(partial)
  refit <- fit_example(s, plus_theory(), tau = .05, commitment = "recomputed", holdout = "none")
  expect_identical(sens[8, -(1:2)], `rownames<-`(qtp_aggregate(refit), 8L))
  no_members <- fit_example(s[names(s) != "pooled_in"], membership = FALSE, tau = .05)
  sens <- qtp_sensitivity(no_members)
  expect_identical(sens$accuracy_n[sens$commitment == "recomputed"], rep(0L, 4))
  expect_true(all(is.na(sens$mean_crps[sens$commitment == "recomputed"])))
  expect_error(qtp_sensitivity(fit, thresholds = .1), "no further sensitivity settings")
})

test_that("the inherited fit functions work on review fits (test 27)", {
  fit <- fit_example(tau = .05)
  expect_identical(qtp_aggregate(fit)$accuracy_n, 8L)
  expect_identical(qtp_aggregate(fit, "relation")$group, "att_int")
  expect_identical(attr(qtp_trajectory(fit), "score"), "skill_crps")
  expect_identical(attr(qtp_trajectory(fit, "log_score"), "score"), "log_score")
  expect_s3_class(summary(fit), "qtp_review_summary")
  expect_output(print(fit), "^<qtp_review_fit>")
  expect_output(print(summary(fit)), "^Review checkpoints")
  expect_output(print(qtp_decompose(fit)), "^Skill of the published reviews")
  expect_s3_class(qtp_decompose(fit), "qtp_decomposition")
  expect_s3_class(qtp_membership(fit), "data.frame")
  expect_identical(nrow(qtp_diagnostics(fit)), 2L)
  expect_identical(nrow(qtp_sensitivity(fit)), 8L)
  expect_error(summary.qtp_review_fit(suppressWarnings(qtp(small_program(), commitment = "provided"))),
               "qtp_reviews\\(\\)")
  expect_error(qtp_decompose(list()), "Supply a fit returned by qtp_reviews\\(\\)")
})

test_that("summaries, prints and tables of review fits never draw random numbers", {
  fit <- fit_example(reviews = plus_theory(), tau = .05)
  set.seed(42)
  before <- .Random.seed
  invisible(capture.output({
    print(fit)
    print(summary(fit))
    print(summary(fit, weight = "samples"))
    print(qtp_decompose(fit))
    print(qtp_membership(fit))
    print(qtp_diagnostics(fit))
    print(qtp_sensitivity(fit))
  }))
  expect_identical(.Random.seed, before)
})

test_that("review fits plot checkpoints, accuracy and calibration", {
  skip_if_not_installed("ggplot2")
  fit <- fit_example(tau = .05)
  for (type in c("checkpoints", "accuracy", "calibration")) {
    p <- plot(fit, type = type)
    expect_s3_class(p, "ggplot")
    expect_no_error(ggplot2::ggplot_build(p))
  }
  expect_identical(nrow(ggplot2::ggplot_build(plot(fit, type = "calibration"))$data[[2]]), 8L)
  checkpoints <- ggplot2::ggplot_build(plot(fit))
  expect_identical(nrow(checkpoints$data[[1]]), 2L)
  accuracy <- ggplot2::ggplot_build(plot(fit, type = "accuracy"))
  expect_identical(nrow(accuracy$data[[2]]), 8L)
  expect_s3_class(plot(fit, type = "accuracy", score = "crps"), "ggplot")
  expect_error(plot(fit, type = "accuracy", score = "signed_scaled"), "score must be one of")
  expect_error(plot(fit, type = "trajectory"), "should be one of")
  theory <- fit_example(reviews = plus_theory(), tau = .05)
  for (type in c("checkpoints", "accuracy"))
    expect_no_error(ggplot2::ggplot_build(plot(theory, type = type)))
  for (type in c("checkpoints", "accuracy"))
    expect_no_error(ggplot2::ggplot_build(plot(two_relations(), type = type)))
  none <- fit_example(tau = .05, reference = "none")
  expect_no_error(ggplot2::ggplot_build(plot(none, type = "accuracy")))
  expect_error(plot(none, type = "accuracy", score = "skill_crps"), "reference = 'none'")
})

test_that("the names of the reviews stand apart above the data", {
  skip_if_not_installed("ggplot2")
  points <- data.frame(relation = "r", year = c(1990, 2010), lower = 0, upper = 1)
  lines <- data.frame(relation = "r", review_id = c("First2000", "Second2001", "Third2001", "Last2009"),
                      start = c(2000, 2001, 2001, 2009), end = 2010, cutoff = 1999, lower = .2, upper = .8)
  out <- place_labels(lines, points)
  expect_equal(out$label_end, lines$start + 20 * .015 * (nchar(lines$review_id) + 1))
  # Each name is higher than the later reviews that start within its width
  expect_equal(out$label_y, 1 + .065 * c(3, 1, 2, 1))
  expect_true(all(out$top == 1 + .4 * .065))
  # Without another review in the way every name is on the first line, in each panel
  far <- place_labels(transform(lines[c(1, 4), ], relation = c("r", "s")), rbind(points, transform(points, relation = "s", upper = 3)))
  expect_equal(far$label_y, c(1 + .065, 3 + 3 * .065))
  fit <- fit_example(tau = .05)
  built <- plot(fit)
  text <- Filter(function(l) inherits(l$geom, "GeomText"), built$layers)[[1]]$data
  expect_identical(text$review_id, fit$reviews$review_id)
  expect_true(all(text$label_y > max(fit$samples$estimate + 1.96 * fit$samples$se)))
})
