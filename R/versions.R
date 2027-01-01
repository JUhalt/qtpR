#' Compare theory versions on the union of their relations
#'
#' Scores the versions of a theory, stacked in one [qtp()] fit (one copy of
#' the observations per version, labeled in a `theory_version` column), on
#' the same observations: those of every relation that at least one of the
#' compared versions commits to. A version that makes no commitment for a
#' relation is *silent* there and is scored as the reference forecaster,
#' that is, with skill 0: it neither gains nor loses against the running
#' meta-analysis. When the versions are scored on the same observations
#' (`after = "latest"` or a year), dropping a relation therefore changes a
#' version's score by exactly what the old commitment did against the
#' accumulated evidence: the version gains what the commitment lost and
#' gives up what it earned. Silence earns no credit of its own, and the `from_a_only` and
#' `from_b_only` columns of `pairs` show how much of a difference comes
#' from dropped or added relations. Adding a relation helps only if the new
#' commitment predicts better than the accumulated evidence.
#'
#' This matters because averaging each version over its own relations
#' rewards dropping predictors: a revision that keeps only the relations
#' its predecessor predicted well looks better without predicting anything
#' better. The same holds for explained variance in the opposite direction:
#' in-sample \eqn{R^2} cannot fall when predictors are added, whereas an
#' out-of-sample score can.
#'
#' An observation is one unique combination of `relation`, `source_id`,
#' `year`, `estimate` and `se` (the key the reference forecaster uses, so
#' stacked copies count once). It enters the union only if its relation has
#' a commitment from at least one compared version and it has a reference
#' forecast (earlier evidence in its relation). Relations no compared
#' version commits to are excluded. A version commits to a relation when at
#' least one of its rows for that relation has a `delta`; for an observation
#' of such a relation, its row must exist with a commitment. Rows without a
#' commitment and without a version label (for example, observations
#' published before any version, added once for the reference forecaster)
#' are allowed; a commitment without a version label is an error.
#'
#' **Which observations count.** A version's commitment date is the latest
#' `anchor_year` of its commitments; where `anchor_year` is missing, the
#' latest year of the version's founding rows for that relation (rows from
#' the commitment's own source) is used.
#'
#' * `after = "latest"` (default) uses only observations published strictly
#'   after the latest commitment date among the compared versions, and only
#'   those included (see `holdout` in [qtp()]) for every compared version
#'   that commits to their relation. All versions are then scored on the
#'   same observations, and the paired differences are fair comparisons:
#'   no version is scored on evidence it could have seen.
#' * A year, such as `after = 2005`, uses the same rule with that cut-off,
#'   for example when commitment dates are unknown. A cut-off before a
#'   version's commitment date lets that version be scored on evidence
#'   published before it (unless its holdout excluded those rows).
#' * `after = "each"` scores each version on its own included rows, plus,
#'   for its silent relations, the observations published after its own
#'   commitment date. The versions are then scored on different
#'   observations, so the result is descriptive and no paired tests are
#'   reported.
#'
#' Means and paired differences have standard errors clustered by
#' `cluster`; the test of a paired difference uses a *t* distribution with
#' \eqn{G - 1} degrees of freedom for \eqn{G} clusters. Like those of
#' [qtp_aggregate()], the standard errors hold for the scored commitments
#' only and are unreliable with few clusters. Clustered by source, they also
#' assume that different sources share no primary studies. When meta-analytic
#' rows reused 50% or 80% of the earlier samples, a 5% test clustered by
#' source rejected in 19% and 38% of simulated programs without a difference.
#' Clustered by relation, with 4 to 16 relations, it rejected in about 5%
#' (`studies/sim2-validation`, study 2c, in the package's repository). For
#' such rows use `cluster = "relation"`, unless the same sources report several
#' relations. If their errors correlate, clustering by relation rejects too
#' often as well: with a correlation of .5 in up to 24% of simulated programs
#' with 4 relations and in up to 45% with 8 (`studies/rivals`).
#'
#' If the SEs are equal and both versions state the same spread, the paired
#' test of the log score is a *t* test of the later mean against the midpoint
#' of the two values (`studies/sim14-simple-methods`, result 5). With a tau that is estimated for
#' each relation, the paired test can also
#' reject too often with several relations. In `studies/sim14-simple-methods`
#' (12 relations, later studies larger, tau .15) it called one of two equally
#' wrong values better in .102 of programs by the log score and in .062 by
#' the CRPS. When the versions state different uncertainties, "no difference"
#' means equal scores and not equal closeness. The test of the log score then
#' favors the narrower version too often with few studies, and in the worst
#' cell of `studies/sim3-defaults` (REV-056: 8 relations with the same errors,
#' 10 studies each) the CRPS test clustered by source rejected in 26%.
#' Clustered by relation the rates were 2% to 6%
#' (`studies/stated-uncertainty`). So report both ways of clustering, and
#' rely on a difference only if it holds with both.
#'
#' **Effects that are not normal** (`studies/sim17-distributions`, 6 relations
#' with 10 to 40 studies). The CRPS test of two equally wrong commitments kept
#' its error rate with heavy tails, mild skew, two populations of studies
#' (30% and 70%), gross errors in 2% of the rows and wrong SEs. With
#' strong skew this is not settled (up to 8%), and it rejected in up to 9% when
#' a tenth of the studies came from a second population. The test of the log
#' score rejected in up to 17%, and with 10 studies per relation in 8% to 9%
#' even with normal effects. These rates are for two commitments that err as
#' often upwards as downwards. In other cases neither score is safe:
#' * With skewed effects the CRPS favors commitments between the mean and the
#'   median. A small difference between two commitments on opposite sides of
#'   the mean is then no evidence that one is closer to the mean. The CRPS test
#'   found a difference in up to 43% of programs with strong skew, and in up to
#'   63% when a tenth of the studies came from a second population.
#' * The test of the log score takes a side there too (up to 26% and 34%), for
#'   another reason. Its expected gain is 0 for a known tau, but its *t* test is made
#'   on skewed rows and with an estimated tau.
#' * Gross errors in one direction pull both tests in that direction, because
#'   the record itself is off.
#'
#' The CRPS is no more powerful in general. With normal effects its test found
#' the right commitment less often, by 2 to 5 percentage points. For two close
#' commitments it needs about 5% more studies there, and fewer than the log
#' score with heavy tails or strong skew.
#'
#' A unique (partial) effect, such as the effect of one predictor controlling
#' for another, is a relation of its own. Both versions must commit to it, as a
#' partial correlation. `vignette("unique-effects", package = "qtpR")` shows
#' how, and why a unique effect of 0 should not be entered as 0.
#'
#' @param fit A `qtp_fit` whose rows are stacked once per version.
#' @param by Name of the column of `fit$rows` holding the version labels.
#'   [qtp()] tells stacked copies of an observation apart only by the
#'   `theory_version` column. With the labels in another column, an
#'   observation for which two versions make the same commitment counts as
#'   a repeated source (see [qtp_diagnostics()]), and `qtp_versions()` warns.
#'   The scores are unaffected. To avoid the warning, name the column
#'   `theory_version` before calling [qtp()].
#' @param score `"skill_crps"` (default) or `"skill_log"`; see [qtp()]. The
#'   fit needs `reference = "cumulative"`.
#' @param after `"latest"`, `"each"` or a single year; see Details.
#' @param cluster Name of the column of `fit$rows` used to cluster standard
#'   errors (sources by default). Every observation of the compared
#'   relations needs a value; a missing one is an error.
#' @param versions Optional character vector naming the versions to compare,
#'   in order; by default all versions with at least one commitment,
#'   ordered by commitment date. Paired differences are later minus earlier
#'   in this order.
#' @return An object of class `qtp_versions`, a list with
#'   * `versions`: one row per version with its commitment `date`,
#'     `relations_committed`, `relations_silent` (relations of the union it
#'     does not commit to), `n` scored observations, `clusters`, `n_silent`
#'     (observations scored as the reference forecaster), `mean` skill and
#'     clustered `se`, and `relations_positive`, the number of its committed
#'     relations with positive mean skill;
#'   * `pairs`: one row per pair of versions with the paired difference
#'     (`version_b` minus `version_a`), clustered `se`, `t`, `df`,
#'     `p_value`, its exact additive split into the contributions of
#'     relations both versions commit to (`from_shared`), relations only
#'     `version_a` commits to (`from_a_only`, where `version_b` is silent)
#'     and relations only `version_b` commits to (`from_b_only`), and a
#'     `note` when a value cannot be computed. The split shows whether a
#'     revision gains by predicting better or by withdrawing commitments
#'     that predicted worse than the reference forecaster;
#'   * `relations`: mean skill, `n` and `silent` flag per version and
#'     relation;
#'   * `observations`: one row per observation and version, with the skill
#'     used (0 where silent) and whether the row was `scored`;
#'   * `settings` and `counts` describing the rule applied.
#'
#'   Use `as.data.frame(x, what = "versions")` (or `"pairs"`, `"relations"`,
#'   `"observations"`) to extract a table.
#' @family program
#' @examples
#' # Version A commits to two relations and predicts r2 badly; version B
#' # drops r2. Scored on the union, B gains exactly A's loss on r2.
#' obs <- data.frame(source_id = paste0("s", 1:12), year = rep(2001:2006, 2),
#'                   relation = rep(c("r1", "r2"), each = 6),
#'                   estimate = c(.30, .32, .28, .31, .29, .33, .10, .12, .08, .11, .09, .13),
#'                   se = .05, delta_se = 0, anchor_type = "theory_derived",
#'                   anchor_year = 2001)
#' a <- transform(obs, theory_version = "A", delta = ifelse(relation == "r1", .30, .40))
#' b <- transform(obs, theory_version = "B", delta = ifelse(relation == "r1", .30, NA))
#' fit <- suppressWarnings(qtp(rbind(a, b), commitment = "provided"))
#' qtp_versions(fit)
#' @export
qtp_versions <- function(fit, by = "theory_version", score = c("skill_crps", "skill_log"),
                         after = c("latest", "each"), cluster = "source_id", versions = NULL) {
  check_fit(fit)
  score <- match.arg(score)
  check_score(fit, score)
  if (is.numeric(after)) {
    if (length(after) != 1L || !is.finite(after))
      stop("after must be 'latest', 'each' or a single year", call. = FALSE)
    cutoff_rule <- "year"
  } else {
    if (!is.character(after)) stop("after must be 'latest', 'each' or a single year", call. = FALSE)
    after <- match.arg(after)
    cutoff_rule <- after
  }
  d <- fit$rows
  for (arg in c("by", "cluster")) {
    col <- get(arg)
    if (!is.character(col) || length(col) != 1L || is.na(col))
      stop(arg, " must be a single column name", call. = FALSE)
    if (!col %in% names(d))
      stop("Column '", col, "' (", arg, ") not found in fit$rows",
           if (arg == "by") "; stack the rows once per theory version and label them in this column",
           call. = FALSE)
  }
  version <- as.character(d[[by]])
  version[!is.na(version) & !nzchar(trimws(version))] <- NA_character_
  committed <- !is.na(d$delta)
  if (any(committed & is.na(version)))
    stop(sum(committed & is.na(version)), " row(s) with a commitment have no ", by,
         " label (first: row ", which(committed & is.na(version))[1L],
         "); label the version of every commitment", call. = FALSE)
  labelled <- unique(version[!is.na(version)])
  user_order <- !is.null(versions)
  if (!user_order) {
    versions <- unique(version[committed])
  } else {
    # Labels are compared as text, as the `by` column is (numeric labels such as
    # 1, 2, 3 and factors are accepted).
    if (is.factor(versions) || is.numeric(versions)) versions <- as.character(versions)
    if (!is.character(versions))
      stop("versions must be a character vector of version labels", call. = FALSE)
    if (anyNA(versions) || anyDuplicated(versions))
      stop("versions must be distinct version labels", call. = FALSE)
    versions <- unname(versions)
    if (length(versions) < 2L)
      stop("versions must name two or more versions to compare", call. = FALSE)
    unknown <- setdiff(versions, labelled)
    if (length(unknown))
      stop("Version(s) not found in column '", by, "': ", paste(unknown, collapse = ", "),
           call. = FALSE)
    empty <- setdiff(versions, version[committed])
    if (length(empty))
      stop("Version(s) with no commitment (no row with a delta) in column '", by, "': ",
           paste(empty, collapse = ", "), call. = FALSE)
  }
  if (length(versions) < 2L)
    stop("qtp_versions() compares two or more theory versions; found ",
         if (length(versions)) paste0("only '", versions, "'") else "none",
         " with commitments in column '", by, "'", call. = FALSE)

  ref_col <- if (score == "skill_crps") "ref_crps" else "ref_log_score"
  key <- paste(d$relation, d$source_id, d$year, d$estimate, d$se, sep = "\r")

  # qtp() tells stacked copies of an observation apart only by theory_version
  # (see copy_key()): copies under one commitment with different labels in
  # another column were counted as repeated sources. The scores here do not
  # depend on that flag.
  copies <- copy_key(d)
  copied <- !is.na(copies) & (duplicated(copies) | duplicated(copies, fromLast = TRUE))
  labels <- unique(data.frame(copy = copies[copied], version = version[copied]))
  relabelled <- copied & copies %in% labels$copy[duplicated(labels$copy)]
  if (any(relabelled))
    warning("qtp() flagged repeated sources in ", length(unique(d$relation[relabelled])),
            " relation(s): ", length(unique(key[relabelled])), " observation(s) have copies with ",
            "different '", by, "' labels that make the same commitment (see ",
            "qtp_diagnostics(fit)$repeated_source). The scores are unaffected. To avoid the flag, ",
            "put the version labels in a column named theory_version before calling qtp()",
            call. = FALSE)

  # Commitment dates: anchor_year, else the latest founding row of the
  # version's relation.
  row_date <- d$anchor_year
  founding <- !is.na(version) & d$same_source %in% TRUE
  found_year <- tapply(d$year[founding], paste(version[founding], d$relation[founding], sep = "\r"), max)
  vr <- paste(version, d$relation, sep = "\r")
  fill <- is.na(row_date)
  row_date[fill] <- unname(found_year[vr[fill]])
  rel_of <- lapply(stats::setNames(versions, versions), function(v)
    sort(unique(d$relation[committed & version %in% v]), method = "radix"))
  dates <- vapply(versions, function(v) {
    x <- row_date[committed & version %in% v]
    if (!length(x) || anyNA(x)) NA_real_ else max(x)
  }, numeric(1))
  if (!user_order) {
    versions <- versions[order(dates, seq_along(versions), na.last = TRUE)]
    dates <- dates[versions]
    rel_of <- rel_of[versions]
  }
  n_union <- length(unique(unlist(rel_of)))
  # Dates are needed for the cut-off, and under "each" for silent relations.
  needs_date <- if (cutoff_rule == "latest") rep(TRUE, length(versions)) else
    cutoff_rule == "each" & lengths(rel_of) < n_union
  if (any(needs_date & is.na(dates))) {
    gone <- versions[needs_date & is.na(dates)]
    stop("The commitment date of version(s) ", paste0("'", gone, "'", collapse = ", "),
         " is unknown: supply anchor_year for their commitments (or anchor_id naming a ",
         "founding source in the data), or give after a year", call. = FALSE)
  }

  union <- sort(unique(unlist(rel_of)), method = "radix")
  all_rel <- unique(d$relation[!is.na(d$estimate) & !is.na(d$se)])
  excluded_relations <- sort(setdiff(all_rel, union), method = "radix")

  # Observations of the union with a reference forecast, counted once.
  cand <- which(d$relation %in% union & !is.na(d$estimate) & !is.na(d$se) & !is.na(d[[ref_col]]))
  cand <- cand[!duplicated(key[cand])]
  obs <- data.frame(relation = d$relation[cand], source_id = d$source_id[cand],
                    year = d$year[cand], estimate = d$estimate[cand], se = d$se[cand],
                    cluster = as.character(d[[cluster]][cand]), stringsAsFactors = FALSE)
  if (anyNA(obs$cluster))
    stop("Column '", cluster, "' (cluster) is missing for ", sum(is.na(obs$cluster)),
         " observation(s) of the compared relations (first: source '", obs$source_id[is.na(obs$cluster)][1L],
         "'); fill it, for example with source_id, so that each observation has a cluster", call. = FALSE)
  okey <- key[cand]
  m <- nrow(obs)

  # Per version: skill on each observation (0 where silent) and whether its
  # committing row is usable (exists, included, skill defined).
  skill <- usable <- silent <- list()
  for (v in versions) {
    rows_v <- which(committed & version %in% v)
    r <- rows_v[match(okey, key[rows_v])]
    is_silent <- !obs$relation %in% rel_of[[v]]
    ok <- !is.na(r) & d$included[r] %in% TRUE & !is.na(d[[score]][r])
    s <- ifelse(is_silent, 0, d[[score]][r])
    s[!is_silent & !ok] <- NA_real_
    skill[[v]] <- s
    usable[[v]] <- is_silent | ok
    silent[[v]] <- is_silent
  }
  usable_all <- Reduce(`&`, usable, rep(TRUE, m))

  cutoff <- switch(cutoff_rule, latest = max(dates), year = after, each = NA_real_)
  if (cutoff_rule == "each") {
    scored <- lapply(versions, function(v)
      ifelse(silent[[v]], obs$year > dates[[v]], usable[[v]]))
    names(scored) <- versions
    counts <- c(union = m)
  } else {
    later <- obs$year > cutoff
    common <- later & usable_all
    scored <- stats::setNames(rep(list(common), length(versions)), versions)
    counts <- c(union = m, not_after = sum(!later), excluded = sum(later & !usable_all),
                scored = sum(common))
  }

  mean_or_na <- function(x) if (length(x)) mean(x) else NA_real_
  tab <- do.call(rbind, lapply(versions, function(v) {
    k <- scored[[v]]
    x <- skill[[v]][k]
    by_rel <- tapply(x, factor(obs$relation[k], union), mean)
    data.frame(version = v, date = unname(dates[v]), relations_committed = length(rel_of[[v]]),
               relations_silent = length(union) - length(rel_of[[v]]), n = sum(k),
               clusters = length(unique(stats::na.omit(obs$cluster[k]))),
               n_silent = sum(silent[[v]][k]), mean = mean_or_na(x),
               se = if (sum(k)) cluster_se(x, obs$cluster[k]) else NA_real_,
               relations_positive = sum(by_rel[rel_of[[v]]] > 0, na.rm = TRUE),
               stringsAsFactors = FALSE)
  }))
  rownames(tab) <- NULL

  rel_tab <- do.call(rbind, lapply(versions, function(v) {
    k <- scored[[v]]
    do.call(rbind, lapply(union, function(rel) {
      i <- k & obs$relation == rel
      data.frame(version = v, relation = rel, silent = !rel %in% rel_of[[v]], n = sum(i),
                 clusters = length(unique(stats::na.omit(obs$cluster[i]))),
                 mean = mean_or_na(skill[[v]][i]), stringsAsFactors = FALSE)
    }))
  }))
  rownames(rel_tab) <- NULL

  pairs <- utils::combn(length(versions), 2L)
  pair_tab <- do.call(rbind, lapply(seq_len(ncol(pairs)), function(j) {
    a <- versions[pairs[1L, j]]
    b <- versions[pairs[2L, j]]
    out <- data.frame(version_a = a, version_b = b, n = NA_integer_, clusters = NA_integer_,
                      difference = NA_real_, se = NA_real_, t = NA_real_, df = NA_real_,
                      p_value = NA_real_, from_shared = NA_real_, from_a_only = NA_real_,
                      from_b_only = NA_real_, note = NA_character_, stringsAsFactors = FALSE)
    if (cutoff_rule == "each") {
      out$difference <- tab$mean[tab$version == b] - tab$mean[tab$version == a]
      out$note <- "after = 'each': different observations, not paired"
      return(out)
    }
    k <- scored[[a]]
    out$n <- sum(k)
    if (!out$n) {
      out$note <- paste0("no observation published after ", cutoff,
                         " is included for every committing version")
      return(out)
    }
    x <- skill[[b]][k] - skill[[a]][k]
    g <- length(unique(stats::na.omit(obs$cluster[k])))
    out$clusters <- g
    out$difference <- mean(x)
    out$se <- cluster_se(x, obs$cluster[k])
    rel <- obs$relation[k]
    in_a <- rel %in% rel_of[[a]]
    in_b <- rel %in% rel_of[[b]]
    out$from_shared <- sum(x[in_a & in_b]) / length(x)
    out$from_a_only <- sum(x[in_a & !in_b]) / length(x)
    out$from_b_only <- sum(x[!in_a & in_b]) / length(x)
    # Rounding error (2.2e-16 times up to 4,500 operations) is relative to the
    # CRPS behind the skills, which has the units of the estimates; 1 for logs.
    rounding <- 1e-12 * max(if (score == "skill_crps") d$ref_crps[cand][k] else 1,
                            abs(skill[[a]][k]), abs(skill[[b]][k]))
    if (g < 2L) {
      out$note <- "fewer than two clusters"
    } else if (out$se <= rounding) {
      out$se <- 0
      out$note <- if (all(abs(x - mean(x)) <= rounding)) "identical differences on every observation" else
        "zero clustered SE"
    } else {
      out$df <- g - 1
      out$t <- out$difference / out$se
      out$p_value <- 2 * stats::pt(-abs(out$t), out$df)
    }
    out
  }))
  rownames(pair_tab) <- NULL

  long <- do.call(rbind, lapply(versions, function(v)
    data.frame(obs[c("relation", "source_id", "year", "estimate", "se", "cluster")],
               version = rep(v, m), silent = silent[[v]], scored = scored[[v]], skill = skill[[v]],
               stringsAsFactors = FALSE)))
  rownames(long) <- NULL

  structure(list(versions = tab, pairs = pair_tab, relations = rel_tab, observations = long,
                 settings = list(by = by, score = score, after = after, rule = cutoff_rule,
                                 cutoff = cutoff, cluster = cluster, holdout = fit$holdout),
                 union = union, excluded_relations = excluded_relations, counts = counts),
            class = "qtp_versions")
}

