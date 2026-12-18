# One cell of the design, run on a worker. The worker writes its own cell file (atomically:
# .tmp, then rename, checked and retried) and returns a small status record to run.R.

EXT_FILES <- c("design.R", "generators.R", "engine-fast.R", "metrics.R", "rules.R", "reviews.R",
               "provenance.R", "cell.R")
STUDY_COLS <- c("source_id", "relation", "year", "estimate", "se", "delta", "delta_se", "anchor_year",
                "anchor_type", "anchor_id")

# Called once per worker: load the pinned qtpR build and the extension code.
worker_init <- function(here, lib, files) {
  if (is.na(lib)) suppressPackageStartupMessages(library(qtpR)) else
    suppressPackageStartupMessages(library(qtpR, lib.loc = lib))
  for (f in files) sys.source(file.path(here, "R", f), envir = globalenv())
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  ns_fingerprint()
}

# Warning messages of qtp() list issue counts; strip the numbers to tabulate categories.
warning_category <- function(msg) {
  lines <- trimws(strsplit(msg, "\n", fixed = TRUE)[[1]])
  items <- lines[startsWith(lines, "*")]
  if (!length(items)) items <- lines[1]
  gsub("[0-9]+", "N", items)
}

save_atomic <- function(obj, file, tries = 5L) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  tmp <- paste0(file, ".tmp")
  saveRDS(obj, tmp)
  for (i in seq_len(tries)) {
    if (file.exists(file)) unlink(file)
    if (isTRUE(file.rename(tmp, file)) && file.exists(file) && !file.exists(tmp)) return(TRUE)
    Sys.sleep(i)
  }
  # last resort: copy, then verify that the copy reads back
  if (file.exists(tmp) && isTRUE(file.copy(tmp, file, overwrite = TRUE))) {
    chk <- tryCatch(readRDS(file), error = function(e) NULL)
    if (!is.null(chk)) { unlink(tmp); return(TRUE) }
  }
  stop("could not write ", file, " (rename and copy failed)")
}

