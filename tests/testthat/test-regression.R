# qtp() results must not change when new features are added. The snapshot was
# saved by tools/make-regression-snapshot.R, first before the study-level
# checkpoint functions existed and again after each change of the bundled data,
# last on 2027-01-01. Every value and attribute must match to 1e-10 (relative):
# the snapshot was made on Windows, and other platforms' math libraries differ
# in the last binary digits of the CRPS, but any real change is far larger.

snapshot_path <- test_path("fixtures", "tpb-snapshot.rds")

# qtp_trajectory() gained the class "qtp_trajectory" after the snapshot was
# saved (issue 42, for its print method). The class is checked here, and the
# values and attributes are compared as the plain data frame the snapshot holds.
plain_trajectory <- function(x) {
  expect_identical(class(x), c("qtp_trajectory", "data.frame"))
  attr(x, "size") <- NULL                   # new in 1.0.0; only print() uses it
  class(x) <- "data.frame"
  x
}

recompute_fit <- function(fit) {
  list(
    fit = fit,
    aggregate_program = qtp_aggregate(fit, "program"),
    aggregate_relation = qtp_aggregate(fit, "relation"),
    trajectory_default = plain_trajectory(qtp_trajectory(fit)),
    trajectory_skill_log = plain_trajectory(qtp_trajectory(fit, "skill_log")),
    trajectory_signed = plain_trajectory(qtp_trajectory(fit, "signed_scaled")),
    diagnostics = qtp_diagnostics(fit),
    # the snapshot holds the column holdout under its old name, policy
    sensitivity = local({
      s <- qtp_sensitivity(fit)
      names(s)[names(s) == "holdout"] <- "policy"
      s
    }),
    # the count of scored rows in small relations was added after the snapshot
    summary = structure(summary(fit), small_relation_rows = NULL)
  )
}

test_that("qtp() results on the TPB data match the saved snapshot exactly", {
  old <- readRDS(snapshot_path)
  tpb <- tpb_data()
  expect_identical(tpb, old$read)
  expect_identical(qtp_template(), old$template)
  for (founder in c("provided", "earliest")) {
    new <- recompute_fit(suppressWarnings(qtp(tpb, commitment = founder)))
    for (part in names(old[[founder]]))
      expect_equal(new[[part]], old[[founder]][[part]], tolerance = 1e-10,
                   label = paste(founder, part))
  }
})

test_that("headline TPB totals of the archived analysis are unchanged", {
  # The archived analysis used the data before the corrections of issue #8.
  tpb <- tpb_original()
  totals <- vapply(c("none", "source", "later"), function(h) {
    a <- qtp_aggregate(suppressWarnings(qtp(tpb, commitment = "provided", holdout = h)))
    c(a$signed_total, a$bayes_total)
  }, numeric(2))
  expect_equal(unname(totals[1, ]), c(32.06845, 20.11276, 19.91345), tolerance = 1e-6)
  expect_equal(unname(totals[2, ]), c(35.89686, 23.82790, 23.59609), tolerance = 1e-6)
})
