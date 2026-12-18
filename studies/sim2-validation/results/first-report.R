# first-report.R: extraction of the first report of the validation simulation, and mechanical
# evaluation of the supplementary reviews arm's decision rules.
#
# Pre-specified on 2026-12-05, before any confirmatory result existed. It is meant to run once
# on the confirmatory outputs. Development outputs were used only for --dry, which prints no
# numbers.
#
#   core:    PROTOCOL-AMENDMENT.md, section 13 "First report", item by item, in the plan's order.
#            Only quantities that report.R already computed are extracted. No new analysis.
#   reviews: SUPPLEMENT-REVIEWS-ARM.md, section 4, rules R0-R5 and E1, as written. Readings that
#            the tables leave open are written out as "AMBIGUOUS:", with each reading's numbers.
#
# Usage (base R only; qtpR is not loaded):
#   Rscript --vanilla first-report.R [--core DIR] [--reviews DIR] [--out DIR]
#                                    [--only core|reviews|both] [--protocol FILE] [--supplement FILE]
#                                    [--metadata-silent-fixed]
#   Rscript --vanilla first-report.R --dry [--core DIR] [--reviews DIR] [--only ...]
#
# Defaults: core C:/qtpR-sim/out/full/tables; reviews C:/qtpR-sim/out-reviews/full/tables;
# out = this script's folder. With --dry the defaults are the development tables, and the
# script checks that every needed file and column exists and that every computation runs.
# It then prints only ok / missing lines and writes no file and no number.
#
# Outputs (not --dry): first-report-core.md and first-report-reviews.md in --out. The script
# refuses to write under C:/qtpR-sim. It stops with an error, and writes nothing, if a needed
# table, column or row is missing.
#
# --metadata-silent-fixed: by default the metadata-silent table (2b-metadata-silent.csv) is
# withheld. report.R builds it with recall_rows(..., classes = c("maturing", "stagnant",
# "degenerative")) on 5-level label codes, so its class labels are shifted (see the note
# written in its place). Pass this flag only after report.R has been corrected and rerun.
#
# Reviews arm and report.R's refusal: when an invariant fails or qtp_progress() errors,
# report.R writes the arm's agreement table, then report-problems.txt in the run folder, and
# stops (exit 1) before any later table (rejection tables, validation.csv, warnings.csv). A
# report-problems.txt that is not older than rv2b-agreement.csv (the first reviews table
# report.R writes) is taken as the refusal of the invocation that wrote the tables. R0 is then
# judged from the tables written before the refusal and from report-problems.txt; tables older
# than rv2b-agreement.csv are ignored as left over from an earlier invocation. An older
# report-problems.txt is from an earlier invocation and is not used (a NOTE says so). A refusal
# for reasons other than R0 (cell files missing or malformed) stops the script.

args <- commandArgs(TRUE)
opt <- function(name, default = NA_character_) {
  i <- match(paste0("--", name), args)
  if (is.na(i) || i == length(args)) default else args[i + 1L]
}
if ("--help" %in% args) { cat(readLines(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]), n = 42L), sep = "\n"); quit(save = "no") }
DRY <- "--dry" %in% args
SILENT_FIXED <- "--metadata-silent-fixed" %in% args
script_dir <- local({
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
  if (is.na(f)) getwd() else dirname(normalizePath(f, winslash = "/"))
})
REPO_STUDY <- Sys.getenv("QTP_STUDY_DIR", normalizePath(file.path(script_dir, ".."), winslash = "/", mustWork = FALSE))  # the study folder (this script lives in its results/)
core_dir <- opt("core", if (DRY) "C:/qtpR-sim/out/smoke/tables" else "C:/qtpR-sim/out/full/tables")
rev_dir <- opt("reviews", if (DRY) "C:/qtpR-sim/out-reviews/check/tables"
                          else "C:/qtpR-sim/out-reviews/full/tables")
out_dir <- opt("out", script_dir)
protocol_file <- opt("protocol", file.path(REPO_STUDY, "PROTOCOL-AMENDMENT.md"))
supplement_file <- opt("supplement", file.path(REPO_STUDY, "SUPPLEMENT-REVIEWS-ARM.md"))
only <- opt("only", "both")
if (!only %in% c("both", "core", "reviews")) stop("--only must be core, reviews or both")
if (!DRY) {
  od <- normalizePath(out_dir, winslash = "/", mustWork = FALSE)
  if (grepl("^[A-Za-z]:/qtpR-sim", od)) stop("refusing to write under C:/qtpR-sim; give --out elsewhere")
}

# ------------------------------------------------------------------ constants (from the plans)
BAND <- c(.025, .075)                       # supplement, section 4: liberal band (Bradley, 1978)
SIZE200 <- 10 / 201                          # supplement, 3.4: attainable size of p_stable <= .05, 200 draws
TOL <- 1e-9                                  # supplement, 3.3
RV_NULL <- c("M", "M_scope", "P1", "P2", "S2", "D3")
RV_NONNULL <- c("S1", "P3", "D1", "D2")
NULL_LAB <- "stable (null holds)"; NONNULL_LAB <- "not stable"; POOLED_LAB <- "all null scenarios"
LV_PAIR <- "review pair (successive)"; LV_CHK <- "checkpoint vs reference"; LV_REL <- "relation (pooled pairs)"
EXPECTED_RV2B <- 960 * 10; EXPECTED_RV2C <- 54 * 100   # supplement, 3.1 and 3.2
MAIN <- c("legacy_none", "v12_none", "comparator", "metadata", "ac_nometa_apriori", "ac_bias_apriori",
          "ac_meta_apriori", "ac_bias_tuned")          # amendment, 4.7 (report.R's MAIN)
CLASSES <- c("progressive", "maturing", "stagnant", "degenerative")
CLASSES3 <- c("progressive", "no_change", "degenerative")
SILENT_CLASSES <- c("maturing", "stagnant", "degenerative")
LEVELS_2A <- c("none", "source", "later", "first_seen")
FOUNDERS <- c("precise", "imprecise", "inflated")

# ------------------------------------------------------------------ logging and conditions
LOG <- character(); FAILED <- FALSE
say <- function(status, what) {
  line <- sprintf("%-20s %s", status, what)
  LOG <<- c(LOG, line); cat(line, "\n", sep = "")
}
cond <- function(msg, cls) structure(class = c(cls, "error", "condition"), list(message = msg, call = NULL))
miss <- function(msg) stop(cond(msg, "fr_missing"))
full_only <- function(msg) stop(cond(msg, "fr_fullonly"))
run_step <- function(label, fun) {
  wmsg <- character()
  res <- tryCatch(withCallingHandlers(fun(), warning = function(w) {
    wmsg <<- c(wmsg, conditionMessage(w)); invokeRestart("muffleWarning")
  }), error = function(e) e)
  if (inherits(res, "error")) {
    msg <- conditionMessage(res)
    if (DRY) msg <- gsub("[0-9]+", "#", msg)   # a dry run prints no number, not even in errors
    if (inherits(res, "fr_fullonly")) { say("missing (full only)", paste0(label, ": ", msg)); return(NULL) }
    say(if (inherits(res, "fr_missing")) "missing" else "ERROR", paste0(label, ": ", msg))
    FAILED <<- TRUE
    return(NULL)
  }
  say(if (length(wmsg)) "ok (with warnings)" else "ok", label)
  if (length(wmsg) && !DRY) for (m in unique(wmsg)) cat("    warning: ", m, "\n", sep = "")
  res
}

# ------------------------------------------------------------------ tables
read_header <- function(p) scan(text = readLines(p, n = 1L, warn = FALSE), what = "", sep = ",", quote = "\"", quiet = TRUE)
# not_before / ref: a file (other than ref) older than not_before is treated as absent, because
# the report.R invocation that wrote ref did not write it (used only after a refusal).
load_tables <- function(dir, req, fullonly = character(), optional = character(), colclasses = list(),
                        not_before = NULL, ref = NULL) {
  out <- list()
  if (!dir.exists(dir)) { say("missing", paste("folder", dir)); FAILED <<- TRUE; return(out) }
  for (f in names(req)) {
    p <- file.path(dir, f)
    if (!file.exists(p)) {
      if (f %in% fullonly && DRY) say("missing (full only)", f)
      else if (f %in% optional) say("absent (checked later)", f)
      else { say("missing", f); FAILED <<- TRUE }
      next
    }
    if (!is.null(not_before) && !identical(f, ref) && file.mtime(p) < not_before) {
      say("stale (ignored)", sprintf("%s: older than %s, so not written by the report.R invocation that refused", f, ref))
      if (!f %in% optional) FAILED <<- TRUE
      next
    }
    m <- setdiff(req[[f]], read_header(p))
    if (length(m)) { say("missing", sprintf("%s: column(s) %s", f, paste(m, collapse = ", "))); FAILED <<- TRUE; next }
    cc <- colclasses[[f]]
    out[[f]] <- utils::read.csv(p, stringsAsFactors = FALSE, check.names = FALSE,
                                colClasses = if (is.null(cc)) NA else cc)
    say("ok", sprintf("%s: file and needed columns", f))
  }
  out
}
FULLONLY_TABLES <- character()
tab <- function(T, f) {
  if (is.null(T[[f]])) {
    if (DRY && f %in% FULLONLY_TABLES) full_only(paste(f, "is written only by a full run"))
    miss(paste("table", f, "not available"))
  }
  T[[f]]
}
one_row <- function(d, i, what) {
  i <- which(i)
  if (!length(i)) miss(paste("no row for", what))
  if (length(i) > 1L) miss(paste("several rows for", what, "(expected one)"))
  d[i, , drop = FALSE]
}

# ------------------------------------------------------------------ formatting
num_ok <- function(x) !is.na(x) & is.finite(x)
tw <- function(x) trimws(x)
f4 <- function(x) ifelse(num_ok(x), tw(formatC(x, format = "f", digits = 4)), ifelse(is.infinite(x), "Inf", "NA"))
f3 <- function(x) ifelse(num_ok(x), tw(formatC(x, format = "f", digits = 3)), "NA")
f1 <- function(x) ifelse(num_ok(x), tw(formatC(x, format = "f", digits = 1)), "NA")
fs4 <- function(x) ifelse(num_ok(x), sprintf("%+.4f", x), "NA")
fg <- function(x) ifelse(num_ok(x), tw(formatC(x, format = "g", digits = 3)), ifelse(is.infinite(x), "Inf", "NA"))
fint <- function(x) ifelse(num_ok(x), tw(formatC(round(x), format = "d", big.mark = ",")), "NA")
fse <- function(x, se) paste0(f4(x), " (", f4(se), ")")
fmt_df <- function(d) {
  for (k in names(d)) {
    x <- d[[k]]
    if (is.numeric(x)) d[[k]] <- if (all(is.na(x) | x == round(x))) fint(x) else fg(x)
    else d[[k]] <- ifelse(is.na(x), "NA", as.character(x))
  }
  d
}
md_table <- function(d) {
  d <- as.data.frame(lapply(d, function(x) ifelse(is.na(x), "NA", as.character(x))), stringsAsFactors = FALSE, check.names = FALSE)
  esc <- function(x) gsub("|", "\\|", x, fixed = TRUE)
  c(paste0("| ", paste(esc(names(d)), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(d)), collapse = "|"), "|"),
    vapply(seq_len(nrow(d)), function(i) paste0("| ", paste(esc(unlist(d[i, ], use.names = FALSE)), collapse = " | "), " |"), ""),
    "")
}
in_band <- function(r) ifelse(is.na(r), NA, r >= BAND[1] & r <= BAND[2])
yesno <- function(x) ifelse(is.na(x), "NA", ifelse(x, "yes", "no"))
rule_set <- function(r) ifelse(r %in% MAIN, "main", "secondary")
# Verbatim copy of report.R's rule_role() (R/report-lib.R), for the one table that report.R
# writes without a role column (2b-metadata-silent.csv): the tuned rules stay labelled as a
# best case in every table (amendment, section 4.4).
rule_role_rep <- function(r) {
  ifelse(grepl("_tuned$", r), "BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand",
  ifelse(r == "metadata", "baseline: provenance metadata only",
  ifelse(r == "ac_nometa_apriori", "baseline: accuracy features only (no metadata)",
  ifelse(grepl("_gated$", r), "historical rule + the same provenance gate as the accuracy core",
  ifelse(grepl("^ac_", r), "accuracy core, a priori thresholds",
         "historical rule (no provenance metadata)")))))
}
order_rules <- function(rules) {
  u <- unique(rules)
  if (!all(MAIN %in% u)) miss(paste("main-set rule(s) absent:", paste(setdiff(MAIN, u), collapse = ", ")))
  c(MAIN, setdiff(u, MAIN))
}
md_section <- function(file, start, end = "^## ") {
  if (!file.exists(file)) miss(paste("file", file))
  x <- readLines(file, encoding = "UTF-8", warn = FALSE)
  i <- grep(start, x)[1]
  if (is.na(i)) miss(paste("section", start, "in", basename(file)))
  j <- grep(end, x); j <- j[j > i][1]; if (is.na(j)) j <- length(x) + 1L
  x[i:(j - 1L)]
}

