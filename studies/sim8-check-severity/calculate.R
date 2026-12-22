# sim8-check-severity: the figures that need no simulated programs (protocol.md, section 3.2).
# Usage, from the repository root: Rscript studies/sim8-check-severity/calculate.R   (about a minute)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
code <- readLines("studies/sim8-check-severity/run.R")
mode <- "check"; SHEET <- "inst/extdata/tpb.csv"
eval(parse(text = code[grep("^MU <- ", code):(grep("^# ---- one program", code) - 1L)]))     # the layouts of run.R
q <- stats::qnorm(.975)

cat("1. Level of the PIT rules when every source has one row, known tau (M = 2000 simulated samples)\n")
p <- seq_len(2001L) / 2001                      # the p-value is uniform on these values
cat(sprintf("   p < .05: %.5f    twice p < .05: %.5f\n", mean(p < .05), mean(2 * p < .05)))

cat("2. Share of later results inside the 95% interval, known tau\n")
cat(sprintf("   commitment off by one predictive SD: %.3f\n", stats::pnorm(q - 1) - stats::pnorm(-q - 1)))
cat(sprintf("   stated SD .8 of the true one:        %.3f\n", 2 * stats::pnorm(.8 * q) - 1))
cat(sprintf("   t(3) errors of the same variance:    %.3f\n", 2 * stats::pt(q * sqrt(3), 3) - 1))

cat("3. tails: chance that the low tail of the commitments alone is past its cut-off, exact tau\n")
# The number of rows below the limit: Poisson-binomial given each commitment's error, integrated
# over that error, and convolved over the relations.
low_tail <- function(r, g) {
  node <- seq(-8, 8, length.out = 401L); w <- stats::dnorm(node); w <- w / sum(w); out <- 1
  for (k in unique(g)) {
    rr <- r[g == k]; m <- length(rr); P <- cbind(1, matrix(0, length(node), m))
    for (j in seq_len(m)) {
      a <- stats::pnorm((-q + rr[j] * node) / sqrt(1 - rr[j]^2))
      P <- P * (1 - a) + cbind(0, P[, seq_len(m)]) * a
    }
    d <- colSums(P * w); new <- numeric(length(out) + m)
    for (x in seq_along(d)) { at <- x:(x + length(out) - 1L); new[at] <- new[at] + d[x] * out }
    out <- new
  }
  out
}
for (l in layouts$layout) {
  L <- make_layout(layouts[layouts$layout == l, ]); s <- L$scored; n <- length(s)
  D <- low_tail(sqrt(L$sd[s]^2 - L$own[s]^2) / L$sd[s], L$rel[s]); stopifnot(abs(sum(D) - 1) < 1e-9)
  from <- max(5L, floor(.05 * n + 1e-9) + 1L)
  cat(sprintf("   %-16s %3d rows, past from %2d on: %.3f\n", l, n, from, sum(D[(from + 1L):(n + 1L)])))
}

cat("4. pit_reference: power of one draw against t(3) errors of the same variance\n")
set.seed(1)
ad <- function(Z) apply(Z, 2L, chk_ad_stat); N <- 20000L; n <- 47L     # the TPB layout has 47 sources
a <- chk_ad_p(ad(matrix(stats::rt(n * N, 3) / sqrt(3), n))); pw <- mean(a < .05)
cat(sprintf("   %d sources: %.3f (Monte Carlo SE %.3f), so the median rule finds it in at most %.2f\n", n, pw, sqrt(pw * (1 - pw) / N), 2 * pw))

cat("5. The asymptotic p-value, used where no two rows share a forecast's error: P(p <= .025) for normal rows\n")
for (n in c(4L, 48L)) {
  a <- mean(chk_ad_p(chk_pit_cols(matrix(stats::rnorm(n * 1e5L), n))$ad) <= .025)
  cat(sprintf("   %d sources: %.4f (Monte Carlo SE %.4f)\n", n, a, sqrt(a * (1 - a) / 1e5)))
}

cat("6. Chance that a rule with this true rate is resolved at or below .05 (3,000 and 500 programs)\n")
ok <- function(x, n) x / n + 2 * sqrt(x / n * (1 - x / n) / n) <= .05
for (n in c(3000L, 500L)) {
  most <- max(which(ok(0:n, n))) - 1L; rate <- c(.02, .025, .03, .035, .04, .045, .05)
  cat(sprintf("   n = %d: at most %d programs (%.4f). One layout: %s. All 18: %s\n", n, most, most / n,
              paste(sprintf("%.3f at %.3f", stats::pbinom(most, n, rate), rate), collapse = ", "),
              paste(sprintf("%.3f at %.3f", stats::pbinom(most, n, rate)^18, rate), collapse = ", ")))
}
