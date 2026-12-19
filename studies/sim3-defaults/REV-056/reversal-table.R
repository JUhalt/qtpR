# REV-056: how often does the default reverse the expected sign, by pair of stated SDs?
# An analytic table (protocol.md, sections 3.3 and 3.4). No simulation and no package:
# only the exact expectations of run.R (exp_gain). It does not enter the decision rule.
#
#   Rscript reversal-table.R [--run=<run.R>]        default: run.R next to this file
#
# For each pair of stated SDs and each true tau, the 25 grid bias pairs of section 4 are
# examined (b_a in 0, .05, .10, .15; b_b in -.15 to .15; for b_a = 0 only b_b >= 0).
# "Reversed": the expected gain under the default (tau = 0) and the expected gain under the
# true tau differ in sign. The sampling SEs are those of the design (n uniform on 60 to 400).
PAIRS_SD <- list(                      # fixed in protocol.md, section 3.4
  list(u = c(0, .10),     what = "register (and its mirror (.1, 0))"),
  list(u = c(.05, .15),   what = "register"),
  list(u = c(0, .015),    what = "point value against the median delta_se of tpb.csv"),
  list(u = c(0, .056),    what = "point value against the 95th percentile of delta_se of tpb.csv"),
  list(u = c(.013, .065), what = "smallest against largest review SE, tpb-ib-reviews.csv"),
  list(u = c(.010, .255), what = "smallest against largest review SE, itt-reviews.csv (largest: a review of 3 samples)"))
args <- commandArgs(trailingOnly = TRUE)
self <- local({ a <- commandArgs(FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) normalizePath(gsub("~+~", " ", f[1], fixed = TRUE), winslash = "/") else NA_character_ })
run <- sub("^--run=", "", grep("^--run=", args, value = TRUE))
run <- if (length(run)) run[1] else file.path(dirname(self), "run.R")
options(rev056.source_only = TRUE)
source(run)
grid <- do.call(rbind, lapply(c(0, .05, .10, .15), function(ba) data.frame(b_a = ba, b_b = P$bias_grid[!(ba == 0 & P$bias_grid < 0)])))
stopifnot(nrow(grid) == 25L)
cat("REV-056. Sign of the expected gain under the default (tau = 0) against the true tau: exact expectations, no simulation.\n")
cat(sprintf("%-14s %-4s %5s %13s %14s %24s  %s\n", "stated SDs", "tau", "pairs", "reversed, log", "reversed, CRPS", "median |eg0/eg|, log", "pair of SDs stands for"))
for (p in PAIRS_SD) for (tau in P$true_tau[P$true_tau > 0]) {
  g <- t(mapply(function(ba, bb) c(exp_gain(ba, bb, p$u[1], p$u[2], tau), exp_gain(ba, bb, p$u[1], p$u[2], tau, 0)), grid$b_a, grid$b_b))
  stopifnot(all(abs(g[, 1:2]) > 1e-9))                       # no grid pair is a null when the SDs differ
  cat(sprintf("%-14s %-4g %5d %13d %14d %24.1f  %s\n", sprintf("(%g, %g)", p$u[1], p$u[2]), tau, nrow(grid),
              sum(sign(g[, 3]) != sign(g[, 1])), sum(sign(g[, 4]) != sign(g[, 2])), stats::median(abs(g[, 3] / g[, 1])), p$what))
}
