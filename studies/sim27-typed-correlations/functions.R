# sim27-typed-correlations: the test of sim26 for values that were typed, then converted, and perhaps rounded again. protocol.md explains the words and the rules.
# Needs the functions.R of sim24-selection-line, sim25-rounded-results and sim26-hidden-grids.

# Decimals of the typed correlation behind each Fisher z value y; 99: none found. g: the record of each value.
# y may be rounded itself: r fits if atanh(r) differs from y by no more than that rounding allows. A fit that chance gives in more than .02 of values
# counts only if more than half of the record fits
decimals_of_r <- function(y, s, g) { r <- tanh(pmax(pmin(y, 3), -3)); D <- rep(7, length(y)); for (j in 6:2) { a <- y * 10^j; D[abs(a - round(a)) <= 1e-7 * abs(a) + 1e-9] <- j }
  D <- pmax(D, ceiling(tapply(D, g, median))[as.character(g)])   # .51 is .510 if the others have three decimals
  tol <- 1.01 * pmax(.5 * 10^-D, 1e-7 * abs(y)); d <- rep(99, length(y))
  for (j in 4:1) { q <- round(r, j); fit <- abs(y) < 3 & q != 0 & abs(q) < 1; fit[fit] <- abs(atanh(q[fit]) - y[fit]) <= tol[fit]; luck <- 2 * tol * (1 - r^2) * 10^j
    most <- (rowsum(as.numeric(fit), g) / rowsum(rep(1, length(y)), g))[as.character(g), 1] > .5; d[fit & 10^-j > s * (1 - r^2) / 100 & (luck <= .02 | most & luck <= .25)] <- j }
  d[d >= D] <- 99; d }   # the typed correlation must be coarser than the estimate: .080 from r = .08 is, .08 among values with two decimals is not
# The possible values of x = z - LINE for such a value: atanh(k * 10^-j), and the probability of the interval atanh((k -+ .5) * 10^-j)
nodes_r <- function(m, sd, s, d, h = 1) { out <- list()
  for (j in sort(unique(d[d < 99]))) { i <- which(d == j); st <- 10^-j; lo <- ceiling(tanh((LINE - h) * s[i]) / st); k <- max(floor(tanh((LINE + h) * s[i]) / st) - lo) + 1; K <- lo + rep(0:(k - 1), each = length(i)); dim(K) <- c(length(i), k)
    f <- function(u) atanh(pmin(u * st, 1 - 1e-12)); x <- f(K) / s[i] - LINE; p <- pnorm((f(K + .5) - m[i]) / sd[i]) - pnorm((f(K - .5) - m[i]) / sd[i]); dim(x) <- dim(p) <- dim(K); p[abs(x) >= h | K %% 10 == 0] <- 0
    out[[length(out) + 1]] <- list(i = i, x = x, p = p) }
  out }
