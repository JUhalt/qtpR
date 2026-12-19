#!/usr/bin/env Rscript
# =====================================================================================
# CHB-016. Applies the decision rule of protocol.md, section 7, to the cells.csv of a
#          FULL run of run.R. It reads cells.csv and, if it lies beside it, manifest.txt.
#          It writes one file: the verdict record (see --record below).
#
#   Rscript verdict.R --out=<output folder of run.R --mode=full>
#   Rscript verdict.R --cells=<path to cells.csv>
#   Rscript verdict.R <that folder or that file>
#   [--record=<file>]  the verdict record, a csv of fields (section, check, reading, rule, cell,
#                      field, value). Default: verdict.csv beside cells.csv (for any other file
#                      name <name>.csv: <name>_verdict.csv beside it). Written when a verdict or
#                      INVALID is printed; not written when the script refuses the input.
#   (--test-fixture: only for the synthetic files of dev2/verdict_test and dev3/verdict_test,
#    which exercise this script's branches with made-up numbers; every line of output, and the
#    record, is then marked as such)
#
# It prints the validity checks (step 0), the numbers that decide each step, the verdict
# for each of the two checks, the pre-specified alternative readings, the two-sided reading
# of the band (protocol 7, "Two readings of the band"; printed and recorded separately, it
# never alters the verdict), and what the rule says to do next (protocol.md, section 8).
# It stops, without a verdict, on pilot output, on an incomplete file, and on a cells.csv
# that the present run.R did not write (columns run_md5, base_seed, code_hash, tpb_md5
# against the values pinned in PIN below; and, if manifest.txt lies beside it, the script
# md5 of every invocation and the cells.csv md5 recorded there).
# Exit status: 0 a verdict was printed; 2 no full run to judge (pilot output, a missing
# file or column, a synthetic fixture without --test-fixture, output of another run.R,
# package source or seed); 3 the run is INVALID.
#
# Every number in RULE and DESIGN is quoted from protocol.md. Nothing is chosen here.
# =====================================================================================

RULE <- list(
  upper = .075,              # section 7: "at most .075" (the upper edge of the band [.025, .075])
  lower = .025,              # section 7: below .025 is printed as "conservative"; it fails no rule
  border_k = 3,              # section 7: "within 3 MC SEs of .075 ... not separated"
  valid_k = 4,               # section 7, step 0: "within 4 MC SEs"
  pkg_tol = 1e-9,            # section 7, step 0: "largest difference <= 1e-9"
  detect_k = 3,              # section 7, step 4: "by more than 3 MC SEs"
  deciding = 1:3,            # section 7: "The deciding cells are 1, 2 and 3"
  gate = c(4:7, 10L, 11L),   # section 7: "The transfer cells are 4 to 7, 10 and 11"
  gate_alt = 4:7,            # section 7, alternative reading B: "without cells 10 and 11"
  null_cells = 1:11,         # section 4
  reported_null = 8:9        # section 7, step 5: the prequential cells
)
# The run this verdict.R judges (make-ready pass, 2026-12-18): the md5 of the present run.R, the
# full-mode base seed (protocol 10), the package source hash (protocol 10) and the md5 of tpb.csv
# (protocol 3.2). A change of run.R requires a new value here, so verdict.R's md5 changes too.
PIN <- list(run_md5 = "36f78def8763f81385b7d5f18bbbc2b8", base_seed = 1601601L,
            code_hash = "3d5437feb034eb179f6e151854a8afdc", tpb_md5 = "712943f1407979d6cf5dc97d5f955787")
# Section 4 (cells, design, programs, matched null cell) and sections 3.2-3.3 (scored rows
# and rows with skill of each layout and commitment model).
DESIGN <- utils::read.table(text = "
cell role           layout commitment tau_true tau_mode    contam c_out null_cell programs scored skill
1    null_deciding  TPB    F          tpb      relation    none   NA    NA        4000     324    322
2    null_deciding  REG    F          0.1      relation    none   NA    NA        6000     139    139
3    null_deciding  REG    X          0.1      relation    none   NA    NA        6000     148    139
4    null_secondary REG    F          0.05     relation    none   NA    NA        2000     139    139
5    null_secondary REG    F          0.2      relation    none   NA    NA        2000     139    139
6    null_secondary REG    X          0.05     relation    none   NA    NA        2000     148    139
7    null_secondary REG    X          0.2      relation    none   NA    NA        2000     148    139
8    null_secondary REG    F          0.1      prequential none   NA    NA        2000     139    139
9    null_secondary TPB    F          tpb      prequential none   NA    NA        600      324    322
10   null_secondary REGP1  F          0.1      relation    none   NA    NA        2000     139    139
11   null_secondary REGP2  F          0.1      relation    none   NA    NA        2000     139    139
12   power          REGP1  F          0.1      relation    out    2     10        1000     139    139
13   power          REGP1  F          0.1      relation    out    3.5   10        1000     139    139
14   power          REGP2  F          0.1      relation    twin   NA    11        1000     139    139
15   power          TPB    F          tpb      relation    out    3.5   1         1000     324    322
", header = TRUE, stringsAsFactors = FALSE, colClasses = c(tau_true = "character"))
CHECKS <- c(pm = "tau_sensitivity (Paule-Mandel tau)", loo = "tau_hindsight (leave-one-out tau)")
RULE_NAMES <- c(cur = "CUR (the default)", cs = "CS (current thresholds, replacement sign rule)",
                r95 = "R95 (95th percentiles, replacement sign rule)",
                rB = "RB (98.33rd percentiles, replacement sign rule)")
up <- function(rn) toupper(sub("rB", "RB", rn))

# ------------------------------------------------------------------ input
args <- commandArgs(TRUE)
die <- function(status, ...) {
  cat("\nSTOP: ", ..., "\n", sep = "")
  quit(save = "no", status = status)
}
opt <- function(name) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[1L]) else NA_character_
}
path <- opt("cells")
if (is.na(path)) path <- opt("out")
plain <- args[!startsWith(args, "--")]
if (is.na(path) && length(plain) == 1L) path <- plain
if (is.na(path)) die(2L, "usage: Rscript verdict.R --out=<output folder of a full run>  (or --cells=<cells.csv>)")
if (dir.exists(path)) path <- file.path(path, "cells.csv")
if (!file.exists(path))
  die(2L, "no cells.csv at ", path, ". run.R writes it when every cell is finished.")
x <- tryCatch({
  hdr <- names(utils::read.csv(path, nrows = 1L, check.names = FALSE))
  chr <- intersect(c("run_md5", "code_hash", "tpb_md5", "fingerprint"), hdr)   # hashes are read as text
  utils::read.csv(path, stringsAsFactors = FALSE, colClasses = if (length(chr)) stats::setNames(rep("character", length(chr)), chr) else NA)
}, error = function(e) NULL)
if (is.null(x)) die(2L, "the file ", path, " cannot be read as a csv table.")
path <- normalizePath(path, winslash = "/")
cells_md5 <- unname(tools::md5sum(path))
self <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
self_md5 <- if (!is.na(self) && file.exists(self)) unname(tools::md5sum(self)) else "unknown"
proto <- if (!is.na(self)) file.path(dirname(self), "protocol.md") else NA_character_
proto_md5 <- if (!is.na(proto) && file.exists(proto)) unname(tools::md5sum(proto)) else "not found"
cat("CHB-016 verdict | ", path, "\n", sep = "")
cat("md5 of this cells.csv: ", cells_md5, "\n", sep = "")
cat("md5 of this verdict.R: ", self_md5, "; of protocol.md beside it: ", proto_md5, "\n", sep = "")
if (!"mode" %in% names(x)) die(2L, "the file has no mode column, so it is not an output of run.R.")
if (anyNA(x$mode) || any(x$mode != "full"))
  die(2L, "this is PILOT output (mode = ", paste(unique(x$mode), collapse = ", "), "). A pilot only exercises ",
      "and times the code. The decision rule applies to a full run. No verdict.")
