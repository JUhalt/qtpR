# SCO-016: missing commitment uncertainty scored as an exact point prediction.
# The simulation defined in protocol.md (same folder). Read protocol.md first.
#
#   Rscript run.R --repo=<path to the package source> --out=<output folder> --mode=pilot|full
#           [--cores=N] [--blocks=K] [--cells=<ids, e.g. 5,17 or 1:8>]
#
# --repo   the qtpR source tree; loaded with pkgload::load_all(repo, quiet = TRUE) wherever units
#          of work run (on every worker of a cluster; in this process with one core or one
#          unit). Nothing else is read from it, except DESCRIPTION (version), the md5 sums of
#          R/*.R (a fingerprint of the code) and, through read-only git commands, its commit.
# --out    everything is written here: cells/cell_NNNN_bK.rds (one per cell and block, written
#          when the cell's block finishes), progress.log, run-state.rds, and, when every cell of
#          the mode has its first block, cells.csv, timing.csv, warnings.csv, manifest.txt and
#          sessionInfo.txt. Every file carries the mode.
# --mode   pilot: 40 cells x 4 programs, base seed 9160160; exercises and times the code only.
#          full:  3,840 cells x 50 programs per block, base seed 4160160 (protocol.md, sections
#                 4, 7 and 10). Full mode needs FREEZE.txt next to this file (freeze.R writes it)
#                 and stops if this file or the package code differs from it.
# --cores  workers (default 2 for pilot, 10 for full). 1 runs in this process.
# --blocks how many blocks of programs --out is to hold (default 1). Block k of a cell holds
#          its programs (k - 1) x block size + 1 to k x block size. A further block is run only
#          when verdict.R says so (protocol.md, section 7); the cap is 3 blocks.
# --cells  run only these cell IDs (to rerun one cell alone). The aggregate files are written
#          only when every cell of the mode is present in --out.
# A rerun skips every cell and block whose file exists. Exit status: 0 = every requested cell
# and block is done and, when the aggregate files were written, every built-in check passed;
# 1 = a cell failed or a check failed (listed).
#
# Work is organized by scenario x factor combination ("sc_cell"): its four cells (the four
# levels of u) use the same programs, so each program is generated and fitted with qtp() once
# and then scored at every u. Each of the four cells still gets its own file.
#
# Sourcing this file with SCO016_SOURCE_ONLY defined beforehand loads the functions without
# running anything (used by the workers, by crosscheck.R, freeze.R and the scripts in dev/).

# ------------------------------------------------------------------ constants of the design
DESIGN_VERSION <- "SCO-016 protocol 2026-12-11, repaired after review 2026-12-18"
BASE_SEED <- c(full = 4160160L, pilot = 9160160L)
BLOCK <- c(full = 50L, pilot = 4L)                 # programs per cell in one block (protocol.md, section 10)
MAX_BLOCKS <- c(full = 3L, pilot = 2L)             # the cap of protocol.md, section 7 (pilot: 2, to exercise the code)
U_LEVELS <- c(0, .05, .10, .20)                    # register: true but unstated uncertainty
U_PREP <- .10                                      # commitments of the one qtp() fit per program
PROCS <- c("ref", "zero", "tau", "fse")            # protocol.md, section 5
ALT <- c("zero", "tau", "fse")                     # each compared with "ref" on the same program
CLASSES <- c("progressive", "maturing", "stagnant", "degenerative")
LABELS <- c(CLASSES, "unclassified")
REALIZED <- c(CLASSES, "indeterminate")            # realized classes (protocol.md, section 3)
SCENARIOS <- c("M", "M_scope", "P1", "P2", "P3", "S1", "S2", "D1", "D2", "D3")
# Source: studies/sim2-validation/R/generators.R (scenario_class), main scenarios only.
scenario_class <- c(M = "maturing", M_scope = "maturing", P1 = "progressive", P2 = "progressive",
                    P3 = "progressive", S1 = "stagnant", S2 = "stagnant", D1 = "degenerative",
                    D2 = "degenerative", D3 = "degenerative")
# Commitment types present in each scenario (protocol.md, section 3).
scenario_family <- c(M = "benchmark_only", M_scope = "benchmark_only", S1 = "benchmark_only",
                     D1 = "benchmark_only", D2 = "benchmark_only", P1 = "theory_only",
                     S2 = "theory_only", P2 = "mixed", P3 = "mixed", D3 = "mixed")
# Pilot: one factor combination per scenario (a fixed spread over the 96), all four u levels.
PILOT_FCELL <- c(M = 1L, M_scope = 12L, P1 = 23L, P2 = 34L, P3 = 45L, S1 = 56L, S2 = 67L,
                 D1 = 78L, D2 = 89L, D3 = 96L)
# Issue lines of qtp() that this design is expected to raise (fragments; digits become N).
# Anything else is flagged in warnings.csv and manifest.txt, as the validation study does
# (amendment, section 8, item 7).
EXPECTED_WARNINGS <- c("have a blank delta_se",                                   # the default under test
                       "published before their commitment were excluded as retrodictions",  # founding samples
                       "not published after their commitment's anchor_year",      # samples dated in the anchor year
                       "have a Bayes factor favoring delta although the estimate is closer to zero")
PATH_TOL <- 1e-9    # full-package check (validation study, amendment section 8)
DIRECT_TOL <- 1e-12 # qtp() on the blank sheet against qtp_accuracy(delta_se = NA / omitted)

# Source: studies/sim2-validation/R/generators.R (EXT), Study 2b values only. theory_se (.05)
# and jitter (.02) of the frozen generator are replaced by the factor u (protocol.md, section 3).
# eps, kappa, floor, naive_gap and zf_max are the class constants of the amendment, section 3.4;
# they are used only by realized_class(), a reported check that enters no deciding quantity.
EXT <- list(T = 6L, Y0 = 1990L, plen = 5L, J0 = 6L, Jnew = 6L, k = 10L,
            kf = c(precise = 10L, imprecise = 3L), stagnant_bias = .15, drift = .30,
            p1_path = c(.15, .15, .08, .08, .02, .02), d3_bias = .20, d2_first = 3L,
            eps = .03, kappa = .10, floor = .05, naive_gap = .15, zf_max = 2)
# Source: studies/sim2-validation/R/rules.R (AC_APRIORI): the a priori accuracy-core thresholds.
AC_APRIORI <- c(g = .05, c = .5, b_N = .10, s_N = 0, s_A = .01, r = 1.96)

# ------------------------------------------------------------------ design grid
# Source: studies/sim2-validation/R/design.R (factor_cells_2b, scenario_grid), crossed with u.
# sc_cell = scenario x factor combination (1..960, the 2b grid order); cell = (sc_cell - 1) * 4
# + index of u. The four u levels of one sc_cell use the same random numbers.
design_grid <- function() {
  f <- expand.grid(founder = c("precise", "imprecise"), magnitude = c("small", "large"),
                   precision = c("high", "low"), tau = c(.05, .15), late_freq = c(1L, 3L),
                   overlap = c(0, .5, .8), stringsAsFactors = FALSE)
  g <- cbind(scenario = rep(SCENARIOS, each = nrow(f)), f[rep(seq_len(nrow(f)), length(SCENARIOS)), ],
             stringsAsFactors = FALSE)
  g$fcell <- rep(seq_len(nrow(f)), length(SCENARIOS))
  g$sc_cell <- seq_len(nrow(g))
  g <- g[rep(seq_len(nrow(g)), each = length(U_LEVELS)), ]
  g$u_index <- rep(seq_along(U_LEVELS), times = nrow(g) / length(U_LEVELS))
  g$u <- U_LEVELS[g$u_index]
  g$cell <- seq_len(nrow(g))
  g$class <- unname(scenario_class[g$scenario])
  g$family <- unname(scenario_family[g$scenario])
  rownames(g) <- NULL
  g
}
mode_cells <- function(mode, grid = design_grid()) {
  if (mode == "full") return(grid$cell)
  grid$cell[grid$fcell == PILOT_FCELL[grid$scenario]]
}

# ------------------------------------------------------------------ random numbers
# One L'Ecuyer-CMRG stream per sc_cell: nextRNGStream() applied sc_cell times to
# set.seed(base seed). Program b of the sc_cell uses the b-th substream of that stream
# (nextRNGSubStream() applied b times). A program therefore depends only on (base seed,
# sc_cell, b): any cell, and any single program, can be regenerated alone.
set_kind <- function() RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
stream_seeds <- function(base, upto) {
  old <- RNGkind(); on.exit(RNGkind(old[1], old[2], old[3]))
  set_kind(); set.seed(base)
  s <- .Random.seed
  out <- vector("list", upto)
  for (i in seq_len(upto)) { s <- parallel::nextRNGStream(s); out[[i]] <- s }
  out
}
stream_seed <- function(base, sc_cell) stream_seeds(base, sc_cell)[[sc_cell]]
program_seed <- function(stream, b) { for (i in seq_len(b)) stream <- parallel::nextRNGSubStream(stream); stream }

