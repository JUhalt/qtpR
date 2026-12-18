# DerSimonian-Laird pool written out by hand, independently of the package.
dl_pool <- function(y, s) {
  w <- 1 / s^2
  q <- sum(w * (y - sum(w * y) / sum(w))^2)
  tau2 <- if (length(y) > 1L) max(0, (q - (length(y) - 1)) / (sum(w) - sum(w^2) / sum(w))) else 0
  w <- 1 / (s^2 + tau2)
  c(estimate = sum(w * y) / sum(w), se = sqrt(1 / sum(w)), tau = sqrt(tau2))
}

# Rows of the samples sheet whose pooled_in lists review `id`.
members_of <- function(sim, id) {
  pooled <- sim$samples$pooled_in
  pooled[is.na(pooled)] <- ""
  which(vapply(strsplit(pooled, ";", fixed = TRUE), function(x) id %in% x, logical(1)))
}

test_that("qtp_simulate_reviews() returns the samples and reviews sheets", {
  set.seed(1)
  sim <- qtp_simulate_reviews()
  expect_named(sim, c("samples", "reviews"))
  expect_named(sim$samples, c("sample_id", "paper_id", "relation", "year", "estimate", "se",
                              "method", "truth", "pooled_in"))
  expect_named(sim$reviews, c("review_id", "relation", "year", "cutoff_year", "estimate", "se",
                              "tau", "k", "model"))
  s <- sim$samples
  expect_equal(nrow(s), 93)
  expect_equal(s$sample_id, paste0("s", 1:93))
  expect_equal(s$paper_id, paste0("P", 1:93))
  expect_equal(s$year, rep(2000:2030, each = 3))
  expect_true(all(s$relation == "simulated"))
  expect_true(all(s$se >= .05 & s$se <= .15))
  expect_true(all(s$method %in% c("old", "new")))
  expect_equal(s$truth, rep(.3, 93))
  r <- sim$reviews
  expect_equal(r$review_id, c("R2008", "R2015", "R2022"))
  expect_true(all(r$relation == "simulated"))
  expect_equal(r$year, c(2008, 2015, 2022))
  expect_equal(r$cutoff_year, c(2007, 2014, 2021))
  expect_equal(r$model, rep("random", 3))
  listed <- unlist(strsplit(s$pooled_in[!is.na(s$pooled_in)], ";", fixed = TRUE))
  expect_true(all(listed %in% r$review_id))
  expect_true(anyNA(s$pooled_in))
  expect_equal(rownames(r), as.character(1:3))
})

test_that("a seed reproduces the simulation and the prototype's values", {
  set.seed(1)
  a <- qtp_simulate_reviews()
  set.seed(1)
  expect_identical(qtp_simulate_reviews(), a)
  set.seed(2)
  expect_false(identical(qtp_simulate_reviews()$samples$estimate, a$samples$estimate))
  # Values from the prototype of the specification (sim.R), same seed
  expect_equal(a$samples$estimate[1:3], c(0.5715880076, 0.3607079941, 0.3000368920),
               tolerance = 1e-6)
  expect_equal(a$reviews$estimate, c(0.3102023504, 0.2845198716, 0.2783391479), tolerance = 1e-6)
  expect_equal(a$reviews$se, c(0.0412094890, 0.0226290316, 0.0210807061), tolerance = 1e-6)
  expect_equal(a$reviews$tau, c(0.1376378397, 0.0915477678, 0.1159003475), tolerance = 1e-6)
  expect_equal(a$reviews$k, c(17, 36, 53))
  set.seed(1)
  o <- qtp_simulate_reviews(exclusion = "outlier")
  expect_equal(o$reviews$estimate, c(0.2859617390, 0.2757580707, 0.2636098263), tolerance = 1e-6)
  expect_equal(o$reviews$se, c(0.0365991387, 0.0213191395, 0.0191356567), tolerance = 1e-6)
  expect_equal(o$reviews$tau, c(0.1083390875, 0.0782465453, 0.0936809145), tolerance = 1e-6)
  expect_equal(o$reviews$k, c(16, 35, 51))
  set.seed(1)
  cl <- qtp_simulate_reviews(papers_per_year = 1, per_paper = 3, tau = sqrt(.0098), paper_cor = .5)
  expect_equal(cl$reviews$estimate, c(0.3298287337, 0.3142614553, 0.2691343777), tolerance = 1e-6)
  expect_equal(cl$reviews$se, c(0.0375408962, 0.0251756888, 0.0212439287), tolerance = 1e-6)
  expect_equal(cl$reviews$tau, c(0.1076281622, 0.1128446801, 0.1156017525), tolerance = 1e-6)
  expect_equal(cl$reviews$k, c(15, 36, 51))
  set.seed(1)
  me <- qtp_simulate_reviews(tau = .08, method_effect = -.12)
  expect_equal(me$reviews$estimate, c(0.3016737289, 0.2762002566, 0.2445178865), tolerance = 1e-6)
  expect_equal(sum(me$samples$method == "new"), 39)
})

