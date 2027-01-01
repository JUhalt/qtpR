# Does the t test of commitment_off keep its level when the commitment is a
# pooled estimate of a review? Rules and design: README.md. Run from the top
# folder of the repository (about a minute):
#   Rscript studies/direct-test-reviews/run.R OUT.csv [PROGRAMS]
a <- commandArgs(TRUE)
N <- if (length(a) > 1L) as.integer(a[2]) else 10000L
suppressPackageStartupMessages(pkgload::load_all(".", quiet = TRUE))
mu <- .3
ses <- function(n, pattern) if (pattern == "equal") matrix(.1, N, n) else matrix(exp(runif(N * n, log(.03), log(.3))), N, n)
dl <- function(y, v) {
  w <- 1 / v
  W <- rowSums(w)
  Q <- rowSums(w * (y - rowSums(w * y) / W)^2)
  sqrt(pmax(0, (Q - (ncol(y) - 1)) / (W - rowSums(w^2) / W)))
}
# The review's estimate, its stated SE and the SD that qtp_reviews() gives it
# at the scoring tau t: max(0, SE^2 - own^2 h) + t^2 h, h the sum of its
# squared weights (?qtp_reviews)
review <- function(kind, y, s, t) {
  own <- switch(kind, fixed = numeric(N), random = if (ncol(y) > 1L) dl(y, s^2) else numeric(N), recomputed = t)
  w <- 1 / (s^2 + own^2)
  W <- rowSums(w)
  h <- rowSums(w^2) / W^2
  list(delta = rowSums(w * y) / W, stated = sqrt(1 / W), u = sqrt(pmax(0, 1 / W - own^2 * h) + t^2 * h))
}
reject <- function(delta, u, later) {
  k <- ncol(later)
  m <- rowMeans(later)
  2 * pt(-abs(m - delta) / sqrt(u^2 + rowSums((later - m)^2) / (k - 1) / k), k - 1) < .05
}

# Gate: the same SDs as the package, one data set per kind and number of members
set.seed(1)
N0 <- N; N <- 1L
for (kind in c("fixed", "random", "recomputed")) for (k in c(1L, 3L, 10L)) {
  if (k == 1L && kind != "fixed") next
  s <- ses(k + 5L, "uneven")
  y <- matrix(rnorm(k + 5L, mu, sqrt(.15^2 + s^2)), 1L)
  t <- dl(y, s^2)
  i <- seq_len(k)
  r <- review(kind, y[, i, drop = FALSE], s[, i, drop = FALSE], t)
  d <- data.frame(sample_id = paste0("s", seq_len(k + 5L)), relation = "x", year = rep(c(2000, 2010), c(k, 5)),
                  estimate = y[1L, ], se = s[1L, ], pooled_in = rep(c("R", ""), c(k, 5)))
  rv <- data.frame(review_id = "R", relation = "x", year = 2005, estimate = r$delta, se = r$stated, k = k,
                   model = if (kind == "fixed") "fixed" else "random",
                   tau = if (kind == "random") dl(y[, i, drop = FALSE], s[, i, drop = FALSE]^2) else NA)
  fit <- suppressWarnings(qtp_reviews(d, rv, commitment = if (kind == "recomputed") "recomputed" else "published"))
  stopifnot(all.equal(unique(fit$rows$commitment_sd[fit$rows$included]), r$u), all.equal(unique(fit$rows$tau), t))
}
N <- N0

cells <- expand.grid(pattern = c("equal", "uneven"), tau = c(0, .05, .15, .25), later = c(3L, 5L, 10L, 40L),
                     members = c(1L, 3L, 10L, 30L), kind = c("fixed", "random", "recomputed"), stringsAsFactors = FALSE)
# One sample is the same under every model
cells <- cells[cells$members > 1L | cells$kind == "fixed", ]
out <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
  c <- cells[j, ]
  set.seed(20270101L + j)
  n <- c$members + c$later
  s <- ses(n, c$pattern)
  y <- matrix(rnorm(N * n, mu, sqrt(c$tau^2 + s^2)), N, n)
  i <- seq_len(c$members)
  later <- y[, -i, drop = FALSE]
  do.call(rbind, lapply(c("estimated", "true"), function(how) {
    r <- review(c$kind, y[, i, drop = FALSE], s[, i, drop = FALSE], if (how == "true") rep(c$tau, N) else dl(y, s^2))
    data.frame(c, scoring_tau = how, sd = c("stated SE", "commitment_sd"),
               rate = c(mean(reject(r$delta, r$stated, later)), mean(reject(r$delta, r$u, later))), programs = N)
  }))
}))
out$mc_se <- sqrt(out$rate * (1 - out$rate) / N)
write.csv(out, a[1], row.names = FALSE)
m <- aggregate(rate ~ sd + scoring_tau + kind + members, out, max)
print(m[order(m$sd, m$scoring_tau, m$kind, m$members), ], row.names = FALSE, digits = 3)
