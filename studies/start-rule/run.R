# Does a start rule for first-estimate benchmarks (issue 18) still make sense?
# Calculations only: closed forms, numerical integration and the bundled data.
# Nothing is simulated, so no number depends on a seed. See README.md.
# From the top folder of the repository, under two minutes:
#   Rscript --vanilla studies/start-rule/run.R [output folder] [workers]
# Defaults: studies/start-rule and 3 workers
suppressMessages(pkgload::load_all(".", quiet = TRUE))
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/start-rule"
WORKERS <- if (length(args) > 1L) as.integer(args[2L]) else 3L
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
options(width = 170)
Z <- stats::qnorm(.975)
save_csv <- function(x, file, digits = 5) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  utils::write.csv(x, file.path(OUT, file), row.names = FALSE, na = "")
}
show <- function(x, digits = 3) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  print(x, row.names = FALSE)
}
section <- function(x) cat("\n==== ", x, "\n", sep = "")
# Single numbers of the README that stand in no other table
numbers <- NULL
note <- function(what, value) numbers <<- rbind(numbers, data.frame(what = what, value = as.numeric(value)))
gates <- NULL
gate <- function(what, got, want, tol) {
  off <- max(abs(got - want))
  gates <<- rbind(gates, data.frame(gate = what, largest_difference = signif(off, 2), limit = tol,
                                    passed = is.finite(off) && off <= tol))
}

# ------------------------------------------------- part 1: expected scores

# Mean of |X|, X ~ N(m, w)
mean_abs <- function(m, w) 2 * sqrt(w) * stats::dnorm(m / sqrt(w)) + m * (2 * stats::pnorm(m / sqrt(w)) - 1)
# Expected skill of an honest commitment with variance u2 against an honest
# reference with variance V, at a new estimate with variance v
skill_crps <- function(v, V, u2) (sqrt(v + V) - sqrt(v + u2)) / sqrt(pi)
skill_log <- function(v, V, u2) log((v + V) / (v + u2)) / 2
# SD over relations of the expected log skill given the commitment. The
# commitment (variance u2) is part of the reference (variance V) with weight V/u2.
luck_log <- function(v, V, u2) abs(u2 / (v + u2) - (V / u2)^2 * u2 / (v + V)) / sqrt(2)
# The same for the CRPS of the commitment alone (a reference that knows the mean)
luck_crps <- function(v, u2) {
  if (u2 == 0) return(0)
  f <- function(b) mean_abs(b, 2 * v + u2)
  m <- stats::integrate(function(b) f(b) * stats::dnorm(b, 0, sqrt(u2)), -Inf, Inf, rel.tol = 1e-10)$value
  sqrt(stats::integrate(function(b) (f(b) - m)^2 * stats::dnorm(b, 0, sqrt(u2)), -Inf, Inf, rel.tol = 1e-8)$value)
}

section("Part 1. Equal precision, 20 studies, start after k0 (CRPS in predictive SDs)")
n <- 20
part1 <- do.call(rbind, lapply(c(1, 3, 5, 10), function(k0) {
  k <- k0:(n - 1)                       # studies known before each scored one
  data.frame(k0 = k0, rows = length(k),
             crps_own = mean(skill_crps(1, 1 / k, 1 / k0)), crps_first = mean(skill_crps(1, 1 / k, 1)),
             log_own = mean(skill_log(1, 1 / k, 1 / k0)), log_first = mean(skill_log(1, 1 / k, 1)),
             gain_crps = (sqrt(2) - sqrt(1 + 1 / k0)) / sqrt(pi), gain_log = log(2 / (1 + 1 / k0)) / 2,
             log_end = skill_log(1, 1 / (n - 1), 1 / k0),
             # where the cumulative skill curve ends, and the last row's expected skill
             curve_own = sum(skill_crps(1, 1 / k, 1 / k0)), curve_first = sum(skill_crps(1, 1 / k, 1)),
             last_own = skill_crps(1, 1 / (n - 1), 1 / k0), last_first = skill_crps(1, 1 / (n - 1), 1),
             luck_log = luck_log(1, 0, 1 / k0), luck_crps = luck_crps(1, 1 / k0))
}))
part1$first_all_rows_crps <- part1$crps_own[1L]
show(part1)
save_csv(part1, "expected-skill.csv")

