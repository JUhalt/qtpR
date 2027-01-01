# Independent check of adjusted.R for PET-PEESE: own code, and cells that
# adjusted.R leaves out. Simulated. Base R. From the top folder of the repository:
#   Rscript --vanilla studies/rivals/petpeese.R [output folder]
# Writes petpeese.csv
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
options(width = 150)
CRIT <- qnorm(.975)
set.seed(42)
mean_abs <- function(m, v) 2 * sqrt(v) * dnorm(m / sqrt(v)) + m * (2 * pnorm(m / sqrt(v)) - 1)
draw <- function(n, mu, tau, w, se) {
  y <- s <- numeric()
  while (length(y) < n) {
    a <- se(4 * n)
    x <- rnorm(4 * n, mu, sqrt(a^2 + tau^2))
    keep <- x > CRIT * a | runif(4 * n) < w
    y <- c(y, x[keep])
    s <- c(s, a[keep])
  }
  list(y = y[1:n], s = s[1:n])
}
wide <- function(n) 1 / sqrt(exp(runif(n, log(20), log(1000))))   # 20 to 1,000 people
narrow <- function(n) runif(n, .10, .20)
dl2 <- function(Y, S) {                  # DerSimonian-Laird tau^2, one program per row
  w <- 1 / S^2
  sw <- rowSums(w)
  m <- rowSums(w * Y) / sw
  pmax(0, (rowSums(w * (Y - m)^2) - ncol(Y) + 1) / (sw - rowSums(w^2) / sw))
}
intercept <- function(Y, X, W) {         # weighted regression on X, one program per row
  sw <- rowSums(W)
  mx <- rowSums(W * X) / sw
  my <- rowSums(W * Y) / sw
  sxx <- rowSums(W * (X - mx)^2)
  b <- rowSums(W * (X - mx) * (Y - my)) / sxx
  a <- my - b * mx
  list(a = a, v = rowSums(W * (Y - a - b * X)^2) / (ncol(Y) - 2) * (1 / sw + mx^2 / sxx))
}
# Change of the expected CRPS, PET-PEESE minus the plain pool, for published and for all later estimates
cell <- function(set, mu, tau, w, K, se, later, N) {
  e <- draw(N * K, mu, tau, w, se)
  Y <- matrix(e$y, N)
  S <- matrix(e$s, N)
  t2 <- dl2(Y, S)
  W <- 1 / (S^2 + t2)
  m <- rowSums(W * Y) / rowSums(W)
  v <- 1 / rowSums(W)
  p <- intercept(Y, S, 1 / S^2)
  q <- intercept(Y, S^2, 1 / S^2)
  use <- p$a / sqrt(p$v) > qt(.95, K - 2)
  centre <- cbind(m, ifelse(use, q$a, p$a))
  own <- cbind(v, ifelse(use, q$v, p$v))
  pub <- all <- matrix(0, N, 2)
  for (s in later) {
    sd <- sqrt(s^2 + tau^2)
    y <- qnorm((1:400 - .5) / 400, mu, sd)
    pr <- ifelse(y > CRIT * s, 1, w)
    pr <- pr / sum(pr)
    for (i in 1:2) {
      V <- s^2 + t2 + own[, i]
      all[, i] <- all[, i] + (mean_abs(centre[, i] - mu, sd^2 + V) - sqrt(V / pi)) / length(later)
      pub[, i] <- pub[, i] + (colSums(pr * mean_abs(outer(y, centre[, i], "-"), rep(V, each = 400))) - sqrt(V / pi)) / length(later)
    }
  }
  d <- cbind(pub[, 2] - pub[, 1], all[, 2] - all[, 1])
  data.frame(set, mu, tau, w, K, d_published = mean(d[, 1]), se_published = sd(d[, 1]) / sqrt(N),
             d_all = mean(d[, 2]), se_all = sd(d[, 2]) / sqrt(N))
}
later <- 1 / sqrt(c(40, 140, 500))
cells <- function(set, g, se, later, N)
  do.call(rbind, Map(function(mu, tau, w, K) cell(set, mu, tau, w, K, se, later, N), g$mu, g$tau, g$w, g$K))
res <- rbind(
  cell("cell of adjusted.R", .2, .1, .5, 20, wide, later, 3000),
  cell("cell of adjusted.R", .1, .1, .2, 40, wide, later, 3000),
  cell("cell of adjusted.R", .3, .1, .2, 10, wide, later, 3000))
g <- expand.grid(mu = c(.1, .2, .3), tau = c(0, .05), w = c(.5, .2), K = c(20, 40, 80))
res <- rbind(res, cells("SE .10 to .20, later samples 4 times", g, narrow, c(.117, .15, .183) / 2, 1500),
             cells("wide, later samples 4 times", g, wide, later / 2, 1500))
g <- expand.grid(mu = c(.05, .1, .2), tau = c(.05, .1), w = c(.05, .2), K = c(10, 20, 40))
res <- rbind(res, cells("wide, same sizes", g, wide, later, 2000))
num <- c("d_published", "se_published", "d_all", "se_all")
res[num] <- round(res[num], 7)           # the counts below compare with 2 Monte Carlo SEs
write.csv(res, file.path(OUT, "petpeese.csv"), row.names = FALSE)

cat("Change of the CRPS, PET-PEESE minus the plain pool (negative = better)\n\nThree cells of adjusted.R\n")
print(res[1:3, ], row.names = FALSE)
count <- function(d, se, by) data.frame(better = tapply(d < -2 * se, by, sum), worse = tapply(d > 2 * se, by, sum),
                                        cells = tapply(d, by, length), lowest = tapply(d, by, min), highest = tapply(d, by, max))
x <- res[grepl("4 times", res$set), ]
cat("\nLater published estimates, later samples 4 times as large (better, worse: by more than 2 Monte Carlo SEs)\n")
print(count(x$d_published, x$se_published, x$set))
x <- res[res$set == "wide, same sizes", ]
cat("\nAll later estimates, for example registered replications; 20 to 1,000 people; true mean .05 to .2\n")
print(count(x$d_all, x$se_all, paste("w", x$w, "earlier studies", x$K)))
x <- x[x$K >= 20, ]
print(count(x$d_all, x$se_all, rep("all with 20 or 40 earlier studies", nrow(x))))
