# Observations of three relations, 2001-2006; r1 and r3 are near .30, r2
# near .10.
version_obs <- function() {
  data.frame(source_id = paste0("s", 1:18), year = rep(2001:2006, 3),
             relation = rep(c("r1", "r2", "r3"), each = 6),
             estimate = c(.30, .32, .28, .31, .29, .33, .10, .12, .08, .11, .09, .13,
                          .30, .31, .29, .30, .32, .28),
             se = .05, delta_se = 0, anchor_type = "theory_derived", anchor_year = 2001)
}

# One copy of the observations per version, with that version's commitments
# (NA where it makes none).
stack_versions <- function(obs, commitments, years = NULL) {
  do.call(rbind, lapply(names(commitments), function(v) {
    x <- transform(obs, theory_version = v, delta = unname(commitments[[v]][relation]))
    if (!is.null(years)) x$anchor_year <- years[[v]]
    x
  }))
}

fit_versions <- function(...) suppressWarnings(qtp(stack_versions(...), commitment = "provided"))

abc <- list(A = c(r1 = .30, r2 = .40, r3 = NA), B = c(r1 = .30, r2 = NA, r3 = NA),
            C = c(r1 = .30, r2 = NA, r3 = .30))

test_that("dropping a badly predicted relation gains exactly its negative skill share", {
  obs <- version_obs()
  fit <- fit_versions(obs, abc[c("A", "B")])
  x <- qtp_versions(fit)
  o <- x$observations
  a <- o[o$version == "A" & o$scored, ]
  b <- o[o$version == "B" & o$scored, ]
  expect_identical(x$union, c("r1", "r2"))
  expect_equal(nrow(a), 10L)
  expect_true(all(b$skill[b$relation == "r2"] == 0))
  expect_equal(b$skill[b$relation == "r1"], a$skill[a$relation == "r1"])
  expect_lt(mean(a$skill[a$relation == "r2"]), 0)
  share <- -sum(a$skill[a$relation == "r2"]) / nrow(a)
  p <- x$pairs
  expect_identical(c(p$version_a, p$version_b), c("A", "B"))
  expect_equal(p$difference, share)
  expect_equal(p$from_a_only, share)
  expect_equal(p$from_shared, 0)
  expect_equal(p$from_b_only, 0)
  expect_equal(p$se, cluster_se(b$skill - a$skill, b$cluster))
  expect_equal(p$df, 9)
  expect_equal(p$p_value, 2 * pt(-abs(p$difference / p$se), 9))
  v <- x$versions
  expect_equal(v$mean, c(mean(a$skill), mean(b$skill)))
  expect_identical(v$relations_committed, 2:1)
  expect_identical(v$relations_silent, 0:1)
  expect_identical(v$n_silent, c(0L, 5L))
  expect_identical(v$relations_positive, c(1L, 1L))
  # Skill on r1 is positive, so B's union mean is half its own-relation mean.
  own <- qtp_aggregate(fit, by = "theory_version")
  expect_equal(v$mean[2], own$skill_crps[own$group == "B"] * 5 / 10)
})

test_that("silent relations score the same whether their rows are blank or absent", {
  obs <- version_obs()
  blank <- qtp_versions(fit_versions(obs, abc[c("A", "B")]))
  rows <- stack_versions(obs, abc[c("A", "B")])
  absent <- suppressWarnings(qtp(rows[!(rows$theory_version == "B" & rows$relation != "r1"), ],
                                 commitment = "provided"))
  absent <- qtp_versions(absent)
  expect_equal(absent$versions, blank$versions)
  expect_equal(absent$pairs, blank$pairs)
})

test_that("adding a correctly predicted relation beats leaving it out", {
  obs <- version_obs()
  x <- qtp_versions(fit_versions(obs, abc))
  expect_identical(x$union, c("r1", "r2", "r3"))
  o <- x$observations
  c3 <- o$skill[o$version == "C" & o$scored & o$relation == "r3"]
  expect_gt(mean(c3), 0)
  bc <- x$pairs[x$pairs$version_a == "B" & x$pairs$version_b == "C", ]
  n <- sum(o$version == "C" & o$scored)
  expect_equal(bc$difference, sum(c3) / n)
  expect_equal(bc$from_b_only, bc$difference)
  expect_equal(bc$from_shared, 0)
  ac <- x$pairs[x$pairs$version_a == "A" & x$pairs$version_b == "C", ]
  expect_equal(ac$difference, ac$from_shared + ac$from_a_only + ac$from_b_only)
  v <- x$versions
  expect_gt(v$mean[v$version == "C"], v$mean[v$version == "B"])
  expect_gt(v$mean[v$version == "B"], v$mean[v$version == "A"])
  # A, B and C share every observation, so each pair is scored on all 15.
  expect_true(all(x$pairs$n == 15L))
})

