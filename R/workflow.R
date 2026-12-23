#' Read a qtpR sheet saved as CSV
#'
#' Reads a spreadsheet saved as CSV (see [qtp_template()]) and checks its
#' columns. Files saved by Excel in its default Windows encoding are
#' detected and converted, so accented author names do not truncate the
#' data. Semicolon-separated files with decimal commas (common in European
#' locales) and tab-separated files are also recognized. Blank or
#' whitespace-only cells are read as missing, and empty rows are dropped. A
#' column without a header (for example, from a trailing separator) is
#' dropped when empty and otherwise kept as `unnamed_<position>`. Error
#' messages count data rows: the rows below the header, not counting empty
#' rows.
#'
#' `type` selects the layout of the sheet:
#'
#' * `"effects"` (default): one row per effect estimate, for [qtp()].
#'   Required columns: `source_id`, `relation`, `year`, `estimate`, `se`.
#'   Optional columns used by [qtp()]: `delta`, `delta_se`, `anchor_type`,
#'   `anchor_id`, `anchor_year`, `theory_version`, `primary_studies`,
#'   `metric`, `se_metric`, `original_metric` and `se_checked`. Blank
#'   `delta` and `delta_se` columns are added when absent.
#' * `"samples"`: one row per effect estimate of a primary sample, for
#'   [qtp_samples()] and [qtp_reviews()]. Required columns: `sample_id`,
#'   `relation`, `year`, `estimate`, `se` (the `estimate` and `se` cells may
#'   be blank). `se` must be positive where present. Optional columns:
#'   `paper_id`, `pooled_in`, `metric`, `se_metric`, `notes` and any
#'   moderators.
#' * `"reviews"`: one row per review and relation. Required columns:
#'   `review_id`, `relation`, `year`. Optional columns: `cutoff_year`,
#'   `estimate`, `se`, `tau`, `k`, `model`, `kind`, `corrected`, `metric`,
#'   `se_metric` and `label`. `se` and `tau` must be nonnegative (`se = 0` marks an exact
#'   theory value; blank cells are allowed), `k` a positive whole number,
#'   and `cutoff_year` not later than `year`.
#' * `"membership"`: which reviews pooled which samples. Required columns:
#'   `review_id` and `sample_id` or `paper_id`; each row names exactly one
#'   sample or one paper. Optional columns: `relation`, `notes`.
#'
#' Numeric columns (`year`, `estimate`, `se`, ...) are converted; other
#' columns are kept as text. Only the `"effects"` layout gains `delta`
#' columns.
#'
#' `qtp_read()` expects the column names of the template. Columns with
#' other names are kept but not used. A column whose name is close to an
#' absent template column (for example `deltase` or `Delta SE` for
#' `delta_se`) gives a warning that names the column it was probably meant
#' to be; rename it in the sheet.
#' If your sheet names the required columns differently, rename them in the
#' sheet, or read it with [utils::read.csv()] and name the columns in
#' [qtp()] (for example `qtp(d, commitment = "provided", effect = "r")`).
#' A sheet with a header and no data rows is returned with 0 rows; [qtp()]
#' then stops and asks for the rows.
#'
#' @param path Path to the CSV file.
#' @param encoding `"auto"` (default) reads UTF-8 and falls back to
#'   Windows-1252 when the file is not valid UTF-8. Otherwise the encoding to
#'   assume.
#' @param type The layout of the sheet: `"effects"`, `"samples"`,
#'   `"reviews"` or `"membership"`; see Details.
#' @return A data frame. For `"effects"`, numeric `year`, `estimate`, `se`,
#'   `delta`, `delta_se` (and `anchor_year` when present); for `"samples"`,
#'   numeric `year`, `estimate`, `se`; for `"reviews"`, numeric `year`,
#'   `cutoff_year`, `estimate`, `se`, `tau` and `k` when present.
#' @family data
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' str(tpb[1:5])
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' head(samples)
#' @export
qtp_read <- function(path, encoding = c("auto", "UTF-8", "windows-1252", "latin1"),
                     type = c("effects", "samples", "reviews", "membership")) {
  types <- eval(formals()$type)
  if (missing(type) && !missing(encoding) && is.character(encoding) && length(encoding) == 1L && encoding %in% types)
    stop("'", encoding, "' is a type of sheet: use type = \"", encoding, "\"", call. = FALSE)
  encoding <- match.arg(encoding)
  type <- match.arg(type)
  sheet <- read_sheet(path, encoding, required_columns[[type]],
                      if (type == "effects") "qtp_template()" else
                        paste0("qtp_template(type = \"", type, "\")"))
  d <- sheet$data
  # se_metric is not a misspelled metric. Optional columns outside the template
  # are known, but only under their own name, apart from case, spaces, dots and
  # underscores: one letter off would catch ordinary columns such as "checked".
  optional <- switch(type, effects = c("se_metric", "original_metric", "se_checked"),
                     samples = , reviews = "se_metric")
  letters_of <- function(x) gsub(".", "", normalized_id(x), fixed = TRUE)
  near_miss_columns(names(d), union(names(qtp_template(type = type)),
                                    optional[letters_of(optional) %in% letters_of(names(d))]))
  d <- switch(type, effects = check_effects_sheet(d, sheet$decimal_comma),
              samples = check_samples_sheet(d, sheet$decimal_comma),
              reviews = check_reviews_sheet(d, sheet$decimal_comma),
              membership = check_membership_sheet(d))
  rownames(d) <- NULL
  d
}

