# Printing and tables of qtp_check objects.

check_collapse_labels <- function(x) {
  st <- x$settings
  method <- st$tau_method %||% "DL"
  c(tau_dl_outside_ci = sprintf("%s tau lies outside its Q-profile %d%% CI", method, round(100 * st$level)),
    tau_estimator_ratio = sprintf("PM tau differs from DL tau by more than a factor of %.2f",
                                  st$thresholds$tau_ratio[2L]),
    tau_influential_row = sprintf("one estimate moves %s tau by more than a factor of %.2f", method,
                                  st$thresholds$tau_ratio[2L]),
    coverage_narrow = "Commitment intervals too narrow", coverage_wide = "Commitment intervals too wide",
    ref_coverage_narrow = "Reference intervals too narrow (model check)",
    ref_coverage_wide = "Reference intervals too wide (model check)",
    founder_deviation = "Commitment far from its later evidence", trend = "Estimates drift over time",
    effect_type = "Effect types differ", published_vs_recomputed = "Published estimate differs from its members")
}

# Verdict labels for severities, used by print() and summary().
check_verdict_labels <- c(skipped = "N/A", ok = "PASS", note = "NOTE", warning = "WARN", serious = "FAIL")

# What to do or try next when a check does not pass, by check.
check_advice <- c(
  duplicate_values = "Re-read the source table: values repeated across relations usually mean a copied or shifted block. Correct or drop the block before reading any score; as.data.frame(x, what = \"duplicate_pairs\") lists the pairs.",
  ci_consistency = "Compare the estimate, CI and SE columns with the source; an estimate outside its own interval or a missing bound usually means a column shift. Recompute SEs from intervals with qtp_se_from_ci().",
  sign_suspect = "Check the primary study for a reverse-coded scale or a lost minus sign, and correct it from the source. If it is genuine, report results with and without the row.",
  outliers = "Inspect the listed rows in the source; if they are genuine, report the scores with and without them (see the influence checks).",
  se_rounding = "Where the source gives N, recompute the SE from it (qtp_fisher_z(r, n)) instead of from a rounded interval; treat log scores and HQ of these rows with caution.",
  implied_n = "An SE implying fewer than 10 participants (or far more than reported) is usually an extraction error or a different metric: check the source and recompute the SE.",
  within_relation_duplicates = "Remove exact duplicates from the input unless they are genuinely distinct samples.",
  tau_dl_outside_ci = "DL tau is unreliable in these relations (often one row with a tiny SE dominates). Compare with PM or REML in x$tau and x$tau_sensitivity, and check the most influential row.",
  tau_estimator_ratio = "The tau estimators disagree: report results under both DL and PM (x$tau_sensitivity) and avoid conclusions that depend on the choice.",
  tau_influential_row = "One estimate drives tau: check that row (data integrity), and report results with it removed.",
  tau_k_small = "With 2-4 estimates tau is barely identified, and with 2 the commitment's coverage is guaranteed. Report these relations as descriptive, or supply a common tau.",
  tau_fallback = "These rows borrowed tau from other relations or used 0: supply a tau for them, or report their scores separately.",
  tau_sensitivity = "Conclusions change with the tau estimator: report both sets of results (x$tau_sensitivity) and avoid claims that depend on the choice.",
  tau_hindsight = "Scores change when a row is left out of its own tau, so hindsight tau is informing the score: report the leave-one-out results or refit with tau = \"prequential\".",
  icc_z = "Rows from the same source are correlated: read mean z, coverage and the PIT tests as optimistic. Use the cluster-robust SEs in summary(fit), or analyse one row per source.",
  icc_skill = "Skill SEs are already clustered by source; report the effective sample size alongside n.",
  cluster_df = "Too few effective clusters for reliable cluster-robust tests: report skill descriptively, or add independent sources before testing.",
  few_clusters_relation = "Relation-level results rest on few sources: interpret program-level aggregates (qtp_aggregate(fit, \"program\")) and treat relation results as descriptive.",
  overlap = "Primary-study overlap between estimates is unknown. List primary studies, or use the study-level checkpoint mode (qtp_samples(), qtp_reviews()), which accounts for shared samples.",
  pit_commitment = "The commitments' predictive distributions do not fit the later evidence. Use the coverage, tails and founder checks to tell bias (location) from overconfidence (spread); this is a finding about the commitments, not a reason to drop rows.",
  pit_reference = "The model shared by both forecasters (normal errors, this tau) fits poorly: check outliers and tau, and consider analysing correlations on the Fisher z scale.",
  pit_interpretation = "Read the commitment calibration together with the reference result, as the message states.",
  tails = "Too many estimates fall in one tail: the commitments are biased in that direction. See founder_deviation and trend.",
  coverage_narrow = "Commitment intervals are too narrow: the commitment is off-centre or overconfident. Compare with founder_deviation; if overconfidence is the issue, state a larger commitment SD.",
  coverage_wide = "Commitment intervals are too wide, so the scores are lenient: tau may be inflated (see the heterogeneity checks) or the commitment SD too large.",
  ref_coverage_narrow = "The reference forecaster is overconfident here, so tau is probably too small for this relation: check the tau estimator and dependence.",
  ref_coverage_wide = "The reference forecaster is too cautious here, so tau is probably inflated for this relation: check the heterogeneity flags and compare with PM tau.",
  scale_bounds = "Predictive intervals extend past |r| = 1: analyse correlations on the Fisher z scale (qtp_fisher_z()), which keeps forecasts inside the bounds.",
  effect_type = "Observed, corrected and partial effects are not comparable: convert them to one type, or score them as separate relations. Add an effect_type column if it is missing.",
  founder_deviation = "The commitment lies far from the later evidence. Check that it uses the same effect type and metric (for example a disattenuated founder); for an empirical benchmark, consider a later or theory-derived starting point.",
  trend = "Estimates drift over time: changes in measures, designs or populations may be confounded with theory change. Check moderators, or score within periods (qtp_periods()).",
  pet = "Descriptive only: a small-study pattern in study-level data suggests publication bias. Compare scores on large studies only.",
  labels_case = "Harmonise relation labels: case variants split one relation into several.",
  labels_variants = "Labels with suffixes (for example _beta or _Z) are usually different effects; recode them as separate relations or merge them deliberately.",
  labels_single = "Single-row relations cannot be scored; drop them or merge them with their base relation if they measure the same effect.",
  converted_rows = "Rows converted from d or odds ratios carry conversion assumptions: check them, or score them separately.",
  published_vs_recomputed = "The review's published estimate differs from the pool of its members: check membership, the metric (r or z; observed or corrected) and double-counted dependent rows.",
  influence = "The result depends on one unit: report it with and without that unit, and check that unit's data (see data integrity).",
  skill_log_tails = "Log skill is driven by a few extreme rows: lead with CRPS skill, which is robust, and report the median log skill.",
  hq = "HQ/TQ measure evidence against zero, not accuracy: report them only as legacy metrics.",
  hq_dead_zone = "Many Wald decisions are inconclusive: report HQ/TQ as legacy metrics alongside the accuracy scores.",
  hq_tau_decisions = "HQ ignores heterogeneity, and many decisions change once tau is included: do not base conclusions on HQ/TQ.",
  hq_concentration = "A few rows dominate TQ: report the top contributors, and lead with accuracy scores.",
  hq_bf_tau = "Some Bayes factors favour the commitment although it is further from the estimate than zero: use the tau-aware Bayes factor.",
  hq_se_rounding = "Rows with rounded SEs carry much of HQ: recompute their SEs from N before reporting HQ.")

