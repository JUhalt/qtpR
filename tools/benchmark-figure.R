# Draws the benchmark design on the TPB data: tpb-benchmark.png
#
# Written for tpb.csv as corrected on 2026-12-19 (NEWS.md), and revised for the
# sheet of 2026-12-20, in which the 93 moderator-level rows are set apart (each
# under its own label and anchored on itself, so never scored) and for the
# sheet of 2027-01-01 (556 rows; after the last corrections of that day, the
# perceived-control value is founded by Godin & Kok, 1996, and the attitude
# value by Van den Putte, 1993). The caption's numbers are computed from the
# data. Its claims about particular rows are
# checked below with stopifnot(), so the script stops instead of drawing a
# caption that the data no longer support. After a change to tpb.csv, read the
# failing check and revise the caption. Two phrases are plain text that the
# script cannot check: the date in the data line, and the subtitle's remark
# that sources may share primary studies (data-raw/tpb-overlap maps which do).
#
# For each relation the founding meta-analysis sets the commitment delta, which
# then stays fixed. Under qtp()'s default holdout = "source" the founding source
# is held out, rows dated before the founding year are excluded, and estimates
# from other sources published in or after the founding year are scored against
# delta's 95% predictive interval. Many of those sources share primary studies,
# so the scored rows are not independent. The caption numbers on tau (estimator,
# influential row, sign flags, coverage too wide) come from qtp_check(fit).
#
# Usage, from the repository root:
#   Rscript tools/benchmark-figure.R [output_dir] [repo_root]
# output_dir defaults to man/figures and repo_root to ".".
args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) >= 1L) args[[1L]] else file.path("man", "figures")
root <- if (length(args) >= 2L) args[[2L]] else "."
suppressMessages(pkgload::load_all(root, quiet = TRUE))
library(ggplot2)

tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
stopifnot(identical(fit$holdout, "source"), identical(fit$tau, "relation"))
# Sensitivity: each row's tau from rows of strictly earlier years only.
fit_preq <- suppressWarnings(qtp(tpb, commitment = "provided", tau = "prequential"))
ck <- suppressWarnings(qtp_check(fit))
q <- stats::qnorm(.975)

# ---------------------------------------------------------------- choice of relations
is_scored <- function(r) r$included & !is.na(r$covered_95)
count_scored <- function(r) {
  s <- r[is_scored(r), ]
  out <- do.call(rbind, lapply(split(s, s$relation), function(x)
    data.frame(relation = x$relation[1L], scored = nrow(x), inside = sum(x$covered_95),
               sources = length(unique(x$source_id)))))
  out[order(-out$scored, -out$sources, out$relation), ]
}
ranking <- count_scored(fit$rows)
ranking_preq <- count_scored(fit_preq$rows)
stopifnot(identical(sort(ranking$relation), sort(ranking_preq$relation)),
          sum(ranking$scored) == sum(ranking_preq$scored))
panels <- c(Att_to_Int = "Attitude \u2192 intention",
            SN_to_Int  = "Subjective norm \u2192 intention",
            Int_to_Beh = "Intention \u2192 behavior",
            PBC_to_Int = "Perceived behavioral control \u2192 intention")
# The panels keep the order above; the check is that they are the four
# relations with the most scored estimates, in whatever order those rank.
stopifnot(setequal(ranking$relation[1:4], names(panels)))
# The lowest coverage among relations with at least ten scored estimates (a
# relation with two or three estimates says little).
big <- ranking[ranking$scored >= 10L, ]
lowest <- big[which.min(big$inside / big$scored), ]
plain_relation <- function(rel) {
  words <- c(Att = "attitude", SN = "subjective norm", PBC = "perceived behavioral control",
             Int = "intention", Beh = "behavior")
  parts <- strsplit(rel, "_to_", fixed = TRUE)[[1L]]
  if (length(parts) == 2L && all(parts %in% names(words)))
    paste(words[parts[1L]], "\u2192", words[parts[2L]]) else rel
}

d <- fit$rows[fit$rows$relation %in% names(panels), ]
d$panel <- factor(panels[d$relation], levels = panels)

