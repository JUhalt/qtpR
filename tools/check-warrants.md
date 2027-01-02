# Which checks of `qtp_check()` can warn

*2026-12-21, issue 45; in the package since 0.2.0. Updated 2026-12-22 for 0.3.0.*

**The rule** (accepted 2026-12-20 with the 1.0 plan): a check whose cut-off has no support from the literature or from our own simulation reports a note, not a warning or a failure.

**How it was applied.** A check keeps WARN or FAIL when one of these holds:

1. published work supports the cut-off, or shows how often the test is wrong by chance;
2. a simulation of this project that was frozen before it ran does so;
3. the finding is a contradiction in the data that needs no cut-off.

A scratch calculation made for the register is not enough, since the register calls those provisional.

## Checks that keep WARN or FAIL

| Check | Can give | Support | Register |
|---|---|---|---|
| `ci_consistency`: lower bound above upper bound | FAIL | contradiction in the data | CHB-003 |
| `cluster_df` below 4 | FAIL | Tipton (2015); Fisher & Tipton (2015) | CHA-068, CHB-020 |
| `effect_type`: commitment and scored rows of different types | FAIL | Schmidt & Hunter (2015); Roth et al. (2018); no cut-off involved | CHB-030, CHA-047 |
| `effect_type`: mixed types | WARN | same | CHB-030 |
| `overlap`: sources known to share primary studies | WARN | `studies/sim2-validation`: false positives of .19 to .38 instead of .05 | CHB-022 |
| `ref_coverage_wide`; `coverage_narrow`, `ref_coverage_narrow` only with a supplied tau (since 2026-12-22). `coverage_wide` no longer warns (since 2026-12-25). See below | WARN | `studies/sim3-defaults`, repeated for the sheet of release 1.0.0 in `studies/sim7-coverage-release` and for the present sheet in `studies/sim23-coverage-sheet`: false warnings at most .0247 per direction | CHA-044 |
| `trend`, with a new test (proposed 2027-01-01, see below) | WARN | A proof for normal effects (Bakirov & Székely, 2005) and `studies/sim19-trend-sources`; .05 divided by the number of relations | CHB-033, CHB-034 |

Two of these are judgment calls:

- **Coverage.** The frozen test ended in record C, which is not a warrant for the rule as a default. It did measure the false-warning rate, and the maintainer chose the rule on 2026-12-19 with that rate in view, so it keeps WARN. It was tested with known tau only.
- **Trend.** The level .05 is a convention. The minimum of 5 pairs follows from a rule of sim19 that was fixed before its run: a power of .50 for a drift of 3 SDs. The .50 and the 3 are judgment.

## Tested since: which notes may warn again (2026-12-22)

`studies/sim8-check-severity`, frozen before its run, tested seven checks for `qtp()` fits with the default tau. By the frozen rule two qualify, each with a new cut-off: `icc_z` and `pit_commitment`. **Both stay notes all the same**, because later runs found sound programs in which chance passes them too often (below). `pit_reference` uses the new PIT rule too. So the rows of these three checks in the tables below describe the former rules. The violations: every commitment off by one predictive SD (`pit_commitment`), errors within a source that correlate .3 (`icc_z`), t errors with 3 df (`pit_reference`), a stated predictive SD of .8 of the true one (`tails`), and one row 3.4 SDs off with an SE ten times too small (the tau checks).

| Check | Record | Chance passes it, TPB layout; worst layout | It finds its violation, TPB layout |
|---|---|---|---|
| `pit_commitment`, twice the median p below .05 | may warn (withdrawn, see below) | .018; .030 | .978 |
| `icc_z`, F test of source after relation below .025 (on z; replaced twice, see below) | may warn (withdrawn, see below) | .015; .032 | .998 |
| `pit_reference`, twice the median p below .05 | stays a note | .000; .040 | .000 |
| `tails` | stays a note | .329; .808 | .884 |
| `tau_dl_outside_ci` | stays a note | .840; .968 | .614 |
| `tau_estimator_ratio` | stays a note | .734; .794 | .048 |
| `tau_influential_row` | stays a note | .994; 1.000 | .846 |

