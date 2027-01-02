# Branches of qtp(), of the functions it calls and of the methods of a fit that
# the other test files do not reach: rare inputs, long lists in messages, and
# scores that are missing throughout.

# A copy of `f` that finds no suggested package, whatever is installed.
without_packages <- function(f) {
  environment(f) <- list2env(list(requireNamespace = function(...) FALSE), parent = environment(f))
  f
}

test_that("qtp_hq() gives HQ without and with the subtraction", {
  # With delta = .3 and se = .1 the log likelihood ratio is 30 * y - 4.5, here
  # 4.5, 2.7, 0, -2.7 and -4.5.
  y <- c(.30, .24, .15, .06, 0)
  # alpha = beta = .05: the bounds are log(19) = 2.944 and -2.944.
  expect_equal(qtp_hq(y, .1, .3)$hq_positive, c(4.5, 0, 0, 0, 0))
  expect_equal(qtp_hq(y, .1, .3)$hq_signed, c(4.5, 0, 0, 0, -4.5))
  # alpha = .10, beta = .05: log(.95 / .10) = 2.251 and log(.05 / .90) = -2.890.
  expect_equal(qtp_hq(y, .1, .3, alpha = .10, beta = .05)$hq_positive, c(4.5, 2.7, 0, 0, 0))
  expect_equal(qtp_hq(y, .1, .3, alpha = .10, beta = .05)$hq_signed, c(4.5, 2.7, 0, 0, -4.5))
  # alpha = .05, beta = .10: log(.90 / .05) = 2.890 and log(.10 / .95) = -2.251.
  expect_equal(qtp_hq(y, .1, .3, alpha = .05, beta = .10)$hq_positive, c(4.5, 0, 0, 0, 0))
  expect_equal(qtp_hq(y, .1, .3, alpha = .05, beta = .10)$hq_signed, c(4.5, 0, 0, -2.7, -4.5))
  expect_equal(qtp_hq(c(NA, .3), .1, .3)$hq_signed, c(NA, 4.5))
})

test_that("error rates outside (0, 1), or adding up to 1, stop", {
  text <- "alpha and beta must be probabilities strictly between zero and one"
  for (bad in list(0, 1, -.05, NA_real_, c(.05, .10), ".05")) {
    expect_error(qtp_hq(.3, .1, .3, alpha = bad), text, fixed = TRUE)
    expect_error(qtp_hq(.3, .1, .3, beta = bad), text, fixed = TRUE)
  }
  expect_error(qtp(small_program(), commitment = "provided", alpha = 5), text, fixed = TRUE)
  expect_error(qtp_hq(.3, .1, .3, alpha = .5, beta = .5), "alpha + beta must be less than one", fixed = TRUE)
  expect_equal(qtp_hq(.3, .1, .3, alpha = .49, beta = .50)$hq_positive, 4.5)
})

test_that("periods without any score are missing, and misaligned input stops", {
  p <- qtp_periods(c(2002, 2001, 2002), c(NA, NA, NA))
  expect_identical(p$year, c(2001, 2002))
  expect_identical(p$rows, c(1L, 2L))
  expect_identical(p$scored, c(0L, 0L))
  expect_identical(p$unscored, c(1L, 2L))
  for (column in c("total", "mean_score", "cumulative"))
    expect_identical(p[[column]], c(NA_real_, NA_real_), label = column)
  text <- "supply aligned integer years and numeric scores"
  expect_error(qtp_periods(2001:2002, 1), text, fixed = TRUE)
  expect_error(qtp_periods(c(2001, 2001.5), 1:2), text, fixed = TRUE)
  expect_error(qtp_periods(c(2001, NA), 1:2), text, fixed = TRUE)
  expect_error(qtp_periods("2001", 1), text, fixed = TRUE)
  expect_error(qtp_periods(2001, Inf), text, fixed = TRUE)
  expect_error(qtp_periods(numeric(), numeric()), text, fixed = TRUE)
})

test_that("qtp_accuracy() scores a blank column as missing and checks the levels", {
  blank <- qtp_accuracy(c(NA, NA), se = .03, delta = .3, tau = .04)
  expect_equal(blank$pred_sd, c(.05, .05))
  for (column in setdiff(names(blank), "pred_sd")) expect_true(all(is.na(blank[[column]])), label = column)
  text <- "levels must lie strictly between 0 and 1"
  for (bad in list(95, 0, 1, c(.5, NA), numeric(), ".95"))
    expect_error(qtp_accuracy(.3, .05, .3, tau = 0, levels = bad), text, fixed = TRUE)
})

