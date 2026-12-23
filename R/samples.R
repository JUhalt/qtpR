#' Prepare study-level samples for review checkpoints
#'
#' Turns a samples sheet (one row per effect estimate of a primary sample;
#' see `qtp_template(type = "samples")`) into one row per sample and
#' relation, the unit on which [qtp_reviews()] scores reviews as forecasts.
#' [qtp_reviews()] calls it; use it directly to check the samples table.
#'
#' A sample is an independent sample or cohort. Rows with the same
#' `relation` and `sample_id` are several effects from one sample (several
#' measures or time points). They must agree on `year`, paper and each
#' moderator, and are averaged into one composite. With \eqn{m} usable
#' effects \eqn{y_i} and sampling SEs \eqn{s_i}, the composite estimate is
#' their mean and its sampling variance is
#' \deqn{\left(\sum_i s_i^2 + \rho \sum_{i \ne l} s_i s_l\right) / m^2,}
#' where \eqn{\rho} is `effect_cor`, the assumed correlation between the
#' sampling errors of effects from one sample (Borenstein et al., 2009,
#' ch. 24). Effects with a missing estimate or SE are left out of the
#' composite. A sample with no usable effect is kept with `usable = FALSE`:
#' it is listed, but never scored or pooled. `pooled_in` becomes the union of
#' the review IDs listed on the sample's rows.
#'
#' Problems that do not stop the preparation (composites were averaged;
#' `pooled_in` differs across the rows of a sample; a blank paper cell links
#' a sample to the paper of others) are stored in
#' `attr(x, "issues")` and raised as one warning. Errors name the samples
#' and their rows in `data`; for a file read with [qtp_read()], these are
#' the data rows below the header, not counting empty rows.
#'
#' @param data A data frame with one row per effect estimate.
#' @param relation,year,effect,se,sample,paper,pooled_in Names of the
#'   columns holding the relation, the publication year of the sample's
#'   first report, the effect estimate and its sampling SE (on one analysis
#'   scale per relation, for example Fisher z; see [qtp_fisher_z()]), the
#'   sample ID (no `;`), the paper ID and the `;`-separated IDs of the
#'   reviews that pooled the sample for that relation. Give them as
#'   strings, as variables holding strings, or as bare names, as in
#'   [qtp()]. `paper` and `pooled_in` are optional: when no column has
#'   their default name, each sample is its own paper and no review
#'   membership is recorded. A blank paper cell also makes the sample its
#'   own paper: its `sample_id` is used as `paper_id`. If other samples give
#'   that ID as their paper (possible when samples and papers are both
#'   numbered from 1), they all count as one paper, and an issue names them.
#' @param moderators Optional character vector naming further columns to
#'   keep, for example a method or measure used to split results. Each must
#'   be constant within a sample and relation.
#' @param effect_cor Correlation between the sampling errors of several
#'   effects from one sample, between 0 and 1. The default .8 is a common
#'   convention (as in robust variance estimation) and an assumption; it
#'   matters only for samples with several effects.
#' @return A data frame of class `qtp_samples` with one row per sample and
#'   relation, sorted by relation, year and sample_id, and columns
#'   `relation`, `sample_id`, `paper_id`, `year`, `estimate` and `se` (the
#'   composite when `effects > 1`; `NA` when no effect is usable), `effects`
#'   (the number of usable effects averaged), `sheet_rows` (the rows of
#'   `data` the sample came from, `;`-separated), `pooled_in` (`;`-separated
#'   review IDs, `""` if none), `usable` (estimate and SE present), `metric`
#'   (when `data` has a `metric` column) and the moderator columns. An
#'   optional column `se_metric` of `data` names the scale of the SE; the
#'   function stops when it differs from `metric`.
#'   Attributes: `effect_cor`; `composites`, the number of samples with
#'   `effects > 1`; `has_pooled_in`, whether `data` had a pooled_in column;
#'   and `issues`, a character vector.
#' @references Borenstein, M., Hedges, L. V., Higgins, J. P. T., &
#'   Rothstein, H. R. (2009). *Introduction to meta-analysis*. Wiley.
#'   \doi{10.1002/9780470743386}
#' @family checkpoints
#' @examples
#' path <- system.file("extdata", "checkpoint-example-samples.csv", package = "qtpR")
#' samples <- qtp_samples(qtp_read(path, type = "samples"))
#' samples[c("sample_id", "paper_id", "year", "estimate", "se", "pooled_in")]
#'
#' # Two measures from one sample become one composite
#' d <- data.frame(sample_id = c("a", "a", "b"), relation = "x_y",
#'                 year = c(2001, 2001, 2003), estimate = c(.20, .30, .25),
#'                 se = c(.05, .07, .06))
#' x <- suppressWarnings(qtp_samples(d))
#' x[c("sample_id", "estimate", "se", "effects", "sheet_rows")]
#' attr(x, "issues")
#' @export
qtp_samples <- function(data, relation = "relation", year = "year", effect = "estimate",
                        se = "se", sample = "sample_id", paper = "paper_id",
                        pooled_in = "pooled_in", moderators = NULL, effect_cor = 0.8) {
  if (!is.data.frame(data)) stop("data must be a data frame", call. = FALSE)
  env <- parent.frame()
  columns <- list(relation = substitute(relation), year = substitute(year),
                  effect = substitute(effect), se = substitute(se), sample = substitute(sample),
                  paper = substitute(paper), pooled_in = substitute(pooled_in))
  columns <- Map(function(expr, label) column_arg(expr, env, data, label, "qtp_samples()"),
                 columns, names(columns))
  out <- build_samples(data, unlist(columns), moderators, effect_cor)
  issues <- attr(out, "issues")
  if (length(issues))
    warning("qtp_samples() found ", length(issues), " issue(s) to review:\n",
            paste0("* ", issues, collapse = "\n"), call. = FALSE)
  out
}

