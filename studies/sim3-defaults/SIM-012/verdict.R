# SIM-012 verdict. Applies the decision rule of protocol.md, section 7, to the
# cells.csv of a FULL run (and to stage2.csv beside it, when the rule asks for
# stage 2). It makes no choice: every number below is quoted from the protocol.
#
#   Rscript verdict.R <path to cells.csv, or the output folder that holds it>
#   (the path may also be given as --out=<output folder>)
#
# Exit status:
#   0  a verdict was reached: RULE FIRES, RULE DOES NOT FIRE or INDETERMINATE
#   1  the input is not usable (pilot output, missing or foreign cells, other
#      code than the protocol names, too many failed programs, ...)
#   2  CONTROL FAILED (no branch of the rule is applied)
#   3  STAGE 2 REQUIRED (no verdict yet; the command is printed)
# Base R only. It reads cells.csv and stage2.csv and writes nothing.

# ---- Quoted from protocol.md -------------------------------------------------
threshold <- .075            # section 7: "if rejection exceeds .075"
band <- c(.025, .075)        # section 7, step 1: Bradley's liberal band for the control
attainable <- 50 / 1001      # section 5: attainable size with 1,000 draws
near_se <- 3                 # section 7, step 2: not settled within 3 Monte Carlo SEs
control_se <- 3              # sections 6 and 7: differs beyond 3 combined MC SEs
rate_eps <- 1e-9             # section 7, step 2: floating-point allowance of every comparison
programs_required <- 10000L  # section 4: programs per cell
stage2_programs <- 40000L    # section 7, step 2: further programs of a stage 2 cell
base_seed <- 512000000L      # section 10
stage2_base_seed <- 612000000L
draws <- 1000L               # section 5
alpha <- .05                 # section 5
true_tau <- .10              # section 3.2
max_failed_share <- .01      # section 7, step 0
material_fall <- .01         # section 7, step 4: a tenth of tau
primary <- c("stab_pairs", "stab_reviews", "stab_relation")   # section 6
primary_label <- c(stab_pairs = "review pairs", stab_reviews = "reviews vs reference",
                   stab_relation = "relation level")
single <- c(stab12 = "pair R2008-R2015", stab23 = "pair R2015-R2022", rev1 = "review R2008",
            rev2 = "review R2015", rev3 = "review R2022")
components <- c(names(single), "rel")
secondary <- c("stablog_pairs", "stablog_reviews", "stablog_relation", "change_pairs")
excess <- c("rel_excess", "excess12", "excess23")
# section 4: the cells (true mean effect, publication weight, yearly growth of n, anchor year)
design <- data.frame(cell = 1:14,
                     mu = c(.30, .30, .30, .30, .30, .30, .10, .10, .10, .10, .30, .30, .30, .20),
                     pub_weight = c(1, 1, .5, .5, .2, .2, .5, .5, .2, .2, 1, .5, .2, .05),
                     n_growth = c(0, .05, 0, .05, 0, .05, 0, .05, 0, .05, .05, .05, .05, 0),
                     anchor = c(rep(2015, 10), rep(2000, 3), 2015))
control_cell <- 1L
branch_cells <- list(B = c(4L, 6L, 12L, 13L),   # selection and growing n
                     C = c(3L, 5L),             # selection, constant n
                     D = c(2L, 11L))            # growing n, no selection
register_cells <- c(3L, 4L, 5L, 6L, 12L, 13L)   # the cells that decide the register's rule
extension_cells <- 7:10                         # mu = .10: reported beside the verdict
reported_cells <- 14L                           # reported only
stage2_test_cells <- c(2:6, 11:13)              # cells that stage 2 can settle
growing_selected <- c(4L, 6L, 12L, 13L, 8L, 10L)
matching_c <- c(`4` = 3L, `6` = 5L, `12` = 3L, `13` = 5L, `8` = 7L, `10` = 9L)    # same mu and weight, constant n
matching_d <- c(`4` = 2L, `6` = 2L, `12` = 11L, `13` = 11L, `8` = 2L, `10` = 2L)  # same anchor, no selection
# header and section 10: the code that the full run must have used
expected_code <- list(version = "0.0.1.9006", fingerprint = "e1aaef2710d7cae1fd12c9c11de36fae",
                      run_md5 = "ba5e981c039ee762a279d3fde419fd61")
# -------------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L)
  stop("Usage: Rscript verdict.R <path to cells.csv, or the output folder that holds it>",
       call. = FALSE)
path <- sub("^--(out|in|cells)=", "", args[1L])
if (dir.exists(path)) path <- file.path(path, "cells.csv")
if (!file.exists(path))
  stop("File not found: ", path, ". run.R writes cells.csv when all cells are finished.",
       call. = FALSE)