# ================================================================== CORE (amendment, section 13)
CORE_REQ <- list(
  "2a-decline.csv" = c("level", "measure", "truth", "factor", "factor_level", "mean", "mcse", "cells",
                       "excess_over_null", "reference_mean", "reference_mcse", "label"),
  "2a-manipulation-check.csv" = c("precision", "level", "measure", "period", "mean"),
  "2b-recall.csv" = c("rule", "class", "recall", "recall_mcse", "balanced_accuracy", "macro_f1", "unclassified",
                      "chance_ba", "programs", "ba_mcse", "f1_mcse", "set", "role"),
  "2b-confusion.csv" = c("rule", "truth", "label", "rate", "count"),
  "2b-collapsed-recall.csv" = c("rule", "class", "recall", "recall_mcse", "balanced_accuracy", "macro_f1",
                                "unclassified", "chance_ba", "programs", "ba_mcse", "f1_mcse", "set", "role"),
  "2b-collapsed-confusion.csv" = c("rule", "truth", "label", "rate", "count"),
  "2b-metadata-silent.csv" = c("rule", "class", "recall", "recall_mcse", "balanced_accuracy", "macro_f1",
                               "unclassified", "chance_ba", "programs", "subset"),
  "2bh-recall.csv" = c("rule", "class", "recall", "recall_mcse", "balanced_accuracy", "macro_f1", "unclassified",
                       "chance_ba", "programs", "ba_mcse", "f1_mcse", "role"),
  "2bh-collapsed-recall.csv" = c("rule", "class", "recall", "recall_mcse", "balanced_accuracy", "macro_f1",
                                 "unclassified", "chance_ba", "programs", "role"),
  "2bh-confusion.csv" = c("rule", "truth", "label", "rate", "count"),
  "2b-ac-thresholds.csv" = c("thresholds", "g", "c", "b_N", "s_N", "s_A", "r", "calibration_ba"),
  "2b-magnitude-rank-reversal.csv" = c("comparison", "measure", "p_ranks_worse_program_higher", "mcse", "combinations"),
  "2c-summary.csv" = c("revision", "role", "overlap", "level", "gain", "cluster", "reject_normal", "reject_t", "mcse", "cells"),
  "validation.csv" = c("study", "cells", "programs", "package_programs", "max_abs_package_minus_fast", "warnings",
                       "warnings_per_program", "worker_hours", "ns_fingerprint", "git_sha", "pinned"),
  "warnings.csv" = c("study", "category", "count", "expected"))
CORE_FULLONLY <- c("2bh-recall.csv", "2bh-collapsed-recall.csv", "2bh-confusion.csv")
CORE_CC <- list("2a-decline.csv" = c(level = "character", factor_level = "character"),
                "2c-summary.csv" = c(overlap = "character"),
                "validation.csv" = c(git_sha = "character", ns_fingerprint = "character"))

dec_row <- function(d, truth, m, lv, fo, factor = "founder", required = TRUE) {
  i <- d$truth == truth & d$measure == m & d$level == lv & d$factor == factor & d$factor_level == fo
  if (!any(i) && !required) return(NULL)
  one_row(d, i, sprintf("2a-decline.csv truth %s, measure %s, level %s, %s %s", truth, m, lv, factor, fo))
}
rate_cell <- function(x) if (is.null(x)) "not computed" else fse(x$mean, x$mcse)
founders_of <- function(d) { u <- unique(d$factor_level[d$factor == "founder"]); c(intersect(FOUNDERS, u), setdiff(u, FOUNDERS)) }

step_2a1 <- function(T) {
  d <- tab(T, "2a-decline.csv"); fo <- founders_of(d)
  rows <- list()
  for (lv in LEVELS_2A) for (f in fo) {
    a <- dec_row(d, "constant", "decline", lv, f); b <- dec_row(d, "constant", "diff", lv, f)
    v <- dec_row(d, "constant", "v12_maturing", lv, f, required = lv != "first_seen")
    rows[[length(rows) + 1L]] <- data.frame(
      holdout = lv, founder = f, "decline rate (MCSE)" = fse(a$mean, a$mcse), "excess over .5" = fs4(a$excess_over_null),
      "artefact-free reference rate (MCSE)" = fse(a$reference_mean, a$reference_mcse),
      "diff early-late (MCSE)" = fse(b$mean, b$mcse), "V12 maturing rate (MCSE)" = rate_cell(v),
      "V12 reference rate (MCSE)" = if (is.null(v)) "not computed" else fse(v$reference_mean, v$reference_mcse),
      cells = fint(a$cells), check.names = FALSE, stringsAsFactors = FALSE)
  }
  lab <- unique(d$label[d$truth == "constant"])
  c("## 2a. Constant accuracy (amendment, section 5.2)", "",
    "### 2a.1 False maturation under constant accuracy, by founder and holdout",
    "",
    sprintf("Source: `2a-decline.csv`, rows truth = constant, factor = founder; measures `decline`, `diff`, `v12_maturing`. report.R labels these rows \"%s\". The decline indicator (mean per-test HQ in the first two scored periods > mean in periods 5-6) is a coin flip under the null; `excess over .5` is report.R's `excess_over_null`. The reference rate is report.R's empirical null (constant truth, precise founder, core scope, constant precision, no overlap), computed over all such cells of the holdout level, not by founder. `first_seen` is the study level; V12 is not computed there. MCSE: equal cell weights, sqrt(sum var_c / n_c) / cells.", paste(lab, collapse = "; ")),
    "", md_table(do.call(rbind, rows)))
}

step_2a2 <- function(T) {
  d <- tab(T, "2a-decline.csv"); fo <- founders_of(d)
  rows <- list()
  for (lv in LEVELS_2A) for (f in fo) {
    w <- dec_row(d, "constant", "decline_within", lv, f); dw <- dec_row(d, "constant", "diff_within", lv, f)
    k <- dec_row(d, "constant", "decline_checkpoint", lv, f); dk <- dec_row(d, "constant", "diff_checkpoint", lv, f)
    rows[[length(rows) + 1L]] <- data.frame(
      holdout = lv, founder = f,
      "decline_within (MCSE)" = fse(w$mean, w$mcse), "excess over .5" = fs4(w$excess_over_null),
      "reference (MCSE)" = fse(w$reference_mean, w$reference_mcse), "diff_within (MCSE)" = fse(dw$mean, dw$mcse),
      "decline_checkpoint (MCSE)" = fse(k$mean, k$mcse), "excess over .5 " = fs4(k$excess_over_null),
      "reference (MCSE) " = fse(k$reference_mean, k$reference_mcse), "diff_checkpoint (MCSE)" = fse(dk$mean, dk$mcse),
      check.names = FALSE, stringsAsFactors = FALSE)
  }
  drift <- setdiff(unique(d$truth), "constant")
  rows2 <- list()
  for (tr in drift) for (lv in LEVELS_2A) for (f in fo) {
    a <- dec_row(d, tr, "decline", lv, f); w <- dec_row(d, tr, "decline_within", lv, f); k <- dec_row(d, tr, "decline_checkpoint", lv, f)
    rows2[[length(rows2) + 1L]] <- data.frame(
      truth = tr, holdout = lv, founder = f, label = a$label,
      "decline (MCSE)" = fse(a$mean, a$mcse), "excess" = fs4(a$excess_over_null),
      "decline_within (MCSE)" = fse(w$mean, w$mcse), "excess " = fs4(w$excess_over_null),
      "decline_checkpoint (MCSE)" = fse(k$mean, k$mcse), "excess  " = fs4(k$excess_over_null),
      check.names = FALSE, stringsAsFactors = FALSE)
  }
  c("### 2a.2 Within-relation and per-checkpoint declines", "",
    "Source: `2a-decline.csv`, factor = founder. `decline_within`: relation fixed effects (the mean over relations of the within-relation early - late difference > 0); composition changes cannot produce it. `decline_checkpoint`: each checkpoint's mean, averaged per period. `diff_*`: the continuous early - late difference.",
    "", "Constant truth (\"false maturation\"):", "", md_table(do.call(rbind, rows)),
    "Drift cells, as labelled by report.R (a direction check, not false maturation):", "",
    if (length(rows2)) md_table(do.call(rbind, rows2)) else c("(no drift rows in the table)", ""))
}

step_2a3 <- function(T) {
  d <- tab(T, "2a-decline.csv")
  x <- d[d$measure == "founder_share" & d$factor %in% c("all", "founder"), ]
  if (!nrow(x)) miss("no founder_share rows in 2a-decline.csv")
  if (!any(x$truth == "constant" & x$factor == "founder")) miss("no founder_share rows for constant truth by founder")
  x$o1 <- match(x$truth, c("constant", setdiff(unique(x$truth), "constant")))
  x$o2 <- match(x$factor_level, c("all", FOUNDERS))
  x <- x[order(x$o1, x$o2), ]
  c("### 2a.3 Founder share of TQ", "",
    "Source: `2a-decline.csv`, measure `founder_share` (computed at holdout `none`), factor = all and founder, every truth.", "",
    md_table(data.frame(truth = x$truth, holdout = x$level, founder = x$factor_level, "founder share (MCSE)" = fse(x$mean, x$mcse),
                        cells = fint(x$cells), check.names = FALSE)))
}

step_2a4 <- function(T) {
  d <- tab(T, "2a-manipulation-check.csv")
  if (!all(c("checkpoint_se", "zone") %in% d$measure)) miss("measures checkpoint_se and zone in 2a-manipulation-check.csv")
  keys <- unique(d[c("measure", "level", "precision")])
  keys <- keys[order(match(keys$measure, c("checkpoint_se", "zone")), match(keys$level, LEVELS_2A), keys$precision), ]
  per <- sort(unique(d$period))
  rows <- lapply(seq_len(nrow(keys)), function(i) {
    k <- keys[i, ]
    v <- vapply(per, function(p) { y <- d$mean[d$measure == k$measure & d$level == k$level & d$precision == k$precision & d$period == p]
      if (length(y) > 1L) miss(sprintf("2a-manipulation-check.csv: several rows for %s %s %s period %s", k$measure, k$level, k$precision, p))
      if (!length(y)) "no value" else f4(y) }, "")
    data.frame(measure = k$measure, holdout = k$level, precision = k$precision, t(setNames(v, paste("period", per))), check.names = FALSE)
  })
  c("### 2a.4 Precision manipulation check", "",
    "Source: `2a-manipulation-check.csv`: constant truth, per-period means of the checkpoint SE (`checkpoint_se`, holdout `none`) and of the Wald-zone share (`zone`), by precision path. report.R averages the per-scope means with equal weight and computes no MCSE for this table (per-scope MCSEs are in `2a-periods.csv`, full report). \"no value\": report.R's `aggregate()` drops a period without a value (for example, a period with no scored row under that holdout).", "",
    md_table(do.call(rbind, rows)))
}

