# Methods for fits returned by qtp_reviews(): summary, membership grid,
# diagnostics, sensitivity and plots. None of them draws random numbers.

#' Summarize a review fit
#'
#' One line per review (and theory value) with its accuracy on the samples
#' it forecast and its skill against the reference, plus a program line.
#' Use [qtp_progress()] to test whether the checkpoints beat the reference,
#' and each other, beyond what their precision explains.
#'
#' The review lines are those of `qtp_aggregate(fit, "review_id")`, split
#' by relation when a review covers several. `expected_skill_crps` and
#' `expected_skill_log` are the mean skills that the difference in
#' precision alone would give two calibrated forecasters of a stable
#' effect (see [qtp_reviews()]): a more precise checkpoint is expected to
#' win slightly even when nothing changed. Standard errors are clustered by
#' paper and conditional on the checkpoints' values; with fewer than 10
#' papers they are unreliable.
#'
#' With either `weight`, the program line takes all relations together, and
#' reviews together with theory values. With a theory row it therefore does
#' not describe the reviews alone; `qtp_aggregate(fit, "kind")` gives the two
#' separately. The same holds for the program rows of [qtp_aggregate()] and
#' [qtp_sensitivity()] and for [qtp_report()]. The absolute error, the CRPS
#' and its skill have the units of the estimates. When relations are on
#' different scales, their means over relations depend on the units chosen, so
#' read one line per relation (`qtp_aggregate(fit, "relation")`).
#'
#' The printed summary ends with a part "In plain words" that puts the
#' program line into sentences, as in [summary.qtp_fit()].
#'
#' @param object A fit returned by [qtp_reviews()].
#' @param weight How the program line weights the scored rows. `"pairs"`
#'   (default) gives every review-sample pair equal weight, as
#'   [qtp_aggregate()] does, so a sample scored by three reviews counts
#'   three times. `"samples"` first averages each sample over the reviews
#'   that scored it, then gives every sample equal weight; its `rows` and
#'   `included` then count samples, not pairs.
#' @param x A `qtp_review_summary`.
#' @param ... Unused.
#' @return A data frame of class `qtp_review_summary`, with one row per
#'   review and relation (in the order of `fit$reviews`) and a last program
#'   row whose `review_id` is `NA`. Columns: `review_id`, `relation`,
#'   `kind`, `year`, `cutoff_year`, `k` (as reported), `members_in_data`,
#'   the columns of [qtp_aggregate()] except `group`, and
#'   `expected_skill_log` and `expected_skill_crps`.
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' summary(fit)
#' summary(fit, weight = "samples")$skill_crps
#' @export
summary.qtp_review_fit <- function(object, weight = c("pairs", "samples"), ...) {
  check_review_fit(object)
  weight <- match.arg(weight)
  d <- object$rows
  rv <- object$reviews
  key <- paste(d$relation, d$review_id, sep = "\r")
  review_key <- paste(rv$relation, rv$review_id, sep = "\r")
  f <- object
  f$rows$.review <- key
  by_review <- qtp_aggregate(f, ".review")
  at <- match(review_key, by_review$group)
  lines <- by_review[at, -1L, drop = FALSE]
  absent <- is.na(at)
  if (any(absent)) {
    counts <- c("rows", "included", "sources", "accuracy_n", "scored_sources", "skill_n",
                "skill_sources")
    lines[absent, counts] <- 0L
    lines$anchor_type[absent] <- ""
  }
  program <- if (weight == "pairs") qtp_aggregate(object)[-1L] else sample_summary(d)
  expected <- function(column) {
    v <- d[[column]]
    v[!d$included] <- NA_real_
    per_review <- vapply(review_key, function(k) mean_or_na(v[key == k]), numeric(1),
                         USE.NAMES = FALSE)
    all <- if (weight == "pairs") mean_or_na(v) else
      mean_or_na(sample_means(v[d$included], d[d$included, , drop = FALSE]))
    c(per_review, all)
  }
  out <- data.frame(review_id = c(rv$review_id, NA), relation = c(rv$relation, NA),
                    kind = c(rv$kind, NA), year = c(rv$year, NA),
                    cutoff_year = c(rv$cutoff_year, NA), k = c(rv$k, NA),
                    members_in_data = c(rv$members_in_data, NA), stringsAsFactors = FALSE)
  out <- cbind(out, rbind(lines, program))
  out$expected_skill_log <- expected("expected_skill_log")
  out$expected_skill_crps <- expected("expected_skill_crps")
  rownames(out) <- NULL
  structure(out, class = c("qtp_review_summary", "data.frame"),
            settings = list(commitment = object$commitment, holdout = object$holdout,
                            reference = object$reference, tau = object$tau, weight = weight),
            small_relation_rows = with(object, small_relation_count(
              rows$relation[rows$included %in% TRUE & !is.na(rows$crps)],
              samples$relation[!is.na(samples$estimate) & !is.na(samples$se)])))
}

