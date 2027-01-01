# one-behavior: is a first estimate from a review of one behavior a fair start? See protocol.md.
#
#   QTPR_PKG=<package folder> WORKERS=6 Rscript --vanilla run.R OUT
#
# QTPR_PKG  folder of the package (default ".").        SHEET    the sheet (default: inst/extdata/tpb.csv of the package).
# CLASSES   folder with source-classes.csv (default: the folder of this script).
# WORKERS   number of processes (default 2).            TRY      sheets per cell, for a test of the code with other seeds.
# PART=A    calculates only (about a minute). fill.R then writes the numbers of the sheet into protocol.md.
#
# Part A writes classes.csv, layout.csv, sheet-now.csv, misses.csv, levels-between-behaviors.csv, pairs-of-reviews.csv,
# share-of-behaviors.csv, calculated.csv, by-relation.csv, limits.csv, largest-miss.csv, nearer.csv and numbers.csv.
# Part B writes rates.csv, map.csv, gap.csv, checks.csv, verdict.csv. Both write gates.csv. Part B ends with verdict.txt.
args <- commandArgs(TRUE)
dest <- args[1]
if (is.na(dest)) stop("Name a folder for the results: Rscript --vanilla run.R OUT")
dir.create(dest, showWarnings = FALSE, recursive = TRUE)
PKG <- Sys.getenv("QTPR_PKG", ".")
SHEET <- Sys.getenv("SHEET", file.path(PKG, "inst/extdata/tpb.csv"))
self <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L]), fixed = TRUE)
CLASSES <- file.path(Sys.getenv("CLASSES", dirname(self)), "source-classes.csv")
WORKERS <- as.integer(Sys.getenv("WORKERS", "2"))
TRY <- as.integer(Sys.getenv("TRY", "0"))
ONLY_A <- identical(Sys.getenv("PART"), "A")
N <- if (TRY) TRY else 10000L                                  # sheets per cell
SIZE <- min(1000L, N)                                          # sheets per block
START <- if (TRY) 31e7 else 47e7                               # seeds: START + 1000 * cell + block
MARGIN <- .025                                                 # most that behaviors may ADD to a miss rate (half-width of Bradley's band)
LEVEL <- .075                                                  # limit of the first version of the rule; reported only
C95 <- stats::qnorm(.975)
BIG <- 5L                                                      # relations of this size or more, for the first version of the rule
DRIFT <- .05^2 / 10                                            # variance per year of a mean that drifts: an SD of .05 in ten years
SMOKING <- "TopaMoriano2010"                                   # its correlations are partly negative; estimates are made with and without it
GREEN <- "Bamberg2007"                                         # the pro-environmental review, named in the text
DOMAINS <- c("health", "buying", "work", "giving", "environment")
began <- proc.time()[[3L]]
suppressMessages(pkgload::load_all(PKG, quiet = TRUE, helpers = FALSE, attach_testthat = FALSE))
put <- function(x, file) utils::write.csv(x, file.path(dest, file), row.names = FALSE)
GATE <- NULL
gate <- function(name, ok, value = NA) GATE <<- rbind(GATE, data.frame(gate = name, passed = isTRUE(ok), value = signif(as.numeric(value), 4)))

# ---- the sheet ---------------------------------------------------------------------------------------------------
read_sheet <- function() {
  t <- utils::read.csv(SHEET, stringsAsFactors = FALSE)
  k <- utils::read.csv(CLASSES, stringsAsFactors = FALSE)
  r <- suppressWarnings(qtp(t, commitment = "provided"))$rows
  r$test <- r$included & !is.na(r$crps)                        # the rows that the package itself scores
  r <- r[r$relation %in% unique(r$relation[r$test]) & !is.na(r$estimate) & !is.na(r$se), ]
  new <- setdiff(r$source_id, k$source_id)
  if (length(new)) stop("source-classes.csv has no line for: ", paste(new, collapse = ", "), ". Add a class, a behavior, a width and a domain for each.", call. = FALSE)
  k <- k[k$source_id %in% r$source_id, ]
  bad <- k$source_id[duplicated(k$source_id) | !k$class %in% c("one", "several") | !k$width %in% c("narrow", "field", "several") | !k$domain %in% c(DOMAINS, "all") | !nzchar(k$behavior)]
  if (length(bad)) stop("source-classes.csv has a wrong or double line for: ", paste(bad, collapse = ", "), call. = FALSE)
  r$start <- r$same_source %in% TRUE
  n <- tapply(r$start, r$relation, sum)
  if (any(n != 1)) stop("These relations do not have exactly one row as their start: ", paste(names(n)[n != 1], collapse = ", "), call. = FALSE)
  i <- match(r$source_id, k$source_id)
  r$one <- k$class[i] == "one"; r$behavior <- k$behavior[i]; r$field <- k$width[i] == "field"; r$domain <- k$domain[i]
  r$label <- t$source[match(r$source_id, t$source_id)]
  r <- r[order(r$relation, !r$start, r$year), ]                # within a relation the start comes first; ties keep data order
  rownames(r) <- NULL
  r
}
# Rules. A rule gives, for every row, the position of its commitment in the relation (NA: not scored).
# earliest: the first estimate. broad: the first review of several behaviors, if the first estimate is of one behavior.
# behavior, domain: the first earlier review of the same behavior or domain (counted and described only).
starts <- function(d) {
  n <- nrow(d)
  later <- function(a) ifelse(seq_len(n) != a & d$year >= d$year[a] & d$source_id != d$source_id[a], a, NA_integer_)
  b <- if (d$one[1L]) which(!d$one)[1L] else 1L
  first <- function(same) vapply(seq_len(n), function(i) which(same[, i] & d$year < d$year[i])[1L], 1L)
  cbind(earliest = later(1L), broad = if (is.na(b)) rep(NA_integer_, n) else later(b),
        behavior = first(outer(d$behavior, d$behavior, `==`) & outer(d$one, d$one, `&`)),
        domain = first(outer(d$domain, d$domain, `==`) & d$domain != "all"))
}
relation <- function(se, year, rule, one) list(se = se, year = year, rule = rule, one = one, before = outer(year, year, `>`) * 1, k = length(se))
z2_limit <- function(l, a) {                                   # statement 5: no z2 can be larger
  w <- 1 / l$se^2; W <- sum(w); C <- W - sum(w^2) / W
  ifelse(is.na(a), NA, pmax(l$k - 1, C * (l$se^2 + l$se[a]^2) / 2))
}
can_miss <- function(l, r) (z2_limit(l, l$rule[, r]) > C95^2) %in% TRUE

# ---- scoring, as in R/tau-methods.R and R/accuracy.R, for many sheets at once ----------------------------------------
dl2 <- function(Y, se, cut = TRUE) {                           # DerSimonian-Laird tau2, one per sheet
  w <- 1 / se^2; W <- sum(w); M <- drop(Y %*% w) / W
  x <- (drop((Y - M)^2 %*% w) - (length(se) - 1)) / (W - sum(w^2) / W)
  if (cut) pmax(0, x) else x
}
crps0 <- function(e, s) { z <- e / s; s * (z * (2 * stats::pnorm(z) - 1) + 2 * stats::dnorm(z) - 1 / sqrt(pi)) }
reference <- function(Y, l, t2) {                              # CRPS of the running meta-analysis, per row
  w <- 1 / outer(t2, l$se^2, `+`); W <- w %*% t(l$before); M <- (w * Y) %*% t(l$before) / W
  out <- crps0(Y - M, sqrt(1 / w + 1 / W)); out[, rowSums(l$before) == 0] <- NA; out
}
score <- function(Y, l, a, t2, ref) {                          # a: position of the commitment per row
  i <- which(!is.na(a)); e <- Y[, i, drop = FALSE] - Y[, a[i], drop = FALSE]
  s2 <- rep(l$se[i]^2 + l$se[a[i]]^2, each = nrow(Y)) + 2 * t2
  c0 <- crps0(e, sqrt(s2))
  list(row = i, z2 = e^2 / s2, crps = c0, skill = ref[, i, drop = FALSE] - c0)
}

