# Standalone checks of the validation simulation (PROTOCOL-AMENDMENT.md, section 8).
# Rscript --vanilla tests/check-extension.R [--lib LIBRARY] [--pkg-src QTPR_CHECKOUT]
# Prints one PASS/FAIL line per check and exits with status 1 if any check fails.
# Independent checks compare qtpR's primitives with closed forms written here; engine checks
# compare the fast path with qtp(); generator checks assert the commitment paths of every
# scenario. Development seeds only (99xxxx and PREFLIGHT_OFFSET); no rule is applied to the
# held-out scenarios and nothing about them is printed beyond PASS/FAIL.

args <- commandArgs(TRUE)
opt <- function(name, default = NA) { i <- match(paste0("--", name), args); if (is.na(i)) default else args[i + 1L] }
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
here <- normalizePath(file.path(dirname(script), ".."), winslash = "/")
lib <- opt("lib")
if (is.na(lib)) suppressPackageStartupMessages(library(qtpR)) else suppressPackageStartupMessages(library(qtpR, lib.loc = lib))
for (f in c("design.R", "generators.R", "engine-fast.R", "metrics.R", "rules.R", "reviews.R", "provenance.R", "cell.R"))
  sys.source(file.path(here, "R", f), envir = globalenv())
pkg_src <- opt("pkg-src", find_pkg_src(here))

results <- data.frame(check = character(), status = character(), detail = character(), stringsAsFactors = FALSE)
check <- function(name, expr) {
  t0 <- proc.time()[[3]]
  r <- tryCatch(suppressWarnings(expr), error = function(e) structure(conditionMessage(e), class = "check_error"))
  ok <- !inherits(r, "check_error") && isTRUE(r$ok)
  detail <- if (inherits(r, "check_error")) paste("error:", r) else r$detail
  results[nrow(results) + 1L, ] <<- list(name, if (ok) "PASS" else "FAIL", detail)
  cat(sprintf("%s  %-62s %s (%.1fs)\n", if (ok) "PASS" else "FAIL", name, detail, proc.time()[[3]] - t0))
  flush.console()
}
within_mcse <- function(sim, se, target, k = 4) abs(sim - target) <= k * se + 1e-12

cat("qtpR", as.character(packageVersion("qtpR")), "from", dirname(dirname(system.file("DESCRIPTION", package = "qtpR"))), "\n\n")

# ------------------------------------------------------------------ 1. primitives vs closed forms
dl_independent <- function(y, s) {  # DerSimonian-Laird written from Q and C, independently of dl_pool()
  w <- s^-2; k <- length(y)
  Q <- sum(w * y^2) - sum(w * y)^2 / sum(w)
  C <- sum(w) - sum(w^2) / sum(w)
  t2 <- if (k > 1) max(0, (Q - (k - 1)) / C) else 0
  ws <- 1 / (s^2 + t2)
  c(est = sum(ws * y) / sum(ws), se = 1 / sqrt(sum(ws)), tau = sqrt(t2))
}
check("DerSimonian-Laird: dl_pool() and qtp_tau() vs closed form", {
  set.seed(990101)
  d <- 0
  for (i in 1:200) {
    k <- sample(c(1:3, 10, 40), 1); y <- rnorm(k, .3, runif(1, 0, .3)); s <- runif(k, .03, .3)
    a <- dl_independent(y, s); b <- dl_pool(y, s)
    tq <- unname(qtp_tau(y, s, rep("g", k)))
    d <- max(d, abs(a - b), if (k > 1) abs(tq - a[["tau"]]) else 0)
  }
  list(ok = d < 1e-12, detail = sprintf("max difference %.1e over 200 data sets", d))
})
check("qtp_accuracy(): CRPS, log score, z, PIT, coverage vs closed forms", {
  set.seed(990102)
  n <- 5000; y <- rnorm(n, .3, .3); s <- runif(n, .02, .3); m <- rnorm(n, .3, .2); u <- runif(n, 0, .1); tau <- runif(n, 0, .2)
  a <- qtp_accuracy(y, s, m, u, tau)
  sd <- sqrt(s^2 + u^2 + tau^2); z <- (y - m) / sd
  crps <- sd * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
  d <- max(abs(a$crps - crps), abs(a$log_score - dnorm(y, m, sd, log = TRUE)), abs(a$z - z), abs(a$pit - pnorm(z)))
  cov_ok <- identical(as.logical(a$covered_95), abs(z) <= qnorm(.975))
  list(ok = d < 1e-12 && cov_ok, detail = sprintf("max difference %.1e; coverage flags identical: %s", d, cov_ok))
})
check("qtp_score(): signed scaled HQ and log BF vs closed forms", {
  set.seed(990103)
  n <- 5000; y <- rnorm(n, .3, .3); s <- runif(n, .02, .3); dl <- rnorm(n, .3, .2); u <- runif(n, 0, .1)
  x <- qtp_score(y, s, dl, u)
  L <- (y * dl - dl^2 / 2) / s^2
  hq <- ifelse(abs(L) >= log(19), y * dl - dl^2 / 2, 0)
  lbf <- dnorm(y, dl, sqrt(s^2 + u^2), log = TRUE) - dnorm(y, 0, s, log = TRUE)
  d <- max(abs(x$signed_scaled - hq), abs(x$log_bf - lbf), abs(x$bf_scaled - lbf * s^2))
  list(ok = d < 1e-10, detail = sprintf("max difference %.1e", d))
})

