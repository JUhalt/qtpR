# Spec test 30: small seeded simulations of whole review programs, 40 programs
# per scenario with 500 null draws each. tools/review-simulation.R runs the full
# study of the specification (section 10) on several cores.

# Simulates `programs` programs with qtp_simulate_reviews(...), fits each with
# qtp_reviews() and tests it with qtp_progress(). Returns the reviews-block
# pairs, the $reviews table and the strata of every program, stacked, with the
# program number in `program`, and the estimated paper_cor of each program.
simulate_programs <- function(programs, seed, ..., moderators = NULL, by = NULL) {
  set.seed(seed)
  runs <- lapply(seq_len(programs), function(i) {
    sim <- qtp_simulate_reviews(...)
    fit <- suppressWarnings(qtp_reviews(sim$samples, sim$reviews, moderators = moderators))
    progress <- qtp_progress(fit, by = by, draws = 500)
    pairs <- progress$pairs[progress$pairs$block == "reviews", , drop = FALSE]
    strata <- progress$strata
    list(pairs = cbind(program = rep(i, nrow(pairs)), pairs),
         reviews = cbind(program = rep(i, nrow(progress$reviews)), progress$reviews),
         strata = if (!is.null(strata)) cbind(program = rep(i, nrow(strata)), strata),
         paper_cor = unname(fit$paper_cor_used[1L]))
  })
  list(pairs = do.call(rbind, lapply(runs, `[[`, "pairs")),
       reviews = do.call(rbind, lapply(runs, `[[`, "reviews")),
       strata = do.call(rbind, lapply(runs, `[[`, "strata")),
       paper_cor = vapply(runs, `[[`, numeric(1), "paper_cor"))
}

rejection <- function(p) mean(p < .05)

test_that("under a stable effect the tests hold their size and gains match precision", {
  skip_on_cran()
  x <- simulate_programs(40, seed = 301)
  expect_equal(nrow(x$pairs), 80)
  expect_equal(nrow(x$reviews), 120)
  expect_false(anyNA(x$pairs[c("crps_gain", "expected_crps_gain", "p_stable_crps",
                               "change_p")]))
  # Gains beyond precision average zero (per-pair SD about .003)
  expect_lt(abs(mean(x$pairs$excess_crps_gain)), .002)
  # Nominal .05: the stable-effect test of pairs and of skill, and the change test
  expect_lte(rejection(x$pairs$p_stable_crps), .15)
  expect_lte(rejection(x$pairs$p_stable_log), .15)
  expect_lte(rejection(x$reviews$p_stable_crps), .15)
  expect_lte(rejection(x$pairs$change_p), .15)
  # The null draws are centered on the precision-only expectation
  expect_lt(abs(mean(x$pairs$null_mean_crps - x$pairs$expected_crps_gain)), 2e-4)
  expect_true(all(x$paper_cor == 0))
})

test_that("under drift the stable-effect test rejects and gains exceed precision", {
  skip_on_cran()
  x <- simulate_programs(40, seed = 302, drift = -.01)
  expect_equal(nrow(x$pairs), 80)
  expect_gt(mean(x$pairs$excess_crps_gain), .01)
  expect_gte(rejection(x$pairs$p_stable_crps), .5)
  expect_gte(rejection(x$reviews$p_stable_crps), .5)
})

test_that("with several samples per paper the estimated paper_cor keeps the size", {
  skip_on_cran()
  x <- simulate_programs(40, seed = 303, papers_per_year = 1, per_paper = 3, paper_cor = .5)
  expect_equal(nrow(x$pairs), 80)
  # true paper_cor .5; per-program SD about .23
  expect_gt(mean(x$paper_cor), .3)
  expect_lt(mean(x$paper_cor), .7)
  expect_lte(rejection(x$pairs$p_stable_crps), .15)
  expect_lte(rejection(x$reviews$p_stable_crps), .15)
  expect_lte(rejection(x$pairs$change_p), .15)
})

test_that("a change in the mix of methods shows up in the new-method samples only", {
  skip_on_cran()
  x <- simulate_programs(40, seed = 304, tau = .08, method_effect = -.12,
                         moderators = "method", by = "method")
  s <- x$strata[x$strata$review_a == "R2015" & x$strata$review_b == "R2022", ]
  expect_setequal(unique(s$stratum), c("new", "old"))
  expect_false("p_stable_crps" %in% names(s))
  old <- mean(s$crps_gain[s$stratum == "old"])
  new <- mean(s$crps_gain[s$stratum == "new"])
  expect_gt(new - old, .002)
})
