# REV-056: apply the decision rule of protocol.md, section 7, to a FULL run.
#
#   Rscript verdict.R <output folder of the full run, or its cells.csv>
#   Rscript verdict.R --out=<output folder of the full run, or its cells.csv>   (the same; one of the two forms)
#           [--followup=<output folder or cells.csv of the follow-up run>]          (section 7.5)
#           [--mirror-followup=<output folder or cells.csv of the mirror rerun>]    (section 7.6)
#           [--table=<csv file to write the table of comparisons to>]
#           [--run=<the run.R that produced the run>]     default: run.R next to this file
#
# Every number in RULE is quoted from protocol.md. Nothing here is tuned to results.
# The script reads cells.csv and crosscheck.txt of the run, and run.R for its checksum.
# It writes nothing except the file named by --table.

RULE <- list(
  sa_min = .95,              # 7.2: sign agreement below .95 fails
  band = c(.025, .075),      # 7.2: rejection outside [.025, .075] fails
  k_mcse = 3,                # 7.3: confirmed if the paired difference exceeds 3 MC SEs
  margin_k = 3,              # 7.7 and 8: "clear" = beyond or inside a threshold by more than 3 of its own MC SEs
  # 7.6, gate 1: the design of section 4 and the run plan of section 10
  n_cells = 2484L, reps = 4000L, pkg_reps = 5L, seed_full = 5602026L,
  true_tau = c(0, .1, .2), k_new = c(10, 30, 100), n_rel = c(1, 8),
  u_pairs = c("0 0", "0 0.1", "0.1 0", "0.05 0.15"), cells_per_block = 138L,
  n_tau_pos = 1656L, n_S = 2736L, n_R = 576L,
  followup_reps = 60000L, seed_followup = 5605001L,   # 7.5
  pkg_tol = 1e-9,            # 7.6, gate 2
  mirror_k = 5,              # 7.6, gate 4
  n_mirror = 6318L           # 7.6, gate 4: 702 pairs x 2 scores x 4 procedures, plus 351 x 2 for dlp at J = 8
)
options(width = 250)          # printed tables on one line
SCORES <- c("log", "crps")
PROCS <- c("tau0", "dl", "true", "dle", "dlp")
ARMS <-c(dlp = "a DL default as qtp_compare() is now (one estimate from all rows)",
          dl = "a DL estimate per relation from the scored samples",
          dle = "tau fixed in advance: DL from K earlier samples per relation")

args <- commandArgs(trailingOnly = TRUE)
opt <- function(name) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[length(hit)]) else NULL
}
positional <- args[!startsWith(args, "--")]
# the full run may be named as a bare argument or as --out=<folder or cells.csv> (the form that
# crosscheck.R and run.R use); exactly one of the two must be given
if (!is.null(opt("out"))) positional <- c(positional, opt("out"))
if (length(positional) != 1L)
  stop("usage: Rscript verdict.R <full-run folder or cells.csv> | --out=<full-run folder or cells.csv> [--followup=<folder or cells.csv>] [--mirror-followup=<folder or cells.csv>] [--table=<file>] [--run=<run.R>]", call. = FALSE)

## ---- checksums (the same definitions as in run.R) --------------------------------------
hash_string <- function(x) {
  raw <- charToRaw(enc2utf8(x))
  f <- get0("sha256sum", envir = asNamespace("tools"), inherits = FALSE)
  if (is.function(f) && "bytes" %in% names(formals(f))) return(paste0("sha256:", unname(f(bytes = raw))))
  tmp <- tempfile(); on.exit(unlink(tmp)); writeBin(raw, tmp)
  paste0("md5:", unname(tools::md5sum(tmp)))
}
hash_text_file <- function(file) hash_string(paste0(paste(readLines(file, warn = FALSE, encoding = "UTF-8"), collapse = "\n"), "\n"))
self <- local({
  a <- commandArgs(FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) normalizePath(gsub("~+~", " ", f[1], fixed = TRUE), winslash = "/", mustWork = TRUE) else NA_character_
})
run_script <- if (!is.null(opt("run"))) opt("run") else if (!is.na(self)) file.path(dirname(self), "run.R") else NA_character_

