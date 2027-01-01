#' The reporting table of a fit
#'
#' Fills the twelve items of the reporting checklist (Step 9 of
#' `vignette("procedure")`) with what the fit, and optionally its assumption
#' checks, already hold: the data, the settings, the issues, the check
#' verdicts, accuracy and skill, and the software versions. Items that only
#' the analyst can give (the question, the sources of the commitments, rival
#' explanations, revisions and limits) say what to report and where to find
#' it. The function computes nothing new.
#'
#' @param fit A `qtp_fit` from [qtp()] or a `qtp_review_fit` from
#'   [qtp_reviews()].
#' @param check Optional result of [qtp_check()] on the same fit. Without it,
#'   item 6 says to run the checks.
#' @param test Optional result of [qtp_test()] on the same fit. With it, the
#'   table gets one more item: how many of the stated numbers are off, hold, or
#'   stay open.
#' @return A data frame with one row per item and columns `item`, `topic`,
#'   `report` (the text to report, or what to add) and `from` (where it comes
#'   from).
#' @family program
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
#' qtp_report(fit)[c("topic", "report")]
#' @export
qtp_report <- function(fit, check = NULL, test = NULL) {
  if (!inherits(fit, c("qtp_fit", "qtp_review_fit")))
    stop("Supply a fit from qtp() or qtp_reviews()", call. = FALSE)
  if (!is.null(check) && !inherits(check, "qtp_check"))
    stop("check must be the result of qtp_check()", call. = FALSE)
  if (!is.null(test) && (!inherits(test, "qtp_test") || is.null(attr(test, "bf_cut"))))
    stop("test must be the result of qtp_test()", call. = FALSE)
  review <- inherits(fit, "qtp_review_fit")
  s <- summary(fit)
  x <- if (review) s[is.na(s$review_id), , drop = FALSE] else s
  d <- fit$rows
  f <- function(v, digits = 3) ifelse(is.na(v), "NA", formatC(v, digits = digits, format = "f"))
  # scores in the units of the estimates, which may be very small
  u <- function(v) ifelse(is.na(v), "NA", decimals(drop_rounding(v, x$mean_crps), 3))
  analyst <- function(what) paste("Add:", what)
  count <- function(n, word) sprintf("%d %s%s", n, word, if (n == 1L) "" else "s")
  # one year, or the first and the last
  years <- paste(unique(range((if (review) fit$samples else d)$year, na.rm = TRUE)), collapse = "-")
  scored <- d$included %in% TRUE & !is.na(d$crps)
  data_text <- if (review)
    sprintf("%s from %s, %s; %s scored (%s, %s).",
            count(length(unique(paste(fit$samples$relation, fit$samples$sample_id))), "sample"),
            count(length(unique(fit$samples$paper_id)), "paper"), years,
            count(sum(scored), "review-sample pair"),
            count(length(unique(paste(d$relation, d$sample_id)[scored])), "sample"),
            count(length(unique(d$paper_id[scored])), "paper")) else
    sprintf("%s from %s, %s, in %s; %d included, %d scored (from %s).",
            count(nrow(d), "row"), count(length(unique(d$source_id)), "source"), years,
            count(length(unique(d$relation)), "relation"), sum(d$included), sum(scored),
            count(x$scored_sources, "source"))
  tau <- d$tau[scored]
  tau_text <- sprintf("tau = %s%s", tau_label(fit$tau),
                      if (length(tau) && any(!is.na(tau)))
                        sprintf(" (values %s to %s over the scored rows)", decimals(min(tau, na.rm = TRUE), 3),
                                decimals(max(tau, na.rm = TRUE), 3)) else "")
  # one correlation per relation; a single one is given without its name
  cor <- if (review) fit$paper_cor_used
  cor_text <- if (length(cor) == 1L) sprintf(", within-paper correlation %s", f(cor, 2)) else if (length(cor))
    sprintf(", within-paper correlation %s", paste(sprintf("%s (%s)", f(cor, 2), names(cor)), collapse = ", ")) else ""
  settings <- paste0(sprintf("commitment = '%s', holdout = '%s', reference = '%s', ", fit$commitment, fit$holdout,
                             fit$reference), tau_text,
                     cor_text, ".")
  issues <- if (length(fit$issues)) sprintf("%d issue(s): %s", length(fit$issues), paste(fit$issues, collapse = " | ")) else "No issues."
  to_add <- c(if (length(fit$issues)) "how each issue was resolved", if (review) "where the membership of each review comes from")
  if (length(to_add)) issues <- paste(sub("[.]?$", ".", issues), analyst(paste0(paste(to_add, collapse = ", and "), ".")))
  checks <- if (is.null(check)) analyst("run qtp_check(fit), pass it as `check`, and report what was done about each FAIL, WARN and note past an untested cut-off.") else {
    w <- summary(check)
    n <- table(factor(as.character(w$severity), check_severity_levels))
    open <- w$check[w$severity %in% c("serious", "warning") | w$untested_cutoff %in% TRUE]
    sprintf("%d checks: %d FAIL, %d WARN, %d NOTE, %d PASS, %d N/A.%s", nrow(w), n[["serious"]], n[["warning"]],
            n[["note"]], n[["ok"]], n[["skipped"]],
            if (length(open)) sprintf(" Say what was done about: %s.", paste(unique(open), collapse = ", ")) else "")
  }
  accuracy <- if (!isTRUE(x$accuracy_n > 0)) "No scored rows." else
    paste0(sprintf("%d scored; mean absolute error %s, mean CRPS %s, 95%% coverage %s, mean z %s, mean z^2 %s.",
                   x$accuracy_n, u(x$mean_absolute_error), u(x$mean_crps), f(x$coverage_95), f(x$mean_z),
                   f(if (is.null(x$mean_z2)) NA else x$mean_z2)),
           if (isTRUE(x$skill_sources == 1L))
             sprintf(" Skill against the reference: CRPS %s, log score %s, from 1 cluster (an SE needs 2 or more).",
                     u(x$skill_crps), f(x$skill_log)) else if (isTRUE(x$skill_sources > 0))
             sprintf(" Skill against the reference: CRPS %s (SE %s), log score %s (SE %s), from %s.",
                     u(x$skill_crps), u(x$skill_crps_se), f(x$skill_log), f(x$skill_log_se),
                     count(x$skill_sources, "cluster")) else "",
           paste0(" ", tau_caution(fit$tau, attr(s, "small_relation_rows"), if (review) "samples" else "estimates",
                                   tested = !review), collapse = ""))
  # reviews and theory values with a commitment, named as in print(fit)
  committed <- if (review)
    fit$reviews[!fit$reviews$commitment_status %in% c("no_published_estimate", "no_members_in_data"), ]
  n_kind <- function(kind) length(unique(committed$review_id[committed$kind == kind]))
  rows <- list(
    c("Question and claim", analyst("the question in one sentence, and the claim the commitment type supports."), "Step 1"),
    c("Commitments", paste(if (review)
      sprintf("%s from %s in %s.", count(nrow(committed), "commitment"),
              paste(c(if (n_kind("review")) count(n_kind("review"), "review"),
                      if (n_kind("theory")) count(n_kind("theory"), "theory value")), collapse = " and "),
              count(length(unique(committed$relation)), "relation")) else
      sprintf("%s in %s.", count(nrow(unique(d[scored, c("relation", "delta"), drop = FALSE])), "scored commitment"),
              count(length(unique(d$relation[scored])), "relation")),
      analyst(paste("for each, the value and scale, stated uncertainty, year, source and page; how the commitments",
                    "were found; and any known commitment that was left out, with the reason."))), "the data sheet, Step 2"),
    c("Data", paste(data_text, analyst(paste("the definition of a sample or row, how the studies were found and selected,",
                                             "and who coded them, with their agreement."))), "print(fit)"),
    c("Issues", issues, "fit$issues, qtp_diagnostics(fit)"),
    c("Scoring settings", paste(settings, analyst("which of these settings, relations and commitments were chosen before the scores were seen.")),
      "print(fit)"),
    c("Assumption checks", checks, "qtp_check(fit)"),
    c("Accuracy and skill", sub(" $", "", accuracy), "summary(fit)"),
    c("Progress", if (review) analyst("the answers per pair, the pooled test, draws, seed and Monte Carlo SEs.") else
      "Not part of qtp() fits; see qtp_reviews() and qtp_progress().", "qtp_progress()"),
    c("Rival explanations", analyst("strata, decomposition and every sensitivity analysis, including those that change the conclusion."), "Step 7, qtp_sensitivity(fit)"),
    c("Revisions", analyst("both values and dates, the common observations, the gain and its SE, if a commitment was revised."), "qtp_compare(), qtp_progress()"),
    c("Software", paste(sprintf("qtpR %s, %s.", utils::packageVersion("qtpR"), R.version.string),
                        analyst("the data files and the analysis code.")), "packageVersion(\"qtpR\"), sessionInfo()"),
    c("Limits", analyst("what the data cannot show, and which claim is not made."), "Steps 1, 4 and 7"))
  if (!is.null(test)) {
    n <- table(factor(test$reading[!is.na(test$p)], c("off", "holds", "mixed", "not decided")))
    test_text <- paste0(
      count(sum(n), "number"), " tested", if (sum(n)) paste0(": ", paste(n[n > 0], names(n)[n > 0], collapse = ", ")),
      if (any(is.na(test$p))) sprintf("; %d not tested", sum(is.na(test$p))),
      sprintf(". A t test with one mean per source%s, and a Bayes factor against other values (Cauchy distribution with a width of %s standard deviations; clear from %s or 1/%s on).",
              if (sum(n) > 1L || any(test$p_holm != test$p, na.rm = TRUE)) " (Holm's correction)" else "", format(round(attr(test, "width"), 2)),
              format(attr(test, "bf_cut")), format(attr(test, "bf_cut"))),
      if (any(test$copied & !is.na(test$p))) sprintf(" %s copied from an estimate and tested as claims about the average.",
        if (all(test$copied[!is.na(test$p)])) "The numbers were" else paste0("The numbers of ", paste(test$relation[test$copied & !is.na(test$p)], collapse = ", "), " were")))
    if (sum(n)) test_text <- paste(test_text, analyst("for each number the mean of the later sources with its interval, p and the Bayes factor; both come from the same data."))
    rows <- append(rows, list(c("Test of the stated numbers", test_text, "qtp_test(fit)")), 7L)
  }
  out <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(out) <- c("topic", "report", "from")
  cbind(item = seq_len(nrow(out)), out)
}
