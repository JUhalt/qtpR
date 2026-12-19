# Checker's own recomputation for REV-056 (read-only on the run output; base R; one process).
# Usage: Rscript check.R > check-output.txt
x <- read.csv("C:/qtpR-sim/out-sim3/REV-056/cells.csv", stringsAsFactors = FALSE)
cat("md5", tools::md5sum("C:/qtpR-sim/out-sim3/REV-056/cells.csv"), "rows", nrow(x), "\n")
cat("unique run_hash", length(unique(x$run_hash)), "pkg_hash", unique(x$pkg_hash), "\n")
cat("max pkg_maxdiff", max(x$pkg_maxdiff), "n_bad_t", sum(x$n_bad_t), "n_warn", sum(x$n_warnings),
    "reps", unique(x$reps), "pkg_reps", unique(x$pkg_reps), "seed", unique(x$seed_base), "\n")

# long table: one row per cell x score
rows <- list()
for (sc in c("log", "crps")) {
  isnull <- x[[paste0("null_", sc)]] %in% c(TRUE, "TRUE")
  cl <- ifelse(x$n_rel == 8, "rel", "smp")
  get <- function(proc, suffix = "") {
    sa <- x[[paste0("sa_", sc, "_", proc, suffix)]]
    rs <- x[[paste0("rej_", sc, "_smp_", proc, suffix)]]
    rr <- x[[paste0("rej_", sc, "_rel_", proc, suffix)]]
    ifelse(isnull, ifelse(cl == "rel", rr, rs), sa)
  }
  getd <- function(pair, suffix = "") {
    sa <- x[[paste0("dsa_", sc, "_", pair, suffix)]]
    rs <- x[[paste0("drej_", sc, "_smp_", pair, suffix)]]
    rr <- x[[paste0("drej_", sc, "_rel_", pair, suffix)]]
    ifelse(isnull, ifelse(cl == "rel", rr, rs), sa)
  }
  d <- data.frame(cell = x$cell, J = x$n_rel, K = x$k_new, tau = x$true_tau, ua = x$u_a, ub = x$u_b,
                  ba = x$b_a, bb = x$b_b, sc = sc, cr = ifelse(isnull, "R", "S"),
                  eg = x[[paste0("eg_", sc)]], eg0 = x[[paste0("eg0_", sc)]])
  for (p in c("tau0", "dl", "true", "dle", "dlp")) { d[[p]] <- get(p); d[[paste0(p, ".se")]] <- get(p, "_mcse") }
  for (q in c("dl_tau0", "dl_true", "dle_true", "dlp_true")) { d[[q]] <- getd(q); d[[paste0(q, ".se")]] <- getd(q, "_mcse") }
  rows[[sc]] <- d
}
L <- do.call(rbind, rows)
isR <- L$cr == "R"
fail <- function(v) if_else(isR, v < .025 | v > .075, v < .95)
if_else <- function(a, b, c) ifelse(a, b, c)
for (p in c("tau0", "dl", "true", "dle", "dlp")) L[[paste0("F", p)]] <- fail(L[[p]])
L$trig <- L$Ftau0 & !L$Fdl
L$conf <- L$trig & abs(L$dl_tau0) > 3 * L$dl_tau0.se
far <- function(v, s) ifelse(isR, v < .025 - 3 * s | v > .075 + 3 * s, v < .95 - 3 * s)
inn <- function(v, s) ifelse(isR, v > .025 + 3 * s & v < .075 - 3 * s, v > .95 + 3 * s)
L$clear <- L$conf & !L$Ftrue & far(L$tau0, L$tau0.se) & inn(L$dl, L$dl.se)
P <- L[L$tau > 0, ]
cat("\nby crit x score: n, trig, conf, unconf, conf&oracle ok, clear, both, onlydl\n")
for (cr in c("S", "R")) for (sc in c("log", "crps")) {
  d <- P[P$cr == cr & P$sc == sc, ]
  cat(cr, sc, nrow(d), sum(d$trig), sum(d$conf), sum(d$trig & !d$conf), sum(d$conf & !d$Ftrue), sum(d$clear),
      sum(d$Ftau0 & d$Fdl), sum(!d$Ftau0 & d$Fdl), "\n")
}
cat("total trig", sum(P$trig), "conf", sum(P$conf), "clear", sum(P$clear), "\n")

cat("\nconfirmed, equal SDs:\n")
e <- P[P$conf & P$ua == P$ub, ]
print(e[, c("cell", "sc", "cr", "J", "K", "tau", "ba", "bb", "tau0", "tau0.se", "dl", "dl.se", "true", "clear")], row.names = FALSE)
cat("\nunconfirmed:\n")
u <- P[P$trig & !P$conf, ]
print(u[, c("cell", "sc", "cr", "J", "K", "tau", "ua", "ub", "ba", "bb", "tau0", "dl", "true", "dl_tau0", "dl_tau0.se")], row.names = FALSE, digits = 6)
cat("ratio", abs(u$dl_tau0) / u$dl_tau0.se, "\n")

