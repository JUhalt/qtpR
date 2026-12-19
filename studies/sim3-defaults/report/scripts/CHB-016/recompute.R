# Recompute the deciding numbers of CHB-016 from the full run's cells.csv (read only).
# Single process; reads two CSV files; writes nothing except to standard output.
out_dir <- "C:/qtpR-sim/out-sim3/CHB-016"
cc <- read.csv(file.path(out_dir, "cells.csv"), stringsAsFactors = FALSE)
vv <- read.csv(file.path(out_dir, "verdict.csv"), stringsAsFactors = FALSE)
cat("cells.csv md5:", unname(tools::md5sum(file.path(out_dir, "cells.csv"))), "\n")
cat("verdict.csv md5:", unname(tools::md5sum(file.path(out_dir, "verdict.csv"))), "\n")
cat("rows (cells):", nrow(cc), "; programs planned:", sum(cc$n_reps), "; done:", sum(cc$n_done),
    "; failed:", sum(cc$n_fail), "; other warnings:", sum(cc$n_programs_other_warning), "\n")
cat("pkg_diff_max (largest):", max(cc$pkg_diff_max), "; verdict disagreements:", sum(cc$n_verdict_disagree), "\n")
cat("pins in cells.csv:", unique(cc$run_md5), unique(cc$base_seed), unique(cc$code_hash),
    unique(cc$tpb_md5), unique(cc$fingerprint), "\n\n")
print(cc[, c("cell", "label", "role", "n_reps", "n_cal", "n_eval", "n_scored_min", "n_scored_max",
             "n_skill_min", "n_skill_max")], row.names = FALSE)

