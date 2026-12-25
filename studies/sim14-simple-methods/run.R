# sim14-simple-methods: see protocol.md. Usage, from the repository root:
#   SIM14_WORKERS=9 Rscript studies/sim14-simple-methods/run.R OUT [exact]
# Writes OUT/exact-*.csv (calculations), OUT/rates.csv and OUT/verdict.txt.
# With the word exact it stops after the calculations.
# SIM14_WORKERS = number of worker processes (2 if it is not set).
# SIM14_TRY = programs per cell, for a test of the code with other seeds.
# Finished calculations and blocks are kept in OUT, so a stopped run goes on with the same command. It refuses
# an OUT that was made with another run.R, other package code, another version of R or another SIM14_TRY.
args <- commandArgs(TRUE); dest <- args[1]; cores <- as.integer(Sys.getenv("SIM14_WORKERS", "2"))
stopifnot(!is.na(dest), !is.na(cores), cores > 0L)
dir.create(file.path(dest, "blocks"), showWarnings = FALSE, recursive = TRUE)
TRY <- as.integer(Sys.getenv("SIM14_TRY", "0")); N <- if (TRY) TRY else 10000L; BLOCK <- min(500L, N)
START <- if (TRY) 16e6L else 15e6L; stopifnot(N %% BLOCK == 0L)
self <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
stamp <- c(paste(N, "programs per cell,", R.version.string),
  unname(tools::md5sum(c(self, sort(list.files("R", "[.]R$", full.names = TRUE), method = "radix")))))
if (file.exists(file.path(dest, "stamp.txt"))) { if (!identical(readLines(file.path(dest, "stamp.txt")),
    stamp)) stop("OUT was made with other code or settings; take a new OUT") } else
  writeLines(stamp, file.path(dest, "stamp.txt"))
# a stop never leaves half a file
whole14 <- function(write, file) { part <- paste0(file, ".part"); write(part); file.rename(part, file) }
save14 <- function(d, f) whole14(function(p) utils::write.csv(d, p, row.names = FALSE), file.path(dest, f))
S0 <- .08; CONST <- .20; Q95 <- stats::qnorm(.975)               # usual SE; the naive constant; normal quantile
suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))

# ---------------------------------------------------------------- cells
cells <- function(...) expand.grid(..., stringsAsFactors = FALSE)
LAY <- data.frame(layout = c("k5", "k10", "k20", "k40", "program"), R = c(1L, 1L, 1L, 1L, 12L),
    k = c(5L, 10L, 20L, 40L, 10L))
arm <- function(name, d) { d$arm <- name
  for (v in c("se", "each", "b1", "b2", "theta", "tauf", "sef", "kf")) if (is.null(d[[v]])) d[[v]] <- NA; d }
pick <- function(l) LAY$layout[LAY$layout %in% l]
CELL <- rbind(
  arm("detect", cells(cond = c("null", "bias", "drift", "through"), layout = LAY$layout, tau = c(.05, .15),
      se = c("equal", "unequal", "growing"), each = 1L)),
  arm("detect", cells(cond = c("null", "bias", "drift", "through"), layout = pick(c("k20", "k40", "program")),
      tau = c(.05, .15), se = "equal", each = 2L)),
  arm("spread", cells(cond = c("over", "honest", "under"), layout = LAY$layout, tau = c(.05, .15),
      se = c("equal", "unequal"), each = 1L)),
  arm("commitments", cells(cond = c("over", "honest", "under"), layout = "program", tau = c(.05, .15),
      se = c("equal", "unequal"), each = 1L)),
  arm("revision", cells(cond = c("improve", "partly", "lateral", "wide", "narrow", "none"),
      layout = pick(c("k20", "k40", "program")), tau = c(.05, .15),
                        se = c("equal", "unequal", "growing"), each = 1L)),
  arm("revision", cells(cond = c("improve", "partly", "lateral", "wide", "narrow", "none"),
      layout = pick(c("k20", "k40", "program")), tau = c(.05, .15), se = "equal", each = 2L)),
  arm("revision", cells(cond = "swap", layout = pick(c("k20", "k40", "program")), tau = c(.05, .15), se = "equal",
      each = 1L)))
# Question 3: true mean minus commitment, for A and B, or the SDs of the true effects that A and B state, in units of
# the true tau
VALUE <- list(improve = c(.10, 0), partly = c(.10, .05), lateral = c(.10, -.10))
STATED <- list(wide = c(2, 1), narrow = c(.5, 1), none = c(0, 1), swap = c(.5, 2.1),
  # `back`, A is right and B is not: calculated only. It is the opposite claim in `narrow`
  back = c(1, .5))
# Ranking: b1 < b2 are the true errors of the better and the worse program. 1: the better program has the high value
# of a factor, -1: the worse, 0: both the middle
FAC <- rbind(cells(theta = c(-1, 1), tauf = c(-1, 1), sef = c(-1, 1), kf = c(-1, 1)), 0)
RANK <- merge(data.frame(b1 = c(0, .05, .05), b2 = c(.10, .10, .15)), FAC)
CELL <- rbind(CELL, arm("ranking", cbind(cond = "rank", layout = "six", tau = NA, RANK))[names(CELL)])
KNOWN <- cells(cond = c("null", "bias", "drift", "through"), layout = c("k10", "k40", "program"), tau = c(.05, .15),
    se = c("equal", "growing"), each = 1L)

# ---------------------------------------------------------------- programs: matrices with one row per program and one
# column per estimate
# columns by relation, then time; a source is one year of one relation
rows14 <- function(R, k, each) {
  y <- rep(seq_len(k / each), each = each)
  d <- data.frame(rel = rep(seq_len(R), each = k), year = rep(y, R), time = rep((y - .5) / (k / each), R))
  d$source <- (d$rel - 1L) * (k / each) + d$year; d
}
se14 <- function(kind, d, n) switch(kind, equal = matrix(S0, n, nrow(d)),
    growing = matrix(.14 - .10 * d$time, n, nrow(d), byrow = TRUE),
                                    unequal = matrix(stats::runif(n * nrow(d), .03, .15), n))
# deviation of each estimate from its true mean; effects in one source correlate .5
error14 <- function(d, s, tau) {
  n <- nrow(s); K <- ncol(s); own <- matrix(stats::rnorm(n * K), n)
  if (anyDuplicated(d$source)) own <- sqrt(.5) * own + sqrt(.5) * matrix(stats::rnorm(n * max(d$source)), n)[,
      d$source]
  tau * own + s * matrix(stats::rnorm(n * K), n)
}
# half of the errors up, half down: at random, and in turn over relations
sign14 <- function(d, n) {
  first <- sample(c(-1, 1), n, TRUE); outer(first, (-1)^d$rel)
}
# the commitments
value14 <- function(d) if (max(d$rel) == 1L) rep(.30, nrow(d)) else seq(.15, .45, length.out = max(d$rel))[d$rel]
path14 <- function(cond, time) switch(cond, null = 0 * time, bias = .10 + 0 * time, drift = .20 * time,
    through = .20 * (time - .5))

# ---------------------------------------------------------------- the simple methods
ind14 <- function(g) { z <- outer(g, unique(g), "=="); storage.mode(z) <- "double"; z }
# Sums for a random-effects regression of x on relation means and, with `slope`, on time: one slope for all relations
# or one for each
parts14 <- function(x, v, t2, Z, time, slope) {
  w <- 1 / (v + t2); W <- w %*% Z; wx <- w * x; m <- (wx %*% Z) / W
  rss <- (wx * x) %*% Z - W * m^2; det <- rowSums(log(W)); b <- S <- NULL
  if (slope != "none") {
    tZ <- time * Z; wt <- w %*% tZ; Stt <- w %*% (time * tZ) - wt^2 / W; Stx <- wx %*% tZ - wt * m
    if (slope == "common") { S <- rowSums(Stt); b <- rowSums(Stx) / S; det <- det + log(S)
      rss <- rowSums(rss) - b^2 * S
    } else { S <- Stt; b <- Stx / Stt; det <- det + rowSums(log(Stt)); rss <- rss - b^2 * Stt }
  }
  rss <- as.matrix(rss)
  list(W = W, m = m, b = b, S = S, rss = rss, ll = -.5 * (rowSums(log(v + t2)) + det + rowSums(rss)))
}
# REML for tau (golden section search on tau, all programs at once) and the F or t test with the residual scaling of
# Knapp and Hartung. t2: a given tau squared; scale = FALSE: no residual scaling, for a known tau (then a chi-square
# test)
meta14 <- function(x, v, rel, time = NULL, slope = "none", t2 = NULL, scale = TRUE) {
  if (length(v) == 1L) v <- matrix(v, nrow(x), ncol(x))
  Z <- ind14(rel); R <- ncol(Z); f <- function(tau) parts14(x, v, tau^2, Z, time, slope)$ll
  if (is.null(t2)) {
    g <- (sqrt(5) - 1) / 2; a <- numeric(nrow(x)); b <- sqrt(10 * pmax(apply(x, 1L, stats::var), rowMeans(v)))
    p <- b - g * (b - a); q <- a + g * (b - a); fp <- f(p); fq <- f(q)
    for (i in 1:30) {
      left <- fp > fq; b <- ifelse(left, q, b); a <- ifelse(left, a, p)
      new <- ifelse(left, b - g * (b - a), a + g * (b - a))
      fnew <- f(new); p1 <- ifelse(left, new, q); fp1 <- ifelse(left, fnew, fq); q <- ifelse(left, p, new)
      fq <- ifelse(left, fp, fnew); p <- p1; fp <- fp1
    }
    t2 <- ifelse(f(numeric(nrow(x))) >= f((a + b) / 2), 0, ((a + b) / 2)^2)
  }
  s <- parts14(x, v, t2, Z, time, slope)
  num <- switch(slope, none = rowSums(s$W * s$m^2), common = s$b^2 * s$S, each = rowSums(s$b^2 * s$S))
  h <- if (slope == "common") 1L else R; df <- ncol(x) - R - switch(slope, none = 0L, common = 1L, each = R)
  p <- if (scale) stats::pf(num / h / (rowSums(s$rss) / df), h, df, lower.tail = FALSE) else stats::pchisq(num, h,
      lower.tail = FALSE)
  list(p = p, sign = sign(if (slope == "none") s$m[, 1L] else as.matrix(s$b)[, 1L]), t2 = t2, m = s$m, W = s$W,
      b = s$b, S = s$S, rss = s$rss)
}
# ordinary least squares with one slope
ols14 <- function(x, rel, time) meta14(x, 1, rel, time, "common", t2 = 0)
# t test of a mean, clustered by source as in the package: cluster_se()
mean14 <- function(x, source) {
  G <- length(unique(source)); r <- (x - rowMeans(x)) %*% ind14(source)
  se <- sqrt(G / (G - 1) * rowSums(r^2)) / ncol(x)
  t <- rowMeans(x) / se; list(p = 2 * stats::pt(-abs(t), G - 1), sign = sign(t))
}
binom14 <- function(x, n, p) {                                # exact two-sided binomial test, .025 on each side
  list(low = stats::pbinom(x, n, p) <= .025, high = stats::pbinom(x - 1, n, p, lower.tail = FALSE) <= .025)
}

