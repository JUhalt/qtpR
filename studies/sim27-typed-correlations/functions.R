# sim27-typed-correlations: the test of sim26 for Fisher z values whose correlations were typed. protocol.md explains the words and the rules.
# Needs the functions.R of sim24-selection-line, sim25-rounded-results and sim26-hidden-grids.

# Decimals of the correlation behind a Fisher z value that counts as exact; 99: none found
decimals_of_r <- function(y, s, dy) { r <- tanh(y); d <- rep(99, length(y)); k <- dy == 99 & abs(y) < 3; d[k] <- decimals_of(r[k], s[k] * (1 - r[k]^2)); d }
# Does a value show how it was typed, as itself or as a correlation? Also with steps down to 1/10,000 of the SE, which the test need not know
shows_typing <- function(y, s) decimals_of(y, s / 100) < 99 | decimals_of_r(y, s / 100, rep(99, length(y))) < 99
# The possible values of x = z - LINE for such a value: atanh(k * 10^-j), and the probability of the interval atanh((k -+ .5) * 10^-j)
nodes_r <- function(m, sd, s, d, h = 1) { out <- list()
  for (j in sort(unique(d[d < 99]))) { i <- which(d == j); st <- 10^-j; lo <- ceiling(tanh((LINE - h) * s[i]) / st); k <- max(floor(tanh((LINE + h) * s[i]) / st) - lo) + 1; K <- lo + rep(0:(k - 1), each = length(i)); dim(K) <- c(length(i), k)
    f <- function(u) atanh(pmin(u * st, 1 - 1e-12)); x <- f(K) / s[i] - LINE; p <- pnorm((f(K + .5) - m[i]) / sd[i]) - pnorm((f(K - .5) - m[i]) / sd[i]); dim(x) <- dim(p) <- dim(K); p[abs(x) >= h | K %% 10 == 0] <- 0
    out[[length(out) + 1]] <- list(i = i, x = x, p = p) }
  out }
# grid_test() of sim26 with these values
corr_test <- function(Y, S, g, src = NULL, h = 1, power = TRUE) {
  if (is.null(src)) { src <- seq_along(Y); dim(src) <- dim(Y) }
  f <- fit_rows(Y, S); i <- which(abs(Y / S - LINE) < h & is.finite(S) & S > 0); G <- max(g); r <- row(Y)[i]; gi <- g[r]; y <- Y[i]; s <- S[i]; x <- y / s - LINE
  add <- function(v) { o <- numeric(G); a <- rowsum(v, gi); o[as.integer(rownames(a))] <- a; o }
  dy <- decimals_of(y, s); ds <- decimals_of(s, s); dr <- decimals_of_r(y, s, dy); free <- !shows_typing(y, s)
  z <- paste(gi, signif(y / s, 7)); one <- !duplicated(paste(z, src[i])) & free; same <- free & z %in% z[one][duplicated(z[one])]
  m <- f$m[r]; sd <- sqrt(f$t2[r] + s^2); k <- which(dr == 99); N <- lapply(nodes26(y[k], m[k], sd[k], s[k], dy[k], h), function(a) { a$i <- k[a$i]; a }); N <- c(N, nodes_r(m, sd, s, dr, h))
  M <- sums(N, length(i)); W <- pmax(M[, "P"], 1e-300); p <- M[, "Pu"] / W; e <- M[, "x"] / W
  cv <- M[, "xu"] / W - p * e; b <- add(cv) / pmax(add(M[, "x2"] / W - e^2), 1e-300); B <- b[gi]
  u <- ((x > 0) - p) - B * (x - e); T <- add(u); I <- pmax(add(p * (1 - p)) - b * add(cv), 0)
  a <- rowsum(cbind(u, u^2), paste(gi, src[i])); k <- as.integer(sub(" .*", "", rownames(a))); a <- rowsum(a[, 1]^2 - a[, 2], k); k <- as.integer(rownames(a)); I2 <- I; I2[k] <- pmax(I[k], I[k] + a[, 1])
  eu <- M[, "xu"] / pmax(M[, "Pu"], 1e-300); top <- add(ifelse(M[, "Pu"] > 0, (1 - p) - B * (eu - e), 0)); can <- I > 1e-8 & top > qnorm(.95) * sqrt(I)
  n <- add(rep(1, length(i))); out <- data.frame(n = n, can = can, repeated = add(as.numeric(same)) / pmax(n, 1), zs = ifelse(can, T / sqrt(pmax(I2, 1e-12)), -Inf))
  if (!power) return(out)
  width <- function(d) { t <- d < 99; m <- rep(99, G); if (any(t)) { a <- tapply(d[t], gi[t], median); m[as.integer(names(a))] <- ceiling(a) }; ifelse(t, 10^-pmax(d, m[gi]), 0) }
  sy <- width(dy) + width(dr) / (1 - ifelse(dr < 99, tanh(y), 0)^2); ss <- width(ds); w <- .2
  chance <- function(j, x) { v <- (x + LINE) * s[j]; c <- 0; r <- matrix(sy[j] > 0, nrow(x), ncol(x))
    for (q in (1:10 - .5) / 10 - .5) { L <- LINE * (s[j] + q * ss[j]); c <- c + ifelse(r, pmin(1, pmax(0, (v - L) / pmax(sy[j], 1e-300) + .5)), v > L) }
    w + (1 - w) * c / 10 }
  Q <- sums(N, length(i), chance); q0 <- pmax(Q[, "P"], 1e-300); q <- Q[, "Pu"] / q0; ex <- Q[, "x"] / q0; d <- (q - p) - B * (ex - e)
  v <- q * (1 - 2 * p) + p^2 - 2 * B * ((Q[, "xu"] - e * Q[, "Pu"]) / q0 - p * (ex - e)) + B^2 * (Q[, "x2"] / q0 - 2 * e * ex + e^2) - d^2
  out$power <- ifelse(can, pnorm((add(d) - qnorm(.95) * sqrt(I)) / sqrt(pmax(add(v), 1e-12))), 0); out }
TYPED[["r typed with three decimals, then Fisher z"]] <- function(y, s) list(atanh(round(tanh(y), 3)), s)
