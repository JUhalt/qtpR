# Two theories that state a number: record

Run 2027-01-01 with the script of commit b75df90. The plan was fixed in commit 7d469fb, before any estimate was read. A first run does not count for beta, because the script took a code for missing values (9999) for an estimate. Two corrections were fixed before this run ([protocol](../protocol.md), last section; [output of the first run](first-run-not-counted.txt)).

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

1. **The later studies do not average 2.25.** They average about 1.8, and the value 2.25 is a quarter higher. This reading is the same in every check and without any single article. As planned, this agrees with what the authors of the data had written.
2. **In individual decisions both versions of the inequality number hold.** This sounds like a contradiction, but it is not one. The articles differ so much (standard deviation .33) that .315 and .24 lie only a quarter of a spread apart. "Holds" means "close", and both are close.
3. **In games the question stays open.** One article of 2008 has an average of 2.02, and the other eleven lie between .11 and .42. This one value makes the interval very wide.
4. **No sign that the revision of 2004 forecasts better.** Mean CRPS gain of .24 over .315: −.003 (SE .011, p = .80) in games and −.011 (SE .012, p = .39) in individual decisions. We had expected .24 to win in games and .315 in individual decisions. With so few articles and such a spread, no winner can be seen.

## Do the numbers forecast better than the running average?

| Number | Scored articles | CRPS skill (SE) | Log skill (SE) |
|---|---|---|---|
| Loss aversion 2.25 | 30 | −.026 (.019) | −.12 (.08) |
| .315, individual decisions | 14 | .025 (.012) | .18 (.08) |
| .24, individual decisions | 14 | .019 (.024) | .10 (.18) |
| .315, games | 11 | .084 (.026) | .04 (.57) |
| .24, games | 8 | .379 (.155) | 2.19 (.98) |

Positive values favor the stated number. For 2.25 and for both numbers in individual decisions the 95% interval of the CRPS skill includes 0.

**The large values for games are misleading.** They look like a success of the theory. We looked closer, which was *not planned*: without the article of 2008 the skill of .315 in games falls from .084 to .000 (SE .007), and that of .24 from .379 to .023 (SE .018). The extreme value spoiled the *running average* for all later articles. The stated number did not move. So the number won because its rival was led astray, and not because it was very good. A stated number has this real advantage: a single odd study cannot move it. But one study is no basis for a claim. `qtp_check()` reports such studies: here its checks of influence and of heavy tails give notes.

## Against the simplest rival

| Comparison | CRPS gain (SE) |
|---|---|
| 2.25 against 1 (no loss aversion) | .180 (.059) |
| .315 against 0 (pure self-interest), games | .111 (.032) |
| .315 against 0, individual decisions | .125 (.046) |

Each stated number forecasts better than "no effect". This is a low bar. The number 2.25 passes it, too, although it is off.

Witte's index shows the same. The variance-scaled signed TQ is positive for all five numbers (3.41 for 2.25), which speaks for the number against zero. The unscaled signed TQ of 2.25 is −277 over the 30 scored articles: there two very precise estimates of about 0.9 and 1.0 decide. So the two forms of the index disagree about the same number, and neither says that it is off.

## Checks

| Check | 2.25 | .315 individual | .24 individual | .315 games | .24 games |
|---|---|---|---|---|---|
| Main | off | holds | holds | not decided | not decided |
| A. Any definition; no values for all persons together | off | **not decided** | holds | not decided | not decided |
| B. Every kind of estimate | off | holds | holds | not decided | not decided |
| C. Also imputed SEs (more articles) | off | holds | **not decided** | **holds** | not decided |
| D. Smaller SEs from interquartile ranges | off | holds | holds | not decided | not decided |
| E. One article left out | always off | always holds | 2 of 16 times not decided | never changes | never changes |

So only "off" for 2.25 is firm. The readings for inequality aversion stand close to the cut-off and change with small decisions.

## Limits

- The numbers were not deduced from the theories (protocol, section 2). The experiments of 1999 allow averages from about .27 to .62.
- Each article counts once, whatever its size.
- In both groups of the inequality data one article lies far from the others (2.02 in games, −.68 in individual decisions). The tests assume no strong skew.
- If studies with unexpected results were not published, all averages are off, and our tests cannot show it.
- The estimates depend on the design of the experiments. The answers hold for the designs that were used.

## Files

`result.csv` has every number of the main analysis and of checks A to D, `one-out.csv` check E, and `pairs.csv` the comparisons of two numbers. `result.txt` is the printed output. `numbers.png` shows the articles in order of time. The data files are not copied here; the protocol says where they are.
