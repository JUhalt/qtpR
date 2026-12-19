# SCO-016. Missing commitment uncertainty scored as an exact point prediction

Protocol of the simulation test.

- **History.** Sections 1 to 9 were first written on 2026-12-11, before any output of the simulation code was read. The protocol was completed on 2026-12-18. Two independent reviews of that version (statistics, code) followed. This version is the repair after those reviews. The last section, "Changes after review", lists what changed and why. The earlier version is in `before-repair/`.
- **What did not move.** The thresholds (.02 and 5%), the 3-MCSE convention, the data-generating process, the factors, the cells, the seeds and the procedures.
- **What moved.** The first deciding quantity is now the share of programs whose label changes. It is an upper bound of the change in balanced accuracy (section 7). The run is sequential: blocks of 50 programs per cell, at most 3 blocks (sections 7 and 10). The verdict and the proposed change are limited to commitments from outside the data (section 8). These changes rest on arguments from the design, given where they are made. No output of this simulation entered them. The reviewers' small runs on their own seeds had been seen (`NOTES.md`, section 2).
- **The register must follow.** The register's rule says "BA". The maintainer has to record the reading of section 7 in the register before the full run (`NOTES.md`, section 9).
- **Package state.** qtpR 0.0.1.9006. The code under `R/` has the fingerprint 87068dff677c124b48f2df42c2307fe0 (section 10). It is the code of commits a9ca985 and e0c31f2. The repository's commit of 2026-12-18, 5ae7789, changed no file under `R/`, `inst/extdata/` or `studies/`.

## 1. The default

**What the code does.**

- `qtp_accuracy()` has the argument `delta_se = 0` (`R/accuracy.R:37`).
- A missing `delta_se` is replaced by 0: `delta_se <- ifelse(is.na(delta_se), 0, delta_se)` (`R/accuracy.R:50`).
- `qtp()` applies the same rule before it calls `qtp_accuracy()`: `stated <- ifelse(is.na(d$delta_se), 0, d$delta_se)` (`R/program.R:519`). The commitment's predictive SD is then `sqrt(stated^2 + anchor_tau_share * tau^2)` (`R/program.R:520`), and it is passed on as `delta_se` (`R/program.R:521`).
- A sheet without a `delta_se` column gets one filled with `NA`, in `qtp_founders()` (`R/program.R:213`) and in `qtp_read()` (`R/workflow.R:185`).
- The same rule is in `score_rows()` (`R/tau-methods.R:137`), which `qtp_check()` uses to rescore a fit, and in the founder table of `qtp_check()` (`R/check.R:1357`).
- `qtp_compare()` has `predecessor_se = 0` and `revised_se = 0` and passes them to `qtp_accuracy()` (`R/checkpoints.R:147-148`), so an `NA` there also becomes 0.

**What the user gets.** The forecast for an observation is `N(delta, se^2 + u^2 + tau^2)`. With a blank `delta_se`, `u` is 0 unless the commitment was copied from a source in the data.

- Commitment from outside the data, or theory-derived (`anchor_tau_share` = 0): `u = 0`. The commitment is scored as exact.
- Commitment copied from a source in the data (`anchor_tau_share` = 1/k): `u = sqrt(tau^2 / k)`. Only the founding estimate's sampling error is lost.

**When a user meets it.**

- `qtp(commitment = "provided")` on a sheet with blank `delta_se` cells or no `delta_se` column.
- A direct call of `qtp_accuracy()` or `qtp_compare()` without the argument.
- Not with `commitment = "earliest"`: `qtp_founders()` computes `delta_se` there (`R/program.R:205`).

**What the package already says.**

- `qtp()` lists the blank cells among its issues, in a warning: "N scored row(s) have a blank delta_se: the accuracy scores treat their commitments as exact and no Bayes factor was computed (enter delta_se = 0 for exact predictions)" (`R/program.R:644-646`). The message is the same for theory-derived and empirical commitments.
- `qtp_accuracy()` and `qtp_compare()` are silent.
- The documentation tells users to "leave `delta_se` blank only for exact predictions" (`README.md:166`, `README.md:534`; `R/accuracy.R:19-20`; `R/program.R:414-416`).

**The opposite policy next door.** `qtp_hq()` has `delta_se = NA_real_` and returns a missing Bayes factor for a blank (`R/qtp.R:107`, `R/qtp.R:122-124`; register row SCO-008). One blank cell is thus read two ways.

**Bundled data.** `inst/extdata/tpb.csv` has 494 rows. Four have a blank `delta_se`. All four also have a blank `delta`, so they are not scored. None of the 324 scored rows uses the default (checked with `qtp(tpb, commitment = "provided")`; `dev/env.R`, `dev/repair-check.R`). The default therefore matters for user files, not for the bundled TPB results.

**Why it matters.** An empirical commitment always has uncertainty. Scoring it as exact makes the forecast too narrow. That lowers the log score and the coverage, inflates z², and can change the labels and the sign of skill that a user reports. No source supports the choice (register: warrant "none").

## 2. The question

When commitments have a true uncertainty `u` that the sheet does not state, how much does reading the blank as 0 change

