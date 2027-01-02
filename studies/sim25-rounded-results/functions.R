# sim25-rounded-results: the test of sim24 for results as they were typed. protocol.md explains the words and the rules.
# Needs studies/sim24-selection-line/functions.R (LINE, fit_rows, SHAPE, line_test).

# Gauss-Legendre nodes and weights on (0, 1)
GL <- local({ n <- 10; i <- seq_len(n - 1); b <- i / sqrt(4 * i^2 - 1); J <- matrix(0, n, n); J[cbind(i, i + 1)] <- J[cbind(i + 1, i)] <- b
  e <- eigen(J, symmetric = TRUE); o <- order(e$values); list(x = (e$values[o] + 1) / 2, w = e$vectors[1, o]^2) })
# Number of decimals of a value, 0 to 3; 4 means more than three, which counts as exact
digits <- function(v) { d <- rep(4L, length(v)); for (j in 3:0) { a <- v * 10^j; d[abs(a - round(a)) < 1e-9] <- j }; d }
# The values x = z - LINE that a result could have taken inside the window, and their probabilities under the normal model.
# Exact estimates: any value (nodes). Estimates with j decimals: only the multiples of 10^-j that need j decimals.
nodes <- function(y, m, sd, s, h = 1) { d <- digits(y); out <- list()
  for (j in sort(unique(d))) { i <- which(d == j)
    if (j == 4) { x <- matrix(c(-h * rev(GL$x), h * GL$x), length(i), 2 * length(GL$x), byrow = TRUE)
      p <- dnorm(((x + LINE) * s[i] - m[i]) / sd[i]) * s[i] / sd[i] * rep(h * c(rev(GL$w), GL$w), each = length(i)) }
    else { st <- 10^-j; lo <- ceiling((LINE - h) * s[i] / st); k <- max(floor((LINE + h) * s[i] / st) - lo) + 1; K <- lo + rep(0:(k - 1), each = length(i)); dim(K) <- c(length(i), k)
      x <- K * st / s[i] - LINE; p <- pnorm(((K + .5) * st - m[i]) / sd[i]) - pnorm(((K - .5) * st - m[i]) / sd[i]); p[abs(x) >= h | (j > 0 & K %% 10 == 0)] <- 0 }
    out[[length(out) + 1]] <- list(i = i, x = x, p = p) }
  out }
# Sums of p, x and x^2 over all possible values and over those above the line ("u")
sums <- function(N, n, weight = NULL) { o <- matrix(0, n, 6, dimnames = list(NULL, c("P", "Pu", "x", "xu", "x2", "x2u")))
  for (a in N) { p <- if (is.null(weight)) a$p else a$p * weight(a$i, a$x); u <- p * (a$x > 0)
    o[a$i, ] <- cbind(rowSums(p), rowSums(u), rowSums(p * a$x), rowSums(u * a$x), rowSums(p * a$x^2), rowSums(u * a$x^2)) }
  o }