stage2_path <- file.path(dirname(path), "stage2.csv")

text_columns <- c("mode", "label", "role", "tier", "package_version", "package_fingerprint",
                  "run_md5", "stage1_md5")
read_table <- function(file) {
  header <- names(utils::read.csv(file, nrows = 1L, stringsAsFactors = FALSE))
  as_text <- intersect(text_columns, header)
  utils::read.csv(file, stringsAsFactors = FALSE,
                  colClasses = stats::setNames(rep("character", length(as_text)), as_text))
}
hashes <- function(file) {
  sha <- if (exists("sha256sum", envir = asNamespace("tools"), inherits = FALSE))
    unname(get("sha256sum", envir = asNamespace("tools"))(file)) else "not available in this R"
  paste0("md5 ", unname(tools::md5sum(file)), "; sha256 ", sha)
}
same <- function(a, b) isTRUE(all.equal(as.numeric(a), as.numeric(b), tolerance = 1e-12))

# Step 0 for one table: a full run of this design and code, with few failures.
usable <- function(x, file, stage, cells, programs, seed) {
  what <- basename(file)
  if (!"mode" %in% names(x)) stop(what, " has no mode column: not an output of run.R", call. = FALSE)
  if (!all(x$mode == "full"))
    stop("This ", what, " is from a ", paste(unique(x$mode), collapse = "/"), " run. The decision ",
         "rule applies to a full run only (protocol.md, section 7, step 0). No verdict.",
         call. = FALSE)
  needed <- c("stage", "cell", "label", "role", "tier", "mu", "tau", "pub_weight", "n_growth",
              "anchor", "programs", "failed", "warned_programs", "warning_kinds", "draws", "alpha",
              "base_seed", "package_version", "package_fingerprint", "run_md5",
              "true_se_low_2000", "true_se_high_2000", "true_se_low_2030", "true_se_high_2030",
              "true_pub_mean_2000", "true_pub_mean_2030", "true_pub_pooled_2000",
              "true_pub_pooled_2030",
              c(rbind(c(primary, components, secondary, excess),
                      paste0(c(primary, components, secondary, excess), "_mcse"),
                      paste0(c(primary, components, secondary, excess), "_n"))))
  absent <- setdiff(needed, names(x))
  if (length(absent)) stop(what, " lacks column(s): ", paste(absent, collapse = ", "), call. = FALSE)
  if (!all(x$stage == stage))
    stop(what, " must hold stage ", stage, " only. No verdict.", call. = FALSE)
  if (anyNA(x$cell) || !identical(sort(as.integer(x$cell)), sort(as.integer(cells))))
    stop(what, " must hold cell(s) ", paste(cells, collapse = ", "), " once each; it holds ",
         paste(x$cell, collapse = ", "), ". No verdict.", call. = FALSE)
  x <- x[order(x$cell), ]
  d <- design[match(x$cell, design$cell), ]
  if (!same(x$mu, d$mu) || !same(x$pub_weight, d$pub_weight) || !same(x$n_growth, d$n_growth) ||
      !same(x$anchor, d$anchor) || !same(x$tau, rep(true_tau, nrow(x))))
    stop("The cells of ", what, " are not those of protocol.md, section 4 (true effect, tau, ",
         "publication weight, growth or anchor differ). No verdict.", call. = FALSE)
  if (anyNA(x$programs) || any(x$programs != programs))
    stop("Every cell of ", what, " must have ", programs, " programs (protocol.md, sections 4 ",
         "and 7); found ", paste(unique(x$programs), collapse = ", "), ". No verdict.", call. = FALSE)
  if (anyNA(x[c("draws", "alpha", "base_seed")]) || any(x$draws != draws) ||
      !same(x$alpha, rep(alpha, nrow(x))) || any(x$base_seed != seed))
    stop(what, " was not made with ", draws, " null draws, alpha ", alpha, " and base seed ", seed,
         " (protocol.md, sections 5 and 10). No verdict.", call. = FALSE)
  if (!all(x$package_version %in% expected_code$version) ||
      !all(x$package_fingerprint %in% expected_code$fingerprint))
    stop(what, " was made with other package code (version ",
         paste(unique(x$package_version), collapse = "/"), ", fingerprint ",
         paste(unique(x$package_fingerprint), collapse = "/"), ") than protocol.md names (",
         expected_code$version, ", ", expected_code$fingerprint, "). No verdict.", call. = FALSE)
  if (!all(x$run_md5 %in% expected_code$run_md5))
    stop(what, " was made with another run.R (md5 ", paste(unique(x$run_md5), collapse = "/"),
         ") than protocol.md, section 10, names (", expected_code$run_md5, "). No verdict.",
         call. = FALSE)
  if (anyNA(x$failed))
    stop("No verdict: the number of failed programs is missing in ", what, ".", call. = FALSE)
  too_many <- x$failed > max_failed_share * x$programs
  thin <- vapply(c(primary, components), function(m)
    is.na(x[[paste0(m, "_n")]]) | x[[paste0(m, "_n")]] < (1 - max_failed_share) * x$programs,
    logical(nrow(x)))
  if (is.null(dim(thin))) thin <- matrix(thin, nrow(x))
  if (any(too_many) || any(thin))
    stop("No verdict (protocol.md, section 7, step 0): more than 1% of the programs failed, or a ",
         "primary rate or one of its tests rests on fewer than 99% of the programs, in cell(s) ",
         paste(x$cell[too_many | rowSums(thin) > 0], collapse = ", "), " of ", what,
         ". Resolve the failures first (see the errors stored in the cell files).", call. = FALSE)
  if (anyNA(x[c(primary, paste0(primary, "_mcse"))]))
    stop("No verdict: a primary rate or its Monte Carlo SE is missing in ", what, ".", call. = FALSE)
  x
}

