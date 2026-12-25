# sim16-new-commitments: see protocol.md. Usage, from the repository root:
#   Rscript --vanilla studies/sim16-new-commitments/run.R OUT
# SIM16_WORKERS = number of processes (default 2).
# SIM16_TRY = programs per cell, for a test of the code with other seeds. SIM16_CELLS = R code that picks cells.
# Writes limits.csv, limits-crps.csv and layouts.csv (part A), rates.csv (part B, simulated) and verdict.txt to OUT.
# Finished blocks are kept in OUT/blocks, so a stopped run goes on where it was. A folder with blocks of another run
# (other seeds, number of programs, code, sheet or version of R) is refused.
args <- commandArgs(TRUE)
dest <- args[1]
stopifnot(!is.na(dest))
dir.create(file.path(dest, "blocks"), showWarnings = FALSE, recursive = TRUE)
CORES <- as.integer(Sys.getenv("SIM16_WORKERS", "2"))
TRY <- as.integer(Sys.getenv("SIM16_TRY", "0"))
N <- if (TRY) TRY else 8000L                                   # programs per cell
SIZE <- min(1000L, N)                                          # programs per block
START <- if (TRY) 17e7 else 26e7                               # seeds: START + 1000 * cell + block
LIMIT <- .075                                                  # largest accepted miss rate (a convention)
LOWER <- .025                                                  # lower end of the range, only reported
RS <- c(5L, 6L, 12L, 20L, 35L)                                 # numbers of relations

keep <- function(x, file) {                                    # a stopped run leaves no half-written file
  part <- paste0(file, ".part")
  saveRDS(x, part)
  invisible(file.rename(part, file))
}

# What the blocks of OUT depend on. A change of one of these needs an empty folder
check_folder <- function() {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  script <- gsub("~+~", " ", script, fixed = TRUE)
  package <- sort(list.files("R", "[.]R$", full.names = TRUE), method = "radix")
  setup <- list(start = START, programs = N, size = SIZE, R = R.version.string,
                files = unname(tools::md5sum(c(script, "inst/extdata/tpb.csv", package))))
  stopifnot(!anyNA(setup$files))
  file <- file.path(dest, "blocks", "setup.rds")
  if (!file.exists(file)) {
    if (length(list.files(file.path(dest, "blocks")))) stop("OUT/blocks holds an unknown run. Use an empty OUT")
    keep(setup, file)
  }
  if (!identical(readRDS(file), setup)) {
    stop("OUT holds blocks of another run: other seeds, programs, code, sheet or R. Use an empty OUT")
  }
}

# ---- commitments, layouts and cells ------------------------------------------------------------------------------

# u: stated SD. The error b of a commitment is normal with this mean and SD. The kinds in ODD are not normal: they have
# two groups with shares p.
# u = NA: the first estimate of the relation is the commitment, and its own variance is the stated one.
KIND <- list(
  theory       = list(u = .10, p = 1, mean = 0, sd = .10),               # stated SD right
  sure         = list(u = .05, p = 1, mean = 0, sd = .15),               # stated SD a third of the true one
  wild         = list(u = .10, p = 1, mean = 0, sd = .30),               # the same, with errors twice as large
  high         = list(u = .05, p = 1, mean = .15, sd = .05),             # all too high
  exact        = list(u = 0, p = 1, mean = 0, sd = 0),                   # stated without uncertainty, and right
  first        = list(u = NA, p = 1, mean = 0, sd = NA),                 # first estimate, unbiased
  `first-high` = list(u = NA, p = 1, mean = .15, sd = NA),               # first estimate, too high by .15
  mixed        = list(u = .10, p = c(.8, .2), mean = c(0, 0), sd = c(.05, .20)),     # variance as `theory`
  `one-sided`  = list(u = .10, p = c(.8, .2), mean = c(0, .25), sd = c(.05, .05)),   # one in five too high by .25
  rare         = list(u = .10, p = c(.95, .05), mean = c(0, .50), sd = c(.05, .05))) # one in twenty too high by .50
ODD <- c("mixed", "one-sided", "rare")
is_first <- function(kind) is.na(KIND[[kind]]$u)

# SEs from .04 to .12, in an order that differs between relations
spread <- function(n, r) {
  k <- if (n %% 7L == 0L) n + 1L else n
  .08 * seq(.5, 1.5, length.out = k)[((seq_len(n) - 1L) * 7L + r) %% k + 1L]
}
regular <- function(sizes, shared = FALSE, scale = 1) lapply(seq_along(sizes), function(r) {
  n <- sizes[r]
  id <- if (shared) paste0("s", seq_len(n)) else paste0("s", r, "_", seq_len(n))
  list(se = scale * spread(n, r), year = seq_len(n), source = id, test = seq_len(n) > 1L)
})
FINE <- .35                                                    # SEs of the `fine` layouts: mean .028 instead of .08
uneven <- function(R) as.integer(round(exp(seq(log(5), log(40), length.out = R))))
# The relations of the bundled sheet that have scored rows, with their SEs, years and sources. Row 1 is the commitment.
sheet_layout <- function() {
  file <- system.file("extdata", "tpb.csv", package = "qtpR")
  d <- suppressWarnings(qtp(qtp_read(file), commitment = "provided"))$rows
  d <- d[!is.na(d$estimate) & !is.na(d$se), ]
  scored <- unique(d$relation[d$included & !is.na(d$skill_crps)])
  lapply(scored, function(r) {
    x <- d[d$relation == r, ]
    x <- x[order(!x$same_source, x$year), ]
    stopifnot(sum(x$same_source) == 1L, x$estimate[1L] == x$delta[1L], x$year[1L] == min(x$year))
    list(se = x$se, year = x$year, source = x$source_id, test = x$included)
  })
}
make_layouts <- function(sheet) {
  name <- function(x, prefix, R) stats::setNames(x, paste0(prefix, R))
  long <- c(5L, 6L, 12L, 35L)
  few <- c(5L, 6L, 12L)
  big <- vapply(sheet, function(l) length(l$se) >= 5L, NA)
  c(name(lapply(RS, function(R) regular(rep(5L, R))), "short", RS),
    name(lapply(RS, function(R) regular(rep(10L, R))), "equal", RS),
    name(lapply(long, function(R) regular(rep(30L, R))), "long", long),
    name(lapply(RS, function(R) regular(uneven(R))), "uneven", RS),
    list(sheet = sheet[big], `sheet-all` = sheet),
    name(lapply(RS, function(R) regular(rep(10L, R), TRUE)), "shared", RS),
    name(lapply(few, function(R) regular(rep(10L, R), scale = FINE)), "fine-equal", few),
    name(lapply(few, function(R) regular(rep(30L, R), scale = FINE)), "fine-long", few))
}
# Tau of every relation. varying: evenly spread from 0 to .20, unrelated to size.
# by-size: the same values, large in small relations
taus <- function(level, layout) {
  R <- length(layout)
  size <- lengths(lapply(layout, `[[`, "se"))
  place <- switch(level, varying = rank((seq_len(R) * .6180339887) %% 1),
                  `by-size` = rank(-size, ties.method = "first"))
  if (is.null(place)) rep(as.numeric(level), R) else .2 * (place - .5) / R
}
cross <- function(...) expand.grid(..., stringsAsFactors = FALSE)
make_cells <- function(layouts) {
  main <- grep("shared|all|fine", names(layouts), invert = TRUE, value = TRUE)
  fine <- grep("fine", names(layouts), value = TRUE)
  reported <- setdiff(names(KIND), c("wild", "one-sided", "rare"))
  equal <- paste0("equal", RS)
  shared <- paste0("shared", RS)
  unequal <- c(paste0("uneven", RS), "sheet")
  rbind(
    cbind(arm = "main", cross(layout = main, kind = names(KIND), tau = c("0.05", "0.15", "varying"))),
    cbind(arm = "main", cross(layout = unequal, kind = names(KIND), tau = "by-size")),
    cbind(arm = "main", cross(layout = fine, kind = names(KIND), tau = c("0.05", "0.15"))),
    cbind(arm = "shared", cross(layout = c(shared, "sheet"), kind = c("theory", "sure", "exact"),
                                tau = c("0.05", "0.15", "varying"))),
    cbind(arm = "one source", cross(layout = shared, kind = c("theory", "first"), tau = c("0.05", "0.15"))),
    cbind(arm = "founders of the sheet", cross(layout = "sheet", kind = c("first", "first-high"),
                                               tau = c("0.05", "0.15", "varying"))),
    cbind(arm = "chosen", cross(layout = equal, kind = c("theory", "first"), tau = c("0.05", "0.15"))),
    cbind(arm = "small too", cross(layout = "sheet-all", kind = reported, tau = c("0.05", "0.15", "varying"))),
    cbind(arm = "known tau", cross(layout = c("equal6", "uneven12", "sheet"), kind = names(KIND), tau = "0.15")))
}
# Fixed facts of a layout. later: rows that show the error of the commitment. row: rows with a skill.
# real: is the reference more than the commitment itself? count: does the relation count for the mean over commitments?
prepare <- function(layout, first) lapply(layout, function(l) {
  l$before <- outer(l$year, l$year, `>`) * 1
  earlier <- rowSums(l$before)
  l$later <- if (first) which(l$test) else seq_along(l$se)
  l$row <- l$later[earlier[l$later] > 0]
  l$real <- if (first) earlier[l$row] > 1 else rep(TRUE, length(l$row))
  l$count <- any(l$real)
  l
})

