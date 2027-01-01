# Tests of qtp_check(): the synthetic known answers and the TPB values of the
# specification (sections 5 and 7), the random-number rule, the methods of
# the result and argument validation. The specification derived its TPB values
# from the data as originally analyzed, so these tests use that version
# (tpb_original(), before the corrections of issue #8). One test checks the
# corrected bundled data (tpb_data()).

# The default TPB fit and its check with B = 0, computed once.
check_tpb_fit <- local({
  fit <- NULL
  function() {
    if (is.null(fit))
      fit <<- suppressWarnings(qtp(tpb_original(), commitment = "provided"))
    fit
  }
})

# A TPB fit under other settings, computed once per setting.
check_tpb_variant <- local({
  fits <- list()
  function(...) {
    key <- paste(names(list(...)), unlist(list(...)), collapse = ";")
    if (is.null(fits[[key]])) fits[[key]] <<- suppressWarnings(qtp(tpb_original(), ...))
    fits[[key]]
  }
})

# 60 single-row sources of one relation with equal SEs and an off-target
# theory commitment (program E1 of the specification).
check_e1_fit <- local({
  fit <- NULL
  function() {
    if (is.null(fit)) {
      y <- chk_with_seed(1L, .3 + stats::rnorm(60, 0, sqrt(.1^2 + .05^2)))
      d <- data.frame(source_id = sprintf("S%02d", 1:60), relation = "x", year = rep(2001:2020, 3),
                      estimate = y, se = .05, delta = .45, delta_se = NA, anchor_type = "theory_derived",
                      anchor_id = "external", anchor_year = 2000)
      fit <<- suppressWarnings(qtp(d, commitment = "provided"))
    }
    fit
  }
})

check_tpb <- local({
  chk <- NULL
  function() {
    if (is.null(chk)) chk <<- qtp_check(check_tpb_fit(), B = 0)
    chk
  }
})

# `object` equals `expected` as printed with `digits` decimals.
expect_rounds <- function(object, expected, digits) {
  got <- as.numeric(unname(object))
  ok <- length(got) == length(expected) && all(!is.na(got)) &&
    all(abs(got - expected) <= .5 * 10^-digits * (1 + 1e-8))
  expect(ok, sprintf("got %s; expected %s to %s decimals", paste(signif(got, 6), collapse = ", "),
                     paste(expected, collapse = ", "), paste(unique(digits), collapse = "/")))
  invisible(object)
}

# Severities as words; a note past an untested cut-off is "past cut-off".
severity_word <- function(f) ifelse(f$untested_cutoff, "past cut-off", as.character(f$severity))

# Severity of each finding of `check`, named by id and sorted by name.
severity_by_id <- function(chk, check) {
  f <- chk$flags[chk$flags$check == check, ]
  x <- stats::setNames(severity_word(f), f$id)
  x[order(names(x), method = "radix")]
}

# Runs `code` and restores the caller's random-number state afterwards.
with_rng_kept <- function(code) {
  genv <- globalenv()
  had <- exists(".Random.seed", envir = genv, inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = genv, inherits = FALSE)
  on.exit(if (had) assign(".Random.seed", old, envir = genv) else
    if (exists(".Random.seed", envir = genv, inherits = FALSE)) rm(".Random.seed", envir = genv))
  force(code)
}

worst <- function(chk) {
  w <- summary(chk)
  stats::setNames(severity_word(w), w$check)
}

# ------------------------------------------------------------- known answers

test_that("tau estimators reproduce the BCG values and the closed forms", {
  bcg <- data.frame(tpos = c(4, 6, 3, 62, 33, 180, 8, 505, 29, 17, 186, 5, 27),
                    tneg = c(119, 300, 228, 13536, 5036, 1361, 2537, 87886, 7470, 1699, 50448, 2493, 16886),
                    cpos = c(11, 29, 11, 248, 47, 372, 10, 499, 45, 65, 141, 3, 29),
                    cneg = c(128, 274, 209, 12619, 5761, 1079, 619, 87892, 7232, 1600, 27197, 2338, 17825))
  y <- with(bcg, log((tpos / (tpos + tneg)) / (cpos / (cpos + cneg))))
  v <- with(bcg, 1 / tpos - 1 / (tpos + tneg) + 1 / cpos - 1 / (cpos + cneg))
  h <- tau_stats(y, v)
  expect_equal(h[["Q"]], 152.2330, tolerance = 1e-6)
  expect_equal(unname(h[c("tau2_DL", "tau2_PM", "tau2_REML")]), c(.3088, .3181, .3132), tolerance = 2e-3)
  expect_equal(unname(h[c("tau2_lo", "tau2_hi")]), c(.1197, 1.1115), tolerance = 2e-3)
  expect_equal(h[["I2"]], (152.2330 - 12) / 152.2330, tolerance = 1e-6)

  h <- tau_stats(c(.1, .3, .5, .2), rep(.01, 4))
  expect_equal(unname(h[c("tau2_DL", "tau2_PM", "tau2_REML")]),
               rep(stats::var(c(.1, .3, .5, .2)) - .01, 3), tolerance = 1e-6)
  h <- tau_stats(c(.3, .3, .3), rep(.01, 3))
  expect_equal(unname(h[c("Q", "tau2_DL", "tau2_PM", "tau2_REML", "tau2_lo", "tau2_hi")]), rep(0, 6))
  h <- tau_stats(c(0, .5), c(.01, .01))
  expect_equal(unname(h[c("Q", "tau2_DL", "tau2_PM")]), c(12.5, .115, .115), tolerance = 1e-6)
  expect_true(is.na(tau2_estimate(.3, .01, "PM")))

  r <- sqrt(tau_stats(c(.30, .32, .28, .31, .29, .33, .27, .31, .29, .30, .00),
                      c(rep(.0025, 10), 1e-6))[c("tau2_DL", "tau2_PM", "tau2_lo", "tau2_hi")])
  expect_equal(unname(r), c(.2093, .0905, .0621, .1607), tolerance = 1e-3)
  expect_gt(r[[1]], r[[4]])
  r <- sqrt(tau_stats(c(.50, .30, .40, .45, .35, .10, .12),
                      c(rep(.002, 5), 1e-5, 1e-5))[c("tau2_DL", "tau2_PM", "tau2_lo", "tau2_hi")])
  expect_equal(unname(r), c(.0475, .1530, .0962, .3415), tolerance = 1e-3)
  expect_lt(r[[1]], r[[3]])
  expect_gt(r[[2]] / r[[1]], 1.5)

  # PM always lies inside its own Q-profile interval.
  inside <- chk_with_seed(11L, vapply(1:25, function(i) {
    k <- sample(3:12, 1L)
    h <- tau_stats(stats::rnorm(k, 0, .2), stats::runif(k, .001, .05))
    h[["tau2_lo"]] <= h[["tau2_PM"]] + 1e-10 && h[["tau2_PM"]] <= h[["tau2_hi"]] + 1e-10
  }, logical(1)))
  expect_true(all(inside))
})

test_that("a k = 2 relation scored against its founder has |z| = 1", {
  d2 <- data.frame(source_id = c("A", "B"), relation = "x", year = c(2000, 2005), estimate = c(.3, .6),
                   se = .05, delta = .3, delta_se = .05, anchor_type = "historical", anchor_id = "A",
                   anchor_year = 2000)
  f2 <- suppressWarnings(qtp(d2, commitment = "provided", reference = "none"))
  expect_equal(f2$rows$z[2], 1, tolerance = 1e-6)
  expect_equal(f2$rows$pred_sd[2], .3, tolerance = 1e-6)
})

test_that("score_rows() and tau_rows() reproduce the fit", {
  fit <- check_tpb_fit()
  d <- fit$rows
  ev <- evidence_rows(d)
  expect_identical(score_rows(d, d$tau, d$tau_source, ev, fit$reference), d)
  expect_identical(tau_rows(d, ev, "relation", "DL")$tau, d$tau)
  qt <- qtp_tau(d$estimate[ev], d$se[ev], d$relation[ev])
  expect_identical(tau_by_group(d$estimate[ev], d$se[ev], d$relation[ev])[names(qt)], qt)
  skip_on_cran()
  pre <- check_tpb_variant(commitment = "provided", tau = "prequential")
  ev <- evidence_rows(pre$rows)
  t <- tau_rows(pre$rows, ev, "prequential", "DL")
  expect_identical(t$tau, pre$rows$tau)
  expect_identical(t$source, pre$rows$tau_source)
})

test_that("ICC, design effect and CR2 standard errors have their known values", {
  cl <- c(1, 1, 2, 2, 3, 3)
  ic <- chk_icc(1:6, cl)
  expect_equal(unname(ic[c("MSB", "MSW", "icc")]), c(8, .5, 7.5 / 8.5), tolerance = 1e-6)
  expect_equal(unname(chk_icc(c(1, -1, 1, -1, 1, -1), cl)[c("icc_raw", "icc")]), c(-1, 0))
  expect_true(is.na(chk_icc(1:4, 1:4)[["icc"]]))
  cr <- chk_cr2(1:6, cl)
  expect_equal(unname(cr[c("se_cr2", "se_cr1", "df", "G_eff")]),
               c(sqrt(32 * 1.5) / 6, sqrt(1.5 * 32) / 6, 2, 3), tolerance = 1e-6)
  dep <- check_dependence_table(data.frame(z = 1:6, covered_95 = TRUE, skill_crps = 1:6, skill_log = 1:6,
                                           .cluster = cl, .group = "g", .skill = TRUE))
  expect_equal(dep$deff[1], 1 + 7.5 / 8.5, tolerance = 1e-6)
  cr <- chk_cr2(c(1, 2, 3, 10), c("a", "b", "c", "d"))
  expect_equal(unname(cr[c("se_cr2", "df")]), c(sqrt(sum((c(1, 2, 3, 10) - 4)^2) / .75) / 4, 3),
               tolerance = 1e-6)
  # clubSandwich::coef_test(lm(x ~ 1), "CR2", test = "Satterthwaite") on an unbalanced example
  cl <- rep(1:12, times = c(1, 1, 2, 3, 5, 8, 1, 2, 2, 4, 10, 1))
  x <- chk_with_seed(3L, stats::rnorm(length(cl)) + stats::rnorm(12)[cl])
  expect_equal(unname(chk_cr2(x, cl)[c("se_cr2", "df", "p")]), c(.6123261, 6.031796, .6115254),
               tolerance = 1e-6)
})

