# Does a correction for small-study effects forecast later estimates better
# than the plain pool? Simulated, because PET-PEESE is a conditional rule and
# tau is estimated. Given the earlier studies of a program, the expected CRPS is
# integrated, so chance enters only through the earlier studies.
# Base R. From the top folder of the repository:
#   Rscript --vanilla studies/rivals/adjusted.R [output folder] [programs per cell]
# Defaults: studies/rivals and 600. Writes adjusted.csv
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
N <- if (length(args) > 1L) as.integer(args[2L]) else 600L
CRIT <- qnorm(.975)
METHODS <- c("plain pool", "PET-PEESE", "selection model, its mean",
             "selection model, a published estimate", "pool divided by 1.39")

mean_abs <- function(m, v) 2 * sqrt(v) * dnorm(m / sqrt(v)) + m * (2 * pnorm(m / sqrt(v)) - 1)
# SEs of studies: "wide" is 20 to 1,000 people, "narrow" SE .05 to .15, and .10 to .20 when samples grow later
draw_se <- function(n, design) switch(design, narrow = runif(n, .05, .15), wide = 1 / sqrt(exp(runif(n, log(20), log(1000)))),
                                      runif(n, .10, .20))
published <- function(k, mu, tau, w, design) {
  y <- s <- numeric()
  while (length(y) < k) {
    s1 <- draw_se(4L * k, design)
    y1 <- rnorm(4L * k, mu, sqrt(s1^2 + tau^2))
    ok <- y1 > CRIT * s1 | runif(4L * k) < w
    y <- c(y, y1[ok])
    s <- c(s, s1[ok])
  }
  list(y = y[seq_len(k)], s = s[seq_len(k)])
}
dl <- function(y, s) {                   # DerSimonian-Laird tau
  w <- 1 / s^2
  m <- sum(w * y) / sum(w)
  sqrt(max(0, (sum(w * (y - m)^2) - length(y) + 1) / (sum(w) - sum(w^2) / sum(w))))
}
wls <- function(y, X, W) {
  C <- solve(crossprod(X * W, X))
  b <- drop(C %*% crossprod(X * W, y))
  df <- length(y) - ncol(X)
  list(b = b, C = C * sum(W * (y - X %*% b)^2) / df, df = df)
}
# The one-step selection model that made the data, fitted by maximum likelihood: its best case
fit_selection <- function(y, s) {
  sig <- y > CRIT * s
  if (!any(sig) || all(sig)) return(NULL)
  nll <- function(p) {
    w <- exp(p[3L])
    sd <- sqrt(s^2 + exp(p[2L])^2)
    A <- w + (1 - w) * pnorm((p[1L] - CRIT * s) / sd)
    -sum(dnorm(y, p[1L], sd, log = TRUE) + ifelse(sig, 0, p[3L]) - log(pmax(A, 1e-12)))
  }
  o <- tryCatch(nlminb(c(mean(y) * .7, log(max(dl(y, s), .03)), log(.5)), nll,
                       lower = c(-1, log(.005), log(.02)), upper = c(1, log(.6), log(4))), error = function(e) NULL)
  if (is.null(o) || !is.finite(o$objective)) return(NULL)
  H <- tryCatch(solve(optimHess(o$par, nll)), error = function(e) NULL)
  v <- if (!is.null(H) && is.finite(H[1L, 1L]) && H[1L, 1L] > 0) min(H[1L, 1L], .25) else NA
  list(mu = o$par[1L], tau = exp(o$par[2L]), w = exp(o$par[3L]), v = v)
}
# Mean (minus mu) and variance of published estimates
moments <- function(s, mu, tau, w) {
  sd <- sqrt(s^2 + tau^2)
  a <- (CRIT * s - mu) / sd
  l <- (1 - w) * dnorm(a) / (w + (1 - w) * pnorm(-a))
  list(B = sd * l, V = sd^2 * (1 + a * l - l^2))
}
# One program: expected CRPS of five forecasts, for published and for all later estimates
one <- function(mu, tau, w, K, design, s1, grid) {
  d <- published(K, mu, tau, w, design)
  y <- d$y
  s <- d$s
  t0 <- dl(y, s)
  W <- 1 / (s^2 + t0^2)
  m <- sum(W * y) / sum(W)
  v <- 1 / sum(W)
  # PEESE when the PET intercept is above 0 (one-sided test at .05), otherwise PET
  p <- wls(y, cbind(1, s), 1 / s^2)
  if (p$b[1L] / sqrt(p$C[1L, 1L]) > qt(.95, p$df)) p <- wls(y, cbind(1, s^2), 1 / s^2)
  f <- fit_selection(y, s)
  ok <- !is.null(f)
  vs <- if (ok && !is.na(f$v)) f$v else v
  out <- matrix(0, 5L, 2L)
  for (j in seq_along(s1)) {
    q <- s1[j]^2
    e <- if (ok) moments(s1[j], f$mu, f$tau, f$w)
    centre <- c(m, p$b[1L], if (ok) f$mu else m, if (ok) f$mu + e$B else m, m / 1.39)
    sd <- sqrt(c(q + t0^2 + v, q + t0^2 + p$C[1L, 1L], if (ok) q + f$tau^2 + vs else q + t0^2 + v,
                 if (ok) e$V + v else q + t0^2 + v, q + t0^2 + v))
    g <- grid[[j]]
    out <- out + cbind(vapply(1:5, function(i) sum(g$p * mean_abs(g$y - centre[i], sd[i]^2)), 0),
                       mean_abs(centre - mu, q + tau^2 + sd^2)) / length(s1) - sd / sqrt(pi) / length(s1)
  }
  out
}
run <- function(cells) {
  set.seed(20270101)
  do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
    g <- cells[i, ]
    s1 <- switch(g$design, narrow = c(.067, .1, .133), wide = 1 / sqrt(c(40, 140, 500)),
                 c(.117, .15, .183) / sqrt(g$times))
    grid <- lapply(s1, function(s) {
      sd <- sqrt(s^2 + g$tau^2)
      y <- seq(g$mu - 7 * sd, g$mu + 7 * sd, length.out = 400L)
      p <- dnorm(y, g$mu, sd) * ifelse(y > CRIT * s, 1, g$w)
      list(y = y, p = p / sum(p))
    })
    x <- replicate(N, one(g$mu, g$tau, g$w, g$K, g$design, s1, grid))
    do.call(rbind, lapply(2:5, function(m) {
      d <- x[m, , ] - x[1L, , ]
      data.frame(g, method = METHODS[m], d_published = mean(d[1L, ]), se_published = sd(d[1L, ]) / sqrt(N),
                 d_all = mean(d[2L, ]), se_all = sd(d[2L, ]) / sqrt(N))
    }))
  }))
}
same <- rbind(expand.grid(mu = c(.1, .2, .3), w = c(1, .5, .2), K = c(10L, 20L, 40L), design = "wide", tau = .1, stringsAsFactors = FALSE),
              expand.grid(mu = c(.1, .3), w = c(.5, .2), K = 20L, design = "narrow", tau = .1, stringsAsFactors = FALSE),
              expand.grid(mu = .2, w = c(.5, .2), K = 20L, design = "wide", tau = c(0, .2), stringsAsFactors = FALSE))
