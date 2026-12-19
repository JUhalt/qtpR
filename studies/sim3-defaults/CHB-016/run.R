#!/usr/bin/env Rscript
# =====================================================================================
# CHB-016. tau_sensitivity and tau_hindsight triggers of qtp_check():
#          false-warning rate under correctly specified models, the 95th-percentile
#          thresholds, the replacement sign rule, and power.
#
# Protocol: protocol.md in this folder. Every constant in PC below is quoted from it.
#
# Interface:
#   Rscript run.R --repo=<package source> --out=<output folder> --mode=pilot|full
#                 [--cores=N] [--cells=1,2,...] [--keep-data=K] [--accept-code=<hash>]
#
# What the script reads from the repository (protocol 3.2 and 10), and nothing else:
#   - DESCRIPTION, NAMESPACE and the files under R/: through
#     pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)
#     (on the master and on every worker; the test helpers are not sourced), and once more
#     as bytes, for the fingerprint of the package source;
#   - inst/extdata/tpb.csv, through system.file(), for the TPB layout;
#   - git, read only: `rev-parse HEAD` and `--no-optional-locks status --porcelain`
#     (the second form does not refresh .git/index).
# It writes only under --out, and it refuses an --out inside the repository before it
# creates anything.
#
# Resumable: every cell is cut into parts; a part is written when it finishes
# (<out>/cells/cell_XX.parts/part_<first>_<last>.rds), the cell file
# <out>/cells/cell_XX.rds when all its parts are done, and cells.csv, timing.csv,
# failures.csv, truth_tpb.csv, sessionInfo.txt and the closing block of manifest.txt when
# all cells are done. A rerun skips finished parts and finished cells.
#
# Provenance: at its start an invocation computes a fingerprint (md5 over: the md5 of this
# script, the hash of the package source, the md5 of tpb.csv, the mode, the base seed, the
# R version). Every part file and every cell file stores it. A part or a cell with another
# fingerprint is never reused: the script stops and names the file. manifest.txt is
# appended to, one block per invocation that computes or aggregates; an invocation that
# finds nothing to do leaves every output as it is. Each block also records the md5 of
# protocol.md, verdict.R and crosscheck.R beside this script, the command line and the machine.
# cells.csv ends with the columns run_md5 (md5 of this script), base_seed, code_hash, tpb_md5
# and fingerprint, which verdict.R checks against the values it pins.
#
# Seeds: L'Ecuyer-CMRG. Cell c uses stream c (nextRNGStream applied c times to
# set.seed(base seed)); replication r of the cell uses substream r of that stream
# (nextRNGSubStream applied r - 1 times). A program consumes random numbers only when
# its data are generated. So any cell, and any single program, can be rerun alone.
# =====================================================================================

# ------------------------------------------------------------------ protocol constants
PC <- list(
  id = "CHB-016",
  base_seed = c(full = 1601601L, pilot = 9901601L),          # protocol 10
  boot_seed_offset = 500000L, boot_B = 200L,                   # protocol 6 (MC SE of percentiles)
  joint_seed_offset = 990000L, joint_B = 200L,                 # protocol 6 (joint MC SE of calibrated rules)
  cur_cov = .05, cur_skill_se = 1,                             # the defaults under test (R/check.R:452)
  q_main = .95, q_bonf = 1 - .05 / 3,                          # protocol 5 (R95, RB)
  ci_level = .95,                                              # replacement sign rule: CR2 interval level
  crit_rel = .5, crit_share = .5,                              # protocol 6: the register's power criterion
  top_q = .90,                                                 # protocol 6: top decile of the share of rows that are off
  thr_digits = 12L,                                            # protocol 5: ratio thresholds are applied and written at 12 significant digits
  tol_pkg = 1e-9,                                              # agreement with qtp_check()'s own table
  reg = list(ks = c(4L, 5L, 6L, 8L, 10L, 15L, 20L, 30L, 50L), se_range = c(.02, .08), se_seed = 1L,
             se_sum = 7.50883570695762, mu = .3, precise1 = .005, precise2 = .0025),
  u0 = c("0.05" = 0.02914939, "0.1" = 0.04745640, "0.2" = 0.08800909),  # zero-skill commitment SD
  tpb_md5 = "712943f1407979d6cf5dc97d5f955787", tpb_big_k = 10L,
  tpb_scored = 324L, tpb_skill = 322L,                         # protocol 3.2
  reg_scored = c(F = 139L, X = 148L), reg_skill = 139L,        # protocol 3.3
  # protocol 10: the package source the protocol was written for (commit e0c31f2). md5 of each
  # file with carriage returns removed, and one md5 over the lines "file:md5".
  code_hash = "3d5437feb034eb179f6e151854a8afdc",
  code_md5 = c(
    "DESCRIPTION" = "956e15dd41fb416e2cd1e1fe9826dd84",
    "NAMESPACE" = "f3cc19568a355fa7dbbee0f275313cbe",
    "R/accuracy.R" = "be0d9ebb2fd5c0b2a393ca3165b1be3b",
    "R/check-print.R" = "3724dffe2e88218940d3ea4cbee7f927",
    "R/check.R" = "1789cae8cd67c9bd56203754c11f6476",
    "R/checkpoints.R" = "ab75b552270538379ebeb46d7b626e85",
    "R/convert.R" = "754320e69b2f29146957821cd260c508",
    "R/decompose.R" = "da2bb377d12b87b24c92998a06f0fa43",
    "R/program.R" = "05e421557080515a1dbd69ff24ef2b97",
    "R/progress.R" = "eebca6ce5f2112d6f05a782f61e66b98",
    "R/qtp.R" = "f6ba46f696550874a0245a06ebd4e733",
    "R/qtpR-package.R" = "f13495f2f6b0d69b2d91ec23eed565cd",
    "R/review-methods.R" = "a35679bc231654148a97dca3c6bd1238",
    "R/reviews.R" = "56156925710783a84764f1bd3bf6927a",
    "R/samples.R" = "0df721e18b09ed3d24fa59dceacd4011",
    "R/simulate-reviews.R" = "9d0f858380f8eb5caf2c8a353e9e3d39",
    "R/tau-methods.R" = "0180ee38ebeee1532bf5a39374b9c0c7",
    "R/versions.R" = "3eada543400fd41050216106c5c64e75",
    "R/workflow.R" = "45d3c5aadaaab406c99bdfdcfe721722")
)

# Rule families of protocol 5. A family names its three statistics and the deciding cells
# whose calibration halves give its thresholds. `r` is the register's rule (R95, RB); the
# others are the pre-specified secondary rules (reported only).
STAT_COLS <- c(dcov = "abs_dcov", tpd_crps = "tpd_c", tpd_log = "tpd_l", tpd_cov = "tpd_cov",
               tpr_cov = "tpr_cov", tpr_crps = "tpr_c", tpr_log = "tpr_l")
FAMILIES <- list(
  r  = list(cov = "dcov",    crps = "tpd_crps", log = "tpd_log", cal = 1:3),         # R95, RB
  s  = list(cov = "tpd_cov", crps = "tpd_crps", log = "tpd_log", cal = 1:3),         # coverage change scaled by its paired SE
  g  = list(cov = "tpr_cov", crps = "tpr_crps", log = "tpr_log", cal = 1:3),         # paired SEs clustered by relation
  x1 = list(cov = "dcov",    crps = "tpd_crps", log = "tpd_log", cal = 2:3),         # R95, RB without deciding cell 1
  x2 = list(cov = "dcov",    crps = "tpd_crps", log = "tpd_log", cal = c(1L, 3L)),   # ... without deciding cell 2
  x3 = list(cov = "dcov",    crps = "tpd_crps", log = "tpd_log", cal = 1:2))         # ... without deciding cell 3
LEVELS <- c("95" = PC$q_main, "B" = PC$q_bonf)
rule_id <- function(fam, lev) if (nchar(fam) == 1L) paste0(fam, lev) else paste0(fam, "_", lev)
PRIMARY_RULES <- c("cur", "cs", "r95", "rB")     # rules with the full set of breakdowns

# ------------------------------------------------------------------ cells (protocol 4)
cell_table <- function() {
  x <- utils::read.table(text = "
cell label                 role           layout commitment tau_true tau_mode    contam c_out null_cell n_full n_pilot
1    TPB-F                 null_deciding  TPB    F          tpb      relation    none   NA    NA        4000   12
2    REG-F_tau.10          null_deciding  REG    F          0.1      relation    none   NA    NA        6000   30
3    REG-X_tau.10          null_deciding  REG    X          0.1      relation    none   NA    NA        6000   30
4    REG-F_tau.05          null_secondary REG    F          0.05     relation    none   NA    NA        2000   16
5    REG-F_tau.20          null_secondary REG    F          0.2      relation    none   NA    NA        2000   16
6    REG-X_tau.05          null_secondary REG    X          0.05     relation    none   NA    NA        2000   16
7    REG-X_tau.20          null_secondary REG    X          0.2      relation    none   NA    NA        2000   16
8    REG-F_prequential     null_secondary REG    F          0.1      prequential none   NA    NA        2000   16
9    TPB-F_prequential     null_secondary TPB    F          tpb      prequential none   NA    NA        600    6
10   REGP1-F_precise1      null_secondary REGP1  F          0.1      relation    none   NA    NA        2000   16
11   REGP2-F_precise2      null_secondary REGP2  F          0.1      relation    none   NA    NA        2000   16
12   REGP1-F_outlier_c2    power          REGP1  F          0.1      relation    out    2     10        1000   16
13   REGP1-F_outlier_c3.5  power          REGP1  F          0.1      relation    out    3.5   10        1000   16
14   REGP2-F_twin          power          REGP2  F          0.1      relation    twin   NA    11        1000   16
15   TPB-F_outlier_c3.5    power          TPB    F          tpb      relation    out    3.5   1         1000   8
", header = TRUE, stringsAsFactors = FALSE, colClasses = c(tau_true = "character"))
  x
}

MODELS <- c("pm", "loo")   # pm = tau_sensitivity (Paule-Mandel), loo = tau_hindsight (leave-one-out)

# ------------------------------------------------------------------ small helpers
arg_value <- function(args, name, default = NULL) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (!length(hit)) return(default)
  sub(paste0("^--", name, "="), "", hit[length(hit)])
}