# generalized Q statistic: squares around the fitted mean of each relation, v = stated variances
q14 <- function(e, v, rel) {
  Z <- ind14(rel); w <- 1 / v; W <- w %*% Z; q <- rowSums((w * e^2) %*% Z - ((w * e) %*% Z)^2 / W)
  chi14(q, ncol(e) - ncol(Z))
}
# two-sided chi-square test
chi14 <- function(q, df) list(low = q <= stats::qchisq(.025, df), high = q >= stats::qchisq(.975, df))
# a small Q means too wide, as many hits do: "low" is then "too narrow" for both
flip14 <- function(b) list(low = b$high, high = b$low)
# P(sum of l * chi-square(1) > q), one program per row, by Imhof's (1961) integral
weighted14 <- function(q, l) {
  m <- rowMeans(l); l <- l / m; q <- q / m; h <- 40 / sqrt(ncol(l)) / 400; out <- 0 * q
  for (u in h * (1:400)) out <- out + sin(.5 * rowSums(atan(l * u)) - .5 * q * u) / u * exp(-.25 * rowSums(log1p((l * u)^2)))
  .5 + h / pi * (out + .25 * (rowSums(l) - q))
}

# ---------------------------------------------------------------- the package's scores, for all programs at once
# (gate 3 compares them with qtp())
# DerSimonian-Laird tau squared of each relation, one column per estimate
dl14 <- function(y, v, rel) {
  Z <- ind14(rel); w <- 1 / v; W <- w %*% Z; Q <- (w * y^2) %*% Z - ((w * y) %*% Z)^2 / W
  (pmax(0, Q - rep(colSums(Z) - 1, each = nrow(y))) / (W - (w^2 %*% Z) / W))[, rel, drop = FALSE]
}
score14 <- function(y, delta, sd) { z <- (y - delta) / sd
  list(z = z, crps = normal_crps(y, delta, sd), log = -log(sd) - z^2 / 2 - log(2 * pi) / 2) }
# running meta-analysis of earlier years; NA in the first year of a relation
ref14 <- function(y, v, t2, d) {
  w <- 1 / (v + t2); m <- u <- matrix(NA_real_, nrow(y), ncol(y))
  for (r in unique(d$rel)) {
    W <- S <- numeric(nrow(y))
    for (a in unique(d$year)) {
      j <- which(d$rel == r & d$year == a); if (a > 1L) { m[, j] <- S / W; u[, j] <- 1 / W }
      W <- W + rowSums(w[, j, drop = FALSE]); S <- S + rowSums((w * y)[, j, drop = FALSE])
    }
  }
  score14(y, m, sqrt(v + t2 + u))
}
skill14 <- function(a, ref) list(crps = ref$crps - a$crps, log = a$log - ref$log)
# signed HQ, unscaled; the package's bounds for alpha = beta = .05
hq14 <- function(y, s, delta) {
  L <- delta * (y - delta / 2) / s^2; ifelse(abs(L) >= log(.95 / .05), L, 0)
}
AD <- stats::uniroot(function(a) chk_ad_p(a) - .05, c(1, 5), tol = 1e-9)$root
# Anderson-Darling test of the package's PIT check, asymptotic p below .05
pit14 <- function(z) chk_pit_cols(t(z))$ad > AD
z2test14 <- function(z) chi14(rowSums(z^2), ncol(z))
# sum of the log scores against its expected value under the commitment (result 3)
logsum14 <- function(log, sd) {
  n <- ncol(log); chi14(n - 2 * (rowSums(log) + rowSums(base::log(sd)) + n * (base::log(2 * pi) + 1) / 2), n)
}
# Sum of CRPS / sigma over n independent studies. Its exact distribution: the distribution of one term on a grid of
# steps H, convolved by Fourier transform
f14 <- function(z) z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)
H <- .004; EDGE <- { z <- seq(0, 40, .001); stats::approx(f14(z), z, f14(0) + H * (0:4500))$y }
# z of study j is normal with mean shift[j] and SD scale[j]
law14 <- function(shift, scale) {
  k <- paste(abs(shift), scale); out <- 1
  for (i in which(!duplicated(k))) { a <- abs(shift[i])
    p <- diff(stats::pnorm((EDGE - a) / scale[i]) - stats::pnorm((-EDGE - a) / scale[i]))
    q <- stats::fft(c(p, numeric(2^16 - length(p)))); m <- sum(k == k[i])
    out <- out * if (m == 1L) q else exp(m * log(q)) }
  list(x = length(k) * (f14(0) + H / 2) + H * (seq_len(2^16) - .5),
      cdf = cumsum(Re(stats::fft(out, inverse = TRUE)) / 2^16))
}
CRPSQ <- lapply(c(5, 10, 20, 40, 60, 120), function(n) { a <- law14(numeric(n), rep(1, n))
    i <- a$cdf > .001 & a$cdf < .999; stats::approx(a$cdf[i], a$x[i], c(.025, .975))$y })
names(CRPSQ) <- c(5, 10, 20, 40, 60, 120)
crpssum14 <- function(crps, sd) { x <- rowSums(crps / sd); q <- CRPSQ[[as.character(ncol(crps))]]
  list(low = x <= q[1L], high = x >= q[2L]) }
# The coverage checks of qtp_check(): 50% and 95% hits of each relation, .025 for each side, Holm over the relations.
# "low" = too narrow
COVER <- lapply(c(5, 10, 20, 40), function(n) { P0 <- chk_joint_dist(numeric(n), seq_len(n))
    a <- stats::pbinom(0:n, n, .5); b <- stats::pbinom(0:n, n, .95)
  list(low = outer(0:n, 0:n, Vectorize(function(i, j) if (j < i) NA else chk_joint_p(P0, a, b, i, j))),
      high = stats::pbinom(0:n - 1, n, .5, lower.tail = FALSE)) })
names(COVER) <- c(5, 10, 20, 40)
cover14 <- function(z, rel) {
  Z <- ind14(rel); R <- ncol(Z); q <- COVER[[as.character(ncol(z) / R)]]
  i <- (abs(z) <= stats::qnorm(.75)) %*% Z + 1; j <- (abs(z) <= Q95) %*% Z + 1
  low <- matrix(q$low[cbind(c(i), c(j))], nrow(z))
  list(low = rowSums(low * R < .025) > 0, high = rowSums(low >= .025 & matrix(q$high[i], nrow(z)) * R < .025) > 0)
}
# The PIT check of qtp_check() when the studies of a relation share the error of their commitment (`pit_commitment`).
# Its null depends on the share r2 of the predictive variance that the commitment has. It is simulated once, for 12
# relations of 10, at 11 values of r2; between them the limit is interpolated
if (!file.exists(file.path(dest, "pit-null.csv"))) { set.seed(140614L); r2 <- seq(0, 1, .1)
  save14(data.frame(r2, limit = vapply(r2, function(r) stats::quantile(unlist(lapply(1:5, function(i)
    chk_pit_cols(chk_null_z(matrix(seq_len(120L), 120L, 2000L), rep(sqrt(r), 120L), rep(1:12, each = 10L)))$ad)),
        .95), 0)), "pit-null.csv") }
PITQ <- { p <- utils::read.csv(file.path(dest, "pit-null.csv")); stats::splinefun(p$r2, p$limit, method = "natural") }

# ---------------------------------------------------------------- claims: one column per method, 1 = claim made.
# "name" is the claim that the question
# looks for, "name-" the opposite claim. In a cell where nothing is to be found, both are errors
two14 <- function(name, test, up) {                           # up: the sign that is looked for
  hit <- test$p <= .05; hit[is.nan(test$p)] <- FALSE          # NaN: all values are equal, for example every HQ is 0
  out <- cbind(hit & test$sign == up, hit & test$sign == -up); colnames(out) <- c(name, paste0(name, "-")); out
}
side14 <- function(name, b, want) { out <- cbind(b[[want]], b[[setdiff(c("low", "high"), want)]])
  colnames(out) <- c(name, paste0(name, "-")); out }
