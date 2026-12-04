# Column names below refer to the observation scale after any transformations.
qtp_prepare <- function(data, relation = "relation", year = "year",
                        effect = "estimate", se = "se", source = "source_id") {
  if (!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data)))
    stop("Supply a nonempty data frame with unique column names")
  fields <- c(relation = relation, year = year, estimate = effect, se = se, source_id = source)
  if (length(fields) != 5 || anyNA(fields) || !all(fields %in% names(data)))
    stop("Specify one existing column for each field")
  out <- data
  out[names(fields)] <- data[unname(fields)]
  for (key in c("source_id", "relation")) {
    out[[key]] <- trimws(as.character(out[[key]]))
    if (anyNA(out[[key]]) || any(!nzchar(out[[key]]))) stop("Missing ", key)
  }
  for (key in c("year", "estimate", "se")) {
    x <- out[[key]]
    if (!is.numeric(x) || any(is.infinite(x))) stop(key, " must be numeric")
  }
  if (anyNA(out$year) || any(out$year != trunc(out$year))) stop("Invalid year")
  if (any(out$se <= 0, na.rm = TRUE)) stop("Sampling SE must be positive")
  out
}

# Ambiguous first-year candidates remain unresolved until the caller supplies a commitment.
qtp_founders <- function(data, founder = c("earliest", "provided")) {
  founder <- match.arg(founder)
  d <- qtp_prepare(data)
  n <- nrow(d)
  anchor_id <- rep(NA_character_, n)
  tied <- rep(FALSE, n)
  if (founder == "earliest") {
    d$anchor_type <- "historical"
    d$delta <- d$delta_se <- d$anchor_year <- rep(NA_real_, n)
    for (idx in split(seq_len(n), d$relation)) {
      valid <- idx[!is.na(d$estimate[idx]) & !is.na(d$se[idx])]
      if (!length(valid)) next
      yr <- min(d$year[valid])
      candidates <- valid[d$year[valid] == yr]
      d$anchor_year[idx] <- yr
      if (length(candidates) > 1L) {
        tied[idx] <- TRUE
        next
      }
      d$delta[idx] <- d$estimate[candidates]
      d$delta_se[idx] <- d$se[candidates]
      anchor_id[idx] <- d$source_id[candidates]
    }
  } else {
    if (!"anchor_type" %in% names(d)) d$anchor_type <- "unspecified"
    d$anchor_type <- trimws(as.character(d$anchor_type))
    d$anchor_type[is.na(d$anchor_type) | !nzchar(d$anchor_type)] <- "unspecified"
    if (any(!d$anchor_type %in% c("theory_derived","prospective_empirical","historical","unspecified")))
      stop("Unrecognized anchor_type; see ?qtp_founders")
    if (!"delta" %in% names(d)) stop("Provided commitments require delta")
    if (!"delta_se" %in% names(d)) d$delta_se <- NA_real_
    if (!"anchor_year" %in% names(d)) d$anchor_year <- NA_real_
    yr <- suppressWarnings(as.numeric(as.character(d$anchor_year)))
    if (any(!is.na(d$anchor_year) & (!is.finite(yr) | yr != trunc(yr))))
      stop("Invalid anchor_year")
    d$anchor_year <- yr
    if ("anchor_id" %in% names(d)) {
      anchor_id <- as.character(d$anchor_id)
    } else if (all(c("source","anchor_source") %in% names(d))) {
      # Resolve author-year labels only when they map to one source ID.
      lookup <- unique(d[c("source", "source_id")])
      dup <- duplicated(lookup$source) | duplicated(lookup$source, fromLast=TRUE)
      lookup <- lookup[!dup & !is.na(lookup$source), , drop=FALSE]
      anchor_id <- lookup$source_id[match(d$anchor_source, lookup$source)]
    }
  }
  anchor_id <- trimws(anchor_id)
  anchor_id[!is.na(anchor_id) & !nzchar(trimws(anchor_id))] <- NA_character_
  d$anchor_id <- anchor_id
  d$ambiguous_founder <- tied
  d$same_source <- d$source_id == anchor_id
  d$later <- d$year > d$anchor_year
  d
}

hq_original <- function(estimate, se, delta, alpha=.05, beta=.05) {
  qtp_score(estimate, se, delta, alpha=alpha, beta=beta)$hq_positive
}
hq_signed <- function(estimate, se, delta, alpha=.05, beta=.05) {
  qtp_score(estimate, se, delta, alpha=alpha, beta=beta)$hq_signed
}
hq_bayes <- function(estimate, se, delta, delta_se) {
  qtp_score(estimate, se, delta, delta_se)$log_bf
}

qtp_calibration <- function(estimate, delta) {
  if (!is.numeric(estimate) || !is.numeric(delta) || !length(estimate) ||
      !length(delta) %in% c(1L,length(estimate)) || any(is.infinite(c(estimate,delta))))
    stop("Supply numeric estimates and aligned or scalar predictions")
  error <- estimate - delta
  data.frame(signed_error=error, absolute_error=abs(error), squared_error=error^2)
}

