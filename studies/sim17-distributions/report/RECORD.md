# sim17-distributions: record

Run 2026-12-25 at commit b95a631 (the frozen protocol), without a stop: 119 cells with 10,000 programs each for the scores, tests and checks, and four smaller parts. A program of these cells has 6 relations. The run took about two and a half hours with 4 workers. All gates passed.

**Record: with 20 or more studies the mean skill of a right theory changes little when effects are not normal, but gross errors raise its CRPS skill. The 95% intervals of a commitment hold for six of seven shapes. But the checks of `qtp_check()` often blame a commitment that is right. The interval of the mean log skill fails with six shapes and the paired log test with four, those of the CRPS with one. With skewed effects both paired tests take the side of one of two equally wrong theories. The words "which is robust" for the CRPS skill are wrong for the skill against the running reference. Raw correlations favor theories that are too high. Fisher z was not shown to do so.**

"Right" means that a commitment states the true mean. tau .10 and .25 mean that about .5 and .85 of the variance lies between studies. In the bundled correlations this share is .80 to .94, so the cells with tau .25 are closest to them. The shapes: t with 5 and 3 df, skewness 1 and 2, `two` (30% of the studies from a second population), `few` (10%), and `wild` (gross errors in 2% of the rows).

## What a user should know

1. **With 20 or more studies the mean skill and the mean z² of a right theory stay close to their values with normal effects.** With 20 studies and tau .25 its CRPS skill is .012 to .016 for the seven shapes (normal: .013), and its log skill .068 to .079 (.077). But gross errors (`wild`) raise the CRPS skill by 21 to 40%. And with 10 studies and tau .25 the log skill falls from .111 to .072 with `few` and to .090 with skewness 2. With heavy tails a mean z² far from 1 is more common, also for a right theory.
2. **A finding of a check is no longer a finding about the theory alone.** With 20 studies and tau .25 at least one of five checks speaks against a right theory in .35 to 1.00 of programs (chance: .15), and with tau .10 in .17 to .54 (.14). A look at the distribution of the estimates should come before any conclusion on the commitment. But with 20 studies the shape is hard to see (rule 6d).
3. **The CRPS is the safer score for the interval of the mean skill, and for a test of two theories that err as often upwards as downwards.** With right SEs its paired test and its interval fail only with `few` (up to .088 and .085). For the paired test skewness 2 is not settled (.079). Those of the log score reach .169 and .226. With 10 studies the paired log test is above .075 even with normal effects (.082 and .093). This is no general advice to test by the CRPS: in the case of point 4 its test is often the worse one, and with normal effects it has less power (by .02 to .05).
4. **With skewed effects a small difference cannot separate two theories on opposite sides of the mean.** Both paired tests favor the one on the side of the bulk of the studies, in up to .63 (CRPS) and .34 (log score) of programs. The CRPS rewards a place between the mean and the median. The log score does not (its expected gain is 0 for a known tau): its findings come from a *t* test on skewed rows and from the estimated tau.
5. **Wrong SEs do little harm to the 95% intervals, except when tau is 0.** As the protocol had calculated, the estimated tau takes up most of the error. Then it no longer measures only the differences between studies. With normal effects and tau .10 or .25 the coverage is .937 to .963. With tau 0 it is .924 to .930 for SEs of half the size, and .986 to .989 (too wide) for SEs that are too large. In these two cases at least one check blames a right theory in up to .57 and .91 of programs (chance: .23 to .29).

A right theory, tau .25, 20 studies per relation, right SEs:

| Shape | 95% coverage | 50% coverage | CRPS skill | Log skill | At least one check blames it | Warning of `coverage_wide` | Paired test of two equally wrong theories: CRPS, log | The same, one too low and one too high: CRPS, log |
|---|---|---|---|---|---|---|---|---|
| normal | .950 | .484 | .013 | .077 | .148 | .001 | .053, .069 | .057, .076 |
| t, 5 df | .941 | .529 | .012 | .072 | .352 | .040 | .053, .068 | .055, .069 |
| t, 3 df | .937 | .560 | .014 | .079 | .590 | .162 | .055, .071 | .054, .069 |
| skewness 1 | .948 | .491 | .012 | .072 | .410 | .010 | .062, .089 | .123, .106 |
| skewness 2 | .940 | .520 | .013 | .071 | .871 | .103 | .072, .121 | .275, .183 |
| `two` | .964 | .436 | .012 | .075 | .541 | .000 | .060, .088 | .116, .097 |
| `few` | .915 | .604 | .013 | .068 | .996 | .100 | .086, .154 | .405, .246 |
| `wild` | .945 | .536 | .016 | .072 | .566 | .101 | .052, .065 | .071, .102 |

## The rules

**Rule 1, are the 95% intervals right?** 108 of 119 cells lie in the band .925 to .975, and none is unsettled.

