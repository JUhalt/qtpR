#!/usr/bin/env Rscript
# =====================================================================================
# CHB-016. Independent cross-check of two cells (protocol.md, step 6 of the task).
#
#   Rscript crosscheck.R [--out=<output folder of run.R>] [--mode=pilot|full] [--max=N]
#
# Recomputes cells 2 (REG-F, tau .10) and 3 (REG-X, tau .10) WITHOUT the package and
# without run.R: the layout, the seed scheme, the data, DerSimonian-Laird, Paule-Mandel
# and leave-one-out tau, the predictive scores, the reference forecast, skill, the CR2
# standard errors (clustered by source and, for the paired differences, also by relation), the
# change in coverage in whole rows, the five current triggers, the replacement sign rule, and the
# cell's percentiles and warning rates. It then compares them with the per-program numbers of
# <out>/cells/cell_0X.rds and with the cell's row of <out>/cells.csv.
#
# It prints agreement only (largest absolute differences, counts of disagreements):
# no rate and no percentile is printed. Base R and the parallel package (for the
# L'Ecuyer stream functions); the package qtpR is not loaded.
# =====================================================================================
args <- commandArgs(TRUE)
opt <- function(name, default) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[1L]) else default
}
out <- opt("out", "C:/qtpR-sim/work/2026-12-11/defaults/CHB-016/pilot2")
mode <- opt("mode", "pilot")
max_programs <- as.integer(opt("max", "200"))          # programs recomputed per cell (the first ones)
base_seed <- c(full = 1601601L, pilot = 9901601L)[[mode]]   # protocol 10

# ---- the regular layout (protocol 3.3): 9 relations, k rows each, SE ~ U(.02, .08) drawn once
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
set.seed(1)
ks <- c(4, 5, 6, 8, 10, 15, 20, 30, 50)
se <- unlist(lapply(ks, function(k) runif(k, .02, .08)))
rel <- rep(seq_along(ks), ks)
pos <- unlist(lapply(ks, seq_len))          # year = 2000 + pos
n <- length(se)
mu <- .3; tau_true <- .1
u0 <- 0.04745640                             # protocol 3.3, tau = .10

# ---- estimators, written out
dl_tau2 <- function(y, v) {
  w <- 1 / v
  ybar <- sum(w * y) / sum(w)
  max(0, (sum(w * (y - ybar)^2) - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w)))
}
pm_tau2 <- function(y, v) {                  # Paule-Mandel: generalized Q equals k - 1
  qg <- function(t2) { w <- 1 / (v + t2); sum(w * (y - sum(w * y) / sum(w))^2) - (length(y) - 1) }
  if (qg(0) <= 0) return(0)
  hi <- 1
  while (qg(hi) > 0) hi <- 2 * hi
  uniroot(qg, c(0, hi), tol = 1e-14)$root
}
crps_norm <- function(y, m, s) { z <- (y - m) / s; s * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi)) }
# CR2 standard error and Satterthwaite df of a mean, from the matrix definition
# (Bell & McCaffrey adjustment A_c = (I - H_cc)^(-1/2) for the intercept-only model).
cr2 <- function(x, cluster) {
  nn <- length(x); e <- x - mean(x)
  cl <- split(seq_len(nn), cluster)
  adj <- vapply(cl, function(i) {
    H <- matrix(1 / nn, length(i), length(i))
    ev <- eigen(diag(length(i)) - H, symmetric = TRUE)
    A <- ev$vectors %*% diag(1 / sqrt(ev$values), length(i)) %*% t(ev$vectors)
    sum(A %*% e[i])
  }, numeric(1))
  v <- sum(adj^2) / nn^2
  # Satterthwaite df: (sum of eigenvalues)^2 / (sum of squared eigenvalues) of G' (I - H) G,
  # G with columns g_c = (I - H) restricted to cluster c applied to A_c 1 / nn
  G <- vapply(cl, function(i) {
    a <- rep(0, nn); a[i] <- 1 / sqrt(1 - length(i) / nn) / nn       # A_c 1 = 1 / sqrt(1 - p_c)
    a - mean(a)                                                       # (I - H) a
  }, numeric(nn))
  lam <- eigen(crossprod(G), symmetric = TRUE, only.values = TRUE)$values
  c(mean = mean(x), se = sqrt(v), df = sum(lam)^2 / sum(lam^2))
}
excludes0 <- function(x, cluster) { a <- cr2(x, cluster); abs(a[["mean"]]) > qt(.975, a[["df"]]) * a[["se"]] }

