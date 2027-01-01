# Which order within a year does the paired test of `trend` need? See README.md.
# From the top folder of the repository:
#   Rscript studies/trend-ties/run.R [level|power|orders] (default: all three)
part <- commandArgs(TRUE)
if (!length(part)) part <- c("level", "power", "orders")
OUT <- "studies/trend-ties"
save <- function(x, name) utils::write.csv(x, file.path(OUT, name), row.names = FALSE)

# p of the paired test for many programs: Y and S are programs x sources, x the
# years. `by`: sources of one year sorted by their SE, or by their name (here
# the number of the column, which has nothing to do with the estimate)
p_pairs <- function(Y, S, x, by) {
  n <- ncol(Y); h <- n %/% 2L; N <- nrow(Y)
  o <- if (by == "se") t(vapply(seq_len(N), function(i) order(x, S[i, ]), integer(n))) else
    matrix(order(x), N, n, byrow = TRUE)
  early <- o[, seq_len(h)]; late <- o[, n - h + seq_len(h)]; row <- c(row(early))
  D <- matrix(Y[cbind(row, c(late))] - Y[cbind(row, c(early))], N)
  D[x[c(late)] - x[c(early)] <= 0] <- NA
  k <- rowSums(!is.na(D)); m <- rowMeans(D, na.rm = TRUE)
  v <- rowSums((D - m)^2, na.rm = TRUE) / (k - 1)
  2 * stats::pt(-abs(m) / sqrt(v / k), k - 1)
}

if ("level" %in% part) {  # no drift: share of programs with p < .05
  set.seed(20270101)
  N <- 10000L
  cells <- expand.grid(size = c("same", "varied"), years = c("four years", "busy year", "one source per year"),
                       n = c(12L, 20L, 40L), kind = c("z", "r", "d"), stringsAsFactors = FALSE)[4:1]
  rates <- t(vapply(seq_len(nrow(cells)), function(i) {
    n <- cells$n[i]; kind <- cells$kind[i]
    x <- switch(cells$years[i], "four years" = rep(1:4, length.out = n), "one source per year" = seq_len(n),
                "busy year" = c(seq_len(n %/% 4L), rep(n, n %/% 2L), n + seq_len(n - n %/% 4L - n %/% 2L)))
    size <- if (cells$size[i] == "same") rep(100, n) else sample(rep(c(40, 80, 160, 400), length.out = n))
    M <- matrix(size, N, n, byrow = TRUE)
    true <- matrix(stats::rnorm(N * n, .4, if (kind == "d") .3 else .15), N)
    e <- matrix(stats::rnorm(N * n), N)
    if (kind == "z") { Y <- true + e / sqrt(M - 3); S <- 1 / sqrt(M - 3) }
    if (kind == "r") { Y <- tanh(atanh(pmin(pmax(true, -.95), .95)) + e / sqrt(M - 3)); S <- (1 - Y^2) / sqrt(M - 1) }
    if (kind == "d") { Y <- true + e * sqrt(4 / M + true^2 / (2 * M)); S <- sqrt(4 / M + Y^2 / (2 * M)) }
    c(by_se = mean(p_pairs(Y, S, x, "se") < .05), by_name = mean(p_pairs(Y, S, x, "name") < .05))
  }, numeric(2)))
  save(cbind(cells, rates), "level.csv")
  cat("largest rate without drift: by SE", max(rates[, 1]), " by name", max(rates[, 2]), "\n")
}

if ("power" %in% part) {  # exact, in the designs of arm D of sim19
  SIM19_FUNCTIONS_ONLY <- TRUE
  suppressWarnings(source("studies/sim19-trend-sources/run.R"))  # it reads the arguments too
  OUT <- "studies/trend-ties"
  set.seed(19)
  cells <- expand.grid(n = c(10, 15, 20, 40), years = c("even", "shared", "growth", "founder"), tau = c(.05, .15),
                       se = c("equal", "uneven", "later_large", "precise_last"), stringsAsFactors = FALSE)
  power <- t(vapply(seq_len(nrow(cells)), function(i) {
    c <- cells[i, ]; x <- years19(c$years, c$n); se <- se19(c$se, c$n); sd <- sqrt(se^2 + c$tau^2)
    of <- function(tie) { f <- form19(x, "pairs", tie); c(exact19(f, sd, mu = .10 * x), exact19(f, sd)) }
    name <- vapply(1:40, function(j) of(stats::runif(c$n)), numeric(2))  # 40 random orders
    c(by_se = of(se)[1L], by_name = mean(name[1L, ]), level_by_name = max(name[2L, ]))
  }, numeric(3)))
  save(cbind(cells, round(power, 5)), "power.csv")
  cat("mean power: by SE", mean(power[, 1]), " by name", mean(power[, 2]), "; largest level by name", max(power[, 3]), "\n")
}

if ("orders" %in% part) {  # how much p depends on the order within a year
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  set.seed(7)
  ex <- function(f) system.file("extdata", f, package = "qtpR")
  quiet <- function(x) suppressWarnings(suppressMessages(x))
  fit <- quiet(qtp(qtp_read(ex("tpb.csv")), commitment = "earliest"))
  sheet <- fit$rows
  samples <- utils::read.csv(ex("tpb-ib-samples.csv"))
  sheet <- sheet[!is.na(sheet$estimate) & !is.na(sheet$se), c("relation", "estimate", "year", "source_id")]
  table <- function(k) quiet(qtp_check(k, checks = "comparability", B = 0))$trend
  reviews <- quiet(qtp_reviews(samples, utils::read.csv(ex("tpb-ib-reviews.csv")), membership = utils::read.csv(ex("tpb-ib-membership.csv"))))
  all <- rbind(cbind(data = "planned behavior", sheet),
               data.frame(data = "intention-behavior samples", relation = "Int_to_Beh", estimate = samples$estimate,
                          year = samples$year, source_id = samples$paper_id))
  known <- rbind(cbind(data = "planned behavior", table(fit)[c("relation", "pairs", "pair_trend_p")]),
                 cbind(data = "intention-behavior samples", table(reviews)[c("relation", "pairs", "pair_trend_p")]))
  known <- known[known$pairs >= 5, ]
  out <- do.call(rbind, lapply(seq_len(nrow(known)), function(i) {
    d <- all[all$data == known$data[i] & all$relation == known$relation[i], ]
    s <- match(d$source_id, unique(d$source_id))
    stopifnot(isTRUE(all.equal(check_trend_pairs(d$estimate, d$year, d$source_id)[["p"]], known$pair_trend_p[i])))
    p <- replicate(2000, check_trend_pairs(d$estimate, d$year, sprintf("%04d", sample(max(s)))[s])[["p"]])
    q <- stats::quantile(p, c(.05, .5, .95), names = FALSE)
    data.frame(known[i, ], p05 = q[1L], median = q[2L], p95 = q[3L], below_05 = mean(p < .05))
  }))
  out[3:7] <- round(out[3:7], 4)
  save(out, "orders.csv")
  print(out, digits = 2, row.names = FALSE)
}
