# Validation simulation: tables, figures and validation from the cell files of run.R.
# Rscript --vanilla report.R --out DIR [--boot N] [--allow-incomplete]
# Refuses to tabulate (exit status 1) when cells are missing, when cell files disagree on
# configuration, seed offset, seeds, qtpR build, commit or extension code, or when the fast
# path differs from qtp() anywhere. Needs base R only (qtpR is not loaded).

args <- commandArgs(TRUE)
opt <- function(name, default = NA) { i <- match(paste0("--", name), args); if (is.na(i)) default else args[i + 1L] }
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
here <- normalizePath(dirname(script), winslash = "/")
for (f in c("design.R", "generators.R", "rules.R", "reviews.R", "provenance.R", "report-lib.R"))
  sys.source(file.path(here, "R", f), envir = globalenv())
out <- opt("out")
if (is.na(out)) stop("give --out (the folder run.R wrote)")
out <- normalizePath(out, winslash = "/", mustWork = TRUE)
mf <- file.path(out, "run-manifest.rds")
if (!file.exists(mf)) stop("no run-manifest.rds in ", out)
man <- readRDS(mf)
cfg <- man$key$config; offset <- man$key$seed_offset
full <- identical(cfg$name, "full")
boot <- as.integer(opt("boot", if (full) 200L else 20L))
allow_incomplete <- "--allow-incomplete" %in% args
# Development runs (check, smoke) write every table but print no rule results to the console:
# only validation, warnings and timing are meant to be inspected before the confirmatory run.
show <- full || "--print" %in% args
tab <- file.path(out, "tables"); fig <- file.path(out, "figures")
dir.create(tab, showWarnings = FALSE); dir.create(fig, showWarnings = FALSE)
wcsv <- function(x, name) utils::write.csv(x, file.path(tab, name), row.names = FALSE)
t_report <- proc.time()[[3]]
cat("report for", out, "| config", cfg$name, "| seed offset", offset, "\n")

# ------------------------------------------------------------------ inventory and validation
problems <- character(); runinfo <- list()
expected_files <- function(s) {
  cells <- man$cells[[s]]
  f <- file.path(out, s, sprintf("cell_%04d.rds", cells))
  miss <- cells[!file.exists(f)]
  if (length(miss)) {
    msg <- sprintf("%s: %d of %d cells missing (e.g. %s)", s, length(miss), length(cells), paste(head(miss, 5), collapse = ", "))
    if (allow_incomplete) cat("WARNING (--allow-incomplete):", msg, "\n") else problems <<- c(problems, msg)
  }
  f[file.exists(f)]
}
validate <- function(x, s) {
  p <- character()
  i <- x$cell$cell
  id <- sprintf("%s cell %d", s, i)
  if (!identical(x$config, cfg$name) || !identical(x$cfg, cfg)) p <- c(p, paste(id, "was run with another configuration"))
  if (!identical(x$seed_offset, offset)) p <- c(p, paste(id, "has another seed offset"))
  for (k in c("ns_fingerprint", "git_sha", "src_md5", "ext_md5"))
    if (!identical(x$provenance[[k]], man$key[[k]])) p <- c(p, paste(id, "differs in", k))
  if (!identical(x$seeds, task_seeds(s, i, offset))) p <- c(p, paste(id, "seeds do not match the design"))
  sz <- cfg$sizes[[s]]
  if (s %in% c("2a", "2b", "2bh", "2c") && NROW(x$eval) != sz[["B_eval"]]) p <- c(p, paste(id, "has", NROW(x$eval), "programs"))
  if (s == "2b" && NROW(x$cal) != sz[["B_cal"]]) p <- c(p, paste(id, "has", NROW(x$cal), "calibration programs"))
  if (s %in% c("rv2b", "rv2c") && length(if (s == "rv2b") x$progress else x$reviews) != sz[["B_eval"]])
    p <- c(p, paste(id, "has", length(if (s == "rv2b") x$progress else x$reviews), "programs"))
  if (s %in% c("2a", "2b", "2bh")) {
    if (NROW(x$package) != sz[["pkg"]]) p <- c(p, paste(id, "has", NROW(x$package), "package-path programs"))
    if (!isTRUE(x$eq_maxdiff <= 1e-9) || !isTRUE(x$eq_na_identical))
      p <- c(p, sprintf("%s: fast path differs from qtp() (max %.3g, NA identical %s)", id, x$eq_maxdiff, x$eq_na_identical))
  }
  runinfo[[length(runinfo) + 1L]] <<- data.frame(study = s, cell = i, seconds = x$seconds, fast = x$timing[["fast"]],
    package_check = x$timing[["package_check"]], package = x$timing[["package"]], reviews = x$timing[["reviews"]], B = x$B_eval + x$B_cal, pkg = x$pkg,
    warnings = x$warnings, eq_maxdiff = if (is.null(x$eq_maxdiff)) NA_real_ else x$eq_maxdiff,
    workers = if (is.null(x$workers)) NA_integer_ else x$workers, stringsAsFactors = FALSE)
  wc <- x$warning_categories
  if (length(wc)) warncat[[length(warncat) + 1L]] <<- data.frame(study = s, category = names(wc), count = as.integer(wc),
                                                                 stringsAsFactors = FALSE)
  p
}
warncat <- list()
read_study <- function(s, fun) {
  files <- expected_files(s)
  lapply(files, function(f) { x <- readRDS(f); problems <<- c(problems, validate(x, s)); fun(x) })
}
stop_if_problems <- function() {
  if (length(problems)) {
    writeLines(problems, file.path(out, "report-problems.txt"))
    cat("\nREFUSED:", length(problems), "problem(s); see", file.path(out, "report-problems.txt"), "\n")
    cat(paste(" ", head(problems, 10)), sep = "\n")
    quit(save = "no", status = 1L)
  }
}
cat("provenance: qtpR", man$provenance$qtpR_version, "| commit", man$key$git_sha, "| pinned", man$provenance$pinned,
    "| code fingerprint", man$key$ns_fingerprint, "\n")
if (!isTRUE(man$provenance$pinned))
  cat("NOTE: the qtpR build of this run was not pinned to a clean commit (acceptable for check and smoke only).\n")

