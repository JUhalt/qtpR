# EXPLORATORY, POST HOC AND DESCRIPTIVE. Not part of the preregistered analysis.
#
# What the simulated programs of each true trajectory type (progressive, maturing, stagnant,
# degenerative) look like over the six periods of the validation simulation (Study 2b, and the
# held-out scenarios of 2bh), scenario by scenario and type by type, on the legacy score, the
# accuracy scores and the true bias. This was asked for after the confirmatory results were
# seen. It tests nothing, sets no threshold and changes no table of report.R; it only
# summarizes columns that every cell file already holds. Nothing in the frozen code or in the
# frozen run folder is changed.
#
# Per program (columns of x$eval, the evaluation programs; the calibration programs in x$cal
# are not used), per period t = 1..6 unless stated:
#   cum_tq             legacy score: cumulative meta-level variance-scaled signed TQ, all
#                      relations, holdout "none" (cumsum of meta_none_tq1..6; an empty period
#                      adds 0, as in rule_legacy)
#   study_crps         CRPS of the core commitments, study level (first-seen samples, holdout "later")
#   study_skill        CRPS skill of the core commitments against the running meta-analysis, study level
#   meta_crps          CRPS of the commitments, meta level (checkpoints), all relations, holdout "none"
#   meta_skill         CRPS skill, meta level, all relations, holdout "none"
#   study_bias2        noise-corrected squared bias of the core commitments, study level (accuracy-core input)
#   latent_bias        true RMS bias of the core commitments (latent_B)
#   latent_magnitude   mean mu^2 / 2 over scored samples (latent_mag)
#   latent_bias_novel  true RMS bias of the novel (scope-expansion) relations (latent_Bnew):
#                      ONE value per program, the root of the mean over novel relations of each
#                      relation's mean squared bias over its scored samples, periods pooled; so
#                      period is NA. Only scenarios with scope expansion have it (M_scope, P2, D3
#                      in 2b; none in 2bh).
# Periods with a value: cum_tq and meta_crps have period 1 for every scenario, and meta_skill
# starts in period 2 for every scenario. study_crps, study_skill, study_bias2, latent_bias and
# latent_magnitude have period 1 only for the theory-commitment scenarios (P1 and S2 in 2b;
# P4, S3 and D4 in 2bh), whose first commitments are dated before the first data; for every
# other scenario they start in period 2 (period 1 holds the founding data that the benchmarks
# come from; in M2 the last core relations are founded in period 3). In every scenario-period
# row that exists, all 96 design cells have a value.
#
# Two levels of summary, written to one CSV (column level):
#   level "scenario": per set x scenario x measure x period;
#   level "class":    per set x class (true type) x measure x period, pooling the scenarios of
#                     the class; scenario is NA.
# In both, as every 2b table does: each design cell's program mean, then the mean over cells
# with equal weight. mcse = sqrt(sum_c var_c / n_c) / cells (report-lib.R::agg_cells); lo and
# hi = 2.5% and 97.5% quantiles of the cell means, i.e. the spread over design cells, not a
# confidence interval.
#
# Usage (R_LIBS=C:/qtpR-sim/lib, as for the other scripts that read the frozen run):
#   Rscript --vanilla trajectory-by-class.R --run C:/qtpR-sim/out/full --dest DIR \
#     [--study studies/sim2-validation]
# --study defaults to the folder above this script (for a copy kept in
# studies/sim2-validation/exploratory/). Writes DIR/trajectory-by-class.csv.

args <- commandArgs(TRUE)
opt <- function(name, default = NA) { i <- match(paste0("--", name), args); if (is.na(i)) default else args[i + 1L] }
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
here <- normalizePath(opt("study", file.path(dirname(script), "..")), winslash = "/", mustWork = TRUE)
for (f in c("design.R", "generators.R")) sys.source(file.path(here, "R", f), envir = globalenv())
run <- normalizePath(opt("run", "C:/qtpR-sim/out/full"), winslash = "/", mustWork = TRUE)
dest <- opt("dest")
if (is.na(dest)) stop("give --dest (a folder outside the run folder)")
if (startsWith(normalizePath(dest, winslash = "/", mustWork = FALSE), run)) stop("--dest must be outside the run folder")
dir.create(dest, showWarnings = FALSE, recursive = TRUE)

man <- readRDS(file.path(run, "run-manifest.rds"))
if (!identical(man$key$config$name, "full")) stop("not a full run")

CLASS_ORDER <- c("progressive", "maturing", "stagnant", "degenerative")
SCEN_ORDER <- c(MAIN_SCENARIOS, HELDOUT_SCENARIOS)
cum <- upper.tri(diag(6L), diag = TRUE) * 1  # X %*% cum = row-wise cumulative sums
MEASURES <- list(
  cum_tq = function(X) { m <- X[, paste0("meta_none_tq", 1:6)]; m[is.na(m)] <- 0; m %*% cum },
  study_crps = function(X) X[, paste0("study_crps", 1:6)],
  study_skill = function(X) X[, paste0("study_skill", 1:6)],
  meta_crps = function(X) X[, paste0("meta_none_crps", 1:6)],
  meta_skill = function(X) X[, paste0("meta_none_skill", 1:6)],
  study_bias2 = function(X) X[, paste0("study_b2", 1:6)],
  latent_bias = function(X) X[, paste0("latent_B", 1:6)],
  latent_magnitude = function(X) X[, paste0("latent_mag", 1:6)],
  latent_bias_novel = function(X) X[, "latent_Bnew", drop = FALSE])  # one column: period NA

