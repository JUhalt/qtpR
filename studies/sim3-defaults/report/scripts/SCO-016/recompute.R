# Recompute the deciding quantities of SCO-016 from cells.csv (read-only).
# Estimators as in protocol.md section 7 (class-weighted mean for L; equal cell weights for flip shares).
x <- read.csv("C:/qtpR-sim/out-sim3/SCO-016/cells.csv", stringsAsFactors = FALSE)
cat("rows:", nrow(x), " looks:", paste(sort(unique(x$look)), collapse = ","), " cells:", length(unique(x$cell)), "\n")
cat("mode:", paste(unique(x$mode), collapse = ","), " base_seed:", paste(unique(x$base_seed), collapse = ","), "\n")
cat("n per cell: min", min(x$n), "max", max(x$n), "\n")
cat("design:", paste(unique(x$design), collapse = " / "), "\n")
cat("r_md5:", paste(unique(x$r_md5), collapse = ","), " script_md5:", paste(unique(x$script_md5), collapse = ","), "\n")
u0 <- x[x$u == 0, ]
cat("null check: largest null_maxdiff over u = 0 cells:", max(u0$null_maxdiff), " (missing:", sum(is.na(u0$null_maxdiff)), ")\n")
cat("full-package check: largest path_maxdiff:", format(max(x$path_maxdiff)), " min path_programs:", min(x$path_programs), "\n")
cat("direct check: largest direct_maxdiff:", format(max(x$direct_maxdiff)), " min share0:", min(x$share0), "\n")
cat("warned_blank: min", min(x$warned_blank), " warn_other: max", max(x$warn_other), "\n")
cat("cells per u:", paste(names(table(x$u)), table(x$u), sep = "=", collapse = " "), "\n")
SET_B <- c("M", "M_scope", "S1", "D1", "D2")
class_mean <- function(d, col) {
  k <- split(d, d$class)
  c(est = mean(sapply(k, function(z) mean(z[[col]]))),
    mcse = sqrt(sum(sapply(k, function(z) sum(z[[paste0(col, "_mcse")]]^2) / nrow(z)^2))) / length(k))
}
cell_mean <- function(d, col) c(est = mean(d[[col]]), mcse = sqrt(sum(d[[paste0(col, "_mcse")]]^2)) / nrow(d))
status <- function(q, m, h) if (q - 3 * m > h) "above" else if (q + 3 * m <= h) "below" else "unresolved"
out <- NULL
for (u in c(.05, .10, .20)) for (s in c("A", "B")) {
  d <- x[x$u == u, ]
  if (s == "B") d <- d[d$scenario %in% SET_B, ]
  q <- rbind(class_mean(d, "change_zero"), cell_mean(d, "flip_log_zero"), cell_mean(d, "flip_crps_zero"))
  h <- c(.02, .05, .05)
  r <- data.frame(u = u, set = s, cells = nrow(d), classes = length(unique(d$class)),
                  quantity = c("L", "flip_log", "flip_crps"), value = round(q[, "est"], 4),
                  mcse = round(q[, "mcse"], 5), threshold = h,
                  z_from_threshold = round((q[, "est"] - h) / q[, "mcse"], 1),
                  status = mapply(status, q[, "est"], q[, "mcse"], h),
                  literal = ifelse(q[, "est"] > h, "above", "not above"))
  out <- rbind(out, r)
}
cat("\nDeciding quantities, look 1 (z_from_threshold = (value - threshold) / MCSE):\n")
print(out, row.names = FALSE)
cat("\nabove:", sum(out$status == "above"), " below:", sum(out$status == "below"), " unresolved:", sum(out$status == "unresolved"), "\n")
cat("verdict by the rule:", if (any(out$status == "above")) "TRIGGERED" else if (all(out$status == "below")) "NOT TRIGGERED" else "no verdict yet", "\n")
cat("literal reading:", if (any(out$literal == "above")) "triggered" else "not triggered", "\n")
cat("\nPaired change in mean skill (zero minus ref) and stop shares, equal cell weights:\n")
for (u in c(0, .05, .10, .20)) {
  d <- x[x$u == u, ]; b <- d[d$scenario %in% SET_B, ]
  cat(sprintf("u=%.2f A dskill_log %+.4f (%.4f) dskill_crps %+.5f | B dskill_log %+.4f (%.4f) | stop_nontheory %.4f stopped_affected %.4f passed_affected %.4f\n",
      u, cell_mean(d, "dskill_log_zero")[1], cell_mean(d, "dskill_log_zero")[2], cell_mean(d, "dskill_crps_zero")[1],
      cell_mean(b, "dskill_log_zero")[1], cell_mean(b, "dskill_log_zero")[2],
      mean(d$stop_nontheory), cell_mean(d, "stopped_affected")[1], cell_mean(d, "passed_affected")[1]))
}
cat("\nSigned change in BA against the scenario classes (class-weighted), set A and B:\n")
for (u in c(.05, .10, .20)) {
  d <- x[x$u == u, ]; b <- d[d$scenario %in% SET_B, ]
  a1 <- class_mean(d, "drecall_zero"); b1 <- class_mean(b, "drecall_zero")
  cat(sprintf("u=%.2f A %+.4f (%.4f)  B %+.4f (%.4f)\n", u, a1[1], a1[2], b1[1], b1[2]))
}
