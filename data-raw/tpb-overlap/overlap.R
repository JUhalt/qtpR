# Overlap of primary studies between the meta-analyses in inst/extdata/tpb.csv.
#
# Run from the top folder of the repository, after match.py:
#   Rscript --vanilla data-raw/tpb-overlap/overlap.R
#
# Reads   studies.csv, uncertain.csv (match.py), printed-k.csv,
#         inst/extdata/tpb.csv
# Writes  overlap-pairs.csv     one line per relation and pair of meta-analyses
#         overlap-summary.csv   one line per relation, set of lists and reading
#                               of the uncertain matches
#         founder-overlap.csv   one line per scored row of the example fit
#         consequences.csv      the example's results without the rows that
#                               share papers with their founding source
#
# Measure. Let review a be the unweighted mean of k_a study effects
# y_i = mu + e_i, where e_i holds the sampling error and the deviation of the
# true effect from mu. With independent e_i of equal variance v and s shared
# studies,
#   cov(mean_a, mean_b) = s v / (k_a k_b),  var(mean_a) = v / k_a, so
#   cor(mean_a, mean_b) = s / sqrt(k_a k_b).
# This describes the errors that come from the choice of studies only. It is
# an approximation: weights by precision, several effects per paper, shared
# papers that gave two reviews different samples, and papers on the same
# participants can make the true correlation higher or lower.
#
# For n standardized review errors with correlation matrix R, each weighted
# equally, the variance of their mean is sum(R) / n^2. With independent errors
# it would be 1 / n. So n_effective = n^2 / sum(R), and se_factor =
# sqrt(n / n_effective) says how much too small an SE is that takes the
# reviews as independent.
#
# The unit is the paper. Where a review does not say which papers gave a
# relation, all papers of its list are used ("whole list"). Their number can be
# far above the number of effects that the review pooled (printed-k.csv). A
# paper gives at least one effect, so the shared papers of a relation cannot be
# more than that number. What rests on a whole list is overlap that is
# possible, not overlap that was seen.

here <- file.path("data-raw", "tpb-overlap")
relations <- c("Att_to_Int", "SN_to_Int", "PBC_to_Int", "Int_to_Beh")
read <- function(path) utils::read.csv(path, colClasses = "character", encoding = "UTF-8", na.strings = character())
write <- function(x, name) utils::write.csv(x, file.path(here, name), row.names = FALSE, quote = FALSE, na = "")

studies <- read(file.path(here, "studies.csv"))
unsure <- read(file.path(here, "uncertain.csv"))
printed <- read(file.path(here, "printed-k.csv"))
sheet <- read(file.path("inst", "extdata", "tpb.csv"))

# Keys when the uncertain matches are read as different papers
id <- c("source_id", "study_key", "authors", "year", "suffix", "label")
at <- match(do.call(paste, c(unsure[id], sep = "\r")), do.call(paste, c(studies[id], sep = "\r")))
stopifnot(!anyNA(at))
studies$key_different <- studies$study_key
studies$key_different[at] <- unsure$key_if_different

# Lists far from the set that was pooled: two name fewer than 60% of the
# publications, one names all 34 reviewed articles although 21 were pooled.
poor_lists <- c("McDermott2015", "Rich2015", "Riebl2015")
# The paper says that every listed study gave the relation
all_gave <- list(Cooke2016 = c("Att_to_Int", "SN_to_Int"), Andrew2016 = "Int_to_Beh", McEachan2011 = "Int_to_Beh")

tokens <- strsplit(studies$relations, "; ", fixed = TRUE)
has <- function(what) vapply(tokens, function(x) what %in% x, NA)

