# Cell grids and random-number streams of the validation simulation (PROTOCOL-AMENDMENT.md).
#
# Confirmatory seed bases. They are used only by config/full.R (seed offset 0); run.R refuses
# offset 0 for any other configuration. Development runs before the amendment used the bases
# 271000-274000, 281000 and 301000-304000 (timing). check, smoke and the pre-dispatch check use
# the offsets in config/*.R and PREFLIGHT_OFFSET, so they never touch these streams.
SEED <- c("2a" = 371000L, "2b_cal" = 372000L, "2b_eval" = 373000L, "2c" = 374000L,
          "2bh" = 375000L)
PREFLIGHT_OFFSET <- 90000L  # pre-dispatch engine check and tests/check-extension.R
# rv2b and rv2c are the optional reviews arm: the first programs of each 2b cell and the first
# replicates of each 2c cell, regenerated from the same streams and rescored with
# qtp_reviews()/qtp_progress() (only when the installed qtpR has them).
STUDIES <- c("2a", "2b", "2bh", "2c", "rv2b", "rv2c")

MAIN_SCENARIOS <- c("M", "M_scope", "P1", "P2", "P3", "S1", "S2", "D1", "D2", "D3")
# Held-out scenarios (one per class). They shaped no rule or threshold and are generated
# only by the confirmatory run (config/full.R); see PROTOCOL-AMENDMENT.md, section 6.
HELDOUT_SCENARIOS <- c("P4", "S3", "D4", "M2")

# Study 2a: artefacts under constant accuracy (claims A and B), with two drift direction checks.
grid_2a <- function() {
  g <- expand.grid(scenario = c("constant", "toward", "away"),
                   founder = c("precise", "imprecise", "inflated"),
                   scope = c("core", "expand"), precision = c("constant", "declining"),
                   overlap = c(0, .5), late_freq = c(1L, 3L), stringsAsFactors = FALSE)
  g$study <- "2a"; g$magnitude <- "large"; g$tau <- .10
  g$cell <- seq_len(nrow(g))
  g
}

factor_cells_2b <- function() {
  expand.grid(founder = c("precise", "imprecise"), magnitude = c("small", "large"),
              precision = c("high", "low"), tau = c(.05, .15), late_freq = c(1L, 3L),
              overlap = c(0, .5, .8), stringsAsFactors = FALSE)
}

scenario_grid <- function(scenarios, study) {
  f <- factor_cells_2b()
  g <- cbind(scenario = rep(scenarios, each = nrow(f)),
             f[rep(seq_len(nrow(f)), length(scenarios)), ], stringsAsFactors = FALSE)
  g$fcell <- rep(seq_len(nrow(f)), length(scenarios))  # factor combination, shared across scenarios
  g$scope <- ifelse(g$scenario %in% c("M_scope", "P2", "D3"), "expand", "core")
  g$study <- study
  g$cell <- seq_len(nrow(g))
  rownames(g) <- NULL
  g
}

# Study 2b: taxonomy validation, 10 scenarios x 96 factor cells = 960 cells.
grid_2b <- function() scenario_grid(MAIN_SCENARIOS, "2b")
# Held-out scenarios: 4 x 96 = 384 cells (confirmatory run only).
grid_2bh <- function() scenario_grid(HELDOUT_SCENARIOS, "2bh")

# Study 2c: revision inference, 54 cells.
grid_2c <- function() {
  g <- expand.grid(revision = c("lateral", "improving"), overlap = c(0, .5, .8),
                   relations = c(4L, 8L, 16L), mas = c(3L, 6L, 12L), stringsAsFactors = FALSE)
  g$study <- "2c"; g$cell <- seq_len(nrow(g))
  g
}

study_grid <- function(study) switch(study, "2a" = grid_2a(), "2b" = , "rv2b" = grid_2b(),
                                     "2bh" = grid_2bh(), "2c" = , "rv2c" = grid_2c(),
                                     stop("unknown study ", study))

# One L'Ecuyer-CMRG stream per (stream set, cell): nextRNGStream() applied `cell` times to
# set.seed(SEED[set] + offset). Results do not depend on the worker or on the order of
# execution, so any cell can be rerun alone.
cell_seed <- function(set, cell, offset = 0L) {
  old <- RNGkind()
  on.exit(RNGkind(old[1], old[2], old[3]))
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(SEED[[set]] + offset)
  s <- .Random.seed
  for (i in seq_len(cell)) s <- parallel::nextRNGStream(s)
  s
}

# Seeds of one cell: 2b has independent evaluation and calibration streams.
task_seeds <- function(study, cell, offset) {
  switch(study,
         "2a" = list(eval = cell_seed("2a", cell, offset)),
         "2b" = list(eval = cell_seed("2b_eval", cell, offset), cal = cell_seed("2b_cal", cell, offset)),
         "2bh" = list(eval = cell_seed("2bh", cell, offset)),
         "2c" = , "rv2c" = list(eval = cell_seed("2c", cell, offset)),
         "rv2b" = list(eval = cell_seed("2b_eval", cell, offset)))
}