if (!"id" %in% names(x) || anyNA(x$id) || any(x$id != "CHB-016")) die(2L, "the file is not an output of the CHB-016 run.R.")
fixture <- "synthetic" %in% names(x)
if (fixture) {
  if (!"--test-fixture" %in% args)
    die(2L, "this file is a SYNTHETIC test fixture (made-up numbers, column 'synthetic'), not a run. No verdict.")
  cat("\n*** TEST FIXTURE: every number below is made up to exercise verdict.R. This is NOT a result. ***\n")
  invisible(reg.finalizer(environment(), function(e) cat("\n*** TEST FIXTURE: made-up numbers, NOT a result. ***\n"), onexit = TRUE))
}

# ------------------------------------------------------------------ provenance: the present run.R wrote this file
one <- function(name) {
  if (!name %in% names(x))
    die(2L, "cells.csv lacks the column ", name, ". It was written by an earlier version of run.R, not by the present one ",
        "(md5 ", PIN$run_md5, "). No verdict.")
  v <- unique(as.character(x[[name]]))
  if (length(v) != 1L || is.na(v)) die(2L, "the column ", name, " of cells.csv does not hold one value. No verdict.")
  v
}
prov <- c(run_md5 = one("run_md5"), base_seed = one("base_seed"), code_hash = one("code_hash"), tpb_md5 = one("tpb_md5"),
          fingerprint = one("fingerprint"))
if (!identical(prov[["run_md5"]], PIN$run_md5))
  die(2L, "cells.csv was written by a run.R with md5 ", prov[["run_md5"]], ", not by the present run.R (md5 ", PIN$run_md5,
      ", pinned in this verdict.R). No verdict.")
if (!identical(prov[["base_seed"]], as.character(PIN$base_seed)))
  die(2L, "cells.csv was computed with base seed ", prov[["base_seed"]], ", not the full-run seed ", PIN$base_seed, " of protocol 10. No verdict.")
if (!identical(prov[["code_hash"]], PIN$code_hash))
  die(2L, "cells.csv was computed from package source with hash ", prov[["code_hash"]], ", not ", PIN$code_hash,
      " (protocol 10). A run under --accept-code needs an amended protocol and a new PIN in verdict.R first. No verdict.")
if (!identical(prov[["tpb_md5"]], PIN$tpb_md5))
  die(2L, "cells.csv was computed from a tpb.csv with md5 ", prov[["tpb_md5"]], ", not ", PIN$tpb_md5, " (protocol 3.2). No verdict.")
manifest <- file.path(dirname(path), "manifest.txt")
manifest_note <- "no manifest.txt beside cells.csv; the comparisons with the manifest were not made"
if (file.exists(manifest)) {
  ml <- readLines(manifest, warn = FALSE)
  sm <- sub(".*\\(md5 ([0-9a-f]{32})\\)$", "\\1", grep("^script: .*\\(md5 [0-9a-f]{32}\\)$", ml, value = TRUE))
  cm <- sub("^cells.csv md5: ([0-9a-f]{32}).*$", "\\1", grep("^cells.csv md5: [0-9a-f]{32}", ml, value = TRUE))
  if (!length(sm) || any(sm != PIN$run_md5))
    die(2L, "manifest.txt names run.R md5(s) ", paste(unique(sm), collapse = ", "), "; the present run.R is ", PIN$run_md5, ". No verdict.")
  if (!length(cm) || !identical(cm[length(cm)], cells_md5))
    die(2L, "the md5 of cells.csv (", cells_md5, ") is not the one manifest.txt recorded when run.R wrote it (",
        if (length(cm)) cm[length(cm)] else "none", "). The file was changed or replaced. No verdict.")
  manifest_note <- paste0("manifest.txt: every invocation ran run.R md5 ", PIN$run_md5, "; cells.csv md5 equals the recorded one")
}
cat("Provenance: run.R md5 ", prov[["run_md5"]], ", base seed ", prov[["base_seed"]], ", package source hash ", prov[["code_hash"]],
    ", tpb.csv md5 ", prov[["tpb_md5"]], ": all equal to the values pinned in this verdict.R. ", manifest_note, ".\n", sep = "")

# ------------------------------------------------------------------ the verdict record (written at exit 0 and 3)
record <- opt("record")
if (is.na(record)) record <- file.path(dirname(path), if (basename(path) == "cells.csv") "verdict.csv" else sub("\\.csv$", "_verdict.csv", basename(path)))
REC <- list()
rec <- function(section, field, value, check = "", reading = "", rule = "", cell = NA_integer_)
  REC[[length(REC) + 1L]] <<- data.frame(section = section, check = check, reading = reading, rule = rule, cell = cell,
                                         field = field, value = as.character(value), stringsAsFactors = FALSE)
for (k in names(prov)) rec("provenance", paste0(k, "_in_cells_csv"), prov[[k]])
rec("provenance", "run_md5_pinned", PIN$run_md5)
rec("provenance", "cells_csv_md5", cells_md5)
rec("provenance", "verdict_R_md5", self_md5)
rec("provenance", "protocol_md5", proto_md5)
rec("provenance", "manifest", manifest_note)
rec("provenance", "test_fixture", if (fixture) "TRUE: made-up numbers, NOT a result" else "FALSE")
write_record <- function() {
  r <- do.call(rbind, REC)
  tmp <- paste0(record, ".tmp")
  utils::write.csv(r, tmp, row.names = FALSE, na = "NA")
  if (file.exists(record)) unlink(record)
  if (!file.rename(tmp, record)) cat("\nCould not write the verdict record ", record, "\n", sep = "") else
    cat("\nVerdict record written: ", normalizePath(record, winslash = "/"), " (md5 ", unname(tools::md5sum(record)), ")\n", sep = "")
}

f3 <- function(v) ifelse(is.na(v), "   NA", formatC(v, format = "f", digits = 3))
f4 <- function(v) ifelse(is.na(v), "    NA", formatC(v, format = "f", digits = 4))
g4 <- function(v) ifelse(is.na(v), "NA", trimws(formatC(v, format = "g", digits = 4)))
col <- function(name) {
  if (!name %in% names(x)) die(2L, "cells.csv lacks the column ", name, ". It was not written by this version of run.R.")
  x[[name]]
}
at <- function(name, cell) col(name)[match(cell, x$cell)]
same <- function(a, b) isTRUE(all((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)))

