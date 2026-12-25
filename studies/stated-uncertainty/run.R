# What happens when the stated uncertainty or the date of a commitment is wrong?
# A calculation. No protocol was fixed beforehand. README.md explains the results.
# Run from the root of a checkout:
#   Rscript --vanilla studies/stated-uncertainty/run.R 102345678 100
# First argument: the parts, one digit each (1-4 calculations, 0 a check of part 1 with qtp_check(), 5-7 checks with the
# package and its default tau, 8 more programs in plain R, 9 stored cells).
# Second argument: programs in the parts 5 to 7. Their results are kept in the package-*.csv files, and programs that
# are already there are not run again. Third argument: minutes after which no new program starts (default: no limit).
# Part 9 needs a fourth argument: the file cells.csv of studies/sim3-defaults/REV-056.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
args <- commandArgs(TRUE)
parts <- if (length(args)) strsplit(args[1], "")[[1]] else strsplit("102345678", "")[[1]]
programs <- if (length(args) > 1) as.integer(args[2]) else 100L
minutes <- if (length(args) > 2) as.numeric(args[3]) else Inf
draws <- 10000L
home <- "studies/stated-uncertainty"
options(width = 170)

title <- function(...) cat("\n== ", ..., "\n", sep = "")
show <- function(d, digits = 3) print(format(d, digits = digits, scientific = FALSE), row.names = FALSE)
save_csv <- function(d, file) utils::write.csv(d, file.path(home, file), row.names = FALSE)

# ---------------------------------------------------------------- formulas
# Later study: y ~ N(theta, V), V = s^2 + tau^2. Commitment: value theta + b, stated SD u, so P = V + u^2.
fold <- function(b, w) sqrt(2 * w / pi) * exp(-b^2 / (2 * w)) + b * (1 - 2 * pnorm(-b / sqrt(w)))  # E|N(b, w)|
e_crps <- function(b, P, V) fold(b, V + P) - sqrt(P / pi)
e_log <- function(b, P, V) -.5 * log(2 * pi * P) - (V + b^2) / (2 * P)
e_z2 <- function(b, P, V) (V + b^2) / P
e_cover <- function(b, P, V, level) {
  q <- qnorm(.5 + level / 2) * sqrt(P)
  pnorm((q - b) / sqrt(V)) - pnorm((-q - b) / sqrt(V))
}
# The running meta-analysis: k studies before the commitment, then n later ones, equal V, known tau.
ref_P <- function(k, n, V) V * (1 + 1 / (k + seq_len(n) - 1))
ref_crps <- function(k, n, V) mean(sqrt(ref_P(k, n, V) / pi))
ref_log <- function(k, n, V) mean(-.5 * log(2 * pi * ref_P(k, n, V)) - .5)

# Every formula against qtp_accuracy(), integrated over y without random numbers.
check_formulas <- function() {
  worst <- 0
  for (V in c(.0089, .02)) for (b in c(0, .08, .25)) for (u in c(0, .05, .2)) {
    step <- sqrt(V) / 400
    y <- seq(-12 * sqrt(V), 12 * sqrt(V), by = step)
    w <- dnorm(y, 0, sqrt(V)) * step
    a <- qtp_accuracy(y, rep(sqrt(V), length(y)), rep(b, length(y)), u, tau = 0)
    P <- V + u^2
    off <- c(sum(w * a$crps) - e_crps(b, P, V), sum(w * a$log_score) - e_log(b, P, V), sum(w * a$z^2) - e_z2(b, P, V))
    worst <- max(worst, abs(off))
    stopifnot(abs(sum(w * a$covered_95) - e_cover(b, P, V, .95)) < .002)
  }
  cat("largest difference between the formulas and qtp_accuracy():", signif(worst, 2), "\n")
  stopifnot(worst < 1e-8)
}

# ---------------------------------------------------------------- draws with a known tau
# N programs of one relation. b: errors of the commitment (one per program). seen: the number of studies, counted
# from the first one, whose mean is the commitment (0: the commitment is theta + b). Gives N x n scores.
draw_scores <- function(N, k, n, V, u, b = numeric(N), seen = 0) {
  y <- matrix(rnorm(N * (k + n), 0, sqrt(V)), N)
  total <- y
  for (j in seq_len(k + n)[-1]) total[, j] <- total[, j - 1] + y[, j]
  delta <- if (seen > 0) total[, seen] / seen else b
  before <- k + seq_len(n) - 1
  ref <- total[, before, drop = FALSE] / rep(before, each = N)
  later <- y[, k + seq_len(n), drop = FALSE]
  ref_sd <- rep(sqrt(V * (1 + 1 / before)), each = N)
  sd <- sqrt(V + u^2)
  list(crps = normal_crps(later, ref, ref_sd) - normal_crps(later, delta, sd),
       log = dnorm(later, delta, sd, log = TRUE) - dnorm(later, ref, ref_sd, log = TRUE))
}

# Mean per program and its 95% interval as summary(fit) gives it, one study per source.
interval <- function(x) {
  n <- ncol(x)
  m <- rowMeans(x)
  se <- sqrt(rowSums((x - m)^2) / (n * (n - 1)))
  half <- qt(.975, n - 1) * se
  c(better = mean(m - half > 0), worse = mean(m + half < 0))
}

# ================================================================ 1. A stated SD that is too wide or too narrow
V <- .10^2 + .10^2   # SE .10, tau .10: the example of the README
k <- 5
n <- 20

price_table <- function() {
  g <- expand.grid(ratio = c(0, .5, .75, 1, 1.5, 2, 3, 4, 10), true_sd = c(.05, .10, .20))
  total <- V + g$true_sd^2                       # variance of y - delta over the errors the theorist expects
  P <- V + (g$ratio * g$true_sd)^2
  crps <- e_crps(0, P, total)
  log <- e_log(0, P, total)
  data.frame(true_sd = g$true_sd, ratio = g$ratio, stated_sd = g$ratio * g$true_sd,
             price_crps = crps - e_crps(0, total, total), price_log = e_log(0, total, total) - log,
             skill_crps = ref_crps(k, n, V) - crps, skill_log = log - ref_log(k, n, V),
             cover95 = e_cover(0, P, total, .95), cover50 = e_cover(0, P, total, .50), z2 = total / P,
             excess_crps = sqrt(P / pi) - crps, excess_log = .5 - total / (2 * P))
}

error_table <- function() {
  g <- expand.grid(error = c(0, .05, .10, .15, .20, .30), stated_sd = c(0, .05, .10, .20, .40))
  P <- V + g$stated_sd^2
  data.frame(error = g$error, stated_sd = g$stated_sd,
             skill_crps = ref_crps(k, n, V) - e_crps(g$error, P, V),
             skill_log = e_log(g$error, P, V) - ref_log(k, n, V),
             cover95 = e_cover(g$error, P, V, .95), cover50 = e_cover(g$error, P, V, .50),
             mean_z = -g$error / sqrt(P), z2 = e_z2(g$error, P, V))
}

# The error above which stating u2 scores better than stating u1 < u2. Log score: closed form. CRPS: solved.
break_even <- function(u1, u2, V) {
  P1 <- V + u1^2
  P2 <- V + u2^2
  log_score <- sqrt(P1 * P2 * log(P2 / P1) / (P2 - P1) - V)
  gap <- function(b) e_crps(b, P1, V) - e_crps(b, P2, V)
  c(log = log_score, crps = uniroot(gap, c(0, 5 * u2 + 1), tol = 1e-10)$root)
}

# The stated SD with the best expected score for a given error. Log score: exactly the error.
best_sd <- function(b, V) {
  f <- function(P) (V + P) * log(2 * P / (V + P)) - b^2
  sqrt(uniroot(f, c(V, V + 100 * b^2 + 1), tol = 1e-13)$root - V)
}

# The check coverage_wide of qtp_check() tests every relation by itself. One relation of n later studies: p[x + 1] is
# the chance under the STATED SD of at least x studies inside the 50% interval, truth[x + 1] the chance of x studies
# there when the errors have the SD true_sd. Exact for a known tau.
count_inside <- function(n, true_sd, ratio) {
  stated_sd <- ratio * true_sd
  P <- V + stated_sd^2
  null <- chk_count_dist(qnorm(.75), rep(stated_sd / sqrt(P), n), rep(1, n))
  node <- seq(-7, 7, length.out = 281)
  w <- dnorm(node) / sum(dnorm(node))
  inside <- e_cover(node * true_sd, P, V, .50)
  list(null = null, p = rev(cumsum(rev(null))), truth = vapply(0:n, function(x) sum(w * dbinom(x, n, inside)), 0))
}

