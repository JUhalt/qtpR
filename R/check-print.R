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

#' Print, summarize and tabulate assumption checks
#'
#' `print()` reports the findings of [qtp_check()] in plain language,
#' grouped by assumption and sorted from serious to note within each group;
#' passed and skipped checks are listed at the end of each group. When one
#' check flags more than 3 relations with the same severity they are
#' collapsed into one line. `summary()` returns one row per check with its
#' worst severity, and `as.data.frame()` returns the findings or any other
#' table of the result.
#'
#' @param x,object A `qtp_check` object.
#' @param all Print every finding, including those that passed, without
#'   collapsing.
#' @param width Line width for wrapping.
#' @param row.names,optional Passed to [as.data.frame()].
#' @param what `"flags"` (default; one row per finding), `"checks"` (one row
#'   per check with its worst severity and number of findings), the name of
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
#' print(chk, all = TRUE)
#' summary(chk)
#' as.data.frame(chk, what = "dependence")
#' @name print.qtp_check
#' @export
print.qtp_check <- function(x, all = FALSE, width = getOption("width"), ...) {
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
  line(sprintf("%d checks: %d serious, %d warning, %d note, %d ok, %d skipped (%d findings in x$flags)",
               nrow(worst), tab[["serious"]], tab[["warning"]], tab[["note"]], tab[["ok"]], tab[["skipped"]],
               nrow(f)))
  tag <- c(serious = "[serious]", warning = "[warning]", note = "[note]   ", ok = "[ok]     ",
           skipped = "[skipped]")
  emit <- function(sev, txt) {
    lines <- strwrap(txt, width = width, indent = 12L, exdent = 12L)
    lines[1L] <- paste0("  ", tag[[sev]], " ", substring(lines[1L], 13L))
    cat(lines, sep = "\n")
  }
  labels <- check_collapse_labels(x)
  for (a in names(check_assumption_labels)) {
    g <- f[as.character(f$assumption) == a, , drop = FALSE]
    if (!nrow(g)) next
    cat("\n", match(a, names(check_assumption_labels)), ". ", check_assumption_labels[[a]], "\n", sep = "")
    g <- g[order(-as.integer(g$severity)), , drop = FALSE]
    show <- if (all) g else g[g$severity >= "note", , drop = FALSE]
    done <- character()
    for (i in seq_len(nrow(show))) {
      r <- show[i, ]
      sev <- as.character(r$severity)
      same <- show[show$check == r$check & show$severity == r$severity & show$scope %in% c("relation", "review"), ,
                   drop = FALSE]
      if (!all && r$scope %in% c("relation", "review") && nrow(same) > 3L) {
        key <- paste(r$check, sev)
        if (key %in% done) next
        done <- c(done, key)
        lab <- if (r$check %in% names(labels)) labels[[r$check]] else r$check
        emit(sev, sprintf("%s in %d %s: %s.", lab, nrow(same),
                          if (r$scope == "relation") "relations" else "groups",
                          chk_list(sprintf("%s (%s %s)", same$id, same$statistic,
                                           formatC(same$value, digits = 2, format = "f")), 6L)))
      } else {
        emit(sev, r$message)
      }
    }
    if (!all) {
      okr <- g[g$severity == "ok", , drop = FALSE]
      if (nrow(okr)) {
        qual <- ifelse(startsWith(okr$check, "influence_"), sub("^shift_se_", "", okr$statistic), okr$id)
        others <- okr$check %in% g$check[g$severity != "ok"]
        okc <- unique(ifelse(others & !is.na(qual), paste0(okr$check, " (", qual, ")"), okr$check))
        emit("ok", paste(okc, collapse = ", "))
      }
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
                                  findings = integer(), stringsAsFactors = FALSE))
  key <- paste(f$assumption, f$check, sep = "\r")
  first <- !duplicated(key)
  groups <- split(seq_len(nrow(f)), factor(key, levels = unique(key)))
  out <- data.frame(assumption = f$assumption[first], check = f$check[first],
                    severity = factor(check_severity_levels[vapply(groups, function(i) max(as.integer(f$severity[i])),
                                                                   integer(1))],
                                      check_severity_levels, ordered = TRUE),
                    findings = lengths(groups, use.names = FALSE), stringsAsFactors = FALSE)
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
