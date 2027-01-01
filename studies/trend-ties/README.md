# The order of sources from the same year in the check `trend`

The check `trend` sorts the sources by year, pairs early with late ones and tests the differences ([sim19](../sim19-trend-sources/report/RECORD.md)). Sources from the same year need some order. The protocol of sim19 took the SE. **That is wrong for raw correlations and *d* values. The package takes the name of the source.**

This study was not preregistered. A reader of the finished code (an AI agent, like the writer) found the problem after the results of sim19 were known.

## Why the SE cannot decide

The SE of a correlation is computed from the correlation: (1 - r²) / √(n - 1). Of two samples of the same size, the one with the larger r has the smaller SE. Sorted by SE, the larger correlations of a year come first and count as early, and the smaller ones count as late. This looks like a falling effect. For a *d* the order is reversed.

The test keeps its level because the estimates play no part in the pairing. That holds for the year and the name. It holds for the SE only if the SE does not depend on the estimate, as with Fisher's z.

## Without drift: how often is p < .05?

`level.csv`, 54 cells with 10,000 programs each. Largest rates:

| Estimates | Sizes of the samples | One source per year | Sorted by SE | Sorted by name |
|---|---|---|---|---|
| raw *r* | equal | .050 | .793 | .053 |
| raw *r* | 40 to 400 | .053 | .098 | .052 |
| *d* | equal | .051 | .685 | .050 |
| *d* | 40 to 400 | .050 | .066 | .054 |
| Fisher's *z* | equal | .056 | .053 | .053 |
| Fisher's *z* | 40 to 400 | .050 | .054 | .053 |

## The price: none

In the 128 designs with drift of sim19, arm D, the mean power is .202 sorted by SE and .201 sorted by name (exact calculation, mean of 40 random orders; `power.csv`). Single designs differ in both directions, because another order makes other pairs: the largest gaps are .393 by SE against .317 by name (15 sources in shared years, unequal SEs, tau .05) and .188 against .199 (10 sources). Without drift the exact rate was at most .050 in each of these orders.

## p depends on the names

With another order within the years the pairs are others. `orders.csv` has the p-values of the bundled data of release 1.0.0 for 2,000 random orders (relations with 5 or more pairs):

| Data | Relation | Pairs | p in the package | 90% of random orders | Share with p < .05 |
|---|---|---|---|---|---|
| planned behavior | `SN_to_Beh` | 8 | .031 | .025 to .107 | .57 |
| planned behavior | `SN_to_Int` | 18 | .043 | .039 to .098 | .22 |
| planned behavior | `SN_to_PBC` | 6 | .028 | .018 to .038 | 1 |
| intention-behavior samples | `Int_to_Beh` | 59 | .002 | .0004 to .006 | 1 |

The other seven relations have p > .25 in the package and never fell below .05. So a clear finding stays one, and a p close to .05 is weak evidence. This dependence does not raise the error rate, as long as the names have nothing to do with the estimates and nobody chooses them for a result.

## Run it

From the top folder of the repository, about two minutes: `Rscript studies/trend-ties/run.R`. With `level`, `power` or `orders` it runs one part.
