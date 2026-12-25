# sim16: an interval for commitments of this kind

Written on 2026-12-25, after small pilots with other seeds, and revised on the same day after an independent review. `run.R` had not run in full at that time. The rules below are fixed.

## Question

`summary(fit)` prints a 95% interval of the mean skill, clustered by source. [`skill-interval`](../skill-interval/README.md) found that it is right for the commitments that were scored and far too narrow for commitments of this kind: when the commitments had errors, it missed that target in .13 to .50 of programs, where .05 is right. Users will ask the second question. Is there an interval that answers it, from how many relations on, and under which assumptions?

## The target

A commitment of this kind is drawn, and then it is scored on later studies. Its **error** is b = δ - θ, the stated value minus the true mean of the relation. A kind of commitment is a distribution of errors together with a stated SD u.

**Main target, the mean skill.** The layout of the record is taken as given: relations, number and order of the studies, their SEs, tau. In every relation a new commitment of the same kind takes the place of the old one, and new studies are drawn. The target is the expected CRPS skill of the relation, averaged over its scored rows and then over relations. Each commitment counts once.

Two kinds of rows and relations do not count:

- Rows whose reference holds nothing but the commitment itself. This is the first study after a first estimate. The skill there is 0 by construction.
- Relations with fewer than five usable estimates (the commitment included, if it is a first estimate). With so few studies the default tau is mostly noise. In the pilots the intervals of the errors failed when half of the relations had two scored rows. Five is a convention. The arm `small too` shows what happens without it.

**Why the mean over commitments and not over rows?** The package prints the mean over rows. That is right for a description of the record. For this question the mean over commitments is better, for three reasons.

1. The commitment is the unit that is drawn. How many studies follow it is not a property of the commitment.
2. The bar rises with the number of earlier studies. So the expected skill of a commitment falls with the size of its relation. In the mean over rows the large relations, where the bar is high, have more weight. The mean over commitments removes this weight. It does not remove the bar itself (see below).
3. The mean over rows rests on few commitments when sizes differ. In the bundled TPB sheet the scored rows of 35 relations carry as much information on commitments as (Σn)²/Σn² = 12.1 relations of equal size.

**The target belongs to a layout.** The same kind of commitment has another mean skill in a record with more studies. With 12 relations and a tau of .05, the target for relations of 5, 10 and 30 estimates is -.0126, -.0174 and -.0216 for the kind `theory`, and .0121, .0072 and .0028 for `exact` (`layouts.csv`; the kinds are defined in the design). So an answer holds only for relations with as many later studies as in the record. The line in the package has to say this.

The true tau is used for the target. The quality of a commitment should not depend on the error of an estimated tau. So a bias of the scored skill that comes from the default tau counts as an error of the interval. The columns `mean` and `target` of `rates.csv` show it.

Against the mean over commitments: a relation with 4 scored rows counts as much as one with 35, and the result is not the mean that the package prints. The mean over rows is therefore a second target, with its own verdict.

**The same question without a score.** How wrong are commitments of this kind? Three targets: the mean error β, the SD of the errors ω, and the **typical error** √(β² + ω²), the root of the mean squared error. For first estimates ω² is the mean over relations, because it contains tau². These targets do not depend on the number or the order of the later studies.

## What is known without a simulation

Setting: estimates are normal and independent, tau is known, true means do not change, the commitments are independent of each other. One later study has the variance v = s² + τ². The commitment has the predictive variance C² = v + u², the reference R² = v + 1/W, with W the sum of the weights of the earlier studies. M(m, w) is the mean of |X| for X ~ N(m, w). The expected scores of a normal forecast are proved in [entry 1 of the proofs](../proofs/README.md). Where this part gives simulated numbers, it says so. They were drawn with the seeds of the pilots, so a full run gives slightly different ones.

### 1. The expected skill of one commitment, given its error

For a commitment that is not part of the data:

- log score: ½ log(R²/C²) + ½ - (v + b²)/(2C²);
- CRPS: R/√π + C/√π - M(b, v + C²).

A first estimate is also part of the reference, with weight a. Then the error of the reference has mean ab, and the reference part changes: the log skill gets + a²b²/(2R²) and the constant changes, and R/√π becomes M(ab, v + 1/W - a²v₁ + R²) - R/√π, with v₁ the variance of the first estimate. `run.R` uses these forms (`expected_skill`).

### 2. Its distribution over commitments

- The log skill is a constant minus a multiple of b². So its mean depends on the kind only through the typical error: put β² + ω² for b².
- For errors N(0, ω²) it is a constant minus ω²/(2C²) times a chi-square with 1 df. It has an upper limit and a long lower tail: its skewness is -√8 = -2.83. In general its variance over commitments is (ω⁴ + 2β²ω²)/(2C⁴).
- The mean CRPS skill for errors N(β, ω²) is the formula above with M(β, v + ω² + C²). With β = 0 it too depends only on the typical error. With β ≠ 0 and the same typical error, M is larger, so the skill is lower. M grows by .4% if β² is a fifth of β² + v + ω² + C², and by 3.4% if it is half.

### 3. Why clustering by source misses the target

Let σ_B² be the variance over commitments of the expected skill, and σ_W² the variance of the skill of one row for a given commitment. Two assumptions make the formulas simple. All rows have the same two variances. And the rows of a relation do not correlate once the commitment is given. The second one is not exact, because the references of these rows share earlier estimates. For the log skill with b = .10, tau .05 and SEs of .08, the correlations between the rows 2 to 6 of a relation are -.067 to -.015 (calculated with `log_forms()`). With G relations of n rows, and one row per source:

- true variance of the mean skill: σ_B²/G + σ_W²/(Gn);
- what clustering by source estimates (up to terms of order 1/G): (σ_B² + σ_W²)/(Gn).

The ratio is 1 + (n - 1)ρ, with ρ = σ_B²/(σ_B² + σ_W²): the design effect of a cluster sample. More studies per relation do not help. The log score is a quadratic form in normal variables, so for it the ratio has an exact value without these two assumptions. Part A writes it for every layout with one source per row (`layouts.csv`, column `design_effect_log`). Examples for theories with a right stated SD of .10 and tau from 0 to .20: 1.25 with 5 estimates per relation, 2.1 with 10, 6.0 with 30, and 4.7 to 7.8 with 5 to 40. A ratio of 6 makes the printed SE too small by a factor of 2.4.

### 4. Intervals from the relation means, with many later studies

**Log skill.** With very many later studies the relation means are known without noise. If all relations have the same size, SEs and tau, each mean of the log skill is a constant minus a multiple of b². Most intervals that work from relation means (`t`, CR2, `two-way`, `Hartung-Knapp` below) are then one and the same t interval for the mean of G squared errors. For normal errors with mean 0 its miss rate was calculated (`limit_t()` in `run.R`). Two intervals that allow for skewed data, and the errors of the kind `mixed` (see the design), were simulated with 20,000 draws per number (Monte Carlo SE at most .0035).

| Log skill, relations | 5 | 6 | 12 | 20 | 35 | 50 | 62 |
|---|---|---|---|---|---|---|---|
| Normal errors: t interval, calculated | .174 | .166 | .130 | .107 | .088 | .078 | .074 |
| Normal errors: Hall's transformation of t | .099 | .094 | .064 | .057 | .053 | .053 | .049 |
| Normal errors: bootstrap-t | .082 | .085 | .062 | .057 | .052 | .052 | .048 |
| `mixed`: t interval | .465 | .441 | .346 | .269 | .201 | .164 | .144 |
| `mixed`: Hall's transformation of t | .297 | .270 | .191 | .127 | .074 | .057 | .053 |
| `mixed`: bootstrap-t | .237 | .253 | .203 | .150 | .096 | .072 | .065 |
| `mixed`: interval of section 5, calculated | .271 | .301 | .366 | .365 | .358 | .355 | .354 |

- Nearly all misses of the t interval are on one side: with 5 relations .173 above the true value and .002 below it. The commitments then look better than their kind is. The reason is the long lower tail. A few very wrong commitments carry the mean, and small samples often hold none.
- For the log skill the t interval needs almost 60 relations to fall to .075.
- With 12 or more relations the two intervals for skewed data are near .05 to .06 if the errors are normal. If they are not, they need 35 or more, but they do get right in the end.

**CRPS skill, the main target.** Here the relation mean is a constant minus M(b, v + C²). This grows like b² for small errors and like |b| for large ones, so it is less skewed. With one SE and one tau, every miss rate depends only on the number of relations and on q = (v + C²)/ω², the noise relative to the errors. If q grows, the case becomes that of the log skill. If the errors are very large, q is 0. For first estimates with one SE q is 3, which is near the case `theory`. The rates were simulated with 100,000 draws (`limits-crps.csv`, Monte Carlo SE at most .0012). `combined` is defined under Candidates.

| CRPS skill, normal errors, relations | 5 | 6 | 12 | 20 | 35 | 50 | 62 |
|---|---|---|---|---|---|---|---|
| t interval: `theory`, tau .05, SE .08 (q = 2.78) | .161 | .154 | .117 | .096 | .080 | .071 | .068 |
| t interval: `sure`, tau .05, SE .08 (q = .90) | .141 | .134 | .101 | .084 | .072 | .065 | .063 |
| t interval: `sure`, tau .05, SE .028 (q = .40) | .123 | .118 | .088 | .075 | .066 | .061 | .059 |
| t interval: `wild`, tau .05, SE .028 (q = .18) | .106 | .102 | .078 | .068 | .062 | .057 | .057 |
| t interval: errors very large against all other SDs (q = 0) | .078 | .077 | .065 | .059 | .058 | .053 | .054 |
| `Hall`: `theory`, tau .05, SE .08 (q = 2.78) | .093 | .083 | .058 | .052 | .052 | .050 | .050 |
| `Hall`: `sure`, tau .05, SE .08 (q = .90) | .082 | .073 | .052 | .047 | .048 | .047 | .047 |
| `Hall`: `sure`, tau .05, SE .028 (q = .40) | .073 | .065 | .047 | .044 | .046 | .046 | .046 |
| `Hall`: `wild`, tau .05, SE .028 (q = .18) | .065 | .057 | .043 | .043 | .046 | .046 | .046 |
| `Hall`: errors very large against all other SDs (q = 0) | .060 | .057 | .047 | .046 | .048 | .048 | .048 |
| `combined`: `theory`, tau .05, SE .08 (q = 2.78) | .064 | .061 | .058 | .054 | .054 | .052 | .052 |
| `combined`: `sure`, tau .05, SE .08 (q = .90) | .075 | .071 | .065 | .057 | .058 | .055 | .055 |
| `combined`: `sure`, tau .05, SE .028 (q = .40) | .083 | .078 | .070 | .061 | .062 | .059 | .058 |
| `combined`: `wild`, tau .05, SE .028 (q = .18) | .088 | .083 | .073 | .065 | .066 | .062 | .062 |
| `combined`: errors very large against all other SDs (q = 0) | .096 | .090 | .081 | .072 | .072 | .070 | .069 |

