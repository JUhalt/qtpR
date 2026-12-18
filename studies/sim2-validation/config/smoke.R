# smoke: every cell of 2a, 2b and 2c with a few programs; the package path on the first two
# programs of every 2a and 2b cell (the first with every equivalence check). About 6-8
# minutes on 10 workers. Development seeds (offset 20000). The held-out scenarios (2bh) are
# not generated here (amendment, section 6).
cfg <- list(
  name = "smoke",
  seed_offset = 20000L,
  studies = c("2a", "2b", "2c"),
  cells = NULL,  # all cells
  sizes = list("2a" = c(B_eval = 4, B_cal = 0, pkg = 2),
               "2b" = c(B_eval = 3, B_cal = 2, pkg = 2),
               "2bh" = c(B_eval = 0, B_cal = 0, pkg = 0),
               "2c" = c(B_eval = 3, B_cal = 0, pkg = 0),
               "rv2b" = c(B_eval = 1, B_cal = 0, pkg = 0),
               "rv2c" = c(B_eval = 3, B_cal = 0, pkg = 0)),
  reviews_draws = 200L,  # as config/full.R: representative timing; p_stable can reject at .05
  run_tests = FALSE
)
