# SIM-028. Independent cross-check of one cell (protocol.md, step 6 of the task).
#
#   Rscript crosscheck.R --repo=<package source> --pilot=<pilot output folder> [--programs=12]
#
# Cell 13 (path 13, drop100-rem25-e000, null): every review has a blank tau, so tau_star is
# back-solved, and a quarter of each review's members is missing from pooled_in.
#
# The programs are regenerated from the seed scheme of run.R (pilot base seed), with the
# package generator and run.R's perturb(). The package then gives its own results
# (qtp_reviews(), qtp_progress()). Everything compared with them is recomputed HERE from the
# two sheets alone, with formulas written from the help pages (?qtp_reviews, section
# Commitments; ?qtp_progress, section Formulas), not from the package code:
#   the relation's DL tau; the back-solved tau_star (bisection); h, U, pi, Q; the change test
#   (z, p, overlap correlation); the observed CRPS gain of each pair (closed-form CRPS); and
#   the stable-effect p-value from 20,000 null draws of this script's own (the package uses
#   1,000 of its own).
# The first 3 programs are those of the pilot: their values are also compared with the
# pilot's cell file. The remaining programs continue the cell's stream.
#
# It writes nothing. Its printed output is kept in crosscheck-output.txt.

args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = NULL) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[1L]) else default
}
repo <- arg("repo")
pilot <- arg("pilot")
n_programs <- as.integer(arg("programs", "12"))
if (is.null(repo) || is.null(pilot))
  stop("Usage: Rscript crosscheck.R --repo=<package source> --pilot=<pilot output folder> [--programs=12]",
       call. = FALSE)
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
run_r <- new.env()
sys.source(file.path(dirname(normalizePath(script)), "run.R"), envir = run_r)   # main() is not run
suppressMessages(pkgload::load_all(repo, quiet = TRUE, export_all = FALSE, helpers = FALSE,
                                   attach_testthat = FALSE))   # as run.R loads it

CELL <- 13L
BASE_SEED <- 91120261L      # pilot base seed (protocol.md, section 10)
DRAWS <- 20000L             # null draws of this script
MU <- 0.30
cell <- run_r$load_rule()$design_cells()   # after the repair the design is in verdict.R
cell <- cell[cell$cell == CELL, , drop = FALSE]
stopifnot(cell$name == "drop100-rem25-e000", cell$hyp == "null")

# ---- independent formulas ------------------------------------------------------------------
dl_tau <- function(y, s) {
  w <- 1 / s^2
  q <- sum(w * (y - sum(w * y) / sum(w))^2)
  sqrt(max(0, (q - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w))))
}
# t >= 0 with m / (k sum 1 / (s^2 + t^2)) = se^2, by bisection; 0 if there is none.
backsolve <- function(se, s, k) {
  f <- function(t) length(s) / (k * sum(1 / (s^2 + t^2))) - se^2
  if (f(0) >= 0) return(0)
  lo <- 0
  hi <- 1
  while (f(hi) < 0) hi <- 2 * hi
  for (i in 1:200) {
    mid <- (lo + hi) / 2
    if (f(mid) < 0) lo <- mid else hi <- mid
  }
  (lo + hi) / 2
}
crps_normal <- function(y, mean, sd) {
  z <- (y - mean) / sd
  sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi))
}
# One review's published commitment from the sheets: members listed in pooled_in (positions),
# published estimate and SE, k, and the relation's tau (tau_j = tau_g here; paper_cor = 0).
commitment <- function(samples, review, tau_g) {
  listed <- which(vapply(strsplit(ifelse(is.na(samples$pooled_in), "", samples$pooled_in), ";",
                                  fixed = TRUE), function(x) review$review_id %in% x, logical(1)))
  s <- samples$se[listed]
  m <- length(listed)
  k <- review$k
  tau_star <- backsolve(review$se, s, k)
  w <- 1 / (s^2 + tau_star^2)
  a <- w / sum(w)
  h <- min(1, (m / k) * sum(w^2) / sum(w)^2)
  sampling <- max(0, review$se^2 - tau_star^2 * h)
  u2 <- sampling + tau_g^2 * h
  q <- sum(a^2 * (s^2 + tau_g^2))
  share <- min(1, m / k, sqrt(u2 / q))
  list(delta = review$estimate, listed = listed, tau_star = tau_star, U = u2, weight = share * a,
       resid = max(0, u2 - share^2 * q))
}