1. the labels of the accuracy-core classification of programs (the register's "BA" criterion; section 7 says how it is read), and
2. the sign of a program's mean skill,

compared with scoring the same programs with `u` stated? And how do the alternatives (stop, warn, impute) compare?

## 3. Data-generating process

**Base.** The program generator of the earlier validation study, Study 2b: `studies/sim2-validation/R/generators.R` (`generate_program()`, `attach_commitments()`), described in `studies/sim2-validation/PROTOCOL-AMENDMENT.md`, sections 3.1 to 3.5. Its logic is copied into `run.R`. Everything below is from that source unless marked **new**.

**Program.**

- 6 core relations over 6 periods of 5 years (1990 to 2019).
- Scenarios M_scope, P2 and D3 add 6 relations. Each enters at period 3, 4 or 5 (uniform).
- Each period has one checkpoint, dated in the period's last year. With late frequency 3, periods 4 to 6 have three checkpoints, dated in years 3, 4 and 5 of the period.

**Primary samples.**

- Sample size n is uniform on [80, 600] (high precision) or [20, 120] (low). The sampling SE is s = 1/sqrt(n - 3).
- True effect of a sample: theta = mu_j(t) + N(0, tau²), with tau = .05 or .15. Estimate: y = theta + N(0, s²).
- The founding checkpoint of a relation brings k_f new samples: 10 (precise founder) or 3 (imprecise). Each later checkpoint brings 10 - round(10 × overlap) new samples, with overlap 0, .5 or .8 (more when fewer earlier samples exist than it would re-use).
- A sample's year is uniform between the start of its period and the year before its checkpoint.
- Core mu0: U(.10, .25) (small) or U(.30, .55) (large). New relations: U(.35, .50) (small) or U(.05, .20) (large).
- Drift (D1, D2, P3): mu_j(t) = mu0_j + dir_j × .30 × (t - entry_j)/5, with dir_j = ±1 at random.
- S1: the true effects of the founding samples are raised by .15.

**Commitments (new).** Every commitment is its scenario target plus an error:

> delta = target + u × eps, eps ~ N(0, 1), independent for every commitment version.

So the true SD of every commitment around its target is exactly `u`. This is the "true but unstated uncertainty" of the register. The honest `delta_se` is `u`.

This replaces the commitment errors of the frozen generator (theory: N(0, .02²) jitter with a stated SD of .05; benchmark: the founding checkpoint's DL estimate with its SE). The targets are the frozen generator's systematic values:

| Scenario | Scenario class | Commitments and their targets |
|---|---|---|
| M | maturing | Benchmark per core relation, dated at its founding checkpoint. Target: mu0. Never revised. |
| M_scope | maturing | As M. New relations get a benchmark at their own founding checkpoint. Target: their mu0. |
| P1 | progressive | Theory per core relation, dated 1989. Target mu0 ± .15. Prospective revisions after periods 2 and 4 to mu0 ± .08, then mu0 ± .02. |
| P2 | progressive | Core as M. New relations get a prospective theory commitment. Target: their mu0. |
| P3 | progressive | Benchmark, target mu0. A prospective revision after every period. Target: next period's mu. |
| S1 | stagnant | Benchmark. Target mu0 + .15 (the mean of its inflated founding samples). Never revised. |
| S2 | stagnant | Theory, target mu0 ± .15. Revisions after periods 2 and 4 flip the sign. |
| D1 | degenerative | Benchmark, target mu0. Never revised. mu drifts. |
| D2 | degenerative | Benchmark, target mu0. After periods 3, 4 and 5 the commitment is revised to the mean of the true means of the samples published up to the end of the previous period (**new**: the frozen generator used the DL pool of those samples, of which this is the target). mu drifts. |
| D3 | degenerative | Core as M. New relations get a prospective theory commitment. Target: mu0 ± .20, toward the core mean. |

- Benchmarks have `anchor_type = "historical"`. Theory commitments have `anchor_type = "theory_derived"`.
- A revision made after period t is dated at that period's last checkpoint. A row is scored against the latest commitment dated strictly before its year.
- In P3 the first revision carries the date of the founding checkpoint, as in the frozen generator. The benchmark of a P3 relation is therefore in force for no scored row. It enters only as the predecessor in the revision test. All scored rows of P1, S2 and P3 have theory commitments.

**The scenario class is a label of the targets, not a truth at u > 0.** The validation study defines the classes on the bias path `delta - mu`, with the constants eps = .03, floor = .05 and kappa = .10 (amendment, section 3.4). Here every commitment gets an error of SD `u`. At u = .05 to .20 that error is as large as the systematic biases that define the classes (.02, .08, .15, .20). Many realized programs then no longer belong to their scenario's class. Example: in P2 the six new commitments have target bias 0; at u = .20 their realized RMS bias is at least kappa = .10 with probability about .96, and such an extension is degenerative by the frozen definition.

- At u = 0 the commitments are their targets and the scenario class is the true class.
- At u > 0 no deciding quantity uses the scenario class as a truth (section 7). It is kept as a design factor and as the weight of the class-weighted mean.
- **Realized class (reported only).** `run.R` computes for every program and `u` its class by the frozen definitions (`studies/sim2-validation/R/metrics.R`, `latent_truth()`; `R/rules.R`, `latent_class()`), applied to the realized commitments: the calibrated version with stated SE = `u` at u > 0, the absolute version at u = 0. The share of programs whose realized class equals the scenario's class, and the share that is indeterminate, are printed by `verdict.R` (table S2).
- **Check of the port** (`dev/check-realized.R`; generation only, nothing scored, development seed): `realized_class()` of `run.R` equals the frozen functions in 3,840 of 3,840 evaluations. On those 960 programs the realized class equals the scenario class in every scenario at u = 0, and at u = .20 in fewer than 35% of the programs of P1, P2, S1, S2 and D2. This is a property of the generator. No procedure is involved.

**Sheet scored.** The study-level sheet of the validation study (`studies/sim2-validation/R/metrics.R`, `study_rows()`, `score_study()`): one row per primary sample; `source_id` is the sample ID; a benchmark's `anchor_id` is `external_<checkpoint>`. The commitments are therefore outside the rows, and `anchor_tau_share` is 0 in every row. `run.R` checks this in every program. This is the layout in which the default has its full effect (u = 0).

**What this layout represents, and what it does not.**

- A user who enters commitments from theory or from publications outside the sheet, and leaves `delta_se` blank, has exactly this sheet.
- The layout does not occur among the scored rows of the bundled data: all 324 scored rows of `inst/extdata/tpb.csv` have `anchor_tau_share` = 1 (`dev/repair-check.R`). There a blank `delta_se` would lose only the stated SE, not the heterogeneity share. That layout is not simulated. The verdict does not cover it (section 8).
- What the default drops is the stated `delta_se`. In `tpb.csv` the stated `delta_se` of the scored rows has median .015, 95th percentile .043 and maximum .074. Over all rows that have one: median .015, 95th percentile .056, maximum .110. The register fixed the levels of `u`. Against these figures, u = .05 is a large stated SE, u = .10 is larger than any scored row's, and u = .20 is far outside. No simulation parameter is taken from the TPB data.

**Known true values.** mu_j(t), tau, s, the targets and `u` are set by the generator. The realized bias path, and with it the realized class, follows from them.

**Checks of the generator** (`dev/check-generator.R`; generation only, qtpR not loaded).

- Every line of the table above, the sample process and the rule for the commitment in force are asserted on 120 generated programs.
- With the true tau, the standardized error of scenario M has mean square 1 and 95% coverage .95, within 4 Monte Carlo standard errors, in two conditions: at u = 0 with commitment SD 0 (the default is then right), and at each u > 0 with commitment SD u (the reference procedure is the honest one). Four MCSE is the tolerance of the validation study for analytic expectations (amendment, section 8, item 3).

## 4. Factors and cells

| Factor | Levels | Source |
|---|---|---|
| scenario | M, M_scope, P1, P2, P3, S1, S2, D1, D2, D3 | sim2, Study 2b main scenarios |
| founder | precise (k_f = 10), imprecise (k_f = 3) | sim2 |
| magnitude | small, large | sim2 |
| precision | high, low | sim2 |
| tau | .05, .15 | sim2 |
| late frequency | 1, 3 | sim2 |
| overlap | 0, .5, .8 | sim2 |
| u | 0, .05, .10, .20 | register |

- 10 × 96 × 4 = **3,840 cells**. The 960 scenario × factor combinations are the Study 2b grid (`studies/sim2-validation/R/design.R`, `grid_2b()`).
- **Programs per cell: blocks of 50, at most 3 blocks.** The first block is the full run. A further block is run only when the rule of section 7 says so. One block is 192,000 program-by-u evaluations of 48,000 distinct programs. At the cap a cell has 150 programs.
- **Common random numbers.** The four `u` levels of one scenario × factor combination use the same samples and the same `eps`. Cells at different `u` are therefore not independent. Every deciding quantity is computed within one `u` level, where all cells are independent.
- **u = 0 is the null condition.** The commitments are exact, so reading a blank as 0 is right. There the default and the reference must give identical numbers (section 7, validity checks). That the default's forecast is calibrated there is checked with the true tau (section 3, checks of the generator).

**Monte Carlo standard error (MCSE) of the deciding quantities.** These are bounds from the design, not from results. n is the number of programs per cell at a look.

| Quantity | Set | Cells per u (per class) | Largest MCSE when the true value is at the threshold | 3 MCSE at n = 50 | at n = 100 | at n = 150 | Largest possible MCSE at n = 50, any value |
|---|---|---|---|---|---|---|---|
| L, label-change share | A | 960 (192, 288, 192, 288) | .0050 / √n | .0021 | .0015 | .0012 | .0023 |
| L, label-change share | B | 480 (192, 96, 192) | .0081 / √n | .0034 | .0024 | .0020 | .0034 |
| Flip share | A | 960 | .0070 / √n | .0030 | .0021 | .0017 | .0023 |
| Flip share | B | 480 | .0099 / √n | .0042 | .0030 | .0024 | .0032 |

- A label-change or flip indicator is 0 or 1. With share p in a cell its standard error is √(p(1 - p)/n).
- "At the threshold": the allocation of the change over cells that gives the largest MCSE while the quantity equals its threshold. For L in set B, all change sits in the 96 cells of S1, each with share .06. For L in set A, it sits in the two classes of 192 cells, each cell with share .04. For a flip share, every cell has share .05.
- "Largest possible": every cell has share .5.
- The band in which a quantity stays unresolved is 3 MCSE on each side of its threshold (section 7).

**The flip quantities have almost no power in this design.** A program's mean skill is a mean over about 100 to 1,300 scored rows against a cumulative pool. It is far from zero in most programs, under both procedures. Its sign therefore rarely changes even when its size changes. The 12 flip quantities are expected to be far below .05. They are kept because the register names them. A value below .05 says nothing about the size of the default's effect on skill. That size is reported by the paired change in mean skill (section 6).

## 5. Procedures compared

All procedures score the same program with the same commitments `delta`. They differ only in the `delta_se` the scoring sees.

| Name | `delta_se` seen by the scoring |
|---|---|
| **ref** (reference) | `u` for every commitment: the true uncertainty is stated. |
| **zero** (the default under test) | Blank for every commitment. The package reads it as 0. |
| **tau** (NA → imputed, relation's tau) | Blank non-theory commitments get the relation's tau as `qtp()` estimates it (`tau = "relation"`, DerSimonian-Laird). Theory commitments stay blank (read as 0). |
| **fse** (NA → imputed, founding SE) | Blank non-theory commitments get the SE of the relation's founding estimate in the sheet, by the package's own rule for `commitment = "earliest"`: the inverse-variance SE of the relation's estimates in its earliest year (`R/program.R:192-205`). Theory commitments stay blank. |
| **stop** (NA → error) | No scores. It enters as a count: a program is stopped if at least one scored row has a non-theory commitment with a blank `delta_se`. For stopped programs we report how often the default's result differed from the reference result (label changed, or sign of mean log or CRPS skill changed). For programs it does not stop, its result is that of **zero**. |
| **warn** (NA → warning) | The scores are those of **zero**, because a warning changes no number. It has no separate metric. `run.R` records whether `qtp()` raised its existing blank-`delta_se` issue in every program. |

The two imputations apply to non-theory commitments only, because the register's consequence concerns them and because neither tau nor a founding SE describes the uncertainty of a theory value.

**The two imputations are fixed proxies.** In this generator the commitment error is drawn independently of the founding samples and of tau. The relation's tau and the earliest-year SE are therefore unrelated to the true `u` by construction. Neither can be right except by accident. The tables for **tau** and **fse** show what two fixed numbers do to labels and signs at four known values of `u`. They cannot show which remedy suits a real sheet, and they do not inform the choice among stop, warn and impute. The register's "founding SE" is the natural imputation when the commitment is the founding estimate; this generator has no such commitment.

**Note on stop.** In this design every `delta_se` is blank. A program is therefore stopped exactly when it has a scored row with a non-theory commitment: always in M, M_scope, P2, S1, D1, D2 and D3, never in P1, S2 and P3 (section 3).

**Note on tau.** For a commitment copied from one source in the data, the default already gives `u = tau` (section 1). The **tau** procedure is numerically what the default does in that layout. Its row selection is not that layout's.

**How the scores are computed.**

- Every program is fitted once with `qtp(sheet, commitment = "provided", holdout = "later")` on the blank sheet (commitments at u = .10). `tau = "relation"` and `reference = "cumulative"` are the package defaults. This call gives the rows that count as tests, tau, and the reference forecast. None of these depends on the commitments' values or `delta_se`.
- **`holdout = "later"` is not the package default.** The default is `"source"`. "later" is the holdout of the validation study's study-level scoring. The two differ only for rows dated in the anchor year of their commitment, which "source" scores and "later" does not: 0.2% of the rows (768 against 328,550 scored rows in 960 generated programs; `dev/check-realized.R`).
- For each `u` and procedure, the accuracy scores come from `qtp_accuracy(estimate, se, delta, delta_se, tau)`, the exported function in which the default lives. Under **zero** it receives `NA` and applies `R/accuracy.R:50`. Skill is the difference from the reference scores of the fit, as in `qtp()`.
- **Full-package check.** For the first program of every scenario × factor combination, every `u` and procedure is also computed through `qtp()` on the sheet with that `delta_se` column, and `qtp_aggregate()` for the program and for each relation. There the blank goes through `R/program.R:519`. The two routes must agree to 1e-9 with identical missing-value patterns (the tolerance of the validation study, amendment section 8). In every program, the `qtp()` fit of the blank sheet must equal `qtp_accuracy()` called with `delta_se = NA` and with `delta_se` omitted.

**Classification.** The primary accuracy-core rule of the validation study: bias variant, a priori thresholds g = .05, c = .5, b_N = .10, s_N = 0, s_A = .01, r = 1.96 (`studies/sim2-validation/R/rules.R`, `rule_ac()`, `AC_APRIORI`; amendment section 4.4). It is the study's rule, not a function of the package: no user obtains these labels from qtpR. The labels stand for a classification that a user builds on the package's scores. Its features come from the study-level rows under holdout "later" (`metrics.R`, `score_study()`):

- the change in noise-corrected RMS bias between periods 2-3 and 5-6;
- late mean z² minus 1;
- late CRPS skill;
- the share of prospective revisions and the t statistic of their CRPS gain (`qtp_compare()`, clustered by relation; the predecessor's and the revision's `delta_se` are those of the procedure);
- for prospective new relations, their noise-corrected bias and their CRPS skill against the naive domain forecast.

The bias weights are 1/`pred_sd`², the package's predictive variance. This equals the frozen formula 1/(s² + tau² + commitment SD²).

## 6. Metrics

**Primary (used by the decision rule).** All compare **zero** with **ref** on the same programs, at one level of `u`. None needs a true class.

- **L, the label-change share.** In a cell: the share of programs whose label under **zero** differs from their label under **ref** ("unclassified" is a label). L is the mean over classes of the mean over the class's cells. These are the weights of the validation study's balanced accuracy with equal cell weights (amendment, sections 5.1 and 7). L is an upper bound of the absolute change in BA with those weights, against any truth (section 7).
- **Sign flips of mean log-score skill.** Share of programs in which the mean `skill_log` over the scored rows is positive under one of **zero** and **ref** and not positive under the other. Unweighted mean over cells.
- **Sign flips of mean CRPS skill.** The same for `skill_crps`.

Mean skill is the program-level mean that `qtp_aggregate()` reports: over the included rows that have a reference forecast.

Each is computed for two sets of programs:

- **A, all scenarios** (960 cells per `u`; four classes).
- **B, benchmark-only scenarios** M, M_scope, S1, D1, D2 (480 cells per `u`; three classes: maturing, stagnant, degenerative). Every commitment in these programs is non-theory. This is the "metadata-silent subset" of the validation study.

**Secondary (reported, not used by the rule).** All are in `cells.csv`; `verdict.R` prints tables S1 to S8 once the rule is decided. Their readings are fixed here.

- **Size of the effect on skill.** The paired change in a program's mean log-score skill and mean CRPS skill (**zero** minus **ref**), with MCSE, at every `u`, for sets A and B. A change larger than 3 MCSE in absolute value is marked. The sentence "skill is unaffected" may be written only where this change is within 3 MCSE of 0. A flip share below .05 is never reported as "skill unaffected".
- **Relation-level flip share.** For each program, the share of its relations whose mean skill (as `qtp_aggregate(fit, "relation")` reports it) changes sign between **zero** and **ref**; mean over programs. A relation's mean is over fewer rows than the program's, so its sign can move where the program's does not.
- **Coverage of the 95% interval by scenario,** and its paired change. The target is .95 only where commitments are unbiased: scenarios M and M_scope. The table names them. Pooled coverage over a set is not printed, because the sets pool biased scenarios.
- **The scenario class as a truth.** Per scenario and `u`: the share of programs whose realized class equals the scenario's class, and the share that is indeterminate (section 3).
- **BA against the scenario classes,** per-class recall, and their signed changes. At u > 0 this is not a measure of accuracy, because many programs do not belong to their scenario's class. A change of either sign cannot be read as "the default is harmless" or "the default helps". It is printed with that caveat for continuity with the validation study.
- The label-change share by scenario. The label counts of every procedure.
- The three primary quantities for **tau** and **fse** against **ref**, at every `u` including 0, as fixed proxies (section 5).
- Mean z², mean log score, mean CRPS and mean skills of every procedure, and the share of programs with positive mean skill.
- For **stop**: the share of programs stopped; the shares stopped with and without a different result; the share not stopped but affected.
- The primary quantities by scenario and by level of every factor.
- Software checks: the null check, the full-package check, the direct check, the warning check.

## 7. Decision rule

**The register's rule, quoted:**

> Decision: if NA -> 0 changes BA by more than .02 or flips the sign of mean skill in more than 5% of programs, require delta_se for non-theory commitments (or warn) instead of defaulting to 0.

**Why "changes BA" is read on the label-change share.** Two arguments from the design, each sufficient.

1. *No valid truth.* BA needs a true class per program. At u > 0 the scenario class is not that truth (section 3). The reference procedure itself cannot recover scenario classes that the realized programs no longer have. A change in BA against them compares two procedures with labels that are wrong for many programs.
2. *Cancellation.* The classification tells maturing from stagnant by late excess z² alone (above .5). Reading the commitment SD as 0 raises excess z² in every scenario: its expectation is about (b² + u²)/(s² + tau²) under **zero**, against b²/(s² + tau² + u²) under **ref**, where b is the systematic bias. Programs of M and M_scope therefore move to "stagnant" (a loss of recall), while programs of S1 and S2 that **ref** calls maturing are called "stagnant" (a gain). |ΔBA| is the residual of these opposite flows. It depends on the class weights, not on the size of the default's effect. It can be near 0 while half of all labels change, and it can exceed .02 because BA went up.

*The bound.* In a cell, the difference in recall between two procedures is a mean of per-program terms that are 0 unless the label changes. So its absolute value is at most the cell's label-change share. Summing with the BA weights: **|ΔBA| ≤ L**, for the scenario classes, for the realized classes and for any other truth, with the same weights. The change in any single class's recall is at most that class's mean label-change share.

*Consequences of this reading.*

- If L is at most .02, the default cannot change BA by more than .02 against any truth. "Not triggered" on L is therefore at least as strong as the register asks.
- If L is above .02, the default changes the labels of more than 2% of programs (class-weighted). BA against a valid truth may change by less. The reading is therefore stricter than the register's words. It is listed among the tightenings below.
- A realized-truth BA was considered and not used: realized classes have random sizes, and some are nearly empty (section 3: almost no program of S1 stays stagnant at u = .20), so its MCSE would not support a 3-MCSE test, and the cancellation would remain.

**Operational form.**

*Deciding quantities.* For each `u` in {.05, .10, .20} and each set of programs (A, B):

1. L, the label-change share, threshold **.02**;
2. the flip share of mean log-score skill, threshold **.05**;
3. the flip share of mean CRPS skill, threshold **.05**.

That is 3 × 2 × 3 = 18 quantities. All are computed from `cells.csv` of a full run.

*Estimators and MCSE.* With cells c of class k (C_k cells, K classes), per-cell label-change share p_c and flip share f_c, each with standard error se_c (SD of the per-program indicator over √n):

- L = (1/K) Σ_k (1/C_k) Σ_c p_c, with MCSE (1/K) √( Σ_k (1/C_k²) Σ_c se_c² ).
- Flip share = (1/C) Σ_c f_c, with MCSE √(Σ_c se_c²) / C.

Equal cell weights and the root-sum-of-squares MCSE are the convention of the validation study (amendment, sections 1 and 7).

*How Monte Carlo error enters.* A quantity q with MCSE m and threshold h is

- **above** if q - 3m > h;
- **below** if q + 3m ≤ h;
- **unresolved** otherwise.

Three MCSEs is the convention of the validation study's supplement for calling a difference real (`SUPPLEMENT-REVIEWS-ARM.md`, section 4, rules R2 and R5).

*Looks.* The run is made in blocks of 50 programs per cell. Block k of a cell holds its programs (k - 1) × 50 + 1 to k × 50: the next substreams of the same streams. Look k uses blocks 1 to k of every cell. There are at most **3 looks** (150 programs per cell). The rule is applied at look 1, and at a later look only if every earlier look ended without a verdict.

| At look k | Outcome | What follows |
|---|---|---|
| At least one of the 18 quantities is **above** | **TRIGGERED** (final) | Require `delta_se` for non-theory commitments (or warn) instead of defaulting to 0, within the scope of section 8. |
| All 18 are **below** | **NOT TRIGGERED** (final) | The default stays. This simulation becomes its warrant, within the limits of sections 8 and 9. |
| None is above, at least one is **unresolved**, k < 3 | **No verdict yet** | Block k + 1 is added to every cell (`run.R --blocks=k+1`, same folder), and the rule is applied at look k + 1. Nothing else is read from the run in between: `verdict.R` prints no secondary table. |
| None is above, at least one is **unresolved**, k = 3 | **NOT SHOWN HARMLESS (unresolved at the cap)** | The same consequence as TRIGGERED. The default was not shown to stay below the thresholds, so it does not count as warranted. The output names the unresolved quantities and says that the verdict rests on Monte Carlo error. |

- **The first decisive look is final.** `verdict.R` reads the looks in order and stops at the first that gives TRIGGERED or NOT TRIGGERED. Looks after it are ignored and reported as ignored. Running more blocks than the rule asked for cannot change a verdict.
- **Why 50 and 3.** The block size comes from run time (section 10). The cap comes from a precision target fixed in advance: at the cap, 3 MCSE of every deciding quantity whose true value is at its threshold is at most one tenth of the threshold, in the largest case of section 4. For L in set B this needs 3 × .0081 / √n ≤ .002, so n ≥ 147; three blocks of 50 give 150. The flip shares need far less.
- **Error rates with three looks.** The 3-MCSE boundary is not adjusted for the number of looks. For a quantity whose true value is exactly at its threshold, the chance of a wrong "above" (or of a wrong "below") is about .0013 at one look and at most .004 over three looks. Over 18 such quantities it is at most .07. For true values away from the thresholds it is smaller. This is stated, not corrected.
- **Mixed results across `u`, sets or metrics** need no judgment: one quantity above its threshold triggers the rule. `verdict.R` prints which levels of `u`, which sets and which criteria are above, so that the role of each can be seen.
- **Mixed results across cells inside a set** do not enter the verdict. The verdict uses the pooled quantities. Results by scenario and by factor level are printed. If the verdict is NOT TRIGGERED and a scenario's or a factor level's quantity is above its threshold by the same 3-MCSE test, it is listed as a limitation of the verdict, as the validation study does for a factor level outside its band (supplement, rule R1).
- `verdict.R` also prints the literal reading (point estimates against the thresholds, without MCSE) at the deciding look and says whether it agrees.

**Where this is stricter than the register's words.** The maintainer accepts or rejects each point before the full run (`NOTES.md`, section 9). A rejected point is changed in this section and in `verdict.R` before the freeze. Nothing is changed after the run.

1. "Changes BA by more than .02" is read on L, which is at least |ΔBA|. Reason: the two arguments above.
2. Harm at any one of the three levels of `u` triggers, also at u = .20 alone. Reason: the default applies to every blank cell whatever the true `u`. `verdict.R` says so when only u = .20 is above.
3. Set B is added to set A, and either triggers. Reason: the register's consequence names non-theory commitments, which set B isolates. If only set A is above, `verdict.R` says that the harm comes through theory-derived commitments, which the consequence does not cover.
4. "Mean skill" is read as two metrics, log-score skill and CRPS skill, and either triggers. Reason: the package reports both.
5. Unresolved at the cap counts as "not shown harmless", with the consequence of TRIGGERED. Reason: the default has no other warrant (register: "none"). The literal reading, which ignores Monte Carlo error, is printed next to it.

**Validity checks.** A failure makes the run invalid; no verdict is given (exit status 2). A missing value fails its check.

1. **Frozen code.** Every row carries the design version, the fingerprint of the package code and the md5 of `run.R` that `FREEZE.txt` records, and `verdict.R` itself has the md5 that `FREEZE.txt` records (section 10).
2. **Full run.** Every row has `mode = full` (otherwise `verdict.R` stops before any check, exit status 1) and the base seed of the full run. The looks are 1 to B with B at most 3. Every look holds each of the 3,840 cells exactly once, with 50 programs per block.
3. **Design.** The factor levels, class and family of every cell equal the design grid of section 4.
4. **Null check.** In every cell with u = 0, **zero** and **ref** give identical labels and identical program statistics (maximum absolute difference exactly 0).
5. **Full-package check.** In every cell the two computing routes agree to 1e-9 with identical missing-value patterns, on at least one program.
6. **Direct check.** In every cell, `qtp()` on the blank sheet equals `qtp_accuracy()` with `delta_se = NA` and with `delta_se` omitted, to 1e-12, and `anchor_tau_share` is 0 in every row.
7. **Defined values.** A mean skill is defined in every program, and every deciding value and its MCSE is present and lies in [0, 1].

**After an invalid run.** The defect is found and fixed. If `run.R`, `verdict.R` or the package changed, the freeze is renewed and recorded again. All cells are then run again with the same base seed, 4160160, in a new folder. The invalid run, its failed check and the fix are reported with the result.

## 8. What each outcome would change

This is a proposal. The maintainer decides.

**Scope of every verdict.** The simulation covers one layout: commitments from outside the data (`anchor_tau_share` = 0), all with a blank `delta_se`, at `u` up to .20, in the design of section 3. The verdict, the proposed change and the warrant are limited to that layout. For commitments copied from a source in the data the default keeps the heterogeneity share. That layout, which is the one in the bundled TPB data, was not simulated, and this test says nothing about it.

**TRIGGERED, or NOT SHOWN HARMLESS at the cap.**

- `qtp()`: a blank `delta_se` on a scored row whose `anchor_type` is not `"theory_derived"` and whose `anchor_tau_share` is 0 is no longer read as 0 silently.
- **What discharges the verdict.** One of two forms, and nothing less:
  - *require*: stop with an error that names the rows and says how to fix them (enter the SE; enter 0 to assert an exact value); or
  - *dedicated warning*: keep scoring, but raise a warning of its own for exactly these rows, separate from the general issue list, and mark the rows in `fit$rows`.
- **What does not discharge it.** The existing issue line (`R/program.R:644-646`). It is the present behavior, it is the same for all commitment types, and the simulated **warn** procedure is numerically the default.
- **Which of the two forms.** The maintainer decides. The simulation cannot choose: it shows only how many programs a stop would hit (table S7). The tables for **tau** and **fse** do not bear on the choice (section 5).
- `qtp_accuracy()`: a direct call has no heterogeneity share, so a missing `delta_se` is always scored as exact. Remove the silent replacement: either return `NA` scores for a missing `delta_se` (the policy of `qtp_hq()`, SCO-008), or keep the replacement with a warning. Keep `delta_se = 0` as an explicit argument value for exact predictions.
- `score_rows()` (`R/tau-methods.R:137`), the founder table of `qtp_check()` (`R/check.R:1357`) and `qtp_compare()` follow the same policy.
- Documentation: `README.md:166` and `:534`, `?qtp`, `?qtp_accuracy`, the template.
- Register: SCO-016 warrant becomes own_simulation, for the new behavior and the scope above.
- If only set A is above or unresolved, the harm comes through theory-derived commitments. The register's consequence, which names non-theory commitments, would then not remove it. `verdict.R` prints this case. The maintainer decides whether the requirement should also cover theory-derived commitments.

**NOT TRIGGERED.**

- No code change. The register records this simulation as the warrant of SCO-016 (own_simulation), for the scope above.
- The documentation keeps its present advice. The existing warning stays.
- The report states the paired changes in mean skill and in the coverage of M and M_scope next to the verdict (section 6). "Not triggered" does not mean that scores are unaffected.

**No verdict yet.** Nothing changes. The next block is run.

**Run invalid.** Nothing changes. The failed check is a defect of `run.R` or of the package and is handled as section 7 says.

## 9. Limits

- **One layout.** Commitments from outside the data only (`anchor_tau_share` = 0). The layout of the bundled data, commitments copied from a source in the data, is not simulated (section 8).
- **No truth for BA at u > 0.** The scenario classes are not the classes of the realized programs. The deciding quantity is the label-change share. It bounds the change in BA from above; it does not say whether a changed label became better or worse.
- **The register's criterion is read more strictly than its words** in five ways (section 7). The register row has to be updated to match before the run.
- **The flip criterion has almost no power here** (section 4). A flip share below .05 does not show that skill is unaffected.
- **The class "maturing" has a calibration clause.** The classification tells maturing from stagnant by excess z². A blank read as 0 raises z² whenever u > 0. A change of labels at large `u` is therefore expected from the design. The test measures how large it is at each `u`, against the register's threshold.
- **Classes are generative.** Agreement with them in simulation does not show that the classification works on real programs (validation study, amendment section 9, limit 8). The classification is the study's rule, not a package function.
- **One classification rule.** Only the primary accuracy-core rule (bias variant, a priori thresholds) is used.
- **All or nothing.** Every commitment of a program has the same `u`, and every `delta_se` is blank. Sheets with some stated and some blank cells are not simulated.
- **Theory commitments carry `u` too.** In set A the default is also wrong for theory-derived commitments, which the register's consequence does not cover. Set B isolates the non-theory case.
- **The reference is the scoring with the true `u`.** In real data `u` is unknown. **tau** and **fse** are fixed proxies unrelated to `u` by construction; the test cannot rank remedies for a real sheet.
- **Benchmarks are independent of the founding samples.** In the validation study a benchmark was the founding checkpoint's estimate. Here its error is drawn separately, so that its SD is exactly `u`.
- **Levels of `u`.** u = .10 and u = .20 are larger than any stated `delta_se` of a scored row in the bundled data (section 3). The register fixed them.
- **Holdout.** `holdout = "later"`, not the package default "source"; the two differ in 0.2% of the rows (section 5).
- **Sequential looks.** Up to three looks with an unadjusted 3-MCSE boundary (section 7).
- **Model.** Normal errors, DerSimonian-Laird tau, study-level sheets with about 100 to 1,300 rows. Meta-level sheets such as TPB are not simulated.
- **Not tested.** `qtp_reviews()` reads a blank SE of a theory row as 0 (`R/reviews.R:1027`). The flags of `qtp_check()`. The Bayes-factor series: register row SCO-008 proposes to add it under "skip" to this test. That is not done; with a blank `delta_se` no row has a Bayes factor, which `run.R` counts and does not analyze. SCO-008's interaction test stays open.
- **The thresholds are the register's.** The test does not show that .02 and 5% are the right sizes for "material".
- **Sign only.** A flip counts whatever the size of the mean skill. Changes in size are reported as secondary means.
- **Across `u`.** Cells at different `u` share random numbers. Comparisons across `u` are descriptive.

## 10. Run plan

**Block size (fixed before the pilot of the repaired code).**

- *Rule.* The largest multiple of 10, at most 80, for which one block is projected to take at most 4.0 hours on 10 cores.
- *Projection.* For each of the pilot's 10 scenario × factor combinations: the worker seconds per program, all programs of the unit included, without the full-package check; the seconds of the full-package check; the number of sheet rows. Time is projected to the 960 combinations through their sheet rows (the pilot's sheets are smaller than the grid's: 313 against 379 rows on average), in two forms: a least-squares line, and seconds proportional to rows. The larger total counts. Wall hours = worker hours / 10 × 2.0 + 5 minutes (`dev/projection.R`).
- *The factor 2.0.* The machine has a 13th Gen Intel Core i5-1334U: 10 cores, of which 2 are performance cores and 8 are efficiency cores, 12 logical. A pilot uses 2 workers. Ten workers will not each run at a pilot worker's speed. The factor is the product of 1.22 for sustained load, measured on this machine (an earlier full run of the validation study took 4.4 hours by its own per-program times against 3.6 hours projected from a short run, both with 9 workers), and about 1.6 for going from 2 workers to 10 on this chip, which is not measured (range considered: 1.4 to 1.8).
- *Applied* to the timings that existed before the repaired code was run (the first version's pilot and the code reviewer's pilot, 0.93 and 0.98 worker seconds per program): 3.7 and 3.9 hours for 50 programs, 4.3 and 4.5 hours for 60. **Block size: 50.**
- *Not revised afterwards.* The pilot of the repaired code ran faster (below). The block size stays 50: the speed of this machine varied by a factor of 1.8 between pilots of the same day, and the slower timings are the safe ones.
- *History.* The first version set 80 programs per cell. That number was written on 2026-12-11 before any timing, and the timing rule that then yielded 80 instead of 70 was adjusted after timings had been seen (`before-repair/NOTES.md`, section 7). It is replaced by this rule, the cap of section 7 and the maintainer's decision (`NOTES.md`, section 9).

**Pilot.** 40 cells (one factor combination per scenario, all four `u`), 4 programs per cell and block, base seed 9160160, 2 cores. Its numbers decide nothing; `verdict.R` refuses them.

**Measured (2026-12-18, repaired code, 2 cores, `pilot2/`).** 71 seconds of wall time for 40 cells × 4 programs. 78 worker seconds: 57 in the full-package check and 21 for the 40 programs (0.52 seconds per program).

**Projected run time on 10 cores.**

| | By the earlier pilots (0.93 to 0.98 s per program) | By `pilot2` (0.52 s per program) |
|---|---|---|
| Block 1 (the full run) | 3.7 to 3.9 hours | 2.1 hours |
| Each further block (no full-package check) | 3.1 to 3.3 hours | 1.8 hours |
| All three blocks, if the rule asks for them | about 10 hours | about 5.7 hours |

- The planning figure for the full run is **3.8 hours**. With the factor between 1.7 and 2.2 the range of the first column is 3.2 to 4.2 hours.
- A run that is stopped can be resumed: the same command skips the cells and blocks that are done.

**Freeze.** Before the full run, `freeze.R` writes `FREEZE.txt` next to `run.R`: the design version, the block size and the cap, the md5 sums of `protocol.md`, `run.R`, `verdict.R` and `crosscheck.R`, the package version, the commit and the fingerprint of the package code (the md5 of the md5 sums of `R/*.R` in file-name order).

- The maintainer records the content of `FREEZE.txt` in the repository or the register before the run. That record shows later that the rule did not change after the run.
- `run.R --mode=full` stops unless `run.R`, the package code under `--repo` and the design version match `FREEZE.txt`.
- Every row of `cells.csv` carries the design version, the fingerprint and the md5 of `run.R`. `verdict.R` gives a verdict only if they match `FREEZE.txt` and if its own md5 matches. It prints them, and whether `protocol.md` is the frozen one.

**Seeds.** L'Ecuyer-CMRG. The stream of a scenario × factor combination is `nextRNGStream()` applied that many times to `set.seed(base seed)`. Program b uses the b-th substream, whatever the block. A cell, a block and a single program can be regenerated alone. Full run: base seed 4160160. Pilot: 9160160.

**Files read.** `run.R` loads the package from `--repo`. For the manifest it reads the package's `DESCRIPTION` (version), the md5 sums of its `R/*.R` files and, through read-only git commands, its commit. It reads nothing else from the repository and writes only under `--out`.

**One folder, one run.** `--out` holds one mode, one base seed, one design, one block size, one package code and one `run.R`. An invocation that differs in any of these stops before it runs a cell.

**Commands.**

```
Rscript freeze.R --repo=<repo>
Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10
Rscript verdict.R --out=<out>
Rscript crosscheck.R --out=<out> --cells=3,2143,2998
```

- If `verdict.R` ends with "no verdict yet" (exit status 3), and only then: `Rscript run.R --repo=<repo> --out=<out> --mode=full --cores=10 --blocks=2`, then `verdict.R` again; the same with `--blocks=3` if it says so again.
- Exit status of `verdict.R`: 0 a verdict was given; 1 pilot output, no file or no freeze; 2 run invalid; 3 no verdict yet.
- `run.R ... --cells=<ids>` runs only the named cells (to rerun one cell alone, into a new folder).
- `crosscheck.R` recomputes the label-change share and the flip shares of the named cells with code that does not load the package (`NOTES.md`, section 6). It can be run on any cell of a full run.

**Output of `run.R`.** All of it is under `--out`, and every file carries the mode.

| File | Content |
|---|---|
| `cells/cell_NNNN_bK.rds` | One per cell and block, written when the block of the cell finishes: the per-program values, the header (design, mode, base seed, block size, package version, fingerprint of the package code, md5 of `run.R`), the block and its first program, the full-package check (block 1), the categories of issues and warnings, and timing. |
| `cells.csv` | One row per cell and look, 199 columns (below). Look k is computed from blocks 1 to k. Written when every cell of the mode has its first block; looks are added as blocks complete. It holds no timing: the same code, seed and blocks give the same file, byte for byte. |
| `timing.csv` | One row per cell and block: seconds of the unit of work, of its full-package check and per program, sheet rows, time finished. Not reproducible. |
| `warnings.csv` | The categories of issue lines that `qtp()` raised and of warnings raised anywhere else in a unit of work ("outside qtp(): ..."), with counts, and whether each is on the list of expected categories in `run.R`. |
| `manifest.txt` | Mode, design, counts, start and end, cores, every invocation with its status (an invocation that did not finish is listed as such), worker seconds, seed scheme, R and package versions, commit, fingerprint of the package code, md5 of `run.R`, the state of the freeze, the md5 of `cells.csv`, the built-in checks, the count of warnings outside `qtp()`, and any category that was not expected. |
| `sessionInfo.txt`, `progress.log`, `run-state.rds` | Session of the driver; one line per finished unit of work; the header and the list of invocations (recorded when an invocation starts, updated when it ends, written atomically). |

**Columns of `cells.csv`.** `<p>` is a procedure (ref, zero, tau, fse). `<a>` is a procedure compared with ref on the same programs (zero, tau, fse).

| Columns | Meaning |
|---|---|
| `mode`, `base_seed`, `look` | Run mode (pilot or full), its base seed, and the look (the row uses blocks 1 to `look`). |
| `cell`, `sc_cell`, `fcell` | Cell ID (1 to 3,840); scenario × factor combination (1 to 960); factor combination (1 to 96). `cell` = (`sc_cell` - 1) × 4 + the position of `u`. |
| `scenario`, `class`, `family`, `founder`, `magnitude`, `precision`, `tau`, `late_freq`, `overlap`, `u` | The factors (section 4), the scenario's class, and whether the scenario is benchmark-only (set B). |
| `n` | Programs in the cell at this look. |
| `change_<a>` | Share of programs whose label differs from the label under ref. Deciding for `<a>` = zero. |
| `flip_log_<a>`, `flip_crps_<a>` | Share of programs whose mean skill is positive under one of `<a>` and ref and not under the other. Deciding for `<a>` = zero. |
| `flip_n_<a>` | Number of programs in which both flip indicators are defined. |
| `relflip_log_<a>`, `relflip_crps_<a>` | Mean over programs of the share of the program's relations whose mean skill changes sign. |
| `recall_<p>`, `drecall_<a>` | Share of programs whose label equals the scenario's class, and its mean paired difference from ref. Not a measure of accuracy at u > 0 (section 6). |
| `n_<p>_<label>` | Number of programs with each label (progressive, maturing, stagnant, degenerative, unclassified). |
| `cov_<p>`, `z2_<p>`, `logs_<p>`, `crps_<p>`, `skill_log_<p>`, `skill_crps_<p>` | Means over programs of the program-level coverage of the 95% interval, mean z², mean log score, mean CRPS, mean log-score skill and mean CRPS skill. |
| `pos_log_<p>`, `pos_crps_<p>` | Share of programs with a positive mean skill. |
| `dcov_<a>`, `dskill_log_<a>`, `dskill_crps_<a>` | Mean paired differences from ref in coverage and in the mean skills. |
| `stop_nontheory`, `stop_any` | Share of programs that **stop** would stop: a scored row with a blank non-theory `delta_se`; with any blank `delta_se`. |
| `affected_zero` | Share of programs whose label or sign of mean skill (log or CRPS) differs between zero and ref. |
| `stopped_affected`, `stopped_unaffected`, `passed_affected` | Shares of programs: stopped and affected; stopped and not affected; not stopped and affected. |
| `real_same`, `real_indet` | Share of programs whose realized class equals the scenario's class; share whose realized class is indeterminate (section 3). |
| `null_maxdiff` | Largest absolute difference between zero and ref over all program statistics (cells with u = 0; missing otherwise). |
| `path_maxdiff`, `path_programs` | Full-package check: largest absolute difference between the two computing routes, and the number of programs checked. |
| `direct_maxdiff`, `share0`, `warned_blank` | Direct check: largest difference between `qtp()` on the blank sheet and `qtp_accuracy()` with `delta_se` missing; share of programs with `anchor_tau_share` 0 and commitment SD 0 in every row; share of programs in which `qtp()` raised its blank-`delta_se` issue. |
| `bf_rows_zero`, `warn_other` | Number of scored rows with a Bayes factor on the blank sheet; number of warnings raised outside `qtp()` in the cell's units of work. |
| `rows_sheet`, `rows_scored`, `rows_skill` | Mean number of rows in the sheet, of scored rows, and of rows that enter the mean skill. |
| `design`, `r_md5`, `script_md5` | Design version, fingerprint of the package code, md5 of `run.R`. |
| `<name>_mcse` | For each of the 74 means and shares above: the SD over the programs of the cell, divided by √n. |

## Changes after review

Two reviews of the version of 2026-12-18 (in `before-repair/`) found two blockers, three major and ten minor points, and one note. Each was checked before it was acted on; `NOTES.md`, section 2, gives the check and the decision for each.

**The decision rule.**

- *First deciding quantity.* |ΔBA| against the scenario classes is replaced by L, the class-weighted share of programs whose label changes, with the same threshold .02 and the same weights. Why: at u > 0 the scenario class is not the class of the realized program (confirmed with the frozen class definitions on generated programs, section 3), and |ΔBA| is the residual of opposite label flows (shown analytically, section 7). L needs no truth, cannot cancel, and is at least |ΔBA|.
- *Unresolved is no longer TRIGGERED.* It now means: add a block of 50 programs per cell, up to 3 blocks. Only at the cap does unresolved count as "not shown harmless". The first decisive look is final. Why: Monte Carlo error alone could decide the verdict, and the number of programs had been set by run time.
- *Programs per cell.* 80, set by a timing rule whose last detail was fixed after timings were seen, is replaced by blocks of 50 (run time, corrected for the machine's 2 performance and 8 efficiency cores) and a cap of 150 (a precision target).
- *Tightenings listed.* Section 7 lists the five ways in which the rule is stricter than the register's words, for the maintainer to accept or reject before the run.
- *Invalid run.* Section 7 now says what follows: fix, renew the freeze if code changed, rerun all cells with the same seed in a new folder, disclose.
- The thresholds .02 and 5%, the 3-MCSE convention, the two sets and the three levels of `u` did not change.

**Scope and reading.**

- The verdict, the proposed change and the warrant are limited to commitments from outside the data (`anchor_tau_share` = 0). A second arm with commitments anchored in the data was not added.
- Section 8 says what discharges a TRIGGERED verdict: an error or a dedicated warning for the rows concerned. The existing issue line does not.
- The justification of the levels of `u` now cites the stated `delta_se` of the bundled data, which is what the default drops, in place of the commitment SD, which is dominated by the heterogeneity share.
- The flip quantities are declared to have almost no power in this design. The paired change in mean skill, a relation-level flip share and coverage by scenario are added as secondary metrics with fixed readings.
- **tau** and **fse** are labelled fixed proxies, unrelated to `u` by construction. The sentence that they inform the choice of remedy is deleted.
- Balanced accuracy against the scenario classes is kept as a secondary table with a caveat; the realized class is added as a check of the design.
- Notes added: `holdout = "later"` differs from the package default in 0.2% of rows; the classification is the study's rule, not a package function; SCO-008's interaction test stays open.

**Code.**

- `FREEZE.txt` (written by the new `freeze.R`) ties a full run and its verdict to the frozen `run.R`, `verdict.R` and package code.
- `verdict.R`: every validity test treats a missing value as a failure and ends with RUN INVALID; the deciding columns are checked for missing values; the factor columns of every cell are checked against the design grid.
- `run.R`: timing moved from `cells.csv` to `timing.csv`, so `cells.csv` is reproducible byte for byte, and its md5 is in the manifest; an invocation is recorded before its first unit runs, and the run state is written atomically; warnings raised outside `qtp()` are captured and counted; blocks and looks; relation-level skills; the realized class.
- `crosscheck.R` follows the new files and recomputes the label-change share.
- The generator, the sheet, the seeds, the scoring and the classification code are unchanged: the per-program values that both versions compute are identical in the pilots made before and after the repair (same seed; `NOTES.md`, section 6).