script_path <- function() {
  a <- commandArgs(FALSE)
  f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (!length(f)) stop("run.R must be run with Rscript")
  normalizePath(gsub("~+~", " ", f[1L], fixed = TRUE), winslash = "/")   # Rscript writes blanks as ~+~
}

`%||%` <- function(a, b) if (is.null(a)) b else a

# The random-number stream of one cell, and its advance to replication r.
cell_stream <- function(base, cell) {
  old <- RNGkind()
  on.exit(RNGkind(old[1L], old[2L], old[3L]))
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(base)
  s <- .Random.seed
  for (i in seq_len(cell)) s <- parallel::nextRNGStream(s)
  s
}
advance_substream <- function(s, times) {
  for (i in seq_len(times)) s <- parallel::nextRNGSubStream(s)
  s
}

# ------------------------------------------------------------------ set-up (master and workers)
# Loads the package and builds the fixed layouts and the true parameter values.
chb_setup <- function(repo) {
  # helpers = FALSE and attach_testthat = FALSE: the test helpers of the repository are not sourced
  # and testthat is not attached; the package code that is loaded is the same.
  suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
  ns <- asNamespace("qtpR")
  NS <- list(qtp = ns$qtp, qtp_check = ns$qtp_check, qtp_read = ns$qtp_read,
             evidence_rows = ns$evidence_rows, tau_rows = ns$tau_rows, score_rows = ns$score_rows,
             tau2_estimate = ns$tau2_estimate, re_mean = ns$re_mean, chk_cr2 = ns$chk_cr2)
  miss <- names(NS)[vapply(NS, is.null, logical(1))]
  if (length(miss)) stop("The package lacks function(s) this protocol needs: ", paste(miss, collapse = ", "))

  # --- the s3 regular design: design B of the register's scratch script s3_null.R
  #     (C:/qtpR-sim/work/2026-12-11/warrant/work/chb/s3_null.R, function mkB, set.seed(1)):
  #     9 relations, k = 4..50, SE ~ U(.02, .08) drawn once, one row per source, year 2000 + 1:k.
  old <- RNGkind()
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(PC$reg$se_seed)
  ks <- PC$reg$ks
  reg <- do.call(rbind, lapply(seq_along(ks), function(j)
    data.frame(relation = sprintf("r%02d", j),
               se = stats::runif(ks[j], PC$reg$se_range[1L], PC$reg$se_range[2L]),
               source_id = paste0("s", j, "_", seq_len(ks[j])), year = 2000L + seq_len(ks[j]),
               pos = seq_len(ks[j]), k = ks[j], stringsAsFactors = FALSE)))
  RNGkind(old[1L], old[2L], old[3L])
  if (abs(sum(reg$se) - PC$reg$se_sum) > 1e-9)
    stop("The regular design's SEs differ from the protocol (sum ", format(sum(reg$se), digits = 15), ")")
  regp1 <- reg
  regp1$se[regp1$pos == regp1$k] <- PC$reg$precise1
  regp2 <- reg
  regp2$se[regp2$pos >= regp2$k - 1L] <- PC$reg$precise2

  # --- the TPB design: the layout of the bundled TPB sheet and of its default fit
  path <- system.file("extdata", "tpb.csv", package = "qtpR")
  md5 <- unname(tools::md5sum(path))
  if (!identical(md5, PC$tpb_md5))
    stop("inst/extdata/tpb.csv differs from the file the protocol was written for (md5 ", md5,
         "). Amend the protocol before running.")
  tpb <- NS$qtp_read(path)
  fit0 <- suppressWarnings(NS$qtp(tpb, commitment = "provided"))
  d0 <- fit0$rows
  n <- nrow(d0)
  sim <- !is.na(d0$se) & !is.na(d0$estimate)             # rows whose estimate is simulated
  founder <- d0$same_source %in% TRUE
  stopifnot(identical(d0$relation, tpb$relation), !anyDuplicated(d0$relation[founder]),
            all(abs(d0$delta[founder] - d0$estimate[founder]) < 1e-12),
            all(abs(d0$delta_se[founder] - d0$se[founder]) < 1e-12), all(sim[founder]),
            all(d0$anchor_tau_share[!is.na(d0$delta)] == 1))
  founder_idx <- match(d0$relation, d0$relation[founder])
  founder_idx <- which(founder)[founder_idx]             # row of the relation's founder, NA if none
  # True values: per relation, the Paule-Mandel tau of the bundled evidence rows and the
  # random-effects mean at that tau. Relations with fewer than 2 evidence rows have no scored
  # row; they get their own estimate as mean and the median tau of the others.
  ev0 <- NS$evidence_rows(d0)
  rels <- unique(d0$relation)
  truth <- do.call(rbind, lapply(rels, function(r) {
    i <- which(ev0 & d0$relation == r)
    t2 <- if (length(i) >= 2L) NS$tau2_estimate(d0$estimate[i], d0$se[i]^2, "PM") else NA_real_
    mu <- if (length(i) >= 2L) NS$re_mean(d0$estimate[i], d0$se[i]^2, sqrt(t2))[["mu"]] else
      if (length(i) == 1L) d0$estimate[i] else NA_real_
    data.frame(relation = r, k = length(i), mu = mu, tau = sqrt(t2), stringsAsFactors = FALSE)
  }))
  truth$tau[is.na(truth$tau)] <- stats::median(truth$tau, na.rm = TRUE)
  mu_row <- truth$mu[match(d0$relation, truth$relation)]
  tau_row <- truth$tau[match(d0$relation, truth$relation)]
  # The contaminated row of the outlier cells: in every relation with at least tpb_big_k
  # evidence rows, the most precise evidence row that is not the founder (first on ties).
  big <- truth$relation[truth$k >= PC$tpb_big_k]
  out_idx <- vapply(big, function(r) {
    i <- which(sim & d0$relation == r & !founder)
    i[order(d0$se[i])][1L]
  }, integer(1))
  sc0 <- d0$included & !is.na(d0$crps)
  sk0 <- sc0 & !is.na(d0$skill_log) & !is.na(d0$skill_crps)
  stopifnot(sum(sc0) == PC$tpb_scored, sum(sk0) == PC$tpb_skill, all(sc0[out_idx]))
  list(NS = NS, repo = repo,
       reg = list(REG = reg, REGP1 = regp1, REGP2 = regp2),
       tpb = list(data = tpb, sim = sim, se = d0$se, year = d0$year, relation = d0$relation,
                  founder = founder, founder_idx = founder_idx, mu_row = mu_row, tau_row = tau_row,
                  out_idx = out_idx, scored = sc0, skill = sk0, delta_se = d0$delta_se, truth = truth,
                  md5 = md5, path = path))
}

# ------------------------------------------------------------------ data generation (protocol 3)
# Regular layouts. Draw order: u (random effects), e (sampling errors), then relation-level draws.
gen_reg <- function(cell, S) {
  L <- S$reg[[cell$layout]]
  n <- nrow(L)
  tau <- as.numeric(cell$tau_true)
  mu <- PC$reg$mu
  u <- stats::rnorm(n)
  e <- stats::rnorm(n)
  theta <- mu + tau * u
  last <- L$pos == L$k
  if (cell$contam == "out") {
    s <- ifelse(stats::rnorm(sum(last)) > 0, 1, -1)
    theta[last] <- mu + s * cell$c_out * tau
  }
  if (cell$contam == "twin") theta[last] <- theta[L$pos == L$k - 1L]
  y <- theta + L$se * e
  dat <- data.frame(source_id = L$source_id, relation = L$relation, year = L$year, estimate = y,
                    se = L$se, stringsAsFactors = FALSE)
  rel <- unique(L$relation)
  if (cell$commitment == "F") {
    f <- which(L$pos == 1L)
    i <- f[match(L$relation, L$relation[f])]
    dat$delta <- y[i]
    dat$delta_se <- L$se[i]
    dat$anchor_id <- L$source_id[i]
    dat$anchor_year <- 2001L
    dat$anchor_type <- "historical"
  } else {
    u0 <- PC$u0[[cell$tau_true]]
    dr <- mu + u0 * stats::rnorm(length(rel))
    dat$delta <- dr[match(L$relation, rel)]
    dat$delta_se <- u0
    dat$anchor_id <- "external"
    dat$anchor_year <- 2000L
    dat$anchor_type <- "prospective_empirical"
  }
  list(data = dat, tau_row = rep(tau, n))
}

# TPB layout. Draw order: u, e over the rows with an SE (in sheet order), then the outlier signs.
gen_tpb <- function(cell, S) {
  T <- S$tpb
  i <- which(T$sim)
  u <- stats::rnorm(length(i))
  e <- stats::rnorm(length(i))
  theta <- T$mu_row[i] + T$tau_row[i] * u
  if (cell$contam == "out") {
    j <- match(T$out_idx, i)
    s <- ifelse(stats::rnorm(length(j)) > 0, 1, -1)
    theta[j] <- T$mu_row[i][j] + s * cell$c_out * T$tau_row[i][j]
  }
  dat <- T$data
  dat$estimate[i] <- theta + T$se[i] * e
  has <- !is.na(T$founder_idx)
  dat$delta[has] <- dat$estimate[T$founder_idx[has]]
  list(data = dat, tau_row = T$tau_row)
}

