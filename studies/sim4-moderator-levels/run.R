# sim4-moderator-levels. Are moderator levels valid tests? Simulation of entry 22-1.
# Protocol: protocol.md in this folder (sections are cited below as "P3", "P5", ...).
#
# Rscript run.R --repo=<package source> --out=<output root> --mode=smoke|full [--cores=N]
#               [--cells=<cell ids, comma separated>] [--seedset=1|2]
# Rscript run.R --repo=<package source> --mode=pins       (prints the lines of pins.txt; FREEZE.md)
# Rscript run.R --repo=<package source> --mode=constants  (prints the sheet constants; P11, rule 5)
#
# Reads from --repo: the package code (pkgload::load_all), inst/extdata/tpb.csv and
# data-raw/tpb-moderator-levels.csv; for the identity of the run, the md5 sums of DESCRIPTION,
# NAMESPACE and R/*.R and the git commit (read-only git calls). Nothing else.
# Full mode needs pins.txt beside this file (written at the freeze, FREEZE.md) and stops unless
# the md5 of protocol.md, run.R, verdict.R and crosscheck.R, the package fingerprint, and the md5
# of the two data files equal it. No option overrides a pin.
# R's session folder must not lie under C:/Users: set TMPDIR, TMP and TEMP (FREEZE.md); every
# script stops otherwise. All hashes are computed in memory.
# --out: full mode only under C:/qtpR-sim/out-sim4/full; smoke mode only under C:/qtpR-sim/out-sim4/
# and never under .../full.
# --cells=<ids> computes those cells alone (every program has its own seed, so the numbers are
# those of a whole run). --seedset=2 is the one reseed that P10 allows after a chance failure
# of gate G4; it writes beside the first results and never replaces them.
# Writes only under --out:
#   setup.rds, truth.csv      the layout, the truth table, the spreads and gate G1 (written once)
#   units/s<k>_c<cc>_b<bbb>.rds  one file per finished (cell, block); a rerun skips finished units
#                             whose identity matches and stops on a unit whose identity differs
#   raw/s<k>_c<cc>_b<bbb>.rds the simulated values of blocks 1 and 2 (read by crosscheck.R);
#                             written before the unit file; both written to a temporary name first
#   manifest.txt              one block per invocation ("started", "ended")
#   sessionInfo.txt, timing_*.csv
# Smoke mode (P13) uses the smoke seed base, 2 blocks of 3 programs per cell, and prints only run
# times, object shapes and structural assertions. Two invocations must not write to the same
# output folder at the same time.
# Sourcing this file with .sim4_source_only set to TRUE defines the functions and runs nothing.

## ------------------------------------------------------------------ constants (P4-P11)
# The block "sheet constants" holds the values that describe the sheet with md5 tpb_md5. In the
# rule-5 rerun on the release sheet these lines, and only these, are replaced by the output of
# --mode=constants on the release sheet (P2, FREEZE.md section 8; sim3 ruling N1, option b).
K <- list(
  ## sheet constants (begin)
  tpb_md5 = "5862b108056e5f70d1bdf864b62d001f",     # rule 5: the sheet before the label changes
  levels_md5 = "c3d70b799e5132697767898618130dbe",  # data-raw/tpb-moderator-levels.csv
  n_levels = 93L,
  counts = c(L = 345L, O = 282L, A = 264L, B = 363L, d1 = 325L, d2 = 275L, oracle = 282L,
             oracle_L = 345L, Lsh = 345L),         # gate G7: scored rows of every program
  g1 = list(L = c(n = 345, skill = -.023070, se = .003156, cov = .959420),
            A = c(n = 264, skill = -.020717, se = .002436, cov = .962121)),
  ## sheet constants (end)
  commit = "d49a65a",                               # recorded; the pins are what is enforced
  seed_base = c(`1` = 220000000, `2` = 260000000),  # full run; set 2 only for the one reseed (P10)
  seed_smoke = 990000000,                           # never used by the full run
  blocks = c(full = 200L, smoke = 2L),              # outer blocks per cell (P9)
  inner = c(full = 100L, smoke = 3L),               # programs per block (P9)
  check_inner = c(full = 10L, smoke = 2L),          # programs per block that also run qtp_check() (P9)
  g2_inner = c(full = 2L, smoke = 1L),              # programs of block 1 checked against qtp() (G2)
  raw_blocks = 2L,                                  # blocks whose simulated values are saved
  spreads = c("0", "0.04", "0.08", "0.16", "sheet"),
  omegas = c(0, .5, .9),
  deps = c("independent", "complete"),
  # reviews whose overlap is fixed in every cell (P5; ruling R3 of P18): Li et al. (2019), the
  # categories share no articles; McEachan et al. (2011), behaviour types split the studies into
  # separate sets (five papers count under two types, tools/data-design-22.md item 1)
  fixed_omega = c(McEachan2011 = 0, Li2019 = 0),
  g1_tol = 5e-7, g2_tol = 1e-10, spread_tol = 5e-5,
  out_full = "c:/qtpr-sim/out-sim4/full", out_root = "c:/qtpr-sim/out-sim4/",
  level_sources = c("McEachan2011", "Somoray2024", "Li2019"),
  # warnings recorded per program (P7): "_any" = a warning or serious flag anywhere
  chk_any = c("coverage_narrow", "coverage_wide", "ref_coverage_narrow", "ref_coverage_wide",
              "tails_commitment", "tails_reference", "scale_bounds", "tau_dl_outside_ci",
              "tau_estimator_ratio", "tau_influential_row", "tau_k_small", "icc_z", "cluster_df"),
  # "_lev9" = a warning in one of the 9 labels that hold levels
  chk_lev9 = c("tau_dl_outside_ci", "tau_estimator_ratio", "tau_influential_row"),
  # "_note" = a note or worse (checks that never warn)
  chk_note = c("few_clusters_relation", "icc_skill", "pit_commitment", "pit_reference"))
K$procs_levels <- c("L", "O", "A", "B", "d1", "d2", "oracle", "Lsh")
K$procs_K <- c("L", "A", "oracle_L")
K$proc_code <- c(L = 1, O = 2, A = 3, B = 4, d1 = 5, d2 = 6, oracle = 7, oracle_L = 8, Lsh = 9)
# The per-group spreads of the "sheet" cells at overlap 0 (DerSimonian-Laird tau of the printed
# levels), as P5 lists them; setup_layout() recomputes them and stops on a difference > spread_tol.
K$sheet_spread0 <- c(
  "McEachan2011|Att_to_Beh" = .0202, "McEachan2011|Att_to_Int" = 0, "McEachan2011|Int_to_Beh" = .0442,
  "McEachan2011|PastBeh_to_Beh" = .1132, "McEachan2011|PastBeh_to_Int" = .1591,
  "McEachan2011|PBC_to_Beh" = .0491, "McEachan2011|PBC_to_Int" = 0, "McEachan2011|SN_to_Beh" = .0222,
  "McEachan2011|SN_to_Int" = .0373, "Somoray2024|Att_to_Beh" = .0727, "Somoray2024|Att_to_Int" = .0490,
  "Somoray2024|Int_to_Beh" = 0, "Somoray2024|PBC_to_Beh" = .0368, "Somoray2024|PBC_to_Int" = 0,
  "Somoray2024|SN_to_Beh" = .0995, "Somoray2024|SN_to_Int" = 0, "Li2019|Int_to_Beh" = .0995,
  "Li2019|PBC_to_Beh" = .0584)

