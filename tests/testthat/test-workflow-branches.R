# Branches of the sheet reader, the templates, the period plots and tables, the
# conversions and two print methods that the other test files do not reach.

# A copy of `f` that finds no suggested package, whatever is installed.
without_packages <- function(f) {
  environment(f) <- list2env(list(requireNamespace = function(...) FALSE), parent = environment(f))
  f
}

header <- "source_id,relation,year,estimate,se"

# Reads a sheet given as lines of text or as raw bytes.
read_as <- function(x, ...) {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  if (is.raw(x)) writeBin(x, path) else writeLines(x, path)
  qtp_read(path, ...)
}

test_that("a path that leads to no file is named", {
  expect_error(qtp_read("no-such-sheet.csv"), "^File not found: no-such-sheet.csv$")
})

test_that("a path must be one file name, not several and not a folder", {
  text <- "path must be one file name, as text (for example \"sheet.csv\")"
  for (bad in list(c("a.csv", "b.csv"), NA, NA_character_, 1, character(), "")) {
    expect_error(qtp_read(bad), text, fixed = TRUE)
    expect_error(qtp_template(bad), text, fixed = TRUE)
  }
  expect_error(qtp_read(NULL), text, fixed = TRUE)
  folder <- tempfile("sheets")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE))
  text <- paste0("path is a folder: ", folder, ". Give the name of a file, for example ", file.path(folder, "sheet.csv"))
  expect_error(qtp_read(folder), text, fixed = TRUE)
  expect_error(qtp_template(folder), text, fixed = TRUE)
  # It used to write into the folder and to return the folder's name.
  expect_error(qtp_template(folder, overwrite = TRUE), text, fixed = TRUE)
  expect_length(list.files(folder), 0L)
  path <- file.path(folder, "sheet.csv")
  expect_identical(qtp_template(path), path)
  expect_error(qtp_template(path), "exists; use overwrite = TRUE", fixed = TRUE)
})

test_that("UTF-16 files stop, and the byte-order mark of a UTF-8 file is dropped", {
  sheet <- paste0(header, "\nM\u00fcller2001,r,2001,.3,.05\n")
  bytes <- function(to) iconv(sheet, "UTF-8", to, toRaw = TRUE)[[1]]
  text <- "^This file is UTF-16 text; save it from the spreadsheet as 'CSV UTF-8' instead$"
  expect_error(read_as(c(as.raw(c(0xFF, 0xFE)), bytes("UTF-16LE"))), text)
  expect_error(read_as(c(as.raw(c(0xFE, 0xFF)), bytes("UTF-16BE"))), text)
  # The mark would otherwise become part of the first column name.
  expect_silent(x <- read_as(c(as.raw(c(0xEF, 0xBB, 0xBF)), bytes("UTF-8"))))
  expect_identical(names(x)[1], "source_id")
  expect_identical(x$source_id, "M\u00fcller2001")
})

test_that("a file that is not UTF-8 stops when UTF-8 is asked for, and the advice works", {
  bytes <- iconv(paste0(header, "\nM\u00fcller2001,r,2001,.3,.05\n"), "UTF-8", "windows-1252", toRaw = TRUE)[[1]]
  expect_error(read_as(bytes, encoding = "UTF-8"),
               "^File is not valid UTF-8; try encoding = 'windows-1252'$")
  expect_silent(x <- read_as(bytes, encoding = "windows-1252"))
  expect_identical(x$source_id, "M\u00fcller2001")
})

test_that("empty files and repeated column names stop", {
  expect_error(read_as(raw(0)), "^The file is empty$")
  expect_error(read_as(c("", "  ", "")), "^The file is empty$")
  expect_error(read_as(c(paste0(header, ",se,relation,se"), "A,r,2001,.3,.05,.05,r,.05")),
               "^Column names must be unique \\(repeated: se, relation\\)$")
})

