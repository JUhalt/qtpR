example_sample_sheet <- function() {
  qtp_read(system.file("extdata", "checkpoint-example-samples.csv", package = "qtpR"),
           type = "samples")
}

test_that("several effects of one sample are averaged into a composite", {
  d <- data.frame(sample_id = c("a", "a"), relation = "r", year = 2001, estimate = c(.2, .3),
                  se = c(.05, .07))
  expect_warning(x <- qtp_samples(d), "averaged into composites assuming effect_cor = 0.8: 'a'")
  expect_s3_class(x, "qtp_samples")
  expect_equal(x$estimate, .25, tolerance = 1e-6)
  expect_equal(x$se, .05700877, tolerance = 1e-6)
  expect_equal(x$se^2, (.05^2 + .07^2 + 2 * .8 * .05 * .07) / 4, tolerance = 1e-12)
  expect_identical(x$effects, 2L)
  expect_identical(x$sheet_rows, "1;2")
  expect_identical(attr(x, "composites"), 1L)
  expect_identical(attr(x, "effect_cor"), .8)
  expect_length(attr(x, "issues"), 1L)
  independent <- suppressWarnings(qtp_samples(d, effect_cor = 0))
  expect_equal(independent$se, sqrt(.05^2 + .07^2) / 2, tolerance = 1e-12)
  expect_identical(suppressWarnings(qtp_samples(d[2:1, ]))$estimate, x$estimate)
})

test_that("the bundled example becomes one row per sample, sorted, without issues", {
  expect_silent(x <- qtp_samples(example_sample_sheet()))
  expect_identical(names(x), c("relation", "sample_id", "paper_id", "year", "estimate", "se",
                               "effects", "sheet_rows", "pooled_in", "usable", "metric"))
  expect_identical(x$sample_id, paste0("s", 1:12))
  expect_identical(x$pooled_in[c(1, 2, 7, 11)], c("R1;R2", "R1", "R2", ""))
  expect_true(all(x$usable))
  expect_identical(attr(x, "has_pooled_in"), TRUE)
  expect_identical(attr(x, "composites"), 0L)
  expect_identical(attr(x, "issues"), character())
  set.seed(1)
  shuffled <- example_sample_sheet()[sample(12), ]
  y <- qtp_samples(shuffled)
  expect_equal(y[names(y) != "sheet_rows"], x[names(x) != "sheet_rows"])
  expect_identical(as.integer(y$sheet_rows), match(paste0("s", 1:12), shuffled$sample_id))
})

test_that("inconsistent samples are rejected with their IDs and rows", {
  base <- data.frame(sample_id = c("s1", "s2", "s2"), paper_id = c("P1", "P2", "P2"),
                     relation = "att_int", year = c(2009, 2010, 2010), estimate = c(.3, .36, .3),
                     se = c(.08, .1, .1), method = c("old", "new", "new"))
  sample_error <- function(data, message, ...) {
    expect_error(qtp_samples(data, ...), message, fixed = TRUE)
  }
  d <- base
  d$year[3] <- 2011
  sample_error(d, "Sample 's2' (relation att_int; rows 2, 3) has different years: 2010, 2011")
  d <- base
  d$paper_id[3] <- "P3"
  sample_error(d, "Sample 's2' (relation att_int; rows 2, 3) has different papers: P2, P3")
  d$paper_id[3] <- NA
  sample_error(d, "different papers: P2, (blank)")
  d <- base
  d$method[3] <- "old"
  sample_error(d, paste("Sample 's2' (relation att_int; rows 2, 3) has different values of",
                        "moderator 'method': new, old\nGive independent subsamples distinct",
                        "sample_ids or harmonize the values."), moderators = "method")
  expect_silent(qtp_samples(d[-3, ], moderators = "method"))
  d <- base
  d$sample_id[1] <- "s1;s4"
  expect_error(qtp_samples(d), "cannot contain ';'.*'s1;s4' \\(row 1\\)")
  d <- base
  d$se[2:3] <- c(0, -.1)
  expect_error(qtp_samples(d), "se must be positive.*'s2' \\(rows 2, 3\\)")
  d <- base
  d$year[1] <- 2009.5
  expect_error(qtp_samples(d), "whole year.*'s1' \\(row 1\\)")
  d <- base
  d$sample_id[2] <- " "
  expect_error(qtp_samples(d), "sample_id is missing in row 2")
  d <- base
  d$metric <- c("fisher_z", "r", NA)
  sample_error(d, "Relation 'att_int' mixes effect metrics: 'fisher_z' (row 1), 'r' (row 2)")
  sample_error(base, "effect_cor must be a single number between 0 and 1", effect_cor = 1.5)
  sample_error(base, "effect_cor must be", effect_cor = "high")
  sample_error(base, "Moderator column(s) not found: 'design'", moderators = "design")
  sample_error(base, "cannot share a name", moderators = "year")
  sample_error(base[-1], paste("Column(s) not found: sample (looked for 'sample_id'). See",
                               "qtp_template(type = \"samples\")"))
})