## ------------------------------------------------------------------ design (P5)
design <- function() {
  g <- expand.grid(spread = K$spreads, omega = K$omegas, dep = K$deps, stringsAsFactors = FALSE)
  g$mode <- "levels"
  g <- rbind(g, data.frame(spread = "0", omega = 0, dep = "independent", mode = "K"))
  g$cell <- seq_len(nrow(g))
  g$check <- g$mode == "levels" & g$spread == "0"
  g$role <- ifelse(g$mode == "K", "control K (deciding, comparator A)", ifelse(g$spread == "0" & g$omega == 0 &
                   g$dep == "independent", "control C0 (deciding)", "deciding"))
  g[c("cell", "mode", "spread", "omega", "dep", "check", "role")]
}

## ------------------------------------------------------------------ arguments and guards
tmp_guard <- function() {
  td <- tolower(normalizePath(tempdir(), winslash = "/", mustWork = FALSE))
  if (startsWith(td, "c:/users"))
    stop("R's session folder lies under C:/Users; set TMPDIR, TMP and TEMP to C:/qtpR-sim/tmp (FREEZE.md)", call. = FALSE)
  invisible(TRUE)
}
parse_args <- function(a) {
  get <- function(key, default = NULL) {
    hit <- grep(paste0("^--", key, "="), a, value = TRUE)
    if (length(hit) > 1L) stop("--", key, " given more than once", call. = FALSE)
    if (length(hit)) sub(paste0("^--", key, "="), "", hit[1L]) else default
  }
  out <- list(repo = get("repo"), out = get("out"), mode = get("mode"),
              cores = as.integer(get("cores", "1")), cells = get("cells"),
              seedset = get("seedset", "1"))
  if (out$mode %in% c("pins", "constants") && !is.null(out$repo)) out$out <- NA_character_
  if (is.null(out$repo) || is.null(out$out) || !out$mode %in% c("smoke", "full", "pins", "constants"))
    stop("usage: Rscript run.R --repo=<package source> --out=<output root> --mode=smoke|full ",
         "[--cores=N] [--cells=ids] [--seedset=1|2]; or Rscript run.R --repo=<package source> --mode=pins|constants", call. = FALSE)
  if (!out$seedset %in% c("1", "2")) stop("--seedset must be 1 or 2", call. = FALSE)
  if (out$mode == "smoke" && out$seedset != "1") stop("--seedset applies to the full run only", call. = FALSE)
  out$repo <- normalizePath(out$repo, winslash = "/", mustWork = TRUE)
  if (out$mode %in% c("smoke", "full")) {
    o <- paste0(tolower(normalizePath(out$out, winslash = "/", mustWork = FALSE)), "/")
    full_ok <- startsWith(o, paste0(K$out_full, "/"))
    if (out$mode == "full" && !full_ok) stop("full mode writes only under C:/qtpR-sim/out-sim4/full", call. = FALSE)
    if (out$mode == "smoke" && (full_ok || !startsWith(o, K$out_root) || o == K$out_root))
      stop("smoke mode writes only under C:/qtpR-sim/out-sim4/<folder>, never under .../full", call. = FALSE)
  }
  out
}

## ------------------------------------------------------------------ identity (P11)
md5 <- function(path) unname(tools::md5sum(path))
md5_nocr <- function(path) {
  b <- readBin(path, "raw", file.info(path)$size)
  unname(tools::md5sum(bytes = b[b != as.raw(13L)]))
}
# md5 over "name md5" lines of DESCRIPTION, NAMESPACE and R/*.R, carriage returns removed.
pkg_fingerprint <- function(repo) {
  files <- c("DESCRIPTION", "NAMESPACE", sort(list.files(file.path(repo, "R"), pattern = "[.]R$")))
  paths <- ifelse(files %in% c("DESCRIPTION", "NAMESPACE"), file.path(repo, files), file.path(repo, "R", files))
  lines <- paste(files, vapply(paths, md5_nocr, ""))
  unname(tools::md5sum(bytes = charToRaw(paste0(paste(lines, collapse = "\n"), "\n"))))
}
study_dir <- function() {
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f)) dirname(normalizePath(f[1L], winslash = "/")) else getwd()
}
identity_now <- function(repo, here) {
  list(run_md5 = md5(file.path(here, "run.R")),
       verdict_md5 = if (file.exists(file.path(here, "verdict.R"))) md5(file.path(here, "verdict.R")) else NA,
       protocol_md5 = if (file.exists(file.path(here, "protocol.md"))) md5(file.path(here, "protocol.md")) else NA,
       crosscheck_md5 = if (file.exists(file.path(here, "crosscheck.R"))) md5(file.path(here, "crosscheck.R")) else NA,
       fingerprint = pkg_fingerprint(repo),
       tpb_md5 = md5(file.path(repo, "inst/extdata/tpb.csv")),
       levels_md5 = md5(file.path(repo, "data-raw/tpb-moderator-levels.csv")),
       commit = tryCatch(system2("git", c("-C", shQuote(repo), "rev-parse", "HEAD"), stdout = TRUE,
                                 stderr = FALSE)[1L], error = function(e) NA_character_),
       r_version = R.version.string)
}
read_pins <- function(here) {
  f <- file.path(here, "pins.txt")
  if (!file.exists(f)) return(NULL)
  x <- strsplit(trimws(readLines(f, warn = FALSE)), "[[:space:]]+")
  x <- x[lengths(x) == 2L]
  stats::setNames(vapply(x, `[`, "", 2L), vapply(x, `[`, "", 1L))
}
check_pins <- function(id, here) {
  p <- read_pins(here)
  if (is.null(p)) stop("full mode needs pins.txt beside run.R (written at the freeze; FREEZE.md)", call. = FALSE)
  want <- c(protocol.md = id$protocol_md5, run.R = id$run_md5, verdict.R = id$verdict_md5,
            crosscheck.R = id$crosscheck_md5, pkg_fingerprint = id$fingerprint,
            tpb_md5 = id$tpb_md5, levels_md5 = id$levels_md5)
  bad <- names(want)[is.na(p[names(want)]) | p[names(want)] != want]
  if (length(bad)) stop("pins.txt does not match: ", paste(bad, collapse = ", "), call. = FALSE)
  invisible(TRUE)
}