recall_wide <- function(d, classes, rules, ba_mcse = TRUE, role = TRUE) {
  do.call(rbind, lapply(rules, function(r) {
    x <- d[d$rule == r, , drop = FALSE]
    if (!nrow(x)) miss(paste("no rows for rule", r))
    out <- data.frame(rule = r, set = rule_set(r), stringsAsFactors = FALSE, check.names = FALSE)
    for (k in classes) {
      y <- x[x$class == k, , drop = FALSE]
      if (nrow(y) != 1L) miss(sprintf("rule %s: not one row for class %s", r, k))
      out[[paste0("recall ", k, " (MCSE)")]] <- fse(y$recall, y$recall_mcse)
    }
    out[["BA (MCSE)"]] <- if (ba_mcse) fse(x$balanced_accuracy[1], x$ba_mcse[1]) else paste(f4(x$balanced_accuracy[1]), "(not computed)")
    out[["macro-F1 (MCSE)"]] <- if (ba_mcse) fse(x$macro_f1[1], x$f1_mcse[1]) else paste(f4(x$macro_f1[1]), "(not computed)")
    out[["unclassified share"]] <- f4(x$unclassified[1])
    out[["chance BA"]] <- f4(x$chance_ba[1])
    if (role) out[["role"]] <- x$role[1]
    out
  }))
}
programs_line <- function(d, classes) {
  x <- d[d$rule == d$rule[1], ]
  paste0("Programs per class: ", paste(vapply(classes, function(k) paste(k, fint(x$programs[x$class == k][1])), ""), collapse = "; "), ".")
}
conf_md <- function(d, r, classes, file) {
  x <- d[d$rule == r, , drop = FALSE]
  labels <- c(classes, "unclassified")
  m <- t(vapply(classes, function(tk) vapply(labels, function(lk) {
    y <- x[x$truth == tk & x$label == lk, , drop = FALSE]
    if (nrow(y) != 1L) miss(sprintf("%s: not one row for rule %s, truth %s, label %s", file, r, tk, lk))
    sprintf("%s (%s)", f3(y$rate), fint(y$count))
  }, ""), character(length(labels))))
  df <- data.frame(truth = classes, m, check.names = FALSE, stringsAsFactors = FALSE)
  names(df) <- c("truth / label", labels)
  md_table(df)
}
role_of <- function(rec, r) { x <- rec$role[rec$rule == r]; if (length(x)) x[1] else "" }

step_2b1 <- function(T) {
  rec <- tab(T, "2b-recall.csv"); cf <- tab(T, "2b-confusion.csv")
  main_in_table <- unique(rec$rule[rec$set == "main"])
  if (!setequal(main_in_table, MAIN)) miss("the rules with set = main in 2b-recall.csv are not the main set of section 4.7")
  out <- c("## 2b. Recovery of the generative classes (amendment, sections 5.1 and 4.7)", "",
           "### 2b.1 Main set: recall, balanced accuracy and macro-F1, with MCSEs", "",
           "Source: `2b-recall.csv`, set = main. Recall: per class, the mean over its scenarios' cells (equal cell weights), MCSE sqrt(sum p(1-p)/n) / cells. BA and macro-F1 over the four classes; their MCSE is the SD over report.R's bootstrap resamples of programs within cells. Chance BA .25. The `role` column labels the tuned rule as a best case.", "",
           md_table(recall_wide(rec, CLASSES, MAIN)), programs_line(rec, CLASSES), "",
           "Main-set confusion matrices (`2b-confusion.csv`): row share (count) of each label, by true class.", "")
  for (r in MAIN) out <- c(out, sprintf("**%s** (%s)", r, role_of(rec, r)), "", conf_md(cf, r, CLASSES, "2b-confusion.csv"))
  out
}

step_2b2 <- function(T) {
  rec <- tab(T, "2b-collapsed-recall.csv"); cf <- tab(T, "2b-collapsed-confusion.csv")
  rules <- order_rules(rec$rule)
  out <- c("### 2b.2 Collapsed comparison", "",
           "Source: `2b-collapsed-recall.csv` and `2b-collapsed-confusion.csv`. Classes {maturing, stagnant} = no_change, progressive, degenerative; chance BA .333. This is the fair test of the change-based rules, which cannot produce the maturing class (section 9, item 2). Main set first, then the secondary set.", "",
           md_table(recall_wide(rec, CLASSES3, rules)), programs_line(rec, CLASSES3), "",
           "Main-set collapsed confusion matrices:", "")
  for (r in MAIN) out <- c(out, sprintf("**%s** (%s)", r, role_of(rec, r)), "", conf_md(cf, r, CLASSES3, "2b-collapsed-confusion.csv"))
  out
}

step_2b3 <- function(T) {
  ms <- tab(T, "2b-metadata-silent.csv")
  rules <- order_rules(ms$rule)
  sub <- unique(ms$subset)
  if (!"role" %in% names(ms)) ms$role <- rule_role_rep(ms$rule)
  tb <- recall_wide(ms, SILENT_CLASSES, rules, ba_mcse = FALSE)   # runs in every mode (checks rows)
  head <- c("### 2b.3 Metadata-silent subset", "",
            sprintf("Source: `2b-metadata-silent.csv` (subset: %s). Scenarios without prospective content, where only accuracy can decide (section 4.5). report.R computes no bootstrap MCSE for BA and macro-F1 in this table. The table has no `role` column; the `role` shown is report.R's `rule_role()` of the rule name, so the tuned rules (`_tuned`) are labelled BEST CASE, as in every other table (sections 4.4 and 13).", paste(sub, collapse = "; ")), "")
  if (!SILENT_FIXED)
    return(c(head,
      "**WITHHELD: known defect in report.R.** report.R builds this table with `recall_rows(L[silent, ], truth[silent], cell[silent], c(\"maturing\", \"stagnant\", \"degenerative\"))`. The label codes in `L` index the five labels (progressive, maturing, stagnant, degenerative, unclassified), but `recall_rows()` maps them onto `c(classes, \"unclassified\")`. Every label is therefore shifted by one class: a program labelled progressive counts as maturing, maturing as stagnant, stagnant as degenerative, degenerative as unclassified, and unclassified becomes NA. On a synthetic check, a rule that is always right gets recall 0, and a rule that always says progressive gets maturing recall 1. The table's recall, BA, macro-F1 and unclassified share are therefore not the quantities of section 4.5. Correcting report.R and rerunning it is the author's decision (a deviation after the freeze, to be reported with its reason and date). After that, rerun this script with `--metadata-silent-fixed`.", ""))
  c(head, md_table(tb), programs_line(ms, SILENT_CLASSES), "")
}

step_2b4 <- function(T) {
  rec <- tab(T, "2bh-recall.csv"); rc3 <- tab(T, "2bh-collapsed-recall.csv"); cf <- tab(T, "2bh-confusion.csv")
  rules <- order_rules(rec$rule)
  out <- c("### 2b.4 Held-out scenarios (2bh): recall", "",
           "Source: `2bh-recall.csv`, `2bh-collapsed-recall.csv` and `2bh-confusion.csv`. One held-out scenario per class (P4 progressive, S3 stagnant, D4 degenerative, M2 maturing; section 6). Tuned thresholds come from the 2b calibration programs only. report.R computes no bootstrap MCSE for the collapsed BA here. Main set first.", "",
           md_table(recall_wide(rec, CLASSES, rules)), programs_line(rec, CLASSES), "",
           "Collapsed comparison on the held-out scenarios:", "",
           md_table(recall_wide(rc3, CLASSES3, order_rules(rc3$rule), ba_mcse = FALSE)),
           "Main-set confusion matrices on the held-out scenarios:", "")
  for (r in MAIN) out <- c(out, sprintf("**%s** (%s)", r, role_of(rec, r)), "", conf_md(cf, r, CLASSES, "2bh-confusion.csv"))
  out
}

step_2b5 <- function(T) {
  th <- tab(T, "2b-ac-thresholds.csv")
  if (!any(grepl("^tuned", th$thresholds))) miss("no tuned rows in 2b-ac-thresholds.csv")
  srcs <- c("2b-recall.csv", "2b-collapsed-recall.csv", "2bh-recall.csv", "2bh-collapsed-recall.csv")
  rows <- list(); absent <- character()
  for (s in srcs) {
    d <- T[[s]]
    if (is.null(d)) { if (s %in% CORE_FULLONLY && DRY) { absent <- c(absent, s); next } else miss(paste("table", s)) }
    tuned <- unique(d$rule[grepl("_tuned$", d$rule)])
    if (!length(tuned)) miss(paste("no tuned rule in", s))
    for (r in tuned) {
      x <- d[d$rule == r, ][1, ]
      hasm <- "ba_mcse" %in% names(d)
      rows[[length(rows) + 1L]] <- data.frame(table = s, rule = r, set = rule_set(r),
        "BA (MCSE)" = if (hasm) fse(x$balanced_accuracy, x$ba_mcse) else paste(f4(x$balanced_accuracy), "(not computed)"),
        "macro-F1 (MCSE)" = if (hasm) fse(x$macro_f1, x$f1_mcse) else paste(f4(x$macro_f1), "(not computed)"),
        role = x$role, check.names = FALSE, stringsAsFactors = FALSE)
    }
  }
  if (length(absent)) say("missing (full only)", paste("2b.5 tuned rows from", paste(absent, collapse = ", ")))
  c("### 2b.5 Tuned accuracy core: BEST CASE only", "",
    "**Labelled best case, not a neutral competitor.** The tuned rules use thresholds tuned on the calibration programs (stream base 372000) and the estimand that defines the classes (sections 4.4 and 9, item 5). Source: `2b-ac-thresholds.csv` (a priori and tuned thresholds; `calibration_ba` is the tuning objective on the calibration programs) and the tuned rows of the recall tables.", "",
    md_table(fmt_df(th)), md_table(do.call(rbind, rows)))
}

step_2b6 <- function(T) {
  d <- tab(T, "2b-magnitude-rank-reversal.csv")
  if (!nrow(d)) miss("no rows in 2b-magnitude-rank-reversal.csv")
  c("### 2b.6 Rank reversals (critique A)", "",
    "Source: `2b-magnitude-rank-reversal.csv`. P(the measure ranks a large-magnitude stagnant, respectively degenerative, program above a small-magnitude progressive one), within matched founder x precision x tau x frequency x overlap combinations, averaged over combinations; MCSE from Hanley-McNeil SEs, sqrt(sum se^2) / combinations. For `study_crps_mean`, lower ranks higher.", "",
    md_table(data.frame(comparison = d$comparison, measure = d$measure,
                        "P(ranks worse program higher) (MCSE)" = fse(d$p_ranks_worse_program_higher, d$mcse),
                        "matched combinations" = fint(d$combinations), check.names = FALSE)))
}

