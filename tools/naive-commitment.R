# Computes the README's comparison of the TPB benchmarks with a commitment of
# .25 for every relation (section "Why evidence against zero is not
# accuracy"), and Witte's unscaled TQ quoted under "Scoring formulas".
# Run from the repository root: Rscript tools/naive-commitment.R
suppressMessages(devtools::load_all(".", quiet = TRUE))
tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
naive <- tpb
naive$delta[!is.na(naive$delta)] <- .25
scores <- function(d) {
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  s <- summary(fit)
  c(scaled_tq = s$signed_total,
    unscaled_tq = utils::tail(qtp_trajectory(fit, "hq_signed")$cumulative, 1L),
    mean_crps = s$mean_crps, skill_log = s$skill_log)
}
out <- rbind(benchmarks = scores(tpb), constant_25 = scores(naive))
print(signif(out, 6))
cat(sprintf("The constant earns %.0f%% of the scaled and %.0f%% of the unscaled TQ.\n",
            100 * out[2, "scaled_tq"] / out[1, "scaled_tq"],
            100 * out[2, "unscaled_tq"] / out[1, "unscaled_tq"]))
