# sim21-one-behavior-start: record

Run 2027-01-01 at commit ae21769 (the frozen protocol): 10,000 simulated sheets in each cell, 8.5 minutes with 6 workers. All 14 gates passed. No rule was changed after that commit. Before it, the rule was changed once after results had been seen: a pilot under the first version of the rule had given "broader start" (protocol, *What was seen before the rule was fixed*). So read this study as a calculation with a check by simulation, not as a blind test.

**Record: the earliest estimate stays the starting point, also when it comes from a review of one behavior.** In all 30 deciding cells it added at most .012 to the miss rate (.013 with two SEs; limit .025). Eight relations get a warning of their own. Only 18 of the 27 relations with such a start count here. In the others there are so few estimates that no later one can fall outside its interval.

*Words.* The *sheet* is the package's table of meta-analytic estimates for the theory of planned behavior. The *start* of a relation is its earliest estimate; it serves as the forecast. A *test* is a later estimate that is compared with the start. A *miss* is a test outside the 95% interval of the forecast; the miss rate should be .05. *Tau* is the SD of the true effects of the reviews of one relation; the package estimates it with the method of DerSimonian and Laird (DL). A *cell* is one setting of the simulation, and the 30 *deciding* cells are those that the rule uses. The *larger difference* between behaviors is the one estimated with a smoking review in the sheet, the *smaller* ones are those without it. The protocol explains the rest.

## What a user should know

1. **Over many relations together, a first estimate from one behavior is a fair start if most later reviews are about one behavior each, too, and not all about the same one.** In this sheet .70 of the later estimates are about one behavior. A start is fair when it is about as far from the later estimates as these are from each other. It need not cover many behaviors.
2. **Fair does not mean that the start predicts well, and it does not mean that the theory is right.** It means only that starting from one behavior does not itself cause many misses.
3. **For a single relation there is no such promise.** Five of the eight relations below have a share of .70 to 1.00 later estimates about one behavior. In `SE_to_Int` the two most precise later reviews are both about starting a business. They are close to each other, so the estimated tau is too small for the distance to the start. (With two different behaviors for them, the added miss rate in one of the hardest cells fell from .086 to .007.)
4. **If later reviews cover many behaviors, and behaviors differ much, such a start is not fair.** In made-up relations with the larger difference it added .026 to .062 to the miss rate when all later reviews cover several behaviors (5 to 40 estimates), and .012 to .028 when half of them do. With a smaller difference it added at most .019, which is within the limit (`map.csv`).
5. **A miss in one of the eight relations does not show that the theory failed, and it does not clear the theory either.** Differences between behaviors may be the reason.
6. **A broader start is not needed.** It held in all 30 cells too. But it would drop 39 of 174 tests and leave 10 of 27 relations without a start. And the earliest start was fixed before the scores were seen; the broad one came up afterwards. These are the reasons to keep the earliest start. The miss rate of the broad start was nearer to .05 in 27 of 30 cells. That is because two errors cancel: the estimated tau gives too many misses, and a broad start too few.
7. **The estimated tau is a problem of its own.** Without any difference between behaviors the miss rate was .059 to .068 and not .05. In relations with five or more estimates it was .063 with the SEs of the sheet and .042 with equal SEs within each relation. So the excess comes from the DL estimate with very unequal SEs, and not from the choice of the start.

## The rule

A start holds in a cell if its added miss rate plus two Monte Carlo SEs is at most .025. The added rate is the difference to a *twin*: the same cell without any difference between behaviors and with the same mean of the estimated tau².

| Start | Holds in | Largest added miss rate (+ 2 SEs) | Miss rate, tests that can miss |
|---|---|---|---|
| earliest | 30 of 30 cells | .012 (.013) | .060 to .075 |
| broad | 30 of 30 cells | 0 (.001) | .040 to .063 |

The .012 belongs to the 129 tests that both starts can score. On all 160 tests that can miss the largest value is .010. It comes from the cell in which all differences between behaviors are differences between whole domains. With a smaller difference between behaviors the earliest start added at most .004.

## Relations with a warning

A relation gets a warning if its simulated added miss rate minus two SEs is above .025 in a deciding cell. *Cells*: in how many of the 30 deciding cells this is so.

| Relation | Start | Added, largest | Cells |
|---|---|---|---|
| `SE_to_Int` | blood donation | .091 | 11 |
| `DescNorm_to_Int` | condom use | .039 | 3 |
| `MoralNorm_to_Int` | pro-environmental behavior | .051 | 3 |
| `PastBeh_to_PBC` | condom use | .059 | 1 |
| `MoralNorm_to_Beh` | pro-environmental behavior | .051 | 1 |
| `PastBeh_to_SN` | condom use | .047 | 1 |
| `SN_to_Beh` | exercise | .031 | 1 |
| `PBC_to_Beh` | exercise | .028 | 1 |

**The warning for `SE_to_Int` is the firmest.** It appears in all 10 cells with the larger difference between behaviors and in one of the 20 cells with a smaller one. The other seven appear only with the larger difference, which rests on the one smoking review. Four of them need a world in which all differences between behaviors are differences between whole domains, such as health and buying, and nothing in the sheet speaks for that. `PBC_to_Beh` gets its warning by a hair: it is above the limit by .00001. By the formula `PastBeh_to_Att` and `Att_to_MoralNorm` are above .025 too; the simulation does not confirm them.

**The misses on the sheet.** All 27 starts of one behavior together have 9 misses in 174 tests: five in `SN_to_Beh`, two in `Att_to_MoralNorm`, and one each in `MoralNorm_to_Int` and `SE_to_Int`. In `SN_to_Beh` the start is .09 (exercise), below all 20 later estimates, and five of them, .31 to .41, miss it. In the deciding cells at most .106 of its tests miss on average, so five of 20 are many. They are not five separate findings: one low start misses many later values at once. Whether exercise is the reason cannot be checked, because the sheet has no later review of exercise for this relation.

## Reported, and decides nothing

- **Each relation counted once:** the largest added miss rate is .022. Counted by rows it is .010 on the same tests. So the verdict speaks for the sheet as a whole.
- **Where the earliest start fails:** it would add .026, just above the limit, if reviews differed for no other reason than their domain. It would add .040 if they also differed more than in this sheet (variance .03 and not .0128). In the deciding cells reviews also differ for other reasons.
- **The first version of the rule** judged the miss rate itself (at most .075) and not what the behaviors add. It gives "keep" with the two smaller settings. With the third one, which also decides here, it gives "broader start".
- **The gap between the two groups of relations** on the sheet (coverage .948 and .979) says nothing against the starts of one behavior. Without any difference between behaviors a gap as large or larger came up in .26 to .29 of the simulated sheets.

## Checks

- Two separate programs, written from the protocol and not from `run.R`, with 20,000 sheets in two of the hardest cells: added miss rates .0109 and .0078, and .0107 and .0074, against .0104 and .0080 here. These programs are not in the folder.
- All tables that do not depend on the simulation equal those in `sheet/` byte for byte. They are not repeated here. `by-relation.csv` here has the simulated values as well.

## What follows

- **The package:** no change. The README and `?qtpR` state this result and name the eight relations.
- **Limits:** the classes of the reviews rest mostly on titles. The verdict was nearly certain before the run, because the calculation gave it. The run adds the size of the effect with the package's own tau, and the warnings. Starts matched by behavior or domain were not simulated.
- **For your own data:** look at the later estimates. If most come from reviews or studies of a wider kind than the first one, state a commitment for that wider kind, or split the relation by behavior.