# ---- true models -------------------------------------------------------------------------------------------------
# loadings(): rows are reviews, columns are behaviors, entries are the shares a_ij of the protocol. They sum to 1, or to
# 0 if a review pools so many behaviors that their deviations cancel.
loadings <- function(d, m, field = 1, pool = 0) {
  one <- unique(d$behavior[d$one & !(d$field & field > 1)])
  if (pool) {                                                  # all broad reviews draw on the same `pool` behaviors, none of them the behavior of a start
    names <- c(one, paste0("more", seq_len(pool)))
    A <- matrix(0, nrow(d), length(names), dimnames = list(NULL, names))
    for (i in seq_len(nrow(d))) if (d$one[i]) A[i, d$behavior[i]] <- 1 else
      A[i, (match(d$source_id[i], unique(d$source_id)) * 3L + seq_len(m) - 2L) %% pool + 1L + length(one)] <- 1 / m
    return(A)
  }
  A <- outer(d$behavior, one, `==`) * 1 * (d$one & !(d$field & field > 1)); colnames(A) <- one
  for (i in which(rowSums(A) == 0)) {
    n <- if (d$one[i]) field else m
    if (is.finite(n)) { B <- matrix(0, nrow(d), n); B[i, ] <- 1 / n; colnames(B) <- paste(d$source_id[i], seq_len(n)); A <- cbind(A, B) }
  }
  A
}
domain_loadings <- function(d) {                               # a review of all behaviors averages the domains
  B <- outer(d$domain, DOMAINS, `==`) * 1; B[d$domain == "all", ] <- 1 / length(DOMAINS); colnames(B) <- paste("domain", DOMAINS); B
}
behavior_draws <- function(n, J, shape) {                      # mean 0, variance 1
  x <- matrix(stats::rnorm(n * J), n)
  if (shape == "t3") x <- x / sqrt(matrix(stats::rchisq(n * J, 3), n) / 3) / sqrt(3)
  if (shape == "odd") x <- 3 * (matrix(stats::runif(n * J), n) < .1) - .3 + sqrt(.19) * x      # one in ten is 3 off
  x
}
overlap <- function(d, kind) {                                 # correlation through shared primary studies, by source
  s <- unique(d$source_id); P <- diag(length(s)); dimnames(P) <- list(s, s)
  if (kind != "none") {
    p <- utils::read.csv(file.path(PKG, "data-raw/tpb-overlap/overlap-pairs.csv"), stringsAsFactors = FALSE)
    p <- p[p$source_a %in% s & p$source_b %in% s & !is.na(p$shared_over_sqrt), ]
    for (i in seq_len(nrow(p))) P[p$source_a[i], p$source_b[i]] <- P[p$source_b[i], p$source_a[i]] <- max(P[p$source_a[i], p$source_b[i]], p$shared_over_sqrt[i])
  }
  if (kind == "heavy") {                                       # same behavior .5, two broad reviews .2, one and broad .1
    f <- d[match(s, d$source_id), ]
    H <- ifelse(outer(f$one, f$one, `&`), ifelse(outer(f$behavior, f$behavior, `==`), .5, 0), ifelse(outer(f$one, f$one, `|`), .1, .2))
    P <- pmax(P, H); diag(P) <- 1
  }
  e <- eigen(P, symmetric = TRUE); P <- e$vectors %*% (pmax(e$values, 1e-8) * t(e$vectors)); P <- P / sqrt(outer(diag(P), diag(P)))
  dimnames(P) <- list(s, s); P
}
# A world. S is the covariance of all estimates. share = o2 / (o2 + w2); spread = o2 + w2 of a review of one behavior.
make_world <- function(d, share, m, spread, shape = "normal", over = "none", field = 1, pool = 0, domains = 0, drift = 0, odd_start = 0, link = .5) {
  rel <- split(seq_len(nrow(d)), factor(d$relation, unique(d$relation)))
  total <- if (length(spread) == 1L) rep(spread, nrow(d)) else spread[d$relation]
  A <- loadings(d, m, field, pool)
  if (domains > 0) A <- cbind(sqrt(1 - domains) * A, sqrt(domains) * domain_loadings(d))
  P <- overlap(d, over)[d$source_id, d$source_id, drop = FALSE]
  own <- sqrt(total * (1 - share) + d$se^2); o <- sqrt(total * share)
  if (shape != "normal") link <- 0
  between <- ifelse(outer(d$relation, d$relation, `==`), 1, link)
  rest <- outer(own, own) * P * between                        # what is not behavior: review effect and sampling error
  if (drift > 0) rest <- rest + drift * (outer(d$year, d$year, pmin) - min(d$year)) * between       # a random walk over the years
  list(rel = rel, A = A, o = o, S = rest + outer(o, o) * (A %*% t(A)) * between, root = chol(rest + diag(1e-12, nrow(d))),
       shape = shape, link = link, odd = odd_start, se = d$se)
}
draw <- function(w, n) {
  Y <- matrix(stats::rnorm(n * length(w$se)), n) %*% w$root
  G <- if (w$link > 0) behavior_draws(n, ncol(w$A), "normal")
  for (i in w$rel) {
    use <- which(colSums(w$A[i, , drop = FALSE]) > 0); if (!length(use)) next
    X <- behavior_draws(n, length(use), w$shape)
    if (w$link > 0) X <- sqrt(1 - w$link) * X + sqrt(w$link) * G[, use, drop = FALSE]
    if (w$odd) { j <- which(w$A[i[1L], use] == 1); if (length(j)) X[, j] <- w$odd }
    Y[, i] <- Y[, i] + X %*% t(w$A[i, use, drop = FALSE]) * rep(w$o[i], each = n)
  }
  Y
}

# ---- closed forms (statements 1 to 5 of the protocol) -------------------------------------------------------------
pair_half <- function(S) { v <- diag(S); (outer(v, v, `+`) - 2 * S) / 2 }                 # half the variance of y_i - y_j
plug_in <- function(S, se) {                                   # statement 1: the mean of the uncut DL tau2
  w <- 1 / se^2; p <- outer(w, w); p[lower.tri(p, TRUE)] <- 0
  sum(p * (pair_half(S) - outer(se^2, se^2, `+`) / 2)) / sum(p)
}
calculate <- function(w, L, rule) do.call(rbind, lapply(seq_along(L), function(g) {       # statement 2, one line per scored row
  i <- w$rel[[g]]; l <- L[[g]]; a <- l$rule[, rule]; j <- which(!is.na(a)); if (!length(j)) return(NULL)
  S <- w$S[i, i, drop = FALSE]; s2 <- l$se[j]^2 + l$se[a[j]]^2 + 2 * max(0, plug_in(S, l$se)); V <- 2 * pair_half(S)[cbind(j, a[j])]
  data.frame(global = i[j], start = i[a[j]], V = V, s2 = s2, z2 = V / s2, coverage = 2 * stats::pnorm(C95 / sqrt(V / s2)) - 1)
}))
hit_cov <- function(Z, n = 80L) {                              # covariance of |z_i| < 1.96 and |z_j| < 1.96; Z: covariance of the z
  v <- diag(Z); R <- Z / sqrt(outer(v, v)); diag(R) <- 1; c0 <- C95 / sqrt(v)
  h <- matrix(0, length(v), n); h0 <- rep(1, length(v)); h[, 1] <- h0; h[, 2] <- c0        # He_j(c) / sqrt(j!)
  for (j in 2:(n - 1L)) h[, j + 1L] <- (c0 * h[, j] - sqrt(j - 1) * h[, j - 1L]) / sqrt(j)
  out <- 0; R2 <- R * R; P <- 1                                # Mehler's series; odd terms are 0
  for (j in seq(2L, n, 2L)) { P <- P * R2; a <- -2 * stats::dnorm(c0) * h[, j] / sqrt(j); out <- out + outer(a, a) * P }
  p <- 2 * stats::pnorm(c0) - 1; diag(out) <- p * (1 - p); out
}
sd_calculated <- function(w, f) {                              # SD between sheets of the mean coverage and the mean z2 of these rows
  E <- matrix(0, nrow(f), length(w$se)); E[cbind(seq_len(nrow(f)), f$global)] <- 1; E[cbind(seq_len(nrow(f)), f$start)] <- -1
  Z <- (E %*% w$S %*% t(E)) / sqrt(outer(f$s2, f$s2))
  c(sd_coverage = sqrt(sum(hit_cov(Z))), sd_z2 = sqrt(2 * sum(Z^2))) / nrow(f)
}
# Statement 3: equal SEs, no two reviews share a behavior. Units: o2 + w2 = 1. s2: squared SE. k: estimates with the start.
# p: share of one-behavior reviews among the later ones. m: behaviors in a broad review. cs: 1 (one behavior) or 1/m (several).
equal_se <- function(share, s2, k, p, m, cs) {
  w2 <- 1 - share; ct <- p + (1 - p) / m
  pairs <- w2 + share * ((2 / k) * (cs + ct) / 2 + (1 - 2 / k) * ct)                       # mean half variance: what DL estimates
  hit <- function(ci) 2 * stats::pnorm(C95 / sqrt((s2 + w2 + share * (cs + ci) / 2) / (s2 + pairs))) - 1       # later review with c = 1 or 1/m
  data.frame(mean_z2 = 1 + share * (1 - 2 / k) * (cs - ct) / 2 / (s2 + pairs), coverage = p * hit(1) + (1 - p) * hit(1 / m),
             check_ratio = 1 + share * (1 - 1 / k) * (cs - ct) / (s2 + w2 + share * ct))
}

# ---- how much behaviors differ in this sheet -----------------------------------------------------------------------
pairs_of_reviews <- function(d) do.call(rbind, lapply(names(which(table(d$relation) >= 3)), function(b) {
  x <- d[d$relation == b, ]; ij <- t(utils::combn(nrow(x), 2)); i <- ij[, 1]; j <- ij[, 2]
  kind <- ifelse(x$one[i] & x$one[j],
                 ifelse(x$behavior[i] == x$behavior[j], "same behavior", ifelse(x$domain[i] == x$domain[j], "two behaviors, same domain", "two behaviors, two domains")),
                 ifelse(x$one[i] | x$one[j], "one and several", "both several"))
  data.frame(relation = b, kind = kind, a = x$source_id[i], b = x$source_id[j], g = .5 * (x$estimate[i] - x$estimate[j])^2 - .5 * (x$se[i]^2 + x$se[j]^2))
}))
spread_share <- function(p) {                                  # total: o2 + w2 from pairs of two behaviors; share: 1 - w2 / total
  two <- mean(p$g[grepl("^two", p$kind)]); same <- mean(p$g[p$kind == "same behavior"])
  c(total = two, same = same, share = 1 - same / two)
}
reml_share <- function(d, m = 5) {                             # the share by REML: one for all relations, each relation with its own total
  D0 <- split(d, d$relation); D0 <- D0[vapply(D0, nrow, 1L) >= 3L]
  C0 <- lapply(D0, function(x) { C <- outer(x$behavior, x$behavior, `==`) * outer(x$one, x$one, `&`); diag(C)[!x$one] <- 1 / m; C })
  ll <- function(x, C, T, rho) {
    R <- chol(diag(x$se^2) + T * ((1 - rho) * diag(nrow(x)) + rho * C))
    a <- backsolve(R, rep(1, nrow(x)), transpose = TRUE); b <- backsolve(R, x$estimate, transpose = TRUE); A <- sum(a^2)
    -sum(log(diag(R))) - .5 * log(A) - .5 * sum((b - a * sum(a * b) / A)^2)
  }
  rho <- seq(0, .98, .02); range0 <- c(log(1e-6), log(.5))
  L <- vapply(rho, function(q) sum(mapply(function(x, C) stats::optimize(function(u) ll(x, C, exp(u), q), range0, maximum = TRUE)$objective, D0, C0)), 1)
  ok <- L > max(L) - stats::qchisq(.95, 1) / 2; c(share = rho[which.max(L)], low = min(rho[ok]), high = max(rho[ok]))
}
level_sd <- function(y, se, g) {                               # SD between the levels of one review (Paule-Mandel, Q-profile interval)
  v <- se^2; g <- as.character(g)
  Q <- function(s2) { w <- 1 / (v + s2); m <- tapply(w * y, g, sum) / tapply(w, g, sum); sum(w * (y - m[g])^2) }
  at <- function(q) if (Q(0) <= q) 0 else sqrt(stats::uniroot(function(x) Q(x) - q, c(0, 2), tol = 1e-12)$root)
  df <- length(y) - length(unique(g))
  c(estimates = length(y), groups = length(unique(g)), sd = at(df), low = at(stats::qchisq(.975, df)), high = at(stats::qchisq(.025, df)))
}