qtp <- function(data, relation = relation, year = year, effect = "estimate", se = se,
                founder = c("earliest","provided"), exclude_founders = TRUE,
                framework = c("both","frequentist","bayes"), alpha=.05, beta=.05) {
  fields <- list(substitute(relation), substitute(year), substitute(effect), substitute(se))
  if (!all(vapply(fields, function(x) is.symbol(x) || (is.character(x) && length(x)==1L), logical(1))))
    stop("Use bare or quoted column names")
  fields <- vapply(fields, as.character, character(1))
  d <- qtp_prepare(data, fields[1L], fields[2L], fields[3L], fields[4L])
  founder <- match.arg(founder)
  framework <- match.arg(framework)
  if (!is.logical(exclude_founders) || length(exclude_founders)!=1L || is.na(exclude_founders))
    stop("exclude_founders must be TRUE or FALSE")
  d <- qtp_founders(d, founder)
  if (all(c("metric","se_metric") %in% names(d)) &&
      any(d$metric != d$se_metric, na.rm=TRUE))
    stop("Effect and SE scales disagree; harmonize them before scoring")
  if ("metric" %in% names(d) && any(vapply(split(d$metric,d$relation),
      function(x) length(unique(stats::na.omit(x)))>1L, logical(1))))
    stop("Multiple effect metrics within a relation; harmonize them before scoring")
  d$included <- if (exclude_founders) !is.na(d$same_source) & !d$same_source else rep(TRUE,nrow(d))
  s <- with(d,qtp_score(estimate,se,delta,delta_se,alpha,beta))
  d[names(s)] <- s
  if (any(d$ambiguous_founder)) warning("Earliest-year ties left unresolved; inspect diagnostics() or supply anchors")
  if (anyNA(d$same_source) && exclude_founders) warning("Rows with unknown anchor identity excluded")
  if (!exclude_founders && any(d$same_source,na.rm=TRUE)) warning("Analysis includes observations from their own anchor source")
  fit <- structure(list(rows=d, founder=founder, exclude_founders=exclude_founders,
                 framework=framework, alpha=alpha, beta=beta),class="qtp_fit")
  diag <- qtp_diagnostics(fit)
  if (any(diag$later_sources < 2L)) warning("Some relations have fewer than two identified later sources with usable estimates and SEs")
  if (any(diag$converted_rows_to_review > 0,na.rm=TRUE)) warning("Converted effects present; verify that intervals and SEs were transformed too")
  if (any(diag$repeated_source | diag$known_overlap %in% TRUE))
    warning("Shared sources or primary studies present; inspect dependence before interpreting totals")
  fit
}

qtp_aggregate <- function(fit, by = c("program","relation","year")) {
  by <- match.arg(by)
  d <- fit$rows
  groups <- if (by=="program") list(program=seq_len(nrow(d))) else split(seq_len(nrow(d)),d[[by]])
  available <- function(x, fun) if (any(!is.na(x))) fun(x,na.rm=TRUE) else NA_real_
  out <- lapply(names(groups),function(label) {
    idx <- groups[[label]]
    x <- d[idx[d$included[idx]],,drop=FALSE]
    z <- data.frame(group=label, rows=length(idx), included=nrow(x),
                    sources=length(unique(x$source_id)), mean_absolute_error=available(x$absolute_error,mean))
    z$anchor_type <- paste(sort(unique(d$anchor_type[idx])), collapse=", ")
    if (fit$framework!="bayes") {
      z$signed_scored <- sum(!is.na(x$signed_scaled))
      z$signed_total <- available(x$signed_scaled,sum)
    }
    if (fit$framework!="frequentist") {
      z$bayes_scored <- sum(!is.na(x$bf_scaled))
      z$bayes_total <- available(x$bf_scaled,sum)
    }
    z
  })
  do.call(rbind,out)
}

qtp_trajectory <- function(fit, score = if (fit$framework=="bayes") "bf_scaled" else "signed_scaled") {
  choices <- c(if(fit$framework!="bayes") c("signed_scaled","hq_signed"),
               if(fit$framework!="frequentist") c("bf_scaled","log_bf"))
  score <- match.arg(score,choices)
  x <- fit$rows[[score]]
  x[!fit$rows$included] <- NA_real_
  periods <- qtp_periods(fit$rows$year,x)
  year_index <- match(fit$rows$year, periods$year)
  periods$included <- tabulate(year_index[fit$rows$included], nbins=nrow(periods))
  # A period containing only verified excluded founders contributes no evaluation.
  excluded_founder <- !fit$rows$included & fit$rows$same_source %in% TRUE
  founder_only <- tabulate(year_index[excluded_founder], nbins=nrow(periods)) == periods$rows
  increments <- periods$total
  increments[founder_only] <- 0
  periods$cumulative <- cumsum(increments)
  periods$cumulative[founder_only] <- NA_real_
  periods
}

