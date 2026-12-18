# Exploratory figures of the simulated programs with known true types in the validation
# simulation, one line per scenario, drawn from the CSV written by trajectory-by-class.R
# (scenario-level rows only; the class-level rows are not drawn).
# EXPLORATORY, POST HOC, DESCRIPTIVE: not part of the preregistered analysis.
#
#   Rscript trajectory-figures.R [--csv trajectory-by-class.csv] [--out man/figures]
# Writes sim-trajectory-types.png (main scenarios, Study 2b) and
# sim-trajectory-types-heldout.png (held-out scenarios, 2bh). Needs ggplot2 only.

args <- commandArgs(TRUE)
opt <- function(name, default) { i <- match(paste0("--", name), args); if (is.na(i)) default else args[i + 1L] }
csv <- opt("csv", file.path("studies", "sim2-validation", "exploratory", "trajectory-by-class.csv"))
out <- opt("out", file.path("man", "figures"))
dir.create(out, showWarnings = FALSE, recursive = TRUE)
d <- utils::read.csv(csv, comment.char = "#", stringsAsFactors = FALSE)
d <- d[d$level == "scenario", ]

W <- 7; H <- 7.6; DPI <- 120           # as tools/readme-figures.R: 7 in wide, dpi 120, white
BASE <- 11; AXIS_PT <- 9; LAB_PT <- 8  # text sizes in points
CAP_PT <- 8.5                          # in-image note
PANELS <- c(
  cum_tq = "(a) Legacy score: cumulative signed TQ (all relations, meta level, no holdout)",
  study_crps = "(b) Accuracy: CRPS of core commitments, out of sample (effect-size units; lower = better)",
  study_skill = "(c) CRPS skill vs running meta-analysis, core commitments (higher = better; 0 = no better than the meta-analysis)",
  latent_bias = "(d) True RMS bias of core commitments (effect-size units)",
  latent_bias_novel = "(e) True RMS bias of novel relations (effect-size units; not scored in b-c)")
CLASS <- c("progressive", "maturing", "stagnant", "degenerative")
SCEN <- c("M", "M_scope", "P1", "P2", "P3", "S1", "S2", "D1", "D2", "D3", "P4", "M2", "S3", "D4")
TYPE <- tapply(d$class, d$scenario, function(v) v[1])  # true type of each scenario, from the CSV
# Four of the reference categorical hues (blue, aqua, yellow, red): the subset that clears the
# all-pairs CVD (>= 8) and normal-vision (>= 15) floors on white; aqua and yellow sit below 3:1
# contrast, so every type also has its own marker shape, labels are dark gray and the CSV is
# the table view.
COL <- c(progressive = "#257de0", maturing = "#00b894", stagnant = "#f2a600", degenerative = "#ec4647")
SHAPE <- c(progressive = 21, maturing = 22, stagnant = 24, degenerative = 23)
INK <- "#191919"; INK2 <- "#555555"; GRID <- "#e7e7e7"; AXIS <- "#c2c2c2"
MERGE <- .02  # sorted line ends less than 2% of the panel's data range apart are chained into one label

