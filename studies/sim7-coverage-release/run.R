# sim7-coverage-release. The CHA-044 test of the coverage verdict rule of qtp_check(), with the
# groups of the release sheet and the current package code: exact computation and simulation.
# Protocol: protocol.md in this folder (sections are cited below as "P3", "P5", ...). This file
# is a copy of studies/sim3-defaults/CHA-044/run.R; protocol.md, "Differences from CHA-044",
# lists every change.
#
# Rscript run.R [--repo=<package source>] --out=<output folder> --mode=pilot|full|pins [--cores=N]
#               [--only=<cell ids, comma separated>] [--reseed=<cell ids, comma separated>]
#
# --repo defaults to the repository that holds this file (two folders up). --out may instead be
# given by the environment variable QTPR_SIM7_OUT. --mode=pins computes the pinned values below
# from --repo (sheet md5, package stamp, scored rows, groups, tested groups and their sizes),
# prints them with the pins and writes nothing else; it is how the pins were computed.
# Reads from the repository at run time (P10): the package code (pkgload::load_all, without the
# test helpers); through the loaded package, its bundled data inst/extdata/tpb.csv (P3); and,
# for the identity of the run, DESCRIPTION, the md5 sums of DESCRIPTION, NAMESPACE, every file
# under R/ and data/, and inst/extdata/tpb.csv, and the git commit and status (read-only git
# calls). Nothing else. Sourcing this file defines the functions without running anything.
# Pins (K$tpb_md5, K$pkg_stamp, K$tpb_rows, K$tpb_groups, K$tpb_tested, K$tpb_ref_tested): the
# run stops before anything is loaded unless the md5 of inst/extdata/tpb.csv of --repo and the
# "pkg:" part of the code stamp equal the values of the repository at commit 1d9a567;
# tpb_layouts() checks the md5 of the sheet it actually reads again, and stops unless the fit
# gives the pinned scored rows, groups, and tested groups with their sizes. No option overrides
# a pin.
# --only=<ids> computes those cells of the mode's design alone (same numbers as in a whole
# run, because every cell has its own random-number stream).
# --reseed=<ids> is the pre-set path after a failed consistency gate with no code error (P7,
# step 0): it recomputes those finished simulated cells once with the second seed base and
# keeps the first results under cells/seed1/.
# Writes only under --out:
#   cells/cell_NNNNN.rds  one file per finished cell (a rerun skips finished cells that carry
#                         the same code stamp, mode, replications and seed base)
#   tables/<stamp>/       the p-value tables of each group type, computed once per code stamp
#                         before the cells and read by every cell that has the type
#   cells.csv             one row per cell, written when every cell of the mode is finished
#   timing.csv            the run-time columns of the same cells (kept apart, so that the md5
#                         sum of cells.csv identifies the numbers of a run)
#   tables_timing.csv     the run time of each group type's tables
#   manifest.txt          two blocks per invocation: "started" (at once) and "ended"
#   package_md5.txt       md5 sum and path of every package file that was hashed
#   sessionInfo.txt
# Two invocations must not write to the same output folder at the same time.
# Exit status: 0 when every requested cell finished, 1 otherwise.

## ------------------------------------------------------------------ constants (P3-P5, P10)
K <- list(
  cov_p = .025, cov_min_n = 5L, cov_warn_n = 10L,      # package defaults, asserted at start
  q50 = stats::qnorm(.75), q95 = stats::qnorm(.975),
  loadings = c(0, .25, .50, .64, .80),                 # r^2 (P4)
  lam = c(null = 1, narrow_125 = 1.25, narrow_167 = 1 / .6, wide_080 = .8, wide_060 = .6),
  alt_share = .2,                                      # share of tested groups miscalibrated (mixed)
  exact_n = 5:100, sim_n = c(5L, 10L, 20L, 50L, 100L), sim_G = c(5L, 20L, 50L),
  # Pins of the release sheet (P3), computed by --mode=pins on the repository at commit 1d9a567:
  # the tested groups (n >= cov_min_n) of the two TPB layouts with their sizes, largest first
  # (ties in label order), the scored rows and the groups of each layout.
  tpb_tested = c(Att_to_Int = 35L, SN_to_Int = 35L, PBC_to_Int = 33L, Int_to_Beh = 31L, PBC_to_Beh = 19L,
                 SN_to_Beh = 16L, Att_to_Beh = 15L, Att_to_PBC = 13L, Att_to_SN = 12L, SN_to_PBC = 12L,
                 DescNorm_to_Int = 5L, SE_to_Beh = 5L),                                  # commitment
  tpb_ref_tested = c(SN_to_Int = 35L, Att_to_Int = 34L, PBC_to_Int = 33L, Int_to_Beh = 31L, PBC_to_Beh = 19L,
                     SN_to_Beh = 16L, Att_to_Beh = 15L, Att_to_PBC = 13L, Att_to_SN = 12L, SN_to_PBC = 12L,
                     DescNorm_to_Int = 5L, SE_to_Beh = 5L),                              # reference
  tpb_rows = c(tpb_commitment = 267L, tpb_reference = 266L),       # scored rows; rows with skill
  tpb_groups = c(tpb_commitment = 35L, tpb_reference = 35L),       # groups (relations) with such rows
  reps_full = 50000L, reps_pilot = 2000L,              # P10: the pre-set size rule gave 50,000
  seed_full = 4404401L, seed_pilot = 9404401L,         # the second base of --reseed is the base + 1
  chunk_rows = 1e6,                                    # rows simulated per chunk (fixes the chunking)
  direct_groups = 100L,                                # group verdicts recomputed by the direct path
  procs = c("D", "B", "J", "S"), layers = c("none", "H1", "H2"),
  # Pins of the sheet and of the code, computed by --mode=pins on the repository at commit 1d9a567
  # (a checkout with core.autocrlf = true on Windows: R/, DESCRIPTION and NAMESPACE have CRLF line
  # endings). No option overrides them.
  tpb_md5 = "7b26e1ad2c1bf1606216d6fd38805517",        # md5 of inst/extdata/tpb.csv (fit: 267 scored rows)
  pkg_stamp = "24290368ebc596cc54d53ed6ef371a7e")      # "pkg:" part of the code stamp: md5 of package_md5.txt as written
                                                       # by writeLines() on Windows (CRLF); another platform gives another value
K$tpb_sizes <- unname(K$tpb_tested)                    # commitment sizes, n >= 5: the tpbsizes layout draws from these (P3)
K$tpb_ref_sizes <- unname(K$tpb_ref_tested)            # reference sizes, n >= 5
K$nd_pkg <- local({ x <- seq(-7, 7, length.out = 281L); w <- stats::dnorm(x); list(x = x, w = w / sum(w)) })
K$nd_fine <- local({ x <- seq(-8, 8, length.out = 1281L); w <- stats::dnorm(x); list(x = x, w = w / sum(w)) })
# Score weights of procedure S (P5): d log(cell probability) / d lambda at lambda = 1.
K$score <- with(K, c(s_in = -2 * q50 * stats::dnorm(q50) / .5,
                     s_mid = (2 * q50 * stats::dnorm(q50) - 2 * q95 * stats::dnorm(q95)) / .45,
                     s_out = 2 * q95 * stats::dnorm(q95) / .05))

## ------------------------------------------------------------------ design (P4)
design_full <- function(K) {
  sc5 <- c("null", "narrow_125", "narrow_167", "wide_080", "wide_060")
  sc7 <- c(sc5, "mixed_narrow", "mixed_wide")
  ex <- expand.grid(n = K$exact_n, loading = K$loadings, scenario = sc5, stringsAsFactors = FALSE)
  ex <- data.frame(arm = "exact", layout = "single", n = ex$n, G = NA_integer_, loading = ex$loading,
                   scenario = ex$scenario, stringsAsFactors = FALSE)
  eq <- expand.grid(n = K$sim_n, G = K$sim_G, loading = K$loadings, scenario = sc7, stringsAsFactors = FALSE)
  eq <- data.frame(arm = "sim", layout = "equal", n = eq$n, G = eq$G, loading = eq$loading,
                   scenario = eq$scenario, stringsAsFactors = FALSE)
  ts <- expand.grid(G = K$sim_G, loading = K$loadings, scenario = sc7, stringsAsFactors = FALSE)
  ts <- data.frame(arm = "sim", layout = "tpbsizes", n = NA_integer_, G = ts$G, loading = ts$loading,
                   scenario = ts$scenario, stringsAsFactors = FALSE)
  tp <- expand.grid(layout = c("tpb_commitment", "tpb_reference"), scenario = sc7, stringsAsFactors = FALSE)
  Gtpb <- c(tpb_commitment = length(K$tpb_tested), tpb_reference = length(K$tpb_ref_tested))   # 12 and 12
  tp <- data.frame(arm = "sim", layout = tp$layout, n = NA_integer_, G = unname(Gtpb[tp$layout]), loading = NA_real_,
                   scenario = tp$scenario, stringsAsFactors = FALSE)
  d <- rbind(ex, eq, ts, tp)
  d$cell <- seq_len(nrow(d))
  d$reps <- ifelse(d$arm == "sim", K$reps_full, 0L)
  d[c("cell", "arm", "layout", "n", "G", "loading", "scenario", "reps")]
}

# The pilot: a few cells of the full grid (same cell ids), 2,000 programs each. Its only
# purposes are to exercise every code path and to time it (P10).
design_pilot <- function(K) {
  d <- design_full(K)
  is <- function(layout, n, G, loading, scenario)
    d$layout == layout & (is.na(n) | d$n %in% n) & (is.na(G) | d$G %in% G) &
    (is.na(loading) | (!is.na(d$loading) & abs(d$loading - loading) < 1e-9)) & d$scenario == scenario
  keep <- (d$arm == "exact" & d$n %in% c(5L, 10L, 20L, 50L, 100L) & d$loading %in% c(0, .5) & d$scenario == "null") |
    (d$arm == "exact" & d$n %in% c(5L, 20L, 50L) & d$loading == .5 & d$scenario == "narrow_167") |
    is("equal", 5L, 5L, 0, "null") | is("equal", 10L, 50L, .64, "narrow_125") |
    is("equal", 20L, 20L, .5, "null") | is("equal", 20L, 20L, .5, "mixed_narrow") |
    is("equal", 50L, 5L, .25, "wide_060") | is("equal", 100L, 5L, 0, "mixed_wide") |
    is("equal", 100L, 50L, 0, "null") | is("equal", 50L, 20L, .8, "wide_080") |
    is("tpbsizes", NA, 20L, .5, "null") | is("tpbsizes", NA, 50L, .8, "mixed_narrow") |
    is("tpbsizes", NA, 5L, 0, "narrow_167") |
    is("tpb_commitment", NA, NA, NA, "null") | is("tpb_reference", NA, NA, NA, "mixed_narrow")
  d <- d[keep, , drop = FALSE]
  d$reps <- ifelse(d$arm == "sim", K$reps_pilot, 0L)
  d
}

