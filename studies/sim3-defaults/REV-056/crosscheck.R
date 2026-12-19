# REV-056: independent cross-check of two cells (protocol.md, section 6.4, item 3).
#
#   Rscript crosscheck.R --out=<output folder of run.R (pilot or full)> [--cell=N]
#
# This script loads neither qtpR nor run.R. Everything is written again from the definitions
# in protocol.md: the generator, the seed scheme, the normal log density, the CRPS, the
# DerSimonian-Laird estimate, the cluster-robust standard error and the two metrics.
# It reads cells.csv. Without --cell it checks the two cells fixed by the protocol and
# writes crosscheck.txt into the same folder (validity gate 5 of verdict.R reads it).
# With --cell it checks that cell and writes nothing. Base R and the parallel package only.

CHECK <- list(
  truth_draws = 2000000L,   # protocol.md 6.4: simulated samples for the expected gains
  truth_k = 4,              # protocol.md 6.4: within 4 MC SEs
  quad_rows = 200L,         # protocol.md 6.4: rows on which the CRPS formula is checked by numerical integration
  seed = c(pilot = 5609001L, full = 5602026L, followup = 5605001L),   # protocol.md, section 10 (base seeds of run.R)
  truth_seed = 20261218L,   # Mersenne-Twister seed of the CRPS rows; plus the cell number, of the large Monte Carlo sample
  alpha = .05
)
PROCS <- c("tau0", "dl", "true", "dle", "dlp")

args <- commandArgs(trailingOnly = TRUE)
opt <- function(name) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[length(hit)]) else NULL
}
out <- opt("out")
if (is.null(out)) stop("usage: Rscript crosscheck.R --out=<output folder of run.R> [--cell=N]", call. = FALSE)
csv <- file.path(out, "cells.csv")
if (!file.exists(csv)) stop("no cells.csv in ", out, call. = FALSE)
x <- utils::read.csv(csv, stringsAsFactors = FALSE)
mode <- unique(x$mode)
if (length(mode) != 1L || !mode %in% names(CHECK$seed)) stop("cells.csv must hold one mode of run.R", call. = FALSE)

# The cells (protocol.md 6.4): for J = 1 and for J = 8, the lowest-numbered cell of the run
# that has true tau > 0 and is a constructed null cell for the log score. Fixed by rule.
by_rule <- is.null(opt("cell"))
pick <- if (!by_rule) as.integer(opt("cell")) else
  unlist(lapply(sort(unique(x$n_rel)), function(J) {
    c0 <- x$cell[x$n_rel == J & x$true_tau > 0 & x$cell_type == "null_log"]
    if (length(c0)) min(c0) else integer()
  }))
