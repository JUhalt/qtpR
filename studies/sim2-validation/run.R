# Validation simulation: run the simulation (PROTOCOL-AMENDMENT.md). See README.md.
#
# Rscript --vanilla run.R --config check|smoke|full [--study all|2a,2b,2bh,2c,rv2b,rv2c] [--out DIR]
#         [--lib LIBRARY] [--pkg-src QTPR_CHECKOUT] [--workers N] [--cells 1:20]
#         [--reviews yes|no] [--allow-unpinned] [--allow-synced-out]
#
# --reviews   yes runs the supplementary reviews arm, which must then be named in --study
#             (--study rv2b,rv2c); the default, no, never runs it (SUPPLEMENT-REVIEWS-ARM.md)
# --lib       library holding the pinned qtpR build (default: the normal library paths)
# --pkg-src   the qtpR source checkout that build was installed from (default: the checkout
#             containing this folder); its commit and R sources are recorded and compared
#             with the installed code
# --out       output folder; default: a folder under %LOCALAPPDATA% (Windows) or the user
#             data directory, never a cloud-synced folder
# Exit status: 0 when every cell finished; 1 otherwise (failed cells are listed).

args <- commandArgs(TRUE)
known <- c("config", "study", "out", "lib", "pkg-src", "workers", "cells", "reviews",
           "allow-unpinned", "allow-synced-out")
flags <- c("allow-unpinned", "allow-synced-out")
given <- sub("^--", "", grep("^--", args, value = TRUE))
if (length(bad <- setdiff(given, known))) stop("unknown option(s): ", paste0("--", bad, collapse = ", "))
opt <- function(name, default = NA) {
  i <- match(paste0("--", name), args)
  if (is.na(i)) default else if (i == length(args)) stop("--", name, " needs a value") else args[i + 1L]
}
flag <- function(name) paste0("--", name) %in% args
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
here <- normalizePath(dirname(script), winslash = "/")
die <- function(...) { cat("\nSTOP:", ..., "\n"); quit(save = "no", status = 2L) }

config <- opt("config")
if (is.na(config) || !file.exists(file.path(here, "config", paste0(config, ".R"))))
  die("--config must be one of:", paste(sub("\\.R$", "", list.files(file.path(here, "config"))), collapse = ", "))
ce <- new.env(); sys.source(file.path(here, "config", paste0(config, ".R")), envir = ce); cfg <- ce$cfg
lib <- opt("lib")
if (!is.na(lib)) lib <- normalizePath(lib, winslash = "/", mustWork = TRUE)
out <- opt("out", NA)
for (f in c("design.R", "generators.R", "engine-fast.R", "metrics.R", "rules.R", "reviews.R",
            "provenance.R", "cell.R")) sys.source(file.path(here, "R", f), envir = globalenv())
if (is.na(out)) out <- default_out(config)
out <- normalizePath(out, winslash = "/", mustWork = FALSE)
if (looks_synced(out) && !flag("allow-synced-out"))
  die("--out", out, "looks like a cloud-synced folder. Use a local folder (default:", default_out(config), ")")
pkg_src <- opt("pkg-src", find_pkg_src(here))
if (!is.na(pkg_src)) pkg_src <- normalizePath(pkg_src, winslash = "/", mustWork = TRUE)
workers <- as.integer(opt("workers", max(1L, parallel::detectCores(logical = FALSE) - 1L, na.rm = TRUE)))
study_arg <- opt("study", "all")
studies <- if (study_arg == "all") cfg$studies else strsplit(study_arg, ",")[[1]]
if (length(bad <- setdiff(studies, STUDIES))) die("unknown study:", bad, "- use", paste(STUDIES, collapse = ", "))
if ("2bh" %in% studies && cfg$name != "full")
  die("the held-out scenarios (2bh) are generated only by the confirmatory run (--config full)")
offset <- cfg$seed_offset
if (cfg$name != "full" && offset == 0L) die("only config/full.R may use the confirmatory seed offset 0")

if (is.na(lib)) suppressPackageStartupMessages(library(qtpR)) else suppressPackageStartupMessages(library(qtpR, lib.loc = lib))
RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
t_run <- proc.time()[[3]]
cat("Validation simulation | config", cfg$name, "| studies", paste(studies, collapse = ","), "\n")
cat("output:", out, "\n")

