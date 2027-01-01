# sim19: a test of drift that keeps its level. See protocol.md.
# From the top folder of the repository:
#   Rscript studies/sim19-trend-sources/run.R [programs per cell] [workers] [output folder] [programs in arm E]
# Defaults: 10000, 6, studies/sim19-trend-sources/report, 5 times the first
args <- commandArgs(TRUE)
N <- if (length(args) > 0L) as.integer(args[1L]) else 10000L
WORKERS <- if (length(args) > 1L) as.integer(args[2L]) else 6L
OUT <- if (length(args) > 2L) args[3L] else "studies/sim19-trend-sources/report"
N_E <- if (length(args) > 3L) as.integer(args[4L]) else 5L * N
LIMIT <- .075
RELATIONS <- 12L  # the second cut-off is .05 / 12
FIXED <- c("pairs", "ols", "hc2", "hc2_df4", "hc3")
SIMULATED <- c("now", "now_means", "wls_cr2", "perm", "rank")
SCREENED <- c("perm", "rank")  # slow, so in arms A and D only; not to be chosen

# ------------------------------------------- tests with weights fixed by design

# Each of these tests is t^2 = (l'y)^2 / y'Ky with `df` degrees of freedom:
# x has the years of the sources, se the SEs of their means (only for ties and
# for `scale`). `how` and `scale` are other ways to pair, see others19().
form19 <- function(x, type, se = numeric(length(x)), how = "halves", scale = "none") {
  n <- length(x)
  if (type == "pairs") {
    C <- pairs19(x, se, how)
    C <- C * switch(scale, none = 1, years = as.vector(C %*% x),
                    se = 1 / sqrt(as.vector(C^2 %*% se^2) + 2 * stats::median(se)^2))
    m <- nrow(C)
    if (m < 2L) return(list(df = NA_real_))
    l <- colMeans(C)
    return(list(l = l, K = crossprod(C - rep(l, each = m)) / (m - 1) / m, df = m - 1))
  }
  d <- x - mean(x)
  l <- d / sum(d^2)
  M <- diag(n) - 1 / n - outer(d, l)
  if (type == "ols") return(list(l = l, K = M / (n - 2) / sum(d^2), df = n - 2))
  if (type == "hc3") return(list(l = l, K = M %*% (l^2 / diag(M)^2 * M), df = n - 2))
  a <- l^2 / diag(M)
  G <- sqrt(a) * t(sqrt(a) * M)
  df <- sum(diag(G))^2 / sum(G^2)
  list(l = l, K = M %*% (a * M), df = if (type == "hc2_df4" && df < 4) NA_real_ else df)
}
# One row per pair: -1 for the early source, 1 for the late one. Sorted by
# year (ties: by SE), source i is paired with source i of the later half.
pairs19 <- function(x, se = numeric(length(x)), how = "halves") {
  n <- length(x)
  m <- if (how == "thirds") round(n / 3) else n %/% 2L
  o <- order(x, se)
  early <- o[seq_len(m)]
  late <- o[n - m + seq_len(m)]
  if (how == "ends") late <- rev(late)
  C <- matrix(0, m, n)
  C[cbind(seq_len(m), early)] <- -1
  C[cbind(seq_len(m), late)] <- 1
  C[x[late] > x[early], , drop = FALSE]
}
p_fixed19 <- function(y, f) {
  if (is.na(f$df)) return(rep(1, nrow(y)))  # not tested
  2 * stats::pt(-abs(as.vector(y %*% f$l)) / sqrt(rowSums((y %*% f$K) * y)), f$df)
}
# P(sum of lambda_r (z_r + delta_r)^2 > 0) by Imhof (1961), as an integral over
# the logarithm of u (trapezoid rule).
STEP <- .15
LOG_U <- seq(-25, 35, by = STEP)
imhof19 <- function(lambda, delta) {
  big <- max(abs(lambda))
  keep <- abs(lambda) > 1e-14 * big
  L <- outer(exp(LOG_U), lambda[keep] / big)
  d2 <- delta[keep]^2
  angle <- (rowSums(atan(L)) + as.vector((L / (1 + L^2)) %*% d2)) / 2
  size <- rowSums(log1p(L^2)) / 4 + as.vector((L^2 / (1 + L^2)) %*% d2) / 2
  .5 + sum(sin(angle) * exp(-size)) * STEP / pi
}
# The exact share of programs with p < alpha: independent normal source means
# with SDs `sd` and expectations `mu`
exact19 <- function(f, sd, alpha = .05, mu = numeric(length(sd))) {
  if (is.na(f$df)) return(0)
  Q <- outer(f$l, f$l) - stats::qt(1 - alpha / 2, f$df)^2 * f$K
  e <- eigen(sd * t(sd * Q), symmetric = TRUE)
  imhof19(e$values, as.vector(crossprod(e$vectors, mu / sd)))
}