# The predictive SD the package uses: qtp() sets commitment_sd =
# sqrt(delta_se^2 + anchor_tau_share * tau^2) (R/program.R) and qtp_accuracy()
# adds se^2 and tau^2 (R/accuracy.R), so
#   pred_sd = sqrt(se^2 + delta_se^2 + anchor_tau_share * tau^2 + tau^2).
# Each delta here is one estimate from the data, so anchor_tau_share = 1 and tau
# enters twice: once for the founding estimate's own deviation from the average
# effect, once for the new estimate's. tau is the DerSimonian-Laird estimate
# (qtp_tau(), R/accuracy.R).
s_chk <- d[is_scored(d), ]
stopifnot(all(d$anchor_tau_share == 1),
          max(abs(s_chk$pred_sd - sqrt(s_chk$se^2 + s_chk$delta_se^2 + 2 * s_chk$tau^2))) < 1e-12)

# ---------------------------------------------------------------- row roles
roles <- c(inside   = "Scored, inside its PI",
           outside  = "Scored, outside its PI",
           noscore  = "No SE reported (not scored)",
           founding = "Founding estimate (sets \u03b4; held out)",
           heldout  = "Founding source, other estimate (held out)",
           before   = "Before the founding year (excluded)")
role <- ifelse(d$same_source %in% TRUE,
               ifelse(d$year == d$anchor_year, "founding", "heldout"),
        ifelse(!d$included, "before",
        ifelse(is.na(d$covered_95), "noscore",
        ifelse(d$covered_95, "inside", "outside"))))
stopifnot(!anyNA(role), all(d$included == role %in% c("inside", "outside", "noscore")),
          all(d$before_anchor[role == "before"] %in% TRUE),
          all(tapply(d$delta, d$relation, function(v) length(unique(v))) == 1L),
          all(tapply(role == "founding", d$relation, sum) == 1L))
d$role <- droplevels(factor(roles[role], levels = roles))

# Rows sharing a relation and year are spread to the right only, founding row
# first, so the founder sits at its year and every scored row at or after it.
d <- d[order(d$relation, d$year, d$role != roles[["founding"]], d$estimate), ]
d$x <- d$year + stats::ave(d$year, d$relation, d$year, FUN = function(v) {
  k <- length(v)
  if (k == 1L) 0 else (seq_len(k) - 1) * min(.3, .8 / (k - 1))
})
stopifnot(all(d$x[d$role == roles[["founding"]]] == d$anchor_year[d$role == roles[["founding"]]]),
          all(d$x[d$included] >= d$anchor_year[d$included]))
d$lo <- d$estimate - q * d$se
d$hi <- d$estimate + q * d$se

# Predictive intervals of the scored rows, not truncated.
scored <- d[is_scored(d), ]
scored$pi_lo <- scored$delta - q * scored$pred_sd
scored$pi_hi <- scored$delta + q * scored$pred_sd

# ---------------------------------------------------------------- per-panel numbers
per_relation <- do.call(rbind, lapply(split(d, d$relation), function(x) {
  f <- x[x$role == roles[["founding"]], ]
  s <- scored[scored$relation == f$relation, ]
  p <- ranking_preq[ranking_preq$relation == f$relation, ]
  data.frame(relation = f$relation, panel = f$panel, founding_source = f$anchor_source,
             founding_year = f$anchor_year, delta = f$delta, delta_se = f$delta_se, tau = f$tau,
             evaluated = sum(x$included), scored = nrow(s), inside = sum(s$covered_95),
             sources = length(unique(s$source_id)), half_width = stats::median(q * s$pred_sd),
             cross_1 = sum(s$pi_hi > 1), cross_minus_1 = sum(s$pi_lo < -1),
             max_mass_outside = max(stats::pnorm((-1 - s$delta) / s$pred_sd) +
                                    stats::pnorm((s$delta - 1) / s$pred_sd)),
             mean_z2 = mean(s$z^2), preq_inside = p$inside, preq_scored = p$scored,
             no_se = sum(x$role == roles[["noscore"]]), held_out = sum(x$same_source %in% TRUE),
             before_founding = sum(x$role == roles[["before"]]))
}))
per_relation <- per_relation[match(names(panels), per_relation$relation), ]
stopifnot(identical(per_relation$preq_scored, per_relation$scored))

# Prequential misses: tau is 0 when no relation yet has two estimates from earlier years.
preq_s <- fit_preq$rows[is_scored(fit_preq$rows) & fit_preq$rows$relation %in% names(panels), ]
preq_miss <- preq_s[!preq_s$covered_95, ]
preq_tau0 <- sum(preq_miss$tau == 0)
preq_none <- sum(grepl("^none", preq_miss$tau_source))
stopifnot(nrow(preq_miss) == sum(per_relation$scored) - sum(per_relation$preq_inside), preq_none <= preq_tau0)