test_that("qtp_tau() stops when the SEs or groups do not match the estimates in number", {
  text <- "estimate, se and group must be aligned"
  expect_error(qtp_tau(c(.1, .2, .3), c(.05, .1)), text, fixed = TRUE)
  expect_error(qtp_tau(c(.1, .2, .3), .05, group = c("a", "b")), text, fixed = TRUE)
  expect_error(qtp_tau(c(.1, .2, .3), .05, group = "a"), text, fixed = TRUE)
})

test_that("qtp_tau() gives a named numeric vector and says that rows without a group are left out", {
  none <- qtp_tau(numeric(), numeric())
  expect_type(none, "double")
  expect_length(none, 0L)
  y <- c(.1, .3, .5, .2, NA)
  expect_warning(x <- qtp_tau(y, .05, group = c("a", "a", NA, NA, NA)),
                 "^2 observation\\(s\\) with a missing group were left out$")
  expect_equal(x, c(a = sqrt(.0175)))   # w = 400, q = 8, (8 - 1) / 400
  expect_warning(x <- qtp_tau(y, .05, group = rep(NA, 5)), "^4 observation")
  expect_type(x, "double")
  expect_length(x, 0L)
})

test_that("a column named by a named string is used, not the default column", {
  # As with a lookup vector and single brackets, cols["se"].
  d <- small_program()
  d <- cbind(d, rel2 = "q", year2 = 2020:2023, est2 = .7, se2 = .10, src2 = paste0("X", 1:4), delta2 = .4, u2 = .3)
  cols <- c(relation = "rel2", year = "year2", effect = "est2", se = "se2", source = "src2", delta = "delta2",
            delta_se = "u2")
  right <- qtp_prepare(d, "rel2", "year2", "est2", "se2", "src2", "delta2", "u2")
  expect_identical(right$se, rep(.10, 4))
  expect_identical(qtp_prepare(d, relation = cols["relation"], year = cols["year"], effect = cols["effect"],
                               se = cols["se"], source = cols["source"], delta = cols["delta"],
                               delta_se = cols["delta_se"]), right)
  expect_identical(do.call(qtp_prepare, c(list(d), lapply(names(cols), function(key) cols[key]))), right)

  right <- qtp(d, commitment = "provided", tau = 0, relation = "rel2", year = "year2", effect = "est2",
               se = "se2", source = "src2", delta = "delta2", delta_se = "u2")
  expect_equal(right$rows$pred_sd, rep(sqrt(.10), 4))   # sqrt(.10^2 + .30^2)
  expect_identical(qtp(d, commitment = "provided", tau = 0, relation = cols["relation"], year = cols["year"],
                       effect = cols["effect"], se = cols["se"], source = cols["source"], delta = cols["delta"],
                       delta_se = cols["delta_se"]), right)
  # The value itself, as do.call() passes it, and a wrapper's argument.
  given <- c(list(d, commitment = "provided", tau = 0), sapply(names(cols), function(key) cols[key], simplify = FALSE))
  expect_identical(do.call(qtp, given)$rows, right$rows)
  wrapper <- function(data, se) qtp(data, commitment = "provided", se = se, tau = 0)
  expect_equal(wrapper(d, cols["se"])$rows$pred_sd, rep(sqrt(.10^2 + .02^2), 4))
  expect_error(qtp(d, commitment = "provided", se = cols["sd"]), "^Give se as a column name$")
})

test_that("qtp_samples() and qtp_reviews() use a column named by a named string", {
  read <- function(type) qtp_read(system.file("extdata", paste0("checkpoint-example-", type, ".csv"),
                                              package = "qtpR"), type = type)
  s <- read("samples")
  s <- cbind(s, rel2 = paste0(s$relation, "_2"), year2 = s$year + 1, est2 = s$estimate + .1, se2 = 2 * s$se,
             id2 = paste0("n", s$sample_id), paper2 = paste0("p", s$paper_id), pooled2 = s$pooled_in)
  s$pooled_in <- NA
  cols <- c(relation = "rel2", year = "year2", effect = "est2", se = "se2", sample = "id2", paper = "paper2",
            pooled_in = "pooled2")
  right <- suppressWarnings(qtp_samples(s, "rel2", "year2", "est2", "se2", "id2", "paper2", "pooled2"))
  expect_true(all(startsWith(right$sample_id, "n")))
  by_name <- suppressWarnings(qtp_samples(s, relation = cols["relation"], year = cols["year"],
                                          effect = cols["effect"], se = cols["se"], sample = cols["sample"],
                                          paper = cols["paper"], pooled_in = cols["pooled_in"]))
  expect_identical(by_name, right)
  # The value itself, as do.call() passes it.
  given <- c(list(s), sapply(names(cols), function(key) cols[key], simplify = FALSE))
  expect_identical(suppressWarnings(do.call(qtp_samples, given)), right)

  rv <- read("reviews")
  rv$relation <- paste0(rv$relation, "_2")
  right <- suppressWarnings(qtp_reviews(s, rv, tau = .05, relation = "rel2", year = "year2", effect = "est2",
                                        se = "se2", sample = "id2", paper = "paper2", pooled_in = "pooled2"))
  by_name <- suppressWarnings(qtp_reviews(s, rv, tau = .05, relation = cols["relation"], year = cols["year"],
                                          effect = cols["effect"], se = cols["se"], sample = cols["sample"],
                                          paper = cols["paper"], pooled_in = cols["pooled_in"]))
  expect_identical(by_name, right)
  given$tau <- .05
  expect_identical(suppressWarnings(do.call(qtp_reviews, append(given, list(rv), 1)))$rows, right$rows)
})