## ------------------------------------------------------------------ fast scoring path (P7)
# The package's own internal functions, composed as qtp() composes them (R/program.R). Gate G2
# compares the result with qtp() and qtp_aggregate() on simulated programs.
fast_score <- function(d, tau_vec = NULL) {
  usable <- evidence_rows(d)
  tv <- if (is.null(tau_vec)) resolve_tau("relation", d, usable)$tau else tau_vec
  stated <- ifelse(is.na(d$delta_se), 0, d$delta_se)
  csd <- ifelse(is.na(d$delta), NA_real_, sqrt(stated^2 + d$anchor_tau_share * tv^2))
  a <- qtp_accuracy(d$estimate, d$se, d$delta, csd, tv)
  ref <- reference_forecast(d$year, d$estimate, d$se, d$relation, tv, usable)
  r <- qtp_accuracy(d$estimate, d$se, ref$ref_delta, ref$ref_delta_se, tv)
  list(z = a$z, cov = a$covered_95, crps = a$crps, skill = r$crps - a$crps, rcov = r$covered_95,
       skill_log = a$log_score - r$log_score, tau = tv)
}

measure_names <- function(lev9) c("n", "cov", "cov_lev", "cov_ovr", "cov_oth9", "cov_rest", "rcov", "rcov_oth9",
                                  "mz", "mz2", "mz2_lev", "skill", "se", "slog", "slog_se", "n_src",
                                  paste0("covlab_", lev9), paste0("covlo_", lev9), paste0("tau_", lev9))
mean_na <- function(x) if (length(x) && any(!is.na(x))) mean(x, na.rm = TRUE) else NA_real_
measures <- function(d, s, tp, lev9) {
  sc <- d$included & !is.na(s$crps)
  inc <- d$included
  sk <- s$skill[inc]
  ok <- !is.na(sk)
  rk <- inc & !is.na(s$skill)                           # rows with skill: the reference forecaster's rows
  oth9 <- tp$in9 & !tp$is_lev & !tp$is_ovr
  c(n = sum(sc), cov = mean_na(s$cov[sc]), cov_lev = mean_na(s$cov[sc & tp$is_lev]),
    cov_ovr = mean_na(s$cov[sc & tp$is_ovr]), cov_oth9 = mean_na(s$cov[sc & oth9]),
    cov_rest = mean_na(s$cov[sc & !tp$in9]), rcov = mean_na(s$rcov[rk]), rcov_oth9 = mean_na(s$rcov[rk & oth9]),
    mz = mean_na(s$z[sc]), mz2 = mean_na(s$z[sc]^2),
    mz2_lev = mean_na(s$z[sc & tp$is_lev]^2), skill = mean_na(sk),
    se = cluster_se(sk, d$source_id[inc]), slog = mean_na(s$skill_log[inc]),
    slog_se = cluster_se(s$skill_log[inc], d$source_id[inc]),
    n_src = length(unique(d$source_id[inc][ok])),
    stats::setNames(vapply(lev9, function(r) mean_na(s$cov[sc & d$relation == r]), 0), paste0("covlab_", lev9)),
    stats::setNames(vapply(lev9, function(r) mean_na(s$cov[sc & d$relation == r & (tp$is_lev | tp$is_ovr)]), 0),
                    paste0("covlo_", lev9)),
    stats::setNames(vapply(lev9, function(r) s$tau[match(r, d$relation)], 0), paste0("tau_", lev9)))
}

