library(qtpR)
path <- system.file("extdata","tpb.csv",package="qtpR")
x <- qtp_read(path)
f <- suppressWarnings(qtp(x, founder="provided", exclude_founders=FALSE))
p <- summary(f)
policy <- subset(sensitivity(f),alpha==.05 & beta==.05)
stopifnot(identical(policy$signed_scored,c(478L,341L,339L)),
          isTRUE(all.equal(round(policy$bayes_total,5),c(35.89686,23.82790,23.59609))))
stopifnot(p$rows==519, p$signed_scored==478, round(p$signed_total,5)==32.06845,
          round(p$bayes_total,5)==35.89686, nrow(diagnostics(f))>=100)
d <- data.frame(source_id=c("a","a","b","c"), relation="r",year=c(1,2,2,3),
                r=c(.3,.3,.2,0),se=.05)
fit <- suppressWarnings(qtp(d, effect=r))
stopifnot(identical(fit$rows$included,c(FALSE,FALSE,TRUE,TRUE)),summary(fit)$included==2L)
dt <- d; dt$year[3] <- 1
fa <- suppressWarnings(qtp(dt,effect=r))
fb <- suppressWarnings(qtp(dt[4:1,],effect=r))
stopifnot(all(fa$rows$ambiguous_founder),all(fb$rows$ambiguous_founder),
          summary(fa)$signed_scored==0,is.na(summary(fa)$signed_total))
stopifnot(isTRUE(all.equal(hq_bayes(.2,.1,.3,0),qtp_score(.2,.1,.3)$log_lr)),
          hq_signed(0,.05,.3)<0,hq_original(0,.05,.3)==0)
b <- suppressWarnings(qtp(d,effect=r,framework="bayes"))
stopifnot(!"signed_total" %in% names(summary(b)),length(unique(sensitivity(b)$bayes_total))<=3)
set.seed(3); sim <- qtp_simulate()
sim$primary_studies <- paste("shared",sim$source_id,sep=";")
bay <- suppressWarnings(qtp(sim,founder="provided"))
stopifnot(diagnostics(bay)$known_overlap,summary(bay)$included==nrow(sim))
sim$se_metric <- "g"; sim$metric <- "r"
stopifnot(inherits(try(qtp(sim,founder="provided"),silent=TRUE),"try-error"))
stopifnot(all.equal(qtp_calibration(.3,.2)$absolute_error,.1))

held <- data.frame(source_id=c("A","B","C"), relation="r", year=1:3,
                   estimate=c(.4,.38,.41), se=.05, delta=.4, delta_se=.05,
                   anchor_id=" A ", anchor_year=1, primary_studies=c(" ; ","s2","s3"))
held_fit <- qtp(held, founder="provided")
trajectory <- qtp_trajectory(held_fit)
stopifnot(identical(held_fit$rows$included,c(FALSE,TRUE,TRUE)),
          identical(trajectory$included,c(0L,1L,1L)),
          is.na(trajectory$cumulative[1]), is.na(diagnostics(held_fit)$known_overlap),
          isTRUE(all.equal(trajectory$cumulative[2:3], cumsum(trajectory$total[2:3]))))
held$se[2] <- NA_real_
incomplete <- suppressWarnings(qtp(held, founder="provided"))
stopifnot(all(is.na(qtp_trajectory(incomplete)$cumulative)))
held$anchor_id[1] <- NA_character_
held$se[2] <- .05
unresolved <- suppressWarnings(qtp(held, founder="provided"))
stopifnot(all(is.na(qtp_trajectory(unresolved)$cumulative)))