cat("\nconfirmed R triggers with oracle failing, by J x K:\n")
o <- P[P$conf & P$Ftrue & P$cr == "R", ]
print(table(J = o$J, K = o$K)); print(o[, c("cell", "sc", "J", "K", "tau", "tau0", "dl", "true")], row.names = FALSE)
cat("\nconfirmed S triggers with oracle failing, by J x K:\n"); o2 <- P[P$conf & P$Ftrue & P$cr == "S", ]; print(table(J = o2$J, K = o2$K))

cat("\nmedians by crit, score, SD pair (true tau > 0): n, tau0, dl, true, confirmed\n")
P$sd <- paste0("(", P$ua, ",", P$ub, ")")
for (cr in c("S", "R")) for (sc in c("log", "crps")) for (s in sort(unique(P$sd))) {
  d <- P[P$cr == cr & P$sc == sc & P$sd == s, ]
  if (nrow(d)) cat(sprintf("%s %-4s %-11s n=%3d %.4f %.4f %.4f conf=%d\n", cr, sc, s, nrow(d), median(d$tau0), median(d$dl), median(d$true), sum(d$conf)))
}
cat("\nwrong expected sign, S comparisons, tau > 0: medians tau0 dl true\n")
for (sc in c("log", "crps")) {
  d <- P[P$cr == "S" & P$sc == sc & sign(P$eg0) != sign(P$eg), ]
  cat(sc, nrow(d), sprintf("%.4f %.4f %.4f", median(d$tau0), median(d$dl), median(d$true)), "\n")
}

cat("\nshortfalls (all cells): arm S Rhigh Rlow clear; J1 J8; tau 0 .1 .2\n")
for (a in c("dlp", "dl", "dle")) {
  sh <- L[[paste0("F", a)]] & !L$Ftrue & abs(L[[paste0(a, "_true")]]) > 3 * L[[paste0(a, "_true.se")]]
  S <- sh & !isR; Rh <- sh & isR & L[[a]] > .075; Rl <- sh & isR & L[[a]] < .025
  cnt <- S | Rh
  clr <- cnt & far(L[[a]], L[[paste0(a, ".se")]]) & inn(L$true, L$true.se)
  cat(a, sum(S), sum(Rh), sum(Rl), sum(clr), ";", sum(cnt & L$J == 1), sum(cnt & L$J == 8), ";",
      sum(cnt & L$tau == 0), sum(cnt & L$tau == .1), sum(cnt & L$tau == .2), "\n")
}

cat("\nmean DL estimates over cells, by J and true tau\n")
for (v in c("dl_tau_mean", "dlp_tau_mean", "dle_tau_mean")) { cat(v, "\n"); print(round(tapply(x[[v]], list(J = x$n_rel, tau = x$true_tau), mean), 4)) }
cat("dl_tau_mean over all cells by tau:"); print(round(tapply(x$dl_tau_mean, x$true_tau, mean), 4))

# mirror: (.1,0) cell (ba, bb) <-> (0,.1) cell with (bb, ba) or (-bb, -ba)
A <- x[x$u_a == .1 & x$u_b == 0, ]; B <- x[x$u_a == 0 & x$u_b == .1, ]
kB <- paste(B$n_rel, B$k_new, B$true_tau, round(B$b_a, 6), round(B$b_b, 6))
m1 <- match(paste(A$n_rel, A$k_new, A$true_tau, round(A$b_b, 6), round(A$b_a, 6)), kB)
m2 <- match(paste(A$n_rel, A$k_new, A$true_tau, round(-A$b_b, 6), round(-A$b_a, 6)), kB)
m <- ifelse(is.na(m1), m2, m1)
cat("\nmirror pairs", nrow(A), "unmatched", sum(is.na(m)), "\n")
zs <- c()
for (sc in c("log", "crps")) {
  isn <- A[[paste0("null_", sc)]] %in% c(TRUE, "TRUE")
  for (p in c("tau0", "dl", "true", "dle", "dlp")) {
    v <- function(D, suf) ifelse(isn, ifelse(D$n_rel == 8, D[[paste0("rej_", sc, "_rel_", p, suf)]], D[[paste0("rej_", sc, "_smp_", p, suf)]]), D[[paste0("sa_", sc, "_", p, suf)]])
    Bm <- B[m, ]
    dif <- abs(v(A, "") - v(Bm, "")); se <- sqrt(v(A, "_mcse")^2 + v(Bm, "_mcse")^2)
    z <- ifelse(dif == 0, 0, dif / se)
    if (p == "dlp") z <- z[A$n_rel == 8]
    zs <- c(zs, z)
  }
}
cat("mirror comparisons", length(zs), "max", round(max(zs), 3), "above 3:", sum(zs > 3), "\n")

tm <- read.csv("C:/qtpR-sim/out-sim3/REV-056/timing.csv")
cat("timing rows", nrow(tm), "sum seconds", sum(tm$seconds), "core-hours", round(sum(tm$seconds) / 3600, 2), "score", sum(tm$score), "\n")