test_that("leave-one-out means and CR2 SEs match direct computation", {
  cl <- rep(1:7, times = c(1, 3, 2, 5, 1, 4, 2))
  x <- chk_with_seed(5L, stats::rnorm(length(cl)))
  unit <- paste0("u", rep(1:9, length.out = length(cl)))
  lo <- chk_leave_out(x, cl, unit)
  direct <- t(vapply(lo$unit, function(u) chk_cr2(x[unit != u], cl[unit != u])[c("mean", "se_cr2")],
                     numeric(2)))
  expect_equal(lo$mean_without, unname(direct[, 1]), tolerance = 1e-10)
  expect_equal(lo$se_without, unname(direct[, 2]), tolerance = 1e-10)
  iu <- chk_leave_out(c(-1, -1, -1, -1, 6), paste0("r", 1:5), paste0("r", 1:5))
  expect_equal(iu$mean_without[5], -1)
  expect_equal(chk_leave_out(1:6, c(1, 1, 2, 2, 3, 3), c(1, 1, 2, 2, 3, 3))$mean_without[3], 2.5)
  xx <- c(1:10, 100)
  expect_equal(c(mean(xx), stats::median(xx), mean(xx, trim = .1)), c(155 / 11, 6, 6))
})

test_that("PIT statistics, coverage tests and resampling have their known values", {
  expect_equal(chk_ad_stat(0), -1 + 2 * log(2), tolerance = 1e-6)
  expect_equal(chk_ad_p(c(1.933, 2.492, 3.857)), c(.10, .05, .01), tolerance = 3e-2)
  expect_equal(chk_ad_p(c(NA, 0, -1)), c(NA, 1, 1))
  expect_equal(chk_ks(stats::qnorm(c(.1, .3, .5, .7, .9)))[["D"]], .1, tolerance = 1e-6)
  u <- c(.05, .2, .4, .9)
  expect_equal(chk_ad_stat(stats::qnorm(u)),
               -4 - sum((2 * (1:4) - 1) * (log(u) + log(1 - rev(u)))) / 4, tolerance = 1e-6)
  # Below double precision: computed through expm1, not rounded to zero.
  p <- chk_ad_p(20.807)
  expect_gt(p, 0)
  expect_lt(p, 1e-100)

  cv <- chk_coverage(c(rep(.1, 20), rep(2.5, 20)), rep(c("wide", "narrow"), each = 20), "c")
  expect_equal(unlist(cv[cv$group == "wide", c("cov50", "p_wide50")], use.names = FALSE), c(1, .5^20))
  expect_identical(stats::setNames(chk_verdict(cv, .025), cv$group),
                   c(narrow = "too narrow", wide = "too wide"))
  expect_identical(stats::setNames(chk_verdict_joint(cv, .025), cv$group),
                   c(narrow = "too narrow", wide = "too wide"))

  with_rng_kept({
    set.seed(5)
    a <- chk_resample(stats::rnorm(30), rep(1:10, 3), 50, 7L)
    s1 <- .Random.seed
    set.seed(5)
    invisible(stats::rnorm(30))
    expect_identical(s1, .Random.seed)
  })
  z <- stats::qnorm(stats::ppoints(30))
  expect_identical(chk_resample(z, rep(1:10, 3), 50, 7L), chk_resample(z, rep(1:10, 3), 50, 7L))
  expect_identical(dim(chk_resample(z, rep(1:10, 3), 50, 7L)), c(2L, 50L))
})

test_that("scale, effect types, founder deviation, trend and labels have their known values", {
  expect_equal(chk_mass_outside(.9, .1), stats::pnorm(-19) + stats::pnorm(-1), tolerance = 1e-6)
  expect_equal(chk_mass_outside(0, .5), 2 * stats::pnorm(-2), tolerance = 1e-6)
  expect_identical(chk_effect_type_map(c("r", "Disattenuated", "beta", "Z", NA)),
                   c("observed", "corrected", "partial", "unrecognized", NA))

  fd <- check_founder_table(list(list(relation = "x", anchor = "A", anchor_type = "historical", delta = .7,
                                      delta_se = NA, estimate = c(.1, .3, .5), se = rep(.1, 3), source = 1:3,
                                      label = "x")), "PM", .95)
  expect_equal(unlist(fd[c("tau_later", "later_mean", "dev_tau", "dev_z")], use.names = FALSE),
               c(sqrt(.03), .3, .4 / sqrt(.03), .4 / sqrt(.03 + .04 / 3)), tolerance = 1e-6)
  fd0 <- check_founder_table(list(list(relation = "x", anchor = "A", anchor_type = "historical", delta = .7,
                                       delta_se = .1, estimate = c(.3, .3, .3), se = rep(.1, 3), source = 1:3,
                                       label = "x")), "PM", .95)
  expect_true(is.na(fd0$dev_tau))
  expect_equal(fd0$dev_z, .4 / sqrt(.01 / 3 + .01), tolerance = 1e-6)
  # Without delta_se a commitment that is no theory value has no p-value
  expect_true(is.na(fd$p_off))

  yr <- 2000:2011
  yv <- .3 + .01 * (yr - 2000) + c(.02, -.01, 0, .01, -.02, .03, -.03, 0, .01, -.01, .02, -.02)
  tr <- chk_wls(yv, (yr - 2000) / 10, rep(1, 12))
  lmr <- summary(stats::lm(yv ~ I((yr - 2000) / 10)))$coefficients
  expect_equal(unname(tr[c("slope", "se_slope", "p")]), unname(lmr[2, c(1, 2, 4)]), tolerance = 1e-6)

  lb <- check_label_table(data.frame(relation = c("A_to_B", "a_to_b", "A_to_B_sub", "A_to_B.x", "C_to_D",
                                                  "A_to_B"), .scored = FALSE))
  expect_equal(c(sum(lb$case_duplicate), sum(!is.na(lb$variant_of)), sum(lb$single_row)), c(2, 2, 4))
  expect_identical(lb$variant_of[lb$label == "A_to_B_sub"], "A_to_B")
})

test_that("integrity tables have their known values", {
  dd <- data.frame(source_id = "S", relation = rep(c("R1", "R2", "R3"), c(3, 3, 1)),
                   estimate = c(.1, .2, .3, .1, .2, .3, .2), se = .05, .scored = TRUE)
  du <- check_duplicate_tables(dd)
  expect_identical(du$links$shared, c(3L, 1L, 1L))
  expect_identical(paste(du$links$rel_a, du$links$rel_b), c("R1 R2", "R1 R3", "R2 R3"))
  expect_equal(du$links$share_smaller, c(1, 1, 1))
  expect_null(check_duplicate_tables(dd[dd$relation == "R1", ])$links)

  ci <- check_ci_table(data.frame(.row = 1:4, source_id = c("a", "b", "c", "d"), relation = "x",
                                  estimate = c(.33, .5, .5, .5), se = c(.1, .051, .1, .05),
                                  ci_lower = c(NA, .4, .4, .6), ci_upper = c(.28, .6, .6, .4)),
                       c("ci_lower", "ci_upper"), .005, c(.75, 4 / 3))
  expect_identical(c(ci$one_missing[1], ci$outside[1], ci$se_mismatch[3], ci$reversed[4], ci$se_mismatch[2],
                     ci$se_mismatch[4]), c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE))

  rows <- data.frame(estimate = .3, se = c(.02 / 3.92, .0123, .03 / 3.92), .row = 1:3, .scored = TRUE)
  sr <- check_se_rounding(rows, rows, qtp_check_thresholds())
  expect_identical(c(sr$rounded, sr$rel_err_25), c(2L, 2L))
  expect_identical(check_se_rounding(rows[2, ], rows[2, ], qtp_check_thresholds())$rounded, 0L)

  found <- list()
  cf <- list(scale = list(scale = "r"), n_col = NULL,
             rows = data.frame(estimate = .3, se = .091, source_id = "a", relation = "x"))
  im <- check_implied_n(cf, qtp_check_thresholds(), function(...) found[[length(found) + 1L]] <<- list(...),
                        function(...) stop("skipped"))
  expect_equal(im$q50, 101, tolerance = 1e-6)
  expect_identical(found[[1]][[8]], "ok")

  ev <- data.frame(relation = "x", source_id = paste0("s", 1:7), year = 2000:2006,
                   estimate = c(.40, .42, .38, .41, .39, .40, -.30), se = .02, delta = .4, .row = 1:7)
  sg <- check_sign_table(ev, "PM", 4, 3)
  expect_identical(sg$sign_suspect, c(rep(FALSE, 6), TRUE))
})

test_that("tau-aware HQ decisions have their known values", {
  rows <- data.frame(relation = "x", estimate = c(.3, .2), se = .05, year = c(2000, 2001))
  s <- cbind(rows, delta = .3, tau = .1, z = 0, signed_scaled = c(.045, .02), hq_signed = c(18, 6),
             delta_se = .05, bf_misleading = FALSE, log_bf = 1, .row = 1:2)
  s$log_lr <- s$delta * (s$estimate - s$delta / 2) / s$se^2
  expect_equal(s$log_lr, c(18, 6))
  expect_equal(s$delta * (s$estimate - .15) / (s$se^2 + .01), c(3.6, 1.2))
  hq <- check_hq_tables(list(scored = s, rows = rows, ev = c(TRUE, TRUE), mode = "relation",
                             alpha = .05, beta = .05), "DL")
  expect_equal(hq$summary$U, log(.95 / .05))
  expect_identical(hq$summary$fit_tau_changed, 1L)
  expect_identical(hq$rows$fit_tau, c("corroborate", "dead zone"))
})

# ------------------------------------------------------------- TPB values