cells_path <- function(path) if (dir.exists(path)) file.path(path, "cells.csv") else path
read_cells <- function(path) {
  path <- cells_path(path)
  if (!file.exists(path)) stop("no cells.csv at ", path, " (it is written only when every cell has finished)", call. = FALSE)
  x <- utils::read.csv(path, stringsAsFactors = FALSE)
  if (!"mode" %in% names(x)) stop(path, " has no mode column: not an output of run.R", call. = FALSE)
  if (any(x$mode == "pilot"))
    stop("This is PILOT output (mode = pilot). The decision rule is applied to a full run only; no verdict is given.", call. = FALSE)
  x
}

# One row per cell and score: the criterion that applies (S = sign agreement, R = rejection),
# the metric of each procedure under the chosen test, the paired differences, and the flags.
comparisons <- function(x, cluster = c("primary", "sample")) {
  cluster <- match.arg(cluster)
  cl <- if (cluster == "primary") ifelse(x$primary_cluster == "relation", "rel", "smp") else rep("smp", nrow(x))
  k <- RULE$margin_k
  do.call(rbind, lapply(SCORES, function(m) {
    nul <- as.logical(x[[paste0("null_", m)]])
    by_cluster <- function(stem, suffix) ifelse(cl == "rel", x[[paste0(stem, m, "_rel_", suffix)]], x[[paste0(stem, m, "_smp_", suffix)]])
    value <- function(p, se = "") ifelse(nul, by_cluster("rej_", paste0(p, se)), x[[paste0("sa_", m, "_", p, se)]])
    paired <- function(pr, se = "") ifelse(nul, by_cluster("drej_", paste0(pr, se)), x[[paste0("dsa_", m, "_", pr, se)]])
    d <- data.frame(cell = x$cell, n_rel = x$n_rel, k_new = x$k_new, true_tau = x$true_tau, u_a = x$u_a, u_b = x$u_b,
                    b_a = x$b_a, b_b = x$b_b, cell_type = x$cell_type, score = m, criterion = ifelse(nul, "R", "S"),
                    test = ifelse(cl == "rel", "relation clusters", "sample clusters"),
                    eg = x[[paste0("eg_", m)]], eg0 = x[[paste0("eg0_", m)]], stringsAsFactors = FALSE)
    for (p in PROCS) { d[[p]] <- value(p); d[[paste0(p, "_mcse")]] <- value(p, "_mcse") }
    for (pr in c("dl_tau0", "dl_true", "dle_true", "dlp_true")) {
      d[[paste0("d_", pr)]] <- paired(pr); d[[paste0("d_", pr, "_mcse")]] <- paired(pr, "_mcse")
    }
    R <- d$criterion == "R"
    fails <- function(v) ifelse(R, v < RULE$band[1] | v > RULE$band[2], v < RULE$sa_min)
    # beyond / inside a threshold by more than margin_k of the estimate's own MC SE (7.7; reported only)
    beyond <- function(v, se) ifelse(R, v < RULE$band[1] - k * se | v > RULE$band[2] + k * se, v < RULE$sa_min - k * se)
    inside <- function(v, se) ifelse(R, v > RULE$band[1] + k * se & v < RULE$band[2] - k * se, v > RULE$sa_min + k * se)
    for (p in PROCS) d[[paste0("fail_", p)]] <- fails(d[[p]])
    d$trigger <- d$fail_tau0 & !d$fail_dl                                             # 7.3
    d$confirmed <- d$trigger & abs(d$d_dl_tau0) > RULE$k_mcse * d$d_dl_tau0_mcse       # 7.3
    d$oracle_ok <- !d$fail_true
    d$clear <- d$confirmed & beyond(d$tau0, d$tau0_mcse) & inside(d$dl, d$dl_mcse)     # 7.7
    for (a in names(ARMS)) {                                                          # section 8
      short <- d[[paste0("fail_", a)]] & !d$fail_true &
        abs(d[[paste0("d_", a, "_true")]]) > RULE$k_mcse * d[[paste0("d_", a, "_true_mcse")]]
      d[[paste0("short_", a)]] <- ifelse(!short, "", ifelse(!R, "S", ifelse(d[[a]] > RULE$band[2], "R high", "R low")))
      d[[paste0("short_clear_", a)]] <- short & beyond(d[[a]], d[[paste0(a, "_mcse")]]) & inside(d$true, d$true_mcse)
    }
    d
  }))
}

stop_gate <- function(n, msg) stop("Validity gate ", n, " of protocol.md section 7.6 failed: ", msg,
                                   "\nNo verdict is given. A failed gate is not a result.", call. = FALSE)
