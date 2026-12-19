# SIM-012. Simulated SEs are uniform, independent and unrelated to effect, year or method

Protocol of one pre-specified simulation test.

Package: qtpR 0.0.1.9006. The package code is pinned by a fingerprint: the md5 of the md5s of every file of `R/` and of `NAMESPACE`. It is `e1aaef2710d7cae1fd12c9c11de36fae`. That code is the same at the commits a9ca985, e0c31f2 and 5ae7789 (HEAD at the last pilot, branch `label-audit`): `git diff a9ca985 HEAD -- R NAMESPACE DESCRIPTION` is empty.

**History of this protocol.**

- Sections 1 to 9 were written on 2026-12-11, before any program was simulated. Their text was hashed before the first pilot (`interrupted/prepilot/sha256.txt`).
- That work was cut off by an outage. It was continued on 2026-12-18. The continuation read no result of the earlier pilots and reran the pilot from the start.
- The continuation kept 10,000 programs per cell where the pre-pilot protocol said 4,000. The pre-pilot rule allowed only a cut (4,000 unless the projection exceeds 4 hours). **The raise lies outside that rule.** It was made from timing and from Monte Carlo error, before any result was read. The full run uses other seeds, and the number of programs does not enter the threshold.
- Two independent reviews (statistics, code) read the protocol and the scripts on 2026-12-18. The protocol and the scripts were repaired the same day, before any full run. No result of any pilot was read for the repair. The version before the repair is in `before-repair/`. The last section lists what changed.
- NOTES.md lists every change with its reason.

## 1. The default

**What the code does.** `qtp_simulate_reviews()` draws the sampling SE of every simulated sample in `R/simulate-reviews.R`, line 141:

```r
s <- stats::runif(n, se[1L], se[2L])
```

- `se` defaults to `c(.05, .15)` (line 90).
- The draw does not use the true effect, the year or the method.
- The estimate is then drawn as `y ~ N(theta, s)` (line 145).
- Every sample that is drawn is published. No step of the function decides whether a sample appears.
- The only selection the function offers is `exclusion = "outlier"`, which acts on reviews, not on publication.
- The trends the function does offer start in the first year: drift (line 142) and the share of the new method (line 132) are 0 in `years[1]`.

So the simulated literature has no small-study effect, no publication selection, and the same precision in every year.

**Where a user meets it.**

- `qtp_simulate_reviews()` is exported. Its help page invites users to "see what `qtp_progress()` reports" under several conditions. The README uses it for the section on rival explanations (README.md, line 345).
- `tools/review-simulation.R` uses it for every size and power statement about `qtp_progress()` (tables A and B; settings in lines 28 to 34 of that file).
- `tests/testthat/test-reviews-sim.R` uses it for the package's own size tests.

**Why it matters.**

- Every statement that the stable-effect test holds its size rests on literatures without selection and with constant precision.
- The register cites evidence that real literatures differ: effect size and sample size correlate -.45 in psychology (Kühberger et al., 2014), and samples were larger in 2016 than in 2011 (Sassenberg & Ditrich, 2019).
- The README names publication practice as a rival explanation of progress (README.md, line 370).
- If bias fades as samples grow, the published estimates fall while the true effect is stable. A later review then forecasts new samples better than an earlier one. That would look like learning.

## 2. The question

The mean true effect of the studies that are conducted is stable. Does the stable-effect test of `qtp_progress()` (`p_stable_crps`) keep its nominal rejection rate when

1. samples are published selectively by statistical significance,
2. sample sizes grow by 5% a year, or
3. both?

The default generator answers none of these, because it has neither feature.

## 3. Data-generating process

The generator is a copy of `qtp_simulate_reviews()` inside `run.R`, with two additions (selection and growth). With both switched off it returns the same sheets as the package function under the same seed. `run.R` checks this before every run.

### 3.1 Program layout (generator defaults; `tools/review-simulation.R`, lines 28 to 34)

| Quantity | Value |
|---|---|
| Years | 2000 to 2030 |
| Published papers per year | 3, one sample each (93 published samples) |
| Reviews | published in 2008, 2015 and 2022; cutoff year = year - 1 |
| Inclusion | each paper published up to the cutoff year is pooled with probability .8 |
| Review estimate | DerSimonian-Laird pool of the published samples it includes (estimate, SE, tau, k) |
| Method | drawn as in the package generator; `method_effect = 0`, so it has no effect |
| Relation | one |

### 3.2 True values

- Mean true effect of conducted studies: mu = .30 (cells 1 to 6 and 11 to 13), .10 (cells 7 to 10) or .20 (cell 14). It is the same in every year (`drift = 0`).
- Between-sample SD of true effects: tau = .10.
- True effect of a study: theta ~ N(mu, tau^2), independent across studies (`paper_cor = 0`).

These are the truth for every metric. **The mean effect over conducted studies is stable** in every cell.

One qualification. With tau above 0, selection on significance also selects on true effects. The mean true effect of the published studies is then above mu, and with growing n it moves over the years (section 3.6: by -.013 in cell 6, about a fifth of the fall in the estimates). The generator stores the true effect of every published study, so this is in the output. The documented sentences therefore say "the mean effect over conducted studies is stable", not "the true effect of the published studies is stable".

### 3.3 One conducted study, published in year t

1. Base SE: u ~ U(.05, .15).
2. SE: s = u × (1 + g)^(-(t - a) / 2), with g = 0 or .05 and anchor year a.
   - Sample size is proportional to 1 / s^2, so n grows by the factor (1 + g) each year.
   - With g = 0 the factor is exactly 1.
   - **Anchor 2015** (cells 2, 4, 6, 8, 10). The factor is 1.442 in 2000, 1 in 2015 and 0.694 in 2030. The SE range falls from U(.072, .216) in 2000 to U(.035, .104) in 2030. The average precision stays near the default's. The SEs of 2000 to 2007, which feed the first review, lie above the default's range: 32% of them exceed .156, the 95th percentile of the bundled TPB SEs.
   - **Anchor 2000** (cells 11, 12, 13). The factor is 1 in 2000, 0.694 in 2015 and 0.481 in 2030. The SE range falls from U(.050, .150) to U(.024, .072). This follows the package's convention for trends (they start in the first year; section 1). The first review sees the default's SEs. Late SEs lie below the default's range.
   - The register does not fix the anchor. The size of the fading bias depends on it (section 3.6). Both anchors are run, and both count (section 7).
