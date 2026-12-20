# sim4-moderator-levels. The pooled common level spread and its Q-profile interval (protocol.md,
# P5 and ruling R2 of P18). A fact about the real sheet, computed from its printed levels only; it
# reads no simulation output and calls no function of the package.
#
# Rscript spread-interval.R --repo=<package source>
#
# Model: the printed level l of group g (one review and label; 18 groups, 81 levels with an SE)
# is y = mu_g + u + e, with mu_g a free mean per group, u ~ N(0, s^2) common to all groups, and
# e ~ N(0, se^2). Generalized Q(s^2) = sum over groups and levels of (y - mu_g(s^2))^2 / (se^2 + s^2),
# mu_g(s^2) the inverse-variance mean of group g at s^2. Q(s^2) falls in s^2 and has, under the
# model, a chi-square distribution with 81 - 18 = 63 df. Paule-Mandel (PM) estimate: Q(s^2) = 63.
# Q-profile 95% interval (Viechtbauer, 2007): Q(s^2) = the .975 and .025 quantiles of chi-square(63);
# a limit is 0 if Q(0) is already below its quantile. Spreads are printed as SDs (s, not s^2).
# Shared studies between levels are ignored (overlap 0), as in the DerSimonian-Laird (DL) values of P5.

args <- commandArgs(TRUE)
repo <- sub("^--repo=", "", grep("^--repo=", args, value = TRUE))
if (length(repo) != 1L) stop("usage: Rscript spread-interval.R --repo=<package source>")
sh <- utils::read.csv(file.path(repo, "inst/extdata/tpb.csv"), stringsAsFactors = FALSE, na.strings = c("", "NA"))
lv <- utils::read.csv(file.path(repo, "data-raw/tpb-moderator-levels.csv"), stringsAsFactors = FALSE)
stopifnot(unname(tools::md5sum(file.path(repo, "inst/extdata/tpb.csv"))) == "5862b108056e5f70d1bdf864b62d001f",
          unname(tools::md5sum(file.path(repo, "data-raw/tpb-moderator-levels.csv"))) == "c3d70b799e5132697767898618130dbe")
r <- lv$row[!is.na(sh$se[lv$row]) & !is.na(sh$estimate[lv$row])]
y <- sh$estimate[r]; se <- sh$se[r]; g <- paste(sh$source_id[r], sh$relation[r], sep = "|")
k <- length(y); G <- length(unique(g)); df <- k - G
Q <- function(s2) {
  w <- 1 / (se^2 + s2)
  mu <- tapply(w * y, g, sum) / tapply(w, g, sum)
  sum(w * (y - mu[g])^2)
}
solve_for <- function(target) if (Q(0) <= target) 0 else stats::uniroot(function(s2) Q(s2) - target, c(0, 1), tol = 1e-14)$root
pm <- solve_for(df)
lo <- solve_for(stats::qchisq(.975, df))
hi <- solve_for(stats::qchisq(.025, df))
cat(sprintf("levels with an SE: %d in %d groups; df %d; Q(0) = %.3f\n", k, G, df, Q(0)))
cat(sprintf("pooled common spread (PM): %.4f; Q-profile 95%% interval: %.4f to %.4f\n", sqrt(pm), sqrt(lo), sqrt(hi)))
for (s in c(.04, .08, .16))
  cat(sprintf("uniform spread %.2f: %s the interval\n", s, if (s > sqrt(lo) && s < sqrt(hi)) "inside" else "outside"))
