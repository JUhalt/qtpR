# Tests of the printed view and advice of qtp_check() results
# (R/check-print.R): advice that fits the result, and the [PASS] line of the
# detailed view.

# The default TPB fit, computed once, on the data as originally analyzed
# (the cases below were chosen on that version).
print_tpb_fit <- local({
  fit <- NULL
  function() {
    if (is.null(fit)) fit <<- suppressWarnings(qtp(tpb_original(), commitment = "provided"))
    fit
  }
})

# Twelve single-row sources of one relation with a theory commitment and the
# given primary_studies column (NULL drops it).
print_overlap_check <- function(primary_studies) {
  y <- chk_with_seed(4L, .3 + stats::rnorm(12, 0, .1))
  d <- data.frame(source_id = sprintf("S%02d", 1:12), relation = "x", year = 2001:2012,
                  estimate = y, se = .05, delta = .3, delta_se = NA, anchor_type = "theory_derived",
                  anchor_id = "external", anchor_year = 2000)
  d$primary_studies <- primary_studies
  qtp_check(suppressWarnings(qtp(d, commitment = "provided")), checks = "dependence", B = 0)
}

# The advice of one check in summary().
print_advice <- function(chk, check) {
  s <- summary(chk)
  s$advice[s$check == check]
}

# The detailed view as one string, unwrapped.
print_detail <- function(chk) paste(capture.output(print(chk, detail = TRUE, width = 1000)), collapse = "\n")

test_that("overlap advice follows the overlap state", {
  studies <- c("a;b", "b;c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m")
  shared <- print_overlap_check(studies)
  expect_identical(shared$overlap$state, "known_shared")
  a <- print_advice(shared, "overlap")
  expect_false(grepl("unknown", a))
  expect_false(grepl("list", a, ignore.case = TRUE))
  expect_match(a, "not independent", fixed = TRUE)
  expect_match(a, "drop or merge the overlapping sources", fixed = TRUE)
  det <- print_detail(shared)
  expect_match(det, "Try: Sources share primary studies, so their rows are not independent", fixed = TRUE)
  expect_false(grepl("overlap is unknown", det, ignore.case = TRUE))

  partial <- print_overlap_check(replace(letters[1:12], 5L, NA))
  expect_identical(partial$overlap$state, "partial")
  expect_match(print_advice(partial, "overlap"), "^Overlap is only partly known: list the primary studies of every scored row")

  unknown <- print_overlap_check(NULL)
  expect_identical(unknown$overlap$state, "unknown")
  expect_match(print_advice(unknown, "overlap"), "^Primary-study overlap is unknown: list each row's primary studies in a primary_studies column")

  none <- print_overlap_check(letters[1:12])
  expect_identical(none$overlap$state, "known_none")
  expect_identical(print_advice(none, "overlap"), "")
})

test_that("se_rounding advice fits the effect scale", {
  r <- check_advice_for("se_rounding", list(settings = list(scale = "r")))
  z <- check_advice_for("se_rounding", list(settings = list(scale = "fisher_z")))
  other <- check_advice_for("se_rounding", list(settings = list(scale = "other")))
  expect_match(r, "SE of r as (1 - r^2)/sqrt(N - 1)", fixed = TRUE)
  expect_match(z, "1/sqrt(N - 3) (qtp_fisher_z(r, n)$se)", fixed = TRUE)
  expect_false(grepl("qtp_fisher_z", other))
  # The two formulas are those of the r and Fisher z scales.
  expect_equal(qtp_fisher_z(.45, 100)$se, 1 / sqrt(100 - 3))
  expect_false(isTRUE(all.equal(qtp_fisher_z(.45, 100)$se, (1 - .45^2) / sqrt(100 - 1))))
  # TPB is on the r scale, and its rounded SEs get the r advice.
  chk <- qtp_check(print_tpb_fit(), checks = "integrity", B = 0)
  expect_identical(chk$settings$scale, "r")
  expect_identical(print_advice(chk, "se_rounding"), r)
})