scen_info <- function(scenario, K) {
  mixed <- grepl("^mixed_", scenario)
  dir <- if (scenario == "null") 0L else if (grepl("narrow", scenario)) 1L else -1L
  lam <- if (mixed) (if (dir > 0L) 1 / .6 else .6) else K$lam[[scenario]]
  list(mixed = mixed, dir = dir, lam = lam, all_alt = dir != 0L && !mixed)
}

## ------------------------------------------------------------------ joint distribution of (x50, x95)
# Independent of the package's chk_count_dist(): the joint null (lambda = 1) or alternative
# distribution of a = #{|z| <= q50} and m = #{q50 < |z| <= q95} for rows
# z_i = lambda (sqrt(1 - r_i^2) e_i - r_i c_b), by quadrature over each block's shared error c_b.

# Probabilities of the three cells for one row with loading r, given shared errors x.
cell_probs <- function(r, t50, t95, x) {
  own <- max(sqrt(1 - r^2), 1e-12)
  u <- r * x
  p1 <- stats::pnorm((t50 + u) / own) - stats::pnorm((-t50 + u) / own)
  p2 <- (stats::pnorm((t95 + u) / own) - stats::pnorm((t50 + u) / own)) +
    (stats::pnorm((-t50 + u) / own) - stats::pnorm((-t95 + u) / own))
  p3 <- stats::pnorm((-t95 + u) / own) + stats::pnorm(-(t95 + u) / own)
  list(p1 = p1, p2 = p2, p3 = p3)
}

# One block whose m rows have the same loading: a trinomial mixture. Returns P[a + 1, mm + 1].
block_homog <- function(m, r, t50, t95, nd) {
  if (r == 0) nd <- list(x = 0, w = 1)
  pr <- cell_probs(r, t50, t95, nd$x)
  a <- rep.int(0:m, (m + 1L):1L)
  mm <- sequence((m + 1L):1L) - 1L
  o <- m - a - mm
  lc <- lgamma(m + 1) - lgamma(a + 1) - lgamma(mm + 1) - lgamma(o + 1)
  l1 <- log(pmax(pr$p1, 1e-300)); l2 <- log(pmax(pr$p2, 1e-300)); l3 <- log(pmax(pr$p3, 1e-300))
  out <- numeric(length(a))
  for (ch in split(seq_along(nd$x), ceiling(seq_along(nd$x) / 128)))
    out <- out + as.vector(exp(lc + outer(a, l1[ch]) + outer(mm, l2[ch]) + outer(o, l3[ch])) %*% nd$w[ch])
  P <- matrix(0, m + 1L, m + 1L)
  P[cbind(a + 1L, mm + 1L)] <- out
  P
}

# One block with unequal loadings: dynamic program over rows, for every node at once.
block_dp <- function(rr, t50, t95, nd) {
  m <- length(rr); Kn <- length(nd$x)
  A <- array(0, c(Kn, m + 1L, m + 1L))
  A[, 1L, 1L] <- 1
  for (j in seq_len(m)) {
    pr <- cell_probs(rr[j], t50, t95, nd$x)
    B <- A * pr$p3
    old <- A[, 1:j, 1:j, drop = FALSE]
    B[, 2:(j + 1L), 1:j] <- B[, 2:(j + 1L), 1:j, drop = FALSE] + old * pr$p1
    B[, 1:j, 2:(j + 1L)] <- B[, 1:j, 2:(j + 1L), drop = FALSE] + old * pr$p2
    A <- B
  }
  colSums(A * nd$w, dims = 1L)
}

# Convolution of two independent blocks' distributions (both in (a, mm) coordinates).
conv2 <- function(P1, P2) {
  if (length(P1) == 1L) return(P2 * P1[1L])
  if (length(P2) == 1L) return(P1 * P2[1L])
  if (sum(P1 != 0) < sum(P2 != 0)) { tmp <- P1; P1 <- P2; P2 <- tmp }
  n1 <- nrow(P1); n2 <- nrow(P2)
  out <- matrix(0, n1 + n2 - 1L, n1 + n2 - 1L)
  nz <- which(P2 != 0, arr.ind = TRUE)
  for (i in seq_len(nrow(nz))) {
    ra <- nz[i, 1L] - 1L + seq_len(n1); rm <- nz[i, 2L] - 1L + seq_len(n1)
    out[ra, rm] <- out[ra, rm] + P2[nz[i, 1L], nz[i, 2L]] * P1
  }
  out
}

# Joint distribution in (a, b) coordinates: P[a + 1, b + 1], a = x50, b = x95 (zero for a > b).
joint_pmf <- function(r, g, lambda, nd, K) {
  t50 <- K$q50 / lambda; t95 <- K$q95 / lambda
  out <- matrix(1, 1L, 1L)
  for (k in unique(g)) {
    rr <- r[g == k]
    Pb <- if (all(rr == rr[1L])) block_homog(length(rr), rr[1L], t50, t95, nd) else block_dp(rr, t50, t95, nd)
    out <- conv2(out, Pb)
  }
  n <- length(r)
  a <- rep.int(0:n, (n + 1L):1L); mm <- sequence((n + 1L):1L) - 1L
  P <- matrix(0, n + 1L, n + 1L)
  P[cbind(a + 1L, a + mm + 1L)] <- out[cbind(a + 1L, mm + 1L)]
  P
}

## ------------------------------------------------------------------ group types and their tables
# A group type: n rows with loadings r in forecast blocks g, plus the inputs chk_coverage() needs.
htype <- function(n, r2) list(label = sprintf("h_n%d_r%.2f", n, r2), n = as.integer(n), r = rep(sqrt(r2), n),
                              g = rep(1L, n), sd = rep(1, n), shared_sd = rep(sqrt(r2), n), shared = rep("b", n))

# P0(key <= observed key) for every valid count pair, ties included.
tail_table <- function(key, P, valid) {
  v <- which(valid)
  k <- signif(key[v], 12); p <- P[v]
  o <- order(k); ks <- k[o]; cs <- cumsum(p[o])
  run <- cumsum(c(TRUE, ks[-1L] != ks[-length(ks)]))
  last <- !duplicated(run, fromLast = TRUE)
  out <- matrix(NA_real_, nrow(P), ncol(P))
  out[v[o]] <- pmin(1, cs[last][run])
  out
}

# The package's p-values for every count, the narrow p-value of every procedure, and the
# verdict of every valid count pair (P5).
type_tables <- function(tp, K) {
  n <- tp$n; kk <- 0:n
  # chk_coverage() on z vectors that realize x50 = x95 = k, one pseudo-group per k. The
  # p-values depend on z only through the counts, so this tabulates the package's own values.
  lab <- sprintf("k%04d", kk)
  z <- unlist(lapply(kk, function(k) c(rep(0, k), rep(10, n - k))))
  grp <- rep(lab, each = n)
  cv <- chk_coverage(z, grp, "table", rep(tp$sd, n + 1L), rep(tp$shared_sd, n + 1L),
                     paste(grp, rep(tp$shared, n + 1L)))
  stopifnot(nrow(cv) == n + 1L, identical(cv$group, lab), all(cv$n == n),
            all(abs(cv$cov50 * n - kk) < 1e-9), all(abs(cv$cov95 * n - kk) < 1e-9),
            max(abs(cv$shared_r2 - mean(tp$r^2))) < 1e-12)
  pn50 <- cv$p_narrow50; pw50 <- cv$p_wide50; pn95 <- cv$p_narrow95
  P0 <- joint_pmf(tp$r, tp$g, 1, K$nd_pkg, K)
  m50 <- rowSums(P0); m95 <- colSums(P0)
  marg_err <- max(abs(pmin(1, cumsum(m50)) - pn50), abs(pmin(1, rev(cumsum(rev(m50)))) - pw50),
                  abs(pmin(1, cumsum(m95)) - pn95), abs(sum(P0) - 1))
  valid <- outer(kk, kk, "<=")
  pD <- outer(pn50, pn95, pmin); pD[!valid] <- NA_real_
  A <- matrix(kk, n + 1L, n + 1L); B <- t(A)
  Tm <- K$score[["s_in"]] * A + K$score[["s_mid"]] * (B - A) + K$score[["s_out"]] * (n - B)
  pN <- list(D = pD, B = pmin(2 * pD, 1), J = tail_table(pD, P0, valid), S = tail_table(-Tm, P0, valid))
  # The package's chk_verdict() on every valid count pair: at cov_p (the default D) and at
  # cov_p / 2 (the narrow flag of B). The exact values of D and B are sums over these verdicts.
  # The cell stops if they differ from the comparison that the simulation applies.
  ij <- which(valid, arr.ind = TRUE)
  cvp <- data.frame(p_narrow50 = pn50[ij[, 1L]], p_wide50 = pw50[ij[, 1L]], p_narrow95 = pn95[ij[, 2L]])
  vD <- as.vector(chk_verdict(cvp, K$cov_p)); vB <- as.vector(chk_verdict(cvp, K$cov_p / 2))
  own <- ifelse(pD[ij] < K$cov_p, "too narrow", ifelse(pw50[ij[, 1L]] < K$cov_p, "too wide", "ok"))
  if (anyNA(vD) || anyNA(vB) || !identical(vD, own) || !identical(vB == "too narrow", pN$B[ij] < K$cov_p))
    stop("chk_verdict() and the tabulated verdicts differ for group type ", tp$label)
  # The current code's rule (P1) against procedure J as tabulated here: the package's joint null
  # distribution chk_joint_dist(); its joint test p_narrow from chk_coverage() on the
  # pseudo-groups above (x50 = x95 = k); and its verdict chk_verdict_joint() on every valid count
  # pair. The cell stops if they differ.
  P0pkg <- chk_joint_dist(tp$r, tp$g)
  if (!identical(dim(P0pkg), dim(P0)) || max(abs(P0pkg - P0)) > 1e-12)
    stop("chk_joint_dist() and the tabulated joint null distribution differ for group type ", tp$label)
  pj <- pN$J[cbind(kk + 1L, kk + 1L)]
  if (anyNA(cv$p_narrow) || max(abs(cv$p_narrow - pj)) > 1e-12)
    stop("the package's p_narrow and the tabulated joint test differ for group type ", tp$label)
  vJ <- as.vector(chk_verdict_joint(data.frame(p_narrow = pN$J[ij], p_wide50 = pw50[ij[, 1L]]), K$cov_p))
  ownJ <- ifelse(pN$J[ij] < K$cov_p, "too narrow", ifelse(pw50[ij[, 1L]] < K$cov_p, "too wide", "ok"))
  if (anyNA(vJ) || !identical(vJ, ownJ))
    stop("chk_verdict_joint() and the tabulated verdicts of J differ for group type ", tp$label)
  lg <- function(v) { M <- matrix(FALSE, n + 1L, n + 1L); M[ij] <- v; M }
  wide_row <- matrix(pw50 < K$cov_p, n + 1L, n + 1L)           # by row: element [a + 1, b + 1] depends on a
  nar <- list(D = lg(vD == "too narrow"), B = lg(vB == "too narrow"),
              J = valid & pN$J < K$cov_p, S = valid & pN$S < K$cov_p)
  wid <- lapply(nar, function(x) valid & !x & wide_row)
  wid$D <- lg(vD == "too wide")
  list(n = n, pn50 = pn50, pw50 = pw50, pn95 = pn95, P0 = P0, valid = valid, marg_err = marg_err,
       pN = pN, nar = nar, wid = wid, n_pairs = nrow(ij))
}