# ---- scores of one data set under per-row tau t (length n)
score <- function(y, delta, csd2, t, scored) {
  sd_c <- sqrt(se^2 + csd2 + t^2)
  z <- (y - delta) / sd_c
  crps <- crps_norm(y, delta, sd_c); ls <- dnorm(y, delta, sd_c, log = TRUE)
  ref_crps <- ref_ls <- rep(NA_real_, n)
  for (i in which(pos >= 2)) {
    p <- which(rel == rel[i] & pos < pos[i])
    w <- 1 / (se[p]^2 + t[i]^2)
    m <- sum(w * y[p]) / sum(w); s <- sqrt(se[i]^2 + 1 / sum(w) + t[i]^2)
    ref_crps[i] <- crps_norm(y[i], m, s); ref_ls[i] <- dnorm(y[i], m, s, log = TRUE)
  }
  list(cov = abs(z) <= qnorm(.975), skc = ref_crps - crps, skl = ls - ref_ls)
}

one_cell <- function(cell, commitment) {
  f <- readRDS(file.path(out, "cells", sprintf("cell_%02d.rds", cell)))
  N <- min(nrow(f$num), max_programs)
  # seed scheme (protocol 10): stream `cell` of the base seed, substream r for replication r
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(base_seed)
  s <- .Random.seed
  for (i in seq_len(cell)) s <- parallel::nextRNGStream(s)
  mine <- matrix(NA_real_, N, 0)
  res <- vector("list", N)
  data_equal <- TRUE
  for (r in seq_len(N)) {
    assign(".Random.seed", s, envir = globalenv())
    u <- rnorm(n); e <- rnorm(n)
    y <- mu + tau_true * u + se * e
    if (commitment == "F") {
      first <- match(rel, rel)                       # first row of the relation = founding row
      delta <- y[first]; csd_fix <- se[first]^2; share <- 1
      scored <- pos >= 2
    } else {
      dr <- mu + u0 * rnorm(length(ks))
      delta <- dr[rel]; csd_fix <- rep(u0^2, n); share <- 0
      scored <- rep(TRUE, n)
    }
    skill <- pos >= 2
    if (r <= length(f$examples))
      data_equal <- data_equal && isTRUE(all.equal(f$examples[[r]]$data$estimate, y, tolerance = 1e-14)) &&
        isTRUE(all.equal(f$examples[[r]]$data$delta, delta, tolerance = 1e-14))
    idx <- split(seq_len(n), rel)
    t_dl <- sqrt(vapply(idx, function(i) dl_tau2(y[i], se[i]^2), 1))[rel]
    t_pm <- sqrt(vapply(idx, function(i) pm_tau2(y[i], se[i]^2), 1))[rel]
    t_loo <- t_dl
    for (i in which(scored)) { o <- setdiff(idx[[rel[i]]], i); t_loo[i] <- sqrt(dl_tau2(y[o], se[o]^2)) }
    sc <- lapply(list(fit = t_dl, pm = t_pm, loo = t_loo), function(t) score(y, delta, csd_fix + share * t^2, t, scored))
    cl <- seq_len(n)                                 # one row per source
    b <- sc$fit
    v <- c(cov_fit = mean(b$cov[scored]), skc_fit = mean(b$skc[skill]), skl_fit = mean(b$skl[skill]),
           se_c = cr2(b$skc[skill], cl[skill])[["se"]], se_l = cr2(b$skl[skill], cl[skill])[["se"]])
    ex_fit <- c(c = excludes0(b$skc[skill], cl[skill]), l = excludes0(b$skl[skill], cl[skill]))
    for (m in c("pm", "loo")) {
      a <- sc[[m]]
      d <- c(mean(a$cov[scored]) - v[["cov_fit"]], mean(a$skc[skill]) - v[["skc_fit"]], mean(a$skl[skill]) - v[["skl_fit"]])
      sp <- c(cr2(a$skc[skill] - b$skc[skill], cl[skill])[["se"]], cr2(a$skl[skill] - b$skl[skill], cl[skill])[["se"]])
      # added after the reviews: rows changed (a whole number), the paired SE of the coverage change, and the
      # paired SEs clustered by relation
      dcv <- as.numeric(a$cov[scored]) - as.numeric(b$cov[scored])
      extra <- c(sum(a$cov[scored]) - sum(b$cov[scored]), cr2(dcv, cl[scored])[["se"]], cr2(dcv, rel[scored])[["se"]],
                 cr2(a$skc[skill] - b$skc[skill], rel[skill])[["se"]], cr2(a$skl[skill] - b$skl[skill], rel[skill])[["se"]])
      ex <- c(c = excludes0(a$skc[skill], cl[skill]), l = excludes0(a$skl[skill], cl[skill]))
      sgn <- c(sign(mean(a$skc[skill])) != sign(v[["skc_fit"]]), sign(mean(a$skl[skill])) != sign(v[["skl_fit"]]))
      mag <- c(abs(d[1]) > .05, abs(d[2]) > 1 * v[["se_c"]], abs(d[3]) > 1 * v[["se_l"]])
      new_sign <- (sgn[1] && xor(ex_fit[["c"]], ex[["c"]])) || (sgn[2] && xor(ex_fit[["l"]], ex[["l"]]))
      w <- c(d, sp, extra, any(mag) || any(sgn), any(mag) || new_sign, new_sign)
      names(w) <- paste0(c("dcov", "dskc", "dskl", "sepd_c", "sepd_l", "drows", "sepd_cov", "sepr_cov", "sepr_c", "sepr_l",
                           "warn", "cs", "newsign"), "_", m)
      v <- c(v, w)
    }
    res[[r]] <- v
    s <- parallel::nextRNGSubStream(s)
  }
  mine <- do.call(rbind, res)
  theirs <- f$num[seq_len(N), , drop = FALSE]
  shared <- intersect(colnames(mine), colnames(theirs))      # everything but cs_* and newsign_*
  cont <- setdiff(shared, c("warn_pm", "warn_loo"))
  cat(sprintf("cell %d (%s): %d programs recomputed; generated data equal to the %d stored example data sets: %s\n",
              cell, f$cell$label, N, length(f$examples), data_equal))
  cat(sprintf("  per-program statistics (%d columns: %s)\n    largest absolute difference: %.2e; largest relative difference: %.2e\n",
              length(cont), paste(cont, collapse = ", "), max(abs(mine[, cont] - theirs[, cont])),
              max(abs(mine[, cont] - theirs[, cont]) / pmax(abs(theirs[, cont]), 1e-12))))
  cat(sprintf("  the package's verdict (warning or ok) against the independent current rule: %d disagreement(s) for PM, %d for LOO\n",
              sum(mine[, "warn_pm"] != theirs[, "warn_pm"]), sum(mine[, "warn_loo"] != theirs[, "warn_loo"])))
  # ---- the cell's row of cells.csv, when all its programs were recomputed
  csv <- file.path(out, "cells.csv")
  if (N == nrow(f$num) && file.exists(csv)) {
    x <- read.csv(csv, stringsAsFactors = FALSE); x <- x[x$cell == cell, ]
    cal <- seq_len(N) <= N %/% 2
    q1 <- function(v, p) sort(v)[ceiling(p * length(v) - 1e-9)]     # inverse empirical distribution function
    ratio <- function(a, b) ifelse(a == 0, 0, abs(a) / b)
    cmp <- numeric()
    for (m in c("pm", "loo")) {
      g <- function(k) mine[, paste0(k, "_", m)]
      cmp <- c(cmp,
        cs = mean(g("cs")) - x[[paste0("cs_warn_", m)]], cur = mean(g("warn")) - x[[paste0("cur_warn_", m)]],
        new_sign = mean(g("newsign")) - x[[paste0("new_sign_", m)]],
        cs_mcse = sqrt(mean(g("cs")) * (1 - mean(g("cs"))) / N) - x[[paste0("cs_warn_", m, "_mcse")]],
        q95_dcov = q1((abs(g("drows")) / sum(scored))[cal], .95) - x[[paste0("q95_dcov_", m)]],
        q95_dcov_rows = q1(abs(g("drows"))[cal], .95) - x[[paste0("q95_dcov_rows_", m)]],
        q95_crps = q1(ratio(g("dskc"), g("sepd_c"))[cal], .95) - x[[paste0("q95_tpd_crps_", m)]],
        q95_log = q1(ratio(g("dskl"), g("sepd_l"))[cal], .95) - x[[paste0("q95_tpd_log_", m)]],
        qB_dcov = q1((abs(g("drows")) / sum(scored))[cal], 1 - .05 / 3) - x[[paste0("qB_dcov_", m)]],
        q95_tpr_crps = q1(ratio(g("dskc"), g("sepr_c"))[cal], .95) - x[[paste0("q95_tpr_crps_", m)]],
        q95_tpd_cov = q1(ratio(g("drows") / sum(scored), g("sepd_cov"))[cal], .95) - x[[paste0("q95_tpd_cov_", m)]],
        qB_crps = q1(ratio(g("dskc"), g("sepd_c"))[cal], 1 - .05 / 3) - x[[paste0("qB_tpd_crps_", m)]],
        qB_log = q1(ratio(g("dskl"), g("sepd_l"))[cal], 1 - .05 / 3) - x[[paste0("qB_tpd_log_", m)]])
    }
    cat(sprintf("  cells.csv row (CS rate and its MC SE, CUR rate, replacement-sign rate, 95th and 98.33rd calibration-half percentiles,\n    PM and LOO: %d numbers): largest absolute difference %.2e\n",
                length(cmp), max(abs(cmp))))
  } else cat("  cells.csv row not compared (not all programs of the cell were recomputed, or no cells.csv)\n")
  invisible(max(abs(mine[, cont] - theirs[, cont])))
}
d2 <- one_cell(2L, "F")
d3 <- one_cell(3L, "X")
cat(if (max(d2, d3) < 1e-6) "CROSS-CHECK PASSED (per-program statistics agree to 1e-6)\n" else "CROSS-CHECK FAILED\n")
