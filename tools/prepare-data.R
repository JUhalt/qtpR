# Run from the repository root with the manuscript Data directory as the argument.
# Rebuilding tpb.csv undoes every accepted correction. Afterwards, rerun the
# fifteen steps listed at the top of tools/apply-tpb-corrections.R: the first
# round, the second round, its removals, the third file (two spellings of one
# label), the fourth file (label audit), the fifth file (re-reading of ten
# papers), the sixth file (subjective-norm label audit), the additions of issue
# 22 (seven earlier estimates, the add step), the checked rows, the moderator
# levels (the `moderator_level` column, issue 22 item 5), the ninth file (which
# sets those rows apart), the tenth file, the eleventh file, the additions of
# data-raw/tpb-additions-23.csv and the twelfth file. Run in that order they reproduce the shipped
# tpb.csv exactly (checked 2027-01-01).
d <- commandArgs(trailingOnly = TRUE)
stopifnot(length(d) == 1L)
out <- file.path("inst", "extdata")
x <- read.csv(file.path(d, "tpb_meta_processed_v5.csv"), colClasses = "character")
columns <- c(source_id="meta_id", relation="relation", year="year", estimate="effect_size",
             se="se", delta="delta_theory", delta_se="delta_se", source="ref_short",
             anchor_source="delta_source", anchor_year="delta_year", original_metric="effect_type_original")
tpb <- x[unname(columns)]
names(tpb) <- names(columns)
tpb$anchor_type <- "historical"
utils::write.csv(tpb, file.path(out, "tpb.csv"), row.names=FALSE, na="", fileEncoding="UTF-8")
for (name in c("itt_meta.csv", "ch_meta.csv")) {
  ok <- file.copy(file.path(d, name), file.path("data-raw", "review-level", name), overwrite = TRUE)
  if (!ok) stop("Could not copy ", name)
}
