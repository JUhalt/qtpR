# hq-comparison: see protocol.md. Usage, from the repository root:
#   Rscript studies/hq-comparison/analysis.R STORE OUT [workers]
# STORE is the folder with the stored cell files of sim2-validation (one folder per study: 2a, 2b, 2bh). It is only read.
# Writes the tables of protocol.md and verdict.txt to OUT. Finished cells are kept in OUT/cells, so a stopped run goes on
# where it was. HQC_TRY = 1: a test of the code with programs of the calibration streams, which the study does not use;
# it prints the gates and the time, and tabulates only planted scores.
args <- commandArgs(TRUE); STORE <- args[1]; dest <- args[2]; cores <- if (length(args) > 2) as.integer(args[3]) else 2L
stopifnot(!is.na(STORE), !is.na(dest)); dir.create(file.path(dest, "cells"), showWarnings = FALSE, recursive = TRUE)
TRY <- Sys.getenv("HQC_TRY") == "1"
SEED <- 20261224L; BATCHES <- 10L; CALIPER <- .01; NP <- 6L
PROGRAMS <- 20L                                                          # redrawn: the first programs of every stored cell
STORED <- 21:220                                                         # check: other programs of 2b, stored columns only
CELLS <- c(`2b` = 960L, `2a` = 144L, `2bh` = 384L)
FROZEN <- "studies/sim2-validation/R"                                    # the generators of sim2, not changed
start <- proc.time()[[3]]

# ---- scores of the programs of one cell ------------------------------------------------------------------------------------

