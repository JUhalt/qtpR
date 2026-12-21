# sim5-fitted-tau: applies section 6 of protocol.md. Usage: Rscript verdict.R OUT
out <- commandArgs(TRUE)[1]
x <- utils::read.csv(file.path(out, "cells.csv"), stringsAsFactors = FALSE)
x <- x[x$class == "all", ]
x$proc[x$proc %in% c("TRUE", TRUE)] <- "TRUE"
inside <- function(v, se) !is.na(v) & v - 2 * se >= .925 & v + 2 * se <= .975
x$pass <- inside(x$cov, x$cov_se) & inside(x$ref_cov, x$ref_cov_se)
dec <- x[x$shift == 0, ]
if (!all(dec$pass[dec$proc == "TRUE"])) { cat("VOID: the true tau fails in", sum(!dec$pass[dec$proc == "TRUE"]), "deciding cells\n"); quit(status = 2) }
ks <- c(2, 3, 5, 10, 20)
procs <- c("REL", "PREQ", "POOL", "P5", "P10", "M5")
ev <- dec[dec$layout == "even", ]
share <- sapply(ks, function(k) sapply(procs, function(p) mean(ev$pass[ev$k == k & ev$proc == p])))
colnames(share) <- paste0("k", ks)
kstar <- apply(share == 1, 1, function(ok) { s <- rev(cumprod(rev(ok))); if (any(s == 1)) ks[which(s == 1)[1]] else Inf })
err <- sapply(procs, function(p) { e <- x[x$layout == "even" & x$proc == p, ]; c(mean(e$skill_err), sqrt(sum(e$skill_err_se^2)) / nrow(e)) })
tp <- dec[dec$layout == "tpb", ]
tpass <- sapply(procs, function(p) { t <- tp[tp$proc == p, ]; t$pass[order(t$cell)] })
cat("Share of deciding cells passed, by rows per relation\n"); print(round(share, 3))
cat("\nSmallest size k* (Inf = none)\n"); print(kstar)
cat("\nMean absolute skill error (CRPS) and its Monte Carlo SE\n"); print(signif(err, 3))
cat("\nTPB cells passed (of 7)\n"); print(colSums(tpass))
alts <- setdiff(procs, "REL")
ok <- alts[vapply(alts, function(p) kstar[p] < kstar["REL"] && !any(tpass[, "REL"] & !tpass[, p]) &&
                    err[1, p] - err[1, "REL"] <= 2 * sqrt(err[2, p]^2 + err[2, "REL"]^2), TRUE)]
rec <- if (kstar["REL"] == 2) "W" else if (length(ok)) paste0("C-ALT ", ok[order(kstar[ok], err[1, ok])][1]) else
  paste0("C-LIMIT, k* of the default = ", kstar["REL"])
cat("\nRECORD:", rec, "\n")
