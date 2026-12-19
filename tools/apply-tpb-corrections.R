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
# data-raw/tpb-corrections-3.csv (the merge of two labels, 2026-12-11) is
# applied the same way, after the second round's removals: its row numbers
# are those of the sheet at that point. data-raw/tpb-corrections-4.csv (the
# label audit of 2026-12-18, tools/data-labels-19.md) follows it, also by row
# number, and comes before the checked rows. data-raw/tpb-corrections-5.csv
# (round 5, the re-reading of ten papers, tools/data-corrections-16.md) and
# data-raw/tpb-corrections-6.csv (the subjective-norm label audit,
# tools/data-labels-21.md), both decided on 2026-12-19, follow the fourth,
# in that order, also by row number in the 494-row sheet. Their rows do not
# overlap, so either order gives the same sheet. The lines of round 5 that
# were deferred are kept, undecided, in data-raw/tpb-corrections-5-deferred.csv,
# which is not part of the sequence.
#
# A round can also remove rows whose statistic does not fit the dataset and
# for which the source prints no replacement. Those are listed, with every
# stored value so that a row can be put back, in a removals file:
#
#   Rscript tools/apply-tpb-corrections.R remove --file=data-raw/tpb-removals-2.csv
#
# Each listed row is marked "remove" or "keep". The step runs after the same
# round's corrections, on the row numbers the data have at that point, and
# stops unless every listed row still holds exactly the values recorded and
# no remaining row takes its commitment from a removed one.
#
# The converted rows whose SE conversion has been checked are listed in
# data-raw/tpb-se-checked.csv. This step marks them in a `se_checked` column,
# which stops qtp()'s reminder to check them. It rewrites the whole column
# from the file, so the file must list every checked row. By convention it is
# the last step (the removals file describes the sheet without that column,
# and would stop on a sheet that has it):
#
#   Rscript tools/apply-tpb-corrections.R checked --file=data-raw/tpb-se-checked.csv
#
# Preview writes nothing and scores with the working tree (pkgload).
# Preview and apply check each old value, and remove checks every stored
# value of each listed row. So no correction or removal runs twice on the
# same data, and the second round's removals stop unless both rounds of
# corrections have been applied. (The checked step can be repeated: it sets
# the same marks again.) The order of the two correction rounds is not enforced: applied
# in either order they give the same sheet (checked on 2026-12-11).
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
#   once per round (apply the first round and the second, then the second
#   round's removals, then the third round, then the fourth, the fifth and
#   the sixth, then the checked rows).

path <- file.path("inst", "extdata", "tpb.csv")
# Read every field as text so that the cells left alone are written back
# byte for byte (the file quotes every field).
tpb <- utils::read.csv(path, colClasses = "character", na.strings = "", encoding = "UTF-8")
args <- commandArgs(trailingOnly = TRUE)
file_arg <- grep("^--file=", args, value = TRUE)
corrections_path <- if (length(file_arg)) sub("^--file=", "", file_arg[1]) else
  file.path("data-raw", "tpb-corrections.csv")
args <- setdiff(args, file_arg)
numeric_columns <- c("year", "estimate", "se", "delta", "delta_se", "anchor_year")

