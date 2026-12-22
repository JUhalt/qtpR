# sim8-check-severity: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim8-check-severity/run.R check OUT [workers]
#   Rscript studies/sim8-check-severity/run.R pilot OUT [workers]
#   Rscript studies/sim8-check-severity/run.R full  OUT [workers]
# pilot and full run the checks first. Both resume: give the same command
# again after an interruption, and finished chunks are skipped.
args <- commandArgs(TRUE)
mode <- args[1]; out <- args[2]
workers <- if (length(args) > 2) as.integer(args[3]) else 10L
stopifnot(mode %in% c("check", "pilot", "full"), !is.na(out), nzchar(out), workers >= 1L)
HERE <- "studies/sim8-check-severity"
SHEET <- "inst/extdata/tpb.csv"
stopifnot(file.exists("DESCRIPTION"), file.exists(file.path(HERE, "run.R")),
          unname(tools::md5sum(SHEET)) == "7b26e1ad2c1bf1606216d6fd38805517")
dir.create(file.path(out, "chunks"), showWarnings = FALSE, recursive = TRUE)
MU <- .3
BASE <- if (mode == "pilot") 690000000L else 610000000L   # the pilot is not part of the study
DRAWS <- 1000L                                            # B of qtp_check()
FULL <- if (mode == "pilot") 2L else 500L                 # in a sound layout, programs with every figure (section 4.3)

# ---- layouts and cells (protocol, section 4) ---------------------------------
grid <- expand.grid(R = c(4L, 16L), k = c(5L, 12L, 25L), tau = c(.05, .15))
layouts <- rbind(
  data.frame(layout = "tpb", R = 35L, k = NA, tau = NA, kind = "tpb"),
  data.frame(layout = sprintf("R%d-k%d-tau%s", grid$R, grid$k, sub("0", "", grid$tau)), grid, kind = "plain"),
  data.frame(layout = c("theory", "one-large-source", "uneven-se", "single-R16", "single-R4"),
             R = c(16L, 16L, 16L, 16L, 4L), k = 12L, tau = .15,
             kind = c("theory", "large", "uneven", "single", "single")))
layouts$id <- seq_len(nrow(layouts))
ARMS <- c("bias", "bias-mixed", "narrow", "heavy", "source", "wrong-row")
cells <- rbind(
  data.frame(role = "null", layout = layouts$layout, arm = "none", N = 3000L),
  data.frame(role = "arm", layout = "tpb", arm = ARMS, N = 500L),
  data.frame(role = "arm-small", layout = "R4-k12-tau.15", arm = ARMS, N = 500L))
cells <- cbind(cell = seq_len(nrow(cells)), cells, layouts[match(cells$layout, layouts$layout), c("R", "k", "tau", "kind", "id")])
rownames(cells) <- NULL
stopifnot(nrow(cells) == 30L, !anyNA(cells$id))

synthetic <- function(R, k, tau, kind) {
  s <- if (kind == "uneven") seq(.005, .10, length.out = k) else .08 * seq(.5, 1.5, length.out = k)
  do.call(rbind, lapply(seq_len(R), function(r) {
    o <- (((seq_len(k) - 1L) * 7L + r) %% k) + 1L   # the same SEs in an order that differs by relation
    stopifnot(!anyDuplicated(o))
    j <- seq_len(k)
    # a source reports one row in each of 4 neighboring relations, or one row in all
    source <- sprintf("g%02d_%02d", if (kind == "single") r else (r - 1L) %/% 4L + 1L, j)
    if (kind == "large") source[j %in% 2:4] <- "large"
    theory <- kind == "theory"
    data.frame(source_id = source, relation = sprintf("r%02d", r), year = 2000L + j,
               estimate = MU + j / 1000, se = s[o], delta = MU + if (theory) 0 else 1 / 1000,
               delta_se = if (theory) 0 else s[o][1L], anchor_type = if (theory) "theory_derived" else "historical",
               anchor_id = if (theory) "theory" else source[1L], anchor_year = if (theory) 2000L else 2001L)
  }))
}

