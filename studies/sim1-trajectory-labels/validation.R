trajectory_paths <- list(improving=c(.20,.17,.14,.11,.08,.05),
                         tapering=c(.20,.12,.06,.05,.05,.05),
                         stable=rep(.12,6), worsening=c(.05,.08,.11,.14,.17,.20))

v12_rule <- function(annual, mae, h) {
  early <- rowMeans(annual[,1:2]); late <- rowMeans(annual[,5:6])
  level <- rowMeans(annual)
  drift <- rowMeans(mae[,5:6])-rowMeans(mae[,1:2])
  ans <- rep("unclassified",length(level))
  ans[level>h & late>0 & late-early >= -h & drift<=.02] <- "improving"
  ans[level>h & late>0 & late<early-h & drift<=.04] <- "tapering"
  ans[abs(level)<=h & abs(late)<=h] <- "stable"
  ans[level< -h & late< -h & drift>.02] <- "worsening"
  ans
}

simulate_cell <- function(g,B=1000L,J=8L) {
  set.seed(g$seed)
  n <- B*J
  founder_error <- rnorm(n,0,g$founder_se)
  offset <- trajectory_paths[[g$truth]]
  # Normal linear combinations give the exact distribution of equally weighted primary samples.
  k <- g$reused
  primary_sd <- sqrt(8*g$se^2+g$tau^2)
  shared_sum <- rnorm(n,0,sqrt(k)*primary_sd)
  as_program <- function(x) rowMeans(matrix(x,nrow=B,ncol=J))
  annual <- mae <- fresh_mae <- matrix(0,B,6)
  pct <- rep(0,B)
  names_out <- c("hq_positive","hq_signed","positive_scaled","signed_scaled","log_bf","bf_scaled",
                 "mae","mse","fresh_mae","pooled_gain","fresh_gain","fresh_squared_gain")
  averages <- matrix(0,B,length(names_out),dimnames=list(NULL,names_out))
  for(t in 1:6) {
    pubs <- if(t>3) g$late_frequency else 1L
    a <- g$signal+offset[t]+founder_error
    a0 <- g$signal+offset[1]+founder_error
    for (p in seq_len(pubs)) {
      fresh_sum <- rnorm(n,0,sqrt(8-k)*primary_sd)
      y <- g$signal+(shared_sum+fresh_sum)/8
      yf <- g$signal+fresh_sum/(8-k)
      s <- qtp_score(y,g$se,a,g$founder_se)
      fresh_se <- sqrt(8/(8-k))*g$se
      gain <- qtp_compare(y,g$se,a0,a)
      gain_f <- qtp_compare(yf,fresh_se,a0,a)
      annual[,t] <- annual[,t]+as_program(s$signed_scaled)
      mae[,t] <- mae[,t]+as_program(abs(y-a))/pubs
      fresh_mae[,t] <- fresh_mae[,t]+as_program(abs(yf-a))/pubs
      for (nm in names_out[1:6]) averages[,nm] <- averages[,nm]+as_program(s[[nm]])/(6*pubs)
      others <- list(mae=abs(y-a),mse=(y-a)^2,fresh_mae=abs(yf-a),
                     pooled_gain=gain$log_lr_revised_vs_predecessor,
                     fresh_gain=gain_f$log_lr_revised_vs_predecessor,
                     fresh_squared_gain=gain_f$squared_error_gain)
      for(nm in names(others)) averages[,nm] <- averages[,nm]+as_program(others[[nm]])/(6*pubs)
    }
  }
  pct <- rowMeans(annual[,2:6]>=0)
  early <- rowMeans(fresh_mae[,1:2]); mid <- rowMeans(fresh_mae[,3:4]); late <- rowMeans(fresh_mae[,5:6])
  cal <- ifelse(abs(late-early)<=.03,"stable",ifelse(late-early>.03,"worsening",
                 ifelse(mid-late<.025,"tapering","improving")))
  rules <- list(v12_low=v12_rule(annual,mae,.0025),v12_primary=v12_rule(annual,mae,.005),
                v12_high=v12_rule(annual,mae,.01),calibration=cal)
  levels <- c(names(trajectory_paths),"unclassified")
  counts <- do.call(rbind,lapply(names(rules),function(nm){
    counts <- as.integer(table(factor(rules[[nm]],levels=levels)))
    prop <- counts/B
    data.frame(cell=g$cell,truth=g$truth,method=nm,predicted=levels,count=counts,
               probability=prop,mcse=sqrt(prop*(1-prop)/B))
  }))
  values <- cbind(averages, cumulative_signed=J*rowSums(annual), nondecreasing=pct,
                  legacy_progressive=as.numeric(pct>=.90),
                  fresh_mae_change=late-early,
                  paired_accuracy_gain=as.numeric(cal==g$truth)-as.numeric(rules$v12_primary==g$truth))
  metrics <- data.frame(cell=g$cell,measure=colnames(values),mean=colMeans(values),
                        mcse=apply(values,2,sd)/sqrt(B),row.names=NULL)
  list(metrics=metrics,counts=counts)
}

run_validation <- function(out) {
  grid <- expand.grid(signal=c(.20,.50),se=c(.05,.15),founder_se=c(.03,.15),
                      tau=c(0,.08),late_frequency=c(1L,3L),reused=c(0L,4L),
                      truth=names(trajectory_paths),stringsAsFactors=FALSE)
  grid$cell <- seq_len(nrow(grid))
  grid$seed <- 270000L+grid$cell
  grid$programs <- 1000L
  write.csv(grid,file.path(out,"config.csv"),row.names=FALSE)
  results <- lapply(grid$cell,function(i) simulate_cell(grid[i,],grid$programs[i]))
  metrics <- do.call(rbind,lapply(results,"[[","metrics"))
  counts <- do.call(rbind,lapply(results,"[[","counts"))
  stopifnot(all(aggregate(count~cell+method,counts,sum)$count==1000L),all(is.finite(metrics$mean)))
  write.csv(metrics,file.path(out,"metrics.csv"),row.names=FALSE)
  write.csv(counts,file.path(out,"classification.csv"),row.names=FALSE)
  # Equal weighting of independent design cells; MCSE for the fixed-grid average.
  groups <- split(counts,interaction(counts$truth,counts$method,counts$predicted,drop=TRUE))
  summary <- do.call(rbind,lapply(groups,function(x) data.frame(truth=x$truth[1],method=x$method[1],
           predicted=x$predicted[1],mean=mean(x$probability),mcse=sqrt(sum(x$mcse^2))/nrow(x))))
  write.csv(summary,file.path(out,"classification-summary.csv"),row.names=FALSE)
  joined <- merge(metrics,grid[c("cell","truth")])
  groups <- split(joined,interaction(joined$truth,joined$measure,drop=TRUE))
  overall <- do.call(rbind,lapply(groups,function(x) data.frame(truth=x$truth[1],measure=x$measure[1],
                   mean=mean(x$mean),mcse=sqrt(sum(x$mcse^2))/nrow(x))))
  write.csv(overall,file.path(out,"metric-summary.csv"),row.names=FALSE)
  print(subset(summary,truth==predicted & method %in% c("v12_primary","calibration")),row.names=FALSE)
  print(subset(overall,measure=="legacy_progressive"),row.names=FALSE)
}
