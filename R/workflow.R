#' Read an effect-level CSV file
#'
#' Reads a spreadsheet saved as CSV (see [qtp_template()]) and checks the
#' scoring columns. Files saved by Excel in its default Windows encoding are
#' detected and converted, so accented author names do not truncate the
#' data. Semicolon-separated files with decimal commas (common in European
#' locales) and tab-separated files are also recognized. Blank or
#' whitespace-only cells are read as missing. A column without a header
#' (for example, from a trailing separator) is dropped when empty and
#' otherwise kept as `unnamed_<position>`.
#'
#' Required columns: `source_id`, `relation`, `year`, `estimate`, `se`.
#' Optional columns used by [qtp()]: `delta`, `delta_se`, `anchor_type`,
#' `anchor_id`, `anchor_year`, `theory_version`, `primary_studies`, `metric`,
#' `se_metric`, `original_metric` and `se_checked`. Other columns are kept
#' as text.
#'
#' @param path Path to the CSV file.
#' @param encoding `"auto"` (default) reads UTF-8 and falls back to
#'   Windows-1252 when the file is not valid UTF-8. Otherwise the encoding to
#'   assume.
#' @return A data frame with numeric `year`, `estimate`, `se`, `delta`,
#'   `delta_se` (and `anchor_year` when present).
#' @family data
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' str(tpb[1:5])
#' @export
qtp_read <- function(path, encoding = c("auto", "UTF-8", "windows-1252", "latin1")) {
  encoding <- match.arg(encoding)
  if (!is.character(path) || length(path) != 1L || !file.exists(path))
    stop("File not found: ", path, call. = FALSE)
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
  required <- c("source_id", "relation", "year", "estimate", "se")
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
    # Unlabelled columns (often from a trailing separator) are dropped when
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
  if (length(missing)) stop("Missing column(s): ", paste(missing, collapse = ", "),
                            ". See qtp_template() for the expected layout.", call. = FALSE)
  empty <- rowSums(!is.na(d)) == 0L
  d <- d[!empty, , drop = FALSE]
  for (col in c("delta", "delta_se")) if (!col %in% names(d)) d[[col]] <- NA_character_
  for (col in intersect(c("year", "estimate", "se", "delta", "delta_se", "anchor_year"), names(d))) {
    raw <- d[[col]]
    value <- suppressWarnings(as.numeric(if (sep == ";") sub(",", ".", raw, fixed = TRUE) else raw))
    bad <- !is.na(raw) & !is.finite(value)
    if (any(bad)) stop(col, " has a non-numeric value '", raw[bad][1L], "' in data row ",
                       which(bad)[1L], call. = FALSE)
    d[[col]] <- value
  }
  for (col in c("source_id", "relation")) {
    if (anyNA(d[[col]])) stop(col, " is required in every row (missing in data row ",
                              which(is.na(d[[col]]))[1L], ")", call. = FALSE)
  }
  if (anyNA(d$year) || any(d$year != trunc(d$year)))
    stop("year must contain a whole year in every row", call. = FALSE)
  if (any(d$se <= 0, na.rm = TRUE) || any(d$delta_se < 0, na.rm = TRUE))
    stop("se must be positive and delta_se nonnegative", call. = FALSE)
  rownames(d) <- NULL
  d
}

#' The blank data template
#'
#' Returns the empty template as a data frame, or writes it as a CSV file to
#' fill in with a spreadsheet program. One row per effect estimate:
#' `source_id` (stable study or meta-analysis ID), `relation`, `year`,
#' `estimate` and its sampling `se` on one common effect scale; `delta` and
#' `delta_se` (the commitment and its uncertainty, for
#' `founder = "provided"`); `anchor_type`, `anchor_id` and `anchor_year`
#' (where and when the commitment was fixed; see [qtp_founders()]);
#' `theory_version` and `anchor_rationale` (documentation, and grouping in
#' [qtp_aggregate()]); `primary_studies` (semicolon-separated primary-study
#' IDs, for overlap checks); and `metric` (the effect-size metric).
#'
#' @param path Optional file path. When given, the template is written there.
#' @param overwrite Whether an existing file may be replaced.
#' @return The template data frame, or `path` invisibly when writing.
#' @family data
#' @examples
#' names(qtp_template())
#' @export
qtp_template <- function(path = NULL, overwrite = FALSE) {
  file <- system.file("extdata", "qtp-template.csv", package = "qtpR", mustWork = TRUE)
  if (is.null(path)) return(utils::read.csv(file, colClasses = "character", check.names = FALSE))
  if (file.exists(path) && !overwrite) stop(path, " exists; use overwrite = TRUE", call. = FALSE)
  if (!file.copy(file, path, overwrite = overwrite)) stop("Could not write ", path, call. = FALSE)
  invisible(path)
}

#' Plot period totals
#'
#' Bar chart of yearly totals from [qtp_periods()] or [qtp_trajectory()].
#' A cross marks a year with rows but no usable score.
#'
#' @param periods Output of [qtp_periods()] or [qtp_trajectory()].
#' @return A ggplot object.
#' @family trajectories
#' @export
qtp_plot <- function(periods) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Install ggplot2 to use qtp_plot()", call. = FALSE)
  if (!all(c("year", "total", "scored") %in% names(periods)))
    stop("Supply qtp_periods() or qtp_trajectory() output", call. = FALSE)
  counted <- if ("included" %in% names(periods)) periods$included else periods$rows
  known <- periods[!is.na(periods$total), , drop = FALSE]
  unknown <- periods[is.na(periods$total) & counted > 0, , drop = FALSE]
  ggplot2::ggplot() +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_col(data = known, ggplot2::aes(x = .data$year, y = .data$total),
                      fill = "#246777", width = 0.8) +
    ggplot2::geom_point(data = unknown, ggplot2::aes(x = .data$year, y = 0),
                        shape = 4, size = 3, colour = "#913E24") +
    ggplot2::labs(x = "Publication year", y = "Sum of scores",
                  caption = "Cross: year with rows but no usable score. Blank years have no scored rows.") +
    ggplot2::theme_minimal(base_size = 12)
}

#' Table of period totals
#'
#' Formats [qtp_periods()] or [qtp_trajectory()] output with knitr.
#'
#' @param periods Output of [qtp_periods()] or [qtp_trajectory()].
#' @param digits Decimal places.
#' @param ... Passed to [knitr::kable()].
#' @return A `knitr_kable` table.
#' @family trajectories
#' @export
qtp_table <- function(periods, digits = 3, ...) {
  if (!requireNamespace("knitr", quietly = TRUE)) stop("Install knitr to use qtp_table()", call. = FALSE)
  columns <- c("year", "rows", "scored", "total", "mean_score", "cumulative")
  if (!all(columns %in% names(periods))) stop("Supply qtp_periods() or qtp_trajectory() output", call. = FALSE)
  knitr::kable(periods[columns], digits = digits, col.names = c("Year", "Rows", "Scored",
               "Total", "Mean per scored row", "Cumulative"), ...)
}

utils::globalVariables(".data")
