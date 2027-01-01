# sim23-coverage-sheet: the part of sim7-coverage-release that depends on the bundled sheet, for the present sheet.
#
#   Rscript --vanilla studies/sim23-coverage-sheet/run.R --mode=pins
#   Rscript --vanilla studies/sim23-coverage-sheet/run.R --mode=run     --out=<folder> --cores=8
#   Rscript --vanilla studies/sim23-coverage-sheet/run.R --mode=verdict --out=<folder> --old=<cells.csv of the sim7 full run>
#
# It contains no method of its own. It reads the frozen run.R and verdict.R of sim7, replaces the values
# listed in `pins` below (each must occur exactly as often as stated), writes the two copies to
# <folder>/code and runs them. `run` computes cells 2926 to 3044. `verdict` joins them to cells 1 to 2925
# of sim7 and applies the rule of sim7. See protocol.md.

args <- commandArgs(TRUE)
arg <- function(name, default = NA_character_) {
  h <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(h)) sub("^--[a-z]+=", "", h[1L]) else default
}
mode <- match.arg(arg("mode"), c("pins", "run", "verdict")); cores <- as.integer(arg("cores", "1"))
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), winslash = "/"))
repo <- normalizePath(file.path(here, "..", ".."), winslash = "/")
sim7 <- file.path(repo, "studies", "sim7-coverage-release")
out <- arg("out", if (mode == "pins") tempfile("sim23-") else NA_character_)
if (is.na(out)) stop("--out is missing", call. = FALSE)
dir.create(file.path(out, "code"), recursive = TRUE, showWarnings = FALSE)
out <- normalizePath(out, winslash = "/")
rscript <- file.path(R.home("bin"), "Rscript")
md5 <- function(f) unname(tools::md5sum(f))

SHEET_CELLS <- 2926:3044                                          # layouts tpbsizes, tpb_commitment, tpb_reference
SIM7_CELLS <- "0312b3ac5fd094f97af4d6412ab75a09"                  # cells.csv of the sim7 full run
SIM7_COMMIT <- "8928387"                                          # the commit of that run
OLD_SHEET <- "7b26e1ad2c1bf1606216d6fd38805517"; OLD_PKG <- "24290368ebc596cc54d53ed6ef371a7e"

## ---- the values of the present sheet, printed by --mode=pins
SHEET <- "94be68bc5b42324cbd7b5469c9ea28d3"                       # inst/extdata/tpb.csv
PKG <- "42b4c6ca7d0abf4e45ac7af9cc32e4b1"                         # package stamp
SIZES <- "c(SN_to_Int = 37L, Att_to_Int = 36L, PBC_to_Int = 35L, Int_to_Beh = 34L, PBC_to_Beh = 22L,
                 Att_to_Beh = 20L, SN_to_Beh = 20L, Att_to_PBC = 16L, Att_to_SN = 16L, SN_to_PBC = 16L,
                 DescNorm_to_Int = 5L, PastBeh_to_Beh = 5L, PastBeh_to_Int = 5L, SE_to_Beh = 5L%s)"

## ---- what is replaced: old text, new text, how often the old text occurs
run_pins <- list(
  list("tpb_tested = c(Att_to_Int = 35L, SN_to_Int = 35L, PBC_to_Int = 33L, Int_to_Beh = 31L, PBC_to_Beh = 19L,
                 SN_to_Beh = 16L, Att_to_Beh = 15L, Att_to_PBC = 13L, Att_to_SN = 12L, SN_to_PBC = 12L,
                 DescNorm_to_Int = 5L, SE_to_Beh = 5L)", paste0("tpb_tested = ", sprintf(SIZES, ", SE_to_Int = 5L")), 1L),
  list("tpb_ref_tested = c(SN_to_Int = 35L, Att_to_Int = 34L, PBC_to_Int = 33L, Int_to_Beh = 31L, PBC_to_Beh = 19L,
                     SN_to_Beh = 16L, Att_to_Beh = 15L, Att_to_PBC = 13L, Att_to_SN = 12L, SN_to_PBC = 12L,
                     DescNorm_to_Int = 5L, SE_to_Beh = 5L)", paste0("tpb_ref_tested = ", sprintf(SIZES, "")), 1L),
  list("tpb_commitment = 267L, tpb_reference = 266L", "tpb_commitment = 323L, tpb_reference = 322L", 1L),
  list("tpb_commitment = 35L, tpb_reference = 35L", "tpb_commitment = 46L, tpb_reference = 46L", 1L),
  list(OLD_SHEET, SHEET, 1L), list(OLD_PKG, PKG, 1L))
