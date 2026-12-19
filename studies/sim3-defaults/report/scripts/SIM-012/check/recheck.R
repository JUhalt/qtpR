# Independent recheck of the numbers in section.md (SIM-012). Reads only.
x <- read.csv("C:/qtpR-sim/out-sim3/SIM-012/cells.csv", stringsAsFactors = FALSE)
tm <- read.csv("C:/qtpR-sim/out-sim3/SIM-012/timing.csv", stringsAsFactors = FALSE)
x <- x[order(x$cell), ]
f <- function(v, d = 5) formatC(v, format = "f", digits = d)
cat("rows", nrow(x), "programs", unique(x$programs), "failed", sum(x$failed),
    "warned", paste(x$warned_programs, collapse = ","), "sum", sum(x$warned_programs),
    "kinds max", max(x$warning_kinds), "\n")
cat("fingerprint", unique(x$package_fingerprint), "run_md5", unique(x$run_md5),
    "version", unique(x$package_version), "\n")
ncols <- c("stab_pairs_n", "stab_reviews_n", "stab_relation_n", "stab12_n", "stab23_n",
           "rev1_n", "rev2_n", "rev3_n", "rel_n")
cat("min _n", min(as.matrix(x[, ncols])), "\n")
P <- c("stab_pairs", "stab_reviews", "stab_relation")
c1 <- x[x$cell == 1, ]
for (p in P) {
  r <- c1[[p]]; s <- c1[[paste0(p, "_mcse")]]
  cat("control", p, f(r), f(s), "att z", f((r - 50/1001)/s, 2),
      "edge dist", f(min(r - .025, .075 - r)/s, 2), "\n")
}
for (i in seq_len(nrow(x))) {
  zz <- sapply(P, function(p) (x[[p]][i] - .075)/x[[paste0(p, "_mcse")]][i])
  cat("cell", x$cell[i], paste(P, f(unlist(x[i, P])), f(zz, 2), collapse = " | "),
      "max+3se", f(max(unlist(x[i, P]) + 3*unlist(x[i, paste0(P, "_mcse")]))), "\n")
}
tc <- x[x$cell != 1, ]
cat("rates below .025 in test cells:", sum(as.matrix(tc[, P]) < .025), "\n")
c310 <- x[x$cell %in% 3:10, ]
cat("cells 3-10 all <= .075:", all(as.matrix(c310[, P]) <= .075), "\n")
cat("cells 7-10 any > .075:", any(as.matrix(x[x$cell %in% 7:10, P]) > .075), "\n")
S <- c("stab12", "stab23", "rev1", "rev2", "rev3")
for (i in seq_len(nrow(x))) for (s in S) if (x[[s]][i] > .075)
  cat("single above .075: cell", x$cell[i], s, f(x[[s]][i]), f(x[[paste0(s, "_mcse")]][i]), "\n")
c6 <- x[x$cell == 6, ]
for (o in c(1, 2, 5)) { co <- x[x$cell == o, ]
  for (p in P) cat("cell 6 minus", o, p, f(c6[[p]] - co[[p]]),
    f(sqrt(c6[[paste0(p, "_mcse")]]^2 + co[[paste0(p, "_mcse")]]^2)), "\n") }
for (k in c(4, 6, 12, 13)) { ck <- x[x$cell == k, ]
  cat("cell", k, "pooled fall", f(ck$true_pub_pooled_2000 - ck$true_pub_pooled_2030, 4),
      "theta 2000", f(ck$true_pub_theta_2000, 4), "theta 2030", f(ck$true_pub_theta_2030, 4),
      "pubtheta_change", f(ck$pubtheta_change, 4), f(ck$pubtheta_change_mcse, 4),
      "rel_excess", f(ck$rel_excess), f(ck$rel_excess_mcse),
      "SE 2000", f(ck$true_se_low_2000, 3), f(ck$true_se_high_2000, 3),
      "SE 2030", f(ck$true_se_low_2030, 3), f(ck$true_se_high_2030, 3),
      "cor_y_n", f(ck$cor_y_n, 3), "\n") }
cat("cor_y_n all cells:", paste(x$cell, f(x$cor_y_n, 3), sep = ":", collapse = " "), "\n")
B <- c("bx12_low", "bx12_mid", "bx12_high", "bx23_low", "bx23_mid", "bx23_high")
for (k in c(1, 2, 5, 6)) { ck <- x[x$cell == k, ]
  cat("cell", k, paste(B, f(unlist(ck[, B])), f(unlist(ck[, paste0(B, "_mcse")])), collapse = "; "), "\n") }
cat("timing sum", f(sum(tm$cell_seconds), 1), "h", f(sum(tm$cell_seconds)/3600, 3),
    "min", f(min(tm$cell_seconds), 1), "max", f(max(tm$cell_seconds), 1), "\n")