# ------------------------------------------------------------------ data-generating process
# Source: studies/sim2-validation/R/generators.R (generate_program, attach_commitments), Study
# 2b branch. Changes, all stated in protocol.md, section 3:
#  (1) a commitment is its scenario target plus u * eps, eps ~ N(0, 1), one draw per commitment
#      version. This replaces the frozen generator's commitment errors (theory: jitter
#      N(0, .02^2) with stated SD .05; benchmark: the founding checkpoint's DL estimate with its
#      SE; D2 accommodation: a DL pool with its SE). Targets: theory mu0 + b; benchmark the true
#      mean of the founding samples (mu + inflation); D2 accommodation the mean of the true
#      means of the samples it would have pooled.
#  (2) the checkpoint estimates themselves (DL pools) are not computed: only study-level rows
#      are scored. Checkpoints still decide which samples exist, their years and the anchors.
# The function returns targets and eps; u is applied later. Nothing here calls qtpR.
generate_program <- function(cell) {
  P <- EXT
  sc <- cell$scenario
  expand <- sc %in% c("P2", "D3", "M_scope")
  J0 <- P$J0
  Jn <- if (expand) P$Jnew else 0L
  J <- J0 + Jn
  core_rng <- if (cell$magnitude == "large") c(.30, .55) else c(.10, .25)
  new_rng <- if (cell$magnitude == "large") c(.05, .20) else c(.35, .50)
  mu0 <- c(stats::runif(J0, core_rng[1], core_rng[2]), if (Jn) stats::runif(Jn, new_rng[1], new_rng[2]))
  is_new <- c(rep(FALSE, J0), rep(TRUE, Jn))
  entry <- c(rep(1L, J0), if (Jn) sample(3:5, Jn, TRUE))
  rel <- sprintf("R%02d", seq_len(J))
  drifting <- sc %in% c("D1", "D2", "P3")
  dir <- sample(c(-1, 1), J, TRUE)
  if (!drifting) dir[] <- 0
  mu_at <- function(j, t) mu0[j] + dir[j] * P$drift * max(0, t - entry[j]) / 5
  tau <- cell$tau
  kf <- P$kf[[cell$founder]]
  infl <- if (sc == "S1") P$stagnant_bias else 0
  kind <- rep("benchmark", J)
  if (sc %in% c("P1", "S2")) kind[!is_new] <- "theory"
  if (sc %in% c("P2", "D3")) kind[is_new] <- "theory"
  sgn <- sample(c(-1, 1), J, TRUE)
  core_mean <- mean(mu0[!is_new])
  V <- list()
  nver <- integer(J)
  add_version <- function(j, target, year, type, id, prospective) {
    nver[j] <<- nver[j] + 1L
    V[[length(V) + 1L]] <<- list(relation = rel[j], version = nver[j], target = target,
                                 eps = stats::rnorm(1), anchor_year = as.integer(year),
                                 anchor_type = type, anchor_id = id, prospective = prospective)
  }
  for (j in which(kind == "theory")) {
    b <- switch(sc, P1 = sgn[j] * P$p1_path[1], S2 = sgn[j] * P$stagnant_bias, P2 = 0,
                D3 = sign(core_mean - mu0[j]) * P$d3_bias)
    add_version(j, mu0[j] + b, P$Y0 + P$plen * (entry[j] - 1L) - 1L, "theory_derived", NA_character_, TRUE)
  }
  S <- list(id = character(), rel = character(), year = integer(), est = numeric(), se = numeric(),
            period = integer(), ma = character(), founding = logical(), mu = numeric())
  pool <- vector("list", J)
  ma_ids <- vector("list", J)
  nid <- 0L
  nr <- if (cell$precision == "high") c(80, 600) else c(20, 120)
  for (t in seq_len(P$T)) {
    start <- P$Y0 + P$plen * (t - 1L)
    offs <- if (t >= 4L && cell$late_freq == 3L) 2:4 else 4L
    for (m in seq_along(offs)) {
      yr <- start + offs[m]
      src <- sprintf("MA%d_%d", t, m)
      for (j in which(entry <= t)) {
        have <- pool[[j]]
        founding <- !length(have)
        avail <- have[S$year[have] <= yr - 1L]
        n_old <- if (founding) 0L else min(length(avail), round(cell$overlap * P$k))
        n_new <- if (founding) kf else P$k - n_old
        n <- sample(nr[1]:nr[2], n_new, TRUE)
        s <- 1 / sqrt(n - 3)
        mu <- mu_at(j, t)
        y <- mu + stats::rnorm(n_new, 0, tau) + (if (founding) infl else 0) + stats::rnorm(n_new, 0, s)
        idx <- nid + seq_len(n_new)
        nid <- nid + n_new
        S$id[idx] <- sprintf("s%04d", idx); S$rel[idx] <- rel[j]
        S$year[idx] <- start + sample.int(offs[m], n_new, TRUE) - 1L
        S$est[idx] <- y; S$se[idx] <- s; S$period[idx] <- t; S$ma[idx] <- src
        S$founding[idx] <- founding; S$mu[idx] <- mu
        # the frozen generator draws the re-used samples here; the draw is kept so that the
        # sample process is the frozen one, although membership is not used in this test
        if (n_old) sample.int(length(avail), n_old)
        pool[[j]] <- c(have, idx)
        ma_ids[[j]] <- c(ma_ids[[j]], src)
        if (founding && kind[j] == "benchmark") add_version(j, mu + infl, yr, "historical", src, FALSE)
      }
    }
    ay <- start + max(offs)  # end-of-period revisions, dated at the period's last checkpoint
    for (j in which(entry <= t)) {
      if (sc %in% c("P1", "S2") && !is_new[j] && t %in% c(2L, 4L)) {
        b <- if (sc == "P1") sgn[j] * P$p1_path[t + 1L] else sgn[j] * P$stagnant_bias * (if (t == 2L) -1 else 1)
        add_version(j, mu0[j] + b, ay, "theory_derived", NA_character_, TRUE)
      }
      if (sc == "P3" && t < P$T)
        add_version(j, mu_at(j, t + 1L), ay, "theory_derived", NA_character_, TRUE)
      if (sc == "D2" && t >= P$d2_first && t < P$T) {
        use <- pool[[j]][S$period[pool[[j]]] <= t - 1L]
        src_used <- ma_ids[[j]][as.integer(sub("^MA(\\d+)_.*$", "\\1", ma_ids[[j]])) <= t - 1L]
        add_version(j, mean(S$mu[use]), ay, "historical", paste(src_used, collapse = ";"), FALSE)
      }
    }
  }
  samples <- data.frame(sample_id = S$id, relation = S$rel, year = S$year, estimate = S$est, se = S$se,
                        period = S$period, first_ma = S$ma, founding = S$founding, mu = S$mu,
                        stringsAsFactors = FALSE)
  versions <- data.frame(relation = vapply(V, `[[`, "", "relation"), version = vapply(V, `[[`, 1L, "version"),
                         target = vapply(V, `[[`, 1, "target"), eps = vapply(V, `[[`, 1, "eps"),
                         anchor_year = vapply(V, `[[`, 1L, "anchor_year"),
                         anchor_type = vapply(V, `[[`, "", "anchor_type"),
                         anchor_id = vapply(V, function(v) as.character(v$anchor_id), ""),
                         prospective = vapply(V, `[[`, TRUE, "prospective"), stringsAsFactors = FALSE)
  versions <- versions[order(versions$relation, versions$version), ]
  rownames(versions) <- NULL
  list(cell = cell, samples = samples, versions = versions,
       relations = data.frame(relation = rel, mu0 = mu0, entry = entry, new = is_new, kind = kind,
                              stringsAsFactors = FALSE),
       truth = scenario_class[[sc]])
}

# Study-level sheet without commitment values: one row per primary sample, with the index
# (vrow) of the commitment version in force: the latest version dated strictly before the
# sample's year (rows dated at or before the first version keep version 1). Commitments are
# external to the rows (anchor_id "external_<...>"), as in the frozen study-level analysis.
# Source: studies/sim2-validation/R/generators.R (attach_commitments), R/metrics.R (study_rows).
make_sheet <- function(p) {
  d <- p$samples
  v <- p$versions
  vi <- split(seq_len(nrow(v)), v$relation)
  pick <- integer(nrow(d))
  for (r in names(vi)) {
    i <- which(d$relation == r)
    k <- vi[[r]]
    pick[i] <- k[pmax(1L, findInterval(d$year[i] - 1L, v$anchor_year[k]))]
  }
  out <- data.frame(source_id = d$sample_id, relation = d$relation, year = d$year, estimate = d$estimate,
                    se = d$se, anchor_year = v$anchor_year[pick], anchor_type = v$anchor_type[pick],
                    anchor_id = v$anchor_id[pick], period = d$period, mu = d$mu,
                    version = v$version[pick], prospective = v$prospective[pick], vrow = pick,
                    stringsAsFactors = FALSE)
  ext <- !is.na(out$anchor_id)
  out$anchor_id[ext] <- paste0("external_", gsub(";", "+", out$anchor_id[ext], fixed = TRUE))
  out <- out[order(out$year, out$relation), ]
  rownames(out) <- NULL
  out
}