test_that("a reviews sheet read as effects gets a hint that works", {
  lines <- c("review_id,relation,year,estimate,se", "R1,r,2001,.3,.05")
  expect_error(read_as(lines), paste0("Missing column(s): source_id. See qtp_template() for the expected layout. ",
                                      "This looks like a reviews sheet: read it with qtp_read(path, type = \"reviews\")."),
               fixed = TRUE)
  expect_identical(read_as(lines, type = "reviews")$review_id, "R1")
})

test_that("the hint for missing columns names a type that can read the sheet", {
  hint <- function(lines) sub("^.* for the expected layout\\. ", "", conditionMessage(expect_error(read_as(lines))))
  looks <- function(type) paste0("This looks like a ", type, " sheet: read it with qtp_read(path, type = \"", type, "\").")
  works <- function(lines, type) {
    expect_identical(hint(lines), looks(type))
    expect_identical(nrow(read_as(lines, type = type)), 1L)
  }
  works(c("review_id,sample_id,paper_id,relation,notes", "R1,s1,,r,"), "membership")
  works(c("review_id,paper_id", "R1,P1"), "membership")
  works(c("sample_id,relation,year,estimate,se", "s1,r,2001,.3,.05"), "samples")
  works(c("review_id,paper_id,relation,year", "R1,P1,r,2001"), "reviews")
  # Columns that the other type lacks too are named.
  yr <- c("sample_id,relation,yr,estimate,se", "s1,r,2001,.3,.05")
  expect_identical(hint(yr), paste0("This looks like a samples sheet: name its column(s) as in ",
                                    "qtp_template(type = \"samples\") (missing: year) and read it with ",
                                    "qtp_read(path, type = \"samples\")."))
  expect_match(hint(c("review_id,rel,yr", "R1,r,2001")), "(missing: relation, year)", fixed = TRUE)
  # With source_id it is an effects sheet, whatever other IDs it has.
  for (id in c("sample_id", "review_id"))
    expect_match(hint(c(paste0("source_id,", id, ",relation,yr,estimate,se"), "A,x,r,2001,.3,.05")),
                 "^If your columns have other names, rename them in the sheet")
})

test_that("columns named in another script are not taken for a template column", {
  # 'effect k' in Chinese and Greek delta: without these letters they were k and se.
  expect_silent(near_miss_columns(c("\u6548\u5e94k", "\u03b4_se"), c("k", "se")))
  expect_warning(near_miss_columns(c("\u6548\u5e94k", "S.E."), c("k", "se")),
                 "differ from the template: 'S.E.' (did you mean 'se'?). Rename", fixed = TRUE)
})

test_that("effects sheets need a source and a relation in every row", {
  expect_error(read_as(c(header, "A,r,2001,.3,.05", " ,r,2002,.3,.05", ",r,2003,.3,.05")),
               "^source_id is required in every row \\(missing in data row 2\\)$")
  expect_error(read_as(c(header, "A,r,2001,.3,.05", "B,r,2002,.3,.05", "C,,2003,.3,.05")),
               "^relation is required in every row \\(missing in data row 3\\)$")
})

test_that("samples sheets need whole years, and long lists of rows are cut after five", {
  header <- "sample_id,relation,year,estimate,se"
  expect_error(read_as(c(header, "s1,r,2001,.3,.05", "s2,r,2001.5,.3,.05", "s3,r,2002,.3,.05", "s2,r,2002.5,.3,.05"),
                       type = "samples"),
               "^year must contain a whole year in every row: 's2' \\(data rows 2, 4\\)$")
  sheet <- function(n, cells) c(header, paste0("s", seq_len(n), cells))
  no_se <- paste0("'s", 1:5, "' (data row ", 1:5, ")", collapse = ", ")
  expect_error(read_as(sheet(7, ",r,2001,.3,0"), type = "samples"), paste0(no_se, " and 2 more"), fixed = TRUE)
  message <- conditionMessage(expect_error(read_as(sheet(5, ",r,2001,.3,0"), type = "samples")))
  expect_identical(message, paste0("se must be positive (leave the cell blank if the SE is unknown): ", no_se))
  expect_error(read_as(sheet(7, ",,2001,.3,.05"), type = "samples"),
               "^relation is required in every row \\(missing in data rows 1, 2, 3, 4, 5 and 2 more\\)$")
})

