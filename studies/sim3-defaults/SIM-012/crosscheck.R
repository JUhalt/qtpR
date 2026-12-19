# SIM-012 cross-check. Recomputes the key metric (the stable-effect test of the
# two successive review pairs, p_stable_crps) with independent code, for the
# first programs of chosen cells, and compares it with qtp_progress().
#
#   Rscript crosscheck.R --repo=<package source> --out=<output folder>
#                        [--cells=1,6] [--programs=12] [--pilot=<pilot folder>]
#
# The programs are those of the PILOT seeds (base 912000000), regenerated with
# the generator and seed function of run.R (sourced; nothing of run.R's
# analysis is used). The independent code below uses base R only: its own
# DerSimonian-Laird tau, its own commitment variance, its own normal CRPS and
# its own null draws (4,000, under a separate seed). It writes crosscheck.txt
# and crosscheck.csv under --out (never under the pilot folder).
#
# What must agree:
#   observed gain and precision-only expectation   to 1e-9 (no randomness);
#   mean and SD of the null draws                  within 4 combined MC SEs
#                                                  (the SE of the SD uses the
#                                                  kurtosis of the draws);
#   p-values                                       within 4 combined MC SEs;
#   with --pilot: the gains and the rejection indicators that run.R stored in
#   the pilot's cell files equal those recomputed here with the package
#   (gains to 1e-12, indicators exactly), program by program.
#
# The text output reports agreement only. It prints no rejection rate: a
# pilot is for the code, not for results.

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
options(sim012.source_only = TRUE)
source(file.path(dirname(normalizePath(script)), "run.R"))

args <- list(repo = NULL, out = NULL, cells = "1,6", programs = "12", pilot = NULL)
for (a in commandArgs(trailingOnly = TRUE)) {
  m <- regmatches(a, regexec("^--([a-z]+)=(.*)$", a))[[1L]]
  if (length(m) != 3L || !m[2L] %in% names(args)) stop("Unknown argument: ", a, call. = FALSE)
  args[[m[2L]]] <- m[3L]
}
if (is.null(args$repo) || is.null(args$out)) stop("--repo and --out are required", call. = FALSE)
check_cells <- as.integer(strsplit(args$cells, ",", fixed = TRUE)[[1L]])
programs <- as.integer(args$programs)
own_draws <- 4000L
base_seed <- design$pilot$base_seed
dir.create(args$out, recursive = TRUE, showWarnings = FALSE)
load_package(normalizePath(args$repo, winslash = "/", mustWork = TRUE))
# What run.R stored for these programs, when the pilot folder is given.
stored <- function(cell_id, replication, quantity) {
  if (is.null(args$pilot)) return(NA_real_)
  f <- cell_path(args$pilot, cell_id)
  if (!file.exists(f)) return(NA_real_)
  x <- readRDS(f)
  if (!identical(x$mode, "pilot") || replication > nrow(x$results)) return(NA_real_)
  x$results[replication, quantity]
}

