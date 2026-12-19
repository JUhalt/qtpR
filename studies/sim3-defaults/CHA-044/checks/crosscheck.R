# CHA-044: independent cross-check of one exact cell and one simulated cell of the pilot.
# Shares no code with run.R. The only package functions used are chk_coverage() and
# chk_verdict(), which are what is being tested.
# Rscript checks/crosscheck.R <repo> <pilot folder>
a <- commandArgs(TRUE)
repo <- if (length(a) >= 1L) a[1L] else "C:/qtpR-sim/freeze/sim3-2026-12-18/pkg"
pilot <- if (length(a) >= 2L) a[2L] else "C:/qtpR-sim/work/2026-12-11/defaults/CHA-044/pilot"
suppressMessages(pkgload::load_all(repo, quiet = TRUE))
cells <- utils::read.csv(file.path(pilot, "cells.csv"), stringsAsFactors = FALSE)
cov_p <- .025; q50 <- stats::qnorm(.75); q95 <- stats::qnorm(.975)
n <- 20L; r2 <- .5; r <- sqrt(r2)
fails <- 0L
cmp <- function(what, mine, theirs, tol) {
  ok <- is.finite(mine) && is.finite(theirs) && abs(mine - theirs) <= tol
  if (!ok) fails <<- fails + 1L
  cat(sprintf("  %-44s independent %.8f  run.R %.8f  diff %9.2e  (tol %.1e) %s\n", what, mine, theirs, mine - theirs, tol,
              if (ok) "ok" else "DIFFERENT"))
}

## ---------------------------------------------------------------- A. exact cells: n = 20, r^2 = .5
# Every count pair (x50, x95): p-values and verdicts from the package, on a z vector with those counts.
pairs <- expand.grid(x50 = 0:n, x95 = 0:n); pairs <- pairs[pairs$x50 <= pairs$x95, ]
pv <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) {
  z <- c(rep(0, pairs$x50[i]), rep(1, pairs$x95[i] - pairs$x50[i]), rep(5, n - pairs$x95[i]))
  cv <- chk_coverage(z, rep("g", n), "x", sd = rep(1, n), shared_sd = rep(r, n), shared = rep("g", n))
  stopifnot(cv$n == n, round(cv$cov50 * n) == pairs$x50[i], round(cv$cov95 * n) == pairs$x95[i], abs(cv$shared_r2 - r2) < 1e-12)
  data.frame(pn50 = cv$p_narrow50, pw50 = cv$p_wide50, pn95 = cv$p_narrow95,
             vD = chk_verdict(cv, cov_p), nB = chk_verdict(cv, cov_p / 2) == "too narrow", stringsAsFactors = FALSE)
}))
# Probability of a count pair when the predictive SD is understated by the factor lambda:
# z_i = lambda (sqrt(1 - r^2) e_i - r c). Given c the three cells are multinomial; c is
# integrated out with stats::integrate() (adaptive, not the fixed grid of run.R).
pair_prob <- function(x50, x95, lambda) {
  f <- function(cc) vapply(cc, function(c1) {
    inside <- function(t) stats::pnorm((t / lambda + r * c1) / sqrt(1 - r2)) - stats::pnorm((-t / lambda + r * c1) / sqrt(1 - r2))
    p1 <- inside(q50); p12 <- inside(q95)
    stats::dmultinom(c(x50, x95 - x50, n - x95), prob = c(p1, max(p12 - p1, 0), max(1 - p12, 0)) + 1e-300) * stats::dnorm(c1)
  }, 0)
  stats::integrate(f, -9, 9, rel.tol = 1e-11, abs.tol = 1e-14, subdivisions = 2000L)$value
}
P0 <- mapply(pair_prob, pairs$x50, pairs$x95, MoreArgs = list(lambda = 1))
P1 <- mapply(pair_prob, pairs$x50, pairs$x95, MoreArgs = list(lambda = 1 / .6))
stopifnot(abs(sum(P0) - 1) < 1e-8, abs(sum(P1) - 1) < 1e-8)
minp <- pmin(pv$pn50, pv$pn95)
pJ <- vapply(seq_along(minp), function(i) sum(P0[minp <= minp[i] * (1 + 1e-9)]), 0)   # joint-count test
nar <- list(D = pv$vD == "too narrow", B = pv$nB, J = pJ < cov_p)
stopifnot(identical(nar$D, minp < cov_p), identical(nar$B, minp < cov_p / 2),
          identical(pv$vD == "too wide", !nar$D & pv$pw50 < cov_p))
row0 <- cells[cells$arm == "exact" & cells$n == n & abs(cells$loading - r2) < 1e-9 & cells$scenario == "null", ]
row1 <- cells[cells$arm == "exact" & cells$n == n & abs(cells$loading - r2) < 1e-9 & cells$scenario == "narrow_167", ]
stopifnot(nrow(row0) == 1L, nrow(row1) == 1L)
cat(sprintf("A. Exact arm, one group, n = %d, loading r^2 = %.2f (cells %d and %d)\n", n, r2, row0$cell, row1$cell))
for (P in c("D", "B", "J")) {
  wid <- !nar[[P]] & pv$pw50 < cov_p
  cmp(sprintf("null, P(too narrow), %s", P), sum(P0[nar[[P]]]), row0[[paste0("ex_null_narrow_", P)]], 1e-7)
  cmp(sprintf("null, P(too wide), %s", P), sum(P0[wid]), row0[[paste0("ex_null_wide_", P)]], 1e-7)
  cmp(sprintf("lambda 1/.6, P(too narrow), %s", P), sum(P1[nar[[P]]]), row1[[paste0("ex_alt_correct_", P)]], 1e-7)
}