test_that("TPB integrity checks give the specified values", {
  chk <- check_tpb()
  du <- chk$duplicates
  expect_identical(c(nrow(du$pairs), sum(du$pairs$rows), sum(du$pairs$scored)), c(27L, 54L, 51L))
  mc <- du$links[du$links$source_id == "McEachan2011" & du$links$shared >= 4, ]
  expect_identical(paste(mc$rel_a, mc$rel_b, mc$shared, mc$rows_a, mc$rows_b),
                   c("Att_to_Beh SN_to_Int 6 6 6", "Att_to_Int PBC_to_Beh 6 6 6",
                     "Int_to_Beh PB_to_Beh 4 6 4", "PBC_to_Int SN_to_Beh 4 6 6"))
  expect_identical(nrow(du$links), 10L)

  sg <- chk$sign
  expect_identical(c(nrow(sg), sum(sg$sign_suspect), sum(sg$outlier)), c(324L, 5L, 9L))
  sus <- sg[sg$sign_suspect, ]
  sus <- sus[order(sus$source_id, sus$relation), ]
  expect_identical(paste(sus$source_id, sus$relation),
                   c("Li2019 Int_to_Beh", "Li2019 PBC_to_Beh", "TopaMoriano2010 Att_to_PBC",
                     "TopaMoriano2010 PBC_to_Beh", "TopaMoriano2010 PBC_to_Int"))
  expect_rounds(sus$rstudent, c(-7.07, -3.87, -6.24, -3.71, -8.22), 2)

  sr <- chk$se_rounding
  expect_identical(c(sr$rows, sr$rounded, sr$rel_err_25, sr$scored_rel_err_25), c(478L, 289L, 32L, 25L))
  expect_rounds(sr$share, .6046, 4)
  expect_rounds(sr$hq_share, .397, 3)

  im <- chk$implied_n
  expect_rounds(im$q0, 7.45, 2)
  expect_rounds(unlist(im[c("q05", "q50", "q95", "q100")]), c(49, 667, 22592, 90906), 0)
  expect_identical(im$rows_lt_10, 1L)

  sev <- worst(chk)
  expect_identical(sev[c("duplicate_values", "ci_consistency", "sign_suspect", "outliers", "se_rounding",
                         "implied_n", "within_relation_duplicates")],
                   c(duplicate_values = "past cut-off", ci_consistency = "skipped", sign_suspect = "past cut-off",
                     outliers = "note", se_rounding = "past cut-off", implied_n = "past cut-off",
                     within_relation_duplicates = "ok"))
})

test_that("TPB heterogeneity checks give the specified values", {
  chk <- check_tpb()
  rel <- c("Att_to_Int", "SN_to_Int", "Int_to_Beh", "PBC_to_Int", "PBC_to_Beh", "Att_to_Beh", "SN_to_Beh",
           "Att_to_SN", "Att_to_PBC", "SN_to_PBC", "PB_to_Beh", "PB_to_Int")
  tt <- chk$tau[match(rel, chk$tau$relation), ]
  expect_identical(tt$k, c(49L, 48L, 46L, 45L, 35L, 27L, 25L, 15L, 13L, 11L, 5L, 5L))
  expect_rounds(tt$Q, c(6145.2, 2743.2, 2255.9, 16716.6, 7605.4, 19941.0, 577.6, 993.6, 15379.3, 1844.7,
                        34.8, 38.8), 1)
  expect_rounds(tt$I2, c(.992, .983, .980, .997, .996, .999, .958, .986, .999, .995, .885, .897), 3)
  expect_rounds(tt$tau_DL, c(.1262, .1008, .0818, .2501, .2475, .3834, .1073, .0838, .4106, .1581, .1047,
                             .1585), 4)
  expect_rounds(tt$tau_PM, c(.1029, .0752, .1526, .1322, .1668, .1244, .1066, .0794, .2242, .1254, .1043,
                             .1329), 4)
  expect_rounds(tt$tau_REML, c(.1065, .0804, .1533, .1386, .1707, .1288, .1065, .0818, .2292, .1300, .1051,
                               .1452), 4)
  expect_rounds(tt$tau_lo, c(.0843, .0611, .1240, .1083, .1325, .0963, .0795, .0569, .1604, .0859, .0511,
                             .0692), 4)
  expect_rounds(tt$tau_hi, c(.1306, .0962, .1954, .1686, .2225, .1731, .1541, .1274, .3707, .2239, .3287,
                             .4081), 4)
  expect_identical(tt$dl_outside_ci, c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE,
                                       FALSE))
  expect_rounds(tt$loo_ratio, c(.488, .878, .867, .269, .418, .295, .849, .844, .309, .711, .841, .301), 3)
  expect_rounds(tt$q_share[1:5], c(.709, .261, .275, .817, .646), 3)
  expect_rounds(c(tt$loo_min[1], tt$loo_max[1]), c(.0616, .1384), 4)

  k2 <- chk$tau[chk$tau$k == 2L & chk$tau$scored > 0L, ]
  expect_identical(c(nrow(k2), sum(k2$scored)), c(17L, 17L))
  expect_equal(k2$tau_DL, k2$tau_PM, tolerance = 1e-8)
  k34 <- chk$tau[chk$tau$k %in% 3:4 & chk$tau$scored > 0L, ]
  expect_identical(c(nrow(k34), sum(k34$scored)), c(6L, 12L))
  expect_rounds(max(k34$tau_hi), 1.787, 3)
  expect_identical(k34$relation[which.max(k34$tau_hi)], "PBC_to_SN")

  f <- chk$flags
  expect_setequal(f$id[f$check == "tau_dl_outside_ci"],
                  c("Att_to_Beh", "Att_to_PBC", "Int_to_Beh", "PBC_to_Beh", "PBC_to_Int", "SN_to_Int"))
  expect_setequal(f$id[f$check == "tau_influential_row"],
                  c("Att_to_Beh", "Att_to_Int", "Att_to_PBC", "PB_to_Int", "PBC_to_Beh", "PBC_to_Int"))

  ts <- chk$tau_sensitivity
  expect_identical(ts$model, c("fit", "PM", "REML", "LOO_DL"))
  expect_rounds(ts$mean_z, c(-.3767, -.5369, -.5195, -.4152), 4)
  expect_rounds(ts$mean_z2, c(1.2477, 1.9327, 1.8231, 1.6419), 4)
  expect_rounds(ts$coverage_95, c(.9032, .8123, .8211, .8944), 4)
  expect_rounds(ts$skill_crps, c(-.0513, -.0592, -.0589, -.0513), 4)
  expect_rounds(ts$skill_log, c(-.4229, -.7070, -.6810, -.3660), 4)
  expect_identical(attr(ts, "loo_fallback"), 17L)

  expect_identical(worst(chk)[c("tau_dl_outside_ci", "tau_estimator_ratio", "tau_influential_row",
                                "tau_k_small", "tau_fallback", "tau_sensitivity", "tau_hindsight")],
                   c(tau_dl_outside_ci = "past cut-off", tau_estimator_ratio = "ok", tau_influential_row = "past cut-off",
                     tau_k_small = "note", tau_fallback = "ok", tau_sensitivity = "note",
                     tau_hindsight = "note"))
  # The two rescoring checks are notes that give the figures and say that no
  # threshold is warranted (CHB-016).
  ts_f <- f[f$check %in% c("tau_sensitivity", "tau_hindsight"), ]
  expect_identical(ts_f$threshold, rep("descriptive: no threshold is warranted", 2L))
  expect_true(all(grepl("no threshold for a change is warranted", ts_f$message, fixed = TRUE)))
  expect_match(ts_f$message[ts_f$check == "tau_sensitivity"], "95% coverage 0.812 (fit 0.903)", fixed = TRUE)
})

test_that("TPB dependence checks give the specified values", {
  chk <- check_tpb()
  dp <- chk$dependence
  expect_identical(dp$score, c("z", "covered_95", "skill_crps", "skill_log"))
  expect_identical(c(dp$n, dp$clusters, dp$largest_cluster),
                   c(341L, 341L, 339L, 339L, rep(51L, 4), rep(50L, 4)))
  expect_rounds(dp$G_eff, c(22.91, 22.91, 22.73, 22.73), 2)
  expect_rounds(dp$icc, c(.3268, .0737, .0438, .0897), 4)
  expect_rounds(dp$deff, c(5.537, 2.023, 1.609, 2.249), 3)
  expect_rounds(dp$n_eff, c(61.6, 168.6, 210.6, 150.7), 1)
  expect_rounds(dp$mean, c(-.3767, .9032, -.0513, -.4229), 4)
  expect_rounds(dp$se_naive, c(.05703, .01603, .00464, .05447), 5)
  expect_rounds(dp$se_cr1, c(.06726, .01914, .00282, .04689), 5)
  expect_rounds(dp$se_cr2, c(.06775, .02003, .00283, .04684), 5)
  expect_rounds(dp$df_satt, c(22.08, 22.08, 21.90, 21.90), 2)
  expect_equal(dp$p_cr2, c(1.35e-5, .029, 1.1e-14, 7.8e-9), tolerance = .05)
  expect_identical(chk$overlap$state, "unknown")
  expect_identical(worst(chk)[c("icc_z", "icc_skill", "cluster_df", "few_clusters_relation", "overlap")],
                   c(icc_z = "past cut-off", icc_skill = "note", cluster_df = "note", few_clusters_relation = "note",
                     overlap = "note"))
  expect_match(chk$flags$message[chk$flags$check == "few_clusters_relation"], "24 of 34 relations")
})

