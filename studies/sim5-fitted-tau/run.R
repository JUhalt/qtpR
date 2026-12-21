# sim5-fitted-tau: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim5-fitted-tau/run.R check OUT
#   Rscript studies/sim5-fitted-tau/run.R full OUT [programs per cell] [workers]
args <- commandArgs(TRUE)
mode <- args[1]; out <- args[2]
N <- if (length(args) > 2) as.integer(args[3]) else 10000L
workers <- if (length(args) > 3) as.integer(args[4]) else 6L
stopifnot(mode %in% c("check", "full"), nzchar(out))
dir.create(out, showWarnings = FALSE, recursive = TRUE)
SHEET <- "inst/extdata/tpb.csv"
stopifnot(unname(tools::md5sum(SHEET)) == "2c77c69f21412861083a8e4d2a231774")
PROC <- c("REL", "PREQ", "POOL", "P5", "P10", "M5", "TRUE")
MU <- .3

# ---- layouts: a list of relations, each with se, year, source, first (index of
# the benchmark row, NA for a theory value) and test (rows scored)
even_layout <- function(k, R, base, commitment) lapply(seq_len(R), function(r) {
  # the spread of SEs, in an order that differs between relations
  se <- base * seq(.5, 1.5, length.out = k)[(((seq_len(k) - 1) * 7 + r) %% k) + 1]
  if (anyDuplicated(((seq_len(k) - 1) * 7 + r) %% k)) stop("SE order repeats")
  list(se = se, year = 2000 + seq_len(k), source = paste0("s", r, "_", seq_len(k)),
       first = if (commitment == "data") 1L else NA_integer_,
       test = if (commitment == "data") seq_len(k) > 1L else rep(TRUE, k))
})
tpb_layout <- function() {
  fit <- suppressWarnings(qtp(qtp_read(SHEET), commitment = "provided"))
  d <- fit$rows
  d <- d[!is.na(d$estimate) & !is.na(d$se), ]
  d$test <- d$included & !is.na(d$crps)
  lay <- lapply(unique(d$relation[d$test]), function(r) {
    x <- d[d$relation == r, ]; x <- x[order(x$year), ]
    first <- which(x$same_source %in% TRUE & x$estimate == x$delta & x$se == x$delta_se)
    stopifnot(length(first) == 1L)
    list(se = x$se, year = x$year, source = x$source_id, first = first, test = x$test)
  })
  stopifnot(length(lay) == 35L, sum(vapply(lay, function(l) sum(l$test), 0)) == 264L)
  lay
}

# ---- scoring rules (closed forms for the normal distribution)
crps <- function(y, m, s) { z <- (y - m) / s; s * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi)) }

# Moment pieces of every program for one relation's rows `use`: Q and C
pieces <- function(Y, se, use) {
  if (sum(use) < 2L) return(NULL)
  w <- 1 / se[use]^2; y <- Y[, use, drop = FALSE]
  m <- drop(y %*% w) / sum(w)
  list(Q = drop((y - m)^2 %*% w), C = sum(w) - sum(w^2) / sum(w), df = sum(use) - 1)
}
dl <- function(p) sqrt(pmax(0, (p$Q - p$df) / p$C))
row_median <- function(M) apply(M, 1L, stats::median)

simulate <- function(lay, tau, vary, shift, N) {
  truth <- lapply(lay, function(l) if (vary) runif(N, 0, 2 * tau) else rep(tau, N))
  Y <- Map(function(l, t) {
    k <- length(l$se)
    mean <- rep(MU - shift, k); if (!is.na(l$first)) mean[l$first] <- MU
    matrix(rnorm(N * k), N) * sqrt(outer(t^2, l$se^2, "+")) + rep(mean, each = N)
  }, lay, truth)
  list(Y = Y, truth = truth)
}

# Tau of every relation for one procedure: a vector (one value per program) or,
# for PREQ, a matrix (program by row)
taus <- function(proc, lay, Y, truth, N) {
  if (proc == "TRUE") return(truth)
  k <- lengths(lapply(lay, `[[`, "se"))
  if (proc == "PREQ") {
    years <- sort(unique(unlist(lapply(lay, `[[`, "year"))))
    res <- lapply(k, function(n) matrix(0, N, n))
    for (y in years) {
      est <- Map(function(l, yy) { p <- pieces(yy, l$se, l$year < y); if (is.null(p)) NULL else dl(p) }, lay, Y)
      have <- !vapply(est, is.null, TRUE)
      other <- if (any(have)) row_median(do.call(cbind, est[have])) else rep(0, N)
      for (r in seq_along(lay)) for (j in which(lay[[r]]$year == y))
        res[[r]][, j] <- if (have[r]) est[[r]] else other
    }
    return(res)
  }
  p <- Map(function(l, yy) pieces(yy, l$se, rep(TRUE, length(l$se))), lay, Y)
  own <- lapply(p, dl)
  pool <- sqrt(pmax(0, (Reduce(`+`, lapply(p, `[[`, "Q")) - sum(k - 1)) / sum(vapply(p, `[[`, 0, "C"))))
  small <- switch(proc, REL = rep(FALSE, length(k)), POOL = rep(TRUE, length(k)),
                  P5 = k < 5, P10 = k < 10, M5 = k < 5)
  fill <- if (proc == "M5") { if (any(!small)) row_median(do.call(cbind, own[!small])) else NULL } else pool
  if (is.null(fill)) return(own)
  Map(function(t, s) if (s) fill else t, own, small)
}