# The columns that a sheet of each type must have.
required_columns <- list(effects = c("source_id", "relation", "year", "estimate", "se"),
                         samples = c("sample_id", "relation", "year", "estimate", "se"),
                         reviews = c("review_id", "relation", "year"), membership = "review_id")

# Stops unless `path` is one file name; a folder is not one.
check_path <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path))
    stop("path must be one file name, as text (for example \"sheet.csv\")", call. = FALSE)
  if (dir.exists(path))
    stop("path is a folder: ", path, ". Give the name of a file, for example ",
         file.path(path, "sheet.csv"), call. = FALSE)
}

# Warns about columns that look like a misspelled template column while that
# template column is absent: the same letters apart from case, spaces, dots
# and underscores, or, for names of four or five letters, one letter off
# (two for names of six letters or more). Names of up to three letters (k,
# se, tau) match only exactly, since one letter off would catch ordinary
# columns such as n. Such columns are kept but not used, so without the
# warning a misspelled optional column would silently count as absent.
near_miss_columns <- function(have, known) {
  norm <- function(x) gsub(".", "", normalized_id(x), fixed = TRUE)
  absent <- setdiff(known, have)
  extra <- setdiff(have, known)
  extra <- extra[nzchar(norm(extra))]
  if (!length(absent) || !length(extra)) return(invisible(NULL))
  dist <- utils::adist(norm(extra), norm(absent))
  len <- nchar(norm(absent))
  limit <- ifelse(len >= 6L, 2L, ifelse(len >= 4L, 1L, 0L))
  close <- sweep(dist, 2L, limit, "<=")
  hit <- which(rowSums(close) > 0L)
  if (!length(hit)) return(invisible(NULL))
  # The nearest relative to the template name's length; ties go to the longer name.
  rel <- sweep(dist, 2L, pmax(len, 1L), "/")
  meant <- vapply(hit, function(i) {
    cand <- which(close[i, ])
    absent[cand[order(rel[i, cand], -len[cand])][1L]]
  }, character(1))
  warning("Column(s) not used because their names differ from the template: ",
          paste0("'", extra[hit], "' (did you mean '", meant, "'?)", collapse = ", "),
          ". Rename them in the sheet.", call. = FALSE)
  invisible(NULL)
}

