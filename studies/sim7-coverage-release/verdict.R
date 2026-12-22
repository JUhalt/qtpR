# sim7-coverage-release. Applies the decision rule of protocol.md, section 7 (the rule of CHA-044,
# unchanged), to a FULL run's cells.csv, and then the coverage reading of section 11: does the
# record of CHA-044 cover the bundled sheet? A copy of studies/sim3-defaults/CHA-044/verdict.R;
# protocol.md, "Differences from CHA-044", lists every change.
#
# Rscript verdict.R --out=<output folder of run.R>      (or --cells=<path to cells.csv>,
#                                                        or that folder or file as the only argument)
#                   [--cha044=<cells.csv of the CHA-044 full run>]
#
# --cha044 (or the environment variable QTPR_CHA044_CELLS) compares the 2,925 cells that do not
# depend on the sheet with the CHA-044 run, and says whether the file is that run (md5). It does
# not decide. The protocol's verdict command always gives it (section 10): without it, a NOT
# COVERED cannot be read as a statement about the sheet (section 11).
# Every number below is quoted from protocol.md. Nothing is chosen here.
# Exit status: 0 verdict printed; 2 not a full run or unreadable; 3 a gate failed (invalid run).

## ---- fixed numbers (protocol.md, section 7, "Fixed numbers")
COV_P <- .025; COV_MIN_N <- 5; COV_WARN_N <- 10
TOL <- 1e-6          # an exact rate exceeds a bound b when it is above b + TOL
NUM <- 1e-8          # largest quadrature error allowed
GATE <- .01          # family-wise level of the consistency gate
## ---- the two thresholds of the rule as written on 2026-12-11. Since the review of 2026-12-18
## ---- they are printed as an indication and decide nothing (protocol.md, section 7).
MARGIN <- .02            # gain in mean power the joint test had to show over Bonferroni
LIBERAL <- 1.5 * COV_P   # .0375, upper limit of Bradley's liberal band applied to cov_p
## ---- the full design (protocol.md, sections 4 and 7)
N_CELLS <- 3044L; N_EXACT <- 2400L; N_SIM <- 644L; REPS <- 50000L
N_STEP1 <- 482L; N_POWER <- 960L; N_TRIGGER <- 92L; N_CONFIRM <- 276L; M_G3 <- 10764L
SEED <- 4404401L; SEED2 <- 4404402L      # the full run's seed base, and the base of --reseed
PROCS <- c("D", "B", "J", "S")
G_TPB <- 12L                             # tested groups of each TPB layout on the release sheet (protocol.md, section 3)
## ---- the pins of run.R, values of the repository at commit 1d9a567. Reported here; run.R
## ---- stops on any other value.
TPB_MD5 <- "7b26e1ad2c1bf1606216d6fd38805517"     # inst/extdata/tpb.csv, the release sheet
PKG_STAMP <- "24290368ebc596cc54d53ed6ef371a7e"   # "pkg:" part of the code stamp (md5 of package_md5.txt)
## ---- the record of CHA-044 that the coverage reading compares with (protocol.md, section 11),
## ---- from studies/sim3-defaults/report/sections/CHA-044.md and the CHA-044 cells.csv
## ---- (md5 8e58a1e29076584a4a68d617481308e5): its verdict line, and the layouts that depend on the
## ---- sheet (tpbsizes, tpb_commitment, tpb_reference) and were blind, per kept procedure and direction.
CHA044_CELLS_MD5 <- "8e58a1e29076584a4a68d617481308e5"      # cells.csv of the CHA-044 full run
CHA044_VERDICT <- "1-EITHER ; B: 2-CAP-BLIND ; J: 2-CAP-BLIND"
CHA044_BLIND <- list(B = c("narrow: tpbsizes G=20 r2=0.8", "narrow: tpbsizes G=50 r2=0.8"),
                     J = c("narrow: tpbsizes G=20 r2=0.8", "narrow: tpbsizes G=50 r2=0.8"))
## ---- the entries of C2 that CHA-044's published layouts leave open (protocol.md, section 14).
## ---- Any other change of the list contradicts them. Used for a printed remark only.
OPEN_C2 <- list(B = c("narrow: tpbsizes G=50 r2=0.64", paste0("wide: tpbsizes G=", c(5, 20, 50), " r2=0.8")),
                J = paste0("wide: tpbsizes G=", c(5, 20, 50), " r2=0.8"))
N_SHEET_FREE <- 2925L                    # cells 1-2925 (exact arm and `equal`) do not depend on the sheet

options(width = 200)
args <- commandArgs(TRUE)
die <- function(status, ...) { cat("\nSTOP: ", ..., "\n", sep = ""); quit(save = "no", status = status) }
val <- function(name) { h <- grep(paste0("^--", name, "="), args, value = TRUE); if (length(h)) sub("^--[a-z0-9]+=", "", h[1L]) else NA }
path <- val("cells")
if (is.na(path)) path <- val("out")
if (is.na(path) && length(args) == 1L && !grepl("^--", args)) path <- args
if (is.na(path)) die(2L, "usage: Rscript verdict.R --out=<output folder of a full run> [--cha044=<CHA-044 cells.csv>]")
if (dir.exists(path)) path <- file.path(path, "cells.csv")
if (!file.exists(path)) die(2L, "no cells.csv at ", path, " (run.R writes it when every cell is finished)")
cha044 <- val("cha044")
if (is.na(cha044)) cha044 <- Sys.getenv("QTPR_CHA044_CELLS", unset = NA_character_)
if (!is.na(cha044) && !nzchar(cha044)) cha044 <- NA_character_
d <- utils::read.csv(path, stringsAsFactors = FALSE)
self <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
cat("sim7-coverage-release verdict | ", normalizePath(path, winslash = "/"), "\n", sep = "")
cat("md5 cells.csv: ", unname(tools::md5sum(path)), "\n", sep = "")
if (length(self) == 1L && file.exists(self)) cat("md5 verdict.R: ", unname(tools::md5sum(self)), "\n", sep = "")

## ---- G0: a full run of the protocol's design, by one version of the code
if (!"mode" %in% names(d) || anyNA(d$mode) || any(d$mode != "full"))
  die(2L, "this is pilot output (mode = ", paste(unique(d$mode), collapse = ", "),
      "). The decision rule applies to a full run only. No verdict.")
pc <- function(...) as.vector(outer(c(...), PROCS, paste0))
ps <- function(pre, suf) as.vector(outer(pre, paste0(PROCS, suf), paste0))
need_cols <- c("cell", "arm", "layout", "n", "G", "loading", "scenario", "reps", "n_null_groups", "n_alt_groups", "cov_p",
               "cov_min_n", "cov_warn_n", "num_err", "marg_err", "n_verdict_pairs", "n_direct", "n_direct_mismatch",
               "tpb_identity", "seed_base", "stamp", "chk_mean_z", "chk_mean_z2", "chk_load", "chk_mean_z_mcse",
               "chk_mean_z2_mcse", "chk_load_mcse", "chk_load_exp",
               pc("ex_null_narrow_", "ex_null_wide_", "ex_null_narrow_max_", "ex_null_wide_max_", "ex_alt_correct_",
                  "g_null_narrow_", "g_null_wide_", "g_alt_correct_", "p_null_any_flag_"),
               ps(c("ex_p_narrow_warn_", "ex_p_wide_warn_", "p_null_narrow_warn_", "p_null_wide_warn_", "p_null_any_warn_",
                    "g_alt_warn_", "p_alt_warn_", "n_null_warn_", "ex_att_narrow_", "ex_att_wide_"), "_none"),
               ps(c("ex_ub_narrow_", "ex_ub_wide_", "p_null_narrow_warn_", "p_null_wide_warn_", "p_null_any_warn_",
                    "g_alt_warn_", "p_alt_warn_", "n_null_warn_", "ex_att_narrow_", "ex_att_wide_", "ex_poss_narrow_",
                    "ex_poss_wide_"), "_H1"),
               ps(c("p_null_any_warn_", "g_alt_warn_", "p_alt_warn_"), "_H2"))
