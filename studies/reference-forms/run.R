# Two changes to the running reference that were proposed: quantiles of a t
# distribution in place of normal ones, and weights by sample size for raw
# correlations. See README.md.
# From the top folder of the repository, about ten minutes with one process:
#   Rscript --vanilla studies/reference-forms/run.R [part ...]
# Parts: exact, uneven, zero, readings, raw, programs, pet, other (default: all)
part <- commandArgs(TRUE)
if (!length(part)) part <- c("exact", "uneven", "zero", "readings", "raw", "programs", "pet", "other")
OUT <- "studies/reference-forms"
options(width = 190)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
save_csv <- function(x, file, digits = 4) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  utils::write.csv(x, file.path(OUT, file), row.names = FALSE, na = "")
}
section <- function(x) cat("\n==== ", x, "\n", sep = "")
show <- function(x, digits = 3) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  print(x, row.names = FALSE)
}
cells_of <- function(...) expand.grid(..., stringsAsFactors = FALSE)
Z <- stats::qnorm(.975)

# CRPS of a standard normal and of a standard t forecast (df > 1; Jordan, Krueger & Lerch 2019)
n_crps <- function(z) z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)
t_crps <- function(z, df) z * (2 * stats::pt(z, df) - 1) + 2 * stats::dt(z, df) * (df + z^2) / (df - 1) -
  2 * sqrt(df) / (df - 1) * exp(lbeta(.5, df - .5) - 2 * lbeta(.5, df / 2))
log_score <- function(z, sd, df) (if (is.infinite(df)) stats::dnorm(z, log = TRUE) else stats::dt(z, df, log = TRUE)) - log(sd)
crps_score <- function(z, sd, df) sd * (if (is.infinite(df)) n_crps(z) else t_crps(z, df))
# DerSimonian-Laird tau^2, one relation per column
dl <- function(y, v) {
  w <- 1 / v; W <- colSums(w); m <- colSums(w * y) / W
  pmax(0, (colSums(w * (y - rep(m, each = nrow(y)))^2) - nrow(y) + 1) / (W - colSums(w^2) / W))
}

# ------------------------------------------------------------ exact
# Equal SEs s. Then tau^2 is estimated as max(0, S^2 - s^2), with S^2 the sample
# variance, so a forecast uses max(S^2, s^2). Unit: s^2 + tau^2 = 1. a = s^2.
if ("exact" %in% part) {
  # tau from the k earlier studies: S^2 is independent of the next result
  prequential <- function(k, a, crit) {
    df <- k - 1; above <- stats::pchisq(a * df, df, lower.tail = FALSE)
    up <- stats::integrate(function(x) stats::dchisq(x, df) * (2 * stats::pnorm(crit * sqrt(x / df)) - 1), a * df, Inf, rel.tol = 1e-9)$value
    zero <- 2 * stats::pnorm(crit * sqrt(a)) - 1
    c(all = up + (1 - above) * zero, tau_above_0 = up / above, tau_0 = zero)
  }
  # tau from all n studies: given V, the other n - 2 squared residuals, u^2 <= crit^2 max((u^2 + V) / (n - 1), a)
  relation <- function(n, a, crit) {
    b <- crit^2 / (n - 1)
    f <- function(V) stats::dchisq(V, n - 2) * stats::pchisq(pmax(if (b >= 1) Inf else b * V / (1 - b), crit^2 * a), 1)
    sum(vapply(split(c(0, stats::qchisq(c(.05, .25, .5, .75, .95, .9999), n - 2), Inf)[c(1:7, 2:8)], rep(1:7, 2)),
               function(x) stats::integrate(f, x[1], x[2], rel.tol = 1e-8)$value, 0))
  }
  stopifnot(abs(prequential(10, 1e-9, Z)[["all"]] - (2 * stats::pt(Z, 9) - 1)) < 1e-6,
            abs(relation(10, 1e-9, Z) - stats::pbeta(Z^2 / 9, .5, 4)) < 1e-6)
  cells <- cells_of(studies = c(4, 5, 7, 10, 15, 20, 30, 40), tau_by_se = c(.5, 1, 2), tau_from = c("earlier studies", "all studies"))[3:1]
  t_exact <- cbind(cells, t(mapply(function(from, ratio, m) {
    a <- 1 / (1 + ratio^2); crit <- stats::qt(.975, m - 1)
    if (from == "all studies") return(c(normal = relation(m, a, Z), t = relation(m, a, crit), normal_tau_above_0 = NA, t_tau_above_0 = NA, normal_tau_0 = NA))
    x <- prequential(m, a, Z); y <- prequential(m, a, crit)
    c(normal = x[["all"]], t = y[["all"]], normal_tau_above_0 = x[["tau_above_0"]], t_tau_above_0 = y[["tau_above_0"]], normal_tau_0 = x[["tau_0"]])
  }, cells$tau_from, cells$tau_by_se, cells$studies)))
  save_csv(t_exact, "t-exact.csv")
  section("Share of results inside the 95% interval of the reference, equal SEs (numerical integration). studies: the earlier ones, or all of them. t: studies - 1 df")
  show(t_exact)
}

