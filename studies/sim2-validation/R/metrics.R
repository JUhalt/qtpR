# Feature extraction (PROTOCOL-AMENDMENT.md, section 4). Every score comes from qtpR:
# qtp() and qtp_trajectory() on the package path, or the exported primitives qtp_score(),
# qtp_accuracy() and qtp_tau() on the fast path (engine-fast.R), plus qtp_compare() and
# summary() for revision tests. Output: one named numeric vector per program. Rules are
# applied later (rules.R, report.R). Warnings are not suppressed here: run_cell() counts them.

HOLDOUTS <- c("none", "source", "later")
META_COLS <- c("source_id", "relation", "year", "estimate", "se", "delta", "delta_se", "anchor_year",
               "anchor_type", "anchor_id", "period", "mu", "bias", "founding", "new_relation",
               "version", "prospective")

holdout_flags <- function(r) list(
  none = !is.na(r$delta),
  source = !is.na(r$delta) & r$same_source %in% FALSE & !(r$before_anchor %in% TRUE),
  later = !is.na(r$delta) & r$same_source %in% FALSE & r$later %in% TRUE)

per_period <- function(x, period, keep, fun = mean, T = 6L) {
  vapply(seq_len(T), function(t) { i <- keep & period == t & !is.na(x); if (any(i)) fun(x[i]) else NA_real_ }, 1)
}
mean_na <- function(x) if (any(!is.na(x))) mean(x, na.rm = TRUE) else NA_real_

# One fit per program: qtp() (package path) or fast_qtp() (fast path, same formulas).
fit_program <- function(d, engine, holdout) {
  if (engine == "package") return(qtpR::qtp(d, founder = "provided", holdout = holdout))
  r <- fast_qtp(d)
  r$included <- holdout_flags(r)[[holdout]]
  list(rows = r)
}

# Per-year sums of signed_scaled over included rows (what qtp_trajectory() accumulates).
year_totals <- function(r, inc) {
  k <- inc & !is.na(r$signed_scaled)
  if (!any(k)) return(numeric())
  as.vector(tapply(r$signed_scaled[k], r$year[k], sum))
}

# Early window: the first two periods with included rows; late window: periods 5-6.
early_periods <- function(period, keep) {
  p <- sort(unique(period[keep]))
  p[seq_len(min(2L, length(p)))]
}

# Within-relation decline (relation fixed effects): mean over relations with rows in both
# windows of (early mean - late mean) of x. Composition changes (new relations with smaller
# effects entering late) cannot produce it.
within_relation_diff <- function(x, period, relation, keep) {
  keep <- keep & !is.na(x)
  ep <- early_periods(period, keep)
  if (length(ep) < 2L) return(NA_real_)
  d <- vapply(split(seq_along(x)[keep], relation[keep]), function(ix) {
    e <- ix[period[ix] %in% ep]; l <- ix[period[ix] %in% 5:6]
    if (length(e) && length(l)) mean(x[e]) - mean(x[l]) else NA_real_
  }, 1)
  mean_na(d)
}

# Per-checkpoint weighting: per period, the mean over checkpoints of each checkpoint's mean.
per_checkpoint <- function(x, period, source, keep) {
  vapply(1:6, function(t) {
    i <- keep & period == t & !is.na(x)
    if (!any(i)) return(NA_real_)
    mean(tapply(x[i], source[i], mean))
  }, 1)
}

# Noise-corrected squared bias per period over the given relations: mean over relations of
# ebar^2 - Var(ebar), ebar the precision-weighted mean of (estimate - delta) with weights
# 1 / (se^2 + tau^2 + commitment_sd^2).
bias2_path <- function(r, keep) {
  w <- 1 / (r$se^2 + r$tau^2 + r$commitment_sd^2)
  e <- r$estimate - r$delta
  vapply(1:6, function(t) {
    i <- keep & r$period == t & !is.na(e)
    if (!any(i)) return(NA_real_)
    g <- split(seq_along(e)[i], r$relation[i])
    mean(vapply(g, function(ix) { ww <- w[ix]; (sum(ww * e[ix]) / sum(ww))^2 - 1 / sum(ww) }, 1))
  }, 1)
}

