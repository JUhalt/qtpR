# The "In plain words" part of the printed summaries of qtp() and
# qtp_reviews() fits.

# Sentences for one line of aggregated scores `x` (a row of qtp_aggregate()):
# how far off the commitments were, and whether they forecast better or worse
# than the reference, with a 95% interval. They state direction and
# uncertainty only. Words that grade a difference ("slightly") or label a
# program ("progressive") would need cut-offs calibrated across programs, and
# there are none. `words` names the forecasts, the rows, the reference and
# the clusters. `caution` is a sentence on coverage from tau_caution().
plain_words <- function(x, words, skill = TRUE, digits = 3, caution = NULL) {
  f <- function(v) formatC(v, digits = digits, format = "f")
  if (!isTRUE(x$accuracy_n > 0)) return(character())
  out <- sprintf("%s differed from the %s by %s on average, and %.0f%% fell inside the %s' 95%% prediction intervals, where 95%% are expected.",
                 words[["rows"]], words[["forecasts"]], f(x$mean_absolute_error), 100 * x$coverage_95,
                 words[["forecasts"]])
  out <- c(out, caution)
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

# "Later estimates" when the holdout scores only later rows
scored_noun <- function(noun, holdout, later) {
  if (holdout %in% later) paste("Later", noun) else
    sprintf("The scored %s (with holdout = \"%s\", not all are later)", noun, holdout)
}

# Relations with fewer usable estimates than this cannot show whether a
# commitment's intervals are right (studies/sim5-fitted-tau, sim6-tau-by-size)
small_relation_rows <- 10L

# Scored rows, and those in relations whose own tau rests on fewer than
# small_relation_rows estimates. `scored` and `evidence` hold the relation of
# every scored row and of every row usable as evidence. A relation without
# usable evidence counts as small.
small_relation_count <- function(scored, evidence) {
  k <- table(as.character(evidence))[as.character(scored)]
  c(small = sum(is.na(k) | k < small_relation_rows), scored = length(scored))
}

# What the simulations say about the 95% intervals of a fit, as a sentence.
# They tested qtp(), not qtp_reviews() (`tested`).
tau_caution <- function(tau, count, noun = "estimates", tested = TRUE) {
  see <- "(see \"Relations with few rows\" in ?qtp)"
  if (is.null(count) || !isTRUE(count[["scored"]] > 0)) return(NULL)
  if (identical(tau, "prequential"))
    return(sprintf("With tau = \"prequential\", 95%% intervals were often too narrow in our simulations%s, even with 20 %s per relation %s.",
                   if (tested) "" else " of qtp()", noun, see))
  if (!identical(tau, "relation") || count[["small"]] == 0) return(NULL)
  sprintf("%s %d rows %s from relations with fewer than %d %s. Their intervals can be far too wide or too narrow, so the share inside them says little %s.%s",
          if (count[["small"]] == count[["scored"]]) "All" else sprintf("%d of the", count[["small"]]),
          count[["scored"]], if (count[["small"]] == 1L) "comes" else "come", small_relation_rows, noun, see,
          if (tested) "" else " That was tested for qtp(), not for reviews.")
}

cat_plain_words <- function(text) {
  if (!length(text)) return(invisible())
  cat("\nIn plain words\n")
  cat(strwrap(text, width = max(40L, getOption("width")), indent = 2L, exdent = 4L), sep = "\n")
}
