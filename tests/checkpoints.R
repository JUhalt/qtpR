library(qtpR)
a <- paste0("s",1:6)
b <- paste0("s",c(1,3,4,5,7:10))
ids <- paste0("s",1:10)
v <- stats::setNames(rep(.04,10),ids)
y <- stats::setNames(seq(.1,1,.1),ids)
m <- qtp_checkpoint(a,b,effects=y,variances=v)
stopifnot(m$jaccard==.4,m$reused_fraction==.5,identical(m$first_seen,ids[7:10]),
          isTRUE(all.equal(unname(m$sampling["correlation"]),4/sqrt(48))),
          isTRUE(all.equal(unname(m$first_seen_summary["estimate"]),.85)))
vary <- qtp_checkpoint(a,b,history=union(a,"s7"),variances=v,
                      current_weights=stats::setNames(seq_along(b),b))
stopifnot(length(vary$first_seen)==3, vary$sampling["correlation"]!=m$sampling["correlation"])
same <- qtp_checkpoint(a,a,effects=y,variances=v)
stopifnot(same$sampling["change_se"]==0, all(is.na(same$first_seen_summary)))
stopifnot(qtp_checkpoint(a,ids[7:10],variances=v)$sampling["covariance"]==0,
          inherits(try(qtp_checkpoint(c(a,a),b),silent=TRUE),"try-error"))
z <- qtp_compare(c(.4,.1),.1,.1,.4)
stopifnot(isTRUE(all.equal(z$squared_error_gain,c(.09,-.09))))
stopifnot(isTRUE(all.equal(z$log_lr_revised_vs_predecessor,c(4.5,-4.5))),
          isTRUE(all.equal(z$absolute_error_gain,c(.3,-.3))))
d <- data.frame(source_id=c("A","B","C"),year=2010:2012,relation="r",estimate=.3,se=.1)
f <- qtp(d)
stopifnot(summary(f)$anchor_type=="historical",all(f$rows$anchor_type=="historical"))
d$delta <- .3; d$anchor_id <- "registered"; d$anchor_year <- 2009
d$anchor_type <- "prospective_empirical"
stopifnot(summary(qtp(d,founder="provided"))$anchor_type=="prospective_empirical")
