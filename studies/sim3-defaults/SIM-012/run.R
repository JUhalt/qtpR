# SIM-012. Does the stable-effect test of qtp_progress() keep its size when the
# simulated literature has publication selection and growing precision?
# Protocol: protocol.md in this folder.
#
#   Rscript run.R --repo=<path to the package source> --out=<output folder>
#                 --mode=pilot|full [--cores=N] [--cells=1,2,...] [--stage=1|2]
#
# --repo   the qtpR source folder. It is loaded with pkgload::load_all() (on
#          every worker too). Nothing else is read from it, except DESCRIPTION
#          (the version), the files of R/ and NAMESPACE once more (hashed, as
#          the fingerprint of the code that ran) and, through git, the commit
#          and the state of the working tree. Nothing is written to it.
# --out    every output goes here:
#            cell-NN.rds         one per cell, written when the cell finishes
#            checks.txt          the generator checks (protocol.md, section 3.7)
#            cells.csv           one row per cell, when all cells are finished
#            timing.csv          run times (kept out of cells.csv, so that
#                                cells.csv is the same file for the same code
#                                and seeds)
#            invocations.txt     one line per invocation
#            manifest.txt, sessionInfo.txt
#            stage2-cell-NN.rds, stage2.csv   stage 2 (see --stage)
# --mode   full: 14 cells x 10,000 programs. pilot: 14 cells x 12 programs, to
#          exercise and time the code. Pilot files carry mode = pilot.
#          In full mode the run stops unless the package code is the code the
#          protocol names (version, fingerprint, no modified file under R/,
#          NAMESPACE or DESCRIPTION).
# --cores  workers (default 10 for full, 2 for pilot). Results do not depend on it.
# --cells  optional: run only these cells (for a rerun of single cells).
# --stage  1 (default) or 2. Stage 2 is the second stage of the decision rule
#          (protocol.md, section 7, step 2). It needs the finished cells.csv of
#          stage 1 in --out. In full mode it finds the cells itself: those
#          whose status the first 10,000 programs do not settle. It runs
#          40,000 further programs of each under another base seed and writes
#          stage2.csv. It never changes cells.csv. In pilot mode it runs the
#          cells named with --cells (6 programs each), to exercise the code;
#          the rule is not applied to pilot rates.
#
# Resumable: a rerun skips every cell whose file exists and matches the mode,
# the stage, the design, this script and the package code (version and
# fingerprint). A cell file that does not match stops the run.
# Seeds: set.seed(base + 100000 * cell + replication) at the start of each
# program (Mersenne-Twister, inversion). Base 512000000 (full), 912000000
# (pilot); stage 2: 612000000 (full), 962000000 (pilot). The generator checks
# use the seeds base - 1, base - 11 to base - 14 and base - 16 to base - 19,
# which no program uses.

usage <- paste0("\nUsage: Rscript run.R --repo=<package source> --out=<output folder> ",
                "--mode=pilot|full [--cores=N] [--cells=1,2,...] [--stage=1|2]")

# ---- Design (protocol.md, sections 3 to 5 and 7) -----------------------------

design <- list(
  full = list(programs = 10000L, base_seed = 512000000L, check_programs = 1000L,
              stage2_programs = 40000L, stage2_base_seed = 612000000L),
  pilot = list(programs = 12L, base_seed = 912000000L, check_programs = 150L,
               stage2_programs = 6L, stage2_base_seed = 962000000L))
draws <- 1000L                      # null draws of qtp_progress(), as tools/review-simulation.R
alpha <- .05                        # rejection: p < alpha
true_tau <- .10
se_range <- c(.05, .15)
sim_years <- 2000:2030
review_ids <- c("R2008", "R2015", "R2022")
z_crit <- stats::qnorm(.975)        # 1.959964

# The package code the protocol names (protocol.md, header and section 10).
expected_code <- list(version = "0.0.1.9006", fingerprint = "e1aaef2710d7cae1fd12c9c11de36fae")

# The numbers of the decision rule that stage 2 needs to find its cells
# (protocol.md, section 7, steps 1 and 2). verdict.R quotes the same numbers.
threshold <- .075                   # "if rejection exceeds .075"
band <- c(.025, .075)               # the control's band
near_se <- 3                        # a rate within 3 Monte Carlo SEs is not settled
rate_eps <- 1e-9                    # floating-point allowance of every comparison
primary <- c("stab_pairs", "stab_reviews", "stab_relation")
control_cell <- 1L
stage2_test_cells <- c(2:6, 11:13)  # the register's design: branches B, C and D

cells <- data.frame(
  cell = 1:14,
  label = c("control", "growth", "sel50", "sel50_growth", "sel20", "sel20_growth",
            "low_sel50", "low_sel50_growth", "low_sel20", "low_sel20_growth",
            "growth_a2000", "sel50_growth_a2000", "sel20_growth_a2000", "harsh_sel05"),
  mu = c(rep(.30, 6L), rep(.10, 4L), rep(.30, 3L), .20),
  pub_weight = c(1, 1, .5, .5, .2, .2, .5, .5, .2, .2, 1, .5, .2, .05),
  n_growth = c(0, .05, 0, .05, 0, .05, 0, .05, 0, .05, .05, .05, .05, 0),
  anchor = c(rep(2015, 10L), rep(2000, 3L), 2015),   # the SE trend is 1 in this year
  role = c("control", "growth_only", rep(c("selection_only", "selection_growth"), 4L),
           "growth_only", "selection_growth", "selection_growth", "selection_only"),
  tier = c("control", rep("register", 5L), rep("extension", 4L), rep("register", 3L), "reported"),
  stringsAsFactors = FALSE)

seed_of <- function(base_seed, cell, replication) {
  as.integer(base_seed + 100000L * as.integer(cell) + as.integer(replication))
}

stage_config <- function(mode, stage) {
  cfg <- design[[mode]]
  if (stage == 1L) list(programs = cfg$programs, base_seed = cfg$base_seed) else
    list(programs = cfg$stage2_programs, base_seed = cfg$stage2_base_seed)
}

# The cells of stage 2, from the cells.csv of stage 1 (protocol.md, section 7):
# the control, when one of its primary rates is within 3 Monte Carlo SEs of a
# limit of its band; a cell of the register's design, when none of its primary
# rates is above .075 by more than 3 Monte Carlo SEs and at least one is
# within 3 Monte Carlo SEs of .075.
stage2_cells <- function(table) {
  need <- c("cell", primary, paste0(primary, "_mcse"))
  if (!all(need %in% names(table)) || anyNA(table[need]))
    stop("cells.csv lacks a primary rate or its Monte Carlo SE", call. = FALSE)
  flagged <- vapply(seq_len(nrow(table)), function(i) {
    r <- as.numeric(table[i, primary])
    e <- as.numeric(table[i, paste0(primary, "_mcse")])
    near <- function(limit) abs(r - limit) <= near_se * e + rate_eps
    if (table$cell[i] == control_cell) return(any(near(band[1L]) | near(band[2L])))
    if (!table$cell[i] %in% stage2_test_cells) return(FALSE)
    !any(r - threshold > near_se * e + rate_eps) && any(near(threshold))
  }, logical(1))
  sort(as.integer(table$cell[flagged]))
}

# ---- Generator -----------------------------------------------------------------
# A copy of qtp_simulate_reviews() (R/simulate-reviews.R, commit a9ca985) for one
# sample per paper, paper_cor = 0, drift = 0, method_effect = 0 and exclusion =
# "random", with two additions:
#   n_growth    n grows by this share a year, so the SE of a study of year t is
#               its base SE times (1 + n_growth)^(-(t - anchor) / 2);
#   pub_weight  a study with z = y / s below qnorm(.975) is published with this
#               probability (others always); an unpublished study is replaced
#               by a new study of the same year until one is published.
# The random draws are made in the order of the package function. With
# pub_weight = 1 and n_growth = 0 the two return identical sheets under the
# same seed (generator_checks(), check 1). sim_pool() is copied from the same
# file; it calls the package's qtp_tau().
sim_pool <- function(y, s) {
  tau2 <- if (length(y) >= 2L) unname(qtp_tau(y, s))^2 else 0
  w <- 1 / (s^2 + tau2)
  c(estimate = sum(w * y) / sum(w), se = sqrt(1 / sum(w)), tau = sqrt(tau2))
}