x <- usable(read_table(path), path, 1L, design$cell, programs_required, base_seed)

# ---- The rule's building blocks ---------------------------------------------------
# A rate is above .075, below it, or near it (within 3 Monte Carlo SEs).
class_of <- function(r, e) {
  if (r - threshold > near_se * e + rate_eps) "above" else
    if (threshold - r > near_se * e + rate_eps) "below" else "near"
}
in_band <- function(r) r >= band[1L] - rate_eps && r <= band[2L] + rate_eps
near_band <- function(r, e) any(abs(r - band) <= near_se * e + rate_eps)
cell_classes <- function(t, cell) vapply(primary, function(m)
  class_of(t[[m]][t$cell == cell], t[[paste0(m, "_mcse")]][t$cell == cell]), "")
# The cells of stage 2, as run.R finds them from cells.csv.
stage2_cells <- function(t) {
  flagged <- vapply(t$cell, function(cell) {
    if (cell == control_cell)
      return(any(vapply(primary, function(m) near_band(t[[m]][t$cell == cell],
                                                       t[[paste0(m, "_mcse")]][t$cell == cell]), NA)))
    if (!cell %in% stage2_test_cells) return(FALSE)
    cl <- cell_classes(t, cell)
    !any(cl == "above") && any(cl == "near")
  }, logical(1))
  sort(as.integer(t$cell[flagged]))
}

fmt <- function(v, digits = 5) sub("^(-?)0[.]", "\\1.", formatC(v, format = "f", digits = digits))
signed <- function(v) paste0(ifelse(v < 0, "-", "+"), fmt(abs(v)))
listed <- function(cells) if (length(cells)) paste(sprintf("%d (%s)", cells, x$label[match(cells, x$cell)]),
                                                   collapse = ", ") else "none"

cat("SIM-012 verdict (protocol.md, section 7)\n")
cat("Input:  ", normalizePath(path, winslash = "/"), "\n        ", hashes(path), "\n", sep = "")

