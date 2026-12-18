# Simulation check of the study-level checkpoint functions. Reproduces tables
# A (size under a stable effect) and B (power and diagnostic patterns) of the
# specification's simulation check with the package's own functions
# (qtp_simulate_reviews(), qtp_reviews(), qtp_progress(), qtp_decompose()) and
# compares every cell with the published value.
#
# Run from the package root:
#
#   Rscript tools/review-simulation.R [output_folder] [scenario ...]
#
# output_folder (default: a new temporary folder) receives one <scenario>.rds
# per scenario (the per-program results and the settings), summary.txt (means
# and Monte Carlo SEs of every quantity) and comparison.csv (published value,
# package value, MC SE and z for every table cell). Naming scenarios runs only
# those; the names are those of `scenarios` below.
#
# Programs run on 10 workers (fewer on machines with fewer cores; set the
# environment variable QTP_SIM_WORKERS to change it): forked with
# parallel::mclapply() where forking is available, otherwise on a PSOCK
# cluster with parallel::parLapply(). Each scenario has its own seed: on a
# cluster it is set with parallel::clusterSetRNGStream(), which gives every
# worker its own L'Ecuyer-CMRG stream; with forking, mclapply() derives the
# same kind of streams from it. Results are therefore reproducible for a given
# number of workers and backend. A program takes about 1 s with 1,000 draws;
# the 3,600 programs take about 10 minutes on 10 workers. For a quick trial,
# set QTP_SIM_PROGRAMS to run that many programs per scenario instead.
#
# Settings follow the specification: 3 papers per year from 2000 to 2030, one
# sample each, SE ~ U(.05, .15), tau = .10, mu = .30; reviews in 2008, 2015
# and 2022 with cutoff year - 1, each paper included with probability .8;
# qtp_reviews() defaults (published commitments unless stated, tau =
# "relation", paper_cor = "estimate", holdout "after_cutoff", cumulative
# reference); qtp_progress(draws = 1000). The clustered scenarios use
# tau = sqrt(.0098), as the specification's prototype did.

draws <- 1000L
review_ids <- c("R2008", "R2015", "R2022")

scenarios <- list(
  stable = list(table = "A", args = list(), commitment = "published", programs = 400L,
                seed = 101L, label = "Stable"),
  stable_recomputed = list(table = "A", args = list(), commitment = "recomputed",
                           programs = 400L, seed = 102L, label = "Stable, recomputed"),
  clustered = list(table = "A", args = list(papers_per_year = 1, per_paper = 3,
                                            tau = sqrt(.0098), paper_cor = .5),
                   commitment = "published", programs = 400L, seed = 103L,
                   label = "Clustered: 3 samples per paper, paper_cor .5"),
  clustered_recomputed = list(table = "A", args = list(papers_per_year = 1, per_paper = 3,
                                                       tau = sqrt(.0098), paper_cor = .5),
                              commitment = "recomputed", programs = 400L, seed = 104L,
                              label = "Clustered, recomputed"),
  smallk = list(table = "A", args = list(papers_per_year = 1), commitment = "published",
                programs = 400L, seed = 105L, label = "Small k: 1 paper per year"),
  outlier = list(table = "A", args = list(exclusion = "outlier"), commitment = "published",
                 programs = 400L, seed = 106L, label = "Selective (outlier) exclusion"),
  drift05 = list(table = "B", args = list(drift = -.005), commitment = "published",
                 programs = 300L, seed = 107L, label = "Drift -.005/yr"),
  drift10 = list(table = "B", args = list(drift = -.01), commitment = "published",
                 programs = 300L, seed = 108L, label = "Drift -.01/yr"),
  clustdrift = list(table = "B", args = list(papers_per_year = 1, per_paper = 3,
                                             tau = sqrt(.0098), paper_cor = .5, drift = -.01),
                    commitment = "published", programs = 300L, seed = 109L,
                    label = "Clustered + drift -.01/yr"),
  method = list(table = "B", args = list(tau = .08, method_effect = -.12),
                commitment = "published", programs = 300L, seed = 110L,
                label = "Composition: new-method effect -.12")
)

