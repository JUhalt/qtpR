# Could the package print an interval for the typical size of a miss?

These are proofs, calculations and one small simulation. No protocol was fixed beforehand. Commitments of one kind miss by some amount, some too high and some too low. How large is a miss typically? One number for this would be easy to read, and it would need a 95% interval.

Two earlier studies looked at this. [`sim16-new-commitments`](../sim16-new-commitments/report/RECORD.md) found an interval that holds for theories under narrow conditions, and proposed to offer it on request. The decision was left to the maintainer. This note gives the reasons against it. [`stated-sds-together`](../stated-sds-together/README.md) repaired it for estimated variances and did not recommend the result. Below we say when such an interval is right, why it breaks, and how wide it is.

**Answer: no interval is added.**

1. **Its level is exact only if the variance of each later mean is known.** In practice it is estimated from a few sources. Then the plain interval misses far too often, and more relations make it worse. Take 3 sources per relation and a true size of about a third of the SE of a later mean. Then it misses in .44 of cases with 10 relations and in .63 with 20. For smaller misses it is worse still.
2. **A repaired version holds, but it is too wide to help below about 20 relations.** With 10 relations, 10 sources each and a true size of .10, it runs from .05 to .18. With 3 sources each, even 20 relations give only 0 to .17.
3. **It fails when the same sources report several relations.** This is the usual case. In the bundled sheet of 1 January 2027, with 319 scored rows, 44 of 48 scored sources do so (`stated-sds-together` counted 42 of 47 in the sheet of release 1.0.0).
4. **Its upper limit depends on the shape of the misses,** and a few relations cannot show that shape.

**What to use instead:** the table `founder` of `qtp_check()` shows each commitment next to the mean of its later sources, with an interval for each. To compare two programs, `?qtp_aggregate` has a measure of the squared miss. Say how many relations it rests on.

## Terms

- There are **R** relations with one commitment each, and **k** later sources per relation.
- **M** is the mean error of the k sources (source mean minus commitment). **V₀** is its true variance, and **V** is the estimate of V₀ from the spread of the k sources.
- The true misses have the mean β and the SD ω. The **typical size** is m = √(β² + ω²), the root of the mean squared miss.
- The interval holds every value x for which the sum of M²/(x² + V) over the relations lies between the 2.5% and the 97.5% point of a chi-square distribution with R df. Papers on meta-analysis call this a Q-profile interval.

## Proofs

Assumptions, if nothing else is said: normal errors, normal misses, independent relations, and the same variance for all sources of one relation.

**A. With known variances and β = 0 the level is exactly .95.** At the true m each M²/(m² + V₀) is the square of a standard normal value. So the sum has exactly the chi-square distribution ([`sim16`, section 5](../sim16-new-commitments/protocol.md)). For the SD ω alone the same holds with any β, if one takes the deviations from a weighted mean and R - 1 df (proposed by Viechtbauer 2007).

**B. With estimated variances it misses too often, and more relations make it worse.**

1. Let β = 0. Each term M²/(m² + V) now has a random V below the line. By proof A of `stated-sds-together` it tends to be larger than the square of a standard normal value. Its mean is above 1, and this also holds with a mean error.
2. So the sum passes the upper chi-square point too often. Then the lower limit of the interval lies above the true m.
3. With many relations the sum grows like R times a number above 1. The chi-square point grows like R plus about 2.8√R. So in the end the interval nearly always misses.

**C. Only a ratio keeps an exact interval, as far as we know.** Let V₀ and k be the same in all relations, and β = 0. Divide the mean of M² by the mean of V, and the result by 1 + m²/V₀. This has an F distribution with R and R(k - 1) df. This gives an exact interval for m²/V₀, the size of a miss relative to the noise. To get m itself one has to multiply by V₀, which is unknown.

**D. Even without any noise the interval is wide.** If every miss were seen exactly, the limits would be the observed root mean squared miss times √(R / chi-square point). No better method removes this, because R misses say only so much about their SD. `sim16` (section 6) shows that the shortest interval of this form is hardly shorter.