# Exact verdict probabilities of one group type under scale lambda (truth: the fine quadrature).
# thr: thresholds t at which P(narrow p < t) and P(wide p < t) are also returned (Holm bounds).
type_exact <- function(tp, tb, lambda, K, thr = numeric()) {
  Pf <- joint_pmf(tp$r, tp$g, lambda, K$nd_fine, K)
  Pp <- if (all(tp$r == 0)) Pf else joint_pmf(tp$r, tp$g, lambda, K$nd_pkg, K)
  stopifnot(abs(sum(Pf) - 1) < 1e-9)
  narrow <- wide <- numeric(0); num_err <- 0
  pi_n <- matrix(NA_real_, length(K$procs), length(thr), dimnames = list(K$procs, NULL))
  for (P in K$procs) {
    nar <- tb$nar[[P]]; wid <- tb$wid[[P]]
    narrow[P] <- sum(Pf[nar]); wide[P] <- sum(Pf[wid])
    num_err <- max(num_err, abs(sum(Pp[nar]) - narrow[P]), abs(sum(Pp[wid]) - wide[P]))
    for (j in seq_along(thr)) pi_n[P, j] <- sum(Pf[tb$valid & tb$pN[[P]] < thr[j]])
  }
  m50 <- rowSums(Pf)
  list(narrow = narrow, wide = wide, num_err = num_err, pi_n = pi_n,
       pi_w = vapply(thr, function(t) sum(m50[tb$pw50 < t]), 0))
}

# What a group of this type can reach, whatever its data (P6). "none": the verdict at cov_p.
# "H1": the verdict with a Holm-adjusted p below cov_p when no other group of a family of m is
# rejected before it (its p times m is below cov_p, as holm_rows() computes it). "first": a p
# that Holm can reject at its first step, whether or not the group can warn.
type_attain <- function(tb, P, K, m) {
  pw <- matrix(tb$pw50, nrow(tb$valid), ncol(tb$valid))
  c(narrow_none = any(tb$nar[[P]]), narrow_H1 = any(tb$nar[[P]] & tb$pN[[P]] * m < K$cov_p),
    wide_none = any(tb$wid[[P]]), wide_H1 = any(tb$wid[[P]] & pw * m < K$cov_p),
    narrow_first = any(tb$valid & tb$pN[[P]] * m < K$cov_p), wide_first = any(tb$valid & pw * m < K$cov_p)) + 0
}

# The tables of a group type are the same in every cell that has the type, and they are most
# of a cell's fixed cost. They are computed once, stored under `cache` (a folder that belongs
# to one code stamp) and read by the cells. Without a usable file they are computed in place,
# so a cell alone gives the same numbers.
type_key <- function(layout, tp)
  if (grepl("^tpb_", layout)) paste0(layout, "__", gsub("[^A-Za-z0-9]", "_", tp$label)) else tp$label
cached_table <- function(tp, layout, K, cache = NULL) {
  sig <- list(n = tp$n, r = tp$r, g = tp$g)
  f <- if (is.null(cache)) NULL else file.path(cache, paste0(type_key(layout, tp), ".rds"))
  if (!is.null(f) && file.exists(f)) {
    tb <- tryCatch(readRDS(f), error = function(e) NULL, warning = function(w) NULL)
    if (!is.null(tb) && identical(tb$sig, sig)) return(list(tb = tb, hit = TRUE))
  }
  tb <- type_tables(tp, K); tb$sig <- sig
  if (!is.null(f)) {
    tmp <- paste0(f, ".tmp", Sys.getpid())
    ok <- tryCatch({ saveRDS(tb, tmp); file.rename(tmp, f) }, error = function(e) FALSE, warning = function(w) FALSE)
    if (!isTRUE(ok)) unlink(tmp)                      # another process wrote the same tables first
  }
  list(tb = tb, hit = FALSE)
}

## ------------------------------------------------------------------ layouts (P3)
.cache <- new.env()

# The inputs of chk_coverage() for the bundled TPB fit, rebuilt as check_frame_fit() and
# check_run() build them (R/check.R:795-810, 2229-2233 and 2296-2303 at commit 1d9a567), and
# checked against the coverage table of qtp_check() itself, which the current code completes
# with the joint test's verdict (chk_verdict_joint()) and the Holm-adjusted p-values
# (chk_coverage_holm()). pins = FALSE (--mode=pins only) skips the pins of the fit and returns
# the layouts for printing.
tpb_layouts <- function(K, pins = TRUE) {
  if (pins && !is.null(.cache$tpb)) return(.cache$tpb)
  sheet <- system.file("extdata", "tpb.csv", package = "qtpR")
  sheet_md5 <- if (nzchar(sheet) && file.exists(sheet)) unname(tools::md5sum(sheet)) else "file not found"
  if (pins && !identical(sheet_md5, K$tpb_md5))        # the pin of the TPB sheet; no override
    stop("the TPB sheet read (", sheet, ") has md5 ", sheet_md5, ", not the pinned ", K$tpb_md5,
         ": the TPB layouts would describe another sheet", call. = FALSE)
  tpb <- qtp_read(sheet)
  fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
  d <- fit$rows
  s <- d[d$included & !is.na(d$crps), , drop = FALSE]
  s$.ref_sd <- sqrt(s$se^2 + s$ref_delta_se^2 + s$tau^2)
  s$.ref_z <- (s$estimate - s$ref_delta) / s$.ref_sd
  s$.commitment_sd <- chk_commitment_sd(s)
  sk <- s[!is.na(s$skill_log) & !is.na(s$skill_crps), , drop = FALSE]
  key <- function(...) paste(..., sep = "\r")
  num <- function(x) sprintf("%.15g", x)
  inp <- list(
    tpb_commitment = list(z = s$z, group = s$relation, sd = s$pred_sd, shared_sd = s$.commitment_sd,
                          shared = key(s$relation, num(s$delta))),
    tpb_reference = list(z = sk$.ref_z, group = sk$relation, sd = sk$.ref_sd, shared_sd = sk$ref_delta_se,
                         shared = key(sk$relation, num(sk$ref_delta), num(sk$ref_delta_se))))
  mine <- rbind(with(inp$tpb_commitment, chk_coverage(z, group, "commitment", sd, shared_sd, shared)),
                with(inp$tpb_reference, chk_coverage(z, group, "reference", sd, shared_sd, shared)))
  mine$verdict <- ifelse(mine$n >= K$cov_min_n, chk_verdict_joint(mine, K$cov_p), NA_character_)
  mine <- chk_coverage_holm(mine, K$cov_min_n)
  rownames(mine) <- NULL
  theirs <- suppressWarnings(qtp_check(fit, checks = "calibration", B = 0))$coverage
  if (!isTRUE(all.equal(mine, theirs, tolerance = 0)))
    stop("the rebuilt TPB inputs do not reproduce qtp_check()$coverage; the protocol's TPB layouts are not valid")
  out <- lapply(names(inp), function(nm) {
    x <- inp[[nm]]
    labs <- sort(unique(x$group), method = "radix")
    gi <- match(x$group, labs)
    r <- numeric(length(gi))
    for (j in seq_along(labs)) { i <- which(gi == j); r[i] <- chk_loading(x$sd[i], x$shared_sd[i], x$shared[i]) }
    blk <- match(x$shared, unique(x$shared))
    stopifnot(all(tapply(gi, blk, function(v) length(unique(v))) == 1L))   # a block lies in one group
    size <- tabulate(gi, length(labs))
    tested <- which(size >= K$cov_min_n)
    types <- lapply(tested, function(j) {
      i <- which(gi == j)
      list(label = labs[j], n = length(i), r = r[i], g = match(x$shared[i], unique(x$shared[i])),
           sd = x$sd[i], shared_sd = x$shared_sd[i], shared = x$shared[i])
    })
    list(kind = "fixed", name = nm, G_all = length(labs), NB = max(blk), Gt = length(tested),
         tpl = list(grp = gi, blk = blk, r = r, group_label = x$group, sd = x$sd,
                    shared_sd = x$shared_sd, shared = x$shared),
         tested_idx = tested, tested_label = labs[tested], tested_type = seq_along(tested), types = types,
         type_n = vapply(types, function(t) t$n, 0L), type_w = rep(1 / length(tested), length(tested)),
         rows_pp = length(gi), mean_r = mean(r), rows = length(gi), scored_groups = length(labs))
  })
  names(out) <- names(inp)
  attr(out, "sheet") <- c(path = sheet, md5 = sheet_md5)
  if (!pins) return(out)
  # The pins of the fit (P3): scored rows and groups of each layout, and the tested groups with
  # their sizes, largest first and ties in label order.
  same <- function(nm, want) {
    l <- out[[nm]]
    identical(tested_sizes(l), want) && identical(l$rows, K$tpb_rows[[nm]]) && identical(l$scored_groups, K$tpb_groups[[nm]])
  }
  if (!same("tpb_commitment", K$tpb_tested) || !same("tpb_reference", K$tpb_ref_tested))
    stop("the TPB fit differs from the protocol's (section 3): commitment ", describe_layout(out$tpb_commitment),
         "; reference ", describe_layout(out$tpb_reference))
  .cache$tpb <- out
  out
}
# The tested groups of a TPB layout with their sizes, largest first, ties in label order.
tested_sizes <- function(l) {
  o <- order(-l$type_n, l$tested_label, method = "radix")
  stats::setNames(as.integer(l$type_n[o]), l$tested_label[o])
}
describe_layout <- function(l)
  sprintf("%d rows in %d groups, %d tested: %s", l$rows, l$scored_groups, l$Gt,
          paste(sprintf("%s %d", names(tested_sizes(l)), tested_sizes(l)), collapse = ", "))