3. True effect: theta ~ N(mu, tau^2).
4. Estimate: y ~ N(theta, s^2).

### 3.4 Selection

- z = y / s.
- A study with z >= 1.959964 is always published. This is a one-sided p below .025: significant at two-sided .05 and in the expected direction.
- Any other study is published with probability w = 1, .5 or .2 (.05 in cell 14).
- An unpublished study disappears. For each of the 93 planned slots the generator draws a new study (new u, theta and y, same year) until one is published.
- Reviews pool published samples only.

This is a step function with one cut, of the Vevea-Hedges kind. The register asks for it, with the weights .2 and .5 "for p > .05". The step function is cited here as the register's. No claim is made about the form of the selection design the register names: that paper could not be consulted.

The form used here is direction-sensitive: a significant result in the wrong direction shares the weight w. The register's wording allows this and the purely two-sided form. The choice matters little. A significant wrong-signed result has probability .0002 to .0005 at mu = .30, .003 at mu = .20 and .016 to .030 at mu = .10 (`design-values.txt`). The direction-sensitive form selects at least as hard, so it is the more severe test of the default.

### 3.5 Where the values come from

| Value | Source |
|---|---|
| U(.05, .15), tau = .10, mu = .30, layout | Generator defaults; `tools/review-simulation.R`, lines 28 to 34 |
| SE range is realistic | Bundled TPB data, `inst/extdata/tpb-ib-samples.csv` (140 samples): median SE .084, quartiles .063 and .115, 5th and 95th percentiles .031 and .156 |
| mu = .30 is a high-power literature | Power is .76 at mu = .30. In the TPB samples 96% have z > 1.96 |
| mu = .10 | Lower end of the small-magnitude range U(.10, .25) of the validation study (`studies/sim2-validation/R/generators.R`, line 66, `core_rng`). Power is .27 |
| w = .5, .2 and g = .05 | The register's proposed test |
| g = .05 lies inside the bundled data | In the TPB samples the slope of log N on year is .016 over all years, .034 from 1980, .048 from 1985 and .092 from 1990 (`repair/tpb-check.txt`). So 5% a year is what the bundled data show for their last three decades. It is not an extreme trend |
| Anchor 2000 | The package's convention for trends (section 1) |
| mu = .20 with w = .05 (cell 14) | Chosen from the process alone, to bring the induced correlation between estimate and sample size (-.34) near the -.45 the register cites (`design-values.txt`, part 4) |

### 3.6 What the process implies (numerical integration; `design-values.R`, `design-values.txt`)

- "Rate" is the probability that a conducted study is published.
- "Mean" is the expected published estimate. "Pooled" is its inverse-variance weighted mean at the true tau.
- "Theta" is the mean true effect of the published studies.
- Changes are 2030 minus 2000. The mean true effect of conducted studies is mu in every year.
- The last two columns hold for the whole published literature of a program: the correlation of the published estimate with n = 1 / SE^2, and of the SE with the year.

| Cell | mu | w | g (anchor) | Rate 2000 | Rate 2030 | Mean 2000 | Mean 2030 | Change in mean | Change in pooled | Change in theta | cor(y, n) | cor(SE, year) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | .30 | 1 | 0 | 1 | 1 | .3000 | .3000 | 0 | 0 | 0 | .00 | .00 |
| 2 | .30 | 1 | .05 (2015) | 1 | 1 | .3000 | .3000 | 0 | 0 | 0 | .00 | -.59 |
| 3 | .30 | .5 | 0 | .8796 | .8796 | .3238 | .3238 | 0 | 0 | 0 | -.09 | .00 |
| 4 | .30 | .5 | .05 (2015) | .7823 | .9477 | .3404 | .3113 | -.0290 | -.0242 | -.0059 | -.09 | -.57 |
| 5 | .30 | .2 | 0 | .8074 | .8074 | .3414 | .3414 | 0 | 0 | 0 | -.18 | .00 |
| 6 | .30 | .2 | .05 (2015) | .6518 | .9164 | .3775 | .3188 | -.0588 | -.0467 | -.0131 | -.19 | -.55 |
| 7 | .10 | .5 | 0 | .6371 | .6371 | .1347 | .1347 | 0 | 0 | 0 | -.01 | .00 |
| 8 | .10 | .5 | .05 (2015) | .5869 | .6996 | .1353 | .1322 | -.0030 | -.0037 | +.0089 | -.01 | -.58 |
| 9 | .10 | .2 | 0 | .4193 | .4193 | .1842 | .1842 | 0 | 0 | 0 | -.09 | .00 |
| 10 | .10 | .2 | .05 (2015) | .3391 | .5193 | .1976 | .1695 | -.0282 | -.0266 | +.0114 | -.10 | -.57 |
| 11 | .30 | 1 | .05 (2000) | 1 | 1 | .3000 | .3000 | 0 | 0 | 0 | .00 | -.59 |
| 12 | .30 | .5 | .05 (2000) | .8796 | .9805 | .3238 | .3047 | -.0191 | -.0158 | -.0071 | -.06 | -.58 |
| 13 | .30 | .2 | .05 (2000) | .8074 | .9687 | .3414 | .3076 | -.0338 | -.0276 | -.0129 | -.11 | -.57 |
| 14 | .20 | .05 | 0 | .5534 | .5534 | .2905 | .2905 | 0 | 0 | 0 | -.34 | .00 |

Facts that follow from the process itself.

- **w = 1 (no selection).** Every estimate is N(mu, s^2 + tau^2) given its SE, independent of the others. This is the null model of the stable-effect test. It holds with constant and with growing n, and with either anchor.
- **w < 1, g = 0.** The published literature is biased but stationary: the published (estimate, SE) pairs have the same distribution in every year.
- **w < 1, g = .05.** The published mean falls over the years by the amounts in the table. The mean effect over conducted studies does not move.
- **The anchor sets the size of the fall.** At mu = .30 and w = .2 the mean falls by .034 with anchor 2000, .059 with anchor 2015 and .083 with anchor 2030. At w = .5 the falls are .019, .029 and .033 (`design-values.txt`, part 3). Anchor 2030 is not run: it puts every SE above the default's range.
- **How far the cells depart from "SE unrelated to effect".** The correlation between published estimate and sample size is -.06 to -.19 in the cells with selection at mu = .30, and -.01 to -.10 at mu = .10. Cells 7 and 8 carry a constant bias (published mean .135 against a true .10) but almost no small-study pattern. The register cites -.45. With tau = .10 and these SEs, even complete censoring of non-significant results reaches only -.28 at mu = .30 (`design-values.txt`, part 4). Cell 14 reaches -.34.
- **The true effects of the published studies.** At mu = .30 and w = .2 their mean is .3187 with constant n. In cell 6 it is .3245 in 2000 and .3114 in 2030. At mu = .10 it rises over the years while the estimates fall (cells 8 and 10).

