# sim14-simple-methods: record

Run 2026-12-25 at commit e601014 (the frozen protocol): 417 cells with 10,000 programs each. No block failed and all five gates passed. The run was stopped once after 279 of 9,300 blocks, moved to another folder and resumed. Every block has its own seed, so no result changed.

**Record: the scores find more than the best simple method in no question.** The protocol expected these verdicts.

| Question | Verdict | Best qualified simple method | Best qualified score | Difference (SE) | Printed by the package now? |
|---|---|---|---|---|---|
| 1 Is a commitment biased? | **simple** | `pooled` .858 | `crps_sum` .583 | .275 (.0007) | `pooled` yes, but without a test; `crps_sum` only as a mean |
| 2a Is the stated spread wrong? | **equal** | `z2` .637 | `log_sum` .637 (the same test) | .000 | The statistics yes, no test |
| 2b Is the stated uncertainty of the commitments wrong? | **simple** | `pooled_u` .755 | `joint_log` .102 (= `joint_z2`) | .653 (.0016) | Neither |
| 3a Did a revision improve the value? | **equal** | `midpoint` .574 | `compare_crps` .573 | .001 (.0003) | `compare_crps` yes, `midpoint` no |
| 3b Did a revision improve the spread? | **equal** | `mid_abs` .285 | `compare_crps` .280 | .005 (.0003) | `compare_crps` yes, `mid_abs` no |
| 4 Do the true effects drift? | **simple** | `signed_time` .580 | none (highest: `skill_time` .428) | - | In part (`trend`, for each relation alone) |
| 6 Which of two programs is more accurate? | **equal** | `pooled` .997 | `excess_crps` .978 | .018 (.0002) | `pooled` yes; `excess_crps` only for pairs of reviews |

The numbers are the mean power over the deciding cells, or in question 6 the mean share of right rankings. A method qualifies if no error rate is more than two Monte Carlo SEs above .075 (question 6: no pair is that far below .5). `simple` means ahead by .05 or more, `equal` by less. Question 5 (below) has no winner.

**In most of these questions a score could not have won.** In 1 and 4 a proof excludes it for unbiased tests when tau is known. In 2a and 3a the best score is the same test as a simple one, or nearly. In 6 "more accurate" is defined by what the pooled error estimates. Only 2b and 3b were open. The run shows that this still holds with an estimated tau, few studies, unequal SEs and shared sources. It does not show that scores are useless: they answer how well a commitment forecasts, and this study did not ask that.

**Two ties need more than `qtp()` prints:** in 2a a test, in 6 `excess_crps`. The best qualified one that it prints in 6, the log score (.902), is .095 behind.

## The questions

**1, bias of .10.** The pooled later error with a Knapp-Hartung test is the best qualified method in every layout, or level with the CRPS where both find nearly every bias. With 10 studies the PIT test finds more (.857, .434) but does not qualify (error rate up to .081).

| tau | Method | 10 studies | 20 | 40 | 12 relations of 10 |
|---|---|---|---|---|---|
| .05 | `pooled` | .840 | .989 | 1.000 | 1.000 |
| .05 | `crps_sum` | .488 | .710 | .923 | .999 |
| .15 | `pooled` | .374 | .640 | .920 | .978 |
| .15 | `crps_sum` | .145 | .167 | .257 | .842 |

The skill lies below 0 by its 95% interval in .312 (CRPS) and .353 (log score). It asks another question: a biased number can still beat a meta-analysis of few studies.

**2a, half or twice the true spread.** The mean z² with its chi-square test is best, and it is the test of the log score. The skills say nothing here (.000): both forecasts use the stated spread, and the value is right. The coverage checks of the package find .408.

**2b, twelve commitments with a wrong stated SD.** The chi-square test of the pooled errors against the stated SDs finds it in .731 (SD half as large as the misses) and .779 (twice as large). `crps_mean`, a score, finds the second in .952, but it does not qualify: it also claims a wrong SD in up to .133 when the SD is right. The package's PIT check for a shared error finds .352 and .002.

**3a, revision of the value.** The paired CRPS comparison of `qtp_versions()` does as well as the best simple test. The paired log score comparison (= `mid_t`) does as well on average (.575) but does not qualify: with 12 relations, growing studies and tau .15 it calls one of two equally wrong commitments better in .102 of programs. The CRPS comparison has .062 there. `log_lr` has more power (.821, and .565 in 3b), but it calls B better in up to 1.000 when B is as wrong as A.

**3b, revision of the spread.** All qualified methods are weak. A spread that was too wide is found more often (`compare_crps` .436) than one that was too narrow (.124). The verdict depends on the condition `swap` and the method `mid_abs`, both added after pilots. Without the cells of `swap`, or without both, it would be `simple` (`q_rev` ahead by .203). Without `mid_abs` alone it stays `equal` (`q_mid` behind by .048).

**4, drift.** A joint regression of the signed error on time finds .581 of the drifts from 0 to .20 and .580 of those from -.10 to .10. No slope of a score qualifies. The most powerful one, the slope of the skill, finds more of the first (.735) and few of the second (.122), and it claims a change in up to .620 when nothing changes. The skill falls because the running meta-analysis improves with more studies.