simulate_published <- function(years = 2000:2030, papers_per_year = 3,
                               review_years = c(2008, 2015, 2022), lag = 1, mu = .3,
                               tau = .1, se = c(.05, .15), inclusion = .8, method_share = .9,
                               pub_weight = 1, n_growth = 0, anchor = 2015) {
  review_ids <- paste0("R", review_years)
  cutoffs <- review_years - lag

  # Papers (one sample each)
  paper_year <- rep(as.numeric(years), each = papers_per_year)
  n <- length(paper_year)
  paper_ids <- paste0("P", seq_len(n))
  share <- method_share * (paper_year - years[1L]) / (years[length(years)] - years[1L])
  paper_method <- ifelse(stats::runif(n) < share, "new", "old")

  # Samples: the first study of every slot. u is the base SE.
  year <- paper_year
  se_factor <- (1 + n_growth)^(-(year - anchor) / 2)
  u <- stats::runif(n, se[1L], se[2L])
  s <- u * se_factor
  truth <- rep(mu, n)
  theta <- truth + stats::rnorm(n, 0, tau)
  y <- stats::rnorm(n, theta, s)

  # Publication: replace unpublished studies until every slot is filled
  attempts <- rep(1L, n)
  if (pub_weight < 1) {
    open <- which(!(y / s >= z_crit | stats::runif(n) < pub_weight))
    while (length(open)) {
      m <- length(open)
      u[open] <- stats::runif(m, se[1L], se[2L])
      s[open] <- u[open] * se_factor[open]
      theta[open] <- mu + stats::rnorm(m, 0, tau)
      y[open] <- stats::rnorm(m, theta[open], s[open])
      attempts[open] <- attempts[open] + 1L
      open <- open[!(y[open] / s[open] >= z_crit | stats::runif(m) < pub_weight)]
    }
  }

  # Reviews of the published samples
  pooled <- vector("list", n)
  pools <- matrix(NA_real_, length(review_years), 3L,
                  dimnames = list(NULL, c("estimate", "se", "tau")))
  k <- integer(length(review_years))
  for (r in seq_along(review_years)) {
    available <- which(paper_year <= cutoffs[r])
    included <- paper_ids[available[stats::runif(length(available)) < inclusion]]
    members <- which(paper_ids %in% included)
    if (!length(members)) next
    fit <- sim_pool(y[members], s[members])
    for (j in members) pooled[[j]] <- c(pooled[[j]], review_ids[r])
    pools[r, ] <- fit
    k[r] <- length(members)
  }
  kept <- k > 0L
  if (!all(kept))
    warning("Review(s) ", paste(review_ids[!kept], collapse = ", "), " pooled no sample ",
            "(inclusion = ", inclusion, "), so they are left out of reviews", call. = FALSE)

  samples <- data.frame(sample_id = paste0("s", seq_len(n)), paper_id = paper_ids,
                        relation = "simulated", year = year, estimate = y, se = s,
                        method = paper_method, truth = truth,
                        pooled_in = vapply(pooled, function(ids) {
                          if (length(ids)) paste(ids, collapse = ";") else NA_character_
                        }, character(1)),
                        stringsAsFactors = FALSE)
  # Additions to the package's sheet: the SE tercile within the program (the
  # moderator for the strata), the tercile of the base SE (the rank of a
  # sample's SE within its year; with constant n the two are the same), the
  # true effect of the published study and the studies conducted per
  # published sample.
  thirds <- function(v) {
    cuts <- stats::quantile(v, c(1, 2) / 3, names = FALSE)
    c("low", "mid", "high")[1L + (v > cuts[1L]) + (v > cuts[2L])]
  }
  samples$se_tercile <- thirds(s)
  samples$se_base_tercile <- thirds(u)
  samples$theta <- theta
  samples$attempts <- attempts
  reviews <- data.frame(review_id = review_ids[kept], relation = rep("simulated", sum(kept)),
                        year = as.numeric(review_years[kept]), cutoff_year = unname(cutoffs[kept]),
                        estimate = unname(pools[kept, "estimate"]), se = unname(pools[kept, "se"]),
                        tau = unname(pools[kept, "tau"]), k = k[kept],
                        model = rep("random", sum(kept)), stringsAsFactors = FALSE)
  list(samples = samples, reviews = reviews)
}

# What the process implies for one year (numerical integration over the base
# SE): the probability that a conducted study is published, the mean published
# estimate, its inverse-variance weighted mean at the true tau, and the mean
# true effect of the published studies (E[theta - mu | y, s] is
# tau^2 / (s^2 + tau^2) * (y - mu)).
published_truth <- function(mu, pub_weight, se_factor, tau = true_tau, se = se_range) {
  sg <- function(u) sqrt((u * se_factor)^2 + tau^2)
  a <- function(u) (z_crit * u * se_factor - mu) / sg(u)
  p <- function(u) 1 - (1 - pub_weight) * stats::pnorm(a(u))
  m <- function(u) mu * p(u) + (1 - pub_weight) * sg(u) * stats::dnorm(a(u))
  v <- function(u) 1 / sg(u)^2
  int <- function(h) stats::integrate(h, se[1L], se[2L], rel.tol = 1e-10)$value / diff(se)
  c(rate = int(p), mean = int(m) / int(p),
    pooled = int(function(u) m(u) * v(u)) / int(function(u) p(u) * v(u)),
    theta = mu + int(function(u) tau^2 / sg(u)^2 * (m(u) - mu * p(u))) / int(p))
}

truth_by_year <- function(cell, years = sim_years) {
  f <- (1 + cell$n_growth)^(-(years - cell$anchor) / 2)
  out <- t(vapply(f, function(x) published_truth(cell$mu, cell$pub_weight, x), numeric(4)))
  data.frame(year = years, se_factor = f, out)
}

# ---- One program -----------------------------------------------------------------

levels3 <- c("low", "mid", "high")

# Mean CRPS gain, precision-only expectation and number of samples of the two
# successive review pairs within the strata of `key` (a stratum per
# sample_id). It uses the per-sample gains of qtp_progress() and the
# predictive SDs of qtp_reviews(); nothing is scored again. With the moderator
# given to qtp_progress(by = ) as key it returns the values of
# progress$strata (generator_checks(), check 7).
pair_strata <- function(progress, fit, key, review_ids) {
  gains <- progress$gains
  class(gains) <- "data.frame"
  rows <- fit$rows
  row_key <- paste(rows$review_id, rows$sample_id)
  out <- numeric()
  for (p in 1:2) {
    a <- review_ids[p]
    b <- review_ids[p + 1L]
    g <- gains[gains$block == "reviews" & gains$review_a == a & gains$review_b == b, , drop = FALSE]
    expected <- (rows$pred_sd[match(paste(a, g$sample_id), row_key)] -
                   rows$pred_sd[match(paste(b, g$sample_id), row_key)]) / sqrt(pi)
    value <- unname(key[g$sample_id])
    for (v in levels3) {
      i <- which(value == v)
      out <- c(out, stats::setNames(
        c(if (length(i)) mean(g$crps_gain[i]) else NA_real_,
          if (length(i)) mean(expected[i]) else NA_real_, length(i)),
        paste0(c("g", "e", "n"), p, p + 1L, "_", v)))
    }
  }
  out
}

