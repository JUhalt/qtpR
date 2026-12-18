# Regenerates every figure shown in README.md from the code printed there.
# Run from the repository root: Rscript tools/readme-figures.R
suppressMessages(devtools::load_all(".", quiet = TRUE))
tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
save <- function(plot, name, height = 4.6) {
  ggplot2::ggsave(file.path("man", "figures", name), plot, width = 7, height = height, dpi = 120, bg = "white")
}
save(plot(fit, type = "accuracy") + ggplot2::labs(title = "Commitments vs. a running meta-analysis"),
     "tpb-accuracy.png")
save(plot(fit, type = "evidence") + ggplot2::labs(title = "Evidence against zero (variance-scaled signed TQ)"),
     "tpb-evidence.png")