# Parses a CSV sheet into a data frame of text columns: detects the encoding
# and the separator (the one that splits the header into the most `required`
# names), names unlabeled columns, checks for repeated and missing column
# names (`template` is the call suggested for the expected layout) and drops
# empty rows. Returns the data and whether decimal commas are expected.
read_sheet <- function(path, encoding, required, template = "qtp_template()") {
  check_path(path)
  if (!file.exists(path)) stop("File not found: ", path, call. = FALSE)
  bytes <- readBin(path, "raw", file.info(path)$size)
  if (length(bytes) >= 2L && (identical(bytes[1:2], as.raw(c(0xFF, 0xFE))) ||
                              identical(bytes[1:2], as.raw(c(0xFE, 0xFF)))))
    stop("This file is UTF-16 text; save it from the spreadsheet as 'CSV UTF-8' instead", call. = FALSE)
  if (length(bytes) >= 3L && identical(bytes[1:3], as.raw(c(0xEF, 0xBB, 0xBF)))) bytes <- bytes[-(1:3)]
  if (any(bytes == as.raw(0)))
    stop("This file contains NUL bytes, as UTF-16 text does; save it from the spreadsheet as ",
         "'CSV UTF-8' instead", call. = FALSE)
  text <- rawToChar(bytes)
  if (encoding == "auto") encoding <- if (validUTF8(text)) "UTF-8" else {
    message("File is not valid UTF-8; reading it as Windows-1252 (Excel's default CSV encoding)")
    "windows-1252"
  }
  if (encoding == "UTF-8") {
    if (!validUTF8(text)) stop("File is not valid UTF-8; try encoding = 'windows-1252'", call. = FALSE)
    Encoding(text) <- "UTF-8"
  } else {
    text <- iconv(text, encoding, "UTF-8")
  }
  lines <- strsplit(text, "\r\n|\r|\n")[[1L]]
  lines <- lines[nzchar(trimws(lines))]
  if (!length(lines)) stop("The file is empty", call. = FALSE)
  # Choose the separator that splits the header into the most required names.
  separators <- c(",", ";", "\t")
  found <- vapply(separators, function(s) {
    fields <- trimws(gsub('^"|"$', "", strsplit(lines[1L], s, fixed = TRUE)[[1L]]))
    sum(required %in% fields)
  }, numeric(1))
  sep <- separators[which.max(found)]
  text <- paste(lines, collapse = "\n")
  con <- textConnection(text)
  width <- max(utils::count.fields(con, sep = sep, quote = "\"", comment.char = ""), na.rm = TRUE)
  close(con)
  raw <- utils::read.table(text = text, sep = sep, header = FALSE, quote = "\"", fill = TRUE,
                           colClasses = "character", col.names = paste0("V", seq_len(width)),
                           na.strings = c("", "NA"), strip.white = TRUE, comment.char = "",
                           encoding = "UTF-8")
  header <- trimws(as.character(unlist(raw[1L, ])))
  header[is.na(header)] <- ""
  d <- raw[-1L, , drop = FALSE]
  d[] <- lapply(d, blank_to_na)
  unnamed <- !nzchar(header)
  if (any(unnamed)) {
    # Unlabeled columns (often from a trailing separator) are dropped when
    # empty and otherwise kept under a placeholder name.
    blank <- vapply(d, function(x) all(is.na(x)), logical(1))
    header[unnamed] <- paste0("unnamed_", which(unnamed))
    keep <- !(unnamed & blank)
    d <- d[keep]
    header <- header[keep]
  }
  names(d) <- header
  if (anyDuplicated(names(d)))
    stop("Column names must be unique (repeated: ", paste(unique(names(d)[duplicated(names(d))]),
                                                        collapse = ", "), ")", call. = FALSE)
  missing <- setdiff(required, names(d))
  if (length(missing)) {
    # Only the wording depends on the hint; any missing column is an error.
    stop("Missing column(s): ", paste(missing, collapse = ", "), ". See ", template,
         " for the expected layout.",
         if (template == "qtp_template()") paste0(" ", missing_column_hint(names(d))), call. = FALSE)
  }
  empty <- rowSums(!is.na(d)) == 0L
  list(data = d[!empty, , drop = FALSE], decimal_comma = sep == ";")
}

# What to do about an effects sheet that lacks columns. Without source_id, the
# ID column it does have shows which other type it probably is. That type is
# suggested only with the columns that it lacks in turn.
missing_column_hint <- function(have) {
  has <- function(...) any(c(...) %in% have)
  # A membership sheet pairs reviews with samples or papers and has no
  # estimates; a reviews sheet may name the paper of each review, with a year.
  pairs <- has("sample_id") || (has("paper_id") && !has("year"))
  type <- if (has("source_id")) NULL else
    if (has("review_id") && pairs && !has("estimate", "se")) "membership" else
      if (has("sample_id")) "samples" else if (has("review_id")) "reviews"
  if (is.null(type))
    return(paste0("If your columns have other names, rename them in the sheet, or read the file ",
                  "with read.csv() and name your columns in qtp() (for example effect = \"r\")."))
  lacking <- setdiff(required_columns[[type]], have)
  paste0("This looks like a ", type, " sheet: ",
         if (length(lacking)) paste0("name its column(s) as in qtp_template(type = \"", type, "\") (missing: ",
                                     paste(lacking, collapse = ", "), ") and "),
         "read it with qtp_read(path, type = \"", type, "\").")
}

