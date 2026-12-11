# The bundled TPB example, with the corrections of issue #8.
tpb_data <- function() qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))

# The TPB example as originally analyzed, before the corrections of issue #8
# (data-raw/tpb-corrections.csv). Tests that reproduce the archived analysis,
# or check values that the qtp_check() specification derived from these data,
# use it, so that correcting the bundled data does not change what they test.
tpb_original <- function() qtp_read(test_path("fixtures", "tpb-original.csv"))

small_program <- function() {
  data.frame(source_id = c("A", "B", "C", "D"), relation = "r", year = 2010:2013,
             estimate = c(.30, .28, .35, .25), se = .05, delta = .30, delta_se = .02,
             anchor_type = "theory_derived", anchor_id = "external", anchor_year = 2009)
}
