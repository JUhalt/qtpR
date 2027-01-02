# sim26-hidden-grids: the test of sim25 with two changes. protocol.md explains the words and the rules.
# Needs the functions.R of sim24-selection-line and sim25-rounded-results (LINE, fit_rows, SHAPE, GL, sums).

# Decimals of a typed value: v is a multiple of 10^-j, for the smallest such j from -8 to 8. 99: exact, also if the step is below 1/100 of the SE
decimals_of <- function(v, s) { d <- rep(99, length(v)); for (j in 8:-8) { a <- v * 10^j; d[10^-j > s / 100 & abs(a - round(a)) <= 1e-7 * abs(a) & round(a) != 0] <- j }; d }
# nodes() of sim25 for these decimals
nodes26 <- function(y, m, sd, s, d, h = 1) { out <- list()
  for (j in sort(unique(d))) { i <- which(d == j)
    if (j == 99) { x <- matrix(c(-h * rev(GL$x), h * GL$x), length(i), 2 * length(GL$x), byrow = TRUE)
      p <- dnorm(((x + LINE) * s[i] - m[i]) / sd[i]) * s[i] / sd[i] * rep(h * c(rev(GL$w), GL$w), each = length(i)) }
    else { st <- 10^-j; lo <- ceiling((LINE - h) * s[i] / st); k <- max(floor((LINE + h) * s[i] / st) - lo) + 1; K <- lo + rep(0:(k - 1), each = length(i)); dim(K) <- c(length(i), k)
      x <- K * st / s[i] - LINE; p <- pnorm(((K + .5) * st - m[i]) / sd[i]) - pnorm(((K - .5) * st - m[i]) / sd[i]); p[abs(x) >= h | K %% 10 == 0] <- 0 }
    out[[length(out) + 1]] <- list(i = i, x = x, p = p) }
  out }
# typed_test() of sim25. New: `repeated`, the share of the results in the window that count as exact and have the same z as such a result of another source
grid_test <- function(Y, S, g, src = NULL, h = 1, power = TRUE) {
  if (is.null(src)) { src <- seq_along(Y); dim(src) <- dim(Y) }
  f <- fit_rows(Y, S); i <- which(abs(Y / S - LINE) < h & is.finite(S) & S > 0); G <- max(g); r <- row(Y)[i]; gi <- g[r]; y <- Y[i]; s <- S[i]; x <- y / s - LINE
  add <- function(v) { o <- numeric(G); a <- rowsum(v, gi); o[as.integer(rownames(a))] <- a; o }
  dy <- decimals_of(y, s); ds <- decimals_of(s, s)
  z <- paste(gi, signif(y / s, 7)); one <- !duplicated(paste(z, src[i])) & dy == 99; same <- dy == 99 & z %in% z[one][duplicated(z[one])]
  N <- nodes26(y, f$m[r], sqrt(f$t2[r] + s^2), s, dy, h); M <- sums(N, length(i)); W <- pmax(M[, "P"], 1e-300); p <- M[, "Pu"] / W; e <- M[, "x"] / W
  cv <- M[, "xu"] / W - p * e; b <- add(cv) / pmax(add(M[, "x2"] / W - e^2), 1e-300); B <- b[gi]
  u <- ((x > 0) - p) - B * (x - e); T <- add(u); I <- pmax(add(p * (1 - p)) - b * add(cv), 0)
  a <- rowsum(cbind(u, u^2), paste(gi, src[i])); k <- as.integer(sub(" .*", "", rownames(a))); a <- rowsum(a[, 1]^2 - a[, 2], k); k <- as.integer(rownames(a)); I2 <- I; I2[k] <- pmax(I[k], I[k] + a[, 1])
  eu <- M[, "xu"] / pmax(M[, "Pu"], 1e-300); top <- add(ifelse(M[, "Pu"] > 0, (1 - p) - B * (eu - e), 0)); can <- I > 1e-8 & top > qnorm(.95) * sqrt(I)
  n <- add(rep(1, length(i))); out <- data.frame(n = n, can = can, repeated = add(as.numeric(same)) / pmax(n, 1), zs = ifelse(can, T / sqrt(pmax(I2, 1e-12)), -Inf))
  if (!power) return(out)
  # Width of the rounding: 10^-(decimals), at least as many as the typed values of the record usually have (.20 is .195 to .205 if the others have two)
  width <- function(d) { t <- d < 99; m <- rep(99, G); if (any(t)) { a <- tapply(d[t], gi[t], median); m[as.integer(names(a))] <- ceiling(a) }; ifelse(t, 10^-pmax(d, m[gi]), 0) }
  sy <- width(dy); ss <- width(ds); w <- .2
  chance <- function(j, x) { v <- (x + LINE) * s[j]; c <- 0; r <- matrix(sy[j] > 0, nrow(x), ncol(x))
    for (q in (1:10 - .5) / 10 - .5) { L <- LINE * (s[j] + q * ss[j]); c <- c + ifelse(r, pmin(1, pmax(0, (v - L) / pmax(sy[j], 1e-300) + .5)), v > L) }
    w + (1 - w) * c / 10 }
  Q <- sums(N, length(i), chance); q0 <- pmax(Q[, "P"], 1e-300); q <- Q[, "Pu"] / q0; ex <- Q[, "x"] / q0; d <- (q - p) - B * (ex - e)
  v <- q * (1 - 2 * p) + p^2 - 2 * B * ((Q[, "xu"] - e * Q[, "Pu"]) / q0 - p * (ex - e)) + B^2 * (Q[, "x2"] / q0 - 2 * e * ex + e^2) - d^2
  out$power <- ifelse(can, pnorm((add(d) - qnorm(.95) * sqrt(I)) / sqrt(pmax(add(v), 1e-12))), 0); out }

