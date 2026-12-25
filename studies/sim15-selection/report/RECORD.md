# sim15-selection: record

Run 2026-12-25 at commit 2a22170 (the frozen protocol), without a stop: 78 cells with two sets of 6,000 programs each, and 30 cells for the checks (24 of them also with `qtp_check()`). A program has 6 relations. It took 2 hours and 8 minutes with 6 workers. All seven gates passed. In gate 3 the comparison of `pet` covered 490 groups of programs.

**Record: all judged statements of rule 1 stand. The interval of the mean skill is wrong for the complete record, and with very strong selection also for the published one. A selection model that knows the form of the selection finds a weight of .2 reliably, the check `pet` of the package does not. A right theory is often blamed for the selection of the record.**

"Weight" is the probability that a result is published if it is not significant in the expected direction. A weight of 1 means no selection. The protocol cites an average over 63 meta-analyses that corresponds to a weight of about .83 (interval .65 to 1.06). So weights of .5 and less are stronger than this average. Single sources range from 1.22 (PLOS One) over .65 (top psychology journals) and about .33 (one set of studies) to .21 (one collection in developmental psychology). The weight .05 comes from simulations of others.

## What a user should know

1. **With a weight of .8 the scores change little.** No commitment changes its coverage by .025 or more in any cell. Only a theory that promises too much changes its CRPS skill by more than .005 (3 of 12 cells, all with a true mean of 0). But the order of two theories can already suffer: with a true mean of .1 and 20 later studies the CRPS puts the right theory before one that promises 1.4 times the true effect in .75 of programs (complete record: .95). The checks were not run with this weight.
2. **With a weight of .5 `qtp_check()` already blames a right theory.** With 20 later studies and a true mean of .1 or .2, a finding speaks against it in .83 to .85 of programs. Chance gives .14. Its CRPS skill changes by less than .005 with 10 or more later studies, but this skill is small itself: with a true mean of .2 and 40 studies it is .0011 instead of .0032. With a true mean of .1 and 20 studies the CRPS puts it before the inflated theory in only .10 of programs (complete record: .97).
3. **With a weight of .2 a right theory can look wrong and an inflated one right.** With a true mean of .2 and 20 later studies, the right theory has a CRPS skill of -.0044 and a theory that promises 1.4 times the true effect one of +.0053. On the complete record they have +.0047 and -.0082. With a true mean of .3 and a tau of .10 or less the signs stay right.
4. **The inflation of a first estimate can stay hidden,** because the later studies are inflated in the same way. With a true mean of .1, a weight of .2 and 20 later studies it is too large by .083. On the published record its mean error is .000 (complete record: -.083). When samples grow over time, a part of it shows (-.013 in this case, up to -.049 with a weight of .05).

A right theory, tau .10, 20 later studies, constant sample sizes, selected cells:

| True mean | Weight | CRPS skill: published, complete | Log skill: published, complete | Mean z², published | 95% coverage, published | `qtp_check()` speaks against it (chance: .142) |
|---|---|---|---|---|---|---|
| 0 | .5 | .0064, .0043 | .065, .050 | 1.04 | .952 | .367 |
| 0 | .2 | -.0008, .0025 | -.027, .030 | 1.26 | .939 | 1.000 |
| .1 | .8 | .0065, .0059 | .073, .069 | 1.02 | .953 | not run |
| .1 | .5 | .0039, .0048 | .040, .056 | 1.11 | .948 | .827 |
| .1 | .2 | -.0106, .0034 | -.154, .041 | 1.51 | .908 | 1.000 |
| .1 | .05 | -.0405, .0027 | -.685, .033 | 2.51 | .794 | 1.000 |
| .2 | .5 | .0038, .0055 | .044, .064 | 1.08 | .942 | .847 |
| .2 | .2 | -.0044, .0047 | -.062, .055 | 1.28 | .916 | 1.000 |
| .3 | .5 | .0052, .0061 | .064, .070 | 1.02 | .947 | .447 |
| .3 | .2 | .0027, .0057 | .035, .066 | 1.05 | .940 | .927 |