# Measurements in inches on a null device of the figure's size. Panels have "null" sizes,
# which convert to 0, so one panel's size is what the fixed rows and columns leave over.
measure_in <- function(f) { grDevices::pdf(NULL, width = W, height = H); on.exit(grDevices::dev.off()); f() }
panel_size <- function(p, nrow = 2, ncol = 3) measure_in(function() {
  g <- ggplot2::ggplotGrob(p)
  c(w = (W - sum(grid::convertWidth(g$widths, "in", TRUE))) / ncol,
    h = (H - sum(grid::convertHeight(g$heights, "in", TRUE))) / nrow)
})
text_in <- function(s, pt = LAB_PT, what = "width") measure_in(function() {
  vapply(s, function(x) { g <- grid::textGrob(x, gp = grid::gpar(fontsize = pt, lineheight = .95))
    if (what == "width") grid::convertWidth(grid::grobWidth(g), "in", TRUE)
    else grid::convertHeight(grid::grobHeight(g), "in", TRUE) }, 1, USE.NAMES = FALSE)
})
# Wrap a strip title to a width in inches (greedy, by measured word widths).
wrap_in <- function(s, width, pt = AXIS_PT) {
  w <- strsplit(s, " ")[[1]]; lines <- w[1]
  for (x in w[-1]) {
    cand <- paste(lines[length(lines)], x)
    if (text_in(cand, pt) <= width) lines[length(lines)] <- cand else lines <- c(lines, x)
  }
  paste(lines, collapse = "\n")
}
# Merged label text: scenario IDs in design order, two per line.
merge_text <- function(ids) {
  ids <- ids[order(match(ids, SCEN))]
  lines <- split(ids, ceiling(seq_along(ids) / 2))
  paste(vapply(seq_along(lines), function(i) paste0(paste(lines[[i]], collapse = ", "),
                                                    if (i < length(lines)) "," else ""), ""), collapse = "\n")
}
# Spread label centers (inches from the panel bottom, heights h) so that no two overlap.
repel <- function(y, h, top, pad = .03) {
  o <- order(y); p <- y[o]; hh <- h[o]; n <- length(p)
  for (it in 1:500) {
    moved <- FALSE
    if (n > 1) for (i in 2:n) {
      need <- (hh[i] + hh[i - 1]) / 2 + pad - (p[i] - p[i - 1])
      if (need > 1e-9) { p[i - 1] <- p[i - 1] - need / 2; p[i] <- p[i] + need / 2; moved <- TRUE }
    }
    p <- pmin(pmax(p, hh / 2), top - hh / 2)
    if (!moved) break
  }
  p[order(o)]
}