# ---- expected scores for a known tau -----------------------------------------------------------------------------

# Mean of |X| when X is normal with mean m and variance w
mean_abs <- function(m, w) sqrt(2 * w / pi) * exp(-m^2 / (2 * w)) + m * (1 - 2 * stats::pnorm(-m / sqrt(w)))
# Expected CRPS and log score of N(forecast, s2) when the error of the forecast has mean m and variance w
expected_crps <- function(m, w, s2) mean_abs(m, w + s2) - sqrt(s2 / pi)
expected_log <- function(m, w, s2) -log(2 * pi * s2) / 2 - (w + m^2) / (2 * s2)
# Per row with a skill: variance v of the later study, forecast variances sc2 (commitment) and sr2 (reference), and the
# weight a of the commitment in the reference
row_facts <- function(l, tau, kind) {
  first <- is_first(kind)
  v <- l$se^2 + tau^2
  w <- 1 / v
  W <- drop(l$before %*% w)
  u2 <- if (first) v[1L] else KIND[[kind]]$u^2
  a <- if (first) l$before[, 1L] * w[1L] / W else 0 * v
  data.frame(v = v, sc2 = v + u2, sr2 = v + 1 / W, a = a, rest = v + 1 / W - a^2 * u2 * first, own = u2)[l$row, ]
}
# Expected skill of every row when the errors of the commitments have mean m and SD sd (sd = 0: one given error m)
expected_skill <- function(f, m, sd) cbind(
  crps = expected_crps(f$a * m, f$rest + f$a^2 * sd^2, f$sr2) - expected_crps(m, f$v + sd^2, f$sc2),
  log = expected_log(m, f$v + sd^2, f$sc2) - expected_log(f$a * m, f$rest + f$a^2 * sd^2, f$sr2))
groups <- function(kind, f) {                                  # groups of a kind: share, mean and SD of the errors
  k <- KIND[[kind]]
  data.frame(p = k$p, mean = k$mean, sd = if (is_first(kind)) sqrt(f$own[1L]) else k$sd)
}
row_target <- function(l, tau, kind) {
  f <- row_facts(l, tau, kind)
  g <- groups(kind, f)
  Reduce(`+`, lapply(seq_len(nrow(g)), function(i) g$p[i] * expected_skill(f, g$mean[i], g$sd[i])))
}
targets <- function(lay, tau, kind) {
  skill <- Map(row_target, lay, tau, kind)
  count <- vapply(lay, `[[`, NA, "count")
  each <- Map(function(x, l) colMeans(x[l$real, , drop = FALSE]), skill[count], lay[count])
  error <- do.call(rbind, Map(function(l, t) {
    g <- groups(kind, row_facts(l, t, kind))
    c(sum(g$p * g$mean), sum(g$p * (g$mean^2 + g$sd^2)))
  }, lay[count], tau[count]))
  middle <- mean(error[, 1L])
  square <- mean(error[, 2L])
  list(relation = colMeans(do.call(rbind, each)), row = colMeans(do.call(rbind, skill)),
       error = c(mean = middle, sd = sqrt(square - middle^2), typical = sqrt(square)))
}

# ---- drawing and scoring programs --------------------------------------------------------------------------------

# study, commit: correlation between relations of the deviations of one source, and of the errors of the commitments
draw <- function(lay, tau, kind, n, study = 0, commit = 0) {
  k <- KIND[[kind]]
  first <- is_first(kind)
  source <- unique(unlist(lapply(lay, `[[`, "source")))
  common <- if (study > 0) matrix(stats::rnorm(n * length(source)), n, dimnames = list(NULL, source))
  common_b <- if (commit > 0) stats::rnorm(n)
  Map(function(l, t) {
    z <- matrix(stats::rnorm(n * length(l$se)), n)
    if (study > 0) z <- sqrt(study) * common[, l$source] + sqrt(1 - study) * z
    y <- z * rep(sqrt(l$se^2 + t^2), each = n)
    if (first) {
      y[, 1L] <- y[, 1L] + k$mean
      return(list(y = y, b = y[, 1L]))
    }
    group <- if (length(k$p) > 1L) sample(length(k$p), n, TRUE, k$p) else 1L
    e <- stats::rnorm(n)
    if (commit > 0) e <- sqrt(commit) * common_b + sqrt(1 - commit) * e
    list(y = y, b = k$mean[group] + k$sd[group] * e)
  }, lay, tau)
}
crps <- function(y, m, s) {
  z <- (y - m) / s
  s * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi))
}
tau_dl <- function(y, se) {                                    # DerSimonian-Laird, one value per program
  w <- 1 / se^2
  m <- drop(y %*% w) / sum(w)
  sqrt(pmax(0, (drop((y - m)^2 %*% w) - (length(se) - 1)) / (sum(w) - sum(w^2) / sum(w))))
}
# Error of the commitment against the pooled later studies, with two variances of the pooled mean. var: 1 / sum of the
# weights. var_t: the variance that gives a normal test the p-value of the relation's own t test (Hartung-Knapp)
pooled_error <- function(l, d, w) {
  w <- w[, l$later, drop = FALSE]
  y <- d$y[, l$later, drop = FALSE]
  W <- rowSums(w)
  m <- rowSums(w * y) / W
  df <- ncol(y) - 1
  b <- d$b - m
  var_t <- 1 / W
  if (df > 0) {
    q <- rowSums(w * (y - m)^2) / (df * W)
    z <- stats::qnorm(stats::pt(-abs(b) / sqrt(q), df, log.p = TRUE), log.p = TRUE)
    ok <- is.finite(z) & z != 0
    var_t[ok] <- (b[ok] / z[ok])^2
  }
  list(error = b, var = 1 / W, var_t = var_t, share = w / W, off = d$b - y)
}
# Scores of all programs for one relation, as qtp() gives them. tau = NULL: estimated from the relation (the default)
score_one <- function(l, d, kind, tau = NULL) {
  first <- is_first(kind)
  t <- if (is.null(tau)) tau_dl(d$y, l$se) else rep(tau, nrow(d$y))
  v <- outer(t^2, l$se^2, `+`)
  w <- 1 / v
  j <- l$row
  W <- tcrossprod(w, l$before)[, j, drop = FALSE]
  ref <- tcrossprod(w * d$y, l$before)[, j, drop = FALSE] / W
  own <- if (first) v[, 1L] else rep(KIND[[kind]]$u^2, length(t))
  y <- d$y[, j, drop = FALSE]
  v <- v[, j, drop = FALSE]
  sc <- sqrt(v + own)
  sr <- sqrt(v + 1 / W)
  a <- if (first) w[, 1L] / W else 0 * v
  c(list(crps = crps(y, ref, sr) - crps(y, d$b, sc), tau = t, v = v, sc = sc, sr = sr, a = a, rest = sr^2 - a^2 * own,
         log = stats::dnorm(y, d$b, sc, log = TRUE) - stats::dnorm(y, ref, sr, log = TRUE)), pooled_error(l, d, w))
}
score_all <- function(lay, x, kind, tau = NULL) {
  if (is.null(tau)) Map(function(l, d) score_one(l, d, kind), lay, x) else
    Map(function(l, d, t) score_one(l, d, kind, t), lay, x, tau)
}
# Of two programs, keep in every relation the commitment with the higher mean skill
better_of <- function(s, other, lay) Map(function(a, b, l) {
  mean_skill <- function(x) rowMeans(x$crps[, l$real, drop = FALSE])
  swap <- mean_skill(b) > mean_skill(a)
  for (part in names(a)) {
    if (is.matrix(a[[part]])) a[[part]][swap, ] <- b[[part]][swap, ]
    if (!is.matrix(a[[part]])) a[[part]][swap] <- b[[part]][swap]
  }
  a
}, s, other, lay)