mean_or_na <- function(x) if (any(!is.na(x))) mean(x, na.rm = TRUE) else NA_real_

# Mean of v over the rows of each sample (relation, sample_id) of rows d,
# ignoring missing values; one value per sample, in order of appearance.
sample_means <- function(v, d) {
  if (!length(v)) return(numeric(0))
  key <- paste(d$relation, d$sample_id, sep = "\r")
  group <- match(key, unique(key))
  v <- as.numeric(v)
  ok <- !is.na(v)
  sums <- rowsum(cbind(ifelse(ok, v, 0), ok), group)
  ifelse(sums[, 2L] > 0, sums[, 1L] / sums[, 2L], NA_real_)
}

# The program line of qtp_aggregate() with every sample weighted equally:
# each sample's scores are first averaged over the reviews that scored it.
sample_summary <- function(d) {
  x <- d[d$included, , drop = FALSE]
  all_samples <- length(unique(paste(d$relation, d$sample_id, sep = "\r")))
  if (!nrow(x)) {
    p <- data.frame(source_id = character(), crps = numeric(), log_score = numeric(),
                    z = numeric(), z2 = numeric(), covered_95 = numeric(),
                    absolute_error = numeric(), skill_log = numeric(), skill_crps = numeric())
  } else {
    first <- !duplicated(paste(x$relation, x$sample_id, sep = "\r"))
    p <- data.frame(source_id = x$source_id[first], crps = sample_means(x$crps, x),
                    log_score = sample_means(x$log_score, x), z = sample_means(x$z, x),
                    z2 = sample_means(x$z^2, x), covered_95 = sample_means(x$covered_95, x),
                    absolute_error = sample_means(x$absolute_error, x),
                    skill_log = sample_means(x$skill_log, x),
                    skill_crps = sample_means(x$skill_crps, x), stringsAsFactors = FALSE)
  }
  acc <- !is.na(p$crps)
  skill <- !is.na(p$skill_log)
  data.frame(rows = all_samples, included = nrow(p), sources = length(unique(p$source_id)),
             anchor_type = paste(sort(unique(if (nrow(x)) x$anchor_type else d$anchor_type)),
                                 collapse = ", "),
             accuracy_n = sum(acc), scored_sources = length(unique(p$source_id[acc])),
             mean_absolute_error = mean_or_na(p$absolute_error[acc]),
             mean_z = mean_or_na(p$z[acc]), mean_z2 = mean_or_na(p$z2[acc]),
             coverage_95 = mean_or_na(p$covered_95[acc]), mean_crps = mean_or_na(p$crps[acc]),
             mean_log_score = mean_or_na(p$log_score[acc]), skill_n = sum(skill),
             skill_sources = length(unique(p$source_id[skill])),
             skill_log = mean_or_na(p$skill_log),
             skill_log_se = cluster_se(p$skill_log, p$source_id),
             skill_crps = mean_or_na(p$skill_crps),
             skill_crps_se = cluster_se(p$skill_crps, p$source_id), stringsAsFactors = FALSE)
}

review_summary_columns <- c("review_id", "relation", "kind", "year", "cutoff_year", "k",
                            "members_in_data", "accuracy_n", "scored_sources", "mean_crps",
                            "mean_log_score", "coverage_95", "mean_z", "skill_sources",
                            "skill_crps", "skill_crps_se", "expected_skill_crps")

