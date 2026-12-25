# A supplied tau that is too large: which check finds it?

A small test of 2026-12-25, made to check one decision and not preregistered. `coverage_wide` lost its warning because it blames right commitments when effects are not normal. Does this leave a supplied tau that is too large without a warning?

**Answer: no.** `ref_coverage_wide`, which can still warn, finds such a tau about as often. It needs a fit with a reference forecast.

Each program has 6 relations, a commitment that is right and exact (.30), normal effects and SEs of .10. The supplied tau is the true one, 1.5 times or twice as large. The table gives the share of 200 programs in which a check was past the cut-off for a warning in at least one relation (Monte Carlo SE at most .035).

| True tau | Studies per relation | Supplied / true tau | `coverage_wide` | `ref_coverage_wide` | Only `coverage_wide` |
|---:|---:|---:|---:|---:|---:|
| .10 | 20 | 1 | .020 | .020 | .005 |
| .10 | 20 | 1.5 | .100 | .165 | .045 |
| .10 | 20 | 2 | .630 | .695 | .130 |
| .10 | 40 | 1 | .010 | .015 | .005 |
| .10 | 40 | 1.5 | .410 | .310 | .175 |
| .10 | 40 | 2 | .985 | .960 | .030 |
| .25 | 20 | 1 | .015 | .025 | .010 |
| .25 | 20 | 1.5 | .355 | .375 | .120 |
| .25 | 20 | 2 | .960 | .960 | .025 |
| .25 | 40 | 1 | .035 | .020 | .030 |
| .25 | 40 | 1.5 | .875 | .730 | .185 |
| .25 | 40 | 2 | 1.000 | 1.000 | .000 |

With 40 studies and a tau 1.5 times too large, `ref_coverage_wide` finds somewhat less. There `coverage_wide` still gives its note.

Not tested: other numbers of relations, unequal SEs, commitments with a stated SD, and effects that are not normal.

Files: `run.R` (one run per seed, 1 to 5) and `rates.csv` (counts per seed).
