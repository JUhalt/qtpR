# TPB data corrections (issue #8, 2026-12-10)

**Status, 2026-12-11:** all six groups were accepted and applied to `inst/extdata/tpb.csv`. The README and the regression fixture were regenerated in the same change. Tests that reproduce the archived analysis or the `qtp_check()` specification now read a copy of the data before correction (`tests/testthat/fixtures/tpb-original.csv`). The rest of this page is the review as it was put up for decision.

Every flagged row of `inst/extdata/tpb.csv` was checked against its source PDF, with the printed tables read from page images. A second, independent pass then re-derived every proposed value from the PDFs, and two more reviewers tried to refute each disagreement. That pass removed five proposals and added one group. A third review checked the result. In all there are 113 proposed cell changes to 85 rows, in six groups. Each is in [`data-raw/tpb-corrections.csv`](../data-raw/tpb-corrections.csv), with the old value, the new value, the reason, and the table, page and printed numbers it rests on.

**How to decide.** Fill the `decision` column of the CSV with `accept` or `reject`, or reply with "accept all" or "accept all except group B, …". All changes to one data row must get the same decision. Then `Rscript tools/apply-tpb-corrections.R apply` applies the accepted rows:
- It first checks that each cell still holds the old value.
- It applies the relabels first.
- A corrected anchor row also updates the commitment (`delta`, `delta_se`) of every row it anchors.

`Rscript tools/apply-tpb-corrections.R preview C` shows the effect of one group and writes nothing.

Applying changes the TPB numbers. So the same change also regenerates the README numbers and figures and the regression fixture, and updates the hard-coded TPB values in `tests/testthat/test-check.R` and its snapshot.

| Group | Rows | Problem | Proposed fix | Recommendation |
|---|---|---|---|---|
| **A.** McEachan et al. (2011) | 22 | Page 13 of Table 2 was never transcribed, and its 22 slots hold the next 22 entries. So every Int→Beh, PBC→Beh and Att→Beh row, and four SN→Beh rows, carry another relation's values. | Use this relation's printed r<sub>c</sub>, with the SE from its printed CI. | Accept: a transcription error. |
| **A2.** McEachan et al. (2011) | 26 | The estimate is r<sub>c</sub> (corrected for sampling error only), but the printed CI is for mean ρ (also corrected for unreliability). That is why 16 rows lay outside their own CI. | Use SE × r<sub>c</sub>/ρ, which puts the SE on the scale of the estimate. The group A rows include this rescaling. | Accept: small, and it makes the SEs consistent. |
| **B.** Hausenblas et al. (1997) | 7 | The estimates were converted from Hedges' *g* to r, but the SE came from the CI on the *g* scale. | Convert both printed CI bounds with r = g/√(g² + 4), the conversion the stored estimates already use, and take the SE from the result. (The paper prints no formula, and two of its printed r values do not follow this one.) It carries into the commitments of the 112 rows this paper anchors; 110 are later, and two Godin & Kok (1996) rows predate it. | Accept. |
| **C.** Kim & Hunter (1993a, b) | 3 | The founders (.79 for Att→Beh, .87 for Att→Int) and one scored row (.82, Int→Beh, scored against Sheppard et al., 1988) are correlations corrected for attenuation. Every other row is an observed correlation. A corrected founder overpredicts by construction. | Use the observed r that each paper prints (.473, .65, .46), with its SE. It carries into the commitments of the 81 rows these founders anchor (80 later; Van den Putte 1993 has the same year). | Accept. The alternative is to keep the corrected values and flag them in a new column. |
| **D.** Trafimow et al. (2002); Sandberg & Conner (2008) | 22 | The printed "95% CI" is r ± 1.96 × the between-study SD, not a CI of the mean. That is why one SE implied N ≈ 7. The printed r matches `tpb.csv`, and k and N match the original analysis table. χ² comes from the paper. | Use SE = (1 − r²)√(χ²/(N k)) from the printed χ², N and k, the SE of the mean in their method. It carries into 2 later rows (3 if E is rejected). | Accept. For Trafimow's intention rows, the printed intervals imply N ≈ 1,950 rather than the footnote's 1,810, which would make those SEs 3–5% smaller. |
| **E.** Schlaegel & Koenig (2013) | 5 | In this paper PD is perceived *desirability*, while Trafimow et al. (2002) uses PD for perceived *difficulty*. Through the shared label `PD_to_Int`, row 349 (desirability → intention) is scored against Trafimow's commitment. | Relabel row 349 `PDes_to_Int` and make it its own founder, as its sibling rows `PF_to_Int` and `PA_to_Int` are. Relabel the paper's four other PD rows (`Att_to_PD`, `SN_to_PD`, `ESE_to_PD`, `PBC_to_PD`, already founders) the same way, so that one label does not stand for two constructs. | Accept: a label collision. |

