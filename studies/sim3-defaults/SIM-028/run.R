# SIM-028. Simulated review sheets are complete and error-free.
#
# Simulation of protocol.md (same folder). Written 2026-12-11, completed 2026-12-18 and
# repaired after two reviews on 2026-12-18 (protocol.md, "Changes after review").
# Perturbs the OUTPUT of the package generator qtp_simulate_reviews() and runs the
# package's own qtp_reviews(), qtp_progress() and qtp_decompose() on the perturbed
# sheets. Nothing of the package is reimplemented here.
#
#   Rscript run.R --repo=<package source> --out=<output folder> --mode=pilot|full
#                 [--cores=N] [--stage=1|2] [--cells=1,13,37:40]
#
# --cores  workers of a PSOCK cluster (default 2 for pilot, 10 for full; 1 runs
#          in this process).
# --stage  1 (default): every cell with its stage-1 number of programs.
#          2: extends the null cells that the decision rule leaves undecided after
#          stage 1 (and those that fail V3) to the stage-2 number of programs. The
#          cells are named by stage2_plan() of verdict.R, not by the caller.
# --cells  run only these cells of the stage (to rerun one cell alone). The csv
#          of a stage is written only when every cell of the stage has a file.
#
# verdict.R must lie next to this file: it holds the design (design_cells()) and
# the rule (stage2_plan()), so that there is one copy of each.
#
# Output, all under --out:
#   cells/<mode>-cell-NNN.rds         one file per finished cell, stage 1
#   cells/<mode>-cell-NNN-stage2.rds  the added programs of an extended cell
#   cells.csv         stage 1, one row per cell: factor levels, programs, every
#                     metric and its Monte Carlo SE (<metric>_mcse), and the md5 of
#                     run.R, of verdict.R and of the package code and the base seed.
#                     No timing: the file is byte-reproducible from the same seed.
#   cells-stage2.csv  stage 2, one row per extended cell, all its programs pooled
#   timing.csv, timing-stage2.csv      seconds per cell and per program
#   warnings.csv, warnings-stage2.csv  warnings raised in the programs of each cell
#   manifest.txt, sessionInfo.txt, progress.log, run-state.rds
#
# Identity. The md5 of this file, of verdict.R and of the package code, the base
# seed and the R version are part of every cell file's signature, of run-state.rds
# and of every row of the csv files. A resumed run and the stage-2 command stop if
# any of them differs from the present ones; verdict.R stops if the csv files were
# not made by the run.R and verdict.R that lie beside it.
#
# Read from --repo at run time: the package source through pkgload::load_all()
# (DESCRIPTION, NAMESPACE, R/*.R; no test helper, no data file), the same three
# again for an md5 fingerprint and the version. git is asked for the commit and
# whether the tree is clean (rev-parse, status, both with --no-optional-locks, so
# nothing is written). Nothing is written outside --out, and --out may not lie
# inside --repo.
#
# Seeds. RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection"); set.seed(base);
# the stream of cell j is parallel::nextRNGStream() applied j times; the state
# of replication i of that cell is parallel::nextRNGSubStream() applied i times
# to the cell's stream. base = 20261211 (full), 91120261 (pilot). Stage 2 runs
# the replications after the last one of stage 1, so nothing is redrawn. A
# replication does not depend on the worker, the order, the stage, or which
# other cells run.
#
# Sources copied or followed (repository at commit e0c31f2):
#   tools/review-simulation.R  settings (lines 28-34), the clustered arguments
#                              (lines 44-45), load_all() without helpers (line
#                              226), the calls and the extraction of pairs,
#                              reviews, relations and the decomposition
#                              (one_program(), lines 154-212), rejection as
#                              p < .05 (line 169).
#   R/accuracy.R cluster_se()  the clustered Monte Carlo SE (lines 121-130).
#   studies/sim2-validation    L'Ecuyer streams per cell (PROTOCOL-AMENDMENT.md,
#                              section 7); resumable cell files.

# ---------------------------------------------------------------- settings ---

SETTINGS <- list(
  id = "SIM-028",
  draws = 1000L,                    # null draws of qtp_progress(), as tools/review-simulation.R
  alpha = 0.05,                     # a rejection is p < alpha
  mu = 0.30,                        # generator default: mean true effect in the first year
  # Design points (protocol.md, section 3): arguments of qtp_simulate_reviews() besides drift.
  points = list(A = list(),
                B = list(papers_per_year = 1, per_paper = 3, tau = 0.30, paper_cor = 0.5)),
  # Pilot sizes. The full-run sizes are RULE$n1 and RULE$n2 of verdict.R.
  pilot = list(n1 = c(null = 3L, null_err = 3L, drift = 3L), n2 = 5L),
  base_seed = c(full = 20261211L, pilot = 91120261L),
  check_rows = 3L,                  # programs per cell that also fit the unperturbed sheets
  chunk = c(full = 10L, pilot = 2L) # programs per task sent to a worker
)

REVIEW_IDS <- c("R2008", "R2015", "R2022")

# The columns of a cell that go into the csv files, in this order.
DESIGN_COLUMNS <- c("cell", "hyp", "drift", "path", "name", "set", "point", "analysis",
                    "membership", "err", "kblank", "unit")

# ------------------------------------------------------------ perturbation ---

# pooled_in of n samples from the member lists (review IDs in sheet order,
# ";"-separated, NA for none), as the generator writes it.
join_members <- function(n, ids, members) {
  out <- rep(NA_character_, n)
  for (i in seq_along(ids)) {
    j <- members[[i]]
    out[j] <- ifelse(is.na(out[j]), ids[i], paste(out[j], ids[i], sep = ";"))
  }
  out
}