# ------------------------------------------------------------------ step 0: validity
cat("\n=== Step 0. Validity (protocol 7, step 0) ===\n")
fail <- character()
bad <- function(...) fail <<- c(fail, paste0(...))
if (!"cell" %in% names(x) || anyNA(x$cell) || !setequal(x$cell, DESIGN$cell) || anyDuplicated(x$cell)) {
  bad("the file does not hold exactly the 15 cells of the protocol (cells found: ", paste(sort(x$cell), collapse = ","), ")")
} else {
  x <- x[match(DESIGN$cell, x$cell), ]
  active <- function(m, i) !(m == "loo" & DESIGN$tau_mode[i] != "relation")
  for (i in seq_len(nrow(DESIGN))) {
    id <- DESIGN$cell[i]
    lab <- sprintf("cell %d (%s): ", id, col("label")[i])
    for (k in c("role", "layout", "commitment", "tau_mode", "contam"))
      if (!same(as.character(col(k)[i]), DESIGN[[k]][i])) bad(lab, k, " is '", col(k)[i], "', the protocol has '", DESIGN[[k]][i], "'")
    tt <- col("tau_true")[i]
    if (!(same(as.character(tt), DESIGN$tau_true[i]) ||
          isTRUE(suppressWarnings(as.numeric(tt)) == suppressWarnings(as.numeric(DESIGN$tau_true[i])))))
      bad(lab, "tau_true is '", tt, "', the protocol has '", DESIGN$tau_true[i], "'")
    for (k in c("c_out", "null_cell"))
      if (!same(as.numeric(col(k)[i]), as.numeric(DESIGN[[k]][i]))) bad(lab, k, " is ", col(k)[i], ", the protocol has ", DESIGN[[k]][i])
    P <- DESIGN$programs[i]
    if (!isTRUE(col("n_reps")[i] == P) || !isTRUE(col("n_done")[i] == P))
      bad(lab, "planned ", P, " programs, found ", col("n_done")[i])
    if (!isTRUE(col("n_fail")[i] == 0)) bad(lab, col("n_fail")[i], " program(s) ended with an error (see failures.csv)")
    if (!isTRUE(col("pkg_diff_max")[i] <= RULE$pkg_tol))
      bad(lab, "the reconstructed program means differ from the package's table by ", g4(col("pkg_diff_max")[i]))
    if (!isTRUE(col("n_verdict_disagree")[i] == 0))
      bad(lab, "the recomputed current rule differs from the package's severity in ", col("n_verdict_disagree")[i], " program(s)")
    if (!isTRUE(col("n_scored_min")[i] == DESIGN$scored[i]) || !isTRUE(col("n_scored_max")[i] == DESIGN$scored[i]) ||
        !isTRUE(col("n_skill_min")[i] == DESIGN$skill[i]) || !isTRUE(col("n_skill_max")[i] == DESIGN$skill[i]))
      bad(lab, "scored rows or rows with skill are not ", DESIGN$scored[i], " and ", DESIGN$skill[i], " in every program")
    # the halves, and the number of programs behind every rate that the rule reads
    half <- if (DESIGN$role[i] == "null_deciding") P / 2 else P
    if (!isTRUE(col("n_cal")[i] == half) || !isTRUE(col("n_eval")[i] == half))
      bad(lab, "the calibration and evaluation sets do not hold ", half, " programs each")
    for (m in names(CHECKS)) if (active(m, i)) {
      for (rn in c("cur", "cs")) if (!isTRUE(col(paste0(rn, "_warn_", m, "_n"))[i] == P))
        bad(lab, "the rate of ", up(rn), " (", m, ") rests on ", col(paste0(rn, "_warn_", m, "_n"))[i], " programs, not ", P)
      for (rn in c("r95", "rB")) {
        if (!isTRUE(col(paste0(rn, "_warn_", m, "_n"))[i] == half))
          bad(lab, "the rate of ", up(rn), " (", m, ") rests on ", col(paste0(rn, "_warn_", m, "_n"))[i], " programs, not ", half)
        for (s in c("cov", "crps", "log")) if (!isTRUE(col(paste0(rn, "_trig_", s, "_", m, "_n"))[i] == half))
          bad(lab, "the rate of the ", s, " trigger of ", up(rn), " (", m, ") does not rest on ", half, " programs")
      }
    }
    if (DESIGN$role[i] != "power") {
      z <- c(coverage = (col("oracle_cov")[i] - .95) / col("oracle_cov_mcse")[i],
             `mean z^2` = (col("oracle_z2")[i] - 1) / col("oracle_z2_mcse")[i],
             `mean skill_crps` = (col("oracle_skc")[i] - col("exp_oracle_skill_crps")[i]) / col("oracle_skc_mcse")[i])
      for (k in names(z)) if (!isTRUE(abs(z[[k]]) <= RULE$valid_k))
        bad(lab, "oracle ", k, " is ", formatC(z[[k]], format = "f", digits = 1), " MC SEs from its expectation under the null")
    }
  }
  # every rate that the rule reads is present in the deciding and the transfer cells
  need <- match(c(RULE$deciding, RULE$gate), x$cell)
  for (m in names(CHECKS)) for (rn in c("cs", "r95", "rB")) {
    if (anyNA(col(paste0(rn, "_warn_", m))[need]) || anyNA(col(paste0(rn, "_warn_", m, "_mcse"))[need]))
      bad("a warning rate of ", up(rn), " (", m, ") or its MC SE is missing in a deciding or transfer cell")
    if (rn != "cs" && anyNA(col(paste0(rn, "_warn_", m, "_mcsej"))[need]))
      bad("the joint MC SE of ", up(rn), " (", m, ") is missing in a deciding or transfer cell")
  }
  # the pooled thresholds must be the largest calibration-half percentile of the deciding cells (step 3)
  dec <- match(RULE$deciding, x$cell)
  for (m in names(CHECKS)) for (q in c("95", "B")) for (s in c("cov", "crps", "log")) {
    per_cell <- col(paste0("q", q, "_", c(cov = "dcov", crps = "tpd_crps", log = "tpd_log")[[s]], "_", m))[dec]
    pooled <- unique(col(paste0("thr_r", q, "_", s, "_", m)))
    setter <- unique(col(paste0("thr_r", q, "_", s, "_cell_", m)))
    if (length(pooled) != 1L || is.na(pooled) || anyNA(per_cell) || !isTRUE(abs(pooled - max(per_cell)) <= 1e-9 * max(1, abs(pooled))) ||
        length(setter) != 1L || !isTRUE(setter == RULE$deciding[which.max(per_cell)]))
      bad("threshold thr_r", q, "_", s, "_", m, " is not the largest percentile of cells 1 to 3")
    if (s == "cov") {
      rows <- unique(col(paste0("thr_r", q, "_cov_rows_", m))); n <- unique(col(paste0("thr_r", q, "_cov_n_", m)))
      if (length(rows) != 1L || length(n) != 1L || !isTRUE(abs(rows / n - pooled) <= 1e-12) || !isTRUE(rows == round(rows)) ||
          !isTRUE(n == DESIGN$scored[match(setter[1L], DESIGN$cell)]))
        bad("the coverage threshold thr_r", q, "_cov_", m, " is not a whole number of rows of the cell that set it")
    }
  }
}
if (length(fail)) {
  cat("FAILED:\n", paste0("  - ", fail, "\n"), sep = "")
  cat("\nVERDICT: INVALID. The results are not interpreted (protocol 7, step 0).\n")
  cat("Next (protocol 8): nothing changes in the package. Fix the failure first, in run.R, or report it as a\n",
      "package defect with the cell and replication (failures.csv), and rerun.\n", sep = "")
  rec("status", "status", "INVALID")
  for (f in fail) rec("status", "failure", f)
  write_record()
  quit(save = "no", status = 3L)
}
rec("status", "status", "VALID")
cat("Passed: 15 cells with the design of the protocol, the planned ", sum(DESIGN$programs), " programs, no error; package table and\n",
    "severity reproduced in every program; row counts as in the protocol; every rate rests on its planned number of programs;\n",
    "oracle coverage, z^2 and skill within ", RULE$valid_k, " MC SEs of their expectations in the 11 null cells; pooled thresholds\n",
    "consistent with the cells.\n", sep = "")
