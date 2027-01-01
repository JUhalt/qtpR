# The simulation studies in one common form

## How to read this file

This file reports sim2 to sim13 and skill-interval in one form. It decides nothing and changes no record. Where it differs from a RECORD, the RECORD counts. Left out are `sim1-trajectory-labels`, which is older than this form, the studies after sim13, and the calculations and reanalyses in other folders.

**The form.** Each block has the ADEMP entries: aims, data (the data-generating mechanisms), estimands, methods and performance measures (Morris, White & Crowther, 2019, *Statistics in Medicine*, 38, 2074-2102). It then gives the size, the largest Monte Carlo SE, failures, seeds, gates, the check that the rules came first, the verdict, the rules that were not met, the effect on the package and the deviations. Where a block has no entry for deviations, the study states none.

**Words.**

- *Program*: one simulated research program or literature. *Cell* or *layout*: one combination of conditions.
- *MC SE*: Monte Carlo standard error, the error that comes from a limited number of programs.
- *Gate*: a check of the code or the run. If it fails, the results do not count.
- *Sound program*: a program in which every assumption of the package holds. A warning there is a false one.
- *Tau*: the SD of the true effects within a relation. *DL*: its DerSimonian-Laird estimate, the default of the package.
- *Skill*: how much better a commitment forecasts than a running meta-analysis. *CRPS*: the score behind it.
- *TPB*: the bundled data on the theory of planned behavior.

**Record letters.** W: the default has support from the run. C: the default is to change. U: unresolved, so no support. N: the check stays a note. C-ALT and W-ALT: the same with another procedure or cut-off. C-LIMIT: the default stays and its limit is documented.

**Numbers.** They come from the texts of the studies or were calculated from their CSV files; the second case is marked "calculated". "Not stated" means that no file of the study says it. The output of the single programs is mostly not in the repository because of its size.