if (!all(need_cols %in% names(d)))
  die(2L, "not a cells.csv of this run.R: columns missing (", paste(utils::head(setdiff(need_cols, names(d)), 5L), collapse = ", "), " ...). No verdict.")
# the design of protocol.md, section 4, rebuilt here; cell ids in this order
sc5 <- c("null", "narrow_125", "narrow_167", "wide_080", "wide_060"); sc7 <- c(sc5, "mixed_narrow", "mixed_wide")
ld <- c(0, .25, .50, .64, .80)
g1 <- expand.grid(n = 5:100, loading = ld, scenario = sc5, stringsAsFactors = FALSE)
g2 <- expand.grid(n = c(5L, 10L, 20L, 50L, 100L), G = c(5L, 20L, 50L), loading = ld, scenario = sc7, stringsAsFactors = FALSE)
g3 <- expand.grid(G = c(5L, 20L, 50L), loading = ld, scenario = sc7, stringsAsFactors = FALSE)
g4 <- expand.grid(layout = c("tpb_commitment", "tpb_reference"), scenario = sc7, stringsAsFactors = FALSE)
key <- function(arm, layout, n, G, loading, scenario) paste(arm, layout, n, G, loading, scenario)
want <- c(key("exact", "single", g1$n, NA, g1$loading, g1$scenario), key("sim", "equal", g2$n, g2$G, g2$loading, g2$scenario),
          key("sim", "tpbsizes", NA, g3$G, g3$loading, g3$scenario), key("sim", g4$layout, NA, G_TPB, NA, g4$scenario))
d <- d[order(d$cell), ]
sim <- d[d$arm %in% "sim", ]; ex <- d[d$arm %in% "exact", ]
Gt <- ifelse(grepl("^tpb_", sim$layout), G_TPB, sim$G)
k1 <- ifelse(sim$scenario == "null", 0, ifelse(grepl("^mixed", sim$scenario), ceiling(.2 * Gt), Gt))
g0 <- c(cells = nrow(d) == N_CELLS && identical(as.integer(d$cell), seq_len(N_CELLS)),
        design = nrow(d) == N_CELLS && identical(key(d$arm, d$layout, d$n, d$G, d$loading, d$scenario), want),
        exact = nrow(ex) == N_EXACT, sim = nrow(sim) == N_SIM,
        reps = nrow(sim) > 0L && !anyNA(sim$reps) && all(sim$reps == REPS),
        thresholds = !anyNA(d[c("cov_p", "cov_min_n", "cov_warn_n")]) && all(d$cov_p == COV_P) && all(d$cov_min_n == COV_MIN_N) &&
          all(d$cov_warn_n == COV_WARN_N),
        groups = nrow(sim) == N_SIM && !anyNA(sim$n_null_groups) && !anyNA(sim$n_alt_groups) && all(sim$n_alt_groups == k1) &&
          all(sim$n_null_groups == Gt - k1) && !anyNA(ex$n_null_groups) && all(ex$n_null_groups + ex$n_alt_groups == 1),
        stamp = !anyNA(d$stamp) && all(nzchar(d$stamp)) && length(unique(d$stamp)) == 1L,
        seed = !anyNA(sim$seed_base) && all(sim$seed_base %in% c(SEED, SEED2)))
if (!all(g0)) die(2L, "not the full design of the protocol, computed by one version of the code (failed: ",
                  paste(names(g0)[!g0], collapse = ", "), "). No verdict.")
cat("code stamp of every cell: ", d$stamp[1L], "\n", sep = "")
if (length(self) == 1L && file.exists(file.path(dirname(self), "run.R"))) {
  m_run <- unname(tools::md5sum(file.path(dirname(self), "run.R")))
  cat("run.R next to this script: md5 ", m_run, if (grepl(paste0("run:", m_run), d$stamp[1L], fixed = TRUE))
    " (the run.R of the stamp)" else " (NOT the run.R of the stamp: the cells were computed by another version)", "\n", sep = "")
}
# Which TPB sheet the TPB cells describe: package_md5.txt next to cells.csv lists the md5 of the
# sheet; it is the file whose md5 is the "pkg:" part of the stamp, so the two are checked together.
pkg_part <- sub("^.* pkg:", "", d$stamp[1L])
cat("package stamp of the cells: ", pkg_part, if (identical(pkg_part, PKG_STAMP)) " (the repository's at 1d9a567, as pinned in run.R)" else
  paste0(" (NOT the pinned ", PKG_STAMP, ")"), "\n", sep = "")
pmf <- file.path(dirname(path), "package_md5.txt")
sheet <- if (file.exists(pmf) && identical(unname(tools::md5sum(pmf)), pkg_part)) {
  l <- grep(" inst/extdata/tpb\\.csv$", readLines(pmf, warn = FALSE), value = TRUE)
  if (length(l) == 1L) sub(" .*$", "", l) else NA_character_
} else NA_character_
cat("TPB sheet described by the TPB cells (tpb_commitment, tpb_reference): ",
    if (is.na(sheet)) paste0("cannot be identified (", if (!file.exists(pmf)) "no package_md5.txt next to cells.csv" else
      "package_md5.txt next to cells.csv is not the file of the stamp", ")") else
      paste0("inst/extdata/tpb.csv with md5 ", sheet, if (identical(sheet, TPB_MD5))
        " (the release sheet, as pinned in run.R)" else
        paste0(" (NOT the pinned release sheet ", TPB_MD5, ")")), "\n", sep = "")
reseeded <- sim$cell[sim$seed_base == SEED2]
if (length(reseeded)) cat("cells recomputed with the second seed base ", SEED2, " (protocol.md, section 7, step 0): ",
                          paste(reseeded, collapse = ", "), "\n", sep = "")

fmt <- function(x, k = 4) formatC(x, format = "f", digits = k)
exceeds <- function(x, b) x > b + TOL
gate_fail <- character()

## ---- G1: the package's own functions give the tabulated verdicts
tp <- sim[grepl("^tpb_", sim$layout), ]
g1bad <- c(pairs = sum(is.na(d$n_verdict_pairs) | d$n_verdict_pairs <= 0),
           few = sum(is.na(sim$n_direct) | is.na(sim$n_direct_mismatch) | sim$n_direct < 100),
           mismatch = sum(sim$n_direct_mismatch != 0, na.rm = TRUE), tpb = sum(!tp$tpb_identity %in% TRUE))
if (any(g1bad > 0))
  gate_fail <- c(gate_fail, sprintf("G1 package path: %d cells without a recorded chk_verdict() check of the count pairs, %d cells with a mismatch between chk_coverage()/chk_verdict()/chk_verdict_joint()/chk_coverage_holm() and the tabulated verdicts, %d cells with fewer than 100 group verdicts recomputed or a missing count, %d TPB cells without the recorded TPB identity",
                                    g1bad[["pairs"]], g1bad[["mismatch"]], g1bad[["few"]], g1bad[["tpb"]]))
