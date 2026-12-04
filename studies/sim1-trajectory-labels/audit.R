# Run from the repository root and pass the original OSF Data directory.
args <- commandArgs(TRUE)
stopifnot(length(args) == 1L)
source("R/qtp.R")
src <- file.path(args[1], "Main Analysis OSF.R")
d <- read.csv(file.path(args[1], "tpb_meta_processed_v5.csv"))
ref <- new.env(parent = asNamespace("stats"))
for (expr in parse(src)) {
  if (is.call(expr) && identical(expr[[1]], as.name("<-")) &&
      as.character(expr[[2]])[1] %in% c("compute_HQ_freq", "compute_HQ_bayes")) eval(expr, ref)
}
compare <- function(d) {
  pos <- with(d, ref$compute_HQ_freq(effect_size,se,delta_theory,allow_negative=FALSE))
  signed <- with(d, ref$compute_HQ_freq(effect_size,se,delta_theory))
  bf <- with(d, ref$compute_HQ_bayes(effect_size,se,delta_theory,delta_se))
  target <- data.frame(hq_positive=pos, hq_signed=signed, positive_scaled=pos*d$se^2,
                       signed_scaled=signed*d$se^2, log_bf=bf, bf_scaled=bf*d$se^2)
  got <- with(d, qtp_score(effect_size,se,delta_theory,delta_se))
  for (nm in names(target)) {
    stopifnot(identical(is.na(target[[nm]]),is.na(got[[nm]])),
              isTRUE(all.equal(target[[nm]],got[[nm]],tolerance=1e-10)))
  }
  cat(nrow(d),"rows checked;",sum(!is.na(pos)),"scored\n")
}
compare(d)
compare(expand.grid(effect_size=c(-.8,-.1,0,.2,.7,NA_real_), se=c(.03,.1,.25),
                    delta_theory=c(-.4,0,.4),delta_se=c(.01,.15)))
# Different boundary conventions are intentional in the historical pilot and qtpR.
upper <- log(19)
target <- c(-upper-.000001,-upper+.000001,upper-.000001,upper+.000001)
x <- qtp_score(target+.5,1,1,0)
stopifnot(isTRUE(all.equal(x$hq_signed,c(target[1],0,0,target[4]))),
          isTRUE(all.equal(x$log_bf,target)))
cat("OSF file MD5:",unname(tools::md5sum(src)),"\n")