**"Fixed before the run"** means that a commit holds the protocol, the code and the rules, and that this commit is older than the run or, where no start time is stored, older than the results. [The times are below](#were-the-rules-fixed-before-the-run). No protocol was registered publicly.

## Overview

The largest MC SE is that of the main measure.

| Study | Question | Cells x programs | Largest MC SE | Gates | Rules met or not | Effect on the package |
|---|---|---|---|---|---|---|
| [sim2](#sim2-validation-core-studies), core | Are scores, labels and revision tests right when the truth is known? | 144 x 1,000; 960 x 600; 384 x 200; 54 x 1,000 | .0006 (balanced accuracy); .0026 (decline); .0051 (rejection) | Passed | No rule was set. **The older labels do no better than chance; two ways to cluster fail with overlap** | No default changed |
| [sim2](#sim2-validation-reviews-arm), reviews | Do the tests for successive reviews hold their level? | 960 x 10; 54 x 100 | .0014 | Passed | Level rules met. **The change test misses 2 of 4 departures; the gain test fails for review pairs (.190)** | The help says which test is for which case |
| [CHB-016](#chb-016) | Do the cut-offs of two tau checks hold? | 15 x 600 to 6,000 | .013 | Passed | **Not met**, and no replacement met the rule | Both checks became notes |
| [CHA-044](#cha-044) | Does the coverage check keep its level? | 2,400 exact; 644 x 50,000 | 0 (exact); .0022 (power) | Passed | **Not met** by the old rule | New joint test and a cap across groups |
| [REV-056](#rev-056) | Is `tau = 0` a safe default of `qtp_compare()`? | 2,484 x 4,000 | .0079 | Passed | **Not met.** DL estimates fall short too | `tau` must be stated |
| [SIM-012](#sim-012) | Does selective publication mislead the stable-effect test? | 14 x 10,000 | .0028 | Passed | **Not met** in 1 of 6 deciding cells | Documented as a limit |
| [SCO-016](#sco-016) | May a blank commitment SE count as 0? | 3,840 x 50 | .0030 | Passed | **Not met** | A blank SE is an error |
| [SIM-028](#sim-028) | Do the review tests hold with incomplete or wrong review sheets? | 168 x 400 to 6,000 | .0029 (6,000 programs); .0175 (400) | Passed | **Met in 21 of 84 paths; 44 are limits, 19 unresolved** | Limits documented |
| [sim4](#sim4-moderator-levels) | May levels of a moderator be scored as tests of an overall benchmark? | 31 x 20,000 | .0049 | Passed | **Not met** | 93 TPB rows are set apart |
| [sim5](#sim5-fitted-tau) | How many rows does the default tau need? | 574 x 10,000 | .0031 | Passed | **Met only with 20 rows per relation**; 10 rows miss by one cell | Limit documented |
| [sim6](#sim6-tau-by-size) | Which tau should small relations use? | 150 x 10,000 | .0024 | Passed | **No alternative met the rule**; the default is poor in small relations | Default stays, limit documented |
| [sim7](#sim7-coverage-release) | Does CHA-044 hold for the bundled sheet? | 2,400 exact; 644 x 50,000 | .0022 | Passed | Same verdict; in one layout the check now cannot warn in either direction | Numbers in the help |
| [sim8](#sim8-check-severity) | Which checks may warn? | 18 x 3,000; 12 x 500 | .022 | Passed | **5 of 7 checks failed.** 2 met the rule with a new cut-off, but later runs contradict them | New cut-offs; all 7 stay notes |
| [sim9](#sim9-coverage-uneven) | Do the coverage checks hold with uneven SEs and an estimated tau? | 1 x 6,000 | .0032 | Passed | **Not met** by both "narrow" checks | They give notes when tau is estimated |
| [sim10](#sim10-dependence-test) | Does the test of dependence react to a wrong commitment? | 48 x 10,000; 5 x 2,000 | .0050 (level); .011 (detection) | Passed | **Old test not met (.874)**; new test met | New test in `icc_z` |
| [sim11](#sim11-small-relations) | How many estimates must a relation have for that test? | 216 x 3,000 (13 of them 20,000); 6,000 more | .0065 | Passed | Met with 5 estimates. **A later check exceeds the bound (.095)** | `icc_z` stays a note |
| [sim12](#sim12-few-samples) | Do the tests of `qtp_progress()` hold with few samples? | 102 x 1,200 (12 of them 6,000); 18 x 1,200; 3 x 4,800 | .0076 (repaired tests); .010 (shared members) | Passed | **Old tests fail; the rule for the repaired tests was not met; the cost rule was not met in 2 tests** | See sim13 |
| [sim13](#sim13-paper-reviews) | The same with right SEs of the reviews? | 24 x 1,200 (16 of them 6,000); 2 x 4,800 | .0069 | Passed | Met with 6 or 12 papers. **Not met with 3 papers (up to .102)** | Repaired tests in 1.0.0 |
| [skill-interval](#skill-interval) | Which question does the interval of the skill answer? | 6 x 6,000 | .007 | None | No protocol. **The interval is far too narrow for commitments in general (misses up to .501)** | Help text |

## Were the rules fixed before the run?

Checked with `git log`. Times are commit times (UTC-5). A run cannot be proved by a commit time, so the last column says what the order rests on. "RECORD" means that the RECORD of the study names the commit.

| Study | Protocol commit | Start of the run | First commit with results | Order rests on |
|---|---|---|---|---|
| sim2, core | `359dedd`, 2026-12-05 13:31 (tag `sim2-validation-2026-12-05`) | 13:42 | `0d7561a`, 20:48 | Stored start time |
| sim2, reviews | `359dedd`, 2026-12-05 13:31 (tag `sim2-reviews-2026-12-05`) | 19:18 | `93d8c91`, 21:29 | Stored start time |
| sim3, six tests | `0c991dc`, 2026-12-18 19:53 | 19:54 | `d3dc185`, 2026-12-19 08:17 | Stored start time |
| sim4 | `1f2d63b`, 2026-12-19 22:25 (third freeze) | 22:29 | `a195c6c`, 2026-12-20 07:43 | Stored start time |
| sim5 | `63f28f0`, 2026-12-21 00:56 | Not stated; 40 minutes long | `ab23090`, 01:52 | RECORD |
| sim6 | `d597716`, 2026-12-21 01:41 | Not stated; 5 minutes long | `ab23090`, 01:52 | RECORD |
| sim7 | `8928387`, 2026-12-21 20:32 | 20:33 | `5184bc4`, 2026-12-22 01:22 | Stored start time |
| sim8 | `e13b0a5`, 2026-12-21 23:13 | Main part about 01:55 (calculated); first part, 800 of 60,000 programs, not stated | `02fb644`, 2026-12-22 05:07 | Stored end (05:03) and length (187.8 minutes); RECORD |
| sim9 | `c33c1bc`, 2026-12-22 05:45 | Not stated | `ca5633a`, 06:13 | RECORD |
| sim10 | `1df0252`, 2026-12-22 15:19 | Not stated; 16 minutes long | `9409755`, 15:40 | RECORD |
| sim11 | `5079c8f`, 2026-12-22 17:11 | Not stated; 137 minutes long | `4ec994a`, 20:04 | RECORD |
| sim12 | `dd644f7`, 2026-12-23 08:16 | Not stated; 3 h 33 min long | `50e8ea5`, 14:26 | RECORD |
| sim13 | `9c42fb5`, 2026-12-23 11:54 | Not stated; 2 h 30 min long | `50e8ea5`, 14:26 | RECORD |
| skill-interval | None | Not stated | `46c4cdd`, 2026-12-22 04:35 | No protocol |

In every study with a protocol, its commit is older than the stored start or the first results. Where the length of the run is stated, the time between the two commits is longer. For sim13 the difference is only about three minutes. Outside the repository, the first output files of sim12 and sim13 carry times 54 and 68 seconds after the protocol commits. This is weak evidence, because file times can change.

`git diff` between the protocol commit and the present state shows no change to a protocol, a run script or a verdict script of sim2 to sim13. In sim2 only `README.md` differs.

**What was known before.** The authors had seen some numbers before most of these protocols were fixed, from trials, reviews or earlier studies. The protocols list them. The blocks below name the cases that matter most.

## The studies

### sim2-validation, core studies

Files: [protocol](sim2-validation/PROTOCOL-AMENDMENT.md), [results](sim2-validation/RESULTS.md), [first report](sim2-validation/results/first-report-core.md), [README](sim2-validation/README.md).

- **Aim.** Does the older evidence score (HQ, and TQ, its sum) measure accuracy? Does it fall over time although accuracy is constant? Which rules find the true class of a program?
- **Data.** Programs of 6 core relations over six periods of 5 years; some add 6 more relations. Samples are normal with SE 1/√(n−3); tau is .10 in 2a and 2c, .05 or .15 in 2b and 2bh. Factors include the founding sample, precision, late frequency and overlap (0 or .5, and also .8 outside 2a). Accuracy is constant in 48 cells of 2a and drifts in 96. Study 2b has 10 scenarios in four classes; 2bh has 4 more that were held out. Study 2c has 4, 8 or 16 relations with 3, 6 or 12 meta-analyses each.
- **Estimands.** The share of programs in which HQ declines at constant accuracy (2a). The true class (2b, 2bh). The rejection rate of tests of a revision that changes nothing (2c).
- **Methods.** The older cumulative TQ rule, the V12 rule, a comparison of mean absolute errors, a rule on provenance only, and accuracy rules. Revision tests with clusters by relation, sample, source or row.
- **Measures.** Share with a decline, balanced accuracy, recall, macro-F1, rank reversals, rejection rate at .05.
- **Size.** 2a: 144 cells x 1,000. 2b: 960 x 600 (400 for evaluation, 200 for calibration). 2bh: 384 x 200. 2c: 54 x 1,000. In all 850,800 programs.
- **MC SE.** At most .0006 for balanced accuracy, .0026 for the decline by founder and holdout, .0051 for the averaged rejection rates (calculated).
- **Failures.** Every cell finished. A count of failed programs is not stated.
- **Seeds.** L'Ecuyer-CMRG, one stream for each set and cell, bases 371000 to 375000.
- **Gates.** Passed: the fast code equals `qtp()` in all 33,120 programs checked, 22 of 22 checks at the freeze, no unexpected warning.
- **Fixed before the run.** Yes. It was not blind: the main scenarios and the cut-offs of the accuracy rules were shaped with output from development in view (section 11 of the protocol). No rule result of the held-out scenarios had been seen.
- **Verdict.** There was no pass or fail rule. HQ declined in .820 to .992 of programs at constant accuracy, with every holdout (chance .5; .51 to .56 in the cells without the studied causes). HQ mixes the size of effects with accuracy: it put stagnant programs with large effects above progressive ones with small effects in .987 to .999 of matched sets, CRPS in .014. The main accuracy rule reached a balanced accuracy of .849 (.886 on the held-out scenarios; chance .25).
- **Unfavorable results.** The older TQ rule (.239) and the V12 rule (.156) are below chance (.25). The accuracy rule cannot call a program progressive without provenance data; its balanced accuracy is then .533, while a rule on provenance alone reaches .583. It calls 20% of stagnant programs maturing. Clusters by row or by source reject in up to .315 and .377 with overlap .8.
- **Effect on the package.** No default changed because of a rule of this study. The README of the package reports the results.
- **Deviations.** Three defects of tables. `2b-metadata-silent.csv` is wrong (labels shifted by one class) and is replaced by a [corrected table](sim2-validation/results/2b-metadata-silent-corrected.csv). `2b-crps-scale.csv` lacks a column. `mean_gain` in `2c-rejection.csv` is the CRPS gain in every row. Some rounding was corrected on 2026-12-11. The "full report" of the plan was not written; [see below](#planned-results-that-are-only-in-tables).

### sim2-validation, reviews arm

Files: [protocol](sim2-validation/SUPPLEMENT-REVIEWS-ARM.md), [results](sim2-validation/RESULTS.md), [first report](sim2-validation/results/first-report-reviews.md).

- **Aim.** Do `qtp_reviews()` and `qtp_progress()` compute what they say, and do their tests hold their level?
- **Data.** The scenarios of 2b and the revisions of 2c, with successive reviews as checkpoints.
- **Estimands.** Rejection rates when the effect is stable or the revision changes nothing, and when it is not so.
- **Methods.** The stable-effect test, the change test, the test of a review against the reference, and the conditional gain test.
- **Measures.** Rejection rate at .05, with a band of .025 to .075.
- **Size.** 960 cells x 10 programs and 54 cells x 100, with 200 null draws. 15,000 programs.
- **MC SE.** .0005 for the stable-effect test (R1), .0014 for the gain test (R4).
- **Failures.** None: 0 errors of `qtp_progress()`, 0 broken invariants in 9,600 programs.
- **Seeds.** The same programs as in studies 2b and 2c (the first 10 or 100 of each cell). The null draws use the number of the program as seed.
- **Gates.** Passed (R0).
- **Fixed before the run.** Yes, with the rules R0 to R5.
- **Verdict.** R1 is met: the stable-effect test rejects in .0481 under a stable effect. R4 is met: the gain test rejects in .0496 for fixed theory values. R5: its power is .888.
- **Rules not met, unfavorable results.** The change test does not detect two of the four departures (P3 .043, D1 .042). The stable-effect test detects them with low power (.129 to .460). The gain test rejects in .190 of review pairs under a stable effect, so it must not be used for them.
- **Effect on the package.** The documentation offers the stable-effect test for successive reviews and the gain test only for fixed theory values.

### sim3-defaults

Six tests of defaults that had no support. Files: [joint protocol](sim3-defaults/PROTOCOL.md), [rulings](sim3-defaults/RULINGS.md), [joint report](sim3-defaults/report/REPORT.md), [decisions](sim3-defaults/report/DECISIONS.md), [rerun of rule 5](sim3-defaults/report/RERUN-RULE5.md). The following holds for all six:

- **Fixed before the run.** Yes, in one commit. The protocol says which numbers had been visible (section 8) and which outcomes were expected: the outcomes of CHA-044, REV-056 and SCO-016 and the record of CHB-016 were foreseen, that of SIM-028 in part and that of SIM-012 not.
- **Failures.** 0 failed programs or cells in every test.
- **Deviations.** None stated. The joint protocol lists nine errata in the texts of the tests, written before the run (section 7).
- **Files that are missing here.** The full `cells.csv` of the six tests is not in the repository. The logs and the report hold the numbers.
- **What a C means here.** The runs show that a default fails. They do not show that the new behavior is right.

#### CHB-016

[Protocol](sim3-defaults/CHB-016/protocol.md), [section of the report](sim3-defaults/report/sections/CHB-016.md), [log](sim3-defaults/report/logs/CHB-016-verdict.log).

- **Aim.** Do the cut-offs of `tau_sensitivity` and `tau_hindsight` warn seldom enough in sound programs?
- **Data.** The TPB layout and regular layouts with true tau .05 to .20; two layouts with very precise rows; programs with contaminated rows for power.
- **Estimand.** The share of sound programs with a warning.
- **Methods.** The current cut-offs, cut-offs at the 95th and at the 98.33rd percentile of the null, each with a new rule for sign changes.
- **Measure.** False-warning rate, bound .075.
- **Size.** 15 cells, 34,600 programs. Largest MC SE .013 (cut-off and rate resampled together).
- **Seeds.** L'Ecuyer-CMRG, base 1601601.
- **Gates.** Passed (validity checks of step 0).
- **Verdict.** C for both checks: "UNRESOLVED (layout-dependent)". The current rule warned in .333 (Paule-Mandel tau) and .172 (leave-one-out tau) of sound programs in the TPB layout, and in up to .9035.
- **Rules not met.** No replacement holds in every layout. The strictest one still warns in .6755 and .1090 with very precise rows.
- **Effect on the package.** Both checks give notes and no warning.
- **Later.** The rerun with the release sheet gave the same verdict: .302 and .462.

#### CHA-044

[Protocol](sim3-defaults/CHA-044/protocol.md), [section of the report](sim3-defaults/report/sections/CHA-044.md), [log](sim3-defaults/report/logs/CHA-044-verdict.log).

- **Aim.** Does the coverage check of `qtp_check()` keep its level within a group and across groups?
- **Data.** Groups of 5 to 100 rows whose errors share a part (r² 0 to .80); programs with 5 to 50 groups; the TPB layout; intervals 20% or 40% too narrow, 25% or 67% too wide.
- **Estimand.** The probability of a false verdict in a group and of at least one false warning in a program.
- **Methods.** The old rule (the smaller of two p-values), a Bonferroni rule, a joint test; each with and without a Holm cap across groups.
- **Measure.** Exact probabilities, bound .025 in each direction. Simulation serves the gates and the power.
- **Size.** 2,400 exact cells and 644 simulated ones x 50,000 programs. The deciding values have no MC SE; for the simulated power it is at most .0022 (calculated).
- **Seeds.** L'Ecuyer-CMRG, base 4404401. The reserve base was not needed.
- **Gates.** G0 to G3 passed.
- **Verdict.** C. The old rule reached .0449 in a group and exceeded .025 in 316 of 482 cells. Both alternatives hold it (.0235 and .0250). The bound counts each direction alone. For a false verdict in either direction all three rules exceed .025 (old rule .0686, Bonferroni .0439, joint test .0494).
- **Rules not met.** Without a cap, at least one false warning comes up with a probability of up to .716. With the cap it is at most .0247, but in 18 (joint test) or 22 (Bonferroni) of 92 layouts no data can give a warning.
- **Effect on the package.** The joint test with the Holm cap. The price is fewer correct warnings: .043 instead of .195 for a TPB relation with intervals 40% too narrow.
- **Later.** The rerun on the release sheet was not possible, because the design fixes ten groups and that sheet has twelve. sim7 was made for this.

#### REV-056

[Protocol](sim3-defaults/REV-056/protocol.md), [section of the report](sim3-defaults/report/sections/REV-056.md), [log](sim3-defaults/report/logs/REV-056-verdict.log).

- **Aim.** Is `tau = 0`, the former default of `qtp_compare()`, safe when the true tau is above 0?
- **Data.** 10, 30 or 100 new samples for each of 1 or 8 relations; true tau 0, .1 or .2; four pairs of stated SDs; commitments that are right or biased.
- **Estimand.** The sign of the expected gain, and the rejection rate when both commitments are equally good.
- **Methods.** `tau = 0`, a DL estimate, the true tau, a DL estimate from earlier samples, one DL estimate from all rows.
- **Measures.** Share with the right sign (at least .95) and rejection rate (.025 to .075).
- **Size.** 2,484 cells x 4,000 replications. MC SE .0034 at .05 and .0079 at worst.
- **Seeds.** L'Ecuyer-CMRG, base 5602026.
- **Gates.** All five passed.
- **Verdict.** C. In 841 of 3,312 comparisons `tau = 0` failed and the DL estimate did not, beyond Monte Carlo error.
- **Rules not met.** The estimates fall short too, in 122 (DL for each relation), 486 (one DL estimate for all rows) and 329 comparisons (from earlier samples). So none became the new default.
- **Effect on the package.** `tau` has no default. A call without it stops.
- **Limit.** Most stated SDs in the design differ more than those in the bundled data. The run does not say how often the old default misled in practice.

#### SIM-012

[Protocol](sim3-defaults/SIM-012/protocol.md), [section of the report](sim3-defaults/report/sections/SIM-012.md), [log](sim3-defaults/report/logs/SIM-012-verdict.log).

- **Aim.** Does the stable-effect test of `qtp_progress()` reject too often when results are published selectively and samples grow?
- **Data.** One relation with 93 published samples and three reviews. A result that is not significant is published with probability 1, .5 or .2 (.05 in one cell). Sample sizes are constant or grow 5% a year.
- **Estimand.** The rejection rate while the mean effect of all studies made is stable.
- **Methods.** `qtp_reviews()` and `qtp_progress()` with the defaults and 1,000 null draws.
- **Measure.** Three rejection rates at .05, limit .075.
- **Size.** 14 cells x 10,000 programs. MC SE at most .0028.
- **Seeds.** Mersenne-Twister, base 512000000. Stage 2 was not needed.
- **Gates.** Passed: 80 of 80 checks of the generator; the control cell rejects in .0479, .0465 and .0494.
- **Verdict.** C. One of six deciding cells exceeds the limit: publication probability .2 and growing samples (.08465 for review pairs and .08470 for the relation).
- **Rules not met.** That cell. The cell with the harshest selection (.05) is not settled. The study says nothing about selection as strong as the register cites.
- **Effect on the package.** A documented limit of the test. A bias-adjusted reference got priority, although this run gives no evidence that it would help.

#### SCO-016

[Protocol](sim3-defaults/SCO-016/protocol.md), [section of the report](sim3-defaults/report/sections/SCO-016.md), [log](sim3-defaults/report/logs/SCO-016-verdict.log).

- **Aim.** What happens when a blank SE of a commitment is read as 0?
- **Data.** The 10 scenarios and 96 factor combinations of sim2, with an unstated SD u of 0, .05, .10 or .20.
- **Estimand.** The share of programs whose accuracy label or sign of skill changes.
- **Methods.** Blank read as 0, against the true u. Two rules that fill in a value are only reported.
- **Measures.** Label changes (limit .02), sign changes (limit .05).
- **Size.** 3,840 cells x 50 programs; up to three looks were allowed, and the first decided. MC SE at most .0030.
- **Seeds.** L'Ecuyer-CMRG, base 4160160.
- **Gates.** All seven validity checks passed.
- **Verdict.** C. Labels changed in .061 of programs with u = .05 and in .420 with u = .20 (all scenarios), and in .081 and .524 in the five scenarios without prospective commitments.
- **Rules not met.** All 6 label quantities are above the limit. The 12 sign quantities are below it, as expected.
- **Effect on the package.** `qtp()` stops on a blank SE of such a commitment. It does not do so for commitments derived from a theory or copied from an estimate in the data, because the run does not cover a rule for them.

#### SIM-028

[Protocol](sim3-defaults/SIM-028/protocol.md), [section of the report](sim3-defaults/report/sections/SIM-028.md), [log](sim3-defaults/report/logs/SIM-028-verdict-2.log).

- **Aim.** Do the tests for reviews hold when the review sheets have gaps or errors?
- **Data.** 84 paths: published values off by 0, .5 or 1 SE; blank or fixed-effect tau; 10% to 100% of the members missing, or 10% or 25% added. Each path has a stable cell and one with drift.
- **Estimand.** The rejection rates of the stable-effect test and the change test under a stable effect.
- **Methods.** `qtp_reviews()` and `qtp_progress()` with 1,000 null draws.
- **Measure.** Rejection rate at .05, band .025 to .075.
- **Size.** 168 cells with 400 or 2,200 programs; 26 of them went to 6,000. 268,600 programs. MC SE at most .0029 with 6,000 programs and .0175 with 400 (calculated).
- **Seeds.** L'Ecuyer-CMRG, base 20261211.
- **Gates.** Passed. The control rejects in .0488 and .0504.
- **Verdict.** One record for each path: 21 W, 44 C, 19 U. There is no single verdict.
- **Rules not met.** With all members listed, published values off by .5 or 1 SE make the change test reject in .1263 and .2917, and the stable-effect test in .0867 (not settled) and .2104. With 25% of the members missing and right values the change test rejects in only .0091 to .0145, and with 75% missing in .0023.
- **Effect on the package.** The help says that the simulated sheets are idealized, lists the limits, and says that 19 paths are not shown fit for use.

### sim4-moderator-levels

Files: [protocol](sim4-moderator-levels/protocol.md), [freeze](sim4-moderator-levels/FREEZE.md), [RECORD](sim4-moderator-levels/report/RECORD.md), [correction of the README](sim4-moderator-levels/report/README-CORRECTION.md), [table](sim4-moderator-levels/report/verdict.csv).

- **Aim.** May the levels of a moderator (for example, one type of behavior) be scored as tests of an overall benchmark?
- **Data.** The layout of the TPB sheet. The levels differ by 0, .04, .08, .16 or as in the sheet. In one of the three reviews with scored levels the samples overlap by 0, .5 or .9; in the other two they do not. Labels are independent or fully dependent.
- **Estimand.** Coverage of the 95% intervals, and how often the skill interval misses its target.
- **Methods.** Levels scored (L, the former default), only overall estimates (O), levels set apart (A), and three mixtures.
- **Measures.** Coverage inside .925 to .975, misses inside .025 to .075, false warnings of four coverage checks at most .025, each with 3 MC SEs.
- **Size.** 31 cells x 20,000 programs; in 6 cells 2,000 of them also went through `qtp_check()`. MC SE at most .0035 for pooled coverage, .0095 for the coverage of one label and .0049 for misses (calculated).
- **Failures.** None. The rule would have counted them both ways.
- **Seeds.** Mersenne-Twister, one seed for each program, base 220000000.
- **Gates.** G1, G2 and G4 to G7 passed; both controls passed.
- **Fixed before the run.** Yes, in the third version. Seven rulings came before the run; six of them made it easier to keep the default, and the seventh only adds printed readings. The stricter first version gives the same record. The protocol called C the likeliest record.
- **Verdict.** C. With levels scored, the skill interval missed its own expectation in 7.4% to 8.8% of programs, and the stated SE was too small (.84 to .92 of the true spread).
- **Rules not met.** That interval fails in 7 of 18 deciding cells and is unresolved in 11. Against the target of independent reviews it fails in 16 of 18. The level rows of Int_to_Beh are covered in only .901 to .908 at the spread of the sheet. Two more labels fail, which [the RECORD does not name](#planned-results-that-are-only-in-tables). Three of the four coverage checks warn too often; one of them does so with overall estimates only as well.
- **Effect on the package.** 93 rows of the TPB sheet are set apart. The number of scored rows went from 345 to 264, and the CRPS skill from −.023070 to −.020717.
- **Deviations.** The README of the folder is older than the run and says that no run was made; a correction stands beside it.

### sim5-fitted-tau

Files: [protocol](sim5-fitted-tau/protocol.md), [freeze](sim5-fitted-tau/FREEZE.md), [RECORD](sim5-fitted-tau/report/RECORD.md), [table](sim5-fitted-tau/report/cells.csv).

- **Aim.** How many rows does a relation need before the default tau gives right intervals, and does another tau need fewer?
- **Data.** 560 regular cells: 2, 3, 5, 10 or 20 rows in 4 or 12 relations, true tau 0 to .15, commitments from the data or from a theory, right or off by .10. Also 14 cells with the TPB layout.
- **Estimand.** Coverage of the 95% intervals of the commitment and of the reference; the distance from the skill under the true tau.
- **Methods.** Tau of each relation (the default), one tau for all, strictly earlier rows, three mixtures, and the true tau.
- **Measure.** The share of the 56 deciding cells with coverage inside .925 to .975 by 2 MC SEs.
- **Size.** 574 cells x 10,000 programs. MC SE of coverage at most .0031 (calculated).
- **Failures.** Not stated. The table has results for all 574 cells.
- **Seeds.** Fixed for each cell, from 461200001.
- **Gates.** The fast code equals `qtp()` in 76 cells. The true tau had to pass in every deciding cell, or the verdict script prints VOID. It passes in all 287 (calculated).
- **Fixed before the run.** Yes.
- **Verdict.** C-ALT: one tau for all relations needs 10 rows, the default 20.
- **Rules not met.** The default passes in 0, 0, .41, .98 and 1 of the cells with 2, 3, 5, 10 and 20 rows. With 10 rows it misses by one cell. With 2 rows the coverage of a value from a theory falls to .766, while a benchmark from the data is always covered, also a wrong one. `tau = "prequential"` passes in at most .29.
- **Effect on the package.** No default changed. The limit is documented, together with sim6.
- **Later.** After the run it was seen that small relations of the TPB sheet vary less than large ones, which this design does not have. sim6 was made for that.

### sim6-tau-by-size

Files: [protocol](sim6-tau-by-size/protocol.md), [freeze](sim6-tau-by-size/FREEZE.md), [RECORD](sim6-tau-by-size/report/RECORD.md), [printout](sim6-tau-by-size/report/verdict.txt), [table](sim6-tau-by-size/report/cells.csv).

- **Aim.** Which tau should small relations use when they vary less, or more, than large ones?
- **Data.** 144 cells that mix relations of 2, 3 or 5 rows with relations of 20 rows; 6 cells with the TPB layout.
- **Estimand.** As in sim5, for small and large relations apart.
- **Methods.** The default, one tau for all, two mixtures (tau of all or of the small relations below 10 rows), and the true tau.
- **Measures.** Four conditions for another tau: at least as many calibrated cells as the default for small and for large relations, no larger skill error, no TPB cell lost, and more calibrated cells for small relations in all.
- **Size.** 150 cells x 10,000 programs. MC SE of coverage at most .0024 (calculated).
- **Failures.** Not stated. The table has results for all 150 cells.
- **Seeds.** Fixed for each cell, from 461300001.
- **Gates.** The true tau had to pass for small and large relations in every cell, or the verdict script prints VOID. It passes in all 300 cases (calculated).
- **Fixed before the run.** Yes. A trial of 200 programs for each cell had been run; the freeze says that its results were not read.
- **Verdict.** C-LIMIT: the default stays, with a documented minimum size.
- **Rules not met.** No alternative met all four conditions. The best one lost one TPB cell that the default passes (coverage .918 against .969). The default itself is calibrated in only .13 to .17 of the cells for small relations. With 2 rows nothing is reliable.
- **Effect on the package.** No default changed. The help, the summary and a note of `qtp_check()` state the limit.
- **Later.** sim5 proposes one tau for all and this study rejects it. Both records stand; the RECORD says why this one has more weight.

### sim7-coverage-release

Files: [protocol](sim7-coverage-release/protocol.md), [freeze](sim7-coverage-release/FREEZE.md), [RECORD](sim7-coverage-release/report/RECORD.md), [printout](sim7-coverage-release/report/verdict.txt).

- **Aim.** Does the record of CHA-044 hold for the sheet that the package ships?
- **Data, estimand, methods, measures.** As in CHA-044, with the 12 tested groups of the bundled sheet.
- **Size.** 2,400 exact cells and 644 simulated ones x 50,000 programs. MC SE at most .0022 for a rate in a program; the deciding values are exact.
- **Failures.** 0.
- **Seeds.** Those of CHA-044 (base 4404401).
- **Gates.** G0 to G3 passed.
- **Fixed before the run.** Yes. The protocol expected this verdict and left four entries of the list of blind layouts open.
- **Verdict.** "COVERED, BLIND LIST CHANGED": the same verdict as CHA-044, and one more entry in the list of layouts and directions in which the check cannot warn. The number of such layouts stays at 18 of 92. The RECORD says that this is not a warrant.
- **Unfavorable results.** The check seldom warns on the bundled sheet: a commitment relation with intervals 40% too narrow gets a correct warning in .034 of programs, against .168 without the cap.
- **Effect on the package.** Only numbers in `?qtp_check`.
- **Not covered.** The case of an estimated tau; sim8 and sim9 show that it matters.

### sim8-check-severity

Files: [protocol](sim8-check-severity/protocol.md), [freeze](sim8-check-severity/FREEZE.md), [RECORD](sim8-check-severity/report/RECORD.md), [chance](sim8-check-severity/report/chance.csv), [detection](sim8-check-severity/report/detection.csv).

- **Aim.** Which of seven checks of `qtp_check()`, all notes by then, may give a warning again?
- **Data.** 18 layouts of sound programs. 12 cells with one violation each: biased commitments, intervals too narrow, heavy tails, dependence within a source, one wrong row.
- **Estimand.** The probability of passing the cut-off by chance, and of finding the violation the check is for.
- **Methods.** The current cut-offs, and new ones for three checks.
- **Measures.** By chance at most .05 in every layout (C1); found in at least .80 of TPB programs (C2); the violation changes a reported number (C3).
- **Size.** 18 cells x 3,000 programs (some checks on the first 500) and 12 cells x 500; 60,000 programs. MC SE at most .007 for the chance rates of the two checks that passed, .022 for the others.
- **Failures.** None.
- **Seeds.** Base 610000000, plus 100,000 for each layout, plus the number of the program.
- **Gates.** G1 to G4 passed.
- **Fixed before the run.** Yes. The five N and the outcome of `icc_z` were expected.
- **Verdict.** W-ALT for `pit_commitment` and `icc_z`, each with a new cut-off. N for the other five.
- **Rules not met.** Chance alone passes the cut-offs of `tails`, `tau_dl_outside_ci`, `tau_estimator_ratio` and `tau_influential_row` in up to .808, .968, .794 and 1.000 of sound programs. `pit_reference` finds heavy tails in .002. `pit_commitment` finds a bias that goes in both directions in only .420.
- **Found besides.** `ref_coverage_narrow`, which could warn then, warned in .088 of sound TPB programs.
- **Later.** Programs with few estimates for each relation, run after the record, pass the new cut-off of `pit_commitment` by chance in up to .850. sim11 found a similar problem for `icc_z`.
- **Effect on the package.** New cut-offs for `pit_commitment`, `pit_reference` and `icc_z`. All seven checks still give at most a note.
- **Deviations.** The run was stopped once and continued. A merge touched its folder for a moment; the code was the same before and after.

### sim9-coverage-uneven

Files: [protocol](sim9-coverage-uneven/protocol.md), [RECORD](sim9-coverage-uneven/report/RECORD.md), [printout](sim9-coverage-uneven/report/verdict.txt).

- **Aim.** Settle an open point of sim8: how often do the coverage checks warn by chance when the SEs are very uneven?
- **Data.** One layout of sim8 with SEs from .005 to .10 and true tau .15; tau is estimated.
- **Estimand and measure.** The share of sound programs with a warning, bound .05 with 2 MC SEs.
- **Methods.** The four coverage checks.
- **Size.** 1 cell x 6,000 new programs. MC SE .0032.
- **Failures.** None. An error would have counted as a warning.
- **Seeds.** The generator of sim8, programs 10,001 to 16,000.
- **Gates.** Passed: programs 1 to 500 give the warnings of sim8.
- **Fixed before the run.** Yes. The protocol expected `coverage_narrow` to fail.
- **Verdict.** `coverage_narrow` (.066) and `ref_coverage_narrow` (.064) fail. The two "wide" checks warned almost never.
- **Effect on the package.** Both "narrow" checks give at most a note when tau is estimated, which is the default. This also rests on sim8.

### sim10-dependence-test

Files: [protocol](sim10-dependence-test/protocol.md), [RECORD](sim10-dependence-test/report/RECORD.md), [table](sim10-dependence-test/report/shares.csv).

- **Aim.** Does the F test of `icc_z` take a wrong commitment for dependence between rows of one source?
- **Data.** 24 layouts with independent rows and commitments that are right on average or off by one predictive SD; 3 layouts with dependence (.3); 2 with small-study effects.
- **Estimand.** The probability of p < .025.
- **Methods.** Test Z on the standardized errors (from sim8) and test E on the estimates, which uses no commitment.
- **Measures.** At most .05 without dependence, at least .80 with dependence in the TPB layout.
- **Size.** 53 cells, 490,000 programs. MC SE at most .0050 without dependence and .0112 with it (calculated).
- **Failures.** None.
- **Seeds.** The generator of sim8, programs from 20,001.
- **Gates.** Four passed.
- **Fixed before the run.** Yes. Trials with other programs had already shown the fault of test Z.
- **Verdict.** E replaces Z.
- **Rules not met.** Z passes in up to .874 of programs with independent rows and a wrong commitment, and is above .05 by 2 MC SEs in five layouts. E stays at or below .036.
- **Unfavorable results for E.** In a small program (4 relations of 12 rows) it finds dependence in only .516. With small-study effects it passes in .051 in one layout. In two of the 24 layouts nothing can be tested, so their rates are 0 by construction.
- **Effect on the package.** `icc_z` uses test E.

### sim11-small-relations

Files: [protocol](sim11-small-relations/protocol.md), [RECORD](sim11-small-relations/report/RECORD.md), [table](sim11-small-relations/report/shares.csv), [later check](sim11-small-relations/report/afterwards.csv).

- **Aim.** How many estimates must a relation have before test E may use it?
- **Data.** 216 layouts with 1 to 8 relations of 2 to 12 estimates and independent rows; the TPB layout with and without dependence.
- **Estimand.** The probability of p < .025.
- **Methods.** Test E on relations with at least K = 2, 3, 4, 5 or 8 estimates.
- **Measures.** Largest share over all layouts, plus 2 MC SEs, at most .05; detection in the TPB layout.
- **Size.** 216 layouts x 3,000 programs, 13 of them 20,000 (869,000), and 6,000 TPB programs. MC SE at most .0065, and .0036 for K = 5.
- **Failures.** None.
- **Seeds.** L'Ecuyer-CMRG; the seed is the number of the program, and TPB programs start at 80,001.
- **Gates.** Three passed.
- **Fixed before the run.** Yes. A trial with 800 programs for each layout had shown similar shares.
- **Verdict.** Rule 1, K = 5: the largest share is .041, and dependence is found in .991.
- **Rules not met.** With K = 2 or 3 the test passes by chance in up to .152, with K = 4 in up to .083.
- **Later, unfavorable.** A check after the run, outside the fixed rule, used up to 32 relations and the default of `qtp()`, which leaves out the founding source. There the share reached .095 with K = 5, and .060 with all rows.
- **Effect on the package.** `icc_z` uses relations with at least five estimates and gives at most a note. Replaced after sim20 by a sign-flip test.

### sim12-few-samples

Files: [protocol](sim12-few-samples/protocol.md), [RECORD](sim12-few-samples/report/RECORD.md), [table](sim12-few-samples/report/rates.csv), [shared members](sim12-few-samples/report/shared.csv), [exact sizes](sim12-few-samples/report/exact.csv).

- **Aim.** Do the tests of `qtp_progress()` hold their level when few samples estimate tau, and does the repaired version?
- **Data.** One relation with three reviews and 3 to 40 samples. The members of the reviews are all, half or not in the data. One arm has three samples in each paper; one arm has a real change. Part B has 3, 5 or 8 reviews that share members.
- **Estimand.** Rejection rates of seven tests at .05, under a stable effect and under a change.
- **Methods.** Tau taken as known (until version 0.3.0) and the repaired tests, in which each null draw has its own tau. 400 null draws.
- **Measures.** Rates above .075 by 2 MC SEs; loss of power above .05 by 2 MC SEs.
- **Size.** Part A 102 layouts x 1,200 programs, 12 of them 6,000. Part B 18 x 1,200. Exact sizes 3 x 4,800. In all 216,000. MC SE at most .0076 for the level of the repaired tests, .0114 for that of the old ones, .0144 for power and .0100 in part B (calculated).
- **Failures.** None.
- **Seeds.** L'Ecuyer-CMRG; the seed is the number of the program.
- **Gates.** Three passed.
- **Fixed before the run.** Yes.
- **Verdict.** Rule 1 is met: the error of the old tests is real (.148 with 5 samples, .108 with 10). For samples from as many papers the repaired tests stay at or below .068 with 5 or more samples.
- **Rules not met.** **Rule 2:** 23 of 84 repaired tests in the arm with three samples in each paper are above .075, up to .143. So the repair was "not adopted by this study as it stands". **Rule 3:** the loss of power is above .05 in two tests with 20 samples (.073 and .064). With 10 samples it is up to .283. When all members are in the data, the repaired change test rejects too seldom (.011 with 10 samples).
- **Part B.** When later reviews share members that the first does not have, the option `first` rejects in up to .138 with 8 reviews. These are not upper limits: a calculation gives .179.
- **Explanation after the run.** The reviews in the failing arm stated wrong SEs. This does not change the record; sim13 tested it.
- **Effect on the package.** The maintainer accepted the loss of power on 2026-12-23. The repaired tests were written before sim12 ran and were adopted for version 1.0.0 after sim13.
- **Deviations.** The reviews of the paper arm pooled 10, 20 and 30 papers, while the protocol says samples. The RECORD says that the code changed afterwards in rounding, printing and issues only, and that the p-values of one program of each layout are the same.

### sim13-paper-reviews

Files: [protocol](sim13-paper-reviews/protocol.md), [RECORD](sim13-paper-reviews/report/RECORD.md), [table](sim13-paper-reviews/report/rates.csv), [calculation](sim13-paper-reviews/report/ignored.csv).

- **Aim.** Repeat the arm in which sim12 failed, with reviews that state right SEs.
- **Data.** One relation, three reviews whose members are not in the data, 3, 6 or 12 papers of three samples, true tau .05 or .15, correlation within papers .5 or .9.
- **Estimand.** Rejection rates of seven tests under a stable effect.
- **Methods.** The repaired tests with estimated values, and with the true tau and correlation.
- **Measure.** Rates above .075 by 2 MC SEs.
- **Size.** 24 layouts x 1,200 programs, 16 of them 6,000 (105,600), and 2 x 4,800 for the calculation. MC SE at most .0069 (calculated).
- **Failures.** None.
- **Seeds.** L'Ecuyer-CMRG, 13,000,000 plus the number of the program.
- **Gates.** Two passed: wrong SEs give .112 and .155, the calculation .110 and .155.
- **Fixed before the run.** Yes, after the results of sim12 were known.
- **Verdict.** Rule 1 is met with 6 or 12 papers (at most .074). The repaired tests are adopted.
- **Rules not met.** With 3 papers six tests are above .075 by 2 MC SEs, up to .102. All six are stable-effect tests of the CRPS with tau .15. Four more have a rate above .075, but not by 2 MC SEs (calculated).
- **Not studied.** Power. Papers between 3 and 6, and other numbers of samples in a paper.
- **Effect on the package.** Version 1.0.0 has the repaired tests. The help states the limit with 3 papers.

### skill-interval

Files: [README](skill-interval/README.md), [script](skill-interval/run.R), [output](skill-interval/output.txt).

- **Aim.** Which question does the printed 95% interval of the mean CRPS skill answer?
- **Data.** The TPB layout and five regular layouts, with a known tau and right SEs.
- **Estimands.** The mean skill of the commitments that were scored, and that of commitments of their kind.
- **Methods.** Intervals with clusters by source, by relation and by both.
- **Measure.** The share of programs in which the interval misses the target; .05 is right.
- **Size.** 6 layouts x 6,000 programs. MC SE at most .007.
- **Failures.** Not stated. **Gates.** None.
- **Seeds.** `set.seed(20261222)`.
- **Fixed before the run.** No. The README says that this is a check without a protocol fixed in advance. It decides no default.
- **Result.** For the scored commitments the interval misses in .004 to .041, so it is somewhat wide. **For commitments of their kind it misses in up to .501 (TPB layout).** Clusters by relation reduce this to .178, which is still too much.
- **Effect on the package.** The documentation says which question the interval answers.

## Planned results that are only in tables

These results were promised by a protocol or computed by its script, and no RECORD or results text of the study discusses them. The numbers were taken from the named files for this list. None of them decided a record.

**sim2-validation.** The protocol (section 13) plans a "full report" with full factor tables, threshold sensitivity, a leave-one-level-out table and analyses of the realized truth. It was not written. The tables are in `sim2-validation/results/full/tables/`.

- **Coverage of the 95% intervals.** No text of sim2 gives it, although `studies/README.md` says that the scores are calibrated with many rows, and sim5 builds on that. In [`2b-calibration.csv`](sim2-validation/results/full/tables/2b-calibration.csv) coverage is .950 in the two scenarios with right commitments (M and M_scope). In [`2a-decline.csv`](sim2-validation/results/full/tables/2a-decline.csv), at constant accuracy, it is .968 without a holdout, .964 with `source` or `later`, and .937 at study level.
- **What drives the decline of HQ.** In `2a-decline.csv` (holdout `source`) it comes up in .717 of programs with core relations only and in 1.000 with added relations; in .793 with constant and in .924 with declining precision.
- **The realized truth.** In [`2b-latent-agreement.csv`](sim2-validation/results/full/tables/2b-latent-agreement.csv) the class that a program really had, on the absolute scale, agrees with the intended class in only .231 (precise founder: .652) of M programs and .486 of D2 programs with an imprecise founder. On the calibrated scale M reaches .935. The balanced accuracy of the main rule against the realized class is .860 ([`2b-recall-realized-truth.csv`](sim2-validation/results/full/tables/2b-recall-realized-truth.csv)).
- **Cut-offs.** Tuned at one tau and used at the other, the accuracy rule reaches .838 and .931; tuned at the same tau, .941 and .852 ([`2b-lofo-tau.csv`](sim2-validation/results/full/tables/2b-lofo-tau.csv)). Other values of the V12 parameter give .153 and .167 ([`2b-recall.csv`](sim2-validation/results/full/tables/2b-recall.csv)); `first-report-core.md` prints them without a comment.
- **Revision tests inside study 2b.** In scenario S2, where nothing changes, clusters by sample reject in .078 without overlap, and clusters by relation in .050. The power by relation is .945 (P1), .857 (D2) and .612 (P3) ([`2b-revision-tests.csv`](sim2-validation/results/full/tables/2b-revision-tests.csv)).
- **Power in study 2c.** At least .908 for every gain and cluster ([`2c-summary.csv`](sim2-validation/results/full/tables/2c-summary.csv)). `RESULTS.md` only points to the file.
- **Also without a text:** [`2b-by-founder.csv`](sim2-validation/results/full/tables/2b-by-founder.csv), [`2b-false-positives.csv`](sim2-validation/results/full/tables/2b-false-positives.csv), [`2b-weak-contrast-M-S1.csv`](sim2-validation/results/full/tables/2b-weak-contrast-M-S1.csv), [`2b-zero-crossing.csv`](sim2-validation/results/full/tables/2b-zero-crossing.csv), [`2b-crps-scale.csv`](sim2-validation/results/full/tables/2b-crps-scale.csv), [`2bh-latent-agreement.csv`](sim2-validation/results/full/tables/2bh-latent-agreement.csv) and most of [`2a-periods.csv`](sim2-validation/results/full/tables/2a-periods.csv). The cells with drift of study 2a are printed in `first-report-core.md` but not discussed in `RESULTS.md`.

**sim3-defaults.** The numbers are in the logs.

- **SIM-012, log score.** In the cell that exceeds the limit, the log-score versions of the test reject a little more often than the CRPS versions: .0890 (pairs) and .0870 (relation). The change test rejects in .0566 ([log](sim3-defaults/report/logs/SIM-012-verdict.log)).
- **CHB-016.** The rates of one layout with prequential fits (cell 8), and those of cut-offs that were rounded or that leave out one deciding cell ([log](sim3-defaults/report/logs/CHB-016-verdict.log)).
- **SCO-016.** The deciding quantities for each scenario and factor level (table S8). A few are not settled: the label changes in P2 (.0248 with u = .10, .0213 with u = .20) and D2 (.0208 with u = .05), and the sign changes in P3 (.0462 with u = .10) ([log](sim3-defaults/report/logs/SCO-016-verdict.log)).
- **SIM-028.** The rates for each single pair of reviews ([log](sim3-defaults/report/logs/SIM-028-verdict-2.log)). Power under drift is only summed up in the report.

**sim4-moderator-levels.** In [`verdict.csv`](sim4-moderator-levels/report/verdict.csv) and [`verdict-paired.csv`](sim4-moderator-levels/report/verdict-paired.csv):

- **Coverage of single labels.** The RECORD names only Int_to_Beh, and only its 6 failures at the spread of the sheet. That label fails in one more of the 18 deciding level cells (.913, spread .04). For 206 of the 324 label measures in these cells the run gives no decision.
  - **PastBeh_to_Beh** fails in 12 of the 18 cells, all with spread 0 or .04: its level rows are covered too often (.983 to .989), and so are all its scored rows (.982 to .985). The label also fails in all 18 cells with overall estimates only (.988 to .990) and with the levels set apart, as in the present sheet (1.000).
  - **PastBeh_to_Int** fails in 5 of the 18 cells, all with spread 0: its level rows are covered too often as well (.978 to .980).
  - The frozen rule attributes neither of these two to the levels, because the comparison without levels fails too (`verdict-paired.csv`).
- **The tau checks (K2) and the tail checks (K3).** With levels scored, `tau_influential_row` comes up in .82 to .87 of programs, against .38 to .54 with overall estimates only. `tau_dl_outside_ci` comes up in .70 to .86, against .60 to .76. The `tails` check comes up in .28 to .35 for the commitments (against .25 to .34) and in .10 to .28 for the reference (against .05 to .25).
- **The overall-only target (M5).** The skill interval misses it in .080 to .089 in the deciding level cells, and in up to .138 with wider spreads.
- The readings with a *t* critical value, and the oracle version.

**sim5-fitted-tau.** The error of the log-score skill ([`cells.csv`](sim5-fitted-tau/report/cells.csv)). Over the regular cells it is .637 with the default and .323 with one tau for all. With 10 and 20 rows the default is the better one (.250 against .281; .222 against .286).

**sim6-tau-by-size.** The skill errors are described in words in the RECORD; the numbers are in [`verdict.txt`](sim6-tau-by-size/report/verdict.txt).

**sim7-coverage-release.** The power against intervals that are 20% too narrow and against intervals that are too wide, and the rates by shared error ([`verdict.txt`](sim7-coverage-release/report/verdict.txt)).

**sim8-check-severity.**

- **What a check reacts to.** [`detection.csv`](sim8-check-severity/report/detection.csv) has the rate of every check under every violation. `tails` comes up in 1.000 of TPB programs with biased commitments, more often than under the violation it is for (.884). `tau_dl_outside_ci` comes up in .840 both with biased commitments and by chance.
- **Other cut-offs.** [`curves.csv`](sim8-check-severity/report/curves.csv) shows which share of sound programs passes other cut-offs. The RECORD only names the file.
- **Log-score skill and mean z²** under each violation ([`effects.csv`](sim8-check-severity/report/effects.csv)).

**sim12-few-samples and sim13-paper-reviews.** Two of the seven tests, those of a review against the reference, have no numbers of their own in either RECORD. Under a stable effect the repaired versions reject in at most .077 (sim12, 3 papers) and .075 (sim13, 3 papers). In sim12 the same holds for two more parts: reviews with half of their members in the data (old tests up to .124 with 5 samples, repaired tests up to .057), and the old tests with three samples in each paper (up to .230) (`rates.csv` of both studies).

**skill-interval.** Intervals with clusters by source and relation together miss in .003 (scored commitments) and .176 (commitments of their kind) in the TPB layout ([`output.txt`](skill-interval/output.txt)).

## What none of these studies covers

- **Real research programs.** Agreement with simulated classes does not show that the scores or labels are right for real theories. sim2 says so.
- **Effects and errors that are not normal.** Only sim8 has errors with heavy tails, as a violation to be found. This and wrong SEs were studied later, in [`sim17-distributions`](sim17-distributions/report/RECORD.md), which is not part of this table.
- **Wrong SEs.** Nearly all studies take them as known and right. The exceptions are the wrong row of sim8, the reviews of the paper arm of sim12 (repeated in a gate of sim13) and the review sheets of SIM-028.
- **Selective publication and the scores.** Only SIM-012 studies selection, and only for the tests of `qtp_progress()`. sim10 raises every estimate by its SE in two layouts, for one test. What selection does to skill, coverage and the other checks was studied later, in [`sim15-selection`](sim15-selection/report/RECORD.md), which is not part of this table. None has p-hacking.
- **The SEs of particular effect sizes.** The generators draw normal estimates with a given SE. No protocol names a standardized mean difference, an odds ratio or a binary outcome.
- **Other ways to estimate tau.** DL is the only estimator of the tested fits. Paule-Mandel and leave-one-out appear only as comparisons in CHB-016, and Paule-Mandel sets the true tau of the TPB layout in some studies.
- **Fits of `qtp_reviews()`** in the tests of the checks (sim8, sim10, sim11) and of the default tau (sim5, sim6).
- **Small programs and relations.** With 4 relations of 12 rows, the new rules of sim8 find a bias in .558 and dependence in .518 of programs, and test E of sim10 finds dependence in .516. sim5 names relations with a single usable row as not covered.
- **Several violations at once, and other sizes.** sim8 has one violation of one size in each program.
- **Papers with other than three samples,** or with 4 or 5 papers (sim12, sim13). The power of the tests in that layout is not known.
- **Few samples in several relations.** sim12 and sim13 have one relation, and SIM-012 too.
- **All checks together.** CHA-044 leaves out the verdict over all checks. sim8 looks at the warnings on one assumption, not at all at once.
- **The new behavior after a C.** The runs of sim3 show that a default fails. Of the changes that followed, only the coverage rule was tested again (sim7 to sim9). With an estimated tau its two "narrow" checks failed.
- **Other methods to judge a theory.** Apart from the label rules of sim2, none of these studies compares the package with other methods.
- **A repetition by others.** No file names a run by another group. The rules, the code and the records come from the same project.

## Not stated

- **sim2, core:** a count of failed programs.
- **sim5, sim6:** failed programs. That the gate on the true tau passed is not in the RECORDs; the printouts show it.
- **sim6:** whether the fast code was compared with `qtp()`. `run.R` has a mode for it, but no file gives a result.
- **sim5, sim6, sim8 to sim13:** the start of the run ([table](#were-the-rules-fixed-before-the-run)). **sim9:** also how long it took.
- **sim12, sim13:** the seeds are only in `run.R`, not in the protocol or the RECORD.
- **skill-interval:** failed programs and the version of the package.
