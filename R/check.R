#' Check the assumptions behind a qtpR fit
#'
#' Runs about 40 diagnostic checks on a fit returned by [qtp()] (or
#' `qtp_reviews()`), grouped by the assumption each one tests, and reports
#' every finding with a severity and a plain-language message. The fit is
#' only read, never refitted or modified: alternative heterogeneity
#' estimates are used to rescore copies of its rows.
#'
#' Severities, from least to most important: `skipped` (could not be
#' checked: a column is missing or there are too few rows), `ok` (checked
#' and passed), `note` (worth knowing; descriptive, or a known limitation),
#' `warning` (an assumption is probably violated and a reported number or
#' its uncertainty is affected: report a sensitivity analysis or say why it
#' does not matter) and `serious` (an assumption is violated in a way that
#' changes a headline number or its meaning: fix the data or the model
#' before reporting). Findings never raise R warnings; `qtp_check()` only
#' stops on invalid arguments.
#'
#' Notation: for one relation (or commitment group), estimates \eqn{y_i}
#' with sampling SE \eqn{s_i}, \eqn{v_i = s_i^2}, \eqn{w_i = 1/v_i},
#' \eqn{W = \sum w_i}; commitment \eqn{\delta}; predictive SD
#' \eqn{\sigma_i} (`pred_sd`); \eqn{z_i = (y_i - \delta)/\sigma_i} and
#' \eqn{u_i = \Phi(z_i)} (the PIT); clusters (sources) \eqn{c} with
#' \eqn{m_c} rows, \eqn{n = \sum m_c} rows and \eqn{G} clusters.
#'
#' @section Which checks can warn:
#' A check can give a warning or a serious finding only when something other
#' than judgment supports it: a published source, or a simulation of this
#' project whose rule was fixed before it ran. One finding needs no cut-off,
#' because the data contradict themselves.
#'
#' | Check | Can give | Support |
#' |---|---|---|
#' | `ci_consistency` | serious | A lower bound above its upper bound is an error by definition |
#' | `cluster_df` | serious | Below 4 degrees of freedom, cluster-robust tests are unreliable (Tipton 2015; Fisher & Tipton 2015) |
#' | `effect_type` | serious, warning | Observed, corrected and partial correlations estimate different quantities (Schmidt & Hunter 2015) |
#' | `overlap` | warning | Simulation: shared primary studies make the standard errors too small (`studies/sim2-validation`) |
#' | `ref_coverage_wide` | warning | Simulation: false warnings stay below .025 per direction with a known tau (`studies/sim3-defaults`), and at most .02 of sound programs had one with an estimated tau (`studies/sim8-check-severity`). Both hold for normal effects and right SEs only. A warning means that the model that both forecasters share does not fit. The cause can be tau, the shape of the effects or the SEs. With tau .25 it came in .17 to .52 of programs with heavy tails, strong skew or a second population when each relation had 40 studies, and in .03 to .15 with 20 studies (100 programs each; `studies/sim17-distributions`) |
#' | `coverage_narrow`, `ref_coverage_narrow` | warning, with a supplied tau only | The same with a known tau. With an estimated tau, chance gives such a finding too often (limits below), so it is at most a note |
#' | `trend` | warning | For independent sources and normal effects the test keeps its level with any SEs and any number of estimates per source (a theorem of Bakirov & Szekely 2005). In simulations it did so with effects that are not normal too (`studies/sim19-trend-sources`). .05 is divided by the number of relations tested |
#'
#' An estimated tau is any tau but a number that you supply. A number that you
#' estimated from the same data, for example with [qtp_tau()], counts as
#' supplied, but no simulation supports a warning about it: read it as a note.
#'
#' `coverage_wide` gives at most a note, although its sister check for the
#' reference can warn. When effects are not normal or SEs are too large, it
#' blames right commitments. With an estimated tau it was then past the
#' cut-off for a warning in up to .61 of programs
#' (`studies/sim17-distributions`). When effects are not normal, a supplied
#' tau does not help: by exact calculation the rate is up to .68 with the
#' true tau (6 relations with 40 studies each, a tau that is large against
#' the SEs, a tenth of the studies from a second population; protocol of that
#' study, statement 5). The check also seldom finds a commitment that states
#' too much uncertainty. With 6 relations of 20 studies and the true tau, it
#' passed this cut-off in at most .015 of programs whose stated SD was 2 to
#' 10 times too wide (`studies/stated-uncertainty`). It does find a supplied
#' tau that is much too large, but `ref_coverage_wide` finds that about as
#' often (`studies/supplied-tau-too-large`). A finding of `coverage_wide`
#' past this cut-off has `untested_cutoff = TRUE`, although the cut-off was
#' tested and did not deserve a warning.
#'
#' Every other check gives **at most a note** too. Its cut-off is a convention
#' or a judgment. Nobody has tested it for this use, or a test showed that it
#' does not deserve a warning, so chance alone may often pass it. When a
#' figure is past such a cut-off, the finding has `untested_cutoff = TRUE`,
#' and the printed result says "past an untested cut-off". Read these notes first: some point to real errors, such
#' as a block of values copied from one relation to another. The cut-offs are
#' listed below under each group. Some checks have a lower level, or only one
#' level, that gives an ordinary note (`untested_cutoff = FALSE`); the
#' column `untested_cutoff` of `x$flags` says which it is. A check that can
#' warn also gets `untested_cutoff = TRUE` where its warning was not tested,
#' for example `coverage_narrow` with an estimated tau.
#'
#' @section Group 1, data integrity (`"integrity"`):
#' * `duplicate_values`: rows with the same (source, estimate, SE), to 15
#'   significant digits, in two or more relations. Per source and pair of
#'   relations, `shared` counts the repeated values and `share_smaller` =
#'   shared / rows of the smaller relation. Past the cut-off for a source with a
#'   link of `shared` \eqn{\ge} `dup_serious_shared`, or \eqn{\ge 2} with
#'   `share_smaller` \eqn{\ge} `dup_serious_share` (a transcription shift);
#'   other links are one note.
#' * `ci_consistency` (only with both `ci` columns): a reversed interval is
#'   serious; an estimate outside \[lower - `ci_tol`, upper + `ci_tol`\]
#'   (columns may be shifted; `ci_tol` assumes two reported decimals), a
#'   single bound, a bound that is not a number (such as `(.2)`), and an SE
#'   that does not match the width of a 95% interval,
#'   \eqn{s / ((U - L) / (2 \times 1.96))} outside `se_ci_ratio`, are notes.
#' * `sign_suspect` and `outliers` (relations with at least `min_k_sign`
#'   evidence rows): the externally standardized residual
#'   \eqn{r_i = (y_i - \hat\mu_{-i}) / \sqrt{v_i + \hat\tau_{-i}^2 +
#'   1/W^*_{-i}}}, with \eqn{\hat\tau_{-i}} (estimator `aux_tau`) and the
#'   random-effects mean \eqn{\hat\mu_{-i}} computed without row \eqn{i}.
#'   A row of the opposite sign to \eqn{\hat\mu_{-i}} with
#'   \eqn{|r_i| >} `rstudent` is past the cut-off (reverse-coded scale?); the count
#'   of \eqn{|r_i| >} `rstudent` against a Poisson count with mean
#'   \eqn{2\Phi(-3)} per row is a note when its upper-tail p is below
#'   `outlier_poisson_p`. One such row alone never is. `print(x, detail = TRUE)`
#'   names it all the same, because one odd study can move the running average.
#' * `se_rounding`: an SE is a hit when \eqn{s \times 3.92} or
#'   \eqn{s \times 2 \times 1.959964} lies within 1e-4 of a multiple of .01
#'   (back-computed from a 2-decimal CI). Its possible relative error is
#'   \eqn{(.01/3.92)/s}. Note when hits are at least `se_rounded_share` of
#'   the rows and some have an error of `se_rel_err` or more; past the
#'   cut-off when those rows also hold `se_hq_share` of unscaled HQ (sum of
#'   absolute values, see Group 7).
#' * `implied_n`: the sample size an SE implies, \eqn{((1 - y^2)/s)^2 + 1}
#'   for correlations and \eqn{1/s^2 + 3} for Fisher z. Past the cut-off: rows
#'   implying fewer than `implied_n_min` participants and, with a sample
#'   size column, for rows implying more than `implied_n_ratio` times the
#'   reported N. A reported N that is not a number (such as `1,200`) is a
#'   note.
#' * `within_relation_duplicates`: rows of one source with the same year,
#'   estimate and SE within a relation, also when other columns differ (counted
#'   once as evidence, but each copy that is a test row is scored); note. Copies of
#'   an observation stacked once per theory version (a `theory_version`
#'   column) are counted apart and are not flagged.
#'
#' @section Group 2, heterogeneity (`"heterogeneity"`):
#' Per relation with at least 2 evidence rows: \eqn{\mu_{FE} = \sum w y / W},
#' \eqn{Q = \sum w (y - \mu_{FE})^2}, \eqn{I^2 = \max(0, (Q - df)/Q)} and
#' \eqn{H^2 = Q/df} with \eqn{df = k - 1}. DerSimonian-Laird:
#' \eqn{\tau^2 = \max(0, (Q - df)/(W - \sum w^2/W))}. With the generalized
#' \eqn{Q(\tau^2) = \sum w_i(\tau^2)(y_i - \mu(\tau^2))^2},
#' \eqn{w_i(\tau^2) = 1/(v_i + \tau^2)}, Paule-Mandel solves
#' \eqn{Q(\tau^2) = df}, and the Q-profile CI (Viechtbauer 2007) solves
#' \eqn{Q(\tau^2)} = the upper and lower \eqn{\chi^2_{df}} quantiles. REML
#' maximizes \eqn{-\frac12[\sum \log(v_i + \tau^2) + \log \sum w_i(\tau^2)
#' + Q(\tau^2)]}. Leave-one-out tau uses the fit's estimator.
#' * `tau_dl_outside_ci` (k \eqn{\ge} `tau_min_k_ci`): the fit's (DL) tau
#'   lies outside its Q-profile CI; one finding per relation.
#' * `tau_estimator_ratio`: PM/DL outside `tau_ratio`; one finding per
#'   relation.
#' * `tau_influential_row` (k \eqn{\ge} `min_k_loo`): leaving out one
#'   estimate multiplies tau by a factor outside `tau_ratio`. The row
#'   checked is the one that changes tau most by factor,
#'   \eqn{\max_j |\log(\hat\tau_{-j}/\hat\tau)|}.
#' * `tau_k_small` (not when `tau` was supplied): scored relations with
#'   fewer than 2 usable estimates, and those whose tau rests on 2 estimates (when the
#'   commitment is one of them, \eqn{|z| \le 1} by construction) or on 3 to
#'   9, where the 95% intervals were often wrong in simulations (see
#'   "Relations with few rows" in [qtp()]); notes.
#' * `tau_fallback`: scored rows whose tau came from other relations or was
#'   set to 0; note.
#' * `tau_supplied` (only when `tau` was supplied, as one number or one per
#'   relation): do the estimates spread as much as this tau says? \eqn{Q(\tau^2)} of each scored
#'   relation is \eqn{\chi^2_{k-1}} if the tau is right, and the sum over
#'   relations is \eqn{\chi^2} with \eqn{\sum (k - 1)} df. The test is
#'   two-sided at 1 - `level`, and the message gives the values of one tau for
#'   all relations that it does not reject. The commitments do not enter. A
#'   note, because the test assumes normal effects, right SEs and independent
#'   estimates. The table `tau` has `Q_supplied` and `p_supplied` of each
#'   relation. Look at them too: a tau that is too small for one relation and
#'   too large for another can pass the test of the sum.
#' * `tau_sensitivity` and `tau_hindsight`: the fit rescored with
#'   Paule-Mandel tau (in the fit's tau mode; relation mode for a supplied
#'   tau), and with each scored row left out of its own relation's tau. Each
#'   is a note that gives the 95% coverage, mean z^2 and mean skill of the
#'   fit and of the rescored model; it never gives a warning, because no
#'   threshold for "a large change" is warranted (see "The tau and coverage
#'   rules and their evidence" below). `tau_hindsight` is evaluated
#'   only for `tau = "relation"` fits: a prequential tau never includes the
#'   scored row and a supplied tau is informed by no row, so it is skipped
#'   there (the leave-one-out row of `tau_sensitivity` is still reported,
#'   computed in relation mode).
#'
#' @section Group 3, independence and dependence (`"dependence"`):
#' For z, `covered_95`, `skill_crps` and `skill_log`, after centering each
#' value on its relation's mean: the one-way ANOVA ICC
#' \eqn{(MSB - MSW)/(MSB + (n_0 - 1) MSW)} with
#' \eqn{n_0 = (n - \sum m_c^2/n)/(G - 1)}, truncated at 0; the design effect
#' \eqn{1 + ICC(\sum m_c^2/n - 1)}; \eqn{n_{eff} = n/DEFF}; effective
#' clusters \eqn{n^2/\sum m_c^2}; and the CR2 standard error of the mean
#' with its Satterthwaite df, in closed form for the intercept-only model:
#' \deqn{V_{CR2} = \frac{1}{n^2}\sum_c \frac{S_c^2}{1 - p_c}, \quad
#'   df = \frac{1}{\sum_c p_c^2 + (\sum_c q_c)^2 - \sum_c q_c^2},}
#' with \eqn{S_c = \sum_{i \in c}(x_i - \bar x)}, \eqn{p_c = m_c/n} and
#' \eqn{q_c = p_c^2/(1 - p_c)} (Bell & McCaffrey 2002; Pustejovsky & Tipton
#' 2018).
#' * `icc_z`: a sign-flip test of whether a source (a paper in a
#'   `qtp_reviews()` fit) errs in the same direction in different relations,
#'   for example always above the mean of the relation: past the cut-off when
#'   p < `icc_p`. Each estimate enters as its distance from
#'   the weighted mean of its relation, divided by
#'   \eqn{\sqrt{\tau^2 + s^2}}, with one \eqn{\tau^2}, the mean over the
#'   relations. If imprecise studies give larger estimates in all relations
#'   alike, this trend is taken out first, because it would look like
#'   dependence. The statistic is the sum over sources of the squared sum of
#'   these distances. To see what chance does, the signs of all distances in a
#'   relation are turned together: in all combinations with up to 10
#'   relations, otherwise in 512 that a fixed seed chooses. Then p has a
#'   simulation error of about .01 near .05, and a new name for a relation can
#'   change it by as much. No commitment enters, so a commitment that is off
#'   cannot look like dependence, and an observation that is scored for
#'   several theory versions or reviews counts once.
#'
#'   The test needs five links: the number of relations with rows of several
#'   sources, minus the number of separate groups that shared sources make of
#'   them, must be at least five. So six relations are enough if all are
#'   linked. It cannot be done in a program with fewer relations, and it does
#'   not see dependence between rows of one source within a relation. It is
#'   not done either when sources can hardly be told apart from their SEs. The
#'   usual case is two scored sources of which each has about the same SE in
#'   all relations: one cannot tell then whether estimates agree because of
#'   the source or because of its precision. And it is not done when the
#'   estimates allow no p below .05, for example when one of six relations has
#'   equal estimates. The finding then says why, and is N/A unless the design
#'   effect is above `deff_note`.
#'
#'   The design effect of z describes how much the scored rows depend on each
#'   other, also within relations; above `deff_note` it is a note. There, an
#'   observation counts each time it is scored, and commitments that are off
#'   can raise the design effect. Taking out differences between relations also
#'   takes out differences between sources, mostly when relations have few
#'   sources that report in few other relations. The design effect is then
#'   clearly too low if rows of one source are correlated, and the finding says
#'   so. When no source has two scored rows, there is nothing to test and the
#'   check passes. The check gives at most a note (see "The dependence and
#'   calibration rules and their evidence").
#' * `icc_skill`: the larger skill design effect above `deff_warning`; note.
#'   Skipped when a source has several rows with skill but each relation has
#'   only one.
#' * `cluster_df`: smallest Satterthwaite df of the skill means: serious
#'   below `df_serious`; a note below `df_note`, past the cut-off below
#'   `df_warning`.
#' * `few_clusters_relation`: relations whose skill rows come from fewer
#'   than `few_clusters` sources; note.
#' * `overlap`: whether sources share primary studies (column
#'   `primary_studies`, with several IDs in a cell separated by semicolons):
#'   shared studies are a warning, also when other scored rows list no
#'   studies; unknown is a note, and so is partly known (some scored rows
#'   list no studies, and the listed ones show no overlap). A cell with a
#'   comma but no semicolon is read as one ID; if no study is shared, such
#'   cells are a note.
#'
#' @section Group 4, normality, calibration and scale (`"calibration"`):
#' For the commitments (z of the scored rows) and the reference forecaster
#' (\eqn{(y - \delta_{ref})/\sqrt{s^2 + u_{ref}^2 + \tau^2}} on the rows
#' with skill): the Kolmogorov-Smirnov test of the PIT and the
#' Anderson-Darling statistic, computed from z on the log scale,
#' \deqn{A^2 = -n - \frac1n \sum_{i=1}^n (2i - 1)[\log u_{(i)} +
#'   \log(1 - u_{(n+1-i)})],}
#' with the asymptotic p-value of Marsaglia & Marsaglia (2004). Because
#' rows from one source are dependent, both tests are repeated on `B` draws
#' of one row per source, and twice the median p is compared with
#' `pit_warning`. Twice the median of several valid p-values is a valid
#' p-value, however the draws depend on each other; the median itself is
#' not (Meinshausen, Meier & Buhlmann 2009). The message gives, as deciles,
#' the number of PIT values in each of ten bins of width .1 (column `deciles`
#' of `x$calibration`). When the forecasts are calibrated, about a tenth of
#' the rows is expected in each.
#'
#' Rows scored against the same forecast share its error, so their z are
#' dependent even across sources: a commitment group (relation, or review x
#' relation, and \eqn{\delta}) shares \eqn{\delta - \mu}, with SD
#' \eqn{u} = `commitment_sd`, and rows given the same reference forecast
#' share its error, with SD `ref_delta_se`. Under a calibrated forecaster
#' \eqn{z_i = \sqrt{1 - r_i^2}\,e_i - r_i c_g} with independent standard
#' normal \eqn{e_i} and \eqn{c_g} (one per forecast \eqn{g}) and loading
#' \eqn{r_i = u_i/\sigma_i}. When some rows share a forecast and `B > 0`,
#' the p-values (all rows and each draw) are Monte Carlo p-values,
#' \eqn{(1 + \#\{A^{2*} \ge A^2\})/(M + 1)} and the same for KS, against
#' \eqn{M} = max(`B`, 2000) samples simulated from this model (for the
#' draws, each on its own random one-row-per-source selection). When no
#' two rows share a forecast's error (every commitment stated exactly), the
#' asymptotic p-values are used; they are exact for independent rows.
#' * `pit_commitment`: past the cut-off when twice the median
#'   Anderson-Darling p is below `pit_warning`; a rejection on all rows only
#'   is an ordinary note, and so is any rejection with `B = 0`, where the
#'   asymptotic p treats each commitment as exact and rejects too often when
#'   rows share a commitment's error. It gives at most a note, because the
#'   error of an estimated tau can put it past its cut-off as well; for a
#'   tau that you supply, a warning was not tested (see "The dependence and
#'   calibration rules and their evidence").
#' * `pit_reference`: the same rule for the reference (a model check).
#' * `pit_interpretation`: what the two results together mean.
#' * `tails`: more than `tail_ratio` times 2.5% of rows (and at least
#'   `tail_min`) beyond one 95% predictive limit (past the cut-off), or at
#'   least 3 rows and `z3_ratio` times the expected number with
#'   \eqn{|z| > 3} (note).
#' * `coverage_narrow`, `coverage_wide`, `ref_coverage_narrow`,
#'   `ref_coverage_wide`: per group with at least `cov_min_n` rows, a joint
#'   test of the coverage of the 50% and 95% predictive intervals ("too
#'   narrow") and a one-sided test of the 50% interval ("too wide"), both at
#'   level `cov_p` and under the shared-error null above, computed exactly
#'   without random numbers. The studies of a relation share the error of
#'   its commitment, so "too wide" can hardly show that a commitment states
#'   too much uncertainty: with 20 studies per relation, one that is ten
#'   times too wide was never found (`studies/stated-uncertainty`). Read the
#'   mean \eqn{z^2} for that. A finding is a warning only when the group has
#'   at least `cov_warn_n` rows and its p-value, Holm-adjusted across the
#'   tested groups, is below `cov_p`; otherwise it is a note. `coverage_wide`
#'   always gives at most a note, and with an estimated tau the two "too
#'   narrow" checks do so too. The rules are defined in "The tau and coverage rules and their evidence" below.
#' * `scale_bounds` (correlations): the normal predictive mass outside
#'   \[-1, 1\], \eqn{\Phi((-1 - \delta)/\sigma) + \Phi((\delta - 1)/\sigma)};
#'   past the cut-off when at least `scale_share` of the rows put more than
#'   `scale_mass` there; otherwise an ordinary note when any row puts more
#'   than 1% there.
#'
#' @section Group 5, exchangeability and comparability (`"comparability"`):
#' * `effect_type`: observed, corrected and partial correlations in one
#'   relation (column `effect_type`; the commitment's type from
#'   `delta_effect_type` or, where that is blank, from the founding source's
#'   rows). A commitment of another type than its scored rows is serious;
#'   mixed types a warning; no column, a blank type, or a label that is not
#'   recognized, a note. Partial correlations (`partial`, `partial_r`),
#'   semipartial correlations (`semipartial`) and betas (`beta`) count as one
#'   type, but a relation that compares two of these kinds gives a note,
#'   because they are different numbers for the same data. A commitment whose type is not known is also a note,
#'   because it was not compared: an external commitment without
#'   `delta_effect_type`, or a founding source with several types. For
#'   `qtp_reviews()` fits see Study-level fits.
#' * `founder_deviation`: each commitment's position in the predictive
#'   distribution of its later evidence (other sources, not before it),
#'   \eqn{dev_z = (\delta - \mu_L)/\sqrt{\tau_L^2 + V_L + u^2}}, with
#'   \eqn{\tau_L} (estimator `aux_tau`), random-effects mean \eqn{\mu_L} and
#'   its variance \eqn{V_L} from the later rows and \eqn{u} = `delta_se`.
#'   For empirical commitments \eqn{|dev_z|} above `dev_warning` is past the
#'   cut-off; for theory-derived values it is an ordinary note. With few later
#'   estimates and a large tau it is passed by chance more often than the
#'   normal distribution suggests. This check asks whether the commitment
#'   looks like one more true effect of the field. It does not ask whether the
#'   commitment equals the mean: the next one does.
#' * `commitment_off`: a direct test of each commitment against the mean of
#'   its later estimates. The estimates are averaged within each source (for
#'   reviews, each paper), and the \eqn{k} source means, each counted once, get a
#'   one-sample t test: \eqn{t = (\bar y - \delta)/\sqrt{s^2/k + u^2}} with
#'   \eqn{k - 1} df and \eqn{u} = `commitment_sd`. In a [qtp()] fit this is
#'   the stated `delta_se`. A blank one of a theory-derived commitment counts
#'   as 0, so the value is tested as exact. (For a commitment copied from an
#'   estimate of the data, which gets no p-value, it also includes tau.) For a
#'   review it is the SD that [qtp_reviews()] scores with; with
#'   `tau = "prequential"` it is the largest among the later samples. Only
#'   scored samples published after the review's cutoff year enter. So
#'   `holdout = "outside"` and `"none"` give the same test as the default, and
#'   `"after_review"` tests with the samples after the review's own year. The
#'   test needs 3 or more sources whose means are not all equal. The table `founder` has the number
#'   of `sources`, their mean (`source_mean`) with its interval (`source_lo`
#'   and `source_hi`, at `level`), `commitment_sd`, the p-value (`p_off`) and
#'   the p-value after Holm's correction for the number of commitments
#'   (`p_holm`). One value with the same SD and the same later estimates counts
#'   once, also if it is listed under several anchors. The finding is a note
#'   if a corrected p-value is below .05. The interval is that of the mean. It
#'   includes neither `commitment_sd` nor the correction, so a commitment can
#'   lie outside it and still not be rejected. See "Is a commitment off?"
#'   below.
#' * `trend`: do the estimates drift over time? One mean per source (for
#'   reviews, per paper). The sources are sorted by year (ties: by name) and cut
#'   in the middle, and each early source is paired with a late one: the first
#'   with the first of the late half, and so on. A t test of the differences
#'   late minus early gives p. Two sources from the same year are no pair. A
#'   relation is tested if 5 pairs or more remain (that is 10 sources,
#'   `min_k_trend_flag`) and its estimates come from 3 or more years. With R
#'   such relations the check gives a warning when p is below .05 / R and a
#'   note when it is below .05 (the threshold `trend_p`). A source with
#'   estimates from several years counts once, at its mean year, so a change
#'   inside a source is not tested.
#'
#'   *What to report:* the columns `pairs`, `pair_trend_per_decade` (the mean
#'   difference per decade) and `pair_trend_p` of the table `trend`. The
#'   finding rests on them. The columns `trend_per_decade`, `trend_se` and
#'   `trend_p` are a random-effects regression of all estimates on the year
#'   (Knapp & Hartung 2003), the test of version 1.0.0 and earlier. They only
#'   describe. That test found drift that was not there in up to .19 of
#'   simulated programs when a few sources were much more precise than the
#'   others, and in up to .34 with several correlated estimates per source.
#'   The two slopes can differ, because the regression gives precise sources
#'   more weight.
#'
#'   *When the check finds nothing, drift is still possible.* The test finds
#'   less than the old one. That is the price for a correct p-value. In
#'   simulations with a drift of .10 per decade over two decades it gave a
#'   finding in .20 of programs on average (the old test in .35): .11 with 10
#'   sources and .33 with 40. If one source is early and all others are much
#'   later it finds almost nothing (.08). A warning is rarer than a note. For a
#'   strong drift (3 SDs from the first to the last source) and 10 sources it
#'   came in .52 of programs with one relation, .27 with 3, .16 with 6 and .09
#'   with 12. With 20 sources it was .88, .71, .58 and .45
#'   (`studies/sim19-trend-sources`).
#'
#'   *Sources from the same year* have no order in time, so their names decide
#'   which pairs they form. Other names can give another p. In the
#'   intention-behavior example p is .002, and with random names it was .0004 to
#'   .006 in 90% of cases. So a p close to .05 is weak evidence. The names must
#'   not follow the size of the estimates, as numbers do that were given after
#'   sorting a sheet by effect (`studies/trend-ties`).
#'
#'   *When a finding can be wrong.* The sources must be independent.
#'   Meta-analyses that share primary studies are not, and then p can be much
#'   too small. In `qtp_reviews()` fill in `paper_id`: a sample without one
#'   counts as a paper of its own. And drift is a change over time, not its
#'   cause: methods, samples or the selection of what is published may have
#'   changed.
#' * `pet`: a random-effects weighted regression of the estimates on their SE
#'   (descriptive), for relations with
#'   at least `min_k_pet` rows from 3 or more years and 3 or more different
#'   SEs. The table `trend` lists every relation with at least the smallest
#'   of `min_k_trend`, `min_k_trend_flag` and `min_k_pet` rows. A clean `pet`
#'   does not show that a record is free of selection: it missed even strong
#'   selection in about half of the programs. And with 6 relations it gave a
#'   finding by chance in about one program of four (`studies/sim15-selection`).
#'   The message gives this chance for your number of relations R, as
#'   \eqn{1 - .95^R}, which takes the relations as independent.
#'   The check tests whether the estimates change with their SE, so it needs
#'   SEs that do not depend on the estimate. The SE of a raw correlation
#'   does. Without any selection, samples of 20 to 100 people and a
#'   correlation of .30 gave a finding in .20 of relations with 10 samples
#'   and in .79 with 40. In the layout of the bundled sheet, whose rows are
#'   meta-analyses, it was .05 to .15. So use Fisher z ([qtp_fisher_z()])
#'   here. The message says so when the estimates are read as raw
#'   correlations. The SE of *d* and *g* depends on the estimate too. Do not
#'   read the check when studies with *d* or *g* have nearly the same size:
#'   with 100 people in each, .77 or more of the relations gave a finding
#'   (`studies/reference-forms`).
#' * `significance_line`: for single studies only (`single_studies = TRUE`).
#'   Are there too many results just above the line of significance? A result
#'   lies above it when it is significant (two-sided p < .05) in the direction
#'   of the commitment. If results below the line are published less often,
#'   their number jumps there. The check compares the results within 1 of
#'   z = 1.96 with normal effects of the same mean and tau. For an estimate
#'   typed with few decimals it asks only which values such a number can take.
#'   Otherwise .10 with an SE of .05, which is z = 2.00, would count too often.
#'   In simulations without selection the check gave a finding in at most .07
#'   of programs with up to 300 studies, also with skewed effects, groups of
#'   effects (`studies/sim24-selection-line`), rounded values and several rows
#'   per source (`studies/sim27-converted-results`).
#'
#'   *What it uses.* Relations with 5 or more estimates whose commitments all
#'   have the same sign. The study that a commitment was taken from is left
#'   out, because it may be known only because it was significant. So are
#'   samples whose estimate averages several effects. The message says what was
#'   left out. Use published studies only, for example
#'   `qtp_reviews(samples[samples$published, ], ...)`. Unpublished studies in
#'   the data hide the jump.
#'
#'   *It needs many studies near the line.* When only 1 in 5 results below the
#'   line were published, it gave a finding in .58 to .86 of programs with 120
#'   studies, and in .84 to .99 with 240. This holds for normal effects with
#'   true means of 0 to .3, exact values and SEs of .05 to .15. With smaller
#'   SEs it finds less, and nothing at all if nearly every result is
#'   significant. When half of the results below the line were published, it
#'   was .25 to .33 and .39 to .55. Rounding hides a part of the jump: with SEs of
#'   .03 to .06 and a true mean of 0 it found strong selection in .37 of
#'   programs with two decimals and in .69 with exact values. So give three or
#'   more decimals if you can. The message of a clean result says how often
#'   strong selection would at least be found in a record like yours. It gives
#'   no number if most values are correlations with few decimals, because the
#'   calculation was up to .08 too high there. `print(x, detail = TRUE)` shows
#'   the message.
#'
#'   *Values that were converted or coded.* If correlations with few decimals
#'   were changed to Fisher z, the check finds the typed correlation again and
#'   uses it. After other conversions (log odds ratios to *d*) this is not
#'   possible. Estimates that were rounded before then share the same few values
#'   of z, and some of these lie just above the line by chance. So the check is
#'   skipped when equal values of z from different sources are so frequent that
#'   they can shift the test. Results known only as "p < .05" are often entered
#'   with p = .05, which puts all of them just above the line. So results within
#'   .03 of z = 1.96 or of z = 2.58 (p = .01) do not count
#'   (`studies/sim27-converted-results`).
#'
#'   *When a finding can be wrong: how the studies were run.* Stopping a study
#'   once its result is significant gives a finding in most programs (.68 to
#'   .97), although nothing is unpublished. So can a first study that became
#'   known because it was significant (in .10 of programs with 6 relations of
#'   20 studies, in .27 with 20 relations of 5). Studies whose size was planned
#'   for the effect gave a finding in up to .08 of programs with 300 studies,
#'   and in more with larger records.
#'
#'   *When a finding can be wrong: coded results.* Leave out results known only
#'   as "n.s.". Entered as 0 or with p = .50 they give a finding, because
#'   results are then missing just below the line: with 300 studies in .15 of
#'   programs if 20% of such results were entered this way, and in .46 if 50%
#'   were. Enter "p < .05" with p = .05 itself, or leave it out. With p = .025
#'   for 10% of the significant results, .28 of programs with 120 studies
#'   gave a finding. In studies with about 20 persons or fewer p = .05 does
#'   not help either, because z then lies further above 1.96. With 10 to 20
#'   persons and 20% of the significant results entered this way, .33 of
#'   programs with 120 studies gave a finding.
#'
#'   *When a finding can be wrong: rounding that the check cannot see.* An
#'   estimate that was computed from a rounded number but has many decimals
#'   hides the rounding. Hedges' *g* with all decimals, computed from a *d* with
#'   two, beside an SE with two decimals gave a finding in up to .19 of programs
#'   with SEs of .05 to .15, and in up to .64 with SEs of .03 to .06. With *g*
#'   and its SE rounded alike it was at most .06. Three other cases gave up to
#'   .10: SEs computed from a rounded p; estimates and SEs with two decimals
#'   that were multiplied by a constant; and Fisher z with two decimals from a
#'   correlation with two, in studies of 50 to 75 persons.
#'
#'   *When the check is skipped without need.* Two kinds of values have so few
#'   possible z that the check nearly always stops with 300 studies: *d* from
#'   means and SDs with one decimal when many groups have the same size, and log
#'   odds ratios from odds ratios and SEs with two decimals when the SEs are
#'   small (.03 to .06).
#'
#'   *What it cannot see.* It does not find studies that were left out because
#'   of another result. It needs the z of the test that was published. If the
#'   estimates were corrected or converted, or the SEs are rough, the jump is
#'   blurred: with random errors of 10% in the SEs it found strong selection in
#'   only .22 to .43 of programs, and the stated share is then far too high.
#'   Raw correlations are skipped for this reason; use Fisher z.
#'
#'   A count of *all* significant results is not offered. Without any
#'   selection, skewed effects or groups of effects give too many of them: by
#'   calculation in up to .98 of records with 300 studies.
#' * `labels_case`, `labels_variants`, `labels_single`: relation labels
#'   differing only in case, or in punctuation (periods included) and
#'   spacing, labels that extend another label (subgroups or moderators) and
#'   single-row labels.
#' * `converted_rows`: scored rows converted from d, g or odds ratios.
#' * `published_vs_recomputed` (`qtp_reviews()` fits): a published estimate
#'   more than 2 of its SEs from the pool of its members in the data is past
#'   the cut-off. Reviews without members in the data are not compared, and
#'   the message names them.
#'
#' @section Group 6, influence (`"influence"`):
#' For `skill_crps`, `skill_log` and z, and for each row, source and
#' relation: the mean without the unit, \eqn{m_{-u}}, its shift from the
#' full mean \eqn{m}, and the shift in units of the CR2 SE computed without
#' the unit (DFBETAS with the deleted-unit scale; Belsley, Kuh & Welsch
#' 1980). Past the cut-off when a shift exceeds `infl_se` SE or the sign
#' flips with strength \eqn{\max(|m|/SE, |m_{-u}|/SE_{-u}) \ge}
#' `flip_warning`; relation units give an ordinary note. The mean of rows
#' from one source has no CR2 SE. A unit without which only one source is left
#' is therefore judged by the sign flip and \eqn{|m|/SE} alone, and the
#' message names it: a note when it moves the mean more than every other
#' unit. When this holds for all units, as for the sources of a program with
#' two sources, the check is skipped unless the sign flips past the cut-off.
#' When the sources left without a unit all have the same mean, their SE is 0
#' and a shift is past the cut-off (`top_shift_se` is infinite); the message says
#' so.
#'
#' *These values leave out only the scores of a unit.* The estimates of a row,
#' source, sample or paper stay in the running average of all later rows and in
#' tau. So an odd study that made this average bad can go unnoticed. Example: in
#' `vignette("two-theories")` the CRPS skill of .315 in games is .084. Without
#' the scores of the odd article it is .094. Without the article in the data it
#' is .000. To see the result without a study, leave it out and run [qtp()] or
#' [qtp_reviews()] again (`studies/robust-reference`). A review's published value
#' still contains a sample that it pooled, so look at
#' `commitment = "recomputed"`, too. For a relation or a review the value here is
#' what a new run gives, unless other relations borrow their tau.
#'
#' `skill_log_tails` notes a log-score skill whose mean and median differ in
#' sign or by more than one SE. Neither score is safe from extreme results. When
#' two commitments are compared, one extreme result has a limited effect on
#' the CRPS and an unlimited one on the log score. In programs with this note
#' the CRPS ranked two commitments wrongly less often when a tenth of the
#' studies came from a second population (.108 against .132). For two other
#' kinds of extreme results its advantage was about .01, too small to count by
#' the rule of the study. Against the running
#' reference the log skill had the wrong sign less often than the CRPS skill
#' (.046 against .061), with normal effects as well (.029 against .053). This
#' comes from wrong commitments. For a right one the log skill was below 0 more
#' often (.076 against .016). The median describes the rows and is no better
#' guide: it was above 0 for a wrong commitment in .32
#' (`studies/sim17-distributions`).
#'
#' @section Group 7, legacy HQ/TQ and Bayes factor (`"hq"`):
#' With \eqn{U = \log((1 - \beta)/\alpha)} and \eqn{D = \log(\beta/(1 - \alpha))},
#' the log likelihood ratio of Witte's HQ, \eqn{L = \delta(y - \delta/2)/s^2}
#' under a normal model, decides
#' corroborate (\eqn{L \ge U}), disconfirm (\eqn{L \le D}) or dead zone.
#' The tau-aware version uses \eqn{s^2 + \tau^2}.
#' * `hq_dead_zone`: dead-zone share above `hq_dead`; note.
#' * `hq_tau_decisions`: share of decisions changed by the fit's tau above
#'   `hq_changed`; past the cut-off.
#' * `hq_concentration`: the share of TQ (or unscaled HQ) held by the 5
#'   largest rows above `hq_top5_note` (note) or `hq_top5_warning` (past the
#'   cut-off). The 5 largest of n rows with an HQ other than 0 hold at least
#'   5/n, whatever their values, so a cut-off of 5/n or less is not applied:
#'   with the defaults the check is skipped up to 10 such rows, and the note
#'   needs more than 20.
#' * `hq_bf_tau`: Bayes factors favoring \eqn{\delta} although the
#'   estimate is closer to zero; note.
#' * `hq_se_rounding`: rows whose SE may be off by `se_rel_err` hold more
#'   than `se_hq_share` of unscaled HQ; past the cut-off.
#'
#' The shares of TQ and HQ are shares of the sum of absolute values, because
#' positive (corroborating) and negative (disconfirming) values can cancel.
#' Both checks of a share are skipped when HQ is 0 in every scored row. In
#' `x$hq`, `top5_share` and `hq_unscaled_top5_share` are shares of the signed
#' sum, which can lie outside 0 to 1; the checks use `top5_abs_share` and
#' `hq_unscaled_top5_abs_share`.
#'
#' @section Is a commitment off?:
#' For this question `commitment_off` is the test to use. The scores are made
#' for another question and find less than a test of the mean error
#' (`studies/sim14-simple-methods`, which tested a meta-analysis of the errors
#' and not this t test). `pit_commitment` can find more when a relation has 5
#' or 10 estimates, but it rejected right commitments too often there.
#'
#' * **Its level.** For independent sources and normal effects the two-sided t
#'   test rejects a right commitment in at most .05 of cases, whatever the SEs
#'   and tau are and however many estimates a source gives (Bakirov & Szekely
#'   2005; Ibragimov & Muller 2010). In `studies/sim18-direct-test` it was at
#'   most .054, which is .05 within simulation error. The Knapp-Hartung test of
#'   a random-effects meta-analysis rejected a right commitment in up to .24 of
#'   programs there (3 sources, one of them much more precise).
#' * **A commitment with its own uncertainty.** With a stated SD the level was
#'   at most .047 in that study (the proof covers equal variances only). With 3
#'   to 5 sources and an SD as large as the SEs the test is very cautious: it
#'   rejected right commitments in at most .01 of programs and can miss large
#'   errors.
#' * **Reviews.** The stated SE of a fixed-effect review leaves out the
#'   differences between studies. With that SE a right review was rejected in up
#'   to .51 of programs, with `commitment_sd` in at most .052
#'   (`studies/direct-test-reviews`). If [qtp_reviews()] could only take the SE
#'   as stated (`tau_star_source` says so), the test trusts it too.
#' * **Strong skew breaks it.** With skewness 2 it rejected a right commitment
#'   in up to .113 of programs (5 sources, SE .03, tau .25), in up to .097 with
#'   10 sources, .080 with 20 and .063 with 40. With SE .10 it was up to .085.
#'   Selective publication moves the mean itself, and no test of this kind can
#'   see that.
#' * **The price.** Precise sources count no more than others. With 10 sources
#'   whose SEs are spread from .03 to .30, a meta-analysis with a robust
#'   variance found more (.75 against .50). With one very precise source among
#'   imprecise ones it found less (.39 against .47). Choose one test before you
#'   look: the level of using both was not studied.
#' * **Not rejected is not confirmed.** With 3 sources a miss of .10 was found
#'   in at most .15 of programs. Read the interval.
#' * **Several commitments with stated SDs.** `p_holm` tests for misses that
#'   are larger than stated, also when the same sources report several
#'   relations. Nothing in the package finds reliably that a stated SD is too
#'   wide. Read `mean_z2` of [qtp_aggregate()]: with many relations, a value
#'   well below 1 is a hint (`studies/stated-sds-together`).
#' * **A note, not a warning.** A commitment that is off is a result. With many
#'   sources a small miss is found too, so judge its size.
#' * **No p-value** for a commitment that was copied from an estimate in the
#'   data (`commitment = "earliest"`, or a commitment whose founding source is
#'   in the sheet): such an estimate does not claim to be the mean. Its
#'   interval is still given.
#' * **Sources that share primary studies** are not independent. Then the
#'   p-value can be too small.
#'
#' @section When a right commitment gets a finding:
#' `pit_commitment`, `tails`, `coverage_narrow`, `coverage_wide` and
#' `founder_deviation` ask whether the later estimates fit the commitment.
#' They assume normal effects, right SEs and a complete record. If one of
#' these is wrong, they can give a finding although the commitment states the
#' true mean. How often depends on tau and on the number of studies. Two
#' simulations with 6 relations show how often at least one of the five did so:
#'
#' | The record | Studies per relation | Programs with a finding | By chance |
#' |---|---|---|---|
#' | Heavy tails (*t* with 3 df), tau .25 | 20 | .59 | .15 |
#' | Mild skew (1), tau .25 | 20 | .41 | .15 |
#' | Strong skew (2), tau .25 | 20 | .87 | .15 |
#' | Gross errors in 2% of the rows, tau .25 | 20 | .57 | .15 |
#' | SEs a quarter too large, tau 0 | 20 | .66 | .29 |
#' | Half of the results that are not significant are unpublished, true mean .2, tau .10 | 20 | .85 | .14 |
#'
#' The rows on the shape of the effects and on the SEs are from
#' `studies/sim17-distributions`. The last row is from
#' `studies/sim15-selection` and counts four of the five checks, without
#' `coverage_wide`. With tau .25 and 40 studies the rates for the shapes are
#' higher still. With tau .10 and 20 studies they were .17 to .54 (chance .14).
#' Wrong SEs gave more findings mainly when tau was 0: with tau .10 or .25 and
#' 20 or 40 studies it was .12 to .29 (chance .10 to .15).
#'
#' So look at the distribution of the estimates, the SEs and the completeness
#' of the record. **This is no reason to dismiss a finding.** A wrong commitment
#' gives the same findings. If nothing in the estimates, the SEs or the record
#' explains a finding, report it as one about the commitment. If something may
#' explain it, name both explanations.
#'
#' A clean result is no evidence for normal effects or for a complete record:
#' with 20 studies per relation no check found the shape of the effects
#' reliably.
#'
#' @section Thresholds:
#' [qtp_check_thresholds()] returns the defaults; override entries with
#' `thresholds = list(name = value)`.
#'
#' | Name | Default | Used by |
#' |---|---|---|
#' | `dup_serious_shared`, `dup_serious_share` | 3, .5 | duplicate_values |
#' | `ci_tol`, `se_ci_ratio` | .005, \[.75, 4/3\] | ci_consistency |
#' | `rstudent`, `outlier_poisson_p` | 3, .01 | sign_suspect, outliers |
#' | `se_rounded_share`, `se_rel_err`, `se_hq_share` | .20, .25, .25 | se_rounding, hq_se_rounding |
#' | `implied_n_min`, `implied_n_ratio` | 10, 2 | implied_n |
#' | `tau_ratio`, `tau_min_k_ci`, `min_k_loo` | \[2/3, 3/2\], 3, 5 | tau checks |
#' | `icc_p` | .05 | icc_z (sign-flip test) |
#' | `deff_note` | 1.25 | icc_z (note) |
#' | `deff_warning` | 2 | icc_skill |
#' | `df_note`, `df_warning`, `df_serious` | 30, 10, 4 | cluster_df |
#' | `few_clusters` | 10 | few_clusters_relation |
#' | `pit_warning` | .05 | pit_commitment, pit_reference (twice the median p) |
#' | `tail_ratio`, `tail_min`, `z3_ratio` | 2, 5, 3 | tails |
#' | `cov_p`, `cov_min_n`, `cov_warn_n` | .025, 5, 10 | coverage checks (level of the joint test and of the Holm cap; groups tested; groups that can warn) |
#' | `scale_mass`, `scale_share` | .05, .10 | scale_bounds |
#' | `dev_warning` | 2 | founder_deviation |
#' | `trend_p`, `min_k_trend`, `min_k_trend_flag`, `min_k_pet`, `min_k_sign` | .05, 5, 10, 10, 4 | trend, pet, sign checks |
#' | `infl_se`, `flip_warning` | 1, 1 | influence checks |
#' | `hq_dead`, `hq_changed`, `hq_top5_note`, `hq_top5_warning` | .25, .20, .25, .50 | hq checks |
#'
#' With a known tau, and with the shared forecast error in the null (or
#' every commitment stated as exact), twice the median p of a calibrated
#' forecaster falls below `pit_warning` in at most `pit_warning` of
#' programs, also when rows are dependent within sources. With an estimated
#' tau it can do so far more often. The all-row tests reject too often when
#' rows are dependent. With `B = 0` the all-row test treats each forecast as
#' exact, so for commitments with an uncertainty (`commitment_sd` > 0) it
#' rejects far too often. The commitment's location is tested by
#' `commitment_off`.
#'
#' @section The dependence and calibration rules and their evidence:
#' Seven checks were tested by a simulation whose decision rule was frozen
#' before it ran, `studies/sim8-check-severity` in the source repository
#' (60,000 programs in 30 designs). A check may warn when chance alone gives
#' a warning in at most .05 of sound programs in every design, and when it
#' finds the violation it is for in at least .80 of programs with the layout
#' of the TPB sheet of release 1.0.0. `pit_commitment` and `icc_z` met this rule
#' there. Later simulations found other designs in which chance passes their
#' cut-offs too often, so **all seven give at most a note**. For `icc_z` and
#' `pit_commitment`, `studies/sim20-check-levels` then looked for a rule that
#' may warn, also with a tau that you supply, and found none. For the other
#' five no warning was tested for a supplied tau.
#'
#' **`pit_commitment`**, twice the median p below .05:
#'
#' * *What it finds.* When every commitment is too optimistic by one
#'   predictive SD, .978 of programs with the TPB layout are past the
#'   cut-off, and .558 with 4 relations of 12 rows. When the same bias points
#'   up in some relations and down in others, only .420 are. When a founding
#'   study itself is off, tau grows and hides part of the miss, so the check
#'   finds less. So a pass says little in small programs.
#' * *What chance does.* In that simulation, at most .030 of sound programs
#'   were past the cut-off (.018 with the TPB layout). But when a relation
#'   has few estimates, its estimated tau can be far from the true one, and
#'   the test finds this error too. With commitments that are right and
#'   stated as exact, and a true tau of .15, .447 of programs with 30
#'   relations of two estimates were past the cut-off, and .850 with 75 such
#'   relations. With 12 and 30 relations of five estimates it was .077 and
#'   .117. With a true tau of 0 or .05 it was at most .080. When the first
#'   estimate of each relation is the commitment, the share is lower, but
#'   still .180 with 75 relations of two later estimates and a true tau of
#'   .15.
#' * *How to read it.* A finding speaks about the commitments when most
#'   relations have many estimates. The share grows with the number of
#'   relations, so no minimum number of estimates makes it safe in every
#'   program. A bootstrap does not repair this. With a tau that you supply the
#'   test is right only if that tau is: with 1.5 times the true tau up to .785
#'   of sound programs were past the cut-off, with two thirds of it up to
#'   .716.
#' * *What to use instead.* Two tests need no tau. To ask *which* commitments
#'   are off, use `commitment_off`. It tests each commitment alone, so it
#'   finds little when relations have few estimates. When all commitments were
#'   off by .10 in the same direction and each row had a source of its own, it
#'   found this in .11 of programs with 3 estimates per relation and in .27
#'   with 5. This check, given the true tau, found it in .90 and .96. To ask
#'   whether commitments are off *on average*, take the mean error (estimate
#'   minus commitment) of each source over all its relations and give these
#'   means to [t.test()]: .92 and .97. This needs commitments that are stated
#'   as exact. This check found more than both tests only when commitments
#'   were off in both directions, each row had a source of its own, and
#'   relations had 3 or 5 estimates (.37 against .12 and .45 against .32), and
#'   there it had the true tau.
#'
#' **`icc_z`**, the sign-flip test at .05:
#'
#' * *What it finds.* When the errors of two rows from one source correlate
#'   .3, .99 of programs with the TPB layout are past the cut-off. With five
#'   estimates per relation and one row of each source in every relation it is
#'   .25 to .30 with 6 relations, .57 to .68 with 12 and .80 to .90 with 32.
#'   When each source reports in only four relations it is .15 to .17, .47 to
#'   .50 and .84 to .86. When sources report two rows in every relation and
#'   their SEs differ between relations, it is .17, .39 and .61. With three
#'   estimates per relation it is .05 to .13, .18 to .34 and .37 to .57. So
#'   with few relations, or few estimates in each, "not past the cut-off" says
#'   little. Such dependence makes tests that treat all rows as independent
#'   reject too often. Mean coverage and mean skill themselves hardly move.
#' * *What chance does.* With independent relations, symmetric errors and no
#'   link between estimates and their SEs the test is exact: at most .05,
#'   whatever the SEs, with an estimated tau and with few estimates per
#'   relation. In the simulation of such programs it was at most .054, also
#'   with skewed effects (`studies/sim20-check-levels`).
#' * *Small studies with larger estimates are its weak point.* With each
#'   estimate raised by one or two of its SEs, chance passed the cut-off in
#'   at most .049 of programs, but the test found less: .26 and .00 instead of
#'   .86 in the worst layout with 32 relations. If one relation also had far
#'   more rows than the others, chance passed it in up to .27. This is why the
#'   check gives at most a note.
#' * *It takes the estimates, not z.* When commitments are off and SEs differ
#'   between sources, z is alike within a source although the rows are
#'   independent (`studies/sim10-dependence-test`).
#' * *Before.* Until 1.0.0 the check used an F test at .025. It could also see
#'   dependence within a relation, but chance passed it in up to .158 of
#'   programs with independent rows.
#'
#' **The other five.** `tails`, `tau_dl_outside_ci`, `tau_estimator_ratio`
#' and `tau_influential_row` were past their cut-offs in .329, .840, .734 and
#' .994 of sound programs with the TPB layout. On such a sheet, this finding
#' describes the data and says little about an error. In the other designs
#' the shares differ widely: .000 to .808, .000 (in 16 of the 18 designs) to
#' .968, .000 to .794 and .082 to 1.000. With very uneven SEs all four are
#' higher than with the TPB layout. `pit_reference` found heavy tails in none
#' of 500 programs.
#'
#' @section The tau and coverage rules and their evidence:
#' **The coverage rule.** A *group* is a relation (in a `qtp_reviews()` fit,
#' a review x relation). Let \eqn{x_{50}} and \eqn{x_{95}} be the numbers
#' of a group's n rows inside its 50% and 95% predictive intervals. Their
#' joint null distribution is computed exactly under the model in which
#' rows scored against one forecast (a commitment, or a reference forecast)
#' share its error: given that shared error the rows are independent, and
#' the result is integrated over it by quadrature on 281 nodes; with no
#' shared error the counts are trinomial.
#' * *Within a group (the joint test).* With the one-sided p-values
#'   \eqn{p_{50}(a) = P(X_{50} \le a)} and \eqn{p_{95}(b) = P(X_{95} \le
#'   b)}, every possible pair of counts is ordered by
#'   \eqn{\min(p_{50}, p_{95})}, and `p_narrow` is the null probability of
#'   the pairs whose minimum is at most the observed one. A group with at
#'   least `cov_min_n` rows is "too narrow" when `p_narrow` < `cov_p`;
#'   otherwise "too wide" when `p_wide50` = \eqn{P(X_{50} \ge x_{50})} <
#'   `cov_p`. `p_narrow50` and `p_narrow95`, the two single tests, stay in
#'   `x$coverage` as descriptions. (Before 2026-12-19, "too narrow"
#'   compared the smaller of the two with `cov_p`, which exceeds the level.)
#' * *Across groups (the cap).* Within each forecaster (the commitments, or
#'   the reference) and each direction, the p-values of all tested groups
#'   (those with at least `cov_min_n` rows) are adjusted by Holm's method
#'   (`p_narrow_holm`, `p_wide_holm` in `x$coverage`). A verdict other than
#'   "ok" is past the cut-off for a warning when the group has at least
#'   `cov_warn_n` rows and its Holm-adjusted p is below `cov_p`. It is then a
#'   warning if the check can warn (see "Which checks can warn"), and a note
#'   in all other cases; the message gives both p-values. Groups with 5 to 9 rows are in the Holm family
#'   although they can give only notes.
#'
#' **The tau rule.** `tau_sensitivity` rescores the fit with Paule-Mandel
#' tau, and `tau_hindsight` with each scored row left out of its own
#' relation's tau. Both are always notes that give the 95% coverage, mean
#' z^2 and mean skill of the fit and of the rescored model; no threshold
#' decides them.
#'
#' **Evidence.** Both rules were tested by simulations whose decision rules were frozen
#' before they ran. The tests and their joint report are in the source
#' repository, under `studies/sim3-defaults/` (report sections `CHB-016`
#' and `CHA-044` in `report/sections/`); every number below comes from
#' there. A *false warning* is a warning on data that follow the model the
#' check assumes. The TPB numbers of CHB-016 describe the TPB sheet as
#' it was on 2026-12-20, with 264 scored rows (`report/RERUN-RULE5.md`).
#' It was not repeated for the sheet now bundled (323 scored rows).
#' CHA-044 was made for an earlier sheet with ten tested groups. It was
#' repeated for the sheet of release 1.0.0 (`studies/sim7-coverage-release`)
#' and for the one now bundled, which has 15 tested groups of commitments and
#' 14 of the reference (`studies/sim23-coverage-sheet`), each time with the
#' same verdict. Its numbers below are those of the last repetition.
#'
#' **`tau_sensitivity` and `tau_hindsight` (test CHB-016).** Under a
#' correctly specified normal random-effects model, the former rule (a
#' warning when 95% coverage moved by more than .05, a mean skill by more
#' than one CR2 SE of the fit's mean, or a mean skill changed sign) warned
#' in .302 (Paule-Mandel) and .462 (leave-one-out) of 4,000 simulated
#' programs with the layout of the TPB sheet (.333 and .172 before its
#' labels were merged), and in .904 and .476 of
#' programs in a regular layout with two very precise rows per relation.
#' Thresholds set at the 95th and at the 98.33rd percentiles of the
#' simulated null distributions kept the false-warning rate at or below
#' .075 in some layouts but not in all: the stricter set warned in .676
#' (Paule-Mandel) and .109 (leave-one-out) of the programs in that last
#' layout. No threshold of the tested form is therefore warranted, and both
#' checks give their figures as a note. Part of the change is real where the
#' fit's DL tau is noisy: in the TPB layout the fit's mean z^2 was 1.11, and
#' 1.85 in the layout with precise rows, against 1.0 with the true tau.
#' Scope: `qtp()` fits with DL tau, `commitment = "provided"`,
#' `holdout = "source"` and `reference = "cumulative"`, with 139 to 324
#' scored rows. Not tested: misspecified models (skewed or heavy-tailed
#' effects, misreported SEs), supplied tau, fewer scored rows, and other
#' statistics, such as a paired cluster bootstrap of the change. Prequential
#' fits were simulated but did not decide.
#'
#' **Coverage (test CHA-044).** Exact computation under the check's own
#' null with known loadings: groups of 5 to 100 rows, a share of shared
#' variance r^2 (`shared_r2` in `x$coverage`) of 0, .25, .50, .64 or .80,
#' and the two layouts of the TPB fit.
#' * Within a group. The largest null probability of "too narrow" under the
#'   joint test is .024991, and of "too wide" .024909 (bound `cov_p` = .025).
#'   The former rule reached .0449 (83 independent rows) and exceeded .025
#'   in 316 of 482 cases.
#' * Across groups. Without an adjustment, the probability that a program
#'   gets at least one false warning in a direction reached .716 (50 groups
#'   of 100 rows). Under the cap its exact upper bound is at most .0247 in
#'   the 276 layouts and scenarios computed.
#' * Cost. The cap removes correct warnings too. With 3 of the 15 tested
#'   relations of the TPB commitment layout 40% too narrow, the probability
#'   that such a relation gets a warning falls from .136 to .025 (simulated;
#'   Monte Carlo SE at most .0009), and in the TPB reference layout from
#'   .548 to .360 (at most .0012). So the absence of a warning is no evidence
#'   that the intervals are right. Over the 77 layouts in which the uncapped rule can warn,
#'   the mean share of groups with 10 or more rows that can reach a narrow
#'   warning at all falls from 1.00 to .88, and for a wide warning from .96
#'   to .77.
#' * Where the cap cannot warn. With m tested groups, Holm's method rejects
#'   nothing unless some group has a p-value below `cov_p`/m. The smallest
#'   `p_wide50` a group can reach is the null probability that all its rows
#'   lie inside the 50% interval (\eqn{.5^n} for n independent rows); the
#'   smallest `p_narrow` is about the null probability that no row lies
#'   inside the 95% interval (\eqn{.05^n} for independent rows, and far
#'   larger when the rows share a forecast's error). When no tested group
#'   can get below `cov_p`/m in a direction, no data can produce a warning
#'   in that direction: the check is *blind* there and gives at most notes.
#'   Blindness comes with many groups, few rows per group, or a high r^2.
#'   18 of the 92 layouts computed are blind (W: in the "too wide"
#'   direction; N: "too narrow"). In each, every group has n rows and one
#'   forecast, and every row has the same r^2; "TPB sizes" draws the group
#'   sizes from those of the TPB fit (5 to 37 rows).
#'
#'   | Rows per group | r^2 | Tested groups | Blind |
#'   |---|---|---|---|
#'   | 10 | 0 | 50 | W |
#'   | 10 | .25 | 20, 50 | W |
#'   | 10 | .50 | 5, 20, 50 | W |
#'   | 10 | .64 | 5, 20 | W |
#'   | 10 | .64 | 50 | N, W |
#'   | 10 | .80 | 20, 50 | N |
#'   | 20 | .80 | 5 | W |
#'   | 20 | .80 | 20, 50 | N, W |
#'   | 50, 100 | .80 | 50 | N |
#'   | TPB sizes | .80 | 20 | N |
#'   | TPB sizes | .80 | 50 | N, W |
#'
#'   The two TPB layouts themselves (15 and 14 tested groups) are not blind.
#' * Scope. Known loadings only. With a fitted tau, the loadings and z
#'   depend on the estimate. A later simulation of `qtp()` fits with the
#'   default tau (`studies/sim8-check-severity`) gives the share of sound
#'   programs with a warning: `ref_coverage_narrow` warned in .088 of
#'   programs with the TPB layout (Monte Carlo SE .013). With very uneven
#'   SEs, `coverage_narrow` warned in .066 and `ref_coverage_narrow` in
#'   .064 (`studies/sim9-coverage-uneven`, 6,000 programs). So with an
#'   estimated tau these two checks give at most a note. In every
#'   other layout, each of the four checks warned in at most .02. A
#'   "too narrow" warning mostly comes from a tau that is estimated too small
#'   for the relation it names: with the true tau, none of the programs with the
#'   TPB layout had it. Other relations can have the same problem without a
#'   warning. Since 2026-12-25 `coverage_wide` always gives at most a note,
#'   because it blames right commitments when effects are not normal (see
#'   "Which checks can warn"). The numbers on its warnings in this section
#'   describe the former rule.
#'   Groups are independent in the computation (Holm's bound does not need
#'   it); groups of a `qtp_reviews()` fit that share studies are not. Each
#'   of the three coverage checks that can warn is its own family, so the
#'   probability of any false coverage warning in a program is bounded by
#'   3 x `cov_p`, not `cov_p` (derived from Holm's bound; the run did not compute it).
#'   Notes are not controlled. Groups larger than 100 rows, miscalibration other than a misstated SD, and a Holm family of the
#'   groups with `cov_warn_n` or more rows were not computed.
#'
#' @section Reproducibility:
#' Random numbers are used by the one-row-per-source draws and the simulated
#' null samples of the PIT tests. They run under `set.seed(seed)`. With more
#' than 10 relations `icc_z` draws random sign changes as well, always under
#' one fixed seed, whatever `seed` and `B` are. The caller's random-number
#' state is restored afterwards. With `seed = NULL`
#' one integer is first drawn from the current stream (so an earlier
#' [set.seed()] reproduces the result) and stored in `x$settings$seed`.
#' With `B = 0`, or without the calibration checks, only `icc_z` can use
#' random numbers. The draws take a few seconds for large fits. The exact coverage
#' tests take longer when the SEs of a relation differ, about half a minute
#' for a relation of 100 rows, also with `B = 0`. For interactive use, name
#' only the groups that you need, for example
#' `checks = c("integrity", "dependence")`.
#'
#' @section Study-level fits:
#' For fits returned by `qtp_reviews()` the clusters are papers, the
#' commitment groups are review x relation, and the evidence is the samples
#' table (each sample once). The checks that need quantities `qtp_reviews()`
#' does not yet store (rescoring under another tau, the legacy HQ checks)
#' are reported as skipped with the reason.
#'
#' The columns named by `ci`, `n` and `effect_type` are read from the effect
#' rows of the samples sheet as given to `qtp_reviews()` (`fit$sheet`), so
#' they need not be passed as moderators, and each effect is checked on its
#' own even when several effects of a sample were averaged into a composite:
#' * `ci_consistency` compares each effect's estimate and SE with its own
#'   interval, and also checks every row of the reviews sheet
#'   (`fit$reviews`: the published `estimate` and `se` against the `ci`
#'   columns, which must then be on the same analysis scale) when it has the
#'   `ci` columns. Its table `ci` has a column `table`: `sheet` (`row` is the
#'   row of the samples sheet), `samples` (`row` is the row of
#'   `fit$samples`) or `reviews` (the row of `fit$reviews`).
#' * `implied_n` compares the sample size with the N implied by each
#'   effect's own SE (the composite's SE would imply too large an N); the
#'   implied-N range and the rows implying fewer than `implied_n_min`
#'   participants are those of the samples table.
#' * `effect_type` classifies the usable effect rows of the samples scored
#'   in at least one review. The type of a published estimate comes from the
#'   column `corrected` of the reviews sheet: `TRUE` is corrected and `FALSE`
#'   is observed (not known when its scored rows are partial, because the
#'   column does not tell these two apart). A blank or a missing column
#'   counts as `FALSE`, but where no scored row is observed it gives a note
#'   that asks for the entry, not a mismatch. A recomputed commitment has the type of its members, and the type
#'   of a theory value is not known. A review is a mismatch when none of its
#'   scored rows has its type.
#'
#' A column missing from the sheet is looked for in `fit$samples` and
#' `fit$rows` instead, where only moderator columns are kept. When
#' `qtp_reviews()` was given a table from [qtp_samples()], there is no sheet
#' (`fit$sheet` is `NULL`), and only the columns of that table are seen:
#' keep them with `qtp_samples(moderators = )`, which requires them to be
#' constant within a sample, or pass the sheet itself to `qtp_reviews()`.
#'
#' @param fit A `qtp_fit` returned by [qtp()], or a fit returned by
#'   `qtp_reviews()`.
#' @param checks `"all"` or a subset of `"integrity"`, `"heterogeneity"`,
#'   `"dependence"`, `"calibration"`, `"comparability"`, `"influence"` and
#'   `"hq"`.
#' @param B Number of one-row-per-source draws for the PIT tests; `0`
#'   skips them (and the simulated shared-error null).
#' @param seed `NULL` or one whole number; see Reproducibility.
#' @param aux_tau Estimator of tau for the checks' own random-effects
#'   computations (founder deviation, trend, PET, the sign and outlier
#'   residuals and the second tau-aware HQ variant): `"PM"` (Paule-Mandel,
#'   default), `"REML"` or `"DL"`. It never changes the scores being
#'   checked.
#' @param level Level of the Q-profile confidence interval for tau.
#' @param scale The effect scale: `"auto"` (correlations when a `metric`
#'   column says so or, without one, when every estimate and commitment
#'   lies in (-1, 1); Fisher z when `metric` says so), `"r"`, `"fisher_z"`
#'   or `"other"`. Used by `implied_n`, `scale_bounds` and the message of
#'   `pet`. `"auto"` reads the metrics `r`, `cor`, `corr`, `correlation`,
#'   `Pearson`, `Pearson r` and `Pearson's r` as correlations, and `z`, `zr`,
#'   `fz`, `Fisher z`, `Fisher's z` and `Fisher r-to-z` as Fisher z. Case,
#'   spaces and punctuation do not matter. Any other metric, or a mix of the
#'   two, is `"other"`.
#' @param effect_type Name of an optional column classifying each
#'   estimate as observed, corrected or partial; `NULL` skips the check.
#'   For `qtp_reviews()` fits, a column of the samples sheet (see
#'   Study-level fits).
#' @param ci Names of optional columns holding the lower and upper bounds
#'   of each estimate's 95% confidence interval, on the scale of the
#'   estimate. For `qtp_reviews()` fits, columns of the samples sheet, the
#'   reviews sheet or both (see Study-level fits).
#' @param n Name of an optional sample-size column. `NULL` looks for `n`,
#'   `N` and `N_effective`; `FALSE` skips the comparison. For
#'   `qtp_reviews()` fits, a column of the samples sheet (see Study-level
#'   fits).
#' @param thresholds A named list overriding entries of
#'   [qtp_check_thresholds()].
#' @param ... Unused; unknown arguments are an error.
#' @param single_studies Is every row one study, and not an average over
#'   studies? `TRUE` runs the check `significance_line`. The default is `FALSE`
#'   for `qtp()` and `TRUE` for `qtp_reviews()`, whose samples are single
#'   studies. A sample whose estimate averages several effects is left out. An
#'   average that you made yourself before is not recognized.
#' @return An object of class `qtp_check`: a list with `flags` (one row per
#'   finding: `assumption`, `check`, `scope`, `id`, `statistic`, `value`,
#'   `threshold`, `severity`, `untested_cutoff` (`TRUE` for a finding past a
#'   cut-off that has no warrant yet), `message`), the tables `tau`,
#'   `tau_sensitivity`, `dependence`, `overlap`, `calibration`, `coverage`,
#'   `scale`, `influence`, `influence_units`, `effect_type`, `founder`,
#'   `trend`, `labels`, `duplicates`, `ci`, `sign`, `se_rounding`,
#'   `implied_n` and `hq` (`NULL` when not computed), and `settings`. Use
#'   `print()`, `summary()` (one row per check) and `as.data.frame()`. The
#'   columns of the tables are not all described on this page and may change.
#' @references
#' Anderson, T. W., & Darling, D. A. (1954). A test of goodness of fit.
#' *Journal of the American Statistical Association, 49*, 765-769.
#'
#' Bakirov, N. K., & Szekely, G. J. (2005). Student's t-test for Gaussian
#' scale mixtures. *Zapiski Nauchnykh Seminarov POMI, 328*, 5-19.
#'
#' Bell, R. M., & McCaffrey, D. F. (2002). Bias reduction in standard
#' errors for linear regression with multi-stage samples. *Survey
#' Methodology, 28*, 169-181.
#'
#' Belsley, D. A., Kuh, E., & Welsch, R. E. (1980). *Regression
#' diagnostics*. Wiley.
#'
#' DerSimonian, R., & Laird, N. (1986). Meta-analysis in clinical trials.
#' *Controlled Clinical Trials, 7*, 177-188.
#'
#' Fisher, Z., & Tipton, E. (2015). *robumeta: An R-package for robust
#' variance estimation in meta-analysis*. arXiv:1503.02220.
#'
#' Ibragimov, R., & Muller, U. K. (2010). t-statistic based correlation and
#' heterogeneity robust inference. *Journal of Business & Economic
#' Statistics, 28*, 453-468.
#'
#' Knapp, G., & Hartung, J. (2003). Improved tests for a random effects
#' meta-regression with a single covariate. *Statistics in Medicine, 22*,
#' 2693-2710.
#'
#' Langan, D., et al. (2019). A comparison of heterogeneity variance
#' estimators in simulated random-effects meta-analyses. *Research
#' Synthesis Methods, 10*, 83-98.
#'
#' Marsaglia, G., & Marsaglia, J. (2004). Evaluating the Anderson-Darling
#' distribution. *Journal of Statistical Software, 9*(2).
#'
#' Meinshausen, N., Meier, L., & Buhlmann, P. (2009). p-values for
#' high-dimensional regression. *Journal of the American Statistical
#' Association, 104*, 1671-1681.
#'
#' Paule, R. C., & Mandel, J. (1982). Consensus values and weighting
#' factors. *Journal of Research of the National Bureau of Standards, 87*,
#' 377-385.
#'
#' Pustejovsky, J. E., & Tipton, E. (2018). Small-sample methods for
#' cluster-robust variance estimation and hypothesis testing in fixed
#' effects models. *Journal of Business & Economic Statistics, 36*,
#' 672-683.
#'
#' Schmidt, F. L., & Hunter, J. E. (2015). *Methods of meta-analysis:
#' Correcting error and bias in research findings* (3rd ed.). Sage.
#'
#' Tipton, E. (2015). Small sample adjustments for robust variance
#' estimation with meta-regression. *Psychological Methods, 20*, 375-393.
#'
#' Veroniki, A. A., et al. (2016). Methods to estimate the between-study
#' variance and its uncertainty in meta-analysis. *Research Synthesis
#' Methods, 7*, 55-79.
#'
#' Viechtbauer, W. (2007). Confidence intervals for the amount of
#' heterogeneity in meta-analysis. *Statistics in Medicine, 26*, 37-52.
#' @family program
#' @examples
#' tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
#' fit <- suppressWarnings(qtp(tpb, commitment = "provided"))
#' \donttest{
#' # B = 50 one-row-per-source draws for the PIT tests keep this to about
#' # ten seconds; the default is B = 1000. The fit is not refitted.
#' chk <- qtp_check(fit, B = 50, seed = 1)
#' chk
#' summary(chk)
#' chk$tau[chk$tau$k >= 10, c("relation", "k", "tau_DL", "tau_PM", "tau_lo", "tau_hi")]
#' as.data.frame(chk)[1:3, c("check", "severity", "message")]
#' }
#' @export
qtp_check <- function(fit, ...) UseMethod("qtp_check")

