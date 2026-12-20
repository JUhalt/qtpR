# sim4-moderator-levels. Applies the decision rule of protocol.md (P8) to the output of run.R.
#
# Rscript verdict.R --out=<output root> [--reseeded=<cell ids>] [--dry]
#
# Reads only under --out (setup.rds, units/, crosscheck.csv, g4-failed.txt) and pins.txt beside
# this file. Prints the gates, the controls, the classification of every deciding measure, the
# attributable failures and the record (W, C or U) under the rule as amended by the rulings of
# P18 (R1 to R7), then the readings that are reported and never decide, among them the record of
# the strict first draft (commit 368cbb1). Writes verdict.csv and verdict-paired.csv under --out, and g4-failed.txt on exit 3.
# --reseeded=<ids>: the cells rerun with seed set 2 after a failure of gate G4 (P10). The list must
#   equal g4-failed.txt, gate G4 must have failed on the seed-set-1 units of each listed cell, and
#   no other cell may have seed-set-2 units. Their seed-set-2 units replace the first ones, which
#   stay on disk.
# --dry: for the smoke test only (P13). Runs every computation on whatever units exist and prints
#   only shapes and structural assertions; no measure, class or record is printed or written.
# Exit status: 0 record printed (W, C or U; a failed control is printed beside the record, P10);
# 1 refusal (pins, identity, usage); 2 INVALID (a gate failed; no record); 3 gate G4 failed in
# cells that may still be reseeded once (not final).

K <- list(
  band_cov = c(.925, .975), band_miss = c(.025, .075), bound_k1 = .025, z = stats::qnorm(.975),
  mc = 3, gate_sd = 4, fail_share = .005, xc_tol = 1e-9, g2_tol = 1e-10,
  checks_k1 = c("coverage_narrow", "coverage_wide", "ref_coverage_narrow", "ref_coverage_wide"),
  checks_k2 = c("tau_dl_outside_ci", "tau_estimator_ratio", "tau_influential_row"),
  checks_k3 = c("tails_commitment", "tails_reference", "scale_bounds"),
  checks_rep = c("tau_k_small_any", "icc_z_any", "cluster_df_any", "few_clusters_relation_note", "icc_skill_note",
                 "pit_commitment_note", "pit_reference_note"),
  # P5 and ruling R2 (P18): a uniform spread decides only if it is 0 or lies inside the Q-profile
  # 95% interval of the pooled common spread of the sheet's printed levels (spread-interval.R:
  # PM .0490, interval .0354 to .0670). The "sheet" cells always decide.
  spread_interval = c(.0354, .0670),
  # ruling R5 (P18): the tiers of L's measures. Tier 1: W and C rest on them. Screens: can give C;
  # W does not rest on them. Every other measure of L is reported only.
  tier1 = c("cov", "cov_lev", "cov_oth9", "m5s", "m6", "rcov"))
K$spread_decides <- function(s) s == "sheet" | suppressWarnings(ifelse(s == "sheet", FALSE,
  as.numeric(s) == 0 | (as.numeric(s) > K$spread_interval[1] & as.numeric(s) < K$spread_interval[2])))

args <- commandArgs(TRUE)
getarg <- function(key) {
  h <- grep(paste0("^--", key, "="), args, value = TRUE)
  if (length(h) > 1L) { cat("REFUSED: --", key, " given more than once\n", sep = ""); quit(status = 1L, save = "no") }
  if (length(h)) sub(paste0("^--", key, "="), "", h[1L]) else NULL
}
OUT <- getarg("out")
DRY <- "--dry" %in% args
RESEEDED <- if (is.null(getarg("reseeded"))) integer() else sort(as.integer(strsplit(getarg("reseeded"), ",")[[1L]]))
refuse <- function(...) { cat("REFUSED:", ..., "\n"); quit(status = 1L, save = "no") }
invalid <- function(...) { cat("INVALID RUN (no record):", ..., "\n"); quit(status = 2L, save = "no") }
if (is.null(OUT)) refuse("usage: Rscript verdict.R --out=<output root> [--reseeded=ids] [--dry]")
if (startsWith(tolower(normalizePath(tempdir(), winslash = "/", mustWork = FALSE)), "c:/users"))
  refuse("R's session folder lies under C:/Users; set TMPDIR, TMP and TEMP to C:/qtpR-sim/tmp (FREEZE.md)")

here <- local({ f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)); if (length(f)) dirname(normalizePath(f[1L], winslash = "/")) else getwd() })
md5 <- function(p) unname(tools::md5sum(p))

## ---------------------------------------------------------------- identity (P11)
setup <- readRDS(file.path(OUT, "setup.rds"))
des <- setup$design
COUNTS <- setup$K$counts
CODE <- setup$K$proc_code
PNAME <- stats::setNames(names(CODE), as.character(CODE))
LEV9 <- setup$lev9
pins <- NULL
if (!DRY) {
  pf <- file.path(here, "pins.txt")
  if (!file.exists(pf)) refuse("pins.txt not found beside verdict.R (written at the freeze)")
  x <- strsplit(trimws(readLines(pf, warn = FALSE)), "[[:space:]]+")
  x <- x[lengths(x) == 2L]
  pins <- stats::setNames(vapply(x, `[`, "", 2L), vapply(x, `[`, "", 1L))
  for (f in c("protocol.md", "run.R", "verdict.R", "crosscheck.R"))
    if (!identical(unname(pins[f]), md5(file.path(here, f)))) refuse(f, "differs from pins.txt")
  if (!identical(unname(pins["tpb_md5"]), setup$ident$tpb_md5)) refuse("the run's sheet differs from pins.txt")
  if (!identical(unname(pins["pkg_fingerprint"]), setup$ident$fingerprint)) refuse("the run's package fingerprint differs from pins.txt")
  if (!identical(unname(pins["run.R"]), setup$ident$run_md5)) refuse("setup.rds was written by another run.R")
}

