#' Why a review beat or trailed the running meta-analysis
#'
#' Splits each review's skill against the cumulative meta-analysis into
#' three parts: how the review analyzed its samples, which earlier samples
#' it selected, and what was published after its cutoff.
#'
#' For each scored sample \eqn{j} of a review, four forecasters are scored
#' with the same predictive form (see [qtp_reviews()]): the published
#' value (pub), the random-effects pool of the review's members in the data
#' (rec), the pool of every sample available to the review, that is its
#' members and the samples published before its cutoff year that it did
#' not pool (avail, leaving out \eqn{j}'s paper), and the cumulative
#' meta-analysis of all earlier samples (cum). With \eqn{S} a score where
#' higher is better, exactly
#' \deqn{S_{pub} - S_{cum} = (S_{pub} - S_{rec}) + (S_{rec} - S_{avail}) +
#'   (S_{avail} - S_{cum}),}
#' that is, total = analysis + selection + recency:
#' * **analysis**: the estimator, corrections, metric, and the members the
#'   data lack (the coverage gap);
#' * **selection**: the inclusion decisions among the samples available
#'   before the cutoff;
#' * **recency**: the evidence that accrued from the cutoff year on
#'   (including samples published in the cutoff year).
#'
#' For the CRPS, \eqn{S} is minus the CRPS; for the log score, the log
#' score. Positive values favor the first-named forecaster: the review
#' (total), its published over its recomputed value (analysis), its
#' members over all available samples (selection), and the samples
#' available at the cutoff over all earlier samples (recency). The total
#' is the skill of the published value against the cumulative
#' meta-analysis, whatever the fit's `commitment` and `reference`.
#'
#' Each part is averaged over the decomposed review-sample pairs, with a
#' standard error clustered by paper (conditional on the forecasts, and
#' unreliable with fewer than 10 papers). `expected_crps` and
#' `expected_log` give the value expected from the difference in precision
#' alone, if both forecasters were calibrated and the effect stable:
#' \eqn{(\sqrt{P_2} - \sqrt{P_1}) / \sqrt{\pi}} and \eqn{\log(P_2/P_1)/2},
#' where \eqn{P_1} and \eqn{P_2} are the predictive variances of the first-
#' and second-named forecaster. Read the signs against these expectations.
#'
#' The decomposed pairs are the included rows of reviews (not theory
#' values) published after the review's cutoff year (status `after_cutoff`
#' or `after_review`) for which all four forecasts exist: a review needs
#' members in the data, and a sample needs earlier samples.
#'
#' @param fit A fit returned by [qtp_reviews()].
#' @param by `"review_id"` (default), `"program"` for one group,
#'   `"relation"`, or any other column of `fit$rows` (for example a
#'   moderator). Rows with a missing value form the group `"<NA>"`.
#' @param x A `qtp_decomposition`.
#' @param digits Decimal places of the printed scores.
#' @param ... Passed to [print.data.frame()].
#' @return A data frame of class `qtp_decomposition` with one row per group
#'   and component (`total`, `analysis`, `selection`, `recency`) and
#'   columns `group`, `component`, `n` (review-sample pairs), `clusters`
#'   (papers), `crps`, `crps_se`, `expected_crps`, `log`, `log_se` and
#'   `expected_log`. Groups follow the order of `fit$reviews` for
#'   `"review_id"` and sorted order otherwise.
#' @family checkpoints
#' @examples
#' samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv",
#'                                 package = "qtpR"), type = "samples")
#' reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv",
#'                                 package = "qtpR"), type = "reviews")
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, tau = .05))
#' qtp_decompose(fit)
#' qtp_decompose(fit, "program")
#' @export
qtp_decompose <- function(fit, by = "review_id") {
  check_review_fit(fit)
  if (!is.character(by) || length(by) != 1L || is.na(by)) stop("by must be a single string",
                                                                 call. = FALSE)
  d <- fit$rows
  if (by != "program" && !by %in% names(d))
    stop("Column '", by, "' not found in fit$rows", moderator_hint(fit, by), call. = FALSE)
  scores <- paste0(rep(c("pub", "rec", "avail", "cum"), each = 2L), c("_crps", "_log"))
  later <- d$included & d$kind == "review" & d$status %in% c("after_cutoff", "after_review") &
    !is.na(d$estimate) & !is.na(d$se)
  keep <- later & stats::complete.cases(d[scores])
  if (!any(keep)) stop(no_decomposition_message(d, later, fit$holdout), call. = FALSE)
  x <- d[keep, , drop = FALSE]
  values <- if (by == "program") rep("program", nrow(x)) else x[[by]]
  keys <- if (by == "review_id") unique(values) else
    sort(unique(values), method = "radix", na.last = TRUE)
  group <- match(values, keys)
  labels <- as.character(keys)
  labels[is.na(labels)] <- "<NA>"
  variance <- function(f) x$se^2 + x[[paste0(f, "_sd")]]^2 + x$tau^2
  components <- list(total = c("pub", "cum"), analysis = c("pub", "rec"),
                     selection = c("rec", "avail"), recency = c("avail", "cum"))
  out <- lapply(seq_along(keys), function(g) {
    i <- which(group == g)
    paper <- x$source_id[i]
    do.call(rbind, lapply(names(components), function(component) {
      first <- components[[component]][1L]
      second <- components[[component]][2L]
      crps_part <- x[[paste0(second, "_crps")]][i] - x[[paste0(first, "_crps")]][i]
      log_part <- x[[paste0(first, "_log")]][i] - x[[paste0(second, "_log")]][i]
      p1 <- variance(first)[i]
      p2 <- variance(second)[i]
      data.frame(group = labels[g], component = component, n = length(i),
                 clusters = length(unique(paper)), crps = mean(crps_part),
                 crps_se = cluster_se(crps_part, paper),
                 expected_crps = mean((sqrt(p2) - sqrt(p1)) / sqrt(pi)),
                 log = mean(log_part), log_se = cluster_se(log_part, paper),
                 expected_log = mean(0.5 * log(p2 / p1)), stringsAsFactors = FALSE)
    }))
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  structure(out, class = c("qtp_decomposition", "data.frame"), by = by,
            mean_crps = mean(as.matrix(x[paste0(c("pub", "rec", "avail", "cum"), "_crps")])))
}

# Why no review-sample pair can be decomposed.
no_decomposition_message <- function(d, later, holdout) {
  start <- "No review-sample pair can be decomposed"
  if (!any(later))
    return(paste0(start, ": no review (as opposed to a theory value) is scored on a sample ",
                  "published after its cutoff year with holdout = '", holdout, "'"))
  lacking <- c(published = sum(later & is.na(d$pub_crps)),
               recomputed = sum(later & is.na(d$rec_crps)),
               available = sum(later & is.na(d$avail_crps)),
               cumulative = sum(later & is.na(d$cum_crps)))
  lacking <- lacking[lacking > 0L]
  paste0(start, ": of the ", sum(later), " review-sample pair(s) scored after the cutoff, ",
         paste0(lacking, " lack a ", names(lacking), " forecast", collapse = ", "),
         ". The recomputed forecast needs the review's members in the data (pooled_in or ",
         "membership =); the available and cumulative forecasts need earlier samples.")
}

#' @rdname qtp_decompose
#' @export
print.qtp_decomposition <- function(x, digits = 5, ...) {
  columns <- c("group", "component", "n", "clusters", "crps", "log")
  mean_crps <- attr(x, "mean_crps") %||% 0
  table <- structure(as.data.frame(x), by = NULL, mean_crps = NULL)
  scores <- intersect(c("crps", "crps_se", "expected_crps", "log", "log_se", "expected_log"),
                      names(table))
  for (column in scores) {
    v <- table[[column]]
    # the CRPS has the units of the estimates, which may be very small
    table[[column]] <- ifelse(is.na(v), "NA", if (grepl("crps", column)) decimals(drop_rounding(v, mean_crps), digits) else
      formatC(v, digits = digits, format = "f"))
  }
  if (!nrow(x) || !all(columns %in% names(x))) {
    print(table, ...)
    return(invisible(x))
  }
  cat("Skill of the published reviews against the cumulative meta-analysis, decomposed\n")
  cat("  total = analysis + selection + recency, for every decomposed review-sample pair:\n")
  cat("    total     = S(published)  - S(cumulative)\n")
  cat("    analysis  = S(published)  - S(recomputed)   estimator, corrections, coverage gap\n")
  cat("    selection = S(recomputed) - S(available)    which available samples were pooled\n")
  cat("    recency   = S(available)  - S(cumulative)   samples from the cutoff year on\n")
  cat("  S is minus the CRPS (crps columns) or the log score (log columns): positive values\n")
  cat("  favor the first-named forecaster. expected_*: the value from precision alone if the\n")
  cat("  effect were stable. SEs are clustered by paper.\n\n")
  print(table, row.names = FALSE, ...)
  invisible(x)
}
