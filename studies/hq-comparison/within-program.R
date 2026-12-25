# hq-comparison, descriptive: written after the results were known, because three reviews of the record asked for it. protocol.md
# does not list these counts and they have no rule. Nothing is simulated here: the script reads the cell files of analysis.R.
#   Rscript studies/hq-comparison/within-program.R RUN OUT
# RUN is the output folder of analysis.R (with RUN/cells). It is only read. Writes OUT/within-program.csv and OUT/within-program.txt.
# One process, about 5 minutes. Parts 2 and 4 also read the tables of analysis.R in RUN.
args <- commandArgs(TRUE); stopifnot(length(args) == 2L); cells <- file.path(args[1], "cells")
R <- lapply(list.files(cells, "\\.rds$", full.names = TRUE), readRDS); stopifnot(length(R) == 1488L)
A <- do.call(rbind, lapply(R, function(r) rbind(r$study, r$meta))); STEPS <- 5; options(width = 170)
dir.create(args[2], showWarnings = FALSE, recursive = TRUE); out <- file(file.path(args[2], "within-program.txt"), "wb"); sink(out, split = TRUE)
cat("within-program.R: counts made after the results of the run were known. Rows: study = primary samples, meta = reviews.\n")

# Part 1. One program over time: does the trend of a score have the right sign? Writes OUT/within-program.csv.
#   path     the true change of the error from the first to the last period: the slope over the periods times five. .03 or more
#            counts as a change, the constant of sim2 and of the table rising-tq.csv. It is a convention. "all changed" holds the
#            improved and the worsened programs together, with and without drift.
#   drift    of the true effects of the relations, by the design of the scenario. In 2b its direction is random per relation.
#   effects  the change of the effects of the scored rows (root mean square); up to .01 counts as equal, as in the pairs of
#            trends of the protocol. Without drift this changes too, when a program adds relations with effects of another size.
#   right    the share of programs whose trend goes up when the program improved, and down when it got worse; a trend of exactly
#            0 counts one half. Empty for stable programs, for which no sign is right. rises: the share whose trend goes up.
#   mc_se    standard deviation over the programs, divided by the square root of their number. It ignores that the cells are
#            fixed, which can only make it too large.
SCORES <- c(hq = "t_hq", hq_scaled = "t_hq_scaled", hq_no_criterion = "t_hq_no_criterion", similarity = "t_similarity", cumulative_tq = "t_tq_slope",
            tq_change = "t_tq_change", crps = "t_crps", skill_crps = "t_skill_crps", log_score = "t_log_score")
A$rows <- paste(A$level, A$study)
A$drift <- ifelse(A$study == "2a" & A$scenario != "constant", paste(A$scenario, ifelse(A$scenario == "away", "from zero", "zero")), ifelse(A$scenario %in% c("D1", "D2", "P3"), "both directions", "none"))
A$path <- as.character(cut(STEPS * A$d_error, c(-Inf, -.03, .03, Inf), c("improved", "stable", "worsened")))
A$effects <- as.character(cut(STEPS * A$d_effect, c(-Inf, -.01, .01, Inf), c("shrink", "equal", "grow")))
one <- function(d, effects, changed = FALSE) {
  up <- (sign(as.matrix(d[SCORES])) + 1) / 2; m <- colMeans(up); path <- if (changed) "all changed" else d$path[1L]
  hit <- if (changed) abs(up - (d$path == "worsened")) else up; share <- colMeans(hit)
  data.frame(rows = d$rows[1L], drift = if (changed) "any" else d$drift[1L], path = path, effects = effects, score = names(SCORES), programs = nrow(d),
             right = switch(path, improved = , `all changed` = share, worsened = 1 - share, NA), rises = m, mc_se = apply(hit, 2L, stats::sd) / sqrt(nrow(d)), row.names = NULL)
}
by <- function(d, effects = NULL, changed = FALSE) {
  key <- paste(d$rows, if (!changed) d$drift, if (!changed) d$path, if (is.null(effects)) d$effects)
  lapply(split(d, key), function(g) one(g, if (is.null(effects)) g$effects[1L] else effects, changed))
}
changed <- A[A$path != "stable", ]
W <- do.call(rbind, c(by(A, "all"), by(A), by(changed, "all", TRUE), by(changed, NULL, TRUE)))
# The mean of the two shares, where both groups have 100 programs or more: a score that always goes up gets 1 and 0, and so .5.
key <- function(d) paste(d$rows, d$drift, d$effects, d$score); a <- W[W$path == "improved" & W$programs >= 100, ]; b <- W[W$path == "worsened" & W$programs >= 100, ]; b <- b[match(key(a), key(b)), ]
a <- transform(a, path = "mean of improved and worsened", programs = programs + b$programs, right = (right + b$right) / 2, rises = NA, mc_se = sqrt(mc_se^2 + b$mc_se^2) / 2)
W <- rbind(W, a[!is.na(a$right), ]); W <- W[order(W$rows, W$drift, W$path, match(W$effects, c("all", "shrink", "equal", "grow")), match(W$score, names(SCORES))), ]
utils::write.csv(W, file.path(args[2], "within-program.csv"), row.names = FALSE, na = "")
v <- W[W$effects == "all", ]; v$group <- paste(v$rows, "|", v$drift, "|", v$path); v$value <- ifelse(v$path == "stable", v$rises, v$right)
cat("\nPart 1. Share of programs whose trend has the right sign (stable: whose trend goes up), and programs\n")
print(cbind(round(stats::xtabs(value ~ group + factor(score, names(SCORES)), v), 3), programs = tapply(v$programs, v$group, max)))

