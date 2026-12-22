# sim10-dependence-test: see protocol.md. Usage, from the repository root:
#   Rscript studies/sim10-dependence-test/run.R SIM8OUT OUT [workers]
# SIM8OUT is the output folder of sim8's full run (for gate 3). Writes OUT/programs.csv and OUT/verdict.txt.
args <- commandArgs(TRUE); sim8 <- args[1]; dest <- args[2]; cores <- if (length(args) > 2) as.integer(args[3]) else 4L
stopifnot(file.exists(file.path(sim8, "cells.csv")), !is.na(dest)); dir.create(dest, showWarnings = FALSE, recursive = TRUE)
N <- c(none = 10000L, source = 2000L, `small-study` = 2000L)
if (nzchar(Sys.getenv("SIM10_TRY"))) N[] <- as.integer(Sys.getenv("SIM10_TRY"))      # a test of the code, with other programs
FROM <- if (nzchar(Sys.getenv("SIM10_TRY"))) 70000L else 20000L
ONE_SE <- data.frame(layout = sprintf("one-se-R%d-tau%s", rep(c(4L, 16L), each = 3L), c("0", ".05", ".15")),
                     R = rep(c(4L, 16L), each = 3L), k = 12L, tau = c(0, .05, .15), kind = "one-se", id = 101:106)

setup <- function() {                                        # in a worker: sim8's own functions, then the layouts
  scratch <- tempfile(); dir.create(scratch)
  assign("commandArgs", function(...) c("full", scratch, "1"), globalenv())
  code <- readLines("studies/sim8-check-severity/run.R")
  eval(parse(text = code[seq_len(grep("^# ---- run ---", code) - 1L)]), globalenv())
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  plain <- synthetic
  one_se <- function(R, k, tau, kind) {                      # row j of every relation comes from a source with SE j
    d <- plain(R, k, tau, if (kind == "one-se") "plain" else kind)
    if (kind == "one-se") {
      d$se <- rep(seq(.02, .15, length.out = k), R)
      d$delta_se <- rep(d$se[seq(1L, R * k, by = k)], each = k)
      stopifnot(all(tapply(d$se, d$source_id, function(v) length(unique(v))) == 1L))
    }
    d
  }
  assign("plain", plain, globalenv()); environment(one_se) <- globalenv(); assign("synthetic", one_se, globalenv())
  all <- rbind(layouts, ONE_SE[names(layouts)])
  assign("LAY", stats::setNames(lapply(split(all, all$id), make_layout), all$layout[order(all$id)]), globalenv())
  NULL
}
# Tau and the SDs of the fit that qtp() gives on these estimates. They take no commitment, so that the arms
# none and bias share them. Gate 1 compares them with the full fit.
sds <- function(L, x) {
  d <- L$fit$rows; d$estimate <- x$y; d$se <- x$se
  tau <- tau_rows(d, rep(TRUE, nrow(d)), "relation", "DL")$tau
  own <- sqrt(tau^2 + x$se^2); com <- ifelse(is.na(L$first), 0, own[L$first])[L$rel]
  list(own = own, pred = sqrt(own^2 + com^2))
}
test_z <- function(L, x, s) f_test(L, ((x$y - x$delta) / s$pred)[L$scored])
test_e <- function(L, x, s) {
  d <- L$sheet[L$scored, ]
  chk_source_f(x$y[L$scored], s$own[L$scored], d$source_id, d$relation)[["p"]]
}
draw <- function(L, arm, p) {
  x <- simulate(L, if (arm == "small-study") "none" else arm, p)
  if (arm == "small-study") { x$y <- x$y + x$se; x$delta <- ifelse(is.na(L$first), L$mu, x$y[L$first])[L$rel] }
  x
}
chunk <- function(t) do.call(rbind, lapply(t$from:t$to, function(p) {
  L <- LAY[[t$layout]]; arms <- if (t$arm == "none") c("none", "bias") else t$arm
  v <- tryCatch({
    x <- lapply(arms, function(a) draw(L, a, p))
    # the same rows in both arms, so tau and E are computed once (gate 2)
    stopifnot(identical(x[[1L]][c("y", "se")], x[[length(x)]][c("y", "se")]))
    s <- sds(L, x[[1L]])
    data.frame(Z = vapply(x, function(x) test_z(L, x, s), 0), E = test_e(L, x[[1L]], s))
  }, error = function(e) data.frame(Z = rep(NaN, length(arms)), E = NaN))
  data.frame(layout = t$layout, arm = arms, program = p, v)
}))
# Gate 1: tau, z and E of the full fit against the short way above, and E against two linear models
against_lm <- function(t) {
  L <- LAY[[t$layout]]; x <- draw(L, t$arm, 60000L + t$i); s <- sds(L, x)
  d <- refit(L, x)$rows[L$scored, ]; sd <- sqrt(d$se^2 + d$tau^2)
  near <- function(a, b) identical(is.na(a), is.na(b)) && all(abs(a - b) < 1e-10, na.rm = TRUE)
  if (!near(s$own[L$scored], sd) || !near(s$pred[L$scored], d$pred_sd) || !near(f_test(L, d$z), test_z(L, x, s)) ||
      !near(chk_source_f(d$estimate, sd, d$source_id, d$relation)[["p"]], test_e(L, x, s))) return(FALSE)
  h <- droplevels(data.frame(x = d$estimate / sd, w = 1 / sd, r = factor(d$relation), s = factor(d$source_id)))
  a <- stats::lm(x ~ w:r, h); b <- stats::lm(x ~ w:r + s, h)
  e <- chk_source_f(d$estimate, sd, d$source_id, d$relation)
  df <- c(a$df.residual - b$df.residual, b$df.residual)
  if (df[1L] < 1 || df[2L] < 1) return(is.na(e[["p"]]))
  f <- ((sum(stats::resid(a)^2) - sum(stats::resid(b)^2)) / df[1L]) / (sum(stats::resid(b)^2) / df[2L])
  p <- stats::pf(f, df[1L], df[2L], lower.tail = FALSE)
  all(e[c("df1", "df2")] == df) && abs(e[["f"]] / f - 1) < 1e-6 && abs(e[["p"]] - p) < 1e-6
}

