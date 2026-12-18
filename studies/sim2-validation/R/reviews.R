# Reviews arm (PROTOCOL-AMENDMENT.md, section 4.6; run as the supplementary analysis of
# SUPPLEMENT-REVIEWS-ARM.md). It runs only when rv2b or rv2c is named in --study with
# --reviews yes, and the installed qtpR exports both qtp_reviews() and qtp_progress(). It rescores the first programs
# of each 2b cell (rv2b) and replicates of each 2c cell (rv2c) with qtp_reviews() and
# qtp_progress() and stores the tests' tables (not the per-sample gains).
#
# Invariants checked on every rv2b program (rv_* columns of the cell's `agreement` table; the
# pre-dispatch check in run.R and report.R require them; tolerance 1e-9):
#  1. Fallback agreement on shared rows (samples scored by both qtp_reviews(), against the
#     review in force when the sample was published, and the study-level fallback qtp()):
#     the reference (ref_delta, ref_delta_se, ref_crps, ref_log_score) and tau. The extension
#     gives every sample its own paper and uses paper_cor = 0, so qtp_reviews()' cumulative
#     reference (earlier samples of other papers) is the same pool as qtp()'s (earlier
#     samples), with the same tau: the two must agree exactly here, although they differ
#     by design when papers have several samples or paper_cor > 0.
#  2. Brute force: qtp_reviews()' cumulative reference recomputed from its own samples table
#     by a direct loop (rv_bf_maxdiff), including the normal CRPS and log score of the
#     reference on every row with ref_status "ok".
#  3. Theory rows: crps, log_score and z equal the fallback's.
#  4. Statuses: every sample the fallback scores is scored by qtp_reviews()
#     (rv_fallback_only = 0), and the samples only qtp_reviews() scores are exactly the
#     in-force samples dated L_c < t <= T_c of their review that it did not pool: none
#     outside that window (rv_status_bad = 0), none missing (rv_status_missing = 0) and none
#     extra (rv_status_extra = 0). Shared rows have the same anchor year
#     (rv_anchor_mismatch = 0).
# On benchmark rows the commitment SD differs by design (published-SE variance versus
# stated SE); that difference is reported (rv_benchmark_sd_meandiff), not tested.
#
# rv2c: two theory values per relation (old, new; SE 0) scored on the same samples. The
# conditional gain test (crps_gain_p, log_gain_p) is the test of equal expected loss for
# fixed values: lateral revisions are its null, improving ones its alternative. The
# stable-effect test (p_stable_*) is not a test of that null for SE-0 theory values: its
# null distribution is a point mass at 0 (both values equal the stable effect), so the
# package returns NA for it. It is recorded (and checked to be NA), not used.

reviews_available <- function() {
  ns <- asNamespace("qtpR")
  all(vapply(c("qtp_reviews", "qtp_progress"), exists, TRUE, envir = ns, inherits = FALSE))
}

# Review ID of every commitment version (benchmarks: their checkpoint; accommodations and
# theory versions: their own review row).
version_review_ids <- function(v) {
  ifelse(v$anchor_type == "theory_derived", sprintf("TH_%s_v%d", v$relation, v$version),
         ifelse(grepl(";", v$anchor_id, fixed = TRUE), sprintf("ACC_%s_v%d", v$relation, v$version), v$anchor_id))
}

