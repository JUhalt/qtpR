# full: the confirmatory run of PROTOCOL-AMENDMENT.md (seed offset 0: the confirmatory
# streams 371000-375000, used by nothing else). Run only after the amendment is frozen
# (README, "Freeze"). Sizes are fixed by the amendment, section 7: 400 evaluation programs
# per 2b cell, because 800 was projected at 6.7 h on 10 workers, above the 6 h budget.
cfg <- list(
  name = "full",
  seed_offset = 0L,
  studies = c("2a", "2b", "2bh", "2c"),
  cells = NULL,  # all cells
  sizes = list("2a" = c(B_eval = 1000, B_cal = 0, pkg = 50),
               "2b" = c(B_eval = 400, B_cal = 200, pkg = 25),
               "2bh" = c(B_eval = 200, B_cal = 0, pkg = 5),
               "2c" = c(B_eval = 1000, B_cal = 0, pkg = 0),
               "rv2b" = c(B_eval = 10, B_cal = 0, pkg = 0),
               "rv2c" = c(B_eval = 100, B_cal = 0, pkg = 0)),
  reviews_draws = 200L,
  run_tests = FALSE
)
