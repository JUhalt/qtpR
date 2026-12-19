# REV-056: recompute the deciding numbers of the verdict log from cells.csv.
# Read-only on the run's output. Base R only, single process.
# Usage: Rscript recompute.R > recompute-output.txt
# The definitions follow protocol.md, sections 7.2 to 7.7 and 8 (written out here independently of verdict.R's code).

f <- "C:/qtpR-sim/out-sim3/REV-056/cells.csv"
cat("cells.csv md5:", unname(tools::md5sum(f)), "\n")
x <- utils::read.csv(f, stringsAsFactors = FALSE)
x <- x[order(x$cell), ]
cat("rows:", nrow(x), " cells 1..2484:", identical(as.integer(x$cell), 1:2484), "\n")
cat("reps all 4000:", all(x$reps == 4000), " seed_base all 5602026:", all(x$seed_base == 5602026),
    " pkg_reps all 5:", all(x$pkg_reps == 5), "\n")
cat("distinct run_hash:", length(unique(x$run_hash)), unique(x$run_hash), "\n")
cat("distinct pkg_hash:", length(unique(x$pkg_hash)), unique(x$pkg_hash), "\n")
cat("max pkg_maxdiff:", format(max(x$pkg_maxdiff), digits = 3), " sum n_bad_t:", sum(x$n_bad_t),
    " sum n_warnings:", sum(x$n_warnings), "\n")
cat("cells with true tau > 0:", sum(x$true_tau > 0), "\n\n")

procs <- c("tau0", "dl", "true", "dle", "dlp")
build <- function(x, primary = TRUE) {
  cl <- if (primary) ifelse(x$primary_cluster == "relation", "rel", "smp") else rep("smp", nrow(x))
  out <- NULL
  for (m in c("log", "crps")) {
    nul <- as.logical(x[[paste0("null_", m)]])
    pick <- function(stem_rej, stem_sa, suf) {
      r_smp <- x[[paste0(stem_rej, m, "_smp_", suf)]]
      r_rel <- x[[paste0(stem_rej, m, "_rel_", suf)]]
      r <- ifelse(cl == "rel", r_rel, r_smp)
      ifelse(nul, r, x[[paste0(stem_sa, m, "_", suf)]])
    }
    d <- data.frame(cell = x$cell, J = x$n_rel, K = x$k_new, tau = x$true_tau, u_a = x$u_a, u_b = x$u_b,
                    b_a = x$b_a, b_b = x$b_b, score = m, crit = ifelse(nul, "R", "S"),
                    eg = x[[paste0("eg_", m)]], eg0 = x[[paste0("eg0_", m)]], stringsAsFactors = FALSE)
    for (p in procs) {
      d[[p]] <- pick("rej_", "sa_", p)
      d[[paste0(p, "_se")]] <- pick("rej_", "sa_", paste0(p, "_mcse"))
    }
    for (pr in c("dl_tau0", "dl_true", "dle_true", "dlp_true")) {
      d[[paste0("d_", pr)]] <- pick("drej_", "dsa_", pr)
      d[[paste0("d_", pr, "_se")]] <- pick("drej_", "dsa_", paste0(pr, "_mcse"))
    }
    out <- rbind(out, d)
  }
  R <- out$crit == "R"
  fails <- function(v) ifelse(R, v < .025 | v > .075, v < .95)
  beyond <- function(v, s) ifelse(R, v < .025 - 3 * s | v > .075 + 3 * s, v < .95 - 3 * s)
  inside <- function(v, s) ifelse(R, v > .025 + 3 * s & v < .075 - 3 * s, v > .95 + 3 * s)
  for (p in procs) out[[paste0("f_", p)]] <- fails(out[[p]])
  out$trig <- out$f_tau0 & !out$f_dl
  out$conf <- out$trig & abs(out$d_dl_tau0) > 3 * out$d_dl_tau0_se
  out$clear <- out$conf & !out$f_true & beyond(out$tau0, out$tau0_se) & inside(out$dl, out$dl_se)
  for (a in c("dlp", "dl", "dle")) {
    sh <- out[[paste0("f_", a)]] & !out$f_true & abs(out[[paste0("d_", a, "_true")]]) > 3 * out[[paste0("d_", a, "_true_se")]]
    kind <- ifelse(!sh, "", ifelse(!R, "S", ifelse(out[[a]] > .075, "R high", "R low")))
    out[[paste0("sh_", a)]] <- kind
    out[[paste0("shclear_", a)]] <- kind %in% c("S", "R high") & beyond(out[[a]], out[[paste0(a, "_se")]]) & inside(out$true, out$true_se)
  }
  out
}
C <- build(x)
P <- C[C$tau > 0, ]
cat("Comparisons with true tau > 0:", nrow(P), " S:", sum(P$crit == "S"), " R:", sum(P$crit == "R"), "\n")
cat("Gate 3 (tau = 0 cells: tau0 identical to true):", identical(C$tau0[C$tau == 0], C$true[C$tau == 0]), "\n\n")