sample_defaults <- c(relation = "relation", year = "year", effect = "estimate", se = "se",
                     sample = "sample_id", paper = "paper_id", pooled_in = "pooled_in")

sample_table_columns <- c("relation", "sample_id", "paper_id", "year", "estimate", "se",
                          "effects", "sheet_rows", "pooled_in", "usable", "metric")

# Builds the qtp_samples table without warning. `columns` is a named
# character vector of resolved column names (names as in sample_defaults;
# absent entries take their defaults). Issues are returned in
# attr(, "issues") for the caller to report. attr(, "judged") holds the
# estimates of the samples whose metric is r, named by relation and sample:
# qtp_reviews() does not judge them again unless they were changed.
build_samples <- function(data, columns = sample_defaults, moderators = NULL, effect_cor = 0.8) {
  if (!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data)))
    stop("Supply a nonempty data frame of samples with unique column names", call. = FALSE)
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  if (!is.numeric(effect_cor) || length(effect_cor) != 1L || !is.finite(effect_cor) ||
      effect_cor < 0 || effect_cor > 1)
    stop("effect_cor must be a single number between 0 and 1", call. = FALSE)
  columns <- c(columns, sample_defaults[setdiff(names(sample_defaults), names(columns))])
  columns <- columns[names(sample_defaults)]
  if (anyNA(columns) || !is.character(columns))
    stop("Specify one column name for each field", call. = FALSE)
  optional <- names(columns) %in% c("paper", "pooled_in") & columns == sample_defaults
  absent <- !columns %in% names(data) & !optional
  if (any(absent))
    stop("Column(s) not found: ", paste0(names(columns)[absent], " (looked for '", columns[absent],
                                         "')", collapse = ", "),
         ". See qtp_template(type = \"samples\") for the expected layout.", call. = FALSE)
  if (!is.null(moderators)) {
    if (!is.character(moderators) || anyNA(moderators) || anyDuplicated(moderators))
      stop("moderators must be a character vector of distinct column names", call. = FALSE)
    absent <- setdiff(moderators, names(data))
    if (length(absent))
      stop("Moderator column(s) not found: ", paste0("'", absent, "'", collapse = ", "),
           call. = FALSE)
    clash <- intersect(moderators, sample_table_columns)
    if (length(clash))
      stop("Moderator columns cannot share a name with a column of the samples table (",
           paste(clash, collapse = ", "), "); rename them in data", call. = FALSE)
  }
  field <- function(key, label) {
    if (columns[[key]] == label) label else paste0(label, " (column '", columns[[key]], "')")
  }
  n <- nrow(data)
  rel <- blank_to_na(data[[columns[["relation"]]]])
  sid <- blank_to_na(data[[columns[["sample"]]]])
  for (key in c("relation", "sample")) {
    x <- if (key == "relation") rel else sid
    if (anyNA(x))
      stop(field(key, if (key == "sample") "sample_id" else key), " is missing in ",
           describe_rows(which(is.na(x)), label = "row"), call. = FALSE)
  }
  semicolon <- grepl(";", sid, fixed = TRUE)
  if (any(semicolon))
    stop("sample_id cannot contain ';', which separates review IDs in pooled_in: ",
         describe_rows(which(semicolon), sid[semicolon], "row"), call. = FALSE)
  yr <- as_numeric_column(data[[columns[["year"]]]], field("year", "year"))
  est <- as_numeric_column(data[[columns[["effect"]]]], field("effect", "estimate"))
  se <- as_numeric_column(data[[columns[["se"]]]], field("se", "se"))
  bad <- which(is.na(yr) | yr != trunc(yr))
  if (length(bad))
    stop("year must contain a whole year (of the sample's first report) in every row: ",
         describe_rows(bad, sid[bad], "row"), call. = FALSE)
  bad <- which(se <= 0)
  if (length(bad))
    stop("se must be positive (leave the cell blank if the SE is unknown): ",
         describe_rows(bad, sid[bad], "row"), call. = FALSE)
  paper <- if (columns[["paper"]] %in% names(data)) blank_to_na(data[[columns[["paper"]]]]) else
    rep(NA_character_, n)
  has_pooled_in <- columns[["pooled_in"]] %in% names(data)
  metric <- if ("metric" %in% names(data)) blank_to_na(data$metric) else NULL
  if (!is.null(metric)) check_sample_metrics(metric, rel)
  if ("se_metric" %in% names(data))
    check_metrics(data.frame(relation = rel, metric = metric %||% rep(NA_character_, n),
                             se_metric = blank_to_na(data$se_metric), stringsAsFactors = FALSE),
                  label = "samples row")

  # Order the effect rows by sample and then by value, so that composites do
  # not depend on the order of the rows. Along `o`, `g` numbers the samples
  # in (relation, sample_id) order.
  o <- order(rel, sid, est, se, seq_len(n), method = "radix")
  key <- paste(rel, sid, sep = "\r")[o]
  g <- match(key, unique(key))
  samples <- max(g)
  first <- o[!duplicated(g)]
  check_constant(yr, o, g, rel, sid, "years",
                 "Give every row of a sample the year of the sample's first report.")
  check_constant(paper, o, g, rel, sid, "papers",
                 "A sample belongs to one paper: give every row of a sample the same paper_id.")
  for (m in moderators)
    check_constant(data[[m]], o, g, rel, sid, paste0("values of moderator '", m, "'"),
                   "Give independent subsamples distinct sample_ids or harmonize the values.")

  # Composites: the mean of the usable effects, with sampling variance
  # (sum s^2 + effect_cor * ((sum s)^2 - sum s^2)) / m^2.
  usable <- !is.na(est[o]) & !is.na(se[o])
  effects <- tabulate(g[usable], samples)
  sums <- matrix(0, samples, 3L)
  if (any(usable)) {
    s <- se[o][usable]
    total <- rowsum(cbind(est[o][usable], s, s^2), g[usable])
    sums[as.integer(rownames(total)), ] <- total
  }
  estimate <- ifelse(effects > 0L, sums[, 1L] / effects, NA_real_)
  se_out <- ifelse(effects > 0L, sqrt((sums[, 3L] + effect_cor * (sums[, 2L]^2 - sums[, 3L])) /
                                        effects^2), NA_real_)
  single <- which(usable)[!duplicated(g[usable])]
  single <- single[effects[g[single]] == 1L]
  estimate[g[single]] <- est[o][single]
  se_out[g[single]] <- se[o][single]

  # pooled_in: the review IDs of every row, then their union per sample.
  ids <- if (has_pooled_in) blank_to_na(data[[columns[["pooled_in"]]]]) else rep(NA_character_, n)
  parts <- strsplit(ifelse(is.na(ids), "", ids), ";", fixed = TRUE)
  ids <- trimws(unlist(parts))
  row <- rep(seq_len(n), lengths(parts))[nzchar(ids)]
  ids <- ids[nzchar(ids)]
  sample_of_row <- integer(n)
  sample_of_row[o] <- g
  row_sets <- join_ids(ids, row, n)
  differs <- tabulate(g[!duplicated(paste(g, row_sets[o], sep = "\r"))], samples) > 1L
  pooled_union <- join_ids(ids, sample_of_row[row], samples)
  rows <- split(o, g)
  out <- data.frame(relation = rel[first], sample_id = sid[first],
                    paper_id = ifelse(is.na(paper[first]), sid[first], paper[first]),
                    year = yr[first], estimate = estimate, se = se_out, effects = effects,
                    sheet_rows = vapply(rows, function(i) paste(sort(i), collapse = ";"),
                                        character(1), USE.NAMES = FALSE),
                    pooled_in = pooled_union, usable = effects > 0L, stringsAsFactors = FALSE)
  if (!is.null(metric)) {
    known <- which(!is.na(metric[o]))
    out$metric <- NA_character_
    out$metric[rev(g[known])] <- rev(metric[o][known])
  }
  for (m in moderators) out[[m]] <- data[[m]][first]

  composite <- out$effects > 1L
  # A row pasted twice counts as two effects of the sample
  copied <- list()
  if (any(composite)) {
    effect_rows <- data[o, , drop = FALSE][usable, , drop = FALSE]
    # Rows with one code are the same in every column
    code <- do.call(paste, lapply(unname(as.list(effect_rows)), function(x) match(x, x)))
    same <- duplicated(code) | duplicated(code, fromLast = TRUE)
    copied <- lapply(split(which(same), g[usable][same]), function(i) split(o[usable][i], code[i]))
  }
  issues <- c(
    if (!is.null(metric)) outside_r_issue(est, fill_metric(metric, rel), sid, "estimate(s)", label = "row"),
    odd_year_issue(yr, sid, "year", label = "row"),
    if (any(composite))
      paste0(sum(composite), " sample(s) report several effects for one relation; they were ",
             "averaged into composites assuming effect_cor = ", format(effect_cor), ": ",
             list_items(paste0("'", out$sample_id[composite], "' (",
                               out$relation[composite], ")"))),
    if (length(copied)) {
      of <- as.integer(names(copied))
      paste0(length(copied), " of these sample(s) have rows that are the same in every column; if a row was ",
             "entered twice, delete the copy, because it makes the SE too small: ",
             list_items(paste0("'", out$sample_id[of], "' (", out$relation[of], "; ", vapply(copied, function(sets) {
                                 sets <- sets[order(vapply(sets, min, 0))]
                                 paste("rows", vapply(sets, function(i) paste(sort(i), collapse = ", "), ""), collapse = "; ")
                               }, ""), ")")))
    },
    if (any(differs))
      paste0("pooled_in differs across the effect rows of ", sum(differs), " sample(s), so the ",
             "union of the listed reviews was used: ",
             list_items(paste0("'", out$sample_id[differs], "' (", out$relation[differs],
                               "; rows ", gsub(";", ", ", out$sheet_rows[differs], fixed = TRUE),
                               ")"))),
    blank_paper_issue(out$relation, out$sample_id, paper[first]))
  judged <- if (!is.null(metric)) metric_kind(fill_metric(out$metric, out$relation)) %in% "r" else logical(nrow(out))
  judged <- stats::setNames(out$estimate, paste(out$relation, out$sample_id, sep = "\r"))[judged]
  o <- order(out$relation, out$year, out$sample_id, method = "radix")
  out <- out[o, , drop = FALSE]
  rownames(out) <- NULL
  structure(out, class = c("qtp_samples", "data.frame"), effect_cor = effect_cor,
            composites = sum(composite), has_pooled_in = has_pooled_in,
            issues = as.character(issues), judged = judged)
}

