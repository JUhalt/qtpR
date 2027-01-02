# Done after the run: sheets without selection that an independent review named (part 1), and the older figures of the help with the final form (part 2).
# It changes no rule. From the repository: Rscript studies/sim27-converted-results/report/extra-limits.R [1 or 2, for one part only]
for (d in c("sim24-selection-line", "sim25-rounded-results", "sim26-hidden-grids", "sim27-converted-results")) source(file.path("studies", d, "functions.R"))
hit <- qnorm(.95); t0 <- Sys.time(); M <- 1000; part <- commandArgs(TRUE); if (!length(part)) part <- c("1", "2")   # part 1 has 2,000 programs per setting
# "p < .05" entered with another p, here the middle of the range. Correlations
middle <- function(share, p) { force(share); force(p); function(y, s) { k <- y > LINE * s & runif(length(y)) < share; N <- 1 / s^2 + 3; t <- qt(1 - p / 2, N - 2); list(ifelse(k, atanh(t / sqrt(t^2 + N - 2)), y), s) } }
for (w in c(5, 10)) TYPED[[sprintf("%d%% of p < .05 entered as p = .025, r exact", w)]] <- middle(w / 100, .025)
for (w in c(0, 10, 20)) TYPED[[sprintf("%d%% of p < .05 entered as p = .05, d exact", w)]] <- limits(w / 100, FALSE, "d")
persons <- function(lo, hi) function(k) 2 / sqrt(2 * round(runif(k, lo / 2, hi / 2)))
TYPED[["r typed, Fisher z and SE with 2 decimals"]] <- function(y, s) list(round(atanh(round(tanh(y), 2)), 2), pmax(round(s, 2), .01))
TYPED[["d from means and SDs with 1 decimal"]] <- function(y, s) { k <- length(y); n <- round(2 / s^2); sd <- runif(k, .7, 1.3); m <- runif(k, 2.5, 4); d <- (round(m + y * sd, 1) - round(m, 1)) / pmax(round(sd * sqrt(rchisq(k, 2 * n - 2) / (2 * n - 2)), 1), .1); list(d, sqrt(2 / n + d^2 / (4 * n))) }
groups <- function(k) sqrt(2 / sample(c(20, 30, 40, 50), k, TRUE)); g2 <- "d typed, then Hedges g with two decimals"; or <- "odds ratio and its interval typed, then log"
A <- list(list("5% of p < .05 entered as p = .025, r exact", "n 60 to 600", sizes(60:600)), list("10% of p < .05 entered as p = .025, r exact", "n 60 to 600", sizes(60:600)),
  list("0% of p < .05 entered as p = .05, d exact", "10 to 20 persons", persons(10, 20), .6, .3), list("10% of p < .05 entered as p = .05, d exact", "10 to 20 persons", persons(10, 20), .6, .3), list("20% of p < .05 entered as p = .05, d exact", "10 to 20 persons", persons(10, 20), .6, .3),
  list("20% of p < .05 entered as p = .05, d exact", "22 to 60 persons", persons(22, 60), .4, .2), list("r typed, Fisher z and SE with 2 decimals", "n 50 to 75", sizes(50:75)), list("r typed, Fisher z and SE with 2 decimals", "n 30 to 150", sizes(30:150)), list("r typed, Fisher z and SE with 2 decimals", "n 60 to 600", sizes(60:600)),
  list(or, "SE .02 to .05", uniform(.02, .05), .05, .05), list(g2, "SE .03 to .06", uniform(.03, .06)), list("d from means and SDs with 1 decimal", "groups of 20, 30, 40 or 50", groups))
res <- NULL; if ("1" %in% part) { for (i in seq_along(A)) for (L in c(20, 50)) { a <- A[[i]]; set.seed(27100 + 10 * i + L); m <- if (length(a) > 3) a[[4]] else .15; t <- if (length(a) > 3) a[[5]] else .1
  P <- hidden_programs(2 * M, 6, L, m, t, a[[3]], a[[1]]); o <- final_test(P$Y, P$S, P$g, power = FALSE); res <- rbind(res, data.frame(typed = a[[1]], size = a[[2]], mu = m, tau = t, studies = 6 * L, skipped = mean(o$hidden), without.skip = mean(o$zs > hit), finding = mean(o$zs > hit & !o$hidden))) }
print(res, row.names = FALSE); write.csv(res, "studies/sim27-converted-results/report/extra-limits.csv", row.names = FALSE); print(Sys.time() - t0) }
# Part 2: programs of sim24 (planned sizes, SEs with errors, stopping) and of sim25 (the first study of each relation had to be significant)
if (!"2" %in% part) quit(); old <- NULL; add <- function(what, P, ...) { o <- final_test(P$Y, P$S, P$g, P$src, power = FALSE); old <<- rbind(old, data.frame(what = what, ..., skipped = mean(o$hidden), finding = mean(o$zs > hit & !o$hidden))) }
i <- 0; for (t in c(.1, .25)) for (m in c(0, .2, .3, .5)) { i <- i + 1; set.seed(27500 + i); add("planned sizes", programs("planned sizes", 2 * M, 6, 50, m, t), R = 6, L = 50, mu = m, tau = t) }
for (f in c("SE with errors", "stopping")) for (t in c(.1, .25)) for (m in c(0, .1, .2, .3)) { i <- i + 1; set.seed(27500 + i); add(f, programs(f, M, 6, 20, m, t, if (f == "stopping") 1 else .2), R = 6, L = 20, mu = m, tau = t) }
for (q in list(c(6, 20), c(20, 5))) { i <- i + 1; set.seed(27500 + i); add("first study significant", typed_programs(2 * M, q[1], q[2], .10, .1, .05, .15, "none", first = TRUE), R = q[1], L = q[2], mu = .10, tau = .1) }
print(old, row.names = FALSE); write.csv(old, "studies/sim27-converted-results/report/extra-older.csv", row.names = FALSE); print(Sys.time() - t0)