test_that("relations no version commits to are excluded", {
  obs <- version_obs()
  x <- qtp_versions(fit_versions(obs, abc[c("A", "B")]))
  expect_identical(x$excluded_relations, "r3")
  expect_false("r3" %in% x$observations$relation)
  expect_false("r3" %in% x$relations$relation)
})

test_that("after = 'latest' uses observations after the latest commitment date", {
  obs <- version_obs()
  fit <- fit_versions(obs, abc[c("A", "B")], years = list(A = 2001, B = 2003))
  x <- qtp_versions(fit)
  expect_equal(x$versions$date, c(2001, 2003))
  expect_equal(x$settings$cutoff, 2003)
  scored <- x$observations[x$observations$scored, ]
  expect_true(all(scored$year > 2003))
  expect_identical(x$versions$n, c(6L, 6L))
  expect_identical(unname(x$counts), c(10L, 4L, 0L, 6L))
  # The default order is by commitment date; versions = sets it.
  later_first <- fit_versions(obs, abc[c("A", "B")], years = list(A = 2003, B = 2001))
  expect_identical(qtp_versions(later_first)$versions$version, c("B", "A"))
  y <- qtp_versions(later_first, versions = c("A", "B"))
  expect_identical(y$versions$version, c("A", "B"))
  expect_identical(c(y$pairs$version_a, y$pairs$version_b), c("A", "B"))
})

test_that("an observation excluded for any committing version is dropped for all", {
  obs <- version_obs()
  rows <- stack_versions(obs, abc[c("A", "B")])
  b <- rows$theory_version == "B"
  rows$anchor_type[b] <- "prospective_empirical"
  rows$anchor_id <- ifelse(b, "s5;external", "external")
  fit <- suppressWarnings(qtp(rows, commitment = "provided"))
  expect_false(fit$rows$included[b & rows$source_id == "s5"])
  x <- qtp_versions(fit)
  expect_identical(x$counts[["excluded"]], 1L)
  scored <- x$observations[x$observations$scored, ]
  expect_false("s5" %in% scored$source_id)
  expect_identical(x$versions$n, c(9L, 9L))
})

test_that("commitment dates fall back to founding rows, or must be supplied", {
  obs <- version_obs()
  rows <- stack_versions(obs, abc[c("A", "B")])
  b <- rows$theory_version == "B"
  rows$anchor_year[b] <- NA
  rows$anchor_type[b] <- "historical"
  rows$anchor_id <- ifelse(b, "s3", "external")
  x <- qtp_versions(suppressWarnings(qtp(rows, commitment = "provided")))
  expect_equal(x$versions$date[x$versions$version == "B"], 2003)
  expect_equal(x$settings$cutoff, 2003)

  undated <- stack_versions(obs, abc[c("A", "B")])
  undated$anchor_year[undated$theory_version == "B"] <- NA
  fit <- suppressWarnings(qtp(undated, commitment = "provided"))
  expect_error(qtp_versions(fit), "commitment date of version\\(s\\) 'B' is unknown")
  y <- qtp_versions(fit, after = 2003)
  expect_true(is.na(y$versions$date[y$versions$version == "B"]))
  expect_identical(y$versions$n, c(6L, 6L))
  expect_identical(y$settings$rule, "year")
})

test_that("after = 'each' scores each version on its own rows, without paired tests", {
  obs <- version_obs()
  fit <- fit_versions(obs, abc[c("A", "B")], years = list(A = 2001, B = 2003))
  x <- qtp_versions(fit, after = "each")
  # A: its 10 included rows with a reference forecast. B: r1 from 2003 on
  # (4) and its silent r2 after 2003 (3).
  expect_identical(x$versions$n, c(10L, 7L))
  expect_identical(x$versions$n_silent, c(0L, 3L))
  expect_true(all(is.na(x$pairs[c("se", "t", "p_value")])))
  expect_equal(x$pairs$difference, x$versions$mean[2] - x$versions$mean[1])
  expect_match(x$pairs$note, "not paired")
})