build_layout <- function(cell, K) {
  if (cell$layout %in% c("tpb_commitment", "tpb_reference")) return(tpb_layouts(K)[[cell$layout]])
  if (cell$layout == "equal") {
    G <- cell$G; n <- cell$n; r <- sqrt(cell$loading)
    grp <- rep(seq_len(G), each = n)
    return(list(kind = "fixed", name = "equal", G_all = G, NB = G, Gt = G,
                tpl = list(grp = grp, blk = grp, r = rep(r, G * n)),
                tested_idx = seq_len(G), tested_label = sprintf("g%04d", seq_len(G)),
                tested_type = rep(1L, G), types = list(htype(n, cell$loading)), type_n = n, type_w = 1,
                rows_pp = G * n, mean_r = r))
  }
  if (cell$layout == "tpbsizes") {
    us <- unique(K$tpb_sizes)
    slot_type <- match(K$tpb_sizes, us)
    return(list(kind = "iid", name = "tpbsizes", G_all = cell$G, Gt = cell$G,
                tested_label = sprintf("g%04d", seq_len(cell$G)),
                types = lapply(us, htype, r2 = cell$loading), type_n = us, slot_type = slot_type,
                type_w = tabulate(slot_type, length(us)) / length(slot_type),
                type_r = rep(sqrt(cell$loading), length(us)),
                rows_pp = cell$G * mean(K$tpb_sizes), mean_r = sqrt(cell$loading)))
  }
  stop("unknown layout ", cell$layout)
}

## ------------------------------------------------------------------ exact values of a cell (P6)
any_of <- function(p) 1 - prod(1 - p)
# Mean, over all ways of removing k groups, of P(at least one event among the others).
any_subsets <- function(p, k) {
  if (k == 0L) return(any_of(p))
  cb <- utils::combn(length(p), k)
  mean(apply(cb, 2L, function(A) any_of(p[-A])))
}

exact_for_cell <- function(cell, lay, tabs, K) {
  sc <- scen_info(cell$scenario, K)
  Gt <- if (cell$arm == "exact") 1L else lay$Gt
  k1 <- if (sc$dir == 0L) 0L else if (sc$mixed) as.integer(ceiling(K$alt_share * Gt)) else Gt
  m0 <- Gt - k1
  nT <- length(lay$types)
  e0 <- if (m0 > 0L) lapply(seq_len(nT), function(t) type_exact(lay$types[[t]], tabs[[t]], 1, K, thr = K$cov_p / m0))
  e1 <- if (k1 > 0L) lapply(seq_len(nT), function(t) type_exact(lay$types[[t]], tabs[[t]], sc$lam, K))
  w <- lay$type_w; elig <- lay$type_n >= K$cov_warn_n
  out <- list(n_null_groups = m0, n_alt_groups = k1, lambda_alt = if (k1 > 0L) sc$lam else NA_real_)
  num_err <- 0
  for (P in K$procs) {
    if (m0 > 0L) {
      sn <- vapply(e0, function(e) e$narrow[[P]], 0); sw <- vapply(e0, function(e) e$wide[[P]], 0)
      pn <- vapply(e0, function(e) e$pi_n[P, 1L], 0); pw <- vapply(e0, function(e) e$pi_w[1L], 0)
      out[[paste0("ex_null_narrow_", P)]] <- sum(w * sn); out[[paste0("ex_null_wide_", P)]] <- sum(w * sw)
      out[[paste0("ex_null_narrow_max_", P)]] <- max(sn); out[[paste0("ex_null_wide_max_", P)]] <- max(sw)
      if (cell$arm == "sim") {
        if (lay$kind == "iid" || nT == 1L) {       # groups are iid draws of the types
          f <- function(p) 1 - (1 - sum(w * p))^m0
        } else {                                   # fixed groups; the k1 miscalibrated ones drawn at random
          f <- function(p) any_subsets(p, k1)
        }
        out[[paste0("ex_p_narrow_warn_", P, "_none")]] <- f(sn * elig)
        out[[paste0("ex_p_wide_warn_", P, "_none")]] <- f(sw * elig)
        out[[paste0("ex_ub_narrow_", P, "_H1")]] <- f(pn)
        out[[paste0("ex_ub_wide_", P, "_H1")]] <- f(pw)
      }
      num_err <- max(num_err, vapply(e0, function(e) e$num_err, 0))
    }
    if (k1 > 0L) {
      pc <- vapply(e1, function(e) if (sc$dir > 0L) e$narrow[[P]] else e$wide[[P]], 0)
      out[[paste0("ex_alt_correct_", P)]] <- sum(w * pc)
      num_err <- max(num_err, vapply(e1, function(e) e$num_err, 0))
    }
    if (cell$arm == "sim") {
      # what the groups can reach, whatever the data: shares among the groups that can warn
      # (n >= cov_warn_n), and whether Holm can reject anything in a family of all Gt tested groups
      A <- vapply(seq_len(nT), function(t) type_attain(tabs[[t]], P, K, Gt), numeric(6))
      share <- function(v) if (any(elig)) sum(w[elig] * v[elig]) / sum(w[elig]) else NA_real_
      for (dir in c("narrow", "wide")) {
        out[[paste0("ex_att_", dir, "_", P, "_none")]] <- share(A[paste0(dir, "_none"), ])
        out[[paste0("ex_att_", dir, "_", P, "_H1")]] <- share(A[paste0(dir, "_H1"), ])
        out[[paste0("ex_poss_", dir, "_", P, "_H1")]] <- as.numeric(any(A[paste0(dir, "_first"), ] > 0))
      }
    }
  }
  out$num_err <- num_err
  out$marg_err <- max(vapply(tabs, function(tb) tb$marg_err, 0))
  out$n_verdict_pairs <- sum(vapply(tabs, function(tb) tb$n_pairs, 0L))
  out
}

## ------------------------------------------------------------------ simulation (P3, P5, P6)
# Holm-adjusted p-values within each row of a matrix (equal to p.adjust(method = "holm") per row).
holm_rows <- function(P) {
  C <- nrow(P); m <- ncol(P)
  if (m == 1L) return(P)
  o <- order(rep.int(seq_len(C), m), as.vector(P))
  S <- matrix(as.vector(P)[o], nrow = m)
  A <- pmin(S * (m:1L), 1)                  # dim comes from the first argument
  for (j in 2:m) A[j, ] <- pmax(A[j, ], A[j - 1L, ])
  out <- numeric(length(P)); out[o] <- as.vector(A)
  matrix(out, C, m)
}

metric_names <- function(K) {
  nm <- character()
  for (P in K$procs) nm <- c(nm, paste0(c("g_null_narrow_", "g_null_wide_", "g_alt_correct_",
                                          "p_null_narrow_flag_", "p_null_wide_flag_", "p_null_any_flag_"), P))
  for (P in K$procs) for (L in K$layers)
    nm <- c(nm, paste0(c("g_alt_warn_", "p_null_narrow_warn_", "p_null_wide_warn_", "p_null_any_warn_",
                         "p_alt_warn_", "n_null_warn_"), P, "_", L))
  c(nm, "chk_mean_z", "chk_mean_z2", "chk_load")
}

# One L'Ecuyer-CMRG stream per cell: nextRNGStream() applied `cell` times to set.seed(base)
# (the scheme of studies/sim2-validation/R/design.R). Chunk k of a cell uses the k-th substream.
cell_stream <- function(base, cell) {
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(base)
  s <- get(".Random.seed", envir = globalenv())
  for (i in seq_len(cell)) s <- parallel::nextRNGStream(s)
  s
}

