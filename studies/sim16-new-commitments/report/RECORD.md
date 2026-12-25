# sim16-new-commitments: record

Run 2026-12-25 at commit 2f0e144 (the frozen protocol), without a stop: 931 cells with 8,000 programs each. It took about two hours with 4 workers. All seven gates passed.

**Record: the 95% interval that the package prints is no answer to the question how commitments of this kind do in general. Read that way it missed in up to .80 of programs with normal errors. One interval of the mean skill holds if the errors of the commitments are normal, if the commitments were set independently, and if the relations were not chosen because of their results: `combined`, from 12 relations on for theories and from 5 on for first estimates. If a few commitments are far off, it misses in up to .57, and the record may not show it: if one in twenty is far off, a record of 12 holds none of them in .54 of cases, and one of 35 in .17. So no default line is proposed. By the protocol this is outcome A for both classes: an interval on request.**

"Commitments of this kind" are new commitments with the same distribution of errors, scored in relations with as many later studies as in the record. *Theories* state a value and an SD of their own. For *first estimates* the first study of a relation is the commitment. The *error* of a commitment is its stated value minus the true mean of the relation. The *mean error* keeps the sign: are the commitments too high or too low on average? The *typical error* is the root of the mean squared error.

An interval *holds* when its miss rate plus two Monte Carlo SEs is at most .075 in all deciding cells. These have normal errors or none, and all commitments and studies in them are independent of each other. The number after the name of an interval is the smallest number of relations from which it holds.

## What a user should know

1. **The printed interval is about the commitments that were scored.** The printout and its help say so, and this stays right. As an interval for commitments of this kind it missed in .05 to .80 of programs when the commitments had errors (normal errors, 5 to 35 relations). Only for commitments that are exactly right does it hold (at most .05).
2. **Neither more studies nor more commitments repair this.** The commitment is the unit that is drawn. With 10 estimates per relation the printed interval missed in .30 of programs with 5 relations and in .29 with 35, with 30 estimates in .55 and .54 (medians, normal errors). Clustering by relation instead of by source is not enough either. With 5 relations a t interval over the relation means missed in up to .18, and with 35 still in up to .11.
3. **The price of an honest answer is a wide interval.** Where it holds, `combined` is 2.4 to 4.6 times as wide as the printed one, and .04 to .17 wide (medians of the kinds with normal errors). The expected skills there run from -.16 to .01.
4. **Whether commitments are too high or too low on average is the easier question.** If every source reports one relation, a plain t interval over the errors of the relations holds from 5 relations on, for theories and for first estimates (at most .057, normal errors). But it is wide: .15 to .69 with 5 relations and .04 to .21 with 35 (medians of the kinds with normal errors; .09 and .03 if the commitments are exactly right). It fails when sources report several relations (up to .74), and when a few commitments are far off to one side (up to .18).
5. **If one source set or influenced all commitments, or if they were chosen because they did well, no interval of the mean skill holds.** With one source for all, `combined` missed in up to .21 and the t interval of the mean error in up to .74. When the better of two commitments was kept, `combined` missed in .10 to .18 with 5 relations and in .90 to .96 with 35. Only the mean error stayed right after this choice (at most .054), because the errors were spread evenly around 0.

## The rules

`t` is a t interval over one value per relation, and `Hall` corrects it for skewness. `two-way` is clustered by relation and by source. `chi2-t` is an interval of the typical error from a chi-square distribution. `combined` is an interval clustered by source, made wider by what `chi2-t` allows for the draw of the commitments.

| Target | Theories, normal errors | First estimates, normal errors | Sources that report several relations | With the three non-normal kinds |
|---|---|---|---|---|
| Mean skill, each commitment counted once | `combined`, 12 | `combined`, 5 | theories: `combined`, 12. First estimates: `combined` (at most .047 in six cells with 13 relations) | none |
| Mean skill over rows, as printed | none | none | none | none |
| Log skill | none | `combined`, 5 | theories: none. First estimates: `combined` (at most .026 in the same six cells) | none |
| Mean error | `t`, 5 | `t`, 5 | theories: `two-way`, 5. First estimates: none (`two-way` .074, `t` .102) | none |
| Typical error | `chi2-t`, 20, if the median relation has 10 or more estimates | none | none | none |
| SD of the errors | none | none | none | none |

**Mean skill.** The largest miss rates of three intervals:

| Kind | Interval | 5 | 6 | 12 and 13 | 20 | 35 relations |
|---|---|---|---|---|---|---|
| Theories, normal errors | `combined` | .077 | .076 | .062 | .048 | .060 |
| | t over relations | .164 | .152 | .116 | .079 | .080 |
| | `Hall` | .109 | .102 | .089 | .088 | .097 |
| First estimates | `combined` | .044 | .046 | .039 | .038 | .044 |
| | t over relations | .182 | .163 | .129 | .099 | .109 |
| | `Hall` | .130 | .118 | .093 | .059 | .072 |
| `mixed`: one in five with larger errors | `combined` | .179 | .196 | .239 | .175 | .214 |
| `one-sided`: one in five too high by .25 | `combined` | .234 | .234 | .155 | .110 | .121 |
| `rare`: one in twenty too high by .50 | `combined` | .355 | .384 | .565 | .407 | .306 |

