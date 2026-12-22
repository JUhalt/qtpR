# Applies the decision rule of protocol.md, section 6. Usage: Rscript verdict.R OUT
# Reads the chunks that run.R left in OUT and writes OUT/verdict/.
out <- commandArgs(TRUE)[1]
stopifnot(file.exists(file.path(out, "cells.csv")))
dir <- file.path(out, "verdict"); dir.create(dir, showWarnings = FALSE)
cells <- utils::read.csv(file.path(out, "cells.csv"), stringsAsFactors = FALSE)
id <- readLines(file.path(out, "run-id.txt")); pilot <- grepl("pilot", id[1L])
l <- lapply(list.files(file.path(out, "chunks"), "[.]csv$", full.names = TRUE), utils::read.csv, stringsAsFactors = FALSE)
n <- unique(unlist(lapply(l, names)))
x <- do.call(rbind, lapply(l, function(d) { d[setdiff(n, names(d))] <- NA; d[n] }))
x <- x[order(x$cell, x$program), ]
x$bad <- !is.na(x$failed) & nzchar(x$failed)               # a blank column is read as NA
x$target <- ifelse(is.na(x$target) | !nzchar(x$target), "all", x$target)
save <- function(d, name) utils::write.csv(d, file.path(dir, paste0(name, ".csv")), row.names = FALSE)
sink(file.path(dir, "verdict.txt"), split = TRUE)
options(width = 200)
if (pilot) cat("PILOT: a test of the code. Nothing below is a record.\n\n")
cat(id, "", sep = "\n")

# ---- gates (section 7) ---------------------------------------------------------
fail <- character()
gate <- function(ok, text, waive = FALSE) {
  cat(if (waive) "waived " else if (isTRUE(ok)) "passed " else "FAILED ", text, "\n")
  if (!waive && !isTRUE(ok)) fail <<- c(fail, text)
}
ok <- file.path(out, "check-passed.txt")
gate(file.exists(ok) && identical(paste("code:", readLines(ok, 1L)), id[2L]), "G1 the code check passed for the code of this run")
full <- c(null = 3000L, arm = 500L, `arm-small` = 500L)
gate(nrow(cells) == 30L && all(cells$N == full[cells$role]), "G2 design: 30 cells at full size", pilot)
gate(identical(paste(x$cell, x$program), unlist(Map(function(c, n) paste(c, seq_len(n)), cells$cell, cells$N))),
     "G2 complete: every planned program is there once")
lost <- tapply(x$bad, factor(x$cell, cells$cell), mean)
gate(all(lost <= .005), sprintf("G2 at most .005 of the programs of a cell stopped with an error (largest share %.4f, %d programs in all)",
                                max(lost), sum(x$bad)))
# Which figures a program has (protocol, section 4.3): every sound program has those of the two open checks, the
# first FULL of a cell and all programs with a violation have the others as well
FULL <- if (pilot) 2L else 500L
arm <- cells$arm[x$cell]; x$every <- arm != "none" | x$program <= FULL
ROWS <- c("all_c", "all_r"); COV <- c("cov_narrow", "cov_wide", "ref_narrow", "ref_wide")
MORE <- c("pit_r", "med_r", "dl", "ratio", "inf", "out_dl", "max_ratio", "max_loo", "hit_dl", "hit_ratio", "hit_inf")
has <- list(x$every, x$every & (arm == "source" | arm == "none" & cells$layout[x$cell] %in% c("tpb", "R4-k12-tau.15")),
            x$every & arm %in% c("none", "source"))
there <- function(cols, ok) all(!is.na(x[ok & !x$bad, cols])) && all(is.na(x[!ok & !x$bad, cols]))
gate(there(setdiff(names(x), c("target", "failed", MORE, ROWS, COV)), rep(TRUE, nrow(x))) && there(MORE, has[[1L]]) &&
       there(ROWS, has[[2L]]) && there(COV, has[[3L]]) && all((x$target != "all")[!x$bad] == (arm == "wrong-row")[!x$bad]),
     "G2 complete: every figure is there where it is planned, and only there")