# Converts the named text columns that are present to numbers, reading
# decimal commas in semicolon-separated files.
sheet_numbers <- function(d, columns, decimal_comma, ids = NULL) {
  for (col in intersect(columns, names(d))) {
    raw <- d[[col]]
    value <- suppressWarnings(as.numeric(if (decimal_comma) sub(",", ".", raw, fixed = TRUE) else raw))
    bad <- !is.na(raw) & !is.finite(value)
    first <- which(bad)[1L]
    if (any(bad)) stop(col, " has a non-numeric value '", raw[bad][1L], "' in ",
                       describe_rows(first, ids[first]), call. = FALSE)
    d[[col]] <- value
  }
  d
}

# Names offending rows for error messages: "data rows 2, 5", or with IDs
# "'R1' (data row 2), 'R3' (data rows 5, 6)". Shows at most `max` entries, each
# with at most `max` rows: R cuts an error message after 1000 characters.
describe_rows <- function(rows, ids = NULL, label = "data row", max = 5L) {
  more <- function(n) if (n > max) paste0(" and ", n - max, " more") else ""
  listed <- function(r) paste0(label, if (length(r) > 1L) "s", " ",
                               paste(utils::head(r, max), collapse = ", "), more(length(r)))
  if (is.null(ids)) return(listed(rows))
  ids <- as.character(ids)
  ids[is.na(ids)] <- "(blank)"
  groups <- split(rows, factor(ids, unique(ids)))
  shown <- utils::head(groups, max)
  text <- paste0("'", names(shown), "' (", vapply(shown, listed, character(1)), ")")
  paste0(paste(text, collapse = ", "), more(length(groups)))
}

# The issue for correlations outside [-1, 1] (NULL when there are none). The
# usual reasons are a percentage and a missing decimal point; only a
# correlation corrected for attenuation can be right. `metric` holds the
# metric of each value and `ids` what to call it; `label` = NULL leaves out
# the rows.
outside_r_issue <- function(values, metric, ids, what, label = "data row") {
  bad <- which(metric_kind(metric) %in% "r" & abs(values) > 1)
  if (!length(bad)) return(NULL)
  paste0(length(bad), " ", what, " with the metric r lie(s) outside [-1, 1], where only a correlation ",
         "corrected for attenuation can be; check for a percentage or a missing decimal point: ",
         name_values(bad, ids, values, label))
}

# The issue for years that are probably typing errors, such as 20115, 15 for
# 2015 or a date that a spreadsheet stored as a number (NULL when there are
# none). Short years count only beside years with four digits, so that a sheet
# may number its waves 1, 2, 3. `beside` holds other years of the sheet, for a
# column in which every year is short.
odd_year_issue <- function(year, ids, what, label = "data row", beside = NULL) {
  bad <- which(year > 2100 | year < 1000 & any(c(year, beside) >= 1000, na.rm = TRUE))
  if (!length(bad)) return(NULL)
  paste0(length(bad), " ", what, " value(s) are later than 2100 or have fewer than four digits; they decide ",
         "which rows come first, so check them: ",
         name_values(bad, ids, year, label))
}

# The metric of each row. A blank one is that of its relation, which has one
# metric only.
fill_metric <- function(metric, relation) {
  metric <- blank_to_na(metric)
  known <- which(!is.na(metric))
  ifelse(is.na(metric), metric[known][match(relation, relation[known])], metric)
}

