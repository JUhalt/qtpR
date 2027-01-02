# sim25-rounded-results. From the repository: Rscript studies/sim25-rounded-results/run.R OUT [programs per cell]
a <- commandArgs(TRUE); out <- a[1]; M <- if (length(a) > 1) as.integer(a[2]) else 4000L; dir.create(out, FALSE, TRUE)
source("studies/sim24-selection-line/functions.R"); source("studies/sim25-rounded-results/functions.R")
grid <- function(part, ...) cbind(part = part, expand.grid(..., stringsAsFactors = FALSE))
fill <- function(d) { z <- list(part = "", typed = "both", dec = 2, shape = "normal", lo = .05, hi = .15, log = FALSE, R = 6, L = 20, n = 1, rho = 0, mu = .1, tau = .1, w = 1, first = FALSE)
  for (v in names(z)) if (is.null(d[[v]])) d[[v]] <- z[[v]]; d[names(z)] }
span <- function(d, lo, hi, log = FALSE) { d$lo <- lo; d$hi <- hi; d$log <- log; fill(d) }
SE <- list(c(.03, .06), c(.03, .10), c(.05, .15), c(.10, .30), c(.02, .40)); cells <- NULL; put <- function(d) cells <<- rbind(cells, d)
for (e in SE) put(span(grid("A", mu = c(0, .1, .3), tau = c(0, .1, .25), L = c(20, 50)), e[1], e[2], e[2] == .40))
for (e in SE[c(1, 3)]) { put(span(grid("A", typed = c("estimate", "SE", "half of the rows"), mu = c(.1, .3), L = c(20, 50)), e[1], e[2]))
  put(span(grid("A", shape = c("skewed right", "skewed left", "two groups, low", "two groups, high"), tau = c(.1, .25), L = 50), e[1], e[2]))
  put(span(grid("A", dec = 1, mu = c(1, 3), tau = 1, L = c(20, 50)), 10 * e[1], 10 * e[2])); put(span(grid("A", dec = 3, mu = c(.01, .03), tau = .01, L = c(20, 50)), e[1] / 10, e[2] / 10)) }
b <- fill(grid("B", typed = c("none", "both"), n = c(2, 3, 5, 10), rho = c(.8, .95), rows = c(20, 50))); b$L <- ceiling(rep(c(20, 50), each = nrow(b) / 2) / b$n); b$mu <- .2; put(b)
put(fill(grid("C", typed = "none", first = TRUE, R = 6, L = c(6, 10, 20)))); put(fill(grid("C", typed = "none", first = TRUE, R = 20, L = c(5, 10))))
for (e in SE[1:3]) { put(span(grid("D", typed = c("none", "both"), w = .2, mu = c(0, .15, .3), tau = c(.1, .25), L = c(20, 40)), e[1], e[2])); put(span(grid("D", typed = c("estimate", "SE"), w = .2, mu = c(0, .15, .3), L = 20), e[1], e[2])) }
put(fill(grid("E", typed = c("none", "both"), w = .2, n = 3, rho = .8, L = c(7, 14))))
# Gate: the same test as in sim24 on exact values with one row per source
set.seed(25); gate <- 0
for (k in 1:6) { P <- typed_programs(300, 6, c(10, 20, 40)[(k - 1) %% 3 + 1], c(0, .2)[k %% 2 + 1], c(0, .1, .25)[(k - 1) %% 3 + 1], .03, .2, "none"); x <- line_test(P$Y, P$S, P$g); y <- typed_test(P$Y, P$S, P$g, P$src)
  stopifnot(identical(x$can, y$can), max(abs(y$z - y$zs)[y$can]) == 0); gate <- max(gate, abs(x$z1 - y$z)[y$can], abs(x$power.2 - y$power)) }
t0 <- Sys.time(); cut <- qnorm(.95)
res <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) { c <- cells[i, ]; set.seed(250000 + i); sel <- c$part %in% c("D", "E"); m <- if (sel) M %/% 2L else M
  P <- typed_programs(m, c$R, c$L, c$mu, c$tau, c$lo, c$hi, c$typed, c$dec, c$n, c$rho, c$w, c$shape, c$log, c$first); y <- typed_test(P$Y, P$S, P$g, P$src, power = sel)
  old <- if (c$part %in% c("A", "B")) mean(line_test(P$Y, P$S, P$g)$z1 > cut) else NA
  if (i %% 20 == 0) cat(i, "of", nrow(cells), format(Sys.time() - t0), "\n")
  data.frame(c, programs = m, can = mean(y$can), rows.independent = mean(y$z > cut), finding = mean(y$zs > cut), sim24.test = old, stated = if (sel) mean(y$power) else NA) }))
write.csv(res, file.path(out, "cells.csv"), row.names = FALSE)
v <- c(sprintf("sim25-rounded-results: %d cells, %d programs per cell (parts D and E %d), %s", nrow(res), M, M %/% 2L, format(Sys.time() - t0)))
A <- res[res$part == "A", ]; B <- res[res$part == "B", ]; D <- res[res$part == "D", ]; gap <- D$stated - D$finding
say <- function(...) v <<- c(v, sprintf(...))
say("Rule 1, gate: largest difference from the test of sim24 on exact values %.1e: %s", gate, if (gate < 1e-8) "passed" else "FAILED, the run does not count")
say("Rule 2, rounding: findings without selection %.3f to %.3f in %d cells (sim24 test: %.3f to %.3f); limit .075: %s", min(A$finding), max(A$finding), nrow(A), min(A$sim24.test), max(A$sim24.test), if (max(A$finding) <= .075) "typed values stay in the check" else "the check is skipped for typed values")
say("Rule 3, rows of one source: %.3f to %.3f in %d cells (rows independent: up to %.3f); limit .075: %s", min(B$finding), max(B$finding), nrow(B), max(B$rows.independent), if (max(B$finding) <= .075) "the check uses the variance by source" else "the help names the cells")
typed <- D$typed != "none"; ok <- gap <= .05 & gap >= -.15
say("Rule 4, stated chance minus share found: exact values %.3f to %.3f, typed values %.3f to %.3f; allowed -.15 to .05: %s", min(gap[!typed]), max(gap[!typed]), min(gap[typed]), max(gap[typed]), if (all(ok)) "the message may give it" else if (all(ok[!typed])) "not for typed values" else "FAILED also for exact values")
say("Part C, first study had to be significant: %s", paste(sprintf("%d x %d %.3f", res$R, res$L, res$finding)[res$part == "C"], collapse = ", "))
say("Part E, selection by one of 3 rows: found %s, stated %s", paste(sprintf("%.3f", res$finding[res$part == "E"]), collapse = ", "), paste(sprintf("%.3f", res$stated[res$part == "E"]), collapse = ", "))
writeLines(v, file.path(out, "verdict.txt")); cat(v, sep = "\n")
