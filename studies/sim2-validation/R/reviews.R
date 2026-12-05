# Optional reviews arm (PROTOCOL-AMENDMENT.md, section 4.6). It runs only when the installed
# qtpR exports both qtp_reviews() and qtp_progress() (the study-level checkpoint mode) and
# --reviews is not "no". It rescores the first programs of each 2b cell (and replicates of
# each 2c cell) with qtp_reviews() and stores qtp_progress() output for the later paper.
#
# Exact agreement with the study-level fallback (qtp() on sample rows, holdout "later") is
# required only on rows that both include, for the reference columns (ref_crps,
# ref_log_score) and for crps, log_score and z of theory rows. qtp_reviews' "after_cutoff"
# also scores samples dated L_c < t <= T_c, which the fallback (t > anchor_year = T_c) does
# not, so rows only one of them includes are counted, not compared. On benchmark rows the
# commitment SD differs by design (published-SE variance versus stated SE); that difference
# is reported, not tested.
#
# Not testable before qtp_progress() exists: written against the qtp_reviews() documentation
# of 2026-12-04 (branch fix/usable-valid-core, working tree). run.R runs it once before
# dispatch and aborts if it errors or disagrees, so a failure costs seconds, not hours.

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
  pooled <- split(strsplit(s$pooled_in, ";", fixed = TRUE), seq_len(nrow(s)))
  for (i in seq_len(nrow(acc))) {
    srcs <- strsplit(acc$anchor_id[i], ";", fixed = TRUE)[[1]]
    per <- max(as.integer(sub("^MA(\\d+)_.*$", "\\1", srcs)))
    hit <- which(s$relation == acc$relation[i] & s$period <= per)
    for (h in hit) pooled[[h]] <- c(pooled[[h]][[1]], acc$review_id[i])
  }
  samples <- data.frame(relation = s$relation, sample_id = s$sample_id, paper_id = s$sample_id,
                        year = s$year, estimate = s$estimate, se = s$se,
                        pooled_in = vapply(pooled, function(x) paste(unlist(x), collapse = ";"), ""),
                        stringsAsFactors = FALSE)
  ck <- data.frame(review_id = m$source_id, relation = m$relation, year = m$year, cutoff_year = m$year - 1L,
                   estimate = m$estimate, se = m$se, tau = m$tau_hat, k = m$k, model = "random",
                   kind = "review", stringsAsFactors = FALSE)
  ac <- if (nrow(acc)) data.frame(review_id = acc$review_id, relation = acc$relation, year = acc$anchor_year,
                                  cutoff_year = acc$anchor_year - 1L, estimate = acc$delta, se = acc$delta_se,
                                  tau = NA_real_, k = NA_integer_, model = "random", kind = "review",
                                  stringsAsFactors = FALSE)
  th <- v[v$anchor_type == "theory_derived", ]
  tr <- if (nrow(th)) data.frame(review_id = th$review_id, relation = th$relation, year = th$anchor_year,
                                 cutoff_year = th$anchor_year, estimate = th$delta, se = th$delta_se,
                                 tau = NA_real_, k = NA_integer_, model = NA_character_, kind = "theory",
                                 stringsAsFactors = FALSE)
  list(samples = samples, reviews = rbind(ck, ac, tr))
}

# Rescore one program; `fallback` are the package-path study rows of the same program.
score_reviews <- function(p, fallback, draws = 500L, seed = 1L) {
  sh <- as_review_sheets(p)
  fit <- qtpR::qtp_reviews(sh$samples, sh$reviews, holdout = "after_cutoff", tau = "relation",
                           reference = "cumulative", paper_cor = 0)
  rows <- fit$rows
  s <- p$samples
  inforce <- version_review_ids(p$versions)[match(paste(s$relation, s$version),
                                                  paste(p$versions$relation, p$versions$version))]
  key_s <- paste(s$relation, s$sample_id, inforce)
  rows <- rows[rows$included %in% TRUE & paste(rows$relation, rows$sample_id, rows$review_id) %in% key_s, ]
  fb <- fallback[fallback$included %in% TRUE, ]
  k1 <- paste(rows$relation, rows$sample_id); k2 <- paste(fb$relation, fb$source_id)
  both <- intersect(k1, k2)
  a <- rows[match(both, k1), ]; b <- fb[match(both, k2), ]
  mx <- function(x, y) if (length(x)) max(abs(x - y), na.rm = TRUE) else 0
  ok_ref <- !is.na(a$ref_crps) & !is.na(b$ref_delta)
  th <- a$kind == "theory"
  agree <- c(rv_rows = nrow(rows), rv_fallback_rows = nrow(fb), rv_both = length(both),
             rv_ref_maxdiff = max(mx(a$ref_crps[ok_ref], (b$crps - b$skill_crps)[ok_ref]),
                                  mx(a$ref_log_score[ok_ref], (b$log_score - b$skill_log)[ok_ref])),
             rv_theory_rows = sum(th),
             rv_theory_maxdiff = max(mx(a$crps[th], b$crps[th]), mx(a$log_score[th], b$log_score[th]), mx(a$z[th], b$z[th])),
             rv_benchmark_sd_meandiff = if (any(!th)) mean(a$commitment_sd[!th] - b$commitment_sd[!th]) else NA_real_,
             rv_crps_mean = mean_na(rows$crps), rv_skill_mean = mean_na(rows$skill_crps),
             rv_z2_mean = mean_na(rows$z^2))
  prog <- tryCatch(qtpR::qtp_progress(fit, pairs = "successive", draws = draws, seed = seed),
                   error = function(e) structure(conditionMessage(e), class = "qtp_progress_error"))
  list(agreement = agree, progress = prog)
}

# Study 2c through qtp_progress(): two theory rows per relation (old fixed 1988, new 1989),
# samples dated after both.
score_revision_reviews <- function(x, draws = 500L, seed = 1L) {
  s <- x$samples
  rel <- unique(s$relation)
  samples <- data.frame(relation = s$relation, sample_id = s$sample_id, paper_id = s$sample_id,
                        year = 1990L + as.integer(sub(".*_s", "", s$sample_id)) %/% 10L,
                        estimate = s$estimate, se = s$se, pooled_in = "", stringsAsFactors = FALSE)
  mu <- s$mu[match(rel, s$relation)]
  old <- s$old[match(rel, s$relation)]; new <- s$new[match(rel, s$relation)]
  reviews <- data.frame(review_id = rep(c("old", "new"), each = length(rel)), relation = rep(rel, 2),
                        year = rep(c(1988L, 1989L), each = length(rel)), cutoff_year = rep(c(1988L, 1989L), each = length(rel)),
                        estimate = c(old, new), se = 0, tau = NA_real_, k = NA_integer_, model = NA_character_,
                        kind = "theory", stringsAsFactors = FALSE)
  tryCatch({
    fit <- qtpR::qtp_reviews(samples, reviews, membership = FALSE, holdout = "after_cutoff", tau = "relation",
                             reference = "cumulative", paper_cor = 0)
    qtpR::qtp_progress(fit, pairs = "successive", draws = draws, seed = seed)
  }, error = function(e) structure(conditionMessage(e), class = "qtp_progress_error"))
}
