# sim18: a direct test of whether a commitment is off. See protocol.md.
# From the top folder of the repository:
#   Rscript studies/sim18-direct-test/run.R [programs per cell] [workers] [output folder]
# Defaults: 10000, 6, studies/sim18-direct-test/report
args <- commandArgs(TRUE)
N <- if (length(args) > 0L) as.integer(args[1L]) else 10000L
WORKERS <- if (length(args) > 1L) as.integer(args[2L]) else 6L
OUT <- if (length(args) > 2L) args[3L] else "studies/sim18-direct-test/report"
LIMIT <- .075
SINGLE <- c("t_mean", "t_z", "cr2", "kh_pm")

# ---------------------------------------------------------------- the tests

# Weighted mean and residual sum of squares of each row of e; v has the
# variances of the columns, t2 one tau^2 per row.
parts18 <- function(e, v, t2) {
  w <- 1 / outer(t2, v, `+`)
  W <- rowSums(w)
  M <- rowSums(w * e) / W
  list(M = M, W = W, rss = rowSums(w * (e - M)^2), w = w)
}
# Paule-Mandel: the root of rss = k - 1, by bisection. At t2 = the sample
# variance rss is at most k - 1, so the root lies below it.
pm18 <- function(e, v) {
  k <- ncol(e)
  lo <- numeric(nrow(e))
  hi <- rowSums((e - rowMeans(e))^2) / (k - 1)
  none <- parts18(e, v, lo)$rss <= k - 1
  for (i in 1:50) {
    mid <- (lo + hi) / 2
    up <- parts18(e, v, mid)$rss > k - 1
    lo <- ifelse(up, mid, lo)
    hi <- ifelse(up, hi, mid)
  }
  ifelse(none, 0, (lo + hi) / 2)
}
# The p-value of one test of the source errors e with variances v. u is the
# stated SD of the commitment.
test18 <- function(e, v, method, u = 0) {
  k <- ncol(e)
  df <- k - 1
  if (method %in% c("kh_pm", "cr2")) {
    s <- parts18(e, v, pm18(e, v))
    m <- s$M
    if (method == "kh_pm") V <- s$rss / df / s$W else {
      h <- s$w / s$W
      a <- h^2 / (1 - h)
      V <- rowSums(a * (e - m)^2)
      df <- 1 / (rowSums(h^2) + rowSums(a)^2 - rowSums(a^2))
    }
  } else {
    if (method == "t_z") e <- e / sqrt(outer(pm18(e, v), v, `+`))
    m <- rowMeans(e)
    V <- rowSums((e - m)^2) / df / k
  }
  2 * stats::pt(-abs(m) / sqrt(u^2 + V), df)
}

# ----------------------------------------------------------------- the data

se18 <- function(pattern, k, shift = 0L) {
  s <- switch(pattern, equal = rep(.10, k), uneven = exp(seq(log(.03), log(.30), length.out = k)),
              precise = c(.02, rep(.15, k - 1L)))
  s[(seq_len(k) + shift - 1L) %% k + 1L]
}
normal18 <- function(n, k) matrix(stats::rnorm(n * k), n)
# Effects with mean 0 and SD 1
shape18 <- function(shape, n, k) {
  x <- switch(shape, t3 = stats::rt(n * k, 3) / sqrt(3), skew2 = stats::rexp(n * k) - 1,
              few = (stats::rnorm(n * k) + 3 * stats::rbinom(n * k, 1L, .1) - .3) / sqrt(1 + 9 * .09))
  matrix(x, n)
}

cells18 <- function() {
  g <- function(arm, ...) cbind(arm = arm, expand.grid(..., stringsAsFactors = FALSE), stringsAsFactors = FALSE)
  three <- c("equal", "uneven", "precise")
  all <- list(
    g("A", k = c(3, 4, 5, 7, 10, 20, 40), tau = c(0, .05, .10, .25), se = three),
    g("B", k = c(5, 10, 20, 40), rho = c(0, .9), rho_e = c(0, .5), tau = c(.05, .15)),
    g("D", k = c(3, 5, 10, 20, 40), tau = c(.05, .15), se = three),
    g("C", R = c(2, 6, 12), k = c(3, 5, 10, NA), spread = c("same", "differ"), shared = c(FALSE, TRUE)),
    g("E", k = c(3, 5, 10, 20, 40), tau = c(.10, .25), s = c(.10, .03), shape = c("t3", "skew2", "few")),
    g("F", k = c(3, 4, 5, 10, 20, 40), tau = c(.05, .15), se = three, u = c(.03, .10)),
    g("G", R = c(6, 12), k = c(3, 5, 10, 20), tau = .10, se = three, u = c(.03, .10)))
  names <- unique(unlist(lapply(all, names)))
  out <- do.call(rbind, lapply(all, function(x) {
    x[setdiff(names, names(x))] <- NA
    x[names]
  }))
  out$id <- seq_len(nrow(out))
  out
}

