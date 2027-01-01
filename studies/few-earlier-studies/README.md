# With few earlier studies, should the forecasts use a *t* distribution?

These are proofs, calculations and small simulations. No protocol was fixed beforehand. They follow up on part 1 of [`reference-forms`](../reference-forms/README.md), which left one case open: `tau = "prequential"`. There tau comes from the earlier studies only, often from very few, and the package then takes it as known. A *t* distribution has longer tails than a normal one. It is the usual way to allow for an SD that was estimated from few values.

**Answer: no *t* is added. No score, argument or default changes.**

1. **The expected log skill of a right exact commitment does not change.** *Exact* means a stated SD of 0. With equal SEs it is the same with the true tau, with normal forecasts and with any *t* (proof A). Single programs can still be read differently. In the simulation below, .185 of the programs with such a commitment had another log reading than with the true tau, and .164 with the *t*.
2. **For a wrong exact commitment the normal form can exaggerate the loss in the log score.** This happens if tau is larger than about half the SE. With k earlier studies the loss can be up to (k - 1)/(k - 3) times as large as it should be (proof B). A *t* removes most of this. But if tau is smaller there is nothing to remove, and a *t* then makes the loss look too small. Nobody knows beforehand which case holds.
3. **A commitment with an SD of its own mostly looks better than it is by the log score.** This holds for first estimates (proof F) and for most commitments that state an SD. A *t* removes a part of this.
4. **The CRPS skill is already close to right with normal forecasts.** For exact commitments a *t* with k - 1 df moved it further away in 62 of 64 calculated cells. For first estimates it moved it nearer, but by .005 at most.
5. **The two scores need different *t* distributions** (proof D). One forecast cannot be best for both.

**If you use `tau = "prequential"`: read the CRPS skill and not the log skill.** In all 30 simulated cells the CRPS skill *without* a *t* gave another reading than with the true tau less often than the log skill *with* one.

## Terms

- **k** is the number of earlier studies. All studies have the same SE, s. The SD of the true effects is tau.
- The unit is the *predictive SD*, √(s² + tau²). So the error of a right commitment has an SD of 1.
- **S²** is the variance of the k earlier estimates. With equal SEs the package forecasts with the SD **D**: D² is the larger of S² and s². If S² is below s², tau is estimated as 0. `run.R` checks this against `qtp()`.
- A commitment is *off by b* if it lies b predictive SDs away from the true mean.
- **Skill** compares a commitment with the running mean of the earlier studies. Above 0 the commitment forecasts better.

## Proofs

Assumptions: independent studies, normal effects and errors, and equal SEs. In proofs A to C the commitment is exact (stated SD 0). Proofs D and E are about the running mean alone.

**A. For a right commitment the expected log skill is ½ log(1 + 1/k), with every form.**

1. With normal values the spread S of the earlier estimates is independent of their mean. It is also independent of the new result. So D is independent of both errors below.
2. The commitment forecasts with the SD D. Its error has the variance 1.
3. The running mean forecasts with the SD D√(1 + 1/k). Its error has the variance 1 + 1/k.
4. Divide each error by its SD. Both ratios then have the same distribution.
5. A log score is a function of this ratio, minus the log of the SD. On average the two functions cancel. What is left is the difference of the logs, log √(1 + 1/k).

Nothing in step 5 depends on whether the function belongs to a normal or to a *t* distribution, if both forecasts use the same one.

A CRPS is the SD times a function of the same ratio. So the expected CRPS skill is √(1 + 1/k) - 1 times the expected CRPS of the commitment. That depends on the form, but only a little.

**B. For a wrong commitment the normal form multiplies the log loss by the mean of 1/D².** The normal log score contains -(error)²/(2D²). A commitment that is off by b has a mean squared error of 1 + b² instead of 1. So it loses b²/2 times the mean of 1/D². With the true tau it loses b²/2. If tau is never estimated as 0, D is S, and the mean of 1/S² is **(k - 1)/(k - 3)**. So the loss is 3 times as large as it should be with 4 earlier studies, and 2 times with 5. With 3 or fewer it has no limit. The package keeps the loss finite, because D never falls below s.

**C. The CRPS does not have this problem.** When a result lies far from the forecast, its CRPS is about the distance minus a multiple of the SD. The distance is not divided by D, so a D that is too small does little harm.

**D. Each score has its own best *t*.** Take the forecast from the running mean, and a tau that is never estimated as 0.