# ------------------------------------------------------------------ provenance and pinning
prov <- provenance(pkg_src, here)
cat(sprintf("qtpR %s from %s\n  code fingerprint %s\n  source %s, commit %s, uncommitted R changes: %s\n  installed code equals source: %s (%s)\n",
            prov$qtpR_version, prov$qtpR_library, prov$ns_fingerprint, prov$pkg_src, prov$git_sha,
            prov$git_dirty, prov$build_matches_source, prov$build_detail))
pinned <- isTRUE(prov$build_matches_source) && identical(prov$git_dirty, FALSE) && !is.na(prov$git_sha)
if (!pinned) {
  msg <- "the qtpR build is not pinned (see README, 'Pin the build'): its code must equal a clean, committed checkout given by --pkg-src."
  if (cfg$name == "full" && !flag("allow-unpinned")) die(msg)
  cat("WARNING:", msg, if (cfg$name == "full") "Continuing because of --allow-unpinned." else "Acceptable for", cfg$name, "\n")
}
prov$pinned <- pinned

# ------------------------------------------------------------------ reviews arm
# The supplementary arm runs only when rv2b or rv2c is named in --study AND --reviews yes is
# given; it is never added to a run on its own. The default (--reviews no) keeps it off.
rv_mode <- opt("reviews", "no")
if (!rv_mode %in% c("yes", "no")) die("--reviews must be yes or no")
rv_named <- any(c("rv2b", "rv2c") %in% studies)
if (rv_named && rv_mode != "yes")
  die("the reviews arm (rv2b, rv2c) runs only with --reviews yes (see SUPPLEMENT-REVIEWS-ARM.md)")
if (rv_mode == "yes" && !rv_named)
  die("--reviews yes needs the reviews arm named in --study (--study rv2b,rv2c)")
if (rv_named && !reviews_available())
  die("the reviews arm (rv2b, rv2c) needs a qtpR build with qtp_reviews() and qtp_progress()")
cat("reviews arm:", if (rv_named) paste0("on (supplementary; studies ", paste(intersect(studies, c("rv2b", "rv2c")), collapse = ", "), ")") else "off", "\n")

# ------------------------------------------------------------------ tests (check config)
if (isTRUE(cfg$run_tests)) {
  rs <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  a <- c("--vanilla", shQuote(file.path(here, "tests", "check-extension.R")))
  if (!is.na(lib)) a <- c(a, "--lib", shQuote(lib))
  if (!is.na(pkg_src)) a <- c(a, "--pkg-src", shQuote(pkg_src))
  cat("\n== tests/check-extension.R\n")
  st <- system2(rs, a)
  if (!identical(as.integer(st), 0L)) die("tests/check-extension.R failed (exit status", st, ")")
}

