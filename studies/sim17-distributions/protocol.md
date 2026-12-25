# sim17: true effects that are not normal, and reported SEs that are wrong

Written on 2026-12-24 and 2026-12-25, before the full run of `run.R`, and repaired on 2026-12-25 after an independent review and a second reading. Pilots had been seen (last sections). The rules below are fixed.

## Question

Nearly all studies of this project drew normal errors and gave every study its right SE. These are the exceptions:

| Study | What was not normal or not right | What it found |
|---|---|---|
| [`sim8-check-severity`](../sim8-check-severity/report/RECORD.md) | The whole error of every row follows a t distribution with 3 df. 500 programs with the TPB layout, 500 with 4 relations of 12 rows. The commitment is the first estimate of its relation | A finding of `pit_commitment` in .036 (TPB) and .008 (small) of programs, of `pit_reference` in .002 and .000, of `tails` in .314 and .050. 95% coverage and mean CRPS skill moved by less than the bounds of that study. The coverage of the 50% intervals rose by .066. The four coverage checks were not recorded for these programs |
| The same | One row 3.4 SDs off, with an SE about ten times too small | `tau_influential_row` found it in .846 of programs with the TPB layout, `tails` had a finding in .232 |
| [`sim12-few-samples`](../sim12-few-samples/report/RECORD.md), repeated in a gate of sim13 | Reviews that state too small SEs, because they pooled dependent samples as if they were independent | Tests of `qtp_progress()` rejected a stable effect in up to .143 |
| [`sim3-defaults`](../sim3-defaults/README.md), tests CHB-016 and SIM-028 | One or two very precise rows far from the mean or with one common effect (CHB-016). Published review values with an extra error of .5 or 1 SE, and reviews that state other SEs (SIM-028) | Used for the power of two tau checks, and for limits of the tests of `qtp_progress()` |

[`sim16-new-commitments`](../sim16-new-commitments/protocol.md) has commitments whose errors are not normal. Here the effects of the studies are not normal.

Real data can have heavy tails, skew, or two populations in one relation. Reported SEs can be too small or too large. **What still holds then?** New in this study are the intervals and skills of commitments that are right or wrong by a known amount, the paired tests, the coverage checks, relations with 20 and 40 studies, shapes other than t with 3 df, and wrong SEs in whole programs. The study looks at:

- the 95% and 50% intervals of a commitment, and the mean squared standardized error (z²);
- the two skills (CRPS and log score) and the 95% interval of the mean skill;
- the paired comparison of two commitments (`qtp_compare()`, `qtp_versions()`);
- the checks of `qtp_check()`: do they blame a commitment that is right?
- the tests of `qtp_progress()`;
- one piece of advice of the package: "lead with CRPS skill, which is robust" when single results are extreme.

**A right commitment** states the true mean of the relation. Its forecast has the mean and the variance of the next result. Only the shape is not normal, or the SE is not right.

## Words and assumptions

A study reports y = mu + tau U + e. U has mean 0 and variance 1 and any shape. e is normal with SD s and independent of U. Studies are independent. Write:

- rho = tau² / (s² + tau²), the share of the variance that lies between studies;
- r, the reported SE (r = s when it is right);
- sigma, the SD of a forecast, and z = (y - forecast) / sigma;
- W, the sum of the weights w = 1 / (r² + tau²) in the running reference.

A "known tau" means that tau is given, not estimated from the same rows.

## What is proved (known tau, right SEs unless stated)

**1. The mean of z² does not depend on the shape.** E z² = [s² + tau² + (forecast - mu)²] / sigma². A right commitment has mean z² = 1 with every shape. The spread of z² does depend on the shape: its variance is 2 + rho² K, where K is the excess kurtosis of U (0 for normal effects). So with heavy tails a mean z² far from 1 is more common than with normal effects.

**2. The expected log score does not depend on the shape, and so neither does the expected log skill.** It is -½ log(2 pi sigma²) - ½ E z². With equal SEs a right theory beats a reference from k earlier studies by ½ log(1 + 1/k) in the mean, with every shape. *Proof:* the reference is a weighted mean of independent results, so its error has mean 0 and a variance that does not depend on the shape.

**3. Comparisons keep their meaning.** Both scores are proper: the mean score is best for the true distribution, whatever it is. For the log score the loss of a forecast is its Kullback-Leibler distance from the truth, for the CRPS it is the integral of the squared difference of the two distribution functions. Both are never negative. But the package uses *normal* forecasts, and with other shapes the normal forecast is not the best one. Two facts follow.

- Among normal forecasts, the log score is best at the true mean and the true variance, with every shape (from statement 2).
- The CRPS is not. With skewed effects its best normal forecast lies between the mean and the median. **So the CRPS can prefer a commitment that is too low to one that is too high by the same amount.** This is no error of the score. It rewards something other than closeness to the mean.

| Shape (defined below) | rho | Best mean and SD of a normal forecast by the CRPS, in units of sigma | Loss of the normal forecast N(mu, sigma²) against the true distribution: CRPS, as a share of the CRPS of the true distribution | log score |
|---|---|---|---|---|
| t with 5 df | .50 / .85 | 0 and .97 / 0 and .91 | .0004 / .0025 | .008 / .031 |
| t with 3 df | .50 / .85 | 0 and .91 / 0 and .79 | .0024 / .0136 | .049 / .134 |
| skewness 1 | .50 / .85 | -.03 and .98 / -.06 and .96 | .0012 / .0065 | .010 / .047 |
| skewness 2 | .50 / .85 | -.05 and .94 / -.11 and .85 | .0041 / .0245 | .034 / .154 |
| two populations (.7 and .3) | .50 / .85 | -.02 and 1.01 / -.06 and 1.04 | .0013 / .0145 | .008 / .086 |
| few from a second population (.1) | .50 / .85 | -.06 and .93 / -.15 and .73 | .0068 / .0470 | .042 / .256 |

For comparison: the expected CRPS of a right normal forecast is 1 / √pi = .564 sigma.

**4. Coverage.** The share of results inside mu ± q sigma is the mean of Phi((q - √rho U) / √(1 - rho)) - Phi((-q - √rho U) / √(1 - rho)) over U. It needs one integral.

*Limits for every shape.* The share depends on U only through T = U², and T has mean 1. The smallest and the largest mean of a function of T under this condition are reached by laws with at most two values of T. So a search over two values gives limits that hold for **all** shapes:

| rho | 95% interval contains | 50% interval contains |
|---|---|---|
| .25 | .945 to .976 | .492 to .564 |
| .50 | .929 to .994 | .456 to .660 |
| .85 | .870 to 1.000 | .261 to .918 |
| .95 | .831 to 1.000 | .090 to .997 |

