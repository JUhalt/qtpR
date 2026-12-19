# SIM-028. The decision rule of protocol.md, section 7, applied to a FULL run of run.R.
#
#   Rscript verdict.R --out=<output folder of the full run>
#   Rscript verdict.R <output folder of the full run>
#   Rscript verdict.R <cells.csv> [<cells-stage2.csv>]
#
# Reads cells.csv (stage 1) and, if it exists, cells-stage2.csv. Writes nothing.
# Exit status: 0 = every path has its verdict; 2 = stage 2 must be run first (the
# command is printed); 3 = CONTROL FAILED (the table is printed, its verdicts are not
# interpretable); 1 = not a full run, a file is missing, the files were not made by the
# run.R and verdict.R that lie in this folder (md5) with the full-run seed, or NOT
# INTERPRETABLE.
#
# This file also holds the design (paths, cells and sizes of protocol.md, section 4).
# run.R sources it for design_cells() and stage2_plan(), so there is one copy of the
# design and one copy of the rule. Every number in RULE is quoted from protocol.md.
# None is a free choice.

RULE <- list(
  alpha = 0.05,                # section 5: a rejection is p < .05
  band = c(0.025, 0.075),      # section 7: Bradley's band, from the register
  guard = 3,                   # section 7, step 1: 3 Monte Carlo SEs at the band's edge
  null_check = 4,              # section 7, V3: 4 MC SEs
  detect = 3,                  # section 7, power: 3 combined MC SEs
  identity_tol = 1e-6,         # section 7, V4: numerical tolerance of the two identities
  n1 = c(null = 2200L, null_err = 400L, drift = 400L),   # section 4: stage-1 programs per cell
  n2 = 6000L,                  # section 7, stage 2: programs of an extended null cell, in all
  drift = -0.01,               # section 4: drift of the drift cells, per year
  drift_err = TRUE,            # section 4: a drift cell for every path (the register's crossing)
  drift_offset = 100L,         # section 4: drift cell number = path number + 100
  baseline = 1L)               # section 7, step 4: the unit of path 1 is the control

TESTS <- c(stab = "stable-effect test", change = "change test")

# The base seed of the full run (protocol.md, section 10). run.R stops if its own full-run
# seed differs; verdict.R stops if the csv files carry another seed.
FULL_SEED <- 20261211L

# ------------------------------------------------------------------ design ---

# The 84 paths of protocol.md, section 4, in its order: the register's full crossing
# (1-60), the added set (61-76) and the second design point (77-84). `unit` is the
# lowest path number among the paths that are the same procedure (section 7, step 0).
design_paths <- function() {
  mk <- function(analysis, membership, err = 0, kblank = FALSE, set = "register", point = "A")
    data.frame(analysis = analysis, membership = membership, err = err, kblank = kblank,
               set = set, point = point, stringsAsFactors = FALSE)
  memberships <- c("full", "rem10", "rem25", "add10", "add25")
  register <- do.call(rbind, lapply(c(0, .5, 1), function(err)
    do.call(rbind, lapply(c("pub", "drop50", "drop100", "fixed"), mk, membership = memberships,
                          err = err))))
  added <- rbind(
    mk("fixed50", "full"), mk("dlother", "full"), mk("dlother", "rem25"),
    mk("pub", "rem75"), mk("drop100", "rem75"), mk("fixed", "rem75"),
    mk("pub", "rem100"), mk("drop100", "rem100"),
    mk("pub", "rem25", kblank = TRUE), mk("drop100", "rem25", kblank = TRUE),
    mk("ferand", "full"), mk("ferand", "rem25"), mk("hkother", "full"), mk("hkother", "rem25"),
    mk("pub", "rem100", kblank = TRUE), mk("fixed", "rem100", kblank = TRUE))
  added$set <- "added"
  point_b <- rbind(
    mk("pub", "full"), mk("pub", "rem25"), mk("pub", "rem75"), mk("drop100", "rem25"),
    mk("fixed", "full"), mk("fixed", "rem75"), mk("ferand", "full"), mk("hkother", "full"))
  point_b$set <- "pointB"
  point_b$point <- "B"
  p <- rbind(register, added, point_b)
  p$path <- seq_len(nrow(p))
  p$name <- sprintf("%s%s-%s-e%03d%s", ifelse(p$point == "B", "B.", ""), p$analysis, p$membership,
                    as.integer(round(100 * p$err)), ifelse(p$kblank, "-kblank", ""))
  # Identity 1: a blank tau with every member listed gives the published branch exactly.
  p$unit <- p$path
  for (i in which(p$analysis %in% c("drop50", "drop100") & p$membership == "full" & !p$kblank))
    p$unit[i] <- p$path[p$analysis == "pub" & p$membership == "full" & p$err == p$err[i] &
                          !p$kblank & p$point == p$point[i]]
  # Identity 2: without members, "no tau" and "no k" both use the SE as stated.
  p$unit[p$name == "pub-rem100-e000-kblank"] <- p$path[p$name == "drop100-rem100-e000"]
  rownames(p) <- NULL
  p
}