step_2c <- function(T) {
  d <- tab(T, "2c-summary.csv")
  x <- d[d$revision == "lateral", ]
  if (!nrow(x)) miss("no lateral rows in 2c-summary.csv")
  x <- x[order(x$gain, x$level, x$cluster, as.numeric(x$overlap)), ]
  c("## 2c. Revision inference: type I error by clustering choice under overlap (amendment, section 5.3)", "",
    "Source: `2c-summary.csv`, revision = lateral (role: type I error). Rejection at two-sided .05 with t on G - 1 df (`reject_t`) and with normal critical values (`reject_normal`), averaged over cells with equal weight. report.R's MCSE refers to `reject_t`. Every gain report.R tabulated is shown.", "",
    md_table(data.frame(gain = x$gain, level = x$level, cluster = x$cluster, overlap = x$overlap,
                        "reject_t (MCSE)" = fse(x$reject_t, x$mcse), reject_normal = f4(x$reject_normal),
                        cells = fint(x$cells), role = x$role, check.names = FALSE)))
}

step_soft <- function(T, dir) {
  v <- tab(T, "validation.csv")
  w <- T[["warnings.csv"]]
  wl <- if (is.null(w)) {
    if (sum(v$warnings) > 0) miss("warnings.csv is absent although validation.csv counts warnings")
    c("No warning was counted (report.R writes `warnings.csv` only when some were).", "")
  } else {
    w <- w[order(w$expected, w$study, -w$count), ]
    c(sprintf("Warning categories outside report.R's expected list: %s.", if (any(!w$expected)) fint(sum(!w$expected)) else "none"), "",
      md_table(fmt_df(w)))
  }
  pf <- file.path(dirname(dir), "report-problems.txt")
  pl <- if (file.exists(pf)) {
    tp <- file.mtime(pf); tv <- file.mtime(file.path(dir, "validation.csv"))
    when <- sprintf("It was written %s; `validation.csv` was written %s, so it %s.", format(tp, "%Y-%m-%d %H:%M:%S"), format(tv, "%Y-%m-%d %H:%M:%S"),
                    if (tp < tv) "comes from an earlier report.R invocation than the tables" else "is not older than the tables")
    c(paste("**report-problems.txt exists in the run folder: report.R refused to tabulate at least once.**", when, "Its lines:"), "",
      paste0("    ", readLines(pf, warn = FALSE)), "")
  } else c("No `report-problems.txt` in the run folder.", "")
  scope <- md_section(protocol_file, "^\\*\\*What is not checked\\.\\*\\*", "^## ")
  c("## Software validation (amendment, sections 5.4 and 8)", "",
    "Source: `validation.csv` (per study: cells, programs, package-path programs, the largest |package - fast path| difference, warnings, worker hours, code fingerprint, commit, pinned build) and `warnings.csv` (warnings counted per category). report.R refuses to tabulate when the fast path differs from `qtp()` by more than 1e-9 or in its missing-value pattern.", "",
    md_table(fmt_df(v)), wl, pl, "Scope (amendment, section 8, verbatim):", "", scope, "")
}

step_limits <- function() {
  x <- md_section(protocol_file, "^## 9\\. ", "^## ")
  c("## Limits (amendment, section 9, verbatim; the TPB/ITT statement is item 1)", "", x[-1], "")
}

build_core <- function() {
  say("----", paste("core tables:", core_dir))
  FULLONLY_TABLES <<- CORE_FULLONLY
  T <- load_tables(core_dir, CORE_REQ, fullonly = CORE_FULLONLY, optional = "warnings.csv", colclasses = CORE_CC)
  if (!DRY && FAILED) stop("needed core tables or columns are missing (see the lines above); nothing written")
  steps <- list(
    "2a.1 false maturation by founder and holdout (2a-decline.csv)" = function() step_2a1(T),
    "2a.2 within-relation and per-checkpoint declines (2a-decline.csv)" = function() step_2a2(T),
    "2a.3 founder share of TQ (2a-decline.csv)" = function() step_2a3(T),
    "2a.4 precision manipulation check (2a-manipulation-check.csv)" = function() step_2a4(T),
    "2b.1 main-set recall, BA, macro-F1, confusion (2b-recall.csv, 2b-confusion.csv)" = function() step_2b1(T),
    "2b.2 collapsed comparison (2b-collapsed-recall.csv, 2b-collapsed-confusion.csv)" = function() step_2b2(T),
    "2b.3 metadata-silent subset (2b-metadata-silent.csv)" = function() step_2b3(T),
    "2b.4 held-out recall (2bh-recall.csv, 2bh-collapsed-recall.csv, 2bh-confusion.csv)" = function() step_2b4(T),
    "2b.5 tuned accuracy core, best case (2b-ac-thresholds.csv, recall tables)" = function() step_2b5(T),
    "2b.6 rank reversals (2b-magnitude-rank-reversal.csv)" = function() step_2b6(T),
    "2c type I error by clustering and overlap (2c-summary.csv)" = function() step_2c(T),
    "software validation counts (validation.csv, warnings.csv)" = function() step_soft(T, core_dir),
    "limits (PROTOCOL-AMENDMENT.md section 9)" = function() step_limits())
  md <- c("# First report (protocol amendment 2026-12-05)", "",
          "Validation simulation, studies 2a, 2b, 2bh and 2c. Extracted by `first-report.R` from the tables that `report.R` wrote, without new analysis, in the order of the reporting plan (amendment, section 13). The extraction rules were fixed on 2026-12-05, before any confirmatory result existed.", "",
          sprintf("Tables: `%s`. Extracted: %s.", core_dir, format(Sys.time(), "%Y-%m-%d %H:%M")), "")
  for (nm in names(steps)) md <- c(md, run_step(nm, steps[[nm]]))
  if (!is.null(T[["validation.csv"]])) {
    v <- T[["validation.csv"]]
    md <- append(md, c(sprintf("Run: commit %s; code fingerprint %s; pinned build %s.", paste(unique(v$git_sha), collapse = ", "),
                               paste(unique(v$ns_fingerprint), collapse = ", "), paste(unique(v$pinned), collapse = ", ")), ""), after = 6L)
  }
  md
}

# ================================================================== REVIEWS ARM (supplement, section 4)
REV_REQ_R0 <- list(
  "rv2b-agreement.csv" = c("cell", "scenario", "program", "rv_rows", "rv_fallback_rows", "rv_both", "rv_fallback_only",
                           "rv_reviews_only", "rv_status_bad", "rv_status_missing", "rv_status_extra", "rv_anchor_mismatch",
                           "rv_ref_maxdiff", "rv_ref_na_mismatch", "rv_bf_rows", "rv_bf_maxdiff", "rv_bf_na_mismatch",
                           "rv_theory_rows", "rv_theory_maxdiff", "failed", "progress_error"),
  "rv2c-agreement.csv" = c("cell", "revision", "replicate", "progress_error", "check"),
  "validation.csv" = c("study", "cells", "programs", "warnings"),
  "warnings.csv" = c("study", "category", "count", "expected"))
REV_REQ_RULES <- list(
  "rv2b-rejection.csv" = c("level", "null", "scenario", "test", "rate", "mcse", "size_under_null", "tests", "units"),
  "rv2b-rejection-null-by-factor.csv" = c("comparison", "factor", "null", "level", "test", "rate", "mcse", "size_under_null", "tests", "units"),
  "rv2c-rejection.csv" = c("role", "revision", "overlap", "relations", "mas", "test", "rate", "mcse", "size_under_null", "tests", "units"),
  "rv2c-rejection-by-cell.csv" = c("role", "revision", "overlap", "relations", "mas", "cell", "test", "rate", "mcse", "size_under_null", "tests", "units"))
REV_CC <- list("rv2b-agreement.csv" = c(failed = "character", scenario = "character"),
               "rv2b-rejection.csv" = c(level = "character", scenario = "character"),
               "rv2b-rejection-null-by-factor.csv" = c(level = "character"),
               "rv2c-rejection.csv" = c(overlap = "character", relations = "character", mas = "character"),
               "rv2c-rejection-by-cell.csv" = c(overlap = "character", relations = "character", mas = "character"),
               "validation.csv" = c(study = "character"))

# --- report.R's refusal (see the header). report-problems.txt sits in the run folder, the
# parent of tables/. It belongs to the invocation that wrote the tables unless it is older than
# rv2b-agreement.csv, the first reviews table report.R writes.
rev_refusal <- function(dir) {
  pf <- file.path(dirname(dir), "report-problems.txt"); ag <- file.path(dir, "rv2b-agreement.csv")
  if (!file.exists(pf)) return(list(state = "none", pf = pf))
  tp <- file.mtime(pf)
  if (file.exists(ag) && tp < file.mtime(ag)) return(list(state = "stale", pf = pf, tp = tp, ta = file.mtime(ag)))
  list(state = "current", pf = pf, tp = tp, ta = if (file.exists(ag)) file.mtime(ag) else NA, lines = readLines(pf, warn = FALSE))
}
# report.R's refusal lines that are R0 failures (invariants, qtp_progress() errors, invariant 5),
# and the p_stable_crps NA check of rv2c (the problems report.R queues in its reviews-arm section)
RX_R0_TEXT <- "^rv2b: invariants failed in|^rv2[bc]: qtp_progress\\(\\) failed in|^rv2c: qtp_progress\\(\\)' conditional test differs"
RX_PST_TEXT <- "^rv2c: p_stable_crps is not NA for"
ftime <- function(t) format(t, "%Y-%m-%d %H:%M:%S")