# The issue for values without a metric in a relation whose other rows
# (`others`: metric, relation) state one. A blank is read as that metric, so a
# value on another scale would be scored without an error.
blank_metric_issue <- function(metric, relation, ids, what, others = data.frame(metric, relation)) {
  use <- fill_metric(c(others$metric, metric), c(others$relation, relation))[nrow(others) + seq_along(metric)]
  rows <- which(is.na(blank_to_na(metric)) & !is.na(use))
  if (!length(rows)) return(NULL)
  paste0(length(rows), " ", what, " state no metric, while the relation uses ", list_items(unique(use[rows])),
         "; they are read as being on that scale. Check this and fill in metric: ",
         list_items(paste0("'", unique(ids[rows]), "'")))
}

# Numbers as text, each with the digits it needs.
format_each <- function(x) vapply(x, format, "", digits = 4L)

# Two different numbers as text, with enough digits to tell them apart.
format_apart <- function(a, b) {
  for (digits in 4:15) if (format(a, digits = digits) != format(b, digits = digits)) break
  c(format(a, digits = digits), format(b, digits = digits))
}

name_values <- function(rows, ids, values, label) {
  text <- paste0(ids[rows], ": ", values[rows])
  if (is.null(label)) list_items(paste0("'", text, "'")) else describe_rows(rows, text, label)
}

# Stops when a column that every row needs has blank cells.
require_cells <- function(d, columns) {
  for (col in columns) {
    if (anyNA(d[[col]])) stop(col, " is required in every row (missing in ",
                              describe_rows(which(is.na(d[[col]]))), ")", call. = FALSE)
  }
}

check_effects_sheet <- function(d, decimal_comma) {
  for (col in c("delta", "delta_se")) if (!col %in% names(d)) d[[col]] <- NA_character_
  numeric <- c("year", "estimate", "se", "delta", "delta_se", "anchor_year")
  d <- sheet_numbers(d, numeric, decimal_comma, ids = d$source_id)
  for (col in c("source_id", "relation")) {
    if (anyNA(d[[col]])) stop(col, " is required in every row (missing in data row ",
                              which(is.na(d[[col]]))[1L], ")", call. = FALSE)
  }
  if (anyNA(d$year) || any(d$year != trunc(d$year))) {
    bad <- which(is.na(d$year) | d$year != trunc(d$year))
    stop("year must contain a whole year in every row: ", describe_rows(bad, d$source_id[bad]),
         call. = FALSE)
  }
  if (any(d$se <= 0, na.rm = TRUE) || any(d$delta_se < 0, na.rm = TRUE)) {
    bad_se <- which(d$se <= 0)
    bad_delta <- which(d$delta_se < 0)
    stop(paste(c(if (length(bad_se))
      paste0("se must be positive (leave the cell blank if the SE is unknown): ",
             describe_rows(bad_se, d$source_id[bad_se])),
      if (length(bad_delta))
        paste0("delta_se must be zero or positive (0 marks an exact commitment): ",
               describe_rows(bad_delta, d$source_id[bad_delta]))), collapse = "; "),
      call. = FALSE)
  }
  d
}

check_samples_sheet <- function(d, decimal_comma) {
  d <- sheet_numbers(d, c("year", "estimate", "se"), decimal_comma)
  require_cells(d, c("sample_id", "relation", "year"))
  bad <- which(grepl(";", d$sample_id, fixed = TRUE))
  if (length(bad)) stop("sample_id cannot contain ';', which separates review IDs in pooled_in: ",
                        describe_rows(bad, d$sample_id[bad]), call. = FALSE)
  bad <- which(d$year != trunc(d$year))
  if (length(bad)) stop("year must contain a whole year in every row: ",
                        describe_rows(bad, d$sample_id[bad]), call. = FALSE)
  bad <- which(d$se <= 0)
  if (length(bad)) stop("se must be positive (leave the cell blank if the SE is unknown): ",
                        describe_rows(bad, d$sample_id[bad]), call. = FALSE)
  d
}

