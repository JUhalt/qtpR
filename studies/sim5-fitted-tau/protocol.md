# sim5-fitted-tau. Does the default tau work in small relations? Protocol

Written 2026-12-21, before any run of the compared procedures in this design. Register rows PRG-019 (`tau = "relation"` is the default), PRG-020 (the DerSimonian-Laird estimator) and PRG-021 (the fallback); issue 46.

## 1. The question

`qtp()` estimates the between-study SD (tau) of each relation from that relation's own rows, and uses it in the predictive distributions of the commitment and of the reference forecaster. The validation simulation (`studies/sim2-validation`) used this default with tau estimated from the data, and it was well calibrated: coverage .950, mean z^2 1.001. Its relations had many rows. **How many usable rows does a relation need before the default is calibrated, and does an alternative work with fewer?**

This matters for real sheets: 22 of the 35 scored relations of the bundled TPB sheet have fewer than five usable rows. They hold 32 of its 264 scored rows.

## 2. What was known before

Exploratory checks of 2026-12-11 (small, not pre-registered) had shown two things about the default:

- A benchmark taken from the relation's own first row covers too often: 1.000 at two and three rows, .983 to .993 at five, .955 to .971 at ten. At two rows this follows from the algebra, whatever the data are, because the benchmark's distance from the only test sets tau.
- A commitment from outside the data covers too rarely when tau is large: .890 at two rows and .922 at three, with tau = .15.

So the default was expected to fail at small sizes. No number for the pooled procedures (POOL, P5, P10, M5) had been seen. The rule below was not adjusted to any of these figures.

## 3. Procedures compared

| Name | Tau of a relation |
|---|---|
| REL | the default: DerSimonian-Laird from the relation's own rows; the median of the other relations when it has fewer than two |
| PREQ | `tau = "prequential"`: the same from strictly earlier rows only |
| POOL | one value for all relations: the pooled within-relation moment estimate, sqrt(max(0, (sum Q - sum(k - 1)) / sum C)) |
| P5, P10 | REL for relations with at least 5 (10) usable rows, POOL for the smaller ones |
| M5 | REL for relations with at least 5 usable rows; for smaller ones the median of those estimates (REL when there are none) |
| TRUE | the true tau: the yardstick, not a candidate |

**Why pooling.** Textbook guidance on subgroups in meta-analysis prefers a pooled estimate of the between-study variance when subgroups hold few studies, since separate estimates are then imprecise (Borenstein, Hedges, Higgins and Rothstein, 2009, chapter on subgroup analyses; Borenstein and Higgins, 2013, Prevention Science, 14, 134-143). Relations of one program play the part of subgroups. The cut-offs 5 and 10 are design choices, and the test decides between them.

## 4. Programs

Estimates are normal: relation mean + N(0, tau_r^2) + N(0, se^2).

- **Even layouts.** Every relation has k rows, k in {2, 3, 5, 10, 20}. Programs have 4 or 12 relations. SEs are spread evenly over .5 to 1.5 times .02 or .08.
- **TPB layout.** The 35 scored relations of the release sheet (md5 2c77c69f21412861083a8e4d2a231774) with their years, SEs, sources, benchmarks and scored rows. Only the estimates are simulated.
- **Tau.** 0, .05, .10 or .15, either the same in every relation or varying (uniform from 0 to twice the value). Varying is the hard case for pooling.
- **Commitment.** `data`: the relation's first row is the benchmark (its SE and tau enter the predictive SD). `theory`: the true mean, stated from outside the data. The TPB layout has benchmarks from the data only.
- **Shift.** 0 or .10: the true mean of the later rows lies .10 below that of the benchmark or the theory's value. With a shift the commitment is wrong, so its coverage should fall; those cells do not decide calibration.

This gives 560 even cells and 14 TPB cells, each with 10,000 programs. All procedures score the same programs. Seeds are fixed by cell.

## 5. Measures

1. **Coverage** of the 95% predictive interval over scored rows, for the commitment and for the reference forecaster (rows with earlier evidence). Mean z^2 is reported.
2. **Skill error**: the mean absolute difference between a procedure's mean CRPS skill and that of TRUE in the same program. Log-score skill is reported.
3. **Reading**: how often the 95% interval of the skill (plus or minus 1.96 SE, clustered by source) lies on another side of zero than with TRUE. Reported.
4. **Detection** (shift .10): the commitment's coverage under each procedure beside TRUE. Reported.

## 6. Decision rule

**A cell passes** for a procedure when the coverage of both forecasters lies inside [.925, .975] by at least two Monte Carlo SEs. This is the interval the earlier studies of this package used for a nominal 95% (misses between .025 and .075; sim3, sim4). A value too near a bound to resolve counts as a failure (rule 4 of sim3: an unresolved comparison is never a warrant). Only cells with shift 0 decide.

**Smallest size.** For each procedure, k* is the smallest k in the grid such that all even cells pass at that size and every larger one. If none does, k* is "none".

**Record.**

- **W**: REL has k* = 2. The default is warranted at every size.
- **C-ALT**: some alternative has a smaller k* than REL, has no failing TPB cell that REL passes, and its skill error averaged over all even cells is not larger than REL's by more than two Monte Carlo SEs. The alternative with the smallest k* is proposed; ties go to the smaller skill error.
- **C-LIMIT**: otherwise. The default stays, with REL's k* as a documented minimum.

A change of default is the maintainer's decision in every case. For relations below the k* of the procedure in use, the package should not present coverage as evidence.

## 7. Checks on the code

`run.R check` recomputes programs from every layout with `qtp()` itself for REL, PREQ and supplied values of POOL, and compares coverage, mean skill and its SE with the fast engine to 1e-8. The full run does not start unless it passes. TRUE must pass in every deciding cell; if it does not, the run is void.

## 8. Not covered

Skewed or heavy-tailed effects, misstated SEs, selective publication, dependence between rows of different sources, estimators other than DerSimonian-Laird, and `qtp_reviews()`.

## 9. Files

`run.R` (modes `check` and `full`), `verdict.R` (applies section 6), `FREEZE.md` (commit and md5 sums). After the freeze these do not change; results and any deviation go to `report/`.