**Effect on the TPB summary** (`commitment = "provided"`):

| | Scored rows | Mean CRPS | 95% coverage | Mean z | Mean z² | Skill CRPS | Skill log | Signed TQ (scaled) |
|---|---|---|---|---|---|---|---|---|
| Current | 341 | .136 | .903 | −.377 | 1.248 | −.051 | −.423 | 20.11 |
| A only | 341 | .135 | .900 | −.394 | 1.257 | −.054 | −.452 | 18.90 |
| A2 only | 341 | .136 | .900 | −.378 | 1.254 | −.051 | −.425 | 20.11 |
| B only | 341 | .136 | .894 | −.371 | 1.281 | −.051 | −.429 | 20.11 |
| C only | 341 | .098 | .974 | −.212 | 0.793 | −.020 | −.204 | 24.91 |
| D only | 341 | .135 | .900 | −.382 | 1.267 | −.052 | −.433 | 20.24 |
| E only | 340 | .136 | .903 | −.378 | 1.251 | −.051 | −.424 | 19.98 |
| All accepted | 340 | .097 | .971 | −.229 | 0.892 | −.024 | −.257 | 23.93 |

Group C drives most of the change, because commitments on the observed scale forecast the later observed correlations far better. With everything accepted, the commitments are about calibrated (mean z² ≈ 0.9), but they still do not beat the running meta-analysis, so the README's main point stands.

**Checked and left unchanged:**
- **Downs & Hausenblas (2005), rows 1–5.** The first pass proposed converting their CIs too, but the paper computes its variances on the r scale: its printed CI is 1.96 × SD/√k from an r-scale SD, printed next to the d-scale effect. The stored SEs are therefore already right, and the proposal was withdrawn. Only the seven Hausenblas et al. (1997) rows have the scale problem.
- **Topa & Moriano (2010).** All ten rows match the paper.
  - The negative PBC correlations are printed as negative, and the paper describes no reverse scoring. Flipping the sign would be a substantive recoding, not a correction, so it is not proposed.
  - The SE of .005 is genuine: fixed-effect intervals with N ≈ 21,000–32,000.
- **Columns not in `tpb.csv`.** These are recorded in the CSV notes only:
  - Hausenblas SN→Int has k 23, not 19.
  - Kim & Hunter (1993a) has N 90,808, not 90,908.
  - McEachan's safe-sex k and N differ by relation.
- **Printing oddities that do not change a value:**
  - Hausenblas prints r .47 and .43 where its own g converts to .4785 and .4364.
  - Trafimow's attitude–intention upper bound of 1.07 is not centered on .53.
  - Sandberg's Att–AR and SN–AR print the same interval.
- **Not proposed, for a later decision:**
  - Descriptive norms appear under two labels (`DescriptiveNorm_*` and `DescNorm_*`), which splits one relation in two. *Later, 2026-12-11:* these two spellings were merged (`data-raw/tpb-corrections-3.csv`); a third label, `DN_*`, remains.
  - Trafimow (2002) and Sandberg & Conner (2008) report relations that `tpb.csv` does not carry.
- **`itt_meta.csv`.** Its CI shift and its Riek CIs no longer matter, because the file moved to `data-raw/` (D8).
