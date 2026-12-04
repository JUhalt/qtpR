library(qtpR)
s <- qtp_score(c(.3, 0, .15, NA), .05, .3, 0)
stopifnot(isTRUE(all.equal(s$hq_signed, c(18, -18, 0, NA))),
          isTRUE(all.equal(s$hq_positive, c(18, 0, 0, NA))),
          identical(s$log_bf, s$log_lr))
x <- qtp_score(.5, .2, .3, .15)
stopifnot(isTRUE(all.equal(x$log_bf, dnorm(.5,.3,.25,log=TRUE) - dnorm(.5,0,.2,log=TRUE))))
p <- qtp_periods(c(2021, 2020, 2021, 2022), c(2,1,NA,NA))
stopifnot(identical(p$total,c(1,2,NA_real_)), identical(p$cumulative,c(1,3,NA_real_)))
stopifnot(inherits(try(qtp_score(1:3,1:2,1), silent=TRUE), "try-error"))