# Advice for one check name (influence checks share one entry).
check_advice_for <- function(check) {
  key <- ifelse(startsWith(check, "influence_"), "influence", check)
  out <- unname(check_advice[key])
  out[is.na(out)] <- ""
  out
}

#' Print, summarize and tabulate assumption checks
#'
#' `print()` gives an overview: one line per assumption with a verdict, and
#' the names of the checks that did not pass. `print(x, detail = TRUE)` gives
#' the detailed view: every test's result in plain language with its
#' statistic and pass rule, grouped by assumption and sorted from FAIL to
#' NOTE, each followed by a recommendation of what to do or try next. When
#' one check flags more than 3 relations with the same verdict they are
#' collapsed into one line. `summary()` returns one row per check with its
#' verdict and advice, and `as.data.frame()` returns the findings or any
#' other table of the result.
#'
#' Verdicts map the severities of the findings: FAIL (serious; the
#' assumption is likely violated), WARN (warning; a possible problem), NOTE
#' (note; passed, with a caveat to read), PASS (ok) and N/A (skipped; the
#' check could not be run on this fit). A check's verdict is that of its
#' worst finding, and an assumption's verdict is that of its worst check.
#'
#' @param x,object A `qtp_check` object.
#' @param detail Print the detailed view (test results and advice) instead
#'   of the overview.
#' @param all Print every finding of the detailed view, including those
#'   that passed, without collapsing. Implies `detail = TRUE`.
#' @param width Line width for wrapping.
#' @param row.names,optional Passed to [as.data.frame()].
#' @param what `"flags"` (default; one row per finding), `"checks"` (one row
#'   per check with its verdict, worst severity, number of findings and advice), the name of
#'   any table of the result (for example `"tau"`, `"coverage"` or
#'   `"founder"`), `"duplicates"` (the links between relations) or
#'   `"duplicate_pairs"` (the repeated values).
#' @param ... Unused.
#' @return `print()` returns `x` invisibly; `summary()` and
#'   `as.data.frame()` return data frames.
#' @family program
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp(tpb, founder = "provided"))
#' chk <- qtp_check(fit, checks = c("heterogeneity", "dependence"), B = 0)
#' print(chk)
#' print(chk, detail = TRUE)
#' summary(chk)
#' as.data.frame(chk, what = "dependence")
#' @name print.qtp_check
#' @export
print.qtp_check <- function(x, detail = FALSE, all = FALSE, width = getOption("width"), ...) {
  st <- x$settings
  f <- x$flags
  w <- st$words
  width <- max(40L, width)
  line <- function(txt) cat(strwrap(txt, width = width, exdent = 2L), sep = "\n")
  line(sprintf("Assumption checks for a %s: %d %s (%d with skill) from %d %s in %d %s", st$fit_class,
               st$n_scored, w$rows, st$n_skill, st$clusters, w$clusters, st$relations, w$groups))
  tau <- if (st$tau == "supplied") "tau = supplied" else sprintf("tau = '%s' (%s)", st$tau, st$tau_method)
  draws <- if (!"calibration" %in% st$checks) "not run" else if (st$B > 0L)
    sprintf("%d draws, seed %d", st$B, st$seed) else "none (B = 0)"
  line(sprintf("%s; auxiliary tau for checks: %s; resampling: %s", tau, st$aux_tau, draws))
  worst <- check_worst(f)
  tab <- table(factor(as.character(worst$severity), check_severity_levels))
  line(sprintf("%d checks: %d FAIL, %d WARN, %d NOTE, %d PASS, %d N/A (%d findings in x$flags)",
               nrow(worst), tab[["serious"]], tab[["warning"]], tab[["note"]], tab[["ok"]], tab[["skipped"]],
               nrow(f)))
  vl <- check_verdict_labels
  if (!detail && !all) {
    cat("\n")
    for (a in names(check_assumption_labels)) {
      g <- worst[as.character(worst$assumption) == a, , drop = FALSE]
      if (!nrow(g)) next
      sev <- check_severity_levels[max(as.integer(g$severity))]
      head <- sprintf("  %-4s  %d. %s (%d %s)", vl[[sev]], match(a, names(check_assumption_labels)),
                      check_assumption_labels[[a]], nrow(g), if (nrow(g) == 1L) "check" else "checks")
      cat(head, "\n", sep = "")
      bad <- g[g$severity >= "note", , drop = FALSE]
      bad <- bad[order(-as.integer(bad$severity)), , drop = FALSE]
      if (nrow(bad)) {
        parts <- vapply(split(bad$check, factor(as.character(bad$severity), rev(check_severity_levels)),
                              drop = TRUE),
                        function(v) paste(unique(v), collapse = ", "), character(1))
        txt <- paste0(tolower(vl[names(parts)]), ": ", parts, collapse = "; ")
        cat(strwrap(txt, width = width, indent = 8L, exdent = 10L), sep = "\n")
      }
    }
    cat("\n")
    line("FAIL = assumption likely violated; WARN = possible problem; NOTE = passed, with a caveat to read; PASS = no problem found; N/A = could not be tested.")
    line("print(x, detail = TRUE) shows each test's result and what to try next; summary(x) gives one row per check with its verdict and advice.")
    return(invisible(x))
  }
  tag <- c(serious = "[FAIL]", warning = "[WARN]", note = "[NOTE]", ok = "[PASS]", skipped = "[N/A] ")
  emit <- function(sev, txt) {
    lines <- strwrap(txt, width = width, indent = 9L, exdent = 9L)
    lines[1L] <- paste0("  ", tag[[sev]], " ", substring(lines[1L], 10L))
    cat(lines, sep = "\n")
  }
  try_line <- function(txt) if (nzchar(txt))
    cat(strwrap(paste("Try:", txt), width = width, indent = 9L, exdent = 14L), sep = "\n")
  labels <- check_collapse_labels(x)
  for (a in names(check_assumption_labels)) {
    g <- f[as.character(f$assumption) == a, , drop = FALSE]
    if (!nrow(g)) next
    gw <- worst[as.character(worst$assumption) == a, , drop = FALSE]
    sev_a <- check_severity_levels[max(as.integer(gw$severity))]
    cat("\n", match(a, names(check_assumption_labels)), ". ", check_assumption_labels[[a]], ": ",
        vl[[sev_a]], "\n", sep = "")
    gw <- gw[order(-as.integer(gw$severity)), , drop = FALSE]
    for (ck in gw$check) {
      gc <- g[g$check == ck, , drop = FALSE]
      gc <- gc[order(-as.integer(gc$severity)), , drop = FALSE]
      show <- if (all) gc else gc[gc$severity >= "note", , drop = FALSE]
      if (!nrow(show)) next
      done <- character()
      for (i in seq_len(nrow(show))) {
        r <- show[i, ]
        sev <- as.character(r$severity)
        same <- show[show$severity == r$severity & show$scope %in% c("relation", "review"), , drop = FALSE]
        if (!all && r$scope %in% c("relation", "review") && nrow(same) > 3L) {
          if (sev %in% done) next
          done <- c(done, sev)
          lab <- if (ck %in% names(labels)) labels[[ck]] else ck
          emit(sev, sprintf("%s in %d %s: %s.", lab, nrow(same),
                            if (r$scope == "relation") "relations" else "groups",
                            chk_list(sprintf("%s (%s %s)", same$id, same$statistic,
                                             formatC(same$value, digits = 2, format = "f")), 6L)))
        } else {
          emit(sev, if (sev %in% c("ok", "skipped") || is.na(r$statistic)) r$message else
            sprintf("%s [%s = %s; threshold: %s]", r$message, r$statistic,
                    formatC(r$value, digits = 3, format = "g"), r$threshold))
        }
      }
      if (any(show$severity >= "note")) try_line(check_advice_for(ck))
    }
    if (!all) {
      okr <- g[g$severity == "ok" & !g$check %in% g$check[g$severity != "ok"], , drop = FALSE]
      if (nrow(okr)) emit("ok", paste(unique(okr$check), collapse = ", "))
      skc <- g[g$severity == "skipped", , drop = FALSE]
      if (nrow(skc)) emit("skipped", paste(unique(skc$message), collapse = " "))
    }
  }
  tables <- c("tau", "tau_sensitivity", "dependence", "calibration", "coverage", "scale", "influence",
              "founder", "trend", "labels", "duplicates", "ci", "sign", "hq")
  tables <- tables[!vapply(x[tables], function(t) is.null(t) || (is.list(t) && !is.data.frame(t) &&
                                                                   all(vapply(t, is.null, logical(1)))),
                           logical(1))]
  if (length(tables)) {
    cat("\n")
    line(paste0("Tables: ", paste0("x$", tables, collapse = ", "), "; summary(x) gives one row per check."))
  }
  invisible(x)
}

