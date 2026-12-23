# Spec tests 21-27 for qtp_progress() and the theory_vs_review pairs of test
# 16. Exact values were computed by the prototype of the specification;
# Monte Carlo p-values are checked against the intervals the specification
# gives for them. Unless stated, fits use tau = .05 on the bundled
# hypothetical example.

progress_sheets <- local({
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

progress_example <- function(samples = NULL, reviews = NULL, ...) {
  ex <- progress_sheets()
  if (is.null(samples)) samples <- ex$samples
  if (is.null(reviews)) reviews <- ex$reviews
  suppressWarnings(qtp_reviews(samples, reviews, tau = .05, ...))
}

# Results with 20,000 draws are computed once and shared by the tests.
progress_cached <- local({
  cache <- list()
  function(name, make) {
    if (is.null(cache[[name]])) cache[[name]] <<- make()
    cache[[name]]
  }
})

progress_20000 <- function(paper_cor = c("zero", "default")) {
  paper_cor <- match.arg(paper_cor)
  progress_cached(paper_cor, function() {
    fit <- if (paper_cor == "zero") progress_example(paper_cor = 0) else progress_example()
    qtp_progress(fit, draws = 20000, seed = 1)
  })
}

test_that("R1 to R2 matches the prototype with paper_cor = 0 (test 21)", {
  x <- progress_20000("zero")
  p <- x$pairs
  expect_identical(nrow(p), 1L)
  expect_identical(unlist(p[c("relation", "block", "review_a", "review_b")], use.names = FALSE),
                   c("att_int", "reviews", "R1", "R2"))
  expect_identical(c(p$n, p$clusters), c(2L, 2L))
  expect_identical(c(p$shared, p$added, p$dropped, p$first_seen), c(4L, 4L, 2L, 4L))
  expect_true(p$overlap_known)
  expect_equal(p$crps_gain, .02728432, tolerance = 1e-6)
  expect_equal(p$crps_gain_se, .01033438, tolerance = 1e-6)
  expect_equal(p$crps_gain_p, .2305001, tolerance = 1e-6)
  expect_equal(p$log_gain, .5040394, tolerance = 1e-6)
  expect_equal(p$expected_crps_gain, .001599439, tolerance = 1e-6)
  expect_equal(p$expected_log_gain, .03570966, tolerance = 1e-6)
  expect_equal(p$excess_crps_gain, p$crps_gain - p$expected_crps_gain)
  expect_equal(p$overlap_cor, .5169988, tolerance = 1e-6)
  expect_equal(p$change, -.06, tolerance = 1e-6)
  expect_equal(p$change_se, .02864373, tolerance = 1e-6)
  # The specification gives these two to four decimals.
  expect_identical(round(p$change_z, 4), -2.0947)
  expect_identical(round(p$change_p, 4), .0362)
  expect_true(is.na(p$change_se_min) && is.na(p$change_p_max))

  # Monte Carlo p-values, within the specification's intervals.
  expect_gt(p$p_stable_crps, .045)
  expect_lt(p$p_stable_crps, .085)
  expect_gt(p$p_stable_log, .065)
  expect_lt(p$p_stable_log, .11)
  r <- x$reviews
  expect_identical(r$review_id, c("R1", "R2"))
  expect_identical(r$n, c(6L, 2L))
  expect_gt(r$p_stable_crps[2], .03)
  expect_lt(r$p_stable_crps[2], .065)
  expect_gt(r$p_stable_crps[1], .09)
  expect_lt(r$p_stable_crps[1], .14)

  # One pair: the pooled test of the relation is the pair's test.
  rel <- x$relations
  expect_identical(c(rel$pairs, rel$n, rel$clusters), c(1L, 2L, 2L))
  expect_equal(rel$crps_gain, p$crps_gain)
  expect_identical(rel$p_stable_crps, p$p_stable_crps)
  expect_identical(rel$p_holm_crps, rel$p_stable_crps)
  expect_identical(x$settings$seed, 1L)
  expect_identical(x$settings$draws, 20000)
})

test_that("R1 to R2 matches the prototype with the default paper_cor (test 21)", {
  x <- progress_20000("default")
  p <- x$pairs
  expect_equal(p$overlap_cor, .5475012, tolerance = 1e-6)
  expect_equal(p$change_se, .03053258, tolerance = 1e-6)
  expect_equal(p$change_z, -1.965114, tolerance = 1e-6)
  expect_equal(p$expected_crps_gain, .002500521, tolerance = 1e-6)
  expect_gt(p$p_stable_crps, .07)
  expect_lt(p$p_stable_crps, .11)
  expect_identical(x$settings$paper_cor_used, c(att_int = 1))
})

test_that("the progress print gives the four answers of section 6.3", {
  out <- capture.output(print(progress_20000("default")))
  expect_identical(out[1], paste0("Progress of checkpoints (1 relation; 20000 null draws, seed 1; ",
                                  "paper_cor att_int = 1.00)"))
  pair <- out[seq(which(startsWith(out, "att_int  R1")), length.out = 6)]
  expect_identical(pair[-4], c(
    "att_int  R1 (2020) -> R2 (2026): 2 new samples from 2 papers both could not have pooled",
    "  1. R2 forecast them better by 0.027 CRPS (conditional SE 0.010; t on 1 df, p = .23)",
    "  2. Expected from R2's greater precision alone: 0.0025",
    paste0("  4. Pooled estimate moved by -0.060 (overlap-aware SE 0.031, overlap r = .55): ",
           "z = -1.97, p = .049"),
    "  Note: 2 papers. Treat this as an illustration of the method, not as evidence."))
  # MC SE sqrt(p(2 - p) / D) is .003 for p in [.07, .11] with D = 20000.
  expect_match(pair[4], paste0("^  3\\. Stable-effect test \\(gain beyond precision, both values ",
                               "treated as estimates\\): p = \\.(0[789]|1[01])\\d? \\(MC SE ",
                               "\\.003\\)$"))
  expect_true(paste0("Checkpoints vs cumulative meta-analysis (stable-effect test of skill ",
                     "beyond precision):") %in% out)
  # The review p-values are Monte Carlo values (R1 about .14, R2 about .044).
  expect_match(out, paste0("^  R1: skill -0\\.0113, expected -0\\.0011, p = \\.1\\d* ",
                           "\\(MC SE \\.00\\d\\); 6 samples from 6 papers$"), all = FALSE)
  expect_match(out, paste0("^  R2: skill \\+0\\.0084, expected \\+0\\.0004, p = \\.0\\d+ ",
                           "\\(MC SE \\.00\\d\\); 2 samples from 2 papers$"), all = FALSE)
})

test_that("the printed MC SE is that of a doubled tail proportion", {
  # p = min(1, 2q) for a tail proportion q of D draws, so its Monte Carlo SE
  # is 2 sqrt(q(1 - q) / D) = sqrt(p(2 - p) / D); sqrt(p(1 - p) / D) gave
  # .005, .01, .02 and 0 here.
  expect_identical(progress_mc_se(.05, 2000), ".007")
  expect_identical(progress_mc_se(.5, 2000), ".02")
  expect_identical(progress_mc_se(.9, 200), ".07")
  expect_identical(progress_mc_se(1, 2000), ".02")

  # The spread of the p-value across seeds matches the formula (at p = .5
  # the old formula was 1.7 times too small).
  set.seed(1)
  draws <- 400
  t_obs <- stats::qnorm(.75)
  p_hat <- replicate(2000, {
    t_star <- stats::rnorm(draws)
    min(1, 2 * min(1 + sum(t_star >= t_obs), 1 + sum(t_star <= t_obs)) / (draws + 1))
  })
  p_bar <- mean(p_hat)
  expect_equal(stats::sd(p_hat), sqrt(p_bar * (2 - p_bar) / draws), tolerance = .1)

  # The print uses it for pairs and checkpoints (the README example).
  x <- qtp_progress(progress_example(), draws = 2000, seed = 1)
  out <- capture.output(print(x))
  mc_se <- function(p) sub("^0\\.", ".", formatC(sqrt(p * (2 - p) / 2000), digits = 1L,
                                                  format = "fg"))
  expect_true(any(endsWith(out, paste0(" (MC SE ", mc_se(x$pairs$p_stable_crps), ")"))))
  for (i in 1:2)
    expect_true(any(grepl(paste0(" (MC SE ", mc_se(x$reviews$p_stable_crps[i]), "); "), out,
                          fixed = TRUE)))
})

test_that("recomputed commitments use the overlap of proposal 3 (test 22)", {
  fit <- progress_example(paper_cor = 0, commitment = "recomputed")
  p <- qtp_progress(fit, draws = 0)$pairs
  l <- fit$linear$att_int
  v <- stats::setNames(l$se^2 + .05^2, l$sample_id)
  rho <- qtp_overlap(l$sample_id[l$reviews$R1$members], l$sample_id[l$reviews$R2$members],
                        variances = v)$sampling[["correlation"]]
  expect_equal(p$overlap_cor, .5775006, tolerance = 1e-6)
  expect_equal(p$overlap_cor, rho, tolerance = 1e-10)
  expect_equal(p$change, -.04218725, tolerance = 1e-6)
  expect_equal(p$change_se, .02900435, tolerance = 1e-6)
  expect_equal(p$crps_gain, .02151655, tolerance = 1e-6)
})

test_that("theory values are compared with every review (test 16)", {
  rv <- progress_sheets()$reviews
  theory <- rbind(rv, transform(rv[1, ], review_id = "T1", year = 2015, cutoff_year = 2015,
                                estimate = .25, se = 0, tau = NA, k = NA, kind = "theory"))
  x <- qtp_progress(progress_example(reviews = theory, paper_cor = 0), draws = 0)
  p <- x$pairs
  expect_identical(p$block, c("reviews", "theory_vs_review", "theory_vs_review"))
  expect_identical(paste(p$review_a, p$review_b), c("R1 R2", "R1 T1", "R2 T1"))
  expect_identical(p$n, c(2L, 6L, 2L))
  expect_equal(p$crps_gain[2:3], c(.01103009, -.01527401), tolerance = 1e-6)
  expect_equal(p$expected_crps_gain[2], .003731905, tolerance = 1e-6)
  # The theory value has no members and an exact value: its overlap is known.
  expect_identical(p$overlap_known, rep(TRUE, 3))
  expect_true(all(is.na(p$shared[2:3])))
  # It stays out of the chain and the pooled test of the relation.
  expect_identical(x$relations$pairs, 1L)
  expect_identical(x$relations$n, 2L)
  expect_identical(x$reviews$review_id, c("T1", "R1", "R2"))
  expect_identical(unique(x$gains$block), c("reviews", "theory_vs_review"))
  expect_output(print(x), "att_int  R1 \\(2020\\) vs theory T1 \\(2015\\): 6 samples from 6 papers")
})

test_that("two exact theory values get no stable-effect test, other pairs keep theirs", {
  rv <- progress_sheets()$reviews
  # (transform() looks names up in the data first, so the arguments get other names.)
  theory <- function(id, when, value, value_se)
    transform(rv[1, ], review_id = id, year = when, cutoff_year = when, estimate = value,
              se = value_se, tau = NA, k = NA, kind = "theory")
  exact <- rbind(rv, theory("T1", 2012, .25, 0), theory("T2", 2015, .40, 0))
  x <- qtp_progress(progress_example(reviews = exact, paper_cor = 0), draws = 200, seed = 1)
  p <- x$pairs
  th <- p$block == "theory"
  expect_identical(sum(th), 1L)
  # The null takes both to equal the stable effect, so its gain is always 0.
  expect_true(is.na(p$p_stable_crps[th]) && is.na(p$p_stable_log[th]))
  expect_identical(p$null_mean_crps[th], 0)
  # The conditional test still answers, and every other pair is tested.
  expect_lt(p$crps_gain_p[th], .001)
  expect_false(anyNA(p$p_stable_crps[!th]))
  expect_false(anyNA(x$reviews$p_stable_crps))
  expect_output(print(x), "Stable-effect test: none, because both values are exact")
  # With a stated uncertainty the null varies and the test is run.
  vague <- exact
  vague$se[vague$review_id == "T2"] <- .05
  y <- qtp_progress(progress_example(reviews = vague, paper_cor = 0), draws = 200, seed = 1)
  expect_false(anyNA(y$pairs$p_stable_crps))
})

test_that("a review pair with constant null draws gets no test; one draw is not constant", {
  ex <- progress_sheets()
  # R2 pools exactly R1's members, so the two recomputed checkpoints forecast alike.
  same <- ex$samples
  same$pooled_in <- ifelse(grepl("R1", same$pooled_in), "R1;R2", NA_character_)
  fit <- progress_example(samples = same, paper_cor = 0, commitment = "recomputed")
  x <- qtp_progress(fit, draws = 50, seed = 1)
  p <- x$pairs[x$pairs$block == "reviews", ]
  expect_identical(nrow(p), 1L)
  expect_true(is.na(p$p_stable_crps) && is.na(p$p_stable_log))
  out <- capture.output(print(x))
  expect_true(any(grepl("3. Stable-effect test: none (its null draws do not vary)", out, fixed = TRUE)))
  expect_false(any(grepl("both values are exact", out, fixed = TRUE)))
  expect_true(any(grepl("Pooled estimate moved by 0 (SE 0, so no test)", out, fixed = TRUE)))
  expect_true(any(grepl("2. Expected from precision alone: 0", out, fixed = TRUE)))
  # A single draw cannot vary, so no statistic loses its p-value for that reason.
  one <- qtp_progress(progress_example(paper_cor = 0), draws = 1, seed = 1)
  expect_false(anyNA(one$pairs$p_stable_crps))
  expect_false(anyNA(one$reviews$p_stable_crps))
})

test_that("the null draws are calibrated: null means match the expectations (test 23)", {
  skip_on_cran()
  x <- qtp_progress(progress_example(paper_cor = 0), draws = 2e5, seed = 1)
  sd <- attr(x, "null_sd")
  mc_se <- function(table) as.matrix(table) / sqrt(2e5)
  within <- function(null, expected, se) expect_true(all(abs(null - expected) <= 3 * se))
  p <- x$pairs
  within(p$null_mean_crps, p$expected_crps_gain, mc_se(sd$pairs)[, "crps"])
  within(p$null_mean_log, p$expected_log_gain, mc_se(sd$pairs)[, "log"])
  r <- x$reviews
  within(r$null_mean_crps, r$expected_skill_crps, mc_se(sd$reviews)[, "crps"])
  within(r$null_mean_log, r$expected_skill_log, mc_se(sd$reviews)[, "log"])
  # The prototype's null mean of the pair gain was .0015988.
  expect_equal(p$expected_crps_gain, .001599439, tolerance = 1e-6)
})

test_that("results are reproducible and leave the random-number state alone (test 24)", {
  fit <- progress_example()
  a <- qtp_progress(fit, draws = 300, seed = 3)
  set.seed(10)
  before <- .Random.seed
  b <- qtp_progress(fit, draws = 300, seed = 3)
  expect_identical(.Random.seed, before)
  expect_identical(a, b)
  expect_false(identical(a$pairs, qtp_progress(fit, draws = 300, seed = 4)$pairs))

  # Without a state before the call, there is none after it.
  no_state_after <- function(code) {
    genv <- globalenv()
    saved <- get0(".Random.seed", envir = genv, inherits = FALSE)
    on.exit(if (!is.null(saved)) assign(".Random.seed", saved, envir = genv))
    if (!is.null(saved)) rm(".Random.seed", envir = genv)
    force(code)
    !exists(".Random.seed", envir = genv, inherits = FALSE)
  }
  expect_true(no_state_after(qtp_progress(fit, draws = 50, seed = 3)))

  # seed = NULL draws one integer from the stream, so set.seed() reproduces it.
  set.seed(5)
  c1 <- qtp_progress(fit, draws = 300)
  after <- .Random.seed
  set.seed(5)
  seed <- sample.int(.Machine$integer.max, 1L)
  expect_identical(.Random.seed, after)
  expect_identical(c1$settings$seed, seed)
  expect_identical(c1, qtp_progress(fit, draws = 300, seed = seed))

  # print(), summary() and as.data.frame() never draw.
  set.seed(42)
  before <- .Random.seed
  invisible(capture.output({
    print(a)
    print(summary(a))
    as.data.frame(a)
  }))
  expect_identical(.Random.seed, before)
})

test_that("no seed is taken or stored when no null draw is made", {
  zero <- qtp_progress(progress_example(), draws = 0, seed = 5)
  expect_identical(zero$settings$seed, NA_integer_)
  expect_match(capture.output(print(zero))[1], "^Progress of checkpoints \\(1 relation; no null draws; ")

  # One review and no reference: nothing to test, so nothing is drawn, the
  # stream does not move and the print does not claim draws.
  one <- progress_example(reviews = progress_sheets()$reviews[1, ], reference = "none")
  set.seed(1)
  before <- .Random.seed
  x <- qtp_progress(one, draws = 2000)
  expect_identical(.Random.seed, before)
  expect_identical(x$settings$seed, NA_integer_)
  expect_identical(x$settings$draws, 2000)
  expect_true(all(is.na(c(x$reviews$p_stable_crps, x$relations$p_stable_crps))))
  expect_match(capture.output(print(x))[1], "^Progress of checkpoints \\(1 relation; no null draws; ")
  expect_output(print(summary(x)), "pairs = 'successive'; no null draws\\)")
  expect_identical(qtp_progress(one, draws = 2000, seed = 3)$settings$seed, NA_integer_)
})

test_that("first_seen ignores earlier reviews without a commitment", {
  ex <- progress_sheets()
  samples <- ex$samples
  samples$pooled_in[samples$sample_id %in% c("s7", "s8")] <- "R2;Rx"
  # Rx (2023) pools s7 and s8 but publishes no estimate, so under the
  # default published commitments it has none and is not in the block.
  reviews <- rbind(ex$reviews, transform(ex$reviews[1, ], review_id = "Rx", year = 2023,
                                         cutoff_year = 2023, estimate = NA, se = NA, tau = NA,
                                         k = 2))
  fit <- progress_example(samples, reviews)
  expect_identical(fit$reviews$commitment_status[fit$reviews$review_id == "Rx"],
                   "no_published_estimate")
  p <- qtp_progress(fit, pairs = "all", draws = 0)$pairs
  expect_identical(paste(p$review_a, p$review_b), "R1 R2")
  expect_identical(c(p$shared, p$added, p$dropped, p$first_seen), c(4L, 4L, 2L, 4L))
  # Recomputed from its members, Rx has a commitment, so s7 and s8 were seen.
  recomputed <- progress_example(samples, reviews, commitment = "recomputed")
  p <- qtp_progress(recomputed, pairs = "all", draws = 0)$pairs
  expect_identical(p$first_seen[paste(p$review_a, p$review_b) == "R1 R2"], 2L)
})

test_that("draws = 0 skips only the stable-effect tests, and by gives strata (test 25)", {
  fit <- progress_example()
  none <- qtp_progress(fit, draws = 0)
  some <- qtp_progress(fit, draws = 200, seed = 2)
  null <- c("null_mean_crps", "null_mean_log", "p_stable_crps", "p_stable_log")
  expect_true(all(is.na(none$pairs[null])))
  expect_true(all(is.na(none$reviews[null])))
  expect_true(all(is.na(none$relations[c(null[3:4], "p_holm_crps", "p_holm_log")])))
  expect_false(anyNA(some$pairs[null]))
  keep <- function(x) x[setdiff(names(x), c(null, "p_holm_crps", "p_holm_log"))]
  expect_identical(keep(none$pairs), keep(some$pairs))
  expect_identical(keep(none$reviews), keep(some$reviews))
  expect_identical(keep(none$relations), keep(some$relations))
  expect_identical(none$gains, some$gains)
  expect_identical(none$settings$seed, NA_integer_)
  expect_null(none$strata)
  expect_output(print(none), "3. Stable-effect test: not run \\(draws = 0\\)")

  x <- qtp_progress(fit, by = "paper_id", draws = 0)
  st <- x$strata
  expect_false(any(grepl("p_stable", names(st))))
  expect_identical(st$stratum, c("P11", "P12"))
  expect_identical(st$n, c(1L, 1L))
  expect_equal(mean(st$crps_gain), x$pairs$crps_gain)
  expect_true(all(is.na(st$crps_gain_se)))
  expect_identical(x$pairs, none$pairs)
  expect_identical(x$settings$by, "paper_id")
})

test_that("the checkpoints are tested against the fit's reference", {
  none <- qtp_progress(progress_example(reference = "none"), draws = 100, seed = 1)
  expect_identical(none$reviews$n, c(0L, 0L))
  expect_true(all(is.na(none$reviews$p_stable_crps)))
  expect_false(is.na(none$pairs$p_stable_crps))
  expect_output(print(none), "No reference was fitted \\(reference = 'none'\\)")
  available <- qtp_progress(progress_example(reference = "available"), draws = 100, seed = 1)
  expect_identical(available$reviews$n, c(6L, 2L))
  expect_false(anyNA(available$reviews$p_stable_crps))
  expect_output(print(available), "Checkpoints vs the samples available to each review")
  # The pairs do not depend on the reference.
  expect_identical(available$pairs, none$pairs)
})

test_that("a review without members has an unknown overlap (test 26)", {
  samples <- progress_sheets()$samples
  samples$pooled_in <- sub("^;", "", gsub("R1;?", "", samples$pooled_in))
  samples$pooled_in[samples$pooled_in == ""] <- NA
  fit <- progress_example(samples, paper_cor = 0)
  p <- qtp_progress(fit, draws = 0)$pairs
  u <- vapply(fit$linear$att_int$reviews, function(r) r$theta$var, numeric(1))
  expect_false(p$overlap_known)
  expect_true(all(is.na(p[c("shared", "added", "dropped", "first_seen", "jaccard")])))
  expect_identical(p$overlap_cor, 0)
  expect_equal(p$change_se, sqrt(u[["R1"]] + u[["R2"]]))
  expect_equal(p$change_se_min, sqrt(abs(u[["R1"]] - u[["R2"]])))
  expect_equal(p$change_p_max, 2 * stats::pnorm(-abs(p$change) / p$change_se_min))
  expect_gt(p$change_p, p$change_p_max)
  out <- capture.output(print(qtp_progress(fit, draws = 0)))
  expect_match(out, "SE 0\\.040 if they share no samples; overlap unknown", all = FALSE)
  expect_match(out, paste0("^       if one review's samples were nested in the other's and ",
                           "efficiently pooled: SE 0\\.021, p = \\.0042$"), all = FALSE)
})

test_that("the nested SE of an unknown overlap is not presented as a bound", {
  # R1 pools one precise sample. R2 is a fixed-effect review of that sample
  # and another, so R1's samples are nested in R2's, but R2's weights ignore
  # tau and the two share more than min(U_a, U_b).
  samples <- data.frame(sample_id = paste0("s", 1:4), paper_id = paste0("P", 1:4),
                        relation = "att_int", year = c(2009, 2010, 2022, 2023),
                        estimate = c(.30, .20, .25, .22), se = c(.02, .06, .05, .05),
                        pooled_in = c("R1;R2", "R2", NA, NA), metric = "fisher_z",
                        stringsAsFactors = FALSE)
  w <- 1 / c(.02, .06)^2
  reviews <- data.frame(review_id = c("R1", "R2"), relation = "att_int", year = c(2015, 2020),
                        cutoff_year = c(2015, 2020),
                        estimate = c(.30, sum(w * c(.30, .20)) / sum(w)),
                        se = c(.02, 1 / sqrt(sum(w))), tau = NA, k = c(1, 2), model = "fixed",
                        kind = "review", metric = "fisher_z", stringsAsFactors = FALSE)
  known <- qtp_progress(progress_example(samples, reviews, paper_cor = 0), draws = 0)$pairs
  samples$pooled_in <- c("R1", NA, NA, NA)
  unknown <- qtp_progress(progress_example(samples, reviews, paper_cor = 0), draws = 0)
  p <- unknown$pairs
  expect_true(known$overlap_known)
  expect_false(p$overlap_known)
  # With the overlap known the SE is below sqrt(|U_a - U_b|), and the p-value
  # lies outside the range from change_p_max to change_p.
  expect_lt(known$change_se, p$change_se_min)
  expect_lt(known$change_p, p$change_p_max)
  expect_lt(p$change_p_max, p$change_p)
  out <- capture.output(print(unknown))
  expect_false(any(grepl("largest possible", out)))
  expect_match(out, paste0("^       if one review's samples were nested in the other's and ",
                           "efficiently pooled: SE "), all = FALSE)
})

test_that("pairs follow the dates, and concurrent reviews are never paired", {
  rv <- progress_sheets()$reviews
  # R0 (2015) has no members in the data; R3 is concurrent with R2.
  rv <- rbind(rv, transform(rv[1, ], review_id = "R0", year = 2015, cutoff_year = 2015,
                            estimate = .30, se = .05, k = 3),
              transform(rv[2, ], review_id = "R3", estimate = .23))
  fit <- progress_example(reviews = rv)
  pairs <- function(type) {
    p <- qtp_progress(fit, pairs = type, draws = 0)$pairs
    paste(p$review_a, p$review_b)
  }
  expect_identical(pairs("successive"), c("R0 R1", "R1 R2", "R1 R3"))
  expect_identical(pairs("first"), c("R0 R1", "R0 R2", "R0 R3"))
  expect_identical(pairs("all"), c("R0 R1", "R0 R2", "R1 R2", "R0 R3", "R1 R3"))
  x <- qtp_progress(fit, pairs = "all", draws = 100, seed = 1)
  expect_identical(x$relations$pairs, 5L)
  expect_identical(x$relations$n, sum(x$pairs$n))
  expect_identical(x$pairs$overlap_known, c(FALSE, FALSE, TRUE, FALSE, FALSE))
  # A review after the last sample adds pairs, but none with a common sample
  late <- progress_sheets()$reviews
  late <- rbind(late, transform(late[2, ], review_id = "R9", year = 2030, cutoff_year = 2030))
  x <- qtp_progress(progress_example(reviews = late), pairs = "all", draws = 0)
  expect_identical(x$relations$pairs, sum(x$pairs$n > 0L))
  expect_lt(x$relations$pairs, nrow(x$pairs))
})

test_that("relations get their own pooled tests, Holm-adjusted across relations", {
  ex <- progress_sheets()
  extra <- data.frame(sample_id = paste0("b", 1:5), paper_id = c("P1", "Q2", "Q3", "Q4", "Q5"),
                      relation = "att_beh", year = c(2009, 2012, 2019, 2022, 2024),
                      estimate = c(.40, .35, .30, .28, .33), se = c(.10, .08, .07, .09, .06),
                      pooled_in = c("R1", "R1", NA, NA, NA), metric = "fisher_z", notes = NA)
  reviews <- rbind(ex$reviews, transform(ex$reviews[1, ], relation = "att_beh", estimate = .37,
                                         se = .06, tau = .05, k = 3))
  fit <- progress_example(rbind(ex$samples, extra), reviews)
  x <- qtp_progress(fit, draws = 200, seed = 1)
  expect_identical(x$relations$relation, c("att_beh", "att_int"))
  expect_identical(x$relations$pairs, c(0L, 1L))
  expect_identical(x$pairs$relation, "att_int")
  expect_identical(nrow(x$reviews), 3L)
  expect_identical(x$relations$p_holm_crps, stats::p.adjust(x$relations$p_stable_crps, "holm"))
  out <- capture.output(print(x))
  expect_true("  att_beh: no pair of reviews shares a scored sample" %in% out)
  expect_match(out, "^  att_beh R1: skill", all = FALSE)
})

test_that("progress methods and errors work on review fits (test 27)", {
  fit <- progress_example()
  x <- qtp_progress(fit, draws = 100, seed = 1)
  expect_s3_class(x, "qtp_progress")
  expect_named(x, c("pairs", "reviews", "relations", "strata", "gains", "settings"))
  expect_named(x$settings, c("pairs", "by", "draws", "seed", "commitment", "holdout",
                             "reference", "paper_cor_used", "tau_gen", "tau_source", "tau_samples", "tau_lo",
                 "tau_hi"))
  expect_identical(as.data.frame(x), x$pairs)
  s <- summary(x)
  expect_s3_class(s, "qtp_progress_summary")
  expect_identical(s$crps_gain, x$relations$crps_gain)
  expect_output(print(s), "^Progress pooled over the review pairs of each relation")
  g <- x$gains
  expect_s3_class(g, "qtp_comparison")
  expect_identical(names(g)[1:5], c("relation", "block", "review_a", "review_b", "sample_id"))
  expect_identical(g$sample_id, c("s11", "s12"))
  expect_equal(summary(g)$mean[summary(g)$measure == "crps_gain"], x$pairs$crps_gain)

  expect_error(qtp_progress(suppressWarnings(qtp(small_program(), commitment = "provided"))),
               "Supply a fit returned by qtp_reviews\\(\\)")
  expect_error(qtp_progress(list()), "qtp_reviews\\(\\)")
  expect_error(qtp_progress(fit, by = "paper"), "Column 'paper' not found in fit\\$rows")
  expect_error(qtp_progress(fit, by = 1), "by must be NULL or the name of one column")
  expect_error(qtp_progress(fit, draws = -1), "draws must be one whole number")
  expect_error(qtp_progress(fit, draws = 2.5), "draws must be one whole number")
  expect_error(qtp_progress(fit, draws = "100"), "draws must be one whole number")
  expect_error(qtp_progress(fit, seed = 1.5), "seed must be NULL or one whole number")
  expect_error(qtp_progress(fit, seed = c(1, 2)), "seed must be NULL or one whole number")
  expect_error(qtp_progress(fit, pairs = "next"), "should be one of")
})

test_that("progress plots show each pair's gain, interval and expectation", {
  skip_if_not_installed("ggplot2")
  x <- progress_20000("zero")
  p <- plot(x)
  expect_s3_class(p, "ggplot")
  built <- ggplot2::ggplot_build(p)
  expect_identical(nrow(built$data[[2]]), 1L)
  expect_equal(built$data[[4]]$x, x$pairs$crps_gain)
  expect_equal(built$data[[3]]$x, x$pairs$expected_crps_gain)
  half <- stats::qt(.975, 1) * x$pairs$crps_gain_se
  expect_equal(c(built$data[[2]]$x, built$data[[2]]$xend),
               x$pairs$crps_gain + c(-half, half))
  log <- ggplot2::ggplot_build(plot(x, measure = "log"))
  expect_equal(log$data[[4]]$x, x$pairs$log_gain)
  expect_error(plot(x, measure = "brier"), "should be one of")
  rv <- progress_sheets()$reviews
  theory <- rbind(rv, transform(rv[1, ], review_id = "T1", year = 2015, cutoff_year = 2015,
                                estimate = .25, se = 0, tau = NA, k = NA, kind = "theory"))
  y <- qtp_progress(progress_example(reviews = theory), draws = 0)
  expect_identical(nrow(ggplot2::ggplot_build(plot(y))$data[[4]]), 3L)
})
