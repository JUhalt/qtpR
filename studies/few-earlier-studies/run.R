# With tau = "prequential", tau comes from the earlier studies only. Should the
# forecasts then use a t distribution in place of the normal one? See README.md.
# From the top folder of the repository, two to three minutes with one process:
#   Rscript --vanilla studies/few-earlier-studies/run.R [part ...]
# Parts: exact, best, readings, stated, sheet (default: all)
part <- commandArgs(TRUE)
if (!length(part)) part <- c("exact", "best", "readings", "stated", "sheet")
OUT <- "studies/few-earlier-studies"
options(width = 170)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
save_csv <- function(x, file, digits = 5) {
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

# ------------------------------------------------------------ scores
# CRPS of a standard normal and of a standard t forecast, as in studies/reference-forms
n_crps <- function(z) z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)
t_crps <- function(z, df) z * (2 * stats::pt(z, df) - 1) + 2 * stats::dt(z, df) * (df + z^2) / (df - 1) -
  2 * sqrt(df) / (df - 1) * exp(lbeta(.5, df - .5) - 2 * lbeta(.5, df / 2))
log_score <- function(error, sd, df)
  (if (is.infinite(df)) stats::dnorm(error / sd, log = TRUE) else stats::dt(error / sd, df, log = TRUE)) - log(sd)
crps_score <- function(error, sd, df) sd * (if (is.infinite(df)) n_crps(error / sd) else t_crps(error / sd, df))
# The forms that are compared. k: number of earlier studies. `scale` multiplies the SD of the normal form
#   normal  what the package does
#   t       k - 1 df, the same scale
#   t_k     k df and a smaller scale: the best t for the CRPS (README, proof D)
form <- function(name, k) switch(name, normal = list(df = Inf, scale = 1), t = list(df = k - 1, scale = 1),
                                 t_k = list(df = k, scale = sqrt((k - 1) / k)))

# ------------------------------------------------------------ equal SEs
# Unit: s^2 + tau^2 = 1, so the error of a right commitment is N(0, 1). a = s^2.
# S^2 is the variance of the k earlier estimates. The package forecasts with the
# SD D = sqrt(max(S^2, a)). spread() gives the values of D and their probabilities.
spread <- function(k, a, n = 200) {
  df <- k - 1
  x <- exp(seq(log(max(a * df, stats::qchisq(1e-15, df))), log(stats::qchisq(1e-14, df, lower.tail = FALSE)), length.out = n))
  p <- stats::dchisq(x, df) * x * log(x[2] / x[1]); p[c(1, n)] <- p[c(1, n)] / 2       # trapezoid rule on log(x)
  if (a == 0) return(list(D = sqrt(x / df), p = p))
  list(D = sqrt(c(a, x / df)), p = c(stats::pchisq(a * df, df), p))
}
E <- seq(-8, 8, by = .1); PE <- stats::dnorm(E) / sum(stats::dnorm(E))                 # a standard normal error
# Expected score of a forecast with the SD `sd` (one value for each D), if its error is N(off, r^2)
mean_score <- function(score, d, r, off, f, sd = r * d$D) {
  s <- outer(r * E + off, f$scale * sd, function(error, sd) score(error, sd, f$df))
  sum(PE * (s %*% d$p))
}
# Expected skill of commitments that are off by `off`, against the mean of the k earlier
# estimates. One row per value of `off`. d = TRUE_TAU: the same with the true tau
TRUE_TAU <- list(D = 1, p = 1)
skill <- function(k, d, off, f) {
  r <- sqrt(1 + 1 / k)
  cbind(log = vapply(off, function(b) mean_score(log_score, d, 1, b, f), 0) - mean_score(log_score, d, r, 0, f),
        crps = mean_score(crps_score, d, r, 0, f) - vapply(off, function(b) mean_score(crps_score, d, 1, b, f), 0))
}

