# Which question does the printed 95% interval of the mean CRPS skill answer?
# Miss rates with a KNOWN tau, normal effects, honest commitments (their stated
# uncertainty is right). Two targets:
#   these  the expected mean skill GIVEN the commitments that were drawn
#   kind   the expected mean skill over all commitments of this kind
# Intervals: SE clustered by source (what the package prints), by relation, and
# two-way (source and relation), each with t quantiles.
# Run from the root of a checkout, about two minutes with 6000 programs:
#   Rscript --vanilla studies/skill-interval/run.R 6000
suppressMessages(pkgload::load_all(".", quiet = TRUE))
N <- if (length(commandArgs(TRUE))) as.integer(commandArgs(TRUE)[1]) else 4000L
crps <- function(y, m, s) { z <- (y - m) / s; s * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi)) }
# expected CRPS of N(m, s^2) when y ~ N(m - a, v): E|N(a, s^2 + v)| - s / sqrt(pi)
ecrps <- function(a, s, v) { b <- sqrt(s^2 + v); b * sqrt(2 / pi) * exp(-a^2 / (2 * b^2)) + a * (1 - 2 * pnorm(-a / b)) - s / sqrt(pi) }
cluster_var <- function(x, g) {                       # x: programs x rows; CR1-type, as in the package
  n <- ncol(x); r <- x - rowMeans(x); S <- t(rowsum(t(r), g)); G <- ncol(S)
  G / (G - 1) * rowSums(S^2) / n^2
}
study <- function(d, label) {
  # d: relation, source, year, se, tau, u (SD of an outside commitment), founder (row that gives the commitment),
  # scored (row counts). Truth 0 everywhere: skill does not depend on the true effect.
  set.seed(20261222)
  n <- nrow(d); v <- d$se^2 + d$tau^2
  y <- matrix(rnorm(N * n), N) * rep(sqrt(v), each = N)
  rel <- unique(d$relation)
  delta <- sapply(rel, function(r) {
    f <- which(d$relation == r & d$founder)
    if (length(f)) y[, f[1L]] else rnorm(N, 0, d$u[match(r, d$relation)])
  })
  usd <- sapply(rel, function(r) { f <- which(d$relation == r & d$founder); if (length(f)) sqrt(v[f[1L]]) else d$u[match(r, d$relation)] })
  s <- which(d$scored & vapply(seq_len(n), function(i) any(d$relation == d$relation[i] & d$year < d$year[i]), NA))
  sk <- cond <- matrix(NA_real_, N, length(s))
  for (j in seq_along(s)) {
    i <- s[j]; k <- match(d$relation[i], rel)
    e <- which(d$relation == d$relation[i] & d$year < d$year[i]); w <- 1 / v[e]; W <- sum(w)
    ref <- drop(y[, e, drop = FALSE] %*% w) / W; sr <- sqrt(1 / W + v[i]); sc <- sqrt(usd[k]^2 + v[i])
    sk[, j] <- crps(y[, i], ref, sr) - crps(y[, i], delta[, k], sc)
    fixed <- d$founder[e]                             # founding rows are part of what is given
    a <- if (any(fixed)) drop(y[, e[fixed], drop = FALSE] %*% w[fixed]) / W else 0
    cond[, j] <- ecrps(a, sr, v[i] + sum(w[!fixed]) / W^2) - ecrps(delta[, k], sc, v[i])
  }
  m <- rowMeans(sk); these <- rowMeans(cond); kind <- mean(these)
  gs <- d$source[s]; gr <- d$relation[s]
  Vs <- cluster_var(sk, gs); Vr <- cluster_var(sk, gr); Vb <- cluster_var(sk, paste(gs, gr))
  V2 <- pmax(Vs + Vr - Vb, Vs, Vr)
  Gs <- length(unique(gs)); Gr <- length(unique(gr))
  miss <- function(V, G, target) mean(abs(m - target) > qt(.975, G - 1) * sqrt(V))
  out <- rbind(source = c(miss(Vs, Gs, these), miss(Vs, Gs, kind)), relation = c(miss(Vr, Gr, these), miss(Vr, Gr, kind)),
               `two-way` = c(miss(V2, min(Gs, Gr), these), miss(V2, min(Gs, Gr), kind)))
  colnames(out) <- c("these", "kind")
  cat(sprintf("\n%s: %d scored rows, %d sources, %d relations; expected skill %.4f, SD of the target over commitments %.4f, SD of the mean %.4f, mean SE by source %.4f\n",
              label, length(s), Gs, Gr, kind, sd(these), sd(m), mean(sqrt(Vs))))
  print(round(out, 3))
}
reg <- function(R, n, u, same_source = FALSE) {
  d <- expand.grid(year = 1:n, relation = seq_len(R))
  d$source <- if (same_source) d$year else seq_len(nrow(d))     # one source reports every relation, or one row per source
  transform(d, se = .08, tau = .10, u = u, founder = FALSE, scored = TRUE)
}
fit <- suppressWarnings(qtp(qtp_read(system.file("extdata", "tpb.csv", package = "qtpR")), commitment = "provided"))
r <- fit$rows
ok <- !is.na(r$estimate) & !is.na(r$se)
tpb <- data.frame(relation = r$relation, source = r$source_id, year = r$year, se = r$se, tau = r$tau, u = r$commitment_sd,
                  founder = r$same_source %in% TRUE, scored = r$included %in% TRUE & !is.na(r$crps))[ok, ]
cat("programs:", N, "; Monte Carlo SE of a rate of .05:", round(sqrt(.05 * .95 / N), 4), "\n")
study(tpb, "TPB layout")
study(reg(6, 20, .10), "6 relations of 20 rows, one row per source, commitments with SD .10")
study(reg(12, 10, .10), "12 relations of 10 rows, one row per source, commitments with SD .10")
study(reg(35, 8, .10), "35 relations of 8 rows, one row per source, commitments with SD .10")
study(reg(6, 20, 0), "6 relations of 20 rows, exact and right commitments")
study(reg(12, 20, .10, TRUE), "12 relations, 20 sources that each report all of them, commitments with SD .10")