# Revisions: each version > 1 against its predecessor, on the rows scored under it, with
# qtp_compare() and summary() clustered by relation and by the row unit (sample or checkpoint).
revision_gains <- function(r, versions) {
  later <- r[r$version > 1L, ]
  empty <- c(rev_n = 0, rev_prospective = NA, rev_crps_gain = NA, rev_t_relation = NA,
             rev_t_unit = NA, rev_G = 0, rev_G_unit = 0)
  if (!nrow(later)) return(empty)
  key <- paste(later$relation, later$version - 1L)
  vkey <- paste(versions$relation, versions$version)
  old <- versions[match(key, vkey), ]
  old_sd <- old$delta_se  # predecessor anchored outside the scored rows: tau share 0, as qtp() does
  x <- qtpR::qtp_compare(later$estimate, later$se, old$delta, later$delta, predecessor_se = old_sd,
                         revised_se = later$commitment_sd, tau = later$tau, cluster = later$relation)
  by_rel <- summary(x)
  x$cluster <- later$source_id
  by_u <- summary(x)
  g <- by_rel[by_rel$measure == "crps_gain", ]
  gu <- by_u[by_u$measure == "crps_gain", ]
  c(rev_n = nrow(later), rev_prospective = mean(later$prospective), rev_crps_gain = g$mean,
    rev_t_relation = g$mean / g$se, rev_t_unit = gu$mean / gu$se, rev_G = g$clusters, rev_G_unit = gu$clusters)
}

# Naive domain forecast for each prospective new relation: the mean of the core commitments
# in force when the relation entered.
naive_forecast <- function(p) {
  rel <- p$relations
  newp <- rel$relation[rel$new & rel$kind == "theory"]
  core_v <- p$versions[p$versions$relation %in% rel$relation[!rel$new], ]
  vapply(newp, function(j) {
    y0 <- p$versions$anchor_year[p$versions$relation == j][1]
    cv <- core_v[core_v$anchor_year <= y0, ]
    cv <- cv[!duplicated(cv$relation, fromLast = TRUE), ]
    mean(cv$delta)
  }, 1)
}

# Novel relations: prospective commitments scored against the naive domain forecast.
novel_skill <- function(r, p) {
  rel <- p$relations
  newp <- rel$relation[rel$new & rel$kind == "theory"]
  if (!length(newp)) return(c(novel_n = 0, novel_skill = NA, novel_b2 = NA))
  i <- r$relation %in% newp
  if (!any(i)) return(c(novel_n = 0, novel_skill = NA, novel_b2 = NA))
  naive <- unname(naive_forecast(p)[r$relation[i]])
  a <- qtpR::qtp_accuracy(r$estimate[i], r$se[i], naive, 0, r$tau[i])
  e <- r$estimate[i] - r$delta[i]
  w <- 1 / (r$se[i]^2 + r$tau[i]^2 + r$commitment_sd[i]^2)
  g <- split(seq_along(e), r$relation[i])
  b2 <- mean(vapply(g, function(ix) (sum(w[ix] * e[ix]) / sum(w[ix]))^2 - 1 / sum(w[ix]), 1))
  c(novel_n = sum(i), novel_skill = mean(a$crps - r$crps[i]), novel_b2 = b2)
}

