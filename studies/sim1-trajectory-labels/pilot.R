# Independent implementation of the exploratory Python design using base R.
reproduce_pilot <- function(out, original) {
  B <- 5000L; J <- 20L; T <- 10L
  grid <- read.csv(original, check.names=FALSE)
  set.seed(20261204)
  z0 <- matrix(rnorm(B*J), B,J)
  z <- array(rnorm(B*J*T),c(B,J,T))
  rows <- vector("list",nrow(grid))
  for (i in seq_len(nrow(grid))) {
    g <- grid[i,]; a <- g$true_founder + g$founder_se*z0
    mu <- seq(g$true_founder,g$true_final,length.out=T+1)[-1]
    se <- seq(g$followup_se_start,g$followup_se_end,length.out=T)
    founder_lr <- a^2/(2*g$founder_se^2)
    m <- list(founder_mae=rep(0,B),founder_signed_norm=rowMeans(ifelse(founder_lr>log(19),founder_lr,0))*g$founder_se^2)
    for (t in seq_len(T)) {
      y <- mu[t]+se[t]*z[,,t]
      lr <- (a*y-a^2/2)/se[t]^2
      h <- ifelse(abs(lr)>log(19),lr,0)
      pred <- sqrt(se[t]^2+g$founder_se^2)
      bf <- dnorm(y,a,pred,log=TRUE)-dnorm(y,0,se[t],log=TRUE)
      err <- rowMeans(abs(y-a)); norm <- rowMeans(h)*se[t]^2
      part <- if(t<=5) "early" else "late"
      step <- list(heldout_mae=err/T,heldout_oracle_mae=rowMeans(abs(y-g$true_founder))/T,
                   heldout_signed_norm=norm/T,zero_original_rate=rowMeans(lr<=log(19))/T,
                   negative_signed_rate=rowMeans(h<0)/T)
      step[[paste0(part,"_heldout_signed_norm")]] <- norm/5
      step[[paste0(part,"_heldout_mae")]] <- err/5
      if (t>5) {
        step$late_negative_signed_rate <- rowMeans(h<0)/5
        step$late_negative_bf_rate <- rowMeans(bf<0)/5
        step$late_zero_signed_rate <- rowMeans(h==0)/5
        step$late_heldout_bayes_norm <- rowMeans(bf)*se[t]^2/5
      }
      for (k in names(step)) m[[k]] <- if(is.null(m[[k]])) step[[k]] else m[[k]]+step[[k]]
    }
    cols <- lapply(names(m),function(k) {
      est <- mean(m[[k]]); seR <- sd(m[[k]])/sqrt(B)
      seP <- g[[paste0(k,"_mcse")]]
      diff <- est-g[[k]]
      data.frame(scenario=g$scenario,metric=k,R=est,R_mcse=seR,python=g[[k]],python_mcse=seP,
                 difference=diff,combined_mcse=sqrt(seR^2+seP^2),
                 z=if(seR+seP>0) diff/sqrt(seR^2+seP^2) else if(diff==0) 0 else Inf)
    })
    rows[[i]] <- do.call(rbind,cols)
  }
  ans <- do.call(rbind,rows)
  stopifnot(nrow(ans)==90, all(abs(ans$z)<5))
  write.csv(ans,file.path(out,"pilot-comparison.csv"),row.names=FALSE)
}