draw <- function(set, file, title, legend_labels, caption) {
  x <- d[d$set == set & d$measure %in% names(PANELS), ]
  full <- stats::ave(x$cells, x$scenario, x$measure, FUN = max)
  stopifnot(all(x$cells == full))  # every scenario-period point pools all of its design cells
  # Panel e: latent_Bnew is one value per program (periods pooled). It is drawn flat over
  # periods 3-6, in which the novel relations enter and are scored, with a marker at period 6.
  nv <- x[x$measure == "latent_bias_novel", ]
  if (nrow(nv)) x <- rbind(x[x$measure != "latent_bias_novel", ], transform(nv, period = 3L), transform(nv, period = 6L))
  x$marker <- !(x$measure == "latent_bias_novel" & x$period != 6L)
  panels <- names(PANELS)[names(PANELS) %in% unique(x$measure)]
  x$class <- factor(x$class, CLASS)
  # Drawing order (later = on top): stagnant, progressive, degenerative, maturing. So P1 is
  # drawn over S2 where the two coincide (periods 1-2 in b-d), and the maturing lines over P2
  # and D3 where these match M (b-d); the in-image note and the caption say so.
  x$scenario <- factor(x$scenario, SCEN[order(match(TYPE[SCEN], c("stagnant", "progressive", "degenerative", "maturing")))])
  x <- x[order(x$scenario, x$measure, x$period), ]
  labs_ <- unname(legend_labels[CLASS])
  # In-image note: one paragraph per element, each wrapped to the plot width (2% slack).
  caption <- paste(vapply(caption, wrap_in, "", width = .98 * (W - 18 / 72), pt = CAP_PT), collapse = "\n")

  base <- function(strip, right) {
    x$panel <- factor(strip[x$measure], strip[panels])
    zero <- data.frame(panel = factor(strip["study_skill"], strip[panels]), y = 0)
    ggplot2::ggplot(x, ggplot2::aes(period, mean, group = scenario, color = class)) +
      # zero line of the skill panel, stopped short of the direct labels
      ggplot2::geom_segment(data = zero, ggplot2::aes(x = .7, xend = 6.1, y = y, yend = y), color = AXIS,
                            linewidth = .4, linetype = "dashed", inherit.aes = FALSE) +
      ggplot2::geom_line(linewidth = .55) +
      ggplot2::geom_point(data = x[x$marker, ], ggplot2::aes(shape = class, fill = class), size = 1.7,
                          stroke = .45, color = "white") +
      ggplot2::facet_wrap(~panel, ncol = 3, scales = "free_y") +
      # x: fixed limits with room for the labels (no expansion); y: free, expanded by the scale
      ggplot2::coord_cartesian(xlim = c(.7, 6 + right), clip = "off") +
      ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(.1, .08))) +
      ggplot2::scale_x_continuous(breaks = 1:6, expand = c(0, 0)) +
      ggplot2::scale_color_manual(values = COL, labels = labs_, name = "True type: scenarios", drop = FALSE) +
      ggplot2::scale_fill_manual(values = COL, labels = labs_, name = "True type: scenarios", drop = FALSE) +
      ggplot2::scale_shape_manual(values = SHAPE, labels = labs_, name = "True type: scenarios", drop = FALSE) +
      ggplot2::labs(x = "Period (five years each)", y = NULL, title = title,
                    subtitle = "Exploratory and post hoc; means over design cells, one line per scenario",
                    caption = caption) +
      ggplot2::theme_minimal(base_size = BASE) +
      ggplot2::theme(plot.background = ggplot2::element_rect(fill = "white", color = NA),
                     panel.grid.minor = ggplot2::element_blank(), panel.grid.major.x = ggplot2::element_blank(),
                     panel.grid.major.y = ggplot2::element_line(color = GRID, linewidth = .3),
                     axis.line.x = ggplot2::element_line(color = AXIS, linewidth = .3),
                     axis.text = ggplot2::element_text(color = INK2, size = AXIS_PT),
                     axis.title = ggplot2::element_text(color = INK2, size = AXIS_PT + .5),
                     strip.text = ggplot2::element_text(color = INK, size = AXIS_PT, hjust = 0, lineheight = .95,
                                                        margin = ggplot2::margin(2, 0, 4, 0)),
                     plot.title = ggplot2::element_text(color = INK, size = 12, face = "bold", lineheight = 1.05),
                     plot.subtitle = ggplot2::element_text(color = INK2, size = 10, margin = ggplot2::margin(2, 0, 8, 0)),
                     plot.caption = ggplot2::element_text(color = INK2, size = CAP_PT, hjust = 0, lineheight = 1.05),
                     plot.title.position = "plot", plot.caption.position = "plot",
                     legend.position = "inside", legend.position.inside = c(1, 0),
                     legend.justification.inside = c(1, 0),
                     legend.title = ggplot2::element_text(color = INK, size = AXIS_PT + .5, face = "bold"),
                     legend.text = ggplot2::element_text(color = INK, size = AXIS_PT),
                     legend.key.width = ggplot2::unit(1.4, "lines"),
                     panel.spacing.x = ggplot2::unit(1.2, "lines"), panel.spacing.y = ggplot2::unit(1, "lines"),
                     plot.margin = ggplot2::margin(8, 10, 6, 8))
  }

  # Strip titles wrapped to the panel width (8% slack for font differences between devices).
  pw <- panel_size(base(PANELS, 1.5))[["w"]]
  strip <- vapply(PANELS, wrap_in, "", width = .92 * pw)
  x$panel <- factor(strip[x$measure], strip[panels])

  # Direct labels at each scenario's last period: line ends within MERGE of the panel's data
  # range share one label; the other labels are spread apart, with a short leader line.
  ends <- do.call(rbind, lapply(split(x, list(x$panel, x$scenario), drop = TRUE), function(g) g[which.max(g$period), ]))
  lab <- do.call(rbind, lapply(split(ends, ends$panel, drop = TRUE), function(e) {
    e <- e[order(e$mean), ]
    span <- diff(range(x$mean[x$panel == e$panel[1]]))
    cl <- cumsum(c(TRUE, diff(e$mean) > MERGE * span))
    do.call(rbind, lapply(split(e, cl), function(k) {
      # the notes say a merged label joins lines that end within MERGE of each other; a chain
      # wider than that would make the note wrong
      stopifnot(diff(range(k$mean)) <= MERGE * span)
      data.frame(panel = as.character(k$panel[1]), y0 = mean(k$mean), x0 = max(k$period),
                 label = merge_text(as.character(k$scenario)), stringsAsFactors = FALSE)
    }))
  }))
  # Room right of period 6 for the widest label; the room shrinks the unit width, so iterate.
  lw <- max(text_in(lab$label)) * 1.08; right <- 1.5
  for (i in 1:4) right <- .35 + lw * (5.3 + right) / pw + .05
  p0 <- base(strip, right)
  ps <- panel_size(p0)
  b <- ggplot2::ggplot_build(p0)
  yr <- lapply(b$layout$panel_params, function(pp) pp$y.range)
  names(yr) <- as.character(b$layout$layout$panel[match(seq_along(yr), b$layout$layout$PANEL)])
  lab$h <- text_in(lab$label, what = "height")
  lab <- do.call(rbind, lapply(split(lab, lab$panel), function(L) {
    r <- yr[[L$panel[1]]]
    L$y <- r[1] + repel((L$y0 - r[1]) / diff(r) * ps[["h"]], L$h, ps[["h"]]) / ps[["h"]] * diff(r)
    L$lead <- abs(L$y - L$y0) > .004 * diff(r)
    L
  }))
  lab$panel <- factor(lab$panel, levels(x$panel))
  p <- p0 +
    ggplot2::geom_segment(data = lab[lab$lead, ], ggplot2::aes(x = x0 + .12, xend = x0 + .3, y = y0, yend = y),
                          color = AXIS, linewidth = .3, inherit.aes = FALSE) +
    ggplot2::geom_text(data = lab, ggplot2::aes(x = x0 + .35, y = y, label = label), color = INK2,
                       size = LAB_PT / ggplot2::.pt, hjust = 0, vjust = .5, lineheight = .95, inherit.aes = FALSE)
  ggplot2::ggsave(file.path(out, file), p, width = W, height = H, dpi = DPI, bg = "white")
  cat("written:", file.path(out, file), "\n")
}

