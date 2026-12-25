# How many later studies does one need?

A theory states a number, for example a correlation of .30. Later studies test it. How many of them are needed for a power of .80?

**Answer.** It depends on the question, on the size of the error and on the spread of the study results:

| | | Is the number off? | Is a new number better? | | Does the number forecast worse than a running mean? | Is the stated spread too small? |
|---|---|---|---|---|---|---|
| **Tau, r (d)** | **True error of the number, r (d)** | **Test of the mean error** | **New number halves the error** | **New number is right** | **5 / 20 earlier studies** | **The theory states tau = 0** |
| .05 (.10) | .05 (.10) | 42 | 75 | 166 | 195 / 181 | 307 |
| | .10 (.20) | 12 | 20 | 43 | 47 / 44 | |
| | .15 (.30) | 7 | 10 | 20 | 21 / 20 | |
| .10 (.20) | .05 (.10) | 65 | 119 | 265 | 319 / 295 | 31 |
| | .10 (.20) | 18 | 31 | 68 | 75 / 71 | |
| | .15 (.30) | 10 | 15 | 31 | 33 / 32 | |
| .15 (.30) | .05 (.10) | 104 | 192 | 429 | 530 / 490 | 11 |
| | .10 (.20) | 28 | 49 | 109 | 124 / 116 | |
| | .15 (.30) | 14 | 23 | 49 | 54 / 51 | |
| .30 (.60) | .05 (.10) | 316 | 586 | 1,317 | > 1,000 | 3 |
| | .10 (.20) | 81 | 148 | 331 | 403 / 372 | |
| | .15 (.30) | 37 | 67 | 148 | 172 / 160 | |

**How to read it.** Each entry is a number of later studies of one relation. Each study has about 100 participants and comes from its own source. Tau is the SD of the true effects of the studies. Example: tau is .10 and the number is off by .10. Then 18 later studies show with a probability of .80 that the number is off. To show that it forecasts worse than a running mean of the studies, one needs 71 to 75.