good <- x[!x$bad, ]
cur <- function(d) list(pit_c = d$med_c < .05, pit_r = d$med_r < .05, tails_c = d$tail_c > .05 + 1e-12,
                        tails_r = d$tail_r > .05 + 1e-12, icc = d$deff > 2, dl = d$out_dl > 0,
                        ratio = d$max_ratio > log(1.5), inf = d$max_loo > log(1.5))
gate(all(mapply(function(a, b) identical(a > 0, b), good[names(cur(good))], cur(good))),
     "G3 every finding past a cut-off agrees with the stored figure")
o <- do.call(rbind, lapply(which(cells$role == "null"), function(c) {
  d <- good[good$cell == cells$cell[c], ]; se <- function(v) stats::sd(v) / sqrt(length(v))
  data.frame(layout = cells$layout[c], coverage = mean(d$true_cov), off_cov = (mean(d$true_cov) - .95) / se(d$true_cov),
             z2 = mean(d$true_z2), off_z2 = (mean(d$true_z2) - 1) / se(d$true_z2))
}))
save(o, "truth-check")
gate(all(abs(c(o$off_cov, o$off_z2)) <= 4), "G4 under the true tau the sound programs are calibrated (4 Monte Carlo SEs)", pilot)
if (length(fail)) { cat("\nRECORD: VOID\n"); sink(); quit(status = 2) }

# ---- the rules of each check (section 5) -----------------------------------------
# A failed program counts against the check: as past the cut-off in a sound cell, as not found in the others.
# A sound program without the figure of a check is missing for that check.
OPEN <- c("pit_commitment", "icc_z"); EVERY_PROGRAM <- c(OPEN, "tails")
fired <- function(d, lost, on_target = FALSE) {
  a <- cur(d)
  f <- list(pit_commitment = list(CUR = a$pit_c, ALT = 2 * d$med_c < .05),
            icc_z = list(CUR = a$icc, ALT = d$f_p < .025),
            pit_reference = list(CUR = a$pit_r, ALT = 2 * d$med_r < .05),
            tails = list(CUR = if (on_target) a$tails_c else a$tails_c | a$tails_r),
            tau_dl_outside_ci = list(CUR = if (on_target) d$hit_dl > 0 else a$dl),
            tau_estimator_ratio = list(CUR = if (on_target) d$hit_ratio > 0 else a$ratio),
            tau_influential_row = list(CUR = if (on_target) d$hit_inf > 0 else a$inf))
  Map(function(k, r) lapply(r, function(v) { v[d$bad] <- lost; if (!k %in% EVERY_PROGRAM) v[!d$every] <- NA; v }), names(f), f)
}
TARGET <- c(pit_commitment = "bias", icc_z = "source", pit_reference = "heavy", tails = "narrow",
            tau_dl_outside_ci = "wrong-row", tau_estimator_ratio = "wrong-row", tau_influential_row = "wrong-row")
GROUP <- c(pit_commitment = "calibration", icc_z = "dependence", pit_reference = "calibration", tails = "calibration",
           tau_dl_outside_ci = "heterogeneity", tau_estimator_ratio = "heterogeneity", tau_influential_row = "heterogeneity")
COVER <- c(coverage_narrow = "cov_narrow", coverage_wide = "cov_wide", ref_coverage_narrow = "ref_narrow", ref_coverage_wide = "ref_wide")
checks <- names(TARGET)
rate <- function(v) { v <- v[!is.na(v)]; c(rate = mean(v), se = sqrt(mean(v) * (1 - mean(v)) / length(v)), n = length(v)) }
below <- function(r, b) if (r[[1L]] + 2 * r[[2L]] <= b) "yes" else if (r[[1L]] - 2 * r[[2L]] > b) "no" else "unresolved"
above <- function(r, b) if (anyNA(r)) "unresolved" else if (r[[1L]] - 2 * r[[2L]] >= b) "yes" else if (r[[1L]] + 2 * r[[2L]] < b) "no" else "unresolved"
all3 <- function(s) if (any(s == "no")) "no" else if (any(s == "unresolved")) "unresolved" else "yes"
of <- function(layout, arm) x[x$cell %in% cells$cell[cells$layout == layout & cells$arm == arm], ]
nulls <- cells$layout[cells$role == "null"]; SMALL <- cells$layout[cells$role == "arm-small"][1L]; ARMS <- unique(cells$arm[cells$role == "arm"])

