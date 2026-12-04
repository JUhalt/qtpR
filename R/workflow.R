# Read the scoring fields consistently even when a column contains only NA.
qtp_read <- function(path) {
  required <- c("source_id", "relation", "year", "estimate", "se", "delta", "delta_se")
  d <- utils::read.csv(path, colClasses = "character", check.names = FALSE,
                       na.strings = c("", "NA"), fileEncoding = "UTF-8-BOM")
  missing <- setdiff(required, names(d))
  if (length(missing)) stop("Missing columns: ", paste(missing, collapse = ", "))
  if (anyDuplicated(names(d))) stop("Column names must be unique")
  for (col in c("year", "estimate", "se", "delta", "delta_se")) {
    x <- suppressWarnings(as.numeric(d[[col]]))
    bad <- !is.na(d[[col]]) & !is.finite(x)
    if (any(bad)) stop(col, " has an invalid value at data row ", which(bad)[1L])
    d[[col]] <- x
  }
  for (col in c("source_id", "relation")) {
    if (anyNA(d[[col]]) || any(!nzchar(trimws(d[[col]])))) stop(col, " is required for every row")
  }
  if (anyNA(d$year) || any(d$year != trunc(d$year))) stop("year must contain whole years")
  if (any(d$se <= 0, na.rm = TRUE) || any(d$delta_se < 0, na.rm = TRUE))
    stop("se must be positive and delta_se nonnegative")
  d
}

qtp_plot <- function(periods) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Install ggplot2 to use qtp_plot()")
  if (!all(c("year", "total", "scored") %in% names(periods))) stop("Supply qtp_periods() output")
  known <- periods[!is.na(periods$total), , drop = FALSE]
  unknown <- periods[is.na(periods$total), , drop = FALSE]
  ggplot2::ggplot() +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_col(data = known, ggplot2::aes(x = .data$year, y = .data$total),
                      fill = "#246777", width = 0.8) +
    ggplot2::geom_point(data = unknown, ggplot2::aes(x = .data$year, y = 0),
                        shape = 4, size = 3, colour = "#913E24") +
    ggplot2::labs(x = "Publication year", y = "Sum of supplied scores",
                  caption = "Cross: year with no scorable rows. Blank years have no recorded rows.") +
    ggplot2::theme_minimal(base_size = 12)
}

qtp_table <- function(periods, digits = 3, ...) {
  if (!requireNamespace("knitr", quietly = TRUE)) stop("Install knitr to use qtp_table()")
  columns <- c("year", "rows", "scored", "total", "mean_score", "cumulative")
  if (!all(columns %in% names(periods))) stop("Supply qtp_periods() output")
  knitr::kable(periods[columns], digits = digits, col.names = c("Year", "Rows", "Scored",
               "Total", "Mean per scored row", "Cumulative"), ...)
}

utils::globalVariables(".data")