test_that("the other functions that take a column name accept a named string", {
  d <- rbind(transform(small_program(), theory_version = "A"),
             transform(small_program(), theory_version = "B", delta = .2))
  d$lab <- rep(c("l1", "l2"), 4)
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  expect_identical(qtp_aggregate(fit, c(by = "lab")), qtp_aggregate(fit, "lab"))
  expect_identical(qtp_versions(fit, by = c(x = "theory_version"), cluster = c(x = "lab"))[c("versions", "pairs")],
                   qtp_versions(fit, cluster = "lab")[c("versions", "pairs")])
})

test_that("an argument that is no column name stops and names the argument", {
  d <- small_program()
  expect_error(qtp(d, commitment = "provided", effect = TRUE), "^Give effect as a column name$")
  expect_error(qtp(d, commitment = "provided", source = NULL), "^Give source as a column name$")
  expect_error(qtp(d, commitment = "provided", se = c("se", "sd")), "^Give se as a column name$")
  expect_error(qtp_prepare(d, delta_se = c("a", "b")), "^Give delta_se as a column name$")
})

test_that("columns stored as factors or text are read by their labels", {
  d <- small_program()
  d$estimate <- factor(c(".30", ".28", ".35", ".25"))   # codes 3, 2, 4, 1
  d$year <- factor(d$year)
  d$se <- c("0.05", " ", NA, " .06 ")
  x <- qtp_prepare(d)
  expect_identical(x$estimate, c(.30, .28, .35, .25))
  expect_identical(x$year, c(2010, 2011, 2012, 2013))
  expect_identical(x$se, c(.05, NA, NA, .06))
  d$estimate <- factor(c(".30", ".28", "n.s.", "?"))
  expect_error(qtp_prepare(d), "^estimate has a non-numeric value at row 3$")
  d$estimate <- c(TRUE, FALSE, TRUE, NA)
  expect_error(qtp_prepare(d), "^estimate must be numeric$")
  d <- small_program()
  d$year <- as.Date("2010-01-01")
  expect_error(qtp_prepare(d), "^year must be numeric$")
})

test_that("an infinite value is named with its row", {
  text <- " has an infinite value at row 2: enter a finite number (a blank cell or NA counts as missing)"
  d <- small_program()
  d$estimate[2:3] <- c(Inf, -Inf)
  expect_error(qtp(d, commitment = "provided"), paste0("estimate", text), fixed = TRUE)
  d <- small_program()
  d$se <- c(".05", "Inf", ".05", ".05")   # text, as read.csv(colClasses = "character") gives it
  expect_error(qtp_prepare(d), paste0("se", text), fixed = TRUE)
  s <- data.frame(sample_id = c("a", "b"), relation = "r", year = 2001:2002, estimate = c(.1, -Inf), se = .05)
  expect_error(qtp_samples(s), paste0("estimate", text), fixed = TRUE)
})

test_that("qtp_prepare() names an optional column that is not in the data", {
  d <- small_program()
  expect_error(qtp_prepare(d, delta_se = "u"), "^Column\\(s\\) not found: delta_se \\(looked for 'u'\\)$")
  expect_error(qtp(d, commitment = "provided", delta = "d2", delta_se = "u"),
               "Column(s) not found: delta (looked for 'd2'), delta_se (looked for 'u')", fixed = TRUE)
  # Under their default names they are optional.
  d$delta <- d$delta_se <- NULL
  expect_false(any(c("delta", "delta_se") %in% names(qtp_prepare(d))))
})