test_that("TPB calibration checks give the specified values", {
  chk <- check_tpb()
  cal <- chk$calibration
  expect_identical(cal$forecaster, c("commitment", "reference"))
  expect_identical(cal$n, c(341L, 339L))
  expect_rounds(cal$ks_D, c(.1548, .0761), 4)
  expect_equal(cal$ks_p[1], 1.6e-7, tolerance = .05)
  expect_rounds(cal$ks_p[2], .0396, 4)
  expect_rounds(cal$ad_A2, c(20.81, 4.82), 2)
  expect_lt(cal$ad_p[1], 1e-6)
  expect_rounds(cal$ad_p[2], .0035, 4)
  expect_rounds(cal$tail_low, c(.0850, .0206), 4)
  expect_rounds(cal$tail_high, c(.0117, .0147), 4)
  expect_identical(c(cal$n_tail_low, cal$n_tail_high, cal$z3_obs), c(29L, 7L, 4L, 5L, 3L, 2L))
  expect_rounds(cal$z3_exp, c(.92, .92), 2)
  expect_identical(cal$deciles, c("59 40 40 38 37 40 29 25 19 14", "21 27 31 36 46 51 44 33 33 17"))
  expect_true(all(is.na(cal$src_ad_p_median)))

  cv <- chk$coverage
  rel <- c("Att_to_Int", "SN_to_Int", "Int_to_Beh", "PBC_to_Int", "PBC_to_Beh", "Att_to_Beh", "SN_to_Beh",
           "Att_to_SN", "Att_to_PBC", "SN_to_PBC")
  cc <- cv[cv$forecaster == "commitment", ][match(rel, cv$group[cv$forecaster == "commitment"]), ]
  rc <- cv[cv$forecaster == "reference", ][match(rel, cv$group[cv$forecaster == "reference"]), ]
  expect_identical(cc$n, c(48L, 47L, 45L, 44L, 34L, 26L, 24L, 14L, 12L, 10L))
  expect_rounds(c(cc$cov50[1], cc$cov95[1], cc$cov50[6]), c(0, .479, .192), 3)
  # With the shared commitment error in the null, Att_to_Beh (50% coverage
  # .192, p .094) and Att_to_PBC are no longer flagged; founder_deviation
  # tests Att_to_Beh's commitment location directly. The verdicts of the joint
  # test equal those of the former rule here.
  expect_identical(cc$verdict, c("too narrow", "too wide", "ok", "too wide", "too wide", "ok", "ok",
                                 "ok", "ok", "ok"))
  expect_identical(rc$verdict, c("too wide", "ok", "too narrow", "too wide", "too wide", "too wide", "ok", "ok",
                                 "too wide", "ok"))
  # Groups with fewer than 5 rows get no verdict.
  expect_true(all(is.na(cv$verdict[cv$n < 5L])))
  expect_true(all(!is.na(cv$verdict[cv$n >= 5L])))

  sc <- chk$scale
  expect_identical(c(sc$gt_01, sc$gt_05), c(175L, 93L, 168L, 41L))
  expect_rounds(sc$share_gt_05, c(.493, .121), 3)
  expect_rounds(sc$max, c(.352, .351), 3)
  expect_match(chk$flags$message[chk$flags$check == "scale_bounds"], "73 rows have |r| > .5", fixed = TRUE)

  # Under the Holm cap across the 10 tested relations, Att_to_Int (joint p
  # .0027, Holm-adjusted .027) and the reference's Int_to_Beh give notes.
  expect_rounds(cc$p_narrow[1], .0027, 4)
  expect_rounds(cc$p_narrow_holm[1], .027, 3)
  expect_equal(cc$p_narrow_holm[1], min(1, 10 * cc$p_narrow[1]), tolerance = 1e-12)
  expect_identical(severity_by_id(chk, "coverage_narrow"), c(Att_to_Int = "note"))
  # The reason is that tau was estimated, and no p would give a warning
  expect_match(chk$flags$threshold[chk$flags$check == "coverage_narrow"],
               "at most a note, because tau was estimated", fixed = TRUE)
  expect_no_match(chk$flags$message[chk$flags$check == "coverage_narrow"], "Holm-adjusted p is not below")
  expect_identical(worst(chk)[c("pit_commitment", "pit_reference", "tails", "coverage_narrow",
                                "coverage_wide", "ref_coverage_narrow", "ref_coverage_wide", "scale_bounds")],
                   c(pit_commitment = "note", pit_reference = "note", tails = "past cut-off",
                     coverage_narrow = "note", coverage_wide = "past cut-off", ref_coverage_narrow = "note",
                     ref_coverage_wide = "warning", scale_bounds = "past cut-off"))
  tails <- chk$flags[chk$flags$check == "tails", ]
  expect_identical(as.character(tails$severity[match(c("commitment", "reference"), tails$id)]),
                   c("note", "ok"))
  expect_identical(tails$untested_cutoff[match(c("commitment", "reference"), tails$id)], c(TRUE, FALSE))
})

test_that("TPB resampled PIT p-values match the specification (B = 1000, seed 1)", {
  skip_on_cran()
  chk <- qtp_check(check_tpb_fit(), checks = "calibration", B = 1000, seed = 1)
  cal <- chk$calibration
  near <- function(x, y) expect_lte(max(abs(x - y)), .02)
  # Every TPB commitment carries tau (anchor_tau_share 1), so about half of
  # each row's predictive variance is shared within its relation, and the
  # p-values are simulated under that shared-error null. Treating the
  # commitments as exact gave .0126 and .00315 (serious).
  expect_identical(cal$null_sims, c(2000L, 2000L))
  near(cal$shared_r2, c(.459, .060))
  near(cal$src_ks_p_median, c(.161, .378))
  near(cal$src_ad_p_median, c(.130, .276))
  near(cal$src_ks_share_p05, c(.094, .026))
  near(cal$src_ad_share_p05, c(.144, .028))
  near(cal$ad_p, c(.134, .004))
  expect_identical(worst(chk)[c("pit_commitment", "pit_reference", "pit_interpretation")],
                   c(pit_commitment = "ok", pit_reference = "note", pit_interpretation = "ok"))
  expect_identical(chk$settings$seed, 1L)
})

test_that("TPB comparability checks give the specified values", {
  chk <- check_tpb()
  fd <- chk$founder
  expect_identical(nrow(fd), 12L)
  expect_identical(sum(fd$dev > 0), 7L)
  top <- fd[match(c("Att_to_Beh", "Att_to_Int", "SN_to_PBC", "SN_to_Beh"), fd$relation), ]
  expect_identical(top$anchor, c("Kim1993a", "Kim1993b", "Rivis2003", "Hausenblas1997"))
  expect_identical(top$k_later, c(26L, 48L, 10L, 24L))
  expect_rounds(top$later_mean, c(.336, .509, .341, .284), 3)
  expect_rounds(top$tau_later, c(.0862, .0893, .1048, .1041), 4)
  expect_rounds(top$dev_tau, c(5.27, 4.05, -2.39, -1.87), 2)
  expect_rounds(top$dev_z, c(5.15, 3.90, -2.25, -1.42), 2)
  others <- fd[!fd$relation %in% top$relation, ]
  expect_lte(max(abs(others$dev_tau), na.rm = TRUE), .965)
  expect_lte(max(abs(others$dev_z)), .835)
  expect_identical(severity_by_id(chk, "founder_deviation"),
                   c(Att_to_Beh = "past cut-off", Att_to_Int = "past cut-off", SN_to_PBC = "past cut-off"))

  tr <- chk$trend
  t3 <- tr[match(c("SN_to_PBC", "Att_to_Int", "SN_to_Int"), tr$relation), ]
  expect_rounds(t3$trend_per_decade, c(.174, -.036, .030), 3)
  expect_rounds(t3$trend_se[1], .038, 3)
  expect_rounds(t3$trend_p, c(.0013, .047, .051), c(4, 3, 3))
  expect_gte(min(tr$trend_p[!tr$relation %in% t3$relation]), .11)
  expect_identical(sum(!is.na(tr$pet_p)), 10L)
  expect_rounds(min(tr$pet_p, na.rm = TRUE), .426, 3)
  expect_identical(t3$sources, c(11L, 40L, 39L))
  expect_identical(t3$pairs, c(5L, 20L, 19L))
  expect_rounds(t3$pair_trend_per_decade, c(.139, -.019, .056), 3)
  expect_rounds(t3$pair_trend_p, c(.051, .490, .0037), c(3, 3, 4))
  expect_gte(min(tr$pair_trend_p[!tr$relation %in% t3$relation]), .22)
  expect_identical(severity_by_id(chk, "trend"), c(SN_to_Int = "warning"))

  lb <- chk$labels
  expect_identical(lb$label[lb$case_duplicate], c("PBC_to_Int", "PBC_to_int"))
  v <- lb[!is.na(lb$variant_of), ]
  expect_identical(c(nrow(v), sum(v$rows), sum(v$scored)), c(30L, 31L, 1L))
  expect_identical(v$label[v$scored > 0], "Int_to_Beh_IntentionMeasure")
  expect_setequal(unique(v$variant_of), c("AA_to_Int", "DN_to_Int", "Int_to_Beh", "Int_to_Beh_Goal",
                                          "MN_to_Int", "PastBeh_to_Beh"))
  expect_identical(c(nrow(lb), sum(lb$single_row), sum(lb$scored[lb$single_row])), c(144L, 108L, 0L))

  expect_identical(chk$flags$value[chk$flags$check == "converted_rows"], 9)
  expect_identical(worst(chk)[c("effect_type", "founder_deviation", "trend", "pet", "labels_case",
                                "labels_variants", "labels_single", "converted_rows")],
                   c(effect_type = "note", founder_deviation = "past cut-off", trend = "warning", pet = "ok",
                     labels_case = "past cut-off", labels_variants = "past cut-off", labels_single = "note",
                     converted_rows = "note"))
})

test_that("TPB influence checks give the specified values", {
  chk <- check_tpb()
  inf <- chk$influence
  key <- paste(inf$score, inf$unit_type)
  inf <- inf[match(c("skill_crps row", "skill_crps source", "skill_crps relation", "skill_log row",
                     "skill_log source", "skill_log relation", "z row", "z source", "z relation"), key), ]
  expect_rounds(inf$mean[c(1, 4, 7)], c(-.0513, -.4229, -.3767), 4)
  expect_rounds(inf$se_cr2[c(1, 4, 7)], c(.00283, .0468, .0677), c(5, 4, 4))
  expect_rounds(inf$median[c(4, 7)], c(-.286, -.315), 3)
  expect_rounds(inf$median[1], -.0198, 4)
  expect_rounds(inf$trimmed10[c(1, 4, 7)], c(-.0396, -.332, -.341), 3)
  expect_true(startsWith(inf$top_unit[1], "Lin2020 Att_to_Int (2020)"))
  expect_true(startsWith(inf$top_unit[4], "Li2019 Int_to_Beh (2019)"))
  expect_true(startsWith(inf$top_unit[7], "Li2019 Int_to_Beh (2019)"))
  expect_identical(inf$top_unit[c(2, 3, 5, 6, 8, 9)],
                   c("McEachan2016", "Att_to_Int", "Li2019", "Att_to_Int", "TopaMoriano2010", "Att_to_Int"))
  expect_rounds(inf$top_shift[c(1, 2)], c(.00078, -.00104), 5)
  expect_rounds(inf$top_shift[c(4, 5, 7, 8)], c(-.0342, -.0362, .0186, .0318), 4)
  expect_rounds(inf$top_shift[c(3, 6, 9)], c(.0245, .257, .258), 3)
  expect_rounds(inf$top_se_without[c(1, 2, 3)], c(.00280, .00268, .00256), 5)
  expect_rounds(inf$top_se_without[4:9], c(.0294, .0297, .0440, .0626, .0594, .0721), 4)
  expect_rounds(inf$top_shift_se, c(.28, -.39, 9.57, -1.16, -1.22, 5.84, .30, .53, 3.58), 2)
  expect_identical(worst(chk)[c("influence_row", "influence_source", "influence_relation", "skill_log_tails")],
                   c(influence_row = "past cut-off", influence_source = "past cut-off", influence_relation = "note",
                     skill_log_tails = "note"))
})