# Perturbs the sheets of one generated program as protocol.md, section 3,
# step 2, describes. Random numbers are always drawn, in a fixed order.
perturb <- function(sim, cell) {
  s <- sim$samples
  r <- sim$reviews
  nr <- nrow(r)
  ids <- r$review_id
  parts <- strsplit(ifelse(is.na(s$pooled_in), "", s$pooled_in), ";", fixed = TRUE)
  members <- lapply(ids, function(id) which(vapply(parts, function(x) id %in% x, logical(1))))
  shuffle <- function(x) x[sample.int(length(x))]

  u_fixed <- stats::runif(nr)
  u_drop <- stats::runif(nr)
  member_order <- lapply(members, shuffle)
  candidates <- lapply(seq_len(nr), function(i)
    setdiff(which(s$year <= r$cutoff_year[i]), members[[i]]))
  candidate_order <- lapply(candidates, shuffle)
  z <- stats::rnorm(nr)

  truth <- list(k = lengths(members), estimate = r$estimate, se = r$se, tau = r$tau)
  roundtrip <- identical(join_members(nrow(s), ids, members), s$pooled_in) &&
    identical(as.integer(r$k), lengths(members))

  # Analysis. fixed: fixed-effect pool of the true members, tau blank.
  fixed <- switch(cell$analysis, fixed = rep(TRUE, nr), fixed50 = u_fixed < .5, rep(FALSE, nr))
  drop <- switch(cell$analysis, drop100 = rep(TRUE, nr), drop50 = u_drop < .5, rep(FALSE, nr))
  for (i in which(fixed)) {
    w <- 1 / s$se[members[[i]]]^2
    r$estimate[i] <- sum(w * s$estimate[members[[i]]]) / sum(w)
    r$se[i] <- sqrt(1 / sum(w))
  }
  r$model[fixed] <- "fixed"
  r$tau[fixed | drop] <- NA_real_
  # ferand: a 1/s^2-weighted (bare-bones) mean entered as random-effects, with the SE and
  # tau that the Data table of ?qtp_reviews derives for it.
  if (cell$analysis == "ferand") for (i in seq_len(nr)) {
    j <- members[[i]]
    w <- 1 / s$se[j]^2
    centre <- sum(w * s$estimate[j]) / sum(w)
    spread <- sum(w * (s$estimate[j] - centre)^2) / sum(w)
    r$estimate[i] <- centre
    r$se[i] <- sqrt(spread / length(j))
    r$tau[i] <- sqrt(max(0, spread - length(j) / sum(w)))
  }
  # hkother: the DL estimate and tau with the Hartung-Knapp SE, entered as "other".
  if (cell$analysis == "hkother") for (i in seq_len(nr)) {
    j <- members[[i]]
    w <- 1 / (s$se[j]^2 + r$tau[i]^2)
    r$se[i] <- sqrt(sum(w * (s$estimate[j] - r$estimate[i])^2) / ((length(j) - 1L) * sum(w)))
  }
  # dlother: the DL values unchanged, entered as "other".
  if (cell$analysis %in% c("dlother", "hkother")) r$model[] <- "other"

  # Membership: unmark or mark floor(share * k + .5) samples per review.
  mem_type <- if (cell$membership == "full") "full" else substr(cell$membership, 1L, 3L)
  mem_pct <- if (mem_type == "full") 0L else as.integer(substring(cell$membership, 4L))
  count <- (mem_pct * lengths(members) + 50L) %/% 100L
  listed <- members
  if (mem_type == "rem")
    listed <- lapply(seq_len(nr), function(i)
      sort(setdiff(members[[i]], member_order[[i]][seq_len(count[i])])))
  if (mem_type == "add")
    listed <- lapply(seq_len(nr), function(i)
      sort(c(members[[i]],
             candidate_order[[i]][seq_len(min(count[i], length(candidate_order[[i]])))])))
  if (mem_type != "full") s$pooled_in <- join_members(nrow(s), ids, listed)

  if (cell$kblank) r$k <- NA_integer_
  if (cell$err > 0) r$estimate <- r$estimate + cell$err * r$se * z

  # The branch of published_commitment() that each review must take (R/reviews.R:1036-1055).
  m <- lengths(listed)
  stated_tau <- !is.na(r$tau)
  branch <- ifelse(r$model == "other", "other",
            ifelse(cell$kblank & m == 0L & (fixed | stated_tau), "k_unknown",
            ifelse(fixed, "fixed",
            ifelse(stated_tau, "published", ifelse(m > 0L, "backsolve", "as_stated")))))
  list(samples = s, reviews = r,
       info = list(members = members, listed = listed, fixed = fixed, drop = drop, truth = truth,
                   roundtrip = roundtrip, m = m, branch = branch))
}

# The tau_star_source values that each intended branch may give.
branch_sources <- list(
  other = "as stated (model other)",
  k_unknown = "as stated (k unknown)",
  fixed = "fixed",
  published = "published",
  backsolve = c("back-solved", "0 (SE below the members' fixed-effect SE)"),
  as_stated = "as stated (no tau, no members)")

# ------------------------------------------------------------- one program ---

quantity_names <- function() {
  three <- function(x) paste0(x, 1:3)
  c("n12", "n23", "stab12", "stab23", "stablog12", "stablog23", "change12", "change23",
    "cond12", "cond23", three("rev"), "rel", "changez12", "changez23", "stabz12", "stabz23",
    "ocor12", "ocor23", three("bias"), three("thetaz"), three("seu"), "udev", "pcor",
    "ybar", "slope", three("cover"), three("tauerr"),
    three("tauzero"), three("taustar"), three("taudl"),
    "dec_n", "dec_total", "dec_analysis", "dec_analysis_se", "dec_analysis_exp", "dec_selection",
    "dec_recency", "cov95", "z2rows", "tau_gen", "n_issues", "flag_partial", "flag_backsolved",
    "flag_small_se", "flag_discrepancy", "flag_no_members", "flag_as_stated",
    "truth_ok", "manip_ok", "rows_ok", "check_seconds", "seconds")
}

