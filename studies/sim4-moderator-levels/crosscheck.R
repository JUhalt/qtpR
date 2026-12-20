# sim4-moderator-levels. Independent cross-check (gate G5 of protocol.md, P11).
#
# Rscript crosscheck.R --repo=<package source> --out=<output root> [--reseeded=<cell ids>] [--dry]
#                      [--part=A|B|AB]
#
# Written apart from run.R and verdict.R; it calls no function of the package or of those scripts.
# Part A. From the simulated values that run.R saved for blocks 1 and 2 of every cell (raw/), it
#   rebuilds procedures L, O, A and the shadow Lsh from the sheet with its own reading of the
#   scoring rules of ?qtp (benchmark, holdout "source", DerSimonian-Laird tau per relation, the
#   cumulative reference forecaster, the normal CRPS, coverage of the 95% interval, the
#   source-clustered SE) and compares scored count, coverage, mean CRPS skill and its SE with
#   run.R's values for the same programs. Both raw blocks of every cell must be present.
# Part B. From the per-program values in units/, it recomputes with its own code the pooled
#   deciding measures of L and O (M1, M3, M3', M4, M5, M5s, M6, M7: estimate and Monte Carlo SE)
#   in two cells: the control C0 and the cell with spread .08, overlap .5 and complete dependence.
#   Failed programs (rows without a scored count) are left out, as verdict.R leaves them out of
#   the estimates it prints.
# Writes crosscheck.csv under --out (not in --dry), with the md5 of this script in every row.
# verdict.R checks Part A at 1e-9 and compares Part B with its own values at 1e-9.
# --dry (smoke test, P13): computes everything and prints only shapes and whether Part A agrees.
# --part: B alone is used only by the known-answer test of verdict.R (P11); the frozen commands
#   run both parts.
# --reseeded=<ids> must equal the list that verdict.R wrote to g4-failed.txt on its exit 3.

args <- commandArgs(TRUE)
arg <- function(k) {
  h <- grep(paste0("^--", k, "="), args, value = TRUE)
  if (length(h) > 1L) stop("--", k, " given more than once")
  if (length(h)) sub(paste0("^--", k, "="), "", h[1L]) else NULL
}
REPO <- arg("repo"); OUT <- arg("out"); DRY <- "--dry" %in% args
PART <- if (is.null(arg("part"))) "AB" else arg("part")
RES <- if (is.null(arg("reseeded"))) integer() else sort(as.integer(strsplit(arg("reseeded"), ",")[[1L]]))
if (is.null(REPO) || is.null(OUT) || !PART %in% c("A", "B", "AB"))
  stop("usage: Rscript crosscheck.R --repo=<package source> --out=<output root> [--reseeded=ids] [--dry] [--part=A|B|AB]")
if (startsWith(tolower(normalizePath(tempdir(), winslash = "/", mustWork = FALSE)), "c:/users"))
  stop("R's session folder lies under C:/Users; set TMPDIR, TMP and TEMP to C:/qtpR-sim/tmp (FREEZE.md)")
here <- local({ f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)); if (length(f)) dirname(normalizePath(f[1L], winslash = "/")) else getwd() })
XC_MD5 <- unname(tools::md5sum(file.path(here, "crosscheck.R")))
if (length(RES)) {
  gf <- file.path(OUT, "g4-failed.txt")
  if (!file.exists(gf)) stop("--reseeded given, but verdict.R wrote no g4-failed.txt")
  want <- sort(as.integer(strsplit(trimws(readLines(gf, warn = FALSE)[1L]), ",")[[1L]]))
  if (!identical(RES, want)) stop("--reseeded differs from g4-failed.txt")
}
setup <- readRDS(file.path(OUT, "setup.rds"))
des <- setup$design

