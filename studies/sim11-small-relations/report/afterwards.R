# Made after the record of sim11 was known; it decided nothing in the study. Usage, from the repository root:
#   Rscript studies/sim11-small-relations/report/afterwards.R OUT.csv [workers] [programs]
# The F test of icc_z in programs with independent rows, no heterogeneity, one SE per source and two rows of each source in
# every relation (the layout `one-se`, `pairs` of run.R), with more relations than in the study, and with a third set of scored
# rows: `founder`, all rows of the founding source left out, as qtp() does by default (holdout = "source").
args <- commandArgs(TRUE); cores <- if (length(args) > 1) as.integer(args[2]) else 4L; N <- if (length(args) > 2) as.integer(args[3]) else 4000L
cells <- expand.grid(R = c(4L, 8L, 16L, 32L), k = c(5L, 6L, 8L, 12L)); sets <- c("all", "later", "founder")
chunk11 <- function(t) {
  R <- cells$R[t$cell]; k <- cells$k[t$cell]; set.seed(t$seed); j <- rep(seq_len(k), R); relation <- rep(seq_len(R), each = k)
  source <- (j + 1L) %/% 2L; se <- seq(.04, .12, length.out = max(source))[source]
  p <- vapply(seq_len(t$n), function(i) {
    y <- stats::rnorm(R * k, 0, se)
    tau <- vapply(split(seq_along(y), relation), function(r) sqrt(tau2_estimate(y[r], se[r]^2, "DL")), 0)
    sd <- sqrt(tau[relation]^2 + se^2)
    vapply(list(rep(TRUE, R * k), j > 1L, source > 1L), function(u) chk_source_f(y[u], sd[u], source[u], relation[u])[["p"]], 0)
  }, numeric(3))
  data.frame(cells[t$cell, ], scored = sets, programs = t$n, hits = rowSums(!is.na(p) & p < .025), row.names = NULL)
}
cl <- parallel::makePSOCKcluster(cores); wd <- getwd(); parallel::clusterExport(cl, c("cells", "sets", "wd"))
invisible(parallel::clusterEvalQ(cl, { suppressMessages(pkgload::load_all(wd, quiet = TRUE)); for (f in c("tau2_estimate", "chk_source_f")) assign(f, getFromNamespace(f, "qtpR")); NULL }))
todo <- expand.grid(b = seq_len(N / 250), cell = order(-cells$R * cells$k)); todo$n <- 250L; todo$seed <- 4000000L + 1000L * todo$cell + todo$b
x <- do.call(rbind, parallel::clusterApplyLB(cl, split(todo, seq_len(nrow(todo))), chunk11)); parallel::stopCluster(cl)
x <- stats::aggregate(cbind(programs, hits) ~ R + k + scored, x, sum); x$share <- x$hits / x$programs; x$se <- sqrt(x$share * (1 - x$share) / x$programs)
utils::write.csv(x, args[1], row.names = FALSE); print(stats::xtabs(round(share, 3) ~ k + R + scored, x))