cat("Per criterion and score (true tau > 0):\n")
for (cr in c("S", "R")) for (m in c("log", "crps")) {
  d <- P[P$crit == cr & P$score == m, ]
  cat(sprintf("  %s %-4s n=%4d | fail tau0 %4d dl %4d true %4d | trig %4d conf %4d unconf %d | both %4d | only dl %4d | conf&oracle ok %4d | clear %4d\n",
              cr, m, nrow(d), sum(d$f_tau0), sum(d$f_dl), sum(d$f_true), sum(d$trig), sum(d$conf), sum(d$trig & !d$conf),
              sum(d$f_tau0 & d$f_dl), sum(!d$f_tau0 & d$f_dl), sum(d$conf & !d$f_true), sum(d$clear)))
}
cat(sprintf("\nTotals: triggers (point estimates) %d; confirmed %d (S %d, R %d); unconfirmed %d\n",
            sum(P$trig), sum(P$conf), sum(P$conf & P$crit == "S"), sum(P$conf & P$crit == "R"), sum(P$trig & !P$conf)))
cat(sprintf("Confirmed with oracle passing: %d (S %d, R %d); clear with oracle passing: %d (S %d, R %d)\n",
            sum(P$conf & !P$f_true), sum(P$conf & !P$f_true & P$crit == "S"), sum(P$conf & !P$f_true & P$crit == "R"),
            sum(P$clear), sum(P$clear & P$crit == "S"), sum(P$clear & P$crit == "R")))
eq <- P$u_a == P$u_b
cat(sprintf("Equal SDs: %d comparisons, %d confirmed, %d clear. Unequal: %d comparisons, %d confirmed, %d clear\n",
            sum(eq), sum(P$conf & eq), sum(P$clear & eq), sum(!eq), sum(P$conf & !eq), sum(P$clear & !eq)))
s <- abs(P$d_dl_tau0[P$conf])
cat(sprintf("Size of confirmed differences: min %.4f median %.4f max %.4f\n", min(s), median(s), max(s)))
cat("Confirmed by J:"); print(table(P$J[P$conf]))
cat("Confirmed by score:"); print(table(P$score[P$conf]))

cat("\nThe unconfirmed trigger(s):\n")
u <- P[P$trig & !P$conf, c("cell", "score", "crit", "J", "K", "tau", "u_a", "u_b", "b_a", "b_b", "tau0", "tau0_se", "dl", "dl_se", "true", "d_dl_tau0", "d_dl_tau0_se")]
u$ratio <- abs(u$d_dl_tau0) / u$d_dl_tau0_se
print(u, row.names = FALSE, digits = 4)

cat("\nThe confirmed triggers with equal stated SDs:\n")
e <- P[P$conf & eq, c("cell", "score", "crit", "J", "K", "tau", "u_a", "u_b", "b_a", "b_b", "tau0", "tau0_se", "dl", "dl_se", "true", "d_dl_tau0", "d_dl_tau0_se", "clear")]
print(e, row.names = FALSE, digits = 4)

cat("\nKey rates, true tau > 0 (S: sign agreement; R: rejection rate of the primary test), by stated SDs:\n")
P$sd <- sprintf("(%g, %g)", P$u_a, P$u_b)
for (cr in c("S", "R")) for (m in c("log", "crps")) for (sd in unique(P$sd)) {
  d <- P[P$crit == cr & P$score == m & P$sd == sd, ]
  if (!nrow(d)) next
  cat(sprintf("  %s %-4s %-12s n=%3d | median tau0 %.4f dl %.4f true %.4f | min tau0 %.4f | max tau0 %.4f | fail tau0 %3d dl %3d true %3d | confirmed %3d\n",
              cr, m, sd, nrow(d), median(d$tau0), median(d$dl), median(d$true), min(d$tau0), max(d$tau0),
              sum(d$f_tau0), sum(d$f_dl), sum(d$f_true), sum(d$conf)))
}

