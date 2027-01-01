# Input checks, messages and rare paths of qtp_samples(), qtp_reviews(), the
# methods of a review fit, their plain words and qtp_simulate_reviews(). The samples of a fit have
# one sampling SE, so that the expected values have closed forms.

# Relation x: s1 to s3 are pooled by R1, s4 to s6 are published after it.
x_samples <- function(...) {
  d <- data.frame(sample_id = paste0("s", 1:6), relation = "x",
                  year = c(2000, 2001, 2002, 2006, 2007, 2008),
                  estimate = c(.30, .20, .25, .30, .35, .28), se = .1,
                  pooled_in = rep(c("R1", ""), each = 3))
  new <- list(...)
  d[names(new)] <- new
  d
}

x_review <- function(...) {
  d <- data.frame(review_id = "R1", relation = "x", year = 2004, cutoff_year = 2003,
                  estimate = .25, se = .06, tau = .05, k = 3)
  new <- list(...)
  d[names(new)] <- new
  d
}

quiet_fit <- function(...) suppressWarnings(qtp_reviews(...))

# The whole text of the error, to compare it exactly.
error_text <- function(expr) {
  tryCatch({
    expr
    "no error"
  }, error = conditionMessage)
}

# CRPS of the forecast N(mean, sd^2) for the value y (Gneiting & Raftery, 2007)
normal_crps <- function(y, mean, sd) {
  z <- (y - mean) / sd
  sd * (z * (2 * pnorm(z) - 1) + 2 * dnorm(z) - 1 / sqrt(pi))
}

# ---- qtp_samples() ----

test_that("a samples sheet that is no usable data frame stops", {
  expect_identical(error_text(qtp_samples(as.list(x_samples()))), "data must be a data frame")
  text <- "Supply a nonempty data frame of samples with unique column names"
  expect_identical(error_text(qtp_samples(x_samples()[0, ])), text)
  expect_identical(error_text(qtp_samples(cbind(x_samples(), se = .2))), text)
  text <- "moderators must be a character vector of distinct column names"
  d <- x_samples(method = "old")
  expect_identical(error_text(qtp_samples(d, moderators = 7)), text)
  expect_identical(error_text(qtp_samples(d, moderators = c("method", "method"))), text)
  expect_identical(error_text(qtp_samples(d, moderators = c("method", NA))), text)
})

test_that("errors in a samples sheet name the field and the user's own column", {
  expect_identical(error_text(qtp_samples(x_samples(relation = c("x", NA, "x", " ", "x", "x")))),
                   "relation is missing in rows 2, 4")
  own <- function(...) {
    d <- x_samples(...)
    names(d)[1:5] <- c("id", "rel", "yr", "z", "z_se")
    qtp_samples(d, relation = "rel", year = "yr", effect = "z", se = "z_se", sample = "id")
  }
  expect_identical(own()$estimate, x_samples()$estimate)
  expect_identical(error_text(own(relation = c(NA, rep("x", 5)))),
                   "relation (column 'rel') is missing in row 1")
  expect_identical(error_text(own(sample_id = c("s1", " ", "s3", "s4", "s5", "s6"))),
                   "sample_id (column 'id') is missing in row 2")
  expect_identical(error_text(own(estimate = c(".3", ".2", "n.s.", ".3", ".35", ".28"))),
                   "estimate (column 'z') has a non-numeric value at row 3")
  expect_identical(error_text(own(se = c("?", rep(".1", 5)))),
                   "se (column 'z_se') has a non-numeric value at row 1")
  expect_identical(error_text(own(year = c(rep("2001", 5), "in press"))),
                   "year (column 'yr') has a non-numeric value at row 6")
})

test_that("at most five inconsistent samples are listed, with the number of the others", {
  d <- data.frame(sample_id = rep(paste0("c", 1:7), each = 2), relation = "x",
                  year = rep(c(2001, 2002), 7), estimate = .3, se = .1)
  lines <- strsplit(error_text(qtp_samples(d)), "\n", fixed = TRUE)[[1]]
  expect_identical(lines, c(
    sprintf("Sample 'c%d' (relation x; rows %d, %d) has different years: 2001, 2002",
            1:5, 2 * 1:5 - 1, 2 * 1:5),
    "... and 2 more sample(s)",
    "Give every row of a sample the year of the sample's first report."))
  # Exactly five: all are listed and none is counted
  lines <- strsplit(error_text(qtp_samples(d[1:10, ])), "\n", fixed = TRUE)[[1]]
  expect_length(lines, 6L)
  expect_false(any(grepl("more sample", lines)))
})

test_that("a blank paper cell that links a sample to another paper is reported", {
  # Samples and papers numbered from 1: sample 5 has a blank paper cell, and 5
  # is the paper of sample 1, a member of R1.
  d <- x_samples(sample_id = 1:6, paper_id = c(5, 11, 12, 13, NA, 14))
  text <- paste0("1 sample(s) have a blank paper cell and a sample_id that is the paper_id of other ",
                 "samples, so they count as one paper with them; if they are separate papers, fill in ",
                 "the paper_id of: '5' (x; same paper as '1')")
  expect_warning(tab <- qtp_samples(d), text, fixed = TRUE)
  expect_identical(attr(tab, "issues"), text)
  fit <- quiet_fit(d, x_review(), tau = .05)
  expect_identical(fit$issues[1], text)
  expect_identical(fit$rows$status[5], "same_paper")
  # The remedy: sample 5 is scored again.
  d$paper_id[5] <- 20
  fixed <- quiet_fit(d, x_review(), tau = .05)
  expect_identical(fixed$rows$status[5], "after_review")
  expect_false(any(grepl("blank paper cell", fixed$issues)))
  # A cell that was blanked in the table is reported as well.
  tab$paper_id[5] <- ""
  attr(tab, "issues") <- NULL
  expect_identical(quiet_fit(tab, x_review(), tau = .05)$issues[1], text)
  # The same sample in two relations is linked to itself only.
  d <- rbind(x_samples(paper_id = paste0("s", 1:6)), x_samples(relation = "y", paper_id = NA))
  expect_identical(attr(qtp_samples(d), "issues"), character())
  # Several samples share the paper: three are named.
  d <- x_samples(paper_id = c(rep("s6", 4), "p5", " "))
  expect_match(attr(suppressWarnings(qtp_samples(d)), "issues"),
               "of: 's6' (x; same paper as 's1', 's2', 's3' and 1 more)", fixed = TRUE)
})

# ---- A table made by qtp_samples() as input of qtp_reviews() ----

test_that("a qtp_samples table that was changed by hand is checked", {
  tab <- qtp_samples(x_samples(method = "old"), moderators = "method")
  cut <- tab
  cut$effects <- cut$usable <- NULL
  expect_identical(error_text(qtp_reviews(cut, x_review())),
                   paste("samples lacks column(s) effects, usable of a qtp_samples table;",
                         "recreate it with qtp_samples()"))
  text <- "moderators must be a character vector of distinct column names"
  for (bad in list(1, c("method", "method"), NA_character_))
    expect_identical(error_text(qtp_reviews(tab, x_review(), moderators = bad)), text)
  text <- "Moderator column(s) not found in samples: 'design', 'lab'"
  absent <- c("method", "design", "lab")
  expect_identical(error_text(qtp_reviews(tab, x_review(), moderators = absent)), text)
  expect_identical(error_text(qtp_reviews(rbind(tab, tab[c(1, 3), ]), x_review())),
                   paste("samples has several rows for one sample and relation: 's1' (rows 1, 7),",
                         "'s3' (rows 3, 8); recreate it with qtp_samples()"))
  # The same sample_id in two relations is no duplicate.
  both <- rbind(tab, transform(tab, relation = "y"))
  expect_identical(nrow(quiet_fit(both, x_review(), tau = .05)$samples), 12L)
})

test_that("a qtp_samples table with cells that were changed is checked like a sheet", {
  stops <- function(column, row, value, text) {
    tab <- qtp_samples(x_samples(metric = "fisher_z"))
    tab[[column]][row] <- value
    expect_identical(error_text(qtp_reviews(tab, x_review(), tau = .05)), text)
  }
  again <- "; recreate it with qtp_samples()"
  stops("year", 5, NA, paste0("samples needs a whole year in every row: 's5' (row 5)", again))
  stops("year", 1:2, 2000.5,
        paste0("samples needs a whole year in every row: 's1' (row 1), 's2' (row 2)", again))
  for (value in c(0, -.1))
    stops("se", 5, value, paste0("samples has an se that is not positive (use NA if the SE is ",
                                 "unknown): 's5' (row 5)", again))
  stops("estimate", 5, "n.s.", "samples: column 'estimate' has a non-numeric value at row 5")
  stops("sample_id", 3, " ", paste0("samples has a blank sample_id: row 3", again))
  stops("relation", 2:3, NA, paste0("samples has a blank relation: rows 2, 3", again))
  # Two tables on different scales, bound together
  stops("metric", 5:6, "r", paste("Relation 'x' mixes effect metrics: 'fisher_z' (rows 1, 2, 3, 4),",
                                  "'r' (rows 5, 6). Put every sample of a relation on one analysis",
                                  "scale (for correlations, Fisher z; see qtp_fisher_z())."))
  # Numbers that became text are read as numbers, and a blank SE is no error.
  tab <- qtp_samples(x_samples())
  text <- tab
  text$estimate <- as.character(text$estimate)
  text$se[6] <- tab$se[6] <- NA
  expect_identical(quiet_fit(text, x_review(), tau = .05), quiet_fit(tab, x_review(), tau = .05))
})

