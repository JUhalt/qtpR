# Two theories that state a number, against the studies that came later.
# The rules are in protocol.md, which was fixed before any estimate was read.
#
#   Rscript studies/theory-numbers/run.R <folder with the three files> [random]
#
# The folder must hold "raw_dataset.csv", "dataset.xlsx" and "Data loss
# aversion.csv" (protocol.md says where they come from). With `random`, every estimate and SE is replaced
# by a random number as soon as it is read: this tests the script without
# showing a result.

args <- commandArgs(trailingOnly = TRUE)
random <- "random" %in% args
if (requireNamespace("pkgload", quietly = TRUE)) pkgload::load_all(".", quiet = TRUE) else library(qtpR)
out_dir <- if (random) tempdir() else "studies/theory-numbers/report"
dir.create(out_dir, showWarnings = FALSE)

# The sheets ------------------------------------------------------------------

loss <- read.csv(file.path(args[1], "Data loss aversion.csv"), fileEncoding = "UTF-8-BOM", check.names = FALSE,
                 na.strings = "")          # "NA" is a word here: no definition given
beta <- read.csv2(file.path(args[1], "raw_dataset.csv"), fileEncoding = "UTF-8-BOM", check.names = FALSE,
                  colClasses = "character")
beta <- beta[nzchar(trimws(beta$paper_id)), ]
number <- function(x) as.numeric(sub(",", ".", x, fixed = TRUE))
beta$beta <- number(beta$beta)
beta$beta_se <- number(beta$beta_se)
# Amendment 2: the SEs that the source imputed are in its second file
full <- suppressMessages(as.data.frame(readxl::read_excel(file.path(args[1], "dataset.xlsx"))))
full <- full[match(beta$index, full$index), ]
stopifnot(all.equal(as.numeric(full$beta), beta$beta))
imputed <- beta$SE_Type == "Imputed"
beta$beta_se[imputed] <- as.numeric(full$beta_se)[imputed]
# Amendment 1: 9999 means "not estimated"
beta <- beta[beta$beta != 9999, ]
if (random) {
  set.seed(1)
  loss$la <- exp(rnorm(nrow(loss), .6, .4))
  loss$se <- loss$se_imp <- loss$la * runif(nrow(loss), .05, .3)
  beta$beta <- rnorm(nrow(beta), .3, .2)
  beta$beta_se <- runif(nrow(beta), .02, .1)
}

# One title, one article: three subject pools of one article have IDs of their own
title <- gsub("[^a-z0-9]", "", tolower(beta$paper_title))
loss$se_imp <- as.numeric(loss$se_imp)
loss_all <- data.frame(
  relation = "loss aversion", article = as.character(loss$paper_id), year = loss$main_yearpub,
  kind = c("Ind. median" = "median", "Ind. mean" = "mean", "Aggregate" = "aggregate")[loss$la_type],
  has_se = loss$se_type == "SE reported", iqr = loss$se_calc_method %in% "IQR",
  definition = loss$la_def, keep = loss$subject_monkey == 0 & loss$main_yearpub > 1992,
  estimate = loss$la, se = loss$se_imp)
beta_all <- data.frame(
  relation = ifelse(beta$strategic_beta == "1", "inequality, games", "inequality, individual decisions"),
  article = title, year = ave(as.integer(beta$year_published), title, FUN = min),
  kind = ifelse(beta$is_aggregate == "1", "aggregate", ifelse(beta$is_mean == "1", "mean",
         ifelse(beta$is_median == "1", "median", "mixture"))),
  has_se = beta$SE_Type == "Reported", iqr = FALSE, definition = "", keep = TRUE,
  estimate = beta$beta, se = beta$beta_se)
beta_all$keep <- beta_all$year > 1999
# Loss aversion is a ratio: logs, with the SE of a log
bad <- !(loss_all$estimate > 0) | is.na(loss_all$estimate)
cat("loss aversion: rows without a positive estimate, left out:", sum(bad & loss_all$keep), "\n")
loss_all <- loss_all[!bad, ]
loss_all$se <- loss_all$se / loss_all$estimate
loss_all$estimate <- log(loss_all$estimate)
all_rows <- rbind(loss_all, beta_all)
all_rows <- all_rows[all_rows$keep, ]