**E. With shared sources the interval shrinks around a wrong value.** Suppose that every source reports all relations, and its errors in two relations correlate c.

1. Then all M contain the same part √(cV₀) z, where z is *one* standard normal draw for the whole program.
2. With many relations and β = 0 the mean of M² tends to m² + cV₀z² + (1 - c)V₀, and not to m² + V₀.
3. So with more relations the interval gets narrower, but around m² + cV₀(z² - 1). That value is wrong, by an amount that chance decides. With known variances the share of misses tends to 1.

The SD ω alone can be saved here. The deviations of the M from their mean lose the shared part, and their sum of squares divided by ω² + (1 - c)V₀ has a chi-square distribution with R - 1 df. But this needs the same sources in all relations, and one has to know (1 - c)V₀. V does not estimate it, because V estimates V₀. In the bundled sheet the sources overlap only in part.

## How often it misses

**Independent relations, equal variances** (`level.csv`, numerical integration). Largest share of intervals that miss, over m²/V₀ from .1 to 10 and a mean error of none, half or all of m². It should be .05.

| Relations | Sources | Plain interval | One variance for all relations (mean of V) | Repaired interval |
|---|---|---|---|---|
| 5 | 3 | .301 | .111 | .025 |
| 5 | 5 | .172 | .080 | .027 |
| 5 | 10 | .097 | .063 | .039 |
| 5 | 20 | .070 | .056 | .045 |
| 10 | 3 | .436 | .105 | .025 |
| 10 | 5 | .234 | .077 | .025 |
| 10 | 10 | .115 | .062 | .034 |
| 10 | 20 | .075 | .056 | .042 |
| 20 | 3 | .628 | .102 | .024 |
| 20 | 5 | .334 | .076 | .025 |
| 20 | 10 | .142 | .061 | .028 |
| 20 | 20 | .082 | .055 | .038 |

The repaired interval is that of `stated-sds-together`. For the lower limit it turns each term from a squared *t* value into a squared normal value before it adds them.

**Shared sources, known variances** (`shared-known.csv`, exact calculation; 3 sources, SE and tau of .10 each):

| Correlation c | True size | 5 relations | 10 | 20 | 50 | 200 | 1000 |
|---|---|---|---|---|---|---|---|
| 0 | .05 or .10 | .050 | .050 | .050 | .050 | .050 | .050 |
| .5 | .05 | .082 | .124 | .196 | .371 | .718 | .882 |
| .5 | .10 | .061 | .076 | .105 | .173 | .405 | .772 |
| .9 | .05 | .152 | .287 | .491 | .701 | .854 | .935 |
| .9 | .10 | .082 | .122 | .193 | .366 | .714 | .881 |

**The repaired interval when a condition fails** (`programs.csv`, simulated with 5,000 programs per cell). Largest share that misses, over 3 or 10 sources and a true size of .05 or .10:

| Condition | 5 relations | 10 | 20 |
|---|---|---|---|
| all conditions hold | .026 | .030 | .027 |
| the SD of a source differs between relations, by up to 7.4 times | .030 | .027 | .026 |
| shared sources, c = .5 | .040 | .054 | .072 |
| shared sources, c = .9 | .092 | .183 | .294 |
| shared sources, c = .5, and a mean error | .067 | .117 | .228 |
| shared sources, c = .9, and a mean error | .138 | .278 | .432 |
| one commitment in five has misses with an SD eight times as large | .222 | .276 | .250 |

## How wide it is

**Without noise in the later studies** (`width-no-noise.csv`, proof D). Multiply the observed root mean squared miss by these numbers:

| Relations | Lower limit | Upper limit | Upper / lower |
|---|---|---|---|
| 5 | 0.62 | 2.45 | 3.9 |
| 10 | 0.70 | 1.75 | 2.5 |
| 20 | 0.77 | 1.44 | 1.9 |
| 35 | 0.81 | 1.30 | 1.6 |