test_that("qtp_prepare() stops at rows without an ID or a whole year, and at impossible SEs", {
  with_cell <- function(column, row, value) {
    d <- small_program()
    d[[column]][row] <- value
    d
  }
  expect_error(qtp_prepare(with_cell("source_id", 3, " ")), "^Missing source_id in row 3$")
  expect_error(qtp_prepare(with_cell("relation", c(2, 4), NA)), "^Missing relation in row 2$")
  for (bad in c(2010.5, NA))
    expect_error(qtp_prepare(with_cell("year", 2, bad)), "^year must contain a whole year in every row: '.*' \\(row 2\\)$")
  for (bad in c(0, -.05))
    expect_error(qtp_prepare(with_cell("se", 2, bad)), "^se must be positive \\(leave the cell blank .*: '.*' \\(row 2\\)$")
  expect_error(qtp_prepare(with_cell("delta_se", 2, -.02)), "^delta_se must be zero or positive .*: '.*' \\(row 2\\)$")
  expect_identical(qtp_prepare(with_cell("delta_se", 2, 0))$delta_se, c(.02, 0, .02, .02))
})

test_that("commitment = 'provided' needs commitments, known anchor types and whole anchor years", {
  text <- "commitment = 'provided' needs a delta column holding the commitments"
  d <- small_program()
  d$delta <- NA
  expect_error(qtp(d, commitment = "provided"), text, fixed = TRUE)
  d$delta <- NULL
  expect_error(qtp(d, commitment = "provided"), text, fixed = TRUE)

  d <- rbind(small_program(), transform(small_program(), relation = "s"))
  d$anchor_type[c(2, 5)] <- c("theory", "bench")
  expect_error(qtp_founders(d, "provided"), "Unrecognized anchor_type: theory, bench (in rows 2, 5). Use one of ",
               fixed = TRUE)
  d$anchor_type[-1] <- "theory"
  expect_error(qtp_founders(d, "provided"), "Unrecognized anchor_type: theory (in rows 2, 3, 4, 5, 6, ...). Use",
               fixed = TRUE)
  d$anchor_type <- "theory_derived"
  d$anchor_year[3] <- 2009.5
  expect_error(qtp_founders(d, "provided"), "^anchor_year must contain whole years$")
})

test_that("unmatched anchor IDs are listed with near matches, at most eight of them", {
  d <- data.frame(source_id = paste0("Lab-", 1:10), relation = "r", year = 2001:2010, estimate = .3, se = .05,
                  delta = .3, delta_se = .02, anchor_type = "historical",
                  anchor_id = c("lab1", "LAB 2", paste0("other", 3:10)))
  expect_warning(x <- qtp_founders(d, "provided"), fixed = TRUE, paste0(
    "predictions: 'lab1' (did you mean 'Lab-1'?), 'LAB 2' (did you mean 'Lab-2'?), 'other3', 'other4', ",
    "'other5', 'other6', 'other7', 'other8' and 2 more. Correct them"))
  # They are treated as external: no row counts as the source of its commitment.
  expect_identical(unname(x$same_source), rep(FALSE, 10))
  expect_identical(x$anchor_tau_share, rep(0, 10))
  expect_warning(qtp_founders(d[1:8, ], "provided"), "'other7', 'other8'. Correct them", fixed = TRUE)
})

test_that("near matches of anchor IDs keep the letters of every script", {
  warned <- function(source, anchor) {
    d <- transform(small_program(), anchor_type = "historical", anchor_id = anchor)
    d$source_id[1] <- source
    conditionMessage(expect_warning(qtp_founders(d, "provided"), "treated as external"))
  }
  # Two surnames, in Chinese and with different accents, of the same year.
  # The last pair differs in a vowel sign only, which is a mark and no letter.
  for (names in list(c("\u674e2001", "\u738b2001"), c("M\u00fcller2001", "M\u00f6ller2001"),
                     c("\u0915\u093f2001", "\u0915\u09402001")))
    expect_no_match(warned(names[1], names[2]), "did you mean")
  # Case, spaces and hyphens still do not count. (In a C locale the message
  # itself shows such letters as codes, so only its fixed part is compared.)
  expect_match(warned("\u674e2001", "\u674e-2001"), "did you mean")
  expect_match(warned("M\u00fcller2001", "M\u00dcLLER 2001"), "did you mean")
})

