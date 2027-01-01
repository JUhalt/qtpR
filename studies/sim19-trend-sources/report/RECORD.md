# sim19-trend-sources: record

Run 2027-01-01 at commit d3d587f (the frozen protocol): 1,920 cells with 10,000 programs each (50,000 in arm E), in 10 minutes with 7 workers. All gates passed. No rule was changed.

**Record: the check `trend` gets another test. It compares early with late sources in pairs, with one mean per source. This test keeps its level whatever the SEs are and however many estimates a source gives. The present test does not, also with one estimate per source: it found a drift that was not there in up to .19 of programs for one relation and in up to .53 with 12 relations. The price is power.**

## What a user should know

1. **A finding of `trend` can be trusted more than before.** Without drift the new test passed p < .05 in at most .05 of programs (exact calculation), and with 12 relations the cut-off of the warning was passed in at most .05 as well.
2. **No finding means less than before.** For a drift of .10 per decade over 20 years, the new test found it in .20 of programs on average, the present one in .35 (not comparable, because its level is wrong). With 10 sources it was .11, with 40 sources .33.
3. **With one early source and all others much later it finds almost nothing:** .08 on average. One source then carries all information on time, and no test that keeps its level can use it well.
4. **Drift is a correlation with time, not a cause.** Methods, measures and populations change with time too.

## The rules

**Rule 1, the present test with one estimate per source: at most a note.** In 88 of 594 cells with 10 or more sources it was above the limit of .075.

| SEs of the sources | Largest rate, one relation | 12 relations |
|---|---|---|
| all equal | .056 | .070 |
| unequal, without a pattern (factor 10) | .062 | .081 |
| smaller in later studies | .076 | .113 |
| one precise source, at the start | .110 | .274 |
| two precise sources (.02, others .15) | .135 | .334 |
| two precise sources (.02, others .30) | .188 | .529 |
| random designs | .102 | .162 |

`studies/sim14-simple-methods` had found at most .055 with one estimate per source. Its SEs differed by a factor of 4 or less.

**Rule 2, which test: `pairs`.** No other test was within the limit in all cells from any number of sources on.

| Test | Cells above the limit (of those run) | Largest rate, 10 or more sources | Mean power |
|---|---|---|---|
| `pairs` | 0 of 1600 | .050 | .202 |
| `wls_cr2`, meta-regression with a robust variance | 16 of 1600 | .090 | .273 |
| `now_means`, the present test with one mean per source | 139 of 1600 | .188 | .347 |
| `perm`, permuted years | 228 of 672 | .621 | .315 |
| `rank`, permuted ranks | 111 of 672 | .116 | .269 |

`wls_cr2` fails with two precise sources among imprecise ones and is close to its level elsewhere. It would win .07 in power. We expected to choose it until an independent reader found the designs in which it fails (protocol, "Known before the run"). Least squares with the usual, HC2 or HC3 variance fail as well (exact values in `verdict.txt`).

**Rule 3, from how many sources on: 10, that is 5 pairs.** With 10 sources the power for a drift of 3 SDs from the first to the last source is .52. With sources that share a year there can be fewer pairs, so the package counts pairs.

**Rule 4, may it warn: yes, below .05/R.** All 72 cells with effects that are not normal (t with 3 df, skewness 2, a second population) and all 1,080 others were within the limit, for one and for 12 relations. The largest rates with such effects were .052 and .053.

**Rule 5, a joint test over relations: not added.** Halving the level between the smallest p and a common slope gained .034 on average, less than the .05 that the rule asked for. It helps if all relations drift alike (.436 against .217) and harms if they drift in opposite directions (.152 against .232). Who expects one common drift should say so beforehand and test that alone.

**Rule 6, the price.** Mean power for .10 per decade:

| Years of the sources | `pairs`, 10 sources | 15 | 20 | 40 | Mean | Present test, mean |
|---|---|---|---|---|---|---|
| evenly spread | .14 | .21 | .26 | .47 | .27 | .42 |
| several per year | .17 | .28 | .31 | .53 | .32 | .51 |
| more and more per year | .09 | .12 | .14 | .23 | .14 | .27 |
| one early, the others 15 or more years later | .06 | .07 | .08 | .09 | .08 | .18 |

The warning needs p < .05/R. For a drift of 3 SDs with 10 sources its power is .52 with one relation, .27 with 3, .16 with 6 and .09 with 12. With 20 sources it is .88, .71, .58 and .45.

**Rule 7, what is reported:** the mean difference of the pairs per decade. The slope of the weighted regression stays in the table as a description. It can have the other sign.

## What follows

- `qtp_check()`: the check `trend` uses `pairs`, needs 5 pairs, and may warn below .05/R, also where a source gives several estimates.
- A relation with a strong drift and few sources will often give no finding. The help page says so.

## Limits

Those of the protocol. Above all: known SEs, independent sources, no selective publication. A shock that is common to all studies of a year would look like drift to every test here. The proof for `pairs` is for normal effects. For others there are 72 cells with 10 to 40 sources.

`rates.csv` has every rate, `verdict.txt` the tables from which this record was written.
