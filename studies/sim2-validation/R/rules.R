# Classification rules (PROTOCOL-AMENDMENT.md, section 4). Rules map stored per-program
# features (a matrix, one row per program) to labels in {progressive, maturing, stagnant,
# degenerative, unclassified}. Nothing here is fitted except the tuned accuracy-core
# thresholds (report.R), which use calibration seeds only.

CLASSES <- c("progressive", "maturing", "stagnant", "degenerative")
LABELS <- c(CLASSES, "unclassified")
COLLAPSED <- c(progressive = "progressive", maturing = "no_change", stagnant = "no_change",
               degenerative = "degenerative", unclassified = "unclassified")
CLASSES3 <- c("progressive", "no_change", "degenerative")
crosswalk <- c(improving = "progressive", tapering = "maturing", stable = "stagnant",
               worsening = "degenerative", unclassified = "unclassified")

cols <- function(X, stem, t = 1:6) X[, paste0(stem, t), drop = FALSE]
wmean <- function(M) { v <- rowMeans(M, na.rm = TRUE); v[is.nan(v)] <- NA; v }

# Frozen V12 operationalization (studies/sim1-trajectory-labels/validation.R::v12_rule) with the early window
# moved to the first two periods that have scored rows; identical to v12_rule() when those
# are periods 1-2 (checked in tests/check-extension.R).
v12_window <- function(annual, mae, h) {
  has <- !is.na(mae)
  first2 <- t(apply(has, 1, function(x) { w <- which(x); c(w[1], w[2]) }))
  pick <- function(M, idx) M[cbind(seq_len(nrow(M)), idx)]
  early <- (pick(annual, first2[, 1]) + pick(annual, first2[, 2])) / 2
  e_mae <- (pick(mae, first2[, 1]) + pick(mae, first2[, 2])) / 2
  late <- rowMeans(annual[, 5:6, drop = FALSE]); level <- rowMeans(annual)
  drift <- rowMeans(mae[, 5:6, drop = FALSE]) - e_mae
  ans <- rep("unclassified", length(level))
  ok <- !is.na(drift) & !is.na(early)
  ans[ok & level > h & late > 0 & late - early >= -h & drift <= .02] <- "improving"
  ans[ok & level > h & late > 0 & late < early - h & drift <= .04] <- "tapering"
  ans[ok & abs(level) <= h & abs(late) <= h] <- "stable"
  ans[ok & level < -h & late < -h & drift > .02] <- "worsening"
  unname(crosswalk[ans])
}

# V12 Table 1 operationalization: per-period TQ divided by the 6 core relations.
rule_v12 <- function(X, holdout = "none", h = .005) {
  annual <- cols(X, paste0("meta_", holdout, "_tq")) / X[, "meta_J0"]
  annual[is.na(annual)] <- 0
  v12_window(annual, cols(X, paste0("meta_", holdout, "_mae")), h)
}

# Legacy rule as in PROTOCOL.md: share of nondecreasing cumulative-TQ transitions between
# periods (5 transitions; a transition is nondecreasing when the period's TQ is >= 0, empty
# periods count as flat); >= .90 -> progressive, otherwise unclassified.
rule_legacy <- function(X, holdout = "none") {
  tq <- cols(X, paste0("meta_", holdout, "_tq"), 2:6)
  tq[is.na(tq)] <- 0
  nd <- rowMeans(tq >= 0)
  ifelse(nd >= .90, "progressive", "unclassified")
}
# Secondary variant (new): year-to-year transitions as accumulated by qtp_trajectory(), with
# "< .50 -> degenerative" (V12's "mostly degenerative").
rule_legacy_years <- function(X, holdout = "none") {
  nd <- X[, paste0("meta_", holdout, "_nondecreasing")]
  ifelse(is.na(nd), "unclassified", ifelse(nd >= .90, "progressive", ifelse(nd < .50, "degenerative", "unclassified")))
}