test_that("a membership sheet may list papers only", {
  x <- read_as(c("review_id,paper_id", "R1,P1", "R1,P2"), type = "membership")
  expect_identical(x, data.frame(review_id = c("R1", "R1"), paper_id = c("P1", "P2")))
  expect_error(read_as(c("review_id,paper_id,notes", "R1,P1,", "R2,,no list"), type = "membership"),
               "^Each membership row needs a sample_id or a paper_id: 'R2' \\(data row 2\\)$")
})

test_that("a template that cannot be written stops", {
  path <- file.path(tempfile("no-such-folder"), "template.csv")
  expect_error(suppressWarnings(qtp_template(path)), paste("Could not write", path), fixed = TRUE)
  expect_false(file.exists(path))
})

test_that("the period plot of a trajectory marks included rows only", {
  skip_if_not_installed("ggplot2")
  # A, the founding source, lacks an SE and C an estimate. B and D are scored:
  # .3 * .28 - .045 = .039 and .3 * .25 - .045 = .030.
  d <- small_program()
  d$anchor_type <- "historical"
  d$anchor_id <- "A"
  d$se[1] <- NA
  d$estimate[3] <- NA
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  shown <- function(p, layer) ggplot2::layer_data(p, layer)[c("x", "y")]
  p <- plot(qtp_trajectory(fit, "signed_scaled"))
  expect_identical(p$labels$y, "Sum of scaled signed HQ (TQ)")
  expect_equal(shown(p, 2), data.frame(x = c(2011, 2013), y = c(.039, .030)), ignore_attr = TRUE)
  expect_equal(shown(p, 3), data.frame(x = 2012, y = 0), ignore_attr = TRUE)
  # qtp_periods() knows nothing of the holdout: the founding year has a row and no score.
  p <- plot(qtp_periods(d$year, fit$rows$signed_scaled))
  expect_identical(p$labels$y, "Sum of scores")
  expect_equal(shown(p, 3), data.frame(x = c(2010, 2012), y = 0), ignore_attr = TRUE)
})

test_that("period plots and tables check their input and the package they need", {
  text <- "^Supply qtp_periods\\(\\) or qtp_trajectory\\(\\) output$"
  periods <- qtp_periods(2001:2002, c(1, 2))
  expect_error(without_packages(plot.qtp_periods)(periods), "^Install ggplot2 to plot yearly totals$")
  expect_error(suppressWarnings(without_packages(qtp_table)(periods)), "^Install knitr to use qtp_table\\(\\)$")
  skip_if_not_installed("knitr")
  expect_error(suppressWarnings(qtp_table(periods[c("year", "rows", "total")])), text)
  skip_if_not_installed("ggplot2")
  expect_error(suppressWarnings(qtp_plot(periods[c("year", "rows")])), text)
  # A selection of columns is plotted as any data frame.
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_null(plot(periods[c("year", "total")]))
})

test_that("qtp_fisher_z() keeps a blank column of correlations and stops at other input", {
  # 1 / sqrt(103 - 3) = .1 does not depend on the correlation.
  expect_equal(qtp_fisher_z(c(NA, NA), n = 103), data.frame(estimate = c(NA_real_, NA_real_), se = c(.1, .1)))
  text <- "^r must be a numeric vector of correlations$"
  for (bad in list("0.3", numeric(), NULL, c(TRUE, FALSE))) expect_error(qtp_fisher_z(bad), text)
})