# ------------------------------------------------------------------ Study 2b
th_bias <- AC_APRIORI
if ("2b" %in% names(man$cells)) {
  cat("\n== Study 2b\n")
  parts <- read_study("2b", extract_2b)
  stop_if_problems()
  info <- bind_parts(parts, "info"); L <- bind_parts(parts, "L")
  Fe <- bind_parts(parts, "Fe"); Fm <- bind_parts(parts, "Fm")
  Fc <- bind_parts(parts, "Fc"); Fcm <- bind_parts(parts, "Fcm"); ci <- bind_parts(parts, "cal_info")
  rm(parts); invisible(gc())
  truth <- info$truth; cell <- info$cell
  cat(nrow(info), "evaluation and", nrow(Fc), "calibration programs in", length(unique(cell)), "cells\n")
  # thresholds tuned on calibration programs only
  t0 <- proc.time()[[3]]
  th_bias <- tune_ac(Fc, ci$truth, "bias")
  th_cal <- tune_ac(Fc, ci$truth, "calibration")
  th_meta <- tune_ac(Fcm, ci$truth, "bias")
  lofo <- list()
  for (tt in c(.05, .15)) {
    th <- tune_ac(Fc[ci$tau == tt, ], ci$truth[ci$tau == tt], "bias")
    j <- info$tau != tt
    lab <- lab_code(rule_ac(Fe[j, ], th, "bias"))
    m <- ba_f1(conf_codes(match(truth[j], CLASSES), lab, 4L))
    k <- info$tau == tt
    m_in <- ba_f1(conf_codes(match(truth[k], CLASSES), lab_code(rule_ac(Fe[k, ], th, "bias")), 4L))
    lofo[[length(lofo) + 1L]] <- data.frame(tuned_on_tau = tt, evaluated_on_tau = setdiff(c(.05, .15), tt),
      ba_heldout_level = m[["ba"]], f1_heldout_level = m[["f1"]], ba_same_level = m_in[["ba"]], f1_same_level = m_in[["f1"]],
      t(th[names(AC_APRIORI)]))
  }
  cat(sprintf("tuning (%d grid points x 5 tunings): %.0f s\n", nrow(expand.grid(AC_GRID)), proc.time()[[3]] - t0))
  thr <- rbind(apriori = c(AC_APRIORI, calibration_ba = NA), tuned_bias = th_bias, tuned_calibration = th_cal, tuned_meta_bias = th_meta)
  wcsv(data.frame(thresholds = rownames(thr), thr, row.names = NULL), "2b-ac-thresholds.csv")
  wcsv(do.call(rbind, lofo), "2b-lofo-tau.csv")
  L <- cbind(L, ac_bias_tuned = lab_code(rule_ac(Fe, th_bias, "bias")),
             ac_calibration_tuned = lab_code(rule_ac(Fe, th_cal, "calibration")),
             ac_meta_tuned = lab_code(rule_ac(Fm, th_meta, "bias")))
  MAIN <- c("legacy_none", "v12_none", "comparator", "metadata", "ac_nometa_apriori", "ac_bias_apriori",
            "ac_meta_apriori", "ac_bias_tuned")
  rset <- function(r) ifelse(r %in% MAIN, "main", "secondary")
  # recall, BA, macro-F1 (4 classes) and the collapsed comparison (3 classes)
  bt <- boot_ba(L, match(truth, CLASSES), cell, boot, 4L, seed = 2027L)
  rec <- merge(recall_rows(L, truth, cell), bt, by = "rule", sort = FALSE)
  rec$set <- rset(rec$rule); rec$role <- rule_role(rec$rule)
  wcsv(rec, "2b-recall.csv")
  wcsv(confusion_rows(L, truth), "2b-confusion.csv")
  truth3 <- unname(COLLAPSED[truth])
  bt3 <- boot_ba(L, match(truth3, CLASSES3), cell, boot, 3L, collapse = TRUE, seed = 2028L)
  rec3 <- merge(recall_rows(L, truth3, cell, CLASSES3, collapse = TRUE), bt3, by = "rule", sort = FALSE)
  rec3$set <- rset(rec3$rule); rec3$role <- rule_role(rec3$rule)
  wcsv(rec3, "2b-collapsed-recall.csv")
  wcsv(confusion_rows(L, truth3, CLASSES3, collapse = TRUE), "2b-collapsed-confusion.csv")
  # metadata-silent scenarios: no prospective content, so every rule works from accuracy alone
  silent <- info$scenario %in% c("M", "M_scope", "S1", "D1", "D2")
  r_s <- recall_rows(L[silent, ], truth[silent], cell[silent], c("maturing", "stagnant", "degenerative"))
  r_s$subset <- "metadata-silent (M, M_scope, S1, D1, D2)"
  wcsv(r_s, "2b-metadata-silent.csv")
  # by founder level (the weakly identified contrast is imprecise-founder M versus S1)
  byf <- do.call(rbind, lapply(c("precise", "imprecise"), function(fl) {
    j <- info$founder == fl
    x <- recall_rows(L[j, ], truth[j], cell[j]); x$founder <- fl; x
  }))
  wcsv(byf, "2b-by-founder.csv")
  weak <- do.call(rbind, lapply(colnames(L), function(r) do.call(rbind, lapply(c("precise", "imprecise"), function(fl) {
    m <- info$scenario == "M" & info$founder == fl; s1 <- info$scenario == "S1" & info$founder == fl
    a <- cell_rate(L[m, r] == match("maturing", LABELS), cell[m]); b <- cell_rate(L[s1, r] == match("stagnant", LABELS), cell[s1])
    data.frame(rule = r, founder = fl, M_labelled_maturing = a[["rate"]], M_mcse = a[["mcse"]],
               S1_labelled_stagnant = b[["rate"]], S1_mcse = b[["mcse"]], contrast_recall = (a[["rate"]] + b[["rate"]]) / 2)
  }))))
  wcsv(weak, "2b-weak-contrast-M-S1.csv")
  # false-positive rates by factor level: label k given truth != k
  fp <- do.call(rbind, lapply(colnames(L), function(r) do.call(rbind, lapply(CLASSES, function(k) {
    i <- truth != k
    do.call(rbind, lapply(c("scenario", FACTORS_2B), function(f) do.call(rbind, lapply(split(which(i), info[[f]][i]), function(ix) {
      x <- cell_rate(L[ix, r] == match(k, LABELS), cell[ix])
      data.frame(rule = r, false_label = k, factor = f, level = as.character(info[[f]][ix[1]]), rate = x[["rate"]], mcse = x[["mcse"]])
    }))))
  }))))
  fp$set <- rset(fp$rule)
  wcsv(fp, "2b-false-positives.csv")
  # realized latent truth: manipulation check and secondary truth
  la <- do.call(rbind, lapply(c("absolute", "calibrated"), function(v) {
    lt <- if (v == "absolute") info$latent_abs else info$latent_cal
    do.call(rbind, lapply(split(seq_len(nrow(info)), list(info$scenario, info$founder), drop = TRUE), function(ix) {
      tb <- table(factor(lt[ix], c(CLASSES, "indeterminate"))) / length(ix)
      data.frame(truth_version = v, scenario = info$scenario[ix[1]], founder = info$founder[ix[1]],
                 intended = truth[ix[1]], agreement = mean(lt[ix] == truth[ix]), t(c(tb)))
    }))
  }))
  wcsv(la, "2b-latent-agreement.csv")
  rr <- do.call(rbind, lapply(c("absolute", "calibrated"), function(v) {
    lt <- if (v == "absolute") info$latent_abs else info$latent_cal
    j <- lt != "indeterminate"
    x <- recall_rows(L[j, MAIN], lt[j], cell[j]); x$truth_version <- v; x$share_determinate <- mean(j); x
  }))
  wcsv(rr, "2b-recall-realized-truth.csv")
  # revision tests: S2 lateral revisions (type I error), P1 improvements (power), D2 accommodations
  rv <- do.call(rbind, lapply(c("S2", "P1", "D2", "P3"), function(sc) do.call(rbind, lapply(c("relation", "sample"), function(cl) {
    j <- info$scenario == sc
    t <- if (cl == "relation") info$rev_t_relation[j] else info$rev_t_sample[j]
    G <- if (cl == "relation") info$rev_G[j] else info$rev_G_sample[j]
    rz <- abs(t) > stats::qnorm(.975); rt <- abs(t) > ifelse(G > 1, stats::qt(.975, pmax(1, G - 1)), NA)
    do.call(rbind, lapply(c("all", sort(unique(info$overlap[j]))), function(ov) {
      k <- if (ov == "all") rep(TRUE, sum(j)) else info$overlap[j] == as.numeric(ov)
      a <- cell_rate(rz[k] %in% TRUE, cell[j][k]); b <- cell_rate(rt[k] %in% TRUE, cell[j][k])
      data.frame(scenario = sc, role = c(S2 = "type I error", P1 = "power", D2 = "accommodation", P3 = "anticipation")[[sc]],
                 cluster = cl, overlap = ov, reject_normal = a[["rate"]], reject_t = b[["rate"]], mcse = b[["mcse"]],
                 median_clusters = stats::median(G[k]))
    }))
  }))))
  wcsv(rv, "2b-revision-tests.csv")
  # critique A: rank reversals across magnitudes within matched factor combinations
  combo <- interaction(info[c("founder", "precision", "tau", "late_freq", "overlap")], drop = TRUE)
  mg <- do.call(rbind, lapply(list(c("stagnant", "S1|S2"), c("degenerative", "D1|D2|D3")), function(pr) {
    do.call(rbind, lapply(c("meta_none_hq_mean", "study_hq_mean", "study_crps_mean", "study_skill_crps"), function(ms) {
      sgn <- if (ms == "study_crps_mean") -1 else 1   # CRPS: lower ranks higher
      a <- t(vapply(levels(combo), function(cb) {
        w <- info$magnitude == "large" & grepl(paste0("^(", pr[2], ")$"), info$scenario) & combo == cb
        b <- info$magnitude == "small" & info$truth == "progressive" & combo == cb
        auc(sgn * info[[ms]][w], sgn * info[[ms]][b])
      }, c(auc = 0, se = 0)))
      data.frame(comparison = sprintf("large-magnitude %s vs small-magnitude progressive", pr[1]), measure = ms,
                 p_ranks_worse_program_higher = mean(a[, "auc"], na.rm = TRUE),
                 mcse = sqrt(sum(a[, "se"]^2, na.rm = TRUE)) / sum(!is.na(a[, "auc"])), combinations = sum(!is.na(a[, "auc"])))
    }))
  }))
  wcsv(mg, "2b-magnitude-rank-reversal.csv")
  scale_tab <- do.call(rbind, lapply(split(seq_len(nrow(info)), list(info$scenario, info$tau, info$precision), drop = TRUE), function(ix) {
    data.frame(scenario = info$scenario[ix[1]], tau = info$tau[ix[1]], precision = info$precision[ix[1]],
               t(vapply(c("study_crps_mean", "study_mean_z2", "study_skill_crps", "study_hq_mean"), function(ms) cell_mean(info[[ms]][ix], cell[ix]), c(mean = 0, mcse = 0))))
  }))
  wcsv(scale_tab, "2b-crps-scale.csv")
  cal_tab <- do.call(rbind, lapply(split(seq_len(nrow(info)), info$scenario), function(ix) {
    v <- vapply(c("study_coverage", "study_mean_z", "study_mean_z2", "study_skill_crps", "meta_none_coverage",
                  "meta_none_mean_z", "meta_none_mean_z2", "meta_none_skill_crps", "latent_cross_share"),
                function(ms) cell_mean(info[[ms]][ix], cell[ix])[["mean"]], 1)
    data.frame(scenario = info$scenario[ix[1]], t(v))
  }))
  wcsv(cal_tab, "2b-calibration.csv")
  zc <- aggregate(latent_cross_share ~ scenario + magnitude, info, mean)
  wcsv(zc, "2b-zero-crossing.csv")
  main_tab <- rec[rec$set == "main", ]
  if (show) print(main_tab[, c("rule", "class", "recall", "recall_mcse", "balanced_accuracy", "ba_mcse", "macro_f1")], digits = 3, row.names = FALSE)
  rm(Fe, Fm, Fc, Fcm); invisible(gc())
}

