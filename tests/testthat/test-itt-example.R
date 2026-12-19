# Tests of the bundled ITT study-level example (inst/extdata/itt-*.csv,
# inst/extdata/itt/README.md, vignette("itt")): the files read with their
# documented counts, the fits run, and the facts that README.md and the
# vignette state in words stay true.

itt_rt <- "RealisticThreat_to_Attitudes"
itt_st <- "SymbolicThreat_to_Attitudes"
itt_path <- function(file) system.file("extdata", file, package = "qtpR")

# The three sheets, read once.
itt_files <- local({
  files <- NULL
  function() {
    if (is.null(files)) {
      samples <- qtp_read(itt_path("itt-samples.csv"), type = "samples")
      samples$published <- as.logical(samples$published)
      samples$N <- as.numeric(samples$N)
      files <<- list(samples = samples,
                     reviews = qtp_read(itt_path("itt-reviews.csv"), type = "reviews"),
                     membership = qtp_read(itt_path("itt-membership.csv"), type = "membership"))
    }
    files
  }
})

# The fits of the vignette: published samples (its main fit) and all samples,
# each computed once.
itt_fit <- local({
  fits <- list()
  function(which = c("published", "all")) {
    which <- match.arg(which)
    if (is.null(fits[[which]])) {
      d <- itt_files()
      s <- if (which == "published") d$samples[d$samples$published, ] else d$samples
      fits[[which]] <<- suppressWarnings(
        qtp_reviews(s, d$reviews, membership = d$membership,
                    moderators = c("migrant_type", "data_source")))
    }
    fits[[which]]
  }
})

# A value of a per-review-and-relation table.
itt_cell <- function(tab, review, relation, column) {
  tab[[column]][tab$review_id == review & tab$relation == relation]
}

test_that("the ITT files read with their documented counts", {
  d <- itt_files()
  s <- d$samples
  expect_identical(nrow(s), 159L)
  expect_identical(as.vector(table(s$relation)[c(itt_rt, itt_st)]), c(81L, 78L))
  expect_identical(length(unique(s$sample_id)), 89L)
  expect_identical(length(unique(s$paper_id)), 57L)
  expect_identical(range(s$year), c(1994, 2019))
  expect_identical(nrow(d$reviews), 6L)
  expect_identical(nrow(d$membership), 14L)
  expect_setequal(unique(d$reviews$review_id), c("Riek2006", "Cowling2019", "Knez2020"))
  expect_identical(range(d$reviews$year), c(2006, 2020))
  expect_identical(itt_cell(d$reviews, "Cowling2019", itt_rt, "k"), 3)
  expect_identical(itt_cell(d$reviews, "Riek2006", itt_rt, "k"), 38)
  expect_identical(itt_cell(d$reviews, "Riek2006", itt_st, "k"), 53)
  expect_identical(itt_cell(d$reviews, "Riek2006", itt_rt, "cutoff_year"), 2005)
  expect_identical(itt_cell(d$reviews, "Cowling2019", itt_rt, "cutoff_year"), 2017)
  expect_identical(itt_cell(d$reviews, "Knez2020", itt_rt, "cutoff_year"), 2020)

  # read.csv() reads the same rows (the TPB example reads its files that way)
  expect_identical(nrow(utils::read.csv(itt_path("itt-samples.csv"))), 159L)
  expect_identical(nrow(utils::read.csv(itt_path("itt-reviews.csv"))), 6L)
  expect_identical(nrow(utils::read.csv(itt_path("itt-membership.csv"))), 14L)

  # Every sample comes from Knez's Table 2 and was pooled by Knez
  expect_true(all(s$pooled_in == "Knez2020"))
  expect_identical(as.vector(tapply(as.numeric(s$n_rows), s$relation, sum)[c(itt_rt, itt_st)]),
                   c(93, 87))
  expect_equal(s$se, 1 / sqrt(s$N - 3), tolerance = 1e-3)
  expect_setequal(unique(s$migrant_type), c("Immigrant", "Refugee"))

  # Membership is by paper: four Riek papers and three Cowling papers, each
  # for both relations, all present in the samples
  m <- d$membership
  expect_true(all(is.na(m$sample_id)))
  expect_identical(length(unique(m$paper_id[m$review_id == "Riek2006"])), 4L)
  expect_identical(length(unique(m$paper_id[m$review_id == "Cowling2019"])), 3L)
  expect_identical(as.vector(table(m$review_id)[c("Riek2006", "Cowling2019")]), c(8L, 6L))
  expect_true(all(table(m$paper_id, m$relation) == 1L))
  expect_true(all(m$paper_id %in% s$paper_id))

  # The samples Knez computed from public survey data: 12 RT and 13 ST,
  # nine ESS rounds and four DPES studies, about 92% of the participants
  expect_false(anyNA(s$published))
  computed <- s[!s$published, ]
  expect_identical(as.vector(table(computed$relation)[c(itt_rt, itt_st)]), c(12L, 13L))
  ess <- "ESS_computed_by_Knez"
  dpes <- "DPES_computed_by_Knez"
  expect_setequal(unique(computed$data_source), c(ess, dpes))
  expect_identical(length(unique(computed$sample_id[computed$data_source == ess])), 9L)
  expect_identical(length(unique(computed$sample_id[computed$data_source == dpes])), 4L)
  share <- tapply(s$N * !s$published, s$relation, sum) / tapply(s$N, s$relation, sum)
  expect_equal(as.vector(round(share[c(itt_rt, itt_st)], 3)), c(.916, .929))

  # Source anomalies the vignette and README name
  pattison <- s[s$paper_id == "pattison2019", ]
  expect_identical(nrow(pattison), 2L)
  expect_identical(pattison$estimate[1], pattison$estimate[2])
  expect_identical(s$year[s$sample_id == "mancini2018"][1], 2018)
  expect_identical(unique(s$data_source[s$paper_id == "zuhlkevanhulzen2016"]),
                   "unpublished_manuscript")
})

