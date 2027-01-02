# Printing and tables of qtp_check objects.

check_collapse_labels <- function(x) {
  st <- x$settings
  method <- st$tau_method %||% "DL"
  c(tau_dl_outside_ci = sprintf("%s tau lies outside its Q-profile %s%% CI", method, format(100 * st$level)),
    tau_estimator_ratio = sprintf("PM tau differs from DL tau by more than a factor of %.2f",
                                  st$thresholds$tau_ratio[2L]),
    tau_influential_row = sprintf("one estimate moves %s tau by more than a factor of %.2f", method,
                                  st$thresholds$tau_ratio[2L]),
    coverage_narrow = "Commitment intervals too narrow", coverage_wide = "Commitment intervals too wide",
    ref_coverage_narrow = "Reference intervals too narrow (model check)",
    ref_coverage_wide = "Reference intervals too wide (model check)",
    founder_deviation = "Commitment far from its later evidence", trend = "Estimates drift over time",
    commitment_off = "Mean of the later estimates rejects a commitment",
    tau_supplied = "The supplied tau does not fit the spread of the estimates",
    effect_type = "Effect types differ", published_vs_recomputed = "Published estimate differs from its members")
}

# Verdict labels for severities, used by print() and summary().
check_verdict_labels <- c(skipped = "N/A", ok = "PASS", note = "NOTE", warning = "WARN", serious = "FAIL")