# ---- Stage 2 -------------------------------------------------------------------------
flagged <- stage2_cells(x)
pooled_metrics <- c(primary, components, secondary, excess)
final <- x
final$stages <- "stage 1"
if (!length(flagged)) {
  if (file.exists(stage2_path))
    stop("stage2.csv exists beside cells.csv, but the rule sends no cell to stage 2 (protocol.md, ",
         "section 7, step 2). The two files do not belong together. No verdict.", call. = FALSE)
  cat("Stage 2: not needed (no cell of the register's design and no control rate is within ",
      near_se, " MC SEs of its limit)\n", sep = "")
} else if (!file.exists(stage2_path)) {
  cat("Stage 2: REQUIRED for cell(s) ", listed(flagged), "\n\n", sep = "")
  cat("Primary rates of stage 1 (", programs_required, " programs; rate, MC SE):\n", sep = "")
  for (cell in x$cell)
    cat(sprintf("  cell %2d %-19s | %s%s\n", cell, x$label[x$cell == cell],
                paste(vapply(primary, function(m) sprintf("%s %s (%s)", primary_label[[m]],
                                                          fmt(x[[m]][x$cell == cell]),
                                                          fmt(x[[paste0(m, "_mcse")]][x$cell == cell])), ""),
                      collapse = " | "),
                if (cell %in% flagged) " | -> stage 2" else ""))
  cat("\nNO VERDICT YET: STAGE 2 REQUIRED (protocol.md, section 7, step 2).\n",
      "A rate within ", near_se, " Monte Carlo SEs of its limit does not settle the status of the ",
      "cell(s) above.\nRun, with the same run.R, package source and output folder:\n",
      "  Rscript run.R --repo=<repo> --out=", normalizePath(dirname(path), winslash = "/"),
      " --mode=full --stage=2 --cores=10\n",
      "It runs ", stage2_programs, " further programs of each of these cells. Then run verdict.R ",
      "again.\n", sep = "")
  quit(save = "no", status = 3L)
} else {
  s2 <- usable(read_table(stage2_path), stage2_path, 2L, flagged, stage2_programs, stage2_base_seed)
  if (!"stage1_md5" %in% names(s2) || !all(s2$stage1_md5 %in% unname(tools::md5sum(path))))
    stop("stage2.csv was not made from this cells.csv (its stage1_md5 differs from the md5 of ",
         "cells.csv). No verdict.", call. = FALSE)
  cat("Stage 2: ", normalizePath(stage2_path, winslash = "/"), "\n        ", hashes(stage2_path),
      "\n        cells ", listed(flagged), ": ", stage2_programs, " further programs each, pooled ",
      "with stage 1\n", sep = "")
  for (cell in flagged) {
    i <- which(final$cell == cell)
    j <- which(s2$cell == cell)
    for (m in pooled_metrics) {
      n1 <- x[[paste0(m, "_n")]][i]
      n2 <- s2[[paste0(m, "_n")]][j]
      final[[m]][i] <- (n1 * x[[m]][i] + n2 * s2[[m]][j]) / (n1 + n2)
      final[[paste0(m, "_mcse")]][i] <- sqrt(n1^2 * x[[paste0(m, "_mcse")]][i]^2 +
                                               n2^2 * s2[[paste0(m, "_mcse")]][j]^2) / (n1 + n2)
      final[[paste0(m, "_n")]][i] <- n1 + n2
    }
    for (column in c("programs", "failed", "warned_programs"))
      final[[column]][i] <- x[[column]][i] + s2[[column]][j]
    final$warning_kinds[i] <- max(x$warning_kinds[i], s2$warning_kinds[j])
    final$stages[i] <- "stages 1 and 2"
  }
}

rate <- function(cell, metric) final[[metric]][final$cell == cell]
mcse <- function(cell, metric) final[[paste0(metric, "_mcse")]][final$cell == cell]
label <- function(cell) final$label[final$cell == cell]
value <- function(cell, column) final[[column]][final$cell == cell]

# Failed programs cannot move a status (protocol.md, section 7, step 0): every
# primary rate is also computed with each program that lacks it counted as no
# rejection and as a rejection.
for (cell in final$cell) for (m in primary) {
  total <- value(cell, "programs")
  n <- value(cell, paste0(m, "_n"))
  if (n >= total) next
  bounds <- c(rate(cell, m) * n / total, (rate(cell, m) * n + total - n) / total)
  moved <- if (cell == control_cell) any(vapply(bounds, in_band, NA) != in_band(rate(cell, m))) else
    any(vapply(bounds, class_of, "", e = mcse(cell, m)) != class_of(rate(cell, m), mcse(cell, m)))
  if (moved)
    stop("No verdict until the failures are resolved (protocol.md, section 7, step 0): in cell ",
         cell, " the ", primary_label[[m]], " rate is ", fmt(rate(cell, m)), " on ", n, " of ",
         total, " programs; with the other programs counted as no rejection or as rejections it ",
         "lies between ", fmt(bounds[1L]), " and ", fmt(bounds[2L]), ", which changes its status.",
         call. = FALSE)
}

cat(sprintf(paste0("Full run: %d cells x %d programs%s; failed programs: %d in all; programs with a ",
                   "warning: %d (most kinds in one cell: %d)\n\n"),
            nrow(x), programs_required,
            if (length(flagged)) sprintf(" and %d further programs of %d cell(s)", stage2_programs,
                                         length(flagged)) else "",
            sum(final$failed), sum(final$warned_programs), max(final$warning_kinds)))

# ---- Step 1. The control reproduces the nominal rate ---------------------------------
cat(sprintf("Step 1. Control (cell 1: no selection, constant n; %s, %d programs). Band [%s, %s]; attainable size %s\n",
            value(control_cell, "stages"), value(control_cell, "programs"), fmt(band[1L]),
            fmt(band[2L]), fmt(attainable)))
