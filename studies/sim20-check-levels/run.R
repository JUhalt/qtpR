# sim20: may icc_z and pit_commitment warn? See protocol.md.
# From the top folder of the repository:
#   Rscript studies/sim20-check-levels/run.R [programs per cell] [workers] [output folder]
# Defaults: 10000, 6, studies/sim20-check-levels/report
args <- commandArgs(TRUE)
N <- if (length(args) > 0L) as.integer(args[1L]) else 10000L
WORKERS <- if (length(args) > 1L) as.integer(args[2L]) else 6L
OUT <- if (length(args) > 2L) args[3L] else "studies/sim20-check-levels/report"
if (N < 10000L && length(args) < 3L) stop("A pilot needs an output folder of its own.")
LIMIT <- .075
LEFT <- .10          # no test if less than this share of the kernel is left after the slope
FEW <- 4000L         # at most so many programs per cell in arms C, N, D and Q (no level is decided there)
SLOW <- 500L         # at most so many programs per cell for arm B and, outside arm C, the F tests
FACTORS <- c(.5, 2 / 3, 1, 1.5, 2)   # supplied tau / true tau

# ------------------------------------------------------------------ layouts

# Rows of a program: relation, source, SE, whether the row is scored. Row 1 of
# a relation is the founding estimate. Sources: `across`, one row in every
# relation; `ring`, one row in each of 4 neighboring relations; `pairs`, two
# rows in every relation; `two`, rows 1 to 3 and the others; `own`, one row in
# all. k = NA: 2, 3, 4, 5 rows.
layout20 <- function(k, R, sources, se, scored = "founder") {
  size <- if (is.na(k)) rep(2:5, length.out = R) else rep(k, R)
  rel <- rep(seq_len(R), size)
  j <- sequence(size)
  slot <- switch(sources, pairs = (j + 1L) %/% 2L, two = 1L + (j > 3L), j)
  src <- switch(sources, across = , pairs = , two = slot, ring = paste(j, ((rel + j) %% R) %/% 4L), own = seq_along(j))
  top <- max(slot)
  s <- switch(se, equal = rep(.10, top), `one-se` = seq(.04, .12, length.out = top), precise = replace(rep(.15, top), 2L, .02),
              uneven = exp(seq(log(.03), log(.30), length.out = top)))
  # `uneven`: the SEs change places from relation to relation
  se <- if (se == "uneven") s[(slot + rel) %% top + 1L] else s[slot]
  src <- match(src, unique(src))
  keep <- if (scored == "all") rep(TRUE, length(j)) else slot > 1L
  # a relation with one scored row says nothing about sources
  list(rel = rel, src = src, se = se, keep = keep & stats::ave(keep + 0, rel, FUN = sum) > (scored == "founder"), R = R)
}
# Arm U. Row 1 of each relation is the founding estimate, row 2 belongs to one
# precise source that is in all relations. All other rows are the only ones of
# their source: 13 in relation 1, 3 of them precise, and 1, 2 or 3 elsewhere.
hub20 <- function(R) {
  size <- c(13L, rep(1:3, length.out = R - 1L)) + 2L
  rel <- rep(seq_len(R), size)
  j <- sequence(size)
  list(rel = rel, src = ifelse(j < 3L, j, 2L + cumsum(j > 2L)),
       se = ifelse(j == 2L | (rel == 1L & j %in% 3:5), .02, .10), keep = j > 1L, R = R)
}
# The rows, the scored rows and the estimated means and taus of the bundled sheet
tpb20 <- function() {
  f <- suppressWarnings(qtp(qtp_read("inst/extdata/tpb.csv"), commitment = "provided"))$rows
  scored <- f$included & !is.na(f$crps)
  use <- evidence_rows(f) & f$relation %in% f$relation[scored]
  f <- f[use, ]
  rel <- match(f$relation, unique(f$relation))
  tau <- vapply(split(seq_along(rel), rel), function(i) sqrt(tau2_estimate(f$estimate[i], f$se[i]^2, "PM")), 0)
  list(rel = rel, src = match(f$source_id, unique(f$source_id)), se = f$se, keep = scored[use], R = max(rel), tau = unname(tau))
}

# ---------------------------------------------------------------- the tests