need_cols <- function(x, cols, what) {
  miss <- setdiff(cols, names(x))
  if (length(miss)) stop(what, " lacks the column(s) ", paste(utils::head(miss, 8), collapse = ", "),
                         ": it was not written by the run.R of this protocol", call. = FALSE)
}
PROVENANCE <- c("reps", "pkg_reps", "pkg_maxdiff", "n_bad_t", "n_warnings", "seed_base", "design_md5", "run_hash", "pkg_hash")

## ---- read and gate ------------------------------------------------------------------
x <- read_cells(positional)
if (any(x$mode != "full")) stop("verdict.R needs a full run as its first argument; this file has mode = ",
                                paste(unique(x$mode), collapse = ", "), call. = FALSE)
need_cols(x, c("cell", "n_rel", "k_new", "true_tau", "u_a", "u_b", "b_a", "b_b", "cell_type", "null_log", "null_crps",
               "primary_cluster", PROVENANCE), "cells.csv")
# gate 1: the run is the full run of the protocol
if (nrow(x) != RULE$n_cells || !identical(sort(as.integer(x$cell)), seq_len(RULE$n_cells)))
  stop_gate(1, sprintf("expected cells 1 to %d, found %d rows", RULE$n_cells, nrow(x)))
x <- x[order(x$cell), ]
if (any(x$reps != RULE$reps)) stop_gate(1, sprintf("every cell must have %d replications", RULE$reps))
if (any(x$seed_base != RULE$seed_full)) stop_gate(1, sprintf("the base seed must be %d", RULE$seed_full))
if (any(x$pkg_reps != RULE$pkg_reps)) stop_gate(1, sprintf("%d replications of every cell must have gone through the package path", RULE$pkg_reps))
for (v in c("design_md5", "run_hash", "pkg_hash"))
  if (length(unique(x[[v]])) != 1L || anyNA(x[[v]])) stop_gate(1, paste0("the cells do not share one ", v, ": they come from more than one run"))
if (is.na(run_script) || !file.exists(run_script))
  stop("run.R was not found next to verdict.R; name the run.R that produced the run with --run=<file>", call. = FALSE)
run_hash <- hash_text_file(run_script)
if (!identical(run_hash, x$run_hash[1]))
  stop_gate(1, sprintf("the cells were not produced by %s\n  (checksum of that file %s; run_hash in cells.csv %s)",
                       normalizePath(run_script, winslash = "/"), run_hash, x$run_hash[1]))
same_levels <- function(a, b) length(a) == length(b) && isTRUE(all.equal(sort(a), sort(b), tolerance = 1e-12))
block <- table(x$n_rel, x$k_new, x$true_tau)
if (!same_levels(unique(x$true_tau), RULE$true_tau) || !same_levels(unique(x$k_new), RULE$k_new) ||
    !same_levels(unique(x$n_rel), RULE$n_rel) || !setequal(unique(paste(x$u_a, x$u_b)), RULE$u_pairs) ||
    any(block != RULE$cells_per_block) || sum(x$true_tau > 0) != RULE$n_tau_pos)
  stop_gate(1, "the factor levels or the number of cells per level differ from protocol.md, section 4")
if (any(x$n_bad_t != 0)) stop_gate(1, sprintf("%d cell(s) have t statistics that are not finite (%.0f in all); they were counted as not rejected",
                                              sum(x$n_bad_t != 0), sum(x$n_bad_t)))
if (any(x$n_warnings != 0)) stop_gate(1, sprintf("%d cell(s) raised warnings (%.0f in all); see manifest.txt of the run",
                                                 sum(x$n_warnings != 0), sum(x$n_warnings)))
# gate 2
if (any(!is.finite(x$pkg_maxdiff)) || any(x$pkg_maxdiff > RULE$pkg_tol))
  stop_gate(2, sprintf("fast path and package path differ by up to %.3g", max(x$pkg_maxdiff)))
C <- comparisons(x)
primary_cols <- c(PROCS, paste0(PROCS, "_mcse"), "d_dl_tau0", "d_dl_tau0_mcse", "d_dl_true", "d_dl_true_mcse",
                  "d_dle_true", "d_dle_true_mcse", "d_dlp_true", "d_dlp_true_mcse")
