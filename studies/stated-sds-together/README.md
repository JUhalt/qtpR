# Several commitments at once: are their stated SDs right, are they too high, and which of two programs is more accurate?

These are proofs, calculations and small simulations. No protocol was fixed beforehand. They answer open points of [issue 69](https://github.com/JUhalt/qtpR/issues/69). An independent check derived the results again with code of its own, and corrected some (see below).

**Answer: no new check, function or argument.** What the package prints, and two short pieces of code in the help pages, answer what can be answered.

1. **Are the stated SDs right?** The Holm-corrected p-values of the check `commitment_off` show that a commitment misses by more than its SD allows. They are valid when relations share sources. Joint tests that add up the misses are not. They find more if all stated SDs are wrong.
2. **Nothing in the package finds reliably that a stated SD is too wide.** The test that could do it needs independent relations and normal errors. We do not recommend it. Read the mean z² instead (`mean_z2` of `qtp_aggregate()`): with many relations, a value well below 1 is a hint ([`stated-uncertainty`](../stated-uncertainty/README.md) says how many).
3. **Are commitments of one kind too high or too low on average?** A t interval of one error per relation answers this, in one line. It needs commitments that were set independently, normal errors, and sources that report one relation each.
4. **Which of two programs is more accurate?** If they were tested on different studies, compare the squared error of each later mean minus its squared SE. It needs many later sources per relation in both programs.

## Terms

One relation has k later sources, and each source has one mean. M is the mean of their errors (source mean minus commitment). V is the squared SE of M, estimated from the spread of the k means. u is the stated SD of the commitment. The check `commitment_off` takes

T² = M² / (u² + V),  p = 2 P(t with k - 1 df < -T).

For R relations three tests are compared, each at .05:

- **Holm:** the smallest p, multiplied by R. This is in the package.
- **Sum, misses too large:** the p-values turned into squared normal values and added. Are the misses of all relations together larger than stated?
- **Sum, misses too small:** the sum of T². Are they smaller than stated?

## 1. Proofs

Assumptions: independent sources, normal errors, and the same variance for all sources of one relation. The commitment states the right SD.

**A. T² lies between two known distributions.** Let ρ be the share of the later mean in the variance, ρ = Var(M later) / (u² + Var(M later)). Then T² = Z² / (1 - ρ + ρS), with Z standard normal and S an independent chi-square variable with k - 1 df, divided by k - 1. Given S, P(T² ≤ q) = G(1 - ρ + ρS) with G(x) = P(Z² ≤ qx). G is concave, because its derivative √(q/x) φ(√(qx)) falls in x. The mean of S is 1. So by Jensen's inequality this probability falls when ρ grows. At ρ = 0 (no noise in the later mean) T² has a chi-square distribution with 1 df. At ρ = 1 (an exact commitment) it has an F distribution with 1 and k - 1 df. For every other ρ it lies between them.

**B. Both sums keep their level, if the relations are independent.** By A the p-value of each relation is valid. So its squared normal value is stochastically at most a chi-square variable with 1 df, and the sum at most one with R df. T² itself is stochastically at least chi-square with 1 df, so the sum of T² falls below the lower point of chi-square(R) in at most .05 of cases.

**C. A chi-square test of the pooled errors does not keep its level.** It compares the sum of T² with the *upper* point of chi-square(R). That is right only for ρ = 0. By A every ρ above 0 gives too many findings.

**D. Holm needs no independence between relations.** It needs only valid single p-values at levels of .05 and below. For exact commitments these are valid for any variances of the sources (Bakirov & Szekely 2005). For a stated SD and unequal variances there is no proof. `sim18-direct-test` simulated this case: at most .047.

**E. M² - V estimates the squared miss without bias.** Let b be the difference between the mean of the true effects and the commitment. Then E(M²) = b² + Var(M), and for independent sources E(V) = Var(M), whatever the variances and the distributions are. So E(M² - V) = b². This needs sources with the same mean, and estimates without bias.

**F. The CRPS minus its expected value rewards SDs that are too wide.** A forecast with predictive SD P expects a CRPS of P/√π. If the commitment is right and the real predictive SD is σ, the mean CRPS minus this value is √(2(σ² + P²)/π) - 2P/√π. It is 0 at P = σ and falls when P grows.

## 2. Stated SDs

**If all stated SDs are right** (`level.csv`, `chi-square.csv`). Findings at .05 in the worst case over the share ρ and 2 to 35 relations, by numerical integration:

| k | Holm | Sum, too large | Sum, too small | Chi-square test, SE taken as known |
|---|---|---|---|---|
| 3 | .049 | .050 | .050 | .96 |
| 5 | .049 | .050 | .050 | .70 |
| 10 | .049 | .050 | .050 | .31 |
| 20 | .049 | .050 | .050 | .15 |
| 40 | .049 | .050 | .050 | .09 |

The last column is the test that the README of the development version recommended before this study. With a random-effects mean it is no better: in a simulation with 12 relations, u = .03, tau .15 and one precise source among imprecise ones it rejected right SDs in .84 of programs with 3 sources and in .10 to .12 with 20, with the Paule-Mandel tau and with the DerSimonian-Laird tau.

**If all stated SDs are wrong** (`power.csv`). Calculated for SE = tau = .10 and a stated SD of .10:

| Relations, k | Real SD twice the stated one: Holm | Sum, too large | Real SD half the stated one: sum, too small |
|---|---|---|---|
| 6, 10 | .366 | .551 | .370 |
| 6, 20 | .559 | .686 | .474 |
| 12, 10 | .407 | .776 | .690 |
| 12, 20 | .686 | .888 | .827 |

**If one commitment of six is off** (`one-off.csv`), the sum finds *more* than Holm with 10 sources and a miss of exactly 3 stated SDs (.116 against .076). Holm finds more with 20 sources (.402 against .279) and from 4 SDs on (.752 against .361 with 10 sources).

**Why the sums are not in the package.** They need relations that do not share sources (`shared.csv`). In the TPB sheet 42 of 47 scored sources report two or more relations. Right SDs, 12 relations, worst case over the settings:

| Correlation of the errors of one source | Holm | Sum, too large | Sum, too small |
|---|---|---|---|
| 0 | .025 | .029 | .051 |
| .5 | .022 | .088 | .107 |
| .9 | .018 | .144 | .330 |

They also need normal errors (`not-normal.csv`). If the SD is right on average but the misses have long tails, or one commitment in five misses much more than the others, the test for misses that are too small rejects in up to .33 of programs. Holm also finds something in such programs, and rightly so: some of their commitments miss by far more than .10.

**Limits of Holm.** With true effects that lie far to one side in a tenth of the studies, and a small stated SD (.03), it rejected right SDs in up to .190 of programs, with skewness 2 in up to .105.

**An SD that is too wide.** Twelve commitments stated an SD of .60 and missed by about .01 (`package.csv`). `commitment_off` and `coverage_wide` both pass. The smallest Holm-corrected p is 1. The mean z² is .024.

**The bundled reviews** (`package.csv`): the smallest Holm-corrected p is .0003 in the intention-behavior example (8 reviews) and .018 for integrated threat (4 reviews).

## 3. The mean error of commitments of one kind

```r
f <- qtp_check(fit)$founder
t.test(f$delta - f$source_mean)   # one row per relation
```

Above 0: the commitments are too high on average. Each relation gives one error, and the commitment is the unit. So the interval is about other commitments of the same kind, and not only about the scored ones.

- **Normal errors with different variances** (`mean-error.csv`): it missed in at most .051 of cases with 2 to 35 relations.
- **In [`sim16-new-commitments`](../sim16-new-commitments/report/RECORD.md)** it missed in at most .057 with normal errors and sources that report one relation each, from 5 relations on. It fails when sources report several relations (up to .74), and when a few commitments are far off to one side (up to .18).
- **It is wide.** In the same study its width was .15 to .69 with 5 relations and .04 to .21 with 35.
- An average near 0 does not show that the single commitments are close. Some can be too high and others too low.

**The typical size of the misses** is a harder question, and we found no interval to recommend (`typical-size.csv`). One that inverts the two sums of part 2 missed in at most .029 of cases when the misses have the same size in all relations and no source is shared. With shared sources it missed in up to .194. When half of the commitments are exact and the others are not, it missed in up to .106, and when one in five misses much more, in up to .207.

## 4. Two programs on different studies

```r
f <- qtp_check(fit)$founder
se <- (f$source_hi - f$source_lo) / (2 * qt(.975, f$sources - 1))   # level = .95
mean((f$delta - f$source_mean)^2 - se^2, na.rm = TRUE)
```

Lower is better. The unit is a squared effect. By E each term estimates the squared miss of its commitment without bias, so a field with noisy or few studies is not punished. A value below 0 means that no miss shows.

**How often is the right program first?** Each program has 6 relations. One is right, the other is off by .05 in every relation (`programs.csv`). Four pairs:

- **A.** Right: SE .12, tau .15. Wrong: SE .05, tau .05.
- **B.** Both: SE .10, tau .10.
- **C.** Both: SE from .03 to .30, tau .10.
- **D.** Right: SE .05, tau .05. Wrong: SE .12, tau .15.

"Few" means 3, 10 or 20 later studies per relation, and each cell gives these three results. A program without few studies has 40.

| Pair | Few studies in | Mean absolute pooled error | Squared error minus SE² | CRPS | CRPS minus expected |
|---|---|---|---|---|---|
| A | the right program | .07, .56, .90 | .65, .87, .96 | .00, .00, .00 | .77, .97, 1.00 |
| A | both | .13, .56, .89 | .64, .86, .96 | .00, .00, .00 | .73, .96, 1.00 |
| B | the right program | .26, .85, .98 | .72, .94, .99 | .71, .76, .79 | .78, .92, .98 |
| B | both | .66, .86, .97 | .63, .85, .96 | .61, .68, .75 | .65, .83, .95 |
| C | the right program | .24, .85, .98 | .65, .88, .95 | .37, .63, .71 | .59, .68, .75 |
| C | both | .63, .86, .97 | .57, .76, .91 | .57, .65, .71 | .59, .66, .74 |
| D | the wrong program | 1.00, 1.00, 1.00 | .56, .76, .91 | 1.00, 1.00, 1.00 | .58, .83, .93 |
| D | both | .99, 1.00, 1.00 | .58, .76, .91 | 1.00, 1.00, 1.00 | .62, .82, .93 |

- **The squared error minus SE² needs many later studies.** It was right in .56 to .72 of pairs with 3 later studies, in .62 to .83 with 5, in .76 to .94 with 10 and in .91 to .99 with 20.
- **The mean absolute error is safe only if the later means are equally precise in both programs.** It contains their noise. In pair A with 3 studies it puts the wrong program first in most pairs, whether that one has 40 studies or 3 as well. Where the precision is equal (B and C, both) it does a little better than the squared error minus SE².
- **The plain CRPS mostly ranks the fields.** In pair A the wrong program nearly always comes first, because its studies are more precise.
- **The CRPS minus its expected value** did better in A and D and, with 10 or more later studies, worse in B and C. The predictive SDs are honest here. SDs that are too wide get a reward, by F (`crps-minus-expected.csv`). Take a right SE and tau of .10 each and a program that is off by .10. Its value is .0195 with the right SDs, .0005 if it states an SD of .10, and -.0368 with a stated SD of .20. A program that is right has 0. The same happens with exact commitments when tau is supplied too large (.20 instead of .10: -.0263 for the wrong program) or when the SEs are too large (a quarter too large: -.0102 for a right one).
- In [`sim14-simple-methods`](../sim14-simple-methods/report/RECORD.md) the squared error minus SE² (there with the random-effects mean) ranked the programs right in .993 of pairs on average and in .935 in the worst pair. The absolute pooled error had .997 and .961. That design had 10 or 40 later studies per relation.

**Why the mean of the sources and not the random-effects mean (`dev`)?** With equal SEs both rank nearly alike from 10 studies on. With SEs from .03 to .30 the random-effects mean is better (.93 against .88 with 10 studies). But it is pulled when the SEs are computed from the estimates (`own-se.csv`): for r = .40 and 30 people per study it is .024 too high, and the mean of the sources .012 too low. For d = .80 it is .024 too low, and the mean of the sources is right. And only for the mean of the sources does E hold for any variances.

**Before you compare:**

- `founder` leaves out relations with fewer than 3 later estimates, without a message. In the TPB sheet, with the first estimates as commitments, 15 of 35 scored relations are left. Report both numbers.
- A relation with several commitments has several rows and counts several times.
- The sources have to be independent within a relation. Meta-analyses that share studies are not.
- The measure ignores the stated SDs. A program that states honest uncertainty gets no credit for it.

## What the independent check changed

- The first draft recommended the mean absolute pooled error for comparing programs, on the ground of `sim14-simple-methods`. That study had at least 10 later studies per relation. With fewer the measure can point to the wrong program more often than not (table above). The check proposed the squared error minus SE². A second look added the pairs in which both programs have few studies.
- The first draft said that the CRPS minus its expected value is safe for exact commitments. It is not: tau and the SEs count as well.
- The first draft had a recipe for stated SDs that are too wide. It was dropped, because the same sources usually report several relations, and because errors that are not normal set it off.
- The first draft said that the sum finds less than Holm when one commitment is far off. That holds from about 4 stated SDs on, or with 20 sources.

## Limits

- Proof B covers equal variances within a relation. With unequal ones (`shared.csv`, correlation 0) the sums were at most .051 in our simulation, which is .05 within its error. We searched no further.
- The programs in part 4 are examples with 6 relations and errors of one size. How many later studies you need depends on the difference that you want to see.
- All simulations use normal estimates with known SEs, except `not-normal.csv` and `own-se.csv`.

## Files

`run.R` makes every number. It takes about ten minutes with one process and installs nothing. It stops if a formula does not agree with its known special case, or if the code of parts 3 and 4 does not agree with a calculation from the rows.

```sh
Rscript --vanilla studies/stated-sds-together/run.R [part ...]
```

| File | Part of `run.R` | Content |
|---|---|---|
| `level.csv`, `power.csv`, `one-off.csv` | `exact` | Numerical integration for the three tests |
| `shared.csv` | `shared` | Sources that report all relations |
| `not-normal.csv` | `shape` | Errors and effects that are not normal |
| `chi-square.csv` | `chi` | The chi-square test with a random-effects mean |
| `mean-error.csv` | `mean` | The t interval of the mean error |
| `typical-size.csv` | `size` | The interval for the typical size |
| `programs.csv`, `own-se.csv`, `crps-minus-expected.csv` | `programs` | Comparing two programs |
| `package.csv` | `package` | The bundled data and a sheet made by hand |

## Sources

Bakirov, N. K., & Szekely, G. J. (2005). Student's t-test for Gaussian scale mixtures. *Zapiski Nauchnykh Seminarov POMI, 328*, 5-19.