## ---------------------------------------------------------------- statistics (P9)
# Estimate and Monte Carlo SE of a per-program quantity: the mean over programs, and the SD of
# the block means divided by the square root of the number of blocks.
bstat <- function(x, block) {
  ok <- !is.na(x)
  if (!any(ok)) return(c(est = NA_real_, m = NA_real_))
  bm <- tapply(x[ok], block[ok], mean)
  c(est = mean(x[ok]), m = if (length(bm) > 1L) stats::sd(bm) / sqrt(length(bm)) else NA_real_)
}
classify_band <- function(est, m, band) {
  if (is.na(est) || is.na(m)) return("UNRESOLVED")
  if (est > band[1] + K$mc * m && est < band[2] - K$mc * m) "PASS"
  else if (est < band[1] - K$mc * m || est > band[2] + K$mc * m) "FAIL" else "UNRESOLVED"
}
classify_bound <- function(est, m, bound) {
  if (is.na(est) || is.na(m)) return("UNRESOLVED")
  if (est + K$mc * m < bound) "PASS" else if (est - K$mc * m > bound) "FAIL" else "UNRESOLVED"
}
classify <- function(st, band, kind) if (kind == "band") classify_band(st[[1]], st[[2]], band) else classify_bound(st[[1]], st[[2]], band)
# P8 step 1: failed programs are counted both ways (as 0 and as 1); if the class differs, UNRESOLVED.
classify_both <- function(x, block, failed, band, kind) {
  st <- bstat(x, block)
  if (!any(failed)) return(list(st = st, class = classify(st, band, kind)))
  x0 <- x; x0[failed] <- 0
  x1 <- x; x1[failed] <- 1
  c0 <- classify(bstat(x0, block), band, kind)
  c1 <- classify(bstat(x1, block), band, kind)
  list(st = st, class = if (c0 == c1) c0 else "UNRESOLVED")
}
dist_band <- function(x, band) ifelse(x < band[1], band[1] - x, ifelse(x > band[2], x - band[2], 0))
# Miss indicators of the skill interval (P7, M5, M5s and M6), leave-one-out within each block.
# own: |S_i - mean of S over the other programs of the block| > q SE_i sqrt(R / (R - 1))
# target: |S_i - mean of S_T over the other programs| > q sqrt(SE_i^2 + var_T(-i) / (R - 1))
miss_own <- function(S, SE, block, q) {
  out <- rep(NA, length(S))
  for (b in unique(block)) {
    i <- which(block == b & !is.na(S) & !is.na(SE))
    R <- length(i)
    if (R < 3L) next
    T <- (sum(S[i]) - S[i]) / (R - 1)
    out[i] <- abs(S[i] - T) > q[i] * SE[i] * sqrt(R / (R - 1))
  }
  out
}
miss_target <- function(S, SE, ST, block, q) {
  out <- rep(NA, length(S))
  for (b in unique(block)) {
    i <- which(block == b & !is.na(S) & !is.na(SE) & !is.na(ST))
    R <- length(i)
    if (R < 3L) next
    T <- (sum(ST[i]) - ST[i]) / (R - 1)
    x <- ST[i] - mean(ST[i])
    V <- ((sum(x^2) - x^2) - (sum(x) - x)^2 / (R - 1)) / (R - 2)
    out[i] <- abs(S[i] - T) > q[i] * sqrt(SE[i]^2 + V / (R - 1))
  }
  out
}

## ---------------------------------------------------------------- read units
read_cell <- function(cc, ss, blocks) {
  miss <- character()
  us <- lapply(seq_len(blocks), function(b) {
    f <- file.path(OUT, "units", sprintf("s%s_c%02d_b%03d.rds", ss, cc, b))
    if (!file.exists(f)) { miss <<- c(miss, basename(f)); return(NULL) }
    u <- readRDS(f)
    if (!DRY) {
      if (u$meta$mode != "full") refuse("unit", basename(f), "is not from a full run")
      if (!identical(u$meta$run_md5, unname(pins["run.R"]))) refuse("unit", basename(f), "was written by another run.R")
      if (!identical(u$meta$fingerprint, unname(pins["pkg_fingerprint"]))) refuse("unit", basename(f), "was written from other package code")
    }
    u
  })
  us <- us[!vapply(us, is.null, TRUE)]
  ord <- function(m) if (is.null(m)) NULL else m[order(m[, "block"], m[, "i"]), , drop = FALSE]
  list(units = us, missing = miss,
       meas = ord(do.call(rbind, lapply(us, `[[`, "meas"))), gen = ord(do.call(rbind, lapply(us, `[[`, "gen"))),
       chk = ord(do.call(rbind, lapply(us, `[[`, "chk"))), g2 = do.call(rbind, lapply(us, `[[`, "g2")),
       fails = unlist(lapply(us, `[[`, "fails")))
}
mode_k <- if (DRY) "smoke" else "full"
blocks <- setup$K$blocks[[mode_k]]
inner <- setup$K$inner[[mode_k]]
check_inner <- setup$K$check_inner[[mode_k]]
s2_cells <- sort(unique(as.integer(sub("^s2_c([0-9]+)_b.*$", "\\1", list.files(file.path(OUT, "units"), pattern = "^s2_c")))))
if (!identical(as.integer(s2_cells), as.integer(RESEEDED))) refuse("seed-set-2 units exist for cells", paste(s2_cells, collapse = ","),
                                                                   "but --reseeded lists", paste(RESEEDED, collapse = ","))
if (length(RESEEDED)) {
  gf <- file.path(OUT, "g4-failed.txt")
  if (!file.exists(gf)) refuse("--reseeded given, but no g4-failed.txt (written by verdict.R on exit 3)")
  want <- sort(as.integer(strsplit(trimws(readLines(gf, warn = FALSE)[1L]), ",")[[1L]]))
  if (!identical(RESEEDED, want)) refuse("--reseeded differs from g4-failed.txt")
}
C <- list()
missing_units <- character()
for (cc in des$cell) {
  x <- read_cell(cc, if (cc %in% RESEEDED) "2" else "1", blocks)
  missing_units <- c(missing_units, x$missing)
  C[[as.character(cc)]] <- x
}
if (DRY) des <- des[vapply(as.character(des$cell), function(cc) length(C[[cc]]$units) > 0, TRUE), ]
if (length(missing_units) && !DRY) invalid("gate G6: missing units:", paste(utils::head(missing_units, 10), collapse = ", "))

## ---------------------------------------------------------------- gates G1, G2, G6, G7 (P11)
gate <- list()
allfails <- unlist(lapply(C, `[[`, "fails"))
if (length(allfails)) { cat("Failed programs or parts (listed, P11 G6):\n"); cat(paste(" ", allfails), sep = "\n") }
fast_share <- vapply(as.character(des$cell), function(cc) sum(grepl(": fast path:", C[[cc]]$fails)) / (length(C[[cc]]$units) * inner), 0)
chk_share <- vapply(as.character(des$cell), function(cc) if (des$check[des$cell == as.integer(cc)])
  sum(grepl(": check arm", C[[cc]]$fails)) / (length(C[[cc]]$units) * check_inner * 2) else 0, 0)