# ---- the candidate intervals -------------------------------------------------------------------------------------

around <- function(estimate, se, df) {
  half <- stats::qt(.975, df) * se
  cbind(estimate, estimate - half, estimate + half)
}
# Variance of a weighted mean clustered by g, with the factor G / (G - 1). E: deviations from the mean (programs x rows)
clustered <- function(E, w, g) {
  S <- rowsum(t(E) * w, g, reorder = FALSE)
  nrow(S) / (nrow(S) - 1) * colSums(S^2)
}
# Two-way clustering (Cameron, Gelbach & Miller, 2011). When it is below the value by relation, that value is used
two_way <- function(E, w, relation, source) {
  by <- clustered(E, w, relation)
  both <- clustered(E, w, paste(relation, source))
  pmax(by, by + clustered(E, w, source) - both)
}
means_by <- function(X, g) t(rowsum(t(X), g, reorder = FALSE) / as.vector(table(factor(g, unique(g)))))
within_variance <- function(X, M, g) rowSums((X - M[, g, drop = FALSE])^2) / (ncol(X) - ncol(M))
# CR2 for a mean over rows, clustered by relation (Pustejovsky & Tipton, 2018). M: relation means, n: rows per relation
cr2_independent <- function(M, n) {                            # working model: independent rows with one variance
  h <- n / sum(n)
  m <- drop(M %*% h)
  G <- (diag(n, length(n)) - tcrossprod(n) / sum(n)) / sqrt(tcrossprod(1 - h))
  around(m, sqrt(drop((M - m)^2 %*% (h^2 / (1 - h)))), sum(diag(G))^2 / sum(G^2))
}
cr2_exchangeable <- function(M, n, within) {                   # working model: rows of a relation correlate by rho
  h <- n / sum(n)
  R <- length(n)
  m <- drop(M %*% h)
  size <- (sum(n) - sum(n^2) / sum(n)) / (R - 1)
  between <- pmax(0, (drop((M - m)^2 %*% n) / (R - 1) - within) / size)
  rho <- between / (between + within)
  psi <- rho + outer(1 - rho, 1 / n)                           # variance of a relation mean under the working model
  S <- drop(psi %*% h^2)
  A <- rep(h^2, each = nrow(M)) * psi / (psi * rep(1 - 2 * h, each = nrow(M)) + S)
  C <- psi * rep(h, each = nrow(M))
  trace <- rowSums(A * (psi + S - 2 * C))
  a0 <- rowSums(A)
  a1 <- rowSums(A * C)
  squares <- S^2 * a0^2 + 2 * a0 * rowSums(A * C^2) - 4 * S * a0 * a1 + 2 * a1^2 +
    rowSums(A^2 * ((psi + S - 2 * C)^2 - (S - 2 * C)^2))
  around(m, sqrt(rowSums(A * (M - m)^2)), trace^2 / squares)
}
# The t2 >= 0 with Q(t2) = target, where Q(t2) = sum (b - centre)^2 / (v + t2) falls in t2 (0 when Q(0) <= target).
# centred: the centre is the weighted mean; otherwise it is 0. One value per program: Newton steps on 1 / Q, and the
# middle of the bracket when a step leaves it
solve_q <- function(b, v, target, centred) {
  top <- rowSums((b - centred * rowMeans(b))^2) / target       # Q is below the target there
  low <- t2 <- numeric(nrow(b))
  open <- seq_len(nrow(b))
  for (step in 0:200) {
    w <- 1 / (v[open, , drop = FALSE] + t2[open])
    e <- b[open, , drop = FALSE]
    if (centred) e <- e - rowSums(w * e) / rowSums(w)
    q <- rowSums(w * e^2)
    above <- q > target
    if (step == 0L) {                                          # Q(0) at or below the target: 0
      open <- open[above]
      if (!length(open)) break
      w <- w[above, , drop = FALSE]
      e <- e[above, , drop = FALSE]
      q <- q[above]
      above <- above[above]
    }
    low[open[above]] <- t2[open[above]]
    top[open[!above]] <- t2[open[!above]]
    new <- t2[open] + (1 / target - 1 / q) * q^2 / rowSums(w^2 * e^2)
    out <- !(new > low[open] & new < top[open])
    new[out] <- ((low + top) / 2)[open[out]]
    done <- abs(new - t2[open]) <= 1e-10 * new
    t2[open] <- new
    open <- open[!done]
    if (!length(open)) break
  }
  t2[open] <- NA                                               # not solved: counts as a failure (gate 1)
  t2
}
t_interval <- function(M) {
  R <- ncol(M)
  around(rowMeans(M), sqrt(rowSums((M - rowMeans(M))^2) / (R - 1) / R), R - 1)
}
# Two intervals for the mean of skewed values, one row of M per program.
# The t interval after Hall's cubic transformation of t, with the skewness g of the values
hall <- function(M) {
  R <- ncol(M)
  m <- rowMeans(M)
  g <- rowMeans((M - m)^3) / rowMeans((M - m)^2)^1.5
  s <- sqrt(rowSums((M - m)^2) / (R - 1))
  back <- function(t) {
    x <- 1 + g * (t / sqrt(R) - g / (6 * R))
    ifelse(abs(g) < 1e-6, t / sqrt(R), 3 / g * (sign(x) * abs(x)^(1 / 3) - 1))
  }
  crit <- stats::qt(.975, R - 1)
  cbind(m, m - s * back(crit), m - s * back(-crit))
}
# Bootstrap-t with 999 resamples. All programs of a block share the resampling numbers
bootstrap_t <- function(M) {
  R <- ncol(M)
  m <- rowMeans(M)
  D <- M - m
  square <- rowSums(D^2) / (R - 1)
  share <- stats::rmultinom(999L, R, rep(1 / R, R)) / R
  shift <- D %*% share
  variance <- (D^2 %*% share - shift^2) / (R - 1)
  variance[variance < 1e-12 * square] <- 0                     # one value drawn R times: t is infinite
  t <- shift / sqrt(variance)
  q <- apply(t, 1L, function(x) sort(x, partial = c(25L, 975L))[c(25L, 975L)])
  cbind(m, m - q[2L, ] * sqrt(square / R), m - q[1L, ] * sqrt(square / R))
}
# Mean error, clustered by relation and by source: every error is a weighted mean of (commitment - later estimate)
error_two_way <- function(s, lay) {
  R <- length(s)
  middle <- rowMeans(do.call(cbind, lapply(s, `[[`, "error")))
  E <- do.call(cbind, lapply(s, function(d) d$share * (d$off - middle) / R))
  source <- unlist(lapply(lay, function(l) l$source[l$later]))
  relation <- rep(seq_len(R), lengths(lapply(lay, `[[`, "later")))
  around(middle, sqrt(two_way(E, 1, relation, source)), min(R, length(unique(source))) - 1)
}
hartung_knapp <- function(M, V) {                              # random-effects mean with the Paule-Mandel variance
  R <- ncol(M)
  w <- 1 / (V + solve_q(M, V, R - 1, TRUE))
  m <- rowSums(w * M) / rowSums(w)
  around(m, sqrt(rowSums(w * (M - m)^2) / ((R - 1) * rowSums(w))), R - 1)
}
# SD of the errors (centred, Q-profile) or typical error (around 0): estimate, lower and upper limit, as squares
error_squares <- function(b, V, centred) {
  df <- ncol(b) - centred
  at <- function(target) solve_q(b, V, target, centred)
  cbind(at(df), at(stats::qchisq(.975, df)), at(stats::qchisq(.025, df)))
}
# Expected CRPS skill of every row (programs x rows) when the mean squared error of the commitments is B2 and their mean
# error 0, at the estimated tau
crps_rows <- function(s, B2) do.call(cbind, lapply(s, function(d) {
  ref <- d$sr / sqrt(pi)                                       # the commitment is not part of the reference
  if (any(d$a > 0)) ref <- sqrt(2 / pi) * sqrt(d$rest + d$a^2 * B2 + d$sr^2) - ref
  ref - sqrt(2 / pi) * sqrt(d$v + B2 + d$sc^2) + d$sc / sqrt(pi)
}))
# The mean expected log skill with row weights w is linear in B2: programs x columns of B2
log_mean <- function(s, B2, w) {
  start <- do.call(cbind, lapply(s, function(d) {
    log(d$sr) - log(d$sc) + d$rest / (2 * d$sr^2) - d$v / (2 * d$sc^2)
  }))
  slope <- do.call(cbind, lapply(s, function(d) 1 / (2 * d$sc^2) - d$a^2 / (2 * d$sr^2)))
  drop(start %*% w) - drop(slope %*% w) * B2
}
# The two-part interval: the clustered interval for these commitments, and the interval of the typical error for the
# difference between them and their kind. at: mean expected skill at the estimate, the lower and the upper limit of the
# typical error. The two distances are joined as in Zou (2007, equations 11 and 12)
combined <- function(X, w, source, at) {
  m <- drop(X %*% w)
  half <- stats::qt(.975, length(unique(source)) - 1) * sqrt(clustered(X - m, w, source))
  cbind(m, m - sqrt(half^2 + (at[, 1L] - at[, 3L])^2), m + sqrt(half^2 + (at[, 2L] - at[, 1L])^2))
}
candidates <- function(s, lay) {
  rows <- lengths(lapply(lay, `[[`, "row"))
  relation <- rep(seq_along(lay), rows)
  source <- unlist(lapply(lay, function(l) l$source[l$row]))
  real <- unlist(lapply(lay, `[[`, "real"))
  X <- do.call(cbind, lapply(s, `[[`, "crps"))
  L <- do.call(cbind, lapply(s, `[[`, "log"))
  count <- vapply(lay, `[[`, NA, "count")
  b <- do.call(cbind, lapply(s[count], `[[`, "error"))
  V <- do.call(cbind, lapply(s[count], `[[`, "var"))
  Vt <- do.call(cbind, lapply(s[count], `[[`, "var_t"))
  # over rows
  n <- ncol(X)
  w <- rep(1 / n, n)
  M <- means_by(X, relation)
  E <- X - rowMeans(X)
  Gs <- length(unique(source))
  B2 <- error_squares(b, Vt, FALSE)
  expected <- lapply(1:3, function(i) crps_rows(s, B2[, i]))
  at <- vapply(expected, function(x) drop(x %*% w), numeric(nrow(X)))
  out <- list(
    `row skill/printed` = around(rowMeans(X), sqrt(clustered(E, w, source)), Gs - 1),
    `row skill/CR2` = cr2_independent(M, rows),
    `row skill/CR2 exchangeable` = cr2_exchangeable(M, rows, within_variance(X, M, relation)),
    `row skill/two-way` = around(rowMeans(X), sqrt(two_way(E, w, relation, source)), min(length(rows), Gs) - 1),
    `row skill/combined` = combined(X, w, source, at))
  # over relations: only rows whose reference holds more than the commitment
  each <- tabulate(relation[real], length(lay))
  w <- 1 / (sum(count) * each[relation[real]])
  id <- relation[real]
  at <- vapply(expected, function(x) drop(x[, real, drop = FALSE] %*% w), numeric(nrow(X)))
  s <- thin(s, lay)
  X <- X[, real, drop = FALSE]
  L <- L[, real, drop = FALSE]
  source <- source[real]
  M <- means_by(X, id)
  R <- ncol(M)
  within <- within_variance(X, M, match(id, unique(id)))
  c(out, list(
    `mean skill/t` = t_interval(M),
    `mean skill/Hall` = hall(M),
    `mean skill/bootstrap-t` = bootstrap_t(M),
    `mean skill/two-way` = around(rowMeans(M), sqrt(two_way(X - rowMeans(M), w, id, source)),
                                  min(R, length(unique(source))) - 1),
    `mean skill/Hartung-Knapp` = hartung_knapp(M, outer(within, 1 / each[count])),
    `mean skill/errors` = at[, c(1L, 3L, 2L)],
    `mean skill/combined` = combined(X, w, source, at),
    `log skill/t` = t_interval(means_by(L, id)),
    `log skill/Hall` = hall(means_by(L, id)),
    `log skill/combined` = combined(L, w, source, log_mean(s, B2, w)),
    `mean error/t` = t_interval(b),
    `mean error/Hall` = hall(b),
    `mean error/two-way` = error_two_way(s, lay[count]),
    `mean error/Hartung-Knapp` = hartung_knapp(b, V),
    `SD of errors/chi2` = sqrt(error_squares(b, V, TRUE)),
    `SD of errors/chi2-t` = sqrt(error_squares(b, Vt, TRUE)),
    `typical error/chi2` = sqrt(error_squares(b, V, FALSE)),
    `typical error/chi2-t` = sqrt(B2)))
}
# The scored rows whose reference holds more than the commitment
thin <- function(s, lay) {
  count <- vapply(lay, `[[`, NA, "count")
  Map(function(d, l) {
    for (part in c("v", "sc", "sr", "a", "rest")) d[[part]] <- d[[part]][, l$real, drop = FALSE]
    d
  }, s[count], lay[count])
}