## ------------------------------------------------------------------ layout and truth (P4)
# Expected Cochran Q of one level group's printed levels, without the spread term, when the
# sampling errors of its levels are equicorrelated with correlation om (P5, the "sheet" spread).
q_err <- function(se, om) {
  a <- 1 / se^2
  w <- a / sum(a)
  k <- length(se)
  Sig <- om * tcrossprod(se) + (1 - om) * diag(se^2, k)
  M <- diag(k) - matrix(w, k, k, byrow = TRUE)
  sum(a * diag(M %*% Sig %*% t(M)))
}
# The spread that makes the expected Q under the centred, correlated model equal the sheet's Q.
# At om = 0 it is the DerSimonian-Laird tau.
spread_at <- function(y, se, om) {
  a <- 1 / se^2
  Q <- sum(a * (y - sum(a * y) / sum(a))^2)
  sqrt(max(0, (Q - q_err(se, om)) / (sum(a) - sum(a^2) / sum(a))))
}
setup_layout <- function(repo, check_spreads = TRUE) {
  tpb <- qtp_read(file.path(repo, "inst/extdata/tpb.csv"))
  if (md5(file.path(repo, "inst/extdata/tpb.csv")) != K$tpb_md5) stop("tpb.csv md5 differs from the pin", call. = FALSE)
  lvf <- utils::read.csv(file.path(repo, "data-raw/tpb-moderator-levels.csv"), stringsAsFactors = FALSE)
  fit0 <- suppressWarnings(qtp(tpb, commitment = "provided"))
  d0 <- fit0$rows
  stopifnot(nrow(d0) == nrow(tpb), identical(d0$source_id, tpb$source_id), identical(d0$relation, tpb$relation))
  lev <- !is.na(tpb$moderator_level) & tpb$moderator_level != ""
  if (!setequal(which(lev), lvf$row) || sum(lev) != K$n_levels) stop("moderator_level column and levels file disagree", call. = FALSE)
  sc0 <- d0$included & !is.na(d0$crps)
  labs <- sort(unique(d0$relation[sc0]))
  bench <- !is.na(d0$anchor_id) & d0$source_id == d0$anchor_id & !is.na(d0$se) & !is.na(d0$estimate) &
    !is.na(d0$delta) & abs(d0$estimate - d0$delta) < 1e-12
  bench_row <- vapply(labs, function(r) {
    i <- which(bench & d0$relation == r)
    if (length(i) != 1L) stop("label ", r, " has ", length(i), " benchmark rows", call. = FALSE)
    i
  }, 0L)
  if (any(lev[bench_row])) stop("a level row is a benchmark", call. = FALSE)
  # every scored row's commitment is its label's benchmark estimate and SE
  stopifnot(all(abs(d0$delta[sc0] - d0$estimate[bench_row[d0$relation[sc0]]]) < 1e-12),
            all(abs(d0$delta_se[sc0] - d0$se[bench_row[d0$relation[sc0]]]) < 1e-12),
            all(d0$anchor_tau_share[sc0] == 1))
  sim <- which(d0$relation %in% labs & !is.na(d0$se) & !is.na(d0$estimate))   # simulated rows
  lev_se <- which(lev & !is.na(tpb$se))
  stopifnot(all(lev_se %in% sim), all(tpb$source_id[lev_se] %in% K$level_sources))
  nl <- setdiff(sim, lev_se)                                                   # ordinary rows
  # truth: Paule-Mandel tau and random-effects mean of each label's ordinary rows (P4.2)
  truth <- do.call(rbind, lapply(labs, function(r) {
    i <- nl[d0$relation[nl] == r]
    if (length(i) < 2L) stop("label ", r, " has fewer than two ordinary rows", call. = FALSE)
    t2 <- tau2_estimate(d0$estimate[i], d0$se[i]^2, "PM")
    w <- 1 / (d0$se[i]^2 + t2)
    data.frame(relation = r, k = length(i), tau = sqrt(t2), mu = sum(w * d0$estimate[i]) / sum(w),
               bench_row = bench_row[[r]], stringsAsFactors = FALSE)
  }))
  rownames(truth) <- truth$relation
  # level groups: one per (review, label) (P4.3)
  key <- paste(tpb$source_id[lev_se], tpb$relation[lev_se], sep = "|")
  gkeys <- unique(key[order(match(tpb$source_id[lev_se], K$level_sources), tpb$relation[lev_se])])
  groups <- lapply(gkeys, function(k) {
    rows <- lev_se[key == k]
    se <- tpb$se[rows]
    w <- (1 / se^2) / sum(1 / se^2)
    src <- tpb$source_id[rows[1L]]
    y <- tpb$estimate[rows]
    sp <- stats::setNames(vapply(K$omegas, function(om) spread_at(y, se, om), 0), as.character(K$omegas))
    if (abs(sp[["0"]] - unname(qtp_tau(y, se))) > 1e-10) stop("group ", k, ": spread at overlap 0 is not the DL tau", call. = FALSE)
    fixed <- src %in% names(K$fixed_omega)          # McEachan and Li: overlap fixed at 0 in every cell (R3)
    if (fixed) sp[] <- sp[["0"]]
    list(key = k, source = src, relation = tpb$relation[rows[1L]], rows = rows, se = se, w = w,
         level = lvf$level[match(rows, lvf$row)], sheet_spread = sp,
         omega_fixed = if (fixed) K$fixed_omega[[src]] else NA_real_)
  })
  names(groups) <- gkeys
  # the "sheet" spread of a group with a fixed overlap is its overlap-0 value at every overlap (P5)
  for (G in groups) if (!is.na(G$omega_fixed) && any(G$sheet_spread != G$sheet_spread[["0"]]))
    stop("group ", G$key, ": fixed overlap, but its sheet spread varies with the cell's overlap", call. = FALSE)
  if (!setequal(unique(vapply(groups[!vapply(groups, function(G) is.na(G$omega_fixed), TRUE)], `[[`, "", "source")),
                names(K$fixed_omega))) stop("the reviews with a fixed overlap are not McEachan and Li", call. = FALSE)
  s0 <- vapply(groups, function(G) G$sheet_spread[["0"]], 0)
  if (check_spreads && (!setequal(names(s0), names(K$sheet_spread0)) || any(abs(s0 - K$sheet_spread0[names(s0)]) > K$spread_tol)))
    stop("the sheet spreads at overlap 0 differ from those listed in P5", call. = FALSE)
  lev9 <- sort(unique(vapply(groups, `[[`, "", "relation")))
  # tau used for rows of labels without scored rows by the oracle: their own fit value (inert)
  tau_true <- stats::setNames(d0$tau[match(unique(d0$relation), d0$relation)], unique(d0$relation))
  tau_true[truth$relation] <- truth$tau
  # random-effect units (P4.2)
  bench_src <- unique(d0$source_id[bench_row])
  src_all <- unique(c(tpb$source_id[sim]))
  pairs <- unique(data.frame(source = tpb$source_id[lev_se], level = lvf$level[match(lev_se, lvf$row)],
                             stringsAsFactors = FALSE))
  # posterior precision of each benchmark source's review effect given its benchmark rows (P4.5)
  bsrc_rows <- lapply(bench_src, function(s) unname(bench_row[d0$source_id[bench_row] == s]))
  bsrc_prec <- vapply(bsrc_rows, function(r) 1 + sum(truth[tpb$relation[r], "tau"]^2 / tpb$se[r]^2), 0)
  # generator diagnostics of gate G4 (P10)
  gk <- names(groups)
  dg <- list(mc = "McEachan2011|Int_to_Beh", li = "Li2019|Int_to_Beh",
             so = gk[startsWith(gk, "Somoray2024|") & vapply(groups, function(G) length(G$rows) >= 2L, TRUE)][1L])
  mcg <- gk[startsWith(gk, "McEachan2011|")]
  pr <- NULL
  for (a in seq_along(mcg)) for (b in seq_along(mcg)) if (is.null(pr) && b > a) {
    cm <- intersect(groups[[mcg[a]]]$level, groups[[mcg[b]]]$level)
    if (length(cm)) pr <- list(g1 = mcg[a], g2 = mcg[b], level = cm[1L])
  }
  dg$pair <- pr
  stopifnot(all(c(dg$mc, dg$li, dg$so) %in% gk), !is.null(pr),
            length(groups[[dg$mc]]$rows) >= 2L, length(groups[[dg$li]]$rows) >= 2L)
  list(tpb = tpb, d0 = d0, lev = lev, labs = labs, lev9 = lev9, bench_row = bench_row, sim = sim,
       nl = nl, nl_nb = setdiff(nl, bench_row), lev_se = lev_se, truth = truth, groups = groups,
       tau_true = tau_true, bench_src = bench_src, src_nb = setdiff(src_all, bench_src),
       bsrc_rows = bsrc_rows, bsrc_prec = bsrc_prec, diag_groups = dg,
       level_pairs = paste(pairs$source, pairs$level, sep = "|"))
}

# Input sheets and template fits of every procedure (P6). Overall rows are appended after the
# sheet's rows; their estimate and SE are set per program.
overall_rows <- function(S, gids) {
  do.call(rbind, lapply(gids, function(g) {
    G <- S$groups[[g]]
    x <- S$tpb[G$rows[1L], , drop = FALSE]
    x$estimate <- sum(G$w * S$tpb$estimate[G$rows])
    x$se <- sqrt(1 / sum(1 / G$se^2))
    x$moderator_level <- NA
    x
  }))
}
build_procedures <- function(S, check_counts = TRUE) {
  tpb <- S$tpb
  src <- tpb$source_id
  gsrc <- vapply(S$groups, `[[`, "", "source")
  all_g <- seq_along(S$groups)
  som_g <- which(gsrc == "Somoray2024")
  keep_d1 <- !(S$lev & src %in% c("Somoray2024", "Ouellette1998"))
  keep_d2 <- keep_d1 & !(S$lev & src == "McEachan2011")
  spec <- list(
    L = list(keep = rep(TRUE, nrow(tpb)), g = integer()),
    O = list(keep = !S$lev, g = all_g),
    A = list(keep = !S$lev, g = integer()),
    B = list(keep = rep(TRUE, nrow(tpb)), g = all_g),
    d1 = list(keep = keep_d1, g = som_g),
    d2 = list(keep = keep_d2, g = som_g))
  out <- lapply(names(spec), function(p) {
    sp <- spec[[p]]
    inp <- tpb[sp$keep, , drop = FALSE]
    if (length(sp$g)) inp <- rbind(inp, overall_rows(S, sp$g))
    rownames(inp) <- NULL
    sheet_row <- c(which(sp$keep), rep(NA_integer_, length(sp$g)))
    ovr_g <- c(rep(NA_integer_, sum(sp$keep)), sp$g)
    fit <- suppressWarnings(qtp(inp, commitment = "provided"))
    d <- fit$rows
    stopifnot(nrow(d) == nrow(inp), identical(d$source_id, inp$source_id), identical(d$relation, inp$relation))
    if (check_counts && sum(d$included & !is.na(d$crps)) != K$counts[[p]])
      stop("procedure ", p, ": scored count ", sum(d$included & !is.na(d$crps)), call. = FALSE)
    is_lev <- !is.na(sheet_row) & S$lev[ifelse(is.na(sheet_row), 1L, sheet_row)]
    simpos <- which(!is.na(sheet_row) & sheet_row %in% S$sim)
    list(name = p, inp = inp, d = d, sheet_row = sheet_row, ovr_g = ovr_g, is_lev = is_lev,
         is_ovr = !is.na(ovr_g), in9 = d$relation %in% S$lev9,
         simpos = simpos, simrow = sheet_row[simpos], ovrpos = which(!is.na(ovr_g)),
         ovrgrp = ovr_g[!is.na(ovr_g)],
         dpos = which(d$relation %in% S$labs), dbench = S$truth[d$relation[d$relation %in% S$labs], "bench_row"])
  })
  names(out) <- names(spec)
  out
}

