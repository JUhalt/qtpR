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

test_that("correlations outside [-1, 1] raise an issue that names them", {
  d <- data.frame(source_id = paste0("s", 1:5), relation = "x", year = 2001:2005, estimate = c(.2, .3, 18, .28, .25),
                  se = .05, delta = .3, delta_se = .02, anchor_id = "external", anchor_year = 2000, metric = "Pearson r")
  issues <- function(d, ...) suppressWarnings(qtp(d, ...))$issues
  r <- function(x) grep("outside [-1, 1]", x, fixed = TRUE, value = TRUE)
  found <- r(issues(d, commitment = "provided"))
  expect_length(found, 1L)
  expect_match(found, "^1 estimate\\(s\\) with the metric r .*: 's3: 18' \\(data row 3\\)$")
  expect_warning(qtp(d, commitment = "provided"), "missing decimal point")
  # The value is scored as entered
  expect_equal(suppressWarnings(qtp(d, commitment = "provided"))$rows$estimate[3], 18)
  # A commitment as a percentage, reported only where it was provided
  p <- transform(d, estimate = .3, delta = 30)
  expect_match(r(issues(p, commitment = "provided")), "^5 commitment.*'x: 30' \\(data rows 1, 2, 3, 4, 5\\)$")
  expect_length(r(issues(p, commitment = "earliest")), 0L)
  # Other metrics, and sheets that name none, have no such bound
  expect_length(r(issues(transform(d, metric = "d"), commitment = "provided")), 0L)
  expect_length(r(issues(d[names(d) != "metric"], commitment = "provided")), 0L)
  expect_length(r(issues(transform(d, estimate = c(1, -1, 0, NA, .2)), commitment = "provided")), 0L)
})

test_that("years that are probably typing errors raise an issue", {
  d <- data.frame(source_id = paste0("s", 1:5), relation = "x", year = 2001:2005, estimate = .3, se = .05,
                  delta = .3, delta_se = .02, anchor_id = "external", anchor_year = 2000)
  y <- function(...) grep("fewer than four digits", suppressWarnings(qtp(transform(d, ...), "provided"))$issues,
                          value = TRUE)
  expect_length(y(), 0L)
  expect_match(y(year = c(2001:2004, 20055)), "^1 year value.*: 's5: 20055' \\(data row 5\\)$")
  expect_match(y(year = c(1, 2002:2005)), "'s1: 1' (data row 1)", fixed = TRUE)
  expect_match(y(anchor_year = c(99, rep(2000, 4))), "^1 anchor_year value.*'x: 99' \\(data row 1\\)$")
  # Every anchor_year without its century, beside years with it
  expect_match(y(anchor_year = 0), "^5 anchor_year value")
  # Waves numbered 1, 2, 3
  expect_length(y(year = 1:5, anchor_year = 0), 0L)
  # No issue is an empty character vector, not NULL
  expect_identical(suppressWarnings(qtp(d, "provided"))$issues, character())
  # A date stored as a number makes every row a retrodiction
  expect_error(qtp(transform(d, anchor_year = 39569), "provided"), "check anchor_year")
})