# -------------------------------------------------- tests that need simulation

wls19 <- function(y, x, v, t2) {
  w <- 1 / outer(t2, v, `+`)
  W <- rowSums(w)
  D <- outer(-as.vector(w %*% x) / W, x, `+`)
  S <- rowSums(w * D^2)
  slope <- rowSums(w * D * y) / S
  e <- y - rowSums(w * y) / W - slope * D
  list(w = w, W = W, D = D, S = S, slope = slope, e = e)
}
# tau^2 by Paule and Mandel, by bisection
pm19 <- function(y, v) {
  k <- ncol(y)
  rss <- function(t2) {
    w <- 1 / outer(t2, v, `+`)
    rowSums(w * (y - rowSums(w * y) / rowSums(w))^2)
  }
  lo <- numeric(nrow(y))
  hi <- rowSums((y - rowMeans(y))^2) / (k - 1)
  none <- rss(lo) <= k - 1
  for (i in 1:30) {
    mid <- (lo + hi) / 2
    up <- rss(mid) > k - 1
    lo <- ifelse(up, mid, lo)
    hi <- ifelse(up, hi, mid)
  }
  ifelse(none, 0, (lo + hi) / 2)
}
# The test of check_trend_table()
p_now19 <- function(y, x, v, t2 = pm19(y, v)) {
  s <- wls19(y, x, v, t2)
  k <- ncol(y)
  2 * stats::pt(-abs(s$slope) / sqrt(rowSums(s$w * s$e^2) / (k - 2) / s$S), k - 2)
}
# The same slope with the CR2 variance (a source is a cluster) and the df of
# Satterthwaite, both for the working variances 1 / w. `parts` has one result of
# wls19() per relation; with several, the relations have their own intercepts,
# their own sources and one common slope.
p_cr2_19 <- function(parts) {
  add <- function(f) Reduce(`+`, lapply(parts, f))
  S <- add(function(s) s$S)
  slope <- add(function(s) s$slope * s$S) / S
  parts <- lapply(parts, function(s) {
    lever <- 1 / s$W + s$D^2 / S
    rest <- pmax(1 - s$w * lever, 1e-12)
    a <- (s$w * s$D / S)^2 / rest
    list(V = rowSums(a * (s$e + (s$slope - slope) * s$D)^2), trace = rowSums(a * rest / s$w),
         own = rowSums(a^2 / s$w^2 - 2 * a^2 / s$w * lever) + rowSums(a)^2 / s$W^2 + 2 * rowSums(a * s$D)^2 / s$W / S,
         cross = rowSums(a * s$D^2) / S)
  })
  # G = sqrt(a_i a_j) ((i == j) / w_i - (same relation) / W - D_i D_j / S)
  df <- add(function(s) s$trace)^2 / (add(function(s) s$own) + add(function(s) s$cross)^2)
  2 * stats::pt(-abs(slope) / sqrt(add(function(s) s$V)), df)
}
p_wls_cr2_19 <- function(y, x, v, t2 = pm19(y, v)) p_cr2_19(list(wls19(y, x, v, t2)))
# Permutation tests of the years: of the OLS slope, and of the ranks (Spearman)
p_perm19 <- function(y, x, draws = 499L) {
  X <- vapply(seq_len(draws), function(i) sample(x), x) - mean(x)
  out <- numeric(nrow(y))
  for (i in split(seq_len(nrow(y)), (seq_len(nrow(y)) - 1L) %/% 2500L)) {
    z <- y[i, , drop = FALSE]
    z <- z - rowMeans(z)
    own <- abs(as.vector(z %*% (x - mean(x))))
    out[i] <- (1 + rowSums(abs(z %*% X) >= own * (1 - 1e-9))) / (draws + 1)
  }
  out
}
ranks19 <- function(y) {
  y[order(row(y), y)] <- rep(seq_len(ncol(y)), nrow(y))
  y
}
p_simulated19 <- function(y, x, v, permute = TRUE) {
  t2 <- pm19(y, v)
  now <- p_now19(y, x, v, t2)
  p <- cbind(now = now, now_means = now, wls_cr2 = p_wls_cr2_19(y, x, v, t2))
  if (permute) cbind(p, perm = p_perm19(y, x), rank = p_perm19(ranks19(y), rank(x))) else p
}

# ----------------------------------------------------------------- the data

