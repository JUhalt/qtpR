# REV-056: does the default tau = 0 of qtp_compare() give the right verdict when the
# literature is heterogeneous? Simulation defined in protocol.md (same folder).
#
#   Rscript run.R --repo=<package source> --out=<output folder> --mode=pilot|full [--cores=N]
#
# Optional: --cells=<list>   run only these cells (for example 17 or 1,5,20:30)
#           --keep-reps      also store the per-replication statistics in each cell file
#           --mode=followup --cells=<list>   the follow-up stage of protocol.md, section 7
#
# From the repository the script reads the package through pkgload::load_all(), the files
# that load_all() itself reads (DESCRIPTION, NAMESPACE, R/) once more for a checksum, and
# the commit through git. It writes only under --out. Base R and the parallel package only.
# One invocation at a time may use an output folder.

## ------------------------------------------------------------------------------------
## 1. Constants fixed by protocol.md (nothing below this block is a free choice)
## ------------------------------------------------------------------------------------
P <- list(
  id = "REV-056",
  true_tau = c(0, .1, .2),                     # register
  k_new = c(10L, 30L, 100L),                   # register: new samples per relation
  n_rel = c(1L, 8L),                           # 1 = the documented single-relation call; 8 = middle level of sim2 2c
  u_pairs = list(c(0, 0), c(0, .1), c(.1, 0), c(.05, .15)),   # register: stated SDs (u_a, u_b)
  bias_grid = c(-.15, -.10, -.05, 0, .05, .10, .15),          # register: biases from -.15 to .15
  null_anchor = c(0, .05, .10, .15),           # bias of the wider commitment in the solved null cells
  n_support = 60:400,                          # sim2 2c: sample sizes, s = 1 / sqrt(n - 3)
  mu_range = c(.2, .5),                        # sim2 2c: relation means
  alpha = .05,                                 # two-sided level of the test of the mean gain
  reps = c(pilot = 500L, full = 4000L, followup = 60000L),
  pkg_reps = 5L,                               # replications per cell also run through summary()
  pkg_tol = 1e-9,                              # sim2 convention for fast path against package path
  truth_tol = 1e-9,                            # analytic expectation against quadrature of qtp_compare()
  null_tol = 1e-12,                            # |expected gain| in a constructed null cell
  seed = c(pilot = 5609001L, full = 5602026L, followup = 5605001L),
  pilot_step = 67L,                            # pilot cells: every 67th cell of the full design
  batch_rows = 40000L                          # rows scored per qtp_compare() call
)
# Procedures (protocol.md, section 5). All score the same samples of a replication.
#   tau0  tau omitted: the default under test
#   dl    DL estimate of each relation from its own scored samples (as sim2 2c)
#   true  the true tau (oracle)
#   dle   DL estimate of each relation from K earlier, independent samples of that relation
#   dlp   one DL estimate from all scored rows of the call (no relation labels); at J = 1 this
#         is the same computation as dl, and the dlp columns repeat the dl columns
PROCS <- c("tau0", "dl", "true", "dle", "dlp")
SCORES <- c("log", "crps")
GAIN_COL <- c(log = "log_score_gain", crps = "crps_gain")
PAIRS <- list(dl_tau0 = c("dl", "tau0"), dl_true = c("dl", "true"), tau0_true = c("tau0", "true"),
              dle_true = c("dle", "true"), dlp_true = c("dlp", "true"))

## ------------------------------------------------------------------------------------
## 2. Truth: exact expected gains (protocol.md, section 3.3)
## ------------------------------------------------------------------------------------
# An observation is y = mu + N(0, tau^2) + N(0, s^2), so y ~ N(mu, s^2 + tau^2). A commitment
# with bias b and stated SD u, scored with tau_s, forecasts N(mu + b, s^2 + u^2 + tau_s^2).
# The expectations below are exact for a given s; the mean over the 341 equally likely
# sample sizes is a finite sum.
S2 <- 1 / (P$n_support - 3)

exp_log_score <- function(b, u, tau_true, tau_scored) {
  vf <- S2 + u^2 + tau_scored^2
  vt <- S2 + tau_true^2
  mean(-0.5 * log(2 * pi * vf) - (vt + b^2) / (2 * vf))
}

# E CRPS = E|X - y| - E|X - X'| / 2 with X, X' ~ forecast (Gneiting & Raftery 2007, eq. 21).
exp_crps <- function(b, u, tau_true, tau_scored) {
  vf <- S2 + u^2 + tau_scored^2
  vt <- S2 + tau_true^2
  w <- sqrt(vf + vt)
  a <- abs(b)
  mean(w * sqrt(2 / pi) * exp(-a^2 / (2 * w^2)) + a * (2 * stats::pnorm(a / w) - 1) - sqrt(vf / pi))
}

# Expected gains of the revision (b_b, u_b) over the predecessor (b_a, u_a), oriented as in
# qtp_compare(): log gain = revised - predecessor, CRPS gain = predecessor - revised.
exp_gain <- function(ba, bb, ua, ub, tau_true, tau_scored = tau_true) {
  c(log = exp_log_score(bb, ub, tau_true, tau_scored) - exp_log_score(ba, ua, tau_true, tau_scored),
    crps = exp_crps(ba, ua, tau_true, tau_scored) - exp_crps(bb, ub, tau_true, tau_scored))
}

# |bias| of the sharper commitment (stated SD u_sharp) at which its expected score under
# the true predictive distribution equals that of the wider one (bias b_wide, SD u_wide).
solve_sharp_bias <- function(score, b_wide, u_wide, u_sharp, tau) {
  value <- function(b, u) if (score == "log") exp_log_score(b, u, tau, tau) else -exp_crps(b, u, tau, tau)
  target <- value(b_wide, u_wide)
  f <- function(b) value(b, u_sharp) - target
  if (f(0) <= 0 || f(1) >= 0) stop("no equal-score bias for ", score, " b_wide ", b_wide, " tau ", tau)
  r <- stats::uniroot(f, c(0, 1), tol = .Machine$double.eps)$root
  for (i in 1:3) {                      # polish: secant steps on a tight bracket
    h <- 1e-7
    step <- f(r) * 2 * h / (f(r + h) - f(r - h))
    if (is.finite(step)) r <- r - step
  }
  r
}