# --- R0
eval_R0 <- function(T, rf) {
  refused <- identical(rf$state, "current")
  a <- tab(T, "rv2b-agreement.csv")
  if (!refused) { tab(T, "rv2c-agreement.csv"); tab(T, "validation.csv") }   # needed unless report.R refused
  c2 <- T[["rv2c-agreement.csv"]]; v <- T[["validation.csv"]]
  txt <- if (refused) rf$lines else character()
  txt_r0 <- grep(RX_R0_TEXT, txt, value = TRUE); txt_pst <- grep(RX_PST_TEXT, txt, value = TRUE)
  num <- function(x) suppressWarnings(as.numeric(x))
  fl <- function(x) is.na(x) | x   # a failure is TRUE or NA, as in reviews_failures()
  f_ref <- fl(num(a$rv_ref_maxdiff) > TOL | num(a$rv_ref_na_mismatch) > 0)
  f_bf <- fl(num(a$rv_bf_maxdiff) > TOL | num(a$rv_bf_na_mismatch) > 0)
  f_th <- fl(num(a$rv_theory_maxdiff) > TOL)
  f_st <- fl(num(a$rv_fallback_only) > 0 | num(a$rv_status_bad) > 0 | num(a$rv_anchor_mismatch) > 0 |
             num(a$rv_status_missing) > 0 | num(a$rv_status_extra) > 0)
  recomputed <- f_ref | f_bf | f_th | f_st
  failed_col <- !is.na(a$failed) & a$failed != ""
  perr_b <- a$progress_error %in% TRUE | is.na(a$progress_error)
  if (is.null(c2)) {
    perr_c <- logical(); chk <- numeric(); chk_over <- logical(); chk_na <- logical()
  } else {
    perr_c <- c2$progress_error %in% TRUE | is.na(c2$progress_error)
    chk <- num(c2$check)
    chk_over <- !perr_c & !is.na(chk) & chk > TOL      # invariant 5 fails (report.R refuses)
    chk_na <- !perr_c & is.na(chk)                     # invariant 5 has no value (report.R ignores it)
  }
  # rv2c's check that p_stable_crps is NA for every SE-0 theory pair (sections 3.2 and 7)
  R <- T[["rv2c-rejection.csv"]]
  if (!is.null(R)) {
    y <- R[R$test == "p_stable_crps", ]
    if (!nrow(y)) miss("no p_stable_crps rows in rv2c-rejection.csv")
    pst <- max(y$tests); pst_fail <- pst > 0
    pst_txt <- sprintf("largest p_stable_crps test count in any row of `rv2c-rejection.csv` %s (must be 0)", fint(pst))
    pst_why <- sprintf("`rv2c-rejection.csv` counts %s p_stable_crps tests in a row", fint(pst))
  } else if (refused && !is.null(c2)) {
    pst_fail <- length(txt_pst) > 0
    pst_why <- sprintf("`report-problems.txt`: \"%s\"", paste(txt_pst, collapse = "; "))
    pst_txt <- if (pst_fail) sprintf("fails (%s)", pst_why) else
      "passed on the replicates without a qtp_progress() error (report.R checks it before refusing on rv2c, and `report-problems.txt` does not list it)"
  } else {
    pst_fail <- FALSE
    pst_txt <- if (refused) "not checked (report.R refused before tabulating rv2c)" else "not available (`rv2c-rejection.csv` absent)"
  }
  n_b <- nrow(a); n_c <- if (is.null(c2)) NA_integer_ else nrow(c2)
  # definite failures: report.R's own invariant flags, qtp_progress() errors, invariant 5 over
  # tolerance, or an R0 failure named in report.R's refusal
  fail_def <- any(failed_col) || any(perr_b) || any(perr_c) || any(chk_over) || length(txt_r0) > 0
  if (refused && !fail_def && !pst_fail)
    miss(paste0("report.R refused this run (`report-problems.txt` is not older than rv2b-agreement.csv), but neither the tables nor ",
                "report-problems.txt show an R0 failure. The refusal has another cause (for example cell files missing or malformed), ",
                "so the reviews tables are incomplete and R0 cannot be judged. report-problems.txt: ", paste(txt, collapse = " | ")))
  notes <- character(); amb <- character()
  if (any(failed_col != recomputed))
    notes <- c(notes, sprintf("NOTE: report.R's `failed` column (the invariants of section 3.3 as R/reviews.R computes them) and this script's recomputation from the rv_* columns (tolerance 1e-9; NA counts as failure) disagree in %s programs: `failed` flags %s, the recomputation %s. A program flagged by `failed` fails R0 in every reading.",
                              fint(sum(failed_col != recomputed)), fint(sum(failed_col)), fint(sum(recomputed))))
  recomp_only <- recomputed & !failed_col
  if (any(recomp_only))
    amb <- c(amb, sprintf("the recomputation from the rv_* columns flags %s programs that report.R's `failed` column does not flag. Reading A (report.R's `failed`, the invariants of section 3.3 as R/reviews.R computes them): no invariant failure in these programs. Reading B (the recomputation): an invariant fails, so R0 FAIL.",
                          fint(sum(recomp_only))))
  if (any(chk_na))
    amb <- c(amb, sprintf("invariant 5 (rv2c) has no value in %s replicates without a qtp_progress() error. Reading A (a value that cannot be verified counts as a failure): R0 FAIL. Reading B (report.R's refusal check ignores missing values): no failure.",
                          fint(sum(chk_na))))
  if (pst_fail)
    amb <- c(amb, sprintf("rv2c's check that p_stable_crps is NA for every SE-0 theory pair (sections 3.2 and 7) fails (%s). It is not one of the invariants of section 3.3, but report.R refuses on it. Reading A (counted in R0, as report.R counts it): R0 FAIL. Reading B (R0 covers only the invariants of section 3.3 and qtp_progress() errors): the check does not enter R0, which then rests on the other items.%s",
                          pst_why, if (refused) " Under reading B, R4 and R5 still cannot be evaluated: report.R refused before writing the rv2c rejection tables." else ""))
  if (n_b != EXPECTED_RV2B || (!is.na(n_c) && n_c != EXPECTED_RV2C))
    amb <- c(amb, sprintf("R0 asks for no failure \"in any program\", but the tables hold %s rv2b programs (expected %s) and %s rv2c replicates (expected %s). Reading A: R0 is judged on the programs present. Reading B: R0 cannot pass on an incomplete run, so R0 FAIL.",
                          fint(n_b), fint(EXPECTED_RV2B), if (is.na(n_c)) "no" else fint(n_c), fint(EXPECTED_RV2C)))
  verdict <- if (fail_def) "FAIL" else if (length(amb)) "AMBIGUOUS" else "PASS"
  amb_lines <- if (length(amb)) paste(if (fail_def) "NOTE (R0 fails in every reading, so this does not change the verdict):" else "AMBIGUOUS:", amb) else character()
  stale_note <- if (identical(rf$state, "stale"))
    sprintf("NOTE: `report-problems.txt` exists in the run folder but was written %s, before `rv2b-agreement.csv` (%s). It comes from an earlier report.R invocation and is not used.",
            ftime(rf$tp), ftime(rf$ta)) else character()
  notes <- c(notes, stale_note)
  mx <- function(x) { x <- num(x); if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE) }
  sm <- function(x) sum(num(x), na.rm = TRUE)
  c_part <- if (is.null(c2)) "not tabulated (report.R refused after rv2b, before writing `rv2c-agreement.csv`)" else
    sprintf("%s replicates; conditional test vs direct recomputation max %s, over 1e-9 in %s and without a value in %s; qtp_progress() errors %s",
            fint(n_c), fg(mx(chk)), fint(sum(chk_over)), fint(sum(chk_na)), fint(sum(perr_c)))
  ref_txt <- if (refused) sprintf(" report.R refused (`report-problems.txt`, written %s): %s.", ftime(rf$tp), paste(txt, collapse = "; ")) else ""
  line <- sprintf("R0 (invariants and errors; `rv2b-agreement.csv`, `rv2c-agreement.csv`): %s. rv2b: %s programs; failed invariants in %s (report.R's `failed`) and %s (recomputed); qtp_progress() errors %s; max |difference| fallback reference %s, brute force %s, theory rows %s. rv2c: %s. p_stable_crps NA check on SE-0 theory pairs: %s.%s%s",
                  verdict, fint(n_b), fint(sum(failed_col)), fint(sum(recomputed)), fint(sum(perr_b)),
                  fg(mx(a$rv_ref_maxdiff)), fg(mx(a$rv_bf_maxdiff)), fg(mx(a$rv_theory_maxdiff)), c_part, pst_txt, ref_txt,
                  paste0(if (verdict == "AMBIGUOUS") paste0(" ", paste(amb_lines, collapse = " ")) else "",
                         if (length(stale_note)) paste0(" ", stale_note) else ""))
  inv <- data.frame(quantity = c("programs", "rows compared with the fallback (rv_both)", "fallback-only rows (must be 0)",
                                 "reviews-only rows", "status: outside window / missing / extra (must be 0)", "anchor-year mismatches (must be 0)",
                                 "max |reference - fallback|", "reference NA mismatches", "brute-force reference rows", "max |reference - brute force|",
                                 "brute-force NA mismatches", "theory rows", "max |theory row - fallback|",
                                 "invariant failed: fallback_reference / brute_force_reference / theory_rows / statuses (recomputed)",
                                 "qtp_progress() errors"),
                    value = c(fint(n_b), fint(sm(a$rv_both)), fint(sm(a$rv_fallback_only)), fint(sm(a$rv_reviews_only)),
                              paste(fint(sm(a$rv_status_bad)), fint(sm(a$rv_status_missing)), fint(sm(a$rv_status_extra)), sep = " / "),
                              fint(sm(a$rv_anchor_mismatch)), fg(mx(a$rv_ref_maxdiff)), fint(sm(a$rv_ref_na_mismatch)), fint(sm(a$rv_bf_rows)),
                              fg(mx(a$rv_bf_maxdiff)), fint(sm(a$rv_bf_na_mismatch)), fint(sm(a$rv_theory_rows)), fg(mx(a$rv_theory_maxdiff)),
                              paste(fint(sum(f_ref)), fint(sum(f_bf)), fint(sum(f_th)), fint(sum(f_st)), sep = " / "), fint(sum(perr_b))),
                    stringsAsFactors = FALSE)
  bad_b <- a[failed_col | recomputed | perr_b, c("cell", "scenario", "program", "failed", "progress_error"), drop = FALSE]
  bad_c <- if (is.null(c2)) c2 else c2[perr_c | chk_over | chk_na, c("cell", "revision", "replicate", "progress_error", "check"), drop = FALSE]
  c_tab <- if (is.null(c2)) c("Not tabulated: report.R refused after rv2b and wrote no rv2c table.", "") else
    md_table(data.frame(quantity = c("replicates", "max |qtp_progress() - direct recomputation|", "replicates over 1e-9", "replicates without a value (no qtp_progress() error)",
                                     "qtp_progress() errors", "p_stable_crps NA check on SE-0 theory pairs"),
                        value = c(fint(n_c), fg(mx(chk)), fint(sum(chk_over)), fint(sum(chk_na)), fint(sum(perr_c)), pst_txt)))
  if (is.null(v)) {
    run_tab <- c("Run counts: `validation.csv` was not written (report.R refused before writing it).", "")
  } else {
    vv <- v[v$study %in% c("rv2b", "rv2c"), , drop = FALSE]
    if (!nrow(vv)) miss("no rv2b or rv2c rows in validation.csv")
    w <- T[["warnings.csv"]]
    wl <- if (is.null(w)) { if (sum(vv$warnings) > 0) miss("warnings.csv is absent although validation.csv counts warnings"); "No warning was counted." } else {
      ww <- w[w$study %in% c("rv2b", "rv2c"), , drop = FALSE]
      c(sprintf("Warning categories outside report.R's expected list (warnings are not errors and do not enter R0): %s.",
                if (any(!ww$expected)) fint(sum(!ww$expected)) else "none"), "", if (nrow(ww)) md_table(fmt_df(ww[order(ww$expected, ww$study, -ww$count), ])) else "")
    }
    run_tab <- c("Run counts (`validation.csv`):", "", md_table(fmt_df(vv)), wl)
  }
  det <- c("### R0. Invariants and errors", "",
           "Rule (supplement, section 4): software validated only if no invariant of section 3.3 fails and `qtp_progress()` raises no error, in any program. Otherwise the failure is reported as a qtpR defect, with the program's cell and seed, and R1-R5 are not interpreted.", "",
           "rv2b:", "", md_table(inv), "rv2c:", "", c_tab, run_tab, "")
  if (nrow(bad_b) || (!is.null(bad_c) && nrow(bad_c)))
    det <- c(det, "Failing programs (seed: `qtp_progress()` used seed = program (rv2b) or replicate (rv2c); the data come from the cell's 2b or 2c evaluation stream, amendment section 7):", "",
             if (nrow(bad_b)) md_table(fmt_df(bad_b)), if (!is.null(bad_c) && nrow(bad_c)) md_table(fmt_df(bad_c)))
  if (refused) det <- c(det, sprintf("report.R refused: `report-problems.txt` (written %s; `rv2b-agreement.csv` written %s) lists:", ftime(rf$tp), ftime(rf$ta)), "",
                        paste0("    ", txt), "",
                        "report.R stops at its first refusal, so the tables it would have written after it do not exist. R0 is judged from the tables written before the refusal and from these lines.", "")
  if (length(notes) || length(amb_lines)) det <- c(det, paste("-", c(amb_lines, notes)), "")
  list(verdict = verdict, line = line, notes = c(amb_lines, notes), details = det, refused = refused)
}

