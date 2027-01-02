# sim27-typed-correlations. From the repository: Rscript studies/sim27-typed-correlations/run.R OUT [programs per cell]
a <- commandArgs(TRUE); out <- a[1]; M <- if (length(a) > 1) as.integer(a[2]) else 2000L; dir.create(out, FALSE, TRUE)
for (d in c("sim24-selection-line", "sim25-rounded-results", "sim26-hidden-grids", "sim27-typed-correlations")) source(file.path("studies", d, "functions.R"))
logs <- function(lo, hi) sizes(round(exp(seq(log(lo), log(hi), length.out = 200))))
SE <- list("all n = 40" = sizes(40), "all n = 100" = sizes(100), "all n = 200" = sizes(200), "all n = 500" = sizes(500), "n 80 or 160" = sizes(c(80, 160)), "n 120, 180, 240, 300, 360" = sizes(c(120, 180, 240, 300, 360)),
  "half n = 200, half 60 to 600" = function(k) ifelse(runif(k) < .5, 1 / sqrt(197), logs(60, 600)(k)), "n 100, 110, ..., 300" = sizes(seq(100, 300, 10)), "n 197 to 203" = sizes(197:203), "n 180 to 220" = sizes(180:220), "n 30 to 300" = logs(30, 300), "n 60 to 600" = logs(60, 600),
  "SE .03 to .06" = uniform(.03, .06), "SE .05 to .15" = uniform(.05, .15), "SE .10 to .30" = uniform(.10, .30))
r.z <- "r typed, then Fisher z"; n.sets <- names(SE)[1:12]; some <- n.sets[c(2, 3, 6, 10, 11, 12)]; TYPED[["half of the correlations typed, then Fisher z"]] <- function(y, s) list(ifelse(runif(length(y)) < .5, atanh(round(tanh(y), 2)), y), s); cells <- NULL
put <- function(part, ..., w = 1, tau = .1, R = 6) cells <<- rbind(cells, cbind(part = part, expand.grid(..., tau = tau, R = R, w = w, stringsAsFactors = FALSE)))
put("A", typed = r.z, se = n.sets, mu = c(0, .15, .3), L = c(10, 20, 50)); put("A", typed = r.z, se = n.sets, mu = .15, L = 20, tau = c(0, .25)); put("A", typed = r.z, se = n.sets, mu = .15, L = 30, R = 1); put("A", typed = "r typed with three decimals, then Fisher z", se = some, mu = .15, L = c(20, 50))
put("B", typed = r.z, se = some, mu = c(.15, .3), L = 100); put("C", typed = names(TYPED)[length(TYPED)], se = some, mu = .15, L = c(20, 50)); put("C", typed = "r and SE typed, then Fisher z", se = names(SE)[13:15], mu = c(0, .15), L = c(10, 20, 50))
put("D", typed = r.z, se = some, mu = c(0, .15, .3), L = c(20, 40), w = .2)
set.seed(27); gate <- c(z = 0, power = 0)
for (ty in c("exact", "two decimals", "typed, then times .5513")) for (w in c(1, .2)) { P <- hidden_programs(200, 6, 20, .1, .1, uniform(.05, .15), ty, w); x <- grid_test(P$Y, P$S, P$g); y <- corr_test(P$Y, P$S, P$g); stopifnot(identical(x$can, y$can)); gate <- pmax(gate, c(max(abs(x$zs - y$zs)[x$can]), max(abs(x$power - y$power)))) }
t0 <- Sys.time(); hit <- qnorm(.95)
res <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) { c <- cells[i, ]; set.seed(270000 + i); m <- if (c$part %in% c("B", "D")) M %/% 2L else M
  P <- hidden_programs(m, c$R, c$L, c$mu, c$tau, SE[[c$se]], c$typed, c$w); o <- corr_test(P$Y, P$S, P$g, power = c$part == "D"); f <- o$zs > hit; k <- o$repeated <= .10
  if (i %% 20 == 0) cat(i, "of", nrow(cells), format(Sys.time() - t0), "\n")
  data.frame(c, programs = m, in.window = mean(o$n), can = mean(o$can), skipped = mean(!k), finding = mean(f & k), stated = if (c$part == "D") mean(o$power[k]) else NA) }))
write.csv(res, file.path(out, "cells.csv"), row.names = FALSE)
v <- sprintf("sim27-typed-correlations: %d cells, %d programs per cell (parts B and D %d), %s", nrow(res), M, M %/% 2L, format(Sys.time() - t0)); say <- function(...) v <<- c(v, sprintf(...))
se.too <- res$typed == "r and SE typed, then Fisher z"; A <- res[res$part != "D" & !se.too, ]; C <- res[se.too, ]; D <- res[res$part == "D", ]; d <- D$stated - D$finding
say("Rule 1, gate: largest difference from sim26 in z %.1e, in the stated chance %.1e: %s", gate[1], gate[2], if (max(gate) <= .02) "passed" else "FAILED, the run does not count")
say("Rule 2, typed correlations: false findings %.3f to %.3f in %d cells, skipped up to %.3f; limit .075: %s", min(A$finding), max(A$finding), nrow(A), max(A$skipped), if (max(A$finding) <= .075) "the change is used" else "the change is not used")
say("Rule 3, r and SE typed: %.3f to %.3f in %d cells, skipped up to %.3f; limit .075: %s", min(C$finding), max(C$finding), nrow(C), max(C$skipped), if (max(C$finding) <= .075) "passed" else "the limit for the repeated share counts them")
say("Rule 4, stated chance minus share found: %.3f to %.3f in %d cells; allowed -.15 to .05: %s", min(d), max(d), nrow(D), if (any(d > .05)) "no number for such values" else if (any(d < -.15)) "the message says 'at least'" else "the message may give it")
writeLines(v, file.path(out, "verdict.txt")); cat(v, sep = "\n")