## ------------------------------------------------------------------------------------
## 3. Design: one row per cell, in a fixed order (protocol.md, section 4)
## ------------------------------------------------------------------------------------
build_design <- function() {
  anchor <- P$null_anchor
  rows <- list()
  add <- function(...) rows[[length(rows) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
  # bias cells of one (tau, u pair): the same for every J and K
  bias_cells <- function(tau, ua, ub) {
    out <- list()
    put <- function(ba, bb, type, nl, nc)
      out[[length(out) + 1L]] <<- data.frame(b_a = ba, b_b = bb, cell_type = type, null_log = nl,
                                             null_crps = nc, stringsAsFactors = FALSE)
    for (ba in c(0, .05, .10, .15)) for (bb in P$bias_grid) {
      if (ba == 0 && bb < 0) next                    # mirror image of (0, -bb)
      if (ua == ub && bb == ba) next                 # identical commitments: the gain is 0 in every sample
      lateral <- ua == ub && bb == -ba
      put(ba, bb, "grid", lateral, lateral)
    }
    if (ua != ub) for (score in SCORES) for (g in anchor) {
      if (ub > ua) {                                 # the revision is the wider commitment
        bs <- solve_sharp_bias(score, g, ub, ua, tau)
        put(bs, g, paste0("null_", score), score == "log", score == "crps")
        if (g > 0) put(bs, -g, paste0("null_", score), score == "log", score == "crps")
      } else {                                       # the predecessor is the wider commitment
        bs <- solve_sharp_bias(score, g, ua, ub, tau)
        put(g, bs, paste0("null_", score), score == "log", score == "crps")
        if (g > 0) put(g, -bs, paste0("null_", score), score == "log", score == "crps")
      }
    }
    do.call(rbind, out)
  }
  cache <- list()
  for (J in P$n_rel) for (K in P$k_new) for (tau in P$true_tau) for (up in P$u_pairs) {
    key <- paste(tau, up[1], up[2])
    if (is.null(cache[[key]])) cache[[key]] <- bias_cells(tau, up[1], up[2])
    b <- cache[[key]]
    add(n_rel = J, k_new = K, true_tau = tau, u_a = up[1], u_b = up[2], b)
  }
  d <- do.call(rbind, rows)
  d <- cbind(cell = seq_len(nrow(d)), d)
  eg <- t(mapply(function(ba, bb, ua, ub, tau) c(exp_gain(ba, bb, ua, ub, tau), exp_gain(ba, bb, ua, ub, tau, 0)),
                 d$b_a, d$b_b, d$u_a, d$u_b, d$true_tau))
  d$eg_log <- eg[, 1]; d$eg_crps <- eg[, 2]       # expected mean gain when scored with the true tau
  d$eg0_log <- eg[, 3]; d$eg0_crps <- eg[, 4]     # expected mean gain when scored with tau = 0
  d$primary_cluster <- ifelse(d$n_rel == 1L, "sample", "relation")
  rownames(d) <- NULL
  d
}

# The constructed null cells must have zero expected gain, and no other cell may.
check_design <- function(d) {
  for (m in SCORES) {
    nul <- d[[paste0("null_", m)]]
    eg <- d[[paste0("eg_", m)]]
    if (any(abs(eg[nul]) > P$null_tol))
      stop("a constructed null cell has a nonzero expected ", m, " gain: max ", max(abs(eg[nul])))
    if (any(abs(eg[!nul]) < 1e3 * P$null_tol))
      stop("a cell not constructed as a null has an expected ", m, " gain of numerically zero")
  }
  if (any(abs(d$b_a) > .15 + 1e-12) || any(abs(d$b_b) > .15 + 1e-12)) stop("a bias lies outside [-.15, .15]")
  max(abs(c(d$eg_log[d$null_log], d$eg_crps[d$null_crps])))
}

# Expected gains of one cell by quadrature of qtp_compare() itself: over y on a fine grid
# for each of the 341 sampling variances. Checks the formulas of section 2 against the
# package, and that the null cells are nulls for the package's scores.
quadrature_gain <- function(ba, bb, ua, ub, tau) {
  ns <- asNamespace("qtpR")
  z <- seq(-10, 10, by = .125)
  wz <- stats::dnorm(z) * .125
  est <- as.vector(outer(z, sqrt(S2 + tau^2)))        # y - mu, with mu = 0
  se <- rep(sqrt(S2), each = length(z))
  w <- rep(wz, times = length(S2)) / length(S2)
  truth <- ns$qtp_compare(est, se, ba, bb, predecessor_se = ua, revised_se = ub, tau = tau)
  dflt <- ns$qtp_compare(est, se, ba, bb, predecessor_se = ua, revised_se = ub)
  c(log = sum(w * truth$log_score_gain), crps = sum(w * truth$crps_gain),
    log0 = sum(w * dflt$log_score_gain), crps0 = sum(w * dflt$crps_gain))
}

truth_diff <- function(u) {
  q <- quadrature_gain(u$b_a, u$b_b, u$u_a, u$u_b, u$true_tau)
  max(abs(q - c(u$eg_log, u$eg_crps, u$eg0_log, u$eg0_crps)))
}

# One check per distinct (tau, u pair, bias pair); `apply_fun` is lapply or a cluster apply.
check_truth <- function(d, apply_fun = lapply) {
  key <- paste(d$true_tau, d$u_a, d$u_b, d$b_a, d$b_b)
  u <- d[!duplicated(key), c("true_tau", "u_a", "u_b", "b_a", "b_b", "eg_log", "eg_crps", "eg0_log", "eg0_crps")]
  worst <- max(unlist(apply_fun(lapply(seq_len(nrow(u)), function(i) as.list(u[i, ])), truth_diff)))
  if (!is.finite(worst) || worst > P$truth_tol)
    stop("analytic expected gains differ from quadrature of qtp_compare(): ", worst)
  c(combinations = nrow(u), max_abs_diff = worst)
}

## ------------------------------------------------------------------------------------
## 4. Seeds: one L'Ecuyer-CMRG stream per cell, one substream per replication
## ------------------------------------------------------------------------------------
# Stream of cell c: set.seed(base), then nextRNGStream() applied c times (the convention of
# studies/sim2-validation/R/design.R, cell_seed()). Replication r of the cell starts at the
# stream's substream r - 1 (nextRNGSubStream() applied r - 1 times). A cell, or one
# replication of it, can therefore be regenerated alone, on any worker and in any order.
cell_stream <- function(base, cell) {
  old <- RNGkind()
  on.exit(RNGkind(old[1], old[2], old[3]))
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(base)
  s <- .Random.seed
  for (i in seq_len(cell)) s <- parallel::nextRNGStream(s)
  s
}

## ------------------------------------------------------------------------------------
## 5. Data-generating process
## ------------------------------------------------------------------------------------
# New samples of J relations, K per relation. Copied from gen_revision() in
# studies/sim2-validation/R/generators.R (the Study 2c generator; lines 224-251 at commit
# a9ca985, of which 228 and 232-233) for one checkpoint per relation and no overlap, vectorized
# over relations, with k and tau as arguments: mu_j ~ U(.2, .5); n ~ uniform on 60:400;
# s = 1 / sqrt(n - 3); y = mu_j + N(0, tau^2) + N(0, s^2). Rows are ordered by relation.
#
# After the scored samples, K earlier samples of every relation are drawn from the same
# model (ye, se). They are independent of the scored samples, are never scored, and serve
# only the procedure dle. They are drawn last, so the scored samples of a replication do
# not depend on them.
gen_new_samples <- function(J, K, tau) {
  mu <- stats::runif(J, P$mu_range[1], P$mu_range[2])
  n <- sample(P$n_support, J * K, TRUE)
  s <- 1 / sqrt(n - 3)
  m <- rep(mu, each = K)
  y <- m + stats::rnorm(J * K, 0, tau) + stats::rnorm(J * K, 0, s)
  ne <- sample(P$n_support, J * K, TRUE)
  se <- 1 / sqrt(ne - 3)
  ye <- m + stats::rnorm(J * K, 0, tau) + stats::rnorm(J * K, 0, se)
  list(mu = m, y = y, s = s, ye = ye, se = se)
}

## ------------------------------------------------------------------------------------
## 6. One cell
## ------------------------------------------------------------------------------------
# Scoring is done by qtp_compare() and qtp_tau() on the stacked rows of a batch of
# replications (the scores are row-wise, so stacking changes nothing). The mean gain and its
# cluster-robust SE per replication re-express summary.qtp_comparison() and cluster_se()
# (R/checkpoints.R:168-177, R/accuracy.R:120-130) for complete, balanced data. The first
# pkg_reps replications of every cell are also run through qtp_tau(), qtp_compare() and
# summary() one at a time, exactly as a user would, and the cell fails if the two paths
# differ by more than pkg_tol (the sim2 convention: fast path against package path, 1e-9).
cell_metrics <- function(task) {
  t_start <- proc.time()[[3]]
  ns <- asNamespace("qtpR")
  d <- task$cell
  J <- d$n_rel; K <- d$k_new; n <- J * K
  tau <- d$true_tau; ua <- d$u_a; ub <- d$u_b; ba <- d$b_a; bb <- d$b_b
  R <- task$reps
  truth <- c(log = d$eg_log, crps = d$eg_crps)
  is_null <- c(log = d$null_log, crps = d$null_crps)
  crit <- c(smp = stats::qt(1 - P$alpha / 2, n - 1), rel = if (J > 1L) stats::qt(1 - P$alpha / 2, J - 1) else NA_real_)
  rel_id <- rep(sprintf("R%02d", seq_len(J)), each = K)
  scored <- if (J > 1L) PROCS else setdiff(PROCS, "dlp")     # at J = 1 dlp is dl

  keys <- as.vector(outer(SCORES, PROCS, paste, sep = "_"))
  M <- TS <- TR <- matrix(NA_real_, R, length(keys), dimnames = list(NULL, keys))
  est_names <- c("dl", "dle", "dlp")
  T_mean <- T_zero <- matrix(NA_real_, R, 3L, dimnames = list(NULL, est_names))
  timing <- c(generate = 0, tau = 0, score = 0, stats = 0, package = 0)
  tick <- function(what, expr) { t0 <- proc.time()[[3]]; v <- expr; timing[[what]] <<- timing[[what]] + proc.time()[[3]] - t0; v }
  pkg_maxdiff <- 0

  old_kind <- RNGkind()
  on.exit(RNGkind(old_kind[1], old_kind[2], old_kind[3]))
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  seed <- cell_stream(task$seed_base, d$cell)
  first_seed <- seed

  B_max <- max(1L, P$batch_rows %/% n)
  done <- 0L
  while (done < R) {
    B <- min(B_max, R - done)
    idx <- done + seq_len(B)
    Y <- S <- MU <- YE <- SE <- matrix(0, n, B)
    tick("generate", for (b in seq_len(B)) {
      assign(".Random.seed", seed, envir = globalenv())
      x <- gen_new_samples(J, K, tau)
      Y[, b] <- x$y; S[, b] <- x$s; MU[, b] <- x$mu; YE[, b] <- x$ye; SE[, b] <- x$se
      seed <- parallel::nextRNGSubStream(seed)
    })
    y <- as.vector(Y); s <- as.vector(S); mu <- as.vector(MU)
    pred <- mu + ba; rev <- mu + bb
    grp <- rep(seq_len(B * J), each = K)             # relation within replication
    tau_est <- tick("tau", {
      per_group <- function(yy, ss, g) unname(ns$qtp_tau(yy, ss, g)[as.character(g)])
      list(dl = per_group(y, s, grp),                                    # as studies/sim2-validation/R/metrics.R:313
           dle = per_group(as.vector(YE), as.vector(SE), grp),           # from the earlier samples
           dlp = if (J > 1L) per_group(y, s, rep(seq_len(B), each = n))) # all scored rows of the replication
    })
    cmp <- tick("score", {
      one_call <- function(...) ns$qtp_compare(y, s, pred, rev, predecessor_se = ua, revised_se = ub, ...)
      v <- list(tau0 = one_call(),                                       # the default: tau is not passed
                dl = one_call(tau = tau_est$dl),
                true = one_call(tau = tau),
                dle = one_call(tau = tau_est$dle))
      if (J > 1L) v$dlp <- one_call(tau = tau_est$dlp)
      v
    })
    tick("stats", {
      for (p in scored) for (m in SCORES) {
        G <- matrix(cmp[[p]][[GAIN_COL[[m]]]], nrow = n)
        mean_g <- colMeans(G)
        D <- G - rep(mean_g, each = n)
        k <- paste(m, p, sep = "_")
        M[idx, k] <- mean_g
        TS[idx, k] <- mean_g / (sqrt(n / (n - 1) * colSums(D^2)) / n)
        if (J > 1L) {
          RS <- colSums(array(D, c(K, J, B)), dims = 1L)         # J x B sums of deviations within relation
          TR[idx, k] <- mean_g / (sqrt(J / (J - 1) * colSums(RS^2)) / n)
        }
      }
      if (J == 1L) for (m in SCORES) {                           # one relation: dlp is dl
        M[idx, paste0(m, "_dlp")] <- M[idx, paste0(m, "_dl")]
        TS[idx, paste0(m, "_dlp")] <- TS[idx, paste0(m, "_dl")]
      }
      first_rows <- seq(1L, n, by = K)                           # one row per relation
      for (e in c("dl", "dle")) {
        tm <- matrix(tau_est[[e]], nrow = n)[first_rows, , drop = FALSE]   # J x B relation estimates
        T_mean[idx, e] <- colMeans(tm); T_zero[idx, e] <- colMeans(tm == 0)
      }
      if (J > 1L) { tp <- matrix(tau_est$dlp, nrow = n)[1L, ]; T_mean[idx, "dlp"] <- tp; T_zero[idx, "dlp"] <- as.numeric(tp == 0) }
      else { T_mean[idx, "dlp"] <- T_mean[idx, "dl"]; T_zero[idx, "dlp"] <- T_zero[idx, "dl"] }
    })
    # package path on the first pkg_reps replications of the cell: every procedure as a user
    # would call it, dlp through qtp_tau() without a group (also at J = 1)
    for (b in which(idx <= task$pkg_reps)) tick("package", {
      r <- idx[b]
      yb <- Y[, b]; sb <- S[, b]; pb <- MU[, b] + ba; rb <- MU[, b] + bb
      user_call <- function(...) ns$qtp_compare(yb, sb, pb, rb, predecessor_se = ua, revised_se = ub, ...)
      one <- list(tau0 = user_call(),
                  dl = user_call(tau = unname(ns$qtp_tau(yb, sb, rel_id)[rel_id])),
                  true = user_call(tau = tau),
                  dle = user_call(tau = unname(ns$qtp_tau(YE[, b], SE[, b], rel_id)[rel_id])),
                  dlp = user_call(tau = unname(ns$qtp_tau(yb, sb))))
      for (p in PROCS) {
        s1 <- summary(one[[p]])                                   # default clusters: one per sample
        if (!all(s1$clusters == n)) stop("unexpected cluster count")
        if (J > 1L) { one[[p]]$cluster <- rel_id; s2 <- summary(one[[p]])
          if (!all(s2$clusters == J)) stop("unexpected cluster count") }
        for (m in SCORES) {
          k <- paste(m, p, sep = "_")
          a <- s1[s1$measure == GAIN_COL[[m]], ]
          dif <- c(a$mean - M[r, k], a$mean / a$se - TS[r, k])
          if (J > 1L) { a2 <- s2[s2$measure == GAIN_COL[[m]], ]; dif <- c(dif, a2$mean / a2$se - TR[r, k]) }
          pkg_maxdiff <- max(pkg_maxdiff, abs(dif) / pmax(1, abs(c(M[r, k], TS[r, k], if (J > 1L) TR[r, k]))))
        }
      }
    })
    done <- done + B
  }
  if (!is.finite(pkg_maxdiff) || pkg_maxdiff > P$pkg_tol)
    stop("fast path and package path differ: ", pkg_maxdiff)

  ## metrics of the cell
  rate <- function(x) { p <- mean(x); c(p, sqrt(p * (1 - p) / length(x))) }
  avg <- function(x) c(mean(x), stats::sd(x) / sqrt(length(x)))
  out <- list()
  put <- function(name, v) { out[[name]] <<- v[1]; out[[paste0(name, "_mcse")]] <<- v[2] }
  na2 <- c(NA_real_, NA_real_)
  bad <- sum(!is.finite(TS)) + if (J > 1L) sum(!is.finite(TR)) else 0L
  ind <- list()                                  # per-replication indicators, for the paired differences
  for (m in SCORES) for (p in PROCS) {
    k <- paste(m, p, sep = "_")
    put(paste0("mean_", k), avg(M[, k]))
    ok <- if (is_null[[m]]) rep(NA, R) else sign(M[, k]) == sign(truth[[m]])
    ind[[paste0("sa_", k)]] <- ok
    put(paste0("sa_", k), if (is_null[[m]]) na2 else rate(ok))
    for (cl in c("smp", "rel")) {
      tt <- if (cl == "smp") TS[, k] else TR[, k]
      name <- paste(m, cl, p, sep = "_")
      if (cl == "rel" && J == 1L) {
        for (q in c("rej_", "pow_", "wrong_")) put(paste0(q, name), na2)
        next
      }
      rej <- is.finite(tt) & abs(tt) > crit[[cl]]    # a t that is not finite is counted in n_bad_t (gate 1: none allowed)
      ind[[paste0("rej_", name)]] <- rej
      put(paste0("rej_", name), rate(rej))
      put(paste0("pow_", name), if (is_null[[m]]) na2 else rate(rej & ok))
      put(paste0("wrong_", name), if (is_null[[m]]) na2 else rate(rej & !ok))
    }
  }
  for (m in SCORES) for (pr in names(PAIRS)) {
    a <- PAIRS[[pr]][1]; b <- PAIRS[[pr]][2]
    put(paste0("dsa_", m, "_", pr),
        if (is_null[[m]]) na2 else avg(ind[[paste0("sa_", m, "_", a)]] - ind[[paste0("sa_", m, "_", b)]]))
    for (cl in c("smp", "rel"))
      put(paste0("drej_", m, "_", cl, "_", pr),
          if (cl == "rel" && J == 1L) na2 else
            avg(ind[[paste("rej", m, cl, a, sep = "_")]] - ind[[paste("rej", m, cl, b, sep = "_")]]))
  }
  for (e in est_names) {
    put(paste0(e, "_tau_mean"), avg(T_mean[, e]))
    put(paste0(e, "_tau_zero"), avg(T_zero[, e]))
  }
  out$n_bad_t <- bad
  list(out = out, first_seed = first_seed, timing = timing, pkg_maxdiff = pkg_maxdiff,
       seconds = proc.time()[[3]] - t_start,
       replications = if (isTRUE(task$keep)) list(mean = M, t_sample = TS, t_relation = TR, tau_mean = T_mean))
}

# Runs one cell, counts every warning raised inside it, and writes the cell file.
run_cell <- function(task) {
  n_warn <- 0L; first_warn <- ""
  m <- withCallingHandlers(cell_metrics(task), warning = function(w) {
    n_warn <<- n_warn + 1L
    if (n_warn == 1L) first_warn <<- conditionMessage(w)
    invokeRestart("muffleWarning")
  })
  d <- task$cell; R <- task$reps
  row <- cbind(data.frame(mode = task$mode, stringsAsFactors = FALSE), as.data.frame(d, stringsAsFactors = FALSE),
               data.frame(reps = R, pkg_reps = min(task$pkg_reps, R), pkg_maxdiff = m$pkg_maxdiff, stringsAsFactors = FALSE),
               as.data.frame(m$out),
               data.frame(n_warnings = n_warn, seed_base = task$seed_base, design_md5 = task$design_md5,
                          run_hash = task$run_hash, pkg_hash = task$pkg_hash, stringsAsFactors = FALSE))
  res <- list(mode = task$mode, id = P$id, cell = d$cell, design_md5 = task$design_md5, seed_base = task$seed_base,
              run_hash = task$run_hash, pkg_hash = task$pkg_hash, commit = task$commit,
              first_seed = m$first_seed, reps = R, row = row, n_warnings = n_warn, first_warning = first_warn,
              timing = m$timing, seconds = m$seconds, finished = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"))
  if (isTRUE(task$keep)) res$replications <- m$replications
  save_atomic(res, task$file)
  res[c("cell", "seconds", "timing", "n_warnings")]
}

# Write to a temporary name, then rename (as save_atomic() in studies/sim2-validation/R/cell.R).
save_atomic <- function(obj, file) {
  tmp <- paste0(file, ".tmp", Sys.getpid())
  saveRDS(obj, tmp)
  for (i in 1:5) {
    if (file.exists(file)) unlink(file)
    if (isTRUE(file.rename(tmp, file)) && file.exists(file)) return(invisible(TRUE))
    Sys.sleep(i / 2)
  }
  stop("could not write ", file)
}

run_cell_safe <- function(task) {
  r <- tryCatch(run_cell(task), error = function(e) e)
  ok <- !inherits(r, "error")
  line <- sprintf("%s mode=%s cell %d %s\n", format(Sys.time(), "%H:%M:%S"), task$mode, task$cell$cell,
                  if (ok) sprintf("ok %.1fs%s", r$seconds, if (r$n_warnings) sprintf(" WARNINGS: %d", r$n_warnings) else "")
                  else paste("ERROR:", conditionMessage(r)))
  try(cat(line, file = file.path(task$log_dir, sprintf("worker-%d.log", Sys.getpid())), append = TRUE), silent = TRUE)
  list(cell = task$cell$cell, ok = ok, error = if (ok) "" else conditionMessage(r),
       seconds = if (ok) r$seconds else NA_real_, timing = if (ok) r$timing else NULL)
}

# helpers = FALSE, attach_testthat = FALSE: only the package itself is loaded, not
# tests/testthat/helper.R.
load_package <- function(repo) {
  suppressMessages(pkgload::load_all(repo, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
  TRUE
}

## ------------------------------------------------------------------------------------
## 7. Provenance: which code produced a cell
## ------------------------------------------------------------------------------------
# Checksum of a character string: sha256 where R has it (R >= 4.5), md5 otherwise. The
# algorithm is part of the value.
hash_string <- function(x, tmpdir = tempdir()) {
  raw <- charToRaw(enc2utf8(x))
  f <- get0("sha256sum", envir = asNamespace("tools"), inherits = FALSE)
  if (is.function(f) && "bytes" %in% names(formals(f))) return(paste0("sha256:", unname(f(bytes = raw))))
  tmp <- tempfile("tmp-rev056-", tmpdir = tmpdir); on.exit(unlink(tmp))
  writeBin(raw, tmp)
  paste0("md5:", unname(tools::md5sum(tmp)))
}
# Checksum of a text file with its line endings normalised to LF. For a file that has LF
# line endings and ends with a newline it equals the checksum of the file itself.
hash_text_file <- function(file, tmpdir = tempdir())
  hash_string(paste0(paste(readLines(file, warn = FALSE, encoding = "UTF-8"), collapse = "\n"), "\n"), tmpdir)
# Checksum of the package source that pkgload::load_all() reads: DESCRIPTION, NAMESPACE and
# every file under R/ (and src/, if present), by relative path.
pkg_fingerprint <- function(repo, tmpdir = tempdir()) {
  rel <- c("DESCRIPTION", "NAMESPACE",
           unlist(lapply(c("R", "src"), function(d) {
             f <- list.files(file.path(repo, d), recursive = TRUE)
             if (length(f)) file.path(d, sort(f), fsep = "/") else character()
           })))
  rel <- rel[file.exists(file.path(repo, rel))]
  is_text <- grepl("\\.(R|r|c|h|cpp)$", rel) | rel %in% c("DESCRIPTION", "NAMESPACE")
  h <- vapply(seq_along(rel), function(i) if (is_text[i]) hash_text_file(file.path(repo, rel[i]), tmpdir)
              else paste0("md5:", unname(tools::md5sum(file.path(repo, rel[i])))), "")
  hash_string(paste(rel, h, collapse = "\n"), tmpdir)
}
git_state <- function(repo) {
  git <- function(...) tryCatch(suppressWarnings(system2("git", c("--no-optional-locks", "-C", shQuote(repo), ...),
                                                         stdout = TRUE, stderr = FALSE)), error = function(e) character())
  commit <- git("rev-parse", "HEAD")
  if (!length(commit) || !is.null(attr(commit, "status"))) return(list(commit = "not available", dirty = NA))
  list(commit = commit[1], dirty = length(git("status", "--porcelain")) > 0L)
}
git_label <- function(g) paste0(g$commit, if (is.na(g$dirty)) "" else if (g$dirty) " (working tree has uncommitted changes)" else " (working tree clean)")
script_path <- function() {
  a <- commandArgs(FALSE)
  f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (!length(f)) return(NA_character_)
  normalizePath(gsub("~+~", " ", f[1], fixed = TRUE), winslash = "/", mustWork = TRUE)
}

## ------------------------------------------------------------------------------------
## 8. Driver
## ------------------------------------------------------------------------------------
parse_cells <- function(x) {
  if (is.null(x) || !nzchar(x)) return(NULL)
  sort(unique(unlist(lapply(strsplit(x, ",", fixed = TRUE)[[1]], function(p) {
    r <- as.integer(strsplit(trimws(p), ":", fixed = TRUE)[[1]])
    if (anyNA(r) || !length(r) %in% 1:2) stop("cannot read --cells: ", p)
    if (length(r) == 2L) seq(r[1], r[2]) else r
  }))))
}

main <- function() {
  args <- commandArgs(trailingOnly = TRUE)
  arg <- function(name, default = NULL) {
    hit <- grep(paste0("^--", name, "="), args, value = TRUE)
    if (!length(hit)) return(default)
    sub(paste0("^--", name, "="), "", hit[length(hit)])
  }
  repo <- arg("repo"); out <- arg("out"); mode <- arg("mode")
  if (is.null(repo) || is.null(out) || is.null(mode))
    stop("usage: Rscript run.R --repo=<package source> --out=<folder> --mode=pilot|full [--cores=N]", call. = FALSE)
  if (!mode %in% c("pilot", "full", "followup")) stop("--mode must be pilot or full (or followup)", call. = FALSE)
  script <- script_path()
  if (is.na(script)) stop("run.R must be started with Rscript: its own path is needed for the checksum", call. = FALSE)
  repo <- normalizePath(repo, winslash = "/", mustWork = TRUE)
  dir.create(out, showWarnings = FALSE, recursive = TRUE)
  out <- normalizePath(out, winslash = "/", mustWork = TRUE)
  if (startsWith(tolower(paste0(out, "/")), tolower(paste0(repo, "/")))) stop("--out must not lie inside --repo", call. = FALSE)
  cores <- as.integer(arg("cores", if (mode == "pilot") "2" else "10"))
  if (is.na(cores) || cores < 1L) stop("--cores must be a positive integer", call. = FALSE)
  if (mode == "pilot" && cores > 2L) { message("pilot: capped at 2 cores"); cores <- 2L }
  keep <- "--keep-reps" %in% args
  started <- Sys.time()
  stamp <- function(t) format(t, "%Y-%m-%d %H:%M:%S %Z")

  ## leftovers of an interrupted invocation (temporary files only)
  cell_dir <- file.path(out, "cells"); log_dir <- file.path(out, "logs")
  dir.create(cell_dir, showWarnings = FALSE); dir.create(log_dir, showWarnings = FALSE)
  unlink(c(list.files(cell_dir, pattern = "\\.tmp[0-9]+$", full.names = TRUE),
           list.files(out, pattern = "(^tmp-rev056-)|(\\.tmp[0-9]+$)", full.names = TRUE)))

  ## which code this invocation runs: read before the package is loaded
  run_hash <- hash_text_file(script, out)
  pkg_hash <- pkg_fingerprint(repo, out)
  git0 <- git_state(repo)

  load_package(repo)
  design <- build_design()
  null_max <- check_design(design)

  ## which cells this mode runs
  cells_arg <- parse_cells(arg("cells"))
  if (!is.null(cells_arg) && !all(cells_arg %in% design$cell)) stop("--cells: unknown cell numbers", call. = FALSE)
  followup_file <- file.path(out, "followup-cells.txt")
  target <- switch(mode,
    full = design$cell,
    pilot = design$cell[(design$cell - 1L) %% P$pilot_step == 0L],
    followup = {
      if (file.exists(followup_file)) as.integer(readLines(followup_file)) else {
        if (is.null(cells_arg)) stop("--mode=followup needs --cells=<the unresolved cells> on its first call", call. = FALSE)
        writeLines(as.character(cells_arg), followup_file); cells_arg      # validated above, before it is written
      }
    })
  if (anyNA(target) || !all(target %in% design$cell))
    stop("followup-cells.txt in --out names unknown cells; delete it and repeat the call", call. = FALSE)
  todo <- if (is.null(cells_arg)) target else {
    if (!all(cells_arg %in% target)) stop("--cells names cells that this mode does not run", call. = FALSE)
    cells_arg
  }
  reps <- P$reps[[mode]]
  seed_base <- P$seed[[mode]]

  ## the output folder holds one mode, one design, one run.R and one package source
  dmode <- cbind(mode = mode, design[design$cell %in% target, ], stringsAsFactors = FALSE)
  design_file <- file.path(out, "design.csv")
  tmp <- tempfile("tmp-rev056-", tmpdir = out, fileext = ".csv")
  utils::write.csv(dmode, tmp, row.names = FALSE)
  design_md5 <- unname(tools::md5sum(tmp))
  if (file.exists(design_file) && !identical(unname(tools::md5sum(design_file)), design_md5)) {
    unlink(tmp)
    stop("--out already holds a different mode or design (design.csv differs); use another folder", call. = FALSE)
  }
  if (file.exists(design_file)) unlink(tmp) else file.rename(tmp, design_file)
  cell_file <- function(i) file.path(cell_dir, sprintf("cell_%05d.rds", i))
  read_cell <- function(i) {
    r <- tryCatch(readRDS(cell_file(i)), error = function(e) NULL)
    if (is.null(r)) return(NULL)
    same <- c(mode = identical(r$mode, mode), design = identical(r$design_md5, design_md5),
              replications = isTRUE(r$reps == reps), `base seed` = isTRUE(r$seed_base == seed_base),
              `run.R` = identical(r$run_hash, run_hash), `package source` = identical(r$pkg_hash, pkg_hash))
    if (!all(same))
      stop("cell file ", basename(cell_file(i)), " was produced by a different run (", paste(names(same)[!same], collapse = ", "),
           " differ). Results of different code are never mixed: use a new output folder.", call. = FALSE)
    r
  }
  finished <- function(i) file.exists(cell_file(i)) && !is.null(read_cell(i))

  state_file <- file.path(out, "run-state.rds")
  state <- if (file.exists(state_file)) tryCatch(readRDS(state_file), error = function(e) NULL) else NULL
  if (is.null(state)) state <- list(mode = mode, first_start = started, invocations = list(), truth = NULL,
                                    note = if (file.exists(state_file)) "run-state.rds could not be read; the list of earlier invocations was lost" else "")
  if (!identical(state$mode, mode)) stop("--out already holds a run of mode ", state$mode, "; use another folder", call. = FALSE)
  if (!is.list(state$invocations)) state$invocations <- list()
  if (!is.character(state$note) || length(state$note) != 1L) state$note <- ""

  pending <- todo[!vapply(todo, finished, NA)]
  inv <- list(number = length(state$invocations) + 1L, start = stamp(started), end = "not finished (interrupted, or still running)",
              seconds = NA_real_, cores = cores, args = paste(args, collapse = " "), requested = length(todo),
              already = length(todo) - length(pending), ran = NA_integer_, failed = NA_integer_,
              run_hash = run_hash, pkg_hash = pkg_hash, git_start = git_label(git0), git_end = "")
  state$invocations[[inv$number]] <- inv
  save_atomic(state, state_file)

  cat(sprintf("%s mode=%s: %d cells in this mode, %d requested, %d already finished, %d to run; %d replications per cell; %d cores\n",
              P$id, mode, length(target), length(todo), length(todo) - length(pending), length(pending), reps, cores))
  tasks <- lapply(pending, function(i) list(cell = as.list(design[design$cell == i, ]), reps = reps, pkg_reps = P$pkg_reps,
                                            seed_base = seed_base, mode = mode, file = cell_file(i), keep = keep,
                                            design_md5 = design_md5, run_hash = run_hash, pkg_hash = pkg_hash,
                                            commit = git_label(git0), log_dir = log_dir))
  # largest cells first, so that the load-balanced queue ends with the cheap ones
  if (length(tasks)) tasks <- tasks[order(-vapply(tasks, function(t) t$cell$n_rel * t$cell$k_new, 1))]
  status <- list()
  check_cells <- design[design$cell %in% todo, ]
  truth_check <- NULL
  if (!length(tasks)) {
    # nothing to run: no workers are started, and the check of the truth made when the cells ran stands
  } else if (cores == 1L) {
    truth_check <- check_truth(check_cells)
    status <- lapply(tasks, run_cell_safe)
  } else {
    cl <- parallel::makeCluster(cores)
    on.exit(try(suppressWarnings(parallel::stopCluster(cl)), silent = TRUE), add = TRUE)
    parallel::clusterExport(cl, c("P", "PROCS", "SCORES", "GAIN_COL", "PAIRS", "S2", "cell_stream", "gen_new_samples",
                                  "cell_metrics", "run_cell", "run_cell_safe", "save_atomic", "load_package",
                                  "quadrature_gain", "truth_diff"), envir = globalenv())
    invisible(parallel::clusterCall(cl, load_package, repo))
    if (!identical(pkg_fingerprint(repo, out), pkg_hash))
      stop("the package source changed while it was being loaded; nothing was run", call. = FALSE)
    truth_check <- check_truth(check_cells, function(x, f) parallel::clusterApplyLB(cl, x, f))
    status <- parallel::clusterApplyLB(cl, tasks, run_cell_safe)
    try(parallel::stopCluster(cl), silent = TRUE)
  }
  if (!is.null(truth_check))
    state$truth <- list(combinations = max(truth_check[["combinations"]], state$truth$combinations),
                        max_abs_diff = max(truth_check[["max_abs_diff"]], state$truth$max_abs_diff))
  failed <- Filter(function(s) !s$ok, status)
  ended <- Sys.time()

  ## cells.csv and timing.csv: only when every cell of the mode is finished
  is_done <- vapply(target, finished, NA)
  all_done <- all(is_done)
  done_cells <- lapply(target[is_done], read_cell)
  cells_md5 <- NA_character_
  if (all_done) {
    rows <- do.call(rbind, lapply(done_cells, function(r) r$row))
    rows <- rows[order(rows$cell), ]
    tmp <- tempfile("tmp-rev056-", tmpdir = out, fileext = ".csv")
    utils::write.csv(rows, tmp, row.names = FALSE)
    if (file.exists(file.path(out, "cells.csv"))) unlink(file.path(out, "cells.csv"))
    file.rename(tmp, file.path(out, "cells.csv"))
    cells_md5 <- unname(tools::md5sum(file.path(out, "cells.csv")))
    tm <- do.call(rbind, lapply(done_cells, function(r)
      data.frame(mode = mode, cell = r$cell, n_rel = r$row$n_rel, k_new = r$row$k_new, reps = r$reps, seconds = r$seconds,
                 t(r$timing), finished = r$finished, stringsAsFactors = FALSE)))
    utils::write.csv(tm[order(tm$cell), ], file.path(out, "timing.csv"), row.names = FALSE)
  }
  cell_seconds <- sum(vapply(done_cells, function(r) r$seconds, 1))
  timing <- if (length(done_cells)) Reduce(`+`, lapply(done_cells, function(r) r$timing)) else NULL
  n_bad <- sum(vapply(done_cells, function(r) as.numeric(r$row$n_bad_t), 1))
  warned <- Filter(function(r) r$n_warnings > 0L, done_cells)

  git1 <- git_state(repo)
  source_now <- pkg_fingerprint(repo, out)
  inv$end <- stamp(ended); inv$seconds <- as.numeric(difftime(ended, started, units = "secs"))
  inv$ran <- length(tasks) - length(failed); inv$failed <- length(failed); inv$git_end <- git_label(git1)
  state$invocations[[inv$number]] <- inv
  save_atomic(state, state_file)

  manifest <- c(
    sprintf("test: %s (qtp_compare() scores with tau = 0 by default)", P$id),
    sprintf("mode = %s", mode),
    sprintf("first start: %s", stamp(state$first_start)),
    sprintf("last end: %s", stamp(ended)),
    sprintf("invocations: %d (listed at the end of this file)", length(state$invocations)),
    if (nzchar(state$note)) paste("note:", state$note),
    sprintf("cores of this invocation: %d", cores),
    sprintf("cells of this mode: %d; finished: %d; failed in this invocation: %d", length(target), length(done_cells), length(failed)),
    sprintf("replications per cell: %d; of which also through qtp_tau(), qtp_compare() and summary() one at a time: %d", reps, min(P$pkg_reps, reps)),
    sprintf("complete (cells.csv and timing.csv written): %s", all_done),
    if (all_done) sprintf("cells.csv md5: %s", cells_md5),
    sprintf("seed scheme: RNGkind L'Ecuyer-CMRG, Inversion, Rejection; base seed %d for mode %s (pilot %d, full %d, followup %d);",
            seed_base, mode, P$seed[["pilot"]], P$seed[["full"]], P$seed[["followup"]]),
    "  stream of cell c = set.seed(base), then parallel::nextRNGStream() applied c times (c = cell number in the full design);",
    "  replication r of the cell starts at parallel::nextRNGSubStream() applied r - 1 times to that stream.",
    sprintf("design: %d cells in the full design; design.csv md5 %s", nrow(design), design_md5),
    sprintf("checks: max |expected gain| over constructed null cells %.3g (tolerance %.0e);", null_max, P$null_tol),
    if (is.null(state$truth)) "  analytic expected gains against quadrature of qtp_compare(): not made yet"
    else sprintf("  analytic expected gains against quadrature of qtp_compare(): %d combinations, max difference %.3g (tolerance %.0e)%s;",
                 state$truth$combinations, state$truth$max_abs_diff, P$truth_tol,
                 if (is.null(truth_check)) " (made when the cells ran; this invocation ran none)" else ""),
    sprintf("  fast path against qtp_compare() + summary(): max relative difference %.3g over finished cells (tolerance %.0e);",
            if (length(done_cells)) max(vapply(done_cells, function(r) r$row$pkg_maxdiff, 1)) else NA_real_, P$pkg_tol),
    sprintf("  t statistics that are not finite, over finished cells: %.0f; warnings raised inside cells: %d in %d cell(s)",
            n_bad, sum(vapply(warned, function(r) r$n_warnings, 1L)), length(warned)),
    if (length(warned)) sprintf("    cell %d: %d warning(s), the first: %s", vapply(utils::head(warned, 10), function(r) r$cell, 1L),
                                vapply(utils::head(warned, 10), function(r) r$n_warnings, 1L),
                                vapply(utils::head(warned, 10), function(r) r$first_warning, "")),
    sprintf("cell seconds (sum over finished cells): %.1f", cell_seconds),
    if (!is.null(timing)) sprintf("  of which %s", paste(sprintf("%s %.1f", names(timing), timing), collapse = ", ")),
    sprintf("R: %s; platform %s", R.version.string, R.version$platform),
    sprintf("qtpR version (DESCRIPTION, as loaded): %s", as.character(utils::packageVersion("qtpR"))),
    sprintf("repo: %s", repo),
    sprintf("git commit of --repo: %s at the start of this invocation; %s at its end", git_label(git0), git_label(git1)),
    sprintf("package source (DESCRIPTION, NAMESPACE, R/; line endings normalised): %s", pkg_hash),
    if (!identical(source_now, pkg_hash)) "  WARNING: the package source changed after it was loaded. The cells were computed from the source named above. This folder accepts no further invocation.",
    sprintf("run.R (%s; line endings normalised): %s", script, run_hash),
    "every finished cell in this folder was produced by this run.R and this package source (other cell files are refused).",
    "invocations:",
    unlist(lapply(state$invocations, function(v) c(
      sprintf("  %d: start %s; end %s%s; cores %d", v$number, v$start, v$end,
              if (is.na(v$seconds)) "" else sprintf(" (%.1f s)", v$seconds), v$cores),
      sprintf("     arguments: %s", v$args),
      sprintf("     cells requested %d, already finished %d, run %s, failed %s", v$requested, v$already,
              if (is.na(v$ran)) "?" else as.character(v$ran), if (is.na(v$failed)) "?" else as.character(v$failed)),
      sprintf("     git commit at start %s%s", v$git_start, if (nzchar(v$git_end)) paste0("; at end ", v$git_end) else "")))))
  writeLines(manifest, file.path(out, "manifest.txt"))
  writeLines(c(sprintf("mode = %s", mode), utils::capture.output(utils::sessionInfo())), file.path(out, "sessionInfo.txt"))
  cat(manifest, sep = "\n")
  if (length(failed)) {
    cat("\nFAILED cells:\n")
    for (f in failed) cat(sprintf("  cell %d: %s\n", f$cell, f$error))
    quit(status = 1L)
  }
  if (!all_done) cat("\nNot all cells of this mode are finished; cells.csv is written when they are.\n")
}

if (!isTRUE(getOption("rev056.source_only"))) main()
