# Data-generating mechanisms of the validation simulation (PROTOCOL-AMENDMENT.md, section 3).
# One research program: primary samples -> meta-analytic checkpoints -> dated commitments.
# The truth (class and systematic bias paths) is fixed here, before any scoring. Nothing in
# this file calls qtpR.

EXT <- list(
  T = 6L, Y0 = 1990L, plen = 5L, J0 = 6L, Jnew = 6L, k = 10L,
  kf = c(precise = 10L, imprecise = 3L, inflated = 10L), inflate_2a = .10,
  stagnant_bias = .15, theory_se = .05, jitter = .02, drift = .30,
  p1_path = c(.15, .15, .08, .08, .02, .02),        # P1: |b| by period (revisions after 2 and 4)
  d3_bias = .20,
  p4_path = c(.20, .16, .12, .08, .04, .00),        # held-out P4: revised after every period
  d4_path = c(.05, .05, .12, .12, .20, .20),        # held-out D4: revisions move away from mu
  m2_entry = c(1L, 1L, 2L, 2L, 3L, 3L),             # held-out M2: staggered founding of core
  d2_first = 3L,                                    # D2: first accommodation at the end of period 3
  # Study 2a, declining precision: later checkpoints pool fewer and smaller samples
  # (k_t samples, n range shrinking by the factor r per period, floors 10 and 20).
  k2a_declining = c(10L, 6L, 4L, 3L, 2L, 2L), n2a_ratio = .60,
  # class constants (fixed in the amendment)
  eps = .03, kappa = .10, floor = .05, naive_gap = .15, zf_max = 2)

scenario_class <- c(M = "maturing", M_scope = "maturing", M2 = "maturing",
                    P1 = "progressive", P2 = "progressive", P3 = "progressive", P4 = "progressive",
                    S1 = "stagnant", S2 = "stagnant", S3 = "stagnant",
                    D1 = "degenerative", D2 = "degenerative", D3 = "degenerative", D4 = "degenerative",
                    constant = "constant", toward = "toward", away = "away")

# DerSimonian-Laird random-effects pool (the estimator of qtp_tau()).
dl_pool <- function(y, s) {
  k <- length(y)
  w <- 1 / s^2
  sw <- sum(w)
  m <- sum(w * y) / sw
  t2 <- if (k > 1L) max(0, (sum(w * (y - m)^2) - (k - 1)) / (sw - sum(w^2) / sw)) else 0
  w2 <- 1 / (s^2 + t2)
  c(est = sum(w2 * y) / sum(w2), se = sqrt(1 / sum(w2)), tau = sqrt(t2))
}

# Range of primary-sample sizes n in period t.
n_range <- function(cell, t) {
  if (cell$study == "2a") {
    if (cell$precision == "declining") {
      f <- EXT$n2a_ratio^(t - 1L)
      return(c(max(10, round(60 * f)), max(20, round(400 * f))))
    }
    return(c(60, 400))
  }
  if (cell$precision == "high") c(80, 600) else c(20, 120)
}

# Samples pooled by each non-founding checkpoint in period t.
k_at <- function(cell, t) {
  if (cell$study == "2a" && cell$precision == "declining") EXT$k2a_declining[t] else EXT$k
}

ma_offsets <- function(cell, t) if (t >= 4L && cell$late_freq == 3L) 2:4 else 4L

