# Resolve a column argument given as a string, a bare column name, or a
# variable holding a string.
column_arg <- function(expr, env, data, label) {
  if (is.character(expr) && length(expr) == 1L && !is.na(expr)) return(expr)
  if (is.symbol(expr)) {
    name <- as.character(expr)
    if (name %in% names(data)) return(name)
    value <- tryCatch(eval(expr, env), error = function(e) NULL)
    if (is.character(value) && length(value) == 1L && !is.na(value)) return(value)
    stop("Column '", name, "' (", label, ") not found in data", call. = FALSE)
  }
  stop("Give ", label, " as a column name", call. = FALSE)
}

blank_to_na <- function(x) {
  x <- trimws(as.character(x))
  x[!is.na(x) & !nzchar(x)] <- NA_character_
  x
}

as_numeric_column <- function(x, label) {
  if (is.factor(x)) x <- as.character(x)
  if (is.logical(x) && all(is.na(x))) return(as.numeric(x))
  if (is.character(x)) {
    value <- suppressWarnings(as.numeric(blank_to_na(x)))
    bad <- !is.na(blank_to_na(x)) & is.na(value)
    if (any(bad)) stop(label, " has a non-numeric value at row ", which(bad)[1L], call. = FALSE)
    x <- value
  }
  if (!is.numeric(x) || any(is.infinite(x))) stop(label, " must be numeric", call. = FALSE)
  as.numeric(x)
}

#' Standardize an effect-level data frame
#'
#' Maps the columns of `data` to the names used throughout qtpR and checks
#' their types. Called by [qtp()]; use it directly to inspect what will be
#' scored.
#'
#' @param data A data frame (or tibble) with one row per effect estimate.
#' @param relation,year,effect,se,source Names of the columns holding the
#'   relation tested, the publication year, the effect estimate, its
#'   sampling standard error, and the source (study or meta-analysis) ID.
#' @param delta,delta_se Names of optional columns holding supplied
#'   commitments and their uncertainty.
#' @return `data` with standardized columns `relation`, `year`, `estimate`,
#'   `se`, `source_id` and, when present, `delta` and `delta_se`.
#' @family program
#' @examples
#' d <- data.frame(study = c("A", "B"), rel = "x_to_y", yr = 2001:2002,
#'                 r = c(.3, .25), r_se = .05)
#' qtp_prepare(d, relation = "rel", year = "yr", effect = "r", se = "r_se",
#'             source = "study")
#' @export
qtp_prepare <- function(data, relation = "relation", year = "year", effect = "estimate",
                        se = "se", source = "source_id", delta = "delta",
                        delta_se = "delta_se") {
  if (!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data)))
    stop("Supply a nonempty data frame with unique column names", call. = FALSE)
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  fields <- c(relation = relation, year = year, estimate = effect, se = se, source_id = source)
  if (anyNA(fields) || !all(vapply(fields, is.character, logical(1))))
    stop("Specify one column name for each field", call. = FALSE)
  absent <- fields[!fields %in% names(data)]
  if (length(absent))
    stop("Column(s) not found: ", paste0(names(absent), " (looked for '", absent, "')",
                                         collapse = ", "), call. = FALSE)
  optional <- c(delta = delta, delta_se = delta_se)
  defaults <- c(delta = "delta", delta_se = "delta_se")
  missing_optional <- !optional %in% names(data) & optional != defaults
  if (any(missing_optional))
    stop("Column(s) not found: ", paste0(names(optional)[missing_optional], " (looked for '",
                                         optional[missing_optional], "')", collapse = ", "),
         call. = FALSE)
  out <- data
  out[names(fields)] <- data[unname(fields)]
  present <- optional[optional %in% names(data)]
  if (length(present)) out[names(present)] <- data[unname(present)]
  for (key in c("source_id", "relation")) {
    out[[key]] <- blank_to_na(out[[key]])
    if (anyNA(out[[key]])) stop("Missing ", key, " in row ", which(is.na(out[[key]]))[1L],
                                call. = FALSE)
  }
  for (key in intersect(c("year", "estimate", "se", "delta", "delta_se"), names(out)))
    out[[key]] <- as_numeric_column(out[[key]], key)
  if (anyNA(out$year) || any(out$year != trunc(out$year)))
    stop("year must contain whole years in every row", call. = FALSE)
  if (any(out$se <= 0, na.rm = TRUE)) stop("Sampling SE must be positive", call. = FALSE)
  if ("delta_se" %in% names(out) && any(out$delta_se < 0, na.rm = TRUE))
    stop("delta_se must be nonnegative", call. = FALSE)
  out
}

split_ids <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  lapply(strsplit(x, ";", fixed = TRUE), function(ids) {
    ids <- trimws(ids)
    ids[nzchar(ids)]
  })
}

normalized_id <- function(x) gsub("[^a-z0-9.]", "", tolower(x))