one14 <- function(name, x) { out <- cbind(x); colnames(out) <- name; out }

# The package's check `founder_deviation`: commitment minus pooled later mean, in predictive SDs, for each relation
# and on all studies. A finding if above 2
founder14 <- function(e, v, t2, rel) {
  q <- parts14(e, v, t2, ind14(rel), NULL, "none"); -q$m / sqrt(t2[, !duplicated(rel), drop = FALSE] + 1 / q$W)
}

detect14 <- function(g, n, known = FALSE) {
  L <- LAY[LAY$layout == g$layout, ]; d <- rows14(L$R, L$k, g$each); s <- se14(g$se, d, n); v <- s^2; K <- nrow(d)
  delta <- matrix(value14(d), n, K, byrow = TRUE)
  y <- delta + sign14(d, n) * matrix(path14(g$cond, d$time), n, K, byrow = TRUE) + error14(d, s, g$tau)
  e <- y - delta
  # Methods that need independent rows get one mean per source (regressions) or one row per source (tests that count
  # or square)
  A <- ind14(d$source); A <- A / rep(colSums(A), each = K); ag <- function(x) if (g$each == 1L) x else x %*% A
  first <- !duplicated(d$source); a <- d[first, ]; va <- v[, first, drop = FALSE] / g$each
  if (known) {                                                # gate 2: known tau, methods with an exact result
    z <- e / sqrt(v + g$tau^2)
    return(cbind(pooled = meta14(e, v, d$rel, t2 = g$tau^2, scale = FALSE)$p <= .05,
                 signed_time = meta14(e, v, d$rel, d$time, "each", g$tau^2, FALSE)$p <= .05,
                 hits95 = Reduce(`|`, binom14(rowSums(abs(z) <= Q95), K, .95)), z2 = Reduce(`|`, z2test14(z)),
                     crps_sum = Reduce(`|`, crpssum14(f14(z), 1))))
  }
  t2 <- dl14(y, v, d$rel); sc <- score14(y, delta, sqrt(v + t2)); sk <- skill14(sc, ref14(y, v, t2, d))
  has <- d$year > 1L
  hq <- hq14(y, s, delta); z1 <- sc$z[, first, drop = FALSE]; late <- a$year > 1L; sd <- sqrt(v + t2)
  one <- function(x) x[, first, drop = FALSE]
  # TQ of each year; the cumulative TQ never falls if all are >= 0
  total <- hq %*% ind14(paste(d$year))
  # the check `trend` of qtp_check(): each relation alone, .05 / R
  trend <- if (L$k < 10L) rep(NA, n) else {
    q <- parts14(y, v, t2, ind14(d$rel), d$time, "each"); f <- q$b^2 * q$S / (q$rss / (L$k - 2))
    rowSums(stats::pf(f, 1, L$k - 2, lower.tail = FALSE) < .05 / L$R) > 0
  }
  cbind(one14("pooled", meta14(ag(e), va, a$rel)$p <= .05),
      one14("founder_deviation", rowSums(abs(founder14(e, v, t2, d$rel)) > 2) > 0),
        side14("hits95", binom14(rowSums(abs(z1) <= Q95), ncol(z1), .95), "low"),
        two14("constant", mean14(abs(y - CONST) - abs(e), d$source), -1),
        one14("signed_time", meta14(ag(e), va, a$rel, a$time, "each")$p <= .05),
        two14("abs_time", meta14(ag(abs(e)), va, a$rel, a$time, "common"), 1),
        two14("absz_time", ols14(ag(abs(sc$z)), a$rel, a$time), 1),
        two14("sq_time", meta14(ag(e^2 - v - t2), ((v + t2)^2)[, first, drop = FALSE], a$rel, a$time, "common",
            t2 = 0), 1),
        two14("meehl_time", ols14(ag(1 - abs(e) / 2), a$rel, a$time), -1),
        two14("skill_crps", mean14(sk$crps[, has, drop = FALSE], d$source[has]), -1),
        two14("skill_log", mean14(sk$log[, has, drop = FALSE], d$source[has]), -1),
        side14("z2", z2test14(z1), "high"), one14("pit", pit14(z1)), side14("coverage", cover14(sc$z, d$rel), "low"),
        side14("log_sum", logsum14(one(sc$log), one(sd)), "high"),
            side14("crps_sum", crpssum14(one(sc$crps), one(sd)), "high"),
        two14("crps_time", ols14(ag(sc$crps), a$rel, a$time), 1),
            two14("excess_time", ols14(ag(sc$crps - sd / sqrt(pi)), a$rel, a$time), 1),
        two14("skill_time", ols14(ag(ifelse(is.na(sk$crps), 0, sk$crps))[, late, drop = FALSE], a$rel[late],
            a$time[late]), -1),
        one14("trend", trend),
        two14("hq_mean", mean14(hq, d$source), -1),
        two14("hq_time", ols14(ag(hq), a$rel, a$time), -1),
        two14("hq_scaled_time", ols14(ag(hq * v), a$rel, a$time), -1),
        one14("tq_rises", rowSums(total < 0) == 0))
}
# the mean is right; the commitment states the SD omega of the true effects
spread14 <- function(g, n) {
  L <- LAY[LAY$layout == g$layout, ]; d <- rows14(L$R, L$k, 1L); s <- se14(g$se, d, n); v <- s^2; K <- nrow(d)
  e <- error14(d, s, g$tau); omega <- g$tau * switch(g$cond, over = .5, honest = 1, under = 2)
  sd <- sqrt(v + omega^2)
  sc <- score14(e, 0, sd); sk <- skill14(sc, ref14(e, v, omega^2, d)); has <- d$year > 1L; narrow <- g$cond != "under"
  low <- if (narrow) "low" else "high"; high <- if (narrow) "high" else "low"
  hit <- function(q) binom14(rowSums(abs(sc$z) <= stats::qnorm(.5 + q / 2)), K, q)
  cbind(one14("pooled", meta14(e, v, d$rel)$p <= .05), side14("hits95", hit(.95), low),
      side14("hits50", hit(.50), low), side14("coverage", cover14(sc$z, d$rel), low),
        side14("z2", z2test14(sc$z), high), side14("q_test", q14(e, sd^2, d$rel), high), one14("pit", pit14(sc$z)),
        side14("log_sum", logsum14(sc$log, sd), high), side14("crps_sum", crpssum14(sc$crps, sd), high),
        two14("skill_crps", mean14(sk$crps[, has, drop = FALSE], d$source[has]), -1),
            two14("skill_log", mean14(sk$log[, has, drop = FALSE], d$source[has]), -1))
}
# 12 commitments miss with SD .10 and state half of it, .10 or twice as much
commitments14 <- function(g, n) {
  L <- LAY[LAY$layout == g$layout, ]; d <- rows14(L$R, L$k, 1L); s <- se14(g$se, d, n); v <- s^2; Z <- ind14(d$rel)
  K <- nrow(d)
  u <- .10 * switch(g$cond, over = .5, honest = 1, under = 2); want <- if (g$cond == "under") "low" else "high"
  other <- if (want == "low") "high" else "low"
  e <- matrix(stats::rnorm(n * L$R, 0, .10), n)[, d$rel] + error14(d, s, g$tau)
  f <- meta14(e, v, d$rel); q <- rowSums(f$m^2 / (u^2 + 1 / f$W)); t2 <- dl14(e, v, d$rel); sd <- sqrt(v + t2 + u^2)
  sc <- score14(e, 0, sd); z <- sc$z
  # All studies of a relation share the error of its commitment. Their joint distribution: squares within the relation
  # plus the square of the mean, and the log score of it, which is compared with its expected value -(log determinant
  # + K log(2 pi) + K) / 2
  j <- parts14(e, v, t2, Z, d$time, "none"); joint <- rowSums(j$rss) + rowSums(j$m^2 / (u^2 + 1 / j$W))
  det <- rowSums(log(v + t2)) + rowSums(log1p(u^2 * j$W)); score <- -(det + K * log(2 * pi) + joint) / 2
  from <- K - 2 * (score + (det + K * log(2 * pi) + K) / 2)
  cover <- mean14((abs(z) <= Q95) - .95, d$rel); up <- if (want == "high") 1 else -1
  cbind(side14("pooled_u", chi14(q, L$R), want), side14("joint_z2", chi14(joint, K), want),
      two14("z2_mean", mean14(z^2 - 1, d$rel), up),
        two14("hits95", cover, -up), side14("hits95_rows", binom14(rowSums(abs(z) <= Q95), K, .95), other),
        one14("pit_commitment", chk_pit_cols(t(z))$ad > PITQ(rowMeans(u^2 / sd^2))),
        side14("joint_log", chi14(from, K), want),
            two14("log_mean", mean14(-(sc$log + log(sd) + (log(2 * pi) + 1) / 2), d$rel), up),
        two14("crps_mean", mean14(sc$crps / sd - 1 / sqrt(pi), d$rel), up))
}
# A holds in the first half, B in the second; b: true mean minus commitment
revision14 <- function(g, n) {
  L <- LAY[LAY$layout == g$layout, ]; d <- rows14(L$R, L$k, g$each); s <- se14(g$se, d, n); v <- s^2; K <- nrow(d)
  sg <- sign14(d, n)
  om <- STATED[[g$cond]]; value <- is.null(om); b <- if (value) VALUE[[g$cond]] else c(0, 0)
  wider <- !value && om[1L] > om[2L]
  mu <- matrix(value14(d), n, K, byrow = TRUE); A <- mu - b[1L] * sg; B <- mu - b[2L] * sg
  y <- mu + error14(d, s, g$tau); t2 <- dl14(y, v, d$rel)
  # A revision of the value: both state the default tau. A revision of the spread: each states its own SD of the true
  # effects
  vA <- if (value) v + t2 else v + (om[1L] * g$tau)^2; vB <- if (value) vA else v + (om[2L] * g$tau)^2
  sA <- score14(y, A, sqrt(vA)); sB <- score14(y, B, sqrt(vB)); new <- as.numeric(d$time > .5); l <- new == 1
  force <- function(a, b) { a[, l] <- b[, l]; a }             # the commitment in force at the time
  M <- ind14(d$source); M <- M / rep(colSums(M), each = K); ag <- function(x) if (g$each == 1L) x else x %*% M
  first <- !duplicated(d$source); a <- d[first, ]; va <- v[, first, drop = FALSE] / g$each; pa <- new[first]
  la <- pa == 1
  late <- function(x) x[, l, drop = FALSE]; src <- d$source[l]; one <- function(x) x[, l & first, drop = FALSE]
  m <- sum(l & first)
  hA <- abs(sA$z) <= Q95; hB <- abs(sB$z) <= Q95; nB <- rowSums(one(hB & !hA)); nA <- rowSums(one(hA & !hB))
  hq <- force(hq14(y, s, A), hq14(y, s, B)); err <- force(y - A, y - B)
  mid <- if (value) meta14(ag(sign(B - A) * (y - (A + B) / 2))[, la, drop = FALSE], va[, la, drop = FALSE],
      rep(1L, sum(la))) else list(p = rep(1, n), sign = rep(0, n))
  # The middle between A and B: of the values, or of the squared errors that A and B expect (result 5)
  middle <- if (value) (B - A) * (y - (A + B) / 2) / vA else (1 / vA - 1 / vB) / 2 * ((y - A)^2 - log(vA / vB) / (1 / vB - 1 / vA))
  # The same with absolute errors, only for a revision of the spread: the middle between the mean absolute errors that
  # A and B expect
  nearer <- if (value) 0 * y else (if (wider) 1 else -1) * (sqrt(2 / pi) * (sqrt(vA) + sqrt(vB)) / 2 - abs(y - A))
  # "A is rejected and B is not", each by its own test; x = "low": too narrow
  rev <- function(name, tA, tB) { xA <- if (wider) "high" else "low"; xB <- if (value || wider) "low" else "high"
    side14(name, list(low = tA[[xA]] & !tB$low & !tB$high, high = tB[[xB]] & !tA$low & !tA$high), "low") }
  hit <- function(z, q) binom14(rowSums(abs(one(z)) <= stats::qnorm(.5 + q / 2)), m, q)
  Q <- function(V) flip14(q14(one(y - A), one(V), d$rel[l & first]))
  # Likelihood ratio test (result 9): the sum of the log score differences against its distribution if A is true
  S <- rowSums(one(sB$log - sA$log)); w <- one((B - A)^2 / vA); lam <- abs(1 - one(vA / vB))
  p <- if (value) stats::pnorm((S + rowSums(w) / 2) / sqrt(rowSums(w)), lower.tail = FALSE) else {
    x <- (S - rowSums(one(log(vA / vB))) / 2) * if (wider) -2 else 2        # sum of lam * z^2 of A
    f <- if (g$se == "equal") stats::pchisq(x / lam[1L], m, lower.tail = FALSE) else weighted14(x, lam)
    if (wider) 1 - f else f }
  cbind(two14("midpoint", mid, 1), two14("mid_t", mean14(late(middle), src), 1),
      two14("mid_abs", mean14(late(nearer), src), 1),
        two14("abs_gain", mean14(late(abs(y - A) - abs(y - B)), src), 1),
        two14("hits_gain", list(p = pmin(1, 2 * stats::pbinom(pmin(nA, nB), nA + nB, .5)), sign = sign(nB - nA)), 1),
        rev("q_rev", Q(vA), Q(vB)), rev("hits50_rev", hit(sA$z, .5), hit(sB$z, .5)),
            rev("hits95_rev", hit(sA$z, .95), hit(sB$z, .95)),
        side14("q_mid", if (value) list(low = logical(n), high = logical(n)) else Q(sqrt(vA * vB)),
            if (wider) "high" else "low"),
        two14("abs_time", meta14(ag(abs(err)), va, a$rel, pa, "common"), -1),
        two14("absz_time", ols14(ag(abs(force(sA$z, sB$z))), a$rel, pa), -1),
        two14("sq_time", meta14(ag(err^2 - v - t2), ((v + t2)^2)[, first, drop = FALSE], a$rel, pa, "common", t2 = 0),
            -1),
        one14("signed_time", meta14(ag(err), va, a$rel, pa, "each")$p <= .05),
        two14("compare_crps", mean14(late(sA$crps - sB$crps), src), 1),
            two14("compare_log", mean14(late(sB$log - sA$log), src), 1), one14("log_lr", p <= .025),
        two14("crps_time", ols14(ag(force(sA$crps, sB$crps)), a$rel, pa), -1),
        two14("hq_gain", mean14(late(hq14(y, s, B) - hq14(y, s, A)), src), 1),
            two14("hq_time", ols14(ag(hq), a$rel, pa), 1),
        one14("tq_rises", rowSums(hq %*% ind14(paste(d$year)) < 0) == 0))
}