section("Part 1. A small first study (n = 30), later ones of n = 200, tau .10, Fisher z")
s2 <- c(1 / 27, rep(1 / 197, 19)); v <- s2 + .01; P <- cumsum(1 / v)
small <- do.call(rbind, lapply(c(1, 3, 5, 10), function(k0) {
  j <- (k0 + 1):n
  data.frame(k0 = k0, commitment_sd = sqrt(1 / P[k0]), predictive_sd = sqrt(v[2L] + 1 / P[k0]),
             coverage = 2 * stats::pnorm(Z) - 1,
             crps_own = mean(skill_crps(v[j], 1 / P[j - 1L], 1 / P[k0])),
             crps_first = mean(skill_crps(v[j], 1 / P[j - 1L], v[1L])))
}))
show(small, 4)
save_csv(small, "small-first-study.csv")

# The closed forms against the package's own scores, integrated over the
# estimate (first study, tau .10)
ints <- function(mean_fun, v, u2) stats::integrate(function(e) mean_fun(e) * stats::dnorm(e, 0, sqrt(v + u2)),
                                                   -Inf, Inf, rel.tol = 1e-10)$value
pk <- function(col, v, u2) ints(function(e) qtp_accuracy(e, sqrt(v), 0, sqrt(u2), 0)[[col]], v, u2)
gate("expected CRPS skill against qtp_accuracy(), integrated",
     pk("crps", v[2], 1 / P[5]) - pk("crps", v[2], v[1]), skill_crps(v[2], 1 / P[5], v[1]), 1e-7)
gate("expected log skill against qtp_accuracy(), integrated",
     pk("log_score", v[2], v[1]) - pk("log_score", v[2], 1 / P[5]), skill_log(v[2], 1 / P[5], v[1]), 1e-7)

# --------------------------------------- part 2: selective publication

# One study: true mean mu, SE s, tau; a result that is not significant in the
# expected direction is published with probability w.
study <- function(mu, tau, size, w) {
  s <- 1 / sqrt(size - 3)
  sd <- sqrt(s^2 + tau^2)
  a <- (Z * s - mu) / sd
  A <- w + (1 - w) * stats::pnorm(-a)
  lambda <- (1 - w) * stats::dnorm(a) / A
  list(key = paste(mu, tau, size, w), s = s, sd = sd, v = sd^2, size = size, bias = sd * lambda, var = sd^2 * (1 + a * lambda - lambda^2),
       cdf = function(e) {
         P <- stats::pnorm(e / sd)
         if (w == 1) P else (w * P + (1 - w) * pmax(0, P - stats::pnorm(a))) / A
       })
}
# Exact distribution of sum(a_i e_i), e_i the error of published study i, on a
# grid (probability mass per cell of width H, convolution by FFT). With
# `times` the sum runs over that many independent copies of the set.
H <- .0005
G <- 2^12
x <- (seq_len(G) - 1 - G / 2) * H
half <- c((G / 2 + 1):G, 1:(G / 2))
mix <- function(studies, a, times = 1) {
  f <- 1 + 0i
  # equal studies with equal weights are transformed once
  key <- paste(vapply(studies, `[[`, "", "key"), signif(a, 12))
  for (i in which(!duplicated(key))) {
    F <- diff(studies[[i]]$cdf(c(x - H / 2, x[G] + H / 2) / a[i]))
    if (a[i] < 0) F <- -F
    f <- f * stats::fft(F[half])^sum(key == key[i])
  }
  out <- lapply(times, function(m) pmax(0, Re(stats::fft(f^m, inverse = TRUE)) / G)[half])
  if (length(times) == 1L) out[[1L]] else out
}
below <- function(p, q) stats::approx(x + H / 2, cumsum(p), q, rule = 2)$y

# One relation has six periods. Studies per period: 18 studies in all (one at a
# time, or 3 per period), or the two layouts of studies/sim2-validation, which
# the approved design names: a first pool of 3 or of 10, then 10 per period.
LAYOUTS <- list("18, one by one" = rep(3, 6), "18, 3 per period" = rep(3, 6),
                "53, first 3, then 10" = c(3, rep(10, 5)), "60, 10 per period" = rep(10, 6))