# ------------------------------------------------------------ uneven
# Shapes of the true effects, all with mean 0 and SD 1 (those of sim17; wild: one result in 50 far off)
effects <- function(shape, m) switch(shape,
  normal = , wild = stats::rnorm(m), "t, 5 df" = stats::rt(m, 5) * sqrt(3 / 5), "t, 3 df" = stats::rt(m, 3) * sqrt(1 / 3),
  "skewness 1" = (stats::rgamma(m, 4) - 4) / 2, "skewness 2" = stats::rexp(m) - 1,
  "two groups" = , "a few apart" = { p <- if (shape == "two groups") .3 else .1; gap <- sqrt(.8 / (p * (1 - p)))
    (stats::runif(m) < p) * gap - p * gap + sqrt(.2) * stats::rnorm(m) })
# Scores of the reference and of a commitment, for studies 5 to n of each relation
score_rows <- function(y, s, tau_from, commitment, dfs) {
  n <- nrow(y); all <- if (tau_from == "all studies") dl(y, s^2)
  lapply(5:n, function(i) {
    e <- seq_len(i - 1L)
    t2 <- if (is.null(all)) dl(y[e, , drop = FALSE], s[e, , drop = FALSE]^2) else all
    w <- 1 / (s[e, ]^2 + rep(t2, each = i - 1L)); W <- colSums(w); sd <- sqrt(s[i, ]^2 + t2); sd_ref <- sqrt(sd^2 + 1 / W)
    lapply(dfs(i - 1L), function(df) {
      a <- (y[i, ] - colSums(w * y[e, ]) / W) / sd_ref; b <- (y[i, ] - commitment) / sd; q <- stats::qt(.975, df)
      list(ref_in = abs(a) <= q, ref_log = log_score(a, sd_ref, df), skill_log = log_score(b, sd, df) - log_score(a, sd_ref, df),
           skill_crps = crps_score(a, sd_ref, df) - crps_score(b, sd, df))
    })
  })
}
if ("uneven" %in% part) {
  cells <- cells_of(shape = c("normal", "t, 5 df", "t, 3 df", "skewness 1", "skewness 2", "two groups", "a few apart", "wild"),
                    tau = c(.05, .10, .25), studies = c(10L, 20L, 40L), tau_from = c("all studies", "earlier studies"))
  cells <- cells[cells$shape == "normal" | cells$tau > .05, ]
  uneven <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
    set.seed(1000 + j); g <- cells[j, ]; n <- g$studies; N <- if (n == 40L) 2000L else 4000L
    s <- matrix(stats::runif(n * N, .05, .15), n); y <- .3 + g$tau * matrix(effects(g$shape, n * N), n) + s * stats::rnorm(n * N)
    if (g$shape == "wild") y <- y + (stats::runif(n * N) < .02) * 5 * sqrt(s^2 + g$tau^2)
    x <- score_rows(y, s, g$tau_from, .3, function(k) c(normal = Inf, "k - 1" = k - 1, "k - 2" = k - 2))
    per <- function(df, what) rowMeans(vapply(x, function(r) as.numeric(r[[df]][[what]]), numeric(N)))
    base <- per("normal", "ref_log")
    do.call(rbind, lapply(names(x[[1]]), function(df) { gain <- per(df, "ref_log") - base
      data.frame(g, df, inside_95 = mean(per(df, "ref_in")), gain_log = mean(gain), se_gain_log = stats::sd(gain) / sqrt(N),
                 skill_log_right = mean(per(df, "skill_log")), skill_crps_right = mean(per(df, "skill_crps")), row.names = NULL) }))
  }))
  save_csv(uneven, "t-uneven.csv", 5)
  section("SEs from .05 to .15. Cells in which a t lowers or raises the log score of the reference by more than 2 Monte Carlo SEs, of 51")
  for (from in unique(uneven$tau_from)) for (df in c("k - 1", "k - 2")) { u <- uneven[uneven$tau_from == from & uneven$df == df, ]
    cat("tau from", from, ", df", df, ": lower", sum(u$gain_log < -2 * u$se_gain_log), " higher", sum(u$gain_log > 2 * u$se_gain_log), "\n") }
  show(uneven[uneven$shape == "normal", ])
}