# ---- layout of the sheet and sizes of the design -------------------------------------------------------------------
D <- read_sheet()
make_layout <- function(d) lapply(split(d, factor(d$relation, unique(d$relation))), function(x) relation(x$se, x$year, starts(x), x$one))
LAYOUT <- make_layout(D)
D_EQUAL <- D; D_EQUAL$se <- stats::ave(D$se, D$relation, FUN = stats::median)              # the same sheet, equal SEs within each relation
LAYOUT_EQUAL <- make_layout(D_EQUAL)
PAIRS <- pairs_of_reviews(D); NO_SMOKING <- PAIRS$a != SMOKING & PAIRS$b != SMOKING
EST <- rbind(spread_share(PAIRS[NO_SMOKING, ]), spread_share(PAIRS))                        # row 1 without the smoking review, row 2 with it
if (any(EST[, "share"] <= .1 | EST[, "share"] >= 1 | EST[, "total"] <= 0))
  stop("The direct estimate of the share of behaviors is not between .1 and 1 in this sheet. The recipe for the design (protocol, 'How much behaviors differ in this sheet') does not work here.", call. = FALSE)
SHARES <- c(.1, round(EST[, "share"], 2))                      # the recipe of the protocol
TOTALS <- c(round(EST[, "total"], 4), .03)                     # the third total is used only to show where the rule fails
own_tau2 <- function(d) {                                      # o2 + w2 of each relation: its DL tau2; small relations get the median
  x <- vapply(split(d, factor(d$relation, unique(D$relation))), function(x) if (nrow(x) < BIG) NA_real_ else tau_dl2(x$estimate, x$se^2), 1)
  x[is.na(x)] <- stats::median(x, na.rm = TRUE); pmax(x, .0005)
}
OWN <- list(own_tau2(D[D$source_id != SMOKING, ]), own_tau2(D))

# ---- cells -------------------------------------------------------------------------------------------------------
# total: 1 = without the smoking review, 2 = with it. The largest share goes with total 2. first: a world of the first version.
cell <- function(world, share, total = if (share == SHARES[3L]) 2L else 1L, m = 5, shape = "normal", over = "none", field = 1, pool = 0, own = FALSE,
                 domains = 0, drift = 0, equal = FALSE, odd = 0, decides = TRUE, first = TRUE)
  data.frame(world = world, share = share, total = total, spread = TOTALS[total], m = m, shape = shape, over = over, field = field, pool = pool, own = own,
             domains = domains, drift = drift, equal = equal, odd = odd, decides = decides, first = first)
each <- function(f, x = SHARES) do.call(rbind, lapply(x, f))
cells <- rbind(
  each(function(v) cell("no difference between behaviors", 0, v), 1:2),
  each(function(s) cell("broad reviews pool 3", s, m = 3)),
  each(function(s) cell("broad reviews pool very many", s, m = Inf)),
  each(function(s) cell("behaviors: long tails", s, shape = "t3")),
  each(function(s) cell("behaviors: one in ten odd", s, shape = "odd")),
  each(function(s) cell("broad reviews share behaviors", s, pool = 8)),
  each(function(s) cell("fields pool 3 acts", s, field = 3)),
  each(function(s) cell("domains: half of the differences", s, domains = .5, first = FALSE)),
  each(function(s) cell("domains: all of the differences", s, domains = 1, first = FALSE)),
  each(function(v) cell("primary studies shared as in the lists", 0, v, over = "sheet"), 1:2),
  each(function(s) cell("primary studies shared as in the lists", s, over = "sheet")),
  each(function(v) cell("spread of each relation", 0, v, own = TRUE), 1:2),
  each(function(s) cell("spread of each relation", s, own = TRUE)),
  each(function(v) cell("many primary studies shared", 0, v, over = "heavy", decides = FALSE), 1:2),
  each(function(s) cell("many primary studies shared", s, over = "heavy", decides = FALSE)),
  each(function(v) cell("means drift over the years", 0, v, drift = DRIFT, decides = FALSE), 1:2),
  each(function(s) cell("means drift over the years", s, drift = DRIFT, decides = FALSE)),
  each(function(s) cell("equal SEs within each relation", s, equal = TRUE, decides = FALSE), c(0, SHARES[2L])),
  each(function(s) cell("start from a behavior 2 SDs too high", s, odd = 2, decides = FALSE)),
  each(function(v) cell("largest possible share", 1, v, domains = 1, decides = FALSE, first = FALSE), 2:3))
DECIDES <- which(cells$decides & cells$share > 0); CELLS <- nrow(cells)
world_of <- function(x, d, share, total) make_world(d, share, x$m, total, x$shape, x$over, x$field, x$pool, x$domains, x$drift, x$odd)
data_of <- function(i) if (cells$equal[i]) D_EQUAL else D
WORLD <- lapply(seq_len(CELLS), function(i) { x <- cells[i, ]; world_of(x, data_of(i), x$share, if (x$own) OWN[[x$total]] else x$spread) })
# The twin of a cell: no difference between behaviors, and in every relation the same mean of the DL tau2 as in the cell
# (statement 1). So the variance that the forecast states has the same mean in both, and only the place of the start differs.
twin_total <- function(w, over = NULL, drift = 0, year = rep(0, length(w$se))) vapply(w$rel, function(j) {
  se <- w$se[j]; goal <- plug_in(w$S[j, j], se); P <- if (is.null(over)) diag(length(j)) else over[j, j]; walk <- drift * outer(year[j], year[j], pmin)
  off <- function(u) plug_in(outer(sqrt(u + se^2), sqrt(u + se^2)) * P + walk, se) - goal
  if (off(0) >= 0) 0 else stats::uniroot(off, c(0, 1), tol = 1e-12)$root }, 1)
TWIN <- seq_len(CELLS)
for (i in which(cells$share > 0)) { x <- cells[i, ]; d <- data_of(i); WORLD[[length(WORLD) + 1L]] <- make_world(d, 0, 5, twin_total(WORLD[[i]], overlap(d, x$over)[d$source_id, d$source_id], x$drift, d$year - min(d$year)), over = x$over, drift = x$drift)
  TWIN[i] <- length(WORLD); x$world <- paste("twin:", x$world); x$share <- 0; x$shape <- "normal"; x$odd <- 0; x$decides <- x$first <- FALSE; x$spread <- NA; cells <- rbind(cells, x) }
TWIN <- c(TWIN, seq_len(nrow(cells))[-seq_len(CELLS)])
# The map: made-up relations for users with other data. The second half of MAP holds the twins.
map_cells <- expand.grid(k = c(5L, 10L, 20L, 40L), one_tests = c(0, .25, .5, .75, 1), total = 1:2, start = c("one", "several"), stringsAsFactors = FALSE)
map_cells$share <- SHARES[1L + map_cells$total]
MAP <- lapply(seq_len(nrow(map_cells)), function(i) { x <- map_cells[i, ]; n1 <- round(x$one_tests * (x$k - 1L)); se0 <- sort(D$se)
  d <- do.call(rbind, lapply(1:4, function(r) data.frame(relation = paste0("r", r), source_id = paste0("s", r, "_", seq_len(x$k)), year = seq_len(x$k),
    se = stats::quantile(se0, ((seq_len(x$k) * .6180339887 + r * .7548776662) %% 1) * .8 + .1, names = FALSE),
    one = c(x$start == "one", (((seq_len(x$k - 1L) * 7L + r) %% (x$k - 1L)) < n1)), behavior = paste0("b", r, "_", seq_len(x$k)), field = FALSE, domain = "all")))
  L <- lapply(split(d, factor(d$relation, unique(d$relation))), function(q) relation(q$se, q$year, cbind(earliest = c(NA, rep(1L, x$k - 1L)), broad = NA_integer_), q$one))
  w <- make_world(d, x$share, 5, TOTALS[x$total], link = 0); list(world = w, layout = L, twin = make_world(d, 0, 5, twin_total(w), link = 0)) })
MAP <- c(MAP, lapply(MAP, function(x) list(world = x$twin, layout = x$layout)))

# ---- sets of rows ------------------------------------------------------------------------------------------------
over_rows <- function(f, L = LAYOUT) unlist(lapply(L, f), use.names = FALSE)
one_start <- over_rows(function(l) rep(l$one[1L], l$k))
scored <- function(r) over_rows(function(l) !is.na(l$rule[, r]))
can <- list(earliest = over_rows(function(l) can_miss(l, "earliest")), broad = over_rows(function(l) can_miss(l, "broad")))
both_can <- can$earliest & can$broad                           # the same rows for both starts
OWN_RELATIONS <- names(LAYOUT)[vapply(LAYOUT, function(l) l$one[1L] && any(can_miss(l, "earliest")), NA)]    # one-behavior start, a row can miss

