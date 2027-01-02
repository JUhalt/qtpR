# sim27-converted-results: the test of sim26 for values that were converted or coded before they came into the sheet. protocol.md explains the words and the rules.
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
EDGE <- c(0, qnorm(.995) - LINE)   # x = z - LINE at p = .05 and p = .01
in_gap <- function(x, gap) { o <- rep(FALSE, length(x)); for (e in EDGE) o <- o | abs(x - e) < gap; dim(o) <- dim(x); o }
# Nodes of an exact value: Gauss-Legendre on each part of the window between the gaps
nodes_exact <- function(m, sd, s, gap, h = 1) { a <- c(-h, EDGE[1] + gap, EDGE[2] + gap); b <- c(EDGE[1] - gap, EDGE[2] - gap, h); x <- unlist(Map(function(a, b) a + (b - a) * GL$x, a, b)); w <- unlist(Map(function(a, b) (b - a) * GL$w, a, b))
  X <- matrix(x, length(s), length(x), byrow = TRUE); list(x = X, p = dnorm(((X + LINE) * s - m) / sd) * s / sd * rep(w, each = length(s))) }
# grid_test() of sim26 with typed correlations, gaps and the new rule for skipping. gap: half the width of each gap. limit: see part 4 of protocol.md
final_test <- function(Y, S, g, src = NULL, gap = .03, limit = .1, h = 1, power = TRUE) {
  if (is.null(src)) { src <- seq_along(Y); dim(src) <- dim(Y) }
  f <- fit_rows(Y, S); G <- max(g); all.g <- g[as.vector(row(Y))]; DR <- decimals_of_r(as.vector(Y), as.vector(S), all.g); DY <- DS <- rep(99, length(Y)); k <- which(abs(Y / S - LINE) < h + .05 & is.finite(S) & S > 0); DS[k] <- decimals_of(S[k], S[k]); k <- k[DR[k] == 99]; DY[k] <- decimals_of(Y[k], S[k])
  # Every typed value is set to what was typed (values stored with 4 bytes differ a little)
  k <- which(DR < 99); if (length(k)) Y[k] <- atanh(round(tanh(Y[k]), DR[k])); k <- which(DY < 99); if (length(k)) Y[k] <- round(Y[k], DY[k]); k <- which(DS < 99); if (length(k)) S[k] <- round(S[k], DS[k])
  X <- Y / S - LINE; i <- which(abs(X) < h & !in_gap(X, gap) & is.finite(S) & S > 0); r <- row(Y)[i]; gi <- g[r]; y <- Y[i]; s <- S[i]; x <- X[i]; dr <- DR[i]; dy <- DY[i]; ds <- DS[i]
  add <- function(v) { o <- numeric(G); a <- rowsum(v, gi); o[as.integer(rownames(a))] <- a; o }
  m <- f$m[r]; sd <- sqrt(f$t2[r] + s^2); N <- list(); k <- which(dr == 99 & dy == 99); if (length(k)) N[[1]] <- c(list(i = k), nodes_exact(m[k], sd[k], s[k], gap, h))
  k <- which(dy < 99); if (length(k)) N <- c(N, lapply(nodes26(y[k], m[k], sd[k], s[k], dy[k], h), function(a) { a$i <- k[a$i]; a$p[in_gap(a$x, gap)] <- 0; a }))
  if (any(dr < 99)) N <- c(N, lapply(nodes_r(m, sd, s, dr, h), function(a) { a$p[in_gap(a$x, gap)] <- 0; a }))
  M <- sums(N, length(i)); W <- pmax(M[, "P"], 1e-300); p <- M[, "Pu"] / W; e <- M[, "x"] / W; n <- add(rep(1, length(i)))
  # Pairs of results from different sources with the same z: found, minus what the known steps explain. The chance of each pair is known, so the difference has mean 0
  # if nothing is hidden: found - sum over results (chance that each other one has my z) + sum over pairs (chance that they agree)
  code <- function(z, g) round(z * 1e6) + 1e8 * g; z <- code(y / s, gi); SRC <- match(src[i], unique(src[i])); K <- length(SRC) + 1; U <- unique(z)
  total <- function(v, key) { u <- unique(key); list(u = u, v = rowsum(v, match(key, u), reorder = FALSE)[, 1]) }; get <- function(a, want) { o <- a$v[match(want, a$u)]; ifelse(is.na(o), 0, o) }
  squares <- function(v, c, q) { a <- total(v, c); b <- total(v, match(c, a$u) * K + q); o <- numeric(G); k <- rowsum(c(a$v^2, -b$v^2) / 2, c(floor((a$u + 5e7) / 1e8), floor((a$u[b$u %/% K] + 5e7) / 1e8))); o[as.integer(rownames(k))] <- k; o }
  found <- squares(rep(1, length(z)), z, SRC); expl <- both <- numeric(G); C <- Q <- I <- list()
  for (a in N) if (min(dy[a$i], dr[a$i]) < 99) { q <- a$p / W[a$i]; t <- which(q > 0); j <- a$i[row(q)[t]]; C[[length(C) + 1]] <- code(a$x[t] + LINE, gi[j]); Q[[length(Q) + 1]] <- q[t]; I[[length(I) + 1]] <- j }
  if (length(C)) { C <- unlist(C); Q <- unlist(Q); I <- unlist(I); both <- squares(Q, C, SRC[I]); c <- match(C, U); t <- which(!is.na(c))
    if (length(t)) expl <- add(get(total(Q[t], c[t]), match(z, U)) - get(total(Q[t], c[t] * K + SRC[I[t]]), match(z, U) * K + SRC)) }
  pairs <- pmax(n * (n - 1) / 2, 1); same <- (found - expl + both) / pairs; shift <- sqrt(n) * (same - 2 * sqrt(pmax(both, 0)) / pairs)   # minus 2 SDs of chance: the variance is at most `both`
  cv <- M[, "xu"] / W - p * e; b <- add(cv) / pmax(add(M[, "x2"] / W - e^2), 1e-300); B <- b[gi]
  u <- ((x > 0) - p) - B * (x - e); T <- add(u); I0 <- pmax(add(p * (1 - p)) - b * add(cv), 0)
  a <- rowsum(cbind(u, u^2), paste(gi, src[i])); k <- as.integer(sub(" .*", "", rownames(a))); a <- rowsum(a[, 1]^2 - a[, 2], k); k <- as.integer(rownames(a)); I2 <- I0; I2[k] <- pmax(I0[k], I0[k] + a[, 1])
  eu <- M[, "xu"] / pmax(M[, "Pu"], 1e-300); top <- add(ifelse(M[, "Pu"] > 0, (1 - p) - B * (eu - e), 0)); can <- I0 > 1e-8 & top > qnorm(.95) * sqrt(I0)
  out <- data.frame(n = n, can = can, same = same, shift = shift, hidden = shift > limit, zs = ifelse(can, T / sqrt(pmax(I2, 1e-12)), -Inf))
  if (!power) return(out)
  width <- function(d) { t <- d < 99; m <- rep(99, G); if (any(t)) { a <- tapply(d[t], gi[t], median); m[as.integer(names(a))] <- ceiling(a) }; ifelse(t, 10^-pmax(d, m[gi]), 0) }
  sy <- width(dy) + width(dr) / (1 - ifelse(dr < 99, tanh(y), 0)^2); ss <- width(ds); w <- .2
  chance <- function(j, x) { v <- (x + LINE) * s[j]; c <- 0; r <- matrix(sy[j] > 0, nrow(x), ncol(x))
    for (q in (1:10 - .5) / 10 - .5) { L <- LINE * (s[j] + q * ss[j]); c <- c + ifelse(r, pmin(1, pmax(0, (v - L) / pmax(sy[j], 1e-300) + .5)), v > L) }
    w + (1 - w) * c / 10 }
  Q <- sums(N, length(i), chance); q0 <- pmax(Q[, "P"], 1e-300); q <- Q[, "Pu"] / q0; ex <- Q[, "x"] / q0; d <- (q - p) - B * (ex - e)
  v <- q * (1 - 2 * p) + p^2 - 2 * B * ((Q[, "xu"] - e * Q[, "Pu"]) / q0 - p * (ex - e)) + B^2 * (Q[, "x2"] / q0 - 2 * e * ex + e^2) - d^2
  out$power <- ifelse(can, pnorm((add(d) - qnorm(.95) * sqrt(I0)) / sqrt(pmax(add(v), 1e-12))), 0); out }