# What to do or try next when a check does not pass, by check. "{cluster}",
# "{clusters}", "{group}" and "{groups}" are filled with the fit's words
# (x$settings$words: source or paper, relation or review x relation group).
# Where the right advice depends on the fit, check_advice_variants below
# replaces the entry.
check_advice <- c(
  duplicate_values = "Re-read the source table: values repeated across relations usually mean a copied or shifted block. Correct or drop the block before reading any score; as.data.frame(x, what = \"duplicate_pairs\") lists the pairs.",
  ci_consistency = "Compare the estimate, CI and SE columns with the source; an estimate outside its own interval or a missing bound usually means a column shift. Recompute SEs from intervals with qtp_se_from_ci().",
  sign_suspect = "Check the primary study for a reverse-coded scale or a lost minus sign, and correct it from the source. If it is genuine, report results with and without the row.",
  outliers = "Inspect the listed rows in the source and repair errors. If a row is genuine, keep it in the main result. Then leave it out of the data, run qtp() again, and report both results. Say how you chose the row: one far row is often there by chance. The influence checks do not replace this. They leave out only its scores and keep it in the running average.",
  se_rounding = "Where the source gives the sample sizes, recompute the SE from them instead of from a rounded interval; treat log scores and HQ of these rows with caution.",
  implied_n = "An SE implying implausibly few participants (or far more than reported) is usually an extraction error or a different metric: check the source and recompute the SE.",
  within_relation_duplicates = "Remove exact duplicates from the input unless they are genuinely distinct samples.",
  tau_dl_outside_ci = "DL tau is unreliable in these relations (often one row with a tiny SE dominates). Compare it with PM and REML tau in x$tau and with the scores under them in x$tau_sensitivity, and check the most influential row.",
  tau_estimator_ratio = "The tau estimators disagree: report results under both DL and PM (x$tau_sensitivity) and avoid conclusions that depend on the choice.",
  tau_influential_row = "One estimate drives tau: check that row (data integrity), and report results with it removed.",
  tau_k_small = "With few estimates tau is barely identified, and when a relation has only two and the commitment is one of them, its coverage is 100% by construction. Report these relations as descriptive, or supply tau (tau = a number, or a named vector with one value per relation).",
  tau_fallback = "These rows borrowed tau from other relations or used 0: supply tau (tau = a named vector with one value per relation), or report their scores separately.",
  tau_sensitivity = "Descriptive: compare the scores under the fit's tau and under Paule-Mandel tau (x$tau_sensitivity). No threshold for a large change is warranted, so judge whether a conclusion depends on the choice; if it does, report both sets of results.",
  tau_hindsight = "Descriptive: the leave-one-out row shows how much each scored row informs its own tau (x$tau_sensitivity). No threshold for a large change is warranted; if a conclusion depends on it, report the leave-one-out results. A refit with tau = \"prequential\" uses no later row, but its intervals were often too narrow in simulations (see \"Relations with few rows\" in ?qtp).",
  icc_z = "Rows from the same {cluster} look correlated: read mean z, coverage and the PIT tests on all rows as optimistic. Use the cluster-robust (CR2) SEs and p-values for mean z and coverage in x$dependence, or analyze one row per {cluster}.",
  icc_skill = "The skill SEs of summary(fit) are already clustered by {cluster}; report the effective sample size alongside n.",
  cluster_df = "Too few effective clusters for reliable cluster-robust tests: report skill descriptively, or add independent {clusters} before testing.",
  few_clusters_relation = "Results of single {groups} rest on few {clusters}: interpret the program-level aggregates (qtp_aggregate(fit, \"program\")) and treat {group} results as descriptive.",
  overlap = "If primary-study overlap is unknown or partly known, list each row's primary studies in a primary_studies column (semicolon-separated IDs). Where sources share primary studies, their rows are not independent: use the study-level checkpoint mode (qtp_samples(), qtp_reviews()), which counts each shared sample once, or drop or merge the overlapping sources.",
  pit_commitment = "The commitments' predictive distributions do not fit the later evidence. Use the coverage, tails and founder checks to tell bias (location) from overconfidence (spread). With few estimates per {group}, the error of an estimated tau can cause this as well. So can skewed or heavy-tailed effects, wrong SEs and selective publication, although the commitment is right. It is not a reason to drop rows.",
  pit_reference = "The model shared by both forecasters (normal errors, this tau) fits poorly: check outliers, tau and the SEs.",
  pit_interpretation = "Read the commitment calibration together with the reference result, as the message states. Look at the distribution of the estimates as well: a wrong commitment and effects that are not normal can give the same finding.",
  tails = "Too many estimates fall in the tails of a forecaster's predictive distribution. When the commitments' misses fall in one tail, the commitments are biased in that direction (see commitment_off and trend); when both forecasters miss, or many rows have |z| > 3, suspect the shared model (tau, SEs, normality) or outliers. Skewed or heavy-tailed effects, gross errors, SEs that are too small and selective publication can cause this although the commitment is right.",
  coverage_narrow = "Commitment intervals are too narrow: the commitment is off-center or overconfident. See commitment_off; if overconfidence is the issue, state a larger commitment SD. Skewed effects, wrong SEs and selective publication can cause this although the commitment is right.",
  coverage_wide = "Commitment intervals are too wide, so the scores are lenient: tau may be inflated (see the heterogeneity checks) or the commitment SD too large. Heavy tails, skew, gross errors and SEs that are too large can cause this although the commitment is right.",
  ref_coverage_narrow = "The reference forecaster is overconfident here, so tau is probably too small for this relation: check the tau estimator and dependence.",
  ref_coverage_wide = "The reference forecaster is too cautious here, so tau may be inflated for this relation: check the heterogeneity flags and compare with PM tau. Heavy tails, skew, gross errors and SEs that are too large give the same finding.",
  scale_bounds = "Predictive intervals extend past |r| = 1: analyze correlations on the Fisher z scale (convert estimates and SEs with qtp_fisher_z(r, n), and the commitments with atanh()); forecasts on z map back inside the bounds.",
  effect_type = "Observed, corrected and partial effects are not comparable: convert them to one type, or score them as separate relations. Add an effect_type column if it is missing.",
  founder_deviation = "The commitment lies far from the later evidence. Check that it uses the same effect type and metric (for example a disattenuated founder); for an empirical benchmark, consider a later or theory-derived starting point. Skewed effects, SEs that are too large and selective publication can cause this although the commitment is right.",
  commitment_off = "The mean of the later estimates differs from a commitment by more than chance explains. This is a result about the commitment: report the mean and its interval (source_mean, source_lo and source_hi in x$founder), and judge whether the miss is large enough to matter. First rule out another effect type or metric. Selective publication also moves this mean.",
  tau_supplied = "The estimates spread more or less than the supplied tau says. Use a tau inside the printed interval, or estimate it (tau = \"relation\"). Estimates of one {cluster} that depend on each other, wrong SEs and effects that are not normal can also cause this.",
  trend = "The estimates change over time. This does not say why: measures, designs or samples may have changed too. Report the change per decade and its p-value (pair_trend_per_decade and pair_trend_p in x$trend). Then compare early and late studies of the same kind, and look at the scores per year (qtp_aggregate(fit, \"year\")). Meta-analyses that share primary studies can cause this finding without any drift.",
  pet = "Descriptive only: a small-study pattern in study-level data can come from selective publication. With several relations one p below .05 is often chance, and a clean result does not show that the record is free of selection. Compare scores on large studies only.",
  significance_line = "More results lie just above the line of significance than expected. Selective publication and stopping once a result is significant both give this. So do results known only as \"n.s.\" that were entered as 0: leave them out. Look for unpublished and preregistered studies, and compare the scores on those. But keep unpublished studies out of this check, because they hide the surplus above the line. The check does not say how much the estimates have moved.",
  labels_case = "Harmonize relation labels: case variants split one relation into several.",
  labels_variants = "Labels with suffixes (for example _beta or _Z) are usually different effects; recode them as separate relations or merge them deliberately.",
  labels_single = "Single-row relations get no tau of their own (they borrow it or are excluded) and give no evidence about change over time; drop them, merge them with their base relation if they measure the same effect, or report them separately.",
  converted_rows = "Rows converted from d or odds ratios carry conversion assumptions: check them, or score them separately.",
  published_vs_recomputed = "The review's published estimate differs from the pool of its members: check membership, the metric (r or z; observed or corrected) and double-counted dependent rows.",
  influence = "The result depends on one unit: check its data (see data integrity). Keep it in the main result. Then leave it out of the data, run qtp() again, and report both results. This check leaves out only its scores and keeps it in the running average and in tau, so it can miss the study that matters. Look also at the rows far from the rest: subset(x$sign, outlier).",
  skill_log_tails = "Mean and median log skill disagree. Report both, next to the CRPS skill, and see which rows cause it (influence). A few extreme rows can distort the CRPS skill against the reference as well.",
  hq = "HQ/TQ measure evidence against zero, not accuracy alone: report them only as legacy metrics.",
  hq_dead_zone = "Many Wald decisions are inconclusive: report HQ/TQ as legacy metrics alongside the accuracy scores.",
  hq_tau_decisions = "HQ ignores heterogeneity, and many decisions change once tau is included: do not base conclusions on HQ/TQ.",
  hq_concentration = "A few rows dominate TQ: report the top contributors, and lead with accuracy scores.",
  hq_bf_tau = "Some Bayes factors favor the commitment although it is further from the estimate than zero: report the tau-aware Bayes factor (given in the message; per row qtp_hq(estimate, sqrt(se^2 + tau^2), delta, delta_se)$log_bf) instead.",
  hq_se_rounding = "Rows with rounded SEs carry much of HQ: recompute their SEs from N before reporting HQ.")