# Simulate, perturb, fit, test and summarise one program. Uses the current
# random-number state. Follows one_program() of tools/review-simulation.R.
# Warnings are not suppressed here: one_rep() records each one (warnings.csv). The
# issue warnings of qtp_reviews() are expected; their content is also in flag_*.
rep_core <- function(cell, settings, check_rows) {
  sim <- do.call(qtp_simulate_reviews, c(list(drift = cell$drift), settings$points[[cell$point]]))
  p <- perturb(sim, cell)
  info <- p$info
  fit <- qtp_reviews(p$samples, p$reviews)
  progress <- qtp_progress(fit, draws = settings$draws)
  # A program without members in the data cannot be decomposed (the rem100 paths). Anywhere
  # else an error of qtp_decompose() is an error of the program and is counted in n_error.
  dec <- if (cell$membership == "rem100") NULL else qtp_decompose(fit, "program")
  ids <- REVIEW_IDS
  reject <- function(x) as.numeric(x < settings$alpha)

  keep <- progress$pairs$block == "reviews"
  pairs <- progress$pairs[keep, , drop = FALSE]
  null_sd <- attr(progress, "null_sd")$pairs[keep, , drop = FALSE]
  pair <- function(a, b, column, from = pairs) {
    k <- which(pairs$review_a == ids[a] & pairs$review_b == ids[b])
    if (length(k) == 1L) from[[column]][k] else NA_real_
  }
  stabz <- function(a, b)
    (pair(a, b, "crps_gain") - pair(a, b, "null_mean_crps")) / pair(a, b, "crps", null_sd)
  tested <- progress$reviews
  review_p <- function(a) {
    k <- match(ids[a], tested$review_id)
    if (is.na(k)) NA_real_ else tested$p_stable_crps[k]
  }

  # Per review, in the order of ids: the sheet (sim, perturbed) and the fit.
  on_sheet <- match(ids, p$reviews$review_id)
  in_fit <- match(ids, fit$reviews$review_id)
  linear <- fit$linear[[1L]]$reviews
  null_var <- unname(vapply(ids, function(id) {
    v <- linear[[id]]$theta$var
    if (is.null(v)) NA_real_ else v
  }, numeric(1)))
  delta <- fit$reviews$estimate[in_fit]
  stated_se <- p$reviews$se[on_sheet]
  source <- fit$reviews$tau_star_source[in_fit]
  tau_star <- fit$reviews$tau_star[in_fit]
  tau_dl <- info$truth$tau[on_sheet]
  solved <- info$branch[on_sheet] == "backsolve"
  null_cell <- cell$drift == 0
  bias <- if (null_cell) delta - settings$mu else rep(NA_real_, 3L)

  part <- function(component, column) {
    if (is.null(dec)) return(NA_real_)
    k <- which(dec$component == component)
    if (length(k) == 1L) dec[[column]][k] else NA_real_
  }
  has <- function(text) as.numeric(any(grepl(text, fit$issues, fixed = TRUE)))
  rows <- fit$rows
  inc <- rows$included

  years <- sim$samples$year
  truth_ok <- isTRUE(all.equal(sim$samples$truth,
                               settings$mu + cell$drift * (years - min(years)), tolerance = 1e-12))
  manip_ok <- nrow(p$reviews) == 3L && !anyNA(in_fit) && info$roundtrip &&
    all(fit$reviews$members_in_data[in_fit] == info$m[on_sheet]) &&
    all(mapply(function(src, branch) src %in% branch_sources[[branch]], source,
               info$branch[on_sheet]))
  if (cell$analysis == "pub" && cell$membership == "full" && cell$err == 0 && !cell$kblank)
    manip_ok <- manip_ok && identical(p$samples, sim$samples) && identical(p$reviews, sim$reviews)
  rows_ok <- NA_real_
  check_seconds <- 0
  if (check_rows) {
    check_start <- proc.time()[["elapsed"]]
    fit0 <- qtp_reviews(sim$samples, sim$reviews)
    key <- c("review_id", "sample_id", "included", "estimate", "se", "tau")
    rows_ok <- as.numeric(identical(fit0$rows[key], rows[key]))
    check_seconds <- proc.time()[["elapsed"]] - check_start
  }

  out <- c(
    n12 = pair(1, 2, "n"), n23 = pair(2, 3, "n"),
    stab12 = reject(pair(1, 2, "p_stable_crps")), stab23 = reject(pair(2, 3, "p_stable_crps")),
    stablog12 = reject(pair(1, 2, "p_stable_log")), stablog23 = reject(pair(2, 3, "p_stable_log")),
    change12 = reject(pair(1, 2, "change_p")), change23 = reject(pair(2, 3, "change_p")),
    cond12 = reject(pair(1, 2, "crps_gain_p")), cond23 = reject(pair(2, 3, "crps_gain_p")),
    rev = reject(vapply(1:3, review_p, numeric(1))),
    rel = reject(progress$relations$p_stable_crps[1L]),
    changez12 = pair(1, 2, "change_z"), changez23 = pair(2, 3, "change_z"),
    stabz12 = stabz(1, 2), stabz23 = stabz(2, 3),
    ocor12 = pair(1, 2, "overlap_cor"), ocor23 = pair(2, 3, "overlap_cor"),
    bias = bias, thetaz = bias / sqrt(null_var),
    seu = stated_se / sqrt(null_var), udev = max(abs(null_var / stated_se^2 - 1)),
    pcor = unname(fit$paper_cor_used[1L]),
    ybar = mean(sim$samples$estimate - sim$samples$truth),
    slope = stats::cov(years, sim$samples$estimate) / stats::var(years),
    cover = info$m[on_sheet] / info$truth$k[on_sheet],
    tauerr = ifelse(solved, tau_star - tau_dl, NA_real_),
    tauzero = ifelse(solved, as.numeric(startsWith(source, "0 (SE below")), NA_real_),
    taustar = tau_star, taudl = tau_dl,
    dec_n = part("analysis", "n"), dec_total = part("total", "crps"),
    dec_analysis = part("analysis", "crps"), dec_analysis_se = part("analysis", "crps_se"),
    dec_analysis_exp = part("analysis", "expected_crps"),
    dec_selection = part("selection", "crps"), dec_recency = part("recency", "crps"),
    cov95 = mean(rows$covered_95[inc], na.rm = TRUE), z2rows = mean(rows$z[inc]^2, na.rm = TRUE),
    tau_gen = unname(fit$tau_gen[1L]), n_issues = length(fit$issues),
    flag_partial = has("Partial coverage"), flag_backsolved = has("tau was back-solved"),
    flag_small_se = has("smaller than the fixed-effect SE"),
    flag_discrepancy = has("differ from the random-effects pool"),
    flag_no_members = has("have no members in the data"),
    flag_as_stated = max(has("was used as stated"), has("use their SE as stated")),
    truth_ok = as.numeric(truth_ok), manip_ok = as.numeric(manip_ok), rows_ok = rows_ok,
    check_seconds = check_seconds, seconds = NA_real_)
  stopifnot(identical(names(out), quantity_names()))
  out
}

