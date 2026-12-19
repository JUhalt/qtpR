# SIM-028: recompute the deciding numbers from the output files (read-only).
# Independent re-implementation of protocol.md section 7 (steps 0-2, stage 2) and of the
# PROTOCOL.md section 5 mapping. Reads cells.csv and cells-stage2.csv; writes nothing
# except to standard output.
out <- "C:/qtpR-sim/out-sim3/SIM-028"
s1 <- read.csv(file.path(out, "cells.csv"), stringsAsFactors = FALSE)
s2 <- read.csv(file.path(out, "cells-stage2.csv"), stringsAsFactors = FALSE)
cat("md5 cells.csv        ", unname(tools::md5sum(file.path(out, "cells.csv"))), "\n")
cat("md5 cells-stage2.csv ", unname(tools::md5sum(file.path(out, "cells-stage2.csv"))), "\n")
cat("rows: stage 1", nrow(s1), " stage 2", nrow(s2), "\n")
cat("identity columns, stage 1:", paste(unique(s1$run_md5), unique(s1$verdict_md5), unique(s1$package_md5), unique(s1$base_seed)), "\n")
cat("identity columns, stage 2:", paste(unique(s2$run_md5), unique(s2$verdict_md5), unique(s2$package_md5), unique(s2$base_seed)), "\n")
cat("programs: stage 1", sum(s1$reps), " stage-2 rows", sum(s2$reps),
    " added at stage 2", sum(s2$reps) - sum(s1$reps[match(s2$cell, s1$cell)]),
    " total", sum(s1$reps) + sum(s2$reps) - sum(s1$reps[match(s2$cell, s1$cell)]), "\n")
cat("failed programs: stage 1", sum(s1$n_error), " stage 2", sum(s2$n_error), "\n")
cat("truth_ok, manip_ok, rows_ok all 1: stage 1", all(s1$truth_ok == 1 & s1$manip_ok == 1 & s1$rows_ok == 1),
    " stage 2", all(s2$truth_ok == 1 & s2$manip_ok == 1 & s2$rows_ok == 1), "\n")
nul1 <- s1[s1$hyp == "null", ]
v3 <- function(d) { bad <- rep(FALSE, nrow(d)); for (j in 1:3) {
  b <- d[[paste0("bias", j)]]; s <- d[[paste0("bias", j, "_mcse")]]; bad <- bad | abs(b) > 4 * s }; bad }
z3 <- function(d) apply(sapply(1:3, function(j) abs(d[[paste0("bias", j)]]) / d[[paste0("bias", j, "_mcse")]]), 1, max)
cat("V3 failures: stage 1", sum(v3(nul1)), " stage 2", sum(v3(s2)),
    "; largest |bias|/MC SE stage 1", round(max(z3(nul1)), 2), " stage 2", round(max(z3(s2)), 2), "\n")

band <- c(.025, .075)
pool <- function(r, s, n) { tot <- sum(n); rate <- sum(n * r) / tot; mc <- sqrt(sum((n * s)^2)) / tot
  bin <- rate * (1 - rate) / tot; D <- if (bin > 0 && mc > 0) max(1, mc^2 / bin) else 1
  list(rate = rate, mcse = mc, n = tot, D = D, elo = sqrt(.025 * .975 * D / tot), ehi = sqrt(.075 * .925 * D / tot)) }
st1 <- function(x) if (x$rate > band[2] + 3 * x$ehi) "LIMIT liberal" else if (x$rate < band[1] - 3 * x$elo) "LIMIT conservative" else
  if (x$rate >= band[1] + 3 * x$elo && x$rate <= band[2] - 3 * x$ehi) "FIT" else "UNDECIDED"
st2 <- function(x) if (x$rate > band[2]) "LIMIT liberal" else if (x$rate < band[1]) "LIMIT conservative" else "FIT"
near <- function(x) abs(x$rate - band[2]) < 3 * x$ehi || abs(x$rate - band[1]) < 3 * x$elo
comb <- function(s) if (any(startsWith(s, "LIMIT"))) "LIMIT" else if (all(s == "FIT")) "FIT FOR USE" else "UNDECIDED"