# ---- blocks of programs ------------------------------------------------------------------------------------------

target_of <- function(g) {                                     # the true value for every candidate
  lay <- prepare(LAYOUT[[g$layout]], is_first(g$kind))
  t <- targets(lay, taus(g$tau, LAYOUT[[g$layout]]), g$kind)
  c(`row skill` = t$row[["crps"]], `mean skill` = t$relation[["crps"]], `log skill` = t$relation[["log"]],
    `mean error` = t$error[["mean"]], `SD of errors` = t$error[["sd"]], `typical error` = t$error[["typical"]])
}
programs_of <- function(g, n) {                                # scores of n programs of a cell
  lay <- prepare(LAYOUT[[g$layout]], is_first(g$kind))
  tau <- taus(g$tau, LAYOUT[[g$layout]])
  study <- if (g$arm %in% c("shared", "one source", "founders of the sheet")) .5 else 0
  commit <- if (g$arm == "one source" && !is_first(g$kind)) .5 else 0
  one <- function() score_all(lay, draw(lay, tau, g$kind, n, study, commit), g$kind, if (g$arm == "known tau") tau)
  s <- one()
  if (g$arm == "chosen") s <- better_of(s, one(), lay)
  list(s = s, lay = lay)
}
run_block <- function(t) {
  file <- file.path(dest, "blocks", sprintf("%04d-%02d.rds", t$cell, t$block))
  if (file.exists(file)) return(readRDS(file))
  begun <- proc.time()[["user.self"]]
  set.seed(START + 1000 * t$cell + t$block, kind = "L'Ecuyer-CMRG")
  g <- CELL[t$cell, ]
  p <- programs_of(g, SIZE)
  x <- candidates(p$s, p$lay)
  truth <- target_of(g)[sub("/.*", "", names(x))]
  small <- 1e-12                                               # rounding, for true values at the edge (0)
  out <- do.call(rbind, Map(function(i, k, name) {
    ok <- stats::complete.cases(i)
    data.frame(cell = t$cell, name = name, target = k, programs = sum(ok), failed = sum(!ok),
               low = sum(i[ok, 3L] < k - small), high = sum(i[ok, 2L] > k + small),
               negative = sum(i[ok, 3L] < 0), positive = sum(i[ok, 2L] > 0), sum = sum(i[ok, 1L]),
               square = sum(i[ok, 1L]^2), width = stats::median(i[ok, 3L] - i[ok, 2L]))
  }, x, truth, names(x)))
  out$seconds <- proc.time()[["user.self"]] - begun
  rownames(out) <- NULL
  keep(out, file)
  out
}

# ---- part A: calculated without simulation -----------------------------------------------------------------------