# The rule of the package for the p-values of R relations. A p below .025 is a finding. Holm's method multiplies the
# smallest p by R, so there is a warning when that product is below .025. Any other finding is a note.
package_rule <- function(p) c(finding = min(p) < .025, warning = length(p) * min(p) < .025)

# Chance of at least one finding and of at least one warning. For comparison a test that qtpR does NOT have: it adds
# the counts of all relations and tests the sum once.
wide_check <- function(R, n, true_sd, ratio) {
  one <- count_inside(n, true_sd, ratio)
  any_of_R <- function(cut) 1 - (1 - sum(one$truth[one$p < cut]))^R
  sum_of_R <- function(x) Reduce(function(a, b) convolve(a, rev(b), type = "open"), rep(list(x), R))
  p_sum <- rev(cumsum(rev(sum_of_R(one$null))))
  data.frame(relations = R, true_sd = true_sd, ratio = ratio, smallest_p = signif(min(one$p), 2),
             finding = any_of_R(.025), warning = any_of_R(.025 / R),
             sum_test_not_in_qtpR = sum(sum_of_R(one$truth)[p_sum < .025]),
             mean_z2 = wide_by_z2(R, n, true_sd, ratio))
}

# coverage_wide with more studies per relation. With unlimited studies the count shows the error b of the commitment
# itself, and p is the chance under the stated SD of an error no larger than |b|. So p < cut means |b| < z * stated SD
# with z the (.5 + cut / 2) point of the normal distribution.
more_studies <- function(n, true_sd, ratio) {
  if (is.finite(n)) {
    one <- count_inside(n, true_sd, ratio)
    chance <- function(cut) sum(one$truth[one$p < cut])
  } else {
    one <- list(p = 0)
    chance <- function(cut) 2 * pnorm(ratio * qnorm(.5 + cut / 2)) - 1
  }
  any_of_R <- function(cut, R) 1 - (1 - chance(cut))^R
  data.frame(n = n, true_sd = true_sd, ratio = ratio, smallest_p = format(signif(min(one$p), 2), scientific = TRUE),
             finding_R1 = chance(.025), finding_R6 = any_of_R(.025, 6), finding_R12 = any_of_R(.025, 12),
             warning_R6 = any_of_R(.025 / 6, 6), warning_R12 = any_of_R(.025 / 12, 12))
}

# Mean z^2 of R relations of n studies is [V chisq(R (n - 1)) + (V + n e^2) chisq(R)] / (R n P), with e the SD of the
# errors of the commitments: the stated SD if it is right, true_sd in truth. Gives P(mean z^2 <= q).
p_mean_z2 <- function(q, R, n, e, P) {
  node <- seq(-7.5, 7.5, length.out = 601)
  shared <- (V + n * e^2) * qchisq(pnorm(node), R)
  sum(dnorm(node) * pchisq((q * R * n * P - shared) / V, R * (n - 1))) / sum(dnorm(node))
}
# Chance that mean z^2 lies below the 2.5% point of its distribution under the stated SD.
wide_by_z2 <- function(R, n, true_sd, ratio) {
  P <- V + (ratio * true_sd)^2
  limit <- uniroot(function(q) p_mean_z2(q, R, n, ratio * true_sd, P) - .025, c(1e-4, 1), tol = 1e-10)$root
  p_mean_z2(limit, R, n, true_sd, P)
}
# The spread of mean z^2 of one relation if the stated SD is right, and the relations needed for a chance of .5 and .8.
relations_needed <- function(n, true_sd, ratio) {
  P <- V + (ratio * true_sd)^2
  chance <- function(R) wide_by_z2(R, n, true_sd, ratio)
  needed <- function(goal) {                       # the chance grows with R, so the interval is halved
    low <- 0
    high <- 512
    while (high - low > 1) {
      middle <- (low + high) / 2
      if (chance(middle) < goal) low <- middle else high <- middle
    }
    high
  }
  sd_one <- sqrt(2 * ((n - 1) * V^2 + (V + n * (ratio * true_sd)^2)^2)) / (n * P)
  data.frame(true_sd = true_sd, ratio = ratio, expected = (V + true_sd^2) / P, sd_if_right = sd_one,
             R_2 = chance(2), R_5 = chance(5), R_12 = chance(12), R_20 = chance(20),
             needed_.5 = needed(.5), needed_.8 = needed(.8))
}

# The rule above against qtp_check() itself: N programs with a supplied tau. hit: all estimates of the first relation
# lie on its commitment, so that a warning occurs where one is possible.
rule_in_package <- function(N, R, n, true_sd, ratio, hit = FALSE) {
  one <- count_inside(n, true_sd, ratio)
  found <- replicate(N, {
    d <- expand.grid(t = seq_len(n), relation = paste0("r", seq_len(R)), stringsAsFactors = FALSE)
    d$year <- 2000 + d$t
    d$source_id <- paste0("s", seq_len(nrow(d)))
    d$se <- .10
    d$estimate <- rnorm(nrow(d), .3, sqrt(V))
    d$delta <- .3 + rnorm(R, 0, true_sd)[match(d$relation, unique(d$relation))]
    if (hit) d$estimate[d$relation == "r1"] <- d$delta[d$relation == "r1"]
    d <- transform(d, delta_se = ratio * true_sd, anchor_type = "theory_derived", anchor_id = "external",
                   anchor_year = 2000)
    fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .10, reference = "none"))
    flags <- qtp_check(fit, checks = "calibration", B = 0)$flags
    severity <- flags$severity[flags$check == "coverage_wide"]
    inside <- tapply(abs(d$estimate - d$delta) <= qnorm(.75) * sqrt(V + (ratio * true_sd)^2), d$relation, sum)
    rule <- package_rule(one$p[inside + 1])
    stopifnot(rule == c(any(severity > "ok"), any(severity == "warning")))
    rule
  })
  data.frame(relations = R, true_sd = true_sd, ratio = ratio, first_relation_on_target = hit, programs = N,
             t(rowSums(found)))
}

# The informed log Bayes factor of qtp_hq(), the "Bayes factor sum" of summary(fit): N(delta, s^2 + u^2) against
# N(0, s^2). It uses the stated SD u, but no tau. Mean per study for a true effect theta and errors with E(b^2) = b2.
e_log_bf <- function(u, b2, theta, s = .10) {
  W <- s^2 + u^2
  -.5 * log(W / s^2) - (V + b2) / (2 * W) + (theta^2 + V) / (2 * s^2)
}
bayes_table <- function(theta = .30, s = .10) {
  y <- theta + sqrt(V) * seq(-9, 9, length.out = 1801)
  w <- dnorm(y, theta, sqrt(V)) / sum(dnorm(y, theta, sqrt(V)))
  for (b in c(0, .08, -.2)) for (u in c(0, .05, .3))
    stopifnot(abs(sum(w * qtp_hq(y, s, theta + b, u)$log_bf) - e_log_bf(u, b^2, theta, s)) < 1e-8)
  node <- seq(-5, 5, length.out = 61)
  g <- expand.grid(ratio = c(0, 1, 2, 3, 4, 10), true_sd = c(.05, .10))
  flagged <- function(ratio, true_sd) {              # expected share of studies with bf_misleading = TRUE
    share <- vapply(node, function(e) sum(w * qtp_hq(y, s, theta + e * true_sd, ratio * true_sd)$bf_misleading), 0)
    sum(share * dnorm(node)) / sum(dnorm(node))
  }
  best <- sqrt(V - s^2 + g$true_sd^2)                # sqrt(tau^2 + u0^2)
  data.frame(true_sd = g$true_sd, ratio = g$ratio, stated_sd = g$ratio * g$true_sd,
             log_bf = e_log_bf(g$ratio * g$true_sd, g$true_sd^2, theta, s), best_sd = best,
             log_bf_at_best = e_log_bf(best, g$true_sd^2, theta, s),
             bf_misleading = mapply(flagged, g$ratio, g$true_sd))
}