# ------------------------------------------------------------------ Study 2b, held-out scenarios
if ("2bh" %in% names(man$cells)) {
  cat("\n== Study 2b, held-out scenarios\n")
  if (!full) {
    cat("not tabulated: held-out scenarios are reported only from the confirmatory run\n")
  } else {
    parts <- read_study("2bh", extract_2b)
    stop_if_problems()
    hi <- bind_parts(parts, "info"); HL <- bind_parts(parts, "L"); hFe <- bind_parts(parts, "Fe"); hFm <- bind_parts(parts, "Fm")
    rm(parts)
    if (!exists("th_cal")) { th_cal <- AC_APRIORI; th_meta <- AC_APRIORI }
    HL <- cbind(HL, ac_bias_tuned = lab_code(rule_ac(hFe, th_bias, "bias")),
                ac_calibration_tuned = lab_code(rule_ac(hFe, th_cal, "calibration")),
                ac_meta_tuned = lab_code(rule_ac(hFm, th_meta, "bias")))
    hb <- boot_ba(HL, match(hi$truth, CLASSES), hi$cell, boot, 4L, seed = 2029L)
    hr <- merge(recall_rows(HL, hi$truth, hi$cell), hb, by = "rule", sort = FALSE); hr$role <- rule_role(hr$rule)
    wcsv(hr, "2bh-recall.csv")
    wcsv(confusion_rows(HL, hi$truth), "2bh-confusion.csv")
    hr3 <- recall_rows(HL, unname(COLLAPSED[hi$truth]), hi$cell, CLASSES3, collapse = TRUE); hr3$role <- rule_role(hr3$rule)
    wcsv(hr3, "2bh-collapsed-recall.csv")
    hla <- do.call(rbind, lapply(split(seq_len(nrow(hi)), list(hi$scenario, hi$founder), drop = TRUE), function(ix)
      data.frame(scenario = hi$scenario[ix[1]], founder = hi$founder[ix[1]], intended = hi$truth[ix[1]],
                 agreement_absolute = mean(hi$latent_abs[ix] == hi$truth[ix]),
                 agreement_calibrated = mean(hi$latent_cal[ix] == hi$truth[ix]))))
    wcsv(hla, "2bh-latent-agreement.csv")
  }
}

