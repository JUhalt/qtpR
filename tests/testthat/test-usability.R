# Defects found by walking the README, the help pages and the vignettes as a
# new user. Each test guards one of them.

test_that("the numbered sections of ?qtp_check are in its Rd file", {
  rd <- test_path("..", "..", "man", "qtp_check.Rd")
  skip_if_not(file.exists(rd), "man/ is not in the built package")
  text <- paste(readLines(rd, encoding = "UTF-8"), collapse = "\n")
  groups <- c("integrity", "heterogeneity", "dependence", "calibration", "comparability",
              "influence", "hq")
  for (k in seq_along(groups)) {
    expect_match(text, paste0("\\section{Group ", k, ", "), fixed = TRUE)
    expect_match(text, paste0("(\\code{\"", groups[k], "\"})}{"), fixed = TRUE)
  }
})

test_that("the README's own-data example runs as written", {
  readme <- test_path("..", "..", "README.md")
  skip_if_not(file.exists(readme), "README.md is not in the built package")
  lines <- readLines(readme, encoding = "UTF-8")
  start <- grep("^## Use your own data", lines)
  end <- grep("^## ", lines)
  end <- min(end[end > start])
  section <- lines[start:end]
  opens <- which(section == "```r")
  closes <- which(section == "```")
  code <- unlist(lapply(opens, function(o) section[(o + 1L):(min(closes[closes > o]) - 1L)]))
  expect_true(any(grepl("qtp_template(\"my-effects.csv\")", code, fixed = TRUE)))
  dir <- tempfile("own-data")
  dir.create(dir)
  old <- setwd(dir)
  on.exit({setwd(old); unlink(dir, recursive = TRUE)}, add = TRUE)
  env <- new.env(parent = globalenv())
  utils::capture.output(eval(parse(text = code), envir = env))
  expect_s3_class(env$my_fit, "qtp_fit")
  expect_identical(nrow(env$my_effects), 5L)
  # Every line of the sheet has as many fields as the header, as a spreadsheet writes it.
  expect_identical(unique(utils::count.fields("my-effects.csv", sep = ",")),
                   length(names(utils::read.csv("my-effects.csv"))))
})

test_that("a sheet without rows gets a message that says so", {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  qtp_template(path)
  d <- qtp_read(path)
  expect_identical(nrow(d), 0L)
  expect_error(qtp(d, commitment = "provided"), "The data have no rows", fixed = TRUE)
  expect_error(qtp(data.frame(a = 1, a = 2, check.names = FALSE), commitment = "provided"),
               "Supply a nonempty data frame with unique column names", fixed = TRUE)
})

test_that("qtp_compare() errors name its own arguments", {
  args <- list(estimate = c(.32, .20), se = c(.06, .07), predecessor = .20, revised = .30)
  call <- function(...) do.call(qtp_compare, utils::modifyList(args, list(...)))
  expect_error(call(predecessor_se = c(.1, .1, .1), tau = .05), "^predecessor_se must")
  expect_error(qtp_compare(c(.32, .20), c(.06, .07), .20, .30, revised_se = NULL, tau = .05),
               "^revised_se must")
  expect_error(call(predecessor = c(.2, .3, .4), tau = .05), "^predecessor must")
  expect_error(call(revised = c(.2, .3, .4), tau = .05), "^revised must")
  expect_error(call(tau = -1), "predecessor_se and tau nonnegative", fixed = TRUE)
  expect_error(call(se = c(-.06, .07), tau = .05), "^se must be positive$")
  expect_error(call(), "qtp_tau(estimate, se, relation)[as.character(relation)]", fixed = TRUE)
  # That advice gives each row the tau of its relation, also for a factor whose
  # levels are in another order than the relations
  relation <- factor(rep(c("b", "a"), each = 3), levels = c("b", "a"))
  estimate <- c(.1, .5, .9, .30, .31, .32)
  tau <- qtp_tau(estimate, rep(.05, 6), relation)[as.character(relation)]
  expect_identical(unname(tau[1:3]), rep(qtp_tau(estimate[1:3], .05)[["all"]], 3))
  expect_identical(unname(tau[4:6]), rep(qtp_tau(estimate[4:6], .05)[["all"]], 3))
  expect_error(qtp_compare(list(), .1, .2, .3, tau = 0), "use qtp_versions()", fixed = TRUE)
})

test_that("effects-sheet errors name the rows and the column", {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  writeLines(c("source_id,relation,year,estimate,se,delta_se", "A,r,2001,.3,.1,0",
               "B,r,,.3,.1,0"), path)
  expect_error(qtp_read(path), "year must contain a whole year in every row: 'B' (data row 2)",
               fixed = TRUE)
  writeLines(c("source_id,relation,year,estimate,se,delta_se", "A,r,20O1,.3,.1,0"), path)
  expect_error(qtp_read(path), "year has a non-numeric value '20O1' in 'A' (data row 1)",
               fixed = TRUE)
  writeLines(c("source_id,relation,year,estimate,se,delta_se", "A,r,2001,.3,0,0",
               "B,r,2002,.3,.1,-1"), path)
  expect_error(qtp_read(path), "se must be positive (leave the cell blank if the SE is unknown): 'A'",
               fixed = TRUE)
  expect_error(qtp_read(path), "delta_se must be zero or positive (0 marks an exact commitment): 'B'",
               fixed = TRUE)
  writeLines(c("sample_id,relation,year,estimate,se", "s1,r,2001,.3,.1"), path)
  expect_error(qtp_read(path), "type = \"samples\"", fixed = TRUE)
  writeLines(c("study,relation,year,r,se", "s1,r,2001,.3,.1"), path)
  expect_error(qtp_read(path), "read.csv()", fixed = TRUE)
})

test_that("qtp() errors list allowed anchor types and missing tau names", {
  d <- small_program()
  d$anchor_type[2] <- "theory"
  expect_error(qtp(d, commitment = "provided"),
               "theory (in row 2). Use one of theory_derived", fixed = TRUE)
  d <- rbind(small_program(), transform(small_program(), relation = "s"))
  expect_error(qtp(d, commitment = "provided", tau = c(r = .1, x = .1)), "(no value for s)",
               fixed = TRUE)
})