# The limit of very many later studies: the mean log skill of relation r is c - a b_r^2 without noise. All intervals
# from relation means are then the t interval for R squares of normal errors. P(miss) is given for
# Q = sum(Z^4) / sum(Z^2)^2, which is independent of sum(Z^2). low: the interval is below the true mean square, so the
# skill looks too good
miss_given_q <- function(q, R) {
  h <- stats::qt(.975, R - 1) * sqrt(pmax(0, q - 1 / R) / ((R - 1) * R))
  upper <- ifelse(1 / R > h, 1 / pmax(1 / R - h, 1e-300), Inf)
  cbind(low = stats::pchisq(1 / (1 / R + h), R), high = stats::pchisq(upper, R, lower.tail = FALSE))
}
# Mean of a function of Q over its law: Q_m = B^2 + (1 - B)^2 Q_(m-1), B ~ Beta(1/2, (m-1)/2), Q_1 = 1
# The grid is finer near 0, where Q lies when R is large. An even grid of 500 steps gave .0014 too much with R = 62
limit_t <- function(R, K = 1000L) {
  grid <- seq(0, 1, length.out = K + 1L)^2
  value <- miss_given_q(pmax(grid, 1 / R), R)
  p <- (seq_len(K) - .5) / K
  for (m in R:2) {
    B <- stats::qbeta(p, .5, (m - 1) / 2)
    inner <- outer(grid, (1 - B)^2) + rep(B^2, each = K + 1L)
    value <- apply(value, 2L, function(f) rowMeans(matrix(stats::approx(grid, f, inner)$y, K + 1L)))
  }
  value[K + 1L, ]
}
# P(a1 X1 + a2 X2 <= x) for independent chi-squares with d1 and d2 degrees of freedom
two_squares <- function(x, a1, d1, a2, d2) {
  if (d1 == 0) return(stats::pchisq(x / a2, d2))
  if (d2 == 0) return(stats::pchisq(x / a1, d1))
  inner <- function(p) stats::pchisq((x - a2 * stats::qchisq(p, d2)) / a1, d1)
  stats::integrate(inner, 0, 1, rel.tol = 1e-8, subdivisions = 500L)$value
}
# P(sum of (sqrt(a) Z + sqrt(c))^2 <= x) for independent standard normal Z: Imhof's inversion integral, from memory,
# checked in gate 5 against pchisq() and two_squares()
weighted_squares <- function(x, a, c = 0 * a) {
  f <- function(u) {
    U <- outer(a, u)
    s <- 1 + U^2
    angle <- colSums(atan(U) + outer(c, u) / s) / 2 - x * u / 2
    sin(angle) / (u * exp(colSums(log(s) / 4 + U * outer(c, u) / (2 * s))))
  }
  .5 - stats::integrate(f, 0, Inf, rel.tol = 1e-7, subdivisions = 5000L)$value / pi
}
outside <- function(R, cdf) 1 - cdf(stats::qchisq(.975, R)) + cdf(stats::qchisq(.025, R))
# Misses of the interval of the typical error in the limit
typical_biased <- function(R) {                                # the worst share x of the mean error in the mean square
  one <- function(x) outside(R, function(q) stats::pchisq(q / (1 - x), R, ncp = R * x / (1 - x)))
  max(vapply(seq(0, .99, .01), one, 0))
}
# The same with unequal variances V of the pooled later studies: the largest rate of 60 sets, random or extreme
typical_unequal <- function(R) {
  one <- function(i) {
    V <- switch(1L + i %% 3L, exp(stats::runif(R, log(.0001), log(.05))), c(.0001, rep(.05, R - 1L)),
                c(rep(.0001, R - 1L), .05))
    middle <- stats::runif(1L, 0, .3)
    spread <- stats::runif(1L, .02, .1)
    m <- middle^2 + spread^2
    outside(R, function(q) weighted_squares(q, (V + spread^2) / (V + m), middle^2 / (V + m)))
  }
  max(vapply(1:60, one, 0))
}
# First estimates whose errors have the variances v1, when one variance (their mean) is taken for all
typical_first <- function(v1) outside(length(v1), function(q) weighted_squares(q, v1 / mean(v1)))
typical_mixed <- function(R) {
  k <- KIND$mixed
  a <- k$sd^2 / sum(k$p * k$sd^2)
  one <- function(j) stats::dbinom(j, R, k$p[2L]) * outside(R, function(q) two_squares(q, a[2L], j, a[1L], R - j))
  sum(vapply(0:R, one, 0))
}
typical_correlated <- function(R, rho) outside(R, function(q) two_squares(q, 1 + (R - 1) * rho, 1, 1 - rho, R - 1))
mean_correlated <- function(R, rho) {
  crit <- stats::qt(.975, R - 1) * sqrt((1 - rho) / (1 + (R - 1) * rho))
  2 * stats::pt(-crit, R - 1)
}
# The t interval of the mean error for a kind of two groups with one SD. Given that j of R commitments are in the second
# group, the mean and the sum of squares around it are independent, and the second is a noncentral chi-square
mean_error_groups <- function(R, k, K = 200L) {
  stopifnot(k$sd[1L] == k$sd[2L])
  distance <- diff(k$mean) / k$sd[1L]
  p <- (seq_len(K) - .5) / K
  one <- function(j) {
    square <- stats::qchisq(p, R - 1, ncp = j * (R - j) / R * distance^2)
    half <- stats::qt(.975, R - 1) * sqrt(square / (R - 1))
    shift <- (j / R - k$p[2L]) * distance * sqrt(R)
    mean(stats::pnorm(-half - shift) + stats::pnorm(shift - half))
  }
  share <- stats::dbinom(0:R, R, k$p[2L])
  likely <- share > 1e-9
  sum(share[likely] * vapply((0:R)[likely], one, 0))
}
# The smallest ratio of the two limits of the typical error among intervals from the sum of squares that miss in .05
shortest_ratio <- function(R) {
  ratio <- function(p) stats::qchisq(.95 + p, R) / stats::qchisq(p, R)
  sqrt(stats::optimize(ratio, c(1e-5, .05 - 1e-6), tol = 1e-9)$objective)
}
# The same limit, simulated for intervals and errors without a formula: mean log skill (skill_) and mean error (error_)
draw_errors <- function(kind, n, R) {
  k <- KIND[[kind]]
  group <- sample(length(k$sd), n * R, TRUE, k$p)
  matrix(stats::rnorm(n * R, k$mean[group], k$sd[group]), n)
}
misses <- function(i, truth) mean(i[, 2L] > truth | i[, 3L] < truth)
limit_simulated <- function(R, times = 20L) {
  one <- function(i) {
    out <- c()
    for (kind in c("theory", "mixed")) {
      X <- -draw_errors(kind, 1000L, R)^2
      truth <- -sum(KIND[[kind]]$p * KIND[[kind]]$sd^2)
      rates <- c(t = misses(t_interval(X), truth), Hall = misses(hall(X), truth), boot = misses(bootstrap_t(X), truth))
      out <- c(out, stats::setNames(rates, paste("skill", names(rates), kind, sep = "_")))
    }
    for (kind in ODD) {
      b <- draw_errors(kind, 1000L, R)
      truth <- sum(KIND[[kind]]$p * KIND[[kind]]$mean)
      rates <- c(t = misses(t_interval(b), truth), Hall = misses(hall(b), truth))
      out <- c(out, stats::setNames(rates, paste("error", names(rates), sub("-", "_", kind), sep = "_")))
    }
    out
  }
  rowMeans(vapply(seq_len(times), one, numeric(12L)))
}
limits <- function(R) {
  file <- file.path(dest, "blocks", sprintf("limit-%02d.rds", R))
  if (file.exists(file)) return(readRDS(file))
  set.seed(START - 100L + R, kind = "L'Ecuyer-CMRG")
  t <- limit_t(R)
  even <- (seq_len(R) - .5) / R
  out <- data.frame(relations = R, t_skill_too_good = t[["low"]], t_skill_too_bad = t[["high"]], t_miss = sum(t),
                    typical_normal = .05, typical_biased = typical_biased(R), typical_unequal = typical_unequal(R),
                    typical_mixed = typical_mixed(R), typical_same_source = typical_correlated(R, .5),
                    typical_first_se = typical_first((.04 + .08 * even)^2 + .05^2),
                    typical_first_tau = typical_first(.08^2 + (.2 * even)^2),
                    mean_error_same_source = mean_correlated(R, .5),
                    mean_error_one_sided = mean_error_groups(R, KIND$`one-sided`),
                    mean_error_rare = mean_error_groups(R, KIND$rare),
                    typical_upper_by_lower = sqrt(stats::qchisq(.975, R) / stats::qchisq(.025, R)),
                    typical_shortest_ratio = shortest_ratio(R),
                    none_of_the_worst_twentieth = .95^R, t(limit_simulated(R)))
  keep(out, file)
  out
}
# The limit for the CRPS. With one SE and one tau the mean skill of relation r is a constant minus M(b_r, v + C^2). In
# units of the SD of the errors, every miss rate depends only on R and on q = (v + C^2) / omega^2.
# q = 0: errors that are very large against all other SDs. The skill is then a constant minus |b_r|
EXAMPLE <- data.frame(kind = c("theory", "theory", "sure", "sure", "sure", "sure", "wild", "wild", "largest errors"),
                      tau = c(.05, .15, .05, .15, 0, .05, .05, .05, NA),
                      se = c(.08, .08, .08, .08, .08, .028, .08, .028, NA))