ow <- col("n_programs_other_warning")
cat("Programs with a warning other than qtp()'s own issue summary (reported; not a validity condition, protocol 7): ",
    if (isTRUE(all(ow == 0))) "none" else paste(sprintf("cell %d: %s", x$cell[is.na(ow) | ow > 0], ow[is.na(ow) | ow > 0]), collapse = "; "),
    if (isTRUE(all(ow == 0))) "" else "  <-- see failures.csv for the messages", ".\n", sep = "")

# ------------------------------------------------------------------ helpers for the rule
thr_rule <- function(rn) !rn %in% c("cur", "cs")
se_for <- function(rn, m, cells) if (thr_rule(rn)) at(paste0(rn, "_warn_", m, "_mcsej"), cells) else at(paste0(rn, "_warn_", m, "_mcse"), cells)
status_of <- function(p, se) {
  s <- if (is.na(p)) "not available" else if (p > RULE$upper) "ABOVE .075" else
    if (p < RULE$lower) "at most .075 (below .025: conservative in this design)" else "at most .075"
  if (!is.na(p) && !is.na(se) && abs(p - RULE$upper) <= RULE$border_k * se) s <- paste0(s, "; not separated from .075 by Monte Carlo error")
  s
}
print_rates <- function(rn, m, cells) {
  p <- at(paste0(rn, "_warn_", m), cells); n <- at(paste0(rn, "_warn_", m, "_n"), cells)
  sb <- at(paste0(rn, "_warn_", m, "_mcse"), cells); se <- se_for(rn, m, cells)
  for (i in seq_along(cells))
    cat(sprintf("    cell %2d %-22s rate %s (MC SE %s%s, %5.0f programs): %s\n", cells[i], at("label", cells[i]), f4(p[i]),
                f4(se[i]), if (thr_rule(rn)) paste0(" joint; ", f4(sb[i]), " given the thresholds") else "", n[i], status_of(p[i], se[i])))
}
# A rate "holds" (protocol 7): at most .075. With two = TRUE, the two-sided reading of the band
# (protocol 7, "Two readings of the band"): inside [.025, .075], edges included. Point estimates decide.
ok_rate <- function(p, two = FALSE) !is.na(p) & p <= RULE$upper & (!two | p >= RULE$lower)
pass <- function(rn, m, cells, two = FALSE) {
  p <- at(paste0(rn, "_warn_", m), cells)
  all(ok_rate(p, two))
}
failing <- function(rn, m, cells, two = FALSE) {
  p <- at(paste0(rn, "_warn_", m), cells)
  cells[!ok_rate(p, two)]
}
pass_trig <- function(rn, m, cells, two = FALSE) {     # the per-trigger reading: every single magnitude trigger holds
  all(vapply(c("cov", "crps", "log"), function(s) {
    p <- at(paste0(rn, "_trig_", s, "_", m), cells)
    all(ok_rate(p, two))
  }, TRUE))
}
# The decision sequence of section 7, steps 2 and 3, for one check, one set of transfer cells, one
# reading of "thresholds at the 95th percentile" and one reading of the band (two = FALSE: the
# one-sided criterion "at most .075"; two = TRUE: the two-sided band). The branch logic is the same.
decide <- function(m, gate, reading = "whole", two = FALSE) {
  cells <- c(RULE$deciding, gate)
  if (pass("cs", m, cells, two)) return(list(branch = "STAY", adopted = "cs"))
  r95_ok <- if (reading == "whole") pass("r95", m, cells, two) else pass_trig("r95", m, cells, two)
  if (r95_ok) return(list(branch = "MOVE to R95", adopted = "r95"))
  if (pass("rB", m, cells, two)) return(list(branch = "MOVE to RB", adopted = "rB"))
  list(branch = if (pass("rB", m, RULE$deciding, two)) "UNRESOLVED (layout-dependent)" else "UNRESOLVED", adopted = NA_character_)
}
# Position of a rate against the band [.025, .075] (point estimate), and the 3-MC-SE mark against each edge.
pos2 <- function(p) if (is.na(p)) "not available" else if (p < RULE$lower) "below .025" else if (p > RULE$upper) "above .075" else "inside [.025, .075]"
mark2 <- function(p, se) {
  if (is.na(p) || is.na(se)) return("no MC SE")
  near <- c(".025" = abs(p - RULE$lower) <= RULE$border_k * se, ".075" = abs(p - RULE$upper) <= RULE$border_k * se)
  if (!any(near)) "separated from both edges by more than 3 MC SEs" else
    paste0("not separated from ", paste(names(near)[near], collapse = " and "), " by Monte Carlo error (within 3 MC SEs)")
}
thr <- function(rn, m) c(cov = at(paste0("thr_", rn, "_cov_", m), 1L), crps = at(paste0("thr_", rn, "_crps_", m), 1L),
                         log = at(paste0("thr_", rn, "_log_", m), 1L))
show_thr <- function(q, m) {
  rn <- paste0("r", q)
  v <- thr(rn, m)
  cat(sprintf("    %s thresholds (largest calibration-half percentile of cells 1 to 3):\n", up(rn)))
  cat(sprintf("      |change in coverage| > %s (%s of %s scored rows; set by cell %s); |change in skill_crps| / SE_pd > %s (cell %s); |change in skill_log| / SE_pd > %s (cell %s)\n",
              g4(v[["cov"]]), g4(at(paste0("thr_", rn, "_cov_rows_", m), 1L)), g4(at(paste0("thr_", rn, "_cov_n_", m), 1L)),
              g4(at(paste0("thr_", rn, "_cov_cell_", m), 1L)), g4(v[["crps"]]), g4(at(paste0("thr_", rn, "_crps_cell_", m), 1L)),
              g4(v[["log"]]), g4(at(paste0("thr_", rn, "_log_cell_", m), 1L))))
  for (id in RULE$deciding)
    cat(sprintf("      cell %d percentiles (bootstrap MC SE): coverage %s = %s rows (%s), skill_crps %s (%s), skill_log %s (%s)\n", id,
                g4(at(paste0("q", q, "_dcov_", m), id)), g4(at(paste0("q", q, "_dcov_rows_", m), id)), g4(at(paste0("q", q, "_dcov_", m, "_mcse"), id)),
                g4(at(paste0("q", q, "_tpd_crps_", m), id)), g4(at(paste0("q", q, "_tpd_crps_", m, "_mcse"), id)),
                g4(at(paste0("q", q, "_tpd_log_", m), id)), g4(at(paste0("q", q, "_tpd_log_", m, "_mcse"), id))))
}
zc <- function(name, id) sprintf("%s (%s)", f3(at(name, id)), f4(at(paste0(name, "_mcse"), id)))