#' @rdname summary.qtp_review_fit
#' @export
print.qtp_review_summary <- function(x, ...) {
  s <- attr(x, "settings")
  if (is.null(s) || !nrow(x) || !all(review_summary_columns %in% names(x))) {
    print(structure(as.data.frame(x), settings = NULL, small_relation_rows = NULL), ...)
    return(invisible(x))
  }
  program <- is.na(x$review_id)
  whole <- function(v) ifelse(is.na(v), "", formatC(v, format = "d", big.mark = ""))
  fixed <- function(v, digits) ifelse(is.na(v), "", formatC(v, digits = digits, format = "f"))
  # Scores in the units of the samples, which may be very small. A skill of
  # zero but for floating-point error prints as zero.
  in_units <- function(v) ifelse(is.na(v), "", decimals(ifelse(no_skill(v, x$mean_crps), 0, v), 4))
  label <- ifelse(program, "all", x$review_id)
  columns <- list(review = label)
  if (length(unique(x$relation[!program])) > 1L)
    columns$relation <- ifelse(program, "", x$relation)
  left <- length(columns)
  columns <- c(columns, list(
    year = whole(x$year), cutoff = whole(x$cutoff_year), k = whole(x$k),
    in_data = ifelse(program | x$kind %in% "theory", "", whole(x$members_in_data)),
    scored = whole(x$accuracy_n), papers = whole(x$scored_sources),
    CRPS = in_units(x$mean_crps), log = fixed(x$mean_log_score, 3),
    cover95 = fixed(x$coverage_95, 2), mean_z = fixed(x$mean_z, 2)))
  skill <- s$reference != "none"
  if (skill) {
    se <- ifelse(is.na(x$skill_crps_se), "NA", in_units(x$skill_crps_se))
    columns[["skill CRPS (SE)"]] <- ifelse(is.na(x$skill_crps), "",
                                           paste0(in_units(x$skill_crps), " (", se, ")"))
    columns$expected <- in_units(x$expected_skill_crps)
  }
  reference <- switch(s$reference, cumulative = "reference = cumulative meta-analysis",
                      available = "reference = the samples available to each review",
                      none = "no reference")
  cat("Review checkpoints: ", s$commitment, " commitments, holdout '", s$holdout, "', ",
      reference, "\n", sep = "")
  cat(paste0(" ", text_table(columns, left)), sep = "\n")
  if (skill) {
    thin <- !is.na(x$skill_crps) & x$skill_sources < 10L
    note <- if (any(thin & program)) " (fewer than 10 papers: unreliable)" else
      if (any(thin)) {
        named <- if (is.null(columns$relation)) label[thin] else
          paste0(label[thin], " (", x$relation[thin], ")")
        paste0(" (fewer than 10 papers for ", list_items(named), ": unreliable)")
      }
    cat("expected: the skill that greater precision alone would give if the effect were stable.\n")
    cat("Skill SEs are conditional on the ", s$commitment, " values", note, ".\n", sep = "")
    cat("qtp_progress() tests whether checkpoints beat the reference, and each other, beyond",
        "their precision.\n")
  } else {
    cat("No reference forecaster was fitted (reference = 'none'), so there is no skill.\n")
    cat("qtp_progress() tests whether later checkpoints beat earlier ones beyond their",
        "precision.\n")
  }
  if (identical(s$weight, "samples"))
    cat("The 'all' line weights each sample equally, averaged over the reviews that scored it.\n")
  if (all(c("review", "theory") %in% x$kind[x$accuracy_n > 0]))
    cat("The 'all' line and the words below take reviews and theory values together;",
        "qtp_aggregate(fit, \"kind\") separates them.\n")
  cat_plain_words(plain_words(x[program, , drop = FALSE], c(
    forecasts = "checkpoints", row = "sample",
    rows = scored_noun("samples", s$holdout, c("after_cutoff", "after_review")), cluster = "paper",
    clusters = "papers",
    reference = if (s$reference == "available") "a meta-analysis of the samples available to each review" else
      "a running meta-analysis of the earlier samples"), skill = skill,
    caution = tau_caution(s$tau, attr(x, "small_relation_rows"), "samples", tested = FALSE)))
  invisible(x)
}

# Lines of a plain-text table: `columns` is a named list of character
# vectors (the names are the headers). The first `left` columns are
# left-aligned, the others right-aligned.
text_table <- function(columns, left = 1L) {
  cells <- Map(function(head, v) c(head, v), names(columns), columns)
  padded <- Map(function(v, left) {
    gap <- strrep(" ", max(nchar(v, type = "width")) - nchar(v, type = "width"))
    if (left) paste0(v, gap) else paste0(gap, v)
  }, cells, seq_along(cells) <= left)
  do.call(paste, c(unname(padded), sep = "  "))
}