# Sizes are the middles of the ranges of the design: rising 70 (periods 1 and
# 2), then 340; flat 230. The filter persists or ends after period 3.
program <- function(cell) {
  lapply(rep(1:6, LAYOUTS[[cell$layout]]), function(t)
    study(cell$mu, cell$tau, if (cell$sizes == "flat") 230 else if (t <= 2) 70 else 340,
          if (cell$filter == "fades" && t > 3) 1 else cell$w))
}
# when each study becomes known
known_at <- function(layout) if (layout == 1) 1:18 else rep(1:6, LAYOUTS[[layout]])
RULES <- c("S0", "S1 f=.20", "S1 f=.10", "S1 f=.05", "S2 f=.10", "S2 f=.10 tau/2", "S2 f=.10 tau*2",
           "S2 f=.05", "S3 k=5", "S3 k=10")
start_at <- function(rule, v_s, tau, ends) {
  f <- if (grepl("f=", rule)) as.numeric(sub(".*f=(\\.[0-9]+).*", "\\1", rule)) else NA
  plan <- tau * if (grepl("tau/2", rule)) .5 else if (grepl("tau\\*2", rule)) 2 else 1
  ok <- switch(substr(rule, 1, 2), S0 = TRUE, S1 = Z / sqrt(cumsum(1 / v_s)[ends]) <= f,
               S2 = Z / sqrt(cumsum(1 / (v_s + plan^2))[ends]) <= f,
               S3 = ends >= as.numeric(sub(".*=", "", rule)))
  ends[which(ok)[1L]]
}
# Error of the founding pool of the first k studies, and what follows from it
pool_error <- function(st, k, mu) {
  w <- 1 / vapply(st[1:k], `[[`, 0, "v")
  V <- 1 / sum(w)
  # stretched to an SD of .1 or more, so that the grid is fine enough for large pools
  wide <- max(1, .1 / sqrt(V))
  p <- mix(st[1:k], wide * w / sum(w))
  x <- x / wide
  H <- H / wide
  bias <- sum(w * vapply(st[1:k], `[[`, 0, "bias")) / sum(w)
  var <- sum(w^2 * vapply(st[1:k], `[[`, 0, "var")) / sum(w)^2
  size <- cumsum(c(p[G / 2 + 1], p[(G / 2 + 2):G] + p[(G / 2):2]))   # |error| of at most 0, H, 2H, ...
  later <- st[seq_along(st) > k]
  mean_later <- function(f) {
    if (!length(later)) return(NA_real_)
    key <- vapply(later, `[[`, "", "key")
    one <- !duplicated(key)
    sum(vapply(later[one], f, 0) * table(key)[key[one]]) / length(later)
  }
  i <- p > 1e-12
  hit <- function(cdf, v) { c <- Z * sqrt(v + V); sum(p[i] * (cdf(x[i] + c) - cdf(x[i] - c))) }
  c(bias = bias, rmse = sqrt(bias^2 + var),
    median = stats::approx(size, (seq_along(size) - .5) * H, .5, ties = "ordered")$y,
    holds_mean = below(p, wide * Z * sqrt(V)) - below(p, -wide * Z * sqrt(V)),
    cover_published = mean_later(function(l) hit(l$cdf, l$v)),
    cover_all = mean_later(function(l) hit(function(e) stats::pnorm(e / l$sd), l$v)),
    grid_mean = sum(p * x), grid_var = sum(p * x^2) - sum(p * x)^2)
}
# Chance that the later rows are said to decline: one-sided test (.05) of the
# weighted slope over time, known variances, for one relation and for a program
# of 6 relations; and the sign of the slope for a program. The slope of
# y - delta is the slope of y, so delta does not matter.
decline <- function(st, k, t) {
  i <- seq_along(st) > k
  if (length(unique(t[i])) < 2 || sum(i) < 3) return(c(one = NA, test = NA, sign = NA))
  w <- 1 / vapply(st[i], `[[`, 0, "v")
  a <- w * (t[i] - sum(w * t[i]) / sum(w))
  a <- a / sqrt(sum(a^2 / w))          # the slope in units of its SE
  # scaled by 1/20 so that it fits on the grid
  p <- mix(st[i], a / 20, c(1, 6))
  q <- -stats::qnorm(.95) / 20
  c(one = below(p[[1L]], q), test = below(p[[2L]], q * sqrt(6)), sign = below(p[[2L]], 0))
}

cells <- expand.grid(w = c(1, .8, .5, .2), filter = c("persists", "fades"), mu = c(.10, .20, .35),
                     tau = c(0, .05, .10, .15), sizes = c("rising", "flat"), layout = seq_along(LAYOUTS),
                     stringsAsFactors = FALSE)