#' Attach founding commitments to every observation
#'
#' Determines, for each row, the commitment (`delta`, `delta_se`) it is
#' scored against, where that commitment came from (`anchor_id`,
#' `anchor_year`, `anchor_type`) and whether the row shares its source with
#' the commitment.
#'
#' With `founder = "provided"` the commitments are read from the `delta`
#' and optional `delta_se` columns. Record `anchor_type` as
#' `"theory_derived"` (a formal model implies the value),
#' `"prospective_empirical"` (an empirical benchmark fixed before the
#' evaluation data), `"historical"` (a retrospective benchmark) or
#' `"unspecified"`. `anchor_id` names the source that supplied the
#' commitment: use the row's `source_id` when that source is in the data,
#' or a distinct ID such as `"external"` otherwise. Theory-derived
#' commitments without an `anchor_id` are treated as external. Author-year
#' labels in `source`/`anchor_source` columns are matched when they identify
#' a single source.
#'
#' With `founder = "earliest"` the first estimate of each relation in the
#' supplied data becomes its commitment. When several sources report the
#' earliest year, `ties = "pool"` combines them by inverse-variance
#' weighting (all of them become founding sources), while `ties = "drop"`
#' leaves the relation without a commitment. Several estimates from one
#' source are always pooled. The earliest estimate in the data is not
#' necessarily the earliest in the literature, and it is an empirical
#' benchmark rather than a theoretical prediction.
#'
#' @param data A data frame prepared by [qtp_prepare()] (or using its
#'   default column names).
#' @param founder `"provided"` or `"earliest"`; see Details.
#' @param ties How tied earliest estimates from different sources are
#'   handled when `founder = "earliest"`.
#' @return `data` with columns `delta`, `delta_se`, `anchor_id`,
#'   `anchor_year`, `anchor_type`, `founder_status`, `ambiguous_founder`,
#'   `same_source`, `before_anchor` and `later`.
#' @family program
#' @export
qtp_founders <- function(data, founder = c("provided", "earliest"), ties = c("pool", "drop")) {
  founder <- match.arg(founder)
  ties <- match.arg(ties)
  d <- qtp_prepare(data)
  n <- nrow(d)
  anchor_id <- rep(NA_character_, n)
  tied <- rep(FALSE, n)
  status <- rep(NA_character_, n)
  if (founder == "earliest") {
    if ("delta" %in% names(d) && any(!is.na(d$delta)))
      warning("founder = 'earliest' replaces the supplied delta values with the earliest ",
              "estimate of each relation; use founder = 'provided' to score the supplied ",
              "commitments", call. = FALSE)
    d$anchor_type <- "historical"
    d$delta <- d$delta_se <- d$anchor_year <- rep(NA_real_, n)
    status[] <- "no_scorable_estimate"
    for (idx in split(seq_len(n), d$relation)) {
      valid <- idx[!is.na(d$estimate[idx]) & !is.na(d$se[idx])]
      if (!length(valid)) next
      yr <- min(d$year[valid])
      candidates <- valid[d$year[valid] == yr]
      sources <- unique(d$source_id[candidates])
      d$anchor_year[idx] <- yr
      if (length(sources) > 1L && ties == "drop") {
        tied[idx] <- TRUE
        status[idx] <- "tied"
        next
      }
      w <- 1 / d$se[candidates]^2
      d$delta[idx] <- sum(w * d$estimate[candidates]) / sum(w)
      d$delta_se[idx] <- sqrt(1 / sum(w))
      anchor_id[idx] <- paste(sources, collapse = ";")
      status[idx] <- if (length(sources) > 1L) "pooled" else "resolved"
    }
  } else {
    if (!"delta" %in% names(d) || all(is.na(d$delta)))
      stop("founder = 'provided' needs a delta column holding the commitments", call. = FALSE)
    if (!"delta_se" %in% names(d)) d$delta_se <- NA_real_
    d$anchor_type <- if ("anchor_type" %in% names(d)) blank_to_na(d$anchor_type) else NA_character_
    d$anchor_type[is.na(d$anchor_type)] <- "unspecified"
    types <- c("theory_derived", "prospective_empirical", "historical", "unspecified")
    if (any(!d$anchor_type %in% types))
      stop("Unrecognized anchor_type: ", paste(setdiff(unique(d$anchor_type), types),
                                               collapse = ", "), "; see ?qtp_founders", call. = FALSE)
    d$anchor_year <- if ("anchor_year" %in% names(d))
      as_numeric_column(d$anchor_year, "anchor_year") else rep(NA_real_, n)
    if (any(!is.na(d$anchor_year) & d$anchor_year != trunc(d$anchor_year)))
      stop("anchor_year must contain whole years", call. = FALSE)
    if ("anchor_id" %in% names(d)) {
      anchor_id <- blank_to_na(d$anchor_id)
    } else if (all(c("source", "anchor_source") %in% names(d))) {
      # Resolve author-year labels only when they map to one source ID.
      lookup <- unique(data.frame(source = blank_to_na(d$source), source_id = d$source_id))
      dup <- duplicated(lookup$source) | duplicated(lookup$source, fromLast = TRUE)
      lookup <- lookup[!dup & !is.na(lookup$source), , drop = FALSE]
      anchor_id <- lookup$source_id[match(blank_to_na(d$anchor_source), lookup$source)]
    }
    status[] <- "provided"
    status[is.na(d$delta)] <- "no_commitment"
    external <- is.na(anchor_id) & d$anchor_type == "theory_derived"
    status[is.na(anchor_id) & !external & !is.na(d$delta)] <- "unknown_anchor"
    check_anchor_ids(anchor_id, d$anchor_type, d$source_id)
  }
  ids <- split_ids(anchor_id)
  d$anchor_id <- anchor_id
  d$founder_status <- status
  d$ambiguous_founder <- tied
  d$same_source <- ifelse(is.na(anchor_id), NA, mapply(`%in%`, d$source_id, ids))
  if (founder == "provided") d$same_source[is.na(anchor_id) & d$anchor_type == "theory_derived"] <- FALSE
  d$before_anchor <- d$year < d$anchor_year
  d$later <- d$year > d$anchor_year
  d
}

# Warn about supplied anchor IDs that match no source in the data.
check_anchor_ids <- function(anchor_id, anchor_type, source_id) {
  ids <- unique(unlist(split_ids(anchor_id[anchor_type != "theory_derived"])))
  unmatched <- setdiff(ids, source_id)
  if (!length(unmatched)) return(invisible())
  near <- vapply(unmatched, function(id) {
    hit <- source_id[normalized_id(source_id) == normalized_id(id)]
    if (length(hit)) paste0("'", id, "' (did you mean '", hit[1L], "'?)") else paste0("'", id, "'")
  }, character(1))
  warning("anchor_id value(s) not found among source_id are treated as external ",
          "predictions: ", paste(utils::head(near, 8L), collapse = ", "),
          if (length(near) > 8L) paste0(" and ", length(near) - 8L, " more"),
          ". Correct them if these commitments come from sources in the data.", call. = FALSE)
}