# Chance that summary(fit) calls the commitments better or worse than the running meta-analysis.
# R relations, one commitment each, errors as the theorist expects them.
verdict_chance <- function(R, true_sd, ratio) {
  parts <- lapply(seq_len(R), function(r)
    draw_scores(draws, k, n, V, ratio * true_sd, rnorm(draws, 0, true_sd))$crps)
  x <- do.call(cbind, parts)
  data.frame(relations = R, true_sd = true_sd, ratio = ratio, skill = mean(x), t(interval(x)))
}

# The stable-effect test of a checkpoint against the reference, for a theory value and a known tau.
# Null: the error of the value is drawn from its STATED SD. Truth: from true_sd, or a fixed error.
stable_skill <- function(n, true_sd, ratio, fixed = NULL) {
  u <- ratio * true_sd
  stat <- function(b) rowMeans(draw_scores(draws, k, n, V, u, b)$crps)
  null <- sort(stat(rnorm(draws, 0, u)))
  observed <- stat(if (is.null(fixed)) rnorm(draws, 0, true_sd) else rep(fixed, draws))
  below <- findInterval(observed, null) / draws
  data.frame(n = n, true_sd = true_sd, ratio = ratio, error = if (is.null(fixed)) "random" else format(fixed),
             excess = mean(observed) - mean(null), beyond = mean(below > .975), short = mean(below < .025))
}

part_one <- function() {
  title("1a. Price of a wrong stated SD, averaged over the expected errors (SE .10, tau .10, k = 5, n = 20)")
  price <- price_table()
  show(price)
  save_csv(price, "stated-sd.csv")
  own <- sqrt((V + c(.05, .10)^2) / pi)
  double <- price$price_crps[price$ratio == 2 & price$true_sd < .20]
  truth <- ref_crps(k, n, V) - sqrt(V / pi)
  cat("true SD .05 and .10: expected CRPS of the honest commitment", round(own, 4), "\n")
  cat("price of a doubled SD as a share of that CRPS", round(double / own, 4), "\n")
  cat("price of a doubled SD divided by the skill of the exact truth,", round(truth, 5), ":", round(double / truth, 2))
  cat("\n")
  title("1b. The same for a given true error")
  error <- error_table()
  show(error)
  save_csv(error, "stated-sd-by-error.csv")
  title("1c. Error above which the wider SD scores better, and how often a theorist with an honest SD misses by more")
  pairs <- rbind(c(.05, .10), c(.05, .20), c(.10, .20), c(.10, .40))
  even <- t(apply(pairs, 1, function(p) break_even(p[1], p[2], V)))
  show(data.frame(honest_sd = pairs[, 1], wide_sd = pairs[, 2], even, chance_log = 2 * pnorm(-even[, 1] / pairs[, 1]),
                  chance_crps = 2 * pnorm(-even[, 2] / pairs[, 1])))
  best <- vapply(c(.05, .10, .20, .40), best_sd, 0, V = V)
  cat("best stated SD by the CRPS for errors .05, .10, .20, .40:", round(best, 3), "\n")
  title("1d. Chance that a too wide SD is found, n = 20 per relation (exact, known tau): at least one finding and ",
        "at least\n   one warning of coverage_wide in qtp_check(); a test of the summed count, not in qtpR; mean z^2 ",
        "below its 2.5% point")
  g <- expand.grid(R = c(1, 6, 12), ratio = c(1, 2, 3, 4, 10), true_sd = c(.05, .10))
  wide <- do.call(rbind, Map(wide_check, g$R, 20, g$true_sd, g$ratio))
  wide$smallest_p <- format(wide$smallest_p, scientific = TRUE)
  save_csv(wide, "too-wide-found.csv")
  show(wide)
  title("1d2. coverage_wide with 20, 100 and unlimited studies per relation; R1, R6, R12: with 1, 6 and 12 relations")
  g <- expand.grid(ratio = c(1, 2, 4, 10), true_sd = c(.05, .10), n = c(20, 100, Inf))
  show(do.call(rbind, Map(more_studies, g$n, g$true_sd, g$ratio)))
  title("1e. Mean z^2: chance that it lies below the 2.5% point of its distribution under the stated SD, with R ",
        "relations of 20\n   studies, and the relations needed for a chance of .5 and .8 (exact, known tau)")
  g <- expand.grid(ratio = c(1.5, 2, 3, 4), true_sd = c(.05, .10))
  show(do.call(rbind, Map(relations_needed, 20, g$true_sd, g$ratio)))
  title("1f. Chance that the 95% interval of the skill lies above or below zero, known tau, ", draws, " draws")
  g <- expand.grid(ratio = c(0, 1, 2, 4), true_sd = c(.05, .10), R = c(1, 6))
  show(do.call(rbind, Map(verdict_chance, g$R, g$true_sd, g$ratio)))
  title("1g. Stable-effect test of a theory value against the running meta-analysis, known tau, ", draws, " draws")
  g <- expand.grid(ratio = c(1, 2, 4, 10), n = c(20, 100))
  random <- do.call(rbind, Map(stable_skill, g$n, .05, g$ratio))
  exact <- do.call(rbind, Map(stable_skill, g$n, .05, g$ratio, 0))
  show(rbind(random, exact))
  title("1h. Expected log Bayes factor per study, true effect .30, SE .10, tau .10; best stated SD; share of rows ",
        "with bf_misleading")
  show(bayes_table())
}

# The rule of 1d against the package. A part of its own (0), because it runs qtp() and qtp_check() many times.
part_zero <- function() {
  title("1i. qtp_check() itself, supplied tau: programs with a finding and with a warning of coverage_wide. The rule ",
        "of 1d gave\n   the same answer in every program")
  drawn <- lapply(c(2, 4, 10), function(ratio) rule_in_package(40, 6, 20, .05, ratio))
  on_target <- lapply(c(4, 10), function(ratio) rule_in_package(5, 6, 20, .05, ratio, hit = TRUE))
  show(do.call(rbind, c(drawn, on_target)))
}

# ================================================================ 2. No SD stated
part_two <- function() {
  title("2a. SE 0 although the theorist's value has a true SD (SE .10, tau .10)")
  sd <- c(.05, .10, .20)
  total <- V + sd^2
  even <- vapply(sd, function(u) break_even(0, u, V), numeric(2))
  show(data.frame(true_sd = sd, price_crps = e_crps(0, V, total) - e_crps(0, total, total),
                  price_log = e_log(0, total, total) - e_log(0, V, total), cover95 = e_cover(0, V, total, .95),
                  cover50 = e_cover(0, V, total, .50), z2 = total / V, exact_better_below = even["crps", ],
                  chance_crps = 1 - 2 * pnorm(-even["crps", ] / sd), chance_log = 1 - 2 * pnorm(-even["log", ] / sd)))
  title("2b. The formula against the stored simulation SCO-016 (95% coverage with the blank read as 0)")
  settings <- expand.grid(tau = c(.05, .15), precision = c("high", "low"), stringsAsFactors = FALSE)
  coverage <- function(u) mean(mapply(function(tau, precision) {
    size <- if (precision == "high") 80:600 else 20:120
    v <- 1 / (size - 3) + tau^2
    mean(e_cover(0, v, v + u^2, .95))
  }, settings$tau, settings$precision))
  show(data.frame(true_sd = sd, formula = vapply(sd, coverage, 0), simulation = c(.9283, .8665, .7154)), 4)
}

# ================================================================ 3. A wrong date
# The commitment is the mean of M studies: all k earlier ones and the first m later ones. It is dated before the m.
# stated = "pooled": SD sqrt(V / M). stated = "exact": SD 0.
false_skill <- function(k, n, m, stated = "pooled", V = .02) {
  M <- k + m
  P <- if (stated == "pooled") V * (1 + 1 / M) else V
  seen <- seq_len(n) <= m
  D <- V * (1 + ifelse(seen, -1, 1) / M)         # variance of y - delta
  crps <- sqrt(ref_P(k, n, V) / pi) - e_crps(0, P, D)
  log <- e_log(0, P, D) + .5 * log(2 * pi * ref_P(k, n, V)) + .5
  part <- function(x, i) if (any(i)) mean(x[i]) else NA
  right_crps <- ref_crps(k, n, V) - sqrt(V / pi)
  right_log <- mean(.5 * log(ref_P(k, n, V) / V))
  data.frame(k = k, n = n, m = m, stated = stated, crps = mean(crps), log = mean(log), right_crps = right_crps,
             right_log = right_log, same_as = equal_error(mean(crps), k, n, V), crps_seen = part(crps, seen),
             crps_unseen = part(crps, !seen))
}