quantity_names <- c(
  # primary tests and their log-score versions (0/1)
  "stab12", "stab23", "rev1", "rev2", "rev3", "rel",
  "stablog12", "stablog23", "revlog1", "revlog2", "revlog3", "rel_log",
  # change test and conditional gain test (0/1), and the change itself
  "change12", "change23", "cond12", "cond23", "changeval12", "changeval23",
  # gains of the pairs and of the relation
  "n12", "n23", "gain12", "gain23", "expgain12", "expgain23", "excess12", "excess23",
  "nullmean12", "nullmean23", "rel_gain", "rel_expgain",
  # reviews against the reference
  "skill1", "skill2", "skill3", "expskill1", "expskill2", "expskill3",
  # calibration over scored rows
  "skill", "expected_skill", "cov95", "z2",
  # qtp_decompose(fit, "program"): CRPS parts and their precision-only expectations
  "dec_total", "dec_analysis", "dec_selection", "dec_recency",
  "exp_total", "exp_analysis", "exp_selection", "exp_recency",
  # strata by SE tercile (qtp_progress(by = )): gain, precision-only expectation and samples
  "sg12_low", "sg12_mid", "sg12_high", "sg23_low", "sg23_mid", "sg23_high",
  "se12_low", "se12_mid", "se12_high", "se23_low", "se23_mid", "se23_high",
  "sn12_low", "sn12_mid", "sn12_high", "sn23_low", "sn23_mid", "sn23_high",
  # strata by the tercile of the base SE (pair_strata()): the same three
  "bg12_low", "bg12_mid", "bg12_high", "bg23_low", "bg23_mid", "bg23_high",
  "be12_low", "be12_mid", "be12_high", "be23_low", "be23_mid", "be23_high",
  "bn12_low", "bn12_mid", "bn12_high", "bn23_low", "bn23_mid", "bn23_high",
  # the simulated literature
  "est1", "est2", "est3", "tau_hat", "pubmean", "pubmean_early", "pubmean_late",
  "pubtheta", "pubtheta_early", "pubtheta_late",
  "mean_se", "sig_share", "attempts", "cor_y_se", "cor_y_n", "cor_se_year",
  # bookkeeping
  "issues")

one_program <- function(replication, cell, base_seed, draws, review_ids, alpha) {
  started <- proc.time()[["elapsed"]]
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed_of(base_seed, cell$cell, replication))
  # Warnings of the generator and of the three package calls are kept (not
  # suppressed) and counted by kind in the cell file.
  warned <- character()
  withCallingHandlers({
    sim <- simulate_published(mu = cell$mu, pub_weight = cell$pub_weight,
                              n_growth = cell$n_growth, anchor = cell$anchor)
    fit <- qtp_reviews(sim$samples, sim$reviews, moderators = "se_tercile")
    progress <- qtp_progress(fit, by = "se_tercile", draws = draws)
    dec <- qtp_decompose(fit, "program")
  }, warning = function(w) {
    warned <<- c(warned, conditionMessage(w))
    invokeRestart("muffleWarning")
  })

  pairs <- progress$pairs[progress$pairs$block == "reviews", , drop = FALSE]
  pair <- function(a, b, column) {
    i <- which(pairs$review_a == review_ids[a] & pairs$review_b == review_ids[b])
    if (length(i) == 1L) pairs[[column]][i] else NA_real_
  }
  reviews <- progress$reviews
  review <- function(a, column) {
    i <- match(review_ids[a], reviews$review_id)
    if (is.na(i)) NA_real_ else reviews[[column]][i]
  }
  relations <- progress$relations
  reject <- function(p) as.numeric(p < alpha)
  part <- function(component, column) {
    i <- which(dec$component == component)
    if (length(i) == 1L) dec[[column]][i] else NA_real_
  }
  strata <- progress$strata
  stratum <- function(a, b, value, column) {
    i <- which(strata$block == "reviews" & strata$review_a == review_ids[a] &
                 strata$review_b == review_ids[b] & strata$stratum == value)
    if (length(i) == 1L) as.numeric(strata[[column]][i]) else NA_real_
  }
  stratum_n <- function(a, b, value) {
    n <- stratum(a, b, value, "n")
    if (is.na(n)) 0 else n
  }
  rows <- fit$rows
  inc <- rows$included
  x <- sim$samples
  mean_or_na <- function(v) if (length(v)) mean(v) else NA_real_
  strata_values <- function(a, b, column) vapply(levels3, function(v) stratum(a, b, v, column), 0)
  base <- pair_strata(progress, fit, stats::setNames(x$se_base_tercile, x$sample_id), review_ids)
  names(base) <- paste0("b", names(base))

  out <- c(
    stab12 = reject(pair(1, 2, "p_stable_crps")), stab23 = reject(pair(2, 3, "p_stable_crps")),
    rev1 = reject(review(1, "p_stable_crps")), rev2 = reject(review(2, "p_stable_crps")),
    rev3 = reject(review(3, "p_stable_crps")), rel = reject(relations$p_stable_crps[1L]),
    stablog12 = reject(pair(1, 2, "p_stable_log")), stablog23 = reject(pair(2, 3, "p_stable_log")),
    revlog1 = reject(review(1, "p_stable_log")), revlog2 = reject(review(2, "p_stable_log")),
    revlog3 = reject(review(3, "p_stable_log")), rel_log = reject(relations$p_stable_log[1L]),
    change12 = reject(pair(1, 2, "change_p")), change23 = reject(pair(2, 3, "change_p")),
    cond12 = reject(pair(1, 2, "crps_gain_p")), cond23 = reject(pair(2, 3, "crps_gain_p")),
    changeval12 = pair(1, 2, "change"), changeval23 = pair(2, 3, "change"),
    n12 = pair(1, 2, "n"), n23 = pair(2, 3, "n"),
    gain12 = pair(1, 2, "crps_gain"), gain23 = pair(2, 3, "crps_gain"),
    expgain12 = pair(1, 2, "expected_crps_gain"), expgain23 = pair(2, 3, "expected_crps_gain"),
    excess12 = pair(1, 2, "excess_crps_gain"), excess23 = pair(2, 3, "excess_crps_gain"),
    nullmean12 = pair(1, 2, "null_mean_crps"), nullmean23 = pair(2, 3, "null_mean_crps"),
    rel_gain = relations$crps_gain[1L], rel_expgain = relations$expected_crps_gain[1L],
    skill1 = review(1, "skill_crps"), skill2 = review(2, "skill_crps"),
    skill3 = review(3, "skill_crps"), expskill1 = review(1, "expected_skill_crps"),
    expskill2 = review(2, "expected_skill_crps"), expskill3 = review(3, "expected_skill_crps"),
    skill = mean(rows$skill_crps[inc], na.rm = TRUE),
    expected_skill = mean(rows$expected_skill_crps[inc], na.rm = TRUE),
    cov95 = mean(rows$covered_95[inc], na.rm = TRUE), z2 = mean(rows$z[inc]^2, na.rm = TRUE),
    dec_total = part("total", "crps"), dec_analysis = part("analysis", "crps"),
    dec_selection = part("selection", "crps"), dec_recency = part("recency", "crps"),
    exp_total = part("total", "expected_crps"), exp_analysis = part("analysis", "expected_crps"),
    exp_selection = part("selection", "expected_crps"),
    exp_recency = part("recency", "expected_crps"),
    stats::setNames(strata_values(1, 2, "crps_gain"), paste0("sg12_", levels3)),
    stats::setNames(strata_values(2, 3, "crps_gain"), paste0("sg23_", levels3)),
    stats::setNames(strata_values(1, 2, "expected_crps_gain"), paste0("se12_", levels3)),
    stats::setNames(strata_values(2, 3, "expected_crps_gain"), paste0("se23_", levels3)),
    stats::setNames(vapply(levels3, function(v) stratum_n(1, 2, v), 0), paste0("sn12_", levels3)),
    stats::setNames(vapply(levels3, function(v) stratum_n(2, 3, v), 0), paste0("sn23_", levels3)),
    base,
    est1 = sim$reviews$estimate[match(review_ids[1L], sim$reviews$review_id)],
    est2 = sim$reviews$estimate[match(review_ids[2L], sim$reviews$review_id)],
    est3 = sim$reviews$estimate[match(review_ids[3L], sim$reviews$review_id)],
    tau_hat = unname(fit$tau_gen[1L]), pubmean = mean(x$estimate),
    pubmean_early = mean_or_na(x$estimate[x$year <= 2007]),
    pubmean_late = mean_or_na(x$estimate[x$year >= 2022]),
    pubtheta = mean(x$theta), pubtheta_early = mean_or_na(x$theta[x$year <= 2007]),
    pubtheta_late = mean_or_na(x$theta[x$year >= 2022]),
    mean_se = mean(x$se), sig_share = mean(x$estimate / x$se >= z_crit),
    attempts = mean(x$attempts),
    cor_y_se = stats::cor(x$estimate, x$se), cor_y_n = stats::cor(x$estimate, 1 / x$se^2),
    cor_se_year = stats::cor(x$se, x$year),
    issues = length(fit$issues))
  out <- out[quantity_names]
  attr(out, "warnings") <- warned
  attr(out, "seconds") <- proc.time()[["elapsed"]] - started
  out
}

