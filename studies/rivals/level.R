# Does the paired test of summary() for qtp_compare() keep its level when the
# rival is fitted again for every row? Simulated. Base R, own code.
# The commitment is off by just so much that both forecasts have the same
# expected score. A test at .05 should then reject in .05 of the programs.
# From the top folder of the repository:
#   Rscript --vanilla studies/rivals/level.R [output folder]
# Writes level-known-tau.csv (the first work) and level.csv (the independent check)
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
options(width = 170)
score <- function(y, m, v) {             # CRPS of N(m, v)
  s <- sqrt(v)
  z <- (y - m) / s
  s * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
}
mean_abs <- function(m, v) 2 * sqrt(v) * dnorm(m / sqrt(v)) + m * (2 * pnorm(m / sqrt(v)) - 1)

# ---- 1. Known tau, equal SEs (SE and tau .10), 20,000 programs per cell.
# ---- The rival is the running mean, or a regression on a feature with slope .03
set.seed(5)
v <- .02
make <- function(N, K, n, slope, regression) {
  x <- matrix(rnorm(N * (K + n)), N)
  y <- slope * x + sqrt(v) * matrix(rnorm(N * (K + n)), N)
  f <- V <- matrix(NA_real_, N, n)
  for (j in seq_len(n)) {
    e <- seq_len(K + j - 1L)
    k <- length(e)
    mx <- rowMeans(x[, e, drop = FALSE])
    my <- rowMeans(y[, e, drop = FALSE])
    f[, j] <- my
    V[, j] <- v / k
    if (regression) {
      sxx <- rowSums((x[, e, drop = FALSE] - mx)^2)
      b <- rowSums((x[, e, drop = FALSE] - mx) * y[, e, drop = FALSE]) / sxx
      f[, j] <- my + b * (x[, K + j] - mx)
      V[, j] <- v * (1 / k + (x[, K + j] - mx)^2 / sxx)
    }
  }
  later <- y[, K + seq_len(n), drop = FALSE]
  list(y = later, S = score(later, f, v + V))
}
known <- function(K, n, R, slope, regression, N = 20000L) {
  target <- mean(make(40000L, K, n, slope, regression)$S)
  own <- v + slope^2                     # variance that the commitment states
  off <- uniroot(function(d) mean_abs(d, 2 * own) - sqrt(own / pi) - target, c(0, 2))$root
  D <- do.call(cbind, lapply(seq_len(R), function(r) {
    z <- make(N, K, n, slope, regression)
    z$S - score(z$y, off, own)
  }))
  m <- rowMeans(D)
  se <- sqrt(rowSums((D - m)^2) / (ncol(D) - 1) / ncol(D))
  p <- 2 * pt(-abs(m / se), ncol(D) - 1)
  data.frame(rival = if (regression) "regression" else "running mean", earlier = K, later = n, relations = R,
             commitment_off = round(off, 4), rejects = mean(p < .05), commitment_wins = mean(p < .05 & m > 0))
}
g <- expand.grid(K = c(5L, 10L, 20L), n = c(10L, 20L), R = c(1L, 6L))
a <- rbind(do.call(rbind, Map(known, g$K, g$n, g$R, 0, FALSE)), do.call(rbind, Map(known, g$K, g$n, g$R, .03, TRUE)))
write.csv(a, file.path(OUT, "level-known-tau.csv"), row.names = FALSE)
cat("== 1. Known tau, CRPS, clustered by source: rejects in", paste(round(range(a$rejects), 3), collapse = " to "),
    "of programs, Monte Carlo SE", round(sqrt(.05 * .95 / 20000), 4), "\n")