# ---- part A: tables and numbers ------------------------------------------------------------------------------------
NUMBERS <- NULL
text_number <- function(x, digits) {                           # .05 and not 0.05; 0 and not .000
  t <- sub("^(-?)0\\.", "\\1.", formatC(round(x, digits) + 0, format = "f", digits = digits)); ifelse(grepl("^-?\\.?0+$", t), "0", t)
}
number <- function(name, value, digits = NULL, what = "") NUMBERS <<- rbind(NUMBERS, data.frame(name = name, value = if (is.null(digits)) as.character(value) else text_number(value, digits), what = what))
claim <- function(name, ok, what) number(paste0("claim_", name), if (isTRUE(ok)) "TRUE" else "FALSE", what = what)
tick <- function(x) sprintf("`%s`", x)
listed <- function(x) if (!length(x)) "none" else if (length(x) == 1L) x else paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])

part_a <- function() {
  by <- split(D, factor(D$relation, unique(D$relation)))
  put(do.call(rbind, lapply(by, function(d) { s <- d[1L, ]
    data.frame(relation = d$relation, role = ifelse(d$start, "start", ifelse(d$test, "test", "before the start")), source_id = d$source_id, year = d$year, class = ifelse(d$one, "one", "several"),
      behavior = d$behavior, domain = d$domain, field = d$field, start_class = if (s$one) "one" else "several", start_behavior = s$behavior, start_domain = s$domain) })), "classes.csv")
  # layout: one line per relation
  lay <- do.call(rbind, lapply(names(LAYOUT), function(g) { l <- LAYOUT[[g]]; d <- by[[g]]; t <- !is.na(l$rule[, "earliest"]); b <- l$rule[, "broad"]
    data.frame(relation = g, estimates = l$k, start = d$source_id[1L], start_class = if (d$one[1L]) "one" else "several", start_behavior = d$behavior[1L], start_domain = d$domain[1L],
      tests = sum(t), one_tests = sum(d$one & t), p = mean(d$one[t]), same_behavior = sum(t & d$one & d$one[1L] & d$behavior == d$behavior[1L]), same_domain = sum(t & d$domain == d$domain[1L] & d$domain[1L] != "all"),
      broad_start = if (all(is.na(b))) NA else d$source_id[max(b, na.rm = TRUE)], broad_tests = sum(!is.na(b)), common = sum(!is.na(b) & t), behavior_start_tests = sum(!is.na(l$rule[, "behavior"]) & t),
      domain_start_tests = sum(!is.na(l$rule[, "domain"]) & t), domain_start_is_earliest = sum(t & l$rule[, "domain"] == 1L, na.rm = TRUE),
      can_miss = sum(can_miss(l, "earliest")), largest_z2 = round(max(z2_limit(l, l$rule[, "earliest"]), na.rm = TRUE), 2)) }))
  put(lay, "layout.csv")
  # the sheet as it is, under each rule. The columns with a dot hold the values of qtp() itself
  now <- do.call(rbind, lapply(names(LAYOUT), function(g) { l <- LAYOUT[[g]]; d <- by[[g]]; y <- matrix(d$estimate, 1L); t2 <- dl2(y, l$se); ref <- reference(y, l, t2)
    do.call(rbind, lapply(colnames(l$rule), function(r) { a <- l$rule[, r]; if (all(is.na(a))) return(NULL); s <- score(y, l, a, t2, ref); i <- s$row; e <- d$estimate[i] - d$estimate[a[i]]
      data.frame(rule = r, relation = g, one = l$one[1L], big = l$k >= BIG, source_id = d$source_id[i], year = d$year[i], start = d$source_id[a[i]], start_behavior = d$behavior[a[i]], start_label = d$label[a[i]],
        estimate = d$estimate[i], start_estimate = d$estimate[a[i]], common = !is.na(l$rule[i, "earliest"]) & !is.na(l$rule[i, "broad"]), can = can_miss(l, r)[i],
        tau = sqrt(t2), z = sign(e) * sqrt(drop(s$z2)), z2 = drop(s$z2), crps = drop(s$crps), skill = drop(s$skill), q.z = d$z[i], q.crps = d$crps[i], q.skill = d$skill_crps[i], q.tau = d$tau[i]) })) }))
  K <- now[now$rule == "earliest", ]; B <- now[now$rule == "broad", ]; K1 <- K[K$one, ]; B1 <- B[B$one, ]
  sm <- function(x, what) data.frame(what = what, rows = nrow(x), misses = sum(x$z2 > C95^2), coverage = mean(x$z2 <= C95^2), z2 = mean(x$z2), crps = mean(x$crps), skill = mean(x$skill, na.rm = TRUE))
  tab <- rbind(sm(K, "earliest, all starts"), sm(K[!K$one, ], "earliest, starts of several behaviors"), sm(K1, "earliest, starts of one behavior"),
    sm(K1[K1$can, ], "earliest, starts of one behavior, rows that can miss"), sm(K1[!K1$big, ], "earliest, starts of one behavior, fewer than five estimates"),
    sm(K1[K1$common, ], "earliest, starts of one behavior, rows that both starts score"), sm(K1[!K1$common, ], "earliest, starts of one behavior, rows that the broad start drops"),
    sm(B1, "broad, the same relations, all its rows"), sm(B1[B1$common, ], "broad, the same relations, rows that both starts score"),
    sm(now[now$rule == "behavior" & now$one, ], "matched by behavior, the same relations"), sm(now[now$rule == "domain" & now$one, ], "matched by domain, the same relations"))
  put(tab, "sheet-now.csv")
  out <- K[K$z2 > C95^2, c("relation", "source_id", "year", "estimate", "start", "start_label", "start_behavior", "start_estimate", "z", "one", "big")]
  out <- out[order(!out$one, out$start, out$relation, -abs(out$z)), ]; put(out, "misses.csv")

  # gates of part A
  off <- max(abs(K$z - K$q.z), abs(K$crps - K$q.crps), abs(K$skill - K$q.skill), abs(K$tau - K$q.tau), na.rm = TRUE)
  gate("1 the sheet: the same scored rows as qtp() (count)", identical(unname(scored("earliest")), unname(D$test)) && identical(is.na(K$skill), is.na(K$q.skill)), nrow(K))
  gate("1 the sheet: z, CRPS, skill and tau equal those of qtp() (largest difference)", off < 1e-8, off)
  d <- data.frame(relation = "a", source_id = paste0("s", 1:9), year = 1:9, se = .03, one = c(TRUE, rep(c(TRUE, TRUE, FALSE, TRUE), 2)), behavior = paste0("b", 1:9), field = FALSE, domain = "all")
  q <- calculate(make_world(d, .5, 3, TOTALS[1L], link = 0), list(relation(d$se, d$year, cbind(earliest = c(NA, rep(1L, 8))), d$one)), "earliest")
  f <- equal_se(.5, .03^2 / TOTALS[1L], 9, .75, 3, 1); off <- max(abs(mean(q$z2) - f$mean_z2), abs(mean(q$coverage) - f$coverage))
  gate("2 the formula for equal SEs equals the general one (largest difference)", off < 1e-10, off)
  # statement 3: the largest miss rate of a one-behavior start, and the p from which it is nearer to .05 than a broad start
  g <- expand.grid(share = c(seq(0, .95, .05), .99, 1), s2 = c(0, .003, .01, .03, .05, .1, .2, .3, 1, 3), k = c(3, 5, 7, 10, 15, 30, 100, 1e9), m = c(1.5, 2, 3, 5, 10, 30, 1e9))
  one <- function(p) equal_se(g$share, g$s2, g$k, p, g$m, 1); several <- function(p) equal_se(g$share, g$s2, g$k, p, g$m, 1 / g$m)
  ps <- c(.5, .6, .7, .72, .75, .8, .9, 1); corner <- vapply(ps, function(p) 1 - equal_se(1, 0, 1e9, p, 1e9, 1)$coverage, 1); search <- vapply(ps, function(p) max(1 - one(p)$coverage), 1)
  put(data.frame(p = ps, largest_mean_z2 = (1 + ps) / (2 * ps), largest_miss = corner, largest_miss_by_search = search), "largest-miss.csv")
  gate("2 the largest miss rate lies where statement 3 puts it (excess of the search)", all(search <= corner + 1e-9), max(search - corner))
  # the miss rate: every whole number of one-behavior reviews among 2 to 59 later ones, and very many later reviews
  h <- unique(g[c("share", "s2", "m")]); nearer <- function(k, p) any(abs(.95 - equal_se(h$share, h$s2, k, p, h$m, 1 / h$m)$coverage) < abs(.95 - equal_se(h$share, h$s2, k, p, h$m, 1)$coverage) - 1e-9)
  near <- rbind(do.call(rbind, lapply(3:60, function(k) data.frame(k = k, p = seq(ceiling((k - 1) / 2), k - 1) / (k - 1)))), data.frame(k = 1e9, p = seq(.5, .9, .005)))
  near$broad_can_be_nearer <- mapply(nearer, near$k, near$p); put(near, "nearer.csv")
  z_near <- vapply(seq(.505, .9, .005), function(q) all(abs(one(q)$mean_z2 - 1) <= abs(several(q)$mean_z2 - 1) + 1e-9), NA)
  gate("2 mean z2: the one-behavior start is nearer to 1 for every p above .5 (share)", all(z_near), mean(z_near))
  l3 <- expand.grid(p = c(0, .25, .5, .72, .75, 1), m = c(3, 5, 1e9), share = c(.1, .35, .72, 1), s2 = c(0, .12), k = c(6, 20, 1e9), start = c("one", "several"), stringsAsFactors = FALSE)
  put(cbind(l3, equal_se(l3$share, l3$s2, l3$k, l3$p, l3$m, ifelse(l3$start == "one", 1, 1 / l3$m))), "limits.csv")

  # calculated coverage of every cell with normal effects, and what the behaviors add
  sets <- list(list("earliest", "starts of several behaviors", !one_start & can$earliest), list("earliest", "starts of one behavior", one_start & can$earliest),
    list("earliest", "starts of one behavior, both starts", one_start & both_can), list("broad", "starts of one behavior", one_start & can$broad), list("broad", "starts of one behavior, both starts", one_start & both_can))
  normal <- which(cells$shape == "normal" & cells$odd == 0 & !cells$equal)
  rows <- lapply(seq_len(nrow(cells)), function(i) if (i %in% normal) lapply(c(earliest = "earliest", broad = "broad"), function(r) calculate(WORLD[[i]], LAYOUT, r)))
  cov_of <- function(i, r, keep) { f <- rows[[i]][[r]]; mean(f$coverage[keep[f$global]]) }
  ex <- do.call(rbind, lapply(normal, function(i) do.call(rbind, lapply(sets, function(s) { f <- rows[[i]][[s[[1L]]]]; f <- f[s[[3L]][f$global], ]
    data.frame(cell = i, cells[i, c("world", "share", "spread", "decides")], rule = s[[1L]], rows = s[[2L]], n = nrow(f), coverage = mean(f$coverage), z2 = mean(f$z2), added_miss = cov_of(TWIN[i], s[[1L]], s[[3L]]) - mean(f$coverage)) }))))
  put(ex, "calculated.csv")
  dn <- intersect(DECIDES, normal); pooled <- function(i, r) max(ex$added_miss[ex$cell %in% i & ex$rule == r & ex$rows != "starts of several behaviors"])
  # by relation: the largest calculated added miss rate, and two floors without sampling error: only behaviors differ, and only whole domains differ
  floor_world <- make_world(D, 1, Inf, 1e4 * TOTALS[1L]); floor_domains <- make_world(D, 1, Inf, 1e4 * TOTALS[1L], domains = 1)
  fl <- calculate(floor_world, LAYOUT, "earliest"); fd <- calculate(floor_domains, LAYOUT, "earliest")
  rel <- do.call(rbind, lapply(OWN_RELATIONS, function(g) { keep <- D$relation == g & can$earliest; a <- vapply(dn, function(i) cov_of(TWIN[i], "earliest", keep) - cov_of(i, "earliest", keep), 1); top <- which.max(a); y <- lay[lay$relation == g, ]
    data.frame(relation = g, start = y$start, start_behavior = y$start_behavior, estimates = y$estimates, tests = y$tests, can_miss = y$can_miss, p = y$p, added = a[top], cell = dn[top], world = cells$world[dn[top]], share = cells$share[dn[top]],
      added_without_smoking = max(a[cells$total[dn] == 1L]), added_without_domains = max(a[cells$domains[dn] == 0]), floor_coverage = mean(fl$coverage[keep[fl$global]]), floor_domains = mean(fd$coverage[keep[fd$global]])) }))
  rel$warn <- rel$added > MARGIN; rel <- rel[order(-rel$added), ]; put(rel, "by-relation.csv")

  # how much behaviors differ
  lv <- utils::read.csv(file.path(PKG, "data-raw/tpb-moderator-levels.csv"), stringsAsFactors = FALSE); lv <- lv[!is.na(lv$se), ]; past <- grepl("PastBeh", lv$relation); mc <- lv$source_id == "McEachan2011"
  lev <- lapply(list("McEachan et al. (2011), 6 behavior types, all relations" = mc, "McEachan et al. (2011), without past behavior" = mc & !past, "McEachan et al. (2011), past behavior only" = mc & past,
    "Somoray et al. (2024), 5 driving behaviors" = lv$source_id == "Somoray2024"), function(k) level_sd(lv$estimate[k], lv$se[k], paste(lv$source_id, lv$relation)[k]))
  put(data.frame(what = names(lev), do.call(rbind, lev)), "levels-between-behaviors.csv")
  kinds_of <- function(p, what) { m <- tapply(p$g, p$kind, mean); data.frame(reviews = what, kind = names(m), pairs = as.integer(table(p$kind)[names(m)]), half_squared_difference = as.numeric(m)) }
  pr <- rbind(kinds_of(PAIRS[NO_SMOKING, ], "without the smoking review"), kinds_of(PAIRS, "all reviews")); put(pr, "pairs-of-reviews.csv")
  one_out <- function(p) { s <- unique(c(p$a, p$b)); range(vapply(s, function(z) spread_share(p[p$a != z & p$b != z, ])[["share"]], 1)) }
  lo <- rbind(one_out(PAIRS[NO_SMOKING, ]), one_out(PAIRS)); re <- rbind(reml_share(D[D$source_id != SMOKING, ]), reml_share(D))
  put(data.frame(reviews = c("without the smoking review", "all reviews"), EST, one_source_out_low = lo[, 1L], one_source_out_high = lo[, 2L], reml = re[, 1L], reml_low = re[, 2L], reml_high = re[, 3L]), "share-of-behaviors.csv")

  # numbers.csv: every number of the protocol that depends on the sheet
  s1 <- lay[lay$start_class == "one", ]; s2 <- lay[lay$start_class == "several", ]; kinds <- utils::read.csv(CLASSES, stringsAsFactors = FALSE); kinds <- kinds[kinds$source_id %in% D$source_id, ]
  name_of <- function(s) D$label[match(s, D$source_id)]
  number("rows_sheet", nrow(utils::read.csv(SHEET)), what = "rows of the sheet"); number("relations", nrow(lay), what = "relations with scored rows"); number("tests", sum(lay$tests), what = "scored rows")
  number("sources", nrow(kinds), what = "sources of these relations"); number("uncertain", sum(nzchar(kinds$uncertain) & !is.na(kinds$uncertain)), what = "sources with a note of doubt on the class"); number("fields", sum(kinds$width == "field"), what = "reviews of a field")
  number("one_starts", nrow(s1)); number("several_starts", nrow(s2)); number("one_rows", sum(s1$tests)); number("several_rows", sum(s2$tests))
  number("one_rows_one", sum(s1$one_tests)); number("one_rows_one_share", sum(s1$one_tests) / sum(s1$tests), 2); number("several_rows_one", sum(s2$one_tests)); number("several_rows_one_share", sum(s2$one_tests) / sum(s2$tests), 2)
  number("one_rows_several", sum(s1$tests) - sum(s1$one_tests)); number("same_behavior", sum(s1$same_behavior), what = "tests of the behavior of their one-behavior start"); number("same_domain", sum(s1$same_domain), what = "tests from the domain of their one-behavior start")
  number("start_reviews", length(unique(s1$start)), what = "reviews that give the one-behavior starts"); number("start_behaviors", length(unique(s1$start_behavior))); number("start_behavior_names", listed(sort(unique(s1$start_behavior))))
  number("p_low", min(rel$p), 2, "smallest p of a relation with a row that can miss"); number("p_high", max(rel$p), 2); pp <- rel[order(rel$p), ]; number("p_under_65", listed(sprintf("`%s` (%s)", pp$relation, text_number(pp$p, 2))[pp$p < .65]))
  sr <- s1[s1$estimates < BIG, ]; number("can_miss_rows", sum(s1$can_miss), what = "rows with a one-behavior start that can miss"); number("small_rows", sum(sr$tests), what = "such rows in relations with fewer than five estimates"); number("small_can_miss", sum(sr$can_miss))
  o1 <- out[out$one, ]; number("small_misses", sum(!o1$big)); number("small_miss_names", listed(tick(unique(o1$relation[!o1$big])))); number("one_misses", nrow(o1), what = "misses of the one-behavior starts"); number("several_misses", sum(!out$one))
  cnt <- sort(table(o1$start), decreasing = TRUE)
  number("misses_by_start", listed(vapply(names(cnt), function(s) sprintf("%d from %s (%s; %s)", cnt[[s]], name_of(s), o1$start_behavior[o1$start == s][1L], paste(tick(unique(o1$relation[o1$start == s])), collapse = ", ")), "")), what = "where the misses are")
  w <- o1[o1$relation == names(sort(table(o1$relation), decreasing = TRUE))[1L], ]; number("worst_relation", w$relation[1L]); number("worst_misses", nrow(w)); number("worst_start", w$start_estimate[1L], 2); number("worst_low", min(w$estimate), 2); number("worst_high", max(w$estimate), 2); number("worst_label", w$start_label[1L])
  number("green_starts", sum(lay$start == GREEN), what = "starts from the pro-environmental review"); number("green_rows", sum(lay$tests[lay$start == GREEN])); number("green_misses", sum(o1$start == GREEN))
  number("now_one", tab$coverage[3L], 3, tab$what[3L]); number("now_several", tab$coverage[2L], 3, tab$what[2L]); number("now_gap", tab$coverage[2L] - tab$coverage[3L], 3, "gap between the two groups of relations")
  for (r in 6:9) { n <- c("common_earliest", "dropped_earliest", "broad", "common_broad")[r - 5L]; number(paste0(n, "_rows"), tab$rows[r], what = tab$what[r]); number(paste0(n, "_coverage"), tab$coverage[r], 3); number(paste0(n, "_z2"), tab$z2[r], 2); number(paste0(n, "_crps"), tab$crps[r], 4) }
  number("broad_lost_relations", sum(s1$common == 0), what = "one-behavior relations in which the broad start scores no row"); number("broad_lost_rows", sum(s1$tests) - sum(s1$common))
  number("behavior_start_rows", sum(s1$behavior_start_tests), what = "rows that a start matched by behavior can score"); number("domain_start_rows", sum(s1$domain_start_tests), what = "the same, matched by domain"); number("domain_start_same", sum(s1$domain_start_is_earliest), what = "of these, rows where the domain start is the earliest start")
  for (i in 1:4) { n <- c("level_all", "level_no_past", "level_past", "level_driving")[i]; number(n, lev[[i]][["sd"]], 3, names(lev)[i]); number(paste0(n, "_low"), lev[[i]][["low"]], 3); number(paste0(n, "_high"), lev[[i]][["high"]], 3) }
  number("level_share", lev[[2L]][["sd"]]^2 / TOTALS[1L], 2, "share of behaviors from the levels"); g1 <- function(k) pr$half_squared_difference[pr$reviews == "without the smoking review" & pr$kind == k]
  number("share_low", SHARES[1L], 2)
  for (i in 1:2) { s <- if (i == 1L) "without the smoking review" else "with the smoking review"; number(paste0("total_", i), TOTALS[i], 4, paste("o2 + w2", s)); number(paste0("total_", i, "_sd"), sqrt(TOTALS[i]), 3); number(paste0("same_", i), EST[i, "same"], 4); number(paste0("share_", i), SHARES[1L + i], 2, paste("share of behaviors", s))
    number(paste0("share_", i, "_low"), lo[i, 1L], 2, "one more source left out"); number(paste0("share_", i, "_high"), lo[i, 2L], 2); number(paste0("reml_", i), re[i, 1L], 2); number(paste0("reml_", i, "_low"), re[i, 2L], 2); number(paste0("reml_", i, "_high"), re[i, 3L], 2) }
  number("same_domain_difference", g1("two behaviors, same domain"), 4); number("two_domains_difference", g1("two behaviors, two domains"), 4)
  base <- list(t0 = make_world(D, 0, 5, TOTALS[1L]), t1 = make_world(D, SHARES[1L], 5, TOTALS[1L]), t2 = make_world(D, SHARES[2L], 5, TOTALS[1L]), t3 = make_world(D, SHARES[3L], 5, TOTALS[2L]), t4 = floor_world, t5 = floor_domains, fields = make_world(D, SHARES[2L], 5, TOTALS[1L], field = 5))
  for (b in names(base)) { e <- calculate(base[[b]], LAYOUT, "earliest"); u <- calculate(base[[b]], LAYOUT, "broad")
    for (q in list(list("several", e, !one_start & can$earliest), list("one", e, one_start & can$earliest), list("both", e, one_start & both_can), list("broad", u, one_start & both_can))) { y <- q[[2L]][q[[3L]][q[[2L]]$global], ]
      number(paste(b, q[[1L]], "cov", sep = "_"), mean(y$coverage), 3); number(paste(b, q[[1L]], "z2", sep = "_"), mean(y$z2), 2) } }
  ab <- vapply(list(fl, fd), function(f) .95 - mean(f$coverage[(one_start & can$earliest)[f$global]]), 1) > MARGIN
  number("extreme_verdict", if (all(ab)) "In both the rule below would not keep it." else if (ab[2L]) "In B the rule below would not keep it, in A it would." else "In both the rule below would keep it.", what = "calculated added miss rate in the two extremes against the margin")
  fr <- rel[order(rel$floor_coverage), ]; fr <- fr[fr$floor_coverage < 1 - LEVEL, ]; number("floor_relations", listed(sprintf("`%s` (%s)", fr$relation, text_number(fr$floor_coverage, 3))), what = "relations whose calculated coverage can fall below .925")
  wr <- rel[rel$warn, ]; number("warned", listed(sprintf("`%s` (%s)", wr$relation, text_number(wr$added, 3))), what = "relations with a warning"); number("warned_count", nrow(wr)); number("own_relations", nrow(rel), what = "relations with a one-behavior start and a row that can miss"); number("warned_green", sum(wr$start == GREEN))
  number("warned_without_smoking", listed(tick(rel$relation[rel$added_without_smoking > MARGIN])), what = "relations above the margin also in the cells without the smoking review"); number("warned_without_domains", sum(rel$added_without_domains > MARGIN), what = "relations above the margin also without the worlds of domains")
  number("pooled_added", pooled(dn, "earliest"), 3, "largest calculated added miss rate of the earliest start over all such relations, deciding cells"); number("pooled_added_broad", pooled(dn, "broad"), 3)
  number("once_added", max(rowMeans(vapply(OWN_RELATIONS, function(g) { keep <- D$relation == g & can$earliest; vapply(dn, function(i) cov_of(TWIN[i], "earliest", keep) - cov_of(i, "earliest", keep), 1) }, numeric(length(dn))))), 3, "the same if every relation counts once")
  hardest <- function(share) { f <- calculate(make_world(D, share, 5, TOTALS[2L], domains = 1), LAYOUT, "earliest"); .95 - mean(f$coverage[(one_start & can$earliest)[f$global]]) - MARGIN }
  number("break_share", if (hardest(1) <= 0) 1 else stats::uniroot(hardest, c(.1, 1), tol = 1e-4)$root, 2, "share at which the calculated added miss rate reaches the margin if all differences between behaviors are between domains, larger total")
  dr <- which(cells$drift > 0 & cells$share > 0); number("drift_added", pooled(dr, "earliest"), 3, "the same with means that drift"); number("near_p", max(near$p[near$broad_can_be_nearer]), 2, "largest p at which a broad start can have the better miss rate")
  for (q in c(.5, .72, .75)) number(sprintf("top_miss_%.0f", 100 * q), corner[ps == q], 3)
  number("cells_deciding", length(DECIDES)); number("cells_all", CELLS); number("cells_map", nrow(map_cells))
  # claims: sentences of the protocol that hold only if the sheet agrees. fill.R stops if one is FALSE
  claim("most_tests_one", sum(s1$one_tests) / sum(s1$tests) > .5 && sum(s2$one_tests) / sum(s2$tests) > .5, "in both groups most tests are of one behavior")
  claim("few_same_behavior", sum(s1$same_behavior) < .15 * sum(s1$tests), "few tests are of the behavior of the start")
  claim("no_sign_of_domains", g1("two behaviors, two domains") < 1.15 * g1("two behaviors, same domain"), "behaviors of two domains do not differ clearly more than two of the same domain")
  claim("worst_start_is_low", w$start_estimate[1L] < min(w$estimate), "the start with most misses lies below all estimates that miss it")
  claim("levels_smaller", lev[[2L]][["sd"]]^2 < SHARES[2L] * TOTALS[1L], "the levels within a review differ less than reviews of two behaviors")
  claim("pooled_below_margin", pooled(dn, "earliest") < MARGIN, "the calculated added miss rate over all relations is below the margin")
  claim("drift_adds_less", pooled(dr, "earliest") <= pooled(dn, "earliest"), "with means that drift the behaviors add no more")
  claim("broad_adds_nothing", pooled(dn, "broad") <= 0, "by calculation a broad start never misses more often than its twin")
  claim("behavior_start_few", sum(s1$behavior_start_tests) < .3 * sum(s1$tests), "a start matched by behavior scores few rows")
  claim("smoking_drives_warnings", sum(rel$added_without_smoking > MARGIN) <= 1, "without the smoking review at most one relation is above the margin")
  put(NUMBERS, "numbers.csv")
  list(now = tab, relation = rel, ready = proc.time()[[3L]])
}