- For the CRPS the t interval misses less than for the log skill. With `sure` and tau .05 it is at .072 with 35 relations. So it needs fewer relations than for the log skill when the errors are large compared with the noise.
- `combined` misses more, the larger the errors are. With 5, 6 and 12 relations it cannot stay below .075 for every kind with normal errors: its rates reach .096, .090 and .081. With 20 relations the largest rate is .072.
- If q is .40 or less, that is, with large errors or precise studies, `Hall` misses less than `combined` with every number of relations shown.

### 5. An exact interval for the typical error

The estimated error of the commitment in relation r is e_r = δ_r minus the pooled later studies, with the variance V_r = 1/ΣW of the pooled mean. If the errors are N(0, ω²), then e_r ~ N(0, V_r + ω²), and Q(m) = Σ e_r²/(V_r + m) at m = ω² has a chi-square distribution with G df. Q falls in m. So all m for which Q(m) lies between the 2.5% and the 97.5% quantile of that distribution form a 95% interval for the squared typical error. **It misses in exactly .05, for any number of relations and any sizes.** Assumptions: the setting above, normal errors with mean 0, and the same ω in all relations. The proof is the text of this paragraph. If Q(0) is below a quantile, that limit is set to 0. For commitments that are all exactly right the interval therefore misses in .025 only.

*If the mean error is not 0*, put m = β² + ω². Every term e_r²/(V_r + m) still has mean 1, but it is less spread than a chi-square with 1 df. Proof: let x = β²/(V_r + m) and s the root of the term. The log ratio of its density to that of |Z| has the derivative (√x/(1 - x)) [tanh(s√x/(1 - x)) - s√x]. The tanh is concave for s > 0, so the ratio first rises and then falls. At s = 0 it is below 1. Two distributions with equal means whose densities cross in the order below, above, below are ordered in the convex order (criterion of Karlin and Novikoff), and sums of independent terms keep that order. This order alone does not bound the miss rate: it does not follow that the probability outside two fixed quantiles is at most .05. So the rate was calculated. With equal V_r it has a closed form by the noncentral chi-square. It is at most .05 for all shares of β² and all numbers of relations that were calculated (`limits.csv`, column `typical_biased`). With unequal V_r it was calculated for 60 random or extreme sets of V_r, β and ω per number of relations (column `typical_unequal`). The largest rate was .0500. This is a search and not a proof.

*If the errors are not normal*, the interval is wrong, and more relations do not help. With mean error 0 and many relations it misses in 2Φ(-1.96 √(2/(κ - 1))), κ = E b⁴/(E b²)²: .05 for κ = 3, .11 for κ = 4. The kind `mixed` (four fifths with an SD of .05, one fifth with .20) has κ = 9.75. Its rates are in the last row of the first table in section 4.

*If the errors do not all have the same ω*, the interval is wrong too, even if each error is normal. First estimates have one ω only if tau and the SE of the first estimate are the same everywhere. For given variances ω_r² and many relations the rate is 2Φ(-1.96 √(3/κ)), with κ = 3 mean(ω_r⁴)/(mean ω_r²)². The rates for few relations were calculated as well:

| First estimates, mean error 0 | κ | 5 | 12 | 35 | many |
|---|---|---|---|---|---|
| tau .05, SEs evenly spread from .04 to .12 (`typical_first_se`) | 3.5 | .061 | .065 | .067 | .068 |
| SE .08, tau evenly spread from 0 to .20 (`typical_first_tau`) | 4.1 | .076 | .085 | .090 | .093 |

*From errors to skill.* With mean error 0 and one ω in all relations, the expected skill falls in the typical error. So the limits of the typical error give limits of the expected skill, with the same miss rate. This holds for a known tau. An estimated tau breaks it, because the skill also depends on tau directly.

### 6. How wide any interval must be

Upper divided by lower limit of the typical error, if the later studies leave no noise: 3.9 with 5 relations, 3.4 with 6, 2.3 with 12, 1.9 with 20, 1.6 with 35. This interval has equal tails. The smallest possible ratio among 95% intervals that are built from Σe² is only a little smaller: 3.81 with 5 relations, 3.34 with 6 and 2.28 with 12, instead of 3.93, 3.42 and 2.30. Intervals of another form were not examined.

### 7. When no interval can work

- **Few relations.** Suppose one commitment in twenty is far off and the others are right. A record of G relations holds none of the bad ones with probability .95^G: .77 with 5 relations, .54 with 12, .17 with 35. Such records cannot show that the kind has bad commitments. An interval that is to be right in .95 of records without an assumption about the tail needs at least 59 relations here, and the share of bad commitments can be smaller. Bahadur and Savage (1956) prove the general form: without a limit on the tails there is no valid interval for a mean with finite length.
- **A few commitments that are off to one side.** The interval of the mean error has the same problem. For errors with long tails on both sides the t interval is on the safe side: for `mixed` it misses in .031 to .050 (5 to 62 relations, simulated, no noise in the later studies). If a few commitments are off to one side, it fails (calculated with `mean_error_groups()`, no noise):

  | Mean error, t interval | 5 | 6 | 12 | 20 | 35 | 62 |
  |---|---|---|---|---|---|---|
  | `one-sided`: one in five too high by .25 | .136 | .138 | .081 | .066 | .059 | .055 |
  | `rare`: one in twenty too high by .50 | .109 | .126 | .191 | .204 | .141 | .087 |

  Hall's transformation is no way out (simulated, no noise). With `rare` it misses in .110, .189 and .149 with 5, 12 and 35 relations, and with `mixed` in up to .086.
