# Independent check of the SCO-016 report section: recompute from cells.csv (read only).
d <- read.csv("C:/qtpR-sim/out-sim3/SCO-016/cells.csv", stringsAsFactors = FALSE)
cat("rows", nrow(d), "looks", paste(unique(d$look), collapse = ","), "n", paste(unique(d$n), collapse = ","), "\n")
cat("modes", paste(unique(d$mode), collapse = ","), "seeds", paste(unique(d$base_seed), collapse = ","), "\n")
cat("r_md5", paste(unique(d$r_md5), collapse = ","), "script_md5", paste(unique(d$script_md5), collapse = ","), "\n")
cat("design", paste(unique(d$design), collapse = " / "), "\n")
cat("null_maxdiff max", max(d$null_maxdiff, na.rm = TRUE), "non-NA cells", sum(!is.na(d$null_maxdiff)), "\n")
cat("path_maxdiff max", format(max(d$path_maxdiff), digits = 4), "min path_programs", min(d$path_programs), "\n")
cat("direct_maxdiff max", max(d$direct_maxdiff), "share0 range", range(d$share0), "warned_blank range", range(d$warned_blank), "\n")
cat("family values", paste(unique(d$family), collapse = ","), "\n")
setB <- c("M", "M_scope", "S1", "D1", "D2")
Lq <- function(x, col) {
  k <- split(x, x$class)
  v <- mean(sapply(k, function(z) mean(z[[col]])))
  m <- sqrt(sum(sapply(k, function(z) sum(z[[paste0(col, "_mcse")]]^2) / nrow(z)^2))) / length(k)
  c(v, m)
}
Fq <- function(x, col) c(mean(x[[col]]), sqrt(sum(x[[paste0(col, "_mcse")]]^2)) / nrow(x))
for (u in c(.05, .10, .20)) for (s in c("A", "B")) {
  x <- d[abs(d$u - u) < 1e-9, ]
  if (s == "B") x <- x[x$scenario %in% setB, ]
  for (q in c("change_zero", "flip_log_zero", "flip_crps_zero")) {
    h <- if (q == "change_zero") .02 else .05
    r <- if (q == "change_zero") Lq(x, q) else Fq(x, q)
    st <- if (r[1] - 3 * r[2] > h) "above" else if (r[1] + 3 * r[2] <= h) "below" else "unresolved"
    cat(sprintf("u=%.2f %s cells=%d %-15s %.6f %.6f %s (q-h)/m=%.1f\n", u, s, nrow(x), q, r[1], r[2], st, (r[1] - h) / r[2]))
  }
}
# S5 coverage ref and zero in M and M_scope
x <- d[d$scenario %in% c("M", "M_scope"), ]
print(aggregate(cbind(cov_ref, cov_zero) ~ scenario + u, data = x, FUN = mean))