# ---------------------------------------------------------------- ranking of two programs of 6 relations
level14 <- function(g, better) {                              # the values of one program
  h <- function(f, low, mid, high) switch(as.character(f * if (better) 1 else -1), `-1` = low, `0` = mid, `1` = high)
  list(b = if (better) g$b1 else g$b2, theta = h(g$theta, .15, .30, .45), tau = h(g$tauf, .05, .10, .15),
      se = h(g$sef, .05, .08, .12), k = h(g$kf, 10L, 20L, 40L))
}
# higher = better. Meehl's index of point predictions is 1 - mae / 2
measures14 <- function(p, n) {
  d <- rows14(6L, p$k, 1L); K <- nrow(d); s <- matrix(p$se, n, K); v <- s^2
  y <- p$theta + p$b * sign14(d, n) + error14(d, s, p$tau); e <- y - p$theta; t2 <- dl14(y, v, d$rel)
  sd <- sqrt(v + t2)
  a <- score14(y, p$theta, sd); sk <- skill14(a, ref14(y, v, t2, d)); has <- d$year > 1L; hq <- hq14(y, s, p$theta)
  f <- meta14(e, v, d$rel)
  cbind(pooled = -rowMeans(abs(f$m)), pooled_b2 = -rowMeans(f$m^2 - 1 / f$W), mae = -rowMeans(abs(e)),
      hits95 = rowMeans(abs(a$z) <= Q95),
        constant = rowMeans(abs(y - CONST) - abs(e)), crps = -rowMeans(a$crps), log = rowMeans(a$log),
            z2 = -rowMeans(a$z^2),
        skill_crps = rowMeans(sk$crps[, has]), skill_log = rowMeans(sk$log[, has]),
            excess_crps = rowMeans(sd / sqrt(pi) - a$crps),
        excess_log = rowMeans(a$log + log(sd)) + (log(2 * pi) + 1) / 2,
        hq_scaled_mean = rowMeans(hq * v), tq_scaled = rowSums(hq * v), tq = rowSums(hq))
}
ranking14 <- function(g, n) { x <- measures14(level14(g, TRUE), n); y <- measures14(level14(g, FALSE), n)
  (x > y) + .5 * (x == y) }

