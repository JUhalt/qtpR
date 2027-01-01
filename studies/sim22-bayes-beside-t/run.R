# sim22: a Bayes factor beside the t test of a stated number. See protocol.md.
# From the top folder of the repository:
#   Rscript studies/sim22-bayes-beside-t/run.R [programs per cell] [workers] [output folder]
# Defaults: 20000, 6, studies/sim22-bayes-beside-t/report
args <- commandArgs(TRUE)
N <- if (length(args) > 0L) as.integer(args[1L]) else 20000L
WORKERS <- if (length(args) > 1L) as.integer(args[2L]) else 6L
OUT <- if (length(args) > 2L) args[3L] else "studies/sim22-bayes-beside-t/report"
ROOT <- normalizePath(".")
K <- c(3, 5, 9, 10, 15, 20, 40, 100)
WIDTH <- c(.5, sqrt(2) / 2, 1)
CUT <- c(3, 10)
# u / s of the table of cut-offs; 0 is the exact number
RATIO <- c(0, exp(seq(log(.01), log(30), length.out = 60)))

# The functions of the package and of sim18 (SE patterns and shapes). sim18 gets
# a place of its own, because it sets variables with the same names (OUT).
set_up <- function(root) {
  sim18 <- new.env(parent = globalenv())
  assign("SIM18_FUNCTIONS_ONLY", TRUE, envir = sim18)
  sys.source(file.path(root, "studies/sim18-direct-test/run.R"), envir = sim18)
  for (f in c("se18", "shape18", "normal18")) assign(f, get(f, envir = sim18), envir = globalenv())
  sys.source(file.path(root, "R/bayes.R"), envir = globalenv())
}

# For one k and one ratio r = u / s: the log Bayes factor for every width at 30
# distances z = |m - delta| / (s sqrt(r^2 + 1/k)). It is smooth in z and in r.
levels22 <- c(CUT, 1 / CUT)
table22 <- function(k, r) {
  unit <- sqrt(r^2 + 1 / k)
  lb <- function(z) commitment_bf(z * unit, 1, k, 0, r, WIDTH)$other
  hi <- 4
  while (max(lb(hi)) > log(min(levels22)) - .1) hi <- 1.4 * hi
  z <- hi * seq(0, 1, length.out = 30L)^1.5
  y <- vapply(z, lb, numeric(length(WIDTH)))
  lapply(seq_along(WIDTH), function(w) stats::splinefun(z, y[w, ], method = "monoH.FC"))
}
# The log Bayes factor of each program: read off the curves of the two
# neighboring ratios, and a straight line in log(r) between them. Beyond the
# last distance the curve goes on falling, so the side of every level is right.
logbf22 <- function(x, ratio, k, curves) {
  if (all(ratio == 0)) return(curves[[1L]](x * sqrt(k)))
  r <- pmin(pmax(ratio, RATIO[2L]), RATIO[length(RATIO)])
  z <- x / sqrt(r^2 + 1 / k)
  i <- findInterval(log(r), log(RATIO[-1L]), rightmost.closed = TRUE) + 1L
  out <- numeric(length(x))
  for (j in unique(i)) {
    in_j <- i == j
    w <- (log(r[in_j]) - log(RATIO[j])) / (log(RATIO[j + 1L]) - log(RATIO[j]))
    out[in_j] <- (1 - w) * curves[[j]](z[in_j]) + w * curves[[j + 1L]](z[in_j])
  }
  out
}

cells22 <- function() {
  g <- function(arm, ...) cbind(arm = arm, expand.grid(..., stringsAsFactors = FALSE), stringsAsFactors = FALSE)
  three <- c("equal", "uneven", "precise")
  all <- list(
    g("A", k = K, tau = c(0, .05, .10, .25), se = three, miss = c(0, .25, .5, 1, 2)),
    g("E", k = K, tau = c(.10, .25), s = c(.03, .10), shape = c("t3", "skew2", "few"), miss = c(-1, -.5, 0, .5, 1)),
    g("F", k = K, tau = c(.05, .15), se = three, u = c(.1, .2, .3), miss = c(0, .5, 1)))
  names <- unique(unlist(lapply(all, names)))
  out <- do.call(rbind, lapply(all, function(x) {
    x[setdiff(names, names(x))] <- NA
    x[names]
  }))
  out$id <- seq_len(nrow(out))
  out
}

# The programs of one cell: |m - delta|, s and u
draw22 <- function(c, n) {
  set.seed((if (n >= 20000L) 2200000L else 22000L) + c$id)     # the full run uses other numbers than the pilots
  s <- if (c$arm == "E") rep(c$s, c$k) else se18(c$se, c$k)
  spread <- sqrt(c$tau^2 + mean(s^2))
  effect <- if (c$arm == "E") shape18(c$shape, n, c$k) else normal18(n, c$k)
  y <- c$tau * effect + t(t(normal18(n, c$k)) * s)
  u <- if (c$arm == "F") c$u * spread else 0
  m <- rowMeans(y)
  list(x = abs(m - c$miss * spread - u * stats::rnorm(n)), s = sqrt(rowSums((y - m)^2) / (c$k - 1)), u = u)
}

