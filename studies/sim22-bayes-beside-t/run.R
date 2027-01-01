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

# The functions of the package and of sim18 (SE patterns and shapes)
set_up <- function(root) {
  assign("SIM18_FUNCTIONS_ONLY", TRUE, envir = globalenv())
  sys.source(file.path(root, "studies/sim18-direct-test/run.R"), envir = globalenv())
  sys.source(file.path(root, "R/bayes.R"), envir = globalenv())
}

# For one k and one ratio r = u / s: the distance |m - delta| / s at which the
# Bayes factor crosses each level (3, 10, 1/3, 1/10), for every width. It falls
# with the distance. It is computed at 30 distances and read off a monotone
# curve through them. NA: not even a perfect hit reaches the level.
levels22 <- c(CUT, 1 / CUT)
cuts22 <- function(k, r) {
  lb <- function(x) commitment_bf(x, 1, k, 0, r, WIDTH)$other
  hi <- 3 * sqrt(r^2 + 1 / k) + .5
  while (max(lb(hi)) > log(min(levels22))) hi <- 1.5 * hi
  x <- hi * seq(0, 1, length.out = 30L)^1.5
  y <- vapply(x, lb, numeric(length(WIDTH)))
  out <- t(vapply(seq_along(WIDTH), function(w) {
    f <- stats::splinefun(x, y[w, ], method = "monoH.FC")
    c(y[w, 1L], vapply(log(levels22), function(l) if (y[w, 1L] < l) NA_real_ else
      stats::uniroot(function(z) f(z) - l, c(0, hi), tol = 1e-8)$root, 0))
  }, numeric(5L)))
  data.frame(k = k, r = r, w = seq_along(WIDTH), top = out[, 1L], out[, -1L])
}
# Is the log Bayes factor of each program at least (or at most) the level?
side22 <- function(x, ratio, cuts, level) {
  j <- match(level, levels22)
  if (all(ratio == 0)) edge <- rep(cuts$x[1L, j], length(x)) else {
    at <- log(pmax(ratio, RATIO[2L]))
    y <- cuts$x[-1L, j]
    top <- stats::approx(log(RATIO[-1L]), cuts$top[-1L], at, rule = 2)$y
    # the square of the distance is nearly linear, also where it reaches 0
    edge <- sqrt(pmax(stats::approx(log(RATIO[-1L]), ifelse(is.na(y), 0, y^2), at, rule = 2)$y, 0))
    edge[top < log(level)] <- NA
  }
  list(above = !is.na(edge) & x <= edge, below = is.na(edge) | x >= edge)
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
  out <- NULL
  for (w in seq_along(WIDTH)) for (cut in CUT) {
    table <- cuts[[paste(c$k, w)]]
    yes <- side22(d$x / d$s, d$u / d$s, table, cut)$above
    no <- side22(d$x / d$s, d$u / d$s, table, 1 / cut)$below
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
  edges <- do.call(rbind, parallel::clusterMap(cl, cuts22, grid$k, grid$r, .scheduling = "dynamic"))
  cuts <- lapply(split(edges, paste(edges$k, edges$w)), function(x) {
    x <- x[order(x$r), ]
    list(x = unname(as.matrix(x[, -(1:4)])), top = x$top)
  })
  say0 <- round(as.numeric(difftime(Sys.time(), started, units = "secs")))
  cat("Cut-offs ready after", say0, "seconds\n")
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
    edge <- cuts[[paste(r$k, match(r$width, WIDTH))]]$x[1L, ] * sqrt(r$k)
    names(edge) <- levels22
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
  set.seed(if (N >= 20000L) 2299999L else 22999L)
  differ <- vapply(c("A", "F"), function(a) {
    pick <- cells[cells$arm == a, ]
    pick <- pick[sample(nrow(pick), 300L, replace = TRUE), ]
    bad <- vapply(seq_len(300L), function(i) {
      c <- pick[i, ]
      d <- draw22(c, 50L)
      j <- sample(50L, 1L)
      x <- d$x[j] / d$s[j]
      r <- d$u / d$s[j]
      b <- commitment_bf(x, 1, c$k, 0, r, WIDTH[2L])$other
      if (min(abs(b - log(levels22))) < .01) return(FALSE)
      tab <- cuts[[paste(c$k, 2L)]]
      any(vapply(CUT, function(cut) side22(x, r, tab, cut)$above != (b >= log(cut)) ||
                   side22(x, r, tab, 1 / cut)$below != (b <= -log(cut)), NA))
    }, NA)
    sum(bad)
  }, 0)
  say("3. Readings from the table of cut-offs that differ from commitment_bf(), of 300: arm A", differ[["A"]], ", arm F", differ[["F"]],
      gate(all(differ == 0)))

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
