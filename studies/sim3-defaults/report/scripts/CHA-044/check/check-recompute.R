## Independent check of the CHA-044 section numbers. Read-only; base R; one process.
o <- "C:/qtpR-sim/out-sim3/CHA-044"
f <- file.path(o, "cells.csv")
d <- read.csv(f, stringsAsFactors = FALSE)
cat("md5", unname(tools::md5sum(f)), "rows", nrow(d), "cols", ncol(d), "\n")
cat("stamps", length(unique(d$stamp)), "modes", paste(unique(d$mode)), "\n")
ex <- subset(d, arm == "exact"); sm <- subset(d, arm == "sim")
cat("exact", nrow(ex), "sim", nrow(sm), "reps", paste(unique(sm$reps)), "seed", paste(unique(sm$seed_base)), "\n")
cat("max num_err", max(d$num_err, na.rm = TRUE), "max marg_err", max(d$marg_err, na.rm = TRUE), "\n")
cat("verdict pairs", sum(d$n_verdict_pairs, na.rm = TRUE), "direct", sum(sm$n_direct, na.rm = TRUE),
    "mismatch", sum(sm$n_direct_mismatch, na.rm = TRUE), "\n")
tp <- subset(sm, layout %in% c("tpb_commitment", "tpb_reference"))
cat("tpb cells", nrow(tp), "identity TRUE", sum(as.logical(tp$tpb_identity)), "\n")
B <- .025 + 1e-6
s1 <- rbind(subset(ex, scenario == "null"), subset(tp, scenario == "null"))
cat("step1 cells", nrow(s1), "\n")
for (P in c("D","B","J","S")) {
  v <- s1[[paste0("ex_null_narrow_max_", P)]]; w <- s1[[paste0("ex_null_wide_max_", P)]]
  i <- which.max(v)
  cat(sprintf("%s narrow max %.7f %s n=%s r2=%s above %d ; wide max %.7f %s above %d\n", P, v[i], s1$layout[i], s1$n[i],
      s1$loading[i], sum(v > B), max(w), s1$layout[which.max(w)], sum(w > B)))
}
e0 <- subset(ex, scenario == "null")
cat(sprintf("D n=20 r2=0: %.6f\n", e0$ex_null_narrow_D[e0$n == 20 & e0$loading == 0]))
cat("either verdict (narrow + wide), exact null, largest by loading:\n")
for (P in c("D","B","J","S")) {
  a <- e0[[paste0("ex_null_narrow_", P)]] + e0[[paste0("ex_null_wide_", P)]]
  m <- tapply(a, e0$loading, max); i <- which.max(a)
  cat(P, sprintf("%.4f", m), sprintf("| overall %.4f at r2=%s n=%s", a[i], e0$loading[i], e0$n[i]), "\n")
}
pw <- subset(ex, scenario %in% c("narrow_125", "narrow_167"))
pm <- sapply(c("D","B","J","S"), function(P) mean(pw[[paste0("ex_alt_correct_", P)]]))
cat("power cells", nrow(pw), sprintf("%.4f", pm), sprintf("J-B %.4f", pm[3]-pm[2]), "\n")
lo <- subset(pw, loading <= .5)
cat("cells r2<=.5", nrow(lo), sprintf("J-B %.4f", mean(lo$ex_alt_correct_J) - mean(lo$ex_alt_correct_B)), "\n")
tr <- subset(sm, scenario == "null"); cf <- subset(sm, scenario %in% c("null","mixed_narrow","mixed_wide"))
cat("null", nrow(tr), "null+mixed", nrow(cf), "\n")
for (P in c("B","J")) {
  W <- pmax(tr[[paste0("ex_p_narrow_warn_",P,"_none")]], tr[[paste0("ex_p_wide_warn_",P,"_none")]])
  U <- pmax(cf[[paste0("ex_ub_narrow_",P,"_H1")]], cf[[paste0("ex_ub_wide_",P,"_H1")]])
  bl <- function(dr) { a <- tr[[paste0("ex_att_",dr,"_",P,"_none")]]; !is.na(a) & a > 0 & tr[[paste0("ex_poss_",dr,"_",P,"_H1")]] == 0 }
  bn <- bl("narrow"); bw <- bl("wide")
  cat(sprintf("%s W %.4f above %d U %.5f blind n %d w %d either %d both %d\n", P, max(W), sum(W > B), max(U), sum(bn), sum(bw), sum(bn|bw), sum(bn&bw)))
  x <- tr[bn | bw, c("layout","n","G","loading")]; x$nar <- bn[bn|bw]; x$wid <- bw[bn|bw]
  print(x[order(x$layout, x$loading, x$n, x$G), ], row.names = FALSE)
}
t1 <- read.csv(file.path(o, "timing.csv")); t2 <- read.csv(file.path(o, "tables_timing.csv"))
cat("timing rows", nrow(t1), "sum secs_total", sum(t1$secs_total), "tables rows", nrow(t2), "\n")
print(names(t2))