# ------------------------------------------------------------------ 2. analytic expectations
expect_scores <- function(b, s, u, tau) {  # forecast N(mu + b, s^2+u^2+tau^2), y ~ N(mu, s^2+tau^2)
  sig2 <- s^2 + u^2 + tau^2; vo <- s^2 + tau^2; v <- sig2 + vo; q <- qnorm(.975) * sqrt(sig2)
  r <- b / sqrt(v)
  data.frame(crps = sqrt(v) * (2 * dnorm(r) + r * (2 * pnorm(r) - 1)) - sqrt(sig2) / sqrt(pi),
             log_score = -log(2 * pi * sig2) / 2 - (vo + b^2) / (2 * sig2),
             z = -b / sqrt(sig2), z2 = (vo + b^2) / sig2,
             cov = pnorm((q + b) / sqrt(vo)) - pnorm((-q + b) / sqrt(vo)))
}
check("Expected CRPS, log score, z, z^2, coverage (oracle tau) within 4 MCSE", {
  set.seed(990104)
  N <- 200000; worst <- 0; ok <- TRUE
  for (st in list(c(b = 0, s = .1, u = .05, tau = .1), c(b = .15, s = .05, u = .05, tau = .15),
                  c(b = -.3, s = .2, u = 0, tau = .05), c(b = .08, s = .12, u = .02, tau = 0))) {
    y <- .3 + rnorm(N, 0, sqrt(st[["s"]]^2 + st[["tau"]]^2))
    a <- qtp_accuracy(y, st[["s"]], .3 + st[["b"]], st[["u"]], st[["tau"]])
    sim <- cbind(crps = a$crps, log_score = a$log_score, z = a$z, z2 = a$z^2, cov = as.numeric(a$covered_95))
    ex <- unlist(expect_scores(st[["b"]], st[["s"]], st[["u"]], st[["tau"]]))
    zz <- abs(colMeans(sim) - ex) / (apply(sim, 2, sd) / sqrt(N))
    worst <- max(worst, zz); ok <- ok && all(zz <= 4)
  }
  list(ok = ok, detail = sprintf("largest |simulated - expected| = %.2f MCSE (4 settings x 5 scores)", worst))
})
check("Generator + scoring: theory rows of P1 programs match expectations", {
  # Study-level rows of P1 programs scored with the true tau: mean CRPS, log score, z, z^2 and
  # coverage per program vs the closed-form expectation given each row's s, b and tau.
  set.seed(990105)
  cell <- as.list(grid_2b()[grid_2b()$scenario == "P1" & grid_2b()$fcell == 8L, ])  # tau .15, low precision
  B <- 300; diffs <- matrix(NA, B, 5)
  for (i in 1:B) {
    p <- generate_program(cell); s <- p$samples
    s <- s[s$year > s$anchor_year, ]
    a <- qtp_accuracy(s$estimate, s$se, s$delta, s$delta_se, cell$tau)
    ex <- expect_scores(s$bias, s$se, s$delta_se, cell$tau)
    diffs[i, ] <- c(mean(a$crps - ex$crps), mean(a$log_score - ex$log_score), mean(a$z - ex$z),
                    mean(a$z^2 - ex$z2), mean(as.numeric(a$covered_95) - ex$cov))
  }
  zz <- abs(colMeans(diffs)) / (apply(diffs, 2, sd) / sqrt(B))
  list(ok = all(zz <= 4), detail = sprintf("largest |mean difference| = %.2f MCSE over %d programs", max(zz), B))
})
check("2c lateral null: mean CRPS and log-score gains are 0 within 4 MCSE", {
  set.seed(990106)
  cell <- list(revision = "lateral", overlap = 0, relations = 4L, mas = 3L)
  X <- t(replicate(800, score_revision(gen_revision(cell))))
  v <- X[, c("meta_mean_crps_gain", "study_mean_crps_gain", "meta_mean_log_score_gain", "study_mean_log_score_gain")]
  zz <- abs(colMeans(v)) / (apply(v, 2, sd) / sqrt(nrow(v)))
  list(ok = all(zz <= 4), detail = sprintf("largest |mean gain| = %.2f MCSE over 800 replicates", max(zz)))
})
check("2c improving revision: expected CRPS gain (oracle tau) within 4 MCSE", {
  set.seed(990107)
  cell <- list(revision = "improving", overlap = 0, relations = 8L, mas = 6L)
  g <- replicate(400, {
    s <- gen_revision(cell)$samples
    a <- qtp_compare(s$estimate, s$se, s$old, s$new, tau = .10)
    ex <- expect_scores(s$old - s$mu, s$se, 0, .10)$crps - expect_scores(s$new - s$mu, s$se, 0, .10)$crps
    mean(a$crps_gain - ex)
  })
  zz <- abs(mean(g)) / (sd(g) / sqrt(length(g)))
  list(ok = zz <= 4, detail = sprintf("|simulated - expected| = %.2f MCSE over 400 replicates", zz))
})
check("Cumulative reference of the fast path vs brute force", {
  set.seed(990108)
  p <- generate_program(as.list(grid_2b()[grid_2b()$scenario == "D2" & grid_2b()$fcell == 40L, ]))
  d <- 0
  for (lev in c("meta", "study")) {
    x <- if (lev == "meta") p$meta[META_COLS] else study_rows(p)[STUDY_COLS]
    r <- fast_qtp(x)
    for (i in sample(nrow(r), min(60L, nrow(r)))) {
      j <- which(r$relation == r$relation[i] & r$year < r$year[i])
      if (!length(j)) { d <- max(d, if (is.na(r$ref_delta[i])) 0 else Inf); next }
      w <- 1 / (r$se[j]^2 + r$tau[j]^2)
      d <- max(d, abs(sum(w * r$estimate[j]) / sum(w) - r$ref_delta[i]), abs(sqrt(1 / sum(w)) - r$ref_delta_se[i]))
    }
  }
  list(ok = d < 1e-12, detail = sprintf("max difference %.1e on up to 120 rows", d))
})