## The rules

**Rule 1, do the calculated directions hold with an estimated tau and few studies?** All judged statements stand. No cell contradicts one. Cells with 10 or more later studies and one-sided selection decide.

| Statement | As calculated | Not judged |
|---|---|---|
| 1a total change, right theory: CRPS skill | 41 of 41 (5 up, 36 down) | 21 |
| 1a total change, right theory: log skill | 33 of 33 (1 up, 32 down) | 29 |
| 1a selection part, right theory: CRPS skill, log skill | 47 of 47, 41 of 41 | 15, 21 |
| 1c TQ per study rises for every fixed theory above 0 | 112 of 112 | 0 |
| 1d mean z² of a right theory | 50 of 50 (48 up, 2 down) | 12 |
| 1e first estimate, everything selected: log skill moves by at most .02 (plus two SEs) | 56 of 56, largest move -.0207 | 6 |
| 1f only the founding study selected: the power rule | 82 of 94, 12 unresolved (all with weight .8) | 30 |

- The selection part lowers the skill of a right theory in every judged cell. With a weight of .8 and a true mean of 0 it is about 0 for the CRPS skill (.0000 to +.0003). The published record is also shorter, and that raises the skill. **So the total can go up:** in 11 of 62 cells a right theory looks better on the published record by both scores. Eight of them have a weight of .8, and three a weight of .5 and a true mean of 0.
- Not judged: with two-sided selection and a true mean of 0 a right theory gains too (CRPS skill +.0055 and +.0073). With 5 later studies the scores can disagree (true mean 0, weight .2: CRPS skill +.0028, log skill -.107).
- 1a was largely known before the run. The protocol says so for 27 cells.
- 1b (the mean error rises) and the sum in 1c (TQ rises) are proved. They are gates and no evidence.

**Rule 2, is the 95% interval of the mean CRPS skill right?**

- *For the published record: no.* It misses in more than .075 (rate minus two Monte Carlo SEs) in 10 of 264 cases (cells times commitments), in up to .153 (with one-sided selection .121). Eight of them are a right theory. Nine have a weight of .05, and one has .2 and a tau of .20. Without selection it is so in none.
- *For the complete record: no.* It misses in more than .075 in 123 of 200 cases, in up to 1.000. With a weight of .8 it is so in 8 of 48, all for the theory that promises too much. With .5 it is so in 35 of 56, for a right theory in 1 of 14. With .2 it is so in 80 of 96.
- Against as many studies without selection the largest miss is 1.000 too. With 20 or more later studies the counts are 8 of 184 and 91 of 136.
- On the published record the interval of a right theory lies wholly below 0 in up to .973 of programs with a weight of .2, and in at most .002 with .5.

**Rule 3a, can a user see selection?** To work, a check must give a finding by chance in at most .05 (rate minus two Monte Carlo SEs), and must find a weight of .2 in at least .80 of programs in at least half of the 20 cases (10 cells, two commitments).

| Check | Chance | Finds weight .2 (median of cases) | Finds weight .5 (median) | Works? |
|---|---|---|---|---|
| `pet`, in the package (any of six relations at .05) | .25 to .28 | .480 | .312 | No |
| `pet`, smallest p of the relations at .05 / 6, one-sided | .04 to .06 | .192 | .070 | No |
| `pet`, one pooled slope | .04 to .06 | .395 | .075 | No |
| Selection model, simulated cut-off | .02 to .06 | .992 (at least .865) | .470 | **Yes** |
| Selection model, chi-square cut-off (not judged) | .04 to .08 | .995 | .585 | No |

The selection model knows the form of selection that made the data. So it shows about how much can be seen at best. Even so it misses a weight of .5 in about half of the programs. `pet` misses a weight of .2 in about half of them. **So a clean `qtp_check()` does not show that a record is free of selection.**

