# Exploratory figures: simulated programs by true type

**Exploratory and post hoc. Not part of the preregistered analysis.** These figures were made after the confirmatory results were seen. They describe simulated scenarios whose types are fixed by design. They test nothing, and agreement with the designed types in simulation is not evidence that the scores classify real research programs.

## Files

| File | Contents |
|---|---|
| `trajectory-by-class.R` | Reads the evaluation programs of every 2b and 2bh cell of the frozen full run and summarizes them over the six periods, by scenario and by true type. It reads only the cell files, changes no table of `report.R`, and writes nothing into the run folder. |
| `trajectory-by-class.csv` | Its output: 980 rows over 9 measures, by scenario and by true type, with equal cell weights and the MCSE of `R/report-lib.R` (`agg_cells`). The columns `lo` and `hi` are the 2.5% and 97.5% quantiles of the cell means, not a confidence interval. Read it with `comment.char = "#"`. |
| [`tools/trajectory-figures.R`](../../../tools/trajectory-figures.R) | Draws the two figures below from the scenario rows of the CSV. Needs ggplot2 only. |

## Reproduce

From `studies/sim2-validation`, with the library of the frozen build:

```
R_LIBS=C:/qtpR-sim/lib Rscript --vanilla exploratory/trajectory-by-class.R --run C:/qtpR-sim/out/full --dest exploratory
```

Then, from the repository root:

```
Rscript tools/trajectory-figures.R
```

Both steps were rerun on 2026-12-11 and gave byte-identical files.

## Main scenarios (Study 2b)

![Five small line charts in a 2 x 3 grid, with periods 1-6 on the x axis and one line per scenario.](../../../man/figures/sim-trajectory-types.png)

Exploratory and post hoc; not part of the preregistered analysis. The lines show simulated research programs whose true type is fixed by design (Study 2b of the validation simulation, frozen full run). Each line is one scenario: the mean over its 96 design cells, with equal weights and 400 evaluation programs per cell. Color and marker show the true type. The scenarios (studies/sim2-validation/PROTOCOL-AMENDMENT.md, section 3) are:
- M: benchmark commitments taken from the founding meta-analysis, never revised.
- M_scope: as M, plus 6 novel relations, each with a benchmark from its own first meta-analysis.
- P1: theory commitments with bias .15, revised toward the truth after periods 2 and 4 (to .08, then .02).
- P2: core as M, plus 6 novel relations whose theory commitments are made before their data and set at the true value plus a small jitter.
- P3: the true effect drifts, and the commitments are revised after each of periods 1-5 to the next period's true value.
- S1: a benchmark from a founding meta-analysis whose samples are inflated by .15, never revised.
- S2: theory commitments with bias .15, whose revisions after periods 2 and 4 only flip the sign of the bias.
- D1: the true effect drifts and the benchmarks are never revised.
- D2: as D1, but from the end of period 3 the commitment is reset each period to the pooled samples up to the end of the previous period (lagging accommodation).
- D3: core as M, plus 6 novel relations whose theory commitments are biased .20 toward the core mean.
So in panel (a), M_scope, P2 and D3 score 12 relations (6 core, plus 6 novel ones that enter in periods 3-5) and the others score 6. Panels b-d score the 6 core relations of every scenario.

The panels:
(a) The legacy score: cumulative variance-scaled signed TQ over all relations, at meta level, with no holdout.
(b) CRPS of the core commitments, scored out of sample at study level (lower is better).
(c) CRPS skill of the core commitments against the running meta-analysis (0 = no better than the meta-analysis).
(d) True RMS bias of the core commitments.
(e) True RMS bias of the novel relations of M_scope, P2 and D3, which b and c do not score. This is one value per program, drawn flat over periods 3-6 because each novel relation's commitment and true effect stay fixed.

In (a), M_scope's line hides P2's, and M's line hides most of D1's; the merged labels name both. In b-d, only P1 and S2 have period 1, because their theory commitments are dated before the first data; the other scenarios start at period 2. P1 and S2 coincide in periods 1-2 because both commitments start with bias .15. P1 is drawn on top, so S2's first segment lies under P1's. P2 and D3 get their type from their novel relations. Their core relations are built like M's and match M in b-d, where the maturing lines are drawn on top and hide them. A label that names several scenarios marks lines that end within 2% of the panel's data range of each other (for example, P1 0.084 and P3 0.085 in b).

For context (studies/sim2-validation/results/full/tables/2b-confusion.csv and 2b-recall.csv): the legacy rule labels a program progressive when at least 90% of its cumulative-TQ transitions are nondecreasing; otherwise it leaves the program unclassified. So its balanced accuracy cannot exceed chance (.25); it reaches .239. It labels 95.6% of progressive programs progressive, but also 98.8% of maturing, 79.4% of stagnant and 94.6% of degenerative programs.

