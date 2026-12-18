# A priori precision as a rule for when a benchmark is established (2026-12-11)

**Status: literature check done; no method decision; the simulation below has not been run.**

The question: could Trafimow's a priori procedure (APP) give qtpR an extra way to choose the starting point, by fixing the benchmark only once the founding evidence is precise enough? This page records what a verified literature search found, how such a rule could fit the package, and a simulation design that would test it. It adds to [the literature record](literature-2026-12-11.md).

**How it was checked.** Four searchers covered the APP papers, guidance on choosing the precision f, precision-based planning outside the APP, and rules for when cumulative evidence suffices. Two checkers then tried to refute each of the 114 source claims against the sources they could open. Both upheld 106. The other 8 were overstated in a detail (listed at the end), and the text below uses the corrected readings. Several sources are closed access and were checked from abstracts or from later restatements only; the text says so where it matters. Calculations marked "ours" are arithmetic done for this check, not published results.

## Bottom line

An APP-based start is feasible only as an opt-in minimum-information rule. Taken literally, with sampling error only and the single-study Fisher-z arithmetic n >= (z_c/f)^2 + 3, it changes almost nothing for meta-analytic founders: they pass any conventional f. The only published correlation APP works on a different, relative chi-squared scale and was never meant for pooled evidence.

A useful version has to be heterogeneity-aware, k >= z_c^2 (tau^2 + v)/f^2 with a planning tau fixed in advance. At that point it is closer to TSA's heterogeneity-adjusted information size than to the APP, and it should be described and cited that way, as an a priori (f, c) precision rule extended to random effects.

Neither the literature nor Trafimow supports a default f. Make f (and c) required, and report each founder's achieved f in qtp_check.

It does not cure the significance-filter decline. It only stops the benchmark being fixed while tau/k noise is large, and it costs evaluation rows. Whether it improves benchmark error, spurious decline and trajectory classification enough to justify that cost is an empirical question for the simulation below. No method decision should be made before it is run.

## What Trafimow says about choosing f

The recollection that Trafimow leaves the choice of f to the researcher is correct and still holds. In every APP paper checked, the researcher chooses f and c, and Trafimow has never given a derived or field-independent rule. What changed later is that he explicitly refused fixed cutoffs and handed the choice to research communities. He did not replace it with a rule.

Sequence:
- **Trafimow & MacDonald (2017):** the researcher sets f and c, and no defaults are given. The worked example uses f = .3 and c = .95. f = .1 is called impressive precision in passing. Figure 1 spans f = .01 to .5; Figures 2 to 4 span f = .1 to .5 with c from .65 to .95.
- **Trafimow (2017, EPM 77(5)):** illustrative cutoffs taken from where the second derivative of N(f) = (z/f)^2 becomes steep: f = .21 (internet surveys, N = 87), .26 (lab experiments, N = 57) and .39 (special populations, N = 25), all at 95%. He says not to take them too seriously, that areas should agree on cutoffs if they turn out to be needed, and that he will not impose 95%.
- **Trafimow (2018, Phil Psych):** the informal labels, .1 or less 'excellent' and .4 'poor', known through Trafimow & Myuz (2019) and Trafimow (2019). Tong et al. (2022) restate .10 and .20 at .95 as excellent and good, and say the labels could change with context.
- **Trafimow & Myuz (2019):** call such designations arbitrary.
- **Trafimow (2019, Econometrics, section 3.7):** argues against publication cutoffs for f or c. He prefers graduated verbal labels that may legitimately differ by field (.40 could be poor in one area and acceptable in another), worked out by the field rather than imposed from outside. Footnote 19 says the 2018 labels should not be taken very seriously.
- **2020 to 2026 group papers** (Tong et al. 2022; Hu et al. 2024; Trafimow, Wang & Wang 2021; Trafimow et al. 2024 abstract) still treat f as researcher-specified.

Not checked: the 2023 Routledge chapter beyond its abstract, the full text of Trafimow et al. (2024), and the 2026 Elgar chapter on replication. Whether any of these says more is unknown.

Two further points:
- The meaning of f changes across extensions: SD units for means, a relative chi-squared band for the correlation APP, and an F-distributed quadratic form for regression (Tong et al. 2022). The SD-unit ladder therefore does not transfer to a correlation delta.
- The AIPE literature has the same gap. The width is chosen by the researcher. Kelley & Maxwell (2003) are reported to call the choice not obvious and to recommend sensitivity analysis (their full text was not checked), and Calin-Jageman & Cumming (2019) give no fixed target. Lakens (2022) says no literature helps choose the width and suggests a field norm. Schönbrodt & Perugini justify w = .10 only by Cohen's 'small'.

No default f is warranted by the literature. c = .95 is only a convention.

## Is there an a priori procedure for correlations?

There is one, but it is not the formula the simple arithmetic suggests. In 2019 Trafimow wrote that APP equations for correlations did not yet exist (Trafimow 2019, Econometrics). The same group then published one: Wang, Wang, Trafimow, Li, Hu & Rodriguez, a chapter online in November 2020 and in print in 2021, which their later papers describe as working under normality (Wang et al. 2026, JSTP). A sequel covers multivariate skew-normal populations, but only its title and venue were confirmed (Wang et al. 2022). The original chapter was not read, and it has no public abstract.

The only published statement of its formula is the group's own restatement in Wang, Li, Trafimow, Wang & Tong (2025, Thailand Statistician, eq. 11). It finds the smallest n at which the chi-squared probability (n-1 df) between (n-1)(1+f1) and (n-1)(1+f2) reaches c, with max(|f1|, f2) <= f. Three consequences:
- It is a relative (multiplicative) band on a variance-like quantity.
- rho does not appear.
- It is not a Fisher-z formula.
Taken literally (our calculation), it gives n = 769 at f = .10 and n = 192 at f = .20, both at c = .95. That is about twice the Fisher-z n, which is what you would expect if the bounded quantity has variance near 2/(n-1). Caveats: eq. 11 is printed word for word like the same paper's skew-normal shape-parameter equation (eq. 8), so a transcription error cannot be ruled out, and it is unknown whether the condition bounds r itself.

The simple arithmetic (ours, not a published APP): on Fisher z the SE is about 1/sqrt(n-3), so P(|z_hat - zeta| <= f) >= c needs n >= (z_c/f)^2 + 3. At c = .95:

| f | n |
|---|---|
| .20 | 100 |
| .15 | 174 |
| .10 | 388 |
| .075 | 686 |
| .05 | 1,540 |

In the r range .0 to .3, a z unit is almost an r unit. If closeness is instead put on the r scale (|r - rho| <= f), n depends on rho: f = .10, c = .95 gives 378, 355, 320, 273 and 219 for rho = .1 to .5 (our calculation via Fisher z).

That r-scale version is the same as fixed-n AIPE with a full CI width of 2f (Kelley, Maxwell & Rausch 2003; Kelley & Maxwell 2003; Bonett & Wright 2000; Moinester & Gottfried 2014). The equivalence is a searcher's construction, not the published APP. Related published figures:
- Maxwell, Kelley & Rausch (2008): about 1,500 for ±.05.
- Schönbrodt & Perugini (2013, corrected 2018): their stricter rule requires that the estimate never leaves the corridor again. Since the corrigendum the corridor is in the r metric. For rho = .2 and w = .10 it needs about 238 at 80% and 446 at 95%.
- Delfin (2023): the fixed-n probability version of that corridor needs about 158 at 80%.
- Kretzschmar & Gignac (2019): latent correlations with reliability .70 need about 490 at 80% and 930 at 95%.
- Kelley, Darku & Chattopadhyay (2019): a sequential, distribution-free AIPE stopping rule for r. It does not build on or cite the APP.

## Is there one for meta-analytic estimates or accumulating evidence?

Nothing has been published. No APP paper targets a pooled fixed-effect or random-effects mean, and none deals with tau. The only random-effects APP found (Wang, Wang, Trafimow & Talordphop 2020, AJEB) targets the variance component of a one-way skew-normal ANOVA, not a pooled mean, and even that description rests on search summaries.

No APP paper applies the procedure to accumulating evidence:
- All of them plan a single study before data collection (Trafimow et al. 2024, Psych Methods; Trafimow 2023; Li et al. 2020).
- Trafimow, Wang & Wang (2021, Stats) plan an original study and a replication, both in advance, with joint probability c squared.
- Trafimow (2019, Econometrics) lets editors require that a finished sample be enlarged to meet a stricter f. That is a second stage driven by the specification, not a stopping rule driven by results.
- The a posteriori use (the f implied by a published n) has only been used to audit single studies (Trafimow & Myuz 2019; Trafimow, Hyman & Kostyk 2020; Wilson et al. 2022).
- Trafimow et al. (2018, Frontiers) call for inference from cumulative evidence but use the APP only within studies.
An APP start rule would therefore be a new construction.

Arithmetic: a fixed-effect pooled z has SE = 1/sqrt(sum(n_i - 3)), so the APP-style rule is sum(n_i - 3) >= (z_c/f)^2. That is a minimum total-N rule that depends only on sample sizes. A founding meta-analysis with sum(n - 3) = 2,000 is already at f of about .044 (c = .95), and 10,000 gives about .020, so it passes any conventional f (.20, .10, even .05 from about 1,537).

Under random effects, SE^2 = 1/sum(1/(v_i + tau^2)) >= tau^2/k, so the rule also requires k >= z_c^2 (tau^2 + typical v)/f^2. Required k at c = .95 (Wald, tau known):

| tau | f | k at n = 300 per study | k at n = 100 per study |
|---|---|---|---|
| .10 | .10 | 6 | 8 |
| .10 | .05 | 21 | 32 |
| .15 | .10 | 10 | 13 |

These figures are optimistic: they ignore that tau is estimated, and Hartung-Knapp/t intervals would need more.

In sim2 Study 2a (tau = .10, per-study n 60 to 400), the 'imprecise' founder has 3 samples with sum(n - 3) of about 680:
- It passes the fixed-effect rule at f = .10 in 96% of draws, yet its random-effects 95% half-width is about .14.
- A tau-aware rule at f = .10 needs k of about 6, so it would reject this founder.
- The 10-sample founder (half-width about .07) passes both rules.

Trial sequential analysis is the published method that builds heterogeneity into an information requirement:
- The required information size is inflated by the diversity D^2, which is never smaller than I^2 (Wetterslev et al. 2009).
- A minimum number of trials is also needed, the first integer above a constant times tau^2 (Wetterslev, Jakobsen & Gluud 2017).
- Kulinskaya & Wood (2014) give a minimum number of new trials, because inflating a single-trial size is not enough under random effects.
- Higgins, Whitehead & Simmonds (2011) update tau semi-Bayesianly from an informative prior.
All of these are testing criteria (power for an anticipated effect), not estimation-precision criteria. The closest estimation-type analogue is Thorlund et al. (2011): the information needed for the probability of overestimating by more than a set margin to fall below 10%, 5% or 1%. None of them corrects bias, and Wetterslev et al. (2017) say so explicitly.

## Is there a precedent for using precision to decide when a benchmark is set?

There is no precedent within the APP literature: no paper uses the APP to decide when accumulated evidence suffices or when to fix a benchmark (see app_for_meta_analysis). The closest precedents outside it come in four families:
1. **Sufficiency (information size).**
   - Pogue & Yusuf (1997) introduced the optimal information size for cumulative meta-analysis. Trial sequential analysis built on it (Wetterslev et al. 2008, 2009, 2017).
   - Monitoring boundaries removed interim false positives and important interim inaccuracies (Thorlund et al. 2009; Imberger et al. 2016).
   - The required information size depends on an anticipated effect, and the verdict changes a lot with that choice: 'firm evidence' in 61%, 33% or 73% of 79 significant meta-analyses (Brok et al. 2008).
   - Thorlund et al. (2011) is the nearest to 'establish when random error can no longer inflate the estimate much'. Overestimation risk is high at low information, falls steeply as information grows, and depends strongly on control risk, heterogeneity and the spread of trial sizes.
2. **Stability.**
   - Mullen et al. (2001) separate sufficiency from stability indicators.
   - Recursive cumulative meta-analysis tracks relative change (Ioannidis et al. 1999; Ioannidis & Lau 2001).
   - 'Exit' meta-analysis and the DAts index judge convergence (Abdulmajeed et al. 2024, 2025).
   - All of these are result-dependent triggers.
