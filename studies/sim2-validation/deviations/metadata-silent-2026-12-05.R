# Deviation after the freeze (2026-12-05): the corrected metadata-silent table of Study 2b.
#
# Why. report.R (frozen at tag sim2-validation-2026-12-05) builds 2b-metadata-silent.csv with
#   recall_rows(L[silent, ], truth[silent], cell[silent], c("maturing", "stagnant", "degenerative"))
# but the label codes in L index the five labels (progressive, maturing, stagnant,
# degenerative, unclassified). recall_rows() maps them onto c(classes, "unclassified"), so
# every label is shifted by one class, and that table is wrong. The defect was found on
# 2026-12-05, after the freeze and before any confirmatory result was seen (GitHub issue #2).
#
# What this script does. It rebuilds the same label matrix L that report.R used, from the same
# cell files and the frozen helper code, with the tuned thresholds read from report.R's own
# 2b-ac-thresholds.csv. It first checks the reconstruction: every recall in report.R's
# 2b-recall.csv must be reproduced exactly. It then computes the metadata-silent table as
# section 4.5 of the amendment describes it: recall per true class (maturing, stagnant,
# degenerative; equal cell weights, as in every 2b table), balanced accuracy and macro-F1
# over these three classes from the pooled confusion matrix (as recall_rows() does), and the
# share of programs labelled unclassified or progressive. A label outside the three classes
# (progressive or unclassified) counts as an error. Chance BA is 1/3. Nothing in the frozen
# code or the frozen output folder is changed.
#
# Usage: Rscript --vanilla metadata-silent-2026-12-05.R --run C:/qtpR-sim/out/full --dest DIR

args <- commandArgs(TRUE)
opt <- function(name, default = NA) { i <- match(paste0("--", name), args); if (is.na(i)) default else args[i + 1L] }
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
here <- normalizePath(file.path(dirname(script), ".."), winslash = "/")   # the study folder
for (f in c("design.R", "generators.R", "rules.R", "reviews.R", "provenance.R", "report-lib.R"))
  sys.source(file.path(here, "R", f), envir = globalenv())
run <- normalizePath(opt("run", "C:/qtpR-sim/out/full"), winslash = "/", mustWork = TRUE)
dest <- opt("dest")
if (is.na(dest)) stop("give --dest (a folder outside the run folder)")
if (startsWith(normalizePath(dest, winslash = "/", mustWork = FALSE), run)) stop("--dest must be outside the run folder")
dir.create(dest, showWarnings = FALSE, recursive = TRUE)

man <- readRDS(file.path(run, "run-manifest.rds"))
if (!identical(man$key$config$name, "full")) stop("not a full run")
files <- file.path(run, "2b", sprintf("cell_%04d.rds", man$cells[["2b"]]))
if (!all(file.exists(files))) stop("2b cell files missing")
parts <- lapply(files, function(f) {
  x <- readRDS(f)
  if (!identical(x$provenance$git_sha, man$key$git_sha) || !identical(x$provenance$ns_fingerprint, man$key$ns_fingerprint))
    stop(f, " is not from the run's build")
  extract_2b(x)
})
info <- bind_parts(parts, "info"); L <- bind_parts(parts, "L")
Fe <- bind_parts(parts, "Fe"); Fm <- bind_parts(parts, "Fm")
rm(parts); invisible(gc())
truth <- info$truth; cell <- info$cell

tables <- file.path(run, "tables")
thr <- utils::read.csv(file.path(tables, "2b-ac-thresholds.csv"))
th <- function(name) unlist(thr[thr$thresholds == name, names(AC_APRIORI)])
L <- cbind(L, ac_bias_tuned = lab_code(rule_ac(Fe, th("tuned_bias"), "bias")),
           ac_calibration_tuned = lab_code(rule_ac(Fe, th("tuned_calibration"), "calibration")),
           ac_meta_tuned = lab_code(rule_ac(Fm, th("tuned_meta_bias"), "bias")))

# 1. The reconstruction must reproduce report.R's 2b-recall.csv exactly.
frozen <- utils::read.csv(file.path(tables, "2b-recall.csv"), stringsAsFactors = FALSE)
again <- recall_rows(L, truth, cell)
key <- function(d) paste(d$rule, d$class)
m <- match(key(frozen), key(again))
if (anyNA(m)) stop("rules or classes of 2b-recall.csv not reproduced")
dif <- max(abs(frozen$recall - again$recall[m]), abs(frozen$balanced_accuracy - again$balanced_accuracy[m]))
cat(sprintf("reconstruction check: %d rows of 2b-recall.csv, max |difference| = %.3g\n", nrow(frozen), dif))
if (dif > 1e-12) stop("the reconstruction does not reproduce 2b-recall.csv")

# 2. The corrected metadata-silent table.
SC <- c("maturing", "stagnant", "degenerative")
silent <- info$scenario %in% c("M", "M_scope", "S1", "D1", "D2")
if (!setequal(unique(truth[silent]), SC)) stop("metadata-silent truths are not the three expected classes")
rows <- do.call(rbind, lapply(colnames(L), function(r) {
  lab <- LABELS[L[silent, r]]; tr <- truth[silent]; ce <- cell[silent]
  cm <- table(factor(tr, SC), factor(lab, LABELS))
  rec <- diag(cm[, SC]) / rowSums(cm)
  prec <- diag(cm[, SC]) / pmax(1, colSums(cm[, SC]))
  f1 <- ifelse(rec + prec > 0, 2 * rec * prec / (rec + prec), 0)
  do.call(rbind, lapply(SC, function(k) {
    i <- tr == k
    x <- cell_rate((lab == k)[i], ce[i])
    data.frame(rule = r, class = k, recall = x[["rate"]], recall_mcse = x[["mcse"]],
               balanced_accuracy = mean(rec), macro_f1 = mean(f1),
               unclassified = mean(lab == "unclassified"), labelled_progressive = mean(lab == "progressive"),
               chance_ba = 1 / 3, programs = sum(i), stringsAsFactors = FALSE)
  }))
}))
rows$subset <- "metadata-silent (M, M_scope, S1, D1, D2)"
rows$set <- ifelse(rows$rule %in% c("legacy_none", "v12_none", "comparator", "metadata", "ac_nometa_apriori",
                                    "ac_bias_apriori", "ac_meta_apriori", "ac_bias_tuned"), "main", "secondary")
rows$role <- rule_role(rows$rule)
rows$deviation <- "corrected after the freeze (2026-12-05); replaces report.R's 2b-metadata-silent.csv"
utils::write.csv(rows, file.path(dest, "2b-metadata-silent-corrected.csv"), row.names = FALSE)
cat("written:", file.path(dest, "2b-metadata-silent-corrected.csv"), "\n")