#' @rdname qtp_check
#' @export
qtp_check.default <- function(fit, ...) {
  stop("Supply a fit returned by qtp() or qtp_reviews()", call. = FALSE)
}

#' @rdname qtp_check
#' @export
qtp_check.qtp_fit <- function(fit, checks = "all", B = 1000, seed = NULL,
                              aux_tau = c("PM", "REML", "DL"), level = 0.95,
                              scale = c("auto", "r", "fisher_z", "other"),
                              effect_type = "effect_type", ci = c("ci_lower", "ci_upper"),
                              n = NULL, thresholds = list(), ..., single_studies = FALSE) {
  opt <- check_options(checks, B, seed, aux_tau, level, scale, effect_type, ci,
                       n, thresholds, list(...), single_studies)
  check_run(check_frame_fit(fit, opt), opt)
}

#' @rdname qtp_check
#' @export
qtp_check.qtp_review_fit <- function(fit, checks = "all", B = 1000, seed = NULL,
                                     aux_tau = c("PM", "REML", "DL"), level = 0.95,
                                     scale = c("auto", "r", "fisher_z", "other"),
                                     effect_type = "effect_type", ci = c("ci_lower", "ci_upper"),
                                     n = NULL, thresholds = list(), ..., single_studies = TRUE) {
  opt <- check_options(checks, B, seed, aux_tau, level, scale, effect_type, ci,
                       n, thresholds, list(...), single_studies)
  check_run(check_frame_review(fit, opt), opt)
}