# Papers of one source in one relation (relation NULL: the whole list)
papers <- function(source, relation, key = "study_key") {
  own <- studies$source_id == source
  if (is.null(relation)) return(unique(studies[[key]][own]))
  if (any(own & has(relation))) own <- own & has(relation)
  else own <- own & !has(paste("not", relation))
  unique(studies[[key]][own])
}
membership <- function(source, relation) {
  own <- studies$source_id == source
  if (any(own & has(relation))) "stated"
  else if (relation %in% all_gave[[source]]) "stated (all gave it)"
  else "whole list"
}
# The number of effects that a review with a whole list pooled for a relation
cap <- function(source, relation) {
  if (membership(source, relation) != "whole list") return(Inf)
  k <- as.numeric(printed$printed_k[printed$source_id == source & printed$relation == relation])
  if (length(k)) k else Inf
}

listed <- unique(studies$source_id)
in_sheet <- lapply(stats::setNames(nm = relations), function(r) unique(sheet$source_id[sheet$relation == r]))
sources <- lapply(in_sheet, intersect, listed)

# Shared papers, k and the matrix of s / sqrt(k_a k_b)
compare <- function(relation, key, who = sources[[relation]]) {
  sets <- lapply(stats::setNames(nm = who), papers, relation, key)
  all <- unique(unlist(sets))
  m <- vapply(sets, function(s) as.integer(all %in% s), integer(length(all)))
  shared <- crossprod(m)
  k <- diag(shared)
  # Inner products of unit vectors: a valid correlation matrix by construction
  list(k = k, shared = shared, rho = shared / sqrt(outer(k, k)), entries = sum(k), distinct = length(all))
}

pairs <- do.call(rbind, lapply(relations, function(r) {
  x <- compare(r, "study_key")
  y <- compare(r, "key_different")
  who <- names(x$k)
  ij <- which(upper.tri(x$shared), arr.ind = TRUE)
  a <- ij[, 1]
  b <- ij[, 2]
  member <- vapply(who, membership, "", r)
  top <- vapply(who, cap, 0, r)
  seen <- member[a] != "whole list" & member[b] != "whole list"
  data.frame(relation = r, source_a = who[a], source_b = who[b], papers_a = x$k[a], papers_b = x$k[b],
             shared_in_lists = x$shared[ij], overlap = ifelse(seen, "seen", "possible"),
             shared_at_most = pmin(x$shared[ij], top[a], top[b]), shared_over_sqrt = round(x$rho[ij], 4),
             shared_in_lists_uncertain_different = y$shared[ij],
             membership_a = member[a], membership_b = member[b],
             poor_list = who[a] %in% poor_lists | who[b] %in% poor_lists, row.names = NULL)
}))
write(pairs, "overlap-pairs.csv")

# Corrected covered area: Pieper et al. (2014), (N - r) / (r c - r)
summary_row <- function(r, uncertain, lists) {
  who <- sources[[r]]
  if (lists == "all but poor lists") who <- setdiff(who, poor_lists)
  if (lists == "stated only") who <- who[vapply(who, membership, "", r) != "whole list"]
  x <- compare(r, if (uncertain == "same") "study_key" else "key_different", who)
  n <- length(who)
  rho <- x$rho[upper.tri(x$rho)]
  top <- which(x$rho * upper.tri(x$rho) == max(rho), arr.ind = TRUE)[1, ]
  data.frame(relation = r, lists = lists, uncertain_matches = uncertain, in_sheet = length(in_sheet[[r]]), reviews = n,
             pairs = length(rho), pairs_sharing = sum(rho > 0), median_rho = round(stats::median(rho), 4),
             mean_rho = round(mean(rho), 4), largest_rho = round(max(rho), 4), largest_pair = paste(who[top], collapse = " & "),
             cca = round((x$entries - x$distinct) / (x$distinct * n - x$distinct), 4),
             n_effective = round(n^2 / sum(x$rho), 2), se_factor = round(sqrt(sum(x$rho) / n), 3))
}
grid <- expand.grid(uncertain = c("same", "different"), lists = c("stated only", "all lists", "all but poor lists"),
                    relation = relations, stringsAsFactors = FALSE)
summaries <- do.call(rbind, Map(summary_row, grid$relation, grid$uncertain, grid$lists))
write(summaries, "overlap-summary.csv")

