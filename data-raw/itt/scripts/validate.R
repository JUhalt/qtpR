# Independent base-R cross-check of the DerSimonian-Laird re-pools (no packages).
# Usage: Rscript validate.R <extract_dir> <build_dir>
args <- commandArgs(trailingOnly = TRUE)
ex <- args[1]; bd <- args[2]

dl <- function(y, v) {
  w <- 1 / v; k <- length(y)
  yf <- sum(w * y) / sum(w)
  Q <- sum(w * (y - yf)^2)
  cc <- sum(w) - sum(w^2) / sum(w)
  t2 <- max(0, (Q - (k - 1)) / cc)
  ws <- 1 / (v + t2)
  est <- sum(ws * y) / sum(ws); se <- sqrt(1 / sum(ws))
  c(k = k, est = est, se = se, lo = est - 1.96 * se, hi = est + 1.96 * se,
    tau = sqrt(t2), Q = Q, I2 = 100 * max(0, (Q - (k - 1)) / Q))
}
pm <- function(y, v) {  # Paule-Mandel tau^2 by bisection
  k <- length(y)
  f <- function(t2) { w <- 1 / (v + t2); m <- sum(w * y) / sum(w); sum(w * (y - m)^2) - (k - 1) }
  if (f(0) <= 0) return(0)
  lo <- 0; hi <- 10
  for (i in 1:200) { mid <- (lo + hi) / 2; if (f(mid) > 0) lo <- mid else hi <- mid }
  t2 <- (lo + hi) / 2
  w <- 1 / (v + t2)
  c(est = sum(w * y) / sum(w), se = sqrt(1 / sum(w)), tau = sqrt(t2))
}
num <- function(x) as.numeric(gsub(",", "", x))

out <- list()
for (rel in c("rt", "st")) {
  t <- read.csv(file.path(ex, paste0("knez_", rel), "final", "table.csv"), stringsAsFactors = FALSE,
                encoding = "UTF-8")
  t <- t[t$row_type == "study", ]
  y <- num(t$Z); N <- num(t$N)
  out[[paste0("knez_rows_", rel, "_DL")]] <- dl(y, 1 / (N - 3))
  out[[paste0("knez_rows_", rel, "_PM")]] <- pm(y, 1 / (N - 3))
  pub <- t$public_dataset == ""
  out[[paste0("knez_rows_published_", rel, "_DL")]] <- dl(y[pub], 1 / (N[pub] - 3))
  out[[paste0("knez_rows_published_", rel, "_PM")]] <- pm(y[pub], 1 / (N[pub] - 3))
}
s <- read.csv(file.path(bd, "samples.csv"), stringsAsFactors = FALSE, encoding = "UTF-8")
for (rel in unique(s$relation)) {
  d <- s[s$relation == rel, ]
  out[[paste0("samples_", rel, "_DL")]] <- dl(d$estimate, d$se^2)
  out[[paste0("samples_", rel, "_PM")]] <- pm(d$estimate, d$se^2)
  p <- d[d$published == "TRUE" | d$published == TRUE, ]
  out[[paste0("samples_published_", rel, "_DL")]] <- dl(p$estimate, p$se^2)
  out[[paste0("samples_published_", rel, "_PM")]] <- pm(p$estimate, p$se^2)
  ref <- p[p$migrant_type == "Refugee", ]
  out[[paste0("samples_published_refugee_", rel, "_DL")]] <- dl(ref$estimate, ref$se^2)
  cw <- d[grepl("Cowling2019", d$paper_member_of), ]
  out[[paste0("cowling_members_", rel, "_DL")]] <- dl(cw$estimate, cw$se^2)
}
for (n in names(out)) cat(sprintf("%-55s %s\n", n, paste(sprintf("%s=%.4f", names(out[[n]]), out[[n]]), collapse = " ")))