ecrps <- function(b, sd, V) {                                            # expected CRPS of N(theta + b, sd^2) when y ~ N(theta, V)
  s <- sqrt(sd^2 + V); s * sqrt(2 / pi) * exp(-b^2 / (2 * s^2)) + b * (1 - 2 * stats::pnorm(-b / s)) - sd / sqrt(pi)
}
rows_of <- function(P, level) {                                          # all rows of all programs, with their scores
  col <- c("relation", "year", "period", "estimate", "se", "mu", "delta", "delta_se", "anchor_year", "anchor_type", "anchor_id")
  d <- do.call(rbind, lapply(seq_along(P), function(i) {
    x <- P[[i]][[c(study = "samples", meta = "meta")[[level]]]]
    cbind(program = i, x[col], source = if (level == "meta") x$source_id else NA_character_)
  }))
  key <- paste(d$program, d$relation); tau <- unname(qtp_tau(d$estimate, d$se, key)[key]); stopifnot(!anyNA(tau))
  own <- rep(FALSE, nrow(d)); share <- 0                                 # does the row's own checkpoint set the commitment?
  if (level == "meta") {
    ids <- strsplit(ifelse(is.na(d$anchor_id), "", d$anchor_id), ";", fixed = TRUE)
    own <- mapply(`%in%`, d$source, ids); share <- ifelse(d$anchor_type == "theory_derived", 0, 1 / pmax(1L, lengths(ids)))
  }
  sd <- sqrt(d$delta_se^2 + share * tau^2)
  a <- qtp_accuracy(d$estimate, d$se, d$delta, sd, tau); h <- qtp_hq(d$estimate, d$se, d$delta)
  m <- s <- rep(NA_real_, nrow(d))                                       # the reference: the pool of all strictly earlier rows
  for (i in split(seq_len(nrow(d)), key)) {
    e <- i[order(d$year[i])]; w <- 1 / (d$se[e]^2 + tau[e]^2)
    k <- findInterval(d$year[i] - 1L, d$year[e]); ok <- k > 0L
    m[i[ok]] <- (cumsum(w * d$estimate[e]) / cumsum(w))[k[ok]]; s[i[ok]] <- sqrt(1 / cumsum(w))[k[ok]]
  }
  has <- !is.na(m); r <- qtp_accuracy(d$estimate, d$se, ifelse(has, m, 0), ifelse(has, s, 0), tau); r[!has, ] <- NA
  b <- d$delta - d$mu
  # Every score is written so that higher is better.
  x <- cbind(hq = h$hq_signed, hq_positive = h$hq_positive, hq_scaled = h$signed_scaled, hq_no_criterion = h$log_lr * d$se^2,
             crps = -a$crps, log_score = a$log_score, absolute_error = -h$absolute_error, squared_error = -h$signed_error^2,
             similarity = as.numeric(d$delta / d$estimate >= .8 & d$delta / d$estimate <= 1.2),   # accepted by the index of Witte, Stanciu and Zenker (2022)
             skill_crps = r$crps - a$crps, skill_log = a$log_score - r$log_score,
             lr = h$log_lr, error = abs(b), error2 = b^2, theta = abs(d$mu), theta2 = d$mu^2, covered = a$covered_95)
  list(d = d, x = x, keep = !own & d$year > d$anchor_year, b = b, sd = sd)
}
slope <- function(M) {                                                   # least-squares slope on the period, periods without rows left out
  P <- matrix(seq_len(ncol(M)), nrow(M), ncol(M), byrow = TRUE); P[is.na(M)] <- NA
  P <- P - rowMeans(P, na.rm = TRUE); rowSums(P * M, na.rm = TRUE) / rowSums(P^2, na.rm = TRUE)
}
features <- function(P, level, tau_true) {                               # one row per program: levels and trends
  q <- rows_of(P, level); N <- length(P); k <- q$keep; x <- q$x[k, ]; d <- q$d[k, ]
  x <- cbind(x, expected_hq = (x[, "theta2"] - x[, "error2"]) / 2)
  if (level == "meta") x <- cbind(x, expected_crps = NA_real_, crps_true_tau = NA_real_) else {   # expected CRPS with the true tau, and the observed one for gate 3
    V <- d$se^2 + tau_true^2; s <- sqrt(V + q$sd[k]^2)
    x <- cbind(x, expected_crps = -ecrps(q$b[k], s, V), crps_true_tau = -qtp_accuracy(d$estimate, d$se, d$delta, q$sd[k], tau_true)$crps)
  }
  cell <- factor((d$program - 1L) * NP + d$period, seq_len(N * NP))        # program by period
  sum_of <- function(v) {
    v[is.na(v)] <- 0; s <- rowsum(v, cell); out <- matrix(0, N * NP, ncol(v), dimnames = list(NULL, colnames(v))); out[as.integer(rownames(s)), ] <- s; out
  }
  S <- sum_of(x); n <- sum_of(1 * !is.na(x)); wide <- function(v) matrix(v, N, NP, byrow = TRUE)
  over <- function(M) apply(M, 2L, function(v) rowSums(wide(v)))         # program totals
  level_of <- over(S) / over(n)
  mean_of <- function(j) { v <- wide(S[, j] / n[, j]); v[is.nan(v)] <- NA; v }   # period means
  trend_of <- vapply(colnames(x), function(j) slope(mean_of(j)), numeric(N))
  total <- function(j) { v <- wide(S[, j]); v[wide(n[, j]) == 0] <- NA; v }      # period totals: TQ of a period
  climb <- function(j) { v <- total(j); a <- v; a[is.na(a)] <- 0; a <- t(apply(a, 1L, cumsum)); a[is.na(v)] <- NA; slope(a) }
  cut <- log(.95 / .05); L <- rowsum(x[, "lr"], paste(d$program, d$relation))    # Witte and Zenker (2017): criterion on the accumulated evidence
  L <- ifelse(abs(L[, 1L]) >= cut, L[, 1L], 0); who <- as.integer(sub(" .*", "", names(L)))
  use <- setdiff(colnames(x), c("lr", "error", "error2", "theta", "theta2", "covered"))
  effect <- sqrt(level_of[, "theta2"]); path <- sqrt(mean_of("theta2"))
  out <- data.frame(program = seq_len(N), rows = over(n)[, "hq"], error = level_of[, "error"], relative = level_of[, "error"] / level_of[, "theta"],
                    gain = level_of[, "theta2"] - level_of[, "error2"], effect = effect,
                    d_error = slope(mean_of("error")), d_relative = slope(mean_of("error") / mean_of("theta")),
                    d_gain = slope(mean_of("theta2") - mean_of("error2")), d_effect = slope(path))
  out[paste0("l_", use)] <- level_of[, use]; out[paste0("t_", use)] <- trend_of[, use]
  for (j in c("hq", "hq_scaled")) {
    tq <- sub("hq", "tq", j); up <- climb(j)
    out[[paste0("l_", tq)]] <- over(S)[, j]; out[[paste0("l_", tq, "_slope")]] <- up
    out[[paste0("t_", tq, "_slope")]] <- up; out[[paste0("t_", tq, "_change")]] <- slope(total(j))
  }
  out$l_tq_accumulated <- as.vector(rowsum(L, factor(who, seq_len(N))))
  attr(out, "path") <- list(hq_scaled = mean_of("hq_scaled"), crps = -mean_of("crps"), skill_crps = mean_of("skill_crps"), mae = -mean_of("absolute_error"), error2 = mean_of("error2"))
  attr(out, "covered") <- level_of[, "covered"]; out
}
stored_features <- function(e) {                                         # checkpoint rows, from the stored columns; the error is a root mean square
  g <- function(p) { v <- e[, paste0(p, 1:NP)]; v[is.nan(v)] <- NA; v }; n <- g("meta_later_n"); n[is.na(n)] <- 0
  mean_of <- function(v) rowSums(v * n, na.rm = TRUE) / rowSums(n * !is.na(v)); clip <- function(v) { v[n == 0] <- NA; v }
  b2 <- g("meta_later_bias2"); m2 <- clip(2 * g("latent_mag")); q <- g("meta_later_hq"); tq <- clip(g("meta_later_tq")); up <- tq; up[is.na(up)] <- 0
  up <- t(apply(up, 1L, cumsum)); up[is.na(tq)] <- NA; cr <- -g("meta_later_crps"); sk <- g("meta_later_skill"); ae <- -g("meta_later_mae")
  data.frame(program = seq_len(nrow(e)), error = sqrt(mean_of(b2)), effect = sqrt(mean_of(m2)), d_error = slope(sqrt(b2)), d_effect = slope(sqrt(m2)),
             l_hq_scaled = e[, "meta_later_hq_mean"], l_tq_scaled = e[, "meta_later_tq_total"], l_tq_scaled_slope = slope(up), l_crps = -e[, "meta_later_crps_mean"],
             l_skill_crps = e[, "meta_later_skill_crps"], l_skill_log = e[, "meta_later_skill_log"], l_absolute_error = mean_of(ae), t_hq_scaled = slope(q),
             t_tq_scaled_slope = slope(up), t_tq_scaled_change = slope(tq), t_crps = slope(cr), t_skill_crps = slope(sk), t_absolute_error = slope(ae))
}
one_cell <- function(study, cell) {
  file <- file.path(dest, "cells", sprintf("%s-%04d.rds", study, cell)); if (file.exists(file)) return(readRDS(file))
  x <- readRDS(file.path(STORE, study, sprintf("cell_%04d.rds", cell))); stream <- if (TRY) "cal" else "eval"
  N <- PROGRAMS; old <- x[[stream]][seq_len(N), ]
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection"); assign(".Random.seed", x$seeds[[stream]], envir = globalenv())
  P <- lapply(seq_len(N), function(i) generate_program(x$cell))
  f <- list(study = features(P, "study", x$cell$tau), meta = features(P, "meta"))
  # Gate 2: the redrawn programs give the stored values.
  gap <- function(new, col) { o <- old[, col]; if (!identical(as.vector(is.na(new)), as.vector(is.na(o)))) Inf else max(0, abs(new - o), na.rm = TRUE) }
  s <- f$study; m <- f$meta; sp <- attr(s, "path"); mp <- attr(m, "path"); six <- function(p) paste0(p, 1:NP)
  gaps <- c(gap(s$l_hq_scaled, "study_hq_mean"), gap(-s$l_crps, "study_crps_mean"), gap(s$l_skill_crps, "study_skill_crps"), gap(s$l_skill_log, "study_skill_log"),
            gap(sp$hq_scaled, six("study_hq_all")), gap(sp$crps, six("study_crps_all")), gap(sp$skill_crps, six("study_skill_all")),
            gap(m$l_hq_scaled, "meta_later_hq_mean"), gap(-m$l_crps, "meta_later_crps_mean"), gap(m$l_tq_scaled, "meta_later_tq_total"),
            gap(m$l_skill_crps, "meta_later_skill_crps"), gap(m$l_skill_log, "meta_later_skill_log"), gap(mp$hq_scaled, six("meta_later_hq")),
            gap(mp$crps, six("meta_later_crps")), gap(mp$mae, six("meta_later_mae")), gap(mp$error2, six("meta_later_bias2")),
            gap(attr(m, "covered"), "meta_later_coverage"), gap(attr(s, "covered"), "study_coverage"))
  info <- data.frame(study = study, cell = cell, as.data.frame(x$cell[c("scenario", "founder", "magnitude", "precision", "tau", "late_freq", "overlap", "scope")]))
  tab <- function(level) { d <- f[[level]]; attr(d, "path") <- attr(d, "covered") <- NULL; cbind(info, level = level, d) }
  out <- list(study = tab("study"), meta = tab("meta"), stored = if (study == "2b") cbind(info, level = "stored", stored_features(x[[stream]][if (TRY) N + 1:20 else STORED, ])),
              gap = max(gaps)); saveRDS(out, file); out
}

