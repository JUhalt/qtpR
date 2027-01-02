# sim24-selection-line: the simulation and the rules of protocol.md.
#   Rscript --vanilla run.R --out=DIR [--cores=7]                 all cells, then the verdict
#   Rscript --vanilla run.R --out=DIR --scale=.02 --seed=1        a trial with few programs and another seed; no verdict counts
#   Rscript --vanilla run.R --out=DIR --verdict                   only the verdict, from DIR/cells.csv
arg <- function(n, d) { a <- grep(paste0("^--", n, "="), commandArgs(TRUE), value = TRUE); if (length(a)) sub("^[^=]*=", "", a) else d }
me <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)); here <- dirname(normalizePath(me, winslash = "/")); repo <- dirname(dirname(here))
out <- arg("out", NULL); stopifnot(!is.null(out)); dir.create(out, showWarnings = FALSE, recursive = TRUE); scale <- as.numeric(arg("scale", 1)); seed <- as.integer(arg("seed", 2024010)); CUT <- qnorm(.95)
source(file.path(here, "functions.R"))

grid <- function(part, form, lay, tau, mean, w, M) { L <- do.call(rbind, strsplit(lay, "x")); g <- expand.grid(form = form, l = seq_along(lay), tau = tau, mean = mean, w = w, stringsAsFactors = FALSE)
  data.frame(part, form = g$form, R = as.integer(L[g$l, 1]), K = as.integer(L[g$l, 2]), tau = g$tau, mean = g$mean, w = g$w, M = if (length(M) > 1) M[g$l] else M, stringsAsFactors = FALSE) }
ALL <- c(0, .1, .2, .3, .4, .5); HARM <- c("skewed right", "skewed left", "two groups, low", "two groups, high", "heavy tails", "small studies 0.3")
cells <- rbind(
  grid("A", "normal", c("6x10", "6x20", "6x50", "1x40", "20x5"), c(0, .1, .25), c(0, .2, .5), 1, 10000),
  grid("B", HARM, c("6x20", "6x50"), c(.1, .25), ALL, 1, c(10000, 20000)),
  grid("C", c("small studies 0.6", "planned sizes", "rounded", "3 rows per source", "same sources", "d with its own SE", "Fisher z of r"), c("6x20", "6x50"), c(.1, .25), c(0, .2, .3, .5), 1, 10000),
  grid("D", "normal", c("6x10", "6x20", "6x40"), c(.1, .25), c(0, .1, .2, .3), c(.5, .2), 2000),
  grid("E", c("skewed right", "skewed left", "both directions", "SE with errors"), "6x20", c(.1, .25), c(0, .1, .2, .3), .2, 2000),
  grid("E", "whole study", "6x20", c(.1, .25), c(0, .1, .2, .3), .03, 2000),
  grid("E", c("two steps", "stopping"), "6x20", c(.1, .25), c(0, .1, .2, .3), 1, 2000))
sheets <- expand.grid(form = c("normal", "skewed right", "skewed left"), sheet = c("itt-samples.csv", "tpb-ib-samples.csv"), w = c(1, .2), stringsAsFactors = FALSE)
sheets <- sheets[sheets$w == 1 | sheets$form == "normal", ]
cells$sheet <- ""; cells <- rbind(cells, data.frame(part = "F", form = sheets$form, R = NA, K = NA, tau = NA, mean = NA, w = sheets$w, M = 2000, sheet = sheets$sheet)); cells$cell <- seq_len(nrow(cells))

one <- function(i) { c <- cells[i, ]; RNGkind("L'Ecuyer-CMRG"); set.seed(seed + i); M <- max(20, round(c$M * scale)); left <- M; r <- NULL; t0 <- proc.time()[3]
  while (left > 0) { m <- min(left, if (c$part == "F") 250 else 1000); left <- left - m
    d <- if (c$part == "F") sheet_programs(read_sheet(repo, c$sheet), c$form, m, c$w) else programs(c$form, m, c$R, c$K, c$tau * 0 + c$mean, c$tau, c$w)
    r <- rbind(r, line_test(d$Y, d$S, d$g, d$src)) }
  stopifnot(nrow(r) == M, !anyNA(r)); p <- mean(r$z1 > CUT)
  data.frame(c, programs = M, finding = p, mcse = sqrt(p * (1 - p) / M), finding_by_source = mean(r$z2 > CUT), testable = mean(r$can), in_window = mean(r$n), stated_power.2 = mean(r$power.2), stated_power.5 = mean(r$power.5), seconds = round(proc.time()[3] - t0, 1)) }