ratio_q <- function(kind, tau, se) {
  if (is.na(se)) return(0)
  (2 * (se^2 + tau^2) + KIND[[kind]]$u^2) / KIND[[kind]]$sd^2
}
limits_crps <- function(R, times = 10L, n = 10000L) {
  file <- file.path(dest, "blocks", sprintf("limit-crps-%02d.rds", R))
  if (file.exists(file)) return(readRDS(file))
  set.seed(START - 200L + R, kind = "L'Ecuyer-CMRG")
  q <- unlist(Map(ratio_q, EXAMPLE$kind, EXAMPLE$tau, EXAMPLE$se), use.names = FALSE)
  one <- function(b, q) {
    M <- function(m, x) if (q + x[1L] > 0) mean_abs(m, q + x) else abs(m)
    truth <- -M(0, 1)
    X <- -M(b, 0)
    S <- rowSums(b^2)
    at <- lapply(list(S / R, S / stats::qchisq(.975, R), S / stats::qchisq(.025, R)), function(x) -M(0, x))
    m <- rowMeans(X)
    joined <- cbind(m, m - (at[[1L]] - at[[3L]]), m + (at[[2L]] - at[[1L]]))
    c(misses(t_interval(X), truth), misses(hall(X), truth), misses(cbind(m, at[[3L]], at[[2L]]), truth),
      misses(joined, truth), mean(joined[, 3L] < truth))
  }
  each <- replicate(times, {
    b <- matrix(stats::rnorm(n * R), n)
    vapply(q, function(q) one(b, q), numeric(5L))
  })
  rates <- t(apply(each, 1:2, mean))
  colnames(rates) <- c("t", "Hall", "section_5", "combined", "combined_skill_too_good")
  out <- data.frame(relations = R, EXAMPLE, q = q, rates, draws = times * n)
  keep(out, file)
  out
}

# Variance of the mean skill of one relation over the errors b of its commitment, by numerical integration (known tau).
# w: list of row weights. Returns score x weights
between_variance <- function(f, w, g) {
  z <- seq(-8, 8, length.out = 161L)
  p <- stats::dnorm(z) / sum(stats::dnorm(z))
  weights <- do.call(cbind, w)
  first <- second <- 0
  for (i in seq_len(nrow(g))) {
    b <- matrix(g$mean[i] + g$sd[i] * z, nrow(f), length(z), byrow = TRUE)
    skill <- list(expected_crps(f$a * b, f$rest, f$sr2) - expected_crps(b, f$v, f$sc2),
                  expected_log(b, f$v, f$sc2) - expected_log(f$a * b, f$rest, f$sr2))
    x <- lapply(skill, function(x) crossprod(weights, x))      # weights x nodes
    first <- first + g$p[i] * vapply(x, function(x) drop(x %*% p), numeric(length(w)))
    second <- second + g$p[i] * vapply(x, function(x) drop(x^2 %*% p), numeric(length(w)))
  }
  pmax(second - first^2, 0)                                    # rounding, when all commitments are exactly right
}
# The log skill of row j is a constant plus z'A z, with z = (estimates, error of an outside commitment)
log_forms <- function(l, tau, kind) {
  first <- is_first(kind)
  n <- length(l$se)
  w <- 1 / (l$se^2 + tau^2)
  size <- n + !first
  f <- row_facts(l, tau, kind)
  forms <- lapply(seq_along(l$row), function(i) {
    j <- l$row[i]
    own <- replace(numeric(size), j, 1)
    commitment <- replace(numeric(size), if (first) 1L else size, 1)
    reference <- c(l$before[j, ] * w / sum(l$before[j, ] * w), if (!first) 0)
    tcrossprod(own - reference) / (2 * f$sr2[i]) - tcrossprod(own - commitment) / (2 * f$sc2[i])
  })
  g <- groups(kind, f)
  spread <- c(1 / w, if (!first) g$sd^2)
  middle <- replace(numeric(size), if (first) 1L else size, g$mean)
  list(forms = forms, D = spread, mean = middle)
}
form_variance <- function(A, D, mean) {
  AD <- A * rep(D, each = nrow(A))
  2 * sum(AD * t(AD)) + 4 * sum(D * drop(A %*% mean)^2)
}
layout_row <- function(cell) {
  file <- file.path(dest, "blocks", sprintf("%04d-layout.rds", cell))
  if (!file.exists(file)) keep(layout_facts(CELL[cell, ]), file)
  readRDS(file)
}
layout_facts <- function(g) {
  lay <- prepare(LAYOUT[[g$layout]], is_first(g$kind))
  tau <- taus(g$tau, LAYOUT[[g$layout]])
  t <- targets(lay, tau, g$kind)
  count <- vapply(lay, `[[`, NA, "count")
  rows <- lengths(lapply(lay, `[[`, "row"))
  w_row <- lapply(rows, function(n) rep(1 / sum(rows), n))
  w_rel <- lapply(lay, function(l) l$real / (sum(count) * max(1, sum(l$real))))
  facts <- Map(row_facts, lay, tau, g$kind)
  one <- function(f, a, b) between_variance(f, list(a, b), groups(g$kind, f))
  between <- sqrt(Reduce(`+`, Map(one, facts, w_rel, w_row)))
  out <- data.frame(g[c("layout", "kind", "tau")], relations = sum(count), rows = sum(rows),
                    effective_relations = sum(rows)^2 / sum(rows^2),
                    mean_skill = t$relation[["crps"]], row_skill = t$row[["crps"]],
                    log_mean_skill = t$relation[["log"]],
                    between_mean_skill = between[1L, 1L], between_row_skill = between[2L, 1L],
                    between_log = between[1L, 2L], total_log = NA, design_effect_log = NA)
  if (g$kind %in% ODD) return(out)
  form <- Map(log_forms, lay, tau, g$kind)
  total <- function(w) sum(mapply(function(q, w) {
    form_variance(Reduce(`+`, Map(`*`, q$forms, w)), q$D, q$mean)
  }, form, w))
  out$total_log <- sqrt(total(w_rel))
  if (startsWith(g$layout, "sheet")) return(out)               # there one source has rows in several relations
  # One row per source: true variance of the mean over rows, divided by the expected square of its printed SE
  each <- unlist(lapply(form, function(q) vapply(q$forms, form_variance, 0, q$D, q$mean)))
  skill <- unlist(Map(function(l, t) row_target(l, t, g$kind)[, "log"], lay, tau))
  n <- length(skill)
  printed <- (sum(each) + sum((skill - mean(skill))^2) - n * total(w_row)) / (n * (n - 1))
  out$design_effect_log <- total(w_row) / printed
  out
}

# ---- gates that run first ----------------------------------------------------------------------------------------