# A layout: the user's sheet, a template fit on it, and the truth
make_layout <- function(l) {
  tpb <- l$kind == "tpb"
  if (tpb) {
    sheet <- qtp_read(SHEET)
    f <- suppressWarnings(qtp(sheet, commitment = "provided"))$rows
    scored <- f$included & !is.na(f$crps)
    stopifnot(all(evidence_rows(f)[scored]))
    sheet <- sheet[evidence_rows(f) & f$relation %in% f$relation[scored], ]
  } else sheet <- synthetic(l$R, l$k, l$tau, l$kind)
  rownames(sheet) <- NULL
  fit <- suppressWarnings(qtp(sheet, commitment = "provided"))
  d <- fit$rows
  scored <- which(d$included & !is.na(d$crps))
  names <- unique(d$relation); rel <- match(d$relation, names)
  first <- vapply(seq_along(names), function(r) {
    i <- which(rel == r & d$same_source %in% TRUE & d$estimate == d$delta & d$se == d$delta_se)
    if (l$kind == "theory") NA_integer_ else { stopifnot(length(i) == 1L); i }
  }, 1L)
  if (tpb) {
    stopifnot(nrow(d) == 302L, length(scored) == 267L, length(names) == 35L,
              length(unique(d$source_id[scored])) == 47L)
    tau <- vapply(seq_along(names), function(r) sqrt(tau2_estimate(d$estimate[rel == r], d$se[rel == r]^2, "PM")), 0)
    mu <- vapply(seq_along(names), function(r) re_mean(d$estimate[rel == r], d$se[rel == r]^2, tau[r])[["mu"]], 0)
  } else { tau <- rep(l$tau, length(names)); mu <- rep(MU, length(names)) }
  stopifnot(all(mu > 0))                                             # "too optimistic" is upward in every relation
  own <- sqrt(tau[rel]^2 + d$se^2)                                   # SD of an estimate around its mean
  com <- ifelse(is.na(first), 0, sqrt(tau^2 + d$se[first]^2))[rel]   # SD of the commitment
  sd <- sqrt(own^2 + com^2)
  X <- stats::model.matrix(~ relation, d[scored, ])
  base <- qr(X); full <- qr(cbind(X, stats::model.matrix(~ source_id, d[scored, ])))
  k <- tabulate(rel); nsc <- tabulate(rel[scored], length(names))
  list(sheet = sheet, fit = fit, scored = scored, rel = rel, names = names, first = first, tau = tau, mu = mu,
       own = own, sd = sd, med = vapply(seq_along(names), function(r) stats::median(sd[scored][rel[scored] == r]), 0),
       k = k, nsc = nsc, ten = which(k >= 10L & nsc > 1L), source = match(d$source_id, unique(d$source_id)),
       Q0 = qr.Q(base)[, seq_len(base$rank), drop = FALSE], Q1 = qr.Q(full)[, seq_len(full$rank), drop = FALSE],
       id = l$id)
}

# ---- one program -------------------------------------------------------------
# Estimates, SEs and commitments of program p: sound (arm "none") or with one violation.
# The first draws are the same for every arm, so each arm program has a sound twin.
simulate <- function(L, arm, p) {
  set.seed(BASE + 100000L * L$id + p)
  R <- length(L$names); e <- stats::rnorm(length(L$rel)); se <- L$sheet$se
  target <- row <- NA_integer_
  if (arm == "heavy") e <- stats::qt(stats::pnorm(e), 3) / sqrt(3)
  if (arm == "source") e <- sqrt(.7) * e + sqrt(.3) * stats::rnorm(max(L$source))[L$source]
  y <- L$mu[L$rel] + L$own * e
  delta <- ifelse(is.na(L$first), L$mu, y[L$first])
  if (arm == "bias") delta <- delta + L$med
  if (arm == "bias-mixed") delta <- delta + L$med * sample(c(-1, 1), R, replace = TRUE)
  if (arm == "narrow") delta <- delta + L$med * sqrt(1 / .8^2 - 1) * stats::rnorm(R)
  if (arm == "wrong-row") {                     # one later row: value 3.4 SDs off, SE ten times too small
    target <- L$ten[sample.int(length(L$ten), 1L)]
    i <- L$scored[L$rel[L$scored] == target]; row <- i[sample.int(length(i), 1L)]
    y[row] <- y[row] + sample(c(-1, 1), 1L) * 3.4 * L$own[row]; se[row] <- se[row] / 10
  }
  list(y = y, se = se, delta = delta[L$rel], target = target, row = row)
}
# The fit that qtp() gives on these estimates, without its diagnostics (checked in mode "check")
refit <- function(L, x) {
  f <- L$fit; d <- f$rows
  d$estimate <- x$y; d$se <- x$se; d$delta <- x$delta
  ev <- rep(TRUE, nrow(d))
  t <- tau_rows(d, ev, "relation", "DL")
  f$rows <- score_rows(d, t$tau, t$source, ev)
  f
}
# ---- the fast engine ---------------------------------------------------------
# qtp_check() is called as it is, with two of its internal functions replaced:
# chk_pit() by the same calculation without the parts this study does not use,
# and chk_coverage() by nothing where its verdicts are not needed. The random
# numbers are drawn in the same order, so the p-values are the same numbers, not
# approximations. Mode "check" compares every cell with the package's own functions.
NEED <- list(reference = TRUE, all_rows = TRUE, coverage = TRUE)

