# full: the confirmatory run of PROTOCOL-AMENDMENT.md (seed offset 0: the confirmatory
# streams 371000-375000, used by nothing else). Run only after the amendment is frozen
# (README, "Freeze"). Sizes are fixed by the amendment, section 7: 400 evaluation programs
# per 2b cell, because 800 was projected at 6.7 h on 10 workers, above the 6 h budget.
# rv2b and rv2c (the supplementary reviews arm, SUPPLEMENT-REVIEWS-ARM.md) keep the
# amendment's sizes (section 7: 10 programs per 2b cell, 100 replicates per 2c cell) and
# 200 null draws. Measured on 2026-12-05: 5.7 s per rv2b program in one idle process and
# 8.6 s per program in the smoke run on 10 workers of a fully loaded machine; 1.5-1.6 s per
# rv2c replicate. Projection on 10 workers: 1.5-2.3 h (rv2b) + 0.2 h (rv2c), within 6 h.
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