# ---------------------------------------------------------------- tau checks (qtp_check)
# DerSimonian-Laird tau outside its Q-profile CI, REML for comparison, and the
# row that moves tau most when left out (tau_influential_row).
tt <- ck$tau[match(names(panels), ck$tau$relation), ]
stopifnot(identical(tt$relation, names(panels)), max(abs(tt$tau_DL - per_relation$tau)) < 1e-12)
# The panels whose DL tau lies outside its Q-profile CI are named in the caption.
dl_outside <- tt$relation[tt$dl_outside_ci %in% TRUE]
stopifnot(length(dl_outside) >= 1L)
# Coverage too wide (commitment): the panels so flagged are named in the caption,
# in panel order, as examples of coverage well above 95% (here, more than 97.5%
# inside). On the sheet of 2027-01-01 they are the two right-hand panels.
cv <- ck$coverage
wide <- intersect(names(panels), cv$group[cv$forecaster == "commitment" & cv$verdict %in% "too wide"])
stopifnot(length(wide) >= 1L,
          all(with(per_relation[match(wide, per_relation$relation), ], inside / scored > .975)))
# Interval widths, coverage and r = 1 crossings under another tau per relation.
rescore_with <- function(tau_new) {
  do.call(rbind, lapply(seq_along(panels), function(i) {
    s <- scored[scored$relation == names(panels)[i], ]
    sd_new <- sqrt(s$se^2 + s$delta_se^2 + 2 * tau_new[i]^2)
    inside <- abs(s$estimate - s$delta) <= q * sd_new
    data.frame(relation = names(panels)[i], tau = tau_new[i], half_width = stats::median(q * sd_new),
               inside = sum(inside), scored = nrow(s), cross_1 = sum(s$delta + q * sd_new > 1),
               topa_inside = if (any(s$source_id == "TopaMoriano2010"))
                 inside[s$source_id == "TopaMoriano2010"] else NA)
  }))
}
reml <- rescore_with(tt$tau_REML)
# TopaMoriano2010 (r = -0.24 in PBC_to_Int; SE from a CI printed to two
# decimals) is the most influential row in the two panels the caption
# discusses, and qtp_check() flags its PBC_to_Int row as sign-suspect.
stopifnot(all(tt$loo_row[tt$relation %in% c("Att_to_Int", "PBC_to_Int")] == "TopaMoriano2010 2010"))
# Each relation rescored with its own leave-one-out tau (the row in loo_row left out).
loo <- rescore_with(tt$loo_min)
q_share <- stats::setNames(tt$q_share, tt$relation)
sg <- ck$sign
stopifnot(any(sg$source_id == "TopaMoriano2010" & sg$relation == "PBC_to_Int" & sg$sign_suspect),
          !any(sg$relation %in% names(panels) & sg$sign_suspect %in% TRUE &
                 !sg$source_id %in% "TopaMoriano2010"),
          q_share[["PBC_to_Int"]] > .5, q_share[["Att_to_Int"]] > .5,
          !any(loo$topa_inside[loo$relation %in% c("Att_to_Int", "PBC_to_Int")]))

# ---------------------------------------------------------------- annotated rows
# The row that sets most of tau in two panels.
topa_att <- d[d$source_id == "TopaMoriano2010" & d$relation == "Att_to_Int", ]
topa_pbc <- d[d$source_id == "TopaMoriano2010" & d$relation == "PBC_to_Int", ]
stopifnot(nrow(topa_att) == 1L, nrow(topa_pbc) == 1L, topa_pbc$estimate < 0,
          topa_att$role == roles[["outside"]], topa_pbc$role == roles[["inside"]],
          # "both with very small SEs": among the five smallest SEs of their panel
          rank(d$se[d$relation == "Att_to_Int"])[d$source_id[d$relation == "Att_to_Int"] == "TopaMoriano2010"] <= 5,
          rank(d$se[d$relation == "PBC_to_Int"])[d$source_id[d$relation == "PBC_to_Int"] == "TopaMoriano2010"] <= 5,
          # the caption says qtp_check() flags scale_bounds
          any(ck$flags$check == "scale_bounds" & ck$flags$severity != "ok"))