# Gate G1 (P11): the constructors reproduce the recorded figures of the real sheet.
real_figures <- function(S, P, p) {
  tp <- P[[p]]
  s <- fast_score(tp$d)
  m <- measures(tp$d, s, tp, S$lev9)
  agg <- qtp_aggregate(suppressWarnings(qtp(tp$inp, commitment = "provided")))
  list(fast = c(n = m[["n"]], skill = m[["skill"]], se = m[["se"]], cov = m[["cov"]]),
       pkg = c(n = agg$accuracy_n, skill = agg$skill_crps, se = agg$skill_crps_se, cov = agg$coverage_95))
}
gate_g1 <- function(S, P) {
  do.call(rbind, lapply(c("L", "A"), function(p) {
    f <- real_figures(S, P, p)
    want <- K$g1[[p]]
    data.frame(proc = p, ok = all(abs(f$fast - want) <= K$g1_tol) && all(abs(f$pkg - want) <= K$g1_tol))
  }))
}

## ------------------------------------------------------------------ data-generating process (P4)
cell_params <- function(S, cell) {
  ng <- length(S$groups)
  om <- vapply(S$groups, function(G) if (is.na(G$omega_fixed)) cell$omega else G$omega_fixed, 0)
  sig <- if (cell$spread == "sheet")
    vapply(S$groups, function(G) G$sheet_spread[[as.character(cell$omega)]], 0) else rep(as.numeric(cell$spread), ng)
  seO <- vapply(seq_len(ng), function(g) {
    G <- S$groups[[g]]
    Sig <- om[g] * tcrossprod(G$se) + (1 - om[g]) * diag(G$se^2, length(G$se))
    sqrt(drop(crossprod(G$w, Sig %*% G$w)))
  }, 0)
  # expected sum of squared centred deviations over all groups (gate G4)
  vden <- sum(vapply(seq_len(ng), function(g) {
    w <- S$groups[[g]]$w
    sig[g]^2 * sum(1 - 2 * w + sum(w^2))
  }, 0))
  list(sig = unname(sig), om = unname(om), seO = seO, rhoX = if (cell$dep == "complete") 1 else 0,
       dep = cell$dep, mode = cell$mode, vden = vden)
}

seed_of <- function(base, cell, block, i) base + cell * 1e6 + block * 1000 + i

draw_outer <- function(S, seed) {
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  list(b_row = stats::rnorm(length(S$bench_row)), b_src = stats::rnorm(length(S$bench_src)),
       eps = stats::rnorm(length(S$bench_row)))
}

# One program: the simulated estimate of every sheet row (y), the overall estimate of every level
# group (yO), the shadow values of the level rows (ysh, P4.6), and generator diagnostics.
# Every draw is made in the same order in every cell.
draw_program <- function(S, cp, outer, seed) {
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  ng <- length(S$groups)
  nlev <- length(S$lev_se)
  dr <- list(b_row = stats::rnorm(length(S$nl_nb)), b_grp = stats::rnorm(ng),
             b_src = stats::rnorm(length(S$src_nb)), eps = stats::rnorm(length(S$nl_nb)),
             C = stats::rnorm(ng), U = stats::rnorm(nlev), H = stats::rnorm(nlev),
             G = stats::rnorm(length(S$level_pairs)), bK = stats::rnorm(nlev),
             zc = stats::rnorm(length(S$bench_src)), U2 = stats::rnorm(nlev))
  tpb <- S$tpb
  y <- tpb$estimate
  tr <- S$truth
  # benchmark rows: from the outer draw (the commitments of the block)
  rb <- S$bench_row
  relb <- tpb$relation[rb]
  bb <- if (cp$dep == "complete") unname(stats::setNames(outer$b_src, S$bench_src)[tpb$source_id[rb]]) else outer$b_row
  y[rb] <- tr[relb, "mu"] + tr[relb, "tau"] * bb + tpb$se[rb] * outer$eps
  # under complete dependence, the review effect of a benchmark source for its other rows is drawn
  # given its benchmark estimates only (P4.5): posterior mean and SD of b given those rows
  bcond <- vapply(seq_along(S$bench_src), function(j) {
    r <- S$bsrc_rows[[j]]
    t <- tr[tpb$relation[r], "tau"]
    m <- sum(t * (y[r] - tr[tpb$relation[r], "mu"]) / tpb$se[r]^2) / S$bsrc_prec[j]
    m + dr$zc[j] / sqrt(S$bsrc_prec[j])
  }, 0)
  src_b <- c(stats::setNames(bcond, S$bench_src), stats::setNames(dr$b_src, S$src_nb))
  # ordinary rows other than benchmarks: from the inner draw
  rows <- S$nl_nb
  b <- if (cp$dep == "complete") unname(src_b[tpb$source_id[rows]]) else dr$b_row
  rel <- tpb$relation[rows]
  y[rows] <- tr[rel, "mu"] + tr[rel, "tau"] * b + tpb$se[rows] * dr$eps
  yO <- rep(NA_real_, ng)
  rl <- tpb$relation[S$lev_se]
  ysh <- tr[rl, "mu"] + tr[rl, "tau"] * dr$bK + tpb$se[S$lev_se] * dr$U2
  diag_out <- c(zO = NA_real_, prod = NA_real_, prodS = NA_real_, prodLi = NA_real_, vnum = NA_real_,
                vden = NA_real_, bprod = NA_real_, bdiff = NA_real_, gprod = NA_real_, wmean = 0)
  if (cp$mode == "K") {
    # control K: each level row an independent review, no spread, no shared studies (P4.6)
    y[S$lev_se] <- tr[rl, "mu"] + tr[rl, "tau"] * dr$bK + tpb$se[S$lev_se] * dr$U
    ysh[] <- NA_real_
  } else {
    dg <- S$diag_groups
    vnum <- 0
    bg_of <- gz_of <- list()
    for (g in seq_len(ng)) {
      G <- S$groups[[g]]
      k <- match(G$rows, S$lev_se)
      bg <- if (cp$dep == "complete") src_b[[G$source]] else dr$b_grp[g]
      theta <- tr[G$relation, "mu"] + tr[G$relation, "tau"] * bg
      gz <- sqrt(cp$rhoX) * dr$G[match(paste(G$source, G$level, sep = "|"), S$level_pairs)] + sqrt(1 - cp$rhoX) * dr$H[k]
      graw <- cp$sig[g] * gz
      gam <- graw - sum(G$w * graw)
      err <- G$se * (sqrt(cp$om[g]) * dr$C[g] + sqrt(1 - cp$om[g]) * dr$U[k])
      y[G$rows] <- theta + gam + err
      yO[g] <- sum(G$w * y[G$rows])
      vnum <- vnum + sum(gam^2)
      diag_out[["wmean"]] <- max(diag_out[["wmean"]], abs(sum(G$w * gam)))
      bg_of[[G$key]] <- bg
      gz_of[[G$key]] <- stats::setNames(gz, G$level)
      if (G$key == dg$mc) {
        diag_out[["zO"]] <- (yO[g] - theta) / cp$seO[g]
        diag_out[["prod"]] <- err[1L] * err[2L] / (G$se[1L] * G$se[2L])
      }
      if (G$key == dg$so) diag_out[["prodS"]] <- err[1L] * err[2L] / (G$se[1L] * G$se[2L])
      if (G$key == dg$li) diag_out[["prodLi"]] <- err[1L] * err[2L] / (G$se[1L] * G$se[2L])
    }
    diag_out[["vnum"]] <- vnum
    diag_out[["vden"]] <- cp$vden
    p1 <- dg$pair$g1
    p2 <- dg$pair$g2
    diag_out[["bprod"]] <- bg_of[[p1]] * bg_of[[p2]]
    diag_out[["bdiff"]] <- abs(bg_of[[p1]] - bg_of[[p2]])
    diag_out[["gprod"]] <- gz_of[[p1]][[dg$pair$level]] * gz_of[[p2]][[dg$pair$level]]
  }
  list(y = y, yO = yO, ysh = ysh, diag = diag_out)
}

