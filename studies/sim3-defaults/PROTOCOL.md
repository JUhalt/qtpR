# sim3-defaults: joint protocol for six default tests (frozen 2026-12-18)

This folder pre-registers six simulation tests. When it was committed, none of the six had been run in full. Each test has its own folder (`<ID>/`) with byte copies of its `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R` and `NOTES.md`. This file states what the six have in common, how their printed outcomes become entries in the decision register, and the rulings made before any full run. `FREEZE.md` holds the hashes and the commands. `RULINGS.md` holds the ruling on each open question.

Terms used below:

- **Default**: a value, threshold or rule that the package applies when the user does not choose one.
- **Warrant**: the evidence on which a default rests. The register's evidence rule: a default keeps its place only with a warrant from the literature or from a pre-specified simulation of our own.
- **Register**: `tools/decision-register.md` and `tools/decision-register.csv`. The six rows tested here are SCO-016, CHA-044, CHB-016, REV-056, SIM-012 and SIM-028. Each was recorded with warrant type "none" and high priority.
- **Operational rule**: the decision rule as `verdict.R` applies it to a full run's output.
- **Amendment**: a point where the operational rule departs from the register's wording, or from the rule as it stood before a change.
- **Monte Carlo SE (MC SE)**: the standard error of a simulated quantity that comes from the finite number of simulated programs.
- **Trial numbers**: results of small runs by the reviewers, or of pilot runs, that were visible to the people who wrote or repaired a test.

## 1. Purpose and scope

The six defaults have no warrant. Each test was designed to supply one, or to show that the default must change. The register's evidence rule applies to every outcome: a default keeps its place only with a warrant from the literature or from a pre-specified simulation. A simulation counts as pre-specified only if its rule, scripts and inputs were fixed and recorded before its full run. This folder is that record for the six tests.

| Test | Register row | Default (as the register states it) |
|---|---|---|
| CHB-016 | tau_sensitivity / tau_hindsight trigger | Warning if \|change in coverage_95\| > .05, \|change in mean skill\| > 1 CR2 SE of the fit's mean skill (CRPS and log), or the sign of either mean skill changes |
| CHA-044 | coverage verdict rule | "too narrow" if min(p_narrow50, p_narrow95) < cov_p (.025); no adjustment for the two narrow tests or for many groups |
| REV-056 | qtp_compare tau | tau = 0 |
| SIM-012 | SE distribution of the review simulator | SEs drawn uniform, independent of effect, year and method |
| SCO-016 | blank delta_se | delta_se defaults to 0, and NA is read as 0 |
| SIM-028 | simulated review sheets | complete and error-free sheets |

Out of scope: any change to the package. Every remedy, and every change of a default, is the maintainer's decision after the run.

## 2. The five rules (accepted 2026-12-18)

The maintainer accepted these rules on 2026-12-18, before any full run. They are quoted verbatim.

1. Where the register's wording settles a point, it binds.
2. An amendment that makes it harder to keep a default stands.
3. An amendment that makes it easier to keep a default, made after trial numbers were visible, does not decide alone. Both readings are reported, and the default gets a warrant only if both agree.
4. A comparison that the simulation cannot resolve is never recorded as a warrant.
5. The two tests that use the TPB layout describe the sheet before the label changes. They are rerun once on the release sheet when the data are final, with the frozen scripts and only the sheet's checksum changed.

Two decisions taken earlier also apply:

- The tests run one after another on 10 cores from the frozen copy of the package, in the critic's order, with SIM-028 last.
- Follow-up commands (further blocks, stage 2, follow-up) are run exactly as the frozen protocols say, without a new decision.

How the rules are applied (RULINGS.md, section 0, gives the reasons):

- Direction is judged by whether an amendment makes it easier or harder for the default to keep its place, on the same simulated data. An amendment made in the first designs (2026-12-11) is judged against the register's wording. A change made in the repairs and the make-ready pass (2026-12-18) is judged against the rule as it stood before that change, because the reviewers' trial numbers were visible then.
- Rule 2 lets a harder amendment stand even where it departs from the register's words (for example, SCO-016's label-change share L in place of the change in BA).
- Rule 1 decides between readings of the register's words. It also binds against an easier amendment that departs from wording the register settles.
- Rule 3 applies only to easier changes made after trial numbers were visible. The second reading must be printed by the frozen `verdict.R`.
- Rule 4 applies to every outcome: no unresolved comparison is recorded as a warrant, whatever the test's own convention.
- A larger number of programs than the register names measures the same quantity with less Monte Carlo error. It is reported as a departure but does not count as another reading.

No file of any test may change after the freeze. The scripts pin each other's hashes and were piloted as they are. Every ruling is therefore one of three kinds: (a) the script's own verdict is taken; (b) a second reading that the script already prints is reported beside it; or (c) the joint report applies the mapping in section 5 to the printed outcomes.

## 3. The six tests

For each test: the default and where it is in the code; the operational rule; its amendments and their direction; whether the verdict is foreseeable; and what the test does not cover. Line numbers refer to the frozen package copy (section 9). "Keep" below means that the default keeps its place with a warrant.

### 3.1 CHB-016. tau_sensitivity / tau_hindsight trigger

**Default.** `R/check.R:1749-1779` (the trigger) with the arguments `sens_coverage = .05` and `sens_skill_se = 1` (`R/check.R:452`).

**Operational rule (verdict.R).**

- **Simulation.** `qtp(data, commitment = "provided")` fits are checked with `qtp_check(checks = "heterogeneity", B = 0)` under a correctly specified normal random-effects model. There are 34,600 programs in 15 cells, base seed 1601601, package source hash 3d5437feb034eb179f6e151854a8afdc and tpb.csv md5 712943f1407979d6cf5dc97d5f955787.
- **Deciding cells** (1-3): the TPB layout with founder commitments (4,000 programs), and the s3 regular design with founder commitments and with external commitments of zero expected skill (6,000 each).
- **Transfer cells** (4-7, 10, 11): the regular design at tau .05 and .20 under both commitment models, and two layouts with one or two very precise rows per relation (2,000 each).
- **Checks.** tau_sensitivity (PM) and tau_hindsight (LOO) are decided separately.
- **Rules compared.** Each uses the register's replacement sign rule.
  - CS: the current thresholds.
  - R95: thresholds at the 95th null percentiles.
  - RB: thresholds at the 98.33rd null percentiles.

  Thresholds are the largest calibration-half percentile of the three deciding cells. R95 and RB are judged on the evaluation halves.