## ------------------------------------------------------------ the sheet, read directly
sh <- utils::read.csv(file.path(REPO, "inst/extdata/tpb.csv"), stringsAsFactors = FALSE, na.strings = c("", "NA"))
lvl <- utils::read.csv(file.path(REPO, "data-raw/tpb-moderator-levels.csv"), stringsAsFactors = FALSE)
n <- nrow(sh)
is_level <- seq_len(n) %in% lvl$row
name_to_id <- tapply(sh$source_id, sh$source, function(x) if (length(unique(x)) == 1L) x[1L] else NA)
anchor <- unname(name_to_id[sh$anchor_source])
has_obs <- !is.na(sh$estimate) & !is.na(sh$se)
# benchmark of each label: the row of the anchor source, with an SE, whose estimate is the commitment
bench_of <- sapply(split(seq_len(n), sh$relation), function(i) {
  b <- i[!is.na(anchor[i]) & sh$source_id[i] == anchor[i] & has_obs[i] & !is.na(sh$delta[i]) & abs(sh$estimate[i] - sh$delta[i]) < 1e-12]
  if (length(b) == 1L) b else NA_integer_
})
scored_rule <- function(src, rel, yr, has, anc, anc_year) has & !is.na(bench_of[rel]) & !is.na(anc) & src != anc & !(yr < anc_year)
sc_L <- scored_rule(sh$source_id, sh$relation, sh$year, has_obs, anchor, sh$anchor_year)
labs <- sort(unique(sh$relation[sc_L]))
# the protocol's definition (P1): the benchmark is the label's earliest row with an SE (ties: data order)
earliest <- vapply(labs, function(r) { i <- which(sh$relation == r & has_obs); i[order(sh$year[i], i)][1L] }, 0L)
if (!all(earliest == bench_of[labs])) stop("the anchor rule and the earliest-row rule give different benchmarks")
sim <- which(sh$relation %in% labs & has_obs)
stopifnot(identical(as.integer(sim), as.integer(setup$sim)), sum(sc_L) == setup$K$counts[["L"]])
lev_se <- which(is_level & has_obs)
stopifnot(identical(as.integer(lev_se), as.integer(setup$lev_se)))
gkey <- paste(sh$source_id[lev_se], sh$relation[lev_se], sep = "|")
gorder <- unique(gkey[order(match(sh$source_id[lev_se], c("McEachan2011", "Somoray2024", "Li2019")), sh$relation[lev_se])])
stopifnot(identical(gorder, names(setup$groups)))

## ------------------------------------------------------------ own scoring
crps_n <- function(y, m, s) { z <- (y - m) / s; s * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi)) }
dl_tau <- function(y, s) {
  if (length(y) < 2L) return(NA_real_)
  w <- 1 / s^2; mu <- sum(w * y) / sum(w); Q <- sum(w * (y - mu)^2)
  sqrt(max(0, (Q - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w))))
}
cl_se <- function(x, g) {
  k <- !is.na(x); x <- x[k]; g <- g[k]
  G <- length(unique(g)); if (G < 2L) return(NA_real_)
  dev <- tapply(x - mean(x), g, sum)
  sqrt(G / (G - 1) * sum(dev^2)) / length(x)
}
# rows: data frame with source_id, relation, year, estimate, se, delta, delta_se, scored
score_set <- function(r) {
  out_cov <- out_sk <- rep(NA_real_, nrow(r))
  for (lab in unique(r$relation[r$scored])) {
    i <- which(r$relation == lab)
    e <- i[!is.na(r$estimate[i]) & !is.na(r$se[i])]
    tau <- dl_tau(r$estimate[e], r$se[e])
    for (j in i[r$scored[i]]) {
      sd_c <- sqrt(r$se[j]^2 + r$delta_se[j]^2 + 2 * tau^2)
      out_cov[j] <- abs((r$estimate[j] - r$delta[j]) / sd_c) <= qnorm(.975)
      prior <- e[r$year[e] < r$year[j]]
      if (length(prior)) {
        w <- 1 / (r$se[prior]^2 + tau^2)
        m <- sum(w * r$estimate[prior]) / sum(w)
        sd_r <- sqrt(r$se[j]^2 + 1 / sum(w) + tau^2)
        out_sk[j] <- crps_n(r$estimate[j], m, sd_r) - crps_n(r$estimate[j], r$delta[j], sd_c)
      }
    }
  }
  s <- r$scored
  c(n = sum(s), cov = mean(out_cov[s]), skill = mean(out_sk[s], na.rm = TRUE), se = cl_se(out_sk[s], r$source_id[s]))
}
base_rows <- data.frame(source_id = sh$source_id, relation = sh$relation, year = sh$year, estimate = sh$estimate,
                        se = sh$se, delta = sh$delta, delta_se = sh$delta_se, anchor = anchor, anchor_year = sh$anchor_year,
                        stringsAsFactors = FALSE)
