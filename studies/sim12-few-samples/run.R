# sim12-few-samples: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim12-few-samples/run.R OUT [workers]
# Writes OUT/rates.csv, OUT/shared.csv, OUT/exact.csv and OUT/verdict.txt. SIM12_TRY = programs per cell, for a test of the code with
# other programs. Finished blocks are kept in OUT/blocks, so a stopped run goes on where it was.
args <- commandArgs(TRUE); dest <- args[1]; cores <- if (length(args) > 1) as.integer(args[2]) else 4L
stopifnot(!is.na(dest)); dir.create(file.path(dest, "blocks"), showWarnings = FALSE, recursive = TRUE)
TRY <- as.integer(Sys.getenv("SIM12_TRY", "0")); N <- if (TRY) TRY else 1200L; N2 <- 5L * N; START <- if (TRY) 5e4L else 0L; DRAWS <- 400L
YR <- c(2000, 2008, 2016)

cells <- function(...) expand.grid(..., stringsAsFactors = FALSE)
CELL <- rbind(
  cbind(arm = "size", cells(members = "none", n = c(3L, 5L, 10L, 20L, 40L), tau = c(0, .05, .15), se = c("equal", "unequal"))),
  cbind(arm = "size", cells(members = c("half", "all"), n = c(5L, 10L, 20L, 40L), tau = c(0, .05, .15), se = c("equal", "unequal"))),
  cbind(arm = "papers", cells(members = c("none", "all"), n = c(9L, 18L, 36L), tau = c(.05, .15), se = "equal")),
  cbind(arm = "change", cells(members = c("none", "all"), n = c(10L, 20L, 40L), tau = c(.05, .15), se = "equal")))
SHARED <- cells(reviews = c(3L, 5L, 8L), sizes = c("growing", "equal", "first large"), shares = c("nested", "later only"))
EXACT <- data.frame(n = c(5L, 10L, 20L))

