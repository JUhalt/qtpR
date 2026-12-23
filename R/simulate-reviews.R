#' Simulate primary samples and the reviews that pooled them
#'
#' Generates a study-level program of one relation in the two sheet layouts
#' read by [qtp_reviews()]: the samples published over `years`, and dated
#' random-effects reviews of them. Use it to see what [qtp_progress()]
#' reports when the effect is stable, drifts, differs between methods, or
#' when papers report several samples. Uses the current random-number state,
#' so call [set.seed()] first for reproducible data.
#'
#' **Samples.** Each year has `papers_per_year` papers, and each paper
#' reports `per_paper` samples. The true effect of sample `i` in paper `p` is
#' `mu + drift * (year_p - years[1]) + method_effect * new_p + a_p + b_i`,
#' where `new_p` is 1 if the paper uses the new method, the paper effect
#' `a_p ~ N(0, paper_cor * tau^2)` is shared by the samples of the paper and
#' the sample effect is `b_i ~ N(0, (1 - paper_cor) * tau^2)`. True effects
#' therefore vary with SD `tau` around their mean, and the true effects of
#' two samples from one paper correlate `paper_cor`. Each sample's SE is
#' drawn uniformly between `se[1]` and `se[2]`, and its estimate is normal
#' around its true effect with that SE. A paper uses the "new" method with
#' a probability that rises linearly from 0 in the first year to
#' `method_share` in the last year; all its samples share its method.
#'
#' **Reviews.** Review `R<year>` is published in each of `review_years`, with
#' cutoff year `review_year - lag`. It includes each paper published up to
#' its cutoff year, with all its samples, with probability `inclusion`, and
#' pools them with a DerSimonian-Laird random-effects model: weights
#' `w_i = 1 / (s_i^2 + tau_hat^2)`, estimate `sum(w_i * y_i) / sum(w_i)`, SE
#' `1 / sqrt(sum(w_i))`. With `exclusion = "outlier"`, a review of at least
#' 4 samples then drops every sample whose
#' `|z| = |y_i - estimate| / sqrt(s_i^2 + tau_hat^2)` about this preliminary
#' pool exceeds 1.96, and pools the rest again, so its stated SE ignores the
#' selection. A review left with no sample is dropped, with a warning.
#'
#' @section Idealized sheets:
#' The sheets are idealized. Every review lists in `pooled_in` all the
#' samples it pooled and no others, reports `tau` and `k`, has
#' `model = "random"`, and publishes exactly the DerSimonian-Laird pool of
#' its listed members. The function never writes a blank `tau` (which makes
#' [qtp_reviews()] back-solve it), a fixed-effect or `"other"` model, a
#' bare-bones mean entered as random-effects, a blank `k`, a missing or
#' wrong member, or a published value that differs from its members. For
#' that reason the analysis component of [qtp_decompose()] is near 0 on these
#' sheets; on real sheets it need not be. Error rates found on these sheets
#' (for example in `tools/review-simulation.R` of the source repository,
#' which is not installed with the package) hold for sheets like them.
#'
#' Test SIM-028 of `studies/sim3-defaults/` (run on 2026-12-19) perturbed the
#' sheets in 84 ways ("paths": a published-value error of 0, .5 or 1 SE; a
#' blank `tau`; fixed-effect, bare-bones or `"other"` entries; members
#' removed from or added to `pooled_in`; a blank `k`) and asked, under a
#' stable effect, whether the stable-effect test and the change test of
#' [qtp_progress()] keep their rejection rate at .05 between .025 and .075
#' (the band; successive review pairs; 400 to 6,600 programs per path). Paths 1 to 76
#' used design point A: \eqn{\tau} = .10, one sample per paper. Paths 77 to
#' 84 used design point B: \eqn{\tau} = .30, three samples per paper whose
#' true effects correlate .5. Both had 93 samples and three reviews seven
#' years apart. On the generator's own sheets both rates were in the band
#' (.049 and .050; 6,600 programs). These rates were measured before version
#' 1.0.0, when the tests took the estimated tau as known; with 93 samples the
#' difference is small. Of the 84 paths:
#'
#' * **21 were shown fit for use** at their design point (both rates inside
#'   the band by more than 3 standard errors at the band's edges): at A
#'   without a published-value error, the generator's sheets with `tau`
#'   reported, blank in about half the reviews or in all (paths 1, 6, 11;
#'   with every member listed, a blank `tau` gives the same computation as
#'   path 1, so paths 6 and 11 do not test the back-solve of `tau`),
#'   10% or 25% of members added (4, 5, 9, 10, 14, 15, 19, 20), fixed-effect
#'   reviews (16) or about half of them (61), and a DerSimonian-Laird or a
#'   Hartung-Knapp result entered as `"other"` (62, 73); at A with an error
#'   of .5 SE, 25% of members removed (23, 28, 33) and fixed-effect reviews
#'   with 10% removed (37); at B, the generator's sheets (77) and
#'   fixed-effect reviews (81).
#' * **44 are limits.** The two main ones: a published value off by .5 or
#'   1 SE makes the change test reject too often. With every member listed, the
#'   change test rejected in .126 (Monte Carlo SE .007) and .292 (.010) of pairs,
#'   and every path with a 1 SE error but one (path 58) is a limit
#'   (change-test rates .106 to .316). With 25% of members removed at random from `pooled_in`
#'   (published up to the cutoff year, kept in the samples sheet) and no
#'   published-value error, the change test rejects too rarely: .009 to .015
#'   at A, .002 to .004 with 75% or all members removed, and .014 and .018
#'   with 75% removed at B. Two more limits are liberal: a fixed-effect
#'   review with no members and a blank `k` (stable-effect test .104) and a
#'   Hartung-Knapp result entered as `"other"` at B (.139 and .161).
#' * **19 are not shown fit for use**: a rate within 3 standard errors of an
#'   edge after 6,000 programs. They include every path with 10% of members
#'   removed and no published-value error, and every bare-bones mean entered
#'   as random-effects (closest to .075: .073 and .074 at A with every
#'   member listed, .075 at B).
#'
#' The rates, Monte Carlo SEs and records of every path are in
#' `studies/sim3-defaults/report/sections/SIM-028.md` in the source
#' repository. Not covered: other design points (the bundled sheets have 3
#' to 237 members and up to 8 reviews); published values off by more than
#' 1 SE (the bundled sheets show 4 to 6) or with a bias; corrected or
#' metric-discrepant reviews; members published after the cutoff year and
#' missing from `pooled_in`, which make the tests liberal (limitation 4 of
#' [qtp_progress()]); members missing because of their effects;
#' `commitment = "recomputed"` on incomplete member lists; and settings
#' other than the package defaults (the run used 1,000 null draws).
#'
#' @param years Increasing whole-number publication years.
#' @param papers_per_year Number of papers published each year.
#' @param per_paper Number of samples each paper reports.
#' @param review_years Distinct whole-number publication years of the
#'   reviews, one review each.
#' @param lag Years between a review's cutoff year (the last year searched)
#'   and its publication year.
#' @param mu Mean true effect in the first year, for papers using the old
#'   method.
#' @param drift Change in the mean true effect per year.
#' @param tau Between-sample SD of true effects (including the paper
#'   component).
#' @param paper_cor Correlation, between 0 and 1, of the true effects of two
#'   samples from the same paper: the paper component's share of
#'   \eqn{\tau^2}. It matters only when `per_paper > 1`.
#' @param se Lowest and highest sampling SE; each sample's SE is drawn
#'   uniformly between them. One value gives every sample that SE.
#' @param inclusion Probability that a review includes a paper published up
#'   to its cutoff year.
#' @param method_effect Shift of the true effect in papers using the "new"
#'   method.
#' @param method_share Share of papers using the "new" method in the last
#'   year (it is 0 in the first year).
#' @param exclusion `"random"` (default): reviews pool every paper they
#'   include. `"outlier"`: reviews then drop samples with \eqn{|z| > 1.96}
#'   about their preliminary pool, as described in Details.
#' @return A list with two data frames, ready for
#'   `qtp_reviews(sim$samples, sim$reviews)`:
#'   * `samples`, one row per sample: `sample_id` (`s1`, `s2`, ...),
#'     `paper_id` (`P1`, `P2`, ...), `relation` (`"simulated"`), `year`,
#'     `estimate`, `se`, `method` (`"old"` or `"new"`), `truth` (the mean
#'     true effect for the sample's year and method, without the paper and
#'     sample components) and `pooled_in` (`;`-separated IDs of the reviews
#'     that pooled the sample, `NA` if none);
#'   * `reviews`, one row per review: `review_id` (`R2008`, ...),
#'     `relation`, `year`, `cutoff_year`, `estimate`, `se`, `tau`, `k` (the
#'     number of samples pooled) and `model` (`"random"`).
#' @references DerSimonian, R., & Laird, N. (1986). Meta-analysis in
#'   clinical trials. *Controlled Clinical Trials, 7*(3), 177-188.
#'   \doi{10.1016/0197-2456(86)90046-2}
#'
#'   Konstantopoulos, S. (2011). Fixed effects and variance components
#'   estimation in three-level meta-analysis. *Research Synthesis Methods,
#'   2*(1), 61-76. \doi{10.1002/jrsm.35}
#' @family checkpoints
#' @examples
#' set.seed(1)
#' sim <- qtp_simulate_reviews(drift = -.01)
#' sim$reviews
#' head(sim$samples)
#' # Three samples per paper whose true effects correlate .5
#' clustered <- qtp_simulate_reviews(papers_per_year = 1, per_paper = 3, paper_cor = .5)
#' head(clustered$samples[c("sample_id", "paper_id", "year", "estimate", "pooled_in")])
#' @export
qtp_simulate_reviews <- function(years = 2000:2030, papers_per_year = 3, per_paper = 1,
                                 review_years = c(2008, 2015, 2022), lag = 1, mu = .3,
                                 drift = 0, tau = .1, paper_cor = 0, se = c(.05, .15),
                                 inclusion = .8, method_effect = 0, method_share = .9,
                                 exclusion = c("random", "outlier")) {
  exclusion <- match.arg(exclusion)
  if (!is.numeric(years) || length(years) < 2L || any(!is.finite(years)) ||
      any(years != trunc(years)) || is.unsorted(years, strictly = TRUE))
    stop("years must be increasing whole-number years (at least two)", call. = FALSE)
  papers_per_year <- sim_scalar(papers_per_year, "papers_per_year",
                                "one whole number of at least 1", lower = 1, whole = TRUE)
  per_paper <- sim_scalar(per_paper, "per_paper", "one whole number of at least 1",
                          lower = 1, whole = TRUE)
  lag <- sim_scalar(lag, "lag", "one whole number of years, 0 or more", lower = 0, whole = TRUE)
  mu <- sim_scalar(mu, "mu", "one finite number")
  drift <- sim_scalar(drift, "drift", "one finite number")
  tau <- sim_scalar(tau, "tau", "one nonnegative number", lower = 0)
  paper_cor <- sim_scalar(paper_cor, "paper_cor", "one number between 0 and 1", 0, 1)
  inclusion <- sim_scalar(inclusion, "inclusion", "one probability above 0 and at most 1", 0, 1)
  if (inclusion == 0)
    stop("inclusion must be one probability above 0 and at most 1", call. = FALSE)
  method_effect <- sim_scalar(method_effect, "method_effect", "one finite number")
  method_share <- sim_scalar(method_share, "method_share", "one probability between 0 and 1", 0, 1)
  if (!is.numeric(se) || !length(se) %in% 1:2 || any(!is.finite(se)) || any(se <= 0) ||
      is.unsorted(se))
    stop("se must give the lowest and highest sampling SE, both positive (for example ",
         "c(.05, .15)), or one positive SE for every sample", call. = FALSE)
  se <- rep_len(as.numeric(se), 2L)
  if (!is.numeric(review_years) || !length(review_years) || any(!is.finite(review_years)) ||
      any(review_years != trunc(review_years)) || anyDuplicated(review_years))
    stop("review_years must be distinct whole-number years", call. = FALSE)
  review_ids <- paste0("R", review_years)
  cutoffs <- review_years - lag
  early <- cutoffs < years[1L]
  if (any(early))
    stop("No paper is published by the cutoff year (review year - lag) of review(s) ",
         paste0(review_ids[early], " (cutoff ", cutoffs[early], ")", collapse = ", "),
         "; the first of years is ", years[1L], call. = FALSE)

  # Papers. The order of the random draws matches the prototype of the
  # specification, so a seed reproduces its simulation study.
  paper_year <- rep(as.numeric(years), each = papers_per_year)
  n_papers <- length(paper_year)
  paper_ids <- paste0("P", seq_len(n_papers))
  share <- method_share * (paper_year - years[1L]) / (years[length(years)] - years[1L])
  paper_method <- ifelse(stats::runif(n_papers) < share, "new", "old")
  paper_effect <- stats::rnorm(n_papers, 0, sqrt(paper_cor) * tau)

  # Samples
  year <- rep(paper_year, each = per_paper)
  paper <- rep(paper_ids, each = per_paper)
  method <- rep(paper_method, each = per_paper)
  n <- length(year)
  s <- stats::runif(n, se[1L], se[2L])
  truth <- mu + drift * (year - years[1L]) + method_effect * (method == "new")
  theta <- truth + rep(paper_effect, each = per_paper) +
    stats::rnorm(n, 0, sqrt(1 - paper_cor) * tau)
  y <- stats::rnorm(n, theta, s)

  # Reviews
  pooled <- vector("list", n)
  pools <- matrix(NA_real_, length(review_years), 3L,
                  dimnames = list(NULL, c("estimate", "se", "tau")))
  k <- integer(length(review_years))
  outliers_only <- logical(length(review_years))
  for (r in seq_along(review_years)) {
    available <- which(paper_year <= cutoffs[r])
    included <- paper_ids[available[stats::runif(length(available)) < inclusion]]
    members <- which(paper %in% included)
    if (!length(members)) next
    fit <- sim_pool(y[members], s[members])
    if (exclusion == "outlier" && length(members) >= 4L) {
      z <- (y[members] - fit[["estimate"]]) / sqrt(s[members]^2 + fit[["tau"]]^2)
      members <- members[abs(z) <= 1.96]
      outliers_only[r] <- !length(members)
      if (outliers_only[r]) next
      fit <- sim_pool(y[members], s[members])
    }
    for (j in members) pooled[[j]] <- c(pooled[[j]], review_ids[r])
    pools[r, ] <- fit
    k[r] <- length(members)
  }
  kept <- k > 0L
  if (!all(kept)) {
    none_included <- review_ids[!kept & !outliers_only]
    text <- c(if (length(none_included))
      paste0(paste(none_included, collapse = ", "), " pooled no sample (inclusion = ", inclusion, ")"),
      if (any(outliers_only))
        paste0(paste(review_ids[outliers_only], collapse = ", "), " pooled no sample (all the ",
               "samples included were dropped as outliers)"))
    warning("Review(s) ", paste(text, collapse = " and "), ", so they are left out of reviews",
            call. = FALSE)
  }

  samples <- data.frame(sample_id = paste0("s", seq_len(n)), paper_id = paper,
                        relation = "simulated", year = year, estimate = y, se = s,
                        method = method, truth = truth,
                        pooled_in = vapply(pooled, function(ids) {
                          if (length(ids)) paste(ids, collapse = ";") else NA_character_
                        }, character(1)),
                        stringsAsFactors = FALSE)
  # unname(): one kept review would otherwise take its row name from the
  # column name of pools[kept, "estimate"].
  reviews <- data.frame(review_id = review_ids[kept], relation = rep("simulated", sum(kept)),
                        year = as.numeric(review_years[kept]), cutoff_year = unname(cutoffs[kept]),
                        estimate = unname(pools[kept, "estimate"]), se = unname(pools[kept, "se"]),
                        tau = unname(pools[kept, "tau"]), k = k[kept],
                        model = rep("random", sum(kept)), stringsAsFactors = FALSE)
  list(samples = samples, reviews = reviews)
}

# One validated finite number, optionally whole and within [lower, upper].
sim_scalar <- function(x, name, what, lower = -Inf, upper = Inf, whole = FALSE) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < lower || x > upper ||
      (whole && x != trunc(x)))
    stop(name, " must be ", what, call. = FALSE)
  as.numeric(x)
}

# DerSimonian-Laird random-effects pool of estimates y with sampling SEs s.
sim_pool <- function(y, s) {
  tau2 <- if (length(y) >= 2L) unname(qtp_tau(y, s))^2 else 0
  w <- 1 / (s^2 + tau2)
  c(estimate = sum(w * y) / sum(w), se = sqrt(1 / sum(w)), tau = sqrt(tau2))
}