# ---- 2. tau estimated for each relation from all its rows, as qtp() does, or
# ---- known; equal SEs (.10) or 20 to 1,000 people; 1 or 8 relations; a
# ---- commitment with a stated SD u; sources that report all 8 relations, with
# ---- errors that correlate .5. CRPS and log score. 5,000 programs per cell
set.seed(77)
draw_se <- list(equal = function(n) rep(.1, n), unequal = function(n) 1 / sqrt(exp(runif(n, log(20), log(1000)))))
dl2 <- function(Y, S) {
  w <- 1 / S^2
  sw <- rowSums(w)
  m <- rowSums(w * Y) / sw
  sqrt(pmax(0, (rowSums(w * (Y - m)^2) - ncol(Y) + 1) / (sw - rowSums(w^2) / sw)))^2
}
relation <- function(N, K, n, tau, ses, slope, source_error = NULL, known = FALSE) {
  T <- K + n
  S <- matrix(draw_se[[ses]](N * T), N)
  x <- matrix(rnorm(N * T), N)
  z <- matrix(rnorm(N * T), N)
  if (!is.null(source_error)) z <- sqrt(.5) * source_error + sqrt(1 - .5) * z
  Y <- slope * x + sqrt(S^2 + tau^2) * z
  t2 <- if (known) rep(tau^2, N) else dl2(Y, S)
  W <- 1 / (S^2 + t2)
  m <- u2 <- matrix(0, N, n)
  for (j in seq_len(n)) {
    e <- seq_len(K + j - 1)
    w <- W[, e, drop = FALSE]
    sw <- rowSums(w)
    my <- rowSums(w * Y[, e]) / sw
    if (slope == 0) {
      m[, j] <- my
      u2[, j] <- 1 / sw
    } else {
      mx <- rowSums(w * x[, e]) / sw
      sxx <- rowSums(w * (x[, e] - mx)^2)
      b <- rowSums(w * (x[, e] - mx) * (Y[, e] - my)) / sxx
      m[, j] <- my + b * (x[, K + j] - mx)
      u2[, j] <- 1 / sw + (x[, K + j] - mx)^2 / sxx
    }
  }
  l <- K + seq_len(n)
  list(y = Y[, l], m = m, u2 = u2, V = S[, l]^2 + t2)
}
rejects <- function(D) {
  G <- ncol(D)
  m <- rowMeans(D)
  mean(2 * pt(-abs(m / sqrt(rowSums((D - m)^2) / (G - 1) / G)), G - 1) < .05)
}
cell <- function(K, n, R, tau, ses, u, slope, shared, known, N = 5000) {
  q <- relation(40000, K, n, tau, ses, slope, known = known)
  out <- c(crps_by_source = NA, crps_by_relation = NA, log_by_source = NA, log_by_relation = NA)
  for (sc in c("crps", "log")) {
    f <- if (sc == "crps") function(y, m, v) -score(y, m, v) else function(y, m, v) dnorm(y, m, sqrt(v), log = TRUE)
    rival <- mean(f(q$y, q$m, q$V + q$u2))
    gap <- function(d) mean(f(q$y, d, q$V + u^2)) - rival
    if (gap(0) < 0) next                 # the rival beats even an exact commitment: no cell
    off <- uniroot(gap, c(0, 1), tol = 1e-5)$root
    E <- if (shared) matrix(rnorm(N * (K + n)), N)
    D <- lapply(seq_len(R), function(r) {
      a <- relation(N, K, n, tau, ses, slope, E, known)
      f(a$y, off, a$V + u^2) - f(a$y, a$m, a$V + a$u2)
    })
    out[[paste0(sc, "_by_source")]] <- rejects(if (shared) Reduce(`+`, D) / R else do.call(cbind, D))
    if (R > 1) out[[paste0(sc, "_by_relation")]] <- rejects(sapply(D, rowMeans))
  }
  data.frame(earlier = K, later = n, relations = R, tau, ses, commitment_sd = u, slope, shared_sources = shared,
             tau_known = known, t(out))
}
grid <- function(...) expand.grid(..., stringsAsFactors = FALSE)
g <- rbind(grid(K = c(5, 20), n = c(5, 10, 20), R = c(1, 8), tau = .1, ses = c("equal", "unequal"), u = 0, slope = 0, shared = FALSE, known = FALSE),
           grid(K = c(10, 20), n = c(10, 20), R = c(1, 8), tau = c(.05, .1), ses = "unequal", u = 0, slope = .05, shared = FALSE, known = FALSE),
           grid(K = 5, n = c(10, 20), R = c(1, 8), tau = .1, ses = "unequal", u = .05, slope = 0, shared = FALSE, known = FALSE),
           grid(K = c(5, 20), n = c(5, 10), R = 8, tau = .1, ses = "unequal", u = 0, slope = 0, shared = TRUE, known = FALSE),
           grid(K = 20, n = c(5, 10, 20), R = c(1, 8), tau = .1, ses = "unequal", u = 0, slope = 0, shared = FALSE, known = TRUE))
b <- do.call(rbind, Map(cell, g$K, g$n, g$R, g$tau, g$ses, g$u, g$slope, g$shared, g$known))
b <- b[!is.na(b$crps_by_source) | !is.na(b$log_by_source), ]
write.csv(b, file.path(OUT, "level.csv"), row.names = FALSE, na = "")
rate <- function(name, k) paste(round(range(b[[name]][k], na.rm = TRUE), 3), collapse = " to ")
cat("\n== 2. ", nrow(b), " cells, Monte Carlo SE ", round(sqrt(.05 * .95 / 5000), 4), ". Rejects in\n", sep = "")
print(data.frame(row.names = c("independent relations", "shared sources"),
                 CRPS_by_source = c(rate("crps_by_source", !b$shared_sources), rate("crps_by_source", b$shared_sources)),
                 CRPS_by_relation = c(rate("crps_by_relation", !b$shared_sources), rate("crps_by_relation", b$shared_sources)),
                 log_by_source = c(rate("log_by_source", !b$shared_sources), rate("log_by_source", b$shared_sources)),
                 log_by_relation = c(rate("log_by_relation", !b$shared_sources), rate("log_by_relation", b$shared_sources))))
