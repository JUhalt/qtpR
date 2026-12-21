# The "In plain words" part of the printed summaries

line <- function(skill, se, log = skill, sources = 30L, n = 50L) {
  data.frame(accuracy_n = n, mean_absolute_error = .118, coverage_95 = .962, skill_n = n,
             skill_sources = sources, skill_crps = skill, skill_crps_se = se, skill_log = log,
             skill_log_se = se)
}
say <- function(..., with_skill = TRUE) {
  plain_words(line(...), c(forecasts = "commitments", row = "estimate", rows = "Later estimates",
                           cluster = "source", clusters = "sources", reference = "the average"),
              skill = with_skill)
}

test_that("the sentences give the direction and whether it is beyond its uncertainty", {
  worse <- say(-.021, .002)
  expect_match(worse[1], "differed from the commitments by 0.118 on average, and 96% fell inside", fixed = TRUE)
  expect_match(worse[2], "forecast worse than the average, by 0.021 per estimate", fixed = TRUE)
  expect_match(worse[2], "95% CI 0.017 to 0.025 excludes zero", fixed = TRUE)
  expect_match(say(.021, .002)[2], "forecast better than", fixed = TRUE)
  unsure <- say(.002, .004)
  expect_match(unsure[2], "better than .*uncertainty includes zero .*do not show which forecasts better")
  expect_length(worse, 3L)
  expect_match(worse[3], "not whether a theory is true or a program is progressive", fixed = TRUE)
})

test_that("the interval uses the t distribution with sources - 1 df", {
  half <- stats::qt(.975, 11) * .01
  expect_match(say(.05, .01, sources = 12L)[2],
               sprintf("95%% CI %.3f to %.3f", .05 - half, .05 + half), fixed = TRUE)
})

test_that("too few sources, a tie and no reference are said plainly", {
  few <- say(.05, .001, sources = 9L)
  expect_match(few[2], "but 9 sources are too few to say how certain that is", fixed = TRUE)
  expect_match(say(.05, NA, sources = 1L)[2], "1 source is too few", fixed = TRUE)
  expect_false(any(grepl("CI", few)))
  expect_match(say(0, 0)[2], "exactly as well as the average", fixed = TRUE)
  expect_length(say(.05, .001, with_skill = FALSE), 2L)
  expect_identical(plain_words(data.frame(accuracy_n = 0L), character()), character())
})

test_that("a disagreement of the two scoring rules is reported when one is beyond its uncertainty", {
  expect_true(any(grepl("points the other way", say(.021, .002, log = -.03))))
  expect_false(any(grepl("points the other way", say(.001, .004, log = -.001))))
  expect_false(any(grepl("points the other way", say(.021, .002))))
})

test_that("both summaries print the sentences and grade nothing", {
  tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
  fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
  one <- function(x) gsub(" +", " ", paste(capture.output(print(x)), collapse = " "))
  out <- one(summary(fit))
  expect_match(out, "In plain words Later estimates differed from the commitments by 0.118", fixed = TRUE)
  expect_match(out, "forecast worse than a running meta-analysis", fixed = TRUE)
  none <- one(summary(suppressWarnings(qtp(tpb, commitment = "provided", reference = "none"))))
  expect_no_match(none, "running meta-analysis of the earlier estimates")
  read <- function(f) utils::read.csv(system.file("extdata", f, package = "qtpR"))
  reviews <- suppressWarnings(qtp_reviews(read("tpb-ib-samples.csv"), read("tpb-ib-reviews.csv"),
                                          membership = read("tpb-ib-membership.csv")))
  out <- c(out, one(summary(reviews)))
  expect_match(out[2], "Later samples differed from the checkpoints by 0.262", fixed = TRUE)
  expect_false(any(grepl("slightly|much better|much worse|degenerat|maturing", out)))
})

test_that("rows in relations with few estimates are counted (sim5, sim6)", {
  small <- function(small, n = 50L)
    plain_words(line(.01, .002, n = n), c(forecasts = "commitments", row = "estimate", rows = "Later estimates",
                                          cluster = "source", clusters = "sources", reference = "the average"),
                small = small)
  expect_match(small(12L)[2], "^12 of the 50 rows come from relations with fewer than 10 estimates")
  expect_match(small(1L)[2], "^1 of the 50 rows comes from")
  expect_match(small(50L)[2], "^All 50 rows come from")
  expect_false(any(grepl("fewer than 10 estimates", small(0L))))

  # Relation a has 9 usable estimates and b has 10. A repeated row is no new
  # evidence, and a row without an SE is not usable.
  d <- data.frame(source_id = paste0("s", 1:21), relation = rep(c("a", "b"), c(10, 11)), year = c(2001:2010, 2001:2011),
                  estimate = c(.1, .3, .2, .25, .15, .22, .18, .27, .12, .2, seq(.1, .3, length.out = 11)), se = .05,
                  delta = .2, delta_se = 0, anchor_type = "theory_derived", anchor_id = "t", anchor_year = 2000)
  d$se[c(10, 21)] <- NA
  again <- d[1, ]
  fit <- function(...) suppressWarnings(qtp(rbind(d, again), commitment = "provided", ...))
  s <- summary(fit())
  expect_identical(attr(s, "small_relation_rows"), sum(fit()$rows$relation == "a" & !is.na(fit()$rows$crps)))
  expect_output(print(s), "rows come from relations with fewer than 10")
  # A supplied tau does not rest on the relation's rows
  expect_identical(attr(summary(fit(tau = .05)), "small_relation_rows"), 0L)
  expect_output(print(summary(fit(tau = .05))), "In plain words")
})