# The cells: null cell number = path number; drift cell number = path number + 100.
# `reps` is the stage-1 number of programs. With drift_err = FALSE the drift cells of
# the paths with c > 0 are left out (a reduced design that the full run no longer uses).
design_cells <- function(n1 = RULE$n1, drift_err = RULE$drift_err) {
  p <- design_paths()
  null <- cbind(cell = p$path, hyp = "null", drift = 0,
                reps = unname(ifelse(p$err == 0, n1[["null"]], n1[["null_err"]])), p,
                stringsAsFactors = FALSE)
  drift <- cbind(cell = p$path + RULE$drift_offset, hyp = "drift", drift = RULE$drift,
                 reps = unname(n1[["drift"]]), p, stringsAsFactors = FALSE)
  if (!drift_err) drift <- drift[drift$err == 0, , drop = FALSE]
  cells <- rbind(null, drift)
  rownames(cells) <- NULL
  cells[c("cell", "hyp", "drift", "reps", "path", "name", "set", "point", "analysis", "membership",
          "err", "kblank", "unit")]
}

# Section 7, step 3: the paths that carry one non-baseline level of path i alone, at
# the same design point. A blank tau alone and a blank k alone change nothing (step 0).
components <- function(i, paths) {
  p <- paths[i, ]
  plain <- paths$err == 0 & !paths$kblank & paths$point == p$point
  ids <- c(
    if (!p$analysis %in% c("pub", "drop50", "drop100"))
      paths$path[paths$analysis == p$analysis & paths$membership == "full" & plain],
    if (p$membership != "full")
      paths$path[paths$analysis == "pub" & paths$membership == p$membership & plain],
    if (p$err > 0)
      paths$path[paths$analysis == "pub" & paths$membership == "full" & paths$err == p$err &
                   !paths$kblank & paths$point == p$point])
  setdiff(ids, paths$path[paths$unit == p$unit])
}

# -------------------------------------------------------------------- rule ---

# Section 7, step 1: the rate of one test in one unit. r, s, n: the rate, its
# clustered MC SE and the number of tests of each cell of the unit (cells are
# independent). D is the design effect of clustering by program, at least 1.
pool_rate <- function(r, s, n) {
  total <- sum(n)
  rate <- sum(n * r) / total
  mcse <- sqrt(sum((n * s)^2)) / total
  binomial <- rate * (1 - rate) / total
  deff <- if (isTRUE(binomial > 0) && isTRUE(mcse > 0)) max(1, mcse^2 / binomial) else 1
  list(rate = rate, mcse = mcse, n = total, deff = deff,
       e_lo = sqrt(RULE$band[1L] * (1 - RULE$band[1L]) * deff / total),
       e_hi = sqrt(RULE$band[2L] * (1 - RULE$band[2L]) * deff / total))
}

pool_rows <- function(rows, q)
  pool_rate(rows[[q]], rows[[paste0(q, "_mcse")]], rows[[paste0(q, "_n")]])

# Stage 1: decided only beyond the guard, on either side of either edge.
status1 <- function(x) {
  lo <- RULE$band[1L]
  hi <- RULE$band[2L]
  g <- RULE$guard
  if (x$rate > hi + g * x$e_hi) "LIMIT liberal"
  else if (x$rate < lo - g * x$e_lo) "LIMIT conservative"
  else if (x$rate >= lo + g * x$e_lo && x$rate <= hi - g * x$e_hi) "FIT"
  else "UNDECIDED"
}

# Stage 2: the point estimate decides, as the register says. `near`: within the guard.
status2 <- function(x) {
  lo <- RULE$band[1L]
  hi <- RULE$band[2L]
  g <- RULE$guard
  list(status = if (x$rate > hi) "LIMIT liberal" else if (x$rate < lo) "LIMIT conservative" else "FIT",
       near = abs(x$rate - hi) < g * x$e_hi || abs(x$rate - lo) < g * x$e_lo)
}

# Section 7, step 2: both tests must be in the band.
combine <- function(status) {
  if (any(startsWith(status, "LIMIT"))) "LIMIT" else if (all(status == "FIT")) "FIT" else "UNDECIDED"
}

# One record per unit. `null`: the stage-1 rows of the null cells. `stage2`: the
# stage-2 rows (pooled over all programs of the extended cells), or NULL.
judge_units <- function(null, paths, stage2 = NULL) {
  lapply(unique(paths$unit), function(u) {
    cells <- paths$path[paths$unit == u]
    rows <- null[match(cells, null$cell), , drop = FALSE]
    tests <- lapply(names(TESTS), function(q) {
      x <- pool_rows(rows, q)
      x$status <- status1(x)
      x$near <- FALSE
      x
    })
    names(tests) <- names(TESTS)
    rec <- list(unit = u, cells = cells, stage = 1L, tests = tests, stage1 = tests,
                verdict = combine(vapply(tests, `[[`, "", "status")), near = FALSE)
    if (rec$verdict == "UNDECIDED" && !is.null(stage2) && all(cells %in% stage2$cell)) {
      rows <- stage2[match(cells, stage2$cell), , drop = FALSE]
      tests <- lapply(names(TESTS), function(q) {
        x <- pool_rows(rows, q)
        s <- status2(x)
        x$status <- s$status
        x$near <- s$near
        x
      })
      names(tests) <- names(TESTS)
      rec$stage <- 2L
      rec$tests <- tests
      rec$verdict <- combine(vapply(tests, `[[`, "", "status"))
      rec$near <- any(vapply(tests, `[[`, logical(1), "near"))
    }
    rec
  })
}