- **When a rule holds.** A rule holds in a cell when its whole-check false-warning rate is at most .075. The point estimate decides.
- **Branches.**
  - STAY if CS holds in every deciding and transfer cell.
  - Otherwise MOVE to R95 if R95 holds in all of them.
  - Otherwise MOVE to RB if RB holds in all of them.
  - Otherwise UNRESOLVED (layout-dependent) if RB holds in the deciding cells only.
  - Otherwise UNRESOLVED.
- **Invalid runs and refusals.** INVALID (exit 3) if a validity check of protocol section 7, step 0, fails. Refusal (exit 2) if the run.R md5, base seed, source hash or tpb.csv md5 differs from the pins.
- **Readings printed beside the verdict.** Readings B (transfer cells 4-7), C (R95 judged trigger by trigger) and D are printed beside the binding reading A. A two-sided reading of the band (a rule holds only inside [.025, .075]) is also printed. All are recorded in `verdict.csv`, with each cell's rate, MC SE and 3-MC-SE mark.

**Amendments and direction.**

| # | Amendment | When | Direction for keeping the current thresholds | Rule |
|---|---|---|---|---|
| 1 | 4,000 and 6,000 programs instead of 1,000 per design | first design | neutral (same comparison, less MC error) | none |
| 2 | Three deciding cells instead of two designs (cell 3, external commitments, has no counterpart in the bundled sheet) | first design | harder | 2 |
| 3 | A STAY branch; the register replaces the thresholds unconditionally ("Set thresholds at the 95th percentile") | first design | easier | 1: the register binds; STAY is never recorded as a warrant |
| 4 | RB beside R95, and an UNRESOLVED outcome | first design | neutral for the default; concerns the replacement | none |
| 5 | One-sided criterion for CS (at most .075); the first design had [.025, .075] | repair, after the reviewer's mini-run | easier | moot under #3; it would otherwise fall under rule 3 |
| 6 | Transfer cells 4-7, 10 and 11 in the criterion; the first design reported them only | repair, after the mini-run | harder | 2 |
| 7 | Thresholds pooled by the maximum over the deciding cells | first design | neutral | none |
| 8 | "Not separated" mark at 3 (not 2) joint MC SEs; the point estimate decides | repair | neutral in the script; under section 5 the mark denies a warrant to a replacement | 4 |
| 9 | Power also on designed contaminations | first design | neutral | none |
| 10 | TPB truth is the PM tau of all evidence rows of a relation | first design | neutral | none |
| 11 | Secondary rules reported only | first design | neutral | none |
| 12 | No warrant for CHA-062 or CHA-063; "clustered by source or paper" read as "by source" | first design | scope | none |
| 13 | CS uses the replacement sign rule, which the register requires in every case | first design | neutral | 1 |
| 14 | Tied to tpb.csv md5 712943f1407979d6cf5dc97d5f955787 | make-ready | scope | 5 |

**Foreseeable?**

- For the register's record of the current thresholds: yes. Rule 1 records "the default is to change" in every valid outcome (section 5).
- For the replacement: no. NOTES.md (section 5, line 130) records that, on the reviewer's quoted mini-run numbers, reading A would likely end UNRESOLVED (layout-dependent) and reading B would likely end MOVE to RB.

**Not covered.** Misspecified models; CHA-062 and CHA-063; any TPB sheet other than md5 712943f1407979d6cf5dc97d5f955787 until the rule-5 rerun.

### 3.2 CHA-044. Coverage verdict rule

**Default.** `R/check.R:1119-1122` (`chk_verdict()`). No adjustment for the two correlated narrow tests or for many groups.

**Operational rule (verdict.R).**

- **Procedures.** D (the default), B (cov_p/2 for each narrow test), J (one test of the joint count) and S (reported only).
- **Exact values decide.** The deciding values come from quadrature, not simulation. An exact rate exceeds a bound b when it is above b + 1e-6.
- **Step 1, within a group.** 482 exact cells: known loadings, r^2 in {0, .25, .50, .64, .80}, n from 5 to 100. Each procedure's largest per-group null rate of "too narrow" is read per direction.
  - 1-KEEP if D does not exceed cov_p = .025.
  - Otherwise 1-EITHER if neither B nor J exceeds it.
  - 1-BONFERRONI or 1-JOINT if only one of them holds.
  - 1-NONE if neither holds.
- **Step 2, across groups.** For each procedure kept, W is the largest program-level false-warning rate without adjustment. U is the largest bound under the Holm cap (a note unless the Holm-adjusted p < cov_p; Holm within direction over all tested groups of one forecaster).
  - 2-NONE-NEEDED if W does not exceed cov_p.
  - Otherwise 2-CAP-UNCONFIRMED if U exceeds cov_p.
  - Otherwise 2-CAP-BLIND if, in some layout, the capped rule cannot warn whatever the data.
  - Otherwise 2-CAP-HOLDS.
- **Validity.**
  - G0: full design, one code version, seeds 4404401/4404402, thresholds as in the package.
  - G1: the package's functions give the tabulated verdicts.
  - Quadrature error at most 1e-8.
  - G3: the simulation agrees with the exact values, family-wise .01.

  A failed gate gives INVALID RUN (exit 3). If only G3's consistency comparisons fail and no code error is found, the failing cells are recomputed once with seed base 4404402.
- **Simulation size.** Simulated cells have 50,000 programs each.

**Amendments and direction** (keeping = no adjustment is needed):