# Meta level (V12 practice): rows are checkpoints; one fit, holdouts by row flags.
score_meta <- function(p, engine = "package", check = FALSE) {
  d <- p$meta[META_COLS]
  fit <- fit_program(d, engine, "none")
  r <- fit$rows
  fl <- holdout_flags(r)
  rel <- p$relations
  core <- r$relation %in% rel$relation[!rel$new]
  J0 <- sum(!rel$new)
  out <- c()
  zone <- r$signed_scaled == 0
  mag <- ifelse(zone, 0, r$delta^2 / 2)              # magnitude term of HQ outside the Wald zone
  err <- ifelse(zone, 0, r$delta * (r$delta - r$estimate))  # error term: HQ = mag - err
  for (h in HOLDOUTS) {
    k <- fl[[h]] & !is.na(r$crps)
    tot <- year_totals(r, fl[[h]])
    if (check && engine == "package") {  # the per-year sums are what qtp_trajectory() accumulates
      f <- fit; f$rows$included <- fl[[h]]
      tr <- qtpR::qtp_trajectory(f, score = "signed_scaled")
      stopifnot(isTRUE(all.equal(tr$total[!is.na(tr$total)], tot)))
    }
    v <- c(n = tabulate(r$period[k], 6L),
           tq = per_period(r$signed_scaled, r$period, k, sum),
           hq = per_period(r$signed_scaled, r$period, k),
           hqc = per_checkpoint(r$signed_scaled, r$period, r$source_id, k),
           zone = per_period(as.numeric(zone), r$period, k & core),
           bf = per_period(r$bf_scaled, r$period, k),
           mag = per_period(mag, r$period, k),
           err = per_period(err, r$period, k),
           mae = per_period(r$absolute_error, r$period, k),
           crps = per_period(r$crps, r$period, k),
           skill = per_period(r$skill_crps, r$period, k),
           z = per_period(r$z, r$period, k),
           z2 = per_period(r$z^2, r$period, k),
           cov = per_period(as.numeric(r$covered_95), r$period, k),
           bias2 = per_period(r$bias^2, r$period, k),
           tq_total = sum(r$signed_scaled[k], na.rm = TRUE),
           hq_mean = mean_na(r$signed_scaled[k]),
           crps_mean = mean_na(r$crps[k]),
           wr_diff = within_relation_diff(r$signed_scaled, r$period, r$relation, k),
           nondecreasing = if (length(tot) > 1L) mean(tot[-1] >= 0) else NA_real_,
           mean_z = mean_na(r$z[k]), mean_z2 = mean_na(r$z[k]^2), coverage = mean_na(r$covered_95[k]),
           skill_crps = mean_na(r$skill_crps[k]), skill_log = mean_na(r$skill_log[k]))
    names(v) <- paste0("meta_", h, "_", names(v))
    out <- c(out, v)
  }
  out <- c(out, setNames(per_period(r$se, r$period, rep(TRUE, nrow(r)), stats::median), paste0("meta_se", 1:6)))
  founding <- fl$none & r$same_source %in% TRUE
  out["meta_founder_share"] <- sum(r$signed_scaled[founding], na.rm = TRUE) / sum(r$signed_scaled[fl$none], na.rm = TRUE)
  out["meta_J0"] <- J0
  # Meta-level accuracy core (amendment 4.4, variant "meta"): rows under holdout "later",
  # no primary-study membership needed.
  kl <- fl$later & !is.na(r$crps)
  ac <- c(b2 = bias2_path(r, kl & core),
          z2 = per_period(r$z^2, r$period, kl & core),
          skill = per_period(r$skill_crps, r$period, kl & core))
  names(ac) <- paste0("metaac_", names(ac))
  rv <- revision_gains(r[kl, ], p$versions)
  names(rv) <- paste0("metaac_", names(rv))
  nv <- novel_skill(r[kl, ], p)
  names(nv) <- paste0("metaac_", names(nv))
  out <- c(out, ac, rv, nv)
  if (check && engine == "package") {
    # software validation: row flags reproduce qtp(holdout = h)
    for (h in c("source", "later")) {
      g <- qtpR::qtp(d, founder = "provided", holdout = h)
      stopifnot(identical(g$rows$included, fl[[h]]), isTRUE(all.equal(g$rows$crps, r$crps)),
                isTRUE(all.equal(g$rows$skill_crps, r$skill_crps)))
    }
    # benchmark-only programs: founder = "provided" equals founder = "earliest"
    v <- p$versions
    if (all(v$version == 1L) && all(v$anchor_type == "historical")) {
      e <- qtpR::qtp(d[c("source_id", "relation", "year", "estimate", "se")], founder = "earliest", holdout = "none")
      stopifnot(isTRUE(all.equal(e$rows$crps, r$crps)), isTRUE(all.equal(e$rows$signed_scaled, r$signed_scaled)),
                identical(e$rows$same_source, r$same_source), isTRUE(all.equal(e$rows$skill_crps, r$skill_crps)))
    }
  }
  out
}

