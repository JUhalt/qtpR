# SCO-016: freeze the design before the full run (protocol.md, section 10).
#
#   Rscript freeze.R --repo=<path to the package source> [--renew]
#
# It writes FREEZE.txt next to this file: the design version, the block size and the cap, the
# md5 sums of protocol.md, run.R, verdict.R and crosscheck.R, the fingerprint of the package
# code under <repo>/R (the same fingerprint that run.R records), the package version and the
# git commit. run.R refuses a full run, and verdict.R refuses a verdict, when a file or the
# package code differs from FREEZE.txt. The content of FREEZE.txt has to be recorded outside
# this folder (in the repository or the decision register) BEFORE the full run: that record,
# not the file, shows later that the rule was not changed after the run.
# It reads the repository only (DESCRIPTION, R/*.R, read-only git commands) and writes only
# FREEZE.txt. An existing FREEZE.txt is replaced only with --renew.
args <- commandArgs(TRUE)
opt <- function(name) { hit <- grep(paste0("^--", name, "="), args, value = TRUE); if (length(hit)) sub(paste0("^--", name, "="), "", hit[1]) else NA_character_ }
repo <- opt("repo")
if (is.na(repo)) stop("usage: Rscript freeze.R --repo=<package source> [--renew]", call. = FALSE)
repo <- normalizePath(repo, winslash = "/", mustWork = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]), winslash = "/"))
SCO016_SOURCE_ONLY <- TRUE
source(file.path(here, "run.R"))
out <- file.path(here, "FREEZE.txt")
if (file.exists(out) && !"--renew" %in% args)
  stop("FREEZE.txt exists. Use --renew to replace it; a renewed freeze has to be recorded again before the run.", call. = FALSE)
git <- git_state(repo)
files <- c(protocol_md5 = "protocol.md", run_md5 = "run.R", verdict_md5 = "verdict.R", crosscheck_md5 = "crosscheck.R")
stopifnot(all(file.exists(file.path(here, files))))
lines <- c(
  "SCO-016 freeze of the simulation test (protocol.md, section 10)",
  paste0("frozen: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
  paste0("design: ", DESIGN_VERSION),
  paste0("base_seed_full: ", BASE_SEED[["full"]]),
  paste0("block_size_full: ", BLOCK[["full"]]),
  paste0("max_blocks_full: ", MAX_BLOCKS[["full"]]),
  paste0(names(files), ": ", vapply(file.path(here, files), md5_file, "")),
  paste0("package_version: ", unname(read.dcf(file.path(repo, "DESCRIPTION"))[1, "Version"])),
  paste0("package_commit: ", git$commit, if (isTRUE(git$dirty)) " (uncommitted changes under R/)" else ""),
  paste0("package_r_md5: ", package_fingerprint(repo, tempdir())))
writeLines(lines, out)
cat(lines, sep = "\n")
cat("\nwrote", out, "\nRecord these lines in the repository or the decision register before the full run.\n")