#' Default thresholds of qtp_check()
#'
#' Returns the named list of thresholds used by [qtp_check()]. Pass a list
#' with some of these names as `qtp_check(thresholds = )` to override them.
#' Each threshold is listed, with the checks that use it, in the Thresholds
#' section of [qtp_check()]. The rule of each check is given in that page's
#' sections by group (Group 1 to Group 7), and the evidence in its sections
#' "The dependence and calibration rules and their evidence" and "The tau
#' and coverage rules and their evidence". Most of these values are
#' conventions without a test of how often chance passes them, so most checks
#' give at most a note (see "Which checks can warn" there). For such a check,
#' a threshold decides when it gives a note, or when that note says "past an
#' untested cut-off"; no threshold makes it a warning.
#'
#' @return A named list. Two-element entries (`se_ci_ratio`, `tau_ratio`)
#'   give a lower and an upper bound.
#' @family program
#' @examples
#' str(qtp_check_thresholds())
#' @export
qtp_check_thresholds <- function() {
  list(dup_serious_shared = 3, dup_serious_share = .5,
       ci_tol = .005, se_ci_ratio = c(.75, 4 / 3),
       rstudent = 3, outlier_poisson_p = .01,
       se_rounded_share = .20, se_rel_err = .25, se_hq_share = .25,
       implied_n_min = 10, implied_n_ratio = 2,
       tau_ratio = c(2 / 3, 3 / 2), tau_min_k_ci = 3, min_k_loo = 5,
       icc_p = .05, deff_note = 1.25, deff_warning = 2,
       df_note = 30, df_warning = 10, df_serious = 4,
       few_clusters = 10,
       pit_warning = .05,
       tail_ratio = 2, tail_min = 5, z3_ratio = 3,
       cov_p = .025, cov_min_n = 5, cov_warn_n = 10,
       scale_mass = .05, scale_share = .10,
       dev_warning = 2,
       trend_p = .05, min_k_trend = 5, min_k_trend_flag = 10, min_k_pet = 10, min_k_sign = 4,
       infl_se = 1, flip_warning = 1,
       hq_dead = .25, hq_changed = .20, hq_top5_note = .25, hq_top5_warning = .50)
}

check_assumption_labels <- c(
  integrity = "Data integrity", heterogeneity = "Heterogeneity (tau)",
  dependence = "Independence and dependence", calibration = "Normality, calibration and scale",
  comparability = "Exchangeability and comparability", influence = "Influence",
  hq = "Legacy HQ/TQ and Bayes factor assumptions")

check_severity_levels <- c("skipped", "ok", "note", "warning", "serious")

# The checks that can give a warning or a serious finding, with the warrant
# for it: a published source, a frozen simulation of this project, or a
# contradiction in the data that needs no cut-off. Every other check gives at
# most a note: flag() in qtp_check() sees to it, and marks a finding past the
# check's cut-off with untested_cutoff = TRUE. Some checks here have parts
# without a warrant, which pass tested = FALSE to flag(). The help page lists
# these checks (section "Which checks can warn"). Register ids: see
# tools/decision-register.csv.
check_warrants <- c(
  ci_consistency = "definition",       # CHB-003: a lower bound above the upper bound only
  cluster_df = "literature",           # CHA-068, CHB-020: df < 4 only
  overlap = "simulation",              # CHB-022: studies/sim2-validation
  coverage_narrow = "simulation",      # CHA-044: studies/sim3-defaults; "narrow" with a supplied tau only
  ref_coverage_narrow = "simulation",  # with a supplied tau only
  ref_coverage_wide = "simulation",    # but not coverage_wide: studies/sim17-distributions
  effect_type = "literature",          # CHB-030
  trend = "simulation")                # CHB-033, CHB-034: a proof and studies/sim19-trend-sources

chk_whole <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x) && x == trunc(x)

# Validates the arguments shared by the qtp_check() methods.
check_options <- function(checks, B, seed, aux_tau, level, scale, effect_type, ci, n,
                          thresholds, dots, single_studies = FALSE) {
  if (length(dots))
    stop("Unknown argument(s) to qtp_check(): ",
         paste(if (is.null(names(dots))) rep("<unnamed>", length(dots)) else
           ifelse(nzchar(names(dots)), names(dots), "<unnamed>"), collapse = ", "), call. = FALSE)
  all_checks <- names(check_assumption_labels)
  if (!is.character(checks) || !length(checks) || anyNA(checks))
    stop("checks must be 'all' or a subset of ", paste0("'", all_checks, "'", collapse = ", "),
         call. = FALSE)
  if (identical(checks, "all")) checks <- all_checks
  bad <- setdiff(checks, all_checks)
  if (length(bad))
    stop("Unknown check group(s): ", paste0("'", bad, "'", collapse = ", "), "; use 'all' or ",
         paste0("'", all_checks, "'", collapse = ", "), call. = FALSE)
  checks <- all_checks[all_checks %in% checks]
  if (!chk_whole(B) || B < 0) stop("B must be a whole number of draws, 0 or more", call. = FALSE)
  if (!is.null(seed) && (!chk_whole(seed) || abs(seed) > .Machine$integer.max))
    stop("seed must be NULL or one whole number", call. = FALSE)
  aux_tau <- match.arg(aux_tau, c("PM", "REML", "DL"))
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 || level >= 1)
    stop("level must be a single number between 0 and 1", call. = FALSE)
  scale <- match.arg(scale, c("auto", "r", "fisher_z", "other"))
  if (!is.null(effect_type) && (!is.character(effect_type) || length(effect_type) != 1L ||
                                is.na(effect_type)))
    stop("effect_type must be NULL or the name of a column", call. = FALSE)
  if (!is.character(ci) || length(ci) != 2L || anyNA(ci))
    stop("ci must name two columns: the lower and the upper bound", call. = FALSE)
  if (!is.null(n) && !isFALSE(n) && (!is.character(n) || length(n) != 1L || is.na(n)))
    stop("n must be NULL, FALSE or the name of a sample-size column", call. = FALSE)
  if (!isTRUE(single_studies) && !isFALSE(single_studies))
    stop("single_studies must be TRUE or FALSE", call. = FALSE)
  th <- qtp_check_thresholds()
  if (!is.list(thresholds) || (length(thresholds) && (is.null(names(thresholds)) ||
                                                      any(!nzchar(names(thresholds))))))
    stop("thresholds must be a named list; see qtp_check_thresholds()", call. = FALSE)
  bad <- setdiff(names(thresholds), names(th))
  if (length(bad))
    stop("Unknown threshold(s): ", paste0("'", bad, "'", collapse = ", "),
         "; see names(qtp_check_thresholds())", call. = FALSE)
  for (key in names(thresholds)) {
    value <- thresholds[[key]]
    if (!is.numeric(value) || length(value) != length(th[[key]]) || any(!is.finite(value)) ||
        any(value < 0))
      stop("Threshold '", key, "' must be ", length(th[[key]]), " nonnegative number(s)",
           call. = FALSE)
    th[[key]] <- as.vector(value)
  }
  for (key in c("se_ci_ratio", "tau_ratio"))
    if (th[[key]][1L] > th[[key]][2L]) stop("Threshold '", key, "' must be increasing", call. = FALSE)
  for (key in c("min_k_sign", "min_k_loo", "min_k_trend", "min_k_pet", "min_k_trend_flag",
                "tau_min_k_ci"))
    if (th[[key]] < 3) stop("Threshold '", key, "' must be at least 3", call. = FALSE)
  for (key in c("pit_warning", "icc_p", "cov_p", "trend_p", "outlier_poisson_p"))
    if (th[[key]] >= 1) stop("Threshold '", key, "' must be a probability below 1", call. = FALSE)
  list(checks = checks, B = as.integer(B), seed = seed, aux_tau = aux_tau, level = level,
       scale = scale, effect_type = effect_type, ci = ci, n = n, th = th, single_studies = single_studies)
}

# ------------------------------------------------------------------ check frames

# Unit labels for rows: "source relation (year)", with the row number added
# when that label is not unique.
check_row_labels <- function(source, relation, year, row) {
  label <- paste0(source, " ", relation, " (", year, ")")
  dup <- duplicated(label) | duplicated(label, fromLast = TRUE)
  label[dup] <- paste0(label[dup], " #", row[dup])
  label
}

# One label per combination of some ID columns, separated by spaces. Where two
# combinations would read the same (review "A" with relation "b c", and "A b"
# with "c"), their parts are quoted, so that the groups stay apart.
chk_labels <- function(...) {
  label <- paste(...)
  first <- !duplicated(paste(..., sep = "\r"))
  clash <- label %in% label[first][duplicated(label[first])]
  if (any(clash))
    label[clash] <- do.call(paste, lapply(list(...), function(x) paste0("'", x[clash], "'")))
  label
}

chk_sort <- function(x) sort(unique(x), method = "radix")

# A CI or sample-size column as numbers. A factor holds its numbers as text;
# text that is not a number is NA here and named by chk_not_number().
chk_number <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  suppressWarnings(as.numeric(x))
}

# Per row, the first entry of the given columns that is not a number, or NA.
chk_not_number <- function(columns) {
  out <- rep(NA_character_, length(columns[[1L]]))
  for (x in rev(unname(as.list(columns)))) if (is.character(x) || is.factor(x)) {
    x <- blank_to_na(x)
    bad <- !is.na(x) & is.na(chk_number(x))
    out[bad] <- x[bad]
  }
  out
}

chk_require <- function(d, columns, what) {
  absent <- setdiff(columns, names(d))
  if (length(absent))
    stop(what, " lacks column(s) ", paste(absent, collapse = ", "), "; refit the model", call. = FALSE)
}

# The metric that a label names: "r", "fisher_z", or NA for any other.
metric_kind <- function(metric) {
  m <- chk_label_key(metric)
  ifelse(m %in% c("r", "cor", "corr", "correlation", "pearson", "pearsonr", "pearsonsr"), "r",
         ifelse(m %in% c("z", "zr", "fz", "fisherz", "fishersz", "fisherrtoz"), "fisher_z", NA_character_))
}

# How to repair labels that name one metric in several ways, or "" when they
# are different metrics.
same_metric_advice <- function(labels) {
  if (length(unique(tolower(labels))) == 1L)
    return(". The labels differ only in upper and lower case: write them alike")
  kind <- unique(metric_kind(labels))
  if (length(kind) == 1L && !is.na(kind)) return(". These are names of the same metric: write them alike")
  ""
}

# Resolves the effect scale for scale = "auto". `why` says for the messages
# what the scale rests on. The names of the metrics are listed in ?qtp_check
# (argument scale).
check_scale <- function(scale, rows, scored) {
  if (scale != "auto")
    return(list(scale = scale, assumed = FALSE, from_metric = FALSE, why = sprintf("scale = '%s'", scale)))
  if ("metric" %in% names(rows) && any(!is.na(blank_to_na(rows$metric)))) {
    metric <- unique(as.vector(stats::na.omit(blank_to_na(rows$metric))))
    kind <- unique(metric_kind(metric))
    if (length(kind) > 1L || is.na(kind)) kind <- "other"
    return(list(scale = kind, assumed = FALSE, from_metric = TRUE,
                why = paste("metric", chk_list(paste0("'", metric, "'")))))
  }
  inside <- all(abs(rows$estimate) < 1, na.rm = TRUE) && all(abs(scored$delta) < 1, na.rm = TRUE)
  list(scale = if (inside) "r" else "other", assumed = inside, from_metric = FALSE,
       why = if (inside) "every estimate and commitment lies in (-1, 1)" else
         "an estimate or commitment lies outside (-1, 1)")
}

# What to do when an effect scale was not recognized, for the skip messages of
# a check that can use the scales `usable`. Without a metric column some value
# lies outside (-1, 1), so the values are not correlations.
chk_scale_advice <- function(sc, usable) {
  if (sc$scale != "other" || startsWith(sc$why, "scale =")) return("")
  usable <- setdiff(usable, if (!sc$from_metric) "r")
  if (!length(usable)) return("")
  sprintf(" If the values are %s, set %s.",
          paste(c(r = "correlations", fisher_z = "Fisher z")[usable], collapse = " or "),
          paste0("scale = '", usable, "'", collapse = " or "))
}

check_columns_exist <- function(opt, tables) {
  has <- function(col) any(vapply(tables, function(t) col %in% names(t), logical(1)))
  if (!is.null(opt$effect_type) && opt$effect_type != "effect_type" && !has(opt$effect_type))
    stop("Column '", opt$effect_type, "' (effect_type) not found", call. = FALSE)
  if (!identical(unname(opt$ci), c("ci_lower", "ci_upper")) && !all(vapply(opt$ci, has, logical(1))))
    stop("CI column(s) not found: ", paste(opt$ci[!vapply(opt$ci, has, logical(1))], collapse = ", "),
         call. = FALSE)
  if (is.character(opt$n) && !has(opt$n))
    stop("Column '", opt$n, "' (n) not found", call. = FALSE)
}

check_n_column <- function(n, rows) {
  if (isFALSE(n)) return(NULL)
  if (is.character(n)) return(n)
  hit <- intersect(c("n", "N", "N_effective"), names(rows))
  if (length(hit)) hit[1L] else NULL
}

# The commitment's SD, the part of the predictive SD that every row scored
# against the commitment shares: column commitment_sd, or the predictive
# variance beyond sampling error and tau.
chk_commitment_sd <- function(s) {
  if ("commitment_sd" %in% names(s)) return(ifelse(is.na(s$commitment_sd), 0, s$commitment_sd))
  sqrt(pmax(0, s$pred_sd^2 - s$se^2 - s$tau^2))
}

# The check frame of a qtp() fit.
check_frame_fit <- function(fit, opt) {
  if (!is.list(fit) || !is.data.frame(fit$rows)) stop("Supply a fit returned by qtp()", call. = FALSE)
  d <- fit$rows
  chk_require(d, c("relation", "source_id", "year", "estimate", "se", "included", "delta",
                   "delta_se", "anchor_id", "anchor_type", "anchor_tau_share", "tau", "pred_sd", "z",
                   "crps", "covered_95", "ref_delta", "ref_delta_se", "skill_log", "skill_crps"),
              "fit$rows")
  check_columns_exist(opt, list(d))
  d$.row <- seq_len(nrow(d))
  d$.scored <- d$included & !is.na(d$crps)
  ev <- evidence_rows(d)
  s <- d[d$.scored, , drop = FALSE]
  if (!nrow(s)) stop("The fit has no scored rows, so there is nothing to check", call. = FALSE)
  s$.cluster <- s$source_id
  s$.group <- s$relation
  s$.ref_sd <- sqrt(s$se^2 + s$ref_delta_se^2 + s$tau^2)
  s$.ref_z <- (s$estimate - s$ref_delta) / s$.ref_sd
  s$.commitment_sd <- chk_commitment_sd(s)
  s$.skill <- !is.na(s$skill_log) & !is.na(s$skill_crps)
  s$.unit <- check_row_labels(s$source_id, s$relation, s$year, s$.row)
  mode <- if (is.character(fit$tau)) fit$tau else "supplied"
  # The later evidence of one commitment: other sources, not before its
  # anchor, each repeated row once. Same-source and before-anchor are decided
  # relative to this commitment (as qtp() sets them), not read from the copy
  # of a row that evidence_rows() kept, which may belong to another stacked
  # theory version with another anchor.
  later <- function(key) {
    own <- d$relation == key$relation & d$delta %in% key$delta & d$anchor_id %in% key$anchor_id
    same <- if (is.na(key$anchor_id)) rep(d$same_source[own][1L], nrow(d)) else
      d$source_id %in% split_ids(key$anchor_id)[[1L]]
    before <- d$year < (if ("anchor_year" %in% names(key)) key$anchor_year else NA_real_)
    cand <- d$relation == key$relation & !is.na(d$estimate) & !is.na(d$se) & same %in% FALSE &
      !(before %in% TRUE)
    k <- paste(d$relation, d$source_id, d$year, d$estimate, d$se, sep = "\r")
    out <- cand
    out[cand] <- !duplicated(k[cand])
    out
  }
  list(class = "qtp_fit", fit = fit, rows = d, ev = ev, evidence = d[ev, , drop = FALSE],
       scored = s, mode = mode, tau_method = fit$tau_method %||% "DL",
       framework = fit$evidence %||% "both", reference = fit$reference %||% "cumulative",
       alpha = fit$alpha %||% .05, beta = fit$beta %||% .05,
       scale = check_scale(opt$scale, d, s), n_col = check_n_column(opt$n, d),
       words = list(cluster = "source", clusters = "sources", group = "relation",
                    groups = "relations", rows = "scored rows", Cluster = "Source"),
       units = list(row = ".unit", source = ".cluster", relation = ".group"),
       group_unit = "relation", rescore = TRUE, hq = TRUE,
       founder_keys = function() check_founder_keys_fit(d, s, later),
       overlap = function() check_overlap_fit(s), comma_cells = chk_comma_cells(s),
       effect_rows = d, published = NULL)
}

check_founder_keys_fit <- function(d, s, later) {
  # Rows of one value that state another uncertainty or year were scored with
  # another commitment, so each of these is compared
  parts <- intersect(c("relation", "delta", "delta_se", "anchor_id", "anchor_type", "anchor_year"), names(s))
  keys <- unique(s[parts])
  out <- lapply(seq_len(nrow(keys)), function(i) {
    k <- keys[i, , drop = FALSE]
    rows <- Reduce(`&`, lapply(parts, function(p) s[[p]] %in% k[[p]]))
    e <- d[later(k), , drop = FALSE]
    list(relation = k$relation, anchor = k$anchor_id, anchor_type = k$anchor_type, delta = k$delta,
         delta_se = s$delta_se[rows][1L], u = max(s$.commitment_sd[rows]), anchor_year = k$anchor_year %||% NA_real_,
         anchor_tau_share = s$anchor_tau_share[rows][1L],
         rows = s$.row[rows], estimate = e$estimate, se = e$se, source = e$source_id, label = k$relation)
  })
  # Another anchor_year (or a blank one) that leaves the later evidence the
  # same is one comparison
  same <- lapply(out, `[`, c("relation", "anchor", "anchor_type", "delta", "delta_se", "estimate", "se", "source"))
  unname(lapply(split(out, match(same, unique(same))), function(o) {
    o[[1L]]$rows <- sort(unlist(lapply(o, `[[`, "rows")))
    o[[1L]]
  }))
}

# The scored rows whose primary_studies cell holds a comma but no semicolon.
# IDs are separated by semicolons, so such a cell is read as one ID.
chk_comma_cells <- function(s) {
  if (!"primary_studies" %in% names(s)) return(integer())
  x <- as.character(s$primary_studies)
  s$.row[grepl(",", x, fixed = TRUE) & !grepl(";", x, fixed = TRUE)]
}

check_overlap_fit <- function(s) {
  if (!"primary_studies" %in% names(s))
    return(list(state = "unknown", detail = "no primary_studies column"))
  ids <- split_ids(blank_to_na(s$primary_studies))
  listed <- lengths(ids) > 0L
  if (!any(listed)) return(list(state = "unknown", detail = "primary_studies is empty"))
  pairs <- unique(data.frame(cluster = rep(s$.cluster, lengths(ids)), study = unlist(ids),
                             stringsAsFactors = FALSE))
  shared <- unique(pairs$study[duplicated(pairs$study)])
  # Sharing that is known stays known when other rows list nothing
  state <- if (length(shared)) "known_shared" else if (!all(listed)) "partial" else "known_none"
  list(state = state, detail = sprintf(
    "%d of %d scored rows list primary studies; %d studies appear under more than one source",
    sum(listed), length(listed), length(shared)))
}

# The check frame of a qtp_reviews() fit. Only columns documented in
# ?qtp_reviews are used, and each is checked for before use. The CI, sample
# size and effect_type columns are read from the effect rows of the samples
# sheet (fit$sheet) when it has them, else from fit$samples and fit$rows
# (moderators); the CI check also runs on fit$reviews.
check_frame_review <- function(fit, opt) {
  if (!is.list(fit) || !is.data.frame(fit$rows)) stop("Supply a fit returned by qtp_reviews()", call. = FALSE)
  d <- fit$rows
  chk_require(d, c("review_id", "relation", "sample_id", "source_id", "year", "estimate", "se",
                   "included", "delta", "tau", "pred_sd", "z", "crps", "covered_95", "ref_delta",
                   "ref_delta_se", "skill_log", "skill_crps"), "fit$rows")
  if (!"paper_id" %in% names(d)) d$paper_id <- d$source_id
  d$.row <- seq_len(nrow(d))
  d$.scored <- d$included & !is.na(d$crps)
  s <- d[d$.scored, , drop = FALSE]
  if (!nrow(s)) stop("The fit has no scored rows, so there is nothing to check", call. = FALSE)
  s$.cluster <- s$paper_id
  s$.group <- chk_labels(s$review_id, s$relation)
  s$.ref_sd <- sqrt(s$se^2 + s$ref_delta_se^2 + s$tau^2)
  s$.ref_z <- (s$estimate - s$ref_delta) / s$.ref_sd
  s$.commitment_sd <- chk_commitment_sd(s)
  s$.skill <- !is.na(s$skill_log) & !is.na(s$skill_crps) &
    (if ("ref_status" %in% names(s)) s$ref_status %in% "ok" else TRUE)
  s$.unit <- chk_labels(s$review_id, s$relation, s$sample_id)
  s$.sample <- chk_labels(s$relation, s$sample_id)
  # Evidence: each sample once (the samples table when the fit has one).
  smp <- fit$samples
  if (is.data.frame(smp) && all(c("relation", "sample_id", "year", "estimate", "se") %in% names(smp))) {
    smp <- as.data.frame(smp, stringsAsFactors = FALSE)
    if (!"paper_id" %in% names(smp)) smp$paper_id <- smp$sample_id
  } else {
    smp <- d[!duplicated(paste(d$relation, d$sample_id, sep = "\r")),
             intersect(c("relation", "sample_id", "paper_id", "year", "estimate", "se"), names(d)),
             drop = FALSE]
  }
  smp$source_id <- smp$paper_id
  smp$.row <- seq_len(nrow(smp))
  key <- paste(smp$relation, smp$sample_id, sep = "\r")
  smp$.scored <- key %in% paste(s$relation, s$sample_id, sep = "\r")
  ev <- !is.na(smp$estimate) & !is.na(smp$se)
  sheet <- check_review_sheet(fit$sheet, s)
  rv <- fit$reviews
  check_columns_exist(opt, Filter(is.data.frame, list(d, smp, rv, sheet)))
  has <- function(t, cols) is.data.frame(t) && length(cols) > 0L && all(cols %in% names(t))
  # CI bounds: each effect against its own interval, and each review.
  ci_rows <- list(sheet = if (has(sheet, opt$ci)) sheet, samples = if (!has(sheet, opt$ci)) smp)
  if (has(rv, c("review_id", "relation", "estimate", "se", opt$ci))) {
    rv <- as.data.frame(rv, stringsAsFactors = FALSE)
    rv$source_id <- rv$review_id
    rv$.row <- seq_len(nrow(rv))
    ci_rows$reviews <- rv
  }
  # Sample size: compared with the SE of each effect when the sheet has it.
  n_rows <- smp
  n_col <- check_n_column(opt$n, smp)
  sheet_n <- if (is.data.frame(sheet)) check_n_column(opt$n, sheet)
  n_sheet <- has(sheet, sheet_n)
  if (n_sheet) {
    n_rows <- sheet
    n_col <- sheet_n
  }
  effect_rows <- if (!is.null(opt$effect_type) && has(sheet, opt$effect_type)) sheet else d
  mode <- if (is.character(fit$tau)) fit$tau else "supplied"
  list(class = "qtp_review_fit", fit = fit, rows = smp, ev = ev, evidence = smp[ev, , drop = FALSE],
       scored = s, mode = mode, tau_method = fit$tau_method %||% "DL",
       framework = "none", reference = fit$reference %||% "cumulative",
       scale = check_scale(opt$scale, smp, s), n_col = n_col, n_rows = n_rows, n_sheet = n_sheet,
       ci_rows = Filter(Negate(is.null), ci_rows),
       words = list(cluster = "paper", clusters = "papers", group = "review x relation group",
                    groups = "review x relation groups", rows = "scored review-sample pairs",
                    Cluster = "Paper"),
       units = list(pair = ".unit", sample = ".sample", paper = ".cluster", review = ".group"),
       group_unit = "review",
       rescore = FALSE, hq = FALSE,
       rescore_reason = paste("not available for fits of qtp_reviews(). Refit with tau_lo and with tau_hi of",
                              "the tau table of this check, as in qtp_reviews(..., tau = ), and compare"),
       founder_keys = function() check_founder_keys_review(s),
       overlap = function() check_overlap_review(fit), comma_cells = integer(),
       review_types = function(col) check_review_types(effect_rows, col, d, s, fit$reviews),
       old_fit = is.null(fit$reviews$corrected_supplied),
       effect_rows = effect_rows, published = fit$reviews)
}