test_that("TPB HQ checks give the specified values", {
  h <- check_tpb()$hq
  expect_identical(c(h$witte_corroborate, h$witte_disconfirm, h$witte_dead), c(286L, 39L, 16L))
  expect_identical(c(h$fit_tau_corroborate, h$fit_tau_disconfirm, h$fit_tau_dead, h$fit_tau_changed),
                   c(151L, 8L, 182L, 166L))
  expect_identical(c(h$aux_tau_corroborate, h$aux_tau_disconfirm, h$aux_tau_dead, h$aux_tau_changed),
                   c(196L, 19L, 126L, 110L))
  expect_identical(h$corroborate_but_z_gt_1.96, 21L)
  expect_rounds(h$tq_signed, 20.11, 2)
  expect_rounds(c(h$top5_share, h$hq_unscaled_top5_share), c(.057, .392), 3)
  expect_rounds(c(h$top5_abs_share, h$hq_unscaled_top5_abs_share), c(.048, .258), 3)
  expect_rounds(h$n_eff_tq, 236, 0)
  expect_rounds(h$hq_unscaled_total, 126970, 0)
  expect_identical(c(h$bf_misleading, h$bf_tau_misleading), c(13L, 0L))
  expect_rounds(c(h$median_log_bf, h$median_log_bf_tau), c(58.75, 2.28), 2)
  expect_identical(worst(check_tpb())[c("hq_dead_zone", "hq_tau_decisions", "hq_concentration", "hq_bf_tau",
                                        "hq_se_rounding")],
                   c(hq_dead_zone = "ok", hq_tau_decisions = "past cut-off", hq_concentration = "note",
                     hq_bf_tau = "note", hq_se_rounding = "past cut-off"))
})

test_that("the corrected bundled TPB data no longer fail the checks that found the errors of issue #8", {
  chk <- qtp_check(suppressWarnings(qtp(tpb_data(), commitment = "provided")), B = 0)
  s <- summary(chk)
  verdict <- stats::setNames(s$verdict, s$check)
  # On the original data duplicate_values (McEachan 2011) and founder_deviation
  # (Kim & Hunter 1993) pass their cut-offs. founder_deviation did so for SN_to_PBC
  # until row 445 joined that label (data-raw/tpb-corrections-6.csv, group C).
  expect_identical(unname(verdict[c("duplicate_values", "founder_deviation")]), c("NOTE", "PASS"))
  expect_false(any(chk$flags$check == "duplicate_values" & chk$flags$untested_cutoff))
  # Row 112 (Kim & Hunter, 1993b) is set apart since data-raw/tpb-corrections-12.csv,
  # so Att_to_Int starts from Van den Putte (1993)
  kim <- chk$founder[chk$founder$anchor %in% c("Kim1993a", "Kim1993b", "VanDenPutte1993"), ]
  expect_true(all(c("Att_to_Beh", "Att_to_Int") %in% kim$relation))
  expect_identical(kim$anchor[match(c("Att_to_Beh", "Att_to_Int"), kim$relation)], c("Kim1993a", "VanDenPutte1993"))
  expect_true(all(abs(kim$dev_z) <= 2))
  expect_false("FAIL" %in% s$verdict)
})

# ------------------------------------------------------------- other settings

test_that("other fit settings give the specified tau sensitivity", {
  skip_on_cran()
  sens <- function(...) qtp_check(check_tpb_variant(...), checks = "heterogeneity", B = 0)$tau_sensitivity
  pre <- sens(commitment = "provided", tau = "prequential")
  expect_rounds(pre$mean_z2[1], 3.46, 2)
  expect_rounds(pre$coverage_95[1], .865, 3)
  expect_rounds(pre$skill_log, c(.182, -.076, -.064, -.366), 3)
  ear <- sens(commitment = "earliest")
  expect_rounds(ear$coverage_95[1:2], c(.973, .909), 3)
  expect_rounds(ear$skill_log[1:2], c(-.181, -.356), 3)
  chk <- qtp_check(check_tpb_variant(commitment = "provided", holdout = "none"), checks = "heterogeneity", B = 0)
  expect_identical(chk$settings$n_scored, 478L)
  expect_rounds(chk$tau_sensitivity$coverage_95, c(.931, .866, .872, .921), 3)
})

test_that("edge cases: single-row sources, one relation, equal SEs, tiny p-values", {
  chk <- qtp_check(check_e1_fit(), B = 50, seed = 1)
  dp <- chk$dependence
  expect_true(all(is.na(dp$icc)))
  expect_equal(dp$deff, rep(1, 4))
  expect_equal(dp$df_satt[1], 59, tolerance = 1e-8)
  sev <- worst(chk)
  expect_identical(sev[["icc_z"]], "ok")
  expect_identical(sev[["pit_commitment"]], "past cut-off")
  expect_identical(sev[["pet"]], "skipped")
  expect_identical(sev[["influence_relation"]], "skipped")
  expect_match(chk$flags$message[chk$flags$check == "pit_interpretation"], "finding about the commitments")
  expect_identical(nrow(chk$coverage), 2L)
  # Tiny AD p-values stay positive.
  expect_gt(check_tpb()$calibration$ad_p[1], 0)
  expect_equal(check_tpb()$calibration$ad_p[1], 5.212e-139, tolerance = 1e-3)

  # A relation with fewer than 5 scored rows gets no coverage verdict.
  small <- suppressWarnings(qtp(small_program(), commitment = "provided"))
  chk <- qtp_check(small, checks = "calibration", B = 0)
  expect_true(all(is.na(chk$coverage$verdict)))
  expect_false(any(chk$flags$check %in% c("coverage_narrow", "coverage_wide") & chk$flags$severity > "ok"))
})

# ------------------------------------------------------------- seeds and RNG

test_that("a supplied seed leaves the caller's RNG untouched; seed = NULL uses one draw", {
  fit <- check_e1_fit()
  with_rng_kept({
    set.seed(2026)
    before <- .Random.seed
    chk <- qtp_check(fit, checks = "calibration", B = 20, seed = 7)
    expect_identical(.Random.seed, before)
    expect_identical(chk$settings$seed, 7L)
    expect_identical(chk$calibration, qtp_check(fit, checks = "calibration", B = 20, seed = 7)$calibration)

    set.seed(2026)
    chk <- qtp_check(fit, checks = "calibration", B = 20)
    after <- .Random.seed
    set.seed(2026)
    drawn <- sample.int(.Machine$integer.max, 1L)
    expect_identical(after, .Random.seed)
    expect_identical(chk$settings$seed, drawn)
    expect_identical(chk$calibration,
                     qtp_check(fit, checks = "calibration", B = 20, seed = drawn)$calibration)

    set.seed(2026)
    chk <- qtp_check(fit, checks = "calibration", B = 0)
    expect_identical(.Random.seed, before)
    expect_true(is.na(chk$settings$seed))
  })
})

# ------------------------------------------------------------- methods

test_that("as.data.frame(), summary() and print() work", {
  chk <- check_tpb()
  expect_s3_class(chk, "qtp_check")
  f <- as.data.frame(chk)
  expect_identical(names(f), c("assumption", "check", "scope", "id", "statistic", "value", "threshold",
                               "severity", "untested_cutoff", "message"))
  expect_identical(levels(f$severity), c("skipped", "ok", "note", "warning", "serious"))
  expect_true(is.ordered(f$severity))
  s <- summary(chk)
  expect_identical(s, as.data.frame(chk, what = "checks"))
  expect_identical(nrow(s), nrow(unique(f[c("assumption", "check")])))
  expect_identical(names(s), c("assumption", "check", "verdict", "severity", "untested_cutoff",
                               "findings", "advice"))
  expect_identical(s$verdict, unname(c(skipped = "N/A", ok = "PASS", note = "NOTE", warning = "WARN",
                                       serious = "FAIL")[as.character(s$severity)]))
  expect_true(all(nzchar(s$advice[s$severity >= "note"])))
  expect_true(all(s$advice[s$severity < "note"] == ""))
  expect_identical(sum(s$findings), nrow(f))
  expect_identical(as.data.frame(chk, what = "tau"), chk$tau)
  expect_identical(as.data.frame(chk, what = "duplicates"), chk$duplicates$links)
  expect_identical(as.data.frame(chk, what = "duplicate_pairs"), chk$duplicates$pairs)
  expect_error(as.data.frame(chk, what = "nope"), "what must be one of")
  expect_error(as.data.frame(chk, what = "ci"), "x\\$ci is empty")

  out <- utils::capture.output(res <- withVisible(print(chk, width = 70)))
  expect_false(res$visible)
  expect_identical(res$value, chk)
  expect_true(all(nchar(out) < 70))
  expect_true(any(grepl("^47 checks: 0 FAIL, 2 WARN", out)))
  expect_true(any(grepl("note past an untested cut-off: duplicate_values", out, fixed = TRUE)))
  expect_match(gsub(" +", " ", paste(out, collapse = " ")), "read these notes first", fixed = TRUE)
  expect_identical(sum(grepl("^  (FAIL|WARN|NOTE|PASS|N/A) +[1-7][.] ", out)),
                   length(unique(as.character(s$assumption))))
  det <- utils::capture.output(print(chk, detail = TRUE, width = 70))
  expect_true(all(nchar(det) < 70))
  expect_identical(sum(startsWith(det, "  [FAIL]")), 0L)
  expect_true(any(grepl("untested cut-off:", det, fixed = TRUE)))
  expect_gt(sum(grepl("^ +Try: ", det)), 0L)
  all_out <- utils::capture.output(print(chk, all = TRUE, width = 70))
  expect_gt(length(all_out), length(det))

  expect_snapshot(print(chk))
  expect_snapshot(print(chk, detail = TRUE))
})

test_that("check groups and thresholds can be chosen", {
  fit <- check_tpb_fit()
  chk <- qtp_check(fit, checks = c("comparability", "integrity"), B = 0, aux_tau = "REML",
                   thresholds = list(ci_tol = .01, dev_warning = 1.9))
  expect_setequal(as.character(unique(chk$flags$assumption)), c("integrity", "comparability"))
  expect_null(chk$tau)
  expect_identical(chk$settings$checks, c("integrity", "comparability"))
  expect_identical(chk$settings$aux_tau, "REML")
  expect_identical(chk$settings$thresholds$ci_tol, .01)
  expect_identical(chk$settings$thresholds$dev_warning, 1.9)
  f <- chk$flags[chk$flags$check == "founder_deviation", ]
  expect_identical(nrow(f), 3L)
  expect_true(all(f$severity == "note" & f$untested_cutoff))
  th <- qtp_check_thresholds()
  expect_type(th, "list")
  expect_true(all(vapply(th, is.numeric, logical(1))))
  expect_true(all(c("pit_warning", "dev_warning", "tau_ratio") %in% names(th)))
})