if (anyNA(C[primary_cols])) stop_gate(1, "a primary metric is missing")
P1 <- C[C$true_tau > 0, ]                      # the comparisons the rule is applied to
if (sum(P1$criterion == "S") != RULE$n_S || sum(P1$criterion == "R") != RULE$n_R)
  stop_gate(1, sprintf("expected %d comparisons of sign agreement and %d of rejection with true tau > 0, found %d and %d",
                       RULE$n_S, RULE$n_R, sum(P1$criterion == "S"), sum(P1$criterion == "R")))
# gate 3
z0 <- C[C$true_tau == 0, ]
if (!isTRUE(all.equal(z0$tau0, z0$true, tolerance = 0)))
  stop_gate(3, "with true tau = 0 the default and the oracle must give identical metrics")

# gate 4: each (.1, 0) cell against its (0, .1) mirror (commitments exchanged, then the sign
# convention b_a >= 0 restored). Returns one row per mirror pair, score and procedure.
# dlp enters only at J = 8; at J = 1 it repeats dl.
mirror_table <- function(C) {
  key <- function(J, K, tau, ba, bb) paste(J, K, tau, sprintf("%.9f", ba + 0), sprintf("%.9f", bb + 0))
  mirror <- C[C$u_a == .1 & C$u_b == 0, ]
  target <- C[C$u_a == 0 & C$u_b == .1, ]
  flip <- mirror$b_b < 0 | (mirror$b_b == 0 & mirror$b_a < 0)
  mk <- paste(key(mirror$n_rel, mirror$k_new, mirror$true_tau, ifelse(flip, -mirror$b_b, mirror$b_b),
                  ifelse(flip, -mirror$b_a, mirror$b_a)), mirror$score)
  j <- match(mk, paste(key(target$n_rel, target$k_new, target$true_tau, target$b_a, target$b_b), target$score))
  if (anyNA(j)) stop_gate(4, "a (.1, 0) cell has no (0, .1) mirror")
  if (!identical(mirror$criterion, target$criterion[j])) stop_gate(4, "a mirror pair differs in its criterion")
  do.call(rbind, lapply(PROCS, function(p) {
    use <- if (p == "dlp") mirror$n_rel > 1 else rep(TRUE, nrow(mirror))
    dif <- abs(mirror[[p]] - target[[p]][j])
    se <- sqrt(mirror[[paste0(p, "_mcse")]]^2 + target[[paste0(p, "_mcse")]][j]^2)
    data.frame(cell = mirror$cell, mirror_cell = target$cell[j], score = mirror$score, procedure = p,
               z = ifelse(dif == 0, 0, dif / se), stringsAsFactors = FALSE)[use, ]
  }))
}
# a follow-up run: produced by the same run.R and package source as the full run
read_followup <- function(path, what) {
  y <- read_cells(path)
  need_cols(y, PROVENANCE, what)
  if (any(y$mode != "followup") || any(y$reps != RULE$followup_reps) || any(y$seed_base != RULE$seed_followup))
    stop(what, " must point to a run of run.R --mode=followup with ", RULE$followup_reps, " replications", call. = FALSE)
  if (any(y$run_hash != x$run_hash[1]) || any(y$pkg_hash != x$pkg_hash[1]))
    stop(what, ": the rerun was not made with the run.R and the package source of the full run", call. = FALSE)
  if (any(!is.finite(y$pkg_maxdiff)) || any(y$pkg_maxdiff > RULE$pkg_tol)) stop_gate(2, paste0(what, ": fast path and package path differ"))
  if (any(y$n_bad_t != 0) || any(y$n_warnings != 0)) stop_gate(1, paste0(what, ": t statistics that are not finite, or warnings"))
  y[order(y$cell), ]
}
MT <- mirror_table(C)
if (nrow(MT) != RULE$n_mirror) stop_gate(4, sprintf("expected %d mirror comparisons, found %d", RULE$n_mirror, nrow(MT)))
mirror_z <- MT$z
mirror_note <- ""
if (any(mirror_z > RULE$mirror_k)) {
  bad <- MT[MT$z > RULE$mirror_k, ]
  bad_cells <- sort(unique(c(bad$cell, bad$mirror_cell)))
  mf <- opt("mirror-followup")
  if (is.null(mf))
    stop_gate(4, sprintf(paste0("%d of %d mirror comparisons differ by more than %g combined MC SEs (largest %.1f).\n",
                                "Look for a defect first. If none is found (protocol.md, section 7.6), rerun both cells of every failing pair:\n",
                                "  Rscript run.R --repo=<repo> --out=<new folder> --mode=followup --cells=%s\n",
                                "and call verdict.R again with --mirror-followup=<that folder>."),
                         nrow(bad), nrow(MT), RULE$mirror_k, max(mirror_z), paste(bad_cells, collapse = ",")))
  y <- read_followup(mf, "--mirror-followup")
  if (!all(bad_cells %in% y$cell))
    stop("the mirror rerun does not contain every cell of the failing pairs: ",
         paste(setdiff(bad_cells, y$cell), collapse = ","), call. = FALSE)
  # every comparison of every rerun pair is tested, not only those that failed in the full run
  MF <- mirror_table(comparisons(y[y$cell %in% bad_cells, ]))
  if (any(MF$z > RULE$mirror_k))
    stop_gate(4, sprintf("%d mirror comparison(s) of the rerun pairs differ by more than %g combined MC SEs at %d replications (largest %.1f): an unexplained asymmetry",
                         sum(MF$z > RULE$mirror_k), RULE$mirror_k, RULE$followup_reps, max(MF$z)))
  mirror_note <- sprintf("\n     %d comparison(s) exceeded the limit in the full run; all %d comparisons of the %d rerun pair(s) passed at %d replications (largest %.2f).",
                         nrow(bad), nrow(MF), length(unique(MF$cell)), RULE$followup_reps, max(MF$z))
}