# Commitment values and the delta_se each procedure shows to the scoring, per version.
# delta = target + u * eps: the true SD of every commitment around its target is u.
# tau_rel, fse_rel: named vectors by relation (the imputation values).
commitments_at <- function(v, u, proc, tau_rel, fse_rel) {
  nontheory <- v$anchor_type != "theory_derived"
  v$delta <- v$target + u * v$eps
  v$delta_se <- switch(proc,
    ref = rep(u, nrow(v)),
    zero = rep(NA_real_, nrow(v)),
    tau = ifelse(nontheory, unname(tau_rel[v$relation]), NA_real_),
    fse = ifelse(nontheory, unname(fse_rel[v$relation]), NA_real_))
  v
}

# The founding SE of each relation in a sheet, by the package's rule for commitment =
# "earliest" (R/program.R:192-205): inverse-variance SE of the estimates in the earliest year.
# The full-package route takes it from qtp_founders() itself; the two routes are compared.
founding_se <- function(relation, year, estimate, se) {
  ok <- !is.na(estimate) & !is.na(se)
  vapply(split(which(ok), relation[ok]), function(i) {
    first <- i[year[i] == min(year[i])]
    sqrt(1 / sum(1 / se[first]^2))
  }, 1)
}

# ------------------------------------------------------------------ realized class (reported check)
# The class definitions of the validation study applied to the realized bias paths of one
# program at one u (amendment, section 3.4, "realized truth"). Source:
# studies/sim2-validation/R/metrics.R (latent_truth) and R/rules.R (latent_class), written for
# one program. For u > 0 it is the calibrated version with the stated SE equal to u (what the
# reference procedure tells the scoring); for u = 0 the commitments are exact, the calibration
# clause has nothing to evaluate, and the absolute version is used. It shows how far the
# scenario's class still describes the realized program once every commitment carries an error
# of SD u. It is reported only: no deciding quantity uses it (protocol.md, sections 3 and 6).
# base: the sheet of make_sheet(p) (rows ordered by year and relation).
realized_class <- function(p, base, u) {
  v <- p$versions
  rel <- p$relations
  vdelta <- v$target + u * v$eps
  bias <- vdelta[base$vrow] - base$mu
  core_rel <- rel$relation[!rel$new]
  core <- base$relation %in% core_rel
  scored <- base$year > base$anchor_year
  first_rms <- function(x, i) if (!any(i)) NA_real_ else sqrt(mean(tapply(x[i], base$relation[i], function(z) z[1])^2))
  B <- vapply(1:6, function(t) first_rms(bias, core & scored & base$period == t), 1)
  v1 <- which(v$version == 1L)
  d1 <- vdelta[v1][match(base$relation, v$relation[v1])]
  Bv1_6 <- first_rms(d1 - base$mu, core & scored & base$period == 6L)
  nw <- base$relation %in% rel$relation[rel$new] & scored
  Bnew <- if (any(nw)) sqrt(mean(tapply(bias[nw], base$relation[nw], function(z) mean(z^2)))) else NA_real_
  naive <- if (any(rel$new)) {
    cv <- which(v$relation %in% core_rel)
    sqrt(mean(vapply(which(rel$new), function(j) {
      y0 <- EXT$Y0 + EXT$plen * (rel$entry[j] - 1L) - 1L
      c0 <- cv[v$anchor_year[cv] <= y0]
      c0 <- c0[!duplicated(v$relation[c0], fromLast = TRUE)]
      (mean(vdelta[c0]) - rel$mu0[j])^2 }, 1)))
  } else NA_real_
  i1 <- core & scored & base$version == 1L
  zf <- if (u > 0 && any(i1)) sqrt(mean(tapply((bias / u)[i1], base$relation[i1], function(z) z[1])^2)) else NA_real_
  pr <- any(v$version > 1L & v$prospective)
  pn <- any(rel$new & rel$kind == "theory")
  G <- B[6] - B[2]
  Bmax <- max(B[2:6], na.rm = TRUE); Bmin <- min(B[2:6], na.rm = TRUE)
  gain_v1 <- Bv1_6 - B[6]
  lab <- "indeterminate"
  set <- function(cond, value) if (lab == "indeterminate" && isTRUE(cond)) lab <<- value
  set(G >= EXT$kappa | (pn & Bnew >= EXT$kappa), "degenerative")
  set((pr & gain_v1 >= EXT$kappa) | (pn & Bnew <= EXT$floor & naive >= EXT$naive_gap), "progressive")
  if (u > 0) set(!pn & !pr & abs(G) < EXT$eps & zf <= EXT$zf_max, "maturing")
  else set(!pn & !pr & abs(G) < EXT$eps & Bmax <= EXT$floor, "maturing")
  set(!pn & abs(G) < EXT$eps & Bmin >= EXT$kappa, "stagnant")
  lab
}

# ------------------------------------------------------------------ accuracy-core features and rule
# Source: studies/sim2-validation/R/metrics.R (per_period, bias2_path, revision_gains,
# naive_forecast, novel_skill, score_study) and R/rules.R (ac_features, rule_ac), reduced to the
# study-level features of the primary accuracy-core rule (bias variant, a priori thresholds)
# and written for one program. `r` is a list of row vectors: relation, period, estimate, se,
# tau, version, prospective, delta, w (bias weights), rev_se (the revision's SD passed to
# qtp_compare()), z, crps, skill_crps, inc (the row is a scored test).
per_period <- function(x, period, keep, fun = mean, T = 6L) {
  vapply(seq_len(T), function(t) { i <- keep & period == t & !is.na(x); if (any(i)) fun(x[i]) else NA_real_ }, 1)
}
mean_na <- function(x) if (any(!is.na(x))) mean(x, na.rm = TRUE) else NA_real_

# Noise-corrected squared bias: mean over relations of ebar^2 - 1 / sum(w), ebar the weighted
# mean of (estimate - delta) with the weights w = 1 / (se^2 + tau^2 + commitment SD^2).
relation_bias2 <- function(e, w, relation) {
  sw <- rowsum(w, relation)
  swe <- rowsum(w * e, relation)
  mean((swe / sw)^2 - 1 / sw)
}
bias2_path <- function(r, keep) {
  e <- r$estimate - r$delta
  vapply(1:6, function(t) {
    i <- which(keep & r$period == t & !is.na(e))
    if (!length(i)) return(NA_real_)
    relation_bias2(e[i], r$w[i], r$relation[i])
  }, 1)
}

# Revisions: each version > 1 against its predecessor on the rows scored under it, with
# qtp_compare() clustered by relation. `versions` carries the delta_se of the procedure: under
# "zero" it is NA and reaches R/accuracy.R:50 through qtp_compare(predecessor_se = NA).
revision_gains <- function(r, keep, versions) {
  i <- which(keep & r$version > 1L)
  if (!length(i)) return(c(rev_n = 0, rev_prospective = NA, rev_t_relation = NA))
  old <- match(paste(r$relation[i], r$version[i] - 1L), paste(versions$relation, versions$version))
  x <- qtpR::qtp_compare(r$estimate[i], r$se[i], versions$delta[old], r$delta[i],
                         predecessor_se = versions$delta_se[old], revised_se = r$rev_se[i],
                         tau = r$tau[i], cluster = r$relation[i])
  s <- summary(x)
  g <- s[s$measure == "crps_gain", ]
  c(rev_n = length(i), rev_prospective = mean(r$prospective[i]), rev_t_relation = g$mean / g$se)
}

# Novel relations: prospective commitments against the naive domain forecast (the mean of the
# core commitments in force when the relation entered), scored as an exact value as in the
# frozen study (delta_se = 0 is passed explicitly there; it is not the default under test).
novel_skill <- function(r, keep, p, versions) {
  rel <- p$relations
  newp <- rel$relation[rel$new & rel$kind == "theory"]
  none <- c(novel_n = 0, novel_skill = NA, novel_b2 = NA)
  if (!length(newp)) return(none)
  i <- which(keep & r$relation %in% newp)
  if (!length(i)) return(none)
  core_v <- versions[versions$relation %in% rel$relation[!rel$new], ]
  naive <- vapply(newp, function(j) {
    y0 <- versions$anchor_year[versions$relation == j][1]
    cv <- core_v[core_v$anchor_year <= y0, ]
    cv <- cv[!duplicated(cv$relation, fromLast = TRUE), ]
    mean(cv$delta)
  }, 1)
  a <- qtpR::qtp_accuracy(r$estimate[i], r$se[i], unname(naive[r$relation[i]]), 0, r$tau[i])
  c(novel_n = length(i), novel_skill = mean(a$crps - r$crps[i]),
    novel_b2 = relation_bias2(r$estimate[i] - r$delta[i], r$w[i], r$relation[i]))
}

