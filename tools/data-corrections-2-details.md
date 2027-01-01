# TPB data corrections, round 2: details by group (2026-12-11)

This page holds the full reasoning for each group of [the round-2 proposal](data-corrections-2.md). Each section was drafted from the verified re-extraction, checked twice (once by code against `tpb.csv`, once against the evidence), and revised. The maintainer accepted every group on 2026-12-11, and the changes have been applied; the decisions are on the proposal page. The text below is the proposal as it was decided, so "current" in it means the data before this round.

Script and file names such as `build.py`, `groups.json` or `with-status.json` refer to the working files of the re-extraction, which are kept outside the repository. Every verified proposal, including those that change no cell of `tpb.csv`, is in [`data-raw/tpb-reextraction-2026-12-11.csv`](../data-raw/tpb-reextraction-2026-12-11.csv).

## Group A. Van den Putte (1993): figure rounding of a table value

### A: Problem

Three Van den Putte (1993) rows store the two-decimal values shown in Figure 2 (printed p. 17, PDF p. 9): .53 for BB_to_Att (row 468), .53 for NB_to_SN (row 469) and .42 for SN_to_Int (row 471). Table 3 (printed p. 18, PDF p. 10), the paper's results table, prints the same means to three decimals: .527, .534 and .423. Every Figure 2 value is a rounding of a Table 3 mean (.527/.534/.600/.423/.620, R .676, w .539/.212). The p. 17 text says Table 3 contains the same results as Figure 2, plus, for each statistic, the number of groups and respondents, the s.d., the population variance and Q. So this is one statistic at two precisions, not two statistics. Figure 2 prints no k or N, so the stored k and N of all three rows (40/7295, 37/7191, 57/9401) already come from Table 3.

What the paper prints about the statistic. The method section (printed p. 16, PDF p. 9) says that all coefficients were transformed to Fisher's z and that the average weighted correlations were then calculated by Hedges & Olkin (1985, p. 231, eq. 12). It states n - 3 weights only for the moderator ANOVA (H&O p. 241). It describes no correction of the means for unreliability or range restriction. The only correction it applies in its own analysis is for sampling error, in the between-study variance (printed p. 11, PDF p. 6). The 'correction for measurement error' on PDF p. 4 refers to earlier studies.

What is inferred: that the eq. 12 average uses n - 3 weights, and that the Table 3 means are back-transformed to r rather than left as mean z. Three things support the r scale. The abstract (PDF p. 3) and the text on printed pp. 17-18 call these means average correlations, ranging from .42 to .62. Figure 2 labels them r. And the s.d. and population variance columns fit the r scale better than the z scale in all five Van den Putte rows. The test takes s.d.^2 minus the expected sampling variance, with n = N/k, and compares it with the printed population variance. On the r scale, with sampling variance (1 - r^2)^2/(n - 1), the result falls 0.0005 to 0.0020 below the printed value. On the z scale, with sampling variance 1/(n - 3), it falls 0.0033 to 0.0053 below. data-raw/tpb-ib/derivations.md makes the same r-scale check for the .620 row.

The convention applied in this round: the estimate is a pooled correlation on the r scale that is NOT corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not. On the reading above, both the stored and the proposed values meet the convention, under either option.

Table 3 prints no CI, SE or credibility interval, so the SE comes from the N rule, (1 - r^2)/sqrt(N - 3). The stored SEs are exactly that rule applied to the rounded estimates (checked to 1e-17). All three rows are founders: row 468 supplies the commitment of 2 later rows, row 469 of 2 and row 471 of 53, all after 1993.

The proposals are contested 1-1. One reviewer refuted each of them. The reason given was that the paper itself prints .53/.42 (.42 twice, in the figure and the text), so the stored value is a defensible reading, not an error. That reviewer also noted that rows 470 (.6) and 472 (.62) were coded consistently with Figure 2. The other reviewer upheld each proposal, because Table 3 is the primary, more precise source and because derivations.md already takes this paper's inputs from Table 3. Both reviewers confirmed every number.

### A: Proposed fix

There are two options. Option 1 (keep) changes nothing and records that rows 468, 469 and 471 hold Figure 2 roundings of the Table 3 means. Option 2 (Table 3, the proposed cells above) makes 6 cell changes. The estimates become 0.527, 0.534 and 0.423, as printed. The SEs become 0.008458, 0.008432 and 0.008470, from the N rule recomputed with the new estimates. k and N do not change. Under Option 2, every stored input of the three rows comes from one Table 3 row: the estimate, k, N, and the N-rule SE built from them.

The apply script (tools/apply-tpb-corrections.R) carries each new estimate and SE into the founder's own delta and delta_se and into the anchored rows (2 + 2 + 53). All 57 anchored rows hold the old values to within 1e-9, so the carry-over reaches every one of them.

Shift in SE units, against the founder's N-rule SE: row 468, -0.003 = -0.356 SE; row 469, +0.004 = +0.472 SE; row 471, +0.003 = +0.353 SE. Against the predictive SD of the scored later rows, which is dominated by tau, the shifts are much smaller. The figures that follow are for group A applied alone to the current tpb.csv. For SN_to_Int the predictive SD has a median of 0.146 (range 0.142 to 0.198), so the commitment moves by about 0.02 SD. The z of each of the 47 scored rows changes by -0.015 to -0.021, and no 95% coverage changes. BB_to_Att and NB_to_SN each have one scored later row, from Albarracin 2001. The Armitage & Conner 2001 rows have no SE and are not scored. In each of those two relations, tau is set by that single row, so z stays at +1 or -1, and only the predictive SD changes slightly.

### A: Recommendation

Accept Option 2 for all three rows together, as a precision upgrade rather than an error correction. This is a weak preference, and Option 1 is fully defensible. All six cells should get the same decision. Splitting by row, for example changing only row 471 (the founder of 53 rows), would leave one source on two conventions. The effect on the TPB summary is negligible either way.

There are two reasons for Option 2. First, every stored input of each row then comes from the same Table 3 row. Second, it matches the Table 3 precision adopted for Albarracin et al. (2001) in group B, if group B is accepted.

If the maintainer wants a written rule, limit it to the 417 rows checked in this round: when a paper prints the same statistic at more than one precision, store the value from its results table, at the precision printed there. The other 102 rows of tpb.csv are outside this re-extraction and have not been audited against that rule: McEachan 2011 48, Sandberg & Conner 2008 15, Topa & Moriano 2010 10, Hausenblas 1997 7, Trafimow 2002 7, Downs & Hausenblas 2005 5, Schlaegel 2013 5, Kim & Hunter 1993b 2, Sheeran 2002 2, Kim & Hunter 1993a 1. So adopting the rule would not by itself put the whole dataset on one rule.

Record the reviewers' 1-1 split in the corrections CSV, with the skeptic's two points. First, the paper's own figure prints .53/.42, and its text prints .42 as well. Second, rows 470 and 472 match Figure 2 too.

### A: Warrant

(1) One source per row. Figure 2 prints no k or N, so rows 468, 469 and 471 already take k and N from Table 3, and their N-rule SEs use that N. Under Option 1 the estimate is the only stored input not taken from Table 3. Option 2 takes all of them from the same Table 3 row. This argument is specific to this paper and does not depend on group B.

(2) Group B is only partly analogous. In group B, Albarracin et al. (2001) rows 13-19 move from the abstract's two-decimal roundings (.45, .58, .39, .56, .46, .45, .25) to Table 3's four-decimal means (.4455, .5763, .3891, .5638, .4579, .4479, .2450). Both reviewers confirmed those changes, but not on precision alone. The same Table 3 cells also supply the CI, k and N that correct a real error: the stored SE was built from the whole-review N of 22,594. Group B's reason ties each estimate to the cell that also gives the CI used for the SE. One of those reviewers called the stored .45 not substantively wrong, and accepted the change because the CI, k and N now come from the same cell. So the unanimous vote there does not carry over to group A. Here precision is the only question, and on that question the reviewers split 1-1. What does carry over is consistency across sources. If group B is accepted, Option 1 leaves Van den Putte at two decimals while Albarracin is at four. The two sets also meet in the data: Albarracin rows 15 (SN_to_Int), 16 (BB_to_Att) and 17 (NB_to_SN) are scored against the commitments of rows 471, 468 and 469.

(3) data-raw/tpb-ib/derivations.md, section VanDenPutte1993, takes its inputs for this paper from Table 3 (PDF p. 10 = book p. 18): mean r .620, 58 groups, N 9,740, s.d. .214. This shows a choice of source, not an earlier precision decision, because .620 and .62 coincide.

(4) Both options keep the paper internally consistent. Rows 470 (.6) and 472 (.62) match both Figure 2 (.60, .62) and Table 3 (.600, .620). Under Option 1, all five Van den Putte rows equal Figure 2. Under Option 2, all five equal Table 3. The refuting reviewer made this point in support of Option 1. So the only inconsistency Option 1 leaves is across sources (point 2), not within this paper.

(5) The refuting reviewer is right that .53/.42 are not misreadings. That is why this is framed as a precision upgrade and the preference is weak. That reviewer confirmed all the numbers, and their best_proposal gives the same values if the upgrade is adopted.

(6) The SE rule (V6) does not change. No CI or SE is printed, so the N rule applies under both options and is recomputed from the value actually stored.

### A: Effect on other rows and on the summary

Carry-over through tools/apply-tpb-corrections.R (current version, commit a163a8c): each estimate and se change updates delta and delta_se in the founder row itself and in every row with the same relation, anchor_source 'Van den Putte (1993)' and the old value. That is 2 later BB_to_Att rows (Albarracin 2001 row 16, Armitage & Conner 2001 row 30), 2 later NB_to_SN rows (Albarracin 2001 row 17, Armitage & Conner 2001 row 31) and 53 later SN_to_Int rows. None of the anchored rows is from 1993 or earlier. All anchored delta/delta_se cells equal the old founder values to within 1e-9, so all 57 are reached.