# Analytic expectation of the mean skill under oracle (true-tau) scoring in a null cell
# (protocol 3.5). Written without package functions: for a calibrated normal forecast with
# predictive SD s, E[CRPS] = s / sqrt(pi) and E[log score] = -log(s) - log(2 pi)/2 - 1/2.
expected_oracle_skill <- function(cell, S) {
  if (cell$contam != "none") return(c(crps = NA_real_, log = NA_real_))
  if (cell$layout == "TPB") {
    T <- S$tpb
    rel <- T$relation; year <- T$year; se <- T$se; tau <- T$tau_row
    evid <- T$sim; skill <- T$skill
    csd2 <- T$delta_se^2 + tau^2
  } else {
    L <- S$reg[[cell$layout]]
    rel <- L$relation; year <- L$year; se <- L$se
    tau <- rep(as.numeric(cell$tau_true), nrow(L))
    evid <- rep(TRUE, nrow(L)); skill <- L$pos >= 2L
    csd2 <- if (cell$commitment == "F") {
      f <- which(L$pos == 1L)
      L$se[f[match(L$relation, L$relation[f])]]^2 + tau^2
    } else rep(PC$u0[[cell$tau_true]]^2, nrow(L))
  }
  sref <- scom <- rep(NA_real_, length(rel))
  for (i in which(skill)) {
    pool <- evid & rel == rel[i] & year < year[i]
    R2 <- 1 / sum(1 / (se[pool]^2 + tau[i]^2))
    sref[i] <- sqrt(se[i]^2 + R2 + tau[i]^2)
    scom[i] <- sqrt(se[i]^2 + csd2[i] + tau[i]^2)
  }
  c(crps = mean(sref[skill] - scom[skill]) / sqrt(pi), log = mean(log(sref[skill]) - log(scom[skill])))
}

# ------------------------------------------------------------------ one program
NUM_NAMES <- c(
  "n_rows", "n_scored", "n_skill", "n_clusters", "n_relations", "loo_fallback", "secs",
  "pkg_diff", "verdict_agree", "n_issue_warn", "n_other_warn",
  "share_off_dl", "relerr_dl", "share_off_pm", "relerr_pm",
  "cov_fit", "z2_fit", "skc_fit", "skl_fit", "se_c", "se_l", "excl_c_fit", "excl_l_fit",
  "cov_or", "z2_or", "skc_or", "skl_or",
  as.vector(outer(c("cov", "z2", "skc", "skl", "dcov", "drows", "dskc", "dskl", "sepd_cov", "sepd_c", "sepd_l",
                    "sepr_cov", "sepr_c", "sepr_l", "excl_c", "excl_l", "warn"), MODELS, paste, sep = "_")))