# ------------------------------------------------------------------ 3. engines (orchestration)
check("Fast path == qtp() for every scenario (check = TRUE)", {
  # check = TRUE also asserts: row flags == qtp(holdout = source/later), per-year totals ==
  # qtp_trajectory(), and founder = "provided" == "earliest" for benchmark-only programs.
  cells <- list()
  for (s in c("2a", "2b", "2bh")) {
    g <- study_grid(s)
    for (sc in unique(g$scenario)) {
      i <- g$cell[g$scenario == sc]
      cells[[length(cells) + 1L]] <- list(s, i[1 + (length(cells) * 7L) %% length(i)])
    }
  }
  d <- 0; na_ok <- TRUE
  for (k in seq_along(cells)) {
    s <- cells[[k]][[1]]; i <- cells[[k]][[2]]
    assign(".Random.seed", task_seeds(s, i, PREFLIGHT_OFFSET + 1L)$eval, envir = globalenv())
    p <- generate_program(as.list(study_grid(s)[i, ]))
    a <- score_program(p, "package", check = TRUE); f <- score_program(p, "fast")
    na_ok <- na_ok && identical(names(a), names(f)) && identical(is.na(a), is.na(f))
    d <- max(d, abs(a - f), na.rm = TRUE)
  }
  list(ok = d <= 1e-9 && na_ok, detail = sprintf("%d programs (all 17 scenarios), max |difference| %.1e, NA patterns identical: %s",
                                              length(cells), d, na_ok))
})