# ---- pairs of programs -----------------------------------------------------------------------------------------------------

SIZES <- c(0, .02, .05, .10, Inf); SIZE_NAMES <- c("below .02", ".02 to .05", ".05 to .10", "above .10")
# truth: higher is better. effect: size of the effects (or its trend). X: scores, one column each. Returns, for every group of
# pairs, the number of pairs and the sum of 1 (the better program is ranked higher), 1/2 (tie) or 0.
count_pairs <- function(truth, effect, X, caliper, scale = 1, label = NULL) {
  n <- length(truth); i <- rep(seq_len(n - 1L), (n - 1L):1L); j <- sequence((n - 1L):1L, 2:n)
  d <- truth[i] - truth[j]; use <- abs(d) > 1e-9; i <- i[use]; j <- j[use]; d <- d[use]
  if (!length(d)) return(NULL)
  ahead <- (effect[i] - effect[j]) * sign(d)                             # how much larger the effects of the better program are
  G <- cbind(all = 1, `equal effects` = abs(ahead) <= caliper, `better has larger effects` = ahead > caliper, `better has smaller effects` = ahead < -caliper)
  size <- outer(findInterval(abs(d) * scale, SIZES), 1:4, `==`); colnames(size) <- paste("true difference", SIZE_NAMES); G <- cbind(G, size)
  if (!is.null(label)) { p <- paste(pmin(label[i], label[j]), pmax(label[i], label[j]), sep = " and "); G <- outer(p, sort(unique(p)), `==`) * 1; colnames(G) <- sort(unique(p)) }
  W <- (sign(X[i, , drop = FALSE] - X[j, , drop = FALSE]) * sign(d) + 1) / 2
  S <- crossprod(W, G)
  data.frame(score = rep(rownames(S), ncol(S)), pairs_of = rep(colnames(S), each = nrow(S)), sum = as.vector(S), pairs = rep(colSums(G), each = nrow(S)))
}
compare <- function(d, what, scope, truth = "error", label = NULL) {     # d: programs of one level of rows, with a column batch
  trend <- what == "trend"; pre <- if (trend) "^t_" else "^l_"
  X <- as.matrix(d[grep(pre, names(d))]); colnames(X) <- sub(pre, "", colnames(X))
  X <- X[, colSums(!is.na(X)) > 0, drop = FALSE]; stopifnot(!anyNA(X))
  y <- d[[paste0(if (trend) "d_", truth)]] * if (truth == "gain") 1 else -1
  e <- d[[if (trend) "d_effect" else "effect"]]
  if (scope == "same setting") block <- d$block else {                   # any setting: programs in random order, blocks of the same size
    set.seed(SEED + d$batch[1L]); block <- integer(nrow(d)); block[sample.int(nrow(d))] <- rep_len(seq_along(unique(d$block)), nrow(d))
  }
  parts <- split(seq_len(nrow(d)), block)
  p <- do.call(rbind, lapply(parts, function(i) count_pairs(y[i], e[i], X[i, , drop = FALSE], if (trend) CALIPER / (NP - 1) else CALIPER, if (trend) NP - 1 else 1, if (!is.null(label)) d[[label]][i])))
  p <- stats::aggregate(cbind(sum, pairs) ~ score + pairs_of, p, sum); p$value <- p$sum / p$pairs; p$sum <- NULL
  if (is.null(label)) {                                                  # rank correlation with the truth inside blocks
    r <- rowMeans(vapply(parts, function(i) if (stats::sd(y[i]) > 0) stats::cor(X[i, , drop = FALSE], y[i], method = "spearman")[, 1L] else rep(NA_real_, ncol(X)), numeric(ncol(X))), na.rm = TRUE)
    p <- rbind(p, data.frame(score = colnames(X), pairs_of = "rank correlation", pairs = NA, value = r))
  }
  cbind(what = what, scope = scope, truth = truth, batch = d$batch[1L], p)
}
summarize <- function(x) {                                               # mean and Monte Carlo SE over the batches
  by <- x[c("rows", "what", "scope", "truth", "pairs_of", "score")]; key <- do.call(paste, c(by, sep = "|")); g <- split(seq_len(nrow(x)), factor(key, unique(key)))
  out <- by[vapply(g, `[`, 1L, 1L), ]; out$pairs <- vapply(g, function(i) sum(x$pairs[i]), 1)
  out$value <- vapply(g, function(i) stats::weighted.mean(x$value[i], if (anyNA(x$pairs[i])) rep(1, length(i)) else x$pairs[i]), 1)
  out$mc_se <- vapply(g, function(i) stats::sd(x$value[i]) / sqrt(length(i)), 1); rownames(out) <- NULL; out
}