x_lim <- c(1984, 2027)
y_lim <- c(-1.1, 1.62)
# Note placement: the notes sit under their points, below the pale bars (the
# perceived-control one left-aligned at the point, in lines short enough to
# end before 2027 at 7 in wide).
notes <- data.frame(
  panel = factor(panels[c("Att_to_Int", "PBC_to_Int")], levels = panels),
  x = c(topa_att$x, topa_pbc$x - .3),
  y = c(topa_att$estimate - .2, topa_pbc$estimate - .13),
  hjust = c(.5, 0), vjust = c(1, 1),
  label = c(sprintf("%s:\nmost of this panel's\nheterogeneity (Q)", topa_att$source),
            sprintf("%s:\nsign flagged; most of this\npanel's heterogeneity (Q)", topa_pbc$source)))
leaders <- data.frame(
  panel = factor(panels[c("Att_to_Int", "PBC_to_Int")], levels = panels),
  x    = c(topa_att$x, topa_pbc$x),
  xend = c(topa_att$x, topa_pbc$x),
  y    = c(topa_att$estimate - .05, topa_pbc$estimate - .04),
  yend = c(topa_att$estimate - .18, topa_pbc$estimate - .115))

# ---------------------------------------------------------------- layout
band_years <- 2
text_size <- 2.9
note_size <- 2.7
per_relation$band_lo <- per_relation$founding_year - band_years
per_relation$top_label <- sprintf("establishment: %s\n\u03b4 = %.2f (fixed)",
                                  per_relation$founding_source, per_relation$delta)
per_relation$bottom_label <- sprintf("evaluation: PI \u00b1%.2f | %d of %d scored inside\n(%d sources; 95%% expected)",
                                     per_relation$half_width, per_relation$inside, per_relation$scored,
                                     per_relation$sources)

# Keys for the lines and the band, drawn by one hidden layer. The linetype
# values are codes that pick the glyph in draw_key_design().
line_keys <- c(delta = "\u03b4, the founding value (fixed)",
               pi    = "95% predictive interval (PI) around \u03b4",
               ci    = "95% CI of each estimate",
               bound = "r = 1 bound",
               band  = "Before \u03b4 was set; founder at its edge")
key_codes <- stats::setNames(c("11", "12", "13", "14", "15"), line_keys)
pal <- c(ink = "#191919", teal = "#246777", rust = "#913E24", pale = "#cfe0e4", band = "#ebebeb",
         grey = "#8c8c8c", noscore = "#666666", text = "#444444")
draw_key_design <- function(data, params, size) {
  pt <- ggplot2::.pt
  switch(as.character(data$linetype),
    "11" = grid::segmentsGrob(.05, .5, .95, .5, gp = grid::gpar(col = pal[["ink"]], lwd = .5 * pt)),
    "12" = grid::segmentsGrob(.5, .02, .5, .98, gp = grid::gpar(col = pal[["pale"]], lwd = 1.5 * pt, lineend = "butt")),
    "13" = grid::grobTree(
      grid::segmentsGrob(.5, .12, .5, .88, gp = grid::gpar(col = pal[["teal"]], lwd = .35 * pt)),
      grid::pointsGrob(.5, .5, pch = 16, size = grid::unit(1.2, "mm"), gp = grid::gpar(col = pal[["teal"]]))),
    "14" = grid::segmentsGrob(.05, .5, .95, .5, gp = grid::gpar(col = pal[["grey"]], lwd = .4 * pt, lty = "22")),
    "15" = grid::rectGrob(gp = grid::gpar(fill = pal[["band"]], col = NA)),
    grid::nullGrob())
}
key_data <- data.frame(key = factor(line_keys, levels = line_keys), x = 1900, y = 0)

colours <- stats::setNames(c(pal[["teal"]], pal[["rust"]], pal[["noscore"]], pal[["ink"]], "#9c9c9c", "#9c9c9c"), roles)
shapes <- stats::setNames(c(16, 17, 1, 18, 15, 0), roles)
sizes <- stats::setNames(c(1.5, 1.9, 1.6, 3.4, 1.7, 1.8), roles)
point_guide <- guide_legend(ncol = 3, byrow = TRUE, order = 2)