# gate 5: the independent cross-check (crosscheck.R) passed on exactly this cells.csv, for the
# two cells fixed by protocol.md, section 6.4
full_csv <- cells_path(positional)
cells_md5 <- unname(tools::md5sum(full_csv))
cc_cells <- vapply(RULE$n_rel, function(J) min(x$cell[x$n_rel == J & x$true_tau > 0 & x$cell_type == "null_log"]), 1)
cc_file <- file.path(dirname(full_csv), "crosscheck.txt")
if (!file.exists(cc_file))
  stop_gate(5, paste0("no crosscheck.txt next to cells.csv. Run\n  Rscript crosscheck.R --out=", dirname(normalizePath(full_csv, winslash = "/")), "\nfirst."))
cc <- local({ l <- readLines(cc_file, warn = FALSE); l <- l[grepl(" = ", l, fixed = TRUE)]
  stats::setNames(sub("^[^=]* = ", "", l), sub(" = .*$", "", l)) })
if (!identical(unname(cc["result"]), "passed") || !identical(unname(cc["mode"]), "full") ||
    !identical(unname(cc["cells_csv_md5"]), cells_md5) || !identical(unname(cc["cells"]), paste(cc_cells, collapse = ",")))
  stop_gate(5, sprintf("crosscheck.txt does not record a passed cross-check of cells %s on this cells.csv (md5 %s)",
                       paste(cc_cells, collapse = " and "), cells_md5))

## ---- the rule -----------------------------------------------------------------------
num <- function(v, d = 4) formatC(v, format = "f", digits = d)
show_rows <- function(d, n = 15) {
  if (!nrow(d)) return(invisible())
  d <- d[order(-abs(d$d_dl_tau0)), ]
  v <- data.frame(cell = d$cell, score = d$score, crit = d$criterion, J = d$n_rel, K = d$k_new, tau = d$true_tau,
                  u_a = d$u_a, u_b = d$u_b, b_a = num(d$b_a, 3), b_b = num(d$b_b, 3), tau0 = num(d$tau0), dl = num(d$dl),
                  true = num(d$true), diff = num(d$d_dl_tau0), mcse = num(d$d_dl_tau0_mcse))
  print(utils::head(v, n), row.names = FALSE)
  if (nrow(v) > n) cat(sprintf("  ... and %d more (use --table to write all comparisons)\n", nrow(v) - n))
}
tab <- function(d, flag, indent = "    ") {
  f <- function(by) { t <- tapply(flag, d[[by]], sum); paste(sprintf("%s: %d", names(t), t), collapse = "; ") }
  d$sd_pair <- sprintf("(%g, %g)", d$u_a, d$u_b)
  cat(indent, "by score:      ", f("score"), "\n", indent, "by criterion:  ", f("criterion"), "\n", indent, "by true tau:   ", f("true_tau"),
      "\n", indent, "by K:          ", f("k_new"), "\n", indent, "by J:          ", f("n_rel"), "\n", indent, "by stated SDs: ", f("sd_pair"), "\n", sep = "")
}

n_conf <- sum(P1$confirmed); n_unconf <- sum(P1$trigger & !P1$confirmed)
outcome <- if (n_conf > 0) "A" else if (n_unconf > 0) "C" else "B"

