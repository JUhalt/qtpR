# How often does the example of vignettes/lakatos.Rmd come out as shown there?
# Run from the root of the repository:  Rscript studies/lakatos-example/run.R [programs] [workers]
# Writes outcomes.csv beside this file. No rules were fixed beforehand.
arg <- commandArgs(TRUE)
programs <- if (length(arg) > 0) as.integer(arg[1]) else 500L
workers <- if (length(arg) > 1) as.integer(arg[2]) else 4L
here <- "studies/lakatos-example"

rho <- .50; criterion <- .80                          # true correlation, reliability of the outcome
observed <- function(reliability) rho * sqrt(reliability * criterion)
short <- observed(.50); long <- observed(.90)         # .316 and .424

versions <- data.frame(
  version = c("original", "lowered", "measurement", "withdrawn"),
  year = c(2000, 2012, 2012, 2012),
  short_scale = c(.50, .32, .32, .32), long_scale = c(.50, .32, .42, NA))

# One program: 10 studies with the short scale before 2012, later 12 with each scale
# (or `later` with the long scale), 300 people each, true effects with an SD of .05.
studies <- function(true_short, true_long, later = 12L, tau = .05, n = 300) {
  relation <- c(rep("short_scale", 22), rep("long_scale", later))
  year <- c(2001:2010, 2013:2024, 2012 + ceiling(seq_len(later) * 12 / later))
  true <- atanh(ifelse(relation == "short_scale", true_short, true_long))
  k <- length(year)
  data.frame(source_id = sprintf("study%03d", seq_len(k)), year, relation,
             estimate = rnorm(k, true, sqrt(tau^2 + 1 / (n - 3))), se = 1 / sqrt(n - 3))
}
stack <- function(d) do.call(rbind, lapply(seq_len(nrow(versions)), function(i) {
  v <- versions[i, ]
  x <- transform(d, theory_version = v$version, anchor_year = v$year, anchor_type = "theory_derived",
                 delta = atanh(ifelse(relation == "short_scale", v$short_scale, v$long_scale)), delta_se = 0)
  x[!is.na(x$delta), ]
}))
one <- function(seed, true_short, true_long, later) {
  set.seed(seed)
  fit <- suppressWarnings(qtp(stack(studies(true_short, true_long, later)), commitment = "provided"))
  p <- qtp_versions(fit, versions = versions$version)$pairs
  p[c("version_a", "version_b", "difference", "p_value")]
}

worlds <- rbind(
  data.frame(world = "better scales give larger effects", true_long = long, later = c(5L, 12L, 30L)),
  data.frame(world = "the scale does not matter", true_long = short, later = c(5L, 12L, 30L)))

library(parallel)
cl <- makeCluster(workers)
invisible(clusterEvalQ(cl, suppressMessages(pkgload::load_all(".", quiet = TRUE))))
clusterExport(cl, c("one", "stack", "studies", "versions", "short"))
out <- do.call(rbind, lapply(seq_len(nrow(worlds)), function(w) {
  W <- worlds[w, ]
  r <- parLapplyLB(cl, seq_len(programs), function(s, tl, k) one(s, short, tl, k), tl = W$true_long, k = W$later)
  r <- do.call(rbind, r)
  do.call(rbind, lapply(split(r, paste(r$version_a, r$version_b))[unique(paste(r$version_a, r$version_b))], function(x)
    data.frame(world = W$world, later_long_scale = W$later, version_a = x$version_a[1], version_b = x$version_b[1],
               programs = nrow(x), mean_difference = mean(x$difference),
               b_better = mean(x$p_value < .05 & x$difference > 0), a_better = mean(x$p_value < .05 & x$difference < 0))))
}))
stopCluster(cl)
out[c("mean_difference", "b_better", "a_better")] <- lapply(out[c("mean_difference", "b_better", "a_better")], round, 4)
write.csv(out, file.path(here, "outcomes.csv"), row.names = FALSE, eol = "\n")
print(out, row.names = FALSE)
