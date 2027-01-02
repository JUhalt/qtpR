#!/bin/sh
# Check the package on a computer of your own, as the full CI set does:
# macOS, Linux, or an older R such as the declared minimum (R 4.5). Use it
# before a release, in place of or beside the hand-started CI run, which
# spends the repository's limited Actions minutes.
#
# It builds the package from the last commit (uncommitted changes are left
# out, so commit first) and runs R CMD check --as-cran with the settings of
# .github/workflows/R-CMD-check.yaml, and passes only on "Status: OK": a
# NOTE, WARNING or ERROR fails it, as in the CI jobs. It also runs the tests
# that are skipped on CRAN. It installs nothing.
# It leaves out the PDF manual and the incoming checks of CRAN. Before a
# submission, also send the built file to win-builder (R-devel).
# It does not test links: run `Rscript tools/check-links.R` as well.
#
# Usage, from the top folder of a clone of the repository:
#   sh tools/check-release.sh               # the R on the PATH
#   R=R-4.5.0 sh tools/check-release.sh     # another R, e.g. one added with rig
#
# It needs R, pandoc (for the vignettes), the packages in Suggests of
# DESCRIPTION, commonmark and xml2 (R checks NEWS.md only with these two)
# and, with R before 4.6, qpdf. It lists what is missing and stops.
set -eu

R="${R:-R}"
top=$(cd "$(dirname "$0")/.." && pwd)
if [ ! -f "$top/DESCRIPTION" ]; then
  echo "Run this script from a clone of the repository." >&2
  exit 2
fi
work=$(mktemp -d "${TMPDIR:-/tmp}/qtpR-check.XXXXXX")

# What is missing, if anything. Nothing is installed.
cat > "$work/deps.R" <<'EOF'
d <- read.dcf(file.path(Sys.getenv("QTPR_TOP"), "DESCRIPTION"),
              fields = c("Depends", "Imports", "Suggests"))
need <- trimws(unlist(strsplit(paste(d[!is.na(d)], collapse = ","), ",")))
need <- need[nzchar(need) & !grepl("^R[ (]", need)]
pkg <- trimws(sub("\\(.*", "", need))
min <- ifelse(grepl(">=", need), trimws(sub(".*>=\\s*([^)]*)\\).*", "\\1", need)), NA)
base <- rownames(installed.packages(priority = "base"))
ok <- vapply(seq_along(pkg), function(i) {
  if (pkg[i] %in% base) return(TRUE)
  if (!requireNamespace(pkg[i], quietly = TRUE)) return(FALSE)
  is.na(min[i]) || utils::packageVersion(pkg[i]) >= min[i]
}, logical(1))
missing <- need[!ok]
r_min <- sub(".*>=\\s*([^)]*)\\).*", "\\1", grep("^R[ (]", trimws(unlist(strsplit(d[1], ","))), value = TRUE))
if (length(r_min) && getRversion() < r_min) missing <- c(missing, paste0("R >= ", r_min))
if (requireNamespace("rmarkdown", quietly = TRUE) && !rmarkdown::pandoc_available("1.12.3"))
  missing <- c(missing, "pandoc (for the vignettes)")
# Before R 4.6, R CMD check --as-cran gives a WARNING without qpdf whenever
# the package has an inst/doc folder (built vignettes), PDFs or not: so in R's
# check.R from 4.2.3 to 4.5.0, and seen here on R 4.2.3. That includes the
# declared minimum, R 4.5.0. R 4.6.2 asks for qpdf only when there are PDFs,
# and this package has none.
if (getRversion() < "4.6.0" && !nzchar(Sys.which(Sys.getenv("R_QPDF", "qpdf"))))
  missing <- c(missing, "qpdf (R CMD check --as-cran asks for it before R 4.6)")
for (p in c("commonmark", "xml2")) if (!requireNamespace(p, quietly = TRUE))
  missing <- c(missing, paste(p, "(to check NEWS.md)"))
if (length(missing)) {
  cat("Missing:", paste(missing, collapse = ", "), "\n")
  quit(save = "no", status = 3)
}
cat(R.version.string, "on", R.version$platform, "\n")
EOF
if ! QTPR_TOP="$top" "$R" --vanilla -s -f "$work/deps.R"; then
  echo "Install what is listed above, then run this script again. Work folder: $work" >&2
  exit 3
fi

# The package is built from an exact copy of the last commit (git archive),
# so that uncommitted changes, untracked files and the .git entry of a git
# worktree do not enter the check. Outside a git clone, the folder is built,
# and git is not called at all (on a Mac without the command line tools,
# calling git opens an installation dialog).
cd "$work"
if [ -e "$top/.git" ] && commit=$(git -C "$top" rev-parse --short HEAD 2>/dev/null); then
  dirty=$(git -C "$top" status --porcelain | grep -c . || true)
  echo "Commit $commit (not included: $dirty uncommitted or untracked files)"
  mkdir qtpR
  (cd qtpR && git -C "$top" archive --format=tar HEAD | tar -xf -)
  src=qtpR
else
  echo "Not a git clone: the folder is checked as it is."
  src=$top
fi

echo "Building ..."
if ! "$R" CMD build --no-manual "$src" > build.log 2>&1; then
  cat build.log
  echo "The build failed. Log: $work/build.log" >&2
  exit 1
fi
tarball=$(ls qtpR_*.tar.gz)

# The settings of the CI jobs: no checks that need a web service, and the
# tests that are skipped on CRAN run too.
echo "Checking $tarball ..."
_R_CHECK_CRAN_INCOMING_=false \
_R_CHECK_CRAN_INCOMING_REMOTE_=false \
_R_CHECK_SYSTEM_CLOCK_=false \
NOT_CRAN=true \
  "$R" CMD check --no-manual --as-cran "$tarball" > check.log 2>&1 || true

status=$(grep -E "^Status:" check.log | tail -n 1 || true)
# A finding is either at the end of a "checking ..." line or, for some
# checks, on a line of its own; the line after it says what it is.
grep -nE -A 1 "(\.\.\. |^ ?)(NOTE|WARNING|ERROR)[[:space:]]*$" check.log || true
echo "${status:-No status line: the check stopped early.}"
echo "Full log: $work/check.log (details in $work/qtpR.Rcheck/)"
if [ "$status" = "Status: OK" ]; then
  exit 0
fi
exit 1
