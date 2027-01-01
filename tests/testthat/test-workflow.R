test_that("bundled data and template are read", {
  x <- tpb_data()
  expect_identical(nrow(x), 556L)
  expect_identical(length(unique(x$source_id)), 58L)
  expect_identical(nrow(qtp_read(system.file("extdata", "qtp-template.csv", package = "qtpR"))), 0L)
  expect_true(all(c("source_id", "delta", "primary_studies") %in% names(qtp_template())))
  path <- tempfile(fileext = ".csv")
  qtp_template(path)
  expect_error(qtp_template(path), "exists")
  unlink(path)
})

test_that("the bundled sheet follows its rules for starting points and added rows", {
  x <- tpb_data()
  # One estimate per source and relation
  expect_identical(anyDuplicated(x[c("source_id", "relation")]), 0L)
  # A commitment is the earliest estimate with an SE, the first in data order on a tie
  for (d in split(x, x$relation)) {
    d <- d[order(d$year), ]
    first <- which(!is.na(d$estimate) & !is.na(d$se))[1L]
    expect_true(all(d$delta == d$estimate[first] & d$delta_se == d$se[first]) ||
                  (is.na(first) && all(is.na(d$delta))), info = d$relation[1L])
  }
  # The 55 rows added on 2027-01-01 (data-raw/tpb-additions-23.csv) stand at the end
  new <- x[502:556, ]
  expect_true(!anyNA(new[c("estimate", "se", "delta", "delta_se")]))
  own <- new[new$estimate == new$delta & new$se == new$delta_se, ]
  expect_setequal(paste(own$source_id, own$relation),
                  c("Albarracin2001 PastBeh_to_Att", "Albarracin2001 PastBeh_to_SN",
                    "Albarracin2001 PastBeh_to_PBC", "Bednall2013 Altruism_to_Int"))
  # Schlaegel and Koenig (2013): printed SE times r / rc (.01 x .23 / .28)
  expect_equal(x$se[x$source_id == "Schlaegel2013" & x$relation == "SE_to_Int"], .01 * .23 / .28)
  # Hagger and Hamilton (2024): correlations without adjustment for study characteristics
  expect_equal(x$estimate[x$source_id == "Hagger2024" & x$relation == "SN_to_Int"], .44)
  # data-raw/tpb-corrections-12.csv: an average with many multiple correlations is set apart
  expect_identical(x$relation[x$source_id == "Kim1993b" & x$estimate == .65], "Att_to_Int_PooledMultipleR")
  expect_identical(unique(x$delta[x$relation == "Att_to_Int"]), .6)
  # Godin and Kok (1996) print the k correlations behind each average: SE = SD / sqrt(k)
  g <- x[x$source_id == "GodinKok1996", ]
  k <- c(Att_to_Int = 58, SN_to_Int = 58, PBC_to_Int = 58, Int_to_Beh = 26, PBC_to_Beh = 23)
  expect_setequal(g$relation, names(k))
  expect_equal(g$se * sqrt(k[g$relation]), c(.1640, .1665, .2102, .1609, .1600)[match(g$relation, names(k))],
               tolerance = 1e-3, ignore_attr = TRUE)
  # Zaremohzzabieh et al. (2019): the review's own random-effects SEs, not the N rule
  z <- x[552:556, ]
  expect_identical(unique(z$source_id), "Zaremohzzabieh2019")
  expect_equal(z$se[c(1, 2, 5)], c(.087266, .080583, .068463))
})

test_that("the list of the SEs of the starting points agrees with the bundled sheet", {
  path <- test_path("..", "..", "data-raw", "tpb-benchmark-se-basis.csv")
  skip_if_not(file.exists(path), "data-raw is not part of the built package")
  b <- utils::read.csv(path)
  x <- tpb_data()
  scored <- suppressWarnings(qtp(x, commitment = "provided"))$rows
  scored <- scored[scored$included & !is.na(scored$crps), ]
  expect_setequal(b$relation, scored$relation)
  expect_identical(anyDuplicated(b$relation), 0L)
  expect_identical(x$relation[b$row], b$relation)
  expect_equal(x$estimate[b$row], b$estimate)
  expect_equal(x$se[b$row], b$se, tolerance = 1e-5)
  expect_equal(x$se[b$row], x$delta_se[b$row])
  expect_identical(b$tests, as.integer(table(scored$relation)[b$relation]))
})

