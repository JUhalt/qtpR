# Provenance of a run: which qtpR code ran, from which commit, with which extension code.
# Stored in run-manifest.rds and in every cell file; report.R refuses mixed values.

md5_text <- function(x) {
  f <- tempfile(fileext = ".txt")
  on.exit(unlink(f))
  writeLines(enc2utf8(x), f, useBytes = TRUE)
  unname(tools::md5sum(f))
}

deparse_object <- function(x) paste(deparse(x, control = c("keepNA", "keepInteger", "showAttributes")), collapse = "\n")

# md5 over the deparsed code of every object in the loaded qtpR namespace: identical for any
# two installations of the same R sources, different as soon as any function differs.
ns_fingerprint <- function() {
  ns <- asNamespace("qtpR")
  nms <- sort(grep("^\\.__|^\\.packageName$", ls(ns, all.names = TRUE), value = TRUE, invert = TRUE))
  md5_text(vapply(nms, function(n) paste0(n, "\n", deparse_object(get(n, envir = ns))), ""))
}

# md5 over the md5s of a set of files (named by base name, sorted).
files_md5 <- function(files) {
  files <- sort(files)
  if (!length(files)) return(NA_character_)
  md5_text(paste(basename(files), unname(tools::md5sum(files))))
}

git_cmd <- function(dir, ...) {
  out <- tryCatch(suppressWarnings(system2("git", c("-C", shQuote(dir), ...), stdout = TRUE, stderr = FALSE)),
                  error = function(e) NULL)
  if (is.null(out) || !is.null(attr(out, "status"))) NULL else out
}

# Commit SHA of a checkout: git if available, otherwise read .git directly.
git_sha <- function(dir) {
  out <- git_cmd(dir, "rev-parse", "HEAD")
  if (length(out)) return(out[1])
  head <- file.path(dir, ".git", "HEAD")
  if (!file.exists(head)) return(NA_character_)
  h <- readLines(head, warn = FALSE)[1]
  if (!startsWith(h, "ref: ")) return(h)
  ref <- sub("^ref: ", "", h)
  f <- file.path(dir, ".git", ref)
  if (file.exists(f)) return(readLines(f, warn = FALSE)[1])
  packed <- file.path(dir, ".git", "packed-refs")
  if (file.exists(packed)) {
    p <- grep(paste0(" ", ref, "$"), readLines(packed, warn = FALSE), value = TRUE)
    if (length(p)) return(sub(" .*$", "", p[1]))
  }
  NA_character_
}

# Does the loaded qtpR namespace contain exactly the code of pkg_src/R/*.R?
build_matches_source <- function(pkg_src) {
  files <- list.files(file.path(pkg_src, "R"), "\\.[Rr]$", full.names = TRUE)
  if (!length(files)) return(list(ok = NA, detail = "no R/ files in --pkg-src"))
  e <- new.env(parent = globalenv())
  ok <- tryCatch({ for (f in sort(files)) sys.source(f, envir = e, keep.source = FALSE); TRUE },
                 error = function(err) conditionMessage(err))
  if (!isTRUE(ok)) return(list(ok = FALSE, detail = paste("cannot parse --pkg-src R files:", ok)))
  ns <- asNamespace("qtpR")
  src <- sort(grep("^\\.__|^\\.packageName$", ls(e, all.names = TRUE), value = TRUE, invert = TRUE))
  inst <- sort(grep("^\\.__|^\\.packageName$", ls(ns, all.names = TRUE), value = TRUE, invert = TRUE))
  missing <- setdiff(src, inst); extra <- setdiff(inst, src)
  common <- intersect(src, inst)
  diff <- common[!vapply(common, function(n) identical(deparse_object(get(n, envir = e)),
                                                       deparse_object(get(n, envir = ns))), TRUE)]
  ok <- !length(missing) && !length(extra) && !length(diff)
  list(ok = ok, detail = if (ok) sprintf("all %d objects identical", length(common)) else
    sprintf("differs: %s", paste(head(c(diff, missing, extra), 8), collapse = ", ")))
}

provenance <- function(pkg_src, here) {
  qv <- as.character(utils::packageVersion("qtpR"))
  qpath <- dirname(dirname(system.file("DESCRIPTION", package = "qtpR")))
  src <- list(path = NA_character_, sha = NA_character_, dirty = NA, src_md5 = NA_character_,
              build_matches = NA, build_detail = "no --pkg-src given and no enclosing qtpR checkout found")
  if (!is.na(pkg_src)) {
    st <- git_cmd(pkg_src, "status", "--porcelain", "--", "R", "DESCRIPTION", "NAMESPACE")
    bm <- build_matches_source(pkg_src)
    src <- list(path = normalizePath(pkg_src, winslash = "/"), sha = git_sha(pkg_src),
                dirty = if (is.null(st)) NA else length(st) > 0L,
                src_md5 = files_md5(list.files(file.path(pkg_src, "R"), "\\.[Rr]$", full.names = TRUE)),
                build_matches = bm$ok, build_detail = bm$detail)
  }
  ext_files <- c(list.files(file.path(here, "R"), "\\.R$", full.names = TRUE),
                 file.path(here, c("run.R", "report.R")),
                 list.files(file.path(here, "config"), "\\.R$", full.names = TRUE))
  list(qtpR_version = qv, qtpR_library = qpath, ns_fingerprint = ns_fingerprint(),
       pkg_src = src$path, git_sha = src$sha, git_dirty = src$dirty, src_md5 = src$src_md5,
       build_matches_source = src$build_matches, build_detail = src$build_detail,
       ext_md5 = files_md5(ext_files[file.exists(ext_files)]),
       R_version = R.version.string, platform = R.version$platform)
}

# Folders that cloud clients synchronize: refuse them for outputs (about 2 GB, thousands of
# files written by concurrent processes).
looks_synced <- function(path) {
  grepl("onedrive|dropbox|icloud|google ?drive|box sync|nextcloud|owncloud|mega(sync)?/",
        tolower(normalizePath(path, winslash = "/", mustWork = FALSE)))
}

default_out <- function(config) {
  base <- if (.Platform$OS.type == "windows" && nzchar(Sys.getenv("LOCALAPPDATA")))
    file.path(Sys.getenv("LOCALAPPDATA"), "qtpR-sim2-validation") else
    tools::R_user_dir("qtpR-sim2-validation", "data")
  file.path(base, config)
}

# Enclosing qtpR source checkout of this folder (studies/sim2-validation -> repo root).
find_pkg_src <- function(here) {
  root <- normalizePath(file.path(here, "..", ".."), winslash = "/", mustWork = FALSE)
  d <- file.path(root, "DESCRIPTION")
  if (file.exists(d) && any(grepl("^Package: *qtpR", readLines(d, warn = FALSE)))) root else NA_character_
}
