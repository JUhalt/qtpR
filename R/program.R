# Resolve a column argument given as a string, an expression or variable
# holding a string, or a bare column name. The expression is evaluated
# first, so a wrapper such as function(data, se) qtp(data, se = se) uses the
# column named by its argument even when a column called "se" also exists.
# The string is returned without names: in c(se = cols["se"]) they would turn
# the field into "se.se", and the default column would be used instead.
column_arg <- function(expr, env, data, label, caller = "qtp()") {
  if (is.character(expr) && length(expr) == 1L && !is.na(expr)) return(unname(expr))
  value <- tryCatch(eval(expr, env), error = function(e) NULL)
  if (is.character(value) && length(value) == 1L && !is.na(value)) return(unname(value))
  if (is.symbol(expr) && as.character(expr) %in% names(data)) return(as.character(expr))
  if (is.numeric(value))
    stop(caller, " takes column names, not values: give ", label, " as the name of a column ",
         "(to use one value for every row, add it to the data as a column first)", call. = FALSE)
  if (is.symbol(expr))
    stop("Column '", as.character(expr), "' (", label, ") not found in data", call. = FALSE)
  stop("Give ", label, " as a column name", call. = FALSE)
}

# Text with blanks as NA. Numbers are written in full, never in scientific
# notation (as.character(1e5) is "1e+05"), so a numeric ID column (readxl, a
# hand-built data frame) matches the same IDs read as text.
blank_to_na <- function(x) {
  if (is.numeric(x)) {
    text <- as.character(x)
    sci <- !is.na(x) & grepl("e", text, fixed = TRUE)
    text[sci] <- vapply(x[sci], format, character(1), scientific = FALSE, digits = 15,
                        trim = TRUE)
    x <- text
  }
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
  if (!is.numeric(x)) stop(label, " must be numeric", call. = FALSE)
  if (any(is.infinite(x)))
    stop(label, " has an infinite value at row ", which(is.infinite(x))[1L],
         ": enter a finite number (a blank cell or NA counts as missing)", call. = FALSE)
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
#'   sampling standard error, and the source (study or meta-analysis) ID,
#'   as strings, variables holding strings, or bare names, as in [qtp()].
#' @param delta,delta_se Names of optional columns holding supplied
#'   commitments and their uncertainty, given in the same ways.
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
  if (!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data))) {
    if (is.data.frame(data) && !nrow(data) && !anyDuplicated(names(data)))
      stop("The data have no rows. If they come from the sheet that qtp_template() writes, ",
           "fill it in (one row per effect estimate below the header) and read it again",
           call. = FALSE)
    stop("Supply a nonempty data frame with unique column names", call. = FALSE)
  }
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  env <- parent.frame()
  # A string, or a variable holding one, is read by forcing the argument in
  # its own environment (so it also works when passed on through `...`);
  # otherwise the argument is taken as a bare column name.
  pick <- function(expr, forced, label) {
    value <- tryCatch(forced(), error = function(e) NULL)
    if (is.character(value) && length(value) == 1L && !is.na(value)) return(unname(value))
    column_arg(expr, env, data, label, caller = "qtp_prepare()")
  }
  given <- list(relation = pick(substitute(relation), function() relation, "relation"),
                year = pick(substitute(year), function() year, "year"),
                effect = pick(substitute(effect), function() effect, "effect"),
                se = pick(substitute(se), function() se, "se"),
                source = pick(substitute(source), function() source, "source"),
                delta = pick(substitute(delta), function() delta, "delta"),
                delta_se = pick(substitute(delta_se), function() delta_se, "delta_se"))
  relation <- given$relation; year <- given$year; effect <- given$effect; se <- given$se
  source <- given$source; delta <- given$delta; delta_se <- given$delta_se
  fields <- c(relation = relation, year = year, estimate = effect, se = se, source_id = source)
  absent <- fields[!fields %in% names(data)]
  if (length(absent)) {
    # the arguments that name the columns `estimate` and `source_id` are
    # called `effect` and `source`
    argument <- c(estimate = "effect", source_id = "source")[names(absent)]
    argument <- ifelse(is.na(argument), names(absent), argument)
    stop("Column(s) not found: ", paste0(names(absent), " (looked for '", absent, "'; to use another column: ",
                                         argument, " = \"its name\")", collapse = ", "), call. = FALSE)
  }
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
  stop_rows <- function(bad, text) if (length(bad))
    stop(text, ": ", describe_rows(bad, out$source_id[bad], "row"), call. = FALSE)
  stop_rows(which(is.na(out$year) | out$year != trunc(out$year)), "year must contain a whole year in every row")
  stop_rows(which(out$se <= 0), "se must be positive (leave the cell blank if the SE is unknown)")
  stop_rows(which(out[["delta_se"]] < 0), "delta_se must be zero or positive (0 marks an exact commitment)")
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

# IDs without case, spaces and punctuation (dots stay). Letters of every script
# are kept, with their marks: two IDs that differ only in such letters would
# otherwise look alike. Unlike [:alnum:], \p does not depend on the locale.
normalized_id <- function(x)
  gsub("[^\\p{L}\\p{M}\\p{N}.]", "", tolower(enc2utf8(as.character(x))), perl = TRUE)

#' Attach founding commitments to every observation
#'
#' Determines, for each row, the commitment (`delta`, `delta_se`) it is
#' scored against, where that commitment came from (`anchor_id`,
#' `anchor_year`, `anchor_type`) and whether the row shares its source with
#' the commitment.
#'
#' With `commitment = "provided"` the commitments are read from the `delta`
#' and optional `delta_se` columns. Record `anchor_type` as
#' `"theory_derived"` (a formal model implies the value),
#' `"prospective_empirical"` (an empirical benchmark fixed before the
#' evaluation data), `"historical"` (a retrospective benchmark) or
#' `"unspecified"`. `anchor_id` names the source that supplied the
#' commitment: use the row's `source_id` when that source is in the data,
#' or a distinct ID such as `"external"` otherwise. Theory-derived
#' commitments without an `anchor_id` are treated as external. For a
#' theory-derived value, `anchor_id` can also list later studies that its
#' authors knew when they fixed it, separated by semicolons: they are then
#' not scored. A misspelled ID gives no warning there, so check the number
#' of scored rows. Author-year
#' labels in `source`/`anchor_source` columns are matched when they identify
#' a single source.
#'
#' With `commitment = "earliest"` the first estimate of each relation in the
#' supplied data becomes its commitment. When several sources report the
#' earliest year, `ties = "pool"` combines them by inverse-variance
#' weighting (all of them become founding sources), while `ties = "drop"`
#' leaves the relation without a commitment. Several estimates from one
#' source are always pooled. With raw correlations the pool is too high,
#' because the higher estimate has the smaller SE: by about .03 for two
#' estimates when the mean correlation is .30 and tau is .25. Use Fisher z
#' ([qtp_fisher_z()]). The pool treats its estimates as independent.
#' Several estimates from the same participants make `delta_se` and
#' `anchor_tau_share` too small, so enter one combined estimate instead (see
#' [qtp_samples()]). Rows of one source with the same year, estimate and SE
#' count once, also when other columns differ. If they are independent samples,
#' enter one combined estimate. The earliest estimate in the data is not
#' necessarily the earliest in the literature, and it is an empirical
#' benchmark rather than a theoretical prediction.
#'
#' A commitment copied from an estimate in the data is itself one draw from
#' a heterogeneous literature: besides its sampling error it deviates from
#' the average effect by that study's own between-study deviation. Column
#' `anchor_tau_share` records how much of the between-study variance
#' \eqn{\tau^2} it carries, which [qtp()] adds to the commitment's
#' uncertainty: \eqn{\sum w^2 / (\sum w)^2} for estimates pooled with
#' weights \eqn{w} (1 for a single founding estimate), \eqn{1/k} for a
#' provided non-theoretical commitment whose \eqn{k} anchor IDs include a
#' source reporting the relation in the data, and 0 otherwise. For an
#' empirical commitment from outside the data, record its full uncertainty
#' in `delta_se` (for a single study's estimate, include \eqn{\tau}); [qtp()]
#' stops when it is blank on a scored row (see "Missing commitment
#' uncertainty" in [qtp()]).
#'
#' @section Imprecise first estimates:
#' An imprecise first estimate is a fair commitment: its uncertainty widens
#' its forecasts. Expect a negative skill from it, and a falling curve of
#' cumulative skill, also when nothing is wrong, because the running
#' meta-analysis learns and the commitment does not. The package has no
#' option to wait until a first estimate is precise enough. Such a rule only
#' averages more studies, which the reference does already, and it does not
#' remove the bias of a selected literature (`studies/start-rule` in the
#' source repository).
#'
#' To ask how well the evidence of a later date did, enter the pooled
#' estimate of that date as a commitment of its own. Put its sampling SE in
#' `delta_se`: the square root of \eqn{\sum a^2 s^2}, where \eqn{a} are the
#' weights of the pool (they sum to 1) and \eqn{s} the SEs of its estimates.
#' Do not enter the random-effects SE, because [qtp()] adds the share of
#' \eqn{\tau^2} itself. Put all sources of the pool in `anchor_id` and its
#' last year in `anchor_year`. Fix the date before you see the scores.
#'
#' @param data A data frame prepared by [qtp_prepare()] (or using its
#'   default column names).
#' @param commitment `"provided"` or `"earliest"`; see Details. It has no
#'   default, as in [qtp()].
#' @param ties How tied earliest estimates from different sources are
#'   handled when `commitment = "earliest"`.
#' @return `data` with columns `delta`, `delta_se`, `anchor_id`,
#'   `anchor_year`, `anchor_type`, `anchor_tau_share`, `founder_status`,
#'   `ambiguous_founder`, `same_source`, `before_anchor` and `later`.
#' @family program
#' @examples
#' set.seed(1)
#' anchored <- qtp_founders(qtp_simulate(), commitment = "provided")
#' head(anchored[c("year", "delta", "anchor_year", "founder_status", "later")])
#' @export
qtp_founders <- function(data, commitment, ties = c("pool", "drop")) {
  if (missing(commitment))
    stop("Choose commitment = 'provided' to keep the commitments in the delta column, ",
         "or commitment = 'earliest' to use the first estimate of each relation", call. = FALSE)
  commitment <- match.arg(commitment, c("provided", "earliest"))
  ties <- match.arg(ties)
  d <- qtp_prepare(data)
  if (any(grepl(";", d$source_id, fixed = TRUE)))
    stop("source_id values cannot contain ';', which separates several anchor IDs", call. = FALSE)
  n <- nrow(d)
  anchor_id <- rep(NA_character_, n)
  tied <- rep(FALSE, n)
  status <- rep(NA_character_, n)
  share <- rep(0, n)
  if (commitment == "earliest") {
    if ("delta" %in% names(d) && any(!is.na(d$delta)))
      warning("commitment = 'earliest' replaces the supplied delta values with the earliest ",
              "estimate of each relation; use commitment = 'provided' to score the supplied ",
              "commitments", call. = FALSE)
    d$anchor_type <- "historical"
    d$delta <- d$delta_se <- d$anchor_year <- rep(NA_real_, n)
    status[] <- "no_scorable_estimate"
    usable <- evidence_rows(d)
    for (idx in split(seq_len(n), d$relation)) {
      valid <- idx[usable[idx]]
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
      share[idx] <- sum(w^2) / sum(w)^2
      anchor_id[idx] <- paste(sources, collapse = ";")
      status[idx] <- if (length(sources) > 1L) "pooled" else "resolved"
    }
  } else {
    if (!"delta" %in% names(d) || all(is.na(d$delta)))
      stop("commitment = 'provided' needs a delta column holding the commitments", call. = FALSE)
    if (!"delta_se" %in% names(d)) d$delta_se <- NA_real_
    d$anchor_type <- if ("anchor_type" %in% names(d)) blank_to_na(d$anchor_type) else NA_character_
    d$anchor_type[is.na(d$anchor_type)] <- "unspecified"
    types <- c("theory_derived", "prospective_empirical", "historical", "unspecified")
    if (any(!d$anchor_type %in% types))
      stop("Unrecognized anchor_type: ", paste(setdiff(unique(d$anchor_type), types),
                                               collapse = ", "),
           " (in row", if (sum(!d$anchor_type %in% types) > 1L) "s", " ",
           paste(utils::head(which(!d$anchor_type %in% types), 5L), collapse = ", "),
           if (sum(!d$anchor_type %in% types) > 5L) ", ...", "). Use one of ",
           paste(types, collapse = ", "), ", or leave the cell blank; see ?qtp_founders",
           call. = FALSE)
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
    reporting <- split(d$source_id, d$relation)
    ids <- split_ids(anchor_id)
    in_data <- vapply(seq_len(n), function(i) any(ids[[i]] %in% reporting[[d$relation[i]]]), logical(1))
    empirical <- in_data & d$anchor_type != "theory_derived" & !is.na(d$delta)
    share[empirical] <- 1 / lengths(ids)[empirical]
  }
  ids <- split_ids(anchor_id)
  d$anchor_id <- anchor_id
  d$anchor_tau_share <- share
  d$founder_status <- status
  d$ambiguous_founder <- tied
  d$same_source <- ifelse(is.na(anchor_id), NA, mapply(`%in%`, d$source_id, ids))
  if (commitment == "provided") d$same_source[is.na(anchor_id) & d$anchor_type == "theory_derived"] <- FALSE
  d$before_anchor <- d$year < d$anchor_year
  d$later <- d$year > d$anchor_year
  d
}