set_scored <- function(r) { r$scored <- scored_rule(r$source_id, r$relation, r$year, !is.na(r$estimate) & !is.na(r$se), r$anchor, r$anchor_year); r }
set_values <- function(y_sim) {
  r <- base_rows
  r$estimate[sim] <- y_sim
  inl <- r$relation %in% labs
  r$delta[inl] <- r$estimate[bench_of[r$relation[inl]]]
  r
}
codes <- c(L = 1, O = 2, A = 3, Lsh = 9)
partA <- NULL
if (PART %in% c("A", "AB")) {
  partA <- list()
  for (cc in des$cell) {
    ss <- if (cc %in% RES) "2" else "1"
    files <- file.path(OUT, "raw", sprintf("s%s_c%02d_b%03d.rds", ss, cc, 1:2))
    if (!all(file.exists(files))) stop("cell ", cc, ": raw block 1 or 2 is missing")
    levels_cell <- des$mode[des$cell == cc] == "levels"
    om <- des$omega[des$cell == cc]
    procs <- if (levels_cell) c("L", "O", "A", "Lsh") else c("L", "A")
    dmax <- stats::setNames(rep(0, length(procs)), procs)
    nprog <- 0L
    for (f in files) {
      R <- readRDS(f)$raw
      u <- readRDS(sub("[/\\\\]raw[/\\\\]", "/units/", f))$meas
      for (k in seq_len(nrow(R))) {
        b <- R[k, 1]; i <- R[k, 2]
        y_sim <- R[k, 2 + seq_along(sim)]
        yO_saved <- R[k, 2 + length(sim) + seq_along(gorder)]
        ysh <- R[k, 2 + length(sim) + length(gorder) + seq_along(lev_se)]
        rL <- set_scored(set_values(y_sim))
        got <- list(L = score_set(rL), A = score_set(set_scored(rL[!is_level, ])))
        if (levels_cell) {
          add <- do.call(rbind, lapply(gorder, function(g) {
            rows <- lev_se[gkey == g]
            s <- sh$se[rows]; w <- (1 / s^2) / sum(1 / s^2)
            o <- if (sh$source_id[rows[1]] %in% c("Li2019", "McEachan2011")) 0 else om   # P5, ruling R3: fixed at 0
            V <- o * outer(s, s); diag(V) <- s^2
            x <- rL[rows[1], ]
            x$estimate <- sum(w * rL$estimate[rows]); x$se <- sqrt(sum(w * (V %*% w)))
            x
          }))
          stopifnot(max(abs(add$estimate - yO_saved)) < 1e-12)
          got$O <- score_set(set_scored(rbind(rL[!is_level, ], add)))
          rS <- rL
          rS$estimate[lev_se] <- ysh
          got$Lsh <- score_set(set_scored(rS))
        }
        for (p in procs) {
          row <- u[!is.na(u[, "proc"]) & u[, "block"] == b & u[, "i"] == i & u[, "proc"] == codes[[p]], c("n", "cov", "skill", "se")]
          dmax[[p]] <- max(dmax[[p]], abs(got[[p]] - row))
        }
        nprog <- nprog + 1L
      }
    }
    for (p in procs)
      partA[[length(partA) + 1L]] <- data.frame(part = "A", cell = cc, proc = p, measure = "per-program n, coverage, skill, SE",
                                                est = NA, m = NA, max_abs_diff = dmax[[p]], programs = nprog)
  }
  partA <- do.call(rbind, partA)
}