### 3.7 How the null conditions were checked

`run.R` runs these checks before it dispatches any program of stage 1 and stops if one fails. The results are in `checks.txt`.

1. **Same generator.** With w = 1 and g = 0 the copy returns sheets identical to `qtp_simulate_reviews()` under the same seed (three seeds at mu = .30, one at mu = .10).
2. **The null holds without selection.** For the cells with w = 1 (1, 2 and 11), in a large batch of generated samples, the standardized errors (y - mu) / sqrt(s^2 + tau^2) have mean 0 and variance 1 and do not correlate with the SE or the year. Each is tested within 4 Monte Carlo SEs. Every study is published.
3. **Selection does what section 3.6 says.** For every cell with w < 1, the mean published estimate in 2000 to 2007 and in 2022 to 2030, and the mean number of studies conducted per published sample, agree with numerical integration within 4 Monte Carlo SEs.
4. **Location invariance.** Without selection, a program at mu = .10 is the program at mu = .30 shifted by -.20. One program of each cell without selection (1, 2 and 11) is run at both values under one seed. The 77 stored quantities that involve no random draw of the test and do not depend on the location must be equal (to 1e-9), and the review estimates must differ by .20. The draw-dependent quantities (the rejection indicators and the mean of the null draws) are reported, not required: see the limit "Null draws under a fixed seed" in section 9.
5. **Precision.** In every cell, each published SE divided by its year's factor lies in [.05, .15]. Without selection the mean of that ratio is .10 within 4 Monte Carlo SEs.
6. **True effects of the published studies.** For every cell with w < 1, their mean in 2000 to 2007 and in 2022 to 2030 agrees with numerical integration within 4 Monte Carlo SEs.
7. **Strata.** The code that computes stratum gains by the tercile of the base SE (`pair_strata()`) returns exactly the strata of `qtp_progress(by = )` when it is given the same moderator (one program of cell 6).

The 4-SE criterion is that of the validation study (PROTOCOL-AMENDMENT.md, section 8, item 3). The batch has 1,000 programs per cell in the full run and 150 in the pilot. Section 10 says what has been run of these checks at full size.

## 4. Factors and cells

| Cell | Label | mu | w | g | Anchor | Role | Tier |
|---|---|---|---|---|---|---|---|
| 1 | control | .30 | 1 | 0 | - | control | control |
| 2 | growth | .30 | 1 | .05 | 2015 | growing n, no selection | register (branch D) |
| 3 | sel50 | .30 | .5 | 0 | - | selection, constant n | register (verdict) |
| 4 | sel50_growth | .30 | .5 | .05 | 2015 | selection and growing n | register (verdict) |
| 5 | sel20 | .30 | .2 | 0 | - | selection, constant n | register (verdict) |
| 6 | sel20_growth | .30 | .2 | .05 | 2015 | selection and growing n | register (verdict) |
| 7 | low_sel50 | .10 | .5 | 0 | - | selection, constant n | extension |
| 8 | low_sel50_growth | .10 | .5 | .05 | 2015 | selection and growing n | extension |
| 9 | low_sel20 | .10 | .2 | 0 | - | selection, constant n | extension |
| 10 | low_sel20_growth | .10 | .2 | .05 | 2015 | selection and growing n | extension |
| 11 | growth_a2000 | .30 | 1 | .05 | 2000 | growing n, no selection | register (branch D) |
| 12 | sel50_growth_a2000 | .30 | .5 | .05 | 2000 | selection and growing n | register (verdict) |
| 13 | sel20_growth_a2000 | .30 | .2 | .05 | 2000 | selection and growing n | register (verdict) |
| 14 | harsh_sel05 | .20 | .05 | 0 | - | selection, constant n | reported only |

- **The register's design** is cells 1 to 6 and 11 to 13: selection (none, .5, .2) crossed with growth (0, 5%), at the generator's default effect. The growth arm is run with both anchors, because the register does not fix the anchor and the outcome can depend on it.
- **The cells that decide the register's rule** are those with selection in that design: 3, 4, 5, 6, 12 and 13. Cells 2 and 11 (growth without selection) decide branch D, which has its own action (section 7).
- **The extension** is cells 7 to 10: an added level of the true effect (a deviation; NOTES.md). They ask whether the answer holds in a low-power literature, where selection removes most studies. They are reported beside the verdict and do not fire the register's rule.
- **Cell 14** is reported only. It asks what happens at a dependence between effect and sample size closer to the one the register cites.
- Cells 1, 2 and 11 are not repeated at mu = .10 or .20. Without selection the analysis is location invariant (section 3.7, check 4), so that would repeat the same experiment.

**Replications.** 10,000 programs per cell in stage 1 (140,000 programs). The register proposes 400. This is a deviation (NOTES.md). The decision rule can ask for a second stage of 40,000 further programs in single cells (section 7, step 2).

**Monte Carlo SE of the deciding metric.** A program is the unit, and a rate has the binomial SE (PROTOCOL-AMENDMENT.md, sections 1 and 7). For a rejection rate from 10,000 programs it is .0022 at a true rate of .05 and .0026 at .075. With 50,000 programs it is .0010 and .0012. With 400 programs it would be .0109 and .0132. Rates pooled over the two pairs or three reviews of a program have an SE at or below these.

## 5. Procedures compared

**The analysis is the same in every cell.** It is the package's own, with its defaults:

```r
fit      <- qtp_reviews(samples, reviews, moderators = "se_tercile")
progress <- qtp_progress(fit, by = "se_tercile", draws = 1000)
parts    <- qtp_decompose(fit, "program")
```

- `qtp_reviews()` defaults: published commitments, `holdout = "after_cutoff"`, `tau = "relation"`, cumulative reference, `paper_cor = "estimate"`.
- `qtp_progress()`: successive pairs; 1,000 null draws, as in `tools/review-simulation.R`.
- The function's default is 2,000 draws. The size is the same: a Monte Carlo test is size-exact for any number of draws. Rejection means p < .05. The attainable size is 50/1001 = .04995 with 1,000 draws and 100/2001 = .04998 with 2,000.
- `se_tercile` splits the 93 published samples of a program into thirds by SE (low, mid, high). It is descriptive only: the test results are the same with and without it (the statistics review compared them).
- A second split, by the tercile of the base SE u, is computed from the per-sample gains that `qtp_progress()` returns. No second call is made. With constant n the two splits are the same.

