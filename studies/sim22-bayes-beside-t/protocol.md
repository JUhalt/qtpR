# sim22: a Bayes factor beside the *t* test of a stated number

Protocol, fixed by a commit before the run. 2027-01-01.

## Question

`qtp_check()` tests with a *t* test whether the later estimates of a relation average the number that was stated (`studies/sim18-direct-test`). This test can speak against a number. It can never support one. The planned function `qtp_test()` puts a Bayes factor beside it and combines both into a reading: *off*, *holds*, *mixed* or *not decided*. Can users trust these readings? From how many sources on?

*Words.* A *number* is what a theory states for the average effect, with a stated SD `u` (0 for an exact number). A *source* is one later study or review; several estimates of a source are averaged. `m` and `s` are the mean and the standard deviation of the `k` source means. A *program* is one simulated set of sources. The *spread* is the standard deviation of a source mean around the true average, sqrt(tau² + SE²). With unequal SEs it is the square root of the average variance. A *miss* is the distance between the number and the true average.

## What is fixed by proof or by the literature

1. **The Bayes factor.** The source means are N(mu, sigma²), with the prior 1/sigma. First claim: mu is the number, with an error N(0, u²). Second claim: mu is off by a further amount from a Cauchy distribution around 0 with the scale `width` × sigma. With u = 0 this is the default Bayes factor of a one-sample *t* test (Rouder et al., 2009), with its usual width √2/2. It is a function of |t| and k alone and falls with |t|.
2. **The second claim is centred at the number.** Centred at 0 it would give large numbers a bonus for their size alone.
3. **No prior for tau is needed**, and no SEs: sigma holds both. This is why this form was preferred to the Bayes factor of a random-effects meta-analysis. The latter needs a prior for tau and a width on the scale of the effect. We found no published default for that width when a stated number other than 0 is tested.
4. **Only numbers that claim to be the average are tested.** An estimate that is one of many (`commitment = "earliest"`) has an SD that includes tau, so it is at least as wide as the differences between true effects. Even a perfect hit can then hardly be supported. With many sources the Bayes factor of a perfect hit is 1/erfcx(width × sigma/(u √2)). That is 1.62 for u = sigma and 2.34 for u = sigma/2.
5. **"Off" cannot be wrong more often than the *t* test.** It needs p < .05 after Holm's correction and a Bayes factor of at most 1/3. So its error rate is at most that of the *t* test, whatever the SEs, tau and the shape of the effects. What sim18 found for the *t* test therefore holds for "off" too.
6. **No product over relations.** It compares "all numbers are right" with "all are wrong".

Exact values for normal effects with equal spread follow from the noncentral *t* distribution.

## What was seen before these rules were fixed

- The exact values for equal spread. A right number gets a Bayes factor of at most 1/3 in .038 (k = 3) to .009 (k = 100) of programs. A Bayes factor of 3 or more needs at least 9 sources. A number that is off by half the spread gets one in at most about .10, by the whole spread in at most .003.
- A trial simulation of another form of the Bayes factor (with a prior for tau, and a fixed width on the scale of the effect; 4,000 programs per cell). It is not used here.
- The results of the function for the planned-behavior data of the package.
- The three gates in a pilot with 400 programs per cell and other random numbers. Its other results were not looked at.

So the cells with equal spread are a check of the program. New are unequal SEs, skewed effects and a stated SD.

## Programs

The error patterns and shapes are those of sim18. SEs: *equal* (.10 each), *uneven* (.03 to .30, evenly spaced on the log scale), *precise* (one of .02, the others .15). Each cell has 20,000 programs.

| Arm | Cells | Sources `k` |
|---|---|---|
| A, right number and misses | tau 0, .05, .10, .25; the three SE patterns; miss 0, .25, .5, 1 and 2 spreads | 3, 5, 9, 10, 15, 20, 40, 100 |
| E, effects that are not normal | tau .10, .25; SE .03, .10; *t* with 3 df, skewness 2, a tenth of the studies from a second population; miss −1, −.5, 0, .5 and 1 spreads | the same |
| F, number with a stated SD | tau .05, .15; the three SE patterns; u = .1, .2 and .3 spreads; the error of the number is drawn from N(0, u²), plus a miss of 0, .5 and 1 spreads | the same |

The readings are those of `qtp_test()` for one relation, at p = .05, with the width √2/2. For several relations p is corrected by Holm's method, and point 5 covers them.

## Rules

**Rule 1, "holds".** Under the second claim a miss of one spread or more has a probability of .39. So a number that is off by one spread is a typical wrong number, and it should rarely be called "holds". For each cut-off c (3, then 10) and each k: is the share of "holds" for a number that is off by one spread, plus two Monte Carlo SEs, at most .05 in every cell of arms A, E and F? Let k0 be the smallest k of the grid from which on this is so. The cut-off is 3 if its k0 is at most 10. Otherwise it is 10 if its k0 is at most 40. Otherwise the package prints no "holds".

**Rule 2, where "holds" is printed.** From k0 on. With fewer sources the reading is "not decided" instead. (For u = 0 a Bayes factor of 3 is impossible below 9 sources, so this matters only if k0 is above 9.)

**Rule 3, "off".** No new rule (point 5). The record gives the largest rate for a right number, by k and by the shape of the effects. If a cell with normal effects is above .05 plus four Monte Carlo SEs, the program has an error.

**Rule 4, the price.** No rule depends on it. The record gives, for each k, how often a right number gets "holds", how often a number that is off by half a spread gets "holds", and how often one that is off by one or two spreads gets "off". The help page gives the numbers a user needs to plan.

**Rule 5, widths .5 and 1.** No rule depends on it. The record gives the same rates with these two widths. The function prints the range of the Bayes factor over the three widths.

## Gates

1. Equal SEs, normal effects, u = 0: every rate agrees with the noncentral *t* distribution (binomial test, p ≥ 1e-5 in each cell).
2. "Off" is never more frequent than p < .05 in the same programs.
3. The cut-offs used for the speed of the simulation agree with `commitment_bf()`: in 300 random programs per arm A and F the reading is the same, except where the Bayes factor is within 1% of a cut-off.

If a gate fails, the run does not count. The error is corrected, and the record says so.

## Limits

Known SEs, no selective publication, independent sources. A miss is counted in spreads, so its size on the scale of the effect differs between cells. The stated SD is right. The study says how often the readings are wrong for made-up misses. It does not say how often real numbers are right.

## Reference

Rouder, J. N., Speckman, P. L., Sun, D., Morey, R. D., & Iverson, G. (2009). Bayesian *t* tests for accepting and rejecting the null hypothesis. *Psychonomic Bulletin & Review, 16*(2), 225–237. https://doi.org/10.3758/PBR.16.2.225
