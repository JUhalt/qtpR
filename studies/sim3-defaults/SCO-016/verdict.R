# SCO-016: apply the decision rule of protocol.md, section 7, to the cells.csv of a FULL run.
#
#   Rscript verdict.R --out=<output folder of run.R --mode=full>
#   Rscript verdict.R --cells=<path to cells.csv>
#   Rscript verdict.R <output folder or cells.csv>
#
# It prints the validity checks, the 18 deciding quantities at every look, the verdict and what
# the rule says to do next, then the secondary tables. It writes nothing. It stops on pilot
# output. It needs FREEZE.txt next to this file and gives no verdict when the run, run.R or
# this file is not the frozen one. Every constant below is quoted from protocol.md.
# Exit status: 0 = a verdict was given; 1 = pilot output, no file, or no FREEZE.txt;
# 2 = RUN INVALID; 3 = no verdict yet: the run has to be extended by one block.

# ------------------------------------------------------------------ constants (protocol.md)
TH_LABEL <- .02         # section 7: "changes BA by more than .02", read on the label-change share L
TH_FLIP <- .05          # section 7: "flips the sign of mean skill in more than 5% of programs"
K_MCSE <- 3             # section 7: above if q - 3m > h, below if q + 3m <= h
U_DECIDE <- c(.05, .10, .20)   # section 7: the levels of u that enter the rule
U_ALL <- c(0, .05, .10, .20)   # section 4
N_CELLS <- 3840L        # section 4
BLOCK_FULL <- 50L       # sections 4 and 10: programs per cell in one block
MAX_BLOCKS <- 3L        # section 7: the cap (3 looks, 150 programs per cell)
SEED_FULL <- 4160160L   # section 10: base seed of the full run (the pilot uses 9160160)
SET_B <- c("M", "M_scope", "S1", "D1", "D2")   # section 6: benchmark-only scenarios
CAL <- c("M", "M_scope")                       # section 6: scenarios in which coverage .95 is the target
PATH_TOL <- 1e-9        # section 7, validity check 5
DIRECT_TOL <- 1e-12     # section 7, validity check 6
FACTORS <- c("founder", "magnitude", "precision", "tau", "late_freq", "overlap")
SCENARIOS <- c("M", "M_scope", "P1", "P2", "P3", "S1", "S2", "D1", "D2", "D3")
CLASS_OF <- c(M = "maturing", M_scope = "maturing", P1 = "progressive", P2 = "progressive", P3 = "progressive",
              S1 = "stagnant", S2 = "stagnant", D1 = "degenerative", D2 = "degenerative", D3 = "degenerative")
# The design grid of section 4 (the same construction as design_grid() in run.R).
design_grid <- function() {
  f <- expand.grid(founder = c("precise", "imprecise"), magnitude = c("small", "large"),
                   precision = c("high", "low"), tau = c(.05, .15), late_freq = c(1L, 3L),
                   overlap = c(0, .5, .8), stringsAsFactors = FALSE)
  g <- cbind(scenario = rep(SCENARIOS, each = nrow(f)), f[rep(seq_len(nrow(f)), length(SCENARIOS)), ],
             stringsAsFactors = FALSE)
  g$fcell <- rep(seq_len(nrow(f)), length(SCENARIOS))
  g$sc_cell <- seq_len(nrow(g))
  g <- g[rep(seq_len(nrow(g)), each = length(U_ALL)), ]
  g$u <- rep(U_ALL, times = nrow(g) / length(U_ALL))
  g$cell <- seq_len(nrow(g))
  g$class <- unname(CLASS_OF[g$scenario])
  g$family <- ifelse(g$scenario %in% SET_B, "benchmark_only", ifelse(g$scenario %in% c("P1", "S2"), "theory_only", "mixed"))
  rownames(g) <- NULL
  g
}

options(width = 250)    # layout only: keeps each table row on one line
args <- commandArgs(TRUE)
opt <- function(name) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[1]) else NA_character_
}
path <- opt("cells")
if (is.na(path) && !is.na(opt("out"))) path <- file.path(opt("out"), "cells.csv")
bare <- args[!grepl("^--", args)]
if (is.na(path) && length(bare) == 1L) path <- if (dir.exists(bare)) file.path(bare, "cells.csv") else bare
if (is.na(path)) stop("usage: Rscript verdict.R --out=<full-run folder>  or  --cells=<cells.csv>", call. = FALSE)
if (!file.exists(path)) stop("no cells.csv at ", path, ": run.R writes it when every cell has its first block", call. = FALSE)
x <- utils::read.csv(path, stringsAsFactors = FALSE)

