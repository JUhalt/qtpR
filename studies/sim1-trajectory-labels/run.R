# From repository root: Rscript studies/sim1-trajectory-labels/run.R [output_directory]
root <- file.path("studies","sim1-trajectory-labels")
out <- commandArgs(TRUE)
out <- if(length(out)) out[1] else file.path(root,"outputs")
dir.create(out,showWarnings=FALSE,recursive=TRUE)
RNGkind("Mersenne-Twister","Inversion","Rejection")
source("R/qtp.R"); source("R/accuracy.R"); source("R/checkpoints.R")
source(file.path(root,"pilot.R")); source(file.path(root,"validation.R"))
stopifnot(all.equal(h <- qtp_score(.5,.1,.5,0)$signed_scaled,.125),
          isTRUE(all.equal(qtp_score(.5,.1,.5,0)$log_bf,12.5)))
# Analytical expected gain for two point predictions; two symmetric observations integrate the linear log ratio.
z <- qtp_compare(c(.2,.4),.1,.15,.25)
stopifnot(isTRUE(all.equal(mean(z$log_lr_revised_vs_predecessor),((.30-.15)^2-(.30-.25)^2)/.02)))
reproduce_pilot(out,file.path(root,"original","pilot_results.csv"))
run_validation(out)
source(file.path(root,"calibration.R"))
forecast_calibration(out)
capture.output(sessionInfo(),file=file.path(out,"sessionInfo.txt"))