test_that("each review is the DerSimonian-Laird pool of its members", {
  settings <- list(list(), list(papers_per_year = 1, per_paper = 3, paper_cor = .5),
                   list(exclusion = "outlier", tau = .2), list(lag = 0, inclusion = .5))
  for (i in seq_along(settings)) {
    set.seed(10 + i)
    sim <- do.call(qtp_simulate_reviews, settings[[i]])
    for (r in seq_len(nrow(sim$reviews))) {
      m <- members_of(sim, sim$reviews$review_id[r])
      expect_equal(sim$reviews$k[r], length(m))
      expect_equal(unlist(sim$reviews[r, c("estimate", "se", "tau")]),
                   dl_pool(sim$samples$estimate[m], sim$samples$se[m]), tolerance = 1e-10)
    }
  }
  # A one-sample review reports that sample, with tau 0
  set.seed(4)
  one <- qtp_simulate_reviews(years = 2000:2003, papers_per_year = 1, review_years = 2001,
                              inclusion = 1)
  expect_equal(one$reviews$k, 1)
  expect_equal(one$reviews$estimate, one$samples$estimate[1])
  expect_equal(one$reviews$se, one$samples$se[1])
  expect_equal(one$reviews$tau, 0)
})

test_that("reviews include whole papers published by their cutoff year", {
  set.seed(3)
  sim <- qtp_simulate_reviews(papers_per_year = 2, per_paper = 3, lag = 2,
                              review_years = c(2005, 2012, 2030))
  s <- sim$samples
  for (r in seq_len(nrow(sim$reviews))) {
    m <- members_of(sim, sim$reviews$review_id[r])
    expect_true(all(s$year[m] <= sim$reviews$cutoff_year[r]))
    expect_true(any(s$year[m] == sim$reviews$cutoff_year[r]))
    member <- seq_len(nrow(s)) %in% m
    expect_true(all(tapply(member, s$paper_id, function(x) all(x) || !any(x))))
  }
  expect_equal(sim$reviews$cutoff_year, c(2003, 2010, 2028))
  # inclusion = 1 pools everything available; lag = 0 makes the review year searchable
  set.seed(3)
  all_in <- qtp_simulate_reviews(inclusion = 1, lag = 0)
  expect_equal(all_in$reviews$k, vapply(c(2008, 2015, 2022), function(t)
    sum(all_in$samples$year <= t), numeric(1)))
  # Each available paper is included with probability `inclusion` (binomial
  # SE of the share about .006 with 6,200 papers)
  set.seed(3)
  big <- qtp_simulate_reviews(papers_per_year = 200, inclusion = .5, review_years = 2030, lag = 0)
  expect_lt(abs(big$reviews$k / nrow(big$samples) - .5), .03)
})

test_that("outlier exclusion drops members with |z| > 1.96 about the preliminary pool", {
  # Exclusion draws no random numbers, so under one seed the "random" reviews
  # are the preliminary pools of the "outlier" reviews.
  set.seed(7)
  pre <- qtp_simulate_reviews(exclusion = "random")
  set.seed(7)
  post <- qtp_simulate_reviews(exclusion = "outlier")
  drop_pooled <- function(x) x[names(x) != "pooled_in"]
  expect_identical(drop_pooled(post$samples), drop_pooled(pre$samples))
  y <- pre$samples$estimate
  s <- pre$samples$se
  dropped <- 0
  for (id in pre$reviews$review_id) {
    m <- members_of(pre, id)
    fit <- dl_pool(y[m], s[m])
    z <- (y[m] - fit[["estimate"]]) / sqrt(s[m]^2 + fit[["tau"]]^2)
    expect_equal(members_of(post, id), m[abs(z) <= 1.96])
    dropped <- dropped + sum(abs(z) > 1.96)
  }
  expect_gt(dropped, 0)
  expect_true(all(post$reviews$tau <= pre$reviews$tau))
  # Reviews of fewer than 4 samples are not trimmed
  args <- list(years = 2000:2010, papers_per_year = 1, review_years = 2003, inclusion = 1)
  set.seed(7)
  small <- do.call(qtp_simulate_reviews, args)
  set.seed(7)
  expect_identical(do.call(qtp_simulate_reviews, c(args, exclusion = "outlier")), small)
  expect_equal(small$reviews$k, 3)
})

test_that("the share of new-method papers rises linearly to method_share", {
  set.seed(11)
  sim <- qtp_simulate_reviews(papers_per_year = 200, review_years = 2008)
  s <- sim$samples
  share <- tapply(s$method == "new", s$year, mean)
  expect_equal(unname(share[1]), 0)
  slope <- unname(stats::coef(stats::lm(share ~ as.numeric(names(share))))[2])
  expect_lt(abs(slope - .9 / 30), .003)
  expect_lt(abs(mean(share[as.character(2026:2030)]) - .9 * 28 / 30), .06)
  # method_effect shifts the mean true effect of new-method papers
  set.seed(12)
  shifted <- qtp_simulate_reviews(method_effect = -.12, drift = .01)$samples
  expect_true(any(shifted$method == "new"))
  expect_equal(shifted$truth, .3 + .01 * (shifted$year - 2000) - .12 * (shifted$method == "new"))
  set.seed(12)
  expect_true(all(qtp_simulate_reviews(method_share = 0)$samples$method == "old"))
})