# What each quantity of a program measures (1 = R2008, 2 = R2015, 3 = R2022).
quantities <- c(
  phi = "paper_cor estimate",
  n12 = "common samples, 1->2", n23 = "common samples, 2->3",
  stab12 = "p_stable_crps < .05, 1->2", stab23 = "p_stable_crps < .05, 2->3",
  stablog12 = "p_stable_log < .05, 1->2", stablog23 = "p_stable_log < .05, 2->3",
  change12 = "change_p < .05, 1->2", change23 = "change_p < .05, 2->3",
  cond12 = "conditional crps_gain_p < .05, 1->2",
  cond23 = "conditional crps_gain_p < .05, 2->3",
  excess12 = "excess CRPS gain, 1->2", excess23 = "excess CRPS gain, 2->3",
  nullgap12 = "null mean - expected CRPS gain, 1->2",
  nullgap23 = "null mean - expected CRPS gain, 2->3",
  rev1 = "$reviews p_stable_crps < .05, 1", rev2 = "$reviews p_stable_crps < .05, 2",
  rev3 = "$reviews p_stable_crps < .05, 3",
  revlog1 = "$reviews p_stable_log < .05, 1", revlog3 = "$reviews p_stable_log < .05, 3",
  naive1 = "|skill - expected| / clustered SE > 1.96, 1",
  naive3 = "|skill - expected| / clustered SE > 1.96, 3",
  pooled = "$relations p_stable_crps < .05", pooled_log = "$relations p_stable_log < .05",
  skill = "mean skill_crps vs cumulative", expected_skill = "mean expected_skill_crps",
  cov95 = "95% coverage", z2 = "mean z^2",
  dec_total = "decomposition: total (CRPS)", dec_analysis = "decomposition: analysis",
  dec_selection = "decomposition: selection", dec_recency = "decomposition: recency",
  exp_selection = "decomposition: expected selection",
  exp_recency = "decomposition: expected recency",
  gain12_old = "CRPS gain 1->2, old method", gain12_new = "CRPS gain 1->2, new method",
  gain23_old = "CRPS gain 2->3, old method", gain23_new = "CRPS gain 2->3, new method"
)

# Published values of tables A and B, by scenario and quantity, as printed (the
# number of decimals gives their rounding).
published <- list(
  stable = c(stab12 = ".050", stab23 = ".055", stablog12 = ".048", stablog23 = ".055",
             change12 = ".053", change23 = ".040", rev1 = ".055", rev2 = ".045",
             rev3 = ".035", pooled = ".045", cond12 = ".21", cond23 = ".13", naive1 = ".35",
             naive3 = ".12", cov95 = ".952", z2 = ".996", excess12 = "-.0002", phi = "0"),
  stable_recomputed = c(stab12 = ".068", stab23 = ".050", stablog12 = ".070",
                        stablog23 = ".048", change12 = ".048", change23 = ".038",
                        rev1 = ".060", rev2 = ".043", rev3 = ".055", pooled = ".068",
                        cond12 = ".20", cond23 = ".13", naive1 = ".36", naive3 = ".14",
                        cov95 = ".949", z2 = "1.008", excess12 = ".0001", phi = "0"),
  clustered = c(stab12 = ".058", stab23 = ".045", stablog12 = ".058", stablog23 = ".035",
                change12 = ".053", change23 = ".050", rev1 = ".043", rev2 = ".035",
                rev3 = ".040", pooled = ".045", cond12 = ".19", cond23 = ".10",
                naive1 = ".36", naive3 = ".13", cov95 = ".951", z2 = "1.006",
                excess12 = "-.0002", phi = ".475"),
  clustered_recomputed = c(stab12 = ".028", stab23 = ".045", stablog12 = ".035",
                           stablog23 = ".043", change12 = ".060", change23 = ".035",
                           rev1 = ".033", rev2 = ".045", rev3 = ".045", pooled = ".030",
                           cond12 = ".19", cond23 = ".11", naive1 = ".35", naive3 = ".14",
                           cov95 = ".949", z2 = "1.015", excess12 = "-.0004", phi = ".468"),
  smallk = c(stab12 = ".043", stab23 = ".048", stablog12 = ".040", stablog23 = ".053",
             change12 = ".043", change23 = ".063", rev1 = ".045", rev2 = ".033",
             rev3 = ".050", pooled = ".045", cond12 = ".20", cond23 = ".12", naive1 = ".35",
             naive3 = ".15", cov95 = ".949", z2 = "1.007", excess12 = "-.0011", phi = "0"),
  outlier = c(stab12 = ".090", stab23 = ".070", stablog12 = ".075", stablog23 = ".073",
              change12 = ".090", change23 = ".060", rev1 = ".068", rev2 = ".075",
              rev3 = ".075", pooled = ".078", cond12 = ".22", cond23 = ".11", naive1 = ".37",
              naive3 = ".14", cov95 = ".951", z2 = "1.006", excess12 = ".0001", phi = "0",
              dec_selection = "-.0006", exp_selection = "-.0003"),
  drift05 = c(stab12 = ".38", stab23 = ".47", change12 = ".10", change23 = ".15",
              rev1 = ".42", rev2 = ".50", rev3 = ".33", pooled = ".43", skill = "-.0073",
              expected_skill = "-.0008", dec_recency = "-.0071", cov95 = ".926",
              z2 = "1.21"),
  drift10 = c(stab12 = ".75", stab23 = ".88", change12 = ".18", change23 = ".36",
              rev1 = ".89", rev2 = ".94", rev3 = ".83", pooled = ".87", skill = "-.0225",
              expected_skill = "-.0010", dec_recency = "-.0223", cov95 = ".877",
              z2 = "1.64"),
  clustdrift = c(stab12 = ".44", stab23 = ".69", change12 = ".06", change23 = ".17",
                 rev1 = ".63", rev2 = ".78", rev3 = ".59", pooled = ".61", skill = "-.0219",
                 expected_skill = "-.0019", dec_recency = "-.0223", cov95 = ".889",
                 z2 = "1.58"),
  method = c(stab12 = ".23", stab23 = ".30", change12 = ".05", change23 = ".11",
             rev1 = ".22", rev2 = ".27", rev3 = ".23", pooled = ".27", skill = "-.0039",
             expected_skill = "-.0008", dec_recency = "-.0036", cov95 = ".936", z2 = "1.12",
             gain12_old = ".0000", gain12_new = ".0044", gain23_old = "-.0016",
             gain23_new = ".0048")
)

