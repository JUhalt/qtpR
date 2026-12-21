# sim6-tau-by-size: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim6-tau-by-size/run.R check OUT
#   Rscript studies/sim6-tau-by-size/run.R full OUT [programs per cell] [workers]
# The engine (layouts, estimates, tau, scores) is that of the frozen sim5.
args <- commandArgs(TRUE)
mode <- args[1]; out <- args[2]
N <- if (length(args) > 2) as.integer(args[3]) else 10000L
workers <- if (length(args) > 3) as.integer(args[4]) else 8L
stopifnot(mode %in% c("check", "full"), nzchar(out))
dir.create(out, showWarnings = FALSE, recursive = TRUE)
engine <- readLines("studies/sim5-fitted-tau/run.R")
from <- grep("^SHEET <- ", engine); to <- grep("^even <- expand.grid", engine) - 1L
stopifnot(length(from) == 1L, length(to) == 1L)
eval(parse(text = engine[from:to]))
PROC <- c("REL", "POOL", "P10", "S10", "TRUE")
size_of <- function(lay) lengths(lapply(lay, `[[`, "se"))

tau_of <- function(proc, lay, Y, truth, N) {
  if (proc != "S10") return(taus(proc, lay, Y, truth, N))
  small <- size_of(lay) < 10
  t <- taus("REL", lay, Y, truth, N)
  t[small] <- taus("POOL", lay[small], Y[small], truth[small], N)
  t
}
# Small relations first, each class with its own tau
simulate2 <- function(lay, cell, N) {
  small <- size_of(lay) < 10
  stopifnot(!is.unsorted(!small))
  a <- simulate(lay[small], cell$tau_small, cell$vary, 0, N)
  b <- simulate(lay[!small], cell$tau_large, cell$vary, 0, N)
  list(Y = c(a$Y, b$Y), truth = c(a$truth, b$truth))
}
mixed_layout <- function(k, R, base, commitment)
  c(even_layout(k, R, base, commitment),
    lapply(even_layout(20, 4, base, commitment), function(l) { l$source <- paste0("L", l$source); l }))

summarize2 <- function(cell, lay, N) {
  set.seed(cell$seed)
  x <- simulate2(lay, cell, N)
  res <- lapply(stats::setNames(PROC, PROC), function(p) score(lay, x$Y, tau_of(p, lay, x$Y, x$truth, N), N))
  do.call(rbind, lapply(PROC, function(p) {
    s <- res[[p]]; e <- abs(s$skill - res[["TRUE"]]$skill)
    do.call(rbind, lapply(c("small", "large"), function(class) {
      keep <- (s$size < 10) == (class == "small"); rkeep <- (s$rsize < 10) == (class == "small")
      a <- rowMeans(s$cov[, keep, drop = FALSE]); b <- rowMeans(s$rcov[, rkeep, drop = FALSE])
      data.frame(cell, proc = p, class = class, rows = sum(keep), ref_rows = sum(rkeep),
                 cov = mean(a), cov_se = se_mean(a), z2 = mean(s$z2[, keep]),
                 ref_cov = mean(b), ref_cov_se = se_mean(b), ref_z2 = mean(s$rz2[, rkeep]),
                 skill = mean(s$skill), skill_err = mean(e), skill_err_se = se_mean(e))
    }))
  }))
}

pairs <- function(small, large) data.frame(pair = c("small lower", "equal", "small higher"),
                                           tau_small = small, tau_large = large)
mixed <- merge(expand.grid(k = c(2, 3, 5), R = c(4, 12), base = c(.02, .08), commitment = c("data", "theory"),
                           vary = c(FALSE, TRUE), stringsAsFactors = FALSE),
               pairs(c(.05, .10, .15), c(.15, .10, .05)))
tpb <- merge(data.frame(k = NA, R = 35, base = NA, commitment = "data", vary = c(FALSE, TRUE)),
             pairs(c(.07, .10, .18), c(.18, .10, .07)))