| # | Amendment | When | Direction | Rule |
|---|---|---|---|---|
| 1 | Known loadings only; no studies generated, tau not estimated | first design | scope (fitted programs not covered) | none |
| 2 | Exact values decide; the simulation confirms through G3 | first design | neutral | none |
| 3 | Five loading levels instead of three | first design | harder | 2 |
| 4 | Synthetic layouts to reach 5, 20 and 50 groups | first design | harder (step 2) | 2 |
| 5 | Miscalibration scenarios, S and H2 reported only | first design | neutral | none |
| 6 | 1-EITHER: B or J left to the maintainer | repair | neutral for the default | none |
| 7 | Report-or-cap left to the maintainer; cap certified or not | repair | neutral for the default | none |
| 8 | Adjustment required whenever W > cov_p; the 1.5 x cov_p limit (.0375) of 2026-12-11 is now an indication only | repair | harder | 2 |
| 9 | "Per-group rate at most cov_p" read per direction | first design | easier (a per-direction rate is at most the rate of either verdict) | stands; the register does not settle it, and 1-KEEP is excluded by the register's own exact value (.0353 at n = 20) |
| 10 | 50,000 programs per simulated cell instead of 100,000 | make-ready | neutral for the deciding values | none |
| 11 | One preset reseed after a chance failure of G3 | repair | neutral | none |
| 12 | Holm family: all tested groups of one forecaster, within direction | first design | concerns the cap, not the default | none |

**Foreseeable?** Yes: 1-EITHER and 2-CAP-BLIND for B and J.

- 1-KEEP cannot occur unless the register's own exact computation (D = .0353 at n = 20) is wrong.
- With five or more groups at up to cov_p, W exceeds cov_p by arithmetic.

**Not covered.** Fitted programs, in which tau is estimated from the scored rows (open under PRG-019). Also not covered: any TPB sheet other than md5 712943f1407979d6cf5dc97d5f955787 until the rule-5 rerun.

### 3.3 REV-056. qtp_compare tau

**Default.** `R/checkpoints.R:142-148`: `qtp_compare(..., tau = 0)`. `tau = 0` is on line 143. The register cites line 142, the first line of the signature.

**Operational rule (verdict.R).**

- **Cells.** The rule is applied to the 1,656 simulated cells with true tau > 0 (2,484 cells in all, 4,000 replications each, base seed 5602026), for the log-score gain and for the CRPS gain.
- **Test.** The cluster-robust t test of `summary()` on G - 1 df: sample clusters at J = 1 relation, relation clusters at J = 8.
- **Failing a criterion.** In a cell that is not a null for the score, a procedure fails if its sign agreement is below .95. In a constructed null cell, a procedure fails if its rejection rate is below .025 or above .075. Point estimates decide.
- **Triggers.** A trigger is a comparison in which tau = 0 fails and the per-relation DL estimate does not. It is confirmed if the two differ by more than 3 MC SEs of their paired difference.
- **Outcomes.**
  - A (the rule fires): at least one confirmed trigger.
  - B (the default stays): no trigger.
  - C: only unconfirmed triggers. Those cells are rerun at 60,000 replications with base seed 5605001; a confirmed trigger there gives A, otherwise B. There is no second follow-up.
- **Gates.** No verdict unless five gates hold:
  1. run identity;
  2. the fast path equals the package path (1e-9);
  3. the default equals the oracle at tau = 0;
  4. mirror symmetry (5 SEs; failing pairs rerun at 60,000);
  5. the independent cross-check of cells 185 and 1427 on exactly this `cells.csv`.
- **Literal reading.** verdict.R also prints "Point estimates alone (primary test): N trigger(s)". This is the register's literal reading.

**Amendments and direction** (keeping = tau = 0 stays):

| # | Amendment | When | Direction | Rule |
|---|---|---|---|---|
| 1 | J in {1, 8} | first design | harder | 2 |
| 2 | 14 constructed null cells per pair of unequal SDs | first design | harder | 2 |
| 3 | Mirror cells run once; identical commitments omitted | first design | neutral | none |
| 4 | Sample level only (no checkpoint rows, no overlap) | first design | scope | none |
| 5 | Both scores, either can fire | first design | harder | 2 |
| 6 | MC confirmation and one follow-up; a trigger still unconfirmed at 60,000 counts as none | first design | easier | 4: an outcome B reached through unconfirmed triggers is not a warrant |
| 7 | Five validity gates | first design and repair | neutral | none |
| 8 | 4,000 replications instead of 6,000 | repair | neutral under section 5 | none |
| 9 | Procedures dle and dlp (remedy choice only) | first design | neutral | none |
| 10 | Section-8 remedy proposal rewritten knowing the reviewers' numbers | repair | concerns the remedy, not the verdict | after the verdict |

**Foreseeable?** Yes, outcome A. By the exact expectations, 552 of 1,368 log comparisons have the wrong expected sign under tau = 0. The run is made for the size of the problem by cell and for the remedy.

**Not covered.** Checkpoint rows and overlap; J other than 1 and 8; more than 4,000 replications outside the follow-up.

### 3.4 SIM-012. SE distribution of the review simulator

**Default.** `R/simulate-reviews.R:141`: `s <- runif(n, se[1], se[2])`, independent of effect, year and method.

**Operational rule (verdict.R).**

- **Simulation.** 14 cells of 10,000 programs each, 1,000 null draws, alpha .05, base seed 512000000. qtpR 0.0.1.9006 with code fingerprint e1aaef2710d7cae1fd12c9c11de36fae, and the run.R whose md5 is ba5e981c039ee762a279d3fde419fd61.
- **Data-generating process.** Selection publishes every study significant in the expected direction, and every other study with probability w. Growth makes the SE of year t equal to the base SE times 1.05^(-(t - anchor)/2), with anchor 2015 or 2000.
- **Rates.** Three pooled rates of p_stable_crps < .05 are read: the two review pairs, the three reviews against the reference, and the relation level. A cell exceeds when any one of them exceeds.
- **Usability.** No verdict if more than 1% of a cell's programs failed, or if counting the failed programs either way could change a status.
- **Control** (no selection, constant n). Each rate must lie inside [.025, .075] by point estimate; otherwise the outcome is CONTROL FAILED (exit 2). A control rate within 3 MC SEs of an edge sends the control to stage 2.
- **Exceeding.** A rate exceeds .075 only when it is above .075 by more than 3 MC SEs. It does not exceed only when it is below .075 by more than 3 MC SEs.
- **Stage 2.** A cell of the register's design with no rate above and at least one within 3 MC SEs gets 40,000 more programs (base seed 612000000) and is classed again on the pooled 50,000. A cell still unsettled is INDETERMINATE.
- **Deciding cells.** The six selection cells at mu = .30 (3, 4, 5, 6, 12, 13). Cells 7-10 (mu = .10) and cell 14 are reported beside the verdict.
- **Outcomes.**
  - RULE FIRES: at least one deciding cell exceeds.
  - INDETERMINATE: none exceeds and at least one is indeterminate.
  - RULE DOES NOT FIRE: otherwise.
