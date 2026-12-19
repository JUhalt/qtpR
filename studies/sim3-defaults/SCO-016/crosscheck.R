# SCO-016: independent cross-check of the deciding metrics of single cells.
#
#   Rscript crosscheck.R --out=<output folder of run.R> [--cells=<ids, default 3>]
#
# For each requested cell it regenerates the cell's programs from the recorded seed with the
# generator of run.R (generation only) and recomputes, WITHOUT qtpR, by closed forms written
# here: the DerSimonian-Laird tau of each relation, the rows that count as tests (holdout
# "later"), the cumulative reference forecast, the normal log score and CRPS, the mean skills
# under "zero" (blank read as 0) and "ref" (u stated), the two sign-flip indicators and the
# coverage. For scenarios whose label depends on two features only (M, S1, D1: benchmarks,
# never revised, no new relations) it also recomputes the accuracy-core label and the hit.
# It compares these with the per-program values stored in the cell's files (all blocks that
# are present) and with the cell's deciding metrics at the last look: the two flip shares and,
# where the label is recomputed, the share of programs whose label changes (the row of
# cells.csv when that file exists, otherwise cell_summary() of run.R on the stored values).
# It prints differences and counts. In pilot mode it prints no metric value. It writes nothing.
# Exit status 1 on a mismatch.

args <- commandArgs(TRUE)
opt <- function(name, default = NA_character_) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[1]) else default
}
out <- opt("out")
if (is.na(out)) stop("usage: Rscript crosscheck.R --out=<output folder of run.R> [--cells=ids]", call. = FALSE)
ids <- unique(unlist(lapply(strsplit(opt("cells", "3"), ",", fixed = TRUE)[[1]], function(x) {
  if (!grepl("^[0-9]+(:[0-9]+)?$", x)) stop("--cells takes cell IDs such as 3 or 1:4,2143", call. = FALSE)
  r <- as.integer(strsplit(x, ":", fixed = TRUE)[[1]]); if (length(r) == 2L) r[1]:r[2] else r
})))
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]), winslash = "/"))
SCO016_SOURCE_ONLY <- TRUE
source(file.path(here, "run.R"))   # generator and seed functions only; qtpR is never loaded here
stopifnot(!"qtpR" %in% loadedNamespaces())
set_kind()

TOL <- 1e-9  # the tolerance of the full-package check (protocol.md, section 7)
dl_tau <- function(y, s) {            # DerSimonian-Laird between-study SD
  w <- 1 / s^2; m <- sum(w * y) / sum(w)
  sqrt(max(0, (sum(w * (y - m)^2) - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w))))
}
logs <- function(y, m, sd) -0.5 * log(2 * pi * sd^2) - (y - m)^2 / (2 * sd^2)
crps <- function(y, m, sd) { z <- (y - m) / sd; sd * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)) }

one_program <- function(p, u) {
  d <- make_sheet(p)                                   # rows, dates and the version in force
  delta <- p$versions$target[d$vrow] + u * p$versions$eps[d$vrow]
  tau <- numeric(nrow(d)); rm <- rs <- rep(NA_real_, nrow(d))
  for (j in unique(d$relation)) {
    i <- which(d$relation == j)
    tau[i] <- dl_tau(d$estimate[i], d$se[i])
    for (k in i) {                                     # reference: rows of strictly earlier years
      e <- i[d$year[i] < d$year[k]]
      if (length(e)) { w <- 1 / (d$se[e]^2 + tau[k]^2); rm[k] <- sum(w * d$estimate[e]) / sum(w); rs[k] <- sqrt(1 / sum(w)) }
    }
  }
  test <- d$year > d$anchor_year                       # holdout "later"; every commitment is external
  ref_sd <- sqrt(d$se^2 + rs^2 + tau^2)
  ref_l <- logs(d$estimate, rm, ref_sd); ref_c <- crps(d$estimate, rm, ref_sd)
  res <- c()
  for (proc in c("zero", "ref")) {
    sd <- sqrt(d$se^2 + tau^2 + (if (proc == "ref") u^2 else 0))
    z <- (d$estimate - delta) / sd
    sl <- logs(d$estimate, delta, sd) - ref_l; sc <- ref_c - crps(d$estimate, delta, sd)
    v <- c(skill_log = mean(sl[test & !is.na(sl)]), skill_crps = mean(sc[test & !is.na(sc)]),
           coverage = mean(abs(z[test]) <= stats::qnorm(.975)), mean_z2 = mean(z[test]^2), label = NA_real_)
    if (p$cell$scenario %in% c("M", "S1", "D1")) {     # label from dB and late excess z^2 alone
      b2 <- z2 <- rep(NA_real_, 6L)
      for (t in 1:6) {
        i <- which(test & d$period == t)
        if (!length(i)) next
        b2[t] <- mean(vapply(split(i, d$relation[i]), function(ix) {
          w <- 1 / sd[ix]^2; (sum(w * (d$estimate[ix] - delta[ix])) / sum(w))^2 - 1 / sum(w) }, 1))
        z2[t] <- mean(z[i]^2)
      }
      dB <- sqrt(max(0, mean(b2[5:6], na.rm = TRUE))) - sqrt(max(0, mean(b2[2:3], na.rm = TRUE)))
      ex <- mean(z2[5:6], na.rm = TRUE) - 1
      # thresholds quoted from protocol.md, section 5: g = .05, c = .5
      v[["label"]] <- match(if (dB >= .05) "degenerative" else if (abs(dB) < .05) (if (ex <= .5) "maturing" else "stagnant")
                            else "unclassified", LABELS)
    }
    res[paste0(proc, "_", names(v))] <- v
  }
  res
}