# The test for many programs, arguments as in line_test(). z: every row counts as independent; zs: variance by source
typed_test <- function(Y, S, g, src = NULL, h = 1, power = TRUE) {
  f <- fit_rows(Y, S); i <- which(abs(Y / S - LINE) < h & is.finite(S)); G <- max(g); r <- row(Y)[i]; gi <- g[r]; y <- Y[i]; s <- S[i]; x <- y / s - LINE
  add <- function(v) { o <- numeric(G); a <- rowsum(v, gi); o[as.integer(rownames(a))] <- a; o }
  N <- nodes(y, f$m[r], sqrt(f$t2[r] + s^2), s, h); M <- sums(N, length(i)); W <- pmax(M[, "P"], 1e-300); p <- M[, "Pu"] / W; e <- M[, "x"] / W
  cv <- M[, "xu"] / W - p * e; b <- add(cv) / pmax(add(M[, "x2"] / W - e^2), 1e-300); B <- b[gi]
  u <- ((x > 0) - p) - B * (x - e); T <- add(u); I <- pmax(add(p * (1 - p)) - b * add(cv), 0); I2 <- I
  if (!is.null(src)) { a <- rowsum(cbind(u, u^2), paste(gi, src[i])); k <- as.integer(sub(" .*", "", rownames(a))); a <- rowsum(a[, 1]^2 - a[, 2], k)
    k <- as.integer(rownames(a)); I2[k] <- pmax(I[k], I[k] + a[, 1]) }                      # adds the products of rows that share a source
  eu <- M[, "xu"] / pmax(M[, "Pu"], 1e-300); top <- add(ifelse(M[, "Pu"] > 0, (1 - p) - B * (eu - e), 0)); can <- I > 1e-8 & top > qnorm(.95) * sqrt(I)
  out <- data.frame(n = add(rep(1, length(i))), above = add(as.numeric(x > 0)), expected = add(p), can = can, z = ifelse(can, T / sqrt(pmax(I, 1e-12)), -Inf), zs = ifelse(can, T / sqrt(pmax(I2, 1e-12)), -Inf))
  if (!power) return(out)
  # Selection works on the exact z. For a typed value: the share of exact values behind it that lie above the line
  dy <- digits(y); ds <- digits(s); both <- dy < 4 & ds < 4; D <- pmax(dy, ds)
  sy <- ifelse(both, 10^-D, ifelse(dy < 4, 10^-pmax(dy, 2), 0)); ss <- ifelse(both, 10^-D, ifelse(ds < 4, 10^-pmax(ds, 2), 0)); w <- .2
  chance <- function(j, x) { v <- (x + LINE) * s[j]; c <- 0; r <- matrix(sy[j] > 0, nrow(x), ncol(x))
    for (q in (1:10 - .5) / 10 - .5) { L <- LINE * (s[j] + q * ss[j]); c <- c + ifelse(r, pmin(1, pmax(0, (v + sy[j] / 2 - L) / pmax(sy[j], 1e-9))), v > L) }
    w + (1 - w) * c / 10 }
  Q <- sums(N, length(i), chance); q0 <- pmax(Q[, "P"], 1e-300); q <- Q[, "Pu"] / q0; ex <- Q[, "x"] / q0; d <- (q - p) - B * (ex - e)
  v <- q * (1 - 2 * p) + p^2 - 2 * B * ((Q[, "xu"] - e * Q[, "Pu"]) / q0 - p * (ex - e)) + B^2 * (Q[, "x2"] / q0 - 2 * e * ex + e^2) - d^2
  out$power <- ifelse(can, pnorm((add(d) - qnorm(.95) * sqrt(I)) / sqrt(pmax(add(v), 1e-12))), 0); out }

# --- simulated programs ------------------------------------------------------------------------------------------------------------------
# M programs, R relations, L sources with n rows each (sampling errors of the rows of a source correlate rho, all have one true effect).
# SEs between lo and hi (log = TRUE: even on the log scale). typed: which values are rounded, to `dec` decimals. w: share published below the line
# first = TRUE: the first study of each relation had to be significant, all others were published
typed_programs <- function(M, R, L, mu, tau, lo, hi, typed = "both", dec = 2, n = 1, rho = 0, w = 1, shape = "normal", log = FALSE, first = FALSE) {
  need <- M * R * L; y <- s <- NULL
  while (NROW(y) < need) { k <- max(2000, 1.2 * (need - NROW(y)) / if (w < 1) .4 else 1); se <- if (log) exp(runif(k, log(lo), log(hi))) else runif(k, lo, hi)
    v <- mu + tau * SHAPE[[shape]](k) + se * (sqrt(rho) * rnorm(k) + sqrt(1 - rho) * matrix(rnorm(k * n), k)); keep <- v[, 1] > LINE * se | runif(k) < w
    y <- rbind(y, v[keep, , drop = FALSE]); s <- c(s, se[keep]) }
  y <- y[seq_len(need), , drop = FALSE]; s <- s[seq_len(need)]; id <- matrix(seq_len(need), M * R); j <- rep(seq_len(L), each = n); c <- rep(seq_len(n), L)
  Y <- matrix(y[cbind(as.vector(id[, j]), rep(c, each = M * R))], M * R); S <- matrix(s, M * R)[, j, drop = FALSE]
  if (first) { b <- seq_len(M * R); while (length(b)) { S[b, 1] <- runif(length(b), lo, hi); Y[b, 1] <- mu + tau * rnorm(length(b)) + S[b, 1] * rnorm(length(b)); b <- b[Y[b, 1] <= LINE * S[b, 1]] } }
  half <- matrix(typed != "half of the rows" | runif(length(Y)) < .5, M * R)
  if (typed %in% c("both", "estimate", "half of the rows")) Y <- ifelse(half, round(Y, dec), Y)
  if (typed %in% c("both", "SE", "half of the rows")) S <- ifelse(half, round(S, dec), S)
  dim(Y) <- dim(S) <- dim(id[, j, drop = FALSE]); list(Y = Y, S = S, src = id[, j, drop = FALSE], g = rep(seq_len(M), each = R)) }