one_program <- function(i) {
  # Seed of replication i of the cell, as documented in run.R (written out again here).
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(BASE_SEED)
  state <- get(".Random.seed", envir = globalenv())
  for (j in seq_len(CELL)) state <- parallel::nextRNGStream(state)
  for (j in seq_len(i)) state <- parallel::nextRNGSubStream(state)
  assign(".Random.seed", state, envir = globalenv())
  sim <- suppressWarnings(qtp_simulate_reviews(drift = 0))
  p <- run_r$perturb(sim, cell)
  samples <- p$samples
  reviews <- p$reviews
  dl_true <- sim$reviews$tau                      # each review's own DL tau, before the perturbation

  # The package.
  fit <- suppressWarnings(qtp_reviews(samples, reviews))
  progress <- qtp_progress(fit, draws = 1000)
  pk <- progress$pairs[progress$pairs$block == "reviews", ]
  pk <- pk[order(pk$cutoff_b), ]

  # This script, from the sheets.
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(20261218L + i)
  tau_g <- dl_tau(samples$estimate, samples$se)
  com <- lapply(1:3, function(c) commitment(samples, reviews[c, ], tau_g))
  n <- nrow(samples)
  total <- samples$se^2 + tau_g^2
  ystar <- matrix(stats::rnorm(n * DRAWS), n, DRAWS) * sqrt(total)
  theta <- lapply(com, function(x)
    drop(crossprod(x$weight, ystar[x$listed, , drop = FALSE])) + sqrt(x$resid) * stats::rnorm(DRAWS))
  rows <- list()
  for (pair in 1:2) {
    a <- com[[pair]]
    b <- com[[pair + 1L]]
    common <- which(samples$year > reviews$cutoff_year[pair + 1L])
    stopifnot(!common %in% c(a$listed, b$listed))
    sd_a <- sqrt(total[common] + a$U)
    sd_b <- sqrt(total[common] + b$U)
    gain <- mean(crps_normal(samples$estimate[common], a$delta, sd_a) -
                   crps_normal(samples$estimate[common], b$delta, sd_b))
    null <- colMeans(crps_normal(ystar[common, , drop = FALSE], rep(theta[[pair]], each = length(common)), sd_a) -
                       crps_normal(ystar[common, , drop = FALSE], rep(theta[[pair + 1L]], each = length(common)), sd_b))
    p_stable <- min(1, 2 * min((1 + sum(null >= gain)) / (DRAWS + 1), (1 + sum(null <= gain)) / (DRAWS + 1)))
    shared <- intersect(a$listed, b$listed)
    covariance <- sum(a$weight[match(shared, a$listed)] * b$weight[match(shared, b$listed)] * total[shared])
    z <- (b$delta - a$delta) / sqrt(a$U + b$U - 2 * covariance)
    k <- pair
    rows[[pair]] <- data.frame(
      program = i, pair = paste0(pair, pair + 1L), n = length(common), n_pkg = pk$n[k],
      tau_g = tau_g, tau_g_pkg = unname(fit$tau_gen[1L]),
      gain = gain, gain_pkg = pk$crps_gain[k],
      change_z = z, change_z_pkg = pk$change_z[k],
      change_p = 2 * stats::pnorm(-abs(z)), change_p_pkg = pk$change_p[k],
      ocor = covariance / sqrt(a$U * b$U), ocor_pkg = pk$overlap_cor[k],
      p_stable = p_stable, p_stable_pkg = pk$p_stable_crps[k],
      null_mean = mean(null), null_mean_pkg = pk$null_mean_crps[k],
      null_kurtosis = mean((null - mean(null))^4) / mean((null - mean(null))^2)^2,
      null_sd = stats::sd(null), null_sd_pkg = attr(progress, "null_sd")$pairs$crps[
        match(paste(pk$review_a[k], pk$review_b[k]), paste(progress$pairs$review_a, progress$pairs$review_b))],
      stringsAsFactors = FALSE)
  }
  at <- match(reviews$review_id, fit$reviews$review_id)
  list(pairs = do.call(rbind, rows),
       reviews = data.frame(program = i, review = reviews$review_id,
                            tau_star = vapply(com, `[[`, 0, "tau_star"), tau_star_pkg = fit$reviews$tau_star[at],
                            U = vapply(com, `[[`, 0, "U"),
                            U_pkg = vapply(fit$linear[[1L]]$reviews[reviews$review_id], function(x) x$theta$var, 0),
                            dl_tau = dl_true, bias = reviews$estimate - MU, stringsAsFactors = FALSE))
}