# cell: list(study, scenario, founder, magnitude, precision, tau, late_freq, overlap, scope)
generate_program <- function(cell) {
  P <- EXT
  sc <- cell$scenario
  scope <- if (sc %in% c("P2", "D3", "M_scope")) "expand" else cell$scope
  J0 <- P$J0
  Jn <- if (identical(scope, "expand")) P$Jnew else 0L
  J <- J0 + Jn
  core_rng <- if (cell$study == "2a" || cell$magnitude == "large") c(.30, .55) else c(.10, .25)
  new_rng <- if (cell$study == "2a") c(.05, .25) else if (cell$magnitude == "large") c(.05, .20) else c(.35, .50)
  mu0 <- c(stats::runif(J0, core_rng[1], core_rng[2]), if (Jn) stats::runif(Jn, new_rng[1], new_rng[2]))
  is_new <- c(rep(FALSE, J0), rep(TRUE, Jn))            # scope-expansion relations
  entry <- c(if (sc == "M2") P$m2_entry else rep(1L, J0), if (Jn) sample(3:5, Jn, TRUE))
  rel <- sprintf("R%02d", seq_len(J))
  drifting <- sc %in% c("D1", "D2", "P3", "toward", "away")
  dir <- if (sc == "toward") -sign(mu0) else if (sc == "away") sign(mu0) else sample(c(-1, 1), J, TRUE)
  if (!drifting) dir[] <- 0
  # "toward" (Study 2a) declines to the null and stops there; in 2b, drift may cross zero
  # (documented in the amendment, section 3.6).
  mu_at <- function(j, t) {
    m <- mu0[j] + dir[j] * P$drift * max(0, t - entry[j]) / 5
    if (sc == "toward") m <- sign(mu0[j]) * max(0, sign(mu0[j]) * m)
    m
  }
  tau <- if (cell$study == "2a") .10 else cell$tau
  kf <- P$kf[[cell$founder]]
  infl <- if (cell$study == "2a" && cell$founder == "inflated") P$inflate_2a else
    if (sc == "S1") P$stagnant_bias else 0
  kind <- rep("benchmark", J)
  if (sc %in% c("P1", "S2", "P4", "S3", "D4")) kind[!is_new] <- "theory"
  if (sc %in% c("P2", "D3")) kind[is_new] <- "theory"
  sgn <- sample(c(-1, 1), J, TRUE)
  core_mean <- mean(mu0[!is_new])
  V <- list()  # commitment versions, one list element per version
  nver <- integer(J)
  add_version <- function(j, delta, se, year, type, id, prospective) {
    nver[j] <<- nver[j] + 1L
    V[[length(V) + 1L]] <<- list(relation = rel[j], version = nver[j], delta = delta, delta_se = se,
                                 anchor_year = as.integer(year), anchor_type = type, anchor_id = id,
                                 prospective = prospective)
  }
  for (j in which(kind == "theory")) {
    b <- switch(sc, P1 = sgn[j] * P$p1_path[1], S2 = sgn[j] * P$stagnant_bias, P2 = 0,
                D3 = sign(core_mean - mu0[j]) * P$d3_bias, P4 = sgn[j] * P$p4_path[1],
                S3 = -mu0[j], D4 = sgn[j] * P$d4_path[1])
    add_version(j, mu0[j] + b + stats::rnorm(1, 0, P$jitter), P$theory_se,
                P$Y0 + P$plen * (entry[j] - 1L) - 1L, "theory_derived", NA_character_, TRUE)
  }
  # sample store (vectors) and per-relation index of its samples
  S <- list(id = character(), rel = character(), year = integer(), est = numeric(), se = numeric(),
            period = integer(), ma = character(), founding = logical(), mu = numeric())
  pool <- vector("list", J)
  M <- list(); mem <- list(); ma_ids <- vector("list", J)
  nid <- 0L
  for (t in seq_len(P$T)) {
    start <- P$Y0 + P$plen * (t - 1L)
    offs <- ma_offsets(cell, t)
    nr <- n_range(cell, t)
    kt <- k_at(cell, t)
    for (m in seq_along(offs)) {
      yr <- start + offs[m]
      src <- sprintf("MA%d_%d", t, m)
      for (j in which(entry <= t)) {
        have <- pool[[j]]
        founding <- !length(have)
        avail <- have[S$year[have] <= yr - 1L]
        n_old <- if (founding) 0L else min(length(avail), round(cell$overlap * kt))
        n_new <- if (founding) kf else kt - n_old
        n <- sample(nr[1]:nr[2], n_new, TRUE)
        s <- 1 / sqrt(n - 3)
        mu <- mu_at(j, t)
        y <- mu + stats::rnorm(n_new, 0, tau) + (if (founding) infl else 0) + stats::rnorm(n_new, 0, s)
        idx <- nid + seq_len(n_new); nid <- nid + n_new
        S$id[idx] <- sprintf("s%04d", idx); S$rel[idx] <- rel[j]
        S$year[idx] <- start + sample.int(offs[m], n_new, TRUE) - 1L
        S$est[idx] <- y; S$se[idx] <- s; S$period[idx] <- t; S$ma[idx] <- src
        S$founding[idx] <- founding; S$mu[idx] <- mu
        old <- if (n_old) avail[sample.int(length(avail), n_old)] else integer()
        used <- c(old, idx)
        pool[[j]] <- c(have, idx)
        e <- dl_pool(S$est[used], S$se[used])
        f <- dl_pool(y, s)
        M[[length(M) + 1L]] <- c(year = yr, estimate = e[["est"]], se = e[["se"]], tau_hat = e[["tau"]],
                                 k = length(used), n_new = n_new, fresh_est = f[["est"]], fresh_se = f[["se"]],
                                 period = t, mu = mu, founding = founding, new_relation = is_new[j], j = j)
        mem[[length(mem) + 1L]] <- list(src = src, used = used)
        ma_ids[[j]] <- c(ma_ids[[j]], src)
        if (founding && kind[j] == "benchmark")
          add_version(j, e[["est"]], e[["se"]], yr, "historical", src, FALSE)
      }
    }
    ay <- start + max(offs)  # end-of-period revisions, dated at the period's last checkpoint
    for (j in which(entry <= t)) {
      if (sc %in% c("P1", "S2") && !is_new[j] && t %in% c(2L, 4L)) {
        b <- if (sc == "P1") sgn[j] * P$p1_path[t + 1L] else sgn[j] * P$stagnant_bias * (if (t == 2L) -1 else 1)
        add_version(j, mu0[j] + b + stats::rnorm(1, 0, P$jitter), P$theory_se, ay, "theory_derived", NA_character_, TRUE)
      }
      if (sc == "P4" && !is_new[j] && t < P$T)
        add_version(j, mu0[j] + sgn[j] * P$p4_path[t + 1L] + stats::rnorm(1, 0, P$jitter), P$theory_se, ay,
                    "theory_derived", NA_character_, TRUE)
      if (sc == "D4" && !is_new[j] && t %in% c(2L, 4L))
        add_version(j, mu0[j] + sgn[j] * P$d4_path[t + 1L] + stats::rnorm(1, 0, P$jitter), P$theory_se, ay,
                    "theory_derived", NA_character_, TRUE)
      if (sc == "P3" && t < P$T)
        add_version(j, mu_at(j, t + 1L) + stats::rnorm(1, 0, P$jitter), P$theory_se, ay, "theory_derived", NA_character_, TRUE)
      if (sc == "D2" && t >= P$d2_first && t < P$T) {
        # lagging accommodation: adopt the cumulative pool of the samples published up to the
        # end of the previous period (t - 1), anchored on those checkpoints. It starts at the
        # end of period 3; at the end of period 2 it would only re-pool the founding samples.
        use <- pool[[j]][S$period[pool[[j]]] <= t - 1L]
        e <- dl_pool(S$est[use], S$se[use])
        src_used <- ma_ids[[j]][as.integer(sub("^MA(\\d+)_.*$", "\\1", ma_ids[[j]])) <= t - 1L]
        add_version(j, e[["est"]], e[["se"]], ay, "historical", paste(src_used, collapse = ";"), FALSE)
      }
    }
  }
  M <- as.data.frame(do.call(rbind, M))
  meta <- data.frame(source_id = vapply(mem, `[[`, "", "src"), relation = rel[M$j], M[setdiff(names(M), "j")],
                     stringsAsFactors = FALSE)
  meta$founding <- meta$founding == 1; meta$new_relation <- meta$new_relation == 1
  meta$year <- as.integer(meta$year); meta$period <- as.integer(meta$period)
  meta$members <- vapply(mem, function(x) paste(S$id[x$used], collapse = ";"), "")
  samples <- data.frame(sample_id = S$id, relation = S$rel, year = S$year, estimate = S$est, se = S$se,
                        period = S$period, first_ma = S$ma, founding = S$founding, mu = S$mu,
                        stringsAsFactors = FALSE)
  # pooled_in: every checkpoint that pooled the sample (study-level membership)
  who <- unlist(lapply(mem, `[[`, "used"))
  src <- rep(vapply(mem, `[[`, "", "src"), lengths(lapply(mem, `[[`, "used")))
  samples$pooled_in <- vapply(split(src, factor(who, seq_len(nid))), paste, "", collapse = ";")
  versions <- data.frame(relation = vapply(V, `[[`, "", "relation"), version = vapply(V, `[[`, 1L, "version"),
                         delta = vapply(V, `[[`, 1, "delta"), delta_se = vapply(V, `[[`, 1, "delta_se"),
                         anchor_year = vapply(V, `[[`, 1L, "anchor_year"),
                         anchor_type = vapply(V, `[[`, "", "anchor_type"),
                         anchor_id = vapply(V, function(v) as.character(v$anchor_id), ""),
                         prospective = vapply(V, `[[`, TRUE, "prospective"), stringsAsFactors = FALSE)
  versions <- versions[order(versions$relation, versions$version), ]
  mu_end <- vapply(seq_len(J), function(j) mu_at(j, P$T), 1)
  list(cell = cell, meta = attach_commitments(meta, versions), samples = attach_commitments(samples, versions),
       versions = versions,
       relations = data.frame(relation = rel, mu0 = mu0, entry = entry, new = is_new, kind = kind, dir = dir,
                              crosses_zero = sign(mu_end) != 0 & sign(mu_end) != sign(mu0),
                              stringsAsFactors = FALSE),
       truth = scenario_class[[sc]])
}