ac_features <- function(r, p, versions) {
  core <- r$relation %in% p$relations$relation[!p$relations$new]
  keep <- r$inc & core
  b2 <- bias2_path(r, keep)
  z2 <- per_period(r$z^2, r$period, keep)
  sk <- per_period(r$skill_crps, r$period, keep)
  rv <- revision_gains(r, r$inc, versions)
  nv <- novel_skill(r, r$inc, p, versions)
  Be <- sqrt(max(0, mean_na(b2[2:3])))
  Bl <- sqrt(max(0, mean_na(b2[5:6])))
  data.frame(dB = Bl - Be, B_late = Bl, z2_excess = mean_na(z2[5:6]) - 1,
             skill_late = mean_na(sk[5:6]),
             rev_prosp = if (rv[["rev_n"]] > 0) rv[["rev_prospective"]] else 0,
             rev_t = if (is.na(rv[["rev_t_relation"]])) 0 else rv[["rev_t_relation"]],
             novel = nv[["novel_n"]] > 0, B_new = sqrt(max(0, nv[["novel_b2"]])),
             novel_skill = nv[["novel_skill"]])
}

# Ordered decision list of the accuracy-core rule, bias variant (rules.R, rule_ac).
rule_ac <- function(F, th = AC_APRIORI) {
  d <- F$dB
  g <- th[["g"]]
  lab <- rep("unclassified", nrow(F))
  set <- function(cond, value) { cond <- cond & lab == "unclassified" & !is.na(cond); lab[cond] <<- value }
  set(F$novel & F$B_new >= th[["b_N"]], "degenerative")
  set(F$novel & F$B_new < th[["b_N"]] & F$novel_skill >= th[["s_N"]], "progressive")
  set(d >= g, "degenerative")
  set(d <= -g & F$rev_prosp > .5 & F$rev_t >= th[["r"]], "progressive")
  set(F$rev_prosp > .5 & F$skill_late >= th[["s_A"]], "progressive")
  set(abs(d) < g & F$z2_excess <= th[["c"]], "maturing")
  set(abs(d) < g & F$z2_excess > th[["c"]], "stagnant")
  lab
}

STATS <- c("label", "coverage", "mean_z2", "mean_log_score", "mean_crps", "skill_log", "skill_crps",
           "dB", "z2_excess", "skill_late")
program_stats <- function(F, coverage, mean_z2, mean_log_score, mean_crps, skill_log, skill_crps) {
  c(label = match(rule_ac(F), LABELS), coverage = coverage, mean_z2 = mean_z2,
    mean_log_score = mean_log_score, mean_crps = mean_crps, skill_log = skill_log,
    skill_crps = skill_crps, dB = F$dB, z2_excess = F$z2_excess, skill_late = F$skill_late)
}

# ------------------------------------------------------------------ scoring: the package fit
# qtp() as a user would call it on a study-level sheet, with the settings of the frozen
# study-level analysis (holdout = "later"; tau = "relation" and reference = "cumulative" are
# the package defaults). Warnings are captured, not suppressed: the issue lines are returned.
fit_sheet <- function(sheet) {
  msgs <- character()
  fit <- withCallingHandlers(
    qtpR::qtp(sheet, commitment = "provided", holdout = "later"),
    warning = function(w) { msgs <<- c(msgs, conditionMessage(w)); invokeRestart("muffleWarning") })
  list(fit = fit, messages = msgs)
}
warning_category <- function(msg) {
  if (!length(msg)) return(character())
  lines <- trimws(unlist(strsplit(msg, "\n", fixed = TRUE)))
  items <- lines[startsWith(lines, "*")]
  if (!length(items)) items <- lines[1]
  gsub("[0-9]+", "N", items)
}
SHEET_COLS <- c("source_id", "relation", "year", "estimate", "se", "delta", "delta_se", "anchor_year",
                "anchor_type", "anchor_id", "period", "mu", "version", "prospective")

# One qtp() fit per program: the blank sheet (every delta_se missing) with the commitments at
# U_PREP. It is the default under test on the package's own path (R/program.R:519). Its rows
# give what does not depend on the commitments' values or delta_se: which rows are tests, tau,
# and the reference forecast's scores. Built-in checks on this fit:
#  (a) every commitment is external to the rows: anchor_tau_share = 0 and commitment_sd = 0;
#  (b) its accuracy scores equal qtp_accuracy() called with delta_se = NA (R/accuracy.R:50)
#      and with delta_se omitted (R/accuracy.R:37);
#  (c) qtp() names the blank delta_se among its issues (R/program.R:644-646).
prepare_program <- function(p) {
  base <- make_sheet(p)
  v0 <- commitments_at(p$versions, U_PREP, "zero")
  sheet <- base
  sheet$delta <- v0$delta[base$vrow]
  sheet$delta_se <- NA_real_
  f <- fit_sheet(sheet[SHEET_COLS])
  r <- f$fit$rows
  stopifnot(identical(r$source_id, base$source_id), !anyNA(r$delta))
  scored <- r$included & !is.na(r$crps)
  cols <- c("z", "log_score", "crps")
  a_na <- qtpR::qtp_accuracy(r$estimate, r$se, r$delta, NA_real_, r$tau)
  a_def <- qtpR::qtp_accuracy(r$estimate, r$se, r$delta, tau = r$tau)
  direct <- max(abs(as.matrix(r[cols]) - as.matrix(a_na[cols])), abs(as.matrix(r[cols]) - as.matrix(a_def[cols])))
  tau_rel <- tapply(r$tau, r$relation, function(x) x[1])
  stopifnot(all(r$tau == tau_rel[r$relation]))
  nontheory_row <- r$anchor_type != "theory_derived"
  list(base = base, rows = r, included = r$included, tau_rel = tau_rel, relations = sort(unique(r$relation)),
       fse_rel = founding_se(r$relation, r$year, r$estimate, r$se),
       categories = warning_category(f$messages),
       info = c(n_rows = nrow(r), n_scored = sum(scored), n_skill = sum(r$included & !is.na(r$skill_log)),
                blank_nontheory = sum(scored & nontheory_row), blank_theory = sum(scored & !nontheory_row),
                share0 = as.numeric(all(r$anchor_tau_share == 0) && all(r$commitment_sd == 0)),
                direct_maxdiff = direct,
                warned_blank = as.numeric(any(grepl("blank delta_se", f$messages, fixed = TRUE))),
                bf_rows_zero = sum(scored & !is.na(r$log_bf))))
}

# Scores of one procedure at one u, from the exported scoring function. The value carries the
# attribute "rel": the mean log-score and CRPS skill of every relation. Under "zero" the
# delta_se it receives is NA, so R/accuracy.R:50 is applied. Skill is the difference from the
# reference scores of the fit, as qtp() computes it. Program means are those of
# qtp_aggregate(): accuracy over scored rows, skill over included rows with a reference.
fast_stats <- function(prep, p, u, proc) {
  r <- prep$rows
  v <- commitments_at(p$versions, u, proc, prep$tau_rel, prep$fse_rel)
  delta <- v$delta[prep$base$vrow]
  dse <- v$delta_se[prep$base$vrow]
  a <- qtpR::qtp_accuracy(r$estimate, r$se, delta, dse, r$tau)
  inc <- prep$included & !is.na(a$crps)
  skill_log <- a$log_score - r$ref_log_score
  skill_crps <- r$ref_crps - a$crps
  rr <- list(relation = r$relation, period = r$period, estimate = r$estimate, se = r$se, tau = r$tau,
             version = r$version, prospective = r$prospective, delta = delta, w = 1 / a$pred_sd^2,
             rev_se = dse, z = a$z, crps = a$crps, skill_crps = skill_crps, inc = inc)
  st <- program_stats(ac_features(rr, p, v), mean(a$covered_95[inc]), mean(a$z[inc]^2), mean(a$log_score[inc]),
                      mean(a$crps[inc]), mean_na(skill_log[prep$included]), mean_na(skill_crps[prep$included]))
  # the mean skill of every relation (secondary: relation-level sign flips), as
  # qtp_aggregate(fit, "relation") reports it: over the relation's included rows with a reference
  attr(st, "rel") <- list(log = relation_means(skill_log, prep$included, r$relation, prep$relations),
                          crps = relation_means(skill_crps, prep$included, r$relation, prep$relations))
  st
}
relation_means <- function(x, keep, relation, levels) {
  out <- stats::setNames(rep(NA_real_, length(levels)), levels)
  i <- keep & !is.na(x)
  if (any(i)) { m <- tapply(x[i], relation[i], mean); out[names(m)] <- m }
  out
}

