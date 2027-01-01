# Simulation studies

Each folder holds one study. The protocols from sim2 on were fixed in a commit before their full run. Exception: `hq-comparison`, a reanalysis whose protocol was written before its run but not committed before it. Those files are frozen: corrections and results go into new files under `report/`. No protocol was registered publicly before its run. Where a frozen file of sim2 says "preregistered", it means this commit. [`REPORTING.md`](REPORTING.md) describes sim2 to sim13 in one common form, with the results that missed their rules.

| Study | Question | What it settled |
|---|---|---|
| [`sim1-trajectory-labels`](sim1-trajectory-labels/PROTOCOL.md) | Can cumulative TQ tell improving from worsening programs? | No. A rule on cumulative TQ called 61% of worsening programs "consistently progressive" |
| [`sim2-validation`](sim2-validation/README.md) | Are the package's scores and tests valid on known truths? | Scores are calibrated with many rows per relation; the revision tests hold their level when samples are independent; the legacy TQ rule labels at chance level. Results in `RESULTS.md` |
| [`sim3-defaults`](sim3-defaults/README.md) | Do six defaults without support hold up? | One verdict per default, in `report/`. Several defaults changed |
| [`sim4-moderator-levels`](sim4-moderator-levels/report/RECORD.md) | May the levels of a moderator be scored as tests of an overall benchmark? | No (record C). The sheet now sets 93 such rows apart. The frozen README of this folder predates the run: see [the correction](sim4-moderator-levels/report/README-CORRECTION.md) |
| [`sim5-fitted-tau`](sim5-fitted-tau/report/RECORD.md) | How many rows does a relation need before the default tau works? | About 10; 20 by the frozen rule. With 2 or 3 rows coverage says nothing. One tau for all relations did better, but see sim6 |
| [`sim6-tau-by-size`](sim6-tau-by-size/report/RECORD.md) | Which tau should small relations use when they vary less, or more, than large ones? | None tested is safe as a default (record C-LIMIT). The default stays and its limit is documented |
| [`sim7-coverage-release`](sim7-coverage-release/report/RECORD.md) | Does the test of the coverage checks (CHA-044 of sim3) hold for the sheet of release 1.0.0? | Yes. In 18 of 92 layouts the check cannot warn in at least one direction, as many as before. It is a record, not a warrant |
| [`sim8-check-severity`](sim8-check-severity/report/RECORD.md) | Which checks of `qtp_check()` may give a warning again? | By its frozen rule two of seven, each with a new cut-off: `pit_commitment` and `icc_z`. Both stay notes, because later runs found programs of small relations in which chance passes them too often (`pit_commitment`: up to .850, see the record; `icc_z`: sim11). The other five pass their cut-offs by chance too often or miss what they look for |
| [`sim9-coverage-uneven`](sim9-coverage-uneven/report/RECORD.md) | With very uneven SEs, how often do the coverage checks warn by chance? | `coverage_narrow` in .066, `ref_coverage_narrow` in .064 of sound programs, when tau is estimated |
| [`sim10-dependence-test`](sim10-dependence-test/report/RECORD.md) | Does the F test of `icc_z` take a wrong commitment for dependence? | The test of sim8 does, in up to .874 of programs with independent rows. A test on the estimates, which takes no commitment, does not (at most .036; .051 in one layout when every estimate is raised by its SE). It finds dependence as often in the TPB layout (.989 against .990) and a little less often in a small program (.516 against .544) |
| [`sim11-small-relations`](sim11-small-relations/report/RECORD.md) | How many estimates must a relation have for the F test of `icc_z`? | Five. With fewer, chance passes the test in up to .152 of programs with independent rows; with five or more in at most .041. A check afterwards found .05 to .06 with 32 relations of exactly five, and up to .095 when all rows of the founding source are left out, as `qtp()` does by default, so `icc_z` gives at most a note. After sim20 another test took its place |
| [`sim12-few-samples`](sim12-few-samples/report/RECORD.md) | Do the tests of `qtp_progress()` hold their level when few samples estimate tau? | Not when they take tau as known, as until 0.3.0: they rejected a stable effect in up to .148 of cases with 5 samples and .108 with 10, at a nominal .05. With 5 or more samples, each from its own paper, the tests of 1.0.0 stay at or below .068. They failed in one layout, in which the reviews stated wrong SEs; see sim13. When all members are in the data they lose power: up to .28 with 10 samples, .07 with 20 and .02 with 40 |
| [`sim13-paper-reviews`](sim13-paper-reviews/report/RECORD.md) | The same, when samples share papers and the reviews state right SEs? | Yes with 6 or more papers (at most .074). With 3 papers the stable-effect tests of the CRPS reject in up to .102 |
| [`hq-comparison`](hq-comparison/report/RECORD.md) | How well do HQ and TQ rank programs by the accuracy of their predictions? (a reanalysis of sim2) | HQ is the right score for the level of the gain over a prediction of zero (study 2b: .965 of pairs, CRPS .553; 2bh: .937, CRPS .730). For accuracy it ranks programs with equal effects well (2b: .807, CRPS .898). When the more accurate program has the smaller effects, it ranks wrongly in 2b (.098, CRPS .908) and near chance in 2bh (.460, CRPS .924); without the one scenario of 2bh that predicts about zero it is .122 (CRPS .862). Rising TQ says little about improving predictions (2b: .514, 2bh: .541) |
| [`sim14-simple-methods`](sim14-simple-methods/report/RECORD.md) | Do the scores find more than simpler methods, such as a meta-analysis of the errors? | In none of seven comparisons. A pooled test finds a biased commitment in .858 of cases, the best score in .583; four comparisons are level. In most of them a score could not have won, by proof or by definition. The former test of the check `trend` warned too often when a source gives two correlated estimates (up to .157; see sim19) |
| [`sim15-selection`](sim15-selection/report/RECORD.md) | What does selective publication do to the scores and checks, and can a user see it? | With weak selection the scores change little. With half of the nonsignificant results published, `qtp_check()` often blames a right theory (.83 to .85 of programs with 20 studies and a true mean of .1 or .2; chance .14). With one in five published, a right theory can look wrong and an inflated one right. The check `pet` misses even this in about half of the programs |
| [`sim16-new-commitments`](sim16-new-commitments/report/RECORD.md) | Is there an interval for commitments of this kind, and not only for those that were scored? | Not the printed one: read that way it missed in up to .80 of programs with normal errors. If the commitments were set independently, were not chosen for their results and have normal errors, a new interval of the mean skill, with each commitment counted once, holds from 12 relations on for theories and from 5 on for first estimates. A t interval of their mean error holds from 5 on if each source reports one relation. If a few commitments are far off, both fail (up to .57 and .18), and the record may hold none of these few. So neither is a default |
| [`sim17-distributions`](sim17-distributions/report/RECORD.md) | What still holds when effects are not normal or SEs are wrong? | With 20 or more studies the skill of a right commitment changes little, and the 95% intervals hold for six of seven shapes. But `qtp_check()` often blames a right commitment (at least one finding in .35 to 1.00 of programs with 20 studies and tau .25; chance .15). The interval of the log skill fails with six shapes, that of the CRPS skill with one. Raw correlations favor commitments that are too high |
| [`sim18-direct-test`](sim18-direct-test/report/RECORD.md) | Which test shows whether a commitment is off? | A plain *t* test of the later estimates with one mean per source, from 3 sources on, also for commitments with a stated SD and for several relations. The Knapp-Hartung test of a random-effects meta-analysis rejected right commitments in up to .24 of programs (3 sources, one of them much more precise). With strongly skewed effects the chosen test rejects too often as well (up to .11) |
| [`sim19-trend-sources`](sim19-trend-sources/report/RECORD.md) | Which test shows that estimates drift over time? | A *t* test of pairs of early and late sources, from 5 pairs on. It may warn. The usual meta-regression found drift that was not there in up to .19 of programs with one relation and .53 with 12, when a few sources were much more precise than the others. The price is power: .20 against .35 on average |
| [`sim20-check-levels`](sim20-check-levels/report/RECORD.md) | May `icc_z` and `pit_commitment` warn, and with which rule? | No, by the frozen rule. A sign-flip test replaces the F test of `icc_z`: it keeps its level in every program with independent, symmetric errors and no link between estimates and SEs, by proof, while chance passed the F test in up to .158. But when small studies give larger estimates and one relation has far more rows than the others, chance passes it in up to .27. `pit_commitment` blames right commitments in up to .79 when the supplied tau is 1.5 times the true one |
| [`sim21-one-behavior-start`](sim21-one-behavior-start/report/RECORD.md) | Is a first estimate from a review of one behavior a fair starting point? | Yes, over all such relations of the TPB sheet together: it added at most .012 to the miss rate (limit .025), because most later reviews are about one behavior each, too. Eight single relations get a warning, most clearly `SE_to_Int`. If later reviews cover many behaviors and behaviors differ much, such a start is not fair (up to .062 added; at most .019 with a smaller difference). The rule was changed after a pilot, and the verdict was nearly certain before the run, by calculation |
| [`sim22-bayes-beside-t`](sim22-bayes-beside-t/report/RECORD.md) | Can users trust a Bayes factor beside the *t* test of a stated number? | Yes, with the cut-off 3. A number that is off by one standard deviation between sources is called "holds" in at most .017 of programs. A right number is called "off" in at most .038 with normal effects, but in up to .092 with strong skew. Support needs at least 9 later sources |
| [`sim23-coverage-sheet`](sim23-coverage-sheet/report/RECORD.md) | Does the result of sim7 hold for the present sheet? | Yes, with the same list of layouts in which the check cannot warn. Only the 119 cells that depend on the sheet were computed again. It is a record, not a warrant |