# The error (in SDs of a later study) of an exact commitment with a true date that has the same expected CRPS skill.
# 0 means: as good as the exact truth. NA: better than the exact truth can be.
equal_error <- function(skill, k, n, V) {
  f <- function(b) ref_crps(k, n, V) - e_crps(b, V, V) - skill
  if (f(0) < 0) return(NA)
  uniroot(f, c(0, 10 * sqrt(V)), tol = 1e-12)$root / sqrt(V)
}

# How often the printed interval excludes zero, over all rows and over the rows that were not seen.
false_verdict <- function(k, n, m, R = 1) {
  parts <- lapply(seq_len(R), function(r) draw_scores(draws, k, n, V, sqrt(V / (k + m)), seen = k + m)$crps)
  bind <- function(columns) do.call(cbind, lapply(parts, function(x) x[, columns, drop = FALSE]))
  all <- bind(seq_len(n))
  rest <- if (n - m >= 2) interval(bind(seq(m + 1, n))) else c(better = NA, worse = NA)
  formula <- false_skill(k, n, m)$crps
  data.frame(relations = R, k = k, n = n, m = m, formula = formula, drawn = mean(all), t(interval(all)),
             better_unseen = rest[["better"]], worse_unseen = rest[["worse"]])
}

# Rightly dated, honest values with a true error b show the signs of a wrong date (skill above 0 in the first m studies
# and below 0 after them) when b lies between the two errors given here. u: the stated SD.
same_signs <- function(m, u) {
  part <- function(b, before) mean(sqrt(V * (1 + 1 / before) / pi)) - e_crps(b, V + u^2, V)
  zero <- function(before) uniroot(function(b) part(b, before), c(0, 1), tol = 1e-12)$root
  from <- zero(k + seq(m, n - 1))
  to <- zero(k + seq_len(m) - 1)
  data.frame(m = m, stated_sd = u, from = from / sqrt(V), to = to / sqrt(V),
             share_if_true_sd_.05 = 2 * (pnorm(to / .05) - pnorm(from / .05)))
}
# The fall of the skill from the first m studies to the later ones, in one relation: mean and SD over programs.
skill_fall <- function(m) {
  fall <- function(u, seen) {
    x <- draw_scores(draws, k, n, V, u, seen = seen)$crps
    rowMeans(x[, seq_len(m), drop = FALSE]) - rowMeans(x[, seq(m + 1, n), drop = FALSE])
  }
  right <- fall(0, 0)
  wrong <- fall(sqrt(V / (k + m)), k + m)
  formula <- false_skill(k, n, m)
  data.frame(m = m, truth_formula = ref_crps(k, m, V) - ref_crps(k + m, n - m, V), truth_drawn = mean(right),
             truth_sd = sd(right), wrong_formula = formula$crps_seen - formula$crps_unseen, wrong_drawn = mean(wrong),
             wrong_sd = sd(wrong))
}

# What the package does when a theory value names the later studies that its authors knew.
seen_in_package <- function() {
  d <- data.frame(source_id = paste0("s", 1:15), relation = "r1", year = 2001:2015, estimate = rnorm(15, .3, .14),
                  se = .10, delta = .3, delta_se = .05, anchor_type = "theory_derived", anchor_year = 2005)
  one <- function(label, ...) {
    warned <- FALSE
    fit <- withCallingHandlers(qtp(transform(d, ...), commitment = "provided", tau = .10), warning = function(w) {
      if (grepl("not found among source_id", conditionMessage(w))) warned <<- TRUE
      invokeRestart("muffleWarning")
    })
    r <- fit$rows
    data.frame(case = label, scored = paste(r$source_id[r$included], collapse = " "),
               commitment_sd = r$commitment_sd[r$source_id == "s15"], id_warning = warned)
  }
  print(rbind(one("anchor_id = external", anchor_id = "external"),
              one("anchor_id = the five seen studies", anchor_id = "s6;s7;s8;s9;s10"),
              one("the same, one ID misspelled", anchor_id = "s6;s7;s8;s9;s10x"),
              one("the same, but an empirical value", anchor_id = "s6;s7;s8;s9;s10x",
                  anchor_type = "prospective_empirical")), row.names = FALSE)
  samples <- data.frame(sample_id = d$source_id, paper_id = d$source_id, d[c("relation", "year", "estimate", "se")],
                        pooled_in = rep(c("", "T", ""), each = 5))
  theory <- data.frame(review_id = "T", relation = "r1", year = 2005, cutoff_year = 2005, estimate = .3, se = .05,
                       kind = "theory")
  fit <- suppressWarnings(qtp_reviews(samples, theory, tau = .10))
  cat("qtp_reviews(), theory row, pooled_in = T for s6 to s10: scored", fit$rows$sample_id[fit$rows$included], "\n")
  cat("  issue:", unname(unlist(fit$issues)), "\n")
  late <- try(qtp_reviews(samples, transform(theory, cutoff_year = 2010), tau = .10), silent = TRUE)
  cat("  with year 2005 and cutoff_year 2010:", trimws(conditionMessage(attr(late, "condition"))), "\n")
}

part_three <- function() {
  title("3a. Expected skill of the mean of k + m studies that is dated before the m (units: SE .10, tau .10)")
  g <- expand.grid(m = c(0, 1, 2, 5, 10, 20), n = c(10, 20), k = c(2, 5, 20), stated = c("pooled", "exact"),
                   stringsAsFactors = FALSE)
  g <- g[g$m <= g$n, ]
  dates <- do.call(rbind, Map(false_skill, g$k, g$n, g$m, g$stated))
  show(dates[dates$stated == "pooled", names(dates) != "stated"])
  save_csv(dates, "dates.csv")
  pooled <- dates[dates$stated == "pooled", ]
  M <- pooled$k + pooled$m
  gain_seen <- pooled$m / (pooled$n * (M + 1))
  closed <- gain_seen + log((pooled$k + pooled$n) / pooled$k) / (2 * pooled$n) - log(1 + 1 / M) / 2
  stopifnot(abs(closed - pooled$log) < 1e-12)
  cat("log skill of the mean of the 20 scored studies alone (k = 5, SE 0):", round(log(5) / 40 + 1 / 40, 4), "\n")
  title("3b. Smallest number of seen studies at which the false skill exceeds that of the exact truth")
  g <- expand.grid(n = c(10, 20, 40), k = c(2, 5, 20))
  least <- function(k, n, stated, score) {
    s <- do.call(rbind, lapply(0:n, false_skill, k = k, n = n, stated = stated))
    s$m[which(s[[score]] > s[[paste0("right_", score)]] + 1e-12)[1]]
  }
  for (stated in c("pooled", "exact")) for (score in c("crps", "log"))
    g[[paste(stated, score, sep = "_")]] <- mapply(least, g$k, g$n, stated, score)
  show(g)
  title("3c. Chance that the 95% interval of the skill excludes zero (known tau, ", draws, " draws)")
  g <- expand.grid(m = c(0, 2, 5, 10, 20), R = c(1, 6))
  show(do.call(rbind, Map(false_verdict, 5, 20, g$m, g$R)))
  title("3d. Expected CRPS skill in the first m later studies and after them: wrong date against the exact truth")
  split_rows <- function(k, n, m) {
    wrong <- false_skill(k, n, m)
    data.frame(k = k, n = n, m = m, wrong_first = wrong$crps_seen, wrong_after = wrong$crps_unseen,
               right_first = ref_crps(k, m, V) - sqrt(V / pi), right_after = ref_crps(k + m, n - m, V) - sqrt(V / pi))
  }
  show(do.call(rbind, Map(split_rows, 5, 20, c(2, 5, 10))))
  title("3e. The same wrong date and HQ: expected log likelihood ratio per study (true effect .30, k = 5, n = 20)")
  ratio <- function(m) {
    seen <- .30^2 + V / (5 + m)                    # E[y^2 - (y - delta)^2] for a study inside the mean
    unseen <- .30^2 - V / (5 + m)
    (m * seen + (20 - m) * unseen) / 20 / (2 * .10^2)
  }
  show(data.frame(m = c(0, 5, 10, 20), log_ratio = vapply(c(0, 5, 10, 20), ratio, 0)), 4)
  title("3f. Errors (in SDs of one study) with which an honest, rightly dated value has expected skill above 0 in ",
        "the first m\n   studies and below 0 after them; share of values with a true SD of .05 that have such errors")
  g <- expand.grid(m = c(2, 5, 10), u = c(0, .05))
  show(do.call(rbind, Map(same_signs, g$m, g$u)))
  b <- .30 * sqrt(V)
  part <- function(before) mean(sqrt(V * (1 + 1 / before) / pi)) - e_crps(b, V, V)
  cat("exact value with an error of .30 SDs: skill in the first 5 studies", round(part(5:9), 5), " in the next 15",
      round(part(10:24), 5), "\n")
  cat("fall of the skill from the first m studies to the later ones, one relation, ", draws, " draws (exact truth, ",
      "wrong date):\n", sep = "")
  show(do.call(rbind, lapply(c(5, 10), skill_fall)))
  title("3g. Later studies that the authors of a theory value knew: s6 to s10. The value is dated 2005, the year of s5")
  seen_in_package()
}