# Advice that depends on the fit: by check, one entry per variant, chosen by
# check_advice_variant().
check_advice_variants <- list(
  outliers = c(
    reviews = "Inspect the listed rows in the source and repair errors. If a row is genuine, keep it in the main result. Then leave it out of the data, run qtp_reviews() again, and report both results. Say how you chose the row: one far row is often there by chance. The influence checks do not replace this. They leave out only its scores and keep it in the running average. A review's published value still contains a sample that it pooled, so look at commitment = \"recomputed\", too."),
  influence = c(
    reviews = "The result depends on one unit: check its data (see data integrity). Keep it in the main result. Then leave it out of the data, run qtp_reviews() again, and report both results. This check leaves out only its scores and keeps it in the running average and in tau, so it can miss the study that matters. Look also at the rows far from the rest: subset(x$sign, outlier). A review's published value still contains a sample that it pooled, so look at commitment = \"recomputed\", too.",
    pair = "The result depends on one pair of a review and a sample: check the data of both (see data integrity). A pair cannot be left out of the data. Leave out its sample or its review, run qtp_reviews() again, and report both results.",
    group = "The result depends on one unit: check its data (see data integrity). Report the result with and without it. The mean without it in the message is what a new run gives, too, unless other relations borrow their tau."),
  se_rounding = c(
    r = "Where the source gives N, recompute the SE of r as (1 - r^2)/sqrt(N - 1) instead of from a rounded interval, or move the whole analysis to Fisher z (qtp_fisher_z(r, n) converts estimates and SEs; convert the commitments too); treat log scores and HQ of these rows with caution.",
    fisher_z = "Where the source gives N, recompute the SE as 1/sqrt(N - 3) (qtp_fisher_z(r, n)$se) instead of from a rounded interval; treat log scores and HQ of these rows with caution."),
  pit_reference = c(
    r = "The model shared by both forecasters (normal errors, this tau) fits poorly: check outliers, tau and the SEs, and consider analyzing the correlations on the Fisher z scale (qtp_fisher_z())."),
  overlap = c(
    unknown = "Primary-study overlap is unknown: list each row's primary studies in a primary_studies column (semicolon-separated IDs), or use the study-level checkpoint mode (qtp_samples(), qtp_reviews()), which counts each shared sample once.",
    partial = "Overlap is only partly known: list the primary studies of every scored row, or use the study-level checkpoint mode (qtp_samples(), qtp_reviews()), which counts each shared sample once.",
    known_shared = "Sources share primary studies, so their rows are not independent: use the study-level checkpoint mode (qtp_samples(), qtp_reviews()), which counts each shared sample once, or drop or merge the overlapping sources and report results both ways."),
  icc_z = c(
    not_shown = "The sign-flip test does not show, or could not test, that rows of one {cluster} are correlated, but the estimated design effect of z is high. The test compares different relations only, so it does not see rows of one {cluster} that are alike within a relation. Samples scored several times and commitments that are off can raise the design effect too. If in doubt, use the cluster-robust (CR2) SEs and p-values for mean z and coverage in x$dependence."),
  skill_log_tails = c(
    sign_only = "The direction of log skill is unclear. Report its mean and its median, next to the CRPS skill, and see which rows cause it (influence)."),
  effect_type = c(
    unknown = "Some effect types are not known, so it is open whether the commitments and the rows they are scored against are of one type: fill in the types that the message names."),
  tau_dl_outside_ci = c(
    no_sensitivity = "DL tau is unreliable in these relations (often one row with a tiny SE dominates). Compare it with PM and REML tau in x$tau, and check the most influential row; to see the scores under another tau, refit with tau set to those values (a named vector with one value per relation)."),
  tau_estimator_ratio = c(
    no_sensitivity = "The tau estimators disagree (DL and PM tau in x$tau): refit with tau set to the PM values (a named vector with one value per relation), report results under both, and avoid conclusions that depend on the choice."))