# ---- gate 1 on drawn sheets ----------------------------------------------------------------------------------------
package_gate <- function() {                                   # the fast scoring equals qtp() on drawn sheets, both starts
  worst <- 0; count <- 0L; pick <- function(k, j) which(k)[j]
  use <- c(1L, pick(cells$m == Inf, 3L), pick(cells$shape == "t3", 2L), pick(cells$pool > 0, 2L), pick(cells$domains == 1, 3L), pick(cells$over == "sheet" & cells$share > 0, 3L))
  for (i in use) for (r in c("earliest", "broad")) {
    set.seed(START - i); y <- draw(WORLD[[i]], 1L)[1L, ]
    q <- data.frame(source_id = D$source_id, relation = D$relation, year = D$year, estimate = y, se = D$se)
    for (g in names(LAYOUT)) { j <- which(D$relation == g); a <- suppressWarnings(max(LAYOUT[[g]]$rule[, r], na.rm = TRUE))
      if (is.finite(a)) { q[j, "delta"] <- y[j[a]]; q[j, "delta_se"] <- D$se[j[a]]; q[j, "anchor_id"] <- D$source_id[j[a]]; q[j, "anchor_year"] <- D$year[j[a]]; q[j, "anchor_type"] <- "historical" } }
    f <- suppressWarnings(qtp(q, commitment = "provided"))$rows
    for (g in names(LAYOUT)) { l <- LAYOUT[[g]]; a <- l$rule[, r]; j <- which(D$relation == g); x <- f[j, ]
      used <- which(x$included & !is.na(x$crps)); if (!identical(used, which(!is.na(a)))) { worst <- Inf; next }; if (!length(used)) next
      Y <- matrix(y[j], 1L); t2 <- dl2(Y, l$se); s <- score(Y, l, a, t2, reference(Y, l, t2)); count <- count + length(used)
      worst <- max(worst, abs(s$z2 - x$z[used]^2), abs(s$crps - x$crps[used]), abs(s$skill - x$skill_crps[used]), abs(sqrt(t2) - x$tau[used]), na.rm = TRUE)
      if (any(is.na(s$skill) != is.na(x$skill_crps[used]))) worst <- Inf } }
  gate("1 drawn sheets: fast scoring equals qtp(), both starts (largest difference)", worst < 1e-8, worst)
  gate("1 drawn sheets: every scored row compared (count)", count == length(use) * (sum(scored("earliest")) + sum(scored("broad"))), count)
  # A t distribution with 3 df has no fourth moment, so a mean of tau2 has no useful SE. The draws themselves are tested
  set.seed(START - 99L); x <- sort(behavior_draws(2e5, 1L, "t3")); off <- max(abs(stats::pt(x * sqrt(3), 3) - stats::ppoints(length(x))))
  gate("3 long tails: the draws have the right distribution (largest distance)", off < 1.95 / sqrt(2e5), off)
}

