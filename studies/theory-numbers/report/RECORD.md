# Two theories that state a number: record

Run 2027-01-01 with the script of commit b75df90. The plan was fixed in commit 7d469fb, before any estimate was read. A first run does not count for beta, because the script took a code for missing values (9999) for an estimate. Two corrections were fixed before this run ([protocol](../protocol.md), last section; [output of the first run](first-run-not-counted.txt)). The output of the first run already contained the final readings for beta (in check E).

**Corrected after an independent review:** for loss aversion, check B first also let in the other definitions, which the plan did not say. The script was corrected and run again, and only this one row changed (below). The review also calculated all main results again from the raw files, without the package, and got the same numbers.

**This is an illustration and not a blind test.** The published averages were known before. And a result speaks about a *number*, never about the truth of a theory.

## The answers

| Number | Later articles | Their average (95% CI) | p (Holm) | Bayes factor (range) | Reading |
|---|---|---|---|---|---|
| Loss aversion 2.25 (1992) | 32 | 1.80 (1.61 to 2.01) | .001 | .009 (.009 to .010) | **off** |
| Inequality .315 (1999), individual decisions | 16 | .29 (.11 to .46) | 1.00 | 3.7 (2.9 to 5.0) | **holds**, just |
| Inequality .24 (2004), individual decisions | 16 | .29 (.11 to .46) | 1.00 | 3.4 (2.6 to 4.5) | **holds**, just |
| Inequality .315 (1999), games | 12 | .41 (.08 to .74) | 1.00 | 2.9 (2.3 to 3.8) | not decided |
| Inequality .24 (2004), games | 9 | .44 (−.02 to .90) | 1.00 | 2.0 (1.7 to 2.6) | not decided |

The range is the Bayes factor for widths from 0.5 to 1. Where it crosses 3, the support depends on this choice.