test_that("the moderator_level column of the bundled sheet changes no score", {
  x <- tpb_data()
  marked <- !is.na(x$moderator_level)
  expect_identical(sum(marked), 93L)
  expect_setequal(unique(x$moderator_level[marked]), c("moderator level", "category pool, no overall printed",
                                                         "sub-block of a category, no pool printed"))
  expect_true(!any(marked[495:556]))
  with <- suppressWarnings(qtp(x, commitment = "provided"))
  x$moderator_level <- NULL
  without <- suppressWarnings(qtp(x, commitment = "provided"))
  expect_identical(with$rows$z, without$rows$z)
  expect_identical(with$rows$crps, without$rows$crps)
  expect_identical(summary(with)$signed_total, summary(without)$signed_total)
})

test_that("Excel's Windows-1252 CSVs keep every row and accent", {
  path <- tempfile(fileext = ".csv")
  text <- "source_id,relation,year,estimate,se\nM\u00fcller2001,r,2001,.3,.05\nG\u00f6tz2002,r,2002,.31,.05\nB2003,r,2003,.29,.05\n"
  writeBin(iconv(text, "UTF-8", "windows-1252", toRaw = TRUE)[[1]], path)
  expect_message(x <- qtp_read(path), "Windows-1252")
  expect_identical(nrow(x), 3L)
  expect_identical(x$source_id[1], "M\u00fcller2001")
  unlink(path)
})

test_that("semicolon CSVs, blank cells and missing optional columns are handled", {
  path <- tempfile(fileext = ".csv")
  writeLines(c("source_id;relation;year;estimate;se", "A;r;2001;0,3;0,05", "B;r;2002; ;0,05", ";;;;"), path)
  x <- qtp_read(path)
  expect_identical(nrow(x), 2L)
  expect_equal(x$estimate, c(.3, NA))
  expect_true(all(is.na(x$delta)))
  writeLines(c("source_id,relation,year,estimate,se", "a,b,2020,wrong,.1"), path)
  expect_error(qtp_read(path), "non-numeric value 'wrong'")
  writeLines(c("source_id,relation,year,estimate", "a,b,2020,.1"), path)
  expect_error(qtp_read(path), "Missing column")
  unlink(path)
})

test_that("unlabeled columns, trailing separators and odd layouts are read", {
  path <- tempfile(fileext = ".csv")
  writeLines(c("source_id,relation,year,estimate,se,", "A,r,2001,.30,.05,", "B,r,2003,.25,.04,checked"), path)
  x <- qtp_read(path)
  expect_identical(x$unnamed_6, c(NA, "checked"))
  writeLines(c("source_id,relation,year,estimate,se", "A,r,2001,.30,.05,", "B,r,2003,.25,.04,"), path)
  expect_equal(qtp_read(path)$estimate, c(.30, .25))
  writeLines(c("source_id;relation;year;estimate;se;notes (author, year)", "A;r;2001;0,30;0,05;x"), path)
  expect_equal(qtp_read(path)$se, .05)
  writeLines(c("source_id\trelation\tyear\testimate\tse\tnote, here", "A\tr\t2001\t.3\t.05\tx"), path)
  expect_equal(qtp_read(path)$estimate, .3)
  writeBin(charToRaw("source_id;relation;year;estimate;se\rA;r;2001;0,30;0,05\rB;r;2002;0,20;0,05\r"), path)
  expect_equal(qtp_read(path)$estimate, c(.3, .2))
  writeBin(as.raw(c(0x73, 0x00, 0x6f, 0x00)), path)
  expect_error(qtp_read(path), "NUL bytes")
  unlink(path)
})