test_that("labels_single advice does not claim single-row relations cannot be scored", {
  y <- chk_with_seed(7L, .3 + stats::rnorm(12, 0, .1))
  d <- data.frame(source_id = sprintf("S%02d", 1:12), relation = "x", year = 2001:2012, estimate = y,
                  se = .05, delta = .3, delta_se = .05, anchor_type = "theory_derived",
                  anchor_id = "theory", anchor_year = 2000)
  d <- rbind(d, data.frame(source_id = "S99", relation = "y", year = 2010, estimate = .2, se = .05,
                           delta = .25, delta_se = .05, anchor_type = "theory_derived",
                           anchor_id = "theory", anchor_year = 2000))
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  expect_true(fit$rows$included[fit$rows$relation == "y"])
  chk <- qtp_check(fit, checks = "comparability", B = 0)
  expect_match(chk$flags$message[chk$flags$check == "labels_single"], "(1 of them scored)", fixed = TRUE)
  a <- print_advice(chk, "labels_single")
  expect_false(grepl("cannot be scored", a))
  expect_match(a, "no tau of their own", fixed = TRUE)
})

test_that("dependence advice points to x$dependence and uses the fit's clustering unit", {
  chk <- qtp_check(print_tpb_fit(), checks = "dependence", B = 0)
  a <- print_advice(chk, "icc_z")
  expect_false(grepl("summary(fit)", a, fixed = TRUE))
  expect_match(a, "in x$dependence", fixed = TRUE)
  expect_match(a, "one row per source", fixed = TRUE)
  # x$dependence holds the cluster-robust SEs and p-values of mean z and coverage.
  dep <- chk$dependence
  expect_true(all(c("z", "covered_95") %in% dep$score))
  expect_true(all(c("se_cr2", "p_cr2") %in% names(dep)))
  expect_false(anyNA(dep[dep$score %in% c("z", "covered_95"), c("se_cr2", "p_cr2")]))
  # summary(fit) clusters only the skill SEs.
  expect_false(any(c("mean_z_se", "coverage_95_se") %in% names(summary(print_tpb_fit()))))

  samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv", package = "qtpR"),
                      type = "samples")
  reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv", package = "qtpR"),
                      type = "reviews")
  rc <- qtp_check(suppressWarnings(qtp_reviews(samples, reviews)), checks = c("heterogeneity", "dependence"),
                  B = 0)
  a <- check_advice_for(c("icc_z", "icc_skill", "cluster_df", "few_clusters_relation"), rc)
  expect_true(all(grepl("paper", a)))
  expect_false(any(grepl("source", a)))
  expect_match(a[4L], "review x relation group results", fixed = TRUE)
  expect_false(any(grepl("{", a, fixed = TRUE)))
  # A review fit has no x$tau_sensitivity, so the tau advice does not point to it.
  expect_null(rc$tau_sensitivity)
  a <- check_advice_for(c("tau_dl_outside_ci", "tau_estimator_ratio"), rc)
  expect_false(any(grepl("tau_sensitivity", a)))
  expect_true(all(grepl("x$tau", a, fixed = TRUE)))
  het <- qtp_check(print_tpb_fit(), checks = "heterogeneity", B = 0)
  expect_false(is.null(het$tau_sensitivity))
  a <- check_advice_for(c("tau_dl_outside_ci", "tau_estimator_ratio"), het)
  expect_true(all(grepl("x$tau_sensitivity", a, fixed = TRUE)))
})