# In all functions a column of y is a program and a row is an estimate.
# DerSimonian-Laird tau^2, one row per relation
dl20 <- function(y, L) {
  w <- 1 / L$se^2
  W <- rowsum(w, L$rel)[, 1L]
  Q <- rowsum(w * y^2, L$rel) - rowsum(w * y, L$rel)^2 / W
  pmax((Q - (tabulate(L$rel) - 1)) / (W - rowsum(w^2, L$rel)[, 1L] / W), 0)
}
# One tau^2 for the whole program: the mean over its relations
common20 <- function(t2) {
  t2[] <- rep(colMeans(t2), each = nrow(t2))
  t2
}
# Sums of the standardized residuals, one per relation and source (rows) and
# program: E of the residuals, O of the residuals of the SEs. u, v: their
# products and the squares of the latter, one sum per relation. q: the sum of
# all squared residuals.
sums20 <- function(y, t2, L) {
  i <- which(L$keep)
  rel <- L$rel[i]
  g <- match(rel, unique(rel))
  w <- 1 / sqrt(t2[rel, , drop = FALSE] + L$se[i]^2)
  size <- rowsum(w^2, g)
  res <- function(x) x - w * (rowsum(w * x, g) / size)[g, , drop = FALSE]
  r <- res(w * y[i, , drop = FALSE])
  one <- res(w * L$se[i])
  src <- match(L$src[i], unique(L$src[i]))
  cell <- g + max(g) * (src - 1L)
  full <- function(x) {
    out <- matrix(0, max(g) * max(src), ncol(y))
    x <- rowsum(x, cell)
    out[as.integer(rownames(x)), ] <- x
    out
  }
  list(E = full(r), O = full(one), u = rowsum(r * one, g), v = rowsum(one^2, g), q = colSums(r^2), R = max(g))
}
# The groups of relations that are linked by shared sources, one number per
# relation with scored rows. A relation with one scored row has no residual: it
# links nothing and is a group of its own.
groups20 <- function(L) {
  size <- stats::ave(L$keep + 0, L$rel, FUN = sum)
  id <- unique(L$rel[L$keep])
  g <- seq_along(id)
  i <- which(L$keep & size > 1)
  if (!length(i)) return(g)
  r <- match(L$rel[i], id)
  repeat {
    new <- g
    low <- tapply(stats::ave(g[r], L$src[i], FUN = min), r, min)
    new[as.integer(names(low))] <- low
    if (all(new == g)) return(g)
    g <- new
  }
}
# The number of relations minus the number of groups. For `flip`, a flip of a
# whole group changes nothing, so p is at least 2^-links.
links20 <- function(g) length(g) - length(unique(g))
# The flips, one row each, the first one without a change. Up to 10 relations:
# all, up to the sign of the whole. More: the 512 products of 9 random flips,
# drawn again if 5 percent or more of them turn only whole groups g, because
# then no p below .05 exists. Both are groups, so the test is exact for the set
# that is used.
signs20 <- function(R, g = seq_len(R)) {
  if (R <= 10L) return(unname(as.matrix(expand.grid(c(list(1), rep(list(c(1, -1)), R - 1L))))))
  use <- as.matrix(expand.grid(rep(list(0:1), 9L)))
  first <- match(g, g)
  repeat {
    S <- 1 - 2 * ((use %*% matrix(sample(0:1, 9L * R, TRUE), 9L)) %% 2)
    if (all(g == seq_len(R)) || mean(rowSums(S != S[, first]) == 0) < .05) return(S)
  }
}
# The share of the kernel that the slope on the SE leaves. Without a slope, T is
# z'Kz with K = PGG'P for independent standardized errors z (G: the indicators
# of the sources, P: takes out the means of the relations). With a slope, K
# becomes MKM. Compared are the sums of the squared entries of K for pairs of
# rows from different relations. t2: one tau^2 per program. The share is a smooth
# function of it, so for many programs it is interpolated between 50 values and
# calculated only where it is near the cut-off.
left20 <- function(t2, L) {
  i <- which(L$keep)
  g <- match(L$rel[i], unique(L$rel[i]))
  G <- outer(L$src[i], unique(L$src[i]), `==`) + 0
  same <- which(outer(g, g, `==`), arr.ind = TRUE)
  between <- function(B) sum(crossprod(B)^2) - sum(rowSums(B[same[, 1L], , drop = FALSE] * B[same[, 2L], , drop = FALSE])^2)
  one <- function(t) {
    w <- 1 / sqrt(t + L$se[i]^2)
    res <- function(x) x - w * (rowsum(w * x, g) / rowsum(w^2, g)[, 1L])[g, , drop = FALSE]
    B <- res(G)
    o <- res(matrix(w * L$se[i]))
    U <- sum(o^2)
    if (U < 1e-9 * length(i)) return(1)               # equal SEs: no slope
    between(B - o %*% crossprod(o, B) / U) / between(B)
  }
  if (length(t2) < 100L) return(vapply(t2, one, 0))
  if (diff(range(t2)) < 1e-12) return(rep(one(t2[1L]), length(t2)))
  at <- seq(min(t2), max(t2), length.out = 50L)
  out <- stats::approx(at, vapply(at, one, 0), t2, rule = 2)$y
  near <- abs(out - LEFT) < .02
  out[near] <- vapply(t2[near], one, 0)
  out
}
# The sign-flip tests. T = the sum over sources of the squared sum of their
# residuals. A flip turns all residuals of a relation round. `flip_se` takes
# out a slope on the SE that all relations share, in every flip. `flip_res`
# takes out the fitted slope first, then flips what is left and fits again. It
# divides T by the residual sum of squares, which the second fit makes smaller.
# NA: no test, because too few relations are linked or too little is left.
flip20 <- function(y, t2, L) {
  out <- matrix(NA_real_, ncol(y), 3L, dimnames = list(NULL, c("flip", "flip_se", "flip_res")))
  g <- groups20(L)
  if (links20(g) < 5L) return(out)
  s <- sums20(y, t2, L)
  S <- signs20(s$R, g)
  left <- left20(t2[1L, ], L) >= LEFT
  for (i in seq_len(ncol(y))) {
    E <- matrix(s$E[, i], s$R)
    O <- matrix(s$O[, i], s$R)
    size <- sum(E^2)
    p <- function(T) if (max(T) < 1e-10 * size) NA else mean(T >= T[1L] - 1e-9 * size)
    D <- S %*% E
    T <- rowSums(D^2)
    out[i, ] <- p(T)
    U <- sum(s$v[, i])
    if (U < 1e-9 * nrow(E)) next                      # equal SEs: no slope
    out[i, 2:3] <- NA
    if (!left[i]) next
    o <- colSums(O)
    less <- function(T, D, b) T - 2 * b * (D %*% o) + b^2 * sum(o^2)
    b <- S %*% s$u[, i] / U
    out[i, 2:3] <- p(less(T, D, b))
    D <- D - b[1L] * (S %*% O)
    b2 <- S %*% (s$u[, i] - b[1L] * s$v[, i]) / U
    size <- 1
    out[i, 3L] <- p(less(rowSums(D^2), D, b2) / (s$q[i] - (b[1L]^2 + b2^2) * U))
  }
  out
}
# The F test of the package, in relations with at least `least` estimates
f20 <- function(y, t2, L, least = 5L) {
  i <- which(L$keep & tabulate(L$rel)[L$rel] >= least)
  if (!length(i) || !anyDuplicated(L$src[i])) return(rep(NA_real_, ncol(y)))
  vapply(seq_len(ncol(y)), function(p)
    chk_source_f(y[i, p], sqrt(t2[L$rel[i], p] + L$se[i]^2), L$src[i], L$rel[i])[["p"]], 0)
}

