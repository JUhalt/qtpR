# The frequentist and the Bayesian test of a commitment, side by side.

# Log of the integral of exp(f) over an even grid x; f is a vector or a
# matrix with one row per grid point.
log_integral <- function(f, step) {
  f <- as.matrix(f)
  top <- apply(f, 2L, max)
  top + log(colSums(exp(sweep(f, 2L, top)))) + log(step)
}

# Log Bayes factors of a commitment, from k source means with mean `m` and
# standard deviation `s`. The commitment is `delta` with the stated SD `u`.
#   number: mu = delta + e,      e ~ N(0, u^2)
#   other:  mu = delta + e + b,  b ~ Cauchy(0, width * sigma)
#   zero:   mu = 0
# The source means are N(mu, sigma^2), with the prior 1/sigma in all three.
# With u = 0, number against other is equation 1 of Rouder et al. (2009), with a
# free width (they used 1).
# Several widths give several values of `other`.
commitment_bf <- function(m, s, k, delta, u = 0, width = sqrt(2) / 2) {
  # log likelihood at log(sigma) = x, up to a constant that all three share;
  # `extra` is the variance of mu beyond its sampling variance sigma^2 / k
  loglik <- function(x, centre, extra) {
    v <- extra + exp(2 * x) / k
    -.5 * log(v) - .5 * (m - centre)^2 / v - (k - 1) * x - .5 * (k - 1) * s^2 * exp(-2 * x)
  }
  # The peak in log(sigma) has an SD of about 1 / sqrt(2k); the step is smaller
  step <- min(.05, .7 / sqrt(2 * k))
  far <- log(max(s, abs(m - delta), abs(m)) / s)
  x <- log(s) + seq(-2.5, far + 9, by = step)
  number <- log_integral(loglik(x, delta, u^2), step)
  zero <- log_integral(loglik(x, 0, 0), step)
  # A Cauchy is a normal whose variance g has an inverse gamma(1/2, 1/2)
  # distribution. Integrate over y = log(g * width^2), which serves every width
  h <- .1
  y <- seq(min(-11, 2 * log(min(width)) - 5), 30 + 2 * far + log(k), by = h)
  given_y <- log_integral(outer(x, y, function(x, y) loglik(x, delta, u^2 + exp(y + 2 * x))), step)
  other <- vapply(width, function(w) {
    g <- y - 2 * log(w)
    log_integral(given_y - .5 * log(2 * pi) - .5 * g - .5 * exp(-g), h)
  }, 0)
  list(other = number - other, zero = number - zero)
}

# The commitments of a fit with their later estimates, as qtp_check() collects them
later_sources <- function(fit, level = .95) {
  opt <- check_options("all", 0, NULL, "PM", level, "auto", "effect_type", c("ci_lower", "ci_upper"), NULL, list(), list())
  (if (inherits(fit, "qtp_review_fit")) check_frame_review(fit, opt) else check_frame_fit(fit, opt))$founder_keys()
}