- *Pass:* both t shapes, both skewed shapes, `two`, `wild`, and with normal effects SEs of .8 of the right size and SEs of half the size in half of the studies. The coverage is .931 to .965 there.
- *Outside:* `few` with tau .25 (.909 to .917), and with SEs of half the size also with tau .10 (.924). With normal effects: SEs of half the size (.924, only with tau 0 and 40 studies), and SEs that are too large with tau 0 (.986 to .989, too wide). With right SEs and tau .10 `few` lies in the band (.938 to .944).
- The 50% intervals depend on the shape, as proved: .421 (`two`) to .625 (`few`).

**Rule 2, does the interval of the mean skill hold?**

- *Mean CRPS skill:* yes in 16 of the 20 conditions with standardized effects. Only `few` fails, in one cell (.085, tau .25, 40 studies, a commitment that is off). With shared sources `few`, skewness 2 and t with 3 df are not settled (possible up to .098, .088 and .077).
- *Mean log skill:* it fails in 12 of the 20 conditions, in up to .226, and holds in none. With t (5 df) it is above .075 (.091), but not shown to be above normal effects. With normal effects and right SEs it is not settled (.074, possible up to .084). It fails for commitments that are off and for first estimates, and never for a right theory (at most .044).
- For a right theory both intervals are too wide in 117 of 119 cells. Over all cells the miss rate is 0 to .028 (CRPS) and 0 to .044 (log score), where .05 is meant. So they hide a part of its advantage.

**Rule 3a, paired tests of two equally wrong commitments.** The CRPS test fails only with `few` (up to .090) and is not settled with skewness 2 (.079, possible up to .084). The log test holds in two conditions only, both with t (3 df). It fails in 11, in up to .169. With normal effects and 10 studies it is above the limit too (up to .093, and .095 with wrong SEs), but not with 40 studies. With t effects, `wild` and SEs that are too large it is above the limit (up to .095), but not shown to be above normal effects.

**Rule 3b, one theory too low and one too high by the same amount.** With skew, with `two` and with `few` the CRPS test finds a difference in up to .171 (skewness 1), .164 (`two`), .434 (skewness 2) and .625 (`few`), always with 40 studies. Nearly all findings favor the lower theory (.95 to 1.00 with tau .25 and 20 or more studies). The log test does it too, in up to .340 (`few`, 10 studies). The sign test goes furthest (.961 with `few`). In `wild` the pull goes up (CRPS .094, log score .166), because the record itself is too high. With normal effects and 10 studies the log test is above .075 here too (.094), but it favors neither side.

**Rule 4, is the CRPS the better guide after the note of `skill_log_tails`?**

| Rate of errors, or size | CRPS | Log | Median log skill |
|---|---|---|---|
| Two commitments, extreme results | .105 | .121 | .123 |
| Two commitments, normal effects | .123 | .123 | .163 |
| Against the reference, extreme results | .061 | .046 | .160 |
| Against the reference, normal effects | .053 | .029 | .170 |
| Typical error of the skill of a right theory, as a share of the skill, extreme results | .503 | .428 | |

- *Two commitments:* the CRPS is better, but only `few` carries this (by .025). The advantage is .009 with t (3 df) and .013 with `wild`, and neither is shown to be above .01. So no general advice follows, because a user does not know the shape.
- *Against the reference:* the log skill errs less in the sign, and no less so with normal effects, so extreme results are not the reason. This comes from the wrong theory alone, whose skill is above 0 in .015 (log) and .107 (CRPS). A right theory has a skill below 0 more often by the log score (.076) than by the CRPS (.016). The log skill also errs less in the size (with normal effects the two are about equal, .341 and .329). `few` is the exception in both.
- *The median* is no better guide. It is above 0 for nearly every right theory, but also for the wrong one in .318.

**Rule 5, power.** The CRPS test finds the right theory more often than the log test by more than .05 in 3 of 18 cells with extreme results. With normal effects it does so less often, by .02 to .05. So it is not recommended for its power. No rank test beats both.

**Rule 6, the checks and a right theory.**

- *6a.* All five checks blame a right theory in some cells: `tails` in 46 of 108 cells, `coverage_wide` in 44, `pit_commitment` in 28 of 102, `coverage_narrow` in 17 of 108 and `founder_deviation` in 10. One of these 10 is Fisher z with small samples and tau .10 (.103, chance .040), although nothing is wrong there: its SEs are large against tau. Raw r has .176 on the same samples. With t (5 df), the mild case of the protocol, at least one check speaks against a right theory in .61 of programs with tau .25 and 40 studies (chance .13).
- *6b.* `coverage_wide` gives a right theory a **warning** in up to .612 of programs. It does so in more than .075 with t effects, skewness 2, `few`, `wild`, and with too large SEs when tau is 0. With normal effects and right SEs it does so in at most .003 with tau .10 or .25, and in at most .02 with tau 0.
- *6c.* The message "this points to a finding about the commitments" misleads in 24 of 102 cells, in up to .445 (chance .031).
- *6d.* No check of the shared model, and also not the Shapiro-Wilk test, finds the shape reliably with 20 studies. The Shapiro-Wilk test does so in 3 of 12 cells, `outliers` in 1 and the others in none.