# chk_draw_rows() without its two inner loops: sample.int(m, 1) takes 16 random bits
# and rejects values of m or more (R's default sample.kind "Rejection").
fast_rows <- function(cluster, B) {
  cluster <- as.character(cluster)
  idx <- split(seq_along(cluster), factor(cluster, levels = chk_sort(unique(cluster))))
  len <- lengths(idx, use.names = FALSE); K <- length(len); N <- K * B
  m <- rep(len, B); p2 <- 2^ceiling(log2(m)); stopifnot(max(len) < 2^15)
  state <- get(".Random.seed", globalenv())
  u <- floor(stats::runif(4 * N + 1000) * 65536)
  v <- numeric(N); j <- 0L
  for (i in seq_len(N)) repeat { j <- j + 1L; x <- u[j] %% p2[i]; if (x < m[i]) { v[i] <- x; break } }
  stopifnot(!anyNA(v))
  assign(".Random.seed", state, globalenv()); stats::runif(j)      # as many numbers used as by sample.int()
  matrix(unlist(idx, use.names = FALSE)[rep(cumsum(c(0L, len[-K])), B) + v + 1L], K)
}
# Anderson-Darling A^2 of each column (chk_pit_cols() without Kolmogorov-Smirnov)
ad_cols <- function(Z) {
  n <- nrow(Z); Z <- matrix(Z[order(col(Z), Z)], n)
  lF <- stats::pnorm(Z, log.p = TRUE); lS <- stats::pnorm(Z, lower.tail = FALSE, log.p = TRUE)
  -n - colSums((2 * seq_len(n) - 1) * (lF + lS[n:1, , drop = FALSE])) / n
}
# chk_pit(): the Anderson-Darling p of all rows and the median over the draws. Figures that
# are not needed are given as 1, which starts no finding, and are stored as missing.
fast_pit <- function(z, cluster, B, seed, label, sd, shared_sd, shared) {
  stopifnot(!anyNA(z), B > 0L)
  n <- length(z); r <- chk_loading(sd, shared_sd, shared); g <- match(shared, unique(shared)); u <- stats::pnorm(z)
  med <- all <- 1; mc <- any(r > 0); M <- if (mc) chk_null_size(B) else 0L
  if (!mc) all <- chk_ad_p(chk_ad_stat(z))
  if (label == "commitment" || NEED$reference) chk_with_seed(seed, {
    S <- fast_rows(cluster, B); obs <- ad_cols(matrix(z[S], nrow(S)))
    if (!mc) med <- stats::median(chk_ad_p(obs)) else {
      cl <- as.character(cluster); idx <- split(seq_len(n), factor(cl, levels = chk_sort(unique(cl))))
      m <- lengths(idx, use.names = FALSE); start <- cumsum(c(0L, m[-length(m)]))
      pick <- start + 1L + as.integer(floor(stats::runif(length(m) * M) * m))
      med <- stats::median(chk_mc_p(obs, ad_cols(chk_null_z(matrix(unlist(idx, use.names = FALSE)[pick], length(m)), r, g))))
      if (NEED$all_rows) {
        step <- max(1L, as.integer(1e6 %/% n)); null <- numeric()
        for (from in seq(1L, M, by = step)) {
          k <- min(step, M - from + 1L); null <- c(null, ad_cols(chk_null_z(matrix(seq_len(n), n, k), r, g)))
        }
        all <- chk_mc_p(ad_cols(matrix(z, n)), null)
      }
    }
  })
  data.frame(forecaster = label, n = n, clusters = length(unique(cluster)), ks_D = NA_real_, ks_p = NA_real_,
             ad_A2 = chk_ad_stat(z), ad_p = all, src_B = B, src_ks_p_median = NA_real_, src_ks_share_p05 = NA_real_,
             src_ad_p_median = med, src_ad_share_p05 = NA_real_, shared_r2 = mean(r^2), null_sims = M,
             tail_low = mean(u < .025), tail_high = mean(u > .975), n_tail_low = sum(u < .025), n_tail_high = sum(u > .975),
             z3_obs = sum(abs(z) > 3), z3_exp = n * 2 * stats::pnorm(-3), mean_z = mean(z), sd_z = stats::sd(z),
             deciles = "", stringsAsFactors = FALSE)
}
engine <- function(fast) {                     # puts the fast or the package's own functions in place
  ns <- asNamespace("qtpR")
  if (!exists("OWN", globalenv())) assign("OWN", mget(c("chk_pit", "chk_coverage"), envir = ns), globalenv())
  new <- if (!fast) OWN else list(chk_pit = fast_pit, chk_coverage = function(...) if (NEED$coverage) OWN$chk_coverage(...))
  for (v in names(new)) {
    f <- new[[v]]; if (fast) environment(f) <- globalenv()
    if (bindingIsLocked(v, ns)) unlockBinding(v, ns)
    assign(v, f, envir = ns)
  }
}
# The figures that a program needs. every: all of them; otherwise only what decides the two open checks
needs <- function(cell, p) {
  every <- cell$arm != "none" || p <= FULL
  list(every = every, reference = every,
       all_rows = every && (cell$arm == "source" || cell$arm == "none" && cell$layout %in% c("tpb", "R4-k12-tau.15")),
       coverage = every && cell$arm %in% c("none", "source"))
}