# The same statistics through the package alone: qtp() on the sheet that carries the
# procedure's delta_se column, qtp_aggregate() for the program means, the fit's own
# commitment_sd in the bias weights and in the revision test (the frozen formulas), tau from
# the fit and the founding SE from qtp_founders(commitment = "earliest"), and the mean skill of
# every relation from qtp_aggregate(fit, "relation").
package_stats <- function(prep, p, u) {
  base <- prep$base
  out <- c()
  cats <- character()
  rel <- list()
  tau_rel <- fse_rel <- NULL
  for (proc in c("zero", "ref", "tau", "fse")) {
    v <- commitments_at(p$versions, u, proc, tau_rel, fse_rel)
    sheet <- base
    sheet$delta <- v$delta[base$vrow]
    sheet$delta_se <- v$delta_se[base$vrow]
    f <- fit_sheet(sheet[SHEET_COLS])
    cats <- c(cats, warning_category(f$messages))
    r <- f$fit$rows
    if (proc == "zero") {
      tau_rel <- tapply(r$tau, r$relation, function(x) x[1])
      fnd <- qtpR::qtp_founders(sheet[c("source_id", "relation", "year", "estimate", "se")],
                                commitment = "earliest", ties = "pool")
      fse_rel <- tapply(fnd$delta_se, fnd$relation, function(x) x[1])
    }
    a <- qtpR::qtp_aggregate(f$fit)
    ar <- qtpR::qtp_aggregate(f$fit, "relation")
    lev <- sort(unique(r$relation))
    rel[[proc]] <- list(log = stats::setNames(ar$skill_log[match(lev, ar$group)], lev),
                        crps = stats::setNames(ar$skill_crps[match(lev, ar$group)], lev))
    rr <- list(relation = r$relation, period = r$period, estimate = r$estimate, se = r$se, tau = r$tau,
               version = r$version, prospective = r$prospective, delta = r$delta,
               w = 1 / (r$se^2 + r$tau^2 + r$commitment_sd^2), rev_se = r$commitment_sd, z = r$z,
               crps = r$crps, skill_crps = r$skill_crps, inc = r$included & !is.na(r$crps))
    st <- program_stats(ac_features(rr, p, v), a$coverage_95, a$mean_z2, a$mean_log_score, a$mean_crps,
                        a$skill_log, a$skill_crps)
    out[paste0(proc, "_", names(st))] <- st
  }
  for (alt in ALT) {
    out[paste0(alt, "_relflip_log")] <- rel_flip(rel[[alt]]$log, rel$ref$log)
    out[paste0(alt, "_relflip_crps")] <- rel_flip(rel[[alt]]$crps, rel$ref$crps)
  }
  attr(out, "categories") <- cats
  attr(out, "rel") <- rel
  out
}

# ------------------------------------------------------------------ cell summaries
se_mean <- function(x) { x <- x[!is.na(x)]; if (length(x) < 2L) NA_real_ else stats::sd(x) / sqrt(length(x)) }
# One row of cells.csv: one cell at one look. X holds the per-program values of the cell's
# blocks 1 to `look`, in program order; path is the full-package check of the cell (program 1);
# warn_other counts the warnings raised outside qtp() in those blocks. Returns a named list.
# Nothing in it depends on timing, on the worker or on the order of execution.
cell_summary <- function(header, cell, look, X, path, warn_other) {
  truth <- match(cell$class, LABELS)
  s <- list(mode = header$mode, base_seed = header$base_seed, look = look, cell = cell$cell,
            sc_cell = cell$sc_cell, fcell = cell$fcell, scenario = cell$scenario, class = cell$class,
            family = cell$family, founder = cell$founder, magnitude = cell$magnitude,
            precision = cell$precision, tau = cell$tau, late_freq = cell$late_freq, overlap = cell$overlap,
            u = cell$u, n = nrow(X))
  add <- function(name, x) {
    s[[name]] <<- mean_na(x)
    s[[paste0(name, "_mcse")]] <<- se_mean(x)
  }
  hit <- list(); lab <- list()
  for (p in PROCS) {
    lab[[p]] <- X[, paste0(p, "_label")]
    hit[[p]] <- as.numeric(lab[[p]] == truth)
    add(paste0("recall_", p), hit[[p]])
    for (k in seq_along(LABELS)) s[[paste0("n_", p, "_", LABELS[k])]] <- sum(lab[[p]] == k)
    add(paste0("cov_", p), X[, paste0(p, "_coverage")])
    add(paste0("z2_", p), X[, paste0(p, "_mean_z2")])
    add(paste0("logs_", p), X[, paste0(p, "_mean_log_score")])
    add(paste0("crps_", p), X[, paste0(p, "_mean_crps")])
    add(paste0("skill_log_", p), X[, paste0(p, "_skill_log")])
    add(paste0("skill_crps_", p), X[, paste0(p, "_skill_crps")])
    add(paste0("pos_log_", p), as.numeric(X[, paste0(p, "_skill_log")] > 0))
    add(paste0("pos_crps_", p), as.numeric(X[, paste0(p, "_skill_crps")] > 0))
  }
  flip <- function(a, b) as.numeric((a > 0) != (b > 0))  # NA when either mean skill is missing
  affected <- NULL
  for (p in ALT) {
    fl <- flip(X[, paste0(p, "_skill_log")], X[, "ref_skill_log"])
    fc <- flip(X[, paste0(p, "_skill_crps")], X[, "ref_skill_crps"])
    ch <- as.numeric(lab[[p]] != lab[["ref"]])
    add(paste0("change_", p), ch)                        # deciding for p = "zero" (protocol.md, section 7)
    add(paste0("flip_log_", p), fl)                      # deciding for p = "zero"
    add(paste0("flip_crps_", p), fc)                     # deciding for p = "zero"
    s[[paste0("flip_n_", p)]] <- sum(!is.na(fl) & !is.na(fc))
    add(paste0("drecall_", p), hit[[p]] - hit[["ref"]])  # against the scenario class: reported only
    add(paste0("relflip_log_", p), X[, paste0(p, "_relflip_log")])
    add(paste0("relflip_crps_", p), X[, paste0(p, "_relflip_crps")])
    add(paste0("dcov_", p), X[, paste0(p, "_coverage")] - X[, "ref_coverage"])
    add(paste0("dskill_log_", p), X[, paste0(p, "_skill_log")] - X[, "ref_skill_log"])
    add(paste0("dskill_crps_", p), X[, paste0(p, "_skill_crps")] - X[, "ref_skill_crps"])
    if (p == "zero") affected <- as.numeric(ch == 1 | fl %in% 1 | fc %in% 1)
  }
  # NA -> error (protocol.md, section 5): programs the rule would stop, and whether the
  # default's result for them differs materially from the reference result.
  stop_nt <- as.numeric(X[, "blank_nontheory"] > 0)
  add("stop_nontheory", stop_nt)
  add("stop_any", as.numeric(X[, "blank_nontheory"] + X[, "blank_theory"] > 0))
  add("affected_zero", affected)
  add("stopped_affected", stop_nt * affected)
  add("stopped_unaffected", stop_nt * (1 - affected))
  add("passed_affected", (1 - stop_nt) * affected)
  # the scenario class as a truth (protocol.md, section 3): realized class of the program
  add("real_same", X[, "real_same"])
  add("real_indet", X[, "real_indet"])
  # built-in checks
  s$null_maxdiff <- if (cell$u == 0) {
    a <- X[, paste0("zero_", STATS), drop = FALSE]; b <- X[, paste0("ref_", STATS), drop = FALSE]
    if (!identical(is.na(unname(a)), is.na(unname(b)))) Inf else max(0, abs(a - b), na.rm = TRUE)
  } else NA_real_
  s$path_maxdiff <- path$maxdiff
  s$path_programs <- path$programs
  s$direct_maxdiff <- max(X[, "direct_maxdiff"])
  s$share0 <- mean(X[, "share0"])
  s$warned_blank <- mean(X[, "warned_blank"])
  s$bf_rows_zero <- sum(X[, "bf_rows_zero"])
  s$warn_other <- warn_other
  add("rows_sheet", X[, "n_rows"])
  add("rows_scored", X[, "n_scored"])
  add("rows_skill", X[, "n_skill"])
  # what produced the row: the design version, the fingerprint of the package code and the
  # md5 of run.R. verdict.R compares them with FREEZE.txt.
  s$design <- header$design
  s$r_md5 <- header$r_md5
  s$script_md5 <- header$script_md5
  s
}
bind_rows <- function(rows) {
  cols <- names(rows[[1]])
  stopifnot(all(vapply(rows, function(r) identical(names(r), cols), TRUE)))
  as.data.frame(stats::setNames(lapply(cols, function(k) unlist(lapply(rows, `[[`, k), use.names = FALSE)), cols),
                stringsAsFactors = FALSE)
}