The shapes of this study, for a right theory (exact) and for a first estimate whose study has the same SE:

| Shape | rho | Theory 95% | Theory 50% | First 95% | First 50% |
|---|---|---|---|---|---|
| t with 5 df | .50 / .85 | .950 / .949 | .521 / .555 | .950 / .948 | .514 / .536 |
| t with 3 df | .50 / .85 | .957 / .958 | .550 / .624 | .955 / .957 | .539 / .595 |
| skewness 1 | .50 / .85 | .950 / .954 | .509 / .512 | .949 / .946 | .508 / .524 |
| skewness 2 | .50 / .85 | .951 / .952 | .530 / .558 | .947 / .941 | .526 / .580 |
| two populations | .50 / .85 | .953 / .963 | .487 / .450 | .951 / .953 | .497 / .506 |
| few from a second population | .50 / .85 | .940 / .917 | .545 / .642 | .942 / .912 | .531 / .631 |
| gross errors in 2% of the rows | all | .931 | .490 | .915 | .480 |

So for a known tau the 95% intervals hold well with the usual shapes, and the 50% intervals do not. Only `few` with a large tau falls below .925.

**5. A check that must then blame a right theory.** `coverage_wide` tests the 50% interval (one-sided, .025 per relation) and gives a *warning* when the Holm-adjusted p is below .025. The package gives the verdict "too narrow" first, and "too wide" only when that one does not apply. So the rate for a right theory, a known tau and six independent relations follows from the joint law of two counts, the results inside the 50% and inside the 95% interval:

| Shape | rho | 10 studies: finding, warning | 20 studies | 40 studies |
|---|---|---|---|---|
| normal | all | .063, .006 | .118, .008 | .110, .019 |
| t with 5 df | .85 | .141, .017 | .312, .033 | .410, .119 |
| t with 3 df | .50 | .131, .015 | .288, .029 | .371, .102 |
| t with 3 df | .85 | .323, .053 | .689, .150 | .894, .546 |
| skewness 2 | .85 | .147, .017 | .326, .036 | .433, .129 |
| few from a second population | .50 | .122, .014 | .265, .026 | .334, .087 |
| few from a second population | .85 | .387, .069 | .777, .208 | .946, .683 |

The calculation follows Holm's rule in full. A separate check with 200,000 simulated programs (`few` and t with 3 df, rho .85, 20 and 40 studies) gave the same values within .001.

**6. One extreme result.** Let an error of D predictive SDs be added to one result.

- *Its own score.* The log score falls with D² (it is -z²/2 plus a constant). The CRPS rises like D.
- *The gain of commitment B over A on this row.* The log gain has no limit: with equal predictive SDs it is (B - A)(y - midpoint) / sigma², a straight line in y, and with unequal SDs it grows with D². The CRPS gain has a limit for every y: |gain| ≤ |A - B| + |sigma_A - sigma_B| / √pi. *Proof:* the slope of the gain in y is 2 Phi(z_A) - 2 Phi(z_B), which is 0 only where z_A = z_B. There, and for y at plus or minus infinity, the gain obeys the limit.
- *Its effect on the whole record of an exact theory (tau known) by the log score.* For any numbers,

  sum of the log skills of studies 2 to n = ½ log(W_n / w_1) + ½ w_1 (y_1 - theory)² - ½ W_n (pooled mean of all n - theory)².

  *Proof:* the product of the predictive densities of the reference, one study after the other, is the density of studies 2 to n given study 1 with an unknown mean. Completing the square gives the formula. **An extreme result that is not the first one changes the sum only through the final pooled mean**, by about -D² / (2n), not by -D² / 2: the theory misses it, but the reference misses it too.
- *A consequence for the interval of the mean log skill.* For normal effects and equal SEs the sum above has variance 1 - 1/n, but the variances of its rows add up to 1/2 + 1/3 + ... + 1/n (n = 20: .95 and 2.60). The SE of the package uses the spread of the rows. So for an exact theory the interval is too wide, and in rule 2 `right` should miss in far less than .05.
- *By the CRPS.* The row itself counts little (limit above). But it stays in every later reference and makes it worse, by an amount that grows like D.
- *With tau from the same rows.* A large D also widens all forecasts of the relation. The mean log skill then tends to a fixed value, while the CRPS skill, which is in units of the effect, still grows like D.

Expected mean skill of a right theory over studies 2 to n, normal effects, equal SEs, known tau, CRPS in units of sigma. D = 0: no error. "Any place": mean over all places of the extreme result.

| n | D | CRPS skill: any place, first, last | log skill: any place, first, last |
|---|---|---|---|
| 10 | 0 | .080 | .128 |
| 10 | 5 | .220, .789, .073 | .128, 1.378, -.011 |
| 10 | 10 | .565, 2.099, .073 | .128, 5.128, -.428 |
| 20 | 0 | .048 | .079 |
| 20 | 5 | .093, .404, .047 | .079, .704, .046 |
| 20 | 10 | .212, 1.080, .047 | .079, 2.579, -.053 |
| 40 | 0 | .029 | .047 |
| 40 | 5 | .042, .206, .028 | .047, .360, .039 |
| 40 | 10 | .081, .550, .028 | .047, 1.297, .015 |

With an estimated tau and D without limit, 20 studies: the CRPS skill grows by .016 D (any place) or .086 D (first), and the log skill tends to .079 or .579.

**So "the CRPS skill is robust" is right for two commitments that are compared with each other. It is not right for the skill against the running reference.** Such an error raises the CRPS skill of a right theory, and it does so most when it is in the founding study. A measure of the spread of the skill must therefore draw the founding study anew in every program, and it must not take the inflated skill as the true one (rule 4).

*Right and wrong signs.* Without gross errors the expected skill of a right theory is above 0. That of a theory which is .6 predictive SDs off is below 0 by both scores (equal SEs, normal effects, known tau; CRPS in units of sigma):

| Studies | Right theory: CRPS skill, log skill | Theory .6 predictive SDs off: CRPS skill, log skill |
|---|---|---|
| 10 | .080, .128 | -.020, -.052 |
| 20 | .048, .079 | -.052, -.101 |
| 40 | .029, .047 | -.072, -.133 |

**7. What the CRPS costs and gains in a comparison.** For two close commitments with the same sigma the CRPS gain acts like 2 Phi((y - m) / sigma) - 1. This is a smooth sign test, with a limit for every row. The log gain is the plain mean of y. The squared slope of the mean gain, divided by its variance, gives the number of studies that the log score needs for each study that the CRPS needs ("efficiency"; close commitments, many studies). For normal effects it is 3 / pi = .955: the CRPS needs 4.7% more studies.