test_that("pooled_in may be filled in after qtp_samples()", {
  sheet <- quiet_fit(x_samples(), x_review(), tau = .05)
  tab <- qtp_samples(x_samples()[names(x_samples()) != "pooled_in"])
  expect_false(attr(tab, "has_pooled_in"))
  expect_error(qtp_reviews(tab, x_review()), "^No membership information: ")
  tab$pooled_in[1:3] <- "R1"
  fit <- quiet_fit(tab, x_review(), tau = .05)
  expect_identical(fit$rows, sheet$rows)
  expect_identical(fit$membership, sheet$membership)
  expect_true(attr(fit$samples, "has_pooled_in"))
  # A factor column without a blank level, and other factors
  tab$pooled_in <- factor(rep(c("R1", NA), each = 3))
  tab$relation <- factor(tab$relation)
  tab$paper_id <- factor(tab$paper_id)
  tab$year <- factor(tab$year)
  expect_no_warning(prepared <- review_samples(tab, NULL, NULL, .8))
  expect_identical(prepared$samples$pooled_in, rep(c("R1", ""), each = 3))
  expect_identical(quiet_fit(tab, x_review(), tau = .05)$rows, sheet$rows)
  # Blanks and separators alone are no review IDs.
  tab$pooled_in <- c(" ", ";", NA, "", "", "")
  expect_error(qtp_reviews(tab, x_review()), "^No membership information: ")
  # Two tables bound together, the first made without the column
  parts <- list(qtp_samples(x_samples()[4:6, names(x_samples()) != "pooled_in"]),
                qtp_samples(x_samples()[1:3, ]))
  for (order in list(1:2, 2:1))
    expect_identical(quiet_fit(do.call(rbind, parts[order]), x_review(), tau = .05)$rows, sheet$rows)
})

test_that("a qtp_samples table without its attributes gives the fit of the sheet", {
  sheet <- quiet_fit(x_samples(), x_review(), tau = .05)
  # Selecting columns keeps the class but drops the attributes.
  tab <- qtp_samples(x_samples(lab = "A"), moderators = "lab")
  bare <- tab[names(tab) != "lab"]
  expect_s3_class(bare, "qtp_samples")
  expect_null(attr(bare, "has_pooled_in"))
  fit <- quiet_fit(bare, x_review(), tau = .05, effect_cor = .5)
  expect_null(fit$moderators)
  expect_identical(fit$rows, sheet$rows)
  expect_identical(fit$membership, sheet$membership)
  expect_identical(fit$issues, sheet$issues)
  # The argument is the only record left of effect_cor.
  expect_identical(fit$effect_cor, .5)
  expect_identical(quiet_fit(tab, x_review(), tau = .05, effect_cor = .5)$effect_cor, .8)
  # Without any review ID, missing membership is not taken for none.
  no_ids <- qtp_samples(x_samples()[names(x_samples()) != "pooled_in"])
  no_ids <- no_ids[names(no_ids)]
  expect_error(qtp_reviews(no_ids, x_review()), "^No membership information: ")
  none <- quiet_fit(no_ids, x_review(), membership = FALSE, tau = .05)
  expect_identical(none$reviews$members_in_data, 0L)
})

# ---- The reviews sheet ----

test_that("a reviews sheet with unusable cells stops with the column and the review", {
  text <- paste("reviews must be a nonempty data frame with unique column names (see",
                "qtp_template(type = \"reviews\"))")
  for (bad in list(x_review()[0, ], as.list(x_review()), cbind(x_review(), se = .1)))
    expect_identical(error_text(qtp_reviews(x_samples(), bad)), text)
  # R1 and R2, with one column replaced
  stops <- function(..., text) {
    two <- rbind(x_review(), x_review(review_id = "R2", year = 2007, cutoff_year = 2006))
    new <- list(...)
    two[names(new)] <- new
    expect_identical(error_text(qtp_reviews(x_samples(), two)), text)
  }
  stops(review_id = c("", NA), text = "review_id is missing in reviews rows 1, 2")
  stops(relation = c("x", " "), text = "relation is missing in reviews row 2")
  stops(estimate = c(".25", "0,25"), text = "estimate in reviews must be a number: 'R2' (row 2)")
  stops(se = factor(c("small", ".06")), text = "se in reviews must be a number: 'R1' (row 1)")
  stops(year = as.Date(c("2004-01-01", "2007-01-01")), text = "year in reviews must be numeric")
  stops(tau = c(TRUE, NA), text = "tau in reviews must be numeric")
  stops(k = c(3, Inf), text = "k in reviews must be finite: 'R2' (row 2)")
  stops(estimate = c(-Inf, Inf),
        text = "estimate in reviews must be finite: 'R1' (row 1), 'R2' (row 2)")
  stops(corrected = c("no", "partly"),
        text = "corrected must be TRUE, FALSE or blank: 'R2' (row 2)")
})

test_that("numbers of the reviews sheet may be text or factors", {
  two <- rbind(x_review(), x_review(review_id = "R2", year = 2007, cutoff_year = NA, k = NA))
  text <- two
  text$year <- c(" 2004 ", "2007")
  text$cutoff_year <- c("2003", "")
  text$estimate <- factor(c("2.5e-1", ".25"))
  text$se <- factor(c(".06", ".06"))
  text$k <- c("3", " ")
  expect_identical(quiet_fit(x_samples(), text, tau = .05), quiet_fit(x_samples(), two, tau = .05))
})

test_that("the corrected column reads the usual words for yes, no and blank", {
  two <- rbind(x_review(), x_review(review_id = "R2", year = 2007, cutoff_year = 2006))
  for (words in list(c("Yes", "no"), c(1, 0), c("T", ""), factor(c("y", "N")), c(TRUE, NA))) {
    two$corrected <- words
    fit <- quiet_fit(x_samples(), two, tau = .05)
    expect_identical(fit$reviews$corrected, c(TRUE, FALSE))
    expect_match(fit$issues, "^1 review\\(s\\) report artifact-corrected estimates .*: 'R1'$",
                 all = FALSE)
  }
})

test_that("a column whose name starts with 'corrected' is not read as the flag", {
  plain <- quiet_fit(x_samples(), x_review(), tau = .05)
  for (extra in list(corrected_rho = .4, corrected_n = 1, corrected_estimate = "yes")) {
    rv <- x_review(corrected_value = extra)
    fit <- quiet_fit(x_samples(), rv, tau = .05)
    expect_identical(fit$reviews$corrected, FALSE)
    expect_identical(fit$reviews$corrected_value, extra)
    expect_identical(fit$issues, plain$issues)
  }
  both <- quiet_fit(x_samples(), x_review(corrected = "yes", corrected_rho = .4), tau = .05)
  expect_identical(both$reviews$corrected, TRUE)
})

test_that("fit$reviews has the computed values and names the user's columns it replaced", {
  plain <- quiet_fit(x_samples(), x_review(), tau = .05)
  # The columns that the fit adds to the sheet are the ones that can clash.
  template <- names(qtp_template(type = "reviews"))
  expect_setequal(setdiff(names(plain$reviews), template), review_fit_columns)
  rv <- x_review(included = "yes", scored = 99, search = "PsycINFO")
  fit <- quiet_fit(x_samples(), rv, tau = .05)
  expect_identical(anyDuplicated(names(fit$reviews)), 0L)
  expect_identical(fit$reviews$search, "PsycINFO")
  expect_identical(fit$reviews[names(plain$reviews)], plain$reviews)
  text <- paste0("2 column(s) of reviews have the name of a column that qtp_reviews() computes, so ",
                 "fit$reviews holds the computed values and not yours; rename them to keep them: ",
                 "'included', 'scored'")
  expect_identical(fit$issues, c(text, plain$issues))
  # cutoff_supplied is computed too.
  own <- quiet_fit(x_samples(), x_review(cutoff_supplied = "no"), tau = .05)
  expect_true(own$reviews$cutoff_supplied)
  expect_match(own$issues, "^1 column\\(s\\) of reviews .*: 'cutoff_supplied'$", all = FALSE)
})

