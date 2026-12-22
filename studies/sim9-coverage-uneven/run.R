# sim9-coverage-uneven: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim9-coverage-uneven/run.R SIM8OUT OUT [workers]
# SIM8OUT is the output folder of sim8's full run (for the gate). Writes OUT/programs.csv and OUT/verdict.txt.
args <- commandArgs(TRUE); sim8 <- args[1]; dest <- args[2]; cores <- if (length(args) > 2) as.integer(args[3]) else 4L
stopifnot(file.exists(file.path(sim8, "cells.csv")), !is.na(dest)); dir.create(dest, showWarnings = FALSE, recursive = TRUE)
one <- function(programs) {                                  # runs in a worker: sim8's own functions and layout
  scratch <- tempfile(); dir.create(scratch)
  commandArgs <- function(...) c("full", scratch, "1")
  code <- readLines("studies/sim8-check-severity/run.R")
  assign("commandArgs", commandArgs, globalenv())
  eval(parse(text = code[seq_len(grep("^# ---- run ---", code) - 1L)]), globalenv())
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  L <- make_layout(layouts[layouts$layout == "uneven-se", ])
  checks <- c("coverage_narrow", "coverage_wide", "ref_coverage_narrow", "ref_coverage_wide")
  do.call(rbind, lapply(programs, function(p) {
    w <- tryCatch({
      f <- qtp_check(refit(L, simulate(L, "none", p)), checks = "calibration", B = 0)$flags
      checks %in% f$check[f$severity %in% c("warning", "serious")]
    }, error = function(e) NA)
    data.frame(program = p, t(stats::setNames(rep_len(w, 4L), checks)))
  }))
}
all <- c(1:500, 10001:16000)
cl <- parallel::makePSOCKcluster(cores)
parallel::clusterCall(cl, function(d) { setwd(d); NULL }, getwd())
x <- do.call(rbind, parallel::parLapplyLB(cl, split(all, ceiling(seq_along(all) / 250)), one, chunk.size = 1L))
parallel::stopCluster(cl)
x <- x[order(x$program), ]; stopifnot(identical(as.integer(x$program), as.integer(all)))
utils::write.csv(x, file.path(dest, "programs.csv"), row.names = FALSE)

sink(file.path(dest, "verdict.txt"), split = TRUE)
cells <- utils::read.csv(file.path(sim8, "cells.csv")); cell <- cells$cell[cells$role == "null" & cells$layout == "uneven-se"]
files <- list.files(file.path(sim8, "chunks"), sprintf("^cell%02d-.*csv$", cell), full.names = TRUE)
old <- do.call(rbind, lapply(files, utils::read.csv)); old <- old[order(old$program), ][1:500, ]
again <- x[x$program <= 500, ]; to <- c(coverage_narrow = "cov_narrow", coverage_wide = "cov_wide", ref_coverage_narrow = "ref_narrow", ref_coverage_wide = "ref_wide")
gate <- all(vapply(names(to), function(k) identical(as.logical(again[[k]]), as.logical(old[[to[[k]]]])), NA))
cat("Gate, programs 1 to 500 as in sim8:", if (gate) "passed" else "FAILED: the run is void", "\n\n")
new <- x[x$program > 500, ]; cat(nrow(new), "new programs,", sum(is.na(new$coverage_narrow)), "stopped with an error\n")
for (k in names(to)) {
  w <- new[[k]]; w[is.na(w)] <- TRUE; p <- mean(w); se <- sqrt(p * (1 - p) / length(w))
  record <- if (p + 2 * se <= .05) "passes" else if (p - 2 * se > .05) "fails" else "unresolved"
  cat(sprintf("%-20s share %.4f, SE %.4f: %s\n", k, p, se, if (grepl("narrow", k)) record else "reported only"))
}
sink()
if (!gate) quit(status = 2)