# Part 2. Checks of the pairs, printed only. Pairs of one setting. count() gives for every tenth of the programs the number of
# pairs in the four sets and the number of right ones; tenths = FALSE takes all pairs of a setting, as one part.
A$root_mean_square <- sqrt(pmax(0, A$effect^2 - A$gain))                   # the error on the scale of squared errors
A$setting <- paste(A$tau, A$precision, A$late_freq, A$overlap); A$tenth <- (A$program - 1L) %% 10L
SETS <- c("all", "equal", "larger", "smaller")
count <- function(d, scores, truth = "error", trend = FALSE, limit = .01, same_cell = TRUE, tenths = TRUE) {
  part <- if (tenths) d$tenth else rep(0L, nrow(d)); y <- d[[paste0(if (trend) "d_", truth)]] * if (truth == "gain") 1 else -1
  e <- d[[if (trend) "d_effect" else "effect"]]; if (trend) limit <- limit / STEPS
  X <- as.matrix(d[paste0(if (trend) "t_" else "l_", scores)]); n <- matrix(0, 10L, 4L, dimnames = list(NULL, SETS)); z <- array(0, c(10L, 4L, length(scores)), list(NULL, SETS, scores))
  for (g in split(seq_len(nrow(d)), paste(d$setting, part))) {
    i <- g[rep(seq_len(length(g) - 1L), (length(g) - 1L):1L)]; j <- g[sequence((length(g) - 1L):1L, 2:length(g))]; t <- y[i] - y[j]
    k <- abs(t) > 1e-9 & (same_cell | d$cell[i] != d$cell[j]); i <- i[k]; j <- j[k]; t <- sign(t[k]); ahead <- (e[i] - e[j]) * t; p <- part[g[1L]] + 1L
    G <- cbind(1, abs(ahead) <= limit, ahead > limit, ahead < -limit)
    n[p, ] <- n[p, ] + colSums(G); z[p, , ] <- z[p, , ] + crossprod(G, (sign(X[i, , drop = FALSE] - X[j, , drop = FALSE]) * t + 1) / 2)
  }
  list(n = n[rowSums(n) > 0, , drop = FALSE], z = z[rowSums(n) > 0, , , drop = FALSE])
}
share <- function(k) apply(k$z, 2:3, sum) / colSums(k$n)                   # sets in rows, scores in columns
of <- function(level, study) A[A$level == level & A$study == study, ]
B <- of("study", "2b"); s <- c("hq", "hq_no_criterion", "crps", "expected_hq"); table_of <- function(...) { k <- count(B, s, ...); data.frame(round(share(k), 3), pairs = colSums(k$n)) }
cat("\nPart 2. Study rows of 2b, levels: pairs inside the tenths of the programs, as in pairs.csv\n"); print(table_of())
cat("\nAll pairs of a setting\n"); print(table_of(tenths = FALSE))
cat("\nEqual effects, how the pairs are formed, the truth and the limit for equal effects\n")
print(rbind(`inside the tenths, without pairs from one cell` = table_of(same_cell = FALSE)["equal", ], `all pairs, without pairs from one cell` = table_of(same_cell = FALSE, tenths = FALSE)["equal", ],
            `all pairs, mean absolute error, .0005` = table_of(limit = .0005, tenths = FALSE)["equal", ], `all pairs, root mean square error, .01` = table_of("root_mean_square", tenths = FALSE)["equal", ],
            `all pairs, root mean square error, .0005` = table_of("root_mean_square", limit = .0005, tenths = FALSE)["equal", ]))
