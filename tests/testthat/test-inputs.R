# Inputs that used to be ignored without a message (issue 42).

two_relations <- function() {
  data.frame(source_id = c("A", "B", "C", "D", "E", "F"),
             relation = rep(c("x_to_y", "y_to_z"), each = 3L),
             year = c(2000, 2004, 2008, 2001, 2005, 2009),
             estimate = c(.30, .28, .25, .40, .35, .38),
             se = c(.05, .06, .05, .04, .05, .06),
             stringsAsFactors = FALSE)
}

test_that("qtp_read() warns about a column that looks like a misspelled template column", {
  d <- two_relations()
  d$deltase <- ""
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  utils::write.csv(d, path, row.names = FALSE)
  expect_warning(qtp_read(path), "'deltase' \\(did you mean 'delta_se'\\?\\)")
  names(d)[names(d) == "deltase"] <- "Delta SE"
  utils::write.csv(d, path, row.names = FALSE)
  expect_warning(qtp_read(path), "'Delta SE' \\(did you mean 'delta_se'\\?\\)")
})

test_that("qtp_read() keeps quiet about columns that are not near a template column", {
  expect_no_warning(qtp_read(system.file("extdata", "tpb.csv", package = "qtpR")))
  d <- two_relations()
  d$notes_by_coder <- "x"
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  utils::write.csv(d, path, row.names = FALSE)
  expect_no_warning(qtp_read(path))
})

test_that("a single named tau that does not cover every relation gives a warning", {
  d <- two_relations()
  expect_warning(qtp(d, commitment = "earliest", tau = c(nothing_like_it = .1)),
                 "matches no relation in the data; it is applied to every relation")
  expect_warning(qtp(d, commitment = "earliest", tau = c(x_to_y = .1)),
                 "named 'x_to_y'; it is applied to every relation")
  expect_no_warning(qtp(d, commitment = "earliest", tau = .1))
  expect_no_warning(qtp(d, commitment = "earliest", tau = qtp_tau(d$estimate, d$se)))
  expect_no_warning(qtp(d, commitment = "earliest", tau = c(x_to_y = .1, y_to_z = .05)))
})

test_that("qtp() counts scored rows whose commitment has no anchor_year", {
  d <- two_relations()
  d$delta <- .3
  d$delta_se <- .05
  d$anchor_type <- "theory_derived"
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  expect_true(any(grepl("6 scored row(s) have a commitment without anchor_year", fit$issues, fixed = TRUE)))
  d$anchor_year <- 1999
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  expect_false(any(grepl("without anchor_year", fit$issues, fixed = TRUE)))
})

test_that("qtp_prepare() accepts bare column names, as qtp() does", {
  d <- data.frame(study = c("A", "B"), rel = "x_to_y", yr = 2001:2002, r = c(.3, .25), r_se = .05)
  by_string <- qtp_prepare(d, relation = "rel", year = "yr", effect = "r", se = "r_se", source = "study")
  by_name <- qtp_prepare(d, relation = rel, year = yr, effect = r, se = r_se, source = study)
  expect_identical(by_name, by_string)
  col <- "rel"
  expect_identical(qtp_prepare(d, relation = col, year = yr, effect = r, se = r_se, source = study), by_string)
  expect_error(qtp_prepare(d, relation = nope, year = yr, effect = r, se = r_se, source = study),
               "Column 'nope' \\(relation\\) not found")
})

test_that("the trajectory prints rounding error as 0 and keeps the stored values", {
  tr <- data.frame(year = 2001:2003, rows = 1L, included = 1L, scored = 1L, no_reference = 0L,
                   unscored = 0L, total = c(.2, -.2 + 5.551115e-17, 0), mean_score = c(.2, 5.551115e-17, 0),
                   cumulative = c(.2, 5.551115e-17, 5.551115e-17))
  class(tr) <- c("qtp_trajectory", "data.frame")
  shown <- capture.output(print(tr))
  expect_false(any(grepl("e-17", shown, fixed = TRUE)))
  expect_identical(tr$cumulative[2], 5.551115e-17)
  expect_identical(capture.output(print(tr)), capture.output(print(tr)))
  capture.output(shown_value <- withVisible(print(tr)))
  expect_false(shown_value$visible)
  set.seed(16)
  fit <- suppressWarnings(qtp(qtp_simulate(drift = .02, tau = .05), commitment = "earliest"))
  real <- qtp_trajectory(fit, "skill_crps")
  expect_s3_class(real, "data.frame")
  expect_s3_class(real, "qtp_trajectory")
  expect_false(any(grepl("e-1[5-7]", capture.output(print(real)))))
})