## ---- G2: numerical
if (anyNA(d$num_err) || anyNA(d$marg_err) || max(d$num_err) > NUM || max(d$marg_err) > NUM)
  gate_fail <- c(gate_fail, sprintf("G2 numerical: largest quadrature error %.2e, largest marginal error %.2e (limit %.0e), %d cells without a value",
                                    max(d$num_err, na.rm = TRUE), max(d$marg_err, na.rm = TRUE), NUM,
                                    sum(is.na(d$num_err) | is.na(d$marg_err))))
## ---- G3: simulation against exact values
# every compared value must be present exactly where the design has it
m0 <- sim$n_null_groups > 0; a1 <- sim$n_alt_groups > 0
wrong <- character()
pres <- function(cols, need) for (cc in cols) if (any(is.na(sim[[cc]]) == need)) wrong <<- c(wrong, cc)
pres(c(pc("g_null_narrow_", "g_null_wide_", "ex_null_narrow_", "ex_null_wide_"),
       ps(c("p_null_narrow_warn_", "p_null_wide_warn_", "ex_p_narrow_warn_", "ex_p_wide_warn_"), "_none"),
       ps(c("p_null_narrow_warn_", "p_null_wide_warn_", "ex_ub_narrow_", "ex_ub_wide_"), "_H1")), m0)
pres(pc("g_alt_correct_", "ex_alt_correct_"), a1)
pres(c("chk_mean_z", "chk_mean_z2", "chk_load", "chk_mean_z_mcse", "chk_mean_z2_mcse", "chk_load_mcse", "chk_load_exp"), rep(TRUE, nrow(sim)))
two_sided <- function(x, N, p) pmin(1, 2 * pmin(stats::pbinom(x, N, p), stats::pbinom(x - 1, N, p, lower.tail = FALSE)))
upper <- function(x, N, p) stats::pbinom(x - 1, N, p, lower.tail = FALSE)
cmp <- list()
add <- function(rows, simcol, excol, N, kind) {
  ok <- !is.na(rows[[simcol]]) & !is.na(rows[[excol]])
  if (!any(ok)) return(invisible())
  r <- rows[ok, ]; Nn <- N[ok]; x <- round(r[[simcol]] * Nn); p <- pmin(1, pmax(0, r[[excol]]))
  cmp[[length(cmp) + 1L]] <<- data.frame(cell = r$cell, metric = simcol, sim = r[[simcol]], exact = r[[excol]],
                                         p = if (kind == "two") two_sided(x, Nn, p) else upper(x, Nn, p),
                                         stringsAsFactors = FALSE)
}
for (P in PROCS) {
  add(sim, paste0("g_null_narrow_", P), paste0("ex_null_narrow_", P), sim$reps * sim$n_null_groups, "two")
  add(sim, paste0("g_null_wide_", P), paste0("ex_null_wide_", P), sim$reps * sim$n_null_groups, "two")
  add(sim, paste0("g_alt_correct_", P), paste0("ex_alt_correct_", P), sim$reps * sim$n_alt_groups, "two")
  add(sim, paste0("p_null_narrow_warn_", P, "_none"), paste0("ex_p_narrow_warn_", P, "_none"), sim$reps, "two")
  add(sim, paste0("p_null_wide_warn_", P, "_none"), paste0("ex_p_wide_warn_", P, "_none"), sim$reps, "two")
  add(sim, paste0("p_null_narrow_warn_", P, "_H1"), paste0("ex_ub_narrow_", P, "_H1"), sim$reps, "upper")
  add(sim, paste0("p_null_wide_warn_", P, "_H1"), paste0("ex_ub_wide_", P, "_H1"), sim$reps, "upper")
}
mom <- function(col, expect) {
  ok <- !is.na(sim[[col]]) & !is.na(sim[[paste0(col, "_mcse")]]) & !is.na(expect)
  z <- (sim[[col]][ok] - expect[ok]) / sim[[paste0(col, "_mcse")]][ok]
  cmp[[length(cmp) + 1L]] <<- data.frame(cell = sim$cell[ok], metric = col, sim = sim[[col]][ok], exact = expect[ok],
                                         p = 2 * stats::pnorm(-abs(z)), stringsAsFactors = FALSE)
}
mom("chk_mean_z", rep(0, nrow(sim))); mom("chk_mean_z2", rep(1, nrow(sim))); mom("chk_load", sim$chk_load_exp)
cmp <- do.call(rbind, cmp)
M <- nrow(cmp)
worst <- cmp[order(cmp$p), ][seq_len(min(5L, M)), ]
g3_cells <- sort(unique(cmp$cell[is.na(cmp$p) | cmp$p < GATE / M_G3]))
if (length(wrong) || M != M_G3)
  gate_fail <- c(gate_fail, sprintf("G3 missing values: %d comparisons can be made, the protocol has %d; columns with a value missing or out of place: %s",
                                    M, M_G3, if (length(wrong)) paste(utils::head(unique(wrong), 8L), collapse = ", ") else "none"))
if (length(g3_cells))
  gate_fail <- c(gate_fail, sprintf("G3 consistency: %d of %d comparisons have a tail probability below %.2e, in cells %s",
                                    sum(is.na(cmp$p) | cmp$p < GATE / M_G3), M, GATE / M_G3, paste(g3_cells, collapse = ",")))
## ---- the exact values that the rule reads must all be there
s1 <- rbind(ex[ex$scenario == "null", ], tp[tp$scenario == "null", ])
pw <- ex[ex$scenario %in% c("narrow_125", "narrow_167"), ]
trig <- sim[sim$scenario == "null", ]
conf <- sim[sim$scenario %in% c("null", "mixed_narrow", "mixed_wide"), ]
if (nrow(s1) != N_STEP1 || nrow(pw) != N_POWER || nrow(trig) != N_TRIGGER || nrow(conf) != N_CONFIRM)
  die(2L, "the cells of Step 1 and Step 2 are not those of the protocol. No verdict.")
nmiss <- c("Step 1 rates" = sum(is.na(s1[pc("ex_null_narrow_max_", "ex_null_wide_max_")])),
           "Step 1 power" = sum(is.na(pw[pc("ex_alt_correct_")])),
           "Step 2 rates without adjustment" = sum(is.na(trig[ps(c("ex_p_narrow_warn_", "ex_p_wide_warn_"), "_none")])),
           "Step 2 bounds under the cap" = sum(is.na(conf[ps(c("ex_ub_narrow_", "ex_ub_wide_"), "_H1")])),
           "Step 2 Holm flags" = sum(is.na(trig[ps(c("ex_poss_narrow_", "ex_poss_wide_"), "_H1")])))
if (any(nmiss > 0))
  gate_fail <- c(gate_fail, paste0("missing exact values that the rule reads: ",
                                   paste(sprintf("%s %d", names(nmiss)[nmiss > 0], nmiss[nmiss > 0]), collapse = ", ")))

cat(sprintf("\nGates. G0 full design, one code stamp: ok. G1 package path: %s count pairs through chk_verdict() and chk_verdict_joint(); %d group verdicts recomputed, %d programs with a mismatch.\n",
            format(sum(d$n_verdict_pairs, na.rm = TRUE), big.mark = ","), sum(sim$n_direct, na.rm = TRUE), sum(sim$n_direct_mismatch, na.rm = TRUE)))
cat(sprintf("G2 numerical: largest quadrature error %.2e, largest marginal error %.2e (limit %.0e).\n",
            max(d$num_err, na.rm = TRUE), max(d$marg_err, na.rm = TRUE), NUM))
cat(sprintf("G3 consistency: %d comparisons (protocol: %d), limit %.2e, smallest tail probability %.2e.\n", M, M_G3, GATE / M_G3,
            min(cmp$p, na.rm = TRUE)))