test_that("unusable effects are dropped from composites and unusable samples are kept", {
  d <- data.frame(sample_id = c("a", "a", "b"), relation = "r", year = c(2001, 2001, 2002),
                  estimate = c(.2, NA, .4), se = c(.05, .07, NA))
  x <- qtp_samples(d)
  expect_identical(x$effects, c(1L, 0L))
  expect_identical(x$estimate[1], .2)
  expect_identical(x$se[1], .05)
  expect_identical(x$sheet_rows, c("1;2", "3"))
  expect_identical(x$usable, c(TRUE, FALSE))
  expect_true(is.na(x$estimate[2]) && is.na(x$se[2]))
  expect_identical(attr(x, "composites"), 0L)
})

test_that("pooled_in is the union across the effect rows of a sample, with an issue", {
  d <- data.frame(sample_id = c("s1", "s1", "s2"), relation = "r", year = c(2001, 2001, 2002),
                  estimate = c(.2, .3, .4), se = .05, pooled_in = c("R2; R1", "R3", NA))
  expect_warning(x <- qtp_samples(d), "pooled_in differs.*union.*'s1' \\(r; rows 1, 2\\)")
  expect_identical(x$pooled_in, c("R1;R2;R3", ""))
  expect_length(attr(x, "issues"), 2L)
  expect_match(attr(x, "issues")[2], "pooled_in differs")
  same <- d
  same$pooled_in[2] <- "R1;R2"
  expect_length(attr(suppressWarnings(qtp_samples(same)), "issues"), 1L)
})

test_that("optional columns are optional only under their default names", {
  d <- data.frame(sample_id = c("a", "b"), relation = "r", year = 2001:2002, estimate = .3,
                  se = .05)
  x <- qtp_samples(d)
  expect_identical(x$paper_id, c("a", "b"))
  expect_identical(x$pooled_in, c("", ""))
  expect_identical(attr(x, "has_pooled_in"), FALSE)
  expect_error(qtp_samples(d, paper = "study"), "paper \\(looked for 'study'\\)")
  expect_error(qtp_samples(d, pooled_in = "reviews"), "pooled_in \\(looked for 'reviews'\\)")
  d$paper_id <- c("P1", " ")
  expect_identical(qtp_samples(d)$paper_id, c("P1", "b"))
})

test_that("column names can be bare, quoted, or held in variables", {
  d <- data.frame(id = c("a", "b"), rel = "r", yr = 2001:2002, z = c(.3, .2), z_se = .05,
                  study = "P", reviews = c("R1", NA), method = c("old", "new"))
  expected <- qtp_samples(d, relation = "rel", year = "yr", effect = "z", se = "z_se",
                          sample = "id", paper = "study", pooled_in = "reviews",
                          moderators = "method")
  expect_identical(expected$paper_id, c("P", "P"))
  expect_identical(expected$pooled_in, c("R1", ""))
  expect_identical(expected$method, c("old", "new"))
  bare <- qtp_samples(d, relation = rel, year = yr, effect = z, se = z_se, sample = id,
                      paper = study, pooled_in = reviews, moderators = "method")
  expect_identical(bare, expected)
  column <- "z"
  expect_identical(qtp_samples(d, relation = rel, year = yr, effect = column, se = z_se,
                               sample = id, paper = study, pooled_in = reviews,
                               moderators = "method"), expected)
  wrapper <- function(data, effect_column) {
    qtp_samples(data, relation = "rel", year = "yr", effect = effect_column, se = "z_se",
                sample = "id", paper = "study", pooled_in = "reviews", moderators = "method")
  }
  expect_identical(wrapper(d, "z"), expected)
  expect_error(qtp_samples(d, relation = rel, year = yr, se = z_se, sample = id),
               "effect \\(looked for 'estimate'\\)")
  expect_error(qtp_samples(d, relation = rel, year = yr, effect = .3, se = z_se, sample = id),
               "qtp_samples\\(\\) takes column names, not values")
  expect_error(qtp_samples(d, relation = rel, year = year_column), "Column 'year_column'")
})