save_atomic <- function(obj, file) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  tmp <- paste0(file, ".tmp")
  saveRDS(obj, tmp)
  for (i in 1:5) {
    if (file.exists(file)) unlink(file)
    if (isTRUE(file.rename(tmp, file)) && file.exists(file)) return(invisible(TRUE))
    Sys.sleep(i / 2)
  }
  stop("could not write ", file)
}

# ------------------------------------------------------------------ one unit of work
# task: list(mode, block, reps = programs per block, cells = the grid rows (as lists) of the
# unit's cells still to do, files, seed = the stream of the sc_cell, header, progress). Block
# k holds programs (k - 1) * reps + 1 .. k * reps of the sc_cell: program b uses the b-th
# substream of the stream, whatever the block size. Each program is generated and fitted once
# and scored at the u of every cell in the task. Program 1 (block 1) is also computed through
# the package alone (package_stats()). Warnings raised inside qtp() are captured by fit_sheet();
# every other warning raised while the unit runs is captured here and counted.
rel_flip <- function(a, b) { ok <- !is.na(a) & !is.na(b); if (any(ok)) mean((a[ok] > 0) != (b[ok] > 0)) else NA_real_ }
run_unit <- function(task) {
  t0 <- proc.time()[[3]]
  set_kind()
  nu <- length(task$cells)
  X <- replicate(nu, vector("list", task$reps), simplify = FALSE)
  path <- vector("list", nu)
  cats <- replicate(nu, character(), simplify = FALSE)
  other <- character()
  psec <- numeric(task$reps)
  first <- (task$block - 1L) * task$reps
  s <- task$seed
  for (i in seq_len(first)) s <- parallel::nextRNGSubStream(s)
  t_check <- 0
  withCallingHandlers({
    for (b in seq_len(task$reps)) {
      tb <- proc.time()[[3]]; tc <- 0
      s <- parallel::nextRNGSubStream(s)
      assign(".Random.seed", s, envir = globalenv())
      p <- generate_program(task$cells[[1]])
      prep <- prepare_program(p)
      xs <- vector("list", nu)
      for (k in seq_len(nu)) {
        u <- task$cells[[k]]$u
        x <- c(); rel <- list()
        for (proc in PROCS) {
          st <- fast_stats(prep, p, u, proc)
          rel[[proc]] <- attr(st, "rel"); attr(st, "rel") <- NULL
          x[paste0(proc, "_", names(st))] <- st
        }
        for (a in ALT) {
          x[paste0(a, "_relflip_log")] <- rel_flip(rel[[a]]$log, rel$ref$log)
          x[paste0(a, "_relflip_crps")] <- rel_flip(rel[[a]]$crps, rel$ref$crps)
        }
        if (first + b == 1L) {
          t1 <- proc.time()[[3]]
          pk <- package_stats(prep, p, u)
          cats[[k]] <- c(cats[[k]], attr(pk, "categories"))
          relp <- attr(pk, "rel")
          pk <- c(pk)
          fa <- x[names(pk)]
          lab <- grepl("_label$", names(pk))
          fr <- unlist(rel[PROCS]); pr <- unlist(relp[PROCS])
          same <- identical(is.na(unname(fa)), is.na(unname(pk))) && all(fa[lab] == pk[lab]) &&
            identical(names(fr), names(pr)) && identical(is.na(unname(fr)), is.na(unname(pr)))
          path[[k]] <- list(maxdiff = if (same) max(0, abs(fa - pk), abs(fr - pr), na.rm = TRUE) else Inf, programs = 1L)
          tc <- tc + proc.time()[[3]] - t1
        }
        rc <- realized_class(p, prep$base, u)
        x[c("real_class", "real_same", "real_indet")] <- c(match(rc, REALIZED), rc == task$cells[[k]]$class, rc == "indeterminate")
        xs[[k]] <- x
      }
      t_check <- t_check + tc
      # seconds this program took, without the full-package check (timing only; kept outside
      # the per-program values, which are reproducible)
      psec[b] <- proc.time()[[3]] - tb - tc
      for (k in seq_len(nu)) X[[k]][[b]] <- c(xs[[k]], prep$info)
      if (length(prep$categories))
        for (k in seq_len(nu)) cats[[k]] <- c(cats[[k]], paste("blank sheet:", prep$categories))
    }
  }, warning = function(w) {
    other <<- c(other, paste("outside qtp():", gsub("[0-9]+", "N", strsplit(conditionMessage(w), "\n", fixed = TRUE)[[1]][1])))
    invokeRestart("muffleWarning")
  })
  seconds <- proc.time()[[3]] - t0
  for (k in seq_len(nu)) {
    save_atomic(c(task$header, list(cell = task$cells[[k]], block = task$block, reps = task$reps,
                                    first_program = first + 1L, programs = do.call(rbind, X[[k]]), path = path[[k]],
                                    warning_categories = c(table(c(cats[[k]], other))), other_warnings = length(other),
                                    timing = list(unit_seconds = seconds, unit_cells = nu, check_seconds = t_check,
                                                  program_seconds = psec,
                                                  finished = format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC", usetz = TRUE)))),
                task$files[[k]])
  }
  list(seconds = seconds, check_seconds = t_check)
}
run_unit_safe <- function(task) {
  r <- tryCatch(run_unit(task), error = function(e) e)
  ok <- !inherits(r, "error")
  ids <- vapply(task$cells, function(c) c$cell, 1L)
  line <- sprintf("mode=%s %s block %d cells %s %s %.1fs\n", task$mode, format(Sys.time(), "%Y-%m-%d %H:%M:%S"), task$block,
                  paste(sprintf("%04d", ids), collapse = ","),
                  if (ok) "ok" else paste("ERROR:", conditionMessage(r)), if (ok) r$seconds else NA_real_)
  try(cat(line, file = task$progress, append = TRUE), silent = TRUE)
  list(cells = ids, block = task$block, ok = ok, error = if (ok) "" else conditionMessage(r),
       seconds = if (ok) r$seconds else NA_real_, check_seconds = if (ok) r$check_seconds else NA_real_)
}

# ------------------------------------------------------------------ fingerprints and the freeze
md5_file <- function(f) unname(tools::md5sum(f))
# Fingerprint of the package code that is loaded: the md5 sums of R/*.R, in file-name order,
# written on one line to a temporary file under tmpdir, and the md5 of that file.
package_fingerprint <- function(repo, tmpdir) {
  r_files <- sort(list.files(file.path(repo, "R"), "\\.[Rr]$", full.names = TRUE), method = "radix")
  tmp <- file.path(tmpdir, ".r-md5.tmp")
  on.exit(unlink(tmp))
  writeLines(paste(unname(tools::md5sum(r_files)), collapse = ""), tmp)
  md5_file(tmp)
}
# read-only git commands; --no-optional-locks keeps `status` from refreshing the index file
git_state <- function(repo) {
  git <- function(...) tryCatch(suppressWarnings(system2("git", c("--no-optional-locks", "-C", shQuote(repo), ...),
                                                         stdout = TRUE, stderr = FALSE)),
                                error = function(e) character())
  commit <- git("rev-parse", "HEAD")
  commit <- if (length(commit) == 1L && grepl("^[0-9a-f]{40}$", commit)) commit else "unavailable"
  list(commit = commit, dirty = if (commit == "unavailable") NA else length(git("status", "--porcelain", "--", "R")) > 0L)
}
# FREEZE.txt (written by freeze.R): lines "key: value". NULL when the file does not exist.
read_freeze <- function(file) {
  if (!file.exists(file)) return(NULL)
  L <- readLines(file, warn = FALSE)
  L <- L[grepl("^[a-z_0-9]+: ", L)]
  stats::setNames(as.list(sub("^[a-z_0-9]+: ", "", L)), sub(": .*$", "", L))
}
freeze_status <- function(frz, header) {
  if (is.null(frz)) return("no FREEZE.txt next to run.R")
  bad <- c(if (!identical(frz$run_md5, header$script_md5)) "run.R",
           if (!identical(frz$package_r_md5, header$r_md5)) "the package code under R/",
           if (!identical(frz$design, header$design)) "the design version")
  if (length(bad)) paste("DIFFERS from FREEZE.txt in:", paste(bad, collapse = ", ")) else "matches FREEZE.txt"
}

# ------------------------------------------------------------------ aggregate files
# Written when every cell of the mode has its block 1. cells.csv has one row per cell and
# look: look k is computed from the blocks 1 to k of every cell, for every k up to the last
# block that all cells have. With one block (the planned run) that is one row per cell.
write_aggregate <- function(out, mode, header, all_cells, cell_file, st, repo, git, frozen) {
  B <- 0L
  while (B < MAX_BLOCKS[[mode]] && all(file.exists(cell_file(all_cells, B + 1L)))) B <- B + 1L
  if (B == 0L) return(NULL)
  files <- lapply(seq_len(B), function(k) lapply(all_cells, function(id) readRDS(cell_file(id, k))))
  hdr_ok <- vapply(seq_len(B), function(k) all(vapply(files[[k]], function(f) identical(f[names(header)], header), TRUE)), TRUE)
  if (!all(hdr_ok)) stop("cell files with a different header in --out (block ", paste(which(!hdr_ok), collapse = ", "), ")")
  rows <- list()
  for (look in seq_len(B)) for (i in seq_along(all_cells)) {
    X <- do.call(rbind, lapply(seq_len(look), function(k) files[[k]][[i]]$programs))
    rows[[length(rows) + 1L]] <- cell_summary(header, files[[1]][[i]]$cell, look, X, files[[1]][[i]]$path,
                                              sum(vapply(seq_len(look), function(k) files[[k]][[i]]$other_warnings, 1L)))
  }
  cells <- bind_rows(rows)
  cells <- cells[order(cells$look, cells$cell), ]
  utils::write.csv(cells, file.path(out, "cells.csv"), row.names = FALSE)
  flat <- unlist(files, recursive = FALSE)
  timing <- bind_rows(lapply(flat, function(f) list(
    mode = mode, cell = f$cell$cell, block = f$block, sc_cell = f$cell$sc_cell, unit_cells = f$timing$unit_cells,
    unit_seconds = f$timing$unit_seconds, check_seconds = f$timing$check_seconds,
    program_seconds = mean(f$timing$program_seconds), first_program_seconds = f$timing$program_seconds[1],
    cell_seconds = f$timing$unit_seconds / f$timing$unit_cells, rows_sheet = mean(f$programs[, "n_rows"]),
    programs = nrow(f$programs), finished = f$timing$finished)))
  timing <- timing[order(timing$block, timing$cell), ]
  utils::write.csv(timing, file.path(out, "timing.csv"), row.names = FALSE)
  wc <- table(unlist(lapply(flat, function(f) rep(names(f$warning_categories), f$warning_categories))))
  expected <- vapply(names(wc), function(w) any(vapply(EXPECTED_WARNINGS, grepl, TRUE, x = w, fixed = TRUE)), TRUE)
  utils::write.csv(data.frame(mode = rep(mode, length(wc)), category = names(wc), count = as.integer(wc),
                              expected = unname(expected)),
                   file.path(out, "warnings.csv"), row.names = FALSE)
  last <- cells[cells$look == B, ]
  programs <- sum(last$n)
  worker_seconds <- sum(timing$cell_seconds)
  check_seconds <- sum(timing$check_seconds / timing$unit_cells)
  ok_all <- function(v) !anyNA(v) && all(v)
  checks <- c(
    null = ok_all(cells$null_maxdiff[cells$u == 0] == 0),
    full_package = ok_all(cells$path_maxdiff <= PATH_TOL) && ok_all(cells$path_programs >= 1L),
    direct = ok_all(cells$direct_maxdiff <= DIRECT_TOL) && ok_all(cells$share0 == 1),
    warned = ok_all(cells$warned_blank == 1),
    programs_per_cell = ok_all(cells$n == cells$look * BLOCK[[mode]]),
    flips_defined = ok_all(cells$flip_n_zero == cells$n),
    deciding_columns_complete = !anyNA(cells[cells$u > 0, c("change_zero", "change_zero_mcse", "flip_log_zero",
                                                         "flip_log_zero_mcse", "flip_crps_zero", "flip_crps_zero_mcse")]))
  stamp <- function(t) format(t, "%Y-%m-%d %H:%M:%S %Z")
  done_inv <- Filter(function(v) v$status == "finished", st$invocations)
  worked <- Filter(function(v) v$cells_finished > 0L, done_inv)
  if (!length(worked)) worked <- done_inv
  open_inv <- Filter(function(v) v$status != "finished", st$invocations)
  manifest <- c(
    "SCO-016 simulation manifest",
    paste("mode:", mode),
    paste("design:", DESIGN_VERSION),
    paste("cells:", length(all_cells), "| programs per cell and block:", BLOCK[[mode]], "| blocks complete (looks in cells.csv):", B,
          "of at most", MAX_BLOCKS[[mode]], "| programs per cell at the last look:", B * BLOCK[[mode]],
          "| program-by-u evaluations:", programs, "| distinct programs:", programs / length(U_LEVELS)),
    paste("start:", stamp(st$invocations[[1]]$start), "(first invocation)"),
    paste("end:", if (length(worked)) stamp(worked[[length(worked)]]$end) else "none", "(last finished invocation that ran cells)"),
    paste("cores:", paste(unique(vapply(worked, function(v) v$cores, 1L)), collapse = ", "),
          "| wall seconds of the finished invocations that ran cells:", round(sum(vapply(worked, function(v) v$wall, 1)), 1)),
    paste0("invocations: ", paste(vapply(seq_along(st$invocations), function(i) { v <- st$invocations[[i]]
      if (v$status != "finished")
        return(sprintf("[%d] started %s, %d core(s), --blocks=%d, %d cell block(s) to run, commit %s: NOT FINISHED (interrupted, or still running)",
                       i, stamp(v$start), v$cores, v$blocks, v$to_run, substr(v$commit, 1, 7)))
      sprintf("[%d] %s to %s, %d core(s), --blocks=%d, %d cell block(s) finished, %d failed, %.1f s, commit %s%s", i, stamp(v$start),
              stamp(v$end), v$cores, v$blocks, v$cells_finished, v$cells_failed, v$wall, substr(v$commit, 1, 7),
              if (isTRUE(v$dirty)) " with uncommitted changes under R/" else "") }, ""), collapse = "; ")),
    paste("invocations that did not finish:", length(open_inv),
          if (length(open_inv)) "(their finished cells are in the output; see the list above)" else ""),
    paste("worker seconds, all cells and blocks:", round(worker_seconds, 1), "| of which full-package check:",
          round(check_seconds, 1), "| worker seconds per distinct program, check excluded:",
          round((worker_seconds - check_seconds) / (programs / length(U_LEVELS)), 4)),
    paste("seed scheme: RNGkind L'Ecuyer-CMRG / Inversion / Rejection; base seed", BASE_SEED[[mode]],
          "(pilot 9160160, full 4160160); stream of a cell = nextRNGStream applied sc_cell times to",
          "set.seed(base seed), sc_cell = ceiling(cell / 4); program b of the cell = nextRNGSubStream",
          "applied b times to that stream; block k holds programs (k - 1) x", BLOCK[[mode]], "+ 1 to k x", BLOCK[[mode]],
          "; the four u levels of one sc_cell share their streams (common random numbers)"),
    paste("R:", R.version.string),
    paste("platform:", R.version$platform),
    paste("pkgload:", as.character(utils::packageVersion("pkgload")), "| parallel:", as.character(utils::packageVersion("parallel"))),
    paste("qtpR DESCRIPTION Version:", header$pkg_version),
    paste("git commit of --repo:", git$commit,
          if (isTRUE(git$dirty)) "(uncommitted changes under R/)" else if (is.na(git$dirty)) "" else "(R/ clean)"),
    paste("repo:", repo),
    paste("md5 of the package's R/*.R (md5 of their md5 sums in file-name order):", header$r_md5),
    paste("run.R md5:", header$script_md5),
    paste("freeze:", frozen),
    paste("cells.csv md5:", md5_file(file.path(out, "cells.csv")),
          "(no timing in it: the same code, seed and blocks give the same file)"),
    paste("built-in checks:", paste(names(checks), ifelse(checks, "ok", "FAILED"), collapse = "; ")),
    paste("warnings raised outside qtp():", sum(last$warn_other[last$u == 0]),
          "(counted per scenario x factor combination; categories in warnings.csv)"),
    paste("issue and warning categories outside the expected list:",
          if (all(expected)) "none" else paste(names(wc)[!expected], collapse = " | ")))
  writeLines(manifest, file.path(out, "manifest.txt"))
  writeLines(c(paste("mode:", mode),
               paste0("Session of the driver. The processes that run units of work also load qtpR ", header$pkg_version,
                      " from --repo with pkgload ", as.character(utils::packageVersion("pkgload")), "."),
               utils::capture.output(utils::sessionInfo())), file.path(out, "sessionInfo.txt"))
  cat(manifest[c(4, 10, length(manifest) - 3L, length(manifest) - 2L, length(manifest) - 1L, length(manifest))], sep = "\n")
  cat("wrote cells.csv, timing.csv, warnings.csv, manifest.txt, sessionInfo.txt in", out, "\n")
  list(blocks = B, checks = checks)
}

# ------------------------------------------------------------------ driver
main <- function() {
  args <- commandArgs(TRUE)
  opt <- function(name, default = NA_character_) {
    hit <- grep(paste0("^--", name, "="), args, value = TRUE)
    if (length(hit)) sub(paste0("^--", name, "="), "", hit[1]) else default
  }
  known <- c("repo", "out", "mode", "cores", "cells", "blocks")
  given <- sub("=.*$", "", sub("^--", "", args))
  if (length(bad <- setdiff(given, known))) stop("unknown option(s): ", paste(bad, collapse = ", "))
  repo <- opt("repo"); out <- opt("out"); mode <- opt("mode")
  if (is.na(repo) || is.na(out) || is.na(mode) || !mode %in% names(BLOCK))
    stop("usage: Rscript run.R --repo=<package source> --out=<folder> --mode=pilot|full [--cores=N] [--blocks=K] [--cells=ids]")
  repo <- normalizePath(repo, winslash = "/", mustWork = TRUE)
  dir.create(out, showWarnings = FALSE, recursive = TRUE)
  out <- normalizePath(out, winslash = "/", mustWork = TRUE)
  cores <- as.integer(opt("cores", if (mode == "pilot") "2" else "10"))
  if (is.na(cores) || cores < 1L) stop("--cores must be a positive integer")
  blocks <- suppressWarnings(as.integer(opt("blocks", "1")))
  if (is.na(blocks) || blocks < 1L || blocks > MAX_BLOCKS[[mode]])
    stop("--blocks must be between 1 and ", MAX_BLOCKS[[mode]], ", the cap of protocol.md, section 7")
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
  script <- normalizePath(script, winslash = "/", mustWork = TRUE)
  t_start <- Sys.time()

  grid <- design_grid()
  all_cells <- mode_cells(mode, grid)
  want <- all_cells
  sel <- opt("cells")
  if (!is.na(sel)) {
    if (!grepl("^[0-9:,]+$", sel)) stop("--cells takes cell IDs such as 5,17 or 1:8")
    want <- unique(unlist(lapply(strsplit(sel, ",", fixed = TRUE)[[1]], function(x) eval(parse(text = x)))))
    if (!all(want %in% all_cells)) stop("--cells names cells outside --mode=", mode, ": ",
                                        paste(setdiff(want, all_cells), collapse = ", "))
  }

  # The package is loaded where units of work run: in this process when it runs them itself,
  # otherwise on every worker. A rerun with nothing left to do loads nothing.
  version <- unname(read.dcf(file.path(repo, "DESCRIPTION"))[1, "Version"])
  git <- git_state(repo)
  header <- list(design = DESIGN_VERSION, mode = mode, base_seed = BASE_SEED[[mode]], block_size = BLOCK[[mode]],
                 pkg_version = version, r_md5 = package_fingerprint(repo, out), script_md5 = md5_file(script))
  # A full run is made from the frozen design only (protocol.md, section 10).
  frozen <- freeze_status(read_freeze(file.path(dirname(script), "FREEZE.txt")), header)
  if (mode == "full" && frozen != "matches FREEZE.txt")
    stop("a full run needs the frozen design: ", frozen, ". FREEZE.txt is written by freeze.R when the ",
         "protocol is frozen; if run.R or the package code changed after that, the freeze has to be renewed ",
         "and recorded before the run (protocol.md, section 10).")

  # one output folder holds one mode, one seed, one design, one block size, one package code
  # and one script (the commit may move while R/ stays the same; it is recorded per invocation)
  state_file <- file.path(out, "run-state.rds")
  if (file.exists(state_file)) {
    st <- readRDS(state_file)
    if (!identical(st$header, header))
      stop("--out already holds a run with a different mode, seed, design, block size, package version, package code ",
           "or run.R; use a new folder.\n  existing: ", paste(names(st$header), unlist(st$header), sep = "=", collapse = " "),
           "\n  this run: ", paste(names(header), unlist(header), sep = "=", collapse = " "))
  } else st <- list(header = header, invocations = list())

  cell_file <- function(id, block) file.path(out, "cells", sprintf("cell_%04d_b%d.rds", id, block))
  todo <- expand.grid(cell = want, block = seq_len(blocks))
  todo <- todo[!file.exists(cell_file(todo$cell, todo$block)), ]
  cat(sprintf("SCO-016 | mode %s | %d cells in this mode, %d requested, --blocks=%d | %d cell blocks requested, %d already done, %d to run | %d programs per cell and block | %d core(s)\n",
              mode, length(all_cells), length(want), blocks, length(want) * blocks, length(want) * blocks - nrow(todo),
              nrow(todo), BLOCK[[mode]], cores))
  cat("package: qtpR", version, "| commit", git$commit, if (isTRUE(git$dirty)) "(R/ has uncommitted changes)" else "",
      "| freeze:", frozen, "\n")
  # The invocation is recorded before any unit runs, so that an invocation that is killed
  # leaves a trace; it is completed at the end.
  inv <- length(st$invocations) + 1L
  st$invocations[[inv]] <- list(start = t_start, end = t_start, status = "started", cores = cores, blocks = blocks,
                                to_run = nrow(todo), cells_finished = 0L, cells_failed = 0L, wall = NA_real_,
                                commit = git$commit, dirty = git$dirty)
  save_atomic(st, state_file)
  status <- list()
  if (nrow(todo)) {
    g <- cbind(grid[match(todo$cell, grid$cell), ], block = todo$block)
    seeds <- stream_seeds(BASE_SEED[[mode]], max(g$sc_cell))
    tasks <- lapply(split(seq_len(nrow(g)), list(g$sc_cell, g$block), drop = TRUE), function(i) {
      list(mode = mode, block = g$block[i[1]], reps = BLOCK[[mode]],
           cells = lapply(i, function(k) as.list(g[k, names(grid)])), files = as.list(cell_file(g$cell[i], g$block[i])),
           seed = seeds[[g$sc_cell[i[1]]]], progress = file.path(out, "progress.log"), header = header)
    })
    # longest units first helps the load balancing: late frequency 3, low overlap and scope
    # expansion give the most rows
    size <- vapply(tasks, function(t) { c1 <- t$cells[[1]]
      length(t$cells) * ((if (c1$late_freq == 3L) 11 else 5) * (10 - round(10 * c1$overlap)) + 10) *
        (if (c1$scenario %in% c("M_scope", "P2", "D3")) 1.5 else 1) }, 1)
    tasks <- unname(tasks[order(-size)])
    if (cores == 1L || length(tasks) == 1L) {
      pkgload::load_all(repo, quiet = TRUE)
      status <- lapply(tasks, run_unit_safe)
    } else {
      cl <- parallel::makeCluster(min(cores, length(tasks)))
      status <- tryCatch({
        parallel::clusterCall(cl, function(repo, script) {
          pkgload::load_all(repo, quiet = TRUE)
          assign("SCO016_SOURCE_ONLY", TRUE, envir = globalenv())
          sys.source(script, envir = globalenv())
          NULL
        }, repo, script)
        parallel::parLapplyLB(cl, tasks, run_unit_safe, chunk.size = 1L)
      }, finally = parallel::stopCluster(cl))
    }
  }
  failed <- Filter(function(s) !s$ok, status)
  if (length(failed)) {
    cat("\nFAILED (rerun the same command to retry):\n")
    for (s in failed) cat(sprintf("  block %d, cells %s: %s\n", s$block, paste(s$cells, collapse = ","), s$error))
  }
  t_end <- Sys.time()
  wall <- as.numeric(difftime(t_end, t_start, units = "secs"))
  if (length(status)) {
    ok <- Filter(function(s) s$ok, status)
    cat(sprintf("this invocation: %.1f s wall; %.1f s of worker time, of which %.1f s in the full-package check\n",
                wall, sum(vapply(ok, `[[`, 1, "seconds")), sum(vapply(ok, `[[`, 1, "check_seconds"))))
  }
  n_ok <- sum(vapply(Filter(function(s) s$ok, status), function(s) length(s$cells), 1L))
  st$invocations[[inv]][c("end", "status", "cells_finished", "cells_failed", "wall")] <-
    list(t_end, "finished", n_ok, nrow(todo) - n_ok, wall)
  save_atomic(st, state_file)
  done1 <- sum(file.exists(cell_file(all_cells, 1L)))
  cat(sprintf("%d of %d cells of mode %s have their block 1.\n", done1, length(all_cells), mode))
  agg <- write_aggregate(out, mode, header, all_cells, cell_file, st, repo, git, frozen)
  if (is.null(agg)) {
    cat("cells.csv, timing.csv, warnings.csv, manifest.txt and sessionInfo.txt are written when all cells have block 1.\n")
    quit(save = "no", status = if (length(failed)) 1L else 0L)
  }
  if (agg$blocks < blocks && identical(sort(want), sort(all_cells)))
    cat(sprintf("NOTE: --blocks=%d was requested, but only %d block(s) are complete for all cells.\n", blocks, agg$blocks))
  quit(save = "no", status = if (length(failed) || !all(agg$checks)) 1L else 0L)
}

if (!exists("SCO016_SOURCE_ONLY")) main()