# ------------------------------------------------------------------ 4. generator specification
gen <- function(s, sc, extra = list(), seed = 990200L) {
  g <- study_grid(s); g <- g[g$scenario == sc, ]
  for (nm in names(extra)) g <- g[g[[nm]] == extra[[nm]], ]
  set.seed(seed)
  generate_program(as.list(g[1, ]))
}
bias_by_version <- function(p) {  # |delta - mu0| per core relation and version
  v <- p$versions; r <- p$relations
  v$b <- v$delta - r$mu0[match(v$relation, r$relation)]
  v[v$relation %in% r$relation[!r$new], ]
}
check("Commitment paths of P1, S2, P4, D4, S3 (theory scenarios)", {
  tol <- 4 * EXT$jitter; ok <- TRUE; msg <- character()
  spec <- list(P1 = list(years = c(1989L, 1999L, 2009L), b = c(.15, .08, .02)),
               S2 = list(years = c(1989L, 1999L, 2009L), b = c(.15, .15, .15)),
               P4 = list(years = c(1989L, 1994L, 1999L, 2004L, 2009L, 2014L), b = EXT$p4_path),
               D4 = list(years = c(1989L, 1999L, 2009L), b = c(.05, .12, .20)),
               S3 = list(years = 1989L, b = NA))
  for (sc in names(spec)) {
    v <- bias_by_version(gen(if (sc %in% HELDOUT_SCENARIOS) "2bh" else "2b", sc, list(late_freq = 1L)))
    for (r in split(v, v$relation)) {
      good <- identical(r$anchor_year, spec[[sc]]$years) && all(r$prospective) && all(r$anchor_type == "theory_derived")
      good <- good && if (sc == "S3") abs(r$delta) < tol else all(abs(abs(r$b) - spec[[sc]]$b) < tol)
      if (sc == "S2") good <- good && all(diff(sign(r$b)) != 0)
      if (!good) { ok <- FALSE; msg <- c(msg, sc) }
    }
  }
  list(ok = ok, detail = if (ok) "versions, dates, prospective flags and |b| as specified" else paste("deviates:", paste(unique(msg), collapse = ",")))
})
check("D2 accommodations start at the end of period 3 and pool periods <= t-1", {
  p <- gen("2b", "D2", list(late_freq = 1L))
  v <- p$versions; ok <- TRUE
  for (r in split(v, v$relation)) {
    acc <- r[r$version > 1L, ]
    per <- vapply(strsplit(acc$anchor_id, ";"), function(x) max(as.integer(sub("^MA(\\d+)_.*$", "\\1", x))), 1L)
    ok <- ok && nrow(acc) == 3L && identical(acc$anchor_year, c(2004L, 2009L, 2014L)) && identical(per, 2:4) &&
      !any(acc$prospective) && abs(acc$delta[1] - r$delta[1]) > 0
  }
  list(ok = ok, detail = "3 accommodations per relation (end of periods 3, 4, 5), each pooling up to the previous period")
})
check("P3 anticipation, D1 drift, M2 staggered founding, D3 novel bias", {
  p3 <- gen("2b", "P3", list(late_freq = 1L)); r <- p3$relations
  ok1 <- all(vapply(split(p3$versions, p3$versions$relation), nrow, 1L) == 6L)
  s <- p3$samples; s <- s[s$version > 1L, ]
  ok1 <- ok1 && all(abs(s$bias) < 4 * EXT$jitter)
  d1 <- gen("2b", "D1"); s1 <- d1$samples
  mu6 <- tapply(s1$mu[s1$period == 6], s1$relation[s1$period == 6], `[`, 1)
  ok2 <- all(abs(abs(mu6 - d1$relations$mu0) - EXT$drift) < 1e-12)
  m2 <- gen("2bh", "M2"); ok3 <- identical(m2$relations$entry, EXT$m2_entry) && !any(m2$relations$new) &&
    all(m2$versions$version == 1L) && all(m2$versions$anchor_type == "historical")
  first_ma <- tapply(m2$meta$period, m2$meta$relation, min)
  ok3 <- ok3 && identical(unname(as.integer(first_ma)), EXT$m2_entry)
  d3 <- gen("2b", "D3"); r3 <- d3$relations; v3 <- d3$versions[d3$versions$relation %in% r3$relation[r3$new], ]
  core_mean <- mean(r3$mu0[!r3$new])
  b3 <- v3$delta - r3$mu0[match(v3$relation, r3$relation)]
  ok4 <- all(abs(abs(b3) - EXT$d3_bias) < 4 * EXT$jitter) && all(sign(b3) == sign(core_mean - r3$mu0[match(v3$relation, r3$relation)]))
  list(ok = ok1 && ok2 && ok3 && ok4, detail = sprintf("P3 %s, D1 %s, M2 %s, D3 %s", ok1, ok2, ok3, ok4))
})
check("Study 2a: 'toward' stops at zero; declining precision shrinks checkpoints", {
  set.seed(990201)
  g <- grid_2a()
  tw <- g[g$scenario == "toward" & g$scope == "expand", ][1, ]
  neg <- any(replicate(50, any(generate_program(as.list(tw))$samples$mu < 0)))
  dc <- g[g$scenario == "constant" & g$precision == "declining" & g$overlap == 0 & g$late_freq == 1L & g$founder == "precise" & g$scope == "core", ]
  p <- generate_program(as.list(dc))
  m <- p$meta[!p$meta$founding, ]
  k_ok <- all(m$k == EXT$k2a_declining[m$period])
  n6 <- round(1 / p$samples$se[p$samples$period == 6]^2 + 3)
  r6 <- n_range(as.list(dc), 6L)
  list(ok = !neg && k_ok && all(n6 >= r6[1] & n6 <= r6[2]),
       detail = sprintf("negative mu under 'toward': %s; k per checkpoint %s; period-6 n in [%d, %d]",
                        neg, paste(EXT$k2a_declining, collapse = ","), r6[1], r6[2]))
})
check("Commitments in force are dated strictly before every scored row", {
  ok <- TRUE
  for (sc in c("P1", "P3", "D2", "S2")) {
    p <- gen("2b", sc, list(late_freq = 3L))
    for (d in list(p$meta, p$samples)) {
      later <- d[d$version > 1L, ]
      ok <- ok && all(later$anchor_year < later$year)
    }
  }
  list(ok = ok, detail = "revised versions apply only to later rows")
})