cells <- cells[!(cells$w == 1 & cells$filter == "fades"), ]
known <- new.env()      # the two layouts of 18 studies share their pools
one_cell <- function(i) {
  cell <- cells[i, ]
  st <- program(cell)
  n <- length(st)
  t <- known_at(cell$layout)
  ends <- cumsum(table(t))
  k <- vapply(RULES, function(r) as.numeric(start_at(r, 1 / (vapply(st, `[[`, 0, "size") - 3), cell$tau, ends)), 0)
  u <- sort(unique(k[!is.na(k)]))
  e <- t(vapply(u, function(j) {
    id <- paste(c(unlist(cell[c("w", "filter", "mu", "tau", "sizes")]), n, j), collapse = " ")
    if (is.null(known[[id]])) known[[id]] <- pool_error(st, j, cell$mu)
    c(known[[id]], decline = decline(st, j, t))
  }, numeric(11)))
  d <- data.frame(cell, rule = RULES, start = k, lost = ifelse(is.na(k), 1, (k - k[1L]) / (n - k[1L])),
                  e[match(k, u), , drop = FALSE], row.names = NULL)
  s0 <- d[1L, ]
  # .05 plus two Monte Carlo SEs at the 2,000 programs of the design is .06
  few <- function(rate, first) !is.na(rate) & (rate <= .06 | rate <= .5 * first)
  inside <- function(z) !is.na(z) & z >= .93 & z <= .97
  d$a <- !is.na(d$median) & d$median <= .75 * s0$median
  d$b <- few(d$decline.test, s0$decline.test)
  d$b_one <- few(d$decline.one, s0$decline.one)
  d$d <- inside(d$cover_published)
  d$d_all <- inside(d$cover_all)
  d$e <- d$lost <= .30
  d
}
cl <- parallel::makeCluster(WORKERS)
parallel::clusterExport(cl, ls())
part2 <- do.call(rbind, parallel::parLapplyLB(cl, seq_len(nrow(cells)), one_cell, chunk.size = 24))
parallel::stopCluster(cl)
part2$layout <- names(LAYOUTS)[part2$layout]
ok <- !is.na(part2$start)
gate("grid: mean of the pooled error against the closed form", part2$grid_mean[ok], part2$bias[ok], 2e-5)
gate("grid: variance against the closed form", part2$grid_var[ok], (part2$rmse^2 - part2$bias^2)[ok], 2e-5)
honest <- ok & part2$w == 1
gate("no filter: median |error| is .6745 SE of the pool", part2$median[honest], stats::qnorm(.75) * part2$rmse[honest], 3e-4)
gate("no filter: coverage is .95 whatever the start", part2$cover_published[honest & !is.na(part2$cover_published)], .95, 1e-4)
tests <- unlist(part2[honest, c("decline.one", "decline.test")])
gate("no filter: the trend test rejects in .05 whatever the start", tests[!is.na(tests)], .05, 1e-3)
# One row per cell and start; `rules` lists the rules that start there
at <- do.call(paste, c(part2[c("w", "filter", "mu", "tau", "sizes", "layout", "start")], sep = "|"))
each <- part2[!duplicated(at) & !is.na(part2$start) & part2$w < 1, ]
each$rules <- vapply(at[as.integer(rownames(each))], function(z) paste(part2$rule[at == z], collapse = "; "), "")
save_csv(each[c("layout", "w", "filter", "mu", "tau", "sizes", "start", "lost", "bias", "median", "holds_mean",
                "cover_published", "cover_all", "decline.one", "decline.test", "decline.sign", "rules")],
         "selection-cells.csv", 3)

section("Part 2. Bias of one published estimate, and the error that no start rule removes")
inflation <- expand.grid(size = c(70, 230, 340), w = c(.8, .5, .2), mu = c(.10, .20, .35), tau = .10)
inflation$bias <- mapply(function(mu, tau, size, w) study(mu, tau, size, w)$bias, inflation$mu, inflation$tau, inflation$size, inflation$w)
show(stats::reshape(inflation, idvar = c("mu", "tau", "w"), timevar = "size", direction = "wide"))
save_csv(inflation, "inflation.csv")