# ================================================================ 4. Two versions with a stated uncertainty
gain <- function(a, ua, b, ub, score) {              # expected gain of B over A for given errors a and b
  Pa <- V + ua^2
  Pb <- V + ub^2
  if (score == "log") e_log(b, Pb, V) - e_log(a, Pa, V) else e_crps(a, Pa, V) - e_crps(b, Pb, V)
}
equal_score <- function(a, ua, ub, score) {          # the |error| of B with the same expected score as A
  f <- function(b) gain(a, ua, b, ub, score)
  if (f(0) < 0) NA else uniroot(f, c(0, 5), tol = 1e-12)$root
}

# N pairs of versions, n later studies: matrices of gains of B over A.
draw_gains <- function(N, n, a, ua, b, ub, score = "crps") {
  y <- matrix(rnorm(N * n, 0, sqrt(V)), N)
  sa <- sqrt(V + ua^2)
  sb <- sqrt(V + ub^2)
  if (score == "log") return(dnorm(y, b, sb, log = TRUE) - dnorm(y, a, sa, log = TRUE))
  normal_crps(y, a, sa) - normal_crps(y, b, sb)
}
two_errors <- function(N, ua, ub, rho) {
  a <- rnorm(N)
  list(a = ua * a, b = ub * (rho * a + sqrt(1 - rho^2) * rnorm(N)))
}

null_curve <- function() {
  g <- expand.grid(a = c(0, .05, .10, .15), sd = c(".10 to 0", ".10 to .05", ".05 to .10", ".05 to .05"),
                   stringsAsFactors = FALSE)
  ua <- ifelse(startsWith(g$sd, ".10"), .10, .05)
  ub <- c(".10 to 0" = 0, ".10 to .05" = .05, ".05 to .10" = .10, ".05 to .05" = .05)[g$sd]
  data.frame(stated_sds = g$sd, error_a = g$a, same_log = mapply(equal_score, g$a, ua, ub, "log"),
             same_crps = mapply(equal_score, g$a, ua, ub, "crps"))
}

# Level of the conditional test when both versions truly score the same (given their values). 5 blocks of draws.
conditional_level <- function(n, a, ua, ub, score) {
  b <- equal_score(a, ua, ub, score)
  if (ua == ub) b <- -a
  rate <- rowMeans(replicate(5, interval(draw_gains(draws, n, a, ua, b, ub, score))))
  data.frame(score = score, n = n, sd_a = ua, sd_b = ub, error_a = a, error_b = b, t(rate), total = sum(rate))
}

# The same for the squared error gain of qtp_compare(). It uses no SD and no tau. Both versions are equally close:
# R relations, errors of .05 to .15 with a sign that differs between the versions, studies as clusters.
closeness_level <- function(R, n) {
  parts <- lapply(seq_len(R), function(r) {
    a <- runif(draws, .05, .15) * sample(c(-1, 1), draws, TRUE)
    y <- matrix(rnorm(draws * n, 0, sqrt(V)), draws)
    (y - a)^2 - (y + a)^2
  })
  data.frame(relations = R, n = n, t(interval(do.call(cbind, parts))))
}

# Versions of this kind: both SDs are stated rightly, and the errors are drawn anew. Equal SDs, one relation.
kind_formula <- function(n, u, rho, v = V) 2 * pt(-qt(.975, n - 1) / sqrt(1 + n * u^2 * (1 + rho) / (2 * v)), n - 1)
kind_table <- function() {
  g <- expand.grid(n = c(10, 20, 40), u = c(.02, .05, .10), rho = c(0, .8))
  drawn <- function(n, u, rho, score) {
    e <- two_errors(draws, u, u, rho)
    sum(interval(draw_gains(draws, n, e$a, u, e$b, u, score)))
  }
  data.frame(g, formula = kind_formula(g$n, g$u, g$rho), drawn_log = mapply(drawn, g$n, g$u, g$rho, "log"),
             drawn_crps = mapply(drawn, g$n, g$u, g$rho, "crps"))
}
kind_many <- function(R, n, u) {                     # R relations: clusters by study and by relation
  gains <- lapply(seq_len(R), function(r) {
    e <- two_errors(draws, u, u, 0)
    draw_gains(draws, n, e$a, u, e$b, u)
  })
  by_relation <- do.call(cbind, lapply(gains, rowMeans))
  data.frame(relations = R, n = n, u = u, by_study = sum(interval(do.call(cbind, gains))),
             by_relation = sum(interval(by_relation)))
}

# The stable-effect test and the change test of two theory values: both take the errors as independent.
theory_pair <- function(n, ua, ub, rho, true_a = ua, true_b = ub) {
  stat <- function(e) rowMeans(draw_gains(draws, n, e$a, ua, e$b, ub))
  null <- sort(stat(two_errors(draws, ua, ub, 0)))
  e <- two_errors(draws, true_a, true_b, rho)
  below <- findInterval(stat(e), null) / draws
  change <- abs(e$b - e$a) > 1.96 * sqrt(ua^2 + ub^2)
  data.frame(n = n, stated_a = ua, stated_b = ub, true_a = true_a, true_b = true_b, rho = rho,
             b_better = mean(below > .975), b_worse = mean(below < .025), change_test = mean(change))
}

# The stable-effect test with unlimited data. Null: the errors a and b of the two versions come from the stated SD u,
# independently. The gain is then cost(a) - cost(b). Gives the error a, in units of u, at which an exact revision
# (b = 0) reaches p = .05.
needed_error <- function(u, score) {
  P <- V + u^2
  cost <- function(b) if (score == "log") (V + b^2) / (2 * P) else e_crps(b, P, V)
  grid <- seq(0, 12 * u, length.out = 20001)
  back <- approxfun(cost(grid), grid, rule = 2)
  b <- u * qnorm(.5 + (seq_len(20000) - .5) / 40000)  # quantiles of |b|
  beyond <- function(gain) 2 * mean(2 * pnorm(-back(cost(b) + gain) / u))
  limit <- uniroot(function(gain) beyond(gain) - .05, c(0, cost(8 * u) - cost(0)), tol = 1e-13)$root
  back(cost(0) + limit) / u
}