test_that("fit$reviews can be edited and passed back", {
  # R2 has a blank cutoff year and tau, and T1 a blank se.
  rv <- rbind(cbind(x_review(), kind = "review"),
              cbind(x_review(review_id = "R2", year = 2007, cutoff_year = NA, tau = NA, k = NA),
                    kind = "review"),
              cbind(x_review(review_id = "T1", se = NA, tau = NA, k = NA), kind = "theory"))
  rv$note <- c("a", "b", "c")
  s <- x_samples(pooled_in = c("R1;R2", "R1", "R1;R2", "R2", "", ""))
  fit <- quiet_fit(s, rv, tau = .05)
  expect_identical(quiet_fit(s, fit$reviews, tau = .05), fit)
  # Also after a round trip through a file, where blanks and logicals are text
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  utils::write.csv(fit$reviews, path, row.names = FALSE, na = "")
  from_file <- quiet_fit(s, utils::read.csv(path, colClasses = "character"), tau = .05)
  expect_equal(from_file$reviews, fit$reviews)
  expect_identical(from_file$issues, fit$issues)
  # Edited values count, and the diagnostics and issues follow them.
  edited <- fit$reviews
  edited$tau[edited$review_id == "R1"] <- NA
  edited$se[edited$review_id == "R1"] <- .04
  clean <- rv
  clean$tau[1] <- NA
  clean$se[1] <- .04
  again <- quiet_fit(s, edited, tau = .05)
  expect_identical(again, quiet_fit(s, clean, tau = .05))
  d <- qtp_diagnostics(again)
  expect_identical(d$tau_star_source[d$review_id == "R1"],
                   "0 (SE below the members' fixed-effect SE)")
  # A cutoff year that the user enters there counts as supplied.
  edited$cutoff_year[edited$review_id == "R2"] <- 2005
  own <- quiet_fit(s, edited, tau = .05)$reviews
  expect_true(all(own$cutoff_supplied[own$kind == "review"]))
})

# ---- Membership ----

test_that("membership = FALSE overrides pooled_in and reports the ignored entries", {
  fit <- quiet_fit(x_samples(), x_review(), membership = FALSE, tau = .05)
  expect_identical(fit$issues[1],
                   paste("membership = FALSE declares that no sample was pooled, so the pooled_in",
                         "entries of 3 sample(s) were ignored"))
  expect_identical(fit$rows$status, rep(c("missed", "after_review"), each = 3))
  expect_identical(nrow(fit$membership), 0L)
  expect_identical(fit$reviews$members_in_data, 0L)
  # The same as a sheet that never had the column, without that issue
  without <- quiet_fit(x_samples()[names(x_samples()) != "pooled_in"], x_review(),
                       membership = FALSE, tau = .05)
  expect_identical(fit$rows, without$rows)
  expect_false(any(grepl("ignored", without$issues)))
  # The advice on unrecorded members works: pooled_in alone would be ignored.
  hint <- paste0("R1: 0 of 3 members in the data (earlier unpooled samples s1, s2, s3: if R1 pooled ",
                 "them, leave out membership = FALSE and add R1 to their pooled_in or to membership)")
  expect_match(fit$issues, hint, fixed = TRUE, all = FALSE)
  expect_match(without$issues, hint, fixed = TRUE, all = FALSE)
  expect_false(any(grepl("leave out", quiet_fit(x_samples(pooled_in = c("R1", rep("", 5))), x_review(),
                                                 tau = .05)$issues)))
})

test_that("listed members without an estimate or SE are named", {
  s <- x_samples(se = c(.1, NA, .1, .1, .1, .1), estimate = c(NA, .2, .25, .3, .35, .28))
  fit <- quiet_fit(s, x_review(), tau = .05)
  expect_identical(c(fit$reviews$n_pooled, fit$reviews$members_in_data), c(3L, 1L))
  expect_identical(fit$issues[1:2], c(
    paste("2 listed member(s) have no estimate or SE in samples, so their reviews are computed",
          "without them: 's1' (R1), 's2' (R1)"),
    paste0("Partial coverage (the members in the data stand in for all k samples a review pooled): ",
           "R1: 1 of 3 members in the data with an estimate and SE")))
  blank_k <- quiet_fit(s, x_review(k = NA), tau = .05)$issues
  expect_match(blank_k, paste("R1: k is blank, so the number of its members in the data was used, 3",
                              "(1 of them with an estimate and SE)"), fixed = TRUE, all = FALSE)
  # All 3 members are listed, so the other earlier sample is no candidate for a
  # member that was not recorded. With k = 4 it is one.
  four <- x_samples(se = c(.1, NA, .1, .1, .1, .1), year = c(2000, 2001, 2002, 2002, 2007, 2008))
  for (k in 3:4) {
    fit <- quiet_fit(four, x_review(k = k), tau = .05)
    expect_match(fit$issues, sprintf("R1: 2 of %d members in the data with an estimate and SE", k),
                 fixed = TRUE, all = FALSE)
    expect_identical(any(grepl("(earlier unpooled samples s4: ", fit$issues, fixed = TRUE)), k == 4)
    expect_identical(qtp_diagnostics(fit)$candidate_unrecorded, if (k == 4) "s4" else "")
  }
  # k equals the number of usable members: no coverage to report, but the blanks are.
  issues <- quiet_fit(s, x_review(k = 1), tau = .05)$issues
  expect_match(issues, "^2 listed member", all = FALSE)
  expect_false(any(grepl("Partial coverage", issues)))
  # Members are recorded, so "no members in the data" would be wrong.
  s$se[1:3] <- NA
  issues <- quiet_fit(s, x_review(), tau = .05)$issues
  expect_match(issues, paste0("^1 review\\(s\\) have only members without an estimate or SE: they ",
                              "cannot be recomputed, .*: 'R1'$"), all = FALSE)
  expect_false(any(grepl("have no members in the data", issues)))
  # Complete members: nothing of this
  expect_false(any(grepl("estimate or SE", quiet_fit(x_samples(), x_review(), tau = .05)$issues)))
})

test_that("a membership sheet with incomplete rows stops", {
  two <- rbind(x_review(), x_review(review_id = "R2", year = 2007, cutoff_year = 2006))
  stops <- function(..., text) {
    expect_identical(error_text(qtp_reviews(x_samples(), two, data.frame(...))), text)
  }
  text <- paste("membership needs a review_id column and a sample_id or paper_id column. See",
                "qtp_template(type = \"membership\") for the expected layout.")
  stops(review = "R1", sample_id = "s1", text = text)
  stops(review_id = "R1", sample = "s1", text = text)
  stops(review_id = c("R1", " ", NA), sample_id = "s1",
        text = "review_id is missing in membership rows 2, 3")
  stops(review_id = c("R1", "R2"), sample_id = c("s1", NA), paper_id = c(NA, ""),
        text = "Each membership row needs a sample_id or a paper_id: 'R2' (row 2)")
  stops(review_id = c("R1", "R2"), sample_id = c("s1", NA), paper_id = c("s1", "s2"),
        text = paste("Each membership row names either one sample (sample_id) or every sample of",
                     "one paper (paper_id), not both: 'R1' (row 1)"))
})

test_that("membership rows for a review without a row in reviews are reported and ignored", {
  two <- rbind(x_review(), x_review(review_id = "R2", year = 2007, cutoff_year = 2006))
  m <- data.frame(review_id = c("R9", "r1", "R1", "R2", "R9"), relation = c(NA, NA, "y", "x", "x"),
                  sample_id = c("s1", "s1", "s2", "s4", "s2"))
  fit <- quiet_fit(x_samples(pooled_in = c("R1", "R1", "R1", "", "", "")), two, m, tau = .05)
  expect_identical(fit$issues[1], paste0(
    "3 review ID(s) in pooled_in or membership have no row in reviews for that relation and were ",
    "ignored: 'R9' (membership row 1, membership row 5), 'r1' (membership row 2; did you mean ",
    "'R1'?), 'R1' for relation y (membership row 3)"))
  expect_identical(fit$membership[c("review_id", "sample_id", "via")],
                   data.frame(review_id = c("R1", "R1", "R1", "R2"),
                              sample_id = c("s1", "s2", "s3", "s4"),
                              via = c(rep("pooled_in", 3), "membership")))
})

# ---- Commitments ----

test_that("a back-solved tau above 1 has its closed form", {
  # Members with one SE s: m / (k m / (s^2 + t^2)) = SE^2 gives
  # t = sqrt(k SE^2 - s^2). Effects in raw units: s = 10, SE = 8.
  s <- x_samples(estimate = 100 * x_samples()$estimate, se = 10)
  for (k in c(3, 5)) {
    fit <- quiet_fit(s, x_review(estimate = 25, se = 8, tau = NA, k = k), tau = 5)
    expect_identical(fit$reviews$tau_star_source, "back-solved")
    expect_equal(fit$reviews$tau_star, sqrt(k * 8^2 - 10^2), tolerance = 1e-9)
    # h = 1 / k for equal weights; u^2 = SE^2 - tau*^2 h + tau^2 h
    expect_equal(fit$reviews$h_published, 1 / k)
    expect_equal(unique(fit$rows$commitment_sd), sqrt(8^2 - (k * 8^2 - 10^2) / k + 5^2 / k),
                 tolerance = 1e-9)
  }
})

