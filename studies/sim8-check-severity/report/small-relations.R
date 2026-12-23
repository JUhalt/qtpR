# Made after the record of sim8 was known; it was not part of the frozen study. Usage, from the repository root:
#   Rscript studies/sim8-check-severity/report/small-relations.R OUT.csv [workers] [programs per cell, a multiple of 25]
# How often is twice the median p of `pit_commitment` below .05 in sound programs whose relations have few estimates? The whole
# package, default tau. Every source has one row; SEs are uniform from .03 to .12; every true mean is .3; true tau is 0, .05 or .15.
# `provided`: the commitment is the true mean, stated as exact, and k rows are scored per relation.
# `earliest`: the first of k + 1 rows is the commitment. `n`: scored rows. B = 100 draws. The table was made with 300 programs.
args <- commandArgs(TRUE); cores <- if (length(args) > 1) as.integer(args[2]) else 4L; N <- if (length(args) > 2) as.integer(args[3]) else 300L
g <- expand.grid(k = c(2, 3, 5), n = c(60, 150), tau = c(0, .05, .15), how = c("provided", "earliest"), stringsAsFactors = FALSE)
one <- function(t) {
  G <- g[t$i, ]; set.seed(41000 + 1000 * t$i + t$b); R <- G$n / G$k; k <- G$k + (G$how == "earliest"); hit <- 0
  for (j in seq_len(25)) {
    n <- R * k; se <- runif(n, .03, .12)
    d <- data.frame(source_id = paste0("s", seq_len(n)), relation = rep(sprintf("r%03d", seq_len(R)), each = k),
                    year = rep(2000 + seq_len(k), R), se = se, estimate = .3 + rnorm(n, 0, sqrt(G$tau^2 + se^2)))
    if (G$how == "provided") { d$delta <- .3; d$delta_se <- 0; d$anchor_type <- "theory_derived" }
    x <- qtp_check(suppressWarnings(qtp(d, commitment = G$how)), checks = "calibration", B = 100, seed = j)$flags
    hit <- hit + (x$value[x$check == "pit_commitment"] < .025)
  }
  data.frame(i = t$i, programs = 25, hits = hit)
}
cl <- parallel::makePSOCKcluster(cores); wd <- getwd(); parallel::clusterExport(cl, c("wd", "g"))
invisible(parallel::clusterEvalQ(cl, { suppressMessages(pkgload::load_all(wd, quiet = TRUE)); NULL }))
t <- expand.grid(b = seq_len(N / 25), i = seq_len(nrow(g))); t <- t[order(-g$n[t$i]), ]
r <- do.call(rbind, parallel::clusterApplyLB(cl, split(t, seq_len(nrow(t))), one)); parallel::stopCluster(cl)
s <- stats::aggregate(cbind(programs, hits) ~ i, r, sum); s <- cbind(g[s$i, ], s[c("programs", "hits")]); s$share <- s$hits / s$programs
s$se <- sqrt(s$share * (1 - s$share) / s$programs); utils::write.csv(s, args[1], row.names = FALSE)
print(stats::xtabs(round(share, 3) ~ k + tau + n + how, s))
