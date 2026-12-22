# Which question does the interval of the mean skill answer?

`summary(fit)` prints a 95% interval of the mean CRPS skill, from an SE that is clustered by source. It can be read in two ways:

- **These commitments:** how much better or worse do the commitments that were scored forecast, on average over new data?
- **Commitments of this kind:** how do such commitments forecast in general, if others had been drawn?

**Answer: the interval is right for the first question and far too narrow for the second.** All rows of a relation share one commitment. Its error does not average out over sources, so clustering by source cannot see it.

Share of 6,000 simulated programs in which the 95% interval misses the target (.05 is right; Monte Carlo SE at most .007):

| Layout | These commitments | Commitments of this kind | The second, clustered by relation |
|---|---|---|---|
| Bundled TPB sheet (266 rows, 47 sources, 35 relations) | .041 | .501 | .178 |
| 6 relations of 20 rows | .026 | .346 | .147 |
| 12 relations of 10 rows | .027 | .179 | .106 |
| 35 relations of 8 rows | .022 | .133 | .069 |
| 12 relations, 20 sources that each report all of them | .023 | .311 | .118 |
| 6 relations of 20 rows, commitments exactly right | .004 | .004 | .042 |

- For the first question the interval is somewhat wide. A user errs on the safe side.
- Clustering by relation helps with the second question but is not enough in the TPB layout, where a few relations hold most rows.
- With exact commitments there is only one question.

## How it was done

`run.R` draws programs with a known tau, normal effects and commitments whose stated uncertainty is right. The two targets are calculated, not simulated, because the expected CRPS of a normal forecast has a closed form. `output.txt` is the printout, with intervals clustered by source, by relation and both ways.

```sh
Rscript --vanilla studies/skill-interval/run.R 6000
```

It takes under two minutes and installs nothing.

## Limits

- This is a check made after a review of the stored results, without a protocol fixed in advance. It decides no default.
- Tau is known here. With an estimated tau, [`sim4-moderator-levels`](../sim4-moderator-levels/report/RECORD.md) found misses of .047 to .055 for the first question in the TPB layout.
- Earlier signs of the second problem: `sim3-defaults/CHB-016` stored misses of .126 to .130 for commitments whose expected skill was exactly 0.
- The relations are independent here. If one source sets the commitments of several relations, the second question gets harder still.