- **Branch D.** Cells 2 and 11 (growing n, no selection) have their own action and do not fire the rule.
- **Warrant.** verdict.R proposes the run as the warrant only when the rule does not fire and cells 2 and 11 are below .075 by more than 3 MC SEs. Exit statuses: 0 verdict, 1 refusal, 2 CONTROL FAILED, 3 stage 2 required.

**Amendments and direction** (keeping = the rule does not fire and the run warrants the idealized SE distribution):

| # | Amendment | When | Direction | Rule |
|---|---|---|---|---|
| 1 | 10,000 programs (+40,000 at stage 2) instead of 400 | first design / repair | neutral | none |
| 2 | 3-MC-SE classification both ways, stage 2 and INDETERMINATE, replacing the point estimate of the first design | repair | harder for a warrant, except that stage 2 can turn a stage-1 estimate above .075 into "does not exceed" | 2 for the harder part; 3 for the stage-2 part |
| 3 | Second growth anchor (2000); cells 12 and 13 decide, and cell 11 joins branch D | repair | harder | 2 |
| 4 | Cells 7-10 (mu = .10) reported only; in the first design they could fire the rule | repair | easier | 3 |
| 5 | Cell 14 (mu = .20, w = .05) reported only | repair | neutral | none |
| 6 | Selection direction-sensitive | first design | harder (selects at least as hard) | 2 |
| 7 | Three pooled rates, any can exceed | first design | harder | 2 |
| 8 | Control, usability and premise checks | first design / repair | neutral | none |
| 9 | Branch D does not fire the rule; the register's "if rejection exceeds .075" covers every cell of its design | first design | easier | 1: for the record, a branch D that holds counts as the rule firing |
| 10 | Warrant also needs cells 2 and 11 clearly below .075 | repair | harder | 2 |
| 11 | 1,000 null draws instead of 2,000 | first design | neutral | none |
| 12 | Stratum gains by base-SE tercile | repair | neutral | none |

**Foreseeable?** No. The selection levels induce a correlation of -.06 to -.19 between published estimate and 1/SE^2, weaker than the -.45 the register cites. A warrant covers that range only.

**Not covered.** Selection strong enough to reach r = -.45; mu other than .30 for the decision; precision trends other than 5% a year.

### 3.5 SCO-016. Blank delta_se read as 0

**Default.** `R/accuracy.R:37` (`delta_se = 0`) and `R/accuracy.R:50` (NA read as 0). The same rule appears in `R/tau-methods.R:137` and `R/program.R:519`.

**Operational rule (verdict.R).**

- **Criteria.** The register's "changes BA by more than .02" is tested on L, the class-weighted share of programs whose accuracy-core label differs between NA -> 0 and u stated. L is an upper bound of \|change in BA\|. "Flips the sign of mean skill in more than 5% of programs" is applied to mean log-score skill and to mean CRPS skill separately.
- **Deciding quantities.** Each criterion is tested at u = .05, .10 and .20, for all scenarios (set A) and for the benchmark-only scenarios M, M_scope, S1, D1 and D2 (set B). That gives 18 deciding quantities.
- **Classification.** A quantity q with MC SE m and threshold h is above if q - 3m > h, below if q + 3m <= h, and unresolved otherwise.
- **Looks.** The run is sequential, in blocks of 50 programs per cell (3,840 cells), with at most three looks.
  - At a look, one quantity above gives TRIGGERED, and all 18 below give NOT TRIGGERED. Otherwise a further block is run (exit 3, `--blocks=k+1`).
  - Unresolved at the third look gives NOT SHOWN HARMLESS, which has the consequence of TRIGGERED.
  - The first decisive look is final.
- **Validity.**
  - Full mode, frozen design, package code, and run.R and verdict.R as in FREEZE.txt.
  - Base seed 4160160; every look complete.
  - Null check at u = 0; full-package check (1e-9); direct check (1e-12).

  Exit statuses: 0 verdict, 1 refusal, 2 run invalid, 3 no verdict yet.
- **Printed beside the verdict.** verdict.R prints each look's table in order and the literal reading (point estimates, no MC SE) at the deciding look.
- **Scope and consequence.**
  - Scope: commitments from outside the data (anchor_tau_share = 0) only.
  - The consequence of TRIGGERED is discharged only by an error or a dedicated warning for the rows concerned.

**Amendments and direction** (keeping = NA -> 0 stays):

