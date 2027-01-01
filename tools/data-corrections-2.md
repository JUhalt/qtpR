# TPB data corrections, round 2 (2026-12-11)

**Status: decided and applied on 2026-12-11.** The maintainer accepted every group as proposed, and the recommendations for group K. `inst/extdata/tpb.csv` now holds the corrected values. The rest of this page is the proposal as it was decided; "current" in it means the data before this round.

## Decisions and what was applied

- **Groups A to I: all accepted.** 187 cells in 104 rows. Group I uses the SEs derived from the printed chi-square, which were the values in the file. Group B includes the seven estimate cells that only add decimal places.
- **Group K.** Removed: Zhuang et al. (2021), rows 509–519; Guo et al. (2016), rows 100–109; Ouellette & Wood (1998), rows 273–275; Leong et al. (2023), row 127. Kept with a caveat: Geiger et al. (2019), rows 88–93, and Rich et al. (2015), rows 282–285. All 35 rows are in [`data-raw/tpb-removals-2.csv`](../data-raw/tpb-removals-2.csv) with their stored values, the reason and the decision, so a removed row can be put back. Row numbers here and in that file are those of the 519-row sheet before removal.
- **Result.** 494 rows from 58 sources, 322 of them scored. The summary equals the last row of the effect table below. (The label merge that followed makes it 324 scored rows, and the label audit of 2026-12-18 makes it 338, where the changes of 2026-12-19 leave it; see `NEWS.md`.)
- **Checks on the applied file.** Each of the 187 cells holds its new value. Another 180 commitment cells (`delta`, `delta_se`) in 93 rows changed because their founding row was corrected, and each equals that row's corrected value; 58 of those rows were not otherwise corrected. These counts are for the 519-row sheet before the removals; 176 cells in 91 rows, 56 of them not otherwise corrected, were in the sheet after the removals. An independent reconciliation, written from scratch, found every changed cell explained by a listed correction or by this carry rule. No remaining row takes its commitment from a removed row. The README numbers, its two TPB figures, the regression fixture and the tests of the bundled data were regenerated, and the test suite passes.
- **Opened by these decisions.** The note on Notani (1998) below was wrong and is corrected there; it leaves a question about the study-level intention–behavior example. [`tools/benchmark-figure.R`](benchmark-figure.R) described the data before this round; it was revised for the corrected data on the same day. The question about the example was settled that day too: Notani's row there became a fixed-effect mean with an approximate SE. Two spellings of the descriptive-norm label were then merged ([`data-raw/tpb-corrections-3.csv`](../data-raw/tpb-corrections-3.csv)).

## What was done