sim_cell <- function(cell, lay, tabs, K, seed_base) {
  sc <- scen_info(cell$scenario, K)
  R <- cell$reps; Gt <- lay$Gt
  k1 <- if (sc$dir == 0L) 0L else if (sc$mixed) as.integer(ceiling(K$alt_share * Gt)) else Gt
  m0 <- Gt - k1
  nT <- length(lay$types); nmax <- max(lay$type_n)
  # Stacked lookup tables: [type, x50 + 1, x95 + 1] and [type, x + 1].
  PN <- lapply(K$procs, function(P) {
    A <- array(NA_real_, c(nT, nmax + 1L, nmax + 1L))
    for (t in seq_len(nT)) A[t, seq_len(lay$type_n[t] + 1L), seq_len(lay$type_n[t] + 1L)] <- tabs[[t]]$pN[[P]]
    A
  })
  names(PN) <- K$procs
  stack1 <- function(what) {
    M <- matrix(NA_real_, nT, nmax + 1L)
    for (t in seq_len(nT)) M[t, seq_len(lay$type_n[t] + 1L)] <- tabs[[t]][[what]]
    M
  }
  PN50 <- stack1("pn50"); PW50 <- stack1("pw50"); PN95 <- stack1("pn95")
  nm <- metric_names(K)
  S1 <- S2 <- stats::setNames(numeric(length(nm)), nm)
  C0 <- max(1L, min(R, as.integer(K$chunk_rows %/% lay$rows_pp)))
  nchunk <- as.integer(ceiling(R / C0))
  seed <- cell_stream(seed_base, cell$cell)
  n_direct <- 0L; n_mismatch <- 0L; rows_sim <- 0; t_direct <- 0
  for (ch in seq_len(nchunk)) {
    seed <- parallel::nextRNGSubStream(seed)
    assign(".Random.seed", seed, envir = globalenv())
    C <- min(C0, R - (ch - 1L) * C0)
    ## group structure of the chunk; random draws in this order: sizes, miscalibrated groups, e, c
    if (lay$kind == "iid") {
      TY <- matrix(lay$slot_type[sample.int(length(lay$slot_type), C * Gt, replace = TRUE)], C, Gt)
      gsize <- lay$type_n[as.vector(t(TY))]                 # program by program
      NG <- C * Gt; NB <- NG
      grp_row <- rep.int(seq_len(NG), gsize); blk_row <- grp_row
      r_row <- rep.int(lay$type_r[as.vector(t(TY))], gsize)
      prog_row <- rep.int(rep(seq_len(C), each = Gt), gsize)
      tidx <- matrix(seq_len(NG), C, Gt, byrow = TRUE)
    } else {
      TY <- matrix(lay$tested_type, C, Gt, byrow = TRUE)
      NG <- C * lay$G_all; NB <- C * lay$NB
      off <- rep(0:(C - 1L), each = lay$rows_pp)
      grp_row <- rep.int(lay$tpl$grp, C) + off * lay$G_all
      blk_row <- rep.int(lay$tpl$blk, C) + off * lay$NB
      r_row <- rep.int(lay$tpl$r, C)
      prog_row <- off + 1L
      tidx <- outer((0:(C - 1L)) * lay$G_all, lay$tested_idx, "+")
    }
    Am <- matrix(FALSE, C, Gt)                              # miscalibrated tested groups
    if (k1 == Gt) Am[] <- TRUE else if (k1 > 0L) {
      if (lay$kind == "fixed" && lay$name != "equal") {
        U <- matrix(stats::runif(C * Gt), C, Gt)
        Am <- t(apply(U, 1L, function(u) rank(u) <= k1))
      } else Am[, seq_len(k1)] <- TRUE
    }
    lam_g <- rep(1, NG); lam_g[tidx[Am]] <- sc$lam
    N <- length(grp_row)
    e <- stats::rnorm(N); cb <- stats::rnorm(NB)
    cr <- cb[blk_row]
    z0 <- sqrt(1 - r_row^2) * e - r_row * cr
    z <- z0 * lam_g[grp_row]
    az <- abs(z)
    a <- matrix(tabulate(grp_row[az <= K$q50], NG)[tidx], C, Gt)
    b <- matrix(tabulate(grp_row[az <= K$q95], NG)[tidx], C, Gt)
    rows_sim <- rows_sim + N
    ## verdicts from the package's tabulated p-values. For D and B the comparisons below give
    ## the verdicts of the package's chk_verdict() on every count pair (checked in type_tables()).
    ty <- as.vector(TY); ia <- as.vector(a) + 1L; ib <- as.vector(b) + 1L
    PW <- matrix(PW50[cbind(ty, ia)], C, Gt)
    elig <- matrix(lay$type_n[ty] >= K$cov_warn_n, C, Gt)
    Nm <- !Am
    X <- matrix(NA_real_, C, length(nm), dimnames = list(NULL, nm))
    hW <- holm_rows(PW) < K$cov_p
    NARd <- list(); PNd <- list()
    for (P in K$procs) {
      pn <- matrix(PN[[P]][cbind(ty, ia, ib)], C, Gt)
      if (anyNA(pn) || anyNA(PW)) stop("a simulated count pair has no tabulated p-value")
      nar <- pn < K$cov_p; wid <- !nar & PW < K$cov_p
      NARd[[P]] <- nar; PNd[[P]] <- pn
      if (P == "D") WIDd <- wid
      if (m0 > 0L) {
        fn <- rowSums(nar & Nm); fw <- rowSums(wid & Nm)
        X[, paste0("g_null_narrow_", P)] <- fn / m0; X[, paste0("g_null_wide_", P)] <- fw / m0
        X[, paste0("p_null_narrow_flag_", P)] <- fn > 0; X[, paste0("p_null_wide_flag_", P)] <- fw > 0
        X[, paste0("p_null_any_flag_", P)] <- (fn + fw) > 0
      }
      cor <- if (sc$dir > 0L) nar else wid
      if (k1 > 0L) X[, paste0("g_alt_correct_", P)] <- rowSums(cor & Am) / k1
      for (L in K$layers) {
        if (L == "none") { hn <- TRUE; hw <- TRUE } else if (L == "H1") {
          hn <- holm_rows(pn) < K$cov_p; hw <- hW
        } else {
          adj <- holm_rows(cbind(pn, PW)) < K$cov_p
          hn <- adj[, seq_len(Gt), drop = FALSE]; hw <- adj[, Gt + seq_len(Gt), drop = FALSE]
        }
        wn <- nar & elig & hn; ww <- wid & elig & hw
        sfx <- paste0(P, "_", L)
        if (k1 > 0L) {
          cw <- rowSums((if (sc$dir > 0L) wn else ww) & Am)
          X[, paste0("g_alt_warn_", sfx)] <- cw / k1; X[, paste0("p_alt_warn_", sfx)] <- cw > 0
        }
        if (m0 > 0L) {
          fn <- rowSums(wn & Nm); fw <- rowSums(ww & Nm)
          X[, paste0("p_null_narrow_warn_", sfx)] <- fn > 0; X[, paste0("p_null_wide_warn_", sfx)] <- fw > 0
          X[, paste0("p_null_any_warn_", sfx)] <- (fn + fw) > 0; X[, paste0("n_null_warn_", sfx)] <- fn + fw
        }
      }
    }
    ## the null model itself: program means of z0, z0^2 and -z0 c (P3)
    mom <- rowsum(cbind(z0, z0^2, -z0 * cr), prog_row, reorder = FALSE) / as.vector(tabulate(prog_row, C))
    X[, c("chk_mean_z", "chk_mean_z2", "chk_load")] <- mom
    S1 <- S1 + colSums(X); S2 <- S2 + colSums(X^2)
    ## direct path: the first programs of the cell through chk_coverage() and chk_verdict(), and
    ## through the current code's rule: chk_verdict_joint() and chk_coverage_holm() (P1)
    if (ch == 1L) {
      t0 <- proc.time()[[3L]]
      Dp <- min(C, max(2L, as.integer(ceiling(K$direct_groups / Gt))))
      for (p in seq_len(Dp)) {
        i <- which(prog_row == p)
        if (lay$kind == "fixed" && lay$name != "equal") {
          glab <- lay$tpl$group_label; sdv <- lay$tpl$sd; shv <- lay$tpl$shared_sd; shk <- lay$tpl$shared
        } else {
          glab <- sprintf("g%04d", grp_row[i] - (p - 1L) * Gt); sdv <- rep(1, length(i)); shv <- r_row[i]; shk <- glab
        }
        cv <- chk_coverage(z[i], glab, "direct", sdv, shv, shk)
        vD <- ifelse(cv$n >= K$cov_min_n, chk_verdict(cv, K$cov_p), NA_character_)
        vBn <- chk_verdict(cv, K$cov_p / 2) == "too narrow"
        j <- match(lay$tested_label, cv$group)
        tyP <- TY[p, ]; aP <- a[p, ]; bP <- b[p, ]
        tabD <- ifelse(NARd$D[p, ], "too narrow", ifelse(WIDd[p, ], "too wide", "ok"))
        vJ <- ifelse(cv$n >= K$cov_min_n, chk_verdict_joint(cv, K$cov_p), NA_character_)
        hcv <- chk_coverage_holm(cv, K$cov_min_n)
        tabJ <- ifelse(NARd$J[p, ], "too narrow", ifelse(PW[p, ] < K$cov_p, "too wide", "ok"))
        bad <- anyNA(j) || any(cv$n[j] != lay$type_n[tyP]) ||
          any(round(cv$cov50[j] * cv$n[j]) != aP) || any(round(cv$cov95[j] * cv$n[j]) != bP) ||
          any(abs(cv$p_narrow50[j] - PN50[cbind(tyP, aP + 1L)]) > 1e-12) ||
          any(abs(cv$p_wide50[j] - PW50[cbind(tyP, aP + 1L)]) > 1e-12) ||
          any(abs(cv$p_narrow95[j] - PN95[cbind(tyP, bP + 1L)]) > 1e-12) ||
          !identical(as.vector(vD[j]), as.vector(tabD)) || !identical(as.vector(vBn[j]), as.vector(NARd$B[p, ])) ||
          any(!is.na(vD[cv$n < K$cov_min_n])) || nrow(cv) != lay$G_all ||
          any(abs(cv$p_narrow[j] - PNd$J[p, ]) > 1e-12) || !identical(as.vector(vJ[j]), as.vector(tabJ)) ||
          any(abs(hcv$p_narrow_holm[j] - holm_rows(PNd$J[p, , drop = FALSE])) > 1e-12) ||
          any(abs(hcv$p_wide_holm[j] - holm_rows(PW[p, , drop = FALSE])) > 1e-12) ||
          any(!is.na(hcv$p_narrow_holm[cv$n < K$cov_min_n])) || any(!is.na(vJ[cv$n < K$cov_min_n]))
        n_direct <- n_direct + Gt
        if (isTRUE(bad) || is.na(bad)) n_mismatch <- n_mismatch + 1L
      }
      t_direct <- proc.time()[[3L]] - t0
    }
  }
  mean <- S1 / R
  mcse <- sqrt(pmax(0, S2 - R * mean^2) / (R - 1) / R)
  out <- as.list(mean)
  out[paste0(nm, "_mcse")] <- as.list(mcse)
  c(out, list(chk_load_exp = lay$mean_r, n_direct = n_direct, n_direct_mismatch = n_mismatch,
              rows_simulated = rows_sim, chunks = nchunk, chunk_programs = C0, secs_direct = t_direct))
}

## ------------------------------------------------------------------ one cell
# The columns of cells.csv, in order (P6 has the dictionary).
all_columns <- function(K) {
  ex <- c(as.vector(outer(c("ex_null_narrow_", "ex_null_wide_", "ex_null_narrow_max_", "ex_null_wide_max_",
                            "ex_alt_correct_"), K$procs, paste0)),
          as.vector(outer(c("ex_p_narrow_warn_", "ex_p_wide_warn_"), paste0(K$procs, "_none"), paste0)),
          as.vector(outer(c("ex_ub_narrow_", "ex_ub_wide_"), paste0(K$procs, "_H1"), paste0)),
          as.vector(outer(c("ex_att_narrow_", "ex_att_wide_"), as.vector(outer(K$procs, c("_none", "_H1"), paste0)), paste0)),
          as.vector(outer(c("ex_poss_narrow_", "ex_poss_wide_"), paste0(K$procs, "_H1"), paste0)))
  nm <- metric_names(K)
  c("cell", "mode", "arm", "layout", "n", "G", "loading", "scenario", "reps", "lambda_alt", "n_null_groups",
    "n_alt_groups", "cov_p", "cov_min_n", "cov_warn_n", ex, "num_err", "marg_err", "n_verdict_pairs",
    as.vector(rbind(nm, paste0(nm, "_mcse"))), "chk_load_exp", "n_direct", "n_direct_mismatch", "tpb_identity",
    "rows_simulated", "chunks", "chunk_programs", "seed_base", "stamp")
}
# The columns of timing.csv after cell and mode: seconds of elapsed time per cell, and the
# number of the cell's group types whose tables were read from the store.
timing_columns <- function() c("secs_tables", "secs_exact", "secs_sim", "secs_direct", "secs_total", "tables_cached")