**What differs between cells is the generator.**

- Default (cell 1): the package generator. SE uniform, independent of effect and year. Every study published.
- Growth (cells 2 and 11): n grows 5% a year. No selection.
- Selection (cells 3, 5, 7, 9, 14): constant n.
- Both (cells 4, 6, 8, 10, 12, 13).

No bias-adjusted reference is run. Section 8 says what follows from that.

## 6. Metrics

Each is a mean over the programs of a cell, with its Monte Carlo SE (SD over programs / square root of the number of programs). A program is the unit. In `cells.csv` every metric `m` has the columns `m`, `m_mcse` and `m_n` (the programs it rests on).

A rate over several tests of one program is the mean of the program's indicators, so its SE is clustered by program. It is missing for a program in which one of its tests is missing, so its `_n` counts the programs with every test.

**Primary (the decision rule uses them).** Rejection rates of `p_stable_crps < .05`:

| Name in cells.csv | Tests |
|---|---|
| `stab_pairs` | the two successive review pairs, R2008 to R2015 and R2015 to R2022 (`$pairs`, block `reviews`) |
| `stab_reviews` | the three reviews against the cumulative reference (`$reviews`) |
| `stab_relation` | the relation-level pooled test (`$relations`) |

Only `stab_reviews` involves the reference forecaster. The pair test and the relation-level test use the reviews' own scores (`R/progress.R`, lines 603 to 610 and 728 to 742; the reference enters at lines 458 to 463 and 721 to 726).

**Used to word the documentation (section 7, step 4).** `rel_excess`, the mean excess gain at relation level (observed CRPS gain minus its precision-only expectation), and the design values `true_pub_pooled_2000` and `true_pub_pooled_2030`.

**Secondary (reported only).**

- Each pair and each review on its own (`stab12`, `stab23`, `rev1` to `rev3`, `rel`). The verdict lists any of the first five whose estimate is above .075 in a cell that does not exceed (section 7).
- The same rates for the log score (`stablog_*`, `revlog*`, `rel_log`).
- The change test: `change_p < .05` per pair and pooled (`change12`, `change23`, `change_pairs`), and the mean change of the pooled estimate.
- The conditional gain test `crps_gain_p < .05` (descriptive; the package says it is not a test of change).
- Gains: observed, precision-only expectation, excess, and the mean of the null draws, per pair and at relation level.
- `qtp_decompose(fit, "program")`: total, analysis, selection and recency (CRPS), their precision-only expectations, and the shares analysis / total, selection / total and recency / total. Shares are ratios of cell means, with delta-method SEs.
- Stratum gains by SE tercile (`sg*`, `se*`, `sx*`, `sn*`): gain, precision-only expectation, excess and number of samples for each pair and tercile.
- The same by the tercile of the base SE (`bg*`, `be*`, `bx*`, `bn*`). In the growth cells the SE tercile is largely a year stratum (the SE and the year correlate -.55 to -.59). The base-SE tercile is the rank of a sample's SE within its year, so it separates a small-study pattern from time.
- Calibration: 95% coverage, mean z^2, mean skill and expected skill over scored rows.
- The literature: the three published review estimates; the mean published estimate in 2000 to 2007 and in 2022 to 2030; the mean true effect of the published studies in the same spans (`pubtheta_early`, `pubtheta_late`); the share of published samples with z >= 1.96; the mean SE; the studies conducted per published sample; and per program the correlations of the estimate with the SE (`cor_y_se`) and with 1 / SE^2 (`cor_y_n`), and of the SE with the year (`cor_se_year`).
- The estimated tau, the number of common samples per pair, and the number of issues `qtp_reviews()` raised.
- Bookkeeping per cell: failed programs, programs with at least one warning, and the number of distinct kinds of warning.

Rates are also compared with the control cell: a rate "differs from control" when the difference exceeds 3 combined Monte Carlo SEs (the convention of SUPPLEMENT-REVIEWS-ARM.md, section 4, rule R2).

## 7. Decision rule

**The register's rule (written before any run; binding):**

> "Decision: if rejection exceeds .075, document that the stable-effect test detects change in the published literature rather than in the true effect, and prioritise bias-adjusted references (issue #12)."

**Operational form.** `verdict.R` applies it to the `cells.csv` of the full run, and to `stage2.csv` when stage 2 was needed. It makes no choice. Every comparison of a rate with a limit allows 1e-9 for floating-point error.

**Step 0. The run is usable.** Otherwise there is no verdict (exit status 1).

- `cells.csv` is from a full run, stage 1. It holds the 14 cells of section 4 once each, with their mu, w, g, anchor and tau, and 10,000 programs each.
- It was made with 1,000 null draws, alpha = .05 and base seed 512000000, with package version 0.0.1.9006 and code fingerprint `e1aaef2710d7cae1fd12c9c11de36fae`, and with the `run.R` whose md5 is in section 10.
- A failed program is one in which the generator, `qtp_reviews()`, `qtp_progress()` or `qtp_decompose()` raised an error. Rates use the programs that ran.
- No more than 1% of the programs of any cell failed. Every primary rate, and each of its tests (`stab12`, `stab23`, `rev1`, `rev2`, `rev3`, `rel`), rests on at least 99% of the programs.
- **Failures cannot move a status.** Every primary rate is computed twice more: with each program that lacks it counted as no rejection, and counted as a rejection. If either bound has another class than the rate (above, near or below the threshold in step 2; inside or outside the band in step 1), there is no verdict until the failures are resolved.
- When stage 2 was run: `stage2.csv` holds exactly the cells the rule sends to stage 2, with 40,000 programs each, base seed 612000000 and the same code. It names the md5 of the `cells.csv` it was made from. A `stage2.csv` beside a `cells.csv` that sends no cell to stage 2 is refused.

**Step 1. The control reproduces the nominal rate.**