holdout_rows <- function(d, holdout) {
  switch(holdout,
         none = rep(TRUE, nrow(d)),
         source = !is.na(d$same_source) & !d$same_source & !(d$before_anchor %in% TRUE),
         later = !is.na(d$same_source) & !d$same_source & d$later %in% TRUE)
}

#' Evaluate a research program's quantitative commitments
#'
#' The main entry point. Attaches a commitment to every observation
#' ([qtp_founders()]), decides which observations count as tests of it
#' (`holdout`), and scores them two ways:
#'
#' * **Prediction accuracy** ([qtp_accuracy()]): how close each commitment
#'   came to the observed effect, using proper scoring rules that account
#'   for sampling error, the commitment's uncertainty and between-study
#'   heterogeneity. With `reference = "cumulative"` each commitment is also
#'   compared with a reference forecaster that predicts every observation
#'   from a random-effects meta-analysis of all earlier years. Positive
#'   skill means the commitment predicted better than simply pooling the
#'   evidence available at the time.
#' * **Evidence against zero** ([qtp_score()]): Witte's hypothesis-quality
#'   (HQ) and theory-quality (TQ) scores and an informed Bayes factor. These
#'   measure support for the commitment over a zero effect. They do not
#'   measure accuracy and are retained for reproducing earlier analyses.
#'
#' @param data An effect-level data frame; see [qtp_prepare()] and
#'   [qtp_template()].
#' @param founder Where commitments come from: `"provided"` (the `delta`
#'   column) or `"earliest"` (the first estimate of each relation). Required.
#' @param holdout Which observations are scored. `"source"` (default)
#'   excludes rows from the commitment's own source, rows whose source
#'   cannot be determined, and rows published before the commitment
#'   (retrodictions). `"later"` additionally requires publication after the
#'   commitment's year. `"none"` scores every row, including founding rows
#'   scored against themselves.
#' @param framework Which evidence-against-zero series appear in summaries:
#'   `"both"`, `"frequentist"` or `"bayes"`.
#' @param tau Between-study SD used in the accuracy scores: `"relation"`
#'   (default) estimates it per relation from the scored rows with
#'   [qtp_tau()], falling back to the program median for relations with
#'   fewer than two rows; or a nonnegative number, or a named vector with
#'   one value per relation.
#' @param reference `"cumulative"` (default) or `"none"`; see above.
#' @param ties Handling of tied earliest estimates; see [qtp_founders()].
#' @param alpha,beta Wald error probabilities for the HQ scores.
#' @param relation,year,effect,se,source,delta,delta_se Column names, as
#'   strings or bare names; see [qtp_prepare()].
#' @param exclude_founders Deprecated. `TRUE` corresponds to
#'   `holdout = "source"` and `FALSE` to `holdout = "none"`.
#' @return An object of class `qtp_fit`: a list holding `rows` (the data
#'   with commitments, inclusion flags and all scores) and the settings.
#'   Use [summary()][summary.qtp_fit], [qtp_aggregate()],
#'   [qtp_trajectory()], [qtp_diagnostics()], [qtp_sensitivity()] and
#'   [plot()][plot.qtp_fit] on it.
#' @family program
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp(tpb, founder = "provided"))
#' fit
#' summary(fit)
#' @export
qtp <- function(data, founder, holdout = c("source", "later", "none"),
                framework = c("both", "frequentist", "bayes"), tau = "relation",
                reference = c("cumulative", "none"), ties = c("pool", "drop"),
                alpha = .05, beta = .05, relation = "relation", year = "year",
                effect = "estimate", se = "se", source = "source_id", delta = "delta",
                delta_se = "delta_se", exclude_founders = NULL) {
  if (missing(founder))
    stop("Choose founder = 'provided' to score the commitments in the delta column, ",
         "or founder = 'earliest' to use the first estimate of each relation", call. = FALSE)
  if (!is.data.frame(data)) stop("data must be a data frame", call. = FALSE)
  env <- parent.frame()
  columns <- list(relation = substitute(relation), year = substitute(year),
                  effect = substitute(effect), se = substitute(se), source = substitute(source),
                  delta = substitute(delta), delta_se = substitute(delta_se))
  columns <- Map(function(expr, label) column_arg(expr, env, data, label), columns, names(columns))
  founder <- match.arg(founder, c("provided", "earliest"))
  holdout <- match.arg(holdout)
  if (!is.null(exclude_founders)) {
    if (!is.logical(exclude_founders) || length(exclude_founders) != 1L || is.na(exclude_founders))
      stop("exclude_founders must be TRUE or FALSE", call. = FALSE)
    warning("exclude_founders is deprecated; use holdout = '",
            if (exclude_founders) "source" else "none", "'", call. = FALSE)
    holdout <- if (exclude_founders) "source" else "none"
  }
  framework <- match.arg(framework)
  reference <- match.arg(reference)
  ties <- match.arg(ties)
  check_error_rates(alpha, beta)
  d <- do.call(qtp_prepare, c(list(data), columns))
  d <- qtp_founders(d, founder, ties)
  for (key in intersect(c("metric", "se_metric"), names(d))) d[[key]] <- blank_to_na(d[[key]])
  if (all(c("metric", "se_metric") %in% names(d)) && any(d$metric != d$se_metric, na.rm = TRUE))
    stop("Effect and SE scales disagree; harmonize them before scoring", call. = FALSE)
  if ("metric" %in% names(d) && any(tapply(d$metric, d$relation, function(x)
      length(unique(stats::na.omit(x))) > 1L)))
    stop("Multiple effect metrics within a relation; harmonize them before scoring", call. = FALSE)
  d$included <- holdout_rows(d, holdout)
  if (!any(d$included)) stop(no_rows_message(d, holdout), call. = FALSE)
  s <- qtp_score(d$estimate, d$se, d$delta, d$delta_se, alpha, beta)
  d[names(s)] <- s
  tau_values <- resolve_tau(tau, d)
  d$tau <- tau_values$tau
  d$tau_source <- tau_values$source
  a <- qtp_accuracy(d$estimate, d$se, d$delta, d$delta_se, d$tau)
  d[names(a)] <- a
  d$ref_delta <- d$ref_delta_se <- d$ref_log_score <- d$ref_crps <- NA_real_
  if (reference == "cumulative") {
    ref <- reference_forecast(d$year, d$estimate, d$se, d$relation, d$tau)
    d[names(ref)] <- ref
    r <- qtp_accuracy(d$estimate, d$se, d$ref_delta, d$ref_delta_se, d$tau)
    d$ref_log_score <- r$log_score
    d$ref_crps <- r$crps
  }
  d$skill_log <- d$log_score - d$ref_log_score
  d$skill_crps <- d$ref_crps - d$crps
  fit <- structure(list(rows = d, founder = founder, holdout = holdout, framework = framework,
                        tau = tau, reference = reference, ties = ties, alpha = alpha,
                        beta = beta), class = "qtp_fit")
  fit$issues <- fit_issues(fit)
  if (length(fit$issues))
    warning("qtp() found ", length(fit$issues), " issue(s) to review (see qtp_diagnostics(fit)):\n",
            paste0("* ", fit$issues, collapse = "\n"), call. = FALSE)
  fit
}

