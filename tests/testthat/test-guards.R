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