if (!"mode" %in% names(x) || anyNA(x$mode) || any(x$mode != "full"))
  stop("verdict.R applies the decision rule to a FULL run only. This file has mode = ",
       paste(unique(x$mode), collapse = ", "), ". A pilot run exercises and times the code; ",
       "its numbers decide nothing. Run run.R with --mode=full first.", call. = FALSE)

# ------------------------------------------------------------------ the freeze
self <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]), winslash = "/")
here <- dirname(self)
freeze_file <- file.path(here, "FREEZE.txt")
if (!file.exists(freeze_file))
  stop("no FREEZE.txt next to verdict.R: the design has not been frozen, so no verdict can be tied to it. ",
       "freeze.R writes the file before the full run (protocol.md, section 10).", call. = FALSE)
fl <- readLines(freeze_file, warn = FALSE); fl <- fl[grepl("^[a-z_0-9]+: ", fl)]
frz <- stats::setNames(as.list(sub("^[a-z_0-9]+: ", "", fl)), sub(": .*$", "", fl))
if (!all(c("design", "package_r_md5", "run_md5", "verdict_md5", "protocol_md5") %in% names(frz)))
  stop("FREEZE.txt is incomplete: it must give design, package_r_md5, run_md5, verdict_md5 and protocol_md5", call. = FALSE)
md5 <- function(f) if (file.exists(f)) unname(tools::md5sum(f)) else NA_character_
self_md5 <- md5(self)
protocol_md5 <- md5(file.path(here, "protocol.md"))

# ------------------------------------------------------------------ validity checks (section 7)
bad <- function(v) anyNA(v) || any(v)          # a missing value fails the check
has <- function(cols) all(cols %in% names(x))
fail <- character()
need <- c("base_seed", "look", "cell", "n", "u", "scenario", "class", "design", "r_md5", "script_md5", "null_maxdiff",
          "path_maxdiff", "path_programs", "direct_maxdiff", "share0", "flip_n_zero", "change_zero", "change_zero_mcse",
          "flip_log_zero", "flip_log_zero_mcse", "flip_crps_zero", "flip_crps_zero_mcse")
