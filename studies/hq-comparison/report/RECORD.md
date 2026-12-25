# hq-comparison: record

Run 2026-12-24 with the package at commit cda82f4 (version 1.0.0): 29,760 programs of sim2 in 1,488 cells, redrawn from their stored seeds. All gates passed. **This is a reanalysis of output that the authors had seen in other tables, not a confirmatory study.** The text was corrected after three reviews (2026-12-24 and 2026-12-25); no table of the run changed. A star (\*) or "after the run" marks what was counted when the results were known.

**Record**

1. **HQ measures the gain of a prediction over a prediction of zero.** For that question it is the right score for levels, in 2b and in 2bh. For trends it leads in 2b, but in 2bh Witte's form is no better than the CRPS. This truth is twice the expected scaled HQ without the criterion, so the lead follows from the definition.
2. **"HQ carries no information on accuracy" is false.** With equal effects HQ orders the accuracy of the programs of one setting well, though less well than the CRPS.
3. **When the more accurate program has the smaller effects, HQ orders accuracy wrongly in study 2b (.098) and is near chance in study 2bh (.460).** The .460 rests on one scenario with predictions of about zero (S3). Without it HQ gets .122 in 2bh, too\*.
4. **In one program over time the trend of HQ has the right sign in .501 of the programs of 2b whose error changed, and in .900 of those of 2bh** (CRPS .961 and .972)\*. All these shares depend on the mix of programs.

Share of pairs of one setting ranked correctly, study rows (.5 is chance). HQ is the mean per test in Witte's form. 2b has ten scenarios of sim2, 2bh four others that sim2 held out.

| Question | HQ, 2b | CRPS, 2b | HQ, 2bh | CRPS, 2bh |
|---|---|---|---|---|
| **Levels.** Which program gains more over a prediction of zero? | .965 | .553 | .937\* | .730\* |
| Which one is more accurate? Equal effects | .807 | .898 | .842 | .916 |
| The more accurate one has the larger effects | .994 | .894 | .988 | .910 |
| The more accurate one has the smaller effects | .098 | .908 | .460 | .924 |
| All pairs | .553 | .901 | .725 | .917 |
| **Trends.** Whose gain over zero grows more? | .884 | .528 | .814\* | .822\* |
| Whose accuracy improves more? Equal change of effects | .656 | .787 | .829 | .882 |
| The effects of the better one grow more | .941 | .782 | .845 | .804 |
| The effects of the better one grow less | .183 | .854 | .487 | .795 |
| All pairs | .501 | .820 | .768 | .851 |

**Rule 1: HQ and TQ carry information on accuracy and mix it with the size of the effects.** For levels this holds for all nine forms, in 2b and in 2bh. In 2bh the effects turn the ranking round only a little (.438 to .466 where the better program has smaller effects, study rows). Without scenario S3 HQ per test gets .122 there\* (see rule 3). For trends it holds for six of eight forms in 2b and two of eight in 2bh. For "rising TQ" (the slope of cumulative TQ) it is dropped in both: that slope says little about which program improves more. It is right in .514 of pairs in 2b and .541 in 2bh (review rows .531 and .545).

**Rule 2: HQ wins in one of the three sets of pairs, the one in which the more accurate program also has the larger effects** (2b, study rows, levels: .996 for the best form against .894 for the CRPS). It does so in levels and trends, in both kinds of rows and in both studies. With equal effects in one setting the CRPS is better in all eight comparisons. Of all 144 comparisons the accuracy score wins 118 and HQ these 16; in 10 no difference counts.

**Rule 4:** the check with other programs of 2b gives the same verdicts.

## Which program predicts more accurately, and which improves more?

Study rows of 2b, one setting, levels / trends. For trends the sets use the change of the effects. Bold: turned round by rule 1.