gate$G6 <- all(fast_share <= K$fail_share) && all(chk_share <= K$fail_share) && !length(missing_units)
gate$G1 <- all(setup$g1$ok)
g2 <- do.call(rbind, lapply(C, `[[`, "g2"))
gate$G2 <- !is.null(g2) && all(as.matrix(g2[c("d_n", "d_cov", "d_skill", "d_se", "d_z", "d_share")]) <= K$g2_tol) &&
  all(g2$d_inc == 0) && !any(grepl("gate G2", allfails)) &&
  all(vapply(as.character(des$cell), function(cc) !is.null(C[[cc]]$g2), TRUE))
gate$G7 <- !any(grepl("gate G7", allfails)) && all(vapply(C[as.character(des$cell)], function(x) {
  m <- x$meas; ok <- !is.na(m[, "n"]); all(m[ok, "n"] == COUNTS[PNAME[as.character(m[ok, "proc"])]]) }, TRUE))
cat(sprintf("Gates: G1 %s; G2 %s; G6 %s; G7 %s\n", gate$G1, gate$G2, gate$G6, gate$G7))
if (!DRY && !all(unlist(gate))) invalid("gate(s)", paste(names(gate)[!unlist(gate)], collapse = ", "), "failed")

## ---------------------------------------------------------------- gate G4: generator (P10)
mc_fixed <- setup$groups[[setup$diag_groups$mc]]$omega_fixed
if (!startsWith(setup$diag_groups$mc, "McEachan2011|") || !identical(as.numeric(mc_fixed), 0))
  refuse("setup.rds does not fix McEachan's overlap at 0 (ruling R3): written by another run.R")
mc_omega <- function(cell_omega) if (is.na(mc_fixed)) cell_omega else mc_fixed
g4_cell <- function(x, cellrow) {
  m <- x$meas; gm <- x$gen
  orc <- if (cellrow$mode == "K") CODE[["oracle_L"]] else CODE[["oracle"]]
  o <- m[m[, "proc"] == orc, , drop = FALSE]
  near <- function(v, b, target) { st <- bstat(v, b); !is.na(st[["est"]]) && !is.na(st[["m"]]) && abs(st[["est"]] - target) <= K$gate_sd * st[["m"]] }
  r <- c(oracle_cov = near(o[, "cov"], o[, "block"], .95), oracle_z2 = near(o[, "mz2"], o[, "block"], 1),
         centring = all(gm[, "wmean"] <= 1e-12, na.rm = TRUE))
  if (cellrow$mode == "levels") {
    rho <- if (cellrow$dep == "complete") 1 else 0
    vr <- ifelse(gm[, "vden"] > 0, gm[, "vnum"] / gm[, "vden"], NA)
    r <- c(r, overall_mean = near(gm[, "zO"], gm[, "block"], 0), overall_sd = near(gm[, "zO"]^2, gm[, "block"], 1),
           # McEachan's overlap is fixed at 0 in every cell (ruling R3, P5): its expectation is
           # the group's fixed overlap, not the cell's
           corr_mceachan = near(gm[, "prod"], gm[, "block"], mc_omega(cellrow$omega)),
           corr_somoray = near(gm[, "prodS"], gm[, "block"], cellrow$omega),
           corr_li = near(gm[, "prodLi"], gm[, "block"], 0),
           spread = if (all(is.na(vr))) cellrow$spread == "0" else near(vr, gm[, "block"], 1),
           review_effect = near(gm[, "bprod"], gm[, "block"], rho) && (rho == 0 || all(gm[, "bdiff"] == 0, na.rm = TRUE)),
           level_type = near(gm[, "gprod"], gm[, "block"], rho))
  }
  r
}
G4 <- lapply(as.character(des$cell), function(cc) g4_cell(C[[cc]], des[des$cell == as.integer(cc), ]))
names(G4) <- as.character(des$cell)
G4ok <- vapply(G4, all, TRUE)
if (length(RESEEDED) && !DRY) {
  for (cc in RESEEDED) {
    x1 <- read_cell(cc, "1", blocks)
    if (length(x1$missing) || all(g4_cell(x1, des[des$cell == cc, ]))) refuse("cell", cc, "is listed as reseeded, but gate G4 did not fail on its seed-set-1 units")
  }
}

## ---------------------------------------------------------------- per-program vectors (P7)
getp <- function(cc, code, col) { m <- C[[as.character(cc)]]$meas; m[m[, "proc"] == code, col] }
FIELD_COV <- c("cov", "cov_lev", "cov_ovr", "cov_oth9", "rcov", "rcov_oth9", paste0("covlab_", LEV9), paste0("covlo_", LEV9))
perprog <- list()
for (cc in des$cell) {
  cs <- as.character(cc)
  mode <- des$mode[des$cell == cc]
  pn_all <- if (mode == "K") c("L", "A", "oracle_L") else c("L", "O", "A", "B", "d1", "d2", "oracle", "Lsh")
  pp <- list()
  for (pn in pn_all) {
    code <- CODE[[pn]]
    S <- getp(cc, code, "skill"); SE <- getp(cc, code, "se"); b <- getp(cc, code, "block")
    q196 <- rep(K$z, length(S)); qt_ <- stats::qt(.975, pmax(1, getp(cc, code, "n_src") - 1))
    x <- list(block = b, failed = is.na(getp(cc, code, "n")), S = S, SE = SE,
              m6 = miss_own(S, SE, b, q196), m6t = miss_own(S, SE, b, qt_))
    for (f in FIELD_COV) x[[f]] <- getp(cc, code, f)
    pp[[pn]] <- x
  }
  if (mode == "levels") {
    for (pn in setdiff(names(pp), c("O", "oracle", "Lsh"))) {
      q196 <- rep(K$z, length(pp[[pn]]$S)); qt_ <- stats::qt(.975, pmax(1, getp(cc, CODE[[pn]], "n_src") - 1))
      pp[[pn]]$m5 <- miss_target(pp[[pn]]$S, pp[[pn]]$SE, pp$O$S, pp[[pn]]$block, q196)
      pp[[pn]]$m5t <- miss_target(pp[[pn]]$S, pp[[pn]]$SE, pp$O$S, pp[[pn]]$block, qt_)
    }
    pp$L$m5s <- miss_target(pp$L$S, pp$L$SE, pp$Lsh$S, pp$L$block, rep(K$z, length(pp$L$S)))
  }
  perprog[[cs]] <- pp
}