control_ok <- TRUE
control_off <- character()
for (m in primary) {
  r <- rate(control_cell, m)
  e <- mcse(control_cell, m)
  control_ok <- control_ok && in_band(r)
  if (abs(r - attainable) > control_se * e + rate_eps) control_off <- c(control_off, primary_label[[m]])
  cat(sprintf("  %-22s %s (MC SE %s; %s MC SEs from the attainable size)  %s\n", primary_label[[m]],
              fmt(r), fmt(e), formatC((r - attainable) / e, format = "f", digits = 1, flag = "+"),
              if (in_band(r)) "inside the band" else "OUTSIDE the band"))
}
if (!control_ok) {
  cat("\nVERDICT: CONTROL FAILED.\n",
      "The simulation does not reproduce the nominal rate in the condition the earlier\n",
      "validation covered. No branch of the rule is applied. Next: examine the simulation\n",
      "code; rerun under a new seed once the cause is found and recorded.\n", sep = "")
  quit(save = "no", status = 2L)
}
if (length(control_off))
  cat("  FINDING: the control differs from the attainable size by more than ", control_se,
      " MC SEs (", paste(control_off, collapse = ", "), ").\n  The size of the test in the ",
      "default condition is then not the nominal one. This is reported as a\n  finding of its ",
      "own (protocol.md, section 8); it does not stop the verdict.\n", sep = "")

# ---- Step 2. The status of every cell --------------------------------------------------
cat(sprintf("\nStep 2. Test cells: rejection rates of p_stable_crps < .05, read against %s\n",
            fmt(threshold)))
cat("  (rate, MC SE; * above the threshold by more than 3 MC SEs; ~ within 3 MC SEs of it;\n",
    "   + differs from the control by more than 3 combined MC SEs)\n", sep = "")
test <- final[final$cell != control_cell, ]
status <- stats::setNames(character(nrow(test)), test$cell)
above <- stats::setNames(vector("list", nrow(test)), test$cell)
from_control <- function(cell, m) abs(rate(cell, m) - rate(control_cell, m)) >
  control_se * sqrt(mcse(cell, m)^2 + mcse(control_cell, m)^2) + rate_eps
low <- character()
for (i in seq_len(nrow(test))) {
  cell <- test$cell[i]
  classes <- cell_classes(final, cell)
  shown <- vapply(primary, function(m) {
    r <- rate(cell, m)
    if (r < band[1L] - rate_eps) low <<- c(low, sprintf("cell %d (%s), %s: %s (MC SE %s)", cell,
                                                        test$label[i], primary_label[[m]], fmt(r),
                                                        fmt(mcse(cell, m))))
    sprintf("%s (%s)%-3s", fmt(r), fmt(mcse(cell, m)),
            paste0(c(above = "*", near = "~", below = "")[[classes[[m]]]],
                   if (from_control(cell, m)) "+" else ""))
  }, "")
  above[[as.character(cell)]] <- primary[classes == "above"]
  status[[as.character(cell)]] <- if (any(classes == "above")) "EXCEEDS" else
    if (!any(classes == "near")) "does not exceed" else
      if (cell %in% stage2_test_cells) "INDETERMINATE" else "NOT SETTLED"
  cat(sprintf("  cell %2d %-19s mu %.2f w %.2f g %.2f%s | pairs %s | reviews %s | relation %s | %s%s\n",
              cell, test$label[i], test$mu[i], test$pub_weight[i], test$n_growth[i],
              if (test$n_growth[i] > 0) sprintf(" a%d", test$anchor[i]) else "      ",
              shown[1L], shown[2L], shown[3L], status[[as.character(cell)]],
              if (test$stages[i] != "stage 1") sprintf(" (%s, %d programs)", test$stages[i],
                                                       test$programs[i]) else ""))
}
cat("  INDETERMINATE: still within 3 MC SEs of the threshold after stage 2 (", programs_required +
      stage2_programs, " programs).\n  NOT SETTLED: within 3 MC SEs after stage 1; cells outside ",
    "the register's design have no stage 2.\n", sep = "")

# Single tests above the threshold in cells that do not exceed (reported).
hidden <- character()
for (cell in test$cell[status != "EXCEEDS"]) for (m in names(single))
  if (rate(cell, m) > threshold + rate_eps)
    hidden <- c(hidden, sprintf("cell %d (%s), %s: %s (MC SE %s)%s", cell, label(cell), single[[m]],
                                fmt(rate(cell, m)), fmt(mcse(cell, m)),
                                if (class_of(rate(cell, m), mcse(cell, m)) == "above")
                                  ", above by more than 3 MC SEs" else ""))