# F test of source after relation (the alternative rule of icc_z); 1 when no source has two rows
f_test <- function(L, z) {
  a <- sum(crossprod(L$Q0, z)^2); b <- sum(crossprod(L$Q1, z)^2)
  d1 <- ncol(L$Q1) - ncol(L$Q0); d2 <- length(z) - ncol(L$Q1)
  if (d1 < 1L || d2 < 1L) return(1)
  stats::pf(((b - a) / d1) / ((sum(z^2) - b) / d2), d1, d2, lower.tail = FALSE)
}

# ---- what is stored per program ----------------------------------------------
numbers <- function(d, rows) {
  s <- d[rows, ]
  c(coverage = mean(s$covered_95), skill = mean(s$skill_crps, na.rm = TRUE), cover50 = mean(abs(s$z) <= stats::qnorm(.75)),
    z2 = mean(s$z^2), log = mean(s$skill_log, na.rm = TRUE))
}
program <- function(L, cell, p) {
  x <- simulate(L, cell$arm, p); f <- refit(L, x); d <- f$rows
  need <- needs(cell, p); assign("NEED", need, globalenv())
  chk <- qtp_check(f, checks = c(if (need$every) "heterogeneity", "dependence", "calibration"), B = DRAWS,
                   seed = BASE + 100000L * L$id + p + 100000000L)
  fl <- chk$flags
  past <- function(check, id = NULL) sum(fl$untested_cutoff & fl$check == check & (if (is.null(id)) TRUE else fl$id %in% id))
  warns <- function(check) any(fl$check == check & fl$severity %in% c("warning", "serious"))
  cal <- chk$calibration; cc <- cal[cal$forecaster == "commitment", ]; cr <- cal[cal$forecaster == "reference", ]
  dep <- chk$dependence; tt <- chk$tau
  if (is.null(tt)) tt <- data.frame(k = 0, scored = 0, dl_outside_ci = FALSE, pm_dl_ratio = NA, loo_ratio = NA)
  act <- tt$k >= 3 & tt$scored > 0; big <- tt$k >= 5 & tt$scored > 0
  biggest <- function(v) if (any(!is.na(v))) max(abs(log(v)), na.rm = TRUE) else 0
  share <- function(z) max(0, c(z$tail_low, z$tail_high)[c(z$n_tail_low, z$n_tail_high) >= 5])
  tname <- L$names[x$target]                              # the relation with the wrong row, or NA
  # reported numbers here and in the sound twin: all scored rows, or the other rows of the relation with the wrong row
  rows <- if (is.na(x$row)) L$scored else setdiff(L$scored[L$rel[L$scored] == x$target], x$row)
  here <- numbers(d, rows)
  twin <- if (cell$arm == "none") here else numbers(refit(L, simulate(L, "none", p))$rows, rows)
  names(twin) <- paste0(names(twin), "_twin")
  zt <- (d$estimate - d$delta)[L$scored] / L$sd[L$scored]
  out <- data.frame(
    cell = cell$cell, program = p, failed = "", n = length(L$scored), clusters = dep$clusters[dep$score == "z"],
    # past the current cut-off, as the package reports it
    pit_c = past("pit_commitment"), pit_r = past("pit_reference"),
    tails_c = past("tails", "commitment"), tails_r = past("tails", "reference"),
    icc = past("icc_z"), dl = past("tau_dl_outside_ci"), ratio = past("tau_estimator_ratio"),
    inf = past("tau_influential_row"),
    # the figures behind them, and the F test
    med_c = cc$src_ad_p_median, med_r = cr$src_ad_p_median, tail_c = share(cc), tail_r = share(cr),
    deff = dep$deff[dep$score == "z"], out_dl = sum(act & tt$dl_outside_ci),
    max_ratio = biggest(tt$pm_dl_ratio[act & !tt$dl_outside_ci]), max_loo = biggest(tt$loo_ratio[big]),
    f_p = f_test(L, d$z[L$scored]),
    # findings on the relation with the wrong row
    target = if (is.na(x$target)) "" else tname, hit_dl = past("tau_dl_outside_ci", tname),
    hit_ratio = past("tau_estimator_ratio", tname), hit_inf = past("tau_influential_row", tname),
    # the coverage checks, which can warn now, and the PIT tests on all rows
    cov_narrow = warns("coverage_narrow"), cov_wide = warns("coverage_wide"),
    ref_narrow = warns("ref_coverage_narrow"), ref_wide = warns("ref_coverage_wide"),
    all_c = cc$ad_p, all_r = cr$ad_p, t(here), t(twin),
    true_cov = mean(abs(zt) <= stats::qnorm(.975)), true_z2 = mean(zt^2))
  # figures that were not computed are stored as missing
  if (!need$every) out[c("pit_r", "med_r", "dl", "ratio", "inf", "out_dl", "max_ratio", "max_loo", "hit_dl", "hit_ratio", "hit_inf")] <- NA
  if (!need$all_rows) out[c("all_c", "all_r")] <- NA
  if (!need$coverage) out[c("cov_narrow", "cov_wide", "ref_narrow", "ref_wide")] <- NA
  out
}
# Data frames with different columns below each other (a failed program has only the first three)
bind <- function(l) {
  n <- unique(unlist(lapply(l, names)))
  do.call(rbind, lapply(l, function(d) { d[setdiff(n, names(d))] <- NA; d[n] }))
}