test_that("period plots are produced", {
  x <- tpb_original()   # the archived total is for the data before issue #8
  p <- qtp_periods(x$year, qtp_hq(x$estimate, x$se, x$delta, x$delta_se)$signed_scaled)
  expect_equal(round(sum(p$total, na.rm = TRUE), 5), 32.06845)
  expect_true(is.na(p$total[p$year == 1996]))
  skip_if_not_installed("ggplot2")
  expect_length(ggplot2::ggplot_build(plot(p))$data, 3L)
})

test_that("each sheet type round-trips through its template and the example files are read", {
  for (type in c("effects", "samples", "reviews", "membership")) {
    path <- tempfile(fileext = ".csv")
    expect_identical(qtp_template(path, type = type), path)
    x <- qtp_read(path, type = type)
    expect_identical(nrow(x), 0L, label = type)
    expect_identical(names(x), names(qtp_template(type = type)), label = type)
    expect_identical(nrow(qtp_template(type = type)), 0L)
    unlink(path)
  }
  expect_identical(names(qtp_template(type = "samples")),
                   c("sample_id", "paper_id", "relation", "year", "estimate", "se", "pooled_in",
                     "metric", "notes"))
  expect_identical(names(qtp_template(type = "reviews")),
                   c("review_id", "relation", "year", "cutoff_year", "estimate", "se", "tau", "k",
                     "model", "kind", "corrected", "metric", "label"))
  expect_identical(names(qtp_template(type = "membership")),
                   c("review_id", "sample_id", "paper_id", "relation", "notes"))
  expect_identical(qtp_template(), qtp_template(type = "effects"))
  samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv", package = "qtpR"),
                      type = "samples")
  expect_identical(nrow(samples), 12L)
  expect_identical(names(samples), names(qtp_template(type = "samples")))
  expect_equal(samples$estimate, c(.30, .36, .28, .25, .22, .27, .20, .18, .24, .19, .21, .17))
  expect_equal(samples$se, c(.08, .10, .07, .06, .05, .06, .05, .06, .07, .05, .06, .05))
  expect_identical(samples$pooled_in[c(1, 2, 11)], c("R1;R2", "R1", NA))
  expect_true(all(grepl("Hypothetical", samples$notes)))
  reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv", package = "qtpR"),
                      type = "reviews")
  expect_identical(reviews$review_id, c("R1", "R2"))
  expect_equal(reviews[c("year", "cutoff_year", "estimate", "se", "tau", "k")],
               data.frame(year = c(2020, 2026), cutoff_year = c(2020, 2026), estimate = c(.27, .21),
                          se = c(.03, .02), tau = c(.04, .03), k = c(7, 9)))
  expect_identical(reviews$model, c("random", "random"))
  expect_false(any(c("delta", "delta_se") %in% c(names(samples), names(reviews))))
})