# ------------------------------------------------------------ zero
if ("zero" %in% part) {
  set.seed(2); n <- 10L
  zero <- do.call(rbind, lapply(c("relation", "prequential"), function(mode) do.call(rbind, lapply(c(.05, .10, .25), function(tau) {
    R <- if (mode == "relation") 500L else 2500L
    d <- data.frame(relation = rep(sprintf("r%05d", 1:R), each = n), year = rep(2000L + 1:n, R), se = stats::runif(R * n, .05, .15),
                    source_id = paste0("s", seq_len(R * n)), delta = .3, delta_se = 0, anchor_type = "theory_derived")
    d$estimate <- .3 + tau * stats::rnorm(R * n) + d$se * stats::rnorm(R * n)
    f <- suppressWarnings(qtp(d, commitment = "provided", tau = mode))$rows; f$k <- f$year - 2001L; f <- f[f$k >= 4, ]
    z <- abs(f$estimate - f$ref_delta) / sqrt(f$se^2 + f$tau^2 + f$ref_delta_se^2)
    do.call(rbind, lapply(c("all", "tau above 0", "tau 0"), function(w) {
      i <- switch(w, all = rep(TRUE, nrow(f)), "tau above 0" = f$tau > 0, "tau 0" = f$tau == 0)
      data.frame(tau_argument = mode, true_tau = tau, rows = w, share = mean(i), normal = mean(z[i] < Z), t = mean(z[i] < stats::qt(.975, f$k[i] - 1)))
    }))
  }))))
  zero <- zero[zero$share > 0, ]
  save_csv(zero, "tau-zero.csv")
  section("The same through qtp(): 10 studies per relation, 4 to 9 earlier ones, SEs from .05 to .15")
  show(zero)
}