# The effect rows of a review fit's samples sheet (fit$sheet), with the
# columns the integrity checks use: source_id (the paper), .row (the row of
# the sheet) and .scored (a usable effect of a sample scored in some review).
# NULL for fits without a sheet.
check_review_sheet <- function(sheet, s) {
  if (!is.data.frame(sheet) || !all(c("relation", "sample_id", "estimate", "se") %in% names(sheet)))
    return(NULL)
  sheet <- as.data.frame(sheet, stringsAsFactors = FALSE)
  if (!"paper_id" %in% names(sheet)) sheet$paper_id <- sheet$sample_id
  sheet$source_id <- sheet$paper_id
  sheet$.row <- if ("sheet_row" %in% names(sheet)) sheet$sheet_row else seq_len(nrow(sheet))
  sheet$.scored <- paste(sheet$relation, sheet$sample_id, sep = "\r") %in%
    paste(s$relation, s$sample_id, sep = "\r") & !is.na(sheet$estimate) & !is.na(sheet$se)
  sheet
}

check_founder_keys_review <- function(s) {
  groups <- split(seq_len(nrow(s)), factor(s$.group, levels = unique(s$.group)))
  lapply(groups, function(i) {
    e <- s[i, , drop = FALSE]
    e <- e[!is.na(e$estimate) & !is.na(e$se), , drop = FALSE]
    later <- e$status %in% c("after_cutoff", "after_review")
    # u adds the heterogeneity that a fixed-effect SE leaves out
    # (studies/direct-test-reviews). With a prequential tau it differs between
    # rows: the largest of the later ones is the most cautious.
    u <- if (any(later)) e$.commitment_sd[later] else s$.commitment_sd[i]
    list(relation = s$relation[i[1L]], anchor = s$review_id[i[1L]], u = max(u), later = later,
         anchor_type = if ("anchor_type" %in% names(s)) s$anchor_type[i[1L]] else "published_review",
         delta = s$delta[i[1L]], delta_se = if ("delta_se" %in% names(s)) s$delta_se[i[1L]] else NA,
         estimate = e$estimate, se = e$se, source = e$.cluster, label = s$.group[i[1L]])
  })
}

check_overlap_review <- function(fit) {
  mem <- fit$membership
  state <- if (is.data.frame(mem) && nrow(mem)) "known_none" else "declared_none"
  list(state = state, detail = paste("scored rows are distinct primary samples, so primary-study",
                                     "double counting is resolved by design"))
}

# ------------------------------------------------------------------ numerics

# Seeds and the caller's random-number state. The generator is R's default one,
# whatever the user has chosen, so that a seed always gives the same result.
chk_with_seed <- function(seed, expr) {
  genv <- globalenv()
  kind <- RNGkind()
  had <- exists(".Random.seed", envir = genv, inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = genv, inherits = FALSE) else NULL
  on.exit({
    suppressWarnings(RNGkind(kind[1L], kind[2L], kind[3L]))
    if (had) assign(".Random.seed", old, envir = genv) else
      if (exists(".Random.seed", envir = genv, inherits = FALSE)) rm(".Random.seed", envir = genv)
  })
  set.seed(seed, "default", "default", "default")
  expr
}

# One-way ANOVA ICC of x by cluster, after centring on `centre_by` groups.
chk_icc <- function(x, cluster, centre_by = NULL) {
  ok <- !is.na(x) & !is.na(cluster)
  x <- x[ok]
  cl <- as.character(cluster[ok])
  if (!is.null(centre_by)) x <- x - stats::ave(x, as.character(centre_by[ok]))
  n <- length(x)
  m <- table(cl)
  G <- length(m)
  na <- c(icc = NA_real_, icc_raw = NA_real_, MSB = NA_real_, MSW = NA_real_, n0 = NA_real_)
  if (G < 2L || n <= G) return(na)
  xc <- tapply(x, cl, mean)
  MSB <- sum(m * (xc[names(m)] - mean(x))^2) / (G - 1)
  MSW <- sum((x - xc[cl])^2) / (n - G)
  n0 <- (n - sum(m^2) / n) / (G - 1)
  denom <- MSB + (n0 - 1) * MSW
  raw <- if (denom > 0) (MSB - MSW) / denom else NA_real_
  c(icc = if (is.na(raw)) NA_real_ else max(0, raw), icc_raw = raw, MSB = MSB, MSW = MSW, n0 = n0)
}

# Mean with naive, CR1 and CR2 standard errors and the Satterthwaite df of
# the intercept-only model, in closed form.
chk_cr2 <- function(x, cluster, mu0 = 0) {
  ok <- !is.na(x) & !is.na(cluster)
  x <- x[ok]
  cl <- as.character(cluster[ok])
  n <- length(x)
  out <- c(n = n, clusters = 0, G_eff = NA_real_, mean = NA_real_, se_naive = NA_real_,
           se_cr1 = NA_real_, se_cr2 = NA_real_, df = NA_real_, p = NA_real_)
  if (!n) return(out)
  m <- as.vector(rowsum(rep(1, n), cl))
  G <- length(m)
  xbar <- mean(x)
  out[c("clusters", "G_eff", "mean")] <- c(G, n^2 / sum(m^2), xbar)
  if (n > 1L) out[["se_naive"]] <- stats::sd(x) / sqrt(n)
  if (G < 2L) return(out)
  S <- as.vector(rowsum(x - xbar, cl))
  p <- m / n
  q <- p^2 / (1 - p)
  se2 <- sqrt(sum(S^2 / (1 - p)) / n^2)
  df <- 1 / (sum(p^2) + sum(q)^2 - sum(q^2))
  out[c("se_cr1", "se_cr2", "df", "p")] <-
    c(sqrt(G / (G - 1) * sum(S^2)) / n, se2, df,
      if (se2 > 0) 2 * stats::pt(-abs((xbar - mu0) / se2), df) else NA_real_)
  out
}

# Mean and CR2 SE of x with each unit left out, updating cluster totals
# (O(G) per unit). Returns a data frame with one row per unit.
chk_leave_out <- function(x, cluster, unit) {
  n <- length(x)
  cl <- as.character(cluster)
  un <- as.character(unit)
  m <- mean(x)
  xc <- x - m
  lev <- unique(cl)
  ci <- match(cl, lev)
  Tc <- vapply(split(xc, factor(ci, levels = seq_along(lev))), sum, numeric(1))
  Mc <- tabulate(ci, length(lev))
  units <- unique(un)
  idx <- split(seq_len(n), factor(un, levels = units))
  res <- vapply(idx, function(i) {
    n2 <- n - length(i)
    if (n2 < 1L) return(c(NA_real_, NA_real_))
    Tn <- Tc
    Mn <- Mc
    k <- ci[i]
    Tn <- Tn - tabulate_sum(xc[i], k, length(lev))
    Mn <- Mn - tabulate(k, length(lev))
    shift <- -sum(xc[i]) / n2
    keep <- Mn > 0
    if (sum(keep) < 2L) return(c(m + shift, NA_real_))
    S <- Tn[keep] - shift * Mn[keep]
    p <- Mn[keep] / n2
    c(m + shift, sqrt(sum(S^2 / (1 - p))) / n2)
  }, numeric(2))
  data.frame(unit = units, n_unit = lengths(idx, use.names = FALSE), mean_without = res[1L, ],
             se_without = res[2L, ], stringsAsFactors = FALSE)
}

# The ICC that chk_icc(x, cluster, group) gives on average when rows of one
# cluster correlate `rho`: the same formula with the expected mean squares.
# Centering each group also removes differences between clusters, so it can be
# well below `rho`. With Z the indicators of the clusters and M the centering,
# A = Z'MZ. The sum of squares between clusters has the expectation
# (1 - rho) sum(A_ii / m_i) + rho sum(A_ij^2 / m_j), and the total sum of squares
# (1 - rho) (rows - groups) + rho sum(A_ii).
chk_icc_expected <- function(cluster, group, rho) {
  N <- unclass(table(as.character(cluster), as.character(group)))
  m <- rowSums(N)
  n <- sum(m)
  G <- length(m)
  A <- diag(m, G) - N %*% (t(N) / colSums(N))
  between <- (1 - rho) * sum(diag(A) / m) + rho * sum(A^2 / m)
  within <- (1 - rho) * (n - ncol(N)) + rho * sum(diag(A)) - between
  msb <- between / (G - 1)
  msw <- within / (n - G)
  (msb - msw) / (msb + ((n - sum(m^2) / n) / (G - 1) - 1) * msw)
}

# Sign-flip test of whether the errors of one source resemble each other in
# different relations. r is the residual of an estimate from the weighted mean
# of its relation, divided by its SD sqrt(tau2 + SE^2), with one tau2 for the
# program. A slope on the SE that all relations share is taken out, so that
# imprecise sources with larger estimates do not look dependent. The statistic
# is the sum over sources of the squared sum of their r, and its reference
# distribution comes from turning the signs of whole relations. If errors are
# symmetric and independent between relations, and no such slope exists, the
# test is exact, also with an estimated tau and few estimates per relation
# (studies/sim20-check-levels). No commitment enters. `p` is NA, with the
# reason in `why`, if the relations have fewer than five links ("links"), if
# less than a tenth of the information is left after the slope ("left"), if
# the estimates vary by rounding error only ("constant"), or if no change of
# signs gives a p below .05 ("few"). This last reason is the same for every
# change of signs, so the test stays exact.
chk_source_flip <- function(y, se, tau2, cluster, group, seed = 1L) {
  cluster <- as.character(cluster)
  group <- as.character(group)
  # A relation with the rows of one source says nothing about sources
  pairs <- unique(data.frame(group, cluster))$group
  use <- group %in% pairs[duplicated(pairs)]
  y <- y[use]
  se <- se[use]
  # The result must not depend on the order of the rows
  g <- match(group[use], sort(unique(group[use]), method = "radix"))
  s <- match(cluster[use], unique(cluster[use]))
  R <- length(unique(g))
  # Relations that are linked by shared sources get the same number
  set <- seq_len(R)
  repeat {
    low <- as.vector(tapply(stats::ave(set[g], s, FUN = min), g, min))
    if (all(low == set)) break
    set <- low
  }
  sets <- length(unique(set))
  none <- function(why) list(p = NA_real_, relations = R, sets = sets, why = why)
  if (R - sets < 5L) return(none("links"))
  by <- function(x) rowsum(x, g)
  sd <- sqrt(tau2 + se^2)
  w <- min(sd) / sd
  size <- as.vector(by(w^2))
  res <- function(x) x - w * (by(w * x) / size)[g, , drop = FALSE]
  # Taking a constant from each relation changes no residual and saves digits
  r <- res(cbind(w * (y - stats::ave(y, g))))[, 1L]
  rss <- sum(r^2)
  if (!rss > 1e-28 * sum((w * y)^2)) return(none("constant"))
  o <- res(cbind(w * se / max(se)))[, 1L]                            # 0 when each relation has one SE
  slope <- sum(o^2) > 1e-9 * length(y)
  cells <- function(x) tapply(x, list(factor(g, seq_len(R)), s), sum, default = 0)
  if (slope) {
    # Without the slope, the statistic is z'BB'z for independent standardized
    # errors z. What is left: the squared entries of BB' for rows of different
    # relations, after the slope and before. The entries for all rows have the
    # same sum of squares as those of B'B, which is much smaller.
    B <- res(outer(s, seq_len(max(s)), `==`) + 0)
    BB <- diag(tabulate(s)) - crossprod(cells(w) / sqrt(size))
    v <- colSums(cells(o)) / sqrt(sum(o^2))
    squares <- function(B) sum((if (nrow(B) < ncol(B)) tcrossprod(B) else crossprod(B))^2)
    between <- function(BB, B) sum(BB^2) - sum(vapply(split(seq_along(g), g), function(i) squares(B[i, , drop = FALSE]), 0))
    if (between(BB - tcrossprod(v), B - outer(o, v) / sqrt(sum(o^2))) < .10 * between(BB, B)) return(none("left"))
  }
  S <- chk_signs(R, set, seed)
  D <- S %*% cells(r)
  stat <- rowSums(D^2)
  if (slope) {
    O <- colSums(cells(o))
    b <- as.vector(S %*% by(r * o)) / sum(o^2)
    stat <- stat - 2 * b * as.vector(D %*% O) + b^2 * sum(O^2)
  }
  if (mean(stat >= max(stat) - 1e-9 * rss) >= .05) return(none("few"))
  list(p = mean(stat >= stat[1L] - 1e-9 * rss), relations = R, sets = sets, why = "")
}

# The sign changes of chk_source_flip(), one row each, the first one without a
# change. Up to 10 relations: all, up to the sign of the whole. More: the 512
# products of 9 random changes, drawn again if a twentieth or more of them turn
# only whole sets of linked relations, because then no p below .05 exists. Both
# are groups, so the test is exact for the changes that are used.
chk_signs <- function(R, set, seed) {
  if (R <= 10L) return(unname(as.matrix(expand.grid(c(list(1), rep(list(c(1, -1)), R - 1L))))))
  use <- as.matrix(expand.grid(rep(list(0:1), 9L)))
  first <- match(set, set)
  stopifnot(R - length(unique(set)) >= 5L)   # with fewer links the loop could not end
  chk_with_seed(seed, repeat {
    S <- unname(1 - 2 * ((use %*% matrix(sample(0:1, 9L * R, TRUE), 9L)) %% 2))
    if (mean(rowSums(S != S[, first]) == 0) < .05) return(S)
  })
}

tabulate_sum <- function(x, bin, nbins) {
  out <- numeric(nbins)
  s <- rowsum(x, bin)
  out[as.integer(rownames(s))] <- s[, 1L]
  out
}

# Anderson-Darling statistic of the PIT, computed from z on the log scale.
chk_ad_stat <- function(z) {
  z <- sort(z[!is.na(z)])
  n <- length(z)
  i <- seq_len(n)
  lF <- stats::pnorm(z, log.p = TRUE)
  lS <- stats::pnorm(z, lower.tail = FALSE, log.p = TRUE)
  -n - sum((2 * i - 1) * (lF + rev(lS))) / n
}

# Upper-tail p of the asymptotic Anderson-Darling distribution
# (Marsaglia & Marsaglia 2004, adinf()).
chk_ad_p <- function(A2) {
  vapply(A2, function(a) {
    if (is.na(a)) return(NA_real_)
    if (a <= 0) return(1)
    if (a >= 2)
      return(-expm1(-exp(1.0776 - (2.30695 - (.43424 - (.082433 - (.008056 - .0003146 * a) * a) *
                                                a) * a) * a)))
    cdf <- exp(-1.2337141 / a) / sqrt(a) *
      (2.00012 + (.247105 - (.0649821 - (.0347962 - (.011672 - .00168691 * a) * a) * a) * a) * a)
    min(1, max(0, 1 - cdf))
  }, numeric(1))
}

chk_ks <- function(z) {
  if (length(z) < 1L) return(c(D = NA_real_, p = NA_real_))
  k <- suppressWarnings(stats::ks.test(stats::pnorm(z), "punif"))
  c(D = unname(k$statistic), p = k$p.value)
}

# B draws of one row per cluster: a matrix of row indices with one row per
# cluster (clusters in sorted order) and one column per draw.
chk_draw_rows <- function(cluster, B) {
  cluster <- as.character(cluster)
  idx <- split(seq_along(cluster), factor(cluster, levels = chk_sort(unique(cluster))))
  matrix(vapply(seq_len(B), function(b) vapply(idx, function(r) r[sample.int(length(r), 1L)], integer(1)),
                integer(length(idx))), nrow = length(idx))
}

# KS and AD p-values on B draws of one row per cluster.
chk_resample <- function(z, cluster, B, seed) {
  force(z)
  force(cluster)
  chk_with_seed(seed, {
    S <- chk_draw_rows(cluster, B)
    vapply(seq_len(B), function(b) {
      zz <- z[S[, b]]
      c(ks = chk_ks(zz)[["p"]], ad = chk_ad_p(chk_ad_stat(zz)))
    }, c(ks = 0, ad = 0))
  })
}

# ---- the shared-error null of the PIT and coverage tests
#
# Rows scored against the same forecast (one commitment, or one reference
# forecast) share its error: z_i = (e_i - c)/sigma_i with e_i ~ N(0, sigma_i^2
# - u_i^2) of the row and c ~ N(0, u^2) of the forecast, where u_i is the
# forecast's SD (commitment_sd, or ref_delta_se). Standardized,
# z_i = sqrt(1 - r_i^2) e_i - r_i c with standard normal e_i and c and the
# loading r_i = u_i/sigma_i. Rows of different forecasts are independent.

# Loadings r = shared_sd/sd in [0, 1]; 0 for a row that is alone in its
# forecast group (its z is then N(0, 1) and independent of the others).
chk_loading <- function(sd, shared_sd, shared) {
  r <- ifelse(is.na(shared_sd) | is.na(sd) | !(sd > 0), 0, shared_sd / sd)
  r <- pmin(1, pmax(0, r))
  r[!(duplicated(shared) | duplicated(shared, fromLast = TRUE))] <- 0
  r
}

# Number of simulated null samples of the Monte Carlo PIT null.
chk_null_size <- function(B) max(2000L, as.integer(B))

# Null z for the row indices in the columns of S (one simulated sample per
# column): own errors plus one shared normal per forecast group and column.
chk_null_z <- function(S, r, g) {
  M <- ncol(S)
  C <- matrix(stats::rnorm(max(g) * M), max(g), M)
  rs <- r[S]
  matrix(sqrt(1 - rs^2) * stats::rnorm(length(S)) - rs * C[cbind(g[S], as.vector(col(S)))], nrow(S))
}

# Anderson-Darling A^2 and Kolmogorov-Smirnov D of each column of z.
chk_pit_cols <- function(Z) {
  n <- nrow(Z)
  Zs <- matrix(Z[order(col(Z), Z)], n)
  i <- seq_len(n)
  lF <- stats::pnorm(Zs, log.p = TRUE)
  lS <- stats::pnorm(Zs, lower.tail = FALSE, log.p = TRUE)
  ad <- -n - colSums((2 * i - 1) * (lF + lS[n:1, , drop = FALSE])) / n
  U <- exp(lF)
  dev <- t(pmax(i / n - U, U - (i - 1) / n))
  list(ad = ad, ks = dev[cbind(seq_len(ncol(Z)), max.col(dev, ties.method = "first"))])
}

# Monte Carlo upper-tail p-values of `obs` against the null sample `null`.
chk_mc_p <- function(obs, null) {
  M <- length(null)
  (1 + M - findInterval(obs, sort(null), left.open = TRUE)) / (M + 1)
}

chk_pit <- function(z, cluster, B, seed, label, sd = NULL, shared_sd = NULL, shared = NULL) {
  ok <- !is.na(z)
  z <- z[ok]
  cluster <- cluster[ok]
  n <- length(z)
  r <- if (is.null(shared_sd)) numeric(n) else chk_loading(sd[ok], shared_sd[ok], shared[ok])
  g <- if (is.null(shared)) seq_len(n) else match(shared[ok], unique(shared[ok]))
  u <- stats::pnorm(z)
  A2 <- chk_ad_stat(z)
  ks <- chk_ks(z)
  ad_p <- chk_ad_p(A2)
  ks_p <- ks[["p"]]
  # Asymptotic p-values when no row shares its forecast's error with another
  # (they are then exact for independent rows) or without draws (B = 0);
  # otherwise Monte Carlo p-values under the shared-error null, from M
  # simulated samples for all rows and M for random one-row-per-cluster
  # selections (pooled over selections, so each draw's p is valid).
  mc <- B > 0L && any(r > 0)
  M <- if (mc) chk_null_size(B) else 0L
  if (B > 0L && !mc) {
    rs <- chk_resample(z, cluster, B, seed)
  } else if (mc) {
    rs <- chk_with_seed(seed, {
      S <- chk_draw_rows(cluster, B)
      obs <- chk_pit_cols(matrix(z[S], nrow(S)))
      cl <- as.character(cluster)
      idx <- split(seq_len(n), factor(cl, levels = chk_sort(unique(cl))))
      m <- lengths(idx, use.names = FALSE)
      start <- cumsum(c(0L, m[-length(m)]))
      pick <- start + 1L + as.integer(floor(stats::runif(length(m) * M) * m))
      null <- chk_pit_cols(chk_null_z(matrix(unlist(idx, use.names = FALSE)[pick], length(m)), r, g))
      # All rows, in chunks of about 1e6 values.
      step <- max(1L, as.integer(1e6 %/% n))
      all_null <- list(ad = numeric(), ks = numeric())
      for (from in seq(1L, M, by = step)) {
        k <- min(step, M - from + 1L)
        x <- chk_pit_cols(chk_null_z(matrix(seq_len(n), n, k), r, g))
        all_null <- list(ad = c(all_null$ad, x$ad), ks = c(all_null$ks, x$ks))
      }
      all_obs <- chk_pit_cols(matrix(z, n))
      ad_p <- chk_mc_p(all_obs$ad, all_null$ad)
      ks_p <- chk_mc_p(all_obs$ks, all_null$ks)
      rbind(ks = chk_mc_p(obs$ks, null$ks), ad = chk_mc_p(obs$ad, null$ad))
    })
  }
  med <- function(k) if (B > 0L) stats::median(rs[k, ]) else NA_real_
  share <- function(k) if (B > 0L) mean(rs[k, ] < .05) else NA_real_
  data.frame(forecaster = label, n = n, clusters = length(unique(cluster)), ks_D = ks[["D"]],
             ks_p = ks_p, ad_A2 = A2, ad_p = ad_p, src_B = B,
             src_ks_p_median = med("ks"), src_ks_share_p05 = share("ks"),
             src_ad_p_median = med("ad"), src_ad_share_p05 = share("ad"),
             shared_r2 = mean(r^2), null_sims = M,
             tail_low = mean(u < .025), tail_high = mean(u > .975),
             n_tail_low = sum(u < .025), n_tail_high = sum(u > .975),
             z3_obs = sum(abs(z) > 3), z3_exp = n * 2 * stats::pnorm(-3),
             mean_z = mean(z), sd_z = if (n > 1L) stats::sd(z) else NA_real_,
             deciles = paste(as.integer(table(cut(u, seq(0, 1, .1), include.lowest = TRUE))),
                             collapse = " "),
             stringsAsFactors = FALSE)
}

# Null distribution P(X = 0..n) of the number of rows with |z| <= q under the
# shared-error null: given each forecast group's shared error c the count is
# Poisson-binomial; it is integrated over c by quadrature and convolved
# across groups. With all loadings 0 it is binomial.
chk_count_dist <- function(q, r, g) {
  node <- seq(-7, 7, length.out = 281L)
  w <- stats::dnorm(node)
  w <- w / sum(w)
  p0 <- 2 * stats::pnorm(q) - 1
  out <- 1
  for (k in unique(g)) {
    rr <- r[g == k]
    m <- length(rr)
    dk <- if (all(rr == 0)) stats::dbinom(0:m, m, p0) else {
      own <- pmax(sqrt(1 - rr^2), 1e-12)
      P <- matrix(0, length(node), m + 1L)
      P[, 1L] <- 1
      for (j in seq_len(m)) {
        p <- stats::pnorm((q + rr[j] * node) / own[j]) - stats::pnorm((-q + rr[j] * node) / own[j])
        P[, 2:(j + 1L)] <- P[, 2:(j + 1L)] * (1 - p) + P[, 1:j] * p
        P[, 1L] <- P[, 1L] * (1 - p)
      }
      colSums(P * w)
    }
    conv <- numeric(length(out) + m)
    for (x in seq_along(dk)) conv[x:(x + length(out) - 1L)] <- conv[x:(x + length(out) - 1L)] + dk[x] * out
    out <- conv
  }
  out
}

# Joint null distribution of (X50, X95), the numbers of a group's rows with
# |z| <= qnorm(.75) and with |z| <= qnorm(.975), under the shared-error null:
# P[a + 1, b + 1] = P(X50 = a, X95 = b), zero for a > b. Given its forecast's
# shared error c, each row falls inside the 50% interval, between the two
# limits, or outside the 95% interval; within a forecast group the cell counts
# are built row by row on the 281 nodes of chk_count_dist() (in closed form
# when the group's loadings are equal) and integrated over c, and groups are
# convolved. Rows with loading 0 are trinomial. This is
# the distribution of the joint test that the frozen test CHA-044 measured
# (studies/sim3-defaults/CHA-044/run.R, joint_pmf(), on the package's nodes).
chk_joint_dist <- function(r, g) {
  q50 <- stats::qnorm(.75)
  q95 <- stats::qnorm(.975)
  n <- length(r)
  if (all(r == 0)) {
    p95 <- 2 * stats::pnorm(q95) - 1
    p50 <- 2 * stats::pnorm(q50) - 1
    P <- outer(0:n, 0:n, function(a, b) ifelse(a <= b, stats::dbinom(b, n, p95) *
                                                 stats::dbinom(a, b, p50 / p95), 0))
    return(P)
  }
  node <- seq(-7, 7, length.out = 281L)
  w <- stats::dnorm(node)
  w <- w / sum(w)
  # One forecast group of m rows, in (a, m) coordinates: a rows inside the
  # 50% interval, m between the limits.
  block <- function(rr) {
    m <- length(rr)
    # Equal loadings: the closed-form trinomial mixture of run.R's
    # block_homog(), which gives the same values in time and memory of
    # order m^2 rather than m^3.
    if (all(rr == rr[1L])) return(chk_joint_block_equal(m, rr[1L], q50, q95, node, w))
    A <- array(0, c(length(node), m + 1L, m + 1L))
    A[, 1L, 1L] <- 1
    for (j in seq_len(m)) {
      own <- max(sqrt(1 - rr[j]^2), 1e-12)
      u <- rr[j] * node
      p1 <- stats::pnorm((q50 + u) / own) - stats::pnorm((-q50 + u) / own)
      p3 <- stats::pnorm((-q95 + u) / own) + stats::pnorm(-(q95 + u) / own)
      p2 <- (stats::pnorm((q95 + u) / own) - stats::pnorm((q50 + u) / own)) +
        (stats::pnorm((-q50 + u) / own) - stats::pnorm((-q95 + u) / own))
      B <- A * p3
      old <- A[, 1:j, 1:j, drop = FALSE]
      B[, 2:(j + 1L), 1:j] <- B[, 2:(j + 1L), 1:j, drop = FALSE] + old * p1
      B[, 1:j, 2:(j + 1L)] <- B[, 1:j, 2:(j + 1L), drop = FALSE] + old * p2
      A <- B
    }
    matrix(colSums(A * w, dims = 1L), m + 1L, m + 1L)
  }
  conv <- function(P1, P2) {
    n1 <- nrow(P1)
    n2 <- nrow(P2)
    out <- matrix(0, n1 + n2 - 1L, n1 + n2 - 1L)
    nz <- which(P2 != 0, arr.ind = TRUE)
    for (i in seq_len(nrow(nz))) {
      ra <- nz[i, 1L] - 1L + seq_len(n1)
      rm <- nz[i, 2L] - 1L + seq_len(n1)
      out[ra, rm] <- out[ra, rm] + P2[nz[i, 1L], nz[i, 2L]] * P1
    }
    out
  }
  out <- matrix(1, 1L, 1L)
  for (k in unique(g)) out <- conv(block(r[g == k]), out)
  a <- rep.int(0:n, (n + 1L):1L)
  mm <- sequence((n + 1L):1L) - 1L
  P <- matrix(0, n + 1L, n + 1L)
  P[cbind(a + 1L, a + mm + 1L)] <- out[cbind(a + 1L, mm + 1L)]
  P
}

# One forecast group of m rows with the same loading r, in (a, m)
# coordinates: given the shared error c the cell counts are trinomial, and
# the trinomial probabilities are integrated over c on the nodes. This is
# block_homog() of studies/sim3-defaults/CHA-044/run.R.
chk_joint_block_equal <- function(m, r, q50, q95, node, w) {
  if (r == 0) {
    node <- 0
    w <- 1
  }
  own <- max(sqrt(1 - r^2), 1e-12)
  u <- r * node
  p1 <- stats::pnorm((q50 + u) / own) - stats::pnorm((-q50 + u) / own)
  p2 <- (stats::pnorm((q95 + u) / own) - stats::pnorm((q50 + u) / own)) +
    (stats::pnorm((-q50 + u) / own) - stats::pnorm((-q95 + u) / own))
  p3 <- stats::pnorm((-q95 + u) / own) + stats::pnorm(-(q95 + u) / own)
  a <- rep.int(0:m, (m + 1L):1L)
  mm <- sequence((m + 1L):1L) - 1L
  o <- m - a - mm
  lc <- lgamma(m + 1) - lgamma(a + 1) - lgamma(mm + 1) - lgamma(o + 1)
  l1 <- log(pmax(p1, 1e-300))
  l2 <- log(pmax(p2, 1e-300))
  l3 <- log(pmax(p3, 1e-300))
  out <- numeric(length(a))
  for (ch in split(seq_along(node), ceiling(seq_along(node) / 128)))
    out <- out + as.vector(exp(lc + outer(a, l1[ch]) + outer(mm, l2[ch]) + outer(o, l3[ch])) %*% w[ch])
  P <- matrix(0, m + 1L, m + 1L)
  P[cbind(a + 1L, mm + 1L)] <- out
  P
}

# p-value of the joint test of "too narrow" (procedure J of the frozen test
# CHA-044): with the one-sided p-values p50(a) = P(X50 <= a) and
# p95(b) = P(X95 <= b) of every count, each possible count pair (a <= b) is
# ordered by min(p50(a), p95(b)), and the p-value of the observed pair is the
# null probability of the pairs whose minimum is at most the observed one
# (P0 is chk_joint_dist(); minima are compared to 12 significant digits, so
# ties count).
chk_joint_p <- function(P0, pn50, pn95, x50, x95) {
  n <- length(pn50) - 1L
  valid <- outer(0:n, 0:n, "<=")
  key <- signif(outer(pn50, pn95, pmin)[valid], 12)
  obs <- signif(min(pn50[x50 + 1L], pn95[x95 + 1L]), 12)
  min(1, sum(P0[valid][key <= obs]))
}