if (!has(need)) {
  fail <- c(fail, paste("columns missing from the file:", paste(setdiff(need, names(x)), collapse = ", ")))
} else {
  # 1. the frozen design, package code, run.R and verdict.R
  if (bad(x$design != frz$design) || bad(x$r_md5 != frz$package_r_md5) || bad(x$script_md5 != frz$run_md5))
    fail <- c(fail, "the run was not made with the frozen design, package code and run.R (cells.csv against FREEZE.txt)")
  if (is.na(self_md5) || !identical(self_md5, frz$verdict_md5))
    fail <- c(fail, "verdict.R is not the frozen verdict.R (its md5 against FREEZE.txt)")
  # 2. a complete full run: seed, looks, cells, programs
  if (bad(x$base_seed != SEED_FULL))
    fail <- c(fail, sprintf("the base seed is not %d, the seed of the full run", SEED_FULL))
  looks <- sort(unique(x$look))
  B <- length(looks)
  looks_ok <- !anyNA(x$look) && B >= 1L && B <= MAX_BLOCKS && identical(as.integer(looks), seq_len(B))
  if (!looks_ok) {
    fail <- c(fail, sprintf("the looks in the file are not 1 to B with B at most %d", MAX_BLOCKS))
  } else {
    complete <- vapply(looks, function(k) { i <- x$look == k; sum(i) == N_CELLS && !anyNA(x$cell[i]) && setequal(x$cell[i], seq_len(N_CELLS)) }, TRUE)
    if (!all(complete))
      fail <- c(fail, sprintf("look(s) %s do not hold each of the %d cells of the design exactly once", paste(looks[!complete], collapse = ", "), N_CELLS))
    if (bad(x$n != x$look * BLOCK_FULL))
      fail <- c(fail, sprintf("%d row(s) do not have %d programs per block", sum(is.na(x$n) | x$n != x$look * BLOCK_FULL), BLOCK_FULL))
    # 3. the factor levels of every cell are those of the design
    if (all(complete)) {
      g <- design_grid()
      gcols <- c("scenario", "class", "family", "founder", "magnitude", "precision", "tau", "late_freq", "overlap", "u", "sc_cell", "fcell")
      if (!has(gcols)) fail <- c(fail, "design columns are missing") else {
        gi <- g[match(x$cell, g$cell), gcols]
        same <- vapply(gcols, function(k) if (is.numeric(gi[[k]])) isTRUE(all.equal(as.numeric(x[[k]]), as.numeric(gi[[k]]), tolerance = 1e-12))
                       else identical(as.character(x[[k]]), as.character(gi[[k]])), TRUE)
        if (!all(same)) fail <- c(fail, paste("the factor columns do not match the design grid:", paste(gcols[!same], collapse = ", ")))
      }
    }
  }
  # 4. null check
  null <- x$null_maxdiff[x$u %in% 0]
  if (!length(null) || bad(null != 0))
    fail <- c(fail, sprintf("null check: in %d row(s) with u = 0 the default and the reference differ, or the check is missing",
                            sum(is.na(null) | null != 0)))
  # 5. full-package check
  if (bad(x$path_maxdiff > PATH_TOL) || bad(x$path_programs < 1))
    fail <- c(fail, sprintf("full-package check: the two computing routes differ by more than %g, or the check is missing, in %d row(s)",
                            PATH_TOL, sum(is.na(x$path_maxdiff) | x$path_maxdiff > PATH_TOL | is.na(x$path_programs) | x$path_programs < 1)))
  # 6. direct check
  if (bad(x$direct_maxdiff > DIRECT_TOL) || bad(x$share0 != 1))
    fail <- c(fail, "direct check: qtp() on the blank sheet does not equal qtp_accuracy(delta_se = NA), anchor_tau_share is not 0, or the check is missing")
  # 7. every deciding value is defined
  if (bad(x$flip_n_zero != x$n))
    fail <- c(fail, "a mean skill is missing in some programs, so a sign flip is undefined there")
  dec <- x[x$u %in% U_DECIDE, c("change_zero", "change_zero_mcse", "flip_log_zero", "flip_log_zero_mcse", "flip_crps_zero", "flip_crps_zero_mcse")]
  if (anyNA(dec) || any(dec < 0 | dec > 1))
    fail <- c(fail, "a deciding column or its MCSE is missing or outside [0, 1]")
}
cat("SCO-016 verdict | file:", normalizePath(path, winslash = "/"), "\n")
cat(sprintf("frozen design: %s\n  package code (md5 of R/*.R) %s | run.R %s | verdict.R %s | protocol.md %s\n", frz$design, frz$package_r_md5,
            frz$run_md5, frz$verdict_md5, frz$protocol_md5))
cat(sprintf("this verdict.R: %s (%s) | protocol.md next to it: %s\n", self_md5,
            if (identical(self_md5, frz$verdict_md5)) "the frozen one" else "NOT the frozen one",
            if (is.na(protocol_md5)) "not found" else if (identical(protocol_md5, frz$protocol_md5)) "the frozen one" else "DIFFERS from the frozen one"))
if (length(fail)) {
  cat("\nRUN INVALID. No verdict is given (protocol.md, section 7, validity checks):\n")
  cat(paste0("  - ", fail), sep = "\n")
  cat("What follows (section 7): the defect is found and fixed, the freeze is renewed and recorded if run.R, verdict.R or the\n",
      "package changed, and all cells are run again with the same base seed in a new folder. The invalid run is reported.\n", sep = "")
  quit(save = "no", status = 2L)
}
cat(sprintf("valid full run: base seed %d | %d cells | %d look(s), %d programs per cell and block | made with the frozen package code and run.R\n",
            SEED_FULL, N_CELLS, B, BLOCK_FULL))
cat("validity checks: null check exact (largest difference 0 in every row with u = 0); full-package check largest difference",
    format(max(x$path_maxdiff), digits = 3), "; direct check largest difference", format(max(x$direct_maxdiff), digits = 3), "\n")
