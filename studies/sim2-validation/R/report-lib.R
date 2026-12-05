# Helpers of report.R: cell-weighted summaries, tuning, bootstrap MCSEs and per-study
# extraction. Summaries average design cells with equal weight; their MCSE is
# sqrt(sum_c var_c / n_c) / n_cells, as in studies/sim1-trajectory-labels/validation.R.

# ------------------------------------------------------------------ cell-weighted summaries
cell_rate <- function(hit, cell) {
  p <- tapply(hit, cell, mean); n <- tapply(hit, cell, length)
  c(rate = mean(p), mcse = sqrt(sum(p * (1 - p) / n)) / length(p))
}
cell_mean <- function(x, cell) {
  ok <- !is.na(x)
  if (!any(ok)) return(c(mean = NA_real_, mcse = NA_real_))
  m <- tapply(x[ok], cell[ok], mean); v <- tapply(x[ok], cell[ok], stats::var); n <- tapply(x[ok], cell[ok], length)
  v[is.na(v)] <- 0
  c(mean = mean(m), mcse = sqrt(sum(v / n)) / length(m))
}
# Aggregate per-cell summaries (columns mean, var, n) over cells with equal weight.
agg_cells <- function(d) {
  d <- d[!is.na(d$mean), , drop = FALSE]
  if (!nrow(d)) return(c(mean = NA_real_, mcse = NA_real_, cells = 0))
  v <- ifelse(is.na(d$var), 0, d$var)
  c(mean = mean(d$mean), mcse = sqrt(sum(v / pmax(1, d$n))) / nrow(d), cells = nrow(d))
}

# ------------------------------------------------------------------ labels as integer codes
lab_code <- function(x) match(x, LABELS)
conf_codes <- function(tc, lc, K) matrix(tabulate(tc + K * (lc - 1L), K * (K + 1L)), K, K + 1L)
ba_f1 <- function(cm) {
  K <- nrow(cm)
  rec <- diag(cm[, 1:K, drop = FALSE]) / pmax(1, rowSums(cm))
  prec <- diag(cm[, 1:K, drop = FALSE]) / pmax(1, colSums(cm[, 1:K, drop = FALSE]))
  f <- ifelse(rec + prec > 0, 2 * rec * prec / (rec + prec), 0)
  c(ba = mean(rec), f1 = mean(f))
}
collapse_codes <- function(lc) {  # 4-class codes -> progressive 1, no_change 2, degenerative 3, unclassified 4
  c(1L, 2L, 2L, 3L, 4L)[lc]
}

# Tune the accuracy-core thresholds on calibration programs only: balanced accuracy, ties to
# macro-F1, then to the lower unclassified count.
tune_ac <- function(F, truth, variant = "bias") {
  grid <- expand.grid(AC_GRID)
  tc <- match(truth, CLASSES)
  sc <- matrix(NA_real_, nrow(grid), 3)
  for (i in seq_len(nrow(grid))) {
    lc <- lab_code(rule_ac(F, unlist(grid[i, ]), variant))
    cm <- conf_codes(tc, lc, 4L)
    sc[i, ] <- c(ba_f1(cm), -sum(cm[, 5]))
  }
  best <- order(-sc[, 1], -sc[, 2], -sc[, 3])[1]
  c(unlist(grid[best, ]), calibration_ba = sc[best, 1])
}

# Bootstrap MCSE of balanced accuracy and macro-F1: programs resampled within cells.
boot_ba <- function(L, tc, cell, B, K = 4L, collapse = FALSE, seed = 1L) {
  set.seed(seed)
  idx_by_cell <- split(seq_along(tc), cell)
  res <- array(NA_real_, c(B, ncol(L), 2), dimnames = list(NULL, colnames(L), c("ba", "f1")))
  for (b in seq_len(B)) {
    idx <- unlist(lapply(idx_by_cell, function(ix) ix[sample.int(length(ix), length(ix), TRUE)]), use.names = FALSE)
    for (r in seq_len(ncol(L))) {
      lc <- L[idx, r]
      if (collapse) lc <- collapse_codes(lc)
      res[b, r, ] <- ba_f1(conf_codes(tc[idx], lc, K))
    }
  }
  data.frame(rule = colnames(L), ba_mcse = apply(res[, , "ba", drop = FALSE], 2, stats::sd),
             f1_mcse = apply(res[, , "f1", drop = FALSE], 2, stats::sd), row.names = NULL)
}