| Score | All pairs | Equal effects | Better one has larger effects | Better one has smaller effects |
|---|---|---|---|---|
| CRPS | .901 / .820 | .898 / .787 | .894 / .782 | .908 / .854 |
| CRPS skill | .875 / .763 | .882 / .761 | .891 / .812 | .860 / .734 |
| HQ per test (Witte's form) | .553 / .501 | .807 / .656 | .994 / .941 | **.098** / **.183** |
| Scaled HQ without the criterion (not Witte's form) | .557 / .513 | .833 / .687 | .996 / .951 | **.102** / **.191** |
| Cumulative TQ | .575 / - | .724 / - | .950 / - | **.195** / - |
| Slope of cumulative TQ ("rising TQ") | .597 / .514 | .743 / .547 | .938 / .500 | **.250** / .513 |
| Does TQ rise faster? (`tq_change`) | - / .510 | - / .593 | - / .755 | - / **.334** |
| Similarity index (no rule) | .682 / .700 | .750 / .714 | .938 / .878 | .428 / .587 |
| *Expected scaled HQ, no noise* | .559 / .549 | .894 / .937 | 1.000 / .974 | .094 / .171 |

SEs are at most .004 for levels and .006 for trends. `pairs.csv` has more scores.

- **Over all pairs the loss is in the formula, not in the noise.** HQ from the true effects, (θ² - b²)/2, is right in only .559.
- **Why .894 without noise and not 1.** Effects count as equal up to a difference of .01, and the truth is the mean absolute error, while HQ follows the squared error. With .0005 and the root mean square error it is .988\*.
- **The similarity index does best of the measures from Witte's framework** over all pairs and in the last column.

**Study 2a**, trends: fixed predictions; the error grows when the effects drift. Share of pairs, study rows:

| Pair of programs | CRPS | Similarity index | Scaled HQ | HQ per test | Slope of cumulative TQ |
|---|---|---|---|---|---|
| Constant against drift toward zero | .962 | .778 | .872 | .591 | .999 |
| Constant against drift away from zero | .935 | .832 | **.042** | .375 | **.006** |

Scaled HQ follows the effect: right when the effect shrinks below the prediction, wrong when it grows beyond it. HQ per test shows this less strongly. Toward zero, the slope of cumulative TQ does better than the CRPS. For levels HQ gets .997 with drift toward zero (CRPS .992) and .230 away from zero (CRPS .889).

## Does cumulative TQ rise in every program?

In 2b almost always, in the others not. Share of programs with a rising cumulative TQ, study rows, by the true change of the error over the periods (.03 or more counts):

| Study | Improved | Stable | Got worse |
|---|---|---|---|
| 2b | .997 | .953 | .957 |
| 2bh | .991 | .582 | .903 |
| 2a | 1.000 (14 programs) | 1.000 | .765 |

**TQ stops rising mostly when the prediction does no better than zero.** Where the predictions of a program did better than zero, it rose in .984 of the programs of 2b, .906 of 2bh and .939 of 2a; where they did not, in .204, .061 and .078\*. In scenario S3 of 2bh, with predictions of about zero, it rose in .255 of the programs, stayed at 0 in .460 and fell in .285\*. In 2a with drift toward zero it rose in .518\*. A TQ that stops rising is a sign of this and not a proof: in .392 of the 763 programs of 2b in which it did not rise, predictions still did better than zero (2bh .373, 2a .335)\*. A TQ that goes on rising does not show whether predictions improve.

## One program over time (after the run)

By the package's notes, Witte's mark of a rising TQ is about one program over time. No rule covers these tables. Share of programs whose trend has the right sign: up when the predictions improved, down when they got worse (study rows, the same .03):

| Score | 2b, all changed | 2b, improved, no drift | 2b, worse, no drift | 2b, worse, drift | 2bh, all changed | 2bh, improved | 2bh, worse | 2a, worse, toward zero | 2a, worse, away from zero |
|---|---|---|---|---|---|---|---|---|---|
| Programs | 8,442 | 2,618 | 2,020 | 3,801 | 4,240 | 2,138 | 2,102 | 960 | 960 |
| CRPS | .961 | .935 | .952 | .984 | .972 | .967 | .978 | .999 | .999 |
| CRPS skill | .917 | .806 | .987 | .957 | .950 | .909 | .992 | .996 | .938 |
| HQ per test | .501 | .766 | .500 | .319 | .900 | .898 | .903 | 1.000 | .607 |
| Scaled HQ without the criterion | .522 | .798 | .502 | .341 | .918 | .912 | .925 | 1.000 | .218 |
| Similarity index | .860 | .808 | .805 | .926 | .910 | .909 | .910 | .983 | .985 |
| Cumulative TQ | .339 | .997 | .000 | .066 | .548 | .991 | .097 | .482 | .000 |

SEs are at most .012 (2b, 2bh) and .017 (2a). In 2b, 5,821 of the 8,442 changed programs got worse, so a score that always goes down is right in .690.

**What HQ shows also depends on the change of the effects.** HQ per test / similarity index / CRPS (programs), by the effects of the scored rows (equal: at most .01). Without drift these change only when relations with other effects enter later:

| Programs | Effects got smaller | Equal | Effects got larger |
|---|---|---|---|
| 2b, improved, no drift | .000 / .044 / .796 (343) | .862 / .914 / .986 (1,952) | 1.000 / .978 / .771 (323) |
| 2b, worse, no drift | .993 / .929 / .954 (1,002) | .688 / .688 / .813 (16) | .004 / .683 / .952 (1,002) |
| 2b, worse, drift | .987 / .963 / .982 (228) | .885 / .960 / .966 (87) | .261 / .923 / .985 (3,486) |
| 2bh, improved | .452 / .524 / .655 (84) | .919 / .932 / .991 (1,962) | .859 / .777 / .739 (92) |
| 2bh, worse | .789 / .632 / .697 (76) | .928 / .935 / .995 (1,957) | .319 / .514 / .812 (69) |

In 2b HQ misses improvements when the effects shrink (.000) and most losses when they grow (.004 without and .261 with drift). In 2bh it is near chance for the first (.452 of 84 programs) and misses most of the second (.319 of 69).

- **The .766 and .500 of 2b are set by the design.** 1,920 of the 2,618 improved programs are of scenario P1, with constant effects. Of the losses, 1,002 have shrinking and 1,002 growing effects, because sim2 has as many programs with small as with large effects, and the relations that enter later have effects of the other size. So .500 is the mean of about 1 and about 0.
- **In 2a, away from zero,** the .607 comes from precision, not from accuracy: HQ per test falls in all programs whose later studies are less precise and in .21 of the others.
- **Review rows**, all changed programs: HQ per test .633 in 2b and .825 in 2bh, CRPS .954 and .978, CRPS skill .833 and .946.

**Stable programs.** No sign is right for them. A score that follows only the true error would go up in about half (.465 to .567 in the columns of the table)\*. Share whose trend goes up, study rows / review rows:

| Score | 2b, no drift | 2bh | 2a, constant effects | 2b, drift |
|---|---|---|---|---|
| CRPS | .510 / .315 | .489 / .373 | .259 / .174 | .503 / .183 |
| CRPS skill | .219 / .116 | .281 / .227 | .264 / .204 | .970 / .552 |
| HQ per test | .498 / .488 | .502 / .517 | .139 / .129 | .903 / .538 |

- **The CRPS has a weakness of its own.** It falls in most stable programs when reviews share samples (2b, review rows) and when later studies are less precise: in 2a it goes up in .011 of the programs with less precise later studies and in .496 of the others.
- **CRPS skill falls more often still in 2b and 2bh without drift, and with drift it goes up in .970 (study rows).** So neither a falling nor a rising skill shows by itself that the predictions got worse or better. By definition skill also falls when the running meta-analysis gets better, and rises when that gets worse. A part of the high shares of skill for programs that got worse without drift comes from the general fall. For the CRPS this holds in review rows and in 2a.

## Where HQ is the right score

- **Its own question** (gain over zero, the mean of θ² - b²), review rows, 2b and 2bh: for levels HQ gets .906 and .937\*, the CRPS .550 and .729\*; for trends HQ .775 and .748\*, the CRPS .525 and .837\*. In the trends of 2bh the form without the criterion is ahead: .832 in study rows and .864 in review rows\*. For pairs from any setting (2b, study rows, levels) scaled HQ keeps .957, but Witte's unscaled HQ falls to .803, because it is divided by the squared SE.
- **When the program with the larger gain has the smaller effects, the CRPS leads on this question, too** (study rows, levels): it gets .994 and HQ .770 in 2b, and .995 and .909 in 2bh\*. These are 5% and 21% of the pairs.
- **With equal effects the two questions become nearly the same.** There the CRPS (.868) is level with HQ without the criterion (.864) and ahead of HQ per test (.831) in 2b.
- **The same data.** For two predictions of the same estimates, scaled HQ without the criterion and the squared error always give the same ranking (an identity).
- **Error relative to the effects** as truth, 2b: CRPS .809, similarity index .787, HQ .705 in study rows and .747, .792 and .686 in review rows.

## Rule 3: other rows and other scenarios

Review rows, levels, one setting: all pairs / equal effects / better one has smaller effects. In study rows the best HQ or TQ form gets .597 / .833 / .250 in 2b and .730 / .865 / .466 in 2bh.

| Study | CRPS | HQ per test | Best HQ or TQ form of each set |
|---|---|---|---|
| 2b | .797 / .819 / .793 | .545 / .704 / .145 | .592 / .729 / .287 |
| 2bh | .926 / .921 / .933 | .728 / .839 / .475 | .731 / .864 / .477 |

- **For levels HQ does better in 2bh because of one of its four scenarios.** S3 predicts about zero, and HQ is made to find that. Without S3 (study rows, levels), HQ per test gets .581 over all pairs, .762 with equal effects and .122 when the better program has the smaller effects; the CRPS gets .868, .882 and .862\*. On its own question HQ then keeps .935, and the CRPS falls from .730 to .591\*. For trends S3 is not the reason: over all pairs HQ gets .749 without it and .768 with it, and in the last set .567 and .487\*.
- **Pairs from any setting** (2b, study rows): CRPS skill, the score fixed for them, gets .848 and the best HQ or TQ form .584. The raw CRPS falls from .901 to .802, because it also measures how noisy a field is.
- **A result in favor of HQ: equal effects, any setting, levels, study rows.** The form without the criterion is ahead of the raw CRPS (.824 against .798 in 2b, .860 against .807 in 2bh) and level with CRPS skill (.838, .861). HQ per test gets .681 and .761. In review rows and in trends the raw CRPS is ahead.

## Calculated and not simulated

**With equal effects HQ can rank accuracy *more* reliably than the squared error**, when effects are small, studies noisy and predictions too low. With an effect of .15, errors of -.05 and -.10, SE .12, tau .15 and 30 rows, HQ is right in .831 of cases and the CRPS in .686. In the simulated programs this advantage appears in none of 16 groups (`exploratory.R`, after the run).

## What may be said

- "HQ measures how much closer a prediction comes to the data than a prediction of zero. For the level of that gain it is the right score."
- "Among programs of one setting with effects of equal size, the level of HQ carries much information on accuracy, but less than the CRPS (2b .807 and .898, 2bh .842 and .916)."
- "When the more accurate program had the smaller effects, HQ mostly ranked it lower in study 2b (.098). In study 2bh it was near chance (.460), and .122 without the scenario that predicts about zero."
- "Cumulative TQ rises, in expectation, as long as predictions do better than zero. In study 2b it rose as often in programs whose predictions got worse as in stable ones." (Not in 2bh and 2a.)
- "Within one program HQ shows most improvements when the effects stay the same (.862 in 2b, .919 in 2bh). In 2b it misses improvements when the effects shrink, and most losses when they grow."
- **Not:** "HQ carries no information on accuracy." The sentence "HQ ranks programs by effect magnitude, not by accuracy" in `sim2-validation/RESULTS.md` is too strong for programs with equal effects, and for 2bh as long as scenario S3 is included.
- **Not:** that this refutes Witte (2025). By the package's notes, accuracy has marks of its own in his framework.

**Witte's claims are to be checked.** The article was not read again. Every statement on it here and in the protocol comes from the package's notes (README, `?qtp_hq`, `?qtpR`, row SCO-052 of `tools/decision-register.csv`). The protocol's "he does not offer rising TQ as a measure of accuracy" is an inference from them. Check both against the article before using them in a paper.

## Exceptions and limits

- **No commit fixed the protocol**, unlike those of the studies from sim2 on. Only file times show that it was finished before the run. It does not list `rising-tq.csv` and `scenarios.csv`, which the run made, nor the counts after the run.
- **Conventions without a warrant:** the .01 for equal effects, the .02 for a difference that counts, the bins of the true difference, the two SEs in rules 1 and 2, the limits of the gates, and the .03 for a change of the error (from sim2).
- **How pairs are formed.** The protocol says "all pairs". The run pairs programs only inside the same tenth: 758,400 of the 7,670,400 pairs of one setting in 2b. Over all pairs of a setting\* the shares with equal effects are lower: HQ per test gets .795 and the CRPS .888 in 2b, and .825 and .899 in 2bh (levels, study rows). No share of the CRPS or of an HQ or TQ form moves by more than .018 with equal effects and .008 in the other sets. No verdict of rule 1 changes. In 2b the reason is pairs from the same cell, which are harder to rank.
- **The shares depend on the design** and are no rates for real programs: effects of .10 to .25 or .30 to .55, half of the pairs across these two levels, 6% with equal effects.
- **The truth** is the mean absolute error, which suits error scores. The best HQ or TQ form was chosen after the run, which favors HQ. The programs have the limits of sim2: normal effects, six or twelve relations, no selective publication.

**Checks.** An independent check drew 114 programs again and scored them with separate code (largest difference 4e-15). Another used 134,400 other programs of 2b from the stored files of sim2, with the root mean square error as truth: scaled HQ and the CRPS got .803 and .895 with equal and .113 and .908 with smaller effects. A third check counted most numbers from after the run again with separate code, and they agree to three digits: the gain in 2bh, one program over time, the shares of rising TQ, all pairs of a setting (2b: equal effects only) and 2bh without S3. These scripts are not in this folder.

**Files.** `verdict.txt`: the printout of the run. `pairs.csv`: every score and set. `mixing.csv`, `best-hq.csv`, `stored-check.csv`: rules 1, 2, 4. `other-truths.csv`: gain and relative error. `drift.csv`: 2a. `exact-*.csv`: calculations. After the run: `exploratory-equal-effects.csv`, `within-program.csv`, `within-program.txt`.
