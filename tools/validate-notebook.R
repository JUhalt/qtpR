# Run from the checkout: Rscript tools/validate-notebook.R path/to/Data
# Requires the V6 notebook's analysis and rendering dependencies.
validate_notebook <- function(directory) {
  archive <- normalizePath(directory, mustWork=TRUE)
  root <- normalizePath(".", mustWork=TRUE)
  expected <- c("tpb_meta_processed_v5.csv", "progressiveness_by_year_v5.csv",
                "tq_by_meta_analysis_v5.csv", "sensitivity_summary_v5.csv")
  notebook <- file.path(archive, "QTP_Analysis_V6.Rmd")
  workbook <- file.path(archive, "tpb_meta.xlsx")
  stopifnot(all(file.exists(c(notebook,workbook,file.path(archive,expected)))))
  scratch <- tempfile("qtp-notebook-")
  dir.create(scratch)
  old <- setwd(scratch)
  on.exit(setwd(old),add=TRUE)
  stopifnot(file.copy(workbook,"tpb_meta.xlsx"))
  text <- readLines(notebook, encoding="UTF-8",warn=FALSE)
  starts <- grep("^`{3}\\{r[ ,}]",text)
  ends <- grep("^`{3}[[:space:]]*$",text)
  env <- new.env(parent=globalenv())
  for (start in starts) {
    end <- ends[ends>start][1L]
    if (is.na(end)) stop("Unclosed R chunk at line ",start)
    lines <- text[seq.int(start+1L,end-1L)]
    eval(parse(text=lines,encoding="UTF-8"),env)
  }
  for (file in expected) {
    archived <- utils::read.csv(file.path(archive,file))
    rerun <- utils::read.csv(file)
    result <- all.equal(archived,rerun,tolerance=1e-9)
    if (!isTRUE(result)) stop(file,": ",paste(result,collapse="; "))
  }
  x <- utils::read.csv(expected[1L])
  source(file.path(root,"R","qtp.R"),local=TRUE)
  source(file.path(root,"R","program.R"),local=TRUE)
  with(x, {
    stopifnot(isTRUE(all.equal(qtp_hq(effect_size,se,delta_theory)$hq_positive,HQ_freq_original,tolerance=1e-10)),
              isTRUE(all.equal(qtp_hq(effect_size,se,delta_theory)$hq_signed,HQ_freq_extended,tolerance=1e-10)),
              isTRUE(all.equal(qtp_hq(effect_size,se,delta_theory,delta_se)$log_bf,HQ_bayes,tolerance=1e-10)))
  })
  cat(length(starts),"R chunks executed; four tables and three HQ scores of the package agree.\n")
}
validate_notebook(commandArgs(trailingOnly=TRUE)[1L])