# A program that fails returns NAs and its error message, so that one failure
# does not stop a cell. Failures are counted and stored.
safe_program <- function(replication, ...) {
  tryCatch(one_program(replication, ...), error = function(e) {
    structure(rep(NA_real_, length(quantity_names)), names = quantity_names,
              error = conditionMessage(e), seconds = NA_real_)
  })
}

# ---- Summaries ---------------------------------------------------------------------

# Per-program quantities derived from the stored ones: rates over the tests of a
# program (so that their Monte Carlo SE is clustered by program) and excesses.
# A rate over several tests is missing for a program in which one of its tests
# is missing, so that its n counts the programs with every test.
derive <- function(results) {
  row_mean <- function(columns) rowMeans(results[, columns, drop = FALSE])
  extra <- cbind(
    stab_pairs = row_mean(c("stab12", "stab23")),
    stab_reviews = row_mean(c("rev1", "rev2", "rev3")),
    stab_relation = results[, "rel"],
    stablog_pairs = row_mean(c("stablog12", "stablog23")),
    stablog_reviews = row_mean(c("revlog1", "revlog2", "revlog3")),
    stablog_relation = results[, "rel_log"],
    change_pairs = row_mean(c("change12", "change23")),
    cond_pairs = row_mean(c("cond12", "cond23")),
    rel_excess = results[, "rel_gain"] - results[, "rel_expgain"],
    dec_excess_total = results[, "dec_total"] - results[, "exp_total"],
    dec_excess_recency = results[, "dec_recency"] - results[, "exp_recency"],
    est_change13 = results[, "est3"] - results[, "est1"],
    pubmean_change = results[, "pubmean_late"] - results[, "pubmean_early"],
    pubtheta_change = results[, "pubtheta_late"] - results[, "pubtheta_early"])
  for (kind in c("s", "b")) for (p in c("12", "23")) for (v in levels3) {
    extra <- cbind(extra, results[, paste0(kind, "g", p, "_", v)] -
                     results[, paste0(kind, "e", p, "_", v)])
    colnames(extra)[ncol(extra)] <- paste0(kind, "x", p, "_", v)
  }
  cbind(extra, results)
}

# Mean, Monte Carlo SE (SD / sqrt(n)) and n of every column; then the shares of
# the decomposition, as ratios of cell means with delta-method SEs.
summarise_cell <- function(results) {
  x <- derive(results)
  n <- colSums(!is.na(x))
  mean <- colMeans(x, na.rm = TRUE)
  mean[n == 0L] <- NA_real_
  sd <- apply(x, 2L, stats::sd, na.rm = TRUE)
  out <- data.frame(metric = colnames(x), mean = unname(mean), mcse = unname(sd / sqrt(n)),
                    n = unname(n), stringsAsFactors = FALSE)
  ok <- stats::complete.cases(results[, c("dec_total", "dec_analysis", "dec_selection",
                                          "dec_recency"), drop = FALSE])
  total <- results[ok, "dec_total"]
  shares <- lapply(c("analysis", "selection", "recency"), function(part) {
    v <- results[ok, paste0("dec_", part)]
    if (length(v) < 2L) return(data.frame(metric = paste0("share_", part), mean = NA_real_,
                                          mcse = NA_real_, n = length(v)))
    ratio <- mean(v) / mean(total)
    data.frame(metric = paste0("share_", part), mean = ratio,
               mcse = stats::sd(v - ratio * total) / (sqrt(length(v)) * abs(mean(total))),
               n = length(v), stringsAsFactors = FALSE)
  })
  rbind(out, do.call(rbind, shares))
}

# ---- Generator checks (protocol.md, section 3.7) -------------------------------------

