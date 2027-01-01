# A rival forecast made by the user (?qtp_compare, "A rival of your own"; studies/rivals).
# Two relations whose estimates rise with `months`; the later samples have larger values of it.
rival_data <- function() {
  set.seed(11)
  d <- expand.grid(k = 1:30, relation = c("r1", "r2"), stringsAsFactors = FALSE)
  d$year <- 1990 + d$k
  d$months <- round(stats::runif(60, 1, 8) + 6 * (d$k > 15))
  d$se <- stats::runif(60, .06, .12)
  d$estimate <- stats::rnorm(60, .15 + .015 * d$months, sqrt(.05^2 + d$se^2))
  d$source_id <- paste0(d$relation, "_", d$k)
  transform(d, delta = .30, delta_se = .02, anchor_type = "theory_derived", anchor_year = 2000)
}

# A regression with known weights, fitted again for every row to the earlier years of its relation
rolling_regression <- function(d, tau, formula = estimate ~ months, rows = which(d$k > 10)) {
  out <- data.frame(mean = rep(NA_real_, nrow(d)), sd = NA_real_)
  for (i in rows) {
    e <- d[d$relation == d$relation[i] & d$year < d$year[i], ]
    m <- stats::lm(formula, data = transform(e, w = 1 / (se^2 + tau[i]^2)), weights = w)
    p <- stats::predict(m, d[i, ], se.fit = TRUE)
    out$mean[i] <- p$fit
    out$sd[i] <- p$se.fit / p$residual.scale
  }
  out
}

scored_rows <- function(fit, rival) {
  r <- cbind(fit$rows, rival_mean = rival$mean, rival_sd = rival$sd)
  r[r$included & !is.na(r$crps) & !is.na(r$rival_mean) & r$year > 2000, ]
}

test_that("the running meta-analysis entered as a rival gives back the skill of the fit", {
  fit <- suppressWarnings(qtp(rival_data(), "provided"))
  r <- fit$rows[fit$rows$included & !is.na(fit$rows$skill_crps), ]
  x <- qtp_compare(r$estimate, r$se, predecessor = r$ref_delta, predecessor_se = r$ref_delta_se,
                   revised = r$delta, revised_se = r$commitment_sd, tau = r$tau, cluster = r$source_id)
  expect_equal(x$crps_gain, r$skill_crps)
  expect_equal(x$log_score_gain, r$skill_log)
  s <- summary(x)
  a <- qtp_aggregate(fit)
  expect_equal(s$mean[s$measure == "crps_gain"], a$skill_crps)
  expect_equal(s$se[s$measure == "crps_gain"], a$skill_crps_se)
})

test_that("a rival gives the same result with qtp_compare() and as a second theory version", {
  d <- rival_data()
  fit <- suppressWarnings(qtp(d, "provided"))
  rival <- rolling_regression(d, fit$rows$tau)
  r <- scored_rows(fit, rival)
  expect_equal(nrow(r), 40L)
  s <- summary(qtp_compare(r$estimate, r$se, r$rival_mean, r$delta, r$rival_sd, r$commitment_sd,
                           tau = r$tau, cluster = r$source_id))
  both <- rbind(transform(d, theory_version = "rival", delta = rival$mean, delta_se = rival$sd),
                transform(d, theory_version = "theory"))
  both <- suppressWarnings(qtp(both, "provided"))
  for (score in c("skill_crps", "skill_log")) {
    p <- qtp_versions(both, score = score, versions = c("rival", "theory"))$pairs
    k <- s$measure == if (score == "skill_crps") "crps_gain" else "log_score_gain"
    expect_equal(p$n, s$n[k])
    expect_equal(p$difference, s$mean[k])
    expect_equal(p$se, s$se[k])
    expect_equal(p$p_value, 2 * stats::pt(-abs(s$mean[k] / s$se[k]), s$clusters[k] - 1))
  }
})

test_that("a rival of a commitment from the data is entered with anchor_type theory_derived", {
  d <- rival_data()
  founder <- d[d$k == 10, ]
  i <- match(d$relation, founder$relation)
  d <- transform(d, delta = founder$estimate[i], delta_se = founder$se[i], anchor_type = "historical",
                 anchor_id = founder$source_id[i])
  fit <- suppressWarnings(qtp(d, "provided"))
  rival <- rolling_regression(d, fit$rows$tau)
  r <- scored_rows(fit, rival)
  s <- summary(qtp_compare(r$estimate, r$se, r$rival_mean, r$delta, r$rival_sd, r$commitment_sd,
                           tau = r$tau, cluster = r$source_id))
  pair <- function(type) {
    both <- rbind(transform(d, theory_version = "rival", delta = rival$mean, delta_se = rival$sd, anchor_type = type),
                  transform(d, theory_version = "theory"))
    qtp_versions(suppressWarnings(qtp(both, "provided")), versions = c("rival", "theory"))$pairs
  }
  p <- pair("theory_derived")
  k <- s$measure == "crps_gain"
  expect_equal(c(p$n, p$difference, p$se), c(s$n[k], s$mean[k], s$se[k]))
  # with the type of the commitment, qtp() adds a share of tau^2 to the rival's SD
  expect_gt(abs(pair("historical")$difference - s$mean[k]), 1e-4)
})

test_that("a rival with a spread of its own is entered with tau = 0", {
  d <- rival_data()
  fit <- suppressWarnings(qtp(d, "provided"))
  r <- scored_rows(fit, rolling_regression(d, fit$rows$tau))
  own <- .03
  x <- qtp_compare(r$estimate, r$se, predecessor = r$rival_mean, revised = r$delta,
                   predecessor_se = sqrt(r$rival_sd^2 + own^2),
                   revised_se = sqrt(r$commitment_sd^2 + r$tau^2), tau = 0, cluster = r$source_id)
  by_hand <- qtp_accuracy(r$estimate, r$se, r$rival_mean, r$rival_sd, tau = own)
  expect_equal(x$crps_gain, by_hand$crps - r$crps)
  expect_equal(x$log_score_gain, r$log_score - by_hand$log_score)
})

test_that("a split relation has the reference of a regression with one mean per level", {
  d <- rival_data()
  d$kind <- ifelse(d$months > 6, "late", "early")
  s <- suppressWarnings(qtp(transform(d, relation = paste(relation, kind)), "provided", tau = .05))$rows
  # only where both kinds have earlier estimates can one regression be fitted to both
  earlier <- function(i, kind) sum(d$relation == d$relation[i] & d$year < d$year[i] & d$kind == kind)
  k <- which(vapply(seq_len(nrow(d)), function(i) min(earlier(i, "early"), earlier(i, "late")), 0) > 0 & d$k > 3)
  m <- rolling_regression(d, rep(.05, nrow(d)), estimate ~ kind, rows = k)
  expect_gt(length(k), 30)
  expect_equal(s$ref_delta[k], m$mean[k])
  expect_equal(s$ref_delta_se[k], m$sd[k])
})

test_that("on the same rows the difference between two commitments does not depend on the reference", {
  d <- rival_data()
  a <- suppressWarnings(qtp(d, "provided", tau = .05))$rows
  b <- suppressWarnings(qtp(transform(d, delta = .35), "provided", tau = .05))$rows
  k <- !is.na(a$ref_crps)
  expect_equal((a$skill_crps - b$skill_crps)[k], (b$crps - a$crps)[k])
})