# ---- mode "check" (protocol, section 7, gate G1) ------------------------------
same <- function(a, b, tol = 1e-8, what) {
  r <- all.equal(a, b, tolerance = tol, check.attributes = FALSE)
  if (!isTRUE(r)) stop("CHECK FAILED: ", what, ": ", paste(r, collapse = "; "))
}
check_cell <- function(cell) {
  L <- LAY[[cell$layout]]; p <- 90000L + cell$cell          # a program of its own, outside the study
  x <- simulate(L, cell$arm, p); f <- refit(L, x); d <- f$rows
  s <- L$sheet; s$estimate <- x$y; s$se <- x$se; s$delta <- x$delta
  q <- suppressWarnings(qtp(s, commitment = "provided"))
  for (v in c("included", "tau", "tau_source", "commitment_sd", "pred_sd", "z", "crps", "covered_95", "ref_delta",
              "ref_delta_se", "skill_crps", "skill_log")) same(d[[v]], q$rows[[v]], what = paste(cell$layout, cell$arm, v))
  # the package on both fits, and the fast engine with every figure, against each other
  g <- c("heterogeneity", "dependence", "calibration"); seed <- 7000L + cell$cell
  engine(FALSE); c1 <- qtp_check(f, checks = g, B = DRAWS, seed = seed); c2 <- qtp_check(q, checks = g, B = DRAWS, seed = seed)
  same(as.data.frame(c1), as.data.frame(c2), what = paste(cell$layout, cell$arm, "findings"))
  assign("NEED", list(reference = TRUE, all_rows = TRUE, coverage = TRUE), globalenv())
  engine(TRUE); c3 <- qtp_check(f, checks = g, B = DRAWS, seed = seed)
  exact <- function(a, b, what) if (!identical(a, b)) stop("CHECK FAILED: ", paste(cell$layout, cell$arm, what))
  use <- c("forecaster", "n", "clusters", "ad_A2", "ad_p", "src_ad_p_median", "tail_low", "tail_high", "n_tail_low", "n_tail_high")
  exact(c1$calibration[use], c3$calibration[use], "fast engine: figures")
  exact(c1$flags[names(c1$flags) != "message"], c3$flags[names(c3$flags) != "message"], "fast engine: findings")
  exact(list(c1$tau, c1$dependence, c1$coverage), list(c3$tau, c3$dependence, c3$coverage), "fast engine: tables")
  # with fewer figures asked for, those that remain do not change
  assign("NEED", list(reference = FALSE, all_rows = FALSE, coverage = FALSE), globalenv())
  c4 <- qtp_check(f, checks = g[-1L], B = DRAWS, seed = seed)
  exact(c1$calibration$src_ad_p_median[1L], c4$calibration$src_ad_p_median[1L], "short call: median p")
  tails <- use[7:10]; exact(list(c1$calibration[tails], c1$dependence), list(c4$calibration[tails], c4$dependence), "short call: other figures")
  # the F test against two linear models
  z <- d$z[L$scored]; h <- droplevels(data.frame(z, r = factor(d$relation[L$scored]), s = factor(d$source_id[L$scored])))
  if (cell$kind == "single") same(f_test(L, z), 1, what = "F test without a source that has two rows") else {
    A <- stats::anova(stats::lm(z ~ r, h), stats::lm(z ~ r + s, h))
    same(f_test(L, z), A[["Pr(>F)"]][2L], what = "F test")
  }
  # only the wrong row differs from the sound twin in that arm
  if (cell$arm == "wrong-row") {
    w <- simulate(L, "none", p)
    same(which(x$y != w$y), x$row, what = "wrong row, value"); same(which(x$se != w$se), x$row, what = "wrong row, SE")
    same(abs(x$y - w$y)[x$row] / L$own[x$row], 3.4, what = "wrong row, size")
    stopifnot(L$k[x$target] >= 10L, x$row %in% L$scored, identical(x$delta, w$delta))
  }
  same(simulate(L, cell$arm, p), x, 0, what = "seed")
  TRUE
}
# The generators of the violations, against their targets
check_arms <- function() {
  L <- LAY[["tpb"]]; M <- 2000L; i <- L$scored
  zz <- function(arm, M) vapply(seq_len(M), function(p) { x <- simulate(L, arm, 80000L + p); ((x$y - x$delta) / L$sd)[i] }, numeric(length(i)))
  near <- function(a, b, what) if (abs(mean(a) - b) > 4.5 * stats::sd(a) / sqrt(length(a))) stop("CHECK FAILED: ", what)
  for (arm in c("none", "source", "heavy")) near(colMeans(zz(arm, M)^2), 1, paste("mean z^2,", arm))
  r <- L$sd[i] / L$med[L$rel[i]]
  b <- zz("bias", M); near(colMeans(b), -mean(1 / r), "mean z, bias"); near(colMeans(b^2), mean(1 + 1 / r^2), "mean z^2, bias")
  b <- zz("bias-mixed", M); near(colMeans(b), 0, "mean z, mixed bias"); near(colMeans(b^2), mean(1 + 1 / r^2), "mean z^2, mixed bias")
  near(colMeans(zz("narrow", M)^2), mean(1 + (1 / .8^2 - 1) / r^2), "mean z^2, narrow")
  # two rows of one source in different relations correlate .3
  pair <- NULL
  for (s in unique(L$source[i])) { j <- i[L$source[i] == s]; j <- j[!duplicated(L$rel[j])]; if (length(j) > 1L) { pair <- j[1:2]; break } }
  e <- vapply(seq_len(M), function(p) ((simulate(L, "source", 80000L + p)$y - L$mu[L$rel]) / L$own)[pair], numeric(2))
  near(e[1L, ] * e[2L, ], .3, "correlation within a source")
  TRUE
}