# Warn about supplied anchor IDs that match no source in the data, except
# the documented marker for external commitments ("external...").
check_anchor_ids <- function(anchor_id, anchor_type, source_id) {
  ids <- unique(unlist(split_ids(anchor_id[anchor_type != "theory_derived"])))
  unmatched <- setdiff(ids, source_id)
  unmatched <- unmatched[!grepl("^external", unmatched, ignore.case = TRUE)]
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

# Rows that count as tests of a commitment under a holdout policy. A row
# without a commitment never does.
holdout_rows <- function(d, holdout) {
  !is.na(d$delta) & switch(holdout,
         none = TRUE,
         source = !is.na(d$same_source) & !d$same_source & !(d$before_anchor %in% TRUE),
         later = !is.na(d$same_source) & !d$same_source & d$later %in% TRUE)
}

exclusion_levels <- c("no commitment", "unknown anchor", "founding source", "retrodiction",
                      "not after the commitment year")

# Counts of excluded rows by their first applicable reason.
exclusion_counts <- function(d) {
  reason <- rep(NA_character_, nrow(d))
  out <- !d$included
  conditions <- list(is.na(d$delta), is.na(d$same_source), d$same_source %in% TRUE,
                     d$before_anchor %in% TRUE, rep(TRUE, nrow(d)))
  for (k in seq_along(conditions)) {
    hit <- out & is.na(reason) & conditions[[k]]
    reason[hit] <- exclusion_levels[k]
  }
  counts <- table(factor(reason[out], exclusion_levels))
  stats::setNames(as.integer(counts), exclusion_levels)
}

format_counts <- function(counts) {
  counts <- counts[counts > 0L]
  if (!length(counts)) return("none")
  paste(counts, names(counts), collapse = ", ")
}

# Rows usable as evidence by the reference forecaster, the tau estimate and
# commitment = "earliest".
# A row repeated with identical values (for example, observations stacked
# once per theory version) counts once.
evidence_rows <- function(d) {
  key <- paste(d$relation, d$source_id, d$year, d$estimate, d$se, sep = "\r")
  !is.na(d$estimate) & !is.na(d$se) & !duplicated(key)
}

# One key per scored row: its observation (relation, source_id, year,
# estimate, se) and its commitment (theory_version, delta, delta_se,
# anchor_id). Scored rows that share a key copy one observation under one
# commitment, which qtp_diagnostics() counts as a repeated source. Copies of
# an observation stacked once per theory version differ in theory_version,
# so they do not share a key. NA for rows that are not scored.
copy_key_columns <- c("relation", "source_id", "year", "estimate", "se", "theory_version",
                      "delta", "delta_se", "anchor_id")

copy_key <- function(d) {
  cols <- intersect(copy_key_columns, names(d))
  key <- do.call(paste, c(unname(as.list(d[cols])), sep = "\r"))
  key[!(d$included %in% TRUE & !is.na(d$crps))] <- NA_character_
  key
}

# Columns of fit$rows that qtp() computes rather than reads from the data:
# those qtp_founders() derives (it reads delta, delta_se, anchor_id,
# anchor_type and anchor_year from the data with commitment = "provided"), the
# holdout flag, the qtp_hq() and qtp_accuracy() columns, tau, the
# reference forecast and the skill scores. A column the data supplies under
# one of these names is overwritten, so it is not an input column either.
# Copies of an observation differ in a computed column only when they differ
# in an input column.
computed_columns <- function() {
  c("anchor_tau_share", "founder_status", "ambiguous_founder", "same_source", "before_anchor",
    "later", "included", names(qtp_hq(0, 1, 0)), "tau", "tau_source", "commitment_sd",
    names(qtp_accuracy(0, 1, 0, tau = 0)), "ref_delta", "ref_delta_se", "ref_log_score", "ref_crps",
    "skill_log", "skill_crps")
}

# Columns among `columns` in which the copies of some observation under one
# commitment (rows sharing a copy_key()) differ. Those with the fewest
# distinct values among the copied rows come first (ties in data order): a
# version label has one value per version, a row ID or a note one per row.
copy_differences <- function(d, columns, key = copy_key(d)) {
  copied <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  if (!any(copied)) return(character())
  group <- match(key[copied], key[copied])
  n <- sum(copied)
  distinct <- vapply(columns, function(col) {
    x <- d[[col]]
    if (!is.null(dim(x))) return(0L)
    x <- x[copied]
    value <- match(x, x)
    # Keep one row per (group, value) pair: a group that still has two rows
    # holds two different values.
    pair <- !duplicated(as.double(group) * (n + 1) + value)
    if (anyDuplicated(group[pair])) sum(!duplicated(value)) else 0L
  }, integer(1))
  differs <- distinct > 0L
  columns[differs][order(distinct[differs])]
}

# The note added to the repeated-source issue when copies of an observation
# under one commitment differ in input columns: they may be theory versions
# stacked under a label column other than theory_version. The copy-key
# columns and the data columns mapped onto them (`mapped`, the column
# arguments of qtp()) are left out: the copies agree on them by definition,
# even where the raw values are written differently (0.3 and 0.1 + 0.2, or
# "0.22" and "0.220"). At most five columns are named.
stacking_hint <- function(d, mapped = character()) {
  cols <- copy_differences(d, setdiff(names(d), c(copy_key_columns, mapped, computed_columns())))
  if (!length(cols)) return("")
  shown <- paste0("'", utils::head(cols, 5L), "'", collapse = ", ")
  if (length(cols) > 5L) shown <- paste0(shown, " and ", length(cols) - 5L, " more")
  paste0(". Copies of one observation under one commitment differ in column",
         if (length(cols) > 1L) "s", " ", shown, ": if ",
         if (length(cols) > 1L) "one of them labels" else "it labels",
         " theory versions stacked in one data set, put the labels in a column named ",
         "theory_version, so that the copies are not counted as repeated sources")
}

#' Evaluate a research program's quantitative commitments
#'
#' The main entry point. Attaches a commitment to every observation
#' ([qtp_founders()]), decides which observations count as tests of it
#' (`holdout`), and scores them in two ways, described under Details.
#'
#' The two ways are:
#'
#' * **Prediction accuracy** ([qtp_accuracy()]): how close each commitment
#'   came to the observed effect, using proper scoring rules that account
#'   for sampling error, the commitment's uncertainty and between-study
#'   heterogeneity. With `reference = "cumulative"` each commitment is also
#'   compared with a reference forecaster that predicts every observation
#'   from a random-effects meta-analysis of the rows of its relation
#'   published in earlier years. Positive skill means the commitment
#'   predicted better than simply pooling the evidence available at the
#'   time.
#' * **Evidence against zero** ([qtp_hq()]): Witte's (2025)
#'   hypothesis-quality (HQ) scores (`hq_positive`, `hq_signed`), their
#'   variance-scaled forms from the original analysis scripts
#'   (`positive_scaled`, `signed_scaled`), which the TQ totals of
#'   [summary()][summary.qtp_fit] sum, and an informed Bayes factor. These
#'   measure support for the commitment over a zero effect. They mix
#'   accuracy with the size of the effect, so they are no measure of
#'   accuracy on their own, and are retained for reproducing earlier
#'   analyses.
#'
#' The commitment's predictive uncertainty (column `commitment_sd`)
#' combines `delta_se` with the commitment's share of the between-study
#' variance when it was copied from an estimate in the data (see
#' `anchor_tau_share` in [qtp_founders()]). The reference forecaster
#' assigns the same variance to the same single estimate, so neither forecaster
#' is favored by how heterogeneity is counted. A blank `delta_se` is an
#' error for most commitments; see "Missing commitment uncertainty" below.
#'
#' The skill standard errors, clustered by source (see [qtp_aggregate()]),
#' hold for the scored commitments only, and they assume that different
#' sources share no primary studies. A 95% interval from them says how
#' well these commitments forecast, not how well commitments of their kind
#' do. In a calculation with the layout of the TPB sheet of release 1.0.0, a known tau
#' and honest commitments, it missed the first in 4% of programs and the
#' second in 50% (`studies/skill-interval` in the package's repository). In a
#' simulation with an estimated tau, 5 to 35 relations and commitments whose
#' errors were normal, it missed the second in 5% to 80% of programs. The mean
#' over rows has no interval for commitments of their kind: none of the five
#' that were tested holds (`studies/sim16-new-commitments`).
#'
#' An easier question has an answer: are commitments of their kind too high or
#' too low on average? Take `f <- qtp_check(fit)$founder`, keep one row per
#' relation, and read the interval of `t.test(f$delta - f$source_mean)`. If it
#' lies above 0, they are too high. It needs commitments that were set
#' independently, with normal errors, and sources that report one relation
#' each. Then it missed in at most 6% of the programs of that simulation (5 or
#' more relations). With sources that report several relations it missed in up
#' to 74%, and with a few commitments far off to one side in up to 18%. An
#' average near 0 does not show that the single commitments are close.
#'
#' If effects are skewed or have extreme values, use the interval of the CRPS
#' skill and not that of the log skill. In a simulation with 10 to 40 rows per
#' relation the interval of the log skill missed in up to 23% of programs, and
#' that of the CRPS skill in up to 9%, and in 8% or less except when a tenth of the
#' studies came from a second population. For a commitment close to
#' the truth both intervals are too wide, so they hide a part of its advantage
#' (`studies/sim17-distributions`).
#'
#' The interval speaks about the published record. It does not say what the
#' skill would be if all studies that were done had been published. Read that way it missed in up to 100% of simulated programs.
#' With very strong selection (one in 20 nonsignificant results published) it
#' missed in up to 15% for the published record as well. Selection moves the
#' skill in two directions. When half or more of the nonsignificant results are
#' published, a right commitment can look better than on the complete record,
#' if there are few later studies and the true effect is near 0. When one in
#' five or fewer is published and there are 10 or more later studies, it nearly
#' always looks worse (`studies/sim15-selection`).
#'
#' Each row is scored as a separate forecast. `ref_delta_se` treats the
#' earlier rows as independent. The clustered standard errors allow for
#' several rows of one source, but not for primary studies that different
#' sources share. When the rows are meta-analyses that pool the same studies,
#' coverage is too high and the standard errors of the skill can be too
#' small. If the primary samples are known, use [qtp_reviews()].
#'
#' For study-level data, where each
#' review is scored on the samples it did not pool, see [qtp_reviews()];
#' [qtp_progress()] gives unconditional tests of estimated checkpoints.
#'
#' @section Relations with few rows:
#' With `tau = "relation"` the spread of a relation is estimated from its own
#' rows. That needs enough rows. Two simulations, with rules fixed before
#' they ran, showed how many (`studies/sim5-fitted-tau` and
#' `studies/sim6-tau-by-size` in the package's repository):
#' * **20 rows**: the 95% intervals were calibrated in all 56 conditions.
#' * **10 rows**: in 55 of 56, and the last was too close to call.
#' * **5 rows**: in 23 of 56.
#' * **2 or 3 rows**: in none. When the commitment was an estimate from the
#'   same relation, the intervals contained every later estimate, even if
#'   the commitment was wrong. When it came from a theory, they could contain
#'   far too few (77% in the worst condition).
#'
#' The simulated estimates were normal, with an average tau of at most .15
#' and no selective publication. A later simulation with 10 to 40 rows per
#' relation tried other effects and wrong SEs (`studies/sim17-distributions`).
#' The 95% intervals of a right commitment contained
#' * 93% to 96% of the estimates with heavy tails, skewed effects, two
#'   populations of studies (30% and 70%), gross errors in 2% of the rows, or
#'   SEs that were too small in half of the studies;
#' * 91% to 94% when a tenth of the studies came from a second population;
#' * 92% to 95% when all SEs were half as large as they should be, because the
#'   estimated tau takes up most of the error;
#' * 99% when the SEs were too large and tau was 0.
#'
#' The coverage of the 50% intervals depends on the shape of the effects (42%
#' to 63%). Selective publication is described in `studies/sim15-selection`.
#'
#' What this means for reading a fit:
#' * **Coverage.** Do not read 95% coverage in a small relation as support for
#'   its commitment. Even at 10 or 20 rows coverage is lenient towards a
#'   commitment that comes from the same relation, because its misses widen
#'   the estimated spread. When such a value was .10 too high (tau .05), 88%
#'   and 84% of the later estimates fell inside, against 78% and 77% with the
#'   true tau.
#' * **Skill.** The comparison with the running meta-analysis is off too. The
#'   mean error of the CRPS skill was .006 with 2 rows, .004 with 3 and .001
#'   with 10 or 20. Whether its 95% interval excluded zero differed from the
#'   result with the true tau in up to 34% of programs with 3 rows, and in up
#'   to 10% with 10.
#' * **`tau = "prequential"`** was calibrated in 11 of 56 conditions with 10
#'   rows and in 16 of 56 with 20, mostly because its intervals were too
#'   narrow. The tau of a few earlier studies is taken as known. This does
#'   most harm where that tau is estimated as 0: with a true tau of .25 and 4
#'   to 9 earlier studies, the 95% intervals of the reference then held .54
#'   of the results, against .89 where it was above 0. Use this setting to
#'   show results that no later evidence has touched, not to judge
#'   calibration. Quantiles of a *t* distribution are no general repair
#'   (`studies/reference-forms`). With this setting read the CRPS skill and
#'   not the log skill. When only a few earlier studies exist, the log skill
#'   can make a wrong exact commitment look much worse than it is. A
#'   commitment with an SD of its own, such as a first estimate or a review,
#'   often looks better than it is (`studies/few-earlier-studies`).
#' * **One tau shared by all relations** is not a safe way out. It did better
#'   when tau was unrelated to the number of rows, but still failed in many
#'   conditions with 2 or 3 rows. When small relations varied less or more
#'   than large ones, between 56% and 100% of the estimates in small
#'   relations fell inside their 95% intervals.
#'
#' If you know the spread from other work, supply it as `tau`.
#'
#' @section Missing commitment uncertainty:
#' Enter `delta_se = 0` for an exact prediction. A blank `delta_se` is
#' read in one of two ways, by the commitment of the row:
#' * *A scored row whose commitment is neither theory-derived nor copied
#'   from an estimate in the data* (`anchor_type` other than
#'   `"theory_derived"`, and `anchor_tau_share` 0, for example an empirical
#'   benchmark from outside the data): `qtp()` stops with an error that
#'   names the rows. Before 2026-12-19 the blank was read as 0, so the
#'   commitment was scored as exact, with only a line among the issues.
#' * *Every other row*: as before. A theory-derived commitment is scored as
#'   exact. A commitment copied from an estimate in the data keeps its
#'   share of \eqn{\tau^2}, and only the stated SE counts as 0. In both
#'   cases the issue line says so and no Bayes factor is computed. Rows
#'   without a commitment, or that are not scored, are never affected.
#'
#' **Evidence (test SCO-016).** A simulation whose decision rule was frozen
#' before it ran scored simulated programs whose commitments had a true
#' but unstated SD *u*, once with the blank read as 0 and once with `u`
#' stated. The test and its report are in the source repository, under
#' `studies/sim3-defaults/` (report section `SCO-016` in
#' `report/sections/`); every number below comes from there. In 48,000
#' programs (6 or 12 relations over 6 periods, study-level sheets with
#' commitments from outside the data, `holdout = "later"`), reading the
#' blank as 0 changed the program's accuracy label in .061 of programs at
#' *u* = .05, .22 at *u* = .10 and .42 at *u* = .20 (all scenarios; .081,
#' .28 and .52 when only empirical benchmarks were scored), against the
#' register's limit of .02. The 95% coverage in the scenarios that aim at
#' .95 fell to about .93, .87 and .72. The sign of mean skill changed in
#' fewer than .01 of programs. The run shows that the silent 0 distorts the
#' scores; it does not choose between an error and a warning. The error
#' was chosen so that an unstated uncertainty is never read as 0, as with
#' the `tau` of [qtp_compare()].
#'
#' Not tested: commitments copied from an estimate in the data (the layout
#' of the bundled TPB sheet), sheets in which some `delta_se` cells are
#' stated and others blank, *u* above .20, and the [qtp_reviews()] path.
#' For these rows the former reading stays. Theory-derived commitments
#' were among the simulated programs, and the silent 0 distorted their
#' scores as well, but the test's rule was written for the other
#' commitments and does not settle whether the error should cover them.
#'
#' @param data An effect-level data frame; see [qtp_prepare()] and
#'   [qtp_template()]. Two optional columns name the scale of the estimate
#'   (`metric`) and of its SE (`se_metric`); `qtp()` stops when a relation mixes
#'   scales. A blank `metric` is read as that of the relation's other rows, and
#'   an issue names these rows.
#' @param commitment Where commitments come from: `"provided"` (the `delta`
#'   column) or `"earliest"` (the first estimate of each relation). Required.
#' @param holdout Which observations are scored. `"source"` (default)
#'   excludes rows from the commitment's own source, rows whose commitment has
#'   no known source (a blank `anchor_id`, unless the commitment is
#'   theory-derived), and rows published before the commitment
#'   (retrodictions). `"later"` additionally requires publication after the
#'   commitment's `anchor_year`. `"none"` scores every row, including
#'   founding rows scored against themselves. Rows without a commitment are
#'   never scored. With `commitment = "provided"`, a row counts as a
#'   retrodiction only when its commitment has an `anchor_year`. A
#'   commitment with a blank `anchor_year` (a theory-derived value, or one
#'   with an `anchor_id`) is scored on every row of its relation from other
#'   sources, including rows published before it; an issue line counts
#'   these rows. Record `anchor_year` to exclude them. A row is dated by its
#'   publication year. A meta-analysis published after a commitment can still
#'   pool only studies that are older than the commitment. So neither
#'   `"source"` nor `"later"` shows that the data behind a meta-analytic row
#'   are new. If the primary samples are known, use [qtp_reviews()], which
#'   dates each sample and each review's search.
#' @param evidence Which evidence-against-zero series appear in summaries:
#'   `"both"` (default), `"signed"` (Witte's HQ and its variance-scaled
#'   forms) or `"bayes"` (the informed Bayes factor).
#' @param tau Between-study SD of true effects, used by the predictive
#'   distributions of both the commitments and the reference forecaster.
#'   `"relation"` (default) estimates one value per relation with
#'   [qtp_tau()] from all its rows with usable estimates, whatever the
#'   holdout policy. Both forecasters then share a stable spread, but the
#'   estimate uses evidence published after the forecast, so the scores are
#'   not strictly prequential. `"prequential"` estimates it for each row
#'   from the rows of its relation published in strictly earlier years, so
#'   no forecast uses later evidence; estimates from few earlier rows are
#'   noisy, and an estimate of 0 makes both forecasters overconfident,
#'   which the log score punishes heavily. The default is not reliable for
#'   relations with fewer than 10 rows, and `"prequential"` seldom gave
#'   calibrated intervals at any size tested; see "Relations with few rows".
#'   Either way, a relation with too few rows uses the median of the other relations' estimates, or 0 when
#'   there is none; column `tau_source` and the fit's issues report these
#'   fallbacks. Or a nonnegative number, or a named vector with one value
#'   per relation.
#' @param reference `"cumulative"` (default) or `"none"`; see above.
#' @param ties Handling of tied earliest estimates; see [qtp_founders()].
#' @param alpha,beta Wald error probabilities for the HQ scores.
#' @param relation,year,effect,se,source,delta,delta_se Names of the
#'   columns of `data` that hold the relation, the publication year, the
#'   effect estimate, its sampling standard error, the source ID, the
#'   commitment and its uncertainty. Each may be given as a string
#'   (`effect = "r"`), as a variable holding a string, or as a bare name
#'   (`effect = r`). A variable holding a name takes precedence over a
#'   column with the variable's own name.
#' @section Columns of `rows`:
#' `fit$rows` holds one row per row of `data`, with the columns of `data`
#' and the ones below. A column of `data` with one of these names is
#' overwritten, except those marked "read".
#'
#' * **Commitment** (from [qtp_founders()]; with `commitment = "provided"`
#'   the first five are read from the data): `delta`, the committed value;
#'   `delta_se`, its stated uncertainty; `anchor_id`, the source or sources
#'   it comes from; `anchor_year`, their year; `anchor_type`, the kind of
#'   commitment; `anchor_tau_share`, the share of \eqn{\tau^2} added to the
#'   commitment's variance: with `commitment = "earliest"`,
#'   \eqn{\sum w^2 / (\sum w)^2} over the pooled founding estimates with
#'   weights \eqn{w = 1/se^2}, which is 1 for a single estimate; with
#'   `"provided"`, 1/k for a commitment that is not theory-derived and names
#'   k source IDs, at least one of which reports the relation in the data;
#'   otherwise 0 (see [qtp_founders()]).
#' * **Status and holdout**: `founder_status` (`"provided"`,
#'   `"no_commitment"` or `"unknown_anchor"`; with
#'   `commitment = "earliest"`, `"resolved"`, `"pooled"`, `"tied"` or
#'   `"no_scorable_estimate"`); `ambiguous_founder`, `TRUE` for tied
#'   earliest estimates; `same_source`, whether the row comes from the
#'   commitment's own source (`NA` when that source is unknown);
#'   `before_anchor` and `later`, whether the row's year is before or
#'   after `anchor_year`; and `included`, whether the row counts as a test
#'   of its commitment under `holdout`.
#' * **Accuracy**: `signed_error` (`estimate - delta`), `absolute_error`;
#'   `tau`, the between-study SD used for the row, and `tau_source`
#'   (`"relation"`, `"other relations"`, `"none (0)"` or `"supplied"`);
#'   `commitment_sd`, the commitment's predictive SD; and the columns of
#'   [qtp_accuracy()]: `pred_sd`, `z`, `pit`, `log_score`, `crps`,
#'   `covered_50`, `covered_80` and `covered_95`.
#' * **Reference and skill**: `ref_delta` and `ref_delta_se`, the pooled
#'   estimate of the relation's rows from earlier years and its SE;
#'   `ref_log_score` and `ref_crps`, its scores; `skill_log`
#'   (`log_score - ref_log_score`) and `skill_crps` (`ref_crps - crps`).
#'   All six are `NA` without earlier evidence.
#' * **Evidence against zero** (from [qtp_hq()]): `log_lr`, `hq_positive`,
#'   `hq_signed`, `log_bf`, `positive_scaled`, `signed_scaled`, `bf_scaled`
#'   and `bf_misleading`.
#'
#' Scores are computed for every row that has an estimate, an SE and a
#' commitment. The program's figures use the rows with `included` equal to
#' `TRUE`, so select those (and a non-missing `crps`) before you summarize
#' a column yourself.
#'
#' These names and their meaning stay the same in all versions 1.x. Later
#' versions may add columns, so address columns by name.
#' @return An object of class `qtp_fit`: a list holding `rows` (the data
#'   with commitments, inclusion flags and all scores; see "Columns of
#'   `rows`") and the settings `commitment`, `holdout`, `evidence`, `tau`,
#'   `reference`, `ties`, `alpha` and `beta`, and `issues`, the texts of
#'   the points to review.
#'   Use [summary()][summary.qtp_fit], [qtp_aggregate()],
#'   [qtp_trajectory()], [qtp_diagnostics()], [qtp_sensitivity()] and
#'   [plot()][plot.qtp_fit] on it.
#' @family program
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
#' fit
#' summary(fit)
#' @export
qtp <- function(data, commitment, holdout = c("source", "later", "none"),
                evidence = c("both", "signed", "bayes"), tau = "relation",
                reference = c("cumulative", "none"), ties = c("pool", "drop"),
                alpha = .05, beta = .05, relation = "relation", year = "year",
                effect = "estimate", se = "se", source = "source_id", delta = "delta",
                delta_se = "delta_se") {
  if (missing(commitment))
    stop("Choose commitment = 'provided' to score the commitments in the delta column, ",
         "or commitment = 'earliest' to use the first estimate of each relation", call. = FALSE)
  if (!is.data.frame(data)) stop("data must be a data frame", call. = FALSE)
  env <- parent.frame()
  columns <- list(relation = substitute(relation), year = substitute(year),
                  effect = substitute(effect), se = substitute(se), source = substitute(source),
                  delta = substitute(delta), delta_se = substitute(delta_se))
  columns <- Map(function(expr, label) column_arg(expr, env, data, label), columns, names(columns))
  commitment <- match.arg(commitment, c("provided", "earliest"))
  holdout <- match.arg(holdout)
  evidence <- match.arg(evidence)
  reference <- match.arg(reference)
  ties <- match.arg(ties)
  check_error_rates(alpha, beta)
  d <- do.call(qtp_prepare, c(list(data), columns))
  d <- qtp_founders(d, commitment, ties)
  for (key in intersect(c("metric", "se_metric"), names(d))) d[[key]] <- blank_to_na(d[[key]])
  check_metrics(d)
  d$included <- holdout_rows(d, holdout)
  if (!any(d$included & !is.na(d$estimate) & !is.na(d$se)))
    stop(no_rows_message(d, holdout), call. = FALSE)
  stop_blank_commitment_se(blank_commitment_se_rows(d))
  s <- qtp_hq(d$estimate, d$se, d$delta, d$delta_se, alpha, beta)
  d[names(s)] <- s
  usable <- evidence_rows(d)
  tau_values <- resolve_tau(tau, d, usable)
  d$tau <- tau_values$tau
  d$tau_source <- tau_values$source
  stated <- ifelse(is.na(d$delta_se), 0, d$delta_se)
  d$commitment_sd <- ifelse(is.na(d$delta), NA_real_, sqrt(stated^2 + d$anchor_tau_share * d$tau^2))
  a <- qtp_accuracy(d$estimate, d$se, d$delta, d$commitment_sd, d$tau)
  d[names(a)] <- a
  d$ref_delta <- d$ref_delta_se <- d$ref_log_score <- d$ref_crps <- NA_real_
  if (reference == "cumulative") {
    ref <- reference_forecast(d$year, d$estimate, d$se, d$relation, d$tau, usable)
    d[names(ref)] <- ref
    r <- qtp_accuracy(d$estimate, d$se, d$ref_delta, d$ref_delta_se, d$tau)
    d$ref_log_score <- r$log_score
    d$ref_crps <- r$crps
  }
  d$skill_log <- d$log_score - d$ref_log_score
  d$skill_crps <- d$ref_crps - d$crps
  fit <- structure(list(rows = d, commitment = commitment, holdout = holdout, evidence = evidence,
                        tau = tau, reference = reference, ties = ties, alpha = alpha,
                        beta = beta), class = "qtp_fit")
  fit$issues <- fit_issues(fit, mapped = unlist(columns, use.names = FALSE))
  if (length(fit$issues))
    warning("qtp() found ", length(fit$issues), " issue(s) to review (see qtp_diagnostics(fit)):\n",
            paste0("* ", fit$issues, collapse = "\n"), call. = FALSE)
  fit
}

# Stops when an effect and its SE, or the effects or SEs of one relation, are
# labeled with different scales. Labels are compared as written, because case
# can tell two statistics apart (r and the multiple R, d and the raw D).
check_metrics <- function(d, label = "row") {
  none <- rep(NA_character_, nrow(d))
  if (!"metric" %in% names(d)) d$metric <- none
  if (!"se_metric" %in% names(d)) d$se_metric <- none
  # `alike`: what same_metric_advice() says about each set of labels
  advice <- function(alike) if (all(nzchar(alike))) alike[1L] else
    ". Put them on one scale before scoring (for correlations, Fisher z; see qtp_fisher_z())"
  scales_disagree <- function(rows, effect, shown = effect) {
    error <- d$se_metric[rows]
    stop("Effect and SE scales disagree (metric and se_metric): ",
         describe_rows(rows, paste(shown, "and", error), label),
         advice(vapply(seq_along(rows), function(i) same_metric_advice(c(effect[i], error[i])), "")),
         call. = FALSE)
  }
  rows <- which(d$metric != d$se_metric)
  if (length(rows)) scales_disagree(rows, d$metric[rows])
  one_scale <- function(x, what) {
    labels <- lapply(split(x, d$relation), function(v) unique(stats::na.omit(v)))
    mixed <- names(labels)[lengths(labels) > 1L]
    if (!length(mixed)) return(labels)
    rows <- which(d$relation == mixed[1L] & !is.na(x))
    stop("Multiple ", what, " metrics within a relation: '", mixed[1L], "' has ",
         describe_rows(rows, x[rows], label),
         if (length(mixed) > 1L) paste0(" (", length(mixed) - 1L, " more relation(s) mix metrics)"),
         advice(same_metric_advice(labels[[mixed[1L]]])), call. = FALSE)
  }
  labels <- one_scale(d$metric, "effect")
  # A blank metric is that of the other rows of the relation
  stated <- vapply(labels, function(v) if (length(v)) v else NA_character_, "")[as.character(d$relation)]
  rows <- which(is.na(d$metric) & stated != d$se_metric)
  if (length(rows)) scales_disagree(rows, stated[rows], paste0("(blank, the relation has ", stated[rows], ")"))
  one_scale(d$se_metric, "SE")
  invisible()
}

# Rows whose blank delta_se is not read as 0 (test SCO-016 of
# studies/sim3-defaults): scored rows (included, with an estimate, an SE
# and a commitment) whose commitment is not theory-derived and carries no
# share of tau, that is, was not copied from an estimate in the data
# (anchor_tau_share 0). Theory-derived commitments and commitments copied
# from the data keep the former reading (stated SE 0).
blank_commitment_se_rows <- function(d) {
  n <- nrow(d)
  type <- if ("anchor_type" %in% names(d)) d$anchor_type else rep(NA_character_, n)
  share <- if ("anchor_tau_share" %in% names(d)) d$anchor_tau_share else rep(NA_real_, n)
  delta_se <- if ("delta_se" %in% names(d)) d$delta_se else rep(NA_real_, n)
  scored <- d$included %in% TRUE & !is.na(d$estimate) & !is.na(d$se) & !is.na(d$delta)
  which(scored & is.na(delta_se) & !(type %in% "theory_derived") & share %in% 0)
}

stop_blank_commitment_se <- function(rows) {
  if (!length(rows)) return(invisible())
  stop(length(rows), " scored row(s) have a blank delta_se, but their commitment is neither ",
       "theory-derived nor copied from an estimate in the data (anchor_tau_share 0): row(s) ",
       list_items(rows, 20L), ". A blank is not read as an exact prediction. Enter the ",
       "commitment's uncertainty (SD) in delta_se, or enter delta_se = 0 to assert an exact ",
       "value (see ?qtp).", call. = FALSE)
}

no_rows_message <- function(d, holdout) {
  ex <- exclusion_counts(d)
  lacking <- sum(d$included & (is.na(d$estimate) | is.na(d$se)))
  # Why rows have no commitment: a blank delta ("provided"), or first
  # estimates that are tied or missing ("earliest").
  status <- d$founder_status[is.na(d$delta)]
  # Pooling the ties helps only when it leaves an estimate to score.
  poolable <- "tied" %in% status && {
    p <- qtp_founders(d[d$founder_status %in% "tied", , drop = FALSE], "earliest", "pool")
    any(holdout_rows(p, holdout) & !is.na(p$estimate) & !is.na(p$se))
  }
  advice <- c(
    if ("no_commitment" %in% status)
      "fill in delta (commitment = 'provided') or use commitment = 'earliest'",
    if ("tied" %in% status)
      paste0(if (poolable) "use ties = 'pool' or ", "supply commitments (commitment = ",
             "'provided'), because the earliest estimates are tied",
             if (!poolable) " and there are no later ones from other sources to score"),
    if ("no_scorable_estimate" %in% status)
      paste("supply estimate and se in each relation (its first estimate becomes the commitment,",
            "and estimates from other sources are scored against it)"),
    if (ex[["unknown anchor"]] > 0L)
      paste("supply anchor_id (give commitments not taken from these data a distinct ID such as",
            "'external') or mark theory-derived commitments with anchor_type = 'theory_derived'"),
    if (ex[["not after the commitment year"]] > 0L)
      "supply anchor_year for each commitment or use holdout = 'source'",
    if (ex[["founding source"]] + ex[["retrodiction"]] > 0L)
      paste0(if (ex[["retrodiction"]] > 0L) "check anchor_year (a row published before it is a retrodiction) or ",
             "use holdout = 'none' to score founding rows and retrodictions anyway"),
    if (lacking > 0L) "supply estimate and se for the included rows")
  paste0("No observation can be scored with holdout = '", holdout, "'. Excluded rows: ",
         format_counts(ex), if (lacking) paste0("; included rows lacking an estimate or SE: ", lacking),
         ". To score rows, ", paste(advice, collapse = "; "), ".")
}

# Per-row tau from the relation's own rows selected by `keep`, falling back
# to the median over other relations, then to 0.
tau_from <- function(keep, d, rows) {
  est <- if (any(keep)) qtp_tau(d$estimate[keep], d$se[keep], d$relation[keep]) else numeric()
  own <- unname(est[d$relation[rows]])
  pooled <- if (any(!is.na(est))) stats::median(est, na.rm = TRUE) else NA_real_
  list(tau = ifelse(!is.na(own), own, if (is.na(pooled)) 0 else pooled),
       source = ifelse(!is.na(own), "relation", if (is.na(pooled)) "none (0)" else "other relations"))
}

resolve_tau <- function(tau, d, evidence) {
  n <- nrow(d)
  if (is.character(tau)) {
    if (length(tau) != 1L || !tau %in% c("prequential", "relation"))
      stop("tau must be 'prequential', 'relation' or nonnegative numbers", call. = FALSE)
    if (tau == "relation") return(tau_from(evidence, d, seq_len(n)))
    value <- numeric(n)
    source <- character(n)
    for (y in unique(d$year)) {
      rows <- which(d$year == y)
      r <- tau_from(evidence & d$year < y, d, rows)
      value[rows] <- r$tau
      source[rows] <- r$source
    }
    return(list(tau = value, source = source))
  }
  if (is.numeric(tau) && anyNA(tau) && !is.null(names(tau))) {
    absent <- names(tau)[is.na(tau)]
    stop("tau is missing for ", length(absent), " relation(s) (", paste(utils::head(absent, 5L), collapse = ", "),
         if (length(absent) > 5L) ", ...", "); supply values or use tau = 'relation'", call. = FALSE)
  }
  if (!is.numeric(tau) || !length(tau) || any(!is.finite(tau)) || any(tau < 0))
    stop("tau must be 'prequential', 'relation' or nonnegative numbers", call. = FALSE)
  tau <- stats::setNames(as.vector(tau), names(tau))
  if (length(tau) == 1L) {
    nm <- names(tau)
    # "all" is the name qtp_tau() gives one pooled value; it is meant for every relation.
    if (!is.null(nm) && !is.na(nm) && nzchar(nm) && nm != "all" && !all(unique(d$relation) %in% nm))
      warning("tau has one value, named '", nm, "'",
              if (!nm %in% d$relation) ", which matches no relation in the data",
              "; it is applied to every relation. Give one named value per relation ",
              "to set them separately.", call. = FALSE)
    return(list(tau = rep(unname(tau), n), source = rep("supplied", n)))
  }
  if (is.null(names(tau)) || !all(unique(d$relation) %in% names(tau)))
    stop("A tau vector needs one named value per relation",
         if (!is.null(names(tau))) {
           absent <- setdiff(unique(d$relation), names(tau))
           paste0(" (no value for ", paste(utils::head(absent, 5L), collapse = ", "),
                  if (length(absent) > 5L) paste0(" and ", length(absent) - 5L, " more"), ")")
         }, call. = FALSE)
  list(tau = unname(tau[d$relation]), source = rep("supplied", n))
}

# `mapped`: the data columns named by qtp()'s column arguments (see
# stacking_hint()).
fit_issues <- function(fit, mapped = character()) {
  d <- fit$rows
  inc <- d$included
  scored <- inc & !is.na(d$crps)
  diag <- qtp_diagnostics(fit)
  ex <- exclusion_counts(d)
  add <- function(condition, text) if (isTRUE(condition)) issues <<- c(issues, text)
  metric <- if ("metric" %in% names(d)) fill_metric(d$metric, d$relation) else rep(NA_character_, nrow(d))
  provided <- fit$commitment == "provided"
  # A theory states one value per relation (and version); several are often a
  # typing error or a column that the spreadsheet filled down
  several <- if (provided) {
    unit <- if ("theory_version" %in% names(d)) ifelse(is.na(blank_to_na(d$theory_version)), d$relation,
                                                       paste0(d$relation, ", version ", d$theory_version)) else d$relation
    values <- lapply(split(d$delta, unit), function(v) sort(unique(signif(v[!is.na(v)], 12L))))
    values[lengths(values) > 1L]
  }
  issues <- c(character(), outside_r_issue(d$estimate, metric, d$source_id, "estimate(s)"),
              if (provided) outside_r_issue(d$delta, metric, d$relation, "commitment(s)"),
              odd_year_issue(d$year, d$source_id, "year"),
              if (provided) odd_year_issue(d$anchor_year, d$relation, "anchor_year", beside = d$year),
              if ("metric" %in% names(d)) blank_metric_issue(d$metric, d$relation, d$source_id, "row(s)"),
              if (length(several)) paste0(
                length(several), " relation(s) have several commitments; check for a typing error or a ",
                "column that the spreadsheet filled down, or, if they are versions of a theory, name them ",
                "in a column theory_version: ",
                list_items(sprintf("'%s' (%d values, %s)", names(several), lengths(several),
                                   vapply(several, function(v) paste(format_apart(min(v), max(v)), collapse = " to "), "")))))
  tied <- sum(diag$founder_status == "tied")
  add(tied > 0L, paste0(tied, " relation(s) have tied earliest estimates and no commitment ",
                        "(use ties = 'pool' or supply commitments)"))
  untied <- sum(is.na(d$delta) & !d$ambiguous_founder)
  add(untied > 0L, paste0(untied, " row(s) have no commitment",
                          if (fit$commitment == "provided") " (blank delta)" else " (no scorable estimate in their relation)",
                          " and were not scored"))
  add(ex[["unknown anchor"]] > 0L, paste0(ex[["unknown anchor"]], " row(s) whose commitment has no ",
      "known source (anchor_id) were excluded; see ?qtp_founders"))
  add(ex[["retrodiction"]] > 0L, paste0(ex[["retrodiction"]],
      " row(s) published before their commitment were excluded as retrodictions"))
  undated <- if (fit$commitment == "provided" && fit$holdout != "none")
    sum(scored & !is.na(d$delta) & is.na(d$anchor_year)) else 0L
  add(undated > 0L, paste0(undated, " scored row(s) have a commitment without anchor_year, so rows ",
      "published before it could not be excluded as retrodictions (record anchor_year to exclude them)"))
  add(ex[["not after the commitment year"]] > 0L, paste0(ex[["not after the commitment year"]],
      " row(s) not published after their commitment's anchor_year (or with none) were excluded by holdout = 'later'"))
  add(fit$holdout == "none" && any(inc & d$same_source %in% TRUE), paste0(sum(inc & d$same_source %in% TRUE),
      " row(s) are scored against their own founding source"))
  lacking <- sum(inc & is.na(d$crps))
  add(lacking > 0L, paste0(lacking, " included row(s) lack an estimate or SE and have no score"))
  few <- diag$scored > 0L & diag$scored_sources < 2L
  add(any(few), paste0(sum(few), " relation(s) are scored on fewer than two independent sources"))
  borrowed <- sum(scored & d$tau_source == "other relations")
  add(borrowed > 0L, paste0("tau was taken from other relations for ", borrowed, " scored row(s) whose ",
      "relation had fewer than two ", if (identical(fit$tau, "prequential")) "earlier " else "", "estimates"))
  zero <- sum(scored & d$tau_source == "none (0)")
  add(zero > 0L, paste0("tau could not be estimated for ", zero, " scored row(s) and was set to 0, so ",
      "their predictive intervals ignore heterogeneity; supply tau to override"))
  add(any(diag$converted_rows_to_review > 0L, na.rm = TRUE), paste0(sum(diag$converted_rows_to_review, na.rm = TRUE),
      " scored row(s) were converted from d/g/OR; check that their SEs were converted too (mark checked rows with se_checked = TRUE)"))
  dependent <- diag$repeated_source | diag$known_overlap %in% TRUE
  add(any(dependent), paste0(sum(dependent), " relation(s) contain repeated sources or shared ",
      "primary studies; scores are not independent", stacking_hint(d, mapped)))
  add(any(inc & d$delta %in% 0), paste0(sum(inc & d$delta %in% 0),
      " scored row(s) have delta = 0, so their evidence-against-zero scores are 0 by construction"))
  blank <- sum(scored & is.na(d$delta_se))
  add(blank > 0L, paste0(blank, " scored row(s) have a blank delta_se: the accuracy scores read the ",
      "stated SE as 0 (a theory-derived commitment is scored as exact; one copied from an estimate ",
      "in the data keeps its share of tau^2) and no Bayes factor was computed (enter delta_se = 0 ",
      "for exact predictions)"))
  if (fit$evidence != "signed")
    add(any(inc & d$bf_misleading %in% TRUE), paste0(sum(inc & d$bf_misleading %in% TRUE),
        " scored row(s) have a Bayes factor favoring delta although the estimate is closer to zero (column bf_misleading)"))
  issues
}

#' Summarize a fit by program, relation, year or any column
#'
#' Aggregates the rows of a fit. `rows` counts all rows, `included` those
#' that count as tests of a commitment (see `holdout` in [qtp()]) and
#' `sources` their distinct sources. Accuracy columns: `accuracy_n` scored
#' rows (included rows with an estimate and SE) from `scored_sources`
#' sources, `mean_absolute_error`, `mean_z` (bias in predictive-SD units),
#' `mean_z2` (about 1 when the stated uncertainty is honest),
#' `coverage_95`, `mean_crps` (lower is better) and `mean_log_score`. Skill
#' columns compare the commitments with the reference forecaster on the
#' `skill_n` rows that have earlier evidence, from `skill_sources` sources:
#' `skill_log` (mean log-score difference; positive favors the
#' commitments) and `skill_crps` (mean CRPS reduction), each with a
#' standard error clustered by source, which is unreliable with few
#' sources and is about the scored commitments only, not about others of
#' their kind (see [qtp()]). Evidence-against-zero columns: `signed_scored`, `signed_total`
#' (variance-scaled signed TQ), `bayes_scored` and `bayes_total` (sum of
#' variance-scaled log Bayes factors, a descriptive index rather than a
#' Bayes factor). `skill_log_se` and `skill_crps_se` are the standard
#' errors named above, and `anchor_type` lists the kinds of commitment in
#' the group.
#'
#' If several theory versions are stacked in one fit, the program row pools
#' the rows of all versions. Means are averages over these rows, so a version
#' with more scored rows weighs more. The counts and the totals (`accuracy_n`,
#' `skill_n`, `signed_total`, `bayes_total`) add over the versions. Use
#' `by = "theory_version"` for one row per version, or [qtp_versions()] to
#' compare versions on the same observations.
#'
#' @section Comparing two programs:
#' The means above compare forecasts of the same studies. If two programs were
#' tested on different studies, the means also differ because one field has
#' noisier studies. Then compare the squared errors of the later means, without
#' their noise. Both programs must use the same effect scale.
#' ```
#' f <- qtp_check(fit)$founder
#' f <- f[!is.na(f$source_lo), ]
#' se <- (f$source_hi - f$source_lo) / (2 * qt(.975, f$sources - 1))
#' mean((f$delta - f$source_mean)^2 - se^2)
#' ```
#' Lower is better. A value below 0 means that no miss shows.
#' * **It needs many later sources in both programs.** In four examples with 6
#'   relations per program, one program was right and the other off by .05. If
#'   one or both had only 3 later studies per relation, the right one came
#'   first in .56 to .72 of simulated pairs. With 10 it was .76 to .94, and
#'   with 20 .91 to .99 (`studies/stated-sds-together`).
#' * **Report how many relations are left** (`nrow(f)`). Relations with later
#'   estimates from fewer than 3 sources are left out. A relation with several
#'   commitments counts several times.
#' * **Use the CRPS minus the value that the forecast expects**
#'   (`pred_sd / sqrt(pi)`) only if you trust every predictive SD. SDs that are
#'   too wide make it look better, whether through tau, the SEs or the stated
#'   SD.
#'
#' @param fit A `qtp_fit`.
#' @param by `"program"` for one row, or the name of any column of
#'   `fit$rows` (for example `"relation"`, `"year"` or `"theory_version"`).
#'   Rows with a missing value form the group `"<NA>"`.
#' @return A data frame with one row per group.
#' @family program
#' @examples
#' set.seed(1)
#' fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#' qtp_aggregate(fit)
#' qtp_aggregate(fit, by = "year")[1:3, c("group", "scored_sources", "mean_crps")]
#' @export
qtp_aggregate <- function(fit, by = "program") {
  check_fit(fit)
  d <- fit$rows
  if (!is.character(by) || length(by) != 1L || is.na(by)) stop("by must be a single string", call. = FALSE)
  groups <- if (by == "program") list(program = seq_len(nrow(d))) else {
    if (!by %in% names(d)) stop("Column '", by, "' not found in fit$rows", moderator_hint(fit, by), call. = FALSE)
    key <- as.character(d[[by]])
    key[is.na(key)] <- "<NA>"
    split(seq_len(nrow(d)), key)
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
                    accuracy_n = nrow(acc), scored_sources = length(unique(acc$source_id)),
                    mean_absolute_error = mean_or_na(acc$absolute_error),
                    mean_z = mean_or_na(acc$z), mean_z2 = mean_or_na(acc$z^2),
                    coverage_95 = mean_or_na(acc$covered_95), mean_crps = mean_or_na(acc$crps),
                    mean_log_score = mean_or_na(acc$log_score),
                    skill_n = sum(!is.na(x$skill_log)),
                    skill_sources = length(unique(x$source_id[!is.na(x$skill_log)])),
                    skill_log = mean_or_na(x$skill_log),
                    skill_log_se = cluster_se(x$skill_log, x$source_id),
                    skill_crps = mean_or_na(x$skill_crps),
                    skill_crps_se = cluster_se(x$skill_crps, x$source_id))
    if (fit$evidence %in% c("both", "signed")) {
      z$signed_scored <- sum(!is.na(x$signed_scaled))
      z$signed_total <- sum_or_na(x$signed_scaled)
    }
    if (fit$evidence %in% c("both", "bayes")) {
      z$bayes_scored <- sum(!is.na(x$bf_scaled))
      z$bayes_total <- sum_or_na(x$bf_scaled)
    }
    z
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  out
}

# How to use a column of the samples sheet that a review fit does not hold. A fit
# of a qtp_samples() table has no sheet, and the table holds only the moderators
# named when it was made.
moderator_hint <- function(fit, by) if (inherits(fit, "qtp_review_fit"))
  paste0(". To use a column of the samples sheet, name it when ",
         if (is.null(fit$sheet)) "making the samples table: qtp_samples(" else "fitting: qtp_reviews(",
         "..., moderators = \"", by, "\")")

check_fit <- function(fit) {
  if (!inherits(fit, "qtp_fit")) stop("Supply a fit returned by qtp() or qtp_reviews()", call. = FALSE)
}

skill_scores <- c("skill_log", "skill_crps")

score_choices <- function(fit) {
  c(if (fit$reference != "none") skill_scores, "crps", "log_score", "absolute_error",
    if (fit$evidence %in% c("both", "signed"))
      c("signed_scaled", "hq_signed", "positive_scaled", "hq_positive"),
    if (fit$evidence %in% c("both", "bayes")) c("bf_scaled", "log_bf"))
}

check_score <- function(fit, score) {
  if (!is.character(score) || length(score) != 1L) stop("score must be a single string", call. = FALSE)
  if (score %in% skill_scores && fit$reference == "none")
    stop("No reference forecaster was fitted (reference = 'none'), so skill scores are unavailable",
         call. = FALSE)
  choices <- score_choices(fit)
  if (!score %in% choices)
    stop("score must be one of ", paste0("'", choices, "'", collapse = ", "), call. = FALSE)
  score
}

default_score <- function(fit) if (fit$reference != "none") "skill_crps" else "crps"

default_evidence <- function(fit) if (fit$evidence == "bayes") "bf_scaled" else "signed_scaled"

#' Scores of a fit over time
#'
#' Sums a row-level score of the scored rows within each publication year
#' and accumulates it. The cumulative CRPS skill (`"skill_crps"`, the
#' default when a reference forecaster was fitted) adds up, in effect-size
#' units, how much less forecast error the commitments made than the
#' reference forecaster: it rises while the commitments predict new
#' evidence better than pooling earlier evidence does. The skill of a period
#' also changes when the reference gets better or worse: in simulated
#' programs with constant accuracy the CRPS skill per period fell in most
#' (`studies/hq-comparison`). So a trend in the skill alone does not show
#' that the commitments got better or worse; look at the CRPS and the signed
#' errors, too. The log-score skill
#' (`"skill_log"`) is the running sum of log predictive-density
#' differences. It rewards honest uncertainty more sharply. One observation
#' far outside a narrow forecast can dominate the score of its row and the
#' comparison of two commitments. It changes the skill against the reference
#' little unless it is the founding study, because the reference misses it
#' too. The CRPS skill is not safe from it either: the observation stays in
#' every later reference and makes it worse (`studies/sim17-distributions`).
#' The log-score skill is not a Bayes factor, because rows published in the
#' same year are scored separately rather than jointly. The evidence-against-zero series are
#' legacy indices. `"hq_signed"` and `"hq_positive"` give Witte's (2025)
#' cumulative TQ as qtpR reads it (see [qtp_hq()]), with and without
#' his subtraction for refuted hypotheses.
#' `"signed_scaled"` (the default of `plot(fit, type = "evidence")`
#' unless `evidence = "bayes"`) and
#' `"bf_scaled"` are the variance-scaled forms of the original analysis
#' scripts, not Witte's. All of them tend to rise as long as the
#' commitment does better than a prediction of zero, and cannot by
#' themselves show that predictions are improving.
#'
#' With stacked theory versions the values add over the versions. Fit each
#' version on its own to follow one of them. In a fit from [qtp_reviews()] a
#' sample counts once for every review that is scored on it.
#'
#' @param fit A `qtp_fit`.
#' @param score The row-level column to accumulate. `NULL` (default) uses
#'   `"skill_crps"` when the fit has a reference forecaster and `"crps"`
#'   when it was fitted with `reference = "none"`.
#' @inheritParams qtp_periods
#' @return A data frame of class `qtp_trajectory` with columns `year`,
#'   `rows`, `included`, `scored`,
#'   `no_reference` (included rows without earlier evidence, for which
#'   skill is undefined; 0 for other scores), `unscored` (other included
#'   rows lacking a score, for example a missing SE), `total`, `mean_score`
#'   and `cumulative` (`NA` before the first year with a score). Years with
#'   no included rows (for example, years holding only founding sources)
#'   contribute nothing. Its print method shows as 0 the values of
#'   `total`, `mean_score` and `cumulative` that differ from 0 only by
#'   rounding error (for example a skill of 3e-17 where the commitment and
#'   the reference forecaster coincide); the stored values are unchanged.
#'   [plot()][plot.qtp_trajectory] draws the yearly totals.
#' @family trajectories
#' @examples
#' set.seed(1)
#' fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#' # Cumulative CRPS skill against the running meta-analysis
#' qtp_trajectory(fit)[c("year", "scored", "cumulative")]
#' # Cumulative evidence against zero (legacy TQ)
#' qtp_trajectory(fit, "signed_scaled")[c("year", "cumulative")]
#' @export
qtp_trajectory <- function(fit, score = NULL, missing = c("skip", "propagate")) {
  check_fit(fit)
  missing <- match.arg(missing)
  if (is.null(score)) score <- default_score(fit)
  score <- check_score(fit, score)
  d <- fit$rows
  x <- d[[score]]
  x[!d$included] <- NA_real_
  no_ref <- if (score %in% skill_scores)
    d$included & !is.na(d$crps) & is.na(d$ref_delta) else rep(FALSE, nrow(d))
  years <- sort(unique(d$year))
  out <- do.call(rbind, lapply(years, function(y) {
    at <- d$year == y
    inc <- at & d$included
    scored <- inc & !is.na(x)
    data.frame(year = y, rows = sum(at), included = sum(inc), scored = sum(scored),
               no_reference = sum(at & no_ref), unscored = sum(inc & is.na(x) & !no_ref),
               total = if (any(scored)) sum(x[scored]) else NA_real_,
               mean_score = if (any(scored)) mean(x[scored]) else NA_real_)
  }))
  out$cumulative <- accumulate(out$total, out$unscored > 0, missing)
  attr(out, "score") <- score
  # The size of the scores: log scores have no unit, the CRPS and errors have that
  # of the estimates, and the variance-scaled indices its square
  crps <- mean(d$crps[d$included], na.rm = TRUE)
  attr(out, "size") <- if (score %in% c("skill_crps", "crps", "absolute_error")) crps else
    if (score %in% c("signed_scaled", "positive_scaled", "bf_scaled")) crps^2 else 1
  class(out) <- c("qtp_trajectory", "data.frame")
  out
}

# A selection of columns keeps the size of the scores, which the print method needs.
#' @export
`[.qtp_trajectory` <- function(x, ...) {
  out <- NextMethod()
  if (is.data.frame(out)) for (a in c("score", "size")) attr(out, a) <- attr(x, a, exact = TRUE)
  out
}

#' @export
print.qtp_trajectory <- function(x, ...) {
  shown <- x
  size <- attr(x, "size") %||% 1
  if (!is.finite(size)) size <- 1
  for (col in intersect(c("total", "mean_score", "cumulative"), names(shown))) {
    v <- shown[[col]]
    if (!is.numeric(v) || !any(is.finite(v))) next
    # Rounding error only: below 1e-10 of the size of the scores or of the column.
    tol <- 1e-10 * max(size, max(abs(v[is.finite(v)])))
    v[is.finite(v) & abs(v) < tol] <- 0
    shown[[col]] <- v
  }
  print(structure(shown, class = "data.frame"), ...)
  invisible(x)
}

#' Data-quality and dependence diagnostics
#'
#' One row per relation describing how its commitment was resolved and
#' what may compromise its scores.
#'
#' Columns: `rows`, `included` and `scored` (rows with an accuracy score);
#' `founder_status` (`resolved`, `pooled`, `tied`, `provided`,
#' `unknown_anchor`, `no_commitment` or `no_scorable_estimate`);
#' `same_source`, `unknown_anchor` (rows with a commitment of unknown
#' source) and `no_commitment` row counts; `before_anchor` (rows
#' predating the commitment); `later_sources` (distinct non-founding
#' sources with usable estimates published after the commitment, `NA` when
#' the commitment year is unknown); `scored_sources` (distinct sources
#' among scored rows); `missing_se`; `tau` (median between-study SD used
#' for the scored rows) and `tau_fallback` (scored rows whose `tau` came
#' from other relations or was set to 0; see `tau` in [qtp()]);
#' `mixed_metrics`, `converted_rows_to_review` and `se_scale_mismatches`
#' (only when the optional `metric`, `se_metric` and `original_metric`
#' columns exist); `repeated_source` (a source contributes several distinct
#' scored observations, or the same observation twice under one commitment;
#' an observation stacked once per theory version, with a different
#' `theory_version` label in each copy, counts once); and `known_overlap`
#' (scored sources share primary studies listed
#' in an optional `primary_studies` column of semicolon-separated IDs;
#' `NA` when none is known to be shared and membership is incomplete). When the primary studies are
#' known, scoring reviews against the samples they did not pool avoids the
#' overlap altogether: see [qtp_reviews()] for study-level data.
#'
#' Only the `theory_version` column tells stacked versions apart. If the
#' versions are labeled in another column, an observation for which two
#' versions make the same commitment counts as a repeated source. The issue
#' reported by [qtp()] then names the columns in which the copies differ
#' (up to five, those with the fewest distinct values first).
#' The scores are unaffected.
#'
#' `qtp_diagnostics()` is generic. The method for fits returned by [qtp()]
#' is described here; for fits returned by [qtp_reviews()], see
#' [qtp_diagnostics.qtp_review_fit()].
#'
#' @param fit A `qtp_fit`.
#' @param ... Passed to methods; unused by the `qtp_fit` method.
#' @return A data frame with one row per relation.
#' @family program
#' @examples
#' set.seed(1)
#' fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#' qtp_diagnostics(fit)
#' @export
qtp_diagnostics <- function(fit, ...) UseMethod("qtp_diagnostics")

#' @rdname qtp_diagnostics
#' @export
qtp_diagnostics.default <- function(fit, ...) check_fit(fit)

#' @rdname qtp_diagnostics
#' @export
qtp_diagnostics.qtp_fit <- function(fit, ...) {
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
    # An observation stacked once per theory version is one observation (as in
    # evidence_rows()), not a repeated source. The same observation twice under
    # one commitment (same theory_version, delta, delta_se and anchor_id) is a
    # copy, and is a repeated source; see copy_key().
    obs_key <- paste(scored$source_id, scored$year, scored$estimate, scored$se, sep = "\r")
    distinct <- scored[!duplicated(obs_key), , drop = FALSE]
    data.frame(relation = label, rows = nrow(x), included = nrow(inc), scored = nrow(scored),
               founder_status = paste(unique(stats::na.omit(x$founder_status)), collapse = ", "),
               same_source = sum(x$same_source %in% TRUE),
               unknown_anchor = sum(is.na(x$same_source) & !is.na(x$delta)),
               no_commitment = sum(is.na(x$delta)), before_anchor = sum(x$before_anchor %in% TRUE),
               later_sources = if (all(is.na(x$anchor_year))) NA_integer_ else
                 length(unique(x$source_id[later])),
               scored_sources = length(unique(scored$source_id)), missing_se = sum(is.na(x$se)),
               tau = if (nrow(scored)) stats::median(scored$tau) else NA_real_,
               tau_fallback = sum(scored$tau_source %in% c("other relations", "none (0)")),
               mixed_metrics = mixed, converted_rows_to_review = conversion,
               se_scale_mismatches = mismatch,
               repeated_source = anyDuplicated(distinct$source_id) > 0L ||
                 anyDuplicated(copy_key(scored)) > 0L,
               known_overlap = overlap)
  })
  out <- do.call(rbind, result)
  rownames(out) <- NULL
  out
}