if (!"--verdict" %in% commandArgs(TRUE)) { t0 <- Sys.time(); cl <- parallel::makePSOCKcluster(as.integer(arg("cores", 7))); parallel::clusterExport(cl, c("cells", "seed", "scale", "CUT", "repo")); inv <- parallel::clusterCall(cl, function(f) { source(f); NULL }, file.path(here, "functions.R")); environment(one) <- globalenv()
  o <- order(-cells$M * ifelse(is.na(cells$K), 200, cells$R * cells$K)); res <- do.call(rbind, parallel::clusterApplyLB(cl, o, one)); parallel::stopCluster(cl); res <- res[order(res$cell), ]
  utils::write.csv(res, file.path(out, "cells.csv"), row.names = FALSE); cat("cells", nrow(res), "| minutes", round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1), "| seed", seed, "| scale", scale, "|", R.version.string, "| md5 functions.R", unname(tools::md5sum(file.path(here, "functions.R"))), "\n", file = file.path(out, "manifest.txt")) }

x <- utils::read.csv(file.path(out, "cells.csv"), stringsAsFactors = FALSE); stopifnot(nrow(x) == nrow(cells), x$form == cells$form); up <- x$finding + 2 * x$mcse; ups <- x$finding_by_source + 2 * sqrt(x$finding_by_source * (1 - x$finding_by_source) / x$programs)
if (scale != 1 || any(x$programs != x$M)) cat("TRIAL: too few programs. Nothing below is a result.\n"); f3 <- function(v) sprintf("%.3f", v)
name <- function(i) sprintf("%s, %dx%d, tau %.2f, mean %.1f", x$form[i], x$R[i], x$K[i], x$tau[i], x$mean[i]); show <- function(i) cat("   ", name(i), ":", f3(x$finding[i]), "\n")
ab <- which(x$part %in% c("A", "B")); bad <- ab[up[ab] > .075]; r1 <- !length(bad)
cat("\nRULE 1, false findings (", length(ab), "cells ): largest", f3(max(x$finding[ab])), "in", name(ab[which.max(x$finding[ab])]), "|", if (r1) "MET" else "NOT MET", "\n"); for (i in bad) show(i)
dep <- which(x$form %in% c("3 rows per source", "same sources")); v1 <- all(up[dep] <= .075); v2 <- all(ups[dep] <= .075)
cat("RULE 2, several estimates per source: largest", f3(max(x$finding[dep])), "| with the variance by source", f3(max(x$finding_by_source[dep])), "|", if (v1) "INDEPENDENT ROWS ARE GOOD ENOUGH" else if (v2) "USE THE VARIANCE BY SOURCE" else "ONE ESTIMATE PER SOURCE", "\n")
st <- which(x$part == "C" & !seq_len(nrow(x)) %in% dep); cat("RULE 3, other forms that the help must name if above .075:\n"); for (k in unique(x$form[st])) { i <- st[x$form[st] == k]; j <- i[which.max(x$finding[i])]; cat("   ", k, ": largest", f3(x$finding[j]), "(", name(j), ")", if (any(up[i] > .075)) "NAME IT" else "fine", "\n") }
d <- which(x$part == "D" & x$w == .2 & x$K %in% c(20, 40)); found <- if (v1) x$finding else x$finding_by_source; r4 <- sum(found[d] >= .80) >= length(d) / 2
cat("RULE 4, selection with weight .2 found in at least .80 of programs: in", sum(found[d] >= .80), "of", length(d), "cells |", if (r4) "MET" else "NOT MET", "\n")
gap <- x$stated_power.2[d] - found[d]; r5 <- all(abs(gap) <= .10); cat("RULE 5, stated power minus the share found:", f3(min(gap)), "to", f3(max(gap)), "|", if (r5) "PRINT THE POWER" else "DO NOT PRINT IT", "\n")
cat("VERDICT:", if (r1 && r4) "PROPOSE THE CHECK, AS A NOTE" else "NO CHECK", "\n")
cat("\nShare found (w = .2 | w = .5), rows: programs x studies and tau, columns: mean 0, .1, .2, .3\n"); for (k in c(10, 20, 40)) for (t in c(.1, .25)) { a <- function(w) { i <- which(x$part == "D" & x$K == k & x$tau == t & x$w == w); paste(f3(found[i[order(x$mean[i])]]), collapse = " ") }; cat(sprintf("   6x%d tau %.2f : ", k, t), a(.2), " | ", a(.5), "\n") }
cat("\nOther forms of selection, 6x20: smallest and largest share found over tau and mean\n"); for (k in unique(x$form[x$part == "E"])) { i <- which(x$part == "E" & x$form == k); cat(sprintf("   %-16s w %.2f : ", k, x$w[i[1]]), f3(range(found[i])), "\n") }
cat("\nLayouts of the bundled sheets: finding, share of programs that can be tested, results in the window, stated power\n"); for (i in which(x$part == "F")) cat(sprintf("   %-19s %-13s w %.1f : ", x$sheet[i], x$form[i], x$w[i]), f3(x$finding[i]), f3(x$testable[i]), sprintf("%.1f", x$in_window[i]), f3(x$stated_power.2[i]), "\n")