test_that("the bundled ITT files are copies of data-raw/itt", {
  raw <- test_path("..", "..", "data-raw", "itt")
  skip_if_not(dir.exists(raw), "data-raw/ is not in the built package")
  for (f in c("samples", "reviews", "membership")) {
    expect_identical(readLines(itt_path(paste0("itt-", f, ".csv")), encoding = "UTF-8"),
                     readLines(file.path(raw, paste0(f, ".csv")), encoding = "UTF-8"),
                     label = paste0("itt-", f, ".csv"))
  }
})

test_that("the ITT fits score only the two earlier reviews, as documented", {
  skip_on_cran()
  fit <- itt_fit("published")
  expect_s3_class(fit, "qtp_review_fit")
  expect_length(fit$issues, 5L)
  d <- qtp_diagnostics(fit)
  scored <- function(review, relation) itt_cell(d, review, relation, "scored")
  # Holdout sizes in inst/extdata/itt/README.md ("Published only")
  expect_equal(c(scored("Riek2006", itt_rt), scored("Riek2006", itt_st)), c(56L, 54L))
  expect_equal(c(scored("Cowling2019", itt_rt), scored("Cowling2019", itt_st)), c(17L, 13L))
  expect_equal(c(scored("Knez2020", itt_rt), scored("Knez2020", itt_st)), c(0L, 0L))
  refugee <- function(relation) {
    sum(fit$rows$included & fit$rows$review_id == "Cowling2019" & fit$rows$relation == relation &
          fit$rows$migrant_type == "Refugee")
  }
  expect_equal(c(refugee(itt_rt), refugee(itt_st)), c(7L, 5L))
  # "most of them are immigrant samples"
  expect_lt(refugee(itt_rt) / scored("Cowling2019", itt_rt), .5)
  expect_lt(refugee(itt_st) / scored("Cowling2019", itt_st), .5)
  # Coverage of the members in the data
  expect_equal(itt_cell(d, "Riek2006", itt_rt, "members_in_data"), 8L)
  expect_equal(itt_cell(d, "Riek2006", itt_st, "members_in_data"), 8L)
  expect_equal(itt_cell(d, "Cowling2019", itt_rt, "members_in_data"), 3L)
  expect_equal(itt_cell(d, "Knez2020", itt_rt, "members_in_data"), 69L)
  expect_equal(itt_cell(d, "Knez2020", itt_st, "members_in_data"), 65L)
  # Knez's published value lies below the pool of its published members
  expect_equal(round(itt_cell(d, "Knez2020", itt_rt, "rec_estimate"), 3), .608)
  expect_lt(itt_cell(fit$reviews, "Knez2020", itt_rt, "estimate"),
            itt_cell(d, "Knez2020", itt_rt, "rec_estimate"))

  # All samples: "All samples" holdout sizes; the survey samples lower tau
  fit_all <- itt_fit("all")
  d_all <- qtp_diagnostics(fit_all)
  scored_all <- function(review, relation) itt_cell(d_all, review, relation, "scored")
  expect_equal(c(scored_all("Riek2006", itt_rt), scored_all("Riek2006", itt_st),
                 scored_all("Cowling2019", itt_rt), scored_all("Cowling2019", itt_st)),
               c(65L, 63L, 18L, 14L))
  expect_equal(unname(round(fit$tau_gen[c(itt_rt, itt_st)], 2)), c(.29, .23))
  expect_equal(unname(round(fit_all$tau_gen[c(itt_rt, itt_st)], 2)), c(.10, .08))
  cover <- function(f) {
    s <- summary(f)
    s$coverage_95[which(s$review_id == "Riek2006" & s$relation == itt_rt)]
  }
  expect_lt(cover(fit_all), cover(fit))
})