if ("exact" %in% part) {
  # Check 1: this is what qtp() does when the SEs are equal
  set.seed(1)
  d <- data.frame(relation = "r", year = 2001:2012, source_id = paste0("s", 1:12), se = .1, delta = .3, delta_se = 0,
                  anchor_type = "theory_derived", estimate = .3 + stats::rnorm(12, 0, .13))
  f <- suppressWarnings(qtp(d, commitment = "provided", tau = "prequential"))$rows
  D <- vapply(4:12, function(i) sqrt(max(stats::var(d$estimate[seq_len(i - 1)]), .01)), 0)
  stopifnot(any(D == .1), any(D > .1), all.equal(sqrt(.01 + f$tau[4:12]^2), D), all.equal(f$ref_delta_se[4:12], D / sqrt(3:11)),
            all.equal(f$crps[4:12], crps_score(d$estimate[4:12] - .3, D, Inf)))
  # Check 2: the integration gives the known values of proofs A and B
  for (k in c(5, 9)) {
    d <- spread(k, 0)
    stopifnot(abs(sum(d$p) - 1) < 1e-6, abs(sum(d$p / d$D^2) - (k - 1) / (k - 3)) < 1e-4,
              abs(skill(k, TRUE_TAU, .6, form("normal", k))[, "log"] - (log(1 + 1 / k) / 2 - .18)) < 1e-6)
  }

  # By how much the normal form multiplies the log loss of a wrong commitment: the mean of 1 / D^2
  factor <- cells_of(tau_by_se = c(0, .5, 1, 2, 5, Inf), earlier = c(3, 4, 5, 6, 9, 19))
  factor$times <- mapply(function(ratio, k) { d <- spread(k, 1 / (1 + ratio^2)); sum(d$p / d$D^2) }, factor$tau_by_se, factor$earlier)
  factor$times[is.infinite(factor$tau_by_se) & factor$earlier == 3] <- Inf
  save_csv(factor, "factor.csv", 4)
  section("The normal form multiplies the log loss of a wrong commitment by (equal SEs; columns: number of earlier studies)")
  show(stats::reshape(factor, idvar = "tau_by_se", timevar = "earlier", direction = "wide"), 2)

  cells <- cells_of(earlier = c(4, 5, 9, 19), tau_by_se = c(.5, 1, 2, Inf))[2:1]
  exact <- do.call(rbind, Map(function(ratio, k) {
    off <- c(0, .3, .6, 1); d <- spread(k, 1 / (1 + ratio^2))
    x <- c(list(true = skill(k, TRUE_TAU, off, form("normal", k))),
           lapply(c(normal = "normal", t = "t", t_k = "t_k"), function(name) skill(k, d, off, form(name, k))))
    data.frame(tau_by_se = ratio, earlier = k, off, log = lapply(x, function(s) s[, "log"]), crps = lapply(x, function(s) s[, "crps"]))
  }, cells$tau_by_se, cells$earlier))
  right <- exact[exact$off == 0, ]                                                      # proof A
  stopifnot(abs(as.matrix(right[c("log.true", "log.normal", "log.t", "log.t_k")]) - log(1 + 1 / right$earlier) / 2) < 1e-5)
  save_csv(exact, "skill.csv")
  section("Expected skill of a commitment that is off by so many predictive SDs (equal SEs). true: with the true tau")
  show(exact, 4)
  cat("Largest distance of the CRPS skill from the value with the true tau:\n")
  print(vapply(c("normal", "t", "t_k"), function(n) max(abs(exact[[paste0("crps.", n)]] - exact$crps.true)), 0), digits = 2)
  cat("Cells of", nrow(exact), "in which the t is nearer to it than the normal form:\n")
  print(c(log = sum(abs(exact$log.t - exact$log.true) < abs(exact$log.normal - exact$log.true) - 1e-6),
          log_farther = sum(abs(exact$log.t - exact$log.true) > abs(exact$log.normal - exact$log.true) + 1e-6),
          crps = sum(abs(exact$crps.t - exact$crps.true) < abs(exact$crps.normal - exact$crps.true) - 1e-6),
          crps_farther = sum(abs(exact$crps.t - exact$crps.true) > abs(exact$crps.normal - exact$crps.true) + 1e-6)))
}