# Scores every program under one tau: covered shares, z^2, and per-row skill
score <- function(lay, Y, tau, N) {
  cov <- z2 <- rcov <- rz2 <- skill <- slog <- list(); src <- size <- rsize <- NULL
  for (r in seq_along(lay)) {
    l <- lay[[r]]; y <- Y[[r]]; t <- tau[[r]]
    at <- function(j) if (is.matrix(t)) t[, j] else t
    for (j in which(l$test)) {
      tj2 <- at(j)^2
      delta <- if (is.na(l$first)) MU else y[, l$first]
      cs2 <- if (is.na(l$first)) 0 else l$se[l$first]^2 + tj2
      s <- sqrt(l$se[j]^2 + cs2 + tj2); z <- (y[, j] - delta) / s
      cov[[length(cov) + 1L]] <- abs(z) <= qnorm(.975); z2[[length(z2) + 1L]] <- z^2
      size <- c(size, length(l$se))
      prior <- which(l$year < l$year[j])
      if (!length(prior)) next
      w <- 1 / outer(tj2, l$se[prior]^2, "+"); sw <- rowSums(w)
      m <- rowSums(w * y[, prior, drop = FALSE]) / sw
      rs <- sqrt(l$se[j]^2 + 1 / sw + tj2); rz <- (y[, j] - m) / rs
      rcov[[length(rcov) + 1L]] <- abs(rz) <= qnorm(.975); rz2[[length(rz2) + 1L]] <- rz^2
      skill[[length(skill) + 1L]] <- crps(y[, j], m, rs) - crps(y[, j], delta, s)
      slog[[length(slog) + 1L]] <- dnorm(z, log = TRUE) - log(s) - dnorm(rz, log = TRUE) + log(rs)
      src <- c(src, l$source[j]); rsize <- c(rsize, length(l$se))
    }
  }
  bind <- function(x) do.call(cbind, x)
  S <- bind(skill); n <- ncol(S); mean <- rowMeans(S)
  G <- length(unique(src))
  E <- t(rowsum(t(S - mean), src))
  list(cov = bind(cov), z2 = bind(z2), rcov = bind(rcov), rz2 = bind(rz2), skill = mean,
       se = sqrt(G / (G - 1) * rowSums(E^2)) / n, slog = rowMeans(bind(slog)), size = size, rsize = rsize)
}

se_mean <- function(x) stats::sd(x) / sqrt(length(x))
summarize <- function(cell, lay, N) {
  set.seed(cell$seed)
  x <- simulate(lay, cell$tau, cell$vary, cell$shift, N)
  res <- lapply(stats::setNames(PROC, PROC), function(p) score(lay, x$Y, taus(p, lay, x$Y, x$truth, N), N))
  side <- function(s) (s$skill - 1.96 * s$se > 0) - (s$skill + 1.96 * s$se < 0)
  o <- res[["TRUE"]]; os <- side(o)
  do.call(rbind, lapply(PROC, function(p) {
    s <- res[[p]]
    one <- function(keep, rkeep, class) {
      a <- rowMeans(s$cov[, keep, drop = FALSE]); b <- rowMeans(s$rcov[, rkeep, drop = FALSE])
      e <- abs(s$skill - o$skill)
      data.frame(cell, proc = p, class = class, rows = sum(keep), ref_rows = sum(rkeep),
                 cov = mean(a), cov_se = se_mean(a), z2 = mean(s$z2[, keep]),
                 ref_cov = if (any(rkeep)) mean(b) else NA, ref_cov_se = if (any(rkeep)) se_mean(b) else NA,
                 ref_z2 = if (any(rkeep)) mean(s$rz2[, rkeep]) else NA,
                 skill = mean(s$skill), skill_log = mean(s$slog), skill_err = mean(e), skill_err_se = se_mean(e),
                 log_err = mean(abs(s$slog - o$slog)), other_side = mean(side(s) != os, na.rm = TRUE),
                 opposite = mean(side(s) * os == -1, na.rm = TRUE))
    }
    all <- one(rep(TRUE, length(s$size)), rep(TRUE, length(s$rsize)), "all")
    if (cell$layout != "tpb") return(all)
    cl <- function(k) cut(k, c(1, 2, 4, 9, Inf), c("k2", "k3-4", "k5-9", "k10+"))
    rbind(all, do.call(rbind, lapply(levels(cl(2)), function(g) one(cl(s$size) == g, cl(s$rsize) == g, g))))
  }))
}