# ---- Founding sources of the example fit --------------------------------------
# Scored rows: included, with an estimate, an SE and a commitment. A founder
# that shares studies with a later "test" is not independent of it.
pkgload::load_all(".", quiet = TRUE)
fit <- suppressWarnings(qtp(qtp_read(file.path("inst", "extdata", "tpb.csv")), commitment = "provided"))
rows <- fit$rows[fit$rows$included %in% TRUE & !is.na(fit$rows$crps), ]
founders <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
  r <- as.character(rows$relation[i])
  test <- as.character(rows$source_id[i])
  from <- as.character(rows$anchor_id[i])
  one <- if (r %in% relations) r
  known <- test %in% listed && from %in% listed
  out <- data.frame(relation = r, source_id = test, year = rows$year[i], founder = from, both_lists = known,
                    papers_row = NA, papers_founder = NA, shared_in_lists = NA, overlap = NA, shared_at_most = NA,
                    shared_in_lists_uncertain_different = NA)
  if (!known) return(out)
  a <- papers(test, one)
  b <- papers(from, one)
  out$papers_row <- length(a)
  out$papers_founder <- length(b)
  out$shared_in_lists <- length(intersect(a, b))
  seen <- !is.null(one) && membership(test, r) != "whole list" && membership(from, r) != "whole list"
  out$overlap <- if (seen) "seen" else "possible"
  out$shared_at_most <- if (is.null(one)) out$shared_in_lists else min(out$shared_in_lists, cap(test, r), cap(from, r))
  out$shared_in_lists_uncertain_different <- length(intersect(papers(test, one, "key_different"), papers(from, one, "key_different")))
  out
}))
write(founders, "founder-overlap.csv")

# ---- What the shared papers do to the example's results ----------------------
# Large: the lists share at least a tenth of the founder's papers
any_shared <- founders$shared_in_lists %in% seq_len(1000)
large <- any_shared & founders$shared_in_lists >= .1 * founders$papers_founder
results <- function(name, keep, relation = relations) {
  d <- rows[keep & rows$relation %in% relation, ]
  by <- tapply(d$skill_crps, d$source_id, sum)
  n <- sum(!is.na(d$skill_crps))
  m <- mean(d$skill_crps, na.rm = TRUE)
  residual <- tapply(d$skill_crps - m, d$source_id, sum, na.rm = TRUE)
  g <- length(residual)
  data.frame(rows_kept = name, relations = if (length(relation) == length(relations)) "the four relations" else "all relations",
             n = nrow(d), covered_95 = round(mean(d$covered_95), 3), mean_z = round(mean(d$z), 3), mean_z2 = round(mean(d$z^2), 3),
             mean_crps = round(mean(d$crps), 4), skill_crps = round(m, 4),
             skill_se = round(sqrt(g / (g - 1) * sum(residual^2)) / n, 4))
}
every <- unique(as.character(rows$relation))
known <- founders$both_lists
consequences <- do.call(rbind, lapply(list(relations, every), function(r) rbind(
  results("all scored rows", rep(TRUE, nrow(rows)), r),
  results("without rows that share a tenth or more of the founder's papers", !large, r),
  results("without any row that shares a paper with its founder", !any_shared, r),
  results("only rows whose lists are known and share nothing", known & !any_shared, r))))
write(consequences, "consequences.csv")

print(summaries[summaries$uncertain_matches == "same", ], row.names = FALSE)
main <- founders[founders$relation %in% relations, ]
count <- function(d) c(scored = nrow(d), both_lists = sum(d$both_lists), sharing = sum(d$shared_in_lists > 0, na.rm = TRUE),
                       seen = sum(d$shared_in_lists > 0 & d$overlap == "seen", na.rm = TRUE))
cat("\nScored rows that share papers with their founding source\n")
print(rbind(t(vapply(split(main, main$relation)[relations], count, numeric(4))), "four relations" = count(main),
            "other relations" = count(founders[!founders$relation %in% relations, ])))
print(founders[large, ], row.names = FALSE)
print(consequences, row.names = FALSE)