test_that("versions without common observations give NA with a reason", {
  obs <- version_obs()
  x <- qtp_versions(fit_versions(obs, abc[c("A", "B")]), after = 2010)
  expect_identical(x$versions$n, c(0L, 0L))
  expect_true(all(is.na(x$versions$mean)))
  expect_true(is.na(x$pairs$difference))
  expect_match(x$pairs$note, "no observation published after 2010")
  # No observation has earlier evidence, so none has a reference forecast.
  same_year <- transform(obs, year = 2001)
  y <- qtp_versions(fit_versions(same_year, abc[c("A", "B")]))
  expect_identical(y$counts[["union"]], 0L)
  expect_identical(nrow(y$observations), 0L)
  expect_true(is.na(y$pairs$difference))
  expect_output(print(y), "0 of 0 observations")
})

test_that("identical versions differ by exactly zero", {
  obs <- version_obs()
  x <- qtp_versions(fit_versions(obs, list(A = abc$A, B = abc$A)))
  expect_identical(x$pairs$difference, 0)
  expect_identical(x$pairs$se, 0)
  expect_true(is.na(x$pairs$p_value))
  expect_match(x$pairs$note, "identical")
})

test_that("the log score and version labels are validated", {
  obs <- version_obs()
  fit <- fit_versions(obs, abc[c("A", "B")])
  x <- qtp_versions(fit, score = "skill_log")
  a <- fit$rows[fit$rows$theory_version == "A" & fit$rows$relation == "r2" & fit$rows$year > 2001, ]
  o <- x$observations
  expect_equal(o$skill[o$version == "A" & o$relation == "r2"], a$skill_log)
  expect_error(qtp_versions(fit, by = "version"), "Column 'version'")
  expect_error(qtp_versions(fit, versions = c("A", "Z")), "not found")
  expect_error(qtp_versions(fit, versions = "A"), "two or more")
  expect_error(qtp_versions(fit, after = "first"), "should be one of")
  expect_error(qtp_versions(fit, after = c(2001, 2002)), "single year")
  one <- fit_versions(obs, abc["A"])
  expect_error(qtp_versions(one), "found only 'A'")
  none <- suppressWarnings(qtp(stack_versions(obs, abc[c("A", "B")]), commitment = "provided",
                               reference = "none"))
  expect_error(qtp_versions(none), "reference = 'none'")
  expect_error(qtp_versions(list()), "Supply a fit")
})

test_that("named versions, versions without commitments and missing clusters are handled", {
  obs <- version_obs()
  fit <- fit_versions(obs, abc)
  for (rule in c("latest", "each")) {
    named <- qtp_versions(fit, versions = c(first = "A", second = "C"), after = rule)
    plain <- qtp_versions(fit, versions = c("A", "C"), after = rule)
    expect_equal(named$versions, plain$versions)
    expect_equal(named$pairs, plain$pairs)
    expect_equal(named$observations, plain$observations)
  }
  expect_error(qtp_versions(fit, versions = c(only = "A")), "two or more versions to compare")
  # Factor and numeric labels are compared as text, like the `by` column.
  expect_equal(qtp_versions(fit, versions = factor(c("A", "C")))$pairs,
               qtp_versions(fit, versions = c("A", "C"))$pairs)
  num <- suppressWarnings(qtp(transform(stack_versions(obs, abc[c("A", "C")]),
                                        theory_version = ifelse(theory_version == "A", 1, 3)),
                              commitment = "provided"))
  expect_identical(qtp_versions(num, versions = c(1, 3))$versions$version, c("1", "3"))
  expect_error(qtp_versions(fit, versions = list("A", "C")), "character vector of version labels")
  rows <- rbind(stack_versions(obs, abc[c("A", "B")]), transform(obs, theory_version = "D", delta = NA))
  with_d <- suppressWarnings(qtp(rows, commitment = "provided"))
  expect_error(qtp_versions(with_d, versions = c("A", "D")), "no commitment")
  expect_identical(qtp_versions(with_d)$versions$version, c("A", "B"))
  fit$rows$lab <- fit$rows$source_id
  fit$rows$lab[fit$rows$year == 2004] <- NA
  expect_error(qtp_versions(fit, cluster = "lab"), "missing for 3 observation")
})

