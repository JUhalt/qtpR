# sim6-tau-by-size: record

Run 2026-12-21 at commit d597716 (the frozen protocol), 150 cells of 10,000 programs, 5 minutes. `cells.csv` holds every cell, `verdict.txt` the printout of the frozen rule.

## Record: C-LIMIT. The default stays, with a documented minimum size

No alternative met all four conditions, so the default (`tau = "relation"`) stays. The minimum is that of `studies/sim5-fitted-tau`: 20 rows per relation by its rule, with 10 rows too close to call in one condition of 56.

Share of the mixed cells in which a class of relations was calibrated (small: 2, 3 or 5 rows; large: 20 rows):

| | Small vary less | Same | Small vary more | Large vary more | Same | Large vary less |
|---|---|---|---|---|---|---|
| *Class scored* | *small* | *small* | *small* | *large* | *large* | *large* |
| Default (REL) | .17 | .13 | .17 | 1 | 1 | 1 |
| One tau for all (POOL) | 0 | .73 | 0 | .54 | 1 | .42 |
| Default from 10 rows, tau of all below (P10) | 0 | .73 | 0 | 1 | 1 | 1 |
| Default from 10 rows, tau of the small ones below (S10) | .79 | .69 | .69 | 1 | 1 | 1 |

- **One tau for all relations is not a safe default.** It won in sim5, where tau had nothing to do with size. When small relations varied less or more than large ones, it was never calibrated in the small relations: coverage of the commitment ran from .56 to 1.00. In the TPB sheet, small relations do vary less.
- **S10 came closest.** Over the three pairings it was calibrated in the most cells for small relations (with equal tau, POOL and P10 did slightly better), and it had a smaller skill error than the default in all three pairings. It failed condition 3: in one cell of the TPB layout (small relations vary more, and tau differs within the class), its coverage in small relations was .918, where the default's .969 passed. At 2 rows it was calibrated in fewer than half of the cells.
- **At 2 rows nothing is reliable.** Without outside information, no procedure tested here gives a trustworthy interval.

## How the two studies fit together

sim5 proposes the shared tau, this study rejects it. Both records stand. This one has more weight for the choice of a default, because its design contains the pattern of the real sheet, as its protocol said before the run. They agree that the default is not calibrated in small relations.

## What follows

- No default changes and no score changes.
- The package states the limit: in `?qtp` ("Relations with few rows"), in the printed summary, in `tau_k_small` of `qtp_check()` and in `vignette("when-to-use")`.
- S10 could be offered as an option. It would need a name and a test with more than two classes of size. Nothing here supports it as the default.

Not covered: large relations of other sizes than 20 rows, estimates that are not normal, other tau estimators, and `qtp_reviews()`.