# V3: is the mean of (published estimate - mu) of some review more than 4 MC SEs from 0?
bias_fails <- function(rows) {
  bad <- rep(FALSE, nrow(rows))
  for (j in 1:3) {
    b <- rows[[paste0("bias", j)]]
    s <- rows[[paste0("bias", j, "_mcse")]]
    bad <- bad | is.na(b) | is.na(s) | !(s > 0) | abs(b) > RULE$null_check * s
  }
  bad
}

# V1, V2 and V4 for the rows d of one stage against the expected cells. Returns the
# problems and d in the order of `expected`.
check_run <- function(d, expected, label) {
  problems <- character()
  say <- function(...) problems <<- c(problems, paste0(label, ", ", sprintf(...)))
  duplicated_cells <- unique(d$cell[duplicated(d$cell)])
  missing <- setdiff(expected$cell, d$cell)
  extra <- setdiff(d$cell, expected$cell)
  if (length(duplicated_cells)) say("V1: cell(s) listed more than once: %s",
                                    paste(duplicated_cells, collapse = ", "))
  if (length(missing)) say("V1: %d cell(s) missing: %s", length(missing), paste(missing, collapse = ", "))
  if (length(extra)) say("V1: %d cell(s) that this stage does not have: %s", length(extra),
                         paste(extra, collapse = ", "))
  if (length(problems)) return(list(problems = problems, d = NULL))
  d <- d[match(expected$cell, d$cell), , drop = FALSE]
  id <- sprintf("cell %d (%s, %s)", d$cell, expected$name, expected$hyp)
  for (column in c("hyp", "name", "set", "point", "analysis", "membership", "path", "drift", "err",
                   "kblank", "reps")) {
    same <- if (is.numeric(expected[[column]]))
      !is.na(d[[column]]) & abs(as.numeric(d[[column]]) - expected[[column]]) < 1e-9
    else !is.na(d[[column]]) & as.character(d[[column]]) == as.character(expected[[column]])
    for (k in which(!same)) say("V1: %s: column %s is %s, expected %s", id[k], column,
                                format(d[[column]][k]), format(expected[[column]][k]))
  }
  for (k in which(is.na(d$n_error) | d$n_error > 0))
    say("V2: %s: %s failed program(s)", id[k], format(d$n_error[k]))
  for (check in c("truth_ok", "manip_ok", "rows_ok"))
    for (k in which(is.na(d[[check]]) | d[[check]] != 1))
      say("V2: %s: %s = %s", id[k], check, format(d[[check]][k]))
  for (q in names(TESTS)) {
    for (k in which(is.na(d[[q]]) | is.na(d[[paste0(q, "_mcse")]])))
      say("V2: %s: the rate of the %s or its MC SE is missing", id[k], TESTS[[q]])
    n <- d[[paste0(q, "_n")]]
    for (k in which(is.na(n) | n != 2 * d$reps))
      say("V2: %s: %s tests of the %s, expected 2 per program = %d", id[k], format(n[k]),
          TESTS[[q]], 2L * d$reps[k])
  }
  blank_tau <- expected$analysis %in% c("drop50", "drop100") & expected$membership == "full" &
    !expected$kblank
  solved <- !is.na(d$tauerr_bias_n) & d$tauerr_bias_n > 0   # reviews with a blank tau in the cell
  for (k in which(blank_tau & ((!solved & expected$analysis == "drop100") |
                               (solved & !(d$tauerr_rmse < RULE$identity_tol)))))
    say("V4: %s: RMSE of tau_star - DL tau is %s (%s reviews), so a blank tau did not reproduce the published branch",
        id[k], format(d$tauerr_rmse[k]), format(d$tauerr_bias_n[k]))
  as_stated <- expected$name %in% c("drop100-rem100-e000", "pub-rem100-e000-kblank")
  for (k in which(as_stated & (is.na(d$udev) | d$udev >= RULE$identity_tol)))
    say("V4: %s: the null variance differs from the stated SE^2 (largest relative difference %s)",
        id[k], format(d$udev[k]))
  list(problems = problems, d = d)
}