**With noise** (`width.csv`, simulated; SE and tau of .10 each, independent sources). Median limits of the repaired interval:

| True size | Relations | 3 sources per relation | 10 sources per relation |
|---|---|---|---|
| .10 | 5 | 0 to .28 | .03 to .25 |
| .10 | 10 | 0 to .20 | .05 to .18 |
| .10 | 20 | 0 to .17 | .06 to .15 |
| .05 | 5 | 0 to .20 | 0 to .15 |
| .05 | 10 | 0 to .14 | 0 to .10 |
| .05 | 20 | 0 to .11 | .01 to .09 |

With 10 relations the interval cannot tell a small miss from a large one. That sheet has 17 relations with 3 or more later sources (`sheet.csv`).

## An interval for these commitments only

One could ask less: how large were the misses of *these* commitments, and not of their kind? Then the shape of the misses does not matter. If V₀ and k are the same in all relations, the mean of M² divided by the mean of V has a noncentral F distribution. That gives an exact interval for the size relative to V₀. For the size itself one has to put the mean of V in the place of V₀. So this interval is only approximate. If all conditions hold, it misses in at most about .05 of cases, and less often when the misses are large. We do not add it either (`programs.csv`, largest share that misses):

| Condition | 5 relations | 10 | 20 |
|---|---|---|---|
| all conditions hold | .039 | .036 | .038 |
| one commitment in five has much larger misses | .039 | .042 | .033 |
| the SD of a source differs between relations | .078 | .086 | .096 |
| shared sources, c = .5 | .061 | .117 | .198 |
| shared sources, c = .9 | .147 | .283 | .439 |
| shared sources, c = .9, and a mean error | .205 | .390 | .553 |

## What this does not say

- **It does not say that the size of a miss is unknown.** The best single value is still the mean of M² - V (`stated-sds-together`, proof E). What is missing is an interval that one can trust with the data that people have.
- **It does not contradict `sim16`.** There the interval held for theories with normal errors from 20 relations on, if every source reports one relation and the median relation has 10 or more estimates. The bundled sheet is far from that.
- **Sources that overlap in part were not examined.** We calculated and simulated no overlap and full overlap only.
- **"At most" means over the cells that we calculated.** For the repaired interval with a mean error there is no proof.
- **A correction of the df was not tried** for relations with unequal variances.
- Jackson and Bowden (2016) say the same about such intervals for the between-study variance: they are exact if the variances within the studies are known, approximate in practice, and usually very wide.
- An independent check derived the proofs again, recomputed the main numbers with code of its own and ran `run.R` again with the same results. It corrected what is said about the miss rates of the plain interval, about the interval for these commitments only, and about the SD with shared sources.

## Files

`run.R` makes every number. It takes one to two minutes with one process and installs nothing. It stops if a formula does not agree with its known special case.

```sh
Rscript --vanilla studies/size-of-a-miss/run.R [part ...]
```

| File | Part of `run.R` | Content |
|---|---|---|
| `level.csv` | `level` | Three intervals, independent relations |
| `width-no-noise.csv`, `width.csv` | `width` | How wide the interval is |
| `shared-known.csv` | `shared` | Shared sources, known variances |
| `programs.csv` | `programs` | Shared sources, unequal variances, other shapes |
| `sheet.csv` | `sheet` | Counts from the bundled sheet (556 rows then; later versions give other counts) |

## Sources

Jackson, D., & Bowden, J. (2016). Confidence intervals for the between-study variance in random-effects meta-analysis using generalised heterogeneity statistics: Should we use unequal tails? *BMC Medical Research Methodology, 16*, 118. https://doi.org/10.1186/s12874-016-0219-y (read through a tool that summarizes the text)

Viechtbauer, W. (2007). Confidence intervals for the amount of heterogeneity in meta-analysis. *Statistics in Medicine, 26*(1), 37-52. https://doi.org/10.1002/sim.2514 (abstract only)