test_that("a back-solved tau does not depend on the units of the effects", {
  s <- x_samples(se = c(.10, .12, .08, .1, .1, .1))
  scaled <- function(u, ...) {
    s[c("estimate", "se")] <- s[c("estimate", "se")] * u
    quiet_fit(s, x_review(estimate = .25 * u, se = .09 * u, tau = NA, ...), tau = .05 * u)
  }
  # The definition: a random-effects pool of the members has the published SE.
  tau <- scaled(1)$reviews$tau_star
  expect_equal(1 / sum(1 / (s$se[1:3]^2 + tau^2)), .09^2, tolerance = 1e-12)
  unit <- scaled(1)$rows
  for (u in 10^c(-20, -10, -6, 9, 20)) {
    fit <- scaled(u)
    expect_identical(fit$reviews$tau_star_source, "back-solved")
    expect_equal(fit$reviews$tau_star / u, tau, tolerance = 1e-10)
    expect_equal(fit$rows$commitment_sd / u, unit$commitment_sd, tolerance = 1e-10)
    expect_equal(fit$rows$z, unit$z, tolerance = 1e-10)
  }
  # Members with negligible SEs: tau = sqrt(k) * SE, the upper bound
  s$se[1:3] <- 1e-9
  expect_equal(scaled(1)$reviews$tau_star, sqrt(3) * .09, tolerance = 1e-10)
  expect_equal(scaled(1, k = 50)$reviews$tau_star, sqrt(50) * .09, tolerance = 1e-10)
})

test_that("a blank k counts the listed members that lack an estimate or SE", {
  # A review of K samples with SE s has SE^2 = (s^2 + tau^2) / K. Here K = 10,
  # s = .1 and tau = .2, and the sheet has the SE of 6 of the 10 samples.
  s <- data.frame(sample_id = paste0("s", 1:12), relation = "x", year = c(rep(2000, 10), 2006, 2007),
                  estimate = .3, se = c(rep(.1, 6), rep(NA, 4), .1, .1), pooled_in = c(rep("R1", 10), "", ""))
  review <- function(k) x_review(estimate = .3, se = sqrt((.1^2 + .2^2) / 10), tau = NA, k = k)
  blank <- quiet_fit(s, review(NA), tau = .05)
  given <- quiet_fit(s, review(10), tau = .05)
  expect_identical(blank$reviews$k_used, 10L)
  expect_equal(blank$reviews$tau_star, .2, tolerance = 1e-8)
  expect_equal(blank$rows$commitment_sd, given$rows$commitment_sd)
  # Without a usable member nothing stands in for the others: k stays unknown,
  # and the published SE and tau are taken as they are.
  none <- transform(s, se = c(rep(NA, 10), .1, .1))
  alone <- quiet_fit(none, x_review(estimate = .3, se = .03, tau = .15, k = NA), tau = .15)
  expect_true(is.na(alone$reviews$k_used))
  expect_equal(unique(alone$rows$commitment_sd), .03)
  # With the 6 usable members as k, tau* would be too small: sqrt(6 * SE^2 - s^2).
  expect_equal(quiet_fit(s, review(6), tau = .05)$reviews$tau_star, sqrt(6 * .005 - .01), tolerance = 1e-8)
})

test_that("the back-solved tau of the bundled reviews gives their published SEs", {
  read <- function(name) utils::read.csv(system.file("extdata", name, package = "qtpR"))
  rv <- read("itt-reviews.csv")
  rv$tau <- NA
  fit <- quiet_fit(read("itt-samples.csv"), rv, read("itt-membership.csv"))
  d <- fit$reviews
  expect_true(all(d$tau_star_source == "back-solved"))
  for (i in seq_len(nrow(d))) {
    l <- fit$linear[[d$relation[i]]]
    m <- l$reviews[[d$review_id[i]]]$members
    expect_equal(sqrt(length(m) / (d$k_used[i] * sum(1 / (l$se[m]^2 + d$tau_star[i]^2)))), d$se[i],
                 tolerance = 1e-10)
  }
  # As computed by version 0.2.0
  expect_equal(d$tau_star, c(0.11334083285, 0.43624418550, 0.09760433598, 0.14908803816,
                             0.16709495887, 0.06891784050), tolerance = 1e-10)
})

test_that("numbers read from a sheet are known to half a unit in their last decimal place", {
  floating <- sqrt(.Machine$double.eps)
  half_unit <- function(x) rounding_error(x) - floating * x
  expect_equal(half_unit(.052), .0005)
  expect_equal(half_unit(.05), .005)
  expect_equal(half_unit(5.2e-12), 5e-14)
  expect_equal(half_unit(8.25), .005)
  # Zeros before the decimal point are printed.
  expect_equal(half_unit(1200), .5)
  # An SE with all its digits: floating-point error only
  expect_equal(rounding_error(sqrt(1 / 3)), floating * sqrt(1 / 3), tolerance = 1e-6)
  expect_equal(rounding_error(12345678.123456789), floating * 12345678.123456789, tolerance = 1e-6)
})

test_that("an SE equal to the fixed-effect SE of the members is not called smaller", {
  # Unequal SEs, so that the fixed-effect SE has many digits: .0554106...
  s <- x_samples(se = c(.10, .12, .08, .1, .1, .1))
  fixed <- sqrt(1 / sum(1 / s$se[1:3]^2))
  small <- function(se, ...) {
    fit <- quiet_fit(s, x_review(se = se, tau = NA, ...), tau = .05)
    if (any(grepl("SE smaller", fit$issues))) {
      expect_identical(fit$reviews$tau_star, 0)
      expect_identical(fit$reviews$tau_star_source, "0 (SE below the members' fixed-effect SE)")
      return(TRUE)
    }
    expect_identical(fit$reviews$tau_star_source, "back-solved")
    FALSE
  }
  # Exact, with 15 digits as in a file, and up to floating-point error
  for (se in c(fixed, signif(fixed, 15), fixed * (1 - 1e-12))) expect_false(small(se))
  # Rounded down to 4 decimals or 3: .055 stands for .0545 to .0555.
  expect_identical(c(round(fixed, 4), round(fixed, 3)), c(.0554, .055))
  expect_false(small(.0554))
  expect_false(small(.055))
  expect_false(small(.06))
  # .0553 stands for .05525 to .05535, and .055405 for .0554045 to .0554055.
  expect_true(small(.0553))
  expect_true(small(.055405))
  # Members extrapolated to k = 12 samples: half the SE
  expect_false(small(fixed / 2, k = 12))
  expect_true(small(fixed / 2 * .999, k = 12))
  # An SE of 0 is always smaller.
  expect_true(small(0))
  # Above the fixed-effect SE by floating-point error only: still tau* = 0, not
  # the 1.3e-07 that solves the equation
  for (se in c(fixed, fixed * (1 + 1e-12))) expect_identical(backsolve_tau(se, s$se[1:3], 3), 0)
  # The digits do not depend on the decimal mark that R prints.
  old <- options(OutDec = ",")
  on.exit(options(old))
  expect_false(small(.0554))
  expect_true(small(.0553))
  options(old)
  fit <- quiet_fit(s, x_review(se = fixed, tau = NA), tau = .05)
  expect_identical(fit$reviews$tau_star, 0)
  expect_match(fit$issues, "^tau was back-solved .*: 'R1' \\(0.0000\\)$", all = FALSE)
  # The issue gives both SEs.
  fit <- quiet_fit(s, x_review(se = .04, tau = NA), tau = .05)
  expect_match(fit$issues, paste0(
    "1 review(s) report an SE smaller than the fixed-effect SE of their members in the data, so ",
    "tau* = 0 was used; check the scale and the membership, unless rounding explains the ",
    "difference: 'R1' (SE 0.0400, fixed-effect SE 0.0554)"), fixed = TRUE, all = FALSE)
})

test_that("reviews of homogeneous samples raise no issue about their SE", {
  # Exact DerSimonian-Laird pools: an estimated tau of 0 gives the fixed-effect SE.
  zero <- 0L
  for (seed in 1:12) {
    set.seed(seed)
    sim <- qtp_simulate_reviews(tau = .03, years = 2000:2024)
    zero <- zero + sum(sim$reviews$tau == 0)
    dl <- sim$reviews$tau
    sim$reviews$tau <- NA
    fit <- quiet_fit(sim$samples, sim$reviews, tau = .03)
    expect_false(any(grepl("SE smaller", fit$issues)))
    expect_equal(fit$reviews$tau_star, dl, tolerance = 1e-6)
    expect_identical(fit$reviews$tau_star == 0, dl == 0)
  }
  expect_gt(zero, 0L)
})