# ------------------------------------------------------------ readings
if ("readings" %in% part) {
  set.seed(3); P <- 2000L
  cells <- cells_of(tau = c(.10, .25), studies = c(10L, 20L), tau_from = c("all studies", "earlier studies"))[3:1]
  readings <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
    g <- cells[j, ]; n <- g$studies; K <- 6L * P
    s <- matrix(stats::runif(n * K, .05, .15), n); y <- .3 + g$tau * matrix(stats::rnorm(n * K), n) + s * stats::rnorm(n * K)
    do.call(rbind, lapply(c(0, .6), function(off) {
      x <- score_rows(y, s, g$tau_from, .3 + off * sqrt(.01 + g$tau^2), function(k) c(normal = Inf, t = k - 1))
      do.call(rbind, lapply(c("skill_log", "skill_crps"), function(what) {
        r <- lapply(c("normal", "t"), function(df) { v <- do.call(rbind, lapply(x, function(r) matrix(r[[df]][[what]], 6L)))
          m <- colMeans(v); se <- sqrt((colMeans(v^2) - m^2) / (nrow(v) - 1)); list(mean = mean(m), side = (m - Z * se > 0) - (m + Z * se < 0)) })
        data.frame(g, off_in_sds = off, score = what, normal = r[[1]]$mean, t = r[[2]]$mean, other_reading = mean(r[[1]]$side != r[[2]]$side),
                   reversed = mean(r[[1]]$side * r[[2]]$side < 0), row.names = NULL)
      }))
    }))
  }))
  save_csv(readings, "readings.csv", 5)
  section("Mean skill with normal and with t forecasts (k - 1 df), 6 relations, and the share of programs whose 95% interval then lies on another side of 0")
  show(readings, 4)
}

# ------------------------------------------------------------ raw correlations
# Exact density of r in samples of N people (Hotelling). True effects normal on the scale of Fisher z
dens_r <- function(r, rho, N) {
  x <- (rho * r + 1) / 2; h <- 1; term <- 1
  for (j in 0:60) { term <- term * (.5 + j)^2 / (N - .5 + j) * x / (j + 1); h <- h + term; if (max(abs(term)) < 1e-16) break }
  exp(log(N - 2) + lgamma(N - 1) - lgamma(N - .5) - .5 * log(2 * pi) + (N - 1) / 2 * log1p(-rho^2) + (N - 4) / 2 * log1p(-r^2) - (N - 1.5) * log1p(-rho * r)) * h
}
law_r <- function(rho, N, tau) {                    # values of r, their probabilities and their squared SEs
  a <- atanh(rho); sd <- sqrt(tau^2 + 1 / (N - 3)); r <- tanh(seq(a - 9 * sd, a + 9 * sd, length.out = 1201L))
  u <- if (tau > 0) seq(-7, 7, length.out = 141L) else 0; wu <- stats::dnorm(u) / sum(stats::dnorm(u))
  f <- numeric(length(r)); for (j in seq_along(u)) f <- f + wu[j] * dens_r(r, tanh(a + tau * u[j]), N)
  f <- f * (1 - r^2)
  list(r = r, p = f / sum(f), v = (1 - r^2)^2 / (N - 1), true = sum(wu * tanh(a + tau * u)))
}
if ("raw" %in% part) {
  stopifnot(abs(stats::integrate(dens_r, -1, 1, rho = .5, N = 20)$value - 1) < 1e-6)
  tau_many <- function(y, p, v) { w <- p / v; m <- sum(w * y) / sum(w); max(0, (sum(w * (y - m)^2) - 1) / sum(w)) }   # DerSimonian-Laird, many studies
  raw <- cells_of(people = c(20, 50, 100, 200, 1000), tau = c(0, .10, .25), r = c(.1, .3, .5))[3:1]
  raw <- cbind(raw, t(mapply(function(rho, tau, N) {
    x <- law_r(rho, N, tau); t2 <- tau_many(x$r, x$p, x$v); w <- x$p / (x$v + t2)
    i <- seq(1, 1201, by = 6); p <- x$p[i] / sum(x$p[i]); a <- 1 / x$v[i]; y <- a * x$r[i]; d <- x$true
    lr <- sum(x$p * d * (x$r - d / 2) / x$v); z <- atanh(x$r)
    c(reference = sum(w * x$r) / sum(w) - d, formula = 3.5 * d * (1 - d^2) / N, tau_estimated = sqrt(t2),
      tau_estimated_z = sqrt(tau_many(z, x$p, rep(1 / (N - 3), 1201))), two_ties = sum(outer(p, p) * outer(y, y, `+`) / outer(a, a, `+`)) - d,
      no_tau_in_weights = sum(x$p / x$v * x$r) / sum(x$p / x$v) - d,
      log_lr = lr, log_lr_z = if (tau == 0) sum(x$p * atanh(rho) * (z - atanh(rho) / 2)) * (N - 3) else NA, log_lr_exact = if (tau == 0) -N / 2 * log(1 - rho^2) else NA)
  }, raw$r, raw$tau, raw$people)))
  save_csv(raw, "raw-r.csv")
  section("Raw correlations, many studies (numerical integration): error of the reference, of two pooled ties and of weights without tau; mean log_lr of a right commitment")
  show(raw)
}