## ---------------------------------------------------------------- measures and classes (P7, P8 step 1)
M_NAME <- c(cov = "M1 coverage, all scored rows", cov_lev = "M3 coverage, level rows",
            cov_ovr = "M3' coverage, overall rows of level reviews", cov_oth9 = "M4 coverage, other rows of level labels",
            m5 = "M5 skill interval misses overall-only target", m5s = "M5s skill interval misses shadow target",
            m6 = "M6 skill interval misses own expectation", rcov = "M7 reference forecaster coverage, rows with skill",
            rcov_oth9 = "M7b reference forecaster coverage, other rows of level labels (reported)",
            m6t = "t-reading of M6 (reported)", m5t = "t-reading of M5 (reported)")
for (lab in LEV9) {
  M_NAME[[paste0("covlab_", lab)]] <- paste("M2 coverage, all scored rows of", lab)
  M_NAME[[paste0("covlo_", lab)]] <- paste("M3 coverage, level or overall rows of", lab)
}
mname <- function(field, pn) {
  nm <- M_NAME[[field]]
  if (startsWith(field, "covlo_")) nm <- if (pn == "O") sub("^M3 coverage, level or overall rows of", "M3' coverage, overall rows of", nm) else
    if (pn %in% c("L", "Lsh")) sub("^M3 coverage, level or overall rows of", "M3 coverage, level rows of", nm) else nm
  nm
}
family_of <- function(measure) {
  if (grepl("^M5s ", measure)) "M5s" else if (grepl("^M5 ", measure)) "M5" else if (grepl("^M6 ", measure)) "M6" else
    if (grepl("^K1 ", measure)) "K1" else if (grepl("^K2 ", measure)) "K2" else if (grepl("^K3 ", measure)) "K3" else
      if (grepl("^M[1-47]", measure)) "coverage" else "reported"
}
deciding_fields <- function(mode, pn) {
  lab_cov <- paste0("covlab_", LEV9); lab_lo <- paste0("covlo_", LEV9)
  if (mode == "levels") switch(pn, L = c("cov", lab_cov, "cov_lev", lab_lo, "cov_oth9", "m5", "m5s", "m6", "rcov"),
                               O = c("cov", lab_cov, "cov_ovr", lab_lo, "cov_oth9", "m6", "rcov"), character())
  else switch(pn, L = c("cov", lab_cov, "cov_lev", lab_lo, "cov_oth9", "m6", "rcov"),
              A = c("cov", lab_cov, "cov_oth9", "m6", "rcov"), character())
}
reported_fields <- function(mode, pn) {
  f <- c("cov", "cov_oth9", "m6", "rcov", "rcov_oth9", "m6t", paste0("covlab_", LEV9))
  if (pn %in% c("L", "B", "d1", "d2", "Lsh")) f <- c(f, "cov_lev")
  if (pn %in% c("O", "B", "d1", "d2")) f <- c(f, "cov_ovr")
  if (mode == "levels" && pn %in% c("A", "B", "d1", "d2")) f <- c(f, "m5", "m5t")
  if (mode == "levels" && pn == "L") f <- c(f, "m5t")
  f
}
rows <- list()
# decides: deciding in the strict first draft (commit 368cbb1), kept for the reading printed beside
# the record (ruling R7). tier: for L only, the tier of ruling R5 ("tier1", "screen" or "reported").
tier_of <- function(field) if (field %in% K$tier1) "tier1" else if (grepl("^(covlab_|covlo_|k1_)", field)) "screen" else "reported"
add <- function(cell, proc, measure, family, st, cls, decides, field)
  rows[[length(rows) + 1L]] <<- data.frame(cell = cell, proc = proc, measure = measure, family = family, est = st[[1]], m = st[[2]],
                                           class = cls, decides = decides, field = field,
                                           tier = if (proc == "L") tier_of(field) else NA_character_, stringsAsFactors = FALSE)
for (cc in des$cell) {
  cs <- as.character(cc)
  mode <- des$mode[des$cell == cc]
  pp <- perprog[[cs]]
  for (pn in names(pp)) {
    dec <- deciding_fields(mode, pn)
    for (f in unique(c(dec, if (!pn %in% c("oracle", "oracle_L")) reported_fields(mode, pn) else "m6"))) {
      x <- pp[[pn]][[f]]
      if (is.null(x)) next
      band <- if (f %in% c("m5", "m5s", "m6", "m6t", "m5t")) K$band_miss else K$band_cov
      cb <- classify_both(as.numeric(x), pp[[pn]]$block, pp[[pn]]$failed, band, "band")
      nm <- mname(f, pn)
      add(cc, pn, nm, family_of(nm), cb$st, cb$class, f %in% dec, f)
    }
  }
  # check arm (P7): K1 decides for L and O; K2, K3 are paired (below); the rest are reported
  ck <- C[[cs]]$chk
  if (!is.null(ck) && des$check[des$cell == cc]) {
    for (pn in c("L", "O")) {
      x <- ck[ck[, "proc"] == CODE[[pn]], , drop = FALSE]
      fl <- is.na(x[, "coverage_narrow_any"])
      for (cn in K$checks_k1) { cb <- classify_both(x[, paste0(cn, "_any")], x[, "block"], fl, K$bound_k1, "bound"); add(cc, pn, paste("K1", cn), "K1", cb$st, cb$class, TRUE, paste0("k1_", cn)) }
      for (cn in K$checks_rep) add(cc, pn, paste("reported check", cn), "reported", bstat(x[, cn], x[, "block"]), "REPORTED", FALSE, cn)
      for (cn in K$checks_k2) add(cc, pn, paste("reported check", cn, "in level labels"), "reported", bstat(x[, paste0(cn, "_lev9")], x[, "block"]), "REPORTED", FALSE, paste0(cn, "_lev9"))
      for (cn in K$checks_k3) add(cc, pn, paste("reported check", cn), "reported", bstat(x[, paste0(cn, "_any")], x[, "block"]), "REPORTED", FALSE, paste0(cn, "_any"))
    }
  }
}
V <- do.call(rbind, rows)
rownames(V) <- NULL
V$cell_role <- des$role[match(V$cell, des$cell)]
V$spread <- des$spread[match(V$cell, des$cell)]
cls_of <- function(cc, pn, measure) { r <- V$class[V$cell == cc & V$proc == pn & V$measure == measure]; if (length(r) != 1L) stop("measure not found: ", cc, " ", pn, " ", measure); r }