# Anderson-Darling p of each column of z (asymptotic, as in the package)
ad20 <- function(z) {
  n <- nrow(z)
  z <- matrix(z[order(col(z), z)], n)
  A <- -n - colSums((2 * seq_len(n) - 1) * (stats::pnorm(z, log.p = TRUE) + stats::pnorm(z[n:1, , drop = FALSE], lower.tail = FALSE, log.p = TRUE))) / n
  low <- exp(-1.2337141 / A) / sqrt(A) * (2.00012 + (.247105 - (.0649821 - (.0347962 - (.011672 - .00168691 * A) * A) * A) * A) * A)
  high <- -expm1(-exp(1.0776 - (2.30695 - (.43424 - (.082433 - (.008056 - .0003146 * A) * A) * A) * A) * A))
  ifelse(A >= 2, high, pmin(1, pmax(0, 1 - low)))
}
# Twice the median p over draws of one row per source (`draws`: one column each)
pit20 <- function(z, draws) {
  p <- apply(draws, 2L, function(i) ad20(z[i, , drop = FALSE]))
  pmin(1, 2 * if (ncol(draws) == 1L) p[, 1L] else apply(p, 1L, stats::median))
}
draws20 <- function(L, B = 49L) {
  by <- split(which(L$keep), L$src[L$keep])
  if (all(lengths(by) == 1L)) matrix(unlist(by)) else
    replicate(B, vapply(by, function(i) i[sample.int(length(i), 1L)], 1L))
}
# One-sample t test of each column of e, two-sided
t20 <- function(e) {
  n <- nrow(e)
  m <- colMeans(e)
  2 * stats::pt(-abs(m) / sqrt(colSums((e - rep(m, each = n))^2) / (n - 1) / n), n - 1)
}
# t_source: the mean error of each source, over all its relations. min_p, as in
# sim18: a t test of the source means in each relation with at least 3 sources,
# smallest p times the number of these relations.
direct20 <- function(e, L) {
  i <- which(L$keep)
  e <- e[i, , drop = FALSE]
  means <- function(r) rowsum(e[r, , drop = FALSE], L$src[i[r]]) / as.vector(table(L$src[i[r]]))
  m <- lapply(split(seq_along(i), L$rel[i]), means)
  m <- m[vapply(m, nrow, 1L) >= 3L]
  p <- vapply(m, t20, numeric(ncol(e)))
  cbind(t_source = t20(means(seq_along(i))), min_p = if (length(m)) pmin(1, ncol(p) * apply(p, 1L, min)) else NA)
}

# ------------------------------------------------------------------- cells