test_that("hq_bf_tau advice gives a computation that reproduces the check", {
  fit <- print_tpb_fit()
  chk <- qtp_check(fit, checks = "hq", B = 0)
  a <- print_advice(chk, "hq_bf_tau")
  expect_match(a, "qtp_hq(estimate, sqrt(se^2 + tau^2), delta, delta_se)$log_bf", fixed = TRUE)
  r <- fit$rows[fit$rows$included & !is.na(fit$rows$crps), ]
  bf <- qtp_hq(r$estimate, sqrt(r$se^2 + r$tau^2), r$delta, r$delta_se)$log_bf
  expect_equal(stats::median(bf, na.rm = TRUE), chk$hq$median_log_bf_tau)
  expect_identical(sum(!is.na(bf) & bf > 0 & abs(r$estimate - r$delta) > abs(r$estimate)),
                   as.integer(chk$hq$bf_tau_misleading))
})

test_that("every function and table named in the advice exists", {
  texts <- c(check_advice, unlist(check_advice_variants))
  calls <- unique(unlist(regmatches(texts, gregexpr("[A-Za-z_.][A-Za-z0-9_.]*(?=\\()", texts, perl = TRUE))))
  expect_true(all(c("qtp_fisher_z", "qtp_aggregate", "qtp_se_from_ci", "qtp_hq", "qtp_samples",
                    "qtp_reviews") %in% calls))
  ns <- asNamespace("qtpR")
  found <- vapply(calls, function(f) exists(f, envir = ns, mode = "function"), logical(1))
  expect_true(all(found), info = paste(calls[!found], collapse = ", "))
  qtp_calls <- grep("^(qtp|hq)_", calls, value = TRUE)
  expect_true(all(qtp_calls %in% getNamespaceExports("qtpR")))
  tabs <- unique(sub("^x\\$", "", unlist(regmatches(texts, gregexpr("x\\$[a-z_]+", texts)))))
  expect_true(all(tabs %in% check_result_names), info = paste(tabs, collapse = ", "))
  # The calls the advice spells out run on a fit.
  fit <- print_tpb_fit()
  expect_identical(nrow(qtp_aggregate(fit, "program")), 1L)
  expect_true(all(c("group", "mean_z", "coverage_95", "skill_crps") %in% names(qtp_aggregate(fit, "year"))))
  chk <- qtp_check(fit, checks = "integrity", B = 0)
  expect_s3_class(as.data.frame(chk, what = "duplicate_pairs"), "data.frame")
  # No placeholder survives.
  expect_false(any(grepl("{", check_advice_for(names(check_advice), chk), fixed = TRUE)))
  expect_false(any(grepl("{", check_advice_for(names(check_advice)), fixed = TRUE)))
})

test_that("the detail view lists checks that passed for some scores or forecasters", {
  x <- qtp_check(suppressWarnings(qtp(tpb_original(), commitment = "provided", reference = "none")),
                 checks = "influence", B = 0)
  s <- summary(x)
  expect_identical(s$verdict[s$check %in% c("influence_row", "influence_source")], c("PASS", "PASS"))
  expect_match(print_detail(x), "[PASS] influence_row (z), influence_source (z)", fixed = TRUE)

  chk <- qtp_check(print_tpb_fit(), checks = c("integrity", "calibration", "influence"), B = 0)
  det <- print_detail(chk)
  expect_match(det, "[PASS] influence_row (skill_crps, z), influence_source (skill_crps, z)", fixed = TRUE)
  expect_match(det, "[PASS] tails (reference)", fixed = TRUE)
  expect_match(det, "[PASS] within_relation_duplicates\n", fixed = TRUE)
  # Every check whose verdict is PASS is named on a [PASS] line, and every
  # check named there has a finding that passed.
  lines <- grep("^ +\\[PASS\\] ", strsplit(det, "\n")[[1L]], value = TRUE)
  pass <- unlist(strsplit(gsub(" \\([^)]*\\)", "", sub("^ +\\[PASS\\] ", "", lines)), ", ", fixed = TRUE))
  s <- summary(chk)
  expect_true(all(s$check[s$verdict == "PASS"] %in% pass))
  expect_true(all(pass %in% chk$flags$check[chk$flags$severity == "ok"]))
  expect_false(anyDuplicated(pass) > 0L)
})