# Fresh-sample MAE comparator with the PROTOCOL.md thresholds (.03, .025). fresh_mae1 is
# structurally missing (founding checkpoints have no fresh comparison), so the early window
# is period 2.
rule_comparator <- function(X) {
  f <- cols(X, "fresh_mae")
  early <- wmean(f[, 1:2, drop = FALSE]); mid <- wmean(f[, 3:4]); late <- wmean(f[, 5:6])
  lab <- ifelse(abs(late - early) <= .03, "stable", ifelse(late - early > .03, "worsening",
                ifelse(mid - late < .025, "tapering", "improving")))
  lab[is.na(lab)] <- "unclassified"
  unname(crosswalk[lab])
}

# Accuracy-core features. level "study": study-level first-seen rows (needs primary-sample
# IDs and dates); level "meta": checkpoint rows under holdout "later" (no membership needed).
ac_features <- function(X, level = c("study", "meta")) {
  level <- match.arg(level)
  if (level == "study") {
    b2 <- cols(X, "study_b2"); z2 <- cols(X, "study_z2"); sk <- cols(X, "study_skill")
    rn <- X[, "rev_n"]; rp <- X[, "rev_prospective"]; rt <- X[, "rev_t_relation"]
    nn <- X[, "novel_n"]; nb <- X[, "novel_b2"]; ns <- X[, "novel_skill"]
  } else {
    b2 <- cols(X, "metaac_b2"); z2 <- cols(X, "metaac_z2"); sk <- cols(X, "metaac_skill")
    rn <- X[, "metaac_rev_n"]; rp <- X[, "metaac_rev_prospective"]; rt <- X[, "metaac_rev_t_relation"]
    nn <- X[, "metaac_novel_n"]; nb <- X[, "metaac_novel_b2"]; ns <- X[, "metaac_novel_skill"]
  }
  Be <- sqrt(pmax(0, wmean(b2[, 2:3]))); Bl <- sqrt(pmax(0, wmean(b2[, 5:6])))
  data.frame(dB = Bl - Be, B_late = Bl,
             z2_excess = wmean(z2[, 5:6]) - 1,
             dz2 = wmean(z2[, 5:6]) - wmean(z2[, 2:3]),
             skill_late = wmean(sk[, 5:6]),
             rev_prosp = ifelse(rn > 0, rp, 0),
             rev_t = ifelse(is.na(rt), 0, rt),
             novel = nn > 0, B_new = sqrt(pmax(0, nb)),
             novel_skill = ns)
}

AC_APRIORI <- c(g = .05, c = .5, b_N = .10, s_N = 0, s_A = .01, r = 1.96)
AC_GRID <- list(g = c(.02, .03, .04, .05, .06, .08, .10), c = c(.1, .25, .5, 1, 2), b_N = c(.05, .10, .15),
                s_N = c(0, .005, .01), s_A = c(0, .005, .01, .02), r = c(0, 1, 1.645, 1.96))

# Accuracy-core rule (ordered decision list). variant "bias" uses the noise-corrected RMS bias
# path; "calibration" replaces dB by the change in mean z^2 (g then in z^2 units, x 10).
rule_ac <- function(F, th = AC_APRIORI, variant = "bias") {
  d <- if (variant == "bias") F$dB else F$dz2
  g <- th[["g"]] * (if (variant == "bias") 1 else 10)
  lab <- rep("unclassified", nrow(F))
  set <- function(cond, value) { cond <- cond & lab == "unclassified" & !is.na(cond); lab[cond] <<- value }
  set(F$novel & F$B_new >= th[["b_N"]], "degenerative")
  set(F$novel & F$B_new < th[["b_N"]] & F$novel_skill >= th[["s_N"]], "progressive")
  set(d >= g, "degenerative")
  set(d <= -g & F$rev_prosp > .5 & F$rev_t >= th[["r"]], "progressive")
  set(F$rev_prosp > .5 & F$skill_late >= th[["s_A"]], "progressive")
  set(abs(d) < g & F$z2_excess <= th[["c"]], "maturing")
  set(abs(d) < g & F$z2_excess > th[["c"]], "stagnant")
  lab
}

