# The "In plain words" part of the printed summaries of qtp() and
# qtp_reviews() fits.

# The relative difference that all.equal() ascribes to floating-point
# arithmetic: numbers that differ by less count as equal.
floating_error <- sqrt(.Machine$double.eps)

# Numbers that are not zero but were printed as zero, as the text `out`. It is
# read as text, because options(OutDec = ",") may give it a decimal comma.
printed_as_zero <- function(v, out) !is.na(v) & v != 0 & !grepl("[1-9]", out)

# Numbers with a fixed number of decimals. A number that is not zero but would
# print as zero (a small difference, or effects in very small units) gets two
# significant digits instead.
decimals <- function(v, digits) {
  out <- formatC(v, digits = digits, format = "f")
  tiny <- which(printed_as_zero(v, out))
  if (length(tiny)) out[tiny] <- formatC(v[tiny], digits = 2L, format = "g")
  out
}

# Two different numbers as text, with `digits` decimals. When these would not
# tell the numbers apart or would print one of them as zero, both get enough
# significant digits to show their difference.
decimals_pair <- function(a, b, digits) {
  out <- formatC(c(a, b), digits = digits, format = "f")
  if (a != b && (out[1L] == out[2L] || any(printed_as_zero(c(a, b), out)))) {
    needed <- floor(log10(max(abs(c(a, b))) / abs(a - b))) + 3
    out <- trimws(formatC(c(a, b), digits = min(15, needed), format = "g"))
  }
  out
}

# Skill within floating-point error of zero, relative to the mean CRPS `crps`
# it was computed from: both forecasters are then the same. This holds for
# estimates up to about 1e7 times their SEs, which lose that many digits.
no_skill <- function(skill, crps) !is.na(skill) & abs(skill) <= floating_error * crps

# Scores with such rounding errors set to 0, for printing.
drop_rounding <- function(v, crps) ifelse(no_skill(v, crps), 0, v)

# Sentences for one line of aggregated scores `x` (a row of qtp_aggregate()):
# how far off the commitments were, and whether they forecast better or worse
# than the reference, with a 95% interval. They state direction and
# uncertainty only. Words that grade a difference ("slightly") or label a
# program ("progressive") would need cut-offs calibrated across programs, and
# there are none. `words` names the forecasts, the rows, the reference and
# the clusters. `caution` is a sentence on coverage from tau_caution().
plain_words <- function(x, words, skill = TRUE, digits = 3, caution = NULL) {
  f <- function(v) decimals(v, digits)
  if (!isTRUE(x$accuracy_n > 0)) return(character())
  out <- sprintf("%s differed from the %s by %s on average, and %.0f%% fell inside the %s' 95%% prediction intervals, where 95%% are expected.",
                 words[["rows"]], words[["forecasts"]], f(drop_rounding(x$mean_absolute_error, x$mean_crps)), 100 * x$coverage_95,
                 words[["forecasts"]])
  out <- c(out, caution)
  if (skill && isTRUE(x$skill_n > 0)) {
    s <- x$skill_crps
    than <- sprintf("than %s", words[["reference"]])
    lead <- sprintf("On average, the %s forecast %s", words[["forecasts"]], if (s > 0) "better" else "worse")
    by <- sprintf("by %s per %s (CRPS, in the units of the %ss)", f(abs(s)), words[["row"]], words[["row"]])
    beyond <- function(v, se) isTRUE(abs(v) > stats::qt(.975, x$skill_sources - 1) * se)
    if (no_skill(s, max(x$mean_crps, x$mean_absolute_error, na.rm = TRUE))) {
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
      # studies/skill-interval: right for the scored commitments, too narrow
      # for commitments of their kind
      out[length(out)] <- paste(out[length(out)], sprintf(
        "The CI is about these %s only, not about others of their kind.", words[["forecasts"]]))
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
  rows <- if (count[["scored"]] == 1L) "The one scored row comes" else
    sprintf("%s %d rows %s",
            if (count[["small"]] == count[["scored"]]) "All" else sprintf("%d of the", count[["small"]]),
            count[["scored"]], if (count[["small"]] == 1L) "comes" else "come")
  sprintf("%s from relations with fewer than %d %s. Their intervals can be far too wide or too narrow, so the share inside them says little %s.%s",
          rows, small_relation_rows, noun, see,
          if (tested) "" else " That was tested for qtp(), not for reviews.")
}

cat_plain_words <- function(text) {
  if (!length(text)) return(invisible())
  cat("\nIn plain words\n")
  cat(strwrap(text, width = max(40L, getOption("width")), indent = 2L, exdent = 4L), sep = "\n")
}