**`icc_z` has a new test since `studies/sim10-dependence-test` (2026-12-22).** The F test of sim8 took z = (estimate - commitment) / predictive SD. When commitments are off and SEs differ between sources, z is alike within a source although the rows are independent. That test then passed in up to .874 of programs. sim8 did not see it, because its sound programs had commitments that were right on average. From then on `icc_z` tested the estimates, without the commitments: chance passed the test in .019 (TPB layout) and at most .036 of programs in 24 layouts, whether the commitments were right or off, and it found the dependence in .989. The rule was frozen before the run.

**From `studies/sim11-small-relations` (2026-12-22) on it used relations with at least five estimates, and it gives at most a note.** With two estimates in a relation, a DerSimonian-Laird tau above 0 makes their standardized difference exactly 1. In programs of small relations the F test then passed p < .025 far too often: up to .152 with two or three estimates per relation and .083 with four. sim10 had no such program. With five or more, chance passes it in at most .041 of programs in each of 90 layouts (.018 in the TPB layout), and it still finds the dependence in .991. The rule was frozen before the run. The study did not leave out all rows of the founding source, as `qtp()` does by default. A check afterwards did, with no heterogeneity and one SE per source: up to .095 with five estimates per relation, .081 with six, .046 with eight and .036 with twelve. So the check has no support as a warning (issue 45).

**A sign-flip test replaced the F test after `studies/sim20-check-levels` (2027-01-01).** It is past its cut-off when p < .05. It needs at least five links between relations: the relations with rows of several sources, minus the separate groups that they form. With independent relations, symmetric errors and no link between estimates and SEs it is exact, also with an estimated tau and few estimates per relation. In the simulation of such programs the largest rate was .054. The F test passed in up to .158. By the frozen rule the new test gives at most a note too: when small studies give larger estimates and one relation has far more rows than the others, chance passes it in up to .269. It does not see dependence within one relation.

**`pit_commitment` gives at most a note too.** Programs with few estimates per relation and exact commitments were run after sim8 (`studies/sim8-check-severity/report/small-relations.R`). With commitments that are right and a true tau of .15, chance passes the rule in .447 to .850 of programs with two estimates per relation and in .077 to .117 with five. The test finds the error of the estimated tau, and more relations make this error easier to find. So no minimum number of estimates per relation gives a level that holds in every program. The same holds with a supplied tau: with 1.5 times the true tau the check was past its cut-off in up to .785 of programs with right commitments (`studies/sim20-check-levels`).

**The coverage checks come first.** Their support in the table above holds for a known tau. With an estimated tau, `ref_coverage_narrow` warned in .088 (SE .013) of sound programs in the TPB layout, and `coverage_narrow` in .066 (SE .003) with very uneven SEs (`studies/sim9-coverage-uneven`: fails). By the rule of issue 45, `coverage_narrow` and `ref_coverage_narrow` now give a note for such fits. `pit_serious` has no effect any more.

## Two more limits on warnings (2026-12-25)

The maintainer accepted these changes on 2026-12-25. The reasons differ. `trend` broke the rule of issue 45, by which a check may warn only if chance passes its cut-off in at most 5% of sound programs. `coverage_wide` kept that rule with normal effects and right SEs, but it blamed right commitments when the effects or the SEs were not as the model assumes.