# ---------------------------------------------------------------- caption
pct <- function(a, b) sprintf("%.1f%%", 100 * a / b)
# Non-breaking spaces (\u00a0) keep counts and code together when the caption wraps.
of <- function(a, b) paste0(a, "\u00a0of\u00a0", b)
in_order <- function(v) if (length(v) < 2L) paste(v) else
  paste0(paste(v[-length(v)], collapse = ", "), " and ", v[length(v)])
short_name <- c(Att_to_Int = "attitude", SN_to_Int = "subjective-norm", Int_to_Beh = "intention\u2013behavior",
                PBC_to_Int = "perceived-control")
dl_where <- if (length(dl_outside) == length(panels)) "in all four relations" else
  sprintf("in the %s panel%s", in_order(short_name[dl_outside]), if (length(dl_outside) == 1L) "" else "s")
wide_where <- if (length(wide) == length(panels)) "all four panels" else
  sprintf("the %s panel%s", in_order(short_name[wide]), if (length(wide) == 1L) "" else "s")
converted <- d$original_metric %in% c("g", "d")
stopifnot(sum(converted) == 8L, all(tapply(converted, d$relation, sum) == 2L),
          all(d$original_metric[converted] == "g"),
          # "none of them a founding value"
          !any(converted & d$role == roles[["founding"]]),
          # "the conversion of their SEs has been checked"
          all(d$se_checked[converted] %in% c(TRUE, "TRUE")))
number_words <- c("One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine")
count_word <- function(n) if (n == 0L) "None" else if (n <= length(number_words)) number_words[n] else as.character(n)
ix <- function(rel) match(rel, names(panels))
caption_paragraphs <- c(
  paste0("Exploratory. \u03c4 (the SD of true correlations across estimates) is estimated from all estimates in each ",
         "relation, including those scored, so coverage is in-sample and optimistic. Coverage well above 95%, as in ",
         wide_where, " (flagged by qtp_check() as too wide), means the intervals are too wide, not that ",
         "\u03b4 forecasts well."),
  paste(
    sprintf(paste0("\u03c4 is the DerSimonian-Laird estimate, which qtp_check() flags as outside its Q-profile 95%% CI ",
                   "%s; REML gives %s in panel order (DL: %s), and with it %s (%s) would be inside ",
                   "and %d interval%s would pass r\u00a0=\u00a01."),
            dl_where, in_order(sprintf("%.3f", tt$tau_REML)), paste(sprintf("%.3f", tt$tau_DL), collapse = ", "),
            of(sum(reml$inside), sum(reml$scored)), pct(sum(reml$inside), sum(reml$scored)),
            sum(reml$cross_1), if (sum(reml$cross_1) == 1L) "" else "s"),
    sprintf(paste0("Two estimates from %s, both with very small SEs, dominate the heterogeneity (Cochran's Q). Their ",
                   "r\u00a0=\u00a0%.2f, which qtp_check() flags as sign-suspect, supplies %.0f%% of the perceived-control Q; ",
                   "their r\u00a0=\u00a0%.2f supplies %.0f%% of the attitude Q. Without the first, perceived-control \u03c4 is ",
                   "%.3f instead of %.3f (median half-width %.2f; %s inside, the row itself a miss). Without the second, ",
                   "attitude \u03c4 is %.3f instead of %.3f (%s inside)."),
            topa_pbc$source, topa_pbc$estimate, 100 * q_share[["PBC_to_Int"]],
            topa_att$estimate, 100 * q_share[["Att_to_Int"]],
            loo$tau[ix("PBC_to_Int")], tt$tau_DL[ix("PBC_to_Int")], loo$half_width[ix("PBC_to_Int")],
            of(loo$inside[ix("PBC_to_Int")], loo$scored[ix("PBC_to_Int")]),
            loo$tau[ix("Att_to_Int")], tt$tau_DL[ix("Att_to_Int")],
            of(loo$inside[ix("Att_to_Int")], loo$scored[ix("Att_to_Int")]))),
  sprintf(paste0("With \u03c4 from earlier years only (tau\u00a0=\u00a0\"prequential\"), coverage is %s in panel order: ",
                 "%s pooled (%s), against %s (%s) as plotted. %s of the %d misses have \u03c4\u00a0=\u00a00, %s ",
                 "because no relation yet had two estimates from earlier years, so \u03c4 could not be estimated."),
          in_order(of(per_relation$preq_inside, per_relation$scored)),
          of(sum(per_relation$preq_inside), sum(per_relation$scored)),
          pct(sum(per_relation$preq_inside), sum(per_relation$scored)),
          of(sum(per_relation$inside), sum(per_relation$scored)),
          pct(sum(per_relation$inside), sum(per_relation$scored)),
          count_word(preq_tau0), nrow(preq_miss),
          if (preq_none == preq_tau0) "all" else tolower(count_word(preq_none))),
  paste(
    paste0("Predictive SD = \u221a(SE\u00b2 + SE(\u03b4)\u00b2 + 2\u03c4\u00b2); \u03c4 enters twice because \u03b4 is ",
           "itself one estimate from a heterogeneous literature. Each panel's PI \u00b1 value is the median half-width."),
    sprintf(paste0("Intervals past r\u00a0=\u00a01, in panel order: %s; the normal model on the r scale puts mass outside ",
                   "[-1,\u00a01] (up to %.0f%% for a row), which qtp_check() flags as scale_bounds (R/check.R)."),
            in_order(of(per_relation$cross_1, per_relation$scored)), 100 * max(per_relation$max_mass_outside)),
    sprintf(paste0("Shown: the four relations with the most scored estimates (%d to %d, from %d to %d sources). ",
                   "Across all %d scored relation labels (some are variants of one relation), %s (%s) are ",
                   "inside, or %s (%s) with prequential \u03c4; the lowest among relations with ten or more is %s, %s."),
            min(per_relation$scored), max(per_relation$scored), min(per_relation$sources), max(per_relation$sources),
            nrow(ranking), of(sum(ranking$inside), sum(ranking$scored)), pct(sum(ranking$inside), sum(ranking$scored)),
            of(sum(ranking_preq$inside), sum(ranking_preq$scored)),
            pct(sum(ranking_preq$inside), sum(ranking_preq$scored)),
            plain_relation(lowest$relation), of(lowest$inside, lowest$scored)),
    paste0(number_words[sum(converted)], " plotted estimates (two per panel, none of them a founding value) were ",
           "converted from Hedges' g; the conversion of their SEs has been checked. ",
           "Rows sharing a year are spread rightward by up to 0.8 years. ",
           "Data: inst/extdata/tpb.csv as revised on 2027-01-01; qtp(tpb,\u00a0commitment\u00a0=\u00a0\"provided\")."))
)
caption_width <- 123
caption_lines <- unlist(lapply(caption_paragraphs, strwrap, width = caption_width))
caption <- paste(caption_lines, collapse = "\n")

