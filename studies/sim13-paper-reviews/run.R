# sim13-paper-reviews: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim13-paper-reviews/run.R OUT [workers]
# Writes OUT/rates.csv, OUT/ignored.csv and OUT/verdict.txt. SIM13_TRY = programs per cell, for a test of the code with other programs.
# Finished blocks are kept in OUT/blocks, so a stopped run goes on where it was.
args <- commandArgs(TRUE); dest <- args[1]; cores <- if (length(args) > 1) as.integer(args[2]) else 4L
stopifnot(!is.na(dest)); dir.create(file.path(dest, "blocks"), showWarnings = FALSE, recursive = TRUE)
TRY <- as.integer(Sys.getenv("SIM13_TRY", "0")); N <- if (TRY) TRY else 1200L; N2 <- 5L * N; START <- if (TRY) 14e6L else 13e6L; DRAWS <- 400L
YR <- c(2000, 2008, 2016); S <- .05

cells <- function(...) expand.grid(..., stringsAsFactors = FALSE)
CELL <- rbind(cells(reviews = c("one per paper", "allowed for"), n = c(9L, 18L, 36L), tau = c(.05, .15), cor = c(.5, .9)),
              cells(reviews = "ignored", n = 9L, tau = c(.05, .15), cor = .5))

draw13 <- function(papers, each, g) .3 + rep(stats::rnorm(papers, 0, sqrt(g$cor) * g$tau), each = each) +   # paper effect, then
  stats::rnorm(papers * each, 0, sqrt((1 - g$cor) * g$tau^2 + S^2))                                          # sample effect and error
program13 <- function(g, i, l) {                              # program i of cell l
  set.seed(START + i, kind = "L'Ecuyer-CMRG"); stats::runif(l)
  paper <- rep(seq_len(g$n / 3L), each = 3L)
  data <- data.frame(sample_id = paste0("s", seq_along(paper)), paper_id = paste0("p", paper), relation = "r", year = 2017 + paper %% 4,
                     estimate = draw13(g$n / 3L, 3L, g), se = S)
  reviews <- do.call(rbind, lapply(1:3, function(c) {
    each <- if (g$reviews == "one per paper") 1L else 3L
    y <- draw13(10L * c, each, g); k <- length(y); t2 <- tau2_estimate(y, rep(S^2, k), "DL")
    v <- S^2 + t2 * if (g$reviews == "allowed for") 1 + 2 * g$cor else 1
    data.frame(review_id = paste0("R", c), relation = "r", year = YR[c], cutoff_year = YR[c], estimate = mean(y), se = sqrt(v / k),
               tau = sqrt(t2), k = k, model = "random", kind = "review")
  }))
  list(data = data, reviews = reviews)
}
rates13 <- function(q) {
  r <- function(p) mean(p[!is.na(p)] <= .05)
  c(relation_crps = r(q$relations$p_stable_crps), relation_log = r(q$relations$p_stable_log), pair_crps = r(q$pairs$p_stable_crps),
    pair_log = r(q$pairs$p_stable_log), change = r(q$pairs$change_p), reference_crps = r(q$reviews$p_stable_crps),
    reference_log = r(q$reviews$p_stable_log))
}
one13 <- function(i, l) {
  g <- CELL[l, ]; x <- program13(g, i, l)
  known <- suppressWarnings(qtp_reviews(x$data, x$reviews, membership = FALSE, tau = g$tau, paper_cor = g$cor))
  if (g$reviews == "ignored") return(c(true = rates13(qtp_progress(known, draws = 0))["change"]))
  fit <- suppressWarnings(qtp_reviews(x$data, x$reviews, membership = FALSE))
  c(true = rates13(qtp_progress(known, draws = DRAWS, seed = i)), estimated = rates13(qtp_progress(fit, draws = DRAWS, seed = i)))
}
block13 <- function(t) {                                      # programs from:to of one cell: means are taken later
  file <- file.path(dest, "blocks", sprintf("%03d-%05d.rds", t$l, t$from))
  if (file.exists(file)) return(readRDS(file))
  x <- do.call(rbind, lapply(t$from:t$to, function(i) tryCatch(one13(i, t$l), error = function(e) NA_real_)))
  out <- data.frame(l = t$l, test = colnames(x), programs = colSums(!is.na(x)), sum = colSums(x, na.rm = TRUE),
                    sq = colSums(x^2, na.rm = TRUE), failed = nrow(x) - max(colSums(!is.na(x))))
  rownames(out) <- NULL; saveRDS(out, file); out
}