draw_r <- function(rho, N) {                        # r of samples of N people with the true correlations rho
  x <- rho * sqrt(stats::rchisq(length(rho), N - 1)) + sqrt(1 - rho^2) * stats::rnorm(length(rho))
  x / sqrt(x^2 + (1 - rho^2) * stats::rchisq(length(rho), N - 2))
}
people <- function(m, lo, hi) round(exp(stats::runif(m, log(lo), log(hi))))

# ------------------------------------------------------------ programs
# The same correlations entered in four ways, and a control with exactly normal
# errors. Programs of 6 relations. Two commitments are half a predictive SD
# above and below the truth; a third is right.
if ("programs" %in% part) {
  P <- 3000L; REL <- 6L
  cells <- cells_of(r = c(.3, .5, .7), tau = c(.10, .25), size = 1:3, studies = 20L)
  lo <- c(20, 50, 100); hi <- c(100, 200, 400)
  programs <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
    set.seed(4000 + j); g <- cells[j, ]; n <- g$studies; K <- P * REL
    N <- matrix(people(n * K, lo[g$size], hi[g$size]), n); a <- atanh(g$r)
    r <- matrix(draw_r(tanh(a + g$tau * stats::rnorm(n * K)), c(N)), n)
    true_r <- mean(tanh(a + g$tau * stats::qnorm(stats::ppoints(4001)))); m <- colSums(N * r) / colSums(N)
    own <- list(y = r, v = (1 - r^2)^2 / (N - 1), true = true_r)
    ways <- list("raw r" = own, "raw r, reference weighted by N" = c(own, list(W = N)),
                 "raw r, SE from N and the mean r" = list(y = r, v = rep((1 - m^2)^2, each = n) / (N - 1), true = true_r),
                 "Fisher z" = list(y = atanh(r), v = 1 / (N - 3), true = a),
                 "exactly normal" = list(y = a + sqrt(g$tau^2 + 1 / (N - 3)) * stats::rnorm(n * K), v = 1 / (N - 3), true = a))
    do.call(rbind, lapply(names(ways), function(way) {
      e <- ways[[way]]; tv <- e$v + rep(dl(e$y, e$v), each = n); W <- if (is.null(e$W)) 1 / tv else e$W
      cum <- function(x) apply(x, 2L, cumsum)[-n, , drop = FALSE]
      ref <- cum(W * e$y) / cum(W); ref_v <- cum(W^2 * tv) / cum(W)^2
      y <- e$y[-1L, ]; sd <- sqrt(tv[-1L, ]); off <- .5 * mean(sd); sd_ref <- sqrt(sd^2 + ref_v)
      lg <- function(mu, sd) stats::dnorm(y, mu, sd, log = TRUE); cr <- function(mu, sd) sd * n_crps((y - mu) / sd)
      favor <- function(d) { d <- matrix(d, (n - 1L) * REL); k <- nrow(d); m <- colMeans(d)
        t <- m / sqrt((colMeans(d^2) - m^2) / (k - 1)); c(mean(t > stats::qt(.975, k - 1)), mean(t < -stats::qt(.975, k - 1))) }
      by_log <- favor(lg(e$true + off, sd) - lg(e$true - off, sd)); by_crps <- favor(cr(e$true - off, sd) - cr(e$true + off, sd))
      data.frame(r = g$r, tau = g$tau, people = paste0(lo[g$size], " to ", hi[g$size]), entered = way, higher_log = by_log[1], lower_log = by_log[2],
                 higher_crps = by_crps[1], lower_crps = by_crps[2], skill_log_right = mean(lg(e$true, sd) - lg(ref, sd_ref)),
                 reference_error = mean(ref[n - 1L, ]) - e$true)
    }))
  }))
  save_csv(programs, "raw-programs.csv")
  section("Two equally wrong commitments: share of programs in which the paired test favors the higher or the lower one (.025 each by chance)")
  show(programs)
  x <- split(programs$skill_log_right, programs$entered); gap <- x[["Fisher z"]] - x[["raw r"]]
  cat("Share of the gap in the log skill of a right commitment between raw r and Fisher z that weights by N close: median",
      round(stats::median((x[["raw r, reference weighted by N"]] - x[["raw r"]]) / gap), 2), ", gaps from", round(min(gap), 4), "to", round(max(gap), 4), "\n")
}