- *Log score:* a *t* with k - 1 df and the scale S√(1 + 1/k). If all values are measured in another unit, every log score changes by the same constant. Then the best forecast that moves with the data is the Bayes forecast with the prior 1/σ for the predictive SD σ, and that is this *t*.
- *CRPS:* a *t* with k df and a scale that is smaller by √((k - 1)/k). In another unit the CRPS changes by a factor. To remove the factor one divides the CRPS by σ. This turns the prior into 1/σ², which gives this *t*.

The link to the Bayes forecast is a general theorem that we did not look up again. A numerical search over all df and scales does not need it, and it found the same two forms with 4, 5 and 9 earlier studies (`best-t.csv`).

**E. With equal SEs the 95% interval of the running mean from a *t* with k - 1 df holds at least .95 of the new results, for every tau.** D is never below S, so the interval is never narrower than the textbook one. When tau is small it is too wide. `reference-forms` has the values.

**F. By the log score a first estimate looks better than it is.** Let the commitment be the mean of k₀ of the k earlier estimates, with the variance D²/k₀. A first estimate is the case k₀ = 1: the package calculates its variance as its squared SE plus the same estimated tau², and that is D². A review of k₀ of the earlier studies is of this kind too, if its SD is calculated with the same tau.

1. The commitment forecasts with the variance D²(1 + 1/k₀), and the running mean with D²(1 + 1/k). Both contain D. So the SD alone does not protect the commitment from a tau that is too small. For a right commitment that is *not* one of the earlier estimates, the argument of proof A holds again, and its expected log skill does not change.
2. The error of the commitment is the error of the running mean plus the distance between the two. Given S, the mean square of this distance is S²(1/k₀ - 1/k). So if the earlier estimates lie close together by chance, the commitment lies close to the running mean.
3. Divide both errors by their SDs and square them. Let tau never be estimated as 0, so that D is S. For the running mean the mean of this square is f = (k - 1)/(k - 3), as in proof B. For the commitment it is ((1 + 1/k)f + 1/k₀ - 1/k)/(1 + 1/k₀). With the true tau both are 1. So both lose more than they should, and the running mean loses the most.
4. A log score contains minus half of this square. So the log skill is too high by half the difference, **(f - 1)(k - k₀)/(2k(k₀ + 1))**. For a first estimate this is (k - 1)/(2k(k - 3)), for example .2 with 5 earlier estimates. If k₀ = k, the commitment is the running mean itself, and the skill is 0.

## Equal SEs

By numerical integration. **By what factor does the normal form multiply the log loss of a wrong commitment?** 1 is right (`factor.csv`).

| tau / SE | 3 earlier studies | 4 | 5 | 6 | 9 | 19 |
|---|---|---|---|---|---|---|
| 0 | 0.85 | 0.86 | 0.86 | 0.87 | 0.88 | 0.91 |
| 0.5 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.01 |
| 1 | 1.35 | 1.30 | 1.26 | 1.24 | 1.19 | 1.11 |
| 2 | 2.13 | 1.83 | 1.65 | 1.52 | 1.32 | 1.12 |
| 5 | 3.70 | 2.46 | 1.93 | 1.65 | 1.33 | 1.12 |
| no upper limit | no limit | 3.00 | 2.00 | 1.67 | 1.33 | 1.12 |

**Expected skill with 5 earlier studies** (`skill.csv`, which also has 4, 9 and 19). The *t* has 4 df.

| Commitment | tau / SE | Log skill: true tau | normal | *t* | CRPS skill: true tau | normal | *t* |
|---|---|---|---|---|---|---|---|
| right | 0.5 | .091 | .091 | .091 | .0538 | .0544 | .0551 |
| right | no upper limit | .091 | .091 | .091 | .0538 | .0556 | .0558 |
| off by .6 | 0.5 | -.089 | -.088 | -.045 | -.0462 | -.0437 | -.0356 |
| off by .6 | 1 | -.089 | -.136 | -.063 | -.0462 | -.0468 | -.0391 |
| off by .6 | 2 | -.089 | -.206 | -.080 | -.0462 | -.0482 | -.0409 |
| off by .6 | no upper limit | -.089 | -.269 | -.084 | -.0462 | -.0483 | -.0411 |

Over all 64 cells, the *t* was nearer to the skill with the true tau in 36 for the log score and further away in 12. In the other 16 the commitment is right and nothing changes. For the CRPS it was nearer in 2 and further away in 62. The largest distance was .009 with normal forecasts and .034 with the *t*.

**The best *t*** (5 earlier studies, a large tau; lower is better). The mean log loss of the running mean is 1.875 with normal forecasts. It is 1.638 with 4 df, and 1.654 with 5 df and the smaller scale. Its mean CRPS is .638, .640 and .637.

## Uneven SEs

