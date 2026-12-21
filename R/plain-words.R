# The "In plain words" part of the printed summaries of qtp() and
# qtp_reviews() fits.

# Sentences for one line of aggregated scores `x` (a row of qtp_aggregate()):
# how far off the commitments were, and whether they forecast better or worse
# than the reference, with a 95% interval. They state direction and
# uncertainty only. Words that grade a difference ("slightly") or label a
# program ("progressive") would need cut-offs calibrated across programs, and
# there are none. `words` names the forecasts, the rows, the reference and
# the clusters. `small` is the number of scored rows in relations with fewer
# than small_relation_rows estimates, where coverage says little (the tests
# studies/sim5-fitted-tau and sim6-tau-by-size).
small_relation_rows <- 10L

plain_words <- function(x, words, skill = TRUE, digits = 3, small = 0L) {
  f <- function(v) formatC(v, digits = digits, format = "f")
  if (!isTRUE(x$accuracy_n > 0)) return(character())
  out <- sprintf("%s differed from the %s by %s on average, and %.0f%% fell inside the %s' 95%% prediction intervals, where 95%% are expected.",
                 words[["rows"]], words[["forecasts"]], f(x$mean_absolute_error), 100 * x$coverage_95,
                 words[["forecasts"]])
  if (isTRUE(small > 0))
    out <- c(out, sprintf("%s %d rows %s from relations with fewer than %d estimates. Their intervals can be far too wide or too narrow, so the share inside them says little (see \"Relations with few rows\" in ?qtp).",
                          if (small == x$accuracy_n) "All" else sprintf("%d of the", small),
                          x$accuracy_n, if (small == 1L) "comes" else "come", small_relation_rows))
  if (skill && isTRUE(x$skill_n > 0)) {
    s <- x$skill_crps
    than <- sprintf("than %s", words[["reference"]])
    lead <- sprintf("On average, the %s forecast %s", words[["forecasts"]], if (s > 0) "better" else "worse")
    by <- sprintf("by %s per %s (CRPS, in the units of the %ss)", f(abs(s)), words[["row"]], words[["row"]])
    beyond <- function(v, se) isTRUE(abs(v) > stats::qt(.975, x$skill_sources - 1) * se)
    if (abs(s) < 1e-12) {
      out <- c(out, sprintf("On average, the %s forecast exactly as well as %s.", words[["forecasts"]],
                            words[["reference"]]))
    } else if (is.na(x$skill_crps_se) || x$skill_sources < 10L) {
      out <- c(out, sprintf("%s %s, %s, but %d %s %s too few to say how certain that is.", lead, than, by,
                            x$skill_sources, words[[if (x$skill_sources == 1L) "cluster" else "clusters"]],
                            if (x$skill_sources == 1L) "is" else "are"))
    } else {
      ci <- abs(s) + c(-1, 1) * stats::qt(.975, x$skill_sources - 1) * x$skill_crps_se
      range <- sprintf("95%% CI %s to %s", f(ci[1L]), f(ci[2L]))
      out <- c(out, if (ci[1L] > 0)
        sprintf("%s %s, %s. The %s excludes zero.", lead, than, by, range) else
          sprintf("%s %s, %s, but the uncertainty includes zero (%s): these data do not show which forecasts better.",
                  lead, than, by, range))
    }
    if (isTRUE(x$skill_log * s < 0) && x$skill_sources >= 10L &&
        (beyond(s, x$skill_crps_se) || beyond(x$skill_log, x$skill_log_se)))
      out <- c(out, sprintf("The log score, which punishes large misses more, points the other way (%s, SE %s), so the answer depends on the scoring rule.",
                            f(x$skill_log), f(x$skill_log_se)))
  }
  c(out, "This says how well the stated numbers forecast, not whether a theory is true or a program is progressive.")
}

cat_plain_words <- function(text) {
  if (!length(text)) return(invisible())
  cat("\nIn plain words\n")
  cat(strwrap(text, width = max(40L, getOption("width")), indent = 2L, exdent = 4L), sep = "\n")
}