test_that("arguments are validated", {
  fit <- check_tpb_fit()
  q <- function(...) qtp_check(fit, B = 0, ...)
  expect_error(qtp_check(data.frame(a = 1)), "Supply a fit returned by qtp\\(\\) or qtp_reviews\\(\\)")
  expect_error(q(checks = "nope"), "Unknown check group")
  expect_error(q(checks = character()), "checks must be")
  expect_error(qtp_check(fit, B = -1), "B must be")
  expect_error(qtp_check(fit, B = 1.5), "B must be")
  expect_error(q(seed = "a"), "seed must be")
  expect_error(q(seed = 1.5), "seed must be")
  expect_error(q(aux_tau = "XX"), "should be one of")
  expect_error(q(level = 1), "level must be")
  expect_error(q(scale = "log"), "should be one of")
  expect_error(q(effect_type = 1), "effect_type must be")
  expect_error(q(effect_type = "nope"), "Column 'nope' \\(effect_type\\) not found")
  expect_error(q(ci = "a"), "ci must name two columns")
  expect_error(q(ci = c("lo", "hi")), "CI column\\(s\\) not found")
  expect_error(q(thresholds = list(ci_tol = -1)), "Threshold 'ci_tol' must be")
  expect_error(q(n = 5), "n must be")
  expect_error(q(n = "nn"), "Column 'nn' \\(n\\) not found")
  expect_error(q(thresholds = list(1)), "named list")
  expect_error(q(thresholds = list(foo = 1)), "Unknown threshold")
  expect_error(q(thresholds = list(rstudent = -1)), "nonnegative")
  expect_error(q(thresholds = list(tau_ratio = 2)), "must be 2 nonnegative")
  expect_error(q(thresholds = list(tau_ratio = c(2, 1))), "must be increasing")
  expect_error(q(thresholds = list(min_k_sign = 2)), "at least 3")
  expect_error(q(thresholds = list(pit_warning = 1)), "probability below 1")
  expect_error(q(foo = 1), "Unknown argument")
  bad <- fit
  bad$rows$crps <- NULL
  expect_error(qtp_check(bad, B = 0), "fit\\$rows lacks column\\(s\\) crps")
})

# ------------------------------------------------------------- review fits

test_that("qtp_check() runs on a review fit", {
  skip_if_not(is.function(get0("qtp_reviews")))
  path <- function(file) system.file("extdata", file, package = "qtpR")
  rf <- suppressWarnings(qtp_reviews(qtp_read(path("checkpoint-example-samples.csv"), type = "samples"),
                                     qtp_read(path("checkpoint-example-reviews.csv"), type = "reviews"),
                                     tau = .05))
  chk <- qtp_check(rf, B = 20, seed = 1)
  expect_s3_class(chk, "qtp_check")
  expect_identical(chk$settings$fit_class, "qtp_review_fit")
  expect_identical(chk$settings$n_scored, sum(rf$rows$included & !is.na(rf$rows$crps)))
  sev <- worst(chk)
  expect_identical(unname(sev[c("tau_sensitivity", "tau_hindsight")]), c("skipped", "skipped"))
  expect_match(chk$flags$message[chk$flags$check == "tau_sensitivity"], "Refit with tau_lo and with tau_hi")
  expect_true(all(chk$flags$severity[chk$flags$assumption == "hq"] == "skipped"))
  expect_true(all(c("influence_pair", "influence_sample", "influence_paper", "influence_review") %in%
                    names(sev)))
  expect_identical(sev[["overlap"]], "ok")
  expect_identical(chk$dependence$clusters[1], length(unique(rf$rows$paper_id[rf$rows$included &
                                                                                 !is.na(rf$rows$crps)])))
  expect_error(utils::capture.output(print(chk)), NA)
})

# A samples sheet on the Fisher z scale with per-effect CI bounds, sample
# sizes and effect types, and a reviews sheet with CI bounds. Sample s6 has
# two effects (a composite). Planted defects: the CI of s2 (row 2) is shifted
# above its estimate; s3 (row 3, SE .05, implied N 403) reports n = 20; the
# second effect of s6 (row 7, SE .08, implied N 159) reports n = 30 and is a
# corrected correlation; R1's interval lies above its estimate.
sheet_program <- function() {
  se <- c(.10, .09, .05, .08, .07, .10, .08, .06, .09)
  d <- data.frame(sample_id = c("s1", "s2", "s3", "s4", "s5", "s6", "s6", "s7", "s8"),
                  paper_id = c("P1", "P2", "P3", "P4", "P5", "P6", "P6", "P7", "P8"),
                  relation = "x", year = c(2001:2006, 2006, 2007, 2008),
                  estimate = c(.30, .25, .35, .28, .32, .27, .31, .26, .33), se = se,
                  pooled_in = c("R1", "R1", "R1", "R1", "", "", "", "", ""), metric = "fisher_z",
                  stringsAsFactors = FALSE)
  d$ci_lower <- d$estimate - 1.96 * se
  d$ci_upper <- d$estimate + 1.96 * se
  d$ci_lower[2] <- d$estimate[2] + .1
  d$ci_upper[2] <- d$estimate[2] + .3
  d$n <- round(1 / se^2 + 3)
  d$n[c(3, 7)] <- c(20, 30)
  d$effect_type <- ifelse(seq_len(9) == 7, "corrected", "observed")
  rv <- data.frame(review_id = c("R1", "R2"), relation = "x", year = c(2005, 2009),
                   cutoff_year = c(2004, 2008), estimate = c(.30, .29), se = c(.04, .03), tau = .05,
                   k = c(4, 9), model = "random", ci_lower = c(.35, .29 - 1.96 * .03),
                   ci_upper = c(.45, .29 + 1.96 * .03), stringsAsFactors = FALSE)
  list(samples = d, reviews = rv)
}

test_that("review fits check the CI, sample size and effect type of each effect in the samples sheet", {
  x <- sheet_program()
  fit <- suppressWarnings(qtp_reviews(x$samples, x$reviews, tau = .05))
  chk <- qtp_check(fit, checks = c("integrity", "comparability"), B = 0)
  f <- chk$flags[chk$flags$check %in% c("ci_consistency", "implied_n", "effect_type"), ]
  expect_identical(severity_word(f), c("past cut-off", "past cut-off", "note", "past cut-off", "warning"))
  expect_identical(f$id[1:2], c("P2 x", "review R1 x"))
  expect_identical(f$message[1:2], c(
    "P2 x (samples row 2): estimate 0.250 lies outside its own interval [0.350, 0.550]; columns may be shifted.",
    "review R1 x: estimate 0.300 lies outside its own interval [0.350, 0.450]; columns may be shifted."))
  expect_match(f$message[3], "2 row\\(s\\) have an SE that does not match .*: P2 x \\(samples row 2\\), review R1 x\\.$")
  expect_match(f$message[4], "2 row\\(s\\) have an SE smaller than their reported n allows")
  expect_match(f$message[4], "P3 x \\(samples row 3\\), P6 x \\(samples row 7\\)\\.$")
  expect_identical(f$message[5], "x: scored rows mix corrected, observed effects.")
  # Each effect and each review is checked once, against its own interval.
  ci <- chk$ci
  expect_identical(ci$table, c(rep("sheet", 9), "reviews", "reviews"))
  expect_identical(ci$row, c(1:9, 1:2))
  expect_identical(which(ci$outside), c(2L, 10L))
  # The implied-N range is that of the samples table (s6 as one composite);
  # the reported n is compared with each effect's own SE.
  expect_identical(c(chk$implied_n$rows_lt_10, chk$implied_n$rows_gt_2x), c(0L, 2L))
  expect_equal(chk$implied_n$q100, 1 / .05^2 + 3)
  expect_identical(chk$effect_type$scored, 5L)
  # The columns are found when named, and n = FALSE drops the comparison.
  expect_identical(qtp_check(fit, checks = "integrity", B = 0, n = "n")$implied_n,
                   chk$implied_n)
  expect_true(is.na(qtp_check(fit, checks = "integrity", B = 0, n = FALSE)$implied_n$rows_gt_2x))
  names(fit$sheet)[names(fit$sheet) == "effect_type"] <- "kind_of_r"
  et <- qtp_check(fit, checks = "comparability", B = 0, effect_type = "kind_of_r")
  expect_identical(et$effect_type, chk$effect_type)
  # A table from qtp_samples() keeps only its moderators: then only the
  # reviews sheet's intervals are seen.
  tab <- suppressWarnings(qtp_samples(x$samples))
  fs <- suppressWarnings(qtp_reviews(tab, x$reviews, tau = .05))
  expect_null(fs$sheet)
  cs <- qtp_check(fs, checks = "integrity", B = 0)
  expect_identical(cs$ci$table, c("reviews", "reviews"))
  expect_true(is.na(cs$implied_n$rows_gt_2x))
  expect_error(qtp_check(fs, checks = "integrity", B = 0, n = "n"), "Column 'n' \\(n\\) not found")
})

test_that("a samples sheet without CI, sample size or effect_type columns is checked as before", {
  x <- sheet_program()
  keep <- c("sample_id", "paper_id", "relation", "year", "estimate", "se", "pooled_in", "metric")
  rv <- x$reviews[setdiff(names(x$reviews), c("ci_lower", "ci_upper"))]
  fit <- suppressWarnings(qtp_reviews(x$samples[keep], rv, tau = .05))
  old <- fit
  old["sheet"] <- list(NULL)
  chk <- qtp_check(fit, B = 20, seed = 1)
  expect_identical(chk, qtp_check(old, B = 20, seed = 1))
  f <- chk$flags[chk$flags$check %in% c("ci_consistency", "implied_n", "effect_type"), ]
  expect_identical(as.character(f$severity), c("skipped", "ok", "note"))
  expect_identical(f$message[1], "No CI columns: estimates were not checked against their intervals.")
  expect_match(f$message[2], "No row implies fewer than 10 participants\\.$")
  expect_match(f$message[3], "^No effect_type column")
  expect_null(chk$ci)
  expect_null(chk$effect_type)
  expect_true(is.na(chk$implied_n$rows_gt_2x))
  # The bundled example, with and without its sheet.
  path <- function(file) system.file("extdata", file, package = "qtpR")
  ex <- suppressWarnings(qtp_reviews(qtp_read(path("checkpoint-example-samples.csv"), type = "samples"),
                                     qtp_read(path("checkpoint-example-reviews.csv"), type = "reviews"),
                                     tau = .05))
  ex_old <- ex
  ex_old["sheet"] <- list(NULL)
  expect_identical(qtp_check(ex, B = 20, seed = 1), qtp_check(ex_old, B = 20, seed = 1))
})

