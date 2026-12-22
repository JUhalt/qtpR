# Were the warnings of ref_coverage_narrow in sound programs wrong? Made after the run, so exploratory: see RECORD.md.
# It makes the programs with such a warning again, with the functions of run.R and the same random numbers, and compares
# the estimated tau of the relation with the true one. Usage, from the repository root, with OUT of the full run
# (about 5 minutes): Rscript studies/sim8-check-severity/report/ref-coverage.R OUT
full_run <- commandArgs(TRUE)[1]; here <- "studies/sim8-check-severity"
stopifnot(file.exists(file.path(full_run, "cells.csv")))
code <- readLines(file.path(here, "run.R"))
scratch <- tempfile(); dir.create(scratch)
commandArgs <- function(...) c("full", scratch, "1")         # run.R reads its arguments; it writes nothing here
eval(parse(text = code[seq_len(grep("^# ---- run ---", code) - 1L)]))
suppressMessages(pkgload::load_all(".", quiet = TRUE))
done <- utils::read.csv(file.path(full_run, "cells.csv"))
x <- do.call(rbind, lapply(list.files(file.path(full_run, "chunks"), full.names = TRUE), utils::read.csv))
x <- x[x$cell %in% done$cell[done$role == "null"] & x$ref_narrow %in% TRUE, ]
x$layout <- done$layout[match(x$cell, done$cell)]
x <- x[x$layout %in% c("tpb", "uneven-se"), ]                # the two layouts with .05 or more
th <- qtp_check_thresholds()

# The relations in which the reference's intervals get a warning for being too narrow (as in qtp_check())
warned <- function(d) {
  sd <- sqrt(d$se^2 + d$ref_delta_se^2 + d$tau^2); id <- function(v) sprintf("%.15g", v)
  cv <- chk_coverage((d$estimate - d$ref_delta) / sd, d$relation, "reference", sd, d$ref_delta_se,
                     paste(d$relation, id(d$ref_delta), id(d$ref_delta_se)))
  cv$verdict <- ifelse(cv$n >= th$cov_min_n, chk_verdict_joint(cv, th$cov_p), NA_character_)
  cv <- chk_coverage_holm(cv, th$cov_min_n)
  cv$group[cv$verdict %in% "too narrow" & cv$n >= th$cov_warn_n & cv$p_narrow_holm < th$cov_p]
}
# The share of later results that the 95% intervals of relation k really cover: later results have mean mu and SD own
real <- function(L, d, relations) vapply(relations, function(k) {
  i <- L$scored[L$rel[L$scored] == k & !is.na(d$ref_delta[L$scored])]
  half <- stats::qnorm(.975) * sqrt(d$se[i]^2 + d$ref_delta_se[i]^2 + d$tau[i]^2); e <- d$ref_delta[i] - L$mu[k]
  mean(stats::pnorm((e + half) / L$own[i]) - stats::pnorm((e - half) / L$own[i]))
}, 0)
res <- do.call(rbind, lapply(split(x, x$layout), function(u) {
  L <- make_layout(layouts[layouts$layout == u$layout[1L], ]); tau <- L$tau[L$rel]
  do.call(rbind, lapply(sort(u$program), function(p) {
    f <- refit(L, simulate(L, "none", p)); d <- f$rows
    t <- score_rows(d, tau, d$tau_source, rep(TRUE, nrow(d)))                              # the same data, true tau
    use <- function(d) { d <- d[L$scored, ]; d[!is.na(d$ref_delta), ] }
    w <- warned(use(d)); r <- match(w, L$names)
    data.frame(layout = u$layout[1L], program = p, relation = w, tau_true = L$tau[r], tau_fit = d$tau[match(w, d$relation)],
               coverage = real(L, d, r), warned_with_true_tau = w %in% warned(use(t)))
  }))
}))
utils::write.csv(res, file.path(here, "report", "ref-coverage.csv"), row.names = FALSE)
for (l in unique(res$layout)) {
  d <- res[res$layout == l, ]; q <- function(v) paste(sprintf("%.2f", stats::quantile(v, c(0, .5, 1))), collapse = ", ")
  cat(sprintf("%s: %d programs, %d relations with a warning; with the true tau: %d\n", l, length(unique(d$program)), nrow(d),
              sum(d$warned_with_true_tau)),
      sprintf(" tau over the true tau (min, median, max): %s; below 1 in %d\n", q(d$tau_fit / d$tau_true), sum(d$tau_fit < d$tau_true)),
      sprintf(" real coverage of the 95%% intervals (min, median, max): %s; below .90 in %d\n", q(d$coverage), sum(d$coverage < .9)), sep = "")
}

# The base rate: the same figure for every relation with 10 or more such rows, in programs 1 to 500 of sim8
base <- do.call(rbind, lapply(unique(res$layout), function(l) {
  L <- make_layout(layouts[layouts$layout == l, ]); tau <- L$tau[L$rel]
  do.call(rbind, lapply(1:500, function(p) {
    f <- refit(L, simulate(L, "none", p)); d <- f$rows; t <- score_rows(d, tau, d$tau_source, rep(TRUE, nrow(d)))
    n <- tabulate(L$rel[L$scored][!is.na(d$ref_delta[L$scored])], length(L$names)); k <- which(n >= th$cov_warn_n)
    data.frame(layout = l, program = p, relations = length(k), below_90 = sum(real(L, d, k) < .9), below_90_true_tau = sum(real(L, t, k) < .9),
               warned = p %in% res$program[res$layout == l])
  }))
}))
utils::write.csv(base, file.path(here, "report", "ref-coverage-base.csv"), row.names = FALSE)
for (l in unique(base$layout)) {
  d <- base[base$layout == l, ]
  cat(sprintf("%s, all programs: %.3f of the relations really cover less than .90 (%.3f with the true tau); programs without the warning that have such a relation: %.3f\n",
              l, sum(d$below_90) / sum(d$relations), sum(d$below_90_true_tau) / sum(d$relations), mean(d$below_90[!d$warned] > 0)))
}
