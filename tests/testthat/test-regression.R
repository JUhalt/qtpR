# qtp() results must not change when new features are added. The snapshot was
# saved by tools/make-regression-snapshot.R before the study-level checkpoint
# functions existed. Every value and attribute must match to 1e-10 (relative):
# the snapshot was made on Windows, and other platforms' maths libraries differ
# in the last binary digits of the CRPS, but any real change is far larger.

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

# The snapshot predates the 0.1.0 renames of two settings (founder ->
# commitment, framework -> evidence) and the switch to American spelling in
# the messages. Only names and wording changed.
renamed_settings <- function(x) {
  map <- c(founder = "commitment", framework = "evidence")
  hit <- names(x) %in% names(map)
  names(x)[hit] <- map[names(x)[hit]]
  x
}
rename_snapshot <- function(part) {
  part$fit <- renamed_settings(unclass(part$fit))
  part$fit$issues <- gsub("favouring", "favoring", part$fit$issues, fixed = TRUE)
  class(part$fit) <- "qtp_fit"
  attr(part$summary, "settings") <- renamed_settings(attr(part$summary, "settings"))
  part
}

test_that("qtp() results on the TPB data match the saved snapshot exactly", {
  old <- readRDS(snapshot_path)
  old[c("provided", "earliest")] <- lapply(old[c("provided", "earliest")], rename_snapshot)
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

test_that("headline TPB totals are unchanged", {
  tpb <- tpb_data()
  totals <- vapply(c("none", "source", "later"), function(h) {
    a <- qtp_aggregate(suppressWarnings(qtp(tpb, commitment = "provided", holdout = h)))
    c(a$signed_total, a$bayes_total)
  }, numeric(2))
  expect_equal(unname(totals[1, ]), c(32.06845, 20.11276, 19.91345), tolerance = 1e-6)
  expect_equal(unname(totals[2, ]), c(35.89686, 23.82790, 23.59609), tolerance = 1e-6)
})
