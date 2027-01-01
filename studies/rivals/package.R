# What the package does today with a rival forecast, and when the reference
# matters for two commitments. Runs the package of this repository.
# From the top folder of the repository:
#   Rscript --vanilla studies/rivals/package.R [output folder]
# Writes package.csv. tests/testthat/test-rival-forecast.R checks that the two
# routes, qtp_compare() and qtp_versions(), give the same numbers.
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
suppressMessages(pkgload::load_all(".", quiet = TRUE))
options(width = 150)
quiet <- suppressWarnings
numbers <- NULL
note <- function(what, value) {
  numbers <<- rbind(numbers, data.frame(what = what, value = round(value, 5)))
  cat(sprintf("%-95s %9.5f\n", what, value))
}
crps_gain <- function(x) {
  x <- summary(x)
  unlist(x[x$measure == "crps_gain", c("mean", "se")])
}
# Forecast mean and SD of a weighted regression on X, fitted to the earlier years of the relation
regression <- function(d, X, tau, all_years = FALSE) {
  out <- data.frame(mean = rep(NA_real_, nrow(d)), sd = NA_real_)
  for (i in seq_len(nrow(d))) {
    e <- d$relation == d$relation[i] & (all_years | d$year < d$year[i])
    if (sum(e) <= ncol(X) || qr(X[e, , drop = FALSE])$rank < ncol(X)) next
    w <- 1 / (d$se[e]^2 + tau[i]^2)
    C <- solve(crossprod(X[e, ] * w, X[e, ]))
    out$mean[i] <- X[i, ] %*% C %*% crossprod(X[e, ] * w, d$estimate[e])
    out$sd[i] <- sqrt(X[i, ] %*% C %*% X[i, ])
  }
  out
}

cat("== 1. The example of ?qtp_compare, and the same with the seeds 1 to 200\n")
example <- function(seed) {
  set.seed(seed)
  d <- data.frame(source_id = paste0("s", 1:40), relation = "r1", year = 1981:2020,
                  months = c(sample(1:6, 20, TRUE), sample(4:12, 20, TRUE)), se = runif(40, .06, .12))
  d$estimate <- rnorm(40, .45 - .02 * d$months, sqrt(.05^2 + d$se^2))
  d <- transform(d, delta = .30, delta_se = 0, anchor_type = "theory_derived", anchor_year = 2000)
  r <- quiet(qtp(d, commitment = "provided"))$rows
  f <- regression(d, cbind(1, d$months), r$tau)
  k <- r$included & r$year > 2000
  g <- crps_gain(qtp_compare(r$estimate[k], r$se[k], f$mean[k], r$delta[k], f$sd[k], r$commitment_sd[k], tau = r$tau[k],
                             cluster = r$source_id[k]))
  c(skill = mean(r$skill_crps[k]), gain = g[["mean"]], se = g[["se"]])
}
x <- example(2)
note("help example: CRPS skill against the running meta-analysis", x[["skill"]])
note("help example: CRPS gain over the regression", x[["gain"]])
note("help example: SE of this gain", x[["se"]])
s <- t(sapply(1:200, example))
note("seeds 1 to 200: mean skill against the running meta-analysis", mean(s[, "skill"]))
note("seeds 1 to 200: mean gain over the regression", mean(s[, "gain"]))

cat("\n== 2. Two mistakes with a rival\n")
set.seed(7)
one <- function(rel, mu, delta) {
  new <- runif(40) < rep(c(.2, .7), each = 20)
  se <- runif(40, .06, .14)
  data.frame(source_id = paste0(rel, 1:40), relation = rel, year = rep(2001:2020, each = 2), kind = ifelse(new, "new", "old"),
             estimate = rnorm(40, mu + .15 * new, sqrt(.08^2 + se^2)), se = se, delta = delta, delta_se = 0,
             anchor_type = "theory_derived", anchor_year = 2010)
}
d <- rbind(one("r1", .20, .30), one("r2", .10, .20))
r <- quiet(qtp(d, commitment = "provided"))$rows
X <- model.matrix(~ kind, d)
rival <- regression(d, X, r$tau)
late <- regression(d, X, r$tau, all_years = TRUE)
k <- r$included & !is.na(r$crps) & !is.na(rival$mean) & r$year > 2010
gain <- function(f) crps_gain(qtp_compare(r$estimate[k], r$se[k], f$mean[k], r$delta[k], f$sd[k], r$commitment_sd[k],
                                          tau = r$tau[k], cluster = r$source_id[k]))[["mean"]]
note("gain over a regression on earlier years", gain(rival))
note("gain over the same regression fitted to all years, later ones too", gain(late))
stacked <- function(anchor) as.data.frame(qtp_versions(quiet(qtp(rbind(
  transform(d, theory_version = "rival", delta = rival$mean, delta_se = rival$sd, anchor_year = anchor),
  transform(d, theory_version = "theory")), commitment = "provided")), versions = c("rival", "theory")), what = "pairs")
note("rows scored by qtp_versions(), rival dated like the commitment", stacked(2010)$n)
note("rows scored by qtp_versions(), rival dated one year before each row", stacked(d$year - 1)$n)

cat("\n== 3. When the reference matters for two theories: each commits to one of two relations\n")
set.seed(9)
d <- rbind(transform(qtp_simulate(2001:2030, delta = .30, tau = .08), relation = "r1", source_id = paste0("a", 1:30)),
           transform(qtp_simulate(2001:2030, delta = .20, tau = .08), relation = "r2", source_id = paste0("b", 1:30)))
fit <- quiet(qtp(rbind(transform(d, theory_version = "A", delta = ifelse(relation == "r1", .30, NA)),
                       transform(d, theory_version = "B", delta = ifelse(relation == "r2", .22, NA))), "provided"))
note("difference of the two, B minus A", as.data.frame(qtp_versions(fit), what = "pairs")$difference)
worse <- function(rel) {                 # the same with a reference that is worse by .01 in one relation
  fit$rows$skill_crps <- fit$rows$skill_crps + .01 * (fit$rows$relation == rel)
  as.data.frame(qtp_versions(fit), what = "pairs")$difference
}
note("the same with a reference that is worse by .01 in A's relation", worse("r1"))
note("the same with a reference that is worse by .01 in B's relation", worse("r2"))

write.csv(numbers, file.path(OUT, "package.csv"), row.names = FALSE)
