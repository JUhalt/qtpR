# sim11-small-relations: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim11-small-relations/run.R OUT [workers]
# Writes OUT/shares.csv and OUT/verdict.txt. SIM11_TRY = programs per layout, for a test of the code with other programs.
args <- commandArgs(TRUE); dest <- args[1]; cores <- if (length(args) > 1) as.integer(args[2]) else 4L
stopifnot(!is.na(dest)); dir.create(dest, showWarnings = FALSE, recursive = TRUE)
TRY <- as.integer(Sys.getenv("SIM11_TRY", "0")); K11 <- c(2L, 3L, 4L, 5L, 8L)
N1 <- if (TRY) TRY else 3000L; N2 <- if (TRY) 2L * TRY else 20000L; NT <- if (TRY) c(TRY, TRY) else c(4000L, 2000L)
START11 <- if (TRY) 5e5L else 0L

grid <- expand.grid(k = c(2L, 3L, 4L, 5L, 8L), R = c(1L, 2L, 4L, 8L), tau = c(0, .05, .15), se = c("uneven", "one-se"),
                    source = c("across", "pairs"), stringsAsFactors = FALSE)
grid <- grid[!(grid$R == 1L & grid$source == "across"), ]
LAY11 <- c(lapply(seq_len(nrow(grid)), function(i) { g <- grid[i, ]
  list(name = sprintf("R%d-k%d-tau%s-%s-%s", g$R, g$k, g$tau, g$se, g$source), k = rep(g$k, g$R), tau = g$tau, se = g$se, source = g$source) }),
  unlist(lapply(c(.05, .15), function(t) lapply(list(a = c(2, 2, 2, 2, 5, 5), b = c(2, 3, 4, 5, 8, 12), c = c(2, 2, 3, 3, 4, 4, 5, 5)), function(k)
    list(name = sprintf("mixed-%s-tau%s", paste(k, collapse = "."), t), k = as.integer(k), tau = t, se = "uneven", source = "across"))), recursive = FALSE))
names(LAY11) <- NULL

draw11 <- function(l, i) {                                  # program i of layout l: independent rows
  L <- LAY11[[l]]; set.seed(START11 + i, kind = "L'Ecuyer-CMRG"); stats::runif(l)
  j <- sequence(L$k); source <- if (L$source == "pairs") (j + 1L) %/% 2L else j
  se <- if (L$se == "uneven") unlist(lapply(L$k, function(k) sample(seq(.005, .10, length.out = k)))) else
    seq(.04, .12, length.out = max(source))[source]
  relation <- rep(seq_along(L$k), L$k)
  data.frame(relation, source, j, se, y = stats::rnorm(length(se), 0, sqrt(L$tau^2 + se^2)))
}
taus11 <- function(d) vapply(split(seq_along(d$y), d$relation), function(r) sqrt(tau2_estimate(d$y[r], d$se[r]^2, "DL")), 0)
tests11 <- function(y, sd, source, relation, k) vapply(K11, function(m) {    # E(K) for each K; k: estimates behind the tau of a row
  use <- k >= m
  if (!any(use)) return(NA_real_)
  # the rows of one source in each relation: icc_z does not test
  if (!anyDuplicated(unique(data.frame(relation, source)[use, ])$relation)) return(NA_real_)
  chk_source_f(y[use], sd[use], source[use], relation[use])[["p"]]
}, 0)
chunk11 <- function(t) {
  L <- LAY11[[t$l]]; k <- rep(L$k, L$k); n <- length(K11)
  hits <- vapply(t$from:t$to, function(i) tryCatch({
    d <- draw11(t$l, i); sd <- sqrt(taus11(d)[d$relation]^2 + d$se^2); later <- d$j > 1L
    p <- c(tests11(d$y, sd, d$source, d$relation, k), tests11(d$y[later], sd[later], d$source[later], d$relation[later], k[later]))
    c(!is.na(p) & p < .025, is.na(p), 0) }, error = function(e) c(rep(0, 4 * n), 1)), numeric(4L * n + 1L))
  s <- rowSums(hits)
  data.frame(l = t$l, scored = rep(c("all", "later"), each = n), K = K11, programs = ncol(hits), hits = s[seq_len(2L * n)],
             none = s[2L * n + seq_len(2L * n)], errors = s[4L * n + 1L])
}
gate11 <- function(l) all(vapply(1:20, function(i) {
  d <- draw11(l, 9e5L + i)
  s <- data.frame(source_id = paste0("s", d$source), relation = paste0("r", 100 + d$relation), year = 2000 + d$j, estimate = d$y, se = d$se,
                  delta = 0, delta_se = 0, anchor_type = "theory_derived", row = seq_len(nrow(d)))
  f <- suppressWarnings(qtp(s, "provided"))$rows
  max(abs(f$tau[order(f$row)] - taus11(d)[d$relation])) < 1e-10
}, NA))
tpb_setup <- function() {                                    # the functions and layouts of sim10
  e <- parse("studies/sim10-dependence-test/run.R")
  keep <- vapply(e, function(x) is.call(x) && identical(x[[1L]], as.name("<-")) && (as.character(x[[2L]])[1L] %in%
                   c("ONE_SE", "setup", "sds", "test_e", "draw")), NA)
  for (x in e[keep]) eval(x, globalenv())
  setup(); NULL
}
tpb <- function(t) do.call(rbind, lapply(t$from:t$to, function(i) {
  L <- LAY[["tpb"]]; x <- draw(L, t$arm, i); s <- sds(L, x); d <- L$sheet[L$scored, ]
  k <- as.vector(table(L$fit$rows$relation)[as.character(d$relation)])
  p <- tests11(x$y[L$scored], s$own[L$scored], d$source_id, d$relation, k)
  data.frame(arm = t$arm, K = K11, p = p, sim10 = test_e(L, x, s))
}))