cells20 <- function() {
  g <- function(arm, ...) cbind(arm = arm, expand.grid(..., stringsAsFactors = FALSE), stringsAsFactors = FALSE)
  se <- c("one-se", "precise", "uneven")
  two <- c("across", "ring")
  all <- list(
    # L, level of the tests for icc_z. tau NA: 0, .05, .15, .25 in turn. k 99: the TPB sheet
    g("L", k = c(3, 5, NA), R = c(8, 32), tau = c(0, .15, NA), se = se, sources = two, scored = "founder"),
    g("L", k = 5, R = c(8, 32), tau = c(0, .15, NA), se = se, sources = "pairs", scored = "founder"),
    g("L", k = 2, R = c(8, 32), tau = c(0, .15, NA), se = se, sources = "across", scored = "all"),
    g("L", k = 99, R = 35, tau = NA, se = "tpb", sources = "tpb", scored = "founder"),
    # C, the cause: the cell of sim11 and variants of it
    g("C", k = 5, R = 32, tau = 0, se = "one-se", sources = "pairs", scored = "founder", kind = c("as it is", "true tau", "other tau")),
    g("C", k = 5, R = 32, tau = 0, se = "one-se", sources = c("two", "pairs"), scored = "all", kind = "all rows"),
    g("C", k = 5, R = 32, tau = 0, se = "equal", sources = "pairs", scored = "founder", kind = "equal SEs"),
    # S, skewed effects. M, each estimate raised by 1 or 2 of its SEs. N, other
    # small-study effects: raised by 10 SE^2, or selected by significance
    g("S", k = c(3, 5), R = c(8, 32), tau = c(.10, .25), se = se, sources = two, scored = "founder", kind = c("skew2", "few")),
    g("M", k = c(5, NA), R = c(8, 32), tau = .05, se = se, sources = two, scored = "founder", raise = 1:2),
    g("M", k = 5, R = c(8, 32), tau = .05, se = se, sources = "pairs", scored = "founder", raise = 1:2),
    g("M", k = 99, R = 35, tau = NA, se = "tpb", sources = "tpb", scored = "founder", raise = 1:2),
    g("N", k = 5, R = c(8, 32), tau = .05, se = se, sources = two, scored = "founder", kind = c("square", "select")),
    # D, power for dependence, at the end with raised estimates
    g("D", k = c(3, 5, NA), R = c(6, 12, 32), tau = c(.05, .15), se = c("one-se", "uneven"), sources = two, scored = "founder", kind = "source"),
    g("D", k = 5, R = c(6, 12, 32), tau = c(.05, .15), se = c("one-se", "uneven"), sources = "pairs", scored = "founder", kind = c("source", "within")),
    g("D", k = 5, R = c(6, 12, 32), tau = .05, se = se, sources = two, scored = "founder", kind = "source", raise = 1:2),
    g("D", k = 99, R = 35, tau = NA, se = "tpb", sources = "tpb", scored = "founder", kind = "source", raise = 0:2),
    # P, pit_commitment with a supplied tau, right commitments. Q, commitments that are off
    g("P", k = c(3, 5), R = c(8, 32), tau = c(.05, .15), se = c("equal", "precise", "uneven"), sources = "own", scored = "all"),
    g("Q", k = c(3, 5, 12), R = c(8, 32), tau = c(.05, .15), se = c("equal", "precise"), sources = c("own", "across"), scored = "all",
      kind = c("same", "random")),
    g("Q", k = 99, R = 35, tau = NA, se = "tpb", sources = "tpb", scored = "founder", kind = c("same", "random")),
    # B, pit_commitment with an estimated tau, right commitments
    g("B", k = c(2, 3, 5), R = c(30, 75), tau = .15, se = "one-se", sources = "own", scored = "all"),
    # U, level of the tests for icc_z when one relation dominates (hub20()).
    # tau: of relation 1; the others have 0 (with .3) or .05 (with .2)
    g("U", k = NA, R = c(8, 32), tau = c(.3, .2), se = "hub", sources = "hub", scored = "founder", raise = 0:2))
  names <- unique(unlist(lapply(all, names)))
  out <- do.call(rbind, lapply(all, function(x) {
    x[setdiff(names, names(x))] <- NA
    x[names]
  }))
  out$raise[is.na(out$raise)] <- 0
  out$id <- seq_len(nrow(out))
  out
}

normal20 <- function(n, m) matrix(stats::rnorm(n * m), n)
cell20 <- function(c, n, tpb) {
  set.seed((if (n >= 10000L) 2000000L else 20000L) + c$id)   # the full run uses other numbers than the pilots
  if (c$arm %in% c("C", "N", "D", "Q")) n <- min(n, FEW)
  L <- if (c$k %in% 99) tpb else if (c$arm == "U") hub20(c$R) else layout20(c$k, c$R, c$sources, c$se, c$scored)
  tau <- if (c$k %in% 99) tpb$tau else if (c$arm == "U") base::c(c$tau, rep(if (c$tau == .3) 0 else .05, c$R - 1L)) else if (is.na(c$tau)) rep(c(0, .05, .15, .25), length.out = c$R) else rep(c$tau, c$R)
  m <- length(L$rel)
  sd <- sqrt(tau[L$rel]^2 + L$se^2)
  rate <- function(p, cut = .05) base::c(rate = mean(!is.na(p) & p < cut), programs = length(p), missing = sum(is.na(p)))
  if (c$arm == "C") {
    y <- sd * normal20(m, n)
    t2 <- switch(c$kind, `true tau` = matrix(0, c$R, n), `other tau` = dl20(sd * normal20(m, n), L), dl20(y, L))
    return(rbind(f_now = rate(f20(y, t2, L), .025), f_one = rate(f20(y, common20(t2), L, 2L), .025)))
  }
  if (c$arm %in% c("L", "S", "M", "U", "N", "D")) {
    e <- normal20(m, n)
    y <- if (c$arm == "S") {
      x <- if (c$kind == "skew2") matrix(stats::rexp(m * n) - 1, m) else
        matrix((stats::rnorm(m * n) + 3 * stats::rbinom(m * n, 1L, .1) - .3) / sqrt(1 + 9 * .09), m)
      tau[L$rel] * x + L$se * e
    } else if (c$arm == "D") {
      group <- if (c$kind == "source") L$src else match(paste(L$src, L$rel), unique(paste(L$src, L$rel)))
      sd * (sqrt(.7) * e + sqrt(.3) * normal20(max(group), n)[group, ])
    } else if (c$kind %in% "select") {
      # true mean .10; an estimate below 1.96 SEs is published with probability .2
      y <- .10 + sd * e
      new <- seq_len(m * n)
      repeat {
        new <- new[y[new] < 1.96 * L$se[(new - 1L) %% m + 1L] & stats::runif(length(new)) > .2]
        if (!length(new)) break
        y[new] <- .10 + sd[(new - 1L) %% m + 1L] * stats::rnorm(length(new))
      }
      y
    } else sd * e + if (c$arm == "N") 10 * L$se^2 else 0
    y <- y + c$raise * L$se
    t2 <- dl20(y, L)
    t1 <- common20(t2)
    few <- seq_len(if (c$arm %in% c("L", "D") && c$raise == 0) min(n, SLOW) else 0L)
    f <- function(t2, least) rate(f20(y[, few, drop = FALSE], t2[, few, drop = FALSE], L, least), .025)
    return(rbind(t(apply(flip20(y, t1, L), 2L, rate)), if (length(few)) rbind(f_now = f(t2, 5L), f_one = f(t1, 2L))))
  }
  if (c$arm == "B") n <- min(n, SLOW)
  e <- sd * normal20(m, n)
  if (c$arm == "Q") e <- e - .10 * if (c$kind == "same") 1 else normal20(c$R, n)[L$rel, ]
  draws <- draws20(L)
  if (c$arm == "B") {
    # Parametric bootstrap: 99 programs with right commitments and the
    # estimated taus, tau estimated again in each
    A <- function(e, t2) ad20(e / sqrt(t2[L$rel, , drop = FALSE] + L$se^2))
    t2 <- dl20(e, L)
    own <- A(e, t2)
    boot <- vapply(seq_len(n), function(i) {
      x <- sqrt(t2[L$rel, i] + L$se^2) * normal20(m, 99L)
      (1 + sum(A(x, dl20(x, L)) <= own[i])) / 100
    }, 0)
    return(rbind(pit_now = rate(2 * own), pit_boot = rate(boot, .0501), t_source = rate(direct20(e, L)[, "t_source"])))
  }
  f <- if (c$arm == "P") FACTORS else 1
  pit <- t(vapply(f, function(f) rate(pit20(e / sqrt(f^2 * tau[L$rel]^2 + L$se^2), draws)), numeric(3)))
  rownames(pit) <- paste0("pit_", round(f, 2))
  rbind(pit, t(apply(direct20(e, L), 2L, rate)))
}