- **One source sets several commitments.** If the errors of G commitments correlate c, their mean has the variance (1 + (G - 1)c)/G times ω². That is never less than cω², however many relations there are. With c = .5 the interval of the mean error misses in .32 (5 relations), .55 (12) and .74 (35), and that of the typical error in .11, .21 and .47 (columns `mean_error_same_source` and `typical_same_source`). The record does not show c, because it holds only one draw of what the commitments share.
- **Relations chosen because they looked good.** If the better half of the commitments is kept, by the size of the error, the mean squared error of those kept is .14 of the true one (normal errors). If the better of each pair is kept, it is 1 - 2/π = .36. No calculation from the kept relations can undo this. The arm `chosen` shows the size. The mean error stays right only if the errors are spread evenly around 0. A kind with a bias looks less biased after such a choice.

## Candidates

All use the package's defaults: tau by DerSimonian-Laird within each relation, cumulative reference. `G` is the number of relations that count.

| Target | Candidate | What it is |
|---|---|---|
| mean skill | `t` | t interval over the relation means, G - 1 df (Ibragimov & Müller). It equals CR2 with Satterthwaite df when each relation has the same weight and the working model gives all relation means one variance |
| | `Hall` | the t interval after Hall's cubic transformation of t, with the skewness of the relation means |
| | `bootstrap-t` | 999 resamples of the relation means, t of each, quantiles .025 and .975 |
| | `two-way` | clustered by relation and by source: V(relation) + V(source) - V(both), each with G/(G - 1), min(G, sources) - 1 df (Cameron et al.). When it is below V(relation), V(relation) is used |
| | `Hartung-Knapp` | random-effects meta-analysis of the relation means, Paule-Mandel variance, within variance pooled over relations, Hartung-Knapp test. It weights relations by their precision, so with unequal sizes it estimates another mean than the target. Part of its misses is this difference |
| | `errors` | the interval of the typical error, turned into expected skill at the estimated tau |
| | `combined` | see below |
| row skill | `printed` | what the package prints: clustered by source |
| | `CR2`, `CR2 exchangeable` | clustered by relation, bias-reduced, Satterthwaite df (Pustejovsky & Tipton). Working models: independent rows; rows of a relation correlate, with the estimated correlation |
| | `two-way`, `combined` | as above, for the mean over all scored rows |
| mean error | `t` | t interval over the errors e_r, G - 1 df |
| | `Hall` | as for the mean skill, with the errors e_r. Added with the one-sided kinds, because the t interval fails there |
| | `two-way` | the errors as means of δ_r - y over the later rows, clustered by relation and by source, min(G, sources) - 1 df |
| | `Hartung-Knapp` | random-effects meta-analysis of the errors e_r, Paule-Mandel, Hartung-Knapp |
| SD of errors | `chi2`, `chi2-t` | Q-profile interval, centred at the weighted mean |
| typical error | `chi2`, `chi2-t` | the interval of section 5, centred at 0 |
| log skill | `t`, `Hall`, `combined` | as for the mean skill, with the log score |

**`chi2` and `chi2-t`.** `chi2` takes V_r = 1/ΣW at the estimated tau as known. `chi2-t` replaces it: the t test of e_r against 0 (Hartung-Knapp SE of the pooled later studies, their number minus 1 as df) has a p-value, and V_r becomes the variance for which a normal test has the same p-value. The estimate that goes with these intervals is the m for which Q(m) equals its degrees of freedom (G around 0, G - 1 around the weighted mean), or 0 if Q(0) is smaller. If the commitments are exactly right, the terms of Q(0) are then squares of standard normal variables.

**`combined`** was built for this study. It has no literature of its own. Let m be the observed mean skill, h the half-width of the usual interval for the commitments that were scored (clustered by source, t quantile), and F(x) the mean expected skill of the layout for a typical error x and mean error 0, at the estimated tau. Let x₁, x₀, x₂ be the lower limit, the estimate and the upper limit of the typical error (`chi2-t`). The interval is

- lower limit: m - √(h² + (F(x₀) - F(x₂))²);
- upper limit: m + √(h² + (F(x₁) - F(x₀))²).

It joins the distances of two separate intervals as Zou (2007, equations 11 and 12) does for sums. The first distance is for the noise in the later studies, the second for the draw of the commitments. The two parts of the error of m do not correlate (law of total variance). For commitments that are exactly right it is not narrower than the usual interval. With very many later studies it becomes the interval of section 5 for the log skill, when all relations have one SE and one tau. For the CRPS it does not, because then m is not equal to F(x₀). Calculated for that limit, it misses in up to .088 with 5 relations, .073 with 12 and .066 with 35 for the kinds and SEs of this design (table in section 4). In between it is an approximation, and only the simulation can judge it.