test_that("samples and reviews raise the same issues", {
  set.seed(1)
  x <- qtp_simulate_reviews()
  x$samples$metric <- "r"
  x$samples$estimate[3] <- 12
  x$samples$year[5] <- 20055
  x$reviews$estimate[2] <- 25
  x$reviews$cutoff_year[1] <- 8
  expect_warning(s <- qtp_samples(x$samples), "outside [-1, 1]", fixed = TRUE)
  issues <- suppressWarnings(qtp_reviews(x$samples, x$reviews))$issues
  has <- function(text) sum(grepl(text, issues, fixed = TRUE))
  expect_identical(has(paste0("'", x$samples$sample_id[3], ": 12' (row 3)")), 1L)
  expect_identical(has(paste0("'", x$samples$sample_id[5], ": 20055' (row 5)")), 1L)
  expect_identical(has(paste0("1 published estimate(s) with the metric r")), 1L)
  expect_identical(has(paste0("'", x$reviews$review_id[2], ": 25'")), 1L)
  expect_identical(has(paste0("'", x$reviews$review_id[1], ": 8'")), 1L)
  # A blank metric is that of the relation
  x$samples$metric[3] <- NA
  x$reviews$metric <- NA
  issues <- suppressWarnings(qtp_reviews(x$samples, x$reviews))$issues
  expect_identical(has("1 published estimate(s) with the metric r"), 1L)
  expect_identical(has(paste0("'", x$samples$sample_id[3], ": 12' (row 3)")), 1L)
  # Every review year or cutoff year without its century
  short <- transform(x$reviews, year = 90 + seq_len(nrow(x$reviews)), cutoff_year = 88)
  issues <- suppressWarnings(qtp_reviews(x$samples, short))$issues
  expect_identical(has(paste(nrow(short), "review year value(s)")), 1L)
  expect_identical(has(paste(nrow(short), "cutoff_year value(s)")), 1L)
  # The metric of the samples is given by the reviews only
  no_metric <- transform(x$samples, metric = NULL)
  x$reviews$metric <- "r"
  issues <- suppressWarnings(qtp_reviews(no_metric, x$reviews))$issues
  expect_identical(has("1 sample estimate(s) with the metric r"), 1L)
  expect_identical(has(paste0("'", x$samples$sample_id[3], ": 12'")), 1L)
  # The entry of the sheet is named, not the composite it goes into
  two <- rbind(no_metric, no_metric[3, ])
  two$estimate[nrow(two)] <- .1
  issues <- suppressWarnings(qtp_reviews(two, x$reviews))$issues
  expect_identical(has(paste0("'", x$samples$sample_id[3], ": 12' (row 3)")), 1L)
  # A metric that is added to a table of qtp_samples()
  table <- suppressWarnings(qtp_samples(no_metric))
  table$metric <- "r"
  issues <- suppressWarnings(qtp_reviews(table, transform(x$reviews, metric = NULL)))$issues
  expect_identical(has("1 sample estimate(s) with the metric r"), 1L)
  # ... also when the table already has the issue for another value
  table <- suppressWarnings(qtp_samples(x$samples))
  table$estimate[1] <- 31
  issues <- suppressWarnings(qtp_reviews(table, transform(x$reviews, metric = NULL)))$issues
  expect_identical(has(paste0("'", table$sample_id[1], ": 31'")), 1L)
  expect_identical(has(paste0("'", x$samples$sample_id[3], ": 12'")), 1L)
  # ... and when the table lists only some of its values, or a composite holds one
  many <- data.frame(sample_id = paste0("s", 1:10), relation = "x", year = 2001, se = .05, metric = "r",
                     estimate = c(31, 25, 18, 22, 40, 35, 28, 30, .3, .2))
  one <- data.frame(review_id = "R", relation = "x", year = 2000, estimate = .3, se = .02)
  of <- function(sheet) suppressWarnings(qtp_reviews(qtp_samples(sheet), one, membership = FALSE))$issues
  issues <- of(many)
  expect_identical(has("lie(s) outside [-1, 1]"), 1L)
  many$sample_id[9] <- "s1"
  issues <- of(many)
  expect_identical(has("lie(s) outside [-1, 1]"), 1L)
  # A metric that is corrected to r in the table is judged then
  table <- suppressWarnings(qtp_samples(data.frame(sample_id = paste0("s", 1:3), relation = "x", year = 2001,
                                                   estimate = c(1.8, .3, .2), se = .05, metric = "d")))
  table$metric <- "r"
  issues <- suppressWarnings(qtp_reviews(table, one, membership = FALSE))$issues
  expect_identical(has("'s1: 1.8'"), 1L)
  # A column whose name starts with metric is not the metric
  kept <- transform(no_metric, metric_original = "d")
  kept$estimate[3] <- .1
  expect_no_error(suppressWarnings(qtp_reviews(kept, transform(x$reviews, metric = "fisher_z"), moderators = "metric_original")))
  expect_no_error(suppressWarnings(qtp_reviews(suppressWarnings(qtp_samples(kept, moderators = "metric_original")),
                                               transform(x$reviews, metric = "fisher_z"))))
  # Every sample year without its century
  early <- transform(x$samples, year = rep_len(1:20, nrow(x$samples)))
  x$reviews$cutoff_year <- x$reviews$year
  expect_error(suppressWarnings(qtp_reviews(early, x$reviews, membership = FALSE)),
               "check the years: those of the samples have fewer than four digits", fixed = TRUE)
  expect_error(suppressWarnings(qtp_reviews(transform(early, estimate = NA_real_), x$reviews, membership = FALSE)),
               "have fewer than four digits; supply estimate and se for the samples", fixed = TRUE)
  # Every review year without its century: this is named when nothing can be scored for another reason
  old <- transform(x$reviews, year = seq_len(nrow(x$reviews)), cutoff_year = seq_len(nrow(x$reviews)))
  expect_error(suppressWarnings(qtp_reviews(transform(x$samples, estimate = NA_real_), old, membership = FALSE)),
               "check the years: those of the reviews have fewer than four digits; supply estimate and se for the samples", fixed = TRUE)
  issues <- suppressWarnings(qtp_reviews(early, x$reviews, membership = FALSE, holdout = "outside"))$issues
  expect_identical(has(paste(nrow(early), "sample year value(s)")), 1L)
  # An artifact-corrected estimate can lie outside
  x$reviews$corrected <- TRUE
  expect_false(any(grepl("published estimate(s) with the metric r", fixed = TRUE,
                         suppressWarnings(qtp_reviews(x$samples, x$reviews))$issues)))
})