test_that("the duplicate check counts stacked theory versions apart", {
  obs <- data.frame(source_id = paste0("S", 1:8), relation = "x_to_y", year = 2001:2008,
                    estimate = c(.30, .28, .33, .25, .31, .27, .29, .35),
                    se = c(.05, .06, .05, .07, .05, .06, .05, .06))
  v1 <- transform(obs, theory_version = "v1", anchor_year = 2000, delta = .30, delta_se = .05,
                  anchor_type = "theory_derived")
  v2 <- transform(obs, theory_version = "v2", anchor_year = 2000, delta = .25, delta_se = .05,
                  anchor_type = "theory_derived")
  fit <- suppressWarnings(qtp(rbind(v1, v2), commitment = "provided", tau = .05))
  chk <- suppressWarnings(qtp_check(fit, checks = "integrity", B = 0))
  row <- chk$flags[chk$flags$check == "within_relation_duplicates", ]
  expect_identical(as.character(row$severity), "ok")
  expect_match(row$message, "8 further row(s) repeat an observation under another theory version", fixed = TRUE)
  expect_match(row$message, "No row repeats another row of its relation and theory version exactly.", fixed = TRUE)
})

test_that("short template names match only exactly, and ties go to the nearer name", {
  reviews <- names(qtp_template(type = "reviews"))
  have <- c("review_id", "relation", "year")
  for (extra in c("n", "N", "r", "sd", "sei", "kk"))
    expect_no_warning(near_miss_columns(c(have, extra), reviews))
  expect_warning(near_miss_columns(c(have, "K"), reviews), "'K' \\(did you mean 'k'\\?\\)")
  effects <- names(qtp_template())
  expect_warning(near_miss_columns(c("source_id", "relation", "year", "estimate", "se", "anchor_yr"), effects),
                 "'anchor_yr' \\(did you mean 'anchor_year'\\?\\)")
})

test_that("qtp_prepare() reads a variable holding a column name when it is passed on through ...", {
  d <- data.frame(study = c("A", "B"), rel = "x_to_y", yr = 2001:2002, r = c(.3, .25), r_se = .05)
  by_string <- qtp_prepare(d, relation = "rel", year = "yr", effect = "r", se = "r_se", source = "study")
  wrap <- function(data, ...) qtp_prepare(data, ...)
  forwarded <- function() {
    col2 <- "rel"
    wrap(d, relation = col2, year = "yr", effect = "r", se = "r_se", source = "study")
  }
  expect_identical(forwarded(), by_string)
  expect_identical(wrap(d, relation = rel, year = yr, effect = r, se = r_se, source = study), by_string)
})

test_that("an infinite value does not hide the other values of the printed trajectory", {
  tr <- data.frame(year = 2001:2003, rows = 1L, included = 1L, scored = 1L, no_reference = 0L,
                   unscored = 0L, total = c(.2, Inf, .014), mean_score = c(.2, Inf, .014),
                   cumulative = c(.2, Inf, Inf))
  class(tr) <- c("qtp_trajectory", "data.frame")
  shown <- capture.output(print(tr))
  expect_true(any(grepl("0.014", shown, fixed = TRUE)))
})

test_that("messages name the argument that solves the problem", {
  d <- data.frame(source_id = c("A", "B"), relation = "x", year = 2000:2001, r = c(.2, .3), se = .1)
  expect_error(qtp(d, commitment = "earliest"), "effect = \"its name\"", fixed = TRUE)
  expect_s3_class(suppressWarnings(qtp(d, effect = "r", commitment = "earliest")), "qtp_fit")
  names(d)[c(1, 4)] <- c("study", "estimate")
  expect_error(qtp_prepare(d), "source = \"its name\"", fixed = TRUE)
  expect_error(qtp_aggregate(d), "qtp() or qtp_reviews()", fixed = TRUE)
})

test_that("a type of sheet given in the wrong place stops", {
  dir <- tempfile("type")
  dir.create(dir)
  old <- setwd(dir)
  on.exit({ setwd(old); unlink(dir, recursive = TRUE) })
  expect_error(qtp_template("samples"), "use type = \"samples\"", fixed = TRUE)
  expect_length(list.files(), 0L)
  qtp_template("samples.csv", type = "samples")
  expect_error(qtp_read("samples.csv", "samples"), "use type = \"samples\"", fixed = TRUE)
  expect_error(qtp_read("samples.csv", "utf8"), "should be one of")
})