- **`coverage_wide` gives at most a note.** For an estimated tau, `studies/sim17-distributions` had fixed before its run that the check should lose its warning if it warned about a right commitment in more than .075 of the programs of a cell in which it blames a right commitment. It did so in up to .612. The effects were not normal there, or the SEs were too large. With normal effects and right SEs the rate was at most .02.
- **The same with a supplied tau.** When effects are not normal, a known tau does not help. By the exact calculation in the protocol of sim17 (statement 5), with six relations of 40 studies, the check warned about a right commitment in .546 of programs with t effects (3 df) and in .683 with a second population, when tau is large against the SEs. With normal effects the rate is .019. The warning also seldom found a stated SD that is too wide: with six relations of 20 studies it came in at most .015 of programs whose stated SD was 2 to 10 times too wide (`studies/stated-uncertainty`, exact, known tau). It did find a supplied tau that is much too large, but `ref_coverage_wide` finds that about as often (`studies/supplied-tau-too-large`).
- **`trend` gives at most a note in a relation where a source has several estimates.** The test treats all estimates as independent. In `studies/sim14-simple-methods` it warned in .064 to .157 of sound programs with two estimates per source whose true effects correlate .5 (10 or more estimates per relation), and in .045 to .055 with one estimate per source (mean .050). The other way out is one mean per source, which needs a test of its own (issue 67). **Answered on 2027-01-01, see the next section.**

**`ref_coverage_wide` keeps its warning.** It warned in up to .52 of 100 programs per cell in `studies/sim17-distributions` (a second population, tau .25, 40 studies). Its message is that the model that both forecasters share does not fit, and in these programs that is true, because the effects are not normal. It says nothing about the commitment. With normal effects and right SEs it warned in at most .02. The protocol fixed no rule for this check. The maintainer kept the warning on 2026-12-25.

## A new test for `trend` (proposed 2027-01-01)

`studies/sim19-trend-sources` (rules fixed before the run) tested the check also with sources of very different precision. Its test, the meta-regression of Knapp and Hartung (2003), passed p < .05 without drift in up to .188 of programs for one relation, and the cut-off of the warning in up to .529 with 12 relations, although each source gave one estimate. So by the rule of issue 45 it has no warrant as a warning at all. The earlier simulation had SEs that differ by a factor of 5 or less.

The new test pairs early with late sources, one mean per source, and applies a *t* test to the differences. By a theorem it keeps its level for independent sources and normal effects with any SEs. It did so in all 1,152 cells, 72 of them with effects that are not normal, for one and for 12 relations. So it may warn below .05 divided by the number of relations, also where a source gives several estimates. It finds less: mean power .20 against .35.

Sources from the same year are ordered by name. The first version ordered them by SE, as the frozen protocol says. A reader found that this breaks the level for raw correlations and *d* values, because their SE depends on the estimate: with equal sample sizes and many sources in one year it passed p < .05 without drift in up to .79 of programs. Ordered by name the largest rate in the same 54 cells is .056 (10,000 programs each), and the power is the same (`studies/trend-ties`).

In the bundled data: the intention-behavior example gets a warning (59 pairs, p = .002) instead of a note. In the planned-behavior sheet of release 1.0.0 (`inst/extdata/tpb.csv`) the new test gives notes for `SN_to_PBC` (p = .028), `SN_to_Beh` (p = .031) and `SN_to_Int` (p = .043). The last two depend on the order of sources from the same year: with random orders p is below .05 in .57 and .22 of cases. The former test gave a note for the first only (p = .044).

On the sheet completed on 2027-01-01 (556 rows) it gives a warning for `SN_to_PBC` (p = .0025, 8 pairs, cut-off .05/10) and notes for `SN_to_Beh` (p = .030) and `SN_to_Int` (p = .037). With random orders of the sources from one year, p for `SN_to_PBC` is below .05 always and below .005 in .62 of cases; for the other two it is below .05 in .36 and .42. So the warning is not a firm one. After the last corrections of that day (`data-raw/tpb-corrections-12.csv`) the results are the same for the first two; for `SN_to_Int` p is .028 (19 pairs), and below .05 in .36 of random orders.

## Checks that change to a note

"Past" means the finding is now a note marked `untested_cutoff = TRUE`.

