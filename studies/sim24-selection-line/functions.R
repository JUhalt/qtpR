# sim24-selection-line: the test and the simulated studies. protocol.md explains the words and the rules.
LINE <- qnorm(.975)   # a result is significant in the expected direction when z = estimate / SE > LINE
H <- 1                # half width of the window around the line

# x = z - LINE for z ~ N(mz, sz^2): probability, sum of x and sum of x^2 over l < x < u (not divided by the probability)
part <- function(mz, sz, l, u) {
  d <- mz - LINE; a <- (l - d) / sz; b <- (u - d) / sz; fa <- dnorm(a); fb <- dnorm(b)
  P <- ifelse(a > 0, pnorm(-a) - pnorm(-b), pnorm(b) - pnorm(a))
  aa <- if (is.finite(l)) a * fa else 0; bb <- if (is.finite(u)) b * fb else 0
  list(P = P, x = d * P + sz * (fa - fb), x2 = (d^2 + sz^2) * P + 2 * d * sz * (fa - fb) + sz^2 * (aa - bb))
}
# What the normal model expects of a result inside the window: p = share above the line, e and V = mean and variance of x,
# cv = covariance of "above" and x, eu and el = mean of x above and below the line, x2u and x2l = mean of x^2 there
model <- function(m, t2, s, h = H) {
  mz <- m / s; sz <- sqrt(1 + t2 / s^2); up <- part(mz, sz, 0, h); lo <- part(mz, sz, -h, 0)
  W <- pmax(up$P + lo$P, 1e-300); p <- up$P / W; e <- (up$x + lo$x) / W
  list(p = p, e = e, V = (up$x2 + lo$x2) / W - e^2, cv = up$x / W - p * e, eu = up$x / pmax(up$P, 1e-300), el = lo$x / pmax(lo$P, 1e-300),
       x2u = up$x2 / pmax(up$P, 1e-300), x2l = lo$x2 / pmax(lo$P, 1e-300))
}
# Weighted mean and Paule-Mandel tau^2 of each row of Y; cells without a study have S = Inf
fit_rows <- function(Y, S) {
  k <- rowSums(is.finite(S)); t <- numeric(nrow(Y)); S2 <- S^2
  for (j in 1:200) { W <- 1 / (S2 + t); m <- rowSums(W * Y) / rowSums(W); E2 <- (Y - m)^2
    up <- pmax(0, (rowSums(W * E2) - (k - 1)) / rowSums(W^2 * E2)); up[!is.finite(up)] <- 0; t <- t + up; if (max(up) < 1e-10) break }
  W <- 1 / (S2 + t); list(m = rowSums(W * Y) / rowSums(W), t2 = t)
}
# The test for many programs. Y, S: one row per relation, one column per study; g: number of the program of each row (1, 2, ...);
# src: number of the source of each study (NULL: every study has its own). Returns one row per program.
line_test <- function(Y, S, g, src = NULL, h = H) {
  f <- fit_rows(Y, S); x <- Y / S - LINE; i <- which(abs(x) < h & is.finite(S)); G <- max(g)
  r <- row(Y)[i]; gi <- g[r]; x <- x[i]; M <- model(f$m[r], f$t2[r], S[i], h)
  add <- function(v) { o <- numeric(G); a <- rowsum(v, gi); o[as.integer(rownames(a))] <- a; o }
  n <- add(rep(1, length(i))); sV <- add(M$V); b <- ifelse(n > 0, add(M$cv) / sV, 0)
  u <- ((x > 0) - M$p) - b[gi] * (x - M$e); T <- add(u); I <- add(M$p * (1 - M$p)) - b * add(M$cv); I <- pmax(I, 0)
  if (is.null(src)) sq <- add(u^2) else { key <- paste(gi, src[i]); a <- rowsum(u, key); gk <- as.integer(sub(" .*", "", rownames(a))); sq <- numeric(G); a <- rowsum(a[, 1]^2, gk); sq[as.integer(rownames(a))] <- a }
  top <- add(1 - M$p) - b * add(M$eu - M$e)                     # T if all results in the window lay above the line
  can <- I > 1e-8 & top > qnorm(.95) * sqrt(I)
  # expected result for a publication weight w, with the results in the window as given
  power <- function(w) { q <- M$p / (M$p + (1 - M$p) * w); ex <- q * M$eu + (1 - q) * M$el; d <- (q - M$p) - b[gi] * (ex - M$e)
    v <- q * ((1 - M$p) - b[gi] * (M$eu - M$e))^2 + (1 - q) * (-M$p - b[gi] * (M$el - M$e))^2 + b[gi]^2 * (q * (M$x2u - M$eu^2) + (1 - q) * (M$x2l - M$el^2)) - d^2
    ifelse(can, pnorm((add(d) - qnorm(.95) * sqrt(I)) / sqrt(pmax(add(v), 1e-12))), 0) }
  z1 <- ifelse(can, T / sqrt(pmax(I, 1e-12)), -Inf); z2 <- ifelse(can, T / sqrt(pmax(I, sq, 1e-12)), -Inf)
  data.frame(n = n, above = add(as.numeric(x > 0)), T = T, I = I, can = can, z1 = z1, z2 = z2, power.2 = power(.2), power.5 = power(.5))
}