# The variant of a check's advice that fits the check object x, or NA for
# the entry of check_advice.
check_advice_variant <- function(key, x) {
  if (is.null(x)) return(NA_character_)
  scale <- x$settings$scale %||% NA_character_
  switch(key,
         se_rounding = , pit_reference = scale,
         overlap = x$overlap$state %||% NA_character_,
         icc_z = {
           f <- x$flags[x$flags$check == "icc_z", , drop = FALSE]
           if (any(f$severity == "note" & (is.na(f$value) | f$value >= x$settings$thresholds$icc_p))) "not_shown" else
             NA_character_
         },
         skill_log_tails = {
           l <- x$influence[x$influence$score == "skill_log", , drop = FALSE][1L, ]
           if (isTRUE(abs(l$mean - l$median) > l$se_cr2)) NA_character_ else "sign_only"
         },
         # A table without a mix or a mismatch: the finding is a missing type
         effect_type = if (is.null(x$effect_type) || any(x$effect_type$mixed | x$effect_type$mismatch))
           NA_character_ else "unknown",
         tau_dl_outside_ci = , tau_estimator_ratio =
           if (is.null(x$tau_sensitivity)) "no_sensitivity" else NA_character_,
         NA_character_)
}

# Advice for check names (influence checks share one entry), fitted to the
# check object x when it is given: its scale, overlap state, tables and
# words.
check_advice_for <- function(check, x = NULL) {
  key <- ifelse(startsWith(check, "influence_"), "influence", check)
  out <- unname(check_advice[key])
  reviews <- identical(x$settings$fit_class, "qtp_review_fit")
  for (i in seq_along(key)) {
    v <- if (check[i] %in% c("influence_relation", "influence_review")) "group" else
      if (check[i] == "influence_pair") "pair" else
        if (reviews && key[i] %in% c("outliers", "influence")) "reviews" else check_advice_variant(key[i], x)
    alt <- check_advice_variants[[key[i]]]
    if (!is.na(v) && v %in% names(alt)) out[i] <- alt[[v]]
  }
  out[is.na(out)] <- ""
  w <- if (is.null(x)) NULL else x$settings$words
  words <- c(cluster = w$cluster %||% "source", clusters = w$clusters %||% "sources",
             group = w$group %||% "relation", groups = w$groups %||% "relations")
  for (k in names(words)) out <- gsub(paste0("{", k, "}"), words[[k]], out, fixed = TRUE)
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
#' collapsed into one line. A last `[PASS]` line per assumption names the
#' checks that passed; a check that also has findings with another verdict
#' is listed with the scores or forecasters that passed, for example
#' `influence_row (z)` or `tails (reference)`. `summary()` returns one row
#' per check with its verdict and advice, and `as.data.frame()` returns the
#' findings or any other table of the result.
#'
#' The advice fits the result where the right step depends on it: the
#' effect scale (for example how to recompute a rounded SE), the state of
#' the primary-study overlap (unknown, partly known or shared), whether the
#' fit has the tau-sensitivity table, and the clustering unit (source or
#' paper).
#'
#' Verdicts map the severities of the findings: FAIL (serious; the
#' assumption is likely violated), WARN (warning; a possible problem), NOTE
#' (note; worth reading: descriptive, a known limitation, or a finding too
#' weak for a warning), PASS (ok) and N/A (skipped; the
#' check could not be run on this fit). Only checks whose rule has been
#' tested, or is supported by the literature, can give FAIL or WARN (see
#' "Which checks can warn" in [qtp_check()]). A figure past the cut-off of
#' any other check is a NOTE "past an untested cut-off"; these are printed
#' first among the notes and have `untested_cutoff = TRUE`. So is a finding
#' of a check that can warn where its warning was not tested. Some checks
#' have a level that gives an ordinary note. A check's verdict is that of its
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
#'   per check with its verdict, worst severity, whether a note is past an
#'   untested cut-off, number of findings and advice), the name of
#'   any table of the result (for example `"tau"`, `"coverage"` or
#'   `"founder"`), `"duplicates"` (the links between relations) or
#'   `"duplicate_pairs"` (the repeated values).
#' @param ... Unused.
#' @return `print()` returns `x` invisibly; `summary()` and
#'   `as.data.frame()` return data frames.
#' @family program
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
#' chk <- qtp_check(fit, checks = c("heterogeneity", "dependence"), B = 0)
#' print(chk)
#' print(chk, detail = TRUE)
#' summary(chk)
#' as.data.frame(chk, what = "dependence")
#' @name print.qtp_check
#' @export
print.qtp_check <- function(x, detail = FALSE, all = FALSE, width = getOption("width"), ...) {
  st <- x$settings
  f <- x$flags <- flags_with_cutoff(x$flags)
  w <- st$words
  width <- max(40L, width)
  line <- function(txt) cat(strwrap(txt, width = width, exdent = 2L), sep = "\n")
  line(sprintf("Assumption checks for a %s: %d %s (%d with skill) from %d %s in %d %s", st$fit_class,
               st$n_scored, w$rows, st$n_skill, st$clusters, w$clusters, st$relations, w$groups))
  tau <- if (st$tau == "supplied") "tau = supplied" else sprintf("tau = '%s' (%s)", st$tau, st$tau_method)
  draws <- if (!"calibration" %in% st$checks) "not run" else if (st$B > 0L)
    sprintf("%d draws, seed %d", st$B, st$seed) else "none (B = 0)"
  line(sprintf("%s; auxiliary tau for checks: %s; resampling: %s", tau, st$aux_tau, draws))
  worst <- check_worst(f, x)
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
      if (nrow(bad)) {
        kind <- ifelse(bad$untested_cutoff, "note past an untested cut-off",
                       tolower(vl[as.character(bad$severity)]))
        parts <- vapply(split(bad$check, factor(kind, c("fail", "warn", "note past an untested cut-off", "note")),
                              drop = TRUE),
                        function(v) paste(unique(v), collapse = ", "), character(1))
        txt <- paste0(names(parts), ": ", parts, collapse = "; ")
        cat(strwrap(txt, width = width, indent = 8L, exdent = 10L), sep = "\n")
      }
    }
    cat("\n")
    line("FAIL = assumption likely violated; WARN = possible problem; NOTE = worth reading (descriptive, a known limitation, or a finding too weak for a warning); PASS = no problem found; N/A = could not be tested.")
    if (any(worst$untested_cutoff))
      line("Past an untested cut-off: chance alone may do this often, so it is not a verdict. It may still be a real problem: read these notes first.")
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
    gw <- gw[order(-as.integer(gw$severity), !gw$untested_cutoff), , drop = FALSE]
    for (ck in gw$check) {
      gc <- g[g$check == ck, , drop = FALSE]
      gc <- gc[order(-as.integer(gc$severity), !gc$untested_cutoff), , drop = FALSE]
      # Two passed checks say more than that: studies far from the rest are
      # named although their number can be chance, and a clean result near the
      # line of significance comes with what the test would have found
      far <- ck == "outliers" & gc$severity == "ok" & gc$value > 0
      show <- if (all) gc else
        gc[gc$severity >= "note" | far | ck == "significance_line" & gc$severity == "ok", , drop = FALSE]
      if (!nrow(show)) next
      done <- character()
      for (i in seq_len(nrow(show))) {
        r <- show[i, ]
        sev <- as.character(r$severity)
        kind <- paste(sev, r$untested_cutoff)
        same <- show[paste(show$severity, show$untested_cutoff) == kind &
                       show$scope %in% c("relation", "review"), , drop = FALSE]
        if (!all && r$scope %in% c("relation", "review") && nrow(same) > 3L) {
          if (kind %in% done) next
          done <- c(done, kind)
          lab <- if (ck %in% names(labels)) labels[[ck]] else ck
          emit(sev, sprintf("%s in %d %s%s: %s.", lab, nrow(same),
                            if (r$scope == "relation") "relations" else "groups",
                            if (r$untested_cutoff) " (untested cut-off)" else "",
                            chk_list(sprintf("%s (%s %s)", same$id, same$statistic,
                                             formatC(same$value, digits = 2, format = "f")), 6L)))
        } else {
          emit(sev, if (sev %in% c("ok", "skipped") || is.na(r$statistic)) r$message else
            sprintf("%s [%s = %s; %s: %s]", r$message, r$statistic,
                    formatC(r$value, digits = 3, format = "g"),
                    if (r$untested_cutoff) "untested cut-off" else "threshold", r$threshold))
        }
      }
      if (any(show$severity >= "note") || any(far)) try_line(check_advice_for(ck, x))
    }
    if (!all) {
      okc <- check_pass_names(g[!(g$check == "outliers" & g$value > 0 | g$check == "significance_line"), , drop = FALSE])
      if (length(okc)) emit("ok", paste(okc, collapse = ", "))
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

# Names for the [PASS] line of the findings g of one assumption: every check
# with an ok finding, in order of appearance. A check that also has findings
# with another verdict (skipped included) is qualified by the scores
# (influence checks) or forecasters (tails) whose findings passed.
check_pass_names <- function(g) {
  ok <- g[g$severity == "ok", , drop = FALSE]
  if (!nrow(ok)) return(character())
  stat <- ifelse(is.na(ok$statistic), "", ok$statistic)
  qual <- ifelse(startsWith(stat, "shift_se_"), sub("^shift_se_", "", stat),
                 ifelse(ok$id %in% c("commitment", "reference"), ok$id, NA_character_))
  vapply(unique(ok$check), function(ck) {
    if (!any(g$check == ck & g$severity != "ok")) return(ck)
    q <- unique(qual[ok$check == ck & !is.na(qual)])
    if (length(q)) sprintf("%s (%s)", ck, paste(q, collapse = ", ")) else ck
  }, character(1), USE.NAMES = FALSE)
}

# Objects saved before the column untested_cutoff existed
flags_with_cutoff <- function(f) {
  if (is.data.frame(f) && is.null(f$untested_cutoff)) f$untested_cutoff <- rep(FALSE, nrow(f))
  f
}

# Worst severity and number of findings per (assumption, check), with the
# advice for checks that did not pass, fitted to the check object x.
check_worst <- function(f, x = NULL) {
  if (!nrow(f)) return(data.frame(assumption = factor(character(), names(check_assumption_labels)),
                                  check = character(), severity = factor(character(), check_severity_levels,
                                                                         ordered = TRUE),
                                  untested_cutoff = logical(), findings = integer(), verdict = character(),
                                  advice = character(), stringsAsFactors = FALSE)[
                                    c("assumption", "check", "verdict", "severity", "untested_cutoff",
                                      "findings", "advice")])
  key <- paste(f$assumption, f$check, sep = "\r")
  first <- !duplicated(key)
  groups <- split(seq_len(nrow(f)), factor(key, levels = unique(key)))
  out <- data.frame(assumption = f$assumption[first], check = f$check[first],
                    severity = factor(check_severity_levels[vapply(groups, function(i) max(as.integer(f$severity[i])),
                                                                   integer(1))],
                                      check_severity_levels, ordered = TRUE),
                    untested_cutoff = vapply(groups, function(i) any(f$untested_cutoff[i]), NA, USE.NAMES = FALSE),
                    findings = lengths(groups, use.names = FALSE), stringsAsFactors = FALSE)
  out$untested_cutoff <- out$untested_cutoff & out$severity == "note"
  out$verdict <- unname(check_verdict_labels[as.character(out$severity)])
  out$advice <- ifelse(out$severity >= "note", check_advice_for(out$check, x), "")
  out <- out[c("assumption", "check", "verdict", "severity", "untested_cutoff", "findings", "advice")]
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
                checks = check_worst(flags_with_cutoff(x$flags), x),
                duplicates = x$duplicates$links,
                duplicate_pairs = x$duplicates$pairs,
                overlap = if (is.null(x$overlap)) NULL else as.data.frame(x$overlap, stringsAsFactors = FALSE),
                x[[what]])
  if (is.null(tab))
    stop("x$", what, " is empty: its check was skipped or not run (see x$flags)", call. = FALSE)
  as.data.frame(tab, row.names = row.names, optional = optional)
}

#' Plot the direct test of the commitments
#'
#' Draws the table `founder` of a [qtp_check()] result: for each commitment the
#' mean of its later sources with its interval, and the commitment itself. This
#' is the picture of the check `commitment_off` ("Is a commitment off?" in
#' [qtp_check()]).
#'
#' The short line through a commitment is \eqn{\pm 1.96} times its
#' `commitment_sd`. The color says whether the t test rejects the commitment
#' after Holm's correction (`p_holm` < .05). A commitment copied from an
#' estimate of the data is not tested. A commitment that is not rejected is not
#' confirmed: look at the width of the interval. Commitments with fewer than 3
#' later sources have no interval and are left out.
#'
#' @param x A result of [qtp_check()] that includes the check group
#'   `"comparability"`.
#' @param y,... Unused.
#' @return A ggplot object (ggplot2 must be installed).
#' @family program
#' @examples
#' samples <- read.csv(system.file("extdata", "tpb-ib-samples.csv", package = "qtpR"))
#' reviews <- read.csv(system.file("extdata", "tpb-ib-reviews.csv", package = "qtpR"))
#' members <- read.csv(system.file("extdata", "tpb-ib-membership.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp_reviews(samples, reviews, membership = members))
#' chk <- qtp_check(fit, checks = "comparability", B = 0)
#' if (requireNamespace("ggplot2", quietly = TRUE)) plot(chk)
#' @export
plot.qtp_check <- function(x, y, ...) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) stop("Install ggplot2 to plot checks", call. = FALSE)
  d <- x$founder
  d <- d[!is.na(d$source_lo), , drop = FALSE]
  if (!NROW(d))
    stop("The result has no commitment with later estimates from 3 or more sources to plot. ",
         "The check group 'comparability' makes this table. ",
         "A result that was saved with version 1.0.0 lacks it: run qtp_check() again.", call. = FALSE)
  states <- c("rejected", "not rejected", "not tested (copied from an estimate)")
  d$state <- factor(ifelse(is.na(d$p_holm), states[3L], ifelse(d$p_holm < .05, states[1L], states[2L])), states)
  reviews <- identical(x$settings$fit_class, "qtp_review_fit")
  name <- if (reviews) d$relation else ifelse(is.na(d$anchor), d$relation, paste0(d$relation, " (", d$anchor, ")"))
  # Versions with one name are told apart by their year, then by their number
  again <- name %in% name[duplicated(name)]
  name[again] <- paste0(name[again], ifelse(is.na(d$anchor_year[again]), "", paste0(" ", d$anchor_year[again])))
  number <- stats::ave(seq_along(name), name, FUN = seq_along)
  name <- paste0(name, ifelse(number > 1L, paste0(" #", number), ""))
  name <- paste0(name, "\n", d$sources, if (reviews) " later papers" else " later sources")
  d$name <- factor(name, rev(name))
  aes <- ggplot2::aes
  ggplot2::ggplot(d, aes(y = .data$name)) +
    ggplot2::geom_linerange(aes(xmin = .data$source_lo, xmax = .data$source_hi), colour = "grey60", linewidth = 2.5, alpha = .5) +
    ggplot2::geom_point(aes(x = .data$source_mean), shape = 21, fill = "white", colour = "grey30", size = 2.5) +
    ggplot2::geom_linerange(aes(xmin = .data$delta - stats::qnorm(.975) * .data$commitment_sd,
                                xmax = .data$delta + stats::qnorm(.975) * .data$commitment_sd, colour = .data$state), show.legend = FALSE) +
    ggplot2::geom_point(aes(x = .data$delta, colour = .data$state, shape = .data$state), size = 3) +
    ggplot2::scale_colour_manual(values = stats::setNames(c(plot_colours[["contrast"]], plot_colours[["main"]], "grey55"), states), name = "Commitment") +
    ggplot2::scale_shape_manual(values = stats::setNames(c(17, 18, 15), states), name = "Commitment") +
    ggplot2::labs(x = "Effect (analysis scale)", y = NULL,
                  caption = sprintf("Circle and bar: mean of the later %s with its %s%% interval. Colored mark and line: the commitment +/- 1.96 SD.",
                                    if (reviews) "papers" else "sources", format(100 * x$settings$level))) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "bottom", plot.title.position = "plot", plot.caption.position = "plot")
}
