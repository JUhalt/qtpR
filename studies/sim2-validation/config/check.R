# check: tests/check-extension.R, then a few cells of every study with every program on both
# engines. About 2 minutes. Development seeds (offset 50000): never the confirmatory streams.
cfg <- list(
  name = "check",
  seed_offset = 50000L,
  studies = c("2a", "2b", "2c"),
  # every level of every factor appears at least once
  cells = list("2a" = c(1L, 35L, 49L, 99L, 100L, 111L, 140L, 142L),
               "2b" = (0:9) * 96L + c(1L, 50L, 23L, 96L, 71L, 12L, 88L, 40L, 61L, 79L),
               "2c" = c(1L, 14L, 22L, 27L, 41L, 54L),
               "rv2b" = (0:9) * 96L + c(1L, 50L, 23L, 96L, 71L, 12L, 88L, 40L, 61L, 79L),
               "rv2c" = c(1L, 54L)),
  sizes = list("2a" = c(B_eval = 3, B_cal = 0, pkg = 3),
               "2b" = c(B_eval = 3, B_cal = 2, pkg = 3),
               "2bh" = c(B_eval = 0, B_cal = 0, pkg = 0),
               "2c" = c(B_eval = 3, B_cal = 0, pkg = 0),
               "rv2b" = c(B_eval = 1, B_cal = 0, pkg = 0),
               "rv2c" = c(B_eval = 2, B_cal = 0, pkg = 0)),
  reviews_draws = 20L,
  run_tests = TRUE
)
