# sim24-selection-line: false findings and power by calculation, for records so large that the estimated mean and tau are at their limits.
# Run in this folder: Rscript --vanilla calculate.R TAU > part, with TAU .1, .25 or .4. No random numbers.
source("functions.R"); options(width = 200)
# --- large records: every study type j has share q, true effect theta, standard error s
limit_fit <- function(q, E0, E1, E2, s) { # E0, E1, E2: share published, and sums of y and y^2 over published results
  f <- function(t) { w <- q / (s^2 + t); m <- sum(w * E1) / sum(w * E0); c(m, sum(w * (E2 - 2 * m * E1 + m^2 * E0)) - sum(q * E0)) }
  if (f(0)[2] <= 0) return(c(f(0)[1], 0)); t <- uniroot(function(t) f(t)[2], c(0, 4), tol = 1e-12)$root; c(f(t)[1], t) }
prepare <- function(node, w = 1) { q <- node$q; s <- node$s; k <- length(q); mz <- node$theta / s; one <- rep(1, k)
  hi <- part(mz, one, 0, Inf); lo <- part(mz, one, -Inf, 0); y1 <- function(a) s * (a$x + LINE * a$P); y2 <- function(a) s^2 * (a$x2 + 2 * LINE * a$x + LINE^2 * a$P)
  E0 <- hi$P + w * lo$P; A <- sum(q * E0); f <- limit_fit(q / A, E0, y1(hi) + w * y1(lo), y2(hi) + w * y2(lo), s); list(q = q / A, s = s, mz = mz, one = one, w = w, m = f[1], t2 = f[2]) }
large <- function(P, h, n, z0 = 1.645) { q <- P$q; M <- model(P$m, P$t2, P$s, h); up <- part(P$mz, P$one, 0, h); dn <- lapply(part(P$mz, P$one, -h, 0), `*`, P$w)
  W <- up$P + dn$P; X <- up$x + dn$x; X2 <- up$x2 + dn$x2; b <- sum(q * W * M$cv) / sum(q * W * M$V)
  ET <- sum(q * (up$P - M$p * W - b * (X - M$e * W))); I <- sum(q * W * M$p * (1 - M$p)) - b * sum(q * W * M$cv)
  # mean square of (S - p) - b (x - e) inside the window
  sq <- sum(q * (up$P * (1 - 2 * M$p) + M$p^2 * W - 2 * b * (up$x - M$e * up$P - M$p * (X - M$e * W)) + b^2 * (X2 - 2 * M$e * X + M$e^2 * W)))
  cbind(rate = pnorm((sqrt(n) * ET - z0 * sqrt(I)) / sqrt(sq - ET^2)), window = n * sum(q * W)) }
# --- study types
qmix <- function(p) { g <- seq(-6, 5, length.out = 4001); approx(.3 * pnorm(g, -2.1, .5) + .7 * pnorm(g, .9, .5), g, p, rule = 2, ties = "ordered")$y / MIX }
U <- (seq_len(300) - .5) / 300; SEs <- .05 + .1 * (seq_len(16) - .5) / 16
shape <- list(normal = qnorm(U), "skewed right" = (qlnorm(U, 0, .5) - exp(.125)) / SD1, "skewed left" = -(qlnorm(U, 0, .5) - exp(.125)) / SD1, "two groups, low" = qmix(U), "two groups, high" = -qmix(U), "heavy tails" = qt(U, 3) / sqrt(3))
nodes <- function(form, mu, tau, se = SEs) { if (form %in% names(shape)) { g <- expand.grid(u = shape[[form]], s = se); return(list(q = rep(1 / nrow(g), nrow(g)), theta = mu + tau * g$u, s = g$s)) }
  if (grepl("^small studies", form)) { r <- as.numeric(sub(".* ", "", form)); g <- expand.grid(u = qnorm(U), i = seq_along(se)); k <- qnorm((rank(se, ties.method = "average") - .5) / length(se))[g$i]
    return(list(q = rep(1 / nrow(g), nrow(g)), theta = mu + tau * (r * k + sqrt(1 - r^2) * g$u), s = se[g$i])) }
  if (form == "planned sizes") { u <- qnorm((seq_len(4000) - .5) / 4000); th <- mu + tau * u; return(list(q = rep(1 / 4000, 4000), theta = th, s = pmin(.15, pmax(.05, abs(th) / 2.8)))) }
  stop(form) }

tau <- as.numeric(commandArgs(TRUE)[1]); HS <- c(.75, 1, 1.25, 1.5, 1.75, 1.95); MU <- c(0, .1, .2, .3, .4, .5); N <- c(120, 240, 300, 600); out <- NULL
forms <- c("normal", "skewed right", "skewed left", "two groups, low", "two groups, high", "heavy tails", "small studies 0.3", "small studies 0.6", "planned sizes")
for (form in forms) for (mu in MU) for (w in if (form == "normal") c(1, .5, .2) else 1) { P <- prepare(nodes(form, mu, tau), w)
  for (h in HS) { r <- large(P, h, N); out <- rbind(out, data.frame(form, tau, mean = mu, w, h, studies = N, finding = round(r[, "rate"], 4), in_window = round(r[, "window"], 1))) } }
utils::write.csv(out, stdout(), row.names = FALSE)