followup_note <- NULL
fu <- opt("followup")
if (outcome == "C" && !is.null(fu)) {
  y <- read_followup(fu, "--followup")
  open <- P1[P1$trigger & !P1$confirmed, ]
  Fu <- comparisons(y)
  k <- match(paste(open$cell, open$score), paste(Fu$cell, Fu$score))
  if (anyNA(k)) stop("the follow-up run does not contain every unresolved cell: ",
                     paste(unique(open$cell[is.na(k)]), collapse = ","), call. = FALSE)
  Fu <- Fu[k, ]
  outcome <- if (any(Fu$confirmed)) "A" else "B"
  followup_note <- Fu
}

cat("REV-056. qtp_compare() scores with tau = 0 by default\n")
cat("Decision rule of protocol.md, section 7, applied to", normalizePath(full_csv, winslash = "/"), "\n")
cat(sprintf("  cells.csv md5 %s\n  run.R %s (%s)\n  verdict.R %s\n  package source %s\n\n", cells_md5, run_hash,
            normalizePath(run_script, winslash = "/"), if (is.na(self)) "not available" else hash_text_file(self), x$pkg_hash[1]))
cat("Gates passed (protocol.md, section 7.6):\n")
cat(sprintf("  1. full run: %d cells x %d replications, base seed %d; factor levels and cell counts of section 4;\n     every cell from the run.R and the package source named above; no t statistic that is not finite; no warning\n",
            nrow(x), RULE$reps, RULE$seed_full))
cat(sprintf("  2. fast path = package path on %d replications of every cell (max difference %.2g)\n", RULE$pkg_reps, max(x$pkg_maxdiff)))
cat("  3. default = oracle at true tau = 0\n")
cat(sprintf("  4. %d mirror comparisons, largest difference %.2f combined MC SEs (limit %g)%s\n",
            length(mirror_z), max(mirror_z), RULE$mirror_k, mirror_note))
cat(sprintf("  5. independent cross-check passed for cells %s on this cells.csv\n\n", paste(cc_cells, collapse = " and ")))

crit_label <- c(S = "sign agreement < .95         ", R = "rejection outside [.025,.075]")
cat(sprintf("Comparisons with true tau > 0: %d (%d of sign agreement, %d of rejection under equal expected loss).\n",
            nrow(P1), sum(P1$criterion == "S"), sum(P1$criterion == "R")))
for (cr in c("S", "R")) for (m in SCORES) {
  d <- P1[P1$criterion == cr & P1$score == m, ]
  cat(sprintf("  %s, %-4s gain: %4d comparisons | fail: tau0 %4d, dl %4d, true %4d | tau0 fails and dl does not: %4d (confirmed %d, unconfirmed %d) | both fail: %4d | only dl fails: %4d\n",
              crit_label[[cr]], m, nrow(d), sum(d$fail_tau0), sum(d$fail_dl), sum(d$fail_true), sum(d$trigger), sum(d$confirmed),
              sum(d$trigger & !d$confirmed), sum(d$fail_tau0 & d$fail_dl), sum(!d$fail_tau0 & d$fail_dl)))
}
cat("The same comparisons, split by whether the oracle (true tau) passes the criterion. Where it fails, the criterion\n")
cat("cannot be met even with the correct tau (sign agreement: the true gain is too small for the sample; rejection: the\n")
cat("reference test does not hold its level), so the comparison says nothing about tau (protocol.md, sections 7.7 and 9).\n")
for (cr in c("S", "R")) for (m in SCORES) for (ok in c(TRUE, FALSE)) {
  d <- P1[P1$criterion == cr & P1$score == m & P1$oracle_ok == ok, ]
  cat(sprintf("  %s, %-4s gain, oracle %s: %4d comparisons | confirmed triggers %4d, unconfirmed %3d | both fail %4d | only dl fails %4d\n",
              crit_label[[cr]], m, if (ok) "passes" else "fails ", nrow(d), sum(d$confirmed), sum(d$trigger & !d$confirmed),
              sum(d$fail_tau0 & d$fail_dl), sum(!d$fail_tau0 & d$fail_dl)))
}