grown <- expand.grid(mu = c(.1, .2, .3), w = c(.5, .2), K = c(20L, 40L), times = c(1.6, 4), design = "SE .10 to .20", tau = .1,
                     stringsAsFactors = FALSE)
same$times <- 1
res <- run(same)
res <- rbind(res, run(grown)[names(res)])
res[c("d_published", "se_published", "d_all", "se_all")] <- round(res[c("d_published", "se_published", "d_all", "se_all")], 5)
write.csv(res[c("method", "design", "times", "mu", "tau", "w", "K", "d_published", "se_published", "d_all", "se_all")],
          file.path(OUT, "adjusted.csv"), row.names = FALSE)

options(width = 150)
cat("Programs per cell:", N, "\nChange of the CRPS against the plain pool (negative = better). Better and worse: by more than 2 Monte Carlo SEs\n")
s <- res[res$w < 1, ]
for (k in c("published", "all")) {
  d <- s[[paste0("d_", k)]]
  se <- s[[paste0("se_", k)]]
  by <- paste(s$method, "| later samples times", s$times)
  cat("\nLater estimates:", k, "(cells with selection)\n")
  print(data.frame(better = tapply(d < -2 * se, by, sum), worse = tapply(d > 2 * se, by, sum), cells = tapply(d, by, length),
                   lowest = round(tapply(d, by, min), 4), highest = round(tapply(d, by, max), 4)))
}
cat("\nWithout any selection (9 cells)\n")
n <- res[res$w == 1, ]
print(data.frame(better = tapply(n$d_all < -2 * n$se_all, n$method, sum), worse = tapply(n$d_all > 2 * n$se_all, n$method, sum)))