draw("main (2b)", "sim-trajectory-types.png",
     "Simulated programs with known true types (Study 2b): legacy TQ vs accuracy",
     c(progressive = "progressive: P1, P2, P3", maturing = "maturing: M, M_scope",
       stagnant = "stagnant: S1, S2", degenerative = "degenerative: D1, D2, D3"),
     c(paste("96 design cells x 400 evaluation programs per scenario. A merged label joins lines that end within 2%",
             "of the panel's data range."),
       paste("In (a), M_scope, P2 and D3 score 12 relations (6 core, 6 novel) and the others 6; b-d score the 6 core",
             "relations of every scenario. In (a), M_scope's line hides P2's, and M's line hides most of D1's."),
       paste("In b-d, only P1 and S2 have period 1. They coincide in periods 1-2 (both start with bias .15),",
             "and P1 is drawn on top. P2 and D3 match M in b-d, and the maturing lines are drawn on top of them."),
       paste("(e) One value per program, drawn over periods 3-6; novel relations enter in periods 3-5,",
             "with constant true bias.")))
draw("held-out (2bh)", "sim-trajectory-types-heldout.png",
     "Simulated programs with known true types (Study 2bh): legacy TQ vs accuracy\n(held-out scenarios P4, M2, S3, D4; one scenario per type)",
     c(progressive = "progressive: P4", maturing = "maturing: M2",
       stagnant = "stagnant: S3 (commits to about 0)", degenerative = "degenerative: D4"),
     c("96 design cells x 200 evaluation programs per scenario. In b-d, P4, S3 and D4 have period 1; M2 starts at period 2.",
       "In b-d, D4 and M2 nearly coincide at period 2 (M2 is drawn on top).",
       "No held-out scenario has novel relations, so there is no panel (e)."))