# --- rv2b helpers
rv2b_pooled <- function(B, lvl, test) {
  a <- one_row(B, B$level == lvl & B$scenario == POOLED_LAB & B$test == test, sprintf("%s, %s, pooled null scenarios (rv2b-rejection.csv)", lvl, test))
  sc <- B[B$level == lvl & B$null == NULL_LAB & B$scenario != POOLED_LAB & B$test == test, , drop = FALSE]
  if (nrow(sc) != length(RV_NULL) || !setequal(sc$scenario, RV_NULL))
    miss(sprintf("%s, %s: the null-scenario rows of rv2b-rejection.csv are not exactly %s", lvl, test, paste(RV_NULL, collapse = ", ")))
  sc <- sc[match(RV_NULL, sc$scenario), ]
  list(A = c(rate = a$rate, se = a$mcse, tests = a$tests, units = a$units, size = a$size_under_null),
       B = c(rate = mean(sc$rate), se = sqrt(sum(sc$mcse^2)) / nrow(sc), n = nrow(sc)), scen = sc)
}
# Verdicts rest on report.R's pooled row: the supplement's section 3.4 defines the pooled rates
# as rates over all tests (about 300,000 tests from 5,760 programs; 25,200 rv2c tests), and R1
# and R4 name the tables whose pooled rows these are. The equal-weight mean of the scenario
# (rv2b) or cell (rv2c) rates is shown as a sensitivity figure only; it enters no verdict.
band_verdict <- function(r, what) {
  if (is.na(r)) miss(paste0(what, ": the pooled rate is NA (no test)"))
  if (in_band(r)) "PASS" else "FAIL"
}
band_word <- function(r) ifelse(is.na(in_band(r)), "rate NA", ifelse(in_band(r), "inside [.025, .075]", "outside [.025, .075]"))
sens_txt <- function(Bq, over) sprintf("Sensitivity only (equal weight over the %s %s, MC SE sqrt(sum se^2)/%s; not a reading of the rule, it cannot change the verdict): %s, %s.",
                                       fint(Bq[["n"]]), over, fint(Bq[["n"]]), fse(Bq[["rate"]], Bq[["se"]]), band_word(Bq[["rate"]]))
detect <- function(r1, se1, r0, se0) {
  cse <- sqrt(se1^2 + se0^2)
  list(diff = r1 - r0, cse = cse, yes = (r1 - r0) > 3 * cse)
}
det_text <- function(d, yes = "detects", no = "does not detect") sprintf("excess %s vs 3 x %s = %s -> %s", f4(d$diff), f4(d$cse), f4(3 * d$cse),
                                ifelse(is.na(d$yes), "NA", ifelse(d$yes, yes, no)))

eval_validity <- function(B, BF, id, title, lvl, test, scope_note = NULL) {
  P <- rv2b_pooled(B, lvl, test)
  A <- P$A; Bq <- P$B
  verdict <- band_verdict(A[["rate"]], sprintf("%s, %s (rv2b-rejection.csv)", lvl, test))
  sc <- P$scen
  fac <- BF[BF$comparison == lvl & BF$test == test, , drop = FALSE]
  if (!nrow(fac)) miss(sprintf("no rows for %s, %s in rv2b-rejection-null-by-factor.csv", lvl, test))
  sc_out <- sc$scenario[!in_band(sc$rate) %in% TRUE]
  fac_out <- paste(fac$factor, fac$level)[!in_band(fac$rate) %in% TRUE]
  size <- A[["size"]]
  expect_size <- if (startsWith(test, "p_stable")) SIZE200 else .05
  size_note <- if (!isTRUE(abs(size - expect_size) < 1e-6))
    sprintf(" AMBIGUOUS: the table's attainable size is %s, not %s; the run's number of draws differs from config/full.R. Reading A: report against the table's size (shown). Reading B: report against %s, giving %s.",
            f4(size), f4(expect_size), f4(expect_size), fs4(A[["rate"]] - expect_size)) else ""
  line <- sprintf("%s (%s): %s. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) %s (MC SE %s; %s tests in %s programs), %s. Against its attainable size %s: %s (%s MC SEs).%s Null scenarios outside the band: %s. Factor levels outside the band (limitations): %s. %s",
                  id, title, verdict, f4(A[["rate"]]), f4(A[["se"]]), fint(A[["tests"]]), fint(A[["units"]]), band_word(A[["rate"]]),
                  f4(size), fs4(A[["rate"]] - size), f1((A[["rate"]] - size) / A[["se"]]), size_note,
                  if (length(sc_out)) paste(sc_out, collapse = ", ") else paste0("none of ", length(RV_NULL)),
                  if (length(fac_out)) paste(fac_out, collapse = ", ") else paste0("none of ", nrow(fac)),
                  sens_txt(Bq, "null scenarios"))
  flag <- function(r) ifelse(in_band(r) %in% TRUE, "", "LIMITATION: outside band")
  det <- c(sprintf("#### %s: %s, validity", sub(" validity$", "", id), title), "", if (length(scope_note)) c(scope_note, ""),
           md_table(data.frame(rate = c("pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate",
                                        "sensitivity only: equal weight over the null scenarios (enters no verdict)"),
                               "rate (MC SE)" = c(fse(A[["rate"]], A[["se"]]), fse(Bq[["rate"]], Bq[["se"]])),
                               tests = c(fint(A[["tests"]]), "-"), programs = c(fint(A[["units"]]), "-"),
                               "inside band" = yesno(in_band(c(A[["rate"]], Bq[["rate"]]))), check.names = FALSE)),
           "Per null scenario:", "",
           md_table(data.frame(scenario = sc$scenario, "rate (MC SE)" = fse(sc$rate, sc$mcse), tests = fint(sc$tests), programs = fint(sc$units),
                               "inside band" = yesno(in_band(sc$rate)), flag = flag(sc$rate), check.names = FALSE)),
           "Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):", "",
           md_table(data.frame(factor = fac$factor, level = fac$level, "rate (MC SE)" = fse(fac$rate, fac$mcse), tests = fint(fac$tests),
                               programs = fint(fac$units), "inside band" = yesno(in_band(fac$rate)), flag = flag(fac$rate), check.names = FALSE)))
  list(verdict = verdict, line = line, details = det, P = P)
}

eval_detection <- function(B, id, title, lvl, test, P) {
  ns <- B[B$level == lvl & B$null == NONNULL_LAB & B$test == test, , drop = FALSE]
  if (nrow(ns) != length(RV_NONNULL) || !setequal(ns$scenario, RV_NONNULL))
    miss(sprintf("%s, %s: the non-null rows of rv2b-rejection.csv are not exactly %s", lvl, test, paste(RV_NONNULL, collapse = ", ")))
  ns <- ns[match(RV_NONNULL, ns$scenario), ]
  A <- P$A; Bq <- P$B
  dA <- detect(ns$rate, ns$mcse, A[["rate"]], A[["se"]]); dB <- detect(ns$rate, ns$mcse, Bq[["rate"]], Bq[["se"]])
  per <- vapply(seq_len(nrow(ns)), function(i) sprintf("%s %s: %s", ns$scenario[i], fse(ns$rate[i], ns$mcse[i]), det_text(lapply(dA, `[`, i))), "")
  line <- sprintf("%s (%s): REPORTED. Pooled null rate %s (report.R's pooled row). %s.", id, title, fse(A[["rate"]], A[["se"]]), paste(per, collapse = "; "))
  det <- c(sprintf("#### %s: %s, detection", sub(" detection$", "", id), title), "",
           "Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.", "",
           md_table(data.frame(scenario = ns$scenario, "rate (MC SE)" = fse(ns$rate, ns$mcse), tests = fint(ns$tests), programs = fint(ns$units),
                               "excess over pooled null" = f4(dA$diff), "3 x combined MC SE" = f4(3 * dA$cse), "detects" = yesno(dA$yes),
                               "sensitivity: excess over equal-weight null" = f4(dB$diff), "sensitivity: 3 x combined MC SE" = f4(3 * dB$cse),
                               "sensitivity: detects" = yesno(dB$yes), check.names = FALSE)))
  list(line = line, details = det)
}

# --- rv2c helpers
rv2c_pooled <- function(R, RC, rev, test) {
  a <- one_row(R, R$revision == rev & R$overlap == "all" & R$relations == "all" & R$mas == "all" & R$test == test,
               sprintf("rv2c %s, %s, pooled (rv2c-rejection.csv)", rev, test))
  cl <- RC[RC$revision == rev & RC$test == test, , drop = FALSE]
  if (!nrow(cl)) miss(sprintf("no rv2c %s cells for %s in rv2c-rejection-by-cell.csv", rev, test))
  list(A = c(rate = a$rate, se = a$mcse, tests = a$tests, units = a$units, size = a$size_under_null),
       B = c(rate = mean(cl$rate), se = sqrt(sum(cl$mcse^2)) / nrow(cl), n = nrow(cl)), cells = cl)
}
margin_rows <- function(R, rev, test, margin) {
  others <- setdiff(c("overlap", "relations", "mas"), margin)
  x <- R[R$revision == rev & R$test == test & R[[margin]] != "all" & R[[others[1]]] == "all" & R[[others[2]]] == "all", , drop = FALSE]
  if (!nrow(x)) miss(sprintf("no %s margin rows for rv2c %s, %s", margin, rev, test))
  x[order(as.numeric(x[[margin]])), ]
}

eval_R4 <- function(R, RC, test, id, title) {
  P <- rv2c_pooled(R, RC, "lateral", test)
  A <- P$A; Bq <- P$B
  verdict <- band_verdict(A[["rate"]], sprintf("rv2c lateral, %s (rv2c-rejection.csv)", test))
  mg <- do.call(rbind, lapply(c("overlap", "relations", "mas"), function(m) { x <- margin_rows(R, "lateral", test, m); data.frame(margin = m, level = x[[m]], rate = x$rate, mcse = x$mcse, tests = x$tests, units = x$units) }))
  cl <- P$cells; cl <- cl[order(as.numeric(cl$overlap), as.numeric(cl$relations), as.numeric(cl$mas)), ]
  out_m <- paste(mg$margin, mg$level)[!in_band(mg$rate) %in% TRUE]; out_c <- sum(!in_band(cl$rate) %in% TRUE)
  line <- sprintf("%s (%s): %s. Lateral pooled rate (report.R's pooled row: all lateral tests, MC SE clustered by replicate) %s (MC SE %s; %s tests in %s replicates), %s. Reported (no rule attached): margins outside the band: %s; cells outside the band: %s of %s. %s",
                  id, title, verdict, f4(A[["rate"]]), f4(A[["se"]]), fint(A[["tests"]]), fint(A[["units"]]), band_word(A[["rate"]]),
                  if (length(out_m)) paste(out_m, collapse = ", ") else "none", fint(out_c), fint(nrow(cl)), sens_txt(Bq, "lateral cells"))
  det <- c(sprintf("#### %s: %s", id, title), "",
           md_table(data.frame(rate = c("lateral pooled rate: report.R's pooled row (tests pooled; MC SE clustered by replicate); the rule's rate",
                                        "sensitivity only: equal weight over the lateral cells (enters no verdict)"),
                               "rate (MC SE)" = c(fse(A[["rate"]], A[["se"]]), fse(Bq[["rate"]], Bq[["se"]])),
                               tests = c(fint(A[["tests"]]), "-"), replicates = c(fint(A[["units"]]), "-"),
                               "inside band" = yesno(in_band(c(A[["rate"]], Bq[["rate"]]))), check.names = FALSE)),
           "By overlap, number of relations and checkpoints per relation (`rv2c-rejection.csv`; reported):", "",
           md_table(data.frame(margin = mg$margin, level = mg$level, "rate (MC SE)" = fse(mg$rate, mg$mcse), tests = fint(mg$tests),
                               replicates = fint(mg$units), "inside band" = yesno(in_band(mg$rate)), check.names = FALSE)),
           "By cell (`rv2c-rejection-by-cell.csv`; reported):", "",
           md_table(data.frame(cell = cl$cell, overlap = cl$overlap, relations = cl$relations, mas = cl$mas, "rate (MC SE)" = fse(cl$rate, cl$mcse),
                               tests = fint(cl$tests), replicates = fint(cl$units), "inside band" = yesno(in_band(cl$rate)), check.names = FALSE)))
  list(verdict = verdict, line = line, details = det, P = P)
}