generator_checks <- function(base_seed, programs, mode) {
  lines <- c(paste0("mode = ", mode), "SIM-012 generator checks (protocol.md, section 3.7)",
             sprintf("check seed %d; %d programs per cell for checks 2, 3, 5 and 6; criterion 4 MC SE",
                     base_seed - 1L, programs), "")
  failed <- character()
  say <- function(ok, text) {
    lines <<- c(lines, paste0(if (ok) "ok    " else "FAIL  ", text))
    if (!ok) failed <<- c(failed, text)
  }
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")

  # 1. With selection and growth off, the copy is the package generator.
  for (case in list(list(seed = base_seed - 11L, mu = .30), list(seed = base_seed - 12L, mu = .30),
                    list(seed = base_seed - 13L, mu = .30), list(seed = base_seed - 14L, mu = .10))) {
    set.seed(case$seed)
    a <- qtp_simulate_reviews(mu = case$mu)
    set.seed(case$seed)
    b <- simulate_published(mu = case$mu)
    say(identical(a$samples, b$samples[names(a$samples)]) && identical(a$reviews, b$reviews),
        sprintf("check 1: copy identical to qtp_simulate_reviews(mu = %.2f), seed %d",
                case$mu, case$seed))
  }

  # 2, 3, 5 and 6. Batches of generated samples against the process.
  set.seed(base_seed - 1L)
  within <- function(estimate, expected, se) abs(estimate - expected) <= 4 * se
  for (i in seq_len(nrow(cells))) {
    cell <- cells[i, ]
    x <- do.call(rbind, lapply(seq_len(programs), function(j)
      simulate_published(mu = cell$mu, pub_weight = cell$pub_weight, n_growth = cell$n_growth,
                         anchor = cell$anchor)$samples[c("year", "estimate", "se", "theta",
                                                         "attempts")]))
    n <- nrow(x)
    # 5. Precision: every published SE lies in the year's range, the base
    # range times (1 + g)^(-(year - anchor) / 2) (exact; first and redrawn
    # studies). Without selection the base SE is uniform, so its mean is the
    # middle of the range (within 4 MC SE).
    f <- (1 + cell$n_growth)^(-(x$year - cell$anchor) / 2)
    ratio <- x$se / f
    say(all(ratio >= se_range[1L] - 1e-12 & ratio <= se_range[2L] + 1e-12) &&
          (cell$pub_weight < 1 ||
             abs(mean(ratio) - mean(se_range)) <= 4 * diff(se_range) / sqrt(12 * n)),
        sprintf(paste0("check 5: cell %d (%s): every SE / year factor within [%.2f, %.2f] ",
                       "(observed %.4f to %.4f; mean %.4f)"), cell$cell, cell$label,
                se_range[1L], se_range[2L], min(ratio), max(ratio), mean(ratio)))
    if (cell$pub_weight == 1) {
      z <- (x$estimate - cell$mu) / sqrt(x$se^2 + true_tau^2)
      r_se <- stats::cor(z, x$se)
      r_year <- stats::cor(z, x$year)
      say(within(mean(z), 0, 1 / sqrt(n)) && within(mean(z^2), 1, sqrt(2 / n)) &&
            within(r_se, 0, 1 / sqrt(n)) && within(r_year, 0, 1 / sqrt(n)) &&
            all(x$attempts == 1L),
          sprintf(paste0("check 2: cell %d (%s), %d samples: mean z %.4f, mean z^2 %.4f, ",
                         "cor(z, SE) %.4f, cor(z, year) %.4f; every study published"),
                  cell$cell, cell$label, n, mean(z), mean(z^2), r_se, r_year))
    } else {
      truth <- truth_by_year(cell)
      for (span in list(2000:2007, 2022:2030)) {
        v <- x$estimate[x$year %in% span]
        expected <- mean(truth$mean[truth$year %in% span])
        say(within(mean(v), expected, stats::sd(v) / sqrt(length(v))),
            sprintf(paste0("check 3: cell %d (%s), years %d-%d: mean published estimate %.4f, ",
                           "expected %.4f (MC SE %.4f)"), cell$cell, cell$label, min(span),
                    max(span), mean(v), expected, stats::sd(v) / sqrt(length(v))))
        # 6. The mean true effect of the published studies.
        v <- x$theta[x$year %in% span]
        expected <- mean(truth$theta[truth$year %in% span])
        say(within(mean(v), expected, stats::sd(v) / sqrt(length(v))),
            sprintf(paste0("check 6: cell %d (%s), years %d-%d: mean true effect of published ",
                           "studies %.4f, expected %.4f (MC SE %.4f)"), cell$cell, cell$label,
                    min(span), max(span), mean(v), expected, stats::sd(v) / sqrt(length(v))))
      }
      expected <- mean(1 / truth$rate)
      say(within(mean(x$attempts), expected, stats::sd(x$attempts) / sqrt(n)),
          sprintf(paste0("check 3: cell %d (%s): studies per published sample %.4f, ",
                         "expected %.4f (MC SE %.4f)"), cell$cell, cell$label, mean(x$attempts),
                  expected, stats::sd(x$attempts) / sqrt(n)))
    }
  }

  # 4. Without selection the analysis is location invariant: one program at
  # mu = .30 and at mu = .10 under the same seed, for each cell without
  # selection (1, 2 and 11). Every quantity that is computed without random
  # draws must be the same. The null draws have the same distribution, but
  # not always the same values: the package takes one more normal draw per
  # chunk when the residual null variance of a review (0 in exact arithmetic)
  # is positive by rounding error, and the shift changes the rounding. So the
  # draw-dependent quantities (the rejection indicators and the mean of the
  # null draws) are reported, not required.
  drawn <- c("stab12", "stab23", "rev1", "rev2", "rev3", "rel", "stablog12", "stablog23",
             "revlog1", "revlog2", "revlog3", "rel_log", "nullmean12", "nullmean23")
  shift_free <- setdiff(quantity_names, c(drawn, "est1", "est2", "est3", "pubmean",
                                          "pubmean_early", "pubmean_late", "pubtheta",
                                          "pubtheta_early", "pubtheta_late", "sig_share"))
  unselected <- cells$cell[cells$pub_weight == 1]
  for (j in seq_along(unselected)) {
    shifted <- lapply(c(.30, .10), function(mu) {
      cell <- cells[cells$cell == unselected[j], ]
      cell$mu <- mu
      cell$cell <- 0L
      one_program(j, cell, base_seed - 20L, draws, review_ids, alpha)
    })
    gap <- max(abs(shifted[[1L]][shift_free] - shifted[[2L]][shift_free]), na.rm = TRUE)
    same_draws <- isTRUE(all.equal(unname(shifted[[1L]][drawn]), unname(shifted[[2L]][drawn]),
                                   tolerance = 1e-9))
    say(gap <= 1e-9 &&
          identical(is.na(shifted[[1L]][shift_free]), is.na(shifted[[2L]][shift_free])) &&
          abs((shifted[[1L]][["est1"]] - shifted[[2L]][["est1"]]) - .20) <= 1e-9,
        sprintf(paste0("check 4: one program of cell %d at mu = .30 and .10, same seed: largest ",
                       "difference in %d draw-free, shift-free quantities %.2g; review estimates ",
                       "differ by .20 (the null draws were %s)"),
                unselected[j], length(shift_free), gap,
                if (same_draws) "the same" else "other draws of the same distribution"))
  }

  # 7. pair_strata() reproduces the strata of qtp_progress(by = ) when it is
  # given the same moderator: one program of cell 6.
  cell <- cells[cells$cell == 6L, ]
  set.seed(base_seed - 16L)
  sim <- simulate_published(mu = cell$mu, pub_weight = cell$pub_weight, n_growth = cell$n_growth,
                            anchor = cell$anchor)
  fit <- suppressWarnings(qtp_reviews(sim$samples, sim$reviews, moderators = "se_tercile"))
  progress <- qtp_progress(fit, by = "se_tercile", draws = 0L)
  own <- pair_strata(progress, fit, stats::setNames(sim$samples$se_tercile, sim$samples$sample_id),
                     review_ids)
  strata <- progress$strata[progress$strata$block == "reviews", , drop = FALSE]
  gap <- 0
  rows_found <- 0L
  for (p in 1:2) for (v in levels3) {
    i <- which(strata$review_a == review_ids[p] & strata$review_b == review_ids[p + 1L] &
                 strata$stratum == v)
    name <- paste0(c("g", "e", "n"), p, p + 1L, "_", v)
    if (length(i) == 1L) {
      rows_found <- rows_found + 1L
      gap <- max(gap, abs(own[name] - c(strata$crps_gain[i], strata$expected_crps_gain[i],
                                        strata$n[i])))
    } else if (own[[name[3L]]] != 0) gap <- Inf
  }
  say(rows_found == nrow(strata) && rows_found > 0L && gap <= 1e-12,
      sprintf(paste0("check 7: pair_strata() equals progress$strata for the SE tercile in %d ",
                     "strata (gain, expectation and n; largest difference %.2g)"), rows_found, gap))
  list(lines = lines, failed = failed)
}

# ---- Running ------------------------------------------------------------------------

parse_args <- function(args) {
  out <- list(repo = NULL, out = NULL, mode = NULL, cores = NULL, cells = NULL, stage = "1")
  for (a in args) {
    m <- regmatches(a, regexec("^--([a-z]+)=(.*)$", a))[[1L]]
    if (length(m) != 3L || !m[2L] %in% names(out))
      stop("Unknown argument: ", a, usage, call. = FALSE)
    out[[m[2L]]] <- m[3L]
  }
  if (is.null(out$repo) || is.null(out$out) || is.null(out$mode))
    stop("--repo, --out and --mode are required", usage, call. = FALSE)
  if (!out$mode %in% names(design)) stop("--mode must be pilot or full", usage, call. = FALSE)
  if (!out$stage %in% c("1", "2")) stop("--stage must be 1 or 2", usage, call. = FALSE)
  out$stage <- as.integer(out$stage)
  out$cores <- if (is.null(out$cores)) c(full = 10L, pilot = 2L)[[out$mode]] else
    suppressWarnings(as.integer(out$cores))
  if (is.na(out$cores) || out$cores < 1L) stop("--cores must be a positive whole number", call. = FALSE)
  out$cores <- max(1L, min(out$cores, parallel::detectCores(), na.rm = TRUE))
  out$cells_given <- !is.null(out$cells)
  out$cells <- if (is.null(out$cells)) cells$cell else
    suppressWarnings(as.integer(strsplit(out$cells, ",", fixed = TRUE)[[1L]]))
  if (anyNA(out$cells) || !all(out$cells %in% cells$cell) || anyDuplicated(out$cells))
    stop("--cells must list distinct cells among ", paste(range(cells$cell), collapse = " to "),
         call. = FALSE)
  out
}

load_package <- function(repo) {
  suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE))
  invisible(TRUE)
}

git_field <- function(repo, args) {
  out <- tryCatch(suppressWarnings(system2("git", c("--no-optional-locks", "-C", shQuote(repo), args),
                                           stdout = TRUE, stderr = FALSE)),
                  error = function(e) character())
  if (!length(out) || !is.null(attr(out, "status"))) NA_character_ else paste(out, collapse = "\n")
}

# md5 of bytes (through a file under --out when this R cannot hash bytes directly).
md5_raw <- function(bytes, out) {
  if ("bytes" %in% names(formals(tools::md5sum)))
    return(unname(tools::md5sum(bytes = bytes)))
  f <- file.path(out, sprintf("md5-%d.part", Sys.getpid()))
  on.exit(unlink(f), add = TRUE)
  writeBin(bytes, f)
  unname(tools::md5sum(f))
}