part_four <- function() {
  title("4a. Error of the revision that scores exactly as well as the predecessor's error (SE .10, tau .10)")
  curve <- null_curve()
  show(curve)
  save_csv(curve, "same-score.csv")
  y <- rnorm(12, .3, .14)
  s <- summary(qtp_compare(y, rep(.1, 12), .2, .35, .07, .07, tau = .1))
  t_gain <- s$mean[s$measure == "log_score_gain"] / s$se[s$measure == "log_score_gain"]
  t_mid <- (mean(y) - .275) / (sd(y) / sqrt(12))
  cat("t of the log gain", t_gain, "= t of the studies against the midpoint of the two values", t_mid, "\n")
  row <- s[s$measure == "squared_error_gain", ]
  p <- 2 * pt(-abs(row$mean / row$se), row$clusters - 1)
  check <- t.test((y - .2)^2 - (y - .35)^2)$p.value
  cat("squared_error_gain: p from mean, se and clusters of summary()", p, "= p of t.test()", check, "\n")
  title("4b. Conditional test at .05 when both versions truly score the same (known tau, ", 5 * draws, " draws)")
  g <- expand.grid(n = c(5, 10, 20, 40), sd = c("equal", "narrower", "exact"), score = c("crps", "log"),
                   stringsAsFactors = FALSE)
  ua <- .10
  ub <- c(equal = .10, narrower = .05, exact = 0)[g$sd]
  show(do.call(rbind, Map(conditional_level, g$n, .10, ua, ub, g$score)))
  title("4b2. The same for other errors of the predecessor (SD .10), revision with SD 0, n = 10 and 20")
  g <- expand.grid(n = c(10, 20), a = c(0, .05, .15), score = c("crps", "log"), stringsAsFactors = FALSE)
  show(do.call(rbind, Map(conditional_level, g$n, g$a, .10, 0, g$score)))
  title("4b3. Test of the squared error gain when both versions are equally close, any stated SDs, ", draws, " draws")
  show(do.call(rbind, Map(closeness_level, c(1, 1, 6, 6), c(5, 20, 5, 20))))
  title("4c. Conditional test when neither version is better by design: rejections with redrawn errors, one relation")
  show(kind_table())
  title("4d. The same with several relations, CRPS, SEs clustered by study or by relation")
  g <- expand.grid(R = c(4, 12, 35), u = c(.05, .10))
  show(do.call(rbind, Map(kind_many, g$R, 10, g$u)))
  title("4e. qtp_progress(), two theory values: stable-effect test (CRPS) and change test at .05, n = 20, known tau")
  g <- rbind(expand.grid(ua = .05, ub = .05, rho = c(-.5, 0, .5, .9)),
             expand.grid(ua = .10, ub = .05, rho = c(0, .5, .9)))
  honest <- do.call(rbind, Map(theory_pair, 20, g$ua, g$ub, g$rho))
  wide <- rbind(theory_pair(20, .05, .20, 0, .05, .05), theory_pair(20, .20, .05, 0, .05, .05),
                theory_pair(20, .20, .20, 0, .05, .05))
  show(rbind(honest, wide))
  u <- c(.05, .10, .20, .50)
  needed <- data.frame(stated_sd = u, log = vapply(u, needed_error, 0, "log"),
                       crps = vapply(u, needed_error, 0, "crps"))
  cat("error of the predecessor (in stated SDs) needed for p < .05 with n -> infinity, exact revision, equal SDs:\n")
  show(needed)
}

# ================================================================ 5. The package with its default tau
sheet <- function(R, k, n, tau) {
  d <- expand.grid(t = seq_len(k + n), relation = paste0("r", seq_len(R)), stringsAsFactors = FALSE)
  d$year <- 2000 + d$t + (d$t > k)                   # year 2001 + k stays empty: the date of the commitments
  d$source_id <- paste0("s", seq_len(nrow(d)))
  d$se <- 1 / sqrt(sample(60:400, nrow(d), TRUE) - 3)
  d$truth <- runif(R, .2, .5)[match(d$relation, unique(d$relation))]
  d$estimate <- rnorm(nrow(d), d$truth, sqrt(d$se^2 + tau^2))
  d$anchor_type <- "theory_derived"
  d$anchor_id <- "external"
  d$anchor_year <- 2001 + k
  d
}
fit_quietly <- function(d) suppressWarnings(qtp(d, commitment = "provided"))
one_line <- function(fit) {
  a <- qtp_aggregate(fit, by = "program")
  r <- fit$rows[fit$rows$included, ]
  low <- abs(a$skill_crps) - qt(.975, a$skill_sources - 1) * a$skill_crps_se > 0
  c(crps = a$skill_crps, log = a$skill_log, z2 = a$mean_z2, cover95 = a$coverage_95, cover50 = mean(r$covered_50),
    better = low & a$skill_crps > 0, worse = low & a$skill_crps < 0)
}

# Expected values for the SEs of one sheet with the true tau.
expected_line <- function(d, k, m, u_true, u, tau) {
  one <- vapply(split(d, d$relation), function(x) {
    v <- x$se^2 + tau^2
    w <- cumsum(1 / v)
    later <- (k + 1):nrow(x)
    P_ref <- v[later] + 1 / w[later - 1]
    if (is.na(m)) {
      P <- v[later] + u^2
      D <- v[later] + u_true^2
    } else {
      P <- v[later] + 1 / w[k + m]
      D <- v[later] + ifelse(later <= k + m, -1, 1) / w[k + m]
    }
    c(crps = mean(sqrt(P_ref / pi) - e_crps(0, P, D)), log = mean(e_log(0, P, D) - e_log(0, P_ref, P_ref)),
      z2 = mean(D / P), cover95 = mean(e_cover(0, P, D, .95)), cover50 = mean(e_cover(0, P, D, .50)))
  }, numeric(5))
  rowMeans(one)
}

# Runs one(i) for the programs that are not yet in the file, until the time is up. Gives all rows of the file.
resume <- function(file, part, one) {
  path <- file.path(home, file)
  done <- if (file.exists(path)) utils::read.csv(path) else NULL
  end <- proc.time()[["elapsed"]] + 60 * minutes
  for (i in setdiff(seq_len(programs), done$program)) {
    if (proc.time()[["elapsed"]] > end) break
    set.seed(20261224 + 1000 * part + i)
    done <- rbind(done, cbind(program = i, one()))
    utils::write.csv(done, path, row.names = FALSE)
  }
  done[done$program <= programs, ]
}
average <- function(d, by, columns) {
  key <- do.call(paste, c(d[by], sep = "\r"))
  first <- !duplicated(key)
  number <- as.vector(table(factor(key, key[first])))
  means <- rowsum(as.matrix(d[columns]) + 0, key, reorder = FALSE) / number
  cbind(d[first, by, drop = FALSE], programs = number, means)
}

# One program of part 5: six relations, commitments with four stated SDs, and pooled values with three dates.
score_program <- function(R = 6, k = 5, n = 20, tau = .10) {
  sds <- c(exact = 0, honest = .05, double = .10, fourfold = .20)
  peeks <- c(seen0 = 0, seen5 = 5, seen20 = 20)
  d <- sheet(R, k, n, tau)
  line <- function(d, case, m = NA) {
    want <- expected_line(d, k, m, .05, d$delta_se[1], tau)
    names(want) <- paste0("want_", names(want))
    data.frame(case = case, t(signif(c(one_line(fit_quietly(d)), want), 5)))
  }
  d$delta <- d$truth + rnorm(R, 0, .05)[match(d$relation, unique(d$relation))]
  out <- lapply(names(sds), function(s) line(transform(d, delta_se = sds[[s]]), s))
  w <- 1 / (d$se^2 + tau^2)
  for (s in names(peeks)) {
    used <- d$t <= k + peeks[[s]]
    sums <- rowsum(cbind(w, w * d$estimate)[used, ], d$relation[used])
    row <- match(d$relation, rownames(sums))
    d$delta <- (sums[, 2] / sums[, 1])[row]
    d$delta_se <- sqrt(1 / sums[, 1])[row]
    out[[s]] <- line(d, s, peeks[[s]])
  }
  do.call(rbind, out)
}

# qtp_versions(): two versions per relation, default tau, SEs by source (default) and by relation.
version_row <- function(d, a, b, ua, ub) {
  one <- transform(d, theory_version = "A", delta = truth + a, delta_se = ua)
  two <- transform(d, theory_version = "B", delta = truth + b, delta_se = ub)
  fit <- fit_quietly(rbind(one, two))
  pair <- function(score, cluster) qtp_versions(fit, score = score, cluster = cluster)$pairs
  crps <- pair("skill_crps", "source_id")
  log <- pair("skill_log", "source_id")
  c(crps_gain = crps$difference, log_gain = log$difference, crps_by_source = crps$p_value, log_by_source = log$p_value,
    crps_by_relation = pair("skill_crps", "relation")$p_value, log_by_relation = pair("skill_log", "relation")$p_value)
}
# The error of an exact value with the same expected score as an error of .05 with a stated SD of .10.
exact_error <- function(score, tau = .10) {          # averaged over the SEs of the sheet, true tau
  v <- 1 / (60:400 - 3) + tau^2
  crps <- function(b) mean(e_crps(.05, v + .10^2, v) - e_crps(b, v, v))
  log <- function(b) mean(e_log(b, v, v) - e_log(.05, v + .10^2, v))
  uniroot(if (score == "log") log else crps, c(0, 1), tol = 1e-10)$root
}
same <- c(crps = exact_error("crps"), log = exact_error("log"))
version_cases <- function(R) {                       # errors and stated SDs of the versions A and B
  sides <- function() sample(c(-1, 1), R, TRUE)
  a <- .05 * sides()
  list(`same score, SDs .05 and .05` = list(a, -a, .05, .05),
       `same CRPS, SDs .10 and 0` = list(a, same[["crps"]] * sides(), .10, 0),
       `same log score, SDs .10 and 0` = list(a, same[["log"]] * sides(), .10, 0),
       `redrawn errors, SDs .05 and .05` = list(rnorm(R, 0, .05), rnorm(R, 0, .05), .05, .05))
}