# One row per article: the mean of its estimates, with the mean of their SEs
# (the largest SE that this mean can have)
by_article <- function(d) {
  use <- !is.na(d$estimate) & !is.na(d$se) & d$se > 0
  if (anyNA(use) || any(!use)) stop("rows without an estimate or an SE")
  aggregate(cbind(estimate, se) ~ relation + article + year, d[use, ], mean)
}

# The stated numbers ------------------------------------------------------------

numbers <- data.frame(
  label = c("loss aversion, 2.25 (1992)", "inequality .315 (1999), games", "inequality .315 (1999), individual decisions",
            "inequality .24 (2004), games", "inequality .24 (2004), individual decisions"),
  relation = c("loss aversion", "inequality, games", "inequality, individual decisions", "inequality, games",
               "inequality, individual decisions"),
  delta = c(log(2.25), .315, .315, .24, .24), anchor_year = c(1992, 1999, 1999, 2004, 2004))

# Every number with the articles that came after it
stack <- function(d) do.call(rbind, lapply(seq_len(nrow(numbers)), function(i) {
  e <- d[d$relation == numbers$relation[i] & d$year > numbers$anchor_year[i], ]
  if (!nrow(e)) return(NULL)
  data.frame(source_id = substr(e$article, 1, 60), relation = numbers$label[i], year = e$year, estimate = e$estimate,
             se = e$se, delta = numbers$delta[i], delta_se = 0, anchor_type = "theory_derived",
             anchor_year = numbers$anchor_year[i])
}))

back <- function(label, x) ifelse(grepl("^loss", label), exp(x), x)
analyse <- function(rows, name) {
  cat("\n==", name, "==\n")
  sheet <- stack(by_article(rows))
  fit <- suppressWarnings(qtp(sheet, commitment = "provided"))
  test <- qtp_test(fit)
  r <- fit$rows[fit$rows$included & !is.na(fit$rows$skill_crps), ]
  skill <- do.call(rbind, lapply(split(r, factor(r$relation, unique(sheet$relation))), function(x) data.frame(
    relation = x$relation[1], scored = nrow(x), crps_skill = mean(x$skill_crps), crps_skill_se = sd(x$skill_crps) / sqrt(nrow(x)),
    log_skill = mean(x$skill_log), log_skill_se = sd(x$skill_log) / sqrt(nrow(x)), tau = x$tau[1],
    hq_positive = mean(x$hq_signed > 0), tq = sum(x$hq_signed), tq_scaled = sum(x$signed_scaled))))
  a <- merge(as.data.frame(test), skill, by = "relation", all.x = TRUE, sort = FALSE)
  a$set <- name
  list(table = a, fit = fit, test = test, sheet = sheet)
}

main_loss <- with(all_rows, relation == "loss aversion" & has_se & kind == "median" & definition == "Tversky-Kahneman")
main_beta <- with(all_rows, relation != "loss aversion" & has_se & kind != "median")
is_loss <- all_rows$relation == "loss aversion"
main <- analyse(all_rows[main_loss | main_beta, ], "main")
print(main$test)

# A cross-check of the t tests without the package
for (i in seq_len(nrow(numbers))) {
  e <- main$sheet[main$sheet$relation == numbers$label[i], ]
  t <- t.test(e$estimate, mu = numbers$delta[i])
  stopifnot(all.equal(t$p.value, main$test$p[main$test$relation == numbers$label[i]]))
}

# Checks (protocol, section 5) ----------------------------------------------------

closer <- all_rows
closer$se[closer$iqr] <- closer$se[closer$iqr] / 1.35^2
checks <- list(
  analyse(all_rows[(is_loss & all_rows$has_se & all_rows$kind == "median") |
                   (!is_loss & all_rows$has_se & all_rows$kind %in% c("mean", "mixture")), ], "A: definition, kind"),
  analyse(all_rows[all_rows$has_se & (!is_loss | all_rows$definition == "Tversky-Kahneman"), ], "B: every kind of estimate"),
  analyse(all_rows[(is_loss & all_rows$kind == "median" & all_rows$definition == "Tversky-Kahneman") |
                   (!is_loss & all_rows$kind != "median"), ], "C: with imputed SEs"),
  analyse(closer[main_loss | main_beta, ], "D: smaller SEs from interquartile ranges"))