section("Part 2. Founding pool of k0 studies of n = 230, filter persists, tau .10")
waits <- do.call(rbind, lapply(split(expand.grid(k0 = c(1, 3, 5, 10, 17), w = c(1, .8, .5, .2), mu = c(.10, .20)), 1:40), function(g) {
  st <- rep(list(study(g$mu, .10, 230, g$w)), 18)
  data.frame(g, t(pool_error(st, g$k0, g$mu)[1:6]))
}))
waits <- waits[order(waits$mu, -waits$w, waits$k0), ]
show(waits)
save_csv(waits, "waiting.csv")

section("Part 4. Criteria of the approved design, number of cells with a filter (program = 6 relations)")
# mild: w = .8, which the design does not have; otherwise its weights .5 and .2
on <- part2[part2$w < 1, ]
on$weights <- ifelse(on$w == .8, "mild (.8)", "design (.5, .2)")
count <- function(d) {
  data.frame(cells = nrow(d), never = sum(is.na(d$start)), a = sum(d$a), b = sum(d$b), b_one_relation = sum(d$b_one),
             d = sum(d$d), d_all = sum(d$d_all), e = sum(d$e), all = sum(d$a & d$b & d$d & d$e),
             lost_min = min(d$lost), lost = stats::median(d$lost), lost_max = max(d$lost))
}
rules <- do.call(rbind, lapply(split(on, list(factor(on$rule, RULES), factor(on$layout, names(LAYOUTS)), on$weights)),
                               function(d) cbind(weights = d$weights[1L], layout = d$layout[1L], rule = d$rule[1L], count(d))))
show(rules)
save_csv(rules, "criteria.csv")
total <- do.call(rbind, lapply(split(on, list(factor(on$rule, RULES), on$weights)), function(d)
  cbind(weights = d$weights[1L], rule = d$rule[1L], count(d))))
cat("\nAll four layouts:\n")
show(total)
note("rules that meet (a), (b), (d) and (e) in every cell", sum(tapply(on$a & on$b & on$d & on$e, on$rule, all)))
best <- function(d) max(tapply(d$a & d$b & d$d & d$e, paste(d$rule, d$layout), sum))
note("most cells met by one rule in one layout, of 96, design weights", best(on[on$w < .8, ]))
note("sign of the slope: highest rate for S0 (program)", max(on$decline.sign[on$rule == "S0"]))
note("sign of the slope: lowest rate for any rule (program)", min(on$decline.sign, na.rm = TRUE))
first <- rep(on$decline.sign[on$rule == "S0"], each = length(RULES))
note("sign of the slope: cells and rules with at most half the rate of S0", sum(on$decline.sign <= first / 2, na.rm = TRUE))
# root mean square error 25% lower: b^2 + 1/k1 <= .5625 (b^2 + 1/k0), SD of an estimate 1
limit <- function(k0, k1) sqrt((.5625 / k0 - 1 / k1) / (1 - .5625))
note("largest bias (SDs) at which 6 instead of 3 studies cut the error by 25%", limit(3, 6))
gate("S2 with a planning tau is a wait-for-k rule (same start in every equal-size cell)",
     with(part2[part2$rule == "S2 f=.10" & part2$sizes == "flat" & part2$layout == names(LAYOUTS)[1L], ], start),
     with(part2[part2$rule == "S2 f=.10" & part2$sizes == "flat" & part2$layout == names(LAYOUTS)[1L], ],
          ceiling(Z^2 * (tau^2 + 1 / 227) / .10^2 - 1e-9)), 0)

section("Part 2. The price: chance to find a real decline of .15 over the series (no filter, n = 230, 3 per period)")
power <- do.call(rbind, lapply(c(.05, .10, .15), function(tau) do.call(rbind, lapply(c(1, 6), function(relations) {
  t <- rep(1:6, each = 3)
  found <- function(k) { j <- t[-seq_len(k)]
    stats::pnorm(.15 / 5 * sqrt(relations * sum((j - mean(j))^2) / (tau^2 + 1 / 227)) - stats::qnorm(.95)) }
  data.frame(tau = tau, relations = relations, start = c(3, 6, 9, 12), lost = c(0, 3, 6, 9) / 15,
             found = vapply(c(3, 6, 9, 12), found, 0))
}))))
show(stats::reshape(power, idvar = c("relations", "start", "lost"), timevar = "tau", direction = "wide"))
save_csv(power, "price.csv")

# ------------------------------------------------- part 3: the bundled data