remove_rows <- function(tpb, rx) {
  lacking <- setdiff(c("id", "row", "decision", names(tpb)), names(rx))
  if (length(lacking))
    stop("The removals file lacks the column(s) ", paste(lacking, collapse = ", "), call. = FALSE)
  if (anyNA(rx$row)) stop("The removals file has a line without a row number", call. = FALSE)
  if (anyNA(rx$decision) || !all(rx$decision %in% c("remove", "keep")))
    stop("Mark every row of the removals file 'remove' or 'keep' first", call. = FALSE)
  if (anyDuplicated(rx$row) || any(rx$row < 1L | rx$row > nrow(tpb)))
    stop("The removals file lists a row twice or a row the data do not have", call. = FALSE)
  for (i in seq_len(nrow(rx))) {
    for (column in names(tpb)) {
      current <- tpb[[column]][rx$row[i]]
      recorded <- rx[[column]][i]
      same <- if (is.na(current) || is.na(recorded)) is.na(current) && is.na(recorded) else
        if (column %in% numeric_columns) isTRUE(abs(as.numeric(current) - as.numeric(recorded)) <= 1e-9) else
        identical(current, recorded)
      if (!same)
        stop(rx$id[i], ": ", column, " of row ", rx$row[i], " is ", current, ", not ", recorded, call. = FALSE)
    }
  }
  drop <- rx$row[rx$decision == "remove"]
  kept <- setdiff(seq_len(nrow(tpb)), drop)
  orphaned <- kept[paste(tpb$anchor_source[kept], tpb$relation[kept]) %in%
                   paste(tpb$source[drop], tpb$relation[drop])]
  if (length(orphaned))
    stop("Row(s) ", paste(orphaned, collapse = ", "),
         " take their commitment from a row marked for removal", call. = FALSE)
  tpb[kept, , drop = FALSE]
}

if (length(args) && args[1] == "checked") {
  if (!length(file_arg)) stop("Name the file of checked rows with --file=", call. = FALSE)
  ck <- utils::read.csv(corrections_path, na.strings = "", encoding = "UTF-8", colClasses = "character")
  lacking <- setdiff(c("row", "source_id", "relation", "estimate", "se"), names(ck))
  if (length(lacking))
    stop("The file of checked rows lacks the column(s) ", paste(lacking, collapse = ", "), call. = FALSE)
  if (!nrow(ck)) stop("The file of checked rows lists no rows; nothing was changed", call. = FALSE)
  ck$row <- suppressWarnings(as.integer(ck$row))
  if (anyNA(ck$row) || anyDuplicated(ck$row) || any(ck$row < 1L | ck$row > nrow(tpb)))
    stop("The file of checked rows lists a row twice or a row the data do not have", call. = FALSE)
  for (i in seq_len(nrow(ck))) {
    r <- ck$row[i]
    same <- identical(tpb$source_id[r], ck$source_id[i]) && identical(tpb$relation[r], ck$relation[i]) &&
      isTRUE(abs(as.numeric(tpb$estimate[r]) - as.numeric(ck$estimate[i])) <= 1e-9) &&
      isTRUE(abs(as.numeric(tpb$se[r]) - as.numeric(ck$se[i])) <= 1e-9)
    if (!same) stop("Row ", r, " is not the ", ck$source_id[i], " ", ck$relation[i],
                    " row with the estimate and SE that were checked", call. = FALSE)
  }
  tpb$se_checked <- NA_character_
  tpb$se_checked[ck$row] <- "TRUE"
  utils::write.csv(tpb, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  cat("Marked", nrow(ck), "rows as checked in", path, "\n")
  quit(save = "no", status = 0)
}

if (length(args) && args[1] == "remove") {
  if (!length(file_arg)) stop("Name the removals file with --file=", call. = FALSE)
  rx <- utils::read.csv(corrections_path, na.strings = "", encoding = "UTF-8",
                        colClasses = "character")
  rx$row <- as.integer(rx$row)
  new <- remove_rows(tpb, rx)
  utils::write.csv(new, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  cat("Removed", nrow(tpb) - nrow(new), "rows from", path, "which now has", nrow(new), "rows\n")
  quit(save = "no", status = 0)
}

cx <- utils::read.csv(corrections_path, na.strings = "",
                      encoding = "UTF-8", colClasses = c(row = "integer", old = "character",
                                                         new = "character"))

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
    # A blank cell (a row that had no commitment) matches a blank old value.
    same <- if (is.na(current) && is.na(cx$old[i])) TRUE else if (column %in% numeric_columns)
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
  stop("Use 'apply', 'remove', 'checked', or 'preview' with an optional group letter, and optionally --file=", call. = FALSE)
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
