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
# A round can also add rows: printed estimates that the sheet lacks. They are
# listed in an additions file, one line per row in the sheet's own columns
# plus `group`, `where_in_paper`, `statistic`, `reason` and `decision`:
#
#   Rscript tools/apply-tpb-corrections.R add --file=data-raw/tpb-additions-22.csv
#   Rscript tools/apply-tpb-corrections.R add-preview --file=<additions file> F
#
# Every line must be marked "accept" or "reject" before anything is added.
# The accepted lines are appended at the end of the sheet in file order, so
# that every existing row keeps its number. Then every row of each label that
# gains a row takes its anchor columns (`delta`, `delta_se`, `anchor_source`,
# `anchor_year`) from the label's benchmark: its earliest row with an SE, the
# first in data order on a tie. A row of an existing label can thereby become
# the label's benchmark, and the other rows of that label are re-anchored on it.
# The step stops if a label that gains a row did not follow this rule before,
# if the sheet already has a row of the same source and relation (levels of a
# moderator have relations of their own, so a second row would count one
# estimate twice, even with another SE), if the anchor columns stated in the
# file differ from what the rule gives, or if `anchor_type` is not
# "historical" (the value of every row of the sheet). add-preview writes
# nothing; like preview, it treats every line (or every line of one group) as
# accepted, and lists the existing rows that would be re-anchored.
# data-raw/tpb-additions-22.csv (issue 22, the earlier estimates of groups C,
# D and E, decided on 2026-12-19) is applied after the sixth file and before
# the checked rows; the additions step does not need the `se_checked` or the
# `moderator_level` column, so either order with the checked step gives the
# same sheet.
#
# The converted rows whose SE conversion has been checked are listed in
# data-raw/tpb-se-checked.csv. This step marks them in a `se_checked` column,
# which stops qtp()'s reminder to check them. It rewrites the whole column
# from the file, so the file must list every checked row. It comes after the
# additions of issue 22 and before the moderator levels (the removals file
# describes the sheet without that column, and would stop on a sheet that has
# it). The ninth to twelfth corrections files and the additions of
# data-raw/tpb-additions-23.csv come later. They keep the row numbers of this
# file valid, because added rows go to the end of the sheet and no later step
# changes a row listed here:
#
#   Rscript tools/apply-tpb-corrections.R checked --file=data-raw/tpb-se-checked.csv
#
# The rows that are levels of a moderator (an estimate over the studies in one
# category of a moderator, printed beside an estimate over all of a review's
# studies) are listed in data-raw/tpb-moderator-levels.csv (issue 22, item 5,
# decided on 2026-12-19). This step writes the kind of each listed row into a
# `moderator_level` column and leaves the column blank for every other row.
# Like the checked step it rewrites the whole column from the file, and it
# stops unless each listed row holds the source, relation, estimate and SE
# recorded. The column changes no score: qtp() does not read it. It runs after
# the checked rows, so the column is the last of the sheet. Rows added later
# are blank in both columns:
#
#   Rscript tools/apply-tpb-corrections.R levels --file=data-raw/tpb-moderator-levels.csv
#
# The same 93 rows are then set apart (issue 22, entry 22-1, decided on
# 2026-12-20): data-raw/tpb-corrections-9.csv gives each its own label and
# makes it its own commitment (blank for a row without an SE), so it is never
# scored. It is an ordinary corrections file, applied after the levels step
# (the levels step checks each row's original relation):
#
#   Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-9.csv
#
# Then comes data-raw/tpb-corrections-10.csv (issue 16, decided on 2026-12-21):
# the SEs of Rich et al. (2015) from the published Table 1, and row 336. It
# replaces the two lines of data-raw/tpb-corrections-5-deferred.csv:
#
#   Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-10.csv
#
# The last three steps were decided on 2027-01-01. data-raw/tpb-corrections-11.csv
# gives the five rows of Hagger & Hamilton (2024) the values that are not
# adjusted for study characteristics. data-raw/tpb-additions-23.csv then adds 55
# printed estimates that the sheet lacked, as rows 502 to 556 (either order of
# the two gives the same sheet):
#
#   Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-11.csv
#   Rscript tools/apply-tpb-corrections.R add --file=data-raw/tpb-additions-23.csv
#
# data-raw/tpb-corrections-12.csv (issue 81) comes last, because it changes rows
# 552, 553 and 556 of these additions. It sets row 112 (Kim & Hunter, 1993b)
# apart, gives the five rows of Godin & Kok (1996) SEs from their printed study
# correlations, and replaces three SEs of Zaremohzzabieh et al. (2019). Three
# relations change their benchmark. The file lists the new commitments of their
# rows one by one, because the apply step carries over a corrected value of a
# benchmark, but does not choose a new benchmark:
#
#   Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-12.csv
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
#   the sixth, then the additions of issue 22, then the checked rows, then
#   the moderator levels, then the ninth file, which sets them apart, then
#   the tenth, then the eleventh, then the additions of
#   data-raw/tpb-additions-23.csv, then the twelfth).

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
anchor_columns <- c("delta", "delta_se", "anchor_source", "anchor_year")
# Columns that a step rewrites as a whole from a file of its own (the checked
# rows; the moderator levels). An additions file need not have them, and an
# added row is blank in them until its file lists it.
marking_columns <- c("se_checked", "moderator_level")