# The columns that a cell of this arm and scenario must fill. A cell without one of them fails.
required_columns <- function(cell, m0, k1, K) {
  nm <- metric_names(K); pr <- K$procs
  need <- c("cell", "mode", "arm", "layout", "scenario", "reps", "n_null_groups", "n_alt_groups", "cov_p",
            "cov_min_n", "cov_warn_n", "num_err", "marg_err", "n_verdict_pairs", "stamp")
  if (m0 > 0L) need <- c(need, as.vector(outer(c("ex_null_narrow_", "ex_null_wide_", "ex_null_narrow_max_",
                                                 "ex_null_wide_max_"), pr, paste0)))
  if (k1 > 0L) need <- c(need, paste0("ex_alt_correct_", pr), "lambda_alt")
  if (cell$arm == "sim") {
    sm <- c(grep("^chk_", nm, value = TRUE), if (m0 > 0L) grep("^(g|p|n)_null_", nm, value = TRUE),
            if (k1 > 0L) grep("_alt_", nm, value = TRUE))
    need <- c(need, sm, paste0(sm, "_mcse"), "chk_load_exp", "n_direct", "n_direct_mismatch", "rows_simulated",
              "chunks", "chunk_programs", "seed_base",
              as.vector(outer(c("ex_poss_narrow_", "ex_poss_wide_"), paste0(pr, "_H1"), paste0)))
    if (m0 > 0L) need <- c(need, as.vector(outer(c("ex_p_narrow_warn_", "ex_p_wide_warn_"), paste0(pr, "_none"), paste0)),
                           as.vector(outer(c("ex_ub_narrow_", "ex_ub_wide_"), paste0(pr, "_H1"), paste0)))
    if (grepl("^tpb_", cell$layout)) need <- c(need, "tpb_identity")
  }
  need
}

run_cell <- function(cell, K, mode, stamp, seed_base, cache = NULL) {
  t0 <- proc.time()[[3L]]
  lay <- if (cell$arm == "exact") list(kind = "single", types = list(htype(cell$n, cell$loading)), type_n = cell$n,
                                       type_w = 1, Gt = 1L) else build_layout(cell, K)
  got <- lapply(lay$types, cached_table, layout = cell$layout, K = K, cache = cache)
  tabs <- lapply(got, function(g) g$tb)
  t1 <- proc.time()[[3L]]
  ex <- exact_for_cell(cell, lay, tabs, K)
  t2 <- proc.time()[[3L]]
  sim <- if (cell$arm == "sim") sim_cell(cell, lay, tabs, K, seed_base) else list()
  t3 <- proc.time()[[3L]]
  res <- c(list(cell = cell$cell, mode = mode, arm = cell$arm, layout = cell$layout, n = cell$n, G = cell$G,
                loading = cell$loading, scenario = cell$scenario, reps = cell$reps, cov_p = K$cov_p,
                cov_min_n = K$cov_min_n, cov_warn_n = K$cov_warn_n,
                tpb_identity = if (grepl("^tpb_", cell$layout)) TRUE else NA,
                seed_base = if (cell$arm == "sim") seed_base else NA_integer_, stamp = stamp),
           ex, sim,
           list(secs_tables = t1 - t0, secs_exact = t2 - t1,
                secs_sim = if (cell$arm == "sim") t3 - t2 - sim$secs_direct else NA_real_, secs_total = t3 - t0,
                tables_cached = sum(vapply(got, function(g) g$hit, logical(1)))))
  cols <- c(all_columns(K), timing_columns())
  stopifnot(all(names(res) %in% cols), !anyDuplicated(names(res)))
  need <- required_columns(cell, ex$n_null_groups, ex$n_alt_groups, K)
  miss <- need[!vapply(need, function(v) length(res[[v]]) == 1L && !is.na(res[[v]]), logical(1))]
  if (length(miss)) stop("no value for ", paste(miss, collapse = ", "))
  row <- stats::setNames(vector("list", length(cols)), cols)
  for (nm in cols) row[[nm]] <- if (is.null(res[[nm]])) NA else res[[nm]]
  as.data.frame(row, stringsAsFactors = FALSE)
}

cell_file <- function(out, cell) file.path(out, "cells", sprintf("cell_%05d.rds", cell))

# Worker entry: computes one cell and writes its file. Returns "" or an error message. A
# warning inside the cell is an error (options(warn = 2)), so that none is lost. keep_old: a
# folder that receives the cell's earlier file (the first-seed result of --reseed).
do_cell <- function(i, design, K, mode, out, stamp, seed_base, keep_old = NULL, cache = NULL) {
  cell <- design[i, , drop = FALSE]
  op <- options(warn = 2); on.exit(options(op), add = TRUE)
  msg <- tryCatch({
    row <- run_cell(as.list(cell), K, mode, stamp, seed_base, cache)
    f <- cell_file(out, cell$cell); tmp <- paste0(f, ".tmp", Sys.getpid())
    saveRDS(row, tmp)
    if (!is.null(keep_old) && file.exists(f) && !file.rename(f, file.path(keep_old, basename(f))))
      stop("could not move the earlier file of the cell to ", keep_old)
    if (!file.rename(tmp, f)) stop("could not write ", f)
    ""
  }, error = function(e) paste0("cell ", cell$cell, ": ", conditionMessage(e)))
  msg
}

# The group types of a set of cells, largest first: one entry per file of the table store.
table_specs <- function(todo, K) {
  h <- todo[todo$layout %in% c("single", "equal"), c("n", "loading")]
  ts <- unique(todo$loading[todo$layout == "tpbsizes"])
  if (length(ts)) h <- rbind(h, expand.grid(n = unique(K$tpb_sizes), loading = ts))
  h <- unique(h); h <- h[order(-h$n, -h$loading), , drop = FALSE]
  specs <- lapply(seq_len(nrow(h)), function(i) list(layout = "single", n = h$n[i], loading = h$loading[i]))
  for (L in intersect(c("tpb_commitment", "tpb_reference"), todo$layout))
    specs <- c(lapply(seq_along(if (L == "tpb_commitment") K$tpb_sizes else K$tpb_ref_sizes),
                      function(j) list(layout = L, index = j)), specs)
  specs
}
# Worker entry: the tables of one group type into the store. Returns its key, time and message.
do_table <- function(i, specs, K, cache) {
  s <- specs[[i]]
  op <- options(warn = 2); on.exit(options(op), add = TRUE)
  tryCatch({
    tp <- if (s$layout == "single") htype(s$n, s$loading) else tpb_layouts(K)[[s$layout]]$types[[s$index]]
    t0 <- proc.time()[[3L]]
    x <- cached_table(tp, s$layout, K, cache)
    data.frame(key = type_key(s$layout, tp), n = tp$n, loaded = any(tp$r > 0), blocks = length(unique(tp$g)),
               cached = x$hit, secs = proc.time()[[3L]] - t0, msg = "", stringsAsFactors = FALSE)
  }, error = function(e) data.frame(key = NA_character_, n = NA_integer_, loaded = NA, blocks = NA_integer_, cached = NA,
                                    secs = NA_real_, msg = paste0("tables of group type ", i, ": ", conditionMessage(e)),
                                    stringsAsFactors = FALSE))
}

self_test <- function(K) {
  set.seed(1)
  M <- matrix(stats::runif(60), 6, 10); M[2, 3] <- M[2, 4]
  stopifnot(isTRUE(all.equal(holm_rows(M), t(apply(M, 1L, stats::p.adjust, method = "holm")), tolerance = 1e-14)))
  # trinomial mixture and row-by-row dynamic program agree; blocks convolve
  r <- rep(.6, 6); g <- rep(1L, 6)
  A <- block_homog(6L, .6, K$q50, K$q95, K$nd_pkg); B <- block_dp(r, K$q50, K$q95, K$nd_pkg)
  stopifnot(max(abs(A - B)) < 1e-12, abs(sum(A) - 1) < 1e-12)
  P2 <- joint_pmf(c(0, 0, 0, 0), c(1L, 2L, 3L, 4L), 1, K$nd_pkg, K)     # four independent rows
  x <- 0:4
  stopifnot(max(abs(rowSums(P2) - stats::dbinom(x, 4, .5))) < 1e-12,
            max(abs(colSums(P2) - stats::dbinom(x, 4, .95))) < 1e-12)
  # the package's marginal null distribution equals the joint distribution's margins
  rr <- c(.3, .7, .5, .2, .6); gg <- c(1L, 1L, 2L, 2L, 2L)
  P3 <- joint_pmf(rr, gg, 1, K$nd_pkg, K)
  stopifnot(max(abs(rowSums(P3) - chk_count_dist(K$q50, rr, gg))) < 1e-12,
            max(abs(colSums(P3) - chk_count_dist(K$q95, rr, gg))) < 1e-12)
  # the package's joint null distribution (current code) equals joint_pmf() on the package's nodes
  stopifnot(max(abs(chk_joint_dist(rr, gg) - P3)) < 1e-12,
            max(abs(chk_joint_dist(c(0, 0, 0, 0), 1:4) - P2)) < 1e-12,
            max(abs(chk_joint_dist(r, g) - joint_pmf(r, g, 1, K$nd_pkg, K))) < 1e-12)
  # the verdict tables of a small group type: chk_verdict() on every pair, nested regions
  tb <- type_tables(htype(12L, .25), K)
  stopifnot(tb$n_pairs == 13L * 14L / 2L, all(tb$nar$B <= tb$nar$D), !any(tb$nar$D & tb$wid$D),
            identical(tb$nar$D, tb$valid & tb$pN$D < K$cov_p),
            all(type_attain(tb, "D", K, 1L)[c("narrow_H1", "wide_H1")] == type_attain(tb, "D", K, 1L)[c("narrow_none", "wide_none")]))
  invisible(TRUE)
}