eval_R5 <- function(R, RC, test, id, title, lat) {
  I <- rv2c_pooled(R, RC, "improving", test)
  dA <- detect(I$A[["rate"]], I$A[["se"]], lat$A[["rate"]], lat$A[["se"]])
  dB <- detect(I$B[["rate"]], I$B[["se"]], lat$B[["rate"]], lat$B[["se"]])
  if (is.na(dA$yes)) miss(sprintf("rv2c %s: the pooled improving or lateral rate, or its MC SE, is NA", test))
  verdict <- if (dA$yes) "PASS" else "FAIL"
  rd <- sprintf("Improving %s vs lateral %s (report.R's pooled rows): %s.", fse(I$A[["rate"]], I$A[["se"]]), fse(lat$A[["rate"]], lat$A[["se"]]),
                det_text(dA, "has power", "no power shown"))
  sens <- sprintf("Sensitivity only (equal cell weights; it cannot change the verdict): improving %s vs lateral %s: %s.",
                  fse(I$B[["rate"]], I$B[["se"]]), fse(lat$B[["rate"]], lat$B[["se"]]), det_text(dB, "has power", "no power shown"))
  mrows <- list(); mtxt <- character()
  for (m in c("relations", "mas")) {
    im <- margin_rows(R, "improving", test, m); lm <- margin_rows(R, "lateral", test, m)
    j <- match(im[[m]], lm[[m]])
    if (anyNA(j)) miss(sprintf("lateral %s margin rows do not match the improving ones", m))
    lm <- lm[j, ]
    d1 <- detect(im$rate, im$mcse, lm$rate, lm$mcse)                     # same-level reading
    d2 <- detect(im$rate, im$mcse, lat$A[["rate"]], lat$A[["se"]])       # pooled-lateral reading
    amb <- is.na(d1$yes) | is.na(d2$yes) | d1$yes != d2$yes
    a <- ifelse(amb, "AMBIGUOUS (both readings are in the verdict line)", ifelse(d1$yes, "has power", "no power shown"))
    mtxt <- c(mtxt, vapply(seq_along(a), function(i) {
      if (!amb[i]) return(sprintf("%s %s: %s", m, im[[m]][i], a[i]))
      sprintf("%s %s: AMBIGUOUS: reading A (the lateral rate at the same level, %s): %s; reading B (the pooled lateral rate): %s",
              m, im[[m]][i], fse(lm$rate[i], lm$mcse[i]), det_text(lapply(d1, `[`, i), "has power", "no power shown"),
              det_text(lapply(d2, `[`, i), "has power", "no power shown"))
    }, ""))
    mrows[[m]] <- data.frame(margin = m, level = im[[m]], "improving (MC SE)" = fse(im$rate, im$mcse), "lateral, same level (MC SE)" = fse(lm$rate, lm$mcse),
                             "excess (same level)" = f4(d1$diff), "3 x combined MC SE (same level)" = f4(3 * d1$cse), "has power (same level)" = yesno(d1$yes),
                             "excess (pooled lateral)" = f4(d2$diff), "3 x combined MC SE (pooled lateral)" = f4(3 * d2$cse), "has power (pooled lateral)" = yesno(d2$yes),
                             summary = a, check.names = FALSE, stringsAsFactors = FALSE)
  }
  mg <- do.call(rbind, mrows)
  line <- sprintf("%s (%s): %s. %s By relations and by checkpoints per relation (reported): %s. %s", id, title, verdict, rd, paste(mtxt, collapse = "; "), sens)
  det <- c(sprintf("#### %s: %s", id, title), "",
           md_table(data.frame(rate = c("report.R's pooled rows; the rule's rates", "sensitivity only: equal cell weights (enters no verdict)"),
                               "improving (MC SE)" = c(fse(I$A[["rate"]], I$A[["se"]]), fse(I$B[["rate"]], I$B[["se"]])),
                               "lateral (MC SE)" = c(fse(lat$A[["rate"]], lat$A[["se"]]), fse(lat$B[["rate"]], lat$B[["se"]])),
                               excess = f4(c(dA$diff, dB$diff)), "3 x combined MC SE" = f4(3 * c(dA$cse, dB$cse)),
                               "has power" = yesno(c(dA$yes, dB$yes)), check.names = FALSE)),
           "By relations and by checkpoints per relation (`mas`). Reading A compares each improving margin with the lateral rate at the same margin level; reading B compares it with the pooled lateral rate (first row above). The rule does not say which; AMBIGUOUS where they disagree.", "",
           md_table(mg))
  list(verdict = verdict, line = line, details = det)
}

eval_E1 <- function(B, BF) {
  P <- rv2b_pooled(B, LV_PAIR, "crps_gain_p")
  fac <- BF[BF$comparison == LV_PAIR & BF$test == "crps_gain_p", , drop = FALSE]
  if (!nrow(fac)) miss("no crps_gain_p rows in rv2b-rejection-null-by-factor.csv")
  sc <- P$scen
  line <- sprintf("E1 (rv2b conditional gain test `crps_gain_p`, review pairs, null scenarios; descriptive): REPORTED. Pooled null rate (report.R's pooled row) %s (%s tests in %s programs); per null scenario: %s. Sensitivity only (equal weight over the null scenarios): %s.",
                  fse(P$A[["rate"]], P$A[["se"]]), fint(P$A[["tests"]]), fint(P$A[["units"]]),
                  paste(sprintf("%s %s", sc$scenario, fse(sc$rate, sc$mcse)), collapse = "; "), fse(P$B[["rate"]], P$B[["se"]]))
  det <- c("#### E1: rv2b `crps_gain_p` under the null scenarios (descriptive)", "",
           "qtpR's documentation says this test \"rejects often under a stable effect when the later checkpoint is more precise\"; the arm measures how often. No rule is attached.", "",
           md_table(data.frame(scenario = c(POOLED_LAB, "sensitivity only: equal weight over null scenarios", sc$scenario),
                               "rate (MC SE)" = c(fse(P$A[["rate"]], P$A[["se"]]), fse(P$B[["rate"]], P$B[["se"]]), fse(sc$rate, sc$mcse)),
                               tests = c(fint(P$A[["tests"]]), "-", fint(sc$tests)), programs = c(fint(P$A[["units"]]), "-", fint(sc$units)), check.names = FALSE)),
           md_table(data.frame(factor = fac$factor, level = fac$level, "rate (MC SE)" = fse(fac$rate, fac$mcse), tests = fint(fac$tests),
                               programs = fint(fac$units), check.names = FALSE)))
  list(line = line, details = det)
}

interp_lines <- function() {
  x <- readLines(supplement_file, encoding = "UTF-8", warn = FALSE)
  l1 <- grep("^- If R0, R1 and R4 pass", x, value = TRUE); l2 <- grep("^- If R1 or R4 fails", x, value = TRUE)
  if (length(l1) != 1L || length(l2) != 1L) miss("the two interpretation lines in SUPPLEMENT-REVIEWS-ARM.md, section 4")
  list(pass = sub("^- ", "", l1), fail = sub("^- ", "", l2))
}

R3_SET <- list(
  list(id = "R3a", lvl = LV_PAIR, test = "p_stable_log", title = "rv2b `p_stable_log`, review pairs"),
  list(id = "R3b", lvl = LV_PAIR, test = "change_p", title = "rv2b change test `change_p`, review pairs (normal test; size .05)"),
  list(id = "R3c", lvl = LV_CHK, test = "p_stable_crps", title = "rv2b checkpoint vs reference (`$reviews`), `p_stable_crps`"),
  list(id = "R3d", lvl = LV_CHK, test = "p_stable_log", title = "rv2b checkpoint vs reference (`$reviews`), `p_stable_log`",
       note = "AMBIGUOUS: whether R3 covers this statistic. R3 names the checkpoint-vs-reference comparison, not its statistic. Reading A: only `p_stable_crps` (the primary statistic of R1), so this row is not a rule outcome. Reading B: every statistic report.R tabulates for the comparison, so the verdict here is a rule outcome."),
  list(id = "R3e", lvl = LV_REL, test = "p_stable_crps", title = "rv2b relation-level pooled test (`$relations`), `p_stable_crps`"),
  list(id = "R3f", lvl = LV_REL, test = "p_stable_log", title = "rv2b relation-level pooled test (`$relations`), `p_stable_log`",
       note = "AMBIGUOUS: whether R3 covers this statistic. R3 names the relation-level pooled test, not its statistic. Reading A: only `p_stable_crps`, so this row is not a rule outcome. Reading B: every statistic report.R tabulates for it, so the verdict here is a rule outcome."))