test_that("infinite sample sizes and confidence limits stop with their positions", {
  expect_error(qtp_fisher_z(c(.3, .2), n = c(50, Inf)), "^Sample sizes must be finite \\(positions 2\\)$")
  text <- "An interval with an infinite limit gives no SE (position(s) 1, 3): enter NA for its limits"
  expect_error(qtp_se_from_ci(c(.1, .1, -Inf), c(Inf, .3, .3)), text, fixed = TRUE)
  expect_error(qtp_se_from_ci(.8, Inf, transform = "log"), "infinite limit", fixed = TRUE)
  expect_identical(is.na(qtp_se_from_ci(c(.1, .1), c(NA, .3))), c(TRUE, FALSE))
})

test_that("qtp_se_from_ci() gives a missing SE for blank limits and stops at misaligned ones", {
  upper <- .1 + 2 * stats::qnorm(.975) * .05
  expect_equal(qtp_se_from_ci(c(.1, .1), c(upper, NA)), c(.05, NA))
  expect_identical(qtp_se_from_ci(NA, .3), NA_real_)
  expect_identical(qtp_se_from_ci(c(.1, .2), c(NA, NA)), c(NA_real_, NA_real_))
  expect_identical(qtp_se_from_ci(c(NA, NA), c(NA, NA), transform = "fisher_z"), c(NA_real_, NA_real_))
  text <- "^lower and upper must be numeric vectors of the same length$"
  expect_error(qtp_se_from_ci(c(.1, .2), c(.3, .4, .5)), text)
  expect_error(qtp_se_from_ci("0.1", .3), text)
  expect_error(qtp_se_from_ci(.1, numeric()), text)
})

example_reviews <- function(...) {
  read <- function(type) qtp_read(system.file("extdata", paste0("checkpoint-example-", type, ".csv"),
                                              package = "qtpR"), type = type)
  suppressWarnings(qtp_reviews(read("samples"), read("reviews"), ...))
}

test_that("part of a decomposition prints as a plain data frame", {
  parts <- qtp_decompose(example_reviews(tau = .05))
  heading <- "Skill of the published reviews against the cumulative meta-analysis, decomposed"
  expect_identical(capture.output(print(parts))[1], heading)
  some <- parts[c("group", "component", "crps")]
  out <- capture.output(shown <- withVisible(print(some)))
  expect_false(shown$visible)
  expect_identical(shown$value, some)
  expect_false(heading %in% out)
  back <- utils::read.table(text = out, header = TRUE)
  expect_identical(back$component, rep(c("total", "analysis", "selection", "recency"), 2))
  # The decimals of a whole decomposition: five, or as many as asked for.
  expect_identical(sub("^.* ", "", out[-1]), sprintf("%.5f", parts$crps))
  out <- capture.output(print(some, digits = 2))
  expect_identical(sub("^.* ", "", out[-1]), sprintf("%.2f", parts$crps))
  none <- capture.output(print(parts[0, ]))
  expect_false(heading %in% none)
  expect_match(none, "<0 rows>", fixed = TRUE, all = FALSE)
})

test_that("the summary of a review fit says that the caution on tau was tested for qtp()", {
  one <- function(x) gsub("\\s+", " ", paste(capture.output(print(x)), collapse = " "))
  expect_match(one(summary(example_reviews(tau = "prequential"))), fixed = TRUE, paste0(
    "With tau = \"prequential\", 95% intervals were often too narrow in our simulations of qtp(), even with 20 ",
    "samples per relation (see \"Relations with few rows\" in ?qtp)."))
  own <- one(summary(suppressWarnings(qtp(small_program(), commitment = "provided", tau = "prequential"))))
  expect_match(own, "often too narrow in our simulations, even with 20 estimates per relation", fixed = TRUE)
})

test_that("no sentences, no heading", {
  # A fit always has a scored row, so only the internal function meets this case.
  expect_silent(out <- withVisible(cat_plain_words(character())))
  expect_identical(out, list(value = NULL, visible = FALSE))
  expect_identical(capture.output(cat_plain_words("One sentence.")), c("", "In plain words", "  One sentence."))
})