cat("\nWrong expected sign under tau = 0 (S comparisons, true tau > 0): sign agreement of each procedure\n")
for (m in c("log", "crps")) {
  d <- P[P$crit == "S" & P$score == m & sign(P$eg0) != sign(P$eg), ]
  cat(sprintf("  %-4s n=%3d | tau0: median %.4f max %.4f | dl: median %.4f min %.4f | true: median %.4f min %.4f | confirmed %d\n",
              m, nrow(d), median(d$tau0), max(d$tau0), median(d$dl), min(d$dl), median(d$true), min(d$true), sum(d$conf)))
}

cat("\nSection 8 shortfalls, all 2,484 cells, both scores (S, R high, R low, clear S+R high):\n")
for (a in c("dlp", "dl", "dle")) {
  k <- C[[paste0("sh_", a)]]
  cat(sprintf("  %-4s S %4d  R high %4d  R low %4d  clear %4d  | S+R high by J: J1 %d J8 %d | by true tau: 0 %d, .1 %d, .2 %d\n", a,
              sum(k == "S"), sum(k == "R high"), sum(k == "R low"), sum(C[[paste0("shclear_", a)]]),
              sum(k %in% c("S", "R high") & C$J == 1), sum(k %in% c("S", "R high") & C$J == 8),
              sum(k %in% c("S", "R high") & C$tau == 0), sum(k %in% c("S", "R high") & C$tau == .1), sum(k %in% c("S", "R high") & C$tau == .2)))
}

S <- build(x, primary = FALSE); S1 <- S[S$tau > 0 & S$J == 8, ]
cat(sprintf("\nSample-clustered test at J = 8: %d triggers, %d confirmed (R: %d and %d)\n",
            sum(S1$trig), sum(S1$conf), sum(S1$trig & S1$crit == "R"), sum(S1$conf & S1$crit == "R")))
od <- !P$f_tau0 & P$f_dl
cat(sprintf("Only dl fails: %d (oracle fails too: %d); of sign agreement %d, median |eg0/eg| %.1f\n",
            sum(od), sum(od & P$f_true), sum(od & P$crit == "S"), median(abs(P$eg0[od & P$crit == "S"] / P$eg[od & P$crit == "S"]))))
cat(sprintf("Both fail: %d (oracle fails too: %d)\n", sum(P$f_tau0 & P$f_dl), sum(P$f_tau0 & P$f_dl & P$f_true)))
nn <- function(m) !as.logical(x[[paste0("null_", m)]]) & x$true_tau > 0
cat(sprintf("Wrong expected sign (exact): log %d, crps %d of %d\n",
            sum(sign(x$eg0_log) != sign(x$eg_log) & nn("log")), sum(sign(x$eg0_crps) != sign(x$eg_crps) & nn("crps")), sum(nn("log"))))

# gate 4, mirror pairs: (.1, 0) cell against its (0, .1) mirror with commitments exchanged
key <- function(d, ba, bb) paste(d$J, d$K, d$tau, sprintf("%.9f", ba + 0), sprintf("%.9f", bb + 0), d$score)
mi <- C[C$u_a == .1 & C$u_b == 0, ]; ta <- C[C$u_a == 0 & C$u_b == .1, ]
fl <- mi$b_b < 0 | (mi$b_b == 0 & mi$b_a < 0)
j <- match(key(mi, ifelse(fl, -mi$b_b, mi$b_b), ifelse(fl, -mi$b_a, mi$b_a)), key(ta, ta$b_a, ta$b_b))
z <- NULL
for (p in procs) {
  use <- if (p == "dlp") mi$J > 1 else rep(TRUE, nrow(mi))
  dif <- abs(mi[[p]] - ta[[p]][j]); se <- sqrt(mi[[paste0(p, "_se")]]^2 + ta[[paste0(p, "_se")]][j]^2)
  z <- c(z, ifelse(dif == 0, 0, dif / se)[use])
}
cat(sprintf("\nMirror check: %d comparisons, unmatched %d, largest %.2f combined MC SEs, above 3: %d\n", length(z), sum(is.na(j)), max(z), sum(z > 3)))

tm <- utils::read.csv("C:/qtpR-sim/out-sim3/REV-056/timing.csv")
cat(sprintf("timing.csv: %d cells, sum of seconds %.1f (= %.2f core-hours)\n", nrow(tm), sum(tm$seconds), sum(tm$seconds) / 3600))
cat("dl_tau_mean by true tau (mean over cells):\n"); print(tapply(x$dl_tau_mean, x$true_tau, mean))
cat("dlp_tau_mean by true tau, J = 8 (mean over cells):\n"); print(tapply(x$dlp_tau_mean[x$n_rel == 8], x$true_tau[x$n_rel == 8], mean))