cl <- parallel::makePSOCKcluster(cores)
parallel::clusterCall(cl, function(d) { setwd(d); NULL }, getwd())
parallel::clusterExport(cl, c("ONE_SE", "setup", "sds", "test_z", "test_e", "draw", "chunk", "against_lm"))
invisible(parallel::clusterEvalQ(cl, { setup(); NULL }))
layout <- parallel::clusterEvalQ(cl[1L], names(LAY))[[1L]]; stopifnot(length(layout) == 24L)
arms <- rbind(data.frame(layout = layout, arm = "none"),
              data.frame(layout = c("tpb", "R4-k12-tau.15", "one-se-R16-tau.05"), arm = "source"),
              data.frame(layout = c("tpb", "one-se-R16-tau.05"), arm = "small-study"))
g1 <- rbind(arms, data.frame(layout = layout, arm = "bias")); g1$i <- seq_len(nrow(g1))
gate1 <- all(unlist(parallel::clusterApplyLB(cl, split(g1, g1$i), against_lm)))
todo <- do.call(rbind, lapply(seq_len(nrow(arms)), function(i) {
  n <- N[[arms$arm[i]]]; from <- seq(1L, n, by = 250L)
  data.frame(arms[i, ], from = FROM + from, to = FROM + pmin(from + 249L, n), row.names = NULL)
}))
todo <- rbind(todo, data.frame(layout = c("tpb", "R16-k12-tau.15"), arm = "none", from = 1L, to = 100L))   # gate 3
x <- do.call(rbind, parallel::clusterApplyLB(cl, split(todo, seq_len(nrow(todo))), chunk))
parallel::stopCluster(cl)
x <- x[order(match(x$layout, layout), x$arm, x$program), ]
utils::write.csv(x, file.path(dest, "programs.csv"), row.names = FALSE)