build_reviews <- function() {
  say("----", paste("reviews tables:", rev_dir))
  FULLONLY_TABLES <<- character()
  all_req <- c(REV_REQ_R0, REV_REQ_RULES)
  rf <- rev_refusal(rev_dir)
  if (rf$state == "stale") say("ok", "report-problems.txt in the run folder is older than rv2b-agreement.csv: from an earlier report.R invocation; not used")
  if (rf$state == "current") {
    say("refused", "report-problems.txt in the run folder is not older than rv2b-agreement.csv (or that table is absent): report.R refused; R0 is judged from the tables it wrote before refusing and from its lines")
    if (!DRY) cat(paste0("    ", rf$lines), sep = "\n")
    ag <- file.path(rev_dir, "rv2b-agreement.csv")
    if (!file.exists(ag)) { say("missing", "rv2b-agreement.csv (report.R refused before writing any reviews table)"); FAILED <<- TRUE
      stop("report.R refused before writing any reviews table (report-problems.txt, quoted above): cell files are missing or malformed, so R0 cannot be judged; nothing written") }
    T <- load_tables(rev_dir, all_req, optional = setdiff(names(all_req), "rv2b-agreement.csv"), colclasses = REV_CC,
                     not_before = file.mtime(ag), ref = "rv2b-agreement.csv")
  } else {
    T <- load_tables(rev_dir, all_req, optional = c("warnings.csv", if (!DRY) names(REV_REQ_RULES)), colclasses = REV_CC)
  }
  if (!DRY && FAILED) stop("needed reviews tables or columns are missing (see the lines above); nothing written")
  refused <- rf$state == "current"
  il <- run_step("interpretation lines (SUPPLEMENT-REVIEWS-ARM.md section 4)", interp_lines)
  r0 <- run_step("R0 invariants and errors (rv2b-agreement.csv, rv2c-agreement.csv, report-problems.txt)", function() eval_R0(T, rf))
  skip <- !DRY && !is.null(r0) && r0$verdict == "FAIL"
  if (!DRY && !skip) {
    # after a refusal that does not fail R0 (only the AMBIGUOUS p_stable_crps check can do that),
    # report.R has written the rv2b rejection tables but no rv2c rejection table
    need <- if (refused) c("rv2b-rejection.csv", "rv2b-rejection-null-by-factor.csv") else names(REV_REQ_RULES)
    for (f in need) if (is.null(T[[f]])) { say("missing", f); FAILED <<- TRUE }
  }
  if (!DRY && FAILED) stop("a needed reviews table is missing, or R0 could not be evaluated (see the lines above); nothing written")
  na_c <- !DRY && refused && (is.null(T[["rv2c-rejection.csv"]]) || is.null(T[["rv2c-rejection-by-cell.csv"]]))
  not_avail <- function(id) list(verdict = "NOT AVAILABLE", details = character(),
    line = sprintf("%s: NOT AVAILABLE. report.R refused before writing `rv2c-rejection.csv` and `rv2c-rejection-by-cell.csv` (see R0).", id))
  res <- list()
  if (!skip) {
    B <- T[["rv2b-rejection.csv"]]; BF <- T[["rv2b-rejection-null-by-factor.csv"]]
    R <- T[["rv2c-rejection.csv"]]; RC <- T[["rv2c-rejection-by-cell.csv"]]
    need_b <- function() { tab(T, "rv2b-rejection.csv"); tab(T, "rv2b-rejection-null-by-factor.csv") }
    need_c <- function() { tab(T, "rv2c-rejection.csv"); tab(T, "rv2c-rejection-by-cell.csv") }
    res$R1 <- run_step("R1 p_stable_crps, review pairs, pooled null (rv2b-rejection.csv, rv2b-rejection-null-by-factor.csv)", function() {
      need_b(); eval_validity(B, BF, "R1", "rv2b stable-effect test `p_stable_crps`, successive review pairs, pooled over the null scenarios; primary", LV_PAIR, "p_stable_crps") })
    res$R2 <- run_step("R2 p_stable_crps, review pairs, non-null scenarios (rv2b-rejection.csv)", function() {
      need_b(); eval_detection(B, "R2", "rv2b `p_stable_crps`, review pairs, per non-null scenario", LV_PAIR, "p_stable_crps", rv2b_pooled(B, LV_PAIR, "p_stable_crps")) })
    res$R3 <- lapply(R3_SET, function(s) run_step(sprintf("%s %s, %s (rv2b-rejection.csv, rv2b-rejection-null-by-factor.csv)", s$id, s$test, s$lvl), function() {
      need_b()
      v <- eval_validity(B, BF, paste(s$id, "validity"), s$title, s$lvl, s$test, s$note)
      d <- eval_detection(B, paste(s$id, "detection"), s$title, s$lvl, s$test, v$P)
      if (length(s$note)) { v$line <- paste(v$line, s$note); d$line <- paste(d$line, s$note) }
      list(v = v, d = d, s = s) }))
    res$E1 <- run_step("E1 crps_gain_p under the null (rv2b-rejection.csv, rv2b-rejection-null-by-factor.csv)", function() { need_b(); eval_E1(B, BF) })
    if (na_c) {
      say("not available", "R4, R5 (report.R refused before writing the rv2c rejection tables)")
      res$R4 <- not_avail("R4"); res$R4log <- not_avail("R4 secondary (`log_gain_p`)")
      res$R5 <- not_avail("R5"); res$R5log <- not_avail("R5 secondary (`log_gain_p`)")
    } else {
      res$R4 <- run_step("R4 crps_gain_p, lateral pooled (rv2c-rejection.csv, rv2c-rejection-by-cell.csv)", function() {
        need_c(); eval_R4(R, RC, "crps_gain_p", "R4", "rv2c conditional gain test `crps_gain_p`, lateral cells pooled; primary for rv2c") })
      res$R4log <- run_step("R4 log_gain_p, lateral pooled, secondary (rv2c-rejection.csv, rv2c-rejection-by-cell.csv)", function() {
        need_c(); eval_R4(R, RC, "log_gain_p", "R4 secondary", "rv2c `log_gain_p`, lateral cells pooled; the same rule, secondary") })
      res$R5 <- run_step("R5 crps_gain_p, improving vs lateral (rv2c-rejection.csv)", function() {
        need_c(); eval_R5(R, RC, "crps_gain_p", "R5", "rv2c improving cells, `crps_gain_p`, against the lateral rate", rv2c_pooled(R, RC, "lateral", "crps_gain_p")) })
      res$R5log <- run_step("R5 log_gain_p, improving vs lateral, secondary (rv2c-rejection.csv)", function() {
        need_c(); eval_R5(R, RC, "log_gain_p", "R5 secondary", "rv2c improving cells, `log_gain_p`, against the lateral rate (R5 names no statistic; shown as the secondary reading)", rv2c_pooled(R, RC, "lateral", "log_gain_p")) })
    }
  }
  it <- run_step("interpretation selected by the verdicts", function() {
    if (is.null(il) || is.null(r0)) miss("R0 or the interpretation lines")
    if (r0$verdict == "FAIL")
      return(c("None of the supplement's interpretation lines applies. R0 failed: by rule R0 the failure is reported as a qtpR defect, with the program's cell and seed (see R0), and R1-R5 are not interpreted."))
    if (is.null(res$R1) || is.null(res$R4)) miss("R1 or R4 verdict")
    v1 <- res$R1$verdict; v4 <- res$R4$verdict; amb0 <- r0$verdict == "AMBIGUOUS"
    out <- character()
    if (amb0) out <- "AMBIGUOUS: R0 is ambiguous (see R0). If R0 is read as failed, no interpretation line applies and R1-R5 are not interpreted. If R0 is read as passed, the line(s) below apply."
    sel <- if (amb0) "If R0 is read as passed: selected" else "Selected"
    failed <- c(if (v1 == "FAIL") "R1 (the stable-effect test `p_stable_crps` for review sequences)", if (v4 == "FAIL") "R4 (the conditional gain test `crps_gain_p` for fixed theory values)")
    if (length(failed)) out <- c(out, sprintf("%s, because %s failed: \"%s\"", sel, paste(failed, collapse = "; and "), il$fail))
    if (!length(failed) && v4 == "NOT AVAILABLE")
      out <- c(out, sprintf("%s: R1 passes, but R4 is NOT AVAILABLE (report.R wrote no rv2c rejection table), so it cannot be decided whether R4 passes or fails.", if (amb0) "If R0 is read as passed, no line can be selected" else "No line can be selected"))
    if (!length(failed) && v4 == "PASS")
      out <- c(out, if (amb0) sprintf("If R0 is read as passed (R1 and R4 pass): selected: \"%s\"", il$pass) else sprintf("Selected (R0, R1 and R4 pass): \"%s\"", il$pass))
    if (!is.null(res$R4log) && !"NOT AVAILABLE" %in% c(v4, res$R4log$verdict) && res$R4log$verdict != v4)
      out <- c(out, sprintf("AMBIGUOUS: R4's secondary statistic `log_gain_p` gives %s; `crps_gain_p` gives %s. Reading A: R4 is judged on its primary statistic (the selection above). Reading B: R4 is judged on both statistics; then a FAIL of either selects \"%s\" for the conditional gain test.",
                            res$R4log$verdict, v4, il$fail))
    out
  })
  # assemble
  vl <- c(if (!is.null(r0)) r0$line)
  if (skip) vl <- c(vl, "R1, R2, R3, R4, R5, E1: NOT INTERPRETED (R0 failed).")
  else {
    vl <- c(vl, "NOTE (missing p-values): every rate below is over the non-missing p-values. report.R's `rv_rate()` drops NA p-values before it computes a rate and its MC SE, and `tests` counts only the non-missing ones. The tables do not count the NA p-values, so a rate with a missing p-value counted as a non-rejection cannot be computed from them.")
    if (!is.null(res$R1)) vl <- c(vl, res$R1$line)
    if (!is.null(res$R2)) vl <- c(vl, res$R2$line)
    for (x in res$R3) if (!is.null(x)) vl <- c(vl, x$v$line, x$d$line)
    if (!is.null(res$R4)) vl <- c(vl, res$R4$line)
    if (!is.null(res$R4log)) vl <- c(vl, res$R4log$line)
    if (!is.null(res$R5)) vl <- c(vl, res$R5$line)
    if (!is.null(res$R5log)) vl <- c(vl, res$R5log$line)
    if (!is.null(res$E1)) vl <- c(vl, res$E1$line)
  }
  md <- c("# Reviews arm (supplementary analysis): decision rules R0-R5 and E1", "",
          "Supplementary analysis under `SUPPLEMENT-REVIEWS-ARM.md` (frozen 2026-12-05). It is not part of the first report of results (amendment, section 4.6). The rules of the supplement's section 4 are evaluated mechanically, as written, by `first-report.R` (fixed 2026-12-05, before any confirmatory result existed).", "",
          sprintf("Tables: `%s`. Evaluated: %s.", rev_dir, format(Sys.time(), "%Y-%m-%d %H:%M")), "",
          "Conventions: two-sided at alpha = .05; liberal band [.025, .075], ends included; attainable size of `p_stable_* <= .05` with 200 draws = 10/201 = .0498. Null scenarios of rv2b: M, M_scope, P1, P2, S2, D3; non-null: S1, P3, D1, D2. Rates and MC SEs are report.R's (tests pooled, MC SE clustered by program in rv2b and by replicate in rv2c). A pooled rate is report.R's pooled row, a rate over all tests of the null scenarios (rv2b) or of the lateral or improving cells (rv2c): the supplement's section 3.4 defines the pooled rates so (about 300,000 tests from 5,760 programs; 25,200 rv2c tests), and R1 and R4 name the tables that hold these rows. The equal-weight mean of the scenario (rv2b) or cell (rv2c) rates, with MC SE sqrt(sum se^2)/n, is shown as a sensitivity figure only; it enters no verdict and no interpretation. \"3 combined MC SEs\" is 3 sqrt(se1^2 + se2^2).", "",
          "## Verdicts", "", paste("-", vl), "", "## Interpretation (supplement, section 4, \"Interpretation\")", "",
          if (!is.null(it)) paste("-", it) else "- not available", "", "## Details", "",
          if (!is.null(r0)) r0$details)
  if (!skip) {
    if (!is.null(res$R1)) md <- c(md, "### R1", "", res$R1$details)
    if (!is.null(res$R2)) md <- c(md, "### R2", "", res$R2$details)
    md <- c(md, "### R3 (the rules of R1 and R2, each secondary test on its own)", "")
    for (x in res$R3) if (!is.null(x)) md <- c(md, x$v$details, x$d$details)
    if (!is.null(res$R4)) md <- c(md, "### R4", "", res$R4$details)
    if (!is.null(res$R4log)) md <- c(md, res$R4log$details)
    if (!is.null(res$R5)) md <- c(md, "### R5", "", res$R5$details)
    if (!is.null(res$R5log)) md <- c(md, res$R5log$details)
    if (!is.null(res$E1)) md <- c(md, "### E1", "", res$E1$details)
  }
  md
}

# ================================================================== main
say("----", if (DRY) "DRY RUN: checks files, columns, rows and computations; prints no number and writes no file" else "first report")
core_md <- if (only %in% c("both", "core")) tryCatch(build_core(), error = function(e) { say("ERROR", conditionMessage(e)); FAILED <<- TRUE; NULL })
rev_md <- if (only %in% c("both", "reviews")) tryCatch(build_reviews(), error = function(e) { say("ERROR", if (DRY) gsub("[0-9]+", "#", conditionMessage(e)) else conditionMessage(e)); FAILED <<- TRUE; NULL })
if (DRY) {
  say("----", if (FAILED) "dry run finished: some checks are missing or failed (see above)" else "dry run finished: every check ok (full-only tables aside)")
  quit(save = "no", status = if (FAILED) 1L else 0L)
}
if (FAILED) { cat("\nSTOPPED: a needed table, column or row is missing, or a computation failed (see above). Nothing was written.\n"); quit(save = "no", status = 1L) }
wr <- function(x, name) {
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  p <- file.path(out_dir, name); con <- file(p, open = "w", encoding = "UTF-8"); writeLines(x, con); close(con)
  cat("written:", normalizePath(p, winslash = "/"), "\n")
}
if (!is.null(core_md)) wr(core_md, "first-report-core.md")
if (!is.null(rev_md)) wr(rev_md, "first-report-reviews.md")
