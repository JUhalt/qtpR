# Should the running reference use a robust average, which single odd studies
# move less? See README.md. From the top folder of the repository:
#   Rscript --vanilla studies/robust-reference/run.R [programs per cell] [part ...]
# Parts: exact, example, programs (default: all)
a <- commandArgs(TRUE)
P <- if (length(a) && grepl("^[0-9]+$", a[1])) as.integer(a[1]) else 1000L
part <- setdiff(a, as.character(P))
if (!length(part)) part <- c("exact", "example", "programs")
OUT <- "studies/robust-reference"
options(width = 170)
suppressMessages(pkgload::load_all(".", quiet = TRUE))
save_csv <- function(x, file) {
  num <- vapply(x, is.numeric, logical(1))
  x[num] <- lapply(x[num], round, 4)
  utils::write.csv(x, file.path(OUT, file), row.names = FALSE, na = "")
  print(x, row.names = FALSE)
}
# CRPS of a normal forecast with SD 1 for a result at distance z
unit_crps <- function(z) z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi)

# Huber's mean of the columns of y with known variances v. Studies further than
# 1.345 of their SDs from it count less
huber <- function(y, v) {
  m <- apply(y, 2, stats::median)
  for (i in 1:40) {
    w <- pmin(1, 1.345 * sqrt(v) / pmax(abs(y - rep(m, each = nrow(y))), 1e-9)) / v
    m <- colSums(w * y) / colSums(w)
  }
  m
}

# --- exact: proofs B and C in numbers ---------------------------------------
if ("exact" %in% part) {
  cat("\nAn odd first study D predictive SDs away: harm to the reference (log score, equal SEs, known tau)\n")
  save_csv(do.call(rbind, lapply(c(10, 20), function(n) {
    k <- seq_len(n - 1)
    harm <- 1 / (2 * k * (k + 1)) # in units of D^2
    data.frame(studies = n, total = sum(harm), formula = (1 - 1 / n) / 2, share.of.first.two.rows = sum(harm[1:2]) / sum(harm))
  })), "first-study.csv")
}

# --- example: inequality aversion in games (vignette two-theories) -----------
if ("example" %in% part) {
  b <- utils::read.csv(system.file("extdata", "inequality-beta.csv", package = "qtpR"))
  g <- b[b$setting == "games", ]
  skill <- function(d, value, stated.in, how = "ordinary", odd = NULL) {
    d <- transform(d, relation = "games", delta = value, delta_se = 0, anchor_type = "theory_derived", anchor_year = stated.in)
    if (how == "left out") d <- d[d$source_id != odd, ]
    r <- suppressWarnings(qtp(d, commitment = "provided"))$rows
    if (how == "Huber") {
      for (i in which(r$included & !is.na(r$skill_crps))) {
        e <- r[r$year < r$year[i], ]
        m <- huber(matrix(e$estimate), matrix(e$se^2 + r$tau[i]^2))
        r$skill_crps[i] <- qtp_accuracy(m, r$ref_delta_se[i], r$estimate[i], r$se[i], tau = r$tau[i])$crps - r$crps[i]
      }
    }
    r <- r[r$included & !is.na(r$skill_crps), ]
    if (how == "scores dropped") r <- r[r$source_id != odd, ]
    mean(r$skill_crps)
  }
  cat("\nCRPS skill of a stated number in games, with and without the odd article of 2008\n")
  save_csv(do.call(rbind, lapply(list(list(.315, 1999, FALSE), list(.24, 2004, FALSE), list(.24, 2004, TRUE)), function(s) {
    d <- if (s[[3]]) g else g[g$year > s[[2]], ]
    odd <- d$source_id[which.max(d$estimate)]
    v <- vapply(c("ordinary", "scores dropped", "left out", "Huber"), function(h) skill(d, s[[1]], s[[2]], h, odd), 0)
    data.frame(number = s[[1]], older.studies = if (s[[3]]) "kept" else "left out by the plan", odd.article = odd, t(v), check.names = FALSE)
  })), "example.csv")
}