# ------------------------------------------------------------ best
# The best t for each score, for the forecast from the running mean, if tau is never
# estimated as 0. Found by a numerical search over the df and the scale.
if ("best" %in% part) {
  best <- do.call(rbind, lapply(c(4, 5, 9), function(k) do.call(rbind, lapply(c("log", "crps"), function(which) {
    d <- spread(k, 0, 120); r <- sqrt(1 + 1 / k)
    loss <- function(f) mean_score(if (which == "log") function(...) -log_score(...) else crps_score, d, r, 0, f)
    o <- stats::optim(c(log(k - 1), 0), function(p) loss(list(df = 1 + exp(p[1]), scale = exp(p[2]))), control = list(reltol = 1e-10))
    claim <- form(if (which == "log") "t" else "t_k", k)
    data.frame(earlier = k, score = which, best_df = 1 + exp(o$par[1]), best_scale = exp(o$par[2]), claimed_df = claim$df, claimed_scale = claim$scale,
               loss_best = o$value, loss_normal = loss(form("normal", k)), loss_t = loss(form("t", k)), loss_t_k = loss(form("t_k", k)))
  }))))
  stopifnot(abs(best$best_df - best$claimed_df) < .1, abs(best$best_scale - best$claimed_scale) < .005)
  save_csv(best, "best-t.csv")
  section("The best t for each score (scale: as a multiple of S sqrt(1 + 1/k)). Mean loss of the running mean, lower is better")
  show(best, 4)
}