# ---- run ---------------------------------------------------------------------
suppressMessages(pkgload::load_all(".", quiet = TRUE))
code <- c("DESCRIPTION", "NAMESPACE", sort(list.files("R", full.names = TRUE)), SHEET, file.path(HERE, "run.R"))
key <- tempfile(); writeLines(paste(basename(code), tools::md5sum(code)), key)
stamp <- unname(tools::md5sum(key))
if (mode == "pilot") cells$N <- 4L          # two programs with every figure and two short ones per sound layout
size <- if (mode == "pilot") 2L else 50L
LAY <- lapply(split(layouts, layouts$id), make_layout); names(LAY) <- layouts$layout

todo <- NULL
if (mode != "check") {
  id <- file.path(out, "run-id.txt"); now <- c(paste("mode:", mode), paste("code:", stamp))
  if (file.exists(id) && !identical(readLines(id), now))
    stop("OUT holds a run of another mode or of other code; give another folder")
  writeLines(now, id)
  utils::write.csv(cells, file.path(out, "cells.csv"), row.names = FALSE)
  todo <- do.call(rbind, lapply(seq_len(nrow(cells)), function(c)
    data.frame(cell = c, from = seq(1L, cells$N[c], by = size), N = cells$N[c],
               rows = length(LAY[[cells$layout[c]]]$scored))))
  todo$file <- file.path(out, "chunks", sprintf("cell%02d-%04d.csv", todo$cell, todo$from))
  todo <- todo[order(todo$from > FULL & cells$role[todo$cell] == "null", -todo$rows, todo$from), ]
}
passed <- file.path(out, "check-passed.txt")
need <- mode == "check" || !file.exists(passed) || !identical(readLines(passed, 1L), stamp)
one_chunk <- function(i) {
  t <- todo[i, ]; if (file.exists(t$file)) return(0)
  cell <- cells[t$cell, ]; t0 <- proc.time()
  # a program that stops with an error is stored as failed; verdict.R counts it against the check
  res <- bind(lapply(t$from:min(t$from + size - 1L, t$N), function(p)
    tryCatch(program(LAY[[cell$layout]], cell, p), error = function(e)
      data.frame(cell = cell$cell, program = p, failed = gsub("[\r\n\",]+", " ", paste("error:", conditionMessage(e)))))))
  used <- proc.time() - t0
  res$cpu <- sum(used[1:2]) / nrow(res); res$elapsed <- used[[3L]] / nrow(res)
  part <- paste0(t$file, ".part", Sys.getpid())         # a chunk is there in full or not at all
  utils::write.csv(res, part, row.names = FALSE)
  if (!suppressWarnings(file.rename(part, t$file)) && !file.exists(t$file)) stop("cannot write ", t$file)
  nrow(res)
}
cl <- parallel::makePSOCKcluster(workers)
parallel::clusterExport(cl, setdiff(ls(), c("cl", "args")))
invisible(parallel::clusterEvalQ(cl, { suppressMessages(pkgload::load_all(".", quiet = TRUE)); engine(TRUE) }))
if (need) {
  check_arms()
  big <- order(-vapply(cells$layout, function(l) length(LAY[[l]]$scored), 0L))
  ok <- parallel::clusterApplyLB(cl, big, function(i) check_cell(cells[i, ]))
  stopifnot(all(unlist(ok)))
  writeLines(c(stamp, format(Sys.time())), passed)
  cat("CHECK PASSED:", nrow(cells), "cells\n")
}
if (mode != "check") {
  t0 <- Sys.time(); left <- which(!file.exists(todo$file))
  cat("chunks to do:", length(left), "of", nrow(todo), "\n")
  done <- parallel::clusterApplyLB(cl, left, one_chunk)
  line <- paste(mode, "run:", sum(unlist(done)), "programs in",
                round(as.numeric(Sys.time() - t0, units = "mins"), 1), "minutes on", workers, "workers, ended", format(Sys.time()))
  cat(line, "\n", sep = "", file = file.path(out, "times.txt"), append = TRUE)
  writeLines(c(paste("commit:", system("git rev-parse HEAD", intern = TRUE)), paste("code:", stamp),
               readLines(key), utils::capture.output(utils::sessionInfo())), file.path(out, "session.txt"))
  truth <- LAY[["tpb"]]
  utils::write.csv(data.frame(relation = truth$names, rows = truth$k, scored = truth$nsc, mean = truth$mu, tau = truth$tau),
                   file.path(out, "truth-tpb.csv"), row.names = FALSE)
  stopifnot(all(file.exists(todo$file)))
  cat("DONE. ", line, "\n", sep = "")
}
parallel::stopCluster(cl)
