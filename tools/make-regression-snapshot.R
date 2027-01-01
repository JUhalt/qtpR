# Saves the regression snapshot used by tests/testthat/test-regression.R.
#
# Run from the package root on a build whose qtp() results are the reference
# (the snapshot was first made at commit 83e05d3, before the study-level
# checkpoint functions were added, and remade on 2026-12-11 after the data
# corrections of issue #8 and again after each later change of the data, last on
# 2027-01-01, when 11 rows were corrected and 55 added):
#
#   Rscript tools/make-regression-snapshot.R
#
# Re-run it only when a change to qtp() results is intended, and say so in NEWS.md.

pkgload::load_all(".", quiet = TRUE)
# testthat compares in the C collation locale, which orders relation labels
# differently from most user locales.
invisible(Sys.setlocale("LC_COLLATE", "C"))

# The snapshot keeps the form that tests/testthat/test-regression.R compares:
# trajectories as plain data frames without their attribute "size", and
# summaries without the count of rows in small relations (all were added after
# the first snapshot).
plain <- function(x) { attr(x, "size") <- NULL; class(x) <- "data.frame"; x }

snapshot_fit <- function(fit) {
  list(
    fit = fit,
    aggregate_program = qtp_aggregate(fit, "program"),
    aggregate_relation = qtp_aggregate(fit, "relation"),
    trajectory_default = plain(qtp_trajectory(fit)),
    trajectory_skill_log = plain(qtp_trajectory(fit, "skill_log")),
    trajectory_signed = plain(qtp_trajectory(fit, "signed_scaled")),
    diagnostics = qtp_diagnostics(fit),
    # as in test-regression.R: policy is the old name of the column holdout
    sensitivity = local({
      s <- qtp_sensitivity(fit)
      names(s)[names(s) == "holdout"] <- "policy"
      s
    }),
    summary = structure(summary(fit), small_relation_rows = NULL)
  )
}

path <- system.file("extdata", "tpb.csv", package = "qtpR")
tpb <- qtp_read(path)
snapshot <- list(
  read = tpb,
  template = qtp_template(),
  provided = snapshot_fit(suppressWarnings(qtp(tpb, commitment = "provided"))),
  earliest = snapshot_fit(suppressWarnings(qtp(tpb, commitment = "earliest")))
)

dir.create(file.path("tests", "testthat", "fixtures"), showWarnings = FALSE, recursive = TRUE)
saveRDS(snapshot, file.path("tests", "testthat", "fixtures", "tpb-snapshot.rds"), version = 3)
cat("Saved tests/testthat/fixtures/tpb-snapshot.rds\n")