test_that("qtp() takes a data frame and stops when scales are mixed", {
  d <- small_program()
  expect_error(qtp(as.list(d), commitment = "provided"), "^data must be a data frame$")
  d$metric <- c("z", " z", "z", NA)
  d$se_metric <- c("z", "z", " ", "z")
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))   # blank cells and spaces are no disagreement
  expect_identical(fit$rows$metric, c("z", "z", "z", NA))
  d$se_metric[2] <- "r"
  advice <- ". Put them on one scale before scoring (for correlations, Fisher z; see qtp_fisher_z())"
  expect_error(qtp(d, commitment = "provided"), fixed = TRUE,
               paste0("Effect and SE scales disagree (metric and se_metric): 'z and r' (row 2)", advice))
  d$se_metric <- NULL
  d$metric[2] <- "r"
  expect_error(qtp(d, commitment = "provided"), fixed = TRUE,
               paste0("Multiple effect metrics within a relation: 'r' has 'z' (rows 1, 3), 'r' (row 2)", advice))
  more <- rbind(small_program()[1, ], small_program(), transform(small_program(), relation = "s"))
  more$relation[1] <- "a"
  more$metric <- c("d", rep(c("z", "d"), 4))
  expect_error(qtp(more, commitment = "provided"), fixed = TRUE,
               paste0("'r' has 'z' (rows 2, 4), 'd' (rows 3, 5) (1 more relation(s) mix metrics)", advice))
  # R cuts an error message after 1000 characters, so long lists of rows are cut before.
  long <- cbind(small_program()[rep(1, 500), ], metric = "z")
  long$source_id <- paste0("S", 1:500)
  long$metric[400] <- "d"
  expect_error(qtp(long, commitment = "provided"), fixed = TRUE,
               paste0("'r' has 'z' (rows 1, 2, 3, 4, 5 and 494 more), 'd' (row 400)", advice))
  # Two names of one metric need no conversion
  same <- ". These are names of the same metric: write them alike"
  long$metric[400] <- "Fisher z"
  expect_error(qtp(long, commitment = "provided"), fixed = TRUE, paste0("'Fisher z' (row 400)", same))
  named <- cbind(small_program(), metric = "Pearson r", se_metric = "r")
  expect_error(qtp(named, commitment = "provided"), fixed = TRUE, same)
  # Labels are compared as written, and the message says when only the case differs.
  advice <- ". The labels differ only in upper and lower case: write them alike"
  d$metric <- c("Fisher z", "fisher z", "fisher z", NA)
  expect_error(qtp(d, commitment = "provided"), paste0("'Fisher z' (row 1), 'fisher z' (rows 2, 3)", advice),
               fixed = TRUE)
  d$se_metric <- "fisher z"
  expect_error(qtp(d, commitment = "provided"), paste0("'Fisher z and fisher z' (row 1)", advice), fixed = TRUE)
  # A blank metric is that of the relation, so an SE on another scale stops too.
  d$metric <- c("z", "z", "z", NA)
  d$se_metric <- c("z", "z", "z", "r")
  expect_error(qtp(d, commitment = "provided"), "'(blank, the relation has z) and r' (row 4)", fixed = TRUE)
  d$se_metric[4] <- "Z"
  expect_error(qtp(d, commitment = "provided"), paste0("'(blank, the relation has z) and Z' (row 4)", advice),
               fixed = TRUE)
  d$se_metric[4] <- "r"
  d$metric <- NULL
  expect_error(qtp(d, commitment = "provided"), fixed = TRUE,
               "Multiple SE metrics within a relation: 'r' has 'z' (rows 1, 2, 3), 'r' (row 4)")
  # Without a metric of the effects, one scale of the SEs is no disagreement.
  d$se_metric[4] <- NA
  expect_no_error(qtp(d, commitment = "provided"))
  # Two metrics in two relations are fine.
  two <- rbind(transform(small_program(), metric = "z"), transform(small_program(), relation = "s", metric = "d"))
  expect_identical(qtp_diagnostics(qtp(two, commitment = "provided"))$mixed_metrics, c(FALSE, FALSE))
})

test_that("a program whose rows lack an estimate or SE says so", {
  d <- small_program()
  d$estimate[1:3] <- NA
  d$se[4] <- NA
  expect_error(qtp(d, commitment = "provided"), fixed = TRUE, paste0(
    "No observation can be scored with holdout = 'source'. Excluded rows: none; included rows lacking an ",
    "estimate or SE: 4. To score rows, supply estimate and se for the included rows."))
  d$year[1] <- 2000
  expect_error(qtp(d, commitment = "provided"),
               "Excluded rows: 1 retrodiction; included rows lacking an estimate or SE: 3. To score rows, ", fixed = TRUE)
})