# Gate 2: rows, tau, mean and printed SE of programs, as qtp() gives them
gate_package <- function() {
  one <- function(name, kind) {
    first <- is_first(kind)
    lay <- prepare(LAYOUT[[name]], first)
    x <- draw(lay, taus("varying", LAYOUT[[name]]), kind, 2L, .5)
    s <- score_all(lay, x, kind)
    mine <- candidates(s, lay)[["row skill/printed"]]
    max(vapply(1:2, function(i) {
      d <- do.call(rbind, Map(function(l, d, r) data.frame(
        relation = r, year = l$year, source_id = l$source, estimate = d$y[i, ], se = l$se, metric = "d", delta = d$b[i],
        delta_se = if (first) l$se[1L] else KIND[[kind]]$u, anchor_type = if (first) "historical" else "theory_derived",
        anchor_id = if (first) l$source[1L] else NA_character_, anchor_year = if (first) l$year[1L] else NA_real_),
        lay, x, paste0("r", seq_along(lay))))
      fit <- suppressWarnings(qtp(d, commitment = "provided"))
      r <- fit$rows[fit$rows$included & !is.na(fit$rows$skill_crps), ]
      a <- qtp_aggregate(fit)
      half <- stats::qt(.975, a$skill_sources - 1) * a$skill_crps_se
      theirs <- c(r$skill_crps, r$skill_log, r$tau, a$skill_crps, a$skill_crps - half, a$skill_crps + half)
      pick <- function(part) unlist(lapply(s, function(q) q[[part]][i, ]))
      tau <- unlist(Map(function(q, l) rep(q$tau[i], length(l$row)), s, lay))
      max(abs(c(pick("crps"), pick("log"), tau, mine[i, ]) - theirs))
    }, 0))
  }
  plan <- cross(name = c("short6", "equal12", "uneven12", "sheet", "sheet-all", "shared6"),
                kind = c("theory", "exact", "first"))
  max(mapply(one, plan$name, plan$kind))
}
# Gate 3: the solver against the package's own (centred) and against uniroot() (not centred)
gate_solver <- function() {
  worst <- 0
  for (R in RS) for (i in 1:20) {
    v <- stats::runif(R, .0005, .02)
    b <- stats::rnorm(R, .05, sqrt(v + .01 * (i %% 4)))
    for (target in stats::qchisq(c(.975, .5, .025), R - 1)) {
      a <- solve_q(rbind(b), rbind(v), target, TRUE)
      f <- function(t2) sum(b^2 / (v + t2)) - target
      c <- if (f(0) <= 0) 0 else stats::uniroot(f, c(0, sum(b^2) / target), tol = 1e-14)$root
      worst <- max(worst, abs(a - tau_q_solve(b, v, target)))
      worst <- max(worst, abs(solve_q(rbind(b), rbind(v), target, FALSE) - c))
    }
  }
  worst
}
# Gate 4: CR2 and its degrees of freedom against the package clubSandwich. The t interval over relations must be CR2 for
# weights 1 / n and a working variance n, that is, when all relation means have one variance
gate_cr2 <- function() {
  if (!requireNamespace("clubSandwich", quietly = TRUE)) return(NA_real_)
  worst <- 0
  for (n in list(c(3, 5, 9, 20, 4), rep(6, 7), c(2, 2, 3, 12, 30, 5))) {
    g <- rep(seq_along(n), n)
    X <- rbind(stats::rnorm(length(g)) + stats::rnorm(length(n))[g])
    M <- means_by(X, g)
    d <- data.frame(x = X[1L, ], g = g, w = 1 / n[g])
    test <- function(model, working) {
      V <- clubSandwich::vcovCR(model, d$g, "CR2", target = working, inverse_var = FALSE)
      q <- clubSandwich::coef_test(model, V, "Satterthwaite")
      half <- stats::qt(.975, q$df_Satt) * q$SE
      c(q$beta - half, q$beta + half)
    }
    flat <- stats::lm(x ~ 1, d)
    weighted <- stats::lm(x ~ 1, d, weights = w)
    own <- cr2_exchangeable(M, n, within_variance(X, M, g))
    h <- drop((M - sum(M * n) / sum(n))^2 %*% n) / (length(n) - 1)
    within <- within_variance(X, M, g)
    between <- max(0, (h - within) / ((sum(n) - sum(n^2) / sum(n)) / (length(n) - 1)))
    rho <- between / (between + within)
    working <- stats::setNames(lapply(n, function(k) diag(1 - rho, k) + rho), seq_along(n))
    plain <- around(mean(M), stats::sd(M) / sqrt(length(n)), length(n) - 1)
    worst <- max(worst, abs(cr2_independent(M, n)[-1L] - test(flat, rep(1, sum(n)))),
                 abs(own[-1L] - test(flat, working)), abs(plain[-1L] - test(weighted, n[g])))
  }
  worst
}
# Gate 5: the calculated limits of the t intervals against their simulation (20,000 draws), in Monte Carlo SEs, and the
# inversion integral against two exact distributions
gate_limit <- function(d) {
  gap <- function(simulated, rate) max(abs(simulated - rate) / sqrt(rate * (1 - rate) / 20000))
  max(gap(d$skill_t_theory, d$t_miss), gap(d$error_t_one_sided, d$mean_error_one_sided),
      gap(d$error_t_rare, d$mean_error_rare))
}
gate_integral <- function() {
  one <- function(R) {
    x <- stats::qchisq(c(.025, .5, .975), R)
    even <- vapply(x, weighted_squares, 0, a = rep(.5, R), c = rep(.5, R))
    two <- vapply(x, weighted_squares, 0, a = rep(c(1.5, .75), c(2L, R - 2L)))
    max(abs(even - stats::pchisq(2 * x, R, ncp = R)), abs(two - vapply(x, two_squares, 0, 1.5, 2L, .75, R - 2L)))
  }
  max(vapply(RS, one, 0))
}

# ---- run ---------------------------------------------------------------------------------------------------------

check_folder()
suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
sheet_file <- file.path(dest, "blocks", "sheet.rds")
if (!file.exists(sheet_file)) keep(sheet_layout(), sheet_file)
LAYOUT <- make_layouts(readRDS(sheet_file))
CELL <- make_cells(LAYOUT)
CELL$id <- seq_len(nrow(CELL))
if (TRY && nzchar(Sys.getenv("SIM16_CELLS"))) CELL <- CELL[eval(parse(text = Sys.getenv("SIM16_CELLS")), CELL), ]
ALL <- make_cells(LAYOUT)                                      # run_block() finds a cell by its number
gate_file <- file.path(dest, "blocks", "gates.rds")
if (!file.exists(gate_file)) {
  set.seed(START - 1L)
  keep(c(gate_package(), gate_solver(), gate_cr2()), gate_file)
}
g <- readRDS(gate_file)
g2 <- g[1L]
g3 <- g[2L]
g4 <- g[3L]
cat("Gates 2 to 4:", signif(c(g2, g3, g4), 3), "\n")
stopifnot(g2 < 1e-8, g3 < 1e-7, is.na(g4) || g4 < 1e-7)
facts <- CELL[CELL$arm %in% c("main", "small too", "known tau"), ]
facts <- facts$id[!duplicated(facts[c("layout", "kind", "tau")])]
plan <- cross(cell = CELL$id, block = seq_len(ceiling(N / SIZE)))
CELL <- ALL
cl <- parallel::makePSOCKcluster(CORES)
engine <- Filter(function(f) is.function(get(f)), ls())
parallel::clusterExport(cl, c("dest", "SIZE", "START", "KIND", "ODD", "EXAMPLE", "LAYOUT", "CELL", engine))
LIM <- do.call(rbind, parallel::clusterApplyLB(cl, c(RS, 50L, 61L, 62L), limits))
utils::write.csv(LIM, file.path(dest, "limits.csv"), row.names = FALSE)
LIMC <- do.call(rbind, parallel::clusterApplyLB(cl, setdiff(LIM$relations, 61L), limits_crps))
utils::write.csv(LIMC, file.path(dest, "limits-crps.csv"), row.names = FALSE)
g5 <- c(gate_limit(LIM), gate_integral())
cat("Gate 5:", signif(g5, 3), "\n")
stopifnot(g5[1L] < 4, g5[2L] < 1e-6)
LAY <- do.call(rbind, parallel::clusterApplyLB(cl, facts, layout_row))
utils::write.csv(LAY, file.path(dest, "layouts.csv"), row.names = FALSE)
blocks <- do.call(rbind, parallel::clusterApplyLB(cl, split(plan, seq_len(nrow(plan))), run_block))
parallel::stopCluster(cl)

# ---- rates and verdict -------------------------------------------------------------------------------------------