test_that("the ITT progress pairs, strata and decomposition match the vignette's words", {
  skip_on_cran()
  fit <- itt_fit("published")
  progress <- qtp_progress(fit, draws = 0)
  p <- progress$pairs
  pair <- function(relation, a, column) p[[column]][p$relation == relation & p$review_a == a]
  # One scorable pair per relation: Riek -> Cowling; Cowling -> Knez has no common sample
  expect_equal(c(pair(itt_rt, "Riek2006", "n"), pair(itt_st, "Riek2006", "n")), c(17L, 13L))
  expect_equal(c(pair(itt_rt, "Riek2006", "clusters"), pair(itt_st, "Riek2006", "clusters")),
               c(11L, 8L))
  expect_equal(c(pair(itt_rt, "Cowling2019", "n"), pair(itt_st, "Cowling2019", "n")), c(0L, 0L))
  expect_identical(pair(itt_rt, "Cowling2019", "review_b"), "Knez2020")
  # "Both pairs show large changes"
  expect_true(all(abs(p$change_z) > 2))

  # By population: Cowling forecast refugee samples better than Riek, and
  # immigrant samples worse
  strata <- qtp_progress(fit, by = "migrant_type", draws = 0)$strata
  st <- function(relation, stratum, column) {
    strata[[column]][strata$relation == relation & strata$stratum == stratum]
  }
  expect_equal(c(st(itt_rt, "Refugee", "n"), st(itt_st, "Refugee", "n")), c(7L, 5L))
  expect_true(st(itt_rt, "Refugee", "crps_gain") > 0 && st(itt_st, "Refugee", "crps_gain") > 0)
  expect_true(st(itt_rt, "Immigrant", "crps_gain") < 0 && st(itt_st, "Immigrant", "crps_gain") < 0)

  # Cowling's analysis part is near zero and its total comes from selection
  dec <- qtp_decompose(fit)
  dc <- function(component) dec$crps[dec$group == "Cowling2019" & dec$component == component]
  expect_lt(abs(dc("analysis")), .005)
  expect_gt(abs(dc("selection")), abs(dc("recency")) + abs(dc("analysis")))
  expect_identical(sign(dc("selection")), sign(dc("total")))

  # The repeated-values note points to the Pattison and Davidson rows, and
  # the published values that differ from their members are Knez's and Riek's
  chk <- qtp_check(fit, checks = c("integrity", "comparability"), B = 0)
  dup <- chk$flags[chk$flags$check == "duplicate_values", ]
  expect_true(any(grepl("pattison2019", dup$message, fixed = TRUE)))
  pvr <- chk$flags[chk$flags$check == "published_vs_recomputed" &
                     chk$flags$severity %in% c("warning", "serious"), ]
  expect_setequal(sub(" .*", "", pvr$id), c("Riek2006", "Knez2020"))
})

