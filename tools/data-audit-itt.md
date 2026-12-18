# Audit of the review-level integrated threat table (2026-12-11)

**Status: the maintainer retired the table on 2026-12-11 (option 1 below). The file is kept unchanged as a record, with this audit, and must not be used for analysis.**

## Summary

`data-raw/review-level/itt_meta.csv` holds 15 review-level estimates from six sources, in the layout of the original analysis. It is not installed with the package. Each row was re-extracted from its source PDF by two coders who did not see the stored values, reconciled against page images, and each proposed correction was put to two checkers.

The table is not usable as it stands. Of 55 discrepancies, the checkers upheld 51, split on 1 and refuted 3. They fall into four kinds:

1. **Values that are not in the cited source.** The intervals stored for Riek et al. (2006), the estimates stored for Aberson (2019), Cowling et al. (2019), Van Assche et al. (2023) and Weber et al. (2025), and the intervals stored for Knez (2020) do not appear in those papers and cannot be derived from what they print.
2. **Rows that are not threat–attitude correlations.** Aberson (2019) pools indirect effects of contact through threat. Weber et al. (2025) pool the effects of migrant attributes in survey experiments. Van Assche et al. (2023) report a partial regression coefficient.
3. **A column shift.** In seven rows the interval sits one column to the right (lower bound in `CI_upper`, upper bound in `SE`), as the first data review had already noted.
4. **Missing or wrong k and N.**

**The study-level integrated threat example that the package ships is not affected.** `inst/extdata/itt-reviews.csv` was built separately from the PDFs, and its values for Riek et al. (2006), Cowling et al. (2019) and Knez (2020) agree with this re-extraction (for example Riek realistic threat r = .42, k = 38, N = 37,516; Cowling realistic threat z = 1.11 [0.61, 1.61], k = 3).

Every finding, with the printed evidence and the checkers' votes, is in [`data-raw/review-level/itt_meta-audit-2026-12-11.csv`](../data-raw/review-level/itt_meta-audit-2026-12-11.csv).

## By source

| Source | Rows | What is stored | What the paper prints | Usable as a pooled correlation with an SE? |
|---|---|---|---|---|
| Riek et al. (2006) | 1–4 | r = .42, .45, .46, .44 with 95% CIs; k = 29 and no N in row 4 | The four correlations are right. The paper prints **no CI and no SE** anywhere; it prints k, N, Q and a fail-safe N. Row 4 has k = 31 and N = 9,449. | Yes, with the SE from N (or from Q, k and N). The stored intervals have no source. |
| Riek et al. (2006) | 5–8 | Betas .13, .19, .26, .24 | The same values, from one regression on the pooled correlation matrix. | No: partial coefficients (already marked as not core). |
| Aberson (2019) | 9–10 | r = .33 and .40 with CIs, labeled realistic and symbolic threat → attitudes | **No threat–attitude correlation is printed.** The paper pools standardized indirect effects of contact on prejudice through threat (−.044 and −.068). The stored values appear nowhere in it. | No. |
| Cowling et al. (2019) | 11 | One "composite" r = .52 [.48, .56] | No composite. Symbolic threat z = 0.98 [0.77, 1.18] (r = .76) and realistic threat z = 1.11 [0.61, 1.61] (r = .82), each k = 3, N = 636, for refugees and asylum seekers. The value .52 is not printed for any threat variable. | The two printed estimates are, but they share the same three samples. |
| Knez (2020) | 12–13 | r = .49 [.43, .55]; Z = .54 [.46, .62] | Z = .54 with 95% CI [.53, .56], k = 237 effects, N = 480,709, pooled over four threat types. The stored intervals are not in the thesis. | The estimate is. The printed interval treats 237 effects from 93 studies as independent, so its SE (about .008) is too small. |
| Van Assche et al. (2023) | 14 | beta = .31, no CI | beta = −.34 [−.37, −.30], k = 190: threat net of contact and their interaction. No .31 is printed. | No: a partial coefficient. |
| Weber et al. (2025) | 15 | "composite" r = .47 [.41, .53] | **No correlation and no threat measure.** The paper pools standardized marginal means from 118 survey experiments on migrant attributes. The stored values appear nowhere in it. | No. |

The checkers refuted three proposals: one about a note, one about a label (whether row 14 needs a `_beta` suffix) and one about row 14's core-relation flag, and split on whether the N that Van Assche et al. print (163,658, summed over dependent effects) belongs in a column for an effective N.

## What this means

- **Do not use `itt_meta.csv` for analysis.** Only six of its fifteen rows hold a pooled threat–attitude correlation that matches its source (Riek rows 1–4, and the Knez estimate, which is stored twice, as r and as z), and none of them has a correct interval.
- **Any result computed from this table should be recomputed from the study-level files.** The original analysis used this table. The study-level files (`inst/extdata/itt-samples.csv`, `itt-reviews.csv`, `itt-membership.csv`; `vignette("itt")`) were double-coded and audited, and they cover realistic and symbolic threat from Riek et al. (2006), Cowling et al. (2019) and Knez (2020).
- **`ch_meta.csv` (intergroup contact) has the same origin.** The maintainer retired it on 2026-12-11 without an audit. Do not use it either.

## Options for the maintainer

1. **Retire the table** (recommended; chosen by the maintainer on 2026-12-11): keep the file and this audit for provenance, and say in `data-raw/README.md` that it must not be used. This is already nearly the case, since the file is not installed.
2. **Correct the table** from the audit: blank the intervals that have no source, fix the shift, add k and N, split the Cowling row in two, and remove the Aberson and Weber rows. This gives a small valid table (Riek, Cowling, Knez), which the study-level files already cover better.
3. **Leave it as it is**, with the warning.

## Limits

- The audit covers the 15 stored rows. It did not search the other integrated threat papers on file for estimates the table omits.
- How the unsourced values entered the table was not investigated; the audit only establishes that the cited PDFs do not contain them.
- The PDFs on file were read. For Knez (2020) that is the thesis.