## ------------------------------------------------------------ Part B (P8 measures, own code)
mcse <- function(x, blk) { k <- !is.na(x); bm <- tapply(x[k], blk[k], mean); c(mean(x[k]), sd(bm) / sqrt(length(bm))) }
partB <- NULL
if (PART %in% c("B", "AB")) {
  partB <- list()
  pick <- c(des$cell[des$mode == "levels" & des$spread == "0" & des$omega == 0 & des$dep == "independent"],
            des$cell[des$mode == "levels" & des$spread == "0.08" & des$omega == .5 & des$dep == "complete"])
  for (cc in pick) {
    ss <- if (cc %in% RES) "2" else "1"
    fs <- list.files(file.path(OUT, "units"), pattern = sprintf("^s%s_c%02d_b[0-9]+[.]rds$", ss, cc), full.names = TRUE)
    if (!length(fs)) next
    M <- do.call(rbind, lapply(fs, function(f) readRDS(f)$meas))
    M <- M[!is.na(M[, "proc"]) & !is.na(M[, "block"]), , drop = FALSE]
    get <- function(code) { x <- as.data.frame(M[M[, "proc"] == code, , drop = FALSE]); x[order(x$block, x$i), ] }
    L <- get(1); O <- get(2); Sh <- get(9)
    stopifnot(identical(L$block, O$block), identical(L$i, O$i), identical(L$block, Sh$block), identical(L$i, Sh$i))
    ok <- !is.na(L$n) & !is.na(O$n) & !is.na(Sh$n)          # failed programs left out
    L <- L[ok, ]; O <- O[ok, ]; Sh <- Sh[ok, ]
    q <- qnorm(.975)
    own <- function(S, SE, blk) {
      out <- rep(NA, length(S))
      for (ix in split(seq_along(S), blk)) {
        R <- length(ix); Tm <- (sum(S[ix]) - S[ix]) / (R - 1)
        out[ix] <- abs(S[ix] - Tm) > q * SE[ix] * sqrt(R / (R - 1))
      }
      out
    }
    tgt <- function(S, SE, ST, blk) {
      out <- rep(NA, length(S))
      for (ix in split(seq_along(S), blk)) {
        R <- length(ix)
        out[ix] <- vapply(seq_len(R), function(j) {
          o <- ST[ix][-j]
          abs(S[ix][j] - mean(o)) > q * sqrt(SE[ix][j]^2 + var(o) / (R - 1))
        }, TRUE)
      }
      out
    }
    add <- function(p, meas, x, blk) partB[[length(partB) + 1L]] <<- data.frame(part = "B", cell = cc, proc = p, measure = meas,
      est = mcse(x, blk)[1], m = mcse(x, blk)[2], max_abs_diff = NA, programs = length(x))
    for (p in c("L", "O")) {
      X <- if (p == "L") L else O
      add(p, "M1 coverage, all scored rows", X$cov, X$block)
      add(p, "M4 coverage, other rows of level labels", X$cov_oth9, X$block)
      add(p, "M6 skill interval misses own expectation", as.numeric(own(X$skill, X$se, X$block)), X$block)
      add(p, "M7 reference forecaster coverage, rows with skill", X$rcov, X$block)
    }
    add("L", "M3 coverage, level rows", L$cov_lev, L$block)
    add("O", "M3' coverage, overall rows of level reviews", O$cov_ovr, O$block)
    add("L", "M5 skill interval misses overall-only target", as.numeric(tgt(L$skill, L$se, O$skill, L$block)), L$block)
    add("L", "M5s skill interval misses shadow target", as.numeric(tgt(L$skill, L$se, Sh$skill, L$block)), L$block)
  }
  partB <- do.call(rbind, partB)
}
res <- rbind(partA, partB)
res$xc_md5 <- rep(XC_MD5, NROW(res))
okA <- if (is.null(partA)) NA else all(partA$max_abs_diff <= 1e-9)
if (DRY) {
  cat(sprintf("crosscheck dry run: Part A %d rows over %d cells, agreement at 1e-9: %s; Part B %d rows computed. Nothing written.\n",
              NROW(partA), length(unique(partA$cell)), okA, NROW(partB)))
} else {
  utils::write.csv(res, file.path(OUT, "crosscheck.csv"), row.names = FALSE)
  cat(sprintf("crosscheck: Part A %d rows, agreement at 1e-9: %s; Part B %d rows written to crosscheck.csv\n",
              NROW(partA), okA, NROW(partB)))
}