if (length(hidden))
  cat("\n  Single tests with an estimate above ", fmt(threshold), " in cells that do not exceed. ",
      "The rule reads the rates\n  pooled over the two pairs and over the three reviews ",
      "(protocol.md, section 7, step 2); the pooled\n  rate hides these:\n",
      paste0("  - ", hidden, collapse = "\n"), "\n", sep = "")

cat("\n  Secondary rates (reported only): log-score versions and the change test\n")
for (i in seq_len(nrow(final))) {
  cat(sprintf("  cell %2d %-19s | %s\n", final$cell[i], final$label[i],
              paste(vapply(secondary, function(m)
                sprintf("%s %s (%s)", m, fmt(rate(final$cell[i], m), 4L),
                        fmt(mcse(final$cell[i], m), 4L)), ""),
                collapse = " | ")))
}

# ---- Step 3. Branches --------------------------------------------------------------------
state <- function(cells) {
  s <- status[as.character(cells)]
  if (any(s == "EXCEEDS")) "HOLDS" else
    if (any(s %in% c("INDETERMINATE", "NOT SETTLED"))) "INDETERMINATE" else "does not hold"
}
with_status <- function(cells, which) cells[status[as.character(cells)] %in% which]
holds <- vapply(branch_cells, state, "")
cat("\nStep 3. Branches of the register's design\n")
cat(sprintf("  B  selection and growing n (cells 4, 6, 12, 13): %s; exceeding: %s; indeterminate: %s\n",
            holds[["B"]], listed(with_status(branch_cells$B, "EXCEEDS")),
            listed(with_status(branch_cells$B, "INDETERMINATE"))))
cat(sprintf("  C  selection, constant n (cells 3, 5):           %s; exceeding: %s; indeterminate: %s\n",
            holds[["C"]], listed(with_status(branch_cells$C, "EXCEEDS")),
            listed(with_status(branch_cells$C, "INDETERMINATE"))))
cat(sprintf("  D  growing n, no selection (cells 2, 11):        %s; exceeding: %s; indeterminate: %s\n",
            holds[["D"]], listed(with_status(branch_cells$D, "EXCEEDS")),
            listed(with_status(branch_cells$D, "INDETERMINATE"))))

# ---- Step 4. Verdict ---------------------------------------------------------------------
register_state <- state(register_cells)
verdict <- c(HOLDS = "RULE FIRES", INDETERMINATE = "INDETERMINATE",
             `does not hold` = "RULE DOES NOT FIRE")[[register_state]]
cat("\nStep 4. Verdict\n")
cat("VERDICT (the register's rule; cells 3, 4, 5, 6, 12, 13): ", verdict, ".\n", sep = "")
cat("Branch D (growing n without selection; cells 2, 11; its own action): ", holds[["D"]], ".\n",
    sep = "")
extension_state <- state(extension_cells)
cat("Extension (mu = .10; cells 7 to 10; reported beside the verdict): ",
    c(HOLDS = "EXCEEDS", INDETERMINATE = "NOT SETTLED",
      `does not hold` = "does not exceed")[[extension_state]],
    "; exceeding: ", listed(with_status(extension_cells, "EXCEEDS")), "; not settled: ",
    listed(with_status(extension_cells, "NOT SETTLED")), ".\n", sep = "")
cat("Reported only (cell 14, mu = .20, weight .05): ", status[[as.character(reported_cells)]],
    ".\n", sep = "")