test_that("paper_cor sets the correlation of true effects within a paper", {
  within_paper <- function(paper_cor) {
    set.seed(5)
    s <- qtp_simulate_reviews(papers_per_year = 300, per_paper = 2, se = .001,
                              paper_cor = paper_cor, review_years = 2001)$samples
    expect_true(all(s$se == .001))
    expect_identical(s$year[c(TRUE, FALSE)], s$year[c(FALSE, TRUE)])
    expect_identical(s$method[c(TRUE, FALSE)], s$method[c(FALSE, TRUE)])
    deviation <- s$estimate - s$truth
    c(cor = stats::cor(deviation[c(TRUE, FALSE)], deviation[c(FALSE, TRUE)]),
      sd = stats::sd(deviation))
  }
  # 9,300 papers: the SE of each correlation is at most about .01
  independent <- within_paper(0)
  half <- within_paper(.5)
  shared <- within_paper(1)
  expect_lt(abs(independent[["cor"]]), .05)
  expect_lt(abs(half[["cor"]] - .5), .05)
  expect_gt(shared[["cor"]], .99)
  # The total SD of true effects stays tau
  for (x in list(independent, half, shared)) expect_lt(abs(x[["sd"]] - .1), .005)
})

test_that("a review that pools no sample is dropped with a warning", {
  set.seed(1)
  expect_warning(sim <- qtp_simulate_reviews(years = 2000:2005, papers_per_year = 1,
                                             review_years = c(2001, 2005), inclusion = .01),
                 "R2001, R2005")
  expect_equal(nrow(sim$reviews), 0)
  expect_named(sim$reviews, c("review_id", "relation", "year", "cutoff_year", "estimate", "se",
                              "tau", "k", "model"))
  expect_true(all(is.na(sim$samples$pooled_in)))
})

test_that("the reviews table has row names 1..n also with a single review", {
  set.seed(1)
  one <- qtp_simulate_reviews(review_years = 2010)
  expect_identical(rownames(one$reviews), "1")
  expect_identical(attr(one$reviews, "row.names"), 1L)
  expect_null(names(one$reviews$estimate))
  expect_false(any(grepl("^estimate", capture.output(print(one$reviews)))))
  # One review kept out of several, and named review years
  set.seed(1)
  kept <- suppressWarnings(qtp_simulate_reviews(review_years = c(2010, 2015), inclusion = .05))
  expect_identical(nrow(kept$reviews), 1L)
  expect_identical(rownames(kept$reviews), "1")
  set.seed(1)
  named <- qtp_simulate_reviews(review_years = c(a = 2010, b = 2015))
  expect_identical(rownames(named$reviews), c("1", "2"))
  expect_null(names(named$reviews$cutoff_year))
})

test_that("qtp_simulate_reviews() validates its arguments", {
  expect_error(qtp_simulate_reviews(years = c(2001, 2000)), "years must be increasing")
  expect_error(qtp_simulate_reviews(years = 2000), "years must be increasing")
  expect_error(qtp_simulate_reviews(years = c(2000, 2000.5)), "years must be increasing")
  expect_error(qtp_simulate_reviews(papers_per_year = 0), "papers_per_year")
  expect_error(qtp_simulate_reviews(per_paper = 1.5), "per_paper")
  expect_error(qtp_simulate_reviews(review_years = c(2008, 2008)), "review_years")
  expect_error(qtp_simulate_reviews(review_years = NULL), "review_years")
  expect_error(qtp_simulate_reviews(review_years = c(2000, 2010)), "R2000 \\(cutoff 1999\\)")
  expect_error(qtp_simulate_reviews(lag = -1), "lag")
  expect_error(qtp_simulate_reviews(mu = NA), "mu must be")
  expect_error(qtp_simulate_reviews(drift = "a"), "drift must be")
  expect_error(qtp_simulate_reviews(tau = -.1), "tau must be")
  expect_error(qtp_simulate_reviews(paper_cor = 1.2), "paper_cor must be")
  expect_error(qtp_simulate_reviews(se = c(.15, .05)), "se must give")
  expect_error(qtp_simulate_reviews(se = 0), "se must give")
  expect_error(qtp_simulate_reviews(se = c(.05, .1, .15)), "se must give")
  expect_error(qtp_simulate_reviews(inclusion = 0), "inclusion must be")
  expect_error(qtp_simulate_reviews(inclusion = 1.1), "inclusion must be")
  expect_error(qtp_simulate_reviews(method_effect = Inf), "method_effect must be")
  expect_error(qtp_simulate_reviews(method_share = 2), "method_share must be")
  expect_error(qtp_simulate_reviews(exclusion = "trim"), "should be one of")
})
