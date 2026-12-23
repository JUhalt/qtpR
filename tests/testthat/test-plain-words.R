# The "In plain words" part of the printed summaries

line <- function(skill, se, log = skill, sources = 30L, n = 50L) {
  data.frame(accuracy_n = n, mean_absolute_error = .118, mean_crps = .08, coverage_95 = .962, skill_n = n,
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
  expect_match(worse[2], paste("95% CI 0.017 to 0.025 excludes zero. The CI is about these commitments only,",
                               "not about others of their kind."), fixed = TRUE)
  expect_match(say(.021, .002)[2], "forecast better than", fixed = TRUE)
  unsure <- say(.002, .004)
  expect_match(unsure[2], "better than .*uncertainty includes zero .*do not show which forecasts better")
  expect_match(unsure[2], "about these commitments only", fixed = TRUE)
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
  expect_match(out, "In plain words Later estimates differed from the commitments by 0.119", fixed = TRUE)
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

test_that("the caution on coverage follows the tau setting and the counts (sim5, sim6)", {
  say_tau <- function(small, scored = 50L, tau = "relation", ...)
    tau_caution(tau, c(small = small, scored = scored), ...)
  expect_match(say_tau(12L), "^12 of the 50 rows come from relations with fewer than 10 estimates")
  expect_match(say_tau(1L), "^1 of the 50 rows comes from")
  expect_match(say_tau(50L), "^All 50 rows come from")
  expect_null(say_tau(0L))
  expect_null(say_tau(0L, scored = 0L))
  expect_null(say_tau(12L, tau = .05))
  expect_null(tau_caution("relation", NULL))   # a summary saved before the count existed
  expect_match(say_tau(0L, tau = "prequential"), "often too narrow in our simulations, even with 20 estimates")
  expect_match(say_tau(3L, noun = "samples", tested = FALSE), "tested for qtp(), not for reviews", fixed = TRUE)
  expect_identical(say(.01, .002)[1], plain_words(line(.01, .002), c(
    forecasts = "commitments", row = "estimate", rows = "Later estimates", cluster = "source",
    clusters = "sources", reference = "the average"), caution = "Take care.")[1])
  # a relation without usable evidence counts as small
  expect_identical(small_relation_count(c("a", "b", "c"), rep(c("a", "b"), c(9, 10))), c(small = 2L, scored = 3L))
})

test_that("summary() counts the scored rows in small relations", {
  # Relation a has 9 usable estimates and b has 10. A repeated row is no new
  # evidence, and a row without an SE is not usable.
  d <- data.frame(source_id = paste0("s", 1:21), relation = rep(c("a", "b"), c(10, 11)), year = c(2001:2010, 2001:2011),
                  estimate = c(.1, .3, .2, .25, .15, .22, .18, .27, .12, .2, seq(.1, .3, length.out = 11)), se = .05,
                  delta = .2, delta_se = 0, anchor_type = "theory_derived", anchor_id = "t", anchor_year = 2000)
  d$se[c(10, 21)] <- NA
  fit <- function(...) suppressWarnings(qtp(rbind(d, d[1, ]), commitment = "provided", ...))
  rows <- fit()$rows
  scored <- rows$included & !is.na(rows$crps)
  expect_identical(attr(summary(fit()), "small_relation_rows"),
                   c(small = sum(rows$relation == "a" & scored), scored = sum(scored)))
  expect_output(print(summary(fit())), "rows come from relations with fewer than 10")
  expect_false(any(grepl("fewer than 10 estimates", capture.output(print(summary(fit(tau = .05)))))))
  expect_output(print(summary(fit(tau = "prequential"))), "often too narrow")
  expect_output(print(summary(fit(holdout = "none"))), "not all are later")
  expect_output(print(summary(fit())), "Later estimates differed")
})

test_that("the caution about few rows is right for a single row", {
  text <- function(small, scored) tau_caution("relation", c(small = small, scored = scored))
  expect_match(text(1, 1), "^The one scored row comes from relations with fewer than 10 estimates\\.")
  expect_match(text(1, 5), "^1 of the 5 rows comes from relations")
  expect_match(text(3, 3), "^All 3 rows come from relations")
  expect_match(text(2, 5), "^2 of the 5 rows come from relations")
})