pool12 <- function(y, s) {                                    # a random-effects review with its own DerSimonian-Laird tau
  t2 <- if (length(y) > 1L) tau2_estimate(y, s^2, "DL") else 0
  w <- 1 / (s^2 + t2); c(estimate = sum(w * y) / sum(w), se = sqrt(1 / sum(w)), tau = sqrt(t2))
}
program12 <- function(g, i, l) {                              # program i of cell l
  set.seed(START + i, kind = "L'Ecuyer-CMRG"); stats::runif(l)
  each <- if (g$arm == "papers") 3L else 1L; rho <- if (g$arm == "papers") .5 else 0
  P <- g$n / each; later <- if (g$members == "none") P else max(if (each == 1L) 2 else 1, round(P / 3)); m <- P - later
  top <- ceiling(m * (1:3) / 3)                               # papers pooled by review 1, 2, 3
  first <- vapply(seq_len(P), function(p) if (p > m) NA_integer_ else which(p <= top)[1L], 1L)
  se <- function(k) if (g$se == "equal") rep(.05, k) else stats::runif(k, .02, .15)
  shift <- function(c) if (g$arm == "change" && c == 1L) -.2 else 0
  draw <- function(papers, c) {                               # samples of new papers: paper effect, sample effect, sampling error
    s <- se(papers * each)
    list(y = .3 + shift(c) + rep(stats::rnorm(papers, 0, sqrt(rho) * g$tau), each = each) +
           stats::rnorm(papers * each, 0, sqrt((1 - rho) * g$tau^2 + s^2)), s = s)
  }
  x <- draw(P, 0L); paper <- rep(seq_len(P), each = each); f <- first[paper]
  if (g$arm == "change") x$y <- x$y - .2 * (f %in% 1L)
  data <- data.frame(sample_id = paste0("s", seq_along(paper)), paper_id = paste0("p", paper), relation = "r",
                     year = ifelse(is.na(f), 2017 + paper %% 4, YR[f] - 1), estimate = x$y, se = x$s,
                     pooled_in = vapply(f, function(j) if (is.na(j)) NA_character_ else paste0("R", j:3, collapse = ";"), ""))
  reviews <- do.call(rbind, lapply(1:3, function(c) {
    use <- !is.na(f) & f <= c; y <- x$y[use]; s <- x$s[use]
    new <- switch(g$members, none = 10L * c, half = as.integer(top[c]), all = 0L)
    if (new) { u <- draw(new, c); y <- c(y, u$y); s <- c(s, u$s) }
    p <- pool12(y, s)
    data.frame(review_id = paste0("R", c), relation = "r", year = YR[c], cutoff_year = YR[c], estimate = p[["estimate"]], se = p[["se"]],
               tau = p[["tau"]], k = length(y), model = "random", kind = "review")
  }))
  list(data = data, reviews = reviews, membership = if (g$members == "none") FALSE)
}
rates12 <- function(q) {
  r <- function(p) mean(p[!is.na(p)] <= .05)
  c(relation_crps = r(q$relations$p_stable_crps), relation_log = r(q$relations$p_stable_log), pair_crps = r(q$pairs$p_stable_crps),
    pair_log = r(q$pairs$p_stable_log), change = r(q$pairs$change_p), reference_crps = r(q$reviews$p_stable_crps),
    reference_log = r(q$reviews$p_stable_log))
}
both12 <- function(x, seed, draws = DRAWS) {                  # known: tau taken as known, at the same estimate; estimated: the package's test
  fit <- suppressWarnings(qtp_reviews(x$data, x$reviews, membership = x$membership))
  known <- fit; known$linear$r$tau_samples <- NA_integer_     # what a supplied tau of the same size gives (gate 3)
  c(known = rates12(qtp_progress(known, draws = draws, seed = seed)), estimated = rates12(qtp_progress(fit, draws = draws, seed = seed)))
}
shared12 <- function(g, i, l) {                               # reviews that share unseen members; tau known, one sample per paper
  set.seed(START + i, kind = "L'Ecuyer-CMRG"); stats::runif(1000L + l)
  R <- g$reviews; v <- .1^2 + .1^2
  k <- switch(g$sizes, growing = round(seq(10, 30, length.out = R)), equal = rep(20L, R), `first large` = c(50L, round(seq(15, 25, length.out = R - 1L))))
  own <- stats::rnorm(k[1L], .3, sqrt(v)); chain <- stats::rnorm(max(k), .3, sqrt(v))
  if (g$shares == "nested") { chain <- stats::rnorm(max(k), .3, sqrt(v)); own <- chain[seq_len(k[1L])] }
  means <- c(mean(own), vapply(k[-1L], function(z) mean(chain[seq_len(z)]), 0))
  year <- 2000 + 2 * seq_len(R); last <- max(year)
  data <- data.frame(sample_id = paste0("s", 1:24), paper_id = paste0("p", 1:24), relation = "r",
                     year = rep(seq(year[2L] + 1, last + 1, length.out = 6L), each = 4L), estimate = stats::rnorm(24L, .3, sqrt(v)), se = .1)
  data$year <- ceiling(data$year)
  reviews <- data.frame(review_id = paste0("R", seq_len(R)), relation = "r", year = year, cutoff_year = year, estimate = means,
                        se = sqrt(v / k), tau = .1, k = k, model = "random", kind = "review")
  fit <- suppressWarnings(qtp_reviews(data, reviews, membership = FALSE, tau = .1, reference = "none"))
  unlist(lapply(c(successive = "successive", first = "first", all = "all"), function(p) {
    q <- qtp_progress(fit, pairs = p, draws = DRAWS, seed = i)
    c(relation = mean(q$relations$p_stable_crps <= .05), pair = mean(q$pairs$p_stable_crps <= .05), change = mean(q$pairs$change_p <= .05))
  }))
}
same12 <- function(l) all(vapply(1:3, function(i) {             # gate 3: a supplied tau gives the p-values of the version 'known'
  x <- program12(CELL[l, ], 9e5L + i, l); fit <- suppressWarnings(qtp_reviews(x$data, x$reviews, membership = x$membership))
  known <- fit; known$linear$r$tau_samples <- NA_integer_
  supplied <- suppressWarnings(qtp_reviews(x$data, x$reviews, membership = x$membership, tau = fit$tau_gen[["r"]]))
  a <- qtp_progress(known, draws = 200L, seed = i); b <- qtp_progress(supplied, draws = 200L, seed = i)
  isTRUE(all.equal(a[c("pairs", "relations", "reviews")], b[c("pairs", "relations", "reviews")], tolerance = 1e-8))
}, NA))
exact12 <- function(n, i) {                                   # SEs near 0 against tau, no members in the data: the size is known exactly
  set.seed(START + i, kind = "L'Ecuyer-CMRG"); stats::runif(2000L + n)
  y <- stats::rnorm(n, .3, .15); m <- stats::rnorm(3L, .3, .15 / sqrt(10 * 1:3))
  x <- list(data = data.frame(sample_id = paste0("s", 1:n), paper_id = paste0("p", 1:n), relation = "r", year = 2017, estimate = y, se = 1e-4),
            reviews = data.frame(review_id = paste0("R", 1:3), relation = "r", year = YR, cutoff_year = YR, estimate = m, se = .15 / sqrt(10 * 1:3),
                                 tau = .15, k = 10 * 1:3, model = "random", kind = "review"), membership = FALSE)
  both12(x, i, draws = 0)[c("known.change", "estimated.change")]
}
block12 <- function(t) {                                      # programs from:to of one cell: means are taken later
  file <- file.path(dest, "blocks", sprintf("%s-%03d-%05d.rds", t$part, t$l, t$from))
  if (file.exists(file)) return(readRDS(file))
  one <- switch(t$part, A = function(i) both12(program12(CELL[t$l, ], i, t$l), i), B = function(i) shared12(SHARED[t$l, ], i, t$l),
                C = function(i) exact12(EXACT$n[t$l], i))
  x <- do.call(rbind, lapply(t$from:t$to, function(i) tryCatch(one(i), error = function(e) structure(NA_real_, message = conditionMessage(e)))))
  out <- data.frame(part = t$part, l = t$l, test = colnames(x), programs = colSums(!is.na(x)), sum = colSums(x, na.rm = TRUE),
                    sq = colSums(x^2, na.rm = TRUE), failed = nrow(x) - max(colSums(!is.na(x))))
  if (ncol(x) > 7L && t$part == "A") {                        # the paired difference between the two versions
    d <- x[, 8:14] - x[, 1:7]
    out <- rbind(out, data.frame(part = "A", l = t$l, test = sub("^estimated", "difference", colnames(d)), programs = colSums(!is.na(d)),
                                 sum = colSums(d, na.rm = TRUE), sq = colSums(d^2, na.rm = TRUE), failed = 0))
  }
  rownames(out) <- NULL; saveRDS(out, file); out
}

