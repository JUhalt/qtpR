# Primary studies shared by the planned-behavior meta-analyses

Many meta-analyses in `inst/extdata/tpb.csv` pool some of the same primary studies, so they are not independent tests of a benchmark. This folder maps which paper is in which meta-analysis and measures what that does to the example (issue 17).

## What it shows

1. **Most pairs of meta-analyses share nothing that can be seen.** The median correlation from shared papers is 0 in each of the four relations with the most estimates. A few pairs share a lot: Randall and Wolff (1994) contains 29 of the 31 papers of Sheppard et al. (1988).
2. **An SE that takes the meta-analyses as independent is too small, by a modest factor.** Where the papers say which studies gave the relation, the factor is 1.05 to 1.08 for the three intention relations and 1.20 for intention-behavior. With every list used as a whole it is 1.22 to 1.30. Most of this comes from many small overlaps and not from the few large ones.
3. **The results of the example do not depend on it.** Of its 267 scored rows, 36 share at least one paper with the source of their benchmark. Without them, 96% of the effects are inside the 95% predictive interval (96% with them), the mean z is -0.35 (-0.34), and the skill is -.023 (-.021).

| Scored rows (all relations) | n | Inside 95% | Mean z | Mean z² | Mean CRPS | CRPS skill (SE) |
|---|---|---|---|---|---|---|
| all | 267 | .963 | -0.343 | 0.832 | .0917 | -.0209 (.0024) |
| without rows that share a tenth or more of the founder's papers | 255 | .961 | -0.359 | 0.851 | .0934 | -.0216 (.0025) |
| without any row that shares a paper with its founder | 231 | .957 | -0.349 | 0.888 | .0964 | -.0228 (.0026) |
| only rows whose lists are known and share nothing | 143 | .958 | -0.321 | 0.841 | .1023 | -.0224 (.0029) |

The founder is the meta-analysis that gives the benchmark of a relation. `consequences.csv` has the same table for the four relations alone.

## How far it can be trusted

- **Lists.** Of the 48 meta-analyses with an estimate in one of the four relations, 39 name at least some of their studies. Nine do not, in the papers at hand: Bednall 2013, Hagger 2024, Li 2025, Nardi 2019, Sheeran 2002, Tsou 2023, White 2023, Widman 2025, and Xiao and Wong 2020. Their overlap is unknown, not zero. Some lists are incomplete, above all McDermott 2015 (12 of 22 publications), Rich 2015 (6 of 27 studies) and Morren 2021 (200 of 231 articles, 25 of them inferred from the text). Riebl 2015 names 34 reviewed articles, of which 21 were pooled. Two more lists (McEachan 2011; Ouellette and Wood 1998, in the sheet as `Ouellette1998`) helped with the matching. Their rows in the sheet are levels of a moderator, which are never scored, so they are in no table. Six meta-analyses with estimates in other relations only were not read.
- **Seen and possible overlap.** About half of the meta-analyses do not say which studies gave which relation. Their whole list is used then, which can be far too long: Hausenblas et al. (1997) list 31 studies but pooled 10 effects for perceived control and intention, so the 27 papers they share with Downs and Hausenblas (2005) are at most 10 for that relation. The tables therefore say whether an overlap was `seen` or is `possible`, and give the largest number that the printed count of effects allows (`shared_at_most`). Each printed count was read once; those of Hausenblas 1997, Van den Putte 1993, Armitage and Conner 2001, Downs and Hausenblas 2005 and McEachan 2011 were read twice.
- **Reading and matching.** An independent reader checked 126 random entries and looked for 440 studies on chosen pages, and found no wrong and no missing entry. Another reader matched the papers again with other code and recomputed every table. They found no wrong match and one possible match that had been missed, which is now logged.
- **The measure.** The correlation is the number of shared papers over the square root of the product of the two counts. It holds for unweighted means of one effect per paper. Several effects per paper, weights by precision, and papers on the same participants can make it higher or lower. Counted by effects and not by papers, it is .91 and not .69 for Randall and Wolff with Sheppard.

## Files

| File | Content |
|---|---|
| `lists/*.csv` | One file per meta-analysis, one line per listed study: authors, year, sample, N, relations if stated, page of the PDF, note. A file with a header only means that no list was at hand. |
| `match.py` | Gives each paper one key. Every decision that is not an exact match is in `matching_log.csv`. Six matches are uncertain. Where the two readings differ, `uncertain.csv` has the key for each. |
| `studies.csv` | All lines with their keys: 2,479 lines, 1,507 papers, 388 of them in two or more lists. |
| `printed-k.csv` | The number of effects that a meta-analysis printed for a relation, where its list does not say which studies gave it. |
| `overlap.R` | Makes the four tables below. The measure is derived in its header. |
| `overlap-pairs.csv` | Each pair of meta-analyses in each of the four relations. |
| `overlap-summary.csv` | Each relation: pairs that share papers, mean and largest correlation, corrected covered area (Pieper et al., 2014), effective number of independent meta-analyses, and the factor for an SE. |
| `founder-overlap.csv` | Each scored row of the example with its founder. |
| `consequences.csv` | The example's results without the rows that share papers with their founder. |

To run it again, from the top folder of the repository:

```sh
python -I data-raw/tpb-overlap/match.py
Rscript --vanilla data-raw/tpb-overlap/overlap.R
```

## Reference

Pieper, D., Antoine, S.-L., Mathes, T., Neugebauer, E. A. M., & Eikermann, M. (2014). Systematic review finds overlapping reviews were not mentioned in every other overview. *Journal of Clinical Epidemiology, 67*(4), 368-375. https://doi.org/10.1016/j.jclinepi.2013.11.007