## ------------------------------------------------------------------ identity of a run (P10)
# md5 sum and path of every file that pkgload::load_all() reads for the code and the data.
package_md5 <- function(repo) {
  under <- function(d) if (dir.exists(file.path(repo, d)))
    file.path(d, sort(list.files(file.path(repo, d), recursive = TRUE), method = "radix")) else character()
  rel <- c("DESCRIPTION", "NAMESPACE", under("R"), under("data"), "inst/extdata/tpb.csv")
  f <- file.path(repo, rel)
  if (!all(file.exists(f))) stop("not a package source with the bundled TPB data: ", repo, call. = FALSE)
  paste(unname(tools::md5sum(f)), rel)
}

# The commit and the uncommitted changes of the package source, by read-only git calls with a
# time limit. "unknown" unless git answered.
git_info <- function(repo) {
  run <- function(...) {
    o <- tryCatch(suppressWarnings(system2("git", c("--no-optional-locks", "-C", shQuote(repo), ...), stdout = TRUE,
                                           stderr = FALSE, timeout = 60)),
                  error = function(e) structure(character(), status = 127L))
    st <- attr(o, "status")
    list(out = as.character(o), ok = is.null(st) || identical(as.integer(st), 0L))
  }
  unknown <- "unknown (git gave no answer)"
  h <- run("rev-parse", "HEAD")
  if (!(h$ok && length(h$out) == 1L && grepl("^[0-9a-f]{40}$", h$out))) return(list(commit = unknown, dirty = unknown))
  s <- run("status", "--porcelain", "--", "R", "inst", "DESCRIPTION", "NAMESPACE")
  list(commit = h$out, dirty = if (!s$ok) unknown else if (!length(s$out)) "none" else paste(s$out, collapse = "; "))
}

write_csv_atomic <- function(x, f) {
  tmp <- paste0(f, ".tmp", Sys.getpid())
  utils::write.csv(x, tmp, row.names = FALSE, na = "")
  if (file.exists(f)) unlink(f)
  if (!file.rename(tmp, f)) stop("could not write ", f)
}

# --mode=pins: the values that K pins, computed from the package source and its sheet, beside
# the pins. Writes nothing but a temporary copy of the list of package hashes. Returns 0 when
# every value equals its pin, 1 otherwise.
show_pins <- function(repo) {
  tmp <- tempfile(fileext = ".txt"); on.exit(unlink(tmp), add = TRUE)
  writeLines(package_md5(repo), tmp)                     # as main() writes package_md5.txt
  stamp <- unname(tools::md5sum(tmp))
  sheet_md5 <- unname(tools::md5sum(file.path(repo, "inst", "extdata", "tpb.csv")))
  suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
  tl <- tpb_layouts(K, pins = FALSE)                     # also checks the layouts against qtp_check()
  gi <- git_info(repo)
  ok <- TRUE
  line <- function(what, now, pin) {
    same <- identical(now, pin); ok <<- ok && same
    cat(sprintf("  %-34s %s\n  %-34s %s  (%s)\n", what, paste(now, collapse = " "), "  pinned", paste(pin, collapse = " "),
                if (same) "same" else "DIFFERENT"))
  }
  cat("sim7 pins computed from ", repo, "\n  git commit: ", gi$commit, "; uncommitted changes under R/, inst/, DESCRIPTION, NAMESPACE: ",
      gi$dirty, "\n", sep = "")
  line("md5 inst/extdata/tpb.csv", sheet_md5, K$tpb_md5)
  line("package stamp (pkg: part)", stamp, K$pkg_stamp)
  for (nm in names(tl)) {
    pin <- if (nm == "tpb_commitment") K$tpb_tested else K$tpb_ref_tested
    line(paste(nm, "rows"), tl[[nm]]$rows, K$tpb_rows[[nm]])
    line(paste(nm, "groups"), tl[[nm]]$scored_groups, K$tpb_groups[[nm]])
    line(paste(nm, "tested groups"), names(tested_sizes(tl[[nm]])), names(pin))
    line(paste(nm, "their sizes"), unname(tested_sizes(tl[[nm]])), unname(pin))
  }
  cat(if (ok) "All values equal their pins.\n" else "Some values differ from their pins: a run would stop.\n")
  if (ok) 0L else 1L
}