plan12 <- function(part, l, from, to) { p <- cells(part = part, l = l, from = seq(from, to, by = 100L)); p$to <- pmin(p$from + 99L, to); p }
plan <- rbind(plan12("A", seq_len(nrow(CELL)), 1L, N), plan12("B", seq_len(nrow(SHARED)), 1L, N), plan12("C", seq_len(nrow(EXACT)), 1L, 4L * N))
plan <- plan[order(plan$from, plan$part, plan$l), ]
cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(d) { setwd(d); suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE)); NULL }, getwd()))
parallel::clusterExport(cl, c("dest", "START", "DRAWS", "YR", "CELL", "SHARED", "EXACT", "pool12", "program12", "rates12", "both12", "shared12", "same12", "exact12", "block12"))
work <- function(plan) do.call(rbind, parallel::clusterApplyLB(cl, split(plan, seq_len(nrow(plan))), block12))
total <- function(x) {
  a <- stats::aggregate(cbind(programs, sum, sq, failed) ~ part + l + test, x, sum); a$rate <- a$sum / a$programs
  a$mc_se <- sqrt(pmax(0, a$sq / a$programs - a$rate^2) / a$programs); a$lower <- a$rate - 2 * a$mc_se; a
}
g3 <- all(unlist(parallel::clusterApplyLB(cl, seq_len(nrow(CELL)), same12)))
x <- work(plan); a <- total(x)
near <- a[a$part == "A" & startsWith(a$test, "estimated") & a$rate + 2 * a$mc_se > .075, ]   # not clearly below .075: stage 2
more <- unique(near$l[CELL$arm[near$l] != "change" & CELL$n[near$l] >= 5L])
if (length(more)) { x <- rbind(x, work(plan12("A", more, N + 1L, N2))); a <- total(x) }
parallel::stopCluster(cl)
A <- a[a$part == "A", ]; A <- cbind(CELL[A$l, ], version = sub("[.].*", "", A$test), test = sub(".*[.]", "", A$test), A[c("programs", "rate", "mc_se", "lower")])
B <- a[a$part == "B", ]; B <- cbind(SHARED[B$l, ], pairs = sub("[.].*", "", B$test), test = sub(".*[.]", "", B$test), B[c("programs", "rate", "mc_se", "lower")])
C <- a[a$part == "C", ]; C <- data.frame(n = EXACT$n[C$l], version = sub("[.].*", "", C$test), programs = C$programs, rate = C$rate, mc_se = C$mc_se)
C$exact <- ifelse(C$version == "known", 2 * stats::pt(-stats::qnorm(.975), C$n - 1), .05)
save <- function(d, f) utils::write.csv(d, file.path(dest, f), row.names = FALSE); save(A, "rates.csv"); save(B, "shared.csv"); save(C, "exact.csv")
sink(file.path(dest, "verdict.txt"), split = TRUE); options(width = 170); show <- function(d) print(format(d, digits = 3), row.names = FALSE)
g1 <- !sum(a$failed); g2 <- all(abs(C$rate - C$exact) <= 3 * C$mc_se)
cat("Gate 1, no program failed:", if (g1) "passed" else "FAILED", "\nGate 2, exact sizes met:", if (g2) "passed" else "FAILED",
    "\nGate 3, a supplied tau gives the version 'known':", if (g3) "passed" else "FAILED", "\n"); show(C)