# ---------------------------------------------------------------- calculations with a known tau
# equal parts of a normal distribution, for means and variances of row scores
GRID <- stats::qnorm((seq_len(2000L) - .5) / 2000)
# number of hits when their probabilities differ
poibin14 <- function(p) { f <- 1; for (q in p) f <- c(f, 0) * (1 - q) + c(0, f) * q; f }
power14 <- function(shift, scale) {                           # exact power of crps_sum
  a <- law14(shift, scale); q <- CRPSQ[[as.character(length(shift))]]; p <- stats::approx(a$x, a$cdf, q)$y
  p[1L] + 1 - p[2L]
}
# power of each method; exact unless the method's name ends in ~ (normal approximation)
exact14 <- function(g) {
  L <- LAY[LAY$layout == g$layout, ]; d <- rows14(L$R, L$k, 1L); s <- se14(g$se, d, 1L)[1L, ]
  sigma <- sqrt(s^2 + g$tau^2); K <- nrow(d)
  sg <- (-1)^d$rel; b <- sg * path14(g$cond, d$time); x <- matrix(b, 1L); v <- matrix(s^2, 1L); delta <- value14(d)
  ncp <- function(f, slope) if (slope == "none") sum(f$W * f$m^2) else sum(f$b^2 * f$S)
  chi <- function(l, df) stats::pchisq(stats::qchisq(.95, df), df, l, lower.tail = FALSE)
  hits <- poibin14(stats::pnorm(Q95 - b / sigma) - stats::pnorm(-Q95 - b / sigma)); r <- binom14(0:K, K, .95)
  lz <- sum((b / sigma)^2)
  # Slope of a row score on time, least squares, from its exact mean and SD. The errors in both directions, because HQ
  # depends on the direction
  slope <- function(score, w = rep(1, K)) mean(vapply(c(-1, 1), function(up) {
    c0 <- w * (d$time - sum(w * d$time) / sum(w))
    m <- vapply(seq_len(K), function(j) { q <- score(GRID * sigma[j] + up * b[j], j)
        c(mean(q), mean(q^2)) }, c(0, 0))
    r <- sum(c0 * m[1L, ]) / sqrt(sum(c0^2 * (m[2L, ] - m[1L, ]^2))); stats::pnorm(r - Q95) + stats::pnorm(-r - Q95)
  }, 0))
  f <- meta14(x, v, d$rel, t2 = g$tau^2); se <- sqrt(1 / f$W); limit <- 2 * sqrt(g$tau^2 + se^2)
  c(pooled = chi(ncp(f, "none"), L$R),
      founder_deviation = 1 - prod(stats::pnorm((limit - f$m) / se) - stats::pnorm((-limit - f$m) / se)),
      signed_time = chi(ncp(meta14(x, v, d$rel, d$time, "each", g$tau^2), "each"), L$R),
    hits95 = sum(hits[r$low | r$high]), crps_sum = power14(b / sigma, rep(1, K)),
        z2 = stats::pchisq(stats::qchisq(.975, K), K, lz, lower.tail = FALSE) + stats::pchisq(stats::qchisq(.025, K),
        K, lz),
    `abs_time~` = slope(function(e, j) abs(e)), `absz_time~` = slope(function(e, j) abs(e) / sigma[j]),
        `sq_time~` = slope(function(e, j) e^2 - sigma[j]^2, 1 / sigma^4),
        `crps_time~` = slope(function(e, j) normal_crps(e, 0, sigma[j])),
    `excess_time~` = slope(function(e, j) normal_crps(e, 0, sigma[j]) - sigma[j] / sqrt(pi)),
        `hq_time~` = slope(function(e, j) hq14(e + delta[j], s[j], delta[j])))
}
# P(i studies inside an inner and j inside an outer interval), probabilities p <= q; rows i, columns j
tri14 <- function(n, p, q) {
  outer(0:n, 0:n, function(i, j) ifelse(j < i, 0,
      exp(lfactorial(n) - lfactorial(i) - lfactorial(pmax(j - i, 0)) - lfactorial(n - j)) * p^i * pmax(q - p,
      0)^pmax(j - i, 0) * (1 - q)^(n - j)))
}
# chance of a hit if the stated SD is r times the true one
inside14 <- function(q, r) 2 * stats::pnorm(stats::qnorm(.5 + q / 2) * r) - 1
# the mean is right, the stated spread is factor times tau, SEs .08, k studies in all
exact_spread14 <- function(k, tau, factor, R = 1L) {
  r <- sqrt((S0^2 + (factor * tau)^2) / (S0^2 + tau^2))
  hit <- function(l) { b <- binom14(0:k, k, l); sum(stats::dbinom(0:k, k, inside14(l, r))[b$low | b$high]) }
  chi <- function(df) { q <- stats::qchisq(c(.025, .975), df) * r^2
    stats::pchisq(q[1L], df) + stats::pchisq(q[2L], df, lower.tail = FALSE) }
  n <- k / R; f <- COVER[[as.character(n)]]; claim <- f$low * R < .025 | matrix(f$high * R < .025, n + 1, n + 1)
  p <- tri14(n, inside14(.50, r), inside14(.95, r))
  c(z2 = chi(k), q_test = chi(k - R), crps_sum = power14(numeric(k), rep(1 / r, k)), hits95 = hit(.95),
      hits50 = hit(.50), coverage = 1 - (1 - sum(p[claim & !is.na(claim)]))^R)
}
# Question 3 with a known tau, SEs .08 and n later studies in R relations: rate of the claim that B improved on A
exact_value14 <- function(cond, tau, n, R) { s <- sqrt(S0^2 + tau^2); b <- VALUE[[cond]] / s
  e <- DRAWS[, seq_len(n)]; m <- sqrt(n)
  c(log_lr = stats::pnorm(b[1L] * m - Q95), midpoint = stats::pnorm(mean(b) * m - Q95),
      `mid_t~` = share14((e + b[1L])^2 - (e + b[2L])^2, seq_len(n)),
      `compare_crps~` = share14(f14(e + b[1L]) - f14(e + b[2L]), seq_len(n)))
}
exact_stated14 <- function(cond, tau, n, R) {
  om <- STATED[[cond]]; r2 <- (S0^2 + (om * tau)^2) / (S0^2 + tau^2); wider <- om[1L] > om[2L]
  q <- function(df, r) stats::qchisq(c(.025, .975), df) * r
  between <- function(lo, hi, df) max(0, stats::pchisq(hi, df) - stats::pchisq(lo, df)); a <- q(n - R, r2[1L])
  b <- q(n - R, r2[2L]); m <- q(n - R, sqrt(prod(r2))); lr <- q(n, r2[1L])
  hits <- function(l) { p <- inside14(l, sqrt(r2)); x <- binom14(0:n, n, l); no <- !x$low & !x$high
    sum(tri14(n, min(p), max(p)) * if (wider) outer(no, x$high) else outer(x$low, no)) }
  e <- DRAWS[, seq_len(n)]; s <- sqrt(r2); share <- function(x) share14(x, seq_len(n))
  c(q_rev = if (wider) between(b[1L], min(a[1L], b[2L]), n - R) else between(max(a[2L], b[1L]), b[2L], n - R),
      hits50_rev = hits(.50), hits95_rev = hits(.95),
    q_mid = if (wider) stats::pchisq(m[1L], n - R) else stats::pchisq(m[2L], n - R, lower.tail = FALSE),
        log_lr = if (wider) stats::pchisq(lr[1L], n) else stats::pchisq(lr[2L], n, lower.tail = FALSE),
    `mid_abs~` = share((if (wider) 1 else -1) * (sqrt(2 / pi) * mean(s) - abs(e))),
        `mid_t~` = share(stats::dnorm(e, 0, s[2L], log = TRUE) - stats::dnorm(e, 0, s[1L], log = TRUE)),
        `compare_crps~` = share(s[1L] * f14(e / s[1L]) - s[2L] * f14(e / s[2L])))
}
# for the t tests, whose power has no closed form: names with ~
DRAWS <- { set.seed(140615L); matrix(stats::rnorm(20000L * 120L), 20000L) }
share14 <- function(x, source, up = 1) { t <- mean14(x, source); mean(t$p <= .05 & (up == 0 | t$sign == up)) }
# 12 commitments that miss with SD .10 and state factor times that, SEs .08
exact_commitments14 <- function(tau, factor, R = 12L, k = 10L) {
  s2 <- S0^2 + tau^2; r <- (.10^2 + s2 / k) / ((factor * .10)^2 + s2 / k)
  l <- matrix(c(rep(1, R * (k - 1L)), rep(r, R)), 2L, R * k, byrow = TRUE); rel <- rep(seq_len(R), each = k)
  chi <- function(q) weighted14(q, l); q <- stats::qchisq(c(.025, .975), R) / r
  j <- 1 - chi(stats::qchisq(c(.025, .975), R * k)); up <- sign(1 - factor)
  m <- (DRAWS %*% ind14(rel) / k)[, rel]
  z <- (sqrt(s2) * (DRAWS - m) + sqrt(.10^2 * k + s2) * m) / sqrt(s2 + (factor * .10)^2)
  c(pooled_u = stats::pchisq(q[1L], R) + stats::pchisq(q[2L], R, lower.tail = FALSE), joint_z2 = j[1L] + 1 - j[2L],
      `z2_mean~` = share14(z^2 - 1, rel, up), `crps_mean~` = share14(f14(z) - 1 / sqrt(pi), rel, up))
}
# expected value of each measure in a program with a known tau
expected14 <- function(p) {
  sigma <- sqrt(p$se^2 + p$tau^2)
  m <- function(f) mean(vapply(c(-1, 1), function(g) mean(f(p$theta + g * p$b + sigma * GRID)), 0)); y0 <- p$theta
  # the reference pools j estimates: its error has variance sigma^2 / j
  ref <- function(what) mean(vapply(seq_len(p$k - 1L), function(j) {
    sd <- sigma * sqrt(1 + 1 / j); e <- sd * GRID
    mean(if (what == "crps") normal_crps(e, 0, sd) else stats::dnorm(e, 0, sd, log = TRUE)) }, 0))
  crps <- m(function(y) normal_crps(y, y0, sigma)); log <- m(function(y) stats::dnorm(y, y0, sigma, log = TRUE))
  hq <- m(function(y) hq14(y, p$se, y0))
  c(pooled = -p$b, pooled_b2 = -p$b^2, mae = -m(function(y) abs(y - y0)),
      hits95 = m(function(y) abs(y - y0) <= Q95 * sigma), constant = m(function(y) abs(y - CONST) - abs(y - y0)),
    crps = -crps, log = log, z2 = -m(function(y) ((y - y0) / sigma)^2), skill_crps = ref("crps") - crps,
        skill_log = log - ref("log"), excess_crps = sigma / sqrt(pi) - crps,
        excess_log = log + base::log(sigma) + (base::log(2 * pi) + 1) / 2,
    hq_scaled_mean = hq * p$se^2, tq_scaled = hq * p$se^2 * 6 * p$k, tq = hq * 6 * p$k)
}
FIXED <- cells(cond = c("null", "bias", "drift", "through"), layout = LAY$layout, tau = c(.05, .15),
    se = c("equal", "growing"))