fill <- function(tp, y, yO, seO) {
  d <- tp$d
  d$estimate[tp$simpos] <- y[tp$simrow]
  if (length(tp$ovrpos)) {
    d$estimate[tp$ovrpos] <- yO[tp$ovrgrp]
    d$se[tp$ovrpos] <- seO[tp$ovrgrp]
  }
  d$delta[tp$dpos] <- y[tp$dbench]
  d
}
fill_input <- function(tp, d) {
  inp <- tp$inp
  inp$estimate <- d$estimate
  inp$se <- d$se
  inp$delta <- d$delta
  inp
}
check_row <- function(f, lev9) {
  warn <- f$severity %in% c("warning", "serious")
  note <- f$severity %in% c("note", "warning", "serious")
  any_w <- function(cn) {
    if (cn == "tails_commitment") return(any(warn & f$check == "tails" & f$id %in% "commitment"))
    if (cn == "tails_reference") return(any(warn & f$check == "tails" & f$id %in% "reference"))
    any(warn & f$check == cn)
  }
  c(vapply(K$chk_any, any_w, TRUE),
    vapply(K$chk_lev9, function(cn) any(warn & f$check == cn & f$id %in% lev9), TRUE),
    vapply(K$chk_note, function(cn) any(note & f$check == cn), TRUE))
}
check_cols <- function() c("block", "i", "proc", paste0(K$chk_any, "_any"), paste0(K$chk_lev9, "_lev9"), paste0(K$chk_note, "_note"))

## ------------------------------------------------------------------ one unit = (cell, block)
run_unit <- function(S, P, cell, block, mode, base) {
  t0 <- proc.time()[["elapsed"]]
  cp <- cell_params(S, cell)
  R <- K$inner[[mode]]
  ncheck <- if (cell$check) K$check_inner[[mode]] else 0L
  procs <- if (cell$mode == "K") K$procs_K else K$procs_levels
  mn <- measure_names(S$lev9)
  meas <- matrix(NA_real_, R * length(procs), 3L + length(mn), dimnames = list(NULL, c("block", "i", "proc", mn)))
  gn <- c("zO", "prod", "prodS", "prodLi", "vnum", "vden", "bprod", "bdiff", "gprod", "wmean")
  gen <- matrix(NA_real_, R, 2L + length(gn), dimnames = list(NULL, c("block", "i", gn)))
  chk <- NULL
  g2 <- NULL
  raw <- NULL
  fails <- character()
  tfast <- tcheck <- tg2 <- 0
  outer <- draw_outer(S, seed_of(base, cell$cell, block, 0))
  for (i in seq_len(R)) {
    # every row of a program carries its block, number and procedure, also when it failed
    for (j in seq_along(procs)) meas[(i - 1L) * length(procs) + j, 1:3] <- c(block, i, K$proc_code[[procs[j]]])
    gen[i, 1:2] <- c(block, i)
    tag <- sprintf("cell %d block %d program %d", cell$cell, block, i)
    t1 <- proc.time()[["elapsed"]]
    res <- tryCatch({
      pr <- draw_program(S, cp, outer, seed_of(base, cell$cell, block, i))
      ds <- list()
      for (p in procs) {
        tp <- P[[if (p == "oracle") "O" else if (p %in% c("oracle_L", "Lsh")) "L" else p]]
        yy <- pr$y
        if (p == "Lsh") yy[S$lev_se] <- pr$ysh       # the shadow of L: levels as independent reviews
        d <- fill(tp, yy, pr$yO, cp$seO)
        s <- fast_score(d, if (p %in% c("oracle", "oracle_L")) unname(S$tau_true[d$relation]) else NULL)
        m <- measures(d, s, tp, S$lev9)
        if (m[["n"]] != K$counts[[p]]) stop("gate G7: procedure ", p, " scored ", m[["n"]], " rows")
        ds[[p]] <- list(d = d, s = s, m = m)
      }
      list(pr = pr, ds = ds)
    }, error = function(e) e)
    tfast <- tfast + proc.time()[["elapsed"]] - t1
    if (inherits(res, "error")) {
      fails <- c(fails, sprintf("%s: fast path: %s", tag, conditionMessage(res)))
      if (i <= ncheck) for (p in c("L", "O"))
        chk <- rbind(chk, c(block = block, i = i, proc = K$proc_code[[p]], rep(NA_real_, length(check_cols()) - 3L)))
      next
    }
    pr <- res$pr
    ds <- res$ds
    for (j in seq_along(procs)) meas[(i - 1L) * length(procs) + j, -(1:3)] <- ds[[procs[j]]]$m
    gen[i, -(1:2)] <- pr$diag
    if (block <= K$raw_blocks) raw <- rbind(raw, c(block, i, pr$y[S$sim], pr$yO, pr$ysh))
    # gate G2 (P11): the fast path equals qtp() and qtp_aggregate(); the fits also serve the check arm
    do_g2 <- block == 1L && i <= K$g2_inner[[mode]]
    want_pkg <- unique(c(if (do_g2) setdiff(procs, c("oracle", "oracle_L", "Lsh")), if (i <= ncheck) c("L", "O")))
    t2 <- proc.time()[["elapsed"]]
    pk <- tryCatch({
      pk <- list()
      for (p in want_pkg) {
        fit <- suppressWarnings(qtp(fill_input(P[[p]], ds[[p]]$d), commitment = "provided"))
        pk[[p]] <- fit
        agg <- qtp_aggregate(fit)
        m <- ds[[p]]$m
        sc <- fit$rows$included & !is.na(fit$rows$crps)
        g2 <- rbind(g2, data.frame(block = block, i = i, proc = p,
          d_n = abs(agg$accuracy_n - m[["n"]]), d_cov = abs(agg$coverage_95 - m[["cov"]]),
          d_skill = abs(agg$skill_crps - m[["skill"]]), d_se = abs(agg$skill_crps_se - m[["se"]]),
          d_z = max(abs(fit$rows$z[sc] - ds[[p]]$s$z[sc])),
          d_inc = sum(fit$rows$included != ds[[p]]$d$included),
          d_share = max(abs(fit$rows$anchor_tau_share - ds[[p]]$d$anchor_tau_share))))
      }
      pk
    }, error = function(e) e)
    tg2 <- tg2 + proc.time()[["elapsed"]] - t2
    if (inherits(pk, "error")) {
      fails <- c(fails, sprintf("%s: gate G2 (qtp() failed where the fast path did not): %s", tag, conditionMessage(pk)))
      pk <- list()
    }
    # check arm (P7): qtp_check() on L and O, in its own tryCatch
    if (i <= ncheck) {
      t3 <- proc.time()[["elapsed"]]
      for (p in c("L", "O")) {
        v <- tryCatch({
          if (is.null(pk[[p]])) stop("no fit")
          cf <- qtp_check(pk[[p]], checks = c("calibration", "heterogeneity", "dependence"), B = 0)
          as.numeric(check_row(cf$flags, S$lev9))
        }, error = function(e) e)
        if (inherits(v, "error")) {
          fails <- c(fails, sprintf("%s: check arm %s: %s", tag, p, conditionMessage(v)))
          v <- rep(NA_real_, length(check_cols()) - 3L)
        }
        chk <- rbind(chk, c(block = block, i = i, proc = K$proc_code[[p]], v))
      }
      tcheck <- tcheck + proc.time()[["elapsed"]] - t3
    }
  }
  if (!is.null(chk)) colnames(chk) <- check_cols()
  list(meas = meas, gen = gen, chk = chk, g2 = g2, raw = raw, fails = fails,
       seconds = c(total = proc.time()[["elapsed"]] - t0, fast = tfast, g2 = tg2, check = tcheck))
}