# ------------------------------------------------------------------ Study 2a
if ("2a" %in% names(man$cells)) {
  cat("\n== Study 2a\n")
  parts <- read_study("2a", function(x) extract_2a(x, th_bias))
  stop_if_problems()
  g <- grid_2a()
  S <- merge(bind_parts(parts, "summary"), g, by = "cell")
  P <- merge(bind_parts(parts, "periods"), g, by = "cell")
  LB <- merge(bind_parts(parts, "labels"), g, by = "cell")
  rm(parts)
  f2a <- c("founder", "scope", "precision", "overlap", "late_freq")
  rows <- list()
  for (sp in split(S, list(S$scenario, S$level, S$measure), drop = TRUE)) {
    add <- function(f, lv, d) {
      a <- agg_cells(d)
      r <- data.frame(truth = sp$scenario[1], level = sp$level[1], measure = sp$measure[1], factor = f, factor_level = lv,
                      mean = a[["mean"]], mcse = a[["mcse"]], cells = a[["cells"]], stringsAsFactors = FALSE)
      r$excess_over_null <- if (startsWith(r$measure, "decline")) r$mean - .5 else NA_real_
      rows[[length(rows) + 1L]] <<- r
    }
    add("all", "all", sp)
    for (f in f2a) for (lv in unique(sp[[f]])) add(f, as.character(lv), sp[sp[[f]] == lv, ])
  }
  dec <- do.call(rbind, rows)
  # empirical null of the decline indicators: constant truth, no artefact (precise founder,
  # core scope, constant precision, no overlap)
  ref <- S[S$scenario == "constant" & S$founder == "precise" & S$scope == "core" & S$precision == "constant" & S$overlap == 0, ]
  nulls <- do.call(rbind, lapply(split(ref, list(ref$level, ref$measure), drop = TRUE), function(d)
    data.frame(level = d$level[1], measure = d$measure[1], reference_mean = agg_cells(d)[["mean"]], reference_mcse = agg_cells(d)[["mcse"]])))
  dec <- merge(dec, nulls, by = c("level", "measure"), all.x = TRUE)
  dec$label <- ifelse(dec$truth == "constant", "false maturation (constant accuracy)", "direction check (drift)")
  wcsv(dec[order(dec$truth, dec$measure, dec$level, dec$factor, dec$factor_level), ], "2a-decline.csv")
  head_tab <- dec[dec$truth == "constant" & dec$factor %in% c("founder") &
                    dec$measure %in% c("decline", "diff", "decline_within", "diff_within", "decline_checkpoint", "v12_maturing", "founder_share"), ]
  wcsv(head_tab, "2a-headline.csv")
  per <- do.call(rbind, lapply(split(P, list(P$scenario, P$precision, P$scope, P$level, P$measure, P$period), drop = TRUE), function(d) {
    a <- agg_cells(d)
    data.frame(truth = d$scenario[1], precision = d$precision[1], scope = d$scope[1], level = d$level[1],
               measure = d$measure[1], period = d$period[1], mean = a[["mean"]], mcse = a[["mcse"]])
  }))
  wcsv(per[order(per$truth, per$precision, per$scope, per$level, per$measure, per$period), ], "2a-periods.csv")
  man_tab <- per[per$measure %in% c("checkpoint_se", "zone") & per$truth == "constant", ]
  man_tab <- aggregate(mean ~ precision + level + measure + period, man_tab, mean)
  wcsv(man_tab, "2a-manipulation-check.csv")
  lab <- do.call(rbind, lapply(split(LB, list(LB$rule, LB$scenario, LB$founder, LB$label), drop = TRUE), function(d)
    data.frame(rule = d$rule[1], truth = d$scenario[1], founder = d$founder[1], label = d$label[1], rate = mean(d$rate),
               mcse = sqrt(sum(d$rate * (1 - d$rate) / d$n)) / nrow(d))))
  wcsv(lab, "2a-labels.csv")
  if (show) print(head_tab[head_tab$measure %in% c("decline", "decline_within") & head_tab$level %in% c("none", "source", "first_seen"),
                 c("measure", "level", "factor_level", "mean", "excess_over_null", "mcse")], digits = 3, row.names = FALSE)
}

