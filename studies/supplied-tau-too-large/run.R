# How often do coverage_wide and ref_coverage_wide pass the cut-off for a
# warning when the supplied tau is too large? Sound programs otherwise: the
# commitment is right, effects are normal, SEs are right. Run from the top
# folder of the repository, once per seed (1 to 5):
#   Rscript studies/supplied-tau-too-large/run.R SEED OUT.csv
a <- commandArgs(TRUE)
set.seed(as.integer(a[1]))
suppressPackageStartupMessages(pkgload::load_all(".", quiet = TRUE))
out <- NULL
for (tau in c(.10, .25)) for (n in c(20, 40)) for (f in c(1, 1.5, 2)) {
  h <- replicate(40, {
    d <- data.frame(source_id = paste0("s", seq_len(6 * n)), relation = rep(letters[1:6], each = n),
                    year = 2000 + rep(seq_len(n), 6), estimate = rnorm(6 * n, .3, sqrt(tau^2 + .01)),
                    se = .1, delta = .3, delta_se = 0, anchor_type = "theory_derived")
    fit <- suppressWarnings(qtp(d, commitment = "provided", tau = f * tau))
    k <- suppressWarnings(qtp_check(fit, checks = "calibration", B = 0))$flags
    # coverage_wide never warns; past the cut-off its note has untested_cutoff = TRUE
    past <- function(check) any(k$check == check & (k$untested_cutoff | k$severity == "warning"))
    c(past("coverage_wide"), past("ref_coverage_wide"))
  })
  out <- rbind(out, data.frame(tau, n, factor = f, commitment = sum(h[1, ]), reference = sum(h[2, ]),
                               only_commitment = sum(h[1, ] & !h[2, ]), N = ncol(h)))
}
write.csv(out, a[2], row.names = FALSE)