#' Test a stated number with a t test and a Bayes factor
#'
#' A theory states a number. Do the later estimates average this number?
#' `qtp_test()` gives a frequentist and a Bayesian answer to this one
#' question, side by side, for each commitment.
#'
#' @details
#' Both answers use one mean per source, and each source counts the same. So
#' both depend only on the mean of the later sources, on the standard
#' deviation between them, and on their number.
#'
#' * **The t test** is the one of the check `commitment_off` in [qtp_check()].
#'   It asks whether the mean differs from the number.
#' * **The Bayes factor** `bf` compares two claims. First: the mean is the
#'   stated number. If an SD was stated with the number, the mean may differ
#'   from it by that much (a normal distribution). Second: the mean is some
#'   other value. A `bf` of 5 means that the data are five times as likely
#'   under the first claim as under the second. A `bf` of 0.2 (1/5) means that
#'   they are five times as likely under the second. Unlike the t test it can
#'   support a number.
#'
#' The second claim needs to say how far off the number may be. It uses a
#' Cauchy distribution around the number: half of the other values lie within
#' `width` standard deviations between sources, the other half further away.
#' For a number without a stated SD this is the default Bayes factor of Rouder
#' et al. (2009) for a one-sample t test. As in their article, values above 1
#' favor the number (the R package BayesFactor prints the inverse). They
#' used a `width` of 1. The default here is the later default of BayesFactor.
#'
#' `bf_zero` compares the number with a mean of exactly 0. Almost any number of
#' the right sign beats zero. So a large value does not say that the number is
#' right. If the later estimates average .28, then .09 beats 0, only because
#' .28 is closer to .09 than to 0.
#'
#' @section How to read the result:
#' The column `reading` puts the two answers together:
#' * `"off"`: the number is off. `p_holm` is below .05, and `bf` is at most
#'   1 / `bf_cut`.
#' * `"holds"`: the data support the number. `bf` is at least `bf_cut`, and `p`
#'   is not below .05. This means close, not exact: see the table below. It does
#'   not show that the theory behind the number is right.
#' * `"mixed"`: only one of the two speaks against the number, or they
#'   contradict each other. Report both. With one number the evidence is weak.
#'   With several, look at `p` too. If `p` is small and only `p_holm` is above
#'   .05, the number may be off, but this did not survive the correction for
#'   several tests.
#' * `"not decided"`: neither is clear. This is no support for the number.
#' * `"not tested: ..."`: with the reason.
#'
#' Look at `bf_max` before you read `"not decided"`. It is the Bayes factor that
#' a perfect hit would have given with as many sources and the same spread. If
#' it is below `bf_cut`, the data could not have supported the number. With the
#' default settings that is so with fewer than 9 sources. It is also so if the
#' stated SD is too large: above about .14 of the standard deviation between
#' sources with 10 sources, .27 with 20, .31 with 40, and .35 with very many.
#'
#' The two answers come from the same data. For a number without a stated SD
#' they even come from the same t. So their agreement is not a second,
#' independent confirmation.
#'
#' Do not multiply the Bayes factors of several relations. The product compares
#' "all numbers are right" with "all are wrong", and the truth usually lies in
#' between.
#'
#' @section How often the readings are right:
#' For normal effects and a number without a stated SD. A *spread* is the
#' standard deviation between sources.
#'
#' | Later sources | Right number: holds | Off by a quarter of a spread: holds | Off by half a spread: holds | Right number: off | Off by half a spread: off | Off by one spread: off |
#' |---|---|---|---|---|---|---|
#' | 5 | 0 | 0 | 0 | .03 | .10 | .31 |
#' | 10 | .32 | .24 | .10 | .03 | .19 | .68 |
#' | 20 | .62 | .39 | .09 | .02 | .39 | .96 |
#' | 40 | .76 | .35 | .03 | .01 | .72 | over .99 |
#'
#' A number that is off by one spread gets `"holds"` in at most .017 of
#' programs, also with unequal SEs, skewed or heavy-tailed effects or a stated
#' SD. The weak point is strong skew. With a skewness of 2 a right number is
#' called `"off"` in up to .09 of programs with 5 sources, and in up to .05
#' with 20 (`studies/sim22-bayes-beside-t`, rules fixed before the run). The
#' study assumed independent sources and no selective publication.
#'
#' @section Numbers that were copied from an estimate:
#' With `commitment = "earliest"` in [qtp()] the commitment is the first
#' estimate of a relation. Such an estimate does not claim to be the average.
#' It is one of many, and true effects differ between studies. These rows are
#' not tested by default. With `copied = TRUE` they are, as if they were claims
#' about the average. Then `"off"` says that the first estimate is not typical.
#' It says nothing against a theory.
#'
#' @param fit A fit from [qtp()] or [qtp_reviews()].
#' @param copied Test numbers that were copied from an estimate in the data,
#'   too? See below.
#' @param width The scale of the other values, in standard deviations between
#'   sources. The default, \eqn{\sqrt 2/2}, is the one of the R package
#'   BayesFactor for a t test. Fix it before you see the result. Do not use 1
#'   with few sources: it then supported a number that is off by one spread in
#'   up to .06 of programs.
#' @param bf_cut The Bayes factor from which on `reading` calls a result clear.
#' @param level The level of the two intervals.
#' @return A data frame of class `qtp_test` with one row per commitment:
#'   * `relation`, `anchor`, `commitment`, and `commitment_sd`, its SD. For the
#'     number of a theory this is the stated SD. For a review it is the SD that
#'     [qtp_reviews()] scores with. It can differ from the printed SE, and it is
#'     often larger. For a copied number that was not tested it includes tau.
#'   * `sources`, the number of later sources; `mean`, their mean, with its
#'     interval `lo` to `hi`; and `next_lo` to `next_hi`, in which the mean of
#'     one further source of this kind is expected.
#'   * `p`, and `p_holm`, corrected for the number of commitments.
#'   * `bf`, `bf_max` and `bf_zero`, see above; `bf_low` and `bf_high`, the
#'     lowest and the highest `bf` with a `width` of 0.5, \eqn{\sqrt 2/2} or 1.
#'   * `reading`, and `copied`: was the number copied from an estimate?
#' @references Rouder, J. N., Speckman, P. L., Sun, D., Morey, R. D., &
#'   Iverson, G. (2009). Bayesian t tests for accepting and rejecting the null
#'   hypothesis. *Psychonomic Bulletin & Review, 16*(2), 225-237.
#'   \doi{10.3758/PBR.16.2.225}
#'
#'   Morey, R. D., & Rouder, J. N. *BayesFactor: Computation of Bayes factors
#'   for common designs*. R package. \doi{10.32614/CRAN.package.BayesFactor}
#' @seealso [qtp_check()] for the check `commitment_off`; [qtp_hq()] for the
#'   older evidence against zero.
#' @family scoring
#' @examples
#' # A theory says .30. Twelve later studies
#' set.seed(1)
#' d <- data.frame(source_id = paste0("s", 1:12), relation = "A_to_B", year = 2001:2012,
#'                 estimate = rnorm(12, .30, .10), se = .05, delta = .30, delta_se = 0,
#'                 anchor_type = "theory_derived", anchor_year = 2000)
#' qtp_test(qtp(d, commitment = "provided"))
#' @export
qtp_test <- function(fit, copied = FALSE, width = sqrt(2) / 2, bf_cut = 3, level = .95) {
  if (!inherits(fit, c("qtp_fit", "qtp_review_fit"))) stop("Supply a fit from qtp() or qtp_reviews()", call. = FALSE)
  one <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  if (!isTRUE(copied) && !isFALSE(copied)) stop("copied must be TRUE or FALSE", call. = FALSE)
  if (!one(width) || width <= 0) stop("width must be one positive number", call. = FALSE)
  if (!one(bf_cut) || bf_cut <= 1) stop("bf_cut must be one number above 1", call. = FALSE)
  if (!one(level) || level <= 0 || level >= 1) stop("level must be one number between 0 and 1", call. = FALSE)
  keys <- later_sources(fit, level)
  is_copy <- vapply(keys, function(k) isTRUE(k$anchor_tau_share > 0), NA)
  # As a claim about the average, a copied estimate has its own SE and no tau
  if (copied) keys[is_copy] <- lapply(keys[is_copy], function(k) {
    if (is.na(k$delta_se)) return(k)
    k$anchor_tau_share <- 0
    k$u <- k$delta_se
    k
  })
  # The t test is the one of the table `founder` of qtp_check()
  enough <- vapply(keys, function(k) !is.na(k$delta) && sum(!is.na(k$estimate) & !is.na(k$se)) >= 3L, NA)
  tested <- check_founder_table(keys, "PM", level)
  at <- cumsum(enough)
  out <- lapply(seq_along(keys), function(i) {
    k <- keys[[i]]
    use <- !is.na(k$estimate) & !is.na(k$se) & (k$later %||% TRUE)
    y <- as.vector(tapply(k$estimate[use], as.character(k$source[use]), mean))
    n <- length(y)
    row <- data.frame(relation = k$label, anchor = k$anchor, commitment = k$delta,
                      commitment_sd = k$u %||% (if (is.na(k$delta_se)) 0 else k$delta_se), sources = n,
                      mean = if (n) mean(y) else NA_real_, lo = NA_real_, hi = NA_real_, next_lo = NA_real_,
                      next_hi = NA_real_, p = NA_real_, p_holm = NA_real_, bf = NA_real_, bf_max = NA_real_,
                      bf_zero = NA_real_, bf_low = NA_real_, bf_high = NA_real_,
                      reading = "not tested: too few sources", copied = is_copy[i], stringsAsFactors = FALSE)
    if (!enough[i]) return(row)
    f <- tested[at[i], ]
    row$lo <- f$source_lo
    row$hi <- f$source_hi
    if (is.na(f$source_lo)) {
      if (n >= 3L) row$reading <- "not tested: no spread"
      return(row)
    }
    s <- stats::sd(y)
    row[c("next_lo", "next_hi")] <- mean(y) + c(-1, 1) * stats::qt((1 + level) / 2, n - 1) * s * sqrt(1 + 1 / n)
    if (is.na(f$p_off)) {
      row$reading <- if (isTRUE(k$anchor_tau_share > 0)) "not tested: copied" else "not tested: no stated SD"
      return(row)
    }
    row$p <- f$p_off
    row$p_holm <- f$p_holm
    u <- row$commitment_sd
    b <- commitment_bf(mean(y), s, n, k$delta, u, c(width, .5, sqrt(2) / 2, 1))
    row$bf <- exp(b$other[1L])
    row$bf_zero <- exp(b$zero)
    row$bf_low <- exp(min(b$other[-1L]))
    row$bf_high <- exp(max(b$other[-1L]))
    row$bf_max <- exp(commitment_bf(k$delta, s, n, k$delta, u, width)$other)
    against <- row$bf <= 1 / bf_cut
    row$reading <- if (row$p_holm < .05 && against) "off"
      else if (row$bf >= bf_cut && row$p >= .05) "holds"
      else if (row$p_holm < .05 || against || row$bf >= bf_cut) "mixed"
      else "not decided"
    row
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  structure(out, class = c("qtp_test", "data.frame"), review = inherits(fit, "qtp_review_fit"), width = width,
            bf_cut = bf_cut, level = level)
}

#' @rdname qtp_test
#' @param x A result of `qtp_test()`.
#' @param digits Decimal places of the estimates.
#' @param ... Not used.
#' @export
print.qtp_test <- function(x, digits = 2, ...) {
  a <- attributes(x)
  # Without its settings or columns (after a subset) it is an ordinary table
  need <- c("relation", "commitment", "commitment_sd", "sources", "mean", "lo", "hi", "p", "p_holm", "bf", "bf_max",
            "bf_low", "bf_high", "reading", "copied")
  if (is.null(a$bf_cut) || !all(need %in% names(x))) return(NextMethod())
  say <- function(...) cat(strwrap(paste0(...), width = getOption("width"), exdent = 2L), sep = "\n")
  num <- function(v) ifelse(is.na(v), "NA", decimals(v, digits))
  # Three digits, so that 2.98 does not look like the cut-off 3
  factor_ <- function(v) ifelse(v >= 1000, "> 1000", ifelse(v < .001, "< .001",
    sub("^0\\.", ".", sub("[.,]$", "", trimws(formatC(v, digits = 3, format = "fg", flag = "#"))))))
  cut <- format(a$bf_cut)
  say("Do the later estimates average the number that was stated?")
  cat("\n")
  shown <- as.data.frame(unclass(x), stringsAsFactors = FALSE)[!is.na(x$p), , drop = FALSE]
  if (nrow(shown)) {
    out <- data.frame(relation = shown$relation, stated = num(shown$commitment), sd = num(shown$commitment_sd),
                      sources = shown$sources, mean = num(shown$mean),
                      interval = sprintf("[%s, %s]", num(shown$lo), num(shown$hi)), p = chk_pf(shown$p),
                      p_holm = chk_pf(shown$p_holm), bf = factor_(shown$bf), reading = shown$reading)
    names(out)[c(3L, 6L)] <- c(if (isTRUE(a$review)) "scored_sd" else "stated_sd", paste0("ci_", format(100 * a$level)))
    # One number, and not one row of a longer result
    if (nrow(shown) == 1L && shown$p_holm == shown$p) out$p_holm <- NULL
    print(out, row.names = FALSE, right = FALSE)
    cat("\n")
    say("bf: how many times as likely the data are if the number is right as if the mean is some other value. ",
        "From ", cut, " on it supports the number, from 1/", cut, " down it speaks against it.")
    n <- table(factor(shown$reading, c("off", "holds", "mixed", "not decided")))
    if (nrow(shown) > 1L) say("Readings: ", paste(n[n > 0], names(n)[n > 0], collapse = ", "), ".")
    weak <- shown$bf_max < a$bf_cut
    if (any(weak)) say(if (nrow(shown) > 1L) paste0("For ", sum(weak), " of them even") else "Even",
                       " a perfect hit would have stayed below ", cut, " (bf_max): too few sources, or a wide stated SD.")
    passes <- function(v) (v >= a$bf_cut) - (v <= 1 / a$bf_cut)
    sway <- passes(shown$bf_low) != passes(shown$bf_high)
    if (any(sway)) say(if (nrow(shown) > 1L) paste0("For ", paste(shown$relation[sway], collapse = ", "), " the") else "The",
                       " answer of bf depends on how far off the other values may be. Report the range from bf_low to bf_high, too.")
    if (any(shown$copied)) say(if (all(shown$copied)) "These numbers were" else
      paste0("The numbers of ", paste(shown$relation[shown$copied], collapse = ", "), " were"),
      " copied from an estimate and tested as claims about the average. \"off\" says that such an estimate is not typical. ",
      "It says nothing against a theory.")
  }
  rest <- x$reading[is.na(x$p)]
  if (length(rest)) {
    n <- table(sub("^not tested: ", "", rest))
    say("Not tested: ", paste0(n, " (", names(n), ")", collapse = ", "), ".")
    if (any(rest == "not tested: copied"))
      say("A number copied from an estimate does not claim to be the average. To test it as if it did, use copied = TRUE.")
  }
  invisible(x)
}