# ------------------------------------------------------------------ Study 2c
if ("2c" %in% names(man$cells)) {
  cat("\n== Study 2c\n")
  parts <- read_study("2c", function(x) {
    X <- x$eval
    stats <- grep("_t$", colnames(X), value = TRUE)
    do.call(rbind, lapply(stats, function(s) {
      G <- X[, sub("_t$", "_G", s)]
      crit <- ifelse(G > 1, stats::qt(.975, pmax(1, G - 1)), NA)
      rz <- abs(X[, s]) > stats::qnorm(.975); rt <- abs(X[, s]) > crit
      data.frame(x$cell[c("cell", "revision", "overlap", "relations", "mas")], statistic = s,
                 level = sub("_.*$", "", s), gain = sub("^(meta|study)_(.*)_(row|source|relation|sample)_t$", "\\2", s),
                 cluster = sub("^.*_(row|source|relation|sample)_t$", "\\1", s),
                 reject_normal = mean(rz, na.rm = TRUE), reject_t = mean(rt, na.rm = TRUE),
                 n = sum(!is.na(rt)), mean_gain = mean(X[, if (grepl("^meta", s)) "meta_mean_crps_gain" else "study_mean_crps_gain"]),
                 stringsAsFactors = FALSE)
    }))
  })
  stop_if_problems()
  R2 <- do.call(rbind, parts)
  wcsv(R2, "2c-rejection.csv")
  sm <- do.call(rbind, lapply(split(R2, list(R2$revision, R2$overlap, R2$level, R2$gain, R2$cluster), drop = TRUE), function(d)
    data.frame(revision = d$revision[1], role = if (d$revision[1] == "lateral") "type I error" else "power",
               overlap = d$overlap[1], level = d$level[1], gain = d$gain[1], cluster = d$cluster[1],
               reject_normal = mean(d$reject_normal), reject_t = mean(d$reject_t),
               mcse = sqrt(sum(d$reject_t * (1 - d$reject_t) / d$n)) / nrow(d), cells = nrow(d))))
  wcsv(sm, "2c-summary.csv")
  if (show) print(sm[sm$gain == "crps_gain" & sm$revision == "lateral", c("overlap", "level", "cluster", "reject_normal", "reject_t", "mcse")],
        digits = 3, row.names = FALSE)
}