## Which package version a script needs

Most scripts run with the current package or with the copy that their `FREEZE.md` names. **Four need the package as of commit `98c2d27` or earlier**, because `qtp_compare()` now requires `tau`, and a missing commitment SD is no longer read as 0:

- `sim1-trajectory-labels/run.R`
- `sim1-trajectory-labels/validation.R`
- `sim3-defaults/SCO-016/run.R`
- `sim3-defaults/REV-056/run.R`

To rerun one, use a separate copy, so that your working files stay as they are:

```sh
git worktree add ../qtpR-98c2d27 98c2d27
```

Then run the script from the root of that copy. Their published results came from the versions pinned at the time and are not affected.

`sim10-dependence-test`, `sim11-small-relations` and `sim20-check-levels` study the former F test of `icc_z`, which the package no longer has. Use commit `f298ae3` for them, the last one before the sign-flip test took its place.

`sim5-fitted-tau` and `sim6-tau-by-size` also check the checksum of `inst/extdata/tpb.csv` and stop if it differs. Use commit `556e589` for them, the last one with the sheet they were run on. Since then three rows gained an SE (`data-raw/tpb-corrections-10.csv`).

On 2027-01-01 the sheet changed again: 5 rows corrected and 55 added (`data-raw/tpb-corrections-11.csv`, `data-raw/tpb-additions-23.csv`). Later on that day it changed once more: one starting value set apart, and eight SEs added or corrected (`data-raw/tpb-corrections-12.csv`). The last commit with the sheet of release 1.0.0 (501 rows, 267 scored) is `77641fe`. Use it for the published numbers of the studies that read that sheet:

- `sim7-coverage-release` and `sim8-check-severity` check the checksum and stop on the present sheet. So do `sim9-coverage-uneven`, `sim10-dependence-test` and `sim11-small-relations`, which load the code of sim8.
- `sim16-new-commitments`, `sim20-check-levels` (the programs with the layout of the sheet), `proofs` (entry 13), `planning`, `skill-interval`, `start-rule`, `reference-forms`, `stated-sds-together` and `trend-ties` (part `orders`) run on the present sheet too, but the numbers that come from the TPB data then differ. For example, entry 13 of `proofs` gives 266 estimates with a mean CRPS skill of -.021 on the sheet of 1.0.0, and 322 with -.018 on the present sheet.

`sim21-one-behavior-start` used the sheet between the two changes of 2027-01-01 (556 rows, 319 scored). Commit `0a26dbc` has that sheet. On the present sheet the script stops, because its list of sources has no line for Godin and Kok (1996), who have scored rows now. With a line for them (several health behaviors) the formulas of the study give at most .016 added misses for the present sheet, and .015 for the sheet that it used (limit .025). The simulation was not repeated.

The studies `sim3-defaults` and `sim4-moderator-levels` used older sheets; their `FREEZE.md` names the commit. Two conclusions were tested again on the present sheet: that of sim21 by calculation (above), and that of sim7 in `sim23-coverage-sheet`.