# The same for both kinds of rows, 2b and 2bh, levels and trends, with rules 1 and 2 of the protocol on all pairs of a setting.
tab <- function(f) utils::read.csv(file.path(args[1], f)); P <- tab("pairs.csv"); P <- P[P$scope == "same setting", ]; M <- tab("mixing.csv"); H <- tab("best-hq.csv"); H <- H[H$scope == "same setting", ]
FORMS <- c("hq", "hq_positive", "hq_scaled", "hq_no_criterion", "tq_slope", "tq_scaled_slope"); LONG <- c("all", "equal effects", "better has larger effects", "better has smaller effects")
V <- do.call(rbind, lapply(c("study", "meta"), function(l) do.call(rbind, lapply(c("2b", "2bh"), function(u) do.call(rbind, lapply(c("level", "trend"), function(w) {
  forms <- c(FORMS, if (w == "level") c("tq", "tq_scaled", "tq_accumulated") else c("tq_change", "tq_scaled_change")); r <- paste(l, u)
  x <- share(count(of(l, u), c(forms, "crps"), trend = w == "trend", tenths = FALSE)); p <- P[P$rows == r & P$what == w, ]; m <- M[M$rows == r & M$what == w, ]; m <- m[match(forms, m$score), ]; stopifnot(!anyNA(m$score))
  run <- matrix(p$value[match(outer(LONG, colnames(x), paste), paste(p$pairs_of, p$score))], 4L, dimnames = dimnames(x))
  rule1 <- (x["equal", forms] - 2 * m$equal_se > .5) == m$informative & (x["smaller", forms] + 2 * m$smaller_se < .5) == m$turned_round
  best <- x[, "crps"] - apply(x[, forms], 1L, max); h <- H[H$rows == r & H$what == w, ]; h <- h$verdict[match(LONG, h$pairs_of)]
  rule2 <- ifelse(best > .02, "accuracy score better", ifelse(best < -.02, "HQ better", "no difference that counts")) == h
  data.frame(rows = r, what = w, set = SETS, round(cbind(hq = x[, "hq"], hq_run = run[, "hq"], no_criterion = x[, "hq_no_criterion"], no_criterion_run = run[, "hq_no_criterion"], crps = x[, "crps"], crps_run = run[, "crps"],
             largest_shift = apply(abs(x - run), 1L, max)), 3), forms = length(forms), same_rule1 = sum(rule1), same_rule2 = rule2, row.names = NULL)
}))))))
cat("\nAll pairs of a setting against the pairs of the run (_run). largest_shift: over all HQ and TQ forms and the CRPS. same_rule1: forms with the same verdict under rule 1, with the SEs\n",
    "of the run. same_rule2: the same verdict on the best form against the CRPS, by the limit of .02 only\n", sep = ""); print(V, row.names = FALSE)

# Part 3. Details, printed only.
cat("\nPart 3. Cumulative TQ where the predictions do no better than zero, study rows: share of programs in which it rises, stays exactly the same, and falls\n")
for (x in list(c("2bh", "S3"), c("2a", "toward"))) { u <- sign(A$t_tq_slope[A$level == "study" & A$study == x[1] & A$scenario == x[2]]); cat(x, format(c(mean(u > 0), mean(u == 0), mean(u < 0)), digits = 3), "\n") }
cat("\nPrograms in which cumulative TQ did not rise, and the share of them in which the predictions still did better than zero (true gain above 0)\n")
N <- A[A$t_tq_slope <= 0, ]; N$better <- N$gain > 0; x <- stats::aggregate(N["better"], N["rows"], mean); x$programs <- stats::aggregate(N["better"], N["rows"], length)$better; print(x, digits = 3, row.names = FALSE)
cat("\nPrograms by scenario and true path of the error, study rows\n"); x <- A[A$level == "study", ]; print(table(paste(x$study, x$scenario), x$path))
rises <- function(d, by) { d$hq <- (sign(d$t_hq) + 1) / 2; d$crps <- (sign(d$t_crps) + 1) / 2; y <- stats::aggregate(d[c("hq", "crps")], d[by], mean); y$programs <- stats::aggregate(d["hq"], d[by], length)$hq; print(y, digits = 2, row.names = FALSE) }
S <- A[A$path == "stable" & A$drift == "none", ]; cat("\nStable programs without drift: share in which HQ per test and the CRPS go up, by the share of samples that reviews reuse and by the path of the precision\n")
rises(S[S$study == "2b", ], c("rows", "overlap")); rises(S[S$study == "2a", ], c("rows", "precision"))
cat("\nPrograms of 2a that got worse with drift away from zero: the same by the path of the precision\n"); rises(A[A$study == "2a" & A$scenario == "away", ], c("rows", "precision"))