bad <- 0L
csv <- if (file.exists(file.path(out, "cells.csv"))) utils::read.csv(file.path(out, "cells.csv"), stringsAsFactors = FALSE) else NULL
for (id in ids) {
  blocks <- 0L
  while (file.exists(file.path(out, "cells", sprintf("cell_%04d_b%d.rds", id, blocks + 1L)))) blocks <- blocks + 1L
  if (!blocks) stop("no cell file for cell ", id, " in ", file.path(out, "cells"), call. = FALSE)
  fs <- lapply(seq_len(blocks), function(k) readRDS(file.path(out, "cells", sprintf("cell_%04d_b%d.rds", id, k))))
  x <- fs[[1]]; cell <- x$cell
  X <- do.call(rbind, lapply(fs, `[[`, "programs"))
  stopifnot(nrow(X) == blocks * x$reps)
  # the deciding metrics of the cell at its last look, as the run reports them
  s <- if (!is.null(csv) && any(csv$cell == id & csv$look == blocks)) csv[csv$cell == id & csv$look == blocks, ] else
    cell_summary(x[c("design", "mode", "base_seed", "block_size", "pkg_version", "r_md5", "script_md5")], cell, blocks, X,
                 x$path, sum(vapply(fs, `[[`, 1L, "other_warnings")))
  stream <- stream_seed(x$base_seed, cell$sc_cell)
  R <- matrix(NA_real_, nrow(X), 10L)
  for (b in seq_len(nrow(X))) {
    stream <- parallel::nextRNGSubStream(stream)          # program b = the b-th substream, whatever the block
    assign(".Random.seed", stream, envir = globalenv())
    r <- one_program(generate_program(cell), cell$u)
    R[b, ] <- r; colnames(R) <- names(r)
  }
  num <- c("zero_skill_log", "ref_skill_log", "zero_skill_crps", "ref_skill_crps", "zero_coverage", "ref_coverage",
           "zero_mean_z2", "ref_mean_z2")
  d_num <- max(abs(R[, num] - X[, num]) / pmax(1, abs(X[, num])))
  flip <- function(a, b) as.numeric((a > 0) != (b > 0))
  fl <- flip(R[, "zero_skill_log"], R[, "ref_skill_log"]); fc <- flip(R[, "zero_skill_crps"], R[, "ref_skill_crps"])
  d_flip <- max(abs(mean(fl) - s$flip_log_zero), abs(mean(fc) - s$flip_crps_zero))
  has_lab <- !anyNA(R[, "zero_label"])
  lab_ok <- NA; d_chg <- NA_real_
  if (has_lab) {
    lab_ok <- all(R[, "zero_label"] == X[, "zero_label"]) && all(R[, "ref_label"] == X[, "ref_label"])
    d_chg <- abs(mean(R[, "zero_label"] != R[, "ref_label"]) - s$change_zero)
  }
  pass <- d_num <= TOL && d_flip <= TOL && (!has_lab || (isTRUE(lab_ok) && d_chg <= TOL))
  if (!pass) bad <- bad + 1L
  cat(sprintf("cell %04d | mode %s | %s, factor combination %d, u = %.2f | %d programs in %d block(s) | %s\n", id, x$mode, cell$scenario,
              cell$fcell, cell$u, nrow(X), blocks, if (pass) "AGREES" else "MISMATCH"))
  cat(sprintf("   program means (skills, coverage, mean z^2; zero and ref): largest relative difference %.2e\n", d_num))
  cat(sprintf("   flip shares of the cell (log and CRPS skill): largest difference from the run %.2e\n", d_flip))
  if (has_lab) cat(sprintf("   labels: %s in all programs under zero and ref; share of programs whose label changes: difference %.2e\n",
                           if (isTRUE(lab_ok)) "identical" else "DIFFERENT", d_chg))
  else cat("   labels: not recomputed (this scenario's label also uses revisions or new relations)\n")
  if (x$mode == "full")
    cat(sprintf("   values (recomputed): flip share log %.4f, CRPS %.4f; label-change share %s\n", mean(fl), mean(fc),
                if (has_lab) sprintf("%.4f", mean(R[, "zero_label"] != R[, "ref_label"])) else "not recomputed"))
}
cat(if (bad) sprintf("\n%d of %d cells MISMATCH\n", bad, length(ids)) else sprintf("\nall %d cells agree to %g\n", length(ids), TOL))
quit(save = "no", status = if (bad) 1L else 0L)