# --- how a sheet came to its numbers -----------------------------------------------------------------------------------------------------
FLOAT <- function(x) { o <- readBin(writeBin(as.numeric(x), raw(), size = 4), "double", length(x), size = 4); dim(o) <- dim(x); o }
# y and s are the exact values; the result is what stands in the sheet
TYPED <- list(
  "exact" = function(y, s) list(y, s),
  "two decimals" = function(y, s) list(round(y, 2), round(s, 2)),
  "two decimals, stored as 4-byte numbers" = function(y, s) list(FLOAT(round(y, 2)), FLOAT(round(s, 2))),
  "four decimals, effects 1/100 as large" = function(y, s) list(round(y / 100, 4), round(s / 100, 4)),
  "two decimals, then times 1000" = function(y, s) list(round(y, 2) * 1000, round(s, 2) * 1000),
  "whole numbers, effects 100 times as large" = function(y, s) list(round(100 * y), round(100 * s)),
  "estimate 2, SE 3 decimals" = function(y, s) list(round(y, 2), round(s, 3)),
  "1 to 4 decimals mixed" = function(y, s) { k <- sample(1:4, length(y), TRUE, c(.1, .5, .3, .1)); list(round(y, k), pmax(round(s, pmax(k, 2)), .01)) },
  "r typed, then Fisher z" = function(y, s) list(atanh(round(tanh(y), 2)), s),
  "r and SE typed, then Fisher z" = function(y, s) { r <- round(tanh(y), 2); list(atanh(r), pmax(round(s * (1 - tanh(y)^2), 2), .01) / (1 - r^2)) },
  "typed, then times .5513" = function(y, s) list(round(y, 2) * .5513, pmax(round(s, 2), .01) * .5513))
# M programs of R relations with L studies each. se: function(k) that draws k SEs. w: share published below the line (selection works on the exact z)
hidden_programs <- function(M, R, L, mu, tau, se, typed, w = 1, shape = "normal") { need <- M * R * L; y <- s <- NULL
  while (length(y) < need) { k <- ceiling(max(2000, 1.2 * (need - length(y)) / if (w < 1) .4 else 1)); e <- se(k); v <- mu + tau * SHAPE[[shape]](k) + e * rnorm(k)
    keep <- v > LINE * e | runif(k) < w; y <- c(y, v[keep]); s <- c(s, e[keep]) }
  a <- TYPED[[typed]](y[seq_len(need)], s[seq_len(need)]); list(Y = matrix(a[[1]], M * R), S = matrix(a[[2]], M * R), g = rep(seq_len(M), each = R)) }
uniform <- function(lo, hi) function(k) runif(k, lo, hi)
# Sample sizes of correlations: an SE of 1 / sqrt(n - 3)
sizes <- function(n) function(k) 1 / sqrt(n[sample.int(length(n), k, TRUE)] - 3)
