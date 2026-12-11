# Apply the approved corrections in a corrections file to
# inst/extdata/tpb.csv. Run from the repository root.
#
#   Rscript tools/apply-tpb-corrections.R apply       apply rows marked "accept"
#   Rscript tools/apply-tpb-corrections.R preview     compare the summary with
#                                                     every proposal accepted
#   Rscript tools/apply-tpb-corrections.R preview C   the same for one group
#                                                     (the letter before the
#                                                     group name's first ".")
#
# The file is data-raw/tpb-corrections.csv (the first round, issue #8) unless
# --file= names another, such as data-raw/tpb-corrections-2.csv (the second
# round, from the re-extraction of 2026-12-11):
#
#   Rscript tools/apply-tpb-corrections.R preview --file=data-raw/tpb-corrections-2.csv
#
# Preview writes nothing and scores with the working tree (pkgload).
# Both modes check each old value, so a round runs only on the data it was
# written against: the first round on data before any correction (such as
# tools/prepare-data.R writes), the second on data after the first round.
# On other data they stop at the first changed cell.
#
# Every row of the corrections file must be marked "accept" or "reject"
# before anything is applied, and all changes to one data row must get the
# same decision. Each change is checked against the old value it replaces.
# Changes to labels and anchors are applied first. Then a corrected anchor
# row carries its new estimate into the `delta`, and its new SE into the
# `delta_se`, of every row whose commitment it supplies (same relation,
# `anchor_source` equal to its `source`, and the old value).
#
# After applying, in the same change:
# * regenerate the README numbers and figures (tools/readme-figures.R) and
#   the regression fixture (tools/make-regression-snapshot.R);
# * update the tests of the bundled data (for example the printed counts in
#   tests/testthat/test-program.R). Tests that reproduce the archived analysis
#   or the qtp_check() specification read tests/testthat/fixtures/
#   tpb-original.csv, the data before any correction, and need no change;
# * note that tools/prepare-data.R rebuilds tpb.csv from the original
#   analysis table and so undoes the corrections: rerun this script after it,
#   once per round and in order.

path <- file.path("inst", "extdata", "tpb.csv")
# Read every field as text so that the cells left alone are written back
# byte for byte (the file quotes every field).
tpb <- utils::read.csv(path, colClasses = "character", na.strings = "", encoding = "UTF-8")
args <- commandArgs(trailingOnly = TRUE)
file_arg <- grep("^--file=", args, value = TRUE)
corrections_path <- if (length(file_arg)) sub("^--file=", "", file_arg[1]) else
  file.path("data-raw", "tpb-corrections.csv")
args <- setdiff(args, file_arg)
cx <- utils::read.csv(corrections_path, na.strings = "",
                      encoding = "UTF-8", colClasses = c(row = "integer", old = "character",
                                                         new = "character"))
numeric_columns <- c("year", "estimate", "se", "delta", "delta_se", "anchor_year")

apply_corrections <- function(tpb, cx) {
  original_relation <- tpb$relation
  carried <- integer()
  num <- function(col) as.numeric(tpb[[col]])
  # Labels and anchors first, so that no carried value follows an anchor
  # that an accepted correction removes.
  cx <- cx[order(cx$column %in% c("estimate", "se")), , drop = FALSE]
  for (i in seq_len(nrow(cx))) {
    r <- cx$row[i]
    column <- cx$column[i]
    if (!identical(tpb$source_id[r], cx$source_id[i]) ||
        !identical(original_relation[r], cx$relation[i]))
      stop(cx$id[i], ": row ", r, " is not ", cx$source_id[i], " ", cx$relation[i], call. = FALSE)
    current <- tpb[[column]][r]
    same <- if (column %in% numeric_columns)
      isTRUE(abs(as.numeric(current) - as.numeric(cx$old[i])) <= 1e-5) else
      identical(current, cx$old[i])
    if (!same)
      stop(cx$id[i], ": ", column, " of row ", r, " is ", current, ", not ", cx$old[i], call. = FALSE)
    if (column %in% c("estimate", "se")) {
      target <- c(estimate = "delta", se = "delta_se")[[column]]
      hit <- which(tpb$anchor_source %in% tpb$source[r] & tpb$relation == tpb$relation[r] &
                   abs(num(target) - num(column)[r]) < 1e-9)
      tpb[[target]][hit] <- cx$new[i]
      carried <- union(carried, setdiff(hit, r))
    }
    tpb[[column]][r] <- cx$new[i]
  }
  attr(tpb, "carried") <- carried
  tpb
}

headline <- function(d) {
  for (col in numeric_columns) d[[col]] <- as.numeric(d[[col]])
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  s <- summary(fit)
  round(c(scored = s$accuracy_n, mean_crps = s$mean_crps, coverage_95 = s$coverage_95,
          mean_z = s$mean_z, mean_z2 = s$mean_z2, skill_crps = s$skill_crps,
          skill_log = s$skill_log, signed_total = s$signed_total), 3)
}

if (!length(args) || !args[1] %in% c("preview", "apply"))
  stop("Use 'apply', or 'preview' with an optional group letter, and optionally --file=", call. = FALSE)
if (args[1] == "preview") {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  if (length(args) > 1L) cx <- cx[startsWith(cx$group, paste0(args[2], ".")), , drop = FALSE]
  if (!nrow(cx)) stop("No corrections in group ", args[2], call. = FALSE)
  new <- apply_corrections(tpb, cx)
  cat(nrow(cx), "proposed changes to", length(unique(cx$row)), "rows; commitments of",
      length(attr(new, "carried")), "other anchored rows change with them\n")
  print(rbind(current = headline(tpb), proposed = headline(new)))
} else {
  if (anyNA(cx$decision) || !all(cx$decision %in% c("accept", "reject")))
    stop("Mark every row of ", corrections_path, " 'accept' or 'reject' first", call. = FALSE)
  mixed <- tapply(cx$decision, cx$row, function(d) length(unique(d)) > 1L)
  if (any(mixed))
    stop("Accept or reject all changes to a data row together; mixed decisions for row(s) ",
         paste(names(mixed)[mixed], collapse = ", "), call. = FALSE)
  se_mixed <- tapply(cx$decision[cx$column == "se"], cx$source_id[cx$column == "se"],
                     function(d) length(unique(d)) > 1L)
  if (any(se_mixed))
    warning("Some SE corrections of ", paste(names(se_mixed)[se_mixed], collapse = ", "),
            " are accepted and others rejected, so that source's SEs will follow two conventions",
            call. = FALSE)
  new <- apply_corrections(tpb, cx[cx$decision == "accept", , drop = FALSE])
  attr(new, "carried") <- NULL
  utils::write.csv(new, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  cat("Applied", sum(cx$decision == "accept"), "corrections to", path, "\n")
}
