# Writes protocol.md from protocol-template.md and the numbers of the sheet.
#
#   Rscript --vanilla fill.R FOLDER
#
# FOLDER holds numbers.csv and by-relation.csv, written by run.R (PART=A is enough). {{name}} in the template is an entry of
# numbers.csv or of seen.csv (numbers that do not come from the sheet: what earlier tests of the code showed).
# It stops if a name is unknown, or if an entry claim_... is FALSE: then a sentence of the protocol does not fit this sheet.
args <- commandArgs(TRUE)
if (!length(args)) stop("Name the folder with numbers.csv: Rscript --vanilla fill.R FOLDER")
self <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L]), fixed = TRUE)
here <- function(file) file.path(dirname(self), file)
read <- function(file) utils::read.csv(file, colClasses = "character", encoding = "UTF-8")
numbers <- read(file.path(args[1L], "numbers.csv"))
wrong <- numbers[grepl("^claim_", numbers$name) & numbers$value != "TRUE", ]
if (nrow(wrong)) stop("The protocol says something that does not hold in this sheet: ", paste(wrong$what, collapse = "; "), ". Change the template.", call. = FALSE)
numbers <- rbind(numbers[c("name", "value")], read(here("seen.csv"))[c("name", "value")])

short <- function(x, digits) { t <- sub("^(-?)0\\.", "\\1.", formatC(as.numeric(x), format = "f", digits = digits)); ifelse(grepl("^-?\\.?0+$", t), "0", t) }
r <- read(file.path(args[1L], "by-relation.csv"))
table_relations <- c("| Relation | Start | Tests that can miss | p | Added | A | B | Above .025 |", "|---|---|---|---|---|---|---|---|",
  sprintf("| `%s` | %s | %s of %s | %s | %s | %s | %s | %s |", r$relation, r$start_behavior, r$can_miss, r$tests, short(r$p, 2), short(r$added, 3), short(r$floor_coverage, 3), short(r$floor_domains, 3), ifelse(r$warn == "TRUE", "yes", "")))
numbers <- rbind(numbers, data.frame(name = "table_relations", value = paste(table_relations, collapse = "\n")))

text <- paste(readLines(here("protocol-template.md"), encoding = "UTF-8"), collapse = "\n")
names <- unique(gsub("[{}]", "", regmatches(text, gregexpr("\\{\\{[a-z0-9_]+\\}\\}", text))[[1L]]))
unknown <- setdiff(names, numbers$name)
if (length(unknown)) stop("No number for: ", paste(unknown, collapse = ", "), call. = FALSE)
for (n in names) text <- gsub(paste0("{{", n, "}}"), numbers$value[match(n, numbers$name)], text, fixed = TRUE)
if (grepl("{{", text, fixed = TRUE)) stop("A name in the template is not written as {{name}}.", call. = FALSE)
out <- file(here("protocol.md"), "wb")
writeLines(enc2utf8(paste0("<!-- Written by fill.R from protocol-template.md. Edit the template, not this file. -->\n\n", text)), out, useBytes = TRUE)
close(out)
cat(length(names), "numbers written into protocol.md\n")