test_that("with commitment = 'earliest' the advice is about ties and missing estimates", {
  stops <- function(d, advice, ...) expect_error(
    qtp(d, commitment = "earliest", ...), fixed = TRUE,
    paste0("Excluded rows: 4 no commitment. To score rows, ", advice, "."))
  d <- small_program()[c("source_id", "relation", "year", "estimate", "se")]
  d$year <- c(2000, 2000, 2001, 2002)
  stops(d, ties = "drop", paste("use ties = 'pool' or supply commitments (commitment = 'provided'), because the",
                                "earliest estimates are tied"))
  # Following the advice works.
  expect_identical(sum(suppressWarnings(qtp(d, commitment = "earliest"))$rows$included), 2L)
  # Pooling would leave nothing to score: no later estimate, or only one from a tied source.
  nothing <- paste("supply commitments (commitment = 'provided'), because the earliest estimates",
                   "are tied and there are no later ones from other sources to score")
  d$year <- 2000
  stops(d, ties = "drop", nothing)
  again <- d
  again$source_id[4] <- "A"
  again$year[4] <- 2005
  stops(again, ties = "drop", nothing)
  # With holdout = "none" the pooled rows themselves are scored.
  expect_error(qtp(d, commitment = "earliest", ties = "drop", holdout = "none"),
               "To score rows, use ties = 'pool' or supply commitments", fixed = TRUE)
  expect_identical(sum(!is.na(suppressWarnings(qtp(d, commitment = "earliest", holdout = "none"))$rows$crps)), 4L)
  d$se <- NA
  stops(d, paste("supply estimate and se in each relation (its first estimate becomes the commitment, and",
                 "estimates from other sources are scored against it)"))
})

test_that("a fit without excluded rows prints 'none'", {
  out <- capture.output(print(qtp(small_program(), commitment = "provided")))
  expect_identical(out[3], "  included: 4 rows (4 scored); excluded: none")
})

test_that("unusable tau values stop, naming at most five relations", {
  many <- do.call(rbind, lapply(paste0("r", 1:7), function(r) transform(small_program(), relation = r)))
  run <- function(tau, data = many) qtp(data, commitment = "provided", tau = tau)
  text <- "^tau must be 'prequential', 'relation' or nonnegative numbers$"
  for (bad in list("fixed", c("relation", "prequential"), -.1, Inf, NA_real_, numeric(), NULL))
    expect_error(run(bad), text)
  missing <- stats::setNames(rep(NA_real_, 7), paste0("r", 1:7))
  expect_error(run(missing), "tau is missing for 7 relation(s) (r1, r2, r3, r4, r5, ...); supply values",
               fixed = TRUE)
  missing[1:5] <- .1
  expect_error(run(missing), "tau is missing for 2 relation(s) (r6, r7); supply values", fixed = TRUE)
  expect_error(run(c(.1, .2)), "^A tau vector needs one named value per relation$")
  expect_error(run(c(a = .1, b = .2)), "(no value for r1, r2, r3, r4, r5 and 2 more)", fixed = TRUE)
  expect_error(run(c(r1 = .1, r2 = .2)), "(no value for r3, r4, r5, r6, r7)", fixed = TRUE)
})

test_that("a matrix column among the data is kept and is not named as a version label", {
  d <- rbind(small_program(), small_program())
  d$scores <- matrix(1:16, 8)
  d$version <- rep(c("v1", "v2"), each = 4)
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  expect_identical(fit$rows$scores, matrix(1:16, 8))
  expect_match(fit$issues, "differ in column 'version': if it labels theory versions", fixed = TRUE, all = FALSE)
})

test_that("a grouping or a score that is not one string stops", {
  fit <- qtp(small_program(), commitment = "provided", tau = .05)
  for (bad in list(c("year", "relation"), 1, NULL, NA_character_))
    expect_error(qtp_aggregate(fit, bad), "^by must be a single string$")
  for (bad in list(c("crps", "log_score"), 1))
    expect_error(qtp_trajectory(fit, bad), "^score must be a single string$")
  expect_error(qtp_trajectory(fit, "covered_95"), "score must be one of 'skill_log', 'skill_crps', 'crps'", fixed = TRUE)
})

test_that("skill is missing throughout when every row has the same year", {
  d <- small_program()
  d$year <- 2010
  fit <- qtp(d, commitment = "provided", tau = .05)
  series <- qtp_trajectory(fit)
  expect_identical(series$no_reference, 4L)
  expect_identical(c(series$scored, series$unscored), c(0L, 0L))
  out <- capture.output(print(series))
  expect_length(out, 2L)
  expect_identical(strsplit(trimws(out[2]), " +")[[1]], c("1", "2010", "4", "4", "0", "4", "0", "NA", "NA", "NA"))
  skip_if_not_installed("ggplot2")
  expect_error(plot(fit), "^No included row has a 'skill_crps' score to plot$")
  # Without a stated uncertainty there is no Bayes factor to plot either.
  d$delta_se <- NA
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  expect_error(plot(fit, type = "evidence", score = "log_bf"), "^No included row has a 'log_bf' score to plot$")
})

