# qtp() results must not change when new features are added. The snapshot was
# saved by tools/make-regression-snapshot.R before the study-level checkpoint
# functions existed; every value and attribute must match exactly.

snapshot_path <- test_path("fixtures", "tpb-snapshot.rds")

recompute_fit <- function(fit) {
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

test_that("qtp() results on the TPB data match the saved snapshot exactly", {
  old <- readRDS(snapshot_path)
  tpb <- tpb_data()
  expect_equal(tpb, old$read, tolerance = 0)
  expect_equal(qtp_template(), old$template, tolerance = 0)
  for (founder in c("provided", "earliest")) {
    new <- recompute_fit(suppressWarnings(qtp(tpb, founder = founder)))
    for (part in names(old[[founder]]))
      expect_equal(new[[part]], old[[founder]][[part]], tolerance = 0,
                   label = paste(founder, part))
  }
})

test_that("headline TPB totals are unchanged", {
  tpb <- tpb_data()
  totals <- vapply(c("none", "source", "later"), function(h) {
    a <- qtp_aggregate(suppressWarnings(qtp(tpb, founder = "provided", holdout = h)))
    c(a$signed_total, a$bayes_total)
  }, numeric(2))
  expect_equal(unname(totals[1, ]), c(32.06845, 20.11276, 19.91345), tolerance = 1e-6)
  expect_equal(unname(totals[2, ]), c(35.89686, 23.82790, 23.59609), tolerance = 1e-6)
})