# Commitment in force for a row: the latest version fixed strictly before the row's year;
# rows dated at or before the first version keep version 1 (qtp() then flags them).
attach_commitments <- function(d, versions) {
  vi <- split(seq_len(nrow(versions)), versions$relation)
  pick <- integer(nrow(d))
  for (r in names(vi)) {
    i <- which(d$relation == r)
    v <- vi[[r]]
    ay <- versions$anchor_year[v]
    pick[i] <- v[pmax(1L, findInterval(d$year[i] - 1L, ay))]
  }
  out <- cbind(d, versions[pick, c("version", "delta", "delta_se", "anchor_year", "anchor_type",
                                   "anchor_id", "prospective")])
  rownames(out) <- NULL
  out$bias <- out$delta - out$mu
  out[order(out$year, out$relation), ]
}

# Study 2c: one replicate of a revision comparison. Both commitments (old = mu + .10; new =
# mu - .10 for a lateral revision, the null of equal expected loss, or mu + .06 for an
# improving one) are fixed before all checkpoints. cell: list(revision, overlap, relations, mas)
gen_revision <- function(cell, k = 10L, tau = .10) {
  J <- cell$relations; Mn <- cell$mas
  meta <- vector("list", J * Mn); smp <- vector("list", J); r <- 0L
  for (j in seq_len(J)) {
    mu <- stats::runif(1, .2, .5)
    ys <- numeric(); ss <- numeric(); ids <- character()
    for (m in seq_len(Mn)) {
      n_old <- if (m == 1L) 0L else min(length(ys), round(cell$overlap * k))
      n <- sample(60:400, k - n_old, TRUE); s <- 1 / sqrt(n - 3)
      y <- mu + stats::rnorm(length(n), 0, tau) + stats::rnorm(length(n), 0, s)
      new_ids <- sprintf("R%02d_s%03d", j, length(ys) + seq_along(y))
      old <- if (n_old) sample.int(length(ys), n_old) else integer()
      e <- dl_pool(c(ys[old], y), c(ss[old], s))
      r <- r + 1L
      meta[[r]] <- data.frame(relation = sprintf("R%02d", j), source = sprintf("MA%02d", m),
                              estimate = e[["est"]], se = e[["se"]], mu = mu,
                              members = paste(c(ids[old], new_ids), collapse = ";"), stringsAsFactors = FALSE)
      ys <- c(ys, y); ss <- c(ss, s); ids <- c(ids, new_ids)
    }
    smp[[j]] <- data.frame(relation = sprintf("R%02d", j), sample_id = ids, estimate = ys, se = ss, mu = mu,
                           stringsAsFactors = FALSE)
  }
  meta <- do.call(rbind, meta); smp <- do.call(rbind, smp)
  shift <- if (cell$revision == "lateral") -.10 else .06
  meta$old <- meta$mu + .10; meta$new <- meta$mu + shift
  smp$old <- smp$mu + .10; smp$new <- smp$mu + shift
  list(meta = meta, samples = smp)
}
