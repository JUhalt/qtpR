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
#' **What the scores measure.** The accuracy scores ask whether a
#' program's quantitative commitments anticipated the evidence that came
#' after them. They judge each commitment as a forecast, with proper scoring
#' rules (Gneiting and Raftery, 2007), against a forecaster that pools the
#' evidence available at the time. They do not measure explanatory scope,
#' coherence or predictions that are not numbers; they do not say whether a
#' number came from a theory or from an earlier estimate; and they give no
#' verdict on a program. The README section "What the scores measure"
#' gives the sources and the simulations, and
#' `vignette("when-to-use", package = "qtpR")` lists what the method needs.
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
#' In the TPB scoring sheet (`tpb.csv`), the column `moderator_level` marks
#' the 93 rows that are levels of a moderator (for example, one type of
#' behavior) or a category of one review, not estimates over all of a
#' review's studies. They are set apart (decided on 2026-12-20, after a
#' simulation found that scoring levels as tests of an overall benchmark
#' makes the stated SE of the skill too small): each sits alone under its own
#' relation label (`<relation>_Level_<source_id>_<n>`) and is its own
#' commitment, so it stays in the data and is never scored. [qtp()] itself
#' does not read the column.
#' Twenty-five of the 46 relations with scored rows take their benchmark
#' from a review of a single behavior domain (exercise, condom use, blood
#' donation, pro-environmental behavior or starting a business), and most of
#' their later tests come from
#' other domains. For these relations a score measures how well one
#' domain's early estimate anticipated later estimates from many domains.
#' The benchmark is the earliest estimate with a standard error by design,
#' not because of its scope. Over these relations together such a start is
#' fair: in a simulation it added at most .012 to the miss rate (the share of
#' later estimates outside the 95% interval, about .06 here), because most
#' later reviews are about one behavior each, too
#' (`studies/sim21-one-behavior-start` in the source repository; it used the
#' sheet before its last corrections, when 27 relations had such a start).
#' Fair does not mean that the start predicts well or that the theory is
#' right. In seven relations it can add more: in `DescNorm_to_Int`,
#' `MoralNorm_to_Int`, `MoralNorm_to_Beh`, `PastBeh_to_PBC`,
#' `PastBeh_to_SN`, `SE_to_Int` and `SN_to_Beh`.
#' There a miss alone does not show that the theory failed, because differences
#' between behaviors may be the reason. The flags on single rows (the rows of Tang and
#' Li, 2025; benchmarks with a small SE; the four rows of Topa and Moriano,
#' 2010; five rows with a flag on their sign) are recorded in
#' `data-raw/tpb-design-audit-22.csv` in the source repository.
#'
#' Two further rules of the sheet were stated on 2026-12-19. *Direction:*
#' positive means more of the predictor goes with more of the behavior, and
#' a sign is reversed only where the paper states that its coding runs the
#' other way. So a negative correlation printed without such a statement,
#' as in the four rows of Topa and Moriano (2010), is kept as printed and
#' flagged. *Earlier estimates:* a pooled correlation over a review's main
#' set (the studies the review was designed to pool), printed with an SE
#' that the sheet's conventions accept and earlier than a relation's
#' present benchmark, belongs in the sheet. The conventions take the SE
#' from a printed 95% confidence interval of the mean, else from a printed
#' SE, else from N; where a printed interval is judged to be the spread of
#' the correlations rather than a confidence interval, the SE is derived
#' from the printed chi-square of heterogeneity. Such a row becomes the
#' benchmark of its relation, because the benchmark is the earliest row
#' with an SE. Two reviews are left out as benchmarks because they print
#' no usable SE: Notani (1998, Table 2) and Ouellette and Wood (1998,
#' Table 1).
#'
#' On 2027-01-01, 55 printed averages that the sheet lacked were added and
#' five rows were corrected. *Completeness:* every printed correlation that is
#' pooled over a review's full set of studies, has an SE under these
#' conventions and fits the label rules belongs in the sheet. *Subsets:*
#' twelve rows of Rivis and Sheeran (2003) and Rivis et al. (2009) rest on a
#' subset of the review's studies, because the papers print no average over
#' all of them. *Adjusted averages:* when a review prints an average with and
#' without adjustment for study characteristics, the sheet takes the one
#' without. Two labels join constructs by our choice, not by a statement of
#' the papers: self-efficacy for starting a business with self-efficacy in
#' the health reviews, and altruism in a review of blood donation with
#' altruism in a review of organ donation. The file `data-raw/README.md` in
#' the source repository lists what was searched and what was left out.
#'
#' On the same day eight SEs were added or corrected and one starting value
#' was set apart. *SE from the spread of the studies:* Godin and Kok (1996)
#' print no SE, interval or N, but the correlation of every study, and they
#' use the simple average. Their SE is the SD of these correlations divided
#' by the square root of their number. For independent studies with one
#' common mean this squared SE is right on average, whatever the sample sizes
#' and however much the true effects differ. The rule is used only where a
#' review prints nothing else. *Multiple correlations:* the value of Kim and
#' Hunter (1993b) for attitude and intention (.65) is set apart under
#' `Att_to_Int_PooledMultipleR`, because about a quarter of its data, and
#' possibly more, are multiple correlations, by our comparison with an
#' earlier review. They are another kind of statistic. So
#' `Att_to_Int` starts from Van den Putte (1993, .60). Three SEs of
#' Zaremohzzabieh et al. (2019) were five to six times too small; they now
#' have the SE that the review's own random-effects method gives. The file
#' `data-raw/tpb-benchmark-se-basis.csv` lists on what the SE of each
#' benchmark with scored rows rests.
#'
#' @keywords internal
"_PACKAGE"