# Rejections (and missing values) of one cell. `method` is the choice of rule
# 1 and is used in arms C, F and G.
cell18 <- function(c, n, method = "t_mean") {
  set.seed((if (n >= 10000L) 1800000L else 18000L) + c$id)   # the full run uses other numbers than the pilots
  rate <- function(p) c(rate = mean(p < .05), missing = sum(is.na(p)))
  some <- function(e, v, u = 0, m = SINGLE) t(vapply(stats::setNames(m, m), function(x) rate(test18(e, v, x, u)), numeric(2)))
  errors <- function() {
    s <- se18(c$se, c$k)
    list(e = t(t(normal18(n, c$k)) * sqrt(c$tau^2 + s^2)), v = s^2)
  }
  with_sd <- if (method == "t_z") "t_mean" else method
  if (c$arm %in% c("A", "D")) {
    x <- errors()
    return(some(x$e + if (c$arm == "D") .10 else 0, x$v))
  }
  if (c$arm == "B") {
    m <- rep(c(1, 1, 1, 2, 5), length.out = c$k)
    between <- c$tau^2 * (c$rho + (1 - c$rho) / m)
    error <- .01 * (c$rho_e + (1 - c$rho_e) / m)
    return(some(t(t(normal18(n, c$k)) * sqrt(between + error)), .01 / m))
  }
  if (c$arm == "E") return(some(c$tau * shape18(c$shape, n, c$k) + c$s * normal18(n, c$k), rep(c$s^2, c$k)))
  if (c$arm == "F") {
    x <- errors()
    return(some(x$e + c$u * stats::rnorm(n), x$v, c$u, unique(c("t_mean", with_sd))))
  }
  # arms C and G: several relations
  R <- c$R
  one <- function(p) t(apply(cbind(min_p = pmin(1, R * apply(p, 1L, min))), 2L, rate))
  if (c$arm == "G") return(one(vapply(seq_len(R), function(r) {
    x <- errors()
    test18(x$e + c$u * stats::rnorm(n), x$v, with_sd, c$u)
  }, numeric(n))))
  k <- if (is.na(c$k)) round(seq(3, 40, length.out = R)) else rep(c$k, R)
  tau <- if (c$spread == "same") rep(.10, R) else rev(seq(0, .25, length.out = R))
  link <- if (c$shared) sqrt(.5) else 0
  own <- sqrt(1 - link^2)
  effect <- normal18(n, max(k))
  error <- normal18(n, max(k))
  one(vapply(seq_len(R), function(r) {
    j <- seq_len(k[r])
    s <- se18("uneven", k[r], shift = r)
    e <- tau[r] * (link * effect[, j] + own * normal18(n, k[r])) + t(t(link * error[, j] + own * normal18(n, k[r])) * s)
    test18(e, s^2, method)
  }, numeric(n)))
}

# --------------------------------------------------------------------- run