# Years of n sources, in decades; the program covers 20 years
years19 <- function(layout, n) {
  2 * switch(layout, even = seq(0, 1, length.out = n),
             shared = sort(rep_len(seq(0, 1, length.out = max(3, ceiling(n / 4))), n)),
             growth = seq(0, 1, length.out = n)^(1 / 3),
             founder = c(0, seq(.75, 1, length.out = n - 1L)))
}
# `large` is the SE of the imprecise sources in arm P
se19 <- function(pattern, n, large = NA) {
  wide <- exp(seq(log(.03), log(.30), length.out = n))
  q <- ceiling(n / 4)
  precise <- switch(pattern, quarters = c(q, n + 1 - q), second_last = c(2, n), first = 1)
  if (length(precise)) return(replace(rep(large, n), precise, .02))
  # uneven: mixed by multiples of the golden ratio, so that SE and time are unrelated
  switch(pattern, equal = rep(.10, n), uneven = wide[order((seq_len(n) * (sqrt(5) - 1) / 2) %% 1)],
         later_small = wide, later_large = rev(wide),
         precise_first = c(.02, rep(.15, n - 1L)), precise_last = c(rep(.15, n - 1L), .02),
         vague_first = c(.50, rep(.10, n - 1L)),
         ends = ifelse(abs(seq_len(n) - (n + 1) / 2) > n / 4, .30, .03))
}
normal19 <- function(n, k) matrix(stats::rnorm(n * k), n)
times <- function(y, sd) y * rep(sd, each = nrow(y))
plus <- function(y, mu) y + rep(mu, each = nrow(y))
# Effects with mean 0 and SD 1
shape19 <- function(shape, n, k) {
  x <- switch(shape, t3 = stats::rt(n * k, 3) / sqrt(3), skew2 = stats::rexp(n * k) - 1,
              few = (stats::rnorm(n * k) + 3 * stats::rbinom(n * k, 1L, .1) - .3) / sqrt(1 + 9 * .09))
  matrix(x, n)
}
# Number of estimates of each source in arm B
count19 <- function(order, n) {
  m <- rep_len(c(1, 1, 1, 2, 5), n)
  switch(order, mixed = m, later_more = sort(m), later_fewer = rev(sort(m)))
}
# A random design: 3 to n years, bunched early or late, SEs from .01 to .50
# that may grow or shrink with time, and tau from 0 to .25
random19 <- function(n) {
  years <- sort(stats::runif(sample(3:n, 1L))^exp(stats::runif(1L, -1.5, 1.5)))
  x <- 2 * sort(c(years, sample(years, n - length(years), TRUE)))
  u <- stats::runif(1L, -1, 1)
  place <- rank(u * rank(x) + (1 - abs(u)) * n * stats::runif(n))
  se <- sort(exp(stats::runif(n, log(.01), log(.50))))[place]
  list(x = x, se = se, tau = sample(c(0, stats::runif(1L, 0, .25)), 1L, prob = c(.2, .8)))
}

cells19 <- function() {
  g <- function(arm, ...) cbind(arm = arm, expand.grid(..., stringsAsFactors = FALSE), stringsAsFactors = FALSE)
  years <- c("even", "shared", "growth", "founder")
  all <- list(
    g("A", n = c(4, 6, 8, 10, 15, 20, 40), years = years, tau = c(0, .05, .15),
      se = c("equal", "uneven", "later_small", "later_large", "precise_first", "precise_last", "vague_first", "ends")),
    g("B", n = c(6, 10, 20, 40), years = c("even", "shared", "founder"), tau = c(.05, .15),
      se = c("equal", "uneven", "later_large"), order = c("mixed", "later_more", "later_fewer"),
      correlated = c("no", "effects", "both")),
    subset(g("P", n = c(6, 10, 20, 40), years = c("even", "shared"), tau = c(.05, .10),
             se = c("quarters", "second_last", "first"), large = c(.15, .30)), se != "first" | large == .30),
    g("R", n = c(6, 10, 20, 40), design = 1:50),
    g("D", n = c(10, 15, 20, 40), years = years, tau = c(.05, .15),
      se = c("equal", "uneven", "later_large", "precise_last")),
    g("E", n = c(10, 20, 40), years = c("even", "founder"), tau = c(.10, .25), se = c("equal", "later_large"),
      shape = c("t3", "skew2", "few")),
    g("J", n = c(10, 20), years = "even", tau = c(.05, .15), se = "uneven", R = c(3, 6, 12), shared = c(FALSE, TRUE),
      drift = c("none", "all", "half", "mixed", "one")))
  names <- unique(unlist(lapply(all, names)))
  out <- do.call(rbind, lapply(all, function(x) {
    x[setdiff(names, names(x))] <- NA
    x[names]
  }))
  out$id <- seq_len(nrow(out))
  out$programs <- ifelse(out$arm == "E", N_E, N)
  out
}

