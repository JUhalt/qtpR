# Scores the alternative SE rules of decision D2 (estimates replaced as proposed).
# Run from the repository root with Rscript. Loads the package from the source,
# takes the bundled sheet as it stood before round 5 and applies the changes in
# memory. Writes only data-raw/tpb-corrections-5-se-rules.txt. Nothing is changed
# in the sheet. Round 5 and the sixth file were applied on 2026-12-19, so the
# bundled sheet is no longer the one this script expects: to rerun it, put the
# sheet of the commit before that change in place first.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
sheet <- utils::read.csv("inst/extdata/tpb.csv",
                         colClasses = "character", na.strings = "", encoding = "UTF-8")
numcols <- c("year", "estimate", "se", "delta", "delta_se", "anchor_year")
for (c in numcols) sheet[[c]] <- as.numeric(sheet[[c]])
rows <- 332:343
est <- c(.35, .29, .44, .42, .33, .14, .20, .22, .29, .46, .25, .61)
se <- list(
  printed   = c(.03, .03, .02, .04, .03, .03, .11, .06, .10, .07, .05, .09),
  ratio     = c(.024419, .024167, .015714, .032941, .024146, .023333, .084615, .045517, .078378, .054576, .040323, .066951),
  relia     = c(.024298, .024146, .015892, .032360, .023793, .023632, .086334, .046796, .080424, .053900, .039154, .067476),
  qbased    = c(.025748, .021637, .023310, .027074, .023371, .022071, .089685, .046103, .129021, .087111, .051867, .087857),
  nrule     = c(.004488, .005003, .005873, .005262, .005074, .008412, .008841, .013367, .009288, .018598, .009311, .014079))
apply_rows <- function(d, e, s) {
  for (i in seq_along(rows)) {
    r <- rows[i]
    # a row that is its own commitment carries its new values (as apply-tpb-corrections.R does)
    own <- which(d$anchor_source %in% d$source[r] & d$relation == d$relation[r])
    d$delta[own] <- e[i]; d$delta_se[own] <- s[i]
    d$estimate[r] <- e[i]; d$se[r] <- s[i]
  }
  d
}
summ <- function(d) {
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  s <- summary(fit)
  c(included = s$included, scored = s$accuracy_n, mean_crps = s$mean_crps,
    coverage = s$coverage_95, mean_z = s$mean_z, mean_z2 = s$mean_z2,
    skill_crps = s$skill_crps, skill_crps_se = s$skill_crps_se,
    skill_log = s$skill_log, skill_log_se = s$skill_log_se, signed_total = s$signed_total,
    z332 = fit$rows$z[332], z333 = fit$rows$z[333], z334 = fit$rows$z[334])
}
out <- rbind(`present sheet` = summ(sheet))
for (nm in names(se)) out <- rbind(out, summ(apply_rows(sheet, est, se[[nm]])))
rownames(out) <- c("present sheet", paste("observed r, SE", names(se)))
options(width = 220)
sink("data-raw/tpb-corrections-5-se-rules.txt")
print(signif(out, 7))
sink()
print(signif(out, 7))