# One replication from its random-number state. An error gives NAs and the
# message, so one failure does not stop a cell (it is counted in n_error).
# `seconds` leaves out the time of the rows check (check_seconds), which only
# the first programs of a cell run. Every warning is recorded in the attribute
# "warnings" and muffled; recording draws no random number.
one_rep <- function(seed, cell, settings, check_rows) {
  start <- proc.time()[["elapsed"]]
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  assign(".Random.seed", seed, envir = globalenv())
  warned <- character()
  out <- tryCatch(withCallingHandlers(rep_core(cell, settings, check_rows), warning = function(w) {
    warned <<- c(warned, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error = function(e) {
    structure(stats::setNames(rep(NA_real_, length(quantity_names())), quantity_names()),
              error = conditionMessage(e))
  })
  check <- out[["check_seconds"]]
  out[["seconds"]] <- proc.time()[["elapsed"]] - start - if (is.na(check)) 0 else check
  attr(out, "warnings") <- warned
  out
}

run_chunk <- function(task, cell, settings) {
  lapply(seq_along(task$reps), function(j)
    one_rep(task$seeds[[j]], cell, settings, check_rows = task$reps[j] <= settings$check_rows))
}

# ------------------------------------------------------------------- seeds ---

stream_seed <- function(base_seed, cell_id) {
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(base_seed)
  s <- get(".Random.seed", envir = globalenv())
  for (j in seq_len(cell_id)) s <- parallel::nextRNGStream(s)
  s
}

rep_seeds <- function(stream, n) {
  out <- vector("list", n)
  s <- stream
  for (i in seq_len(n)) {
    s <- parallel::nextRNGSubStream(s)
    out[[i]] <- s
  }
  out
}

# --------------------------------------------------------------- summaries ---

# Mean and Monte Carlo SE (SD / sqrt(n)) of one quantity over programs.
mean_se <- function(x) {
  x <- x[!is.na(x)]
  n <- length(x)
  c(mean = if (n) mean(x) else NA_real_, mcse = if (n > 1L) stats::sd(x) / sqrt(n) else NA_real_,
    n = n)
}

# Mean over all non-missing entries of a programs x columns matrix, with the
# Monte Carlo SE clustered by program (the formula of the package's
# cluster_se(), R/accuracy.R:121-130).
pooled_se <- function(m) {
  m <- as.matrix(m)
  total <- rowSums(m, na.rm = TRUE)
  count <- rowSums(!is.na(m))
  keep <- count > 0
  total <- total[keep]
  count <- count[keep]
  n <- length(total)
  if (!n) return(c(mean = NA_real_, mcse = NA_real_, n = 0))
  r <- sum(total) / sum(count)
  c(mean = r, mcse = if (n > 1L) sqrt(n / (n - 1) * sum((total - r * count)^2)) / sum(count)
    else NA_real_, n = sum(count))
}

# One row of a csv file from the programs x quantities matrix of a cell. `err`
# is the cell's published-value error c.
summarise_cell <- function(results, err) {
  col <- function(names) results[, names, drop = FALSE]
  three <- function(x) paste0(x, 1:3)
  out <- list()
  put <- function(name, value, n = FALSE) {
    out[[name]] <<- value[["mean"]]
    out[[paste0(name, "_mcse")]] <<- value[["mcse"]]
    if (n) out[[paste0(name, "_n")]] <<- value[["n"]]
  }
  # Design effect of clustering by program: clustered variance / binomial variance.
  deff <- function(name) {
    r <- out[[name]]
    s <- out[[paste0(name, "_mcse")]]
    if (isTRUE(r > 0 && r < 1 && s > 0)) s^2 / (r * (1 - r) / out[[paste0(name, "_n")]]) else NA_real_
  }
  # Primary: rejection rates pooled over the two successive pairs.
  put("stab", pooled_se(col(c("stab12", "stab23"))), n = TRUE)
  out$stab_deff <- deff("stab")
  put("change", pooled_se(col(c("change12", "change23"))), n = TRUE)
  out$change_deff <- deff("change")
  # Secondary rates.
  for (q in c("stab12", "stab23", "change12", "change23")) put(q, mean_se(results[, q]))
  put("stablog", pooled_se(col(c("stablog12", "stablog23"))))
  put("rev", pooled_se(col(three("rev"))))
  put("rel", mean_se(results[, "rel"]))
  put("cond", pooled_se(col(c("cond12", "cond23"))))
  # Null-model diagnostics.
  put("change_z2", pooled_se(col(c("changez12", "changez23"))^2))
  put("stab_z2", pooled_se(col(c("stabz12", "stabz23"))^2))
  put("theta_z2", pooled_se(col(three("thetaz"))^2))
  for (q in three("bias")) put(q, mean_se(results[, q]))
  # The stated SE, and the published-value error c * SE, in units of the null SD sqrt(U) of
  # the checkpoint; the largest relative difference between U and the stated SE^2; paper_cor.
  put("se_u", pooled_se(col(three("seu"))))
  out$err_u <- err * out$se_u
  out$err_u_mcse <- err * out$se_u_mcse
  put("udev", mean_se(results[, "udev"]))
  put("pcor", mean_se(results[, "pcor"]))
  # Samples: mean of estimate - truth (0 in every cell) and the least-squares slope of the
  # estimates on the year (the cell's drift). Reported; not part of the decision rule.
  for (q in c("ybar", "slope")) put(q, mean_se(results[, q]))
  for (q in c("ocor12", "ocor23", "n12", "n23")) put(q, mean_se(results[, q]))
  put("coverage", pooled_se(col(three("cover"))))
  # tau_star accuracy (reviews whose blank tau was back-solved).
  put("tauerr_bias", pooled_se(col(three("tauerr"))), n = TRUE)
  rmse <- function(m) {
    ms <- pooled_se(m^2)
    root <- sqrt(ms[["mean"]])
    c(mean = root, mcse = if (isTRUE(root > 0)) ms[["mcse"]] / (2 * root) else NA_real_)
  }
  put("tauerr_rmse", rmse(col(three("tauerr"))))
  for (j in 1:3) {
    put(paste0("tauerr_bias", j), mean_se(results[, paste0("tauerr", j)]))
    put(paste0("tauerr_rmse", j), rmse(col(paste0("tauerr", j))))
  }
  put("tau_zero", pooled_se(col(three("tauzero"))))
  put("taustar", pooled_se(col(three("taustar"))))
  put("taudl", pooled_se(col(three("taudl"))))
  # Decomposition (program level).
  for (q in c("dec_total", "dec_analysis", "dec_analysis_exp", "dec_selection", "dec_recency"))
    put(q, mean_se(results[, q]))
  z <- results[, "dec_analysis"] / results[, "dec_analysis_se"]
  z[!is.finite(z)] <- NA_real_
  put("dec_analysis_z", mean_se(z))
  put("dec_analysis_sig", mean_se(as.numeric(abs(z) > 1.96)))
  put("dec_valid", mean_se(as.numeric(!is.na(results[, "dec_analysis"]))))
  # Scored rows, the relation's tau, issues, checks. Time goes to timing.csv (timing_row()).
  for (q in c("cov95", "z2rows", "tau_gen", "n_issues", "flag_partial", "flag_backsolved",
              "flag_small_se", "flag_discrepancy", "flag_no_members", "flag_as_stated",
              "truth_ok", "manip_ok", "rows_ok"))
    put(q, mean_se(results[, q]))
  as.data.frame(out, stringsAsFactors = FALSE)
}

# One row of a timing file: wall seconds of the cell and seconds per program.
timing_row <- function(results, cell_seconds) {
  out <- list(cell_seconds = cell_seconds)
  for (q in c("check_seconds", "seconds")) {
    v <- mean_se(results[, q])
    out[[q]] <- v[["mean"]]
    out[[paste0(q, "_mcse")]] <- v[["mcse"]]
  }
  as.data.frame(out)
}

# The warnings of a cell's programs (a data frame rep, message), summarised: one row per
# kind of message, with the number of programs that raised it and the number of times.
# The issue warnings of qtp_reviews() carry program-specific details and are counted
# as one kind; their content is in the flag_* columns. Any other warning is kept verbatim.
ISSUE_WARNING <- "qtp_reviews() found issue(s) to review (counted in the flag_* columns)"
warning_rows <- function(w) {
  if (is.null(w) || !nrow(w)) return(NULL)
  issue <- startsWith(w$message, "qtp_reviews() found ")
  message <- ifelse(issue, ISSUE_WARNING, gsub("[\r\n]+", " / ", w$message))
  kinds <- unique(message)
  data.frame(kind = ifelse(kinds == ISSUE_WARNING, "issue", "other"), message = kinds,
             programs = vapply(kinds, function(k) length(unique(w$rep[message == k])), integer(1)),
             count = vapply(kinds, function(k) sum(message == k), integer(1)),
             first_rep = vapply(kinds, function(k) min(w$rep[message == k]), integer(1)),
             row.names = NULL, stringsAsFactors = FALSE)
}

# ------------------------------------------------------------------ driver ---

USAGE <- paste0("Usage: Rscript run.R --repo=<package source> --out=<output folder> ",
                "--mode=pilot|full [--cores=N] [--stage=1|2] [--cells=1,13,37:40]")

parse_args <- function(args) {
  out <- list()
  for (a in args) {
    if (!grepl("^--[a-z]+=", a)) stop("Unknown argument: ", a, "\n", USAGE, call. = FALSE)
    out[[sub("^--([a-z]+)=.*$", "\\1", a)]] <- sub("^--[a-z]+=", "", a)
  }
  unknown <- setdiff(names(out), c("repo", "out", "mode", "cores", "cells", "stage"))
  if (length(unknown)) stop("Unknown option(s): ", paste(unknown, collapse = ", "), call. = FALSE)
  for (need in c("repo", "out", "mode"))
    if (is.null(out[[need]]) || !nzchar(out[[need]])) stop(USAGE, call. = FALSE)
  if (!out$mode %in% c("pilot", "full")) stop("--mode must be pilot or full", call. = FALSE)
  out$cores <- if (is.null(out$cores)) if (out$mode == "pilot") 2L else 10L else
    suppressWarnings(as.integer(out$cores))
  if (is.na(out$cores) || out$cores < 1L) stop("--cores must be a positive whole number", call. = FALSE)
  out$stage <- if (is.null(out$stage)) 1L else suppressWarnings(as.integer(out$stage))
  if (!out$stage %in% 1:2) stop("--stage must be 1 or 2", call. = FALSE)
  if (!is.null(out$cells)) {
    pieces <- strsplit(out$cells, ",", fixed = TRUE)[[1L]]
    out$cells <- unlist(lapply(pieces, function(x) {
      ends <- suppressWarnings(as.integer(strsplit(x, ":", fixed = TRUE)[[1L]]))
      if (anyNA(ends) || !length(ends) %in% 1:2) stop("Cannot read --cells=", out$cells, call. = FALSE)
      if (length(ends) == 2L) ends[1L]:ends[2L] else ends
    }))
  }
  out
}

# The folder of this script: where verdict.R lies. SIM028_DIR overrides it, for
# code that source()s this file.
script_dir <- function() {
  dir <- Sys.getenv("SIM028_DIR")
  if (nzchar(dir)) return(dir)
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(file_arg))
    return(dirname(gsub("~+~", " ", sub("^--file=", "", file_arg[1L]), fixed = TRUE)))
  getwd()
}

# run.R or verdict.R in that folder (normalised), for their md5.
script_file <- function(name) {
  file <- file.path(script_dir(), name)
  if (!file.exists(file)) stop(name, " not found at ", file, call. = FALSE)
  normalizePath(file, winslash = "/")
}

# The design and the rule: verdict.R, sourced into its own environment.
load_rule <- function() {
  file <- file.path(script_dir(), "verdict.R")
  if (!file.exists(file))
    stop("verdict.R must lie next to run.R (it holds the design and the rule); not found at ",
         file, call. = FALSE)
  rule <- new.env(parent = globalenv())
  sys.source(file, envir = rule)
  rule
}

# The package as its users get it: exported functions only, no test helpers.
load_package <- function(repo) {
  suppressMessages(pkgload::load_all(repo, quiet = TRUE, export_all = FALSE, helpers = FALSE,
                                     attach_testthat = FALSE))
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  invisible(TRUE)
}

git_info <- function(repo) {
  quote <- function(x) shQuote(x, type = if (.Platform$OS.type == "windows") "cmd" else "sh")
  ask <- function(...) tryCatch({
    out <- suppressWarnings(system2("git", c("--no-optional-locks", "-C", quote(repo), ...),
                                    stdout = TRUE, stderr = FALSE))
    if (length(attr(out, "status")) && attr(out, "status") != 0L) NULL else out
  }, error = function(e) NULL)
  commit <- ask("rev-parse", "HEAD")
  status <- ask("status", "--porcelain")
  list(commit = if (length(commit) == 1L) commit else "unknown (not a git working tree, or git not available)",
       tree = if (is.null(status)) "unknown" else if (length(status)) "modified" else "clean")
}

# One md5 of the package code that load_all() reads (DESCRIPTION, NAMESPACE and
# R/*.R in name order). A run may be resumed only with the same package code; a
# commit that changes none of these files does not stop it.
code_fingerprint <- function(repo, out) {
  files <- c(file.path(repo, c("DESCRIPTION", "NAMESPACE")),
             sort(list.files(file.path(repo, "R"), pattern = "[.][Rr]$", full.names = TRUE)))
  sums <- unname(tools::md5sum(files))
  temporary <- tempfile("fingerprint-", tmpdir = out, fileext = ".tmp")
  on.exit(unlink(temporary))
  writeLines(paste(basename(files), sums), temporary)
  unname(tools::md5sum(temporary))
}

# An absolute path with its existing part resolved (short names, links, case), so
# that a folder inside the package source is recognised before it is created.
canonical_path <- function(path) {
  path <- gsub("\\", "/", path, fixed = TRUE)
  if (!grepl("^([A-Za-z]:)?/", path)) path <- file.path(getwd(), path)
  path <- sub("/+$", "", path)
  rest <- character()
  while (!dir.exists(path) && dirname(path) != path) {
    rest <- c(basename(path), rest)
    path <- dirname(path)
  }
  if (any(rest %in% c(".", "..")))
    stop("--out must be a plain path, without '.' or '..' in the part that does not exist yet",
         call. = FALSE)
  paste(c(sub("/+$", "", normalizePath(path, winslash = "/", mustWork = TRUE)), rest), collapse = "/")
}

cell_file <- function(out, mode, cell_id, stage = 1L)
  file.path(out, "cells", sprintf("%s-cell-%03d%s.rds", mode, cell_id,
                                  if (stage == 2L) "-stage2" else ""))

# What a cell file must share with the run that resumes it. `ident`: the identity of
# the run (run_identity()), which every cell file, run-state.rds and every csv row carry.
cell_signature <- function(cell, mode, stage, first, last, version, ident) {
  c(list(id = SETTINGS$id, mode = mode, stage = stage,
         first = first, last = last, draws = SETTINGS$draws, alpha = SETTINGS$alpha,
         points = SETTINGS$points, cell = as.list(cell), version = version), ident)
}

# The md5 of run.R (this file, as run), of verdict.R (beside it) and of the package
# code, the base seed of the mode and the R version.
IDENTITY_FIELDS <- c("run_md5", "verdict_md5", "package_md5", "base_seed", "r_version")
run_identity <- function(mode, code) {
  list(run_md5 = unname(tools::md5sum(script_file("run.R"))),
       verdict_md5 = unname(tools::md5sum(script_file("verdict.R"))),
       package_md5 = code, base_seed = SETTINGS$base_seed[[mode]], r_version = R.version.string)
}

# Which identity fields of a cell file differ from `ident` (none: character(0)).
identity_differs <- function(signature, ident)
  IDENTITY_FIELDS[!vapply(IDENTITY_FIELDS, function(f) identical(signature[[f]], ident[[f]]), logical(1))]

# Replications first..last of a cell (stage 1: 1..n1; stage 2: n1 + 1..n2).
run_cell <- function(cell, mode, first, last, cl) {
  seeds <- rep_seeds(stream_seed(SETTINGS$base_seed[[mode]], cell$cell), last)
  index <- first:last
  groups <- split(index, (index - first) %/% SETTINGS$chunk[[mode]])
  tasks <- lapply(groups, function(i) list(reps = i, seeds = seeds[i]))
  done <- if (is.null(cl)) lapply(tasks, run_chunk, cell = cell, settings = SETTINGS) else
    parallel::clusterApplyLB(cl, tasks, run_chunk, cell = cell, settings = SETTINGS)
  programs <- unlist(done, recursive = FALSE)
  results <- matrix(unlist(programs), length(index), length(quantity_names()), byrow = TRUE,
                    dimnames = list(NULL, quantity_names()))
  errors <- lapply(programs, attr, "error")
  failed <- which(!vapply(errors, is.null, logical(1)))
  warned <- lapply(programs, function(x) as.character(attr(x, "warnings")))
  list(results = results,
       errors = data.frame(rep = index[failed], message = as.character(unlist(errors[failed])),
                           stringsAsFactors = FALSE),
       warnings = data.frame(rep = rep(index, lengths(warned)), message = unlist(warned),
                             stringsAsFactors = FALSE))
}

# The rows of a csv file. Stage 1: the stage-1 programs of each cell. Stage 2:
# the stage-1 and stage-2 programs of each extended cell, pooled.
# `what`: "cells" (cells.csv), "timing" (timing.csv) or "warnings" (warnings.csv).
# Every row carries the identity of the cell files it was made from; the stage-1 and
# stage-2 files of a cell must have the same identity.
cell_table <- function(out, mode, cells, stage, ids, what = "cells") {
  rows <- lapply(ids, function(id) {
    cell <- cells[cells$cell == id, , drop = FALSE]
    x <- readRDS(cell_file(out, mode, id, 1L))
    results <- x$results
    n_error <- nrow(x$errors)
    seconds <- x$seconds
    warned <- x$warnings
    if (stage == 2L) {
      y <- readRDS(cell_file(out, mode, id, 2L))
      if (!identical(x$signature$mode, y$signature$mode) ||
          length(identity_differs(x$signature, y$signature)))
        stop("The stage-1 and stage-2 files of cell ", id, " were made by different scripts, ",
             "seeds or package code", call. = FALSE)
      results <- rbind(results, y$results)
      n_error <- n_error + nrow(y$errors)
      seconds <- seconds + y$seconds
      warned <- rbind(warned, y$warnings)
    }
    head <- cbind(data.frame(mode = x$signature$mode, stage = stage, stringsAsFactors = FALSE),
                  cell[DESIGN_COLUMNS])
    ident <- as.data.frame(x$signature[IDENTITY_FIELDS], stringsAsFactors = FALSE)
    if (what == "timing")
      return(cbind(head[c("mode", "stage", "cell", "hyp", "name")], reps = nrow(results),
                   timing_row(results, seconds)))
    if (what == "warnings") {
      w <- warning_rows(warned)
      return(if (is.null(w)) NULL else
        cbind(head[rep(1L, nrow(w)), c("mode", "stage", "cell", "hyp", "name")], w))
    }
    cbind(head, data.frame(reps = nrow(results), n_error = n_error, stringsAsFactors = FALSE),
          summarise_cell(results, cell$err), ident)
  })
  table <- do.call(rbind, rows)
  if (is.null(table))   # no warning in any cell
    table <- data.frame(mode = character(), stage = integer(), cell = integer(), hyp = character(),
                        name = character(), kind = character(), message = character(),
                        programs = integer(), count = integer(), first_rep = integer())
  rownames(table) <- NULL
  table
}

# The three csv files of a stage: cells, timing and warnings.
write_stage_files <- function(out, mode, cells, stage, ids) {
  suffix <- if (stage == 2L) "-stage2" else ""
  for (what in c("cells", "timing", "warnings")) {
    table <- cell_table(out, mode, cells, stage, ids, what)
    write_atomic(function(f) utils::write.csv(table, f, row.names = FALSE),
                 file.path(out, paste0(what, suffix, ".csv")))
  }
}

write_atomic <- function(write, file) {
  temporary <- paste0(file, ".tmp")
  write(temporary)
  file.rename(temporary, file)
}

# The counts of the cell files in the folder: programs, seconds, failures, warnings.
folder_counts <- function(out, mode) {
  n <- list(programs = 0L, program_seconds = 0, errors = 0L, issue_programs = 0L,
            other_warnings = 0L, other_messages = character())
  for (f in list.files(file.path(out, "cells"), pattern = paste0("^", mode, "-cell-.*[.]rds$"),
                       full.names = TRUE)) {
    x <- readRDS(f)
    n$programs <- n$programs + nrow(x$results)
    n$program_seconds <- n$program_seconds + sum(x$results[, "seconds"])
    n$errors <- n$errors + nrow(x$errors)
    w <- warning_rows(x$warnings)
    if (!is.null(w)) {
      n$issue_programs <- n$issue_programs + sum(w$programs[w$kind == "issue"])
      n$other_warnings <- n$other_warnings + sum(w$count[w$kind == "other"])
      n$other_messages <- unique(c(n$other_messages, w$message[w$kind == "other"]))
    }
  }
  n
}

write_manifest <- function(out, mode, state, cells, sizes, done) {
  seg <- state$segments
  ident <- state$ident
  lines <- c(
    paste0("test: ", SETTINGS$id, " (simulated review sheets are complete and error-free)"),
    paste0("mode: ", mode),
    paste0("status: ", seg$status[nrow(seg)], " (invocation ", nrow(seg), ")"),
    paste0("stage 1: ", if (done$complete1) "complete (cells.csv, timing.csv, warnings.csv written)" else
      sprintf("incomplete (%d of %d cells finished; cells.csv not written)", done$n1, nrow(cells))),
    paste0("stage 2: ", done$stage2),
    paste0("start: ", seg$start[1L]),
    paste0("end: ", seg$end[nrow(seg)]),
    paste0("cores: ", paste(unique(seg$cores), collapse = ", ")),
    paste0("invocations: ", nrow(seg)),
    sprintf("invocation %d: %s; stage %d, start %s, end %s, cores %d, cells run %d, cells skipped %d, commit %s (%s); command: %s",
            seq_len(nrow(seg)), seg$status, seg$stage, seg$start, seg$end, seg$cores, seg$run,
            seg$skipped, seg$commit, seg$tree, seg$command),
    if (isTRUE(state$rebuilt))
      "note: run-state.rds could not be read at some invocation and was rebuilt; earlier invocations are not listed",
    paste0("run.R: ", state$run_file, ", md5 ", ident$run_md5),
    paste0("verdict.R: ", state$verdict_file, ", md5 ", ident$verdict_md5),
    paste0("base seed: ", ident$base_seed),
    paste0("seed scheme: RNGkind(\"L'Ecuyer-CMRG\", \"Inversion\", \"Rejection\"); set.seed(base seed); ",
           "cell j uses parallel::nextRNGStream() applied j times; replication i of the cell ",
           "starts from parallel::nextRNGSubStream() applied i times to the cell's stream; stage 2 ",
           "continues with the replications after the last one of stage 1; ",
           "qtp_progress() draws its seed from that state"),
    paste0("null draws per program: ", SETTINGS$draws),
    paste0("rejection: p < ", SETTINGS$alpha),
    sprintf("programs per cell, stage 1: %d (null cells without a published-value error), %d (null cells with one), %d (drift cells)",
            sizes$n1[["null"]], sizes$n1[["null_err"]], sizes$n1[["drift"]]),
    sprintf("programs per extended null cell after stage 2: %d", sizes$n2),
    sprintf("cells: %d (%d null, %d drift; %d paths)", nrow(cells), sum(cells$hyp == "null"),
            sum(cells$hyp == "drift"), length(unique(cells$path))),
    paste0("R version: ", ident$r_version),
    paste0("platform: ", R.version$platform),
    paste0("package: qtpR ", state$version, " (DESCRIPTION Version)"),
    paste0("package source: ", state$repo),
    paste0("git commit of the package source: ", paste(unique(seg$commit), collapse = ", ")),
    paste0("git working tree: ", paste(unique(seg$tree), collapse = ", ")),
    paste0("md5 fingerprint of the package's DESCRIPTION, NAMESPACE and R/*.R: ", ident$package_md5),
    paste0("wall seconds, all finished invocations: ", round(sum(seg$seconds, na.rm = TRUE), 1)),
    paste0("program seconds, all finished cells: ", round(state$program_seconds, 1)),
    paste0("programs finished: ", state$programs),
    paste0("mean seconds per program: ",
           if (state$programs) round(state$program_seconds / state$programs, 3) else NA),
    paste0("failed programs: ", state$errors),
    paste0("warnings: issue warnings of qtp_reviews() in ", state$issue_programs,
           " program(s) (expected; counted in the flag_* columns); other warnings: ",
           state$other_warnings, " (", length(state$other_messages), " distinct message(s))"),
    if (length(state$other_messages)) paste0("  other warning: ", state$other_messages),
    "timing: timing.csv and timing-stage2.csv (not in cells.csv, which is byte-reproducible)",
    "warnings by cell: warnings.csv and warnings-stage2.csv")
  write_atomic(function(f) writeLines(lines, f), file.path(out, "manifest.txt"))
}

main <- function() {
  args <- parse_args(commandArgs(trailingOnly = TRUE))
  mode <- args$mode
  stage <- args$stage
  rule <- load_rule()
  if (!identical(rule$FULL_SEED, SETTINGS$base_seed[["full"]]))
    stop("The full-run seed of run.R (", SETTINGS$base_seed[["full"]], ") is not FULL_SEED of verdict.R (",
         format(rule$FULL_SEED), ")", call. = FALSE)
  # Nothing is created before --repo is known to be the package and --out to lie outside it.
  repo <- sub("/+$", "", normalizePath(args$repo, winslash = "/", mustWork = TRUE))
  description <- if (file.exists(file.path(repo, "DESCRIPTION")))
    tryCatch(read.dcf(file.path(repo, "DESCRIPTION")), error = function(e) NULL)
  if (is.null(description) || !identical(unname(description[, "Package"]), "qtpR"))
    stop("--repo is not the qtpR package source", call. = FALSE)
  version <- unname(description[, "Version"])
  inside <- function(path) startsWith(paste0(tolower(path), "/"), paste0(tolower(repo), "/"))
  wanted <- canonical_path(args$out)
  if (inside(wanted)) stop("--out must not lie inside the package source", call. = FALSE)
  dir.create(file.path(wanted, "cells"), recursive = TRUE, showWarnings = FALSE)
  out <- normalizePath(wanted, winslash = "/", mustWork = TRUE)
  if (inside(out)) stop("--out must not lie inside the package source", call. = FALSE)
  git <- git_info(repo)
  code <- code_fingerprint(repo, out)
  ident <- run_identity(mode, code)

  sizes <- if (mode == "full") list(n1 = rule$RULE$n1, n2 = rule$RULE$n2) else SETTINGS$pilot
  # The pilot exercises every cell of the largest design (rung 0 of protocol.md, section 10).
  cells <- rule$design_cells(sizes$n1, drift_err = mode == "pilot" || rule$RULE$drift_err)
  other <- list.files(file.path(out, "cells"),
                      pattern = paste0("^", setdiff(c("pilot", "full"), mode), "-cell-"))
  if (length(other))
    stop("The output folder holds cell files of the other mode (", other[1L], ", ...). ",
         "Use another --out.", call. = FALSE)

  # The run state: refused unless mode, package version and the whole identity (md5 of
  # run.R, verdict.R and the package code, base seed, R version) are those of this call.
  state_file <- file.path(out, "run-state.rds")
  state <- if (file.exists(state_file)) tryCatch(readRDS(state_file), error = function(e) NULL)
  if (is.null(state))
    state <- list(mode = mode, repo = repo, version = version, ident = ident, segments = NULL,
                  rebuilt = file.exists(state_file))
  if (!identical(state$mode, mode) || !identical(state$version, version) ||
      !identical(state$ident, ident)) {
    differs <- if (is.null(state$ident)) "no record of the scripts (an older run.R)" else
      paste(identity_differs(state$ident, ident), collapse = ", ")
    stop("The output folder holds a run of mode '", state$mode, "', qtpR ", state$version,
         "; this call is mode '", mode, "', qtpR ", version, ". Identity: ", differs,
         " differ(s) from this call (md5 of run.R ", ident$run_md5, ", verdict.R ", ident$verdict_md5,
         ", package ", ident$package_md5, ", base seed ", ident$base_seed, "). A run is resumed or ",
         "extended only by the same scripts, seed, package code and R version. Use another --out.",
         call. = FALSE)
  }
  state$run_file <- script_file("run.R")
  state$verdict_file <- script_file("verdict.R")

  start <- Sys.time()
  cat(sprintf("%s, mode %s, stage %d: %d cells in the design, %d stage-1 programs; qtpR %s, commit %s; %d core(s)\n",
              SETTINGS$id, mode, stage, nrow(cells), sum(cells$reps), version,
              substr(git$commit, 1L, 7L), args$cores))
  cat("Output folder:", out, "\n")
  cat("md5: run.R ", ident$run_md5, ", verdict.R ", ident$verdict_md5, ", package ", ident$package_md5,
      "; base seed ", ident$base_seed, "\n", sep = "")

  # The cells of this stage and their replications.
  if (stage == 1L) {
    stage_cells <- cells$cell
    first <- rep(1L, nrow(cells))
    last <- cells$reps
  } else {
    if (!all(file.exists(cell_file(out, mode, cells$cell))))
      stop("Stage 2 extends a finished stage 1, and stage-1 cells are missing in ", out, call. = FALSE)
    # Every stage-1 cell file must come from the present scripts, seed and package code.
    for (id in cells$cell) {
      differs <- identity_differs(readRDS(cell_file(out, mode, id, 1L))$signature, ident)
      if (length(differs))
        stop("Stage-1 cell file ", basename(cell_file(out, mode, id, 1L)), " differs from this call in ",
             paste(differs, collapse = ", "), "; stage 2 is not run. Use the scripts that made stage 1.",
             call. = FALSE)
    }
    plan <- rule$stage2_plan(cell_table(out, mode, cells, 1L, cells$cell), cells)
    if (length(plan$problems))
      stop("Stage 1 fails the validity conditions, so stage 2 is not run:\n",
           paste0("  * ", plan$problems, collapse = "\n"), call. = FALSE)
    stage_cells <- plan$cells
    first <- cells$reps[match(stage_cells, cells$cell)] + 1L
    last <- rep(sizes$n2, length(stage_cells))
    cat(sprintf("Stage 2: %d null cell(s) to extend to %d programs (%d undecided unit(s), %d cell(s) for V3): %s\n",
                length(stage_cells), sizes$n2, length(plan$undecided), length(plan$bias_cells),
                if (length(stage_cells)) paste(stage_cells, collapse = ", ") else "none"))
  }
  todo <- if (is.null(args$cells)) stage_cells else args$cells
  unknown <- setdiff(todo, stage_cells)
  if (length(unknown))
    stop("Not cell(s) of stage ", stage, ": ", paste(unknown, collapse = ", "), call. = FALSE)
  cat(sprintf("This invocation: stage %d, %d cell(s)\n", stage, length(todo)))

  # The invocation is recorded before the first cell, so that a killed run leaves a record:
  # its segment stays "running" and the next invocation marks it "interrupted".
  if (length(state$segments) && nrow(state$segments))
    state$segments$status[state$segments$status == "running"] <- "interrupted"
  command <- paste(c("Rscript", basename(state$run_file), commandArgs(trailingOnly = TRUE)), collapse = " ")
  state$segments <- rbind(state$segments, data.frame(
    status = "running", stage = stage, start = format(start, "%Y-%m-%d %H:%M:%S"), end = NA_character_,
    cores = args$cores, run = 0L, skipped = 0L, seconds = NA_real_, commit = git$commit,
    tree = git$tree, command = command, stringsAsFactors = FALSE))
  me <- nrow(state$segments)
  counts <- folder_counts(out, mode)
  state[names(counts)] <- counts
  stage_done <- function() {
    finished1 <- file.exists(cell_file(out, mode, cells$cell))
    done <- list(complete1 = all(finished1), n1 = sum(finished1),
                 stage2 = "not started (verdict.R says whether it is needed)")
    files2 <- list.files(file.path(out, "cells"), pattern = paste0("^", mode, "-cell-[0-9]+-stage2[.]rds$"))
    if (length(files2)) done$stage2 <- sprintf("%d extended cell(s) finished", length(files2))
    done
  }
  write_atomic(function(f) saveRDS(state, f), state_file)
  write_manifest(out, mode, state, cells, sizes, stage_done())

  load_package(repo)
  writeLines(c(paste0("mode: ", mode), paste0("test: ", SETTINGS$id),
               paste0("invocation: ", me, ", started ", state$segments$start[me]),
               utils::capture.output(print(utils::sessionInfo()))),
             file.path(out, sprintf("sessionInfo-%02d.txt", me)))
  file.copy(file.path(out, sprintf("sessionInfo-%02d.txt", me)), file.path(out, "sessionInfo.txt"),
            overwrite = TRUE)
  cl <- NULL
  on.exit(if (!is.null(cl)) parallel::stopCluster(cl), add = TRUE)
  cluster <- function() {
    if (is.null(cl) && args$cores > 1L) {
      cl <<- parallel::makePSOCKcluster(args$cores)
      parallel::clusterCall(cl, load_package, repo)
      parallel::clusterExport(cl, c("SETTINGS", "REVIEW_IDS", "join_members", "perturb",
                                    "branch_sources", "quantity_names", "rep_core", "one_rep",
                                    "run_chunk"), envir = environment(main))
    }
    cl
  }

  run <- skipped <- 0L
  for (id in todo) {
    cell <- cells[cells$cell == id, , drop = FALSE]
    k <- match(id, stage_cells)
    file <- cell_file(out, mode, id, stage)
    signature <- cell_signature(cell, mode, stage, first[k], last[k], version, ident)
    if (file.exists(file)) {
      old <- readRDS(file)$signature
      if (!identical(old, signature))
        stop("Cell file ", basename(file), " was made with other settings",
             if (length(identity_differs(old, signature)))
               paste0(" (", paste(identity_differs(old, signature), collapse = ", "), " differ)"),
             "; use another --out", call. = FALSE)
      skipped <- skipped + 1L
      cat(sprintf("cell %3d %-30s %-5s stage %d finished earlier, skipped\n", id, cell$name, cell$hyp,
                  stage))
      next
    }
    t0 <- proc.time()[["elapsed"]]
    result <- run_cell(cell, mode, first[k], last[k], cluster())
    seconds <- proc.time()[["elapsed"]] - t0
    write_atomic(function(f) saveRDS(list(signature = signature, mode = mode,
                                          results = result$results, errors = result$errors,
                                          warnings = result$warnings, seconds = seconds,
                                          cores = args$cores, commit = git$commit, tree = git$tree,
                                          finished = format(Sys.time())), f), file)
    run <- run + 1L
    others <- sum(!startsWith(result$warnings$message, "qtp_reviews() found "))
    line <- sprintf("%s mode %s stage %d cell %3d %-30s %-5s programs %4d-%4d %7.1f s wall %6.2f s/program %d failed %d other warning(s)",
                    format(Sys.time(), "%Y-%m-%d %H:%M:%S"), mode, stage, id, cell$name, cell$hyp,
                    first[k], last[k], seconds, mean(result$results[, "seconds"]), nrow(result$errors),
                    others)
    cat(line, "\n", sep = "")
    cat(line, "\n", sep = "", file = file.path(out, "progress.log"), append = TRUE)
    if (nrow(result$errors)) cat("   first error:", result$errors$message[1L], "\n")
    state$segments$run[me] <- run
    state$segments$skipped[me] <- skipped
    write_atomic(function(f) saveRDS(state, f), state_file)
  }

  # The csv files of the stage, when the stage is complete.
  done <- stage_done()
  if (done$complete1 && stage == 1L) write_stage_files(out, mode, cells, 1L, cells$cell)
  if (stage == 2L) {
    finished2 <- file.exists(cell_file(out, mode, stage_cells, 2L))
    done$stage2 <- if (!length(stage_cells)) "not needed: stage 1 decides every unit and V3 holds" else
      if (all(finished2)) sprintf("complete (%d extended cells; cells-stage2.csv, timing-stage2.csv, warnings-stage2.csv written)",
                                  length(stage_cells))
      else sprintf("incomplete (%d of %d extended cells finished; cells-stage2.csv not written)",
                   sum(finished2), length(stage_cells))
    if (length(stage_cells) && all(finished2)) write_stage_files(out, mode, cells, 2L, stage_cells)
  }

  counts <- folder_counts(out, mode)
  state[names(counts)] <- counts
  end <- Sys.time()
  state$segments[me, c("status", "end")] <- list("finished", format(end, "%Y-%m-%d %H:%M:%S"))
  state$segments[me, c("run", "skipped")] <- list(run, skipped)
  state$segments$seconds[me] <- as.numeric(difftime(end, start, units = "secs"))
  write_atomic(function(f) saveRDS(state, f), state_file)
  write_manifest(out, mode, state, cells, sizes, done)
  cat(sprintf("Stage %d: %d cell(s) run, %d skipped; %d failed program(s) and %d other warning(s) in the folder\n",
              stage, run, skipped, state$errors, state$other_warnings))
  cat("Stage 1: ", if (done$complete1) "complete" else
    sprintf("%d of %d cells finished, cells.csv not written", done$n1, nrow(cells)),
    ". Stage 2: ", done$stage2, ".\n", sep = "")
  if (done$complete1 && stage == 1L)
    cat("cells.csv written. Next: Rscript verdict.R --out=<output folder>",
        if (mode == "pilot") " (it refuses pilot output; that is its test)", "\n", sep = "")
  # A failed program ends the script with status 1 (verdict.R refuses such a run too, V2).
  if (state$errors > 0L) {
    if (!is.null(cl)) parallel::stopCluster(cl)
    cl <- NULL
    quit(status = 1L)
  }
  invisible(TRUE)
}

# Run only as a script (Rscript run.R ...), not when source()d for its functions.
if (sys.nframe() == 0L) main()