# ------------------------------------------------------------------ reviews arm
# Supplementary analysis (SUPPLEMENT-REVIEWS-ARM.md). Invariant failures and qtp_progress()
# errors make the report refuse; the rejection tables are the arm's validation outcomes.
# Rates at alpha = .05; MC SEs are clustered by program (rv2b: pairs of one program share
# samples) or by replicate (rv2c).
RV_ALPHA <- .05
# scenarios whose mean effects are stable and whose samples are unbiased: the stable-effect
# null of the review checkpoints holds (amendment, section 3.5); the others drift (P3, D1,
# D2) or have inflated founding samples (S1)
RV_NULL_SCENARIOS <- c("M", "M_scope", "P1", "P2", "S2", "D3")
rv_rate <- function(rej, unit) {
  ok <- !is.na(rej)
  rej <- as.numeric(rej[ok]); unit <- unit[ok]
  n <- length(rej)
  if (!n) return(c(rate = NA_real_, mcse = NA_real_, tests = 0, units = 0))
  r <- mean(rej)
  g <- length(unique(unit))
  dev <- rowsum(rej - r, unit)
  c(rate = r, mcse = if (g > 1) sqrt(g / (g - 1) * sum(dev^2)) / n else NA_real_, tests = n, units = g)
}
# Size of the draw-based test p_stable <= alpha under the null with D draws: its p-value is
# 2 (1 + m) / (D + 1) for the smaller tail count m, so it rejects when m <= alpha (D + 1) / 2 - 1
# (0 for D < 2 / alpha - 1; .0392 for 50 draws, .0498 for 200).
rv_size <- function(D) max(0, 2 * (floor(RV_ALPHA / 2 * (D + 1) - 1 + 1e-9) + 1) / (D + 1))
rv_table <- function(d, by, tests) {
  grp <- split(d, d[by], drop = TRUE)
  do.call(rbind, lapply(grp, function(x) do.call(rbind, lapply(tests, function(t) {
    v <- rv_rate(x[[t]] <= RV_ALPHA + 1e-12, x$unit)
    cbind(x[1, by, drop = FALSE], test = t, rate = v[["rate"]], mcse = v[["mcse"]],
          size_under_null = if (startsWith(t, "p_stable")) rv_size(cfg$reviews_draws) else RV_ALPHA,
          tests = v[["tests"]], units = v[["units"]])
  }))))
}
for (s in intersect(c("rv2b", "rv2c"), names(man$cells))) {
  cat("\n== reviews arm", s, "(supplementary)\n")
  parts <- read_study(s, function(x) {
    cl <- x$cell
    if (s == "rv2b") {
      ag <- as.data.frame(x$agreement)
      ag$failed <- vapply(seq_len(nrow(ag)), function(i) paste(reviews_failures(unlist(ag[i, ])), collapse = ";"), "")
      ok <- !vapply(x$progress, inherits, TRUE, "qtp_progress_error")
      tag <- function(tb, b) if (NROW(tb)) cbind(scenario = cl$scenario, founder = cl$founder, magnitude = cl$magnitude,
                                                precision = cl$precision, tau = cl$tau, overlap = cl$overlap,
                                                late_freq = cl$late_freq, cell = cl$cell, program = b,
                                                unit = paste(cl$cell, b), tb, stringsAsFactors = FALSE)
      pairs <- do.call(rbind, lapply(which(ok), function(b) { q <- x$progress[[b]]$pairs
        tag(q[q$block == "reviews", c("relation", "review_a", "review_b", "n", "crps_gain_p", "p_stable_crps", "p_stable_log", "change_p")], b) }))
      chk <- do.call(rbind, lapply(which(ok), function(b) { q <- x$progress[[b]]$reviews
        tag(q[q$kind == "review" & q$n > 0, c("relation", "review_id", "n", "p_stable_crps", "p_stable_log")], b) }))
      rel <- do.call(rbind, lapply(which(ok), function(b) tag(x$progress[[b]]$relations[c("relation", "pairs", "n", "p_stable_crps", "p_stable_log")], b)))
      list(agreement = data.frame(cell = cl$cell, scenario = cl$scenario, program = seq_len(nrow(ag)), ag,
                                  progress_error = !ok, stringsAsFactors = FALSE),
           pairs = pairs, checkpoints = chk, relations = rel)
    } else {
      ok <- !vapply(x$reviews, inherits, TRUE, "qtp_progress_error")
      pairs <- do.call(rbind, lapply(which(ok), function(b) { q <- x$reviews[[b]]$pairs
        q <- q[q$block == "theory", c("relation", "n", "crps_gain", "crps_gain_p", "log_gain_p", "p_stable_crps")]
        cbind(revision = cl$revision, overlap = cl$overlap, relations = cl$relations, mas = cl$mas, cell = cl$cell,
              replicate = b, unit = paste(cl$cell, b), q, stringsAsFactors = FALSE) }))
      list(agreement = data.frame(cell = cl$cell, revision = cl$revision, replicate = seq_along(x$reviews), progress_error = !ok,
                                  check = vapply(x$reviews, function(r) if (inherits(r, "qtp_progress_error")) NA_real_ else r$check, 1)),
           pairs = pairs)
    }
  })
  stop_if_problems()  # files missing or malformed: nothing is written
  # The agreement table is written first, so that a refusal can be inspected; every
  # problem is then queued, and the report stops before writing any rejection table.
  rvt <- do.call(rbind, lapply(parts, `[[`, "agreement"))
  wcsv(rvt, paste0(s, "-agreement.csv"))
  if (any(rvt$progress_error)) problems <- c(problems, sprintf("%s: qtp_progress() failed in %d programs", s, sum(rvt$progress_error)))
  if (s == "rv2b") {
    nb <- sum(rvt$failed != "", na.rm = TRUE)
    if (nb) problems <- c(problems, sprintf("rv2b: invariants failed in %d programs (%s)", nb, paste(unique(rvt$failed[rvt$failed != ""]), collapse = ", ")))
    cat(sprintf("programs %d; rows compared with the fallback %d (max diff %.2g); brute-force reference rows %d (max diff %.2g); theory rows %d (max diff %.2g); reviews-only rows %d; failed invariants %d; qtp_progress errors %d\n",
                nrow(rvt), sum(rvt$rv_both), max(rvt$rv_ref_maxdiff), sum(rvt$rv_bf_rows), max(rvt$rv_bf_maxdiff),
                sum(rvt$rv_theory_rows), max(rvt$rv_theory_maxdiff), sum(rvt$rv_reviews_only), nb, sum(rvt$progress_error)))
    stop_if_problems()
    P <- do.call(rbind, lapply(parts, `[[`, "pairs")); C <- do.call(rbind, lapply(parts, `[[`, "checkpoints"))
    Rl <- do.call(rbind, lapply(parts, `[[`, "relations"))
    for (nm in c("P", "C", "Rl")) { d <- get(nm); d$null <- ifelse(d$scenario %in% RV_NULL_SCENARIOS, "stable (null holds)", "not stable"); assign(nm, d) }
    tests_p <- c("p_stable_crps", "p_stable_log", "change_p", "crps_gain_p")
    tests_c <- c("p_stable_crps", "p_stable_log")
    rj <- rbind(cbind(level = "review pair (successive)", rv_table(P, c("null", "scenario"), tests_p)),
                cbind(level = "review pair (successive)", scenario = "all null scenarios", rv_table(P[P$null == "stable (null holds)", ], "null", tests_p)),
                cbind(level = "checkpoint vs reference", rv_table(C, c("null", "scenario"), tests_c)),
                cbind(level = "checkpoint vs reference", scenario = "all null scenarios", rv_table(C[C$null == "stable (null holds)", ], "null", tests_c)),
                cbind(level = "relation (pooled pairs)", rv_table(Rl, c("null", "scenario"), tests_c)),
                cbind(level = "relation (pooled pairs)", scenario = "all null scenarios", rv_table(Rl[Rl$null == "stable (null holds)", ], "null", tests_c)))
    rownames(rj) <- NULL
    wcsv(rj, "rv2b-rejection.csv")
    # null rates per factor level, for every comparison of R1 and R3 (column `comparison`;
    # `level` is the factor's level)
    nul_by_factor <- function(d, comparison, tests) {
      nul <- d[d$null == "stable (null holds)", ]
      do.call(rbind, lapply(c("founder", "magnitude", "precision", "tau", "late_freq", "overlap"), function(f) {
        nul$level <- as.character(nul[[f]])
        cbind(comparison = comparison, factor = f, rv_table(nul, c("null", "level"), tests))
      }))
    }
    bf <- rbind(nul_by_factor(P, "review pair (successive)", tests_p),
                nul_by_factor(C, "checkpoint vs reference", tests_c),
                nul_by_factor(Rl, "relation (pooled pairs)", tests_c))
    rownames(bf) <- NULL
    wcsv(bf, "rv2b-rejection-null-by-factor.csv")
    print(rj[rj$test %in% c("p_stable_crps", "change_p") & rj$level == "review pair (successive)", c("scenario", "test", "rate", "mcse", "size_under_null", "tests", "units")],
          digits = 3, row.names = FALSE)
  } else {
    if (any(!(rvt$check <= 1e-9), na.rm = TRUE))
      problems <- c(problems, sprintf("rv2c: qtp_progress()' conditional test differs from its direct recomputation in %d replicates (max %.3g)",
                                      sum(rvt$check > 1e-9, na.rm = TRUE), max(rvt$check, na.rm = TRUE)))
    cat(sprintf("replicates %d; max |qtp_progress - direct recomputation| %.2g; qtp_progress errors %d\n",
                nrow(rvt), max(rvt$check, na.rm = TRUE), sum(rvt$progress_error)))
    P <- do.call(rbind, lapply(parts, `[[`, "pairs"))
    # Two SE-0 theory values: the stable-effect null is a single point, so the package
    # must give no p-value (SUPPLEMENT-REVIEWS-ARM.md, sections 3.2 and 7).
    if (any(!is.na(P$p_stable_crps)))
      problems <- c(problems, sprintf("rv2c: p_stable_crps is not NA for %d SE-0 theory pairs",
                                      sum(!is.na(P$p_stable_crps))))
    stop_if_problems()
    P$role <- ifelse(P$revision == "lateral", "type I error", "power")
    tests <- c("crps_gain_p", "log_gain_p", "p_stable_crps")
    # R5 reports power by relations and by checkpoints per relation (mas), so both margins
    # are tabulated.
    rj <- rbind(cbind(rv_table(P, c("role", "revision"), tests), overlap = "all", relations = "all", mas = "all"),
                cbind(rv_table(P, c("role", "revision", "overlap"), tests), relations = "all", mas = "all"),
                cbind(rv_table(P, c("role", "revision", "relations"), tests), overlap = "all", mas = "all"),
                cbind(rv_table(P, c("role", "revision", "mas"), tests), overlap = "all", relations = "all"))
    rj <- rj[c("role", "revision", "overlap", "relations", "mas", "test", "rate", "mcse", "size_under_null", "tests", "units")]
    rownames(rj) <- NULL
    wcsv(rj, "rv2c-rejection.csv")
    wcsv(rv_table(P, c("role", "revision", "overlap", "relations", "mas", "cell"), tests), "rv2c-rejection-by-cell.csv")
    print(rj[rj$overlap == "all" & rj$relations == "all" & rj$mas == "all", ], digits = 3, row.names = FALSE)
  }
}

