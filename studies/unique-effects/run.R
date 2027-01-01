# The numbers behind the guide on unique (partial) effects, vignettes/unique-effects.Rmd.
# Calculated, except sampling-simulated.csv and the column `simulated` of
# se-corrected.csv, which are simulated, and joint.csv, which draws random cases.
# Base R, own code, without the package.
# From the top folder of the repository, about a minute:
#   Rscript --vanilla studies/unique-effects/run.R [output folder]
# Writes one csv per part. README.md explains each of them.
#
# X is the predictor, Y the outcome, M the covariate. XY, XM and MY are their
# plain correlations. q is the number of covariates, n the number of people.
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/unique-effects"
options(width = 150)
save_csv <- function(x, file, digits = 4) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, digits)
  con <- file(file.path(OUT, file), "wb")          # the same line ends on every system
  on.exit(close(con))
  write.csv(x, con, row.names = FALSE)
  cat("\n== ", file, "\n", sep = "")
  print(x, row.names = FALSE)
}

# ---- Helpers
cor3 <- function(XY, XM, MY) matrix(c(1, XY, XM, XY, 1, MY, XM, MY, 1), 3)
# Partial correlation of the first two variables, given all others
partial <- function(R) {
  P <- solve(R)
  -P[1, 2] / sqrt(P[1, 1] * P[2, 2])
}
# Correlations of measured scores from those of true scores. `shared` holds the
# correlations of the errors: of X with Y, of X with M, of M with Y
measured <- function(R, reliability, shared = c(0, 0, 0)) {
  E <- cor3(shared[1], shared[2], shared[3]) * sqrt(outer(1 - reliability, 1 - reliability))
  R <- R * sqrt(outer(reliability, reliability)) + E
  diag(R) <- 1
  R
}
# Fisher z of the partial correlation, as a function of c(XY, XM, MY)
partial_z <- function(r) atanh(partial(cor3(r[1], r[2], r[3])))
slope <- function(f, x) sapply(seq_along(x), function(i) {
  h <- replace(numeric(length(x)), i, 1e-5)
  (f(x + h) - f(x - h)) / 2e-5
})
# n times the large-sample covariance matrix of c(XY, XM, MY) from the same
# people (normal scores): that of the variances and covariances, carried over
cor_cov <- function(r) {
  R <- cor3(r[1], r[2], r[3])
  i <- c(1, 2, 3, 1, 1, 2)
  j <- c(1, 2, 3, 2, 3, 3)
  V <- R[i, i] * R[j, j] + R[i, j] * R[j, i]
  J <- cbind(-r / 2 * rbind(c(1, 1, 0), c(1, 0, 1), c(0, 1, 1)), diag(3))
  J %*% V %*% t(J)
}
# A t test at .05 with k studies and the noncentrality d: how often significant?
power <- function(d, k) {
  q <- qt(.975, k - 1)
  pt(-q, k - 1, d) + pt(q, k - 1, d, lower.tail = FALSE)
}
# Studies until the paired test shows in 80% of cases that the right version
# forecasts better. J is the squared distance of the two versions, in units of
# the variance of one estimate. The mean log-score difference of a study is then
# J / 2 and its SD sqrt(J), so the noncentrality is sqrt(k * J) / 2.
K <- 3:400
J_needed <- vapply(K, function(k) 4 / k * uniroot(function(d) power(d, k) - .8, c(0, 50), tol = 1e-9)$root^2, 0)
studies_needed <- function(J) if (J < min(J_needed)) Inf else K[which(J >= J_needed)[1]]

# ---- 1. A partial r from n people with q covariates is distributed like a plain
# ---- r from m = n - q people (proof in README.md). How good is 1 / sqrt(m - 3)?
# Density of a plain r from m people with the true correlation rho (Hotelling)
r_density <- function(r, rho, m) {
  x <- (rho * r + 1) / 2
  term <- total <- 1
  for (k in 0:400) {
    term <- term * (k + .5)^2 / ((m - .5 + k) * (k + 1)) * x
    total <- total + term
  }
  exp(log(m - 2) + lgamma(m - 1) + (m - 1) / 2 * log(1 - rho^2) + (m - 4) / 2 * log(1 - r^2) -
        log(2 * pi) / 2 - lgamma(m - .5) - (m - 1.5) * log(1 - rho * r)) * total
}
exact <- function(rho, m) {
  se <- 1 / sqrt(m - 3)
  z0 <- atanh(rho)
  over <- function(f, width) integrate(function(z) f(z) * r_density(tanh(z), rho, m) * (1 - tanh(z)^2),
                                       z0 - width * se, z0 + width * se, rel.tol = 1e-9, subdivisions = 500)$value
  mean_z <- over(identity, 9)
  data.frame(n_minus_q = m, true_partial = rho, sd_over_se = sqrt(over(function(z) (z - mean_z)^2, 9)) / se,
             bias_in_se = (mean_z - z0) / se, coverage_95 = over(function(z) 1 + 0 * z, qnorm(.975)))
}
g <- expand.grid(rho = c(0, .1, .3, .5), m = c(20, 50, 100, 200))
save_csv(do.call(rbind, Map(exact, g$rho, g$m)), "sampling-exact.csv")