ex <- function(f) system.file("extdata", f, package = "qtpR")
DATA_RULES <- data.frame(
  rule = c("S0 first estimate", "S1 f=.20", "S1 f=.10", "S1 f=.05", "S2 f=.10 tau=.05", "S2 f=.20 tau=.10", "S2 f=.10 tau=.10", "S2 f=.10 tau=.20",
           "S2 f=.10 own tau", "S2 f=.05 tau=.10", "S3 k=5", "S3 k=10"),
  f = c(NA, .20, .10, .05, .10, .20, .10, .10, .10, .05, NA, NA), plan = c(NA, 0, 0, 0, .05, .10, .10, .20, NA, .10, NA, NA),
  k = c(1, rep(NA, 9), 5, 10))
# Moves the start of each relation of a fit with commitment = "earliest". The
# new commitment is the random-effects pool (weights and tau of the running
# reference) of all estimates up to the first year that meets the rule. Its
# variance is exact for these weights. A start in the first year keeps the
# commitment of the package.
restart <- function(fit, rule) {
  d <- fit$rows
  use <- evidence_rows(d)
  d$start <- NA_real_
  for (i in split(seq_len(nrow(d)), d$relation)) {
    j <- i[use[i]]
    if (!length(j)) next
    tau <- d$tau[j[1L]]
    plan <- if (is.na(rule$plan)) tau else rule$plan
    years <- sort(unique(d$year[j]))
    ok <- vapply(years, function(y) {
      g <- j[d$year[j] <= y]
      if (!is.na(rule$k)) length(g) >= rule$k else Z / sqrt(sum(1 / (d$se[g]^2 + plan^2))) <= rule$f
    }, logical(1))
    if (rule$rule == "S0 first estimate") ok[1L] <- TRUE
    if (!any(ok)) { d$included[i] <- FALSE; next }
    y0 <- years[which(ok)[1L]]
    d$start[i] <- y0
    if (y0 == years[1L]) next
    g <- j[d$year[j] <= y0]
    w <- 1 / (d$se[g]^2 + tau^2)
    a <- w / sum(w)
    d$delta[i] <- sum(a * d$estimate[g])
    d$delta_se[i] <- sqrt(sum(a^2 * d$se[g]^2))
    d$anchor_tau_share[i] <- sum(a^2)
    d$anchor_year[i] <- y0
    d$included[i] <- d$year[i] > y0 & !d$source_id[i] %in% d$source_id[g]
  }
  out <- score_rows(d, d$tau, d$tau_source, use)
  out$signed_error <- out$estimate - out$delta     # score_rows() leaves it as it was
  out$scored <- out$included & !is.na(out$crps) & !is.na(out$skill_crps)
  out$expected <- skill_crps(out$se^2 + out$tau^2, out$ref_delta_se^2, out$commitment_sd^2)
  out
}
# Scored rows with no estimate between the pool and themselves: there the
# commitment is the running reference, so the skill must be 0.
next_rows <- function(d, first) {
  use <- evidence_rows(d)
  moved <- !is.na(d$start) & d$start > first$start & d$scored
  moved & vapply(seq_len(nrow(d)), function(i)
    !any(use & d$relation == d$relation[i] & d$year > d$start[i] & d$year < d$year[i]), logical(1))
}
frozen <- NULL
apply_rules <- function(data, label, source = "source_id") {
  fit <- suppressWarnings(qtp(data, commitment = "earliest", source = source))
  first <- restart(fit, DATA_RULES[1L, ])
  gate(paste0(label, ": S0 is qtp(commitment = 'earliest')"), first$crps[first$scored], fit$rows$crps[first$scored], 0)
  rel0 <- unique(first$relation[first$scored])
  list(first = first, table = do.call(rbind, lapply(seq_len(nrow(DATA_RULES)), function(r) {
    d <- restart(fit, DATA_RULES[r, ])
    frozen <<- c(frozen, d$skill_crps[next_rows(d, first)])
    s <- d$scored
    m <- match(rel0, d$relation)
    moved <- !is.na(d$start[m]) & d$start[m] > first$start[m]
    one <- function(z, i) if (any(i)) mean(z[i]) else NA_real_
    data.frame(data = label, rule = DATA_RULES$rule[r], relations = length(rel0), moved = sum(moved),
               never = sum(is.na(d$start[m])), still_scored = length(unique(d$relation[s])),
               rows = sum(s), lost = 1 - sum(s) / sum(first$scored),
               shift = if (any(moved)) mean(abs(d$delta[m] - first$delta[m])[moved]) else 0,
               skill_first_all = one(first$skill_crps, first$scored), skill_first = one(first$skill_crps, s),
               skill = one(d$skill_crps, s), change = one(d$skill_crps - first$skill_crps, s),
               change_expected = one(d$expected - first$expected, s),
               expected_first = one(first$expected, s), expected = one(d$expected, s),
               cover_first = one(first$covered_95, s), cover = one(d$covered_95, s),
               z2_first = one(first$z^2, s), z2 = one(d$z^2, s),
               curve_first = sum(first$skill_crps[s]), curve = sum(d$skill_crps[s]),
               curve_first_expected = sum(first$expected[s]), curve_expected = sum(d$expected[s]),
               mean_error_first = one(first$signed_error, s), mean_error = one(d$signed_error, s))
  })))
}
tpb <- qtp_read(ex("tpb.csv"))
provided <- suppressWarnings(qtp(tpb, commitment = "provided"))$rows
q <- provided$included & !is.na(provided$skill_crps)
v <- provided$se^2 + provided$tau^2
gate("TPB sheet: mean CRPS skill -.021, expected -.025 (README, proofs entry 13)",
     round(c(mean(provided$skill_crps[q]), mean(skill_crps(v, provided$ref_delta_se^2, provided$commitment_sd^2)[q])), 3),
     c(-.021, -.025), 1e-12)