1. **The later studies do not average 2.25.** They average about 1.8, and the value 2.25 is a quarter higher. (This is the geometric mean, because the test uses logarithms, as planned. The ordinary mean of the 32 articles is 1.90, 1.70 to 2.09, which is also off. The CRPS values for loss aversion are in units of the logarithm, so do not compare them with those of beta.) This reading is the same in every check and without any single article. We expected it, because the authors of the data had already written that 2.25 seems a bit too high.
2. **In individual decisions both versions of the inequality number hold.** This sounds like a contradiction, but it is not one. The articles differ so much (standard deviation .33) that .315 and .24 lie only a quarter of a spread apart. "Holds" means "close" and not "exact", and close is meant in relation to this large spread. Every number from about .22 to .35 would hold with these articles. The average itself is known only roughly (.11 to .46). And with 16 articles even a perfect hit would give a Bayes factor of only 3.9.
3. **In games the question stays open.** One article of 2008 has an average of 2.02, and the other eleven lie between .11 and .42. This one value makes the interval very wide. But without it both readings are still "not decided" (check E). There are too few articles. For .24 (9 articles) even a perfect hit gives a Bayes factor of only 3.1, and a right number gets "holds" in only about 22% of cases. With 7 articles (check A) or 8 (check E for .24) "holds" cannot be reached at all. So "never changes" in the table of checks is no sign of a firm result here.
4. **No sign that the revision of 2004 forecasts better.** Mean CRPS gain of .24 over .315: −.003 (SE .011, p = .80, with Holm's correction .80) in games and −.011 (SE .012, p = .39, with the correction .78) in individual decisions. We had expected .24 to win in games and .315 in individual decisions. With so few articles and such a spread, no winner can be seen.

## Do the numbers forecast better than the running average?

| Number | Scored articles | CRPS skill (SE) | Log skill (SE) |
|---|---|---|---|
| Loss aversion 2.25 | 30 | −.026 (.019) | −.12 (.08) |
| .315, individual decisions | 14 | .025 (.012) | .18 (.08) |
| .24, individual decisions | 14 | .019 (.024) | .10 (.18) |
| .315, games | 11 | .084 (.026) | .04 (.57) |
| .24, games | 8 | .379 (.155) | 2.19 (.98) |

Positive values favor the stated number. The 95% intervals here use the *t* distribution. For 2.25 and for .24 in individual decisions they include 0 for both skills. For .315 in individual decisions the result is not clear: the interval of the CRPS skill just includes 0 (−.001 to .051), and that of the log skill lies just above 0 (.002 to .353).

**The large values for games are misleading.** They look like a success of the theory. We looked closer, which was *not planned*: without the article of 2008 the skill of .315 in games falls from .084 to .000 (SE .007), and that of .24 from .379 to .023 (SE .018). The extreme value spoiled the *running average* for all later articles. The stated number did not move. So the number did not win because it was very good. It won because one study had made the average bad. For .24 the effect is larger mainly because the article of 2008 is the first one after 2004: there the running average starts at 2.02. So .379 and .084 do not show that .24 is better than .315. (With the articles of 2000 and 2002 in the average, .24 gets .094, SE .039. This was not planned.) And one article causes the gain in all later ones, so the SEs of these two skills look smaller than they should. A stated number has this real advantage: a single odd study cannot move it. But one study is no basis for a claim. `qtp_check()` does not show this case directly. It names the article of 2008 as far from the others, for tau and for the errors of the numbers. But its check of influence on the skill says "ok": it leaves out the score of an article and does not compute the running average again. So repeat the whole analysis without an article that lies far from the others.

## Against the simplest rival

| Comparison | CRPS gain (SE) |
|---|---|
| 2.25 against 1 (no loss aversion) | .180 (.059) |
| .315 against 0 (pure self-interest), games | .111 (.032) |
| .315 against 0, individual decisions | .125 (.046) |

By the CRPS, 2.25 and .315 forecast better than "no effect". (By the log score this is not clear for .315 in games: 1.28, SE .74, p = .11. The plan did not compare .24 with 0.) This is a low bar. The number 2.25 passes it, too, although it is off.

Witte's index shows the same. The variance-scaled signed TQ is positive for all five numbers (3.41 for 2.25), which speaks for the number against zero. The unscaled signed TQ of 2.25 is −277 over the 30 scored articles: there two very precise estimates of about 0.9 and 1.0 decide. Even its sign is not stable: it is +134 with the imputed SEs (check C) and +1166 with the smaller SEs (check D). So the unscaled form says little here. Neither form asks whether the number is off. (These totals count only the articles that have a CRPS skill. Over all 32 articles the two values for 2.25 are −264 and 3.71.)

## Checks

| Check | 2.25 | .315 individual | .24 individual | .315 games | .24 games |
|---|---|---|---|---|---|
| Main | off | holds | holds | not decided | not decided |
| A. Any definition; no values for all persons together | off | **not decided** | holds | not decided | not decided |
| B. Every kind of estimate | off | holds | holds | not decided | not decided |
| C. Also imputed SEs (more articles) | off | holds | **not decided** | **holds** | not decided |
| D. Smaller SEs from interquartile ranges (this can change only the scores, not a reading) | off | holds | holds | not decided | not decided |
| E. One article left out (without Holm's correction) | always off | always holds | 2 of 16 times not decided | never changes | never changes |

So only "off" for 2.25 is firm. The readings for inequality aversion stand close to the cut-off and change with small decisions.

**One article matters a lot for .24 in individual decisions.** The article of 2016 with the value −.68 pulls the average down. Without it the average is .35 (.24 to .47), and .24 is "not decided" (p = .06, Bayes factor .70). The number .315 still holds, but only just (Bayes factor 3.1). So here, too, one odd study makes a number look good.

*Check B for loss aversion:* 102 articles with an average of 1.88 (1.73 to 2.05). Before the correction it had 119 articles with an average of 1.92. The reading is "off" both times.

## Limits

- The numbers were not deduced from the theories (protocol, section 2). The earlier experiments that the authors used in 1999 also allow other averages, from about .27 to .62.
- The number 2.25 is the median of 25 persons in one study. As an estimate it never claimed to be the average of all studies. We test it as an exact number, because later work uses it in this way. With the small SE that the source estimates for it (about .02 on the log scale) it is still off. With an SE of .10, about that of the later medians, the reading would be "not decided" (p = .06).
- Each article counts once, whatever its size.
- The tests are not separate pieces of evidence. Both tests for individual decisions use the same 16 articles, so the two "holds" are one result and not two. In games the 9 articles for .24 are among the 12 for .315. One article is in both settings. Several articles share authors, but the tests treat all articles as independent.
- In both groups of the inequality data one article lies far from the others (2.02 in games, −.68 in individual decisions). The tests assume no strong skew.
- If studies with unexpected results were not published, all averages are off, and our tests cannot show it.
- The estimates depend on the design of the experiments. The answers hold for the designs that were used.

## Files

`result.csv` has every number of the main analysis and of checks A to D, `one-out.csv` check E, and `pairs.csv` the comparisons of two numbers. `result.txt` is the printed output. The unplanned analyses are not in these files: their code is in step 4 of the guide `vignette("two-theories")`. `numbers.png` shows the articles in order of time. The data files are not copied here; the protocol says where they are.