# ------------------------------------------------------------ pet
pet_p <- function(y, s) chk_wls(y, s, 1 / (s^2 + tau2_estimate(y, s^2, "PM")))[["p"]]
if ("pet" %in% part) {
  P <- 2000L
  cells <- cells_of(studies = c(10L, 20L, 40L), people = c("100", "20 to 100", "40 to 400"), effect = 1:3, measure = c("r", "Fisher z", "g"))[4:1]
  cells <- cells[!(cells$measure == "Fisher z" & cells$people == "100"), ]   # all SEs equal: the check does not run
  cells$effect <- ifelse(cells$measure == "g", c(.2, .5, .8)[cells$effect], c(.1, .3, .5)[cells$effect])
  cells$finding <- vapply(seq_len(nrow(cells)), function(j) {
    set.seed(5000 + j); g <- cells[j, ]; b <- range(as.numeric(strsplit(g$people, " to ")[[1]])); k <- g$studies
    mean(replicate(P, {
      N <- 2 * round(people(k, b[1], b[2]) / 2)
      if (g$measure == "g") {
        y <- (g$effect + .2 * stats::rnorm(k) + sqrt(4 / N) * stats::rnorm(k)) / sqrt(stats::rchisq(k, N - 2) / (N - 2)) * (1 - 3 / (4 * (N - 2) - 1))
        pet_p(y, sqrt(4 / N + y^2 / (2 * N)))
      } else {
        r <- draw_r(tanh(atanh(g$effect) + .1 * stats::rnorm(k)), N)
        if (g$measure == "r") pet_p(r, (1 - r^2) / sqrt(N - 1)) else pet_p(atanh(r), 1 / sqrt(N - 3))
      }
    }) < .05)
  }, 0)
  save_csv(cells, "pet.csv")
  section("The check pet without any selection: share of relations with p < .05 (tau .10 for r and z, .20 for g)")
  show(stats::reshape(cells, idvar = c("measure", "effect", "people"), timevar = "studies", direction = "wide"))

  # The layout of the bundled sheet, whose rows are meta-analyses of very different size
  set.seed(6)
  f <- suppressWarnings(qtp(qtp_read(system.file("extdata", "tpb.csv", package = "qtpR")), commitment = "provided"))$rows
  f <- f[!is.na(f$estimate) & !is.na(f$se), ]; f <- f[!duplicated(f[c("relation", "source_id", "year", "estimate", "se")]), ]
  f <- split(f, f$relation); f <- f[vapply(f, nrow, 1L) >= 10]
  sheet <- do.call(rbind, lapply(names(f), function(relation) {
    x <- f[[relation]]; s <- x$se / (1 - x$estimate^2); z <- atanh(x$estimate); t2 <- tau2_estimate(z, s^2, "PM"); w <- 1 / (s^2 + t2); m <- sum(w * z) / sum(w)
    p <- replicate(1000, { y <- m + sqrt(t2) * stats::rnorm(length(z)) + s * stats::rnorm(length(z)); c(pet_p(tanh(y), s * (1 - tanh(y)^2)), pet_p(y, s)) })
    data.frame(relation, rows = nrow(x), mean_r = tanh(m), tau_z = sqrt(t2), raw_r = mean(p[1, ] < .05), fisher_z = mean(p[2, ] < .05))
  }))
  save_csv(sheet, "pet-sheet.csv")
  section("The same in the layout of the bundled sheet")
  show(sheet)
  cat("At least one finding in these relations, if they are independent: raw r", round(1 - prod(1 - sheet$raw_r), 3), " Fisher z", round(1 - prod(1 - sheet$fisher_z), 3), "\n")
}