blind <- "c(\"narrow: tpbsizes G=20 r2=0.8\", \"narrow: tpbsizes G=50 r2=0.8\""
verdict_pins <- list(
  list("G_TPB <- 12L ", "G_TPB <- c(tpb_commitment = 15L, tpb_reference = 14L) ", 1L),       # the layouts differ now
  list("g4$layout, NA, G_TPB, NA,", "g4$layout, NA, G_TPB[g4$layout], NA,", 1L),
  list("sim$layout), G_TPB, sim$G)", "sim$layout), G_TPB[sim$layout], sim$G)", 1L),
  list("as.integer(tpm$n_alt_groups[i]), G_TPB,", "as.integer(tpm$n_alt_groups[i]), G_TPB[[tpm$layout[i]]],", 1L),
  list("L, G_TPB, fmt(", "L, G_TPB[[L]], fmt(", 1L),
  list("over the %d tested groups under the null (exact): narrow / wide\\n\", G_TPB)", "over the %s tested groups under the null (exact): narrow / wide\\n\", paste(G_TPB, collapse = \" and \"))", 1L),
  list("all %d relations miscalibrated (exact)\\n\", G_TPB)", "all %s relations miscalibrated (exact)\\n\", paste(G_TPB, collapse = \" and \"))", 1L),
  # two code stamps: that of sim7 for the cells that do not depend on the sheet, and that of this run
  list("length(unique(d$stamp)) == 1L", "length(unique(d$stamp[1:2925])) == 1L && length(unique(d$stamp[2926:3044])) == 1L", 1L),
  list("cat(\"code stamp of every cell: \", d$stamp[1L]", "cat(\"code stamp of cells 1-2925: \", d$stamp[1L], \"\\ncode stamp of cells 2926-3044: \", d$stamp[3044L]", 1L),
  list("fixed = TRUE))\n    \" (the run.R of the stamp)\"", "fixed = TRUE) || grepl(paste0(\"run:\", m_run), d$stamp[3044L], fixed = TRUE))\n    \" (the run.R of the stamp)\"", 1L),
  list("pkg_part <- sub(\"^.* pkg:\", \"\", d$stamp[1L])", "pkg_part <- sub(\"^.* pkg:\", \"\", d$stamp[3044L])", 1L),
  # the blind list that is compared is that of sim7, which is the one in ?qtp_check
  list(paste0(blind, ")"), paste0(blind, ", \"wide: tpbsizes G=50 r2=0.8\")"), 2L),
  list(OLD_SHEET, SHEET, 2L), list(OLD_PKG, PKG, 1L))

copy_with <- function(from, to, pins) {
  text <- paste(readLines(from, warn = FALSE), collapse = "\n")
  for (p in pins) {
    hits <- gregexpr(p[[1L]], text, fixed = TRUE)[[1L]]
    if (sum(hits > 0L) != p[[3L]]) stop("expected ", p[[3L]], " time(s) in ", basename(from), ", found ", sum(hits > 0L), ": ", substr(p[[1L]], 1L, 70L), call. = FALSE)
    text <- gsub(p[[1L]], p[[2L]], text, fixed = TRUE)
  }
  con <- file(to, "wb"); on.exit(close(con)); writeLines(text, con, sep = "\n")
}
run_copy <- file.path(out, "code", "run.R"); verdict_copy <- file.path(out, "code", "verdict.R")
copy_with(file.path(sim7, "run.R"), run_copy, run_pins)
copy_with(file.path(sim7, "verdict.R"), verdict_copy, verdict_pins)
call_script <- function(script, ...) system2(rscript, c("--vanilla", shQuote(script), vapply(list(...), shQuote, "")))