# DerSimonian-Laird tau^2 of each row: the default of the package, from all studies of the relation.
dl_tau2 <- function(y, s) {
  w <- 1 / s^2
  total <- rowSums(w)
  Q <- rowSums(w * (y - rowSums(w * y) / total)^2)
  pmax(0, (Q - (ncol(y) - 1)) / (total - rowSums(w^2) / total))
}
# The same numbers in plain R, one relation per row. y: estimates minus the truth, the first k of them earlier.
# tau: NULL for the default of the package.
fast_gains <- function(y, s, k, x, tau = NULL) {
  tau2 <- if (is.null(tau)) dl_tau2(y, s) else tau^2
  later <- seq(k + 1, ncol(y))
  z <- y[, later, drop = FALSE]
  Pa <- s[, later, drop = FALSE]^2 + tau2 + x[[3]]^2
  Pb <- Pa - x[[3]]^2 + x[[4]]^2
  list(crps = normal_crps(z, x[[1]], sqrt(Pa)) - normal_crps(z, x[[2]], sqrt(Pb)),
       log = dnorm(z, x[[2]], sqrt(Pb), log = TRUE) - dnorm(z, x[[1]], sqrt(Pa), log = TRUE),
       squared = (z - x[[1]])^2 - (z - x[[2]])^2)
}
# The p-value of each program. program: the program of each row of g.
fast_p <- function(g, by_relation = FALSE, program = rep(1L, nrow(g))) {
  sums <- function(x) as.vector(rowsum(x, program))
  rows <- sums(rep(1, nrow(g)))                      # relations per program
  middle <- sums(rowSums(g)) / (rows * ncol(g))
  off <- g - middle[program]
  if (by_relation) off <- matrix(rowSums(off))
  G <- rows * ncol(off)
  se <- sqrt(G / (G - 1) * sums(rowSums(off^2))) / (rows * ncol(g))
  2 * pt(-abs(middle / se), G - 1)
}
fast_row <- function(d, x, k) {
  wide <- function(v) matrix(v, length(x[[1]]), byrow = TRUE)
  g <- fast_gains(wide(d$estimate - d$truth), wide(d$se), k, x)
  c(mean(g$crps), mean(g$log), fast_p(g$crps), fast_p(g$log), fast_p(g$crps, TRUE), fast_p(g$log, TRUE))
}

version_program <- function(R = 6, k = 3, tau = .10) {
  out <- list()
  for (n in c(5, 20)) {
    cases <- version_cases(R)
    for (case in names(cases)) {
      d <- sheet(R, k, n, tau)
      x <- cases[[case]]
      at <- match(d$relation, unique(d$relation))
      row <- version_row(d, x[[1]][at], x[[2]][at], x[[3]], x[[4]])
      stopifnot(abs(row - fast_row(d, x, k)) < 1e-8)
      out[[length(out) + 1]] <- data.frame(n = n, case = case, t(signif(row, 4)))
    }
  }
  do.call(rbind, out)
}

# Many programs with the plain R code. Share of p < .05 by score, cluster and tau.
fast_rates <- function(R, n, case, N, k = 3, tau = .10) {
  program <- rep(seq_len(N), R)
  s <- matrix(1 / sqrt(sample(60:400, N * R * (k + n), TRUE) - 3), N * R)
  y <- matrix(rnorm(length(s), 0, sqrt(s^2 + tau^2)), N * R)
  x <- version_cases(N * R)[[case]]
  g <- fast_gains(y, s, k, x)
  true <- fast_gains(y, s, k, x, tau)
  p <- function(gain, by_relation = FALSE) if (by_relation && R == 1) NA else fast_p(gain, by_relation, program)
  hits <- cbind(p(g$crps), p(g$log), p(g$crps, TRUE), p(g$log, TRUE), p(true$crps), p(true$log), p(g$squared)) < .05
  names <- c("crps_source", "log_source", "crps_relation", "log_relation", "crps_true_tau", "log_true_tau", "squared")
  data.frame(relations = R, n = n, case = case, t(setNames(colMeans(hits), names)))
}

# qtp_progress(): two theory values with stated SDs, one relation, default tau.
progress_program <- function(n = 20, tau = .10) {
  cases <- list(honest = c(.05, .05, .05, .05, 0), related = c(.05, .05, .05, .05, .8),
                hedged = c(.05, .05, .05, .20, 0))
  out <- lapply(names(cases), function(case) {
    x <- cases[[case]]                                # true SDs, stated SDs, correlation of the errors
    d <- sheet(1, 5, n, tau)
    samples <- transform(d, sample_id = source_id, paper_id = source_id)
    samples <- samples[c("sample_id", "paper_id", "relation", "year", "estimate", "se")]
    e <- two_errors(1, x[1], x[2], x[5])
    theory <- data.frame(review_id = c("A", "B"), relation = "r1", year = c(2005, 2006), cutoff_year = c(2005, 2006),
                         estimate = d$truth[1] + c(e$a, e$b), se = x[3:4], kind = "theory")
    fit <- suppressWarnings(qtp_reviews(samples, theory, membership = FALSE))
    p <- qtp_progress(fit, draws = 1000, seed = sample.int(1e6, 1))
    b <- p$reviews[p$reviews$review_id == "B", ]
    row <- c(gain = p$pairs$crps_gain, excess = p$pairs$excess_crps_gain, conditional = p$pairs$crps_gain_p,
             stable = p$pairs$p_stable_crps, change = p$pairs$change_p, b_excess = b$skill_crps - b$null_mean_crps,
             b_stable = b$p_stable_crps)
    data.frame(case = case, t(signif(row, 4)))
  })
  do.call(rbind, out)
}

# The sheet and the errors of the values in program i of part 5, drawn again.
drawn_again <- function(i, R = 6, k = 5, n = 20, tau = .10) {
  set.seed(20261224 + 1000 * 5 + i)
  d <- sheet(R, k, n, tau)
  b <- rnorm(R, 0, .05)
  wide <- function(x) matrix(x, R, byrow = TRUE)
  list(y = wide(d$estimate - d$truth), s = wide(d$se), b = b)
}

# Means per relation (rows) of the scores of a commitment with the error b and the stated SD u, in plain R.
# tau2: one value per relation. k earlier studies.
relation_scores <- function(y, s, b, u, tau2, k = 5) {
  v <- s^2 + tau2
  w <- 1 / v
  sum_w <- w
  sum_y <- w * y
  for (j in seq_len(ncol(y))[-1]) {
    sum_w[, j] <- sum_w[, j - 1] + sum_w[, j]
    sum_y[, j] <- sum_y[, j - 1] + sum_y[, j]
  }
  later <- seq(k + 1, ncol(y))
  z <- (y[, later] - b) / sqrt(v[, later] + u^2)
  ref <- sum_y[, later - 1] / sum_w[, later - 1]
  own <- normal_crps(y[, later], b, sqrt(v[, later] + u^2))
  other <- normal_crps(y[, later], ref, sqrt(v[, later] + 1 / sum_w[, later - 1]))
  cbind(crps = rowMeans(other - own), z2 = rowMeans(z^2), cover95 = rowMeans(abs(z) <= qnorm(.975)))
}

# The means that the formulas expect with the true tau, for the errors that were drawn.
expected_scores <- function(s, b, u, tau = .10, k = 5) {
  v <- s^2 + tau^2
  before <- t(apply(1 / v, 1, cumsum))[, k + seq_len(ncol(s) - k) - 1]
  v <- v[, -seq_len(k)]
  P <- v + u^2
  c(crps = mean(sqrt((v + 1 / before) / pi) - e_crps(b, P, v)), z2 = mean(e_z2(b, P, v)),
    cover95 = mean(e_cover(b, P, v, .95)))
}