# More ways to a sheet: the converted values are rounded again
again <- function(how, dec) { force(how); force(dec); function(y, s) { a <- TYPED[[how]](y, s); list(round(a[[1]], dec), pmax(round(a[[2]], dec), 10^-dec)) } }
for (d in c(3, 4, 6)) TYPED[[paste("r typed, Fisher z with", d, "decimals")]] <- again("r typed, then Fisher z", d)
TYPED[["r typed with three decimals, then Fisher z"]] <- function(y, s) list(atanh(round(tanh(y), 3)), s)
TYPED[["half of the correlations typed, then Fisher z"]] <- function(y, s) list(ifelse(runif(length(y)) < .5, atanh(round(tanh(y), 2)), y), s)
for (d in c(3, 4)) TYPED[[paste("typed, times .5513 with", d, "decimals")]] <- again("typed, then times .5513", d)
for (d in c(3, 4)) TYPED[[paste("only", d, "decimals")]] <- again("exact", d)
# Sheets with other conversions. y and s are the exact values, and y is positive in the direction of the commitment
ci <- function(y, s) { lo <- round(y - LINE * s, 2); hi <- round(y + LINE * s, 2); list(round(y, 2), pmax(hi - lo, .01) / (2 * LINE)) }
TYPED[["d and its interval typed"]] <- ci
TYPED[["odds ratio and its interval typed, then log"]] <- function(y, s) { lo <- pmax(round(exp(y - LINE * s), 2), .01); list(log(round(exp(y), 2)), (log(round(exp(y + LINE * s), 2)) - log(lo)) / (2 * LINE)) }
TYPED[["the same with odds ratios below 1"]] <- function(y, s) { lo <- pmax(round(exp(-y - LINE * s), 2), .01); list(-log(pmax(round(exp(-y), 2), .01)), pmax(log(round(exp(-y + LINE * s), 2)) - log(lo), .01) / (2 * LINE)) }
TYPED[["odds ratio and SE typed, then log"]] <- function(y, s) list(log(round(exp(y), 2)), pmax(round(s, 2), .01))
TYPED[["estimate and t typed, SE = b / t"]] <- function(y, s) { t <- round(y / s, 2); t[t == 0] <- .01; b <- round(y, 2); b[b == 0] <- .01; list(abs(b) * sign(t), abs(b / t)) }
TYPED[["estimate and p typed, SE from p"]] <- function(y, s) { p <- pmin(pmax(round(2 * pnorm(-abs(y / s)), 3), .001), .999); b <- round(y, 2); b[b == 0] <- .01; list(abs(b) * sign(y), abs(b) / qnorm(1 - p / 2)) }
TYPED[["three decimals, all SEs .12"]] <- function(y, s) list(round(.15 + (y - .15) * sqrt((.1^2 + .12^2) / (.1^2 + s^2)), 3), rep(.12, length(y)))
TYPED[["r typed, then d"]] <- function(y, s) { r <- round(tanh(y), 2); n <- 1 / s^2 + 3; list(2 * r / sqrt(1 - r^2), sqrt(4 * (1 - r^2)^2 / (n - 1) / (1 - r^2)^3)) }
TYPED[["mean of two typed r, then Fisher z"]] <- function(y, s) { r <- function() round(tanh(y + .05 * rnorm(length(y))), 2); list(atanh((r() + r()) / 2), s) }
TYPED[["d typed, then Hedges g with two decimals"]] <- function(y, s) { n <- pmax(round(2 / s^2), 4); d <- round(y, 2); J <- 1 - 3 / (4 * (2 * n - 2) - 1); list(J * d, pmax(round(J * sqrt(2 / n + d^2 / (4 * n)), 2), .01)) }
TYPED[["three in ten typed, then times .5513"]] <- function(y, s) { a <- runif(length(y)) < .3; k <- .5513; list(ifelse(a, round(y / k, 2) * k, round(y, 2)), ifelse(a, pmax(round(s / k, 2), .01) * k, pmax(round(s, 2), .01))) }
# A share of the significant results is known only by a limit of p ("p < .05"). The estimate is computed from p = that limit and the number of persons.
# stars: the limits are .05, .01 and .001; otherwise always .05. as: r (then Fisher z) or d. last: what happens to all estimates at the end
limits <- function(share, stars, as, last = function(y, s) list(y, s)) { force(share); force(stars); force(as); force(last); function(y, s) { P <- 2 * pnorm(-abs(y / s)); k <- y > LINE * s & runif(length(y)) < share; lim <- if (stars) ifelse(P < .001, .001, ifelse(P < .01, .01, .05)) else .05
  N <- if (as == "r") 1 / s^2 + 3 else 4 / s^2; t <- qt(1 - lim / 2, N - 2); if (as == "r") { o <- last(y, s); list(ifelse(k, atanh(t / sqrt(t^2 + N - 2)), o[[1]]), o[[2]]) } else { d <- ifelse(k, 2 * t / sqrt(N), y); last(d, sqrt(4 / N + d^2 / (2 * N))) } } }
for (w in c(.05, .2, .5)) { TYPED[[sprintf("%.0f%% only p < .05, r exact", 100 * w)]] <- limits(w, FALSE, "r"); TYPED[[sprintf("%.0f%% only limits of p, r typed", 100 * w)]] <- limits(w, TRUE, "r", function(y, s) list(atanh(round(tanh(y), 2)), s))
  TYPED[[sprintf("%.0f%% only p < .05, d exact", 100 * w)]] <- limits(w, FALSE, "d"); TYPED[[sprintf("%.0f%% only limits of p, d typed", 100 * w)]] <- limits(w, TRUE, "d", function(y, s) list(round(y, 2), round(s, 3))) }
# A share of the results that are not significant is known only as "n.s." and is coded as 0 or as p = .50
none <- function(share, z) { force(share); force(z); function(y, s) { k <- abs(y / s) < LINE & runif(length(y)) < share; list(ifelse(k, z * s * sign(y), y), s) } }
for (w in c(.2, .5)) { TYPED[[sprintf("%.0f%% of n.s. results coded 0", 100 * w)]] <- none(w, 0); TYPED[[sprintf("%.0f%% of n.s. results coded p = .50", 100 * w)]] <- none(w, qnorm(.75)) }