# ------------------------------------------------------------------ 5. seeds and runs
check("Cell streams reproduce; the package path consumes no randomness", {
  g <- grid_2b(); cell <- as.list(g[g$scenario == "S1", ][5, ])
  s1 <- cell_seed("2b_eval", 77L, PREFLIGHT_OFFSET); s2 <- cell_seed("2b_eval", 77L, PREFLIGHT_OFFSET)
  assign(".Random.seed", s1, envir = globalenv()); a1 <- generate_program(cell); invisible(score_program(a1, "package")); a2 <- generate_program(cell)
  assign(".Random.seed", s2, envir = globalenv()); b1 <- generate_program(cell); b2 <- generate_program(cell)
  ok <- identical(s1, s2) && identical(a1, b1) && identical(a2, b2) &&
    !identical(cell_seed("2b_eval", 77L, 0L), s1) && !identical(cell_seed("2b_cal", 77L, PREFLIGHT_OFFSET), s1)
  list(ok = ok, detail = "same stream -> identical programs; eval, calibration and offsets give distinct streams")
})
check("run_cell(): cell file with seeds, config, offset, provenance; rerun identical", {
  d <- file.path(tempdir(), "cell test")
  task <- list(study = "2b", cell = as.list(grid_2b()[333, ]), seeds = task_seeds("2b", 333L, PREFLIGHT_OFFSET),
               file = file.path(d, "2b", "cell_0333.rds"), progress = file.path(d, "progress.log"),
               B_eval = 2L, B_cal = 1L, pkg = 2L, draws = 0L,
               header = list(config = "test", seed_offset = PREFLIGHT_OFFSET,
                             provenance = list(ns_fingerprint = ns_fingerprint())))
  st <- run_cell_safe(task); x <- readRDS(task$file)
  st2 <- run_cell_safe(task); y <- readRDS(task$file)
  ok <- isTRUE(st$ok) && isTRUE(st2$ok) && identical(x$eval, y$eval) && identical(x$cal, y$cal) &&
    identical(x$seeds, task$seeds) && x$seed_offset == PREFLIGHT_OFFSET && x$eq_maxdiff <= 1e-9 &&
    isTRUE(x$eq_na_identical) && !file.exists(paste0(task$file, ".tmp")) && is.numeric(x$warnings)
  unlink(d, recursive = TRUE)
  list(ok = ok, detail = sprintf("%d eval + %d cal programs, %d warnings counted, rerun identical", nrow(x$eval), nrow(x$cal), x$warnings))
})