if ("warned_blank" %in% names(x) && bad(x$warned_blank != 1))
  cat("note: qtp() did not raise its blank-delta_se issue in every program (share", format(mean(x$warned_blank)), ")\n")
if ("warn_other" %in% names(x) && bad(x$warn_other != 0))
  cat("note: warnings were raised outside qtp() (see warnings.csv and manifest.txt of the run)\n")

# ------------------------------------------------------------------ estimators (section 7)
# Class-weighted mean: mean over classes of the mean over the class's cells (the weights of the
# validation study's balanced accuracy); MCSE (1/K) sqrt(sum_k (1/C_k^2) sum_c se_c^2).
class_mean <- function(d, col) {
  k <- split(d, d$class)
  est <- mean(vapply(k, function(z) mean(z[[col]]), 1))
  se <- sqrt(sum(vapply(k, function(z) sum(z[[paste0(col, "_mcse")]]^2) / nrow(z)^2, 1))) / length(k)
  c(est = est, mcse = se)
}
# Equal-cell-weight mean of a per-cell quantity; MCSE sqrt(sum_c se_c^2) / C.
cell_mean <- function(d, col) c(est = mean(d[[col]]), mcse = sqrt(sum(d[[paste0(col, "_mcse")]]^2)) / nrow(d))
status <- function(q, m, h) if (q - K_MCSE * m > h) "above" else if (q + K_MCSE * m <= h) "below" else "unresolved"
sets <- list(A = function(d) d, B = function(d) d[d$scenario %in% SET_B, ])
set_label <- c(A = "A all scenarios", B = "B benchmark-only")

deciding <- function(d, proc) {
  l <- class_mean(d, paste0("change_", proc))
  fl <- cell_mean(d, paste0("flip_log_", proc))
  fc <- cell_mean(d, paste0("flip_crps_", proc))
  data.frame(quantity = c("L, label-change share", "flip share, log-score skill", "flip share, CRPS skill"),
             value = c(l[["est"]], fl[["est"]], fc[["est"]]),
             mcse = c(l[["mcse"]], fl[["mcse"]], fc[["mcse"]]),
             threshold = c(TH_LABEL, TH_FLIP, TH_FLIP), stringsAsFactors = FALSE)
}
table_for <- function(xx, proc, us) {
  do.call(rbind, lapply(us, function(u) do.call(rbind, lapply(names(sets), function(s) {
    d <- sets[[s]](xx[xx$u == u, ])
    r <- deciding(d, proc)
    r$status <- mapply(status, r$value, r$mcse, r$threshold)
    cbind(u = u, set = s, cells = nrow(d), r, stringsAsFactors = FALSE)
  }))))
}
show <- function(t) {
  t$value <- sprintf("%.4f", t$value)
  t$mcse <- sprintf("%.5f", t$mcse); t$threshold <- sprintf("%.2f", t$threshold)
  print(t, row.names = FALSE, right = FALSE)
}
pm <- function(b, fmt = "%.4f") sprintf(paste0(fmt, " (%.4f)"), b[["est"]], b[["mcse"]])
star <- function(b) if (abs(b[["est"]]) > K_MCSE * b[["mcse"]]) "*" else ""

# ------------------------------------------------------------------ the rule, look by look
cat("\n== Deciding quantities: the default (blank read as 0) against the reference (u stated) ==\n")
cat("   above: value - 3 MCSE > threshold; below: value + 3 MCSE <= threshold; else unresolved\n")
verdict <- NA_character_; at_look <- NA_integer_; D <- NULL
for (k in seq_len(B)) {
  Dk <- table_for(x[x$look == k, ], "zero", U_DECIDE)
  cat(sprintf("\nlook %d of at most %d: %d programs per cell\n", k, MAX_BLOCKS, k * BLOCK_FULL))
  show(Dk)
  D <- Dk; at_look <- k
  if (any(Dk$status == "above")) { verdict <- "TRIGGERED"; break }
  if (all(Dk$status == "below")) { verdict <- "NOT TRIGGERED"; break }
  cat(sprintf("look %d: no quantity is above its threshold and %d are unresolved.\n", k, sum(Dk$status == "unresolved")))
}
if (!is.na(verdict) && at_look < B)
  cat(sprintf("\nNOTE: the file holds %d look(s). The rule was decided at look %d; the later look(s) are not part of the rule and are ignored.\n", B, at_look))