#' Sensitivity of program summaries to holdout policy and Wald thresholds
#'
#' Recomputes the program summary for each holdout policy (`"none"`,
#' `"source"`, `"later"`; see [qtp()]) and each pair of Wald error
#' probabilities (the fitted pair plus symmetric `error_rates`). Each row
#' equals the summary of `qtp(..., holdout = )` with the other settings of
#' the fit: `tau` and the reference forecasts use all rows with usable
#' estimates whatever the holdout, so it changes only which rows are
#' scored. Only the HQ columns depend on the error rates. The function does
#' not vary tau, the reference or the rows of the data; refit for these.
#'
#' `qtp_sensitivity()` is generic. The method for fits returned by [qtp()]
#' is described here; for fits returned by [qtp_reviews()], see
#' [qtp_sensitivity.qtp_review_fit()].
#'
#' @param fit A `qtp_fit`.
#' @param error_rates Symmetric alternative values for `alpha = beta`.
#' @param ... Passed to methods; the `qtp_fit` method takes nothing else and
#'   stops.
#' @return A data frame with columns `holdout`, `alpha`, `beta` and the
#'   columns of [qtp_aggregate()].
#' @family program
#' @examples
#' set.seed(1)
#' fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#' qtp_sensitivity(fit)[c("holdout", "alpha", "scored_sources", "skill_crps", "signed_total")]
#' @export
qtp_sensitivity <- function(fit, ...) UseMethod("qtp_sensitivity")

