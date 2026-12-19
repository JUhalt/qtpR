# Independent recomputation for the check of the CHB-016 section. Reads only.
d <- read.csv("C:/qtpR-sim/out-sim3/CHB-016/cells.csv", stringsAsFactors = FALSE)
tm <- read.csv("C:/qtpR-sim/out-sim3/CHB-016/timing.csv", stringsAsFactors = FALSE)
cat("columns with loo:", head(grep("loo", names(d), value = TRUE), 5), "\n")
sfx <- c("pm", grep("^cur_warn_", names(d), value = TRUE))
print(grep("^cur_warn_[a-z]+$", names(d), value = TRUE))
for (ch in c("pm", "loo")) {
  for (r in c("cur_warn_", "cs_warn_", "r95_warn_", "rB_warn_")) {
    v <- paste0(r, ch)
    if (!v %in% names(d)) { cat("missing", v, "\n"); next }
    cat(sprintf("%-14s", v), paste(sprintf("%d:%.4f", d$cell, d[[v]]), collapse = " "), "\n")
  }
}
cat("\nnew sign rule rates (all programs or eval):\n")
for (v in c("new_sign_pm", "new_sign_loo")) if (v %in% names(d))
  cat(v, paste(sprintf("%d:%.4f", d$cell, d[[v]]), collapse = " "), "\n")
cat("\nprograms:", sum(d$n_reps), "done", sum(d$n_done), "fail", sum(d$n_fail),
    "other warnings", sum(d$n_programs_other_warning), "\n")
cat("pkg_diff_max", max(d$pkg_diff_max, na.rm = TRUE), "verdict disagree", sum(d$n_verdict_disagree, na.rm = TRUE), "\n")
nul <- d$role != "power"
cat("null cells:", sum(nul), "\n")
dc <- abs(d$oracle_cov[nul] - .95) / d$oracle_cov_mcse[nul]
dz <- abs(d$oracle_z2[nul] - 1) / d$oracle_z2_mcse[nul]
ds <- abs(d$oracle_skc[nul] - d$exp_oracle_skill_crps[nul]) / d$oracle_skc_mcse[nul]
cat(sprintf("max dev in MC SEs: cov %.2f z2 %.2f skc %.2f\n", max(dc), max(dz), max(ds)))
cat("secs_total sum:", sum(tm$secs_total), " core-hours:", sum(tm$secs_total) / 3600, "\n")
cat("parts reused:", sum(tm$parts_reused), "\n")
cat("scored min/max by cell:\n"); print(d[, c("cell", "n_scored_min", "n_scored_max", "n_skill_min", "n_skill_max")])