cat("   The five smallest:\n"); print(worst, row.names = FALSE, digits = 5)
if (length(gate_fail)) {
  only_g3 <- length(gate_fail) == 1L && grepl("^G3 consistency", gate_fail)
  again <- only_g3 && any(g3_cells %in% reseeded)
  die(3L, "INVALID RUN. ", paste(gate_fail, collapse = " | "), ". No decision is made. ",
      if (again) "A cell fails the consistency gate with the second seed base too: by protocol.md, section 7, step 0, this is a real discrepancy between the simulation and the exact values. Find the error." else
        if (only_g3) paste0("Find the error and rerun. If no error is found, protocol.md, section 7, step 0, allows one rerun of the failing cells with the second seed base: Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=<N> --reseed=",
                            paste(g3_cells, collapse = ","), " and then this script again.") else "Find the error and rerun.")
}

## ---- Step 1: within a group
mx <- function(P, dir) { v <- s1[[paste0("ex_null_", dir, "_max_", P)]]; i <- which.max(v); list(v = v[i], row = s1[i, ]) }
where <- function(r) if (r$layout == "single") sprintf("n = %d, loading r^2 = %s", r$n, format(r$loading)) else r$layout
size <- lapply(PROCS, mx, dir = "narrow"); names(size) <- PROCS
over <- vapply(size, function(s) exceeds(s$v, COV_P), logical(1))
n_over <- vapply(PROCS, function(P) sum(exceeds(s1[[paste0("ex_null_narrow_max_", P)]], COV_P)), 0L)
out1 <- if (!over[["D"]]) "1-KEEP" else if (!over[["B"]] && !over[["J"]]) "1-EITHER" else
  if (!over[["B"]]) "1-BONFERRONI" else if (!over[["J"]]) "1-JOINT" else "1-NONE"
kept <- switch(out1, "1-KEEP" = "D", "1-NONE" = "D", "1-BONFERRONI" = "B", "1-JOINT" = "J", "1-EITHER" = c("B", "J"))
wide <- lapply(kept, mx, dir = "wide"); names(wide) <- kept
wide_defect <- kept[vapply(wide, function(w) exceeds(w$v, COV_P), logical(1))]
# power: the mean of 2026-12-11 over the 960 exact cells, and the same mean in two subsets
power <- vapply(PROCS, function(P) mean(pw[[paste0("ex_alt_correct_", P)]]), 0)
gain <- power[["J"]] - power[["B"]]
lo <- pw[pw$loading <= .5, ]
tpa <- tp[tp$scenario %in% c("narrow_125", "narrow_167"), ]
gain_lo <- mean(lo$ex_alt_correct_J) - mean(lo$ex_alt_correct_B)
gain_tpb <- mean(tpa$ex_alt_correct_J) - mean(tpa$ex_alt_correct_B)
nar_sim <- sim[grepl("narrow", sim$scenario), ]
gain_cap <- mean(nar_sim$g_alt_warn_J_H1 - nar_sim$g_alt_warn_B_H1); gain_unc <- mean(nar_sim$g_alt_warn_J_none - nar_sim$g_alt_warn_B_none)
tpm <- tp[tp$scenario == "mixed_narrow", ]

cat("\nStep 1. Per-group rate of \"too narrow\" under the null, known loadings (exact; 482 cells; bound cov_p = .025).\n")
for (P in PROCS) cat(sprintf("  %s: largest %s at %s; above the bound in %d of %d cells%s\n", P, fmt(size[[P]]$v, 7),
                             where(size[[P]]$row), n_over[[P]], N_STEP1, if (P == "S") " (reported only)" else ""))
for (P in kept) cat(sprintf("  Per-group rate of \"too wide\" for %s: largest %s at %s.\n", P, fmt(wide[[P]]$v, 7), where(wide[[P]]$row)))
cat("  OUTCOME: ", out1, if (length(wide_defect)) paste0(" and 1-WIDE-DEFECT(", paste(wide_defect, collapse = ","), ")") else "", "\n", sep = "")
cat("  The rule says: ", switch(out1,
  "1-KEEP" = "keep the default verdict rule.",
  "1-EITHER" = "a remedy is required. Both remedies of the register, cov_p/2 for each narrow test (B) and one test of the joint count (J), hold the per-group rate at cov_p. The test does not choose between them: the maintainer chooses.",
  "1-BONFERRONI" = "use cov_p/2 for each narrow test (Bonferroni). The joint test does not hold the rate in these computations, which contradicts its construction: check the computation before acting.",
  "1-JOINT" = "use one test of the joint count (procedure J). Bonferroni does not hold the rate in these computations, which contradicts Bonferroni's inequality: check the computation before acting.",
  "1-NONE" = "neither remedy of the register holds the per-group rate in these computations. No change follows from this test. The maintainer decides."),
  "\n", sep = "")
if (length(wide_defect)) cat("  1-WIDE-DEFECT: the single \"too wide\" test does not hold its level. This is a defect of the null distribution, not of the verdict rule. No remedy of the register applies. The maintainer decides.\n")
cat("  Scope: the rates are certified for the check's own null with known loadings. In a fitted program tau is estimated from the same rows; the rate there is not tested here (register entry PRG-019).\n")
cat("  For the maintainer's choice between B and J (not deciding):\n")
cat(sprintf("    Mean power of the verdict against intervals 20%% and 40%% too narrow (960 exact cells): D %s, B %s, J %s, S %s. J - B: %s.\n",
            fmt(power[["D"]]), fmt(power[["B"]]), fmt(power[["J"]]), fmt(power[["S"]]), fmt(gain)))
cat(sprintf("    J - B in the 576 exact cells with loading r^2 <= .5: %s. In the two TPB layouts (4 cells): %s.\n", fmt(gain_lo), fmt(gain_tpb)))
cat(sprintf("    J - B in the per-group probability of a correct WARNING, simulated, mean over the %d cells with too-narrow groups: without adjustment %s, under the Holm cap %s.\n",
            nrow(nar_sim), fmt(gain_unc), fmt(gain_cap)))
for (i in seq_len(nrow(tpm))) cat(sprintf("    %s, %d of %d relations 40%% too narrow: correct warning per group, B %s -> %s under the cap, J %s -> %s (Monte Carlo SE at most %s).\n",
                                           tpm$layout[i], as.integer(tpm$n_alt_groups[i]), G_TPB,
                                           fmt(tpm$g_alt_warn_B_none[i]), fmt(tpm$g_alt_warn_B_H1[i]), fmt(tpm$g_alt_warn_J_none[i]),
                                           fmt(tpm$g_alt_warn_J_H1[i]), fmt(max(tpm$g_alt_warn_B_none_mcse[i], tpm$g_alt_warn_J_none_mcse[i]))))

