# sim27-typed-correlations. From the repository: Rscript studies/sim27-typed-correlations/run.R OUT [programs per cell]
a <- commandArgs(TRUE); out <- a[1]; M <- if (length(a) > 1) as.integer(a[2]) else 2000L; dir.create(out, FALSE, TRUE)
for (d in c("sim24-selection-line", "sim25-rounded-results", "sim26-hidden-grids", "sim27-typed-correlations")) source(file.path("studies", d, "functions.R"))
logs <- function(lo, hi) sizes(round(exp(seq(log(lo), log(hi), length.out = 200))))
SE <- list("all n = 200" = sizes(200), "n 180 to 220" = sizes(180:220), "n 60 to 600" = logs(60, 600), "all n = 40" = sizes(40), "all n = 100" = sizes(100), "all n = 500" = sizes(500), "n 80 or 160" = sizes(c(80, 160)), "n 120, 180, 240, 300, 360" = sizes(c(120, 180, 240, 300, 360)),
  "half n = 200, half 60 to 600" = function(k) ifelse(runif(k) < .5, 1 / sqrt(197), logs(60, 600)(k)), "n 100, 110, ..., 300" = sizes(seq(100, 300, 10)), "n 197 to 203" = sizes(197:203), "n 30 to 300" = logs(30, 300), "SE .03 to .06" = uniform(.03, .06), "SE .05 to .15" = uniform(.05, .15), "SE .10 to .30" = uniform(.10, .30))
n.sets <- names(SE)[1:12]; three <- n.sets[1:3]; se.sets <- names(SE)[13:15]; z4 <- "r typed, Fisher z with 4 decimals"; cells <- NULL
put <- function(part, ..., w = 1, tau = .1, R = 6) cells <<- rbind(cells, cbind(part = part, expand.grid(..., tau = tau, R = R, w = w, stringsAsFactors = FALSE)))
put("A", typed = z4, se = n.sets, mu = .15, L = c(10, 20, 50)); put("A", typed = z4, se = three, mu = c(0, .3), L = c(20, 50)); put("A", typed = z4, se = three, mu = .15, L = 20, tau = c(0, .25)); put("A", typed = z4, se = three, mu = .15, L = 30, R = 1); put("A", typed = z4, se = three, mu = .15, L = 100)
put("A", typed = c("r typed, Fisher z with 3 decimals", "r typed, Fisher z with 6 decimals", "r typed, then Fisher z", "r typed with three decimals, then Fisher z", "half of the correlations typed, then Fisher z"), se = three, mu = .15, L = c(20, 50))
put("B", typed = c("exact", "two decimals", "1 to 4 decimals mixed", "only 3 decimals", "only 4 decimals"), se = se.sets, mu = .15, L = c(10, 20, 50))
put("C", typed = c("typed, then times .5513", "typed, times .5513 with 3 decimals", "typed, times .5513 with 4 decimals", "r and SE typed, then Fisher z"), se = se.sets, mu = .15, L = c(10, 20, 50))
put("D", typed = c(z4, "r typed, Fisher z with 3 decimals"), se = three, mu = c(0, .15, .3), L = c(20, 40), w = .2)
set.seed(27); gate <- c(z = 0, power = 0, lucky = 0, records = 0)
for (ty in c("exact", "two decimals")) for (w in c(1, .2)) { P <- hidden_programs(200, 6, 20, .1, .1, uniform(.05, .15), ty, w); x <- grid_test(P$Y, P$S, P$g); y <- corr_test(P$Y, P$S, P$g); g <- P$g[as.vector(row(P$Y))]; no <- !seq_len(max(g)) %in% g[decimals_of_r(as.vector(P$Y), as.vector(P$S), g) < 99]
  stopifnot(identical(x$can[no], y$can[no])); gate <- c(pmax(gate[1:2], c(max(abs(x$zs - y$zs)[x$can & no]), max(abs(x$power - y$power)[no]))), gate[3] + sum(!no), gate[4] + length(no)) }
t0 <- Sys.time(); hit <- qnorm(.95)
res <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) { c <- cells[i, ]; set.seed(275000 + i); m <- if (c$part == "D") M %/% 2L else M
  P <- hidden_programs(m, c$R, c$L, c$mu, c$tau, SE[[c$se]], c$typed, c$w); o <- corr_test(P$Y, P$S, P$g, power = c$part == "D"); f <- o$zs > hit; k <- !o$hidden
  if (i %% 10 == 0) cat(i, "of", nrow(cells), format(Sys.time() - t0), "\n")
  data.frame(c, programs = m, in.window = mean(o$n), can = mean(o$can), repeated = mean(o$repeated), explained = mean(o$explained), skipped = mean(!k), without.skip = mean(f), finding = mean(f & k), if.tested = mean(f[k]), stated = if (c$part == "D") mean(o$power[k]) else NA) }))
write.csv(res, file.path(out, "cells.csv"), row.names = FALSE)
v <- sprintf("sim27-typed-correlations: %d cells, %d programs per cell (part D %d), %s", nrow(res), M, M %/% 2L, format(Sys.time() - t0)); say <- function(...) v <<- c(v, sprintf(...)); of <- function(p) res[res$part %in% p, ]; D <- of("D"); d <- D$stated - D$if.tested
say("Rule 1, gate: largest difference from sim26 in z %.1e, in the stated chance %.1e (%d of %d records left out, because a value fits a correlation by luck): %s", gate[1], gate[2], as.integer(gate[3]), as.integer(gate[4]), if (max(gate[1:2]) <= 1e-6) "passed" else "FAILED, the run does not count")
for (p in c("A", "B", "C")) say("Rule 2, part %s: false findings %.3f to %.3f in %d cells (without skipping up to %.3f); limit .075: %s", p, min(of(p)$finding), max(of(p)$finding), nrow(of(p)), max(of(p)$without.skip), if (max(of(p)$finding) <= .075) "passed" else if (p == "A") "change A is not used" else "the help names the cells")
say("Rule 3, skipped without need: up to %.3f in %d cells; limit .05: %s", max(of(c("A", "B"))$skipped), nrow(of(c("A", "B"))), if (max(of(c("A", "B"))$skipped) <= .05) "passed" else "the help names the cells")
say("Rule 4, stated chance minus share found: %.3f to %.3f in %d cells; allowed -.15 to .05: %s", min(d), max(d), nrow(D), if (any(d > .05)) "no number for such values" else if (any(d < -.15)) "the message says 'at least'" else "the message may give it")
say("Skipped with hidden steps: %.3f to %.3f in %d cells", min(of("C")$skipped), max(of("C")$skipped), nrow(of("C")))
writeLines(v, file.path(out, "verdict.txt")); cat(v, sep = "\n")