long14 <- function(d, m) do.call(rbind,
    lapply(colnames(m), function(j) data.frame(d, method = j, power = m[, j], row.names = NULL)))
table14 <- function(arm, d,
    f) { x <- lapply(seq_len(nrow(d)), function(i) f(d[i, ], LAY[LAY$layout == d$layout[i], ]))
  long14(cbind(arm = arm, d), do.call(rbind, x)) }
# a resumed run reads the file
once14 <- function(f, d) { if (!file.exists(file.path(dest, f))) save14(d, f)
  utils::read.csv(file.path(dest, f), check.names = FALSE) }
fac <- c(over = .5, honest = 1, under = 2)
two <- function(cond, layout) cells(cond = cond, layout = layout, tau = c(.05, .15), se = "equal")
half <- c("k20", "k40", "program")
later <- function(f) function(g, L) f(g$cond, g$tau, L$R * L$k / 2, L$R)
EX <- rbind(once14("exact-detect.csv", table14("detect", FIXED, function(g, L) exact14(g))),
  once14("exact-uncertainty.csv",
      rbind(table14("spread", two(names(fac), LAY$layout),
      function(g, L) exact_spread14(L$R * L$k, g$tau, fac[[g$cond]], L$R)),
    table14("commitments", two(names(fac), "program"), function(g, L) exact_commitments14(g$tau, fac[[g$cond]])))),
  once14("exact-revision.csv",
      rbind(table14("revision", two(names(VALUE), half), later(exact_value14)),
      table14("revision", two(names(STATED), half), later(exact_stated14)))))
ER <- as.matrix(once14("exact-ranking.csv",
    cbind(RANK, t(vapply(seq_len(nrow(RANK)), function(i) { x <- expected14(level14(RANK[i, ], TRUE))
            y <- expected14(level14(RANK[i, ], FALSE))
  (x > y + 1e-9) + .5 * (abs(x - y) <= 1e-9) }, numeric(15)))))[-seq_along(RANK)])
if (length(args) > 1 && args[2] == "exact") { print(data.frame(right_order = colMeans(ER),
    wrong_in = colSums(ER < .5)))
  quit(save = "no") }

# ---------------------------------------------------------------- gates of the code
# REML and the test of Knapp and Hartung: BCG vaccine trials, log risk ratios, alone and on latitude.
bcg14 <- function() {
  # Published values: the documentation of the R package metafor (readme file, help page rma.uni, page "Computing
  # Adjusted Effects"); see protocol.md
  x <- matrix(c(4, 119, 11, 128, 44, 6, 300, 29, 274, 55, 3, 228, 11, 209, 42, 62, 13536, 248, 12619, 52, 33, 5036,
      47, 5761, 13, 180, 1361, 372, 1079, 44,
                8, 2537, 10, 619, 19, 505, 87886, 499, 87892, 13, 29, 7470, 45, 7232, 27, 17, 1699, 65, 1600, 42, 186,
                    50448, 141, 27197, 18,
                5, 2493, 3, 2338, 33, 27, 16886, 29, 17825, 33), ncol = 5L, byrow = TRUE)
  n1 <- x[, 1] + x[, 2]; n2 <- x[, 3] + x[, 4]; y <- t(log((x[, 1] / n1) / (x[, 3] / n2)))
  v <- t(1 / x[, 1] - 1 / n1 + 1 / x[, 3] - 1 / n2)
  a <- meta14(y, v, rep(1L, 13L)); b <- meta14(y, v, rep(1L, 13L), x[, 5], "common")
  got <- c(tau2 = a$t2, mean = a$m, se = sqrt(1 / a$W), p = a$p, tau2_lat = b$t2, slope = b$b,
      slope_se = sqrt(1 / b$S), slope_p = b$p)
  list(got = got, published = c(.3132, -.7145, .1798, .0019, .0764, -.0291, .0072, .0046))
}
# gate 3: the matrices give the values of the package's own functions, in 2 programs of a cell
same14 <- function(l) {
  g <- KNOWN[l, ]; g$se <- "unequal"; set.seed(START + 900000L + l); L <- LAY[LAY$layout == g$layout, ]
  d <- rows14(L$R, L$k, 1L); s <- se14("unequal", d, 2L)
  delta <- matrix(value14(d), 2L, nrow(d), byrow = TRUE); y <- delta + .1 + error14(d, s, g$tau); v <- s^2
  t2 <- dl14(y, v, d$rel); u <- .04
  a <- score14(y, delta, sqrt(v + t2)); sk <- skill14(a, ref14(y, v, t2, d)); has <- d$year > 1L
  B <- score14(y, delta + .1, sqrt(v + t2 + u^2))
  m <- mean14(sk$crps[, has], d$source[has]); cmp <- mean14(a$crps - B$crps, d$source); f <- meta14(y, v, d$rel)
  hq <- hq14(y, s, delta)
  q <- parts14(y, v, t2, ind14(d$rel), d$time, "each")
  p <- stats::pf(q$b^2 * q$S / (q$rss / (L$k - 2)), 1, L$k - 2, lower.tail = FALSE)
  all(vapply(1:2, function(i) {
    x <- data.frame(relation = sprintf("r%02d", d$rel), year = 2000 + d$year, estimate = y[i, ], se = s[i, ],
        source_id = paste0("s", d$source), delta = delta[i, ],
                    delta_se = 0, anchor_type = "theory_derived", anchor_id = "external", anchor_year = 2000)
    fit <- suppressWarnings(qtp(x, commitment = "provided")); r <- fit$rows; w <- qtp_aggregate(fit)
    near <- function(a, b, tol = 1e-8) isTRUE(all.equal(unname(a), unname(b), tolerance = tol))
    both <- rbind(cbind(x, theory_version = "A"),
        transform(x, delta = delta + .1, delta_se = u, theory_version = "B"))
    both$anchor_year[both$theory_version == "B"] <- 2000.0
    cm <- summary(qtp_compare(x$estimate, x$se, x$delta, x$delta + .1, 0, u, r$tau, x$source_id))
    cm <- cm[cm$measure == "crps_gain", ]
    tr <- check_trend_table(r, "DL", 5L, 10L)
    one <- if (L$R == 1L) near(sqrt(f$t2[i]), tau_reml(y[i, ], v[i, ])^.5, 1e-4) else TRUE
    cv <- chk_coverage_holm(chk_coverage(r$z, r$relation, "commitment"), 5L); own <- cover14(a$z, d$rel)
    no <- function(p) sum(p < .025) > 0
    ci <- sqrt(vapply(split(seq_len(nrow(x)), x$relation), function(j) tau_stats(x$estimate[j], v[i, j]),
        numeric(12))[c("tau2_lo", "tau2_hi"), 1L])
    w1 <- c(.6, 1, 1.6) * g$tau
    # the stated tau against the Q-profile interval
    qp <- vapply(w1, function(w) { q <- q14(y[, d$rel == 1L], v[, d$rel == 1L] + w^2, rep(1L, L$k))
        c(q$high[i], q$low[i]) }, NA_real_ + 1:2) == 1
    lg <- summary(qtp_compare(x$estimate, x$se, x$delta, x$delta, 2 * g$tau, g$tau, 0, x$source_id))
    lg <- lg[lg$measure == "log_score_gain", ]
    sd2 <- sqrt(v + 4 * g$tau^2)
    mt <- mean14((1 / sd2^2 - 1 / (v + g$tau^2)) / 2 * ((y - delta)^2 - 2 * log(sd2 / sqrt(v + g$tau^2)) / (1 / (v + g$tau^2) - 1 / sd2^2)),
        d$source)
    fd <- qtp_check(fit, aux_tau = "DL")$founder; fd <- fd$dev_z[match(unique(x$relation), fd$relation)]
    vs <- qtp_versions(suppressWarnings(qtp(both, commitment = "provided")), after = 2001)$pairs
    cw <- mean14((a$crps - B$crps)[, has], d$source[has])
    near(r$z, a$z[i, ]) && near(r$crps, a$crps[i, ]) && near(r$log_score, a$log[i, ]) && near(r$skill_crps[has],
        sk$crps[i, has]) && near(r$skill_log[has], sk$log[i, has]) &&
      near(r$hq_signed, hq[i, ]) && near(2 * stats::pt(-abs(w$skill_crps / w$skill_crps_se), w$skill_sources - 1),
          m$p[i]) &&
      near(2 * stats::pt(-abs(cm$mean / cm$se), cm$clusters - 1), cmp$p[i]) && near(vs$p_value,
          cw$p[i]) && near(tr$trend_p, p[i, ]) && one &&
      no(cv$p_narrow_holm) == own$low[i] && no(ifelse(cv$p_narrow < .025, 1,
          cv$p_wide_holm)) == own$high[i] && all(qp == rbind(w1 < ci[1L], w1 > ci[2L])) &&
      near(2 * stats::pt(-abs(lg$mean / lg$se), lg$clusters - 1), mt$p[i]) && near(fd,
          founder14(y - delta, v, t2, d$rel)[i, ])
  }, NA))
}

