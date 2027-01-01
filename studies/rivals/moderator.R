# What does a changed mix of samples do to the running reference, and does a
# split of the relation repair it? Calculated, and one part simulated. Base R.
# From the top folder of the repository:
#   Rscript --vanilla studies/rivals/moderator.R [output folder]
# Writes two-kinds.csv, break-even.csv, continuous.csv, numbers.csv and simulated.csv
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
options(width = 150)
save_csv <- function(x, file, digits = 5) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  write.csv(x, file.path(OUT, file), row.names = FALSE)
}
mean_abs <- function(m, v) 2 * sqrt(v) * dnorm(m / sqrt(v)) + m * (2 * pnorm(m / sqrt(v)) - 1)
# Expected CRPS for y ~ N(t, v) of a forecast N(x, S2) whose mean x is N(t + off, V)
# (studies/proofs, entry 1)
crps <- function(off, V, S2, v) mean_abs(off, v + V + S2) - sqrt(S2 / pi)

# ---- 1. Two kinds of samples whose means differ by beta. K earlier studies,
# ---- a share p0 of them new, then n later ones, a share p1 new, spread evenly.
# ---- Every study has SE s, and the SD within a kind is tau. The pooled fit uses
# ---- the variance at which tau = "relation" settles.
two_kinds <- function(beta, p0, p1, K = 20L, n = 20L, s = .1, tau = .1) {
  spread <- function(m, p) diff(c(0L, round(seq_len(m) * p + 1e-9)))
  new <- c(spread(K, p0), spread(n, p1))
  v <- s^2 + tau^2
  p <- mean(new)
  vp <- v + beta^2 * p * (1 - p)
  f <- t(sapply((K + 1L):(K + n), function(j) {
    e <- new[seq_len(j - 1L)]
    same <- sum(e == new[j])
    fixed <- function(value, S2) crps(value - beta * new[j], 0, S2, v)
    c(new = new[j],
      pool = crps(beta * (mean(e) - new[j]), v / (j - 1L), vp * (1 + 1 / (j - 1L)), v),
      split = crps(0, v / same, v * (1 + 1 / same), v),
      kind_pool = fixed(beta * new[j], vp), kind_split = fixed(beta * new[j], v),
      new_pool = fixed(beta, vp), new_split = fixed(beta, v))
  }))
  f <- as.data.frame(f)
  data.frame(beta, share_earlier = p0, share_later = p1, K,
             too_high = mean(f$pool - f$split), too_high_new = mean((f$pool - f$split)[f$new == 1]),
             right_vs_pool = mean(f$pool - f$kind_pool), right_vs_split = mean(f$split - f$kind_split),
             new_only_vs_pool = mean(f$pool - f$new_pool), new_only_vs_split = mean(f$split - f$new_split))
}
tab <- do.call(rbind, Map(two_kinds, c(.05, .10, .15, .20, .10, .15), c(.1, .1, .1, .1, .4, .4), c(.7, .7, .7, .7, .4, .4)))
save_csv(tab, "two-kinds.csv")
cat("== 1. CRPS skill is too high by (too_high), and skill of two commitments against the pool and after a split\n",
    "   right: right for each kind; new_only: right for the new kind only. SE and tau .10\n", sep = "")
print(round(tab, 4), row.names = FALSE)

# ---- 2. From which difference does a split forecast better than the pool? In
# ---- units of the SD of one estimate, sqrt(SE^2 + tau^2)
even <- expand.grid(K = c(10L, 20L, 40L), share_earlier = c(.1, .5), share_later = c(.5, .7))
solve_even <- function(K, p0, p1, s, tau) uniroot(function(b)
  two_kinds(b, p0, p1, K = K, s = s, tau = tau)$too_high, c(.1, 3) * sqrt(s^2 + tau^2), tol = 1e-8)$root
even$in_sd <- mapply(solve_even, even$K, even$share_earlier, even$share_later, .1, .1) / sqrt(.02)
save_csv(even, "break-even.csv", 3)
cat("\n== 2. Difference between the kinds from which a split pays, in SDs of one estimate\n")
print(round(even, 2), row.names = FALSE)
other <- expand.grid(s = c(.05, .1, .2), tau = c(.05, .1, .2))
other$in_sd <- mapply(solve_even, 20L, .1, .5, other$s, other$tau) / sqrt(other$s^2 + other$tau^2)
other$in_tau <- other$in_sd * sqrt(other$s^2 + other$tau^2) / other$tau
cat("The same for other SEs and tau (20 earlier studies, a tenth new; later half new):\n")
print(round(other, 2), row.names = FALSE)