# Rejection indicators (0/1), whose published MC SE is binomial.
indicators <- c("stab12", "stab23", "stablog12", "stablog23", "change12", "change23",
                "cond12", "cond23", "rev1", "rev2", "rev3", "revlog1", "revlog3", "naive1",
                "naive3", "pooled", "pooled_log")

# One simulated program: simulate, fit, test, and summarise. Self-contained, so
# that cluster workers need only the package.
one_program <- function(i, args, commitment, draws, review_ids) {
  sim <- suppressWarnings(do.call(qtp_simulate_reviews, args))
  fit <- suppressWarnings(qtp_reviews(sim$samples, sim$reviews, commitment = commitment,
                                      moderators = "method"))
  progress <- qtp_progress(fit, by = "method", draws = draws)
  pairs <- progress$pairs[progress$pairs$block == "reviews", , drop = FALSE]
  pair <- function(a, b, column) {
    k <- which(pairs$review_a == review_ids[a] & pairs$review_b == review_ids[b])
    if (length(k) == 1L) pairs[[column]][k] else NA_real_
  }
  reviews <- progress$reviews
  review <- function(a, column) {
    k <- match(review_ids[a], reviews$review_id)
    if (is.na(k)) NA_real_ else reviews[[column]][k]
  }
  reject <- function(p) as.numeric(p < .05)
  relations <- progress$relations
  rows <- fit$rows
  inc <- rows$included
  dec <- qtp_decompose(fit, "program")
  part <- function(component, column) {
    k <- which(dec$component == component)
    if (length(k) == 1L) dec[[column]][k] else NA_real_
  }
  strata <- progress$strata
  stratum <- function(a, b, value) {
    k <- which(strata$block == "reviews" & strata$review_a == review_ids[a] &
                 strata$review_b == review_ids[b] & strata$stratum == value)
    if (length(k) == 1L) strata$crps_gain[k] else NA_real_
  }
  naive <- function(a) {
    as.numeric(abs((review(a, "skill_crps") - review(a, "expected_skill_crps")) /
                     review(a, "skill_crps_se")) > 1.96)
  }
  c(phi = unname(fit$paper_cor_used[1L]),
    n12 = pair(1, 2, "n"), n23 = pair(2, 3, "n"),
    stab12 = reject(pair(1, 2, "p_stable_crps")), stab23 = reject(pair(2, 3, "p_stable_crps")),
    stablog12 = reject(pair(1, 2, "p_stable_log")),
    stablog23 = reject(pair(2, 3, "p_stable_log")),
    change12 = reject(pair(1, 2, "change_p")), change23 = reject(pair(2, 3, "change_p")),
    cond12 = reject(pair(1, 2, "crps_gain_p")), cond23 = reject(pair(2, 3, "crps_gain_p")),
    excess12 = pair(1, 2, "excess_crps_gain"), excess23 = pair(2, 3, "excess_crps_gain"),
    nullgap12 = pair(1, 2, "null_mean_crps") - pair(1, 2, "expected_crps_gain"),
    nullgap23 = pair(2, 3, "null_mean_crps") - pair(2, 3, "expected_crps_gain"),
    rev1 = reject(review(1, "p_stable_crps")), rev2 = reject(review(2, "p_stable_crps")),
    rev3 = reject(review(3, "p_stable_crps")),
    revlog1 = reject(review(1, "p_stable_log")), revlog3 = reject(review(3, "p_stable_log")),
    naive1 = naive(1), naive3 = naive(3),
    pooled = reject(relations$p_stable_crps[1L]), pooled_log = reject(relations$p_stable_log[1L]),
    skill = mean(rows$skill_crps[inc], na.rm = TRUE),
    expected_skill = mean(rows$expected_skill_crps[inc], na.rm = TRUE),
    cov95 = mean(rows$covered_95[inc], na.rm = TRUE), z2 = mean(rows$z[inc]^2, na.rm = TRUE),
    dec_total = part("total", "crps"), dec_analysis = part("analysis", "crps"),
    dec_selection = part("selection", "crps"), dec_recency = part("recency", "crps"),
    exp_selection = part("selection", "expected_crps"),
    exp_recency = part("recency", "expected_crps"),
    gain12_old = stratum(1, 2, "old"), gain12_new = stratum(1, 2, "new"),
    gain23_old = stratum(2, 3, "old"), gain23_new = stratum(2, 3, "new"))
}

