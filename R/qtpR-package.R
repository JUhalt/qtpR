#' qtpR: evaluate the quantitative commitments of research programs
#'
#' qtpR asks how well a research program's quantitative commitments (the
#' effect sizes its theory, or an earlier benchmark, says later studies
#' should find) anticipate the evidence that follows.
#'
#' Start with [qtp()] on a data frame laid out like [qtp_template()]. It
#' reports two families of scores, which answer different questions:
#'
#' * **Prediction accuracy** ([qtp_accuracy()]): proper scoring rules for
#'   each commitment treated as a forecast, its calibration, and its skill
#'   relative to a cumulative meta-analysis of the earlier evidence. Use
#'   [qtp_compare()] to test whether a revised commitment predicts new
#'   samples better than its predecessor.
#' * **Evidence against zero** ([qtp_hq()]): the hypothesis-quality (HQ)
#'   and theory-quality (TQ) scores of Witte (2025), with and without his
#'   subtraction for refuted hypotheses, plus a variance-scaled form and an
#'   informed Bayes factor. These favor any commitment of the right sign
#'   whose observed effects lie closer to it than to zero, rise when effects
#'   overshoot the commitment, and grow with the number of studies. Witte
#'   (2025) counts rising TQ as one of five criteria of a progressive
#'   program. On its own it does not separate improving from worsening
#'   predictions, so qtpR reports it as a legacy index, not as a measure of
#'   accuracy or of progress.
#'
#' Founding sources, retrodictions and unknown anchors are held out by
#' default; see [qtp_founders()] and [qtp_diagnostics()].
#'
#' **Reviews as checkpoints.** When the data are primary samples and the
#' reviews (meta-analyses) that pooled them, [qtp_reviews()] scores each
#' review as a forecast of the samples it did not pool, counting every
#' sample once, and compares it with a running meta-analysis.
#' [qtp_progress()] tests whether later reviews forecast new samples better
#' than earlier ones beyond what their greater precision explains, and
#' [qtp_decompose()] splits a review's skill into analysis, selection and
#' recency. Start from `qtp_template(type = "samples")` and
#' `qtp_template(type = "reviews")`, or try [qtp_simulate_reviews()].
#'
#' **Bundled data.** The effect-size extractions in `extdata` (the TPB
#' scoring sheet and the study-level TPB and integrated threat examples)
#' are licensed CC BY 4.0; cite qtpR and the original meta-analyses. The
#' package code is GPL-3.
#'
#' @keywords internal
"_PACKAGE"