cat("\n== Verdict ==\n")
if (is.na(verdict) && B < MAX_BLOCKS) {
  cat(sprintf("NO VERDICT YET. After look %d no quantity is above its threshold and these are within 3 MCSE of it:\n", B))
  show(D[D$status == "unresolved", ])
  cat(sprintf("The rule (protocol.md, section 7) says: add block %d to every cell and apply verdict.R again.\n", B + 1L),
      sprintf("  Rscript run.R --repo=<repo> --out=<this folder> --mode=full --cores=10 --blocks=%d\n", B + 1L),
      "No secondary table is printed before the rule has been decided.\n", sep = "")
  cat("\nVERDICT: none yet (extend the run by one block)\n")
  quit(save = "no", status = 3L)
}
n_above <- sum(D$status == "above"); n_unres <- sum(D$status == "unresolved")
if (is.na(verdict)) {
  verdict <- "NOT SHOWN HARMLESS (unresolved at the cap)"
  cat(sprintf("NOT SHOWN HARMLESS (unresolved at the cap): at the cap of %d programs per cell none of the 18 quantities is above\nits threshold, and %d are still within 3 MCSE of it:\n",
              MAX_BLOCKS * BLOCK_FULL, n_unres))
  show(D[D$status == "unresolved", ])
} else if (verdict == "TRIGGERED") {
  cat(sprintf("TRIGGERED at look %d: %d of the 18 deciding quantities are above their threshold by more than 3 MCSE.\n", at_look, n_above))
  ab <- D[D$status == "above", ]
  cat("  levels of u with a quantity above its threshold:", paste(sprintf("%.2f", sort(unique(ab$u))), collapse = ", "),
      "| sets:", paste(sort(unique(ab$set)), collapse = ", "),
      "| criteria:", paste(unique(ifelse(grepl("^L,", ab$quantity), "labels (BA criterion)", "sign of mean skill")), collapse = "; "), "\n")
} else {
  cat(sprintf("NOT TRIGGERED at look %d: all 18 deciding quantities are below their threshold by more than 3 MCSE.\n", at_look))
}
literal <- any(D$value > D$threshold)
cat(sprintf("Literal reading at this look (point estimates, no MCSE): %s. %s\n",
            if (literal) "triggered" else "not triggered",
            if (literal == (verdict != "NOT TRIGGERED")) "It agrees with the verdict." else
              "It differs from the verdict only through Monte Carlo error; the verdict above is the protocol's."))

cat("\n== What the rule says to do next (register, SCO-016; protocol.md, sections 7 and 8) ==\n")
if (verdict == "NOT TRIGGERED") {
  cat("The default stays: a blank delta_se is read as 0. This simulation becomes the warrant of SCO-016 (own_simulation),\n",
      "for commitments from outside the data (anchor_tau_share = 0), u up to .20 and the design of protocol.md, section 3.\n",
      "No code change. This verdict does NOT say that skill, coverage or labels are unaffected: read the tables below.\n", sep = "")
} else {
  cat("Require delta_se for non-theory commitments (or warn) instead of defaulting to 0.\n",
      "Scope: commitments from outside the data (anchor_tau_share = 0), the layout that was simulated. For commitments\n",
      "copied from a source in the data the default keeps the heterogeneity share; that layout was not simulated.\n",
      "What discharges the verdict is defined in protocol.md, section 8: an error, or a dedicated warning for these rows.\n",
      "The issue line that qtp() already prints does not discharge it. The maintainer decides between the two forms.\n", sep = "")
  if (verdict != "TRIGGERED")
    cat("The verdict rests on Monte Carlo error at the cap: the default was not shown to stay below the thresholds, so it\n",
        "does not count as warranted (protocol.md, section 7).\n", sep = "")
  hot <- function(s) any(D$status[D$set == s] != "below")
  if (hot("A") && !hot("B"))
    cat("NOTE: only set A is not below its thresholds. The benchmark-only programs (set B) stay below every threshold, so\n",
        "the harm comes through theory-derived commitments. The register's consequence names non-theory commitments and\n",
        "would not remove it. The maintainer must decide whether the requirement should also cover theory-derived commitments.\n", sep = "")
  if (hot("B"))
    cat("Set B (programs whose commitments are all non-theory) is among the sets that are not below their thresholds: the\n",
        "consequence named by the register addresses the harm found.\n", sep = "")
  if (verdict == "TRIGGERED" && all(D$u[D$status == "above"] == .20))
    cat("NOTE: the rule is triggered at u = .20 only. No stated delta_se of a scored row in the bundled TPB data is that\n",
        "large (the largest is .074; protocol.md, section 3).\n", sep = "")
}