Simulated: SEs from .05 to .15, normal effects, programs of 6 relations with 10 or 20 studies, exact commitments that are right or off by .3 or .6. That makes 18 cells with 1,000 programs each (`readings.csv`). Studies 5 to 10 or 5 to 20 are scored.

**Mean skill of a commitment that is off by .6, 10 studies:**

| tau | Log skill: true tau | normal | *t* | CRPS skill: true tau | normal | *t* |
|---|---|---|---|---|---|---|
| .05 | -.127 | -.143 | -.087 | -.0068 | -.0065 | -.0057 |
| .10 | -.108 | -.184 | -.092 | -.0077 | -.0077 | -.0069 |
| .25 | -.101 | -.242 | -.104 | -.0147 | -.0153 | -.0137 |

**Does a *t* change what one reads from a program?** A program has one of three readings: the 95% interval of its mean skill lies above 0, below 0, or holds 0. We compare it with the reading that the true tau gives.

| | Log skill | CRPS skill |
|---|---|---|
| Programs with another reading than with the true tau, mean of 18 cells: normal | .115 | .035 |
| the same: *t* with k - 1 df | .107 | .040 |
| the same: *t* with k df and the smaller scale | .107 | .035 |
| Cells in which the *t* with k - 1 df has fewer, more of them | 11, 7 | 4, 13 |
| by more than two Monte Carlo SEs: fewer, more | 4, 3 | 0, 4 |
| Mean distance from the skill with the true tau: normal | .057 | .0010 |
| the same: *t* with k - 1 df | .028 | .0010 |

So for the CRPS a *t* with k - 1 df does slightly worse. For the log score it brings the number nearer to the right one, but it changes the readings for the better in some cells and for the worse in others.

## Commitments with an SD of their own

First estimates and reviews have an SD, and a theory can state one. Proofs A and B do not cover them.

**Expected skill with 5 earlier studies and equal SEs** (`first.csv` and `stated.csv`, numerical integration). "Stated SD" is a right commitment that states an SD of .6 predictive SDs.

| Commitment | tau / SE | Log skill: true tau | normal | *t* | CRPS skill: true tau | normal | *t* |
|---|---|---|---|---|---|---|---|
| first estimate | 0.5 | -.255 | -.215 | -.231 | -.1798 | -.1709 | -.1739 |
| first estimate | 1 | -.255 | -.182 | -.217 | -.1798 | -.1682 | -.1702 |
| first estimate | 2 | -.255 | -.121 | -.199 | -.1798 | -.1671 | -.1682 |
| stated SD | 0.5 | -.063 | -.051 | -.055 | -.0399 | -.0375 | -.0376 |
| stated SD | 1 | -.063 | -.022 | -.049 | -.0399 | -.0351 | -.0362 |
| stated SD | 2 | -.063 | .076 | -.024 | -.0399 | -.0312 | -.0328 |

A stated SD does not depend on the estimated tau. So it protects the commitment from a tau that is too small, and the running mean has less protection. We calculated 400 cells with a stated SD, for commitments that are right or off by 0 to 1. The normal form made the log skill too high in 365 of them. The log skill had the wrong sign in 63 cells, and the CRPS skill in 3.

**The simulation with uneven SEs for such commitments** (`readings-stated.csv`, 6 cells each). Share of programs with another reading than with the true tau:

| | First estimates: log skill | CRPS skill | Right, stated SD .10: log skill | CRPS skill |
|---|---|---|---|---|
| normal | .242 | .043 | .140 | .035 |
| *t* with k - 1 df | .120 | .044 | .095 | .032 |
| Cells in which the *t* has fewer, more of them | 6, 0 | 3, 3 | 6, 0 | 3, 2 |
| by more than two Monte Carlo SEs: fewer, more | 5, 0 | 2, 2 | 4, 0 | 2, 0 |

So for these commitments a *t* does help the log score. But even then the log skill gives another reading more often than the CRPS skill does without a *t*. That is why we add none and advise to read the CRPS skill.

## The bundled sheet

With `tau = "prequential"`, 244 scored rows have 3 or more earlier estimates (`sheet.csv`; the sheet had 556 rows then, and later versions give other numbers). In these rows tau was never estimated as 0.

| | Commitments inside their 95% interval | Running mean inside | Log skill | CRPS skill |
|---|---|---|---|---|
| normal | .898 | .926 | -.325 | -.0282 |
| *t* with k - 1 df | .943 | .951 | -.370 | -.0281 |