as_review_sheets <- function(p) {
  m <- p$meta; s <- p$samples; v <- p$versions
  v$review_id <- version_review_ids(v)
  acc <- v[startsWith(v$review_id, "ACC_"), ]
  # accommodation members: the samples of the relation published in the periods it pooled
  # (as in the generator, which pools them with dl_pool(); k and tau are recomputed from them)
  pooled <- strsplit(s$pooled_in, ";", fixed = TRUE)
  acc_k <- integer(nrow(acc)); acc_tau <- numeric(nrow(acc))
  for (i in seq_len(nrow(acc))) {
    srcs <- strsplit(acc$anchor_id[i], ";", fixed = TRUE)[[1]]
    per <- max(as.integer(sub("^MA(\\d+)_.*$", "\\1", srcs)))
    hit <- which(s$relation == acc$relation[i] & s$period <= per)
    for (h in hit) pooled[[h]] <- c(pooled[[h]], acc$review_id[i])
    e <- dl_pool(s$estimate[hit], s$se[hit])
    if (abs(e[["est"]] - acc$delta[i]) > 1e-9 || abs(e[["se"]] - acc$delta_se[i]) > 1e-9)
      stop("accommodation ", acc$review_id[i], " is not the DL pool of the samples of periods <= ", per)
    acc_k[i] <- length(hit); acc_tau[i] <- e[["tau"]]
  }
  samples <- data.frame(relation = s$relation, sample_id = s$sample_id, paper_id = s$sample_id,
                        year = s$year, estimate = s$estimate, se = s$se,
                        pooled_in = vapply(pooled, paste, "", collapse = ";"),
                        stringsAsFactors = FALSE)
  # every checkpoint's members are exactly the samples that list it
  listed <- split(rep(s$sample_id, lengths(pooled)), paste(rep(s$relation, lengths(pooled)), unlist(pooled)))
  for (i in seq_len(nrow(m)))
    if (!setequal(listed[[paste(m$relation[i], m$source_id[i])]], strsplit(m$members[i], ";", fixed = TRUE)[[1]]))
      stop("pooled_in disagrees with the members of ", m$source_id[i], " (", m$relation[i], ")")
  ck <- data.frame(review_id = m$source_id, relation = m$relation, year = m$year, cutoff_year = m$year - 1L,
                   estimate = m$estimate, se = m$se, tau = m$tau_hat, k = m$k, model = "random",
                   kind = "review", stringsAsFactors = FALSE)
  ac <- if (nrow(acc)) data.frame(review_id = acc$review_id, relation = acc$relation, year = acc$anchor_year,
                                  cutoff_year = acc$anchor_year - 1L, estimate = acc$delta, se = acc$delta_se,
                                  tau = acc_tau, k = acc_k, model = "random", kind = "review",
                                  stringsAsFactors = FALSE)
  th <- v[v$anchor_type == "theory_derived", ]
  tr <- if (nrow(th)) data.frame(review_id = th$review_id, relation = th$relation, year = th$anchor_year,
                                 cutoff_year = th$anchor_year, estimate = th$delta, se = th$delta_se,
                                 tau = NA_real_, k = NA_integer_, model = NA_character_, kind = "theory",
                                 stringsAsFactors = FALSE)
  list(samples = samples, reviews = rbind(ck, ac, tr))
}

# The tables of a qtp_progress() result that the report uses (the per-sample `gains` table
# is dropped to keep cell files small).
compact_progress <- function(pr) {
  if (inherits(pr, "qtp_progress_error")) return(pr)
  structure(pr[c("pairs", "reviews", "relations", "settings")], class = "qtp_progress_compact")
}

progress_or_error <- function(expr)
  tryCatch(expr, error = function(e) structure(conditionMessage(e), class = "qtp_progress_error"))

# Normal predictive scores, written out independently of qtpR.
normal_scores <- function(y, mean, sd) {
  z <- (y - mean) / sd
  list(crps = sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)),
       log_score = stats::dnorm(y, mean, sd, log = TRUE), z = z)
}

# Brute-force cumulative reference of every sample of a qtp_reviews() fit: the usable samples
# of the same relation from strictly earlier years and other papers, weighted with the
# target's tau; variance about the mean effect with paper_cor (fit$paper_cor_used).
brute_force_reference <- function(fit) {
  s <- fit$samples
  m <- sd <- rep(NA_real_, nrow(s))
  for (j in seq_len(nrow(s))) {
    P <- which(s$usable & s$relation == s$relation[j] & s$year < s$year[j] & s$paper_id != s$paper_id[j])
    if (!length(P) || is.na(s$tau[j])) next
    t2 <- s$tau[j]^2
    w <- 1 / (s$se[P]^2 + t2)
    W <- sum(w)
    pc <- fit$paper_cor_used[[s$relation[j]]]
    ps <- tapply(w, s$paper_id[P], sum)
    m[j] <- sum(w * s$estimate[P]) / W
    sd[j] <- sqrt((sum(w^2 * (s$se[P]^2 + t2)) + pc * t2 * (sum(ps^2) - sum(w^2))) / W^2)
  }
  data.frame(relation = s$relation, sample_id = s$sample_id, bf_delta = m, bf_sd = sd)
}