# ---- Independent recomputation (base R only) ---------------------------------
own_crps <- function(y, mean, sd) {
  z <- (y - mean) / sd
  sd * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
}
own_pairs <- function(samples, reviews, draws, seed) {
  y <- samples$estimate
  s <- samples$se
  # tau of the relation: DerSimonian-Laird over all samples
  w <- 1 / s^2
  centre <- sum(w * y) / sum(w)
  tau2 <- max(0, (sum(w * (y - centre)^2) - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w)))
  lists <- strsplit(ifelse(is.na(samples$pooled_in), "", samples$pooled_in), ";", fixed = TRUE)
  review <- lapply(seq_len(nrow(reviews)), function(c) {
    members <- which(vapply(lists, function(ids) reviews$review_id[c] %in% ids, logical(1)))
    a <- 1 / (s[members]^2 + reviews$tau[c]^2)
    a <- a / sum(a)
    h <- sum(a^2)
    # variance of the published estimate about the mean effect, at the relation's tau
    list(members = members, a = a, delta = reviews$estimate[c], cutoff = reviews$cutoff_year[c],
         u2 = max(0, reviews$se[c]^2 - reviews$tau[c]^2 * h) + tau2 * h)
  })
  set.seed(seed)
  null_y <- matrix(rnorm(length(y) * draws, 0, sqrt(s^2 + tau2)), length(y), draws)
  do.call(rbind, lapply(1:2, function(p) {
    a <- review[[p]]
    b <- review[[p + 1L]]
    new <- which(samples$year > max(a$cutoff, b$cutoff))
    sd_a <- sqrt(s[new]^2 + a$u2 + tau2)
    sd_b <- sqrt(s[new]^2 + b$u2 + tau2)
    gain <- mean(own_crps(y[new], a$delta, sd_a) - own_crps(y[new], b$delta, sd_b))
    theta_a <- colSums(a$a * null_y[a$members, , drop = FALSE])
    theta_b <- colSums(b$a * null_y[b$members, , drop = FALSE])
    null <- vapply(seq_len(draws), function(d)
      mean(own_crps(null_y[new, d], theta_a[d], sd_a) - own_crps(null_y[new, d], theta_b[d], sd_b)), 0)
    data.frame(pair = p, n = length(new), gain = gain, expected = mean((sd_a - sd_b) / sqrt(pi)),
               null_mean = mean(null), null_sd = sd(null),
               null_kurtosis = mean((null - mean(null))^4) / mean((null - mean(null))^2)^2,
               p = min(1, 2 * min((1 + sum(null >= gain)) / (draws + 1),
                                  (1 + sum(null <= gain)) / (draws + 1))))
  }))
}

# ---- Comparison ------------------------------------------------------------------
rows <- list()
for (cell_id in check_cells) {
  cell <- cells[cells$cell == cell_id, ]
  for (replication in seq_len(programs)) {
    seed <- seed_of(base_seed, cell$cell, replication)
    RNGkind("Mersenne-Twister", "Inversion", "Rejection")
    set.seed(seed)
    sim <- simulate_published(mu = cell$mu, pub_weight = cell$pub_weight, n_growth = cell$n_growth,
                              anchor = cell$anchor)
    fit <- suppressWarnings(qtp_reviews(sim$samples, sim$reviews, moderators = "se_tercile"))
    progress <- qtp_progress(fit, by = "se_tercile", draws = draws)
    pairs <- progress$pairs
    keep <- which(pairs$block == "reviews")
    null_sd <- attr(progress, "null_sd")$pairs$crps[keep]
    pairs <- pairs[keep, ]
    own <- own_pairs(sim$samples, sim$reviews, own_draws, seed + 50000000L)
    for (p in 1:2) {
      i <- which(pairs$review_a == review_ids[p] & pairs$review_b == review_ids[p + 1L])
      rows[[length(rows) + 1L]] <- data.frame(
        cell = cell$cell, replication = replication, pair = p, n_pkg = pairs$n[i], n_own = own$n[p],
        gain_pkg = pairs$crps_gain[i], gain_own = own$gain[p],
        expected_pkg = pairs$expected_crps_gain[i], expected_own = own$expected[p],
        null_mean_pkg = pairs$null_mean_crps[i], null_mean_own = own$null_mean[p],
        null_sd_pkg = null_sd[i], null_sd_own = own$null_sd[p],
        null_kurtosis_own = own$null_kurtosis[p],
        p_pkg = pairs$p_stable_crps[i], p_own = own$p[p],
        gain_stored = stored(cell$cell, replication, c("gain12", "gain23")[p]),
        reject_stored = stored(cell$cell, replication, c("stab12", "stab23")[p]))
    }
  }
}
x <- do.call(rbind, rows)
combined <- function(a, b) sqrt(a^2 + b^2)
x$exact_ok <- x$n_pkg == x$n_own & abs(x$gain_pkg - x$gain_own) <= 1e-9 &
  abs(x$expected_pkg - x$expected_own) <= 1e-9
x$null_mean_ok <- abs(x$null_mean_pkg - x$null_mean_own) <=
  4 * combined(x$null_sd_pkg / sqrt(draws), x$null_sd_own / sqrt(own_draws))