# ---- part B: simulation --------------------------------------------------------------------------------------------
sums <- function(x, keep) {                                    # one line per sheet: count, hits, z2, crps, skill
  i <- which(keep[x$row]); if (!length(i)) return(NULL)
  cbind(n = length(i), hit = rowSums(x$z2[, i, drop = FALSE] <= C95^2), z2 = rowSums(x$z2[, i, drop = FALSE]), crps = rowSums(x$crps[, i, drop = FALSE]),
        skill = rowSums(x$skill[, i, drop = FALSE], na.rm = TRUE), ns = sum(!is.na(x$skill[1L, i])))
}
single_check <- function(Y, l, a) {                            # dev_z of qtp_check(), with tau by DL instead of Paule-Mandel
  i <- which(a == max(a, na.rm = TRUE)); if (length(i) < 3L) return(NULL)
  s <- l$se[i]; t2 <- dl2(Y[, i, drop = FALSE], s); w <- 1 / outer(t2, s^2, `+`); W <- rowSums(w); st <- a[i[1L]]
  abs(Y[, st] - rowSums(w * Y[, i, drop = FALSE]) / W) / sqrt(t2 + 1 / W + l$se[st]^2) > C95
}
run_block <- function(job) {
  set.seed(START + 1000 * job$cell + job$block, kind = "L'Ecuyer-CMRG")
  n <- job$n; sheet <- job$arm == "sheet"
  if (sheet) { w <- WORLD[[job$cell]]; L <- if (job$equal) LAYOUT_EQUAL else LAYOUT } else { x <- MAP[[job$cell - 500L]]; w <- x$world; L <- x$layout }
  Y <- draw(w, n); acc <- list(); known <- list(); checks <- list(); over_limit <- 0L; tau <- matrix(NA_real_, 3L, length(L))
  add <- function(key, x) if (!is.null(x)) acc[[key]] <<- if (is.null(acc[[key]])) x else acc[[key]] + x
  for (g in seq_along(L)) {
    l <- L[[g]]; y <- Y[, w$rel[[g]], drop = FALSE]; raw <- dl2(y, l$se, FALSE); tau[, g] <- c(n, sum(raw), sum(raw^2)); t2 <- pmax(0, raw)
    ref <- reference(y, l, t2); who <- if (l$one[1L]) "one" else "several"; both <- can_miss(l, "earliest") & can_miss(l, "broad")
    common <- !is.na(l$rule[, "earliest"]) & !is.na(l$rule[, "broad"])
    for (r in if (l$one[1L]) c("earliest", "broad") else "earliest") {
      a <- l$rule[, r]; if (all(is.na(a))) next
      s <- score(y, l, a, t2, ref); limit <- z2_limit(l, a); over_limit <- over_limit + sum(s$z2 > rep(limit[s$row], each = n) * (1 + 1e-9))
      key <- function(rows) paste(r, who, rows, sep = "|"); can <- can_miss(l, r); all <- !is.na(a)
      add(key("can miss"), sums(s, can)); add(key("all"), sums(s, all)); if (l$k >= BIG) add(key("five or more estimates"), sums(s, all))
      if (who == "one") { add(key("can miss, both starts"), sums(s, both)); if (l$k >= BIG) add(key("five or more estimates, both starts"), sums(s, common)) }
      if (sheet && who == "one" && r == "earliest") add(key(names(L)[g]), sums(s, can))
      ch <- single_check(y, l, a); k <- paste(r, who); if (!is.null(ch)) checks[[k]] <- (if (is.null(checks[[k]])) c(0, 0) else checks[[k]]) + c(n, sum(ch))
      f <- sums(score(y, l, a, max(0, plug_in(w$S[w$rel[[g]], w$rel[[g]]], l$se)), ref), can)      # tau2 at its mean: must equal the closed form
      if (!is.null(f)) known[[k]] <- (if (is.null(known[[k]])) 0 else known[[k]]) + f[, c("n", "hit", "z2")]
    }
  }
  gap <- if (sheet) { a <- acc[["earliest|several|all"]]; b <- acc[["earliest|one|all"]]; a[, "hit"] / a[, "n"] - b[, "hit"] / b[, "n"] }
  moments <- function(x) { m <- x[, c("hit", "z2", "crps", "skill")] / cbind(x[, "n"], x[, "n"], x[, "n"], pmax(1, x[, "ns"])); rbind(colSums(m), colSums(m^2)) }
  list(job = job, rates = lapply(acc, moments), rows = vapply(acc, function(x) x[1L, "n"], 1), tau = tau,
       known = lapply(known, function(x) { m <- x[, 2:3] / x[, 1]; rbind(colSums(m), colSums(m^2)) }), gap = gap, checks = checks, over = over_limit)
}