# ---------------------------------------------------------------- plot
p <- ggplot(d) +
  geom_rect(data = per_relation, aes(xmin = band_lo, xmax = founding_year, ymin = -Inf, ymax = Inf),
            fill = pal[["band"]]) +
  geom_hline(yintercept = 0, colour = "#d6d6d6", linewidth = .3) +
  geom_hline(yintercept = 1, colour = pal[["grey"]], linewidth = .4, linetype = "22") +
  geom_linerange(data = scored, aes(x = x, ymin = pi_lo, ymax = pi_hi),
                 colour = pal[["pale"]], linewidth = 1.5) +
  geom_segment(data = per_relation, aes(x = founding_year, xend = x_lim[2], y = delta, yend = delta),
               colour = pal[["ink"]], linewidth = .5) +
  geom_linerange(data = d[!is.na(d$se), ], aes(x = x, ymin = lo, ymax = hi, colour = role),
                 linewidth = .35, show.legend = FALSE) +
  geom_point(aes(x = x, y = estimate, colour = role, shape = role, size = role), stroke = .6) +
  geom_segment(data = key_data, aes(x = x, xend = x, y = y, yend = y, linetype = key),
               key_glyph = draw_key_design) +
  geom_segment(data = leaders, aes(x = x, xend = xend, y = y, yend = yend),
               colour = pal[["text"]], linewidth = .25) +
  geom_text(data = transform(per_relation, label = "r = 1 bound"), aes(x = x_lim[1] + .4, y = 1, label = label),
            hjust = 0, vjust = -.45, size = note_size, colour = pal[["text"]]) +
  geom_text(data = per_relation, aes(x = band_lo, y = y_lim[2] - .03, label = top_label),
            hjust = 0, vjust = 1, size = text_size, lineheight = .95, colour = pal[["ink"]]) +
  geom_text(data = per_relation, aes(x = x_lim[2] - .3, y = y_lim[1] + .03, label = bottom_label),
            hjust = 1, vjust = 0, size = text_size, lineheight = .95, colour = pal[["text"]]) +
  geom_text(data = notes, aes(x = x, y = y, label = label, hjust = hjust, vjust = vjust),
            size = note_size, lineheight = .95, colour = pal[["text"]]) +
  facet_wrap(~panel, ncol = 2) +
  scale_colour_manual(values = colours, limits = levels(d$role), name = NULL) +
  scale_shape_manual(values = shapes, limits = levels(d$role), name = NULL) +
  scale_size_manual(values = sizes, limits = levels(d$role), name = NULL) +
  scale_linetype_manual(values = key_codes, name = NULL) +
  scale_x_continuous(breaks = seq(1990, 2020, 10)) +
  scale_y_continuous(breaks = seq(-1, 1.5, .5)) +
  coord_cartesian(xlim = x_lim, ylim = y_lim, expand = FALSE) +
  guides(colour = point_guide, shape = point_guide, size = point_guide,
         linetype = guide_legend(ncol = 3, byrow = TRUE, order = 1,
                                 override.aes = list(linewidth = 1))) +
  labs(x = "Publication year", y = "Correlation (r; some converted from Hedges' g)",
       title = "Benchmark establishment and evaluation in the theory of planned behavior",
       subtitle = paste0("A founding meta-analysis sets \u03b4, which then stays fixed. Estimates from other sources ",
                         "published in or after\nthe founding year (they may share primary studies) are scored against ",
                         "\u03b4's 95% predictive interval."),
       caption = caption) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
        panel.grid.major.y = element_line(colour = "#efefef", linewidth = .3),
        strip.text = element_text(face = "bold", hjust = 0, size = 9.5),
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "#333333", lineheight = 1.05),
        plot.caption = element_text(size = 8.5, colour = pal[["text"]], hjust = 0, lineheight = 1.1),
        plot.title.position = "plot", plot.caption.position = "plot",
        axis.title = element_text(size = 9.5), axis.text = element_text(size = 8.5),
        legend.position = "bottom", legend.box = "vertical", legend.box.just = "left",
        legend.justification = "left", legend.text = element_text(size = 8.5),
        legend.key.height = unit(12, "pt"), legend.key.width = unit(16, "pt"),
        legend.spacing.y = unit(2, "pt"), legend.margin = margin(0, 0, 0, 0),
        panel.spacing.x = unit(12, "pt"), panel.spacing.y = unit(10, "pt"),
        plot.margin = margin(8, 10, 6, 8))