- Cell 1 (no selection, constant n). Each of the three primary rates must lie in [.025, .075]. This is Bradley's liberal band, as used in SUPPLEMENT-REVIEWS-ARM.md, section 4. The estimate itself is compared, as there (rule R1).
- If a rate of stage 1 is within 3 Monte Carlo SEs of a limit of the band, cell 1 goes to stage 2 (step 2), and the pooled estimates of its 50,000 programs are compared with the band.
- If one lies outside: **CONTROL FAILED** (exit status 2). No branch below is applied. The simulation does not reproduce the validated condition, so the code is examined first.
- The band is wide for this many programs. So the rates are also compared with the attainable size .04995. A control rate more than 3 Monte Carlo SEs from it is printed as a **finding of its own**: the size of the test in the default condition is then not the nominal one. It does not stop the verdict.

**Step 2. The status of every test cell.**

- "Rejection" is read as each of the three primary rates. The register does not say which `p_stable_crps` it means. The three pooled rates mirror the trio the register row cites from the validation study.
- A rate is **above** .075 when it exceeds .075 by more than 3 of its Monte Carlo SEs. It is **below** when it is under .075 by more than 3. Otherwise it is **near**.
- A cell **EXCEEDS** when at least one primary rate is above. It **does not exceed** when all three are below.
- **Stage 2.** A cell of the register's design (2 to 6, 11 to 13) that is neither is not settled by 10,000 programs. It is run for 40,000 further programs under the base seed 612000000 (`run.R --stage=2`). Its rates are pooled over the 50,000 programs and classed again. The pooled mean is (n1 m1 + n2 m2) / (n1 + n2), and its Monte Carlo SE is sqrt(n1^2 e1^2 + n2^2 e2^2) / (n1 + n2).
- If the cell is then still neither, its status is **INDETERMINATE**. There is no third stage.
- Cells 7 to 10 and 14 have no stage 2. If they are neither after 10,000 programs they are printed as **NOT SETTLED**.
- `verdict.R` stops with **STAGE 2 REQUIRED** (exit status 3) while a cell needs stage 2 and `stage2.csv` is missing. `run.R` finds the same cells from `cells.csv` by the same rule.

What this rule does (exact binomial, one test per program; `design-values.txt`, part 7):

| True rate | Goes to stage 2 | Ends above | Ends below | Ends indeterminate |
|---|---|---|---|---|
| .050 | .000 | 0 | 1 | .000 |
| .065 | .160 | 5e-13 | 1 | .000 |
| .070 | .841 | 2e-7 | .91 | .085 |
| .0725 | .975 | 2e-5 | .22 | .78 |
| .075 | .997 | .0021 | .0033 | .995 |
| .0775 | .983 | .18 | 6e-5 | .82 |
| .080 | .884 | .88 | 1e-6 | .12 |
| .085 | .266 | 1 | 4e-11 | .000 |
| .100 | .000 | 1 | 1e-30 | .000 |

- A true rate at or below .075 ends above with probability .0021 at most. A true rate of .0755 or more ends below with probability .0013 at most.
- Three Monte Carlo SEs are .0079 at .075 with 10,000 programs and .0035 with 50,000. So a true rate between about .0715 and .0785 will mostly end indeterminate. The rule then says so and does not guess.
- The verdict reads 18 rates (six cells, three rates). If all were at .070, the chance that any ends above is below .00001. If all were exactly at .075 it would be below .04.
- With the register's 400 programs, a true rate of .06 would be estimated above .075 with probability .09, and a true rate of .09 at or below it with probability .17.

**Step 3. Branches of the register's design.** Each is evaluated on its own. Any combination can hold.

| Branch | Cells | What an exceeding cell means |
|---|---|---|
| B | 4, 6, 12, 13 (selection and growing n) | The test rejects where the published estimates fall while the mean effect over conducted studies is stable. This is the case the register's sentence describes. Step 4 checks its premise. |
| C | 3, 5 (selection, constant n) | The test rejects in a literature that is biased but does not change. The cause is then the shape of a selected literature, not a change in it. |
| D | 2, 11 (growing n, no selection) | The test rejects although its own null model is true. This is a calibration fault under trending precision. Publication practice cannot explain it. |

A branch **HOLDS** when at least one of its cells exceeds. It is **INDETERMINATE** when none exceeds and at least one is indeterminate. Otherwise it **does not hold**.

**Step 4. Verdict.** It is decided by cells 3, 4, 5, 6, 12 and 13 (branches B and C).

- **RULE FIRES** if at least one of them exceeds. The register's action applies: document, and prioritise bias-adjusted references (issue #12).
- **INDETERMINATE** if none exceeds and at least one is indeterminate. The register's action is not triggered, and the warrant is not recorded. The rates are documented as at the upper limit of the liberal band (section 8). No further programs are run.
- **RULE DOES NOT FIRE** if all six do not exceed.

Printed beside the verdict, each with its own state and action:

- **Branch D** (cells 2 and 11). If it holds: document that the test over-rejects when precision trends, and open a defect report for the null model. Issue #12 does not address it. If D holds or is indeterminate, the warrant is not recorded for growing precision, whatever the verdict.
- **The extension** (cells 7 to 10): exceeds, not settled, or does not exceed.
- **Cell 14**: exceeds, not settled, or does not exceed.

**The documented sentence of an exceeding cell** (it words the documentation; it decides nothing).

- A cell with selection and constant n (3, 5, 7, 9, 14): "the stable-effect test is not calibrated for a literature selected on significance, even when that literature does not change".
- A cell with growing n and no selection (2, 11): "the stable-effect test over-rejects under its own null model when precision trends (no selection)".
- A cell with selection and growing n (4, 6, 12, 13, 8, 10). The register's sentence names a cause, so its premise is checked first. The premise is met when both hold:
  1. the pooled published mean falls by at least .01 from 2000 to 2030 by design (`true_pub_pooled_2000` minus `true_pub_pooled_2030`; .01 is a tenth of tau). By section 3.6 this holds in cells 4, 6, 10, 12 and 13 and fails in cell 8;
  2. the mean excess gain at relation level (`rel_excess`) is positive by more than 3 Monte Carlo SEs. The test is two-sided; this checks that the rejections go with later reviews forecasting better than their precision explains.
  - Premise met: the register's sentence, "the stable-effect test detects change in the published literature rather than in the true effect".
  - Premise not met: "the stable-effect test over-rejects under selection with growing n; the cause is not identified".