## ---------------------------------------------------------------- attributable failures (P8 step 2)
analog_levels <- c(cov = "cov", cov_lev = "cov_ovr", cov_oth9 = "cov_oth9", m5 = "m6", m5s = "m6", m6 = "m6", rcov = "rcov",
                   stats::setNames(paste0("covlab_", LEV9), paste0("covlab_", LEV9)), stats::setNames(paste0("covlo_", LEV9), paste0("covlo_", LEV9)))
analog_K <- c(cov = "cov", cov_lev = "cov_oth9", cov_oth9 = "cov_oth9", m6 = "m6", rcov = "rcov",
              stats::setNames(paste0("covlab_", LEV9), paste0("covlab_", LEV9)), stats::setNames(paste0("covlab_", LEV9), paste0("covlo_", LEV9)))
# per-block distance from the band: L's block mean minus the comparator's, mean and MC SE over blocks
gap_stat <- function(xL, xC, bL, bC, fL, fC, band) {
  ok <- !fL & !fC & !is.na(xL) & !is.na(xC)
  mL <- tapply(xL[ok], bL[ok], mean); mC <- tapply(xC[ok], bC[ok], mean)
  d <- dist_band(mL, band) - dist_band(mC[names(mL)], band)
  c(est = mean(d), m = if (length(d) > 1L) stats::sd(d) / sqrt(length(d)) else NA_real_)
}
paired <- list()
AF <- list()                          # strict first draft only (R7); the present rule uses PR$AF_rule
W_extra <- list()                     # strict first draft only (R7): K2 and K3 absence of increase
dec_cells <- des$cell                 # all 31 cells are classified and paired; the present rule decides on dec_rule
for (cc in dec_cells) {
  cs <- as.character(cc)
  mode <- des$mode[des$cell == cc]
  pp <- perprog[[cs]]
  comp <- if (mode == "K") "A" else "O"
  an <- if (mode == "K") analog_K else analog_levels
  for (f in deciding_fields(mode, "L")) {
    fc <- an[[f]]
    band <- if (f %in% c("m5", "m5s", "m6")) K$band_miss else K$band_cov
    mL <- mname(f, "L"); mC <- mname(fc, comp)
    cL <- cls_of(cc, "L", mL); cC <- cls_of(cc, comp, mC)
    g <- gap_stat(as.numeric(pp$L[[f]]), as.numeric(pp[[comp]][[fc]]), pp$L$block, pp[[comp]]$block, pp$L$failed, pp[[comp]]$failed, band)
    af <- (cL == "FAIL" && cC == "PASS") || (cL == "FAIL" && cC != "PASS" && !is.na(g[["m"]]) && g[["est"]] > K$mc * g[["m"]])
    paired[[length(paired) + 1L]] <- data.frame(cell = cc, measure = mL, family = family_of(mL), L_class = cL, comparator = comp,
      comp_measure = mC, comp_class = cC, gap_est = g[["est"]], gap_m = g[["m"]], AF = af, W_ok = NA, field = f, tier = tier_of(f),
      stringsAsFactors = FALSE)
    if (af) AF[[length(AF) + 1L]] <- sprintf("cell %d: %s (L %s; %s %s on %s; family %s)", cc, mL, cL, comp, cC, mC, family_of(mL))
  }
  ck <- C[[cs]]$chk
  if (!is.null(ck) && des$check[des$cell == cc]) {
    xL <- ck[ck[, "proc"] == CODE[["L"]], , drop = FALSE]
    xO <- ck[ck[, "proc"] == CODE[["O"]], , drop = FALSE]
    if (!identical(xL[, c("block", "i")], xO[, c("block", "i")])) invalid("check arm: L and O programs are not paired")
    for (cn in K$checks_k1) {
      mm <- paste("K1", cn)
      cL <- cls_of(cc, "L", mm); cO <- cls_of(cc, "O", mm)
      g <- gap_stat(xL[, paste0(cn, "_any")], xO[, paste0(cn, "_any")], xL[, "block"], xO[, "block"],
                    is.na(xL[, paste0(cn, "_any")]), is.na(xO[, paste0(cn, "_any")]), c(-Inf, K$bound_k1))
      af <- (cL == "FAIL" && cO == "PASS") || (cL == "FAIL" && cO != "PASS" && !is.na(g[["m"]]) && g[["est"]] > K$mc * g[["m"]])
      paired[[length(paired) + 1L]] <- data.frame(cell = cc, measure = mm, family = "K1", L_class = cL, comparator = "O", comp_measure = mm,
        comp_class = cO, gap_est = g[["est"]], gap_m = g[["m"]], AF = af, W_ok = NA, field = paste0("k1_", cn), tier = "screen",
        stringsAsFactors = FALSE)
      if (af) AF[[length(AF) + 1L]] <- sprintf("cell %d: %s (L %s, O %s; family K1)", cc, mm, cL, cO)
    }
    # K2 (tau checks in the level labels) and K3 (tails, scale bounds): paired rise under L.
    # Failed check programs are counted both ways (L warned and O not; O warned and L not).
    for (fam in c("K2", "K3")) {
      cols <- if (fam == "K2") paste0(K$checks_k2, "_lev9") else paste0(K$checks_k3, "_any")
      for (col in cols) {
        mm <- paste(fam, sub("_(lev9|any)$", "", col), if (fam == "K2") "(level labels)" else "")
        a <- xL[, col]; o <- xO[, col]; fl <- is.na(a) | is.na(o)
        d1 <- ifelse(fl, 1, a - o); d2 <- ifelse(fl, -1, a - o)
        s1 <- bstat(d1, xL[, "block"]); s2 <- bstat(d2, xL[, "block"])
        rise <- function(s) !is.na(s[["m"]]) && s[["est"]] > K$mc * s[["m"]]
        noinc <- function(s) !is.na(s[["m"]]) && s[["est"]] + K$mc * s[["m"]] <= 0
        af <- rise(s1) && rise(s2)
        wok <- noinc(s1) && noinc(s2)
        st <- bstat(ifelse(fl, NA, a - o), xL[, "block"])
        paired[[length(paired) + 1L]] <- data.frame(cell = cc, measure = trimws(mm), family = fam, L_class = NA, comparator = "O",
          comp_measure = trimws(mm), comp_class = NA, gap_est = st[["est"]], gap_m = st[["m"]], AF = af, W_ok = wok, field = col,
          tier = "reported", stringsAsFactors = FALSE)
        if (af) AF[[length(AF) + 1L]] <- sprintf("cell %d: %s raised under L (family %s)", cc, trimws(mm), fam)
      }
    }
  }
}
PR <- do.call(rbind, paired)
# Ruling R6 (P8 step 2): an attributable failure of the present rule is (i) or (ii) on a tier-1
# measure or a screen; (iii) (K2, K3) and M5 are reported only (R1, R4). K1 of L counts only in a
# cell where L's M1 is not FAIL (R5: a warning about a real coverage failure is a correct warning).
# PR$AF keeps the attributable failures of the strict first draft (R7).
L_M1_fail <- vapply(as.character(des$cell), function(cc) cls_of(as.integer(cc), "L", "M1 coverage, all scored rows") == "FAIL", TRUE)
PR$AF_rule <- PR$AF & PR$tier %in% c("tier1", "screen") & !(PR$family == "K1" & L_M1_fail[as.character(PR$cell)])
des$deciding <- des$mode == "K" | K$spread_decides(des$spread)
dec_rule <- des$cell[des$deciding]                     # deciding cells of the present rule (R2)