unit_file <- function(out, seedset, cell, block, dir = "units")
  file.path(out, dir, sprintf("s%s_c%02d_b%03d.rds", seedset, cell, block))
save_atomic <- function(x, f) {
  tmp <- paste0(f, ".part")
  saveRDS(x, tmp)
  if (!file.rename(tmp, f)) stop("could not move ", basename(tmp), " into place", call. = FALSE)
}

## ------------------------------------------------------------------ worker
worker_init <- function(repo, here) {
  .sim4_source_only <<- TRUE
  sys.source(file.path(here, "run.R"), envir = globalenv())
  tmp_guard()
  suppressMessages(pkgload::load_all(repo, quiet = TRUE, export_all = TRUE, helpers = FALSE))
  S <- setup_layout(repo)
  P <- build_procedures(S)
  assign(".S", S, globalenv())
  assign(".P", P, globalenv())
  invisible(TRUE)
}
worker_do <- function(job, out, mode, seedset, base, ident) {
  cell <- job$cell
  u <- run_unit(.S, .P, cell, job$block, mode, base)
  meta <- list(cell = cell, block = job$block, mode = mode, seedset = seedset, base = base,
               blocks = K$blocks[[mode]], inner = K$inner[[mode]], check_inner = K$check_inner[[mode]],
               run_md5 = ident$run_md5, fingerprint = ident$fingerprint, tpb_md5 = ident$tpb_md5,
               commit = ident$commit, design = design())
  rawp <- u$raw
  u$raw <- NULL
  if (job$block <= K$raw_blocks) save_atomic(list(meta = meta, raw = rawp), unit_file(out, seedset, cell$cell, job$block, "raw"))
  save_atomic(c(list(meta = meta), u), unit_file(out, seedset, cell$cell, job$block))
  c(cell = cell$cell, block = job$block, u$seconds, fails = length(u$fails),
    g2max = if (is.null(u$g2)) NA_real_ else max(unlist(u$g2[c("d_n", "d_cov", "d_skill", "d_se", "d_z", "d_share")])),
    g2inc = if (is.null(u$g2)) NA_real_ else sum(u$g2$d_inc),
    chk_rows = NROW(u$chk), meas_rows = sum(!is.na(u$meas[, "n"])))
}