test_that("issues show values in very small units and values that differ in later digits", {
  issue <- function(u, estimate, ...) {
    s <- x_samples(estimate = x_samples()$estimate * u, se = .1 * u)
    fit <- quiet_fit(s, x_review(estimate = estimate, se = .06 * u, tau = NA, ...), tau = .05 * u)
    grep("back-solved|published SEs", fit$issues, value = TRUE)
  }
  # tau* = sqrt(3 * .06^2 - .1^2) = .0283; the members pool to .25
  text <- issue(1, .5)
  expect_match(text[1], "'R1' (0.0283)", fixed = TRUE)
  expect_match(text[2], "'R1' (published 0.500, recomputed 0.250)", fixed = TRUE)
  text <- issue(1e-10, .5e-10)
  expect_match(text[1], "'R1' (2.8e-12)", fixed = TRUE)
  expect_match(text[2], "'R1' (published 5e-11, recomputed 2.5e-11)", fixed = TRUE)
  # A constant known to 8 digits
  s <- x_samples(estimate = 938.27208 + c(1, 2, 3, 1, 2, 3) * 1e-6, se = 1e-6)
  fit <- quiet_fit(s, x_review(estimate = 938.272089, se = 1e-6, tau = 0), tau = 0)
  expect_match(fit$issues, "(published 938.272089, recomputed 938.272082)", fixed = TRUE, all = FALSE)
})

test_that("a review with model = 'other' forecasts with its SE as stated", {
  # tau = .1 for the samples, .05 stated by the review, which pooled 4
  fit <- quiet_fit(x_samples(), x_review(model = "other", k = 4, se = .08), tau = .1, paper_cor = 0)
  expect_identical(fit$reviews$tau_star_source, "as stated (model other)")
  expect_identical(fit$reviews$tau_star, NA_real_)
  expect_identical(fit$rows$commitment_sd, rep(.08, 6))
  expect_equal(fit$rows$pred_sd, rep(sqrt(.1^2 + .08^2 + .1^2), 6))
  expect_match(fit$issues, "^1 review\\(s\\) with model = 'other' use their SE as stated: 'R1'$",
               all = FALSE)
  # A random-effects review swaps its tau for that of the samples, with h = 1/4.
  random <- quiet_fit(x_samples(), x_review(k = 4, se = .08), tau = .1, paper_cor = 0)
  expect_equal(random$rows$commitment_sd, rep(sqrt(.08^2 + (.1^2 - .05^2) / 4), 6))
  # The null model gives the 3 members in the data 1/4 each, of 4 samples
  # pooled; the rest of the stated variance belongs to the fourth sample.
  theta <- fit$linear$x$reviews$R1$theta
  expect_equal(theta$weight, rep(1 / 4, 3))
  expect_equal(theta$var, .08^2)
  expect_equal(theta$resid_var, .08^2 - 3 / 4^2 * (.1^2 + .1^2))
  # With SE = .06 the variance of the three quarters, .00375, exceeds SE^2:
  # the weights shrink to what the SE allows and no variance is left over.
  small <- quiet_fit(x_samples(), x_review(model = "other", k = 4), tau = .1, paper_cor = 0)
  theta <- small$linear$x$reviews$R1$theta
  expect_equal(sum(theta$weight^2) * (.1^2 + .1^2), .06^2)
  expect_equal(theta$resid_var, 0)
})

test_that("a random-effects review without tau and members uses its SE as stated", {
  fit <- quiet_fit(x_samples(), x_review(tau = NA), membership = FALSE, tau = .1)
  expect_identical(fit$reviews$tau_star_source, "as stated (no tau, no members)")
  expect_identical(fit$rows$commitment_sd, rep(.06, 6))
  expect_match(fit$issues, paste0("^1 review\\(s\\) have no tau and no members with an estimate and ",
                                  "SE in the data \\(or no k\\), so their SE was used as stated and ",
                                  "may omit heterogeneity: 'R1'$"), all = FALSE)
  # With its tau, h = 1/k also without members.
  known <- quiet_fit(x_samples(), x_review(), membership = FALSE, tau = .1)
  expect_equal(known$rows$commitment_sd, rep(sqrt(.06^2 + (.1^2 - .05^2) / 3), 6))
})

test_that("a theory value without an estimate is kept but never scored", {
  rv <- rbind(cbind(x_review(), kind = "review"),
              cbind(x_review(review_id = "T1", estimate = NA, tau = NA, k = NA), kind = "theory"))
  fit <- quiet_fit(x_samples(), rv, tau = .05)
  t1 <- fit$rows[fit$rows$review_id == "T1", ]
  expect_identical(t1$status, rep(c("retrodiction", "after_review"), each = 3))
  expect_false(any(t1$included))
  expect_true(all(is.na(t1$delta) & is.na(t1$commitment_sd) & is.na(t1$crps)))
  expect_identical(fit$reviews$commitment_status, c("ok", "no_published_estimate"))
  expect_identical(fit$reviews$scored, c(3L, 0L))
  # Only the estimate can be missing: a blank se of a theory row means 0.
  expect_match(fit$issues, "^1 theory row\\(s\\) have no estimate and were not scored: 'T1'$",
               all = FALSE)
  expect_false(any(grepl("published estimate", fit$issues)))
  # A review without a value is reported on its own.
  rv$estimate[1] <- NA
  s <- x_samples(pooled_in = "")
  both <- quiet_fit(s, rbind(rv, cbind(x_review(review_id = "R2"), kind = "review")), tau = .05)
  expect_match(both$issues, "^1 review\\(s\\) have no published estimate or SE.*: 'R1'$", all = FALSE)
  expect_match(both$issues, "^1 theory row\\(s\\) have no estimate .*: 'T1'$", all = FALSE)
  # R1 is scored as without T1.
  alone <- quiet_fit(x_samples(), x_review(), tau = .05)
  expect_identical(fit$rows$crps[fit$rows$review_id == "R1"], alone$rows$crps)
})

# ---- No pair to score ----

test_that("reviews of relations without samples stop with both sets of labels", {
  expect_identical(
    error_text(qtp_reviews(x_samples(), x_review(relation = "att-int"))),
    paste("No review-sample pair can be scored with holdout = 'after_cutoff': no relation of the",
          "reviews has samples in the data (reviews: att-int; samples: x). Check that the relation",
          "labels of the two sheets match."))
})

test_that("a fit without a scorable pair says what is missing, and the remedy works", {
  start <- "No review-sample pair can be scored with holdout = 'after_cutoff'. "
  # No published value
  blank <- x_review(estimate = NA, se = NA)
  text <- error_text(qtp_reviews(x_samples(), blank))
  expect_match(text, paste0(start, "Excluded review-sample pairs: 6 no commitment; reviews: 1 ",
                            "no_published_estimate. To score samples, fill in each review's estimate ",
                            "and se, or use commitment = 'recomputed'"), fixed = TRUE)
  expect_identical(quiet_fit(x_samples(), blank, commitment = "recomputed")$reviews$scored, 3L)
  # Without members nothing can be recomputed, and no holdout scores a pair
  # without a commitment.
  expect_identical(
    error_text(qtp_reviews(x_samples(pooled_in = ""), blank)),
    paste0(start, "Excluded review-sample pairs: 6 no commitment; reviews: 1 no_published_estimate. ",
           "To score samples, fill in each review's estimate and se."))
  # A theory value has no members, whatever the commitment.
  theory <- x_review(review_id = "T1", kind = "theory", estimate = NA)
  for (commitment in c("published", "recomputed"))
    expect_identical(
      error_text(qtp_reviews(x_samples(), theory, commitment = commitment)),
      paste0(start, "Excluded review-sample pairs: 6 no commitment; reviews: 1 ",
             "no_published_estimate. To score samples, fill in the estimate of the theory rows."))
  # A blank review of a relation without samples would not help either.
  other <- rbind(x_review(), x_review(review_id = "R2", relation = "y", estimate = NA))
  expect_no_match(error_text(qtp_reviews(x_samples()[1:3, ], other)), "fill in", fixed = TRUE)

  # Recomputed: R1 has members but no later sample; R2 has no members.
  s <- x_samples()[1:3, ]
  rv <- rbind(x_review(), x_review(review_id = "R2", year = 2001, cutoff_year = 2000, k = 1))
  text <- error_text(qtp_reviews(s, rv, commitment = "recomputed"))
  expect_match(text, paste0(start, "Excluded review-sample pairs: 3 pooled, 3 no commitment; reviews: 1 ",
                            "no_members_in_data. To score samples, record which samples each review ",
                            "pooled (pooled_in or membership =)"), fixed = TRUE)
  s$pooled_in[1] <- "R1;R2"
  fit <- quiet_fit(s, rv, commitment = "recomputed")
  expect_identical(fit$reviews$scored[fit$reviews$review_id == "R2"], 2L)

  # All later samples are published before the review.
  late <- x_review(year = 2010)
  expect_identical(
    error_text(qtp_reviews(x_samples(), late, holdout = "after_review")),
    paste("No review-sample pair can be scored with holdout = 'after_review'. Excluded",
          "review-sample pairs: 3 pooled, 3 after cutoff. To score samples, use holdout =",
          "'after_cutoff' to also score samples published between the cutoff and the review;",
          "holdout = 'none' scores members in-sample (not a test of forecasts)."))
  expect_identical(quiet_fit(x_samples(), late)$reviews$scored, 3L)
  # Without a sample after the cutoff, 'after_cutoff' would not help.
  expect_identical(
    error_text(qtp_reviews(x_samples()[1:3, ], x_review(), holdout = "after_review")),
    paste("No review-sample pair can be scored with holdout = 'after_review'. Excluded",
          "review-sample pairs: 3 pooled. To score samples, holdout = 'none' scores members",
          "in-sample (not a test of forecasts)."))
})