- *r* is a correlation on the Fisher z scale, SE .10. (At r = .30, .10 in z is about .09 in r.) *d* is a standardized mean difference of two equal groups, SE .20. If SE, tau and error all double, the numbers of studies stay the same.
- All tests are two-sided at .05. For the gain and the skill, only claims in the right direction count. The tests of the mean error and of the spread count both directions. Counting only the right one changes none of their entries in this table. The levels .05 and .80 are conventions.
- The scores are CRPS. The log score needs up to 5% fewer studies (`output.txt`).
- The last column depends on tau only. It holds if the number itself is right. The package does not make this test (see [Your own numbers](#your-own-numbers)).

## What follows from it

1. **The test of skill is a slow way to find a wrong number.** It needs about 3 to 5 times as many studies as a simple t test of the errors. The summary of the package prints the mean z without a test. The test is in `qtp_check(fit)$dependence`, row `z`, column `p_cr2`.
2. **With this test, one relation cannot show that a right number forecasts better than the running mean.** With 5 earlier studies the power is .054 with 10 later studies, .109 with 100 and .195 with 2,000 (simulated). There are two reasons:
   - The running mean improves with each study, so each later study adds less.
   - The t test is too cautious here. Studies that share a running mean have negatively related skills if the number is right. The SE clustered by source leaves this out and is too large: 1.2 times the true SD with 10 later studies, 2.2 times with 2,000.

   With this test, only more relations help (next section).
3. **A small error is not a loss against the running mean.** With 5 earlier and 10 later studies, a number that is off by .34 SD of one result has an expected skill of 0. With SE and tau of .10, this is an error of about .05. So "no worse than the running mean" does not mean "right".
4. **A new number that halves the error is easier to confirm than one that is right.** This looks wrong but is not. The test asks whether the truth is nearer to the new or to the old number. Its unit is the distance between the truth and the midpoint of the two. That distance is .75 of the old error if the new number halves it, and .50 if the new number is right.
5. **A stated tau of 0 is found soon if the true tau is large, and late if it is small.** The column is for a test of the mean z². Counting the hits of the 95% intervals needs about twice as many studies (579, 61, 19 and 7). Those numbers belong to an exact binomial test at .05, not to the coverage checks of `qtp_check()`.

**One rule covers all columns but the last:** n ≈ 7.85 (SD / distance)² + 2, where SD = √(SE² + tau²) is the SD of one study result and 7.85 = (1.96 + 0.84)². The distance is

- the error itself for "is the number off?",
- the distance of the truth from the midpoint of both numbers for "is the new number better?",
- half the error for "worse than the running mean?".

The table needs 0.99 to 1.11 times this number in the first column, 1.00 to 1.05 times in the next two, and 1.00 to 1.29 times against the running mean.

## Several relations

**Numbers that are off by the same amount, each in an unknown direction** (joint F test of the mean errors). Later studies per relation:

| Error, in SDs of one result | 1 relation | 6 | 12 | 35 |
|---|---|---|---|---|
| .35 (error .05 with SE and tau .10) | 67 | 20 | 13 | 7 |
| .50 | 34 | 11 | 7 | 4 |
| .70 (error .10 with SE and tau .10) | 19 | 6 | 4 | 3 |

The package does not print this joint test.

**Right numbers against the running mean.** Relations needed:

| Earlier studies per relation | 5 later studies | 10 | 20 | 40 |
|---|---|---|---|---|
| 2 | 22 | 15 | 11 | 9 |
| 5 | 43 | 26 | 18 | 13 |
| 10 | 76 | 44 | 27 | 18 |
| 20 | 142 | 77 | 44 | 27 |

A rough rule is 30 / log(1 + later / earlier) relations. The entries are 0.88 to 1.06 times this number. A formula that fits within 1 relation is given [below](#how-it-was-calculated).

A small error makes this much harder. With an error of .2 SD, 5 earlier and 10 later studies, 87 relations are needed instead of 26. With the default tau the power in this cell is only .73 to .78, not .80 (simulated). With 20 earlier studies, 5,000 relations are not enough.

**Wrong numbers against the running mean.** With an error of .7 SD and 5 earlier studies, one needs 34, 14 or 6 relations with 5, 10 or 20 later studies each. With 20 earlier studies: 18, 9 or 5.

**Sources that report several results** give less information than their number of rows. Multiply the number of rows by 1 + (m - 1) ICC, with m rows per source. In the bundled TPB data (47 sources) this factor is 2.03 for the CRPS skill and 4.08 for z.

## Your own numbers

Base R gives the first three columns:

```r
sd <- sqrt(.10^2 + .10^2)   # SE and tau of the later studies
n <- function(distance) ceiling(power.t.test(delta = distance, sd = sd, power = .80, type = "one.sample")$n)
n(.05)                      # the number is off by .05: 65
n((.05 + .025) / 2)         # new number: from .05 off to .025 off: 114 (CRPS: 119)
n((.05 + 0) / 2)            # new number is right: 254 (CRPS: 265)
```

If the SEs differ, use the root of the mean squared SE.

**The test of the stated spread** is not printed by the package. `summary()` gives the mean z² without a test. With the stated tau given to `qtp()`, it takes three lines:

```r
spread_test <- function(data, tau) {
  s <- summary(suppressWarnings(qtp(data, commitment = "provided", tau = tau)))
  p <- pchisq(s$accuracy_n * s$mean_z2, s$accuracy_n)
  2 * min(p, 1 - p)
}
```

This returns the p-value. It assumes that the number itself is right and that the studies are independent. A small p-value with a mean z² above 1 says that the stated spread is too small, or that the number is off.

**The power of one design.** The package has no function that returns a number of studies, and its help does not treat the question. It can give the power of one design by simulation. `qtp_simulate()` makes one relation with one study a year:

```r
one_run <- function(later, error, earlier = 5, se = .10, tau = .10) {
  d <- qtp_simulate(years = seq_len(earlier + later), delta = .30, se = se, tau = tau)
  d$delta <- .30 + error           # the number under test; the true mean stays at .30
  d$anchor_year <- earlier + 1     # it was stated after the earlier studies
  fit <- suppressWarnings(qtp(d, commitment = "provided"))
  s <- summary(fit)
  r <- fit$rows[fit$rows$included, ]
  gain <- summary(qtp_compare(r$estimate, r$se, predecessor = .30 + error, revised = .30 + error / 2, tau = r$tau))
  gain <- gain[gain$measure == "crps_gain", ]
  t <- qt(.975, later - 1)
  c(number_is_off = t.test(r$signed_error)$p.value < .05,
    new_number_is_better = gain$mean - t * gain$se > 0,
    worse_than_running_mean = s$skill_crps + t * s$skill_crps_se < 0)
}
set.seed(1)
rowMeans(replicate(400, one_run(later = 40, error = .10)))
```

This gives .988, .892 and .455 (Monte Carlo SE at most .025). The calculation gives .992, .895 and .434, and a simulation of 40,000 programs with the true tau gives .992, .893 and .442. The example took about 40 seconds of processor time. For several relations, stack several such sheets and give each its own `relation` and `source_id`.

## How it was calculated

**Assumptions.** Effects and errors are normal. The studies are independent, with equal SEs and a known tau. The error of the number is constant, and the number has no stated SD. One study appears at a time, and each is compared with the inverse-variance mean of all earlier ones.

- **Number is off:** noncentral F distribution. This is exact, also if tau is not known.
- **New number, log score:** the gain is linear in the study result. So its t test is the t test of the mean against the midpoint, and this is exact too. **CRPS:** mean and variance of the gain by quadrature, then a normal approximation of the t test.
- **Running mean:** all studies share the reference, so their skills are correlated. Means, variances and covariances come from quadrature and a series (Mehler), then a normal approximation of the t test.
- **The normal approximation of the t test is made for a power near .80.** It is off by about .01 at a power of .44 (the example above) and at .61 (sim2, below). Far below .80 it can fail. For a right number in one relation with 10 later studies it gives .140, and the simulation gives .054. So the powers in point 2 above are simulated.
- **Right number:** a formula to first order, for many earlier studies. The unit is the SD of one result. With k earlier and n later studies, x = n/k and L = log(1 + x):
  - The expected total skill of a relation is L / (2√π).
  - Its variance is V = L/3 - (L - x/(1 + x)) / π. The first part is the sum of the variances of the single skills. The SE clustered by source estimates only this part. The second part comes from the covariances between studies that share the running mean. They are negative. The derivation is in `run.R` (`first_order`).
  - The relations needed are R = (4π/L) (1.96/√3 + 0.84 √(V/L))². This is within 1 relation of all 16 entries of the table for right numbers, also with 2 earlier studies.
- **Stated spread:** chi-square distribution of the sum of z², and binomial distribution of the hits. Both are exact.

## Checks

**One relation, 4,000 simulated programs per cell** (Monte Carlo SE at most .008): 5 to 80 later studies, 5 or 20 earlier ones, tau .05, .10 and .30. The errors were set so that the calculation promises .80. "Default tau" is the estimate of the package from all rows of the relation.

| Test | SEs all .10 | SEs from .05 to .15 |
|---|---|---|
| Number is off (t test) | .783 to .807 | .788 to .818 |
| New number halves the error, true tau | .786 to .808 | .790 to .853 |
| The same, default tau | .788 to .808 | .792 to .854 |
| Worse than the running mean, true tau | .790 to .822 | .793 to .888 |
| The same, default tau | .788 to .822 | .795 to .887 |
| False claims when nothing is to be found (.05), default tau | .034 to .060 | .030 to .059 |

- **From 5 later studies on, the default tau hardly changed the power in one relation.** The ranges in `output.txt` differ by at most .005. There were at least 5 earlier studies too, so tau came from 10 or more rows. Fewer rows were not tested.
- With unequal SEs the true power can be higher than calculated, up to .888 instead of .80. The table then asks for too many studies. The lowest power was .788.

**Several relations, 2,000 programs per cell** (Monte Carlo SE about .009), where .80 is promised:

| Claim | Earlier studies | Later studies | Relations | True tau (.10) | Default tau, for tau .05 / .10 / .30 |
|---|---|---|---|---|---|
| Right numbers are better | 5 | 5 | 43 | .820 | .808 / .762 / .748 |
| | 5 | 10 | 26 | .814 | .784 / .789 / .774 |
| | 5 | 20 | 18 | .831 | .824 / .808 / .827 |
| | 20 | 10 | 77 | .811 | .800 / .784 / .802 |
| | 2 | 5 | 22 | .824 | .822 / .764 / .739 |
| Numbers .2 SD off are better | 5 | 10 | 87 | .805 | .779 / .744 / .733 |
| Numbers .7 SD off are worse | 5 | 5 | 34 | .808 | .849 / .853 / .866 |
| | 5 | 10 | 14 | .805 | .844 / .855 / .845 |
| | 5 | 20 | 6 | .857 | .858 / .878 / .862 |
| | 20 | 10 | 9 | .836 | .829 / .830 / .815 |

For right numbers with 7, 10 or 15 rows per relation, the power with the default tau was .74 to .82. With 25 or 30 rows it was .78 to .83. For wrong numbers it was never below .81.

**One relation, right number, 5 earlier studies** (tau .10; 40,000 programs, 20,000 with 2,000 later studies; Monte Carlo SE at most .003):

| Later studies | Power, true tau | Power, default tau | Normal approximation | SE in the test / true SD of the total skill (calculated) |
|---|---|---|---|---|
| 10 | .054 | .048 | .140 | 1.2 |
| 100 | .109 | .107 | .152 | 1.7 |
| 2,000 | .195 | .195 | .185 | 2.2 |

**Against the package:** the simulated scores and their SEs equal those of `qtp()` and `qtp_compare()` to 1e-10. The p-values of `spread_test()` equal those of the simulation to 1e-10. Its power with 31 later studies (true tau .10, stated tau 0) was .806 in 40,000 simulated programs, as calculated.

## Comparison with stored results

- **[sim2-validation](../sim2-validation/README.md), study 2c, one relation at a time.** An error of .10 becomes .06; tau .10, 60 to 400 participants. The stored power and the calculated one agree: .610 and .617 with 14 distinct samples, .781 and .778 with 20, .924 and .921 with 30 (CRPS; Monte Carlo SE at most .01). The log score agrees as well (largest difference .011).
- **The same study, all relations together, clustered by relation.** The CRPS agrees (largest difference .023). **The log score does not with 4 relations:** the stored power is .663 where .881 is calculated. The cause is the estimated tau, which differs between relations and changes the scale of the log score. A simulation of this cell gives .883 with the true tau and .657 with the estimated one. For the CRPS it gives .885 and .869. So with few relations, clustered by relation, do not plan with the log score.
- **[sim12](../sim12-few-samples/report/RECORD.md)** asks another question: do successive reviews show a change of the effect? If the samples of the reviews are not in the data, the calculated and the stored rates are close: with a change from .10 to .30, .525 against .518 to .524 (tau .05), and .477 against .433 to .467 (tau .15). (These are means of two pairs of reviews, and only one of the two has a change.) If they are in the data, the stored rate is lower than calculated with the true tau (.094 against .700 with 10 samples and tau .05; .430 against .553 with 40 and tau .15). In the first of these cells, the change itself raises the estimated tau. This explains the fall from .700 to .336. The stored rate is .254 if the estimated tau is taken as known, and .094 with the test of 1.0.0, which allows for the uncertainty of the estimated tau. So do not use the table for the change test.
- **[sim13](../sim13-paper-reviews/report/RECORD.md)** has error rates only, no power.

## Where the SEs, tau and errors come from

The main table is about single studies on the Fisher z scale. So single studies come first here.

- **SE .10:** a correlation with about 100 participants. In six journals that publish social and personality research, 2006 to 2010, the average of the median sample sizes was 104 (Fraley & Vazire, 2014). The bundled primary samples have median SEs of .084 (intention and behavior, 140 samples) and .063 (threat and attitude, 159 samples).
- **Tau, bundled primary samples** (Fisher z): .296 for intention and behavior, .097 and .080 for two relations of threat and attitude.
- **Tau, direct replications:** Olsson-Collentine et al. (2020, Table 3) give tau for 68 meta-analyses. The quartiles in their text, recomputed here from the table, are .014, .047 and .068 for the 34 on the scale of a correlation (24 of them were converted from other effect sizes), and .001, .090 and .160 for the 19 on the scale of a standardized mean difference. They used the REML estimate of tau. The package uses the DerSimonian-Laird estimate. Direct replications follow one protocol. Other studies may differ more.
- **Tau .15 and errors .05 to .15 are examples of size from the bundled TPB sheet.** The rows of this sheet are averages from meta-analyses on the r scale (median SE .028), not single studies. The spread between such averages is not the spread between single studies. In the 10 relations with 10 or more scored rows, the quartiles of tau are .078, .129 and .253, and the benchmarks were off by .037, .108 and .155 on average (quartiles, without sign).
- **If your later rows are meta-analyses,** put their own SE into the rule. With SE .028, tau .129 and an error of .05 it gives 57 rows, not the 104 of the table for single studies with tau .15.
- A tau of .60 for d has no source here. It is an example.

Fraley, R. C., & Vazire, S. (2014). The N-pact factor: Evaluating the quality of empirical journals with respect to sample size and statistical power. *PLOS ONE, 9*(10), e109019. https://doi.org/10.1371/journal.pone.0109019

Olsson-Collentine, A., Wicherts, J. M., & van Assen, M. A. L. M. (2020). Heterogeneity in direct replications in psychology and its association with effect size. *Psychological Bulletin, 146*(10), 922-940. https://doi.org/10.1037/bul0000294

## Limits

- This is a calculation with checks, not a study with a protocol fixed in advance. It decides no default.
- Not covered: selective publication, skewed effects, errors that change over time, several studies in one year, numbers with a stated SD of their own (except one example in `output.txt`), and HQ and TQ.
- The power for a stated spread needs a stated tau that is given to `qtp()`. With the default, tau is estimated from the same studies, and a wrong stated tau cannot be seen.
- An error or a tau taken from a few studies is uncertain. So is the number of studies that follows from it. Try several values.

## Run it

```sh
Rscript --vanilla studies/planning/run.R 4000
```

It takes about 8 minutes of processor time and installs nothing. `output.txt` is the printout. `planning.csv` holds the calculated numbers of studies and relations. In it, `error_in_sd`, `new_error_in_sd` and `stated_sd_in_sd` are in SDs of one result, `stated_over_true_spread` is the stated divided by the true SD of one result, and an empty `later_per_relation` or `relations` means that `searched_up_to` was not enough.