- **Qualification 1 (selection or growth alone).** For an exceeding cell with selection and growing n, the verdict prints its difference from the matching cell with constant n (4 with 3, 6 with 5, 12 with 3, 13 with 5, 8 with 7, 10 with 9) and from the growth-only cell of the same anchor (2 or 11). If one of those also exceeds, the register's sentence carries the qualification that the rejections cannot be attributed to the change in the published literature alone.
- **Qualification 2 (the control).** If no rate of the cell that is above .075 differs from the control's by more than 3 combined Monte Carlo SEs, the sentence carries the qualification that the excess cannot be attributed to selection or growth.
- Every sentence names the cell's mu, weight and SE range (for the growth cells: the range in 2000 and in 2030).

**Also printed.**

- **Which test exceeded.** For every exceeding cell the verdict names which of the three rates is above .075. Section 8 says why this matters for issue #12.
- **Single tests.** The rule reads rates pooled over the two pairs and over the three reviews. A single pair or review can be above .075 while its pooled rate is not. The verdict lists every such rate (by estimate) in cells that do not exceed. The pooled rates stay the rule.
- **Rates below .025.** A primary rate below .025 in any test cell is reported as conservative. The register's rule gives it no action (SUPPLEMENT-REVIEWS-ARM.md, section 4, rule R1).
- Primary rates are printed with five decimals, with their Monte Carlo SEs, and with the md5 and sha256 of the files that were read.

**Every outcome has a printed result.** The run is unusable (exit status 1); stage 2 is required (3); the control fails (2); or a verdict is reached (0): the register's rule fires, is indeterminate or does not fire, and D, the extension and cell 14 each have one of three states.

## 8. What each outcome would change in the package

These are proposals. The maintainer decides.

| Outcome | Proposal |
|---|---|
| Rule does not fire, D does not hold (row 1) | No code change. Register row SIM-012: warrant becomes "own simulation" for the range tested: publication weights .5 and .2, n growing 5% a year from either anchor, mu = .30. In terms of the default's property: selection that induces a correlation of -.06 to -.19 between published estimate and sample size. The -.45 the register cites was not reached, and the warrant says so. Add one sentence to the help page of `qtp_simulate_reviews()`: its literatures have no selection and constant precision, and this test found the stable-effect test below .075 with both, in that range. The states of the extension and of cell 14 are reported beside it. |
| Rule fires through a cell with selection and growing n, premise met | Documentation: add the register's sentence, as "the mean effect over conducted studies is stable", to the limitations of `qtp_progress()` (item 10, "The stable null") and to the README's table of rival explanations, with the rates and the SE ranges of the cells. State the reading rule that the strata give: gains concentrated in the low tercile of the base SE point to fading bias. Code: consider `pub_weight` and `n_growth` arguments in `qtp_simulate_reviews()`, so users can reproduce the case. Priority: issue #12, with the note below. |
| The same, premise not met | Documentation: the test over-rejects under selection with growing n; the cause is not identified. The register's sentence is not used for that cell. Priority: issue #12, with the note below. |
| Rule fires through a cell with selection and constant n | Documentation: limitation 10 of `qtp_progress()` says the null assumes normal, unselected estimates; add that selection on significance alone raises the rejection rate, with the rates. Consider a note in the print of `qtp_progress()` when `qtp_check()` finds a small-study pattern. Priority: issue #12, with the note below. |
| Note on issue #12 (any firing) | Issue #12 is "Moderated and small-study-adjusted references" (`tools/literature-2026-12-06.md`). A reference enters only the test of the reviews against the reference. If only the pair rate or the relation-level rate exceeds, no reference of any kind can change the rates that exceed, and the consequence of this run is the documentation. This run tests no bias-adjusted reference. So it gives no evidence that issue #12 lowers any rate, whichever rate exceeds. |
| Indeterminate | Document the conditions and their rates as at the upper limit of the liberal band (about 1.5 times the nominal rate). The register's sentence is not used. Issue #12 gets no priority from this run. The warrant is not recorded for those conditions. No further programs are run. |
| D holds | Open a defect report: the stable-effect test over-rejects under its own null model when SEs trend. Until it is resolved, document the limit in `qtp_progress()` and do not cite the size results of `tools/review-simulation.R` for literatures with trending precision. The warrant of SIM-012 is not recorded for growing precision. |
| D is indeterminate | Document the rates as at the upper limit of the liberal band for trending precision. No defect report on this evidence. The warrant is not recorded for growing precision. |
| The extension exceeds | Document the limit for low-power literatures (mu = .10), with the sentence step 4 gives. It does not fire the register's rule. The help page says at which effect size the limit was found. |
| The extension is not settled | Its rates are reported. No action. |
| Cell 14 exceeds | Report it beside the verdict: with harsher selection (weight .05 at mu = .20, a correlation of -.34) the test over-rejects. The range of the warrant ends below that. |
| An exceeding cell is not distinguished from the control | The documented sentence carries qualification 2. |
| The control is inside the band but more than 3 Monte Carlo SEs from .04995 | A finding of its own: the size in the default condition is not nominal. Compare with table A of `tools/review-simulation.R` and correct the size statements that rest on it. |
| A single pair or review is above .075 in a cell that does not exceed | Name it wherever the rates of that cell are documented. |
| A primary rate below .025 | Document the test as conservative in that condition. No change to a default. |
| Control fails | No change to the package. The simulation code is examined, and the test is rerun under a new seed after the cause is found and recorded. |

In every outcome the register row records the run (package version and fingerprint, date, the hashes of `cells.csv` and `stage2.csv`) as its warrant.

## 9. Limits