no_rows_message <- function(d, holdout) {
  paste0("No observation can be scored with holdout = '", holdout, "': ",
         sum(is.na(d$same_source)), " row(s) have an unknown anchor source, ",
         sum(d$same_source %in% TRUE), " share the anchor source, ",
         sum(d$before_anchor %in% TRUE), " predate the anchor. ",
         "Supply anchor_id (give commitments not taken from these data a distinct ID such as ",
         "'external'), mark theory-derived commitments with anchor_type = 'theory_derived', ",
         "or use holdout = 'none'.")
}

resolve_tau <- function(tau, d) {
  if (is.character(tau)) {
    if (!identical(tau, "relation")) stop("tau must be 'relation' or numeric", call. = FALSE)
    use <- d$included & !is.na(d$estimate) & !is.na(d$se)
    by_relation <- if (any(use)) qtp_tau(d$estimate[use], d$se[use], d$relation[use]) else numeric()
    fallback <- stats::median(by_relation, na.rm = TRUE)
    value <- unname(by_relation[d$relation])
    source <- ifelse(is.na(value), "program median", "relation")
    if (is.na(fallback)) fallback <- 0
    if (all(is.na(by_relation))) source[] <- "none estimable (0)"
    value[is.na(value)] <- fallback
    return(list(tau = value, source = source))
  }
  if (!is.numeric(tau) || any(!is.finite(tau)) || any(tau < 0))
    stop("tau must be 'relation' or nonnegative numbers", call. = FALSE)
  if (length(tau) == 1L && is.null(names(tau))) return(list(tau = rep(tau, nrow(d)), source = "supplied"))
  if (is.null(names(tau)) || !all(unique(d$relation) %in% names(tau)))
    stop("A tau vector needs one named value per relation", call. = FALSE)
  list(tau = unname(tau[d$relation]), source = "supplied")
}

fit_issues <- function(fit) {
  d <- fit$rows
  inc <- d$included
  diag <- qtp_diagnostics(fit)
  issues <- character()
  add <- function(condition, text) if (condition) issues <<- c(issues, text)
  add(any(diag$founder_status == "tied"), paste0(sum(diag$founder_status == "tied"),
      " relation(s) have tied earliest estimates and no commitment (use ties = 'pool' or supply commitments)"))
  add(fit$holdout != "none" && anyNA(d$same_source), paste0(sum(is.na(d$same_source)),
      " row(s) with an unknown anchor source were excluded"))
  add(fit$holdout != "none" && any(d$before_anchor %in% TRUE), paste0(sum(d$before_anchor %in% TRUE),
      " row(s) published before their commitment were excluded as retrodictions"))
  add(fit$holdout == "none" && any(d$same_source %in% TRUE), paste0(sum(d$same_source %in% TRUE),
      " row(s) are scored against their own founding source"))
  few <- diag$scored_sources < 2L & diag$included > 0L
  add(any(few), paste0(sum(few), " relation(s) have fewer than two independent sources with usable estimates"))
  add(any(diag$converted_rows_to_review > 0L, na.rm = TRUE), paste0(sum(diag$converted_rows_to_review, na.rm = TRUE),
      " scored row(s) were converted from d/g/OR; check that their SEs were converted too (mark checked rows with se_checked = TRUE)"))
  add(any(diag$repeated_source | diag$known_overlap %in% TRUE), paste0(sum(diag$repeated_source | diag$known_overlap %in% TRUE),
      " relation(s) contain repeated sources or shared primary studies; scores are not independent"))
  add(any(inc & d$delta %in% 0), paste0(sum(inc & d$delta %in% 0),
      " scored row(s) have delta = 0, so their evidence-against-zero scores are 0 by construction"))
  if (fit$framework != "frequentist") {
    add(all(is.na(d$delta_se[inc])), "delta_se is missing for every scored row, so no Bayes factors were computed")
    add(any(inc & d$bf_misleading %in% TRUE), paste0(sum(inc & d$bf_misleading %in% TRUE),
        " scored row(s) have a Bayes factor favouring delta although the estimate is closer to zero (column bf_misleading)"))
  }
  issues
}