# ------------------------------------------------------------------ pre-dispatch engine check
# One program per study from a development stream (PREFLIGHT_OFFSET), scored on both engines
# with every equivalence check; abort on any mismatch, error or reviews-arm disagreement.
cat("\n== pre-dispatch check (one program per study, both engines)\n")
preflight <- function(s) {
  g <- study_grid(s)
  i <- if (s %in% c("2c", "rv2c")) nrow(g) else which.max((g$late_freq == 3L) + (g$scope == "expand") + (g$overlap > 0))
  assign(".Random.seed", task_seeds(s, i, PREFLIGHT_OFFSET)$eval, envir = globalenv())
  cell <- as.list(g[i, ])
  if (s == "2c") {
    x <- score_revision(gen_revision(cell))
    if (!all(is.finite(x))) stop("non-finite 2c statistics")
    return(sprintf("2c cell %d: %d statistics, all finite", i, length(x)))
  }
  if (s == "rv2c") {
    pr <- suppressWarnings(score_revision_reviews(gen_revision(cell), 20L, 1L))
    if (inherits(pr, "qtp_progress_error"))
      stop("reviews arm (rv2c): ", pr, " - the arm cannot run on this build; report it under rule R0 of SUPPLEMENT-REVIEWS-ARM.md (the core run is unaffected)")
    if (!(pr$check <= 1e-9))
      stop(sprintf("qtp_progress()' conditional gain test differs from its direct recomputation by %.3g", pr$check))
    return(sprintf("rv2c cell %d: qtp_progress() ran; conditional test = direct recomputation (max diff %.1g)", i, pr$check))
  }
  if (s == "rv2b") {
    # the cell above (benchmarks), a theory scenario (P1) and an accommodation scenario (D2)
    cells <- c(i, match(c("P1", "D2"), g$scenario))
    msg <- character()
    for (ci in cells) {
      assign(".Random.seed", task_seeds(s, ci, PREFLIGHT_OFFSET)$eval, envir = globalenv())
      p <- generate_program(as.list(g[ci, ]))
      fb <- suppressWarnings(fit_program(study_rows(p)[STUDY_COLS], "package", "later")$rows)
      r <- suppressWarnings(score_reviews(p, fb, 20L, 1L))
      ag <- r$agreement
      if (length(bad <- reviews_failures(ag)))
        stop(sprintf(paste("reviews arm invariant(s) failed in cell %d: %s (reference %.3g, brute force %.3g, theory %.3g,",
                           "NA mismatches %d/%d, fallback-only %d, status outside window %d, missing %d, extra %d, anchor %d)"),
                     ci, paste(bad, collapse = ", "), ag[["rv_ref_maxdiff"]], ag[["rv_bf_maxdiff"]], ag[["rv_theory_maxdiff"]],
                     as.integer(ag[["rv_ref_na_mismatch"]]), as.integer(ag[["rv_bf_na_mismatch"]]),
                     as.integer(ag[["rv_fallback_only"]]), as.integer(ag[["rv_status_bad"]]), as.integer(ag[["rv_status_missing"]]),
                     as.integer(ag[["rv_status_extra"]]), as.integer(ag[["rv_anchor_mismatch"]])))
      if (inherits(r$progress, "qtp_progress_error"))
        stop("qtp_progress() failed: ", r$progress, " - the reviews arm cannot run on this build; report it under rule R0 of SUPPLEMENT-REVIEWS-ARM.md (the core run is unaffected)")
      msg <- c(msg, sprintf("cell %d (%s): %d shared rows, %d theory, %d reviews-only; max diff %.1g",
                            ci, g$scenario[ci], ag[["rv_both"]], ag[["rv_theory_rows"]], ag[["rv_reviews_only"]],
                            max(ag[c("rv_ref_maxdiff", "rv_bf_maxdiff", "rv_theory_maxdiff")])))
    }
    return(paste0("rv2b invariants hold: ", paste(msg, collapse = "; ")))
  }
  p <- generate_program(cell)
  a <- suppressWarnings(score_program(p, "package", check = TRUE))
  f <- score_program(p, "fast")
  if (!identical(names(a), names(f)) || !identical(is.na(a), is.na(f))) stop("feature names or NA patterns differ")
  d <- max(abs(a - f), na.rm = TRUE)
  if (d > 1e-9) stop(sprintf("fast and package paths differ by %.3g (feature %s)", d, names(a)[which.max(abs(a - f))]))
  sprintf("%s cell %d (%s): %d features, max |package - fast| = %.1g, NA patterns identical", s, i, cell$scenario,
          length(a), d)
}
for (s in studies) {
  r <- tryCatch(preflight(s), error = function(e) e)
  if (inherits(r, "error")) die("pre-dispatch check failed for study", s, ":", conditionMessage(r))
  cat(" ", r, "\n")
}

# ------------------------------------------------------------------ manifest
dir.create(out, showWarnings = FALSE, recursive = TRUE)
if (file.access(out, 2L) != 0L) die("cannot write to", out)
cells_of <- function(s) {
  all <- study_grid(s)$cell
  if (!is.null(cfg$cells[[s]])) intersect(all, cfg$cells[[s]]) else all
}
mf <- file.path(out, "run-manifest.rds")
key <- list(config = cfg, seed_offset = offset, ns_fingerprint = prov$ns_fingerprint, git_sha = prov$git_sha,
            src_md5 = prov$src_md5, ext_md5 = prov$ext_md5)
if (file.exists(mf)) {
  man <- readRDS(mf)
  same <- vapply(names(key), function(k) identical(man$key[[k]], key[[k]]), TRUE)
  if (!all(same)) die("--out", out, "holds a run with a different", paste(names(key)[!same], collapse = ", "),
                      ". Use a new --out folder (cells from different builds or configurations must not mix).")
} else {
  man <- list(key = key, provenance = prov, created = format(Sys.time(), tz = "UTC", usetz = TRUE), cells = list())
}
for (s in studies) man$cells[[s]] <- cells_of(s)
saveRDS(man, mf)
writeLines(capture.output(str(man, max.level = 3)), file.path(out, "run-manifest.txt"))