# ------------------------------------------------------------------ secondary tables (reported only)
X <- x[x$look == at_look, ]
cat(sprintf("\n\n== Secondary tables (reported only; none enters the verdict). Look %d, %d programs per cell. ==\n", at_look, at_look * BLOCK_FULL))
cat("   MCSE in parentheses. A paired difference is marked * when it is larger than 3 MCSE in absolute value (section 6).\n")

cat("\n-- S1. Share of programs whose label changes (default against reference), by scenario; equal cell weights --\n")
t <- do.call(rbind, lapply(SCENARIOS, function(s) data.frame(scenario = s, class = CLASS_OF[[s]],
  t(vapply(U_DECIDE, function(u) pm(cell_mean(X[X$u == u & X$scenario == s, ], "change_zero")), "")), stringsAsFactors = FALSE)))
names(t)[3:5] <- paste0("u=", U_DECIDE); print(t, row.names = FALSE, right = FALSE)

cat("\n-- S2. The scenario's class as a truth: share of programs whose realized class equals it, and share indeterminate --\n")
cat("   (class definitions of the validation study on the realized bias paths; stated SE = u; protocol.md, section 3)\n")
t <- do.call(rbind, lapply(SCENARIOS, function(s) data.frame(scenario = s,
  t(vapply(U_ALL, function(u) { d <- X[X$u == u & X$scenario == s, ]; sprintf("%.3f / %.3f", mean(d$real_same), mean(d$real_indet)) }, "")),
  stringsAsFactors = FALSE)))
names(t)[2:5] <- paste0("u=", U_ALL, " same/indet"); print(t, row.names = FALSE, right = FALSE)

cat("\n-- S3. Balanced accuracy AGAINST THE SCENARIO CLASSES, and its signed change (default minus reference) --\n")
cat("   Not a measure of accuracy at u > 0: table S2 shows how many programs no longer belong to their scenario's class.\n")
cat("   A change of either sign cannot be read as 'the default is harmless' or 'the default helps' (section 7).\n")
for (s in names(sets)) {
  cat("\nset", set_label[[s]], "\n")
  t <- do.call(rbind, lapply(U_ALL, function(u) {
    d <- sets[[s]](X[X$u == u, ])
    v <- vapply(c("ref", "zero", "tau", "fse"), function(p) pm(class_mean(d, paste0("recall_", p))), "")
    dba <- class_mean(d, "drecall_zero")
    pc <- vapply(split(d, d$class), function(z) sprintf("%+.3f", mean(z$drecall_zero)), "")
    data.frame(u = u, t(v), signed_change_zero = paste0(pm(dba, "%+.4f"), star(dba)),
               change_in_recall_by_class = paste(names(pc), pc, collapse = ", "), stringsAsFactors = FALSE)
  }))
  print(t, row.names = FALSE, right = FALSE)
}

cat("\n-- S4. Skill: the size of the change, which the sign-flip criterion does not see --\n")
cat("   A flip share below .05 says only that the SIGN of a program's mean skill rarely changes. It does not say that\n")
cat("   skill is unaffected. Paired change = default minus reference, mean over programs.\n")
for (s in names(sets)) {
  t <- do.call(rbind, lapply(U_ALL, function(u) {
    d <- sets[[s]](X[X$u == u, ])
    a <- cell_mean(d, "dskill_log_zero"); b <- cell_mean(d, "dskill_crps_zero")
    data.frame(set = s, u = u, change_log_skill = paste0(pm(a, "%+.4f"), star(a)), change_crps_skill = paste0(pm(b, "%+.5f"), star(b)),
               positive_log_ref = pm(cell_mean(d, "pos_log_ref")), positive_log_zero = pm(cell_mean(d, "pos_log_zero")),
               relation_flips_log = pm(cell_mean(d, "relflip_log_zero")), relation_flips_crps = pm(cell_mean(d, "relflip_crps_zero")),
               stringsAsFactors = FALSE)
  }))
  print(t, row.names = FALSE, right = FALSE)
}
cat("   positive_log_*: share of programs with positive mean log-score skill; relation_flips_*: mean share of a program's\n")
cat("   relations whose mean skill changes sign.\n")