done <- lapply(seq_len(n_programs), one_program)
pairs <- do.call(rbind, lapply(done, `[[`, "pairs"))
reviews <- do.call(rbind, lapply(done, `[[`, "reviews"))
rownames(pairs) <- rownames(reviews) <- NULL

cat("SIM-028 cross-check of cell 13 (drop100-rem25-e000, null), ", n_programs, " programs, ",
    nrow(pairs), " pairs.\n'_pkg' = the package; the other column = this script.\n\n", sep = "")
options(width = 200)
show <- pairs[c("program", "pair", "n", "gain", "gain_pkg", "change_z", "change_z_pkg", "ocor", "ocor_pkg",
                "p_stable", "p_stable_pkg")]
print(format(show, digits = 5), row.names = FALSE)

worst <- function(a, b) max(abs(a - b))
mc <- function(p) sqrt(p * (2 - p) * (1 / 1000 + 1 / DRAWS))   # MC SE of the difference of the two p-values
zp <- (pairs$p_stable_pkg - pairs$p_stable) / mc(pmax(pairs$p_stable, 2 / (DRAWS + 1)))
# The null gain is heavy-tailed, so the MC SE of an SD from D draws is SD sqrt((kurtosis - 1) / (4 D)).
zsd <- (pairs$null_sd_pkg / pairs$null_sd - 1) / sqrt((pairs$null_kurtosis - 1) / 4 * (1 / 1000 + 1 / DRAWS))
checks <- c(
  "common samples per pair equal" = identical(as.integer(pairs$n), as.integer(pairs$n_pkg)),
  "relation tau (DL): largest difference below 1e-10" = worst(pairs$tau_g, pairs$tau_g_pkg) < 1e-10,
  "back-solved tau_star: largest difference below 1e-8" = worst(reviews$tau_star, reviews$tau_star_pkg) < 1e-8,
  "null variance U of each review: largest relative difference below 1e-8" =
    max(abs(reviews$U / reviews$U_pkg - 1)) < 1e-8,
  "observed CRPS gain: largest difference below 1e-10" = worst(pairs$gain, pairs$gain_pkg) < 1e-10,
  "change_z: largest difference below 1e-6" = worst(pairs$change_z, pairs$change_z_pkg) < 1e-6,
  "overlap correlation: largest difference below 1e-8" = worst(pairs$ocor, pairs$ocor_pkg) < 1e-8,
  "change test rejects (p < .05) in the same pairs" =
    identical(pairs$change_p < .05, pairs$change_p_pkg < .05),
  "stable-effect p-values within 4 MC SEs of each other in every pair" = all(abs(zp) < 4),
  "null mean of the gain within 4 MC SEs (1,000 package draws)" =
    all(abs(pairs$null_mean - pairs$null_mean_pkg) < 4 * pairs$null_sd * sqrt(1 / 1000 + 1 / DRAWS)),
  "null SD of the gain within 4 MC SEs (1,000 package draws)" = all(abs(zsd) < 4))