fig_width <- 7
fig_height <- 7.85 + length(caption_lines) * 8.5 * 1.1 * 1.2 / 72
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
ggsave(file.path(out_dir, "tpb-benchmark.png"), p, width = fig_width, height = fig_height, dpi = 120, bg = "white")

keep <- c("relation", "founding_source", "founding_year", "delta", "delta_se", "tau", "evaluated", "no_se",
          "scored", "inside", "sources", "half_width", "cross_1", "cross_minus_1", "max_mass_outside",
          "mean_z2", "preq_inside", "held_out", "before_founding")
print(per_relation[keep], row.names = FALSE, digits = 4)
cat("\nqtp_check tau (DL, Q-profile CI, REML, leave-one-out):\n")
print(tt[c("relation", "tau_DL", "tau_lo", "tau_hi", "tau_REML", "loo_row", "loo_min", "q_share")],
      row.names = FALSE, digits = 4)
cat("\nRescored with REML tau:\n"); print(reml, row.names = FALSE, digits = 4)
cat("\nRescored with each relation's leave-one-out tau (loo_row left out):\n"); print(loo, row.names = FALSE, digits = 4)
cat("\nPrequential misses in the four panels:\n")
print(preq_miss[c("relation", "source_id", "year", "estimate", "tau", "tau_source")], row.names = FALSE, digits = 4)
cat(sprintf("\nAll relations: %d labels, %d of %d inside; prequential %d of %d.\n", nrow(ranking),
            sum(ranking$inside), sum(ranking$scored), sum(ranking_preq$inside), sum(ranking_preq$scored)))
cat(sprintf("Figure: %.2f x %.2f in (%d x %d px); caption lines: %d\n", fig_width, fig_height,
            floor(fig_width * 120), floor(fig_height * 120), length(caption_lines)))
cat("\n", caption, "\n", sep = "")