# ------------------------------------------------------------ readings
# Uneven SEs. Programs of 6 relations; studies 5 to n of each relation are scored.
# A reading: the 95% interval of the mean skill lies above 0, below 0 or holds 0.
# The yardstick is the reading of the same program with the true tau.
# `off` is a number for an exact commitment. "first": the commitment is the first estimate,
# with the variance SE^2 + tau^2. "stated": it states the SD .10, and that is right.
dl <- function(y, v) {                                  # DerSimonian-Laird tau^2, one relation per column
  w <- 1 / v; W <- colSums(w); m <- colSums(w * y) / W
  pmax(0, (colSums(w * (y - rep(m, each = nrow(y)))^2) - nrow(y) + 1) / (W - colSums(w^2) / W))
}
read_programs <- function(cells) {
  P <- 1000L; REL <- 6L; FORMS <- c("true", "normal", "t", "t_k")
  do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
    g <- cells[j, ]; n <- g$studies; K <- REL * P
    s <- matrix(stats::runif(n * K, .05, .15), n)
    y <- g$tau * matrix(stats::rnorm(n * K), n) + s * matrix(stats::rnorm(n * K), n)
    delta <- if (g$off == "first") y[1, ] else if (g$off == "stated") .1 * stats::rnorm(K) else g$off * sqrt(.01 + g$tau^2)
    own <- function(t2) if (g$off == "first") s[1, ]^2 + t2 else if (g$off == "stated") .01 else 0
    # skill of every scored row: one list entry per study, in it one matrix per form (columns: log, crps)
    rows <- lapply(5:n, function(i) {
      e <- seq_len(i - 1L); k <- i - 1L; fitted <- dl(y[e, ], s[e, ]^2)
      lapply(stats::setNames(FORMS, FORMS), function(name) {
        t2 <- if (name == "true") rep(g$tau^2, K) else fitted
        f <- form(if (name == "true") "normal" else name, k)
        w <- 1 / (s[e, ]^2 + rep(t2, each = k)); W <- colSums(w)
        sd <- sqrt(s[i, ]^2 + t2 + own(t2)); sd_ref <- sqrt(s[i, ]^2 + t2 + 1 / W); error <- y[i, ] - delta; error_ref <- y[i, ] - colSums(w * y[e, ]) / W
        cbind(log = log_score(error, sd * f$scale, f$df) - log_score(error_ref, sd_ref * f$scale, f$df),
              crps = crps_score(error_ref, sd_ref * f$scale, f$df) - crps_score(error, sd * f$scale, f$df))
      })
    })
    do.call(rbind, lapply(c("log", "crps"), function(what) {
      x <- lapply(stats::setNames(FORMS, FORMS), function(name) {
        v <- do.call(rbind, lapply(rows, function(r) matrix(r[[name]][, what], REL)))   # one column per program
        m <- colMeans(v); half <- stats::qnorm(.975) * sqrt((colMeans(v^2) - m^2) / (nrow(v) - 1))
        list(mean = m, side = (m - half > 0) - (m + half < 0))
      })
      other <- lapply(x, function(u) u$side != x$true$side); gap <- other$t - other$normal
      data.frame(g, score = what, mean = t(vapply(x, function(u) mean(u$mean), 0)),
                 distance = t(vapply(x[-1], function(u) mean(abs(u$mean - x$true$mean)), 0)),
                 other = t(vapply(other[-1], mean, 0)), t_minus_normal = mean(gap), its_se = stats::sd(gap) / sqrt(P), row.names = NULL)
    }))
  }))
}
sum_up <- function(readings) {
  cat("Cells of", nrow(readings) / 2, "in which the CRPS skill with normal forecasts has fewer other readings than the log skill with the t:",
      sum(readings$other.normal[readings$score == "crps"] < readings$other.t[readings$score == "log"]), "\n")
  for (what in c("log", "crps")) {
    x <- readings[readings$score == what, ]
    cat(what, ": mean share of other readings: normal", round(mean(x$other.normal), 3), " t", round(mean(x$other.t), 3), " t_k", round(mean(x$other.t_k), 3),
        "| cells in which the t has fewer:", sum(x$t_minus_normal < 0), ", more:", sum(x$t_minus_normal > 0),
        "| by more than 2 Monte Carlo SEs: fewer", sum(x$t_minus_normal < -2 * x$its_se), ", more", sum(x$t_minus_normal > 2 * x$its_se),
        "| mean distance: normal", signif(mean(x$distance.normal), 2), " t", signif(mean(x$distance.t), 2), "\n")
  }
}
if ("readings" %in% part) {
  set.seed(82)
  readings <- read_programs(cells_of(tau = c(.05, .10, .25), studies = c(10L, 20L), off = c(0, .3, .6)))
  save_csv(readings, "readings.csv")
  section("SEs from .05 to .15, 6 relations. mean: mean skill. distance: mean distance from the skill with the true tau. other: share of programs with another reading")
  show(readings[order(readings$score), ], 4)
  sum_up(readings)
  x <- readings[readings$score == "log", ]
  cat("log, by `off`: mean share of other readings\n"); show(stats::aggregate(cbind(other.normal, other.t) ~ off, x, mean))
}