# C1: rare by chance, in every sound layout. The coverage checks, which can warn now, are measured the same way
c1 <- do.call(rbind, lapply(nulls, function(l) { d <- of(l, "none"); f <- fired(d, TRUE)
  f <- c(f, lapply(COVER, function(v) list(NOW = ifelse(d$every, d$bad | d[[v]] %in% TRUE, NA))))
  do.call(rbind, lapply(names(f), function(k) do.call(rbind, lapply(names(f[[k]]), function(r) {
    p <- rate(f[[k]][[r]]); data.frame(check = k, rule = r, layout = l, rate = p[[1L]], se = p[[2L]], n = p[[3L]], below_05 = below(p, .05))
  }))))
}))
save(c1, "chance")
# C2: found when present, in the TPB layout. "decides" marks the violation that the check is judged by
c2 <- do.call(rbind, lapply(c("tpb", SMALL), function(l) do.call(rbind, lapply(ARMS, function(a) {
  h <- fired(of(l, a), FALSE); h[names(TARGET)[TARGET == a]] <- fired(of(l, a), FALSE, TRUE)[names(TARGET)[TARGET == a]]
  do.call(rbind, lapply(checks, function(k) do.call(rbind, lapply(names(h[[k]]), function(r) { p <- rate(h[[k]][[r]])
    data.frame(check = k, rule = r, violation = a, layout = l, rate = p[[1L]], se = p[[2L]], above_80 = above(p, .80),
               decides = l == "tpb" && TARGET[[k]] == a) }))))
}))))
save(c2, "detection")
# C3: the violation changes a reported number, against the sound twins
BOUND <- c(coverage = .025, skill = .4, all_rows_commitment = .025, all_rows_reference = .025)
change <- function(l, arm) {
  d <- of(l, arm); d <- d[!d$bad, ]; m <- function(v) c(mean(v), stats::sd(v) / sqrt(length(v)))
  if (arm == "source") {       # share of programs in which a PIT test on all rows rejects at .05
    s <- of(l, "none"); s <- s[!s$bad, ]; i <- match(d$program, s$program); d <- d[!is.na(i), ]; s <- s[i[!is.na(i)], ]
    return(list(all_rows_commitment = m((d$all_c < .05) - (s$all_c < .05)), all_rows_reference = m((d$all_r < .05) - (s$all_r < .05)),
                coverage_warning = m((d$cov_narrow | d$cov_wide) - (s$cov_narrow | s$cov_wide))))
  }
  sds <- function(v) stats::ave(v, d$target, FUN = function(v) if (length(v) > 1L) stats::sd(v) else NA)
  z <- function(v) { v <- v / sds(d$skill_twin); m(v[is.finite(v)]) }
  g <- function(v) { v <- v / sds(d$log_twin); m(v[is.finite(v)]) }
  s <- z(d$skill - d$skill_twin); s[1L] <- abs(s[1L])
  list(coverage = m(abs(d$coverage - d$coverage_twin)), skill = s,
       coverage_signed = m(d$coverage - d$coverage_twin), skill_size = z(abs(d$skill - d$skill_twin)),
       log_skill_signed = g(d$log - d$log_twin), cover50_signed = m(d$cover50 - d$cover50_twin), z2_signed = m(d$z2 - d$z2_twin))
}
c3 <- do.call(rbind, lapply(c("tpb", SMALL), function(l) do.call(rbind, lapply(ARMS, function(a) {
  e <- change(l, a)
  do.call(rbind, lapply(names(e), function(n) data.frame(
    violation = a, layout = l, number = n, change = e[[n]][1L], se = e[[n]][2L], bound = unname(BOUND[n]),
    beyond = if (n %in% names(BOUND)) above(e[[n]], BOUND[[n]]) else "not judged")))
}))))
save(c3, "effects")
matters <- vapply(ARMS, function(a) {
  s <- c3$beyond[c3$violation == a & c3$layout == "tpb" & c3$beyond != "not judged"]
  if (any(s == "yes")) "yes" else if (any(s == "unresolved")) "unresolved" else "no"
}, "")