sink(file.path(dest, "verdict.txt"), split = TRUE); options(width = 150)
again <- x[x$program <= 100L & x$arm == "none", ]
cells <- utils::read.csv(file.path(sim8, "cells.csv"))
old <- do.call(rbind, lapply(unique(again$layout), function(l) {
  f <- list.files(file.path(sim8, "chunks"), sprintf("^cell%02d-.*csv$", cells$cell[cells$role == "null" & cells$layout == l]), full.names = TRUE)
  o <- do.call(rbind, lapply(f, utils::read.csv)); o <- o[order(o$program), ][1:100, ]; data.frame(layout = l, program = o$program, f_p = o$f_p)
}))
gate3 <- nrow(old) == 200L && identical(paste(old$layout, old$program), paste(again$layout, again$program)) && all(abs(old$f_p - again$Z) < 1e-8)
x <- x[x$program > 100L, ]
none <- x[x$arm == "none", ]; bias <- x[x$arm == "bias", ]
gate2 <- identical(paste(none$layout, none$program), paste(bias$layout, bias$program)) && identical(none$E, bias$E)
planned <- stats::setNames(c(N, N[["none"]]), c(names(N), "bias"))
complete <- all(table(paste(x$layout, x$arm))[unique(paste(x$layout, x$arm))] == planned[x$arm[!duplicated(paste(x$layout, x$arm))]])
for (g in list(c("1, the full fit and two linear models", gate1), c("2, one E for both arms", gate2), c("3, Z as in sim8", gate3), c("complete", complete)))
  cat("Gate ", g[1L], ": ", if (g[2L] == "TRUE") "passed" else "FAILED, the run is void", "\n", sep = "")
errors <- is.nan(x$Z) | is.nan(x$E); cat(sum(errors), "of", nrow(x), "programs stopped with an error\n\n")
share <- function(v, arm, t) { p <- v[[t]]; pass <- ifelse(is.nan(p), arm != "source", !is.na(p) & p < .025); m <- mean(pass); c(m, sqrt(m * (1 - m) / length(pass))) }
tab <- do.call(rbind, lapply(split(x, factor(paste(x$arm, x$layout), unique(paste(x$arm, x$layout)))), function(v) {
  z <- share(v, v$arm[1L], "Z"); e <- share(v, v$arm[1L], "E")
  data.frame(arm = v$arm[1L], layout = v$layout[1L], programs = nrow(v), Z = z[1L], Z_se = z[2L], E = e[1L], E_se = e[2L], untested = sum(is.na(v$E) & !is.nan(v$E)))
}))
tab <- tab[order(match(tab$arm, c("none", "bias", "source", "small-study"))), ]; rownames(tab) <- NULL
utils::write.csv(tab, file.path(dest, "shares.csv"), row.names = FALSE); print(format(tab, digits = 3), row.names = FALSE)
level <- tab$arm %in% c("none", "bias"); tpb <- tab$arm == "source" & tab$layout == "tpb"
meets <- function(t) all(tab[[t]][level] + 2 * tab[[paste0(t, "_se")]][level] <= .05)
fails <- function(t) any(tab[[t]][level] - 2 * tab[[paste0(t, "_se")]][level] > .05)
c2 <- tab$E[tpb] - 2 * tab$E_se[tpb] >= .80
cat(sprintf("\nC1: Z %s; E %s. C2, E: %s\n", if (meets("Z")) "meets it" else if (fails("Z")) "fails" else "unresolved",
            if (meets("E")) "meets it" else if (fails("E")) "fails" else "unresolved", if (c2) "met" else "missed"))
cat("RECORD:", if (!(gate1 && gate2 && gate3 && complete)) "void" else if (meets("Z")) "keep Z" else if (meets("E") && c2)
  "E replaces Z, and icc_z may warn where it may now" else "icc_z gives at most a note, with E as its figure", "\n")
sink()