**Description of the figure.** Five small line charts in a 2 x 3 grid, with periods 1-6 on the x axis and one line per scenario. Color and marker show the true type: progressive blue circles, maturing aqua squares, stagnant yellow triangles, degenerative red diamonds. The legend is in the sixth cell, and a six-line note is below the grid. (a) Legacy cumulative TQ: every scenario rises. The three scenarios that score 12 relations rather than 6 end highest: P2 4.50, M_scope 4.48, D3 3.86. The others end between 2.32 (S2) and 3.47 (P3). S1 starts highest (0.67), and S2 ends lowest. (b) CRPS of core commitments: P1 and S2 start together at 0.128. P1 then falls in two steps to 0.084, while S2 stays flat. D1 rises from 0.099 to 0.225 and D2 from 0.098 to 0.156. M, M_scope, P2 and D3 lie on one flat line at 0.091. P3 is flat at 0.085 and S1 at 0.132. (c) CRPS skill: only P3 is above 0, rising to +0.046. P1 and S2 start together at -0.025 and are both at -0.039 in period 2. P1 then rises to just below 0 (-0.001), and S2 drifts down to -0.044. M, M_scope, P2 and D3 drift down together to -0.007, and S1 to -0.045. D2 falls to -0.025 and D1 to -0.093. (d) True RMS bias of core commitments: P1 and S2 start together at 0.151. P1 falls in two steps to 0.027, and S2 stays flat. P3 is flat at 0.019, M, M_scope, P2 and D3 at 0.062, and S1 at 0.164. D1 and D2 start together at 0.087 and rise to 0.307 and 0.207. (e) True RMS bias of novel relations, drawn as flat lines over periods 3-6: P2 0.019, M_scope 0.062, D3 0.201.

## Held-out scenarios (Study 2bh)

![Four small line charts with periods 1-6 on the x axis and one line per held-out scenario: P4 progressive (blue circles), M2 maturing (aqua squares), S3 stagnant (yellow triangles), D4 degenerative (red diamonds).](../../../man/figures/sim-trajectory-types-heldout.png)

Exploratory and post hoc; not part of the preregistered analysis. These are the held-out scenarios of the validation simulation (Study 2bh, frozen full run): one scenario per true type, and no rule result for them was seen before the confirmatory run. Each line is the mean over 96 design cells, with equal weights and 200 evaluation programs per cell. The scenarios are:
- P4: theory commitments with bias .20, revised toward the truth after every period (.20, .16, .12, .08, .04, 0).
- M2: benchmarks, never revised, whose core relations are founded in stages (periods 1, 1, 2, 2, 3, 3).
- S3: a theory commitment of delta = 0 plus jitter, never revised, so it is no better than predicting zero. Its commitments are about zero (jitter SD .02), so they claim no effect size and their sign is random; they are not commitments to the opposite direction.
- D4: theory commitments with bias .05, revised away from the truth after periods 2 and 4 (to .12, then .20).

Panels a-d are as in the main figure. No held-out scenario has novel relations, so there is no panel e. In b-d, P4, S3 and D4 have period 1; M2 starts at period 2. D4 and M2 nearly coincide at period 2 in b-d, and M2 is drawn on top.

For context (studies/sim2-validation/results/full/tables/2bh-confusion.csv and 2bh-recall.csv): the legacy rule labels 85% of P4, 98% of M2, 41% of S3 and 56% of D4 programs progressive (balanced accuracy .213; chance is .25).

**Description of the figure.** Four small line charts with periods 1-6 on the x axis and one line per held-out scenario: P4 progressive (blue circles), M2 maturing (aqua squares), S3 stagnant (yellow triangles), D4 degenerative (red diamonds). The legend is at the bottom right, and a three-line note is below. (a) Legacy cumulative TQ: P4, M2 and D4 rise almost together, to 2.63, 2.53 and 2.30. S3 stays at about 0 (-0.011). (b) CRPS of core commitments: P4 falls from 0.159 to 0.084, and D4 rises in two steps from 0.089 to 0.159. M2 is flat at 0.091 and S3 at 0.246. (c) CRPS skill: P4 rises from -0.056 to 0.000. D4 starts slightly above 0 (+0.014) and falls in steps to -0.075. M2 drifts from -0.003 to -0.007, and S3 stays near -0.16 (-0.143 to -0.162). (d) True RMS bias of core commitments: P4 falls from 0.201 to 0.019, and D4 rises in steps from 0.053 to 0.201. M2 is about 0.06 (0.057 to 0.062), and S3 is flat at 0.305. In b-d, D4 and M2 nearly coincide at period 2.

## Limits

- Each line is a mean over 96 design cells. The cells differ, so a single program can look unlike its scenario's line.
- The figures show no uncertainty bands. The Monte Carlo error of each plotted mean is too small to see: at most .0065 for cumulative TQ and .0003 in the other panels, under 0.2% of the panel's range. The spread across design cells is much larger; it is in the CSV (`lo`, `hi`).
- There is no per-period true bias for the novel relations. The frozen cell files hold one value per program, so panel (e) is drawn flat.
- The meta-level CRPS and skill, the noise-corrected squared bias and the latent magnitude are in the CSV but are not plotted.
- The scenario types come from the protocol amendment. The simulation does not test whether real programs fall into these types.