# ---- records (section 6) -----------------------------------------------------------
judge <- function(k, r, target = TARGET[[k]]) c(C1 = all3(c1$below_05[c1$check == k & c1$rule == r]),
  C2 = c2$above_80[c2$check == k & c2$rule == r & c2$layout == "tpb" & c2$violation == target], C3 = matters[[target]])
rules <- function(k) unique(c1$rule[c1$check == k])
record <- function(k, need = c("C1", "C2", "C3"), target = TARGET[[k]]) {
  s <- vapply(rules(k), function(r) all3(judge(k, r, target)[need]), "")
  if (any(s == "yes")) return(if (names(s)[s == "yes"][1L] == "CUR") "W" else "W-ALT")
  if (any(s == "unresolved")) "U" else "N"
}
rec <- vapply(checks, record, "")
why <- vapply(checks, function(k) paste(vapply(rules(k), function(r) { a <- judge(k, r)
  sprintf("%s: rare by chance %s, found %s, matters %s", r, a[["C1"]], a[["C2"]], a[["C3"]]) }, ""), collapse = "; "), "")
wide <- function(d, col, value) {
  key <- unique(paste(d$check, d$rule)); L <- unique(d[[col]])
  m <- vapply(L, function(l) { s <- d[d[[col]] == l, ]; s[[value]][match(key, paste(s$check, s$rule))] }, numeric(length(key)))
  matrix(round(m, 3), length(key), dimnames = list(key, L))
}
cat("\nC1. Share of sound programs in which the check passes its cut-off (bound .05)\n"); print(t(wide(c1[c1$rule != "NOW", ], "layout", "rate")))
cat("\nThe same for the coverage checks, which can warn now (nominal .025 each)\n"); print(t(wide(c1[c1$rule == "NOW", ], "layout", "rate")))
for (l in c("tpb", SMALL)) {
  cat("\nC2. Share of programs in which each check passes its cut-off, by violation:", l, if (l == "tpb") "(bound .80 for its own violation)" else "(reported only)", "\n")
  print(data.frame(own = TARGET[sub(" .*", "", rownames(wide(c2[c2$layout == l, ], "violation", "rate")))],
                   wide(c2[c2$layout == l, ], "violation", "rate"), check.names = FALSE))
}
cat("\nC3. Change of the reported numbers against the sound twins (TPB layout decides)\n"); print(c3, digits = 3, row.names = FALSE)

# ---- roll-up (section 6.4) -----------------------------------------------------------
on <- function(d, k, r) fired(d, TRUE)[[k]][[if (grepl("ALT", r)) "ALT" else "CUR"]]
any_of <- function(d, ks, rec) {               # missing where one of the checks has no figure
  v <- lapply(ks, function(k) on(d, k, rec[[k]]))
  ifelse(Reduce(`|`, lapply(v, is.na), rep(FALSE, nrow(d))), NA, Reduce(`|`, v, rep(FALSE, nrow(d))))
}
kept <- character(); roll <- NULL
for (k in checks[grepl("^W", rec)]) {        # added in the order of section 3, kept while the share stays at or below .10
  trial <- c(kept[GROUP[kept] == GROUP[[k]]], k)
  p <- lapply(nulls, function(l) rate(any_of(of(l, "none"), trial, rec))); s <- all3(vapply(p, below, "", b = .10))
  roll <- rbind(roll, data.frame(assumption = GROUP[[k]], checks = paste(trial, collapse = " + "),
                                 largest = max(vapply(p, `[[`, 0, 1L)), below_10 = s))
  if (s == "yes") kept <- c(kept, k)
}
held <- setdiff(checks[grepl("^W", rec)], kept)
total <- function(ks, r) do.call(rbind, lapply(nulls, function(l) { d <- of(l, "none")
  do.call(rbind, lapply(unique(GROUP), function(g) { v <- any_of(d, ks[GROUP[ks] == g], r)
    if (g == "calibration") v <- ifelse(d$every, v | d$bad | rowSums(d[COVER] == TRUE, na.rm = TRUE) > 0, NA)
    p <- rate(v); data.frame(layout = l, assumption = g, rate = p[[1L]], se = p[[2L]], below_10 = below(p, .10), below_20 = below(p, .20)) }))
}))
was <- stats::setNames(rep("W", length(checks)), checks)
tot <- rbind(cbind(rules = "now", total(character(), was)), cbind(rules = "before issue 45", total(checks, was)), cbind(rules = "proposed", total(kept, rec)))
save(tot, "rollup")
cat("\nRoll-up of the checks that may warn again (bound .10 in every sound layout)\n")
if (is.null(roll)) cat("  none\n") else print(roll, digits = 3, row.names = FALSE)
cat("\nLargest share of sound programs with a WARN on an assumption, coverage checks included\n")
print(round(tapply(tot$rate, list(tot$assumption, factor(tot$rules, unique(tot$rules))), max), 3))
state <- function(r, col) tapply(tot[[col]][tot$rules == r], factor(tot$assumption[tot$rules == r], unique(GROUP)), all3)