# ------------------------------------------------------------------ the default as it is (reported)
cat("\n=== The default as it is (CUR): false-warning rates in the deciding cells (reported; protocol 6) ===\n")
for (m in names(CHECKS)) {
  cat("  ", CHECKS[[m]], "\n", sep = "")
  for (id in RULE$deciding)
    cat(sprintf("    cell %d %-14s whole check %s (MC SE %s) | coverage %s | skill_crps %s | skill_log %s | sign of crps %s | sign of log %s | only a sign trigger %s\n",
                id, at("label", id), f4(at(paste0("cur_warn_", m), id)), f4(at(paste0("cur_warn_", m, "_mcse"), id)),
                f4(at(paste0("cur_trig_cov_", m), id)), f4(at(paste0("cur_trig_crps_", m), id)),
                f4(at(paste0("cur_trig_log_", m), id)), f4(at(paste0("cur_sign_crps_", m), id)),
                f4(at(paste0("cur_sign_log_", m), id)), f4(at(paste0("cur_only_sign_", m), id))))
}

# ------------------------------------------------------------------ steps 1 to 5, per check
outcome <- list()
for (m in names(CHECKS)) {
  mlab <- if (m == "pm") "PM" else "LOO"
  cat("\n=====================================================================================\n")
  cat("Check: ", CHECKS[[m]], "\n", sep = "")
  cat("=====================================================================================\n")

  # ---- what a warning under the correct model means here (protocol 9)
  cat("\n  Calibration under the correct model (reported beside every rate; protocol 7 and 9). Mean (MC SE) over programs.\n")
  cat("  A fit whose mean z^2 is away from 1 is itself miscalibrated although the model is correct; a warning there is counted as\n",
      "  false by the register's definition, and it is also a correct statement about the fit.\n", sep = "")
  for (id in RULE$null_cells) {
    if (is.na(at(paste0("z2_", m), id))) {
      cat(sprintf("    cell %2d %-22s oracle z^2 %s cov %s | fit z^2 %s cov %s | %s: not scored (tau_hindsight is skipped for a prequential fit)\n", id,
                  at("label", id), zc("oracle_z2", id), zc("oracle_cov", id), zc("z2_fit", id), zc("cov_fit", id), mlab))
      next
    }
    cat(sprintf("    cell %2d %-22s oracle z^2 %s cov %s | fit z^2 %s cov %s | %s z^2 %s cov %s | fit minus oracle z^2 %s | mean change in coverage (%s minus fit) %s | rates: CS %s, R95 %s, RB %s\n",
                id, at("label", id), zc("oracle_z2", id), zc("oracle_cov", id), zc("z2_fit", id), zc("cov_fit", id), mlab,
                zc(paste0("z2_", m), id), zc(paste0("cov_", m), id), zc("z2_fit_minus_oracle", id), mlab, zc(paste0("mean_dcov_", m), id),
                f4(at(paste0("cs_warn_", m), id)), f4(at(paste0("r95_warn_", m), id)), f4(at(paste0("rB_warn_", m), id))))
  }

  # ---- steps 2 and 3
  all_cells <- c(RULE$deciding, RULE$gate)
  cat("\n  Step 2. Do the current thresholds stay? False-warning rate of CS, all programs; deciding cells 1 to 3, then transfer cells:\n")
  print_rates("cs", m, all_cells)
  res <- decide(m, RULE$gate, "whole")
  stay <- res$adopted %in% "cs"
  cat("    -> ", if (stay) "STAY: the rate is at most .075 in each deciding cell and each transfer cell." else
    paste0("MOVE: the rate is above .075 in cell(s) ", paste(failing("cs", m, all_cells), collapse = ", "), "."), "\n", sep = "")
  if (!stay) {
    cat("\n  Step 3. Where do they move? Rates on the evaluation halves (cells 1 to 3) and on all programs (transfer cells).\n")
    show_thr("95", m)
    print_rates("r95", m, all_cells)
    if (res$adopted %in% "r95") cat("    -> R95 is adopted: its rate is at most .075 in each deciding cell and each transfer cell.\n") else
      cat("    -> R95 is not adopted: its rate is above .075 in cell(s) ", paste(failing("r95", m, all_cells), collapse = ", "),
          ". (Three triggers at their 95th percentiles: expected, protocol 5.)\n", sep = "")
    show_thr("B", m)
    print_rates("rB", m, all_cells)
    if (res$adopted %in% "rB") cat("    -> RB is adopted: its rate is at most .075 in each deciding cell and each transfer cell.\n") else
      if (is.na(res$adopted)) {
        if (res$branch == "UNRESOLVED (layout-dependent)")
          cat("    -> UNRESOLVED (layout-dependent): RB keeps the rate at or below .075 in the deciding cells but not in transfer cell(s) ",
              paste(failing("rB", m, RULE$gate), collapse = ", "), ". Thresholds of this form do not carry over to other layouts.\n", sep = "") else
          cat("    -> UNRESOLVED: RB is above .075 in deciding cell(s) ", paste(failing("rB", m, RULE$deciding), collapse = ", "),
              ". No rule of this form has the register's false-warning rate.\n", sep = "")
      } else cat("    (RB is printed for the record; R95 is adopted.)\n")
    cat("    Single triggers of R95 on the same programs (rate; joint MC SE): \n")
    for (id in all_cells)
      cat(sprintf("      cell %2d %-22s coverage %s (%s) | skill_crps %s (%s) | skill_log %s (%s) | replacement sign rule %s\n", id, at("label", id),
                  f4(at(paste0("r95_trig_cov_", m), id)), f4(at(paste0("r95_trig_cov_", m, "_mcsej"), id)),
                  f4(at(paste0("r95_trig_crps_", m), id)), f4(at(paste0("r95_trig_crps_", m, "_mcsej"), id)),
                  f4(at(paste0("r95_trig_log_", m), id)), f4(at(paste0("r95_trig_log_", m, "_mcsej"), id)), f4(at(paste0("new_sign_", m), id))))
    near <- function(rn) any(vapply(all_cells, function(id) {
      p <- at(paste0(rn, "_warn_", m), id); se <- at(paste0(rn, "_warn_", m, "_mcsej"), id)
      !is.na(p) && !is.na(se) && abs(p - RULE$upper) <= RULE$border_k * se
    }, TRUE))
    if (near("r95") || near("rB"))
      cat("    Note: a rate of R95 or RB lies within 3 joint MC SEs of .075, so the step from one rule to the next is not separated by\n",
          "    Monte Carlo error. The branch follows the point estimates (protocol 7); both threshold sets are printed above.\n", sep = "")
  } else {
    cat("\n  Step 3 does not apply (STAY). For the record, the simulated thresholds would be:\n")
    show_thr("95", m)
    show_thr("B", m)
  }
  adopted <- res$adopted
  shown <- if (is.na(adopted)) c("r95", "rB") else adopted     # after UNRESOLVED: R95 and RB both

  # ---- pre-specified alternative readings (protocol 7): printed, never binding
  alt <- list(
    "A. binding: transfer cells 4-7, 10, 11; R95 judged on the whole check" = res,
    "B. transfer cells 4-7 only (a warning in the precise-row layouts 10 and 11 is not counted as false)" = decide(m, RULE$gate_alt, "whole"),
    "C. R95 judged trigger by trigger (each magnitude trigger at most .075); transfer cells 4-7, 10, 11" = decide(m, RULE$gate, "trigger"),
    "D. B and C together" = decide(m, RULE$gate_alt, "trigger"))
  cat("\n  Readings of the rule (protocol 7). A is the verdict. B, C and D are pre-specified alternatives for the maintainer's ruling.\n")
  for (k in names(alt)) cat(sprintf("    %-100s -> %s\n", k, alt[[k]]$branch))
  for (k in names(alt)) {
    rec("one_sided", "branch", alt[[k]]$branch, check = m, reading = paste("one-sided", substr(k, 1L, 1L)))
    rec("one_sided", "adopted", if (is.na(alt[[k]]$adopted)) "none" else up(alt[[k]]$adopted), check = m, reading = paste("one-sided", substr(k, 1L, 1L)))
  }

  # ---- the two-sided reading of the band (protocol 7, "Two readings of the band"): printed and recorded, never
  #      used above. Same cells, same readings A-D, same branch logic; a rule holds only inside [.025, .075].
  alt2 <- list(A = decide(m, RULE$gate, "whole", two = TRUE), B = decide(m, RULE$gate_alt, "whole", two = TRUE),
               C = decide(m, RULE$gate, "trigger", two = TRUE), D = decide(m, RULE$gate_alt, "trigger", two = TRUE))
  cat("\n  Two-sided reading of the band (protocol 7; reported beside the verdict, it does not replace it unless the maintainer\n",
      "  has ruled before the run that the two-sided band binds). Position of each rate against [.025, .075] by point estimate,\n",
      "  and the 3-MC-SE mark (joint MC SE for R95 and RB):\n", sep = "")
  for (rn in c("cs", "r95", "rB")) {
    cat("    ", RULE_NAMES[[rn]], "\n", sep = "")
    for (id in all_cells) {
      p <- at(paste0(rn, "_warn_", m), id); se <- se_for(rn, m, id)
      cat(sprintf("      cell %2d %-22s rate %s (MC SE %s): %s; %s\n", id, at("label", id), f4(p), f4(se), pos2(p), mark2(p, se)))
      rec("cell_rates", "rate", p, check = m, rule = up(rn), cell = id)
      rec("cell_rates", "mc_se", se, check = m, rule = up(rn), cell = id)
      rec("cell_rates", "mc_se_kind", if (thr_rule(rn)) "joint" else "binomial", check = m, rule = up(rn), cell = id)
      rec("cell_rates", "one_sided", if (isTRUE(ok_rate(p))) "holds (at most .075)" else "fails (above .075 or missing)", check = m, rule = up(rn), cell = id)
      rec("cell_rates", "one_sided_mark", status_of(p, se), check = m, rule = up(rn), cell = id)
      rec("cell_rates", "two_sided_position", pos2(p), check = m, rule = up(rn), cell = id)
      rec("cell_rates", "two_sided_mark", mark2(p, se), check = m, rule = up(rn), cell = id)
    }
  }
  for (s in c("cov", "crps", "log")) for (id in all_cells) {     # the single triggers of R95 (readings C and D)
    p <- at(paste0("r95_trig_", s, "_", m), id); se <- at(paste0("r95_trig_", s, "_", m, "_mcsej"), id)
    rec("cell_rates", "rate", p, check = m, rule = paste0("R95 trigger ", s), cell = id)
    rec("cell_rates", "mc_se", se, check = m, rule = paste0("R95 trigger ", s), cell = id)
    rec("cell_rates", "two_sided_position", pos2(p), check = m, rule = paste0("R95 trigger ", s), cell = id)
    rec("cell_rates", "two_sided_mark", mark2(p, se), check = m, rule = paste0("R95 trigger ", s), cell = id)
  }
  for (k in names(alt2)) {
    cat(sprintf("    two-sided reading %s (cells and R95 reading of reading %s above) -> %s\n", k, k, alt2[[k]]$branch))
    rec("two_sided", "branch", alt2[[k]]$branch, check = m, reading = paste("two-sided", k))
    rec("two_sided", "adopted", if (is.na(alt2[[k]]$adopted)) "none" else up(alt2[[k]]$adopted), check = m, reading = paste("two-sided", k))
  }
  if (!identical(alt2$A$branch, res$branch))
    cat("    -> The two-sided reading gives another branch than the verdict (reading A): ", alt2$A$branch, " against ", res$branch,
        ". Which reading binds is the maintainer's ruling (protocol 7).\n", sep = "") else
    cat("    -> The two-sided reading A gives the same branch as the verdict.\n")

  # ---- step 1
  cat("\n  Step 1. Sign rule. The register's replacement is part of ", paste(up(shown), collapse = " and "), ".\n", sep = "")
  for (id in RULE$deciding)
    cat(sprintf("    cell %d %-14s any sign change (current rule) %s; replacement rule %s (MC SE %s); inclusive variant %s\n", id,
                at("label", id), f4(at(paste0("cur_sign_", m), id)), f4(at(paste0("new_sign_", m), id)),
                f4(at(paste0("new_sign_", m, "_mcse"), id)), f4(at(paste0("new_sign_incl_", m), id))))
  missed <- list()
  for (rn in shown) {
    mf <- col(paste0(rn, "_missed_flip_", m))
    hit <- which(!is.na(mf) & mf > 0)
    missed[[rn]] <- sum(mf, na.rm = TRUE)
    cat(sprintf("    Missed flips under %s: %d program(s)%s\n", up(rn), sum(mf, na.rm = TRUE),
                if (length(hit)) paste0(" (", paste(sprintf("cell %d: %d", x$cell[hit], mf[hit]), collapse = "; "), ")") else " in every cell"))
  }
  if (any(unlist(missed) > 0))
    cat("    -> The register's wording misses reversals in which both intervals exclude 0. This does not change\n",
        "       the rule. It is reported for the maintainer (protocol 8).\n", sep = "")
  if (m == "pm") {
    cat("    The interval of the sign rule is not a 95% interval here (protocol 9): share of programs in which the fit's CR2 interval of the\n",
        "    mean skill excludes 0 where the expected skill_crps is exactly 0 (nominal .05):\n", sep = "")
    for (id in c(3L, 6L, 7L))
      cat(sprintf("      cell %d %-14s skill_crps %s (MC SE %s); skill_log %s (MC SE %s)\n", id, at("label", id), f3(at("excl0_crps_fit", id)),
                  f4(at("excl0_crps_fit_mcse", id)), f3(at("excl0_log_fit", id)), f4(at("excl0_log_fit_mcse", id))))
  }

  # ---- step 4
  cat("\n  Step 4. Power (reported; it does not change steps 2 and 3).\n")
  detects <- list()
  for (rn in c(shown, "cur")) {
    cat("    ", RULE_NAMES[[rn]], "\n", sep = "")
    for (id in DESIGN$cell[DESIGN$role == "power"]) {
      nul <- DESIGN$null_cell[DESIGN$cell == id]
      p1 <- at(paste0(rn, "_warn_", m), id); p0 <- at(paste0(rn, "_warn_", m), nul)
      dd <- at(paste0(rn, "_dnull_", m), id); sd <- at(paste0(rn, "_dnull_", m, "_mcse"), id)
      det <- isTRUE(dd > RULE$detect_k * sd)
      detects[[rn]] <- c(detects[[rn]], stats::setNames(det, id))
      cat(sprintf("      cell %2d %-22s warning rate %s; matched null cell %2d: %s; difference %s (MC SE %s%s) = %s MC SEs: %s\n",
                  id, at("label", id), f3(p1), nul, f3(p0), f3(dd), f4(sd), if (thr_rule(rn)) ", joint" else "",
                  if (isTRUE(is.finite(dd / sd))) formatC(dd / sd, format = "f", digits = 1) else "NA",
                  if (det) "DETECTS" else "does not detect"))
    }
    cmp <- function(id, a, b, what) {
      pc <- at(paste0(rn, "_warn_", m, "_", a), id); sc <- at(paste0(rn, "_warn_", m, "_", a, "_mcse"), id)
      nc <- at(paste0(rn, "_warn_", m, "_", a, "_n"), id)
      pn <- at(paste0(rn, "_warn_", m, "_", b), id); sn <- at(paste0(rn, "_warn_", m, "_", b, "_mcse"), id)
      nn <- at(paste0(rn, "_warn_", m, "_", b, "_n"), id)
      lab <- if (!isTRUE(nc > 0) || !isTRUE(nn > 0)) "no comparison (one group is empty)" else
        if (isTRUE(pc - pn > RULE$detect_k * sqrt(sc^2 + sn^2))) "HIGHER in the first group" else "not higher in the first group"
      cat(sprintf("        cell %2d %-18s %s: %s (MC SE %s, n %.0f); others: %s (MC SE %s, n %.0f): %s\n", id,
                  at("label", id), what, f3(pc), f4(sc), nc, f3(pn), f4(sn), nn, lab))
    }
    act <- RULE$null_cells[!is.na(at(paste0(rn, "_warn_", m), RULE$null_cells))]
    cat("      The register's criterion read literally (fit tau 50% or more from the true tau in at least half of the scored rows), within null cells\n",
        "      (MC SEs given the thresholds):\n", sep = "")
    for (id in act) cmp(id, "crit", "noncrit", "criterion programs")
    cat("      The same without a fixed share: the tenth of the programs with the largest share of such rows against the rest, within null cells:\n")
    for (id in act) cmp(id, "top", "rest", sprintf("top decile (share of rows off >= %s; %s of the programs)", g4(at("top_cut", id)), f3(at("top_rate", id))))
  }

  # ---- step 5
  cat("\n  Step 5. Null cells that are neither deciding nor transfer cells (prequential fits; reported).\n")
  for (rn in shown) {
    cat("    ", RULE_NAMES[[rn]], "\n", sep = "")
    for (id in RULE$reported_null) {
      p <- at(paste0(rn, "_warn_", m), id)
      if (is.na(p)) {
        cat(sprintf("      cell %2d %-22s not evaluated: tau_hindsight is skipped for a prequential fit\n", id, at("label", id)))
        next
      }
      cat(sprintf("      cell %2d %-22s warns in %s (MC SE %s) of correct-model programs: %s. In this layout the fit's mean z^2 is %s and %s's is %s.\n",
                  id, at("label", id), f4(p), f4(se_for(rn, m, id)), status_of(p, se_for(rn, m, id)), f3(at("z2_fit", id)), mlab, f3(at(paste0("z2_", m), id))))
    }
  }
  over <- list()
  for (rn in shown) over[[rn]] <- c(RULE$gate, RULE$reported_null)[vapply(c(RULE$gate, RULE$reported_null), function(id)
    isTRUE(at(paste0(rn, "_warn_", m), id) > RULE$upper), TRUE)]

  # ---- pre-specified secondary rules (reported only; protocol 5)
  cat("\n  Secondary rules (reported only; protocol 5). Whole-check false-warning rate (joint MC SE) in the deciding and transfer cells.\n")
  sec <- c(m95 = "R95 with the proposed defaults: thresholds rounded up to two digits, one skill threshold",
           mB = "RB with the proposed defaults", s95 = "S95: coverage change divided by its paired SE, 95th percentiles", sB = "SB: the same, 98.33rd percentiles",
           g95 = "G95: all three changes divided by paired SEs clustered by relation, 95th percentiles", gB = "GB: the same, 98.33rd percentiles",
           x1_95 = "R95 with thresholds from cells 2 and 3 only (without cell 1)", x1_B = "RB without cell 1",
           x2_95 = "R95 without cell 2", x2_B = "RB without cell 2", x3_95 = "R95 without cell 3", x3_B = "RB without cell 3")
  for (rn in names(sec)) {
    tv <- if (rn %in% c("m95", "mB")) sprintf("coverage > %s; skill > %s", g4(at(paste0("thr_", rn, "_cov_", m), 1L)), g4(at(paste0("thr_", rn, "_skill_", m), 1L))) else
      sprintf("coverage > %s; skill_crps > %s; skill_log > %s", g4(at(paste0("thr_", rn, "_cov_", m), 1L)), g4(at(paste0("thr_", rn, "_crps_", m), 1L)),
              g4(at(paste0("thr_", rn, "_log_", m), 1L)))
    cat(sprintf("    %s [%s]\n      %s\n", sec[[rn]], tv, paste(sprintf("cell %d: %s (%s)", all_cells, f4(at(paste0(rn, "_warn_", m), all_cells)),
                                                                           f4(at(paste0(rn, "_warn_", m, "_mcsej"), all_cells))), collapse = " | ")))
  }

  # ---- CHA-063's own criterion (reported; protocol 8)
  cat("\n  The register's entry CHA-063 has its own criterion: \"check that 1 lies at or above\" the 95th null percentile of\n",
      "  |change in skill| / SE of the fit's mean (the current yardstick). All programs of each deciding cell:\n", sep = "")
  for (id in RULE$deciding) {
    a <- at(paste0("q95_tcur_crps_", m), id); b <- at(paste0("q95_tcur_log_", m), id)
    cat(sprintf("    cell %d %-14s skill_crps: 95th percentile %s (MC SE %s): 1 is %s | skill_log: %s (MC SE %s): 1 is %s\n", id, at("label", id),
                g4(a), g4(at(paste0("q95_tcur_crps_", m, "_mcse"), id)), if (isTRUE(1 >= a)) "at or above" else "BELOW",
                g4(b), g4(at(paste0("q95_tcur_log_", m, "_mcse"), id)), if (isTRUE(1 >= b)) "at or above" else "BELOW"))
  }
  outcome[[m]] <- list(branch = res$branch, stay = stay, adopted = adopted, shown = shown, thr95 = thr("r95", m), thrB = thr("rB", m),
                       missed = missed, detects = detects, over = over, alt = vapply(alt, function(a) a$branch, ""),
                       alt2 = vapply(alt2, function(a) a$branch, ""))
}

