# Spec tests 7-13 and 17-20 for qtp_reviews(). The expected values were
# computed by the prototype of the specification; unless stated, fits use
# tau = .05 on the bundled hypothetical example.

# The bundled example sheets, read once.
review_example <- local({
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

review_fit <- function(samples = NULL, reviews = NULL, ...) {
  ex <- review_example()
  if (is.null(samples)) samples <- ex$samples
  if (is.null(reviews)) reviews <- ex$reviews
  suppressWarnings(qtp_reviews(samples, reviews, ...))
}

# The example plus s13, an unpooled sample published in 2015.
with_s13 <- function(samples = review_example()$samples) {
  rbind(samples, data.frame(sample_id = "s13", paper_id = "P13", relation = "att_int",
                            year = 2015, estimate = .26, se = .07, pooled_in = NA,
                            metric = "fisher_z", notes = NA))
}

review_rows <- function(fit, review, sample = NULL) {
  d <- fit$rows[fit$rows$review_id == review, ]
  if (is.null(sample)) d else d[d$sample_id == sample, ]
}

included_counts <- function(fit) {
  vapply(c("R1", "R2"), function(r) sum(review_rows(fit, r)$included), integer(1))
}

test_that("each sample gets its status relative to each review (test 7)", {
  fit <- review_fit(tau = .05)
  r1 <- review_rows(fit, "R1")
  r2 <- review_rows(fit, "R2")
  expect_identical(r1$sample_id, paste0("s", 1:12))
  expect_identical(r1$status, rep(c("pooled", "after_review"), each = 6))
  expect_identical(r2$status, c("pooled", "same_paper", "pooled", "pooled", "pooled", "same_paper",
                                rep("pooled", 4), "after_review", "after_review"))
  expected <- list(after_cutoff = c(6L, 2L), after_review = c(6L, 2L), outside = c(6L, 2L),
                   none = c(12L, 12L))
  for (h in names(expected))
    expect_identical(unname(included_counts(review_fit(tau = .05, holdout = h))), expected[[h]],
                     label = h)
  extra <- review_fit(with_s13(), tau = .05, holdout = "outside")
  expect_identical(extra$rows$status[extra$rows$sample_id == "s13"], c("missed", "missed"))
  expect_identical(unname(included_counts(extra)), c(7L, 3L))
  expect_identical(fit$reviews$n_pooled, c(6L, 8L))
  expect_identical(fit$reviews$n_same_paper, c(0L, 2L))
  expect_identical(fit$reviews$n_after_review, c(6L, 2L))
  expect_identical(fit$reviews$scored_papers, c(6L, 2L))
})

test_that("published commitments carry the heterogeneity of their weights (test 8)", {
  fit <- review_fit(tau = .05, paper_cor = 0)
  rv <- fit$reviews
  expect_equal(rv$h_published, c(.1564436, .1186153), tolerance = 1e-6)
  expect_equal(rv$g_published[1], .1044824, tolerance = 1e-6)
  expect_identical(rv$g_published[2], 0)
  expect_identical(rv$tau_star_source, c("published", "published"))
  expect_equal(unique(review_rows(fit, "R1")$commitment_sd), .03226142, tolerance = 1e-6)
  expect_equal(unique(review_rows(fit, "R2")$commitment_sd), .02428548, tolerance = 1e-6)
  s7 <- review_rows(fit, "R1", "s7")
  expect_equal(s7$pred_sd, .07772258, tolerance = 1e-6)
  expect_equal(s7$crps, .04174299, tolerance = 1e-6)
  expect_equal(s7$log_score, 1.2300955, tolerance = 1e-6)
  expect_identical(s7$delta, .27)
  expect_identical(s7$delta_se, .03)
  expect_identical(s7$anchor_type, "published_review")
  # u^2 = max(0, SE^2 - tau*^2 h) + tau^2 h with paper_cor = 0
  h <- rv$h_published[1]
  expect_equal(s7$commitment_sd^2, .03^2 - .04^2 * h + .05^2 * h, tolerance = 1e-12)

  default <- review_fit(tau = .05)
  expect_identical(default$paper_cor_used, c(att_int = 1))
  expect_identical(default$tau_gen, c(att_int = .05))
  expect_equal(unique(review_rows(default, "R1")$commitment_sd), .03608331, tolerance = 1e-6)
  s7 <- review_rows(default, "R1", "s7")
  expect_equal(s7$pred_sd, .07938517, tolerance = 1e-6)
  expect_equal(s7$crps, .04169680, tolerance = 1e-6)
})

test_that("a missing review tau is back-solved from the published SE (test 9)", {
  ex <- review_example()
  ex$reviews$tau <- NA
  expect_warning(fit <- qtp_reviews(ex$samples, ex$reviews, tau = .05, paper_cor = 0),
                 "tau was back-solved from the published SE for 2 random-effects review")
  rv <- fit$reviews
  expect_identical(rv$tau_star_source, c("back-solved", "back-solved"))
  expect_equal(rv$tau_star, c(.04288583, .01174629), tolerance = 1e-6)
  expect_equal(rv$h_published, c(.1555437, .1217580), tolerance = 1e-6)
  expect_equal(unique(review_rows(fit, "R1")$commitment_sd), .03166677, tolerance = 1e-6)
  expect_equal(unique(review_rows(fit, "R2")$commitment_sd), .02622204, tolerance = 1e-6)
  # The back-solved tau reproduces the published SE from the members.
  members <- fit$samples$se[1:6]
  expect_equal(6 / (7 * sum(1 / (members^2 + rv$tau_star[1]^2))), .03^2, tolerance = 1e-10)
  ex$reviews$se[2] <- .001
  small <- review_fit(ex$samples, ex$reviews, tau = .05, paper_cor = 0)
  expect_identical(small$reviews$tau_star[2], 0)
  expect_match(small$issues, "SE smaller than the fixed-effect SE of their members", all = FALSE)
})

test_that("recomputed commitments pool the members in the data (test 10)", {
  for (pc in list(0, "estimate")) {
    fit <- review_fit(tau = .05, paper_cor = pc, commitment = "recomputed")
    s7 <- review_rows(fit, "R1", "s7")
    expect_equal(s7$delta, .2684141, tolerance = 1e-6)
    expect_equal(s7$commitment_sd, if (identical(pc, 0)) .03419201 else .03830190, tolerance = 1e-6)
    expect_identical(s7$commitment_sd, s7$cum_sd)
    expect_identical(s7$skill_crps, 0)
    expect_identical(s7$skill_log, 0)
    expect_identical(s7$anchor_type, "recomputed_review")
    expect_equal(fit$reviews$rec_estimate[1], .2684141, tolerance = 1e-6)
  }
  d <- data.frame(sample_id = c("a", "b", "c", "d"), relation = "r", year = c(2000, 2001, 2002, 2005),
                  estimate = c(.2, .4, .3, .25), se = c(.05, .1, .08, .06),
                  pooled_in = c("F", "F", "F", NA))
  w <- 1 / c(.05, .1, .08)^2
  fixed <- data.frame(review_id = "F", relation = "r", year = 2003, cutoff_year = 2003,
                      estimate = sum(w * c(.2, .4, .3)) / sum(w), se = sqrt(1 / sum(w)), k = 3,
                      model = "fixed")
  rec <- suppressWarnings(qtp_reviews(d, fixed, tau = .1, commitment = "recomputed"))
  x <- rec$rows[rec$rows$sample_id == "d", ]
  expect_equal(x$delta, .2842912, tolerance = 1e-6)
  expect_equal(x$commitment_sd, .07236208, tolerance = 1e-6)
  expect_identical(x$skill_crps, 0)
  pub <- suppressWarnings(qtp_reviews(d, fixed, tau = .1))
  x <- pub$rows[pub$rows$sample_id == "d", ]
  expect_equal(x$delta, .2542857, tolerance = 1e-6)
  expect_equal(x$delta_se, .039036, tolerance = 1e-6)
  expect_equal(x$commitment_sd, .07770518, tolerance = 1e-6)
  sandwich <- sqrt(sum(w^2 * (c(.05, .1, .08)^2 + .1^2)) / sum(w)^2)
  expect_equal(x$commitment_sd, sandwich, tolerance = 1e-12)
  expect_identical(pub$reviews$tau_star_source, "fixed")
})

test_that("a one-sample review forecasts with its SE plus tau (test 11)", {
  d <- data.frame(sample_id = c("x", "y"), relation = "r", year = c(2000, 2002),
                  estimate = c(.3, .1), se = c(.1, .1), pooled_in = c("A", NA))
  rv <- data.frame(review_id = "A", relation = "r", year = 2001, cutoff_year = 2001, estimate = .3,
                   se = .1, k = 1)
  expect_warning(fit <- qtp_reviews(d, rv, tau = .2), "pooled a single sample \\(k = 1\\)")
  y <- fit$rows[fit$rows$sample_id == "y", ]
  expect_equal(y$commitment_sd, .2236068, tolerance = 1e-6)
  expect_equal(y$commitment_sd, y$cum_sd, tolerance = 1e-12)
  expect_equal(y$skill_crps, 0, tolerance = 1e-12)
  expect_equal(y$skill_log, 0, tolerance = 1e-12)
  expect_identical(fit$reviews$tau_star_source, "k = 1")
  expect_identical(fit$reviews$h_published, 1)
})

test_that("h and g never exceed what a pool of k samples reaches when the data hold more than k", {
  ex <- review_example()
  # k = 1 but six members of R1 in the data: still SE^2 + tau^2.
  rv <- ex$reviews
  rv$k[1] <- 1
  fit <- review_fit(reviews = rv, tau = .05, paper_cor = 0)
  expect_identical(fit$reviews$tau_star_source[1], "k = 1")
  expect_identical(c(fit$reviews$h_published[1], fit$reviews$g_published[1]), c(1, 0))
  expect_equal(unique(review_rows(fit, "R1")$commitment_sd), sqrt(.03^2 + .05^2),
               tolerance = 1e-12)
  expect_match(fit$issues, "pooled a single sample \\(k = 1\\).*: 'R1'", all = FALSE)
  # k = 1 with membership by paper: paper P2 expands to two samples (s2, s3).
  samples <- ex$samples
  samples$pooled_in <- ifelse(grepl("R2", samples$pooled_in), "R2", "")
  rv$se[1] <- .08
  membership <- data.frame(review_id = "R1", paper_id = "P2")
  for (pc in c(0, .5)) {
    fit <- review_fit(samples, rv, membership, tau = .05, paper_cor = pc)
    expect_identical(fit$reviews$members_in_data[1], 2L)
    expect_identical(c(fit$reviews$h_published[1], fit$reviews$g_published[1]), c(1, 0))
    expect_equal(unique(review_rows(fit, "R1")$commitment_sd), sqrt(.08^2 + .05^2),
                 tolerance = 1e-12)
    expect_equal(fit$linear$att_int$reviews$R1$published$U, .08^2 + .05^2, tolerance = 1e-12)
  }
  # k = 2 with three members of unequal SE: h was 1.20 before the cap.
  s <- data.frame(sample_id = paste0("t", 1:5), paper_id = paste0("Q", 1:5), relation = "a",
                  year = c(2000, 2001, 2002, 2010, 2011), estimate = c(.2, .3, .25, .22, .28),
                  se = c(.01, .2, .2, .05, .05), pooled_in = c("A", "A", "A", "", ""))
  two <- data.frame(review_id = "A", relation = "a", year = 2005, cutoff_year = 2005,
                    estimate = .2, se = .02, tau = .05, k = 2)
  fit <- suppressWarnings(qtp_reviews(s, two, tau = .05, paper_cor = 0))
  expect_identical(c(fit$reviews$h_published, fit$reviews$g_published), c(1, 0))
  # u^2 = max(0, SE^2 - tau*^2 h) + tau^2 h = 0 + .05^2 with h = 1
  expect_equal(unique(fit$rows$commitment_sd[fit$rows$included]), .05, tolerance = 1e-12)
  # The cap never binds when m <= k: k = 3 gives the uncapped m / k factor.
  two$k <- 3
  fit <- suppressWarnings(qtp_reviews(s, two, tau = .05, paper_cor = 0))
  w <- 1 / (c(.01, .2, .2)^2 + .05^2)
  expect_equal(fit$reviews$h_published, sum(w^2) / sum(w)^2, tolerance = 1e-12)
})

test_that("the cumulative reference counts each sample once (test 12)", {
  zero <- review_fit(tau = .05, paper_cor = 0)
  s <- zero$samples
  expect_equal(s$cum_delta[s$sample_id == "s11"], .2377280, tolerance = 1e-6)
  expect_equal(s$cum_sd[s$sample_id == "s11"], .02536378, tolerance = 1e-6)
  expect_equal(review_example()$samples$sample_id, s$sample_id)
  ref <- qtpR:::reference_forecast(s$year, s$estimate, s$se, s$relation, s$tau)
  expect_equal(s$cum_delta, ref$ref_delta)
  expect_equal(s$cum_sd, ref$ref_delta_se)
  expect_identical(s$tau, rep(.05, 12))
  expect_identical(s$tau_source, rep("supplied", 12))
  r1 <- review_rows(zero, "R1")
  expect_identical(r1$cum_delta, s$cum_delta)
  expect_identical(r1$ref_delta[7:12], s$cum_delta[7:12])
  expect_identical(r1$ref_status, rep(c("in_sample", "ok"), each = 6))
  default <- review_fit(tau = .05)
  expect_equal(default$samples$cum_sd[11], .02708392, tolerance = 1e-6)
  expect_identical(default$samples$cum_delta, s$cum_delta)
})

test_that("the available reference is what the review could have pooled (test 13)", {
  fit <- review_fit(with_s13(), tau = .05, holdout = "outside", reference = "available",
                    paper_cor = 0)
  s13 <- fit$rows[fit$rows$sample_id == "s13", ]
  expect_identical(s13$ref_status, c("ok", "ok"))
  expect_equal(s13$ref_delta[s13$review_id == "R2"], .2377280, tolerance = 1e-6)
  expect_equal(s13$ref_delta_se[s13$review_id == "R2"], .02536378, tolerance = 1e-6)
  expect_equal(s13$skill_crps[s13$review_id == "R2"], -.008610678, tolerance = 1e-6)
  expect_equal(s13$ref_delta[s13$review_id == "R1"], .2684141, tolerance = 1e-6)
  expect_identical(fit$rows$ref_delta, ifelse(fit$rows$ref_status == "ok", fit$rows$avail_delta,
                                              NA_real_))
  cumulative <- review_fit(with_s13(), tau = .05, holdout = "outside", paper_cor = 0)
  s13 <- cumulative$rows[cumulative$rows$sample_id == "s13", ]
  expect_identical(s13$included, c(TRUE, TRUE))
  expect_identical(s13$ref_status, c("not_comparable", "not_comparable"))
  expect_identical(s13$skill_crps, c(NA_real_, NA_real_))
  expect_match(cumulative$issues, "2 not_comparable", all = FALSE)
  none <- review_fit(tau = .05, reference = "none")
  expect_true(all(is.na(none$rows$ref_status)))
  expect_true(all(is.na(none$rows$skill_crps)))
  expect_false(anyNA(none$rows$cum_crps[none$rows$sample_id != "s1"]))
})

test_that("the default tau estimate is used and reported (test 17)", {
  ex <- review_example()
  expect_warning(fit <- qtp_reviews(ex$samples, ex$reviews), "tau was estimated as 0")
  expect_identical(unique(fit$rows$tau), 0)
  expect_identical(fit$tau_gen, c(att_int = 0))
  expect_identical(fit$paper_cor_used, c(att_int = 0))
  expect_identical(fit$tau, "relation")
  expect_false(any(grepl("paper_cor", fit$issues)))
  prequential <- review_fit(tau = "prequential")
  expect_identical(prequential$rows$tau_source[1], "none (0)")
  expect_false(anyNA(prequential$rows$crps[prequential$rows$included]))
  expect_error(review_fit(tau = "own"), "tau must be 'prequential', 'relation'")
})

test_that("results do not depend on the order of the rows (test 18)", {
  ex <- review_example()
  fit <- review_fit(tau = .05)
  set.seed(3)
  shuffled <- review_fit(ex$samples[sample(12), ], ex$reviews[2:1, ], tau = .05)
  key <- function(d) d[order(d$review_id, d$sample_id), ]
  expect_identical(key(shuffled$rows), key(fit$rows))
  expect_identical(shuffled$rows, fit$rows)
  expect_identical(shuffled$reviews, fit$reviews)
  expect_identical(shuffled$linear, fit$linear)
  expect_identical(shuffled$membership, fit$membership)
  expect_identical(shuffled$issues, fit$issues)
})

test_that("invalid sheets stop with the review IDs and rows (test 19)", {
  ex <- review_example()
  stop_with <- function(samples = ex$samples, reviews = ex$reviews, pattern, ...) {
    expect_error(qtp_reviews(samples, reviews, tau = .05, ...), pattern, fixed = TRUE)
  }
  rv <- ex$reviews[c(1, 2, 1), ]
  stop_with(reviews = rv, pattern = "reviews repeats 'R1' for relation att_int (rows 1, 3)")
  rv <- ex$reviews
  rv$cutoff_year[2] <- 2027
  stop_with(reviews = rv, pattern = paste("cutoff_year (the last year searched) cannot be later",
                                          "than year (the publication year): 'R2' (row 2)"))
  rv <- ex$reviews
  rv$metric[1] <- "r"
  stop_with(reviews = rv, pattern = paste("Relation 'att_int' mixes effect metrics: the samples",
                                          "use fisher_z but the reviews use 'R1: r' (row 1)"))
  # Also when the samples state no metric
  rv$metric[2] <- "fisher_z"
  stop_with(samples = ex$samples[names(ex$samples) != "metric"], reviews = rv,
            pattern = "Relation 'att_int' mixes effect metrics: the reviews use 'R1: r' (row 1), 'R2: fisher_z' (row 2)")
  rv <- ex$reviews
  rv$model[2] <- "hksj"
  stop_with(reviews = rv, pattern = paste("model must be random, fixed, other or blank (blank",
                                          "means random): 'R2' (row 2, model 'hksj')"))
  rv <- ex$reviews
  rv$kind[1] <- "theory-based"
  stop_with(reviews = rv, pattern = "kind must be review, theory or blank")
  rv <- ex$reviews
  rv$se[1] <- -.01
  stop_with(reviews = rv, pattern = paste("se must be zero or positive (0 marks an exact theory",
                                          "value): 'R1' (row 1)"))
  rv$se[1] <- .03
  rv$k[2] <- 2.5
  stop_with(reviews = rv, pattern = paste("k (the number of samples pooled) must be a positive",
                                          "whole number: 'R2' (row 2)"))
  rv <- ex$reviews
  rv$review_id[2] <- "R2;R3"
  stop_with(reviews = rv, pattern = "review_id cannot contain ';'")
  stop_with(reviews = ex$reviews[c("review_id", "estimate")],
            pattern = paste("reviews is missing column(s): relation, year. See",
                            "qtp_template(type = \"reviews\")"))
  no_pooled_in <- ex$samples[names(ex$samples) != "pooled_in"]
  stop_with(no_pooled_in, pattern = paste("No membership information: add a pooled_in column,",
                                          "supply membership =, or set membership = FALSE"))
  stop_with(pattern = "paper_cor must be 'estimate' or a single number between 0 and 1",
            paper_cor = 2)
  stop_with(pattern = "effect_cor must be a single number between 0 and 1", effect_cor = "high")
  stop_with(pattern = "membership must be NULL", membership = "R1")
  stop_with(no_pooled_in, pattern = "commitment = 'recomputed' pools each review's members in",
            membership = FALSE, commitment = "recomputed")
  late <- ex$reviews
  late$year <- late$cutoff_year <- c(2030, 2031)
  stop_with(reviews = late, pattern = paste("No review-sample pair can be scored with holdout =",
                                            "'after_cutoff'. Excluded review-sample pairs: 14 pooled,",
                                            "2 same paper, 8 missed"))
  stop_with(reviews = late,
            pattern = "use holdout = 'outside' to score samples the reviews did not pool")

  # membership = FALSE declares that nothing was pooled.
  expect_warning(none <- qtp_reviews(no_pooled_in, ex$reviews, membership = FALSE, tau = .05),
                 "2 review\\(s\\) have no members in the data")
  expect_identical(none$reviews$members_in_data, c(0L, 0L))
  expect_identical(none$reviews$commitment_status, c("ok", "ok"))
  expect_true(all(is.na(none$reviews$rec_estimate)))
  expect_identical(review_rows(none, "R1")$status, rep(c("missed", "after_review"), each = 6))
  expect_identical(nrow(none$membership), 0L)
  # A review without members in the data cannot be recomputed.
  samples <- ex$samples
  samples$pooled_in <- sub("^;", "", gsub("R1;?", "", samples$pooled_in))
  partial <- review_fit(samples, commitment = "recomputed", tau = .05)
  expect_identical(partial$reviews$commitment_status, c("no_members_in_data", "ok"))
  expect_false(any(review_rows(partial, "R1")$included))
  expect_true(all(is.na(review_rows(partial, "R1")$delta)))
})

test_that("problems that do not stop the fit are collected as issues (test 20)", {
  ex <- review_example()
  fit <- review_fit(tau = .05)
  expect_length(fit$issues, 3L)
  expect_match(fit$issues[1], paste0("Partial coverage .*R1: 6 of 7 members in the data; R2: 8 of 9 ",
                                     "members in the data \\(earlier unpooled samples s2, s6: if R2 ",
                                     "pooled them, add R2 to their pooled_in\\)"))
  expect_match(fit$issues[2], "paper_cor was estimated from fewer than 5 papers .*att_int: 1.00 from 2")
  expect_match(fit$issues[3], "scored on fewer than 10 papers \\(att_int: 6\\)")
  expect_warning(qtp_reviews(ex$samples, ex$reviews, tau = .05),
                 paste0("^qtp_reviews\\(\\) found 3 issue\\(s\\) to review ",
                        "\\(see qtp_diagnostics\\(fit\\)\\):\n\\* "))
  extra <- review_fit(with_s13(), tau = .05)
  expect_match(extra$issues[1], "R1: 6 of 7 members in the data \\(earlier unpooled samples s13:")

  s <- ex$samples
  s$pooled_in[1] <- "R1;R2;R3"
  s$pooled_in[2] <- "r1"
  s <- rbind(s, transform(s[1, ], sample_id = "s1b", pooled_in = NA))
  rv <- rbind(ex$reviews, transform(ex$reviews[1, ], review_id = "R3", relation = "att-int"),
              transform(ex$reviews[2, ], review_id = "R4", year = 2028, cutoff_year = 2028,
                        estimate = NA))
  rv$cutoff_year[1] <- NA
  rv$corrected[1] <- "TRUE"
  issues <- review_fit(s, rv, tau = .05)$issues
  expected <- c(
    paste0("2 review ID\\(s\\) in pooled_in or membership have no row in reviews for that ",
           "relation and were ignored: 'R3' for relation att_int \\(pooled_in of s1\\), 'r1' ",
           "\\(pooled_in of s2; did you mean 'R1'\\?\\)"),
    paste0("1 relation\\(s\\) of the reviews have no samples, so their reviews were not ",
           "scored: 'att-int' \\(did you mean 'att_int'\\?\\)"),
    "cutoff_year is blank for 1 review\\(s\\), so their publication year was used .*: 'R1'",
    "review\\(s\\) report artifact-corrected estimates \\(corrected = TRUE\\).*'R1'",
    paste0("1 review\\(s\\) have no published estimate or SE, and no members with an estimate ",
           "and SE in the data, and were not scored: 'R4'"),
    paste0("1 group\\(s\\) of samples share relation, paper, year, estimate and se and may be ",
           "duplicates \\(give one cohort one sample_id\\): 's1', 's1b' \\(att_int\\)"))
  for (pattern in expected) expect_match(issues, pattern, all = FALSE)

  # A review dated after the last sample has nothing to forecast.
  rv <- rbind(ex$reviews, transform(ex$reviews[2, ], review_id = "R3", year = 2028,
                                    cutoff_year = 2028, k = 12))
  issues <- review_fit(reviews = rv, tau = .05)$issues
  expect_match(issues, "no sample that can be scored with holdout = 'after_cutoff': 'R3'", all = FALSE)
  expect_match(issues, "1 review\\(s\\) have no members in the data", all = FALSE)

  # Membership sheets: papers are expanded, unknown samples are reported.
  samples <- ex$samples
  samples$pooled_in <- NA
  membership <- data.frame(review_id = c("R1", "R1", "R1", "R1", "R1", "R2", "R2"),
                           sample_id = c("s1", NA, "s4", NA, "S7x", "s1", "s3"),
                           paper_id = c(NA, "P2", NA, "P5", NA, NA, NA))
  expect_warning(fit <- qtp_reviews(samples, ex$reviews, membership, tau = .05),
                 "name a paper and were expanded")
  r1 <- fit$membership[fit$membership$review_id == "R1", ]
  expect_identical(r1$sample_id, paste0("s", 1:6))
  expect_identical(r1$via, c("membership", rep("membership (paper)", 2), "membership",
                             rep("membership (paper)", 2)))
  expect_match(fit$issues, "sample 'S7x' \\(R1; membership row 5\\)", all = FALSE)
  expect_identical(review_rows(fit, "R1")$status, rep(c("pooled", "after_review"), each = 6))
  expect_match(fit$issues, "or to membership", all = FALSE)
  both <- review_fit(ex$samples, ex$reviews, membership, tau = .05)
  expect_identical(both$membership$via[both$membership$review_id == "R2" &
                                         both$membership$sample_id == "s1"],
                   "membership;pooled_in")
  near <- data.frame(review_id = "R1", sample_id = "S1")
  near_fit <- review_fit(samples, ex$reviews, near, tau = .05)
  expect_match(near_fit$issues, "sample 'S1' \\(R1; membership row 1; did you mean 's1'\\?\\)",
               all = FALSE)
})

test_that("issues name the relation of a review that has rows for several relations", {
  s <- data.frame(sample_id = c(paste0("x", 1:7), paste0("y", 1:4)),
                  relation = rep(c("x", "y"), c(7, 4)),
                  year = c(2000, 2001, 2002, 2006, 2007, 2008, 2004, 2000, 2001, 2006, 2007),
                  estimate = c(.3, .2, .25, .3, .35, .28, .3, .5, .45, .4, .55), se = .1,
                  pooled_in = c("R1", "R1", "R1", "", "", "", "R1", "", "", "", ""))
  # R1 has all 4 members in x (x7 in press) and 0 of 2 in y.
  rv <- data.frame(review_id = "R1", relation = c("x", "y"), year = 2004, cutoff_year = 2003,
                   estimate = c(.25, .5), se = .06, tau = .05, k = c(4, 2))
  issues <- suppressWarnings(qtp_reviews(s, rv, tau = .05))$issues
  expect_match(issues, "Partial coverage .*: R1 \\(y\\): 0 of 2 members in the data \\(earlier",
               all = FALSE)
  expect_match(issues, "1 review\\(s\\) have no members in the data: .*: 'R1' \\(y\\)$", all = FALSE)
  expect_match(issues, paste0("1 member\\(s\\) were published after their review's cutoff year ",
                              ".*: 'x7' \\(R1, relation x\\)$"), all = FALSE)
  expect_false(any(grepl("R1 \\(x\\)|'R1' \\(x\\)|'R1'$|R1: ", issues)))
  # k blank: R1 pooled 1 of 3 earlier x samples and none of y; R2 (one relation) keeps its ID.
  s <- s[s$sample_id != "x7", ]
  s$pooled_in <- c("R1", "", "", "", "", "", "R2", "R2", "", "")
  rv <- data.frame(review_id = c("R1", "R1", "R2"), relation = c("x", "y", "y"), year = 2004,
                   cutoff_year = 2003, estimate = c(.25, .5, .47), se = .06, tau = .05, k = NA)
  issues <- suppressWarnings(qtp_reviews(s, rv, tau = .05))$issues
  expect_match(issues, paste0("R1 \\(x\\): k is blank, so the number of its members in the data ",
                              "was used, 1 \\(earlier unpooled samples x2, x3: if R1 pooled them, add R1 to ",
                              "their pooled_in\\); R2: k is blank"), all = FALSE)
  expect_match(issues, "have no members in the data: .*: 'R1' \\(y\\)$", all = FALSE)
  expect_match(issues, "pooled a single sample \\(k = 1\\).*: 'R1' \\(x\\)$", all = FALSE)
  expect_match(issues, "have no tau and no members .*: 'R1' \\(y\\)$", all = FALSE)
  expect_match(issues, paste0("2 review\\(s\\) without k did not pool most .*: 'R1' \\(x\\) ",
                              "\\(2 missed, 1 pooled\\), 'R1' \\(y\\) \\(2 missed, 0 pooled\\)$"),
               all = FALSE)
})

test_that("a membership entry for a sample of another relation names that relation", {
  s <- data.frame(sample_id = c("s1", "s2", "s3", "s4", "s5"), relation = c("y", "x", "x", "x", "x"),
                  year = c(2000, 2001, 2002, 2006, 2007), estimate = c(.3, .2, .25, .3, .35),
                  se = .1)
  rv <- data.frame(review_id = "R1", relation = "x", year = 2004, cutoff_year = 2003,
                   estimate = .25, se = .06, tau = .05, k = 2)
  m <- data.frame(review_id = "R1", sample_id = c("s1", "s2"), paper_id = NA)
  fit <- suppressWarnings(qtp_reviews(s, rv, m, tau = .05))
  expect_match(fit$issues, paste0("^1 membership entr\\(ies\\) name samples or papers that are not ",
                                  "in the data for the review's relation and were ignored: sample ",
                                  "'s1' \\(R1; membership row 1; in the data for relation y, not x\\)$"),
               all = FALSE)
  expect_identical(fit$reviews$members_in_data, 1L)
  # By paper (paper IDs default to the sample IDs), and with the relation in the sheet
  m <- data.frame(review_id = "R1", sample_id = c(NA, "s2"), paper_id = c("s1", NA),
                  relation = "x")
  fit <- suppressWarnings(qtp_reviews(s, rv, m, tau = .05))
  expect_match(fit$issues, "paper 's1' \\(R1; membership row 1; in the data for relation y, not x\\)",
               all = FALSE)
  # A sample in no relation still gets the near match only.
  m <- data.frame(review_id = "R1", sample_id = c("S2", "s2"))
  fit <- suppressWarnings(qtp_reviews(s, rv, m, tau = .05))
  expect_match(fit$issues, "sample 'S2' \\(R1; membership row 1; did you mean 's2'\\?\\)",
               all = FALSE)
})

test_that("theory rows have no members and are scored on retrodictions' successors", {
  ex <- review_example()
  theory <- transform(ex$reviews[1, ], review_id = "T1", year = 2015, cutoff_year = 2015,
                      estimate = .25, se = NA, tau = NA, k = NA, kind = "theory")
  rv <- rbind(ex$reviews, theory)
  s <- ex$samples
  s$pooled_in[1] <- "R1;R2;T1"
  fit <- review_fit(s, rv, tau = .05, paper_cor = 0)
  t1 <- review_rows(fit, "T1")
  expect_identical(t1$status[1:3], rep("retrodiction", 3))
  expect_identical(sum(t1$included), 9L)
  expect_equal(mean(t1$crps[t1$included]), .02928941, tolerance = 1e-6)
  expect_equal(mean(t1$skill_crps[t1$included]), .003981792, tolerance = 1e-6)
  expect_identical(unique(t1$commitment_sd), 0)
  expect_identical(unique(t1$anchor_type), "theory_derived")
  expect_match(fit$issues, "theory row\\(s\\) have a blank se, read as 0", all = FALSE)
  expect_match(fit$issues, "Theory rows have no members, so 1 membership entr", all = FALSE)
  expect_identical(fit$linear$att_int$reviews$T1$members, integer(0))
  rec <- review_fit(s, rv, tau = .05, paper_cor = 0, commitment = "recomputed")
  expect_identical(review_rows(rec, "T1")$delta, rep(.25, 12))
  expect_identical(review_rows(rec, "T1")$anchor_type, rep("theory_derived", 12))
})

test_that("review fits work with the inherited fit functions", {
  fit <- review_fit(tau = .05, paper_cor = 0)
  expect_s3_class(fit, c("qtp_review_fit", "qtp_fit"), exact = TRUE)
  expect_identical(names(fit)[1:7], c("rows", "samples", "reviews", "membership", "linear",
                                      "paper_cor_used", "tau_gen"))
  expect_identical(fit[c("commitment", "holdout", "reference", "evidence")],
                   list(commitment = "published", holdout = "after_cutoff",
                        reference = "cumulative", evidence = "none"))
  expect_identical(names(fit$rows), qtpR:::review_row_columns)
  expect_identical(fit$rows$source_id, fit$rows$paper_id)
  agg <- qtp_aggregate(fit, "review_id")
  expect_identical(agg$group, c("R1", "R2"))
  expect_identical(agg$accuracy_n, c(6L, 2L))
  expect_equal(agg$mean_crps, c(.04495353, .02246296), tolerance = 1e-6)
  expect_equal(agg$mean_log_score[1], 1.140651, tolerance = 1e-6)
  expect_equal(agg$mean_z[1], -.8863638, tolerance = 1e-6)
  expect_equal(agg$skill_crps, c(-.01136682, .008356804), tolerance = 1e-6)
  expect_equal(agg$skill_crps_se, c(.003471901, .004580399), tolerance = 1e-6)
  expect_equal(agg$skill_log, c(-.2093175, .1482945), tolerance = 1e-6)
  expect_false(any(c("signed_total", "bayes_total") %in% names(agg)))
  program <- qtp_aggregate(fit)
  expect_identical(c(program$accuracy_n, program$scored_sources), c(8L, 6L))
  expect_equal(program$mean_crps, .03933089, tolerance = 1e-6)
  expect_equal(program$skill_crps, -.006435916, tolerance = 1e-6)
  expect_equal(program$skill_crps_se, .001634898, tolerance = 1e-6)
  trajectory <- qtp_trajectory(fit)
  expect_identical(attr(trajectory, "score"), "skill_crps")
  expect_equal(utils::tail(trajectory$cumulative, 1), sum(fit$rows$skill_crps, na.rm = TRUE))
  expect_identical(attr(qtp_trajectory(fit, "crps"), "score"), "crps")
  expect_error(qtp_trajectory(fit, "signed_scaled"), "score must be one of")
  none <- review_fit(tau = .05, reference = "none")
  expect_identical(attr(qtp_trajectory(none), "score"), "crps")
  default <- review_fit(tau = .05)
  expect_equal(qtp_aggregate(default, "review_id")$skill_crps, c(-.01126522, .008404598),
               tolerance = 1e-6)
})

test_that("the fit records reviews, samples and the linear null quantities", {
  fit <- review_fit(tau = .05, paper_cor = 0)
  rv <- fit$reviews
  expect_identical(names(rv)[1:13], c("review_id", "relation", "year", "cutoff_year", "estimate",
                                      "se", "tau", "k", "model", "kind", "corrected", "metric",
                                      "label"))
  expect_identical(rv$members_in_data, c(6L, 8L))
  expect_equal(rv$coverage, c(6 / 7, 8 / 9))
  expect_identical(rv$commitment_status, c("ok", "ok"))
  expect_equal(rv$discrepancy, rv$estimate - rv$rec_estimate)
  expect_identical(rv$included, c(6L, 2L))
  expect_true(all(c("tau", "tau_source", "cum_delta", "cum_sd") %in% names(fit$samples)))
  expect_s3_class(fit$samples, "qtp_samples")
  again <- review_fit(fit$samples, tau = .05, paper_cor = 0)
  expect_identical(again$rows, fit$rows)
  lin <- fit$linear$att_int
  expect_identical(lin$sample_id, paste0("s", 1:12))
  expect_identical(lin$paper, c(1L, 2L, 2L, 3L, 4L, 4L, 5:10))
  r1 <- lin$reviews$R1
  expect_identical(r1$members, 1:6)
  expect_identical(c(r1$m, r1$k), c(6, 7))
  expect_equal(sum(r1$published$a), 1)
  expect_equal(r1$published$U, unique(review_rows(fit, "R1")$commitment_sd)^2)
  expect_equal(r1$published$Q, sum(r1$published$a^2 * (lin$se[1:6]^2 + .05^2)))
  expect_equal(r1$published$pi, min(6 / 7, sqrt(r1$published$U / r1$published$Q)))
  expect_equal(r1$theta$weight, r1$published$pi * r1$published$a)
  expect_equal(r1$theta$resid_var + r1$published$pi^2 * r1$published$Q, r1$theta$var)
  expect_equal(r1$recomputed$delta, fit$reviews$rec_estimate[1])
  # The weight rules reproduce the references.
  est <- fit$samples$estimate
  expect_identical(lin$cum, 7:12)
  cum <- linear_weights(lin, lin$cum)
  expect_identical(dimnames(cum), list(paste0("s", 7:12), lin$sample_id))
  expect_equal(drop(cum %*% est), fit$samples$cum_delta[7:12], ignore_attr = TRUE)
  expect_equal(unname(rowSums(cum)), rep(1, 6))
  r2 <- lin$reviews$R2$avail
  expect_identical(r2$target, 11:12)
  expect_identical(r2$pool, 1:10)
  avail <- drop(linear_weights(lin, r2$target, r2$pool) %*% est)
  expect_equal(avail, review_rows(fit, "R2")$avail_delta[11:12], ignore_attr = TRUE)
  expect_identical(lin$reviews$R1$avail$target, 7:12)
})

test_that("blocked reference pools match pool_samples() on a larger relation", {
  set.seed(11)
  n <- 600
  s <- data.frame(relation = "r", sample_id = paste0("s", 1:n),
                  paper_id = paste0("p", sample(1:350, n, replace = TRUE)),
                  year = sample(1990:2020, n, replace = TRUE), estimate = rnorm(n, .2, .1),
                  se = runif(n, .03, .2), stringsAsFactors = FALSE)
  s$tau <- ifelse(s$year < 2005, .05, .08)
  pool <- which(s$year < 2015)
  ref <- reference_pools(s, seq_len(n), pool, .4)
  cum <- reference_pools(s, seq_len(n), seq_len(n), .4, earlier = TRUE)
  check <- c(1, 77, 256, 257, 431, n)
  for (j in check) {
    p <- pool[s$paper_id[pool] != s$paper_id[j]]
    direct <- pool_samples(s$estimate[p], s$se[p], s$paper_id[p], s$tau[j], .4)
    expect_equal(c(ref$mean[j], ref$sd[j]), c(direct$mean, sqrt(direct$var)), tolerance = 1e-10)
    p <- which(s$paper_id != s$paper_id[j] & s$year < s$year[j])
    if (!length(p)) {
      expect_true(is.na(cum$mean[j]) && is.na(cum$sd[j]))
      next
    }
    direct <- pool_samples(s$estimate[p], s$se[p], s$paper_id[p], s$tau[j], .4)
    expect_equal(c(cum$mean[j], cum$sd[j]), c(direct$mean, sqrt(direct$var)), tolerance = 1e-10)
  }
  empty <- vapply(seq_len(n), function(j) !any(s$paper_id != s$paper_id[j] & s$year < s$year[j]),
                  logical(1))
  expect_identical(is.na(cum$mean), empty)
})

test_that("moderators, qtp_samples tables and column arguments reach the rows", {
  ex <- review_example()
  s <- ex$samples
  s$method <- rep(c("old", "new"), 6)
  names(s)[names(s) == "estimate"] <- "z"
  fit <- review_fit(s, effect = z, moderators = "method", tau = .05)
  expect_identical(names(fit$rows)[17:18], c("effects", "method"))
  expect_identical(fit$moderators, "method")
  expect_identical(review_rows(fit, "R1")$method, s$method)
  prepared <- qtp_samples(s, effect = "z", moderators = "method")
  from_table <- review_fit(prepared, tau = .05)
  expect_identical(from_table$rows, fit$rows)
  expect_identical(from_table$moderators, "method")
  expect_error(qtp_reviews(list(), ex$reviews), "samples must be a data frame")
  s$delta <- 1
  expect_error(qtp_reviews(s, ex$reviews, effect = "z", moderators = "delta"),
               "cannot share a name with a column of fit\\$rows")
})

test_that("printing a review fit gives the settings and counts", {
  fit <- review_fit(tau = .05)
  out <- capture.output(print(fit))
  expect_identical(out, c(
    "<qtp_review_fit> 12 samples (10 papers), 2 reviews of 1 relation",
    "  commitment = 'published', holdout = 'after_cutoff', reference = 'cumulative', tau = supplied",
    "  paper_cor: estimated (att_int 1.00 from 2 multi-sample papers)",
    "  scored: 8 review-sample pairs from 6 papers; not scored: 14 pooled, 2 same paper",
    "  3 issue(s): see fit$issues and qtp_diagnostics()",
    "Use summary(), qtp_progress(), qtp_decompose(), qtp_membership() and plot() for results."))
  zero <- capture.output(print(review_fit(tau = .05, paper_cor = 0)))
  expect_identical(zero[3], "  paper_cor: 0 (supplied)")
})

test_that("fit$sheet keeps the effect rows of the samples sheet and leaves the scores alone", {
  ex <- review_example()
  # s1 gets a second effect (a composite), and the sheet gets the columns
  # qtp_check() reads: CI bounds, sample size and effect type.
  s <- rbind(ex$samples, transform(ex$samples[1, ], estimate = .34, se = .09))
  names(s)[names(s) == "estimate"] <- "z"
  plain <- review_fit(s, effect = "z", tau = .05)
  s$ci_lower <- s$z - 1.96 * s$se
  s$ci_upper <- s$z + 1.96 * s$se
  s$n <- round(1 / s$se^2 + 3)
  s$effect_type <- c(rep("observed", 12), "corrected")
  fit <- review_fit(s, effect = "z", tau = .05)
  # The columns change no score, sample or review.
  expect_identical(fit[setdiff(names(fit), "sheet")], plain[setdiff(names(plain), "sheet")])
  expect_identical(fit$rows, plain$rows)
  sh <- fit$sheet
  expect_identical(names(sh), c("relation", "sample_id", "paper_id", "year", "sheet_row", "estimate",
                                "se", "metric", "notes", "ci_lower", "ci_upper", "n", "effect_type"))
  expect_identical(sh$sheet_row, 1:13)
  expect_identical(sh$sample_id, s$sample_id)
  expect_identical(sh$paper_id, s$paper_id)
  expect_identical(sh$estimate, s$z)
  expect_identical(sh$se, s$se)
  expect_identical(as.list(sh[c("ci_lower", "ci_upper", "n", "effect_type")]),
                   as.list(s[c("ci_lower", "ci_upper", "n", "effect_type")]))
  expect_identical(plain$sheet[1:9], sh[1:9])
  # The composite of s1 averages the effects that the sheet keeps apart.
  expect_identical(fit$samples$effects[fit$samples$sample_id == "s1"], 2L)
  expect_identical(fit$samples$sheet_rows[fit$samples$sample_id == "s1"], "1;13")
  # A table from qtp_samples() has no sheet.
  expect_null(review_fit(suppressWarnings(qtp_samples(s, effect = "z")), tau = .05)$sheet)
})