# Rates of one cell: the share with p < .05 (`rate`), the share with p < .05/12
# (`rate12`), the exact values where there are some, and missing values
cell19 <- function(c, n = c$programs) {
  set.seed(19000L + c$id)
  k <- c$n
  design <- if (c$arm == "R") random19(k) else list(x = years19(c$years, k), se = se19(c$se, k, c$large), tau = c$tau)
  x <- design$x
  se <- design$se
  c$tau <- design$tau
  rates <- function(p) data.frame(method = colnames(p), rate = colMeans(p < .05), rate12 = colMeans(p < .05 / RELATIONS),
                                  exact = NA_real_, exact12 = NA_real_, missing = colSums(is.na(p)), row.names = NULL)
  if (c$arm == "J") return(rates(joint19(c, x, n)))
  mu <- if (c$arm == "D") .10 * x else numeric(k)
  if (c$arm == "B") {
    m <- count19(c$order, k)
    row <- rep(seq_len(k), m)
    rho <- if (c$correlated == "no") 0 else .9    # of the true effects in a source
    rho_e <- if (c$correlated == "both") .5 else 0  # of its sampling errors
    shared <- c$tau^2 * rho + se^2 * rho_e
    own <- c$tau^2 * (1 - rho) + se^2 * (1 - rho_e)
    sd <- sqrt(shared + own / m)
    rows <- times(normal19(n, k), sqrt(shared))[, row] + times(normal19(n, length(row)), sqrt(own)[row])
    y <- t(rowsum(t(rows), row) / m)
    v <- se^2 / m  # what a user knows: the SEs, not their correlation
  } else {
    v <- se^2
    sd <- sqrt(c$tau^2 + v)
    y <- if (c$arm == "E") c$tau * shape19(c$shape, n, k) + times(normal19(n, k), se) else plus(times(normal19(n, k), sd), mu)
  }
  forms <- lapply(stats::setNames(FIXED, FIXED), function(t) form19(x, t, sqrt(v)))
  p <- cbind(vapply(forms, function(f) p_fixed19(y, f), numeric(n)), p_simulated19(y, x, v, c$arm %in% c("A", "D")))
  if (c$arm == "B") p[, "now"] <- p_now19(rows, x[row], se[row]^2)
  out <- rates(p)
  if (c$arm != "E") {
    out$exact[seq_along(FIXED)] <- vapply(forms, exact19, 0, sd = sd, mu = mu)
    out$exact12[seq_along(FIXED)] <- vapply(forms, exact19, 0, sd = sd, mu = mu, alpha = .05 / RELATIONS)
  }
  out
}
# Several relations. min_p: the smallest p times R. common: one slope for all
# relations. both: min_p and common, each at half the level. Each with `pairs`
# and with `wls_cr2`. Where the relations share their sources, `common` takes the
# mean of each source over the relations; otherwise it uses all pairs, or one
# regression with an intercept for each relation.
joint19 <- function(c, x, n) {
  R <- c$R
  s <- se19(c$se, c$n)
  slope <- switch(c$drift, none = numeric(R), all = rep(.10, R), half = .10 * (seq_len(R) <= R / 2),
                  mixed = .10 * (-1)^seq_len(R), one = c(.20, numeric(R - 1L)))
  link <- if (c$shared) sqrt(.5) else 0
  effect <- normal19(n, c$n)
  error <- normal19(n, c$n)
  y <- lapply(seq_len(R), function(r)
    plus(c$tau * (link * effect + sqrt(1 - link^2) * normal19(n, c$n)) +
           times(link * error + sqrt(1 - link^2) * normal19(n, c$n), s), slope[r] * x))
  average <- if (c$shared) Reduce(`+`, y) / R
  C <- t(pairs19(x, s))
  t_test <- function(d) {
    m <- rowMeans(d)
    2 * stats::pt(-abs(m) / sqrt(rowSums((d - m)^2) / (ncol(d) - 1) / ncol(d)), ncol(d) - 1)
  }
  fits <- lapply(y, function(z) wls19(z, x, s^2, pm19(z, s^2)))
  out <- function(p, common, name) {
    min_p <- pmin(1, R * do.call(pmin, p))
    p <- cbind(min_p, common, pmin(1, 2 * pmin(min_p, common)))
    colnames(p) <- paste0(name, c("_min", "_common", "_both"))
    p
  }
  cbind(out(lapply(y, function(z) t_test(z %*% C)),
            t_test(if (c$shared) average %*% C else do.call(cbind, lapply(y, `%*%`, C))), "pairs"),
        out(lapply(fits, function(f) p_cr2_19(list(f))),
            if (c$shared) p_wls_cr2_19(average, x, s^2 / R) else p_cr2_19(fits), "wls_cr2"))
}
# Mean exact power over the cells of arm D for other ways to pair: the early half
# in turn with the late half, first with last, first with last third; differences
# as they are, times their distance in years, or divided by an SD from the SEs
# (tau set to the median SE). All are fixed by design, so the proof covers them.
others19 <- function(D) {
  o <- expand.grid(how = c("halves", "ends", "thirds"), scale = c("none", "years", "se"), stringsAsFactors = FALSE)
  o$power <- mapply(function(how, scale) mean(mapply(function(n, years, tau, se) {
    x <- years19(years, n)
    s <- se19(se, n)
    exact19(form19(x, "pairs", s, how, scale), sqrt(s^2 + tau^2), mu = .10 * x)
  }, D$n, D$years, D$tau, D$se)), o$how, o$scale)
  o
}
# The largest exact level over SDs of 1 or `ratio`, by changing one source at a
# time from six starts. A search, so a lower bound of the maximum.
worst19 <- function(c, ratio = 10) {
  x <- years19(c$years, c$n)
  f <- form19(x, c$method)
  n <- c$n
  set.seed(1900L + c$id)
  ends <- abs(seq_len(n) - (n + 1) / 2) > n / 4
  starts <- c(list(seq_len(n) == 1L, seq_len(n) == n, ends), lapply(1:3, function(i) stats::runif(n) < .5))
  max(vapply(starts, function(high) {
    level <- function(h) exact19(f, ifelse(h, ratio, 1))
    best <- level(high)
    repeat {
      before <- best
      for (i in seq_len(n)) {
        try <- replace(high, i, !high[i])
        new <- level(try)
        if (new > best + 1e-9) {
          high <- try
          best <- new
        }
      }
      if (best <= before + 1e-9) return(best)
    }
  }, 0))
}

