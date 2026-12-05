# Fast path: qtp(founder = "provided", tau = "relation", reference = "cumulative") re-expressed
# for simulated programs with vectorized preparation. Scoring uses qtpR's exported primitives
# qtp_score(), qtp_accuracy() and qtp_tau(). run_cell() compares it with qtp() on a subsample
# of every cell; report.R refuses to tabulate if any difference exceeds 1e-9 or the
# missing-value patterns differ. Because both engines call the same primitives, this checks
# the orchestration; tests/check-extension.R checks the primitives against closed forms.
fast_qtp <- function(d) {
  n <- nrow(d)
  ids <- strsplit(ifelse(is.na(d$anchor_id), "", d$anchor_id), ";", fixed = TRUE)
  theory <- d$anchor_type == "theory_derived"
  # anchor_tau_share: 1/k for non-theory commitments whose anchor IDs include a source
  # reporting the relation in the data, else 0 (qtp_founders(), founder = "provided")
  rel_src <- split(d$source_id, d$relation)
  in_data <- vapply(seq_len(n), function(i) any(ids[[i]] %in% rel_src[[d$relation[i]]]), TRUE)
  share <- ifelse(in_data & !theory & !is.na(d$delta), 1 / pmax(1L, lengths(ids)), 0)
  ext <- is.na(d$anchor_id) & theory
  same <- ifelse(is.na(d$anchor_id), NA, mapply(`%in%`, d$source_id, ids))
  same[ext] <- FALSE
  before <- d$year < d$anchor_year
  later <- d$year > d$anchor_year
  s <- qtpR::qtp_score(d$estimate, d$se, d$delta, d$delta_se)
  key <- paste(d$relation, d$source_id, d$year, d$estimate, d$se, sep = "\r")
  ev <- !is.na(d$estimate) & !is.na(d$se) & !duplicated(key)
  est <- qtpR::qtp_tau(d$estimate[ev], d$se[ev], d$relation[ev])
  own <- unname(est[d$relation])
  pooled <- if (any(!is.na(est))) stats::median(est, na.rm = TRUE) else NA_real_
  tau <- ifelse(!is.na(own), own, if (is.na(pooled)) 0 else pooled)
  stated <- ifelse(is.na(d$delta_se), 0, d$delta_se)
  csd <- sqrt(stated^2 + share * tau^2)
  a <- qtpR::qtp_accuracy(d$estimate, d$se, d$delta, csd, tau)
  # cumulative reference: evidence rows of the relation from strictly earlier years
  ref_m <- ref_se <- rep(NA_real_, n)
  for (idx in split(seq_len(n), d$relation)) {
    e <- idx[ev[idx]]
    if (!length(e)) next
    e <- e[order(d$year[e])]
    w <- 1 / (d$se[e]^2 + tau[e]^2)  # tau is constant within a relation under "relation"
    cw <- cumsum(w); cwy <- cumsum(w * d$estimate[e])
    pos <- findInterval(d$year[idx] - 1L, d$year[e])  # last evidence row with year < row year
    ok <- pos > 0L
    ref_m[idx[ok]] <- cwy[pos[ok]] / cw[pos[ok]]
    ref_se[idx[ok]] <- sqrt(1 / cw[pos[ok]])
  }
  r <- qtpR::qtp_accuracy(d$estimate, d$se, ref_m, ref_se, tau)
  r$log_score[is.na(ref_m)] <- NA; r$crps[is.na(ref_m)] <- NA
  out <- d
  out$same_source <- same; out$before_anchor <- before; out$later <- later
  out$anchor_tau_share <- share; out$tau <- tau; out$commitment_sd <- csd
  out[names(s)] <- s
  out[names(a)] <- a
  out$ref_delta <- ref_m; out$ref_delta_se <- ref_se
  out$skill_log <- a$log_score - r$log_score
  out$skill_crps <- r$crps - a$crps
  out
}