# ---- run -------------------------------------------------------------------------------------------------------------------

plan <- do.call(rbind, lapply(names(CELLS), function(s) data.frame(study = s, cell = seq_len(CELLS[[s]]))))
if (TRY) plan <- data.frame(study = "2b", cell = seq(5L, 960L, by = 41L))
set.seed(1L); plan <- plan[sample.int(nrow(plan)), ]                     # random order, for an even load
cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(d, f) {
  setwd(d); suppressMessages(pkgload::load_all(".", quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
  sys.source(file.path(f, "generators.R"), envir = globalenv()); NULL }, getwd(), FROZEN))
parallel::clusterExport(cl, c("STORE", "dest", "TRY", "SEED", "CALIPER", "NP", "PROGRAMS", "STORED", "SIZES", "SIZE_NAMES", "ecrps", "rows_of", "slope", "features", "stored_features", "one_cell", "count_pairs", "compare"))
R <- parallel::clusterApplyLB(cl, split(plan, seq_len(nrow(plan))), function(p) tryCatch(one_cell(p$study, p$cell), error = function(e) paste(p$study, p$cell, conditionMessage(e))))
failed <- vapply(R, is.character, NA); if (all(failed)) stop(paste(unique(unlist(R)), collapse = "\n")); minutes <- (proc.time()[[3]] - start) / 60
g1 <- !any(failed); gap <- max(vapply(R[!failed], `[[`, 1, "gap")); g2 <- gap < 1e-9
prepare <- function(d) {                                                 # block: programs of one setting; batch: independent tenths of the programs
  rownames(d) <- NULL
  d$block <- as.integer(factor(if (TRY) 1 + d$cell %% 2 else ifelse(d$study == "2a", paste(d$founder, d$scope, d$precision, d$overlap, d$late_freq), paste(d$tau, d$precision, d$late_freq, d$overlap))))
  d$batch <- (d$program - 1L) %% BATCHES + 1L; d
}
A <- prepare(do.call(rbind, lapply(R[!failed], function(r) rbind(r$study, r$meta)))); K <- prepare(do.call(rbind, lapply(R[!failed], `[[`, "stored")))
# Gate 3: in every scenario the mean scores of new rows meet their expected values for the true effects.
z <- function(d) { d <- d[is.finite(d)]; mean(d) / (stats::sd(d) / sqrt(length(d))) }
S <- A[A$level == "study", ]
Z <- do.call(rbind, lapply(split(S, paste(S$study, S$scenario)), function(d) data.frame(study = d$study[1L], scenario = d$scenario[1L], programs = nrow(d),
  hq_no_criterion = z(d$l_hq_no_criterion - d$l_expected_hq), crps_true_tau = z(d$l_crps_true_tau - d$l_expected_crps))))