check_reviews_sheet <- function(d, decimal_comma) {
  d <- sheet_numbers(d, c("year", "cutoff_year", "estimate", "se", "tau", "k"), decimal_comma)
  require_cells(d, c("review_id", "relation", "year"))
  fail <- function(bad, text) if (length(bad))
    stop(text, ": ", describe_rows(bad, d$review_id[bad]), call. = FALSE)
  fail(which(grepl(";", d$review_id, fixed = TRUE)),
       "review_id cannot contain ';', which separates review IDs in pooled_in")
  fail(which(d$year != trunc(d$year)), "year must contain a whole year in every row")
  if ("cutoff_year" %in% names(d))
    fail(which(d$cutoff_year != trunc(d$cutoff_year)), "cutoff_year must contain whole years")
  if ("se" %in% names(d))
    fail(which(d$se < 0), "se must be zero or positive (0 marks an exact theory value)")
  if ("tau" %in% names(d)) fail(which(d$tau < 0), "tau must be zero or positive")
  if ("k" %in% names(d))
    fail(which(d$k < 1 | d$k != trunc(d$k)),
         "k (the number of samples pooled) must be a positive whole number")
  if ("cutoff_year" %in% names(d))
    fail(which(d$cutoff_year > d$year),
         "cutoff_year (the last year searched) cannot be later than year (the publication year)")
  d
}

check_membership_sheet <- function(d) {
  if (!any(c("sample_id", "paper_id") %in% names(d)))
    stop("Missing column: sample_id or paper_id. See qtp_template(type = \"membership\") ",
         "for the expected layout.", call. = FALSE)
  require_cells(d, "review_id")
  has_sample <- if ("sample_id" %in% names(d)) !is.na(d$sample_id) else rep(FALSE, nrow(d))
  has_paper <- if ("paper_id" %in% names(d)) !is.na(d$paper_id) else rep(FALSE, nrow(d))
  bad <- which(!has_sample & !has_paper)
  if (length(bad)) stop("Each membership row needs a sample_id or a paper_id: ",
                        describe_rows(bad, d$review_id[bad]), call. = FALSE)
  bad <- which(has_sample & has_paper)
  if (length(bad)) stop("Each membership row names either one sample (sample_id) or every sample ",
                        "of one paper (paper_id), not both: ", describe_rows(bad, d$review_id[bad]),
                        call. = FALSE)
  d
}

#' The blank data templates
#'
#' Returns an empty template as a data frame, or writes it as a CSV file to
#' fill in with a spreadsheet program and read back with [qtp_read()]
#' (using the same `type`).
#'
#' * `"effects"` (default), for [qtp()]: one row per effect estimate.
#'   `source_id` (stable study or meta-analysis ID), `relation`, `year`,
#'   `estimate` and its sampling `se` on one common effect scale; `delta`
#'   and `delta_se` (the commitment and its uncertainty, for
#'   `commitment = "provided"`; enter `delta_se = 0` for an exact value,
#'   since a blank is an error for most commitments, see [qtp()]); `anchor_type`, `anchor_id` and `anchor_year`
#'   (where and when the commitment was fixed; see [qtp_founders()]);
#'   `theory_version` and `anchor_rationale` (documentation, and grouping in
#'   [qtp_aggregate()]); `primary_studies` (semicolon-separated
#'   primary-study IDs, for overlap checks); and `metric` (the effect-size
#'   metric).
#' * `"samples"`, for study-level review checkpoints ([qtp_samples()]): one
#'   row per effect estimate of a primary sample. `sample_id` (an
#'   independent sample or cohort; several reports of one cohort share the
#'   ID; no `;`), `paper_id` (the report, the cluster for standard errors;
#'   optional, but without it each sample counts as its own paper, so check
#'   the spelling of the column name), `relation`, `year` (of
#'   the sample's first report), `estimate` and `se` on one analysis scale
#'   per relation (Fisher z for correlations, see [qtp_fisher_z()]),
#'   `pooled_in` (`;`-separated IDs of the reviews that pooled this sample
#'   for this relation), `metric` and `notes`.
#' * `"reviews"`, for [qtp_reviews()]: one row per review and relation.
#'   `review_id`, `relation`, `year` (publication), `cutoff_year` (last year
#'   searched; see the field guide in [qtp_reviews()]), `estimate`,
#'   `se` and `tau` (the published pooled estimate, its SE and the
#'   between-sample SD, on the samples' scale; see [qtp_se_from_ci()]), `k`
#'   (samples pooled), `model` (`random`, `fixed` or `other`), `kind`
#'   (`review` or `theory`), `corrected` (TRUE for artifact-corrected
#'   estimates), `metric` and `label`.
#' * `"membership"` (optional alternative to `pooled_in`): one row per
#'   review and pooled sample. `review_id` and either `sample_id` or
#'   `paper_id` (every sample of that paper), `relation` (blank: every
#'   relation of the review) and `notes`.
#'
#' Further columns are kept. For the effects and samples sheets, [qtp_check()]
#' reads `effect_type`, `delta_effect_type` (effects only), the CI bounds
#' `ci_lower` and `ci_upper`, and a sample size `n`, `N` or `N_effective` when
#' the sheet has them.
#'
#' A filled-in, hypothetical example of the samples and reviews sheets is
#' bundled as `checkpoint-example-samples.csv` and
#' `checkpoint-example-reviews.csv`.
#'
#' @param path Optional file path. When given, the template is written there.
#' @param overwrite Whether an existing file may be replaced.
#' @param type The layout: `"effects"`, `"samples"`, `"reviews"` or
#'   `"membership"`.
#' @return The template data frame, or `path` invisibly when writing.
#' @family data
#' @examples
#' names(qtp_template())
#' names(qtp_template(type = "reviews"))
#' @export
qtp_template <- function(path = NULL, overwrite = FALSE,
                         type = c("effects", "samples", "reviews", "membership")) {
  if (is.character(path) && length(path) == 1L && path %in% eval(formals()$type))
    stop("path is '", path, "', a type of sheet: use type = \"", path, "\"", call. = FALSE)
  type <- match.arg(type)
  name <- c(effects = "qtp-template.csv", samples = "qtp-samples-template.csv",
            reviews = "qtp-reviews-template.csv",
            membership = "qtp-membership-template.csv")[[type]]
  file <- system.file("extdata", name, package = "qtpR", mustWork = TRUE)
  if (is.null(path)) return(utils::read.csv(file, colClasses = "character", check.names = FALSE))
  check_path(path)
  if (file.exists(path) && !overwrite) stop(path, " exists; use overwrite = TRUE", call. = FALSE)
  if (!file.copy(file, path, overwrite = overwrite)) stop("Could not write ", path, call. = FALSE)
  invisible(path)
}