tpb <- tpb[is.na(tpb$moderator_level) | tpb$moderator_level == "", ]
tpb$delta <- tpb$delta_se <- tpb$anchor_id <- tpb$anchor_year <- NULL
itt <- qtp_read(ex("itt-samples.csv"), type = "samples")
itt <- itt[as.logical(itt$published), ]
ib <- qtp_read(ex("tpb-ib-samples.csv"), type = "samples")
fits <- list(apply_rules(tpb, "TPB sheet"), apply_rules(itt, "Integrated threat", "paper_id"),
             apply_rules(ib, "Intention-behavior", "paper_id"))
part3 <- do.call(rbind, lapply(fits, `[[`, "table"))
gate(paste("a pooled start is the running reference, frozen: skill 0 at the next estimates,", length(frozen), "rows"),
     frozen, 0, 1e-12)
section("Part 3. Start rules on the bundled data (columns with `first`: the first estimate on the same rows)")
show(part3[1:9])
show(part3[c(1, 2, 7, 10:16)], 4)
show(part3[c(1, 2, 7, 17:20, 25:26)])
show(part3[c(1, 2, 7, 21:24)])
save_csv(part3, "data-rules.csv")
# How long the TPB series are, and the tau of each relation
f <- fits[[1L]]$first
series <- data.frame(relation = unique(f$relation[f$scored]))
series$rows <- as.integer(table(f$relation[evidence_rows(f)])[series$relation])
series$tau <- f$tau[match(series$relation, f$relation)]
never10 <- restart(suppressWarnings(qtp(tpb, commitment = "earliest")), DATA_RULES[DATA_RULES$rule == "S2 f=.10 tau=.10", ])
series$starts_f10_tau10 <- !is.na(never10$start[match(series$relation, never10$relation)])
save_csv(series, "tpb-series.csv")
note("TPB: median tau of the relations", stats::median(series$tau))
note("TPB: share of relations with tau of .10 or more", mean(series$tau >= .10))
note("TPB: relations with at most 4 rows", sum(series$rows <= 4))
note("TPB: of these, never start with S2 f=.10 tau=.10", sum(!series$starts_f10_tau10[series$rows <= 4]))
# The first intention-behavior sample against the random-effects mean of the later ones
d <- fits[[3L]]$first
l <- d[d$scored, ]
w <- 1 / (l$se^2 + l$tau^2)
later <- sum(w * l$estimate) / sum(w)
z <- (l$delta[1L] - later) / sqrt(l$commitment_sd[1L]^2 + 1 / sum(w))
note("Intention-behavior: first sample, r", tanh(l$delta[1L]))
note("Intention-behavior: mean of the later samples, r", tanh(later))
note("Intention-behavior: difference in SDs", z)
note("Intention-behavior: two-sided p", 2 * stats::pnorm(-abs(z)))
# The advice: a pooled start entered by hand, with its sampling SE and with its
# random-effects SE
fit <- suppressWarnings(qtp(ib, commitment = "earliest", source = "paper_id"))
pool <- restart(fit, DATA_RULES[DATA_RULES$rule == "S3 k=10", ])
y0 <- pool$start[1L]
member <- evidence_rows(pool) & pool$year <= y0
by_hand <- function(stated) {
  own <- transform(ib, delta = pool$delta[1L], delta_se = stated, anchor_type = "historical", anchor_year = y0,
                   anchor_id = paste(unique(pool$source_id[member]), collapse = ";"))
  r <- suppressWarnings(qtp(own, commitment = "provided", source = "paper_id"))$rows
  s <- r$included & !is.na(r$skill_crps)
  c(rows = sum(s), sd = r$commitment_sd[1L], skill = mean(r$skill_crps[s]), coverage = mean(r$covered_95[s]))
}
s <- pool$scored
advice <- rbind(study = c(sum(s), pool$commitment_sd[1L], mean(pool$skill_crps[s]), mean(pool$covered_95[s])),
                by_hand(pool$delta_se[1L]), by_hand(pool$commitment_sd[1L]))