# ------------------------------------------------------------------ verdict and what to do next
cat("\n=====================================================================================\n")
cat("VERDICT (protocol 7)\n")
cat("=====================================================================================\n")
for (m in names(CHECKS)) {
  o <- outcome[[m]]
  cat("\n", CHECKS[[m]], ": ", o$branch, "\n", sep = "")
  if (o$stay) {
    cat("  Rule: the current thresholds stay (sens_coverage = .05, sens_skill_se = 1, yardstick: the SE of the fit's mean skill).\n")
  } else if (!is.na(o$adopted)) {
    v <- if (o$adopted == "r95") o$thr95 else o$thrB
    mm <- if (o$adopted == "r95") "m95" else "mB"
    cat(sprintf("  Rule: the thresholds move to the simulated percentiles: |change in coverage| > %s; |change in skill_crps| / SE of the paired difference > %s; |change in skill_log| / SE of the paired difference > %s.\n",
                g4(v[["cov"]]), g4(v[["crps"]]), g4(v[["log"]])))
    cat(sprintf("  Proposed defaults (protocol 8; rounded up to two significant digits, one skill threshold): coverage %s; skill %s. Their own rates are in the block 'Secondary rules' (%s).\n",
                g4(at(paste0("thr_", mm, "_cov_", m), 1L)), g4(at(paste0("thr_", mm, "_skill_", m), 1L)), if (mm == "m95") "R95 with the proposed defaults" else "RB with the proposed defaults"))
  } else if (o$branch == "UNRESOLVED (layout-dependent)") {
    cat("  Rule: none. RB keeps the false-warning rate at or below .075 in the deciding cells, but not in every transfer cell.\n")
  } else cat("  Rule: none. Neither R95 nor RB keeps the false-warning rate at or below .075 in every deciding cell.\n")
  cat("  Sign rule: the register's replacement ('the sign changes and the CR2 interval of the skill excludes 0 under one model but not the other').\n")
  for (rn in o$shown) {
    cat(sprintf("  %s: missed flips: %d. Power cells in which the contamination is detected: %s; not detected: %s. Transfer or prequential null cells above .075: %s.\n",
                up(rn), o$missed[[rn]],
                if (any(o$detects[[rn]])) paste(names(o$detects[[rn]])[o$detects[[rn]]], collapse = ", ") else "none",
                if (any(!o$detects[[rn]])) paste(names(o$detects[[rn]])[!o$detects[[rn]]], collapse = ", ") else "none",
                if (length(o$over[[rn]])) paste(o$over[[rn]], collapse = ", ") else "none"))
  }
  if (length(unique(o$alt)) > 1L)
    cat("  The alternative readings B, C, D do not all give this branch (see 'Readings of the rule' above): ",
        paste(sprintf("%s %s", substr(names(o$alt), 1L, 1L), o$alt), collapse = "; "), ". The maintainer's ruling is needed (protocol 9).\n", sep = "") else
    cat("  The alternative readings B, C and D give the same branch.\n")
  cat("  two-sided reading: ", o$alt2[["A"]], " (two-sided B: ", o$alt2[["B"]], "; C: ", o$alt2[["C"]], "; D: ", o$alt2[["D"]],
      "). Not the verdict unless the maintainer ruled before the run that the two-sided band binds (protocol 7).\n", sep = "")
  rec("verdict", "verdict_one_sided_reading_A", o$branch, check = m)
  rec("verdict", "two_sided_reading_A", o$alt2[["A"]], check = m)
}
cat("\nWhat the rule says to do next (protocol 8; proposals, the maintainer decides):\n")
cat("  - In every valid outcome: replace the two sign triggers (R/check.R, line 1767) by the register's replacement sign rule;\n",
    "    state the measured false-warning rates and power in the help text (R/check.R, lines 86-94); record this test as the\n",
    "    warrant of CHB-016. For CHA-063 record only the line 'CHA-063 has its own criterion' above. CHA-062 is not tested here.\n", sep = "")