# ------------------------------------------------------------ other
if ("other" %in% part) {
  out <- NULL
  note <- function(what, value) out <<- rbind(out, data.frame(what = what, value = value))
  set.seed(7)
  # The Q test of the table `tau` of qtp_check(): 20 samples, no heterogeneity
  M <- 20000L
  for (r0 in c(.3, .5)) for (N in c(20, 50, 100)) {
    r <- matrix(draw_r(rep(r0, 20 * M), N), 20)
    q <- function(y, v) { w <- 1 / v; m <- colSums(w * y) / colSums(w); mean(colSums(w * (y - rep(m, each = 20))^2) > stats::qchisq(.95, 19)) }
    note(sprintf("Q test, no heterogeneity, r %.1f, %d people: finds some, raw r", r0, N), q(r, (1 - r^2)^2 / (N - 1)))
    note(sprintf("Q test, no heterogeneity, r %.1f, %d people: finds some, Fisher z", r0, N), q(atanh(r), 0 * r + 1 / (N - 3)))
  }
  # Two tied first estimates by qtp_founders()
  m <- 4000L; r <- draw_r(tanh(atanh(.3) + .25 * stats::rnorm(2 * m)), rep(200, 2 * m))
  f <- qtp_founders(data.frame(relation = rep(seq_len(m), each = 2), year = 2000, estimate = r, se = (1 - r^2) / sqrt(199), source_id = paste0("s", seq_len(2 * m))), "earliest")
  e <- f$delta[!duplicated(f$relation)] - law_r(.3, 200, .25)$true
  note("qtp_founders(ties = \"pool\"), r .3, tau .25, 200 people: mean error", mean(e))
  note("the same: its Monte Carlo SE", stats::sd(e) / sqrt(m))
  # An SE from N and the mean r sets off the check implied_n, which computes N from each row's own r
  hits <- replicate(25, {
    N <- people(120, 20, 100); r <- draw_r(tanh(atanh(.5) + .25 * stats::rnorm(120)), N); relation <- rep(letters[1:6], each = 20); m <- stats::ave(r, relation)
    vapply(list((1 - r^2) / sqrt(N - 1), (1 - m^2) / sqrt(N - 1)), function(se) {
      d <- data.frame(relation, year = rep(2001:2020, 6), estimate = r, se, source_id = paste0("s", 1:120), delta = .3, delta_se = 0, anchor_type = "theory_derived", metric = "r", n = N)
      x <- suppressWarnings(qtp_check(qtp(d, commitment = "provided"), checks = "integrity", B = 0))$flags
      any(x$severity[x$check == "implied_n"] != "ok")
    }, logical(1))
  })
  note("sheets of 25 with a finding of implied_n, usual SE of r", sum(hits[1, ]))
  note("sheets of 25 with a finding of implied_n, SE from N and the mean r", sum(hits[2, ]))
  save_csv(out, "other.csv")
  section("Other places")
  print(out, digits = 3, right = FALSE, row.names = FALSE)
}