plan13 <- function(l, from, to) { p <- cells(l = l, from = seq(from, to, by = 100L)); p$to <- pmin(p$from + 99L, to); p }
right <- which(CELL$reviews != "ignored")
plan <- rbind(plan13(right, 1L, N), plan13(setdiff(seq_len(nrow(CELL)), right), 1L, 4L * N)); plan <- plan[order(plan$from, plan$l), ]
cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(d) { setwd(d); suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)); NULL }, getwd()))
parallel::clusterExport(cl, c("dest", "START", "DRAWS", "YR", "S", "CELL", "draw13", "program13", "rates13", "one13", "block13"))
work <- function(plan) do.call(rbind, parallel::clusterApplyLB(cl, split(plan, seq_len(nrow(plan))), block13))
total <- function(x) {
  a <- stats::aggregate(cbind(programs, sum, sq, failed) ~ l + test, x, sum); a$rate <- a$sum / a$programs
  a$mc_se <- sqrt(pmax(0, a$sq / a$programs - a$rate^2) / a$programs); a$lower <- a$rate - 2 * a$mc_se; a
}
x <- work(plan); a <- total(x)
more <- unique(a$l[startsWith(a$test, "estimated") & a$rate + 2 * a$mc_se > .075])                           # not clearly below .075: stage 2
if (length(more)) { x <- rbind(x, work(plan13(more, N + 1L, N2))); a <- total(x) }
parallel::stopCluster(cl)
A <- cbind(CELL[a$l, ], version = sub("[.].*", "", a$test), test = sub("^[^.]*[.]", "", a$test), a[c("programs", "rate", "mc_se", "lower")])
I <- A[A$reviews == "ignored", ]; A <- A[A$reviews != "ignored", ]
I$exact <- 2 * stats::pnorm(-stats::qnorm(.975) * sqrt((S^2 + I$tau^2) / (S^2 + 2 * I$tau^2)))
utils::write.csv(A, file.path(dest, "rates.csv"), row.names = FALSE); utils::write.csv(I, file.path(dest, "ignored.csv"), row.names = FALSE)
sink(file.path(dest, "verdict.txt"), split = TRUE); options(width = 170); show <- function(d) print(format(d, digits = 3), row.names = FALSE)
g1 <- !sum(a$failed); g2 <- all(abs(I$rate - I$exact) <= 3 * I$mc_se)
cat("Gate 1, no program failed:", if (g1) "passed" else "FAILED", "\nGate 2, reviews that ignore the dependence meet the calculation:", if (g2) "passed" else "FAILED", "\n")
show(I[c("tau", "programs", "rate", "mc_se", "exact")]); cat(N, "programs per cell;", length(more), "cells with", N2, "\n")
key <- function(d) paste(d$reviews, d$n, d$tau, d$cor); T0 <- A[A$version == "true", ]; E1 <- A[A$version == "estimated", ]
off <- T0[T0$lower > .075, ]; cat("\nRule 2. True tau and paper_cor: above .075 in", nrow(off), "of", nrow(T0), "tests\n"); show(utils::head(off[order(-off$rate), ], 15L))
E1 <- E1[!key(E1) %in% key(off), ]; bad <- E1[E1$lower > .075, ]
cat("\nRule 1. The package's tests: above .075 in", nrow(bad), "of", nrow(E1), "tests\n"); show(utils::head(bad[order(-bad$rate), ], 20L))
cat("The ten largest rates of the package's tests\n"); show(utils::head(E1[order(-E1$rate), ], 10L))
cat("The largest rate by number of samples, correlation and tau\n"); show(stats::aggregate(rate ~ version + n + cor + tau, A, max))
cat("\nRECORD:", if (!(g1 && g2)) "void" else if (!nrow(bad)) "rule 1 met (the repair holds its level)" else
  if (all(bad$n == 9L)) "rule 1 met with more than 9 samples (3 papers)" else "rule 1 not met", "\n"); sink()