md5_file <- function(f) if (file.exists(f)) unname(tools::md5sum(f)) else NA_character_

sha256_file <- function(f) {
  if (!file.exists(f) || !exists("sha256sum", envir = asNamespace("tools"), inherits = FALSE))
    return(NA_character_)
  unname(get("sha256sum", envir = asNamespace("tools"))(f))
}

# Fingerprint of the package code that is loaded: the md5 of the md5s of every
# file of R/ and of NAMESPACE. The commit can change without the code changing.
code_fingerprint <- function(repo, out) {
  files <- c(sort(list.files(file.path(repo, "R"), pattern = "[.][Rr]$", full.names = TRUE)),
             file.path(repo, "NAMESPACE"))
  md5_raw(charToRaw(paste(basename(files), unname(tools::md5sum(files)), collapse = "\n")), out)
}

# Fingerprint of the per-program numbers of a cell: the same for the same code
# and seeds, whatever the cores, the time or the order of the cells.
results_fingerprint <- function(results, out) {
  md5_raw(c(charToRaw(paste(colnames(results), collapse = ",")),
            writeBin(as.vector(results), raw())), out)
}

# What a worker does first: load the package and report the fingerprint of the
# source it loaded.
worker_setup <- function(repo, out) {
  load_package(repo)
  code_fingerprint(repo, out)
}

script_md5 <- function() {
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1L && file.exists(f)) unname(tools::md5sum(f)) else NA_character_
}

# What a cell file must share with the present run to count as finished.
signature_of <- function(mode, stage, cell, version, code) {
  cfg <- stage_config(mode, stage)
  paste(mode, stage, cell$cell, cell$label, cell$mu, cell$pub_weight, cell$n_growth, cell$anchor,
        cfg$programs, cfg$base_seed, draws, alpha, version, code$package, code$script, sep = "|")
}

cell_path <- function(out, cell, stage = 1L) {
  file.path(out, sprintf("%scell-%02d.rds", if (stage == 2L) "stage2-" else "", cell))
}

run_cell <- function(cell, cfg, cl) {
  replications <- seq_len(cfg$programs)
  programs <- if (is.null(cl)) {
    lapply(replications, safe_program, cell = cell, base_seed = cfg$base_seed, draws = draws,
           review_ids = review_ids, alpha = alpha)
  } else {
    parallel::parLapplyLB(cl, replications, safe_program, cell = cell,
                          base_seed = cfg$base_seed, draws = draws, review_ids = review_ids,
                          alpha = alpha, chunk.size = 4L)
  }
  results <- matrix(unlist(lapply(programs, function(x) unname(x[quantity_names]))),
                    length(programs), length(quantity_names), byrow = TRUE,
                    dimnames = list(NULL, quantity_names))
  errors <- lapply(programs, attr, "error")
  failed <- which(!vapply(errors, is.null, logical(1)))
  # Warnings by kind: numbers and quoted IDs are masked so that messages group.
  mask <- function(text) gsub("'[^']*'", "'<id>'", gsub("[0-9]+([.][0-9]+)?", "<n>", text))
  kinds <- lapply(programs, function(x) {
    w <- attr(x, "warnings")
    if (length(w)) unique(mask(unlist(strsplit(w, "\n", fixed = TRUE))))
  })
  list(results = results,
       errors = data.frame(replication = failed, message = as.character(unlist(errors[failed])),
                           stringsAsFactors = FALSE),
       warnings = sort(table(as.character(unlist(kinds))), decreasing = TRUE),
       warned_programs = sum(lengths(kinds) > 0L),
       program_seconds = vapply(programs, function(x) {
         s <- attr(x, "seconds")
         if (is.null(s)) NA_real_ else as.numeric(s)
       }, 0))
}

# One row per cell file: the design, the truth the design implies, and every
# metric with its Monte Carlo SE and n. No run time, so that the same code and
# seeds give the same file.
cells_table <- function(files, stage1_md5 = NULL) {
  rows <- lapply(files, function(f) {
    x <- readRDS(f)
    s <- x$summary
    values <- c(stats::setNames(s$mean, s$metric), stats::setNames(s$mcse, paste0(s$metric, "_mcse")),
                stats::setNames(s$n, paste0(s$metric, "_n")))
    values <- values[c(rbind(s$metric, paste0(s$metric, "_mcse"), paste0(s$metric, "_n")))]
    truth <- x$truth
    at <- function(year, column) truth[[column]][truth$year == year]
    head <- data.frame(mode = x$mode, stage = x$stage, cell = x$cell$cell, label = x$cell$label,
                       role = x$cell$role, tier = x$cell$tier, mu = x$cell$mu, tau = true_tau,
                       pub_weight = x$cell$pub_weight, n_growth = x$cell$n_growth,
                       anchor = x$cell$anchor, programs = nrow(x$results),
                       failed = nrow(x$errors), warned_programs = x$warned_programs,
                       warning_kinds = length(x$warnings), draws = x$draws, alpha = x$alpha,
                       base_seed = x$base_seed, package_version = x$version,
                       package_fingerprint = x$code$package, run_md5 = x$code$script,
                       true_se_low_2000 = se_range[1L] * at(2000, "se_factor"),
                       true_se_high_2000 = se_range[2L] * at(2000, "se_factor"),
                       true_se_low_2030 = se_range[1L] * at(2030, "se_factor"),
                       true_se_high_2030 = se_range[2L] * at(2030, "se_factor"),
                       true_pub_rate_2000 = at(2000, "rate"), true_pub_rate_2030 = at(2030, "rate"),
                       true_pub_mean_2000 = at(2000, "mean"), true_pub_mean_2030 = at(2030, "mean"),
                       true_pub_pooled_2000 = at(2000, "pooled"),
                       true_pub_pooled_2030 = at(2030, "pooled"),
                       true_pub_theta_2000 = at(2000, "theta"),
                       true_pub_theta_2030 = at(2030, "theta"), stringsAsFactors = FALSE)
    if (!is.null(stage1_md5)) head$stage1_md5 <- stage1_md5
    cbind(head, as.data.frame(as.list(values)))
  })
  table <- do.call(rbind, rows)
  table[order(table$cell), , drop = FALSE]
}

# Written under another name and renamed, so that a file with this name is complete.
write_csv_whole <- function(table, file) {
  temporary <- paste0(file, ".part")
  utils::write.csv(table, temporary, row.names = FALSE)
  unlink(file)
  file.rename(temporary, file)
}

finished_files <- function(out, stage) {
  f <- cell_path(out, cells$cell, stage)
  f[file.exists(f)]
}