test_that("the diagnostics count rows whose SE is on another scale than the effect", {
  d <- small_program()
  d$metric <- "z"
  expect_identical(qtp_diagnostics(qtp(d, commitment = "provided"))$se_scale_mismatches, NA_integer_)
  d$se_metric <- c("z", NA, "z", "z")
  fit <- qtp(d, commitment = "provided")
  expect_identical(qtp_diagnostics(fit)$se_scale_mismatches, 0L)
  # qtp() stops at a mismatch, so only a fit whose rows were edited has one.
  fit$rows$se_metric[3:4] <- "r"
  expect_identical(qtp_diagnostics(fit)$se_scale_mismatches, 2L)
})

test_that("qtp_sensitivity() takes error probabilities below .5 only", {
  fit <- qtp(small_program(), commitment = "provided")
  for (bad in list(.5, 0, c(.01, NA), numeric(), "a"))
    expect_error(qtp_sensitivity(fit, bad), "^Use error probabilities between 0 and .5$")
  # The fitted pair comes first and is not repeated.
  s <- qtp_sensitivity(fit, c(.05, .49))
  expect_identical(s$alpha, rep(c(.05, .49), each = 3))
  expect_identical(s$beta, s$alpha)
})

test_that("the summary warns about standard errors from fewer than 10 sources", {
  note <- "    (standard errors from fewer than 10 sources are unreliable)"
  set.seed(1)
  # The first year has no earlier evidence, so n years give skill for n - 1 sources.
  shown <- function(n, ...) capture.output(print(summary(
    qtp(qtp_simulate(years = 2000 + seq_len(n)), commitment = "provided", tau = .05, ...))))
  nine <- shown(10)
  expect_true(any(grepl("(9 rows from 9 sources; positive favors the commitments)", nine, fixed = TRUE)))
  expect_true(note %in% nine)
  expect_false(note %in% shown(11))
  expect_false(note %in% shown(10, reference = "none"))
})

test_that("without a reference the accuracy plot shows the mean score of each year", {
  skip_if_not_installed("ggplot2")
  d <- small_program()
  d$year <- c(2010, 2010, 2011, 2012)
  d$estimate[4] <- NA
  fit <- suppressWarnings(qtp(d, commitment = "provided", reference = "none", tau = .05))
  # Errors 0 and .02 in 2010, .05 in 2011; 2012 has no score and is left out.
  p <- plot(fit, score = "absolute_error")
  expect_length(p$layers, 2L)
  for (layer in 1:2) {
    shown <- ggplot2::layer_data(p, layer)
    expect_equal(as.numeric(shown$x), c(2010, 2011))
    expect_equal(as.numeric(shown$y), c(.01, .05))
  }
  expect_identical(p$labels$y, "Mean absolute error")
  expect_identical(p$labels$x, "Publication year")
  p <- plot(fit)
  expect_identical(p$labels$y, "Mean CRPS (lower is better)")
  crps <- fit$rows$crps
  expect_equal(as.numeric(ggplot2::layer_data(p, 1)$y), c((crps[1] + crps[2]) / 2, crps[3]))
})

test_that("the calibration plot shows and counts the scored rows only", {
  skip_if_not_installed("ggplot2")
  d <- small_program()
  d$se[2] <- NA
  d$estimate[4] <- 3
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  p <- plot(fit, type = "calibration")
  expect_identical(p$labels$subtitle, "3 scored rows; 67% inside their 95% predictive interval")
  expect_equal(as.numeric(ggplot2::layer_data(p, 2)$y), c(.30, .35, 3))
  expect_identical(summary(fit)$accuracy_n, 3L)
})

test_that("plotting a fit without ggplot2 says what to install", {
  fit <- qtp(small_program(), commitment = "provided")
  expect_error(without_packages(plot.qtp_fit)(fit), "^Install ggplot2 to plot fits$")
})

test_that("qtp_simulate() checks its years and parameters", {
  for (bad in list(2000, c(2000, 2000), c(2001, 2000), c(2000, 2000.5), c(2000, NA), c("2000", "2001")))
    expect_error(qtp_simulate(years = bad), "^Supply increasing integer years$")
  text <- "^Use finite scalar parameters$"
  expect_error(qtp_simulate(delta = c(.1, .2)), text)
  expect_error(qtp_simulate(se = Inf), text)
  expect_error(qtp_simulate(drift = NA), text)
  expect_error(qtp_simulate(tau = ".1"), text)
  expect_error(qtp_simulate(se = 0), "^se must be positive and tau nonnegative$")
  expect_error(qtp_simulate(tau = -.1), "^se must be positive and tau nonnegative$")
})