## ---------------------------------------------------------------- gate G5: cross-check (P11)
xc_ok <- NA
xf <- file.path(OUT, "crosscheck.csv")
if (file.exists(xf)) {
  X <- utils::read.csv(xf, stringsAsFactors = FALSE)
  md5_ok <- DRY || (nrow(X) > 0 && all(X$xc_md5 == unname(pins["crosscheck.R"])))
  partA <- X[X$part == "A", ]
  partB <- X[X$part == "B", ]
  wantA <- do.call(rbind, lapply(des$cell, function(cc) {
    m <- C[[as.character(cc)]]$meas
    np <- sum(m[, "block"] <= 2 & m[, "proc"] == CODE[["L"]] & !is.na(m[, "n"]))
    data.frame(cell = cc, proc = if (des$mode[des$cell == cc] == "K") c("L", "A") else c("L", "O", "A", "Lsh"), programs = np)
  }))
  okA <- nrow(partA) == nrow(wantA) && all(vapply(seq_len(nrow(wantA)), function(j) {
    r <- partA[partA$cell == wantA$cell[j] & partA$proc == wantA$proc[j], ]
    nrow(r) == 1L && r$programs == wantA$programs[j] && r$max_abs_diff <= K$xc_tol
  }, TRUE))
  okB <- nrow(partB) == 24L && all(vapply(seq_len(nrow(partB)), function(j) {
    r <- V[V$cell == partB$cell[j] & V$proc == partB$proc[j] & V$measure == partB$measure[j], ]
    nrow(r) == 1L && abs(r$est - partB$est[j]) <= K$xc_tol && abs(r$m - partB$m[j]) <= K$xc_tol
  }, TRUE))
  xc_ok <- md5_ok && okA && okB
}

if (DRY) {
  cat(sprintf("Dry run: %d classification rows, %d paired rows, %d G4 cells (%d checks each at most) computed; cross-check file %s%s. Nothing else is printed or written.\n",
              nrow(V), nrow(PR), length(G4), max(lengths(G4)), if (file.exists(xf)) "read, Part A and Part B consistent: " else "absent",
              if (file.exists(xf)) as.character(xc_ok) else ""))
  cat(sprintf("Dry run, shapes of the present rule (P8, P18): %d deciding cells of %d present (%s); rows of L: %d tier 1, %d screen, %d reported; paired rows: %d tier 1, %d screen, %d reported.\n",
              length(dec_rule), nrow(des), paste(dec_rule, collapse = ","), sum(V$tier == "tier1", na.rm = TRUE),
              sum(V$tier == "screen", na.rm = TRUE), sum(V$tier == "reported", na.rm = TRUE), sum(PR$tier == "tier1"),
              sum(PR$tier == "screen"), sum(PR$tier == "reported")))
  quit(status = 0L, save = "no")
}
if (is.na(xc_ok) || !xc_ok) invalid("gate G5: crosscheck.csv is absent, was written by another crosscheck.R, is incomplete, or disagrees with verdict.R at 1e-9")
if (!all(G4ok)) {
  bad <- as.integer(names(G4ok)[!G4ok])
  cat("Gate G4 failed in cell(s):", paste(bad, collapse = ","), "\n")
  for (b in bad) cat("  cell", b, ": failed parts", paste(names(G4[[as.character(b)]])[!G4[[as.character(b)]]], collapse = ", "), "\n")
  if (!length(RESEEDED)) {
    writeLines(paste(bad, collapse = ","), file.path(OUT, "g4-failed.txt"))
    cat("P10 allows one reseed, if no code error is found (FREEZE.md section 5): run.R --seedset=2 --cells=", paste(bad, collapse = ","),
        ", then crosscheck.R and verdict.R with --reseeded=", paste(bad, collapse = ","), "\n", sep = "")
    quit(status = 3L, save = "no")
  }
  invalid("gate G4 failed after the one reseed")
}
cat("Gates G1, G2, G4, G5, G6, G7: PASS\n")

## ---------------------------------------------------------------- controls (P10)
c0 <- des$cell[des$role == "control C0 (deciding)"]
cK <- des$cell[des$mode == "K"]
need <- function(cc, proc, ms) {
  r <- V[V$cell == cc & V$proc == proc & V$measure %in% ms, ]
  if (nrow(r) != length(ms)) stop("control measures not found for cell ", cc, " procedure ", proc)
  r$class
}
ctrl_m <- list(O = c("M1 coverage, all scored rows", "M3' coverage, overall rows of level reviews", "M4 coverage, other rows of level labels",
                     "M6 skill interval misses own expectation", "M7 reference forecaster coverage, rows with skill"),
               A = c("M1 coverage, all scored rows", "M4 coverage, other rows of level labels", "M6 skill interval misses own expectation",
                     "M7 reference forecaster coverage, rows with skill"))