cell22 <- function(c, n, cuts) {
  d <- draw22(c, n)
  low <- 2 * stats::pt(-d$x / sqrt(d$u^2 + d$s^2 / c$k), c$k - 1) < .05
  bf <- lapply(seq_along(WIDTH), function(w) logbf22(d$x / d$s, rep(d$u / d$s, length.out = n), c$k, cuts[[paste(c$k, w)]]))
  out <- NULL
  for (w in seq_along(WIDTH)) for (cut in CUT) {
    b <- bf[[w]]
    yes <- b >= log(cut)
    no <- b <= -log(cut)
    off <- low & no
    holds <- yes & !low
    mixed <- !off & !holds & (low | no | yes)
    out <- rbind(out, data.frame(width = WIDTH[w], cut = cut, off = mean(off), holds = mean(holds), mixed = mean(mixed),
                                 p_low = mean(low), contradict = mean(low & yes)))
  }
  out
}

# --------------------------------------------------------------------- run

if (!exists("SIM22_FUNCTIONS_ONLY")) {
  started <- Sys.time()
  dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
  set_up(ROOT)
  cells <- cells22()
  cl <- parallel::makePSOCKcluster(WORKERS)
  invisible(parallel::clusterCall(cl, function(f, root) {
    assign("SIM22_FUNCTIONS_ONLY", TRUE, envir = globalenv())
    setwd(root)
    sys.source(f, envir = globalenv())
    set_up(root)
  }, file.path(ROOT, "studies/sim22-bayes-beside-t/run.R"), ROOT))
  grid <- expand.grid(r = RATIO, k = K)
  curves <- parallel::clusterMap(cl, table22, grid$k, grid$r, .scheduling = "dynamic")
  cuts <- list()
  for (k in K) for (w in seq_along(WIDTH)) cuts[[paste(k, w)]] <- lapply(curves[grid$k == k], function(f) f[[w]])
  say0 <- round(as.numeric(difftime(Sys.time(), started, units = "secs")))
  cat("Table ready after", say0, "seconds\n")
  parallel::clusterExport(cl, "cuts")
  run <- parallel::parLapplyLB(cl, lapply(cells$id, function(i) cells[i, ]), function(c, n) cell22(c, n, cuts), n = N, chunk.size = 1L)
  all <- do.call(rbind, Map(function(i, r) data.frame(cells[rep(i, nrow(r)), ], r, row.names = NULL), cells$id, run))

  out <- character()
  say <- function(...) {
    out <<- c(out, paste(...))
    cat(..., "\n")
  }
  table <- function(x) for (l in utils::capture.output(print(x, row.names = FALSE, digits = 3))) say(l)
  wide <- function(x, by, over) {
    x <- stats::reshape(x, idvar = by, timevar = over, direction = "wide")
    table(x[do.call(order, x[by]), ])
  }
  gate <- function(ok) if (ok) "pass" else "FAIL"
  say("sim22,", N, "programs per cell,", nrow(cells), "cells")
  main <- all[abs(all$width - WIDTH[2L]) < 1e-9, ]

  say("\nGATES")
  eq <- all[all$arm == "A" & all$se %in% "equal", ]
  exact <- t(vapply(seq_len(nrow(eq)), function(i) {
    r <- eq[i, ]
    f <- cuts[[paste(r$k, match(r$width, WIDTH))]][[1L]]
    edge <- vapply(log(levels22), function(l) if (f(0) < l) NA_real_ else
      stats::uniroot(function(z) f(z) - l, c(0, 60), tol = 1e-8)$root, 0)
    P <- function(q) if (is.na(q)) 0 else diff(stats::pt(c(-q, q), r$k - 1, r$miss * sqrt(r$k)))
    t05 <- stats::qt(.975, r$k - 1)
    c(off = 1 - P(max(t05, edge[match(1 / r$cut, levels22)], na.rm = TRUE)),
      holds = P(min(t05, edge[match(r$cut, levels22)])))
  }, numeric(2)))
  test <- function(rate, p) min(mapply(function(r, p) stats::binom.test(round(r * N), N, min(max(p, 0), 1))$p.value, rate, p))
  g1 <- c(test(eq$off, exact[, "off"]), test(eq$holds, exact[, "holds"]))
  say("1. Equal SEs against the noncentral t, smallest p: off", format(g1[1L], digits = 3), ", holds", format(g1[2L], digits = 3),
      gate(all(g1 >= 1e-5)))
  say("2. 'off' at most as frequent as p < .05:", gate(all(all$off <= all$p_low)))
  # 300 different programs per arm: one from each of 300 cells
  gate3 <- vapply(c("A", "F"), function(a) {
    set.seed(if (N >= 20000L) 2299999L else 22999L)
    pick <- cells[cells$arm == a, ]
    pick <- pick[sample(nrow(pick), 300L), ]
    j <- sample(50L, 300L, replace = TRUE)
    x <- r <- numeric(300L)
    for (i in seq_len(300L)) {
      d <- draw22(pick[i, ], 50L)
      x[i] <- d$x[j[i]] / d$s[j[i]]
      r[i] <- d$u / d$s[j[i]]
    }
    b <- unlist(parallel::clusterMap(cl, function(x, k, r) commitment_bf(x, 1, k, 0, r, WIDTH[2L])$other, x, pick$k, r))
    b2 <- vapply(seq_len(300L), function(i) logbf22(x[i], r[i], pick$k[i], cuts[[paste(pick$k[i], 2L)]]), 0)
    clear <- apply(abs(outer(b, log(levels22), "-")), 1L, min) >= .01
    wrong <- rowSums(outer(b, log(levels22), ">=") != outer(b2, log(levels22), ">=")) > 0
    c(wrong = sum(wrong & clear), error = max(abs(b - b2)[b > -3]))
  }, numeric(2L))
  say("3. Readings from the table that differ from commitment_bf(), of 300: arm A", gate3["wrong", "A"], ", arm F", gate3["wrong", "F"],
      gate(all(gate3["wrong", ] == 0)))
  say("   Largest error of a log Bayes factor above -3:", format(gate3["error", "A"], digits = 2), "and", format(gate3["error", "F"], digits = 2))

  say("\nRULE 1. Share of 'holds' for a number that is off by one spread (largest over the cells)")
  one <- main[abs(main$miss) == 1, ]
  one$limit <- one$holds + 2 * sqrt(one$holds * (1 - one$holds) / N)
  wide(stats::aggregate(holds ~ k + cut + arm, one, max), c("cut", "k"), "arm")
  k0 <- vapply(CUT, function(cut) {
    bad <- one$k[one$cut == cut & one$limit > .05]
    ok <- K[K > max(bad, 0)]
    if (length(ok)) min(ok) else Inf
  }, 0)
  say("k0 for the cut-offs", paste(CUT, collapse = " and "), ":", paste(k0, collapse = " and "))
  cut <- if (k0[1L] <= 10) 3 else if (k0[2L] <= 40) 10 else NA
  say("RULE 1 and 2. Cut-off:", if (is.na(cut)) "none, no 'holds'" else paste(cut, ", 'holds' from", k0[match(cut, CUT)], "sources on"))
  use <- main[main$cut == if (is.na(cut)) 3 else cut, ]

  say("\nRULE 3. 'off' for a right number, largest rate")
  right <- use[use$miss == 0, ]
  right$kind <- ifelse(right$arm == "E", right$shape, ifelse(right$arm == "F", "stated SD", "normal"))
  wide(stats::aggregate(off ~ k + kind, right, max), "k", "kind")
  top <- max(right$off[right$arm == "A"])
  say("Normal effects:", top, if (top <= .05 + 4 * sqrt(.05 * .95 / N)) "(no error of the program)" else "(ERROR)")
  say("p < .05 for a right number, largest rate")
  wide(stats::aggregate(p_low ~ k + kind, right, max), "k", "kind")

  say("\nRULE 4. The price: smallest and largest share by k (arm A)")
  A <- use[use$arm == "A", ]
  price <- function(reading, miss) {
    x <- A[A$miss == miss, ]
    r <- tapply(x[[reading]], x$k, range)
    vapply(r, function(v) sprintf("%.3f-%.3f", v[1L], v[2L]), "")
  }
  table(data.frame(k = K, right_holds = price("holds", 0), off.25_holds = price("holds", .25), off.5_holds = price("holds", .5),
                   off1_holds = price("holds", 1), off.5_off = price("off", .5), off1_off = price("off", 1), off2_off = price("off", 2)))
  say("With a stated SD (arm F), share of 'holds' for a right number, by u in spreads")
  wide(stats::aggregate(holds ~ k + u, use[use$arm == "F" & use$miss == 0, ], mean), "k", "u")
  say("The same for a number that is off by half a spread")
  wide(stats::aggregate(holds ~ k + u, use[use$arm == "F" & use$miss == .5, ], mean), "k", "u")
  say("'mixed' for a right number, and p < .05 together with support, largest share")
  wide(stats::aggregate(cbind(mixed, contradict) ~ k + arm, right, max), "k", "arm")

  say("\nRULE 5. Other widths: right number 'holds' (mean), off by one spread 'holds' (largest), right number 'off' (largest)")
  W <- all[all$cut == if (is.na(cut)) 3 else cut, ]
  W$width <- round(W$width, 2)
  wide(stats::aggregate(holds ~ k + width, W[W$miss == 0 & W$arm == "A", ], mean), "k", "width")
  wide(stats::aggregate(holds ~ k + width, W[abs(W$miss) == 1, ], max), "k", "width")
  wide(stats::aggregate(off ~ k + width, W[W$miss == 0 & W$arm != "E", ], max), "k", "width")

  all$width <- round(all$width, 4)
  utils::write.csv(all[order(all$id), ], file.path(OUT, "rates.csv"), row.names = FALSE, na = "")
  writeLines(out, file.path(OUT, "verdict.txt"))
  parallel::stopCluster(cl)
  cat("Minutes:", round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1), "\n")
}