# ---------------------------------------------------------------- the run: blocks of programs, sums and cross
# products of the claims
block14 <- function(t) {
  file <- file.path(dest, "blocks", sprintf("%s-%03d-%03d.rds", t$part, t$l, t$b))
  if (file.exists(file)) return(readRDS(file))
  set.seed(START + 1000L * t$l + t$b + if (t$part == "K") 500000L else 0L, kind = "L'Ecuyer-CMRG")
  g <- if (t$part == "K") KNOWN[t$l, ] else CELL[t$l, ]; cpu <- sum(proc.time()[1:2])
  x <- tryCatch(if (t$part == "K") detect14(g, BLOCK, known = TRUE) else
    switch(g$arm, detect = detect14, spread = spread14, commitments = commitments14, revision = revision14,
        ranking = ranking14)(g, BLOCK), error = function(e) conditionMessage(e))
  out <- if (is.character(x)) list(part = t$part, l = t$l, error = x) else {
    storage.mode(x) <- "double"
    if (g$arm %in% "ranking" || !anyNA(x[, colMeans(is.na(x)) < 1])) NULL else stop("a claim is missing in cell ",
        t$l)
    list(part = t$part, l = t$l, n = BLOCK, sum = colSums(x), cross = crossprod(x),
        cpu = sum(proc.time()[1:2]) - cpu) }
  # a failed block is not kept, so the next start tries it again
  if (is.null(out$error)) whole14(function(p) saveRDS(out, p), file); out
}
plan <- rbind(cells(part = "A", l = seq_len(nrow(CELL)), b = seq_len(N / BLOCK)),
    cells(part = "K", l = seq_len(nrow(KNOWN)), b = seq_len(N / BLOCK)))
plan <- plan[order(plan$b, plan$part, -plan$l), ]; started <- Sys.time()
cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(d) { setwd(d)
      suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
      NULL }, getwd()))
parallel::clusterExport(cl, setdiff(ls(), c("cl", "plan", "EX", "ER", "DRAWS")))
same <- unlist(parallel::clusterApplyLB(cl, which(KNOWN$cond == "null" & KNOWN$se == "equal"),
    function(l) tryCatch(same14(l), error = function(e) conditionMessage(e))))
out <- parallel::clusterApplyLB(cl, split(plan, seq_len(nrow(plan))), block14); parallel::stopCluster(cl)
minutes <- as.numeric(difftime(Sys.time(), started, units = "mins"))
bad <- Filter(function(o) !is.null(o$error), out); out <- Filter(function(o) is.null(o$error), out)
TOTAL <- lapply(split(out, vapply(out, function(o) paste(o$part, o$l), "")),
    function(o) list(part = o[[1L]]$part, l = o[[1L]]$l, n = sum(vapply(o, `[[`, 0, "n")),
  sum = Reduce(`+`, lapply(o, `[[`, "sum")), cross = Reduce(`+`, lapply(o, `[[`, "cross"))))
# "better than the reference" is no error when the commitment is right
ONE <- c("constant", "skill_crps", "skill_log", "hq_mean")
# one line per method: the claim looked for, the opposite claim, and any claim that would be an error
rate14 <- function(o) {
  m <- names(o$sum); base <- m[!endsWith(m, "-")]; opp <- paste0(base, "-"); s2 <- diag(o$cross)
  back <- ifelse(opp %in% m, o$sum[match(opp, m)], 0); claim <- o$sum[base]
  any <- (claim + ifelse(base %in% ONE, 0, back)) / o$n; r <- claim / o$n
  data.frame(l = o$l, method = base, programs = o$n, rate = r, opposite = back / o$n, any = any,
      mc_se = sqrt(pmax(0, s2[base] / o$n - r^2) / o$n),
             any_se = sqrt(pmax(0, any * (1 - any)) / o$n), row.names = NULL)
}
A <- do.call(rbind, lapply(Filter(function(o) o$part == "A", TOTAL), rate14)); A <- cbind(CELL[A$l, ], A)
rownames(A) <- NULL; save14(A, "rates.csv")
KN <- do.call(rbind, lapply(Filter(function(o) o$part == "K", TOTAL), rate14)); KN <- cbind(KNOWN[KN$l, ], KN[-1])
key <- function(d) paste(d$cond, d$layout, d$tau, d$se, d$method); exd <- EX[EX$arm == "detect", ]
KN$exact <- exd$power[match(key(KN), key(exd))]
# gate 2: exact two-sided binomial p-value of each comparison
hits <- round(KN$rate * KN$programs); p <- pmin(1, pmax(0, KN$exact))
KN$p <- pmin(1, 2 * pmin(stats::pbinom(hits, KN$programs, p),
    stats::pbinom(hits - 1, KN$programs, p, lower.tail = FALSE)))
LIMIT2 <- 2 * stats::pnorm(-4)

# ---------------------------------------------------------------- the verdict: rules of protocol.md
# Side "scores": the method calculates the CRPS, the log score or a skill. Every other method is "simple".
# SAME: score tests that are the same test as a simple one.
# better: cells in which only the claim "B improved on A" is an error.
# wrong: a claim in the wrong direction is an error also in the cells with something to find.
# blind: cannot see the difference by construction, named in the table.
SAME <- c(log_sum = "z2", joint_log = "joint_z2", log_mean = "z2_mean", compare_log = "mid_t", excess_log = "z2")
PRINTED <- c(pooled = "yes, without a test (qtp_check()$founder: later_mean, dev, dev_z)", founder_deviation = "yes",
    hits95 = "yes (coverage_95; tested in coverage_narrow)", hits50 = "yes (coverage_wide, per relation)",
    coverage = "yes", z2 = "statistic only (mean z^2)",
  q_test = "statistic only (Q-profile interval)", pit = "yes", pit_commitment = "yes", skill_crps = "yes",
      skill_log = "yes", log_sum = "statistic only (mean log score)", crps_sum = "statistic only (mean CRPS)",
  trend = "yes, per relation", signed_time = "in part (trend, per relation)", compare_crps = "yes",
      compare_log = "yes", mid_t = "yes (as the log score comparison)", mae = "yes", crps = "yes", log = "yes",
  z2_mean = "statistic only (mean z^2)", log_mean = "statistic only (mean log score)",
      crps_mean = "statistic only (mean CRPS)", hits95_rows = "statistic only (coverage_95)",
      hq_mean = "statistic only",
  hits50_rev = "in part (coverage_wide)", hits95_rev = "in part (coverage_95)", tq = "yes", tq_scaled = "yes",
      hq_scaled_mean = "statistic only", tq_rises = "statistic only", excess_crps = "for pairs of reviews only",
      excess_log = "for pairs of reviews only")
printed14 <- function(m) ifelse(m %in% names(PRINTED), PRINTED[m], "no")
SETS <- list(
  `1 bias` = list(arm = "detect", power = "bias", null = "null",
      simple = c("pooled", "founder_deviation", "hits95", "constant", "z2", "pit", "coverage"),
                  scores = c("skill_crps", "skill_log", "log_sum", "crps_sum"), legacy = "hq_mean"),
  `2a stated spread` = list(arm = "spread", power = c("over", "under"), null = "honest", wrong = TRUE,
      simple = c("pooled", "hits95", "hits50", "coverage", "z2", "q_test", "pit"),
                            scores = c("log_sum", "crps_sum", "skill_crps", "skill_log"), blind = "pooled"),
  `2b stated uncertainty of commitments` = list(arm = "commitments", power = c("over", "under"), null = "honest",
      wrong = TRUE, simple = c("pooled_u", "joint_z2", "z2_mean", "hits95", "hits95_rows", "pit_commitment"),
                                                scores = c("joint_log", "log_mean", "crps_mean")),
  `3a revision of the value` = list(arm = "revision", power = c("improve", "partly"), null = "lateral", wrong = TRUE,
      simple = c("midpoint", "mid_t", "abs_gain", "hits_gain", "abs_time", "absz_time", "sq_time", "signed_time"),
                                    scores = c("compare_crps", "compare_log", "log_lr", "crps_time"),
                                        legacy = c("hq_gain", "hq_time", "tq_rises")),
  `3b revision of the spread` = list(arm = "revision", power = c("wide", "narrow"), null = c("lateral", "swap"),
      better = "swap", wrong = TRUE,
                                     simple = c("q_rev", "hits50_rev", "hits95_rev", "q_mid", "mid_t", "mid_abs",
                                         "hits_gain", "absz_time", "abs_gain", "abs_time", "sq_time"),
                                     scores = c("compare_crps", "compare_log", "log_lr", "crps_time"),
                                         legacy = c("hq_gain", "hq_time", "tq_rises"),
                                         blind = c("abs_gain", "abs_time", "sq_time", "hq_gain", "hq_time",
                                         "tq_rises")),
  `4 drift` = list(arm = "detect", power = c("drift", "through"), null = c("null", "bias"),
      simple = c("signed_time", "trend", "abs_time", "absz_time", "sq_time", "meehl_time"),
                   scores = c("crps_time", "excess_time", "skill_time"),
                       legacy = c("hq_time", "hq_scaled_time", "tq_rises")))