# Study level, first seen: each primary sample once, scored against the commitment in force
# when it was first published (fallback for qtp_reviews(holdout = "after_cutoff")).
study_rows <- function(p) {
  s <- p$samples
  s$source_id <- s$sample_id
  ext <- !is.na(s$anchor_id)
  s$anchor_id[ext] <- paste0("external_", gsub(";", "+", s$anchor_id[ext]))
  s
}

score_study <- function(p, engine = "package") {
  s <- study_rows(p)
  d <- s[c("source_id", "relation", "year", "estimate", "se", "delta", "delta_se", "anchor_year",
           "anchor_type", "anchor_id", "period", "mu", "bias", "version", "prospective", "first_ma")]
  fit <- fit_program(d, engine, "later")
  r <- fit$rows
  inc <- r$included & !is.na(r$crps)
  rel <- p$relations
  core <- r$relation %in% rel$relation[!rel$new]
  zone <- as.numeric(r$signed_scaled == 0)
  out <- c(n = tabulate(r$period[inc], 6L),
           b2 = bias2_path(r, inc & core),
           crps = per_period(r$crps, r$period, inc & core),
           skill = per_period(r$skill_crps, r$period, inc & core),
           z = per_period(r$z, r$period, inc & core),
           z2 = per_period(r$z^2, r$period, inc & core),
           cov = per_period(as.numeric(r$covered_95), r$period, inc & core),
           mae = per_period(r$absolute_error, r$period, inc & core),
           hq = per_period(r$signed_scaled, r$period, inc & core),
           zone = per_period(zone, r$period, inc & core),
           true_b2 = per_period(r$bias^2, r$period, inc & core),
           ref_b2 = per_period((r$ref_delta - r$mu)^2, r$period, inc & core),  # latent: reference lag
           hq_all = per_period(r$signed_scaled, r$period, inc),     # all relations (scope effects)
           crps_all = per_period(r$crps, r$period, inc),
           skill_all = per_period(r$skill_crps, r$period, inc),
           hqc_all = per_checkpoint(r$signed_scaled, r$period, r$first_ma, inc),
           wr_diff = within_relation_diff(r$signed_scaled, r$period, r$relation, inc),
           hq_mean = mean_na(r$signed_scaled[inc]), crps_mean = mean_na(r$crps[inc]),
           mean_z = mean_na(r$z[inc]), mean_z2 = mean_na(r$z[inc]^2), coverage = mean_na(r$covered_95[inc]),
           skill_crps = mean_na(r$skill_crps[inc]), skill_log = mean_na(r$skill_log[inc]))
  names(out) <- paste0("study_", names(out))
  rv <- revision_gains(r[inc, ], p$versions)
  names(rv) <- sub("rev_t_unit", "rev_t_sample", sub("rev_G_unit", "rev_G_sample", names(rv)))
  nv <- novel_skill(r[inc, ], p)
  c(out, rv, nv, fresh_mae(p))
}

# Fresh-sample comparator input: per period, mean |fresh pooled estimate - commitment| over
# non-founding checkpoints dated after the commitment (membership is observable at study level).
fresh_mae <- function(p) {
  m <- p$meta[!p$meta$founding & p$meta$year > p$meta$anchor_year, ]
  v <- per_period(abs(m$fresh_est - m$delta), m$period, rep(TRUE, nrow(m)))
  names(v) <- paste0("fresh_mae", 1:6)
  v
}