# The same with raw data, and with data that break the conditions
set.seed(101)
REPS <- 20000L
n <- 40
q <- 3
P <- .30
one <- function(kind) {
  Z <- matrix(if (kind == "yes/no covariates") rbinom(n * q, 1, .3) else rnorm(n * q), n)
  e <- matrix(if (kind == "skewed X and Y") (rchisq(2 * n, 3) - 3) / sqrt(6) else rnorm(2 * n), n)
  e[, 2] <- P * e[, 1] + sqrt(1 - P^2) * e[, 2]
  if (kind == "unequal spread") e <- e * exp(.5 * Z[, 1])
  d <- Z %*% cbind(c(.5, .4, .3), c(.4, .6, -.2)) + e
  if (kind == "curved effect of a covariate") d <- d + .4 * Z[, 1]^2
  e <- qr.resid(qr(cbind(1, Z)), d)
  atanh(sum(e[, 1] * e[, 2]) / sqrt(sum(e[, 1]^2) * sum(e[, 2]^2)))
}
kinds <- c("normal scores", "yes/no covariates", "skewed X and Y", "unequal spread", "curved effect of a covariate")
save_csv(do.call(rbind, lapply(kinds, function(kind) {
  z <- replicate(REPS, one(kind))
  se <- 1 / sqrt(n - q - 3)
  data.frame(data = kind, n, q, true_partial = P, mean_partial = tanh(mean(z)), sd_over_se = sd(z) / se,
             coverage_95 = mean(abs(z - atanh(P)) < qnorm(.975) * se))
})), "sampling-simulated.csv")

# ---- 2. What is left of a unique effect of 0 if the scales are not reliable?
# The theory holds for the true scores: XY = XM * MY. Here XM = MY = true_r.
left <- function(true_r, reliability, shared = c(0, 0, 0))
  partial(measured(cor3(true_r^2, true_r, true_r), reliability, shared))
g <- expand.grid(true_r = c(.3, .5, .7), reliability = c(.9, .8, .7))
g$left_over <- mapply(function(t, rel) left(t, rep(rel, 3)), g$true_r, g$reliability)
g$only_covariate_unreliable <- mapply(function(t, rel) left(t, c(1, 1, rel)), g$true_r, g$reliability)
g$only_covariate_perfect <- mapply(function(t, rel) left(t, c(rel, rel, 1)), g$true_r, g$reliability)
save_csv(g, "leftover.csv")

# How often does a t test of the mean call the commitment of 0 off? 100 people
# per study, true correlations .70, reliabilities .80
g <- expand.grid(studies = c(5, 10, 15, 20, 30, 50), between_study_sd = c(0, .05, .10, .15, .20))
off <- atanh(left(.7, rep(.8, 3)))
g$called_off <- power(off * sqrt(g$studies) / sqrt(1 / (100 - 1 - 3) + g$between_study_sd^2), g$studies)
save_csv(g, "called-off.csv")

# ---- 3. Errors that the scales share. All reliabilities .80 unless the covariate
# ---- is perfect. without_sharing is the number that the guide's function gives
g <- expand.grid(error_correlation = c(.1, .2, .3), true_r = c(.3, .5, .7))
shared <- function(pattern, rel = rep(.8, 3))
  mapply(function(t, e) left(t, rel, e * pattern), g$true_r, g$error_correlation)
save_csv(data.frame(g[2:1], without_sharing = shared(c(0, 0, 0)), X_and_Y_share = shared(c(1, 0, 0)),
                    X_and_M_share = shared(c(0, 1, 0)), all_share = shared(c(1, 1, 1)),
                    X_and_Y_share_M_perfect = shared(c(1, 0, 0), c(.8, .8, 1))), "shared-errors.csv")

# ---- 4. A second covariate C, where XY = .40 and XM = MY = .50
g <- data.frame(XC = c(0, 0, .3, .4, .5, .5), CY = c(0, .4, .3, .4, .1, -.1), MC = c(0, 0, .2, .3, .3, .2))
g$given_M <- partial(cor3(.4, .5, .5))
g$given_M_and_C <- mapply(function(XC, CY, MC)
  partial(rbind(cbind(cor3(.4, .5, .5), c(XC, CY, MC)), c(XC, CY, MC, 1))), g$XC, g$CY, g$MC)