# Rescore one program; `fallback` are the package-path study rows of the same program.
score_reviews <- function(p, fallback, draws = 500L, seed = 1L) {
  sh <- as_review_sheets(p)
  fit <- qtpR::qtp_reviews(sh$samples, sh$reviews, holdout = "after_cutoff", tau = "relation",
                           reference = "cumulative", paper_cor = 0)
  all_rows <- fit$rows
  s <- p$samples
  inforce <- version_review_ids(p$versions)[match(paste(s$relation, s$version),
                                                  paste(p$versions$relation, p$versions$version))]
  key_s <- paste(s$relation, s$sample_id, inforce)
  rows <- all_rows[all_rows$included %in% TRUE & paste(all_rows$relation, all_rows$sample_id, all_rows$review_id) %in% key_s, ]
  fb <- fallback[fallback$included %in% TRUE, ]
  k1 <- paste(rows$relation, rows$sample_id); k2 <- paste(fb$relation, fb$source_id)
  both <- intersect(k1, k2)
  a <- rows[match(both, k1), ]; b <- fb[match(both, k2), ]
  mx <- function(x, y) { d <- abs(x - y); if (any(!is.na(d))) max(d, na.rm = TRUE) else 0 }
  na_diff <- function(x, y) sum(is.na(x) != is.na(y))
  # 1. fallback agreement on shared rows
  ref_cols <- c("ref_delta", "ref_delta_se", "ref_crps", "ref_log_score")
  ref_md <- max(vapply(ref_cols, function(v) mx(a[[v]], b[[v]]), 1), mx(a$tau, b$tau))
  ref_na <- sum(vapply(ref_cols, function(v) na_diff(a[[v]], b[[v]]), 1))
  # 2. brute-force reference (every sample, and every row with a comparable reference)
  bf <- brute_force_reference(fit)
  bf_md <- max(mx(fit$samples$cum_delta, bf$bf_delta), mx(fit$samples$cum_sd, bf$bf_sd))
  bf_na <- na_diff(fit$samples$cum_delta, bf$bf_delta)
  ok <- all_rows$ref_status %in% "ok"
  j <- match(paste(all_rows$relation, all_rows$sample_id)[ok], paste(bf$relation, bf$sample_id))
  sc <- normal_scores(all_rows$estimate[ok], bf$bf_delta[j],
                      sqrt(all_rows$se[ok]^2 + bf$bf_sd[j]^2 + all_rows$tau[ok]^2))
  bf_md <- max(bf_md, mx(all_rows$ref_delta[ok], bf$bf_delta[j]), mx(all_rows$ref_delta_se[ok], bf$bf_sd[j]),
               mx(all_rows$ref_crps[ok], sc$crps), mx(all_rows$ref_log_score[ok], sc$log_score))
  bf_na <- bf_na + sum(is.na(all_rows$ref_crps[ok]) != is.na(sc$crps))
  # 3. theory rows
  th <- a$kind == "theory"
  # 4. statuses: reviews-only rows must be dated cutoff_year < year <= review year, and they
  #    must be exactly the in-force samples in that window that their review did not pool
  #    (none missing, none extra)
  only_rv <- rows[!k1 %in% k2, ]
  rvs <- sh$reviews
  ri <- match(paste(s$relation, inforce), paste(rvs$relation, rvs$review_id))
  pooled_by_inforce <- mapply(function(pl, id) id %in% strsplit(pl, ";", fixed = TRUE)[[1]],
                              sh$samples$pooled_in, inforce, USE.NAMES = FALSE)
  in_window <- !is.na(ri) & s$year > rvs$cutoff_year[ri] & s$year <= rvs$year[ri] & !pooled_by_inforce
  want_only <- paste(s$relation, s$sample_id)[in_window]
  got_only <- paste(only_rv$relation, only_rv$sample_id)
  agree <- c(rv_rows = nrow(rows), rv_fallback_rows = nrow(fb), rv_both = length(both),
             rv_fallback_only = sum(!k2 %in% k1), rv_reviews_only = nrow(only_rv),
             rv_status_bad = sum(!(only_rv$year > only_rv$cutoff_year & only_rv$year <= only_rv$review_year)),
             rv_status_missing = length(setdiff(want_only, got_only)),
             rv_status_extra = length(setdiff(got_only, want_only)),
             rv_anchor_mismatch = sum(a$anchor_year != b$anchor_year),
             rv_ref_maxdiff = ref_md, rv_ref_na_mismatch = ref_na,
             rv_bf_rows = sum(ok), rv_bf_maxdiff = bf_md, rv_bf_na_mismatch = bf_na,
             rv_theory_rows = sum(th),
             rv_theory_maxdiff = max(mx(a$crps[th], b$crps[th]), mx(a$log_score[th], b$log_score[th]), mx(a$z[th], b$z[th])),
             rv_benchmark_sd_meandiff = if (any(!th)) mean(a$commitment_sd[!th] - b$commitment_sd[!th]) else NA_real_,
             rv_crps_mean = mean_na(rows$crps), rv_skill_mean = mean_na(rows$skill_crps),
             rv_z2_mean = mean_na(rows$z^2))
  prog <- progress_or_error(qtpR::qtp_progress(fit, pairs = "successive", draws = draws, seed = seed))
  list(agreement = agree, progress = compact_progress(prog))
}