# Worst severity and number of findings per (assumption, check).
check_worst <- function(f) {
  if (!nrow(f)) return(data.frame(assumption = factor(character(), names(check_assumption_labels)),
                                  check = character(), severity = factor(character(), check_severity_levels,
                                                                         ordered = TRUE),
                                  findings = integer(), verdict = character(), advice = character(),
                                  stringsAsFactors = FALSE)[c("assumption", "check", "verdict", "severity",
                                                              "findings", "advice")])
  key <- paste(f$assumption, f$check, sep = "\r")
  first <- !duplicated(key)
  groups <- split(seq_len(nrow(f)), factor(key, levels = unique(key)))
  out <- data.frame(assumption = f$assumption[first], check = f$check[first],
                    severity = factor(check_severity_levels[vapply(groups, function(i) max(as.integer(f$severity[i])),
                                                                   integer(1))],
                                      check_severity_levels, ordered = TRUE),
                    findings = lengths(groups, use.names = FALSE), stringsAsFactors = FALSE)
  out$verdict <- unname(check_verdict_labels[as.character(out$severity)])
  out$advice <- ifelse(out$severity >= "note", check_advice_for(out$check), "")
  out <- out[c("assumption", "check", "verdict", "severity", "findings", "advice")]
  out <- out[order(as.integer(out$assumption)), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' @rdname print.qtp_check
#' @export
summary.qtp_check <- function(object, ...) as.data.frame(object, what = "checks")

#' @rdname print.qtp_check
#' @export
as.data.frame.qtp_check <- function(x, row.names = NULL, optional = FALSE, what = "flags", ...) {
  tables <- setdiff(names(x), c("settings", "duplicates", "overlap"))
  valid <- c("checks", tables, "duplicates", "duplicate_pairs", "overlap")
  if (!is.character(what) || length(what) != 1L || !what %in% valid)
    stop("what must be one of ", paste0("'", valid, "'", collapse = ", "), call. = FALSE)
  tab <- switch(what,
                checks = check_worst(x$flags),
                duplicates = x$duplicates$links,
                duplicate_pairs = x$duplicates$pairs,
                overlap = if (is.null(x$overlap)) NULL else as.data.frame(x$overlap, stringsAsFactors = FALSE),
                x[[what]])
  if (is.null(tab))
    stop("x$", what, " is empty: its check was skipped or not run (see x$flags)", call. = FALSE)
  as.data.frame(tab, row.names = row.names, optional = optional)
}