cat("\n")
for (name in names(checks)) cat(sprintf("%-4s %s\n", if (checks[[name]]) "PASS" else "FAIL", name))
cat(sprintf("\nLargest differences: tau_g %.1e; tau_star %.1e; gain %.1e; change_z %.1e; overlap %.1e; U (relative) %.1e\n",
            worst(pairs$tau_g, pairs$tau_g_pkg), worst(reviews$tau_star, reviews$tau_star_pkg),
            worst(pairs$gain, pairs$gain_pkg), worst(pairs$change_z, pairs$change_z_pkg),
            worst(pairs$ocor, pairs$ocor_pkg), max(abs(reviews$U / reviews$U_pkg - 1))))
cat(sprintf("Stable-effect p-values: largest |package - script| = %.4f; in MC SEs of the difference: largest %.2f, root mean square %.2f\n",
            worst(pairs$p_stable, pairs$p_stable_pkg), max(abs(zp)), sqrt(mean(zp^2))))
cat(sprintf("Null SD of the gain: largest relative difference %.3f; in MC SEs: largest %.2f, root mean square %.2f; kurtosis of the null gains %.1f to %.1f\n",
            max(abs(pairs$null_sd_pkg / pairs$null_sd - 1)), max(abs(zsd)), sqrt(mean(zsd^2)),
            min(pairs$null_kurtosis), max(pairs$null_kurtosis)))
cat(sprintf("Pairs in which the two p-values fall on different sides of .05: %d of %d\n",
            sum((pairs$p_stable < .05) != (pairs$p_stable_pkg < .05)), nrow(pairs)))

# The pilot's cell file: the first 3 programs.
file <- file.path(pilot, "cells", sprintf("pilot-cell-%03d.rds", CELL))
x <- readRDS(file)
r <- x$results
stopifnot(x$signature$mode == "pilot", nrow(r) == 3L)
first <- pairs[pairs$program <= 3L, ]
wide <- function(column, pair) first[[column]][first$pair == pair]
tauerr <- reviews$tau_star - reviews$dl_tau
key <- c(
  "pilot file: change12, change23 equal this script's rejections" =
    identical(unname(r[, "change12"]), as.numeric(wide("change_p", "12") < .05)) &&
    identical(unname(r[, "change23"]), as.numeric(wide("change_p", "23") < .05)),
  "pilot file: change_z of both pairs within 1e-6" =
    max(abs(r[, "changez12"] - wide("change_z", "12")), abs(r[, "changez23"] - wide("change_z", "23"))) < 1e-6,
  "pilot file: stab12, stab23 equal the package's rejections regenerated here" =
    identical(unname(r[, "stab12"]), as.numeric(wide("p_stable_pkg", "12") < .05)) &&
    identical(unname(r[, "stab23"]), as.numeric(wide("p_stable_pkg", "23") < .05)),
  "pilot file: tau_star - DL tau of the 9 reviews within 1e-8 of this script's" =
    max(abs(as.vector(t(r[, c("tauerr1", "tauerr2", "tauerr3")])) - tauerr[reviews$program <= 3L])) < 1e-8,
  "pilot file: published estimate - .30 of the 9 reviews equal" =
    max(abs(as.vector(t(r[, c("bias1", "bias2", "bias3")])) - reviews$bias[reviews$program <= 3L])) < 1e-12)
cat("\nAgainst ", basename(file), " (programs 1-3 of the pilot):\n", sep = "")
for (name in names(key)) cat(sprintf("%-4s %s\n", if (key[[name]]) "PASS" else "FAIL", name))
cat(sprintf("\nThe cell's key metrics over the pilot's 3 programs (6 pairs), cells.csv value and this script's:\n  change: file %.4f, script %.4f\n  stab:   file %.4f, script (own null draws) %.4f\n  tauerr_bias: file %.6f, script %.6f\n",
            mean(r[, c("change12", "change23")]), mean(first$change_p < .05),
            mean(r[, c("stab12", "stab23")]), mean(first$p_stable < .05),
            mean(r[, c("tauerr1", "tauerr2", "tauerr3")]), mean(tauerr[reviews$program <= 3L])))
all_ok <- all(checks) && all(key)
cat("\n", if (all_ok) "CROSS-CHECK PASSED" else "CROSS-CHECK FAILED", "\n", sep = "")
if (!all_ok) quit(status = 1L)