# The invariants of score_reviews() that must hold (names of the failed ones; empty if none).
reviews_failures <- function(ag, tol = 1e-9) {
  ag <- as.list(ag)
  bad <- c(fallback_reference = ag$rv_ref_maxdiff > tol || ag$rv_ref_na_mismatch > 0,
           brute_force_reference = ag$rv_bf_maxdiff > tol || ag$rv_bf_na_mismatch > 0,
           theory_rows = ag$rv_theory_maxdiff > tol,
           statuses = ag$rv_fallback_only > 0 || ag$rv_status_bad > 0 || ag$rv_anchor_mismatch > 0 ||
             ag$rv_status_missing > 0 || ag$rv_status_extra > 0)
  names(bad)[bad %in% TRUE | is.na(bad)]
}

# Study 2c through qtp_progress(): two theory rows per relation (old fixed 1988, new 1989),
# samples dated after both. Also returns the conditional gain test recomputed directly
# (closed-form CRPS and log score, SE clustered by sample = paper, t on G - 1 df) and its
# largest difference from qtp_progress() (`check`).
score_revision_reviews <- function(x, draws = 500L, seed = 1L) {
  s <- x$samples
  rel <- unique(s$relation)
  samples <- data.frame(relation = s$relation, sample_id = s$sample_id, paper_id = s$sample_id,
                        year = 1990L + as.integer(sub(".*_s", "", s$sample_id)) %/% 10L,
                        estimate = s$estimate, se = s$se, pooled_in = "", stringsAsFactors = FALSE)
  old <- s$old[match(rel, s$relation)]; new <- s$new[match(rel, s$relation)]
  reviews <- data.frame(review_id = rep(c("old", "new"), each = length(rel)), relation = rep(rel, 2),
                        year = rep(c(1988L, 1989L), each = length(rel)), cutoff_year = rep(c(1988L, 1989L), each = length(rel)),
                        estimate = c(old, new), se = 0, tau = NA_real_, k = NA_integer_, model = NA_character_,
                        kind = "theory", stringsAsFactors = FALSE)
  fit <- NULL
  pr <- progress_or_error({
    fit <- qtpR::qtp_reviews(samples, reviews, membership = FALSE, holdout = "after_cutoff", tau = "relation",
                             reference = "cumulative", paper_cor = 0)
    qtpR::qtp_progress(fit, pairs = "successive", draws = draws, seed = seed)
  })
  if (inherits(pr, "qtp_progress_error")) return(pr)
  # direct recomputation of the conditional test
  tau <- fit$samples$tau[match(s$sample_id, fit$samples$sample_id)]
  sd <- sqrt(s$se^2 + tau^2)
  g_crps <- normal_scores(s$estimate, s$old, sd)$crps - normal_scores(s$estimate, s$new, sd)$crps
  g_log <- normal_scores(s$estimate, s$new, sd)$log_score - normal_scores(s$estimate, s$old, sd)$log_score
  direct <- do.call(rbind, lapply(rel, function(r) {
    i <- s$relation == r
    t1 <- function(g) { n <- length(g); se <- sqrt(n / (n - 1) * sum((g - mean(g))^2)) / n
      c(mean(g), se, 2 * stats::pt(-abs(mean(g) / se), n - 1)) }
    v <- c(t1(g_crps[i]), t1(g_log[i]))
    data.frame(relation = r, crps_gain = v[1], crps_gain_se = v[2], crps_gain_p = v[3],
               log_gain = v[4], log_gain_se = v[5], log_gain_p = v[6])
  }))
  q <- pr$pairs[pr$pairs$block == "theory", ]
  q <- q[match(direct$relation, q$relation), ]
  cols <- c("crps_gain", "crps_gain_se", "crps_gain_p", "log_gain", "log_gain_se", "log_gain_p")
  check <- if (nrow(q) == length(rel) && !anyNA(q$relation))
    max(vapply(cols, function(v) max(abs(q[[v]] - direct[[v]])), 1)) else Inf
  out <- compact_progress(pr)
  out$check <- check
  out
}
