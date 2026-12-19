# Independent check of the SIM-028 section (read-only on the output files).
s1 <- read.csv("C:/qtpR-sim/out-sim3/SIM-028/cells.csv", stringsAsFactors = FALSE)
s2 <- read.csv("C:/qtpR-sim/out-sim3/SIM-028/cells-stage2.csv", stringsAsFactors = FALSE)
cat("rows stage1", nrow(s1), " stage2", nrow(s2), "\n")
cat("stage2 cells:", paste(sort(s2$cell), collapse = " "), "\n")
cat("reps stage2:", paste(unique(s2$reps), collapse = " "), " n_error total:", sum(s1$n_error), sum(s2$n_error), "\n")
cat("programs stage1:", sum(s1$reps), " extra stage2:", sum(s2$reps) - sum(s1$reps[match(s2$cell, s1$cell)]), "\n")
for (v in c("truth_ok", "manip_ok", "rows_ok")) cat(v, range(s1[[v]]), range(s2[[v]]), "\n")
for (v in c("run_md5", "verdict_md5", "package_md5", "base_seed", "mode"))
  cat(v, unique(c(s1[[v]], s2[[v]])), "\n")
v3 <- function(d) { d <- d[d$hyp == "null", ]
  max(sapply(1:3, function(j) abs(d[[paste0("bias", j)]]) / d[[paste0("bias", j, "_mcse")]])) }
cat("V3 max |bias|/MCSE stage1", round(v3(s1), 2), " stage2", round(v3(s2), 2), "\n")
edge <- function(r, m, n) {
  b <- r * (1 - r) / n
  D <- if (b > 0 && m > 0) max(1, m^2 / b) else 1
  elo <- sqrt(.025 * .975 * D / n); ehi <- sqrt(.075 * .925 * D / n)
  dlo <- (r - .025) / elo; dhi <- (.075 - r) / ehi
  d <- if (r < .025) dlo else if (r > .075) dhi else min(dlo, dhi)
  c(rate = r, mcse = m, dist = d, near = abs(r - .075) < 3 * ehi || abs(r - .025) < 3 * elo)
}
out <- do.call(rbind, lapply(sort(s2$cell), function(cl) {
  x <- s2[s2$cell == cl, ]
  a <- edge(x$stab, x$stab_mcse, x$stab_n); b <- edge(x$change, x$change_mcse, x$change_n)
  data.frame(path = cl, name = x$name, stab = round(a["rate"], 4), stab_se = round(a["mcse"], 4),
             stab_d = round(a["dist"], 2), stab_near = as.logical(a["near"]),
             chg = round(b["rate"], 4), chg_se = round(b["mcse"], 4),
             chg_d = round(b["dist"], 2), chg_near = as.logical(b["near"]))
}))
rownames(out) <- NULL
print(out)