# --- simulated studies -----------------------------------------------------------------------------------------------------------------
SD1 <- sqrt((exp(.25) - 1) * exp(.25)); MIX <- sqrt(.3 * 2.1^2 + .7 * .9^2 + .25)
two <- function(n) (ifelse(runif(n) < .3, -2.1, .9) + .5 * rnorm(n)) / MIX
SHAPE <- list(normal = rnorm, "skewed right" = function(n) (rlnorm(n, 0, .5) - exp(.125)) / SD1, "skewed left" = function(n) -(rlnorm(n, 0, .5) - exp(.125)) / SD1,
              "two groups, low" = two, "two groups, high" = function(n) -two(n), "heavy tails" = function(n) rt(n, 3) / sqrt(3))
se <- function(n) runif(n, .05, .15)
# One batch of n studies: y, s, and the chance to be published
study <- function(form, n, mu, tau, w = 1) {
  s <- se(n); pub <- rep(1, n); step <- function(y, s) ifelse(y > LINE * s, 1, w)
  if (form %in% names(SHAPE)) { y <- mu + tau * SHAPE[[form]](n) + s * rnorm(n); pub <- step(y, s) }
  else if (grepl("^small studies", form)) { r <- as.numeric(sub(".* ", "", form)); y <- mu + tau * (r * qnorm((s - .05) / .1) + sqrt(1 - r^2) * rnorm(n)) + s * rnorm(n) }
  else if (form == "planned sizes") { th <- rnorm(n, mu, tau); s <- pmin(.15, pmax(.05, abs(th) / 2.8)); y <- th + s * rnorm(n) }
  else if (form == "rounded") { y <- round(mu + tau * rnorm(n) + s * rnorm(n), 2); s <- round(s, 2) }
  else if (form == "Fisher z of r") { a <- (1 - mu^2) / tau^2 - 1; r <- 2 * rbeta(n, a * (1 + mu) / 2, a * (1 - mu) / 2) - 1; y <- atanh(pmin(r, .999)) + s * rnorm(n) }
  else if (form == "d with its own SE") { k <- pmax(8, round(2 / s^2)); d <- rt(n, 2 * k - 2, sqrt(k / 2) * rnorm(n, mu, tau)) * sqrt(2 / k); y <- d; s <- sqrt(2 / k + d^2 / (4 * k)) }
  else if (form == "whole study") { sd <- sqrt(s^2 + tau^2); e <- rnorm(n); y <- mu + sd * e; other <- mu + sd * (.8 * e + .6 * rnorm(n)); pub <- ifelse(other > LINE * s, 1, w) }
  else if (form == "two steps") { y <- mu + tau * rnorm(n) + s * rnorm(n); z <- y / s; pub <- ifelse(z > LINE, 1, ifelse(z > qnorm(.95), .306, .017)) }
  else if (form == "both directions") { y <- mu + tau * rnorm(n) + s * rnorm(n); pub <- ifelse(abs(y) > LINE * s, 1, w) }
  else if (form == "SE with errors") { y <- mu + tau * rnorm(n) + s * rnorm(n); pub <- step(y, s); s <- s * exp(.1 * rnorm(n)) }
  else if (form == "stopping") { n0 <- m <- 1 / s^2; th <- rnorm(n, mu, tau); x <- m * th + sqrt(m) * rnorm(n); on <- rep(TRUE, n)
    for (j in 1:3) { on <- on & x / sqrt(m) <= LINE; a <- n0 / 3; x <- ifelse(on, x + a * th + sqrt(a) * rnorm(n), x); m <- ifelse(on, m + a, m) }; y <- x / m; s <- 1 / sqrt(m) }
  else stop(form)
  list(y = y, s = s, pub = pub)
}
# M programs with R relations of K published studies
programs <- function(form, M, R, K, mu, tau, w = 1) { N <- M * R * K; g <- rep(seq_len(M), each = R)
  if (form %in% c("3 rows per source", "same sources")) { # sampling errors correlate .8; the true effects of a source in different relations are independent
    if (form == "same sources") { s <- se(M * K); common <- rnorm(M * K); id <- rep(seq_len(M * K), R); S <- s[id]; Y <- mu + tau * rnorm(N) + S * (sqrt(.8) * common[id] + sqrt(.2) * rnorm(N))
      a <- function(v) { q <- array(v, c(K, M, R)); matrix(aperm(q, c(3, 2, 1)), R * M, K) }; return(list(Y = a(Y), S = a(S), src = a(id), g = g)) }
    L <- ceiling(K / 3); j <- rep(seq_len(L), each = 3)[seq_len(K)]; J <- M * R * L; s <- matrix(se(J), M * R); th <- matrix(rnorm(J), M * R); common <- matrix(rnorm(J), M * R); id <- matrix(seq_len(J), M * R)
    S <- s[, j]; return(list(Y = mu + tau * th[, j] + S * (sqrt(.8) * common[, j] + sqrt(.2) * rnorm(N)), S = S, src = id[, j], g = g)) }
  y <- s <- vector("list", 0); got <- 0; size <- N
  while (got < N) { d <- study(form, size, mu, tau, w); k <- runif(size) < d$pub; y <- c(y, list(d$y[k])); s <- c(s, list(d$s[k])); got <- got + sum(k); size <- max(1000, ceiling(1.1 * (N - got) / max(mean(k), .02))) }
  list(Y = matrix(unlist(y)[seq_len(N)], M * R), S = matrix(unlist(s)[seq_len(N)], M * R), src = NULL, g = g)
}
# M programs with the relations, standard errors, means and tau of a bundled sheet
sheet_programs <- function(P, form, M, w = 1) { R <- length(P); K <- max(lengths(lapply(P, `[[`, "s"))); Y <- matrix(0, M * R, K); S <- matrix(Inf, M * R, K)
  for (j in seq_len(R)) { k <- length(P[[j]]$s); s <- matrix(P[[j]]$s, M, k, byrow = TRUE); y <- s; b <- seq_along(s)
    while (length(b)) { y[b] <- P[[j]]$m + P[[j]]$tau * SHAPE[[form]](length(b)) + s[b] * rnorm(length(b)); b <- b[y[b] <= LINE * s[b] & runif(length(b)) >= w] }
    r <- (seq_len(M) - 1) * R + j; Y[r, seq_len(k)] <- y; S[r, seq_len(k)] <- s }
  list(Y = Y, S = S, src = NULL, g = rep(seq_len(M), each = R))
}
read_sheet <- function(repo, name) { d <- utils::read.csv(file.path(repo, "inst/extdata", name), stringsAsFactors = FALSE); d <- d[d$published, ]
  lapply(split(d, d$relation), function(x) { f <- fit_rows(matrix(x$estimate, 1), matrix(x$se, 1)); list(y = x$estimate, s = x$se, m = f$m, tau = sqrt(f$t2)) }) }