qtp_diagnostics <- function(fit) {
  d <- fit$rows
  ids <- split(seq_len(nrow(d)), d$relation)
  result <- lapply(names(ids), function(label) {
    x <- d[ids[[label]],,drop=FALSE]
    later <- which(x$later & !x$same_source & !is.na(x$estimate) & !is.na(x$se))
    mixed <- if ("metric" %in% names(x)) length(unique(stats::na.omit(x$metric)))>1L else NA
    conversion <- if ("original_metric" %in% names(x)) sum(x$original_metric %in% c("d","g")) else NA_integer_
    mismatch <- if (all(c("metric","se_metric") %in% names(x))) sum(x$metric!=x$se_metric,na.rm=TRUE) else NA_integer_
    overlap <- NA
    if ("primary_studies" %in% names(x)) {
      members <- lapply(strsplit(as.character(x$primary_studies), ";", fixed=TRUE), function(ids) {
        ids <- trimws(ids)
        ids[!is.na(ids) & nzchar(ids)]
      })
      identified <- lengths(members) > 0L
      pairs <- unique(data.frame(source=rep(x$source_id,lengths(members)),
                                 study=trimws(as.character(unlist(members)))))
      shared <- anyDuplicated(pairs$study[nzchar(pairs$study)]) > 0L
      if (shared || all(identified)) overlap <- shared
    }
    data.frame(relation=label, rows=nrow(x), same_source=sum(x$same_source,na.rm=TRUE),
      unknown_anchor=sum(is.na(x$same_source)), tied=any(x$ambiguous_founder),
      later_sources=length(unique(x$source_id[later])), missing_se=sum(is.na(x$se)),
      mixed_metrics=mixed, converted_rows_to_review=conversion, se_scale_mismatches=mismatch,
      repeated_source=anyDuplicated(x$source_id)>0L, known_overlap=overlap)
  })
  do.call(rbind,result)
}

diagnostics <- function(fit) qtp_diagnostics(fit)

qtp_sensitivity <- function(fit, thresholds = c(.01,.05,.10)) {
  d <- fit$rows
  if (!is.numeric(thresholds) || !length(thresholds) || any(!is.finite(thresholds)) ||
      any(thresholds<=0 | thresholds>=.5)) stop("Use error probabilities between 0 and .5")
  policies <- list(all=rep(TRUE,nrow(d)), different_source=!is.na(d$same_source) & !d$same_source,
                   later_different_source=!is.na(d$later) & d$later & !is.na(d$same_source) & !d$same_source)
  settings <- unique(rbind(c(fit$alpha,fit$beta),cbind(thresholds,thresholds)))
  rows <- list()
  for (k in seq_len(nrow(settings))) {
    a <- settings[k,1L]; b <- settings[k,2L]
    scores <- with(d,qtp_score(estimate,se,delta,delta_se,a,b))
    for (name in names(policies)) {
      f <- fit
      f$rows$included <- policies[[name]]
      f$rows$signed_scaled <- scores$signed_scaled
      rows[[length(rows)+1L]] <- cbind(policy=name,alpha=a,beta=b,qtp_aggregate(f))
    }
  }
  do.call(rbind,rows)
}
sensitivity <- function(fit, ...) qtp_sensitivity(fit,...)

summary.qtp_fit <- function(object, ...) qtp_aggregate(object)
plot.qtp_fit <- function(x, y, type=c("trajectory","calibration"), ...) {
  type <- match.arg(type)
  if (type=="trajectory") return(qtp_plot(qtp_trajectory(x)))
  if (!requireNamespace("ggplot2",quietly=TRUE)) stop("Install ggplot2")
  d <- x$rows[x$rows$included & stats::complete.cases(x$rows[c("estimate","delta")]),,drop=FALSE]
  ggplot2::ggplot(d,ggplot2::aes(x=.data$delta,y=.data$estimate)) +
    ggplot2::geom_abline(slope=1,intercept=0,colour="grey45") +
    ggplot2::geom_point(alpha=.45,colour="#246777") + ggplot2::coord_equal() +
    ggplot2::labs(x="Quantitative commitment",y="Observed effect") + ggplot2::theme_minimal()
}

qtp_simulate <- function(years=2000:2009, delta=.3, se=.08, drift=0) {
  if (!is.numeric(years) || length(years)<2L || any(!is.finite(years)) ||
      any(years!=trunc(years)) || is.unsorted(years,strictly=TRUE)) stop("Supply increasing integer years")
  for (x in list(delta,se,drift)) if (!is.numeric(x) || length(x)!=1L || !is.finite(x)) stop("Use finite scalar parameters")
  if (se<=0) stop("se must be positive")
  truth <- delta + drift*(years-years[1L])
  data.frame(source_id=paste0("study",seq_along(years)),relation="simulated",year=years,
             estimate=stats::rnorm(length(years),truth,se),se=se,delta=delta,delta_se=0,
             anchor_id="external",anchor_year=years[1L]-1,truth=truth)
}