## ---- Step 2: across groups, for every procedure that Step 1 keeps
step2 <- function(P) {
  w <- pmax(trig[[paste0("ex_p_narrow_warn_", P, "_none")]], trig[[paste0("ex_p_wide_warn_", P, "_none")]])
  u <- pmax(conf[[paste0("ex_ub_narrow_", P, "_H1")]], conf[[paste0("ex_ub_wide_", P, "_H1")]])
  i <- which.max(w); j <- which.max(u)
  # layouts in which the uncapped rule can warn and Holm can reject nothing, whatever the data
  blind <- function(dir) { a <- trig[[paste0("ex_att_", dir, "_", P, "_none")]]; !is.na(a) & a > 0 & trig[[paste0("ex_poss_", dir, "_", P, "_H1")]] == 0 }
  alone <- function(dir) { a <- trig[[paste0("ex_att_", dir, "_", P, "_none")]]; !is.na(a) & a > 0 & trig[[paste0("ex_att_", dir, "_", P, "_H1")]] == 0 }
  bn <- blind("narrow"); bw <- blind("wide")
  out <- if (!exceeds(w[i], COV_P)) "2-NONE-NEEDED" else if (exceeds(u[j], COV_P)) "2-CAP-UNCONFIRMED" else
    if (any(bn | bw)) "2-CAP-BLIND" else "2-CAP-HOLDS"
  old <- if (!exceeds(w[i], COV_P)) "2-NONE-NEEDED" else if (!exceeds(w[i], LIBERAL)) "2-REPORT" else
    if (!exceeds(u[j], COV_P)) "2-CAP" else "2-CAP-UNCONFIRMED"
  list(W = w[i], Wrow = trig[i, ], U = u[j], Urow = conf[j, ], out = out, old = old, n_over = sum(exceeds(w, COV_P)),
       bn = bn, bw = bw, an = alone("narrow"), aw = alone("wide"))
}
wh2 <- function(r) sprintf("%s%s, G = %d%s, %s", r$layout, if (is.na(r$n)) "" else sprintf(", n = %d", r$n), r$G,
                           if (is.na(r$loading)) "" else sprintf(", loading r^2 = %s", format(r$loading)), r$scenario)
wh3 <- function(r) sprintf("%s%s G=%d%s", r$layout, ifelse(is.na(r$n), "", sprintf(" n=%d", r$n)), r$G,
                           ifelse(is.na(r$loading), "", sprintf(" r2=%s", format(r$loading))))
SAY2 <- c(
  "2-NONE-NEEDED" = "no adjustment across groups is required.",
  "2-CAP-HOLDS" = "an adjustment across groups is required to hold the program-level rate of false warnings at cov_p. The Holm cap (H1: a note unless the Holm-adjusted p < cov_p; Holm within direction, over all tested groups of one forecaster) holds it, and a warning stays possible in every layout. Reporting the adjusted p alone leaves the rate at W. The register names both and gives no criterion for the price of the cap: the maintainer chooses, with the price printed below.",
  "2-CAP-BLIND" = "an adjustment across groups is required to hold the program-level rate of false warnings at cov_p. The Holm cap (H1) holds it, but in the layouts listed no data can produce a warning: there the cap as the register words it switches the warning off. The maintainer decides (report only; a cap with another family or level, which needs its own entry; or the cap with a documented blind region).",
  "2-CAP-UNCONFIRMED" = "an adjustment across groups is required, and the Holm cap does not hold the program-level rate with this procedure. Report the Holm-adjusted p as information only. The maintainer decides.")
s2 <- lapply(kept, step2); names(s2) <- kept
for (P in kept) {
  s <- s2[[P]]
  cat(sprintf("\nStep 2, procedure %s. Probability of at least one false warning per direction (exact).\n", P))
  cat(sprintf("  Without adjustment: largest W = %s at %s; above cov_p in %d of %d null cells.\n", fmt(s$W), wh2(s$Wrow), s$n_over, N_TRIGGER))
  cat(sprintf("  With the Holm cap (H1): largest upper bound U = %s at %s (%d null and mixed cells; bound .025).\n",
              fmt(s$U, 5), wh2(s$Urow), N_CONFIRM))
  cat(sprintf("  Layouts (of %d) in which the uncapped rule can warn and, under the cap, no data can produce a warning: narrow %d, wide %d.\n",
              N_TRIGGER, sum(s$bn), sum(s$bw)))
  if (any(s$bn | s$bw)) cat("    ", paste(wh3(trig[s$bn | s$bw, ]), collapse = "; "), "\n", sep = "")
  cat(sprintf("  Layouts in which no group with n >= 10 can reach a capped warning on its own evidence (another group must be rejected first): narrow %d, wide %d.\n",
              sum(s$an), sum(s$aw)))
  cat("  OUTCOME: ", s$out, "\n", sep = "")
  cat("  The rule says: ", SAY2[[s$out]], "\n", sep = "")
}

verdict_line <- paste0(out1, if (length(wide_defect)) paste0(" + 1-WIDE-DEFECT(", paste(wide_defect, collapse = ","), ")") else "", " ; ",
                       paste(sprintf("%s: %s", kept, vapply(s2, function(s) s$out, "")), collapse = " ; "))
cat("\nVERDICT: ", verdict_line, "\n", sep = "")
## ---- the rule as written on 2026-12-11, before any run: printed, not deciding
old1 <- if (!over[["D"]]) "1-KEEP" else
  if (!over[["B"]] && (over[["J"]] || gain < MARGIN)) "1-BONFERRONI" else
    if (!over[["J"]] && (over[["B"]] || gain >= MARGIN)) "1-JOINT" else "1-NONE"
oldP <- switch(old1, "1-KEEP" = "D", "1-NONE" = "D", "1-BONFERRONI" = "B", "1-JOINT" = "J")
cat("INDICATION, not deciding (the tie-breaks written on 2026-12-11: J over B when its mean power is higher by .02; the cap when W is above .0375): ",
    old1, " ; ", step2(oldP)$old, " with procedure ", oldP, "\n", sep = "")

## ---- the cells that do not depend on the sheet, against the CHA-044 run (protocol.md, section 10).
## ---- Same design, cell ids and seeds: equal values are expected. Computed here, because the text of
## ---- NOT COVERED uses it; printed at the end. It decides nothing.
compare_044 <- function(f) {
  none <- function(...) list(known = FALSE, nd_exact = NA_integer_, text = paste0(...))
  if (is.na(f)) return(none("not compared (no --cha044 and no QTPR_CHA044_CELLS; protocol.md, section 10, gives the verdict command with --cha044)."))
  if (!file.exists(f)) return(none("not compared (no file at ", f, ")."))
  m <- unname(tools::md5sum(f)); known <- identical(m, CHA044_CELLS_MD5)
  id <- paste0("md5 ", m, if (known) " (the CHA-044 run)" else paste0(" (NOT the CHA-044 run, whose cells.csv has md5 ", CHA044_CELLS_MD5, ")"))
  o <- tryCatch(utils::read.csv(f, stringsAsFactors = FALSE), error = function(e) NULL)
  if (is.null(o) || !"cell" %in% names(o)) return(none(id, "; not compared (the file is not a cells.csv of the CHA-044 design)."))
  o <- o[order(o$cell), ]
  a <- d[d$cell <= N_SHEET_FREE, ]; b <- o[o$cell <= N_SHEET_FREE, ]
  cols <- setdiff(intersect(names(a), names(b)), "stamp")
  if (nrow(a) != N_SHEET_FREE || nrow(b) != N_SHEET_FREE || !identical(as.integer(a$cell), as.integer(b$cell)) ||
      !identical(sort(setdiff(names(a), "stamp")), sort(cols)))
    return(none(id, "; not compared (the file is not a cells.csv of the CHA-044 design)."))
  nd <- 0; nx <- 0; md <- 0; cd <- character(); cells <- integer()
  for (cc in cols) {
    x <- a[[cc]]; y <- b[[cc]]
    same <- (is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & x == y)
    if (!all(same)) {
      nd <- nd + sum(!same); cd <- c(cd, cc); cells <- union(cells, a$cell[!same])
      if (grepl("^ex_", cc)) nx <- nx + sum(!same)
      if (is.numeric(x) && is.numeric(y)) md <- max(md, abs(x - y), na.rm = TRUE)
    }
  }
  list(known = known, nd_exact = nx,
       text = paste0(id, sprintf("; %d columns compared (all but the code stamp); ", length(cols)), if (nd == 0) "every value is the same." else
         sprintf("%d values differ, %d of them exact values (ex_ columns), in %d column(s) (%s) and %d cell(s) (%s), largest absolute difference %.3g.",
                 nd, nx, length(cd), paste(utils::head(cd, 6L), collapse = ", "), length(cells),
                 paste(utils::head(sort(cells), 10L), collapse = ", "), md)))
}
against <- compare_044(cha044)