cat("\n-- S5. Coverage of the 95% interval by scenario. The target is .95 in M and M_scope only (unbiased commitments) --\n")
t <- do.call(rbind, lapply(SCENARIOS, function(s) do.call(rbind, lapply(U_ALL, function(u) {
  d <- X[X$u == u & X$scenario == s, ]; dc <- cell_mean(d, "dcov_zero")
  data.frame(scenario = s, target_.95 = if (s %in% CAL) "yes" else "no", u = u, ref = pm(cell_mean(d, "cov_ref")),
             zero = pm(cell_mean(d, "cov_zero")), change = paste0(pm(dc, "%+.4f"), star(dc)), stringsAsFactors = FALSE)
}))))
print(t, row.names = FALSE, right = FALSE)

cat("\n-- S6. The two imputations against the reference (same quantities and thresholds; not part of the rule) --\n")
cat("   Fixed proxies: in this design the relation's tau and the founding SE are unrelated to the true u by construction\n")
cat("   (section 5). The table shows what they do to labels and signs; it cannot say which remedy suits a real sheet.\n")
for (p in c("tau", "fse")) {
  cat("\nprocedure", p, "\n")
  show(table_for(X, p, U_ALL))
}

cat("\n-- S7. NA -> error: programs that 'require delta_se for non-theory commitments' would stop --\n")
cat("   affected = under the default, the label or the sign of a mean skill differs from the reference result\n")
t <- do.call(rbind, lapply(U_ALL, function(u) {
  d <- X[X$u == u, ]
  data.frame(u = u, stopped = sprintf("%.4f", mean(d$stop_nontheory)), stopped_and_affected = pm(cell_mean(d, "stopped_affected")),
             stopped_not_affected = pm(cell_mean(d, "stopped_unaffected")), not_stopped_but_affected = pm(cell_mean(d, "passed_affected")),
             stringsAsFactors = FALSE)
}))
print(t, row.names = FALSE, right = FALSE)

cat("\n-- S8. The deciding quantities within each scenario and each factor level --\n")
by_level <- function(col, levels_of, d0) {
  do.call(rbind, lapply(levels_of, function(g) do.call(rbind, lapply(U_DECIDE, function(u) {
    d <- d0[d0$u == u & d0[[col]] == g, ]
    r <- if (col == "scenario") {  # one class per scenario: L is the scenario's label-change share
      l <- cell_mean(d, "change_zero"); fl <- cell_mean(d, "flip_log_zero"); fc <- cell_mean(d, "flip_crps_zero")
      data.frame(quantity = c("label-change share", "flip share, log-score skill", "flip share, CRPS skill"),
                 value = c(l[["est"]], fl[["est"]], fc[["est"]]), mcse = c(l[["mcse"]], fl[["mcse"]], fc[["mcse"]]),
                 threshold = c(TH_LABEL, TH_FLIP, TH_FLIP), stringsAsFactors = FALSE)
    } else deciding(d, "zero")
    r$status <- mapply(status, r$value, r$mcse, r$threshold)
    cbind(by = col, level = as.character(g), u = u, r, stringsAsFactors = FALSE)
  }))))
}
sc <- by_level("scenario", SCENARIOS, X)
show(sc)
fl <- do.call(rbind, lapply(FACTORS, function(f) by_level(f, sort(unique(X[[f]])), X)))
cat("\nfactor levels, set A\n")
show(fl)
if (verdict == "NOT TRIGGERED") {
  lim <- rbind(sc[sc$status == "above", ], fl[fl$status == "above", ])
  cat("\n== Limitations of the NOT TRIGGERED verdict (protocol.md, section 7) ==\n")
  if (!nrow(lim)) cat("None: no scenario and no factor level is above a threshold by the 3-MCSE test.\n") else {
    cat("Scenarios or factor levels with a quantity above its threshold:\n"); show(lim)
  }
}
cat("\nVERDICT: ", verdict, "\n", sep = "")