| rho | normal | t, 5 df | t, 3 df | skewness 1 | skewness 2 | two populations | few | gross errors |
|---|---|---|---|---|---|---|---|---|
| .50 | .955 | 1.029 | 1.162 | .992 | 1.083 | .926 | 1.108 | 1.312 |
| .85 | .955 | 1.151 | 1.502 | 1.050 | 1.323 | .877 | 1.599 | 1.312 |

With skew the CRPS compares the commitments with the point at which this mean is 0, not with mu. That point is -.05 sigma (rho .50) and -.10 sigma (rho .85) for skewness 2, and -.12 sigma for `few` with rho .85.

**8. Wrong SEs, r = c s.** With a known tau, equal s and a right theory, E z² = 1 / (rho + (1 - rho) c²). When c differs between studies, take the mean over c. An *estimated* tau takes up a part of the error. Before it is cut off at 0, the DerSimonian-Laird estimate has the mean

[sum w (s² + tau²) - sum w² (s² + tau²) / sum w - (n - 1)] / (sum w - sum w² / sum w), with w = 1 / r², for every shape.

For many studies this is tau² + sum w (s² - r²) / sum w. With equal SEs it is tau² + (1 - c²) s²: a too small SE is taken up *completely*, and a too large one as long as tau² ≥ (c² - 1) s². The estimated tau is then no longer the SD of the true effects. With SEs from .05 to .15:

| Reported SE | tau | Known tau: z², 95% coverage | Estimated tau, many studies: tau, z², coverage |
|---|---|---|---|
| .5 s | 0 / .10 / .25 | 4.00, .673 / 1.61, .878 / 1.12, .936 | .075, 1.22, .922 / .125, 1.12, .935 / .261, 1.03, .946 |
| .8 s | 0 / .10 / .25 | 1.56, .883 / 1.21, .925 / 1.05, .944 | .052, 1.05, .943 / .113, 1.04, .945 / .255, 1.02, .948 |
| 1.25 s | 0 / .10 / .25 | .64, .986 / .79, .972 / .93, .958 | 0, .64, .986 / .076, .97, .953 / .241, .98, .952 |
| .5 s in half of the studies | 0 / .10 / .25 | 2.50, .811 / 1.30, .914 / 1.06, .943 | .067, 1.03, .942 / .120, 1.00, .949 / .259, 1.00, .950 |

A wrong `delta_se` of a commitment from outside is *not* repaired by tau. The study does not look at it further.

**9. The estimated tau is less sure with heavy tails.** With equal SEs the DerSimonian-Laird variance has the right mean before it is cut off, for every shape, but its sampling variance is that of 2 / [2 / (n - 1) + rho² K / n] degrees of freedom. With n = 20 and rho = .85 this is 19 for normal effects, 12.5 with skewness 1, 9.0 for `few` and 6.2 for skewness 2 or t with 5 df. For t with 3 df K does not exist. No simple integral gives the coverage with such a tau. This is left for the simulation.

**10. Raw correlations.** The SE of r is (1 - r²) / √(N - 1). A sample that overestimates the correlation gets too small an SE and too much weight. Exact results for samples of one size N, normal effects on the z scale and known tau (from the density of r):

| True r | tau (z scale) | N | Too high mean of the reference (many samples), r and SDs of r | z² and coverage, raw r | The same bias on the z scale, SDs | z² and coverage, Fisher z |
|---|---|---|---|---|---|---|
| .30 | .10 | 50 | .019, .12 | 1.09, .938 | .02 | 1.01, .949 |
| .50 | .10 | 50 | .025, .19 | 1.06, .942 | .03 | 1.00, .949 |
| .50 | .10 | 100 | .012, .12 | 1.01, .949 | .02 | 1.00, .950 |
| .50 | .10 | 200 | .006, .07 | 1.00, .951 | .01 | 1.00, .949 |
| .50 | .25 | 50 | .020, .09 | .99, .960 | .02 | 1.01, .948 |

So the intervals are nearly right on both scales. The reference is too high on the raw scale, and this shrinks like 1 / N. This holds for weights from the SEs, because the SE depends on r. Weights by sample size do not depend on r, so this bias does not arise with them (rule 7b).

`exact.csv` holds all numbers of this part, for more values of rho, N and n. The tables above were filled from it by a script.

## Warrant of the conditions

A web search on 2026-12-24 looked for the shape of effect distributions in meta-analyses and for wrong SEs. The rows on skewed estimates, on tests for normal effects and on raw correlations were read again after the review.