totals <- function(blocks) {
  key <- blocks[c("cell", "name")]
  counts <- c("programs", "failed", "low", "high", "negative", "positive", "sum", "square")
  a <- stats::aggregate(blocks[counts], key, sum)
  a <- merge(a, stats::aggregate(blocks[c("target", "width")], key, mean))
  g <- CELL[a$cell, ]
  relations <- vapply(seq_len(nrow(CELL)), function(i) {
    sum(vapply(prepare(LAYOUT[[CELL$layout[i]]], is_first(CELL$kind[i])), `[[`, NA, "count"))
  }, 0L)
  mean <- a$sum / a$programs
  rate <- (a$low + a$high) / a$programs
  out <- data.frame(g[c("arm", "layout", "kind", "tau")], relations = relations[a$cell],
                    estimand = sub("/.*", "", a$name), candidate = sub(".*/", "", a$name),
                    programs = a$programs, failed = a$failed, target = a$target,
                    mean = mean, sd = sqrt(pmax(0, a$square / a$programs - mean^2)), miss = rate,
                    low = a$low / a$programs, high = a$high / a$programs, mc_se = sqrt(rate * (1 - rate) / a$programs),
                    width = a$width, negative = a$negative / a$programs, positive = a$positive / a$programs)
  out[order(a$cell, out$estimand, out$candidate), ]
}
A <- totals(blocks)
utils::write.csv(A, file.path(dest, "rates.csv"), row.names = FALSE)
stopifnot(all(A$programs + A$failed == N))
A$class <- ifelse(A$kind %in% c("first", "first-high"), "first estimates", "theories")
# Rule 1: the smallest number of relations R such that the candidate holds in all deciding cells with R or more.
# It holds in a cell when the miss rate plus two Monte Carlo SEs is at most LIMIT. low: with LOWER, the miss rate minus
# two SEs must also reach the lower end of the range (reported only)
holds_from <- function(d, low) {
  sure <- d$miss + 2 * d$mc_se <= LIMIT & d$miss - 2 * d$mc_se >= low
  pass <- vapply(RS, function(R) all(sure[d$relations >= R]), NA)
  if (any(pass)) min(RS[pass]) else NA
}
# short: with the layouts of five estimates per relation? also: "odd" adds the cells of errors that are not normal,
# "shared" those of sources that report several relations
rule1 <- function(estimand, class, short, also = "", low = -Inf) {
  d <- A[A$estimand == estimand & (short | !startsWith(A$layout, "short")), ]
  odd <- d[d$arm == "main" & d$kind %in% ODD, ]
  main <- d[d$arm == "main" & !d$kind %in% ODD & d$class == class, ]
  shared <- d[d$arm == "shared" & d$class == class, ]
  d <- rbind(main, if ("odd" %in% also) odd, if ("shared" %in% also) shared)
  do.call(rbind, lapply(unique(d$candidate), function(k) {
    x <- d[d$candidate == k, ]
    worst <- x[which.max(x$miss), ]
    start <- holds_from(x, low)
    from <- if (is.na(start)) min(RS) else start
    rate <- odd$miss[odd$candidate == k & odd$relations >= from]
    data.frame(candidate = k, holds_from = start, cells = nrow(x), above = sum(x$miss + 2 * x$mc_se > LIMIT),
               below.025 = mean(x$miss < .025), largest = worst$miss, layout = worst$layout, kind = worst$kind,
               tau = worst$tau, width = exp(mean(log(x$width[x$kind != "exact"]))),
               not_normal = if (length(rate)) max(rate) else NA)
  }))
}
# Rule 2: the candidate that holds from the fewest relations. Among equals: the smallest geometric mean width
# (without the kind `exact`, for which a width can be 0)
choose <- function(r) {
  r <- r[!is.na(r$holds_from), ]
  if (!nrow(r)) return(NULL)
  r <- r[r$holds_from == min(r$holds_from), ]
  r[which.min(r$width), ]
}
# Rules 1 and 2. If no candidate holds with all layouts, once more without `short`. The tables are printed if show_all.
# every: all candidates that hold, each with its smallest number of relations
verdict <- function(estimand, class, also = "", low = -Inf, show_all = FALSE) {
  for (short in c(TRUE, FALSE)) {
    r <- rule1(estimand, class, short, also, low)
    if (show_all) {
      cat("Rule 1", if (!short) ", without the layouts `short`", "\n", sep = "")
      show(r)
    }
    p <- choose(r)
    if (!is.null(p)) break
  }
  if (is.null(p)) return(list(words = "no candidate holds"))
  where <- if (!short) ", if the median relation has 10 or more estimates"
  every <- r[!is.na(r$holds_from), ]
  every <- stats::setNames(every$holds_from, every$candidate)
  listed <- paste0(names(every), " ", every, collapse = ", ")
  words <- paste0(p$candidate, " from ", p$holds_from, " relations on", where, " [all that hold: ", listed, "]")
  list(pick = p$candidate, every = every, words = words)
}
# Rule 4 for first estimates: every candidate of a verdict that claims to hold for 13 relations is looked up in the
# cells with the real sharing of founders. The narrowest one that holds in all of them is named
founders <- function(estimand, every) {
  x <- A[A$arm == "founders of the sheet" & A$estimand == estimand, ]
  x <- x[x$candidate %in% names(every)[every <= x$relations[1L]], ]
  if (!nrow(x)) return("no candidate to look up")
  x$ok <- x$miss + 2 * x$mc_se <= LIMIT
  one <- function(x) data.frame(candidate = x$candidate[1L], holds = all(x$ok), largest = max(x$miss),
                                width = exp(mean(log(x$width))))
  r <- do.call(rbind, lapply(split(x, x$candidate), one))
  each <- paste0(r$candidate, ifelse(r$holds, " holds", " does not hold"), " (largest miss rate ",
                 round(r$largest, 3), ")", collapse = ", ")
  good <- r[r$holds, ]
  paste0(if (nrow(good)) good$candidate[which.min(good$width)] else "no candidate holds", " [", each, "]")
}
decide <- function(estimand, class) {                          # rules 1 to 4 for one question, printed
  cat("\n", toupper(estimand), ", ", class, "\n", sep = "")
  a <- verdict(estimand, class, show_all = TRUE)
  b <- verdict(estimand, class, "odd")
  shared <- function(v, also) {
    if (class == "theories") verdict(estimand, class, also)$words else founders(estimand, v$every)
  }
  words <- c(`Rule 2, normal errors` = a$words,
             `Rule 3, with the non-normal kinds that were tested` = b$words,
             `Rule 4, shared sources, normal errors` = shared(a, "shared"),
             `Rule 4, shared sources, with the non-normal kinds` = shared(b, c("odd", "shared")),
             `Reported only: rule 2 with both ends of the range` = verdict(estimand, class, low = LOWER)$words)
  cat(paste0(names(words), ": ", words, "\n"), sep = "")
  list(found = !is.null(a$pick), default = !is.null(b$pick), words = words)
}
known <- A[A$arm == "known tau", ]
means <- known[known$candidate %in% c("t", "printed"), ]
exact <- merge(means[means$estimand == "log skill", ], LAY[c("layout", "kind", "tau", "total_log")])
level <- known[known$candidate == "chi2" & known$kind %in% c("theory", "sure", "wild", "first"), ]
g1 <- !sum(A$failed)
g6 <- all(abs(means$mean - means$target) <= 4 * means$sd / sqrt(means$programs)) &&
  all(abs(exact$sd / exact$total_log - 1) <= .06 * sqrt(8000 / N), na.rm = TRUE)
g7 <- all(abs(level$miss - .05) <= 4 * sqrt(.05 * .95 / level$programs))
sink(file.path(dest, "verdict.txt"), split = TRUE)
options(width = 170)
show <- function(d) if (nrow(d)) print(format(d, digits = 3), row.names = FALSE) else cat("  none\n")
said <- function(ok) if (is.na(ok)) "not run" else if (ok) "passed" else "FAILED"
cat("Gate 1, every interval was found:", said(g1), "\n")
cat("Gates 2 to 5, package, solver, clubSandwich, limits of the t intervals, inversion integral:",
    signif(c(g2, g3, g4, g5), 3), "passed\n")
cat("Gate 6, known tau: mean skill and its SD meet the formulas:", said(g6), "\n")
cat("Gate 7, known tau: the intervals of the errors miss in .05:", said(g7), "\n")
seconds <- sum(blocks$seconds[blocks$name == "mean skill/t"])
cat(length(unique(blocks$cell)), "cells,", N, "programs per cell,", round(seconds), "seconds of processor time\n")
cat("\nPart A. The limit of very many later studies: log skill and errors (one column per number of relations)\n")
print(signif(t(LIM), 3))
cat("\nThe same limit for the CRPS\n")
show(LIMC)
QUESTIONS <- c("mean skill", "typical error", "mean error", "SD of errors", "row skill", "log skill")
CLASSES <- c("theories", "first estimates")
PICK <- list()
for (e in QUESTIONS) for (class in CLASSES) PICK[[paste(e, class, sep = "/")]] <- decide(e, class)
SHOWN <- c("row skill printed", "mean skill t", "mean skill Hall", "mean skill bootstrap-t", "mean skill combined",
           "typical error chi2", "typical error chi2-t", "mean error t", "mean error two-way", "mean error Hall",
           "mean error Hartung-Knapp")
cat("\nReported, not deciding. The largest miss rates of the main candidates and of the printed interval\n")
for (arm in setdiff(unique(A$arm), c("main", "shared", "known tau"))) {
  x <- A[A$arm == arm & paste(A$estimand, A$candidate) %in% SHOWN, ]
  cat("\n", arm, "\n", sep = "")
  show(stats::aggregate(miss ~ estimand + candidate + kind, x, max))
}
outcome <- function(class) {
  found <- vapply(QUESTIONS[1:3], function(e) PICK[[paste(e, class, sep = "/")]]$found, NA)
  c("A", "B", "C", "D")[c(which(found), 4L)[1L]]
}
valid <- !TRY && g1 && g6 && g7
cat("\nRECORD:", if (!valid) "void, because a gate failed or this was a try\n" else "\n")
for (class in CLASSES) {
  line <- vapply(QUESTIONS, function(e) PICK[[paste(e, class, sep = "/")]]$default, NA)
  cat("  ", class, ": outcome ", outcome(class), ". Default lines possible (rule 3): ",
      if (any(line)) paste(QUESTIONS[line], collapse = ", ") else "none", "\n", sep = "")
}
for (k in names(PICK)) cat("  ", k, "\n", paste0("    ", names(PICK[[k]]$words), ": ", PICK[[k]]$words, "\n"), sep = "")
sink()