# What the default tau (estimated from all studies of the relation) changes on average: N relations, plain R.
default_tau_effect <- function(sds, N = 100000, k = 5, n = 20, tau = .10) {
  s <- matrix(1 / sqrt(sample(60:400, N * (k + n), TRUE) - 3), N)
  y <- matrix(rnorm(length(s), 0, sqrt(s^2 + tau^2)), N)
  w <- 1 / (s^2 + tau^2)
  estimated <- dl_tau2(y, s)
  random <- rnorm(N, 0, .05)
  one <- function(case, b, u) {
    x <- relation_scores(y, s, b, u, estimated)
    x0 <- relation_scores(y, s, b, u, rep(tau^2, N))
    data.frame(case = case, t(colMeans(x)), change = t(colMeans(x - x0)), se = t(apply(x - x0, 2, sd) / sqrt(N)))
  }
  stated <- lapply(names(sds), function(case) one(case, random, sds[[case]]))
  pooled <- lapply(c(0, 5, 20), function(m) {
    i <- seq_len(k + m)
    total <- rowSums(w[, i])
    one(paste0("seen", m), rowSums((w * y)[, i]) / total, sqrt(1 / total))
  })
  do.call(rbind, c(stated, pooled))
}

part_five <- function() {
  d <- resume("package-check.csv", 5, score_program)
  title("5a. qtp(), default tau, against the formulas with the true tau (6 relations, k = 5, n = 20, tau .10)")
  scores <- c("crps", "log", "z2", "cover95", "cover50")
  show(average(d, "case", c(scores, "better", "worse")))
  show(average(d, "case", paste0("want_", scores)))
  compare <- function(case, score, got, want) {
    gap <- got - want
    se <- sd(gap) / sqrt(length(gap))
    data.frame(case, score, package = mean(got), formula = mean(want), mc_se = se, gap_in_se = mean(gap) / se)
  }
  title("5b. Package against formula, with the Monte Carlo SE of the difference")
  g <- expand.grid(score = c("crps", "z2", "cover95"), case = unique(d$case), stringsAsFactors = FALSE)
  first <- do.call(rbind, Map(function(case, score) {
    x <- d[d$case == case, ]
    compare(case, score, x[[score]], x[[paste0("want_", score)]])
  }, g$case, g$score))
  show(first)
  title("5c. The first four cases again, formulas for the errors that were drawn. Added after the gaps of 5b were seen")
  sds <- c(exact = 0, honest = .05, double = .10, fourfold = .20)
  again <- lapply(sort(unique(d$program)), drawn_again)
  squares <- unlist(lapply(again, function(p) p$b^2))
  cat("mean square of the drawn errors", signif(mean(squares), 3), "expected", .05^2, "\n")
  given <- lapply(names(sds), function(case) {
    x <- d[d$case == case, ]
    want <- t(vapply(again, function(p) expected_scores(p$s, p$b, sds[[case]]), numeric(3)))
    fast <- t(vapply(again, function(p)
      colMeans(relation_scores(p$y, p$s, p$b, sds[[case]], dl_tau2(p$y, p$s))), numeric(3)))
    stopifnot(abs(fast / as.matrix(x[colnames(fast)]) - 1) < 1e-4)      # plain R gives the numbers of the package
    do.call(rbind, lapply(colnames(want), function(score) compare(case, score, x[[score]], want[, score])))
  })
  given <- do.call(rbind, given)
  show(given)
  title("5d. The same scores in plain R, 100,000 relations with the default tau; change: against the true tau")
  set.seed(20261224 + 50)
  effect <- default_tau_effect(sds)
  show(effect)
  title("5e. Gap of the 100 programs that is left after the drawn errors (first four cases) and the change of 5d")
  rest <- rbind(given, first[!first$case %in% names(sds), ])
  rest$change <- mapply(function(case, score) effect[effect$case == case, paste0("change.", score)],
                        rest$case, rest$score)
  rest$left_in_se <- (rest$package - rest$formula - rest$change) / rest$mc_se
  show(rest)
}
part_six <- function() {
  d <- resume("package-versions.csv", 6, version_program)
  title("6. qtp_versions(), default tau: share of p-values below .05 (6 relations, k = 3 earlier studies, tau .10)")
  p <- c("crps_by_source", "log_by_source", "crps_by_relation", "log_by_relation")
  d[p] <- d[p] < .05
  out <- average(d, c("case", "n"), c("crps_gain", "log_gain", p))
  show(out)
  cat("Monte Carlo SE of a rate of .05:", round(sqrt(.05 * .95 / out$programs[1]), 4), "\n")
}
part_eight <- function(N = 4000) {
  title("8. Part 6 in plain R (equal to the package in the programs of part 6), ", N, " programs per line, k = 3")
  g <- expand.grid(case = names(version_cases(1)), n = c(5, 20), R = c(1, 6, 35), stringsAsFactors = FALSE)
  rates <- do.call(rbind, Map(fast_rates, g$R, g$n, g$case, N))
  show(rates)
  save_csv(rates, "version-rates.csv")
}
part_seven <- function() {
  d <- resume("package-progress.csv", 7, progress_program)
  title("7. qtp_progress(), default tau, two theory values, one relation, n = 20: means, and shares of p below .05")
  d$b_beyond <- d$b_stable < .05 & d$b_excess > 0
  p <- c("conditional", "stable", "change")
  d[p] <- d[p] < .05
  out <- average(d, "case", c("gain", "excess", p, "b_beyond"))
  show(out)
  mean_v <- mean(1 / (60:400 - 3)) + .10^2           # the SEs of the sheet, tau .10
  cat("conditional test, formula of part 4 with the mean V of the sheet, correlation 0 and .8:",
      round(kind_formula(20, .05, c(0, .8), mean_v), 3), "\n")
  cat("Monte Carlo SE of a rate of .05:", round(sqrt(.05 * .95 / out$programs[1]), 4), "\n")
}

# ================================================================ 9. The null cells of REV-056, read again
part_nine <- function(file = args[4]) {
  d <- read.csv(file)
  title("9. Stored cells of REV-056 with equally good commitments, tau estimated per relation (DL), test at .05")
  rows <- list()
  for (score in c("crps", "log")) for (J in c(1, 8)) for (cluster in c("smp", "rel")) for (equal in c(TRUE, FALSE)) {
    if (J == 1 && cluster == "rel") next
    x <- d[d[[paste0("null_", score)]] & d$true_tau > 0 & d$n_rel == J & (d$u_a == d$u_b) == equal, ]
    column <- paste("rej", score, cluster, sep = "_")
    for (K in c(10, 30, 100)) {
      y <- x[x$k_new == K, ]
      dl <- y[[paste0(column, "_dl")]]
      rows[[length(rows) + 1]] <- data.frame(
        score, relations = J, clusters = if (cluster == "smp") "sample" else "relation",
        stated_sds = if (equal) "equal" else "unequal", n = K, cells = nrow(y), lowest = min(dl),
        median = median(dl), highest = max(dl), above_.075 = sum(dl > .075),
        true_tau_highest = max(y[[paste0(column, "_true")]]))
    }
  }
  out <- do.call(rbind, rows)
  show(out)
  save_csv(out, "rev056-null-cells.csv")
  cat("the cells with the highest rates, unequal SDs, tau estimated:\n")
  worst <- function(score, J, K) {
    x <- d[d[[paste0("null_", score)]] & d$true_tau > 0 & d$n_rel == J & d$u_a != d$u_b & d$k_new == K, ]
    x$by_sample <- x[[paste("rej", score, "smp_dl", sep = "_")]]
    x$by_relation <- x[[paste("rej", score, "rel_dl", sep = "_")]]
    x$true_tau_by_sample <- x[[paste("rej", score, "smp_true", sep = "_")]]
    x <- x[order(-x$by_sample), ][1:2, ]
    data.frame(score, relations = J, n = K, tau = x$true_tau, sd_a = x$u_a, sd_b = x$u_b, error_a = x$b_a,
               error_b = x$b_b, x[c("by_sample", "by_relation", "true_tau_by_sample")])
  }
  g <- expand.grid(K = c(10, 100), J = c(1, 8), score = c("crps", "log"), stringsAsFactors = FALSE)
  show(do.call(rbind, Map(worst, g$score, g$J, g$K)))
}

todo <- list("0" = part_zero, "1" = part_one, "2" = part_two, "3" = part_three, "4" = part_four, "5" = part_five,
             "6" = part_six, "7" = part_seven, "8" = part_eight, "9" = part_nine)
if ("1" %in% parts) check_formulas()
for (part in parts) {
  set.seed(20261224 + as.integer(part))
  start <- proc.time()[["elapsed"]]
  todo[[part]]()
  message("part ", part, ": ", round(proc.time()[["elapsed"]] - start), " s")
}