# One cell file -> per measure and period: the cell's program mean, variance and count.
cell_summary <- function(f) {
  x <- readRDS(f)
  if (!identical(x$provenance$git_sha, man$key$git_sha) || !identical(x$provenance$ns_fingerprint, man$key$ns_fingerprint))
    stop(f, " is not from the run's build")
  X <- x$eval
  do.call(rbind, lapply(names(MEASURES), function(m) {
    M <- as.matrix(MEASURES[[m]](X))
    n <- colSums(!is.na(M))
    data.frame(cell = x$cell$cell, scenario = x$cell$scenario, measure = m,
               period = if (ncol(M) == 6L) 1:6 else NA_integer_,
               mean = ifelse(n > 0, colMeans(M, na.rm = TRUE), NA_real_),
               var = ifelse(n > 1, apply(M, 2, stats::var, na.rm = TRUE), NA_real_), n = n,
               stringsAsFactors = FALSE)
  }))
}

# agg_cells over the cell rows of one group, plus the 2.5/97.5% quantiles of the cell means.
agg <- function(g) {
  v <- ifelse(is.na(g$var), 0, g$var)
  q <- stats::quantile(g$mean, c(.025, .975), names = FALSE)
  data.frame(mean = mean(g$mean), mcse = sqrt(sum(v / pmax(1, g$n))) / nrow(g), lo = q[1], hi = q[2],
             cells = nrow(g), programs = sum(g$n))
}

summarize_level <- function(d, label, by) {
  pr <- ifelse(is.na(d$period), "all", d$period)
  key <- interaction(d[[by]], d$measure, pr, drop = TRUE, lex.order = TRUE)
  do.call(rbind, lapply(split(d, key), function(g) {
    data.frame(level = by, set = label, class = g$class[1],
               scenario = if (by == "scenario") g$scenario[1] else NA_character_,
               measure = g$measure[1], period = g$period[1], agg(g), stringsAsFactors = FALSE)
  }))
}

summarize_set <- function(study, label) {
  files <- file.path(run, study, sprintf("cell_%04d.rds", man$cells[[study]]))
  if (!all(file.exists(files))) stop(study, " cell files missing")
  d <- do.call(rbind, lapply(files, cell_summary))
  d$class <- unname(scenario_class[d$scenario])
  d <- d[!is.na(d$mean), ]
  out <- rbind(summarize_level(d, label, "class"), summarize_level(d, label, "scenario"))
  cat(sprintf("%s: %d cells, %d rows\n", study, length(files), nrow(out)))
  out
}

res <- rbind(summarize_set("2b", "main (2b)"), summarize_set("2bh", "held-out (2bh)"))
res <- res[order(res$set != "main (2b)", res$level != "class", match(res$measure, names(MEASURES)),
                 match(res$class, CLASS_ORDER), match(res$scenario, SCEN_ORDER), res$period), ]
rownames(res) <- NULL

out <- file.path(dest, "trajectory-by-class.csv")
writeLines(c(
  "# EXPLORATORY, POST HOC, DESCRIPTIVE: not part of the preregistered analysis of the validation simulation.",
  "# Made by trajectory-by-class.R after the confirmatory results were seen.",
  sprintf("# Run %s (git_sha %s, created %s); evaluation programs only, calibration programs not used.",
          run, man$key$git_sha, man$created),
  "# level = scenario (one row per set x scenario x measure x period) or class (scenarios of a true type pooled;",
  "# scenario NA). class = true type (generators.R::scenario_class). mean = mean over design cells of the cell's",
  "# program mean (equal cell weights); mcse = Monte Carlo SE of that mean (report-lib.R::agg_cells);",
  "# lo/hi = 2.5%/97.5% of the cell means (spread over design cells, not a confidence interval).",
  "# cells, programs = counts with a value.",
  "# Measures: cum_tq (legacy cumulative meta-level variance-scaled signed TQ, all relations, holdout none),",
  "# study_crps and study_skill (CRPS and CRPS skill against the running meta-analysis, core commitments, study",
  "# level), meta_crps, meta_skill (meta level, all relations, holdout none), study_bias2, latent_bias (true RMS",
  "# bias of the core commitments), latent_magnitude (mean mu^2/2), latent_bias_novel (true RMS bias of the novel",
  "# relations, latent_Bnew: one value per program with periods pooled, so period is NA; M_scope, P2, D3 only).",
  "# Periods: cum_tq and meta_crps start at period 1 for every scenario, meta_skill at period 2. study_*, latent_bias",
  "# and latent_magnitude start at period 1 only for P1, S2 (2b) and P4, S3, D4 (2bh), and at period 2 otherwise."),
  out)
suppressWarnings(utils::write.table(res, out, sep = ",", row.names = FALSE, append = TRUE, qmethod = "double",
                                    na = "NA"))
cat("written:", out, "\n")