g3 <- all(abs(unlist(Z[4:5])) < 4)
# Gate 4: a planted score that equals the truth is always right, and one without information is right in half of the pairs.
planted <- function(d) { set.seed(SEED + 100L + d$batch[1L]); d <- d[!grepl("^[lt]_", names(d))]; d$l_same <- -d$error; d$l_chance <- stats::rnorm(nrow(d)); compare(d, "level", "same setting") }
Q <- do.call(rbind, lapply(split(S[S$study == "2b", ], S$batch[S$study == "2b"]), planted)); Q <- summarize(cbind(rows = "planted", Q))
Q <- Q[Q$pairs_of %in% c("all", "equal effects", "better has larger effects", "better has smaller effects"), ]
q <- Q[Q$score == "chance", ]; g4 <- all(Q$value[Q$score == "same"] == 1) && all(abs(q$value - .5) < 4 * q$mc_se)
say <- function(g) if (isTRUE(g)) "passed" else "FAILED"
options(width = 200); show <- function(d) print(format(d, digits = 3), row.names = FALSE); save <- function(d, f) utils::write.csv(d, file.path(dest, f), row.names = FALSE)
if (!TRY) sink(file.path(dest, "verdict.txt"), split = TRUE)
cat("Gate 1, no cell failed:", say(g1), "\nGate 2, the redrawn programs give the stored values, largest gap", format(gap, digits = 2), ":", say(g2), "\nGate 3, mean scores meet their expected values (z below 4):", say(g3),
    "\nGate 4, planted scores:", say(g4), "\n"); if (!g1) print(unlist(R[failed]))