cat(N, "programs per cell;", length(more), "cells with", N2, "\n")
null <- A[A$arm != "change", ]; bad <- function(v, min) { d <- null[null$version == v & null$n >= min & null$lower > .075, ]; d[order(-d$rate), ] }
k <- bad("known", 10L); e <- bad("estimated", 5L); cells_of <- function(v, min) sum(null$version == v & null$n >= min)
cat("\nRule 1. Tau taken as known: above .075 in", nrow(k), "of", cells_of("known", 10L), "tests with 10 or more samples\n"); show(utils::head(k, 15L))
cat("\nRule 2. Tau as estimated: above .075 in", nrow(e), "of", cells_of("estimated", 5L), "tests with 5 or more samples\n"); show(utils::head(e, 15L))
top <- null[null$version == "estimated" & null$n >= 5L, ]; cat("The ten largest rates of the repaired tests\n"); show(utils::head(top[order(-top$rate), ], 10L))
cat("Three samples\n"); t3 <- null[null$n == 3L & null$version != "difference", ]; show(stats::aggregate(rate ~ version + test, t3, max))
ch <- A[A$arm == "change" & A$n >= 20L & A$version == "difference", ]; cost <- ch[ch$rate + 2 * ch$mc_se < -.05, ]
cat("\nRule 3. Loss of power above .05 with 20 or more samples:", nrow(cost), "of", nrow(ch), "tests\n"); show(utils::head(ch[order(ch$rate), ], 6L))
cat("\nRule 4. Reviews that share unseen members, tau known\n"); show(stats::aggregate(rate ~ reviews + shares + pairs + test, B, max))
cat("\nRECORD:", if (!(g1 && g2 && g3)) "void" else paste0("rule 1 ", if (nrow(k)) "met (repair needed)" else "not met", "; rule 2 ", if (nrow(e)) "not met" else "met (repair holds its level)",
    "; rule 3 ", if (nrow(cost)) "cost above .05" else "cost within .05"), "\n"); sink()