**`Hall`.** With S = (m - μ)/s and g the sample skewness, the transformed value is √G (S + gS²/3 + g²S³/27 + g/(6G)). It rises in S, so it can be solved for μ. The formula was checked against Boik (2008, equation 17), which gives it for regression.

## Design

**Layouts.** Rows are later studies. SEs run from .04 to .12 in an order that differs between relations, unless the table says something else.

| Layout | Relations | Estimates per relation |
|---|---|---|
| `short` | 5, 6, 12, 20, 35 | 5 |
| `equal` | 5, 6, 12, 20, 35 | 10 |
| `long` | 5, 6, 12, 35 | 30 |
| `uneven` | 5, 6, 12, 20, 35 | 5 to 40, evenly spaced on the log scale |
| `sheet` | 13 | the relations of the bundled TPB sheet with at least five usable estimates (5 to 36), with their SEs, years and sources |
| `sheet-all` | 35 (first estimates: 19 count) | all relations of the sheet that have a scored row |
| `shared` | 5, 6, 12, 20, 35 | as `equal`, but ten sources report every relation |
| `fine-equal` | 5, 6, 12 | as `equal`, with all SEs times .35 (.014 to .042) |
| `fine-long` | 5, 6, 12 | as `long`, with all SEs times .35 |

For a first estimate the first row of a relation is the commitment, so there is one row less. The `fine` layouts have SEs of the size that the bundled sheet has (median .026). `combined` misses most when errors are large and later studies are precise (section 4), so they are a hard test for it.

**Tau.** .05 or .15 in all relations; `varying`, evenly spread from 0 to .20 and unrelated to size; `by-size`, the same values with the largest in the smallest relation (only `uneven` and `sheet`). The `fine` layouts have only .05 and .15. The analysis always uses the default estimate, except in the arm `known tau`.

**Kinds of commitments.**

| Kind | Class | Stated SD | Errors |
|---|---|---|---|
| `theory` | theories | .10 | N(0, .10²): honest |
| `sure` | theories | .05 | N(0, .15²): stated SD a third of the true one |
| `wild` | theories | .10 | N(0, .30²): stated SD a third of the true one, large errors |
| `high` | theories | .05 | N(.15, .05²): all too high |
| `exact` | theories | 0 | none |
| `first` | first estimates | own SE and tau | unbiased |
| `first-high` | first estimates | own SE and tau | too high by .15 on average |
| `mixed` | not normal | .10 | four fifths N(0, .05²), one fifth N(0, .20²): variance as `theory`, long tails on both sides |
| `one-sided` | not normal | .10 | four fifths N(0, .05²), one fifth N(.25, .05²) |
| `rare` | not normal | .10 | nineteen of twenty N(0, .05²), one of twenty N(.50, .05²) |

**Arms.**

| Arm | Cells | Role |
|---|---|---|
| `main` | `short`, `equal`, `long`, `uneven`, `sheet` and the two `fine` layouts with all kinds and their tau levels. All deviations are independent | rules 1 to 3 |
| `shared` | `shared` and `sheet`: deviations of one source from the true means correlate .5 between relations. `theory`, `sure`, `exact` | rule 4 |
| `one source` | `shared`, with the deviations of one source correlated .5 as in the arm `shared`. In addition the errors of all commitments correlate .5 (`theory`), or one source gives all first estimates (`first`) | reported |
| `founders of the sheet` | `sheet` with `first` and `first-high`. Deviations of one source correlate .5. Nine sources give the 13 first estimates: seven give one, two give three | rule 4 |
| `chosen` | `equal`: of two commitments per relation the one with the higher mean skill is kept | reported |
| `small too` | `sheet-all` with all kinds but `wild`, `one-sided` and `rare` | reported |
| `known tau` | `equal` (6), `uneven` (12) and `sheet` with all kinds, tau = .15 given to the analysis | gates 6 and 7 |

931 cells with 8,000 programs each, all with new draws. 780 of them belong to the arm `main`: 390 for theories, 156 for first estimates and 234 for the three kinds that are not normal. A miss is an interval that does not contain the true value. The true values are calculated with the true tau (`targets()` in `run.R`), not simulated. The Monte Carlo SE of a rate of .05 is .0024.

## Rules

The accepted range of earlier studies is .025 to .075, a convention. Here only the upper end decides. A rate below .025 means that the interval is wider than needed. Then the user errs on the safe side. The share of such cells is reported (column `below.025`).

**This choice matters for the result.** With both ends of the range, `combined` would fail for the mean skill. The pilots had shown this when the rule was written. So `verdict.txt` also prints rule 2 with both ends: the miss rate minus two Monte Carlo SEs must then be at least .025 too. That line decides nothing.

**Rule 1, where does a candidate hold?** A candidate holds in a cell if its miss rate plus two Monte Carlo SEs is at most .075. With 8,000 programs this allows rates up to .069. It holds from R relations on if it holds in all deciding cells of the class with R or more relations. The deciding cells are those of the arm `main` without the three kinds that are not normal. R is one of 5, 6, 12, 20 and 35, and the smallest such R counts. This is done for each target and for each class (theories, first estimates).

If no candidate holds with all layouts, the rule is applied once more without the `short` layouts. A verdict from this second pass carries the condition that the median relation has at least 10 usable estimates.

**Rule 2, which candidate?** The one that holds from the smallest R. If several do, the one with the smallest geometric mean width over the deciding cells of the class (without the kind `exact`, for which a width can be 0).