# ------------------------------------------------------------------ 6. rules
check("v12_window() reproduces the frozen validation.R::v12_rule()", {
  cand <- c(file.path(here, "..", "sim1-trajectory-labels", "validation.R"),
            if (!is.na(pkg_src)) file.path(pkg_src, "studies", "sim1-trajectory-labels", "validation.R"))
  f <- cand[file.exists(cand)][1]
  if (is.na(f)) stop("studies/sim1-trajectory-labels/validation.R not found (give --pkg-src)")
  env <- new.env(); sys.source(f, env)
  set.seed(990301); A <- matrix(rnorm(6000, .01, .02), 1000); Mae <- matrix(runif(6000, .05, .2), 1000)
  ok <- all(vapply(c(.0025, .005, .01), function(h) identical(unname(crosswalk[env$v12_rule(A, Mae, h)]), v12_window(A, Mae, h)), TRUE))
  list(ok = ok, detail = sprintf("h = .0025, .005, .01 on 1000 synthetic programs (%s)", normalizePath(f, winslash = "/")))
})
check("Rules on constructed features (metadata, gate, collapse, latent truth, metrics)", {
  F <- data.frame(dB = c(0, .2, -.2, 0, 0), B_late = 0, z2_excess = c(0, 0, 0, 3, 0), dz2 = 0, skill_late = c(0, 0, .05, 0, 0),
                  rev_prosp = c(0, 0, 1, 0, 0), rev_t = c(0, 0, 3, 0, 0), novel = c(FALSE, FALSE, FALSE, FALSE, TRUE),
                  B_new = c(NA, NA, NA, NA, .2), novel_skill = c(NA, NA, NA, NA, -.1))
  ok1 <- identical(rule_ac(F), c("maturing", "degenerative", "progressive", "stagnant", "degenerative"))
  ok2 <- identical(rule_metadata(F), c("maturing", "maturing", "progressive", "maturing", "degenerative"))
  ok3 <- identical(rule_ac_nometa(F), c("maturing", "degenerative", "unclassified", "stagnant", "maturing"))
  ok4 <- identical(gate_metadata(rep("unclassified", 5), F), c("unclassified", "unclassified", "progressive", "unclassified", "degenerative"))
  ok5 <- identical(unname(COLLAPSED[c("maturing", "stagnant", "progressive")]), c("no_change", "no_change", "progressive"))
  cm <- confusion(c("progressive", "maturing", "stagnant", "degenerative"), c("progressive", "stagnant", "stagnant", "unclassified"))
  ok6 <- isTRUE(all.equal(balanced_accuracy(cm), .5)) && isTRUE(all.equal(macro_f1(cm), (1 + 0 + 2 / 3 + 0) / 4))
  L <- matrix(0, 4, 0)
  X <- cbind(latent_B1 = .2, latent_B2 = c(.0, .15, .02, .05), latent_B3 = c(.01, .15, .02, .1), latent_B4 = c(.01, .15, .02, .15),
             latent_B5 = c(.01, .15, .02, .2), latent_B6 = c(.01, .15, .02, .25), latent_Bv1_6 = c(.01, .15, .2, .25),
             latent_prospective_revisions = c(0, 0, 1, 0), latent_new_prospective = 0, latent_Bnew = NA, latent_naive_new = NA,
             latent_zf_rms = c(1, 5, 1, 1))
  ok7 <- identical(latent_class(X), c("maturing", "stagnant", "progressive", "degenerative")) &&
    identical(latent_class(X, version = "calibrated"), c("maturing", "stagnant", "progressive", "degenerative"))
  ok <- ok1 && ok2 && ok3 && ok4 && ok5 && ok6 && ok7
  list(ok = ok, detail = paste(c(ok1, ok2, ok3, ok4, ok5, ok6, ok7), collapse = " "))
})