test_that("the ITT vignette's statements about misses, gains and parts stay true", {
  skip_on_cran()
  fit <- itt_fit("published")
  rows <- fit$rows[fit$rows$included, ]
  expect_identical(nrow(rows), 140L)

  # Scores: Cowling's values lie above the refugee samples too, and further
  # above the immigrant samples ("widens the gap but does not cause it")
  cowling_mz <- function(relation, type) {
    mean(rows$z[rows$review_id == "Cowling2019" & rows$relation == relation &
                  rows$migrant_type == type])
  }
  for (relation in c(itt_rt, itt_st)) {
    expect_lt(cowling_mz(relation, "Refugee"), 0)
    expect_lt(cowling_mz(relation, "Immigrant"), cowling_mz(relation, "Refugee"))
  }

  # Checks: the excess misses are above the forecasts, and the later samples
  # lie above Riek's values on average for both threats
  upper <- rows$z > stats::qnorm(.975)
  lower <- rows$z < -stats::qnorm(.975)
  expect_gt(mean(upper), .05)
  expect_gt(mean(upper), mean(lower))
  riek <- rows[rows$review_id == "Riek2006", ]
  expect_true(all(tapply(riek$z, riek$relation, mean) > 0))
  chk <- qtp_check(fit, checks = "calibration", B = 0)
  tails <- chk$flags[chk$flags$check == "tails", ]
  expect_identical(as.character(tails$severity[tails$id == "commitment"]), "warning")
  expect_identical(as.character(tails$severity[tails$id == "reference"]), "ok")
  # The joint coverage test does not find the running meta-analysis's
  # intervals too narrow for Cowling et al. (symbolic threat), although the
  # smaller of the two single tests (the rule before 2026-12-19) is below
  # .025, so the vignette names no coverage finding.
  cv <- chk$coverage
  i <- cv$forecaster == "reference" & cv$group == paste("Cowling2019", itt_st)
  expect_lt(min(cv$p_narrow50[i], cv$p_narrow95[i]), .025)
  expect_gt(cv$p_narrow[i], .025)
  expect_identical(cv$verdict[i], "ok")
  expect_false(any(chk$flags$check == "ref_coverage_narrow" & chk$flags$severity > "ok"))

  # Progress: both Riek -> Cowling gains are smaller than their conditional
  # SEs; most of the samples they are compared on are immigrant samples
  p <- qtp_progress(fit, draws = 0)$pairs
  p <- p[p$review_a == "Riek2006", ]
  expect_true(all(abs(p$crps_gain) < p$crps_gain_se))
  expect_true(any(p$clusters < 10))

  # Decomposition: the samples available to Cowling (its members and the
  # published samples before its cutoff year) were mostly immigrant samples
  d <- itt_files()
  s <- d$samples[d$samples$published, ]
  cowling_papers <- d$membership$paper_id[d$membership$review_id == "Cowling2019"]
  avail <- s[s$year < 2017 | s$paper_id %in% cowling_papers, ]
  share <- tapply(avail$migrant_type == "Immigrant", avail$relation, mean)
  expect_true(all(share > .5))
})

test_that("the README pointer to the ITT example states current facts", {
  readme <- test_path("..", "..", "README.md")
  skip_if_not(file.exists(readme), "README.md is not in the built package")
  text <- paste(readLines(readme, encoding = "UTF-8"), collapse = " ")
  pointer <- regmatches(text, regexpr("\\*\\*A second worked example\\.\\*\\*[^#]*", text))
  expect_length(pointer, 1L)
  d <- itt_files()
  n_rel <- table(d$samples$relation)
  expect_match(pointer, paste0(n_rel[[itt_rt]], " realistic-threat and ", n_rel[[itt_st]],
                               " symbolic-threat samples (",
                               length(unique(d$samples$sample_id)), " distinct samples)"),
               fixed = TRUE)
  years <- range(d$reviews$year)
  expect_identical(length(unique(d$reviews$review_id)), 3L)
  en_dash <- intToUtf8(8211)
  expect_match(pointer, paste0("three reviews (", years[1], en_dash, years[2], ")"), fixed = TRUE)
  expect_match(pointer, "Every sample comes from the latest review", fixed = TRUE)
  expect_true(all(d$samples$pooled_in == d$reviews$review_id[which.max(d$reviews$year)]))
  expect_match(pointer, "only the two earlier reviews can be scored", fixed = TRUE)
  skip_on_cran()
  d_fit <- qtp_diagnostics(itt_fit("published"))
  scored <- tapply(d_fit$scored, d_fit$review_id, sum)
  expect_identical(sort(names(scored)[scored > 0]), c("Cowling2019", "Riek2006"))
})