# ------------------------------------------------------------ calculations

# Both integrate over independent normal parts by the midpoint rule, from 0 to 9
# SDs; gate 7 repeats them with other grids.
# 1. The limit of the share of p < .025 of the F test for many relations: no
# heterogeneity, sources with 2, 2 and 1 rows in every relation and SEs s,
# scored rows of sources 2 and 3. a, b: standardized differences within source
# 2 and between 2 and 3; q: the rest of Q, chi-square with 2 df.
limit20 <- function(s, n = 100L) {
  v <- s[c(1, 1, 2, 2, 3)]^2
  h <- (seq_len(n) - .5) * 9 / n
  g <- expand.grid(a = h, b = h, q = h)
  w <- exp(-(g$a^2 + g$b^2 + g$q^2) / 2) * g$q
  w <- w / sum(w)
  t2 <- pmax(0, (g$a^2 + g$b^2 + g$q^2 - 4) / (sum(1 / v) - sum(1 / v^2) / sum(1 / v)))
  v2 <- v[3L] + t2
  v3 <- v[5L] + t2
  within <- g$a^2 * v[3L] / v2
  between <- g$b^2 * (v[3L] / 2 + v[5L]) / (v2 / 2 + v3)
  # the indicators of the two sources, given the mean of the relation
  len <- sqrt(2 / v2 + 1 / v3)
  one <- sqrt(2 / v3) / len
  two <- -sqrt(2 / v2) / len
  d <- one - (one + two) * sum(w * one * (one + two)) / sum(w * (one + two)^2)
  V <- sum(w * d^2 * between) / sum(w * d^2) / sum(w * (within + between) / 2)
  c(tau_0 = sum(w[t2 == 0]), leverage = sum((w * d^2)[t2 > 0]) / sum(w * d^2), ratio = V,
    level = stats::pchisq(stats::qchisq(.975, 1) / V, 1, lower.tail = FALSE))
}
# 2. The PIT of right, exact commitments with two estimates per relation, SE 1
# and total SD l: the Anderson-Darling distance from the uniform distribution
# per row, for the true program and for the mixture of its bootstrap programs.
distance20 <- function(l, n = 2000L, boot = 70L, m = 100L) {
  half <- function(n) (seq_len(n) - .5) * 9 / n
  weight <- function(h) stats::dnorm(h) / sum(stats::dnorm(h))
  z <- -(seq_len(m) - .5) * 25 / m                # the other half is the same
  # h * l: half difference times sqrt(2); the SD used is max(1, h * l)
  F <- function(l, n) {
    h <- half(n)
    x <- outer(z, pmax(1, l * h) * sqrt(2))
    r <- rep(l * h, each = m)
    drop((stats::pnorm((x - r) / l) + stats::pnorm((x + r) / l)) %*% weight(h)) / 2
  }
  D <- function(F) 2 * 25 / m * sum((F - stats::pnorm(z))^2 *
    exp(stats::dnorm(z, log = TRUE) - stats::pnorm(z, log.p = TRUE) - stats::pnorm(-z, log.p = TRUE)))
  b <- half(boot)
  c(true = D(F(l, n)), bootstrap = D(drop(vapply(pmax(1, l * b), F, z, n = 2L * boot) %*% weight(b))))
}

# --------------------------------------------------------------------- run