one_program <- function(cell, S, seed_state, keep = FALSE) {
  NS <- S$NS
  t0 <- proc.time()[["elapsed"]]
  num <- stats::setNames(rep(NA_real_, length(NUM_NAMES)), NUM_NAMES)
  chr <- c(error = NA_character_, other_warning = NA_character_, sev_pm = NA_character_,
           sev_loo = NA_character_, seed = paste(seed_state, collapse = " "))
  example <- NULL
  res <- tryCatch({
    assign(".Random.seed", seed_state, envir = globalenv())
    g <- if (cell$layout == "TPB") gen_tpb(cell, S) else gen_reg(cell, S)
    if (keep) example <- g
    warn <- character()
    catch <- function(expr) withCallingHandlers(expr, warning = function(w) {
      warn <<- c(warn, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
    # ---- the package: the fit and the check, as a user runs them
    fit <- catch(NS$qtp(g$data, commitment = "provided", tau = cell$tau_mode))
    chk <- catch(NS$qtp_check(fit, checks = "heterogeneity", B = 0))
    fl <- chk$flags
    sev <- function(name) {
      v <- as.character(fl$severity[fl$check == name])
      if (length(v) != 1L) stop("expected one '", name, "' finding, found ", length(v))
      v
    }
    chr[["sev_pm"]] <- sev("tau_sensitivity")
    chr[["sev_loo"]] <- sev("tau_hindsight")
    issue <- grepl("^qtp\\(\\) found [0-9]+ issue", warn)
    num[["n_issue_warn"]] <- sum(issue)
    num[["n_other_warn"]] <- sum(!issue)
    if (any(!issue)) chr[["other_warning"]] <- substr(warn[!issue][1L], 1L, 200L)

    # ---- row-level rescoring with the package's own internals
    d <- fit$rows
    stopifnot(nrow(d) == length(g$tau_row), identical(d$relation, g$data$relation))
    ev <- NS$evidence_rows(d)
    sc <- d$included & !is.na(d$crps)
    sk <- sc & !is.na(d$skill_log) & !is.na(d$skill_crps)
    # the scored rows and the rows with skill must be those of the protocol (3.2, 3.3)
    if (cell$layout == "TPB") {
      if (!identical(sc, S$tpb$scored) || !identical(sk, S$tpb$skill))
        stop("the scored rows or the rows with skill differ from those of the bundled TPB fit")
    } else if (sum(sc) != PC$reg_scored[[cell$commitment]] || sum(sk) != PC$reg_skill)
      stop("the regular layout has ", sum(sc), " scored rows and ", sum(sk), " rows with skill, not those of the protocol")
    cl_sk <- d$source_id[sk]
    cl_sc <- d$source_id[sc]
    rl_sk <- d$relation[sk]
    rl_sc <- d$relation[sc]
    tr <- NS$tau_rows(d, ev, cell$tau_mode, "PM")
    rows <- list(pm = NS$score_rows(d, tr$tau, tr$source, ev, "cumulative"))
    nfb <- NA_real_
    if (cell$tau_mode == "relation") {
      # Leave-one-out tau: copied from check_tau_sensitivity(), R/check.R lines 1286-1296
      # (the function returns program means only; the paired SEs need the rows).
      key <- paste(d$relation, d$source_id, d$year, d$estimate, d$se, sep = "\r")
      tl <- d$tau
      for (i in which(sc)) {
        keepr <- ev & d$relation == d$relation[i] & key != key[i]
        tl[i] <- if (sum(keepr) >= 2L) sqrt(NS$tau2_estimate(d$estimate[keepr], d$se[keepr]^2, "DL")) else NA_real_
      }
      fallback <- sc & is.na(tl)
      tl[fallback] <- stats::median(d$tau[sc])
      nfb <- sum(fallback)
      rows$loo <- NS$score_rows(d, tl, d$tau_source, ev, "cumulative")
    }
    means <- function(r) c(cov = mean(r$covered_95[sc]), z2 = mean(r$z[sc]^2),
                           skc = mean(r$skill_crps[sk]), skl = mean(r$skill_log[sk]))
    excl <- function(x, cl) {     # does the CR2 interval of the mean exclude 0?
      a <- NS$chk_cr2(x, cl)
      as.numeric(isTRUE(abs(a[["mean"]]) > stats::qt(.5 + PC$ci_level / 2, a[["df"]]) * a[["se_cr2"]]))
    }
    pd_se <- function(x, cl) NS$chk_cr2(x, cl)[["se_cr2"]]
    base <- means(d)
    num[c("cov_fit", "z2_fit", "skc_fit", "skl_fit")] <- base
    num[["se_c"]] <- NS$chk_cr2(d$skill_crps[sk], cl_sk)[["se_cr2"]]
    num[["se_l"]] <- NS$chk_cr2(d$skill_log[sk], cl_sk)[["se_cr2"]]
    num[["excl_c_fit"]] <- excl(d$skill_crps[sk], cl_sk)
    num[["excl_l_fit"]] <- excl(d$skill_log[sk], cl_sk)
    num[c("n_rows", "n_scored", "n_skill", "n_clusters", "n_relations", "loo_fallback")] <-
      c(nrow(d), sum(sc), sum(sk), length(unique(cl_sk)), length(unique(rl_sk)), nfb)
    # the package's own table, to tie this reconstruction to it
    ts <- chk$tau_sensitivity
    pkg <- function(model) unlist(ts[ts$model == model, c("coverage_95", "mean_z2", "skill_crps", "skill_log")])
    diffs <- max(abs(pkg("fit") - base))
    agree <- TRUE
    for (m in names(rows)) {
      r <- rows[[m]]
      mm <- means(r)
      diffs <- max(diffs, abs(pkg(if (m == "pm") "PM" else "LOO_DL") - mm))
      num[paste(c("cov", "z2", "skc", "skl"), m, sep = "_")] <- mm
      num[paste(c("dcov", "dskc", "dskl"), m, sep = "_")] <- (mm - base)[c("cov", "skc", "skl")]
      # The change in coverage as a whole number of rows (protocol 5). The difference of the two
      # means is kept only for the package's own comparison with .05 and for the mean change.
      drows <- sum(r$covered_95[sc]) - sum(d$covered_95[sc])
      if (abs(drows / sum(sc) - (mm[["cov"]] - base[["cov"]])) > 1e-12)
        stop("the change in coverage in rows does not match the change in the coverage means")
      num[[paste0("drows_", m)]] <- drows
      dc <- as.numeric(r$covered_95[sc]) - as.numeric(d$covered_95[sc])
      dk <- r$skill_crps[sk] - d$skill_crps[sk]
      dl <- r$skill_log[sk] - d$skill_log[sk]
      num[[paste0("sepd_cov_", m)]] <- pd_se(dc, cl_sc)       # paired SEs clustered by source (register)
      num[[paste0("sepd_c_", m)]] <- pd_se(dk, cl_sk)
      num[[paste0("sepd_l_", m)]] <- pd_se(dl, cl_sk)
      num[[paste0("sepr_cov_", m)]] <- pd_se(dc, rl_sc)       # the same, clustered by relation (secondary rule G)
      num[[paste0("sepr_c_", m)]] <- pd_se(dk, rl_sk)
      num[[paste0("sepr_l_", m)]] <- pd_se(dl, rl_sk)
      num[[paste0("excl_c_", m)]] <- excl(r$skill_crps[sk], cl_sk)
      num[[paste0("excl_l_", m)]] <- excl(r$skill_log[sk], cl_sk)
      # the current rule, recomputed from these numbers exactly as R/check.R lines 1764-1767 do
      trig <- c(abs(mm[["cov"]] - base[["cov"]]) > PC$cur_cov,
                abs(mm[["skc"]] - base[["skc"]]) > PC$cur_skill_se * num[["se_c"]],
                abs(mm[["skl"]] - base[["skl"]]) > PC$cur_skill_se * num[["se_l"]],
                sign(mm[["skc"]]) != sign(base[["skc"]]), sign(mm[["skl"]]) != sign(base[["skl"]]))
      s <- chr[[paste0("sev_", m)]]
      num[[paste0("warn_", m)]] <- as.numeric(s == "warning")
      agree <- agree && identical(any(trig %in% TRUE), s == "warning") && s %in% c("ok", "warning")
    }
    if (cell$tau_mode != "relation") agree <- agree && chr[["sev_loo"]] == "skipped"
    num[["pkg_diff"]] <- diffs
    num[["verdict_agree"]] <- as.numeric(agree)

    # ---- distance of the fit's tau from the truth (the register's power criterion)
    tt <- g$tau_row[sc]
    off <- function(t) ifelse(tt > 0, abs(t / tt - 1) >= PC$crit_rel, t > 0)
    rel <- function(t) if (any(tt > 0)) mean((t[tt > 0] - tt[tt > 0]) / tt[tt > 0]) else NA_real_
    num[c("share_off_dl", "relerr_dl")] <- c(mean(off(d$tau[sc])), rel(d$tau[sc]))
    num[c("share_off_pm", "relerr_pm")] <- c(mean(off(rows$pm$tau[sc])), rel(rows$pm$tau[sc]))

    # ---- oracle scoring: the same rows scored with the true tau
    orc <- NS$score_rows(d, g$tau_row, rep("supplied", nrow(d)), ev, "cumulative")
    num[c("cov_or", "z2_or", "skc_or", "skl_or")] <- means(orc)
    NULL
  }, error = function(e) conditionMessage(e))
  if (!is.null(res)) chr[["error"]] <- substr(res, 1L, 300L)
  num[["secs"]] <- proc.time()[["elapsed"]] - t0
  list(num = num, chr = chr, example = example)
}

# One part of a cell (run on a worker). Writes its file atomically and returns its path.
# The part carries the fingerprint and the invocation that computed it.
run_chunk <- function(task) {
  S <- get(".CHB016", envir = globalenv())
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  s <- advance_substream(cell_stream(task$base_seed, task$cell$cell), task$reps[1L] - 1L)
  out <- vector("list", length(task$reps))
  for (j in seq_along(task$reps)) {
    out[[j]] <- one_program(task$cell, S, s, keep = task$reps[j] <= task$keep)
    s <- parallel::nextRNGSubStream(s)
  }
  part <- list(cell = task$cell$cell, reps = task$reps, fp = task$fp, invocation = task$invocation,
               num = do.call(rbind, lapply(out, `[[`, "num")),
               chr = do.call(rbind, lapply(out, `[[`, "chr")),
               examples = Filter(Negate(is.null), lapply(out, `[[`, "example")))
  tmp <- paste0(task$file, ".tmp", Sys.getpid())
  saveRDS(part, tmp)
  if (file.exists(task$file)) unlink(task$file)
  if (!file.rename(tmp, task$file)) stop("could not write ", task$file)
  task$file
}
chunk_entry <- function(task) run_chunk(task)

# Run on every worker: source this script as a library and build the layouts. Returns the md5 of
# the script file the worker sourced, so that the master can refuse a script edited in between.
worker_init <- function(script, repo) {
  assign("CHB016_AS_LIBRARY", TRUE, envir = globalenv())
  md5 <- unname(tools::md5sum(script))
  sys.source(script, envir = globalenv())
  assign(".CHB016", chb_setup(repo), envir = globalenv())
  md5
}

# Is a part file of an earlier invocation usable? "ok", "missing" or "unreadable" (the file is then
# recomputed). A readable part of another fingerprint or with other replications stops the run.
part_state <- function(task) {
  if (!file.exists(task$file)) return("missing")
  p <- tryCatch(readRDS(task$file), error = function(e) NULL)
  if (is.null(p) || !is.list(p) || is.null(p$num) || is.null(p$reps)) return("unreadable")
  if (!identical(p$fp, task$fp))
    stop("The part file ", task$file, " was computed by another version of run.R, of the package or of the design ",
         "(fingerprint ", p$fp %||% "none", ", now ", task$fp, "). Results of two versions are not mixed: ",
         "use a new --out folder, or delete the file to recompute it.", call. = FALSE)
  if (!identical(as.integer(p$reps), as.integer(task$reps)) || !identical(as.integer(p$cell), as.integer(task$cell$cell)) ||
      nrow(p$num) != length(task$reps))
    stop("The part file ", task$file, " does not hold the replications its name says. Delete it to recompute it.", call. = FALSE)
  "ok"
}

# Reads a finished cell and checks that it belongs to this run.
read_cell <- function(file, cell, mode, base_seed, n, fp) {
  f <- tryCatch(readRDS(file), error = function(e) NULL)
  if (is.null(f) || !is.list(f) || is.null(f$num) || is.null(f$chr))
    stop("The cell file ", file, " cannot be read. Delete it to recompute the cell.", call. = FALSE)
  if (!identical(f$fp, fp))
    stop("The cell file ", file, " was computed by another version of run.R, of the package or of the design ",
         "(fingerprint ", f$fp %||% "none", ", now ", fp, "). Results of two versions are not mixed: ",
         "use a new --out folder, or delete the file to recompute the cell.", call. = FALSE)
  if (!identical(f$mode, mode) || !identical(as.integer(f$base_seed), as.integer(base_seed)) ||
      !identical(as.integer(f$reps), seq_len(n)) || nrow(f$num) != n || !identical(as.integer(f$cell$cell), as.integer(cell)))
    stop("The cell file ", file, " does not hold the ", n, " programs of cell ", cell, " in mode ", mode,
         ". Delete it to recompute the cell.", call. = FALSE)
  f
}

# ------------------------------------------------------------------ aggregation (protocol 6)
rate <- function(x) {
  x <- x[!is.na(x)]
  n <- length(x)
  if (!n) return(c(NA_real_, NA_real_, 0))
  p <- mean(x)
  c(p, sqrt(p * (1 - p) / n), n)
}
avg <- function(x) {
  x <- x[!is.na(x)]
  n <- length(x)
  if (!n) return(c(NA_real_, NA_real_, 0))
  c(mean(x), if (n > 1L) stats::sd(x) / sqrt(n) else NA_real_, n)
}
# Percentile (inverse of the empirical distribution function, so that the share of values
# above it is at most 1 - p).
q1 <- function(x, p) {
  x <- x[!is.na(x)]
  if (length(x)) stats::quantile(x, p, type = 1, names = FALSE) else NA_real_
}
# The same with a bootstrap MC SE (programs resampled within the cell).
qtl <- function(x, p, seed) {
  x <- x[!is.na(x)]
  n <- length(x)
  if (!n) return(c(NA_real_, NA_real_, 0))
  q <- stats::quantile(x, p, type = 1, names = FALSE)
  set.seed(seed)
  b <- vapply(seq_len(PC$boot_B), function(i)
    stats::quantile(x[sample.int(n, n, TRUE)], p, type = 1, names = FALSE), numeric(1))
  c(q, if (all(is.finite(b))) stats::sd(b) else NA_real_, n)
}
# |change| / SE, with 0/0 = 0 (no change at all is not a trigger).
ratio_stat <- function(change, se) {
  a <- abs(change)
  ifelse(is.na(a) | is.na(se), NA_real_, ifelse(a == 0, 0, a / se))
}
# Rounded up to two significant digits (protocol 8, the proposed defaults).
round_up2 <- function(v) {
  if (is.na(v) || v <= 0 || !is.finite(v)) return(v)
  u <- 10^(floor(log10(v)) - 1)
  signif(ceiling(v / u - 1e-9) * u, 2)
}

# Per-program derived quantities for one model (pm or loo).
derive <- function(p, m) {
  g <- function(name) p[[paste0(name, "_", m)]]
  sign_c <- sign(g("skc")) != sign(p$skc_fit)
  sign_l <- sign(g("skl")) != sign(p$skl_fit)
  ec <- g("excl_c") == 1; el <- g("excl_l") == 1
  fc <- p$excl_c_fit == 1; fl <- p$excl_l_fit == 1
  dcov_rows <- g("drows") / p$n_scored             # one division, so equal row counts give equal doubles
  d <- data.frame(
    n_scored = p$n_scored,
    abs_drows = abs(g("drows")),                   # |change in coverage| in rows (whole numbers)
    abs_dcov = abs(g("drows")) / p$n_scored,       # the same as a share of the scored rows
    tcur_c = ratio_stat(g("dskc"), p$se_c), tcur_l = ratio_stat(g("dskl"), p$se_l),
    tpd_c = ratio_stat(g("dskc"), g("sepd_c")), tpd_l = ratio_stat(g("dskl"), g("sepd_l")),
    tpd_cov = ratio_stat(dcov_rows, g("sepd_cov")),
    tpr_c = ratio_stat(g("dskc"), g("sepr_c")), tpr_l = ratio_stat(g("dskl"), g("sepr_l")),
    tpr_cov = ratio_stat(dcov_rows, g("sepr_cov")),
    sign_c = sign_c, sign_l = sign_l,
    new_c = sign_c & xor(fc, ec), new_l = sign_l & xor(fl, el),
    incl_c = sign_c & (fc | ec), incl_l = sign_l & (fl | el),
    both_c = sign_c & fc & ec, both_l = sign_l & fl & el)
  d$trig_cov <- abs(g("dcov")) > PC$cur_cov               # the package's own comparison (difference of two means)
  d$trig_c <- abs(g("dskc")) > PC$cur_skill_se * p$se_c
  d$trig_l <- abs(g("dskl")) > PC$cur_skill_se * p$se_l
  d$sign_any <- d$sign_c | d$sign_l
  d$new_any <- d$new_c | d$new_l
  d$cur <- g("warn") == 1                                  # the package's own verdict
  d$cur_re <- d$trig_cov | d$trig_c | d$trig_l | d$sign_any
  d$only_sign <- d$sign_any & !(d$trig_cov | d$trig_c | d$trig_l)
  d$cs <- d$trig_cov | d$trig_c | d$trig_l | d$new_any     # current thresholds + replacement sign rule
  d$both_any <- d$both_c | d$both_l                        # a sign change with both intervals excluding 0
  d
}

# files: the validated contents of the 15 cell files, in the order of `cells`.
aggregate_cells <- function(files, cells, mode, S) {
  old <- RNGkind()
  on.exit(RNGkind(old[1L], old[2L], old[3L]))
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  base <- PC$base_seed[[mode]] + PC$boot_seed_offset
  n_col <- if (mode == "full") "n_full" else "n_pilot"
  nc <- nrow(cells)
  pos <- function(id) match(id, cells$cell)
  data <- lapply(seq_len(nc), function(i) {
    f <- files[[i]]
    p <- as.data.frame(f$num)
    p$rep <- f$reps
    p$failed <- !is.na(f$chr[, "error"])
    n <- cells[[n_col]][i]
    # Deciding cells: the first half of the programs is the calibration half (thresholds),
    # the second half the evaluation half (rates of the calibrated rules). All other cells give
    # no threshold, so all their programs serve for percentiles and for rates (protocol 5).
    dec <- cells$role[i] == "null_deciding"
    p$cal <- if (dec) p$rep <= n %/% 2L else TRUE
    p$eval <- if (dec) p$rep > n %/% 2L else TRUE
    ns <- unique(p$n_scored[!p$failed])
    list(p = p, ok = !p$failed, dec = dec, n_scored = if (length(ns) == 1L) ns else NA_real_,
         d = lapply(stats::setNames(MODELS, MODELS), function(m) derive(p, m)))
  })
  deciding <- cells$cell[cells$role == "null_deciding"]
  cal_rows <- lapply(data, function(x) which(x$ok & x$p$cal))
  ev_rows <- lapply(data, function(x) which(x$ok & x$p$eval))
  ok_rows <- lapply(data, function(x) which(x$ok))

  # ---- percentiles of every threshold statistic in the deciding cells, on the given rows:
  #      P[[cell]][[model]] is a matrix, statistic x level
  pct <- function(rows) {
    lapply(stats::setNames(deciding, deciding), function(id) {
      r <- rows[[as.character(id)]]
      lapply(stats::setNames(MODELS, MODELS), function(m) {
        D <- data[[pos(id)]]$d[[m]]
        vapply(LEVELS, function(pr) vapply(STAT_COLS, function(col) q1(D[[col]][r], pr), numeric(1)),
               numeric(length(STAT_COLS)))
      })
    })
  }
  # ---- pooled thresholds of one family: per statistic, the largest percentile over the family's
  #      calibration cells. The coverage threshold of a row-count family is kept as rows / scored
  #      rows of the cell that set it; ratio thresholds are cut to 12 significant digits, so the
  #      numbers written to cells.csv are exactly the numbers that are applied.
  thr_of <- function(P, fam, lev, m) {
    F <- FAMILIES[[fam]]
    pick <- function(stat) {
      v <- vapply(F$cal, function(id) P[[as.character(id)]][[m]][stat, lev], numeric(1))
      if (all(is.na(v))) return(c(NA_real_, NA_real_))
      j <- which.max(v)
      c(v[j], F$cal[j])
    }
    a <- pick(F$cov); b <- pick(F$crps); cc <- pick(F$log)
    T <- list(count = F$cov == "dcov", cov = a[1L], crps = signif(b[1L], PC$thr_digits), log = signif(cc[1L], PC$thr_digits),
              cell_cov = a[2L], cell_crps = b[2L], cell_log = cc[2L], cov_rows = NA_real_, cov_n = NA_real_)
    if (T$count) {
      if (!is.na(a[1L])) {
        T$cov_n <- data[[pos(a[2L])]]$n_scored
        T$cov_rows <- round(a[1L] * T$cov_n)
      }
    } else T$cov <- signif(a[1L], PC$thr_digits)
    T
  }
  # ---- which programs of cell i fire, per trigger and for the whole rule
  fire <- function(i, m, T, fam) {
    D <- data[[i]]$d[[m]]
    F <- FAMILIES[[fam]]
    cov <- if (T$count) D$abs_drows * T$cov_n > T$cov_rows * D$n_scored else   # whole numbers: exact
      D[[STAT_COLS[[F$cov]]]] > T$cov
    k <- D[[STAT_COLS[[F$crps]]]] > T$crps
    l <- D[[STAT_COLS[[F$log]]]] > T$log
    list(cov = cov, crps = k, log = l, any = cov | k | l | D$new_any)
  }
  # the proposed defaults of protocol 8: family r rounded up to two digits, one skill threshold
  thr_m <- function(T) list(cov = round_up2(T$cov), skill = max(round_up2(T$crps), round_up2(T$log)))
  fire_m <- function(i, m, Tm) {
    D <- data[[i]]$d[[m]]
    cov <- D$abs_dcov > Tm$cov + 1e-9
    k <- D$tpd_c > Tm$skill
    l <- D$tpd_l > Tm$skill
    list(cov = cov, crps = k, log = l, any = cov | k | l | D$new_any)
  }
  fam_rules <- unlist(lapply(names(FAMILIES), function(fam) vapply(names(LEVELS), function(lev) rule_id(fam, lev), "")))
  thr_rules <- c(fam_rules, "m95", "mB")
  # all thresholds and all firings, given the percentiles P
  apply_rules <- function(P) {
    lapply(stats::setNames(MODELS, MODELS), function(m) {
      res <- list()
      for (fam in names(FAMILIES)) for (lev in names(LEVELS)) {
        T <- thr_of(P, fam, lev, m)
        res[[rule_id(fam, lev)]] <- list(T = T, f = lapply(seq_len(nc), function(i) fire(i, m, T, fam)))
        if (fam == "r") {
          Tm <- thr_m(T)
          res[[paste0("m", lev)]] <- list(T = Tm, f = lapply(seq_len(nc), function(i) fire_m(i, m, Tm)))
        }
      }
      res
    })
  }
  mean_na <- function(x) { x <- x[!is.na(x)]; if (length(x)) mean(x) else NA_real_ }

  # ---- point estimates: thresholds from the calibration halves
  P0 <- pct(stats::setNames(cal_rows[pos(deciding)], deciding))
  A0 <- apply_rules(P0)

  # ---- joint Monte Carlo error of the calibrated rules (protocol 6): the calibration and the
  #      evaluation programs of every deciding cell, and the programs of every other cell, are
  #      resampled; the pooled thresholds and every rate are recomputed.
  trigs <- c("cov", "crps", "log")
  JB <- array(NA_real_, c(PC$joint_B, nc, length(MODELS), length(thr_rules)),
              dimnames = list(NULL, NULL, MODELS, thr_rules))
  JT <- array(NA_real_, c(PC$joint_B, nc, length(MODELS), 2L, 3L), dimnames = list(NULL, NULL, MODELS, c("r95", "rB"), trigs))
  set.seed(PC$base_seed[[mode]] + PC$joint_seed_offset)
  rs <- function(v) if (length(v) > 1L) v[sample.int(length(v), length(v), TRUE)] else v
  for (b in seq_len(PC$joint_B)) {
    cb <- list()
    eb <- vector("list", nc)
    for (i in seq_len(nc)) {
      if (data[[i]]$dec) cb[[as.character(cells$cell[i])]] <- rs(cal_rows[[i]])
      eb[[i]] <- rs(ev_rows[[i]])
    }
    Ab <- apply_rules(pct(cb))
    for (m in MODELS) for (rn in thr_rules) for (i in seq_len(nc)) {
      f <- Ab[[m]][[rn]]$f[[i]]
      JB[b, i, m, rn] <- mean_na(f$any[eb[[i]]])
      if (rn %in% c("r95", "rB")) for (s in trigs) JT[b, i, m, rn, s] <- mean_na(f[[s]][eb[[i]]])
    }
  }
  sd_na <- function(x) if (sum(!is.na(x)) > 1L) stats::sd(x, na.rm = TRUE) else NA_real_

  # ---- one row per cell
  active_m <- function(i, m) !(m == "loo" && cells$tau_mode[i] != "relation")   # tau_hindsight is skipped otherwise
  rule_vec <- function(i, m, rn) {
    d <- data[[i]]$d[[m]]
    x <- if (rn == "cur") d$cur else if (rn == "cs") d$cs else A0[[m]][[rn]]$f[[i]]$any
    if (active_m(i, m)) x else rep(NA, length(x))
  }
  rule_set <- function(i, rn) if (rn %in% c("cur", "cs")) ok_rows[[i]] else ev_rows[[i]]   # thresholds come from the other half
  rows <- lapply(seq_len(nc), function(i) {
    cell <- cells[i, ]
    p <- data[[i]]$p
    ok <- data[[i]]$ok
    exp_or <- expected_oracle_skill(cell, S)
    r <- list(id = PC$id, mode = mode, cell = cell$cell, label = cell$label, role = cell$role,
              layout = cell$layout, commitment = cell$commitment, tau_true = cell$tau_true,
              tau_mode = cell$tau_mode, contam = cell$contam, c_out = cell$c_out,
              null_cell = cell$null_cell, n_reps = cell[[n_col]], n_done = nrow(p),
              n_fail = sum(p$failed), n_cal = length(cal_rows[[i]]), n_eval = length(ev_rows[[i]]),
              pkg_diff_max = if (any(ok)) max(p$pkg_diff[ok]) else NA_real_,
              n_verdict_disagree = sum(p$verdict_agree[ok] != 1),
              n_scored_min = if (any(ok)) min(p$n_scored[ok]) else NA_real_,
              n_scored_max = if (any(ok)) max(p$n_scored[ok]) else NA_real_,
              n_skill_min = if (any(ok)) min(p$n_skill[ok]) else NA_real_,
              n_skill_max = if (any(ok)) max(p$n_skill[ok]) else NA_real_,
              n_clusters = if (any(ok)) max(p$n_clusters[ok]) else NA_real_,
              n_relations = if (any(ok)) max(p$n_relations[ok]) else NA_real_,
              loo_fallback_mean = mean(p$loo_fallback[ok]),
              n_programs_other_warning = sum(p$n_other_warn[ok] > 0),
              exp_oracle_skill_crps = exp_or[["crps"]], exp_oracle_skill_log = exp_or[["log"]])
    k <- 0L
    add <- function(name, v, n = FALSE) {
      r[[name]] <<- v[1L]
      r[[paste0(name, "_mcse")]] <<- v[2L]
      if (n) r[[paste0(name, "_n")]] <<- v[3L]
    }
    addq <- function(name, x, pr) {
      k <<- k + 1L
      add(name, qtl(x, pr, base + 1000L * cell$cell + k))
    }
    for (v in c("cov_or", "z2_or", "skc_or", "skl_or", "cov_fit", "z2_fit", "skc_fit", "skl_fit",
                "se_c", "se_l", "share_off_dl", "relerr_dl", "share_off_pm", "relerr_pm"))
      add(sub("^(cov|z2|skc|skl)_or$", "oracle_\\1", v), avg(p[[v]][ok]))
    # calibration of the fit against the oracle, paired within programs
    add("z2_fit_minus_oracle", avg((p$z2_fit - p$z2_or)[ok]))
    add("cov_fit_minus_oracle", avg((p$cov_fit - p$cov_or)[ok]))
    # how often the fit's CR2 interval of the mean skill excludes 0 (the interval of the sign rule)
    add("excl0_crps_fit", rate(p$excl_c_fit[ok]))
    add("excl0_log_fit", rate(p$excl_l_fit[ok]))
    # the register's power criterion, and the top decile of the share of rows that are off
    crit <- p$share_off_dl >= PC$crit_share
    hi <- crit & p$relerr_dl > 0
    lo <- crit & !(p$relerr_dl > 0)
    add("crit_rate", rate(crit[ok]), n = TRUE)
    r$n_crit_hi <- sum(hi[ok], na.rm = TRUE)
    r$n_crit_lo <- sum(lo[ok], na.rm = TRUE)
    r$top_cut <- q1(p$share_off_dl[ok], PC$top_q)
    top <- p$share_off_dl >= r$top_cut
    add("top_rate", rate(top[ok]), n = TRUE)
    either <- stats::setNames(rep(list(FALSE), length(PRIMARY_RULES)), PRIMARY_RULES)
    for (m in MODELS) {
      d <- data[[i]]$d[[m]]
      active <- active_m(i, m)
      na_if <- function(x) if (active) x else rep(NA, length(x))
      for (v in c("cov", "z2", "dcov", "dskc", "dskl"))
        add(paste0(if (v %in% c("cov", "z2")) "" else "mean_", v, "_", m), avg(na_if(p[[paste0(v, "_", m)]])[ok]))
      add(paste0("z2_", m, "_minus_oracle"), avg(na_if(p[[paste0("z2_", m)]] - p$z2_or)[ok]))
      add(paste0("cov_", m, "_minus_oracle"), avg(na_if(p[[paste0("cov_", m)]] - p$cov_or)[ok]))
      # the current rule and its parts (all programs)
      add(paste0("cur_trig_cov_", m), rate(na_if(d$trig_cov)[ok]))
      add(paste0("cur_trig_crps_", m), rate(na_if(d$trig_c)[ok]))
      add(paste0("cur_trig_log_", m), rate(na_if(d$trig_l)[ok]))
      add(paste0("cur_sign_crps_", m), rate(na_if(d$sign_c)[ok]))
      add(paste0("cur_sign_log_", m), rate(na_if(d$sign_l)[ok]))
      add(paste0("cur_sign_", m), rate(na_if(d$sign_any)[ok]))
      add(paste0("cur_only_sign_", m), rate(na_if(d$only_sign)[ok]))
      add(paste0("new_sign_", m), rate(na_if(d$new_any)[ok]))
      add(paste0("new_sign_incl_", m), rate(na_if(d$incl_c | d$incl_l)[ok]))
      r[[paste0("n_both_excl_", m)]] <- if (active) sum(d$both_any[ok], na.rm = TRUE) else NA_real_
      # percentiles of the threshold statistics: calibration half in deciding cells, all programs elsewhere
      cal <- cal_rows[[i]]
      for (s in names(STAT_COLS)) for (lev in names(LEVELS)) {
        addq(paste0("q", lev, "_", s, "_", m), na_if(d[[STAT_COLS[[s]]]])[cal], LEVELS[[lev]])
        if (s == "dcov") r[[paste0("q", lev, "_dcov_rows_", m)]] <- round(r[[paste0("q", lev, "_dcov_", m)]] * data[[i]]$n_scored)
      }
      # the current yardstick (CHA-063's own criterion): all programs
      addq(paste0("q95_tcur_crps_", m), na_if(d$tcur_c)[ok], PC$q_main)
      addq(paste0("q95_tcur_log_", m), na_if(d$tcur_l)[ok], PC$q_main)
      # the pooled thresholds (the same in every row of the file)
      for (rn in fam_rules) {
        T <- A0[[m]][[rn]]$T
        for (s in trigs) {
          r[[paste0("thr_", rn, "_", s, "_", m)]] <- T[[s]]
          r[[paste0("thr_", rn, "_", s, "_cell_", m)]] <- T[[paste0("cell_", s)]]
        }
        if (T$count) {
          r[[paste0("thr_", rn, "_cov_rows_", m)]] <- T$cov_rows
          r[[paste0("thr_", rn, "_cov_n_", m)]] <- T$cov_n
        }
      }
      for (rn in c("m95", "mB")) {
        r[[paste0("thr_", rn, "_cov_", m)]] <- A0[[m]][[rn]]$T$cov
        r[[paste0("thr_", rn, "_skill_", m)]] <- A0[[m]][[rn]]$T$skill
      }
      # the calibrated rules: rate on the evaluation half (deciding cells) or on all programs,
      # with the binomial MC SE given the thresholds (_mcse) and the joint MC SE (_mcsej)
      ev <- ev_rows[[i]]
      for (rn in thr_rules) {
        x <- na_if(A0[[m]][[rn]]$f[[i]]$any)
        add(paste0(rn, "_warn_", m), rate(x[ev]), n = TRUE)
        r[[paste0(rn, "_warn_", m, "_mcsej")]] <- if (active) sd_na(JB[, i, m, rn]) else NA_real_
      }
      for (rn in c("r95", "rB")) for (s in trigs) {
        add(paste0(rn, "_trig_", s, "_", m), rate(na_if(A0[[m]][[rn]]$f[[i]][[s]])[ev]), n = TRUE)
        r[[paste0(rn, "_trig_", s, "_", m, "_mcsej")]] <- if (active) sd_na(JT[, i, m, rn, s]) else NA_real_
      }
      for (rn in c("cur", "cs")) add(paste0(rn, "_warn_", m), rate(rule_vec(i, m, rn)[ok_rows[[i]]]), n = TRUE)
      # breakdowns of the primary rules
      for (rn in PRIMARY_RULES) {
        x <- rule_vec(i, m, rn)
        in_set <- seq_along(x) %in% rule_set(i, rn)
        add(paste0(rn, "_warn_", m, "_crit"), rate(x[in_set & crit %in% TRUE]), n = TRUE)
        add(paste0(rn, "_warn_", m, "_noncrit"), rate(x[in_set & crit %in% FALSE]), n = TRUE)
        add(paste0(rn, "_warn_", m, "_crit_hi"), rate(x[in_set & hi %in% TRUE]), n = TRUE)
        add(paste0(rn, "_warn_", m, "_crit_lo"), rate(x[in_set & lo %in% TRUE]), n = TRUE)
        add(paste0(rn, "_warn_", m, "_top"), rate(x[in_set & top %in% TRUE]), n = TRUE)
        add(paste0(rn, "_warn_", m, "_rest"), rate(x[in_set & top %in% FALSE]), n = TRUE)
        # missed flips (protocol 6): a sign change with both intervals excluding 0, and no warning
        r[[paste0(rn, "_missed_flip_", m)]] <- if (active) sum((d$both_any & !x)[in_set], na.rm = TRUE) else NA_real_
        # power cells: the difference from the matched null cell, with its MC SE
        nul <- pos(cell$null_cell)
        if (!is.na(nul) && active) {
          x0 <- rule_vec(nul, m, rn)[rule_set(nul, rn)]
          a1 <- rate(x[in_set]); a0 <- rate(x0)
          r[[paste0(rn, "_dnull_", m)]] <- a1[1L] - a0[1L]
          r[[paste0(rn, "_dnull_", m, "_mcse")]] <- if (rn %in% c("cur", "cs")) sqrt(a1[2L]^2 + a0[2L]^2) else
            sd_na(JB[, i, m, rn] - JB[, nul, m, rn])
        } else {
          r[[paste0(rn, "_dnull_", m)]] <- NA_real_
          r[[paste0(rn, "_dnull_", m, "_mcse")]] <- NA_real_
        }
        if (active) either[[rn]] <- either[[rn]] | (x %in% TRUE)
      }
    }
    for (rn in names(either))
      add(paste0(rn, "_warn_either"), rate(either[[rn]][rule_set(i, rn)]), n = TRUE)
    as.data.frame(r, stringsAsFactors = FALSE)
  })
  timing <- data.frame(mode = mode, cell = cells$cell, label = cells$label, programs = cells[[n_col]],
                       secs_per_program = vapply(data, function(x) mean(x$p$secs), numeric(1)),
                       secs_total = vapply(data, function(x) sum(x$p$secs), numeric(1)),
                       wall_secs = vapply(files, function(f) f$wall_secs, numeric(1)),
                       cores = vapply(files, function(f) as.numeric(f$cores), numeric(1)),
                       parts_reused = vapply(files, function(f) as.numeric(f$parts_reused), numeric(1)),
                       stringsAsFactors = FALSE)
  list(cells = do.call(rbind, rows), timing = timing)
}

# ------------------------------------------------------------------ provenance helpers
# An absolute path for a folder that may not exist yet: the nearest existing ancestor is
# resolved, the rest is appended. Nothing is created.
abs_path <- function(p) {
  p <- gsub("\\\\", "/", p)
  rest <- character()
  cur <- p
  while (!file.exists(cur)) {
    nxt <- dirname(cur)
    if (identical(nxt, cur)) break
    rest <- c(basename(cur), rest)
    cur <- nxt
  }
  root <- sub("/+$", "", normalizePath(cur, winslash = "/", mustWork = FALSE))
  paste(c(root, rest), collapse = "/")
}
is_inside <- function(path, dir) {
  a <- paste0(sub("/+$", "", path), "/")
  b <- paste0(sub("/+$", "", dir), "/")
  if (.Platform$OS.type == "windows") { a <- tolower(a); b <- tolower(b) }
  startsWith(a, b)
}
md5_raw <- function(b) {
  if (!"bytes" %in% names(formals(tools::md5sum)))
    stop("run.R needs R 4.5 or later (tools::md5sum(bytes = ))")
  unname(tools::md5sum(bytes = b))
}
# The package source that pkgload::load_all() reads: DESCRIPTION, NAMESPACE and the files under
# R/. md5 of each file with carriage returns removed (so that the line endings of a checkout do
# not matter), and one md5 over the lines "file:md5".
code_fingerprint <- function(repo) {
  files <- c("DESCRIPTION", "NAMESPACE",
             paste0("R/", sort(list.files(file.path(repo, "R"), pattern = "\\.[Rr]$"), method = "radix")))
  md5 <- vapply(files, function(f) {
    b <- readBin(file.path(repo, f), "raw", file.size(file.path(repo, f)))
    md5_raw(b[b != as.raw(13L)])
  }, "")
  list(files = md5, hash = md5_raw(charToRaw(paste(names(md5), md5, sep = ":", collapse = "\n"))))
}
git_line <- function(repo, args) {
  v <- tryCatch(suppressWarnings(system2("git", c("--no-optional-locks", "-C", shQuote(repo), args), stdout = TRUE, stderr = FALSE)),
                error = function(e) NULL)
  if (is.null(v) || !is.null(attr(v, "status"))) NULL else v
}

# ------------------------------------------------------------------ main
main <- function() {
  args <- commandArgs(TRUE)
  repo <- arg_value(args, "repo")
  out <- arg_value(args, "out")
  mode <- arg_value(args, "mode")
  if (is.null(repo) || is.null(out) || is.null(mode) || !mode %in% c("pilot", "full"))
    stop("Usage: Rscript run.R --repo=<package source> --out=<output folder> --mode=pilot|full [--cores=N] [--cells=1,2,...] [--keep-data=K] [--accept-code=<hash>]")
  cores <- as.integer(arg_value(args, "cores", if (mode == "pilot") "2" else "10"))
  keep <- as.integer(arg_value(args, "keep-data", "3"))
  accept <- arg_value(args, "accept-code")
  if (is.na(cores) || cores < 1L) stop("--cores must be a positive whole number")
  repo <- normalizePath(repo, winslash = "/", mustWork = TRUE)
  # nothing is created before the output folder is known to lie outside the repository
  if (is_inside(abs_path(out), repo)) stop("--out must not lie inside the repository")
  dir.create(file.path(out, "cells"), recursive = TRUE, showWarnings = FALSE)
  out <- normalizePath(out, winslash = "/", mustWork = TRUE)
  if (is_inside(out, repo)) stop("--out must not lie inside the repository")
  marker <- file.path(out, "MODE.txt")
  if (file.exists(marker)) {
    if (!identical(readLines(marker, n = 1L), mode))
      stop("The output folder already holds a '", readLines(marker, n = 1L), "' run; use another folder for mode = ", mode)
  } else writeLines(mode, marker)
  script <- script_path()
  script_md5 <- unname(tools::md5sum(script))        # the code this invocation runs, read before anything else
  started <- Sys.time()
  invocation <- paste0(format(started, "%Y-%m-%d %H:%M:%S"), " pid ", Sys.getpid())
  cells <- cell_table()
  n_col <- if (mode == "full") "n_full" else "n_pilot"
  want <- arg_value(args, "cells")
  want <- if (is.null(want)) cells$cell else as.integer(strsplit(want, ",", fixed = TRUE)[[1L]])
  if (anyNA(want) || !all(want %in% cells$cell)) stop("--cells must list cell numbers between 1 and ", nrow(cells))
  base_seed <- PC$base_seed[[mode]]
  log <- function(...) {
    line <- paste0(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "  ", sprintf(...))
    cat(line, "\n", sep = "")
    cat(line, "\n", sep = "", file = file.path(out, "run_log.txt"), append = TRUE)
  }
  log("start: mode = %s, cores = %d, cells = %s", mode, cores, paste(want, collapse = ","))

  # ---- the package source must be the one the protocol was written for
  code <- code_fingerprint(repo)
  code_note <- "equal to the protocol's"
  if (!identical(code$hash, PC$code_hash)) {
    changed <- union(names(code$files)[!names(code$files) %in% names(PC$code_md5)],
                     names(PC$code_md5)[is.na(code$files[names(PC$code_md5)]) | code$files[names(PC$code_md5)] != PC$code_md5])
    if (is.null(accept) || !identical(accept, code$hash))
      stop("The package source under --repo is not the one the protocol was written for (hash ", code$hash, ", protocol ",
           PC$code_hash, "). Changed, new or missing: ", paste(changed, collapse = ", "),
           ". Check out the protocol's commit, or amend the protocol (section 10) and rerun with --accept-code=", code$hash, call. = FALSE)
    code_note <- paste0("DIFFERS from the protocol's (", PC$code_hash, "); accepted with --accept-code; changed: ", paste(changed, collapse = ", "))
  }
  S <- chb_setup(repo)
  desc <- read.dcf(file.path(repo, "DESCRIPTION"))
  fp <- md5_raw(charToRaw(paste(script_md5, code$hash, S$tpb$md5, mode, base_seed, R.version.string, sep = "|")))
  commit <- git_line(repo, c("rev-parse", "HEAD"))
  dirty <- git_line(repo, c("status", "--porcelain"))
  prov <- list(fp = fp, invocation = invocation, script = script, script_md5 = script_md5, code_hash = code$hash,
               tpb_md5 = S$tpb$md5, r_version = R.version.string, package = paste(desc[1L, "Package"], desc[1L, "Version"]),
               repo = repo, git_commit = if (length(commit) == 1L) commit else "not available",
               tree = if (is.null(dirty)) "unknown" else if (length(dirty)) "has uncommitted changes" else "clean",
               cores = cores)

  cell_file <- function(id) file.path(out, "cells", sprintf("cell_%02d.rds", id))
  n_of <- function(id) cells[[n_col]][cells$cell == id]
  # ---- finished cells are read and checked now: a cell of another fingerprint stops the run
  finished <- list()
  for (id in cells$cell) if (file.exists(cell_file(id)))
    finished[[as.character(id)]] <- read_cell(cell_file(id), id, mode, base_seed, n_of(id), fp)
  todo <- want[!as.character(want) %in% names(finished)]
  for (id in setdiff(want, todo)) log("cell %2d: finished earlier, skipped", id)
  csv <- file.path(out, "cells.csv")
  manifest <- file.path(out, "manifest.txt")
  will_be_complete <- all(as.character(cells$cell) %in% c(names(finished), as.character(todo)))
  if (!length(todo) && (!will_be_complete || file.exists(csv))) {
    # nothing to compute and nothing to aggregate: every output is left as it is
    log("end: nothing to do (%d of %d cells are finished%s); no output was changed", length(finished), nrow(cells),
        if (will_be_complete) "; cells.csv exists" else "; cells.csv is written when all are")
    return(invisible())
  }

  # ---- manifest: a header once, then one block per invocation that computes or aggregates
  mline <- function(...) cat(paste0(..., "\n"), file = manifest, append = TRUE, sep = "")
  if (!file.exists(manifest)) {
    mline("test: ", PC$id, " (tau_sensitivity and tau_hindsight triggers of qtp_check())")
    mline("mode: ", mode)
    mline("programs planned: ", sum(cells[[n_col]]), " in ", nrow(cells), " cells")
    mline("seed scheme: L'Ecuyer-CMRG; base seed ", base_seed, " (", mode, "); cell c = stream c ",
          "(nextRNGStream applied c times to set.seed(base)); replication r = substream r of the cell's stream ",
          "(nextRNGSubStream applied r - 1 times); bootstrap MC SEs of percentiles: Mersenne-Twister, set.seed(base + ",
          PC$boot_seed_offset, " + 1000 * cell + index of the percentile); joint bootstrap of the calibrated rules: ",
          "Mersenne-Twister, set.seed(base + ", PC$joint_seed_offset, ")")
  }
  mline("")
  mline("--- invocation ", invocation, " (mode ", mode, ")")
  mline("start: ", format(started, "%Y-%m-%d %H:%M:%S"))
  mline("cores: ", cores)
  mline("cells requested: ", paste(want, collapse = ","), "; to compute: ", if (length(todo)) paste(todo, collapse = ",") else "none (aggregation only)")
  mline("R: ", prov$r_version)
  mline("package: ", prov$package, " (DESCRIPTION of --repo)")
  mline("repo: ", repo)
  mline("git commit of --repo: ", prov$git_commit)
  mline("working tree of --repo: ", prov$tree)
  mline("package source hash (DESCRIPTION, NAMESPACE, R/): ", code$hash, " (", code_note, ")")
  mline("inst/extdata/tpb.csv md5: ", S$tpb$md5)
  mline("script: ", script, " (md5 ", script_md5, ")")
  # the rule files beside this script, as they are when this invocation starts (record only)
  for (f in c("protocol.md", "verdict.R", "crosscheck.R")) {
    p <- file.path(dirname(script), f)
    mline(f, " md5 (beside the script): ", if (file.exists(p)) unname(tools::md5sum(p)) else "not found")
  }
  mline("fingerprint: ", fp)
  mline("command line: ", paste(commandArgs(FALSE), collapse = " "))
  si <- Sys.info()
  mline("machine: ", si[["sysname"]], " ", si[["release"]], " ", si[["machine"]], "; cores: ",
        parallel::detectCores(logical = FALSE), " physical, ", parallel::detectCores(logical = TRUE), " logical")
  mline("part size: ", if (mode == "pilot") "ceiling(programs / 4)" else "20 programs (TPB layout), 50 (regular layouts)",
        "; sessionInfo.txt describes the master process only")

  # Workers are started only when a part has to be computed.
  cl <- NULL
  on.exit(if (!is.null(cl)) parallel::stopCluster(cl), add = TRUE)
  ready <- FALSE
  start_workers <- function() {
    if (ready) return(invisible())
    if (cores > 1L) {
      cl <<- parallel::makeCluster(cores)
      got <- unlist(parallel::clusterCall(cl, worker_init, script, repo))
      if (!all(got == script_md5))
        stop("run.R was changed after this invocation started (the workers read another file than the master). Nothing was computed; start again.")
    } else {
      if (!identical(unname(tools::md5sum(script)), script_md5))
        stop("run.R was changed after this invocation started. Nothing was computed; start again.")
      assign(".CHB016", S, envir = globalenv())
    }
    ready <<- TRUE
    invisible()
  }

  ran <- integer()
  for (id in todo) {
    cell <- as.list(cells[cells$cell == id, ])
    n <- cell[[n_col]]
    # The part size does not depend on --cores, and a part file is named by its replications,
    # so a rerun with another number of cores reuses the finished parts correctly.
    size <- if (mode == "pilot") max(1L, as.integer(ceiling(n / 4))) else
      if (cell$layout == "TPB") 20L else 50L
    starts <- seq(1L, n, by = size)
    parts <- file.path(out, "cells", sprintf("cell_%02d.parts", id))
    dir.create(parts, showWarnings = FALSE)
    tasks <- lapply(seq_along(starts), function(j) {
      reps <- starts[j]:min(n, starts[j] + size - 1L)
      list(cell = cell, reps = reps, base_seed = base_seed, keep = keep, fp = fp, invocation = invocation,
           file = file.path(parts, sprintf("part_%05d_%05d.rds", reps[1L], reps[length(reps)])))
    })
    state <- vapply(tasks, part_state, "")
    for (t in tasks[state == "unreadable"]) {
      log("cell %2d: the part file %s cannot be read (an interrupted write); it is deleted and recomputed", id, basename(t$file))
      unlink(t$file)
    }
    todo_part <- state != "ok"
    t0 <- proc.time()[["elapsed"]]
    if (any(todo_part)) {
      start_workers()
      if (is.null(cl)) for (t in tasks[todo_part]) run_chunk(t) else
        invisible(parallel::clusterApplyLB(cl, tasks[todo_part], chunk_entry))
    }
    part <- lapply(tasks, function(t) {
      p <- tryCatch(readRDS(t$file), error = function(e) NULL)
      if (is.null(p)) stop("The part file ", t$file, " cannot be read. Delete it and rerun.", call. = FALSE)
      p
    })
    res <- list(cell = cell, mode = mode, base_seed = base_seed, reps = unlist(lapply(part, `[[`, "reps")),
                num = do.call(rbind, lapply(part, `[[`, "num")), chr = do.call(rbind, lapply(part, `[[`, "chr")),
                examples = unlist(lapply(part, `[[`, "examples"), recursive = FALSE),
                wall_secs = proc.time()[["elapsed"]] - t0, parts_reused = sum(!todo_part), cores = cores,
                fp = fp, prov = prov, part_invocations = unique(vapply(part, function(p) p$invocation %||% NA_character_, "")))
    stopifnot(identical(res$reps, seq_len(n)), nrow(res$num) == n)
    tmp <- paste0(cell_file(id), ".tmp")
    saveRDS(res, tmp)
    if (!file.rename(tmp, cell_file(id))) stop("could not write ", cell_file(id))
    unlink(parts, recursive = TRUE)
    finished[[as.character(id)]] <- res
    ran <- c(ran, id)
    log("cell %2d (%s): %d programs, %d failed, %.0f s wall, %.2f s per program (%d of %d parts reused)",
        id, cell$label, n, sum(!is.na(res$chr[, "error"])), res$wall_secs, mean(res$num[, "secs"]),
        sum(!todo_part), length(tasks))
  }

  if (!all(as.character(cells$cell) %in% names(finished))) {
    mline("end: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "; cells computed: ", if (length(ran)) paste(ran, collapse = ",") else "none",
          "; ", length(finished), " of ", nrow(cells), " cells are finished")
    log("end: %d of %d cells are finished; cells.csv is written when all are", length(finished), nrow(cells))
    return(invisible())
  }
  files <- finished[as.character(cells$cell)]
  agg <- aggregate_cells(files, cells, mode, S)
  # Provenance in cells.csv itself (make-ready pass, 2026-12-18): the md5 of this script, the base
  # seed, the package source hash, the md5 of tpb.csv and the fingerprint shared by every cell file
  # (read_cell() has refused any other). verdict.R compares them with the values it pins.
  agg$cells <- data.frame(agg$cells, run_md5 = script_md5, base_seed = base_seed, code_hash = code$hash,
                          tpb_md5 = S$tpb$md5, fingerprint = fp, stringsAsFactors = FALSE, check.names = FALSE)
  utils::write.csv(agg$cells, csv, row.names = FALSE, na = "NA")
  utils::write.csv(agg$timing, file.path(out, "timing.csv"), row.names = FALSE, na = "NA")
  # per-program failures and unexpected warnings, for the record
  fails <- do.call(rbind, lapply(files, function(f) {
    bad <- which(!is.na(f$chr[, "error"]) | !is.na(f$chr[, "other_warning"]))
    if (!length(bad)) return(NULL)
    data.frame(mode = mode, cell = f$cell$cell, rep = f$reps[bad], error = f$chr[bad, "error"],
               other_warning = f$chr[bad, "other_warning"], stringsAsFactors = FALSE)
  }))
  # (with no failure the file holds the header only; its mode is in manifest.txt and in MODE.txt)
  utils::write.csv(if (is.null(fails)) data.frame(mode = character(), cell = integer(), rep = integer(), error = character(),
                                                  other_warning = character()) else fails,
                   file.path(out, "failures.csv"), row.names = FALSE)
  utils::write.csv(cbind(mode = mode, S$tpb$truth), file.path(out, "truth_tpb.csv"), row.names = FALSE)
  writeLines(c(paste0("mode: ", mode), utils::capture.output(print(utils::sessionInfo()))), file.path(out, "sessionInfo.txt"))
  first <- tryCatch(substr(readLines(file.path(out, "run_log.txt"), n = 1L), 1L, 19L), error = function(e) NA_character_)
  ended <- Sys.time()
  mline("end: ", format(ended, "%Y-%m-%d %H:%M:%S"), "; cells computed: ", if (length(ran)) paste(ran, collapse = ",") else "none",
        "; all ", nrow(cells), " cells are finished")
  mline("")
  mline("=== complete (mode ", mode, "), written by invocation ", invocation)
  mline("first start (any invocation): ", first, "; end: ", format(ended, "%Y-%m-%d %H:%M:%S"))
  mline("programs: ", sum(cells[[n_col]]), " in ", nrow(cells), " cells; failed programs: ", sum(agg$cells$n_fail),
        "; programs with an unexpected warning: ", sum(agg$cells$n_programs_other_warning))
  mline("compute: ", round(sum(agg$timing$secs_total)), " s summed over programs; ", round(sum(agg$timing$wall_secs)), " s wall summed over cells")
  mline("fingerprints of the cell files: ", paste(unique(vapply(files, function(f) f$fp, "")), collapse = ", "),
        " (one value: all cells were computed with the same script, package source, data file, mode, seed and R)")
  mline("per cell: cell | programs | failed | cores | wall s | parts reused | computed by invocation(s)")
  for (f in files)
    mline(sprintf("  %2d | %5d | %d | %d | %.0f | %d | %s", f$cell$cell, nrow(f$num), sum(!is.na(f$chr[, "error"])), as.integer(f$cores),
                  f$wall_secs, as.integer(f$parts_reused), paste(f$part_invocations, collapse = "; ")))
  mline("cells.csv md5: ", unname(tools::md5sum(csv)), " (the file holds no timing; timing.csv does)")
  log("end: all %d cells finished; cells.csv (md5 %s), timing.csv, failures.csv, truth_tpb.csv, sessionInfo.txt and manifest.txt written",
      nrow(cells), unname(tools::md5sum(csv)))
  invisible()
}

if (!exists("CHB016_AS_LIBRARY", envir = globalenv())) main()