**Rule 3, errors that are not normal.** Rules 1 and 2 are applied once more, with the cells of `mixed`, `one-sided` and `rare` added to the deciding cells of both classes. The result is a second verdict, *with the non-normal kinds that were tested*: a candidate and its smallest number of relations R', or "no candidate holds". It can be another candidate than that of rule 2. It does not say that a candidate is right for all errors that are not normal. The table of rule 1 also shows the largest miss rate of every candidate in these cells with R or more relations (column `not_normal`; with 5 or more if the candidate does not hold). **The design all but fixes this verdict.** For the mean error it follows from section 7: with `rare` and later studies without noise, the t interval misses in .14 to .20 with 12 to 35 relations. In the last pilot the largest miss rate in the cells with 35 relations was .14 or more for every candidate of every target. So "no candidate holds" would be no news. The full run only shows by how much they fail.

**Rule 4, sources that report several relations.** The verdicts of rules 2 and 3 are for records in which every source reports one relation. For other records:

- Theories: rules 1 and 2 are applied once more with the cells of the arm `shared` added. The result is a verdict *shared sources*, which can name another candidate or none. The same is done for the verdict of rule 3, with the cells of the non-normal kinds and of `shared` added.
- First estimates: every candidate that holds under rule 2 from 12 or fewer relations on is looked up in the six cells of `founders of the sheet` (13 relations), and not only the one that was picked. For each the largest miss rate is printed, and whether it holds in all six. The narrowest one that holds in all six (geometric mean width over these cells) is named. Its verdict then also covers records in which sources report several relations, as long as no source gave more than a quarter of the counting commitments (three of 13 is .23). If none holds, there is no such verdict. The same is done for the candidates of rule 3.

This matters for `t` and `two-way` of the mean error. They are the same interval when every source reports one relation, and `two-way` is never narrower. So rule 2 alone would always name `t`, and `two-way`, which was made for shared sources, would never be judged.

**Outcome of a class.**

| Outcome | When | What is proposed for the package |
|---|---|---|
| A | a candidate holds for the mean skill | A second interval, "mean skill of commitments of this kind, each counted once, in relations with as many later studies as here", next to the printed one. The text gives both means, because they differ |
| B | none for the mean skill, but one for the typical error | No interval of skill for this question. Instead "commitments of this kind are typically off by x (95% interval)" |
| C | neither, but one for the mean error | Only the mean error of the commitments with its interval, and the sentence of outcome D for the skill |
| D | none of the three | The text says: "The record cannot answer how commitments of this kind do in general. In simulations no interval was right with up to 35 relations." |

For all outcomes:

- The new line appears only with R to 35 relations that have five or more usable estimates (and with the condition of the second pass, if it applies), all in one metric. If sources report several relations, rule 4 says whether it appears, with which candidate and from which R. Otherwise the text says that the question cannot be answered, and why: "It cannot be answered with fewer than R relations." More than 35 relations were not tested, and the text says that then.
- Commitments that share an origin (one source, one theory, one author team) are not independent. The line says "if the commitments were set independently". It does not appear when the record shows that one source gave more than a quarter of them.
- Nobody can check with 5 to 35 commitments whether their errors are normal. So only the verdict of rule 3 can become a default line of `summary()`, with its own candidate and R'. Its help page says that it held in the non-normal kinds that were tested, and that section 7 shows kinds for which no interval can hold. The verdict of rule 2 is offered on request only, with the words "if the errors of such commitments are normal", and its help page gives the largest miss rate in the non-normal kinds. If rule 3 finds no candidate, there is no default line.
- Rule 3 is strict. A t interval for any mean fails with rare large values, and it is used all the same. We keep the rule because a default line also reaches users who did not ask for it.
- The help page of a skill interval gives the limits for large errors (section 4) and says what was not covered: errors with an SD above .30, and SEs below .04 with fewer than 13 relations other than in the `fine` layouts.
- Each target has its own verdict. In outcome A the typical error and the mean error are added if they have a candidate of their own, under the same conditions. In outcome B the same holds for the mean error. They are in the unit of the estimates, so they are easier to read than a skill. The SD of the errors has a verdict too, but no line is proposed for it, even if `verdict.txt` lists it as possible.
- The verdicts print every candidate that holds, with its R. If one candidate holds by rules 2, 3 and 4 from the same R, it is used for all records, even if another one is a little narrower. For first estimates "holds by rule 4" means that it holds in all six cells of `founders of the sheet`. The package then needs one method.
- If the two classes differ, each class gets its own outcome, and R is taken from its own class.
- If a candidate holds for the row skill, the printed mean over rows gets this interval as well, under the same conditions. If none holds, the help page says that it has no such interval. The log skill gets a line only if its own candidate holds.
- The sentence "This assumes that the relations were not chosen because of their results" always goes with the line.
- The present sentence, that each claim is about the commitments that were scored, stays for the printed interval in every outcome.

These are proposals. The maintainer decides about the package.

**Always reported, whatever the outcome:** the largest miss rates of `t`, `combined`, the printed interval and the intervals of the errors in the arms that do not decide; the side of the misses; the widths; and how often the interval of the mean skill lies wholly above or below 0 (columns `positive` and `negative` of `rates.csv`). An interval can hold and still be too wide to be of use.

## Gates