# ------------------------------------------------------------------ tasks
cells_arg <- opt("cells")
header <- list(config = cfg$name, cfg = cfg, seed_offset = offset, provenance = prov, workers = workers)
tasks <- list()
for (s in studies) {
  g <- study_grid(s)
  keep <- cells_of(s)
  if (!is.na(cells_arg)) keep <- intersect(keep, eval(parse(text = cells_arg)))
  sz <- cfg$sizes[[s]]
  for (i in keep) {
    file <- file.path(out, s, sprintf("cell_%04d.rds", i))
    if (file.exists(file)) next  # resumable: finished cells are skipped
    tasks[[length(tasks) + 1L]] <- list(study = s, cell = as.list(g[i, ]), seeds = task_seeds(s, i, offset),
      file = file, progress = file.path(out, "progress.log"),
      B_eval = as.integer(sz[["B_eval"]]), B_cal = as.integer(sz[["B_cal"]]), pkg = as.integer(sz[["pkg"]]),
      draws = as.integer(cfg$reviews_draws), header = header)
  }
}
n_prog <- sum(vapply(tasks, function(t) t$B_eval + t$B_cal, 1))
cat(sprintf("\n== %d cells to run (%d programs or replicates) with %d workers\n", length(tasks), n_prog, workers))
status <- NULL
if (length(tasks)) {
  # Large cells first so the last minutes are not spent on one slow cell.
  size <- vapply(tasks, function(t) (t$B_eval + t$B_cal + 8 * t$pkg) *
                   (1 + isTRUE(t$cell$late_freq == 3L) + isTRUE(t$cell$scope == "expand")) *
                   (if (t$study %in% c("2c", "rv2c")) t$cell$relations * t$cell$mas / 40 else 1) *
                   (if (startsWith(t$study, "rv")) 20 else 1), 1)
  tasks <- tasks[order(-size)]
  for (s in unique(vapply(tasks, `[[`, "", "study"))) dir.create(file.path(out, s), showWarnings = FALSE)
  unlink(file.path(out, "progress.log.lock"), recursive = TRUE)  # stale lock of an interrupted run
  cat(format(Sys.time(), "%H:%M:%S"), "started; each finished cell is logged in", file.path(out, "progress.log"), "\n")
  workers <- min(workers, length(tasks))
  cl <- parallel::makePSOCKcluster(workers)
  status <- tryCatch({
    fp <- unlist(parallel::clusterCall(cl, worker_init, here, lib, EXT_FILES))
    if (!all(fp == prov$ns_fingerprint)) stop("a worker loaded a different qtpR build than run.R")
    do.call(rbind, parallel::parLapplyLB(cl, tasks, run_cell_safe, chunk.size = 1L))
  }, finally = parallel::stopCluster(cl))
  stamp <- format(Sys.time(), "%Y%m%d-%H%M%S")
  utils::write.csv(status, file.path(out, paste0("run-log-", stamp, ".csv")), row.names = FALSE)
}
writeLines(capture.output(sessionInfo()), file.path(out, "sessionInfo.txt"))
el <- (proc.time()[[3]] - t_run) / 60
if (!is.null(status)) {
  ok <- status$ok
  cat(sprintf("\n%d of %d cells finished in %.1f min; %d warnings counted (see the cell files); max |package - fast| = %.2g\n",
              sum(ok), nrow(status), el, sum(status$warnings, na.rm = TRUE), max(c(0, status$eq_maxdiff), na.rm = TRUE)))
  bad_eq <- ok & !is.na(status$eq_maxdiff) & (status$eq_maxdiff > 1e-9 | status$eq_na_identical %in% FALSE)
  if (any(bad_eq)) cat("ENGINE MISMATCH in", sum(bad_eq), "cells: report.R will refuse them\n")
  if (any(!ok)) {
    cat("FAILED cells:\n")
    print(status[!ok, c("study", "cell", "error")], row.names = FALSE)
    cat("Fix the cause, then repeat the same command: finished cells are kept.\n")
    quit(save = "no", status = 1L)
  }
  if (any(bad_eq)) quit(save = "no", status = 1L)
} else cat("\nNothing to run: every cell file exists in", out, "\n")
cat("done:", out, "\n")