# ------------------------------------------------------------- review 2026-12-05

# Six relations, each scored by the same 12 single-year sources, with theory
# commitments drawn around the true mean with their stated SD (.1) and the
# true tau supplied: a correctly specified program in which the rows of a
# relation share their commitment's error. `bias` shifts every commitment.
check_shared_program <- function(seed, bias = 0, R = 6, k = 12) {
  y <- chk_with_seed(seed, {
    theta <- stats::runif(R, .1, .5)
    delta <- theta + stats::rnorm(R, 0, .1) + bias
    list(delta = delta, est = rep(theta, each = k) + stats::rnorm(R * k, 0, sqrt(.05^2 + .1^2)))
  })
  d <- data.frame(source_id = sprintf("S%02d", rep(1:k, R)), relation = rep(paste0("r", 1:R), each = k),
                  year = rep(2001:(2000 + k), R), estimate = y$est, se = .05,
                  delta = rep(y$delta, each = k), delta_se = .1, anchor_type = "theory_derived",
                  anchor_id = "external", anchor_year = 2000)
  suppressWarnings(qtp(d, commitment = "provided", tau = .1))
}

test_that("the shared-error null has its known values", {
  # Without shared error the count of covered rows is binomial.
  expect_equal(chk_count_dist(stats::qnorm(.75), rep(0, 6), rep(1, 6)), stats::dbinom(0:6, 6, .5))
  # With shared error it is a proper distribution that matches simulation.
  r <- c(.7, .7, .7, .5, .5)
  g <- c(1, 1, 1, 2, 2)
  d <- chk_count_dist(stats::qnorm(.975), r, g)
  expect_equal(sum(d), 1, tolerance = 1e-10)
  sim <- chk_with_seed(3L, chk_null_z(matrix(1:5, 5, 20000), r, g))
  emp <- tabulate(colSums(abs(sim) <= stats::qnorm(.975)) + 1L, 6L) / 20000
  expect_lt(max(abs(emp - d)), .01)
  # The mean coverage is still the nominal one, but the count is overdispersed.
  expect_equal(sum(0:5 * d), 5 * .95, tolerance = 1e-6)
  expect_gt(sum((0:5)^2 * d) - (5 * .95)^2, 5 * .95 * .05)
  # Each simulated z is N(0, 1); rows of one forecast correlate r_i r_j.
  expect_equal(c(mean(sim[1, ]), stats::sd(sim[1, ]), stats::cor(sim[1, ], sim[2, ]),
                 stats::cor(sim[1, ], sim[4, ])), c(0, 1, .49, 0), tolerance = .03)
  # Rows alone in their forecast group get loading 0.
  expect_identical(chk_loading(c(1, 1, 1), c(.5, .5, .5), c("a", "a", "b")), c(.5, .5, 0))

  # Column statistics agree with the one-sample functions.
  Z <- chk_with_seed(4L, matrix(stats::rnorm(60), 20))
  st <- chk_pit_cols(Z)
  expect_equal(st$ad, apply(Z, 2, chk_ad_stat), tolerance = 1e-10)
  expect_equal(st$ks, apply(Z, 2, function(z) chk_ks(z)[["D"]]), tolerance = 1e-10)
  expect_equal(chk_mc_p(c(0, 2, 5), c(1, 2, 3, 4)), c(1, .8, .2))
})

test_that("the joint coverage test and the Holm cap follow the CHA-044 rules on hand-computed cases", {
  # Three independent rows: each lies inside the 50% interval with
  # probability .5, between the two limits with .45 and outside the 95%
  # interval with .05, so (X50, X95) is trinomial.
  P0 <- chk_joint_dist(rep(0, 3), 1:3)
  tri <- function(a, b) factorial(3) / (factorial(a) * factorial(b - a) * factorial(3 - b)) *
    .5^a * .45^(b - a) * .05^(3 - b)
  expect_equal(P0[1 + 0, 1 + 2], tri(0, 2), tolerance = 1e-12)
  expect_equal(P0[1 + 1, 1 + 3], tri(1, 3), tolerance = 1e-12)
  expect_identical(P0[1 + 2, 1 + 1], 0)
  expect_equal(sum(P0), 1, tolerance = 1e-12)
  # All three rows between the limits (x50 = 0, x95 = 3): the single tests
  # give p50 = .5^3 = .125 and p95 = 1, so the former rule's p is .125. The
  # joint test adds the null probability of every count pair whose smaller
  # p is at most .125: x95 <= 1 (p95 <= .00725) and x50 = 0 with x95 = 2 or
  # 3. p_narrow = .00725 + 3 x .45^2 x .05 + .45^3 = .12875.
  cv <- chk_coverage(c(1, 1, 1), rep("g", 3), "c")
  expect_equal(c(cv$p_narrow50, cv$p_narrow95), c(.125, 1))
  expect_equal(cv$p_narrow, .00725 + 3 * .45^2 * .05 + .45^3, tolerance = 1e-12)
  # One row between the limits and two outside (x50 = 0, x95 = 1): only
  # x95 <= 1 has a smaller p at most p95(1) = .00725, so p_narrow = .00725
  # (the pair (1, 1) ties and is included).
  cv <- chk_coverage(c(1, 5, 5), rep("g", 3), "c")
  expect_equal(cv$p_narrow, .05^3 + 3 * .95 * .05^2, tolerance = 1e-12)
  # The joint distribution with shared error has the margins of
  # chk_count_dist(), and p_narrow is at least the joint probability of the
  # observed pair and never below the former rule's p.
  r <- c(.7, .7, .7, .5, .5, 0)
  g <- c(1, 1, 1, 2, 2, 3)
  P <- chk_joint_dist(r, g)
  expect_equal(rowSums(P), chk_count_dist(stats::qnorm(.75), r, g), tolerance = 1e-12)
  expect_equal(colSums(P), chk_count_dist(stats::qnorm(.975), r, g), tolerance = 1e-12)
  cv <- chk_coverage(c(0, 1, 5, 0, 5, 1), rep("g", 6), "c", rep(1, 6), r, paste0("b", g))
  expect_gte(cv$p_narrow, min(cv$p_narrow50, cv$p_narrow95))
  # A group with equal loadings uses the closed form of run.R's
  # block_homog(); it equals the row-by-row build (forced here by a loading
  # that differs by 1e-12), also with a loading of 0 in a mixed program.
  eq <- chk_joint_dist(c(rep(.6, 8), 0, 0), c(rep(1, 8), 2, 2))
  dp <- chk_joint_dist(c(rep(.6, 7), .6 + 1e-12, 0, 1e-12), c(rep(1, 8), 2, 2))
  expect_equal(eq, dp, tolerance = 1e-9)
  expect_equal(sum(eq), 1, tolerance = 1e-12)

  # The verdict: "too narrow" when p_narrow < cov_p, else "too wide" when
  # p_wide50 < cov_p. The two single narrow tests no longer decide.
  v <- data.frame(p_narrow = c(.02, .03, .03, .5), p_narrow50 = c(.5, .01, .5, .5),
                  p_narrow95 = c(.5, .5, .5, .5), p_wide50 = c(.01, .5, .01, .5))
  expect_identical(chk_verdict_joint(v, .025), c("too narrow", "ok", "too wide", "ok"))

  # Holm within each forecaster and direction over the tested groups (n >= 5):
  # commitments p = .01, .02, .5 become .03, .04, .5; the group with 4 rows is
  # not in the family; the reference is a family of its own.
  cvh <- data.frame(forecaster = c("commitment", "commitment", "commitment", "commitment", "reference"),
                    n = c(12L, 12L, 12L, 4L, 12L), p_narrow = c(.01, .02, .5, .001, .01),
                    p_wide50 = c(.5, .004, .02, .001, .01))
  h <- chk_coverage_holm(cvh, 5)
  expect_equal(h$p_narrow_holm, c(.03, .04, .5, NA, .01))
  expect_equal(h$p_wide_holm, c(.5, .012, .04, NA, .01))
  expect_equal(h$p_narrow_holm[1:3], stats::p.adjust(cvh$p_narrow[1:3], "holm"))
})

test_that("coverage findings are warnings only under the Holm cap", {
  chk <- check_tpb()
  cv <- chk$coverage
  f <- chk$flags[grepl("coverage_", chk$flags$check) & chk$flags$severity > "ok", ]
  for (i in seq_len(nrow(f))) {
    fc <- if (startsWith(f$check[i], "ref_")) "reference" else "commitment"
    x <- cv[cv$forecaster == fc & cv$group == f$id[i], ]
    ph <- if (endsWith(f$check[i], "narrow")) x$p_narrow_holm else x$p_wide_holm
    # With an estimated tau, only "too wide" for the reference can warn; the
    # others are past an untested cut-off at most
    expect_identical(severity_word(f[i, ]), if (x$n < 10 || ph >= .025) "note" else
      if (f$check[i] == "ref_coverage_wide") "warning" else "past cut-off")
  }
  # Both kinds occur in this fit, and the tested groups of each forecaster
  # form one family.
  expect_true(all(c("warning", "note") %in% as.character(f$severity)))
  expect_true(all(is.na(cv$p_narrow_holm[cv$n < 5L])))
  expect_true(all(!is.na(cv$p_wide_holm[cv$n >= 5L])))
  # A larger cov_p moves the Holm-capped Att_to_Int narrow finding past the cut-off.
  loose <- qtp_check(check_tpb_fit(), checks = "calibration", B = 0, thresholds = list(cov_p = .03))
  x <- loose$flags[loose$flags$check == "coverage_narrow" & loose$flags$id %in% "Att_to_Int", ]
  expect_identical(severity_word(x), "past cut-off")
})

test_that("tau_sensitivity and tau_hindsight are notes", {
  fit <- check_tpb_fit()
  a <- qtp_check(fit, checks = "heterogeneity", B = 0)
  sev <- worst(a)[c("tau_sensitivity", "tau_hindsight")]
  expect_identical(unname(sev), c("note", "note"))
  # Not counted among the warnings of print() or summary().
  out <- utils::capture.output(print(a, width = 200))
  expect_false(any(grepl("warn: [^;]*tau_(sensitivity|hindsight)", out)))
  expect_true(any(grepl("note:.*tau_sensitivity, tau_hindsight", out)))
  s <- summary(a)
  expect_identical(s$verdict[s$check %in% c("tau_sensitivity", "tau_hindsight")], c("NOTE", "NOTE"))
})