**6, two programs.** In each of the 51 pairs the pooled error is right in at least .960 of the programs, and the CRPS minus its expected value in at least .751. The plain CRPS (.760) and the absolute error (.723) are right in less than half of the programs in 8 and 12 pairs, because they also measure the noise of a field. The CRPS skill (.911) and the log skill (.886) are so in 2 and 4, the log score (.902) in none. TQ and scaled HQ (.498) follow the effect size: scaled HQ is right in all pairs in which the better program has the larger effects and in none with the smaller ones.

## Question 5: how often does a method claim something when nothing is wrong and nothing changed?

Mean and largest rate over the cells with 10 or more studies per relation, for one and for two studies per source (level .05). Bold: too high by rule 1. For `constant`, the skills and `hq_mean` only "worse than the reference" counts.

| Method | One: mean | One: largest | Two: mean | Two: largest |
|---|---|---|---|---|
| `pooled` | .054 | .065 | .048 | .053 |
| `founder_deviation` | .067 | **.419** | .094 | **.400** |
| `pit` | .056 | **.081** | .054 | .080 |
| `z2`, `log_sum` | .006 | .033 | .015 | .039 |
| `crps_sum` | .007 | .037 | .017 | .046 |
| `hits95` | .009 | .045 | .004 | .012 |
| `coverage` | .012 | .035 | .014 | .053 |
| `skill_crps`, `skill_log` | .000 | .001 | .000 | .001 |
| `constant` | .001 | .003 | .000 | .002 |
| `hq_mean` | .000 | .000 | .000 | .000 |
| `signed_time` | .053 | .064 | .049 | .052 |
| `trend` | .050 | .055 | .094 | **.157** |
| `sq_time` | .058 | **.107** | .048 | .063 |
| `absz_time` | .049 | .060 | .048 | .053 |
| `abs_time` | .140 | **.926** | .048 | .051 |
| `crps_time` | .131 | **.967** | .048 | .052 |
| `excess_time` | .051 | .080 | .048 | .052 |
| `skill_time` | .224 | **.560** | .135 | **.203** |
| `meehl_time` | .124 | **.920** | .048 | .051 |
| `hq_time` | .306 | **1.000** | .049 | .051 |
| `hq_scaled_time` | .061 | **.159** | .049 | .051 |
| `tq_rises` | .601 | **1.000** | .680 | **1.000** |

- **Absolute errors, the CRPS, Meehl's index and HQ change over time when only the size of the studies changes.** This is no sign of progress or decline.
- **The check `trend` of `qtp_check()` holds its level with independent studies, and not when a source gives two correlated ones** (.064 to .157, true effects correlated .5). It treats every estimate as independent. `signed_time`, which uses the mean of each source, has at most .052 there. The help page of version 1.0.0 says that the test keeps its level, without this condition.
- **`founder_deviation` finds something in .32 to .42 of sound programs with 12 relations and tau .05,** because it has no adjustment for the number of relations and tau is often estimated as 0. It gives at most a note in version 1.0.0.

**With 5 studies** (reported only) the pooled test has .061 on average and at most .072 without a bias, and it finds a bias of .10 in .322.

## What follows by the protocol

- The documentation names the simple method as the first choice in 1, 2b and 4.
- No text may claim an advantage of the scores for any of these questions.
- The README says that the scores describe forecasts, what this study found, and why a score could not win in most questions.

**Proposals for the package. The maintainer decides; no function was changed.**

1. For exact commitments, print the Knapp-Hartung interval and p-value of the pooled later error in the table `founder` of `qtp_check()`, and the joint F test over relations, with one mean per source. The table has the error, but neither its SE nor a test.
2. For a supplied tau, print the chi-square p-value with the mean z², and say whether this tau lies inside the Q-profile interval. With an estimated tau the test rejects too rarely (.006).
3. If commitments state an SD, print the chi-square test of the pooled errors against the stated SDs.
4. Say in the help of `qtp_versions()` that with equal SEs and one stated spread the log score comparison is a test of the later mean against the midpoint of both; that with few later studies it favors a narrower stated spread too often; and that the CRPS comparison held its level better here.
5. Add the joint test over relations to `trend`.
6. Name the pooled error as the measure for comparing programs. If scores are compared between programs, print the CRPS minus its expected value. For the log score this did not help (.904, wrong in 4 pairs).
7. Use one mean per source in `trend`, or let it give at most a note when a source has several estimates in a relation.

## Limits

Normal effects and errors, known SEs, no selective publication, exact commitments except in 2b, shared sources only in 1, 3, 4 and 5, errors of equal size in all relations, a linear drift, a single step. The tests `log_sum`, `crps_sum` and `joint_log` are not in the package; they give the scores their best form. The limits .075 and .05 are conventions.

## Files

`verdict.txt`: the printout. `rates.csv`: every method in every cell. `exact-*.csv`: the calculations with a known tau. `pit-null.csv`: the simulated limits of `pit_commitment`.