- `combined` is often too careful. Its miss rate is below .025 in .46 of the cells with theories from 12 relations on, and in .55 of the cells with first estimates from 5 on. With both ends of the accepted range (.025 to .075) it would not hold. For theories no candidate would then, for first estimates `Hall` and `bootstrap-t` from 20 relations on, if the median relation has 10 or more estimates.
- *Direction of the misses.* When the errors are not normal, the record mostly looks better than the kind is (.69 to .83 of the misses of `combined`, by kind). The likely reason is that it holds none or few of the bad commitments. With normal errors it looks better in .66 of the misses for first estimates, and worse in .62 for theories from 12 relations on.
- *Is it of use?* From 12 relations on the interval lay wholly below 0 in .06 to 1.00 of programs for `sure`, .76 to 1.00 for `wild` and .12 to 1.00 for `high`, whose expected skill is negative in every cell. For the honest kind `theory` (expected skill -.03 to .01) it did so in .002 to 1.00, and for `first` in .08 to 1.00 from 5 relations on. For `exact` it lay wholly above 0 in .37 to 1.00. On the wrong side of 0 it lay in at most .005 with normal errors, but in up to .10 with `rare`.

**Rule 3** gives no candidate for any target. The protocol says that the design all but fixes this. The largest miss rates of the candidates proposed below with the non-normal kinds, from their own number of relations on: `combined` .565 (mean skill) and .661 (log skill), `t` and `two-way` of the mean error .184, `chi2-t` .47 without the short layouts.

**Arms that do not decide.** Largest miss rates with normal errors:

| Arm | `combined` | t over relations | Mean error: `t`, `two-way` | Typical error: `chi2-t` | Printed interval |
|---|---|---|---|---|---|
| One source sets or influences all commitments | .210 | .565 | .743, .508 | .505 | .341 |
| The better of two commitments is kept | .964 | .993 | .054, .054 | .990 | 1.000 |
| Relations with fewer than five estimates count too | .195 | .137 | .053, .048 | .194 | .695 |

The last arm also ran with `mixed`: .115, .074, .047 and .042, .481, .726. The intervals of the SD of the errors missed in up to .87, .99 and .98 in the three arms.

## What follows

Texts that the rules demand:

- `?qtp`: the sentence that the printed interval is about the scored commitments stays. It gets the miss rates above, and the statement that the mean over rows has no interval for commitments of this kind.

Proposals. The maintainer decides, and no function was changed. Each interval appears on request only, from the number of relations given below up to 35. All relations must be in one metric and have five or more usable estimates. Otherwise the text says that the question cannot be answered, and why. The words of the line are "if the errors of such commitments are normal", "if the commitments were set independently" and "this assumes that the relations were not chosen because of their results". It does not appear when one source gave more than a quarter of the commitments. Its help gives the largest miss rate with the non-normal kinds. For the skill it also says what was not tested, and that with very large errors `combined` can miss in up to .09 (5 relations), .08 (12) and .07 (35; calculated, no noise in the later studies).

1. *Mean skill of commitments of this kind, each counted once, in relations with as many later studies as here:* `combined`, from 12 relations on for theories and from 5 on for first estimates. The text gives this mean next to the printed one, because they differ.
2. *Mean error of the commitments:* `two-way` for theories from 5 relations on. It equals `t` when every source reports one relation. For first estimates `t` from 5 relations on, only if every source reports one relation.
3. *Typical error of theories:* `chi2-t` from 20 relations on, only if every source reports one relation and the median relation has 10 or more estimates.
4. *Log skill of first estimates:* `combined`, from 5 relations on.

Our advice, which no rule demands: begin with the mean error. It needs few relations, the method is known, and its unit is that of the estimates. But it answers another question. The kind `wild` has a mean error of 0 and an expected skill of -.09 to -.16. `combined` was built for this study and has no literature of its own. It also fails by more than the mean error when errors are not normal (.565 against .184), and a user cannot check that.

## Limits

Normal estimates, right SEs, no selective publication, stable true means. SD of the errors up to .30. More than 35 relations were not tested. SEs below .04 were tested with up to 12 relations, and with 13 in the layout of the bundled sheet. The answer holds for relations with as many later studies as in the record, because the reference forecast gets better with every study.

Not tested: other kinds of errors that are not normal (the three kinds were theories only), such errors together with shared sources, correlations other than .5, errors that depend on the size of the relation or on tau, and a tau of 0 in all relations.

## Files

`verdict.txt` (gates, tables, all candidates that hold, record), `rates.csv.gz` (every candidate in every cell, with width, side of the misses and the share of intervals wholly above or below 0), `layouts.csv.gz`, `limits.csv` and `limits-crps.csv` (calculations with very many later studies).
