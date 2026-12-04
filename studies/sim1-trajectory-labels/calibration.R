# Forecast interval calibration on the same programs and draws as validation.R.
# Run from the repository root after run.R or use run.R for the whole analysis.
forecast_calibration <- function(out) {
  grid <- read.csv(file.path(out,"config.csv"))
  q <- qnorm(.975)
  cells <- lapply(seq_len(nrow(grid)),function(i) {
    g <- grid[i,]
    B <- g$programs
    J <- 8L
    n <- B*J
    set.seed(g$seed)
    anchor <- rnorm(n,0,g$founder_se)
    k <- g$reused
    primary_sd <- sqrt(8*g$se^2+g$tau^2)
    shared <- rnorm(n,0,sqrt(k)*primary_sd)
    ans <- matrix(0,B,5,dimnames=list(NULL,c("fresh_signed_error","fresh_coverage95",
           "fresh_expected_coverage95","pooled_coverage95","fresh_unadjusted_coverage95")))
    for(t in 1:6) {
      pubs <- if(t>3) g$late_frequency else 1L
      bias <- trajectory_paths[[g$truth]][t]
      fresh_sd <- sqrt(primary_sd^2/(8-k)+g$founder_se^2)
      pooled_sd <- sqrt(primary_sd^2/8+g$founder_se^2)
      expected <- pnorm(q+bias/fresh_sd)-pnorm(-q+bias/fresh_sd)
      for(p in seq_len(pubs)) {
        fresh <- rnorm(n,0,sqrt(8-k)*primary_sd)
        ef <- fresh/(8-k)-anchor-bias
        ep <- (shared+fresh)/8-anchor-bias
        values <- list(ef,abs(ef)<=q*fresh_sd,rep(expected,n),abs(ep)<=q*pooled_sd,
                       abs(ef)<=q*sqrt(8/(8-k))*g$se)
        for(j in seq_along(values))
          ans[,j] <- ans[,j]+rowMeans(matrix(values[[j]],B,J))/(6*pubs)
      }
    }
    data.frame(cell=i,measure=colnames(ans),mean=colMeans(ans),mcse=apply(ans,2,sd)/sqrt(B),
               row.names=NULL)
  })
  x <- do.call(rbind,cells)
  simulated <- subset(x,measure=="fresh_coverage95")
  expected <- subset(x,measure=="fresh_expected_coverage95")
  stopifnot(all(abs(simulated$mean-expected$mean)<5*simulated$mcse+1e-12))
  write.csv(x,file.path(out,"forecast-calibration.csv"),row.names=FALSE)
  joined <- merge(x,grid[c("cell","truth")],by="cell")
  summary <- do.call(rbind,lapply(split(joined,interaction(joined$measure,joined$truth)),
    function(d) data.frame(measure=d$measure[1],truth=d$truth[1],mean=mean(d$mean),
                           mcse=sqrt(sum(d$mcse^2))/nrow(d))))
  write.csv(summary,file.path(out,"forecast-calibration-summary.csv"),row.names=FALSE)
}