Preview of group A applied alone to the current tpb.csv (after #8, commitment = 'provided'): scored rows stay at 340, mean CRPS at .097, 95% coverage at .971, skill CRPS at -.024 and skill log at -.257. Mean z moves from -.229 to -.232, mean z^2 from .892 to .893, and signed TQ (scaled) from 23.925 to 23.922. The counts of 53 anchored and 47 scored SN_to_Int rows, the per-row z changes and the coverage result are also for group A alone.

Interaction with other groups. The drafts as they stand now change the estimate or se of further rows that take their commitment from the group A founders. None of them touches delta, delta_se, anchor_source or anchor_year, so the apply script has no conflict, but the scored set and the per-row figures change when they are combined.
- Anchored on row 468: row 16 (group B: estimate .56 to .5638, se).
- Anchored on row 469: row 17 (group B: estimate .46 to .4579, se).
- Anchored on row 471:
  - row 15 (group B: estimate .39 to .3891, se);
  - rows 429 and 504 (group B: se);
  - rows 55, 137 and 439 (group F: estimate, se);
  - row 111 (group H: estimate, se);
  - row 250 (group E: estimate, se);
  - row 368 (group I: se, under both of group I's options);
  - row 257 (group D: estimate .36 to .327477; group D's draft blanks its se, which would remove it from scoring);
  - group K's recommended option removes Guo 2016 and Zhuang 2021, including the scored SN_to_Int rows 104 and 518;
  - group K's remove-all-six option also removes Rich 2015 row 283 (se NA, not scored).
With group D's blank SE and group K's recommended option, the SN_to_Int rows anchored on row 471 would fall from 53 to 51, and the scored ones from 47 to 44.

With groups A and B both accepted, row 15 is .3891 against .423, row 16 is .5638 against .527 and row 17 is .4579 against .534.

As in #8, applying any accepted round means regenerating the README numbers and figures and the regression fixture, and updating the hard-coded TPB values in the tests. Group A alone moves those by at most 0.003 in the third decimal.

### A: Alternatives

Option 1: keep .53/.53/.42 and the current SEs. This is defensible. The paper prints these roundings itself, twice for .42 (figure and text). Option 1 also keeps the paper on a single convention, because rows 470 (.6) and 472 (.62) match Figure 2 as well as Table 3, so all five rows would equal Figure 2 (the refuting reviewer's point). The cost is across sources only. If group B is accepted, Van den Putte stays at two decimals while Albarracin moves to four, and the estimate stays the only stored input of rows 468, 469 and 471 not taken from Table 3.

Option 2b: change only row 471 (the founder of 53 rows). Not recommended, because it mixes conventions within one source, and the summary effect of all three rows is negligible anyway.

Option 2c: change the estimates but keep the stored SEs. Not recommended. The stored SE is the N rule applied to the rounded value, so V6 should be recomputed from the value actually stored, as done here.

A different SE basis is not proposed: s.d./sqrt(k) on the r scale, a heterogeneity-aware SE like the one derivations.md uses on the z scale (for example .190/sqrt(57) = 0.0252 for row 471). V6 takes the N rule when no CI or SE is printed. Against that SE the 0.003 shift would be about 0.12 SE.

### A: Not proposed

Row 470 (Att_to_Int, .6, k 88, N 12377) and row 472 (Int_to_Beh, .62, k 58, N 9740) have no proposal. Both match Table 3 (.600, .620) and Figure 2 (.60, .62) exactly, and their SEs follow the N rule correctly. They are not founders: row 470 is anchored on Kim & Hunter (1993b) and row 472 on Sheppard et al. (1988). Van den Putte has five rows in tpb.csv in all.

Relations the paper reports that tpb.csv does not carry are not proposed:
- the Multiple R of intention on attitude and norm, .676 (70 groups, N 13001; R = .68 in Figure 2);
- the regression weights for attitude-intention, w .539 (54 groups, N 9400), and norm-intention, w .212 (35 groups, N 5301). These are regression weights, not correlations.

Also not proposed: the Table 4 subgroup means (printed p. 19, PDF p. 10, k in brackets, no N), the Tables 5-7 moderator splits, and a heterogeneity-aware SE in place of the N rule (see alternatives). No general precision rule is proposed for the 102 rows outside this re-extraction.

### A: Open questions

- For the 417 rows covered by this re-extraction, will the maintainer adopt the rule that when a paper prints the same statistic at more than one precision, the value from its results table is stored at the precision printed there? It would decide group A. For group B's Albarracin estimates it is only an added reason, since those also follow from the CI, k and N taken from the same cells. The 102 rows outside this re-extraction (McEachan 2011, Sandberg & Conner 2008, Topa & Moriano 2010, Hausenblas 1997, Trafimow 2002, Downs & Hausenblas 2005, Schlaegel 2013, Kim & Hunter 1993a/b, Sheeran 2002) have not been checked against it. Should a later pass check them, or should the rule be recorded as applying only to rows checked from this round on?
- If Option 1 (keep) is chosen, should the corrections CSV or the data documentation record that rows 468, 469 and 471 are Figure 2 roundings of the Table 3 means .527, .534 and .423?
- The interaction counts in downstream use the other group drafts as they stood during this revision (in particular group D's blank SE for row 257 and group K's removal options). If those drafts change, the combined count of scored SN_to_Int rows anchored on row 471 (44 under those choices) should be recomputed. Group A's own cells do not depend on them.

## Group B. SE taken from N although a 95% CI of the mean is printed

### B: Problem

Four papers print a 95% CI of the mean for 19 pooled correlations, but tpb.csv stores an SE computed with the V6 fallback, (1 - r^2)/sqrt(N - 3). V6 uses the CI first. The CIs are in Table 3 for Albarracin and Zaremohzzabieh, in the trim-and-fill passage (p. 644) for Conner, and in the Results text and the supplementary forest plots for Starfelt Sutton & White.
- **Albarracin et al. (2001), rows 13-19, SE.** The N in the formula is 22,594, the total of the whole review (96 data sets), not the cell N (6,628-16,421).
- **Albarracin, estimate (a separate matter).** The stored estimates are the two-decimal values printed in the abstract and Results text. Table 3 prints the same pooled r to four decimals, in the cell that supplies the CI, k and N. Changing this is a precision change, not a V6 matter.
- **Size of the SE error.** The stored SEs are too small by a factor of 1.18-1.86 for Albarracin (fixed-effects CIs). For the other three papers, whose CIs are random-effects CIs, the factor is 3.8 for Conner, 2.1-3.9 for Starfelt Sutton & White and 3.3-6.8 for Zaremohzzabieh.

### B: Proposed fix

Set se = (CI_upper - CI_lower)/3.92 from the printed 95% CI of the mean, rounded to 6 decimals (19 cells). For Albarracin et al. (2001) rows 13-19, also replace the stored two-decimal estimate with the four-decimal Table 3 r from the same cell as the CI (7 cells, a precision change; its basis is in the recommendation).

In all, 26 cell changes to 19 rows:
- Albarracin: 7 estimates and 7 SEs.
- Conner row 68: 1 SE.
- Starfelt Sutton rows 428-432: 5 SEs.
- Zaremohzzabieh rows 503-508: 6 SEs.

None of the 19 rows is a founder, so nothing carries into other commitments.

### B: Recommendation

Accept all 26 changes. They rest on two different bases.
- **19 SE cells.** Each applies the existing V6 rule to a 95% CI of the mean that the paper prints. Each was confirmed 2-0 on page images.
- **7 Albarracin estimate cells (rows 13-19).** These only add precision: .45 becomes .4455, and so on, with changes of -0.0050 to +0.0038. V6 does not cover them, and #8 has no precedent: all 24 estimate changes in data-raw/tpb-corrections.csv changed the value, and none changed only its precision. The basis is that Table 3 prints the four-decimal r in the same cell that supplies this row's CI, k and N. The estimate and its SE then come from one printed cell, not from the abstract and the table. Both skeptics confirmed each value 2-0. If the maintainer prefers to keep the roundings (alternative 4), the 7 estimate cells must be dropped from the CSV before the decision, because these rows' SE cells are in this group and one row cannot get split decisions.
- **Conner row 68.** Accept, despite the reconciler's caveat (see alternative 1). The inconsistency inside the unit comes from what the paper prints, not from the correction.
- **Zaremohzzabieh row 504.** Accept the printed CI (confidence medium). Either r or one CI bound is misprinted, but every reading puts the SE between 0.104 and 0.129, against the stored 0.0165.

### B: Warrant

**Convention.** The estimate must be a pooled correlation on the r scale that is NOT corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not. All 19 rows meet it:
- **Albarracin et al. (2001):** Hedges and Olkin fixed effects. Fisher z is weighted by N - 3 and the means are converted back to r (p. 146, PDF p. 5). No correction for unreliability is described. The CIs are symmetric on the z scale about the four-decimal r.
- **Conner et al. (2015):** random-effects meta-analysis in CMA, effect sizes weighted by sample size (p. 644, PDF p. 3). No correction for unreliability is described. The CI is z-symmetric about .557.
- **Starfelt Sutton & White (2016):** CMA v3 random effects (pp. 10-11). The limitations (p. 21) say the summary effects were corrected for sampling error and that measurement error was not accounted for.
- **Zaremohzzabieh et al. (2019):** CMA v3 random effects, "zero-order correlations corrected for sampling error" (section 4.1, p. 267). No correction for unreliability is described. The same paragraph says the CI "was made around the true score correlation." That reads as loose wording: a DerSimonian-Laird pool of the uncorrected study correlations in Table 2 reproduces the PBC-SN row (r .4118, CI .0852-.6585, Q 94.6091, I2 96.83).

**The SE rule.** V6, as in #8: SE = (CI_upper - CI_lower)/3.92 if a 95% CI of the mean is printed. Otherwise the printed SE if 0 < SE < 1, otherwise (1 - r^2)/sqrt(N - 3). Every printed interval here is a CI of the mean, not a credibility-type interval:
- Each is labeled a 95% confidence interval.
- The Starfelt Sutton CIs agree with the printed Z values.
- Conner's CI width/3.92 equals SD/sqrt(k) = .133/4.
- Albarracin's CI-based SEs are 0.3-0.8% above (1 - r^2)/sqrt(N_cell - 3) in six rows, and 3.4% above in row 18.
- The DerSimonian-Laird pool above reproduces Zaremohzzabieh's PBC-SN CI exactly.

**The estimate basis (Albarracin only).** This is not V6, and #8 has no precedent for it. The four-decimal Table 3 r is printed in the cell that supplies the row's CI, k and N. The stored two-decimal values (in the abstract and Results text) are its roundings, so the change is -0.0050 to +0.0038.

**How the stored SEs arose.** Computed in build-B.R and fix-B.R: each stored SE equals the N fallback exactly with the stored N. For Albarracin that N is 22,594 in all seven rows.

**Review record.** The re-extraction verified 40 proposals for these rows: 28 Albarracin (7 of them the estimate values), 1 Conner, 5 Starfelt Sutton and 6 Zaremohzzabieh. All 40 were confirmed 2-0; none was contested or refuted. The k and N proposals are confirmed too, but they do not touch tpb.csv (see notes).

**No rescaling needed.** Group A2 of #8 does not apply, because no estimate here is r_c with a CI for rho. Group D does not apply, because no interval is r +/- 1.96 SD.

### B: Effect on other rows and on the summary

**Founders and carry-over.** No row in the group is a founder (anchor_source differs from source in every row). Counted from the current tpb.csv:
- No row anywhere has anchor_source "Albarracin et al. (2001)", "Starfelt Sutton & White (2016)" or "Zaremohzzabieh et al. (2019)".
- "Conner et al. (2015)" anchors 8 rows (6 of them its own founder rows), none of them PBC_to_Int.

So the apply script carries nothing into other commitments: 0 rows.

**Effect on the TPB summary** (commitment = "provided"). The package's R files were sourced read-only into a separate R session. The cells were applied to an in-memory copy of tpb.csv with the apply script's logic. The cells are unchanged from version 1, so these numbers still hold:

| | Scored | Mean CRPS | 95% coverage | Mean z | Mean z2 | Skill CRPS | Skill log | Signed total |
|---|---|---|---|---|---|---|---|---|
| Current | 340 | .097 | .971 | -.229 | 0.892 | -.024 | -.257 | 23.925 |
| Group B | 340 | .098 | .979 | -.218 | 0.855 | -.024 | -.260 | 23.918 |
| Albarracin only | 340 | .097 | .976 | -.223 | 0.871 | -.024 | -.260 | 23.918 |
| Conner only | 340 | .097 | .971 | -.229 | 0.892 | -.024 | -.257 | 23.925 |
| Starfelt Sutton only | 340 | .097 | .974 | -.225 | 0.879 | -.024 | -.258 | 23.925 |
| Zaremohzzabieh only | 340 | .097 | .971 | -.228 | 0.890 | -.024 | -.256 | 23.925 |

Conner row 68 alone changes nothing at three decimals.

**Needed in the same change when applying:** as in #8, regenerate the README numbers and figures and the regression fixture, and update the hard-coded TPB test values. tools/prepare-data.R rebuilds tpb.csv from the original table and so undoes the corrections; the correction rounds must be rerun after it, in order.

### B: Alternatives

1. **Conner row 68: keep the N-based SE** (0.008818), so that all 11 Conner rows share one SE basis. The reconciler raised this option, and the change has no effect on the headline at three decimals. Against it: V6 puts a printed CI first, and the CI belongs to exactly the stored estimate. The 10 sibling rows print no CI, so the paper causes the inconsistency. The N-based SE understates this random-effects mean's uncertainty by a factor of about 3.8. The CI-based SE is 2.7-3.4 times the siblings' N-based SEs.
2. **Zaremohzzabieh row 504: use a reconstructed bound** instead of the printed CI. If .436 and the lower bound are right, the SE is 0.103603 (upper bound .617). If .436 and the upper bound are right, it is 0.128972 (lower bound .149). If r is the misprint, the printed CI stands (0.113265). One skeptic's calibration against the sibling rows leans toward an error in the upper bound but calls it inconclusive. Using the printed CI avoids inventing a bound.
3. **Albarracin: correct the N but keep the N rule.** Use (1 - r^2)/sqrt(N_cell - 3): 0.008936, 0.005212, 0.006906, 0.005401, 0.006961, 0.006759 and 0.011548 for rows 13-19. The CI-based values are 0.3-0.8% larger in six rows and 3.4% larger in row 18, whose CI implies an N of about 13,100 against the printed 13,991. V6 puts the printed CI first.
4. **Albarracin: keep the two-decimal roundings** (.45, .58, .39, .56, .46, .45, .25) and change only the SEs. The changes are small (-0.0050 to +0.0038), but the estimate then has a different precision from the table cell that gives its CI. Choosing this means dropping the 7 estimate cells from the CSV before the decision, because one row cannot get split decisions.
5. **Reject the group.** The SEs stay 1.2-6.8 times too small, and for Albarracin they rest on a whole-review N.

### B: Not proposed

- **Rows of the same papers that print no CI.** Starfelt Sutton & White rows 433-437 and Conner rows 63-67 and 69-73 keep their N-based SEs, which is the correct V6 fallback. Both papers will therefore carry two SE bases:
  - The five Starfelt Sutton rows here get SEs of 0.023-0.034. That is about 1.4-2.7 times the SEs of their k = 14 siblings (rows 433-437, 0.012-0.017) and 2.1-3.9 times their own stored SEs.
  - Conner row 68 gets 2.7-3.4 times the SEs of its 10 siblings.
  This is noted for weighting, not proposed.
- **Albarracin's fixed-effects CIs.** They ignore heavy heterogeneity (Q 78.65-571.04), so even the CI-based SE understates between-study uncertainty. That is a convention question, not a correction.
- **The r-scale CIs are slightly asymmetric** (back-transformed from z), so width/3.92 is an approximation. It is used as in V6 and #8.
- **Relations the papers print that tpb.csv lacks.** Examples: Albarracin's Past behavior x Future behavior .3392, Attitude x Future behavior .3750, Norm x Future behavior .2524 and PBC x Attitude .4310; Conner's IA-AA .510 (95% CI [.422, .589]) and other intercorrelations.
- **Other printed quantities.** Path betas and MASEM paths, moderator subgroups, and Conner's trim-and-fill value .541 [.470, .605].
- **Recomputation from study-level data.** Zaremohzzabieh's Table 2 data do not reproduce most Table 3 rows (they do for PBC-SN), so they are not used to override Table 3.

### B: Open questions

- Albarracin rows 13-19 estimates: accept the four-decimal Table 3 values (recommended)? This is a precision change without #8 precedent. The alternative is to keep the two-decimal roundings (alternative 4); the 7 estimate cells must then be dropped from the CSV before the decision.
- Conner row 68: accept the CI-based SE (V6, recommended), or keep the N-based SE so that the 11 Conner rows share one basis? The choice has no headline effect at three decimals.
- Zaremohzzabieh row 504: keep the printed CI (SE 0.113265, recommended), or use a reconstructed bound (SE 0.103603 if the upper bound is the misprint, 0.128972 if the lower bound is)?
- Should the corrected k, N and CI bounds also go into the original analysis table that tools/prepare-data.R reads (it is outside the repo)? Or only into the corrections notes, as #8 did?

## Group C. Transcription errors: swapped subgroups and wrong labels

### C: Problem

Two papers were transcribed with values or labels in the wrong place. (1) Ouellette & Wood (1998), Table 2, prints one correlation matrix with two subgroups: daily/weekly stable contexts above the diagonal and annual/biannual unstable contexts below it. For three relations the stored stable row holds the unstable cell and the reverse: PastBeh_to_Beh (rows 261/267: .27/.59 should be .59/.27), PastBeh_to_Int (262/268: .32/.60 should be .60/.32) and Int_to_Beh (266/272: .55/.52 should be .52/.55). Att_to_Int and SN_to_Int (263/269, 264/270) are stored the right way round. The same swap affects the PBC_to_Int pair 265/271, which is drafted in group G together with its sign question. The paper prints no N, CI or SE for these cells, only r and the number of study outcomes, so all six rows have an empty se. (2) Han & Stoel (2017), Table 3: row 117 is labeled PCB_to_Int, a typo for PBC_to_Int. The typo makes it the founder of a one-row lineage of its own, so it is never scored. Row 119 is labeled Att_to_SN but holds the attitude-PBC line (0.27, CI 0.25-0.29, k 20). The paper's only attitude-subjective norm value (0.44) is row 118. As a result, row 119 is scored against the Att_to_SN commitment (.44, z = -1.43) when it belongs to Att_to_PBC (.16). No printed number is missing or mistyped. In Ouellette & Wood (1998), three pairs of values sit in each other's subgroup rows. In Han & Stoel (2017), only the labels are wrong; the estimates and SEs are correct.

### C: Proposed fix

Ouellette & Wood (1998): swap the estimates back in rows 261/267, 262/268 and 266/272 (six estimate cells), so each row holds its own subgroup's printed cell. No SE is proposed because the paper prints no N, CI or SE. Han & Stoel (2017): relabel row 117 as PBC_to_Int. Then set its commitment cells to the PBC_to_Int lineage, copied exactly from tpb.csv: delta 0.436383882787984, delta_se 0.015841, anchor_source Hausenblas et al. (1997), anchor_year 1997. Its anchor_type (historical) and original_metric (r) already match. Relabel row 119 as Att_to_PBC and set delta 0.16 and delta_se 0.0127551020408163 from the Att_to_PBC lineage. Its anchor_source (Rivis & Sheeran (2003)), anchor_year (2003) and anchor_type (historical) already match, because Rivis & Sheeran found both lineages. Estimates and SEs are unchanged in both Han & Stoel rows. In total: 14 cell changes to 8 rows. Founders: row 117 is currently the founder of PCB_to_Int, but no other row takes its commitment from it. No row takes its commitment from row 119 or from any Ouellette & Wood (1998) row. So nothing carries over through the apply script (checked: 0 carried rows).

### C: Recommendation

Accept all eight rows. Each is a transcription error confirmed by both blind coders, the reconciler and both skeptics (2/2 upheld, none contested or refuted). The Ouellette swap changes no number anywhere, but it makes each row match the subgroup label it carries in the original analysis table. The two Han & Stoel relabels fix a typo and a wrong label. Their effect on the summary is small. Mean CRPS falls (.0970 -> .0967), mean z moves toward 0 (-.229 -> -.224), both skill scores rise slightly and signed TQ rises (23.93 -> 24.01). Mean z^2 moves slightly further below 1 (.892 -> .889). 95% coverage falls by one row (.9706 -> .9677; 330 covered of 341 scored instead of 330 of 340), because row 452 crosses |z| = 1.96 when the PBC_to_Int tau shrinks; it stays above the nominal .95.

### C: Warrant

Ouellette & Wood (1998): the Table 2 note (p. 62, PDF p. 9) defines above the diagonal as daily/weekly stable contexts and below as annual/biannual unstable contexts. The text on the same page names the subgroup of each value: past behavior and future behavior, unstable .27 vs. stable .59 (z diff 8.98); past behavior and intention, habit (stable) .60 vs. deliberative (unstable) .32 (z diff 11.77). The intention-future behavior cells (.52, n 8 above; .55, n 5 below) follow from the same diagonal rule. Han & Stoel (2017): Table 3 (p. 97, PDF p. 8) lists six lines in the order of rows 115-120. PBC-intention (21, 0.39, 0.37-0.41) and Attitude-PBC (20, 0.27, 0.25-0.29) match rows 117 and 119 exactly. Attitude-subjective norm (23, 0.44, 0.43-0.46) is row 118. I checked both tables and the p. 62 text in the PDF text layer and on the page images; they agree (the text layer renders the printed r+ as "rC"). Convention: in this data set an estimate is a pooled correlation on the r scale, not corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not. Both papers meet it. Ouellette & Wood: the Table 2 note says the effect sizes are bivariate correlations (r). The Method (Computation of Effect Sizes, p. 60, PDF p. 7) says the rs were converted to Fisher's zs, weighted by the inverse of their variance (N - 3), and the weighted mean zs were converted back to rs for reporting. Han & Stoel: the Method (Meta-analytic strategy, p. 95, PDF p. 6) converts the correlations with Fisher's Zr, weights them by the inverse of the within-study variance and back-transforms the average to r+ (computed in CMA). The Table 3 note defines r+ as the correlation weighted by number of subjects. Neither paper describes a correction for unreliability or range restriction (a search of both text layers found none). So no estimate changes scale. SE rule (V6): Han & Stoel print a 95% CI, so SE = width/3.92 = 0.010204 for rows 117 and 119, as stored. Ouellette prints no CI, no SE in (0, 1) and no N for these cells, so no rule gives an SE and se stays empty, as stored. Relabels that move a row into an existing lineage must also move its commitment. The apply script carries values only for estimate and se changes, so the anchor cells have to be listed explicitly. The new delta and delta_se are copied byte for byte from the lineage. That way a later founder correction, which matches on |delta - old| < 1e-9, also reaches these rows.

### C: Effect on other rows and on the summary

Ouellette part: no effect on any score or summary. The six rows have no SE, so qtp() never scores them (crps NA), and they enter neither the tau estimates nor the running reference forecast. Rows 261/262/267/268 are also anchored on 2019 founders (Geiger et al. 2019, Nardi et al. 2019), so they are retrodictions excluded by the holdout anyway. Because tpb.csv has no subgroup column, the file holds the same set of rows after the swap (checked: identical multiset). Only the pairing of row number to subgroup label in the original analysis table (tpb_meta_processed_v5.csv) changes. No rows are anchored on Ouellette & Wood (1998), so nothing carries over. Han & Stoel part (commitment = "provided"; current -> group C applied): scored rows 340 -> 341, mean CRPS .0970 -> .0967, 95% coverage .9706 -> .9677, mean z -.229 -> -.224, mean z^2 .892 -> .889, skill CRPS -.0238 -> -.0237, skill log -.2570 -> -.2568, signed TQ (scaled) 23.93 -> 24.01. Row 117 is now scored in PBC_to_Int (0.39 vs. .436, z = -0.13, covered). Before, it was an unscored founder. Row 119 moves from Att_to_SN (0.27 vs. .44, z = -1.43) to Att_to_PBC (0.27 vs. .16, z = +0.20); it is covered both before and after. Relation tau changes as follows: PBC_to_Int .248 -> .243, Att_to_SN .084 -> .075, Att_to_PBC .410 -> .388, and the PCB_to_Int relation disappears. Coverage: the covered count stays 330 while the scored count rises to 341. Row 117 enters covered, and row 452 (TopaMoriano2010, PBC_to_Int, estimate -0.24 vs. .436) moves from z = -1.930 (covered) to z = -1.966 (not covered) because the PBC_to_Int tau shrinks; no other row changes coverage status. Relations too small to estimate their own tau use the median over the other relations as a fallback, and that median moves too. So 177 rows' CRPS changes slightly: mostly PBC_to_Int (46), Att_to_SN (14) and Att_to_PBC (14), plus one row in each of many small relations. Row-by-row effect: row 117 alone gives signed TQ 24.00 and the whole coverage change; row 119 alone gives 23.93 with mean z -.224. Group C as a whole equals the Han & Stoel part. No other round-2 group touches the founders these rows leave or join: Hausenblas et al. (1997) row 9 (PBC_to_Int, joined by row 117) and Rivis & Sheeran (2003) rows 308 (Att_to_SN, left by row 119) and 309 (Att_to_PBC, joined by row 119). Checked with founders.py: no other draft CSV touches rows 9, 306, 308 or 309 or any row of this group, and groups.json lists none of rows 9, 306, 308 or 309. So there is no cross-group interaction. As with #8, applying the group means regenerating the README numbers and figures and the regression fixture, and updating the hard-coded TPB counts in tests (the scored-row count goes 340 -> 341).

### C: Alternatives

(a) Ouellette: leave tpb.csv as it is, because the swap is invisible in the file's contents and changes no number. Fix the subgroup labels in the upstream analysis table instead (swap the domain_or_subgroup labels of 261/267, 262/268, 266/272, plus 265/271 in G), as the reconciler noted. That works only if the upstream table is maintained; tools/prepare-data.R rebuilds tpb.csv from it row by row, so either fix keeps the two aligned only if made consistently. (b) Ouellette: drop or flag the six rows as unscoreable (no N, CI or SE). Not proposed: it is a scope decision, not a transcription fix, and they are already unscored. (c) Han & Stoel row 117: relabel without changing the anchor cells. Rejected: the row would sit in PBC_to_Int with itself as anchor (delta .39), a second self-founded commitment inside a lineage founded by Hausenblas et al. (1997). (d) Row 119: delete it as a duplicate of Att_to_SN. Rejected: its values are a valid printed estimate for Att_to_PBC, a relation the data already carry.

### C: Not proposed

k changes for rows 266 (5 -> 8) and 272 (8 -> 5), because k is not a tpb.csv column. The is_subgroup flags of rows 115-120 (true -> false), which are metadata outside tpb.csv. Rows 265/271 (PBC_to_Int swap and sign), drafted in group G. Rows 273-275 (vote-count estimates; the CI for 273; N 1,265 for 275), drafted in group K. Han & Stoel derived Ns (13,140, 11,116, 8,455): derived, not printed, and the SE comes from the CI anyway. Han & Stoel's narrow fixed-effect CIs: the convention uses the printed CI, so this is only noted. Sheeran (1999) row 371 (the copied interval bound named in the group title): groups.json lists it under C, but it was not assigned to this draft.

### C: Open questions

- Should Sheeran (1999) row 371, the 'copied interval bound' in the group title and listed under C in groups.json, be drafted into this group or stay elsewhere? Its fix also involves the credibility-interval rule (group D of #8), which may argue for another group.
- Should the Ouellette PBC_to_Int pair 265/271 (group G) be decided consistently with this group? If G is rejected and C accepted, the fourth swapped pair stays swapped. Neither choice changes a score, because those rows have no SE.
- Is it intended that Ouellette & Wood (1998) rows in PastBeh_to_Beh and PastBeh_to_Int take their commitments from 2019 founders, which makes them retrodictions? That was not raised by the re-extraction and is not proposed here.
- One checker point accepted only in part: it lists mean z^2 among the metrics that improve and treats the coverage drop as the exception. Mean z^2 is about 1 when calibrated (the package's own summary says so), so .892 -> .889 moves slightly away from 1, and 95% coverage .9706 -> .9677 moves toward the nominal .95. The recommendation therefore states each direction plainly instead of calling the change an improvement or a loss. The row 452 explanation itself is confirmed (coverage.R, coverage.out).

## Group D. Notani (1998): stored values match nothing printed

### D: Problem

Rows 256-260 (Notani 1998, "Multiple behaviors") hold estimates and SEs that Table 2 (p. 259, PDF p. 13) does not print for those relations. I confirmed Table 2 on the page image.

What Table 2 prints for each relation:
- k.
- M Observed r. The paper does not say how it is weighted.
- M Weighted z. Footnote a: each r was converted to Fisher z and weighted by its inverse variance. The method on p. 257 (PDF p. 11) is Hedges-Olkin with N - 3 weights, a fixed-effect mean.
- A "95% Confidence Interval for Weighted z".

The printed values (observed r / weighted z / interval):
- ATT-BI: .45 / .51 / .26 to .76
- SN-BI: .31 / .34 / .19 to .59
- PBC-BI: .31 / .36 / .11 to .61
- BI-B: .41 / .47 / .17 to .77
- PBC-B: .24 / .25 / -.05 to .55

Stored estimates are .51, .36, .34, .42 and .26:
- Row 256 holds the z itself.
- Row 257 holds the PBC-BI z.
- Row 258 most likely holds tanh(.36) = .345 truncated to .34, because its stored interval .11 to .54 is tanh of the PBC-BI interval .11 to .61. But .34 is also the SN-BI z.
- Row 259 matches nothing.
- Row 260 holds the ATT-SN z (.26), and its stored upper bound .52 = tanh(.58) is also from ATT-SN.

The stored SEs (.0332, .0357, .1097, .0332, .1454) are width/3.92 of the stored intervals:
- Rows 256, 257 and 259: the intervals (.45-.58, .29-.43, .36-.49) are not in the paper.
- Row 260: -.05 to .52 joins PBC-B's lower bound to ATT-SN's back-transformed upper bound.
- Row 258: .11 to .54 is tanh of the printed PBC-BI interval. That interval is itself not a CI of the mean (next paragraph).

The printed intervals are not CIs of the mean. In 9 of the 10 Table 2 relations (k = 19 to 63), each one equals z +/- 1.96/sqrt(k - 3). The number of studies stands in for N, so the half-width depends on k alone. SN-BI's lower bound .19 is probably a misprint for .09. The paper prints no SE and no total N anywhere. The only sample size is the median study n = 136, which it uses for the LISREL models (p. 260, PDF p. 14; Table 5, p. 261, PDF p. 15).

Status of the proposals:
- Estimates (to the observed r): all five contested, each 1-1.
- CI/SE: all five refuted 0-2.
- k: all five confirmed 2-0 (k is not a tpb.csv column).

Convention applied: the estimate is a pooled correlation on the r scale that is not corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not.

### D: Proposed fix

Estimate (option a): set each estimate to tanh of the printed weighted mean Fisher z, to six decimals:
- Row 256: 0.469945 (tanh .51)
- Row 257: 0.327477 (tanh .34)
- Row 258: 0.345214 (tanh .36)
- Row 259: 0.438199 (tanh .47)
- Row 260: 0.244919 (tanh .25)

SE (option none): set se to empty in all five rows. Once the printed interval is set aside as not a CI of the mean, the paper prints no SE in (0, 1) and no N, and the analysis rule (V6) then gives no SE. The rows drop out of scoring, the per-relation tau estimate and the reference-forecast pools, which all require a non-empty se.

All 10 cell changes cover 5 rows and take one decision.

None of the rows is a founder. Computed from tpb.csv: no row has anchor_source "Notani (1998)", in these relations or any other, so nothing carries over.

### D: Recommendation

Accept for all five rows together: estimate = tanh of the weighted z; se = empty.

How the reviewers split. The vote was 1-1 on every estimate proposal. On every row both votes agree that the stored value must change.
- Rows 256-259: the votes differ over which statistic to use (observed r vs tanh of the weighted z): row 256 .45 vs .47, row 257 .31 vs .33, row 258 .31 vs .35, row 259 .41 vs .44. The refuting vote on each of these rows also objects to what the proposal attached to the estimate:
  - Rows 257 and 259: the interval-based se_used.
  - Rows 256 and 258: pairing the r estimate with a z-scale interval centered on the weighted z.
- Row 260: the refuting vote accepts .24 and objects only to the attached interval-based SE. Both readings round to .24.
- No vote accepts the attached SE. The accepting votes refer it to the CI items, and all ten CI votes refuted those.

I propose the refuting votes' statistic (tanh of the weighted z), for the reasons in the warrant.

The empty SE does not rest on the refuted CI proposals. It is what the refutations themselves proposed: 9 of the 10 skeptic votes on the CI items named an empty se as their choice, and the tenth (row 259) offered it as one of two choices. The reconciler had already listed it as the alternative: "none: no valid CI, SE or N printed".

Confidence:
- Medium for the choice between (a) and (b) on rows 256-259.
- High for row 260, where both readings round to .24.
- High that the stored values are wrong.
- High that no valid SE basis is printed.

### D: Warrant

Why the estimate is (a), tanh of the weighted z, and not (b), the observed r:
1. The weighted z is the paper's pooled estimate. The method (p. 257, PDF p. 11) and Table 2 footnote a define the pooling as inverse-variance (N - 3) weighting of Fisher z. The results text uses these values as the correlations, e.g. "A-BI being the largest (r = .51)" (p. 258, PDF p. 12). M Observed r is a descriptive mean with no stated weighting.
2. The observed r is not the same pooling. Across Table 2, observed r minus tanh(z) ranges from +.056 (ATT-SN) to -.089 (ATT-PBC), so it is probably an unweighted mean.
3. (a) meets the convention: it is a back-transformed mean Fisher z of uncorrected correlations. (b) is also uncorrected, but it is not the meta-analytic estimate.
4. Consistency:
   - Group E (Li 2019, Nguyen 2019) back-transforms printed mean z with tanh.
   - data-raw/tpb-ib already codes Notani BI-B as z .47 (r .438), which equals row 259 under (a).
   - The original coder took rows 256 and 258 from the z column.

Why the SE is empty rather than an N-rule SE from k x median n:
1. The V6 rule has three inputs. Notani prints none of them in a usable form: no SE, no total N, and an interval that is not a CI of the mean. Applied faithfully, V6 gives no SE.
2. The reconciler checked and kept an empty se for 22 rows whose sources print no SE, no interval and no per-relation N:
   - Armitage & Conner 2001: 8 rows; k and chi2 only.
   - Godin & Kok 1996: 5 rows.
   - Morren 2021: 9 rows; only a total N across all relations, which the reconciler declined to use.
   These are checked_no_change items, not 2-0 confirmed proposals. Notani differs in one respect: it prints an interval labeled as a 95% CI, which must first be judged not a CI of the mean. Once it is set aside on that ground (z +/- 1.96/sqrt(k - 3) in 9 of 10 relations), Notani is in the same position.
3. A median-n proxy for Notani alone would add a rule that no other tpb.csv row uses. The repo's separate tpb-ib example does use an equal-n proxy for two reviews, flagged as approximate (see alternatives, option 2). Adopting a proxy for every no-N source in tpb.csv would be a method change, and the project's evidence standard asks for literature or our own simulation before that.
4. The proxy also has two biases that pull in opposite directions, and neither can be sized from the paper:
   - the median n is not the mean n;
   - the 63 tests from 36 articles are not independent (footnote 2, p. 257).
5. The cost is small. Five of 340 scored rows leave. In the apply-script preview (rerun after this revision):
   - mean z2 .892 -> .899
   - 95% coverage .971 -> .970
   - mean z -.229 -> -.223
   - skill log -.257 -> -.254
   - signed TQ 23.925 -> 23.607
   - mean CRPS (.097) and skill CRPS (-.024) do not change.
6. Keeping the stored SEs is not an option. Four of them come from intervals that are not in the paper. Row 258's comes from the back-transformed printed interval, which is not a CI of the mean.

### D: Effect on other rows and on the summary

Carry-over: none. Computed from tpb.csv, 0 rows take their commitment from rows 256-260 (same relation, anchor_source "Notani (1998)"), and no row in any relation is anchored on Notani. The apply-script preview reports "commitments of 0 other anchored rows change".

Scoring: the five rows leave the scored set (340 -> 335). They also leave the per-relation tau estimates and the reference-forecast pools. TPB summary, current -> proposed:
- mean CRPS .097 -> .097
- 95% coverage .971 -> .970
- mean z -.229 -> -.223
- mean z2 .892 -> .899
- skill CRPS -.024 -> -.024
- skill log -.257 -> -.254
- signed TQ (scaled) 23.925 -> 23.607

While se is empty, the estimate change alone has no effect on scores.

I reran the preview after the revision with the working-tree apply script, and the numbers are unchanged. That script's uncommitted change only adds --file= handling. tpb.csv has not changed since 06:32 today.

As with any applied round (apply-script header), the same change must also:
- regenerate the README numbers and figures and the regression fixture;
- update any test that prints the scored count.

The CI fields of the original analysis table (not in tpb.csv) would become empty to match.

The apply script does not touch data-raw/tpb-ib or the shipped inst/extdata/tpb-ib-reviews.csv. Their Notani se and tau rest on the interval reading that this review undercuts; see the open questions.

### D: Alternatives

ESTIMATE, per row (stored -> (a) tanh of the weighted z [recommended] | (b) printed M Observed r; (b) - (a) in brackets):
- 256 Att_to_Int: 0.51 -> 0.469945 | 0.45 [-.020]
- 257 SN_to_Int: 0.36 -> 0.327477 | 0.31 [-.017]
- 258 PBC_to_Int: 0.34 -> 0.345214 | 0.31 [-.035]
- 259 Int_to_Beh: 0.42 -> 0.438199 | 0.41 [-.028]
- 260 PBC_to_Beh: 0.26 -> 0.244919 | 0.24 [-.005]

For (b): it is printed, needs no computation, is "observed" in the #8 sense (not attenuation-corrected), and one skeptic per row preferred it. Against (b): its weighting is not stated, it is not the paper's meta-analytic estimate, and it would make tpb.csv disagree with tpb-ib for the same table. If (b) is chosen, the rows still need se empty, because no interval or SE is printed for the observed r.

SE OPTIONS:

1. None [recommended]: se empty and the row is not scored. Headline as in downstream (scored 335).

2. N rule with an approximate N = k x median n: N = 63 x 136 = 8,568 for rows 256-258 and 45 x 136 = 6,120 for rows 259-260; SE = (1 - r^2)/sqrt(N - 3). Flag it as an approximation.
   - With (a): 0.008419, 0.009647, 0.009518, 0.010331, 0.012019.
   - With (b): 0.008617, 0.009767, 0.009767, 0.010637, 0.012049.
   - Preview (a + N rule): 340 scored, coverage .968, mean z -.235, mean z2 .907, skill log -.257, signed TQ 23.906.
   - Preview (b + N rule): 340 scored, coverage .968, mean z -.235, mean z2 .905, skill log -.258, signed TQ 23.853.
   - Per row, se^2 is under 1% of the predictive variance (at most 0.84%, row 259), and se is 2.8 to 9.2% of pred_sd. This is because tau (.08 to .24) and the commitment SD dominate. Example: row 256 has pred_sd .1708 with se .0084 (4.9%).
   - Sensitivity, with the model refitted: halving N raises these rows' pred_sd by 0.7 to 1.3%, and doubling it lowers pred_sd by 1.0 to 2.2%. Most of that comes through the re-estimated per-relation tau, which moves by up to 2.1%, not through se itself. TPB headline for N x 0.5 / 1 / 2:
     - coverage .971 / .968 / .968
     - mean z -.232 / -.235 / -.239
     - mean z2 .900 / .907 / .919
     - skill log -.258 / -.257 / -.257
     - signed TQ 23.906 in all three
     - mean CRPS .097 and skill CRPS -.024 throughout
   - Within-repo precedent: data-raw/tpb-ib already uses an equal-n proxy (mean member N, 219 and 174) to give Ouellette & Wood 1998 and Armitage & Conner 2001 an SE and tau. derivations.md has sensitivity tables, and inst/extdata/tpb-ib/README.md has a caveat. So a proxy has a precedent in the repo, though not in tpb.csv.
   - This is the option if the maintainer wants the rows kept in scoring. The same proxy question then arises for Armitage & Conner 2001, Godin & Kok 1996 and Morren 2021.

3. Variant of option 2: the Hedges-Olkin fixed-effect SE at n = 136 per test, (1 - r^2)/sqrt(k x 133), gives 0.008512, 0.009753, 0.009623, 0.010444, 0.012151. These are within 1.5% of option 2. Not preferred, because V6's N rule is the dataset's rule.

4. Excluded, refuted 0-2 on all five rows: width/3.92 of the printed interval. On the z scale: .127551, .102041, .127551, .153061, .153061. On the r scale with tanh bounds: .098669, .087283, .110859, .122079, .140428. These are about 1/sqrt(k - 3), roughly the SE of one study with N = k.

5. Excluded: the tpb-ib reading of the interval as +/- 1.96 SD of study z, which gives SE_z = SD_z/sqrt(k).
   - z scale: .016070, .012856, .016070, .022817, .022817.
   - r scale: .012521, .011477, .014155, .018436, .021448.
   - Because the interval is z +/- 1.96/sqrt(k - 3), SD_z is about 1/sqrt(k - 3) by construction. So SE_z is about 1/sqrt(k(k - 3)), a function of k only.

6. Excluded: keeping the stored SEs (.0332, .0357, .1097, .0332, .1454). Four come from intervals that are not in the paper. Row 258's comes from the back-transformed printed interval, which is not a CI of the mean.

### D: Not proposed

- k corrections (30/30/36/26/28 -> 63/63/63/45/45): confirmed, but k is not a tpb.csv column. Listed in notes.
- Storing the printed z-scale intervals, or their tanh bounds, as CIs: tpb.csv has no CI column, and the intervals are not CIs of the mean. Record them in a note instead.
- Correcting SN-BI's printed lower bound .19 to .09: a printing oddity in a value that is not used.
- Adding the five Table 2 relations that tpb.csv lacks, left for a later decision. Values are k, observed r, weighted z, interval:
  - ATT-SN: 41, .31, .26, -.06 to .58
  - ATT-PBC: 44, .23, .33, .02 to .64
  - SN-PBC: 44, .12, .13, -.18 to .44
  - ATT-B: 19, .21, .23, -.26 to .72
  - SN-B: 20, .15, .15, -.33 to .63
  Under the recommended SE rule they would be unscored too.
- LISREL path coefficients (Tables 5-6, n = 136) and the Table 3 moderator subgroup means: these are not pooled bivariate correlations.
- Any change to data-raw/tpb-ib or inst/extdata/tpb-ib-reviews.csv: left as an open question.

### D: Open questions

- (As it was when this page was written; changed later on 2026-12-11, see `inst/extdata/tpb-ib/derivations.md`.) tpb-ib codes Notani BI-B as z .47 with se .022817 and tau .126134. Where it lives: data-raw/tpb-ib/derivations.md and data-raw/tpb-ib/scripts/reviews.py; shipped in inst/extdata/tpb-ib-reviews.csv (data row 7, file line 8, review_id Notani1998) and inst/extdata/tpb-ib/README.md; used in the README example and vignettes/procedure.Rmd. Those se and tau values come from reading .17-.77 as +/- 1.96 SD of study z. But the interval equals .47 +/- 1.96/sqrt(42), so SD_z = .153064 is just about 1/sqrt(42) = .154303. SE_z is then about 1/sqrt(45 x 42) = .0230, and tau_z = sqrt(SD_z^2 - 1/133) = .126. Both are functions of k and the median n, not of the spread of study effects. The estimate .47 agrees with option (a) here (r .438199). What should replace se and tau? (i) model = 'fixed' (the paper's N - 3 weighting is fixed effect), with se = 1/sqrt(45 x 133) = .012926 at the median n, flagged approximate as OW98 and AC01 already are, and tau empty so that the review machinery adds tau to a fixed-effect SE. (ii) Keep the current values with a documented caveat. (iii) Another basis. No heterogeneity statistic is printed for BI-B: Table 4's Q values are residuals for the PBC relations only. Under (i), these would need updating, and the shipped example numbers would change: the derivations text, the line in inst/extdata/tpb-ib/README.md that says Notani's interval .17-.77 is read as +/- 1.96 SD, and the vignette's 'two of them are approximate'.
- If the maintainer would rather keep the five rows scored (option 2), should the same k x mean-or-median-n proxy also be applied to the other no-N sources (Armitage & Conner 2001, Godin & Kok 1996, Morren 2021)? tpb-ib's equal-n proxy for OW98 and AC01 is a within-repo precedent. Extending a proxy to tpb.csv would still be a method decision that needs literature or simulation support first.

## Group E. Mean Fisher z stored as r

### E: Problem

Twelve rows store a pooled mean Fisher z as if it were a correlation. In Li et al. (2019), rows 128 and 129, Table 1 heads the column r_z, and its note defines r_z as the Fisher z-transformed correlation. In Nguyen et al. (2019), rows 246-255, Table III labels the column r+ (sample-weighted effect size). Four pairs have study-level correlations in Table II (rows 249, 250, 251, 255). For those, the printed values match the unweighted mean Fisher z of the correlations to within .01 and are well above their mean r: printed 0.701, 0.510, 0.546 and 0.616, against a mean z of 0.706, 0.511, 0.546 and 0.607 and a mean r of 0.587, 0.453, 0.485 and 0.528. The other six rows come from the same Table III run. At these magnitudes, z exceeds r by .01 (z = .33) to .10 (z = .70). Each stored SE is the CI width on the z scale divided by 3.92. As an SE for an r-scale estimate it is too wide by between 11% (row 129) and 58% (row 249), and by 20-34% for 9 of the 12 rows. Rows 253 and 255 also computed their SE from mistyped lower bounds: 0.324 and 0.489, where the table prints 0.327 and 0.498. On the printed bounds alone, these two would be 20% and 43% too wide.

### E: Proposed fix

The convention: an estimate is a pooled correlation on the r scale, not corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as one. A mean Fisher z left on the z scale does not. So each of the 12 rows takes estimate = tanh(printed z). Its SE is (tanh(upper) - tanh(lower))/3.92 from the printed CI bounds, using 0.327 and 0.498 for rows 253 and 255. This is the first branch of the V6 rule, applied after converting both bounds the same way as the estimate. Group B of #8 did the same for g to r. All values are computed to 6 decimals in python from unrounded tanh values. There are 24 cell changes (estimate and se) to 12 rows. None of the rows is a founder: for each row, 0 rows in tpb.csv have anchor_source equal to its source, for any relation. So nothing carries over.

### E: Recommendation

Accept all 24 changes. Confidence is high for Li rows 128-129, whose table note defines the metric. It is also high for Nguyen rows 249, 250, 251 and 255. Their printed values match the unweighted mean z of the Table II study correlations to within .01 (0.706, 0.511, 0.546 and 0.607 against printed 0.701, 0.510, 0.546 and 0.616), and they lie well above the unweighted mean r (0.587, 0.453, 0.485 and 0.528). For row 250, whose Table II shows 25 of the 26 studies, even a 26th study at r = 1 would lift the mean r only to 0.474. Confidence is medium for Nguyen rows 246, 247, 248, 252, 253 and 254. They have no study-level data, and their z reading rests on coming from the same Table III run. A computed row-level check supports it. For all six, the printed CI half-width is within .004 of the value implied on the z scale by the row's own k, N and I2, and .023-.030 above the value implied on the r scale (row 246, for example: printed 0.0785, 0.077 on z, 0.056 on r). Holding back only the six inferred rows would leave one paper's rows on two scales, so I recommend accepting them with the rest.

### E: Warrant

(1) The convention above. tanh of the mean Fisher z is a standard (Hedges & Olkin, 1985) summary on the r scale, and the convention counts it as a pooled r. Hunter-Schmidt methods, used by many tpb.csv rows, instead pool on the r scale. With heterogeneity this high (Nguyen I2 84-91%), tanh(mean z) is not exactly the mean of the r distribution, but both summaries are uncorrected values on the r scale. (2) The V6 SE rule puts a printed 95% CI of the mean first. Converting both bounds with the transform the estimate uses and dividing the width by 3.92 is the accepted group B method of #8 (C079-C085). (3) None of these values is read as corrected for attenuation. For Li, two facts point the other way. The abstract (p. 2, PDF p. 2) says the pooled correlations were "corrected for sampling and measurement error", and the Data Extraction section (p. 10, PDF p. 10) lists reliability coefficients among the data collected. But the methods (pp. 12-13, PDF pp. 12-13) convert the zero-order correlations to Fisher z, pool them by random effects in metafor, and describe no correction step. The Table 1 note defines r_z only as the Fisher z-transformed correlation. The Li values are treated as uncorrected on that basis. This is a reading of the methods, not something the paper states. Nguyen describes a Hedges (1983) random-effects model in metafor, with no correction. (4) Reviewer status: all 12 estimate proposals were confirmed 2-0, and so were the two CI-bound proposals for rows 253 and 255, except Li row 129, which was contested 1-1. The dissenting reviewer agreed with the substance (z scale, CI bounds, SE). The objection was only that the proposal wrote 0.318, where tanh(.33) = 0.318521, which rounds to 0.319. This draft uses 0.318521, which removes the objection, so the row is proposed. (5) Both coders (at 300 and 400 dpi), the reconciler and both reviewers (at 600 dpi) read the bounds as 0.327 and 0.498. The PDF text layer of Table III (PDF p. 10) agrees.

### E: Effect on other rows and on the summary

There is no carry-over: none of the 12 rows anchors another row, and the apply-script preview reports 0 changed commitments. Effect on the TPB summary (commitment = "provided") of group E alone, against the current tpb.csv (after round 1): 340 scored rows before and after. Mean CRPS (.097), 95% coverage (.971) and skill CRPS (-.024) do not change at three decimals. Mean z goes from -.229 to -.237, mean z² from .892 to .887, skill log from -.257 to -.263, and signed TQ (scaled) from 23.925 to 23.714. By subgroup, signed TQ goes to 23.904 with Li alone, 23.789 with the four direct Nguyen rows, and 23.872 with the six inferred rows. This revision changes wording only: the old and new cell values are identical to revision 1 (checked by script), so the preview numbers stand. Li rows 130-131 come from the same table and have the same z-scale problem, but they are drafted in group G together with their sign question. If G is rejected, those two rows stay on the z scale while rows 128-129 move to r. As in round 1, applying this group also means regenerating the README numbers and figures and the regression fixture, and updating the hard-coded TPB counts and values in the tests.

### E: Alternatives

(a) Keep the z values and mark them, for example original_metric = "z". This leaves estimates that are too high by .01-.10 and mixes scales in the scoring. (b) Use the r-scale mean of the Table II study correlations (Nguyen 249-251 and 255). That is possible for only four rows. It is unweighted (Table II gives no per-study N), it does not reproduce a printed value, and it departs from the convention, under which a back-transformed mean z is the pooled r. (c) Use the MASEM path coefficients: the full models are on p. 86 (PDF p. 11), and the subgroup betas are in Table IV, p. 88 (PDF p. 13). These are standardized betas, not pooled correlations. (d) For Li, convert the printed SE (.03) by the delta method, (1 - r²) x .03. The V6 rule puts the printed CI before the printed SE, so this is not used. (e) Accept Li and the four direct Nguyen rows, and hold the six inferred rows. This is allowed, since decisions go by row, but it splits one paper across two scales.

### E: Not proposed

The following are not proposed. (1) original_metric for these rows: the column is outside the allowed set, and it stays "r". (2) A decision on Nguyen rows 247/248, which are probably a duplicated row in the paper. (3) Li 2019's "Choosing Health Compromising Foods" block (Intention -.68, k 12; PBC -.15, k 3), which tpb.csv does not carry. Its PBC CI upper bound (-.03) is probably a sign typo for +.03. (4) Li rows 130-131, which have the same z-scale problem plus the reverse-coding sign and are in group G. (5) Any change to k, N, SE_printed or the CI columns, which tpb.csv does not hold.

### E: Open questions

- Should original_metric for these 12 rows record the conversion (for example "z"), as "g" marks the converted Hausenblas rows? That is outside this draft's allowed columns. The package's converted-rows check recognizes only d/g/smd/or, so "z" would not trigger it.
- Nguyen 2019 rows 247 and 248 are probably one duplicated table row. Keep both, drop one, or flag them?
- Li rows 130-131 have the same z-scale problem but sit in group G with the sign flip. If the maintainer wants the tanh conversion decided independently of the sign, G would need to be restructured, because no row may appear in two groups.
- The Li rows rest on reading the methods as uncorrected despite the abstract's wording and the extraction of reliability coefficients. If the maintainer reads Li as corrected, rows 128-129 fall outside the convention whatever their scale, and they would need a separate decision (keep with a caveat, as for Sheeran 2002 row 374, or exclude).

## Group F. Attenuation-corrected value stored where the uncorrected one is printed

### F: Problem

Convention applied: the estimate is a pooled correlation on the r scale that is NOT corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as one. A mean Fisher z left on the z scale does not.

In four sources, all 46 rows store the statistic corrected for unreliability, while each paper prints the uncorrected pooled r beside it:
- Bednall et al. (2013), rows 44-60: r_c.
- Li et al. (2025), rows 132-141: rho.
- Manning (2009), rows 150-156: the disattenuated Table 3 mean.
- Tang & Li (2025), rows 438-449: rho, the 'p' column.

#8 group C made observed r the dataset convention. The stored estimates follow it, with these exceptions:
- The rows in this group.
- Rows flagged in other round-2 groups. In group K, Guo2016 rows 100-109 and Zhuang2021 rows 509-519 store corrected values, and neither paper prints an uncorrected r. In groups E and G, Li2019 rows 128-131 and Nguyen2019 rows 246-255 store a mean Fisher z left on the z scale.
- Sheeran (2002) row 374. It keeps .53 with a recorded caveat, because its pool includes one corrected value.

The stored values here are too high by 0.002 to 0.14 (mean 0.069). By unit: Bednall 0.058, Li 0.075, Manning 0.104, Tang 0.059.

The stored SEs are on the corrected scale too:
- Bednall: from the r_c CI.
- Li: the N rule applied to rho.
- Manning: from the disattenuated CI.
- Tang: from a printed CI whose Fisher-z midpoint reproduces rho, not r.

Eighteen of the rows are founders. Through them, 10 later rows (all later in time) inherit a corrected commitment.

### F: Proposed fix

This group makes 91 cell changes to 46 rows: 46 estimates and 45 SEs. It adds no relabels and no explicit delta cells. The apply script's carry-over moves the delta and delta_se of the founders and of their anchored rows. Each replacement estimate meets the convention above.

- **Bednall 2013 (17 rows):** use the printed r_obs, a back-transformed random-effects mean Fisher z. The SE is (CI_upper - CI_lower)/3.92 of the printed r_obs 95% CI, the first branch of V6. Row 50's r_obs CI is .123 wide, the same as its r_c CI. So its SE stays 0.0313775510204082 and only its estimate changes. That gives 17 estimate cells and 16 SE cells.
- **Li 2025 (10 rows):** use the printed observed N-weighted mean r. No interval or SE is printed for r. The SE is therefore the N rule (1 - r^2)/sqrt(N - 3), the third branch of V6, which the stored rows already used (stored CI NA).
  - Unlike Tang's, the printed rho CIs are not rescaled to r. Nine of them look like sampling-error-only intervals: their half-widths (.005 to .06) are far below 1.96 x SDrho/sqrt(K) (.053 to .272). One of these, PBC-INT, is printed as [0.49, 0.49]: zero width, and it excludes its own rho. The tenth, PBC-BEH, is consistent with a random-effects interval and gets the same rule.
  - An A2 rescale would give nearly the same SEs (within 0.0014), except row 134 (0.002251 vs 0.004042) and row 139 (0).
- **Manning 2009 (7 rows):** use the Table 7 pairwise attenuated mean.
  - **Why V6 gives no SE.** No CI or SE is printed. There is no per-relation N either: footnote 3 (p. 663, PDF p. 15) refers readers to the author for pairwise Ns, and the Results (p. 664, PDF p. 16) give only the aggregate N 46,676.
  - **What the confirmed proposals say.** They give the SE as "None under the V6 rule". They offer the #8 A2-style rescale, Table 3 CI width/3.92 x r/rho, only as an optional approximation.
  - **Why the rescale is used here.** 4 of the 7 rows (153-156) are founders with 6 anchored rows, and those rows need a delta_se. Rows 150-152 use the same rule so that the unit has one rule.
  - **What the skeptics said.** On each row, one of the two skeptics called the rescale a lower bound and gave the z-scale value, Table 3 CI z-width/3.92 x (1 - r^2), as the other end. The other skeptic accepted the rescale as approximate. On row 153 that skeptic also noted that an empty SE would leave the anchored commitments without a delta_se.

    | Row | Proposed (rescale) | z-scale value |
    |---|---|---|
    | 150 | 0.012634 | 0.018550 |
    | 151 | 0.021046 | 0.033535 |
    | 152 | 0.023050 | 0.032102 |
    | 153 | 0.019508 | 0.029314 |
    | 154 | 0.045918 | 0.066362 |
    | 155 | 0.016399 | 0.023867 |
    | 156 | 0.042917 | 0.059586 |

    The z-scale values are 39-59% larger.
  - **Caveat for rows 152, 155 and 156 (outcome is behavior).** On p. 659 the paper multiplies point-biserial rs for dichotomous behavior by 1.253. It does not say outright whether the Attenuated column still carries that step. Appendix A (p. 699, PDF p. 51) treats the reported r (.10) as the attenuated effect size, before both the x1.253 step (.13) and the Spearman step (.15). That suggests .46, .20 and .26 are fully uncorrected; the remaining uncertainty is recorded as a caveat.
- **Tang 2025 (12 rows):** use the printed observed sample-size-weighted mean r.
  - **SE used.** The SE is the printed CI width/3.92 x r/rho, as in #8 A2, because that CI is centered on rho. Both skeptics confirmed this 2-0.
  - **Why it is likely a lower bound.** The rescale is an approximation, and the interval appears to be Fisher-z based:
    - For rows 442, 443, 446 and 447, the z midpoint is within .003 of rho, while the r-scale midpoint is .010-.025 off.
    - P. 4 gives weights Wi = n - 3 for Fisher's Z.
    - That is the situation in which a Manning skeptic called the ratio a lower bound.
  - **Size of the gap.** The z-scale SE back-transformed at r is 15-44% larger: row 438 0.045509 vs 0.036520; row 443 0.103682 vs 0.075893; row 447 0.073482 vs 0.051020. It is also 2-16% above the stored CI-based SE.

build.py computes all new values. crosscheck.py checked them independently against the reconciler's final rows and the verified proposals: 0 mismatches. preview.R checked every old value as exact text against the current tpb.csv.

### F: Recommendation

Accept all 46 rows. The estimate changes follow the same principle as #8 group C (accepted): a corrected value is replaced by the observed r that the same paper prints.

- **Bednall:** mechanical. Estimates and SEs are high confidence.
- **Li:** estimates high confidence. SEs are high confidence under V6, using the N rule as the stored rows did. The Q-based SE of #8 C086 is a policy alternative; see the open questions.
- **Tang:** estimates high confidence. Accept the SEs as an approximation (medium confidence) that is likely a lower bound. The other choice is to swap in the z-scale or stored CI-based values listed in the alternatives before deciding.
- **Manning:** estimates high confidence. V6 gives no SE. Accept the optional rescale as an approximation (medium confidence) that is likely a lower bound, so that the founders' 6 anchored rows keep a delta_se. The other choice is to swap in the z-scale values.
  - For rows 152, 155 and 156, record the biserial caveat rather than hold the change. This follows the maintainer's decision for Sheeran (2002) row 374: keep a printed pooled r whose inputs may carry an adjustment, and note it.

All changes to one row carry one decision. If the maintainer prefers a different Manning or Tang SE, swap those se values before deciding; do not split rows.

### F: Warrant

- **Extraction:** in all four units, both blind coders agreed on every numeric field. For Manning they differed on the domain label fit (coder A unsure, coder B mismatch). The reconciler resolved it as a mismatch, and that changes no tpb.csv cell. The reconciler confirmed every value on page images: Bednall Tables 1-2, pp. 90-91; Li Table 2, p. 806; Manning Tables 3 and 7, pp. 667-668; Tang Table 1, p. 6.
- **Review:** the skeptics confirmed 2-0 every estimate change here, the Bednall and Li SEs, and the Tang se_basis proposals. Nothing in these units is contested. The only refuted items are Manning's domain labels, which change no tpb.csv cell.
- **The Manning SEs are not a confirmed value.** The confirmed proposals give "None under the V6 rule" and offer the rescale only as an option. The values here are the drafter's choice among three options (empty, ratio rescale, z-scale back-transform), for the reason given in proposed_fix.
- **Precedent:**
  - #8 group C (accepted) replaced attenuation-corrected founders with the printed observed r.
  - #8 group A2 (accepted) rescaled a rho-scale CI SE by r_c/rho.
  - V6 is the SE rule of the original analysis.
- **Derivation of the rescale:**
  - The rescale is by analogy with Hunter-Schmidt psychometric meta-analysis pooled on the r scale (Schmidt & Hunter, 2015, Methods of Meta-Analysis, 3rd ed.; Tang cites this model). There the mean corrected correlation is the mean observed r divided by the attenuation factor A = r/rho, so SE(r) = SE(rho) x r/rho. The page of that identity was not checked in this round.
  - Manning pooled on Fisher z, and Tang apparently did too. Under that pooling the identity holds only approximately: the ratio rescale and the z-scale back-transform bracket the r-scale SE. This is the reason both units' SEs are medium confidence.

### F: Effect on other rows and on the summary

**Founders in this group:**
- Bednall rows 49, 50, 51, 52, 56, 57, 58, 60.
- Manning rows 153, 154, 155, 156.
- Tang rows 444-449.

Each founder's own delta follows its new estimate through the carry-over. Its delta_se follows its new SE too, except row 50, whose SE does not change.

**10 later rows change commitment through the carry-over.** Each one's delta and delta_se now equal its founder's estimate and se exactly, so the 1e-9 match in apply_corrections will hit them.
- Row 93, Geiger2019 MoralNorm_to_Beh: delta .204 to .188; delta_se .039031 to .035714 (from Bednall row 51).
- Row 77, Cooke2016 SE_to_Int, and row 145, Limbu2022 SE_to_Int: delta .737 to .632; delta_se .061224 to .052551 (from row 56).
- Row 443, Tang2025 DescriptiveNorm_to_Int (also in this group): delta .203 to .174; delta_se .042602 to .036480 (from row 58).
- Row 217, McEachan2016 InjNorm_to_Int: delta .51 to .39; delta_se .025510 to .019508 (from Manning row 153).
- Row 218, McEachan2016 DescNorm_to_Int: delta .40 to .30; delta_se .061224 to .045918 (from row 154).
- Row 90, Geiger2019, and row 223, McEachan2016, both InjNorm_to_Beh: delta .28 to .20; delta_se .022959 to .016399 (from row 155).
- Row 89, Geiger2019, and row 224, McEachan2016, both DescNorm_to_Beh: delta .34 to .26; delta_se .056122 to .042917 (from row 156).

The Tang founders 444-449 and the Bednall founders 49, 50, 52, 57 and 60 anchor no other row. Li has no founders. If the maintainer swaps the Manning SEs, the delta_se of rows 89, 90, 217, 218, 223 and 224 follows the swapped values.

**Interaction with group K:** Geiger2019 rows 89, 90 and 93 are in group K (outcome flag or drop). The apply script runs label changes first, so if K relabels or drops them, the carry-over skips them. If K only flags them, they take the new commitments.

**Preview of the TPB summary** (commitment = "provided", 340 scored rows). A copy of apply_corrections was run on an in-memory copy of the current tpb.csv, with the working-tree package. The preview ignores the other round-2 groups. It is reported for information; it is not part of the warrant. It was rerun for this version, and it is identical to the first draft's because no cell value changed.

| | Mean CRPS | 95% coverage | Mean z | Mean z^2 | Skill CRPS | Skill log | Signed total |
|---|---|---|---|---|---|---|---|
| Current | .097 | .971 | -.229 | .892 | -.024 | -.257 | 23.925 |
| Bednall only | .097 | .971 | -.236 | .897 | -.024 | -.259 | 23.702 |
| Li only | .097 | .962 | -.226 | .970 | -.025 | -.278 | 23.650 |
| Manning only | .097 | .971 | -.215 | .900 | -.024 | -.264 | 23.742 |
| Tang only | .097 | .971 | -.232 | .899 | -.024 | -.257 | 23.743 |
| F all | .097 | .959 | -.224 | .991 | -.025 | -.287 | 23.064 |

The effect runs in both directions:
- **Toward nominal:** calibration. 95% coverage goes from .971 to .959 and mean z^2 from .892 to .991.
- **Down:** log skill falls from -.257 to -.287, the largest change in the table; Li alone takes it to -.278. The signed total falls from 23.925 to 23.064.
- **Unchanged or nearly so:** mean CRPS stays .097, and CRPS skill moves from -.024 to -.025.

### F: Alternatives

**(1) Keep the corrected values and flag them in a new column.** This is the alternative #8 offered for group C. It keeps tpb.csv on two scales.

**(2) Li SE.**
- **Q-based rule.** One skeptic raised the Q-based SE (1 - r^2) sqrt(Q/(N k)), which #8 used for Kim & Hunter 1993a (C086/C087). For rows 132-141 it gives 0.027151, 0.023884, 0.027320, 0.076419, 0.023151, 0.027100, 0.104539, 0.027080, 0.022320 and 0.052337. That is 2.5 to 6.8 times the N rule, except row 140, where Q is 5 and the ratio is 1.0.
  - It would be a new basis for these rows. It would apply equally to the other N-rule rows in tpb.csv, so it is a policy question. It is not proposed here.
- **A2 rescale of the rho CI:** within 0.0014 of the N rule, except row 134 (0.002251) and row 139 (0). Not proposed.

**(3) Manning SE.**
- (a) Leave se empty, as V6 is written. The 6 anchored rows would then have no delta_se.
- (b) The z-scale back-transformed values for rows 150-156: 0.018550, 0.033535, 0.032102, 0.029314, 0.066362, 0.023867, 0.059586. This is the upper end.
- (c) Keep the stored disattenuated-CI SEs: 0.015306, 0.028061, 0.028061, 0.025510, 0.061224, 0.022959, 0.056122. These lie between the two ends. The 7 SE cells would then drop out of this group.

**(4) Tang SE.**
- The z-scale SE back-transformed at r, for rows 438-449: 0.045509, 0.033789, 0.039850, 0.044393, 0.082291, 0.103682, 0.113953, 0.041583, 0.098825, 0.073482, 0.062298, 0.081650.
- Keep the stored CI-based SE, the reconciler's conservative fallback: 0.043367, 0.033163, 0.038265, 0.040816, 0.076531, 0.089286, 0.109694, 0.040816, 0.094388, 0.063776, 0.061224, 0.079082. The 12 SE cells would then drop out of this group.
- The N-rule SEs (0.0037 to 0.0199) ignore heterogeneity (I^2 96-99.6%) and are not offered.

**(5) Manning listwise sample.** Table 7's listwise attenuated values come from a smaller subset (k 11, N 2,302). Not proposed; the pairwise sample is the one the stored rows already used.

### F: Not proposed

- **Bednall (all 17 rows) and Tang (all 12 rows) se_printed proposals.** Both were confirmed. They blank a derived SE_printed in the unit records and change no tpb.csv cell, since tpb.csv has no SE_printed column.
- **Manning domain-label proposals (rows 150-156).** Refuted; they touch no tpb.csv cell.
- **Bednall's SDr_obs/SDr_c column.** Its values are squared z-scale SEs, not SDs. Not used.
- **Li paper anomalies, all in rho intervals the data do not use:**
  - PBC-INT's 95% CI [0.49, 0.49] excludes its rho.
  - PBC-BEH's 80% CR is [0.42, 0.42].
  - K counts samples, not studies.
- **Tang pool content.** Table 3 includes blood-donation and bone-marrow studies under an organ-donation frame. The Table 1 title covers intention and behavior, so some behavior outcomes may be pooled into the antecedent rows. No cell change is proposed; noted only.
- **Tang paper oddities.** Religiosity's CI excludes its rho, and Table 2 has N and CI inconsistencies. Neither affects these rows.
- **Relations the papers report that tpb.csv lacks:**
  - Bednall: altruism, anxiety, satisfaction, collection-site variables.
  - Manning: ATT-IN, ATT-DN, ATT-PBC, ATT-BEH, IN-DN, IN-PBC, DN-PBC, PBC-BEH.
  - Tang: perceived benefit, trust, fear and others.
  - Li: subgroup tables.

  These are not added, because they are out of scope for a correction round.
- **The Li Q-based SE and the alternative Manning and Tang SEs.** See alternatives.

### F: Open questions

- Manning SE (rows 150-156): V6 gives none. Which should be used: the proposed ratio rescale (lower end), the z-scale back-transform (upper end, 39-59% larger), the stored disattenuated-CI SE (in between), or an empty se (V6 as written, which leaves the 6 anchored rows without a delta_se)? The draft uses the ratio rescale because the 2-0 confirmed proposals offered it and it follows the #8 A2 precedent. No simulation has tested which value is closest.
- Tang SE (rows 438-449): which should be used: the ratio rescale (2-0 confirmed; #8 A2), the z-scale back-transform (15-44% larger), or the stored CI-based SE (the reconciler's conservative fallback)? With I^2 of 96-99.6%, between-study variance dominates, and the ratio may then be close to the true value. That is a reasoned guess, not a checked result.
- Li SE (rows 132-141): should the Q-based SE that #8 used for Kim & Hunter 1993a (C086/C087) replace the fixed-effect N rule? It is 2.5 to 6.8 times larger, except for row 140. Adopting it here alone would make Li inconsistent with the other N-rule rows in tpb.csv, so it is a dataset-wide policy question.
- This round did not check the page of the Hunter-Schmidt identity SE(r) = SE(rho) x r/rho in Schmidt & Hunter (2015). If the maintainer wants a page citation for the A2-style rescale, it still has to be found.
- Group K interaction: if K drops or relabels Geiger2019 rows 89, 90 and 93, the carry-over skips them. If K only flags them, they take the new commitments from Bednall row 51 and Manning rows 155 and 156.
- No checker point was disputed. All nine were verified and applied (two of them were the same footnote 3 point).

## Group G. Sign set by the paper's declared coding direction

### G: Problem

Four rows are negative only because the source paper scored one side of the relation in the opposite direction to the dataset, and each paper states that direction. Each row also has a second error.

Li et al. (2019), rows 130-131 (restricting health-compromising foods; Int_to_Beh -0.29 and PBC_to_Beh -0.23):
- The paper codes this behavior (RHCF) as TPB predictors of restricting HCF paired with HCF consumption. Studies measured the other way were reverse-coded to match. So a negative value means higher intention goes with lower consumption, which is more restriction (p. 11, PDF p. 11).
- The values are negative mainly because behavior is scored as consumption, not because of the reverse-coding of some studies.
- On this scoring the results text calls -.29 and -.23 small-to-moderate negative associations with behavior (p. 16). The abstract (p. 2) says all TPB variables were positively associated with both health-promoting dietary behaviors, and it names restricting HCF as one of the two.
- The printed values are also mean Fisher z (r_z, defined in the Table 1 note), not r.

Ouellette & Wood (1998), rows 265 and 271 (PBC_to_Int, stable and unstable contexts):
- Perceived control is coded as difficulty: a high value means hard to control (notes to Tables 1 and 2).
- The two subgroup cells are also swapped. Row 265 (stable) holds the unstable cell, -.38, and row 271 (unstable) holds the stable cell, -.44. Group C fixes the same swap for this paper's other rows.

Because they are stored as negative, the Li rows read as reversals of their positive commitments (Sheppard et al. 1988, .53; Hausenblas et al. 1997, .451). qtp_check() flags both as sign suspects (rstudent -8.91 and -4.05) with the hint "Check for reverse-coded scales".

### G: Proposed fix

The convention applied: the estimate is a pooled correlation on the r scale that is not corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not. This group also makes the direction explicit: a positive value means that more of the predictor (for PBC, more perceived control) goes with more of the behavior named by the relation and its domain.

Changes:
- Row 130 (Li2019 Int_to_Beh): estimate -0.29 -> 0.282135 (tanh .29, sign reversed). se 0.038265306122449 -> 0.035070 (the back-transformed, sign-reversed CI 0.216518 to 0.353992, divided by 3.92).
- Row 131 (Li2019 PBC_to_Beh): estimate -0.23 -> 0.226028. se 0.0331632653061224 -> 0.031360 (CI 0.168381 to 0.291313).
- Row 265 (Ouellette1998 PBC_to_Int, stable): estimate -0.38 -> 0.44 (the stable cell, -.44, with its sign reversed).
- Row 271 (Ouellette1998 PBC_to_Int, unstable): estimate -0.44 -> 0.38 (the unstable cell, -.38, with its sign reversed).

The se of rows 265 and 271 is empty and stays empty: the paper prints only r and the number of study outcomes.

None of the four rows is a founder. Computed from tpb.csv, 0 rows take their commitment from any of them (same relation, and anchor_source equal to "Li et al. (2019)" or "Ouellette & Wood (1998)"). Nothing carries over.

Also recommended, with no tpb.csv change: record a caveat for rows 265 and 271 in the correction notes. They rest on k = 3 with no N, the paper itself says there were too few data to evaluate perceived behavioral control, and Table 1 prints +.49 under the same scoring.

### G: Recommendation

Accept, and record a caveat for rows 265 and 271.

By #8's own test this is a correction, not the substantive recoding that #8 declined. #8 left Topa & Moriano's negative PBC values alone because that paper describes no reverse scoring. Both papers here state the direction of their own coding: Li on p. 11, Ouellette in the notes to Tables 1 and 2 and on p. 60. So the sign reversal moves each value into the dataset's direction. Skeptic 1 put it the same way for Li: it corrects a coding artifact.

What the change does, stated plainly:
- tpb.csv will hold the opposite sign of the printed value.
- For Li, the stored number (tanh of the printed z) is not printed anywhere in the paper.
- The dataset takes on a direction rule it has not stated before: positive means more of the predictor goes with more of the named behavior (see open questions).

Caveat for rows 265 and 271: both skeptics supported flagging these rows as well as flipping them. tpb.csv has no flag column, so record the caveat in the correction notes, as the maintainer did for Sheeran (2002) row 374. Removing the two rows is the stronger option (alternative 2). Neither option changes any score, because both rows are unscored.

Confidence:
- High for Li. The coding direction (p. 11), the Fisher z scale (Table 1 note) and the abstract's positive associations agree. Reading the values as uncorrected is a judgment: the abstract mentions a measurement-error correction that the methods do not describe. The reconciler and group E (rows 128-129) make the same judgment.
- Medium for Ouellette. The difficulty scoring is explicit in both table notes and in the p. 60 text. But Table 1 prints the overall PC-intention r as +.49 under the same scoring, probably a dropped minus sign, and the cells rest on 3 study outcomes with no N.

### G: Warrant

Why these rows differ from Topa & Moriano (2010), whose negative PBC values #8 left alone:
- #8's stated reason, in tools/data-corrections-8.md: "The negative PBC correlations are printed as negative, and the paper describes no reverse scoring. Flipping the sign would be a substantive recoding, not a correction, so it is not proposed." The test #8 applied is whether the paper documents its scoring direction.
- Li et al. (2019) documents it. On p. 11 (PDF p. 11), RHCF pairs predictors of restricting HCF with HCF consumption. Studies measured the other way were reverse-coded so that a negative value means higher intentions go with lower consumption. The abstract (p. 2) says all TPB variables were positively associated with both health-promoting dietary behaviors, and it names restricting HCF as one of them.
- Ouellette & Wood (1998) documents it too. The notes to Tables 1 and 2 (pp. 61-62, PDF pp. 8-9) code perceived control so that high numbers mean difficult to control. The text on p. 60 (PDF p. 7) reads the negative correlations as less perceived difficulty going with stronger intentions.
- So by #8's test, the reversal moves each value into the dataset's direction, based on each paper's declared coding. It is not inferred from the numbers. It does change what the stored number means, from the paper's coded direction to the dataset's, and the recommendation says so.
- Li's p. 16 wording (negative associations with behavior) does not conflict with this. It describes the consumption scoring, while the abstract describes the health-promoting behavior, restriction. Skeptic 2 read it the same way.

Review status:
- Every proposal behind this group was confirmed 2-0: rows 130/131 Fisher z to r (statistic_type) and sign (other); rows 265/271 swap (value_error) and difficulty sign (label). None is contested or refuted.
- On Li, skeptic 1 held that the flip "corrects a coding artefact and is not a substantive recoding". This draft adopts that framing. Skeptic 2 added that the Choosing-HCF intention value (-.68) can only mean consistency under this coding, so negative means consistency throughout the RHCF block.
- On Ouellette, both skeptics supported a flag on rows 265 and 271 as well as the flip. Skeptic 1 gave k = 3, no N, and the Table 1 +.49 inconsistency as good reason to flag them. Skeptic 2 called the flag alternative also reasonable and cited p. 62 (PDF p. 9), where the authors say there were too few data on perceived behavioral control to evaluate it. The recommendation takes this up as a recorded caveat, and the alternatives include flip-and-flag and removing only these two rows.
- Both skeptics corrected one claim in the Ouellette proposal: not every other PBC_to_Int row is positive (TopaMoriano2010, row 452, is -0.24). The value is unaffected.

Method:
- The Fisher z conversion and its SE apply the V6 CI rule to the back-transformed bounds, as #8 group B did for the Hedges' g bounds.
- Group E uses the same tanh rule and the same uncorrected reading for Li rows 128-129, so all four Li rows end on one scale.
- Ouellette's values are already back-transformed mean Fisher z (N-3 weighted, converted back to r; p. 60), so they meet the convention as printed.
- Pages checked against the PDF text for this revision: Li pp. 2, 10, 11, 12-13 and 16; Ouellette PDF pp. 7-9. Table 1 of Li (p. 29) and Table 2 of Ouellette (PDF p. 9) were confirmed on the page images by both skeptics.

### G: Effect on other rows and on the summary

Carry-over:
- None. No row is a founder, and 0 rows are anchored on any of the four. This was computed from tpb.csv with both the plain rule and the apply script's stricter delta-match rule.

Effect on the TPB summary (commitment = "provided"), group G alone on the current data after #8:
- Current: 368 included, 340 scored, mean CRPS .097, coverage .971, mean z -.229, mean z^2 0.892, skill CRPS -.024, skill log -.257, signed TQ 23.925.
- G: 368 included, 340 scored, .094, .974, -.218, 0.778, -.024, -.292, 24.434.
- Li rows only: identical to G. Ouellette rows only: identical to current.
- Why log skill worsens: row 130 currently gives the commitments a log-score windfall of +10.57 over the running meta-analysis. Both forecasters miss -.29 badly, but the reference misses it worse (log score -32.78 against -22.21). After the fix, that row's log skill is -0.61. The current -.257 is flattered by the coding artifact.
- The Int_to_Beh tau used for row 130 falls from .080 to .073.

qtp_check() integrity checks:
- sign_suspect goes from 5 rows to 3. Only the Topa & Moriano rows remain.
- The outliers note goes from 6 rows to 4.

Ouellette rows 265 and 271:
- Their se is empty, so they are not scored and do not enter tau or the reference forecaster. No computed number changes. Removing them changes only the included count (368 -> 366), with every score identical to 3 decimals.
- They are two of the 28 unscored rows among the 368 included.
- plot(fit, type = "calibration") draws every included row that has an estimate and a commitment. Their two points move from about -.38/-.44 to +.44/+.38 against delta .436.
- The README figures (accuracy and evidence) do not draw them.
- A caveat recorded in the notes changes nothing computed.

After applying: regenerate the README numbers and figures and the regression fixture, and update the hard-coded TPB values in the tests, as for #8.

Interaction with other groups:
- If E (Li rows 128-129 to r) is accepted and G is rejected, rows 130-131 stay on the z scale while their sibling rows move to r.
- If C (Ouellette swaps) is accepted and G is rejected, rows 265 and 271 keep the swapped cells.
- In either case use one of the partial alternatives (5 or 6).

### G: Alternatives

1. Remove all four rows. The tpb.csv apply script cannot delete rows, so this would be a separate edit. Summary: 364 included, 338 scored, mean CRPS .094, coverage .976, mean z -.211, mean z^2 0.767, skill CRPS -.024, skill log -.291, signed TQ 24.425. That is close to G, and no tpb.csv value would carry a sign the paper does not print.

2. Remove only Ouellette rows 265 and 271, and apply the Li changes as proposed. This answers the skeptics' concern about these two rows: k 3, no N, the paper's own statement that there were too few data to evaluate perceived control, and the Table 1 +.49. Both rows are unscored, so no score changes. Summary: 366 included, and every score as in G (identical to 3 decimals). Without the Li changes, every score is as current. The calibration plot loses two points. This needs a separate row deletion.

3. Flip and flag rows 265 and 271 (the skeptics' combined view): values as proposed, plus a caveat. tpb.csv has no flag column, so the caveat goes in the correction notes (as for Sheeran row 374) or in a new column (#8's group C alternative). No score changes; the summary is identical to G. This is the recommended form.

4. Keep the negative values and flag them in a new column. This is the alternative #8 gave for group C. It leaves the two Li sign-suspect flags and the large z for row 130 in place.

5. Li, scale only: tanh without reversing the sign.
- Row 130: -0.282135, se 0.035070. Row 131: -0.226028, se 0.031360.
- This matches group E's scale but keeps the paper's consumption direction.
- Summary: mean CRPS .097, coverage .971, mean z -.228, mean z^2 0.885, skill log -.257, signed TQ 23.931.

6. Ouellette, swap only: row 265 -> -0.44, row 271 -> -0.38. This matches group C but keeps the difficulty sign. No score changes.

7. A different SE for Li (not proposed). The delta method from the printed z-scale SE, SE_z x (1 - r^2), gives .04 x (1 - .2821^2) = 0.036816 and .03 x (1 - .2260^2) = 0.028467. V6 puts a printed 95% CI first, so the CI-based SEs are proposed.

### G: Not proposed

- Topa & Moriano (2010): the negative PBC rows (452 PBC_to_Int, 453 PBC_to_Beh, 457 Att_to_PBC, 459 PBC_to_SN) stay as they are. That paper describes no reverse scoring (#8), and it was not part of this re-extraction.
- Li et al. (2019), the "Choosing Health Compromising Foods" block of Table 1, is not added: Intention -.68 (.09), CI -.85, -.51, k 12, N 3488; PBC -.15 (.09), CI -.34, -.03, k 3, N 420. The reconciler judged the stored "Avoiding" block defensible for RHCF (the results text on p. 16 reports it, and Table 3 analyzes it) and the Choosing block "an alternative, not a better choice".
- Ouellette & Wood (1998), the Table 1 overall PC-intention r (+.49, n 11), is not added.
- original_metric for Li rows 128-131 stays "r". That column is outside this round's scope (see open questions).
- No relabel of Ouellette's perceived control as perceived difficulty (see open questions).
- No new flag column. The caveat for rows 265 and 271 is a note only.

### G: Open questions

- Should the tpb.csv documentation state the direction rule this group applies (positive = more of the predictor goes with more of the named behavior)? Without it, a later reader cannot tell why these signs differ from the printed ones while Topa & Moriano's do not.
- Where should the caveat for Ouellette rows 265 and 271 live: in the correction notes only (as for Sheeran row 374), or in a new flag column (#8's group C alternative)? Or should the two rows be removed (alternative 2)?
- original_metric: should Li2019 rows 128-131 read 'z' after conversion, as the Hausenblas rows read 'g'? Decide this together with group E. The column is outside the allowed set for this round.
- Ouellette's measure asked how easy or difficult the behavior was (p. 60). Trafimow et al. (2002) call that perceived difficulty, which tpb.csv holds as PD_to_Int. Keep PBC_to_Int (the paper's own label)? The rows are unscored either way.
- Package detail found while checking: the subtitle of plot(fit, type = "calibration") says '%d scored rows', but it counts every included row with an estimate and a commitment, including unscored rows that have no SE. This is outside this group.
- No checker claim was rejected. All four were confirmed against the PDF text (Li pp. 2, 10, 11, 12-13, 16; Ouellette PDF pp. 7-9), the skeptic votes in with-status.json, and tools/data-corrections-8.md.

## Group H. Hagger & Hamilton (2024): cross-lagged instead of concurrent correlation

### H: Problem

Rows 110-112 (Hagger & Hamilton, 2024; Att_to_Int, SN_to_Int, PBC_to_Int) hold correctly transcribed values from the wrong cells of Table 1. They are the cross-lagged correlations, predictor at T1 with intention at T2: .483, .457 and .478.

The paper's own TPB model (Table 4) pairs each predictor with intention on the same occasion: Att/SN/PBC (T1) -> Int (T1). For those same-occasion cells within T1, Table 1 prints .618, .550 and .586. The paper tests the difference and finds that same-occasion correlations are reliably larger than cross-occasion ones (p. 224, ts > 2.916, ps < .004). So the stored values build a time lag into the relation, and they fall .09 to .14 below the same-occasion values from the same pool of studies.

The paper also describes the usual design. Earlier TPB syntheses focused on prospective designs, and most TPB research measures the predictors and intention on one occasion and behavior later (pp. 199-200, PDF pp. 3-4). The other predictor-intention rows in tpb.csv are therefore likely same-occasion pools, but this was not checked source by source.

Row 110 shows the problem most clearly. Against its commitment of .65, the stored .483 reads as a large shortfall, but .618 does not.

Rows 113-114 (Int_to_Beh .520, PBC_to_Beh .421) are the prospective T1 -> T2 cells. They match the paper's model paths Int (T1)->Beh (T2) and PBC (T1)->Beh (T2), so they stay as they are.

### H: Proposed fix

Replace the estimate and SE of rows 110-112 with the within-T1 cells of Table 1 (p. 223, PDF p. 27). A 95% CI of the mean is printed, so each SE follows rule V6: SE = (UL - LL)/3.92.
- Row 110, Att_to_Int: 0.618, SE 0.021173 (CI .577 to .660).
- Row 111, SN_to_Int: 0.55 (printed .550), SE 0.020408 (CI .510 to .590).
- Row 112, PBC_to_Int: 0.586, SE 0.024235 (CI .538 to .633).
Each computed SE agrees with the printed SE (.021, .020, .024). No relation, anchor or commitment cell changes.

The convention applied: the estimate is a pooled correlation on the r scale that is not corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not. Hagger's values meet the convention, both the stored and the proposed cells:
- Table 1 note (p. 223, PDF p. 27): r+ is defined as "Zero-order correlation corrected for sampling error", and the interval is the 95% CI of r+.
- Results text (p. 222, PDF p. 26): Table 1 holds the averaged, sample-weighted zero-order correlations from the covariate-adjusted multi-level model.
- Method (p. 214, PDF p. 18): the zero-order correlation was the effect size. If a study reported only correlations corrected for measurement error (for example from latent variable analyses), the authors contacted the study authors for the data they needed.
- Table title: it calls the values bias-corrected, but the only correction the note names is for sampling error. The publication-bias analyses (trim-and-fill, PET-PEESE, selection models) are reported separately, in supplementary Table J1 (p. 232, PDF p. 36). Their corrected estimates did not differ substantially from the uncorrected ones. So the title's term does not mean a correction for unreliability or range restriction.
- Text search of the extract: no correction for unreliability or range restriction appears. Hunter and Schmidt (2015) is cited only for aggregating effect sizes within a study (p. 222).

This group is about which cell to use, not which scale.

### H: Recommendation

Accept, with medium confidence. This is a choice of cell, not a transcription error.

The choice rests on what was checked in the paper:
- Its own TPB model pairs each predictor with intention on the same occasion (Table 4, p. 227).
- Its own test shows that cross-occasion correlations are reliably smaller than same-occasion ones (p. 224).

Every reviewer agreed. Both blind coders independently chose the within-T1 cells, and both skeptics upheld all three proposals (2-0 each).

Comparability with the rest of each series is a likely further reason: the paper says most TPB research measures the predictors and intention together (pp. 199-200). The other sources in tpb.csv were not checked one by one, so the recommendation does not depend on this.

Accept or reject rows 110-112 together, so this source's three predictor-intention rows follow one pairing.

The change raises the skill scores of all three rows and the signed TQ total (23.93 to 24.10). However, rows 111-112 move further from their commitments (|z| and CRPS rise). The decision should therefore rest on the coding rule, not on its effect on the scores.

### H: Warrant

1. The paper's own TPB model pairs predictor and intention on the same occasion. Table 4, p. 227 (PDF p. 31): Att (T1)->Int (T1) beta .264, SN (T1)->Int (T1) .267, PBC (T1)->Int (T1) .187. Behavior is predicted across occasions: Int (T1)->Beh (T2) .174 and PBC (T1)->Beh (T2) .075. The proposal reproduces exactly this mix: within-T1 cells for the intention rows, and the existing T1 -> T2 cells for the behavior rows.

2. The paper shows that the two pairings measure different quantities. On p. 224 (PDF p. 28), the within-occasion correlations (e.g. Att-Int .618 at T1 and .599 at T2) are all larger than the same correlations across T1 and T2 (e.g. Att (T1)-Int (T2) .483). Formal tests of difference confirm this (ts > 2.916, ps < .004). Within this pool of studies, the lagged value is therefore smaller than the same-occasion value. It is biased low against other rows in the series only to the extent that those rows are same-occasion pools. That includes the anchors, and it was not checked source by source.

3. The paper describes the usual design. Earlier TPB syntheses focused on the prospective design (p. 199, PDF p. 3). Most TPB research measures the belief-based constructs and intention on an initial occasion and behavior later (p. 200, PDF p. 4). Predictor-intention correlations in the primary literature are therefore mostly same-occasion, and reading Hagger as cross-lagged likely makes it the odd row in each series. This is the paper's general description, not a check of each source in tpb.csv. One skeptic noted that it did not verify that Kim & Hunter (1993b) pools only concurrent correlations.

4. The stored reading is internally consistent: all five rows use a T1 predictor with a T2 outcome, and the text on p. 223 reports the across-occasion range .457 to .483. That makes it defensible, but not comparable. The reviewers judged it a cell-choice issue, not a misreading.

5. The numbers were confirmed on the page image of Table 1 (PDF p. 27) by both coders, the reconciler and both skeptics, and again in this draft from the rendered page. The SEs follow rule V6 and match the printed SEs. The convention passages (pp. 199, 200, 214, 222, 223, 224, 232) were checked against the coders' text extract with convention-H.R. That script maps each passage to its printed and PDF page from the running heads.

6. The refuted Hagger 2024 proposals do not affect these rows. They were five proposals to fill k = 87 and N = 23,149 into rows 110-114, each refuted 2-0. k and N are not columns of tpb.csv. Under V6 the SE comes from the printed CI, so N never enters the SE; the stored and proposed SEs are both CI-based. The refutation says only that 87 and 23,149 are review-level totals, i.e. upper bounds (Table 3 note, p. 226, PDF p. 30), not per-cell counts. Nothing in this group depends on them.

7. This unit has no contested items: 8 proposals are confirmed and 5 are refuted.

### H: Effect on other rows and on the summary

**Anchoring.** None of rows 110-112 is a founder. In tpb.csv, 0 rows take their commitment from them (same relation, anchor_source equal to 'Hagger et al. (2024)'), so the apply script carries nothing over. This was computed twice, in R and in Python. The only row anchored on any Hagger source is row 158 (McAnally & Hagger 2023, SelfEff_to_Beh, its own founder), and it is unaffected.

**Rows' own scores** (commitment "provided", holdout "source", tau "relation"):
- Row 110 moves closer to its commitment of .65 on every measure. z goes from -0.96 to -0.18, CRPS from .100 to .043 and log score from .37 to .81. Skill CRPS goes from -0.067 to +0.018 and skill log from -0.755 to -0.017.
- Row 111 moves further from its commitment of .42. z goes from 0.26 to 0.90, CRPS from .037 to .078, and log score falls from .99 to .61. Its skill rises (CRPS -0.001 to +0.020; log -0.210 to +0.292) only because the reference forecast does even worse (reference CRPS .036 to .098).
- Row 112 moves further from its commitment of .436. z goes from 0.12 to 0.42, CRPS from .084 to .107, and log score falls from .12 to .03. Its skill rises (CRPS -0.019 to -0.003; log -0.306 to -0.188) because the reference CRPS rises from .065 to .104.

**Other rows.** The relation-level tau changes slightly: Att_to_Int .1221 to .1225, SN_to_Int .1004 to .1013, PBC_to_Int .2476 to .2483. As a result, the scores of all 160 rows in the three relations shift by tiny amounts. The cumulative reference forecast rises by .002 to .003 for the six later rows (Li 2025 rows 134, 137 and 139; Tang 2025 rows 438-440). The same-year Somoray 2024 rows are unchanged, because the reference uses only strictly earlier years.

**TPB summary**, group H alone on the current (post-#8) tpb.csv, current to proposed:
- Scored rows: 340 to 340
- Mean CRPS: .0970 to .0971 (slightly worse)
- 95% coverage: .971 to .971
- Mean z: -.229 to -.223
- Mean z²: .892 to .891
- Skill CRPS: -.024 to -.023
- Skill log: -.257 to -.253
- Signed TQ (scaled): 23.93 to 24.10

**Follow-up work** if accepted, as in #8: regenerate the README numbers and figures and the regression fixture, and update the bundled-data tests. The original analysis table's CI_lower, CI_upper and SE_printed for these rows would also need to describe the new cells.

### H: Alternatives

**Keep rows 110-112 as they are, with a note.** Suggested note: "Hagger & Hamilton (2024) rows 110-112 are cross-lagged correlations (predictor at T1, intention at T2; Table 1, p. 223). The paper's same-occasion values are .618, .550 and .586, and it shows that cross-occasion correlations are reliably smaller (p. 224)."
- Benefit: this keeps the original coder's internally consistent T1 -> T2 reading of all five rows.
- Cost: it builds a time lag into three predictor-intention rows. These rows sit .09 to .14 below the same-occasion values from the same studies, and likely below the rest of each series. It also leaves row 110's shortfall against its .65 commitment partly an artifact of the lag.

**Use the within-T2 cells (not recommended).** The values would be:
- .599 (SE .022, CI .557 to .642)
- .587 (SE .021, CI .546 to .628)
- .590 (SE .022, CI .546 to .634)

The paper's model also has within-occasion paths at T2. But T1 is the occasion whose intention predicts T2 behavior in rows 113-114, and both blind coders chose T1. The T1 and T2 values differ by at most .037.

### H: Not proposed

- Rows 113-114 (Int_to_Beh .520, PBC_to_Beh .421): no change. Both are the prospective T1 -> T2 cells, they match the paper's model paths, and their se values follow V6.
- k and N for rows 110-114: no change. The proposals to fill k = 87 and N = 23,149 were refuted 2-0, and k and N are not tpb.csv columns.
- The domain label for rows 110-114 ('Health behaviors' to a mixed, mostly-health label): confirmed, but it is not a tpb.csv column.
- The source label, 'Hagger et al. (2024)' to 'Hagger & Hamilton (2024)': `source` is outside this group's columns. No row anchors on it, so changing it would not change any score.
- The within-T2 cells.
- Covariate-unadjusted correlations: these are in supplementary Table E1, which is not in the PDF. *2027-01-01: the supplement was read, and rows 100 to 104 now hold its unadjusted values (`data-raw/tpb-corrections-11.csv`).*
- Publication-bias-corrected estimates (supplementary Table J1): not in the PDF. The paper reports that they did not differ substantially from the uncorrected ones (p. 232, PDF p. 36).
- Relations the paper reports that tpb.csv does not carry: Att-SN, Att-PBC, SN-PBC, Att-Beh .399 and SN-Beh .378 across occasions, past behavior, and the stability correlations.

### H: Open questions

- Are the other predictor-intention rows in tpb.csv same-occasion pools? The paper says earlier TPB syntheses focused on, and most TPB research uses, designs that measure predictors and intention together (pp. 199-200). This draft did not check the sources one by one, and one skeptic noted that it did not verify Kim & Hunter (1993b). If any source turns out to hold lagged predictor-intention correlations, it should be treated the same way.
- T1 or T2 within-occasion cells? This draft uses T1, as both coders did. The maintainer may want to record the rule (use the occasion whose intention predicts later behavior) for future longitudinal sources.
- Should the source label be corrected to 'Hagger & Hamilton (2024)' in a separate label group, together with the domain label?
- No checker finding was rejected: all three were verified against the text extract and the score output, and all were fixed.

## Group I. Sheeran & Taylor (1999): credibility-type interval used as a CI

### I: Problem

Table 2 of Sheeran & Taylor (1999) (p. 1657, PDF p. 34) heads its interval column "95% CI", and the original analysis took width/3.92 as the SE. For four rows the interval is r+ +/- 1.96 x SD_rho, which is the spread of the true correlations, not the uncertainty of the mean. Those rows are Attitudes (367), Subjective norm (368), Self-efficacy (371) and Previous condom use (372), each with k 16-32.

SD_rho can be recomputed from the printed Hunter et al. chi-square, N and k:
- Rows 368 and 371 reproduce to rounding: [.149, .691] and [.080, .620] round exactly to the printed bounds.
- Row 372 matches within the rounding of r+ = .37: [.075, .665] against the printed [.08, .67]. With r+ = .3725 to .375, the lower bound is .078 to .081.
- Row 367 comes out at [.188, .712], or exactly [.169, .701] when centered on .435.

At these N a CI of the mean would be about +/- .02, but the printed half-widths are .25-.30. So the stored SEs (0.135-0.151) are 14-17 times the N-rule SE and 3.9 to 5.4 times the heterogeneity-aware (chi-square) SE of the mean. Row 371's stored SE also uses an upper bound of .67 that belongs to row 372; the paper prints .62.

All five verified proposals for this unit are confirmed, 2 of 2 votes each; none is contested or refuted. The four se_basis proposals used the N rule for the replacement SE, and every skeptic vote upheld that.

### I: Proposed fix

Replace `se` in rows 367, 368, 371 and 372. No estimate changes. Which SE replaces the interval is for the maintainer to decide. There are two documented options, each delivered as a complete file:
- `group-I-changes.csv` (the default, shown in the rows above): the SE of the mean from the paper's printed chi-square, (1 - r^2) sqrt(chi2/(N k)) = 0.025181, 0.026067, 0.030160, 0.038658. The accepted #8 used this formula for the same diagnosis (group D: Trafimow et al. 2002; Sandberg & Conner 2008). It also used it for Kim & Hunter (1993a), which prints a chi-square but no CI (group C); there it replaced an N-rule SE.
- `group-I-changes-nrule-alternative.csv`: the V6 fallback, (1 - r^2)/sqrt(N - 3) = 0.008694, 0.009138, 0.010778, 0.008831. This is the value the verified proposals proposed.

Row 372 is a founder. With either file, the apply script's carry-over also sets `delta_se` of rows 210-213 (McEachan et al. 2011, PB_to_Int) and of row 372 itself to the new row-372 SE: 0.038658 with the chi-square file, 0.008831 with the N-rule file.

Confidence is medium on all four rows in both files. It refers to the SE value, because the basis is a judgment call; the diagnosis itself is high. Each evidence field records how the reviewers voted on the basis.

### I: Recommendation

First, accept the diagnosis: the interval is credibility-type, not a CI. Confidence is high: both coders, the reconciler and all eight skeptic votes agree, and it reproduces here from the printed numbers.

Then choose the SE basis. Both options have documented support:
- **Chi-square SE (default file).** Choose it if consistency with the accepted #8 matters most. #8 used this formula for the same diagnosis (group D) and for Kim & Hunter (1993a), which prints a chi-square but no CI (group C). It also reflects the strong heterogeneity of all four pools (chi2 p < .001; chi2/df 8.2 to 20.4). Its support is that precedent and the reconciler's note, not the reviewer votes.
- **N rule (alternative file).** Choose it if consistency within this paper and with V6 matters most. It is the literal V6 fallback, and every reviewer vote supported it. It is also within 0.6% of the fixed-effect SE behind the CIs of the mean that the same table prints for rows 369 and 370, which V6 keeps.

I lean to the chi-square SE, for consistency with what #8 already accepted, but the within-paper case for the N rule is real. Whichever basis is chosen, apply it to all four rows together.

### I: Warrant

1) The interval is not a CI. The method section (p. 1656, PDF p. 33) defines r+ as the N-weighted mean Fisher z, back-transformed; that sentence cites both Hedges & Olkin (1985) and Hunter, Schmidt & Jackson (1982). It says heterogeneity was tested with the Hunter et al. (1982) chi-square, and it gives no interval formula.

Take var_r = chi2 (1 - r^2)^2 / N and var_e = (1 - r^2)^2 / (N/k - 1). Then r+ +/- 1.96 sqrt(var_r - var_e) reproduces the printed bounds:
- to rounding for rows 368 and 371;
- within the rounding of r+ for row 372;
- approximately for row 367, and exactly if centered on .435.

The fixed-effect CIs of the mean are an order of magnitude narrower: [.433, .467], [.402, .438], [.329, .371] and [.353, .387]. Both coders, the reconciler and all eight skeptic votes agree on this diagnosis.

2) SE basis: two documented options, for the maintainer to decide.

**Chi-square SE.** It is (1 - r^2) sqrt(chi2/(N k)) = SD_r/sqrt(k), with the observed variance of r recovered from the printed chi-square as chi2 (1 - r^2)^2 / N. Grounds:
- (i) The accepted #8 used it for the same diagnosis in Trafimow et al. (2002) and Sandberg & Conner (2008) (group D). It also used it for Kim & Hunter (1993a) (group C), which prints a chi-square but no CI, and there it replaced the N-rule SE.
- (ii) All four pools are strongly heterogeneous (chi2 p < 1e-27; chi2/df 8.2 to 20.4). A fixed-effect SE understates the uncertainty of a mean under heterogeneity. That is a general point in the literature, e.g. Hedges & Vevea (1998) and Schmidt, Oh & Hayes (2009), cited from memory and not rechecked against those texts in this pass.

This option rests on that precedent and on the reconciler's extra note (0.0252, 0.0261, 0.0302, 0.0387), not on the reviewer votes.

**N rule.** It is (1 - r^2)/sqrt(N - 3). Grounds:
- (i) It is the literal V6 fallback: there is no usable CI and no printed SE.
- (ii) The four verified proposals proposed it, and all eight skeptic votes upheld it. On row 367 both skeptics said keeping the chi-square SE as a note was right; one gave as the reason that the paper's other rows are fixed-effect CIs. The second skeptic's best proposal on all four rows is the N-rule value. The first skeptic said only that the chi-square values check out arithmetically.
- (iii) Within this paper, the CIs of the mean that Table 2 does print are fixed-effect Fisher-z intervals with SE 1/sqrt(N - 3k), even for heterogeneous pools. Row 369 DN prints [.32, .41] (chi2 19.30, p < .001) and row 370 Partner norm prints [.46, .53] (chi2 67.70). These equal the fixed-effect CIs, [.326, .412] and [.467, .532], truncated to two decimals. On the r scale that fixed-effect SE is 0.008742, 0.009191, 0.010835 and 0.008852 for rows 367, 368, 371 and 372, within 0.6% of the N rule. So the paper's own SE of the mean is the fixed-effect one, and the N rule puts all six of its rows on that basis.

**How this differs from #8 D.** #8 called the chi-square SE "the SE of the mean in their method". That fits Sandberg & Conner, who state that they used the Hunter & Schmidt (1990) random-effects method on untransformed r (p. 592, PDF p. 4). It does not carry over directly here, for three reasons:
- Sheeran & Taylor's mean is a Fisher-z mean.
- They cite Hunter et al. as the explicit source only for the chi-square.
- Their table also prints genuine fixed-effect CIs, which V6 keeps.

What carries over from #8 D is the diagnosis and the formula, not the "their method" reason.

3) Convention. The estimate is a pooled correlation on the r scale that is not corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such; a mean Fisher z left on the z scale does not. Sheeran & Taylor's r+ is a back-transformed, uncorrected N-weighted mean Fisher z, so all six estimates (rows 367-372) already meet the convention and none changes.

All values were computed in R (build_i.R, facts_i.R). Old values were read as text from the current tpb.csv and checked against source_id and relation.

### I: Effect on other rows and on the summary

Carry-over: row 372 (PB_to_Int) is the founder for 4 later rows, McEachan et al. (2011) rows 210-213. Their `delta_se`, and row 372's own, changes from 0.150510204081633 to 0.038658 with the chi-square file, or to 0.008831 with the N-rule file. Rows 367, 368 and 371 anchor no rows. They are scored against Kim & Hunter (1993b), Van den Putte (1993) and Hausenblas et al. (1997), and those commitments do not change.

Effect on the TPB summary (commitment = "provided"; group I alone, on tpb.csv as it stands after #8):

| | Scored | CRPS | 95% coverage | Mean z | Mean z² | Skill CRPS | Skill log | Signed TQ |
|---|---|---|---|---|---|---|---|---|
| Current | 340 | .097 | .971 | -.229 | .892 | -.024 | -.257 | 23.925 |
| Chi-square SE (default file) | 340 | .097 | .971 | -.229 | .897 | -.024 | -.259 | 23.983 |
| N rule (alternative file) | 340 | .097 | .968 | -.230 | .906 | -.024 | -.258 | 23.983 |

Through the running heterogeneity estimate (tau), the z of 141 scored rows changes, in Att_to_Int (48), SN_to_Int (45), PBC_to_Int (44) and PB_to_Int (4):
- Chi-square SE: max |dz| is .252, and no row changes 95% coverage.
- N rule: max |dz| is .46, and Topa & Moriano (2010) row 452 (PBC_to_Int) leaves 95% coverage (z goes from -1.930 to -1.962).

Selected rows under the chi-square SE:
- Row 367: z goes from -0.91 to -1.14.
- Row 371: z goes from -0.23 to -0.25.
- McEachan rows 210-213: z goes from 0.78, 0.60, -0.11 and -0.52 to 1.03, 0.80, -0.14 and -0.69.

Applying either file also requires the usual README, fixture and test regeneration described in tools/apply-tpb-corrections.R.

### I: Alternatives

- New SEs: 0.008694, 0.009138, 0.010778, 0.008831. Rows 210-213 and 372 would get delta_se 0.008831.
- For: it is the literal V6 rule. It is the value the verified proposals proposed, all eight skeptic votes upheld it, and both skeptics on row 367 endorsed leaving the chi-square SE as a note. It is within 0.6% of the fixed-effect SE behind the CIs of the mean that Table 2 itself prints for rows 369 and 370, so all six rows of the paper would share one basis.
- Against: it departs from the formula #8 used in groups C and D. It is a fixed-effect SE for strongly heterogeneous pools. In the preview it moves Topa & Moriano (2010) row 452 out of 95% coverage, with max |dz| of .46.

(a2) **Exact fixed-effect SE of the paper's own Fisher-z CI**, (1 - r^2)/sqrt(N - 3k) = 0.008742, 0.009191, 0.010835, 0.008852. Not offered as a file: V6's fallback is the N rule, and the two differ by less than 0.6%.

(b) **Keep using the interval as a CI**, fixing only row 371's bound (se 0.137755). Not recommended: no reviewer supports it, and the SEs stay 4-17 times too large.

(c) **Apply the chi-square SE to all six rows**, including 369 and 370 (0.042701 and 0.044984), so the paper is consistent on the chi-square side. Not proposed: those two rows print genuine CIs of the mean, and V6 and #8 keep a genuine printed CI (Topa & Moriano's fixed-effect CIs were left unchanged).

### I: Not proposed

Checked and not changed:
- **Rows 369 (DN_to_Int) and 370 (PartnerNorm_to_Int).** These were checked for the same issue. Their intervals, [.32, .41] and [.46, .53], are CIs of the mean. The fixed-effect Fisher-z CIs, recomputed with SE 1/sqrt(N - 3k), are [.326, .412] and [.467, .532]; the printed bounds equal these truncated to two decimals. Credibility-type intervals would be [.209, .531] and [.254, .746], which do not fit. The stored se values 0.0229591836734694 and 0.0178571428571429 are width/3.92 under V6 and stay. Row 369 is a founder anchoring 1 row (Rivis & Sheeran 2003, row 303); row 370 anchors 0. Neither changes, so nothing carries over.

Not proposed, because the column is not in tpb.csv:
- **Row 371 CI upper bound, stored .67 against the printed .62.** Its only effect on tpb.csv was the se, which this group replaces.
- **SE_printed.** To be cleared in the unit record only.

No change needed:
- **Estimates.** None changes. All six match Table 2 and meet the convention.
- **Row 371 label.** PBC_to_Int is kept (see notes).

### I: Open questions

- SE basis: the chi-square SE (the default file, following #8 groups C and D) or the N rule (the alternative file, following V6, the verified proposals and the paper's own fixed-effect CIs)? Whichever is chosen, apply it to all four rows. Should the same choice hold for other papers in this round that print a chi-square but no usable CI?
- Group overlap: post/groups.json (written by post/groups.py) still lists Sheeran1999 row 371 under group C. draft-C has no change for row 371, but the entry should be removed so that row 371 appears only in group I.
- If the chi-square SE is chosen: rows 369 and 370 keep their printed fixed-effect CIs, as V6 does and as #8 did for Topa & Moriano, although their pools are heterogeneous (chi2 p < .001). Is that acceptable next to chi-square SEs for the other four rows of the same table? With the N rule the question does not arise.
- One checker detail, adopted with a correction. A checker wrote that the method section uses Hunter et al. (1982) 'only for the homogeneity chi-square'. In fact the sentence that defines r+ (p. 1656, PDF p. 33) cites both Hedges & Olkin (1985) and Hunter, Schmidt & Jackson (1982). However, the procedure it describes (N-weighted Fisher z, back-transformed) is the Hedges-Olkin one, and Hunter et al. is the explicit source only for the chi-square. The checker's substantive point stands and was adopted; the warrant states the citations exactly.

## Group K. Not the dataset statistic, and no replacement is printed

### K: Problem

Convention applied: the estimate in tpb.csv is a pooled correlation on the r scale that is NOT corrected for unreliability or range restriction. A back-transformed mean Fisher z counts as such. A mean Fisher z left on the z scale does not.

The 35 rows below fail this convention, fail the relation their label names, or lack an SE in the file on hand. None of the papers prints a conforming replacement. The corrections file cannot express the fix, because the apply script can change cells but cannot remove rows or add columns. So this group has no CSV rows. Each unit needs one of three decisions:
(1) keep as is, with a recorded caveat;
(2) remove from tpb.csv and keep a record in data-raw;
(3) keep, add a column marking the statistic type, and exclude the row from scoring by default. This changes the data format.

Founders, anchoring and scoring were computed from the current tpb.csv. "Anchors" means rows with the same relation whose anchor_source is this row's source. Scoring is per qtp(commitment = "provided"). The current summary has 340 scored rows. For each unit, "Reviewers on disposition" records what the two skeptics said about keeping, flagging, excluding or dropping the rows.

GUO ET AL. (2016), rows 100-109 (Att_to_SN, Att_to_PBC, SN_to_PBC, Att_to_Int, SN_to_Int, PBC_to_Int, Att_to_Beh, SN_to_Beh, PBC_to_Beh, Int_to_Beh)
- The only pooled values printed are labeled "Unattenuated r", in the Table 2 title and column (p. 39, PDF p. 3). Sec. 4.2 calls every pooled value unattenuated.
- The method is a Hunter-Schmidt psychometric meta-analysis using the construct reliabilities (secs. 2.2 and 3.1, p. 38, PDF p. 2). The Discussion (p. 40, PDF p. 4) says the reliability adjustment gave slightly higher effects than Armitage & Conner (2001).
- No observed mean r is printed anywhere.
- Reviewer caveat: whether a correction was actually applied cannot be verified. The values were computed in CMA 2.2 from r and N (sec. 3.1). The printed CIs reproduce fixed-effect Fisher-z intervals built from r and N (within .01), although the paper states random effects and I2 is 80-98%.
- Status: 10 of 10 statistic-type proposals confirmed, 2-0 each, at medium confidence.
- Reviewers on disposition: both skeptics favored flagging the values and keeping them, not removing them. On row 100, one wrote "Flagging and keeping .55 with a caveat matches the precedent of the user's Sheeran (2002) decision". The other read the Kim & Hunter decision as "flag, or replace if an observed value is printed", which here leaves only the flag. In #8 the decision was actually replacement, and a flag column was the alternative #8 recorded. The votes on rows 102-109 say to flag each value as the paper's claimed attenuation-corrected value.
- Founders: none. Rows anchored: 0.
- Scored: all 10, each with an SE from CI width/3.92. Their commitments come from Rivis & Sheeran 2003 (rows 100-102), Kim & Hunter 1993b (103), Van den Putte 1993 (104), Hausenblas et al. 1997 (105, 107, 108), Kim & Hunter 1993a (106) and Sheppard et al. 1988 (109).

ZHUANG ET AL. (2021), rows 509-519
- Method, p. 6 (PDF p. 6): each study r is corrected for reliability before pooling, r' = r/sqrt(rxx*ryy), following Hunter & Schmidt (1990). Page 8: the Fisher z of r' is pooled and back-transformed.
- Table 5 (p. 11) prints R with 95% intervals. No uncorrected pooled r is printed: Table 2 gives ranges only, and the sensitivity value 0.460 pools all relations.
- Status: 11 of 11 confirmed, 2-0 each, at high confidence.
- Reviewers on disposition: the proposal offered two choices, keeping the value with a corrected-statistic flag or excluding it under the observed-r convention. The skeptics confirmed the flag. One called the keep-or-exclude choice a policy call, not a factual error.
- Founders (8): rows 509 GPV_to_Int, 510 GPQ_to_Int, 511 GPR_to_Int, 513 PCE_to_Int, 514 EK_to_Int, 515 EC_to_Int, 516 GT_to_Int and 519 Col_to_Int. Each is the only row of its relation and anchors 0 rows, so none is ever scored or carries a commitment.
- Scored (3): row 512 PBC_to_Int (vs Hausenblas 1997, .436), row 517 Att_to_Int (vs Kim & Hunter 1993b, .65) and row 518 SN_to_Int (vs Van den Putte 1993, .42). Each compares a corrected value with an observed-r commitment. The z values are 0.18, -0.65 and 0.47.

GEIGER ET AL. (2019), rows 88-93
- The statistic conforms: a random-effects mean r (CMA v3, Fisher z back-transformed) with a 95% CI. The Table 1 Specific-level values (p. 87, PDF p. 11) match tpb.csv.
- The outcome does not conform. "Recycling" pools intention, self-reported behavior and observed behavior (secs. 2.3-2.4, p. 86, PDF p. 10). Multiple recycling indicators within a study were averaged into one r (sec. 2.4). So no row is a pure X-to-behavior correlation.
- The skeptics found intention-only studies at the specific level in Table 5 (pp. 82-85) for every predictor in rows 88-93. Examples: Botetzagias et al. (2015) for attitude, PBC, injunctive norm and personal norm; Nigbur et al. (2010) for descriptive norm and self-identity.
- No behavior-only value is printed. Fig. 3 (p. 91, PDF p. 15) shows bars only, pooled over specificity levels.
- Outcome-type moderator, p. 90 (PDF p. 14): intention r .41 (ks 30, ke 182), self-reported .28 (ks 70, ke 396), observed .13 (ks 9, ke 50), Q(2) = 165.67.
  - These figures pool all individual and contextual predictors, with the specific and general levels collapsed (sec. 2.5, p. 86). Each study's effects are kept separate by outcome type.
  - The ks total of 109 counts some studies more than once (91 studies in all, p. 86).
  - So they do not give the intention share of any Table 1 specific row, and the paper does not print that share.
- Per predictor (p. 90):
  - The outcome-type intervals did not overlap for attitudes, PBC and personal norms.
  - Injunctive norms explained intention better than either behavior type.
  - Descriptive norms and self-identity did not explain intention better than self-reported behavior, and no study linked either to observed behavior.
- Status: 6 of 6 confirmed, 2-0 each, at high confidence.
- Reviewers on disposition: on every row, both skeptics supported keeping the numbers with a mixed-outcome flag. One skeptic per row (both on row 90) said dropping the row is also supported.
- Founder: row 92 SelfId_to_Beh, the only row of its relation. It anchors 0 rows.
- Scored (5): row 88 Att_to_Beh (vs Kim & Hunter 1993a, .473), 89 DescNorm_to_Beh (vs Manning 2009, .34), 90 InjNorm_to_Beh (vs Manning 2009, .28), 91 PBC_to_Beh (vs Hausenblas 1997, .451) and 93 MoralNorm_to_Beh (vs Bednall 2013, .204).

LEONG ET AL. (2023), row 127 Int_to_Beh
- tpb.csv matches Table 3 (p. 1855, PDF p. 9): 0.46 [0.27, 0.62], Z 4.78, I2 97.21%, Q 429.54.
- The analysis behind it reused other data. Fig. 7(4) (p. 1870, PDF p. 24) has the same 13 study labels as the SN-intention panel 7(3). Two skeptics measured the plots independently. Points 3 and 5-13 coincide with the SN-intention values, and only points 1, 2 and 4 differ.
- Q(1 - I2) = 11.98, so 13 effects were pooled. Table 1 (reliability counts) and Table 8 give k 4 for Use Behavior, and Table 2 lists 8 BI-UB paths. None of these is 13.
- In Table 4, the Intention-Behavior pseudo R2, Q-between and p duplicate the attitude row.
- The MASEM input (Table 8, p. 1859, PDF p. 13) holds a different pooled value, r = 0.238, with no CI.
- Status: confirmed 2-0, at medium confidence.
- Reviewers on disposition: both skeptics favored keeping row 127 out of the primary analysis. One preferred that to a sensitivity run with 0.238, and the other allowed either. Neither addressed removing the row from the file.
- Not a founder, and it anchors 0 rows. It is scored against Sheppard 1988 (.53), with z = -0.48.

OUELLETTE & WOOD (1998), rows 273-275
- Source: p. 61 (PDF p. 8). The values come from counting analyses (Bushman 1994; Hedges & Olkin 1985) of significant past-behavior coefficients, in regressions that already contain other predictors.
- Row 273 (past behavior net of intention): 11 of 13 significant, r = .21, 95% CI 0.14/0.29.
- Row 274 (net of perceived control and intention): 6 of 6 significant, r = .88.
- Row 275 (net of attitude, subjective norm and intention): 4 of 4 significant, r = .85, from 1,265 participants.
- Footnote 6: when all studies agree, the estimate is Bayesian and no CIs are available.
- So these are vote-count estimates of partial effects, not pooled bivariate correlations. The .88 and .85 exceed every zero-order past behavior-future behavior r in the paper (.39 overall, Table 1).
- Row 273's printed CI is not in tpb.csv (its se is empty).
- Status: confirmed 2-0, at high confidence.
- Reviewers on disposition: both skeptics favored flagging the rows and keeping them out of pooled analyses.
- Founders: none (anchor_source is empty). Rows anchored: 0. Scored: none. They have no SE and no commitment, and each is the only row of its relation.

RICH ET AL. (2015), rows 282-285 (Att_to_Int, SN_to_Int, PBC_to_Int, Int_to_Adh)
- The statistic conforms: r+ corrected for sampling error only.
  - p. 12 (PDF p. 13), lines 273-276: r was chosen as a metric not previously corrected for artifacts.
  - p. 13 (PDF p. 14), lines 304-309: random-effects model, Fisher z transformation.
  - Abstract, p. 2 (PDF p. 3), lines 18-19: the averaged correlations were corrected for sampling error.
- What is missing is the SE. The PDF on file is the accepted manuscript: a repository cover plus 35 numbered pages, with none of Tables 1-3 or Figures 1-3.
- The text says a 95% CI was computed for each effect (p. 14, PDF p. 15, line 311). It gives r+ .51, .41 and .32, says the 95% CIs overlapped, and refers to Table 1 (p. 16, PDF p. 17, lines 366-374). Intention-behavior r+ = 0.28 appears only in the Discussion (p. 23, PDF p. 24, line 535).
- No CI, SE, k or per-relation N is printed. N = 3305 (p. 14, PDF p. 15, line 330) is the smallest N, which the paper used for the path model.
- Status: confirmed 2-0, at medium confidence.
- Reviewers on disposition: both skeptics said no SE can come from this PDF and that the version of record is needed. One noted that Table 1 holding the CI, k and N is inferred from the text, not seen.
- Founders: none. Rows anchored: 0. Scored: none.
- Rows 282-284 have commitments (Kim & Hunter 1993b .65, Van den Putte 1993 .42, Hausenblas 1997 .436) but no SE. Row 285 has neither, and it is the only Int_to_Adh row.

### K: Proposed fix

No cell changes (rows: []). Below are the options per unit, with their effect on the TPB summary. Summaries were computed with a scratch copy of the package on an in-memory copy of tpb.csv (options.R, combo.R, combo2.R). The current values are: 340 scored, mean CRPS .097, 95% coverage .971, mean z -.229, mean z2 .892, skill CRPS -.024, skill log -.257, signed TQ 23.93.

GUO 2016 (10 scored rows, no founders)
- (1) Keep with a caveat. The numbers do not change. Ten values that the paper itself calls attenuation-corrected stay scored against observed-r commitments: 6 have positive z and 4 negative. Their SEs (0.015-0.023) come from CIs that look fixed-effect. Both skeptics leaned toward this option, or toward a flag.
- (2) Remove. 330 scored, mean z -.248, mean z2 .891, coverage .970, skill log -.255, signed TQ 22.97. Nothing is carried over.
- (3) Add a column such as statistic = "r_disattenuated".
  - Excluded from scoring only (still evidence for the reference forecaster and tau): 330 scored, mean z -.247, mean z2 .904, skill log -.261, signed TQ 22.97.
  - Excluded entirely: the same numbers as (2).

ZHUANG 2021 (3 scored rows; 8 founders, each anchoring 0 rows)
- (1) Keep with a caveat. No change. Rows 512, 517 and 518 stay scored with estimates that are inflated by construction relative to the observed-r commitments they are compared with.
- (2) Remove all 11 rows. 337 scored, mean z -.231, mean z2 .898, signed TQ 23.55. The 8 founders affect no number.
- (3) Column. The same numbers either way.

GEIGER 2019 (5 scored rows; founder row 92 anchors 0)
- (1) Keep with a caveat recording that the outcome mixes intention with behavior. No change.
- (2) Remove rows 88-93. 335 scored, mean z -.234, mean z2 .898, skill log -.259, signed TQ 23.63.
- (3) Add an outcome-type column (for example outcome = "intention_and_behavior"), excluded by default.
  - Excluded from scoring only: mean z2 .900, skill log -.260.
  - Excluded entirely: the numbers in (2).

LEONG 2023 row 127 (scored, not a founder)
- (1) Keep with a caveat. No change. A value pooled mostly from SN-intention effects stays scored as Int_to_Beh. Both skeptics favored keeping the row out of the primary analysis, and this option does not do that.
- (2) Remove. 339 scored, mean z -.228, mean z2 .894, signed TQ 23.82.
- (3) Column. This is a source error, not a statistic type, so the column would have to be a general exclusion reason. The numbers are as in (2).

OUELLETTE 1998 rows 273-275 (inert: no SE, no commitment, single-row relations)
- (1) Keep. No number changes, but the file keeps rows that break its convention.
- (2) Remove. No number changes. The row count drops by 3.
- (3) Column, e.g. statistic = "vote_count_partial_r". This is the only option under which row 273's printed-CI SE could safely be recorded. Computed: adding SE 0.038265 to row 273 changes no summary number today.

RICH 2015 rows 282-285 (inert until an SE exists)
- (1) Keep, with a caveat that the PDF on file has no SE. No change.
- (2) Remove. No number changes, but this drops conforming data that the version of record can very likely complete.
- (3) Not applicable: the statistic conforms.

To complete Rich, the maintainer needs the version of record:
- Citation: Rich, A., Brandes, K., Mullan, B. A., & Hagger, M. S. (2015), "Theory of planned behavior and adherence in chronic illness: A meta-analysis", vol. 38, no. 4, pp. 673-688, doi:10.1007/s10865-015-9644-3. The PDF on file is the accepted manuscript from the Griffith repository, hdl.handle.net/10072/171886.
- What to read: Table 1, the overall averaged sample-corrected correlations r+.
- Why Table 1 very likely has what is needed: the accepted manuscript says a 95% CI was computed for each effect (p. 14, PDF p. 15, line 311). It refers the overall r+ values and their heterogeneity to Table 1 (p. 16, PDF p. 17, lines 366-374). So Table 1 very likely prints the 95% CI, k and N for attitude-intention (.41), subjective norm-intention (.32) and PBC-intention (.51).
- Whether Table 1 includes intention-adherence (.28) is unconfirmed. That value appears only in the Discussion (p. 23, PDF p. 24, line 535). It does fall inside the 0.22-0.51 range that the text attributes to Table 1 (line 367).
- SE: if a 95% CI is printed, use (upper - lower)/3.92. This goes into the `se` column through a later corrections file, which the apply script can express. If Table 1 prints an SE instead, use it when 0 < SE < 1. Otherwise use (1 - r^2)/sqrt(N - 3) with Table 1's per-relation N, never 3305.

### K: Recommendation

Remove, with a record in data-raw (option 2):
- Zhuang 2021, rows 509-519. The paper prints its correction formula, so by its own account the values fail the convention.
- Leong 2023, row 127. Ten of its 13 plotted inputs are SN-intention effects.
- Ouellette & Wood 1998, rows 273-275. These are vote-count estimates of partial effects, not pooled bivariate correlations.
- Guo 2016, rows 100-109. Removal is my inference, not a precedent, and it goes against both skeptics, who favored flagging the values and keeping them with a caveat. I still recommend removal for three reasons:
  - All 10 values are presented as corrected. In Sheeran (2002), only one input of the pool was corrected.
  - Keeping them scored compares corrected values with observed-r commitments.
  - A data-raw record keeps them restorable.
  Keeping Guo with a caveat (option 1) is a defensible alternative, because the correction cannot be verified. See the open questions.

Keep, with a recorded caveat (option 1):
- Geiger 2019, rows 88-93. The statistic is right, and the outcome mixes intention with behavior.
- Rich 2015, rows 282-285. The statistic is right, and the SE is missing from the file on hand. Obtain Table 1 of the version of record and add the SEs in a later corrections round.

Effect of the recommended set: 494 rows (from 519) and 326 scored (from 340). Mean CRPS .097 -> .098, coverage .971 -> .969, mean z -.229 -> -.249, mean z2 .892 -> .898, skill CRPS -.024 (unchanged), skill log -.257 -> -.255, signed TQ 23.93 -> 22.49.
- If Guo is kept with a caveat instead: 504 rows, 336 scored, mean CRPS .097, coverage .970, mean z -.230, mean z2 .900, skill log -.257, signed TQ 23.45.
- If Geiger 88-93 are also removed: 488 rows, 321 scored, mean z -.254, mean z2 .904, skill log -.257, signed TQ 22.19.

Option 3 is not recommended for this release. It is a data-format change: a new column, prepare-data.R mapping, data docs, a qtp() default and tests. It is not on the critical path. It is the mechanism the reviewers' "flag" wording points to (Guo, Zhuang, Ouellette), and it is the better long-run design. Option 2 with a data-raw record keeps every value restorable, so option 3 can still follow later.

### K: Warrant

Guo and Zhuang:
- By each paper's own account, the pooled values are attenuation-corrected, which fails the convention. Zhuang prints the correction formula (p. 6). Guo labels every value "Unattenuated r" (Table 2) and credits the reliability adjustment for its higher effects (p. 40).
- No precedent decides this case. #8 group C replaced corrected founders with the observed r that each paper printed. The alternative #8 recorded for group C was "keep the corrected values and flag them in a new column", not removal. Neither Guo nor Zhuang prints an observed r. So removing them is my inference from the convention, not an application of group C.
- Reviewers: both Guo skeptics favored flagging and keeping the values. One cited the Sheeran (2002) decision. The other read the Kim & Hunter rule as leaving only the flag. The Zhuang skeptics confirmed the flag and called the choice between keeping and excluding a policy call.
- Why I still recommend removal:
  - (a) Sheeran row 374 was kept because one corrected input sat in a pool of observed values (recomputed pool about .49-.50, against .53). In Guo and Zhuang every value is presented as corrected, so a caveat would describe the whole row, not a small part of it.
  - (b) Kept rows stay scored against observed-r commitments (Guo 10 rows, Zhuang 3). That is the mismatch #8 group C removed from the founders.
  - (c) Without a column, a flag can only be a caveat in the documentation, and the rows would still be scored.
  - (d) A data-raw record keeps the values restorable if option 3 is adopted later.
- That Guo's correction cannot be verified is the main argument for keeping it. But the CI check starts from the printed r. A fixed-effect interval built from the printed r and N would match whether or not that r is corrected. So the match shows only that the SE ignores the correction and the heterogeneity. It does not show that the point estimates are uncorrected, and no observed value exists to use instead.

Leong 2023:
- The 0.46 is a faithful transcription of a flawed analysis: 10 of its 13 plotted inputs are SN-intention effects.
- Both skeptics favored keeping row 127 out of the primary analysis. One preferred that to a sensitivity run with 0.238, and the other allowed either. Neither addressed removing the row from the file.
- Without an exclusion column, removal with a data-raw record is the only way the current tooling keeps the row out of the scored set. Option 3 would do the same and keep the row in the file.

Ouellette & Wood 1998:
- The rows are vote-count estimates of partial effects. Two of them are Bayesian all-significant values with no CI (footnote 6). None is a pooled bivariate correlation. The skeptics favored flagging the rows and keeping them out of pooled analyses.
- They are inert in every computation (computed), so removing them costs nothing and keeps tpb.csv to one statistic.

Geiger 2019:
- The statistic meets the convention. The problem is the outcome, which mixes intention with behavior.
- How much of each Table 1 specific row is intention is not printed. The p. 90 counts (ks 30/70/9) pool all individual and contextual predictors, with the levels collapsed, so they say nothing direct about rows 88-93.
- By analogy across issue types: the maintainer kept Sheeran row 374 with a caveat when its pool was only partly off-convention. Geiger's rows are partly off-relation rather than partly corrected, so this is an analogy, not a precedent.
- Removing the five scored rows moves the summary little: signed TQ 23.93 -> 23.63, mean z -.229 -> -.234, mean z2 .892 -> .898.
- Keeping them avoids splitting the unit from row 94 (PastBeh_to_Beh), which follows the same method and is a founder anchoring 3 rows. Its proposal was refuted. Both its skeptics proposed keeping .41 with a mixed-outcome flag, and one also allowed dropping it.
- The skeptics on rows 88-93 supported both keeping with a flag and dropping, so either choice is open. I recommend keeping.

Rich 2015:
- The statistic conforms: r+ corrected for sampling error only.
- The gap is an SE that Table 1 of the version of record very likely prints. The basis is the per-effect 95% CI statement (line 311) and the reference to Table 1 (lines 366-374). Once Table 1 is read, this becomes a normal se correction. For row 285 (intention-adherence), even that is unconfirmed.

All summary numbers above were computed, not estimated (options.R, combo.R, combo2.R).

### K: Effect on other rows and on the summary

Carry-over: none.
- The group has 9 founders: Zhuang rows 509, 510, 511, 513, 514, 515, 516 and 519, and Geiger row 92. Each is the only row of its relation in tpb.csv and anchors 0 rows (recomputed in combo2.R). So removing or flagging them changes no other row's commitment.
- No non-founder row in the group supplies a commitment.

Option 2 tooling (the apply script cannot remove rows):
- Add a record file, e.g. data-raw/tpb-removed.csv. It should hold each removed row verbatim, plus the reason, the evidence and the decision.
- Add a removal step, either as an extension of tools/apply-tpb-corrections.R or as a small separate script. The step can identify rows by source_id and relation and check the stored estimate, rather than rely on row numbers.
- Ordering: both corrections files address rows by number, and the apply script stops at the first mismatch.
  - Under the recommendation, removing rows 100-109 and 127 shifts the number of every later row that stays (395 rows). That includes Ouellette 261-272 (groups C and G) and every other round-2 cell change after row 100.
  - So every cell-change round (tpb-corrections.csv, then tpb-corrections-2.csv) must be applied before the removal step.
  - If Guo is kept, the first removed row is 127, and the same rule applies to the rows after it.
  - Removing rows 273-275 on its own would not shift rows 261-272.
- tools/prepare-data.R rebuilds tpb.csv from the original analysis table, so the rebuild sequence becomes: prepare-data, round 1, round 2, removal.

Regenerate in the same change:
- the README numbers and figures, and the regression fixture;
- the printed row and scored counts in the tests: 519 -> 494 rows and 340 -> 326 scored under the recommendation, or 504 rows and 336 scored if Guo is kept;
- the data-raw README entry.
Tests that read tests/testthat/fixtures/tpb-original.csv are unaffected.

Option 3 tooling, if chosen instead:
- a new tpb.csv column, mapped in prepare-data.R;
- documentation of the dataset;
- a default in qtp() or the data loader that skips non-conforming rows;
- tests.
It also needs a decision on whether flagged rows still serve as evidence for the reference forecaster and tau. Excluding the four units from scoring only gives mean z2 .912 and skill log -.261. Excluding them fully gives .898 and -.255.

Other groups:
- Groups C and G (Ouellette rows 261-272) are cell changes to the same source as rows 273-275. Removing 273-275 does not shift them. But they lie after rows 100-127, so under the recommendation they must be applied before the removal step, like every other round-2 change.
- If Rich's Table 1 is obtained, rows 282-284 become 3 more scored rows. Row 285 stays unscored as the only Int_to_Adh row.

### K: Alternatives

Guo 2016, rows 100-109: keep with a caveat (option 1).
- Both skeptics leaned this way, and one cited the Sheeran (2002) decision.
- Effect, with Zhuang, Leong and Ouellette still removed: 504 rows, 336 scored, mean z -.230, mean z2 .900, skill log -.257, signed TQ 23.45.
- Not recommended, for the reasons in the warrant. It is defensible, because the correction cannot be verified.

Leong row 127: replace 0.46 with Table 8's 0.238.
- With no CI, the N rule gives SE (1 - 0.238^2)/sqrt(1205 - 3) = 0.027210, a sampling-only SE. This could be written as a CSV cell change.
- Not proposed. 0.238 has no CI, and its pooling method is not stated.
- "1205 (4)" is the per-construct Use Behavior total that Table 8 repeats in every UB cell.
- Both skeptics favored keeping row 127 out of the primary analysis. One preferred that to a sensitivity run with 0.238, and the other allowed either.

Exclude from scoring by blanking delta and delta_se:
- This would apply to the scored non-founder rows (Guo 100-109, Leong 127, Zhuang 512/517/518, Geiger 88-91 and 93). It could be written as cell changes, and options.R previews it ("unscore").
- Not proposed. The output rules allow those columns only when a relabel makes a row its own founder.
- The rows would also remain evidence for the reference forecaster and tau, as in the scoring-only variant of option 3 (Guo alone: mean z2 .904, skill log -.261).

Guo and Zhuang: back-calculate an observed r by multiplying by sqrt(rxx*ryy). Not proposed: no per-relation reliabilities are printed, so the result would be our own computation, not a printed value.

Geiger: replace with the Fig. 3 behavior-only bars (for example, about .28 self-reported and .09 observed for attitude), or with the Table 4 combined values. Not proposed: the bars carry no printed numbers and pool specificity levels, and Table 4 still mixes outcomes.

Ouellette:
- Row 273: add SE 0.038265 = (0.29 - 0.14)/3.92 from its printed CI. Not proposed under options 1 or 2, because it would make an off-convention value usable as evidence. It belongs only with option 3.
- Row 275: the N rule with N 1,265 would give 0.007811. Both skeptics said it must not be used.

Rich: an SE from N = 3305. Not proposed: that is the path-model N (the smallest N across relations), not a per-relation N.

Option 3 as a general mechanism (a statistic or exclusion-reason column):
- It would cover all four excluded units and keep them in the installed data.
- It matches the reviewers' "flag" wording.
- It is the better long-run design if more off-convention sources are added later, but not for this release.

### K: Not proposed

- Geiger row 94, PastBeh_to_Beh.
  - It is a founder anchoring 3 rows: Nardi2019 row 245 (scored) and Ouellette1998 rows 261 and 267 (unscored, and dated 1998 against a 2019 founder).
  - Its mixed-outcome proposal was refuted 0-2. Both skeptics agreed the outcome is mixed. They rejected the claim that the pooled value overstates the behavior link (the self-reported bar, about .45, is above .41) and the claim that the anchored rows are later.
  - Both skeptics' best proposals were to keep .41 with a mixed-outcome flag. One also allowed dropping the row.
  - Row 94 is not in this group, and nothing here rests on that proposal.
- Geiger row 93, relabel MoralNorm_to_Beh -> PN_to_Beh. Refuted 0-2. It is a dataset-level MoralNorm/MN/PN taxonomy question, not a Geiger correction.
- Leong row 127, k 20 -> 13. Contested: 1 of 2 skeptics upheld it, and the other refuted NA in favor of 13. k is not a tpb.csv column.
- Leong row 127, replacement by 0.238 (see alternatives).
- Blanking delta and delta_se to exclude rows from scoring (see alternatives).
- Ouellette row 273 SE from its CI, and row 275 N-based SE (see alternatives).
- Any se_printed, k, N, theory_version or domain changes for these rows. Those columns are not in tpb.csv (see notes).

### K: Open questions

- Option 2 tooling: does the maintainer accept a data-raw removal record (e.g. data-raw/tpb-removed.csv) plus a removal step that runs after both correction rounds? Or is a statistic or exclusion-reason column (option 3) preferred despite the data-format change?
- Guo 2016: remove (the drafter's recommendation) or keep with a caveat (what both skeptics leaned toward, one citing the Sheeran 2002 decision)? The paper calls every value unattenuated, but the correction cannot be verified. Removal gives 494 rows and 326 scored (signed TQ 22.49, mean z -.249). Keeping Guo gives 504 rows and 336 scored (signed TQ 23.45, mean z -.230), with Zhuang, Leong and Ouellette removed in both cases.
- Zhuang 2021: the skeptics called keep-with-flag versus exclude a policy call. Does the maintainer accept exclusion here, where the correction formula is printed, even if Guo is kept?
- Geiger 2019: keep rows 88-93 with a caveat (recommended), or remove them? The skeptics supported both. If they are removed, row 94 (PastBeh_to_Beh) needs its own decision, because it is a founder anchoring Nardi2019 row 245 and Ouellette1998 rows 261 and 267, and its proposal was refuted on rationale.
- Rich 2015: obtain the version of record (doi:10.1007/s10865-015-9644-3), read Table 1, and add the paper to tools/papers-to-obtain.md. Separately, row 285 Int_to_Adh is the only row of its relation and can never be scored. Should it join Int_to_Beh? No verified proposal raises this, and the label review found that Int_to_Adh fits.
- If option 3 is chosen: should flagged rows still count as evidence for the reference forecaster and tau? Excluding the four units from scoring only gives mean z2 .912 and skill log -.261. Full exclusion gives .898 and -.255.