- **One selection mechanism.** A step at two-sided .05 in the expected direction, with a constant weight. No p-hacking or other questionable research practices, no selection that weakens over time (such as registered reports), no selection by reviews.
- **The dependence reached is modest.** The cells that decide induce a correlation of -.06 to -.19 between published estimate and sample size. The register cites -.45. Cell 14 reaches -.34 and is reported only. A verdict that does not fire covers the range tested and no more.
- **Fading bias comes from growing n only.** A change in publication practice would also change the published literature. It is not simulated.
- **One layout.** One relation, 93 samples, three reviews, each sample its own paper, tau = .10, inclusion .8. Larger or smaller programs may differ.
- **Three effect sizes, one of them in the deciding cells.** Selection acts through power. The verdict holds at mu = .30 with these SEs. The cells at mu = .10 lie outside anything in the bundled data.
- **Growth is deterministic, with two anchors.** With anchor 2015 the early SEs are larger than the default's; with anchor 2000 the late SEs are smaller. The growth cells therefore also differ from the constant cells in the spread of SEs. Anchor 2030, under which the fall is largest, is not run.
- **The mean true effect of the published studies is not constant.** It moves by up to .013 over 30 years in the growth cells. "Stable" refers to conducted studies.
- **Package defaults only.** Published commitments, `tau = "relation"`, cumulative reference. `tau = "prequential"`, recomputed commitments and the available reference are not tested.
- **No remedy is tested.** No bias-adjusted reference is run. The run can show a problem. It cannot show that issue #12 removes it.
- **A threshold on a rate.** The rule asks whether the rejection rate exceeds .075. It does not measure how far a conclusion drawn from real data would be wrong.
- **Not exceeding is not validity.** A rate below .075 can still be above nominal. The comparison with the control and with the attainable size is reported for that reason, but it does not decide.
- **A true rate near the threshold.** Between about .0715 and .0785 the verdict will mostly be INDETERMINATE, after 50,000 programs. That is a result, not a failure of the run.
- **The control band is wide.** A control at .07 passes step 1. The finding of step 1 and qualification 2 are there for that case.
- **Pooled rates.** The rule reads rates pooled over pairs and over reviews. Single tests above .075 are listed but do not decide.
- **The test cannot say what a rejection means in real data.** If B holds, a rejection in real data may reflect a changed literature or a changed effect. The simulation shows that the test cannot tell them apart. It does not show which one is present.
- **Strata by SE tercile mix size and time.** With growing n, late samples are rarely in the high-SE tercile, so that stratum is thin or empty in the later pair. Its counts are reported, and the strata by base-SE tercile are reported beside it.
- **Normal estimates with known SEs.** The estimate and its SE are treated as known and normal, as in the package generator.
- **Failed programs.** Up to 1% are tolerated, and only when they cannot move a status (section 7, step 0). The pilots saw none, in 168 programs; that bounds the failure rate below about 2% only.
- **Null draws under a fixed seed.** `qtp_progress()` takes one more normal draw per chunk when the residual null variance of a review is positive (`progress_draw_theta()` in `R/progress.R`). For a published review that variance is 0 in exact arithmetic and comes out as 0 or as about 1e-19. So a difference at rounding level can change which null draws a program gets under the same seed. The draws have the same distribution, and rates are unaffected in expectation. But single rejection indicators, and therefore the exact `cells.csv`, are reproducible on the same machine, R build and package code only. On this machine they reproduced in every comparison made. The point is reported to the maintainer (NOTES.md).

## 10. Run plan

