# Why the check does not count all significant results. By calculation, without random numbers.
# Run in studies/sim24-selection-line: Rscript --vanilla report/all-results.R > report/all-results.csv
# The simple test: the number of results above the line, minus the number that normal effects with the true mean and tau
# give, divided by its standard error; a finding above 1.645. Nothing is selected here, so every finding is false.
source("functions.R"); U <- (seq_len(2000) - .5) / 2000; g <- seq(-6, 5, length.out = 4001)
mix <- approx(.3 * pnorm(g, -2.1, .5) + .7 * pnorm(g, .9, .5), g, U, rule = 2, ties = "ordered")$y / MIX
shape <- list(normal = qnorm(U), "skewed right" = (qlnorm(U, 0, .5) - exp(.125)) / SD1, "skewed left" = -(qlnorm(U, 0, .5) - exp(.125)) / SD1,
              "two groups, low" = mix, "two groups, high" = -mix, "heavy tails" = qt(U, 3) / sqrt(3))
above <- function(m, tau, s, u) vapply(s, function(a) mean(pnorm((m + tau * u) / a - LINE)), 0)       # true share above the line
rate <- function(p, e, n = 1) pnorm((n * sum(p - e) - qnorm(.95) * sqrt(n * sum(e * (1 - e)))) / sqrt(n * sum(p * (1 - p))))
SEs <- .05 + .1 * (seq_len(20) - .5) / 20; out <- NULL
for (tau in c(.1, .25)) for (m in c(0, .1, .2, .3, .4, .5)) for (f in names(shape)) { e <- pnorm((m / SEs - LINE) / sqrt(1 + tau^2 / SEs^2)); p <- above(m, tau, SEs, shape[[f]])
  for (n in c(120, 300)) out <- rbind(out, data.frame(record = paste(n, "studies"), form = f, tau, mean = m, finding = round(rate(p, e, n / 20), 3))) }
for (sheet in c("itt-samples.csv", "tpb-ib-samples.csv")) { P <- read_sheet("../..", sheet)
  for (f in names(shape)) { e <- unlist(lapply(P, function(x) pnorm((x$m / x$s - LINE) / sqrt(1 + x$tau^2 / x$s^2)))); p <- unlist(lapply(P, function(x) above(x$m, x$tau, x$s, shape[[f]])))
    out <- rbind(out, data.frame(record = sheet, form = f, tau = NA, mean = NA, finding = round(rate(p, e), 3))) } }
utils::write.csv(out, stdout(), row.names = FALSE)