test_that("unlabeled rows may serve the reference forecaster but not carry commitments", {
  obs <- version_obs()
  early <- transform(obs[obs$relation == "r1", ], source_id = paste0("e", 1:6), year = 1990:1995,
                     theory_version = NA, delta = NA)
  rows <- rbind(early, stack_versions(obs, abc[c("A", "B")]))
  fit <- suppressWarnings(qtp(rows, commitment = "provided"))
  x <- qtp_versions(fit)
  expect_identical(x$versions$version, c("A", "B"))
  # The 2001 rows of r1 now have earlier evidence and enter the union, but
  # they are not after the commitment date.
  expect_identical(x$counts[["union"]], 16L)
  expect_identical(x$counts[["scored"]], 10L)
  rows$delta[1] <- .3
  bad <- suppressWarnings(qtp(rows, commitment = "provided"))
  expect_error(qtp_versions(bad), "no theory_version label")
})

test_that("a revision of integrated threat theory is scored on all four threats", {
  # Simulated values: the original theory commits to four threats, the
  # revision to two.
  threats <- c("realistic", "symbolic", "anxiety", "stereotypes")
  truth <- c(realistic = .35, symbolic = .40, anxiety = .45, stereotypes = .20)
  obs <- data.frame(relation = rep(threats, each = 8), source_id = paste0("s", 1:32),
                    year = rep(seq(1999, 2013, 2), 4), se = .06, delta_se = .02,
                    anchor_type = "theory_derived")
  obs$estimate <- unname(truth[obs$relation]) + c(-.04, .03, -.01, .05, -.03, .02, 0, -.02)
  rows <- stack_versions(obs, list(v1 = c(realistic = .30, symbolic = .30, anxiety = .30,
                                          stereotypes = .30),
                                   v2 = c(realistic = .35, symbolic = .40, anxiety = NA,
                                          stereotypes = NA)),
                         years = list(v1 = 2000, v2 = 2002))
  x <- qtp_versions(suppressWarnings(qtp(rows, commitment = "provided")))
  v <- x$versions
  expect_identical(v$relations_committed, c(4L, 2L))
  expect_identical(v$relations_silent, c(0L, 2L))
  expect_identical(v$n, c(24L, 24L))
  expect_identical(v$relations_positive, c(0L, 2L))
  p <- x$pairs
  expect_gt(p$difference, 0)
  expect_lt(p$p_value, .05)
  # Most of the gain comes from withdrawing two poor commitments, the rest
  # from better commitments on the shared threats.
  expect_gt(p$from_a_only, p$from_shared)
  expect_gt(p$from_shared, 0)
  expect_equal(p$difference, p$from_shared + p$from_a_only)
  r <- x$relations
  expect_true(all(r$mean[r$silent] == 0))
  expect_true(all(r$mean[r$version == "v1"] < 0))
})

test_that("versions labeled in another column warn that qtp() counted repeated sources", {
  obs <- version_obs()
  rows <- stack_versions(obs, abc[c("A", "B")])
  fit_tv <- suppressWarnings(qtp(rows, commitment = "provided"))
  names(rows)[names(rows) == "theory_version"] <- "model"
  # A and B both commit r1 to .30, so qtp() counts its six scored rows twice.
  expect_warning(fit <- qtp(rows, commitment = "provided"), "differ in column 'model'")
  expect_silent(by_tv <- qtp_versions(fit_tv))
  expect_warning(x <- qtp_versions(fit, by = "model"),
                 paste("flagged repeated sources in 1 relation(s): 6 observation(s) have copies",
                       "with different 'model' labels"), fixed = TRUE)
  expect_warning(qtp_versions(fit, by = "model"), "column named theory_version")
  for (part in c("versions", "pairs", "relations", "observations", "union", "counts"))
    expect_identical(x[[part]], by_tv[[part]], label = part)
  # Versions that never make the same commitment give no warning.
  ac <- stack_versions(obs, list(A = abc$A, B = c(r1 = .25, r2 = NA, r3 = NA)))
  names(ac)[names(ac) == "theory_version"] <- "model"
  expect_silent(qtp_versions(suppressWarnings(qtp(ac, commitment = "provided")), by = "model"))
})

test_that("print and as.data.frame describe the rule and return the tables", {
  obs <- version_obs()
  x <- qtp_versions(fit_versions(obs, abc))
  expect_output(print(x), "Silent relations score as the reference forecaster: skill 0")
  expect_output(print(x), "union of 3 relations")
  expect_output(print(qtp_versions(fit_versions(obs, abc), after = "each")), "not paired")
  expect_identical(as.data.frame(x), x$versions)
  expect_identical(as.data.frame(x, what = "pairs"), x$pairs)
  expect_identical(nrow(as.data.frame(x, what = "relations")), 9L)
  expect_identical(nrow(as.data.frame(x, what = "observations")), 3L * 15L)
})