#' Hypothesis-quality scores (wrappers)
#'
#' Convenience wrappers returning one column of [qtp_score()]: original
#' (positive-only) HQ, signed HQ, and the informed log Bayes factor.
#'
#' @inheritParams qtp_score
#' @return A numeric vector.
#' @family scoring
#' @examples
#' hq_signed(estimate = c(.3, 0), se = .05, delta = .3)
#' hq_bayes(estimate = .30, se = .10, delta = .20, delta_se = .10)
#' @export
hq_original <- function(estimate, se, delta, alpha = .05, beta = .05) {
  qtp_score(estimate, se, delta, alpha = alpha, beta = beta)$hq_positive
}

#' @rdname hq_original
#' @export
hq_signed <- function(estimate, se, delta, alpha = .05, beta = .05) {
  qtp_score(estimate, se, delta, alpha = alpha, beta = beta)$hq_signed
}

#' @rdname hq_original
#' @export
hq_bayes <- function(estimate, se, delta, delta_se) {
  qtp_score(estimate, se, delta, delta_se)$log_bf
}

#' Prediction errors
#'
#' Signed, absolute and squared differences between observed effects and
#' commitments. See [qtp_accuracy()] for scores that also account for
#' sampling error and heterogeneity.
#'
#' @inheritParams qtp_score
#' @return A data frame with columns `signed_error`, `absolute_error` and
#'   `squared_error`.
#' @family scoring
#' @examples
#' qtp_calibration(c(.30, .60), .30)
#' @export
qtp_calibration <- function(estimate, delta) {
  if (!is.numeric(estimate) || !is.numeric(delta) || !length(estimate) ||
      !length(delta) %in% c(1L, length(estimate)) || any(is.infinite(c(estimate, delta))))
    stop("Supply numeric estimates and aligned or scalar predictions", call. = FALSE)
  error <- estimate - delta
  data.frame(signed_error = error, absolute_error = abs(error), squared_error = error^2)
}

