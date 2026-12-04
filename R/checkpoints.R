# A member is an independent sample contributing one harmonized estimate.
checkpoint_ids <- function(x, label, empty = FALSE) {
  if (!is.character(x) || (!empty && !length(x)) || anyNA(x) ||
      any(!nzchar(trimws(x))) || anyDuplicated(trimws(x)))
    stop(label, " must contain distinct, nonmissing sample IDs")
  trimws(x)
}

checkpoint_values <- function(x, ids, label, positive = FALSE) {
  if (!is.numeric(x) || is.null(names(x)) || anyDuplicated(names(x)) ||
      !all(ids %in% names(x))) stop(label, " needs a named value for every relevant sample")
  y <- x[ids]
  if (any(!is.finite(y)) || (positive && any(y <= 0))) stop("Invalid ", label)
  y
}

qtp_checkpoint <- function(previous, current, history = previous, effects = NULL,
                           variances = NULL, previous_weights = NULL, current_weights = NULL) {
  previous <- checkpoint_ids(previous, "previous")
  current <- checkpoint_ids(current, "current")
  history <- checkpoint_ids(history, "history")
  if (!all(previous %in% history)) stop("history must include the previous checkpoint")
  shared <- intersect(previous,current)
  ids <- union(previous,current)
  fresh <- setdiff(current, history)
  out <- list(shared = shared, added = setdiff(current,previous),
              dropped = setdiff(previous,current), first_seen = fresh,
              counts = c(previous=length(previous), current=length(current),
                         shared=length(shared), union=length(ids), first_seen=length(fresh)),
              jaccard = length(shared)/length(ids), reused_fraction = length(shared)/length(current))
  if (is.null(variances)) {
    if (!is.null(effects) || !is.null(previous_weights) || !is.null(current_weights))
      stop("Supply sampling variances for quantitative calculations")
    return(out)
  }
  v <- checkpoint_values(variances,ids,"variances",TRUE)
  weights <- function(w, members) {
    selected <- if (is.null(w)) 1/v[members] else checkpoint_values(w,members,"weights",TRUE)
    full <- stats::setNames(numeric(length(ids)),ids)
    full[members] <- selected/sum(selected)
    full
  }
  w1 <- weights(previous_weights,previous)
  w2 <- weights(current_weights,current)
  covariance <- sum(w1*w2*v)
  var1 <- sum(w1^2*v)
  var2 <- sum(w2^2*v)
  out$sampling <- c(previous_variance=var1,current_variance=var2,covariance=covariance,
                    correlation=covariance/sqrt(var1*var2),change_se=sqrt(sum((w2-w1)^2*v)))
  if (!is.null(effects)) {
    y <- checkpoint_values(effects,ids,"effects")
    out$pooled <- c(previous=sum(w1*y),current=sum(w2*y),change=sum((w2-w1)*y))
    out$first_seen_summary <- c(estimate=NA_real_,se=NA_real_)
    if (length(fresh)) {
      wf <- w2[fresh]/sum(w2[fresh])
      out$first_seen_summary <- c(estimate=sum(wf*y[fresh]),se=sqrt(sum(wf^2*v[fresh])))
    }
  }
  out
}

# Score two fixed predictions on exactly the same observations.
qtp_compare <- function(estimate, se, predecessor, revised) {
  if (!is.numeric(estimate) || !length(estimate)) stop("Supply numeric estimates")
  old <- qtp_score(estimate,se,predecessor)
  new <- qtp_score(estimate,se,revised)
  data.frame(estimate=estimate, predecessor=rep_len(predecessor,length(estimate)),
             revised=rep_len(revised,length(estimate)),
             absolute_error_gain=old$absolute_error-new$absolute_error,
             squared_error_gain=old$signed_error^2-new$signed_error^2,
             log_lr_revised_vs_predecessor=new$log_lr-old$log_lr)
}