## ---- the coverage reading (protocol.md, section 11): does the record of CHA-044 cover the bundled sheet?
# C1: the verdict line is CHA-044's. C2: in the layouts that depend on the sheet (tpbsizes and the
# two TPB layouts), the layouts that are blind under the cap, per kept procedure and direction,
# are CHA-044's. Both are comparisons of exact values with the rule of section 7; no new number.
sheet_dep <- trig$layout != "equal"
lab3 <- function(r) paste0(r$layout, " G=", r$G, ifelse(is.na(r$loading), "", paste0(" r2=", vapply(r$loading, as.character, ""))))
blind_set <- function(P) {               # as.character(): no blind layout gives an empty list, not NULL
  s <- s2[[P]]
  sort(as.character(c(if (any(s$bn & sheet_dep)) paste0("narrow: ", lab3(trig[s$bn & sheet_dep, ])),
                      if (any(s$bw & sheet_dep)) paste0("wide: ", lab3(trig[s$bw & sheet_dep, ])))), method = "radix")
}
c1 <- identical(verdict_line, CHA044_VERDICT)
bs <- if (c1) lapply(c(B = "B", J = "J"), blind_set) else NULL
differs <- if (c1) Filter(function(P) !identical(bs[[P]], sort(CHA044_BLIND[[P]], method = "radix")), c("B", "J")) else character()
c2 <- c1 && !length(differs)
coverage <- if (!c1) "NOT COVERED" else if (c2) "COVERED" else "COVERED, BLIND LIST CHANGED"
cat("\nCoverage reading (protocol.md, section 11): does the record of CHA-044 cover the bundled sheet?\n")
cat(sprintf("  C1. Verdict line of CHA-044: %s. This run: %s. %s.\n", CHA044_VERDICT, verdict_line, if (c1) "Same" else "DIFFERENT"))
if (c1) for (P in c("B", "J")) {
  more <- setdiff(bs[[P]], CHA044_BLIND[[P]]); gone <- setdiff(CHA044_BLIND[[P]], bs[[P]])
  cat(sprintf("  C2, %s. Layouts that depend on the sheet and are blind under the cap: %s. CHA-044: %s. %s\n", P,
              if (length(bs[[P]])) paste(bs[[P]], collapse = "; ") else "none", paste(CHA044_BLIND[[P]], collapse = "; "),
              if (!length(more) && !length(gone)) "Same." else paste0("DIFFERENT: ", if (length(more)) paste0("blind now, not in CHA-044: ", paste(more, collapse = "; "), ". ") else "",
                                                                    if (length(gone)) paste0("not blind now, blind in CHA-044: ", paste(gone, collapse = "; "), ".") else "")))
  odd <- c(setdiff(more, OPEN_C2[[P]]), gone)
  if (length(odd)) cat("    The published layouts of CHA-044 exclude this change (protocol.md, section 14): ", paste(odd, collapse = "; "),
                       ". Check the computation before any list is changed.\n", sep = "")
} else {
  cat("  C2 is not read: the verdict line differs.\n")
  # why: the cells above a bound, and the conditions that no cell meets any more
  desc <- function(r) paste0(r$cell, " (", if (r$layout == "single") sprintf("single, n = %d, loading r^2 = %s, null", r$n, format(r$loading)) else wh2(r), ")")
  hits <- integer(); absent <- character()
  show <- function(rows, what) if (nrow(rows)) {
    hits <<- union(hits, rows$cell)
    cat(sprintf("  Breaks C1: %s in %d cell(s), %d of which depend on the sheet: %s%s.\n", what, nrow(rows), sum(rows$cell > N_SHEET_FREE),
                paste(vapply(seq_len(min(5L, nrow(rows))), function(i) desc(rows[i, ]), ""), collapse = "; "), if (nrow(rows) > 5L) "; ..." else ""))
  }
  for (P in c("B", "J")) for (dir in c("narrow", "wide")) {
    show(s1[exceeds(s1[[paste0("ex_null_", dir, "_max_", P)]], COV_P), ], sprintf("the per-group rate of \"too %s\" under the null for %s is above cov_p", dir, P))
    show(conf[exceeds(conf[[paste0("ex_ub_", dir, "_", P, "_H1")]], COV_P), ], sprintf("the bound on a false \"too %s\" warning under the cap for %s is above cov_p", dir, P))
  }
  if (!over[["D"]]) absent <- c(absent, "D's rate of \"too narrow\" is above cov_p in no cell")
  for (P in c("B", "J")) {
    s <- step2(P)
    if (!exceeds(s$W, COV_P)) absent <- c(absent, paste0("the probability of a false warning without adjustment for ", P, " is above cov_p in no cell"))
    if (!any(s$bn | s$bw)) absent <- c(absent, paste0("no layout is blind for ", P))
  }
  if (length(absent)) cat("  Breaks C1: ", paste(absent, collapse = "; "), ". CHA-044 met each of these conditions in cells that do not depend on the sheet.\n", sep = "")
  cat("  Where the cause lies: ", if (length(absent) || any(hits <= N_SHEET_FREE))
    "at least in part in cells that do not depend on the sheet. This is not a statement about the release sheet's groups. Look for an error in the computation or a change of the package code." else
      if (!against$known || !identical(against$nd_exact, 0))
        "only cells that depend on the sheet break C1, but the exact values of cells 1-2925 are not shown to equal those of the CHA-044 run (see the end of this output). Settle that first." else
          "only cells that depend on the sheet break C1, and the exact values of cells 1-2925 equal those of the CHA-044 run. The cause lies in the release sheet's layouts or in the computation for them. The derivations of protocol.md, section 14, hold for every layout, so rule out an error first.", "\n", sep = "")
}
tpb_blind_J <- if (c1) grep("tpb_(commitment|reference)", bs$J, value = TRUE) else character()
if (length(tpb_blind_J)) cat("  In this run the current rule (J with the cap) cannot warn in: ", paste(tpb_blind_J, collapse = "; "),
                             ". If the computation is right, that coverage check gives at most notes in that direction on the bundled sheet.\n", sep = "")
# Reported, not deciding: the rule of section 7 applied to a part of its cells.
line_on <- function(r1, rt, rc) {
  ov <- function(P, dir) any(exceeds(r1[[paste0("ex_null_", dir, "_max_", P)]], COV_P))
  o1 <- if (!ov("D", "narrow")) "1-KEEP" else if (!ov("B", "narrow") && !ov("J", "narrow")) "1-EITHER" else
    if (!ov("B", "narrow")) "1-BONFERRONI" else if (!ov("J", "narrow")) "1-JOINT" else "1-NONE"
  k <- switch(o1, "1-KEEP" = "D", "1-NONE" = "D", "1-BONFERRONI" = "B", "1-JOINT" = "J", "1-EITHER" = c("B", "J"))
  wd <- k[vapply(k, ov, logical(1), dir = "wide")]
  above <- function(r, cols) any(exceeds(unlist(r[cols]), COV_P))
  blind <- function(P) any(vapply(c("narrow", "wide"), function(dir) {
    a <- rt[[paste0("ex_att_", dir, "_", P, "_none")]]; any(!is.na(a) & a > 0 & rt[[paste0("ex_poss_", dir, "_", P, "_H1")]] == 0) }, logical(1)))
  o2 <- vapply(k, function(P) if (!above(rt, paste0("ex_p_", c("narrow", "wide"), "_warn_", P, "_none"))) "2-NONE-NEEDED" else
    if (above(rc, paste0("ex_ub_", c("narrow", "wide"), "_", P, "_H1"))) "2-CAP-UNCONFIRMED" else if (blind(P)) "2-CAP-BLIND" else "2-CAP-HOLDS", "")
  paste0(o1, if (length(wd)) paste0(" + 1-WIDE-DEFECT(", paste(wd, collapse = ","), ")") else "", " ; ", paste(sprintf("%s: %s", k, o2), collapse = " ; "))
}
is_tpb <- function(r) grepl("^tpb_", r$layout)
line_free <- line_on(s1[s1$arm == "exact", ], trig[!sheet_dep, ], conf[conf$layout == "equal", ])
cat("  Reported, not deciding: the same rule applied to a part of the cells.\n")
cat("    Cells that do not depend on the sheet (Step 1: 480 exact cells; Step 2: 75 `equal` layouts): ", line_free, "\n", sep = "")
cat("    Cells that depend on the sheet (Step 1: 2 TPB cells; Step 2: 15 `tpbsizes` and 2 TPB layouts): ",
    line_on(s1[is_tpb(s1), ], trig[sheet_dep, ], conf[conf$layout != "equal", ]), "\n", sep = "")