## ------------------------------------------------------------------ main
main <- function() {
  tmp_guard()
  a <- parse_args(commandArgs(TRUE))
  here <- study_dir()
  ident <- identity_now(a$repo, here)
  if (a$mode == "pins") {
    # the content of pins.txt (FREEZE.md): printed only, never written by this script
    cat(sprintf("%s %s\n", c("protocol.md", "run.R", "verdict.R", "crosscheck.R", "pkg_fingerprint", "tpb_md5", "levels_md5"),
                c(ident$protocol_md5, ident$run_md5, ident$verdict_md5, ident$crosscheck_md5, ident$fingerprint,
                  ident$tpb_md5, ident$levels_md5)), sep = "")
    return(invisible())
  }
  suppressMessages(pkgload::load_all(a$repo, quiet = TRUE, export_all = TRUE, helpers = FALSE))
  if (a$mode == "constants") {
    # the sheet constants of the sheet at --repo (P11; rule 5): printed only
    K$tpb_md5 <<- ident$tpb_md5
    lvf <- utils::read.csv(file.path(a$repo, "data-raw/tpb-moderator-levels.csv"), stringsAsFactors = FALSE)
    K$n_levels <<- nrow(lvf)
    S <- setup_layout(a$repo, check_spreads = FALSE)
    P <- build_procedures(S, check_counts = FALSE)
    cnt <- vapply(P, function(p) sum(p$d$included & !is.na(p$d$crps)), 0L)
    cat(sprintf("tpb_md5 = \"%s\"\nlevels_md5 = \"%s\"\nn_levels = %dL\n", ident$tpb_md5, ident$levels_md5, nrow(lvf)))
    cat(sprintf("counts = c(%s, oracle = %dL, oracle_L = %dL, Lsh = %dL)\n",
                paste(sprintf("%s = %dL", names(cnt), cnt), collapse = ", "), cnt[["O"]], cnt[["L"]], cnt[["L"]]))
    for (p in c("L", "A")) {
      f <- real_figures(S, P, p)$pkg
      cat(sprintf("g1$%s = c(n = %d, skill = %.6f, se = %.6f, cov = %.6f)\n", p, as.integer(f[["n"]]), f[["skill"]], f[["se"]], f[["cov"]]))
    }
    s0 <- vapply(S$groups, function(G) G$sheet_spread[["0"]], 0)
    cat("sheet_spread0 =", paste(sprintf("\"%s\" = %.4f", names(s0), s0), collapse = ", "), "\n")
    return(invisible())
  }
  if (ident$tpb_md5 != K$tpb_md5) stop("tpb.csv md5 ", ident$tpb_md5, " differs from the pin (rule 5: a new sheet needs the rerun of FREEZE.md)", call. = FALSE)
  if (ident$levels_md5 != K$levels_md5) stop("levels file md5 differs from the pin", call. = FALSE)
  if (a$mode == "full") check_pins(ident, here)
  dir.create(file.path(a$out, "units"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(a$out, "raw"), recursive = TRUE, showWarnings = FALSE)
  base <- if (a$mode == "smoke") K$seed_smoke else K$seed_base[[a$seedset]]
  cat(sprintf("sim4 run.R: mode %s, seed set %s, base %.0f, cores %d\n", a$mode, a$seedset, base, a$cores))
  cat("identity:", paste(names(ident), unlist(ident), sep = "=", collapse = "; "), "\n")
  cat(file = file.path(a$out, "manifest.txt"), append = TRUE,
      sprintf("started %s mode=%s seedset=%s base=%.0f cores=%d cells=%s\n%s\n", format(Sys.time()), a$mode,
              a$seedset, base, a$cores, if (is.null(a$cells)) "all" else a$cells,
              paste(names(ident), unlist(ident), sep = "=", collapse = "\n")))
  t0 <- proc.time()[["elapsed"]]
  S <- setup_layout(a$repo)
  P <- build_procedures(S)
  g1 <- gate_g1(S, P)
  cat(sprintf("setup: %.1f s; %d labels with scored rows, %d level labels, %d level groups, %d simulated rows, %d ordinary non-benchmark rows, %d benchmark sources\n",
              proc.time()[["elapsed"]] - t0, length(S$labs), length(S$lev9), length(S$groups), length(S$sim), length(S$nl_nb),
              length(S$bench_src)))
  cat("procedure templates (rows, scored):", paste(sprintf("%s %d/%d", names(P), vapply(P, function(p) nrow(p$d), 0L),
      vapply(P, function(p) sum(p$d$included & !is.na(p$d$crps)), 0L)), collapse = "; "), "\n")
  cat("sheet spreads at overlap 0 equal the values listed in P5 (within 5e-5): TRUE\n")
  cat("gate G1 (real sheet, L and A reproduce the recorded figures):", paste(g1$proc, ifelse(g1$ok, "PASS", "FAIL")), "\n")
  if (!all(g1$ok)) stop("gate G1 failed: the run stops (P11)", call. = FALSE)
  sf <- file.path(a$out, "setup.rds")
  if (!file.exists(sf)) {
    save_atomic(list(truth = S$truth, groups = lapply(S$groups, function(G) G[c("key", "source", "relation", "rows", "se", "w", "level", "sheet_spread", "omega_fixed")]),
                     lev9 = S$lev9, labs = S$labs, sim = S$sim, lev_se = S$lev_se, bench_row = S$bench_row,
                     diag_groups = S$diag_groups, g1 = g1, ident = ident, design = design(), K = K), sf)
    if (a$mode == "full") utils::write.csv(S$truth, file.path(a$out, "truth.csv"), row.names = FALSE)
  }
  des <- design()
  cells <- if (is.null(a$cells)) des$cell else as.integer(strsplit(a$cells, ",")[[1L]])
  if (!all(cells %in% des$cell)) stop("unknown cell id", call. = FALSE)
  # check cells first: they are the heaviest units
  cells <- cells[order(!des$check[cells], cells)]
  jobs <- list()
  for (cc in cells) for (b in seq_len(K$blocks[[a$mode]])) {
    f <- unit_file(a$out, a$seedset, cc, b)
    if (file.exists(f)) {
      m <- readRDS(f)$meta
      if (!identical(m$run_md5, ident$run_md5) || !identical(m$fingerprint, ident$fingerprint) ||
          m$base != base || m$mode != a$mode)
        stop("unit ", basename(f), " was written by another script, code, seed or mode", call. = FALSE)
      if (b <= K$raw_blocks && !file.exists(unit_file(a$out, a$seedset, cc, b, "raw")))
        stop("unit ", basename(f), " has no raw file", call. = FALSE)
      next
    }
    jobs[[length(jobs) + 1L]] <- list(cell = des[des$cell == cc, ], block = b)
  }
  cat(sprintf("units to run: %d (cells %s)\n", length(jobs), paste(sort(cells), collapse = ",")))
  if (length(jobs)) {
    if (a$cores > 1L) {
      cl <- parallel::makePSOCKcluster(a$cores)
      on.exit(parallel::stopCluster(cl), add = TRUE)
      parallel::clusterCall(cl, worker_init, a$repo, here)
      res <- parallel::clusterApplyLB(cl, jobs, worker_do, out = a$out, mode = a$mode, seedset = a$seedset,
                                      base = base, ident = ident)
    } else {
      assign(".S", S, globalenv())
      assign(".P", P, globalenv())
      res <- lapply(jobs, worker_do, out = a$out, mode = a$mode, seedset = a$seedset, base = base, ident = ident)
    }
    res <- do.call(rbind, res)
    utils::write.csv(res, file.path(a$out, sprintf("timing_s%s_%s.csv", a$seedset, format(Sys.time(), "%Y%m%d%H%M%S"))), row.names = FALSE)
    # structural report only (P13): times, shapes and assertions
    cat(sprintf("units run: %d; failed programs or parts: %d; G2 max |difference| %s (tolerance %g); G2 inclusion mismatches %s\n",
                nrow(res), sum(res[, "fails"]), format(max(res[, "g2max"], na.rm = TRUE), digits = 3), K$g2_tol,
                sum(res[, "g2inc"], na.rm = TRUE)))
    cat(sprintf("G2: %s\n", if (max(res[, "g2max"], na.rm = TRUE) <= K$g2_tol && sum(res[, "g2inc"], na.rm = TRUE) == 0) "PASS" else "FAIL"))
    ch <- des$check[match(res[, "cell"], des$cell)]
    cat(sprintf("seconds per unit, total: mean %.2f (check cells %.2f, other cells %.2f)\n", mean(res[, "total"]),
                mean(res[ch, "total"]), mean(res[!ch, "total"])))
    nprog <- K$inner[[a$mode]]
    cat(sprintf("seconds per program, fast path (all procedures): %.4f; per check program (qtp_check, L and O): %.2f; qtp() fits per check unit: %.2f\n",
                sum(res[, "fast"]) / (nrow(res) * nprog),
                if (any(ch)) sum(res[ch, "check"]) / (sum(ch) * K$check_inner[[a$mode]]) else NA,
                if (any(ch)) mean(res[ch, "g2"]) else NA))
    cat(sprintf("shapes: measure rows per unit %s; check rows per check unit %s\n",
                paste(range(res[, "meas_rows"]), collapse = "-"), paste(range(res[ch, "chk_rows"]), collapse = "-")))
  }
  cat(file = file.path(a$out, "manifest.txt"), append = TRUE, sprintf("ended %s elapsed %.0f s\n", format(Sys.time()),
      proc.time()[["elapsed"]] - t0))
  writeLines(utils::capture.output(utils::sessionInfo()), file.path(a$out, "sessionInfo.txt"))
  cat(sprintf("elapsed %.1f s\n", proc.time()[["elapsed"]] - t0))
}

if (!exists(".sim4_source_only")) main()