part_b <- function(A) {
  package_gate()
  jobs <- rbind(data.frame(arm = "sheet", cell = seq_along(WORLD), equal = cells$equal), data.frame(arm = "map", cell = 500L + seq_along(MAP), equal = FALSE))
  blocks <- ceiling(N / SIZE); jobs <- jobs[rep(seq_len(nrow(jobs)), each = blocks), ]; jobs$block <- rep(seq_len(blocks), length.out = nrow(jobs)); jobs$n <- SIZE
  cl <- parallel::makeCluster(WORKERS); on.exit(parallel::stopCluster(cl))
  parallel::clusterExport(cl, c("START", "C95", "BIG", "WORLD", "LAYOUT", "LAYOUT_EQUAL", "MAP", "dl2", "crps0", "reference", "score", "behavior_draws", "draw", "pair_half", "plug_in", "z2_limit", "can_miss", "sums", "single_check", "run_block"))
  out <- parallel::parLapplyLB(cl, split(jobs, seq_len(nrow(jobs))), function(j) run_block(j), chunk.size = 1L)
  cell_of <- vapply(out, function(x) x$job$cell, 1); n <- blocks * SIZE; pool <- function(i, f) Reduce(`+`, lapply(out[cell_of == i], f)); first <- function(i) out[[which(cell_of == i)[1L]]]
  rates <- do.call(rbind, lapply(sort(unique(cell_of)), function(i) do.call(rbind, lapply(names(first(i)$rates), function(key) {
    s <- pool(i, function(x) x$rates[[key]]); m <- s[1L, ] / n; sd <- sqrt(pmax(s[2L, ] / n - m^2, 0) * n / (n - 1)); p <- strsplit(key, "|", fixed = TRUE)[[1L]]
    data.frame(cell = i, rule = p[1L], starts = p[2L], rows = p[3L], per_sheet = first(i)$rows[[key]], miss = 1 - m[["hit"]], se = sd[["hit"]] / sqrt(n), z2 = m[["z2"]], crps = m[["crps"]], skill = m[["skill"]]) }))))
  sheet <- merge(cbind(cell = seq_along(WORLD), twin = TWIN, cells), rates[rates$cell < 500, ], by = "cell"); sheet <- sheet[order(sheet$cell, sheet$starts, sheet$rows, sheet$rule), ]
  find <- function(i, rule, rows, starts = "one") match(paste(i, rule, starts, rows), paste(sheet$cell, sheet$rule, sheet$starts, sheet$rows))
  t <- find(sheet$twin, sheet$rule, sheet$rows, sheet$starts); sheet$added <- sheet$miss - sheet$miss[t]; sheet$added_se <- ifelse(sheet$cell == sheet$twin, 0, sqrt(sheet$se^2 + sheet$se[t]^2)); put(sheet, "rates.csv")
  map <- merge(cbind(cell = 500L + seq_len(nrow(map_cells)), map_cells), rates[rates$cell > 500 & rates$rows == "all", setdiff(names(rates), c("rows", "starts", "rule"))], by = "cell")
  map$added <- map$miss - rates$miss[match(paste(map$cell + nrow(map_cells), "all"), paste(rates$cell, rates$rows))]
  map$calculated_miss <- vapply(map$cell - 500L, function(i) 1 - mean(calculate(MAP[[i]]$world, MAP[[i]]$layout, "earliest")$coverage), 1); put(map, "map.csv")
  seen <- A$now$coverage[2L] - A$now$coverage[3L]
  put(do.call(rbind, lapply(seq_along(WORLD), function(i) { g <- unlist(lapply(out[cell_of == i], `[[`, "gap")); data.frame(cells[i, c("world", "share", "spread")], mean_gap = mean(g), sd_gap = stats::sd(g), as_large_as_seen = mean(g >= seen - 1e-9)) })), "gap.csv")
  put(do.call(rbind, lapply(seq_along(WORLD), function(i) do.call(rbind, lapply(names(first(i)$checks), function(k) { s <- pool(i, function(x) x$checks[[k]]); data.frame(cells[i, c("world", "share", "spread")], start = k, beyond_1.96 = s[2L] / s[1L]) })))), "checks.csv")

  # gates on the simulation. Each bound lets a right program fail with a probability of about .001
  bound <- function(n) stats::qnorm(1 - .001 / (2 * n)); lay_of <- function(i) if (cells$equal[i]) LAYOUT_EQUAL else LAYOUT
  dev <- unlist(lapply(which(cells$shape != "t3" & cells$odd == 0), function(i) { s <- pool(i, function(x) x$tau); m <- s[2L, ] / s[1L, ]; w <- WORLD[[i]]; L <- lay_of(i)
    (m - vapply(seq_along(L), function(g) plug_in(w$S[w$rel[[g]], w$rel[[g]]], L[[g]]$se), 1)) / sqrt((s[3L, ] / s[1L, ] - m^2) / s[1L, ]) }))
  gate("3 the mean of the uncut DL equals statement 1 (largest |z|)", max(abs(dev)) < bound(length(dev)) + (TRY > 0), max(abs(dev)))      # few sheets and a skewed DL: a test run may be one SE further off
  dk <- do.call(rbind, lapply(which(cells$shape == "normal" & cells$odd == 0), function(i) do.call(rbind, lapply(c("earliest several", "earliest one", "broad one"), function(key) { q <- strsplit(key, " ")[[1L]]; L <- lay_of(i)
    keep <- over_rows(function(l) can_miss(l, q[1L]), L) & (if (q[2L] == "one") one_start else !one_start); f <- calculate(WORLD[[i]], L, q[1L]); f <- f[keep[f$global], ]; sd <- sd_calculated(WORLD[[i]], f)
    s <- pool(i, function(x) x$known[[key]]); m <- s[1L, ] / n; se <- sqrt(s[2L, ] / n - m^2)
    data.frame(hit = (m[[1L]] - mean(f$coverage)) / sd[[1L]] * sqrt(n), z2 = (m[[2L]] - mean(f$z2)) / sd[[2L]] * sqrt(n), sd_hit = se[[1L]] / sd[[1L]], sd_z2 = se[[2L]] / sd[[2L]]) }))))
  gate("4 tau2 at its mean: coverage and mean z2 equal statement 2 (largest |z|)", max(abs(unlist(dk[, 1:2]))) < bound(2 * nrow(dk)), max(abs(unlist(dk[, 1:2]))))
  gate("4 their SDs between sheets equal the calculated ones (largest ratio off 1)", max(abs(unlist(dk[, 3:4]) - 1)) < if (TRY) .40 else .10, max(abs(unlist(dk[, 3:4]) - 1)))
  gate("5 no z2 above the limit of statement 5 (count)", sum(vapply(out, `[[`, 1, "over")) == 0, sum(vapply(out, `[[`, 1, "over")))
  gate("6 every cell complete (blocks)", all(table(cell_of) == blocks) && length(out) == nrow(jobs) && !anyNA(rates$miss), length(out))
  off <- max(vapply(which(cells$share > 0), function(i) { a <- WORLD[[i]]; b <- WORLD[[TWIN[i]]]; max(abs(vapply(a$rel, function(j) plug_in(a$S[j, j], a$se[j]) - plug_in(b$S[j, j], b$se[j]), 1))) }, 1))
  gate("7 every cell has a twin without a difference between behaviors and with the same mean tau2 (largest difference)", all(cells$share[TWIN] == 0) && !anyNA(sheet$added) && off < 1e-8, off)
  verdict(sheet, find, A)
}