test_that("recomputing without a usable member asks for the members and their SEs", {
  # The members are recorded, but none has an SE.
  s <- x_samples(se = c(NA, NA, NA, .1, .1, .1))
  expect_identical(
    error_text(qtp_reviews(s, x_review(), commitment = "recomputed")),
    paste("commitment = 'recomputed' pools each review's members in the data, but no review has a",
          "usable member among the samples ('R1'). Record which samples each review pooled",
          "(pooled_in or membership =), with their estimate and se, or use commitment =",
          "'published'."))
})

test_that("no other holdout is advised for samples without an estimate or SE", {
  # Every sample is a member and lacks its SE.
  s <- x_samples(se = NA_real_, pooled_in = "R1")
  expect_identical(
    error_text(qtp_reviews(s, x_review())),
    paste("No review-sample pair can be scored with holdout = 'after_cutoff'. Excluded",
          "review-sample pairs: 6 pooled. To score samples, supply estimate and se for the samples."))
  # The only samples before the review lack an SE.
  s <- x_samples(se = c(NA, NA, NA, .1, .1, .1), pooled_in = "", year = 2003 + rep(0:1, each = 3))
  for (holdout in c("after_cutoff", "after_review")) {
    text <- error_text(qtp_reviews(s[1:3, ], x_review(), holdout = holdout))
    expect_no_match(text, "use holdout", fixed = TRUE)
    expect_match(text, "supply estimate and se for the samples.", fixed = TRUE)
  }
  # Recomputed: R1's member is listed but lacks its SE, so its SE is asked for.
  s <- x_samples(pooled_in = c("R1", "R2", "", "", "", ""), se = c(NA, .1, NA, NA, NA, NA))
  rv <- rbind(x_review(), x_review(review_id = "R2"))
  text <- error_text(qtp_reviews(s, rv, commitment = "recomputed"))
  expect_match(text, "supply estimate and se for the samples", fixed = TRUE)
  expect_no_match(text, "record which", fixed = TRUE)
  # Also when every included pair has its SE: R2's member is published after
  # R1, whose only member lacks its SE.
  s <- x_samples(pooled_in = c("R1", "R2", "", "", "", ""), year = c(2000, 2006, rep(2001, 4)),
                 se = c(NA, rep(.1, 5)))[1:2, ]
  rv <- rbind(x_review(), x_review(review_id = "R2", year = 2007, cutoff_year = 2006))
  text <- error_text(qtp_reviews(s, rv, commitment = "recomputed"))
  expect_match(text, "supply estimate and se for the samples.", fixed = TRUE)
  s$se[1] <- .1
  fit <- quiet_fit(s, rv, commitment = "recomputed")
  expect_identical(fit$reviews$scored[fit$reviews$review_id == "R1"], 1L)
})

test_that("later samples without an SE are counted as the reason that nothing is scored", {
  s <- x_samples(se = rep(c(.1, NA), each = 3))
  expect_identical(
    error_text(qtp_reviews(s, x_review())),
    paste("No review-sample pair can be scored with holdout = 'after_cutoff'. Excluded",
          "review-sample pairs: 3 pooled; included pairs lacking an estimate or SE: 3. To score",
          "samples, holdout = 'none' scores members in-sample (not a test of forecasts); supply",
          "estimate and se for the samples."))
  expect_identical(quiet_fit(s, x_review(), holdout = "none")$reviews$scored, 3L)
  expect_identical(
    error_text(qtp_reviews(s[4:6, ], x_review(), membership = FALSE)),
    paste("No review-sample pair can be scored with holdout = 'after_cutoff'. Excluded",
          "review-sample pairs: none; included pairs lacking an estimate or SE: 3. To score",
          "samples, supply estimate and se for the samples."))
})

# ---- Issues and the null model ----

test_that("a relation without usable samples is listed but left out of the null model", {
  y <- x_samples(sample_id = paste0("y", 1:6), relation = "y", se = NA, pooled_in = "")
  rv <- rbind(x_review(), x_review(review_id = "R2", relation = "y"))
  fit <- quiet_fit(rbind(x_samples(), y), rv, tau = .05)
  expect_named(fit$linear, "x")
  expect_identical(fit$linear, quiet_fit(x_samples(), rv[1, ], tau = .05)$linear)
  expect_identical(fit$reviews$commitment_status, c("ok", "no_eligible_samples"))
  expect_identical(fit$reviews$included, c(3L, 3L))
  expect_identical(fit$reviews$scored, c(3L, 0L))
  expect_match(fit$issues, "^3 included row\\(s\\) lack an estimate or SE and have no score$",
               all = FALSE)
  out <- capture.output(print(qtp_progress(fit, draws = 0)))
  expect_match(out, "No sample with a comparable reference: R2", all = FALSE)
})

test_that("a relation that only the samples have is matched to the reviews' spelling", {
  s <- rbind(x_samples(relation = "att_int"), x_samples(relation = "ATT-int", pooled_in = ""),
             x_samples(relation = "other", pooled_in = ""))
  fit <- quiet_fit(s, x_review(relation = "att_int"), tau = .05)
  expect_match(fit$issues, paste0(
    "^2 relation\\(s\\) have samples but no review; their samples were used for tau and the ",
    "references only: 'ATT-int' \\(did you mean 'att_int'\\?\\), 'other'$"), all = FALSE)
  expect_identical(unique(fit$rows$relation), "att_int")
})

test_that("at most five reviews with partial coverage are listed", {
  reviews <- function(n) {
    do.call(rbind, lapply(seq_len(n), function(i) x_review(review_id = paste0("R", i), k = 4)))
  }
  coverage <- function(n) {
    s <- x_samples(pooled_in = rep(c(paste0("R", seq_len(n), collapse = ";"), ""), each = 3))
    grep("^Partial coverage", quiet_fit(s, reviews(n), tau = .05)$issues, value = TRUE)
  }
  listed <- paste0("R", 1:5, ": 3 of 4 members in the data", collapse = "; ")
  start <- "Partial coverage (the members in the data stand in for all k samples a review pooled): "
  expect_identical(coverage(7), paste0(start, listed, "; and 2 more"))
  expect_identical(coverage(5), paste0(start, listed))
})

test_that("a tau taken from other relations is reported, by year for tau = 'prequential'", {
  # Samples of x up to 2002: .1, .5 and .25; with equal SEs the
  # DerSimonian-Laird tau^2 is their variance minus .1^2.
  s <- rbind(x_samples(estimate = c(.10, .50, .25, .30, .35, .28)),
             x_samples(sample_id = paste0("z", 1:6), relation = "z", pooled_in = "")[4:5, ])
  rv <- rbind(x_review(), x_review(review_id = "R2", relation = "z"))
  fit <- quiet_fit(s, rv, tau = "prequential")
  z <- fit$rows[fit$rows$relation == "z", ]
  expect_identical(z$tau_source, rep("other relations", 2))
  expect_equal(z$tau, sqrt(c(var(c(.1, .5, .25)), var(c(.1, .5, .25, .3))) - .1^2))
  expect_match(fit$issues, paste0("^tau was taken from other relations for 2 scored row\\(s\\) whose ",
                                  "relation had fewer than two usable earlier samples$"), all = FALSE)
  # With tau = "relation", one sample of z is too few and "earlier" would be wrong.
  fit <- quiet_fit(s[1:7, ], rv)
  z <- fit$rows[fit$rows$relation == "z", ]
  expect_equal(z$tau, sqrt(var(s$estimate[1:6]) - .1^2))
  expect_match(fit$issues, paste0("^tau was taken from other relations for 1 scored row\\(s\\) whose ",
                                  "relation had fewer than two usable samples$"), all = FALSE)
})