cat("\n==================================================================================\n")
if (outcome == "A") {
  cat("VERDICT: outcome A. THE RULE FIRES.\n")
  if (is.null(followup_note)) {
    cat(sprintf("  %d confirmed trigger(s): tau = 0 fails, DL does not, and they differ by more than %g paired MC SEs.\n",
                n_conf, RULE$k_mcse))
    if (n_unconf) cat(sprintf("  A further %d trigger(s) are unconfirmed (listed below).\n", n_unconf))
  } else cat(sprintf("  No trigger was confirmed in the full run; %d of %d were confirmed in the follow-up run.\n",
                     sum(followup_note$confirmed), nrow(followup_note)))
  cat("  The register's rule: \"require tau (pointing to qtp_tau()) or default to a DL estimate with a message.\"\n")
} else if (outcome == "B") {
  cat("VERDICT: outcome B. THE RULE DOES NOT FIRE.\n")
  if (is.null(followup_note)) cat("  In no cell with true tau > 0 does tau = 0 fail a criterion that DL passes.\n")
  else cat(sprintf("  The %d unconfirmed trigger(s) of the full run stayed unconfirmed at %d replications.\n  They are a limit of the test: tau = 0 and DL differ there by less than %g MC SEs.\n",
                   nrow(followup_note), RULE$followup_reps, RULE$k_mcse))
  cat("  The default tau = 0 stays; the register records REV-056 as tested by own simulation (protocol.md, section 8).\n")
} else {
  cells <- sort(unique(P1$cell[P1$trigger & !P1$confirmed]))
  cat("VERDICT: outcome C. NOT RESOLVED AT THIS PRECISION.\n")
  cat(sprintf("  %d trigger(s), none confirmed: the point estimates fall on opposite sides of a threshold,\n  but tau = 0 and DL differ by no more than %g paired MC SEs.\n", n_unconf, RULE$k_mcse))
  cat("  Next step (protocol.md, section 7.5): run the follow-up, then rerun verdict.R with --followup.\n")
  cat(sprintf("    Rscript run.R --repo=<repo> --out=<new folder> --mode=followup --cells=%s\n", paste(cells, collapse = ",")))
}
cat("==================================================================================\n\n")

## ---- how strong the support is (protocol.md, section 7.7): reported only --------------
equal_sd <- P1$u_a == P1$u_b
cat("Support for the verdict (reported; it does not change the outcome):\n")
cat(sprintf("  Confirmed triggers: %d (sign agreement %d, rejection %d).\n", n_conf, sum(P1$confirmed & P1$criterion == "S"),
            sum(P1$confirmed & P1$criterion == "R")))
cat(sprintf("  of which the oracle passes the same criterion: %d (sign agreement %d, rejection %d).\n", sum(P1$confirmed & P1$oracle_ok),
            sum(P1$confirmed & P1$oracle_ok & P1$criterion == "S"), sum(P1$confirmed & P1$oracle_ok & P1$criterion == "R")))
cat(sprintf("  of which clear (tau0 beyond its threshold by more than %g of its own MC SEs, and dl inside by more than %g of its own): %d (sign agreement %d, rejection %d).\n",
            RULE$margin_k, RULE$margin_k, sum(P1$clear & P1$oracle_ok), sum(P1$clear & P1$oracle_ok & P1$criterion == "S"),
            sum(P1$clear & P1$oracle_ok & P1$criterion == "R")))
cat(sprintf("  Equal stated SDs: %d confirmed, %d clear with the oracle passing, of %d comparisons. Unequal stated SDs: %d confirmed, %d clear with the oracle passing, of %d.\n\n",
            sum(P1$confirmed & equal_sd), sum(P1$clear & P1$oracle_ok & equal_sd), sum(equal_sd),
            sum(P1$confirmed & !equal_sd), sum(P1$clear & P1$oracle_ok & !equal_sd), sum(!equal_sd)))

if (n_conf) {
  cat("Confirmed triggers (largest differences first; diff = dl - tau0 on the metric, mcse = its paired MC SE):\n")
  show_rows(P1[P1$confirmed, ]); cat("  Counts of confirmed triggers:\n"); tab(P1, P1$confirmed)
  s <- abs(P1$d_dl_tau0[P1$confirmed])
  cat(sprintf("  Size of the confirmed differences: min %.4f, median %.4f, max %.4f.\n\n",
              min(s), stats::median(s), max(s)))
}
if (n_unconf) { cat("Unconfirmed triggers:\n"); show_rows(P1[P1$trigger & !P1$confirmed, ], 40); cat("\n") }
if (!is.null(followup_note)) { cat("Follow-up run, the same comparisons:\n"); show_rows(followup_note, 40); cat("\n") }