#' @rdname qtp_sensitivity
#' @export
qtp_sensitivity.default <- function(fit, ...) check_fit(fit)

#' @rdname qtp_sensitivity
#' @export
qtp_sensitivity.qtp_fit <- function(fit, error_rates = c(.01, .05, .10), ...) {
  check_fit(fit)
  if (...length())
    stop("qtp_sensitivity() has no other settings than error_rates; write its name in full", call. = FALSE)
  d <- fit$rows
  if (!is.numeric(error_rates) || !length(error_rates) || any(!is.finite(error_rates)) ||
      any(error_rates <= 0 | error_rates >= .5)) stop("Use error probabilities between 0 and .5", call. = FALSE)
  settings <- unique(rbind(c(fit$alpha, fit$beta), cbind(error_rates, error_rates)))
  rows <- list()
  for (k in seq_len(nrow(settings))) {
    a <- settings[k, 1L]
    b <- settings[k, 2L]
    scores <- qtp_hq(d$estimate, d$se, d$delta, d$delta_se, a, b)
    for (holdout in c("none", "source", "later")) {
      f <- fit
      f$rows$included <- holdout_rows(d, holdout)
      f$rows[c("hq_positive", "hq_signed", "positive_scaled", "signed_scaled")] <-
        scores[c("hq_positive", "hq_signed", "positive_scaled", "signed_scaled")]
      rows[[length(rows) + 1L]] <- cbind(holdout = holdout, alpha = a, beta = b, qtp_aggregate(f))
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
  cat("  commitment = '", x$commitment, "', holdout = '", x$holdout, "', reference = '",
      x$reference, "', tau = ", tau_label(x$tau), "\n", sep = "")
  cat("  included: ", sum(d$included), " rows (", sum(d$included & !is.na(d$crps)),
      " scored); excluded: ", format_counts(exclusion_counts(d)), "\n", sep = "")
  if (length(x$issues)) cat("  ", length(x$issues), " issue(s): see fit$issues and qtp_diagnostics()\n", sep = "")
  cat("Use summary(), qtp_trajectory(), qtp_diagnostics() and plot() for results.\n")
  invisible(x)
}

#' Summarize a qtp fit
#'
#' Program-level accuracy, skill and evidence-against-zero summaries; see
#' [qtp_aggregate()] for the columns, and for what the summary of stacked
#' theory versions averages.
#'
#' The printed summary has a part "In plain words". It says how far later
#' estimates fell from the commitments, and whether the commitments forecast
#' them better or worse than the running meta-analysis. The interval is the
#' mean CRPS skill plus or minus its clustered SE times the 97.5% quantile
#' of a t distribution with (sources - 1) degrees of freedom. It is about
#' the scored commitments only, not about others of their kind (see
#' [qtp()]). With fewer than 10 sources no interval is given. It also counts the scored rows in
#' relations with fewer than 10 estimates, where coverage says little (see
#' "Relations with few rows" in [qtp()]). The sentences state a direction and
#' its uncertainty. They do not grade the size of a difference or call a
#' program progressive, because no cut-offs for such words have been
#' calibrated.
#'
#' @param object A `qtp_fit`.
#' @param ... Unused.
#' @return A one-row data frame of class `qtp_summary`.
#' @examples
#' set.seed(1)
#' fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#' summary(fit)
#' @export
summary.qtp_fit <- function(object, ...) {
  out <- qtp_aggregate(object)
  attr(out, "settings") <- object[c("commitment", "holdout", "reference", "evidence", "tau")]
  attr(out, "small_relation_rows") <- with(object$rows, small_relation_count(
    relation[included %in% TRUE & !is.na(crps)], relation[evidence_rows(object$rows)]))
  class(out) <- c("qtp_summary", class(out))
  out
}

tau_label <- function(tau) if (is.character(tau)) paste0("'", tau, "'") else "supplied"

summary_columns <- c("included", "sources", "anchor_type", "accuracy_n", "scored_sources",
                     "mean_absolute_error", "mean_crps", "coverage_95", "mean_z", "mean_z2",
                     "skill_n", "skill_sources", "skill_log", "skill_log_se", "skill_crps",
                     "skill_crps_se")

#' @export
print.qtp_summary <- function(x, digits = 3, ...) {
  s <- attr(x, "settings")
  if (nrow(x) != 1L || is.null(s) || !all(summary_columns %in% names(x)))
    return(print(structure(as.data.frame(x), settings = NULL, small_relation_rows = NULL), digits = digits, ...))
  f <- function(v) formatC(v, digits = digits, format = "f")
  # scores in the units of the estimates, which may be very small
  u <- function(v) decimals(drop_rounding(v, x$mean_crps), digits)
  cat("Program summary (commitment = '", s$commitment, "', holdout = '", s$holdout, "', tau = ",
      tau_label(s$tau), ")\n", sep = "")
  cat(x$included, " rows included from ", x$sources, " sources; commitments: ", x$anchor_type,
      "\n\n", sep = "")
  cat("Prediction accuracy (", x$accuracy_n, " scored rows from ", x$scored_sources, " sources)\n", sep = "")
  cat("  mean absolute error ", u(x$mean_absolute_error), "   mean CRPS ", u(x$mean_crps),
      "   95% coverage ", f(x$coverage_95), "\n", sep = "")
  cat("  mean z ", f(x$mean_z), " (bias)   mean z^2 ", f(x$mean_z2), " (about 1 if calibrated)\n", sep = "")
  if (identical(s$reference, "cumulative")) {
    cat("  skill vs cumulative meta-analysis of earlier years (", x$skill_n, " rows from ",
        x$skill_sources, " sources; positive favors the commitments):\n", sep = "")
    cat("    CRPS ", u(x$skill_crps), " (SE ", u(x$skill_crps_se), ")   log score ",
        f(x$skill_log), " (SE ", f(x$skill_log_se), ")\n", sep = "")
    cat("    (the SEs assume that the sources share no primary studies; see ?qtp)\n")
    if (x$skill_sources < 10L)
      cat("    (standard errors from fewer than 10 sources are unreliable)\n")
  }
  cat_plain_words(plain_words(x, c(
    forecasts = "commitments", row = "estimate",
    rows = scored_noun("estimates", s$holdout, c("source", "later")), cluster = "source",
    clusters = "sources", reference = "a running meta-analysis of the earlier estimates"),
    skill = identical(s$reference, "cumulative"), digits = digits,
    caution = tau_caution(s$tau, attr(x, "small_relation_rows"))))
  cat("\nEvidence against zero (legacy HQ/TQ; not a measure of accuracy)\n")
  if (!is.null(x$signed_total))
    cat("  signed TQ, variance-scaled ", decimals(x$signed_total, digits), " over ", x$signed_scored, " rows\n", sep = "")
  if (!is.null(x$bayes_total))
    cat("  Bayes factor sum, variance-scaled ", decimals(x$bayes_total, digits), " over ", x$bayes_scored, " rows\n", sep = "")
  invisible(x)
}

#' Plot a qtp fit
#'
#' `type = "accuracy"` (default) shows the annual and cumulative CRPS skill
#' of the commitments against the reference forecaster (or mean CRPS by
#' year when no reference was fitted). `"calibration"` plots observed
#' effects against commitments for the scored rows. `"evidence"` shows the
#' annual and cumulative values of a legacy evidence-against-zero index: by
#' default the variance-scaled signed TQ (the variance-scaled Bayes factor
#' sum when `evidence = "bayes"`); choose another with `score` (see
#' [qtp_trajectory()]). `"trajectory"` is an alias of `"evidence"`.
#'
#' `"benchmark"` shows, for a few relations, each commitment as a line from
#' the year it was made, with the estimates by publication year. A pale bar
#' is the 95% predictive interval of a scored estimate. Estimates outside
#' their interval have another color and shape. Hollow points were not scored
#' (the founding source, estimates before the commitment or without an SE, and
#' all others that `holdout` leaves out). With a right commitment and a right
#' tau about 1 estimate in 20 lies outside.
#'
#' @param x A `qtp_fit`.
#' @param y Unused.
#' @param type The plot to draw.
#' @param score For `"accuracy"` and `"evidence"`, the column passed to
#'   [qtp_trajectory()].
#' @param relations For `"benchmark"`, the relations to draw. By default the
#'   four with the most scored estimates.
#' @param ... Unused.
#' @return A ggplot object.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   set.seed(1)
#'   fit <- qtp(qtp_simulate(drift = .02, tau = .05), commitment = "provided")
#'   plot(fit)
#'   plot(fit, type = "calibration")
#'   plot(fit, type = "benchmark")
#' }
#' @export
plot.qtp_fit <- function(x, y, type = c("accuracy", "calibration", "evidence", "trajectory", "benchmark"),
                         score = NULL, relations = NULL, ...) {
  type <- match.arg(type)
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Install ggplot2 to plot fits", call. = FALSE)
  if (type == "calibration") {
    d <- x$rows[x$rows$included & !is.na(x$rows$crps), , drop = FALSE]
    covered <- mean(d$covered_95)
    return(ggplot2::ggplot(d, ggplot2::aes(x = .data$delta, y = .data$estimate)) +
      ggplot2::geom_abline(slope = 1, intercept = 0, colour = "grey45") +
      ggplot2::geom_point(alpha = .45, colour = "#246777") + ggplot2::coord_equal() +
      ggplot2::labs(x = "Quantitative commitment", y = "Observed effect",
                    subtitle = sprintf("%d scored rows; %.0f%% inside their 95%% predictive interval",
                                       nrow(d), 100 * covered)) +
      ggplot2::theme_minimal())
  }
  if (type == "benchmark") return(benchmark_plot(x$rows, relations))
  if (type == "trajectory") type <- "evidence"
  if (is.null(score)) score <- if (type == "evidence") default_evidence(x) else default_score(x)
  t <- qtp_trajectory(x, score)
  if (!any(t$scored > 0L)) stop("No included row has a '", score, "' score to plot", call. = FALSE)
  years <- ggplot2::scale_x_continuous(breaks = function(lim) unique(round(pretty(lim))))
  if (type == "evidence" || score %in% skill_scores) {
    long <- rbind(data.frame(year = t$year, value = t$total, panel = "Annual total"),
                  data.frame(year = t$year, value = t$cumulative, panel = "Cumulative"))
    long$panel <- factor(long$panel, c("Cumulative", "Annual total"))
    cumulative <- long[long$panel == "Cumulative" & !is.na(long$value), ]
    unscorable <- t[t$unscored > 0 & t$scored == 0, , drop = FALSE]
    p <- ggplot2::ggplot(long, ggplot2::aes(x = .data$year, y = .data$value)) +
      ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
      ggplot2::geom_col(data = long[long$panel == "Annual total" & !is.na(long$value), ],
                        fill = "#246777", width = .8) +
      ggplot2::geom_line(data = cumulative, colour = "#246777") +
      ggplot2::geom_point(data = cumulative, colour = "#246777", size = 1.5) +
      ggplot2::facet_wrap(~panel, ncol = 1, scales = "free_y") + years +
      ggplot2::labs(x = "Publication year", y = score_label(score)) +
      ggplot2::theme_minimal(base_size = 12)
    if (nrow(unscorable))
      p <- p + ggplot2::geom_point(data = data.frame(year = unscorable$year, value = 0,
                                                     panel = factor(rep("Annual total", nrow(unscorable)),
                                                                    levels(long$panel))),
                                   shape = 4, size = 3, colour = "#913E24") +
        ggplot2::labs(caption = "Cross: year whose included rows all lacked a usable score.")
    return(p)
  }
  ggplot2::ggplot(t[!is.na(t$mean_score), ], ggplot2::aes(x = .data$year, y = .data$mean_score)) +
    ggplot2::geom_line(colour = "#246777") + ggplot2::geom_point(colour = "#246777") + years +
    ggplot2::labs(x = "Publication year", y = paste("Mean", score_label(score))) +
    ggplot2::theme_minimal(base_size = 12)
}

plot_colours <- c(main = "#246777", contrast = "#913E24")

# The commitments of some relations as lines and the estimates they forecast.
benchmark_plot <- function(d, relations) {
  d$scored <- d$included & !is.na(d$crps)
  counts <- table(factor(d$relation[d$scored], unique(d$relation)))
  counts <- counts[order(-counts)]
  if (!any(counts > 0L)) stop("No included row has a 'crps' score to plot", call. = FALSE)
  if (is.null(relations)) relations <- utils::head(names(counts)[counts > 0L], 4L)
  unknown <- setdiff(relations, d$relation)
  if (length(unknown)) stop("relations not in the fit: ", list_items(paste0("'", unknown, "'")), call. = FALSE)
  relations <- unique(as.character(relations))
  d <- d[d$relation %in% relations & !is.na(d$estimate), , drop = FALSE]
  if (!nrow(d)) stop("The chosen relations have no estimate to plot", call. = FALSE)
  shown <- sum(counts[relations] > 0L)
  half <- stats::qnorm(.975)
  states <- c("inside its interval", "outside its interval", "not scored")
  d$state <- factor(ifelse(!d$scored, states[3L], ifelse(d$covered_95, states[1L], states[2L])), states)
  # Estimates of one year side by side, in the order of the sheet
  place <- stats::ave(d$year, d$relation, d$year, FUN = function(v) (seq_along(v) - (length(v) + 1) / 2) / max(4, length(v)))
  d$x <- d$year + .8 * place
  panel <- vapply(relations, function(r) {
    own <- d[d$relation == r & d$scored, , drop = FALSE]
    sprintf("%s\n%d of %d scored estimates inside", r, sum(own$covered_95), nrow(own))
  }, "")
  d$panel <- factor(panel[d$relation], panel)
  lines <- unique(d[!is.na(d$delta), c("panel", "relation", "delta", "anchor_id", "anchor_year")])
  lines$end <- vapply(seq_len(nrow(lines)), function(i) max(d$x[d$relation == lines$relation[i] & d$delta %in% lines$delta[i]]), 0)
  # A commitment without a year starts with the first estimate it forecasts
  lines$start <- ifelse(is.na(lines$anchor_year), vapply(seq_len(nrow(lines)), function(i)
    min(d$x[d$relation == lines$relation[i] & d$delta %in% lines$delta[i]]), 0), lines$anchor_year)
  aes <- ggplot2::aes
  ggplot2::ggplot(d, aes(x = .data$x)) +
    ggplot2::geom_linerange(data = d[d$scored, ], aes(ymin = .data$delta - half * .data$pred_sd, ymax = .data$delta + half * .data$pred_sd),
                            colour = plot_colours[["main"]], alpha = .18, linewidth = 2.2) +
    ggplot2::geom_segment(data = lines, aes(x = .data$start, xend = .data$end, y = .data$delta, yend = .data$delta), colour = "grey15") +
    ggplot2::geom_point(data = lines, aes(x = .data$start, y = .data$delta), shape = 18, size = 3.5, colour = "grey15") +
    ggplot2::geom_linerange(data = d[!is.na(d$se), ], aes(ymin = .data$estimate - half * .data$se, ymax = .data$estimate + half * .data$se,
                                                          colour = .data$state), show.legend = FALSE) +
    ggplot2::geom_point(aes(y = .data$estimate, colour = .data$state, shape = .data$state), fill = "white", size = 1.8) +
    ggplot2::scale_colour_manual(values = stats::setNames(c(plot_colours, "grey55"), states), name = NULL) +
    ggplot2::scale_shape_manual(values = stats::setNames(c(16, 17, 21), states), name = NULL) +
    ggplot2::facet_wrap(~panel) +
    ggplot2::scale_x_continuous(breaks = function(lim) unique(round(pretty(lim)))) +
    ggplot2::labs(x = "Publication year", y = "Estimate (analysis scale)",
                  subtitle = if (shown < sum(counts > 0L))
                    sprintf("%d of %d relations with scored estimates", shown, sum(counts > 0L)),
                  caption = paste("Diamond and line: the commitment. Pale bars: 95% predictive intervals.",
                                  "Thin lines: 95% sampling intervals.")) +
    ggplot2::theme_minimal(base_size = 12) + ggplot2::theme(legend.position = "bottom")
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
#' @return A data frame with the columns that `qtp(commitment = "provided")`
#'   reads (`source_id`, `relation`, `year`, `estimate`, `se`, `delta`,
#'   `delta_se`, `anchor_type`, `anchor_id`, `anchor_year`) and the
#'   generating `truth`.
#' @family program
#' @examples
#' set.seed(1)
#' sim <- qtp_simulate(drift = .02, tau = .05)
#' summary(qtp(sim, commitment = "provided"))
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