# --------------------------------------------------------------------- run

if (!exists("SIM19_FUNCTIONS_ONLY")) {
  started <- Sys.time()
  dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
  cells <- cells19()
  cl <- parallel::makePSOCKcluster(WORKERS)
  me <- normalizePath("studies/sim19-trend-sources/run.R")
  invisible(parallel::clusterCall(cl, function(f) {
    assign("SIM19_FUNCTIONS_ONLY", TRUE, envir = globalenv())
    sys.source(f, envir = globalenv())
  }, me))
  each <- function(x, f, ...) parallel::parLapplyLB(cl, lapply(seq_len(nrow(x)), function(i) x[i, ]), f, ..., chunk.size = 1L)
  # long cells first, so that the workers finish together
  long <- order(-cells$programs * cells$n * ifelse(cells$arm == "J", cells$R, 3))
  res <- each(cells[long, ], function(c) cell19(c))
  all <- do.call(rbind, Map(function(i, r) data.frame(cells[i, ], r, row.names = NULL), long, res))
  all <- all[order(all$id), ]
  # The figure that counts is exact where it can be. `program` is the chance that
  # one or more of 12 independent relations pass .05 / 12.
  known <- !is.na(all$exact)
  p1 <- ifelse(known, all$exact, all$rate)
  p12 <- ifelse(known, all$exact12, all$rate12)
  all$level <- p1
  all$program <- 1 - (1 - p12)^RELATIONS
  all$level_se <- ifelse(known, 0, sqrt(p1 * (1 - p1) / all$programs))
  all$program_se <- ifelse(known, 0, RELATIONS * (1 - p12)^(RELATIONS - 1) * sqrt(p12 * (1 - p12) / all$programs))
  verdict <- function(rate, se) ifelse(rate + 2 * se <= LIMIT, "within", ifelse(rate - 2 * se > LIMIT, "above", "not settled"))
  one <- verdict(all$level, all$level_se)
  many <- verdict(all$program, all$program_se)
  # strict: both rates must be within. Outside arm E a simulated rate at .05 / 12
  # is too rough for that, so rules 1 and 2 use `verdict`: there it counts against
  # a test only when it is above. Rule 4 uses `strict`.
  J <- all$arm == "J"  # judged by one rate, already for several relations
  all$verdict <- ifelse(!J & many == "above", "above", one)
  all$strict <- ifelse(J | all$verdict == "above" | many == "within", all$verdict, "not settled")
  none <- all$arm == "D" | !all$drift %in% c(NA, "none")
  all$verdict[none] <- all$strict[none] <- NA
  shown <- all
  for (i in c("rate12", "exact", "exact12", "level", "program", "level_se", "program_se")) shown[[i]] <- signif(shown[[i]], 5)
  utils::write.csv(shown, file.path(OUT, "rates.csv"), row.names = FALSE, na = "")

  out <- character()
  say <- function(...) {
    out <<- c(out, paste(...))
    cat(..., "\n")
  }
  wide <- function(x, value, by, f) {
    a <- tapply(x[[value]], c(x[by], list(factor(x$method, unique(x$method)))), f)
    d <- as.data.frame.table(a, stringsAsFactors = FALSE, responseName = "v")
    d <- stats::reshape(d, idvar = by, timevar = setdiff(names(d), c(by, "v")), direction = "wide")
    names(d) <- sub("^v\\.", "", names(d))
    num <- setdiff(names(d), by)
    d[num] <- lapply(d[num], function(z) sprintf("%.3f", z))
    for (l in utils::capture.output(print(d, row.names = FALSE))) say(l)
  }
  arm <- function(a) all[all$arm %in% a, ]
  say("sim19,", N, "programs per cell,", N_E, "in arm E,", nrow(cells), "cells")

  A <- arm("A")
  B <- arm("B")
  say("\nRULE 1. The present test, one estimate per source, 10 or more sources (arms A, P and R)")
  Z <- arm("R")
  P <- arm("P")
  now <- rbind(A, P, Z)
  now <- now[now$method == "now" & now$n >= 10, ]
  say("Cells above the limit:", sum(now$verdict == "above"), "of", nrow(now), "; largest rate, one relation",
      round(max(now$level), 3), "; 12 relations", round(max(now$program), 3))
  now$se[now$arm == "R"] <- "random"
  now$se[now$arm == "P"] <- paste(now$se, sprintf("%.2f", now$large))[now$arm == "P"]
  say("Largest rate by SE pattern and number of sources, one relation")
  wide(transform(now, method = paste0("n", n)), "level", "se", max)
  say("The same, 12 relations")
  wide(transform(now, method = paste0("n", n)), "program", "se", max)
  keeps <- all(now$verdict == "within")
  say("The present test may warn with one estimate per source:", if (keeps) "yes" else "no")

  say("\nRULE 2. Which test")
  say("Largest rate without drift by number of sources, one relation (arms A, B, P and R)")
  AB <- rbind(A, B, P, Z)
  wide(AB, "level", "n", max)
  say("The same, 12 relations")
  wide(AB, "program", "n", max)
  say("By SE pattern (arm A, 10 or more sources), one relation")
  wide(A[A$n >= 10, ], "level", "se", max)
  say("By years (arm A, 10 or more sources), one relation")
  wide(A[A$n >= 10, ], "level", "years", max)
  say("Several estimates per source (arm B, 10 or more sources), one relation")
  wide(B[B$n >= 10, ], "level", "order", max)
  say("One or two precise sources (arm P, SE of the others .15 or .30), one relation")
  P$se <- paste(P$se, sprintf("%.2f", P$large))
  wide(P, "level", "se", max)
  say("The same, mean rate")
  wide(P, "level", "se", mean)
  say("Largest rate, 12 relations")
  wide(P, "program", "se", max)
  say("Random designs (arm R), one relation")
  wide(Z, "level", "n", max)
  say("Mean rate by number of sources (arms A, B, P and R), one relation")
  wide(AB, "level", "n", mean)
  say("Largest exact level that the search found for SDs of 1 or 10 (arm W)")
  W <- expand.grid(n = c(6, 10, 20), years = c("even", "shared", "growth", "founder"), method = c("pairs", "ols", "hc2"),
                   stringsAsFactors = FALSE)
  W$id <- seq_len(nrow(W))
  W$level <- unlist(each(W, function(c) worst19(c)))
  wide(W, "level", c("years", "n"), max)
  n0 <- vapply(c(FIXED, SIMULATED), function(m) {
    x <- AB[AB$method == m, ]
    bad <- max(x$n[x$verdict != "within"], 0)
    ok <- x$n[x$n > bad]
    if (length(ok)) min(ok) else Inf
  }, 0)
  D <- arm("D")
  power <- tapply(D$level, D$method, mean)[names(n0)]
  say("Mean power by number of sources, drift .10 per decade (arm D)")
  wide(D, "level", "n", mean)
  say("By years")
  wide(D, "level", "years", mean)
  say("By SE pattern")
  wide(D, "level", "se", mean)
  for (m in names(n0)) {
    v <- AB$verdict[AB$method == m]
    say(sprintf("%-10s within the limit from %4s sources (of %d cells %d above, %d not settled); mean power %.3f", m, n0[[m]],
                length(v), sum(v == "above"), sum(v == "not settled"), power[[m]]))
  }
  ready <- setdiff(names(n0)[n0 <= 10 & power > power[["pairs"]] + .05], c("pairs", SCREENED))
  chosen <- if (length(ready)) ready[which.max(power[ready])] else "pairs"
  say("Chosen:", chosen)
  say("Other ways to pair, mean exact power over arm D")
  for (l in utils::capture.output(print(stats::xtabs(round(power, 3) ~ how + scale, others19(unique(D[c("n", "years", "tau", "se")])))))) say(l)

  say("\nRULE 3. From how many sources on")
  # With equal SEs all weights are equal: wls_cr2 is then hc2, now_means is ols
  equal <- switch(chosen, wls_cr2 = "hc2", now = , now_means = , perm = , rank = "ols", chosen)
  power19 <- function(x, alpha = .05) exact19(form19(x, equal), rep(1, length(x)), alpha, 3 * x)
  size <- 4:20
  need <- vapply(size, function(n) power19(seq(0, 1, length.out = n)), 0)
  say("Power for a drift of 3 SDs from the first to the last source (equal SDs, even years):")
  say(paste0(size, ": ", sprintf("%.2f", need), collapse = ", "))
  good <- vapply(size, function(n) all(need[size >= n] >= .5), NA)
  # a test without a proof was tried from 10 sources on in every arm, not below
  from <- max(size[good][1L], n0[[chosen]], if (chosen != "pairs") 10)
  say("From", from, "sources on", if (chosen == "pairs") paste("with even years, that is from", from %/% 2, "usable pairs on"))
  say("The same power at the cut-off of the warning, .05/R:")
  lopsided <- c(0, 1, 2, rep(3, 7)) / 3
  few <- function(x) paste(sprintf("%.2f", vapply(c(1, 3, 6, 12), function(R) power19(x, .05 / R), 0)), collapse = ", ")
  for (n in c(10, 15, 20, 40)) say(n, "sources, R = 1, 3, 6, 12:", few(seq(0, 1, length.out = n)))
  say("10 sources, 7 of them in the last of 4 years:", few(lopsided))

  say("\nRULE 4. May it warn")
  E <- arm("E")
  say("Largest rate with effects that are not normal (arm E), one relation")
  wide(E, "level", "shape", max)
  say("12 relations")
  wide(E, "program", "shape", max)
  e <- E[E$method == chosen & E$n >= from, ]
  a <- AB[AB$method == chosen & AB$n >= from, ]
  warn <- all(e$strict == "within") && all(a$strict == "within")
  say("Cells within the limit for one and for 12 relations: arm E", sum(e$strict == "within"), "of", nrow(e),
      "; arms A, B, P and R", sum(a$strict == "within"), "of", nrow(a), "; the finding is",
      if (warn) "a warning below .05/R" else "at most a note")

  say("\nRULE 5. A joint test of a common direction, added to the test of each relation")
  J <- arm("J")
  say("Largest rate without drift")
  wide(J[J$drift == "none", ], "level", "shared", max)
  J1 <- J[J$drift != "none", ]
  say("Mean power by kind of drift")
  wide(J1, "level", "drift", mean)
  say("By number of relations")
  wide(J1, "level", "R", mean)
  family <- if (chosen == "wls_cr2") "wls_cr2" else "pairs"
  name <- paste0(family, c("_min", "_both"))
  gain <- diff(tapply(J1$level, J1$method, mean)[name])
  holds <- all(J$verdict[J$drift == "none" & J$method == name[2L]] == "within")
  say("With", family, ": mean power of `both` minus that of `min`:", sprintf("%.3f", gain), "; `both` within the limit:", holds,
      "; added:", if (holds && gain > .05) "yes" else "no")

  say("\nGATES")
  gate <- function(ok) if (isTRUE(ok)) "pass" else "FAIL"
  fine <- function(hits, p, side = "two.sided") min(vapply(seq_along(hits), function(i)
    stats::binom.test(hits[i], N, min(max(p[i], 0), 1), alternative = side)$p.value, 0))
  X <- AB[AB$method == "pairs", ]
  top <- max(X$exact, X$exact12 * RELATIONS, W$level[W$method == "pairs"])
  free <- J$rate[J$drift == "none" & grepl("pairs", J$method)]
  free <- fine(round(N * free), rep(.05, length(free)), "greater")
  say("1. Largest exact level of pairs:", format(top, digits = 8), "; its joint tests without drift, smallest p",
      format(free, digits = 3), gate(top <= .05 + 1e-7 && free >= 1e-5))
  X <- all[known, ]
  g2 <- fine(round(N * X$rate), X$exact)
  say("2. Simulation against the exact values,", nrow(X), "rates, smallest p", format(g2, digits = 3), gate(g2 >= 1e-7))
  x <- D[D$method == "ols" & D$se == "equal", ]
  t_power <- mapply(function(n, y, tau) {
    d <- years19(y, n)
    ncp <- .10 * sqrt(sum((d - mean(d))^2) / (tau^2 + .01))
    crit <- stats::qt(.975, n - 2)
    stats::pt(-crit, n - 2, ncp) + stats::pt(crit, n - 2, ncp, lower.tail = FALSE)
  }, x$n, x$years, x$tau)
  g3 <- max(abs(t_power - x$exact), abs(A$exact[A$se == "equal" & A$method == "ols"] - .05))
  say("3. Exact values of ols with equal SDs against the t distribution, largest difference", format(g3, digits = 3), gate(g3 < 1e-7))
  suppressPackageStartupMessages(pkgload::load_all(".", quiet = TRUE))
  # CR2 by matrices, clusters of one row, working variances 1 / w
  cr2 <- function(y, X, w) {
    B <- solve(crossprod(X, w * X), t(w * X))
    H <- X %*% B
    M <- diag(length(y)) - H
    a <- B[nrow(B), ]^2 / (1 - diag(H))
    G <- sqrt(a) * t(sqrt(a) * (M %*% (t(M) / w)))
    b <- sum(B[nrow(B), ] * y)
    2 * stats::pt(-abs(b) / sqrt(sum(a * (M %*% y)^2)), sum(diag(G))^2 / sum(G^2))
  }
  set.seed(19)
  stacked <- max(vapply(1:20, function(i) {
    k <- sample(6:12, 3L)
    r <- rep(1:3, k)
    x <- lapply(k, function(n) stats::runif(n, 0, 3))
    v <- lapply(k, function(n) stats::runif(n, .03, .3)^2)
    y <- lapply(k, function(n) matrix(stats::rnorm(n), 1L))
    fits <- Map(function(y, x, v) wls19(y, x, v, .01), y, x, v)
    abs(p_cr2_19(fits) - cr2(unlist(y), cbind(outer(r, 1:3, `==`) + 0, unlist(x)), 1 / (unlist(v) + .01)))
  }, 0))
  off <- vapply(1:200, function(i) {
    k <- sample(10:30, 1L)
    x <- c(1990, 2000, 2010, sample(1990:2020, k - 3L, TRUE))
    v <- stats::runif(k, .03, .3)^2
    y <- stats::rnorm(k, .2, sqrt(v + sample(c(0, .1, .25), 1L)^2))
    own <- check_trend_table(data.frame(relation = "r", source_id = seq_len(k), year = x, estimate = y, se = sqrt(v)), "PM", 5L, 10L)
    Y <- matrix(y, 1L)
    d <- (x - 2000) / 10
    t2 <- pm19(Y, v)
    C <- pairs19(d, sqrt(v))
    c(abs(t2 - own$tau_aux^2), abs(p_now19(Y, d, v) - own$trend_p),
      max(abs(p_wls_cr2_19(Y, d, v, t2) - cr2(y, cbind(1, d), 1 / (v + t2))),
          abs(p_fixed19(Y, form19(d, "hc2")) - cr2(y, cbind(1, d), rep(1, k))),
          abs(chk_cr2(y, seq_len(k))[["p"]] - cr2(y, matrix(1, k), rep(1, k)))),
      max(abs(p_fixed19(Y, form19(d, "pairs", sqrt(v))) - stats::t.test(as.vector(C %*% y))$p.value),
          abs(p_fixed19(Y, form19(d, "ols")) - summary(stats::lm(y ~ d))$coefficients[2L, 4L]),
          abs(nrow(C) - min(k %/% 2L, k - max(table(x))))))
  }, numeric(4))
  g4 <- apply(off, 1L, max)
  g4[3L] <- max(g4[3L], stacked)
  say("4. Largest differences: tau^2", format(g4[1L], digits = 3), "; p of the check", format(g4[2L], digits = 3), "; p with CR2",
      format(g4[3L], digits = 3), "; p of t.test() and lm(), number of pairs", format(g4[4L], digits = 3),
      gate(all(g4 <= c(1e-5, 1e-4, 1e-8, 1e-8))))
  say("5. Missing values:", sum(all$missing), gate(sum(all$missing) == 0))
  say("\nMinutes:", round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1))
  writeLines(out, file.path(OUT, "verdict.txt"))
  parallel::stopCluster(cl)
}