# The issue for samples with a blank paper cell (NA in `paper_id`) whose
# sample_id is the paper_id given for other samples: used as their paper_id,
# it links them to that paper. That is right for labels such as author and
# year, and wrong when samples and papers are both numbered from 1.
blank_paper_issue <- function(relation, sample_id, paper_id) {
  given <- which(paper_id != sample_id)
  linked <- which(is.na(paper_id) & sample_id %in% paper_id[given])
  if (!length(linked)) return(NULL)
  others <- vapply(sample_id[linked], function(id)
    list_items(paste0("'", unique(sample_id[given][paper_id[given] == id]), "'"), 3L), character(1))
  paste0(length(linked), " sample(s) have a blank paper cell and a sample_id that is the paper_id ",
         "of other samples, so they count as one paper with them; if they are separate papers, ",
         "fill in the paper_id of: ",
         list_items(paste0("'", sample_id[linked], "' (", relation[linked], "; same paper as ",
                           others, ")")))
}

# Joins the distinct IDs of each of `n` groups, sorted and ";"-separated
# ("" for a group without IDs). `group` gives the group (1 to n) of each ID.
join_ids <- function(ids, group, n) {
  out <- rep("", n)
  if (!length(ids)) return(out)
  o <- order(group, ids, method = "radix")
  ids <- ids[o]
  group <- group[o]
  keep <- !duplicated(paste(group, ids, sep = "\r"))
  joined <- split(ids[keep], group[keep])
  out[as.integer(names(joined))] <- vapply(joined, paste, character(1), collapse = ";")
  out
}