write_manifest <- function(out, mode, repo, version, commit, dirty, code_state, code, workers) {
  cfg <- design[[mode]]
  line <- function(...) paste0(...)
  info <- lapply(c(finished_files(out, 1L), finished_files(out, 2L)), function(f)
    c(readRDS(f), list(file = f)))
  cell_lines <- unlist(lapply(info, function(x) {
    c(sprintf(paste0("  stage %d cell %2d %-19s %5d programs, %3d failed, %3d with a warning ",
                     "(%d kinds), %7.1f s on %2d cores, %.2f s per program; %s to %s"),
              x$stage, x$cell$cell, x$cell$label, nrow(x$results), nrow(x$errors),
              x$warned_programs, length(x$warnings), x$seconds, x$cores,
              mean(x$program_seconds, na.rm = TRUE), x$started, x$finished),
      sprintf("      results md5 %s; %s sha256 %s", x$results_md5, basename(x$file),
              sha256_file(x$file)),
      if (nrow(x$errors)) sprintf("      error (replication %d): %s", utils::head(x$errors$replication, 3L),
                                  utils::head(x$errors$message, 3L)),
      if (length(x$warnings)) sprintf("      warning kind (%d programs): %s",
                                      as.integer(utils::head(x$warnings, 5L)),
                                      names(utils::head(x$warnings, 5L))))
  }))
  timing <- do.call(rbind, lapply(info, function(x)
    data.frame(mode = x$mode, stage = x$stage, cell = x$cell$cell, label = x$cell$label,
               programs = nrow(x$results), cores = x$cores, cell_seconds = x$seconds,
               seconds_per_program = mean(x$program_seconds, na.rm = TRUE),
               slowest_program_seconds = max(x$program_seconds, na.rm = TRUE),
               started = x$started, finished = x$finished, stringsAsFactors = FALSE)))
  if (!is.null(timing)) write_csv_whole(timing, file.path(out, "timing.csv"))
  n1 <- length(finished_files(out, 1L))
  n2 <- length(finished_files(out, 2L))
  hashes <- function(name) {
    f <- file.path(out, name)
    if (file.exists(f)) line(name, ": md5 ", md5_file(f), "; sha256 ", sha256_file(f)) else
      line(name, ": not written")
  }
  started <- if (length(info)) min(vapply(info, `[[`, "", "started")) else NA_character_
  finished <- if (length(info)) max(vapply(info, `[[`, "", "finished")) else NA_character_
  text <- c(
    line("mode = ", mode),
    "test = SIM-012 (protocol.md)",
    line("stage 1 cells finished = ", n1, " of ", nrow(cells),
         if (file.exists(file.path(out, "cells.csv"))) " (cells.csv written)" else
           " (cells.csv not written)"),
    line("stage 2 cells finished = ", n2,
         if (file.exists(file.path(out, "stage2.csv"))) " (stage2.csv written)" else
           " (stage2.csv not written)"),
    line("first cell started = ", started),
    line("last cell finished = ", finished),
    line("programs per cell = ", cfg$programs, " (stage 1), ", cfg$stage2_programs, " (stage 2)"),
    line("null draws per program = ", draws),
    line("seed scheme = set.seed(base + 100000 * cell + replication), Mersenne-Twister, ",
         "Inversion, Rejection; base = ", cfg$base_seed, " (stage 1), ", cfg$stage2_base_seed,
         " (stage 2); generator checks use base - 1, base - 11 to base - 14 and base - 16 to ",
         "base - 19 of stage 1"),
    line("R = ", R.version.string),
    line("platform = ", R.version$platform),
    line("package = qtpR ", version, " (the protocol names ", expected_code$version, ")"),
    line("repo = ", repo),
    line("git commit (this invocation) = ", commit),
    line("git working tree (this invocation) = ", dirty),
    line("git state of R/, NAMESPACE and DESCRIPTION (this invocation) = ", code_state),
    line("git commit(s) recorded in the cell files = ",
         paste(unique(vapply(info, function(x) paste0(x$commit, " (", x$dirty, ")"), "")),
               collapse = "; ")),
    line("package code fingerprint (md5 over R/ and NAMESPACE) = ", code$package,
         " (the protocol names ", expected_code$fingerprint, ")"),
    line("fingerprint of the source each worker loaded (this invocation) = ", workers),
    line("run.R md5 = ", code$script),
    hashes("cells.csv"), hashes("stage2.csv"),
    "cells:", cell_lines,
    "invocations (oldest first):", paste0("  ", readLines(file.path(out, "invocations.txt"))))
  writeLines(text, file.path(out, "manifest.txt"))
}