# ------------------------------------------------------------ stated
# Commitments with an SD of their own. Equal SEs, unit: the predictive SD.
#   stated.csv  the commitment states an SD u, so the package forecasts with sqrt(D^2 + u^2).
#               off = "right": its errors have the SD u. A number: it is off by so much
#   first.csv   the commitment is the first of the k earlier estimates, with the SD D (README,
#               proof F). Its distance from their mean is S (k - 1) / sqrt(k) times the cosine
#               of a random angle with the density sin(angle)^(k - 3)
if ("stated" %in% part) {
  three <- function(k, a, skill_of) {                    # a row: the true tau, normal and t, for both scores
    d <- spread(k, a, 100)
    x <- rbind(skill_of(TRUE_TAU, form("normal", k)), skill_of(d, form("normal", k)), skill_of(d, form("t", k)))
    c(log.true = x[1, 1], log.normal = x[2, 1], log.t = x[3, 1], crps.true = x[1, 2], crps.normal = x[2, 2], crps.t = x[3, 2])
  }
  far <- function(x, form, score) abs(x[[paste0(score, ".", form)]] - x[[paste0(score, ".true")]])
  compare <- function(x) for (score in c("log", "crps")) {
    true <- x[[paste0(score, ".true")]]; normal <- x[[paste0(score, ".normal")]]
    cat(score, ": of", nrow(x), "cells the normal form has the wrong sign in", sum(true * normal < 0), "and is too high in", sum(normal > true),
        "| the t has the wrong sign in", sum(true * x[[paste0(score, ".t")]] < 0), "and is nearer in", sum(far(x, "t", score) < far(x, "normal", score)),
        "| largest distance: normal", round(max(far(x, "normal", score)), 3), " t", round(max(far(x, "t", score)), 3), "\n")
  }
  stated <- cells_of(off = c("right", "0", "0.3", "0.6", "1"), stated_sd = c(.2, .4, .6, .8, 1), tau_by_se = c(.5, 1, 2, 5), earlier = c(4, 5, 9, 19))[4:1]
  stated <- cbind(stated, t(mapply(function(k, ratio, u, off) {
    r <- sqrt(1 + 1 / k); right <- off == "right"; own_r <- if (right) sqrt(1 + u^2) else 1; b <- if (right) 0 else as.numeric(off)
    three(k, 1 / (1 + ratio^2), function(d, f) {
      sd <- sqrt(d$D^2 + u^2)
      c(mean_score(log_score, d, own_r, b, f, sd) - mean_score(log_score, d, r, 0, f), mean_score(crps_score, d, r, 0, f) - mean_score(crps_score, d, own_r, b, f, sd))
    })
  }, stated$earlier, stated$tau_by_se, stated$stated_sd, stated$off)))
  save_csv(stated, "stated.csv")
  section("Commitments that state an SD: expected skill (equal SEs)")
  show(stated[stated$earlier == 5 & stated$stated_sd == .6, ], 4)
  compare(stated)

  first_row <- function(k, a) {
    r <- sqrt(1 + 1 / k); S <- spread(k, 0, 100)
    angle <- (seq_len(15) - .5) * pi / 30; pa <- sin(angle)^(k - 3); pa <- pa / sum(pa)
    three(k, a, function(d, f) {
      if (length(d$D) == 1) own <- function(score) mean_score(score, d, sqrt(2), 0, f) else {
        d <- list(D = sqrt(pmax(S$D^2, a)), p = S$p)
        own <- function(score) sum(pa * vapply(cos(angle), function(x) {
          away <- S$D * (k - 1) / sqrt(k) * x                                             # one value for each S
          error <- outer(r * E, away, "+"); sd <- rep(sqrt(2) * f$scale * d$D, each = length(E))
          sum(PE * (matrix(score(c(error), sd, f$df), length(E)) %*% d$p))
        }, 0))
      }
      c(own(log_score) - mean_score(log_score, d, r, 0, f), mean_score(crps_score, d, r, 0, f) - own(crps_score))
    })
  }
  for (k in c(5, 9)) { x <- first_row(k, 0); stopifnot(abs(x[["log.normal"]] - x[["log.true"]] - (k - 1) / (2 * k * (k - 3))) < 1e-3) }   # proof F
  first <- cells_of(tau_by_se = c(.5, 1, 2, 5), earlier = c(4, 5, 9, 19))[2:1]
  first <- cbind(first, t(mapply(function(k, ratio) first_row(k, 1 / (1 + ratio^2)), first$earlier, first$tau_by_se)))
  save_csv(first, "first.csv")
  section("First estimates as commitments: expected skill (equal SEs)")
  show(first, 4)
  compare(first)

  set.seed(83)
  own_sd <- read_programs(cells_of(tau = c(.05, .10, .25), studies = c(10L, 20L), off = c("first", "stated")))
  save_csv(own_sd, "readings-stated.csv")
  section("The simulation of part `readings` for first estimates, and for right commitments with a stated SD of .10")
  show(own_sd[order(own_sd$off, own_sd$score), ], 4)
  for (kind in c("first", "stated")) { cat(kind, "\n"); sum_up(own_sd[own_sd$off == kind, ]) }
}