ctrl <- c(C0_O = all(need(c0, "O", ctrl_m$O) == "PASS"), K_A = all(need(cK, "A", ctrl_m$A) == "PASS"))
control_failed <- !all(ctrl)
cat("\nControls (known right answer PASS; a failure makes W impossible and is printed beside the record, P10):\n")
print(V[(V$cell == c0 & V$proc == "O" & V$measure %in% ctrl_m$O) | (V$cell == cK & V$proc == "A" & V$measure %in% ctrl_m$A),
        c("cell", "proc", "measure", "est", "m", "class")], row.names = FALSE, digits = 4)
if (control_failed) cat("CONTROL FAILED:", paste(names(ctrl)[!ctrl], collapse = ", "), "(a finding about the package; W is impossible, C stays reachable)\n")

## ---------------------------------------------------------------- record (P8 step 3; rulings R5, R6)
# The present rule. cells: the cells that decide; fams: the families that count (all by default).
# C: at least one attributable failure (AF_rule) on a tier-1 measure or a screen of L.
# W: no such AF; every tier-1 measure of L PASSes in every cell; no control failed.
# U: otherwise.
FAMS_RULE <- c("coverage", "M5s", "M6", "K1")
rule_record <- function(cells, fams = FAMS_RULE) {
  P <- PR[PR$cell %in% cells & PR$family %in% fams & PR$tier %in% c("tier1", "screen"), ]
  if (any(P$AF_rule)) return("C")
  T1 <- V[V$cell %in% cells & V$proc == "L" & V$tier %in% "tier1" & V$family %in% fams, ]
  if (all(T1$class == "PASS") && !control_failed) "W" else "U"
}
# The strict first draft (commit 368cbb1; ruling R7): all 30 level cells and cell K; M5, K2 and K3
# as attributable failures; W needs every deciding measure of L, O and A to PASS and no K2 or K3 rise.
strict_record <- function(cells, fams = c("coverage", "M5", "M5s", "M6", "K1", "K2", "K3")) {
  Vd <- V[V$cell %in% cells & V$decides & V$family %in% fams, ]
  P <- PR[PR$cell %in% cells & PR$family %in% fams, ]
  if (any(P$AF)) return("C")
  w <- all(Vd$class == "PASS") && all(P$W_ok[P$family %in% c("K2", "K3")]) && !control_failed
  if (w) "W" else "U"
}
record <- rule_record(dec_rule)
lab_spread <- function(cc) des$spread[match(cc, des$cell)]
cat(sprintf("\nDeciding cells (P5, ruling R2): spreads 0, .04 and \"sheet\" in all overlaps and both dependences, and cell K: %s\n",
            paste(dec_rule, collapse = ",")))
cat("\nTier-1 measures of L (P8, ruling R5; W and C rest on them):\n")
print(V[V$cell %in% dec_rule & V$proc == "L" & V$tier %in% "tier1", c("cell", "spread", "measure", "est", "m", "class")], row.names = FALSE, digits = 4)
cat("\nScreens of L (per-label coverage, and K1 in the check cells; they can give C, W does not rest on them):\n")
print(V[V$cell %in% dec_rule & V$proc == "L" & V$tier %in% "screen", c("cell", "spread", "measure", "est", "m", "class")], row.names = FALSE, digits = 4)
cat("\nPaired comparisons in the deciding cells (P8 step 2; AF_rule = attributable failure of the present rule):\n")
print(PR[PR$cell %in% dec_rule & PR$tier %in% c("tier1", "screen"),
         c("cell", "measure", "family", "tier", "L_class", "comparator", "comp_measure", "comp_class", "gap_est", "gap_m", "AF_rule")],
      row.names = FALSE, digits = 4)
AFr <- PR[PR$cell %in% dec_rule & PR$tier %in% c("tier1", "screen") & PR$AF_rule, ]
cat("\nAttributable failures:", if (nrow(AFr)) "" else "none", "\n")
if (nrow(AFr)) cat(sprintf("  cell %d: %s (%s; L %s; %s %s on %s; family %s)", AFr$cell, AFr$measure, AFr$tier, AFr$L_class, AFr$comparator,
                           AFr$comp_class, AFr$comp_measure, AFr$family), sep = "\n")
cat(sprintf("\nRECORD for entry 22-1 (default: moderator levels scored as tests): %s%s\n", record,
            if (control_failed) " (CONTROL FAILED printed above)" else ""))
cat(switch(record,
  C = "  C: the default is to change. The cells, measures and families that gave it are listed above. Whether and how the sheet changes is the maintainer's decision (P12).\n",
  W = paste0("  W: the default has a warrant from this pre-specified simulation, for the sheet with md5 5862b108056e5f70d1bdf864b62d001f only (rule 5). ",
             "Scope: every tier-1 measure of L (M1, pooled M3, M4, M5s, M6 and M7; in cell K M1, M3, M4, M6 and M7) passed in the deciding cells ",
             "(spreads 0, .04 and \"sheet\"; every overlap of Somoray, with McEachan and Li at overlap 0; both dependences; and cell K), ",
             "no screen gave an attributable failure, and no control failed; within the scope of P14 and ",
             "at the resolution printed beside each measure. M5, K2, K3 and the spreads .08 and .16 do not enter it (P18). ",
             "A screen listed below under \"no warrant for this measure\" as FAIL is a known failure of L that the run does not attribute to the levels. ",
             "The record does not carry to any other sheet.\n"),
  U = "  U: unresolved, no warrant (rule 4). Any action is the maintainer's decision (P12).\n"))
if (record == "C") cat("  Families with an attributable failure:", paste(sort(unique(AFr$family)), collapse = ", "), "\n")
if (record == "U") {
  T1 <- V[V$cell %in% dec_rule & V$proc == "L" & V$tier %in% "tier1", ]
  un <- T1[T1$class == "UNRESOLVED", ]
  fl <- T1[T1$class == "FAIL", ]
  if (nrow(un)) cat(sprintf("  U because %d tier-1 measures of L are UNRESOLVED.\n", nrow(un)))
  if (nrow(fl)) cat(sprintf("  U because %d tier-1 measures of L FAIL without an attributable failure (the comparator also fails or is unresolved, and the gap is not resolved: a limit that the run does not attribute to the levels).\n", nrow(fl)))
  if (control_failed) cat("  U because a control failed.\n")
  if (nrow(un) + nrow(fl)) { cat("  Tier-1 measures of L that are not PASS:\n"); print(rbind(un, fl)[, c("cell", "spread", "measure", "class")], row.names = FALSE) }
}
# Rule 4 (P2, ruling R6): a screen of L that is UNRESOLVED, or FAILs without an attributable failure,
# has no warrant; it is listed whatever the record.
scr <- V[V$cell %in% dec_rule & V$proc == "L" & V$tier %in% "screen" & V$class != "PASS", ]
if (nrow(scr)) {
  afk <- paste(AFr$cell, AFr$measure)
  scr <- scr[!paste(scr$cell, scr$measure) %in% afk, ]
}
cat(sprintf("\nNo warrant for this measure (screens of L that are UNRESOLVED, or FAIL without an attributable failure; rule 4): %s\n",
            if (nrow(scr)) "" else "none"))