If a gate fails, the run is void. An error in the code may then be corrected, but no rule and no cell. The report names the failure. If no error is found, the run is repeated once in full with new seeds, and the second run counts, whatever it shows.

1. Every interval of every program was found.
2. For 18 combinations of layouts and kinds, two programs each: row skills (both scores), tau, mean skill and the limits of the printed interval equal those of `qtp()` and `qtp_aggregate()` within 1e-8.
3. The solver equals the package's own Q-profile solver, and `uniroot()` for the version centred at 0, within 1e-7 (300 problems each).
4. `CR2`, `CR2 exchangeable` and `t` equal the results of the package clubSandwich within 1e-7, for three sets of relation sizes. If clubSandwich is not installed, this gate is not run, and the report says so.
5. The calculated rates of the t intervals in sections 4 (log skill) and 7 (mean error, `one-sided` and `rare`) meet a simulation of 20,000 draws within four Monte Carlo SEs, for eight numbers of relations. The inversion integral for sums of weighted squares (section 5) equals `pchisq()` and a second integral within 1e-6.
6. Known tau: the simulated mean skills (CRPS over relations and over rows, log score) and the simulated mean error meet the calculated targets within four Monte Carlo SEs, for all kinds of commitments. The SD of the mean log skill is within 6% of its exact value (not calculated for the kinds that are not normal).
7. Known tau: the intervals `chi2` of the typical error and of the SD of the errors miss in .05 within four Monte Carlo SEs, for `theory`, `sure`, `wild` and `first` (normal errors with mean 0). For `first` the variances of the errors differ between relations, but only a little here: a check before the run gave rates of .050 to .051 in the three layouts.

The full run makes 24 comparisons of four Monte Carlo SEs in gate 5, 120 in gate 6 and 24 in gate 7. If the code is right, the chance that one of them fails is about .01.

## How to run

From the repository root, with `SIM16_WORKERS` processes:

```sh
SIM16_WORKERS=2 Rscript --vanilla studies/sim16-new-commitments/run.R OUT
```

`OUT` gets `verdict.txt` (gates, the tables of rule 1, the verdicts of rules 2 to 4 with all candidates that hold, the record), `rates.csv` (all cells and candidates), `limits.csv`, `limits-crps.csv` and `layouts.csv` (part A). Every verdict can be read from `verdict.txt` alone. A stopped run goes on when it is started again with the same `OUT`. `OUT/blocks/setup.rds` stores the seeds, the number of programs, the version of R, and the checksums of `run.R`, of the package code and of the bundled sheet. If one of them differs, the script stops, because the finished blocks belong to another run. After a correction of the code an empty `OUT` is needed. The run installs nothing. It takes about 9,700 seconds of processor time, estimated from the pilot on a computer that was busy with other programs. The number of processes does not change the results.

`SIM16_TRY=1000` runs all cells with 1,000 programs and other seeds. It needs its own `OUT`. Its record is marked as void.

## What the pilots decided

The pilots used other seeds, 800 to 5,000 programs per cell in earlier versions of the code, and two passes over all 583 cells of the first design with 1,000 and 500 programs. They shaped the design, so they are named here. The rates in this list are from these early pilots.

- With small relations included, no interval of the typical error held in the layout of the bundled sheet when tau was .15 or varied (misses of .11 to .56). This led to the limit of five estimates.
- With tau pooled over relations the same intervals did worse when tau was related to size. So every relation keeps its own tau, as in the package.
- The plain translation of the typical error into skill (`errors`) held with a known tau and failed with an estimated one (up to .86 for exact commitments). This led to `combined`.
- The interval of section 5 failed in the kind `mixed`. This led to rule 3 and to the candidates `Hall` and `bootstrap-t`.
- When ten sources reported all relations, all intervals of the mean skill but `combined` and `two-way` failed badly (`t` up to .48 with 35 relations and exact commitments), and `Hartung-Knapp` for the mean error missed in up to .73. This led to rule 4 and to the candidates `two-way` and `t` for the mean error.
- An independent review then ran the code with commitments that the design left out. The t interval of the mean error, which held in `mixed`, failed when a few commitments were off to one side. `combined` missed more with larger errors and with smaller SEs. This led to the kinds `one-sided`, `rare` and `wild`, to the `fine` layouts, to `long` with 6 relations, and to `Hall` for the mean error. The look-up of rule 4 was widened to all candidates that hold.

**What the last pilot suggests.** All 931 cells of the present design were run with 500 programs each and other seeds, and all gates passed. The table gives the largest miss rate over the cells of a group. The Monte Carlo SE is .011 at a rate of .07, and the largest of hundreds of such rates lies above the largest true rate. So the table shows which candidates fail clearly, and not which ones hold. After this pilot the number of programs of the full run was set to 8,000 and a rounding error in a reported column of `layouts.csv` was removed. The script then ran through all cells with 40 programs each, and all gates passed. After that a last reader checked both files. The calculated rate of the t interval for the log skill (`limit_t()`) had a small error that grew with the number of relations: .0751 instead of .0737 with 62. It was corrected, and with it the first table of section 4. The final script ran through all cells once more with 40 programs each. All gates passed, and no simulated rate changed.

