a <- paste0("s", 1:6)
b <- paste0("s", c(1, 3, 4, 5, 7:10))
ids <- paste0("s", 1:10)
v <- stats::setNames(rep(.04, 10), ids)
y <- stats::setNames(seq(.1, 1, .1), ids)

test_that("checkpoint overlap and sampling covariance are correct", {
  m <- qtp_checkpoint(a, b, effects = y, variances = v)
  expect_identical(m$jaccard, .4)
  expect_identical(m$reused_fraction, .5)
  expect_identical(m$first_seen, ids[7:10])
  expect_equal(unname(m$sampling["correlation"]), 4 / sqrt(48))
  expect_equal(unname(m$first_seen_summary["estimate"]), .85)
  vary <- qtp_checkpoint(a, b, history = union(a, "s7"), variances = v,
                         current_weights = stats::setNames(seq_along(b), b))
  expect_length(vary$first_seen, 3L)
  same <- qtp_checkpoint(a, a, effects = y, variances = v)
  expect_identical(unname(same$sampling["change_se"]), 0)
  expect_identical(unname(qtp_checkpoint(a, ids[7:10], variances = v)$sampling["covariance"]), 0)
  expect_error(qtp_checkpoint(c(a, a), b), "distinct")
})

test_that("checkpoint IDs and value names are matched after trimming", {
  padded <- stats::setNames(v, paste0(" ", names(v)))
  expect_equal(qtp_checkpoint(factor(a), b, variances = padded)$sampling,
               qtp_checkpoint(a, b, variances = v)$sampling)
})

test_that("revision comparisons agree with the likelihood ratio and summarize by cluster", {
  z <- qtp_compare(c(.4, .1), .1, .1, .4)
  expect_equal(z$squared_error_gain, c(.09, -.09))
  expect_equal(z$log_lr_revised_vs_predecessor, c(4.5, -4.5))
  expect_equal(z$log_score_gain, z$log_lr_revised_vs_predecessor)
  expect_equal(z$absolute_error_gain, c(.3, -.3))
  w <- qtp_compare(c(.32, .20, .28, .30), .05, .20, .30, tau = .05, cluster = c("A", "A", "B", "C"))
  s <- summary(w)
  expect_identical(s$clusters, rep(3L, 4))
  expect_equal(s$mean[s$measure == "log_score_gain"], mean(w$log_score_gain))
  expect_false(isTRUE(all.equal(w$log_score_gain, w$log_lr_revised_vs_predecessor)))
  expect_error(qtp_compare(c(.32, .20), .05, .20, .30, cluster = c("A", NA)), "no missing IDs")
  f <- summary(qtp_compare(c(.32, .20, .28, .30), .05, .20, .30, tau = .05,
                           cluster = factor(c("A", "A", "B", "C"), levels = c("A", "B", "C", "D"))))
  expect_equal(f$se, s$se)
})