**Rule 3b, is a right theory blamed?** Yes, in 18 of 20 cells with a weight of .5 or .2. The other two have a weight of .5, 10 later studies and a true mean of 0 or .3. A finding speaks against it in .27 to .85 of programs with .5 and in .69 to 1.00 with .2. Chance gives .14 to .22. Most findings come from `pit_commitment` (.18 to .81 and .63 to 1.00, chance .06). The others come from `founder_deviation`, `coverage_narrow` and `tails`. All of them were notes, not warnings.

**Rule 4, rivals (no decision).** Share of programs that put the right theory before the one that promises 1.4 times the true effect, 20 later studies:

| True mean | Weight | CRPS: published, complete | TQ: published, complete |
|---|---|---|---|
| .1 | .8 | .749, .950 | .152, .259 |
| .1 | .5 | .099, .970 | .018, .224 |
| .1 | .2 | .000, .988 | .000, .172 |
| .2 | .8 | .986, .999 | .440, .663 |
| .2 | .5 | .659, 1.000 | .107, .675 |
| .2 | .2 | .013, 1.000 | .001, .697 |
| .3 | .5 | .999, 1.000 | .974, .999 |
| .3 | .2 | .983, 1.000 | .844, .999 |

- The log score and the likelihood ratio have the same problem as the CRPS. None of these indices can undo it, because they take the published estimates as they are. A score that corrects for selection was not tested.
- With a true mean of .1 TQ puts the inflated theory first in most programs even on the complete record.
- TQ keeps its sign more often than the CRPS skill for theories with a true mean above 0 (in 95 of the 104 cases of the right theory and of the one that promises too much), and less often for first estimates with a true mean of .1 or .2 (in 65 of 66). With a true mean of 0 or .3 first estimates give a mixed result (table in `verdict.txt`). TQ keeps its sign because it asks whether an effect differs from 0, and not whether the number is right.

## What follows

Texts that the rules of the protocol demand:

- The help names both directions. With weak selection (weight .5 or more), few studies and a true mean near 0 the published record can flatter a right theory. With stronger selection in the expected direction (weight .2 or less) and 10 or more later studies it nearly always makes a right theory look worse.
- The help says that findings against a commitment can come from the record and not from the theory.

Texts for the help that we add, because the protocol has no sentence for these outcomes:

- The interval of the mean skill is not about the complete record (misses in up to 1.000). With very strong selection it is not right for the published record either (up to .153). The protocol has a sentence only for the case that it is right for the published record.
- A clean `qtp_check()` does not show that a record is free of selection. The protocol planned such a sentence for the case that no check works. One works, but it is not in the package.

Proposals. The maintainer decides, and no function was changed:

1. A check for selection by the one-step selection model (rule 3a asks for this proposal). It needs a cut-off that is simulated for the user's own layout, because the chi-square value gives too many chance findings. Before it is added it should be tested with selection of another form.
2. `pet`: say in its message how often chance gives a finding with the number of relations tested, or use the smallest p with .05 divided by the number of relations. The second (tested one-sided) keeps chance near .05 but finds a weight of .2 in only .19 of programs instead of .48.

## Limits

Normal effects, right SEs, one source per row. Selection is one step at p = .05. All relations of a program share the true mean, tau and the weight, which helps the checks that pool the relations. There is no p-hacking and no selection by the authors of reviews. The complete record ends when n studies are published. The checks were run with 10 and 20 later studies, and `qtp_check()` with 150 programs per cell, or 100 with a weight of .05 (Monte Carlo SE up to .04). First estimates and the theory that promises too much went through `qtp_check()` in two cells only.

## Files

`verdict.txt` (gates, all tables, record), `calculated.csv` (the calculated signs of rule 1), `scores.csv.gz`, `intervals.csv.gz`, `rivals.csv.gz` (rule 4), `checks.csv`, `cutoffs.csv`. The comments in `run.R` explain the columns.