#' Summarize a fit by program, relation, year or any column
#'
#' Aggregates the scored rows of a fit. Accuracy columns: `accuracy_n`
#' scored rows, `mean_absolute_error`, `mean_z` (bias in predictive-SD
#' units), `mean_z2` (about 1 when the stated uncertainty is honest),
#' `coverage_95`, `mean_crps` (lower is better) and `mean_log_score`. Skill
#' columns compare the commitments with the reference forecaster:
#' `skill_log` (mean log-score difference; positive favours the
#' commitments) and `skill_crps` (mean CRPS reduction), each with a
#' standard error clustered by source. Evidence-against-zero columns:
#' `signed_scored`, `signed_total` (variance-scaled signed TQ),
#' `bayes_scored` and `bayes_total` (sum of variance-scaled log Bayes
#' factors, a descriptive index rather than a Bayes factor).
#'
#' @param fit A `qtp_fit`.
#' @param by `"program"` for one row, or the name of any column of
#'   `fit$rows` (for example `"relation"`, `"year"` or `"theory_version"`).
#' @return A data frame with one row per group.
#' @family program
#' @export
qtp_aggregate <- function(fit, by = "program") {
  check_fit(fit)
  d <- fit$rows
  if (!is.character(by) || length(by) != 1L) stop("by must be a single string", call. = FALSE)
  groups <- if (by == "program") list(program = seq_len(nrow(d))) else {
    if (!by %in% names(d)) stop("Column '", by, "' not found in fit$rows", call. = FALSE)
    split(seq_len(nrow(d)), as.character(d[[by]]))
  }
  mean_or_na <- function(x) if (any(!is.na(x))) mean(x, na.rm = TRUE) else NA_real_
  sum_or_na <- function(x) if (any(!is.na(x))) sum(x, na.rm = TRUE) else NA_real_
  out <- lapply(names(groups), function(label) {
    idx <- groups[[label]]
    x <- d[idx[d$included[idx]], , drop = FALSE]
    acc <- x[!is.na(x$crps), , drop = FALSE]
    types <- if (nrow(x)) x$anchor_type else d$anchor_type[idx]
    z <- data.frame(group = label, rows = length(idx), included = nrow(x),
                    sources = length(unique(x$source_id)),
                    anchor_type = paste(sort(unique(types)), collapse = ", "),
                    accuracy_n = nrow(acc), mean_absolute_error = mean_or_na(acc$absolute_error),
                    mean_z = mean_or_na(acc$z), mean_z2 = mean_or_na(acc$z^2),
                    coverage_95 = mean_or_na(acc$covered_95), mean_crps = mean_or_na(acc$crps),
                    mean_log_score = mean_or_na(acc$log_score),
                    skill_n = sum(!is.na(x$skill_log)), skill_log = mean_or_na(x$skill_log),
                    skill_log_se = cluster_se(x$skill_log, x$source_id),
                    skill_crps = mean_or_na(x$skill_crps),
                    skill_crps_se = cluster_se(x$skill_crps, x$source_id))
    if (fit$framework != "bayes") {
      z$signed_scored <- sum(!is.na(x$signed_scaled))
      z$signed_total <- sum_or_na(x$signed_scaled)
    }
    if (fit$framework != "frequentist") {
      z$bayes_scored <- sum(!is.na(x$bf_scaled))
      z$bayes_total <- sum_or_na(x$bf_scaled)
    }
    z
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  out
}

check_fit <- function(fit) {
  if (!inherits(fit, "qtp_fit")) stop("Supply a fit returned by qtp()", call. = FALSE)
}

score_choices <- function(fit) {
  c("skill_log", "skill_crps", "crps", "log_score", "absolute_error",
    if (fit$framework != "bayes") c("signed_scaled", "hq_signed", "positive_scaled", "hq_positive"),
    if (fit$framework != "frequentist") c("bf_scaled", "log_bf"))
}

default_score <- function(fit) if (fit$reference == "cumulative") "skill_log" else "crps"

default_evidence <- function(fit) if (fit$framework == "bayes") "bf_scaled" else "signed_scaled"

#' Scores of a fit over time
#'
#' Sums a row-level score of the scored rows within each publication year
#' and accumulates it. The cumulative log-score skill (`"skill_log"`, the
#' default when a reference forecaster was fitted) is a prequential log
#' Bayes factor of the commitments against the reference: it rises while
#' the commitments predict new evidence better than pooling earlier
#' evidence does. The evidence-against-zero series (`"signed_scaled"`,
#' `"bf_scaled"`, ...) reproduce Witte's cumulative TQ; they rise for
#' almost any commitment of the right sign and cannot by themselves show
#' that predictions are improving.
#'
#' @param fit A `qtp_fit`.
#' @param score The row-level column to accumulate.
#' @inheritParams qtp_periods
#' @return A data frame with columns `year`, `rows`, `included`, `scored`,
#'   `unscored` (included rows lacking a score), `total`, `mean_score` and
#'   `cumulative`. Years with no included rows (for example, years holding
#'   only founding sources) contribute nothing.
#' @family trajectories
#' @export
qtp_trajectory <- function(fit, score = NULL, missing = c("skip", "propagate")) {
  check_fit(fit)
  missing <- match.arg(missing)
  if (is.null(score)) score <- default_score(fit)
  score <- match.arg(score, score_choices(fit))
  d <- fit$rows
  x <- d[[score]]
  x[!d$included] <- NA_real_
  years <- sort(unique(d$year))
  out <- do.call(rbind, lapply(years, function(y) {
    at <- d$year == y
    inc <- at & d$included
    scored <- inc & !is.na(x)
    data.frame(year = y, rows = sum(at), included = sum(inc), scored = sum(scored),
               unscored = sum(inc) - sum(scored),
               total = if (any(scored)) sum(x[scored]) else NA_real_,
               mean_score = if (any(scored)) mean(x[scored]) else NA_real_)
  }))
  out$cumulative <- accumulate(out$total, out$unscored > 0, missing)
  attr(out, "score") <- score
  out
}

#' Data-quality and dependence diagnostics
#'
#' One row per relation describing how its commitment was resolved and
#' what may compromise its scores.
#'
#' Columns: `rows`, `included` and `scored` (rows with an accuracy score);
#' `founder_status` (`resolved`, `pooled`, `tied`, `provided`,
#' `unknown_anchor`, `no_commitment` or `no_scorable_estimate`);
#' `same_source` and `unknown_anchor` row counts; `before_anchor` (rows
#' predating the commitment); `later_sources` (distinct non-founding
#' sources with usable estimates published after the commitment, `NA` when
#' the commitment year is unknown); `scored_sources` (distinct sources
#' among scored rows); `missing_se`; `tau` (between-study SD used);
#' `mixed_metrics`, `converted_rows_to_review` and `se_scale_mismatches`
#' (only when the optional `metric`, `se_metric` and `original_metric`
#' columns exist); `repeated_source` (a source contributes several scored
#' rows); and `known_overlap` (scored sources share primary studies listed
#' in an optional `primary_studies` column of semicolon-separated IDs;
#' `NA` when membership is incomplete).
#'
#' @param fit A `qtp_fit`.
#' @return A data frame with one row per relation.
#' @family program
#' @export
qtp_diagnostics <- function(fit) {
  check_fit(fit)
  d <- fit$rows
  ids <- split(seq_len(nrow(d)), d$relation)
  result <- lapply(names(ids), function(label) {
    x <- d[ids[[label]], , drop = FALSE]
    inc <- x[x$included, , drop = FALSE]
    usable <- !is.na(x$estimate) & !is.na(x$se)
    later <- x$later %in% TRUE & x$same_source %in% FALSE & usable
    mixed <- if ("metric" %in% names(x)) length(unique(stats::na.omit(x$metric))) > 1L else NA
    conversion <- NA_integer_
    if ("original_metric" %in% names(inc)) {
      converted <- tolower(trimws(as.character(inc$original_metric))) %in%
        c("d", "g", "smd", "or", "logor", "lnor")
      if ("se_checked" %in% names(inc)) converted <- converted & !(inc$se_checked %in% c(TRUE, "TRUE", "true", 1))
      conversion <- sum(converted)
    }
    mismatch <- if (all(c("metric", "se_metric") %in% names(x)))
      sum(x$metric != x$se_metric, na.rm = TRUE) else NA_integer_
    overlap <- NA
    if ("primary_studies" %in% names(inc) && nrow(inc)) {
      members <- split_ids(blank_to_na(inc$primary_studies))
      identified <- lengths(members) > 0L
      pairs <- unique(data.frame(source = rep(inc$source_id, lengths(members)),
                                 study = unlist(members), stringsAsFactors = FALSE))
      shared <- anyDuplicated(pairs$study) > 0L
      if (shared || all(identified)) overlap <- shared
    }
    scored <- inc[!is.na(inc$crps), , drop = FALSE]
    data.frame(relation = label, rows = nrow(x), included = nrow(inc), scored = nrow(scored),
               founder_status = paste(unique(stats::na.omit(x$founder_status)), collapse = ", "),
               same_source = sum(x$same_source %in% TRUE), unknown_anchor = sum(is.na(x$same_source)),
               before_anchor = sum(x$before_anchor %in% TRUE),
               later_sources = if (all(is.na(x$anchor_year))) NA_integer_ else
                 length(unique(x$source_id[later])),
               scored_sources = length(unique(scored$source_id)), missing_se = sum(is.na(x$se)),
               tau = if (nrow(inc)) inc$tau[1L] else NA_real_,
               mixed_metrics = mixed, converted_rows_to_review = conversion,
               se_scale_mismatches = mismatch,
               repeated_source = anyDuplicated(scored$source_id) > 0L, known_overlap = overlap)
  })
  out <- do.call(rbind, result)
  rownames(out) <- NULL
  out
}

#' Sensitivity of program summaries to holdout policy and Wald thresholds
#'
#' Recomputes the program summary for each holdout policy (`"none"`,
#' `"source"`, `"later"`; see [qtp()]) and each pair of Wald error
#' probabilities (the fitted pair plus symmetric `thresholds`). Only the
#' HQ columns depend on the thresholds; accuracy and Bayes columns change
#' with the policy only.
#'
#' @param fit A `qtp_fit`.
#' @param thresholds Symmetric alternative values for `alpha = beta`.
#' @return A data frame with columns `policy`, `alpha`, `beta` and the
#'   columns of [qtp_aggregate()].
#' @family program
#' @export
qtp_sensitivity <- function(fit, thresholds = c(.01, .05, .10)) {
  check_fit(fit)
  d <- fit$rows
  if (!is.numeric(thresholds) || !length(thresholds) || any(!is.finite(thresholds)) ||
      any(thresholds <= 0 | thresholds >= .5)) stop("Use error probabilities between 0 and .5", call. = FALSE)
  settings <- unique(rbind(c(fit$alpha, fit$beta), cbind(thresholds, thresholds)))
  rows <- list()
  for (k in seq_len(nrow(settings))) {
    a <- settings[k, 1L]
    b <- settings[k, 2L]
    scores <- qtp_score(d$estimate, d$se, d$delta, d$delta_se, a, b)
    for (policy in c("none", "source", "later")) {
      f <- fit
      f$rows$included <- holdout_rows(d, policy)
      f$rows[c("hq_positive", "hq_signed", "positive_scaled", "signed_scaled")] <-
        scores[c("hq_positive", "hq_signed", "positive_scaled", "signed_scaled")]
      rows[[length(rows) + 1L]] <- cbind(policy = policy, alpha = a, beta = b, qtp_aggregate(f))
    }
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

#' @export
print.qtp_fit <- function(x, ...) {
  d <- x$rows
  cat("<qtp_fit> ", nrow(d), " rows, ", length(unique(d$relation)), " relations, ",
      length(unique(d$source_id)), " sources\n", sep = "")
  cat("  founder = '", x$founder, "', holdout = '", x$holdout, "', reference = '",
      x$reference, "', tau = ", if (is.character(x$tau)) paste0("'", x$tau, "'") else "supplied",
      "\n", sep = "")
  cat("  scored: ", sum(d$included), " rows (excluded: ", sum(d$same_source %in% TRUE & !d$included),
      " founding-source, ", sum(is.na(d$same_source) & !d$included), " unknown-anchor, ",
      sum(d$before_anchor %in% TRUE & !d$included), " retrodiction)\n", sep = "")
  if (length(x$issues)) cat("  ", length(x$issues), " issue(s): see qtp_diagnostics()\n", sep = "")
  cat("Use summary(), qtp_trajectory(), qtp_diagnostics() and plot() for results.\n")
  invisible(x)
}

#' Summarize a qtp fit
#'
#' Program-level accuracy, skill and evidence-against-zero summaries; see
#' [qtp_aggregate()] for the columns.
#'
#' @param object A `qtp_fit`.
#' @param ... Unused.
#' @return A one-row data frame of class `qtp_summary`.
#' @export
summary.qtp_fit <- function(object, ...) {
  out <- qtp_aggregate(object)
  attr(out, "settings") <- object[c("founder", "holdout", "reference", "framework")]
  class(out) <- c("qtp_summary", class(out))
  out
}

#' @export
print.qtp_summary <- function(x, digits = 3, ...) {
  if (nrow(x) != 1L) return(print(as.data.frame(x), digits = digits, ...))
  f <- function(v) formatC(v, digits = digits, format = "f")
  s <- attr(x, "settings")
  cat("Program summary (founder = '", s$founder, "', holdout = '", s$holdout, "')\n", sep = "")
  cat(x$included, " scored rows from ", x$sources, " sources; commitments: ", x$anchor_type, "\n\n", sep = "")
  cat("Prediction accuracy (", x$accuracy_n, " rows)\n", sep = "")
  cat("  mean absolute error ", f(x$mean_absolute_error), "   mean CRPS ", f(x$mean_crps),
      "   95% coverage ", f(x$coverage_95), "\n", sep = "")
  cat("  mean z ", f(x$mean_z), " (bias)   mean z^2 ", f(x$mean_z2), " (about 1 if calibrated)\n", sep = "")
  if (identical(s$reference, "cumulative")) {
    cat("  skill vs cumulative meta-analysis of earlier years (", x$skill_n,
        " rows; positive favours the commitments):\n", sep = "")
    cat("    log score ", f(x$skill_log), " (SE ", f(x$skill_log_se), ")   CRPS ",
        f(x$skill_crps), " (SE ", f(x$skill_crps_se), ")\n", sep = "")
  }
  cat("\nEvidence against zero (Witte HQ/TQ; not a measure of accuracy)\n")
  if (!is.null(x$signed_total))
    cat("  signed TQ ", f(x$signed_total), " over ", x$signed_scored, " rows\n", sep = "")
  if (!is.null(x$bayes_total))
    cat("  Bayesian TQ ", f(x$bayes_total), " over ", x$bayes_scored, " rows\n", sep = "")
  invisible(x)
}

#' Plot a qtp fit
#'
#' `type = "accuracy"` (default) shows the cumulative log-score skill of the
#' commitments against the reference forecaster by year (or mean CRPS by
#' year when no reference was fitted). `"calibration"` plots observed
#' effects against commitments for the scored rows. `"evidence"` shows the
#' annual and cumulative evidence-against-zero TQ (Witte); `"trajectory"`
#' is an alias of `"evidence"`.
#'
#' @param x A `qtp_fit`.
#' @param y Unused.
#' @param type The plot to draw.
#' @param score For `"accuracy"` and `"evidence"`, the column passed to
#'   [qtp_trajectory()].
#' @param ... Unused.
#' @return A ggplot object.
#' @export
plot.qtp_fit <- function(x, y, type = c("accuracy", "calibration", "evidence", "trajectory"),
                         score = NULL, ...) {
  type <- match.arg(type)
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Install ggplot2 to plot fits", call. = FALSE)
  if (type == "calibration") {
    d <- x$rows[x$rows$included & stats::complete.cases(x$rows[c("estimate", "delta")]), , drop = FALSE]
    covered <- mean(d$covered_95, na.rm = TRUE)
    return(ggplot2::ggplot(d, ggplot2::aes(x = .data$delta, y = .data$estimate)) +
      ggplot2::geom_abline(slope = 1, intercept = 0, colour = "grey45") +
      ggplot2::geom_point(alpha = .45, colour = "#246777") + ggplot2::coord_equal() +
      ggplot2::labs(x = "Quantitative commitment", y = "Observed effect",
                    subtitle = sprintf("%d scored rows; %.0f%% inside their 95%% predictive interval",
                                       nrow(d), 100 * covered)) +
      ggplot2::theme_minimal())
  }
  if (type == "trajectory") type <- "evidence"
  if (is.null(score)) score <- if (type == "evidence") default_evidence(x) else default_score(x)
  t <- qtp_trajectory(x, score)
  if (type == "evidence" || score %in% c("skill_log", "skill_crps")) {
    long <- rbind(data.frame(year = t$year, value = t$total, panel = "Annual total"),
                  data.frame(year = t$year, value = t$cumulative, panel = "Cumulative"))
    long$panel <- factor(long$panel, c("Cumulative", "Annual total"))
    unscorable <- t[t$included > 0 & t$scored == 0, , drop = FALSE]
    return(ggplot2::ggplot(long, ggplot2::aes(x = .data$year, y = .data$value)) +
      ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
      ggplot2::geom_col(data = long[long$panel == "Annual total" & !is.na(long$value), ],
                        fill = "#246777", width = .8) +
      ggplot2::geom_line(data = long[long$panel == "Cumulative", ], colour = "#246777") +
      ggplot2::geom_point(data = long[long$panel == "Cumulative", ], colour = "#246777", size = 1.5) +
      ggplot2::geom_point(data = data.frame(year = unscorable$year, value = 0,
                                            panel = factor("Annual total", levels(long$panel))),
                          shape = 4, size = 3, colour = "#913E24") +
      ggplot2::facet_wrap(~panel, ncol = 1, scales = "free_y") +
      ggplot2::labs(x = "Publication year", y = score_label(score),
                    caption = "Cross: year whose scored rows all lacked a usable score.") +
      ggplot2::theme_minimal(base_size = 12))
  }
  ggplot2::ggplot(t[!is.na(t$mean_score), ], ggplot2::aes(x = .data$year, y = .data$mean_score)) +
    ggplot2::geom_line(colour = "#246777") + ggplot2::geom_point(colour = "#246777") +
    ggplot2::labs(x = "Publication year", y = paste("Mean", score_label(score))) +
    ggplot2::theme_minimal(base_size = 12)
}

score_label <- function(score) {
  labels <- c(skill_log = "log-score skill vs reference", skill_crps = "CRPS skill vs reference",
              crps = "CRPS (lower is better)", log_score = "log score",
              absolute_error = "absolute error", signed_scaled = "scaled signed HQ (TQ)",
              hq_signed = "signed HQ", positive_scaled = "scaled original HQ",
              hq_positive = "original HQ", bf_scaled = "scaled log Bayes factor",
              log_bf = "log Bayes factor")
  unname(labels[score])
}

#' Simulate a single-relation program
#'
#' Draws independent normal observations around a true effect that changes
#' linearly over the years, all scored against a fixed external
#' commitment. Uses the current random-number state.
#'
#' @param years Increasing whole-number years, one observation each.
#' @param delta The fixed commitment (and the true effect in the first year).
#' @param se Sampling standard error of every observation.
#' @param drift Change in the true effect per year.
#' @param tau Between-study SD of true effects around the trend.
#' @return A data frame ready for `qtp(founder = "provided")`, including the
#'   generating `truth`.
#' @family program
#' @examples
#' set.seed(1)
#' sim <- qtp_simulate(drift = .02, tau = .05)
#' summary(qtp(sim, founder = "provided"))
#' @export
qtp_simulate <- function(years = 2000:2009, delta = .3, se = .08, drift = 0, tau = 0) {
  if (!is.numeric(years) || length(years) < 2L || any(!is.finite(years)) ||
      any(years != trunc(years)) || is.unsorted(years, strictly = TRUE))
    stop("Supply increasing integer years", call. = FALSE)
  for (x in list(delta, se, drift, tau))
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x)) stop("Use finite scalar parameters", call. = FALSE)
  if (se <= 0 || tau < 0) stop("se must be positive and tau nonnegative", call. = FALSE)
  truth <- delta + drift * (years - years[1L])
  study_effect <- truth + stats::rnorm(length(years), 0, tau)
  data.frame(source_id = paste0("study", seq_along(years)), relation = "simulated", year = years,
             estimate = stats::rnorm(length(years), study_effect, se), se = se, delta = delta,
             delta_se = 0, anchor_type = "theory_derived", anchor_id = "external",
             anchor_year = years[1L] - 1, truth = truth)
}