benchmark_data <- function() {
  a <- data.frame(relation = "a", year = c(2001, 2002, 2002, 2003, 2004), estimate = c(.30, .32, .90, .28, .31),
                  se = c(.05, .05, .05, .05, NA), source_id = c("f", "s1", "s2", "s3", "s4"),
                  delta = .3, delta_se = .02, anchor_id = "f", anchor_year = 2001)
  b <- transform(a[1:2, ], relation = "b", delta = .1, estimate = .12, anchor_id = "external", anchor_year = NA)
  rbind(a, b)
}

test_that("the benchmark plot shows each commitment and the estimates it forecast", {
  skip_if_not_installed("ggplot2")
  fit <- suppressWarnings(qtp(benchmark_data(), commitment = "provided", tau = .05))
  p <- plot(fit, type = "benchmark")
  d <- p$data
  expect_identical(as.character(d$state), c("not scored", "inside its interval", "outside its interval", "inside its interval",
                                            "not scored", "inside its interval", "inside its interval"))
  expect_identical(levels(d$panel), c("a\n2 of 3 scored estimates inside", "b\n2 of 2 scored estimates inside"))
  expect_null(p$labels$subtitle)
  # The pale bars are the predictive intervals of the scored rows
  bars <- ggplot2::layer_data(p, 1)
  scored <- fit$rows[fit$rows$included & !is.na(fit$rows$crps), ]
  expect_equal(bars$ymin, scored$delta - stats::qnorm(.975) * scored$pred_sd)
  expect_equal(bars$ymax, scored$delta + stats::qnorm(.975) * scored$pred_sd)
  # A line from the year of the commitment, or from its first estimate without one
  lines <- ggplot2::layer_data(p, 2)
  expect_equal(lines$y, c(.3, .1))
  expect_equal(lines$x, c(2001, 2001))
  expect_equal(lines$xend, c(2004, 2002))
  # Two estimates of one year stand side by side, and no SE gives no bar
  expect_equal(d$x[2:3], c(2001.9, 2002.1))
  expect_identical(nrow(ggplot2::layer_data(p, 4)), 6L)
  expect_identical(nrow(ggplot2::layer_data(p, 5)), 7L)
  # The legend names only the states that the picture shows
  states <- function(p) lapply(c("colour", "shape"), function(a) ggplot2::ggplot_build(p)$plot$scales$get_scales(a)$get_limits())
  all <- c("inside its interval", "outside its interval", "not scored")
  expect_identical(states(p), list(all, all))
  fit <- suppressWarnings(qtp(benchmark_data()[-c(1, 5, 6), ], commitment = "provided", tau = .05))
  expect_identical(states(plot(fit, type = "benchmark")), list(all[1:2], all[1:2]))
})

test_that("the benchmark plot draws the asked relations, by default the four with most scores", {
  skip_if_not_installed("ggplot2")
  d <- benchmark_data()
  fit <- suppressWarnings(qtp(d, commitment = "provided", tau = .05))
  one <- plot(fit, type = "benchmark", relations = "b")
  expect_identical(unique(one$data$relation), "b")
  expect_identical(one$labels$subtitle, "1 of 2 relations with scored estimates")
  expect_error(plot(fit, type = "benchmark", relations = c("b", "zz")), "^relations not in the fit: 'zz'$")
  # A relation without an estimate is not counted, and alone it is an error
  blank <- suppressWarnings(qtp(rbind(d, transform(d[6:7, ], relation = "c", estimate = NA)), commitment = "provided", tau = .05))
  expect_identical(plot(blank, type = "benchmark", relations = c("b", "c"))$labels$subtitle, "1 of 2 relations with scored estimates")
  for (none in list("c", character(0)))
    expect_error(plot(blank, type = "benchmark", relations = none), "^The chosen relations have no estimate to plot$")
  six <- do.call(rbind, lapply(1:6, function(i) transform(d[seq_len(if (i == 6) 4 else 3), ], relation = paste0("r", i))))
  many <- plot(suppressWarnings(qtp(six, commitment = "provided", tau = .05)), type = "benchmark")
  expect_identical(sub("\n.*", "", levels(many$data$panel)), c("r6", "r1", "r2", "r3"))
  expect_identical(many$labels$subtitle, "4 of 6 relations with scored estimates")
  fit$rows$crps <- NA_real_
  expect_error(plot(fit, type = "benchmark"), "^No included row has a 'crps' score to plot$")
})
