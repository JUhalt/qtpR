# Applies the decision rule of protocol.md, section 5. Usage: Rscript verdict.R OUT
x <- utils::read.csv(file.path(commandArgs(TRUE)[1], "cells.csv"), stringsAsFactors = FALSE)
x$proc <- as.character(x$proc); x$proc[x$proc == "TRUE"] <- "TRUTH"
inside <- function(v, se) v - 2 * se >= .925 & v + 2 * se <= .975
x$pass <- inside(x$cov, x$cov_se) & inside(x$ref_cov, x$ref_cov_se)
stopifnot(!anyNA(x$pass), nrow(x) == 150L * 5L * 2L)
P <- c("REL", "POOL", "P10", "S10"); alt <- setdiff(P, "REL"); pr <- c("small lower", "equal", "small higher")
m <- x[x$layout == "mixed", ]; t <- x[x$layout == "tpb", ]
share <- function(class) tapply(m$pass[m$class == class], m[m$class == class, c("proc", "pair")], mean)[P, pr]
small <- share("small"); large <- share("large")
e <- m[m$class == "small", ]   # skill_err is the program's, repeated for the two classes
err <- tapply(e$skill_err, e[c("proc", "pair")], mean)[P, pr]
ese <- tapply(e$skill_err_se, e[c("proc", "pair")], function(s) sqrt(sum(s^2)) / length(s))[P, pr]
key <- paste(t$cell, t$class); tp <- sapply(P, function(p) t$pass[t$proc == p][match(unique(key), key[t$proc == p])])
q <- sapply(alt, function(p) c(
  classes = all(small[p, ] >= small["REL", ]) && all(large[p, ] >= large["REL", ]),
  skill = all(err[p, ] - err["REL", ] <= 2 * sqrt(ese[p, ]^2 + ese["REL", ]^2)),
  tpb = all(tp[, p] | !tp[, "REL"]),
  better = mean(small[p, ]) > mean(small["REL", ])))
cat("programs per cell:", readLines(file.path(commandArgs(TRUE)[1], "session.txt"), 1), "\n")
cat("Share of cells passed, small relations\n"); print(round(small, 3))
cat("Share of cells passed, large relations\n"); print(round(large, 3))
cat("Mean absolute skill error (CRPS)\n"); print(signif(err, 3)); cat("its Monte Carlo SE\n"); print(signif(ese, 2))
cat("TPB cells and classes passed (of 12)\n"); print(colSums(tp))
cat("Conditions met\n"); print(q)
ok <- alt[apply(q, 2, all)]
record <- if (any(!x$pass[x$proc == "TRUTH"])) "VOID" else if (length(ok))
  paste("C-ALT", ok[order(-rowMeans(small)[ok], rowMeans(err)[ok])][1]) else "C-LIMIT"
cat("RECORD:", record, "\n")