#' Plot yearly totals
#'
#' Bar chart of the yearly totals of [qtp_trajectory()] or [qtp_periods()].
#' The axis names the score of a trajectory. A cross marks a year with rows
#' but no usable score. A selection of columns without `year`, `total` and
#' `scored` is drawn as any data frame. For the accumulated scores of a fit,
#' see [plot.qtp_fit()].
#'
#' @param x Output of [qtp_trajectory()] or [qtp_periods()].
#' @param ... Used only for a selection of columns (see above).
#' @return A ggplot object.
#' @family trajectories
#' @examplesIf requireNamespace("ggplot2", quietly = TRUE)
#' set.seed(1)
#' fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#' plot(qtp_trajectory(fit))
#' plot(qtp_periods(c(2020, 2021, 2021, 2022), c(1, 2, NA, -.5)))
#' @export
plot.qtp_trajectory <- function(x, ...) {
  if (!is_yearly_totals(x)) return(NextMethod())
  if (!requireNamespace("ggplot2", quietly = TRUE))
    stop("Install ggplot2 to plot yearly totals", call. = FALSE)
  plot_totals(x)
}

#' @rdname plot.qtp_trajectory
#' @export
plot.qtp_periods <- plot.qtp_trajectory

is_yearly_totals <- function(x) all(c("year", "total", "scored") %in% names(x))

plot_totals <- function(periods) {
  score <- attr(periods, "score")
  counted <- if ("included" %in% names(periods)) periods$included else periods$rows
  known <- periods[!is.na(periods$total), , drop = FALSE]
  unknown <- periods[is.na(periods$total) & counted > 0, , drop = FALSE]
  ggplot2::ggplot() +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_col(data = known, ggplot2::aes(x = .data$year, y = .data$total),
                      fill = "#246777", width = 0.8) +
    ggplot2::geom_point(data = unknown, ggplot2::aes(x = .data$year, y = 0),
                        shape = 4, size = 3, colour = "#913E24") +
    ggplot2::labs(x = "Publication year",
                  y = paste("Sum of", if (is.null(score)) "scores" else score_label(score)),
                  caption = "Cross: year with rows but no usable score. Blank years have no scored rows.") +
    ggplot2::theme_minimal(base_size = 12)
}

utils::globalVariables(".data")