# ---- summary() ----

test_that("the summary gives counts of 0 for a review of a relation without samples", {
  rv <- rbind(x_review(), x_review(review_id = "R0", relation = "y"))
  s <- summary(quiet_fit(x_samples(), rv, tau = .05))
  expect_identical(s$review_id, c("R1", "R0", NA))
  counts <- c("rows", "included", "sources", "accuracy_n", "scored_sources", "skill_n",
              "skill_sources")
  expect_identical(unlist(s[2, counts], use.names = FALSE), rep(0L, 7))
  expect_identical(s$anchor_type, c("published_review", "", "published_review"))
  scores <- c("mean_crps", "mean_z", "coverage_95", "skill_crps", "skill_crps_se",
              "expected_skill_crps")
  expect_true(all(is.na(s[2, scores])))
  # The other lines are those of the fit without R0.
  alone <- summary(quiet_fit(x_samples(), x_review(), tau = .05))
  expect_identical(as.list(s[c(1, 3), c(counts, scores)]), as.list(alone[c(counts, scores)]))
  line <- grep("^ R0 ", capture.output(print(s)), value = TRUE)
  expect_match(line, "^ R0 +y +2004 +2003 +3 +0 +0 +0 +$")
})

test_that("both weightings agree when no row of an edited fit is included", {
  # qtp_reviews() stops without a scored row, so only an edited fit gets here.
  fit <- quiet_fit(x_samples(), x_review(), tau = .05)
  fit$rows$included <- FALSE
  s <- summary(fit, weight = "samples")
  program <- s[2, ]
  expect_identical(c(program$rows, program$included, program$sources, program$accuracy_n,
                     program$skill_n), c(6L, 0L, 0L, 0L, 0L))
  expect_identical(program$anchor_type, "published_review")
  expect_true(is.na(program$mean_crps) && is.na(program$expected_skill_crps))
  expect_equal(as.data.frame(s), as.data.frame(summary(fit)), ignore_attr = TRUE)
})

test_that("the printed summary names the reference made of the available samples", {
  # The available reference pools s1 to s3 (mean .25): its variance about the
  # mean effect is (.1^2 + .05^2) / 3. The review's own is .06^2.
  y <- x_samples()$estimate[4:6]
  for (delta in c(.31, .10)) {
    fit <- quiet_fit(x_samples(), x_review(estimate = delta), tau = .05, reference = "available",
                     paper_cor = 0)
    skill <- mean(normal_crps(y, .25, sqrt(.1^2 + .05^2 + (.1^2 + .05^2) / 3)) -
                    normal_crps(y, delta, sqrt(.1^2 + .05^2 + .06^2)))
    s <- summary(fit)
    expect_equal(s$skill_crps[1], skill)
    out <- capture.output(print(s))
    expect_identical(out[1], paste("Review checkpoints: published commitments, holdout",
                                   "'after_cutoff', reference = the samples available to each review"))
    words <- gsub("\\s+", " ", paste(out, collapse = " "))
    expect_match(words, sprintf(paste("On average, the checkpoints forecast %s than a meta-analysis of",
                                      "the samples available to each review, by %.3f per sample"),
                                if (delta == .31) "better" else "worse", abs(skill)), fixed = TRUE)
  }
})

test_that("a small skill is not printed as zero", {
  # The reference is the pool of the review's own members, so the skill is small.
  fit <- quiet_fit(x_samples(), x_review(), tau = .05, reference = "available")
  s <- summary(fit)
  expect_lt(s$skill_crps[1], .0005)
  words <- gsub("\\s+", " ", paste(capture.output(print(s)), collapse = " "))
  expect_match(words, sprintf("by %.2g per sample", s$skill_crps[1]), fixed = TRUE)
  expect_no_match(words, "by 0.000 per", fixed = TRUE)
  # Ordinary values keep their decimals, and an exact zero stays one.
  expect_identical(decimals(c(.0214, -1, 0, .0004, -.00004), 3),
                   c("0.021", "-1.000", "0.000", "0.0004", "-4e-05"))
  expect_identical(decimals(numeric(0), 3), character(0))
  # The interval cannot read "0.000 to 0.001 excludes zero".
  line <- data.frame(accuracy_n = 50L, mean_absolute_error = .1, mean_crps = .07, coverage_95 = .95, skill_n = 50L,
                     skill_sources = 30L, skill_crps = .0006, skill_crps_se = .0002, skill_log = .01,
                     skill_log_se = .01)
  text <- plain_words(line, c(forecasts = "checkpoints", row = "sample", rows = "Later samples",
                              cluster = "paper", clusters = "papers", reference = "the average"))
  expect_match(text[2], sprintf("95%% CI 0.00019 to %.3f excludes zero", .0006 + qt(.975, 29) * .0002),
               fixed = TRUE)
})

test_that("summaries and issues print with a decimal comma", {
  old <- options(OutDec = ",")
  on.exit(options(old))
  expect_identical(decimals(c(.0214, 0, .0004), 3), c("0,021", "0,000", "0,0004"))
  expect_identical(decimals_pair(.5, .25, 3), c("0,500", "0,250"))
  expect_identical(decimals_pair(5e-11, 2.5e-11, 3), c("5e-11", "2,5e-11"))
  fit <- quiet_fit(x_samples(), x_review(se = .04, tau = NA), tau = .05, reference = "available")
  expect_match(fit$issues, "(SE 0,0400, fixed-effect SE 0,0577)", fixed = TRUE, all = FALSE)
  expect_match(capture.output(print(summary(fit))), "^ R1 .* 0,[0-9]{4} ", all = FALSE)
})

test_that("commitments that equal their reference are not called better in shifted units", {
  # Two estimates per relation: the running meta-analysis is the commitment.
  # Large numbers with small SEs lose digits, so the skill is not exactly 0.
  d <- data.frame(relation = rep(paste0("r", 1:12), each = 2), year = rep(2001:2002, 12),
                  source_id = paste0("p", 1:24), se = rep(c(.1, .17, .23), 8) * 1e-3,
                  estimate = 938.27208 + sin(1:24) * 1e-3)
  s <- summary(suppressWarnings(qtp(d, commitment = "earliest", tau = 5e-5)))
  expect_lt(abs(s$skill_crps), 1e-12)
  expect_gt(abs(s$skill_crps), 0)
  words <- gsub("\\s+", " ", paste(capture.output(print(s)), collapse = " "))
  expect_match(words, "the commitments forecast exactly as well as a running meta-analysis",
               fixed = TRUE)
})

test_that("the printed summary does not depend on the units of the effects", {
  summary_in <- function(u, estimate = .31) {
    s <- x_samples(estimate = x_samples()$estimate * u, se = .1 * u)
    rv <- x_review(estimate = estimate * u, se = .06 * u, tau = .05 * u)
    summary(quiet_fit(s, rv, tau = .05 * u))
  }
  s <- summary_in(1e-10)
  out <- capture.output(print(s))
  row <- strsplit(trimws(grep("^ R1 ", out, value = TRUE)), " +")[[1]]
  expect_equal(as.numeric(row[8]), s$mean_crps[1], tolerance = .05)
  expect_equal(as.numeric(row[12]), s$skill_crps[1], tolerance = .05)
  expect_equal(as.numeric(row[14]), s$expected_skill_crps[1], tolerance = .05)
  words <- gsub("\\s+", " ", paste(out, collapse = " "))
  expect_match(words, "forecast better than a running meta-analysis", fixed = TRUE)
  expect_no_match(words, "exactly as well|0\\.0000? ")
  # A review that is the pool of its members equals the reference in any unit.
  for (u in 10^c(-10, 0, 10)) {
    se <- sqrt((.1^2 + .05^2) / 3)
    s <- x_samples(estimate = x_samples()$estimate * u, se = .1 * u)
    fit <- quiet_fit(s, x_review(estimate = .25 * u, se = se * u, tau = .05 * u), tau = .05 * u,
                     reference = "available", paper_cor = 0)
    out <- gsub("\\s+", " ", paste(capture.output(print(summary(fit))), collapse = " "))
    expect_match(out, "0.0000 (0.0000) 0.0000", fixed = TRUE)
    expect_match(out, "forecast exactly as well as a meta-analysis of the samples", fixed = TRUE)
  }
})