if (!exists("SIM20_FUNCTIONS_ONLY")) {
  started <- Sys.time()
  dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
  suppressPackageStartupMessages(pkgload::load_all(".", quiet = TRUE))
  cells <- cells20()
  tpb <- tpb20()
  cl <- parallel::makePSOCKcluster(WORKERS)
  invisible(parallel::clusterCall(cl, function(d) {
    setwd(d)
    suppressPackageStartupMessages(pkgload::load_all(".", quiet = TRUE))
    assign("SIM20_FUNCTIONS_ONLY", TRUE, envir = globalenv())
    sys.source("studies/sim20-check-levels/run.R", envir = globalenv())
    assign("chk_source_f", utils::getFromNamespace("chk_source_f", "qtpR"), envir = globalenv())
  }, getwd()))
  order <- order(-cells$R * ifelse(cells$k %in% 99 | cells$arm == "C", 9, 1) * ifelse(cells$arm == "B", 9, 1))
  # Each finished cell is kept, so that a run that was stopped goes on with the
  # same code
  done <- file.path(OUT, paste0("cells-", N, "-", substr(tools::md5sum("studies/sim20-check-levels/run.R"), 1L, 8L)))
  dir.create(done, showWarnings = FALSE)
  x <- parallel::parLapplyLB(cl, lapply(order, function(i) cells[i, ]), function(c, done, ...) {
    f <- file.path(done, paste0(c$id, ".rds"))
    if (file.exists(f)) return(readRDS(f))
    used <- sum(proc.time()[1:2])
    r <- cell20(c, ...)
    attr(r, "used") <- sum(proc.time()[1:2]) - used
    saveRDS(r, f)
    r
  }, done = normalizePath(done), n = N, tpb = tpb, chunk.size = 1L)
  parallel::stopCluster(cl)
  used <- tapply(vapply(x, attr, 0, "used"), cells$arm[order], sum) / 60
  all <- do.call(rbind, Map(function(i, r) data.frame(cells[i, ], method = rownames(r), r, row.names = NULL), order, x))
  all <- all[order(all$id), ]
  all$mc_se <- sqrt(all$rate * (1 - all$rate) / all$programs)
  all$verdict <- ifelse(all$rate + 2 * all$mc_se <= LIMIT, "within", ifelse(all$rate - 2 * all$mc_se > LIMIT, "above", "not settled"))
  utils::write.csv(all, file.path(OUT, "rates.csv"), row.names = FALSE, na = "")

  out <- character()
  say <- function(...) {
    out <<- c(out, paste(...))
    cat(..., "\n")
  }
  table <- function(x) for (l in utils::capture.output(print(x, row.names = FALSE, digits = 3))) say(l)
  FLIPS <- c("flip", "flip_se", "flip_res")
  wide <- function(x, by, fun) {
    x[by][is.na(x[by])] <- "mixed"
    a <- stats::aggregate(x["rate"], x[c(by, "method")], fun)
    a <- stats::reshape(a, idvar = by, timevar = "method", direction = "wide")
    names(a) <- sub("rate.", "", names(a), fixed = TRUE)
    a
  }
  arm <- function(a, m = NULL) all[all$arm %in% a & (is.null(m) | all$method %in% m) & all$missing < all$programs, ]
  state <- function(x) if (all(x$verdict == "within")) "within the limit in every cell" else
    paste0("NOT within the limit in ", sum(x$verdict != "within"), " of ", nrow(x), " cells")
  say("sim20,", N, "programs per cell,", nrow(cells), "cells; arms C, N, D and Q:", min(N, FEW), "; arm B and, outside arm C, the F tests:", min(N, SLOW))

  say("\nCALCULATION 1. F test, founding source left out, many relations, tau 0: limit of the share of p < .025")
  sets <- list(`.04 .08 .12` = c(.04, .08, .12), `.15 .02 .15` = c(.15, .02, .15))
  lim <- t(vapply(sets, limit20, numeric(4)))
  table(data.frame(SEs = names(sets), lim))
  say("Simulated, 32 relations: the cell of sim11 and its variants (arm C)")
  x <- all[all$arm == "C", c("kind", "sources", "method", "rate", "mc_se", "missing", "programs")]
  table(x[x$missing < x$programs, 1:6])
  x <- x[x$missing == x$programs, ]
  say("No test possible (0 df):", paste0(x$method, ", ", x$kind, ", ", x$sources, collapse = "; "))
  say("\nCALCULATION 2. PIT with two estimates per relation: distance per row")
  ls <- sqrt(1 + c(0, .5, 1, 1.5, 2, 3)^2)
  far <- t(vapply(ls, distance20, numeric(2)))
  table(data.frame(tau_by_SE = c(0, .5, 1, 1.5, 2, 3), far))

  say("\nRULE 1. icc_z")
  say("Largest rate for independent rows with normal effects (arm L)")
  table(wide(arm("L"), c("sources", "k", "R"), max))
  say("The same, effects that are not normal (arm S)")
  table(wide(arm("S"), c("kind", "tau", "se"), max))
  say("Each estimate raised by 1 or 2 of its SEs (arm M)")
  table(wide(arm("M"), c("raise", "sources", "se"), max))
  say("One relation dominates (arm U). tau: of this relation")
  table(wide(arm("U"), c("tau", "R", "raise"), max))
  x <- all[all$arm == "U" & all$method == "flip_res", ]
  say("Share of its programs without flip_se and flip_res, which count as not rejected:",
      paste0("R = ", x$R, ", tau ", x$tau, ", raised by ", x$raise, ": ", round(x$missing / x$programs, 3), collapse = "; "))
  say("Other small-study effects (arm N, decides nothing)")
  table(wide(arm("N"), c("kind", "sources", "se", "R"), max))
  say("Means over the cells of an arm in which all three flip tests exist")
  x <- all[all$method %in% FLIPS, ]
  x <- x[!x$id %in% x$id[x$missing == x$programs], ]
  x$arm[x$arm == "D"] <- paste("D, raised by", x$raise[x$arm == "D"], "SEs")
  table(wide(x, "arm", mean))
  x <- all[all$method %in% FLIPS & all$missing == all$programs, ]
  say("Cells without a test:")
  table(as.data.frame(base::table(arm = x$arm, method = x$method), responseName = "cells"))
  x <- all[all$arm == "D", ]
  say("Power for a correlation of .3 (arm D), estimates not raised, means over tau")
  table(wide(x[x$raise == 0 & x$missing < x$programs, ], c("kind", "sources", "se", "k", "R"), mean))
  say("The same, raised")
  table(wide(x[x$raise > 0 & x$missing < x$programs, ], c("raise", "sources", "se", "R"), mean))
  t <- x[x$se == "tpb" & x$raise == 0, ]
  found <- t$rate - 2 * t$mc_se >= .80
  names(found) <- t$method
  fit <- vapply(FLIPS, function(m) all(arm(c("L", "S", "M", "U"), m)$verdict == "within") && found[[m]], NA)
  for (m in FLIPS) say(m, "arms L and S:", state(arm(c("L", "S"), m)), "; arm M:", state(arm("M", m)), "; arm U:", state(arm("U", m)),
                       "; found in the TPB layout:", t$rate[t$method == m], if (found[[m]]) "enough" else "not enough")
  for (m in c("f_now", "f_one")) say(m, "arm L:", state(arm("L", m)))
  x <- x[x$raise > 0 & x$method %in% FLIPS & x$missing < x$programs, ]
  gain <- mean(x$rate[x$method == "flip_res"]) - mean(x$rate[x$method == "flip_se"])
  say("Mean power with raised estimates, flip_res minus flip_se:", round(gain, 3))
  choice <- if (fit[["flip_res"]] && (!fit[["flip_se"]] || gain > .05)) "flip_res" else
    if (fit[["flip_se"]]) "flip_se" else if (fit[["flip"]]) "flip" else ""
  say("Chosen:", if (nzchar(choice)) paste(choice, "at p < .05; icc_z may warn") else "none; icc_z stays at most a note, and flip_se gives it")

  say("\nRULE 2. pit_commitment, tau estimated (arm B)")
  table(wide(arm("B"), c("k", "R"), max))
  say("pit_boot:", state(arm("B", "pit_boot")), "; at most a note (calculation 2)")

  say("\nRULE 3. pit_commitment, tau supplied (arm P). Largest rate, by supplied / true tau")
  table(wide(arm("P"), c("tau", "R", "k"), max))
  near <- arm("P", paste0("pit_", round(FACTORS[2:4], 2)))
  say("Supplied tau from 2/3 to 1.5 times the true one:", state(near), "; pit_commitment",
      if (all(near$verdict == "within")) "may warn with a supplied tau" else "stays at most a note")

  say("\nRULE 4. Which test finds commitments that are off? Mean power (arm Q), tau known to the PIT")
  table(wide(arm("Q"), c("kind", "sources", "k", "R"), mean))
  q <- wide(arm("Q"), c("kind", "sources", "k"), mean)
  q$note_adds <- ifelse(q$pit_1 > pmax(q$t_source, q$min_p) + .05, "yes", "no")
  table(q)

  say("\nGATES")
  p_of <- function(x, p, side) min(mapply(function(r, n) stats::binom.test(round(r * n), n, p, alternative = side)$p.value, x$rate, x$programs))
  mark <- function(ok) if (ok) "pass" else "FAIL"
  f <- arm(c("L", "U"), c("flip", "flip_se"))        # flip_res has no proof
  f <- f[f$raise == 0, ]
  g <- p_of(f, .05, "greater")
  say("1. Flip tests, normal effects: largest rate", max(f$rate), "; smallest p", format(g, digits = 3), mark(g >= 1e-5))
  f <- f[f$arm == "L" & f$method == "flip" & f$R == 8 & f$k %in% c(3, 5) & f$sources != "ring", ]
  g <- p_of(f, 6 / 128, "two.sided")
  say("2. flip with all 128 flips of 8 relations: level 6/128, smallest p", format(g, digits = 3), mark(g >= 1e-5))
  f <- all[all$arm == "C" & all$method == "f_now" & all$kind == "as it is", ]
  far2 <- abs(f$rate - .095) / sqrt(f$mc_se^2 + .095 * .905 / 4000)
  say("3. f_now gives the .095 of sim11:", f$rate, mark(far2 < 4))
  f <- arm(c("P", "B"), c("t_source", "min_p"))
  g <- p_of(f, .05, "greater")
  one <- arm("P", "pit_1")
  g2 <- p_of(one, .05, "greater")
  say("4. Right commitments: t_source and min_p at most", max(f$rate), ", PIT with the true tau at most", max(one$rate), "; smallest p",
      format(min(g, g2), digits = 3), mark(min(g, g2) >= 1e-5))
  set.seed(20)
  off <- vapply(1:200, function(i) {
    L <- layout20(sample(c(3, 5, NA), 1L), sample(6:9, 1L), sample(c("across", "ring"), 1L), sample(c("one-se", "precise", "uneven"), 1L))
    y <- matrix(stats::rnorm(length(L$rel), 0, sqrt(L$se^2 + sample(c(0, .15), 1L)^2)))
    t2 <- dl20(y, L)
    own <- vapply(split(seq_along(y), L$rel), function(r) tau2_estimate(y[r], L$se[r]^2, "DL"), 0)
    # the long way: residuals of lm(), products of all pairs of rows with one source
    d <- data.frame(y = y[, 1L], sd = sqrt(mean(own) + L$se^2), rel = factor(L$rel), src = L$src, L = L$rel)[L$keep, ]
    res <- function(v) stats::resid(stats::lm(v ~ 0 + droplevels(rel):I(1 / sd), d))
    r <- res(d$y / d$sd)
    one <- res(L$se[L$keep] / d$sd)
    pairs <- outer(d$src, d$src, `==`) & outer(d$L, d$L, `!=`)
    S <- signs20(length(unique(d$L)))        # all flips: 9 relations at most
    bend <- sum(one^2) > 1e-9
    fitted <- function(e) if (bend) one * sum(e * one) / sum(one^2) else 0
    long <- function(r, slope, share = FALSE) {
      T <- apply(S, 1L, function(s) {
        e <- r * s[match(d$L, unique(d$L))]
        # with a slope the whole square, in which the pairs within a relation change too
        if (slope) sum(rowsum(e - fitted(e), d$src)^2) / (if (share) sum((e - fitted(e))^2) else 1) else sum(outer(e, e)[pairs])
      })
      if (slope && max(T) < 1e-10 * sum(r^2)) NA else mean(T >= T[1L] - 1e-9 * (if (share) 1 else sum(r^2)))
    }
    z <- stats::rnorm(20)
    fast <- flip20(y, common20(t2), L)
    slow <- if (links20(groups20(L)) < 5L) rep(NA, 3L) else c(long(r, FALSE), long(r, TRUE), long(r - fitted(r), TRUE, TRUE))
    if (bend) {                              # the share that the slope leaves, with whole matrices
      X <- stats::model.matrix(~ 0 + droplevels(rel), d) / d$sd
      M <- diag(nrow(d)) - X %*% solve(crossprod(X), t(X))
      G <- outer(d$src, d$src, `==`) + 0
      size <- function(M) sum((M %*% G %*% M)[outer(d$L, d$L, `!=`)]^2)
      if (size(M - tcrossprod(one) / sum(one^2)) < LEFT * size(M)) slow[2:3] <- NA
    }
    stopifnot(identical(is.na(c(fast)), is.na(slow)))
    c(max(abs(t2 - own)), max(0, abs(fast - slow), na.rm = TRUE), abs(ad20(matrix(z)) - chk_ad_p(chk_ad_stat(z))),
      abs(t20(matrix(z)) - stats::t.test(z)$p.value))
  }, numeric(4))
  g <- apply(off, 1L, max)
  say("5. Largest differences: tau^2", format(g[1L], digits = 3), ", p of the flips", format(g[2L], digits = 3), ", of the PIT",
      format(g[3L], digits = 3), ", of t", format(g[4L], digits = 3), mark(all(g < 1e-8)))
  # all or none of a cell's programs have a flip test, but for arm U, in which
  # the share that the slope leaves can be on both sides of the cut-off
  x <- all[!all$method %in% c("f_now", "f_one"), ]
  lost <- x$missing
  some <- lost > 0 & !(x$method %in% FLIPS & lost == x$programs) & !(x$arm == "U" & x$method %in% c("flip_se", "flip_res"))
  # no test: sources within one relation, one row per source, four pairs of
  # relations with equal SEs, two scored sources of one SE each (with a slope)
  none <- function(src, se = "uneven", k = 5, R = 12, sources = "across") {
    L <- layout20(k, R, sources, se)
    if (!is.null(src)) L$src <- match(paste(src(L), L$src), unique(paste(src(L), L$src)))
    y <- normal20(length(L$rel), 20L) * sqrt(.05^2 + L$se^2)
    is.na(colSums(flip20(y, common20(dl20(y, L)), L)))
  }
  ok <- all(none(function(L) L$rel, sources = "pairs"), none(function(L) seq_along(L$rel)),
            none(function(L) (L$rel + 1L) %/% 2L, "equal", R = 8)) &&
    identical(unname(none(NULL, "one-se", sources = "pairs")), c(FALSE, TRUE, TRUE))
  say("6. Missing values, but for the F test and for cells without a flip test:", sum(lost[some]),
      "; layouts that must have no test have none:", ok, mark(!any(some) && ok))
  g <- max(abs(vapply(sets, limit20, numeric(4), n = 200L)["level", ] - lim[, "level"]))
  g2 <- max(abs(t(vapply(ls, distance20, numeric(2), n = 3000L, boot = 90L, m = 130L)) - far))
  say("7. Calculations with other grids: largest change of the level", format(g, digits = 2), ", of a distance", format(g2, digits = 2),
      mark(g < 5e-4 && g2 < 2e-4))
  say("\nProcessor minutes of the cells:", round(sum(used), 1), "; by arm:", paste(names(used), round(used, 1), collapse = ", "))
  say("Minutes:", round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1))
  writeLines(out, file.path(OUT, "verdict.txt"))
  unlink(done, recursive = TRUE)
}
