# sim12-few-samples: record

Run 2026-12-23 at commit dd644f7 (the frozen protocol): 216,000 programs in 102 layouts of part A, 12 of them with stage 2, 18 of part B and 3 for the exact results. None failed. All gates passed. The run took 3 hours and 33 minutes on 9 workers. The code changed afterwards (rounding, printing, issues); it gives the same p-values for one program of each layout of part A.

**Record: rule 1 met (the repair was needed). Rule 2 not met: the repair is not adopted by this study as it stands. Rule 3: the cost is above .05 in two tests, so the maintainer decides.**

[`sim13-paper-reviews`](../../sim13-paper-reviews/report/RECORD.md) repeats the layout in which rule 2 failed, with reviews that state right SEs. There the repaired tests hold from 6 papers on, so the repair was adopted, with a limit for 3 papers.

## Rule 1: how large the error was

Up to version 0.3.0 the tests took an estimated tau as known. The largest rate at which any of the seven tests rejected a stable effect at .05, over the values of tau, the SEs and the members (arm `size`, one sample per paper):

| Samples | Tau taken as known (until 0.3.0) | Repaired |
|---|---|---|
| 3 | **.201** | .075 |
| 5 | **.148** | .067 |
| 10 | **.108** | .068 |
| 20 | **.080** | .058 |
| 40 | .069 | .060 |

Bold: above .075 (for 20 samples not by two Monte Carlo SEs). The error arises when members of the reviews are missing from the data. When all are in the data, the old tests rejected in at most .069.

## Rule 2: does the repair hold?

It holds in all 504 tests of the arm `size` with 5 or more samples (largest .068). It fails in 23 of 84 tests of the arm `papers`, all with reviews whose members are not in the data: up to .140 with 9 samples and .143 with 18 and with 36.

**Why.** The reviews of this layout state a wrong SE. Each pooled three samples per paper, with a correlation of .5, as if they were independent. (In this arm they pooled 10, 20 and 30 papers, so 30, 60 and 90 samples; the protocol says samples. The numbers below do not depend on that.) With tau known exactly the change test then rejects in .110 (tau = .05) or .155 (tau = .15) of cases, as `sim13-paper-reviews/protocol.md` derives. No treatment of tau can repair that. So these cells do not judge the repair, but they show something else: the tests rely on the SEs that the reviews state, and a review that ignores the dependence of its samples makes them reject too often. The help page says so.

This explanation came after the run. It does not change the record above, so the layout was run again with right SEs, under rules fixed before that run.

## Rule 3: what the repair costs

Loss of power against a real change (the mean goes from .10 to .30):

| Samples | Members of the reviews | Largest loss | Test | Power before and after |
|---|---|---|---|---|
| 10 | all in the data | .283 | relation, log score, tau .05 | .822, .538 |
| 20 | all in the data | **.073** | relation, log score, tau .15 | .464, .392 |
| 20 | all in the data | **.064** | change, tau .05 | .617, .553 |
| 40 | all in the data | .024 | pair, log score, tau .15 | .555, .531 |
| 10 | none in the data | .078 | relation, log score, tau .15 | .778, .701 |
| 20 | none in the data | .041 | relation, log score, tau .15 | .856, .815 |

Bold: above .05 by two Monte Carlo SEs with 20 or more samples, where rule 3 applies. Where members are missing from the data, part of the lost power was the error of rule 1. Where all are in the data, the old tests were valid and the repaired ones reject too seldom: the change test in .011 of stable cases with 10 samples (tau .15, equal SEs), .031 with 20 and .043 with 40.

**Decided on 2026-12-23:** the maintainer accepted the new tests with this loss of power, in the pull request for version 1.0.0 (#65). The reason given with the proposal: for this package a false claim of progress is the worse error.

## Rule 4: reviews that share unseen members

Tau known (.10, SEs .10), 24 later samples, no members in the data. The largest rate of the stable-effect test of the relation (`$relations`) at .05, over three patterns of review sizes:

| Reviews | Later reviews share, the first does not: `first` | `successive` | `all` | Each contains the smaller ones: `first` | `successive` | `all` |
|---|---|---|---|---|---|---|
| 3 | .070 | .058 | .055 | .033 | .023 | .018 |
| 5 | **.097** | .074 | .053 | .040 | .020 | .030 |
| 8 | **.138** | .077 | .048 | .066 | .026 | .039 |

SEs are at most .010. The test of a single pair stays at or below .056 and the change test at or below .061; for the change test a proof gives at most .05 (row PRO-035 of `tools/decision-register.csv`).

**Limits.** One relation, three reviews (part A), normal effects and errors, known SEs, correlation .5 within papers. Reviews state their own DerSimonian-Laird tau.

The three patterns do not give upper limits for rule 4. With a first review much larger than the later ones, the calculation in row PRO-035 gives .094, .134 and .179 with 3, 5 and 8 reviews and `first`.

**Files.** `verdict.txt`: the printout. `rates.csv`: every test, layout and version of part A (`difference` is repaired minus known). `shared.csv`: part B. `exact.csv`: gate 2.