# ---- 3. A continuous moderator (slope per SD), 20 earlier studies, SE and tau .10
v <- .02
x0 <- qnorm((1:20 - .5) / 20)
gx <- seq(-4, 4, .02)
continuous <- function(slope, shift) {
  px <- dnorm(gx, shift)
  px <- px / sum(px)
  up <- x0 > 0
  pool <- crps(slope * (mean(x0) - gx), v / 20, (v + slope^2) * (1 + 1 / 20), v)
  half <- ifelse(gx > 0, mean(x0[up]), mean(x0[!up]))
  rest <- slope^2 * mean((x0[up] - mean(x0[up]))^2)
  split <- crps(slope * (half - gx), v / 10, (v + rest) * (1 + 1 / 10), v)
  V <- v * (1 / 20 + gx^2 / sum(x0^2))
  line <- sum(px * crps(0, V, v + V, v))
  data.frame(slope, later_shift = shift, pool_worse_by = sum(px * pool) - line, split_worse_by = sum(px * split) - line)
}
ct <- do.call(rbind, Map(continuous, c(.05, .1, .05, .1), c(0, 0, 1, 1)))
save_csv(ct, "continuous.csv")
cat("\n== 3. Continuous moderator: CRPS of the pool and of a split at the median, compared with a regression\n")
print(round(ct, 4), row.names = FALSE)

# ---- 4. Skill of a right commitment after K earlier studies, 20 later ones, one kind, SE and tau .10
right <- sapply(c(10, 20, 40), function(K) mean(sapply(K:(K + 19), function(k)
  crps(0, v / k, v * (1 + 1 / k), v) - crps(0, 0, v, v))))
cat("\n== 4. Skill of a right commitment after 10, 20 and 40 earlier studies:", round(right, 4), "\n")
save_csv(data.frame(what = c(paste("skill of a right commitment after", c(10, 20, 40), "earlier studies, one kind of sample"),
                             "a split pays from, in units of tau: lowest of 9 settings", "the same: highest"),
                    value = c(right, range(other$in_tau))), "numbers.csv")

# ---- 5. Simulated check of row 3 of part 1, with an estimated tau and SEs from .07 to .13.
# ---- Independent code. The commitment is right for the earlier mix.
set.seed(3)
N <- 4000
score <- function(y, m, sd) {
  z <- (y - m) / sd
  sd * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
}
dl2 <- function(y, s) {
  w <- 1 / s^2
  m <- sum(w * y) / sum(w)
  max(0, (sum(w * (y - m)^2) - length(y) + 1) / (sum(w) - sum(w^2) / sum(w)))
}
one <- function(beta = .15) {
  new <- c(sample(rep(0:1, c(18, 2))), sample(rep(0:1, c(6, 14))))
  s <- runif(40, .07, .13)
  y <- rnorm(40, .2 + beta * new, sqrt(.01 + s^2))
  t2 <- dl2(y, s)
  tk <- c(dl2(y[new == 0], s[new == 0]), dl2(y[new == 1], s[new == 1]))
  m <- rowMeans(sapply(21:40, function(j) {
    e <- 1:(j - 1)
    q <- e[new[e] == new[j]]
    w <- 1 / (s[e]^2 + t2)
    u <- 1 / (s[q]^2 + tk[new[j] + 1])
    r2 <- s[j]^2 + c(t2, tk[new[j] + 1])
    c(score(y[j], sum(w * y[e]) / sum(w), sqrt(r2[1] + 1 / sum(w))), score(y[j], sum(u * y[q]) / sum(u), sqrt(r2[2] + 1 / sum(u))),
      score(y[j], .2 + .1 * beta, sqrt(r2)))
  }))
  c(vs_pool = m[1] - m[3], vs_split = m[2] - m[4], too_high = m[1] - m[2])
}
x <- replicate(N, one())
sim <- data.frame(skill = rownames(x), mean = rowMeans(x), mc_se = apply(x, 1, sd) / sqrt(N), programs = N)
save_csv(sim, "simulated.csv")
cat("\n== 5. Simulated, beta .15, 10% then 70% new: a commitment that is right for the earlier mix\n")
print(data.frame(sim[1], round(sim[2:3], 4)), row.names = FALSE)