if (nrow(scr)) print(scr[, c("cell", "spread", "measure", "class")], row.names = FALSE)

## ---------------------------------------------------------------- reported, never deciding (P8, ruling R7)
cat("\n--- Reported only; none of the following changes the record ---\n")
cat(sprintf("The strict first draft (commit 368cbb1: all 30 level cells and cell K; M5, K2 and K3 as attributable failures; W needing every deciding measure of L, O and A): %s\n",
            strict_record(des$cell)))
cat("Record of the present rule from each family alone, in the deciding cells (K1 is a screen family with no tier-1 measure: AF or no AF):\n")
for (fam in FAMS_RULE) cat(sprintf("  %-8s %s\n", fam, if (fam == "K1") { if (rule_record(dec_rule, fam) == "C") "AF" else "no AF" } else rule_record(dec_rule, fam)))
add08 <- des$cell[des$mode == "levels" & des$spread == "0.08"]
add16 <- des$cell[des$mode == "levels" & des$spread == "0.16"]
cat(sprintf("Present rule with the cells of spread .08 added: %s; with .08 and .16 added: %s\n",
            rule_record(c(dec_rule, add08)), rule_record(c(dec_rule, add08, add16))))
cat("\nSensitivity map, spreads .08 and .16 (run and classified as the deciding cells; never deciding, ruling R2):\n")
print(V[V$cell %in% c(add08, add16) & V$proc == "L" & V$tier %in% c("tier1", "screen"), c("cell", "spread", "measure", "tier", "est", "m", "class")],
      row.names = FALSE, digits = 4)
sm <- PR[PR$cell %in% c(add08, add16) & PR$tier %in% c("tier1", "screen") & PR$AF_rule, ]
cat("  attributable failures there:", if (nrow(sm)) "" else "none", "\n")
if (nrow(sm)) cat(sprintf("    cell %d (spread %s): %s (%s)", sm$cell, lab_spread(sm$cell), sm$measure, sm$tier), sep = "\n")
cat("\nM5, the overall-only reading (reported, ruling R1), and the paired rises K2 and K3 with their Monte Carlo SEs (reported, ruling R4):\n")
print(PR[PR$family %in% c("M5", "K2", "K3"), c("cell", "measure", "family", "L_class", "comp_class", "gap_est", "gap_m", "AF", "W_ok")],
      row.names = FALSE, digits = 4)
cat("\nAll deciding measures of the strict first draft (L and O in the 30 level cells; L and A in cell K; K1 in the 6 check cells):\n")
print(V[V$decides, c("cell", "spread", "proc", "measure", "est", "m", "class")], row.names = FALSE, digits = 4)
pe <- V[V$cell %in% dec_rule & V$proc == "L" & V$tier %in% "tier1", ]
pe_in <- ifelse(pe$family %in% c("M5", "M5s", "M6"), pe$est >= K$band_miss[1] & pe$est <= K$band_miss[2],
                pe$est >= K$band_cov[1] & pe$est <= K$band_cov[2])
cat(sprintf("Point-estimate reading (no MC SE): %d of %d tier-1 values of L in the deciding cells lie inside their band\n", sum(pe_in, na.rm = TRUE), length(pe_in)))
cat("\nGate G4 detail and the oracle's M6 (reported):\n")
print(V[V$proc %in% c("oracle", "oracle_L"), c("cell", "proc", "measure", "est", "m")], row.names = FALSE, digits = 4)
cat("\nSE ratio (mean stated SE / within-block SD of mean skill), bias of mean skill against the overall-only target in units of the mean SE,\n")
cat("and, for L beside M5s, L's mean skill minus Lsh's in units of L's mean SE and of L's within-block SD (reported; P7, P8):\n")
sr <- do.call(rbind, lapply(des$cell[des$mode == "levels"], function(cc) {
  pp <- perprog[[as.character(cc)]]
  do.call(rbind, lapply(setdiff(names(pp), "oracle"), function(pn) {
    x <- pp[[pn]]
    wsd <- sqrt(mean(tapply(x$S, x$block, stats::var, na.rm = TRUE), na.rm = TRUE))
    bias <- mean(tapply(x$S - pp$O$S, x$block, mean, na.rm = TRUE), na.rm = TRUE)
    bsh <- if (pn == "L" && !is.null(pp$Lsh)) mean(tapply(x$S - pp$Lsh$S, x$block, mean, na.rm = TRUE), na.rm = TRUE) else NA_real_
    data.frame(cell = cc, proc = pn, se_ratio = mean(x$SE, na.rm = TRUE) / wsd, bias_in_se = bias / mean(x$SE, na.rm = TRUE),
               L_minus_Lsh_in_se = bsh / mean(x$SE, na.rm = TRUE), L_minus_Lsh_in_wsd = bsh / wsd)
  }))
}))
print(sr, row.names = FALSE, digits = 3)
cat("\nOptions c2 (A), both (B), d1, d2 and the shadow Lsh, under the same classification (reported for the maintainer's choice):\n")
print(V[!V$decides & V$proc %in% c("A", "B", "d1", "d2", "Lsh") & !grepl("reading", V$measure), c("cell", "proc", "measure", "est", "m", "class")],
      row.names = FALSE, digits = 4)
cat("\nt-readings (critical value t with scored sources - 1 df) and the reported checks:\n")
print(V[(grepl("reading", V$measure) & V$proc %in% c("L", "O")) | V$family == "reported" & grepl("check", V$measure),
        c("cell", "proc", "measure", "est", "m", "class")], row.names = FALSE, digits = 4)
utils::write.csv(V, file.path(OUT, "verdict.csv"), row.names = FALSE)
utils::write.csv(PR, file.path(OUT, "verdict-paired.csv"), row.names = FALSE)
cat("\nverdict.csv and verdict-paired.csv written under", OUT, "\n")
quit(status = 0L, save = "no")
