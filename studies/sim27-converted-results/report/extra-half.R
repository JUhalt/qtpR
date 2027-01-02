# Done after the run, for the help: how often is weaker selection found (half of the results below the line published)? It changes no rule.
# From the repository: Rscript studies/sim27-converted-results/report/extra-half.R
for (d in c("sim24-selection-line", "sim25-rounded-results", "sim26-hidden-grids", "sim27-converted-results")) source(file.path("studies", d, "functions.R"))
set.seed(2702); a <- expand.grid(typed = c("exact", "two decimals"), mu = c(0, .15, .3), L = c(20, 40), stringsAsFactors = FALSE)
a <- cbind(a, t(mapply(function(ty, mu, L) { P <- hidden_programs(1000, 6, L, mu, .1, uniform(.05, .15), ty, .5); o <- final_test(P$Y, P$S, P$g, power = FALSE); c(skipped = mean(o$hidden), finding = mean(o$zs > qnorm(.95) & !o$hidden)) }, a$typed, a$mu, a$L)))
print(a, row.names = FALSE); write.csv(a, "studies/sim27-converted-results/report/extra-half.csv", row.names = FALSE)
# Is the stated chance also too high if only half of the correlations were typed, and all studies have n = 200?
set.seed(2703); b <- expand.grid(typed = "half of the correlations typed, then Fisher z", mu = c(0, .15), L = c(20, 40), stringsAsFactors = FALSE)
b <- cbind(b, t(mapply(function(ty, mu, L) { P <- hidden_programs(1000, 6, L, mu, .1, sizes(200), ty, .2); o <- final_test(P$Y, P$S, P$g); k <- !o$hidden; c(skipped = mean(!k), if.tested = mean(o$zs[k] > qnorm(.95)), stated = mean(o$power[k])) }, b$typed, b$mu, b$L)))
print(b, row.names = FALSE); write.csv(b, "studies/sim27-converted-results/report/extra-mixed.csv", row.names = FALSE)