- **Stage 1.** 14 cells × 10,000 programs = 140,000 programs, 1,000 null draws each. Base seed 512000000.
- **Stage 2, if the rule asks for it.** 40,000 further programs of each flagged cell. Base seed 612000000.
- **Pilot.** 14 cells × 12 programs, 2 cores. Base seed 912000000. Stage 2 of a pilot: 6 programs of the cells named with `--cells`, base seed 962000000.
- **Seeds.** `set.seed(base + 100000 × cell + replication)` at the start of each program (Mersenne-Twister). Any cell or program can be rerun alone. The generator checks use the seeds base - 1, base - 11 to base - 14 and base - 16 to base - 19 of stage 1, which no program uses.
- **Commands.**

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10
Rscript verdict.R <out>
```

If `verdict.R` answers STAGE 2 REQUIRED (exit status 3):

```
Rscript run.R --repo=<repo> --out=<out> --mode=full --stage=2 --cores=10
Rscript verdict.R <out>
```

- **The code is pinned.** In full mode `run.R` stops before any program unless the package version is 0.0.1.9006, the code fingerprint is `e1aaef2710d7cae1fd12c9c11de36fae`, and git reports no modified file under `R/`, `NAMESPACE` or `DESCRIPTION`. Every worker reports the fingerprint of the source it loaded, and the run stops if one differs from the master's. `verdict.R` accepts only files made with that code and with this `run.R`:
  - md5 `ba5e981c039ee762a279d3fde419fd61`
  - sha256 `5f4f82fa8c76dd9463105dab80f0e4c7b478c5d784cf2240d10f3de4de371016`
  - The file has LF line endings. A copy with other line endings has another hash and is refused.
  - To run on other code, the protocol is changed first (a recorded deviation), then `expected_code` in both scripts.
- **What `run.R` reads from the package source.** It loads the package with `pkgload::load_all()`. Besides that it reads `DESCRIPTION` (the version), the files of `R/` and `NAMESPACE` once more (hashed), and the commit and state of the working tree through git. It writes nothing there, and refuses an output folder inside it.
- **Output.** `cell-NN.rds` per cell; `cells.csv` when all 14 cells are finished; `stage2-cell-NN.rds` and `stage2.csv` for stage 2; `checks.txt`; `timing.csv`; `invocations.txt`; `manifest.txt`; `sessionInfo.txt`.
  - `cells.csv` and `stage2.csv` hold no run time. The same code and seeds give the same files, whatever the number of cores and the order of the cells.
  - `manifest.txt` lists, per cell, an md5 of the per-program numbers and the sha256 of the cell file, and the md5 and sha256 of `cells.csv` and `stage2.csv`. `verdict.R` prints the hashes of what it read.
  - Errors and kinds of warnings are printed per cell to the console and the manifest, and counted in `cells.csv`.
- **Resuming.** Each cell is written when it finishes. A rerun skips finished cells. A cell file made with another mode, stage, design, `run.R` or package code stops the run. `--cells=` runs chosen cells only. A `cells.csv` of an earlier complete state is deleted as soon as a cell is missing or is run again.
- **Measured pilot time.** Pilot of 2026-12-18 into `pilot2/`, 2 cores, machine shared with other jobs: 168 programs, 108 s in all. Start-up (loading the package, the generator checks on 150 programs per cell, starting the workers) took about 55 s, the 14 cells 44 s; the rest is R starting and writing the outputs. Mean time per program: 0.34 s (cells 2 to 14; cell means 0.31 to 0.37 s). The earlier pilots, on the same code path, measured 0.52, 0.58 and 0.60 s. The machine's load differs between them.
- **Projection for stage 1 on 10 cores.** Mean seconds per program × 140,000 programs / 10 workers × 1.5. At the speed of `pilot2/`: 2.0 hours. At the slowest pilot speed seen (0.60 s): 3.5 hours. Start-up adds about 2 to 5 minutes (the full run checks the generator on 1,000 programs per cell; the code review measured 82 s for the ten cells of the earlier design). One cell takes 9 to 15 minutes, so an interrupted run loses at most that.
- **Stage 2.** Each flagged cell adds 0.6 hours at the speed of `pilot2/` and 1.0 hour at the slowest speed seen. How many cells are flagged depends on the results. Stage 2 lies outside the 4-hour rule below.
- **Rule for the number of programs (timing only).** 10,000 per cell unless the projection for stage 1 exceeds 4 hours on 10 cores. In that case the number is cut to the largest multiple of 500 that fits, and the cut and its cost in precision are recorded as a deviation. The projection is the one above, taken at the slowest pilot speed seen. The factor 1.5 is the slow-down the validation study measured between one idle process and 10 workers on the loaded machine (SUPPLEMENT-REVIEWS-ARM.md, section 3.4: 8.6 s against 5.7 s). Choosing the number of programs from timing alone follows the validation study (PROTOCOL-AMENDMENT.md, section 7). By this rule 10,000 per cell stands.
- **Generator checks at full size.** Both reviewers ran the checks of the earlier design under the full run's check seed (511999999, 1,000 programs per cell): 41 of 41 passed. The batches of cells 1 to 10 are the same draws now. Checks 1, 4 and 7 were run after the repair under the full run's seeds: 8 of 8 passed (`repair/logs/preflight-full-checks.log`). Not yet run at full size: check 6, and every batch check of cells 11 to 14 (36 conditions at 4 Monte Carlo SEs; one fails by chance with probability about .002). If a check fails, `run.R` stops before any program. The cause is then examined. A chance failure is settled by a new base seed, recorded as a deviation.
- **Cross-check.** `crosscheck.R` recomputes the stable-effect test of the review pairs with independent base-R code (its own tau, commitment variance, CRPS and null draws) for the pilot programs of cells 1, 6 and 13, and compares it with `qtp_progress()` and with what `run.R` stored. All 72 tests agree (`crosscheck-pilot2/`). The tests of the reviews against the reference and at relation level are not cross-checked independently.

## Changes after review

Two reviews (statistics, code) read the version in `before-repair/`. Every finding was checked again before it was acted on. No pilot result was read. The rule below was fixed before any full run.

**The decision rule.**

1. **Two stages and an INDETERMINATE outcome** (section 7, steps 1 and 2). Before: the sign of estimate minus .075 decided, and a rate near .075 was only marked. Why: with 10,000 programs a true rate of .07 was called "exceeds" with probability .025 per rate, and the rule reads many rates. Now a rate must clear .075 by 3 Monte Carlo SEs in either direction; a cell that does not is run for 40,000 further programs; a cell that still does not is INDETERMINATE, with an action fixed now (section 8).
2. **Which cells decide** (section 4; section 7, step 4). Before: every cell with selection, the mu = .10 cells included. Now: the cells with selection of the register's design (3, 4, 5, 6, 12, 13). The mu = .10 cells are reported beside the verdict. Branch D keeps its own action. Why: these choices were implemented one way and left open; counting the added cells widened the register's rule.
3. **The anchor of the growth trend** (sections 3.3, 3.6 and 4). Three cells were added with the trend anchored at 2000 (11, 12, 13). They count like the cells anchored at 2015. Why: the register does not fix the anchor, the fall of the published mean depends on it (.034 against .059 at w = .2), and anchor 2015 departs from the package's convention.
4. **The premise of the register's sentence** (section 7, step 4). The sentence names a cause. It is now printed only when the published mean falls by at least .01 by design and the excess gain is positive. Otherwise a neutral sentence is printed. Why: in cell 8 the published estimates do not fall, and the test is two-sided.
5. **Qualification against the control, and a control off its nominal size** (section 7, steps 1 and 4). Why: the band [.025, .075] is wide, and its upper end is the threshold.
6. **Failures** (section 7, step 0). No verdict when failed programs could move a status. A pooled rate now needs every one of its tests in a program. Why: up to 1% failures were tolerated with no bound on their effect.
7. **The input is checked more fully** (section 7, step 0): null draws, alpha, tau, seeds, anchor, package code and `run.R`. Exit statuses tell a verdict (0) from an unusable input (1), a failed control (2) and a required stage 2 (3).
8. **The warrant is not proposed when branch D holds** (section 7, step 4; section 8). Before: `verdict.R` printed the warrant proposal and the defect report together.

**What is reported.**

9. **Which of the three tests exceeded, and what a reference can change** (sections 6, 7 and 8). Why: a reference enters only one of the three tests, and no bias-adjusted reference is run.
10. **The dependence between effect and sample size** (sections 3.6, 8 and 9). The induced correlations are stated, stored per program, and written into the warrant. Cell 14 (mu = .20, w = .05) was added, reported only. Why: the cells reached -.01 to -.19 where the register cites -.45.
11. **The true effects of the published studies** (sections 3.2, 3.6, 6; check 6). They are stored, and "stable" is worded for conducted studies.
12. **Strata by the tercile of the base SE** (sections 5 and 6; check 7). Why: with growing n the SE tercile is largely a year stratum.
13. **Single pairs and reviews above .075** are listed (section 7). The claim that three pooled rates are the most conservative reading was dropped.
14. **Five decimals** for primary rates, and hashes of the files read.

**The run.**

15. **The code is pinned** (section 10): expected version and fingerprint, a stop on modified package code, the fingerprint of every worker.
16. **`cells.csv` is reproducible** (section 10): run times moved to `timing.csv`; hashes in the manifest; a stale `cells.csv` is deleted.
17. **Warnings and errors are visible** per cell in the console, the manifest and `cells.csv`.
18. **Check 4 covers the growth-only cells and compares draw-free quantities only** (section 3.7; section 9, last limit). Why: under one seed the package's null draws can differ at rounding level, which a development run showed for cells 2 and 11.
19. **The cross-check passes the anchor to the generator** and was rerun on the new pilot for cells 1, 6 and 13 (section 10).
20. **Run time.** 14 cells instead of 10: the projection for stage 1 is 2.0 to 3.5 hours, and stage 2 adds 0.6 to 1 hour per flagged cell (section 10).

**Wording.**

21. The header says that the raise to 10,000 programs lies outside the pre-pilot rule.
22. Section 5 says that the default is 2,000 null draws and that the size is the same.
23. Section 3.5 gives the growth of sample size in the bundled data by period.
24. Section 3.4 cites the step function as the register's and makes no claim about the cited design.

**Not done.** The optional extra pilot to bound the failure rate (code review, finding 2), and the generator checks at full size for the new cells and the new check 6. NOTES.md, section 4, gives the reasons. The text of the last finding of the code review reached the repair cut off; what was readable of it was acted on.