| Source (what was opened) | What it says | Use here |
|---|---|---|
| Blázquez-Rincón and others (2023), [article](https://pmc.ncbi.nlm.nih.gov/articles/PMC9843903/) (opened in part), citing Rubio-Aparicio and others (2018; not opened) | In 54 meta-analyses of psychological interventions the skewness of the effect **estimates** ranged from -2 to 3.67, with median .52 and quartiles .18 and 1.1. This is not the skewness of the true effects. From these data the authors predict an excess kurtosis of .51 for skewness 1 and of 3.74 for skewness 2, and they simulate both | skewness 1 and 2. The gamma laws used here have more kurtosis than the source (1.5 and 6). Skewness 2 is far above the upper quartile, so it is a rare case there |
| Liu and others (2023), [article](https://pmc.ncbi.nlm.nih.gov/articles/PMC10053115/) (opened) | 7,667 Cochrane meta-analyses with 10 or more studies: a test for normal effects gives p < .1 in 15.7% (binary outcomes) and 26.2% (others). About 10% are expected by chance when all effects are normal | effects that are not normal exist, more often than chance explains |
| Bailey (2017), [preprint](https://ar5iv.labs.arxiv.org/html/1612.00778) (opened) | Differences between repeated medical results, in units of their stated errors, follow a t distribution with 3.3 df. These differences include between-study variation | t with 3 df |
| Panagiotopoulou and others (2024), [preprint](https://arxiv.org/pdf/2412.12945) (opened) | A review of 24 alternatives to normal random effects. Its simulation uses skewed effects (skewness .79) and a mixture of 30% and 70% | the mixture `two` |
| Mátrai and others (2024), [preprint](https://arxiv.org/pdf/2408.08080) (opened in part) | Prediction intervals with skewed and bimodal effects had about the same mean coverage as with normal ones | what to expect |
| Cochrane Handbook, [chapter 23](https://www.cochrane.org/authors/handbooks-and-manuals/handbook/current/chapter-23) (opened) | Trials that randomize clusters are often analyzed as if they randomized people. In the worked example the design effect is 1.576, so the reported SE is .80 of the right one | .8 s |
| Richardson and others (2016), [article](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0151818) (opened) | Of 34 reviews that reported such unadjusted data, 13 left the unadjusted results out of their meta-analyses | some studies wrong, others right |
| Kadlec and others (2023), [article](https://doi.org/10.1007/s40279-022-01766-0) (**abstract only**) | Of the 20 most cited meta-analyses on strength training, 45% had at least one effect that was computed with an SE in place of an SD. In several cases this gave effects such as 11 or 14 SDs | gross errors, away from 0 |
| Stanley and others (2025), [article](https://pmc.ncbi.nlm.nih.gov/articles/PMC12631149/) (opened) | The usual random-effects mean of raw correlations is too high in small samples, and the bias shrinks with their size. **Its main result:** two other weighted means of raw correlations are less biased than random effects on raw r, and also than random effects on Fisher z. One uses the sample sizes as weights (Hunter and Schmidt). The other (UWLS+3) uses r and its SE with three more degrees of freedom | raw r against Fisher z, and both rivals (rule 7b) |

*Our own data.* The bundled correlations have rho from .80 to .94 (REML tau, mean over the samples). Skewness and excess kurtosis of the standardized residuals in all ten relations with 15 or more samples:

| Set | Samples | Skewness | Excess kurtosis |
|---|---|---|---|
| Intention-behavior samples | 140 | 1.14 | 1.46 |
| Threat and attitudes, realistic | 81 | .57 | .46 |
| Threat and attitudes, symbolic | 78 | .08 | .11 |
| TPB sheet, attitude-behavior | 16 | .07 | -1.24 |
| TPB sheet, attitude-intention | 36 | -1.04 | 1.44 |
| TPB sheet, intention-behavior | 32 | .11 | .87 |
| TPB sheet, control-behavior | 20 | -1.74 | 3.38 |
| TPB sheet, control-intention | 34 | -2.44 | 8.44 |
| TPB sheet, norm-behavior | 17 | .43 | -.45 |
| TPB sheet, norm-intention | 36 | -.58 | .07 |

Four of the ten have a skewness of 1 or more in size, and three of these are negative. Every skew in the simulation is positive. On a scale without bounds this loses nothing: the sampling errors are normal, so a negative skew gives the mirror image. The two theories of `side` then change places, and all other results stay the same. For raw correlations near a bound this is not true, and **skewed effects were not simulated for raw r**.

The README reports benchmarks whose SE is 1.7 to 4.6 times smaller than the spread that their paper prints implies. That is a warrant for .5 s.

*Conventions without a source:* skewness 1 and 2 by a gamma law, t with 5 df as the mild case, the mixture `few` (10%), the share of 80% of the variance that lies between the two populations, gross errors in 2% of the rows by 5 predictive SDs, 1.25 s, and that half of the studies have the wrong SE.

## Design of the simulation

**Shapes** (all with mean 0 and variance 1, times tau): `normal`; `t5` and `t3`; `skew1` and `skew2`, gamma with shape 4 and 1 (skewness 1 and 2, excess kurtosis 1.5 and 6); `two` and `few`, mixtures of two normal populations with 30% and 10% in the upper one; `wild`, normal effects with a gross error of +5 predictive SDs in 2% of the rows. In `wild` the commitment is right about the effects and the record is wrong. `t3`, `few` and `wild` are the shapes with single extreme results.

**Reported SEs:** `right`, `half` (.5 s), `eighty` (.8 s), `large` (1.25 s), `mixed` (.5 s in half of the rows, at random).

**Part B, scores, tests and checks.** Programs of 6 relations with n = 10, 20 or 40 studies each, one per year. The true mean is .30, s is uniform from .05 to .15, and tau is .10 (rho near .5) or .25 (rho near .85), and also 0 for wrong SEs. The scores are those of `qtp()` with its defaults: tau of the relation by DerSimonian-Laird from all its rows, a cumulative reference, `holdout = "later"`. The arms:

- `shape`: 8 shapes, 2 tau, 3 n, right SEs (48 cells);
- `se`: the four wrong SEs, 3 tau, 3 n, normal effects, and tau = 0 with right SEs (39 cells);
- `both`: `t3` and `few` with `half` and `mixed`, 2 tau, n = 20 (8 cells);
- `shared`: one source gives a study of every relation. Two studies of one source have the same true deviation with probability .5 (so they correlate .5), which keeps the shape. Four shapes, 2 tau, n = 20 (8 cells);
- `correlation`: samples with a true correlation of .3 or .5, tau of .10 or .25 on the z scale, and 20 to 100 or 100 to 400 people, analyzed as raw r and as Fisher z, n = 20 (16 cells; both scales get the same samples).

Commitments: `right`; `off`, .4 predictive SDs too high or too low in turn (SD from tau and the mean of s²); `first`, the first estimate. Pairs of commitments:

- `equal`: two theories with the same absolute error, up and down in turn. By symmetry no score prefers one, with every shape. So findings are errors.
- `side`: one theory is always too low, the other always too high by the same amount.
- `better`: `right` against `off`, for the power.

100 blocks of 100 programs per cell. The programs of a block share their founding studies. The block mean is the expected skill of these commitments, and blocks give the Monte Carlo SE.

*Five checks for every program.* `founder_deviation`, `pit_commitment`, `tails` (commitments), `coverage_narrow` and `coverage_wide` speak about the commitment. For a theory from outside without an SE and for sources with one row, their findings follow from simple counts and sums. The code computes them for `right` in all 10,000 programs of a cell. It also computes `pit_reference` and the message of `pit_interpretation`. All of this is compared with `qtp_check()` in every program of part C (gate 3). The three that use the PIT are left out in the arm `shared`, because the package then draws rows at random.

*Four references for correlations.* The cells with raw r also get three references on the scale of r (random effects; weights by sample size; UWLS+3) and random effects on Fisher z, from the same samples and all with a DerSimonian-Laird tau. For given weights a the variance of the reference is sum a² (r² + tau²) / (sum a)². The forecasts on Fisher z are put on the scale of r by the change of variables.

**Part C, checks.** `qtp_check()` with the groups `integrity`, `comparability` and `calibration` on programs with a right theory: the cells of `shape` (without `skew1`) and `se` with n = 20, four shapes with n = 40 and tau .25, and one cell of raw r with small samples and the same as Fisher z. 100 programs per cell, 200 where every assumption holds. A finding is a note or a warning. Part C decides about the checks of the shared model (rule 6d) and tests the fast code of part B.

**Part D, other forecasts.** k = 9, 19 or 39 earlier studies forecast a new one. Eight shapes, 2 tau, 2,400 data sets per cell.

**Part E, `qtp_progress()`.** One relation and a stable true mean. Three reviews (2000, 2008, 2016) pool 10, 20 and 30 samples of their own by random effects, from the reported SEs. n = 18 or 36 later samples test them (`qtp_reviews(membership = FALSE)`, 400 draws). Six shapes with tau .25 and n = 18, and four of them also with n = 36 (`normal`, `t3`, `skew2` and `few`: the last three have the largest losses by the log score in statement 3); normal effects with `half`, `large` and `mixed` SEs with tau .10 and .25, and with right SEs and tau .10 (n = 18). 1,200 programs per cell, as in sim12. As in sim12 and sim13 a finding is p ≤ .05. Twenty programs share one fit, each as a relation of its own with its own papers. This gives the tests that each program gets alone, and it saves about two thirds of the time (gate 3).

**Part F, extreme results (for rule 4).** The three shapes with extreme results and `normal` as the control, 2 tau, 3 n, right SEs: 24 cells of 10,000 programs. Here **every program has founding studies of its own**. Theories: `right`; `near`, .2 predictive SDs off; `wrong`, .6 predictive SDs off, each up and down in turn.

**What others would use.** Included, because they are cheap:

- the signed-rank and the sign test on the gains of a pair (part B), and the median log skill, which the package itself recommends (part F);
- intervals with t quantiles on n - 1 df (column `coverage_t`);
- the Shapiro-Wilk test of all standardized residuals as a test of the shape (part C);
- weights by sample size and UWLS+3 for correlations (part B);
- a forecast with t(k - 2) quantiles, as in the usual prediction interval, and a robust model (location, scale and df by maximum likelihood) as robust forecasts (part D). The robust model puts the t law on the **whole error** of a study, not on its true effect alone.

Named but not included: random effects with a t law for the true effects only, mixture and skewed random-effects models, robust variance estimation for effects within sources, Bayesian models with t effects, and a bootstrap of the mean skill.

## Rules

`run.R` applies every rule and writes the verdict to `verdict.txt`. A *condition* is a shape with a kind of SE (and shared sources or not); its cells differ in tau and n. The largest acceptable rate of errors is **.075** for a level of .05, as in sim12, sim13 and sim15. The band .925 to .975 for coverage is that of sim5. Cells have 10 or more studies per relation, because sim5 showed that fewer are not enough with normal effects either.

**The control.** The cell with normal effects and right SEs (same tau, n and sources) is the control of a cell.

**The words.** Every comparison with a limit needs two Monte Carlo SEs, unless a rule says that a number is taken as it is. A rate of errors gets one of four words:

- *fails*: above .075, and above its control;
- *as normal effects*: above .075, but not shown to be above its control. Then the study does not show that the shape or the SE causes the fault, and the text must give the rate with normal effects too;
- *holds*: below .075;
- *not settled*: everything else. The report gives the largest rate that is still possible (rate plus two SEs).

A condition gets the worst word of its cells. **A help page may name a condition as one that works only if it holds.** This is the burden of proof of sim5 ("a value too near a bound to resolve counts as a failure") and of sim12, which went on until a rate was clearly below .075 or 6,000 programs were reached. What this can settle: with 1,200 programs (part E) a test with a true error rate of .05 holds in .96 of runs, one with .10 fails in .84 and one with .09 in .43. A cell of part B has 10,000 programs.

1. **Intervals.** A cell *passes* when the 95% coverage of `right` lies inside .925 to .975 by at least two Monte Carlo SEs. It is *outside* when it lies outside by two, and *not settled* in between. As in sim5 a cell that is not settled does not pass, and a condition passes only when all its cells do. *Text:* `?qtp`, "Relations with few rows", now says "The simulated estimates were normal ... Real data can be less kind". It gets the conditions that pass and, with their worst coverage, all others. `?qtp_accuracy` gets one sentence: mean z² is a check of the variance and not of the shape, while 50% coverage depends on the shape (proved above, so it does not wait for this rule).
2. **Interval of the mean skill.** The rate at which the 95% interval misses the expected skill of the same commitments, for `right`, `off` and `first`. *Text:* the section on SEs in `?qtp` names the conditions that fail, and those that hold, for each score. If the interval of one score fails in a condition and that of the other holds, the text says to use the other one there, whichever it is. *Too wide:* cells with a rate below .025 by two SEs (the lower end of the band of sim3 and sim5) are counted. By statement 6 this is expected for `right`. If it happens, `?qtp` says: "For a commitment close to the truth this interval is too wide, so it hides a part of its advantage", with the rates.
3. **Paired tests.**
   - 3a. `equal`: every finding is an error. With normal effects sim14 found .102 for the log score and .062 for the CRPS in one design (12 relations, later studies larger, tau .15), so the word *as normal effects* can occur here. *Text:* `?qtp_versions` and `?qtp_compare` name the conditions that fail and those that hold.
   - 3b. `side`: a condition that fails means that the score takes the side of one of two equally wrong commitments. By statement 3 this must happen for the CRPS with strong skew and many studies. *Text if it does:* "With skewed effects the CRPS favors commitments between the mean and the median. A small difference between two commitments on opposite sides of the mean is then no evidence that one is closer to the mean." If the test of the log score does so too, the text says that as well, with its own reason: for a known tau its expected gain is 0 (statement 2), so its findings come from a *t* test on skewed rows and from the estimated tau. In `wild` both scores are pulled up, because the record itself is too high by .1 predictive SDs in the mean. The text then speaks of gross errors, not of the score.
4. **Is the CRPS the better guide when single results are extreme?** The check `skill_log_tails` gives a note when mean and median log skill differ in sign or by more than one SE. Its advice (two versions in `R/check-print.R`, and the message in `R/check.R`) is to lead with the CRPS skill, "which is robust", and to report the median log skill.

   **Settled by statement 6, whatever the simulation shows.** For skill against the reference the words "which is robust" go. The advice becomes: "Mean and median log skill disagree. Report both, next to the CRPS skill, and see which rows cause it (`influence`)." The sentence "one observation far outside a narrow forecast can dominate it" (`?qtp_trajectory`, and README.md under "Scoring formulas") is limited to what statement 6 says: it is true of the score of this row and of the comparison of two commitments. Against the reference the harm is small unless the result is the founding study, and the CRPS skill is not safe from it.

   **Left for the simulation (part F).** Only programs with the note count (for a pair: for either theory). An index *errs* when it puts the wrong theory first, or when its sign is wrong. The rates of the 18 cells with extreme results are pooled, and also those of each shape.
   - 4a. *Two commitments:* `right` against `near`. Which index errs less, mean CRPS or mean log gain?
   - 4b. *Against the reference:* the mean of two rates of errors, a right theory with a skill below 0 and the theory `wrong` with a skill above 0. A rule that looked only at the right theory would give a perfect mark to an index that always favors the theory. The verdict prints the simulated expected skills of both theories. If that of `wrong` is above 0 in a cell, the verdict names the cell and the report says so. *Size:* the typical error (root mean square) of the mean skill of `right` around its expected skill **without gross errors**, as a share of that skill. In `wild` this target is the expected skill in the control, elsewhere it is the expected skill of the cell itself. The simulation gives it, with an estimated tau.
   - 4c. *The median* of the log skills against their mean, in both settings.
   - *Words.* For signs an index is *better* when it errs less by more than .01 (a convention), and also by more than in the six cells with normal effects. If only the first is true, the word is *better, as with normal effects*, and the text says that extreme results are not the reason. For the size the margin is 0. *Worse* is the same the other way round. All else is *no difference shown*.
   - *Text for two commitments,* by the number of the three shapes in which one of the two scores is *better*. Two or three: the advice is to compare two commitments by this score, with this study as its warrant. For the CRPS the sentence is "Compare two commitments by the CRPS skill: one extreme result has a limited effect there". One: the text names this shape and the size of the advantage, and says that none was shown for the other kinds of extreme results. No general advice follows, because a user does not know the shape. If two shapes favor one score and the third shape the other, the text names this exception. None: no advice, only the limit of statement 6. The same holds for the log score.
   - *Text for skill against the reference.* If one of the two scores errs less in the sign, or less in the size, the text says which one, with the rates. This is so for the CRPS and for the log score alike.
   - *Text on the median.* "Report the median log skill" stays only if the median is better than the mean in at least one setting (also if it is so with normal effects) and worse in none (here *worse, as with normal effects* counts as worse). If not, the median is called a description.
5. **Power.** `right` against `off`. If the CRPS test finds the right theory more often than the log test by more than .05 in at least half of the 18 cells with extreme results, and does not lose more than .05 in any of the 6 cells with normal effects of the arm `shape`, then `?qtp_versions` recommends `score = "skill_crps"` for such data, with these numbers. Otherwise it only reports statement 7. The second condition is decided by the design: with normal effects and a known tau the CRPS test loses only .01 to .02 of power here (by calculation). So the first condition decides. The two rank tests are reported next to them. If the rate of one of them (taken as it is, without Monte Carlo SEs) beats both by more than .05 in at least half of the 18 cells and is nowhere above .075 with equal errors, the report names it as an open question.
6. **Checks.** sim8 asked how often heavy tails give a finding, for t with 3 df, two layouts, and commitments that are first estimates (table under "Question"). New here: the coverage checks, other shapes, wrong SEs in whole programs, relations with 20 and 40 studies, and commitments that are right.
   - 6a. One of the five checks about the commitment *blames* a right theory in a cell when its share of programs with a finding is more than .05 above that of the control. It *does not blame* when the excess is below .05, and the rest is not settled. The .05 is the convention of sim15. *Text:* the help of a check that blames and its message name the cause, for example "Heavy tails, skew or wrong SEs can cause this although the commitment is right". *Correlations:* their control has other SEs, and `founder_deviation` finds more by chance when the SEs are large against tau. With Fisher z, small samples and tau .10 its rate was .09 to .10, against .04 in the control (4,000 programs each, other seeds), although nothing is wrong there. So a mark of this check in a row with Fisher z is no effect of a shape or an SE, and the report compares a row with raw r with Fisher z on the same samples.
   - 6b. **Only `coverage_wide` can give a warning when tau is estimated.** The other four give at most a note (`check_warrants` in `R/check.R`, and `coverage_narrow` by its own rule). If `coverage_wide` warns in more than .075 of the programs of a cell in which it blames a right theory, the proposal is to make it a note when tau is estimated, as `coverage_narrow` already is. By statement 5 this outcome is likely. If the rate holds below .075 in all cells, its severity stays, and only its text changes by 6a. If neither is shown, the report says so and gives the largest rate that is still possible.
   - 6c. `pit_interpretation` says that a failing commitment next to a passing reference "points to a finding about the commitments". If this combination occurs more than .05 above chance in any condition, the sentence gets the addition "or to effects that are not normal". Part B decides. The code uses the condition of the message itself: twice the p value of the test is below .05 for the commitments and not for the reference. If the excess is not shown to be below .05 in all cells, the report says that this is not settled.
   - 6d. A check *finds* the shape when it has a finding in at least .80 of programs (condition C2 of sim8, by two Monte Carlo SEs, so in at least .87 of 100 programs) in at least half of the 12 cells with another shape and n = 20. The checks that count are the six about the shared model (`pit_reference`, `tails` of the reference, `ref_coverage_narrow`, `ref_coverage_wide`, `outliers`, `trend`) and the Shapiro-Wilk test. The five checks about the commitment do not count, because a user reads their findings as findings about the theory (6a). If none does, `?qtp_check` says that a clean result is no evidence for normal effects. If only the Shapiro-Wilk test does, it is proposed as a check.
7. **Raw correlations.** A scale *fails* in a cell when its coverage is outside the band (rule 1) or when an interval or a paired test, `side` included, fails. For raw r the comparison is with Fisher z on the same samples, and for Fisher z it is with the control. Raw r also fails when a right theory loses more than .02 of its log skill against Fisher z (.02 is the convention of sim15). It *holds* when all of this is shown not to be so. *Text* (`?qtp_accuracy`: "With samples below about 100, use Fisher z"):
   - raw r fails with 20 to 100 people only: the sentence stays, and this study is its warrant;
   - it fails with 100 to 400 people (whatever happens with fewer): the sentence becomes "Use Fisher z", with the numbers;
   - it fails nowhere: the sentence gives the exact bias above and calls the limit of 100 a convention. If raw r does not hold everywhere either, the text says that this is not settled.
   - If Fisher z fails too, the text says for what.

   7b. *Other references.* This rule compares two scales, not all methods. Stanley and others (2025) found weights by sample size and UWLS+3 on raw r less biased than Fisher z. So whatever the outcome, **the text does not call Fisher z the best choice.** One of the three references on raw r is *as good as Fisher z* in a cell when the size of its mean error is not shown to be larger (by two Monte Carlo SEs) and its log score per result is not lower by more than .02 (taken as it is). If one is so in all four cells with small samples, the report names it as an alternative on the scale of r and as a subject for a study of its own. The verdict also gives the answer for each of the two parts alone, because the question of the source was the mean error only. The package does not offer it now. *What is decided by the design:* the effects are normal on the z scale. So even a normal forecast on r with the true mean and variance loses log score, by calculation .009 and .023 (true r .30, tau .10 and .25) and .022 and .053 (true r .50). No reference on raw r can therefore be expected to pass both parts in all four cells, and only the answer on the mean error is open. *What it can show:* the Monte Carlo SE of a mean error is .001 to .003, so a difference below .003 to .007 is not seen. The report gives the mean errors and not only the word.
8. **Other forecasts.** A rival is worth an own study when it gains more than .02 of log score per result over the normal forecast in at least half of the 18 cells with extreme results and does not lose more than that with normal effects (both by two Monte Carlo SEs). Then the report proposes it as an optional reference. No default changes.
9. **`qtp_progress()`.** The four words apply to each test in each condition, with normal effects and right SEs as the control. *Text:* limitation 10 in `?qtp_progress` ("The stable null assumes the stated SEs, normal effects and errors") gets the conditions that hold and those that fail, with the largest rate. For those that are not settled it gives the largest rate that is still possible.

If a condition with normal effects and right SEs fails a rule, the failure is not put down to the shape or the SE. The report then says so. No outcome changes a default by itself. The maintainer decides about texts, severities and new checks. **In all cases the sentence "Not tested: misspecified models (skewed or heavy-tailed effects, misreported SEs)" in `?qtp_check` stays for `tau_sensitivity` and `tau_hindsight`: this study does not test their former rule.**

## Gates

1. The closed forms agree with numerical integration, the identity and the limit of statement 6 hold for random numbers, all shapes lie inside the limits of statement 4, the losses of statement 3 agree with a second method (t with 3 df with rho .50 and .85, skewness 2 with rho .85), the four references agree with plain loops, the fast estimates of tau agree with the package, and the rank tests give the p values of R (all within .00001). The tables of statements 5, 6 and 8, the limits of statement 4 themselves and the table of statement 10 are not in this gate. Two readers calculated most of them again with code of their own. No rule uses them.
2. Programs with a known tau and equal SEs meet part A within 4.5 Monte Carlo SEs (105 comparisons).
3. The fast code gives what the package gives. For one program of every cell of part B: `qtp()`, `qtp_aggregate()`, `qtp_versions()` and the check `skill_log_tails` (within 1e-8, the same notes). For every program of part C: the same findings of the five checks about the commitment and of `pit_reference`, the same warnings of `coverage_wide`, and the same message of `pit_interpretation`. For four programs of part E: the same change tests in one fit as alone, and for the first of them, which has the same random draws in both fits, the same tests of a stable effect.
4. No program of parts C to E stops with an error, and no fit of part D fails. All failures are counted, also those of one rival.

If a gate fails, the record is void.

## Limits

- One wrong thing at a time, except in the arm `both`. No selective publication (that is sim15) and no overlap of sources.
- All relations of a program share the shape, tau and the kind of SE. Real programs mix them.
- The SEs do not depend on the estimate, except for raw r. In real data an extreme result often has an extreme SE too.
- Gross errors have one size and one direction. Skew has one direction, which matters only for raw r (see "Our own data").
- The commitments are right or wrong about the *mean*. A theory about the larger of two populations is wrong about the mean by definition. By statement 3 the CRPS would treat it more kindly than the log score.
- The verdict makes several hundred comparisons. A cell whose true rate is exactly .075 is put above it in about 2 of 100 runs. The report therefore gives the size of a failure and not only the word.
- With t effects with 3 df the CRPS skill has no fourth moment. Its *size* in rule 4 then has an unsure Monte Carlo SE. The verdict shows this shape on its own line. The log score of a single forecast has no variance there. So the gains of rule 8 with `t3` have an unsure SE too, and the report says so.
- The words of rule 4 need programs with the note. They say nothing about programs without it.
- Fewer than 10 studies per relation, tau from other estimators, and a supplied tau are not simulated. For a supplied tau that is right, part A gives the answers.

## What changed after the pilots

Four pilots with other seeds tested the code on 2026-12-24 and 2026-12-25: three with 2, 4 and 5 blocks per cell in 47 of the 119 cells (4, 8 and 10 programs per cell in parts C and E), and one with 2 blocks in every cell of the whole design. Their printouts were read. They led to these changes, all made before the full run:

- The control was added to rules 2, 3 and 7. In the second pilot, single cells with Fisher z and right SEs were above .075 (up to .11), which says nothing about a shape.
- A pair of close theories was added for rule 4. With `off` nearly every index put the right theory first (.99), so that pair could not decide.
- The measure "size" was added to rule 4, because the sign of the skill of a right theory was right in nearly every program.
- The limit of .01 in rule 4 is new. It was set without looking at the results of the pair of close theories.
- The two rank tests got their own line in the record of rule 5.
- Rule 6b was coded more narrowly than it was written: it counted only warnings that were themselves .05 above chance. The code now follows the text.
- In the first pilot the programs of the arm `correlation` did not share their founding studies. This was a mistake in the code. Gate 1 failed in that pilot (a deviation of .00037), because one numerical integral was too coarse. Both were corrected, and all gates passed in the later pilots.

In the fourth pilot the largest deviation of gate 2 was 3.39 Monte Carlo SEs (1,000 programs). So gate 2 was repeated alone at its full size (10,000 programs, other seeds): the largest deviation was 2.32, and 1.27 for the case in question.

The other limits are from before the pilots. No number from a pilot goes into the report. Some outcomes could be seen in the pilots, so they are no surprise in the full run: coverage near .91 for `few` with tau .25 and near .99 for `large` with tau 0; more findings of the log test than .05 with `equal` errors and skewness 2; both scores take a side in `side` with skewness 2 and with raw r in small samples; misses of the log interval for `first` above .10 with skewness 2.

## What changed after the review

An independent review read the protocol and the code on 2026-12-25, before the full run. The reviewer also ran the script and other simulations. **So the rules named here were written after pilot printouts and after the numbers of the reviewer had been seen. Their warrant is the argument that is given with each, not blindness.**

- *Rule 4* had three errors. It looked only at a right theory, so it could not see that an index favors every theory. It had no control with normal effects. And one of its branches kept the words "which is robust", which statement 6 refutes. The theory `wrong`, the control, the result for each shape and the branch that does not wait for the simulation are new. The size now uses programs with their own founding studies, and a target without gross errors.
- *What the reviewer saw for rule 4* (own code, the 18 cells with extreme results, 6,000 programs each, 4,000 for the pair). Two commitments: the CRPS errs less by .018 (SE .001), but `few` with tau .25 gives .019 to .025 per program and all other cells .001 to .008. Against the reference: the skill of a right theory has the right sign in .985 (CRPS), .924 (log) and .998 (median) of programs with the note, and that of the theory `wrong` has the wrong sign in .108, .015 and .321. The spread of the skill of a right theory as a share of its size is .451 (CRPS) and .427 (log). **So these outcomes are likely:** an advantage of the CRPS for two commitments that only one or two shapes carry; a small advantage of the log score for the sign against the reference, which is no smaller with normal effects (the mean of the two rates of errors is lower by .016 with extreme results and by .024 with normal effects); and no support for the median, because it fails with the wrong theory.
- *An earlier forecast of the author was wrong.* It said that the pilots point to the removal of the whole advice. The fourth pilot had only 2 blocks per cell, and its difference for the pair was .017 (SE .005). That was too little to show an advantage, and no sign that there is none.
- *Words.* "Passes" had meant "not shown to fail". With the 400 programs that part E had then, a test with a true error rate of .10 would have passed in .67 of runs. The four words are new. Part E now has 1,200 programs per cell. The rates of the five checks about the commitment now come from the 10,000 programs per cell of part B instead of 200. To keep the time of the whole run about the same, part C has 100 programs per cell instead of 200, and part E has no cells with 36 samples for `two` and `wild`.
- *Rule 6b* named `pit_commitment` as a check that can warn. It cannot.
- *Rule 6c* was coded with another condition than that of the message: each p value was compared with .05, but the package compares twice the p value. The reviewer had not seen this. The code now checks the message itself, and all programs of part B count.
- *Rule 2* had no consequence for an interval that is too wide, and its advice went in one direction only.
- *Statement 3* gave wrong losses for t with 3 df (.039 and .110 instead of .049 and .134 for the log score), because the integral was cut off at -15 and 30. Gate 1 now has a second method for them.
- *Statement 5* used the binomial law alone. The order of the two verdicts changes its row for `few` with rho .85, by up to .007. Other last digits were wrong too, in statements 4, 5, 7, 8 and 10. A script now fills these tables.
- *The first sentence* claimed that no earlier study had heavy tails or wrong SEs.
- *Rule 7* did not name the main result of its own source. Weights by sample size and UWLS+3 are now included.
- *Sources and data.* A study of 500 effect sizes was removed as a warrant for gross errors: most of its cases were not errors but missing information. The review of strength training was opened (abstract). The rows on skewness and on tests for normal effects now say what the numbers are. All ten of our own data sets are shown, not eight.
- *Part D.* The robust model of part D puts a t law on the whole error, and the text had called it a random-effects model with t laws.
- *Code.* A stopped run goes on only with the same code and the same version of R, and the verdict names both. A failed fit in part D is now counted. The verdict prints the branch of rule 4.

After these changes the new code was tested with small pilots: three in 47 cells, and one with 2 blocks in every cell of the design. A cell had 200 programs in parts B and F, 4 in part C and 10 in part E. The seeds were not those of the full run. The printouts were read. These changes came after the first of them:

- Rule 6c was corrected (above).
- The text of rule 4 for two commitments can now also favor the log score. It had named the CRPS only.
- Rule 7b also gives its answer by the mean error alone.
- Parts C and E became smaller, because the pilots took longer than planned.

These outcomes could be seen, so they are no surprise in the full run: `pit_interpretation` blames a right theory in about half of the programs with `few` and tau .25 (.53 with 20 studies), and in .36 with skewness 2; `coverage_wide` warns about a right theory in up to .72; with extreme results the size of the CRPS skill against the reference is less sure than that of the log skill; and weights by sample size have no larger mean error than Fisher z in the four cells with small samples.

The final code then ran once more from an empty folder. All gates passed. The largest deviation of gate 2 was 2.16 Monte Carlo SEs, and 0 of the 92 programs of part C gave another finding than the fast code. A run from which some finished tasks had been deleted gave the same tables again, and a changed `run.R` was refused.

## What changed after a second reading

A second independent reader checked the repaired files on 2026-12-25, before the full run. No limit, cell, seed or number of programs was changed. The second reader wrote the rules again in other code and gave both versions made-up results of the full design. The words were the same in all sets. These points were repaired:

- *Rule 6d* was coded without Monte Carlo SEs, although the words above and condition C2 of sim8 ask for two. The code now follows the text.
- *Rule 6b.* The record printed the largest rate, but the text promises the largest rate that is still possible. It now prints both.
- *Rule 4.* The verdict names the cells in which the skill of `wrong` is above 0. If the third shape favors the other score, the advice now names it.
- *Rules 5 and 7b* did not say what their design decides: the CRPS test cannot lose .05 of power with normal effects, and no reference on raw r can be expected to come within .02 of the log score of Fisher z in all four cells.
- *Rule 6a* did not say that the control of the correlations has other SEs.
- *Rule 3b* would have given the reason for the CRPS to the log score as well. By statement 2 that reason is wrong there.
- *As normal effects* had claimed that a fault is not due to the shape. It means only that this is not shown.
- *Statement 3.* The loss by the CRPS is a share of the CRPS of the true distribution. The head of the table had called it a number in units of sigma.
- *Code.* The check for changed code now also sees `run.R` when its path has a blank, and the verdict counts missing rates.

For these checks the second reader ran small simulations with other seeds and saw two more outcomes. With 10,000 programs per cell, weights by sample size had a mean error between -.004 and 0 in r in the four cells with small samples, and Fisher z had -.002 to .003. In the cell with r .50 and tau .10 the difference was close to what rule 7b can see, so its word for the mean error can go either way. `founder_deviation` had the rates given in rule 6a.

The repaired code ran again from an empty folder, with the seeds of the pilots. All gates passed, and all result tables were the same as before. A run that was stopped by force in part B went on and gave the same tables again.

## Running it

From the repository root, with an output folder outside the repository:

```
SIM17_WORKERS=2 Rscript studies/sim17-distributions/run.R OUT
```

The run takes about 8,700 to 9,900 seconds of processor time, estimated from the pilots on a busy computer: gates 230, part A 80, part B 2,100, part C 2,300, part D 190, part E 3,600 to 4,800, part F 170. A second measurement, while other programs used the processors, gave about 14,500 seconds. A stopped run goes on where it was, but only if neither this script nor the package nor R has changed. Do not edit `run.R` while it runs. `SIM17_TRY=2` runs a small test with other seeds. `verdict.txt` holds the gates, all tables that the rules need, and the record.