# ------------------------------------------------------------------ validation, warnings, timing
ri <- do.call(rbind, runinfo)
val <- do.call(rbind, lapply(split(ri, ri$study), function(d) data.frame(study = d$study[1], cells = nrow(d),
  programs = sum(d$B), package_programs = sum(d$pkg), max_abs_package_minus_fast = max(d$eq_maxdiff, na.rm = FALSE),
  warnings = sum(d$warnings), warnings_per_program = sum(d$warnings) / sum(d$B), worker_hours = sum(d$seconds) / 3600)))
val$ns_fingerprint <- man$key$ns_fingerprint; val$git_sha <- man$key$git_sha; val$pinned <- isTRUE(man$provenance$pinned)
wcsv(val, "validation.csv")
expected_w <- c("retrodictions", "excluded by holdout", "own founding source", "Bayes factor favouring delta",
                "fewer than two independent sources",
                # reviews arm (qtp_reviews()): the last checkpoints have no later samples, the
                # first samples of a relation have no earlier ones, and small relations can
                # have tau estimated 0
                "have no sample that can be scored", "have no comparable cumulative reference",
                "tau was estimated as",
                # qtp_reviews(): late checkpoints are scored on few samples (one paper each)
                "conditional standard errors are unreliable")
if (length(warncat)) {
  wc <- aggregate(count ~ study + category, do.call(rbind, warncat), sum)
  wc$expected <- vapply(wc$category, function(k) any(vapply(expected_w, grepl, TRUE, x = k, fixed = TRUE)), TRUE)
  wcsv(wc, "warnings.csv")
  if (any(!wc$expected)) cat("NOTE: unexpected warning categories; see tables/warnings.csv\n")
}
# Projection of the full run from this run's measured per-program times (same machine load).
fe <- new.env(); sys.source(file.path(here, "config", "full.R"), envir = fe); fsz <- fe$cfg$sizes
# config/full.R fixes 400 evaluation programs per 2b cell (amendment, section 7); the other
# size is projected for comparison.
alt_B <- if (fsz$`2b`[["B_eval"]] == 800) 400L else 800L
proj <- do.call(rbind, lapply(split(ri, ri$study), function(d) {
  s <- d$study[1]
  if (s %in% c("rv2b", "rv2c")) {
    # supplementary reviews arm: whole-cell seconds per program (generation, fallback fit,
    # qtp_reviews(), qtp_progress() with this run's draws)
    pp <- d$seconds / d$B
    return(data.frame(study = sprintf("%s (supplementary; %d draws in this run, %d in full)", s,
                                      as.integer(cfg$reviews_draws), as.integer(fe$cfg$reviews_draws)),
                      measured_cells = nrow(d), fast_s_per_program = mean(pp), package_s_per_program = NA_real_,
                      worker_hours_full = mean(pp) * fsz[[s]][["B_eval"]] * length(study_grid(s)$cell) / 3600))
  }
  if (!s %in% c("2a", "2b", "2c")) return(NULL)
  # package path: the first program of a cell runs every equivalence check, the others do not
  fast_pp <- d$fast / d$B
  chk <- ifelse(d$pkg > 0, d$package_check, 0)
  nochk <- ifelse(d$pkg > 1, d$package / pmax(1, d$pkg - 1), chk)
  n_cells <- length(study_grid(s)$cell)
  per_cell <- function(Bf, pf) mean(Bf * fast_pp + ifelse(pf > 0, chk + (pf - 1) * nochk, 0)) * n_cells
  r <- data.frame(study = s, measured_cells = nrow(d), fast_s_per_program = mean(fast_pp), package_s_per_program = mean(nochk),
                  worker_hours_full = per_cell(fsz[[s]][["B_eval"]] + fsz[[s]][["B_cal"]], fsz[[s]][["pkg"]]) / 3600)
  if (s == "2b") {
    r <- rbind(r, transform(r, study = sprintf("2b (%d evaluation programs)", alt_B), worker_hours_full = per_cell(alt_B + fsz$`2b`[["B_cal"]], fsz$`2b`[["pkg"]]) / 3600),
               transform(r, study = "2bh (held-out, 384 cells; 2b per-program times)",
                         worker_hours_full = mean(fsz$`2bh`[["B_eval"]] * fast_pp + chk + (fsz$`2bh`[["pkg"]] - 1) * nochk) * 384 / 3600))
  }
  r
}))
if (!is.null(proj)) {
  proj$wall_hours_10_workers <- proj$worker_hours_full / 10
  wcsv(proj, "timing-projection.csv")
  core <- proj$study %in% c("2a", "2b", "2c", "2bh (held-out, 384 cells; 2b per-program times)")
  core4 <- proj$study %in% c("2a", sprintf("2b (%d evaluation programs)", alt_B), "2c", "2bh (held-out, 384 cells; 2b per-program times)")
  if (all(c("2a", "2b", "2c") %in% proj$study))
    cat(sprintf("\nprojected full run on 10 workers at this run's per-program times: %.1f h as configured (%d evaluation programs per 2b cell); %.1f h with %d\n",
                sum(proj$wall_hours_10_workers[core]), as.integer(fsz$`2b`[["B_eval"]]),
                sum(proj$wall_hours_10_workers[core4]), alt_B))
  rvp <- startsWith(proj$study, "rv2")
  if (any(rvp))
    cat(sprintf("\nprojected supplementary reviews run (config/full.R sizes) on 10 workers: %.2f h (%s); draws scale the qtp_progress() share\n",
                sum(proj$wall_hours_10_workers[rvp]),
                paste(sprintf("%s %.2f h", sub(" .*", "", proj$study[rvp]), proj$wall_hours_10_workers[rvp]), collapse = ", ")))
  if (identical(cfg$name, "check"))
    cat("(not a usable projection: the check run puts every program on both engines in a few small cells; use the smoke run's)\n")
}