cl <- parallel::makePSOCKcluster(cores)
invisible(parallel::clusterCall(cl, function(d) { setwd(d); NULL }, getwd()))
parallel::clusterExport(cl, c("K11", "START11", "LAY11", "draw11", "taus11", "tests11", "chunk11", "gate11", "tpb_setup", "tpb"))
invisible(parallel::clusterEvalQ(cl, { tpb_setup(); for (f in c("tau2_estimate", "chk_source_f")) assign(f, getFromNamespace(f, "qtpR")); NULL }))
plan <- function(l, from, to) do.call(rbind, lapply(l, function(l) { a <- seq(from, to, by = 500L); data.frame(l = l, from = a, to = pmin(a + 499L, to)) }))
work <- function(t, f) do.call(rbind, parallel::clusterApplyLB(cl, split(t, seq_len(nrow(t))), f))
total <- function(x) { a <- stats::aggregate(cbind(programs, hits, none, errors) ~ l + scored + K, x, sum); a$share <- a$hits / a$programs
  a$se <- sqrt(a$share * (1 - a$share) / a$programs); a$smallest <- vapply(LAY11[a$l], function(L) min(L$k), 0); a }
mixed <- which(startsWith(vapply(LAY11, `[[`, "", "name"), "mixed"))
g1 <- all(unlist(parallel::clusterApplyLB(cl, mixed, gate11)))
size <- vapply(LAY11, function(L) sum(L$k), 0)
x <- work(plan(order(-size), 1L, N1), chunk11); a <- total(x)
counts <- function(a) a$smallest >= a$K | a$l %in% mixed     # the layouts that decide about E(K)
more <- unique(a$l[counts(a) & abs(a$share - .05) <= 2 * a$se])
if (length(more)) { x <- rbind(x, work(plan(more, N1 + 1L, N2), chunk11)); a <- total(x) }
one <- function(arm, n) { b <- seq(80001L, 80000L + n, by = 100L); data.frame(arm = arm, from = b, to = pmin(b + 99L, 80000L + n)) }
if (TRY) one <- function(arm, n) data.frame(arm = arm, from = 95001L, to = 95000L + n)
z <- work(rbind(one("none", NT[1L]), one("source", NT[2L])), tpb); parallel::stopCluster(cl)

a$layout <- vapply(LAY11[a$l], `[[`, "", "name"); a <- a[order(a$K, a$l, a$scored), ]
utils::write.csv(a[c("layout", "scored", "K", "programs", "share", "se", "none", "errors")], file.path(dest, "shares.csv"), row.names = FALSE)
b <- do.call(rbind, lapply(split(z, list(z$K, z$arm)), function(v) { m <- mean(!is.na(v$p) & v$p < .025)
  data.frame(arm = v$arm[1L], K = v$K[1L], programs = nrow(v), share = m, se = sqrt(m * (1 - m) / nrow(v))) })); rownames(b) <- NULL
utils::write.csv(b, file.path(dest, "tpb.csv"), row.names = FALSE)
sink(file.path(dest, "verdict.txt"), split = TRUE); options(width = 150)
g2 <- with(z[z$K == 2L, ], identical(is.na(p), is.na(sim10)) && all(abs(p - sim10) < 1e-10, na.rm = TRUE)); g3 <- !sum(a$errors)
for (g in list(list("1, tau of qtp()", g1), list("2, E(2) as in sim10", g2), list("3, no errors", g3)))
  cat("Gate ", g[[1L]], ": ", if (g[[2L]]) "passed" else "FAILED, the run is void", "\n", sep = "")
cat(sum(a$programs[a$K == 2L & a$scored == "all"]), "programs in", length(LAY11), "layouts,", length(more), "of them in stage 2\n")
d <- a[counts(a), ]; dn <- b[b$arm == "none", ]; ds <- b[b$arm == "source", ]
r <- do.call(rbind, lapply(K11, function(m) { v <- d[d$K == m, ]; w <- v[which.max(v$share + 2 * v$se), ]; n <- dn[dn$K == m, ]
  data.frame(K = m, layouts = length(unique(v$l)), largest = w$share, se = w$se, upper = w$share + 2 * w$se, where = paste(w$layout, w$scored),
             tpb = n$share, tpb_upper = n$share + 2 * n$se, found = ds$share[ds$K == m], level = max(w$share + 2 * w$se, n$share + 2 * n$se) <= .05,
             finds = ds$share[ds$K == m] >= .9 * ds$share[ds$K == 2L]) }))
cat("\nLargest share of p < .025 with independent rows\n"); print(format(r, digits = 3), row.names = FALSE)
cat("\nThe ten largest shares for each K\n")
for (m in K11) { v <- d[d$K == m, ]; print(format(utils::head(v[order(-v$share), c("K", "layout", "scored", "programs", "share", "se")], 10L), digits = 3), row.names = FALSE) }
ok <- r$K[r$level & r$finds]
cat("\nRECORD:", if (!(g1 && g2 && g3)) "void" else if (length(ok)) paste0("rule 1, K = ", min(ok)) else "rule 2", "\n"); sink()