test_that("PIT and coverage tests include the shared commitment error", {
  fit <- check_shared_program(13L)
  # Treating each commitment as exact rejects this correctly specified program.
  asym <- qtp_check(fit, checks = "calibration", B = 0)
  expect_lt(asym$calibration$ad_p[1], .01)
  expect_identical(asym$calibration$null_sims, c(0L, 0L))
  expect_match(asym$flags$message[asym$flags$check == "pit_commitment"], "rejects too often")
  expect_match(asym$flags$message[asym$flags$check == "pit_interpretation"], "rerun with B > 0")
  chk <- qtp_check(fit, checks = "calibration", B = 100, seed = 1)
  cal <- chk$calibration
  # Each reference forecast scores one row here (one source per relation and
  # year), so the reference keeps the asymptotic p-values.
  expect_identical(cal$null_sims, c(2000L, 0L))
  expect_gt(cal$shared_r2[1], .3)
  expect_gt(cal$ad_p[1], .05)
  expect_gt(cal$src_ad_p_median[1], .05)
  expect_identical(worst(chk)[["pit_commitment"]], "ok")
  expect_match(chk$flags$message[chk$flags$check == "pit_commitment"], "simulated \\(2000 samples\\)")
  expect_false(any(chk$coverage$verdict[chk$coverage$forecaster == "commitment"] != "ok", na.rm = TRUE))
  # Reproducible with the seed, and the caller's random numbers are untouched.
  with_rng_kept({
    set.seed(99)
    before <- .Random.seed
    again <- qtp_check(fit, checks = "calibration", B = 100, seed = 1)
    expect_identical(.Random.seed, before)
  })
  expect_identical(again$calibration, cal)
  expect_identical(again$coverage, chk$coverage)
  # A commitment off by more than its stated SD is still detected.
  bad <- qtp_check(check_shared_program(1L, bias = .3), checks = "calibration", B = 100, seed = 1)
  expect_identical(worst(bad)[c("pit_commitment", "coverage_narrow")],
                   c(pit_commitment = "past cut-off", coverage_narrow = "warning"))
  # Commitments stated as exact keep the asymptotic p-values.
  e1 <- qtp_check(check_e1_fit(), checks = "calibration", B = 20, seed = 1)$calibration
  expect_identical(e1$null_sims[1], 0L)
  expect_identical(e1$shared_r2[1], 0)
})

test_that("tau_influential_row picks the row that changes tau most by factor", {
  d <- data.frame(source_id = paste0("S", 1:5), relation = "x", year = 2001:2005,
                  estimate = c(.25, .18, .43, .29, .22), se = c(.095, .035, .09, .034, .031),
                  delta = .3, delta_se = NA, anchor_type = "theory_derived", anchor_id = "external",
                  anchor_year = 2000)
  chk <- qtp_check(suppressWarnings(qtp(d, commitment = "provided")), checks = "heterogeneity", B = 0)
  expect_identical(chk$tau$loo_row, "S3 2003")
  expect_rounds(chk$tau$loo_ratio, .644, 3)
  f <- chk$flags[chk$flags$check == "tau_influential_row", ]
  expect_identical(severity_word(f), "past cut-off")
  expect_match(f$message, "dropping S3 2003")
})

test_that("founder_deviation judges each stacked theory version against its own anchor", {
  obs <- data.frame(source_id = c("B", "A", paste0("S", 1:6)), year = c(2000, 2001, 2002:2007),
                    estimate = c(.30, .80, .31, .29, .33, .27, .30, .32), se = .03)
  mk <- function(v, delta, id, yr) cbind(obs, relation = "x", theory_version = v, delta = delta,
                                         delta_se = NA, anchor_type = "historical", anchor_id = id,
                                         anchor_year = yr)
  v2 <- mk("v2", .30, "B", 2000)
  v1 <- mk("v1", .80, "A", 2001)
  fd <- function(d) {
    x <- qtp_check(suppressWarnings(qtp(d, commitment = "provided")), checks = "comparability", B = 0)$founder
    x <- x[order(x$anchor), c("anchor", "k_later", "dev_z")]
    rownames(x) <- NULL
    x
  }
  alone <- rbind(fd(v1), fd(v2))
  rownames(alone) <- NULL
  expect_identical(alone$k_later, c(6L, 7L))
  expect_rounds(alone$dev_z, c(40.55, -.372), c(2, 3))
  expect_equal(fd(rbind(v2, v1)), alone)
  expect_equal(fd(rbind(v1, v2)), alone)
})

test_that("tau_hindsight is skipped for prequential and supplied tau", {
  skip_on_cran()
  pre <- qtp_check(check_tpb_variant(commitment = "provided", tau = "prequential"), checks = "heterogeneity",
                   B = 0)
  f <- pre$flags[pre$flags$check == "tau_hindsight", ]
  expect_identical(as.character(f$severity), "skipped")
  expect_match(f$message, "never includes the scored row")
  expect_identical(pre$tau_sensitivity$model, c("fit", "PM", "REML", "LOO_DL"))
  sup <- qtp_check(check_tpb_variant(commitment = "provided", tau = .1), checks = "heterogeneity", B = 0)
  f <- sup$flags[sup$flags$check %in% c("tau_hindsight", "tau_fallback"), ]
  expect_identical(as.character(f$severity[f$check == "tau_hindsight"]), "skipped")
  expect_match(f$message[f$check == "tau_hindsight"], "supplied, so no row informs it")
  expect_identical(f$message[f$check == "tau_fallback"], "Every scored row used the supplied tau.")
})

test_that("influence checks without a reference say that there are no skill rows", {
  fit <- suppressWarnings(qtp(small_program(), commitment = "provided", reference = "none"))
  chk <- qtp_check(fit, checks = "influence", B = 0)
  f <- chk$flags[chk$flags$check == "influence_row" & chk$flags$severity == "skipped", ]
  expect_identical(f$message, c("skill_crps: no rows with skill (no reference forecast).",
                                "skill_log: no rows with skill (no reference forecast)."))
})

# ------------------------------------------------------- which checks can warn

test_that("only checks with a warrant can give a warning or a serious finding", {
  # The help page's table and the code name the same checks
  can <- names(check_warrants)
  expect_true(all(check_warrants %in% c("literature", "simulation", "definition")))
  expect_true(all(can %in% names(check_advice)))
  for (chk in list(check_tpb(), qtp_check(check_e1_fit(), B = 20, seed = 1))) {
    f <- chk$flags
    expect_true(all(f$check[f$severity >= "warning"] %in% can))
    expect_true(all(f$severity[f$untested_cutoff] == "note"))
    s <- summary(chk)
    expect_identical(s$check[s$untested_cutoff], intersect(s$check, setdiff(
      f$check[f$untested_cutoff], f$check[f$severity >= "warning"])))
  }
})

test_that("ci_consistency, cluster_df and effect_type warn only for their warranted part", {
  x <- sheet_program()
  s <- x$samples
  flags <- function(samples, check) {
    fit <- suppressWarnings(qtp_reviews(samples, x$reviews, tau = .05))
    f <- qtp_check(fit, checks = c("integrity", "comparability"), B = 0)$flags
    f[f$check == check, ]
  }
  # A reversed interval contradicts itself; a missing bound does not
  s$ci_lower[1:2] <- c(.9, NA)
  s$ci_upper[1:2] <- c(.1, .55)
  f <- flags(s, "ci_consistency")
  expect_identical(severity_word(f[f$statistic == "reversed", ]), "serious")
  expect_identical(severity_word(f[f$statistic == "one_bound_missing", ]), "past cut-off")
  # An effect type nobody recognizes is not evidence of a mismatch
  s <- x$samples
  s$effect_type <- "observed"
  s$effect_type[nrow(s)] <- "obsreved"
  f <- flags(s, "effect_type")
  expect_false(any(f$severity >= "warning"))

  df_word <- function(...) {
    f <- qtp_check(check_tpb_fit(), checks = "dependence", B = 0, thresholds = list(...))$flags
    severity_word(f[f$check == "cluster_df", ])
  }
  expect_identical(df_word(), "note")
  expect_identical(df_word(df_warning = 25), "past cut-off")
  expect_identical(df_word(df_warning = 25, df_serious = 23), "serious")
})

test_that("tau_k_small reports lone relations and is skipped for a supplied tau", {
  d <- data.frame(source_id = paste0("s", 1:28), relation = rep(c("a", "b", "c"), c(12, 15, 1)),
                  year = c(2001:2012, 2001:2015, 2005), estimate = .2 + rep_len(c(-.06, .02, .05, -.01), 28), se = .05,
                  delta = .2, delta_se = 0, anchor_type = "theory_derived", anchor_id = "t", anchor_year = 2000)
  flags <- function(...) {
    f <- suppressWarnings(qtp_check(qtp(d, commitment = "provided", ...), checks = "heterogeneity", B = 20, seed = 1))$flags
    f[f$check == "tau_k_small", ]
  }
  lone <- flags()
  expect_identical(lone$statistic, "relations_k1")
  expect_identical(as.character(lone$severity), "note")
  expect_match(lone$message, "1 relation(s) (1 scored rows) have fewer than two usable estimates", fixed = TRUE)
  expect_identical(as.character(flags(tau = .05)$severity), "skipped")
  d <- d[d$relation != "c", ]
  expect_identical(as.character(flags()$severity), "ok")
})

test_that("an unrecognized effect type neither makes nor hides a mismatch", {
  d <- data.frame(relation = "a", .scored = TRUE, delta = .2, delta_effect_type = "observed",
                  effect_type = c("observed", "corrected", "observed"))
  tab <- function(types) { d$effect_type <- types; check_effect_type_table(d, "effect_type")[c("mixed", "mismatch")] }
  expect_true(all(unlist(tab(c("observed", "corrected", "observed")))))
  expect_true(all(unlist(tab(c("observed", "corrected", "weird")))))
  expect_false(any(unlist(tab(c("observed", "observed", "weird")))))
  expect_false(any(unlist(tab(rep("weird", 3)))))
})

test_that("a check object saved before the column untested_cutoff still prints", {
  set.seed(1)
  x <- suppressWarnings(qtp_check(qtp(qtp_simulate(tau = .05), commitment = "provided"), B = 20, seed = 1))
  x$flags$untested_cutoff <- NULL
  expect_output(print(x, detail = TRUE), "checks:")
  expect_output(print(x), "checks:")
  expect_s3_class(summary(x), "data.frame")
})