test_that("a check without a short name is printed under its own name", {
  # Four relations past the cut-off are printed as one line.
  d <- small_program()
  d <- do.call(rbind, lapply(letters[1:4], function(r) transform(d, relation = r, delta = .9)))
  chk <- qtp_check(suppressWarnings(qtp(d, commitment = "provided", tau = .05)), checks = "comparability", B = 0)
  shown <- function() gsub("\\s+", " ", paste(utils::capture.output(print(chk, detail = TRUE)), collapse = " "))
  expect_match(shown(), "Commitment far from its later evidence in 4 relations", fixed = TRUE)
  chk$flags$check[chk$flags$check == "founder_deviation"] <- "new_check"
  expect_match(shown(), "new_check in 4 relations", fixed = TRUE)
})

test_that("the list of passed checks names the parts of a check that passed", {
  g <- data.frame(check = c("a", "b", "b", "tails", "tails", "influence_source", "influence_source"),
                  severity = c("ok", "ok", "note", "ok", "note", "ok", "warning"),
                  statistic = c("n", "n", "n", "tail_rate", "tail_rate", "shift_se_z", "shift_se_skill_log"),
                  id = c(NA, "x", "y", "reference", "commitment", "S1", "S2"))
  expect_identical(check_pass_names(g), c("a", "b", "tails (reference)", "influence_source (z)"))
})

test_that("a single odd study is named although the check passes", {
  # The first study is odd. The number is right, and its advantage comes from that study
  y <- c(1.6, .31, .25, .36, .28, .33, .22, .30, .35, .27, .29)
  d <- data.frame(relation = "a", source_id = paste0("s", 1:11), year = 2001:2011, estimate = y, se = .05,
                  delta = .3, delta_se = 0, anchor_type = "theory_derived", anchor_year = 2000)
  x <- qtp_check(suppressWarnings(qtp(d, commitment = "provided")), checks = "integrity", B = 0)
  f <- x$flags[x$flags$check == "outliers", ]
  expect_identical(c(as.character(f$severity), f$value), c("ok", "1"))
  expect_match(f$message, "^1 estimate lies more than 3 SD from the rest of its relation .*: s1 a \\(1.60\\)\\. So few can be chance")
  out <- paste(capture.output(print(x, detail = TRUE, width = 500)), collapse = "\n")
  expect_match(out, "[PASS] 1 estimate lies more than 3 SD", fixed = TRUE)
  expect_match(out, "Try: Inspect the listed rows in the source", fixed = TRUE)
  expect_no_match(out, "\\[PASS\\][^\n]*, outliers")
  # Without an odd study only the name of the check is listed
  d$estimate[1L] <- .32
  x <- qtp_check(suppressWarnings(qtp(d, commitment = "provided")), checks = "integrity", B = 0)
  out <- paste(capture.output(print(x, detail = TRUE, width = 500)), collapse = "\n")
  expect_match(out, "\\[PASS\\][^\n]*outliers")
  expect_no_match(out, "SD from the rest")
})

test_that("the advice of the influence checks fits the unit and the fit", {
  one <- list(settings = list(fit_class = "qtp_fit"))
  rev <- list(settings = list(fit_class = "qtp_review_fit"))
  expect_match(check_advice_for(c("influence_row", "influence_source"), one), "running average and in tau", fixed = TRUE)
  expect_match(check_advice_for(c("influence_row", "outliers"), one), "run qtp() again", fixed = TRUE)
  expect_match(check_advice_for(c("influence_sample", "influence_paper", "outliers"), rev),
               "run qtp_reviews\\(\\) again, and report both results.*still contains a sample that it pooled")
  expect_match(check_advice_for(c("influence_relation", "influence_review"), rev), "is what a new run gives, too", fixed = TRUE)
  expect_match(check_advice_for("influence_pair", rev), "A pair cannot be left out", fixed = TRUE)
})