test_that("correlations and confidence intervals convert to the analysis scale", {
  z <- qtp_fisher_z(.3, 103)
  expect_equal(z$estimate, .3095196, tolerance = 1e-6)
  expect_equal(z$se, .1, tolerance = 1e-6)
  expect_identical(qtp_fisher_z(c(.1, NA))$se, c(NA_real_, NA_real_))
  expect_equal(qtp_fisher_z(c(.1, .2), c(28, 53))$se, c(.2, 1 / sqrt(50)))
  expect_error(qtp_fisher_z(1), "strictly between -1 and 1")
  expect_error(qtp_fisher_z(.3, 3), "exceed 3")
  expect_equal(qtp_se_from_ci(.18, .32, transform = "fisher_z"), .0381804, tolerance = 1e-6)
  expect_equal(qtp_se_from_ci(.10, .30, df = 9), .04420559, tolerance = 1e-6)
  expect_equal(qtp_se_from_ci(.8, 1.5, transform = "log"), .1603623, tolerance = 1e-6)
  expect_equal(qtp_se_from_ci(.1, .3), .2 / (2 * stats::qnorm(.975)))
  expect_equal(qtp_se_from_ci(c(.1, .2), c(.3, .5), level = .9),
               c(.2, .3) / (2 * stats::qnorm(.95)))
  expect_error(qtp_se_from_ci(.3, .1), "lower is above upper")
  expect_error(qtp_se_from_ci(-.2, .3, transform = "log"), "must be positive")
  expect_error(qtp_se_from_ci(.5, 1, transform = "fisher_z"), "strictly between -1 and 1")
  expect_error(qtp_se_from_ci(.1, .3, level = 95), "level")
})

test_that("missing sample sizes give missing SEs; a missing df names its position", {
  # A blank n column read as logical NA, like a blank r column
  expect_identical(qtp_fisher_z(c(.3, .4), n = c(NA, NA))$se, c(NA_real_, NA_real_))
  expect_identical(qtp_fisher_z(c(.3, .4), n = NA)$se, c(NA_real_, NA_real_))
  expect_equal(qtp_fisher_z(c(.3, .4), n = c(NA, 103))$se, c(NA, .1))
  expect_error(qtp_fisher_z(c(.3, .4), n = c("50", "60")), "n must be numeric sample sizes")
  expect_error(qtp_fisher_z(c(.3, .4), n = c(50, 60, 70)), "n must be one sample size or one per")
  expect_error(qtp_se_from_ci(c(.1, .2), c(.3, .4), df = c(9, NA)),
               "df is missing at position(s) 2: give each interval's degrees of freedom",
               fixed = TRUE)
  expect_error(qtp_se_from_ci(.1, .3, df = NA), "df is missing at position(s) 1", fixed = TRUE)
  expect_error(qtp_se_from_ci(.1, .3, df = 0), "df must be positive")
  expect_identical(qtp_se_from_ci(c(.1, NA), c(.3, .4), df = c(9, 9))[2], NA_real_)
})

test_that("numeric IDs are written in full, so they match the same IDs read as text", {
  expect_identical(blank_to_na(c(100000, 1.5, NA, 1e15, -2e5, 100001, 120000)),
                   c("100000", "1.5", NA, "1000000000000000", "-200000", "100001", "120000"))
  expect_identical(blank_to_na(c(100000L, NA)), c("100000", NA))
  expect_identical(blank_to_na(c(" a ", "", NA)), c("a", NA, NA))
  d <- data.frame(sample_id = c(100000, 100001, 200000, 300000, 300001), relation = "x",
                  year = c(2000, 2001, 2002, 2006, 2007), estimate = c(.3, .2, .25, .3, .35),
                  se = .1, paper_id = c(100000, 100000, 200000, 300000, 300000))
  x <- qtp_samples(d)
  expect_identical(x$sample_id, c("100000", "100001", "200000", "300000", "300001"))
  expect_identical(unique(x$paper_id), c("100000", "200000", "300000"))
  # A membership sheet read with qtp_read() holds the IDs as text.
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  writeLines(c("review_id,sample_id", "R1,100000", "R1,100001", "R1,200000"), path)
  membership <- qtp_read(path, type = "membership")
  rv <- data.frame(review_id = "R1", relation = "x", year = 2004, cutoff_year = 2003,
                   estimate = .25, se = .06, tau = .05, k = 3)
  fit <- suppressWarnings(qtp_reviews(d[names(d) != "paper_id"], rv, membership, tau = .05))
  expect_identical(fit$reviews$members_in_data, 3L)
  expect_false(any(grepl("not in the data|e\\+05", fit$issues)))
  # Numeric membership against text samples
  text <- d
  text$sample_id <- as.character(c("100000", "100001", "200000", "300000", "300001"))
  numeric_membership <- data.frame(review_id = "R1", sample_id = c(100000, 100001, 200000))
  fit <- suppressWarnings(qtp_reviews(text[names(d) != "paper_id"], rv, numeric_membership,
                                      tau = .05))
  expect_identical(fit$reviews$members_in_data, 3L)
})