# E: leave out one article at a time
one_out <- do.call(rbind, lapply(numbers$label, function(l) {
  e <- main$sheet[main$sheet$relation == l, ]
  full <- main$test[main$test$relation == l, ]
  bf <- p <- rep(NA_real_, nrow(e))
  for (i in seq_len(nrow(e))) {
    y <- e$estimate[-i]
    p[i] <- t.test(y, mu = e$delta[1])$p.value
    bf[i] <- exp(commitment_bf(mean(y), sd(y), length(y), e$delta[1])$other)
  }
  reading <- ifelse(p < .05 & bf <= 1 / 3, "off", ifelse(bf >= 3 & p >= .05, "holds", ifelse(p < .05 | bf <= 1 / 3 | bf >= 3, "mixed", "not decided")))
  alone <- if (full$p < .05 && full$bf <= 1 / 3) "off" else if (full$bf >= 3 && full$p >= .05) "holds" else if (full$p < .05 || full$bf <= 1 / 3 || full$bf >= 3) "mixed" else "not decided"
  data.frame(relation = l, articles = nrow(e), reading_without_holm = alone, changed = sum(reading != alone),
             to = paste(unique(reading[reading != alone]), collapse = "/"), p_low = min(p), p_high = max(p), bf_low = min(bf), bf_high = max(bf))
}))

# Two numbers against each other, on the articles after the later one ----------------

pair <- function(label, old, new, name) {
  r <- main$fit$rows
  r <- r[r$relation == label & r$included, ]
  s <- summary(qtp_compare(r$estimate, r$se, predecessor = old, revised = new, tau = r$tau, cluster = r$source_id))
  s <- s[s$measure %in% c("crps_gain", "log_score_gain"), ]
  s$p <- 2 * pt(-abs(s$mean / s$se), s$clusters - 1)
  cbind(comparison = name, s)
}
pairs <- rbind(
  pair(numbers$label[4], .315, .24, "games: .24 over .315"),
  pair(numbers$label[5], .315, .24, "individual decisions: .24 over .315"),
  pair(numbers$label[1], 0, log(2.25), "loss aversion: 2.25 over 1"),
  pair(numbers$label[2], 0, .315, "games: .315 over 0"),
  pair(numbers$label[3], 0, .315, "individual decisions: .315 over 0"))
revision <- pairs[pairs$measure == "crps_gain" & grepl("over .315", pairs$comparison, fixed = TRUE), ]
revision$p_holm <- p.adjust(revision$p, "holm")

# Output --------------------------------------------------------------------------

result <- do.call(rbind, lapply(c(list(main), checks), `[[`, "table"))
shown <- result
for (v in c("commitment", "mean", "lo", "hi", "next_lo", "next_hi")) shown[[v]] <- back(shown$relation, shown[[v]])
cols <- c("set", "relation", "sources", "mean", "lo", "hi", "p", "p_holm", "bf", "bf_low", "bf_high", "bf_max", "bf_zero", "reading",
          "scored", "crps_skill", "crps_skill_se", "log_skill", "log_skill_se", "tau", "hq_positive", "tq", "tq_scaled")
old <- options(width = 260, digits = 3)
sink_to <- file.path(out_dir, "result.txt")
sink(sink_to, split = TRUE)
cat(if (random) "RANDOM NUMBERS, NO RESULT\n" else "", "Values of loss aversion are on the scale of the ratio; its tau is on the log scale.\n\n", sep = "")
print(shown[cols], row.names = FALSE)
cat("\nOne article left out at a time (readings without Holm's correction)\n"); print(one_out, row.names = FALSE)
cat("\nTwo numbers against each other (positive: the number named first forecasts better)\n"); print(pairs, row.names = FALSE)
cat("\nDid the revision forecast better? (CRPS, Holm over the two groups)\n"); print(revision[c("comparison", "mean", "se", "p", "p_holm")], row.names = FALSE)
sink()
options(old)
write.csv(shown[cols], file.path(out_dir, "result.csv"), row.names = FALSE)
write.csv(one_out, file.path(out_dir, "one-out.csv"), row.names = FALSE)
write.csv(pairs, file.path(out_dir, "pairs.csv"), row.names = FALSE)
grDevices::png(file.path(out_dir, "numbers.png"), width = 2200, height = 1500, res = 200)
plot(main$fit, type = "benchmark")
invisible(grDevices::dev.off())
cat("written to", out_dir, "\n")