# ------------------------------------------------------------ sheet
if ("sheet" %in% part) {
  tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
  p <- suppressWarnings(qtp(tpb, commitment = "provided", tau = "prequential"))$rows
  usable <- p[!is.na(p$estimate) & !is.na(p$se), ]
  p <- p[p$included & !is.na(p$crps) & !is.na(p$ref_delta), ]
  p$earlier <- vapply(seq_len(nrow(p)), function(i) sum(usable$relation == p$relation[i] & usable$year < p$year[i]), 0)
  all_rows <- nrow(p); p <- p[p$earlier >= 3, ]
  sd <- sqrt(p$se^2 + p$tau^2 + p$commitment_sd^2); sd_ref <- sqrt(p$se^2 + p$tau^2 + p$ref_delta_se^2)
  error <- p$estimate - p$delta; error_ref <- p$estimate - p$ref_delta
  stopifnot(all.equal(crps_score(error, sd, Inf), p$crps), all.equal(crps_score(error_ref, sd_ref, Inf), p$ref_crps))
  by_row <- function(score, error, sd, df) vapply(seq_along(error), function(i) score(error[i], sd[i], df[i]), 0)
  both <- function(what, error, sd, error_ref, sd_ref, earlier) do.call(rbind, lapply(c("normal", "t"), function(name) {
    df <- if (name == "t") earlier - 1 else rep(Inf, length(error)); q <- stats::qt(.975, df)
    data.frame(what, form = name, rows = length(error), coverage_commitment = mean(abs(error / sd) < q), coverage_reference = mean(abs(error_ref / sd_ref) < q),
               skill_log = mean(by_row(log_score, error, sd, df) - by_row(log_score, error_ref, sd_ref, df)),
               skill_crps = mean(by_row(crps_score, error_ref, sd_ref, df) - by_row(crps_score, error, sd, df)))
  }))
  # All commitments are first estimates. Without them: tau and the running mean from the other earlier estimates
  stopifnot(p$anchor_tau_share == 1)
  other <- t(vapply(seq_len(nrow(p)), function(i) {
    e <- usable[usable$relation == p$relation[i] & usable$year < p$year[i], ]
    first <- e$year == min(e$year) & abs(e$estimate - p$delta[i]) < 1e-9
    stopifnot(sum(first) == 1); e <- e[!first, ]
    if (nrow(e) < 3) return(c(n = nrow(e), t2 = NA, mean = NA, var = NA))
    t2 <- dl(cbind(e$estimate), cbind(e$se^2)); w <- 1 / (e$se^2 + t2)
    c(n = nrow(e), t2 = t2, mean = sum(w * e$estimate) / sum(w), var = 1 / sum(w))
  }, numeric(4)))
  k3 <- other[, "n"] >= 3; t2 <- other[, "t2"]
  sheet <- rbind(both("as scored", error, sd, error_ref, sd_ref, p$earlier),
                 both("as scored, 3 or more others", error[k3], sd[k3], error_ref[k3], sd_ref[k3], p$earlier[k3]),
                 both("first estimate left out", error[k3], sqrt(p$se^2 + 2 * t2 + p$delta_se^2)[k3],
                      (p$estimate - other[, "mean"])[k3], sqrt(p$se^2 + t2 + other[, "var"])[k3], other[k3, "n"]))
  save_csv(sheet, "sheet.csv")
  section("The bundled sheet with tau = \"prequential\"")
  cat(nrow(tpb), "rows;", all_rows, "scored against a reference;", nrow(p), "of them with 3 or more earlier estimates; tau estimated as 0 in", sum(p$tau == 0), "of these\n")
  show(sheet, 4)
}