# A program that fails returns NAs and its error message, so one failure does
# not stop a scenario.
safe_program <- function(i, ...) {
  tryCatch(one_program(i, ...), error = function(e) {
    structure(rep(NA_real_, length(quantities)), names = names(quantities),
              error = conditionMessage(e))
  })
}

load_qtpR <- function(root) {
  description <- file.path(root, "DESCRIPTION")
  if (file.exists(description) && identical(unname(read.dcf(description)[, "Package"]), "qtpR")) {
    suppressMessages(pkgload::load_all(root, quiet = TRUE, export_all = FALSE, helpers = FALSE))
  } else {
    suppressPackageStartupMessages(library(qtpR))
  }
  invisible(TRUE)
}

run_scenario <- function(sc, cl, workers) {
  run <- function(i) safe_program(i, args = sc$args, commitment = sc$commitment, draws = draws,
                                  review_ids = review_ids)
  programs <- if (is.null(cl)) {
    RNGkind("L'Ecuyer-CMRG")
    set.seed(sc$seed)
    parallel::mclapply(seq_len(sc$programs), run, mc.cores = workers, mc.set.seed = TRUE)
  } else {
    parallel::clusterSetRNGStream(cl, sc$seed)
    parallel::parLapply(cl, seq_len(sc$programs), safe_program, args = sc$args,
                        commitment = sc$commitment, draws = draws, review_ids = review_ids)
  }
  lapply(programs, function(x) {
    if (inherits(x, "try-error")) x <- structure(rep(NA_real_, length(quantities)),
                                                 names = names(quantities), error = c(x))
    out <- unname(x[names(quantities)])
    attr(out, "error") <- attr(x, "error")
    out
  })
}

summarise <- function(results) {
  n <- colSums(!is.na(results))
  mean <- colMeans(results, na.rm = TRUE)
  sd <- apply(results, 2L, stats::sd, na.rm = TRUE)
  data.frame(quantity = colnames(results), mean = mean, mc_se = sd / sqrt(n), programs = n,
             row.names = NULL, stringsAsFactors = FALSE)
}

# Every published cell against the package value.
# * mc_se is the package's MC SE. For a rejection rate it is the binomial SE at
#   the published rate (the package's SE if it agrees; it is also defined when
#   the observed rate is 0).
# * z = difference / sqrt(mc_se^2 + r^2), where r^2 = unit^2 / 12 is the
#   rounding variance of the published value (unit = its last decimal place).
# * z_diff also adds the MC variance of the published value, as the difference
#   of two independent MC estimates of equal precision.
compare <- function(name, sc, summary) {
  printed <- published[[name]]
  spec <- as.numeric(printed)
  decimals <- nchar(sub("^-?[0-9]*[.]?", "", printed))
  unit <- ifelse(grepl(".", printed, fixed = TRUE), 10^-decimals, 0)
  k <- match(names(printed), summary$quantity)
  value <- summary$mean[k]
  rate <- names(printed) %in% indicators
  se <- summary$mc_se[k]
  se[rate] <- sqrt(spec[rate] * (1 - spec[rate]) / summary$programs[k][rate])
  diff <- value - spec
  ratio <- function(x, s) ifelse(s > 0, x / s, ifelse(abs(x) < 1e-12, 0, Inf))
  z <- ratio(diff, sqrt(se^2 + unit^2 / 12))
  z_diff <- ratio(diff, sqrt(2 * se^2 + unit^2 / 12))
  data.frame(table = sc$table, scenario = name, quantity = names(printed),
             cell = unname(quantities[names(printed)]), published = unname(printed),
             package = value, mc_se = se, z = z, z_diff = z_diff,
             flag = ifelse(abs(z_diff) > 3, "outside 3 SE of difference",
                           ifelse(abs(z) > 3, "outside 3 MC SE", "")),
             row.names = NULL, stringsAsFactors = FALSE)
}