#' @rdname qtp_versions
#' @param x A `qtp_versions` object.
#' @param digits Number of decimals printed.
#' @param ... Unused.
#' @export
print.qtp_versions <- function(x, digits = 3, ...) {
  s <- x$settings
  # The CRPS is in the units of the estimates, which may be very small. Its
  # rounding error is a share of the predictive SDs, which are at least the SEs.
  # Log scores have no unit.
  size <- if (s$score == "skill_crps") mean(x$observations$se) else 1
  f <- function(v) ifelse(is.na(v), "NA", decimals(drop_rounding(v, size), digits))
  line <- function(...) cat(strwrap(paste0(...), width = getOption("width"), exdent = 2L), sep = "\n")
  line("Theory versions scored on the union of ", length(x$union), " relation",
       if (length(x$union) != 1L) "s", " (", s$score, ", higher is better)")
  line("Silent relations score as the reference forecaster: skill 0.")
  if (s$rule == "each") {
    line("after = 'each': each version on its own included rows and, for its silent relations, ",
         "the observations published after its commitment date; descriptive, not paired.")
  } else {
    n <- x$counts
    line(n[["scored"]], " of ", n[["union"]], " observations scored: published after ", s$cutoff,
         if (s$rule == "latest") " (the latest commitment date)",
         " and included for every version committing to their relation",
         if (n[["not_after"]] + n[["excluded"]] > 0L)
           paste0(" (", n[["not_after"]], " not later, ", n[["excluded"]], " excluded)"), ".")
  }
  if (length(x$excluded_relations))
    line("Relations no compared version commits to (not scored): ",
         paste(x$excluded_relations, collapse = ", "))
  v <- x$versions
  cat("\n")
  print(data.frame(version = v$version, date = ifelse(is.na(v$date), "NA", v$date),
                   committed = v$relations_committed, silent = v$relations_silent,
                   n = v$n, clusters = v$clusters, mean = f(v$mean), se = f(v$se),
                   positive = paste0(v$relations_positive, "/", v$relations_committed)),
        row.names = FALSE)
  if (identical(s$cluster, "source_id"))
    line("(SEs clustered by source assume that the sources share no primary studies. If they are ",
         "meta-analyses that do, ", if (length(x$union) > 1L) "use cluster = \"relation\"" else
           "name a column in cluster that groups the sources that share studies", "; see ?qtp_versions.)")
  if (s$rule != "each") {
    p <- x$pairs
    cat("\n")
    line("Paired differences (b minus a), SEs clustered by ", s$cluster, ". shared, a_only and ",
         "b_only split the difference into relations both versions commit to and relations ",
         "only a or only b commits to:")
    pf <- ifelse(is.na(p$p_value), "NA", ifelse(p$p_value < .001, "<.001",
                                                 formatC(p$p_value, digits = 3, format = "f")))
    out <- data.frame(a = p$version_a, b = p$version_b, difference = f(p$difference),
                      se = f(p$se), t = ifelse(is.na(p$t), "NA", formatC(p$t, digits = 2, format = "f")),
                      df = ifelse(is.na(p$df), "NA", p$df), p = pf, shared = f(p$from_shared),
                      a_only = f(p$from_a_only), b_only = f(p$from_b_only))
    if (any(!is.na(p$note))) out$note <- ifelse(is.na(p$note), "", p$note)
    print(out, row.names = FALSE)
  }
  cat("\nPer relation: as.data.frame(x, what = \"relations\")\n")
  invisible(x)
}

#' @rdname qtp_versions
#' @param row.names,optional Passed to [as.data.frame()].
#' @param what Which table: `"versions"`, `"pairs"`, `"relations"` or
#'   `"observations"`.
#' @export
as.data.frame.qtp_versions <- function(x, row.names = NULL, optional = FALSE,
                                       what = c("versions", "pairs", "relations", "observations"),
                                       ...) {
  what <- match.arg(what)
  as.data.frame(x[[what]], row.names = row.names, optional = optional)
}
