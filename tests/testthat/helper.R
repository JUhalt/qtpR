tpb_data <- function() qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))

small_program <- function() {
  data.frame(source_id = c("A", "B", "C", "D"), relation = "r", year = 2010:2013,
             estimate = c(.30, .28, .35, .25), se = .05, delta = .30, delta_se = .02,
             anchor_type = "theory_derived", anchor_id = "external", anchor_year = 2009)
}
