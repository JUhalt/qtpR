# Saves the regression snapshot used by tests/testthat/test-regression.R.
#
# Run from the package root on a build whose qtp() results are the reference
# (the snapshot was first made at commit 83e05d3, before the study-level
# checkpoint functions were added, and remade on 2026-12-11 after the data
# corrections of issue #8 and again after the second round of corrections):
#
#   Rscript tools/make-regression-snapshot.R
#
# Re-run it only when a change to qtp() results is intended, and say so in NEWS.md.

pkgload::load_all(".", quiet = TRUE)
# testthat compares in the C collation locale, which orders relation labels
# differently from most user locales.
invisible(Sys.setlocale("LC_COLLATE", "C"))

snapshot_fit <- function(fit) {
  list(
    fit = fit,
    aggregate_program = qtp_aggregate(fit, "program"),
    aggregate_relation = qtp_aggregate(fit, "relation"),
    trajectory_default = qtp_trajectory(fit),
    trajectory_skill_log = qtp_trajectory(fit, "skill_log"),
    trajectory_signed = qtp_trajectory(fit, "signed_scaled"),
    diagnostics = qtp_diagnostics(fit),
    sensitivity = qtp_sensitivity(fit),
    summary = summary(fit)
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