# --- programs ------------------------------------------------------------------
# K relations of n studies, SEs from .05 to .15, tau estimated by DerSimonian-Laird from all rows (the default)
dl <- function(y, v, u) {
  w <- u / v
  W <- colSums(w)
  Q <- colSums(w * (y - rep(colSums(w * y) / W, each = nrow(y)))^2)
  pmax(0, (Q - colSums(u) + 1) / (W - colSums(w^2) / W))
}
# Sums of the CRPS skill per relation for each number in B; u = 0 leaves a study out of everything
skills <- function(y, v, u, B, robust = FALSE) {
  V <- v + rep(dl(y, v, u), each = nrow(y))
  w <- u / V
  out <- lapply(B, function(b) matrix(0, 3, ncol(y)))
  for (i in 2:nrow(y)) {
    e <- seq_len(i - 1)
    W <- colSums(w[e, , drop = FALSE])
    ok <- W > 0 & u[i, ] > 0
    m <- if (robust) huber(y[e, , drop = FALSE], V[e, , drop = FALSE]) else colSums((w * y)[e, , drop = FALSE]) / W
    sd <- sqrt(V[i, ] + 1 / W)
    ref <- sd * unit_crps((y[i, ] - m) / sd)
    for (b in seq_along(B)) {
      s <- ref - sqrt(V[i, ]) * unit_crps((y[i, ] - B[b]) / sqrt(V[i, ]))
      s[!ok] <- 0
      out[[b]] <- out[[b]] + rbind(ok, s, s^2)
    }
  }
  out
}
# Mean skill of a program, and is its 95% interval above 0?
read <- function(x) {
  m <- x[2, ] / x[1, ]
  se <- sqrt(pmax(0, x[3, ] / x[1, ] - m^2) / (x[1, ] - 1))
  list(mean = m, better = m - stats::qt(.975, x[1, ] - 1) * se > 0)
}
if ("programs" %in% part) {
  cells <- rbind(expand.grid(shape = c("normal", "t3", "skewed", "2% errors", "odd first", "odd fourth", "two odd, first", "two odd, later"), n = c(10, 20), K = 6, stringsAsFactors = FALSE),
                 data.frame(shape = c("normal", "odd first", "odd fourth"), n = 10, K = 1))
  res <- do.call(rbind, lapply(seq_len(nrow(cells)), function(q) {
    set.seed(6900 + q)
    n <- cells$n[q]
    K <- cells$K[q]
    sh <- cells$shape[q]
    N <- K * P
    s <- matrix(stats::runif(n * N, .05, .15), n)
    sd <- sqrt(.25^2 + .01 + .1^2 / 12)
    y <- .25 * switch(sh, t3 = stats::rt(n * N, 3) / sqrt(3), skewed = stats::rexp(n * N) - 1, stats::rnorm(n * N)) + s * stats::rnorm(n * N)
    # Odd studies lie 5 predictive SDs off, in the first relation of a program
    one <- seq(1, N, by = K)
    row <- switch(sh, "odd first" = 1, "odd fourth" = 4, "two odd, first" = 1:2, "two odd, later" = 5:6, integer())
    y[row, one] <- y[row, one] + 5 * sd
    if (sh == "2% errors") y <- y + 5 * sd * (stats::runif(n * N) < .02) * sample(c(-1, 1), n * N, TRUE)
    v <- s^2
    all <- matrix(1, n, N)
    B <- c(0, .4, .6) * sd
    agg <- function(x) t(rowsum(t(x), rep(seq_len(P), each = K)))
    plain <- skills(y, v, all, B)
    hub <- skills(y, v, all, B, TRUE)
    if (q == 1) { # the same skills as qtp()
      d <- data.frame(source_id = paste0("s", seq_len(5 * n)), relation = rep(paste0("r", 1:5), each = n), year = seq_len(n), estimate = as.vector(y[, 1:5]), se = as.vector(s[, 1:5]),
                      delta = B[2], delta_se = 0, anchor_type = "theory_derived", anchor_year = 0)
      r <- suppressWarnings(qtp(d, commitment = "provided"))$rows
      stopifnot(max(abs(tapply(r$skill_crps, r$relation, sum, na.rm = TRUE) - plain[[2]][2, 1:5])) < 1e-8)
    }
    # How far is each study from the others? Residuals above 3 are what the check `outliers` lists
    far <- vapply(seq_len(n), function(j) {
      u <- all
      u[j, ] <- 0
      t2 <- dl(y, v, u)
      w <- u / (v + rep(t2, each = n))
      abs(y[j, ] - colSums(w * y) / colSums(w)) / sqrt(v[j, ] + t2 + 1 / colSums(w))
    }, numeric(N))
    far <- array(t(far), c(n, K, P))
    top <- apply(far, 3, which.max)
    drop <- cbind((top - 1) %% n + 1, (seq_len(P) - 1) * K + (top - 1) %/% n + 1)[apply(far, 3, max) > 3, , drop = FALSE]
    u <- all
    u[drop] <- 0
    out <- skills(y, v, u, B)
    do.call(rbind, lapply(seq_along(B), function(b) {
      o <- read(agg(plain[[b]]))
      h <- read(agg(hub[[b]]))
      w <- read(agg(out[[b]]))
      data.frame(relations = K, studies = n, shape = sh, number.off.by = c(0, .4, .6)[b], listed = mean(apply(far, 3, max) > 3), skill = mean(o$mean), skill.huber = mean(h$mean), skill.left.out = mean(w$mean),
                 better = mean(o$better), better.huber = mean(h$better), better.with.and.without = mean(o$better & w$better))
    }))
  }))
  cat("\nPrograms:", P, "per cell, tau .25. Skill is the CRPS skill. 'better': its 95% interval lies above 0\n")
  save_csv(res, "programs.csv")
}