# Per-group coverage of the 50% and 95% central predictive intervals, with
# one-sided tests: binomial when no two rows of the group share a forecast,
# otherwise under the shared-error null (chk_count_dist()). p_narrow is the
# joint test of both counts (chk_joint_p()); p_narrow50 and p_narrow95 are
# the two single tests, kept as descriptions.
chk_coverage <- function(z, group, label, sd = NULL, shared_sd = NULL, shared = NULL) {
  ok <- !is.na(z)
  if (!any(ok)) return(NULL)
  groups <- split(which(ok), factor(group[ok], levels = chk_sort(group[ok])))
  q50 <- stats::qnorm(.75)
  q95 <- stats::qnorm(.975)
  out <- lapply(names(groups), function(gg) {
    i <- groups[[gg]]
    n <- length(i)
    x50 <- sum(abs(z[i]) <= q50)
    x95 <- sum(abs(z[i]) <= q95)
    r <- if (is.null(shared_sd)) numeric(n) else chk_loading(sd[i], shared_sd[i], shared[i])
    if (all(r == 0)) {
      pn50 <- stats::pbinom(0:n, n, .5)
      pn95 <- stats::pbinom(0:n, n, .95)
      p <- c(pn50[x50 + 1L], stats::pbinom(x50 - 1, n, .5, lower.tail = FALSE), pn95[x95 + 1L])
      P0 <- chk_joint_dist(r, seq_len(n))
    } else {
      g <- match(shared[i], unique(shared[i]))
      d50 <- chk_count_dist(q50, r, g)
      d95 <- chk_count_dist(q95, r, g)
      pn50 <- pmin(1, vapply(0:n, function(x) sum(d50[seq_len(x + 1L)]), 0))
      pn95 <- pmin(1, vapply(0:n, function(x) sum(d95[seq_len(x + 1L)]), 0))
      p <- c(pn50[x50 + 1L], min(1, sum(d50[(x50 + 1L):(n + 1L)])), pn95[x95 + 1L])
      P0 <- chk_joint_dist(r, g)
    }
    data.frame(forecaster = label, group = gg, n = n, cov50 = x50 / n, cov95 = x95 / n,
               mean_z = mean(z[i]), mean_z2 = mean(z[i]^2), shared_r2 = mean(r^2),
               p_narrow50 = p[1L], p_wide50 = p[2L], p_narrow95 = p[3L],
               p_narrow = chk_joint_p(P0, pn50, pn95, x50, x95), stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# The verdict of qtp_check() before 2026-12-19 (the default D of the
# frozen test CHA-044). Kept for the frozen scripts under studies/, which
# call it; qtp_check() uses chk_verdict_joint().
chk_verdict <- function(cv, cov_p) {
  ifelse(pmin(cv$p_narrow50, cv$p_narrow95) < cov_p, "too narrow",
         ifelse(cv$p_wide50 < cov_p, "too wide", "ok"))
}

# The verdict of one group: "too narrow" when the joint test's p_narrow is
# below cov_p, else "too wide" when p_wide50 is below cov_p, else "ok"
# (procedure J of the frozen test CHA-044).
chk_verdict_joint <- function(cv, cov_p) {
  ifelse(cv$p_narrow < cov_p, "too narrow", ifelse(cv$p_wide50 < cov_p, "too wide", "ok"))
}

# Holm-adjusted p-values within each forecaster over its tested groups
# (n >= cov_min_n), one family per direction: the cap of the frozen test
# CHA-044 (H1). Untested groups get NA.
chk_coverage_holm <- function(cv, cov_min_n) {
  cv$p_narrow_holm <- NA_real_
  cv$p_wide_holm <- NA_real_
  for (f in unique(cv$forecaster)) {
    i <- which(cv$forecaster == f & cv$n >= cov_min_n)
    if (!length(i)) next
    cv$p_narrow_holm[i] <- stats::p.adjust(cv$p_narrow[i], method = "holm")
    cv$p_wide_holm[i] <- stats::p.adjust(cv$p_wide50[i], method = "holm")
  }
  cv
}

chk_mass_outside <- function(mu, sd, lo = -1, hi = 1)
  stats::pnorm((lo - mu) / sd) + stats::pnorm((mu - hi) / sd)

chk_effect_type_map <- function(x) {
  x <- tolower(trimws(as.character(x)))
  out <- rep(NA_character_, length(x))
  out[x %in% c("observed", "raw", "r", "zero-order", "zero_order", "uncorrected", "bivariate")] <- "observed"
  out[x %in% c("corrected", "disattenuated", "true-score", "true_score", "rho",
               "construct-level", "construct_level")] <- "corrected"
  out[x %in% c("partial", "beta", "standardized_beta", "semipartial", "semi-partial", "sr", "pr",
               "partial_r")] <- "partial"
  out[is.na(out) & !is.na(x) & nzchar(x)] <- "unrecognized"
  out
}

# Partial correlations, semipartial correlations and betas are one type above,
# but different numbers for the same data.
chk_partial_kind <- function(x) {
  x <- tolower(trimws(as.character(x)))
  out <- rep(NA_character_, length(x))
  out[x %in% c("partial", "pr", "partial_r")] <- "partial r"
  out[x %in% c("semipartial", "semi-partial", "sr")] <- "semipartial r"
  out[x %in% c("beta", "standardized_beta")] <- "beta"
  out
}
# The relations whose scored rows are of several such kinds, or of another kind
# than the commitment: a text for each. The commitment has the kind of
# `delta_effect_type` or, where that is blank, of the founding source's rows.
# A reviews sheet does not name the kind, so there only the rows are compared.
check_partial_kinds <- function(rows, col, reviews) {
  kind <- chk_partial_kind(rows[[col]])
  own <- rows$.scored %in% TRUE & !is.na(kind)
  label <- if (reviews || is.null(rows$delta_effect_type)) rep("", nrow(rows)) else rows$delta_effect_type
  out <- lapply(chk_sort(rows$relation[own]), function(r) {
    x <- rows$relation == r
    of_rows <- chk_sort(kind[x & own])
    stated <- x & !is.na(rows$delta)
    of_commitment <- if (!reviews && all(is.na(chk_effect_type_map(label[stated])))) kind[x & rows$same_source %in% TRUE] else
      chk_partial_kind(label[stated])
    of_commitment <- chk_sort(of_commitment[!is.na(of_commitment)])
    if (length(union(of_rows, of_commitment)) < 2L) return(NULL)
    paste0(r, ": ", paste(of_rows, collapse = ", "),
           if (length(of_commitment) && !identical(of_rows, of_commitment))
             paste0("; commitment: ", paste(of_commitment, collapse = ", ")))
  })
  unlist(out)
}

# Weighted least squares with Knapp-Hartung-type residual scaling.
# With the weights as shares of the largest and x taken from its mean, the
# result is the same in every unit.
chk_wls <- function(y, x, w) {
  k <- length(y)
  # Estimates that agree to 15 significant digits (all that a double holds)
  # have no slope: what is left of their residuals is rounding error.
  if (length(unique(signif(y, 15))) == 1L)
    return(c(intercept = y[1L], slope = 0, se_slope = 0, t = 0, df = k - 2, p = 1))
  w <- w / max(w)
  mx <- sum(w * x) / sum(w)
  my <- sum(w * y) / sum(w)
  sxx <- sum(w * (x - mx)^2)
  slope <- sum(w * (x - mx) * (y - my)) / sxx
  res <- y - my - slope * (x - mx)
  se <- sqrt(sum(w * res^2) / (k - 2) / sxx)
  t <- slope / se
  c(intercept = my - slope * mx, slope = slope, se_slope = se, t = t, df = k - 2,
    p = 2 * stats::pt(-abs(t), k - 2))
}

# ------------------------------------------------------------------ tables

check_duplicate_tables <- function(rows) {
  e <- rows[!is.na(rows$estimate) & !is.na(rows$se), , drop = FALSE]
  empty <- list(pairs = NULL, links = NULL)
  if (!nrow(e)) return(empty)
  key <- paste(e$source_id, sprintf("%.15g", e$estimate), sprintf("%.15g", e$se), sep = "\r")
  g <- split(seq_len(nrow(e)), factor(key, levels = unique(key)))
  g <- g[vapply(g, function(i) length(unique(e$relation[i])) > 1L, logical(1))]
  if (!length(g)) return(empty)
  pairs <- data.frame(
    source_id = vapply(g, function(i) e$source_id[i[1L]], character(1)),
    estimate = vapply(g, function(i) e$estimate[i[1L]], numeric(1)),
    se = vapply(g, function(i) e$se[i[1L]], numeric(1)),
    relations = vapply(g, function(i) paste(chk_sort(e$relation[i]), collapse = " = "), character(1)),
    rows = lengths(g, use.names = FALSE),
    scored = vapply(g, function(i) sum(e$.scored[i]), integer(1)), stringsAsFactors = FALSE)
  rownames(pairs) <- NULL
  links <- do.call(rbind, lapply(g, function(i) {
    cmb <- utils::combn(chk_sort(e$relation[i]), 2L)
    data.frame(source_id = e$source_id[i[1L]], rel_a = cmb[1L, ], rel_b = cmb[2L, ],
               stringsAsFactors = FALSE)
  }))
  lk <- paste(links$source_id, links$rel_a, links$rel_b, sep = "\r")
  out <- links[!duplicated(lk), , drop = FALSE]
  out$shared <- as.vector(table(factor(lk, levels = unique(lk))))
  sizes <- table(paste(e$source_id, e$relation, sep = "\r"))
  out$rows_a <- as.vector(sizes[paste(out$source_id, out$rel_a, sep = "\r")])
  out$rows_b <- as.vector(sizes[paste(out$source_id, out$rel_b, sep = "\r")])
  out$share_smaller <- out$shared / pmin(out$rows_a, out$rows_b)
  out <- out[order(-out$shared, out$source_id, out$rel_a, out$rel_b, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  list(pairs = pairs, links = out)
}

check_ci_table <- function(rows, ci, tol, ratio) {
  L <- chk_number(rows[[ci[1L]]])
  U <- chk_number(rows[[ci[2L]]])
  y <- rows$estimate
  one_missing <- xor(is.na(L), is.na(U)) & !is.na(y) & is.na(chk_not_number(rows[ci]))
  reversed <- !is.na(L) & !is.na(U) & L > U
  outside <- !is.na(y) & ((!is.na(L) & y < L - tol) | (!is.na(U) & y > U + tol))
  se_ci <- (U - L) / (2 * stats::qnorm(.975))
  se_ratio <- rows$se / se_ci
  se_mismatch <- !is.na(se_ratio) & !reversed & (se_ratio < ratio[1L] | se_ratio > ratio[2L])
  data.frame(row = rows$.row, source_id = rows$source_id, relation = rows$relation, estimate = y,
             se = rows$se, ci_lower = L, ci_upper = U, one_missing = one_missing,
             reversed = reversed, outside = outside, se_ci = se_ci, se_ratio = se_ratio,
             se_mismatch = se_mismatch, stringsAsFactors = FALSE)
}

check_sign_table <- function(ev, aux, min_k, cut) {
  if (!nrow(ev)) return(NULL)
  groups <- split(seq_len(nrow(ev)), factor(ev$relation, levels = chk_sort(ev$relation)))
  groups <- groups[lengths(groups) >= min_k]
  if (!length(groups)) return(NULL)
  out <- do.call(rbind, lapply(groups, function(i) {
    y <- ev$estimate[i]
    v <- ev$se[i]^2
    st <- vapply(seq_along(i), function(j) {
      t <- sqrt(tau2_estimate(y[-j], v[-j], aux))
      rm <- re_mean(y[-j], v[-j], t)
      c(rm[["mu"]], (y[j] - rm[["mu"]]) / sqrt(v[j] + t^2 + rm[["var"]]))
    }, numeric(2))
    data.frame(row = ev$.row[i], source_id = ev$source_id[i], relation = ev$relation[i],
               year = ev$year[i], estimate = y, se = ev$se[i], loo_mean = st[1L, ],
               rstudent = st[2L, ], delta = if ("delta" %in% names(ev)) ev$delta[i] else NA_real_,
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out$opposite_sign <- sign(out$estimate) != sign(out$loo_mean) & out$estimate != 0
  out$sign_suspect <- out$opposite_sign & abs(out$rstudent) > cut
  out$outlier <- abs(out$rstudent) > cut
  out
}

check_tau_table <- function(ev, s, level, method) {
  if (!nrow(ev)) return(NULL)
  groups <- split(seq_len(nrow(ev)), factor(ev$relation, levels = chk_sort(ev$relation)))
  groups <- groups[lengths(groups) >= 2L]
  if (!length(groups)) return(NULL)
  out <- do.call(rbind, lapply(names(groups), function(r) {
    i <- groups[[r]]
    y <- ev$estimate[i]
    v <- ev$se[i]^2
    h <- tau_stats(y, v, level)
    k <- length(i)
    loo <- c(NA_real_, NA_real_, NA_real_)
    loo_row <- NA_character_
    q_share <- NA_real_
    if (k >= 3L) {
      t0 <- sqrt(h[[paste0("tau2_", method)]])
      l <- vapply(seq_len(k), function(j) sqrt(tau2_estimate(y[-j], v[-j], method)), numeric(1))
      # The row that changes tau most by factor (the scale of tau_ratio); a
      # leave-one-out tau of 0 gives |log| = Inf, so that row is chosen.
      j <- if (t0 > 0) which.max(abs(log(l / t0))) else which.max(l)
      q <- (y - h[["mu_FE"]])^2 / v
      loo <- c(min(l), max(l), if (t0 > 0) l[j] / t0 else NA_real_)
      loo_row <- paste(ev$source_id[i[j]], ev$year[i[j]])
      q_share <- if (h[["Q"]] > 0) q[j] / h[["Q"]] else NA_real_
    }
    tau <- sqrt(h[c("tau2_DL", "tau2_PM", "tau2_REML", "tau2_lo", "tau2_hi")])
    fit_tau <- tau[[paste0("tau2_", method)]]
    data.frame(relation = r, k = k, scored = sum(s$relation == r), Q = h[["Q"]], df = h[["df"]],
               p_Q = h[["p_Q"]], I2 = h[["I2"]], H2 = h[["H2"]], tau_DL = tau[[1L]],
               tau_PM = tau[[2L]], tau_REML = tau[[3L]], tau_lo = tau[[4L]], tau_hi = tau[[5L]],
               # both are 0 when Q <= df, and above 0 otherwise
               pm_dl_ratio = if (tau[[1L]] > 0) tau[[2L]] / tau[[1L]] else 1,
               # 1e-10 is the tolerance of tau_q_solve(), relative to the upper limit
               dl_outside_ci = fit_tau < tau[[4L]] - 1e-10 * tau[[5L]] |
                 fit_tau > tau[[5L]] * (1 + 1e-10),
               loo_min = loo[1L], loo_max = loo[2L], loo_ratio = loo[3L], loo_row = loo_row,
               q_share = q_share, mu_FE = h[["mu_FE"]], stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# Does a supplied tau (one value per relation in `tau`) fit the evidence? Q of
# each relation at its tau is chi-square with k - 1 df if the tau is right,
# effects are normal and the estimates are independent, whatever the
# commitments are. The interval holds the values of one tau for all relations
# that the summed Q does not reject.
check_supplied_tau <- function(ev, relations, tau, level) {
  i <- split(seq_len(nrow(ev)), factor(ev$relation, levels = relations))
  q <- function(t2) mapply(function(j, t) tau_q_gen(ev$estimate[j], ev$se[j]^2, t), i, t2)
  df <- lengths(i) - 1
  p <- function(q, df) 2 * pmin(stats::pchisq(q, df), stats::pchisq(q, df, lower.tail = FALSE), .5)
  root <- function(target) {
    if (sum(q(0)) <= target) return(0)
    hi <- max(ev$se)^2
    while (sum(q(hi)) > target) hi <- 2 * hi
    sqrt(stats::uniroot(function(t) sum(q(t)) - target, c(0, hi), tol = 1e-10 * hi, maxiter = 1000L)$root)
  }
  own <- q(tau^2)
  a <- (1 - level) / 2
  list(Q = unname(own), p = unname(p(own, df)), Q_all = sum(own), df_all = sum(df),
       p_all = p(sum(own), sum(df)), lo = root(stats::qchisq(1 - a, sum(df))), hi = root(stats::qchisq(a, sum(df))))
}

chk_program_scores <- function(r, sc) {
  sk <- sc & !is.na(r$skill_log) & !is.na(r$skill_crps)
  data.frame(n = sum(sc), mean_z = mean(r$z[sc]), mean_z2 = mean(r$z[sc]^2),
             coverage_95 = mean(r$covered_95[sc]), skill_n = sum(sk),
             skill_crps = if (any(sk)) mean(r$skill_crps[sk]) else NA_real_,
             skill_log = if (any(sk)) mean(r$skill_log[sk]) else NA_real_)
}

# Program scores of a qtp fit rescored with PM, REML and leave-one-out tau.
check_tau_sensitivity <- function(cf) {
  d <- cf$rows
  ev <- cf$ev
  sc <- d$.scored
  ref <- cf$reference
  method <- cf$tau_method
  mode <- if (cf$mode == "supplied") "relation" else cf$mode
  rescore <- function(t) score_rows(d, t$tau, t$source, ev, ref)
  key <- paste(d$relation, d$source_id, d$year, d$estimate, d$se, sep = "\r")
  tl <- d$tau
  for (i in which(sc)) {
    keep <- ev & d$relation == d$relation[i] & key != key[i]
    tl[i] <- if (sum(keep) >= 2L) sqrt(tau2_estimate(d$estimate[keep], d$se[keep]^2, method)) else NA_real_
  }
  fallback <- sc & is.na(tl)
  tl[fallback] <- stats::median(d$tau[sc])
  models <- list(fit = d, PM = rescore(tau_rows(d, ev, mode, "PM")),
                 REML = rescore(tau_rows(d, ev, mode, "REML")),
                 LOO = rescore(list(tau = tl, source = d$tau_source)))
  out <- do.call(rbind, lapply(models, chk_program_scores, sc = sc))
  out <- data.frame(model = c("fit", "PM", "REML", paste0("LOO_", method)), out, row.names = NULL,
                    stringsAsFactors = FALSE)
  attr(out, "loo_fallback") <- sum(fallback)
  out
}

check_dependence_table <- function(s) {
  sk <- s[s$.skill, , drop = FALSE]
  specs <- list(z = list(s$z, s$.cluster, s$.group, 0),
                covered_95 = list(as.numeric(s$covered_95), s$.cluster, s$.group, .95),
                skill_crps = list(sk$skill_crps, sk$.cluster, sk$.group, 0),
                skill_log = list(sk$skill_log, sk$.cluster, sk$.group, 0))
  out <- do.call(rbind, lapply(names(specs), function(k) {
    r <- specs[[k]]
    ic <- chk_icc(r[[1L]], r[[2L]], r[[3L]])
    cr <- chk_cr2(r[[1L]], r[[2L]], r[[4L]])
    m <- as.vector(table(r[[2L]]))
    n <- length(r[[1L]])
    deff <- if (is.na(ic[["icc"]])) 1 else 1 + ic[["icc"]] * (sum(m^2) / n - 1)
    data.frame(score = k, n = n, clusters = length(m), largest_cluster = if (length(m)) max(m) else NA,
               G_eff = if (n) n^2 / sum(m^2) else NA_real_, icc = ic[["icc"]],
               icc_raw = ic[["icc_raw"]], deff = deff, n_eff = n / deff, mean = cr[["mean"]],
               null = r[[4L]], se_naive = cr[["se_naive"]], se_cr1 = cr[["se_cr1"]],
               se_cr2 = cr[["se_cr2"]], df_satt = cr[["df"]], p_cr2 = cr[["p"]],
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# The effect type of the commitment of each scored review x relation, and the
# types of the rows scored against it. The reviews sheet says whether a
# published estimate is corrected (a blank is read as FALSE, see
# ?qtp_reviews), so an uncorrected one counts as observed, unless its scored
# rows are partial: the sheet does not tell these two apart. A recomputed
# commitment has the type of its members. The type of a theory value is
# unknown. A mismatch means that no scored row has the commitment's type; rows
# of several types have their own finding.
check_review_types <- function(rows, col, d, s, reviews) {
  et <- chk_effect_type_map(rows[[col]])
  key <- function(x) paste(x$relation, x$sample_id, sep = "\r")
  types <- function(pairs) setdiff(chk_sort(stats::na.omit(et[key(rows) %in% key(pairs)])), "unrecognized")
  out <- lapply(split(s, factor(s$.group, levels = unique(s$.group))), function(x) {
    own <- types(x)
    v <- x[1L, ]
    same <- function(t) t$review_id == v$review_id & t$relation == v$relation
    corrected <- if (is.data.frame(reviews) && !is.null(reviews$corrected)) reviews$corrected[same(reviews)] else NA
    # Without an entry the review counts as observed, but that is no evidence of
    # a mismatch with rows of another type. A fit made before version 0.3.0 does
    # not say whether there was an entry.
    blank <- as.character(v$anchor_type %||% "published_review") == "published_review" &&
      isFALSE(corrected) && !isTRUE(reviews$corrected_supplied[same(reviews)]) &&
      length(own) > 0L && !"observed" %in% own
    comm <- switch(as.character(v$anchor_type %||% "published_review"),
                   recomputed_review = types(d[same(d) & d$status %in% "pooled", ]),
                   published_review = if (isTRUE(corrected)) "corrected" else
                     if (isFALSE(corrected) && !blank && !"partial" %in% own) "observed")
    data.frame(group = v$.group, relation = v$relation, scored_types = paste(own, collapse = ", "),
               commitment_type = if (length(comm) == 1L) comm else if (length(comm)) "mixed" else NA_character_,
               mismatch = length(comm) == 1L && length(own) > 0L && !any(own == comm),
               blank = blank, stringsAsFactors = FALSE)
  })
  do.call(rbind, unname(out))
}

# One row per relation. `reviews` (review fits) is the result of
# check_review_types().
check_effect_type_table <- function(rows, col, reviews = NULL) {
  et <- chk_effect_type_map(rows[[col]])
  scored <- rows$.scored
  rel <- chk_sort(rows$relation[scored])
  # An unrecognized label has its own finding: it cannot show a mismatch
  known <- function(types) setdiff(types, "unrecognized")
  out <- lapply(rel, function(r) {
    x <- rows$relation == r
    types <- chk_sort(stats::na.omit(et[x & scored]))
    own <- reviews$relation == r
    comm <- if (!is.null(reviews)) reviews$commitment_type[own] else
      if ("delta_effect_type" %in% names(rows)) chk_effect_type_map(rows$delta_effect_type[x & !is.na(rows$delta)])
    # Not stated for this relation: the type of the founding source's rows
    if (is.null(reviews) && all(is.na(comm))) comm <- et[x & rows$same_source %in% TRUE]
    comm <- unique(comm[!is.na(comm)])
    data.frame(relation = r, scored = sum(x & scored), scored_types = paste(types, collapse = ", "),
               commitment_type = if (length(comm) == 1L) comm else if (length(comm)) "mixed" else NA_character_,
               mixed = length(known(types)) > 1L,
               mismatch = if (!is.null(reviews)) any(reviews$mismatch[own]) else
                 length(comm) == 1L && length(known(comm)) == 1L && any(known(types) != comm),
               stringsAsFactors = FALSE)
  })
  if (!length(out)) return(NULL)
  do.call(rbind, out)
}

# The direct test of a commitment: a one-sample t test of the later estimates,
# one mean per source (studies/sim18-direct-test). Every source counts the same,
# so the level holds for any SEs, tau and number of estimates per source
# (Bakirov & Szekely 2005). u is the SD of the commitment. p is NA if `claim`
# is FALSE: a commitment copied from an estimate does not claim to be the mean.
check_source_mean <- function(y, source, delta, u, claim, level) {
  y <- as.vector(tapply(y, as.character(source), mean))
  k <- length(y)
  out <- c(sources = k, source_mean = if (k) mean(y) else NA_real_, source_lo = NA_real_, source_hi = NA_real_, p_off = NA_real_)
  # Equal means have no spread to judge them by
  if (k < 3L || stats::sd(y) <= 1e-10 * max(abs(y))) return(out)
  V <- stats::var(y) / k
  out[3:4] <- mean(y) + c(-1, 1) * stats::qt((1 + level) / 2, k - 1) * sqrt(V)
  if (claim) out[["p_off"]] <- 2 * stats::pt(-abs(mean(y) - delta) / sqrt(u^2 + V), k - 1)
  out
}

check_founder_table <- function(keys, aux, level) {
  # A blank delta_se of a commitment that is neither theory-derived nor
  # copied from the data (anchor_tau_share 0) is not read as 0, as in qtp().
  # Review fits carry no anchor_tau_share and keep the former reading.
  blank <- vapply(keys, function(k) !is.na(k$delta) && is.na(k$delta_se) &&
                    !identical(k$anchor_type, "theory_derived") &&
                    isTRUE(k$anchor_tau_share == 0), logical(1))
  if (any(blank)) stop_blank_commitment_se(sort(unique(unlist(lapply(keys[blank], `[[`, "rows")))))
  out <- lapply(keys, function(k) {
    ok <- !is.na(k$estimate) & !is.na(k$se)
    y <- k$estimate[ok]
    v <- k$se[ok]^2
    if (length(y) < 3L || is.na(k$delta)) return(NULL)
    t <- sqrt(tau2_estimate(y, v, aux))
    rm <- re_mean(y, v, t)
    dse <- if (is.na(k$delta_se)) 0 else k$delta_se
    dev <- k$delta - rm[["mu"]]
    claim <- !isTRUE(k$anchor_tau_share > 0) && (!is.na(k$delta_se) || identical(k$anchor_type, "theory_derived"))
    u <- k$u %||% dse
    # A review fit can score samples that are not later than the review
    # (holdout = "outside" or "none"): they say nothing new about it
    use <- (k$later %||% rep(TRUE, length(ok)))[ok]
    own <- check_source_mean(y[use], k$source[ok][use], k$delta, u, claim, level)
    data.frame(relation = k$label, anchor = k$anchor, anchor_type = k$anchor_type, delta = k$delta,
               delta_se = as.numeric(k$delta_se %||% NA), anchor_year = as.numeric(k$anchor_year %||% NA),
               k_later = length(y), later_mean = rm[["mu"]], tau_later = t, dev = dev,
               dev_tau = if (t > 0) dev / t else NA_real_,
               dev_z = dev / sqrt(t^2 + rm[["var"]] + dse^2), sources = as.integer(own[["sources"]]),
               source_mean = own[["source_mean"]], source_lo = own[["source_lo"]], source_hi = own[["source_hi"]],
               commitment_sd = u, p_off = own[["p_off"]], stringsAsFactors = FALSE)
  })
  kept <- !vapply(out, is.null, logical(1))
  out <- do.call(rbind, out)
  if (is.null(out)) return(NULL)
  rownames(out) <- NULL
  # One value tested against the same estimates is one test, however many
  # names it has. Holm's correction counts the tests; its first step is the
  # joint test of the study.
  what <- lapply(keys[kept], function(k) {
    use <- !is.na(k$estimate) & !is.na(k$se) & (k$later %||% TRUE)
    list(k$relation, k$delta, k$estimate[use], k$source[use])
  })
  out$.test <- match(Map(c, what, out$commitment_sd), unique(Map(c, what, out$commitment_sd)))
  out$.test[is.na(out$p_off)] <- NA
  first <- !is.na(out$.test) & !duplicated(out$.test)
  out$p_holm <- stats::p.adjust(out$p_off[first], "holm")[match(out$.test, out$.test[first])]
  out
}

# Drift of the estimates over time (studies/sim19-trend-sources). One mean per
# source. The sources are sorted by year (ties: by name) and cut in the middle,
# and source i of the early half is paired with source i of the late half. A t
# test of the differences late minus early keeps its level for any SEs, because
# the pairs share no source and the estimates play no part in the pairing. So
# ties must not be sorted by SE: the SE of r or d depends on its estimate
# (studies/trend-ties).
check_trend_pairs <- function(y, year, source) {
  s <- as.character(source)
  m <- tapply(y, s, mean)
  id <- names(m)
  m <- as.vector(m)
  x <- as.vector(tapply(year, s, mean))
  half <- length(m) %/% 2L
  o <- order(x, id, method = "radix")
  early <- o[seq_len(half)]
  late <- o[length(m) - half + seq_len(half)]
  apart <- x[late] - x[early]
  use <- apart > 1e-6  # a pair from one year says nothing about time
  d <- (m[late] - m[early])[use]
  out <- c(pairs = length(d), trend = NA_real_, p = NA_real_)
  if (length(d) < 2L) return(out)
  # Equal estimates differ by rounding error only
  if (max(abs(d)) <= 1e-10 * max(abs(m))) d[] <- 0
  out[["trend"]] <- 10 * mean(d) / mean(apart[use])
  out[["p"]] <- if (all(d == 0)) 1 else 2 * stats::pt(-abs(mean(d)) / (stats::sd(d) / sqrt(length(d))), length(d) - 1)
  out
}

check_trend_table <- function(ev, aux, min_k_trend, min_k_pet) {
  if (!nrow(ev)) return(NULL)
  groups <- split(seq_len(nrow(ev)), factor(ev$relation, levels = chk_sort(ev$relation)))
  out <- lapply(groups, function(i) {
    x <- ev[i, , drop = FALSE]
    k <- nrow(x)
    if (k < min_k_trend || length(unique(x$year)) < 3L) return(NULL)
    t <- sqrt(tau2_estimate(x$estimate, x$se^2, aux))
    w <- 1 / (x$se^2 + t^2)
    tr <- chk_wls(x$estimate, (x$year - 2000) / 10, w)
    # SEs computed from intervals of one width differ by rounding error only
    pet <- if (k >= min_k_pet && length(unique(signif(x$se, 10))) > 2L) chk_wls(x$estimate, x$se, w) else
      rep(NA_real_, 6L)
    drift <- check_trend_pairs(x$estimate, x$year, x$source_id)
    data.frame(relation = x$relation[1L], k = k, years = paste(range(x$year), collapse = "-"), tau_aux = t,
               trend_per_decade = tr[["slope"]], trend_se = tr[["se_slope"]], trend_p = tr[["p"]],
               pet_slope = pet[[2L]], pet_se = pet[[3L]], pet_p = pet[[6L]], se_ratio = max(x$se) / min(x$se),
               sources = length(unique(x$source_id)), pairs = as.integer(drift[["pairs"]]),
               pair_trend_per_decade = drift[["trend"]], pair_trend_p = drift[["p"]], stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, out)
  if (!is.null(out)) rownames(out) <- NULL
  out
}

# Decimals that a typed value needs, from -8 to 8 (-2: a multiple of 100). 99
# stands for an exact value. So does a value whose last decimal is less than
# 1/100 of its SE, because such rounding does no harm. The tolerance allows for
# numbers that were stored with 4 bytes.
typed_decimals <- function(v, se) {
  d <- rep(99, length(v))
  for (j in 8:-8) {
    a <- v * 10^j
    d[10^-j > se / 100 & abs(a - round(a)) <= 1e-7 * abs(a) & round(a) != 0] <- j
  }
  d
}

# Decimals of the typed correlation behind each Fisher z value, 99 for none.
# The values may be rounded themselves: r fits if atanh(r) differs from y by no
# more than that allows. A fit that luck gives in more than 2% of values counts
# only if more than half of the values fit (studies/sim27-converted-results).
typed_r_decimals <- function(y, se) {
  r <- tanh(pmax(pmin(y, 3), -3))
  last <- rep(7, length(y))
  for (j in 6:2) {
    a <- y * 10^j
    last[abs(a - round(a)) <= 1e-7 * abs(a) + 1e-9] <- j
  }
  last <- pmax(last, ceiling(stats::median(last))) # .51 is .510 if most have three
  tol <- 1.01 * pmax(.5 * 10^-last, 1e-7 * abs(y))
  d <- rep(99, length(y))
  for (j in 4:1) {
    q <- round(r, j)
    fit <- abs(y) < 3 & q != 0 & abs(q) < 1
    fit[fit] <- abs(atanh(q[fit]) - y[fit]) <= tol[fit]
    luck <- 2 * tol * (1 - r^2) * 10^j
    d[fit & 10^-j > se * (1 - r^2) / 100 & (luck <= .02 | mean(fit) > .5 & luck <= .25)] <- j
  }
  d[d >= last] <- 99 # .080 comes from r = .08, but .08 among two decimals does not
  d
}

# Gauss-Legendre nodes and weights (10 for each interval), from the Jacobi matrix
legendre_nodes <- function(from, to) {
  i <- 1:9
  J <- matrix(0, 10L, 10L)
  J[cbind(i, i + 1)] <- J[cbind(i + 1, i)] <- i / sqrt(4 * i^2 - 1)
  J <- eigen(J, symmetric = TRUE)
  list(x = as.vector(outer((J$values + 1) / 2, to - from) + rep(from, each = 10L)),
       w = as.vector(outer(J$vectors[1L, ]^2, to - from)))
}

# The values that one typed result could have taken near the line, as
# x = z - line, with their probabilities for N(m, sd). d: its decimals. from_r:
# the typed number is the correlation behind Fisher z
typed_nodes <- function(d, from_r, m, sd, s, line, window, counts) {
  step <- 10^-d
  to_typed <- if (from_r) tanh else identity
  to_used <- if (from_r) function(v) atanh(pmin(v, 1 - 1e-12)) else identity
  q <- seq(ceiling(to_typed((line - window) * s) / step), floor(to_typed((line + window) * s) / step))
  q <- q[q %% 10 != 0]
  x <- to_used(q * step) / s - line
  k <- counts(x)
  q <- q[k]
  list(x = x[k], P = stats::pnorm(to_used((q + .5) * step), m, sd) - stats::pnorm(to_used((q - .5) * step), m, sd))
}

# Pairs of results from different sources with the same z: found, minus what the
# known decimals explain. The difference has mean 0 if nothing is hidden. Two
# standard deviations of chance are taken off. On a hidden grid the test can
# shift by about 2 * sqrt(n) * (share of such pairs) standard deviations
# (studies/sim27-converted-results). values, P: what each result could have been
same_z_shift <- function(z, source, values, P, typed) {
  n <- length(z)
  code <- function(z) round(z * 1e6)
  pairs <- function(v, z, source) (sum(rowsum(v, z)^2) - sum(rowsum(v, paste(z, source))^2)) / 2
  z <- code(z)
  found <- pairs(rep(1, n), z, source)
  explained <- both <- 0
  if (any(typed)) {
    v <- code(unlist(values[typed]))
    P <- unlist(lapply(P[typed], function(p) p / max(sum(p), 1e-300)))
    of <- rep(source[typed], lengths(values[typed]))
    count <- function(key, keys) {
      o <- table(keys)
      o <- o[match(key, names(o))]
      ifelse(is.na(o), 0, o)
    }
    explained <- sum(P * (count(v, z) - count(paste(v, of), paste(z, source))))
    both <- pairs(P, v, of)
  }
  extra <- found - explained + both - 2 * sqrt(max(both, 0))
  list(pairs = found, shift = sqrt(n) * extra / max(n * (n - 1) / 2, 1))
}

# Are there more results just above the line of significance (z = 1.96 in the
# direction of the commitment) than just below it, compared with normal effects
# of the relation's own mean and Paule-Mandel tau? The test, its window of 1
# and its cut-off are fixed in studies/sim24-selection-line. Later studies added:
# - typed values, which can only take some values, and rows of one source, which
#   add to the variance (sim25-rounded-results)
# - typed values on every scale (sim26-hidden-grids)
# - correlations that were typed before Fisher z; gaps around p = .05 and p = .01,
#   because "p < .05" is often coded as p = .05; and no test if repeated values
#   of z can shift it (sim27-converted-results)
# `power` is the chance to find selection that publishes 1 in 5 of the results
# below the line, given the results in the window. It was never too high in
# sim27, but up to .26 too low, except where most values are typed correlations:
# there it was up to .08 too high, so it stays NA.
check_significance_line <- function(y, s, relation, source = seq_along(y), window = 1, gap = .03, max_shift = .1) {
  force(source) # before y gets shorter
  line <- stats::qnorm(.975)
  m <- t2 <- numeric(length(y))
  for (i in split(seq_along(y), relation)) {
    t2[i] <- tau2_estimate(y[i], s[i]^2, "PM")
    w <- 1 / (s[i]^2 + t2[i])
    m[i] <- sum(w * y[i]) / sum(w)
  }
  # Every typed value is set to what was typed: values stored with 4 bytes differ
  dr <- typed_r_decimals(y, s)
  from_r <- dr < 99
  dy <- ifelse(from_r, 99, typed_decimals(y, s))
  ds <- typed_decimals(s, s)
  if (any(from_r)) y[from_r] <- atanh(round(tanh(y[from_r]), dr[from_r]))
  if (any(dy < 99)) y[dy < 99] <- round(y[dy < 99], dy[dy < 99])
  if (any(ds < 99)) s[ds < 99] <- round(s[ds < 99], ds[ds < 99])
  x <- y / s - line
  limits <- c(0, stats::qnorm(.995) - line)
  at_limit <- function(x) abs(x - limits[1L]) < gap | abs(x - limits[2L]) < gap
  counts <- function(x) abs(x) < window & !at_limit(x)
  k <- counts(x)
  out <- list(above = sum(x[k] > 0), below = sum(x[k] <= 0), at_limit = sum(at_limit(x)), expected = NA_real_,
              p = NA_real_, power = NA_real_, same = NA_integer_, shift = NA_real_, hidden = FALSE)
  if (!any(k)) return(out)
  x <- x[k]
  y <- y[k]
  s <- s[k]
  m <- m[k]
  sd <- sqrt(t2[k] + s^2)
  source <- match(source[k], unique(source[k]))
  dr <- dr[k]
  from_r <- from_r[k]
  dy <- dy[k]
  ds <- ds[k]
  n <- length(x)
  # The values that each result could have taken: any value if the estimate is
  # exact, otherwise the multiples of 10^-j that need all j decimals, of the
  # estimate or of its r
  from <- c(-window, limits + gap)
  exact <- legendre_nodes(from, c(limits - gap, window))
  nodes <- lapply(seq_len(n), function(r) {
    if (dy[r] == 99 && !from_r[r])
      return(list(x = exact$x, P = stats::dnorm((exact$x + line) * s[r], m[r], sd[r]) * s[r] * exact$w))
    typed_nodes(if (from_r[r]) dr[r] else dy[r], from_r[r], m[r], sd[r], s[r], line, window, counts)
  })
  typed <- dy < 99 | from_r
  repeated <- same_z_shift(y / s, source, lapply(nodes, function(a) a$x + line), lapply(nodes, `[[`, "P"), typed)
  out$same <- repeated$pairs
  out$shift <- repeated$shift
  out$hidden <- out$shift > max_shift
  if (out$hidden) return(out)
  # For one result: share above the line, mean of x, of x above the line and of x^2
  moments <- function(x, P) {
    P <- P / max(sum(P), 1e-300)
    up <- x > 0
    c(p = sum(P[up]), e = sum(P * x), u = sum((P * x)[up]), x2 = sum(P * x^2))
  }
  M <- vapply(nodes, function(a) moments(a$x, a$P), numeric(4))
  p <- M["p", ]
  e <- M["e", ]
  cv <- M["u", ] - p * e
  b <- sum(cv) / sum(M["x2", ] - e^2)
  info <- sum(p * (1 - p)) - b * sum(cv)
  cut <- stats::qnorm(.95) * sqrt(max(info, 0))
  top <- ifelse(p > 0, 1 - p - b * (M["u", ] / pmax(p, 1e-300) - e), 0)
  # Not testable: no finding even if every result in the window lay above the line
  if (!is.finite(info) || info <= 1e-8 || sum(top) <= cut) return(out)
  term <- (x > 0) - p - b * (x - e)
  same <- sum(rowsum(term, source)^2) - sum(term^2)
  out$expected <- sum(p + b * (x - e)) # with the slope, as in the test
  out$p <- stats::pnorm(sum(term) / sqrt(max(info, info + same)), lower.tail = FALSE)
  if (mean(from_r) > .5) return(out)
  # Under selection: a journal sees the exact z. Behind a typed value there are
  # exact values on both sides of the line. Rounding is as wide as most typed
  # values of the record say: .20 is .195 to .205 if the others have two decimals
  width <- function(d) {
    typed <- d < 99
    if (!any(typed)) return(numeric(n))
    ifelse(typed, 10^-pmax(d, ceiling(stats::median(d[typed]))), 0)
  }
  sy <- width(dy) + width(dr) / (1 - ifelse(from_r, tanh(y), 0)^2)
  ss <- width(ds)
  S <- vapply(seq_len(n), function(r) {
    a <- nodes[[r]]
    v <- (a$x + line) * s[r]
    lines <- line * (s[r] + ((1:10 - .5) / 10 - .5) * ss[r])
    d <- outer(v, lines, `-`)
    above <- rowMeans(if (sy[r] > 0) pmin(pmax(d / sy[r] + .5, 0), 1) else d > 0)
    moments(a$x, a$P * (.2 + .8 * above))
  }, numeric(4))
  q <- S["p", ]
  ex <- S["e", ]
  shift <- q - p - b * (ex - e)
  v <- q * (1 - 2 * p) + p^2 - 2 * b * (S["u", ] - e * q - p * (ex - e)) + b^2 * (S["x2", ] - 2 * e * ex + e^2) - shift^2
  out$power <- stats::pnorm((sum(shift) - cut) / sqrt(max(sum(v), 1e-12)))
  out
}

# A relation label without case, punctuation and spacing. Letters of every
# script and accents are kept, so that unrelated labels do not look alike.
# Periods are dropped too, unlike in normalized_id(), which suggests IDs.
chk_label_key <- function(x)
  gsub("[\\p{P}\\p{Z}\\s$+<=>^`|~]+", "", tolower(enc2utf8(x)), perl = TRUE)

check_label_table <- function(rows) {
  labs <- chk_sort(rows$relation)
  n_rows <- as.vector(table(factor(rows$relation, labs)))
  n_scored <- as.vector(table(factor(rows$relation[rows$.scored], labs)))
  lc <- tolower(labs)
  case_dup <- lc %in% lc[duplicated(lc)]
  # Labels that still differ without case but have one key; a label of
  # punctuation only has no key
  key <- chk_label_key(labs)
  norm_dup <- nzchar(key) & key %in% key[!duplicated(lc)][duplicated(key[!duplicated(lc)])]
  variant_of <- vapply(labs, function(l) {
    b <- labs[labs != l & (startsWith(l, paste0(labs, "_")) | startsWith(l, paste0(labs, ".")) |
                             startsWith(l, paste0(labs, "-")))]
    if (length(b)) b[which.max(nchar(b))] else NA_character_
  }, character(1), USE.NAMES = FALSE)
  data.frame(label = labs, rows = n_rows, scored = n_scored, case_duplicate = case_dup,
             normalized_duplicate = norm_dup, variant_of = variant_of, single_row = n_rows == 1L,
             stringsAsFactors = FALSE)
}

check_influence_tables <- function(s, units) {
  sk <- s[s$.skill, , drop = FALSE]
  specs <- list(skill_crps = sk, skill_log = sk, z = s)
  res <- detail <- list()
  for (sc in names(specs)) {
    dd <- specs[[sc]]
    x <- dd[[sc]]
    ok <- !is.na(x)
    dd <- dd[ok, , drop = FALSE]
    x <- x[ok]
    if (length(x) < 2L) next
    se <- chk_cr2(x, dd$.cluster)[["se_cr2"]]
    m <- mean(x)
    for (u in names(units)) {
      unit <- dd[[units[[u]]]]
      inf <- chk_leave_out(x, dd$.cluster, unit)
      inf <- inf[!is.na(inf$mean_without), , drop = FALSE]
      if (nrow(inf) < 2L) {
        res[[length(res) + 1L]] <- data.frame(score = sc, unit_type = u, n = length(x), mean = m,
          se_cr2 = se, median = stats::median(x), trimmed10 = mean(x, trim = .1),
          min_without = NA_real_, max_without = NA_real_, top_unit = NA_character_,
          top_shift = NA_real_, top_se_without = NA_real_, top_shift_se = NA_real_,
          n_over_1se = NA_integer_, n_sign_flip = NA_integer_, max_flip_strength = NA_real_,
          sign_flip_units = NA_character_, stringsAsFactors = FALSE)
        next
      }
      inf$shift <- inf$mean_without - m
      # Without the unit the clusters can all have the same mean. The SE is then
      # 0 up to rounding error, and a shift is larger than any number of SEs
      # (Inf). The limit is narrow, because one huge score is part of max(abs(x)).
      tiny <- 1e-12 * max(abs(x))
      if (abs(m) <= tiny) m <- 0
      for (column in c("shift", "mean_without", "se_without"))
        inf[[column]][abs(inf[[column]]) <= tiny] <- 0
      # A mean that does not move has a shift of 0, also when its SE is 0
      inf$shift_se <- ifelse(inf$shift == 0 & !is.na(inf$se_without), 0, inf$shift / inf$se_without)
      inf$t_without <- ifelse(inf$mean_without == 0 & inf$se_without == 0, NA_real_,
                              inf$mean_without / inf$se_without)
      # A mean that goes to 0, up to rounding error, does not change its sign
      flip <- sign(inf$mean_without) == -sign(m) & m != 0 & inf$mean_without != 0
      # Without the unit, rows of one cluster have no SE: |m/se| decides alone
      inf$flip_strength <- ifelse(flip, pmax(abs(m / se), abs(inf$t_without), na.rm = TRUE), 0)
      j <- order(abs(inf$shift_se), abs(inf$shift), decreasing = TRUE)[1L]
      flips <- inf$unit[flip %in% TRUE]
      res[[length(res) + 1L]] <- data.frame(
        score = sc, unit_type = u, n = length(x), mean = m, se_cr2 = se, median = stats::median(x),
        trimmed10 = mean(x, trim = .1), min_without = min(inf$mean_without),
        max_without = max(inf$mean_without), top_unit = inf$unit[j], top_shift = inf$shift[j],
        top_se_without = inf$se_without[j], top_shift_se = inf$shift_se[j],
        n_over_1se = sum(abs(inf$shift_se) > 1, na.rm = TRUE), n_sign_flip = length(flips),
        max_flip_strength = max(inf$flip_strength, na.rm = TRUE),
        sign_flip_units = paste(utils::head(flips, 5L), collapse = "; "), stringsAsFactors = FALSE)
      inf$score <- sc
      inf$unit_type <- u
      detail[[length(detail) + 1L]] <- inf[c("unit", "n_unit", "mean_without", "shift", "se_without",
                                             "shift_se", "t_without", "flip_strength", "score",
                                             "unit_type")]
    }
  }
  summary <- if (length(res)) do.call(rbind, res) else NULL
  units_tab <- if (length(detail)) do.call(rbind, detail) else NULL
  if (!is.null(summary)) rownames(summary) <- NULL
  if (!is.null(units_tab)) rownames(units_tab) <- NULL
  list(summary = summary, units = units_tab)
}

check_hq_tables <- function(cf, aux) {
  s <- cf$scored
  if (!all(c("log_lr", "signed_scaled", "hq_signed") %in% names(s))) return(NULL)
  U <- log1p(-cf$beta) - log(cf$alpha)
  D <- log(cf$beta) - log1p(-cf$alpha)
  decide <- function(L) ifelse(L >= U, "corroborate", ifelse(L <= D, "disconfirm", "dead zone"))
  witte <- decide(s$log_lr)
  mode <- if (cf$mode == "supplied") "relation" else cf$mode
  tau_aux <- tau_rows(cf$rows, cf$ev, mode, aux)$tau[s$.row]
  L_fit <- s$delta * (s$estimate - s$delta / 2) / (s$se^2 + s$tau^2)
  L_aux <- s$delta * (s$estimate - s$delta / 2) / (s$se^2 + tau_aux^2)
  d_fit <- decide(L_fit)
  d_aux <- decide(L_aux)
  ss <- s$signed_scaled
  ok <- !is.na(ss)
  x <- ss[ok]
  hu <- s$hq_signed[ok]
  # Values of both signs can cancel, so a share of their signed sum can lie
  # outside 0 to 1. The checks use the shares of the absolute values; the
  # shares of the signed sum stay in the table. NA when the sum is 0.
  top5 <- function(v) if (sum(v) == 0) NA_real_ else
    sum(utils::head(sort(v, decreasing = TRUE), 5L)) / sum(v)
  dse <- s$delta_se
  bft <- stats::dnorm(s$estimate, s$delta, sqrt(s$se^2 + dse^2 + s$tau^2), log = TRUE) -
    stats::dnorm(s$estimate, 0, sqrt(s$se^2 + s$tau^2), log = TRUE)
  mis_t <- !is.na(bft) & bft > 0 & abs(s$estimate - s$delta) > abs(s$estimate)
  na_med <- function(v) if (any(!is.na(v))) stats::median(v, na.rm = TRUE) else NA_real_
  summary <- data.frame(
    n = nrow(s), U = U, D = D,
    witte_corroborate = sum(witte == "corroborate"), witte_disconfirm = sum(witte == "disconfirm"),
    witte_dead = sum(witte == "dead zone"), dead_share = mean(witte == "dead zone"),
    fit_tau_corroborate = sum(d_fit == "corroborate"), fit_tau_disconfirm = sum(d_fit == "disconfirm"),
    fit_tau_dead = sum(d_fit == "dead zone"), fit_tau_changed = sum(d_fit != witte),
    aux_tau_corroborate = sum(d_aux == "corroborate"), aux_tau_disconfirm = sum(d_aux == "disconfirm"),
    aux_tau_dead = sum(d_aux == "dead zone"), aux_tau_changed = sum(d_aux != witte),
    corroborate_but_z_gt_1.96 = sum(witte == "corroborate" & abs(s$z) > 1.96),
    tq_signed = sum(x), top5_share = top5(x),
    top5_abs_share = top5(abs(x)),
    n_eff_tq = if (any(x != 0)) sum(abs(x))^2 / sum(x^2) else NA_real_, hq_unscaled_total = sum(hu),
    hq_unscaled_top5_share = top5(hu), hq_unscaled_top5_abs_share = top5(abs(hu)),
    bf_misleading = sum(s$bf_misleading %in% TRUE), bf_tau_misleading = sum(mis_t),
    median_log_bf = na_med(s$log_bf), median_log_bf_tau = na_med(bft), check.names = FALSE)
  list(summary = summary, n_hq = sum(hu != 0),
       rows = data.frame(row = s$.row, witte = witte, fit_tau = d_fit, aux_tau = d_aux,
                         stringsAsFactors = FALSE))
}


# ------------------------------------------------------------------ findings

chk_f <- function(x, d = 3) formatC(x, digits = d, format = "f")
chk_pf <- function(p) ifelse(is.na(p), "NA", ifelse(p < .001, formatC(p, digits = 1, format = "e"),
                                                      formatC(p, digits = 3, format = "f")))
chk_pf6 <- function(p) ifelse(!is.na(p) & p < 1e-6, "< 1e-6", chk_pf(p))
chk_list <- function(x, n = 4L) {
  paste0(paste(utils::head(x, n), collapse = ", "),
         if (length(x) > n) paste0(" and ", length(x) - n, " more") else "")
}
chk_pct <- function(x, d = 1) paste0(formatC(100 * x, digits = d, format = "f"), "%")

# The elements of a qtp_check object, in order.
check_result_names <- c("flags", "tau", "tau_sensitivity", "dependence", "overlap", "calibration",
                        "coverage", "scale", "influence", "influence_units", "effect_type", "founder",
                        "trend", "labels", "duplicates", "ci", "sign", "se_rounding", "implied_n", "hq",
                        "settings")

# Runs the selected checks on a check frame and assembles the qtp_check object.
check_run <- function(cf, opt) {
  th <- opt$th
  s <- cf$scored
  # Skill that is only rounding error is 0: the two forecasts are the same
  s$skill_crps[which(no_skill(s$skill_crps, s$crps))] <- 0
  s$skill_log[which(no_skill(s$skill_log, pmax(1, abs(s$log_score %||% 1))))] <- 0
  sk <- s[s$.skill, , drop = FALSE]
  rows <- cf$rows
  w <- cf$words
  aux <- opt$aux_tau
  method <- cf$tau_method
  found <- list()
  # A warning or serious finding of a check without a warrant (tested =
  # FALSE) is reported as a note that is past an untested cut-off.
  flag <- function(assumption, check, scope, id, statistic, value, threshold, severity, message,
                   tested = check %in% names(check_warrants)) {
    untested <- severity %in% c("warning", "serious") && !tested
    found[[length(found) + 1L]] <<- list(
      assumption = assumption, check = check, scope = scope, id = as.character(id),
      statistic = as.character(statistic), value = as.numeric(value),
      threshold = as.character(threshold), severity = if (untested) "note" else severity,
      untested_cutoff = untested, message = message)
  }
  skip <- function(assumption, check, message)
    flag(assumption, check, "program", NA, NA, NA, NA, "skipped", message)
  out <- list()
  run <- function(a) a %in% opt$checks
  seed <- opt$seed
  if (is.null(seed)) {
    seed <- if (run("calibration") && opt$B > 0L) sample.int(.Machine$integer.max, 1L) else NA_integer_
  } else seed <- as.integer(seed)
  se_round <- if (run("integrity") || (run("hq") && cf$hq)) check_se_rounding(rows, s, th) else NULL
  tau_tab <- if (run("heterogeneity") || run("calibration"))
    check_tau_table(cf$evidence, s, opt$level, method) else NULL
  no_et <- is.null(opt$effect_type) || !opt$effect_type %in% names(cf$effect_rows)
  scope <- if (cf$class == "qtp_fit") "relation" else "review"

  # ---------------------------------------------------------------- integrity
  if (run("integrity")) {
    A <- "integrity"
    du <- check_duplicate_tables(rows)
    out$duplicates <- du
    if (is.null(du$links)) {
      flag(A, "duplicate_values", "program", NA, "shared_pairs", 0, "no value repeated across relations",
           "ok", "No (source, estimate, SE) value repeats across relations.")
    } else {
      l <- du$links
      bad <- l$shared >= th$dup_serious_shared |
        (l$shared >= 2 & l$share_smaller >= th$dup_serious_share)
      for (src in unique(l$source_id[bad])) {
        x <- l[bad & l$source_id == src, , drop = FALSE]
        flag(A, "duplicate_values", "source", src, "shared_pairs", sum(x$shared),
             sprintf(">= %s, or >= 2 and >= %s of the smaller relation", th$dup_serious_shared,
                     chk_pct(th$dup_serious_share, 0)), "serious",
             sprintf("%s: %d (estimate, SE) pairs repeat across relations: %s. Independent studies rarely repeat like this; check the source for a transcription shift.",
                     src, sum(x$shared),
                     paste(sprintf("%s = %s (%d of %d rows)", x$rel_a, x$rel_b, x$shared,
                                   pmin(x$rows_a, x$rows_b)), collapse = ", ")))
      }
      iso <- l[!bad, , drop = FALSE]
      if (nrow(iso))
        flag(A, "duplicate_values", "program", NA, "isolated_links", nrow(iso), "below the cut-off",
             "note", sprintf("%d other relation pair(s) share 1-%d values within a %s (%s); plausible at 2-decimal rounding.",
                             nrow(iso), max(iso$shared), w$cluster, chk_list(unique(iso$source_id))))
    }
    # The tables with CI bounds: the fit's rows, or for a review fit the
    # effect rows of the samples sheet (else the samples table) and the
    # reviews. Rows of several tables are labeled with their table.
    ci_tabs <- cf$ci_rows %||% list(rows = rows)
    ci_tabs <- ci_tabs[vapply(ci_tabs, function(t) all(opt$ci %in% names(t)), logical(1))]
    ci_cols <- length(ci_tabs) > 0L
    cib <- if (ci_cols) do.call(rbind, lapply(names(ci_tabs), function(k) {
      x <- check_ci_table(ci_tabs[[k]], opt$ci, th$ci_tol, th$se_ci_ratio)
      if (!is.null(cf$ci_rows)) x$table <- rep(k, nrow(x))
      x
    })) else NULL
    ci_text <- unlist(lapply(ci_tabs, function(t) chk_not_number(t[opt$ci])), use.names = FALSE)
    if (!is.null(cib) && !any(!is.na(cib$ci_lower) | !is.na(cib$ci_upper))) cib <- NULL
    out$ci <- cib
    if (is.null(cib)) {
      skip(A, "ci_consistency", if (any(!is.na(ci_text)))
        sprintf("The CI columns hold no number (%s): estimates were not checked against their intervals. Enter the bounds as plain numbers.",
                chk_list(paste0("'", unique(stats::na.omit(ci_text)), "'"))) else if (ci_cols)
        "The CI columns are empty: estimates were not checked against their intervals." else
          "No CI columns: estimates were not checked against their intervals.")
    } else {
      # "source relation" ("review ..." for review rows); messages add the
      # row of an effect row of the samples sheet.
      ci_id <- function(x) {
        lab <- paste(x$source_id, x$relation)
        if (is.null(x$table)) lab else ifelse(x$table == "reviews", paste("review", lab), lab)
      }
      ci_label <- function(x) {
        lab <- ci_id(x)
        if (is.null(x$table)) lab else
          ifelse(x$table == "sheet", paste0(lab, " (samples row ", x$row, ")"), lab)
      }
      bad <- cib[cib$outside | cib$reversed, , drop = FALSE]
      bound <- function(x) ifelse(is.na(x), "NA", chk_f(x))
      for (i in seq_len(nrow(bad)))
        flag(A, "ci_consistency", "row", ci_id(bad[i, ]),
             if (bad$reversed[i]) "reversed" else "estimate", bad$estimate[i],
             sprintf("inside [lower - %s, upper + %s]", th$ci_tol, th$ci_tol), "serious",
             if (bad$reversed[i])
               sprintf("%s: the lower bound %s exceeds the upper bound %s; columns may be swapped or shifted.",
                       ci_label(bad[i, ]), bound(bad$ci_lower[i]), bound(bad$ci_upper[i])) else
               sprintf("%s: estimate %.3f lies outside its own interval [%s, %s]; columns may be shifted.",
                       ci_label(bad[i, ]), bad$estimate[i], bound(bad$ci_lower[i]),
                       bound(bad$ci_upper[i])),
             tested = bad$reversed[i])
      om <- cib[cib$one_missing & !(cib$outside | cib$reversed), , drop = FALSE]
      if (nrow(om))
        flag(A, "ci_consistency", "program", NA, "one_bound_missing", nrow(om), "0", "warning",
             sprintf("%d row(s) report only one CI bound: %s.", nrow(om), chk_list(ci_label(om))),
             tested = FALSE)
      nn <- which(!is.na(ci_text))
      if (length(nn))
        flag(A, "ci_consistency", "program", NA, "not_a_number", length(nn), "0", "note",
             sprintf("%d row(s) have a CI bound that is not a number, so it was not compared: %s. Enter a plain number, or leave the cell blank.",
                     length(nn), chk_list(paste0(ci_label(cib[nn, , drop = FALSE]), " ('", ci_text[nn], "')"))))
      mm <- cib[cib$se_mismatch, , drop = FALSE]
      if (nrow(mm))
        flag(A, "ci_consistency", "program", NA, "se_ci_mismatch", nrow(mm),
             sprintf("SE/(width/3.92) in [%.2f, %.2f]", th$se_ci_ratio[1L], th$se_ci_ratio[2L]), "note",
             sprintf("%d row(s) have an SE that does not match the width of their 95%% CI (SE / (width / 3.92) outside [%.2f, %.2f]): %s.",
                     nrow(mm), th$se_ci_ratio[1L], th$se_ci_ratio[2L], chk_list(ci_label(mm))))
      if (!nrow(bad) && !nrow(om) && !length(nn) && !nrow(mm))
        flag(A, "ci_consistency", "program", NA, "rows", 0, "0", "ok",
             "Every estimate lies inside its interval and SEs match the widths.")
    }
    sg <- check_sign_table(cf$evidence, aux, th$min_k_sign, th$rstudent)
    out$sign <- sg
    if (is.null(sg)) {
      msg <- sprintf("No relation has %d or more estimates for leave-one-out residuals.", th$min_k_sign)
      skip(A, "sign_suspect", msg)
      skip(A, "outliers", msg)
    } else {
      ss <- sg[sg$sign_suspect, , drop = FALSE]
      if (nrow(ss)) {
        flag(A, "sign_suspect", "program", NA, "rows", nrow(ss),
             sprintf("opposite sign and |rstudent| > %s", th$rstudent), "warning",
             sprintf("%d row(s) have the opposite sign to the rest of their relation and |rstudent| > %s: %s. Check for reverse-coded scales.",
                     nrow(ss), th$rstudent,
                     chk_list(paste0(ss$source_id, " ", ss$relation, " (", chk_f(ss$estimate, 2), ")"), 5L)))
      } else {
        flag(A, "sign_suspect", "program", NA, "rows", 0, "0", "ok", "No row has a suspicious sign.")
      }
      ex <- nrow(sg) * 2 * stats::pnorm(-th$rstudent)
      po <- stats::ppois(sum(sg$outlier) - 1, ex, lower.tail = FALSE)
      flag(A, "outliers", "program", NA, "rstudent_gt_cut", sum(sg$outlier),
           sprintf("Poisson p >= %s", th$outlier_poisson_p), if (po < th$outlier_poisson_p) "note" else "ok",
           sprintf("%d %s more than %s SD from the rest of %s relation (%.1f expected)%s.%s",
                   sum(sg$outlier), if (sum(sg$outlier) == 1L) "estimate lies" else "estimates lie", th$rstudent,
                   if (sum(sg$outlier) == 1L) "its" else "their", ex, if (!any(sg$outlier)) "" else
                     paste0(": ", chk_list(sprintf("%s %s (%s)", sg$source_id, sg$relation,
                                                   chk_f(sg$estimate, 2))[sg$outlier], 5L)),
                   if (!any(sg$outlier) || po < th$outlier_poisson_p) "" else
                     " So few can be chance, so the check passes. But one such study can move the running average."))
    }
    sr <- se_round
    out$se_rounding <- sr
    flag(A, "se_rounding", "program", NA, "share_rounded", sr$share,
         sprintf(">= %s with errors >= %s", chk_pct(th$se_rounded_share, 0), chk_pct(th$se_rel_err, 0)),
         if (isTRUE(sr$share >= th$se_rounded_share) && sr$rel_err_25 > 0)
           (if (isTRUE(sr$hq_share >= th$se_hq_share)) "warning" else "note") else "ok",
         sprintf("%s of SEs look back-computed from 2-decimal CIs (SE x 3.92 is a multiple of .01); %d of them (%d scored) could be off by %s or more.%s",
                 chk_pct(sr$share), sr$rel_err_25, sr$scored_rel_err_25, chk_pct(th$se_rel_err, 0),
                 if (is.na(sr$hq_share)) "" else sprintf(" They hold %s of unscaled HQ (absolute values).",
                                                         chk_pct(sr$hq_share))))
    out$implied_n <- check_implied_n(cf, th, flag, skip)
    copies <- sum(!is.na(rows$estimate) & !is.na(rows$se)) - sum(cf$ev)
    # Copies that differ only in theory_version are stacked versions, by design.
    dups <- if (copies > 0L && "theory_version" %in% names(rows)) {
      has <- !is.na(rows$estimate) & !is.na(rows$se)
      key <- paste(rows$relation, rows$source_id, rows$year, rows$estimate, rows$se,
                   rows$theory_version, sep = "\r")[has]
      sum(duplicated(key))
    } else copies
    stacked <- copies - dups
    stacked_note <- if (stacked > 0) sprintf(" %d further row(s) repeat an observation under another theory version (stacked versions), as intended; each version scores its own copy.", stacked) else ""
    flag(A, "within_relation_duplicates", "program", NA, "rows", dups, "0", if (dups > 0) "note" else "ok",
         paste0(if (dups > 0) sprintf("%d row(s) repeat another row of their relation exactly (same %s, year, estimate and SE). Tau, the reference and commitment = 'earliest' count them once, but each copy that is a test row is scored.",
                                      dups, w$cluster) else if (stacked > 0) "No row repeats another row of its relation and theory version exactly." else "No row repeats another row of its relation exactly.",
                stacked_note))
  }

  # ---------------------------------------------------------------- heterogeneity
  if (run("heterogeneity")) {
    A <- "heterogeneity"
    tt <- tau_tab
    if (cf$mode == "supplied" && any(tt$scored > 0)) {
      own <- tt$scored > 0
      given <- s$tau[match(tt$relation[own], s$relation)]
      one <- length(unique(given)) == 1L
      says <- if (one) "it says" else "they say"
      st <- check_supplied_tau(cf$evidence[cf$evidence$relation %in% tt$relation[own], , drop = FALSE],
                               tt$relation[own], given, opt$level)
      tt$Q_supplied <- tt$p_supplied <- NA_real_
      tt$Q_supplied[own] <- st$Q
      tt$p_supplied[own] <- st$p
      off <- st$p_all < 1 - opt$level
      flag(A, "tau_supplied", "program", NA, "p", st$p_all, sprintf("p >= %s", format(1 - opt$level)),
           if (off) "note" else "ok",
           sprintf("The supplied %s the estimates: %s (Q = %s, df = %d, p = %s). %s.",
                   if (one) sprintf("tau (%s) %s", decimals(given[1L], 3), if (off) "does not fit" else "fits") else
                     sprintf("values of tau (%s to %s) %s", decimals(min(given), 3), decimals(max(given), 3),
                             if (off) "do not fit" else "fit"),
                   if (!off) sprintf("they spread about as much as %s", says) else
                     sprintf("they spread %s than %s", if (st$Q_all > st$df_all) "more" else "less", says),
                   decimals(st$Q_all, 1), as.integer(st$df_all), chk_pf(st$p_all),
                   if (!one) "x$tau has the test of each relation (p_supplied)" else
                     if (st$hi > 0) sprintf("One tau for all relations fits if it lies in [%s, %s] (%s%% interval)",
                                            decimals(st$lo, 3), decimals(st$hi, 3), format(100 * opt$level)) else
                       "No tau fits: even with a tau of 0 they would spread less than their SEs say"))
    } else {
      skip(A, "tau_supplied", if (cf$mode == "supplied") "No scored relation has two or more estimates, so the supplied tau cannot be tested." else
        "The fit estimated tau from the data, so there is no supplied tau to test.")
    }
    out$tau <- tt
    tm <- paste0("tau_", method)
    if (is.null(tt)) {
      for (k in c("tau_dl_outside_ci", "tau_estimator_ratio", "tau_influential_row", "tau_k_small"))
        skip(A, k, "No relation has two or more estimates: tau cannot be estimated.")
    } else {
      lvl <- format(100 * opt$level)
      act <- tt$k >= th$tau_min_k_ci & tt$scored > 0
      ratio_out <- function(r) !is.na(r) & (r < th$tau_ratio[1L] | r > th$tau_ratio[2L])
      o <- tt[act & tt$dl_outside_ci, , drop = FALSE]
      for (i in seq_len(nrow(o)))
        flag(A, "tau_dl_outside_ci", "relation", o$relation[i], tm, o[[tm]][i],
             sprintf("inside the Q-profile %s%% CI", lvl), "warning",
             sprintf("%s: %s tau %s lies outside the Q-profile %s%% CI [%s, %s] (PM %s, REML %s).",
                     o$relation[i], method, decimals(o[[tm]][i], 3), lvl, decimals(o$tau_lo[i], 3),
                     decimals(o$tau_hi[i], 3), decimals(o$tau_PM[i], 3), decimals(o$tau_REML[i], 3)))
      if (!nrow(o))
        flag(A, "tau_dl_outside_ci", "program", NA, "relations", 0, "0", "ok",
             sprintf("The %s tau of every relation lies inside its Q-profile %s%% CI.", method, lvl))
      o <- tt[act & !tt$dl_outside_ci & ratio_out(tt$pm_dl_ratio), , drop = FALSE]
      for (i in seq_len(nrow(o)))
        flag(A, "tau_estimator_ratio", "relation", o$relation[i], "pm_dl_ratio", o$pm_dl_ratio[i],
             sprintf("in [%.2f, %.2f]", th$tau_ratio[1L], th$tau_ratio[2L]), "warning",
             sprintf("%s: PM tau is %.2f times DL tau.", o$relation[i], o$pm_dl_ratio[i]))
      if (!nrow(o))
        flag(A, "tau_estimator_ratio", "program", NA, "relations", 0, "0", "ok",
             sprintf("PM and DL tau agree within a factor of %.2f wherever DL lies inside its CI.",
                     th$tau_ratio[2L]))
      o <- tt[act & tt$k >= th$min_k_loo & ratio_out(tt$loo_ratio), , drop = FALSE]
      for (i in seq_len(nrow(o)))
        flag(A, "tau_influential_row", "relation", o$relation[i], "loo_ratio", o$loo_ratio[i],
             sprintf("in [%.2f, %.2f]", th$tau_ratio[1L], th$tau_ratio[2L]), "warning",
             sprintf("%s: dropping %s (%.0f%% of Q) moves %s tau from %s to %s.", o$relation[i],
                     o$loo_row[i], 100 * o$q_share[i], method, decimals(o[[tm]][i], 3),
                     decimals(o[[tm]][i] * o$loo_ratio[i], 3)))
      if (!nrow(o))
        flag(A, "tau_influential_row", "program", NA, "relations", 0, "0", "ok",
             sprintf("No single estimate moves tau by more than a factor of %.2f.", th$tau_ratio[2L]))
      # Relations with fewer than two usable rows are not in the tau table
      lone <- !s$relation %in% tt$relation
      if (cf$mode == "supplied") {
        skip(A, "tau_k_small", "The fit's tau was supplied, so it does not rest on the relations' rows.")
        k2 <- kmid <- tt[0L, , drop = FALSE]
      } else {
        k2 <- tt[tt$k == 2 & tt$scored > 0, , drop = FALSE]
        kmid <- tt[tt$k >= 3 & tt$k < small_relation_rows & tt$scored > 0, , drop = FALSE]
        if (any(lone))
          flag(A, "tau_k_small", "program", NA, "relations_k1", length(unique(s$relation[lone])), "k >= 2",
               "note", sprintf("%d relation(s) (%d scored rows) have fewer than two usable estimates, so their tau comes from other relations or is 0.",
                               length(unique(s$relation[lone])), sum(lone)))
      }
      if (nrow(k2))
        flag(A, "tau_k_small", "program", NA, "relations_k2", nrow(k2), sprintf("k >= %d", th$tau_min_k_ci),
             "note", sprintf("%d relation(s) (%d scored rows) have only two estimates; when the commitment is one of them, |z| <= 1 and coverage is 100%% by construction.",
                             nrow(k2), sum(k2$scored)))
      if (nrow(kmid))
        flag(A, "tau_k_small", "program", NA, "relations_k3", nrow(kmid), sprintf("k >= %d", small_relation_rows),
             "note", sprintf("%d relation(s) (%d scored rows) estimate tau from 3-%d estimates; their Q-profile upper limits reach %s. Coverage says little in relations this small (see \"Relations with few rows\" in ?qtp%s).",
                             nrow(kmid), sum(kmid$scored), small_relation_rows - 1L, decimals(max(kmid$tau_hi), 3),
                             if (cf$class == "qtp_fit") "" else "; not tested for reviews"))
      if (cf$mode != "supplied" && !nrow(k2) && !nrow(kmid) && !any(lone))
        flag(A, "tau_k_small", "program", NA, "relations", 0, "0", "ok",
             sprintf("Every scored relation estimates tau from %d or more estimates.", small_relation_rows))
    }
    if ("tau_source" %in% names(s)) {
      fb <- sum(s$tau_source %in% c("other relations", "none (0)"))
      flag(A, "tau_fallback", "program", NA, "rows", fb, "0", if (fb) "note" else "ok",
           if (fb) sprintf("%d scored row(s) borrowed tau from other relations or used 0.", fb) else
             if (cf$mode == "supplied") "Every scored row used the supplied tau." else
               if (cf$mode == "prequential")
                 "Every scored row used its own relation's tau from strictly earlier years." else
                   "Every scored row used its own relation's tau.")
    }
    if (!cf$rescore) {
      skip(A, "tau_sensitivity", paste0("Tau sensitivity: ", cf$rescore_reason, "."))
      skip(A, "tau_hindsight", paste0("Leave-one-out tau: ", cf$rescore_reason, "."))
    } else {
      sens <- check_tau_sensitivity(cf)
      out$tau_sensitivity <- sens
      base <- sens[1L, ]
      mode_note <- if (cf$mode == "supplied") " in relation mode (the fit's tau was supplied)" else
        if (cf$mode == "prequential") " (prequential: from strictly earlier years)" else ""
      nfb <- attr(sens, "loo_fallback")
      # Leaving a row out of its own tau is a hindsight check only for
      # relation-mode tau: a prequential tau never includes the scored row, and
      # a supplied tau is informed by no row. The LOO row of tau_sensitivity is
      # still computed (in relation mode) for reference.
      if (cf$mode != "relation")
        skip(A, "tau_hindsight", paste0("Leave-one-out tau: ", if (cf$mode == "prequential")
          sprintf("the fit's prequential tau never includes the scored row (it uses strictly earlier years); the LOO_%s row of x$tau_sensitivity is a relation-mode (hindsight) comparison.", method) else
            "the fit's tau was supplied, so no row informs it."))
      # Always a note with the figures: no threshold for these changes is
      # warranted (frozen test CHB-016: the former triggers warned on correct
      # models in .33 and .17 of programs in the TPB layout, and no tested
      # replacement held in every layout).
      for (m in c("PM", if (cf$mode == "relation") paste0("LOO_", method))) {
        x <- sens[sens$model == m, ]
        lab <- if (m == "PM") paste0("Paule-Mandel tau", mode_note) else
          sprintf("leave-one-out tau (each scored row left out of its own tau%s)",
                  if (nfb > 0) sprintf("; %d row(s) without two other estimates use the median tau", nfb) else "")
        flag(A, if (m == "PM") "tau_sensitivity" else "tau_hindsight", "program", NA, "coverage_95",
             x$coverage_95, "descriptive: no threshold is warranted",
             "note",
             sprintf("With %s: 95%% coverage %.3f (fit %.3f), mean z^2 %.2f (%.2f), skill_crps %s (%s), skill_log %s (%s). Descriptive: no threshold for a change is warranted (see ?qtp_check).",
                     lab, x$coverage_95, base$coverage_95, x$mean_z2, base$mean_z2,
                     decimals(drop_rounding(x$skill_crps, mean(s$se)), 4),
                     decimals(drop_rounding(base$skill_crps, mean(s$se)), 4), chk_f(x$skill_log),
                     chk_f(base$skill_log)))
      }
    }
  }

  # ---------------------------------------------------------------- dependence
  if (run("dependence")) {
    A <- "dependence"
    dep <- check_dependence_table(s)
    out$dependence <- dep
    dz <- dep[dep$score == "z", ]
    # Why no ICC could be computed, when a cluster does hold several rows: the
    # ICC is that of values centered on the mean of their relation.
    no_icc <- function(group, what) if (!anyDuplicated(group))
      sprintf("Each %s has one %s, so dependence within %s cannot be separated from differences between %s.",
              w$group, what, w$clusters, w$groups) else
        sprintf("The values do not vary around the mean of their %s, so dependence within %s cannot be estimated.",
                w$group, w$clusters)
    if (dz$clusters < 2) {
      skip(A, "icc_z", sprintf("All scored rows come from one %s: dependence between %s cannot be estimated.",
                               w$cluster, w$clusters))
    } else if (is.na(dz$icc) && dz$largest_cluster > 1) {
      skip(A, "icc_z", no_icc(s$.group, "scored row"))
    } else {
      # The test takes no commitment, so an observation scored for several
      # theory versions or reviews counts once.
      once <- if (cf$class == "qtp_fit") evidence_rows(s) else !duplicated(s$.sample)
      o <- s[once, , drop = FALSE]
      observation <- if (cf$class == "qtp_fit") "observation" else "sample"
      ft <- if (!anyDuplicated(o$.cluster)) list(p = NA_real_, why = "single") else
        chk_source_flip(o$estimate, o$se, mean(tapply(o$tau^2, as.character(o$relation), mean)), o$.cluster, o$relation)
      test <- if (!is.na(ft$p))
        sprintf("Sign-flip test of whether estimates of one %s are alike in different relations%s: p %s (%d relations with rows of several %s). It is not reliable when small studies give larger estimates.",
                w$cluster, if (all(once)) "" else sprintf(", each %s once", observation), chk_pf6(ft$p), ft$relations,
                w$clusters) else
        sprintf("Whether estimates of one %s are alike could not be tested: %s.", w$cluster, switch(ft$why,
          single = sprintf("each %s has one %s", w$cluster, observation),
          links = sprintf("the test needs 6 or more relations that are linked by shared %s, and here %s", w$clusters,
                          if (ft$relations < 6L) sprintf("%2$s rows of several %1$s", w$clusters, c("no relation has",
                            "1 relation has", paste(2:5, "relations have"))[ft$relations + 1L]) else
                            sprintf("%d relations form %d separate groups (relations minus groups must be at least 5)",
                                    ft$relations, ft$sets)),
          left = sprintf("%s can hardly be told apart from their SEs", w$clusters),
          constant = "the estimates do not vary within relations",
          few = "with these estimates and SEs no p-value below .05 is possible"))
      if (is.na(dz$icc)) {
        flag(A, "icc_z", "program", NA, "cluster_p", NA, NA, "ok",
             sprintf("No %s contributes two scored rows: there is no within-%s dependence to estimate.",
                     w$cluster, w$cluster))
      } else if (is.na(ft$p) && dz$deff <= th$deff_note) {
        skip(A, "icc_z", test)
      } else {
        # A fifth or more below a correlation of .3, for these sources and relations
        too_low <- chk_icc_expected(s$.cluster, s$.group, .3) < .8 * .3
        flag(A, "icc_z", "program", NA, "cluster_p", ft$p,
             sprintf("p >= %s; design effect <= %s", th$icc_p, th$deff_note),
             if (is.na(ft$p) || ft$p >= th$icc_p) { if (dz$deff > th$deff_note) "note" else "ok" } else "warning",
             paste0(
               test,
               sprintf(" %s-adjusted ICC of z within one %s = %.2f, design effect %.2f",
                       if (cf$class == "qtp_fit") "Relation" else "Group", w$cluster, dz$icc, dz$deff),
               if (too_low) sprintf(" (too low if rows of one %s are correlated, because taking out the differences between %s also takes out differences between %s)",
                                    w$cluster, w$groups, w$clusters),
               sprintf(": the %d %s carry the information of %s%.0f independent rows.", dz$n, w$rows,
                       if (too_low) "at most about " else "about ", dz$n_eff),
               sprintf(" Mean z, coverage and the PIT tests on all rows treat the rows as independent; see the one-row-per-%s results below.",
                       w$cluster)))
      }
    }
    dl <- dep[dep$score %in% c("skill_crps", "skill_log"), ]
    if (!nrow(sk) || all(dl$clusters < 2)) {
      msg <- if (!nrow(sk)) "No rows with skill (no reference forecast)." else
        sprintf("All skill rows come from one %s.", w$cluster)
      skip(A, "icc_skill", msg)
      skip(A, "cluster_df", msg)
      skip(A, "few_clusters_relation", msg)
    } else {
      big <- max(dl$deff, na.rm = TRUE)
      if (all(is.na(dl$icc)) && dl$largest_cluster[1L] > 1) {
        skip(A, "icc_skill", no_icc(sk$.group, "row with skill"))
      } else {
        icc <- ifelse(is.na(dl$icc), "not defined", chk_f(dl$icc))
        flag(A, "icc_skill", "program", NA, "deff_max", big, sprintf("<= %s", th$deff_warning),
             if (big > th$deff_warning) "note" else "ok",
             if (all(is.na(dl$icc)))
               sprintf("No %s contributes two rows with skill: there is no within-%s dependence to estimate.",
                       w$cluster, w$cluster) else
               sprintf("Clustering of the skill differences by %s: ICC %s for skill_crps, %s for skill_log (design effects %.2f, %.2f); summary() already clusters their SEs by %s.",
                       w$cluster, icc[1L], icc[2L], dl$deff[1L], dl$deff[2L], w$cluster))
      }
      dfm <- min(dl$df_satt, na.rm = TRUE)
      x <- dl[2L, ]
      flag(A, "cluster_df", "program", NA, "df_satterthwaite", dfm,
           sprintf(">= %s ok; < %s serious", th$df_note, th$df_serious),
           if (dfm < th$df_serious) "serious" else if (dfm < th$df_warning) "warning" else
             if (dfm < th$df_note) "note" else "ok",
           sprintf("%d %s, but the largest holds %d of %d skill rows: they act like %.1f equal %s. CR2 SE of skill_log %.4f (CR1 %.4f) with Satterthwaite df %.1f; use t(%.0f) rather than the normal distribution for intervals.",
                   x$clusters, w$clusters, x$largest_cluster, x$n, x$G_eff, w$clusters, x$se_cr2,
                   x$se_cr1, x$df_satt, x$df_satt),
           tested = dfm < th$df_serious)
      rs <- tapply(sk$.cluster, sk$.group, function(v) length(unique(v)))
      flag(A, "few_clusters_relation", "program", NA, "groups_lt_min", sum(rs < th$few_clusters), "0",
           if (any(rs < th$few_clusters)) "note" else "ok",
           sprintf("%d of %d %s with skill rows have fewer than %d %s (%d have fewer than 2), so their own skill SEs are unreliable or undefined.",
                   sum(rs < th$few_clusters), length(rs), w$groups, th$few_clusters, w$clusters, sum(rs < 2)))
    }
    ov <- cf$overlap()
    out$overlap <- ov
    # A cell with commas only may list several studies that were read as one
    commas <- cf$comma_cells
    flag(A, "overlap", "program", NA, "state", NA, "known_none or declared_none",
         switch(ov$state, known_none = if (length(commas)) "note" else "ok", declared_none = "ok",
                known_shared = "warning", "note"),
         paste0(switch(ov$state,
                       unknown = paste0("Primary-study overlap between sources is unknown (", ov$detail, "). Unknown is not the same as absent: overlapping meta-analyses are pooled by the reference and tau as if disjoint."),
                       partial = paste0("Primary-study overlap is only partly known: ", ov$detail, "."),
                       known_shared = paste0("Sources share primary studies: ", ov$detail,
                                             "; their rows are not independent evidence."),
                       known_none = if (cf$class == "qtp_fit") "No primary study appears under more than one source." else
                         paste0("The ", ov$detail, "."),
                       declared_none = paste0("No sample is listed as pooled by a review; the ", ov$detail, ".")),
                if (length(commas))
                  sprintf(" %d cell(s) of primary_studies hold a comma but no semicolon and were read as one ID each (row(s) %s); separate several IDs with semicolons.",
                          length(commas), chk_list(commas))))
  }

  # ---------------------------------------------------------------- calibration
  if (run("calibration")) {
    A <- "calibration"
    # Rows scored against one forecast share its error: each commitment
    # (group and delta) and each reference forecast (relation, mean and SE).
    key <- function(...) paste(..., sep = "\r")
    num <- function(x) sprintf("%.15g", x)
    s_shared <- key(s$.group, num(s$delta))
    sk_shared <- key(sk$relation, num(sk$ref_delta), num(sk$ref_delta_se))
    cal <- chk_pit(s$z, s$.cluster, opt$B, seed, "commitment", s$pred_sd, s$.commitment_sd, s_shared)
    if (nrow(sk)) cal <- rbind(cal, chk_pit(sk$.ref_z, sk$.cluster, opt$B, seed, "reference", sk$.ref_sd,
                                            sk$ref_delta_se, sk_shared))
    out$calibration <- cal
    pfail <- function(x) (if (opt$B > 0L) 2 * x$src_ad_p_median else x$ad_p) < th$pit_warning
    for (f in c("commitment", "reference")) {
      chk <- if (f == "commitment") "pit_commitment" else "pit_reference"
      x <- cal[cal$forecaster == f, ]
      if (!nrow(x)) {
        skip(A, chk, "No rows with skill: the reference forecaster was not fitted or has no earlier evidence.")
        next
      }
      sev <- if (opt$B > 0L && pfail(x)) "warning" else if (x$ad_p < th$pit_warning) "note" else "ok"
      what <- if (f == "commitment") "commitment" else "reference forecast"
      draws <- if (opt$B > 0L)
        sprintf("; with one row per %s (%d draws, seed %d) the median p is %s (AD) and %s (KS)%s",
                w$cluster, opt$B, seed, chk_pf(x$src_ad_p_median), chk_pf(x$src_ks_p_median),
                if (x$null_sims > 0)
                  sprintf(", simulated (%d samples) with the error that rows scored against one %s share",
                          x$null_sims, what) else "") else
          sprintf(" (no one-row-per-%s draws: B = 0%s)", w$cluster,
                  if (x$shared_r2 > 0) sprintf("; the asymptotic p treats each %s as exact, although rows scored against it share its error (on average %s of their predictive variance), so it rejects too often", what, chk_pct(x$shared_r2, 0)) else "")
      flag(A, chk, "program", NA, if (opt$B > 0L) "src_ad_p_median" else "ad_p",
           if (opt$B > 0L) x$src_ad_p_median else x$ad_p,
           sprintf(if (opt$B > 0L) "twice the median p >= %s" else "p >= %s", th$pit_warning), sev,
           sprintf("%s PIT: Anderson-Darling A^2 = %.2f (p %s) and KS p %s on all %d rows%s. Mean z %.2f, SD %.2f; deciles %s.",
                   if (f == "commitment") "Commitments'" else "Reference forecaster's (model check)",
                   x$ad_A2, chk_pf6(x$ad_p), chk_pf6(x$ks_p), x$n, draws, x$mean_z, x$sd_z, x$deciles))
    }
    if (nrow(cal) < 2L) {
      skip(A, "pit_interpretation",
           "Without the reference forecaster, commitment calibration cannot be separated from model adequacy.")
    } else {
      cfail <- pfail(cal[1L, ])
      rfail <- pfail(cal[2L, ])
      interp <- if (cfail && !rfail && opt$B == 0L && cal$shared_r2[1L] > 0)
        "The reference forecaster passes and the commitments fail on all rows, but with B = 0 the commitment test ignores the error that rows scored against one commitment share, so it rejects too often; rerun with B > 0 before reading this as a finding about the commitments." else
        if (cfail && !rfail)
        paste0("The reference forecaster passes and the commitments fail. Both use the same normal model and tau, so this points to a finding about the commitments, or to effects that are not normal. Selective publication can cause it too.",
               if (cf$mode != "supplied") " When relations have few estimates, the error of the estimated tau can cause it too.") else
          if (cfail && rfail)
            "Both fail: the shared predictive model (tau, normality, SEs, dependence) is suspect, so commitment calibration cannot be interpreted on its own; skill, a difference, may still be." else
              if (!cfail && rfail)
                "The commitments pass but the reference fails: the running meta-analysis is a weak benchmark here, so positive skill may reflect the benchmark." else
                  "Both the commitments and the reference forecaster pass."
      flag(A, "pit_interpretation", "program", NA, NA, NA,
           sprintf(if (opt$B > 0L) "twice the median p >= %s" else "p >= %s", th$pit_warning),
           if (cfail || rfail) "note" else "ok", interp)
    }
    for (f in cal$forecaster) {
      x <- cal[cal$forecaster == f, ]
      lim <- th$tail_ratio * .025
      bad <- c(x$tail_low > lim && x$n_tail_low >= th$tail_min,
               x$tail_high > lim && x$n_tail_high >= th$tail_min)
      z3 <- x$z3_obs >= 3 && x$z3_obs >= th$z3_ratio * x$z3_exp
      flag(A, "tails", "program", f, "tail_rate", max(x$tail_low, x$tail_high),
           sprintf("each tail <= %s, or fewer than %s rows", lim, th$tail_min),
           if (any(bad)) "warning" else if (z3) "note" else "ok",
           sprintf("%s: %s of rows below the 2.5%% predictive quantile and %s above the 97.5%% quantile (2.5%% each expected); %d rows with |z| > 3 (%.1f expected).",
                   if (f == "commitment") "Commitments" else "Reference", chk_pct(x$tail_low),
                   chk_pct(x$tail_high), x$z3_obs, x$z3_exp))
    }
    cv <- rbind(chk_coverage(s$z, s$.group, "commitment", s$pred_sd, s$.commitment_sd, s_shared),
                if (nrow(sk)) chk_coverage(sk$.ref_z, sk$.group, "reference", sk$.ref_sd, sk$ref_delta_se,
                                           sk_shared))
    cv$verdict <- ifelse(cv$n >= th$cov_min_n, chk_verdict_joint(cv, th$cov_p), NA_character_)
    cv <- chk_coverage_holm(cv, th$cov_min_n)
    rownames(cv) <- NULL
    out$coverage <- cv
    flagged_tau <- list(outside = character(), influential = character())
    if (!is.null(tau_tab)) {
      act <- tau_tab$k >= th$tau_min_k_ci & tau_tab$scored > 0
      ro <- !is.na(tau_tab$loo_ratio) & (tau_tab$loo_ratio < th$tau_ratio[1L] | tau_tab$loo_ratio > th$tau_ratio[2L])
      flagged_tau <- list(outside = tau_tab$relation[act & tau_tab$dl_outside_ci],
                          influential = tau_tab$relation[act & tau_tab$k >= th$min_k_loo & ro])
    }
    for (f in c("commitment", "reference")) for (v in c("too narrow", "too wide")) {
      chk <- paste0(if (f == "reference") "ref_" else "", "coverage_", if (v == "too narrow") "narrow" else "wide")
      # "Too narrow" warns only with a supplied tau: an estimated tau is too
      # small in some relations, so chance gives this finding too often (sim8,
      # sim9). "Too wide" for the commitments never warns: effects that are
      # not normal cause it although the commitment is right, whether tau is
      # estimated or known (sim17). For the reference it concerns the model
      # that both forecasters share, and there it can warn.
      supported <- chk == "ref_coverage_wide" || (v == "too narrow" && identical(cf$mode, "supplied"))
      if (f == "reference" && !nrow(sk)) {
        skip(A, chk, "No rows with skill: the reference forecaster's coverage was not checked.")
        next
      }
      x <- cv[cv$forecaster == f & cv$verdict %in% v, , drop = FALSE]
      m_tested <- sum(cv$forecaster == f & cv$n >= th$cov_min_n)
      for (i in seq_len(NROW(x))) {
        g <- x$group[i]
        rel <- s$relation[match(g, s$.group)]
        extra <- ""
        if (chk == "ref_coverage_wide") {
          why <- c(if (rel %in% flagged_tau$outside) sprintf("%s tau lies outside its CI", method),
                   if (rel %in% flagged_tau$influential) "one estimate moves tau")
          if (length(why)) extra <- paste0("; tau there is flagged: ", paste(why, collapse = ", "))
        }
        p <- if (v == "too wide") x$p_wide50[i] else x$p_narrow[i]
        ph <- if (v == "too wide") x$p_wide_holm[i] else x$p_narrow_holm[i]
        # Why a finding with enough rows is not a warning
        why_note <- if (x$n[i] < th$cov_warn_n) "" else if (!supported && ph < th$cov_p)
          paste("; a note, not a warning, because",
                if (v == "too wide") "effects that are not normal or SEs that are too large can cause it although the commitment is right" else
                  "tau was estimated, and an estimated tau is often too small in some relation") else
            if (supported && !(ph < th$cov_p))
              sprintf("; a note, not a warning, because the Holm-adjusted p is not below %s", th$cov_p) else ""
        flag(A, chk, scope, g, if (v == "too wide") "cov50" else "cov95",
             if (v == "too wide") x$cov50[i] else x$cov95[i],
             sprintf("%s p >= %s (shared forecast error included); %s",
                     if (v == "too wide") "one-sided 50%-interval" else "joint 50%- and 95%-interval", th$cov_p,
                     if (supported) sprintf("a warning needs %d or more rows and a Holm-adjusted p < %s",
                                            th$cov_warn_n, th$cov_p) else
                       if (v == "too wide") "at most a note" else
                         "at most a note, because tau was estimated"),
             if (x$n[i] >= th$cov_warn_n && ph < th$cov_p) "warning" else "note", tested = supported,
             sprintf("%s: %s intervals %s (n %d; 50%% coverage %.2f, 95%% coverage %.2f; p %s, Holm-adjusted over %d tested %s %s%s)%s.",
                     g, if (f == "commitment") "commitment" else "reference", v, x$n[i], x$cov50[i],
                     x$cov95[i], chk_pf(p), m_tested, if (m_tested == 1L) w$group else w$groups,
                     chk_pf(ph), extra, why_note))
      }
      if (!NROW(x))
        flag(A, chk, "program", NA, "groups", 0, "0", "ok",
             sprintf("No %s with %d or more rows has %s intervals %s.", w$group, th$cov_min_n,
                     if (f == "commitment") "commitment" else "reference", v))
    }
    if (cf$scale$scale == "r") {
      mo <- chk_mass_outside(s$delta, s$pred_sd)
      mr <- chk_mass_outside(sk$ref_delta, sk$.ref_sd)
      tab <- data.frame(forecaster = c("commitment", "reference"), n = c(length(mo), length(mr)),
                        gt_01 = c(sum(mo > .01), sum(mr > .01)),
                        gt_05 = c(sum(mo > th$scale_mass), sum(mr > th$scale_mass)),
                        share_gt_05 = c(mean(mo > th$scale_mass), if (length(mr)) mean(mr > th$scale_mass) else NA),
                        max = c(max(mo), if (length(mr)) max(mr) else NA), stringsAsFactors = FALSE)
      out$scale <- if (nrow(sk)) tab else tab[1L, , drop = FALSE]
      share <- mean(mo > th$scale_mass)
      flag(A, "scale_bounds", "program", NA, "share_mass_gt", share,
           sprintf("< %s of rows with > %s mass outside [-1, 1]", chk_pct(th$scale_share, 0),
                   chk_pct(th$scale_mass, 0)),
           if (share >= th$scale_share) "warning" else if (any(mo > .01)) "note" else "ok",
           sprintf("%s: in %d of %d scored rows (%.0f%%) the commitment's normal predictive puts more than %s of its mass outside [-1, 1] (more than 1%% in %d rows; maximum %.0f%%, %s); %d rows have |r| > .5. Consider refitting on the Fisher z scale (qtp_fisher_z()); skill_log changes with the scale.",
                   if (cf$scale$assumed) "Treated as correlations because every estimate and commitment lies in (-1, 1)" else "Correlations",
                   sum(mo > th$scale_mass), length(mo), 100 * share, chk_pct(th$scale_mass, 0),
                   sum(mo > .01), 100 * max(mo), s$relation[which.max(mo)], sum(abs(s$estimate) > .5)))
    } else {
      skip(A, "scale_bounds", sprintf("Not a correlation scale (%s): the bounds of r were not checked.%s",
                                      cf$scale$why, chk_scale_advice(cf$scale, "r")))
    }
  }

  # ---------------------------------------------------------------- comparability
  if (run("comparability")) {
    A <- "comparability"
    er <- cf$effect_rows
    if (is.null(opt$effect_type)) {
      skip(A, "effect_type", "effect_type = NULL: effect types were not checked.")
    } else if (no_et) {
      flag(A, "effect_type", "program", NA, NA, NA, "an effect_type column", "note",
           "No effect_type column: observed, corrected (disattenuated) and partial correlations cannot be told apart. Large founder deviations below may be scale mismatches.")
    } else {
      # `cm` has one row per commitment group: a relation, or review x relation
      rt <- if (is.null(cf$review_types)) NULL else cf$review_types(opt$effect_type)
      et <- check_effect_type_table(er, opt$effect_type, rt)
      out$effect_type <- et
      cm <- if (is.null(rt)) et else rt
      cm$id <- if (is.null(rt)) et$relation else rt$group
      blank <- er$.scored %in% TRUE & is.na(chk_effect_type_map(er[[opt$effect_type]]))
      all_blank <- sum(blank) == sum(er$.scored %in% TRUE)
      if (!is.null(et)) {
        for (i in which(cm$mismatch))
          flag(A, "effect_type", scope, cm$id[i], "mismatch", 1, "commitment type = scored types",
               "serious", sprintf("%s: the commitment is a%s %s effect but the scored rows are %s.%s",
                                  cm$id[i], if (grepl("^[aeiou]", cm$commitment_type[i])) "n" else "",
                                  cm$commitment_type[i], cm$scored_types[i],
                                  if (is.null(rt)) "" else
                                    " The type of a published estimate comes from the column corrected of the reviews sheet, that of a recomputed one from its members."))
        # The mismatch of a relation names its mixed types, that of a review only
        # the types of its own rows
        for (i in which(et$mixed & !(is.null(rt) & et$mismatch)))
          flag(A, "effect_type", scope, et$relation[i], "mixed", 1, "one type", "warning",
               sprintf("%s: scored rows mix %s effects.", et$relation[i], et$scored_types[i]))
      }
      kinds <- check_partial_kinds(er, opt$effect_type, !is.null(rt))
      if (length(kinds))
        flag(A, "effect_type", "program", NA, "partial_kinds", length(kinds), "0", "note",
             sprintf("Partial effects of several kinds are compared in %d %s (%s). They are different numbers for the same data: use partial correlations throughout (from a regression, t / sqrt(t^2 + df)).",
                     length(kinds), if (length(kinds) == 1L) "relation" else "relations", chk_list(kinds)))
      raw <- er[[opt$effect_type]]
      unrec <- chk_effect_type_map(raw) %in% "unrecognized"
      if (any(unrec))
        flag(A, "effect_type", "program", NA, "unrecognized", sum(unrec), "observed, corrected or partial",
             "note", sprintf("%d row(s) have an unrecognized effect type (%s); use observed, corrected or partial.",
                             sum(unrec), chk_list(paste0("'", unique(trimws(raw[unrec])), "'"))))
      # What could not be compared: rows without a type, and commitments whose
      # type is not known
      open <- if (all_blank) integer() else which(is.na(cm$commitment_type) |
                                                    cm$commitment_type %in% c("mixed", "unrecognized"))
      if (all_blank) {
        flag(A, "effect_type", "program", NA, "blank", sum(blank), "0", "note",
             sprintf("The column %s is blank in every scored row: observed, corrected (disattenuated) and partial correlations cannot be told apart. Fill it with observed, corrected or partial.",
                     opt$effect_type))
      } else if (any(blank)) {
        flag(A, "effect_type", "program", NA, "blank", sum(blank), "0", "note",
             sprintf("%d of %d scored rows have a blank %s and were not compared (%s). Fill it with observed, corrected or partial.",
                     sum(blank), sum(er$.scored %in% TRUE), opt$effect_type, chk_list(unique(er$relation[blank]))))
      }
      if (length(open)) {
        no_flag <- if (is.null(rt)) rep(FALSE, length(open)) else cm$blank[open]
        why <- ifelse(is.na(cm$commitment_type[open]), ifelse(no_flag, if (cf$old_fit) "corrected may be blank" else "corrected is blank", "no type"),
                      ifelse(cm$commitment_type[open] == "mixed", "several types", "type not recognized"))
        flag(A, "effect_type", "program", NA, "commitment_type", length(open), "0", "note",
             sprintf("The effect type of the commitment is not known in %d of %d %s, so it was not compared with the scored rows: %s. %s",
                     length(open), nrow(cm), w$groups, chk_list(paste0(cm$id[open], " (", why, ")")),
                     if (is.null(rt)) "State it in a column delta_effect_type (observed, corrected or partial)." else
                       paste0(if (any(no_flag)) "Where the column corrected of the reviews sheet is blank, enter TRUE or FALSE. ",
                              if (any(no_flag) && cf$old_fit) "This fit is from a version before 0.3.0 and does not show whether the column was blank, so fit again. ",
                              if (!all(no_flag)) "The reviews sheet states only whether a published estimate is corrected, and a recomputed one needs members of one type; compare the others yourself.")))
      }
      if ((is.null(et) || !any(cm$mismatch) && !any(et$mixed)) && !any(unrec) && !any(blank) && !length(open) && !length(kinds))
        flag(A, "effect_type", "program", NA, "relations", 0, "0", "ok",
             "Each relation uses one effect type, matching its commitment.")
    }
    fd <- check_founder_table(cf$founder_keys(), aux, opt$level)
    out$founder <- fd[names(fd) != ".test"]
    theory <- fd$anchor_type %in% "theory_derived"
    # Commitments of one relation, source and value are told apart by what differs
    twin <- paste(fd$relation, fd$anchor, fd$delta, sep = "\r")
    apart <- function(i, column) {
      v <- fd[[column]]
      if (length(unique(v[twin == twin[i]])) < 2L) "" else
        sprintf("%s %s, ", column, if (is.na(v[i])) "blank" else if (column == "delta_se") decimals(v[i], 3) else format(v[i]))
    }
    name <- function(i) paste0(apart(i, "delta_se"), apart(i, "anchor_year"), "from ",
                               if (!is.na(fd$anchor[i])) fd$anchor[i] else if (theory[i]) "theory" else "an unnamed source")
    if (is.null(fd)) {
      skip(A, "founder_deviation", "No commitment has 3 or more later estimates to compare it with.")
    } else {
      later <- if (cf$class == "qtp_fit") "later estimates" else "scored samples"
      for (i in seq_len(nrow(fd))) {
        a <- abs(fd$dev_z[i])
        if (a <= th$dev_warning) next
        flag(A, "founder_deviation", scope, fd$relation[i], "dev_z", fd$dev_z[i],
             sprintf("|dev_z| <= %s", th$dev_warning),
             if (theory[i]) "note" else "warning",
             sprintf("%s: the commitment (%s, %s) lies %.1f predictive SDs %s the random-effects mean of the %d %s (%s; %s).%s",
                     fd$relation[i], decimals(fd$delta[i], 3), name(i),
                     a, if (fd$dev[i] > 0) "above" else "below",
                     fd$k_later[i], later, decimals(fd$later_mean[i], 3),
                     if (is.na(fd$dev_tau[i])) "their tau is 0" else sprintf("%.1f tau units", fd$dev_tau[i]),
                     if (theory[i]) " For a theory-derived value this is a finding, not a violation." else
                       sprintf(" An empirical founder this far out is not exchangeable with later estimates (different scale, population or era%s).",
                               if (no_et) "; effect_type unknown" else "")))
      }
      if (!any(abs(fd$dev_z) > th$dev_warning))
        flag(A, "founder_deviation", "program", NA, "max_abs_dev_z", max(abs(fd$dev_z)),
             sprintf("|dev_z| <= %s", th$dev_warning), "ok",
             sprintf("Every commitment lies within %s predictive SDs of its later evidence.", th$dev_warning))
    }
    off <- which(!is.na(fd$p_off) & !duplicated(fd$.test))
    if (!length(off)) {
      skip(A, "commitment_off", sprintf("No commitment could be tested against the mean of its later estimates. The test needs later estimates from 3 or more %s whose means differ, and a commitment that is not itself an estimate from the data.",
                                        w$clusters))
    } else {
      named <- vapply(off, name, "")
      bad <- off[fd$p_holm[off] < .05]
      bad <- bad[order(fd$p_holm[bad], fd$p_off[bad])]
      how <- sprintf("t test of one mean per %s%s", w$cluster,
                     if (length(off) > 1L) sprintf(", p corrected for %d commitments", length(off)) else "")
      lowest <- min(fd$p_holm[off])
      flag(A, "commitment_off", "program", NA, "p", lowest, "p >= 0.05", if (length(bad)) "note" else "ok",
           if (!length(bad)) sprintf("The mean of the later estimates rejects none of %d commitment(s) (%s, smallest p = %s).",
                                     length(off), how, chk_pf(lowest)) else
             sprintf("The mean of the later estimates rejects %d of %d commitment(s) (%s): %s. This is a result, not a violated assumption. Judge the size of the miss too.",
                     length(bad), length(off), how,
                     chk_list(sprintf("%s: commitment %s (%s), mean %s [%s, %s] from %d %s, p = %s", fd$relation[bad], decimals(fd$delta[bad], 3),
                                      named[match(bad, off)], decimals(fd$source_mean[bad], 3), decimals(fd$source_lo[bad], 3),
                                      decimals(fd$source_hi[bad], 3), fd$sources[bad], w$clusters, chk_pf(fd$p_holm[bad])), 3L)))
    }
    # Each of the two checks has its own minimum, so the table must not leave
    # out relations that one of them admits
    tp <- check_trend_table(cf$evidence, aux, min(th$min_k_trend, th$min_k_trend_flag, th$min_k_pet),
                            th$min_k_pet)
    out$trend <- tp
    # min_k_trend_flag counts the sources that stand in a pair
    enough <- ceiling(th$min_k_trend_flag / 2)
    paired <- sprintf("%.0f or more pairs of an early and a late %s", enough, w$cluster)
    t10 <- if (is.null(tp)) NULL else tp[tp$pairs >= enough, , drop = FALSE]
    R <- NROW(t10)
    if (!R) {
      most <- if (!is.null(tp)) tp[order(-tp$pairs, -tp$sources)[1L], ]
      skip(A, "trend", paste0(sprintf("No relation has %s and estimates from 3 or more years", paired),
                              if (!is.null(most)) sprintf(" (the most: %d pair(s) from %d %s(s) in %s)", most$pairs, most$sources,
                                                          w$cluster, most$relation), "."))
    } else {
      hit <- which(t10$pair_trend_p < th$trend_p)
      for (i in hit)
        flag(A, "trend", "relation", t10$relation[i], "pair_trend_per_decade", t10$pair_trend_per_decade[i],
             sprintf("p >= %s (warning below %s/%d)", th$trend_p, th$trend_p, R),
             if (t10$pair_trend_p[i] < th$trend_p / R) "warning" else "note",
             sprintf("%s: estimates drift %s%s per decade (%d pairs of an early and a late %s, p = %s); both forecasters assume a stable target.",
                     t10$relation[i], if (t10$pair_trend_per_decade[i] >= 0) "+" else "",
                     decimals(t10$pair_trend_per_decade[i], 3), t10$pairs[i], w$cluster, chk_pf(t10$pair_trend_p[i])))
      if (!length(hit))
        flag(A, "trend", "program", NA, "relations", 0, sprintf("p >= %s", th$trend_p), "ok",
             sprintf("No drift over time was found (p >= %s) in %d relation(s) with %s. With few pairs the test finds only strong drift.",
                     th$trend_p, R, paired))
    }
    pe <- if (is.null(tp)) NULL else tp[tp$k >= th$min_k_pet & !is.na(tp$pet_p), , drop = FALSE]
    if (!NROW(pe)) {
      skip(A, "pet", sprintf("PET: no relation has %d or more estimates from 3 or more years with 3 or more different SEs.",
                             th$min_k_pet))
    } else {
      flag(A, "pet", "program", NA, "min_p", min(pe$pet_p), "descriptive", if (any(pe$pet_p < .05)) "note" else "ok",
           sprintf("PET slopes (random-effects weights, %d relation(s) with k >= %d): %d with p < .05 (smallest p %s). Chance alone gives one or more in about %.0f%% of programs with %d such relation(s). Descriptive only: %s.%s",
                   nrow(pe), th$min_k_pet, sum(pe$pet_p < .05), chk_pf(min(pe$pet_p)), 100 * (1 - .95^nrow(pe)), nrow(pe),
                   if (cf$class == "qtp_fit") "if the rows are meta-analyses, their SEs depend on the number of studies, and this is no check of small studies" else
                     "a small-study check",
                   # The SE of a raw correlation depends on its estimate (studies/reference-forms)
                   if (cf$scale$scale != "r") "" else
                     sprintf(" The estimates are %s, whose SE depends on the correlation itself: that alone can give a finding or hide one, so use Fisher z here (see ?qtp_fisher_z).",
                             if (cf$scale$assumed) "read as raw correlations (every estimate and commitment lies in (-1, 1))" else "raw correlations")))
    }
    line_of <- "Selection near the line of significance: "
    if (!opt$single_studies) {
      skip(A, "significance_line", paste0(line_of, "for single studies only. If every row is one study, set single_studies = TRUE in qtp_check()."))
    } else if (cf$scale$scale == "r") {
      skip(A, "significance_line", paste0(line_of, "not for raw correlations. Use Fisher z (see ?qtp_fisher_z).",
                                          if (cf$scale$assumed) " If these are no correlations, name their metric in a metric column."))
    } else {
      e <- cf$evidence
      # An average of several effects has no published test of its own
      averaged <- if (is.null(e$effects)) rep(FALSE, nrow(e)) else !is.na(e$effects) & e$effects > 1
      # The study that gave the commitment may be known because it was significant
      study <- function(d) paste(d$relation, d$source_id, sep = "\r")
      founder <- !averaged & study(e) %in% study(rows)[rows$same_source %in% TRUE]
      # Relations with 5 or more such estimates and commitments of one direction
      dir <- vapply(split(sign(s$delta), s$relation), function(v) if (length(unique(v)) == 1L) v[1L] else 0, 0)
      dir <- unname(dir[as.character(e$relation)])
      use <- !is.na(dir) & dir != 0 & !averaged & !founder
      use <- use & e$relation %in% names(which(table(e$relation[use]) >= 5L))
      total <- length(unique(e$relation))
      out_of <- total - length(unique(e$relation[use]))
      left <- c(if (out_of) sprintf("%d of %d relations (fewer than 5 estimates, or commitments that are missing, 0 or of both signs)", out_of, total),
                if (any(averaged)) sprintf("%d samples whose estimate averages several effects", sum(averaged)),
                if (any(founder)) sprintf("%d estimate(s) from studies that a commitment was taken from", sum(founder)))
      left <- if (length(left)) sprintf(" Left out: %s.", paste(left, collapse = "; ")) else ""
      ln <- if (any(use)) check_significance_line(dir[use] * e$estimate[use], e$se[use], e$relation[use], e$source_id[use])
      if (isTRUE(ln$at_limit > 0))
        left <- paste0(left, sprintf(" Not counted: %d result(s) within .03 of z = 1.96 or 2.58, because an estimate computed from \"p < .05\" or \"p < .01\" lies there.", ln$at_limit))
      if (is.null(ln)) {
        skip(A, "significance_line", paste0(line_of, "no relation can be used.", left))
      } else if (ln$hidden) {
        skip(A, "significance_line", paste0(line_of, sprintf("among the %d results within 1 of z = 1.96, %d pairs from different sources have the same z, more than chance and the decimals explain. Probably values were rounded before they were converted, or one result stands under several sources. The test could take this for selection. Use three or more decimals at every step.",
                                                             ln$above + ln$below, ln$same), left))
      } else if (is.na(ln$p)) {
        skip(A, "significance_line", paste0(line_of, sprintf("too few results to test (%d within 1 of z = 1.96).", ln$above + ln$below), left))
      } else {
        flag(A, "significance_line", "program", NA, "p", ln$p, "p >= 0.05", if (ln$p < .05) "note" else "ok",
             paste0(sprintf("Within 1 of z = 1.96, %d results lie just above the line of significance (about %.0f expected without selection) and %d just below it: %s (p = %s). ",
                            ln$above, ln$expected, ln$below, if (ln$p < .05) "more above than expected" else "no clear excess above", chk_pf(ln$p)),
                    if (ln$p < .05) "Selective publication can cause this. So can stopping once a result is significant, and some ways of entering or rounding results (see ?qtp_check). Chance alone does it in up to 7 of 100 records." else
                      paste("This does not show that the record is complete.",
                            # Too high for typed correlations (studies/sim27-converted-results)
                            if (is.na(ln$power)) "How often this test would find strong selection is not stated, because that calculation is not reliable for correlations with few decimals." else
                              sprintf("If only 1 in 5 results below the line were published, this test would find it in %s of such records, provided that the estimates and SEs are those of the published tests.",
                                      if (ln$power > .99) "more than 99%" else sprintf("at least about %.0f%%", 100 * ln$power))),
                    left))
      }
    }
    lb <- check_label_table(rows)
    out$labels <- lb
    cd <- lb$label[lb$case_duplicate]
    nd <- lb$label[lb$normalized_duplicate]
    # Labels with the same key belong together; groups are separated by ";"
    same_key <- function(label, key, sep)
      paste(vapply(split(label, factor(key, levels = unique(key))), paste, "", collapse = sep), collapse = "; ")
    if (length(cd))
      flag(A, "labels_case", "label", same_key(cd, tolower(cd), " / "), "labels", length(cd), "0", "warning",
           sprintf("Labels differing only in case are scored as separate relations: %s.",
                   same_key(cd, tolower(cd), " vs ")))
    if (length(nd))
      flag(A, "labels_case", "label", same_key(nd, chk_label_key(nd), " / "), "labels", length(nd), "0", "warning",
           sprintf("Labels differing only in punctuation or spacing are scored as separate relations: %s.",
                   same_key(nd, chk_label_key(nd), " vs ")))
    if (!length(cd) && !length(nd))
      flag(A, "labels_case", "program", NA, "labels", 0, "0", "ok",
           "No two labels differ only in case or punctuation.")
    vv <- lb[!is.na(lb$variant_of), , drop = FALSE]
    flag(A, "labels_variants", "program", NA, "labels", nrow(vv), "0 scored",
         if (!nrow(vv)) "ok" else if (any(vv$scored > 0)) "warning" else "note",
         if (!nrow(vv)) "No label extends another label." else
           sprintf("%d labels look like subgroup or moderator variants of another label (%d rows, %d scored), e.g. %s.",
                   nrow(vv), sum(vv$rows), sum(vv$scored),
                   chk_list(paste0(vv$label, " (of ", vv$variant_of, ")"), 3L)))
    flag(A, "labels_single", "program", NA, "labels", sum(lb$single_row), "descriptive",
         if (any(lb$single_row)) "note" else "ok",
         sprintf("%d of %d labels have a single row (%d of them scored).", sum(lb$single_row), nrow(lb),
                 sum(lb$single_row & lb$scored > 0)))
    if ("original_metric" %in% names(s)) {
      conv <- tolower(trimws(as.character(s$original_metric))) %in% c("d", "g", "smd", "or", "logor", "lnor")
      if ("se_checked" %in% names(s)) conv <- conv & !(s$se_checked %in% c(TRUE, "TRUE", "true", 1))
      flag(A, "converted_rows", "program", NA, "rows", sum(conv), "0", if (any(conv)) "note" else "ok",
           sprintf("%d scored row(s) were converted from d/g/OR; their SEs must be on the r scale too.", sum(conv)))
    }
    if (cf$class == "qtp_review_fit") {
      pub <- cf$published
      if (is.data.frame(pub) && all(c("review_id", "relation", "discrepancy_se_units") %in% names(pub))) {
        big <- pub[!is.na(pub$discrepancy_se_units) & abs(pub$discrepancy_se_units) > 2, , drop = FALSE]
        for (i in seq_len(nrow(big)))
          flag(A, "published_vs_recomputed", "review", paste(big$review_id[i], big$relation[i]),
               "discrepancy_se_units", big$discrepancy_se_units[i], "|discrepancy| <= 2 published SEs",
               "warning", sprintf("%s %s: the published estimate differs from the pool of its members in the data by %.1f published SEs; check membership, metric or corrections.",
                                  big$review_id[i], big$relation[i], big$discrepancy_se_units[i]))
        none <- pub[is.na(pub$discrepancy_se_units), , drop = FALSE]
        if (nrow(none) == nrow(pub)) {
          skip(A, "published_vs_recomputed",
               "No published estimate was compared with the pool of its members: no review has a published estimate and SE as well as members in the data.")
        } else if (!nrow(big)) {
          flag(A, "published_vs_recomputed", "program", NA, "reviews", 0, "|discrepancy| <= 2 published SEs", "ok",
               if (!nrow(none))
                 "Every published estimate agrees with the pool of its members in the data within 2 published SEs." else
                 sprintf("%d of %d published estimates agree with the pool of their members in the data within 2 published SEs; the others have no members in the data, or no published estimate or SE, and were not compared: %s.",
                         nrow(pub) - nrow(none), nrow(pub), chk_list(paste(none$review_id, none$relation))))
        }
      } else {
        skip(A, "published_vs_recomputed", "fit$reviews has no discrepancy_se_units column.")
      }
    }
  }

  # ---------------------------------------------------------------- influence
  if (run("influence")) {
    A <- "influence"
    inf <- check_influence_tables(s, cf$units)
    out$influence <- inf$summary
    out$influence_units <- inf$units
    for (sc in c("skill_crps", "skill_log", "z")) {
      for (u in names(cf$units)) {
        chk <- paste0("influence_", u)
        x <- if (is.null(inf$summary)) NULL else
          inf$summary[inf$summary$score == sc & inf$summary$unit_type == u, , drop = FALSE]
        if (!NROW(x)) {
          skip(A, chk, if (sc != "z" && !nrow(sk))
            sprintf("%s: no rows with skill (no reference forecast).", sc) else
              sprintf("%s: fewer than two rows with a value.", sc))
          next
        }
        if (is.na(x$top_unit)) {
          skip(A, chk, sprintf("%s: fewer than two %s units, so leaving one out is undefined.", sc, u))
          next
        }
        big <- isTRUE(abs(x$top_shift_se) > th$infl_se)
        flip <- x$n_sign_flip > 0
        strong <- x$max_flip_strength
        strong_flip <- flip && isTRUE(strong >= th$flip_warning)
        # Units without which only one cluster is left: their shift has no SE
        ut <- inf$units[inf$units$score == sc & inf$units$unit_type == u, , drop = FALSE]
        no_se <- is.na(ut$se_without)
        flips <- if (flip) paste0("; the sign flips without ", x$sign_flip_units) else ""
        # Values in the units of the estimates can be very small
        v <- if (sc == "skill_crps") function(x) decimals(x, 4) else function(x) chk_f(x, 4)
        range <- sprintf("range over %ss %s to %s", u, v(x$min_without), v(x$max_without))
        if (all(no_se)) {
          only <- sprintf("the rows left come from one %s, so the shift has no SE", w$cluster)
          if (strong_flip)
            flag(A, chk, u, x$sign_flip_units, paste0("flip_strength_", sc), strong,
                 sprintf("no sign flip with |mean| / SE >= %s", th$flip_warning),
                 if (u == cf$group_unit) "note" else "warning",
                 sprintf("%s: the mean (%s, SE %s) changes its sign without %s (%s). Without it, %s.",
                         sc, v(x$mean), v(x$se_cr2), x$sign_flip_units, range, only)) else
            skip(A, chk, sprintf("%s: the influence of one %s was not judged: without it, %s (mean %s; %s%s).",
                                 sc, u, only, v(x$mean), range, flips))
          next
        }
        without <- ut$mean_without[match(x$top_unit, ut$unit)]
        moves <- if (is.infinite(x$top_shift_se))
          sprintf("%s: without the %s %s, the %s left all have the same mean (%s), so no SE measures the shift of the mean (%s, SE %s; %s)",
                  sc, u, x$top_unit, w$clusters, v(without), v(x$mean), v(x$se_cr2), range) else
          sprintf("%s: dropping one %s moves the mean (%s, SE %s) by at most %.2f SE (%s: mean without it %s, SE %s; %s)",
                  sc, u, v(x$mean), v(x$se_cr2), abs(x$top_shift_se), x$top_unit, v(without),
                  v(x$top_se_without), range)
        sev <- if (big || strong_flip) "warning" else "ok"
        if (u == cf$group_unit && sev != "ok") sev <- "note"
        # A pass needs the largest shift to have been judged
        if (sev == "ok" && any(no_se) && max(abs(ut$shift[no_se])) > max(abs(ut$shift[!no_se]))) sev <- "note"
        flag(A, chk, u, x$top_unit, paste0("shift_se_", sc), x$top_shift_se,
             sprintf("|shift| <= %s SE(without), no sign flip", th$infl_se), sev,
             paste0(moves, flips, if (any(no_se))
               sprintf("; not judged in SE units, because the rows left come from one %s: %s", w$cluster,
                       chk_list(sprintf("%s (mean without it %s)", ut$unit[no_se], v(ut$mean_without[no_se])))),
               "."))
      }
    }
    sl <- if (is.null(inf$summary)) NULL else inf$summary[inf$summary$score == "skill_log", , drop = FALSE]
    if (!NROW(sl)) {
      skip(A, "skill_log_tails", if (nrow(sk)) "Fewer than two rows with skill_log." else
        "No rows with skill_log.")
    } else {
      sl <- sl[1L, ]
      apart <- isTRUE(abs(sl$mean - sl$median) > sl$se_cr2)
      tails <- apart || sign(sl$mean) != sign(sl$median)
      flag(A, "skill_log_tails", "program", NA, "mean_minus_median", sl$mean - sl$median,
           "same sign and |mean - median| <= 1 SE", if (tails) "note" else "ok",
           sprintf("skill_log: mean %.3f, median %.3f, 10%% trimmed mean %.3f.%s", sl$mean, sl$median,
                   sl$trimmed10, if (apart) " Its mean is driven by tails; report both, next to skill_crps." else if (tails)
                     " Mean and median do not have the same sign but are within 1 SE of each other, so the direction of log skill is unclear." else ""))
    }
  }

  # ---------------------------------------------------------------- hq
  if (run("hq")) {
    A <- "hq"
    hq <- if (cf$hq) check_hq_tables(cf, aux) else NULL
    if (is.null(hq)) {
      skip(A, "hq", if (cf$hq) "No evidence-against-zero (HQ/TQ) scores in this fit." else
        "Study-level fits have no evidence-against-zero (HQ/TQ) scores.")
    } else {
      h <- hq$summary
      out$hq <- h
      freq <- cf$framework %in% c("both", "signed")
      if (freq) {
        flag(A, "hq_dead_zone", "program", NA, "dead_share", h$dead_share, sprintf("<= %s", th$hq_dead),
             if (h$dead_share > th$hq_dead) "note" else "ok",
             sprintf("Wald decisions: %d corroborate, %d disconfirm, %d (%s) in the dead zone.",
                     h$witte_corroborate, h$witte_disconfirm, h$witte_dead, chk_pct(h$dead_share)))
        ch <- h$fit_tau_changed / h$n
        flag(A, "hq_tau_decisions", "program", NA, "changed_share", ch, sprintf("<= %s", th$hq_changed),
             if (ch > th$hq_changed) "warning" else "ok",
             sprintf("HQ assumes no heterogeneity. With the fit's tau in both hypotheses, %d of %d decisions change (%d / %d / %d corroborate / disconfirm / dead zone; with %s tau %d change). %d rows corroborate although |z| > 1.96.",
                     h$fit_tau_changed, h$n, h$fit_tau_corroborate, h$fit_tau_disconfirm, h$fit_tau_dead,
                     aux, h$aux_tau_changed, h[["corroborate_but_z_gt_1.96"]]))
        # The 5 largest of n rows hold at least 5/n, the share of 5 equal rows,
        # so a cut-off of 5/n or less is passed whatever the rows are: with the
        # default .50 up to 10 rows, and with .25 up to 20
        equal <- min(5, hq$n_hq) / hq$n_hq
        top <- max(h$top5_abs_share, h$hq_unscaled_top5_abs_share)
        if (!hq$n_hq) {
          skip(A, "hq_concentration", "HQ is 0 in every scored row (no row corroborates or disconfirms), so there is no TQ to hold.")
        } else if (equal >= th$hq_top5_warning) {
          skip(A, "hq_concentration", sprintf(
            "Only %d scored row(s) have an HQ other than 0. The 5 largest of so few rows hold %s of TQ whatever their values, so concentration was not checked%s.",
            hq$n_hq, if (hq$n_hq <= 5) "all" else sprintf("at least 5/%d", hq$n_hq),
            if (th$hq_top5_warning > 0)
              sprintf(" (it takes at least %.0f such rows)", floor(5 / th$hq_top5_warning) + 1) else ""))
        } else {
          flag(A, "hq_concentration", "program", NA, "top5_abs_share", top,
               if (equal < th$hq_top5_note) sprintf("<= %s ok, <= %s note", th$hq_top5_note, th$hq_top5_warning) else
                 sprintf("<= %s", th$hq_top5_warning),
               if (top > th$hq_top5_warning) "warning" else
                 if (top > th$hq_top5_note && equal < th$hq_top5_note) "note" else "ok",
               sprintf("The 5 largest of the %d rows with an HQ other than 0 hold %s of variance-scaled TQ and %s of unscaled HQ (absolute values; 5 equal rows would hold %s). Signed TQ is %.2f.",
                       hq$n_hq, chk_pct(h$top5_abs_share), chk_pct(h$hq_unscaled_top5_abs_share), chk_pct(equal),
                       h$tq_signed))
        }
      } else {
        for (k in c("hq_dead_zone", "hq_tau_decisions", "hq_concentration"))
          skip(A, k, "evidence = 'bayes': the HQ/TQ scores are not reported.")
      }
      if (cf$framework %in% c("both", "bayes")) {
        flag(A, "hq_bf_tau", "program", NA, "bf_misleading", h$bf_misleading, "0",
             if (h$bf_misleading > 0) "note" else "ok",
             sprintf("%d Bayes factors favor delta although the estimate is closer to zero; with tau in both hypotheses, %d do (median log BF %.1f vs %.1f).",
                     h$bf_misleading, h$bf_tau_misleading, h$median_log_bf, h$median_log_bf_tau))
      } else {
        skip(A, "hq_bf_tau", "evidence = 'signed': Bayes factors are not reported.")
      }
      if (freq) {
        hs <- se_round$hq_share
        if (is.na(hs)) skip(A, "hq_se_rounding", "HQ is 0 in every scored row, so no row holds a share of it.") else
          flag(A, "hq_se_rounding", "program", NA, "hq_share", hs, sprintf("<= %s", th$se_hq_share),
               if (hs > th$se_hq_share) "warning" else "ok",
               sprintf("Rows whose SE could be off by %s or more from CI rounding hold %s of unscaled HQ (absolute values).",
                       chk_pct(th$se_rel_err, 0), chk_pct(hs)))
      } else {
        skip(A, "hq_se_rounding", "evidence = 'bayes': the HQ/TQ scores are not reported.")
      }
    }
  }

  out$flags <- data.frame(
    assumption = factor(vapply(found, `[[`, "", "assumption"), names(check_assumption_labels)),
    check = vapply(found, `[[`, "", "check"),
    scope = vapply(found, `[[`, "", "scope"),
    id = vapply(found, function(f) f$id, NA_character_),
    statistic = vapply(found, function(f) f$statistic, NA_character_),
    value = vapply(found, function(f) f$value, NA_real_),
    threshold = vapply(found, function(f) f$threshold, NA_character_),
    severity = factor(vapply(found, `[[`, "", "severity"), check_severity_levels, ordered = TRUE),
    untested_cutoff = vapply(found, `[[`, NA, "untested_cutoff"),
    message = vapply(found, `[[`, "", "message"), stringsAsFactors = FALSE)
  out$settings <- list(B = opt$B, seed = seed, aux_tau = aux, level = opt$level, fit_class = cf$class,
                       tau = cf$mode, tau_method = method, n_scored = nrow(s), n_skill = nrow(sk),
                       clusters = length(unique(s$.cluster)), relations = length(unique(s$.group)),
                       checks = opt$checks, thresholds = th, scale = cf$scale$scale, words = w)
  # Keep every table name, with NULL for checks that were skipped or not run.
  structure(lapply(stats::setNames(nm = check_result_names), function(k) out[[k]]), class = "qtp_check")
}

check_se_rounding <- function(rows, s, th) {
  u <- rows[!is.na(rows$estimate) & !is.na(rows$se), , drop = FALSE]
  hit <- Reduce(`|`, lapply(c(3.92, 2 * stats::qnorm(.975)), function(m) {
    x <- u$se * m / .01
    # An interval of width 0 is none, so small SEs do not count
    round(x) >= 1 & abs(x - round(x)) < 1e-4
  }))
  rel <- (.01 / 3.92) / u$se
  big <- hit & rel >= th$se_rel_err
  hq_share <- NA_real_
  if ("hq_signed" %in% names(s)) {
    # Absolute values: signed ones can cancel. NA when every HQ is 0.
    h <- abs(s$hq_signed)
    ok <- !is.na(h)
    if (any(h[ok] > 0)) hq_share <- sum(h[ok & s$.row %in% u$.row[big]]) / sum(h[ok])
  }
  data.frame(rows = nrow(u), rounded = sum(hit), share = if (nrow(u)) mean(hit) else NA_real_,
             rel_err_25 = sum(big), scored_rel_err_25 = sum(u$.scored[big]), hq_share = hq_share)
}

check_implied_n <- function(cf, th, flag, skip) {
  A <- "integrity"
  scale <- cf$scale$scale
  u <- cf$rows[!is.na(cf$rows$estimate) & !is.na(cf$rows$se), , drop = FALSE]
  if (!scale %in% c("r", "fisher_z") || !nrow(u)) {
    skip(A, "implied_n", sprintf("Not a correlation or Fisher z scale (%s): implied sample sizes were not checked.%s",
                                 cf$scale$why, chk_scale_advice(cf$scale, c("r", "fisher_z"))))
    return(NULL)
  }
  implied <- function(x) if (scale == "r") ((1 - x$estimate^2) / x$se)^2 + 1 else 1 / x$se^2 + 3
  N <- implied(u)
  small <- u[N < th$implied_n_min, , drop = FALSE]
  q <- stats::quantile(N, c(0, .05, .5, .95, 1), names = FALSE)
  ncol <- cf$n_col
  over <- NULL
  text <- character()
  compared <- FALSE
  if (!is.null(ncol)) {
    # The reported N is compared with the SE of the rows that carry it: for
    # a review fit, each effect row of the samples sheet when the sheet has
    # the column (a composite's SE is not that of one effect).
    nu <- cf$n_rows %||% cf$rows
    nu <- nu[!is.na(nu$estimate) & !is.na(nu$se), , drop = FALSE]
    reported <- chk_number(nu[[ncol]])
    compared <- any(!is.na(reported))
    nu$.label <- paste(nu$source_id, nu$relation)
    if (isTRUE(cf$n_sheet) && nrow(nu)) nu$.label <- paste0(nu$.label, " (samples row ", nu$.row, ")")
    over <- nu[!is.na(reported) & implied(nu) > th$implied_n_ratio * reported, , drop = FALSE]
    text <- chk_not_number(nu[ncol])
    text <- paste0(nu$.label, " ('", text, "')")[!is.na(text)]
  }
  formula <- if (scale == "r") "((1 - r^2)/SE)^2 + 1" else "1/SE^2 + 3"
  head <- sprintf("Implied N from %s: median %.0f, 95th percentile %.0f.", formula, q[3L], q[4L])
  if (nrow(small))
    flag(A, "implied_n", "program", NA, "rows_N_lt_min", nrow(small), sprintf("implied N >= %s", th$implied_n_min),
         "warning", sprintf("%s %d row(s) imply fewer than %s participants: %s.", head, nrow(small),
                            th$implied_n_min, chk_list(paste(small$source_id, small$relation))))
  if (NROW(over))
    flag(A, "implied_n", "program", NA, "rows_N_gt_ratio", nrow(over),
         sprintf("implied N <= %s x reported %s", th$implied_n_ratio, ncol), "warning",
         sprintf("%s %d row(s) have an SE smaller than their reported %s allows (implied N more than %s times it): %s.",
                 head, nrow(over), ncol, th$implied_n_ratio, chk_list(over$.label)))
  if (length(text))
    flag(A, "implied_n", "program", NA, "not_a_number", length(text), "0", "note",
         sprintf("%s %d row(s) have a reported %s that is not a number, so it was not compared: %s. Enter a plain number (1200, not 1,200), or leave the cell blank.",
                 head, length(text), ncol, chk_list(text)))
  if (!nrow(small) && !NROW(over) && !length(text))
    flag(A, "implied_n", "program", NA, "rows_N_lt_min", 0, sprintf("implied N >= %s", th$implied_n_min), "ok",
         sprintf("%s No row implies fewer than %s participants%s.", head, th$implied_n_min,
                 if (compared) sprintf(" or more than %s times its reported %s", th$implied_n_ratio, ncol) else ""))
  data.frame(q0 = q[1L], q05 = q[2L], q50 = q[3L], q95 = q[4L], q100 = q[5L], rows_lt_10 = nrow(small),
             rows_gt_2x = if (is.null(over)) NA_integer_ else nrow(over))
}