dec <- 1:3; tra <- c(4:7, 10, 11); allc <- c(dec, tra)
row <- function(k) cc[match(k, cc$cell), ]
lim <- .075
for (ck in c("pm", "loo")) {
  cat("\n================ check:", ck, "================\n")
  g <- function(nm) { v <- cc[[nm]]; names(v) <- cc$cell; v }
  tab <- data.frame(cell = allc,
    CUR = round(g(paste0("cur_warn_", ck))[as.character(allc)], 4),
    CS = round(g(paste0("cs_warn_", ck))[as.character(allc)], 4),
    CS_se = round(g(paste0("cs_warn_", ck, "_mcse"))[as.character(allc)], 4),
    R95 = round(g(paste0("r95_warn_", ck))[as.character(allc)], 4),
    R95_sej = round(g(paste0("r95_warn_", ck, "_mcsej"))[as.character(allc)], 4),
    R95_n = g(paste0("r95_warn_", ck, "_n"))[as.character(allc)],
    RB = round(g(paste0("rB_warn_", ck))[as.character(allc)], 4),
    RB_sej = round(g(paste0("rB_warn_", ck, "_mcsej"))[as.character(allc)], 4),
    t_cov = round(g(paste0("r95_trig_cov_", ck))[as.character(allc)], 4),
    t_crps = round(g(paste0("r95_trig_crps_", ck))[as.character(allc)], 4),
    t_log = round(g(paste0("r95_trig_log_", ck))[as.character(allc)], 4))
  print(tab, row.names = FALSE)
  raw <- function(nm) g(nm)[as.character(allc)]
  cs <- raw(paste0("cs_warn_", ck)); r95 <- raw(paste0("r95_warn_", ck)); rb <- raw(paste0("rB_warn_", ck))
  r95j <- raw(paste0("r95_warn_", ck, "_mcsej")); rbj <- raw(paste0("rB_warn_", ck, "_mcsej"))
  trg <- cbind(raw(paste0("r95_trig_cov_", ck)), raw(paste0("r95_trig_crps_", ck)), raw(paste0("r95_trig_log_", ck)))
  holds <- function(x, cells) all(x[as.character(cells)] <= lim)
  branch <- function(cells, r95_ok) {
    if (holds(cs, cells)) return("STAY")
    if (r95_ok) return("MOVE to R95")
    if (holds(rb, cells)) return("MOVE to RB")
    if (holds(rb, dec)) return("UNRESOLVED (layout-dependent)")
    "UNRESOLVED"
  }
  r95_whole <- function(cells) holds(r95, cells)
  r95_trig <- function(cells) all(trg[as.character(allc) %in% as.character(cells), ] <= lim)
  cat("Step 2 CS holds in all deciding+transfer cells:", holds(cs, allc),
      "; CS cells above .075:", paste(allc[cs > lim], collapse = ", "), "\n")
  cat("R95 cells above .075:", paste(allc[r95 > lim], collapse = ", "),
      "; RB cells above .075:", paste(allc[rb > lim], collapse = ", "), "\n")
  cat("RB holds in deciding cells 1-3:", holds(rb, dec), "\n")
  cat("Reading A:", branch(allc, r95_whole(allc)), "\n")
  cat("Reading B:", branch(c(dec, 4:7), r95_whole(c(dec, 4:7))), "\n")
  cat("Reading C:", branch(allc, r95_trig(allc)), "\n")
  cat("Reading D:", branch(c(dec, 4:7), r95_trig(c(dec, 4:7))), "\n")
  ns95 <- allc[abs(r95 - lim) <= 3 * r95j]; nsb <- allc[abs(rb - lim) <= 3 * rbj]
  cat("R95 rates within 3 joint MC SEs of .075 (not separated), cells:", paste(ns95, collapse = ", "), "\n")
  cat("RB rates within 3 joint MC SEs of .075 (not separated), cells:", paste(nsb, collapse = ", "), "\n")
  cat("Two-sided: R95 all in [.025,.075]:", all(r95 >= .025 & r95 <= lim),
      "; RB all in [.025,.075]:", all(rb >= .025 & rb <= lim),
      "; RB cells below .025:", paste(allc[rb < .025], collapse = ", "), "\n")
  thr <- sapply(c("cov", "crps", "log"), function(s) c(
    r95 = unique(na.omit(cc[[paste0("thr_r95_", s, "_", ck)]])),
    r95_cell = unique(na.omit(cc[[paste0("thr_r95_", s, "_cell_", ck)]])),
    rB = unique(na.omit(cc[[paste0("thr_rB_", s, "_", ck)]])),
    rB_cell = unique(na.omit(cc[[paste0("thr_rB_", s, "_cell_", ck)]]))))
  cat("Pooled thresholds (value; cell that set it):\n"); print(thr)
  cat("Coverage thresholds in rows: R95", unique(na.omit(cc[[paste0("thr_r95_cov_rows_", ck)]])), "of",
      unique(na.omit(cc[[paste0("thr_r95_cov_n_", ck)]])), "; RB", unique(na.omit(cc[[paste0("thr_rB_cov_rows_", ck)]])),
      "of", unique(na.omit(cc[[paste0("thr_rB_cov_n_", ck)]])), "\n")
  # compare with verdict.csv cell_rates (one_sided field) for R95 and RB
  vr <- vv[vv$section == "cell_rates" & vv$check == ck & vv$field == "rate", ]
  for (rl in c("CS", "R95", "RB")) {
    x <- vr[vr$rule == rl, ]; mine <- switch(rl, CS = cs, R95 = r95, RB = rb)
    d <- max(abs(as.numeric(x$value[match(allc, x$cell)]) - mine))
    cat("verdict.csv", rl, "rates vs cells.csv: largest difference", d, "\n")
  }
}
cat("\nOracle validity (null cells): |oracle_cov - .95|/se, |oracle_z2 - 1|/se, |oracle_skc - exp|/se, max over cells 1-11:\n")
nl <- cc[cc$role != "power", ]
cat(round(max(abs(nl$oracle_cov - .95) / nl$oracle_cov_mcse), 2),
    round(max(abs(nl$oracle_z2 - 1) / nl$oracle_z2_mcse), 2),
    round(max(abs(nl$oracle_skc - nl$exp_oracle_skill_crps) / nl$oracle_skc_mcse, na.rm = TRUE), 2), "\n")