# Accuracy-core rule without provenance metadata: every program is treated as having no
# prospective revisions and no novel commitments, so only accuracy features decide.
rule_ac_nometa <- function(F, th = AC_APRIORI, variant = "bias") {
  F$novel <- FALSE; F$rev_prosp <- 0
  rule_ac(F, th, variant)
}

# Metadata-only baseline (pre-specified): anchor types and dates plus one bias number for
# novel relations; no accuracy trend. novel -> degenerative if B_new >= b_N, else
# progressive; prospective revisions -> progressive; anything else -> maturing.
rule_metadata <- function(F, b_N = AC_APRIORI[["b_N"]]) {
  ifelse(F$novel, ifelse(!is.na(F$B_new) & F$B_new >= b_N, "degenerative", "progressive"),
         ifelse(F$rev_prosp > .5, "progressive", "maturing"))
}

# Provenance gate: programs whose metadata show prospective content get the metadata-only
# label; all others keep the base rule's label. Gives legacy, V12 and the comparator the same
# provenance information as the accuracy-core rule.
gate_metadata <- function(base, F) {
  gated <- F$novel | F$rev_prosp > .5
  ifelse(gated, rule_metadata(F), base)
}

# Realized latent class (manipulation check and secondary truth): the generative definitions
# applied to each program's realized bias paths. "absolute" uses the accuracy floor for
# maturing; "calibrated" applies the calibration clause (maturing = no systematic change and
# the first commitments' realized errors within their stated SEs: RMS z <= zf_max).
latent_class <- function(X, eps = EXT$eps, kappa = EXT$kappa, floor = EXT$floor,
                         version = c("absolute", "calibrated")) {
  version <- match.arg(version)
  B <- cols(X, "latent_B")
  G <- B[, 6] - B[, 2]
  Bmax <- apply(B[, 2:6, drop = FALSE], 1, max, na.rm = TRUE); Bmin <- apply(B[, 2:6, drop = FALSE], 1, min, na.rm = TRUE)
  gain_v1 <- X[, "latent_Bv1_6"] - B[, 6]  # bias removed by revising, relative to never revising
  pr <- X[, "latent_prospective_revisions"] == 1; pn <- X[, "latent_new_prospective"] == 1
  Bn <- X[, "latent_Bnew"]; nv <- X[, "latent_naive_new"]
  lab <- rep("indeterminate", nrow(X))
  set <- function(cond, v) { cond <- cond & lab == "indeterminate" & !is.na(cond); lab[cond] <<- v }
  set(G >= kappa | (pn & Bn >= kappa), "degenerative")
  set((pr & gain_v1 >= kappa) | (pn & Bn <= floor & nv >= EXT$naive_gap), "progressive")
  if (version == "absolute") {
    set(!pn & !pr & abs(G) < eps & Bmax <= floor, "maturing")
  } else {
    set(!pn & !pr & abs(G) < eps & X[, "latent_zf_rms"] <= EXT$zf_max, "maturing")
  }
  set(!pn & abs(G) < eps & Bmin >= kappa, "stagnant")
  lab
}

confusion <- function(truth, label, classes = CLASSES) {
  table(factor(truth, classes), factor(label, c(classes, "unclassified")))
}
balanced_accuracy <- function(cm) {
  k <- rownames(cm)
  mean(diag(cm[k, k, drop = FALSE]) / rowSums(cm))
}
macro_f1 <- function(cm) {
  k <- rownames(cm)
  rec <- diag(cm[k, k, drop = FALSE]) / rowSums(cm)
  prec <- diag(cm[k, k, drop = FALSE]) / pmax(1, colSums(cm[, k, drop = FALSE]))
  f <- ifelse(rec + prec > 0, 2 * rec * prec / (rec + prec), 0)
  mean(f)
}