# ------------------------------------------------------------------ 8. reviews arm (supplementary)
if (reviews_available()) {
  check("Reviews arm: review sheets have full membership (every scenario)", {
    g <- study_grid("2b"); bad <- character(); n <- 0L
    for (sc in MAIN_SCENARIOS) {
      i <- match(sc, g$scenario) + 47L
      assign(".Random.seed", task_seeds("2b", i, PREFLIGHT_OFFSET)$eval, envir = globalenv())
      p <- generate_program(as.list(g[i, ]))
      sh <- as_review_sheets(p)  # stops if pooled_in disagrees with a checkpoint's members
      fit <- qtp_reviews(sh$samples, sh$reviews, holdout = "after_cutoff", tau = "relation",
                         reference = "cumulative", paper_cor = 0)
      r <- fit$reviews[fit$reviews$kind == "review", ]
      n <- n + nrow(r)
      if (any(r$members_in_data != r$k_used)) bad <- c(bad, sc)
    }
    list(ok = !length(bad), detail = sprintf("%d reviews (checkpoints and accommodations); members in data = k for all%s",
                                             n, if (length(bad)) paste(": NOT in", paste(bad, collapse = ", ")) else ""))
  })
  check("Reviews arm: rv2b invariants (fallback, brute force, theory, statuses)", {
    g <- study_grid("rv2b"); bad <- character(); tot <- 0; md <- 0
    for (sc in MAIN_SCENARIOS) {
      i <- match(sc, g$scenario) + 23L
      assign(".Random.seed", task_seeds("rv2b", i, PREFLIGHT_OFFSET)$eval, envir = globalenv())
      p <- generate_program(as.list(g[i, ]))
      fb <- fit_program(study_rows(p)[STUDY_COLS], "package", "later")$rows
      r <- score_reviews(p, fb, draws = 0L)
      f <- reviews_failures(r$agreement)
      if (length(f) || inherits(r$progress, "qtp_progress_error")) bad <- c(bad, paste(sc, paste(f, collapse = "+")))
      tot <- tot + r$agreement[["rv_both"]]
      md <- max(md, r$agreement[c("rv_ref_maxdiff", "rv_bf_maxdiff", "rv_theory_maxdiff")])
    }
    list(ok = !length(bad), detail = sprintf("10 programs, %d shared rows, max difference %.1e%s", tot, md,
                                             if (length(bad)) paste("; FAILED:", paste(bad, collapse = ", ")) else ""))
  })
  check("Reviews arm: rv2c conditional test = direct recomputation", {
    g <- study_grid("rv2c"); md <- 0
    for (i in c(1L, 2L, 27L, 54L)) {
      assign(".Random.seed", task_seeds("rv2c", i, PREFLIGHT_OFFSET)$eval, envir = globalenv())
      r <- score_revision_reviews(gen_revision(as.list(g[i, ])), draws = 0L)
      md <- max(md, if (inherits(r, "qtp_progress_error")) Inf else r$check)
    }
    list(ok = md <= 1e-9, detail = sprintf("4 cells (lateral and improving), max difference %.1e", md))
  })
}

# ------------------------------------------------------------------ 7. provenance
check("Provenance: code fingerprint stable; installed build vs --pkg-src", {
  a <- ns_fingerprint(); b <- ns_fingerprint()
  bm <- if (is.na(pkg_src)) list(ok = NA, detail = "no --pkg-src") else build_matches_source(pkg_src)
  list(ok = identical(a, b), detail = sprintf("fingerprint %s; installed code equals --pkg-src: %s (%s)", substr(a, 1, 12), bm$ok, bm$detail))
})

cat(sprintf("\n%d checks: %d passed, %d failed\n", nrow(results), sum(results$status == "PASS"), sum(results$status == "FAIL")))
if (any(results$status == "FAIL")) quit(save = "no", status = 1L)