## ---- which remedy (protocol.md, section 8): a proposal for the maintainer ------------
if (outcome == "A") {
  cat("Proposal under outcome A (protocol.md, section 8; the maintainer decides):\n")
  cat(sprintf("  Shortfall of an arm: it fails a criterion that the oracle passes, and the two differ by more than %g paired MC SEs.\n", RULE$k_mcse))
  cat("  All 2,484 cells and both scores are examined. Counted for the proposal: sign agreement (S) and rejection above .075 (R high).\n")
  cat("  Reported only: rejection below .025 (R low), which is a conservative test, not a misleading one.\n")
  cat(sprintf("    %-4s %-66s %6s %7s %6s %14s\n", "arm", "stands for", "S", "R high", "R low", "clear S+R high"))
  miss <- list()
  for (a in names(ARMS)) {
    kind <- C[[paste0("short_", a)]]
    miss[[a]] <- kind %in% c("S", "R high")
    cat(sprintf("    %-4s %-66s %6d %7d %6d %14d\n", a, ARMS[[a]], sum(kind == "S"), sum(kind == "R high"), sum(kind == "R low"),
                sum(miss[[a]] & C[[paste0("short_clear_", a)]])))
  }
  if (!any(miss$dlp)) {
    cat("  Proposed: tau = NULL, meaning one DL estimate from all rows of the call, with a message that names the estimate and points to qtp_tau().\n")
  } else if (!any(miss$dl)) {
    cat("  Proposed: tau = NULL together with a new relation argument: a DL estimate per relation, with a message that points to qtp_tau().\n")
    cat("            Without that argument: tau has no default (a call without it stops and points to qtp_tau()).\n")
  } else {
    cat("  Proposed: tau has no default; a call without it stops and points to qtp_tau(); tau = 0 must be stated to assume no heterogeneity.\n")
  }
  for (a in names(ARMS)) if (any(miss[[a]])) { cat(sprintf("  Where %s falls short (S and R high):\n", a)); tab(C, miss[[a]]) }
  cat("\n")
}

## ---- sensitivity analyses (protocol.md, section 7.7): reported only -------------------
S <- comparisons(x, "sample"); S1 <- S[S$true_tau > 0 & S$n_rel > 1, ]
cat("Sensitivity (does not change the verdict):\n")
cat(sprintf("  Sample-clustered test at J = 8 (what summary() gives when no cluster is named): %d trigger(s), %d confirmed (rejection criterion: %d and %d).\n",
            sum(S1$trigger), sum(S1$confirmed), sum(S1$trigger & S1$criterion == "R"), sum(S1$confirmed & S1$criterion == "R")))
cat(sprintf("  Point estimates alone (primary test): %d trigger(s) of %d comparisons.\n", sum(P1$trigger), nrow(P1)))
only_dl <- !P1$fail_tau0 & P1$fail_dl
os <- only_dl & P1$criterion == "S"
cat(sprintf("  Comparisons in which dl fails and tau0 does not: %d. In %d of them the oracle fails too.\n", sum(only_dl), sum(only_dl & P1$fail_true)))
if (any(os)) cat(sprintf("    Of these, %d are of sign agreement; the median of |expected gain under tau = 0 / true expected gain| in them is %.1f:\n    the default passes there because its inflated gain happens to point the right way, not because it is scored correctly.\n",
                         sum(os), stats::median(abs(P1$eg0[os] / P1$eg[os]))))
cat(sprintf("  Comparisons in which both tau0 and dl fail: %d. In %d of them the oracle fails too.\n",
            sum(P1$fail_tau0 & P1$fail_dl), sum(P1$fail_tau0 & P1$fail_dl & P1$fail_true)))
flip <- function(m) sum(sign(x[[paste0("eg0_", m)]]) != sign(x[[paste0("eg_", m)]]) & !as.logical(x[[paste0("null_", m)]]) & x$true_tau > 0)
cat(sprintf("  Cells with true tau > 0 whose expected gain under tau = 0 has the wrong sign (exact, from eg0 and eg): log %d, CRPS %d of %d.\n",
            flip("log"), flip("crps"), sum(!as.logical(x$null_log) & x$true_tau > 0)))

out_table <- opt("table")
if (!is.null(out_table)) { utils::write.csv(C, out_table, row.names = FALSE); cat("\nAll comparisons written to", out_table, "\n") }