save_csv(g, "second-covariate.csv")

# ---- 5. Standardized betas that belong to one partial correlation, and their SE
# ---- with 100 people (large-sample formula)
beta <- function(r) (r[1] - r[2] * r[3]) / (1 - r[2]^2)
g <- expand.grid(XM = c(.1, .4, .7), MY = c(.2, .5), partial = c(0, .2))
save_csv(do.call(rbind, Map(function(XM, MY, p) {
  r <- c(p * sqrt((1 - XM^2) * (1 - MY^2)) + XM * MY, XM, MY)
  b <- slope(beta, r)
  data.frame(partial = p, XM, MY, XY = r[1], beta = beta(r), se_beta = sqrt(drop(b %*% cor_cov(r) %*% b) / 100),
             se_from_n = 1 / sqrt(100 - 1 - 3))
}, g$XM, g$MY, g$partial)), "beta.csv")

# ---- 6. Where 1 / sqrt(n - q - 3) is wrong: the right SE, divided by it
# Three correlations from the same people (must be 1, part 1), from different
# people, and pooled over studies. The pooled values are means of 20 studies
# whose true correlations vary with SD .10 on the Fisher z scale, independently
# or correlated .5. z_slope: change of the partial z per unit of each Fisher z.
cases <- rbind(c(.09, .3, .3), c(.25, .5, .5), c(.40, .5, .5), c(.42, .6, .45), c(.49, .7, .7), c(.60, .7, .7))
save_csv(do.call(rbind, apply(cases, 1, function(r) {
  z_slope <- slope(partial_z, r) * (1 - r^2)
  V <- cor_cov(r) / outer(1 - r^2, 1 - r^2)
  pooled <- function(n, together) {
    S <- V / n + .10^2 * (diag(1 - together, 3) + together)
    sqrt(drop(z_slope %*% S %*% z_slope) / 20) * sqrt(20 * n - 1 - 3)
  }
  data.frame(XY = r[1], XM = r[2], MY = r[3], partial = tanh(partial_z(r)),
             same_people = sqrt(drop(z_slope %*% V %*% z_slope)), different_people = sqrt(sum(z_slope^2 * diag(V))),
             pooled_n100 = pooled(100, 0), pooled_n100_together = pooled(100, .5),
             pooled_n300 = pooled(300, 0), pooled_n300_together = pooled(300, .5))
})), "se-pooled.csv", 3)

# Correlations that were corrected for unreliability, with known reliabilities.
# The true unique effect is 0. The check draws 20,000 samples of 2,000 people
set.seed(5)
g <- expand.grid(true_r = c(.3, .5, .7), reliability = c(.9, .8, .7))
save_csv(do.call(rbind, Map(function(t, rel) {
  r <- c(t^2, t, t) * rel
  b <- slope(function(r) partial_z(r / rel), r)
  W <- rWishart(20000, 1999, cor3(r[1], r[2], r[3]))
  w <- function(i, j) W[i, j, ] / sqrt(W[i, i, ] * W[j, j, ]) / rel
  z <- atanh((w(1, 2) - w(1, 3) * w(2, 3)) / sqrt((1 - w(1, 3)^2) * (1 - w(2, 3)^2)))
  data.frame(reliability = rel, true_r = t, calculated = sqrt(drop(b %*% cor_cov(r) %*% b)), simulated = sd(z) * sqrt(1996))
}, g$true_r, g$reliability)), "se-corrected.csv", 3)

# ---- 7. Which relation shows a revision with fewer studies: the unique effect, or
# ---- the correlation that moved? XY and MY stay. XM moves so that the unique
# ---- effect goes from .20 to 0. 150 people per study, the new version is right.
g <- expand.grid(XM_new = c(.3, .5, .7), MY = c(.5, .8),
                 spread = c("none", "SD .10 in each relation", "SD .10 in XY, XM and MY"), stringsAsFactors = FALSE)
save_csv(do.call(rbind, Map(function(XM, MY, spread) {
  XY <- XM * MY
  old <- uniroot(function(x) partial(cor3(XY, x, MY)) - .2, c(XM - .4, XM), tol = 1e-10)$root
  r <- c(XY, XM, MY)
  tau <- if (spread == "none") 0 else .10
  tau_unique <- if (spread == "SD .10 in XY, XM and MY") tau * sqrt(sum((slope(partial_z, r) * (1 - r^2))^2)) else tau
  data.frame(MY, XY, XM_old = old, XM_new = XM, spread, sd_of_unique_effect = tau_unique,
             studies_XM = studies_needed((atanh(XM) - atanh(old))^2 / (1 / 147 + tau^2)),
             studies_unique = studies_needed(atanh(.2)^2 / (1 / 146 + tau_unique^2)))
}, g$XM_new, g$MY, g$spread)), "studies-needed.csv", 3)