paths <- nul1[order(nul1$path), c("path", "name", "set", "unit")]
units <- unique(paths$unit)
res <- list()
for (u in units) {
  cells <- paths$path[paths$unit == u]
  r1 <- nul1[match(cells, nul1$cell), ]
  t1 <- lapply(c("stab", "change"), function(q) pool(r1[[q]], r1[[paste0(q, "_mcse")]], r1[[paste0(q, "_n")]]))
  s1st <- sapply(t1, st1); v1 <- comb(s1st)
  stage <- 1; fin <- s1st; v <- v1; nr <- c(FALSE, FALSE); tt <- t1
  if (v1 == "UNDECIDED") {
    r2 <- s2[match(cells, s2$cell), ]
    if (any(is.na(r2$cell))) stop("stage-2 row missing for unit ", u)
    tt <- lapply(c("stab", "change"), function(q) pool(r2[[q]], r2[[paste0(q, "_mcse")]], r2[[paste0(q, "_n")]]))
    fin <- sapply(tt, st2); nr <- sapply(tt, near); v <- comb(fin); stage <- 2
  }
  rec <- if (v == "FIT FOR USE" && !any(nr)) "W" else if (v == "FIT FOR USE") "U" else if (!any(nr)) "C" else "U"
  res[[length(res) + 1]] <- data.frame(unit = u, paths = paste(cells, collapse = ","), stage = stage,
    stab = tt[[1]]$rate, stab_mcse = tt[[1]]$mcse, stab_D = tt[[1]]$D, stab_s1 = s1st[1], stab_fin = fin[1], stab_near = nr[1],
    change = tt[[2]]$rate, change_mcse = tt[[2]]$mcse, change_D = tt[[2]]$D, change_s1 = s1st[2], change_fin = fin[2], change_near = nr[2],
    elo_change = tt[[2]]$elo, ehi_change = tt[[2]]$ehi, elo_stab = tt[[1]]$elo, ehi_stab = tt[[1]]$ehi,
    verdict = v, record = rec, stringsAsFactors = FALSE)
}
R <- do.call(rbind, res)
options(width = 250)
cat("\nUnits sent to stage 2 by the stage-1 rule:", paste(R$unit[R$stage == 2], collapse = ", "), "(", sum(R$stage == 2), ")\n")
cat("Stage-2 rows present for cells:", paste(sort(s2$cell), collapse = ", "), "\n\n")
fmt <- R; for (k in c("stab", "stab_mcse", "change", "change_mcse", "elo_change", "ehi_change", "elo_stab", "ehi_stab")) fmt[[k]] <- sprintf("%.4f", R[[k]])
for (k in c("stab_D", "change_D")) fmt[[k]] <- sprintf("%.2f", R[[k]])
print(fmt[, c("unit", "paths", "stage", "stab", "stab_mcse", "stab_D", "stab_s1", "stab_fin", "stab_near",
              "change", "change_mcse", "change_D", "change_s1", "change_fin", "change_near", "verdict", "record")], row.names = FALSE)

cat("\nControl (unit 1): stab", sprintf("%.4f (%.4f)", R$stab[1], R$stab_mcse[1]), " change", sprintf("%.4f (%.4f)", R$change[1], R$change_mcse[1]), R$verdict[1], "\n")

cat("\nStage-2 units: distance of each rate from the nearer edge in edge SEs (3 = the near-edge guard)\n")
S <- R[R$stage == 2, ]
d_ed <- function(r, lo, hi) { a <- (r - .025) / lo; b <- (.075 - r) / hi; ifelse(abs(r - .025) / lo < abs(.075 - r) / hi, a, b) }
print(data.frame(unit = S$unit, stab = sprintf("%.4f", S$stab), stab_edgeSEs = sprintf("%+.2f", d_ed(S$stab, S$elo_stab, S$ehi_stab)),
                 change = sprintf("%.4f", S$change), change_edgeSEs = sprintf("%+.2f", d_ed(S$change, S$elo_change, S$ehi_change)),
                 verdict = S$verdict, record = S$record), row.names = FALSE)
cat("(positive = inside the band, negative = outside; |value| < 3 sets the near-edge flag)\n")

# Per-path records
P <- merge(paths, R[, c("unit", "stage", "verdict", "record")], by = "unit")
P <- P[order(P$path), ]
cat("\nPaths by set, verdict and record (PROTOCOL.md section 5 mapping):\n")
print(table(set = factor(P$set, c("register", "added", "pointB")), verdict = P$verdict))
print(table(set = factor(P$set, c("register", "added", "pointB")), record = P$record))
for (s in c("register", "added", "pointB")) for (r in c("W", "C", "U"))
  cat(sprintf("  %-8s %s: %s\n", s, r, paste(P$path[P$set == s & P$record == r], collapse = ", ")))
cat("\nUnits:", nrow(R), "; unit records:", paste(names(table(R$record)), table(R$record), collapse = "  "), "\n")
cat("\nLIMIT units flagged near edge where one test is a LIMIT without the flag (ambiguous for the mapping):\n")
amb <- R[R$verdict == "LIMIT" & R$stage == 2 & ((startsWith(R$stab_fin, "LIMIT") & !R$stab_near) | (startsWith(R$change_fin, "LIMIT") & !R$change_near)) & (R$stab_near | R$change_near), ]
print(amb[, c("unit", "stab_fin", "stab_near", "change_fin", "change_near")], row.names = FALSE)

cat("\nTiming (timing.csv, timing-stage2.csv): sum of cell wall seconds",
    round(sum(read.csv(file.path(out, "timing.csv"))$cell_seconds), 1), "and",
    round(sum(read.csv(file.path(out, "timing-stage2.csv"))$cell_seconds), 1), "\n")
w1 <- read.csv(file.path(out, "warnings.csv"), stringsAsFactors = FALSE); w2 <- read.csv(file.path(out, "warnings-stage2.csv"), stringsAsFactors = FALSE)
cat("warnings of kind 'other': stage 1", sum(w1$kind == "other"), " stage 2", sum(w2$kind == "other"), "\n")

# Supplementary (not a reading the rulings define): would each W unit also be 'fit' under the first
# design's guard, i.e. both rates at least 3 of their own MC SEs inside [.025, .075]?
Wn <- R[R$record == "W", ]
inside <- with(Wn, stab - 3 * stab_mcse >= .025 & stab + 3 * stab_mcse <= .075 &
                   change - 3 * change_mcse >= .025 & change + 3 * change_mcse <= .075)
cat("\nW units inside the band by 3 of their own MC SEs (both rates):", sum(inside), "of", nrow(Wn), "\n")