main <- function() {
  args <- commandArgs(trailingOnly = TRUE)
  out <- if (length(args) && nzchar(args[1L])) args[1L] else tempfile("qtp-review-simulation-")
  run <- if (length(args) > 1L) args[-1L] else names(scenarios)
  unknown <- setdiff(run, names(scenarios))
  if (length(unknown))
    stop("Unknown scenario(s): ", paste(unknown, collapse = ", "), ". Choose from: ",
         paste(names(scenarios), collapse = ", "), call. = FALSE)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  trial <- Sys.getenv("QTP_SIM_PROGRAMS")
  if (nzchar(trial)) for (name in names(scenarios)) scenarios[[name]]$programs <- as.integer(trial)
  root <- normalizePath(".", winslash = "/")
  load_qtpR(root)
  workers <- as.integer(Sys.getenv("QTP_SIM_WORKERS", "10"))
  workers <- max(1L, min(workers, parallel::detectCores(), na.rm = TRUE))
  fork <- .Platform$OS.type != "windows" && workers > 1L
  cl <- NULL
  if (!fork) {
    cl <- parallel::makePSOCKcluster(workers)
    on.exit(parallel::stopCluster(cl), add = TRUE)
    parallel::clusterCall(cl, load_qtpR, root)
    parallel::clusterExport(cl, c("one_program", "quantities"), envir = globalenv())
  }
  cat("Output folder:", out, "\n")
  cat("Workers:", workers, if (fork) "(forked)" else "(PSOCK cluster)", "\n")
  log <- file.path(out, "summary.txt")
  cat(sprintf("qtpR review simulation, %s; %d draws per program, %d workers

",
              format(Sys.time()), draws, workers), file = log)
  comparison <- list()
  for (name in run) {
    sc <- scenarios[[name]]
    start <- Sys.time()
    programs <- run_scenario(sc, cl, workers)
    seconds <- as.numeric(difftime(Sys.time(), start, units = "secs"))
    errors <- unlist(lapply(programs, attr, "error"))
    results <- matrix(unlist(programs), length(programs), length(quantities), byrow = TRUE,
                      dimnames = list(NULL, names(quantities)))
    summary <- summarise(results)
    saveRDS(list(scenario = name, settings = sc, draws = draws, workers = workers,
                 backend = if (fork) "mclapply" else "parLapply", seconds = seconds,
                 errors = errors, results = results, summary = summary),
            file.path(out, paste0(name, ".rds")))
    text <- c(sprintf("%s (%s; table %s): %d programs, %s commitments, seed %d, %.1f min%s",
                      name, sc$label, sc$table, sc$programs, sc$commitment, sc$seed,
                      seconds / 60, if (length(errors))
                        sprintf(", %d failed: %s", length(errors), errors[1L]) else ""),
              utils::capture.output(print(data.frame(
                quantity = summary$quantity, mean = signif(summary$mean, 4),
                mc_se = signif(summary$mc_se, 2), programs = summary$programs),
                row.names = FALSE)), "")
    cat(text, sep = "\n")
    cat(text, sep = "\n", file = log, append = TRUE)
    comparison[[name]] <- compare(name, sc, summary)
  }
  comparison <- do.call(rbind, comparison)
  rownames(comparison) <- NULL
  utils::write.csv(comparison, file.path(out, "comparison.csv"), row.names = FALSE)
  shown <- comparison
  shown$package <- signif(shown$package, 4)
  shown$mc_se <- signif(shown$mc_se, 2)
  shown$z <- round(shown$z, 2)
  shown$z_diff <- round(shown$z_diff, 2)
  cat("Published values against the package\n")
  print(shown[c("table", "scenario", "cell", "published", "package", "mc_se", "z", "z_diff",
                "flag")], row.names = FALSE)
  flagged <- sum(nzchar(comparison$flag))
  cat(sprintf("\n%d of %d cells outside 3 MC SE (%d outside 3 SE of the difference)\n",
              flagged, nrow(comparison), sum(abs(comparison$z_diff) > 3)))
  invisible(comparison)
}

main()
