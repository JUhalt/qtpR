# Run from the source root: Rscript tools/reproduce.R path/to/Data
source("R/qtp.R")
d <- commandArgs(trailingOnly = TRUE)[1]
raw <- read.csv(file.path(d, "tpb_meta_processed_v5.csv"))
s <- with(raw, qtp_score(effect_size, se, delta_theory, delta_se))
columns <- c(hq_positive="HQ_freq_original", hq_signed="HQ_freq_extended",
             positive_scaled="HQ_freq_orig_norm", signed_scaled="HQ_freq_ext_norm",
             log_bf="HQ_bayes", bf_scaled="HQ_bayes_norm")
for (nm in names(columns)) {
  reference <- raw[[columns[[nm]]]]
  stopifnot(identical(is.na(reference),is.na(s[[nm]])),
            isTRUE(all.equal(reference,s[[nm]],tolerance=1e-10)))
}
print(c(rows=nrow(raw), sources=length(unique(raw$meta_id)), scored=sum(!is.na(s$hq_signed))))
print(with(s,c(TQ_signed=sum(signed_scaled,na.rm=TRUE),TQ_bayes=sum(bf_scaled,na.rm=TRUE))))
print(with(raw, table(original_metric=effect_type_original, useNA="ifany")))
print(with(raw, table(zones=freq_zone,useNA="ifany")))
yearly <- qtp_periods(raw$year,s$signed_scaled)
print(yearly)
archived <- read.csv(file.path(d, "progressiveness_by_year_v5.csv"))
stopifnot(identical(yearly$year, archived$year))
totals <- archived$TQ_freq_ext_year
k <- ceiling(length(totals)/2)
print(c(legacy_ratio=mean(totals[k:length(totals)])/mean(totals[1:k]),
        disjoint_ratio=mean(totals[(k+1):length(totals)])/mean(totals[1:k])))
held <- raw$year > raw$delta_year
print(c(later_rows=sum(held,na.rm=TRUE), later_TQ=sum(s$signed_scaled[held],na.rm=TRUE)))
print(c(converted_with_ci=sum(raw$effect_type_original %in% c("d","g") &
                                complete.cases(raw[c("CI_lower","CI_upper")]))))
g <- which(raw$effect_type_original == "g")
to_r <- function(g) g / sqrt(g^2 + 4)
se2 <- raw$se
se2[g] <- (to_r(raw$CI_upper[g]) - to_r(raw$CI_lower[g])) / 3.92
# Also propagate the changed uncertainty into the historical anchor prior.
ordered <- order(raw$relation, raw$year, seq_len(nrow(raw)))
valid <- ordered[complete.cases(raw[ordered, c("effect_size", "se")])]
anchor <- valid[match(raw$relation, raw$relation[valid])]
stopifnot(isTRUE(all.equal(raw$delta_theory, raw$effect_size[anchor])),
          isTRUE(all.equal(raw$delta_se, raw$se[anchor])))
alt <- qtp_score(raw$effect_size, se2, raw$delta_theory, se2[anchor])
print(c(ci_endpoint_signed=sum(alt$signed_scaled,na.rm=TRUE),
        ci_endpoint_bayes=sum(alt$bf_scaled,na.rm=TRUE)))
cat("Rows from later independent publications require primary-study overlap checks.\n")