cat(nrow(S), "programs in", sum(!failed), "cells\n"); show(Z); show(Q)
cat(sprintf("%.1f minutes to draw and score with %d workers\n", minutes, cores))
if (TRY) {                                                               # the tables are tested with scores shuffled over programs, so they show nothing
  A$study <- c("2b", "2a", "2bh")[A$cell %% 3 + 1]; j <- grepl("^[lt]_", names(A))
  for (r in c("study", "meta")) { i <- which(A$level == r); A[i, j] <- A[sample(i), j] }
  j <- grepl("^[lt]_", names(K)); K[j] <- K[sample.int(nrow(K)), j]
}
if (!all(g1, g2, g3, g4)) { cat("A gate failed: no table was made.\n"); parallel::stopCluster(cl); quit(save = "no", status = 1) }

LEVELS <- c("study", "meta"); jobs <- list(); add <- function(d, rows, ...) for (e in split(d, d$batch)) jobs[[length(jobs) + 1L]] <<- list(d = e, rows = rows, args = list(...))
for (r in LEVELS) for (s in c("2b", "2bh")) for (w in c("level", "trend")) for (o in c("same setting", "any setting")) {
  d <- A[A$level == r & A$study == s, ]; add(d, paste(r, s), w, o)
  if (s == "2b") for (tr in c("relative", "gain")) add(d, paste(r, s), w, o, truth = tr)
}
for (w in c("level", "trend")) add(K, "stored", w, "same setting")
for (r in LEVELS) for (w in c("level", "trend")) add(A[A$level == r & A$study == "2a", ], paste(r, "2a"), w, "same setting", label = "scenario")
x <- do.call(rbind, parallel::clusterApplyLB(cl, jobs, function(j) cbind(rows = j$rows, do.call(compare, c(list(j$d), j$args)))))
parallel::stopCluster(cl)
U <- summarize(x); main <- U[grepl("2b$|2bh$", U$rows) & U$truth == "error", ]; save(main, "pairs.csv")
save(U[grepl("2b$", U$rows) & U$truth != "error", ], "other-truths.csv"); save(U[grepl("2a$", U$rows), ], "drift.csv")
save(U[U$rows == "stored", ], "stored-check.csv")