for (m in names(CHECKS)) {
  o <- outcome[[m]]
  cat("  - ", sub(" \\(.*", "", CHECKS[[m]]), ": ", sep = "")
  if (o$stay) cat("STAY. sens_coverage = .05 and sens_skill_se = 1 remain, with the SE of the fit's mean as yardstick.\n") else
    if (is.na(o$adopted)) cat(o$branch, ". The check reports its numbers as a note, not a warning, until another statistic is tested\n",
                              "    (the secondary rules S and G above; CHA-062 names a paired cluster bootstrap test of the change).\n", sep = "") else
      cat("MOVE. check_tau_sensitivity() keeps the rescored rows, so that check_run() can scale each skill change by the CR2 SE\n",
          "    of the paired difference (R/check.R, lines 1749-1750 and 1765-1766). New defaults: the proposed defaults above.\n", sep = "")
  for (rn in o$shown) {
    if (o$missed[[rn]] > 0)
      cat("    Missed flips occurred. The maintainer may consider the inclusive wording ('excludes 0 under at least one model').\n",
          "    That is outside the register's rule; its false-warning rate is the adopted rule's rate plus the missed flips.\n", sep = "")
    if (any(!o$detects[[rn]]))
      cat("    The help text should say that ", up(rn), " cannot be relied on to notice a DL tau that is 50% off in the situation of power cell(s) ",
          paste(names(o$detects[[rn]])[!o$detects[[rn]]], collapse = ", "), ".\n", sep = "")
    if (length(o$over[[rn]]))
      cat("    The help text should say for the layouts of cell(s) ", paste(o$over[[rn]], collapse = ", "), ": ", up(rn),
          " warns in more than .075 of correct-model programs there; the lines above give the rate and the mean z^2 of the fit and of the rescored model.\n", sep = "")
  }
}
if (!identical(outcome$pm$adopted, outcome$loo$adopted) ||
    (!is.na(outcome$pm$adopted) && outcome$pm$adopted %in% c("r95", "rB") &&
     !isTRUE(all.equal(c(at(paste0("thr_m", sub("r", "", outcome$pm$adopted), "_cov_pm"), 1L), at(paste0("thr_m", sub("r", "", outcome$pm$adopted), "_skill_pm"), 1L)),
                       c(at(paste0("thr_m", sub("r", "", outcome$loo$adopted), "_cov_loo"), 1L), at(paste0("thr_m", sub("r", "", outcome$loo$adopted), "_skill_loo"), 1L))))))
  cat("  - The two checks differ in outcome or in proposed defaults: each follows its own outcome, which needs separate\n",
      "    threshold entries for tau_hindsight in qtp_check_thresholds().\n", sep = "")
cat("\nSecondary metrics (mean changes, the rate at which either check warns, rates by direction of the tau error) are in\n",
    "cells.csv; they do not enter the rule.\n", sep = "")
write_record()
quit(save = "no", status = 0L)