cells <- rbind(cbind(layout = "mixed", mixed), cbind(layout = "tpb", tpb))
cells$cell <- seq_len(nrow(cells)); cells$seed <- 461300000L + cells$cell
stopifnot(sum(cells$layout == "mixed") == 144L, sum(cells$layout == "tpb") == 6L)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
TPB <- tpb_layout(); TPB <- TPB[order(size_of(TPB) >= 10)]
layout_of <- function(cell) if (cell$layout == "tpb") TPB else mixed_layout(cell$k, cell$R, cell$base, cell$commitment)

if (mode == "check") {
  # S10 against qtp() with the same taus, supplied as a named vector
  pick <- cells[cells$cell %% 9 == 0 | cells$layout == "tpb", ]; worst <- 0
  for (i in seq_len(nrow(pick))) {
    cell <- pick[i, ]; lay <- layout_of(cell); set.seed(cell$seed + 5000000L)
    x <- simulate2(lay, cell, 2L); t <- tau_of("S10", lay, x$Y, x$truth, 2L); s <- score(lay, x$Y, t, 2L)
    small <- size_of(lay) < 10
    stopifnot(all(vapply(t[small], function(v) identical(v, t[[1L]]), TRUE)))
    for (b in 1:2) {
      d <- do.call(rbind, lapply(seq_along(lay), function(r) {
        l <- lay[[r]]; f <- l$first
        data.frame(source_id = l$source, relation = paste0("r", r), year = l$year, estimate = x$Y[[r]][b, ], se = l$se,
                   delta = if (is.na(f)) MU else x$Y[[r]][b, f], delta_se = if (is.na(f)) 0 else l$se[f],
                   anchor_type = if (is.na(f)) "theory_derived" else "historical",
                   anchor_id = if (is.na(f)) "theory" else l$source[f], anchor_year = if (is.na(f)) 1999 else l$year[f])
      }))
      # the small relations' value once more, from qtp_tau()'s parts in one line each
      q <- vapply(which(small), function(r) { w <- 1 / lay[[r]]$se^2; y <- x$Y[[r]][b, ]; sum(w * (y - weighted.mean(y, w))^2) }, 0)
      C <- vapply(which(small), function(r) { w <- 1 / lay[[r]]$se^2; sum(w) - sum(w^2) / sum(w) }, 0)
      hand <- sqrt(max(0, (sum(q) - sum(size_of(lay)[small] - 1)) / sum(C)))
      own <- qtp_tau(d$estimate, d$se, d$relation)
      tv <- stats::setNames(vapply(seq_along(lay), function(r) if (small[r]) hand else own[[paste0("r", r)]], 0), paste0("r", seq_along(lay)))
      u <- summary(f <- suppressWarnings(qtp(d, commitment = "provided", tau = tv))); r <- f$rows; k <- r$included & !is.na(r$crps)
      dif <- abs(c(mean(s$cov[b, ]), mean(s$z2[b, ]), s$skill[b], ncol(s$cov)) - c(mean(r$covered_95[k]), mean(r$z[k]^2), u$skill_crps, sum(k)))
      if (anyNA(dif) || max(dif) > 1e-8) { print(cell); print(dif); stop("The engine and qtp() differ") }
      worst <- max(worst, dif)
    }
  }
  cat("CHECK PASSED:", nrow(pick), "cells; largest difference", format(worst), "\n")
} else {
  t0 <- Sys.time()
  cl <- parallel::makePSOCKcluster(workers)
  parallel::clusterExport(cl, setdiff(ls(), c("cl", "args", "t0")))
  res <- parallel::parLapplyLB(cl, rev(seq_len(nrow(cells))), function(i) summarize2(cells[i, ], layout_of(cells[i, ]), N))
  parallel::stopCluster(cl)
  res <- do.call(rbind, res); res <- res[order(res$cell), ]
  utils::write.csv(res, file.path(out, "cells.csv"), row.names = FALSE)
  writeLines(c(paste("programs per cell:", N), paste("minutes:", round(as.numeric(Sys.time() - t0, units = "mins"), 1)),
               paste("commit:", system("git rev-parse HEAD", intern = TRUE)), utils::capture.output(sessionInfo())),
             file.path(out, "session.txt"))
  cat("DONE:", nrow(cells), "cells,", N, "programs each\n")
}