The first round ([issue #8](data-corrections-8.md)) corrected the rows that the data checks and the audit had flagged. This round re-extracted the other rows from their sources: 417 rows from 52 papers. (The 102 rows from the 10 papers corrected in round 1 were not re-extracted.)

- Two coders read each paper independently. One of them did not see the stored values.
- A third reader reconciled the two against the page images and proposed changes.
- Two more readers then tried to refute each proposal.

Of 480 proposals, both of those readers upheld 434, they split on 12, and they refuted 34. Most of the 434 concern numbers that `tpb.csv` does not hold (k, N, printed interval bounds) or are notes. The ones that change a cell of `tpb.csv` are in [`data-raw/tpb-corrections-2.csv`](../data-raw/tpb-corrections-2.csv): **187 cell changes to 104 rows, in nine groups (A to I)**. A tenth group (K) covers 35 rows whose stored statistic does not fit the dataset and for which the paper prints no replacement; those need a decision, not a new value.

Every proposal, with its status, votes and evidence, is in [`data-raw/tpb-reextraction-2026-12-11.csv`](../data-raw/tpb-reextraction-2026-12-11.csv). The full reasoning for each group is in [the details page](data-corrections-2-details.md).

## The convention these proposals apply

An estimate in `tpb.csv` is a pooled correlation on the r scale, **not corrected for unreliability or range restriction**. A mean Fisher z that the paper back-transforms to r counts. A mean Fisher z left on the z scale does not.

The warrant is the precedent of round 1: group C there replaced the attenuation-corrected founders of Kim and Hunter (1993a, b) with the observed correlations the papers print, because a corrected value scored against observed correlations overpredicts by construction. No simulation of ours tests this convention. Groups E, F, G and K depend on it.

The SE rule is unchanged from the original analysis: the printed 95% CI of the mean if there is one (width / 3.92), else a printed SE, else (1 − r²)/√(N − 3).

## The groups

| Group | Rows | Cells | Problem | Proposed fix | Recommendation |
|---|---|---|---|---|---|
| **A.** Van den Putte (1993) | 3 | 6 | The stored .53, .53 and .42 are the two-decimal values of the paper's Figure 2. Its Table 3 prints the same means as .527, .534 and .423. Row 471 (.42) founds subjective norm → intention and sets the commitment of 53 later rows. | Use the Table 3 values, with the SE recomputed from N. | **Your call; weak lean to accept.** This is a gain in precision, not an error. The two checkers split 1–1, and keeping the stored values is defensible. The summary barely moves. |
| **B.** Albarracín et al. (2001); Conner et al. (2015); Starfelt Sutton & White (2016); Zaremohzzabieh et al. (2019) | 19 | 26 | The SE was computed from the review's N although the paper prints a 95% CI of the mean. For Albarracín, the estimates are also the abstract's roundings of four-decimal table values (.45 for .4455). | SE from the printed CI. For Albarracín, the four-decimal estimate from the same table cell. | **Accept.** The SE change applies the existing rule. The seven Albarracín estimate changes only add precision; they can be dropped if you prefer the roundings. |
| **C.** Ouellette & Wood (1998); Han & Stoel (2017) | 8 | 14 | Three pairs of Ouellette rows hold each other's subgroup values. Han & Stoel row 117 has a typo in its label (`PCB_to_Int`), and row 119 is labeled `Att_to_SN` but holds the attitude → PBC values. | Swap the values back; correct the two labels and their commitments. | **Accept:** transcription errors, upheld by every reader. |
| **D.** Notani (1998) | 5 | 10 | The stored values match nothing the paper prints. Its Table 2 prints an observed mean r and a weighted mean Fisher z. Its printed interval is z ± 1.96/√(k − 3), which is not a confidence interval of the mean. | Estimate = tanh of the weighted z. SE left empty, so the five rows are no longer scored. | **Accept, medium confidence.** All readers agree the stored values are wrong and that no valid SE is printed. They split 1–1 on which printed statistic to use (for example .47 against .45 in row 256). |
| **E.** Li et al. (2019); Nguyen et al. (2019) | 12 | 24 | The stored values are mean Fisher z, not r. | Back-transform the estimate and both CI bounds; SE from the result. Two misread CI bounds in Nguyen are corrected on the way. | **Accept.** High confidence for six rows, medium for six Nguyen rows where the scale is inferred from the same table. |
| **F.** Bednall et al. (2013); Li et al. (2025); Manning (2009); Tang et al. (2025) | 46 | 91 | The stored value is corrected for attenuation, and the same paper prints the uncorrected one. | Use the printed uncorrected value. SE from its printed CI (Bednall), from N (Li), or rescaled (Tang, Manning). | **Accept.** Same principle as round 1, group C. The Tang and Manning SEs are approximations and probably lower bounds. |
| **G.** Li et al. (2019); Ouellette & Wood (1998) | 4 | 6 | Each paper states that its coding runs the other way (in Li, a negative value means consistency; in Ouellette, control is scored as difficulty), so the stored negative values have the wrong sign for this dataset. | Reverse the sign, and for Li also back-transform from z. | **Accept, with a caveat recorded for the two Ouellette rows** (medium confidence; they are unscored either way). This makes a direction rule explicit: positive means more of the predictor goes with more of the behavior. |
| **H.** Hagger & Hamilton (2024) | 3 | 6 | The stored values are cross-lagged correlations (predictor at time 1, intention at time 2). | Use the same-occasion correlations from the same table (for example .618 for .483). | **Accept, medium confidence.** This is a choice of cell, not a transcription error. Two of the three rows move further from their commitments, so decide on the coding rule and not on the scores. |
| **I.** Sheeran & Taylor (1999) | 4 | 4 | The printed "95% CI" is r ± 1.96 × the between-study SD, not a CI of the mean, so the stored SEs (about .14) are far too large. | SE from the printed χ², as round 1 did for the same problem (.025, .026, .030, .039). | **Accept the diagnosis; choose the SE.** The alternative is the N rule (.0087, .0091, .0108, .0088). The checkers voted on the N-rule values and upheld them; the χ² values rest on the round-1 precedent and were not put to a vote. I lean to χ² for consistency with round 1, and because the four pools are strongly heterogeneous. |

## Group K: statistics that do not fit, with no replacement printed

No value is proposed for these 35 rows, so they are not in the CSV. The options are to keep the rows with a recorded caveat, to remove them (with a record in `data-raw/` so they can be restored), or to add a column that marks the statistic type and lets `qtp()` exclude marked rows. The third is the better long-run design, but it changes the data format and is not needed for a first release.

| Source | Rows | Problem | Recommendation |
|---|---|---|---|
| Zhuang et al. (2021) | 509–519 | Only attenuation-corrected values are printed; the paper prints its correction formula. | Remove. |
| Guo et al. (2016) | 100–109 | All ten values are presented as corrected, and the paper prints no uncorrected ones. | Remove, **against both checkers**, who preferred keeping them with a caveat because the correction cannot be verified. Keeping them is defensible. |
| Ouellette & Wood (1998) | 273–275 | Vote-count estimates of partial effects, not pooled correlations. | Remove. |
| Leong et al. (2023) | 127 | Ten of its 13 pooled inputs are subjective norm → intention effects reused under another label. | Remove. |
| Geiger et al. (2019) | 88–93 | The statistic is right, but the outcome pools intention with behavior. | Keep, with the caveat recorded. |
| Rich et al. (2015) | 282–285 | The statistic is right. The CIs are in Table 1 of the version of record, and the file on hand is the accepted manuscript. | Keep. The SEs can be added once the published version (doi:10.1007/s10865-015-9644-3) is on hand. |

`tools/apply-tpb-corrections.R` could not remove rows when this was proposed. A `remove` step was added for the decision above; it reads `data-raw/tpb-removals-2.csv` and checks every stored value of a row before dropping it.

## Effect on the TPB summary

`commitment = "provided"`, each group applied alone to the current data, then together.

| | Rows | Scored | Mean CRPS | 95% coverage | Mean z | Mean z² | Skill CRPS | Skill log | Signed TQ (scaled) |
|---|---|---|---|---|---|---|---|---|---|
| Current | 519 | 340 | .097 | .971 | −.229 | .892 | −.024 | −.257 | 23.93 |
| A only | 519 | 340 | .097 | .971 | −.232 | .893 | −.024 | −.257 | 23.92 |
| B only | 519 | 340 | .098 | .979 | −.218 | .855 | −.024 | −.260 | 23.92 |
| C only | 519 | 341 | .097 | .968 | −.224 | .889 | −.024 | −.257 | 24.01 |
| D only | 519 | 335 | .097 | .970 | −.223 | .899 | −.024 | −.254 | 23.61 |
| E only | 519 | 340 | .097 | .971 | −.237 | .887 | −.024 | −.263 | 23.71 |
| F only | 519 | 340 | .097 | .959 | −.224 | .991 | −.025 | −.287 | 23.06 |
| G only | 519 | 340 | .094 | .974 | −.218 | .778 | −.024 | −.292 | 24.43 |
| H only | 519 | 340 | .097 | .971 | −.223 | .891 | −.023 | −.253 | 24.10 |
| I only | 519 | 340 | .097 | .971 | −.229 | .897 | −.024 | −.259 | 23.98 |
| **A to I together** | 519 | 336 | .095 | .967 | −.197 | .845 | −.026 | −.323 | 23.35 |
| K removals only (recommended set) | 494 | 326 | .098 | .969 | −.249 | .898 | −.024 | −.255 | 22.49 |
| K removals, Guo kept | 504 | 336 | .097 | .970 | −.230 | .900 | −.024 | −.257 | 23.45 |
| **A to I and the K removals** | 494 | 322 | .095 | .966 | −.220 | .846 | −.026 | −.322 | 21.91 |

The largest single effects are on mean z²: it rises from .892 to .991 under group F and falls to .778 under group G. No group changes the direction of any headline result: skill against the running meta-analysis stays slightly negative, and coverage stays near .97.

## Notes that change no value

- **Sheeran (2002), row 374** (intention → behavior, .53). Kept by the maintainer's decision of 2026-12-11. Caveat: the pooled value includes Kim and Hunter's attenuation-corrected .82; with their uncorrected .46, the recomputed pool is about .49 to .50. *Read 2027-01-01 in the published chapter (Table 1.1, p. 4):* the table enters Kim and Hunter with N 5,216, 18 samples and r .82. These are the figures of their attitude–intention line for studies with a moderate match, after full correction (Kim & Hunter, 1993b, Table 4, p. 348). Their intention–behavior mean is also .82 after full correction, on 47 samples and N 10,203 (Table 3, p. 346). The recomputed pool is .49 to .50 with either N. (Row 374 is row 360 of the present sheet.)
- **Xiao & Wong (2020)**, rows 497, 499, 501. The paper's "norm" combines descriptive and injunctive norm measures. No change proposed.
- **Notani (1998) and the intention–behavior files.** *Corrected on applying group D.* This note first said that `data-raw/tpb-ib/derivations.md` reads Notani's printed interval as a confidence interval. It does not. It uses the same weighted mean z as group D (.47, r = .438), so the two datasets agree on the estimate. It then reads the interval as ±1.96 SD of the study values and derives an SE (.0228) and a τ (.126) from it. Group D found that the interval equals z ± 1.96/√(k − 3), which depends on k alone, so that SE and τ do not measure the spread of the studies. What should replace them in `inst/extdata/tpb-ib-reviews.csv` is an open question for the maintainer; the options are set out in the group D section of the details page. Nothing in the study-level files was changed in this round. *Settled later on 2026-12-11:* the row is now a fixed-effect mean with an approximate SE and no τ (see the note above and `inst/extdata/tpb-ib/derivations.md`).
- **Items the checkers refuted** (34) are not proposed: 15 for Schlaegel & Koenig (2013), 7 for Manning (2009), 5 each for Hagger & Hamilton (2024) and Notani (1998), 2 for Geiger et al. (2019). They are in the full list with status `refuted`.

## Limits

- Each group's draft was checked twice, once by code and once against the evidence. The revisions that followed changed wording only: no cell value changed after the checks. The merged file was then checked by code (every old value against `tpb.csv`, one group per data row, values in range, and a preview run of each group).
- The re-extraction read the PDFs on file. For Rich et al. (2015) that is not the version of record.
- The 102 rows that round 1 examined (in ten papers) were corrected where flagged but were not re-extracted in full.
- Primary-study overlap between the meta-analyses has not been mapped yet. It affects how independent the scored rows are, not the values here. *2027-01-01:* it is mapped now (`data-raw/tpb-overlap`).

## How it was applied

The `decision` column of the CSV was filled with `accept`, and the removals file was written from the corrected sheet. Then, in this order:

```
Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-2.csv
Rscript tools/apply-tpb-corrections.R remove --file=data-raw/tpb-removals-2.csv
```

The first checks that each cell still holds the old value before changing it. The second checks every stored value of each listed row before dropping the rows marked `remove`. Neither runs twice on the same data: each stops when a row or a cell is no longer what its file records. The removals also stop unless both rounds of corrections have been applied. `tools/prepare-data.R` rebuilds the sheet from the original analysis table, so after it both rounds must be rerun, and then the removals.