# Part 4. The truth "gain over a prediction of zero" in 2bh, printed only. analysis.R counted it for 2b alone. The same tenths and
# sets as in the run. This truth, the mean of theta^2 - b^2, is twice the expected scaled HQ, so expected_hq is always right.
s <- c("hq", "hq_scaled", "hq_no_criterion", "crps", "skill_crps", "expected_hq"); O <- tab("other-truths.csv"); O <- O[O$truth == "gain" & O$scope == "same setting", ]; gap <- 0
cat("\nPart 4. Which program gains more over a prediction of zero? Pairs inside the tenths. SE and hq_minus_crps from the ten tenths\n")
G <- do.call(rbind, lapply(c("study", "meta"), function(l) do.call(rbind, lapply(c("2b", "2bh"), function(u) do.call(rbind, lapply(c("level", "trend"), function(w) {
  k <- count(of(l, u), s, "gain", w == "trend"); x <- share(k); r <- paste(l, u); each <- sweep(k$z, 1:2, k$n, `/`)
  if (u == "2b") { o <- O[O$rows == r & O$what == w, ]; gap <<- max(gap, abs(x - o$value[match(outer(LONG, s, paste), paste(o$pairs_of, o$score))])) }
  d <- each[, , "hq"] - each[, , "crps"]; data.frame(rows = r, what = w, set = SETS, pairs = colSums(k$n), round(x, 3), largest_se = round(apply(apply(each, 2:3, stats::sd), 1L, max) / sqrt(10), 4),
             hq_minus_crps = round(x[, "hq"] - x[, "crps"], 3), its_se = round(apply(d, 2L, stats::sd) / sqrt(10), 4), row.names = NULL)
}))))))
print(G, row.names = FALSE); cat("Largest difference of the rows of 2b from other-truths.csv:", format(gap, digits = 1), "\n")

# Part 5. Three checks of the text, printed only. S3 is the scenario of 2bh with predictions of about zero. The same tenths and
# sets as in the run. up: the share of stable programs that a score equal to the true error would show going up (no change: one half).
cat("\nPart 5. 2bh without scenario S3: which program is more accurate (error), and which gains more over a prediction of zero (gain)?\n")
print(do.call(rbind, lapply(c("study", "meta"), function(l) do.call(rbind, lapply(c("error", "gain"), function(y) do.call(rbind, lapply(c("level", "trend"), function(w) {
  d <- of(l, "2bh"); k <- count(d[d$scenario != "S3", ], c("hq", "hq_scaled", "hq_no_criterion", "crps"), y, w == "trend")
  data.frame(rows = paste(l, "2bh"), truth = y, what = w, set = SETS, pairs = colSums(k$n), round(share(k), 3), row.names = NULL)
})))))), row.names = FALSE)
cat("\nShare of programs in which cumulative TQ rises, by the true gain over a prediction of zero over all scored rows, and programs\n")
N <- data.frame(rows = A$rows, gain = ifelse(A$gain > 0, "above 0", "0 or below"), rises = A$t_tq_slope > 0); x <- stats::aggregate(rises ~ gain + rows, N, mean)
x$programs <- stats::aggregate(rises ~ gain + rows, N, length)$rises; print(x, digits = 3, row.names = FALSE)
cat("\nStable programs: the share that a score equal to the true error would show going up\n")
S <- A[A$path == "stable", ]; S$up <- (1 - ifelse(abs(S$d_error) < 1e-9, 0, sign(S$d_error))) / 2
print(stats::aggregate(up ~ drift + rows, S, function(v) round(mean(v), 3)), row.names = FALSE); sink(); close(out)