use <- A[A$layout != "k5", ]                                   # five estimates are reported only
# One line per method: error rates, mean power (also by condition), qualified or not. error_at_limit is the rate of
# the cell with the largest rate minus two Monte Carlo SEs, the number that rule 1 uses; where = this cell
judge14 <- function(q) {
  x <- use[use$arm == q$arm, ]; only <- x$cond %in% q$better; x$err <- ifelse(only, x$rate, x$any)
  x$err_se <- ifelse(only, x$mc_se, x$any_se); m <- c(q$simple, q$scores, q$legacy)
  j <- do.call(rbind, lapply(m, function(i) { a <- x[x$method == i & x$cond %in% q$null, ]
        b <- x[x$method == i & x$cond %in% q$power, ]; mean_error <- mean(a$err)
    if (isTRUE(q$wrong) && !i %in% ONE) a <- rbind(a,
        transform(b, err = opposite, err_se = sqrt(opposite * (1 - opposite) / programs),
        cond = paste("wrong way in", cond)))
    w <- which.max(a$err - 2 * a$err_se)
    data.frame(method = i, kind = if (i %in% q$simple) "simple" else if (i %in% q$scores) "score" else "legacy",
        mean_error = mean_error, max_error = max(a$err), error_at_limit = a$err[w],
               where = paste(a$cond, a$layout, a$tau, a$se, a$each)[w], power = mean(b$rate),
                   t(vapply(q$power, function(p) mean(b$rate[b$cond == p]), 0)), min_power = min(b$rate),
               qualified = max(a$err - 2 * a$err_se) <= .075) }))
  j$printed <- printed14(j$method)
  j$note <- ifelse(j$method %in% q$blind, "blind by construction",
      ifelse(j$method %in% names(SAME), paste("the same test as", SAME[j$method]), ""))
  j
}
best14 <- function(j, kind) { x <- j[j$kind == kind & j$qualified, ]
  if (nrow(x)) x$method[which.max(x$power)] else NA }
# mean paired difference of two methods over the cells with something to find, and its SE
gap14 <- function(q, a, b) {
  l <- which(CELL$arm == q$arm & CELL$cond %in% q$power & CELL$layout != "k5"); o <- TOTAL[paste("A", l)]
  d <- vapply(o, function(t) { p <- (t$sum[[a]] - t$sum[[b]]) / t$n
      c(p, ((t$cross[a, a] + t$cross[b, b] - 2 * t$cross[a, b]) / t$n - p^2) / t$n) }, c(0, 0))
  c(gap = mean(d[1L, ]), se = sqrt(sum(d[2L, ])) / ncol(d))
}
say14 <- function(gap) if (gap[[1L]] >= .05) "simple" else if (gap[[1L]] <= -.05) "scores" else "equal"
call14 <- function(j, q, simple = best14(j, "simple"), score = best14(j, "score"), gap = gap14(q, simple, score)) {
  if (is.na(simple) && is.na(score)) return("none")
  if (is.na(score)) return(sprintf("simple (%s; no score qualifies)", simple))
  if (is.na(simple)) return(sprintf("scores (%s; no simple method qualifies)", score))
  sprintf("%s (%s minus %s: %.3f, SE %.4f%s)", say14(gap), simple, score, gap[[1L]], gap[[2L]],
          if (score %in% names(SAME)) paste0("; ", score, " is the same test as ", SAME[[score]]) else "")
}
# the best score by power, if it does not qualify: its gap to the best simple method. No part of the verdict
miss14 <- function(j, q) {
  a <- best14(j, "simple"); x <- j[j$kind == "score", ]; b <- x$method[which.max(x$power)]
  if (is.na(a) || x$qualified[x$method == b]) return(invisible())
  one <- function(p) { w <- q; w$power <- p; g <- gap14(w, a, b)
    sprintf("%s %.3f (SE %.4f)", paste(p, collapse = " and "), g[[1L]], g[[2L]]) }
  cat("The score with the highest power,", b, ", does not qualify.", a, "minus", b, ":",
      paste(c(one(q$power), if (length(q$power) > 1L) vapply(q$power, one, "")), collapse = "; "), "\n")
}
# what the package prints of the two best methods, and the gap in each condition; no part of the verdict
extra14 <- function(j, q) {
  b <- c(best14(j, "simple"), best14(j, "score")); if (all(is.na(b))) return(invisible()); b1 <- b[!is.na(b)]
  cat("Printed by the package now:", paste0(b1, ": ", printed14(b1), collapse = "; "), "\n")
  if (!anyNA(b) && length(q$power) > 1L) cat("By condition:", paste(vapply(q$power, function(p) { w <- q
          w$power <- p; g <- gap14(w, b[1L], b[2L])
          sprintf("%s %s (%.3f)", p, say14(g), g[[1L]]) }, ""), collapse = "; "), "\n")
}
# gate 5: the same claim in every program, in both directions
same2 <- unlist(lapply(TOTAL, function(o) { s <- SAME[names(SAME) %in% names(o$sum) & SAME %in% names(o$sum)]
  for (e in c("", "-")) { a <- paste0(names(s), e); b <- paste0(s, e); k <- a %in% names(o$sum) & b %in% names(o$sum)
    a <- a[k]; b <- b[k]
    if (length(a) && any(abs(c(o$sum[a] - o$sum[b],
        diag(o$cross)[a] - o$cross[cbind(a, b)])) > 1e-6)) return(paste("cell", o$l)) }
    NULL }))
sink(file.path(dest, "verdict.txt"), split = TRUE); options(width = 230)
show <- function(d) print(format(d, digits = 3), row.names = FALSE)
bcg <- bcg14(); g1 <- !length(bad); g2 <- min(KN$p) >= LIMIT2; g3 <- all(same == "TRUE")
g4 <- all(abs(bcg$got - bcg$published) <= 1e-4); g5 <- !length(same2)
cat(N, "programs per cell,", nrow(CELL), "cells;", round(minutes, 1), "minutes with", cores, "workers;",
    round(sum(vapply(out, `[[`, 0, "cpu")) / 60, 1), "minutes of processor time in the blocks\n")
cat("Gate 1, no block failed:", if (g1) "passed" else paste("FAILED:", bad[[1L]]$l, bad[[1L]]$error),
    "\nGate 2, known tau, exact power met:", if (g2) "passed" else "FAILED",
    "( smallest binomial p-value", signif(min(KN$p), 3), "of", nrow(KN), "comparisons; limit", signif(LIMIT2, 3),
        ")\nGate 3, scores and checks equal those of the package:",
        if (g3) "passed" else paste("FAILED:", paste(unique(same), collapse = "; ")),
    "\nGate 4, REML equals published results:", if (g4) "passed" else "FAILED",
        "\nGate 5, score tests that are a simple test make the same claims:",
        if (g5) "passed" else paste("FAILED:", paste(same2, collapse = "; ")), "\n")
print(rbind(got = round(bcg$got, 4), published = bcg$published))
answers <- character()
for (q in names(SETS)) { j <- judge14(SETS[[q]]); answers[q] <- call14(j, SETS[[q]]); cat("\nQuestion", q, "\n")
  show(j[order(j$kind, -j$power), ]); cat("Verdict:", answers[q], "\n"); extra14(j, SETS[[q]]); miss14(j, SETS[[q]]) }
again <- function(what, change) { w <- change(SETS[["3b revision of the spread"]])
  cat("Question 3b", what, "(reported, not the verdict):", call14(judge14(w), w), "\n") }
again("if the cells of `swap` did not count", function(w) { w$null <- "lateral"; w })
again("without the method `mid_abs`", function(w) { w$simple <- setdiff(w$simple, "mid_abs"); w })
again("without both", function(w) { w$null <- "lateral"; w$simple <- setdiff(w$simple, "mid_abs"); w })
w <- use[use$arm == "revision" & use$cond %in% c("wide", "narrow", "none", "swap"), ]
cat("\nQuestion 3b, claims that B improved on A, by condition (none: A states no spread, reported only)\n")
show(stats::aggregate(cbind(rate, opposite) ~ method + cond, w, mean))
ra <- A[A$arm == "ranking", ]; me <- unique(ra$method)
kind <- ifelse(me %in% c("pooled", "pooled_b2", "mae", "hits95", "constant", "z2"), "simple",
    ifelse(me %in% c("hq_scaled_mean", "tq_scaled", "tq"), "legacy", "score"))
rk <- do.call(rbind, lapply(seq_along(me), function(i) { x <- ra[ra$method == me[i], ]; lo <- x$rate + 2 * x$mc_se
      data.frame(method = me[i], kind = kind[i], power = mean(x$rate), lowest = min(x$rate),
  worse_than_coin = sum(lo < .5), calculated_right = mean(ER[, me[i]]), qualified = all(lo >= .5),
      printed = printed14(me[i])) }))
SETS$rank <- list(arm = "ranking", power = "rank"); answers["6 ranking"] <- call14(rk, SETS$rank)
b <- c(best14(rk, "simple"), best14(rk, "score")); names(rk)[3L] <- "right"
cat("\nQuestion 6 ranking of two programs\n"); show(rk[order(rk$kind, -rk$right), ])
cat("Verdict:", answers["6 ranking"], "\nPrinted by the package now:",
    paste0(b, ": ", rk$printed[match(b, rk$method)], collapse = "; "), "\n")
cat("\nQuestion 5, claims where nothing changed and the commitment is right: mean and largest rate, both directions\n")
nu <- use[use$arm == "detect" & use$cond == "null", ]; f <- function(x) c(mean = mean(x), max = max(x))
t5 <- stats::aggregate(any ~ method + each, nu, f); show(do.call(data.frame, t5))
cat("\nFive estimates, reported only\n"); k5 <- A[A$layout == "k5" & A$arm == "detect", ]
show(stats::aggregate(any ~ method + cond, k5[k5$cond != "through" & !is.na(k5$any), ], mean))
cat("\nRECORD:", if (!(g1 && g2 && g3 && g4 && g5)) "void" else paste(names(answers), answers, sep = ": ",
    collapse = "; "), "\n")
sink()
