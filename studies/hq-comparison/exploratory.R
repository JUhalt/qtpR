# hq-comparison, exploratory: made after the results were known, without a rule. Point 7 of protocol.md says that, with equal
# effects, HQ ranks accuracy more reliably than the squared error when effects are small and studies noisy. Is that seen?
#   Rscript studies/hq-comparison/exploratory.R OUT
# reads OUT/cells of analysis.R and writes OUT/exploratory-equal-effects.csv: pairs of one setting whose effects differ by at
# most .01, by the size of the effects of the pair.
out <- commandArgs(TRUE)[1]; stopifnot(!is.na(out))
A <- do.call(rbind, lapply(list.files(file.path(out, "cells"), "^2b-", full.names = TRUE), function(f) readRDS(f)$study))
A$batch <- (A$program - 1L) %% 10L + 1L; scores <- c("hq", "hq_scaled", "hq_no_criterion", "squared_error", "crps")
one <- function(d) {                                          # all pairs of one setting and batch
  i <- utils::combn(nrow(d), 2L); a <- i[1L, ]; b <- i[2L, ]; t <- d$error[b] - d$error[a]
  k <- abs(t) > 1e-9 & abs(d$effect[a] - d$effect[b]) <= .01; a <- a[k]; b <- b[k]; t <- sign(t[k])
  size <- cut((d$effect[a] + d$effect[b]) / 2, c(0, .20, .30, .40, Inf), c("below .20", ".20 to .30", ".30 to .40", "above .40"))
  right <- vapply(scores, function(s) { x <- d[[paste0("l_", s)]]; (sign(x[a] - x[b]) * t + 1) / 2 }, numeric(length(a)))
  data.frame(tau = d$tau[1L], precision = d$precision[1L], effects = size, batch = d$batch[1L], right, pairs = 1)
}
x <- do.call(rbind, lapply(split(A, paste(A$tau, A$precision, A$late_freq, A$overlap, A$batch)), one))
y <- stats::aggregate(x[c(scores, "pairs")], x[c("tau", "precision", "effects", "batch")], sum); y[scores] <- y[scores] / y$pairs
y$hq_minus_squared_error <- y$hq_no_criterion - y$squared_error; by <- y[c("effects", "precision", "tau")]
z <- stats::aggregate(y[c(scores, "hq_minus_squared_error")], by, mean); z$mc_se <- stats::aggregate(y$hq_minus_squared_error, by, function(v) stats::sd(v) / sqrt(length(v)))$x
z$pairs <- stats::aggregate(y$pairs, by, sum)$x; utils::write.csv(z, file.path(out, "exploratory-equal-effects.csv"), row.names = FALSE); options(width = 170); print(z, digits = 3, row.names = FALSE)
