x <- read.csv("C:/qtpR-sim/out-sim3/SCO-016/cells.csv")
v <- mean(x$flip_log_zero[x$u == 0.05])
cat(sprintf("flip share, log-score skill, u = .05, set A: %.10f ; sprintf %%.4f gives %s ; round(, 4) gives %s\n", v, sprintf("%.4f", v), format(round(v, 4))))
