# Makes inst/extdata/inequality-beta.csv: later estimates of the parameter beta
# of inequality aversion, one row per article and setting.
#
#   Rscript data-raw/inequality-beta.R <folder with raw_dataset.csv>
#
# Source: Nunnari, S., & Pozzi, M. (2026). Replication package for
# "Meta-analysis of distributional preferences" [Data set]. Zenodo, CC BY 4.0.
# https://doi.org/10.5281/zenodo.20206066 (3-replication-package.zip, data/raw_dataset.csv).
# The rules are those of studies/theory-numbers/protocol.md, section 3: every
# kind of average and no medians, no imputed SEs, and the code 9999 (not
# estimated) left out. We changed the data: estimates of one article are
# averaged, with the mean of their SEs, and the names are shortened.

d <- read.csv2(file.path(commandArgs(trailingOnly = TRUE)[1], "raw_dataset.csv"), fileEncoding = "UTF-8-BOM",
               colClasses = "character", check.names = FALSE)
d <- d[nzchar(trimws(d$paper_id)) & d$beta != "9999" & d$SE_Type == "Reported" & d$is_median != "1", ]
title <- gsub("[^a-z0-9]", "", tolower(d$paper_title))
d$year <- ave(as.integer(d$year_published), title, FUN = min)
surname <- function(x) {
  x <- trimws(gsub("[[:space:]\u00a0]+", " ", x))
  x <- ifelse(grepl("^boris van leeuwen", x), "van Leeuwen", sub(".* ", "", x))
  sub("^([a-z])(?!an )", "\\U\\1", x, perl = TRUE)
}
d$source_id <- vapply(strsplit(sub(" and ", ", ", d$authors), ",[[:space:]]*"), function(a) {
  s <- surname(a)
  if (length(s) > 2L) paste(s[1], "et al.") else paste(s, collapse = " & ")
}, "")
# Names as the articles print them
for (fix in list(c("van Leeuwen & Alger", "Alger & van Leeuwen"), c("Rodriguez-lara", "Rodriguez-Lara"), c("^Melo", "de Melo")))
  d$source_id <- sub(fix[1], fix[2], d$source_id)
d$source_id <- paste0(d$source_id, " (", d$year, ")")
d$setting <- ifelse(d$strategic_beta == "1", "games", "individual decisions")
d$estimate <- as.numeric(d$beta)
d$se <- as.numeric(d$beta_se)
stopifnot(tapply(title, d$source_id, function(x) length(unique(x))) == 1)
out <- aggregate(cbind(estimate, se) ~ source_id + setting + year, d, mean)
out$averaged <- aggregate(estimate ~ source_id + setting + year, d, length)$estimate
out <- out[order(out$setting, out$year, out$source_id), ]
out[c("estimate", "se")] <- lapply(out[c("estimate", "se")], function(x) as.numeric(formatC(x, digits = 5, format = "f")))
write.csv(out, "inst/extdata/inequality-beta.csv", row.names = FALSE, quote = 1)