test_that("the samples, reviews and membership readers check their own columns", {
  path <- tempfile(fileext = ".csv")
  read_error <- function(lines, type, message) {
    writeLines(lines, path)
    expect_error(qtp_read(path, type = type), message, fixed = TRUE)
  }
  writeLines(c("review_id,relation,year,cutoff_year,estimate,se,tau,k,kind",
               "T1,r,2015,,0.25,0,,,theory", "R1,r,2020,2019,0.3,,0.1,5,review"), path)
  x <- qtp_read(path, type = "reviews")
  expect_identical(x$se, c(0, NA))
  expect_identical(x$cutoff_year, c(NA, 2019))
  expect_false(any(c("delta", "delta_se") %in% names(x)))
  read_error(c("review_id;relation;year;cutoff_year;estimate;se", "R1;r;2020;2021;0,3;0,02"),
             "reviews", "cannot be later than year (the publication year): 'R1' (data row 1)")
  read_error(c("review_id,relation,year,se,tau,k", "R1,r,2020,-0.1,,", "R2,r,2021,.1,,"),
             "reviews", "se must be zero or positive (0 marks an exact theory value): 'R1'")
  read_error(c("review_id,relation,year,se,tau,k", "R1,r,2020,.1,-.1,", "R2,r,2021,.1,,2.5"),
             "reviews", "tau must be zero or positive: 'R1' (data row 1)")
  read_error(c("review_id,relation,year,se,k", "R1,r,2020,.1,4", "R2,r,2021,.1,2.5"),
             "reviews", "must be a positive whole number: 'R2' (data row 2)")
  read_error(c("review_id,relation,year", "R1,r,2020.5"), "reviews",
             "year must contain a whole year in every row: 'R1' (data row 1)")
  read_error(c("review_id,relation,year", ",r,2020", "R2,,2021"), "reviews",
             "review_id is required in every row (missing in data row 1)")
  read_error(c("review_id,relation", "R1,r"), "reviews",
             "Missing column(s): year. See qtp_template(type = \"reviews\")")

  read_error(c("sample_id,relation,year,estimate,se", "s1,r,2001,.3,.1", "s2,r,2002,.2,0"),
             "samples", "SE is unknown): 's2' (data row 2)")
  read_error(c("sample_id,relation,year,estimate,se", "s1;s2,r,2001,.3,.1"), "samples",
             "sample_id cannot contain ';', which separates review IDs in pooled_in: 's1;s2'")
  read_error(c("review_id,relation,year", "R1;R2,r,2020"), "reviews",
             "review_id cannot contain ';'")
  writeLines(c("sample_id,relation,year,estimate,se,pooled_in", "s1,r,2001,,,R1",
               "s2,r,2002,.2,.1,"), path)
  x <- qtp_read(path, type = "samples")
  expect_identical(x$estimate, c(NA, .2))
  expect_false(any(c("delta", "delta_se") %in% names(x)))
  read_error(c("sample_id,relation,year,estimate,se", "s1,r,,.3,.1"), "samples",
             "year is required in every row (missing in data row 1)")
  read_error(c("source_id,relation,year,estimate,se", "s1,r,2001,.3,.1"), "samples",
             "Missing column(s): sample_id")

  read_error(c("review_id,sample_id,paper_id,relation", "R1,s1,,r", "R1,,P2,", "R2,,,r",
               "R2,s3,P3,r"), "membership", "needs a sample_id or a paper_id: 'R2' (data row 3)")
  read_error(c("review_id,sample_id,paper_id,relation", "R1,s1,,r", "R1,,P2,", "R2,s3,P3,r"),
             "membership", "not both: 'R2' (data row 3)")
  read_error(c("review_id,relation", "R1,r"), "membership", "Missing column: sample_id or paper_id")
  writeLines(c("review_id,sample_id", "R1,s1", "R2,s2"), path)
  expect_identical(qtp_read(path, type = "membership")$sample_id, c("s1", "s2"))
  unlink(path)
})


test_that("the sensitivity table of the README holds the present numbers", {
  readme <- test_path("..", "..", "README.md")
  skip_if_not(file.exists(readme), "the README is not part of the installed package")
  text <- readLines(readme, encoding = "UTF-8")
  x <- suppressWarnings(qtp_sensitivity(qtp(tpb_data(), commitment = "provided")))
  x <- x[x$alpha == .05 & x$beta == .05, ]
  for (h in c("none", "source", "later")) {
    row <- grep(paste0("^\\| `\"", h, "\"`"), text, value = TRUE)
    expect_length(row, 1L)
    cells <- as.numeric(trimws(strsplit(row, "|", fixed = TRUE)[[1L]][3:8]))
    y <- x[x$holdout == h, ]
    expect_identical(cells[1:2], as.numeric(c(y$included, y$accuracy_n)), info = h)
    expect_equal(cells[3:4], round(c(y$signed_total, y$bayes_total), 3), info = h)
    expect_equal(cells[5], round(y$mean_crps, 3), info = h)
    expect_equal(cells[6], round(y$coverage_95, 2), info = h)
  }
})