cat("\nRECORDS\n")
for (k in checks) cat(sprintf("  %-20s %-6s %s%s\n", k, rec[[k]], why[[k]], if (k %in% held) "; HELD BACK by the roll-up" else ""))
save(data.frame(check = checks, record = rec, held_back = checks %in% held, reasons = why), "records")

# ---- second readings: printed, without effect (section 6.5) -----------------------------
cat("\nSECOND READINGS (they decide nothing)\n")
line <- function(...) paste(checks, vapply(checks, record, "", ...), collapse = ", ")
cat("  without C2 (found):  ", line(need = c("C1", "C3")), "\n")
cat("  without C3 (matters):", line(need = c("C1", "C2")), "\n")
cat("  pit_commitment judged by the mixed bias:", record("pit_commitment", target = "bias-mixed"), "\n")
s <- state("proposed", "below_10")
cat("  strict roll-up (at most .10 with the coverage checks, CHB-051):", paste(names(s), s, collapse = ", "), "; checks it would hold back:",
    if (any(s[GROUP[kept]] != "yes")) paste(kept[s[GROUP[kept]] != "yes"], collapse = ", ") else "none", "\n")
s <- state("proposed", "below_20"); cat("  roll-up by CHA-013 (at most .20):", paste(names(s), s, collapse = ", "), "\n")
z <- good[good$cell %in% cells$cell[cells$role == "null"], ]; lay <- factor(cells$layout[match(z$cell, cells$cell)], nulls)
cat("  median PIT p below .01 (the former FAIL), largest share:", round(max(tapply(z$med_c < .01, lay, mean)), 4), "\n")
# Curves for users who override a cut-off (CHA-011), and the cut-off that 5% of sound programs pass
stat <- list(deff = z$deff, tau_ratio_pm_dl = exp(z$max_ratio), tau_ratio_loo = exp(z$max_loo),
             pit_commitment = z$med_c, pit_reference = z$med_r, tail_ratio = pmax(z$tail_c, z$tail_r) / .025)
at <- list(deff = c(1.25, 1.5, 2, 3, 4, 6), tau_ratio_pm_dl = c(1.25, 1.5, 2, 3, 5), tau_ratio_loo = c(1.25, 1.5, 2, 3, 5),
           pit_commitment = c(.001, .005, .01, .0125, .025, .05), pit_reference = c(.001, .005, .01, .0125, .025, .05),
           tail_ratio = c(1.5, 2, 2.5, 3, 4))
curves <- do.call(rbind, lapply(names(stat), function(s) do.call(rbind, lapply(nulls, function(l) {
  v <- stat[[s]][lay == l]; v <- v[!is.na(v)]; low <- grepl("^pit", s)
  rbind(data.frame(figure = s, layout = l, cut_off = at[[s]], share_past = vapply(at[[s]], function(b) mean(if (low) v < b else v > b), 0), kind = "share"),
        data.frame(figure = s, layout = l, cut_off = stats::quantile(v, if (low) .05 else .95, type = 1, names = FALSE), share_past = .05, kind = "5% cut-off"))
}))))
save(curves, "curves")
q <- curves[curves$kind != "share", ]
cat("  cut-off passed by 5% of sound programs, smallest and largest over the layouts:\n")
print(do.call(rbind, tapply(q$cut_off, factor(q$figure, names(stat)), function(v) c(smallest = min(v), largest = max(v)))), digits = 3)
if (pilot) cat("\nPILOT: a test of the code. Nothing above is a record.\n")
sink()