Paths of the form `C:/qtpR-sim/...` in the frozen files are where the runs were made. Since 2026-12-21 the maintainer keeps that folder at `qtpR-work/evidence/qtpR-sim/`, beside the repository, with the same layout below it. To rerun a script, give it the new path through its options.

## Calculations

These have no protocol that was fixed in advance. Each has a script that prints its numbers.

[`proofs`](proofs/README.md): 18 results on the scores, HQ and TQ, the running meta-analysis and simple tests, each with its assumptions, its proof and a numerical check.

[`planning`](planning/README.md): how many later studies and relations does one need? For example 18 later studies to show that a number is off by .10 when SE and tau are .10, and 71 to 75 to show that it forecasts worse than a running mean.

[`stated-uncertainty`](stated-uncertainty/README.md): what happens when the stated uncertainty or the date of a commitment is wrong, and what the paired tests mean for versions that state different uncertainties.

[`start-rule`](start-rule/README.md): should a first estimate count as a commitment only once it is precise enough? No. Such a rule averages more studies, which the running reference does already, and it does not remove the bias of a selected literature. In the TPB sheet of release 1.0.0 it would leave 0 to 29 of 35 relations without a commitment, depending on a guessed tau.

[`rivals`](rivals/README.md): should the package offer a reference that corrects for selective publication, or one that allows for moderators? No. If later studies are selected as strongly as the earlier ones, a correction usually forecasts them worse. If selection became weaker or ended it can help, and a user can enter it as a rival. Splitting a relation already gives the reference of a meta-regression on one feature, and `qtp_compare()` already takes a rival forecast from any model. Proved, calculated and simulated; not preregistered.

[`unique-effects`](unique-effects/README.md): can a unique (partial) effect be scored with the functions that exist? Yes, as a partial correlation. One from n people with q covariates varies like a plain correlation from n - q people. If the covariate is measured with error, a part of its effect is left over, so a unique effect of 0 should not be entered as 0. Betas, pooled matrices and corrected correlations need another SE. Several relations are scored one by one, because a joint score needs values that are hardly ever known. Proved and calculated, in part simulated; not preregistered.

[`stated-sds-together`](stated-sds-together/README.md): several commitments at once. Are their stated SDs right, are they too high or too low on average, and which of two programs on different studies is more accurate? The checks that exist and two short pieces of code answer what can be answered. Nothing shows reliably that a stated SD is too wide.

[`reference-forms`](reference-forms/README.md): should the running reference use *t* quantiles, or weights by sample size for raw correlations? Neither. A *t* mostly makes the default worse, and Fisher z repairs more than such weights. The SE of a raw correlation also misleads the check `pet`.

[`few-earlier-studies`](few-earlier-studies/README.md): should forecasts with `tau = "prequential"` use a *t* distribution, because few earlier studies estimate tau? No. The CRPS skill is close to right without it, and each score would need a different one. With this setting read the CRPS skill and not the log skill: the log skill can make a wrong exact commitment look much worse than it is, and a first estimate better. Proved, calculated and simulated; not preregistered.

[`size-of-a-miss`](size-of-a-miss/README.md): could the package print an interval for the typical size of a miss? No. The plain interval is right only with known variances. A repaired one also holds with estimated variances, but only if every source reports one relation and the misses are normal. And below about 20 relations it is too wide to help. Proved, calculated and simulated; not preregistered.

[`direct-test-reviews`](direct-test-reviews/README.md): does the test of sim18 keep its level when the commitment is a review? Yes, with the SD that `qtp_reviews()` scores with. Its rule was fixed in a commit before the run.

[`trend-ties`](trend-ties/README.md): in which order should the test of sim19 take sources from the same year? By name and not by SE, because the SE of a correlation or a *d* depends on its value. Not preregistered.

[`supplied-tau-too-large`](supplied-tau-too-large/README.md): which check of `qtp_check()` finds a supplied tau that is too large? A small test, not preregistered.

[`lakatos-example`](lakatos-example/README.md): how often does the example of the guide `vignette("lakatos")` come out as shown there? With 12 later studies that tell the two repairs apart, the right one wins in about two thirds of programs, and the wrong one never did. Not preregistered.

[`skill-interval`](skill-interval/README.md) is a calculation without a protocol fixed in advance: which question does the printed 95% interval of the mean skill answer? It is right for the commitments that were scored, and far too narrow for commitments of their kind in general. `sim16-new-commitments` looked for an interval that answers the second question.