test_that("the summary note names the relation of a review scored on few papers", {
  many <- function(relation, n, id) {
    data.frame(sample_id = paste0(relation, seq_len(n)), relation = relation,
               year = c(2000, 2001, rep(2006, n - 2)), estimate = .3 + .1 * sin(seq_len(n)), se = .1,
               pooled_in = c(id, id, rep("", n - 2)))
  }
  rv <- rbind(x_review(relation = "a", k = 2), x_review(review_id = "R2", relation = "b", k = 2))
  note <- function(s, rv) {
    out <- capture.output(print(summary(quiet_fit(s, rv, tau = .05))))
    grep("^Skill SEs", out, value = TRUE)
  }
  # R1 is scored on 11 papers, R2 on 3, and the program on 14.
  s <- rbind(many("a", 13, "R1"), many("b", 5, "R2"))
  expect_identical(note(s, rv), paste("Skill SEs are conditional on the published values (fewer than",
                                      "10 papers for R2 (b): unreliable)."))
  # With 11 papers each there is nothing to note.
  s <- rbind(many("a", 13, "R1"), many("b", 13, "R2"))
  expect_identical(note(s, rv), "Skill SEs are conditional on the published values.")
})

# ---- plot() ----

test_that("plotting a review fit without ggplot2 says what to install", {
  fit <- quiet_fit(x_samples(), x_review(), tau = .05)
  # A copy of the method that finds no suggested package, whatever is installed
  no_ggplot2 <- plot.qtp_review_fit
  environment(no_ggplot2) <- list2env(list(requireNamespace = function(...) FALSE),
                                      parent = environment(no_ggplot2))
  for (type in c("checkpoints", "accuracy", "calibration"))
    expect_identical(error_text(no_ggplot2(fit, type = type)), "Install ggplot2 to plot fits")
})

test_that("plots leave out reviews that have nothing to draw", {
  skip_if_not_installed("ggplot2")
  # R2 has no commitment; R3 is dated after the last sample.
  rv <- rbind(x_review(), x_review(review_id = "R2", estimate = NA),
              x_review(review_id = "R3", year = 2009, cutoff_year = 2008, k = 6))
  fit <- quiet_fit(x_samples(), rv, tau = .05)
  p <- plot(fit)
  drawn <- ggplot2::ggplot_build(p)$data
  layer <- function(geom, n = 1L) {
    drawn[[which(vapply(p$layers, function(l) inherits(l$geom, geom), logical(1)))[n]]]
  }
  expect_identical(trimws(layer("GeomText")$label), c("R1", "R3"))
  # The lines of the cutoff years, from the bottom up to below the names
  cutoffs <- layer("GeomSegment")
  expect_equal(cutoffs$x, c(2003, 2008))
  expect_true(all(cutoffs$y == -Inf & cutoffs$yend < layer("GeomText")$y))
  # The lines that join a commitment to its name
  joins <- layer("GeomSegment", 3L)
  expect_equal(joins$x, c(2004, 2009))
  expect_equal(joins$y, c(.25, .25))
  expect_equal(joins$yend, layer("GeomText")$y)
  # The commitments
  segments <- layer("GeomSegment", 2L)
  expect_equal(segments$x, c(2004, 2009))
  expect_equal(segments$xend, c(2009, 2009))
  expect_equal(segments$y, c(.25, .25))
  # R1's own tau equals that of the samples, so u is its SE.
  expect_equal(layer("GeomRect")$ymax[1], .25 + 1.96 * sqrt(.06^2 + .05^2))

  accuracy <- ggplot2::ggplot_build(plot(fit, type = "accuracy"))
  expect_identical(as.character(accuracy$layout$layout$review), "R1")
  scored <- fit$rows[fit$rows$review_id == "R1" & fit$rows$included, ]
  expect_equal(accuracy$data[[2]]$y, cumsum(scored$skill_crps))
})

test_that("a fit without any reference value has no skill to plot", {
  skip_if_not_installed("ggplot2")
  fit <- quiet_fit(x_samples()[4, ], x_review(), membership = FALSE, tau = .05)
  expect_identical(fit$rows$ref_status, "no_earlier_sample")
  expect_identical(error_text(plot(fit, type = "accuracy")),
                   "No included row has a 'skill_crps' score to plot")
  # One sample, .30, forecast by N(.25, .1^2 + .06^2 + .05^2)
  p <- plot(fit, type = "accuracy", score = "crps")
  expect_equal(ggplot2::layer_data(p, 2)$y, normal_crps(.30, .25, sqrt(.1^2 + .06^2 + .05^2)))
})

test_that("an edited fit without samples and commitments stops the plot", {
  skip_if_not_installed("ggplot2")
  fit <- quiet_fit(x_samples(), x_review(), tau = .05)
  # qtp_reviews() stops without a scored row, so only an edited fit gets here.
  fit$samples$usable <- FALSE
  fit$rows$delta <- NA_real_
  expect_identical(error_text(plot(fit)), "The fit has no usable sample or commitment to plot")
})

# ---- qtp_simulate_reviews() ----

test_that("a review whose members are all outliers is dropped with a warning", {
  # Two papers of two samples with distant true effects. The samples of one
  # paper are far more precise, so tau is small against the distance and
  # every sample lies more than 1.96 SDs from the pool.
  simulate <- function(exclusion) {
    set.seed(12)
    qtp_simulate_reviews(years = 2000:2001, papers_per_year = 1, per_paper = 2, review_years = 2001,
                         lag = 0, tau = 10, paper_cor = 1, se = c(.001, 1), inclusion = 1,
                         exclusion = exclusion)
  }
  all_kept <- simulate("random")
  expect_identical(all_kept$reviews$k, 4L)
  s <- all_kept$samples
  w <- 1 / s$se^2
  q <- sum(w * (s$estimate - weighted.mean(s$estimate, w))^2)
  tau2 <- (q - 3) / (sum(w) - sum(w^2) / sum(w))
  pool <- weighted.mean(s$estimate, 1 / (s$se^2 + tau2))
  expect_true(all(abs(s$estimate - pool) / sqrt(s$se^2 + tau2) > 1.96))

  # The inclusion probability of 1 is not the reason.
  expect_warning(dropped <- simulate("outlier"),
                 paste("Review(s) R2001 pooled no sample (all the samples included were dropped as",
                       "outliers), so they are left out of reviews"), fixed = TRUE)
  expect_identical(nrow(dropped$reviews), 0L)
  expect_named(dropped$reviews, names(all_kept$reviews))
  expect_identical(dropped$samples$pooled_in, rep(NA_character_, 4))
  same <- setdiff(names(s), "pooled_in")
  expect_identical(dropped$samples[same], s[same])
})

test_that("a review without papers and a review of outliers only each get their own reason", {
  # R2000 includes no paper; R2001 includes two papers of distant samples.
  set.seed(12)
  expect_warning(
    qtp_simulate_reviews(years = 2000:2001, papers_per_year = 1, per_paper = 2,
                         review_years = 2000:2001, lag = 0, tau = 10, paper_cor = 1,
                         se = c(.001, 1), inclusion = .5, exclusion = "outlier"),
    paste("Review(s) R2000 pooled no sample (inclusion = 0.5) and R2001 pooled no sample (all the",
          "samples included were dropped as outliers), so they are left out of reviews"), fixed = TRUE)
})

test_that("two names of one metric are named as such", {
  same <- "These are names of the same metric: write them alike\\.$"
  expect_error(check_sample_metrics(c("Pearson r", "r"), c("x", "x")), same)
  expect_error(check_review_metrics(data.frame(relation = "x", metric = "Fisher z"),
                                    data.frame(relation = "x", review_id = "R1", metric = "fisher_z", .row = 1L)), same)
  expect_identical(metric_kind(c("correlation", "Fisher's z", "d", NA)), c("r", "fisher_z", NA, NA))
})

test_that("metric labels that differ only by case are named as such", {
  expect_error(check_sample_metrics(c("fisher_z", "Fisher_z"), c("x", "x")),
               "'x' mixes effect metrics: .*The labels differ only in upper and lower case: write them alike\\.$")
  expect_error(check_sample_metrics(c("r", "d"), c("x", "x")), "Put every sample of a relation on one analysis scale")
  s <- data.frame(relation = "x", metric = "z")
  rv <- function(metric) data.frame(relation = "x", review_id = "R1", metric = metric, .row = 1L)
  expect_error(check_review_metrics(s, rv("Z")), "the samples use z but the reviews use .*write them alike\\.$")
  expect_error(check_review_metrics(s, rv("r")), "Put the reviews on the samples' analysis scale")
})

test_that("review IDs joined by commas get a hint about semicolons", {
  s <- transform(x_samples()[1:4, ], sample_id = paste0("k", 1:4), pooled_in = c("R1, R2", "R1;R2", NA, NA))
  r <- rbind(x_review(), transform(x_review(), review_id = "R2"))
  issue <- grep("have no row in reviews", quiet_fit(s, r)$issues, value = TRUE)
  expect_match(issue, "'R1, R2' (pooled_in of k1; separate review IDs with semicolons)", fixed = TRUE)
  # An ID that contains a comma is not split
  s$pooled_in <- c("R1, R9", "R1", NA, NA)
  expect_no_match(grep("have no row in reviews", quiet_fit(s, r)$issues, value = TRUE), "semicolons")
})
