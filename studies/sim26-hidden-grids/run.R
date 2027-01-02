# sim26-hidden-grids. From the repository: Rscript studies/sim26-hidden-grids/run.R OUT [programs per cell]
a <- commandArgs(TRUE); out <- a[1]; M <- if (length(a) > 1) as.integer(a[2]) else 2000L; dir.create(out, FALSE, TRUE)
for (d in c("sim24-selection-line", "sim25-rounded-results", "sim26-hidden-grids")) source(file.path("studies", d, "functions.R"))
logs <- function(lo, hi) sizes(round(exp(seq(log(lo), log(hi), length.out = 200))))
SE <- list("all n = 60" = sizes(60), "all n = 150" = sizes(150), "all n = 300" = sizes(300), "all n = 600" = sizes(600), "n 80 or 160" = sizes(c(80, 160)), "n 120, 180, 240, 300, 360" = sizes(c(120, 180, 240, 300, 360)),
  "half n = 200, half 60 to 600" = function(k) ifelse(runif(k) < .5, 1 / sqrt(197), logs(60, 600)(k)), "n 100, 110, ..., 300" = sizes(seq(100, 300, 10)), "n 197 to 203" = sizes(197:203), "n 180 to 220" = sizes(180:220), "n 120 to 280" = sizes(120:280), "n 30 to 300" = logs(30, 300),
  "SE .03 to .06" = uniform(.03, .06), "SE .03 to .10" = uniform(.03, .10), "SE .05 to .15" = uniform(.05, .15), "SE .10 to .30" = uniform(.10, .30), "n 60 to 600" = logs(60, 600), "n 100 to 300" = sizes(100:300))
n.sets <- names(SE)[1:12]; se.sets <- names(SE)[13:16]; r.z <- "r typed, then Fisher z"; con <- c("r and SE typed, then Fisher z", "typed, then times .5513"); dec <- c("estimate 2, SE 3 decimals", "1 to 4 decimals mixed"); cells <- NULL
put <- function(part, ..., w = 1, tau = .1, R = 6) cells <<- rbind(cells, cbind(part = part, expand.grid(..., tau = tau, R = R, w = w, stringsAsFactors = FALSE)))
put("A", typed = dec, se = se.sets[c(1, 3)], mu = c(0, .15, .3), L = c(20, 50))
put("B", typed = r.z, se = n.sets, mu = c(.15, .3), L = c(10, 20, 50)); put("B", typed = r.z, se = n.sets, mu = .15, L = 20, tau = c(0, .25)); put("B", typed = r.z, se = n.sets, mu = 0, L = 50); put("B", typed = r.z, se = n.sets, mu = .15, L = 30, R = 1)
put("B", typed = con, se = se.sets, mu = .15, L = c(10, 20, 50)); put("B", typed = con, se = se.sets, mu = .15, L = 20, tau = c(0, .25)); put("B", typed = con, se = se.sets, mu = .15, L = 30, R = 1)
put("C", typed = r.z, se = c("n 30 to 300", "n 60 to 600", "n 100 to 300", "n 120 to 280"), mu = c(.15, .3), L = 100)
put("D", typed = dec, se = se.sets[c(1, 3)], mu = c(0, .15, .3), L = 20, w = .2); put("D", typed = r.z, se = c("n 30 to 300", "n 60 to 600", "n 100 to 300", "n 120 to 280", "n 180 to 220"), mu = c(0, .15, .3), L = c(20, 40), w = .2)
# Gates
set.seed(26); g1 <- g2 <- 0; gap <- function(a, b) { stopifnot(identical(a$can, b$can)); max(0, abs(a$zs - b$zs)[a$can]) }
for (w in c(1, .5)) for (mu in c(0, .15)) { P <- hidden_programs(300, 6, 20, mu, .1, uniform(.03, .15), "exact", w); g1 <- max(g1, gap(typed_test(P$Y, P$S, P$g, power = FALSE), grid_test(P$Y, P$S, P$g, power = FALSE)))
  Y <- round(P$Y, 2); S <- round(P$S, 2); z <- grid_test(Y, S, P$g, power = FALSE); g1 <- max(g1, gap(typed_test(Y, S, P$g, power = FALSE), z))
  for (f in list(FLOAT, function(x) round(x / 100, 4), function(x) x * 1000, function(x) round(100 * x))) g2 <- max(g2, gap(z, grid_test(f(Y), f(S), P$g, power = FALSE))) }
t0 <- Sys.time(); hit <- qnorm(.95)
res <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) { c <- cells[i, ]; set.seed(260000 + i); m <- if (c$part %in% c("C", "D")) M %/% 2L else M
  P <- hidden_programs(m, c$R, c$L, c$mu, c$tau, SE[[c$se]], c$typed, c$w); o <- grid_test(P$Y, P$S, P$g, power = c$part == "D"); f <- o$zs > hit; k <- o$repeated <= .10
  if (i %% 20 == 0) cat(i, "of", nrow(cells), format(Sys.time() - t0), "\n")
  data.frame(c, programs = m, in.window = mean(o$n), repeated = mean(o$repeated), skipped = mean(!k), without.limit = mean(f), finding = mean(f & k), finding.05 = mean(f & o$repeated <= .05), if.tested = mean(f[k]), stated = if (c$part == "D") mean(o$power[k]) else NA) }))
write.csv(res, file.path(out, "cells.csv"), row.names = FALSE)
v <- sprintf("sim26-hidden-grids: %d cells, %d programs per cell (parts C and D %d), %s", nrow(res), M, M %/% 2L, format(Sys.time() - t0)); say <- function(...) v <<- c(v, sprintf(...))
A <- res[res$part == "A", ]; B <- res[res$part %in% c("B", "C"), ]; D <- res[res$part == "D", ]; d <- D$stated - D$if.tested
say("Rule 1, gate: largest difference from the z of sim25 %.1e: %s", g1, if (g1 <= .02) "passed" else "FAILED, the run does not count")
say("Rule 2, gate: largest difference between the forms of one value %.1e: %s", g2, if (g2 <= .001) "passed" else "FAILED, the run does not count")
say("Rule 3, decimals that differ: %.3f to %.3f in %d cells; limit .075: %s", min(A$finding), max(A$finding), nrow(A), if (max(A$finding) <= .075) "passed" else "the help names the cells")
say("Rule 4, hidden rounding: %.3f to %.3f in %d cells with the limit of .10 (without a limit up to %.3f, with .05 up to %.3f): %s", min(B$finding), max(B$finding), nrow(B), max(B$without.limit), max(B$finding.05), if (max(B$finding) <= .075) "the limit is .10" else if (max(B$finding.05) <= .075) "the limit is .05" else "the help names the cells")
say("Rule 5, stated chance minus share found: %.3f to %.3f in %d cells; allowed -.15 to .05: %s", min(d, na.rm = TRUE), max(d, na.rm = TRUE), nrow(D), if (all(d <= .05 & d >= -.15, na.rm = TRUE)) "the message may give it" else "no number for the cells that fail")
say("Skipped: %s", paste(sprintf("%s %.2f", names(s <- tapply(B$skipped, paste0(ifelse(B$part == "C", "C: ", ""), ifelse(B$typed == r.z, "", paste0(B$typed, ", ")), B$se), mean)), s), collapse = "; "))
writeLines(v, file.path(out, "verdict.txt")); cat(v, sep = "\n")