cat("    The two TPB layouts alone: ", line_on(s1[is_tpb(s1), ], trig[is_tpb(trig), ], conf[is_tpb(conf), ]), "\n", sep = "")
big <- function(r, cols) fmt(max(unlist(r[cols])), 5)
t1 <- s1[is_tpb(s1), ]
cat(sprintf("    In the cells that depend on the sheet: D's largest rate of \"too narrow\" is %s, above cov_p in %d of the 2 TPB cells.\n",
            fmt(max(t1$ex_null_narrow_max_D), 5), sum(exceeds(t1$ex_null_narrow_max_D, COV_P))))
for (P in c("B", "J")) { s <- step2(P)
  cat(sprintf("      %s: largest per-group rate %s; largest probability of a false warning without adjustment %s; largest bound under the cap %s; blind layouts %d of 17, TPB layouts among them %d.\n", P,
              big(t1, paste0("ex_null_", c("narrow", "wide"), "_max_", P)), big(trig[sheet_dep, ], paste0("ex_p_", c("narrow", "wide"), "_warn_", P, "_none")),
              big(conf[conf$layout != "equal", ], paste0("ex_ub_", c("narrow", "wide"), "_", P, "_H1")),
              sum((s$bn | s$bw) & sheet_dep), sum((s$bn | s$bw) & is_tpb(trig)))) }
cat("COVERAGE: ", coverage, "\n", sep = "")
j_same <- !"J" %in% differs
SAYC <- c(
  "COVERED" = "with the release sheet's groups in the three layouts that depend on the sheet, the verdict line of the whole design is the same, and the same layouts that depend on the sheet are blind. The record of CHA-044 (C) covers the bundled sheet.",
  "COVERED, BLIND LIST CHANGED" = paste0("with the release sheet's groups in the three layouts that depend on the sheet, the verdict line of the whole design is the same, so the record of CHA-044 (C) covers the bundled sheet; but the layouts that depend on the sheet and are blind under the cap differ for ",
                                         paste(differs, collapse = " and "), ", as listed. ",
                                         if (j_same) "The package does not use B. The list of the rule in use (J with the cap) is the same, and the table in ?qtp_check does not change." else
                                           "The list of the rule in use (J with the cap) changes, and so must the table in ?qtp_check."),
  "NOT COVERED" = "the verdict line of the whole design is not CHA-044's. There is no record for the bundled sheet until the cause is known: neither CHA-044's record nor this run's verdict line is entered for it.")
cat("  The reading says: ", SAYC[[coverage]], "\n", sep = "")
if (c1) cat("  ", if (identical(line_free, CHA044_VERDICT)) "The cells that do not depend on the sheet already give this verdict line; the cells that depend on it could only have broken it. " else "",
            "COVERED carries a record C to the bundled sheet. It is not a warrant W for the joint test or for the cap.\n", sep = "")
cat("  Scope, as for CHA-044: the check's own null with known loadings; fitted programs, in which tau is estimated from the same rows, are not covered (register entry PRG-019).\n")

## ---- what each coverage outcome would change (protocol.md, section 12); the maintainer decides
NEXT <- c(
  "COVERED" = "Record that the record of CHA-044 covers the bundled sheet (md5 7b26e1ad2c1bf1606216d6fd38805517). In ?qtp_check, replace the numbers that describe the earlier sheet (the price of the cap in the two TPB layouts; the group sizes of the TPB-sizes layout) with this run's, and drop the sentence that CHA-044's TPB numbers describe the sheet before its labels were merged. No code change.",
  "COVERED, BLIND LIST CHANGED" = if (j_same)
    "As for COVERED. Enter B's changed list in the register row of CHA-044. The count and the table of blind layouts in ?qtp_check describe J and stay as they are. No code change." else
      "As for COVERED, and change the count and the table of blind layouts in ?qtp_check as listed above for J. If a TPB layout of the bundled sheet is blind for J, check the computation first (protocol.md, section 14); if it is right, ?qtp_check must say that this coverage check cannot warn in that direction on the bundled sheet. No code change follows from this test; a cap with another family or level is a new choice with its own register entry.",
  "NOT COVERED" = "Find out why the verdict line differs, starting from the cells listed above. If the cause is an error, this run gives no record: correct it, freeze the study again and rerun. If the cause is the release sheet's groups, the maintainer decides what follows, and this run's verdict line is entered as the record for the bundled sheet by the mapping of studies/sim3-defaults/PROTOCOL.md, section 5 (any outcome other than 1-KEEP with 2-NONE-NEEDED gives C).")
cat("\nWhat to do next (proposals of protocol.md, section 12; the maintainer decides):\n  ", coverage, ": ", NEXT[[coverage]], "\n", sep = "")

## ---- the bundled sheet's two layouts under the current rule (J with the cap H1): reported, not deciding
cat("\nThe two TPB layouts of the bundled sheet under the current rule (procedure J with the cap H1), reported, not deciding\n")
for (L in c("tpb_commitment", "tpb_reference")) {
  n0 <- tp[tp$layout == L & tp$scenario == "null", ]; nm <- tp[tp$layout == L & tp$scenario %in% c("null", "mixed_narrow", "mixed_wide"), ]
  it <- which(trig$layout == L)
  cat(sprintf("  %s (%d tested groups): largest per-group null rate narrow %s, wide %s (exact). At least one false warning without adjustment: narrow %s, wide %s (exact). Upper bound under the cap: narrow %s, wide %s (exact, largest over the null and mixed cells). Simulated: at least one false warning under the cap %s (Monte Carlo SE %s). Blind under the cap: narrow %s, wide %s. Share of groups with n >= 10 that can reach a warning, without -> with the cap: narrow %s -> %s, wide %s -> %s.\n",
              L, G_TPB, fmt(n0$ex_null_narrow_max_J, 5), fmt(n0$ex_null_wide_max_J, 5), fmt(n0$ex_p_narrow_warn_J_none), fmt(n0$ex_p_wide_warn_J_none),
              fmt(max(nm$ex_ub_narrow_J_H1), 5), fmt(max(nm$ex_ub_wide_J_H1), 5), fmt(n0$p_null_any_warn_J_H1), fmt(n0$p_null_any_warn_J_H1_mcse),
              if ("J" %in% kept) (if (s2$J$bn[it]) "yes" else "no") else "not computed (J not kept)",
              if ("J" %in% kept) (if (s2$J$bw[it]) "yes" else "no") else "not computed (J not kept)",
              fmt(n0$ex_att_narrow_J_none, 3), fmt(n0$ex_att_narrow_J_H1, 3), fmt(n0$ex_att_wide_J_none, 3), fmt(n0$ex_att_wide_J_H1, 3)))
}