| Check | Before | Now | Why there is no warrant | Register |
|---|---|---|---|---|
| `duplicate_values` | FAIL | past | 3 shared values, or 2 that make up half: a derivation; the chance rate depends on rounding and on rows per source | CHA-049, CHA-050, CHB-002 |
| `ci_consistency`: estimate outside its interval | FAIL | past | the tolerance .005 assumes two reported decimals | CHA-009, CHB-003 |
| `ci_consistency`: one bound missing | WARN | past | judgment | CHB-003 |
| `sign_suspect` | WARN | past | the cut-off 3 is a convention | CHA-052, CHB-007 |
| `se_rounding` | WARN | past | no source for .20 and .25 | CHA-054 to CHA-056, CHB-046 |
| `implied_n` | WARN | past | no source for 10 participants or a factor of 2 | CHA-057, CHA-058, CHB-047 |
| `tau_dl_outside_ci` | WARN | past | also fires when the model is right and the SEs are very unequal | CHB-010 |
| `tau_estimator_ratio` | WARN | past | no source for a factor of 1.5 | CHA-059, CHB-011 |
| `tau_influential_row` | WARN | past | passed by chance in more than half of relations with 5 to 8 rows | CHA-059, CHB-012 |
| `icc_z` | WARN | past | a design effect of 2 is a rule of thumb that does not hold here | CHA-065, CHB-018 |
| `cluster_df` from 4 to 10 | WARN | past | 10 is chosen, not derived | CHA-067, CHB-020 |
| `pit_commitment` | FAIL, WARN | past | only scratch checks of its error rate; theory allows twice the stated level | CHA-070, CHA-071, CHB-024 |
| `pit_reference` | WARN | past | same | CHB-024 |
| `tails` | WARN | past | no fixed error rate | CHA-072, CHA-073, CHB-026 |
| `scale_bounds` | WARN | past | no source for .05 and .10 | CHA-078, CHA-079, CHB-029 |
| `founder_deviation` | FAIL, WARN | past | with few later rows, chance passes 3 far more often than the stated .0027 | CHA-080, CHA-081, CHB-032 |
| `labels_case`, `labels_variants` | WARN | past | no source | CHB-036 |
| `published_vs_recomputed` | WARN | past | no source for 2 SEs | CHB-038 |
| `influence_row`, `influence_source` or `influence_paper` | FAIL, WARN | past | warned in .20 to .26 of sound programs with 10 sources | CHA-087 to CHA-089, CHB-040 |
| `hq_tau_decisions`, `hq_concentration`, `hq_se_rounding` | WARN | past | no source | CHA-091 to CHA-093, CHB-044 |

The other checks gave at most a note before and still do.

**Two checks added on 2027-01-01 give at most a note by design.** `commitment_off` holds its level for independent sources and normal effects, by proof and in `studies/sim18-direct-test`. A commitment that is off is a result and not a violated assumption, so it does not warn. `tau_supplied` is an exact chi-square test for normal effects, right SEs and independent estimates. What happens without these three was not studied.

**One more check, proposed on 2027-01-02, gives at most a note by design.** `significance_line` looks for too many results just above the line of significance. Without selection it gave a finding in at most .069 of programs with up to 300 studies (`studies/sim24-selection-line`), and in at most .060 with rounded values or several rows per source (`studies/sim25-rounded-results`). Values that were converted or coded needed changes of the check (`studies/sim26-hidden-grids`, `studies/sim27-converted-results`). Its final form gave at most .063 in 125 settings without hidden rounding. Three things speak against more than a note. Some conversions still give too many findings. Stopping a study once its result is significant gives the same finding, although nothing is unpublished. And so does a first study that became known because it was significant.

## What this costs

A real data error can now appear as a note. The clearest case is `duplicate_values`, which found the shifted block of McEachan et al. (2011) in the original TPB sheet. That block is still reported, first among the notes and with the same advice, but no longer as FAIL.

**What would bring a warning back:** a frozen simulation of the check's error rate. Issue 47 covers the main ones.