# Detail of every exceeding cell (reported; it words the documentation, it does
# not decide): which tests are above, the comparison with the control, and,
# for a cell with selection and growing n, the premise of the register's
# sentence and the comparison with selection alone and growth alone.
exceeding <- test$cell[status == "EXCEEDS"]
sentence <- stats::setNames(character(length(exceeding)), exceeding)
reference_acts <- integer()
if (length(exceeding)) cat("\nDetail of the exceeding cells (reported; it does not decide)\n")
for (cell in exceeding) {
  key <- as.character(cell)
  cat(sprintf("  cell %d (%s): above %s in: %s\n", cell, label(cell), fmt(threshold),
              paste(primary_label[above[[key]]], collapse = ", ")))
  if ("stab_reviews" %in% above[[key]]) reference_acts <- c(reference_acts, cell)
  distinct <- any(vapply(above[[key]], function(m) from_control(cell, m), NA))
  cat("    against the control: ", paste(vapply(above[[key]], function(m)
    sprintf("%s %s (%s)%s", primary_label[[m]], signed(rate(cell, m) - rate(control_cell, m)),
            fmt(sqrt(mcse(cell, m)^2 + mcse(control_cell, m)^2)),
            if (from_control(cell, m)) "+" else ""), ""), collapse = "; "),
    if (distinct) "" else " -> NOT distinguished from the control", "\n", sep = "")
  text <- character()
  if (cell %in% growing_selected) {
    fall <- value(cell, "true_pub_pooled_2000") - value(cell, "true_pub_pooled_2030")
    gain <- rate(cell, "rel_excess")
    gain_se <- mcse(cell, "rel_excess")
    premise <- fall >= material_fall - rate_eps && gain > control_se * gain_se
    cat(sprintf(paste0("    premise of the register's sentence: the pooled published mean falls by %s ",
                       "by design (material from %s): %s;\n    excess gain at relation level %s ",
                       "(MC SE %s; pairs %s and %s): %s -> premise %s\n"),
                fmt(fall, 4L), fmt(material_fall, 2L), if (fall >= material_fall - rate_eps) "yes" else "no",
                signed(gain), fmt(gain_se), signed(rate(cell, "excess12")), signed(rate(cell, "excess23")),
                if (gain > control_se * gain_se) "positive by more than 3 MC SEs" else
                  "not positive by more than 3 MC SEs",
                if (premise) "MET" else "NOT MET"))
    others <- c(matching_c[[key]], matching_d[[key]])
    for (other in others) {
      shown <- vapply(primary, function(m) {
        d <- rate(cell, m) - rate(other, m)
        e <- sqrt(mcse(cell, m)^2 + mcse(other, m)^2)
        sprintf("%s %s (%s)%s", primary_label[[m]], signed(d), fmt(e),
                if (abs(d) > control_se * e + rate_eps) "+" else "")
      }, "")
      cat(sprintf("    minus cell %d (%s; %s): %s\n", other, label(other),
                  status[[as.character(other)]], paste(shown, collapse = "; ")))
    }
    alone <- c(if (status[[as.character(others[1L])]] == "EXCEEDS")
                 sprintf("selection alone (cell %d)", others[1L]),
               if (status[[as.character(others[2L])]] == "EXCEEDS")
                 sprintf("growing precision alone (cell %d)", others[2L]))
    text <- if (!premise)
      paste0("the stable-effect test over-rejects under selection with growing n; the cause is ",
             "not identified (the premise of the register's sentence is not met)") else
        paste0("the stable-effect test detects change in the published literature rather than ",
               "in the true effect",
               if (length(alone)) paste0(". Qualification: ", paste(alone, collapse = " and "),
                                         " also exceeds, so the rejections cannot be attributed ",
                                         "to the change in the published literature alone"))
  } else if (value(cell, "n_growth") > 0) {
    text <- paste0("the stable-effect test over-rejects under its own null model when precision ",
                   "trends (no selection)")
  } else {
    text <- paste0("the stable-effect test is not calibrated for a literature selected on ",
                   "significance, even when that literature does not change")
  }
  if (!distinct)
    text <- paste0(text, ". Qualification: no rate of this cell that is above the threshold ",
                   "differs from the control's by more than 3 combined MC SEs, so the excess ",
                   "cannot be attributed to selection or growth")
  ses <- if (value(cell, "n_growth") > 0)
    sprintf("SEs from U(%.3f, %.3f) in 2000 to U(%.3f, %.3f) in 2030", value(cell, "true_se_low_2000"),
            value(cell, "true_se_high_2000"), value(cell, "true_se_low_2030"),
            value(cell, "true_se_high_2030")) else
      sprintf("SEs U(%.3f, %.3f) in every year", value(cell, "true_se_low_2000"),
              value(cell, "true_se_high_2000"))
  sentence[[key]] <- sprintf("cell %d (%s; mu %.2f, publication weight %.2f, %s): %s.", cell,
                             label(cell), value(cell, "mu"), value(cell, "pub_weight"), ses, text)
}
wrap <- function(text, indent) paste(strwrap(text, width = 100, indent = indent, exdent = indent + 2L),
                                     collapse = "\n")
say_sentences <- function(cells) for (cell in cells) cat(wrap(paste0("- ", sentence[[as.character(cell)]]), 4L),
                                                          "\n", sep = "")
rates_of <- function(cells) for (cell in cells)
  cat(sprintf("    - cell %d (%s): %s\n", cell, label(cell),
              paste(vapply(primary, function(m) sprintf("%s %s (MC SE %s)", primary_label[[m]],
                                                        fmt(rate(cell, m)), fmt(mcse(cell, m))), ""),
                    collapse = "; ")))