# Recall per class (equal cell weights), balanced accuracy, macro-F1 and unclassified share.
recall_rows <- function(L, truth, cell, classes = CLASSES, collapse = FALSE) {
  K <- length(classes)
  tc <- match(truth, classes)
  do.call(rbind, lapply(colnames(L), function(r) {
    lc <- L[, r]; if (collapse) lc <- collapse_codes(lc)
    lab <- c(classes, "unclassified")[lc]
    cm <- conf_codes(tc, lc, K)
    m <- ba_f1(cm)
    do.call(rbind, lapply(classes, function(k) {
      i <- truth == k
      if (!any(i)) return(NULL)
      x <- cell_rate((lab == k)[i], cell[i])
      data.frame(rule = r, class = k, recall = x[["rate"]], recall_mcse = x[["mcse"]],
                 balanced_accuracy = m[["ba"]], macro_f1 = m[["f1"]], unclassified = mean(lab == "unclassified"),
                 chance_ba = 1 / K, programs = sum(i), stringsAsFactors = FALSE)
    }))
  }))
}

confusion_rows <- function(L, truth, classes = CLASSES, collapse = FALSE) {
  do.call(rbind, lapply(colnames(L), function(r) {
    lc <- L[, r]; if (collapse) lc <- collapse_codes(lc)
    cm <- conf_codes(match(truth, classes), lc, length(classes))
    p <- cm / pmax(1, rowSums(cm))
    data.frame(rule = r, truth = rep(classes, length(classes) + 1L),
               label = rep(c(classes, "unclassified"), each = length(classes)),
               rate = as.vector(p), count = as.vector(cm), stringsAsFactors = FALSE)
  }))
}

# AUC with the Hanley-McNeil standard error: P(score of a > score of b).
auc <- function(a, b) {
  a <- a[!is.na(a)]; b <- b[!is.na(b)]
  if (!length(a) || !length(b)) return(c(auc = NA_real_, se = NA_real_))
  r <- rank(c(a, b))
  A <- (sum(r[seq_along(a)]) - length(a) * (length(a) + 1) / 2) / (length(a) * length(b))
  Q1 <- A / (2 - A); Q2 <- 2 * A^2 / (1 + A)
  se <- sqrt((A * (1 - A) + (length(a) - 1) * (Q1 - A^2) + (length(b) - 1) * (Q2 - A^2)) / (length(a) * length(b)))
  c(auc = A, se = se)
}

# ------------------------------------------------------------------ study 2b extraction
FACTORS_2B <- c("founder", "magnitude", "precision", "tau", "late_freq", "overlap")
FIXED_RULES <- c("legacy_none", "legacy_source", "legacy_later", "legacy_years_none",
                 "v12_none_h0025", "v12_none", "v12_none_h01", "v12_source", "v12_later",
                 "comparator", "metadata", "legacy_none_gated", "v12_none_gated", "comparator_gated",
                 "ac_nometa_apriori", "ac_bias_apriori", "ac_calibration_apriori", "ac_meta_apriori")
KEEP_2B <- c("meta_none_hq_mean", "study_hq_mean", "study_crps_mean", "study_skill_crps", "study_mean_z",
             "study_mean_z2", "study_coverage", "meta_none_coverage", "meta_none_mean_z", "meta_none_mean_z2",
             "meta_none_skill_crps", "rev_n", "rev_t_relation", "rev_t_sample", "rev_G", "rev_G_sample",
             "latent_cross_share", "meta_founder_share")