# ---- 8. Would a joint score of several relations need fewer studies? Random
# ---- revisions in which one of XY, XM and MY moves by .10 to .35. Only those
# ---- that the best joint score can show with 30 studies or fewer.
# The log score of two versions with the same stated uncertainty compares them by
# a weighted sum of the errors. d: distance of the versions, S: true covariance
# matrix of the errors (sampling plus spread between studies). Best are the
# weights from S itself. one_by_one: every relation is scored alone. no_spread: a
# joint score that leaves out the spread between studies.
scores <- function(d, S, sampling) {
  J <- function(w) sum(w * d)^2 / drop(w %*% S %*% w)
  vapply(list(best = solve(S, d), one_by_one = d / diag(S), no_spread = solve(sampling, d)),
         function(w) studies_needed(J(w)), 0)
}
set.seed(17)
joint <- vector("list", 20000)
for (i in seq_along(joint)) {
  old <- c(runif(1, 0, .7), runif(2, .1, .75))
  moved <- sample(3, 1)
  new <- old
  new[moved] <- old[moved] + sample(c(-1, 1), 1) * runif(1, .10, .35)
  n <- sample(c(100, 150, 300), 1)
  tau <- sample(c(0, .1, .2), 1)
  together <- sample(c(0, .5), 1)
  if (any(abs(new) > .85) || det(cor3(old[1], old[2], old[3])) < .15 || det(cor3(new[1], new[2], new[3])) < .15) next
  sampling <- cor_cov(new) / outer(1 - new^2, 1 - new^2) / (n - 3)
  S <- sampling + tau^2 * (diag(1 - together, 3) + together)
  d <- atanh(new) - atanh(old)
  # The same for the unique effect, XM and MY: A turns the three errors into theirs
  A <- rbind(slope(partial_z, new) * (1 - new^2), c(0, 1, 0), c(0, 0, 1))
  du <- c(partial_z(new) - partial_z(old), d[2:3])
  joint[[i]] <- rbind(c(set = 1, tau = tau, scores(du, A %*% S %*% t(A), A %*% sampling %*% t(A))),
                      c(set = 2, tau = tau, scores(d, S, sampling)))
}
joint <- as.data.frame(do.call(rbind, joint))
joint$relations <- c("unique effect, XM, MY", "XY, XM, MY")[joint$set]
joint <- joint[joint$best <= 30, ]
extra <- function(x, score) {
  more <- x[[score]] - x$best
  data.frame(relations = x$relations[1], score, revisions = nrow(x), median = median(more),
             q90 = quantile(more, .9, names = FALSE), q99 = quantile(more, .99, names = FALSE),
             largest = max(more), share_over_3 = mean(more > 3),
             share_worse_than_one_by_one = mean(x[[score]] > x$one_by_one))
}
save_csv(do.call(rbind, lapply(split(joint, joint$set), function(x)
  rbind(extra(x, "one_by_one"), extra(x[x$tau > 0, ], "no_spread")))), "joint.csv", 3)

# ---- 9. The made-up studies of the guide. Workload (X) acts on turnover intention
# ---- (Y) through exhaustion (M) only. True XM and MY about .70, reliabilities .80
set.seed(2024)
people <- sample(sort(sample(seq(80, 320, 5), 20)))
save_csv(do.call(rbind, lapply(1:20, function(i) {
  XM <- tanh(rnorm(1, atanh(.70), .05))
  MY <- tanh(rnorm(1, atanh(.70), .05))
  # X, M, Y, as in the run that made the numbers of the guide
  R <- cov2cor(rWishart(1, people[i] - 1, measured(cor3(XM, XM * MY, MY), rep(.8, 3)))[, , 1])
  data.frame(source_id = sprintf("study%02d", i), year = 2006 + (i - 1) %/% 2, n = people[i],
             xy = R[1, 3], xm = R[1, 2], my = R[2, 3])
})), "made-up-studies.csv", 2)

# ---- 10. The bundled integrated-threat data
samples <- read.csv("inst/extdata/itt-samples.csv")
reviews <- read.csv("inst/extdata/itt-reviews.csv")
relations <- sort(unique(samples$relation))
has <- table(samples$sample_id, samples$relation) > 0
pooled <- tanh(reviews$estimate[match(paste("Riek2006", relations), paste(reviews$review_id, reviews$relation))])
save_csv(data.frame(relation = relations, samples = colSums(has), samples_in_all = nrow(has),
                    samples_with_both = sum(rowSums(has) == 2), riek_2006_pooled_r = pooled), "threats.csv")