# What stage 2 has to run, from the stage-1 table d (the rows of cells.csv): the null
# cells of every unit that stage 1 leaves undecided, and the null cells that fail V3.
# `problems` is not empty when stage 1 fails V1, V2 or V4; then nothing is planned.
stage2_plan <- function(d, expected = design_cells()) {
  checked <- check_run(d, expected, "stage 1")
  if (length(checked$problems))
    return(list(problems = checked$problems, cells = integer(), undecided = integer(),
                bias_cells = integer()))
  paths <- design_paths()
  null <- checked$d[expected$hyp == "null", , drop = FALSE]
  units <- judge_units(null, paths)
  undecided <- vapply(units, `[[`, integer(1), "unit")[vapply(units, `[[`, "", "verdict") == "UNDECIDED"]
  bias_cells <- null$cell[bias_fails(null)]
  list(problems = character(), d = checked$d, undecided = undecided, bias_cells = bias_cells,
       cells = sort(unique(c(paths$path[paths$unit %in% undecided], bias_cells))))
}

# ----------------------------------------------------------------- reading ---

rate <- function(r, s) sprintf("%.4f (%.4f)", r, s)

stop_not_full <- function(d, file) {
  if (!"mode" %in% names(d) || !nrow(d) || !all(d$mode == "full"))
    stop("This file is not from a full run (mode = ", paste(unique(d$mode), collapse = ", "),
         "): ", file, ". The decision rule of SIM-028 is applied to a full run only; pilot ",
         "output exercises and times the code and decides nothing.", call. = FALSE)
}

# The files of the run must have been made by the run.R and verdict.R that lie in this
# folder, with the full-run seed and one package code: run.R writes the md5 of both
# scripts, the md5 fingerprint of the package code and the base seed into every row.
script_md5 <- function() {
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (!length(file_arg)) stop("Run verdict.R with Rscript, so that it can find itself", call. = FALSE)
  here <- normalizePath(gsub("~+~", " ", sub("^--file=", "", file_arg[1L]), fixed = TRUE), winslash = "/")
  run_file <- file.path(dirname(here), "run.R")
  if (!file.exists(run_file)) stop("run.R must lie next to verdict.R: not found at ", run_file, call. = FALSE)
  list(run_md5 = unname(tools::md5sum(run_file)), verdict_md5 = unname(tools::md5sum(here)),
       run_file = run_file, verdict_file = here)
}

check_identity <- function(d, file, scripts) {
  need <- c("run_md5", "verdict_md5", "package_md5", "base_seed")
  missing <- setdiff(need, names(d))
  if (length(missing))
    stop("The file carries no record of the scripts that made it (column(s) ", paste(missing, collapse = ", "),
         " missing), so it was not made by the present run.R: ", file, call. = FALSE)
  problems <- character()
  for (f in c("run_md5", "verdict_md5")) {
    seen <- unique(as.character(d[[f]]))
    if (!identical(seen, scripts[[f]]))
      problems <- c(problems, sprintf("%s in the file: %s; md5 of the present %s: %s", f,
                                      paste(seen, collapse = ", "),
                                      if (f == "run_md5") "run.R" else "verdict.R", scripts[[f]]))
  }
  seed <- unique(d$base_seed)
  if (!identical(as.integer(seed), FULL_SEED))
    problems <- c(problems, sprintf("base seed in the file: %s; the full run's seed: %d",
                                    paste(seed, collapse = ", "), FULL_SEED))
  package <- unique(as.character(d$package_md5))
  if (length(package) != 1L || is.na(package))
    problems <- c(problems, sprintf("package code: %d different fingerprints", length(package)))
  if (length(problems))
    stop("This file was not produced by the present scripts with the full-run seed: ", file, "\n  * ",
         paste(problems, collapse = "\n  * "), "\nApply the verdict.R that lies beside the run.R that made ",
         "the run (both are recorded in its manifest.txt).", call. = FALSE)
  package
}

# A csv file of run.R. The md5 columns are read as text (an md5 of digits only would
# otherwise be read as a number).
read_cells <- function(file) {
  header <- names(utils::read.csv(file, nrows = 1L, check.names = FALSE))
  text <- intersect(c("run_md5", "verdict_md5", "package_md5", "r_version", "mode"), header)
  utils::read.csv(file, stringsAsFactors = FALSE, colClasses = stats::setNames(rep("character", length(text)), text))
}

# --out=<folder>, a bare folder, or one or two csv files.
read_args <- function(args) {
  out <- grepl("^--out=", args)
  usage <- paste0("Usage: Rscript verdict.R --out=<output folder of the full run>   or   ",
                  "Rscript verdict.R <output folder>   or   Rscript verdict.R <cells.csv> [<cells-stage2.csv>]")
  if (sum(out) > 1L || (any(out) && length(args) > 1L) || !length(args) %in% 1:2) stop(usage, call. = FALSE)
  if (any(out)) {
    folder <- sub("^--out=", "", args)
    if (!dir.exists(folder)) stop("--out is not a folder: ", folder, call. = FALSE)
    return(folder)
  }
  if (any(startsWith(args, "--"))) stop("Unknown option: ", args[startsWith(args, "--")][1L], "\n", usage,
                                        call. = FALSE)
  args
}

