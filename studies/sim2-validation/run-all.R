# One-command runner for the validation simulation (see README.md).
#
# Rscript --vanilla run-all.R --stage dev  [--lib LIB] [--pkg-src SRC] [--out-root DIR] [--workers N]
#     check (tests + a few cells) -> report, then smoke (every cell, few programs) -> report
# Rscript --vanilla run-all.R --stage full [--lib LIB] [--pkg-src SRC] [--out-root DIR] [--workers N]
#     [--study rv2b,rv2c --reviews yes]   (passed to run.R; the supplementary reviews run)
#     the confirmatory run (only after the amendment is frozen) -> report
#
# Output folders: <out-root>/check, <out-root>/smoke, <out-root>/full (default out-root: a local,
# non-synced folder; see run.R). Stops at the first failing step with its exit status.

args <- commandArgs(TRUE)
opt <- function(name, default = NA) { i <- match(paste0("--", name), args); if (is.na(i)) default else args[i + 1L] }
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
here <- normalizePath(dirname(script), winslash = "/")
stage <- opt("stage")
if (!stage %in% c("dev", "full")) stop("--stage must be dev or full")
sys.source(file.path(here, "R", "provenance.R"), envir = environment())
root <- opt("out-root", dirname(default_out("x")))
rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
pass <- character()
for (o in c("lib", "pkg-src", "workers", "reviews", "study")) if (!is.na(v <- opt(o))) pass <- c(pass, paste0("--", o), shQuote(v))
for (f in c("allow-unpinned", "allow-synced-out")) if (paste0("--", f) %in% args) pass <- c(pass, paste0("--", f))
step <- function(file, a) {
  cat("\n######## Rscript", basename(file), paste(a, collapse = " "), "\n")
  st <- system2(rscript, c("--vanilla", shQuote(file.path(here, file)), a))
  if (!identical(as.integer(st), 0L)) { cat("\nstopped:", basename(file), "exited with status", st, "\n"); quit(save = "no", status = st) }
}
configs <- if (stage == "dev") c("check", "smoke") else "full"
for (cf in configs) {
  out <- file.path(root, cf)
  step("run.R", c("--config", cf, pass, "--out", shQuote(out)))
  step("report.R", c("--out", shQuote(out)))
}
cat("\nall steps finished; outputs in", root, "\n")