# ---- the rule of protocol.md ---------------------------------------------------------------------------------------
verdict <- function(sheet, find, A) {
  part <- function(rule, rows, name) { x <- sheet[find(DECIDES, rule, rows), ]; y <- data.frame(miss = x$miss, added = x$added, se = x$added_se, upper = x$added + 2 * x$added_se); names(y) <- paste(name, names(y), sep = "_"); y }
  v <- cbind(data.frame(cell = DECIDES, cells[DECIDES, c("world", "share", "spread")], twin = TWIN[DECIDES]), part("earliest", "can miss", "earliest"), part("earliest", "can miss, both starts", "earliest_both"),
             part("broad", "can miss", "broad"), part("broad", "can miss, both starts", "broad_both"))
  v$earliest_holds <- pmax(v$earliest_upper, v$earliest_both_upper) <= MARGIN; v$broad_holds <- pmax(v$broad_upper, v$broad_both_upper) <= MARGIN; put(v, "verdict.csv")
  what <- if (all(v$earliest_holds)) "KEEP the earliest start" else if (all(v$broad_holds)) "USE A BROADER START" else "SPLIT the relations by behavior"
  # by relation: the simulated rate decides on a warning. The calculated one stands beside it
  rel <- A$relation; each_cell <- lapply(rel$relation, function(g) sheet[find(DECIDES, "earliest", g), ])
  top <- do.call(rbind, lapply(each_cell, function(x) { j <- which.max(x$added - 2 * x$added_se); data.frame(simulated_added = x$added[j], simulated_se = x$added_se[j], simulated_world = x$world[j], simulated_share = x$share[j]) }))
  rel <- cbind(rel, top); rel$above_by_formula <- rel$warn; rel$warn <- rel$simulated_added - 2 * rel$simulated_se > MARGIN
  rel$note <- ifelse(rel$warn, "WARNING", ifelse(rel$above_by_formula, "above by formula only", "")); put(rel, "by-relation.csv")
  once <- max(rowMeans(vapply(each_cell, function(x) x$added, numeric(length(DECIDES)))))        # every relation counts once, not every row
  # the first version of the rule: a level of .075 in relations with five or more estimates, in the worlds of the first version
  five <- "five or more estimates"; get <- function(i, rule, rows) sheet$miss[find(i, rule, rows)]
  old <- function(totals) { i <- which(cells$decides & cells$first & cells$total %in% totals); up <- function(rule, rows, i) { x <- sheet[find(i, rule, rows), ]; max(x$miss + 2 * x$se) }
    if (up("earliest", five, i) <= LEVEL || up("earliest", five, i[cells$share[i] == 0]) > LEVEL) return("keep the earliest start")
    if (max(up("broad", five, i), up("broad", paste0(five, ", both starts"), i)) <= LEVEL) "broader start" else "match behaviors" }
  far <- which(cells$world == "largest possible share"); zero <- get(unique(TWIN[DECIDES]), "earliest", "can miss"); eq <- which(cells$equal & cells$share == 0)[1L]; f4 <- function(x) text_number(x, 4)
  head <- c(if (any(!GATE$passed)) "A GATE FAILED: NO VERDICT COUNTS.", if (TRY) sprintf("TEST OF THE CODE with %d sheets per cell: NO VERDICT COUNTS.", N), paste("VERDICT:", what), "",
    sprintf("A start holds in a cell if (added miss rate + 2 SE) is at most %s, on all rows that can miss and on those that can miss with both starts.", text_number(MARGIN, 3)),
    "Added miss rate: miss rate of the cell minus that of its twin. The twin has no difference between behaviors and the same mean tau2 in every relation.",
    sprintf("Earliest start: holds in %d of %d deciding cells; largest upper end %s.", sum(v$earliest_holds), nrow(v), f4(max(v$earliest_upper, v$earliest_both_upper))),
    sprintf("Broader start:  holds in %d of %d deciding cells; largest upper end %s.", sum(v$broad_holds), nrow(v), f4(max(v$broad_upper, v$broad_both_upper))), "",
    "Deciding cells. Per start: miss rate; added (SE) upper end on all rows that can miss; the same on the rows of both starts.",
    sprintf("%-39s %5s %6s | %-51s | %s", "world", "share", "total", "EARLIEST", "BROADER"))
  three <- function(a, b, c) sprintf("%6s (%s) %6s", f4(a), f4(b), f4(c))
  body <- sprintf("%-39s %5s %6s | %s; %s; %s %-5s | %s; %s; %s %s", v$world, text_number(v$share, 2), f4(v$spread),
    f4(v$earliest_miss), three(v$earliest_added, v$earliest_se, v$earliest_upper), three(v$earliest_both_added, v$earliest_both_se, v$earliest_both_upper), ifelse(v$earliest_holds, "holds", "FAILS"),
    f4(v$broad_miss), three(v$broad_added, v$broad_se, v$broad_upper), three(v$broad_both_added, v$broad_both_se, v$broad_both_upper), ifelse(v$broad_holds, "holds", "FAILS"))
  tail <- c("", sprintf("Warnings by relation: simulated added miss rate minus 2 SE above %s in a deciding cell. Shown is the cell where this value is largest.", text_number(MARGIN, 3)), "Calculated: the largest value by formula in the deciding cells with normal effects. It does not decide.",
    sprintf("%-20s %-19s p %4s  calculated %6s  simulated %6s (%s) %-39s %4s  %s", rel$relation, rel$start, text_number(rel$p, 2), f4(rel$added), f4(rel$simulated_added), f4(rel$simulated_se), rel$simulated_world, text_number(rel$simulated_share, 2), rel$note), "",
    sprintf("If every relation counts once instead of every row: largest added miss rate %s (decides nothing).", f4(once)),
    sprintf("Where the rule fails: if all differences come from whole domains, the earliest start adds %s (SE %s) with the larger total and %s (SE %s) with a total of .03 (decides nothing).", f4(sheet$added[find(far[1L], "earliest", "can miss")]), f4(sheet$added_se[find(far[1L], "earliest", "can miss")]), f4(sheet$added[find(far[2L], "earliest", "can miss")]), f4(sheet$added_se[find(far[2L], "earliest", "can miss")])), "",
    sprintf("Finding on tau: without any difference between behaviors the earliest start misses %s to %s (the twins).", f4(min(zero)), f4(max(zero))),
    sprintf("  Relations with five or more estimates: %s with the SEs of the sheet, %s with equal SEs within each relation.", f4(get(1L, "earliest", five)), f4(get(eq, "earliest", five))),
    sprintf("Under the first version of the rule (level of %s; decides nothing): %s; with the largest share added: %s.", text_number(LEVEL, 3), old(1L), old(1:2)),
    sprintf("Gates passed: %d of %d. Sheets per cell: %d. Minutes: %.1f, of these %.1f before the simulation.", sum(GATE$passed), nrow(GATE), N, (proc.time()[[3L]] - began) / 60, (A$ready - began) / 60))
  text <- c(head, body, tail); writeLines(text, file.path(dest, "verdict.txt")); cat(text, sep = "\n")
}

if (!interactive()) {
  A <- part_a()
  if (!ONLY_A) part_b(A)
  put(GATE, "gates.csv"); print(GATE, right = FALSE)
  if (ONLY_A) cat(sprintf("Part A is ready after %.1f minutes. Now run fill.R.\n", (proc.time()[[3L]] - began) / 60))
  if (any(!GATE$passed)) quit(status = 1L)
}