if (!exists("SIM18_FUNCTIONS_ONLY")) {
  started <- Sys.time()
  dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
  cells <- cells18()
  cl <- parallel::makePSOCKcluster(WORKERS)
  me <- normalizePath("studies/sim18-direct-test/run.R")
  invisible(parallel::clusterCall(cl, function(f) {
    assign("SIM18_FUNCTIONS_ONLY", TRUE, envir = globalenv())
    sys.source(f, envir = globalenv())
  }, me))
  run <- function(ids, ...) {
    x <- parallel::parLapplyLB(cl, lapply(ids, function(i) cells[i, ]), function(c, ...) cell18(c, ...), ...,
                               chunk.size = 1L)
    do.call(rbind, Map(function(i, r) data.frame(cells[i, ], method = rownames(r), rate = r[, "rate"],
                                                 missing = r[, "missing"], row.names = NULL), ids, x))
  }
  verdict <- function(rate) {
    se <- sqrt(rate * (1 - rate) / N)
    ifelse(rate + 2 * se <= LIMIT, "within", ifelse(rate - 2 * se > LIMIT, "above", "not settled"))
  }
  # the smallest k from which on every cell is within the limit
  from <- function(k, rate) {
    bad <- k[verdict(rate) != "within"]
    ok <- k[k > max(bad, 0)]
    if (length(ok)) min(ok) else Inf
  }
  out <- character()
  say <- function(...) {
    out <<- c(out, paste(...))
    cat(..., "\n")
  }
  table <- function(x) for (l in utils::capture.output(print(x, row.names = FALSE, digits = 3))) say(l)
  say("sim18,", N, "programs per cell,", nrow(cells), "cells")

  wide <- function(x, by, over) table(stats::reshape(x, idvar = by, timevar = over, direction = "wide"))
  one <- run(cells$id[cells$arm %in% c("A", "B", "D")], n = N)
  say("\nRULE 1. Single test")
  say("Largest rate for a right commitment, by SE pattern and k (arm A)")
  A <- one[one$arm == "A", ]
  wide(stats::aggregate(rate ~ k + se + method, A, max), c("se", "k"), "method")
  say("The same with several estimates per source (arm B)")
  B <- one[one$arm == "B", ]
  wide(stats::aggregate(rate ~ k + method, B, max), "k", "method")
  D <- one[one$arm == "D", ]
  say("Power for a bias of .10 (arm D)")
  wide(D[c("se", "tau", "k", "method", "rate")], c("se", "tau", "k"), "method")
  power <- tapply(D$rate[D$se != "equal"], D$method[D$se != "equal"], mean)[SINGLE]
  k0 <- vapply(SINGLE, function(m) {
    x <- one[one$arm != "D" & one$method == m, ]
    from(x$k, x$rate)
  }, 0)
  k0[["t_mean"]] <- 3
  table(data.frame(test = SINGLE, k0 = k0, mean_power_unequal_SEs = power))
  can <- c("t_z", "cr2")[k0[c("t_z", "cr2")] <= 5 & power[c("t_z", "cr2")] > power[["t_mean"]] + .05]
  method <- if (length(can)) can[which.max(power[can])] else "t_mean"
  say("Chosen:", method, "from k =", k0[[method]])

  rest <- cells$id[!cells$arm %in% c("A", "B", "D")]
  more <- run(rest, n = N, method = method)
  C <- more[more$arm == "C", ]
  say("\nRULE 2. min_p, largest rate for right commitments (arm C),", method)
  wide(stats::aggregate(rate ~ R + shared, C, max), "R", "shared")
  if (method != "t_mean" && any(verdict(C$rate[is.na(C$k) | C$k >= k0[[method]]]) != "within")) {
    say("Not within the limit everywhere, so t_mean is chosen after all")
    method <- "t_mean"
    more <- run(rest, n = N, method = method)
  }
  all <- rbind(one, more)
  all$mc_se <- sqrt(all$rate * (1 - all$rate) / N)
  all$verdict <- verdict(all$rate)
  utils::write.csv(all[order(all$id), ], file.path(OUT, "rates.csv"), row.names = FALSE, na = "")
  arm <- function(a) all[all$arm == a, ]
  say("FINAL CHOICE:", method)

  say("\nRULE 3. Stated SD")
  F <- arm("F")
  F <- F[F$method == if (method == "t_z") "t_mean" else method, ]
  G <- arm("G")
  say("One relation (arm F)")
  wide(stats::aggregate(rate ~ k + se + u, F, max), c("u", "k"), "se")
  say("min_p of several relations (arm G)")
  wide(stats::aggregate(rate ~ k + se + R, G, max), c("R", "k"), "se")
  k1 <- from(F$k, F$rate)
  k2 <- max(k1, from(G$k, G$rate))
  say("p-value printed:", if (k1 <= 10) paste("from", k1, "sources on") else "no", "; enters min_p:",
      if (k2 <= 10) paste("from", k2, "sources on") else "no")

  say("\nRULE 4. Effects that are not normal,", method)
  E <- arm("E")
  E <- E[E$method == method, ]
  wide(stats::aggregate(rate ~ shape + s + k, E, max), c("shape", "s"), "k")
  top <- E[E$shape != "t3", ]
  top <- top[which.max(top$rate), ]
  say("Largest:", top$rate, "with", top$shape, ", k =", top$k, ", SE", top$s, ", tau", top$tau, "; cells not within the limit:",
      sum(E$verdict[E$shape != "t3"] != "within"), "of", sum(E$shape != "t3"))

  say("\nGATES")
  test <- function(rate, p, side) min(vapply(seq_along(rate), function(i)
    stats::binom.test(round(rate[i] * N), N, p[i], alternative = side)$p.value, 0))
  gate <- function(ok) if (ok) "pass" else "FAIL"
  tm <- all[(all$method == "t_mean" & (all$arm %in% c("A", "B") | all$shape %in% "t3")) |
              (all$arm == "C" & method == "t_mean"), ]
  eq <- tm[tm$arm == "A" & tm$se %in% "equal", ]
  g1 <- c(test(tm$rate, rep(.05, nrow(tm)), "greater"), test(eq$rate, rep(.05, nrow(eq)), "two.sided"))
  say("1. Level of t_mean, largest rate", max(tm$rate), "in", nrow(tm), "cells; smallest p", format(g1[1L], digits = 3),
      "; equal SEs", format(g1[2L], digits = 3), gate(all(g1 >= 1e-5)))
  d <- D[D$se == "equal" & D$method == "t_mean", ]
  crit <- stats::qt(.975, d$k - 1)
  ncp <- .10 / sqrt((d$tau^2 + .01) / d$k)
  g2 <- test(d$rate, stats::pt(-crit, d$k - 1, ncp) + stats::pt(crit, d$k - 1, ncp, lower.tail = FALSE), "two.sided")
  say("2. Power of the noncentral t test, smallest p", format(g2, digits = 3), gate(g2 >= 1e-5))
  f <- arm("F")
  f <- f[f$se == "equal" & f$method == "t_mean", ]
  exact <- vapply(seq_len(nrow(f)), function(i) {
    df <- f$k[i] - 1
    r <- (f$tau[i]^2 + .01) / f$k[i]
    r <- r / (f$u[i]^2 + r)
    stats::integrate(function(S) 2 * stats::pnorm(stats::qt(.025, df) * sqrt(1 - r + r * S)) * stats::dchisq(S * df, df) * df,
                     0, Inf, rel.tol = 1e-9, subdivisions = 2000L)$value
  }, 0)
  g3 <- test(f$rate, exact, "two.sided")
  say("3. Level with a stated SD from the integral (", round(min(exact), 4), "to", round(max(exact), 4), "), smallest p",
      format(g3, digits = 3), gate(g3 >= 1e-5))
  suppressPackageStartupMessages(pkgload::load_all(".", quiet = TRUE))
  set.seed(18)
  off <- vapply(1:200, function(i) {
    k <- sample(3:30, 1L)
    v <- stats::runif(k, .03, .3)^2
    y <- stats::rnorm(k, .05, sqrt(v + sample(c(0, .1, .25), 1L)^2))
    e <- matrix(y, 1L)
    t <- pm18(e, v)
    own <- tau2_estimate(y, v, "PM")
    w <- 1 / (v + t)
    # cr2 from its definition: A_j = (variance of residual j under the model)^(-1/2), up to the model SD
    B <- diag(k) - matrix(1, k) %*% (w / sum(w))
    O <- B %*% diag(1 / w) %*% t(B)
    g <- w / sum(w) * sqrt((1 / w) / diag(O))
    q <- diag(g^2)
    V <- sum(g^2 * (B %*% y)^2)
    df <- sum(diag(q %*% O))^2 / sum(diag(q %*% O %*% q %*% O))
    c(abs(t - own), abs(parts18(e, v, t)$M - re_mean(y, v, sqrt(own))[["mu"]]),
      max(abs(test18(e, v, "t_mean") - stats::t.test(y)$p.value),
          abs(test18(e, v, "t_z") - stats::t.test(y / sqrt(v + t))$p.value),
          abs(test18(e, v, "cr2") - 2 * stats::pt(-abs(sum(w * y) / sum(w)) / sqrt(V), df)),
          abs(test18(e, v, "kh_pm") - summary(stats::lm(y ~ 1, weights = w))$coefficients[1L, 4L])))
  }, numeric(3))
  g4 <- apply(off, 1L, max)
  say("4. Largest differences: tau^2", format(g4[1L], digits = 3), "mean", format(g4[2L], digits = 3), "p",
      format(g4[3L], digits = 3), gate(all(g4 <= c(1e-5, 1e-5, 1e-8))))
  say("5. Missing values:", sum(all$missing), gate(sum(all$missing) == 0))
  say("\nMinutes:", round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1))
  writeLines(out, file.path(OUT, "verdict.txt"))
  parallel::stopCluster(cl)
}