#' Which samples each review pooled, and which it was scored on
#'
#' A grid with one row per sample and one column per review (or theory
#' value), showing the status of the sample relative to the review. It is
#' the quickest way to check the membership coding of a review fit.
#'
#' Codes (see Which samples are scored in [qtp_reviews()]):
#'
#' | Code | Status | Meaning |
#' |---|---|---|
#' | `P` | pooled | the review lists the sample as a member |
#' | `S` | same_paper | not pooled, but from the paper of a member |
#' | `M` | missed | published before the review's cutoff year, not pooled |
#' | `T` | retrodiction | published before a theory value's cutoff year |
#' | `C` | cutoff_year | published in the cutoff year, not pooled |
#' | `A` | after_cutoff | published after the cutoff year, up to the review's year |
#' | `R` | after_review | published after the review's year |
#' | `-` | | a sample of another relation |
#'
#' A trailing `*` marks the samples scored under the fit's `holdout` (with
#' an estimate, an SE and a commitment).
#'
#' @param fit A fit returned by [qtp_reviews()].
#' @param relation `NULL` (default) for every relation, or the relation
#'   labels to show.
#' @return A data frame with columns `relation`, `sample_id`, `paper_id`
#'   and `year` (in the order of `fit$samples`), then one character column
#'   per review, named by `review_id` (a review whose ID equals one of the
#'   first four column names gets the suffix `" (review)"`).
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' qtp_membership(fit)
#' @export
qtp_membership <- function(fit, relation = NULL) {
  check_review_fit(fit)
  s <- fit$samples
  d <- fit$rows
  if (!is.null(relation)) {
    if (!is.character(relation) || !length(relation) || anyNA(relation))
      stop("relation must be NULL or a character vector of relation labels", call. = FALSE)
    absent <- setdiff(relation, s$relation)
    if (length(absent)) {
      near <- vapply(absent, function(r) {
        hint <- near_match(r, s$relation)
        paste0("'", r, "'", if (nzchar(hint)) paste0(" (", hint, ")"))
      }, character(1))
      stop("No samples of relation(s) ", list_items(near), " in the fit; its relations are ",
           list_items(paste0("'", unique(s$relation), "'")), call. = FALSE)
    }
    s <- s[s$relation %in% relation, , drop = FALSE]
  }
  out <- data.frame(relation = s$relation, sample_id = s$sample_id, paper_id = s$paper_id,
                    year = s$year, stringsAsFactors = FALSE)
  codes <- c(pooled = "P", same_paper = "S", missed = "M", retrodiction = "T",
             cutoff_year = "C", after_cutoff = "A", after_review = "R")
  scored <- d$included & !is.na(d$estimate) & !is.na(d$se)
  cell <- paste0(codes[d$status], ifelse(scored, "*", ""))
  at <- match(paste(d$relation, d$sample_id, sep = "\r"),
              paste(out$relation, out$sample_id, sep = "\r"))
  reviews <- unique(fit$reviews$review_id[fit$reviews$relation %in% s$relation])
  for (r in reviews) {
    column <- rep("-", nrow(out))
    i <- which(d$review_id == r & !is.na(at))
    column[at[i]] <- cell[i]
    out[[if (r %in% names(out)[1:4]) paste(r, "(review)") else r]] <- column
  }
  rownames(out) <- NULL
  out
}