even <- expand.grid(k = c(2, 3, 5, 10, 20), R = c(4, 12), base = c(.02, .08), commitment = c("data", "theory"),
                    tau = c(0, .05, .10, .15), vary = c(FALSE, TRUE), shift = c(0, .10), stringsAsFactors = FALSE)
even <- even[!(even$tau == 0 & even$vary), ]
tpb <- expand.grid(k = NA, R = 35, base = NA, commitment = "data", tau = c(0, .05, .10, .15),
                   vary = c(FALSE, TRUE), shift = c(0, .10), stringsAsFactors = FALSE)
tpb <- tpb[!(tpb$tau == 0 & tpb$vary), ]
cells <- rbind(cbind(layout = "even", even), cbind(layout = "tpb", tpb))
cells$cell <- seq_len(nrow(cells)); cells$seed <- 461200000L + cells$cell
stopifnot(sum(cells$layout == "even") == 560L, sum(cells$layout == "tpb") == 14L)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
TPB <- tpb_layout()
layout_of <- function(cell) if (cell$layout == "tpb") TPB else even_layout(cell$k, cell$R, cell$base, cell$commitment)

if (mode == "check") {
  # Compare the fast engine with qtp() on 3 programs in every 9th cell and all tpb cells
  pick <- cells[cells$cell %% 9 == 0 | cells$layout == "tpb", ]
  worst <- 0
  for (i in seq_len(nrow(pick))) {
    cell <- pick[i, ]; lay <- layout_of(cell); n <- if (cell$layout == "tpb") 1L else 3L
    n <- max(n, 2L); set.seed(cell$seed + 5000000L)
    x <- simulate(lay, cell$tau, cell$vary, cell$shift, n)
    for (p in c("REL", "PREQ", "POOL")) {
      t <- taus(p, lay, x$Y, x$truth, n); s <- score(lay, x$Y, t, n)
      for (b in seq_len(n)) {
        d <- do.call(rbind, lapply(seq_along(lay), function(r) {
          l <- lay[[r]]; f <- l$first
          data.frame(source_id = l$source, relation = paste0("r", r), year = l$year, estimate = x$Y[[r]][b, ], se = l$se,
                     delta = if (is.na(f)) MU else x$Y[[r]][b, f], delta_se = if (is.na(f)) 0 else l$se[f],
                     anchor_type = if (is.na(f)) "theory_derived" else "historical",
                     anchor_id = if (is.na(f)) "theory" else l$source[f],
                     anchor_year = if (is.na(f)) 1999 else l$year[f])
        }))
        arg <- switch(p, REL = "relation", PREQ = "prequential", POOL = t[[1L]][b])
        f <- suppressWarnings(qtp(d, commitment = "provided", tau = arg)); u <- summary(f); r <- f$rows
        k <- r$included & !is.na(r$crps)
        mine <- c(mean(s$cov[b, ]), mean(s$z2[b, ]), s$skill[b], s$se[b], s$slog[b], ncol(s$cov))
        theirs <- c(mean(r$covered_95[k]), mean(r$z[k]^2), u$skill_crps, u$skill_crps_se, u$skill_log, sum(k))
        dif <- abs(mine - theirs)
        if (anyNA(dif) || max(dif) > 1e-8) {
          print(cell); print(p); print(rbind(mine, theirs)); stop("The engine and qtp() differ")
        }
        worst <- max(worst, dif)
      }
    }
  }
  cat("CHECK PASSED:", nrow(pick), "cells; largest difference", format(worst), "\n")
} else {
  t0 <- Sys.time()
  cl <- parallel::makePSOCKcluster(workers)
  on.exit(parallel::stopCluster(cl))
  fns <- setdiff(ls(), c("cl", "args", "t0", "on.exit"))
  parallel::clusterExport(cl, fns)
  res <- parallel::parLapplyLB(cl, rev(seq_len(nrow(cells))), function(i) summarize(cells[i, ], layout_of(cells[i, ]), N))
  parallel::stopCluster(cl)
  res <- do.call(rbind, res); res <- res[order(res$cell), ]
  utils::write.csv(res, file.path(out, "cells.csv"), row.names = FALSE)
  writeLines(c(paste("programs per cell:", N), paste("minutes:", round(as.numeric(Sys.time() - t0, units = "mins"), 1)),
               paste("commit:", system("git rev-parse HEAD", intern = TRUE)), utils::capture.output(sessionInfo())),
             file.path(out, "session.txt"))
  cat("DONE:", nrow(cells), "cells,", N, "programs each\n")
}
