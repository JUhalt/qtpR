# Does clustering by relation keep the level of the paired test when the same
# sources report all relations? Two fixed commitments, one .05 too high and one
# .05 too low, so that both forecast equally well. Simulated. Base R, own code.
# From the top folder of the repository, a few seconds:
#   Rscript --vanilla studies/rivals/shared-sources.R [output folder]
# Writes shared-sources.csv
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1L] else "studies/rivals"
options(width = 150)
set.seed(12)
N <- 10000L                              # programs per cell
V <- .02                                 # SE and tau .10, both known
OFF <- .05
score <- function(y, m) {                # CRPS of N(m, V)
  z <- (y - m) / sqrt(V)
  sqrt(V) * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
}
rejects <- function(D) {                 # one program per row, one cluster per column
  G <- ncol(D)
  m <- rowMeans(D)
  mean(2 * pt(-abs(m / sqrt(rowSums((D - m)^2) / (G - 1) / G)), G - 1) < .05)
}
# correlation: of the errors of two relations in one source. direction "same":
# the first commitment is the higher one in every relation; "mixed": in half of them
cell <- function(relations, later, correlation, direction) {
  source_error <- matrix(rnorm(N * later), N)
  D <- lapply(seq_len(relations), function(r) {
    y <- sqrt(V) * (sqrt(correlation) * source_error + sqrt(1 - correlation) * matrix(rnorm(N * later), N))
    high <- if (direction == "same" || r %% 2L) OFF else -OFF
    score(y, high) - score(y, -high)
  })
  data.frame(relations, later, correlation, direction, by_source = rejects(Reduce(`+`, D) / relations),
             by_relation = rejects(sapply(D, rowMeans)))
}
g <- expand.grid(relations = c(4L, 8L, 16L), later = c(10L, 20L), correlation = c(0, .2, .5),
                 direction = c("same", "mixed"), stringsAsFactors = FALSE)
res <- do.call(rbind, Map(cell, g$relations, g$later, g$correlation, g$direction))
write.csv(res, file.path(OUT, "shared-sources.csv"), row.names = FALSE)
cat("The CRPS test at .05 rejects in (Monte Carlo SE ", round(sqrt(.05 * .95 / N), 4), ")\n", sep = "")
print(res, row.names = FALSE)