# Role of each rule in the tables (amendment, section 4): the tuned accuracy-core rules are a
# labelled best case, shown next to the metadata-only and no-metadata baselines.
rule_role <- function(r) {
  ifelse(grepl("_tuned$", r), "BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand",
  ifelse(r == "metadata", "baseline: provenance metadata only",
  ifelse(r == "ac_nometa_apriori", "baseline: accuracy features only (no metadata)",
  ifelse(grepl("_gated$", r), "historical rule + the same provenance gate as the accuracy core",
  ifelse(grepl("^ac_", r), "accuracy core, a priori thresholds",
         "historical rule (no provenance metadata)")))))
}

fixed_labels <- function(X, Fe, Fm) {
  base <- list(legacy_none = rule_legacy(X, "none"), legacy_source = rule_legacy(X, "source"),
               legacy_later = rule_legacy(X, "later"), legacy_years_none = rule_legacy_years(X, "none"),
               v12_none_h0025 = rule_v12(X, "none", .0025), v12_none = rule_v12(X, "none", .005),
               v12_none_h01 = rule_v12(X, "none", .01), v12_source = rule_v12(X, "source", .005),
               v12_later = rule_v12(X, "later", .005), comparator = rule_comparator(X),
               metadata = rule_metadata(Fe))
  base$legacy_none_gated <- gate_metadata(base$legacy_none, Fe)
  base$v12_none_gated <- gate_metadata(base$v12_none, Fe)
  base$comparator_gated <- gate_metadata(base$comparator, Fe)
  base$ac_nometa_apriori <- rule_ac_nometa(Fe, AC_APRIORI, "bias")
  base$ac_bias_apriori <- rule_ac(Fe, AC_APRIORI, "bias")
  base$ac_calibration_apriori <- rule_ac(Fe, AC_APRIORI, "calibration")
  base$ac_meta_apriori <- rule_ac(Fm, AC_APRIORI, "bias")
  vapply(base[FIXED_RULES], lab_code, integer(nrow(X)))
}

# One 2b (or 2bh) cell file -> compact per-program data.
extract_2b <- function(x) {
  X <- x$eval
  n <- nrow(X)
  Fe <- ac_features(X, "study"); Fm <- ac_features(X, "meta")
  info <- as.data.frame(x$cell[c("cell", "scenario", FACTORS_2B, "fcell")], stringsAsFactors = FALSE)[rep(1L, n), ]
  info$truth <- unname(scenario_class[info$scenario])
  info$latent_abs <- latent_class(X, version = "absolute")
  info$latent_cal <- latent_class(X, version = "calibrated")
  info$mag2 <- rowMeans(X[, paste0("latent_mag", 2:6)], na.rm = TRUE)
  info$B2 <- rowMeans(X[, paste0("latent_B", 2:6)]^2, na.rm = TRUE) / 2
  rownames(info) <- NULL
  out <- list(info = cbind(info, as.data.frame(X[, KEEP_2B, drop = FALSE])),
              L = fixed_labels(X, Fe, Fm), Fe = Fe, Fm = Fm)
  if (!is.null(x$cal)) {
    out$Fc <- ac_features(x$cal, "study"); out$Fcm <- ac_features(x$cal, "meta")
    out$cal_info <- data.frame(cell = x$cell$cell, tau = x$cell$tau, truth = unname(scenario_class[x$cell$scenario]),
                               stringsAsFactors = FALSE)[rep(1L, nrow(x$cal)), ]
  }
  out
}

bind_parts <- function(parts, what) {
  v <- lapply(parts, `[[`, what)
  if (is.data.frame(v[[1]])) { r <- do.call(rbind, v); rownames(r) <- NULL; r } else do.call(rbind, v)
}

# ------------------------------------------------------------------ study 2a extraction
LEVELS_2A <- c("none", "source", "later", "first_seen")

# early (first two periods with values) and late (periods 5-6) means of per-period columns
early_late <- function(M) {
  e <- apply(M, 1, function(v) { w <- which(!is.na(v)); if (length(w) >= 2L) mean(v[w[1:2]]) else NA_real_ })
  cbind(early = e, late = rowMeans(M[, 5:6, drop = FALSE]))
}