if (mode == "pins") quit(save = "no", status = call_script(run_copy, paste0("--repo=", repo), "--mode=pins"))
if (mode == "run") quit(save = "no", status = call_script(run_copy, paste0("--repo=", repo), paste0("--out=", out), "--mode=full",
                                                          paste0("--cores=", cores), paste0("--only=", paste(SHEET_CELLS, collapse = ","))))

## ---- verdict. Cells 1-2925 of sim7 stand for the present code only if the functions behind them are the same.
functions_of <- function(lines) {
  env <- new.env()
  for (x in parse(text = lines, keep.source = FALSE)) if (is.call(x) && identical(x[[1L]], as.name("<-")) && is.name(x[[2L]])) assign(as.character(x[[2L]]), x[[3L]], env)
  as.list(env)
}
old_code <- functions_of(system2("git", c("-C", shQuote(repo), "show", paste0(SIM7_COMMIT, ":R/check.R")), stdout = TRUE))
new_code <- functions_of(readLines(file.path(repo, "R", "check.R"), encoding = "UTF-8", warn = FALSE))
run_text <- unlist(lapply(parse(file.path(sim7, "run.R"), keep.source = FALSE), all.names))
used <- intersect(grep("^chk_", unique(run_text), value = TRUE), names(new_code))
repeat {                                                          # and everything that these functions call
  more <- union(used, intersect(unlist(lapply(new_code[used], all.names)), names(new_code)))
  if (length(more) == length(used)) break
  used <- more
}
same <- vapply(used, function(f) identical(old_code[[f]], new_code[[f]]), NA)
cat("Functions of R/check.R behind the cells of sim7: ", paste(sort(used), collapse = ", "), "\n", sep = "")
cat("Changed since the run of sim7 (commit ", SIM7_COMMIT, "): ", if (all(same)) "none" else paste(used[!same], collapse = ", "), "\n\n", sep = "")
if (!all(same)) stop("the cells of sim7 do not stand for the present code: no verdict", call. = FALSE)

old <- arg("old")
if (is.na(old) || !identical(md5(old), SIM7_CELLS)) stop("--old must be the cells.csv of the sim7 full run (md5 ", SIM7_CELLS, ")", call. = FALSE)
lib <- new.env(); sys.source(run_copy, lib)                       # its writer and its column names; nothing is run
files <- lib$cell_file(out, SHEET_CELLS)
if (!all(file.exists(files))) stop(sum(!file.exists(files)), " cells are not computed yet", call. = FALSE)
new_rows <- do.call(rbind, lapply(files, readRDS))
stopifnot(identical(as.integer(new_rows$cell), SHEET_CELLS), all(new_rows$mode == "full"), length(unique(new_rows$stamp)) == 1L)
new_rows <- new_rows[lib$all_columns(lib$K)]
lib$write_csv_atomic(new_rows, file.path(out, "cells-sheet.csv"))
old_lines <- readLines(old); new_lines <- readLines(file.path(out, "cells-sheet.csv"))
stopifnot(length(old_lines) == 3045L, identical(old_lines[1L], new_lines[1L]))
joined <- c(old_lines[1:2926], new_lines[-1L])                    # the header, cells 1-2925, cells 2926-3044
con <- file(file.path(out, "cells.csv"), "wb"); writeLines(joined, con, sep = "\n"); close(con)
quit(save = "no", status = call_script(verdict_copy, paste0("--out=", out)))