**Rule 7, raw correlations.** Raw r fails in all eight cells, with 20 to 100 and with 100 to 400 people. In all eight the log test of rule 3b fails: it favors the theory that is too high, in up to .473, and with large samples still in .097 to .159. The CRPS test does so in up to .160. In five cells the log test of rule 3a fails too. Fisher z fails in no cell. In seven of eight it is not settled, because its log interval or a log test is near .075 (at most .078, possible up to .084), as with normal effects.

*7b.* By the mean error alone, weights by sample size are as good as Fisher z in all four cells with small samples (-.001 to -.003 in r). Random effects on raw r are too high by .009 to .018. UWLS+3 is too high by .004 to .005 with tau .10 and by .024 to .032 with tau .25. A difference below .003 to .007 is not seen. By the log score no reference comes within .02 of Fisher z in all four cells (losses of .013 to .054), as the protocol had calculated.

**Rule 8, other forecasts.** Both rivals pass. A forecast with t(k - 2) quantiles gains more than .02 of log score in 13 of 18 cells with extreme results (up to .33). It also gains with normal effects (.001 to .057), and its coverage is closer to .95 in 44 of 48 cells. Its CRPS is the same within .005 of itself. The robust model passes just (9 of 18). With normal effects it loses .003 to .025, and the largest loss is not shown to be above .02 (Monte Carlo SE .008).

**Rule 9, tests of a stable effect in `qtp_progress()`.** They fail with `few` and with skewness 2 (up to .108). Only two of the seven tests do this: the CRPS test of pairs and the CRPS test by relation. They are not settled with t (3 df), `two`, `wild`, and with SEs of half the size in half of the studies (possible up to .103, .083, .088 and .075). They hold with normal effects and SEs that are right, all too small or all too large. The test of a change fails nowhere.

## What follows

Texts that the rules demand:

- `?qtp`: the conditions of rule 1 with their worst coverage. The conditions of rule 2 for each score. Where the interval of the log skill fails and that of the CRPS skill holds, use that of the CRPS skill. With `few` both fail. For a commitment close to the truth both intervals are too wide.
- `?qtp_accuracy`: mean z² checks the variance and not the shape, while 50% coverage depends on the shape. The sentence on samples below 100 becomes "Use Fisher z", with the numbers of rule 7, and the text does not call it the best choice.
- `?qtp_versions` and `?qtp_compare`: the conditions of rule 3a and the two sentences of rule 3b, for the log test with its own reason, and for gross errors. After extreme results an advantage of the CRPS was shown with `few` only (.025). `?qtp_versions` also reports what the CRPS test costs and gains (statement 7 of the protocol).
- `skill_log_tails`: the words "which is robust" go. The advice becomes "Mean and median log skill disagree. Report both, next to the CRPS skill, and see which rows cause it (`influence`)". The text gives the rates of rule 4 against the reference, where the log skill errs less. The median is a description.
- `?qtp_trajectory` and README.md: the sentence "one observation far outside a narrow forecast can dominate it" is limited to the score of this row and to the comparison of two commitments (statement 6 of the protocol).
- `?qtp_check`: the help and the messages of the five checks name skew, heavy tails and wrong SEs as causes. `pit_interpretation` gets "or to effects that are not normal". A clean result is no evidence for normal effects. The sentence "Not tested: misspecified models" stays for `tau_sensitivity` and `tau_hindsight`.
- `?qtp_progress`, limitation 10: the conditions of rule 9.

Proposals. The maintainer decides, and no function was changed:

1. `coverage_wide` becomes a note when tau is estimated, as `coverage_narrow` already is.
2. Both rivals of rule 8 as optional references, after a study of their own: t(k - 2) quantiles, and the robust model, whose case is weaker.
3. Weights by sample size as a reference for raw correlations, as a subject for a study of its own.

## Limits

One wrong thing at a time, except for two shapes with wrong SEs. All relations of a program share the shape. Skew was not simulated for raw r. Gains and sizes with t (3 df) have an unsure Monte Carlo SE. The checks of the shared model had 100 programs per cell (200 where every assumption holds). Several outcomes were known before the run from pilots and from a reviewer. The protocol names them, among them the coverage with `few`, the result on the median and the rates of `coverage_wide` and `pit_interpretation`.

## Files

`verdict.txt` (gates, tables, record), `blame.csv` (rule 6a to 6c), `checks.csv` (part C), `scores.csv.gz`, `tests.csv.gz`, `guide.csv` (rule 4), `references.csv` (rule 7b), `forecasts.csv` (rule 8), `progress.csv` (rule 9), `exact.csv` (calculations). In `verdict.txt` the table of rule 6a shows only 17 of its 108 rows, because the print code drops rows without a true correlation. The table of rule 5 has the same fault. The words of the record come from all rows. The numbers above are from `blame.csv` and `tests.csv.gz`.