cat("\nWhat the rule says to do next (register, SIM-012)\n")
if (verdict == "RULE FIRES") {
  hit <- with_status(register_cells, "EXCEEDS")
  cat("  The register's action applies. Document, with the rates above:\n")
  say_sentences(hit)
  cat("  Prioritise bias-adjusted references (issue #12).\n")
  acts <- intersect(reference_acts, hit)
  if (length(acts)) {
    cat(wrap(paste0("Note: a reference enters only the test of the reviews against the reference. ",
                    "That rate is above the threshold in cell(s) ", paste(acts, collapse = ", "),
                    ". No reference can change the test of the review pairs or the relation-level ",
                    "test. This run tests no bias-adjusted reference, so it gives no evidence ",
                    "that issue #12 lowers any rate."), 2L), "\n", sep = "")
  } else {
    cat(wrap(paste0("Note: in no exceeding cell of the register's design is the rate of the ",
                    "reviews against the reference above the threshold. A reference enters only ",
                    "that test, so a bias-adjusted reference cannot change the rates that exceed. ",
                    "The consequence of this run is the documentation; it gives no evidence that ",
                    "issue #12 would remove the rejections."), 2L), "\n", sep = "")
  }
  rest <- with_status(register_cells, "INDETERMINATE")
  if (length(rest)) {
    cat("  Cells of the register's design that stay indeterminate (document their rates as at the\n",
        "  upper limit of the liberal band; protocol.md, section 8):\n", sep = "")
    rates_of(rest)
  }
} else if (verdict == "INDETERMINATE") {
  cat(wrap(paste0("The register's action is not triggered and the warrant is not recorded: with ",
                  programs_required + stage2_programs, " programs the rate(s) below cannot be told ",
                  "from ", fmt(threshold), ". Protocol.md, section 8, row 'Indeterminate' applies: ",
                  "document these conditions and rates as at the upper limit of the liberal band ",
                  "(about 1.5 times the nominal rate). No further programs are run."), 2L), "\n",
      sep = "")
  rates_of(with_status(register_cells, "INDETERMINATE"))
} else if (holds[["D"]] == "does not hold") {
  cat(wrap(paste0("Nothing under the register's rule. The proposal of protocol.md, section 8, row ",
                  "1, is to record this run as the warrant of SIM-012 for the range tested ",
                  "(publication weights .5 and .2; n growing 5% a year from either anchor; mu = ",
                  ".30; a correlation of -.06 to -.19 between published estimate and 1/SE^2) and ",
                  "to say so on the help page of qtp_simulate_reviews(). The correlation of -.45 ",
                  "that the register cites was not reached."), 2L), "\n", sep = "")
} else {
  cat(wrap(paste0("Nothing under the register's rule. The warrant of SIM-012 is NOT recorded for ",
                  "growing precision: branch D ", if (holds[["D"]] == "HOLDS") "holds" else
                    "is indeterminate", " (see below). For selection with constant n (cells 3 and ",
                  "5) the proposal of protocol.md, section 8, row 1, stands."), 2L), "\n", sep = "")
}

cat("\nBranch D (protocol.md, section 8)\n")
if (holds[["D"]] == "HOLDS") {
  cat("  Branch D holds. Document, and open a defect report for the null model (issue #12 does not\n",
      "  address it). Do not cite the size results of tools/review-simulation.R for literatures\n",
      "  with trending precision:\n", sep = "")
  say_sentences(with_status(branch_cells$D, "EXCEEDS"))
} else if (holds[["D"]] == "INDETERMINATE") {
  cat("  Branch D is indeterminate. Document the rates below as at the upper limit of the liberal\n",
      "  band for trending precision. No defect report is opened on this evidence:\n", sep = "")
  rates_of(with_status(branch_cells$D, "INDETERMINATE"))
} else {
  cat("  Branch D does not hold: with growing n and no selection no rate is within 3 MC SEs of ",
      fmt(threshold), " or above it.\n", sep = "")
}

cat("\nExtension and reported cells (protocol.md, section 8; they do not fire the register's rule)\n")
if (extension_state == "HOLDS") {
  cat("  The extension exceeds. Proposal: document the limit for low-power literatures (mu = .10):\n")
  say_sentences(with_status(extension_cells, "EXCEEDS"))
} else if (extension_state == "INDETERMINATE") {
  cat("  The extension is not settled with ", programs_required, " programs. Its rates are reported:\n",
      sep = "")
  rates_of(with_status(extension_cells, "NOT SETTLED"))
} else {
  cat("  The extension does not exceed.\n")
}
cat("  Cell 14 (reported only): ", status[[as.character(reported_cells)]], ".\n", sep = "")
if (reported_cells %in% exceeding) say_sentences(reported_cells)

if (length(low))
  cat("\nRates below ", fmt(band[1L]), " (conservative; reported as a limitation, no action under ",
      "the rule):\n", paste0("  - ", low, collapse = "\n"), "\n", sep = "")
quit(save = "no", status = 0L)
