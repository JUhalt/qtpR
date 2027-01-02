# Should the running reference use a robust average?

The reference forecaster is the running meta-analysis of all earlier studies. One odd study can move it: a gross error, or a true effect far from the others. A *robust* average moves less. These are proofs, calculations and small simulations. No protocol was fixed beforehand.

**Answer: no robust average is added. No score, argument or default changes. Two texts of `qtp_check()` were wrong and are corrected.**

1. **It cannot help where an odd study does most of its harm.** With one earlier study, or two of equal precision, every fair robust average *is* the ordinary average (proof A). With two of unequal precision it moves towards the more precise one, odd or not. If the odd study came first, .74 of its harm falls on these two rows with 10 studies, and .70 with 20 (proof B).
2. **Leaving the odd study out repairs more, and it names the study.** See the tables below.
3. **It cannot change which of two numbers is better** on the same results with the same tau. The reference cancels (proof C).
4. **It can do harm.** With strongly skewed effects a robust average moves away from the mean, towards the bulk of the studies. The CRPS rewards this. So a theory that states the right mean looks worse than it is.
5. **"Robust" is a menu:** medians, Huber means, *t* models, each with its own constant. More choices make it easier to pick the reference that flatters a theory.

**What was wrong.** The check `outliers` told users to report the scores "with and without them (see the influence checks)". But the influence checks leave out only the *scores* of a study. Its estimate stays in the running average of all later rows. In the example below this hides the problem. The advice is now: leave the study out of the data, run `qtp()` again, and report both results.

## An example: inequality aversion in games

One article of 2008 reports a value of 2.02. All others lie between .11 and .42. The table has the CRPS skill of the two numbers that the theory stated (`vignette("two-theories")`, `example.csv`).

| Number | Ordinary | Scores of the article left out (influence check) | Article left out, all computed again | Robust average (Huber) |
|---|---|---|---|---|
| .315 | .084 | .094 | .000 | .012 |
| .24, older studies left out as planned | .379 | .379 | .023 | .247 |
| .24, older studies kept | .094 | .118 | .008 | .007 |

The influence check never shows that the advantage comes from one article. The robust average shows it in two of three cases. In the second row the odd article comes first, and there it fails.

## Proofs

*A fair average* gives the mean shifted by c if all estimates are shifted by c, changes its sign if all estimates do, and does not depend on the order of the studies. Studies have equal SEs in all three proofs.

**A. With one or two studies every fair average is the ordinary one.** With one estimate y, shift it to 0. A change of sign does not change 0, so the average of 0 must be 0. Shifted back, it is y. With two estimates, shift them so that they are -d and d. A change of sign gives d and -d. These are the same two values in another order, so the average must equal minus itself. It is 0, and shifted back it is the midpoint.

**B. How the harm of an odd first study is spread.** Let tau be known and let the first study lie D predictive SDs away from where it should be. In the row with k earlier studies the running average is off by D/k. Its forecast variance is (1 + 1/k) times the squared predictive SD. An error e costs e²/(2 x variance) in expected log score. That is D²/(2k(k + 1)). The sum over k = 1 to n - 1 is **D²/2 x (1 - 1/n)**. The rows with k = 1 and 2 give D²/4 and D²/12, together D²/3. That is .74 of the sum with 10 studies and .70 with 20 (`first-study.csv`).

**C. The reference cancels.** The skill of a number is the score of the reference minus the score of the number. On the same rows, the skill of A minus the skill of B is the score of B minus the score of A. The reference is gone. This fails if the other reference also changes tau, because tau is part of the forecast of every number.

## Simulated programs

Programs have 6 relations with 10 or 20 studies, 1,000 programs per cell (Monte Carlo SE at most .016). An odd study lies 5 predictive SDs off in one of the six relations. A number reads *better than the running average* if the 95% interval of its CRPS skill lies above 0. The most distant study counts as odd if it lies more than 3 SDs from the others. This is the limit of the check `outliers`. The check itself gives a note only if there are more such studies than chance explains, and one alone never does. But its message names them.

**A number that is off by .4 predictive SDs.** It has hardly any true advantage. How often does it read better?

| Studies per relation: 10 | As it is | Robust average | Only if it also holds without the most distant study |
|---|---|---|---|
| Normal effects, no odd study | .057 | .056 | .039 |
| One odd study, first | .270 | .203 | .072 |
| One odd study, fourth | .178 | .137 | .076 |
| Two odd studies, first and second | .059 | .053 | .038 |
| Two odd studies, fifth and sixth | .126 | .150 | .089 |
| 2% gross errors, either side | .138 | .124 | .078 |
| Heavy tails (*t* with 3 df) | .040 | .028 | .015 |
| Strong skew (skewness 2) | .027 | .012 | .004 |

| Studies per relation: 20 | As it is | Robust average | Only if it also holds without the most distant study |
|---|---|---|---|
| Normal effects, no odd study | .017 | .019 | .012 |
| One odd study, first | .129 | .072 | .020 |
| One odd study, fourth | .059 | .027 | .013 |
| Two odd studies, first and second | .048 | .028 | .030 |
| Two odd studies, fifth and sixth | .071 | .051 | .041 |
| 2% gross errors, either side | .069 | .044 | .042 |
| Heavy tails (*t* with 3 df) | .015 | .002 | .005 |
| Strong skew (skewness 2) | .006 | .001 | .003 |

One odd first study makes such a number read better about five to eight times as often. A robust average takes back about a third to a half of this. Leaving the study out takes back nearly all of it. If the first *two* studies are odd, neither of the two remedies is clearly better than the other. If the *fifth and sixth* are odd, the robust average even makes such a number read better more often with 10 studies.

A number that is off by .6 loses against the running average. With one odd first study and 10 studies per relation it read better in .053 of programs, in .031 with the robust average, and in .006 if it also had to hold without the study. Without an odd study it was .002.

**A right number.** How often does it read better?

| Studies per relation: 10 | As it is | Robust average | Only if it also holds without the most distant study |
|---|---|---|---|
| Normal effects, no odd study | .505 | .513 | .399 |
| One odd study, first | .737 | .627 | .463 |
| One odd study, fourth | .558 | .512 | .433 |
| Two odd studies, first and second | .140 | .121 | .110 |
| Two odd studies, fifth and sixth | .326 | .381 | .258 |
| 2% gross errors, either side | .543 | .505 | .411 |
| Heavy tails (*t* with 3 df) | .593 | .564 | .463 |
| Strong skew (skewness 2) | .445 | .396 | .262 |

Leaving a study out always costs right numbers something. The robust average costs them something with heavy tails and with skew, but not with normal effects. So do not replace your main result by the one without the study. Report both.

**With a single relation** the harm is larger. With 10 studies the mean CRPS skill of a right number is .020 without an odd study. An odd first study raises it to .170. It is .149 with the robust average and .026 without the study.

## Limits

- Only one robust average was tried: a Huber mean with the usual constant 1.345 and the same tau as the number. Other robust averages and a robust *tau* were not simulated here.
- The odd studies lie 5 predictive SDs off, on the side of the wrong numbers. Tau is .25, and all commitments are exact (stated SD 0).
- The column `listed` of `programs.csv` is the share of programs in which at least one study lies more than 3 SDs from the others. This happens often with normal effects, too. So leaving out the most distant study is something to report beside the main result. It is no correction: with normal effects it also takes away support from right numbers.
- Two odd studies can hide each other.

## Files

`run.R` computes everything: `first-study.csv`, `example.csv`, `programs.csv`. It also checks the skills of the simulated programs against `qtp()`.