# grid_test() of sim26 with these values. hidden: TRUE if more results share their z with another source than the known steps explain
corr_test <- function(Y, S, g, src = NULL, h = 1, power = TRUE) {
  if (is.null(src)) { src <- seq_along(Y); dim(src) <- dim(Y) }
  f <- fit_rows(Y, S); G <- max(g); DR <- decimals_of_r(as.vector(Y), as.vector(S), g[as.vector(row(Y))]); k <- which(DR < 99); if (length(k)) Y[k] <- atanh(round(tanh(Y[k]), DR[k]))
  i <- which(abs(Y / S - LINE) < h & is.finite(S) & S > 0); r <- row(Y)[i]; gi <- g[r]; y <- Y[i]; s <- S[i]; x <- y / s - LINE
  add <- function(v) { o <- numeric(G); a <- rowsum(v, gi); o[as.integer(rownames(a))] <- a; o }
  dr <- DR[i]; dy <- ifelse(dr < 99, 99, decimals_of(y, s)); ds <- decimals_of(s, s)
  m <- f$m[r]; sd <- sqrt(f$t2[r] + s^2); k <- which(dr == 99); N <- if (length(k)) lapply(nodes26(y[k], m[k], sd[k], s[k], dy[k], h), function(a) { a$i <- k[a$i]; a }); N <- c(N, nodes_r(m, sd, s, dr, h))
  M <- sums(N, length(i)); W <- pmax(M[, "P"], 1e-300); p <- M[, "Pu"] / W; e <- M[, "x"] / W
  # Results that share their z with another source, and how many the steps explain: 1 - exp(-sum of the chances that the others take this value)
  code <- function(z, g) round(z * 1e6) + 1e8 * g; z <- code(y / s, gi); one <- !duplicated(paste(z, src[i])); same <- z %in% z[one][duplicated(z[one])]; u <- unique(z); chance <- numeric(length(u)); own <- numeric(length(z))
  for (a in N) if (min(dy[a$i], dr[a$i]) < 99) { c <- code(a$x + LINE, gi[a$i]); q <- a$p / W[a$i]; w <- match(c, u); t <- which(!is.na(w) & q > 0); b <- rowsum(q[t], w[t]); chance[as.integer(rownames(b))] <- chance[as.integer(rownames(b))] + b
    t <- t[c[t] == z[a$i][row(q)[t]]]; own[a$i[row(q)[t]]] <- q[t] }
  ex <- 1 - exp(-pmax(chance[match(z, u)] - own, 0)); n <- add(rep(1, length(i)))
  cv <- M[, "xu"] / W - p * e; b <- add(cv) / pmax(add(M[, "x2"] / W - e^2), 1e-300); B <- b[gi]
  u <- ((x > 0) - p) - B * (x - e); T <- add(u); I <- pmax(add(p * (1 - p)) - b * add(cv), 0)
  a <- rowsum(cbind(u, u^2), paste(gi, src[i])); k <- as.integer(sub(" .*", "", rownames(a))); a <- rowsum(a[, 1]^2 - a[, 2], k); k <- as.integer(rownames(a)); I2 <- I; I2[k] <- pmax(I[k], I[k] + a[, 1])
  eu <- M[, "xu"] / pmax(M[, "Pu"], 1e-300); top <- add(ifelse(M[, "Pu"] > 0, (1 - p) - B * (eu - e), 0)); can <- I > 1e-8 & top > qnorm(.95) * sqrt(I)
  out <- data.frame(n = n, can = can, repeated = add(as.numeric(same)) / pmax(n, 1), explained = add(ex) / pmax(n, 1), hidden = add(same - ex) > .1 * n + 2 * sqrt(2 * add(ex * (1 - ex))), zs = ifelse(can, T / sqrt(pmax(I2, 1e-12)), -Inf))
  if (!power) return(out)
  width <- function(d) { t <- d < 99; m <- rep(99, G); if (any(t)) { a <- tapply(d[t], gi[t], median); m[as.integer(names(a))] <- ceiling(a) }; ifelse(t, 10^-pmax(d, m[gi]), 0) }
  sy <- width(dy) + width(dr) / (1 - ifelse(dr < 99, tanh(y), 0)^2); ss <- width(ds); w <- .2
  chance <- function(j, x) { v <- (x + LINE) * s[j]; c <- 0; r <- matrix(sy[j] > 0, nrow(x), ncol(x))
    for (q in (1:10 - .5) / 10 - .5) { L <- LINE * (s[j] + q * ss[j]); c <- c + ifelse(r, pmin(1, pmax(0, (v - L) / pmax(sy[j], 1e-300) + .5)), v > L) }
    w + (1 - w) * c / 10 }
  Q <- sums(N, length(i), chance); q0 <- pmax(Q[, "P"], 1e-300); q <- Q[, "Pu"] / q0; ex <- Q[, "x"] / q0; d <- (q - p) - B * (ex - e)
  v <- q * (1 - 2 * p) + p^2 - 2 * B * ((Q[, "xu"] - e * Q[, "Pu"]) / q0 - p * (ex - e)) + B^2 * (Q[, "x2"] / q0 - 2 * e * ex + e^2) - d^2
  out$power <- ifelse(can, pnorm((add(d) - qnorm(.95) * sqrt(I)) / sqrt(pmax(add(v), 1e-12))), 0); out }
# More ways to a sheet: the converted values are rounded again
again <- function(how, dec) { force(how); force(dec); function(y, s) { a <- TYPED[[how]](y, s); list(round(a[[1]], dec), pmax(round(a[[2]], dec), 10^-dec)) } }
for (d in c(3, 4, 6)) TYPED[[paste("r typed, Fisher z with", d, "decimals")]] <- again("r typed, then Fisher z", d)
TYPED[["r typed with three decimals, then Fisher z"]] <- function(y, s) list(atanh(round(tanh(y), 3)), s)
TYPED[["half of the correlations typed, then Fisher z"]] <- function(y, s) list(ifelse(runif(length(y)) < .5, atanh(round(tanh(y), 2)), y), s)
for (d in c(3, 4)) TYPED[[paste("typed, times .5513 with", d, "decimals")]] <- again("typed, then times .5513", d)
for (d in c(3, 4)) TYPED[[paste("only", d, "decimals")]] <- again("exact", d)