# Latent truth summaries (never used by any rule): realized bias paths of the core relations.
latent_truth <- function(p) {
  m <- p$samples
  rel <- p$relations
  core <- m$relation %in% rel$relation[!rel$new]
  scored <- m$year > m$anchor_year
  b <- vapply(1:6, function(t) { i <- core & scored & m$period == t
    if (!any(i)) return(NA_real_)
    sqrt(mean(tapply(m$bias[i], m$relation[i], function(x) x[1])^2)) }, 1)
  names(b) <- paste0("latent_B", 1:6)
  nw <- m$relation %in% rel$relation[rel$new] & scored
  bnew <- if (any(nw)) sqrt(mean(tapply(m$bias[nw], m$relation[nw], function(x) mean(x^2)))) else NA_real_
  naive <- if (any(rel$new)) {
    v <- p$versions; cv <- v[v$relation %in% rel$relation[!rel$new], ]
    sqrt(mean(vapply(which(rel$new), function(j) {
      y0 <- EXT$Y0 + EXT$plen * (rel$entry[j] - 1L) - 1L
      c0 <- cv[cv$anchor_year <= y0, ]; c0 <- c0[!duplicated(c0$relation, fromLast = TRUE), ]
      (mean(c0$delta) - rel$mu0[j])^2 }, 1)))
  } else NA_real_
  mu2 <- per_period(m$mu^2 / 2, m$period, scored)
  names(mu2) <- paste0("latent_mag", 1:6)
  # counterfactual: bias the first commitment would have had if it had never been revised
  v1 <- p$versions[p$versions$version == 1L, ]
  d1 <- v1$delta[match(m$relation, v1$relation)]
  bv1 <- vapply(1:6, function(t) { i <- core & scored & m$period == t
    if (!any(i)) return(NA_real_)
    sqrt(mean(tapply(d1[i] - m$mu[i], m$relation[i], function(x) x[1])^2)) }, 1)
  names(bv1) <- paste0("latent_Bv1_", 1:6)
  # calibration clause: realized error of each core relation's first commitment in units of
  # its stated SE, at the relation's first scored sample (RMS over core relations)
  i1 <- core & scored & m$version == 1L
  zf <- if (any(i1)) sqrt(mean(tapply((m$bias / m$delta_se)[i1], m$relation[i1], function(x) x[1])^2)) else NA_real_
  c(b, bv1, latent_Bnew = bnew, latent_naive_new = naive, mu2,
    latent_prospective_revisions = any(p$versions$version > 1L & p$versions$prospective),
    latent_new_prospective = any(rel$new & rel$kind == "theory"),
    latent_zf_rms = zf, latent_cross_share = mean(rel$crosses_zero))
}

score_program <- function(p, engine = "package", check = FALSE) {
  c(score_meta(p, engine, check), score_study(p, engine), latent_truth(p))
}

# Study 2c: t statistics and cluster counts for each gain and clustering choice.
score_revision <- function(x) {
  test <- function(d, clusters) {
    tau <- qtpR::qtp_tau(d$estimate, d$se, d$relation)[d$relation]
    cmp <- qtpR::qtp_compare(d$estimate, d$se, d$old, d$new, tau = unname(tau))
    out <- c()
    for (cl in names(clusters)) {
      cmp$cluster <- clusters[[cl]]
      s <- summary(cmp)
      for (m in c("crps_gain", "log_score_gain", "squared_error_gain")) {
        z <- s[s$measure == m, ]
        out[paste(m, cl, "t", sep = "_")] <- z$mean / z$se
        out[paste(m, cl, "G", sep = "_")] <- z$clusters
      }
    }
    out[["mean_crps_gain"]] <- mean(cmp$crps_gain)
    out[["mean_log_score_gain"]] <- mean(cmp$log_score_gain)
    out
  }
  m <- x$meta; s <- x$samples
  a <- test(m, list(row = seq_len(nrow(m)), source = m$source, relation = m$relation))
  b <- test(s, list(sample = s$sample_id, relation = s$relation))
  c(setNames(a, paste0("meta_", names(a))), setNames(b, paste0("study_", names(b))))
}