main <- function() {
  args <- parse_args(commandArgs(trailingOnly = TRUE))
  mode <- args$mode
  stage <- args$stage
  cfg <- stage_config(mode, stage)
  repo <- normalizePath(args$repo, winslash = "/", mustWork = TRUE)
  # Nothing is written to the package source: the output folder is refused
  # before it is created if it lies inside it (compared without case, as
  # Windows paths are).
  inside <- function(path) startsWith(tolower(paste0(sub("/+$", "", path), "/")),
                                      tolower(paste0(sub("/+$", "", repo), "/")))
  if (inside(normalizePath(args$out, winslash = "/", mustWork = FALSE)))
    stop("--out must not lie inside the package source", call. = FALSE)
  dir.create(args$out, recursive = TRUE, showWarnings = FALSE)
  out <- normalizePath(args$out, winslash = "/", mustWork = TRUE)
  if (inside(out)) stop("--out must not lie inside the package source", call. = FALSE)
  invocation <- list(started = format(Sys.time(), "%Y-%m-%d %H:%M:%S"), ran = integer(),
                     skipped = integer())
  load_package(repo)
  version <- unname(read.dcf(file.path(repo, "DESCRIPTION"))[1L, "Version"])
  commit <- git_field(repo, c("rev-parse", "HEAD"))
  status <- git_field(repo, c("status", "--porcelain"))
  dirty <- if (is.na(commit)) "unknown (git not available)" else
    if (is.na(status) || !nzchar(status)) "clean" else "modified"
  code_status <- git_field(repo, c("status", "--porcelain", "--", "R", "NAMESPACE", "DESCRIPTION"))
  code_state <- if (is.na(commit)) "unknown (git not available)" else
    if (is.na(code_status) || !nzchar(code_status)) "clean" else "modified"
  code <- list(package = code_fingerprint(repo, out), script = script_md5())
  cat(sprintf("SIM-012, mode = %s, stage %d: %d programs per cell, %d null draws; %d cores\n", mode,
              stage, cfg$programs, draws, args$cores))
  cat(sprintf("qtpR %s, commit %s (%s), code fingerprint %s\nOutput: %s\n", version, commit,
              dirty, code$package, out))

  # The package code must be the code the protocol names. A full run stops
  # otherwise; a pilot says so and goes on.
  pin <- c(if (!identical(version, expected_code$version))
             sprintf("the package version is %s, the protocol names %s", version, expected_code$version),
           if (!identical(code$package, expected_code$fingerprint))
             sprintf("the code fingerprint is %s, the protocol names %s", code$package,
                     expected_code$fingerprint),
           if (identical(code_state, "modified"))
             "git reports modified files under R/, NAMESPACE or DESCRIPTION")
  if (length(pin)) {
    text <- paste0("The package code is not the code protocol.md names: ",
                   paste(pin, collapse = "; "), ".")
    if (mode == "full")
      stop(text, " No program was run. To run on other code, change the protocol first (a ",
           "recorded deviation), then expected_code in run.R.", call. = FALSE)
    cat("NOTE (pilot):", text, "\n")
  }

  # Existing cell files must belong to this design.
  for (s in 1:2) for (f in finished_files(out, s)) {
    x <- readRDS(f)
    if (!identical(x$signature, signature_of(mode, s, cells[cells$cell == x$cell$cell, ], version, code)))
      stop("The cell file ", f, " was made with another mode, design, run.R or package code (",
           x$signature, "). Use an empty output folder.", call. = FALSE)
  }

  cells_csv <- file.path(out, "cells.csv")
  stage2_csv <- file.path(out, "stage2.csv")
  if (stage == 1L) {
    wanted <- args$cells
    todo <- wanted[!file.exists(cell_path(out, wanted, 1L))]
    # A cells.csv of an earlier, complete state must not outlive that state.
    if (length(todo) || length(finished_files(out, 1L)) < nrow(cells)) unlink(cells_csv)
  } else {
    if (!file.exists(cells_csv) || length(finished_files(out, 1L)) < nrow(cells))
      stop("Stage 2 needs the finished stage 1 in --out (all cells and cells.csv).", call. = FALSE)
    first <- utils::read.csv(cells_csv, stringsAsFactors = FALSE)
    if (!all(first$mode == mode) || !identical(sort(as.integer(first$cell)), cells$cell))
      stop("The cells.csv in --out is not that of a ", mode, " run of this design.", call. = FALSE)
    # cells.csv must be the table of the cell files (it decides the cells of stage 2).
    again <- file.path(out, "cells-check.csv")
    write_csv_whole(cells_table(finished_files(out, 1L)), again)
    same_table <- identical(md5_file(again), md5_file(cells_csv))
    unlink(again)
    if (!same_table)
      stop("The cells.csv in --out is not the table of the cell files in --out. Rerun stage 1 ",
           "(it skips finished cells and writes cells.csv again).", call. = FALSE)
    if (mode == "full") {
      flagged <- stage2_cells(first)
      if (args$cells_given && !all(args$cells %in% flagged))
        stop("--cells names cells that the rule does not send to stage 2. The rule sends: ",
             if (length(flagged)) paste(flagged, collapse = ", ") else "none", call. = FALSE)
      cat("Stage 2 cells by the rule of protocol.md, section 7:",
          if (length(flagged)) paste(flagged, collapse = ", ") else "none", "\n")
    } else {
      if (!args$cells_given)
        stop("In pilot mode, stage 2 runs the cells named with --cells (the rule is not ",
             "applied to pilot rates).", call. = FALSE)
      flagged <- sort(args$cells)
    }
    stray <- setdiff(cells$cell[file.exists(cell_path(out, cells$cell, 2L))], flagged)
    if (length(stray))
      stop("Stage 2 files exist for cell(s) ", paste(stray, collapse = ", "),
           ", which are not cells of stage 2. Use the output folder of this run only.", call. = FALSE)
    wanted <- if (args$cells_given) args$cells else flagged
    todo <- wanted[!file.exists(cell_path(out, wanted, 2L))]
    if (length(todo) || !all(file.exists(cell_path(out, flagged, 2L))) || !length(flagged))
      unlink(stage2_csv)
  }
  invocation$skipped <- setdiff(wanted, todo)
  if (length(invocation$skipped))
    cat("Finished cells skipped:", paste(invocation$skipped, collapse = ", "), "\n")

  workers <- "no worker was started"
  if (length(todo)) {
    if (stage == 1L) {
      checks <- generator_checks(cfg$base_seed, design[[mode]]$check_programs, mode)
      writeLines(checks$lines, file.path(out, "checks.txt"))
      cat(checks$lines[-1L], sep = "\n")
      if (length(checks$failed))
        stop(length(checks$failed), " generator check(s) failed; no program was run. See ",
             file.path(out, "checks.txt"), call. = FALSE)
    } else {
      cat("Stage 2 runs no generator checks: the cell files of stage 1 were made with the same\n",
          "run.R and package code (checked above), and stage 1 passed them (checks.txt).\n", sep = "")
    }
    cl <- NULL
    workers <- code$package
    if (args$cores > 1L) {
      cl <- parallel::makePSOCKcluster(args$cores)
      on.exit(parallel::stopCluster(cl), add = TRUE)
      parallel::clusterExport(cl, c("one_program", "simulate_published", "sim_pool", "seed_of",
                                    "pair_strata", "quantity_names", "levels3", "z_crit",
                                    "load_package", "code_fingerprint", "md5_raw"),
                              envir = globalenv())
      loaded <- unlist(parallel::clusterCall(cl, worker_setup, repo, out))
      workers <- paste(unique(loaded), collapse = ", ")
      # Every worker must have loaded the source the master loaded.
      if (!all(loaded == code$package))
        stop("A worker loaded package code with another fingerprint (", workers, ") than the ",
             "master (", code$package, "). The source changed during start-up. No program was run.",
             call. = FALSE)
    }
    for (i in todo) {
      cell <- cells[cells$cell == i, ]
      started <- Sys.time()
      run <- run_cell(cell, cfg, cl)
      finished <- Sys.time()
      result <- c(list(mode = mode, stage = stage, cell = cell,
                       signature = signature_of(mode, stage, cell, version, code),
                       base_seed = cfg$base_seed, draws = draws, alpha = alpha,
                       version = version, commit = commit, dirty = dirty, code = code,
                       workers = workers, cores = args$cores,
                       started = format(started, "%Y-%m-%d %H:%M:%S"),
                       finished = format(finished, "%Y-%m-%d %H:%M:%S"),
                       seconds = as.numeric(difftime(finished, started, units = "secs")),
                       truth = truth_by_year(cell), summary = summarise_cell(run$results),
                       results_md5 = results_fingerprint(run$results, out)), run)
      temporary <- paste0(cell_path(out, i, stage), ".part")
      saveRDS(result, temporary)
      file.rename(temporary, cell_path(out, i, stage))
      invocation$ran <- c(invocation$ran, i)
      cat(sprintf(paste0("cell %2d %-19s done: %d programs, %d failed, %d with a warning (%d kinds), ",
                         "%.0f s (%.2f s per program)\n"),
                  i, cell$label, cfg$programs, nrow(run$errors), run$warned_programs,
                  length(run$warnings), result$seconds, mean(run$program_seconds, na.rm = TRUE)))
      if (nrow(run$errors))
        cat(sprintf("        error (replication %d): %s\n", utils::head(run$errors$replication, 3L),
                    utils::head(run$errors$message, 3L)), sep = "")
      if (length(run$warnings))
        cat(sprintf("        warning kind (%d programs): %s\n", as.integer(utils::head(run$warnings, 5L)),
                    names(utils::head(run$warnings, 5L))), sep = "")
      # The pilot builds these lines too, to exercise the code, but does not show
      # results: a pilot is for the code and its timing only.
      shown <- result$summary[match(primary, result$summary$metric), ]
      shown <- sprintf("        %s %.5f (%.5f)\n", shown$metric, shown$mean, shown$mcse)
      if (mode == "full") cat(shown, sep = "")
    }
  }

  if (stage == 1L) {
    files <- finished_files(out, 1L)
    if (length(files) == nrow(cells)) {
      write_csv_whole(cells_table(files), cells_csv)
      cat("All cells are finished: cells.csv written\n")
    } else {
      cat(length(files), "of", nrow(cells), "cells are finished: cells.csv not written\n")
    }
  } else if (!length(flagged)) {
    cat("No cell goes to stage 2: stage 2 is not needed and stage2.csv is not written.\n")
  } else if (all(file.exists(cell_path(out, flagged, 2L)))) {
    write_csv_whole(cells_table(cell_path(out, flagged, 2L), stage1_md5 = md5_file(cells_csv)),
                    stage2_csv)
    cat("All cells of stage 2 are finished: stage2.csv written\n")
  } else {
    cat(sum(file.exists(cell_path(out, flagged, 2L))), "of", length(flagged),
        "cells of stage 2 are finished: stage2.csv not written\n")
  }
  invocation$finished <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  listed <- function(v) if (length(v)) paste(v, collapse = ",") else "none"
  cat(sprintf(paste0("mode = %s; stage %d; %s to %s; cores %d; cells run %s; cells skipped as ",
                     "finished %s; commit %s (%s)\n"),
              mode, stage, invocation$started, invocation$finished, args$cores,
              listed(invocation$ran), listed(invocation$skipped), commit, dirty),
      file = file.path(out, "invocations.txt"), append = TRUE)
  write_manifest(out, mode, repo, version, commit, dirty, code_state, code, workers)
  writeLines(c(paste0("mode = ", mode), utils::capture.output(print(utils::sessionInfo()))),
             file.path(out, "sessionInfo.txt"))
  # What the rule says about stage 2, once stage 1 is complete. The pilot
  # builds the line too, to exercise the code, but does not show it: the rule
  # is not applied to pilot rates. verdict.R applies the same rule and is the
  # authority.
  if (stage == 1L && file.exists(cells_csv)) {
    next_stage <- tryCatch(stage2_cells(utils::read.csv(cells_csv, stringsAsFactors = FALSE)),
                           error = function(e) conditionMessage(e))
    next_stage <- if (is.character(next_stage))
      paste0("The cells of stage 2 cannot be found (", next_stage, "): run verdict.R.\n") else
        if (length(next_stage))
          paste0("By the rule of protocol.md, section 7, stage 2 is needed for cell(s) ",
                 paste(next_stage, collapse = ", "), ": run verdict.R to confirm, then the same ",
                 "command with --stage=2, then verdict.R again.\n") else
            "By the rule of protocol.md, section 7, no cell goes to stage 2: run verdict.R.\n"
    if (mode == "full") cat(next_stage)
  }
  invisible(TRUE)
}

# crosscheck.R sources this file for the generator and the seeds only.
if (!isTRUE(getOption("sim012.source_only"))) main()