# The SE of an SD from D draws is SD * sqrt((kurtosis - 1) / (4 D)). The null
# gains are not normal (their kurtosis is well above 3, because every draw
# shares its two checkpoint values across the samples), so the normal-theory
# SE, SD / sqrt(2 D), would be about half the true one. The kurtosis is taken
# from the own draws.
sd_se <- function(sd, d) sd * sqrt(pmax(x$null_kurtosis_own - 1, 2) / (4 * d))
x$null_sd_ok <- abs(x$null_sd_pkg - x$null_sd_own) <=
  4 * combined(sd_se(x$null_sd_pkg, draws), sd_se(x$null_sd_own, own_draws))
p_mid <- (x$p_pkg + x$p_own) / 2
x$p_ok <- abs(x$p_pkg - x$p_own) <=
  4 * combined(sqrt(p_mid * (2 - p_mid) / draws), sqrt(p_mid * (2 - p_mid) / own_draws)) +
  2 / (draws + 1)
x$reject_pkg <- x$p_pkg < alpha
x$reject_own <- x$p_own < alpha
# run.R's stored values against the package values recomputed here (NA when
# no pilot folder was given or the program is not in it).
x$stored_ok <- ifelse(is.na(x$gain_stored), NA,
                      abs(x$gain_stored - x$gain_pkg) <= 1e-12 &
                        x$reject_stored == as.numeric(x$reject_pkg))
utils::write.csv(x, file.path(args$out, "crosscheck.csv"), row.names = FALSE)

lines <- c("SIM-012 cross-check of p_stable_crps (successive review pairs)",
           sprintf("pilot seeds (base %d); cells %s; %d programs per cell; package draws %d, own draws %d",
                   base_seed, paste(check_cells, collapse = ", "), programs, draws, own_draws), "")
for (cell_id in check_cells) {
  v <- x[x$cell == cell_id, ]
  lines <- c(lines, sprintf("cell %d (%s): %d pair tests", cell_id, cells$label[cells$cell == cell_id],
                            nrow(v)),
             sprintf("  observed gain and expectation equal to 1e-9: %d of %d (largest gap %.2g)",
                     sum(v$exact_ok), nrow(v),
                     max(abs(c(v$gain_pkg - v$gain_own, v$expected_pkg - v$expected_own)))),
             sprintf("  null mean within 4 MC SE: %d of %d", sum(v$null_mean_ok), nrow(v)),
             sprintf("  null SD within 4 MC SE:   %d of %d (kurtosis of the null draws %.1f to %.1f)",
                     sum(v$null_sd_ok), nrow(v), min(v$null_kurtosis_own), max(v$null_kurtosis_own)),
             sprintf("  p-value within 4 MC SE:   %d of %d (largest gap %.4f; correlation %.4f)",
                     sum(v$p_ok), nrow(v), max(abs(v$p_pkg - v$p_own)), cor(v$p_pkg, v$p_own)),
             sprintf("  same decision at .05:     %d of %d (a difference is possible when p is near .05)",
                     sum(v$reject_pkg == v$reject_own), nrow(v)),
             if (is.null(args$pilot)) "  stored by run.R:          not compared (no --pilot folder)" else
               sprintf("  stored by run.R (gain, rejection indicator) equal to the package values: %d of %d compared",
                       sum(v$stored_ok, na.rm = TRUE), sum(!is.na(v$stored_ok))), "")
}
ok <- all(x$exact_ok) && all(x$null_mean_ok) && all(x$null_sd_ok) && all(x$p_ok) &&
  all(x$stored_ok, na.rm = TRUE) && (is.null(args$pilot) || any(!is.na(x$stored_ok)))
lines <- c(lines, if (ok) "RESULT: the independent code agrees with qtp_progress()." else
  "RESULT: DISAGREEMENT. See crosscheck.csv.")
writeLines(lines, file.path(args$out, "crosscheck.txt"))
cat(lines, sep = "\n")
if (!ok) quit(save = "no", status = 1L)