result_file <- file.path(out, "crosscheck.txt")
if (by_rule && file.exists(result_file)) unlink(result_file)      # a result of an earlier cells.csv must not survive
write_result <- function(result, detail = "") {
  if (!by_rule) return(invisible())
  writeLines(c("test = REV-056 independent cross-check (crosscheck.R; protocol.md, section 6.4, item 3)",
               paste("mode =", mode), paste("cells =", paste(pick, collapse = ",")),
               paste("cells_csv_md5 =", unname(tools::md5sum(csv))), paste("result =", result),
               if (nzchar(detail)) paste("detail =", detail),
               paste("finished =", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"))), result_file)
}
fail <- function(msg) { write_result("FAILED", msg); stop(msg, call. = FALSE) }

## ---- independent scoring ---------------------------------------------------------------
logdens <- function(y, m, v) -0.5 * log(2 * pi * v) - (y - m)^2 / (2 * v)
# CRPS of N(m, v) at y, from E|X - y| - E|X - X'| / 2:
#   E|X - y| is the mean of a folded normal with mean m - y and variance v; E|X - X'| = 2 sqrt(v / pi).
crps <- function(y, m, v) {
  d <- m - y; sdv <- sqrt(v)
  sdv * sqrt(2 / pi) * exp(-d^2 / (2 * v)) + d * (1 - 2 * stats::pnorm(-d / sdv)) - sqrt(v / pi)
}
dl_tau <- function(y, s) {
  w <- 1 / s^2
  ybar <- sum(w * y) / sum(w)
  Q <- sum(w * (y - ybar)^2)
  sqrt(max(0, (Q - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w))))
}
# t statistic of a mean with a cluster-robust SE: G / (G - 1) * sum over clusters of (sum of deviations)^2
t_cluster <- function(g, id) {
  G <- length(unique(id))
  e <- tapply(g - mean(g), id, sum)
  mean(g) / (sqrt(G / (G - 1) * sum(e^2)) / length(g))
}

## ---- 0. the CRPS formula against numerical integration -----------------------------------
set.seed(CHECK$truth_seed)
qy <- stats::rnorm(CHECK$quad_rows, .3, .2); qm <- stats::runif(CHECK$quad_rows, 0, .6); qv <- stats::runif(CHECK$quad_rows, .05, .3)^2
num <- vapply(seq_len(CHECK$quad_rows), function(i) {
  Fx <- function(t) stats::pnorm(t, qm[i], sqrt(qv[i]))
  stats::integrate(function(t) Fx(t)^2, -Inf, qy[i], rel.tol = 1e-11, abs.tol = 1e-13)$value +
    stats::integrate(function(t) (1 - Fx(t))^2, qy[i], Inf, rel.tol = 1e-11, abs.tol = 1e-13)$value
}, 1)
d0 <- max(abs(num - crps(qy, qm, qv)))
cat(sprintf("REV-056 cross-check, mode = %s, cells %s of %s (md5 %s)\n", mode, paste(pick, collapse = " and "),
            normalizePath(csv, winslash = "/"), unname(tools::md5sum(csv))))
cat(sprintf("0. CRPS formula against numerical integration on %d rows: max difference %.2e\n", CHECK$quad_rows, d0))
if (d0 > 1e-8) fail("the independent CRPS formula disagrees with numerical integration")

check_cell <- function(pick) {
  cl <- x[x$cell == pick, ]
  if (nrow(cl) != 1L) fail(paste("cell", pick, "is not in cells.csv"))
  J <- cl$n_rel; K <- cl$k_new; n <- J * K; tau <- cl$true_tau
  ua <- cl$u_a; ub <- cl$u_b; ba <- cl$b_a; bb <- cl$b_b; R <- cl$reps
  cat(sprintf("\nCell %d: J = %d, K = %d, true tau = %g, stated SDs (%g, %g), biases (%.6f, %.6f), %s, %d replications\n",
              pick, J, K, tau, ua, ub, ba, bb, cl$cell_type, R))
  # gains as protocol.md 3.3 orients them: log gain = revision - predecessor; CRPS gain = predecessor - revision
  gains <- function(y, s, mu, tau_s) {
    va <- s^2 + ua^2 + tau_s^2; vb <- s^2 + ub^2 + tau_s^2
    list(log = logdens(y, mu + bb, vb) - logdens(y, mu + ba, va), crps = crps(y, mu + ba, va) - crps(y, mu + bb, vb))
  }

  ## 1. truth: expected gains by a large Monte Carlo sample
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(CHECK$truth_seed + pick)
  N <- CHECK$truth_draws
  nn <- sample(60:400, N, TRUE); s <- 1 / sqrt(nn - 3)
  y <- stats::rnorm(N, 0, tau) + stats::rnorm(N, 0, s)          # mu = 0: the gains depend on y - mu only
  for (v in list(list("eg", tau, "true tau"), list("eg0", 0, "tau = 0"))) {
    g <- gains(y, s, 0, v[[2]])
    for (m in c("log", "crps")) {
      est <- mean(g[[m]]); se <- stats::sd(g[[m]]) / sqrt(N); ref <- cl[[paste0(v[[1]], "_", m)]]
      z <- (est - ref) / se
      cat(sprintf("1. expected %-4s gain scored with %-8s: run.R (exact) % .6f; Monte Carlo % .6f (MC SE %.6f); z = % .2f\n",
                  m, v[[3]], ref, est, se, z))
      if (!is.finite(z) || abs(z) > CHECK$truth_k)
        fail(sprintf("cell %d: an expected gain of run.R is not within %g MC SEs of the independent Monte Carlo value", pick, CHECK$truth_k))
    }
  }

  ## 2. metrics: the cell's replications, regenerated from the seed scheme
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(CHECK$seed[[mode]])
  seed <- .Random.seed
  for (i in seq_len(pick)) seed <- parallel::nextRNGStream(seed)   # stream of the cell
  rel <- rep(seq_len(J), each = K)
  primary <- if (J == 1L) "sample" else "relation"                # protocol.md, section 5
  if (!identical(primary, cl$primary_cluster)) fail("primary test differs from cells.csv")
  id <- if (primary == "sample") seq_len(n) else rel
  crit <- stats::qt(1 - CHECK$alpha / 2, length(unique(id)) - 1)
  truth <- c(log = cl$eg_log, crps = cl$eg_crps)
  keys <- as.vector(outer(c("log", "crps"), PROCS, paste, sep = "_"))
  mean_g <- t_g <- matrix(NA_real_, R, length(keys), dimnames = list(NULL, keys))
  for (r in seq_len(R)) {
    assign(".Random.seed", seed, envir = globalenv())             # substream r - 1 of the cell's stream
    mu <- rep(stats::runif(J, .2, .5), each = K)
    nn <- sample(60:400, n, TRUE); s <- 1 / sqrt(nn - 3)
    y <- mu + stats::rnorm(n, 0, tau) + stats::rnorm(n, 0, s)      # the scored samples
    ne <- sample(60:400, n, TRUE); se <- 1 / sqrt(ne - 3)
    ye <- mu + stats::rnorm(n, 0, tau) + stats::rnorm(n, 0, se)    # K earlier samples of every relation
    seed <- parallel::nextRNGSubStream(seed)
    tau_s <- list(tau0 = 0,
                  dl = vapply(seq_len(J), function(j) dl_tau(y[rel == j], s[rel == j]), 1)[rel],
                  true = tau,
                  dle = vapply(seq_len(J), function(j) dl_tau(ye[rel == j], se[rel == j]), 1)[rel],
                  dlp = dl_tau(y, s))                               # all scored rows, no relation labels
    for (p in PROCS) {
      g <- gains(y, s, mu, tau_s[[p]])
      for (m in c("log", "crps")) {
        k <- paste(m, p, sep = "_")
        mean_g[r, k] <- mean(g[[m]]); t_g[r, k] <- t_cluster(g[[m]], id)
      }
    }
  }
  all_ok <- TRUE
  compare <- function(label, mine, theirs, tol) {
    good <- is.finite(mine) && is.finite(theirs) && abs(mine - theirs) <= tol
    cat(sprintf("2. %-38s independent %.12f; cells.csv %.12f; %s\n", label, mine, theirs, if (good) "equal" else "DIFFERENT"))
    all_ok <<- all_ok && good
  }
  cl_tag <- if (primary == "sample") "smp" else "rel"
  for (p in PROCS) for (m in c("log", "crps")) {
    k <- paste(m, p, sep = "_")
    compare(sprintf("mean %s gain, %s", m, p), mean(mean_g[, k]), cl[[paste0("mean_", k)]], 1e-10)
    if (as.logical(cl[[paste0("null_", m)]])) {
      compare(sprintf("rejection (%s clusters), %s, %s", primary, m, p), mean(abs(t_g[, k]) > crit),
              cl[[paste0("rej_", m, "_", cl_tag, "_", p)]], 1e-12)
    } else {
      compare(sprintf("sign agreement, %s, %s", m, p), mean(sign(mean_g[, k]) == sign(truth[[m]])), cl[[paste0("sa_", k)]], 1e-12)
    }
  }
  if (!all_ok) fail(sprintf("cell %d: a metric of run.R differs from the independent recomputation", pick))
}
for (p in pick) check_cell(p)
write_result("passed")
cat("\nAll checks passed.", if (by_rule) paste("Result written to", normalizePath(result_file, winslash = "/")) else "(--cell given: nothing written)", "\n")