# Comma-separated list of at most `max` items, then "and N more".
list_items <- function(x, max = 5L) {
  paste0(paste(utils::head(x, max), collapse = ", "),
         if (length(x) > max) paste0(" and ", length(x) - max, " more") else "")
}

# Stops when a value differs within a sample, naming the samples and their
# rows. `o` orders the rows by sample and `g` numbers the samples along `o`.
check_constant <- function(x, o, g, rel, sid, what, advice) {
  codes <- match(x[o], unique(x[o]))
  bad <- which(tabulate(g[!duplicated(paste(g, codes))], max(g)) > 1L)
  if (!length(bad)) return(invisible())
  text <- vapply(utils::head(bad, 5L), function(k) {
    i <- sort(o[g == k])
    values <- unique(x[i])
    values <- ifelse(is.na(values), "(blank)", as.character(values))
    paste0("Sample '", sid[i[1L]], "' (relation ", rel[i[1L]], "; rows ", paste(i, collapse = ", "),
           ") has different ", what, ": ", paste(values, collapse = ", "))
  }, character(1))
  stop(paste(text, collapse = "\n"),
       if (length(bad) > 5L) paste0("\n... and ", length(bad) - 5L, " more sample(s)"),
       "\n", advice, call. = FALSE)
}

# Stops when the samples of one relation use different effect metrics.
check_sample_metrics <- function(metric, rel) {
  for (r in unique(rel)) {
    rows <- which(rel == r & !is.na(metric))
    if (length(unique(metric[rows])) < 2L) next
    alike <- same_metric_advice(metric[rows])
    stop("Relation '", r, "' mixes effect metrics: ", describe_rows(rows, metric[rows], "row"),
         if (nzchar(alike)) alike else
           ". Put every sample of a relation on one analysis scale (for correlations, Fisher z; see qtp_fisher_z())",
         ".", call. = FALSE)
  }
}