#' Diagnostics of a review fit
#'
#' One row per review (or theory value) and relation, describing its
#' membership, how its commitment was formed, which samples it was scored
#' on and what may compromise its scores. The issues raised by
#' [qtp_reviews()] (also in `fit$issues`) summarize the problems found
#' here.
#'
#' Columns:
#' * `review_id`, `relation`, `kind`, `year`, `cutoff_year`,
#'   `cutoff_supplied` (`FALSE` when the publication year was used), `k`
#'   (as reported), `members_in_data` (usable members in the data) and
#'   `coverage` (`members_in_data / k`; `NA` when `k` is blank).
#' * `tau_star` (the review's own heterogeneity used for its published
#'   commitment), `tau_star_source` (`published`, `back-solved`, `fixed`,
#'   `k = 1`, `theory`, an "as stated" reason, or
#'   `0 (SE below the members' fixed-effect SE)` when no tau gives the
#'   published SE), `h_published` and `g_published` (the weight factors of
#'   the published variance).
#' * `rec_estimate` (the random-effects pool of the members in the data),
#'   `discrepancy` (published minus recomputed) and
#'   `discrepancy_se_units` (in published SEs).
#' * The number of samples of the relation with each status: `n_pooled`,
#'   `n_same_paper`, `n_missed`, `n_retrodiction`, `n_cutoff_year`,
#'   `n_after_cutoff` and `n_after_review`.
#' * `members_after_cutoff` (members published after the cutoff year, up
#'   to the review's year: in press at the search?), `members_after_review`
#'   (members published after the review: likely a year or membership
#'   error) and `candidate_unrecorded`: when fewer members are listed than
#'   the review pooled (or `k` is blank), the `;`-separated IDs of the
#'   samples published before the cutoff that the review did not pool
#'   (missed or same paper), which may be unrecorded members; `""` when all
#'   members are listed, `NA` for theory values.
#' * `included`, `scored` (included with an estimate and SE),
#'   `scored_papers`, and `no_reference` (scored rows without a comparable
#'   reference, so without skill; `NA` with `reference = "none"`).
#' * `commitment_status` (`ok`, `no_published_estimate`,
#'   `no_members_in_data` or `no_eligible_samples`).
#' * `tau` (median over the scored rows), `tau_fallback` (scored rows whose
#'   tau came from other relations or was set to 0) and `paper_cor` (the
#'   relation's correlation of true effects within papers).
#'
#' @param fit A fit returned by [qtp_reviews()].
#' @param ... Unused.
#' @return A data frame with one row per review and relation, in the order
#'   of `fit$reviews`.
#' @seealso [qtp_diagnostics()] for fits returned by [qtp()].
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' qtp_diagnostics(fit)[c("review_id", "members_in_data", "coverage",
#'                        "candidate_unrecorded", "scored", "scored_papers")]
#' @export
qtp_diagnostics.qtp_review_fit <- function(fit, ...) {
  check_review_fit(fit)
  rv <- fit$reviews
  d <- fit$rows
  scored <- d$included & !is.na(d$estimate) & !is.na(d$se)
  out <- rv[c("review_id", "relation", "kind", "year", "cutoff_year", "cutoff_supplied", "k",
              "members_in_data", "coverage", "tau_star", "tau_star_source", "h_published",
              "g_published", "rec_estimate", "discrepancy", "discrepancy_se_units",
              paste0("n_", review_statuses))]
  rows <- lapply(seq_len(nrow(rv)), function(c) which(d$review_id == rv$review_id[c] &
                                                         d$relation == rv$relation[c]))
  count <- function(test) vapply(rows, function(i) sum(test[i]), integer(1))
  pooled <- d$status == "pooled"
  out$members_after_cutoff <- count(pooled & d$year > d$cutoff_year & d$year <= d$review_year)
  out$members_after_review <- count(pooled & d$year > d$review_year)
  incomplete <- rv$kind == "review" & (is.na(rv$k) | rv$n_pooled < rv$k)
  candidate <- d$status %in% c("missed", "same_paper") & d$year < d$cutoff_year
  out$candidate_unrecorded <- vapply(seq_len(nrow(rv)), function(c) {
    if (rv$kind[c] == "theory") return(NA_character_)
    if (!incomplete[c]) return("")
    i <- rows[[c]]
    paste(d$sample_id[i][candidate[i]], collapse = ";")
  }, character(1))
  out[c("included", "scored", "scored_papers")] <- rv[c("included", "scored", "scored_papers")]
  out$no_reference <- if (fit$reference == "none") NA_integer_ else
    count(scored & d$ref_status != "ok")
  out$commitment_status <- rv$commitment_status
  out$tau <- vapply(rows, function(i) {
    i <- i[scored[i]]
    if (length(i)) stats::median(d$tau[i]) else NA_real_
  }, numeric(1))
  out$tau_fallback <- count(scored & d$tau_source %in% c("other relations", "none (0)"))
  out$paper_cor <- unname(fit$paper_cor_used[rv$relation])
  rownames(out) <- NULL
  out
}

