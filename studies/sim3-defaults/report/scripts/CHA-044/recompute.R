## Recompute the deciding numbers of CHA-044 from cells.csv (read-only). Base R only.
f <- "C:/qtpR-sim/out-sim3/CHA-044/cells.csv"
d <- read.csv(f, stringsAsFactors = FALSE)
cat("file:", f, "\nmd5:", unname(tools::md5sum(f)), "\nrows:", nrow(d), " columns:", ncol(d), "\n")
cat("arms:\n"); print(table(d$arm)); cat("modes:\n"); print(table(d$mode))
cat("stamps:\n"); print(table(d$stamp)); cat("seed bases:\n"); print(table(d$seed_base, useNA = "ifany"))
sim <- d[d$arm == "sim", ]; ex <- d[d$arm == "exact", ]
cat("reps in sim cells:\n"); print(table(sim$reps))
TOL <- 1e-6; COV <- 0.025
tp <- sim[sim$layout %in% c("tpb_commitment", "tpb_reference"), ]
s1 <- rbind(ex[ex$scenario == "null", ], tp[tp$scenario == "null", ])
cat("\nStep 1 cells:", nrow(s1), "\n")
for (P in c("D", "B", "J", "S")) {
  v <- s1[[paste0("ex_null_narrow_max_", P)]]; i <- which.max(v)
  cat(sprintf("  %s narrow: max %.7f (layout %s, n %s, r2 %s); cells above .025+1e-6: %d\n", P, v[i], s1$layout[i], s1$n[i], s1$loading[i], sum(v > COV + TOL)))
  w <- s1[[paste0("ex_null_wide_max_", P)]]; j <- which.max(w)
  cat(sprintf("  %s wide:   max %.7f (layout %s); cells above: %d\n", P, w[j], s1$layout[j], sum(w > COV + TOL)))
}
## register's own value: D at n = 20, r2 = 0
r <- ex[ex$scenario == "null" & ex$n == 20 & ex$loading == 0, ]
cat(sprintf("  D narrow at n = 20, r2 = 0 (register's .0353): %.6f\n", r$ex_null_narrow_D))
pw <- ex[ex$scenario %in% c("narrow_125", "narrow_167"), ]
pm <- sapply(c("D", "B", "J", "S"), function(P) mean(pw[[paste0("ex_alt_correct_", P)]]))
cat("\nPower cells:", nrow(pw), " mean power:", sprintf("%s %.4f", names(pm), pm), " J-B:", sprintf("%.4f", pm["J"] - pm["B"]), "\n")
trig <- sim[sim$scenario == "null", ]; conf <- sim[sim$scenario %in% c("null", "mixed_narrow", "mixed_wide"), ]
cat("\nStep 2: null cells", nrow(trig), "; null and mixed cells", nrow(conf), "\n")
for (P in c("B", "J", "D")) {
  w <- pmax(trig[[paste0("ex_p_narrow_warn_", P, "_none")]], trig[[paste0("ex_p_wide_warn_", P, "_none")]])
  u <- pmax(conf[[paste0("ex_ub_narrow_", P, "_H1")]], conf[[paste0("ex_ub_wide_", P, "_H1")]])
  i <- which.max(w); j <- which.max(u)
  bl <- function(dir) { a <- trig[[paste0("ex_att_", dir, "_", P, "_none")]]; !is.na(a) & a > 0 & trig[[paste0("ex_poss_", dir, "_", P, "_H1")]] == 0 }
  bn <- bl("narrow"); bw <- bl("wide")
  cat(sprintf("  %s: W = %.4f (%s n %s G %s r2 %s); W above cov_p in %d of %d; U = %.5f (%s n %s G %s r2 %s %s); blind narrow %d, wide %d, either %d\n",
      P, w[i], trig$layout[i], trig$n[i], trig$G[i], trig$loading[i], sum(w > COV + TOL), length(w),
      u[j], conf$layout[j], conf$n[j], conf$G[j], conf$loading[j], conf$scenario[j], sum(bn), sum(bw), sum(bn | bw)))
  if (P != "D") { b <- trig[bn | bw, ]; cat("    blind layouts with n >= 20 or TPB-size: \n"); print(b[b$layout != "equal" | b$n >= 20, c("layout", "n", "G", "loading")][, ], row.names = FALSE)
    cat("    TPB layouts blind? commitment/reference:", any((bn | bw)[trig$layout %in% c("tpb_commitment", "tpb_reference")]), "\n") }
}
cat("\nGates: max num_err", format(max(d$num_err, na.rm = TRUE)), " max marg_err", format(max(d$marg_err, na.rm = TRUE)),
    "\n  count pairs", sum(d$n_verdict_pairs, na.rm = TRUE), " direct verdicts", sum(sim$n_direct, na.rm = TRUE),
    " mismatches", sum(sim$n_direct_mismatch, na.rm = TRUE), " tpb_identity TRUE in", sum(tp$tpb_identity %in% c(TRUE, "TRUE")), "of", nrow(tp), "\n")
cat("\nTPB null, largest per-group narrow rate:\n"); print(tp[tp$scenario == "null", c("layout", "ex_null_narrow_max_D", "ex_null_narrow_max_B", "ex_null_narrow_max_J")], row.names = FALSE, digits = 4)
tm <- tp[tp$scenario == "mixed_narrow", ]
cat("\nTPB mixed_narrow correct warning per group:\n"); print(tm[, c("layout", "g_alt_warn_B_none", "g_alt_warn_B_H1", "g_alt_warn_J_none", "g_alt_warn_J_H1", "g_alt_warn_B_none_mcse", "g_alt_warn_J_none_mcse")], row.names = FALSE, digits = 4)
tt <- read.csv("C:/qtpR-sim/out-sim3/CHA-044/timing.csv")
cat("\nsum of cell secs_total:", sum(tt$secs_total, na.rm = TRUE), " tables secs:", sum(read.csv("C:/qtpR-sim/out-sim3/CHA-044/tables_timing.csv")$secs, na.rm = TRUE), "\n")