3. **Precision.**
   - Fixed-width sequential confidence intervals (Chow & Robbins 1965).
   - Sequential AIPE (Kelley et al. 2018, 2019).
   - Precision-based sequential experiments (Nordin & Schultzberg 2024, preprint).
   - All assume one homogeneous population, and none applies to cumulative meta-analysis.
4. **The corridor of stability** (Schönbrodt & Perugini 2013/2018; Titz 2022). It is derived a priori by simulation from w, the confidence level and rho, so it depends only on n, like the APP. It is a single-sample rule.

No method found sets a benchmark when a cumulative meta-analytic interval reaches a target width. That absence comes from the searchers' searches and could be incomplete.

## Related precision criteria and what early estimates look like

Every precision criterion needs a tolerance (Trafimow's f) and a probability (his c), and none derives the tolerance. Representative values for correlations:
- **APP-style Fisher z:** 388 at f = .10, c = .95.
- **r-scale absolute band (fixed-n AIPE equivalent):** 219 to 378 for rho = .5 to .1.
- **Corridor of stability, never leaving ±.10:** about 240 at 80% and 340 to 470 at 95%.
- **±.05 needs:** about 1,500 (Maxwell et al. 2008).
Unreliable measures raise all of these (Kretzschmar & Gignac 2019). Interaction effects can need far more: about 3,800 in one realistic field scenario (Castillo et al. 2026).

Empirical evidence on how close early cumulative estimates are:
- **Cochrane data:** the earliest 10 studies fell within 5 to 20% of the final odds ratio in only 35 to 77% of meta-analyses, and the tolerance itself was a survey-based judgement (Yu et al. 2022).
- **Random-effects meta-analyses:** with 500 patients the pooled OR could still move 0.6- to 1.7-fold; with 2,000 patients, 0.74 to 1.35 or 0.83 to 1.21 (Ioannidis & Lau 2001).
- **Mental health:** once 500 subjects had been randomised, later OR changes were up to 1.5-fold 95% of the time. Decreases were only somewhat more common than increases, clearest for drug versus placebo (Trikalinos et al. 2004, corrected).
- **Updated significant meta-analyses:** shrank by a median 0.85-fold, and 0.67-fold below 300 events (Pereira & Ioannidis 2011).
- **Early establishment can be right:** streptokinase was established after 8 trials (Lau et al. 1992). Clarke et al. (2014) document reversals in both directions as well as stable early results.
- **Heterogeneity estimates settle late:** cumulative I^2 needed a median of 11 trials and 467 events to stay within ±20% of its final value (Thorlund et al. 2012).

## Heterogeneity

Relative to later evidence, a meta-analytic benchmark's error has four parts:
- (a) Sampling error of the founding pool, which shrinks with total N.
- (b) Uncertainty in the founder's estimate of the mean from having only k studies drawn from the tau distribution, which shrinks only as tau^2/k.
- (c) Bias, which does not shrink.
- (d) Scatter of future studies around the mean by tau, which nothing removes and which predictive intervals must carry.

A sampling-only APP rule addresses only (a), and for meta-analytic founders (a) is already small. In 200 psychology meta-analyses the median I^2 was 74% (Stanley, Carter & Doucouliagos 2018), so typical between-study variance is roughly three times the typical within-study sampling variance. Random-effects summaries describe only the average effect, and prediction intervals are needed for new settings (Riley et al. 2011; Higgins, Thompson & Spiegelhalter 2009). Most significant Cochrane prediction intervals include the null (IntHout et al. 2016). Conventional prediction intervals under-cover with small I^2 or unequal study sizes (Partlett & Riley 2017).

Trafimow's own 'precision of homogeneity' (New Ideas in Psychology 2018, corrected) refers to how similar the people within a sample are, not to between-study heterogeneity, so the APP corpus does not address tau at all. Higgins, Higgins & Lin (2021) note that Trafimow's replication probability ignores random environmental effects beyond sampling error.

Methods that do handle heterogeneity are the tools of trial sequential analysis:
- The D^2-inflated required information size (Wetterslev et al. 2009).
- Minimum trials above a constant times tau^2 (Wetterslev et al. 2017).
- A minimum number of new trials (Kulinskaya & Wood 2014).
- An informative-prior update of tau (Higgins, Whitehead & Simmonds 2011).
These turn a minimum-N rule into a minimum-k rule.

But tau-hat is itself unstable early (Thorlund et al. 2012), and a rule that uses the accumulating tau-hat makes the start depend on the data. A fixed planning tau, like TSA's substitution of an expected heterogeneity when the observed value is zero, keeps the start independent of results at the cost of possible misspecification.

## Inflation and accumulation bias

A precision start does not correct significance-filter inflation.

Small and early studies overstate effects, as these sources show:
- **Theory and low power:** Ioannidis 2008; Gelman & Carlin 2014 (type M error); Button et al. 2013.
- **Small-study effects in medicine:** Dechartres et al. 2013 (32 to 48% larger in small trials); Nüesch et al. 2010; Zhang et al. 2013.
- **Psychology:** effect size and sample size correlate at r = -.45 (Kühberger et al. 2014).
- **First or very large early effects shrink:** Ioannidis et al. 2001; Ioannidis 2005; Pereira et al. 2012.
- **Declines over time and across fields:** Jennions & Møller 2002; Pietschnig et al. 2019; Fanelli et al. 2017.
- **Meta-analyses versus preregistered multi-lab replications:** meta-analytic effects were larger in most comparisons (Kvarven et al. 2020).

A filtered literature converges, precisely, to a biased value. Waiting for more N helps only to the extent that later studies are larger or less filtered, and the cumulative pool at the start time still contains the inflated early studies. Sequential methods do not fix bias (Wetterslev et al. 2017).

The start rule can also add bias of its own. If the trigger depends on observed results (a stability index, tau-hat, a relative band scaled by |r|), the benchmark is fixed at a time that depends on the results. Estimates taken when a result-dependent rule fires are conditionally biased:
- after sequential tests (Whitehead 1986);
- in trials stopped early for benefit, ratio of RRs 0.71 (Bassler et al. 2010);
- conditionally on which branch occurred (Schou & Marschner 2013).
In meta-analyses that accumulate, sequential decision and design bias grow with heterogeneity (Kulinskaya et al. 2016). Accumulation bias invalidates p-value-based error control (ter Schure & Grünwald 2019). Repeated updating inflates type-I error more than publication bias does (Borm & Donders 2009). ALL-IN meta-analysis keeps coverage and error guarantees under accumulation, but not unbiased point estimates (ter Schure & Grünwald 2022).

A rule based only on N (or on k with a fixed planning tau) does not depend on the observed effects. It is still exposed to the fact that which studies are published, and how large later studies are, can depend on earlier results.

Bias-targeting alternatives are a different kind of start option: found the benchmark only on adequately powered or the most precise studies (WAAP, Stanley et al. 2017; Top10, Stanley et al. 2010; Kraemer et al. 1998). Such a founder can be imprecise or missing when few large studies exist.

## How it could fit qtpR

This is a sketch for discussion. Nothing below is implemented.

Current mechanics (read-only check of the repo):
- **qtp():** `qtp(data, commitment, holdout = c("source","later","none"), evidence, tau = "relation", reference, ties = c("pool","drop"), ..., exclude_founders = NULL)` in R/program.R:474. It has no default commitment.
- **qtp_founders():** `qtp_founders(data, commitment = c("provided","earliest"), ties)` in R/program.R:172-254. For "earliest" it takes, per relation, the minimum year with a non-missing estimate and se. Tied sources are pooled by inverse variance with fixed-effect weights (delta_se = sqrt(1/sum w)). It sets anchor_type = "historical", anchor_id to the pooled IDs joined with ';', founder_status to resolved, pooled or tied, and later = year > anchor_year.
- **holdout = "source":** scores only other sources that do not predate the commitment.
- **qtp_reviews():** the study-level path, `qtp_reviews(samples, reviews, commitment = c("published","recomputed"), holdout = c("after_cutoff","after_review","outside","none"), tau, ...)`.
- **qtp_check():** already has a founder_deviation check (the commitment's dev_z against the random-effects mean of 3 or more later estimates; R/check.R around lines 2018-2043), an implied_n check and a settings table.
- **README:** the 'Choosing a starting point' section treats each start as a different historical question. 'Commitments and holdout' asks for delta_se to include heterogeneity for single-study commitments.

How an APP start could fit:

(1) A new `commitment = "precision"` (beside "earliest") with a required argument, e.g. `precision = list(f =, c =, tau =, min_k =)`.
- f gets no default and errors if missing, as commitment already does. c also gets no default, or .95 with a message that it is a convention.
- Rule per relation: walk the years in order and compute the cumulative pool of everything up to each year. The start year is the first year where z_c * SE_pool <= f and k >= min_k.
- The commitment is that pool's estimate, with delta_se as the random-effects SE including tau, so predictive intervals carry it.
- anchor_id is all pooled sources joined with ';', which the existing pooled-ties machinery already handles, and anchor_type is "historical".
- A new founder_status "precision_not_reached" covers relations that never get there: no commitment, as with ties = "drop".
- holdout then removes the pooled sources and earlier years automatically.

(2) tau.
- With tau = 0 the rule reduces to the APP minimum-N rule, sum(n_i - 3) >= (z_c/f)^2, with n taken from an n column or implied as 1/se^2 + 3 on Fisher z.
- With a planning tau > 0 it becomes a minimum-k rule.
- Fix tau a priori (user-supplied, as in TSA's expected heterogeneity) so the start does not depend on results. An "estimated" option should be flagged as data-dependent.

(3) Where it belongs.
- In qtp(), the rows are often meta-analyses that re-pool the same samples, so cumulative pooling of rows double counts (README 'Reviews as checkpoints'). The honest effect-level version is "the first row whose own SE (and k, for the random-effects rule) meets the target".
- The cumulative version belongs in qtp_reviews(), where samples, years and memberships are known. A "precision" variant of commitment = "recomputed" would recompute the cumulative sample pool at each review cutoff and start at the first cutoff that meets (f, c).

(4) qtp_check: a report-only 'founder_precision' table with no default threshold. Per relation it shows:
- k and sum(n - 3);
- achieved fixed-effect f = z_c/sqrt(sum(n - 3));
- achieved random-effects f = z_c * delta_se_RE under the fit's tau;
- the k required for the user's f;
- a note when the founder passes the fixed-effect rule but fails the random-effects one.
This is the a posteriori APP use (Trafimow & Myuz 2019). If labels are shown at all, they should be Trafimow's informal ladder, with the caveat that it was defined for single means in SD units. Compute achieved f from N, k and the planning tau, not from the founder's observed CI width: Trafimow & Uhalt (2020) show sample-based CIs track a priori ones poorly at typical n.

(5) Cost.
- Every row up to and including the start year becomes a founder or pre-anchor row and is lost to evaluation. Relations that never reach f lose all their rows.
- The fixed-effect rule at f = .10 almost never moves the start for meta-analytic founders: no cost, but no effect either.
- The random-effects rule at tau = .10 to .15 and f = .10 delays the start to a pool with k of about 6 to 13. In TPB-type data that can be the second or third review, so those reviews drop out of scoring and the trajectories shorten. At f = .05, many relations would never start.
- The benchmark also changes meaning, from 'first estimate' to 'first estimate precise to f under tau'. That needs a new row in the README starting-point table.
- f should be fixed and recorded before scoring. Scanning f in qtp_sensitivity() after seeing scores is a forking path, so any f sweep should be presented as sensitivity only.

## Simulation design (not run; needs approval first)

Aim: test whether a precision-based start reduces benchmark error and spurious decline enough to justify the evaluation data it discards. The design is not run.

Why sim2 cannot answer this. In sim2 the 'inflated' founder gets a fixed +.10 regardless of n, so no precision rule can help it. For the 'imprecise' founder (3 samples, n 60 to 400, tau = .10, sum(n - 3) of about 680), the fixed-effect APP rule at f = .10 passes 96% of founders. Only a tau-aware rule (k of about 6 needed) rejects it.

Data-generating mechanism (one program = 6 relations, 6 periods, a cumulative random-effects checkpoint each period, as in sim2):
- **Truth, on Fisher z:**
  - constant: mu in {.10, .20, .35};
  - changing: linear drift of ±.15 over the series, toward or away from 0.
- **tau:** {0, .05, .10, .15}.
- **Study n:** a rising profile (periods 1-2 from U(20,120), later from U(80,600)) or a flat profile (U(60,400) throughout).
- **Significance filter:** a study is published if p < .05 in the predicted direction, otherwise with probability w in {1 (no filter), .5, .2}. The filter either persists or fades after period 3.
- **Reference arm:** keep sim2's fixed +.10 founder as a comparison condition.

Start rules, applied to the same datasets (paired). The founder is the cumulative random-effects pool at the start, and every pooled sample is held out:
- S0 first checkpoint (the current default);
- S1 APP minimum-N, sum(n_i - 3) >= (1.96/f)^2 with f in {.20, .10, .05};
- S2 tau-aware, 1.96 * SE_RE <= f with f in {.10, .05}, using a planning tau (true, x0.5, x2) and a variant using tau-hat;
- S3 wait-k with k in {5, 10};
- S4 (contrast) a founder pooling only adequately powered studies (WAAP-like).

Outcomes:
- |delta - mu| at the start, and averaged over the evaluation window;
- under constant truth, the rate of spurious decline: a negative cumulative HQ/accuracy slope flagged as decline;
- confusion matrix of the four trajectory types against the generating class (as in sim2);
- coverage of 95% predictive intervals for later published studies, and for later studies drawn without the filter (the true target);
- evaluation rows lost (count and share), and the share of relations never established.

Decision criteria, fixed in advance. Offer S1 or S2 as an option only if, with the filter on and truth constant, it:
- (a) cuts median |delta - mu| by at least 25% against S0;
- (b) halves the spurious-decline rate, or brings it to 5% plus 2 MCSE;
- (c) keeps classification accuracy within 2 points of S0 with no filter (no harm);
- (d) keeps predictive coverage in [.93, .97];
- (e) loses at most 30% of evaluation rows (median).

Other rules:
- If S3 matches S2, prefer the simpler wait-k rule.
- If S1 does not differ from S0, report that a sampling-only APP start adds nothing for meta-analytic founders.
- If S2 helps only when the planning tau is correct, require tau sensitivity in qtp_check rather than adopting the rule as a default.
- Make a rule the default only if it dominates S0 in every filter condition.

Monte Carlo size:
- The MCSE of a proportion p is sqrt(p(1-p)/R). R = 2,000 per cell gives MCSE of about .011 at p = .5 and .005 at p = .05.
- Paired comparisons on shared datasets shrink the variance of the differences.
- Grid: 3 truth patterns x 4 tau x 3 filter strengths x 2 n profiles = 72 cells, so 144,000 programs. Add the 2 filter-persistence variants if budget allows.
- Run a pilot at R = 200 to time it and check the MCSEs before the full run.

The thresholds in the decision criteria (25%, a halving, 2 points, [.93, .97], 30%) are conventions proposed for this design. They have no warrant beyond being fixed before the run, and they are the maintainer's to set.

## Open questions

- No one in this check read the original correlation APP chapter (Wang et al., doi 10.1007/978-3-030-48853-6_10). Three things are open: which quantity the chi-squared condition bounds (r itself or a variance or covariance element), whether the 2025 restatement drops a rho dependence, and whether eq. 11 is a copy of the shape-parameter eq. 8 made in error.
- Three Trafimow sources were not checked for any new guidance on choosing f or using the APP on accumulating evidence: the 2026 Elgar chapter, the 2023 Routledge chapter beyond its abstract, and the full text of Trafimow et al. (2024, Psychological Methods).
- The AJEB 2020 random-effects APP is described only from search summaries.
- Achieved f for the TPB founders: are the meta-analytic SEs in the data random-effects or fixed-effect, and are the estimates on Fisher z? Both change the achieved f, and both decide whether an n column or implied n is needed.
- Where should the planning tau come from: user-supplied, an informative prior (as in Higgins, Whitehead & Simmonds 2011), or estimated (which makes the start data-dependent)? And how sensitive is the start to a misspecified tau?
- Should the cumulative 'precision' start exist only in qtp_reviews(), where samples are known? In qtp(), pooling meta-analysis rows double counts shared samples, so the effect-level version may have to be 'the first single review that meets the target'.
- The searchers' negative finding is unconfirmed: no published method found that sets a benchmark when a cumulative meta-analytic CI reaches a target width. A targeted search, for example in the living-systematic-review literature, could confirm it.
- Before any decision, run the simulation sketched here and measure how much evaluation data a tau-aware start would cost on the TPB data (how many reviews per relation fall before the start).

## Details the checkers corrected

- Trafimow (2019): the paper does allow a second stage in which editors ask for a larger sample to meet a stricter f. It is not a results-driven stopping rule.
- Trafimow (2018, on confidence intervals and precision): "precision of homogeneity" means how similar the people within a sample are. It is not between-study heterogeneity.
- Trafimow & MacDonald (2017): Figure 1 spans f from .01 to .5, and f = .1 is called impressive in passing.
- Schönbrodt & Perugini (2018 corrigendum): the corridor is in the r metric; its values differ slightly from the 2013 ones. The corrigendum itself was not read.
- Kretzschmar & Gignac (2019): the largest sample simulated was 1,500, and reliability .40 needs about 1,340 at 80%.
- Kelley & Maxwell (2003): the worked example and the wording on choosing the width could not be checked against the full text.
- Trikalinos et al. (2004): the 1.5-fold figure refers to changes after 500 subjects have accumulated; decreases were only somewhat more common than increases.
- Yu et al. (2022): the abstract gives 24.24% for one study at the 20% tolerance; the preprint body gives 22.24%.

## Sources

- Wang, C., Wang, T., Trafimow, D., Li, H., Hu, L., & Rodriguez, A. (2021). Extending the a priori procedure (APP) to address correlation coefficients. In Data science for financial econometrics (SCI Vol. 898, pp. 141-149). Springer. https://doi.org/10.1007/978-3-030-48853-6_10
- Wang, C., Li, H., Trafimow, D., Wang, T., & Tong, T. (2025). Programs for performing the a priori procedure in skew normal contexts. Thailand Statistician, 23(4), 850-857. https://doi.org/none (URL: https://ph02.tci-thaijo.org/index.php/thaistat/article/download/261566/172771/997033)
- Wang, C., Wang, T., Trafimow, D., & Tong, T. (2022). Estimating the correlation coefficients in a multivariate skew normal population using the APP. In Financial econometrics (SSDC, pp. 171-185). Springer. https://doi.org/10.1007/978-3-030-98689-6_11
- Trafimow, D. (2019). A frequentist alternative to significance testing, p-values, and confidence intervals. Econometrics, 7(2), 26. https://doi.org/10.3390/econometrics7020026
- Tong, T., Trafimow, D., Wang, T., Wang, C., Hu, L., & Chen, X. (2022). The APP for estimating regression coefficients in linear models. Methodology, 18(3), 203-220. https://doi.org/10.5964/meth.8245
- Wang, C., Wang, T., Trafimow, D., & Talordphop, K. (2020). Extending the a priori procedure to one-way ANOVA model with skew normal random effects. Asian Journal of Economics and Banking, 4(2), 77-90. https://doi.org/none (URL: https://ajeb.hub.edu.vn/en/article/extending-the-a-priori-procedure-to-one-way-analysis-of-variance-model-with-skew-normal-random-effects)
- Hu, L., Wang, T., Trafimow, D., & Choy, S. T. B. (2024). Extending the APP to analysis of variance models under normality. Axioms, 13(1), 22. https://doi.org/10.3390/axioms13010022
- Wang, C., Chen, X., Choy, S. T. B., & Trafimow, D. (2026). A priori sample size for the inverse coefficient of variation in skew-normal populations. Journal of Statistical Theory and Practice, 20(1), 25. https://doi.org/10.1007/s42519-025-00529-0
- Trafimow, D., Tong, T., Wang, T., Choy, S. T. B., Hu, L., Chen, X., Wang, C., & Wang, Z. (2024). Improving inferential analyses predata and postdata. Psychological Methods. https://doi.org/10.1037/met0000697
- Trafimow, D. (2026). How a priori procedure and gain-probability thinking advance replication and generalization. In Research handbook on the replication crisis (pp. 180-196). Edward Elgar. https://doi.org/10.4337/9781035320165.00015
- Trafimow, D. (2023). The a priori procedure (APP). In Methodological issues in psychology (pp. 74-88). Routledge. https://doi.org/10.4324/9781003365167-7
- Li, H., Trafimow, D., Wang, T., Wang, C., & Hu, L. (2020). User-friendly computer programs so econometricians can run the APP. Frontiers in Management and Business, 1(1), 2-6. https://doi.org/10.25082/FMB.2020.01.002
- Trafimow, D., Wang, T., & Wang, C. (2021). A viable approach to mitigating irreproducibility. Stats, 4(1), 205-215. https://doi.org/10.3390/stats4010015
- Trafimow, D., Amrhein, V., et al. (2018). Manipulating the alpha level cannot cure significance testing. Frontiers in Psychology, 9, 699. https://doi.org/10.3389/fpsyg.2018.00699
- Trafimow, D. (2018). Confidence intervals, precision and confounding. New Ideas in Psychology, 50, 48-53. https://doi.org/10.1016/j.newideapsych.2018.04.005
- Trafimow, D., & Uhalt, J. (2020). The inaccuracy of sample-based confidence intervals to estimate a priori ones. Methodology, 16(2), 112-126. https://doi.org/10.5964/meth.2807
- Wilson, C. D., Trafimow, D., Wang, T., & Wang, C. (2022). Evaluating the sampling precision of social identity related published research. Graduate Student Journal of Psychology, 19. https://doi.org/10.52214/gsjp.v19i.10053
- Trafimow, D., Hyman, M. R., & Kostyk, A. (2020). The (im)precision of scholarly consumer behavior research. Journal of Business Research, 114, 93-101. https://doi.org/10.1016/j.jbusres.2020.04.008
- Kelley, K., Darku, F. B., & Chattopadhyay, B. (2019). Sequential accuracy in parameter estimation for population correlation coefficients. Psychological Methods, 24(4), 492-515. https://doi.org/10.1037/met0000203
- Kelley, K., Darku, F. B., & Chattopadhyay, B. (2018). Accuracy in parameter estimation for a general class of effect sizes: A sequential approach. Psychological Methods, 23(2), 226-243. https://doi.org/10.1037/met0000127
- Trafimow, D. (2017). Using the coefficient of confidence to make the philosophical switch from a posteriori to a priori inferential statistics. Educational and Psychological Measurement, 77(5), 831-854. https://doi.org/10.1177/0013164416667977
- Trafimow, D., & MacDonald, J. A. (2017). Performing inferential statistics prior to data collection. Educational and Psychological Measurement, 77(2), 204-219. https://doi.org/10.1177/0013164416659745
- Trafimow, D. (2018). An a priori solution to the replication crisis. Philosophical Psychology, 31(8), 1188-1214. https://doi.org/10.1080/09515089.2018.1490707
- Trafimow, D., & Myuz, H. A. (2019). The sampling precision of research in five major areas of psychology. Behavior Research Methods, 51(5), 2039-2058. https://doi.org/10.3758/s13428-018-1173-x
- Kelley, K., Maxwell, S. E., & Rausch, J. R. (2003). Obtaining power or obtaining precision. Evaluation & the Health Professions, 26(3), 258-287. https://doi.org/10.1177/0163278703255242
- Maxwell, S. E., Kelley, K., & Rausch, J. R. (2008). Sample size planning for statistical power and accuracy in parameter estimation. Annual Review of Psychology, 59, 537-563. https://doi.org/10.1146/annurev.psych.59.103006.093735
- Higgins, J. J., Higgins, M. J., & Lin, J. (2021). From one environment to many. The American Statistician, 75(3), 334-342. https://doi.org/10.1080/00031305.2020.1829047
- Schönbrodt, F. D., & Perugini, M. (2013). At what sample size do correlations stabilize? Journal of Research in Personality, 47(5), 609-612. https://doi.org/10.1016/j.jrp.2013.05.009
- Schönbrodt, F. D., & Perugini, M. (2018). Corrigendum. Journal of Research in Personality, 74, 194. https://doi.org/10.1016/j.jrp.2018.02.010
- Kretzschmar, A., & Gignac, G. E. (2019). At what sample size do latent variable correlations stabilize? Journal of Research in Personality, 80, 17-22. https://doi.org/10.1016/j.jrp.2019.03.007
- Delfin, C. (2023). Improving the stability of bivariate correlations using informative Bayesian priors. Frontiers in Psychology, 14, 1253452. https://doi.org/10.3389/fpsyg.2023.1253452
- Kelley, K., & Maxwell, S. E. (2003). Sample size for multiple regression. Psychological Methods, 8(3), 305-321. https://doi.org/10.1037/1082-989X.8.3.305
- Bonett, D. G., & Wright, T. A. (2000). Sample size requirements for estimating Pearson, Kendall and Spearman correlations. Psychometrika, 65(1), 23-28. https://doi.org/10.1007/BF02294183
- Moinester, M., & Gottfried, R. (2014). Sample size estimation for correlations with pre-specified confidence interval. The Quantitative Methods for Psychology, 10(2), 124-130. https://doi.org/10.20982/tqmp.10.2.p124
- Calin-Jageman, R. J., & Cumming, G. (2019). Estimation for better inference in neuroscience. eNeuro, 6(4). https://doi.org/10.1523/ENEURO.0205-19.2019
- Lakens, D. (2022). Sample size justification. Collabra: Psychology, 8(1), 33267. https://doi.org/10.1525/collabra.33267
- Mullen, B., Muellerleile, P., & Bryant, B. (2001). Cumulative meta-analysis: Indicators of sufficiency and stability. Personality and Social Psychology Bulletin, 27(11), 1450-1462. https://doi.org/10.1177/01461672012711006
- Wetterslev, J., Thorlund, K., Brok, J., & Gluud, C. (2008). Trial sequential analysis may establish when firm evidence is reached in cumulative meta-analysis. Journal of Clinical Epidemiology, 61(1), 64-75. https://doi.org/10.1016/j.jclinepi.2007.03.013
- Wetterslev, J., Thorlund, K., Brok, J., & Gluud, C. (2009). Estimating required information size by quantifying diversity in random-effects model meta-analyses. BMC Medical Research Methodology, 9, 86. https://doi.org/10.1186/1471-2288-9-86
- Wetterslev, J., Jakobsen, J. C., & Gluud, C. (2017). Trial Sequential Analysis in systematic reviews with meta-analysis. BMC Medical Research Methodology, 17, 39. https://doi.org/10.1186/s12874-017-0315-7
- Brok, J., Thorlund, K., Gluud, C., & Wetterslev, J. (2008). Trial sequential analysis reveals insufficient information size and potentially false positive results in many meta-analyses. Journal of Clinical Epidemiology, 61(8), 763-769. https://doi.org/10.1016/j.jclinepi.2007.10.007
- Thorlund, K., et al. (2009). Can trial sequential monitoring boundaries reduce spurious inferences from meta-analyses? International Journal of Epidemiology, 38(1), 276-286. https://doi.org/10.1093/ije/dyn179
- Pogue, J. M., & Yusuf, S. (1997). Cumulating evidence from randomized trials. Controlled Clinical Trials, 18(6), 580-593. https://doi.org/10.1016/S0197-2456(97)00051-2
- Thorlund, K., et al. (2011). The number of patients and events required to limit the risk of overestimation of intervention effects in meta-analysis. PLoS ONE, 6(10), e25491. https://doi.org/10.1371/journal.pone.0025491
- Thorlund, K., et al. (2012). Evolution of heterogeneity (I2) estimates and their 95% confidence intervals in large meta-analyses. PLoS ONE, 7(7), e39471. https://doi.org/10.1371/journal.pone.0039471
- Imberger, G., Thorlund, K., Gluud, C., & Wetterslev, J. (2016). False-positive findings in Cochrane meta-analyses with and without TSA. BMJ Open, 6(8), e011890. https://doi.org/10.1136/bmjopen-2016-011890
- Kulinskaya, E., & Wood, J. (2014). Trial sequential methods for meta-analysis. Research Synthesis Methods, 5(3), 212-220. https://doi.org/10.1002/jrsm.1104
- Kulinskaya, E., Huggins, R., & Dogo, S. H. (2016). Sequential biases in accumulating evidence. Research Synthesis Methods, 7(3), 294-305. https://doi.org/10.1002/jrsm.1185
- Higgins, J. P. T., Whitehead, A., & Simmonds, M. (2011). Sequential methods for random-effects meta-analysis. Statistics in Medicine, 30(9), 903-921. https://doi.org/10.1002/sim.4088
- Ioannidis, J. P. A., Contopoulos-Ioannidis, D. G., & Lau, J. (1999). Recursive cumulative meta-analysis. Journal of Clinical Epidemiology, 52(4), 281-291. https://doi.org/10.1016/S0895-4356(98)00159-0
- Ioannidis, J. P. A., & Lau, J. (2001). Evolution of treatment effects over time. PNAS, 98(3), 831-836. https://doi.org/10.1073/pnas.98.3.831
- Trikalinos, T. A., et al. (2004). Effect sizes in cumulative meta-analyses of mental health randomized trials evolved over time. Journal of Clinical Epidemiology, 57(11), 1124-1130. https://doi.org/10.1016/j.jclinepi.2004.02.018
- Yu, T., Lin, L., Furuya-Kanamori, L., & Xu, C. (2022). Synthesizing evidence from the earliest studies. Research Synthesis Methods, 13(5), 632-644. https://doi.org/10.1002/jrsm.1587
- Lau, J., et al. (1992). Cumulative meta-analysis of therapeutic trials for myocardial infarction. NEJM, 327(4), 248-254. https://doi.org/10.1056/NEJM199207233270406
- Pereira, T. V., & Ioannidis, J. P. A. (2011). Statistically significant meta-analyses of clinical trials have modest credibility and inflated effects. Journal of Clinical Epidemiology, 64(10), 1060-1069. https://doi.org/10.1016/j.jclinepi.2010.12.012
- Clarke, M., Brice, A., & Chalmers, I. (2014). Accumulating research. PLoS ONE, 9(7), e102670. https://doi.org/10.1371/journal.pone.0102670
- Abdulmajeed, J., Pateras, K., Kostoulas, P., & Doi, S. A. R. (2024). Determining the conclusiveness of a meta-analysis. JBI Evidence Synthesis, 22(3), 406-412. https://doi.org/10.11124/JBIES-23-00460
- Abdulmajeed, J., et al. (2025). Defining the exit meta-analysis. JBI Evidence Synthesis, 23(3), 480-492. https://doi.org/10.11124/JBIES-24-00155
- ter Schure, J., & Grünwald, P. (2019). Accumulation bias in meta-analysis. F1000Research, 8, 962. https://doi.org/10.12688/f1000research.19375.1
- ter Schure, J., & Grünwald, P. (2022). ALL-IN meta-analysis. F1000Research, 11, 549. https://doi.org/10.12688/f1000research.74223.1
- Borm, G. F., & Donders, A. R. T. (2009). Updating meta-analyses leads to larger type I errors than publication bias. Journal of Clinical Epidemiology, 62(8), 825-830. https://doi.org/10.1016/j.jclinepi.2008.08.010
- Whitehead, J. (1986). On the bias of maximum likelihood estimation following a sequential test. Biometrika, 73(3), 573-581. https://doi.org/10.1093/biomet/73.3.573
- Bassler, D., et al. (2010). Stopping randomized trials early for benefit and estimation of treatment effects. JAMA, 303(12), 1180-1187. https://doi.org/10.1001/jama.2010.310
- Schou, I. M., & Marschner, I. C. (2013). Meta-analysis of clinical trials with early stopping. Statistics in Medicine, 32(28), 4859-4874. https://doi.org/10.1002/sim.5893
- Chow, Y. S., & Robbins, H. (1965). On the asymptotic theory of fixed-width sequential confidence intervals for the mean. Annals of Mathematical Statistics, 36(2), 457-462. https://doi.org/10.1214/aoms/1177700156
- Nordin, M., & Schultzberg, M. (2024). Precision-based designs for sequential randomized experiments. arXiv:2405.03487 (preprint). https://doi.org/10.48550/arXiv.2405.03487
- Riley, R. D., Higgins, J. P. T., & Deeks, J. J. (2011). Interpretation of random effects meta-analyses. BMJ, 342, d549. https://doi.org/10.1136/bmj.d549
- Higgins, J. P. T., Thompson, S. G., & Spiegelhalter, D. J. (2009). A re-evaluation of random-effects meta-analysis. JRSS A, 172(1), 137-159. https://doi.org/10.1111/j.1467-985X.2008.00552.x
- IntHout, J., Ioannidis, J. P. A., Rovers, M. M., & Goeman, J. J. (2016). Plea for routinely presenting prediction intervals in meta-analysis. BMJ Open, 6(7), e010247. https://doi.org/10.1136/bmjopen-2015-010247
- Partlett, C., & Riley, R. D. (2017). Random effects meta-analysis: Coverage performance of 95% confidence and prediction intervals following REML estimation. Statistics in Medicine, 36(2), 301-317. https://doi.org/10.1002/sim.7140
- Button, K. S., et al. (2013). Power failure. Nature Reviews Neuroscience, 14(5), 365-376. https://doi.org/10.1038/nrn3475
- Dechartres, A., Trinquart, L., Boutron, I., & Ravaud, P. (2013). Influence of trial sample size on treatment effect estimates. BMJ, 346, f2304. https://doi.org/10.1136/bmj.f2304
- Nüesch, E., et al. (2010). Small study effects in meta-analyses of osteoarthritis trials. BMJ, 341, c3515. https://doi.org/10.1136/bmj.c3515
- Zhang, Z., Xu, X., & Ni, H. (2013). Small studies may overestimate the effect sizes in critical care meta-analyses. Critical Care, 17(1), R2. https://doi.org/10.1186/cc11919
- Kühberger, A., Fritz, A., & Scherndl, T. (2014). Publication bias in psychology. PLoS ONE, 9(9), e105825. https://doi.org/10.1371/journal.pone.0105825
- Stanley, T. D., Carter, E. C., & Doucouliagos, H. (2018). What meta-analyses reveal about the replicability of psychological research. Psychological Bulletin, 144(12), 1325-1346. https://doi.org/10.1037/bul0000169
- Stanley, T. D., Doucouliagos, H., & Ioannidis, J. P. A. (2017). Finding the power to reduce publication bias. Statistics in Medicine, 36(10), 1580-1598. https://doi.org/10.1002/sim.7228
- Stanley, T. D., Jarrell, S. B., & Doucouliagos, H. (2010). Could it be better to discard 90% of the data? The American Statistician, 64(1), 70-77. https://doi.org/10.1198/tast.2009.08205
- Kraemer, H. C., Gardner, C., Brooks, J. O., & Yesavage, J. A. (1998). Advantages of excluding underpowered studies in meta-analysis. Psychological Methods, 3(1), 23-31. https://doi.org/10.1037/1082-989X.3.1.23
- Ioannidis, J. P. A., Ntzani, E. E., Trikalinos, T. A., & Contopoulos-Ioannidis, D. G. (2001). Replication validity of genetic association studies. Nature Genetics, 29(3), 306-309. https://doi.org/10.1038/ng749
- Ioannidis, J. P. A. (2005). Contradicted and initially stronger effects in highly cited clinical research. JAMA, 294(2), 218-228. https://doi.org/10.1001/jama.294.2.218
- Pereira, T. V., Horwitz, R. I., & Ioannidis, J. P. A. (2012). Empirical evaluation of very large treatment effects of medical interventions. JAMA, 308(16), 1676-1684. https://doi.org/10.1001/jama.2012.13444
- Jennions, M. D., & Møller, A. P. (2002). Relationships fade with time. Proceedings of the Royal Society B, 269(1486), 43-48. https://doi.org/10.1098/rspb.2001.1832
- Ioannidis, J. P. A. (2008). Why most discovered true associations are inflated. Epidemiology, 19(5), 640-648. https://doi.org/10.1097/EDE.0b013e31818131e7
- Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing type S and type M errors. Perspectives on Psychological Science, 9(6), 641-651. https://doi.org/10.1177/1745691614551642
- Pietschnig, J., Siegel, M., Eder, J. S. N., & Gittler, G. (2019). Effect declines are systematic, strong, and ubiquitous. Frontiers in Psychology, 10, 2874. https://doi.org/10.3389/fpsyg.2019.02874
- Fanelli, D., Costas, R., & Ioannidis, J. P. A. (2017). Meta-assessment of bias in science. PNAS, 114(14), 3714-3719. https://doi.org/10.1073/pnas.1618569114
- Kvarven, A., Strømland, E., & Johannesson, M. (2020). Comparing meta-analyses and preregistered multiple-laboratory replication projects. Nature Human Behaviour, 4, 423-434. https://doi.org/10.1038/s41562-019-0787-z