Here the *t* makes the log skill *more* negative. Proof F shows how this can happen. All these commitments are first estimates, and each is one of the earlier estimates. So the normal form makes their log skill too high, and a *t* takes a part of that away. The sheet agrees with this. If tau and the running mean are calculated without the first estimate, the pattern turns around: in the 229 rows with 3 or more other estimates, the log skill is then -.775 with normal forecasts and -.410 with the *t*. As scored, these rows have -.347 and -.382. The right value is unknown. What the table does show: the log skill depends on the form of the forecast, and the CRPS skill hardly does.

## What this adds to `reference-forms`

`reference-forms` says that a *t* makes a wrong commitment look less wrong, above all by the log score. The numbers there are right. But for the log score most of that difference is an exaggeration by the normal form, if tau is not small. In its example (tau .25, 10 studies, off by .6) the log skill is -.238 with normal forecasts and -.100 with the *t*. With the true tau it is -.101 (table under "Uneven SEs"). For the CRPS it is the *t* that moves away from the right value.

## What this does not say

- **Nothing about the default.** With `tau = "relation"` the estimated tau uses all studies, and `reference-forms` shows that a *t* mostly makes it worse.
- **It does not repair the intervals of `tau = "prequential"`.** They stay too narrow in many cases (see `?qtp`, "Relations with few rows").
- **It does not say that the CRPS skill is free of error.** In the simulations .009 to .073 of programs had another reading than with the true tau.
- **Not studied:** effects that are not normal, and wrong commitments with a stated SD when the SEs are uneven. Uneven SEs were only simulated.
- **We did not try k - 2 df here.** [`sim17-distributions`](../sim17-distributions/report/RECORD.md) (rule 8) did, for single forecasts from 9, 19 or 39 earlier studies. With normal effects the log score was better by .001 to .057, and the CRPS was nearly the same. This does not contradict the answer here. Both forecasts can score better, and their difference, the skill, can still move away from the right value. k - 2 df is the usual choice for the prediction interval of a meta-analysis. Partlett and Riley (2017) report that such intervals cover poorly when there is little heterogeneity. As we understand it, their interval is for a true effect and not for a new estimate, so the rule does not carry over.
- An independent check derived proofs A to E again, recomputed the main numbers with code of its own and ran `run.R` again with the same results. It corrected from which tau on the normal form exaggerates, and it added the cells with a stated SD. Proof F, the numbers for first estimates and the second simulation came after that check. They were then repeated with separate code. The formula of proof F held for 5 and 9 earlier estimates (.200 and .074), and the values of `first.csv` for 5 and 9 came back within .002. The second simulation was repeated by running whole programs through `qtp()`, 600 per cell. The shares of other readings, normal and *t*, were .239 and .120 for first estimates by the log skill (here .242 and .120), and .040 and .047 by the CRPS skill (.043 and .044). For commitments with a stated SD they were .145 and .098 (.140 and .095), and .028 and .029 (.035 and .032). The 400 calculated cells with a stated SD were not repeated in this way.

**If someone wants to propose a *t* again,** these rules should be fixed before the run. Judge each score by itself. Compare with the result that the true tau gives. Ask for fewer wrong readings overall and for no cell that is clearly worse, for right and for wrong commitments, for exact ones and for first estimates.

## Files

`run.R` makes every number. It takes two to three minutes with one process and installs nothing. It stops if a formula does not agree with its known special case or with `qtp()`.

```sh
Rscript --vanilla studies/few-earlier-studies/run.R [part ...]
```

| File | Part of `run.R` | Content |
|---|---|---|
| `factor.csv` | `exact` | The factor for the log loss of a wrong commitment |
| `skill.csv` | `exact` | Expected skill with equal SEs: true tau, normal, two *t* |
| `best-t.csv` | `best` | The best *t* for each score |
| `readings.csv` | `readings` | The simulation with uneven SEs |
| `stated.csv`, `first.csv` | `stated` | Expected skill of commitments with a stated SD and of first estimates |
| `readings-stated.csv` | `stated` | The simulation for these commitments |
| `sheet.csv` | `sheet` | The bundled sheet |

## Sources

Partlett, C., & Riley, R. D. (2017). Random effects meta-analysis: Coverage performance of 95% confidence and prediction intervals following REML estimation. *Statistics in Medicine, 36*(2), 301-317. https://doi.org/10.1002/sim.7140 (read through a tool that summarizes the text)

Siegert, S., Ferro, C. A. T., Stephenson, D. B., & Leutbecher, M. (2019). The ensemble-adjusted Ignorance Score for forecasts issued as normal distributions. *Quarterly Journal of the Royal Meteorological Society, 145*(S1), 129-139. https://doi.org/10.1002/qj.3447 (abstract only, of the version arXiv:1410.8249; it describes a related effect: the log score of a normal forecast depends on the number of values from which the forecast was made)
