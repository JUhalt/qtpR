# qtpR · Evaluating the quantitative commitments of research programs

**Did the numbers hold up?** Theories and reviews state how large an effect should be: attitudes should correlate about .45 with intentions, an intervention should move behavior by about a fifth of a standard deviation. **qtpR** treats such a number as a forecast and checks it against the studies that came later. It answers three questions:

1. How far off was the number, and did later results fall inside the range one should expect?
2. Did it forecast later results better than an average of the studies already published?
3. When the number was revised, did the new one forecast better than the old one?

**An example.** The bundled data hold 58 meta-analyses of the Theory of Planned Behavior and its relatives. For each of 46 relations, such as attitude and intention, the first usable published average correlation is the forecast, and 323 later estimates test it.

- **How far off?** Later estimates differed from the first value by .11 on average, on a scale from −1 to 1. Studies of one relation differ from each other. Once that spread, estimated from the same data, is allowed for, 97% of later estimates fell inside the forecasts' 95% ranges. Without it, only 46% did.
- **Better than averaging?** No. An average of the studies published before each estimate forecast it better, by .018 per estimate (95% CI .015 to .022). That is not more than one expects of any first estimate that is never revised, even if nothing is wrong with it (.024). By the second score, the log score, the first values did somewhat worse than expected (−.272 per estimate, where −.227 is expected). [Entry 13 of the proofs](https://github.com/JUhalt/qtpR/blob/main/studies/proofs/README.md) explains the expected values; the numbers on that page are those of release 1.0.0.

So the first published values missed by about as much as studies of one relation differ anyway, and a reader who kept averaging the new studies would have done better. This does not say that the theory is wrong. These first values came from data, not from the theory, and the scores judge the numbers, not the explanation behind them.

`summary()` prints sentences like these for your own data. Behind them are two families of scores that answer different questions:

| Question | Scores | Use for |
|---|---|---|
| How accurate was the commitment, and did it beat simply pooling the evidence available at the time? | Proper scoring rules (CRPS, log score), calibration (standardized error, interval coverage), skill against a running meta-analysis, paired comparisons of revisions | Appraising predictions and theory revisions |
| Does the evidence favor the commitment over an effect of zero? | Witte's hypothesis quality (HQ) and theory quality (TQ), with and without his subtraction for refuted hypotheses; a variance-scaled form and an informed Bayes factor | Reproducing earlier HQ/TQ analyses |

The second family measures the gain over a prediction of zero. That mixes accuracy with the size of the effect, so on its own it is **not** a measure of accuracy, and a rising TQ alone does not show that predictions improve (see [why](#why-evidence-against-zero-is-not-accuracy)).

**Testing one stated number.** The scores compare forecasts. They do not say whether a number is right. `qtp_test()` does this for each commitment: a *t* test, which can show that the number is off, and beside it a Bayes factor, which can also support it. `vignette("stated-number", package = "qtpR")` shows how to read the two together.

**Before you start.** `vignette("when-to-use", package = "qtpR")` lists what the method needs, the cases it does not handle yet, and the decisions you make, each with its default.

**A step-by-step procedure.** `vignette("procedure", package = "qtpR")` sets out what to decide, record, run and report at each of nine steps, works through the TPB example below, and shows which step answers which common objection (evidence against zero, the starting point, overlap, changes in measurement or publication, applicability beyond psychology, validation).

**When does a program make progress?** `vignette("lakatos", package = "qtpR")` shows which part of Lakatos's question the scores answer and which part stays your judgment. It also shows what to do when a prediction fails: the miss counts against the theory together with the assumptions behind the number.

**What comes next?** The [roadmap](https://github.com/JUhalt/qtpR/blob/main/ROADMAP.md) lists the planned versions.

[Install](#install) · [Quick start](#quick-start) · [History](#a-short-history) · [What the scores measure](#what-the-scores-measure) · [Why evidence against zero is not accuracy](#why-evidence-against-zero-is-not-accuracy) · [Scoring formulas](#scoring-formulas) · [Commitments and holdout](#commitments-and-holdout) · [Choosing a starting point](#choosing-a-starting-point) · [Reviews as checkpoints](#reviews-as-checkpoints-study-level-data) · [Worked example](#worked-example-eight-tpb-intentionbehavior-reviews-19882011) · [Checking assumptions](#checking-assumptions) · [Your own data](#use-your-own-data) · [Theory revisions](#theory-revisions) · [Status](#status-and-validation)

## Install

qtpR needs R 4.5.0 or later; older versions of R cannot install it.

From R-universe, which serves binaries for Windows and macOS:

```r
install.packages("qtpR", repos = c("https://juhalt.r-universe.dev", "https://cloud.r-project.org"))
```

The development version, from GitHub:

```r
# install.packages("remotes")
remotes::install_github("JUhalt/qtpR", dependencies = TRUE, build_vignettes = TRUE)
```

## Quick start

The bundled example holds 556 effects from 58 meta-analyses of the Theory of Reasoned Action, Theory of Planned Behavior and Reasoned Action Approach (1988–2025). Each relation's commitment is a historical benchmark: the first meta-analytic estimate of that relation that comes with a standard error. For 25 of the 46 relations with scored estimates this first review was about one kind of behavior, such as exercise or condom use ([Choosing a starting point](#choosing-a-starting-point) says what follows from that).

```r
library(qtpR)

tpb <- qtp_read(system.file("extdata", "tpb.csv", package = "qtpR"))
fit <- qtp(tpb, commitment = "provided")   # warns about issues to review
summary(fit)
```

```text
Program summary (commitment = 'provided', holdout = 'source', tau = 'relation')
344 rows included from 52 sources; commitments: historical

Prediction accuracy (323 scored rows from 49 sources)
  mean absolute error 0.108   mean CRPS 0.086   95% coverage 0.969
  mean z -0.287 (bias)   mean z^2 0.770 (about 1 if calibrated)
  skill vs cumulative meta-analysis of earlier years (322 rows from 49 sources; positive favors the commitments):
    CRPS -0.018 (SE 0.002)   log score -0.272 (SE 0.025)
    (the SEs assume that the sources share no primary studies; see ?qtp)

In plain words
  Later estimates differed from the commitments by 0.108 on average, and 97%
    fell inside the commitments' 95% prediction intervals, where 95% are
    expected.
  71 of the 323 rows come from relations with fewer than 10 estimates. Their
    intervals can be far too wide or too narrow, so the share inside them says
    little (see "Relations with few rows" in ?qtp).
  On average, the commitments forecast worse than a running meta-analysis of
    the earlier estimates, by 0.018 per estimate (CRPS, in the units of the
    estimates). The 95% CI 0.015 to 0.022 excludes zero. The CI is about these
    commitments only, not about others of their kind.
  This says how well the stated numbers forecast, not whether a theory is true
    or a program is progressive.

Evidence against zero (legacy HQ/TQ; not a measure of accuracy)
  signed TQ, variance-scaled 20.989 over 323 rows
  Bayes factor sum, variance-scaled 22.587 over 323 rows
```

How to read this output (each score is defined under [Scoring formulas](#scoring-formulas)). `commitment = "provided"` scores the commitment stored in the sheet's `delta` column, and the *holdout* (next paragraph) decides which rows count as tests of it. The CRPS (continuous ranked probability score) is the forecast error in effect-size units, lower is better; the log score is the log of the predictive density at the observed value, higher is better. z is the standardized error, the observed value minus the commitment divided by the predictive SD: its mean shows bias, and its mean square should be about 1. *Skill* is the difference in CRPS or log score between the commitment and a meta-analysis of the evidence published earlier, positive when the commitment wins. HQ (hypothesis quality) and TQ (theory quality, the sum of HQ) are Witte's scores of the evidence against an effect of zero ([History](#a-short-history)); *variance-scaled* means that each row's score is multiplied by its squared SE, as in the original analysis scripts.

A row counts as a test of its commitment only if it comes from another source and was not published before the commitment. Here 212 of 556 rows are held out: 118 from the founding meta-analyses themselves (or set apart as their own commitment), 81 rows set apart as levels of a moderator and 13 without a commitment. Of the 344 included rows, 323 have the estimate and SE needed for a score.

The 93 rows that are levels of a moderator (one type of behavior, for example, or one category of a review) are set apart, because a level is not an estimate over all of a review's studies and a simulation found that scoring levels as tests of an overall benchmark makes the stated SE of the skill too small ([`studies/sim4-moderator-levels`](https://github.com/JUhalt/qtpR/blob/main/studies/sim4-moderator-levels/README.md)). Each sits alone under its own label and is its own commitment, so it stays in the data and is never scored: the 81 with an SE count among the founding rows above, and the 12 without one among the rows without a commitment.

Allowing for between-study heterogeneity, including that of the founding estimate itself, 97% of later effects fall inside the benchmarks' 95% predictive intervals, so their stated uncertainty is about right, if anything too wide (mean z² = 0.77, where about 1 is expected). They do overpredict later effects (mean z = −0.29). They also predict later evidence worse than a meta-analysis of the rows published before each observation, by .018 CRPS per observation (SE .002, clustered by source; this SE is about these benchmarks, and says nothing on how early benchmarks forecast in general, see [`studies/skill-interval`](https://github.com/JUhalt/qtpR/blob/main/studies/skill-interval/README.md)). Some later meta-analyses pooled studies that the benchmark's source had pooled too. Without the 79 rows where such a shared study was found these results change little (96% inside, mean z = −0.28, skill −.021), although for 71 rows the lists of studies are not known ([`data-raw/tpb-overlap`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-overlap/README.md)). Meanwhile their evidence-against-zero TQ rises in every year with scored rows but one (2010):

```r
plot(fit, type = "benchmark")  # each commitment and the estimates it had to forecast
plot(fit, type = "accuracy")   # cumulative CRPS skill against the running meta-analysis
plot(fit, type = "evidence")   # cumulative variance-scaled signed TQ (legacy)
```

![Cumulative CRPS skill of the TPB benchmarks against a running meta-analysis, falling over time](man/figures/tpb-accuracy.png)

![Cumulative evidence-against-zero TQ for the same rows, rising over time with one dip in 2010](man/figures/tpb-evidence.png)

`fit$issues` and `qtp_diagnostics(fit)` list, per relation, how its commitment was resolved, how many independent later sources it has, its heterogeneity, converted effect sizes and shared sources. `qtp_trajectory(fit, score)` gives any score by year. `qtp_sensitivity(fit)` repeats the summary under each holdout policy and each Wald threshold (the error rates α = β of the HQ criterion: .01, .05 and .10); each row equals a refit with that `holdout`. The rows at the default α = β = .05:

| Holdout policy | Included | Scored | Signed TQ, variance-scaled | Bayes factor sum, variance-scaled | Mean CRPS | 95% coverage |
|---|---:|---:|---:|---:|---:|---:|
| `"none"` (founders scored against themselves) | 543 | 522 | 37.659 | 39.207 | .062 | .98 |
| `"source"` (default) | 344 | 323 | 20.989 | 22.587 | .086 | .97 |
| `"later"` (published after the commitment's year) | 343 | 322 | 21.044 | 22.563 | .085 | .97 |

The first row scores the data the way the original analysis did. On the data before the corrections described under [Status](#status-and-validation), it reproduces that analysis's TQ (32.07). Of the first row's TQ on the present data, 44% (16.67 of 37.66) comes from rows scored against themselves: 10.08 from the founding estimates and 6.59 from the set-apart moderator levels, each its own commitment. Skill is the same under every policy (CRPS −.018), because the founding rows have no earlier evidence to compare with.

## A short history

**Lakatos (1970)** judged research programs by their predictions. A program is *progressive* when its revisions predict new facts that are later corroborated. It is *degenerating* when revisions only accommodate results already known. As far as we could find, he gave no numerical measure of it, and he doubted that there can be one.

**Meehl (1978, 1990)** argued that the usual test in psychology, a significance test against zero, is too weak to appraise a theory. With large samples almost every directional prediction comes out "significant", whatever the theory's merit. A theory earns credit only for risky predictions: point values or narrow ranges that would be embarrassing if wrong. Meehl (1990) also sketched a corroboration index: how close the observed value came to the predicted one, times how narrow the prediction was, each relative to the range of values plausible beforehand (the *Spielraum*), averaged over experiments.

**Witte and Zenker (2017) and Witte (2025)** turned this into numbers. Witte and Zenker (2017) weigh a hypothesis by a likelihood ratio of point hypotheses (its "corroboration quality"). In the form qtpR computes, a theory states a point effect δ, and each new study is weighed with the likelihood ratio of δ against zero, which has to pass Wald's criterion (1 − β)/α. That gives hypothesis quality (HQ) per test, and theory quality (TQ) as the sum over the theory's hypotheses. Witte (2025) reads rising TQ over time as one of five marks of a progressive program. Two others are how close predicted effects come to observed ones, and how well the theory predicts future events. qtpR computes HQ and TQ (see [Scoring formulas](#scoring-formulas) for how it reads the paper), and it reproduces exactly the original analysis scripts that used them. As the next section shows, though, a likelihood ratio *against zero* rewards any effect closer to δ than to zero, including overshoots. So TQ measures how much better the commitment did than a prediction of zero. That depends on its accuracy, on the size of the effect, and on the number and precision of the studies.

**Forecast evaluation** (Dawid, 1984; Gneiting & Raftery, 2007) measures separately what TQ mixes with the size of the effect: how close each commitment came, and how well it predicted evidence not yet collected. These are the concerns behind Witte's first and fifth criteria. Treat each commitment as a dated forecast: a predictive distribution for evidence not yet collected. Score it with a proper scoring rule, under which a forecaster expects no gain from stating anything but its own forecast, and compare it with a reference forecaster that uses only the evidence available at the time. qtpR's core follows this route:

- **Commitment.** A number fixed at a date, whether a theory's value, an early study or a meta-analysis.
- **Test.** Only data the commitment could not have used.
- **Progress in forecasting.** Later commitments forecast new data better than earlier ones, by more than their extra precision alone would give. This is one mark of scientific progress, not a definition of it ([what they do not measure](#what-the-scores-measure)).

The same calculation can be applied to any field that states effect sizes, rates or constants and accumulates estimates of them. So far we have used it on real data from psychology only.

The chain rule of probability links this to Bayesian model comparison. The sum of log predictive scores of a forecaster that updates on earlier data is its log marginal likelihood, so a difference in cumulative log score is a log Bayes factor. With a fixed starting point, it is a partial Bayes factor that uses the starting data as a training sample. This is why the starting point matters: a prior or benchmark fitted to the same data it is tested on counts that evidence twice. qtpR's log-score skill uses a plug-in τ and scores rows from the same year separately, so it approximates this Bayes factor rather than equaling it.

## What the scores measure

**The premise.** A commitment is treated as a dated forecast of evidence not yet collected. Lakatos (1970) called a program progressive when its predictions are later borne out, and Meehl (1990) gave a theory credit only for risky predictions, numbers that would be embarrassing if wrong. Among Witte's (2025) marks of a progressive program are how close predicted effects come to observed ones and how well the theory predicts future events. qtpR measures one part of this, whether the stated number held on later evidence, with the tools of forecast evaluation. It does not judge whether the predicted fact was new. Proper scoring rules (the CRPS and the log score) give a forecaster no expected gain from stating anything other than its own predictive distribution (Gneiting & Raftery, 2007). Each commitment is scored on evidence that came after it, in the prequential manner of Dawid (1984); the default `tau = "relation"` is the exception, as its spread is estimated from all rows of a relation (`?qtp`). And each commitment is compared with a reference forecaster that uses only the evidence available at the time: a running meta-analysis.

**What they establish.** How far later estimates fell from a commitment, given its stated uncertainty (CRPS, log score); how well that uncertainty fits the later estimates (standardized error, interval coverage); whether the commitment forecast later evidence better than pooling what was already known (skill); and whether a revision forecast new evidence better than its predecessor (`qtp_compare()`, `qtp_versions()`).

**When a simpler method is better.** The scores describe forecasts. They are not the best tests. A test of the mean error tells better whether a number is off (`qtp_check()` runs it: check `commitment_off`). To test whether the estimates drift over time, use the check `trend`. A meta-regression on the year finds more, but it also finds drift that is not there when a few studies are much more precise than the others ([`studies/sim19-trend-sources`](https://github.com/JUhalt/qtpR/blob/main/studies/sim19-trend-sources/report/RECORD.md)). If a commitment states an SD, `commitment_off` shows when it misses by more than that SD allows. It cannot show that a stated SD is too wide. To tell which of two programs on different studies is more accurate, use the squared error of each later mean minus its squared SE (`?qtp_aggregate` has the code). This needs many later sources in both programs. In examples with 6 relations each, one program right and the other off by .05, it put the right one first in .56 to .72 of simulated pairs when one or both had 3 later studies per relation, and in .91 to .99 with 20 ([`studies/stated-sds-together`](https://github.com/JUhalt/qtpR/blob/main/studies/stated-sds-together/README.md)). In a simulation with rules fixed before the run, the scores found more than the best simple method in none of seven comparisons ([`studies/sim14-simple-methods`](https://github.com/JUhalt/qtpR/blob/main/studies/sim14-simple-methods/report/RECORD.md)). In most of them a score could not have won: a proof excludes it, the best score is the same test as a simple one, or "more accurate" was defined by the pooled error. The scores answer another question: how well a commitment and its stated uncertainty forecast later studies, and whether they do so better than the evidence that was already there. [`studies/planning`](https://github.com/JUhalt/qtpR/blob/main/studies/planning/README.md) gives the number of later studies that each question needs.

**What they do not measure.**

- Explanatory scope, coherence or parsimony, or whether a theory is true.
- Whether a predicted number was new when it was stated. Lakatos asks for this; the origin of a number can be recorded, but it is not scored (`vignette("lakatos", package = "qtpR")`).
- Which part was wrong when a number fails. A number follows from a theory only together with other assumptions, for example about the measures and the samples. The data speak about all of them at once.
- Predictions that are not single numbers: a new qualitative fact, a sign, an ordering. A joint statement about several relations is scored relation by relation. A unique (partial) effect is a single number and can be scored as a relation of its own (`vignette("unique-effects", package = "qtpR")`).
- Where a number came from. A good score for a benchmark taken from an earlier estimate says that the estimate generalized, not that a theory specified the magnitude (Step 1 of `vignette("procedure", package = "qtpR")`).
- Whether a theory added anything to what was known. On the TPB sheet, the benchmarks forecast later estimates better on average than one constant, .25, used for all relations (mean CRPS .086 against .112), but neither forecasts them better than the running meta-analysis (next section).
- A verdict. qtpR reports scores and diagnostics, not labels such as "progressive" ([Status and validation](#status-and-validation)).

The scores thus address one mark of progress, that a program's quantitative commitments anticipate later evidence, and only for the part of a program stated as numbers.

**Why HQ and TQ remain, as a legacy index only.** qtpR computes them to reproduce earlier analyses, and it matches the original scripts to 1e-10. They measure the gain over a prediction of zero, not accuracy alone. In simulated programs with equal effects, HQ per test ranked the more accurate of two programs higher in .81 of pairs (CRPS .90). When the more accurate program had the smaller effects, it did so in .10 of pairs (CRPS .91). In four other scenarios it did so in .46 (CRPS .92), and in .12 (CRPS .86) without the one scenario that predicts about zero ([`studies/hq-comparison`](https://github.com/JUhalt/qtpR/blob/main/studies/hq-comparison/report/RECORD.md)). They reward an estimate that overshoots the commitment, grow with the number of studies, and give a constant of .25 for every TPB relation 92% of the benchmarks' variance-scaled TQ (next section). In our simulations, a rule based on cumulative TQ called 61% of programs whose predictions worsened "consistently progressive" ([`studies/sim1-trajectory-labels`](https://github.com/JUhalt/qtpR/blob/main/studies/sim1-trajectory-labels/PROTOCOL.md)). The legacy TQ rule recovered four types of trajectory with a balanced accuracy of .239, at chance level (.25), against .849 for the accuracy rule with provenance metadata. The types were defined by prediction error, the quantity that the accuracy rule uses, so this checks the rule and does not support a label ([`studies/sim2-validation`](https://github.com/JUhalt/qtpR/blob/main/studies/sim2-validation/RESULTS.md)).

## Why evidence against zero is not accuracy

Outside its inconclusive zone, the variance-scaled signed HQ of an observation `y` against commitment `δ` is exactly

```text
s² × log LR = y²/2 − (y − δ)²/2
```

That is half the reduction in squared error achieved by `δ` relative to a forecaster that always predicts zero. Any commitment of the right sign that beats "zero" earns credit, and observations that overshoot the commitment earn more:

```r
qtp_hq(estimate = c(.30, .60), se = .05, delta = .30)[c("signed_scaled", "absolute_error")]
qtp_accuracy(estimate = c(.30, .60), se = .05, delta = .30, tau = .10)[c("z", "crps", "covered_95")]
```

| Observed | Scaled signed HQ | Absolute error | CRPS | Inside 95% interval |
|---:|---:|---:|---:|:---:|
| .30 | .045 | .00 | .026 | yes |
| .60 | .135 | .30 | .237 | no |

Summed over a literature, TQ also grows with the number of studies, and it does not reliably tell a program whose predictions improve from one whose predictions deteriorate. It never falls while estimates stay closer to δ than to zero, whether they overshoot the commitment or fall short of it. It rises with each such estimate precise enough to pass the criterion; for precise studies, that is any estimate beyond about δ/2. The signed form falls only for estimates closer to zero than to δ, and only once they pass the refutation criterion. It also rewards theory-specific content only weakly. On the TPB rows above, a commitment of .25 for every relation, with no theory behind it, earns 92% of the real benchmarks' variance-scaled signed TQ (19.29 vs 20.99) and 94% of their unscaled TQ (123,289 vs 131,514). The accuracy scores separate the two more clearly: the benchmarks have the lower mean CRPS (.086 vs .112) and much better log-score skill (−.27 vs −1.01) ([`tools/naive-commitment.R`](https://github.com/JUhalt/qtpR/blob/main/tools/naive-commitment.R)). Neither beats the running meta-analysis, which is the comparison that asks whether a commitment forecast better than the evidence already available.

## Scoring formulas

All scores use the observation `y`, its sampling standard error `s`, the commitment `δ` (`delta`) and its uncertainty `u` (`delta_se`), on one effect scale. Logs are natural.

**Prediction accuracy** (`qtp_accuracy()`). A commitment is a forecast of the next observed effect. Its predictive distribution is `N(δ, σ²)` with `σ² = s² + u² + τ²`, where `τ` is the between-study SD of true effects. A commitment copied from an estimate in the data is itself one draw from the heterogeneous literature, so `qtp()` adds that estimate's share of `τ²` to `u²` (column `commitment_sd`). Scores:

- **CRPS:** in effect-size units, lower is better; it equals the absolute error when `σ` is zero.
- **Log score:** `log φ(y; δ, σ)`, higher is better.
- **Standardized error:** `z = (y − δ)/σ`, with mean near 0 and mean square near 1 when calibrated.
- **Coverage:** of the 50/80/95% predictive intervals.

With `reference = "cumulative"` each observation is also forecast by a random-effects meta-analysis of all rows of its relation from earlier years. **Skill** is the difference in CRPS or log score, positive when the commitment wins. Its mean has a standard error clustered by source. `plot(fit)` shows its cumulative sum over years. The log-score skill rewards honest uncertainty more sharply, but when two commitments are compared, one observation far outside a narrow forecast can dominate it. Rows published in the same year are scored separately, so its sum is not a Bayes factor.

By default `τ` is estimated once per relation (`qtp_tau()`, DerSimonian–Laird) from all its rows, and both forecasters use it. That gives them the same, stable spread, but it uses evidence published after each forecast. `tau = "prequential"` uses only earlier rows, so no forecast sees later evidence. With few earlier rows that estimate is noisy, and an estimate of zero makes both forecasters overconfident; in our simulations its intervals were often too narrow even with 20 rows per relation. A relation with too few rows borrows the median of the other relations, or 0, and `fit$issues` says how many scored rows did so. Tau needs enough rows: with fewer than 10 estimates in a relation, do not read coverage as support for its commitment (`?qtp`, "Relations with few rows").

**Evidence against zero** (`qtp_hq()`). The log likelihood ratio of `N(δ, s²)` against `N(0, s²)` is

```text
L = [y² − (y − δ)²] / (2s²)
```

Its Wald bounds are `U = log((1 − β)/α)` and `D = log(β/(1 − α))`, which are ±2.944 at the default `α = β = .05`. In the result of `qtp_hq()`, the column `hq_positive` keeps `L ≥ U`, and `hq_signed` also keeps `L ≤ D`; otherwise the score is zero. The column `log_bf` is the log Bayes factor of `N(δ, s² + u²)` against `N(0, s²)`:

```r
qtp_hq(estimate = .30, se = .10, delta = .20, delta_se = .10)$log_bf   # 3.903426
```

A wide `u` lets the Bayes factor favor `δ` even when `y` is closer to zero than to `δ`; such rows are flagged in `bf_misleading`.

How this follows Witte (2025):

- `L` is the natural log of his likelihood ratio. Witte and Zenker (2017) print decimal logs, which equal `L / 2.303`. Witte writes the hypotheses for *d*, and on another scale, such as Fisher's z, the values differ.
- The column `hq_positive` is his HQ on the natural-log scale: `L` once the likelihood ratio passes the criterion, otherwise zero. `hq_signed` adds his rule that a refuted hypothesis is subtracted. qtpR applies it to each observation, subtracting the observed log inverse ratio once that passes (1 − α)/β. Subtracting the criterion itself is another reading.
- The paper prints the aggregate over studies as HQ* = log Σ LR, but it justifies it by noting that likelihood ratios multiply and add only as logs. qtpR follows the justification and sums log ratios. It applies the criterion to each observation before summing. Witte and Zenker (2017) apply it to the accumulated evidence.
- The headline TQ in `summary()` sums `s²`-scaled scores, as the original analysis scripts did. The scaling is not in Witte (2025). It removes each study's precision from the size of its score, though precision still decides whether the score passes the criterion, whereas his likelihood ratio grows with precision. Witte's TQ, as qtpR reads the paper, is the unscaled sum: the last `cumulative` value of `qtp_trajectory(fit, "hq_signed")` (not available when `evidence = "bayes"`). On the TPB rows it is 131,514, against 20.99 scaled, because a few very precise rows dominate it. The Bayes factor is also an addition of those scripts, and its scaled sum is a descriptive index, not a Bayes factor.
- Witte asks for α = β, which is the default.

## Commitments and holdout

`commitment` must be chosen explicitly:

- **`commitment = "provided"`** scores the `delta` column. Record where each commitment came from:
  - **`anchor_type`:** `theory_derived` (a formal model implies the value), `prospective_empirical` (fixed before the evaluation data), `historical` (a retrospective benchmark) or `unspecified`.
  - **`anchor_id`:** the source it came from. Use the row's own `source_id` when that source is in the data, or `external` otherwise. Theory-derived commitments without an `anchor_id` are treated as external, and other unmatched IDs trigger a spelling check. Instead of `anchor_id`, a sheet may give author–year labels in a `source` column and an `anchor_source` column, as the bundled `tpb.csv` does; `qtp()` then matches them to `source_id`.
  - **`anchor_year`:** the year the commitment was fixed. Without it no row counts as a retrodiction: rows published before the commitment are scored, and an issue line counts the scored rows whose commitment has no `anchor_year`.
- **`commitment = "earliest"`** uses the first estimate of each relation in the data. Tied earliest estimates from different sources are pooled (`ties = "pool"`) or dropped (`ties = "drop"`). The earliest estimate in a spreadsheet is an empirical benchmark, not a theoretical prediction, and not necessarily the earliest in the literature.

`holdout = "source"` (default) scores only rows from other sources that do not predate the commitment. `"later"` also drops rows from the commitment's own year. `"none"` scores everything, including founders against themselves. Rows without a commitment are never scored.

Enter `delta_se = 0` for an exact prediction. For an empirical commitment from outside the data, record its full uncertainty in `delta_se`, including between-study heterogeneity if it is a single study's estimate. A blank `delta_se` on a scored row whose commitment is neither theory-derived nor copied from an estimate in the data is an error: `qtp()` stops and names the rows, because a simulation showed that reading such a blank as 0 changes the results (see "Missing commitment uncertainty" in `?qtp`). A blank on a theory-derived commitment is still scored as exact, and a blank on a commitment copied from the data still keeps its share of `τ²`; `qtp()` lists both among its issues.

## Choosing a starting point

Suppose a theory says attitudes should predict intentions. The first primary study reports a correlation of .15, and a later meta-analysis reports .30. A subsequent study finding .16 is close to the first study, below the pooled benchmark and consistent with the theory's directional prediction. All three statements can be true. Each starting point asks a different historical question: how well did the first study anticipate later samples, and how well did the pooled estimate anticipate evidence collected after the review? If the theory specified only a positive association, both numbers came from data.

| Starting point | What a later comparison can tell you |
|---|---|
| A numerical prediction derived from the theory | How closely later observations match the magnitude the theory specified. Record the derivation and date. |
| An early primary study | How well that study's estimate generalizes to later samples. Retain its sampling uncertainty. |
| A dated meta-analysis | How well the pooled estimate predicts subsequent evidence for the same relation and population. Record which samples supplied the estimate. |
| A dated theory revision | Whether the revised prediction improves on the predecessor when both are scored on the same eligible outcomes. |

The TPB example uses the first eligible meta-analysis of each relation as a **historical benchmark**. That supports a precise claim: how well early pooled estimates anticipated later findings. The stronger claim that the theory itself predicted a particular magnitude needs a source showing where the theory committed to that number. In `commitment = "earliest"`, *earliest* means the first eligible estimate **in the supplied data for that relation**. An earlier primary study may exist outside the sheet. A pooled estimate can be more precise, but that precision alone cannot establish that the theory committed to its value.

Twenty-five of the 46 relations with scored rows take their benchmark from a review of a single behavior domain: exercise (Hausenblas et al., 1997), condom use (Albarracín et al., 2001; Sheeran & Taylor, 1999; Sheeran et al., 1999), blood donation (Bednall et al., 2013), pro-environmental behavior (Bamberg & Möser, 2007) and starting a business (Schlaegel & Koenig, 2013). These relations hold 119 of the 323 scored tests. Of those, 67 come from a review of another single domain, 43 from reviews of several domains and 9 from a review of the same domain (judged from the titles and abstracts of their sources). For these relations a score measures how well one domain's early estimate anticipated later estimates from many domains. The benchmark is the earliest estimate with a standard error by design, not because of its scope.

**Is such a first estimate a fair starting point?** Over these relations together, yes. *Fair* means only that starting from one behavior does not itself cause many misses (later estimates outside the 95% interval). It does not mean that the first estimate predicts well, or that the theory is right. In a simulation such a start added at most .012 to a miss rate of about .06, because most later reviews are about one behavior each, too ([`studies/sim21-one-behavior-start`](https://github.com/JUhalt/qtpR/blob/main/studies/sim21-one-behavior-start/report/RECORD.md)). The limit was .025. The simulation used the sheet before the last corrections of 2027-01-01, when 27 relations had such a start. It was not repeated. The formulas of the study give at most .016 for the present sheet. In single relations such a start can add more: in `DescNorm_to_Int`, `MoralNorm_to_Int`, `MoralNorm_to_Beh`, `PastBeh_to_PBC`, `PastBeh_to_SN`, `SE_to_Int` and `SN_to_Beh`. There a miss alone does not show that the theory failed, because differences between behaviors may be the reason. It does not clear the theory either. An example is `SN_to_Beh`: it starts at .09 for exercise, below all 20 later estimates, and five of them, .31 to .41, lie outside its interval. Whether exercise is the reason cannot be checked, because the sheet has no later review of exercise for this relation. The other three misses among the 119 tests are in `Att_to_MoralNorm` (two) and `MoralNorm_to_Int` (one).

The figure shows this design for the four TPB relations with the most scored estimates. The founding meta-analysis sets δ, which then stays fixed. Estimates from other sources published in or after that year are scored against the 95% predictive interval around δ. Its caption gives the caveats: τ is estimated from the same rows that are scored, so the coverage is optimistic, and two very precise estimates from one source set most of τ in two panels. [`tools/benchmark-figure.R`](https://github.com/JUhalt/qtpR/blob/main/tools/benchmark-figure.R) draws the figure and checks each claim in the caption against the data.

![Four panels, one per TPB relation. In each, the founding meta-analysis's value is a horizontal line starting at its year, later estimates are points with confidence intervals, and a pale bar behind each scored estimate shows the 95% predictive interval around the founding value. 140 of 142 scored estimates fall inside their interval.](man/figures/tpb-benchmark.png)

To compare starting points fairly, fix each prediction, then score both on the same observations collected after the later benchmark was set. Exclude samples used to form either estimate: in the example above, studies already pooled into the .30 estimate cannot supply an independent test of it. Use `commitment = "provided"` for dated commitments and `qtp_compare()` for paired predictions. The holdout policies in `qtp_sensitivity(fit)` change which observations are scored against the existing commitment. Trying a different founding value requires supplying that value.

## Reviews as checkpoints (study-level data)

The rows of the TPB example are meta-analytic estimates, and meta-analyses of one relation pool many of the same primary samples. Scoring reviews against later reviews therefore:

- partly scores a review against its own data, because later reviews re-pool most of its samples;
- counts a sample once for every review that pools it, so a running meta-analysis of reviews double counts;
- understates heterogeneity, because pooled estimates vary far less than the samples they pool (their spread reflects only about 1/k of the between-sample variance `τ²`);
- clusters standard errors by source, which misses the samples that different sources share.

`qtp_reviews()` works with the primary samples instead. Every sample enters once, and each review (a meta-analysis, systematic review or data evaluation) is scored as a forecast of the samples it did not pool and could not have pooled, against a running meta-analysis of all earlier samples. The forecast target is the published sample estimates, not true effects: a review that anticipates publication bias is right about the literature it forecasts.

**Two sheets.** Write them with `qtp_template(type = "samples")` and `qtp_template(type = "reviews")`, and read them back with `qtp_read(path, type = )`:

| Sheet | One row per | Columns |
|---|---|---|
| samples | effect estimate of a primary sample | `sample_id` (an independent sample or cohort), `paper_id` (its report, the cluster for standard errors), `relation`, `year` (of the first report), `estimate` and `se` on one analysis scale per relation (Fisher z for correlations), `pooled_in` (`;`-separated IDs of the reviews that pooled this sample for this relation) |
| reviews | review and relation | `review_id`, `relation`, `year` (published), `cutoff_year` (last year searched), the published `estimate`, `se` and `tau`, `k` (samples pooled), `model` (`random`, `fixed` or `other`), `kind` (`review` or `theory`), `corrected` (TRUE for an artifact-corrected estimate, otherwise blank), and optionally `metric` and `label` |

Which samples each review pooled comes from `pooled_in`, from a membership sheet (`qtp_template(type = "membership")`: one row per review and sample or paper, coded from each review's table of included studies), or both. Without a `pooled_in` column and without a membership sheet, `qtp_reviews()` stops, unless `membership = FALSE` declares that no sample in the data was pooled. A `pooled_in` column that is blank in every row is read as "no sample was pooled", with a warning. Several effects from one sample (measures, time points) are averaged into one composite.

**Example.** The bundled sheets are hypothetical: 12 samples of one relation (`att_int`, on the Fisher z scale) from 10 papers published 2009–2028, and two reviews. R1 (2020) pooled s1–s6; R2 (2026) pooled s1, s3–s5 and s7–s10.

```r
samples <- qtp_read(system.file("extdata", "checkpoint-example-samples.csv", package = "qtpR"),
                    type = "samples")
reviews <- qtp_read(system.file("extdata", "checkpoint-example-reviews.csv", package = "qtpR"),
                    type = "reviews")
fit <- qtp_reviews(samples, reviews, tau = .05)   # warns about 3 issues to review
fit
```

```text
<qtp_review_fit> 12 samples (10 papers), 2 reviews of 1 relation
  commitment = 'published', holdout = 'after_cutoff', reference = 'cumulative', tau = supplied
  paper_cor: estimated (att_int 1.00 from 2 multi-sample papers)
  scored: 8 review-sample pairs from 6 papers; not scored: 14 pooled, 2 same paper
  3 issue(s): see fit$issues and qtp_diagnostics()
Use summary(), qtp_progress(), qtp_decompose(), qtp_membership() and plot() for results.
```

`tau` is supplied because 12 samples estimate it at 0, and an estimate of 0 from so few samples does not show that the true effects are equal. The value .05 is assumed for this example. The issues: R1 and R2 report 7 and 9 samples but have 6 and 8 in the data (s2 and s6 may be unrecorded R2 members); `paper_cor`, the correlation of true effects within a paper, rests on two papers; and 6 papers are too few for reliable conditional standard errors.

```r
summary(fit)
```

```text
Review checkpoints: published commitments, holdout 'after_cutoff', reference = cumulative meta-analysis
 review  year  cutoff  k  in_data  scored  papers    CRPS    log  cover95  mean_z   skill CRPS (SE)  expected
 R1      2020    2020  7        6       6       6  0.0449  1.139     1.00   -0.87  -0.0113 (0.0034)   -0.0011
 R2      2026    2026  9        8       2       2  0.0225  1.558     1.00   -0.27   0.0084 (0.0045)    0.0004
 all                                    8       6  0.0393  1.244     1.00   -0.72  -0.0063 (0.0016)   -0.0008
expected: the skill that greater precision alone would give if the effect were stable.
Skill SEs are conditional on the published values (fewer than 10 papers: unreliable).
qtp_progress() tests whether checkpoints beat the reference, and each other, beyond their precision.

In plain words
  Later samples differed from the checkpoints by 0.059 on average, and 100%
    fell inside the checkpoints' 95% prediction intervals, where 95% are
    expected.
  On average, the checkpoints forecast worse than a running meta-analysis of
    the earlier samples, by 0.006 per sample (CRPS, in the units of the
    samples), but 6 papers are too few to say how certain that is.
  This says how well the stated numbers forecast, not whether a theory is true
    or a program is progressive.
```

R1 forecast the six samples published after 2020 with a mean CRPS of .045 and trailed the running meta-analysis by .011 per sample (SE .003, clustered by paper). R2 beat it by .008 on two samples. A review's predictive uncertainty adds to its published SE the heterogeneity its weights carry, so neither forecaster gains from how heterogeneity is counted (formulas in `?qtp_reviews`).

**What is scored.** Each sample gets one status relative to each review:

```r
qtp_membership(fit)
```

```text
   relation sample_id paper_id year R1 R2
1   att_int        s1       P1 2009  P  P
2   att_int        s2       P2 2010  P  S
3   att_int        s3       P2 2010  P  P
4   att_int        s4       P4 2018  P  P
5   att_int        s5       P5 2019  P  P
6   att_int        s6       P5 2019  P  S
7   att_int        s7       P7 2021 R*  P
8   att_int        s8       P8 2023 R*  P
9   att_int        s9       P9 2025 R*  P
10  att_int       s10      P10 2026 R*  P
11  att_int       s11      P11 2027 R* R*
12  att_int       s12      P12 2028 R* R*
```

| Status (code) | Meaning | Scored by default | Why |
|---|---|:---:|---|
| pooled (`P`) | the review lists the sample | no | a review cannot forecast its own data |
| same paper (`S`) | not pooled, but from the paper of a member | no | it shares that paper's effect with the review |
| missed (`M`) | published before the cutoff year, not pooled | no | available but left out, perhaps for reasons tied to its effect |
| cutoff year (`C`) | published in the cutoff year, not pooled | no | it may or may not have been searchable |
| after cutoff (`A`), after review (`R`) | published after the cutoff year, or after the review | yes | the review could not have pooled it |

`*` marks the scored samples. `holdout = "after_review"` scores only `R`; `"outside"` adds missed and cutoff-year samples as retrodictions (`T` for theory values); `"none"` scores everything. `qtp_sensitivity(fit)` repeats the summary under every holdout and commitment without refitting. `qtp_diagnostics(fit)` gives, per review, its coverage of the data, the `tau` behind its published SE, the gap between its published value and a recomputation from its members, and the counts by status. `plot(fit)` draws the samples by year with each review's value, band and cutoff.

**Did later reviews forecast better?** `qtp_progress()` compares successive reviews on the samples neither could have pooled, and each review with the running meta-analysis:

```r
progress <- qtp_progress(fit, seed = 1)
progress
```

```text
Progress of checkpoints (1 relation; 2000 null draws, seed 1; paper_cor att_int = 1.00)
  published commitments, holdout 'after_cutoff', pairs = 'successive'
  tau att_int = 0.050 (supplied)

att_int  R1 (2020) -> R2 (2026): 2 new samples from 2 papers both could not have pooled
  1. R2 forecast them better by 0.027 CRPS (conditional SE 0.010; t on 1 df, p = .23)
  2. Expected from R2's greater precision alone: 0.0025
  3. Stable-effect test (gain beyond precision, both values treated as estimates): p = .094 (MC SE .009)
  4. Pooled estimate moved by -0.060 (overlap-aware SE 0.031, overlap r = .55): z = -1.97, p = .049
  Note: 2 papers. Treat this as an illustration of the method, not as evidence.

Checkpoints vs cumulative meta-analysis (stable-effect test of skill beyond precision):
  R1: skill -0.0113, expected -0.0011, p = .15 (MC SE .01); 6 samples from 6 papers
  R2: skill +0.0084, expected +0.0004, p = .052 (MC SE .007); 2 samples from 2 papers
```

| Question | Look at | Interpretation |
|---|---|---|
| 1. Did the later checkpoint forecast these new samples better, taking both published values as given? | `crps_gain` ± SE, `crps_gain_p` (t, G − 1 df for G papers) | About these two numbers and these samples only |
| 2. How much better should it be just from being more precise? | `expected_crps_gain` | A later review is expected to win slightly even if nothing changed |
| 3. Is the improvement more than precision explains, treating both checkpoints as estimates of a stable effect? | `p_stable_crps` | A small p-value says that the gain does not fit a stable effect. With a gain above the expected one, that is what better forecasting beyond precision looks like; a drifting effect or selective publication can also cause it |
| 4. Did the pooled estimate itself move? | `change`, `change_p` (overlap-aware) | About estimates; needs no new samples; little power when the effect drifts |
| Does a checkpoint beat simply pooling all earlier samples? | `progress$reviews`, `p_stable_crps` | Skill beyond precision |

The answers can differ, and here they do. Two samples from two papers leave the conditional t test 1 degree of freedom (p = .23). The stable-effect test treats both reviews as estimates and gives p ≈ .09, a Monte Carlo p-value from 2,000 draws of a model in which the effect is stable (the printed MC SE shows its precision; the seed is stored, so the result can be reproduced). The change test (p = .049) asks only whether the pooled estimate moved, allowing for the samples the two reviews share (overlap r = .55). This example shows the mechanics, not learning; section 8 of `vignette("getting-started", package = "qtpR")` shows the tests on simulated programs. Answer 1 and the summary's skill SEs take the published values as fixed, so they come out "significant" more often than their level even when nothing changed: they are not tests of change. `qtp_overlap()` remains available as a low-level calculator of the overlap of two lists of sample IDs.

**Why a review beat or trailed the meta-analysis.** `qtp_decompose()` splits each review's skill exactly into three parts:

```r
qtp_decompose(fit)
```

```text
Skill of the published reviews against the cumulative meta-analysis, decomposed
  total = analysis + selection + recency, for every decomposed review-sample pair:
    total     = S(published)  - S(cumulative)
    analysis  = S(published)  - S(recomputed)   estimator, corrections, coverage gap
    selection = S(recomputed) - S(available)    which available samples were pooled
    recency   = S(available)  - S(cumulative)   samples from the cutoff year on
  S is minus the CRPS (crps columns) or the log score (log columns): positive values
  favor the first-named forecaster. expected_*: the value from precision alone if the
  effect were stable. SEs are clustered by paper.

 group component n clusters     crps crps_se expected_crps      log  log_se expected_log
    R1     total 6        6 -0.01127 0.00342      -0.00114 -0.20614 0.06724     -0.02470
    R1  analysis 6        6 -0.00096 0.00018       0.00055 -0.01469 0.00490      0.01170
    R1 selection 6        6  0.00000 0.00000       0.00000  0.00000 0.00000      0.00000
    R1   recency 6        6 -0.01031 0.00331      -0.00169 -0.19145 0.06380     -0.03640
    R2     total 2        2  0.00840 0.00452       0.00037  0.15205 0.08516      0.00825
    R2  analysis 2        2  0.00467 0.00316       0.00062  0.08920 0.05723      0.01403
    R2 selection 2        2  0.00455 0.00218      -0.00011  0.07904 0.04413     -0.00236
    R2   recency 2        2 -0.00082 0.00082      -0.00015 -0.01619 0.01619     -0.00341
```

*Analysis* compares the published value with a random-effects pool of the review's members in the data (estimator, corrections, metric, members the data lack); *selection* compares the members with every sample available before the cutoff (inclusion decisions); *recency* compares the samples available at the cutoff with all earlier samples (evidence published since). R1's deficit is almost all recency (−.0103 of −.0113): the samples published after 2020 are smaller than those before. R1 pooled every sample available to it, so its selection part is 0. Each part has its precision-only expectation, so signs can be read against what precision alone predicts.

**Rival explanations.** A later review may forecast better because the effect changed, or because the samples changed: new methods, measures or populations. Strata separate the two. In this simulated program a new method, used by more papers each year, lowers the effect by .12:

```r
set.seed(1)
sim <- qtp_simulate_reviews(method_effect = -.12, tau = .08)
fit_m <- qtp_reviews(sim$samples, sim$reviews, moderators = "method")
by_method <- qtp_progress(fit_m, by = "method", seed = 1)
by_method$strata[c("review_a", "review_b", "stratum", "n", "crps_gain", "crps_gain_se")]
qtp_aggregate(fit_m, by = "method")[c("group", "accuracy_n", "skill_crps", "skill_crps_se")]
```

```text
  review_a review_b stratum  n    crps_gain crps_gain_se
1    R2008    R2015     new 34  0.008940324  0.002223688
2    R2008    R2015     old 14  0.002215937  0.003694983
3    R2015    R2022     new 21  0.004834288  0.003962244
4    R2015    R2022     old  6 -0.010735143  0.004251339
  group accuracy_n    skill_crps skill_crps_se
1   new         92 -0.0065562234   0.002393778
2   old         52  0.0007037202   0.002071980
```

The later reviews forecast new-method samples better, and old-method samples no better or worse: the signature of a change in the mix of samples, not in the effect. The reviews also trail the running meta-analysis on new-method samples only, because it absorbs the growing share of new-method samples sooner. Strata are descriptive and have no stable-effect test, because the reviews estimate the mean over all samples.

| Pattern | Points to |
|---|---|
| Gains only in new-method samples | A change in the mix of methods or measures (composition) |
| Gains in all strata | A change in the reviews or in the effect |
| A published value far from the recomputation from its members (`discrepancy` in `qtp_diagnostics()`, the analysis part of `qtp_decompose()`) | Corrections or the metric |
| Early reviews overpredict large or registered samples | Publication practice |

Publication practice can also produce a rejection of the stable-effect test. When the mean effect over conducted studies is stable, but studies that are not significant in the expected direction are published less often and sample sizes grow, the test can detect change in the published literature rather than in the true effect. In a simulation with a true mean of .30, a publication probability of .2 for such studies, and sample sizes growing 5% a year (SEs drawn from .072–.216 in 2000 and from .035–.104 in 2030), `p_stable_crps` rejected in .085 of review pairs at a nominal .05, above the limit of .075. With a probability of .5, with constant sample sizes, or with smaller SEs late rather than larger SEs early, it stayed below .075, although three single tests of a review against the reference reached .077 to .081 in two other conditions (test SIM-012 in `studies/sim3-defaults/`; the paragraph "Selective publication and growing samples" under limitation 10 of `?qtp_progress` gives the rates and the scope). The rates that exceeded do not use a reference, so another reference would not lower them.

**Knowledge progress and theory progress.** Reviews summarize what the evidence says; a theory commits to values of its own. In both terms, progress means better forecasts of later evidence and nothing more. Enter a dated theory value as a reviews-sheet row with `kind = "theory"` and its stated uncertainty in `se` (0 for an exact value). It has no members, the samples published before it are retrodictions, and its pairs are kept apart from the chain of reviews:

```r
theory <- data.frame(review_id = "T1", relation = "att_int", year = 2015, cutoff_year = 2015,
                     estimate = .25, se = 0, kind = "theory", metric = "fisher_z")
fit_t <- qtp_reviews(samples, merge(reviews, theory, all = TRUE), tau = .05)
qtp_progress(fit_t, seed = 1)$pairs[c("block", "review_a", "review_b", "n", "crps_gain",
                                      "expected_crps_gain", "p_stable_crps")]
```

```text
             block review_a review_b n   crps_gain expected_crps_gain p_stable_crps
1          reviews       R1       R2 2  0.02715524        0.002500521    0.09395302
2 theory_vs_review       R1       T1 6  0.01097267        0.004621614    0.36581709
3 theory_vs_review       R2       T1 2 -0.01527401        0.002184200    0.05697151
```

In `theory_vs_review` pairs, positive gains favor the theory value: T1 forecast the six samples after 2020 better than R1 did, and the two after 2026 worse than R2. The review pair R1 → R2 is unchanged.

**Entering published reviews.** All samples and reviews of a relation must be on one analysis scale. Two helpers convert reported values:

```r
qtp_fisher_z(.30, n = 103)                         # a sample's correlation and N
qtp_se_from_ci(.18, .32, transform = "fisher_z")   # SE from a review's 95% CI for r
```

```text
   estimate  se
1 0.3095196 0.1
[1] 0.0381804
```

| What the review reports | `estimate` | `se` | `tau` | `model` |
|---|---|---|---|---|
| Random-effects mean with a Wald 95% CI (DL, REML, PM; RevMan) | on the analysis scale (log OR, Fisher z, ...) | `qtp_se_from_ci(lower, upper, transform = )` | reported τ, transformed (from τ², not I²) | `random` |
| Fixed- or common-effect mean | as above | as above | blank | `fixed` |
| Hartung–Knapp–Sidik–Jonkman interval | as above | `qtp_se_from_ci(..., df = k - 1)` | reported τ | `other` |
| Multilevel or robust-variance meta-analysis | as above | its SE | reported total τ | `other` |
| Hunter–Schmidt bare-bones (r̄, SD_r, SD_ρ) | `atanh(r̄)` | about `SD_r / (sqrt(k) * (1 - r̄²))` | about `SD_ρ / (1 - r̄²)` | `random` |
| Psychometric (artifact-corrected) estimate | prefer the bare-bones values; otherwise set the `corrected` column to TRUE | | | |
| Bayesian meta-analysis | posterior mean | posterior SD | posterior median τ | `other` |
| A theory or model prediction | the predicted value | its stated uncertainty (0 = exact) | blank | `kind = theory` |

`?qtp_reviews` has the full guide (including physical-constant adjustments) and the formulas. The assumptions and limitations (plug-in τ, membership errors, scope, few papers) are listed in `?qtp_progress`.

## Worked example: eight TPB intention–behavior reviews, 1988–2011

Intention → behavior is the core link of the theories of reasoned action and planned behavior. Eight meta-analyses estimated it between 1988 and 2011. Do later reviews forecast new samples better than earlier ones? The bundled files hold 140 samples from 119 papers (1956–2016), transcribed independently by two coders from the per-study tables of seven reviews (three of the eight checkpoints and four domain-specific reviews that are not checkpoints) and reconciled against the page images. They also hold the eight reviews, with their search cutoffs, and which samples each review pooled. Sources, coding rules, derivations and known problems are in [`inst/extdata/tpb-ib/`](https://github.com/JUhalt/qtpR/blob/main/inst/extdata/tpb-ib/README.md).

```r
ex <- function(f) system.file("extdata", f, package = "qtpR")
samples <- read.csv(ex("tpb-ib-samples.csv"))
reviews <- read.csv(ex("tpb-ib-reviews.csv"))
members <- read.csv(ex("tpb-ib-membership.csv"))

fit <- qtp_reviews(samples, reviews, membership = members)   # warns about issues to review
summary(fit)
qtp_progress(fit, seed = 1)
qtp_decompose(fit)
```

Each review is scored only on samples dated after its search cutoff that it did not pool (380 review–sample pairs from 57 papers). Fisher z scale; CRPS skill against a running (cumulative) meta-analysis of all samples published in earlier years than each new sample (from other papers), positive when the review wins:

| Review | Cutoff | Pooled z (r) | New samples | 95% coverage | Mean z | Skill (SE) | Expected from precision |
|---|---:|---:|---:|---:|---:|---:|---:|
| Sheppard et al. 1988 | 1986 | .59 (.53) | 73 | .97 | −.35 | +.006 (.002) | −.002 |
| Kim & Hunter 1993 | 1986 | .50 (.46) | 73 | .96 | −.06 | +.021 (.006) | −.001 |
| Van den Putte 1993 | 1988 | .73 (.62) | 70 | .97 | −.78 | −.043 (.009) | −.001 |
| Randall & Wolff 1994 | 1992 | .48 (.45) | 52 | .92 | −.01 | +.017 (.009) | −.000 |
| Ouellette & Wood 1998 | 1994 | .60 (.54) | 44 | .95 | −.39 | −.003 (.003) | −.003 |
| Notani 1998 | 1995 | .47 (.44) | 36 | .92 | .02 | +.019 (.012) | −.002 |
| Armitage & Conner 2001 | 1997 | .51 (.47) | 27 | .89 | .00 | +.010 (.009) | −.001 |
| McEachan et al. 2011 | 2010 | .42 (.40) | 5 | 1.00 | .84 | −.054 (.031) | .000 |
| All | | | 380 | .95 | −.26 | +.001 (.002) | −.001 |

What it shows:

- **No gain in forecasting beyond precision was found.** Taken together, the published reviews forecast new samples about as well as pooling everything available (+.001 CRPS, SE .002). Successive reviews do not improve on their predecessors: the gain pooled over the seven pairs is −.0015 (stable-effect p = .26). The estimate wanders around r ≈ .45–.50, and its forecasts are dominated by large between-sample heterogeneity (τ ≈ .30 on the z scale).
- **One review overshot.** Van den Putte's 1993 estimate (r ≈ .62) overpredicted the next 70 samples. It forecast them worse than Kim & Hunter's estimate from the same year (by .063 CRPS, p < .001), and Randall & Wolff (1994) corrected it.
- **How a review is pooled matters as much as which studies it pools.** `qtp_decompose()` splits each review's skill into analysis, selection and recency. For the three reviews with per-study tables, the *analysis* part is the largest: their bare-bones, N-weighted estimates forecast better than a random-effects re-pool of their own samples. The re-pool gives small samples with high correlations more weight on the z scale.
- **What this is, and what it is not.** This tests *knowledge progress*: did successive summaries of the evidence forecast better? The theory itself states no number for intention → behavior, so these results do not test *theory progress*. A dated theory value would be entered as a `kind = "theory"` row (see above).

Limits of this example:

- **Membership is incomplete for five reviews.** They print only reference lists, so only their samples that appear in the other reviews' per-study tables are linked. As a result, the "missed" counts mostly reflect differences in scope.
- **Most samples after 1992 come from domain-specific reviews** (condom use, screening, organic food, disability). Later checkpoints are therefore scored on a narrower set of behaviors; use `moderators = "domain"` to stratify.
- **Review SEs are derived, not printed,** and three of them (Ouellette & Wood; Notani; Armitage & Conner) use a proxy N. Notani (1998) is entered as a fixed-effect mean without a τ, because the interval it prints depends only on its number of tests. Its earlier coding (a τ of .13 and a larger SE read from that interval) gave the same scores to the digits shown here.
- **McEachan et al. (2011) has only 5 later samples from 4 papers.**

`qtp_check(fit)` on this intention–behavior fit shows which assumptions to worry about (next section).

**A second worked example.** `vignette("itt", package = "qtpR")` applies the same steps to integrated threat theory: realistic and symbolic threat → attitudes towards migrants, with 81 realistic-threat and 78 symbolic-threat samples (89 distinct samples) and three reviews (2006–2020) as checkpoints. Every sample comes from the latest review, so only the two earlier reviews can be scored; the files and their caveats are in [`inst/extdata/itt/`](https://github.com/JUhalt/qtpR/blob/main/inst/extdata/itt/README.md).

## Checking assumptions

`qtp_check()` runs about 40 checks on a `qtp()` or `qtp_reviews()` fit, grouped by the assumption they test. `print()` gives the overview: one verdict per assumption, and the checks that did not pass. Here `fit` is the intention–behavior fit of the worked example above, not the `tpb.csv` fit of the Quick start:

```r
chk <- qtp_check(fit, B = 200, seed = 1)
chk
```

```text
Assumption checks for a qtp_review_fit: 380 scored review-sample pairs (380
  with skill) from 57 papers in 8 review x relation groups
tau = 'relation' (DL); auxiliary tau for checks: PM; resampling: 200 draws,
  seed 1
45 checks: 0 FAIL, 1 WARN, 13 NOTE, 25 PASS, 6 N/A (60 findings in x$flags)

  PASS  1. Data integrity (7 checks)
  PASS  2. Heterogeneity (tau) (8 checks)
  NOTE  3. Independence and dependence (5 checks)
        note: icc_z, few_clusters_relation
  NOTE  4. Normality, calibration and scale (9 checks)
        note past an untested cut-off: pit_commitment, pit_reference; note:
          pit_interpretation, coverage_narrow, ref_coverage_narrow
  WARN  5. Exchangeability and comparability (10 checks)
        warn: trend; note past an untested cut-off: published_vs_recomputed;
          note: effect_type, commitment_off, significance_line
  NOTE  6. Influence (5 checks)
        note: influence_review, skill_log_tails
  N/A   7. Legacy HQ/TQ and Bayes factor assumptions (1 check)

FAIL = assumption likely violated; WARN = possible problem; NOTE = worth
  reading (descriptive, a known limitation, or a finding too weak for a
  warning); PASS = no problem found; N/A = could not be tested.
Past an untested cut-off: chance alone may do this often, so it is not a
  verdict. It may still be a real problem: read these notes first.
print(x, detail = TRUE) shows each test's result and what to try next;
  summary(x) gives one row per check with its verdict and advice.
```

`print(chk, detail = TRUE)` shows each test's statistic and threshold, followed by a line starting `Try:` with what to do or try next. `summary(chk)` returns one row per check with its verdict and advice. The verdicts are:

- **FAIL:** the assumption is likely violated.
- **WARN:** a possible problem.
- **NOTE:** worth reading: a descriptive result, a known limitation, or a finding too weak for a warning.
- **PASS:** no problem found.
- **N/A:** the check could not be run on this fit.

Only a few checks can give FAIL or WARN: those whose rule rests on published work or on a simulation of ours, and an interval whose bounds are reversed, which is an error by definition. All other cut-offs are conventions: nobody has tested them for this use, or a test showed that they do not support a warning. A figure past one of them is a **note past an untested cut-off**. Read these notes first, because some point to real errors; but do not count them as failures. The table in `?qtp_check` ("Which checks can warn") gives the support for each.

**An example from the output above.** `significance_line` gives a note: 14 results lie just above the line of significance, and about 9 are expected. Selective publication can cause this. But in simulated programs with the layout of these data the note came about as often without selection (.034) as with strong selection (.050). So here it says little.

**A finding is not a verdict on the commitment.** The checks assume normal effects, right SEs and a complete record. In simulations with 20 studies per relation, strong skew (τ = .25) gave at least one finding against a *right* commitment in 87% of programs. When half of the nonsignificant results were unpublished it was up to 85%, and when four in five were, 88% to 100%. Chance gives about 15%. A wrong commitment gives the same findings, so do not dismiss one: look at the estimates, the SEs and the record, and name every explanation that is left (`?qtp_check`, "When a right commitment gets a finding").

`?qtp_check` describes each check and its rule, group by group. The checks:

| Assumption | What is checked |
|---|---|
| Data integrity | Values repeated across relations (copy or shift errors), estimates outside their own CI, sign flips, outliers, SEs rounded from intervals, implausible implied N |
| Heterogeneity (τ) | DL τ against its Q-profile CI, agreement of DL, PM and REML, influential rows, small k, whether the results change under another τ or a leave-one-out τ, and whether a supplied τ fits |
| Independence | Clustering of scores within sources or papers (ICC, design effect), effective number of clusters, primary-study overlap |
| Normality and calibration | PIT uniformity (Anderson–Darling and KS, with one row per cluster resampled), tails, 50% and 95% coverage per group, for the commitments and the reference model separately, and predictive mass beyond \|r\| = 1 |
| Exchangeability | Effect types (observed, corrected, partial), commitments far from later evidence or off their mean, time trends, small-study patterns, too many results just above the line of significance, inconsistent relation labels, published against recomputed review estimates |
| Influence | Whether one row, source, relation or review drives a mean score |
| Legacy HQ/TQ | Decisions in the inconclusive zone, decisions that change once τ is allowed, concentration of TQ, misleading Bayes factors |

In the intention–behavior example calibration is the weak point, in two ways:

- **The forecasts are too high.** Later samples fall below the reviews' forecasts more often than chance allows: 58% of the PIT values fall in the lowest four deciles, where 40% are expected, and the mean z is −.26. The test resamples one sample per paper, and its null includes the error that all samples scored against one review share through that review's estimate. Its median p is .011 (`B = 200, seed = 1`). The check compares twice this value, .021, with .05. The finding is a note and not a warning, because the error of an estimated τ can cause it as well. So can skew: these samples have a skewness of 1.1, and in a simulation with a skewness of 1 and τ = .25 this check gave a finding against a right commitment in 18% of programs with 20 studies per relation and in 38% with 40 (chance: 5% to 6%) ([`studies/sim17-distributions`](https://github.com/JUhalt/qtpR/blob/main/studies/sim17-distributions/report/RECORD.md)).
- **The spread is not normal.** 95% coverage is about right, but for two reviews only a third of samples fall inside the central 50% interval, where half should. The coverage check gives notes. With an estimated τ it never gives more, and across the eight review groups the finding would not be strong enough for a warning anyway (Holm-adjusted p .16).

The reference meta-analysis fits worse still (median p < .001), so the shared normal model with one τ is part of the problem, not only the reviews. Skill, being a difference between the two forecasters, is less affected. The trend check compares early with late papers in pairs. It finds sample estimates falling by .11 (z) per decade (p = .002), in line with the shift towards domain-specific samples noted above. This is the one warning here, so take the drift seriously.

## Use your own data

Run this example in an empty folder: `qtp_template()` will not overwrite a file that exists, and the second block below adds its rows again each time it runs. Write the template, a CSV file that holds only the column names:

```r
qtp_template("my-effects.csv")
```

Open it in a spreadsheet program, add one row per effect estimate below the header (the columns are described in the table below), and save it as CSV again. So that this example runs as written, the next lines stand in for that step: they add five made-up rows for one relation, in the template's column order. Skip them once you have entered your own rows.

```r
rows <- data.frame(source_id = c("Smith2015", "Lee2017", "Kim2019", "Diaz2021", "Ono2023"),
                   relation = "attitude_to_intention", year = c(2015, 2017, 2019, 2021, 2023),
                   estimate = c(.41, .36, .44, .38, .40), se = c(.04, .05, .03, .04, .05),
                   delta = .45, delta_se = .03, anchor_type = "theory_derived",
                   anchor_id = "external", anchor_year = 2014)
columns <- names(read.csv("my-effects.csv"))  # the template's columns, in order
rows[setdiff(columns, names(rows))] <- NA      # the optional columns stay blank
write.table(rows[columns], "my-effects.csv", append = TRUE, sep = ",", na = "",
            row.names = FALSE, col.names = FALSE)
```

Then read the sheet and score it:

```r
my_effects <- qtp_read("my-effects.csv")
my_fit <- qtp(my_effects, commitment = "provided")
summary(my_fit)
qtp_diagnostics(my_fit)
```

With a single relation, `tau` rests on that relation's few rows (here it is estimated at 0); supply `tau` when you have a better value. If the sheet has no rows yet, `qtp()` stops and asks you to fill it in.

`qtp_read()` expects the template's column names. It accepts Excel's default Windows encoding, semicolon- or tab-separated files, decimal commas, blank cells and unlabeled columns. It needs one row per effect estimate:

| Columns | What to record |
|---|---|
| `source_id`, `relation`, `year` | Stable study or meta-analysis ID, relationship tested, publication year (required) |
| `estimate`, `se` | Effect and positive sampling standard error on one scale (required) |
| `delta`, `delta_se` | Commitment and its uncertainty (for `commitment = "provided"`; enter `delta_se = 0` for exact predictions; a blank is an error for commitments that are neither theory-derived nor copied from the data) |
| `anchor_type`, `anchor_id`, `anchor_year` | Origin, source and year of the commitment |
| `theory_version`, `anchor_rationale` | Version of the theory and how the value was chosen. `qtp_aggregate(fit, by = "theory_version")` summarizes by version |
| `primary_studies`, `metric` | Semicolon-separated primary-study IDs (for overlap checks) and effect metric |

If your sheet names its columns differently, rename them in the sheet, or read it with `read.csv()` instead of `qtp_read()` and map the names in `qtp()`: `qtp(d, commitment = "provided", effect = "r", se = "r_se", source = "study")`. (`qtp_read()` itself stops when a required column is missing, and warns about a column whose name is close to an absent optional one, such as `deltase` for `delta_se`.) To score two theory versions on the same observations, stack the rows once per version with a `theory_version` column. The reference forecaster and `τ` count each observation once, `qtp_aggregate(fit, by = "theory_version")` summarizes the versions, and `qtp_versions()` compares them pairwise on the same observations (see [below](#scoring-theory-revisions-on-the-union-of-relations)). `qtp_check()` on such a fit sees each observation once per version. Its duplicate check counts the stacked copies apart and does not flag them, but the stacking can still raise the clustering check. `qtp_compare()` (next section) scores two fixed values given as vectors.

## Theory revisions

**Revisions.** `qtp_compare()` scores a predecessor and a revised commitment on the same observations, which should be collected after both were fixed. `summary()` averages the gains with clustered standard errors. `tau` has no default: estimate it with `qtp_tau()` or take it from other evidence, or state `tau = 0` to assume no heterogeneity. Here `tau = .05` is assumed for illustration:

```r
rev <- qtp_compare(estimate = c(.32, .20), se = c(.06, .07),
                   predecessor = .20, revised = .30, tau = .05)
summary(rev)
```

```text
              measure n clusters        mean         se      total
1 absolute_error_gain 2        2 0.000000000 0.10000000 0.00000000
2  squared_error_gain 2        2 0.002000000 0.01200000 0.00400000
3      log_score_gain 2        2 0.235932654 0.91160833 0.47186531
4           crps_gain 2        2 0.009039777 0.05082212 0.01807955
```

Positive gains favor the revision. Without a `cluster` argument each observation is its own cluster, so `clusters` equals `n`; give `cluster` (sources or samples) when several observations share participants. Two observations show the mechanics only. To compare a revised value with the commitments of a `qtp()` fit, take the vectors from `fit$rows`, as the second example of `?qtp_compare` shows. A rival forecast of your own, for example a meta-regression, is compared in the same way (the section "A rival of your own" there).

These standard errors hold for the two scored commitments only. Clustered by source, they also assume that different sources share no primary studies. When meta-analytic rows reused 50% or 80% of the earlier samples, a 5% test clustered by source rejected in 19% and 38% of simulated programs without a difference; clustered by relation it rejected in about 5% ([`studies/sim2-validation`](https://github.com/JUhalt/qtpR/blob/main/studies/sim2-validation/RESULTS.md), study 2c). For such rows give the relations as `cluster`, unless the same sources report several relations (`?qtp_versions` says why). For successive reviews of primary samples, see [Reviews as checkpoints](#reviews-as-checkpoints-study-level-data).

The vignettes walk through these steps: `vignette("getting-started", package = "qtpR")` for a first analysis and `vignette("procedure", package = "qtpR")` for the whole procedure, including scoring a theory's own values (its Step 8).

### Scoring theory revisions on the union of relations

Revisions often drop relations as well as change values. Averaging each version over its own relations rewards dropping: a revision that keeps only the relations its predecessor predicted well scores higher without predicting anything better. `qtp_versions()` therefore scores every version on the union of the relations the versions commit to. Where a version makes no commitment it is *silent* and scores as the reference forecaster, skill 0. With the default `after = "latest"`, which scores every version on the same observations, dropping a relation then changes a version's score by exactly what the old commitment did against the accumulated evidence: the version gains what that commitment lost and gives up what it earned. Silence earns nothing of its own, and the paired split (`from_shared`, `from_a_only`, `from_b_only`) shows how much of a difference comes from dropped or added relations. Adding a relation helps only if it predicts better than the accumulated evidence. Explained variance behaves differently: in-sample R² cannot fall when predictors are added, so it rewards adding them, whereas an out-of-sample score falls when an added commitment predicts badly.

```r
# Simulated: the first version commits to four threats, the revision to two
threats <- c("realistic", "symbolic", "anxiety", "stereotypes")
obs <- data.frame(relation = rep(threats, each = 8), source_id = paste0("s", 1:32),
                  year = rep(seq(1999, 2013, 2), 4), se = .06, delta_se = .02,
                  anchor_type = "theory_derived",
                  estimate = rep(c(.35, .40, .45, .20), each = 8) +
                             c(-.04, .03, -.01, .05, -.03, .02, 0, -.02))
v1 <- transform(obs, theory_version = "v1", anchor_year = 2000, delta = .30)
v2 <- transform(obs, theory_version = "v2", anchor_year = 2002,
                delta = c(realistic = .35, symbolic = .40)[relation])
# qtp() warns about two issues, both by design: the 16 rows where v2 is silent
# have no delta, and 8 rows published before their commitment are retrodictions
fit <- qtp(rbind(v1, v2), commitment = "provided")
x <- qtp_versions(fit)
x
```

Both versions are scored on the same 24 observations: those published after 2002, when the later version was fixed, and included for every version that commits to their relation. The revision gains .052 (clustered SE .007). The output splits the gain: .036 comes from the two threats it no longer commits to, where the first version predicted worse than the meta-analysis, and .016 from better values for the two shared threats. `after = "each"` scores each version on its own included rows instead (descriptive, not paired), and a year, such as `after = 2005`, sets the cut-off when commitment dates are unknown. `as.data.frame(x, what = "relations")` gives the mean skill per version and relation.

A unique (partial) effect, such as the effect of one threat controlling for another, follows from the correlations among all the variables. If a revision changes it and no stated correlation, one correlation was left unstated. Commit to that correlation too, or to the unique effect as a relation of its own. `vignette("unique-effects", package = "qtpR")` shows how, and why a unique effect of 0 should not be entered as 0.

## Status and validation

- **Validated arithmetic.** The HQ, signed HQ and Bayes scores reproduce the original analysis scripts to 1e-10 on the archived TPB table (`studies/sim1-trajectory-labels/audit.R`, `tools/reproduce.R`). The accuracy scores are standard proper scoring rules and are tested against closed forms and numerical integration.
- **Trajectory labels are not validated.** In the 256-condition simulation in [`studies/sim1-trajectory-labels`](https://github.com/JUhalt/qtpR/blob/main/studies/sim1-trajectory-labels/PROTOCOL.md), a rule labeling programs "consistently progressive" when cumulative variance-scaled TQ never decreases did so for 61.0% of programs whose predictions worsened. That rule applies Witte's criterion (d), that TQ does not decrease from one time to the next, to every pair of successive periods. It uses the variance-scaled TQ of the original analysis scripts, not Witte's unscaled TQ. qtpR therefore reports scores and diagnostics, not verdicts.
- **Validation simulation (rules fixed before the run; done).** The protocol was frozen in a tagged commit before the full run, in a repository that was not public then. It is not a public preregistration. [`studies/sim2-validation`](https://github.com/JUhalt/qtpR/blob/main/studies/sim2-validation/PROTOCOL-AMENDMENT.md) tested the package on simulated programs with known truth, using a frozen build. The [results](https://github.com/JUhalt/qtpR/blob/main/studies/sim2-validation/RESULTS.md):
  - Under constant accuracy, per-test HQ declines anyway in 82–99% of programs, against 51–56% in artifact-free cells. No holdout removes it (2a). The CRPS gets worse in many of these programs too when later studies are less precise ([`studies/hq-comparison`](https://github.com/JUhalt/qtpR/blob/main/studies/hq-comparison/report/RECORD.md)).
  - The primary rule combines the accuracy scores with provenance metadata. It recovers the four trajectory classes with balanced accuracy .849, against .239 for the legacy TQ rule (chance .25). The classes are defined by the path of prediction error, which the rule uses, so this checks the rule and does not support a label. Its recall of stagnant programs is .680 for the designed classes and .458 when each program is classed by the errors it really had (11% of the programs then fit no class and are left out). Its recall of progressive programs depends on the metadata: .958 with it, 0 without it (by construction). On accuracy alone the rule reaches a balanced accuracy of .533, and the baseline of the metadata and one bias estimate .583 (2b).
  - Revision tests that cluster by relation, and tests of the CRPS and squared-error gains that cluster by sample, keep their nominal 5% error rate under sample overlap. With sample clusters the log-score test is slightly liberal (up to .070). Tests that cluster by row or by source do not (2c).
  - In the [supplementary arm](https://github.com/JUhalt/qtpR/blob/main/studies/sim2-validation/SUPPLEMENT-REVIEWS-ARM.md), `qtp_reviews()` and `qtp_progress()` pass every rule fixed before the run.
    - The stable-effect test for review sequences (`p_stable_crps`) has a false-positive rate of .048 (in the version that took τ as known; in the present version it is at most .068 with 5 to 40 samples from as many papers, `studies/sim12-few-samples`), and it detects all four non-null scenarios (rejection rates .13–.46).
    - The conditional gain test for fixed theory values has a false-positive rate of .050 and power .888.
    - A descriptive check found that the conditional gain test over-rejects on review pairs under a stable effect (.19). For successive reviews, use `p_stable_crps`.
    - These rates come from idealized simulated sheets and an unselected literature. Later tests found limits (`studies/sim3-defaults/`): selective publication with growing samples can push `p_stable_crps` above .075 (see [Rival explanations](#reviews-as-checkpoints-study-level-data)); a published value off by .5 or 1 of its SEs, with every member listed, makes the change test too liberal; and 25% or more of the members missing from `pooled_in`, with correct published values, make the change test too conservative. "Idealized sheets" in `?qtp_simulate_reviews` gives the rates.
- **Selective publication and effects that are not normal (rules fixed before the run).** [`studies/sim15-selection`](https://github.com/JUhalt/qtpR/blob/main/studies/sim15-selection/report/RECORD.md) and [`studies/sim17-distributions`](https://github.com/JUhalt/qtpR/blob/main/studies/sim17-distributions/report/RECORD.md) tested what happens when two usual assumptions fail.
  - When four in five nonsignificant results are published the scores change little, but with small effects the order of two commitments can already suffer. When only one in five nonsignificant results is published, a right commitment can look wrong and one that promises too much can look right. No check in the package finds this reliably.
  - With 20 or more studies per relation the mean skill of a right commitment changes little when effects are skewed or heavy-tailed, and the 95% intervals of its forecasts hold for six of seven shapes (not when a tenth of the studies comes from a second population). The checks of the commitment often give a finding all the same.
- **Commitments of the same kind (rules fixed before the run).** The printed interval of the mean skill is about the commitments that were scored. [`studies/sim16-new-commitments`](https://github.com/JUhalt/qtpR/blob/main/studies/sim16-new-commitments/report/RECORD.md) looked for an interval that says how other commitments of their kind would do. One holds from 12 to 35 relations (from 5 on for first estimates) for a mean that counts each commitment once, if the errors of the commitments are normal and the commitments were set independently and not chosen for their results. For the printed mean, which counts each row once, none holds. All that were tested fail if a few commitments are far off, and a record of a dozen relations often holds none of those few. The package therefore prints none. An easier question is whether commitments of a kind are too high or too low on average: `?qtp` shows a *t* interval for it and says when it holds.
- **Simulated trajectory types (exploratory, post hoc).** The figure below follows the ten main scenarios of the validation simulation over six periods, one line per scenario, colored by the type the design gave it. [A second figure](https://github.com/JUhalt/qtpR/blob/main/man/figures/sim-trajectory-types-heldout.png) does the same for the four held-out scenarios, one per type; no rule result for them was seen before the confirmatory run.
  - In the main scenarios, cumulative TQ rises for every type, and the three that score 12 relations rather than 6 end highest, whatever their type. Among the held-out scenarios only S3, whose commitments are about zero, stays near zero.
  - The CRPS of the core commitments follows their true bias. It falls where revisions remove bias (P1, P4), stays flat where bias is constant, and rises where bias grows (D1, D2, D4).
  - P2 and D3 get their type from commitments for new relations, and they match the maturing scenario M on every core score. So the core scores alone cannot tell them apart. The rule fixed before the run separates them through those new relations, which it identifies from provenance metadata; without metadata it cannot label any program progressive, by construction.
  - The figures were made after the confirmatory results and test nothing. Agreement with the designed types in simulation does not show that the scores are valid for real research programs. The scenarios, full captions and the script are in [`studies/sim2-validation/exploratory`](https://github.com/JUhalt/qtpR/blob/main/studies/sim2-validation/exploratory/README.md).

  ![Five line charts of ten simulated scenarios over six periods, colored by true type. Cumulative TQ rises for every scenario. The CRPS of the core commitments falls for P1, rises for D1 and D2, and is flat for the others, following the true bias.](man/figures/sim-trajectory-types.png)

- **Data.** The rows of the [TPB scoring sheet](https://github.com/JUhalt/qtpR/blob/main/inst/extdata/tpb.csv) that the data checks and the audit flagged were checked against the source PDFs, and 113 values in 85 rows were corrected: standard errors on the wrong scale, rows holding another relation's values or a corrected correlation, printed intervals that were not confidence intervals, and one label shared by two constructs. Every correction is listed with its evidence in [`data-raw/tpb-corrections.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections.csv) and explained in the [review of the corrections](https://github.com/JUhalt/qtpR/blob/main/tools/data-corrections-8.md). Commitments copied from a corrected founding estimate changed with it; [`tools/apply-tpb-corrections.R`](https://github.com/JUhalt/qtpR/blob/main/tools/apply-tpb-corrections.R) makes those changes, so they are not listed one by one. The other 417 rows were then re-extracted from their sources, which led to a second round, accepted and applied on 2026-12-11. It corrected 187 values in 104 rows ([`data-raw/tpb-corrections-2.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-2.csv)): values corrected for attenuation where the paper prints the uncorrected one, SEs taken from N although a confidence interval is printed, mean Fisher z values stored as correlations, and transcription errors. It also removed 25 rows whose statistic does not fit the dataset and for which the source prints no replacement; [`data-raw/tpb-removals-2.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-removals-2.csv) keeps their values, so a row can be put back. Ten more rows that were questioned stay, each with a caveat recorded in that file: their statistic fits, but one source pools intention with behavior in its outcome, and the other's SEs could not be checked against the published version then (they were added on 2026-12-21). The [review of the second round](https://github.com/JUhalt/qtpR/blob/main/tools/data-corrections-2.md) gives the evidence and the reasons. A third, small step followed on the same day: two spellings of the descriptive-norm label (`DescNorm_*` and `DescriptiveNorm_*`) were merged ([`data-raw/tpb-corrections-3.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-3.csv)); and the twelve rows converted from Hedges' g, whose SEs had been checked, were marked in a new `se_checked` column ([`data-raw/tpb-se-checked.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-se-checked.csv)). On 2026-12-18 the relation labels were audited against the papers by two independent readers ([`tools/data-labels-19.md`](https://github.com/JUhalt/qtpR/blob/main/tools/data-labels-19.md)). Eighteen merges joined labels that denote one relation, and each merged relation takes its benchmark from its earliest estimate with a standard error. The seven rows of the source that pools intention with behavior in its outcome (six of the ten rows just mentioned, and a seventh) were set apart under labels ending in `_PooledOutcome`, so they are no longer scored as tests of a relation with behavior. [`data-raw/tpb-corrections-4.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-4.csv) lists the 192 changed cells in 55 rows; no estimate changed. The sheet then had 115 relation labels instead of 131, and 14 more rows were scored. The 111 rows of the ten papers that the first round had examined were then re-read in full by two independent readers ([`tools/data-corrections-16.md`](https://github.com/JUhalt/qtpR/blob/main/tools/data-corrections-16.md)). They confirmed 99 rows. For the twelve rows of one paper that stored a correlation corrected for unreliability, the maintainer decided on 2026-12-19 to store the observed correlation that the paper also prints, with its SE rescaled by the ratio of the two ([`data-raw/tpb-corrections-5.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-5.csv), 22 cells in 11 rows); for the twelfth row the paper prints two candidate values, and that choice was made on 2026-12-21. The subjective-norm labels were audited the same way ([`tools/data-labels-21.md`](https://github.com/JUhalt/qtpR/blob/main/tools/data-labels-21.md)), and on 2026-12-19 the maintainer accepted the four groups proposed ([`data-raw/tpb-corrections-6.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-6.csv), 64 cells in 24 rows, labels and benchmarks only): injunctive norm joins the theory's subjective norm, as a choice under the audit's first rule for joining labels, not as a statement of the papers; the three rows of one source whose norm measure pools descriptive with injunctive norms are set apart under labels ending in `_PooledNorm`; one correlation filed under two directions (`PBC_to_SN` and `SN_to_PBC`) is joined under one label, with a flag on one row whose sign is in question; and names left over from earlier merges are aligned. After these two rounds the sheet still had 115 relation labels and 338 scored rows. On the same day the maintainer accepted seven earlier estimates that the sheet lacked ([`tools/data-design-22.md`](https://github.com/JUhalt/qtpR/blob/main/tools/data-design-22.md), item 4; [`data-raw/tpb-additions-22.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-additions-22.csv)): pooled correlations printed with an SE by Albarracín et al. (2001) and Bamberg and Möser (2007), earlier than the benchmarks of their relations. They were appended as new rows. Under the sheet's existing rule, that the earliest row with an SE is the benchmark, each became the benchmark of its relation, and 44 existing rows of those seven relations now take their commitment from it. Each of the two reviews covers one behavior domain (condom use; pro-environmental behavior), and the three Albarracín intervals appear to have fixed-effect width (an inference from their width); these caveats are recorded beside the rows. The sheet then had 501 rows from 58 sources, 115 relation labels and 345 scored rows. The maintainer also accepted flags and caveats that change no value and no score ([`data-raw/tpb-design-audit-22.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-design-audit-22.csv)). The 93 rows that are levels of a moderator (a type of behavior, for example) or a category of one review are marked in a new `moderator_level` column ([`data-raw/tpb-moderator-levels.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-moderator-levels.csv)); on 2026-12-20 they were set apart (below). Three groups of rows are flagged: the rows of Tang and Li (2025), whose outcome may pool intention with behavior; the benchmarks whose SE is 1.7 to 4.6 times smaller than the spread that their paper prints implies (the decision named 18, counted on the 494-row sheet; on the 501-row sheet they are 17, two of them new benchmarks whose ratio rests on an inference, as [`tools/decisions-v0.1.0.md`](https://github.com/JUhalt/qtpR/blob/main/tools/decisions-v0.1.0.md) explains; on 2027-01-01 the maintainer kept their printed SEs); and the four rows of Topa and Moriano (2010), whose correlations with perceived behavioral control are negative. The coverage depends on those four rows: with them set apart it is .950 instead of .969 (on the present sheet). On 2026-12-19 the maintainer also accepted the twelve recommendations of Part 1 of [`tools/data-open-decisions.md`](https://github.com/JUhalt/qtpR/blob/main/tools/data-open-decisions.md), none of which changes a value or a score: the four Topa and Moriano values are kept as printed, and nothing is reversed; flags and notes on single rows are recorded in the audit files (among them five rows with a flag on their sign, and one row that may be a descriptive norm, which stays under subjective norm); and two rules of the sheet are stated. **Direction rule:** positive means more of the predictor goes with more of the behavior, and a sign is reversed only where the paper states that its coding runs the other way. In practice, a negative correlation that a paper prints without such a statement is kept as printed and flagged; the rows of Li et al. (2019) and Ouellette and Wood (1998) were reversed because those papers state it. **Earlier estimates:** a pooled correlation over a review's main set (the studies the review was designed to pool), printed with an SE that the sheet's conventions accept (from a printed 95% confidence interval of the mean, else a printed SE, else N; where a printed interval is judged to be the spread of the correlations rather than a confidence interval, the SE is derived from the printed chi-square of heterogeneity) and earlier than a relation's present benchmark, belongs in the sheet. In practice such a row becomes the benchmark of its relation, as the seven rows added on 2026-12-19 did; Notani (1998), Godin and Kok (1996) and Ouellette and Wood (1998, Table 1) print no usable SE and were left out as benchmarks (their study tables, read on 2027-01-01, print no N either; the SEs of Godin and Kok were then computed in another way, as described below). On 2026-12-20, after the moderator-level simulation ([`studies/sim4-moderator-levels`](https://github.com/JUhalt/qtpR/blob/main/studies/sim4-moderator-levels/README.md)), the maintainer decided to set the 93 moderator-level rows apart ([`data-raw/tpb-corrections-9.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-9.csv), 465 cells in 93 rows): each sits alone under its own label and is its own commitment (a row without an SE has none), so it stays in the data and is never scored, as the `_PooledOutcome` rows are. No other row changed, and no benchmark. After this step the sheet had 208 relation labels (35 with scored rows) and 264 scored rows. On 2026-12-21 two points left open were settled ([`data-raw/tpb-corrections-10.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-10.csv), 10 cells in 5 rows). The four rows of Rich et al. (2015) got their SEs from the confidence intervals in Table 1 of the published paper, so three of them are now scored. The deferred row takes the correlation from the analysis with more studies, by a rule stated that day: when a paper prints a relation from two analyses, the one that pools the most studies counts. The sheet then had 501 rows, 208 relation labels (35 with scored rows) and 267 scored rows; CRPS skill was −.021 (SE .002), coverage .96 and variance-scaled signed TQ 17.59. This is the sheet of release 1.0.0. On 2027-01-01 the maintainer settled most of the points still open, and the sheet changed in three steps. First, five rows of Hagger and Hamilton (2024) held correlations adjusted for study characteristics. They now hold the unadjusted correlations that the paper prints in its supplement, as the rows of other reviews do ([`data-raw/tpb-corrections-11.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-11.csv), 9 cells in 5 rows). Second, 55 printed averages that the sheet lacked were added ([`data-raw/tpb-additions-23.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-additions-23.csv)). Each is an average over a review's full set of studies, and each was checked against the page. The earlier audit had listed 38 of them, ten come from the same supplement, and seven come from other reviews from 2015 on, which were searched on the same day ([`data-raw/README.md`](https://github.com/JUhalt/qtpR/blob/main/data-raw/README.md) lists what was searched and what was left out). Four of the 55 are the starting point of their relation; the others are tests. Two choices about labels are ours, not statements of the papers. Self-efficacy for starting a business counts as the same construct as self-efficacy in the health reviews. Altruism counts as one construct in a review of blood donation and a review of organ donation. Twelve rows of Rivis and Sheeran (2003) and Rivis et al. (2009) rest on a subset of the review's studies, because the papers print no average over all of them. They keep their labels, as a written exception. Third, one starting value was set apart and eight SEs were added or corrected ([`data-raw/tpb-corrections-12.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-corrections-12.csv), 389 cells in 111 rows, most of them commitments that follow from these changes). The value .65 of Kim and Hunter (1993b) for attitude and intention is set apart, because about a quarter of its data, and possibly more, are multiple correlations, and a multiple correlation is another kind of statistic. This share comes from our comparison with an earlier review; the paper does not print it. Van den Putte (1993), .60, is now the starting point. The five values of Godin and Kok (1996) now have SEs, computed from the study correlations that this review prints, and two of them are now starting points. Three values of Zaremohzzabieh et al. (2019) had SEs that were five to six times too small. They now have the larger SEs that the review's own method gives. The effect of this step was known when it was decided: the CRPS skill went from −.022 to −.018, and the coverage from .96 to .97. The sheet now has 556 rows, 212 relation labels (46 with scored rows) and 323 scored rows; CRPS skill is −.018 (SE .002), coverage .97 and variance-scaled signed TQ 20.99. The file [`data-raw/tpb-benchmark-se-basis.csv`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-benchmark-se-basis.csv) says for each of the 46 starting values on what its SE rests. Some things are still open. The primary studies that the meta-analyses share are now mapped ([`data-raw/tpb-overlap`](https://github.com/JUhalt/qtpR/blob/main/data-raw/tpb-overlap/README.md)), but for 71 of the 323 scored rows a study list is missing. Three points about the data are not settled; [`tools/data-open-decisions.md`](https://github.com/JUhalt/qtpR/blob/main/tools/data-open-decisions.md) lists them: whether the outcome of Tang and Li (2025) pools intention with behavior; how Topa and Moriano (2010) scored perceived control; and which kind of norm the studies of Widman et al. (2025) measured. The TPB numbers in this README use the corrected data; the original analysis used the data before correction (see the [methods audit](https://github.com/JUhalt/qtpR/blob/main/AUDIT.md)). The review-level extractions for [integrated threat](https://github.com/JUhalt/qtpR/blob/main/data-raw/review-level/itt_meta.csv) and [intergroup contact](https://github.com/JUhalt/qtpR/blob/main/data-raw/review-level/ch_meta.csv) are kept in `data-raw/` for provenance. They are in their original layouts, are not in qtpR's format, and are not installed with the package. **The integrated threat table must not be used for analysis:** an [audit against the source PDFs](https://github.com/JUhalt/qtpR/blob/main/tools/data-audit-itt.md) found that many of its values are not in the papers it cites, and that several rows are not threat–attitude correlations. The intergroup contact table has the same origin. The maintainer retired both tables on 2026-12-11; the intergroup contact table was not audited first. The study-level integrated threat example (`inst/extdata/itt-*.csv`, `vignette("itt")`) was built separately from the PDFs, agrees with that audit, and is in qtpR's format.
- **Real study-level example.** The TPB intention–behavior files were transcribed by two independent coders. A 25-sample audit against the page images found no transcription errors, and re-pooling each review's printed rows reproduces its published estimate (`inst/extdata/tpb-ib/validation.md`). For the integrated threat example, re-pooling Knez's (2020) printed rows reproduces its pooled estimates (`inst/extdata/itt/validation.md`).
- **Sources.** Lakatos (1970), *Criticism and the Growth of Knowledge*, 91–196 · Meehl (1990), *Psychological Inquiry*, 1, 108–141 · Dawid (1984), *JRSS A*, 147, 278–292 · [Witte (2025)](https://doi.org/10.1027/2151-2604/a000606) · [Witte & Zenker (2017)](https://doi.org/10.3389/fpsyg.2017.01847) · [Gneiting & Raftery (2007) on proper scoring rules](https://doi.org/10.1198/016214506000001437) · [Project materials on OSF](https://osf.io/ks8wp/)

## License

The code is GPL-3. The effect-size extractions installed with the package (`inst/extdata/`) and kept for provenance (`data-raw/`) are CC BY 4.0. When you use them, cite qtpR and the original meta-analyses. See [LICENSE.note](https://github.com/JUhalt/qtpR/blob/main/LICENSE.note).