# TRUE when a stored cell equals a recorded value: both blank, the same number
# (numeric columns) or the same text.
same_value <- function(current, recorded, column) {
  if (is.na(current) || is.na(recorded)) return(is.na(current) && is.na(recorded))
  if (column %in% numeric_columns) isTRUE(abs(as.numeric(current) - as.numeric(recorded)) <= 1e-9) else
    identical(current, recorded)
}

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

# The benchmark rule: every row of each named label takes its anchor columns
# from the label's earliest row with an SE, the first in data order on a tie;
# a label without an SE has blank anchor columns.
anchor_by_rule <- function(tpb, labels) {
  for (label in labels) {
    i <- which(tpb$relation == label)
    w <- i[!is.na(tpb$se[i])]
    if (!length(w)) {
      tpb[i, anchor_columns] <- NA_character_
      next
    }
    b <- w[order(as.numeric(tpb$year[w]), w)][1L]
    tpb$delta[i] <- tpb$estimate[b]
    tpb$delta_se[i] <- tpb$se[b]
    tpb$anchor_source[i] <- tpb$source[b]
    tpb$anchor_year[i] <- tpb$year[b]
  }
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

add_rows <- function(tpb, ax, check_decisions = TRUE) {
  documentation <- c("group", "where_in_paper", "statistic", "reason", "decision")
  lacking <- setdiff(c(setdiff(names(tpb), marking_columns), "decision"), names(ax))
  if (length(lacking))
    stop("The additions file lacks the column(s) ", paste(lacking, collapse = ", "), call. = FALSE)
  if (check_decisions) {
    if (anyNA(ax$decision) || !all(ax$decision %in% c("accept", "reject")))
      stop("Mark every line of the additions file 'accept' or 'reject' first", call. = FALSE)
    ax <- ax[ax$decision == "accept", , drop = FALSE]
  }
  if (!nrow(ax)) stop("The additions file accepts no line; nothing was changed", call. = FALSE)
  line <- function(i) paste0("line ", rownames(ax)[i], " (", ax$source_id[i], " ", ax$relation[i], ")")
  for (column in setdiff(names(ax), c(names(tpb), documentation)))
    if (any(!is.na(ax[[column]])))
      stop("The data have no column ", column, " at this step; leave it blank in the additions file", call. = FALSE)
  for (column in c("source_id", "relation", "year", "estimate", "source", "anchor_type"))
    if (anyNA(ax[[column]]))
      stop("An accepted line of the additions file has no ", column, call. = FALSE)
  if (!all(ax$anchor_type == "historical"))
    stop("Every row of the sheet has anchor_type 'historical'; the additions file differs", call. = FALSE)
  if (anyDuplicated(paste(ax$source_id, ax$relation)))
    stop("The additions file adds two rows with the same source_id and relation", call. = FALSE)
  # One row per source and relation. Levels of a moderator have relations of
  # their own, so a second row would be a duplicate even if its SE differs.
  for (i in seq_len(nrow(ax))) {
    there <- which(tpb$source_id == ax$source_id[i] & tpb$relation == ax$relation[i])
    if (length(there))
      stop(line(i), ": the data already have this source and relation, in row ", there[1], call. = FALSE)
  }
  labels <- unique(ax$relation)
  ruled <- anchor_by_rule(tpb, labels)
  for (r in which(tpb$relation %in% labels))
    for (column in anchor_columns)
      if (!same_value(tpb[[column]][r], ruled[[column]][r], column))
        stop("Row ", r, " (", tpb$relation[r], ") does not follow the benchmark rule before the additions: its ",
             column, " is ", tpb[[column]][r], ", the rule gives ", ruled[[column]][r], call. = FALSE)
  added <- as.data.frame(lapply(stats::setNames(names(tpb), names(tpb)), function(column)
    if (column %in% names(ax)) ax[[column]] else rep(NA_character_, nrow(ax))), stringsAsFactors = FALSE)
  new <- anchor_by_rule(rbind(tpb, added), labels)
  appended <- nrow(tpb) + seq_len(nrow(ax))
  for (i in seq_len(nrow(ax)))
    for (column in anchor_columns)
      if (!same_value(new[[column]][appended[i]], ax[[column]][i], column))
        stop(line(i), ": the file states ", column, " ", ax[[column]][i], ", but the benchmark rule gives ",
             new[[column]][appended[i]], call. = FALSE)
  changed <- vapply(seq_len(nrow(tpb)), function(r)
    !all(vapply(anchor_columns, function(column) identical(tpb[[column]][r], new[[column]][r]), logical(1))),
    logical(1))
  rownames(new) <- NULL
  attr(new, "reanchored") <- which(changed)
  new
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

if (length(args) && args[1] == "levels") {
  if (!length(file_arg)) stop("Name the file of moderator levels with --file=", call. = FALSE)
  lv <- utils::read.csv(corrections_path, na.strings = "", encoding = "UTF-8", colClasses = "character")
  lacking <- setdiff(c("row", "source_id", "relation", "estimate", "se", "moderator_level"), names(lv))
  if (length(lacking))
    stop("The file of moderator levels lacks the column(s) ", paste(lacking, collapse = ", "), call. = FALSE)
  if (!nrow(lv)) stop("The file of moderator levels lists no rows; nothing was changed", call. = FALSE)
  lv$row <- suppressWarnings(as.integer(lv$row))
  if (anyNA(lv$row) || anyDuplicated(lv$row) || any(lv$row < 1L | lv$row > nrow(tpb)))
    stop("The file of moderator levels lists a row twice or a row the data do not have", call. = FALSE)
  if (anyNA(lv$moderator_level))
    stop("Every line of the file of moderator levels needs a moderator_level", call. = FALSE)
  for (i in seq_len(nrow(lv))) {
    r <- lv$row[i]
    same <- identical(tpb$source_id[r], lv$source_id[i]) && identical(tpb$relation[r], lv$relation[i]) &&
      same_value(tpb$estimate[r], lv$estimate[i], "estimate") && same_value(tpb$se[r], lv$se[i], "se")
    if (!same) stop("Row ", r, " is not the ", lv$source_id[i], " ", lv$relation[i],
                    " row with the estimate and SE that the file records", call. = FALSE)
  }
  tpb$moderator_level <- NA_character_
  tpb$moderator_level[lv$row] <- lv$moderator_level
  utils::write.csv(tpb, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  cat("Marked", nrow(lv), "rows in the moderator_level column of", path, "\n")
  quit(save = "no", status = 0)
}

if (length(args) && args[1] %in% c("add", "add-preview")) {
  if (!length(file_arg)) stop("Name the additions file with --file=", call. = FALSE)
  ax <- utils::read.csv(corrections_path, na.strings = "", encoding = "UTF-8", colClasses = "character")
  rownames(ax) <- seq_len(nrow(ax))
  if (args[1] == "add-preview") {
    suppressMessages(pkgload::load_all(".", quiet = TRUE))
    if (length(args) > 1L) ax <- ax[startsWith(ax$group, paste0(args[2], ".")), , drop = FALSE]
    if (!nrow(ax)) stop("No additions in group ", args[2], call. = FALSE)
    new <- add_rows(tpb, ax, check_decisions = FALSE)
    moved <- attr(new, "reanchored")
    cat(nrow(ax), "proposed rows; the anchor columns of", length(moved), "existing rows change with them:",
        paste(moved, collapse = ", "), "\n")
    print(rbind(current = headline(tpb), proposed = headline(new)))
    quit(save = "no", status = 0)
  }
  new <- add_rows(tpb, ax)
  moved <- attr(new, "reanchored")
  attr(new, "reanchored") <- NULL
  utils::write.csv(new, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  cat("Added", nrow(new) - nrow(tpb), "rows to", path, "which now has", nrow(new), "rows; re-anchored",
      length(moved), "existing rows:", paste(moved, collapse = ", "), "\n")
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

if (!length(args) || !args[1] %in% c("preview", "apply"))
  stop("Use 'apply', 'remove', 'checked', 'levels', 'add', or 'preview' or 'add-preview' with an optional group letter, and optionally --file=", call. = FALSE)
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