## ------------------------------------------------------------------ main
main <- function() {
  args <- commandArgs(TRUE)
  arg <- function(name, default = NA_character_) {
    hit <- grep(paste0("^--", name, "="), args, value = TRUE)
    if (length(hit)) sub(paste0("^--", name, "="), "", hit[1L]) else default
  }
  known <- c("repo", "out", "mode", "cores", "only", "reseed")
  bad <- setdiff(sub("=.*$", "", sub("^--", "", args)), known)
  if (length(bad)) stop("unknown option(s): ", paste0("--", bad, collapse = ", "), call. = FALSE)
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(script) != 1L || !file.exists(script)) stop("run.R must be run with Rscript, so that it can identify itself", call. = FALSE)
  script <- normalizePath(script, winslash = "/", mustWork = TRUE)
  # --repo defaults to the repository that holds this file; --out to the environment variable
  # QTPR_SIM7_OUT (no default folder: the output is written outside the repository)
  repo <- arg("repo", file.path(dirname(script), "..", "..")); mode <- arg("mode")
  out <- arg("out", Sys.getenv("QTPR_SIM7_OUT", unset = NA_character_))
  if (!is.na(out) && !nzchar(out)) out <- NA_character_
  cores <- as.integer(arg("cores", "1")); only <- arg("only"); reseed <- arg("reseed")
  if (!mode %in% c("pilot", "full", "pins") || (mode != "pins" && is.na(out)) || is.na(cores) || cores < 1L)
    stop("usage: Rscript run.R [--repo=<package source>] --out=<folder> --mode=pilot|full|pins [--cores=N] (or set QTPR_SIM7_OUT)", call. = FALSE)
  if (!is.na(only) && !is.na(reseed)) stop("--only and --reseed cannot be combined", call. = FALSE)
  repo <- normalizePath(repo, winslash = "/", mustWork = TRUE)
  if (mode == "pins") quit(save = "no", status = show_pins(repo))
  dir.create(file.path(out, "cells"), recursive = TRUE, showWarnings = FALSE)
  out <- normalizePath(out, winslash = "/", mustWork = TRUE)
  t_start <- Sys.time()
  manifest <- file.path(out, "manifest.txt")
  log_man <- function(x) cat(x, file = manifest, sep = "\n", append = TRUE)
  stamp_time <- function(t) format(t, "%Y-%m-%d %H:%M:%S %Z")
  seed_base <- if (mode == "full") K$seed_full else K$seed_pilot
  reps <- if (mode == "full") K$reps_full else K$reps_pilot

  ## the identity of the code, taken before anything is loaded, and written at once
  md5 <- function(f) if (file.exists(f)) unname(tools::md5sum(f)) else "file not found"
  pk0 <- package_md5(repo)
  writeLines(pk0, file.path(out, "package_md5.txt"))
  stamp <- paste0("run:", md5(script), " pkg:", md5(file.path(out, "package_md5.txt")))
  pkg_part <- sub("^.* pkg:", "", stamp)
  tpb_repo <- md5(file.path(repo, "inst", "extdata", "tpb.csv"))
  gi <- git_info(repo)
  desc <- read.dcf(file.path(repo, "DESCRIPTION"))
  log_man(c(
    "--- sim7 run: started ---",
    paste("mode:", mode),
    paste("started:", stamp_time(t_start)),
    paste("cores:", cores),
    paste("arguments:", paste(args, collapse = " ")),
    paste("code stamp (in every cell file):", stamp),
    paste("md5 run.R:", md5(script)),
    paste("md5 verdict.R (next to run.R):", md5(file.path(dirname(script), "verdict.R"))),
    paste("md5 protocol.md (next to run.R):", md5(file.path(dirname(script), "protocol.md"))),
    sprintf("package files hashed: %d (DESCRIPTION, NAMESPACE, R/, data/, inst/extdata/tpb.csv; list in package_md5.txt)", length(pk0)),
    sprintf("package stamp of repo: %s (pinned, repository at 1d9a567: %s; %s)", pkg_part, K$pkg_stamp,
            if (identical(pkg_part, K$pkg_stamp)) "same" else "DIFFERENT: the run stops"),
    sprintf("md5 inst/extdata/tpb.csv of repo (the TPB sheet): %s (pinned, release sheet: %s; %s)", tpb_repo, K$tpb_md5,
            if (identical(tpb_repo, K$tpb_md5)) "same" else "DIFFERENT: the run stops"),
    paste("R:", R.version.string),
    paste("package:", desc[1L, "Package"], desc[1L, "Version"]),
    paste("repo:", repo),
    paste("git commit of repo:", gi$commit),
    paste("uncommitted changes under R/, inst/, DESCRIPTION, NAMESPACE:", gi$dirty),
    sprintf("replications per simulated cell: %d", reps),
    sprintf("seed scheme: RNGkind L'Ecuyer-CMRG, Inversion, Rejection; set.seed(%d); cell c uses nextRNGStream() applied c times; chunk k of a cell uses nextRNGSubStream() applied k times; chunk size = floor(%g / rows per program) programs; replications are generated in order within chunks; --reseed uses set.seed(%d)",
            seed_base, K$chunk_rows, seed_base + 1L),
    if (mode == "pilot") "pilot mode: the ex_ columns (exact values, which are final values of the full run) are left blank in cells.csv; the per-cell files keep them for the code checks",
    ""))

  body <- function() {
    # the pins: the package source and the TPB sheet must be those of the repository at commit
    # 1d9a567. There is no option to override them.
    if (!identical(tpb_repo, K$tpb_md5))
      stop("inst/extdata/tpb.csv of --repo has md5 ", tpb_repo, ", not the pinned release sheet's ", K$tpb_md5,
           ". The TPB layouts would describe another sheet. Nothing was computed.", call. = FALSE)
    if (!identical(pkg_part, K$pkg_stamp))
      stop("the package stamp of --repo is ", pkg_part, ", not the pinned ", K$pkg_stamp,
           " (the package files of commit 1d9a567 in a checkout with CRLF line endings). Compare package_md5.txt in --out with",
           " that checkout. Nothing was computed.", call. = FALSE)
    options(warn = 1)                                      # a warning of this process is printed when it occurs
    stale <- list.files(file.path(out, "cells"), pattern = "\\.rds\\.tmp[0-9]+$", full.names = TRUE)
    unlink(c(stale, list.files(out, pattern = "\\.csv\\.tmp[0-9]+$", full.names = TRUE)))
    RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
    suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
    writeLines(c(paste("mode:", mode), utils::capture.output(utils::sessionInfo())), file.path(out, "sessionInfo.txt"))
    th <- qtp_check_thresholds()
    if (!isTRUE(all.equal(c(th$cov_p, th$cov_min_n, th$cov_warn_n), c(K$cov_p, K$cov_min_n, K$cov_warn_n))))
      stop("the package defaults cov_p, cov_min_n, cov_warn_n differ from the protocol's .025, 5, 10", call. = FALSE)
    self_test(K)
    tl <- tpb_layouts(K)                                   # fails early if the TPB layouts changed

    design <- if (mode == "full") design_full(K) else design_pilot(K)
    ids <- function(x, what) {
      v <- suppressWarnings(as.integer(strsplit(x, ",")[[1L]]))
      if (!length(v) || anyNA(v) || !all(v %in% design$cell)) stop("--", what, ": not cell ids of this mode's design", call. = FALSE)
      unique(v)
    }
    req <- if (!is.na(only)) design[design$cell %in% ids(only, "only"), , drop = FALSE] else
      if (!is.na(reseed)) design[design$cell %in% ids(reseed, "reseed"), , drop = FALSE] else design
    # A cell is finished when its file exists and carries this code stamp, mode, cell id,
    # number of replications and one of the two seed bases. Any other file is recomputed.
    read_cell <- function(cc) {
      f <- cell_file(out, cc)
      if (!file.exists(f)) return(NULL)
      tryCatch(readRDS(f), error = function(e) NULL, warning = function(w) NULL)   # an unreadable file is not finished
    }
    finished <- function(d) vapply(seq_len(nrow(d)), function(i) {
      x <- read_cell(d$cell[i])
      !is.null(x) && isTRUE(identical(x$mode, mode) && x$cell == d$cell[i] && x$reps == d$reps[i] &&
                              identical(x$stamp, stamp) && (is.na(x$seed_base) || x$seed_base %in% (seed_base + 0:1)))
    }, logical(1))
    present <- file.exists(cell_file(out, design$cell))
    fin0 <- finished(design)
    keep_old <- NULL; sb <- seed_base
    if (!is.na(reseed)) {
      x <- lapply(req$cell, read_cell)
      ok <- fin0[match(req$cell, design$cell)] & req$arm == "sim" &
        vapply(x, function(r) !is.null(r) && isTRUE(r$seed_base == seed_base), logical(1))
      if (!all(ok)) stop("--reseed: cells ", paste(req$cell[!ok], collapse = ", "),
                         " are not finished simulated cells at the first seed base (a cell is reseeded once only)", call. = FALSE)
      keep_old <- file.path(out, "cells", "seed1"); dir.create(keep_old, showWarnings = FALSE)
      sb <- seed_base + 1L
      todo <- req
    } else todo <- req[!fin0[match(req$cell, design$cell)], , drop = FALSE]
    cat(sprintf("sim7 | mode %s | %d cells in the design, %d requested, %d to run | cores %d\noutput: %s\n",
                mode, nrow(design), nrow(req), nrow(todo), cores, out))
    if (nrow(todo)) unlink(file.path(out, c("cells.csv", "timing.csv")))     # stale once a cell changes
    # Largest cells first.
    cost <- ifelse(todo$arm == "exact", (todo$n + 1) * todo$n^2 * (todo$loading > 0) * 2e-5 + .5,
                   todo$reps * ifelse(is.na(todo$n), 30, todo$n) * todo$G * 3e-7 + 5)
    todo <- todo[order(-cost), , drop = FALSE]
    msgs <- character()
    cache <- file.path(out, "tables", paste0(substr(md5(script), 1L, 8L), "_", substr(md5(file.path(out, "package_md5.txt")), 1L, 8L)))
    dir.create(cache, recursive = TRUE, showWarnings = FALSE)
    unlink(list.files(cache, pattern = "\\.rds\\.tmp[0-9]+$", full.names = TRUE))
    if (nrow(todo)) {
      if (cores > 1L) {
        cl <- parallel::makeCluster(min(cores, nrow(todo)))
        on.exit(parallel::stopCluster(cl), add = TRUE)
        fns <- c("K", ".cache", "design_full", "scen_info", "cell_probs", "block_homog", "block_dp", "conv2",
                 "joint_pmf", "htype", "tail_table", "type_tables", "type_exact", "type_attain", "type_key",
                 "cached_table", "tpb_layouts", "build_layout", "any_of", "any_subsets", "exact_for_cell",
                 "holm_rows", "metric_names", "cell_stream", "sim_cell", "all_columns", "timing_columns",
                 "required_columns", "run_cell", "cell_file", "do_cell", "do_table")
        parallel::clusterExport(cl, fns, envir = globalenv())
        parallel::clusterCall(cl, function(repo) {
          RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
          suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)); TRUE
        }, repo)
      }
      # every process has now loaded the package: the files must still be the ones hashed
      if (!identical(package_md5(repo), pk0)) stop("the package source changed while it was being loaded; nothing was computed")
      # first the tables of every group type of these cells, then the cells
      specs <- table_specs(todo, K)
      tt <- if (cores > 1L) parallel::clusterApplyLB(cl, seq_along(specs), do_table, specs = specs, K = K, cache = cache) else
        lapply(seq_along(specs), do_table, specs = specs, K = K, cache = cache)
      tt <- do.call(rbind, tt)
      new_t <- tt[!nzchar(tt$msg) & tt$cached %in% FALSE, c("key", "n", "loaded", "blocks", "secs")]
      if (nrow(new_t)) {                                # the times of the tables computed now, added to the earlier ones
        new_t <- cbind(mode = mode, new_t, stringsAsFactors = FALSE)
        ft <- file.path(out, "tables_timing.csv")
        old_t <- if (file.exists(ft)) tryCatch(utils::read.csv(ft, stringsAsFactors = FALSE), error = function(e) NULL)
        if (!is.null(old_t) && identical(names(old_t), names(new_t))) new_t <- rbind(old_t[!old_t$key %in% new_t$key, ], new_t)
        write_csv_atomic(new_t, ft)
      }
      cat(sprintf("tables: %d group types, %d computed, %d read from the store, %d failed\n", nrow(tt), sum(tt$cached %in% FALSE),
                  sum(tt$cached %in% TRUE), sum(nzchar(tt$msg))))
      msgs <- if (cores > 1L)
        unlist(parallel::clusterApplyLB(cl, seq_len(nrow(todo)), do_cell, design = todo, K = K, mode = mode, out = out,
                                        stamp = stamp, seed_base = sb, keep_old = keep_old, cache = cache)) else
        vapply(seq_len(nrow(todo)), do_cell, "", design = todo, K = K, mode = mode, out = out, stamp = stamp,
               seed_base = sb, keep_old = keep_old, cache = cache)
      msgs <- c(tt$msg, msgs)
    }
    failed <- msgs[nzchar(msgs)]
    if (length(failed)) cat("FAILED CELLS:\n", paste0("  ", failed, "\n"), sep = "")
    t_end <- Sys.time()

    same_pkg <- identical(package_md5(repo), pk0)
    done_all <- all(finished(design))
    written <- FALSE
    if (done_all && same_pkg) {
      rows <- do.call(rbind, lapply(design$cell, function(cc) readRDS(cell_file(out, cc))))
      stopifnot(all(rows$mode == mode), identical(names(rows), c(all_columns(K), timing_columns())),
                all(rows$stamp == stamp))
      tim <- rows[c("cell", "mode", timing_columns())]
      rows <- rows[all_columns(K)]
      if (mode == "pilot") rows[grep("^ex_", names(rows))] <- NA
      write_csv_atomic(rows, file.path(out, "cells.csv"))
      write_csv_atomic(tim, file.path(out, "timing.csv"))
      written <- TRUE
    }
    log_man(c(
      "--- sim7 run: ended ---",
      paste("mode:", mode),
      paste("started:", stamp_time(t_start)),
      paste("ended:", stamp_time(t_end)),
      sprintf("elapsed seconds: %.1f", as.numeric(difftime(t_end, t_start, units = "secs"))),
      paste("code stamp:", stamp),
      sprintf("cells: %d in the design; %d requested; %d finished before this invocation; %d files with another stamp, mode, size or seed (recomputed if requested); %d computed by this invocation%s; %d failures",
              nrow(design), nrow(req), sum(fin0), sum(present & !fin0), sum(!nzchar(utils::tail(msgs, nrow(todo)))),
              if (!is.na(reseed)) sprintf(" with the second seed base %d (first results kept in cells/seed1)", sb) else "",
              length(failed)),
      if (length(failed)) paste("failure:", failed),
      paste("package files unchanged since the start:", same_pkg),
      sprintf("cells.csv and timing.csv written: %s%s", written,
              if (written) paste0(" (md5 cells.csv: ", md5(file.path(out, "cells.csv")), ")") else
                if (!same_pkg) " (the package source changed during the run: the cells cannot be tied to one source)" else " (cells missing)"),
      sprintf("TPB layouts: commitment %d rows, %d groups, %d tested; reference %d rows, %d groups, %d tested",
              tl$tpb_commitment$rows, tl$tpb_commitment$scored_groups, tl$tpb_commitment$Gt,
              tl$tpb_reference$rows, tl$tpb_reference$scored_groups, tl$tpb_reference$Gt),
      sprintf("TPB sheet read by the TPB layouts: %s, md5 %s (pinned: %s)", attr(tl, "sheet")[["path"]], attr(tl, "sheet")[["md5"]], K$tpb_md5),
      ""))
    cat(sprintf("done: %d cells computed, %d failures, cells.csv %s, %.1f s\n", sum(!nzchar(utils::tail(msgs, nrow(todo)))),
                length(failed), if (written) "written" else "not written",
                as.numeric(difftime(t_end, t_start, units = "secs"))))
    if (length(failed) || !same_pkg || (is.na(only) && !written)) 1L else 0L
  }
  status <- tryCatch(body(), error = function(e) {
    log_man(c("--- sim7 run: aborted ---", paste("mode:", mode), paste("started:", stamp_time(t_start)),
              paste("aborted:", stamp_time(Sys.time())), paste("error:", conditionMessage(e)), ""))
    message("Error: ", conditionMessage(e))
    1L
  })
  quit(save = "no", status = status)
}

if (sys.nframe() == 0L) main()