## ---------------------------------------------------------------- B. simulated cell: equal, n = 20, G = 20, r^2 = .5, null
# Plain Monte Carlo: every group of every program goes through chk_coverage() and chk_verdict();
# Holm by stats::p.adjust(). 600 programs (12,000 group verdicts), own seed.
G <- 20L; R <- 600L
rowS <- cells[cells$arm == "sim" & cells$layout == "equal" & cells$n %in% n & cells$G %in% G &
                abs(cells$loading - r2) < 1e-9 & cells$scenario == "null", ]
stopifnot(nrow(rowS) == 1L)
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(20261218)
grp <- rep(sprintf("g%02d", seq_len(G)), each = n)
res <- t(vapply(seq_len(R), function(k) {
  shared <- rep(stats::rnorm(G), each = n)
  z <- sqrt(1 - r2) * stats::rnorm(G * n) - r * shared
  cv <- chk_coverage(z, grp, "x", sd = rep(1, G * n), shared_sd = rep(r, G * n), shared = grp)
  v <- chk_verdict(cv, cov_p)
  pn <- pmin(cv$p_narrow50, cv$p_narrow95)
  warnD <- v == "too narrow" & cv$n >= 10
  warnB <- pn < cov_p / 2 & cv$n >= 10
  c(g_narrow_D = mean(v == "too narrow"), g_wide_D = mean(v == "too wide"), g_narrow_B = mean(pn < cov_p / 2),
    any_narrow_warn_D = any(warnD), any_wide_warn_D = any(v == "too wide" & cv$n >= 10),
    any_narrow_warn_D_holm = any(warnD & stats::p.adjust(pn, "holm") < cov_p),
    any_narrow_warn_B = any(warnB),
    any_narrow_warn_B_holm = any(warnB & stats::p.adjust(pmin(1, 2 * pn), "holm") < cov_p))
}, numeric(8)))
est <- colMeans(res); se <- apply(res, 2L, stats::sd) / sqrt(R)
cat(sprintf("\nB. Simulated cell %d: equal layout, n = %d, G = %d, loading r^2 = %.2f, null; %d independent programs\n",
            rowS$cell, n, G, r2, R))
cat("   Agreement rule: within 4 Monte Carlo SE (the convention of studies/sim2-validation, PROTOCOL-AMENDMENT.md section 8).\n")
cmpS <- function(what, mine, se_mine, theirs, se_theirs, exact = NA) {
  d <- mine - theirs; s <- sqrt(se_mine^2 + se_theirs^2)
  ok <- abs(d) <= 4 * s && (is.na(exact) || abs(mine - exact) <= 4 * se_mine)
  if (!ok) fails <<- fails + 1L
  cat(sprintf("  %-34s independent %.4f (SE %.4f)  run.R pilot %.4f (SE %.4f)  exact %s  %s\n", what, mine, se_mine, theirs, se_theirs,
              if (is.na(exact)) "   -  " else sprintf("%.4f", exact), if (ok) "ok" else "DIFFERENT"))
}
g <- function(col) rowS[[col]]
cmpS("per-group too narrow, D", est[["g_narrow_D"]], se[["g_narrow_D"]], g("g_null_narrow_D"), g("g_null_narrow_D_mcse"), g("ex_null_narrow_D"))
cmpS("per-group too wide, D", est[["g_wide_D"]], se[["g_wide_D"]], g("g_null_wide_D"), g("g_null_wide_D_mcse"), g("ex_null_wide_D"))
cmpS("per-group too narrow, B", est[["g_narrow_B"]], se[["g_narrow_B"]], g("g_null_narrow_B"), g("g_null_narrow_B_mcse"), g("ex_null_narrow_B"))
cmpS(">= 1 false narrow warning, D", est[["any_narrow_warn_D"]], se[["any_narrow_warn_D"]], g("p_null_narrow_warn_D_none"),
     g("p_null_narrow_warn_D_none_mcse"), g("ex_p_narrow_warn_D_none"))
cmpS(">= 1 false wide warning, D", est[["any_wide_warn_D"]], se[["any_wide_warn_D"]], g("p_null_wide_warn_D_none"),
     g("p_null_wide_warn_D_none_mcse"), g("ex_p_wide_warn_D_none"))
cmpS("same, narrow, D with Holm cap", est[["any_narrow_warn_D_holm"]], se[["any_narrow_warn_D_holm"]], g("p_null_narrow_warn_D_H1"),
     g("p_null_narrow_warn_D_H1_mcse"))
cmpS(">= 1 false narrow warning, B", est[["any_narrow_warn_B"]], se[["any_narrow_warn_B"]], g("p_null_narrow_warn_B_none"),
     g("p_null_narrow_warn_B_none_mcse"), g("ex_p_narrow_warn_B_none"))
cmpS("same, narrow, B with Holm cap", est[["any_narrow_warn_B_holm"]], se[["any_narrow_warn_B_holm"]], g("p_null_narrow_warn_B_H1"),
     g("p_null_narrow_warn_B_H1_mcse"))
cat(if (fails) sprintf("\n%d COMPARISONS DIFFER\n", fails) else "\nall comparisons agree\n")
quit(save = "no", status = if (fails) 1L else 0L)
