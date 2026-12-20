# Values for the rule-5 rerun, read with the frozen code (RULINGS.md N1, option b).
package_md5 <- function(repo) {   # copied from CHA-044/run.R lines 785-792
  under <- function(d) if (dir.exists(file.path(repo, d)))
    file.path(d, sort(list.files(file.path(repo, d), recursive = TRUE), method = "radix")) else character()
  rel <- c("DESCRIPTION", "NAMESPACE", under("R"), under("data"), "inst/extdata/tpb.csv")
  f <- file.path(repo, rel)
  paste(unname(tools::md5sum(f)), rel)
}
stamp <- function(repo) { t <- tempfile(); writeLines(package_md5(repo), t); unname(tools::md5sum(t)) }
cat("stamp frozen copy:", stamp("C:/qtpR-sim/freeze/sim3-2026-12-18/pkg"), "(pinned a5c0bfccb4679c5994df2e8ec30d7f81)\n")
repo <- "C:/qtpR-sim/work/2026-12-20/rule5/pkg"
cat("stamp rerun copy: ", stamp(repo), "\n")
suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
path <- system.file("extdata", "tpb.csv", package = "qtpR")
cat("sheet:", path, unname(tools::md5sum(path)), "\n")
fit0 <- suppressWarnings(qtp(qtp_read(path), commitment = "provided"))
d0 <- fit0$rows
sc0 <- d0$included & !is.na(d0$crps)
sk0 <- sc0 & !is.na(d0$skill_log) & !is.na(d0$skill_crps)
cat("tpb_scored:", sum(sc0), " tpb_skill:", sum(sk0), "\n")