| # | Amendment | When | Direction | Rule |
|---|---|---|---|---|
| 1 | L in place of the change in BA (L >= \|change in BA\|) | repair, after the reviewer's small runs | harder | 2 |
| 2 | Any one of three levels of u can trigger | first design | harder | 2 |
| 3 | Sets A and B both decide | first design | harder | 2 |
| 4 | Log-score and CRPS skill, either can trigger | first design | harder | 2 |
| 5 | 3 MC SEs both ways; unresolved counts against the default | first design | harder than the register's point-estimate wording (a NOT TRIGGERED implies the printed literal reading is also not triggered) | 2 |
| 6 | Up to three looks with an unadjusted boundary, replacing one look of 80 programs at which unresolved counted against the default | repair, after the small runs | easier (more chances to reach "below"; a false "below" at the threshold rises from about .0013 to at most .004 per quantity) | 3 |
| 7 | Blocks of 50, cap 150 (the register gives no number) | repair | part of #6 | 3 |
| 8 | Scope anchor_tau_share = 0 only | first design | scope | none |
| 9 | "(or warn)" read as an error or a dedicated warning | repair | concerns the consequence | none |
| 10 | Commitment error model target + u x N(0, 1) | first design | neutral | none |
| 11 | Imputations reported only, as fixed proxies | repair | neutral | none |
| 12 | Coverage reported, not deciding (the register's decision sentence omits it) | first design | neutral | 1 |
| 13 | holdout = "later" | first design | neutral | none |
| 14 | SCO-008's Bayes-factor series not included | first design | neutral | none |
| 15 | The sign-flip criterion kept as the register writes it, although it has almost no power here | first design | neutral | 1 |

**Foreseeable?** Yes: TRIGGERED, at u = .10 and .20. A blank read as 0 raises the excess z^2 by about u^2/(s^2 + tau^2), above the .5 cut between maturing and stagnant. The run gives the size of the effect at each level of u, above all at u = .05.

**Not covered.** The bundled TPB layout (anchor_tau_share = 1 in all 324 scored rows); the `qtp_reviews()` path (`R/reviews.R:1027`); u above .20.

### 3.6 SIM-028. Simulated review sheets are complete and error-free

**Default.** `R/simulate-reviews.R:164-166` and `:176-186`. Each review is a DL pool of its listed members (`sim_pool()`, lines 199-203). tau and k are always reported, and model = 'random'.

**Operational rule (verdict.R).**

- **Pipeline.** The sheets of `qtp_simulate_reviews()` are perturbed and analyzed with `qtp_reviews()`, `qtp_progress(draws = 1000)` and `qtp_decompose()`.
- **Paths.** There are 84 paths:
  - the register's crossing of published-value error c (0, .5, 1) by analysis (published; tau dropped with probability .5; tau dropped from every review; fixed-effect pool) by membership (full; 10% or 25% removed; 10% or 25% added);
  - 16 added paths with c = 0;
  - 8 paths at design point B (tau .30, three samples per paper, paper correlation .5).
- **Cells.** Every path has a null cell and a drift cell (drift -.01 a year, 400 programs, power only). Null cells have 2,200 programs when c = 0 and 400 when c > 0. The base seed is 20261211.
- **Rates.** Two rates decide: the shares of successive review pairs with p_stable_crps < .05 and with change_p < .05. Each MC SE is clustered by program.
- **Units.** Paths that are the same procedure by algebra are judged as one unit: 1, 6, 11; 21, 26, 31; 41, 46, 51; 68 and 75.
- **Stage 1.**
  - A rate is FIT if it lies inside [.025, .075] by at least three edge SEs.
  - It is a LIMIT if it lies outside by more than three edge SEs.
  - It is undecided otherwise.

  An edge SE is the binomial SE at the edge times the unit's design effect. A unit is a LIMIT if either rate is a LIMIT, FIT FOR USE if both are FIT, and undecided otherwise.
- **Stage 2** (exit 2 until run). The null cells of an undecided unit are extended to 6,000 programs. The point estimate then decides: a rate inside the band is FIT, and one outside is a LIMIT. A rate within three edge SEs of an edge is flagged "near edge".
- **Control.** The unit of path 1 is the control. If it is a LIMIT, the outcome is CONTROL FAILED (exit 3).
- **Not interpretable** (exit 1). A run is not interpretable if a cell is missing or duplicated, a program failed, a truth, manipulation or row check fails, an identity fails by more than 1e-6, or a null cell's mean published estimate is off by more than 4 MC SEs twice.
- **Component flag.** A FIT path whose single-factor component is a LIMIT keeps its verdict and is flagged.
- **Help page.** In every outcome, the help page of `qtp_simulate_reviews()` is to say that the sheets are idealized.

**Amendments and direction** (keeping = a path is recorded fit for use):

| # | Amendment | When | Direction | Rule |
|---|---|---|---|---|
| 1 | 2,200 programs for c = 0 null cells | repair | neutral | none |
| 2 | Stage 2 at 6,000 programs decided by point estimate, replacing NOT CONFIRMED (in band but within 3 MC SEs of an edge: not declared fit) of the first design | repair, after reviewers' numbers on the control | easier | 3 and 4: a "near edge" FIT is not a warrant |
| 3 | Both rates must lie in the band | first design | harder | 2 |
| 4 | One analysis factor with four levels | first design | neutral | none |
| 5 | 16 added paths and 8 paths at design point B, reported apart | first design / repair | harder (more paths can be limits) | 2 |
| 6 | Identity units share one verdict | repair | neutral | none |
| 7 | Control unit; "near edge" flag | repair | neutral (the control blocks the verdict) | none |
| 8 | Conservative limits also documented | first design | neutral (Bradley's band has two edges) | 1 |
| 9 | 1,000 null draws | first design | neutral | none |
| 10 | Perturbation outside the package | first design | neutral (the register allows it) | 1 |
| 11 | IN BAND, COMPONENT OUT removed; a flag instead | repair | easier than the first design, but it restores the register's wording, which judges a path by its own rate | 1 |
| 12 | Drift cells at 400 programs for every path | make-ready | the register's crossing | 1 |

**Foreseeable?** In part.

- The control is expected to be FIT.
- Protocol section 7 states that "fit" is not attainable for units 21 and 41 (implied change-test sizes .123 and .288), so those are LIMITs.
- The five fixed-effect paths at c = .5 sit near the upper edge, so a stage 2 is likely.

**Not covered.** Corrected or metric-discrepant reviews; published values off by more than one SE; members published after the cutoff year; paper-level and incomplete membership tables; a back-solve whose per-study variances differ from the samples sheet; `commitment = 'recomputed'` on incomplete lists.

## 4. How doubt is resolved

"Unresolved" means a comparison that the run cannot separate from its threshold at the precision the protocol fixes. Under rule 4, the register records an unresolved comparison as "unresolved: no warrant" (record U in section 5).

| Test | What is compared | By | When unresolved (the script) | Register record when unresolved (rule 4) |
|---|---|---|---|---|
| CHB-016 | Whole-check false-warning rate of CS, R95 and RB in the deciding and transfer cells, against .075 | Point estimate; a rate within 3 joint MC SEs of .075 is marked "not separated" | Not a category; the point estimate decides | The current thresholds: C in every case (rule 1). A replacement with a "not separated" rate: not recorded as warranted |
| CHA-044 | Exact per-group and program-level rates of D, B, J against cov_p = .025 | Exact values (tolerance 1e-6); simulation only in gate G3 | No Monte Carlo doubt in the deciding values; G3 failure gives INVALID RUN, with one reseed | Not applicable to the deciding values; INVALID gives no record |
| REV-056 | Sign agreement (>= .95) and rejection ([.025, .075]) of tau = 0 against DL, cells with true tau > 0, both scores | Point estimate for pass/fail; a trigger is confirmed only by more than 3 MC SEs of the paired difference | Outcome C: follow-up at 60,000 replications; still unconfirmed gives B | U: a B reached through unconfirmed triggers is not a warrant |
| SIM-012 | Three pooled p_stable_crps rejection rates in the six deciding cells against .075; control in [.025, .075] | 3 MC SEs both ways; the control by point estimate | Stage 2 (+40,000 programs); then INDETERMINATE | U: INDETERMINATE gives no warrant and no action |
| SCO-016 | 18 quantities (L and two sign-flip shares x three u x two sets) against .02 and .05 | 3 MC SEs both ways | Another block of 50, up to three looks; unresolved at the cap gives NOT SHOWN HARMLESS | C (the protocol's consequence of TRIGGERED); never a warrant |
| SIM-028 | Per unit, the two successive-pair rates against [.025, .075] | Stage 1: 3 edge SEs; stage 2: point estimate with a "near edge" flag | Stage 2 to 6,000 programs; then FIT or LIMIT by point estimate | U for a unit flagged "near edge" at stage 2, whether FIT or LIMIT |

## 5. From printed outcomes to register records

The joint report records one of three entries per row (per check for CHB-016, per path for SIM-028):

- **W**: warrant recorded (own simulation, or exact computation for CHA-044), with the scope stated in section 3.
- **C**: the default is to change. Which change, and when, is the maintainer's call after the run.
- **U**: unresolved, no warrant. The default stays without a warrant. Any action is the maintainer's call.

A refusal or invalid run gives no record. The run is then repaired only as the test's protocol allows.

| Test | Printed outcome (exit status) | Record |
|---|---|---|
| CHB-016 | exit 2 (refusal) or 3 (INVALID) | none |
| CHB-016 | exit 0, any branch | C for the current thresholds, in both checks (rule 1). The replacement proposed to the maintainer is reading A's branch if it is MOVE. If the branch is STAY, the proposal comes from applying step 3 to the R95 and RB rows of `verdict.csv` (`cell_rates`, field `one_sided`, cells 1-7, 10, 11): R95 if it holds in all of them; else RB if it holds in all; else no replacement (UNRESOLVED). A proposed replacement counts as warranted by this run only if none of its rates in those cells carries the mark "not separated from .075" (rule 4). Readings B, C, D and the two-sided reading are reported beside it |
| CHA-044 | exit 2 (stop) | none |
| CHA-044 | exit 3 (INVALID RUN) | none; if only G3's consistency failed and no code error is found, reseed once (FREEZE.md) and run verdict.R again |
| CHA-044 | 1-KEEP and 2-NONE-NEEDED | W (exact computation) |
| CHA-044 | any other combination | C. Choosing B or J, and reporting or capping, is the maintainer's call. 2-CAP-UNCONFIRMED: the cap is not certified |
| REV-056 | gate failure (status 1) | none; a failed mirror gate is followed up as FREEZE.md says |
| REV-056 | outcome A | C (remedy: protocol section 8 proposal, the maintainer's call) |
| REV-056 | outcome B with no trigger in the full run ("Point estimates alone: 0 trigger(s)") | W |
| REV-056 | outcome B after a follow-up in which triggers stayed unconfirmed | U (rule 4); the literal reading (point-estimate triggers > 0) is reported beside it |
| REV-056 | outcome C | not final: run the follow-up, then verdict.R again |
| SIM-012 | exit 1 (refusal) | none |
| SIM-012 | exit 2 (CONTROL FAILED) | U |
| SIM-012 | exit 3 | not final: stage 2, then verdict.R again |
| SIM-012 | RULE FIRES | C (document; prioritize issue #12) |
| SIM-012 | INDETERMINATE | U |
| SIM-012 | RULE DOES NOT FIRE, branch D holds (cell 2 or 11 exceeds) | C (rule 1: the register's "if rejection exceeds .075" covers these cells) |
| SIM-012 | RULE DOES NOT FIRE, branch D indeterminate | U |
| SIM-012 | RULE DOES NOT FIRE, branch D does not hold | W only if both readings agree (rule 3): (i) verdict.R's own reading, as printed; and (ii) the first design's reading, which is that every one of the three primary stage-1 rates of cells 3 to 10 is at or below .075 by point estimate. These rates are printed in the stage-1 table: in the first verdict log when stage 2 was required, otherwise in the cell table, together with the extension line for cells 7 to 10. Otherwise U |
| SCO-016 | exit 1 or 2 | none |
| SCO-016 | exit 3 | not final: next block (FREEZE.md), then verdict.R again |
| SCO-016 | TRIGGERED (any look) | C |
| SCO-016 | NOT SHOWN HARMLESS | C (the protocol's consequence of TRIGGERED); never W (rule 4) |
| SCO-016 | NOT TRIGGERED at look 1 | W (both readings agree: the look-1 table is the fixed-sample reading) |
| SCO-016 | NOT TRIGGERED at look 2 or 3 | U (rule 3: at look 1 the same rule was unresolved, which under the first design counted against the default) |
| SIM-028 | exit 1 (NOT INTERPRETABLE) or 3 (CONTROL FAILED) | none; the entry is unchanged |
| SIM-028 | exit 2 | not final: stage 2, then verdict.R again |
| SIM-028 | exit 0, unit FIT FOR USE, no "near edge" flag | W for each path of the unit, at its design point |
| SIM-028 | exit 0, unit FIT FOR USE with "near edge" | U (rules 3 and 4) |
| SIM-028 | exit 0, unit LIMIT, no "near edge" flag | C (document the limit, liberal or conservative) |
| SIM-028 | exit 0, unit LIMIT with "near edge" | U; the help page may say the path is not shown fit for use |
| SIM-028 | every outcome with exit 0 | the help page states that the sheets are idealized (rule 1) |

Every record is entered with the test's scope from section 3. The component flag of SIM-028 is reported and does not change a record (rule 1).

## 6. Rulings in brief

`RULINGS.md` rules on all 42 open questions of the make-ready pass. Counts by what decides each:

| Decided by | Count |
|---|---|
| Rule 1 | 3 |
| Rule 2 | 3 |
| Rule 3 | 2 |
| Rules 2 and 3 together | 1 |
| Rule 4 | 3 |
| Rule 5 | 2 |
| An earlier decision | 9 |
| The protocol as written: no rule needed | 15 |
| After the verdict: the maintainer's call then | 4 |

Rulings with the largest effect:

- **CHB-016's STAY branch is never a warrant (rule 1).** The register sets the thresholds at the 95th percentile and has no branch that keeps the current ones.
- **REV-056.** A B reached through unconfirmed triggers is U (rule 4).
- **SCO-016.** A NOT TRIGGERED after look 1 is U (rule 3).
- **SIM-012.** A warrant also needs the first design's point-estimate reading (rule 3).
- **SIM-028.** A "near edge" unit is U (rules 3 and 4).
- **CHA-044 and CHB-016.** Both are rerun once on the release sheet (rule 5).

No ruling changes a file of any test. One question is left for the maintainer, and it does not block the runs. It concerns what rule 5's "only the sheet's checksum changed" covers when the release sheet changes counts that the scripts hold (RULINGS.md, "Needs the maintainer").

## 7. Errata to the tests' own protocol.md files

These statements in the frozen files are inaccurate or incomplete. The files are not edited; this list governs.

1. **SIM-012, protocol.md section 6 (line 253).** It says that rates are compared with the control cell (3 combined MC SEs). verdict.R marks only the three primary rates with "+". Secondary rates are not compared with the control.
2. **SIM-012, protocol.md section 6 (line 244).** It lists "the mean of the null draws, per pair and at relation level". The package provides null means per pair only (`nullmean12`, `nullmean23`), so no relation-level null mean is reported.
3. **SIM-012, protocol.md section 10.** It says run.R stops in full mode unless git reports no modified file under `R/`, `NAMESPACE` or `DESCRIPTION`, and that it reads the commit through git. The frozen copy has no `.git`, so this check cannot act and the commit is recorded as unavailable. The code is protected by the version and fingerprint pins and by the hash check of FREEZE.md. The section also does not say that the 1.5x factor for 10 workers is assumed, not measured.
4. **SCO-016, protocol.md section 10 (line 395).** It lists `Rscript freeze.R --repo=<repo>` as the first command. FREEZE.txt was written on 2026-12-18 at 17:40:50 EST and matches the frozen files. freeze.R must not be run: without `--renew` it stops, and with it the freeze would be renewed.
5. **CHA-044, protocol.md section 7, step 0.** It writes the reseed command as `run.R --reseed=<cells>`. The full command carries the run's `--repo`, `--out`, `--mode=full` and `--cores` (FREEZE.md), as verdict.R prints it.
6. **REV-056, protocol.md sections 7.5, 7.6 and 10.** The follow-up commands carry no `--cores`. `--cores=10` is added as the run convention.
7. **Register, SIM-028 row (warrant field of the .csv).** It cites `sim_pool()` at `R/simulate-reviews.R:212-216`; the function is at lines 199-203. The register patch corrects this.
8. **Register, REV-056 row (location).** It cites `R/checkpoints.R:142`; `tau = 0` is on line 143 (142 is the first line of the signature). Recorded here and not patched.
9. **CHA-044, NOTES.md (md5 sums of the make-ready pass).** It records `checks/crosscheck.R` as d9ae12d0edad134d69b1cf296bcd58b3. On 2026-12-18, before the freeze, the default of that script's first argument (line 6, a folder on the machine where it was written) was replaced by the frozen copy's path. Nothing else changed; the md5 is now 84c29af49c95f6d91e03d3682f1e6587, as FREEZE.md lists it. The script is optional and not a gate, and neither run.R nor verdict.R reads it.

Statements that the joint mapping (section 5) supersedes for the register record (they are not errors in the test's own terms):

- **CHB-016.** protocol.md section 7 and verdict.R treat STAY as keeping the current thresholds; protocol section 7 says that without a ruling the one-sided reading A binds. Rule 1 records C for the current thresholds.
- **REV-056.** verdict.R prints under outcome B that the register records REV-056 as tested by own simulation. When B follows unconfirmed triggers, the record is U.
- **SCO-016.** verdict.R prints under NOT TRIGGERED that the simulation becomes the warrant. At look 2 or 3 the record is U.
- **SIM-012.** verdict.R's warrant proposal also needs the first-design reading of section 5.
- **SIM-028.** A FIT unit flagged "near edge" is not recorded as fit for use.

## 8. Disclosure: what was visible when the tests were repaired

On 2026-12-18 each test had a statistics review and a code review, then a repair, then a make-ready pass. Some reviewers ran small simulations with their own seeds and quoted the numbers. What each NOTES.md states:

- **SCO-016** (NOTES.md line 18). The statistics review quoted the reviewer's small runs (480 and 160 programs; reviewer seeds 20261218 to 20261220). The repairer saw them in the review text. No threshold was moved, and no pilot numbers were opened.
- **CHA-044** (NOTES.md lines 97 and 186). The repairer had read the reviewer's numbers for three TPB relations. Two pilots had exposed final exact values of some cells. No pilot value is used as a threshold. A minimum power under the cap, if wanted, would be set after pilot values were visible.
- **CHB-016** (NOTES.md lines 22, 27 and 130). The statistics reviewer ran a mini-run of 6,800 programs and quoted null rates and percentiles, which the repairer read. The one-sided criterion and transfer cells 10 and 11 were amended after that. By the quoted numbers, reading A would likely end UNRESOLVED (layout-dependent) and reading B MOVE to RB.
- **REV-056** (NOTES.md line 141). The repairer read the two reviews, which quote numbers from the reviewers' runs and from the first pilot. Of the second pilot, only structure, equality and timing were read. The full-run seeds were used by nobody.
- **SIM-012.** NOTES.md does not say whether the reviewers' small-run numbers were visible to the repairer. Line 16 says only that "No pilot result shaped the rule". The statistics review's working files include simulation scripts (`review-stats/mc.R`, `smallstudy.R`). This protocol treats the numbers as visible.
- **SIM-028** (NOTES.md line 13). No rejection rate of a perturbed path was seen. A reviewer's script gave the control's two rates on 340 programs of the published `stable` scenario. Pilot rates were not read.

Rule 3 exists because of these disclosures. Section 3 marks each change made after 2026-12-18's reviews.

## 9. Package source

- **Frozen copy.** `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg` is the `--repo` of every run. It is a byte copy of the working tree at commit 5ae7789 (branch label-audit), taken on 2026-12-18. It has no `.git`, so every test records the commit as unavailable.
- **Identity with main.** Its `R/`, `DESCRIPTION`, `NAMESPACE` and `inst/extdata` are identical, in git's sense, to main at 89740c6. `git diff 89740c6 5ae7789` on those paths is empty; commit 5ae7789 changes only `data-raw/tpb-label-audit.csv` and `tools/data-labels-19.md`.
  - 30 of the 37 files are byte-identical to the git blobs.
  - The other 7 (`itt-membership.csv`, `itt-reviews.csv`, `itt-samples.csv`, `itt/validation.md`, `tpb-ib-membership.csv`, `tpb-ib-reviews.csv`, `tpb-ib-samples.csv`) have CRLF line endings in the copy and equal the blobs once carriage returns are removed.
  - No test script reads those seven by name; the package reads them only in examples.
- **TPB sheet.** `inst/extdata/tpb.csv` has md5 712943f1407979d6cf5dc97d5f955787. It has 494 rows, 131 relation labels (counted for this freeze), and 324 scored rows. The 324 is the count CHB-016's run.R pins and CHA-044's pilot fit reported. This is the sheet before the label changes proposed in 5ae7789. Those changes were merged into main on 2026-12-18 (198305a), after this copy was taken; the sheet on main has 115 relation labels and 338 scored rows.
- **Rule 5.** CHB-016 and CHA-044 stop on any other sheet. Their TPB cells describe this sheet. They are rerun once on the release sheet when the data are final, with the frozen scripts and only the sheet's checksum changed. See RULINGS.md, "Needs the maintainer", for what that change covers.
- **Fingerprints.** Each test fingerprints the code by its own method; FREEZE.md lists all six and the md5 of every package file. Line endings matter to CHA-044's stamp (CRLF from `writeLines()`) and to the byte-level md5s. Use only the frozen copy.

## 10. Run order, commands and time

The commands are in FREEZE.md. `run-all.sh` (beside this folder in the staging area, not part of it) runs the six stage-1 runs one after another. It checks hashes before each run and before each verdict.R, and it never runs a follow-up.

| # | Test | Stage 1, hours on 10 cores | Follow-up, only if verdict.R asks |
|---|---|---|---|
| 1 | CHB-016 | 1.0-1.3 (allow 2-2.5) | none |
| 2 | CHA-044 | about 2.3 (1.5-2.7) | one reseed of failing cells, if only G3's consistency failed (exit 3) |
| 3 | REV-056 | about 1.9 (3.3 loaded); then crosscheck.R (gate 5) before verdict.R | outcome C: follow-up at 60,000 replications in a new folder; failed gate 4: mirror rerun |
| 4 | SIM-012 | about 2.0 (1.5-3.5) | exit 3: stage 2, 0.6-1.0 h per flagged cell |
| 5 | SCO-016 | block 1 about 3.8 (2.1 at pilot speed) | exit 3: `--blocks=2`, then `--blocks=3` (1.8-3.3 h each) |
| 6 | SIM-028 | 3.6 (4.8 cautious) | exit 2: stage 2, 0-9.6 h |

The first stages total about 15 h (range about 12-21 h). With the expected follow-ups the total is about 17-20 h, and about 40 h if every test needed all its further stages. Follow-ups are run by hand, exactly as FREEZE.md writes them, after reading the printed verdict line. The exit statuses differ between tests: 2 and 3 have opposite meanings in SIM-012 and SIM-028, and REV-056 exits 0 on outcome C.

## 11. Checks before each run and each verdict.R

Before each full run, each follow-up and each verdict.R call:

1. Recompute the md5 of the test's `protocol.md`, `run.R`, `verdict.R` and `crosscheck.R` in `C:/qtpR-sim/work/2026-12-11/defaults/<ID>/`. Also check SCO-016's FREEZE.txt and REV-056's reversal-table.R.
2. Recompute the md5 of `DESCRIPTION`, `NAMESPACE`, `R/*.R` and `inst/extdata/tpb.csv` of the frozen copy.
3. Compare them with FREEZE.md. On any difference, do not run.

After the run, compare the fingerprint that the run recorded with the value in FREEZE.md, section 7. This matters most for REV-056 and SIM-028, whose scripts record the fingerprint but do not pin it. CHA-044's verdict.R reports the stamp and the sheet but does not refuse a mismatch, so its log is compared with FREEZE.md by hand. `run-all.sh` performs steps 1-3 for the stage-1 runs and their verdicts.

## 12. The joint report

After the runs, one report gives for each test:

- the hashes checked (section 11) and the fingerprint the run recorded;
- the verdict.R log;
- the printed outcome and the readings printed beside it;
- the record W, C or U from section 5, with the scope from section 3;
- for rule-3 cases, both readings and whether they agree;
- the errata (section 7) and the disclosure (section 8);
- the run times.

For CHB-016 and CHA-044, the report states that the TPB cells describe the sheet with md5 712943f1407979d6cf5dc97d5f955787. The rule-5 rerun is reported when it is made. Remedies are proposed, not chosen.
