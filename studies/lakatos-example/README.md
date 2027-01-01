# The example of the guide "From Lakatos to a score"

The guide `vignettes/lakatos.Rmd` shows one set of made-up studies. This folder answers how often the same comparison comes out as shown there. It is a calculation by simulation. No rules were fixed beforehand, and nothing in the package was chosen with it.

## The made-up programs

A theory says that two things correlate .50 when both are measured without error. The outcome has a reliability of .80. A short scale for the predictor has a reliability of .50, a better one of .90. By Spearman's formula the observed correlations are then .316 and .424.

- Ten studies with the short scale, 2001 to 2010.
- Then 12 more with the short scale and 5, 12 or 30 with the better one, 2013 to 2024.
- 300 people per study. True effects vary with an SD of .05 (Fisher z).

Four versions of the theory are scored: `original` (.50 for both scales, from 2000), `lowered` (.32 for both, from 2012), `measurement` (.32 and .42, from 2012) and `withdrawn` (.32 for the short scale only, from 2012).

There are two worlds. In one, the better scale gives a larger correlation, so `measurement` is right. In the other, both scales give .316, so `lowered` is right.

## Result

500 programs per cell. Share in which one version beats the other with p < .05 in `qtp_versions()`:

| World | Later studies with the better scale | `measurement` beats `lowered` | `lowered` beats `measurement` | `measurement` beats `withdrawn` | `withdrawn` beats `measurement` |
|---|---|---|---|---|---|
| The better scale gives a larger correlation | 5 | .126 | 0 | 0 | 0 |
| | 12 | .664 | 0 | .056 | .002 |
| | 30 | .994 | 0 | .100 | 0 |
| The scale does not matter | 5 | 0 | .124 | 0 | .044 |
| | 12 | 0 | .668 | 0 | .548 |
| | 30 | 0 | .984 | 0 | .982 |

The standard error of a share is at most .022.

- The right repair never lost to the wrong one with p < .05 in these programs. With five later studies the question mostly stays open.
- A correct new prediction hardly beats saying nothing (mean gain .002 to .003). A version that is silent is scored like the running average of earlier studies, and this average learns the new correlation after a few studies.

- The check `commitment_off` asks a simpler question: is .32 off for the better scale? It is a t test of the later studies, so its power can be computed exactly. With an SD of sqrt(.05² + 1/297) between estimates and a distance of atanh(.424) − atanh(.32), it is .75 with 5 studies and above .99 with 12.

These numbers hold for this example only: for two predictions that differ by .10 (.32 and .42), 300 people per study and an SD of .05 between true effects.

## Files

- `run.R`: the script. `Rscript studies/lakatos-example/run.R 500 4` takes a few minutes.
- `outcomes.csv`: all six pairs of versions in every cell. `b_better` and `a_better` are the shares with p < .05.
