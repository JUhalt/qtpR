x <- read.csv("C:/qtpR-sim/out-sim3/CHA-044/tables_timing.csv")
cat(nrow(x), sum(x$secs), "\n")