#' Sensitivity of a review fit to the holdout and the commitment
#'
#' Recomputes the program summary of a review fit for each `holdout`
#' (`"after_cutoff"`, `"after_review"`, `"outside"`, `"none"`) and each
#' `commitment` (`"published"`, `"recomputed"`) of [qtp_reviews()], without
#' refitting. The statuses, tau, `paper_cor` and the references do not
#' depend on these settings, so each row equals the program row of
#' `qtp_aggregate(qtp_reviews(..., holdout = , commitment = ))` with the
#' other settings of the fit, and no warning is repeated. A combination
#' under which no review-sample pair can be scored (for example
#' `"recomputed"` when no review has members in the data) gives a row with
#' no scored pairs instead of an error.
#'
#' Theory values are scored on their stated value under both commitments.
#'
#' With `reference = "cumulative"`, skill is defined only for samples published
#' after the cutoff year that the review did not pool. The holdouts
#' `"after_cutoff"`, `"outside"` and `"none"` therefore always give the same
#' skill. Equal values there are not a sign of robustness; compare
#' `"after_review"` instead. The function does not vary tau, `paper_cor`, the
#' cutoff years or the samples. Refit for these; Step 7 of
#' `vignette("procedure", package = "qtpR")` shows how.
#'
#' @param fit A fit returned by [qtp_reviews()].
#' @param ... Unused; a review fit has no further sensitivity settings.
#' @return A data frame with 8 rows and columns `holdout`, `commitment` and
#'   the columns of [qtp_aggregate()].
#' @seealso [qtp_sensitivity()] for fits returned by [qtp()].
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' qtp_sensitivity(fit)[c("holdout", "commitment", "accuracy_n", "mean_crps", "skill_crps")]
#' @export
qtp_sensitivity.qtp_review_fit <- function(fit, ...) {
  check_review_fit(fit)
  if (...length())
    stop("A review fit has no further sensitivity settings: qtp_sensitivity(fit) varies the ",
         "holdout and the commitment", call. = FALSE)
  d <- fit$rows
  rv <- fit$reviews
  at <- match(paste(d$review_id, d$relation, sep = "\r"),
              paste(rv$review_id, rv$relation, sep = "\r"))
  theory <- d$kind == "theory"
  published_se <- ifelse(is.na(d$pub_delta), NA_real_,
                         ifelse(theory & is.na(rv$se[at]), 0, rv$se[at]))
  out <- list()
  for (holdout in c("after_cutoff", "after_review", "outside", "none")) {
    for (commitment in c("published", "recomputed")) {
      x <- d
      recomputed <- commitment == "recomputed" & !theory
      x$delta <- ifelse(recomputed, d$rec_delta, d$pub_delta)
      x$delta_se <- ifelse(recomputed, rv$rec_se[at], published_se)
      x$commitment_sd <- ifelse(recomputed, d$rec_sd, d$pub_sd)
      x$anchor_type <- ifelse(theory, "theory_derived", paste0(commitment, "_review"))
      acc <- qtp_accuracy(x$estimate, x$se, x$delta, x$commitment_sd, x$tau)
      x[names(acc)] <- acc
      x$signed_error <- x$estimate - x$delta
      x$absolute_error <- abs(x$signed_error)
      x$included <- holdout_statuses(x$status, holdout) & !is.na(x$delta)
      x <- add_reference(x, fit$reference)
      f <- fit
      f$rows <- x[names(d)]
      f[c("holdout", "commitment")] <- list(holdout, commitment)
      out[[length(out) + 1L]] <- cbind(holdout = holdout, commitment = commitment,
                                       qtp_aggregate(f), stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  out
}

#' Plot a review fit
#'
#' `type = "checkpoints"` (default) draws, for each relation, the sample
#' estimates by year with their 95% sampling intervals (filled points for
#' samples no review pooled, hollow points for pooled ones) and each review
#' as a horizontal line at its commitment, from its year to the next
#' review's year (or the last sample year), with a band of
#' \eqn{\pm 1.96 \sqrt{u^2 + \tau^2}} (the commitment's uncertainty and the
#' heterogeneity of true effects, the median over its rows) and a dashed
#' line at its cutoff year. A thin line joins each review to its name at the
#' top. Theory values are drawn in a second color.
#'
#' `type = "accuracy"` draws, for each review, the cumulative CRPS skill
#' against the reference by sample year ([qtp_trajectory()] on the review's
#' rows): it rises while the review forecasts new samples better than the
#' running meta-analysis. `type = "calibration"` plots observed effects
#' against commitments for the scored rows, as for [qtp()] fits.
#'
#' @param x A fit returned by [qtp_reviews()].
#' @param y Unused.
#' @param type The plot to draw.
#' @param score For `"accuracy"`, the column passed to [qtp_trajectory()]:
#'   `"skill_crps"` (default with a reference), `"skill_log"`, `"crps"`
#'   (default without a reference; the mean by year is drawn),
#'   `"log_score"` or `"absolute_error"`.
#' @param ... Unused.
#' @return A ggplot object (ggplot2 must be installed).
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' if (requireNamespace("ggplot2", quietly = TRUE)) plot(fit)
#' @export
plot.qtp_review_fit <- function(x, y, type = c("checkpoints", "accuracy", "calibration"),
                                score = NULL, ...) {
  type <- match.arg(type)
  check_review_fit(x)
  if (!requireNamespace("ggplot2", quietly = TRUE))
    stop("Install ggplot2 to plot fits", call. = FALSE)
  if (type == "calibration") return(NextMethod())
  if (type == "accuracy") return(review_accuracy_plot(x, score))
  review_checkpoint_plot(x)
}

review_colours <- c(review = "#246777", theory = "#913E24")

review_checkpoint_plot <- function(x) {
  s <- x$samples
  d <- x$rows
  rv <- x$reviews
  rv <- rv[rv$relation %in% s$relation, , drop = FALSE]
  pooled <- paste(s$relation, s$sample_id, sep = "\r") %in%
    paste(x$membership$relation, x$membership$sample_id, sep = "\r")
  points <- data.frame(relation = s$relation, year = s$year, estimate = s$estimate,
                       lower = s$estimate - 1.96 * s$se, upper = s$estimate + 1.96 * s$se,
                       pooled = factor(ifelse(pooled, "pooled by a review", "not pooled"),
                                       c("not pooled", "pooled by a review")))[s$usable, ]
  last <- tapply(s$year, s$relation, max)
  lines <- lapply(seq_len(nrow(rv)), function(c) {
    i <- which(d$review_id == rv$review_id[c] & d$relation == rv$relation[c] & !is.na(d$delta))
    if (!length(i)) return(NULL)
    same <- rv$relation == rv$relation[c] & rv$kind == rv$kind[c] & rv$year > rv$year[c]
    end <- if (any(same)) min(rv$year[same]) else max(last[[rv$relation[c]]], rv$year[c])
    half <- 1.96 * stats::median(sqrt(d$commitment_sd[i]^2 + d$tau[i]^2))
    data.frame(relation = rv$relation[c], review_id = rv$review_id[c],
               kind = c(review = "review", theory = "theory value")[[rv$kind[c]]],
               start = rv$year[c], end = end, cutoff = rv$cutoff_year[c], delta = d$delta[i[1L]],
               lower = d$delta[i[1L]] - half, upper = d$delta[i[1L]] + half)
  })
  lines <- do.call(rbind, lines)
  if (!nrow(points) && is.null(lines)) stop("The fit has no usable sample or commitment to plot",
                                            call. = FALSE)
  colours <- stats::setNames(review_colours, c("review", "theory value"))
  if (!is.null(lines)) lines <- place_labels(lines, points)
  aes <- ggplot2::aes
  p <- ggplot2::ggplot()
  if (!is.null(lines)) {
    p <- p +
      ggplot2::geom_segment(data = lines, aes(x = .data$cutoff, xend = .data$cutoff, y = -Inf,
                                              yend = .data$top, colour = .data$kind),
                            linetype = "dashed", alpha = .6) +
      ggplot2::geom_rect(data = lines, aes(xmin = .data$start, xmax = .data$end,
                                           ymin = .data$lower, ymax = .data$upper,
                                           fill = .data$kind), alpha = .15) +
      ggplot2::geom_segment(data = lines, aes(x = .data$start, xend = .data$end, y = .data$delta,
                                              yend = .data$delta, colour = .data$kind)) +
      ggplot2::geom_segment(data = lines, aes(x = .data$start, xend = .data$start, y = .data$delta,
                                              yend = .data$label_y, colour = .data$kind),
                            linewidth = .25, show.legend = FALSE) +
      ggplot2::geom_text(data = lines, aes(x = .data$start, y = .data$label_y,
                                           label = paste0(" ", .data$review_id), colour = .data$kind),
                         hjust = 0, size = 3, show.legend = FALSE) +
      ggplot2::expand_limits(x = max(lines$label_end)) +
      ggplot2::scale_colour_manual(values = colours, name = NULL) +
      ggplot2::scale_fill_manual(values = colours, name = NULL)
  }
  p + ggplot2::geom_linerange(data = points, aes(x = .data$year, ymin = .data$lower,
                                                 ymax = .data$upper), colour = "grey60") +
    ggplot2::geom_point(data = points, aes(x = .data$year, y = .data$estimate,
                                           shape = .data$pooled), fill = "white", size = 2) +
    ggplot2::scale_shape_manual(values = c("not pooled" = 16, "pooled by a review" = 21),
                                name = NULL, drop = FALSE) +
    ggplot2::facet_wrap(~relation, scales = "free_y") +
    ggplot2::scale_x_continuous(breaks = function(lim) unique(round(pretty(lim)))) +
    ggplot2::labs(x = "Publication year", y = "Estimate (analysis scale)",
                  caption = paste("Bars: 95% sampling intervals. Bands: commitment +/- 1.96",
                                  "predictive SD of a true effect. Dashed: cutoff years.")) +
    ggplot2::theme_minimal(base_size = 12) + ggplot2::theme(legend.position = "bottom")
}

# Heights of the review names above the panel's data. Each name starts at its
# review's year and stands higher than every later review that starts within its
# width, so no name covers another and no joining line crosses a name. The width
# of a name is a guess for a plot about 7 inches wide.
place_labels <- function(lines, points) {
  columns <- ggplot2::wrap_dims(length(unique(c(points$relation, lines$relation))))[2L]
  years <- range(points$year, lines$start, lines$end, lines$cutoff, na.rm = TRUE)
  lines$label_end <- lines$start + max(1, diff(years)) * .015 * columns * (nchar(lines$review_id) + 1)
  lines$top <- lines$label_y <- NA_real_
  for (r in unique(lines$relation)) {
    own <- points$relation == r
    i <- which(lines$relation == r)
    i <- i[order(-lines$start[i])]
    y <- range(points$lower[own], points$upper[own], lines$lower[i], lines$upper[i], na.rm = TRUE)
    row <- integer()
    for (k in seq_along(i)) {
      later <- lines$start[i[seq_len(k - 1L)]] < lines$label_end[i[k]]
      row[k] <- max(0L, row[later]) + 1L
    }
    step <- .065 * max(diff(y), 1e-8)
    lines$top[i] <- y[2L] + .4 * step
    lines$label_y[i] <- y[2L] + step * row
  }
  lines
}

review_accuracy_plot <- function(x, score) {
  if (is.null(score)) score <- default_score(x)
  score <- check_score(x, score)
  d <- x$rows
  rv <- x$reviews
  several <- length(unique(rv$relation)) > 1L
  parts <- lapply(seq_len(nrow(rv)), function(c) {
    rows <- d$review_id == rv$review_id[c] & d$relation == rv$relation[c]
    if (!any(rows & d$included & !is.na(d[[score]]))) return(NULL)
    f <- x
    f$rows <- d[rows, , drop = FALSE]
    t <- qtp_trajectory(f, score)
    t$review <- if (several) paste0(rv$review_id[c], " (", rv$relation[c], ")") else rv$review_id[c]
    t
  })
  t <- do.call(rbind, parts)
  if (is.null(t)) stop("No included row has a '", score, "' score to plot", call. = FALSE)
  t$review <- factor(t$review, unique(t$review))
  skill <- score %in% skill_scores
  value <- if (skill) "cumulative" else "mean_score"
  t <- t[!is.na(t[[value]]), , drop = FALSE]
  p <- ggplot2::ggplot(t, ggplot2::aes(x = .data$year, y = .data[[value]]))
  if (skill) p <- p + ggplot2::geom_hline(yintercept = 0, colour = "grey50")
  p + ggplot2::geom_line(colour = review_colours[["review"]]) +
    ggplot2::geom_point(colour = review_colours[["review"]], size = 1.5) +
    ggplot2::facet_wrap(~review) +
    ggplot2::scale_x_continuous(breaks = function(lim) unique(round(pretty(lim)))) +
    ggplot2::labs(x = "Sample publication year",
                  y = paste(if (skill) "Cumulative" else "Mean", score_label(score))) +
    ggplot2::theme_minimal(base_size = 12)
}
