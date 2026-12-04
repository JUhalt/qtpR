# Monte Carlo illustration for the two-checkpoint example in the vignette.
# One stable population effect, independent samples, equal known variances.
# Run from the repository root.
source("R/checkpoints.R")
set.seed(20261204)
B <- 10000L
truth <- .30
sigma <- .20
earlier <- 1:6
later <- c(1,3,4,5,7:10)
ids <- paste0("s",1:10)
v <- stats::setNames(rep(sigma^2,10),ids)
cp <- qtp_checkpoint(ids[earlier],ids[later],variances=v)
draws <- matrix(stats::rnorm(B*10,truth,sigma),nrow=B)
y1 <- rowMeans(draws[,earlier])
y2 <- rowMeans(draws[,later])
m <- (y1+y2)/2
change <- y2-y1
cov12 <- unname(cp$sampling["covariance"])
sum_v <- sigma^2*(1/6+1/8)
width <- stats::qnorm(.975)
coverage <- c(mean(abs(m-truth)<=width*sqrt(sum_v)/2),
              mean(abs(m-truth)<=width*sqrt(sum_v+2*cov12)/2),
              mean(abs(change)<=width*sqrt(sum_v)),
              mean(abs(change)<=width*sqrt(sum_v-2*cov12)))
print(data.frame(target=rep(c("Mean of checkpoints","Change"),each=2),
                 covariance=rep(c("ignored","included"),2),coverage=coverage,
                 mcse=sqrt(coverage*(1-coverage)/B)),row.names=FALSE)