summ_cell <- function(x, measure, level, cell) {
  data.frame(cell = cell, level = level, measure = measure, mean = mean(x, na.rm = TRUE),
             var = stats::var(x, na.rm = TRUE), n = sum(!is.na(x)), stringsAsFactors = FALSE)
}

extract_2a <- function(x, th_transfer) {
  X <- x$eval; cell <- x$cell$cell
  rows <- list(); per <- list(); labs <- list()
  for (lv in LEVELS_2A) {
    if (lv == "first_seen") {
      hq <- X[, paste0("study_hq_all", 1:6)]; hqc <- X[, paste0("study_hqc_all", 1:6)]; wr <- X[, "study_wr_diff"]
    } else {
      hq <- X[, paste0("meta_", lv, "_hq", 1:6)]; hqc <- X[, paste0("meta_", lv, "_hqc", 1:6)]; wr <- X[, paste0("meta_", lv, "_wr_diff")]
    }
    el <- early_late(hq); ec <- early_late(hqc)
    d <- el[, "early"] - el[, "late"]; dc <- ec[, "early"] - ec[, "late"]
    rows <- c(rows, list(summ_cell(as.numeric(d > 0), "decline", lv, cell), summ_cell(d, "diff", lv, cell),
                         summ_cell(as.numeric(wr > 0), "decline_within", lv, cell), summ_cell(wr, "diff_within", lv, cell),
                         summ_cell(as.numeric(dc > 0), "decline_checkpoint", lv, cell), summ_cell(dc, "diff_checkpoint", lv, cell)))
    if (lv != "first_seen") {
      rows <- c(rows, list(summ_cell(as.numeric(rule_v12(X, lv, .005) == "maturing"), "v12_maturing", lv, cell),
                           summ_cell(X[, paste0("meta_", lv, "_skill_crps")], "skill", lv, cell),
                           summ_cell(X[, paste0("meta_", lv, "_coverage")], "coverage", lv, cell),
                           summ_cell(X[, paste0("meta_", lv, "_mean_z")], "mean_z", lv, cell)))
      for (m in c("hq", "mag", "err", "crps", "skill", "zone")) for (t in 1:6)
        per[[length(per) + 1L]] <- summ_cell(X[, paste0("meta_", lv, "_", m, t)], m, lv, cell)
    } else {
      rows <- c(rows, list(summ_cell(X[, "study_skill_crps"], "skill", lv, cell),
                           summ_cell(X[, "study_coverage"], "coverage", lv, cell),
                           summ_cell(X[, "study_mean_z"], "mean_z", lv, cell)))
      for (m in c("hq_all", "crps_all", "skill_all", "zone")) for (t in 1:6)
        per[[length(per) + 1L]] <- summ_cell(X[, paste0("study_", m, t)], sub("_all$", "", m), lv, cell)
    }
  }
  rows[[length(rows) + 1L]] <- summ_cell(X[, "meta_founder_share"], "founder_share", "none", cell)
  for (t in 1:6) per[[length(per) + 1L]] <- summ_cell(X[, paste0("meta_se", t)], "checkpoint_se", "none", cell)
  per <- do.call(rbind, per)
  per$period <- rep(1:6, length.out = nrow(per))  # every block above adds periods 1-6 in order
  Fe <- ac_features(X, "study"); Fm <- ac_features(X, "meta")
  L <- fixed_labels(X, Fe, Fm)
  L <- cbind(L, ac_bias_transferred = lab_code(rule_ac(Fe, th_transfer, "bias")))
  for (r in colnames(L)) for (k in LABELS)
    labs[[length(labs) + 1L]] <- data.frame(cell = cell, rule = r, label = k, rate = mean(L[, r] == match(k, LABELS)),
                                            n = nrow(L), stringsAsFactors = FALSE)
  list(summary = do.call(rbind, rows), periods = per, labels = do.call(rbind, labs))
}