# task: list(study, cell, seeds, file, progress, B_eval, B_cal, pkg, draws, header)
run_cell <- function(task) {
  t_start <- proc.time()[[3]]
  cell <- task$cell
  warn <- new.env(); warn$n <- 0L; warn$cat <- character()
  timing <- c(fast = 0, package_check = 0, package = 0, reviews = 0)
  tick <- function(what, expr) { t0 <- proc.time()[[3]]; v <- expr; timing[[what]] <<- timing[[what]] + proc.time()[[3]] - t0; v }
  body <- function() {
    assign(".Random.seed", task$seeds$eval, envir = globalenv())
    if (task$study == "2c")
      return(list(eval = tick("fast", t(replicate(task$B_eval, score_revision(gen_revision(cell)))))))
    if (task$study == "rv2c") {
      # the first B_eval replicates of the 2c cell (gen_revision draws all randomness)
      R <- lapply(seq_len(task$B_eval), function(b) {
        x <- gen_revision(cell)
        rs <- get(".Random.seed", envir = globalenv())
        v <- tick("reviews", score_revision_reviews(x, task$draws, seed = b))
        assign(".Random.seed", rs, envir = globalenv())
        v
      })
      return(list(reviews = R))
    }
    if (task$study == "rv2b") {
      # the first B_eval evaluation programs of the 2b cell (scoring consumes no randomness)
      R <- lapply(seq_len(task$B_eval), function(b) {
        p <- generate_program(cell)
        rs <- get(".Random.seed", envir = globalenv())
        fb <- tick("reviews", fit_program(study_rows(p)[STUDY_COLS], "package", "later")$rows)
        v <- tick("reviews", score_reviews(p, fb, task$draws, seed = b))
        assign(".Random.seed", rs, envir = globalenv())
        v
      })
      ag <- do.call(rbind, lapply(R, `[[`, "agreement"))
      return(list(agreement = ag, progress = lapply(R, `[[`, "progress")))
    }
    draw <- function(seed, B, pkg = 0L) {
      assign(".Random.seed", seed, envir = globalenv())
      X <- vector("list", B); P <- vector("list", min(B, pkg))
      diff <- 0; na_ok <- TRUE
      for (b in seq_len(B)) {
        p <- tick("fast", generate_program(cell))
        X[[b]] <- f <- tick("fast", score_program(p, "fast"))
        if (b <= pkg) {
          P[[b]] <- a <- tick(if (b == 1L) "package_check" else "package", score_program(p, "package", check = (b == 1L)))
          na_ok <- na_ok && identical(names(a), names(f)) && identical(is.na(a), is.na(f))
          diff <- max(diff, abs(a - f), na.rm = TRUE)
        }
      }
      list(X = do.call(rbind, X), P = if (pkg > 0L) do.call(rbind, P), diff = diff, na_ok = na_ok)
    }
    ev <- draw(task$seeds$eval, task$B_eval, task$pkg)
    ca <- if (task$B_cal > 0L) draw(task$seeds$cal, task$B_cal) else NULL
    list(eval = ev$X, package = ev$P, cal = ca$X, eq_maxdiff = ev$diff, eq_na_identical = ev$na_ok)
  }
  res <- withCallingHandlers(body(), warning = function(w) {
    warn$n <- warn$n + 1L
    warn$cat <- c(warn$cat, warning_category(conditionMessage(w)))
    invokeRestart("muffleWarning")
  })
  out <- c(task$header,
           list(study = task$study, cell = cell, seeds = task$seeds,
                B_eval = task$B_eval, B_cal = task$B_cal, pkg = task$pkg),
           res,
           list(warnings = warn$n, warning_categories = c(table(warn$cat)),
                timing = timing, seconds = proc.time()[[3]] - t_start,
                worker_fingerprint = ns_fingerprint(), finished = format(Sys.time(), tz = "UTC", usetz = TRUE)))
  if (!identical(out$worker_fingerprint, task$header$provenance$ns_fingerprint))
    stop("the qtpR build on this worker differs from the one checked by run.R")
  save_atomic(out, task$file)
  out
}

# Worker entry point: never throws; returns a status row and appends a line to progress.log.
run_cell_safe <- function(task) {
  r <- tryCatch(run_cell(task), error = function(e) e)
  ok <- !inherits(r, "error")
  st <- data.frame(study = task$study, cell = task$cell$cell, ok = ok,
                   error = if (ok) "" else conditionMessage(r),
                   seconds = if (ok) r$seconds else NA_real_,
                   warnings = if (ok) r$warnings else NA_integer_,
                   eq_maxdiff = if (ok && !is.null(r$eq_maxdiff)) r$eq_maxdiff else NA_real_,
                   eq_na_identical = if (ok && !is.null(r$eq_na_identical)) r$eq_na_identical else NA,
                   stringsAsFactors = FALSE)
  line <- sprintf("%s %s cell %d %s %.1fs\n", format(Sys.time(), "%H:%M:%S"), task$study, task$cell$cell,
                  if (ok) "ok" else paste("ERROR:", st$error), if (ok) r$seconds else NA_real_)
  # Workers append concurrently, and concurrent appends on Windows can overwrite each other.
  # A lock directory (dir.create is atomic) serializes them; after 3 s without the lock the
  # line is written anyway. The log is informational: run.R counts cells from the returned rows.
  lock <- paste0(task$progress, ".lock")
  got <- FALSE
  for (i in 1:300) { if (dir.create(lock, showWarnings = FALSE)) { got <- TRUE; break }; Sys.sleep(.01) }
  for (i in 1:10) {
    done <- tryCatch({ cat(line, file = task$progress, append = TRUE); TRUE },
                     error = function(e) FALSE, warning = function(w) FALSE)
    if (done) break
    Sys.sleep(.02 * i)
  }
  unlink(lock, recursive = TRUE)  # also clears a stale lock left by a killed worker
  st
}