gate("a pool of 10 samples or more entered with its sampling SE gives the start S3 k=10", advice[2L, ], advice[1L, ], 2e-4)
note("Intention-behavior, pool entered with its sampling SE: commitment_sd", advice[2L, "sd"])
note("Intention-behavior, pool entered with its random-effects SE: commitment_sd", advice[3L, "sd"])
note("Intention-behavior, pool entered with its random-effects SE: coverage", advice[3L, "coverage"])
section("Part 3. The first estimates of the study-level examples")
# k_needed: samples that S2 (f = .10) needs with the relation's tau and an SE of .10
# luck: SD over first estimates of this kind of the expected mean CRPS skill
founders <- do.call(rbind, lapply(fits[2:3], function(f) do.call(rbind, lapply(split(f$first, f$first$relation), function(d) {
  q <- d[d$scored, ]
  data.frame(relation = d$relation[1L], year = d$anchor_year[1L], delta = d$delta[1L], delta_se = d$delta_se[1L],
             tau = d$tau[1L], commitment_sd = q$commitment_sd[1L], k_needed = ceiling(Z^2 * (d$tau[1L]^2 + .01) / .01),
             samples = sum(evidence_rows(d)), skill = mean(q$skill_crps), expected = mean(q$expected),
             luck = luck_crps(mean(q$se^2 + q$tau^2), q$commitment_sd[1L]^2))
}))))
show(founders)
save_csv(founders, "first-estimates.csv")

section("Part 3. Would each published review count as a commitment?")
reviews_of <- function(samples, reviews, members, label) {
  fit <- suppressWarnings(qtp_reviews(samples, reviews, membership = members))
  r <- reviews
  # sampling variance that is left when the printed heterogeneity is taken out
  sampling <- pmax(0, r$se^2 - ifelse(is.na(r$tau), 0, r$tau)^2 / r$k)
  half <- function(plan) Z * sqrt(sampling + plan^2 / r$k)
  s <- fit$rows[fit$rows$included & !is.na(fit$rows$skill_crps), ]
  i <- lapply(seq_len(nrow(r)), function(j) s$review_id == r$review_id[j] & s$relation == r$relation[j])
  m <- function(col) vapply(i, function(k) if (any(k)) mean(s[[col]][k]) else NA_real_, 0)
  s$z2 <- s$z^2
  data.frame(data = label, review = r$review_id, relation = substr(r$relation, 1, 12), k = r$k, se = r$se,
             S1 = half(0), S2_plan10 = half(.10), S2_own = Z * r$se, fails_f10 = Z * r$se > .10,
             fails_k5 = r$k < 5, rows = vapply(i, sum, 0L), commitment_sd = m("commitment_sd"),
             skill = m("skill_crps"), coverage = m("covered_95"), z2 = m("z2"))
}
revs <- rbind(
  reviews_of(itt, qtp_read(ex("itt-reviews.csv"), type = "reviews"),
             qtp_read(ex("itt-membership.csv"), type = "membership"), "Integrated threat"),
  reviews_of(ib, qtp_read(ex("tpb-ib-reviews.csv"), type = "reviews"),
             qtp_read(ex("tpb-ib-membership.csv"), type = "membership"), "Intention-behavior"))
show(revs)
save_csv(revs, "reviews.csv")

section("Single numbers")
show(numbers, 4)
save_csv(numbers, "numbers.csv")

section("Gates")
print(gates, row.names = FALSE)
save_csv(gates, "gates.csv", 12)
if (!all(gates$passed)) stop("A gate failed")