not_interpretable <- function(problems, advice) {
  cat("NOT INTERPRETABLE. The run fails the validity conditions of protocol.md, section 7:\n")
  cat(paste0("  * ", problems), sep = "\n")
  cat("\nNo verdict is given. ", advice, "\n", sep = "")
  quit(status = 1L)
}

main <- function(args = commandArgs(trailingOnly = TRUE)) {
  options(width = 250)   # each table prints in one block, so a path and its verdict share a line
  args <- read_args(args)
  file1 <- if (dir.exists(args[1L])) file.path(args[1L], "cells.csv") else args[1L]
  file2 <- if (length(args) == 2L) args[2L] else file.path(dirname(file1), "cells-stage2.csv")
  if (!file.exists(file1))
    stop("No cells.csv at ", file1, ". run.R writes it when every stage-1 cell has finished.",
         call. = FALSE)
  if (length(args) == 2L && !file.exists(file2)) stop("No file ", file2, call. = FALSE)
  d <- read_cells(file1)
  stop_not_full(d, file1)
  if (!"stage" %in% names(d) || !all(d$stage == 1))
    stop("The first file must hold the stage-1 rows (cells.csv): ", file1, call. = FALSE)
  scripts <- script_md5()
  package <- check_identity(d, file1, scripts)

  paths <- design_paths()
  expected <- design_cells()
  n_null <- sum(expected$hyp == "null")
  cat("SIM-028. Simulated review sheets are complete and error-free\n")
  cat("Decision rule of protocol.md, section 7, applied to ", normalizePath(file1, winslash = "/"),
      "\n", sep = "")
  cat("Made by run.R md5 ", scripts$run_md5, " and verdict.R md5 ", scripts$verdict_md5,
      " (the files beside this one: ", scripts$run_file, ", ", scripts$verdict_file, "); base seed ", FULL_SEED,
      "; package code md5 ", package, ".\n\n", sep = "")
  fix_and_repeat <- paste0(
    "V1: finish the run (run.R resumes it). V2 or V4: a defect of run.R or of the package, not ",
    "chance; after the repair the whole run is repeated in a new output folder with the same seeds ",
    "(protocol.md, section 7).")

  # ---- Stage 1: validity, statuses, and what stage 2 has to run -------------
  plan <- stage2_plan(d, expected)
  if (length(plan$problems)) not_interpretable(plan$problems, fix_and_repeat)
  d <- plan$d
  null <- d[expected$hyp == "null", , drop = FALSE]
  drift <- d[expected$hyp == "drift", , drop = FALSE]
  cat(sprintf(paste0("Stage 1 is valid: V1 (%d cells; %d, %d and %d programs), V2 (no failed program; two ",
                     "tests per program; truth,\nmanipulation and row checks pass), V4 (the two identities ",
                     "hold within %g).\n"),
              nrow(expected), RULE$n1[["null"]], RULE$n1[["null_err"]], RULE$n1[["drift"]],
              RULE$identity_tol))

  stage2 <- NULL
  have2 <- file.exists(file2)
  if (have2) {
    stage2 <- read_cells(file2)
    if (!nrow(stage2)) have2 <- FALSE
  }
  if (have2) {
    stop_not_full(stage2, file2)
    if (!"stage" %in% names(stage2) || !all(stage2$stage == 2))
      stop("The second file must hold the stage-2 rows (cells-stage2.csv): ", file2, call. = FALSE)
    if (!identical(check_identity(stage2, file2, scripts), package))
      stop("The two files were made with different package code: ", file1, ", ", file2, call. = FALSE)
    if (!length(plan$cells))
      not_interpretable(sprintf("stage 2, V1: %d stage-2 row(s) although stage 1 leaves nothing for stage 2",
                                nrow(stage2)), "Remove the stage-2 file only if it belongs to another run.")
    expected2 <- expected[match(plan$cells, expected$cell), , drop = FALSE]
    expected2$reps <- RULE$n2
    checked <- check_run(stage2, expected2, "stage 2")
    if (length(checked$problems)) not_interpretable(checked$problems, fix_and_repeat)
    stage2 <- checked$d
    again <- stage2[stage2$cell %in% plan$bias_cells, , drop = FALSE]
    still <- again[bias_fails(again), , drop = FALSE]
    if (nrow(still)) {
      text <- vapply(seq_len(nrow(still)), function(k) sprintf(
        "stage 2, V3: null cell %d (%s): mean published estimate - mu = %s (MC SE %s) for reviews 1 to 3",
        still$cell[k], still$name[k],
        paste(sprintf("%.5f", unlist(still[k, paste0("bias", 1:3)])), collapse = ", "),
        paste(sprintf("%.5f", unlist(still[k, paste0("bias", 1:3, "_mcse")])), collapse = ", ")),
        character(1))
      not_interpretable(text, paste0("A published value that is biased under the null in both stages is ",
                                     "a defect, not chance. ", fix_and_repeat))
    }
  }

  units <- judge_units(null, paths, stage2)
  unit_ids <- vapply(units, `[[`, integer(1), "unit")
  record <- function(i) units[[match(paths$unit[i], unit_ids)]]
  verdict <- vapply(seq_len(nrow(paths)), function(i) record(i)$verdict, "")
  stage <- vapply(seq_len(nrow(paths)), function(i) record(i)$stage, integer(1))
  near <- vapply(seq_len(nrow(paths)), function(i) record(i)$near, logical(1))
  cell_text <- function(i, q) {
    x <- record(i)$tests[[q]]
    c(rate(x$rate, x$mcse), paste0(x$status, if (x$near) ", near edge" else ""))
  }
  table <- data.frame(
    path = paths$path, name = paths$name, set = paths$set,
    unit = ifelse(paths$unit == paths$path, "", paste("as path", paths$unit)),
    programs = vapply(seq_len(nrow(paths)), function(i) record(i)$tests$stab$n / 2, numeric(1)),
    stable_test = vapply(seq_len(nrow(paths)), function(i) cell_text(i, "stab")[1L], ""),
    status = vapply(seq_len(nrow(paths)), function(i) cell_text(i, "stab")[2L], ""),
    change_test = vapply(seq_len(nrow(paths)), function(i) cell_text(i, "change")[1L], ""),
    status. = vapply(seq_len(nrow(paths)), function(i) cell_text(i, "change")[2L], ""),
    verdict = ifelse(verdict == "FIT", "FIT FOR USE", verdict),
    decided = ifelse(verdict == "UNDECIDED", "stage 2 required", paste("stage", stage)),
    stringsAsFactors = FALSE)
  names(table)[names(table) == "status."] <- "status"
  heading <- paste0(
    "Null rejection rates at alpha = .05, the two successive pairs pooled, with MC SE (clustered by ",
    "program).\nBand [.025, .075]. Stage 1 decides only beyond ", RULE$guard, " MC SEs at the band's ",
    "edge; stage 2 (", RULE$n2, " programs per cell) decides by the rate.\nPaths marked 'as path N' ",
    "are the same procedure as path N and are judged together on the pooled programs.\n",
    "Attainable size of the stable-effect test: .04995.\n\n")

  # ---- Stage 2 still to run: no verdict for the undecided paths yet ---------
  if (length(plan$cells) && !have2) {
    cat("V3 at stage 1: ", if (length(plan$bias_cells))
      paste0("null cell(s) ", paste(plan$bias_cells, collapse = ", "),
             " exceed 4 MC SEs and are extended (section 7, V3).") else "holds in every null cell.",
      "\n\n", sep = "")
    cat(heading)
    print(table, row.names = FALSE, right = FALSE)
    cat("\nSTAGE 2 REQUIRED. Stage 1 leaves ", length(plan$undecided), " unit(s) undecided (path(s) ",
        paste(paths$path[paths$unit %in% plan$undecided], collapse = ", "), ") and ",
        length(plan$bias_cells), " null cell(s) beyond 4 MC SEs in V3.\n", sep = "")
    cat("Null cells to extend to ", RULE$n2, " programs: ", paste(plan$cells, collapse = ", "),
        " (", length(plan$cells), " cells).\n", sep = "")
    cat("Run, with the same --repo and --out as stage 1 and the same run.R and verdict.R:\n",
        "  Rscript run.R --repo=<repo> --out=<out> --mode=full --stage=2 --cores=10\n",
        "then this script again. The verdicts above that are not UNDECIDED are final.\n", sep = "")
    quit(status = 2L)
  }
  cat(if (length(plan$cells)) sprintf(
    "Stage 2 is valid: %d extended null cell(s) with %d programs each; V3 holds in the cell(s) extended for it.\n",
    length(plan$cells), RULE$n2) else
      "V3 holds in every null cell, and stage 1 decides every unit: no stage 2.\n")
  final_null <- null
  if (have2) {
    at <- match(stage2$cell, final_null$cell)
    final_null[at, ] <- stage2[, names(final_null), drop = FALSE]
  }
  zy <- abs(d$ybar) / d$ybar_mcse
  zs <- abs(d$slope - d$drift) / d$slope_mcse
  cat(sprintf(paste0("Samples (reported only): largest |mean(estimate - truth)| / MC SE = %.2f (cell %d); ",
                     "largest |slope - drift| / MC SE = %.2f (cell %d).\n\n"),
              max(zy), d$cell[which.max(zy)], max(zs), d$cell[which.max(zs)]))

  # ---- Step 4: control ------------------------------------------------------
  control_record <- record(RULE$baseline)
  control <- control_record$verdict == "FIT"
  control_text <- sprintf("stable-effect test %s %s; change test %s %s; %d programs (paths %s)",
                          cell_text(RULE$baseline, "stab")[1L], cell_text(RULE$baseline, "stab")[2L],
                          cell_text(RULE$baseline, "change")[1L], cell_text(RULE$baseline, "change")[2L],
                          control_record$tests$stab$n / 2, paste(control_record$cells, collapse = ", "))
  if (control) cat("Control: the generator's own sheets are FIT FOR USE: ", control_text, ".\n\n", sep = "")
  else cat("CONTROL FAILED. The generator's own sheets are a LIMIT: ", control_text, ".\n",
           "This contradicts tools/review-simulation.R (scenario 'stable') and rule R1 of the earlier ",
           "study.\nThe verdicts below are NOT interpretable until the difference is explained.\n\n",
           sep = "")
  cat(heading)
  print(table, row.names = FALSE, right = FALSE)

  # ---- Step 5: counts and flags ---------------------------------------------
  parts <- lapply(seq_len(nrow(paths)), components, paths = paths)
  out_parts <- lapply(parts, function(ids) ids[verdict[ids] == "LIMIT"])
  cat("\nPaths by verdict", if (!control) " (control failed: not interpretable)", ":\n", sep = "")
  for (set in c("register", "added", "pointB")) for (v in c("FIT", "LIMIT")) {
    ids <- which(paths$set == set & verdict == v)
    cat(sprintf("  %-8s %-11s %2d of %2d: %s\n", set, if (v == "FIT") "FIT FOR USE" else v, length(ids),
                sum(paths$set == set), if (length(ids)) paste(paths$name[ids], collapse = ", ") else "-"))
  }
  scope <- function(i) paste0(
    if (paths$point[i] == "B") " Design point B (3 samples per paper, tau = .30)." else "",
    if (paths$membership[i] != "full")
      " Membership error here is random and among samples published up to the cutoff year only." else "")
  direction <- function(i) paste(unlist(lapply(names(TESTS), function(q) {
    x <- record(i)$tests[[q]]
    if (startsWith(x$status, "LIMIT"))
      sprintf("%s %s: %s, MC SE %.4f%s", TESTS[[q]],
              if (x$status == "LIMIT liberal") "rejects too often" else "rejects too rarely",
              sprintf("%.4f", x$rate), x$mcse, if (x$near) " (within 3 MC SEs of the edge)" else "")
    else if (x$status == "UNDECIDED")
      sprintf("%s %.4f, MC SE %.4f: within 3 MC SEs of an edge, not resolved", TESTS[[q]], x$rate, x$mcse)
  })), collapse = "; ")

  cat("\nWhat the rule says to do next (protocol.md, sections 7 and 8):\n")
  cat("  * Unconditional: say on the help page of qtp_simulate_reviews() that the sheets are idealized,\n",
      "    and that the analysis component is about 0 only because the published value is the DL pool\n",
      "    of the listed members and the review's tau is close to the relation's.\n", sep = "")
  if (!control) {
    cat("  * CONTROL FAILED: document no limit and no fitness on the basis of this run, and leave the\n",
        "    register entry as it is. Find the cause first.\n", sep = "")
  } else {
    cat("  * Register entry SIM-028: 'own simulation' for the ", nrow(paths), " paths, each with its ",
        "verdict, for the levels as constructed (section 3).\n", sep = "")
    for (i in which(verdict == "LIMIT"))
      cat(sprintf("  * path %d %s (%s set): LIMIT. Document it: %s.%s\n", i, paths$name[i], paths$set[i],
                  direction(i), scope(i)))
    for (i in which(verdict == "FIT" & (near | lengths(out_parts) > 0L | paths$membership != "full" |
                                          paths$unit != paths$path)))
      cat(sprintf("  * path %d %s (%s set): FIT FOR USE.%s%s%s%s\n", i, paths$name[i], paths$set[i],
                  if (near[i]) " Decided at stage 2 within 3 MC SEs of an edge: quote the rate and its MC SE."
                  else "",
                  if (length(out_parts[[i]]))
                    paste0(" In the band although a single-factor component is a LIMIT (",
                           paste(paths$name[out_parts[[i]]], collapse = ", "),
                           "): say so where that limit is documented.") else "",
                  if (paths$unit[i] != paths$path[i])
                    sprintf(" The same procedure as path %d; it is not a separate test.", paths$unit[i])
                  else "", scope(i)))
    if (all(verdict == "FIT")) cat("  * No path is a LIMIT.\n")
  }

  # ---- Reported with the verdict (they do not change it) --------------------
  cat("\nPer-pair null rates of each path's own cell (pair 12 = R2008 to R2015, 23 = R2015 to R2022).\n",
      "'in' and 'OUT': beyond ", RULE$guard, " binomial SEs at the edge; 'edge': within them. ",
      "Reported; a pair's rate changes no verdict.\n\n", sep = "")
  pair_mark <- function(r, n) {
    e_lo <- sqrt(RULE$band[1L] * (1 - RULE$band[1L]) / n)
    e_hi <- sqrt(RULE$band[2L] * (1 - RULE$band[2L]) / n)
    mark <- ifelse(r > RULE$band[2L] + RULE$guard * e_hi | r < RULE$band[1L] - RULE$guard * e_lo, "OUT",
                   ifelse(r >= RULE$band[1L] + RULE$guard * e_lo & r <= RULE$band[2L] - RULE$guard * e_hi,
                          "in", "edge"))
    sprintf("%.4f %s", r, mark)
  }
  pairs <- data.frame(path = paths$path, name = paths$name, programs = final_null$reps,
                      stab12 = pair_mark(final_null$stab12, final_null$reps),
                      stab23 = pair_mark(final_null$stab23, final_null$reps),
                      change12 = pair_mark(final_null$change12, final_null$reps),
                      change23 = pair_mark(final_null$change23, final_null$reps),
                      stringsAsFactors = FALSE)
  print(pairs, row.names = FALSE, right = FALSE)

  cat("\nPower under drift ", RULE$drift, " a year (", RULE$n1[["drift"]], " programs per cell; rates ",
      "with MC SE). 'detects': the drift rate exceeds the path's\nnull rate by more than ", RULE$detect,
      " combined MC SEs. 'vs baseline': difference from the power of the baseline of the same design\n",
      "point (path 1 or 77), in combined MC SEs.\n\n", sep = "")
  with_drift <- match(drift$path, paths$path)
  null_d <- final_null[with_drift, , drop = FALSE]
  base_row <- match(ifelse(drift$point == "B", paths$path[paths$name == "B.pub-full-e000"],
                           RULE$baseline), drift$path)
  detect <- function(q) {
    gap <- drift[[q]] - null_d[[q]]
    se <- sqrt(drift[[paste0(q, "_mcse")]]^2 + null_d[[paste0(q, "_mcse")]]^2)
    ifelse(gap > RULE$detect * se, "detects", "does not detect")
  }
  versus <- function(q) {
    se <- sqrt(drift[[paste0(q, "_mcse")]]^2 + drift[[paste0(q, "_mcse")]][base_row]^2)
    sprintf("%+.1f", (drift[[q]] - drift[[q]][base_row]) / se)
  }
  power <- data.frame(path = drift$path, name = drift$name,
                      stable_test = rate(drift$stab, drift$stab_mcse), drift = detect("stab"),
                      vs_baseline = versus("stab"),
                      change_test = rate(drift$change, drift$change_mcse), drift. = detect("change"),
                      vs_baseline. = versus("change"), stringsAsFactors = FALSE)
  names(power) <- sub("[.]$", "", names(power))
  print(power, row.names = FALSE, right = FALSE)

  cat("\ntau_star of reviews whose blank tau was back-solved (null cells): error against the review's\n",
      "own DL tau, with MC SE; share of back-solves without a root. With every member listed the\n",
      "error is 0 by algebra (V4); the back-solve is informative under a membership error only.\n\n",
      sep = "")
  solved <- which(!is.na(final_null$tauerr_bias))
  if (length(solved)) {
    tau <- data.frame(path = paths$path[solved], name = paths$name[solved],
                      bias = rate(final_null$tauerr_bias[solved], final_null$tauerr_bias_mcse[solved]),
                      rmse = rate(final_null$tauerr_rmse[solved], final_null$tauerr_rmse_mcse[solved]),
                      no_root = sprintf("%.3f", final_null$tau_zero[solved]),
                      mean_tau_star = sprintf("%.4f", final_null$taustar[solved]),
                      mean_DL_tau = sprintf("%.4f", final_null$taudl[solved]), stringsAsFactors = FALSE)
    print(tau, row.names = FALSE, right = FALSE)
  } else cat("  none\n")

  cat("\nAnalysis component of qtp_decompose(fit, \"program\") (null cells; CRPS units): mean with MC SE,\n",
      "its precision-only expectation, mean z, share with |z| > 1.96, share of programs that can be\n",
      "decomposed. Then: members listed / k; the stated SE and the published-value error in units of the\n",
      "null SD of the checkpoint (se_u, err_u); mean squared standardized error of the checkpoint and of\n",
      "the change; the paper correlation used. For the unconditional help-page text and the limits.\n\n",
      sep = "")
  analysis <- data.frame(
    path = paths$path, name = paths$name,
    analysis = sprintf("%+.5f (%.5f)", final_null$dec_analysis, final_null$dec_analysis_mcse),
    expected = sprintf("%+.5f", final_null$dec_analysis_exp),
    mean_z = sprintf("%+.2f", final_null$dec_analysis_z),
    share_sig = sprintf("%.3f", final_null$dec_analysis_sig),
    decomposed = sprintf("%.2f", final_null$dec_valid),
    coverage = sprintf("%.2f", final_null$coverage), se_u = sprintf("%.2f", final_null$se_u),
    err_u = sprintf("%.2f", final_null$err_u), theta_z2 = sprintf("%.2f", final_null$theta_z2),
    change_z2 = sprintf("%.2f", final_null$change_z2), paper_cor = sprintf("%.2f", final_null$pcor),
    stringsAsFactors = FALSE)
  print(analysis, row.names = FALSE, right = FALSE)
  cat("\nThe other secondary metrics of protocol.md, section 6, are columns of cells.csv.\n")
  if (!control) quit(status = 3L)
  invisible(verdict)
}

# Run only as a script (Rscript verdict.R ...), not when run.R source()s it.
if (sys.nframe() == 0L) main()
