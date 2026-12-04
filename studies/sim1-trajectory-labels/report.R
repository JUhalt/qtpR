# From repository root, after run.R. Summaries average equally across design cells.
out <- if (length(commandArgs(TRUE))) commandArgs(TRUE)[1] else "studies/sim1-trajectory-labels/outputs"
grid <- read.csv(file.path(out,"config.csv"))
m <- merge(read.csv(file.path(out,"metrics.csv")), grid, by="cell")
d <- subset(m, truth=="stable" & measure=="legacy_progressive")
factors <- c("signal","se","founder_se","tau","late_frequency","reused")
contrasts <- do.call(rbind,lapply(factors,function(nm) {
  groups <- split(d,d[[nm]])
  a <- groups[[1]]
  b <- groups[[2]]
  data.frame(factor=nm, low=a[[nm]][1], high=b[[nm]][1], low_rate=mean(a$mean),
             high_rate=mean(b$mean),difference=mean(b$mean)-mean(a$mean),
             mcse=sqrt(sum(a$mcse^2)/nrow(a)^2+sum(b$mcse^2)/nrow(b)^2))
}))
write.csv(contrasts,file.path(out,"stable-factor-contrasts.csv"),row.names=FALSE)
x <- read.csv(file.path(out,"classification-summary.csv"))
x <- subset(x,truth==predicted & method %in% c("calibration","v12_primary"))
truth <- c("improving","tapering","stable","worsening")
png(file.path(out,"trajectory-recovery.png"),width=1000,height=560,res=115)
par(mar=c(4.5,7,3,1))
cols <- c("#245779","#be5827")
plot(NA,xlim=c(0,100),ylim=c(.5,4.5),yaxt="n",xlab="Correctly classified programs (%)",
     ylab="",main="Recognition of independently specified prediction-error trajectories",bty="n")
axis(2,at=4:1,labels=truth,las=1)
for (i in 1:2) {
  v <- subset(x,method==c("v12_primary","calibration")[i])
  y <- 5-match(v$truth,truth)+c(.10,-.10)[i]
  points(100*v$mean,y,col=cols[i],pch=c(16,17)[i],cex=1.25)
  segments(100*(v$mean-1.96*v$mcse),y,100*(v$mean+1.96*v$mcse),y,col=cols[i])
}
legend("bottomright",legend=c("V12 Table 1 operationalization","Fresh-sample MAE rule"),
       col=cols,pch=c(16,17),bty="n",cex=.85)
invisible(dev.off())
print(contrasts,row.names=FALSE)
