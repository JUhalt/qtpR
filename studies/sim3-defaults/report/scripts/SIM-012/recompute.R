# Recompute the deciding numbers of SIM-012 from cells.csv (read-only; base R only).
# Usage: Rscript recompute.R <cells.csv> <timing.csv>
args <- commandArgs(trailingOnly = TRUE)
d <- read.csv(args[1], stringsAsFactors = FALSE)
tm <- read.csv(args[2], stringsAsFactors = FALSE)
f5 <- function(x) formatC(x, format = "f", digits = 5)
cat("rows:", nrow(d), " cells:", paste(d$cell, collapse = ","), "\n")
cat("mode:", unique(d$mode), " stage:", unique(d$stage), " programs:", unique(d$programs),
    " draws:", unique(d$draws), " alpha:", unique(d$alpha), " base_seed:", unique(d$base_seed), "\n")
cat("package:", unique(d$package_version), " fingerprint:", unique(d$package_fingerprint),
    " run_md5:", unique(d$run_md5), "\n")
cat("failed per cell:", paste(d$failed, collapse = ","), "; warned:", paste(d$warned_programs, collapse = ","),
    " (sum", sum(d$warned_programs), ")\n")
prim <- c("stab_pairs", "stab_reviews", "stab_relation")
singles <- c("stab12", "stab23", "rev1", "rev2", "rev3", "rel")
cat("smallest _n of primary and single rates:",
    min(unlist(d[, paste0(c(prim, singles), "_n")])), "\n\n")
thr <- .075; tol <- 1e-9
cls <- function(m, e) ifelse(m - thr > 3 * e + tol, "above", ifelse(thr - m > 3 * e + tol, "below", "near"))
cat("Step 1. Control (cell 1): band [.025, .075], attainable size 50/1001 =", f5(50/1001), "\n")
c1 <- d[d$cell == 1, ]
for (r in prim) {
  m <- c1[[r]]; e <- c1[[paste0(r, "_mcse")]]
  cat(sprintf("  %-14s %s (MC SE %s); inside band %s; (rate - .04995)/SE = %.2f; dist. to nearest edge in SEs = %.2f\n",
      r, f5(m), f5(e), m >= .025 & m <= .075, (m - 50/1001) / e, min(m - .025, .075 - m) / e))
}
cat("\nStep 2. Test cells: (rate - .075) / MC SE and class; '+' = differs from control by > 3 combined SEs\n")
for (i in which(d$cell != 1)) {
  out <- character(0); cl <- character(0)
  for (r in prim) {
    m <- d[[r]][i]; e <- d[[paste0(r, "_mcse")]][i]
    dc <- m - c1[[r]]; ec <- sqrt(e^2 + c1[[paste0(r, "_mcse")]]^2)
    k <- cls(m, e); cl <- c(cl, k)
    out <- c(out, sprintf("%s %s z=%+.2f %s%s", sub("stab_", "", r), f5(m), (m - thr) / e, k,
                          ifelse(abs(dc) > 3 * ec, "+", "")))
  }
  status <- if (any(cl == "above")) "EXCEEDS" else if (all(cl == "below")) "does not exceed" else "near (stage 2 / not settled)"
  cat(sprintf("  cell %2d %-19s mu %.2f w %.2f g %.2f | %s | %s\n", d$cell[i], d$label[i], d$mu[i],
              d$pub_weight[i], d$n_growth[i], paste(out, collapse = " | "), status))
}
cat("\nPoint-estimate reading (first design): primary stage-1 rates above .075 by estimate\n")
for (i in seq_len(nrow(d))) for (r in prim) if (d[[r]][i] > thr)
  cat(sprintf("  cell %2d %-19s %s %s\n", d$cell[i], d$label[i], r, f5(d[[r]][i])))
cat("  cells 3-10, all primary rates <= .075 by estimate:",
    all(unlist(d[d$cell %in% 3:10, prim]) <= thr), "\n")
cat("\nSingle tests above .075 by estimate\n")
for (i in seq_len(nrow(d))) for (r in singles[1:5]) if (d[[r]][i] > thr)
  cat(sprintf("  cell %2d %-19s %s %s (MC SE %s)\n", d$cell[i], d$label[i], r, f5(d[[r]][i]), f5(d[[paste0(r, "_mcse")]][i])))
cat("\nCell 6 detail\n")
c6 <- d[d$cell == 6, ]
for (ref in c(1, 5, 2)) {
  cr <- d[d$cell == ref, ]
  for (r in prim) {
    dd <- c6[[r]] - cr[[r]]; ee <- sqrt(c6[[paste0(r, "_mcse")]]^2 + cr[[paste0(r, "_mcse")]]^2)
    cat(sprintf("  cell 6 minus cell %d, %-14s %+.5f (%.5f) ratio %.1f\n", ref, r, dd, ee, dd / ee))
  }
}
cat(sprintf("  design fall of pooled published mean 2000->2030: %.4f\n", c6$true_pub_pooled_2000 - c6$true_pub_pooled_2030))
cat(sprintf("  rel_excess %.5f (MC SE %.5f), ratio %.1f\n", c6$rel_excess, c6$rel_excess_mcse, c6$rel_excess / c6$rel_excess_mcse))
cat(sprintf("  SE range 2000: U(%.3f, %.3f); 2030: U(%.3f, %.3f)\n", c6$true_se_low_2000, c6$true_se_high_2000,
            c6$true_se_low_2030, c6$true_se_high_2030))
cat("\nBranch D (cells 2, 11): largest of (rate + 3 SE)\n")
for (k in c(2, 11)) { x <- d[d$cell == k, ]
  cat(sprintf("  cell %d: %s\n", k, f5(max(sapply(prim, function(r) x[[r]] + 3 * x[[paste0(r, "_mcse")]]))))) }
cat("\nRates below .025 in test cells:", sum(unlist(d[d$cell != 1, prim]) < .025), "\n")
cat("\nTiming: sum of cell seconds", round(sum(tm$cell_seconds), 1), "s =", round(sum(tm$cell_seconds) / 3600, 3),
    "h; first start", min(tm$started), "; last finish", max(tm$finished), "\n")
cat("\nReported only (not deciding): excess gain by base-SE tercile (bx*), cells 1, 2, 5, 6, 13\n")
for (k in c(1, 2, 5, 6, 13)) { x <- d[d$cell == k, ]
  v <- sapply(c("bx12_low", "bx12_mid", "bx12_high", "bx23_low", "bx23_mid", "bx23_high"),
              function(r) sprintf("%s %.5f (%.5f)", r, x[[r]], x[[paste0(r, "_mcse")]]))
  cat(sprintf("  cell %2d %-19s %s\n", k, x$label, paste(v, collapse = "; "))) }
cat("\nReported only: log-score pair and relation rates, cell 6:", f5(d$stablog_pairs[d$cell == 6]),
    f5(d$stablog_relation[d$cell == 6]), "\n")
