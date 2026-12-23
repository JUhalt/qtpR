# sim13-paper-reviews: record

Run 2026-12-23 at commit 9c42fb5 (the frozen protocol): 105,600 programs in 24 layouts, 16 of them with stage 2, and 9,600 programs for the calculation. None failed. Both gates passed. The run took 2 hours and 30 minutes on 9 workers.

**Record: rule 1 met with more than 9 samples (3 papers). The repaired tests are adopted, and the help page states the limit with 3 papers.**

Largest rate at which a test rejected a stable effect at .05, over tau (.05, .15), the correlation within papers (.5, .9) and the two kinds of reviews. The data hold three samples per paper:

| Papers (samples) | Change test | Stable effect, CRPS: pair | relation | Stable effect, log score: pair | relation | True tau and `paper_cor`: largest of all |
|---|---|---|---|---|---|---|
| 3 (9) | .061 | **.100** | **.102** | .081 | .079 | .062 |
| 6 (18) | .056 | .068 | .074 | .061 | .066 | .060 |
| 12 (36) | .053 | .062 | .064 | .058 | .058 | .060 |

Bold: above .075 by two Monte Carlo SEs. SEs are at most .007.

- **sim12 failed because of its reviews.** Reviews that ignore the dependence of their samples made the change test reject in .112 (tau = .05) and .155 (tau = .15) of cases with the true tau and `paper_cor`. The calculation gives .110 and .155. With right SEs the same layout passes from 6 papers on.
- **What is left with 3 papers.** The six rates above .075 by two Monte Carlo SEs are all at tau = .15, and all are stable-effect tests of the CRPS. The log-score tests reach .081 there. With the true tau and `paper_cor` these tests hold. So the excess comes from estimating both from 3 papers. The tests allow for the uncertainty of tau, but take `paper_cor` as known. The change test holds.
- **Rule 2** took out no cell.

**Together with [sim12](../../sim12-few-samples/report/RECORD.md):** the repaired tests hold their level with 5 or more samples from as many papers, and with 6 or more papers of three samples, if the reviews state right SEs. Papers between 3 and 6, and other numbers of samples per paper, were not tested.

**Limits.** One relation, three reviews whose members are not in the data, equal SEs, three samples in every paper, normal effects and errors.

**Files.** `verdict.txt`: the printout. `rates.csv`: every test, layout and version. `ignored.csv`: gate 2.
