# Check every link and DOI in DESCRIPTION, the help pages, README, NEWS, the
# vignettes and the citation file with R's own checker. The CRAN incoming
# check does the same, but tools/check-release.sh and the CI jobs leave out
# whatever needs the internet. Run it before a release, from the top folder:
#
#   Rscript tools/check-links.R
#
# It needs an internet connection and exits with status 1 when a link fails.
# ORCID refuses automatic requests (403), so that address is only listed.
urls <- tools:::url_db_from_package_sources(".")
dois <- tools:::doi_db_from_package_sources(".")
if (!nrow(urls)) stop("No link found. Run this from the top folder of the repository.")
cat(length(unique(urls$URL)), "addresses and", length(unique(dois$DOI)), "DOIs\n")
show <- function(x, what) {
  text <- function(col) vapply(x[[col]], paste, "", collapse = "; ")
  cat(sprintf("%s\n  in %s: %s %s\n", text(what), text("From"), text("Status"), text("Message")), sep = "")
}
url_bad <- tools:::check_url_db(urls, parallel = TRUE)
doi_bad <- tools:::check_doi_db(dois)
known <- grepl("^https://orcid\\.org/", url_bad$URL) & url_bad$Status == "403"
if (any(known)) cat("Not checked, open by hand:", url_bad$URL[known], "\n")
url_bad <- url_bad[!known, , drop = FALSE]
if (nrow(url_bad)) show(url_bad, "URL")
if (nrow(doi_bad)) show(doi_bad, "DOI")
if (nrow(url_bad) + nrow(doi_bad)) quit(save = "no", status = 1)
cat("All links work.\n")
