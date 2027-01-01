# Should the running reference use t quantiles, or weights by sample size for raw correlations?

These are proofs, calculations and small simulations. No protocol was fixed beforehand. They answer open points of [issue 69](https://github.com/JUhalt/qtpR/issues/69). An independent check derived the results again with code of its own, and corrected some (see below).

**Answer: neither, for now. No score, argument or default changes.**

1. **t quantiles mostly make the default worse.** With `tau = "relation"` and normal effects the normal intervals are about right, or a little too wide. A t widens them further. It lowered the mean log score in 39 of 51 cells and raised it in 8.
2. **With `tau = "prequential"` a t helps in most cases and not in all.** It helps when tau is clearly larger than the SEs and makes things worse when tau is small, and nobody knows that beforehand. It also changes the skill of a wrong commitment. An option would need a study of its own, with rules fixed beforehand.
3. **Weights by sample size repair most of the reference for raw correlations, but not the comparison of two commitments.** Fisher z repairs most of both and needs no new argument.
4. **Raw correlations also disturb other parts of the package:** `pet`, `qtp_hq()`, tied first estimates, `qtp_overlap()` and the estimate of tau. The help pages now say so. The message of `pet` warns. No cut-off or status changed.

## 1. t quantiles

**Setting.** A new estimate y is forecast from k earlier ones. z is its standardized error against the running reference. The package takes the estimated tau as known and calls y inside the 95% interval if |z| < 1.96.

**A. With `"prequential"` and equal SEs, z has a t distribution with k - 1 df, as long as tau is never estimated as 0** (proved). Then s² + τ² is estimated by the sample variance S² of the k earlier estimates. The forecast variance is S²(1 + 1/k), and (y - mean) / (S √(1 + 1/k)) is the textbook t. This is exact only in the limit of a large tau. When S² < s², tau is set to 0 and the forecast uses s². These cases need the integration below.

**B. With `"relation"` and equal SEs, z² of the last of n studies is at most n - 1** (proved). Here tau uses all n estimates, the new one included. Let u be the distance of the last estimate from the mean of the others, divided by √(1 + 1/(n - 1)), and V the sum of squared deviations of the others from their mean. Then (n - 1)S² = u² + V. With a tau above 0, z² = u² / S² = (n - 1) u² / (u² + V). With a tau of 0 the forecast uses s², which is then larger than S², so z² is smaller still. So z² has an upper limit, which a squared t has not. With 4 studies it cannot pass 3, and the 95% interval holds every result.

**Coverage of the 95% interval, equal SEs, by numerical integration** (`t-exact.csv`). "Studies" are the earlier studies in the first half of the table and all studies in the second. The t has one df less than that.

| Tau from | tau / SE | Studies | Normal | t | Normal, tau estimated above 0 | Normal, tau estimated as 0 |
|---|---|---|---|---|---|---|
| earlier studies | 0.5 | 5 | .947 | .992 | .970 | .920 |
| earlier studies | 0.5 | 10 | .947 | .973 | .964 | .920 |
| earlier studies | 0.5 | 20 | .947 | .961 | .958 | .920 |
| earlier studies | 1 | 5 | .916 | .980 | .945 | .834 |
| earlier studies | 1 | 10 | .927 | .958 | .941 | .834 |
| earlier studies | 1 | 20 | .936 | .951 | .940 | .834 |
| earlier studies | 2 | 5 | .886 | .958 | .903 | .619 |
| earlier studies | 2 | 10 | .919 | .950 | .920 | .619 |
| earlier studies | 2 | 20 | .935 | .950 | .935 | .619 |
| all studies | 0.5 | 5 | .998 | 1.000 |  |  |
| all studies | 0.5 | 10 | .970 | .992 |  |  |
| all studies | 0.5 | 20 | .959 | .972 |  |  |
| all studies | 1 | 5 | .998 | 1.000 |  |  |
| all studies | 1 | 10 | .962 | .989 |  |  |
| all studies | 1 | 20 | .954 | .968 |  |  |
| all studies | 2 | 5 | .997 | 1.000 |  |  |
| all studies | 2 | 10 | .960 | .988 |  |  |
| all studies | 2 | 20 | .953 | .968 |  |  |

**Uneven SEs (.05 to .15) and effects that are not normal, simulated** (`t-uneven.csv`). There are 51 cells: eight shapes of the true effects, tau .05 to .25, 10 to 40 studies. Scored are studies 5 to n. The t has k - 1 df.

| | `"relation"` | `"prequential"` |
|---|---|---|
| Coverage of the normal intervals | .924 to .968 | .884 to .944 |
| Coverage of the t intervals | .938 to .997 | .924 to .982 |
| Cells in which the t lowers the mean log score of the reference | 39 | 3 |
| Cells in which it raises it | 8 | 48 |
| Largest loss, largest gain per result | -.051, .017 | -.022, .553 |

- The 8 cells in which a t helps the default have heavy tails, strong skew or a distant group of studies, and 20 or 40 studies. The default falls below .94 only with a distant group and a tau of .25.
- The 3 cells in which it harms `"prequential"` are all cells with tau = .05. There the normal intervals hold .940 to .944 and the t intervals .963 to .982.
- With k - 2 df both are wider still: the t then harms the default in 43 cells.

**Where the intervals of `"prequential"` fail** (`tau-zero.csv`, through `qtp()`, 10 studies per relation, 4 to 9 earlier ones). When tau is .25 and the earlier studies estimate it as 0, the normal intervals hold .54 of the results, against .89 elsewhere. This is rare (.025 of the results). With tau .10 it happens in .20 of them, and the intervals hold .82 against .94. A t with k - 1 df holds .69 and .93 there.

**What a t would do to the skill** (`readings.csv`). Both forecasts would get it, commitment and reference.

| Mean skill per result, `"prequential"`, 10 studies, tau .25 | Normal | t |
|---|---|---|
| Right commitment, log score | .066 | .076 |
| Right commitment, CRPS | .0126 | .0126 |
| Commitment off by .6 predictive SDs, log score | -.238 | -.100 |
| Commitment off by .6 predictive SDs, CRPS | -.0151 | -.0135 |

So a t makes a wrong commitment look less wrong, above all by the log score. In programs of 6 relations the 95% interval of the log skill then gives another reading (above 0, below 0 or neither) in .05 to .17 of programs, and that of the CRPS skill in .01 to .05. No program went from above 0 to below 0 or back. So the choice would change results, and it needs a study with rules fixed beforehand.

## 2. Raw correlations

**C. Why the reference is too high.** The package expects the SE of a correlation r as (1 - r²)/√(N - 1). A sample that overestimates the correlation gets a smaller SE and more weight. With tau = 0 and many studies of N people, the weight is proportional to (1 - r²)⁻². Its relative slope in r is 4ρ/(1 - ρ²), and the variance of r is about (1 - ρ²)²/N. So the weighted mean is too high by about 4ρ(1 - ρ²)/N. The correlation itself is too low by about ρ(1 - ρ²)/(2N). Together this is **3.5 ρ(1 - ρ²)/N**. It is a first approximation: it is good from 50 people on if tau is small, and too large for 20 people or a large tau (.018 against .011 with 50 people, a mean of .30 and tau .25). More studies do not repair the error.

Calculated with the exact distribution of r (`raw-r.csv`), many studies:

| True mean | tau (Fisher z) | N | Reference too high by | Formula | tau estimated from raw r, if the true tau is 0 |
|---|---|---|---|---|---|
| .10 | 0 | 20 | .012 | .017 | .140 |
| .30 | 0 | 20 | .036 | .048 | .118 |
| .30 | 0 | 50 | .018 | .019 | .044 |
| .30 | .10 | 50 | .016 | .019 | |
| .30 | 0 | 200 | .005 | .005 | .011 |
| .50 | 0 | 50 | .025 | .026 | .032 |
| .50 | .10 | 200 | .006 | .007 | |

If the true tau is 0, Fisher z gives an estimated tau of 0 in these calculations.

**D. What helps?** Programs of 6 relations with 20 studies each, 18 cells (`raw-programs.csv`). Two commitments are equally wrong, one too high and one too low. A fair test favors each in .025 of programs by chance. "Exactly normal" is the same test with errors that are normal.

| The correlations are entered as | Reference off by at most | The test of the log score favors the higher commitment in | CRPS: at most |
|---|---|---|---|
| raw r | .031 | .09 to .85 of programs | .33 |
| raw r, reference weighted by N | .004 | the same | the same |
| Fisher z | .008 | .04 to .08 | .07 |
| exactly normal | .001 | .03 to .04 | .03 |

- Weights by N repair the reference. They closed .87 of the gap in the log skill of a right commitment between raw r and Fisher z (median of 18 cells; .17 to .81 in the six cells with 20 to 100 people). But the two commitments are compared with each other and not with the reference, so nothing changes there.
- Fisher z removes most of both errors, not all.
- **Literature.** Stanley, Doucouliagos and Havranek (2025) also find that Fisher z beats raw correlations. For the pooled mean they find weights by sample size less biased than Fisher z, with small differences in typical conditions. Our cells agree (.004 against .008 above). But this package also compares commitments, and there the weights do nothing. So we stay with the advice to use Fisher z.
- **An SE from N and the mean correlation** of the relation would also repair most of this. We do not recommend it: the check `implied_n` then reports wrong SEs, in 25 of 25 simulated sheets against 0 of 25 with the usual SE (`other.csv`).

**E. Other places** (`raw-r.csv`, `other.csv`):

- **Tied first estimates** (`qtp_founders()`, `ties = "pool"`). Two estimates with a mean of .30 and tau .25 give a commitment that is .03 too high. Large samples do not repair this (.028 with 1000 people), because these weights leave out tau. The same holds for the weights of `qtp_overlap()`: with many studies of 50 people and a mean of .30 its mean is .033 too high with tau .10, and .097 with tau .25.
- **HQ.** For a right commitment of .30 and tau = 0 the mean log likelihood ratio is 3.22 with 50 people per sample. The exact one is 2.36, so it is 37% too large. With 200 people it is 20% (11.3 against 9.4).
- **The Q test** of 20 samples without heterogeneity (r = .30) finds some in .28, .12 and .08 of cases with 20, 50 and 100 people. With Fisher z it is .05.

## 3. The check `pet`

`pet` regresses the estimates on their SEs. It tests the slope, as a test of funnel asymmetry does. Papers often use the name PET for the test of the intercept, which asks whether an effect is left. That is another question. Stanley and others (2025) report that it mostly keeps its level with raw correlations. If the SE is computed from the estimate, the two are related without any selection.

Share of relations with p < .05, no selection (`pet.csv`; tau .10 for r and Fisher z, .20 for g):

| | People per study | 10 studies | 20 | 40 |
|---|---|---|---|---|
| Raw r, .30 | 100 | 1.00 | 1.00 | 1.00 |
| Raw r, .30 | 20 to 100 | .20 | .45 | .79 |
| Raw r, .30 | 40 to 400 | .09 | .15 | .27 |
| Raw r, .50 | 100 | 1.00 | 1.00 | 1.00 |
| Raw r, .50 | 20 to 100 | .45 | .86 | .99 |
| Raw r, .50 | 40 to 400 | .15 | .31 | .63 |
| Fisher z, .30 | 20 to 100 | .05 | .05 | .06 |
| Fisher z, .30 | 40 to 400 | .05 | .05 | .05 |
| *g*, .50 | 100 | .99 | 1.00 | 1.00 |
| *g*, .50 | 20 to 100 | .06 | .06 | .08 |
| *g*, .50 | 40 to 400 | .06 | .06 | .06 |

With equal sample sizes and Fisher z all SEs are equal, and the check does not run.

**In the layout of the bundled sheet** (`pet-sheet.csv`), whose rows are meta-analyses of very different size, the effect is smaller. Raw correlations gave a finding in .05 to .15 of cases per relation, Fisher z in .04 to .06. At least one finding in the ten relations came in .58 of programs, against .40 (if the relations are independent). The bundled sheet has no `metric` column. The package reads it as correlations, because all values lie between -1 and 1.

**Decision.** The check stays a note, with the same cut-off. Its message now warns when the estimates are raw correlations or are read as such. A slope can also come out too weak: selection makes small studies look large, and the SE of a raw correlation works against that.

## What the independent check changed

- The first draft advised to judge a single result of `"prequential"` by a t with k - 1 df. That is right only where tau is clearly larger than the SEs. With tau .05 the t made coverage worse in all three cells. The advice was dropped.
- The first draft said that a t leaves the CRPS skill as it is. That holds for a right commitment and not for a wrong one (table in part 1).
- The first draft said that weights by N do not help the scores. They close most of the gap for a right commitment against the reference.
- The first draft recommended the SE from N and the mean correlation. It did not know that `implied_n` objects.
- The first draft did not look at rows that are meta-analyses. There the problem of `pet` is smaller.

## Limits

- A and B are for equal SEs and normal effects. The other cases are simulated, with SEs from .05 to .15 and 10 to 40 studies.
- All studies of a cell in C have the same N and normal effects on the scale of Fisher z.
- The sheet in part 3 was simulated with the bundled sizes and the mean and tau that the data give. Its relations share sources, which the simulation leaves out.
- The bundled data hold raw correlations. Their scores were not computed again with Fisher z here.

## Files

`run.R` makes every number. It takes about ten minutes with one process and installs nothing. It stops if a formula does not agree with its known special case.

```sh
Rscript --vanilla studies/reference-forms/run.R [part ...]
```

| File | Part of `run.R` | Content |
|---|---|---|
| `t-exact.csv` | `exact` | Coverage with equal SEs |
| `t-uneven.csv` | `uneven` | 51 cells with uneven SEs, both settings of tau, normal and two t |
| `tau-zero.csv` | `zero` | The same through `qtp()`, split by an estimated tau of 0 |
| `readings.csv` | `readings` | Skill of a right and a wrong commitment |
| `raw-r.csv` | `raw` | Exact calculation for raw correlations |
| `raw-programs.csv` | `programs` | Two wrong commitments, five ways to enter the data |
| `pet.csv`, `pet-sheet.csv` | `pet` | The check `pet` without selection |
| `other.csv` | `other` | The Q test, tied estimates and `implied_n` |

## Sources

Jordan, A., Krueger, F., & Lerch, S. (2019). Evaluating probabilistic forecasts with scoringRules. *Journal of Statistical Software, 90*(12), 1-37. https://doi.org/10.18637/jss.v090.i12 (the CRPS of a t distribution)

Stanley, T. D., Doucouliagos, H., & Havranek, T. (2025). Reducing the biases of the conventional meta-analysis of correlations. *Research Synthesis Methods, 16*(1), 42-59. https://doi.org/10.1017/rsm.2024.5