# Rule 2: the accuracy score fixed in the protocol against every HQ form, paired within batches.
HQ <- c("hq", "hq_positive", "hq_scaled", "hq_no_criterion", "tq", "tq_scaled", "tq_accumulated", "tq_slope", "tq_scaled_slope", "tq_change", "tq_scaled_change")
fixed <- function(scope) ifelse(scope == "same setting", "crps", "skill_crps")
m <- x[x$truth == "error" & grepl("2b$|2bh$", x$rows), ]; id <- function(d) paste(d$rows, d$what, d$scope, d$pairs_of, d$batch)
f <- m[m$score == fixed(m$scope), ]; h <- m[m$score %in% HQ, ]; h$accuracy <- f$value[match(id(h), id(f))]; h$value <- h$accuracy - h$value
D <- summarize(h); names(D)[names(D) == "value"] <- "accuracy_minus_hq"; key <- function(d) paste(d$rows, d$what, d$scope, d$pairs_of)
v <- main[main$score %in% HQ, ]; D$hq_value <- v$value[match(paste(key(D), D$score), paste(key(v), v$score))]; D$hq_se <- v$mc_se[match(paste(key(D), D$score), paste(key(v), v$score))]
D <- D[order(key(D), -D$hq_value), ]; B <- D[!duplicated(key(D)), ]                                        # the best HQ form in each set of pairs
B$verdict <- ifelse(B$accuracy_minus_hq > .02 & B$accuracy_minus_hq > 2 * B$mc_se, "accuracy score better", ifelse(B$accuracy_minus_hq < -.02 & B$accuracy_minus_hq < -2 * B$mc_se, "HQ better", "no difference that counts"))
B$accuracy_value <- B$hq_value + B$accuracy_minus_hq; B <- B[c("rows", "what", "scope", "pairs_of", "pairs", "score", "hq_value", "accuracy_value", "accuracy_minus_hq", "mc_se", "verdict")]; names(B)[6] <- "best_hq_form"
save(B, "best-hq.csv")
# Rule 1: does a form carry information on accuracy, and does the size of the effects turn its ranking round?
wide <- function(set) { d <- main[main$pairs_of == set & main$score %in% HQ & main$scope == "same setting", ]; d }
E <- wide("equal effects"); N <- wide("better has smaller effects"); P <- wide("better has larger effects")
C <- data.frame(E[c("rows", "what", "score")], equal = E$value, equal_se = E$mc_se, larger = P$value, larger_se = P$mc_se, smaller = N$value, smaller_se = N$mc_se)
C$informative <- C$equal - 2 * C$equal_se > .5; C$turned_round <- C$smaller + 2 * C$smaller_se < .5; save(C, "mixing.csv")
# Description by scenario: level and change of the error, and the share of programs whose cumulative TQ rises.
A$rising_tq <- A$l_tq_slope > 0; A$rising_tq_scaled <- A$l_tq_scaled_slope > 0; A$change <- (NP - 1) * A$d_error
A$path <- factor(ifelse(A$change < -.03, "improved", ifelse(A$change > .03, "worsened", "stable")), c("improved", "stable", "worsened"))
desc <- function(by) { y <- stats::aggregate(A[c("error", "change", "effect", "l_hq", "l_hq_scaled", "l_crps", "l_skill_crps", "rising_tq", "rising_tq_scaled")], A[by], mean); y$programs <- stats::aggregate(A["error"], A[by], length)$error; y }
save(desc(c("study", "level", "scenario")), "scenarios.csv"); rise <- desc(c("study", "level", "path")); save(rise, "rising-tq.csv")

cat("\nRule 1. Same setting. Share of pairs in which the form ranks the more accurate (or more improved) program higher\n"); show(C[order(C$rows, C$what), ])
cat("\nRule 2. The best HQ form of each set of pairs, chosen afterwards, against the accuracy score fixed in the protocol\n"); show(B[order(B$rows, B$what, B$scope), ])
cat("\nRising TQ by true path of the error (study-level and checkpoint rows)\n"); show(rise)
few <- c("hq", "hq_scaled", "hq_no_criterion", "tq", "tq_slope", "crps", "log_score", "skill_crps", "similarity")
cat("\nOther truths, all pairs of one setting: relative error, and gain over a prediction of zero\n")
show(U[grepl("2b$", U$rows) & U$truth != "error" & U$scope == "same setting" & U$pairs_of == "all" & U$score %in% few, ])
cat("\nCheck with stored columns of other programs, checkpoint rows\n"); show(U[U$rows == "stored" & U$pairs_of %in% c("all", "equal effects", "better has larger effects", "better has smaller effects"), -c(1, 3, 4)])
cat("\nDrift, study 2a\n"); show(U[grepl("2a$", U$rows) & U$score %in% c("hq", "hq_scaled", "tq_slope", "tq_change", "crps", "skill_crps", "log_score"), -c(3, 4)])
cat(sprintf("\n%.1f minutes\n", (proc.time()[[3]] - start) / 60)); if (!TRY) sink()