| | Theories, 390 cells | First estimates, 156 | Shared sources, 54 | Founders, 6 | `mixed`, 78 | `one-sided`, 78 | `rare`, 78 |
|---|---|---|---|---|---|---|---|
| mean skill, `combined` | .094 | .056 | .058 | .046 | .242 | .248 | .584 |
| mean skill, `Hall` | .128 | .126 | .484 | .138 | .302 | .244 | .474 |
| mean skill, `bootstrap-t` | .124 | .126 | .478 | .124 | .290 | .226 | .498 |
| mean skill, `t` | .176 | .176 | .466 | .156 | .410 | .308 | .642 |
| mean skill, `two-way` | .176 | .176 | .120 | .122 | .410 | .308 | .642 |
| typical error, `chi2-t` | .100 | .246 | .190 | .106 | .344 | .236 | .692 |
| mean error, `t` | .092 | .078 | .768 | .106 | .066 | .152 | .212 |
| mean error, `two-way` | .092 | .078 | .066 | .078 | .066 | .152 | .212 |
| mean error, `Hall` | .112 | .096 | .762 | .124 | .092 | .134 | .204 |
| row skill, `combined` | .168 | .112 | .126 | .082 | .302 | .286 | .628 |
| row skill, `printed` | .810 | .618 | .666 | .548 | .850 | .764 | .996 |

17 cells were run again with 4,000 programs (Monte Carlo SE at most .008):

- `combined`, `wild`, tau .05: .084 in `fine-long5`, .076 in `long6`, .072 in `fine-long6`, .054 in `fine-long12` and .054 in `long35`. With `sure` and tau .05 it was .062 in `fine-long12`.
- Mean error in the six cells of `founders of the sheet`: `t` .081 to .110, `two-way` .061 to .079.
- `rare` in `long12` with tau .05: .180 for the t interval of the mean error, .572 for `combined`.

What a reader should expect:

- **Mean skill, normal errors.** `combined` is the only interval that may hold. For theories probably from 12 relations on, and not from 5 or 6. For first estimates it may hold from 5 relations on: its largest rate in the pilot was .056. In 52% of the deciding cells it missed in less than .025, so it is often wider than needed. With both ends of the range no interval of the mean skill holds.
- **Mean error, normal errors.** The t interval may hold. For first estimates it probably does not cover records that share sources as the bundled sheet does. `two-way` fails there by a little and `t` by more.
- **Errors that are not normal.** No candidate holds, neither for the skill nor for the mean error. By section 7 this was to be expected when rule 3 was written.
- **Chosen relations.** `combined` missed in .11 to .20 with 5 relations and in .91 to .96 with 35.
- **`Hartung-Knapp` for the mean skill** shows the difference of targets named under Candidates. In `uneven35` with `exact` and tau .05 its mean was .0044 and the target .0061. It missed in .50, always on the same side.

So the likely result is outcome A in both classes, on request only and for normal errors, and no default line at all: neither for the skill nor for the mean error. The rules were not written to reach this result, but a reader should know that it was expected.

## Not covered

- Commitments whose errors depend on the size of the relation, on tau, or on the SEs in other ways than first estimates do.
- A typical error relative to the stated SD of each commitment. For honest first estimates with varying tau it would be the more natural measure.
- True effects that are not normal, effects that change over time, and selective publication ([`sim15-selection`](../sim15-selection/protocol.md)). Selective publication changes the pooled later studies, so it changes the estimated errors.
- Revised commitments (several commitments per relation), `qtp_reviews()`, moderator levels, and a tau that is pooled over relations or given by the user.
- Correlations of sources or commitments other than .5, and errors that are not normal together with shared sources.
- Normal errors with an SD above .30, where `combined` can miss more (the row q = 0 of the CRPS table in section 4).
- SEs below .04 with fewer than 13 relations, other than in the `fine` layouts, and a tau of 0 in all relations.
- Errors that are not normal in other ways than the three kinds here. Section 7 shows why no list of kinds can be complete.
- More than 35 relations.

## Sources

Opened:

- Cameron, A. C., Gelbach, J. B., & Miller, D. L. Robust inference with multiway clustering. Draft of 13 May 2008. The article of 2011 was not opened.
- Boik, R. J. (2008). Accurate confidence intervals in regression analyses of non-normal data. *Annals of the Institute of Statistical Mathematics, 60*, 61-83. [PDF](https://www.ism.ac.jp/editsec/aism/pdf/060_1_0061.pdf). Sections 1 and 5.2.
- IntHout, J., Ioannidis, J. P. A., & Borm, G. F. (2014). The Hartung-Knapp-Sidik-Jonkman method for random effects meta-analysis. [PMC4015721](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC4015721/). It gives the formula, and it asks for caution with five or fewer studies of very unequal size.
- Ibragimov, R., & Müller, U. K. Slides of 8 May 2008 on the t statistic with few groups. The article of 2010 was not opened.
- Owen, A. B. (2025). [arXiv 2508.10083](https://arxiv.org/abs/2508.10083). On intervals for a mean of skewed data. It reports the result of Bahadur and Savage (1956), which was not opened.
- Pustejovsky, J. E., & Tipton, E. (2018). Small-sample methods for cluster-robust variance estimation. Read as [arXiv 1601.01981v2](https://arxiv.org/abs/1601.01981).
- Zou, G. Y. (2007). Toward using confidence intervals to compare correlations. *Psychological Methods, 12*, 399-413.

Known only from other texts: Hall (1992) for the transformation of t, through Boik; the criterion of Karlin and Novikoff (1963); Viechtbauer (2007) for the Q-profile interval, through the help page `confint.rma` of the package metafor; Hartung and Knapp (2001).