# ------------------------------------------------------------------ figures
if (exists("rec")) {
  png(file.path(fig, "2b-recall.png"), width = 1100, height = 640, res = 115)
  par(mar = c(4.5, 10, 3, 1))
  v <- rec[rec$set == "main", ]
  rules <- MAIN; cls <- CLASSES; cols <- c("#245779", "#be5827", "#5b8c3a", "#7a4f9a")
  plot(NA, xlim = c(0, 100), ylim = c(.5, length(rules) + .5), yaxt = "n", xlab = "Correctly classified programs (%)", ylab = "",
       main = "Study 2b: recovery of the generative classes (equal cell weights, 95% MC intervals)", bty = "n", cex.main = .9)
  axis(2, at = length(rules):1, labels = rules, las = 1, cex.axis = .8)
  for (k in seq_along(cls)) {
    w <- v[v$class == cls[k], ]; y <- length(rules) + 1 - match(w$rule, rules) + (k - 2.5) * .15
    points(100 * w$recall, y, pch = 15 + k, col = cols[k]); segments(100 * (w$recall - 1.96 * w$recall_mcse), y, 100 * (w$recall + 1.96 * w$recall_mcse), y, col = cols[k])
  }
  legend("bottomright", legend = cls, col = cols, pch = 16:19, bty = "n", cex = .8)
  invisible(dev.off())
}
if (exists("dec")) {
  png(file.path(fig, "2a-false-decline.png"), width = 1100, height = 560, res = 115)
  par(mar = c(4.5, 12, 3, 1))
  d <- dec[dec$truth == "constant" & dec$factor == "founder" & dec$measure %in% c("decline", "decline_within"), ]
  d$key <- paste(d$level, d$measure)
  keys <- unique(d$key); fl <- c("precise", "imprecise", "inflated"); cols <- c("#245779", "#be5827", "#5b8c3a")
  plot(NA, xlim = c(-.55, .55), ylim = c(.5, length(keys) + .5), yaxt = "n", xlab = "Decline rate minus .5 (null rate)", ylab = "",
       main = "Study 2a, constant accuracy: excess 'decline' of per-test HQ by founder", bty = "n", cex.main = .9)
  axis(2, at = seq_along(keys), labels = keys, las = 1, cex.axis = .75); abline(v = 0, lty = 2)
  for (k in seq_along(fl)) { w <- d[d$factor_level == fl[k], ]; y <- match(w$key, keys) + (k - 2) * .2
    points(w$excess_over_null, y, pch = 16, col = cols[k]); segments(w$excess_over_null - 1.96 * w$mcse, y, w$excess_over_null + 1.96 * w$mcse, y, col = cols[k]) }
  legend("bottomright", legend = fl, col = cols, pch = 16, bty = "n", cex = .8)
  invisible(dev.off())
}
if (exists("sm")) {
  png(file.path(fig, "2c-type1.png"), width = 1000, height = 560, res = 115)
  par(mar = c(4.5, 4.5, 3, 1))
  d <- sm[sm$gain == "crps_gain" & sm$revision == "lateral", ]
  d$key <- paste(d$level, d$cluster)
  keys <- unique(d$key); ov <- sort(unique(d$overlap)); cols <- c("#245779", "#be5827", "#5b8c3a")
  plot(NA, xlim = c(.5, length(keys) + .5), ylim = c(0, max(.2, d$reject_t + .02, na.rm = TRUE)), xaxt = "n", xlab = "", ylab = "Rejection rate (t on G - 1 df)",
       main = "Study 2c: type I error of lateral-revision tests by clustering and overlap", bty = "n", cex.main = .9)
  axis(1, at = seq_along(keys), labels = keys, cex.axis = .75); abline(h = .05, lty = 2)
  for (k in seq_along(ov)) { w <- d[d$overlap == ov[k], ]; x <- match(w$key, keys) + (k - 2) * .15
    points(x, w$reject_t, pch = 16, col = cols[k]); segments(x, w$reject_t - 1.96 * w$mcse, x, w$reject_t + 1.96 * w$mcse, col = cols[k]) }
  legend("topright", legend = paste("overlap", ov), col = cols, pch = 16, bty = "n", cex = .8)
  invisible(dev.off())
}

writeLines(c(capture.output(str(man$provenance)), "", capture.output(sessionInfo())), file.path(tab, "provenance-and-session.txt"))
cat(sprintf("\nreport finished in %.1f min: tables in %s, figures in %s\n", (proc.time()[[3]] - t_report) / 60, tab, fig))