## ---- reported, not deciding (protocol.md, section 7, last list)
cat("\n--- Reported, not deciding ---\n")
exn <- ex[ex$scenario == "null", ]
by_loading <- function(f) {
  tab <- do.call(rbind, lapply(sort(unique(exn$loading)), function(l) {
    x <- exn[exn$loading == l, ]
    c(loading = l, unlist(lapply(PROCS, function(P) { v <- f(x, P); stats::setNames(c(max(v), mean(v)), paste0(P, c("_max", "_mean"))) })))
  }))
  print(round(tab, 4), row.names = FALSE)
}
cat("\nPer-group rate of \"too narrow\" under the null by loading (exact, n = 5..100): largest / mean\n")
by_loading(function(x, P) x[[paste0("ex_null_narrow_", P)]])
cat("\nPer-group rate of \"too wide\" under the null by loading (exact): largest / mean\n")
by_loading(function(x, P) x[[paste0("ex_null_wide_", P)]])
cat("\nPer-group rate of any verdict (\"too narrow\" or \"too wide\") under the null by loading (exact): largest / mean\n")
by_loading(function(x, P) x[[paste0("ex_null_narrow_", P)]] + x[[paste0("ex_null_wide_", P)]])
cat(sprintf("\nTPB layouts, largest per-group rate over the %d tested groups under the null (exact): narrow / wide\n", G_TPB))
tpn <- tp[tp$scenario == "null", ]
for (i in seq_len(nrow(tpn))) cat(sprintf("  %s: %s\n", tpn$layout[i], paste(vapply(PROCS, function(P)
  sprintf("%s %s / %s", P, fmt(tpn[[paste0("ex_null_narrow_max_", P)]][i]), fmt(tpn[[paste0("ex_null_wide_max_", P)]][i])), ""), collapse = "; ")))
cat("\nMean per-group power of the correct verdict by scenario and loading (exact, n = 5..100)\n")
exa <- ex[ex$scenario != "null", ]
tab <- stats::aggregate(exa[paste0("ex_alt_correct_", PROCS)], exa[c("loading", "scenario")], mean)
names(tab) <- sub("ex_alt_correct_", "", names(tab))
tab$B_minus_D <- tab$B - tab$D; tab$J_minus_D <- tab$J - tab$D
print(format(tab[order(tab$scenario, tab$loading), ], digits = 3), row.names = FALSE)
cat(sprintf("\nTPB layouts, per-group power of the correct verdict, all %d relations miscalibrated (exact)\n", G_TPB))
tpx <- tp[!tp$scenario %in% c("null", "mixed_narrow", "mixed_wide"), ]
for (i in seq_len(nrow(tpx))) cat(sprintf("  %s, %s: %s\n", tpx$layout[i], tpx$scenario[i], paste(vapply(PROCS, function(P)
  sprintf("%s %s", P, fmt(tpx[[paste0("ex_alt_correct_", P)]][i])), ""), collapse = "; ")))
alt <- sim[sim$scenario != "null", ]
alt$kind <- ifelse(grepl("^mixed", alt$scenario), "mixed (20% of groups)", "all groups")
alt$dir <- ifelse(grepl("narrow", alt$scenario), "narrow", "wide")
for (P in kept) {
  cat(sprintf("\nThe price of the cap for procedure %s: power of a correct WARNING by layer (simulated; mean over cells; Monte Carlo SE of each cell at most .0023)\n", P))
  cols <- c(paste0("g_alt_warn_", P, "_", c("none", "H1", "H2")), paste0("p_alt_warn_", P, "_", c("none", "H1", "H2")))
  tab <- stats::aggregate(alt[cols], alt[c("G", "kind", "dir")], mean)
  names(tab) <- sub(paste0("_", P, "_"), "_", names(tab))
  print(format(tab[order(tab$dir, tab$kind, tab$G), ], digits = 3), row.names = FALSE)
  cat("  g_alt_warn: per-group probability of a correct warning. p_alt_warn: probability of at least one correct warning. none: no adjustment; H1: the cap; H2: Holm across both directions.\n")
  tm <- tp[grepl("^mixed", tp$scenario), ]
  for (i in seq_len(nrow(tm))) cat(sprintf("  %s, %s: per group %s -> %s under the cap; at least one correct warning %s -> %s (Monte Carlo SE %s, %s).\n", tm$layout[i], tm$scenario[i],
                                           fmt(tm[[paste0("g_alt_warn_", P, "_none")]][i]), fmt(tm[[paste0("g_alt_warn_", P, "_H1")]][i]),
                                           fmt(tm[[paste0("p_alt_warn_", P, "_none")]][i]), fmt(tm[[paste0("p_alt_warn_", P, "_H1")]][i]),
                                           fmt(tm[[paste0("p_alt_warn_", P, "_none_mcse")]][i]), fmt(tm[[paste0("p_alt_warn_", P, "_H1_mcse")]][i])))
  cat(sprintf("  Share of the groups with n >= 10 that can reach a warning at all, mean over the %d layouts where the uncapped rule can warn: narrow %s -> %s under the cap; wide %s -> %s.\n",
              sum(!is.na(trig[[paste0("ex_att_narrow_", P, "_none")]])),
              fmt(mean(trig[[paste0("ex_att_narrow_", P, "_none")]], na.rm = TRUE), 3), fmt(mean(trig[[paste0("ex_att_narrow_", P, "_H1")]], na.rm = TRUE), 3),
              fmt(mean(trig[[paste0("ex_att_wide_", P, "_none")]], na.rm = TRUE), 3), fmt(mean(trig[[paste0("ex_att_wide_", P, "_H1")]], na.rm = TRUE), 3)))
}
cat("\nSimulated rate of at least one false warning (either direction), null cells: largest over cells\n")
for (P in PROCS) cat(sprintf("  %s: none %s, H1 %s, H2 %s; any false finding of any severity %s\n", P,
                             fmt(max(trig[[paste0("p_null_any_warn_", P, "_none")]])),
                             fmt(max(trig[[paste0("p_null_any_warn_", P, "_H1")]])),
                             fmt(max(trig[[paste0("p_null_any_warn_", P, "_H2")]])),
                             fmt(max(trig[[paste0("p_null_any_flag_", P)]]))))
for (P in kept) {
  cat(sprintf("\nMean number of false warnings per program for %s, null cells, by G: ", P))
  for (g in sort(unique(trig$G))) cat(sprintf("G = %d: none %s, H1 %s; ", g,
                                               fmt(mean(trig[trig$G == g, paste0("n_null_warn_", P, "_none")]), 3),
                                               fmt(mean(trig[trig$G == g, paste0("n_null_warn_", P, "_H1")]), 3)))
}
cat("\n")
if (!"D" %in% kept) {
  sD <- step2("D")
  cat(sprintf("\nStep 2 numbers for the default D: W = %s at %s; U = %s at %s; would be %s.\n", fmt(sD$W), wh2(sD$Wrow),
              fmt(sD$U, 5), wh2(sD$Urow), sD$out))
}
## ---- the comparison made above (compare_044): reported, not deciding
cat("\nCells 1-", N_SHEET_FREE, " (exact arm and `equal`, which do not depend on the sheet) against the CHA-044 run: ", against$text, "\n", sep = "")
quit(save = "no", status = 0L)
