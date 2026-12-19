# Subjective-norm labels of the TPB sheet: audit against the papers

*Status, 2026-12-19: decided and applied. On 2026-12-19 the maintainer accepted groups A to D as this page recommends. The draft became `data-raw/tpb-corrections-6.csv` (64 cells in 24 rows, every line accepted) and is applied; `data-raw/tpb-label-audit-21.csv` records every row in scope with the verdicts and flags. Row 476 and the Rivis & Sheeran (2003) subset rows were not decided and are unchanged. See "Decisions and what was applied" below; the rest of the page is the proposal as it was put to the maintainer (status of 2026-12-18: proposal, nothing applied). Issue #21, which continues issue #19 (`tools/data-labels-19.md`).*

## Summary

- **Scope.** Every row whose label has `SN`, `InjNorm` or `PartnerNorm` on either side: 119 rows from 47 sources. Five readers recorded every row from the papers, one proposer drew up eight proposals (S1 to S8), and three checks tested them: two readers who tried to refute them in the papers, and one who recomputed every number. The writer of this page then checked each refutation and finding against the page of the paper it names; "this page checked" below refers to that last check.
- **What the `SN` label holds.** Of the 77 rows under `SN_to_Int` and `SN_to_Beh`, 61 measure an injunctive norm, but only 22 of these rest on a statement of the paper; the other 39 are inferred from a definition. Ten rows pool injunctive with descriptive measures, five do not say, and one (Widman et al., 2025) may be a descriptive norm.
- **Groups in the draft file (each can be accepted or declined on its own):**
  - **A.** Injunctive norm into subjective norm, the merge L2 that issue 19 held back. It holds, as a choice under rule 1 of the issue-19 page, not as a statement of the papers.
  - **B.** The pooled-norm rows of Xiao & Wong (2020) set apart under `_PooledNorm`. It holds by a rule stated below.
  - **C.** `PBC_to_SN` into `SN_to_PBC`, one correlation filed under two directions. It holds; one row (Topa & Moriano, 2010) carries a flag.
  - **D.** Names left over from earlier merges (optional, naming only).
- **Choices not in the draft.** Row 476 (Widman et al., 2025) to `DescNorm_to_Beh` cannot be settled from the papers. The Rivis & Sheeran (2003) subset rows could move to `_TPB`; a rule speaks for that, but the move belongs with nine rows of which this audit covers four.
- **No change.** Flags only for the rows whose norm measure is mixed or not stated (S3), and caveats only for the two benchmarks (S8).
- **Effect of A to D together.** 115 labels, 338 rows scored, CRPS skill −.0238 (SE .0030) against −.0240 (.0030) now, signed TQ 22.76 against 22.99. No proposal changes the sign or the size class of the result.

## Decisions and what was applied

The question put to the maintainer on 2026-12-19 was: "Do you accept D1 and D2 for issue 16 and groups A to D for issue 21, as recommended?" The answer was: "Accept as recommended". Recorded in `tools/decisions-v0.1.0.md`.

- **A: applied, as a choice.** Rows 142, 144, 206 and 212 join `SN_to_Int` and `SN_to_Beh`; row 90 becomes `SN_to_Beh_PooledOutcome` and stays set apart. The merge is recorded as a choice under rule 1 of the issue-19 page, not as a statement of the papers: both papers treat the injunctive norm as one type of a wider subjective or perceived norm. The McEachan et al. (2016) caveat stands.
- **B: applied.** Rows 483, 485 and 487 (Xiao & Wong, 2020) are set apart under `Att_to_SN_PooledNorm`, `SN_to_PBC_PooledNorm` and `SN_to_Int_PooledNorm`, by the rule stated under B.
- **C: applied to all three rows.** Rows 43, 445 and 494 join `SN_to_PBC`, with Rivis & Sheeran (2003), .09, as benchmark. Row 445 (Topa & Moriano, 2010) carries the flag: how the paper scored perceived behavioral control is not stated, and this row alone roughly halves the z of eight `SN_to_PBC` rows. The polarity of its value is an open question.
- **D: applied.** The 13 renames, naming only.
- **Flags only.** The flags of S3 and S7 and the caveats of S8 are in the `proposal` column of `data-raw/tpb-label-audit-21.csv`, and its `verdict` column says what was applied on 2026-12-19. No label changes for them.
- **Correction asked for under S3.** The issue-19 page's statement that Sommestad et al. (2019) pool descriptive, injunctive and mixed measures is corrected there (`tools/data-labels-19.md`, L2).
- **How it was applied.** `tpb-corrections-6-draft.csv` was renamed `data-raw/tpb-corrections-6.csv`, every line marked `accept`, and applied with `Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-6.csv`, after the fifth file (issue #16, applied the same day). No other cell changed. Rebuilt from `tests/testthat/fixtures/tpb-original.csv` through all eight recorded steps, the sheet is identical to the committed one, and the two new files give the same sheet in either order.
- **Effect.** On the sheet before round 5, the four groups give the "A to D" line of the options table: 115 labels, 338 scored, coverage .964, CRPS skill −.0238 (.0030), signed TQ 22.757 (printed 22.76). With round 5 as well, the sheet gives 115 labels, 373 included, 338 scored, mean CRPS .0924, coverage .964, mean z −.257, CRPS skill −.0239 (SE .0030), log skill −.307 and signed TQ 22.623.
- **Still open.** Row 476 (Widman et al., 2025): left as `SN_to_Beh`; the papers cannot settle it. The Rivis & Sheeran (2003) subset rows: left under their plain labels, with the subset flag; the page recommends deciding it for all nine plain-labeled rows of that table at once (S7). Neither was decided on 2026-12-19. The value questions under "Found along the way" and the polarity of row 445 are not decided either.

## Terms

- **Label:** the `relation` value of a row, for example `SN_to_Int` (subjective norm with intention). `qtp()` groups rows by label.
- **Benchmark:** the earliest row of a label that has a standard error (on a tie in year, the first in the sheet). Its estimate is the commitment (`delta`, `delta_se`, `anchor_source`, `anchor_year`) that every later row of the label is tested against.
- **Scored:** a row that is tested against its benchmark. Its z is its distance from the benchmark in units of the predictive standard deviation, which includes the label's heterogeneity estimated from all its rows. So adding or removing a row can move the z of other rows although their benchmark does not change.
- **CRPS skill, coverage, signed TQ:** the summary of `qtp(tpb, commitment = "provided")`. CRPS skill below zero means the benchmarks forecast later estimates worse than the running meta-analysis; coverage is the share of scored rows inside their 95% interval; signed TQ is the signed total that `summary()` reports.
- **Paper states / inferred:** "paper states" means the paper says which kind of norm it pooled: it uses the word injunctive, gives a coding or inclusion rule, or prints the item. "Inferred" means the class is read from a definition in the paper's introduction, which does not by itself fix what the pooled studies measured.
- **Injunctive norm:** what others approve or think one should do. **Descriptive norm:** what others do. **Mixed:** a pool or measure that takes in both.
- **Set apart:** a row keeps its values and gets a label of its own (ending, for example, in `_PooledOutcome`), so it is its own benchmark and is not scored. **Flag:** a caveat recorded in the audit file; the label does not change.
- **Row numbers** count data rows of the 494-row sheet without the header, as `tools/apply-tpb-corrections.R` does.

## What was done

- **Reading.** Five readers each took a share of the 47 sources and recorded, for every row, the paper's term, where the value is printed, whether it matches the sheet, the kind of quantity, how the paper defines and measures the norm, and whether the label fits. Every row was recorded exactly once.
- **Proposal.** A proposer joined the five records, harmonized the norm classes, re-read the evidence for 33 rows, and computed the effect of each proposal. The other 86 rows rest on the readers' records.
- **Checks.** A first reader tried to refute S1 to S4 in the papers, a second S5 to S8, and a third recomputed every figure with its own script. This page checked each refutation and finding against the page it names (see "What the checks changed").
- **Evidence standard.** As in issue 19: a claim counts only if it rests on what the paper says, with page or table. Where a paper does not settle a case, it is presented as a choice.
- **Rules for joining labels** are those of the issue-19 page: (1) same predictor by name and definition, by kind of item, or by citation as a meta-analysis of the same relation; (2) same outcome; (3) same kind of quantity, a mean bivariate correlation over the review's main set of studies (a subgroup, a partial coefficient or a re-estimate on a subset is a different thing).

## What the SN labels hold today

`SN_to_Int` has 52 rows from 42 sources; `SN_to_Beh` has 25 rows from 18 sources.

| Norm kind | Basis | SN_to_Int | SN_to_Beh | Total |
|---|---|---|---|---|
| Injunctive | Paper states | 13 | 9 | 22 |
| Injunctive | Inferred from a should, approval or expectation definition | 17 | 4 | 21 |
| Injunctive | Inferred from a generic social-pressure definition only | 12 | 6 | 18 |
| Mixed | Paper states | 5 | 3 | 8 |
| Mixed | Inferred from the definition | 1 | 1 | 2 |
| Not stated | | 4 | 1 | 5 |
| Descriptive | Inferred | 0 | 1 | 1 |
| **All** | | **52** | **25** | **77** |

- **Paper states injunctive** (22 rows, 8 sources): Albarracín et al. (2001); Bednall et al. (2013); McEachan et al. (2011); Ouellette & Wood (1998); Rivis & Sheeran (2003); Scalco et al. (2017); Sheeran & Taylor (1999); Sheeran et al. (1999). For McEachan et al. (2011) the basis is a definition that names the norm injunctive, not a coding rule; the paper analyzed direct and belief-based measures together and did not code measures by kind of norm.
- **Inferred injunctive** (39 rows). The class rests on a definition in the introduction. Such definitions do not fix the measure: White et al. (2023, p. 2) define the subjective norm as perceived normative pressure, yet their method (p. 5) accepts injunctive or descriptive items; Starfelt Sutton et al. (2016) give a generic definition and code global and descriptive measures among their studies. The boundary between the two inferred classes rests on fine differences of wording.
- **Mixed, paper states** (8 rows): McDermott et al. (2015), row 149; Morren & Grinstein (2021), rows 219 and 224; Starfelt Sutton et al. (2016), rows 415 and 423; White et al. (2023), rows 460 and 470; Xiao & Wong (2020), row 487. **Mixed, inferred:** Conner et al. (2015), rows 67 and 72.
- **Not stated:** Lin & Roberts (2020), row 136; Nguyen et al. (2019), rows 239 and 242; Notani (1998), row 246; Sommestad et al. (2019), row 385.
- **Descriptive, inferred:** Widman et al. (2025), row 476 (see "Row 476" below).

**Kind of quantity.** `SN_to_Int`: 33 overall estimates; 13 moderator levels (McEachan et al., 2011, six; Somoray et al., 2024, five; Ouellette & Wood, 1998, two, without SE); 6 other (the Rivis & Sheeran k 14 subset; Rise et al., 2010, and Sandberg & Conner, 2008, over a self-identity and a regret review set; Conner et al., 2015, over studies that measured anticipated affect; Hagger & Hamilton, 2024, covariate-adjusted; Sommestad et al., 2019, a pooled table in a primary study's introduction). `SN_to_Beh`: 14 overall, 9 moderator levels, 2 other.

**Benchmarks.** `SN_to_Int`: Van den Putte (1993), .423 (row 457). `SN_to_Beh`: Hausenblas et al. (1997), .09 (row 12). `Att_to_SN` and `SN_to_PBC`: Rivis & Sheeran (2003), .44 and .09 (rows 294 and 297). `PBC_to_SN`: Bamberg & Möser (2007), .29 (row 43).

## Groups in the draft file

z values are for the group applied on its own unless a combination is named. "Holds" and "holds with a condition" are the verdicts of the checks, after this page's own reading of the pages they cite.

### A. Injunctive norm into subjective norm (L2 of issue 19)

- **Rows.** 142 and 206 from `InjNorm_to_Int` to `SN_to_Int`; 144 and 212 from `InjNorm_to_Beh` to `SN_to_Beh`. With them, row 90 (Geiger et al., 2019) is renamed `SN_to_Beh_PooledOutcome` and stays set apart.
- **Sources.** Manning (2009); McEachan et al. (2016).
- **What the papers say.** Manning (p. 651) distinguishes two types of subjective norm and says that within the TPB the subjective norm was originally conceived as an injunctive norm; he adds that Ajzen & Fishbein (2005) recommend measuring both types. McEachan et al. (2016, p. 593) describe the TPB subjective norm as perceptions of whether others think one should act, and in the subcomponent model treat perceived norm as made up of injunctive and descriptive norms; they report (pp. 593–594) that Cialdini et al. call the TPB norms injunctive, and that some authors treat the two kinds as indicators of one concept. So both papers treat the injunctive norm as one type of a wider subjective or perceived norm. Neither says that its injunctive estimate is the TPB subjective norm.
- **What the sheet holds.** Manning's .39 and .20 are the attenuated (uncorrected) values of Table 7 (p. 668); his main table prints the disattenuated .51 and .28 (Table 3, p. 667). His injunctive estimates rest on the samples coded injunctive or both (Table 1, p. 665: 142 injunctive, 2 descriptive, 19 both, 7 mixed and not analyzed, 2 unknown). McEachan et al. (2016) required an overall norm measure (k 35) or a belief-based one (k 7) besides the subcomponents (inclusion criterion 3, pp. 594–595), and their injunctive rows come from studies that also measured a descriptive norm; whether their injunctive measure is the same items as the overall one is not printed, because the code book is not published.
- **Verdict.** Holds with a condition: present the merge as a choice under rule 1, report the support as above, and record the McEachan caveat.
- **Effect.** 113 labels; 340 rows scored (+2); CRPS skill −.0243 (.0029); signed TQ 23.07. Manning .39 becomes a test against Van den Putte .423 (z −0.24); McEachan .389 moves from −0.04 to −0.24. Manning .20 becomes a test against Hausenblas .09 (+1.23); McEachan .22 moves from +0.78 to +1.44. Neither benchmark changes. No other row moves by more than .25.
- **Recommendation.** Apply, as a choice. Warrant: the maintainer's condition of 2026-12-18 (decide L2 once the subjective-norm labels are audited) is now met; by rule 1 the two papers' own descriptions of the TPB norm as injunctive support the same predictor; and the rows that fit the `SN` label least are `SN` rows (S3 below), not the injunctive rows. Against: the papers name the injunctive norm a subtype, and in McEachan et al. (2016) it sits beside a separate overall norm measure.

### B. Pooled descriptive and injunctive norm set apart (Xiao & Wong, 2020)

- **Rows.** 487 `SN_to_Int` to `SN_to_Int_PooledNorm`; 483 `Att_to_SN` to `Att_to_SN_PooledNorm`; 485 `SN_to_PBC` to `SN_to_PBC_PooledNorm`.
- **What the paper says.** Each study's norm items were coded descriptive (prevalence) or injunctive (approval), and each study classed pure descriptive, pure injunctive or mixed (p. 5134); where both kinds were reported separately, a sample-weighted average was taken (p. 5134). Table 4 (p. 5135, read on the page image) reports two levels for norm measurement: descriptive k 7 (norm–intention r .73) and both k 12 (r .52). There is no injunctive-only level, and the norm-measurement block sums to 19. Table 2 (p. 5135) gives all three pairs over the same 19 studies (N 5149). That no study used an injunctive norm alone is inferred from those counts; the paper does not say it in words.
- **Verdict.** Holds with a condition: the line between setting a row apart and flagging it must be a stated rule.
- **The rule.** A row is set apart when the paper's own counts show that its norm estimate rests on no injunctive-only study and that a stated share of it is descriptive only. Xiao & Wong meet it (0 of 19 injunctive only, 7 of 19 descriptive only). Starfelt Sutton et al. (13 of 23 samples injunctive only) and Morren & Grinstein (injunctive kept where both were measured) do not. White et al. (2023) print no shares, so the rule cannot be applied to them; their pool could be as mixed as Xiao & Wong's without the paper showing it.
- **Effect.** 118 labels; 335 rows scored (−3); CRPS skill −.0238 (.0030); signed TQ 22.67. Rows 487 (z +1.33), 483 (+0.81) and 485 (+1.42) are no longer scored. No benchmark changes. Row 487 alone: 116 labels, 337 scored, signed TQ 22.82.
- **Recommendation.** Set apart all three rows. Warrant: the rule above, applied by analogy with the `_PooledOutcome` rows of issue 19 (there an outcome was pooled, here a predictor). Replacing the value with the k 12 "both" level is not proposed: a moderator level is a different kind of quantity (rule 3). Keeping the rows with a flag is the alternative.

### C. One correlation under two directions (`PBC_to_SN` into `SN_to_PBC`)

- **Rows.** 43 (Bamberg & Möser, 2007, .29, now the `PBC_to_SN` benchmark), 445 (Topa & Moriano, 2010, −.13), 494 (Zaremohzzabieh et al., 2019, .412).
- **What the papers say.** Bamberg & Möser, Table 2 (p. 19): a symmetric matrix of pooled correlations, random effects below the diagonal; perceived behavioral control (PBC) with social norm .29. Topa & Moriano, Table 1 (p. 27): row PBC-SN, k 22, N 24,294, 95% CI −.14 to −.12. Zaremohzzabieh et al., Table 3 (p. 272): row PBC-SN, K 4, N 1181, r .412; the second checker matched it in the symmetric matrix of Table 4. The `SN_to_PBC` rows are zero-order correlations too. A correlation has no direction: the direction in the label is a convention of the sheet.
- **Verdict.** Holds for rows 43 and 494. Holds with a condition for row 445: how Topa & Moriano scored PBC is not stated. In the same table PBC correlates negatively with smoking intention and behavior and with attitude, and on p. 30 the authors call the negative PBC–smoking relation unclear. This is a question about the row's value, not its label, and it applies today too (the row is scored now, at z −0.99).
- **Effect.** 114 labels; 339 rows scored (+1); coverage .965; CRPS skill −.0235 (.0030); signed TQ 22.99. The three rows take Rivis & Sheeran (2003), .09, as benchmark: Bamberg .29 becomes a test (+0.55); Topa moves from −0.99 to −0.61; Zaremohzzabieh from +0.27 to +0.82. The z of eight `SN_to_PBC` rows roughly halves (for example Nguyen et al., row 237, +2.07 to +1.02; Li et al., row 125, +1.82 to +0.88). That halving comes from row 445 alone: its −.13 with an SE of .005 widens the label's heterogeneity. With row 445 left under `PBC_to_SN` (alone there, so unscored), no other row moves by more than .25, and rows 43 and 494 score +1.13 and +1.42 (338 scored, CRPS skill −.0248, signed TQ 23.01).
- **Recommendation.** Apply to all three rows and flag row 445. Warrant: rules 1 to 3 (same pair of constructs, same kind of quantity) and merge 1 of issue 19, where two labels differed only in form. Row 445 is a PBC–SN correlation by the paper's table, so its label follows the others; its polarity is an open value question. If the maintainer prefers to settle the polarity first, row 445 can stay under `PBC_to_SN` alone: its line in the draft then becomes a change of its four benchmark columns to its own values (Topa & Moriano, 2010; −.13; SE .00510204081632654).

### D. Names left over from earlier merges (optional)

- **Rows.** In scope: 298 `SN_to_DN` to `SN_to_DescNorm`; 310 `SN_to_AR` to `SN_to_AnticRegret`; 471 `SN_to_MN` to `SN_to_MoralNorm`. Outside scope, the sibling labels of the same reviews: 293 `DN_to_Int_TPB`, 296 `Att_to_DN`, 299 `PBC_to_DN`; 309 `Att_to_AR`, 311 `PBC_to_AR`; 303 `MN_to_Int_TPB`, 305 and 468 `Att_to_MN`, 306 `AA_to_MN`, 472 `PBC_to_MN`, each with `DescNorm`, `AnticRegret` or `MoralNorm` in place of the old abbreviation.
- **Support.** Merges 2, 5 and 9 of issue 19 renamed these constructs in the labels with intention and behavior; the intercorrelation labels kept the old names. The constructs match the papers for the three rows in scope (Rivis & Sheeran, 2003, Table 2, p. 226; Sandberg & Conner, 2008, Table 2, p. 597, whose regret measure is the one already under `AnticRegret_to_Int`; White et al., 2023, Table 1). The siblings outside scope were not reopened; the rename does not depend on them. Not renamed: `AAR_to_Int` and `AAR_to_Beh` (Conner et al., 2015, anticipated affective reactions, a different construct left unsettled by issue 19) and `AnticipatedRegret_to_Int` (Tang & Li, 2025, unsettled under L4).
- **Verdict.** Holds.
- **Effect.** None: every renamed label keeps all its rows. The figures equal those of the sheet as it is.
- **Recommendation.** Optional. No warrant beyond consistency of names.

## Choices not in the draft

### Row 476, Widman et al. (2025): `SN_to_Beh` or `DescNorm_to_Beh` (S4)

- **What the papers say.** Widman et al. (Table 1, p. 275) define "safer sex norms" as perceptions of peers' attitudes toward safer sex and of their condom use; the table note says the table and definitions are adapted from Sheeran et al. (1999) and Zimmerman et al. Table 1 has no other norm category except partner attitudes. Sheeran et al. (1999) keep three separate social-influence categories (Table 1, p. 92): subjective norm, descriptive norms (others' attitudes and/or their own condom use) and partner's attitude, and call the TRA subjective norm injunctive (p. 94). The per-study measures are in Widman's Supplement 1, which is not available.
- **Verdict.** Cannot be settled from the papers. Widman's one peer-norm category covers what Sheeran et al. split into two. Read with Sheeran et al.'s wide definition, the row is a descriptive norm; read with the narrower definition of the other `DescNorm_to_Beh` sources (what others do), the half about peers' attitudes is closer to an injunctive norm. Merge 4 of issue 19 rested on a one-to-one match of definitions; here the match is one to two. Issue 19 had the same evidence and left the row unsettled.
- **Effect if moved.** 115 labels; 338 scored; CRPS skill −.0240 (.0030); signed TQ 22.98. Row 476 is scored against Sheeran et al. (1999), .37 (row 363), at z −0.81 instead of against Hausenblas .09 at +1.34. The `DescNorm_to_Beh` benchmark does not change.
- **Recommendation.** None from the papers. Leaving the row with a flag, as issue 19 did with the same evidence, is the default; moving it rests on Sheeran et al.'s definition and should record that the row may also pool injunctive peer-norm measures. If moved, the five cells are: `relation` to `DescNorm_to_Beh`, `anchor_source` to Sheeran et al. (1999), `anchor_year` to 1999, `delta` to 0.37, `delta_se` to 0.0153061224489796.

### Rivis & Sheeran (2003): subset rows, plain label or `_TPB` (S7)

- **Rows.** 291 `SN_to_Int`, 294 `Att_to_SN` (benchmark), 297 `SN_to_PBC` (benchmark), 298 `SN_to_DN`.
- **What the paper says.** The review's one inclusion criterion is a reported correlation of descriptive norm with intention (p. 221, 21 tests). Its SN values come from a re-analysis of the studies that report correlations among all TPB variables and descriptive norm (p. 225; Table 2, p. 226: k 14, N 5810). The paper prints no SN value over its main set.
- **Verdict.** Holds with a condition. Both options are open, and a rule speaks for the move: rule 3 calls a subset re-estimate a different kind of quantity, and the issue-19 page defines `_TPB` as the re-estimate on the subset of a review's studies that report every TPB correlation. The proposal's comparison with Rise et al. (2010) and Sandberg & Conner (2008) does not hold: their SN values cover their main sets. For keeping: the paper has no main-set SN value that the subset value would differ from. Either way the two benchmarks rest only on studies selected for measuring a descriptive norm, which belongs next to them as a caveat.
- **Effect if moved.** 118 labels; 335 scored; CRPS skill −.0229 (.0031); signed TQ 22.93. The `Att_to_SN` benchmark moves to Bamberg & Möser (2007), .47, and the `SN_to_PBC` benchmark to Sandberg & Conner (2008), .23 (to Bamberg & Möser, .29, with group C). Seventeen rows scored before and after move by more than .25 (listed in the record); among them Nguyen et al., row 237, +2.07 to +1.42. Two `Att_to_SN` tests move by less: Starfelt Sutton et al., row 419, −1.54 to −1.76, and Zaremohzzabieh et al., row 492, −0.89 to −1.09.
- **Recommendation.** Decide it for all nine plain-labeled rows of the same subset table at once (rows 290–292 and 294–299, issue 19, "Found along the way"); five of them (`Att_to_Int`, `PBC_to_Int`, `Att_to_PBC`, `Att_to_DN`, `PBC_to_DN`) are outside this audit. Until then, keep the labels and record the subset caveat. Rule 3 is the warrant for moving; there is none for keeping beyond the lack of a main-set value.

## Flags only: rows whose norm measure is mixed or not stated (S3)

No paper shows its SN pool to be mainly non-injunctive, and none prints an injunctive-only value that could replace the mixed one, so no label changes. The flag records what each paper gives:

| Source | Rows | Basis | What the paper gives |
|---|---|---|---|
| McDermott et al. (2015) | 149 | Paper states | A small number of studies measured injunctive and descriptive norms separately; these were combined (ms pp. 7–8, two named as examples). The definition (ms p. 3) is approval-based. |
| Morren & Grinstein (2021) | 219, 224 | Paper states | Most studies measured an injunctive norm or both; where both were reported, only the injunctive norm was kept; one-factor composites possible; two articles measured descriptive norms only, fate not stated (p. 6). |
| Starfelt Sutton et al. (2016) | 415, 423; also 419, 422 | Paper states | Supplementary Table 1: 13 of 23 samples injunctive, 7 global (both components), 1 injunctive plus descriptive, 1 descriptive, 1 undetermined. This applies to the intention pool (k 23); the k 14 pools print no breakdown. |
| White et al. (2023) | 460, 470; also 465, 469, 471 | Paper states | Injunctive and/or descriptive items accepted (p. 5); no counts. |
| Conner et al. (2015) | 67, 72 | Inferred | Defined by the reactions and the behavior of important others (p. 642); the tests are not coded. |
| Lin & Roberts (2020); Nguyen et al. (2019); Notani (1998) | 136; 239, 242 (also 235, 237); 246 | Not stated | No definition found. |
| Sommestad et al. (2019) | 385 | Not stated | Uses the reasoned-action term "perceived norms" with a descriptive example item (p. 345); the statement about both kinds on p. 348 concerns the authors' own instrument; the 12 studies' measures are not described. |
| Riebl et al. (2015) | 273, 277 | Possible | In Table 1 the subjective-norm entry of one primary study reads descriptive norm; whether it entered the pool is not stated. |
| Cooke et al. (2016) | 75 | Possible | Correlations of several measures of one TPB construct were averaged (p. 153), and one included study separated subjective, descriptive and injunctive norms; whether a descriptive norm entered the SN cell is not stated. |
| Leong et al. (2023) | 116 | Possible | The definition takes in referents' advice and opinions and discussion in online communities (pp. 1849–1850); measures are not coded. |

- **Verdict.** Holds with a condition: the flag records the share where the paper gives it, as in the table, not one "mixed" class. McDermott et al. and Morren & Grinstein are mainly injunctive by their own stated rules.
- **Effect.** Flagging changes nothing. Sensitivity only, with the 14 `SN_to_Int` and `SN_to_Beh` rows of McDermott, Morren, Starfelt Sutton, White, Conner, Lin, Nguyen, Notani and Sommestad set apart (Riebl, Cooke and Leong not included): 129 labels; 327 scored (11 fewer: rows 219, 224 and 246 have no SE and were never scored); CRPS skill −.0239 (.0031); signed TQ 22.33.
- **Recommendation.** Keep the labels and record the flags in the audit file. Warrant: the evidence standard of issue 19, under which a case the papers do not settle is left alone. The issue-19 page's statement that Sommestad et al. pool descriptive, injunctive and mixed measures is not shown by the paper and should be corrected.

## The benchmark questions (S8)

- **`SN_to_Beh`: Hausenblas et al. (1997), row 12.** Table 2 (p. 42): effect size 0.18 (SD .09), 95% CI 0.01 to 0.35, fail-safe N 3 (against a critical effect of .10, p. 43), converted to r .09; 14 effect sizes (Table 1, p. 41); exercise studies only (p. 40). The subjective norm is defined as normative beliefs times motivation to comply (p. 38), injunctive by definition (inferred); the measures are not coded, and the paper notes that its operationalization has been questioned (p. 45). Repeated measures of the same sample were kept as separate effect sizes (p. 40: 31 studies gave 162), so the 14 need not be independent samples, and the sheet's SE treats them as if they were (that this applies to this cell is inferred). Downs & Hausenblas (2005, row 5) probably overlaps it (inferred, not stated).
- **`SN_to_Int`: Van den Putte (1993), row 457.** Table 3 (p. 18): norm–intention .423 over 57 groups and 9401 respondents, a review of the theory of reasoned action across many behavior domains. The SE of .0085 is computed from N and reflects sampling error only.
- **No earlier source.** The sheet has no `SN_to_Beh` row before 1997: Van den Putte's Table 3 has no norm–behavior cell, and Godin & Kok (1996) print none. No proposal makes an earlier source a benchmark.
- **Verdict.** Holds: both rows fit their labels by construct.
- **Sensitivity only.** With row 12 not the benchmark, `SN_to_Beh` is benchmarked on Sheeran et al. (1999), .26: 337 scored, coverage .979, CRPS skill −.0203 (.0033), signed TQ 23.21; 22 rows move by more than .25 (for example Scalco et al., row 329, +2.67 to +1.18; Nguyen et al., row 242, +3.10 to +1.57).
- **Recommendation.** No change; record the caveats next to the two benchmarks, as issue 19 did for its one-domain benchmarks. The sheet's rule makes the earliest estimate the benchmark, and nothing in the papers or the decisions licenses passing over it.

## Options

Computed with `qtp(tpb, commitment = "provided")`. Each variant re-anchors every label it touches on that label's earliest row with an SE (first in data order on a tie); this rule reproduces every label of the present sheet. Applying the draft file to a copy of the sheet with `tools/apply-tpb-corrections.R`'s own function gives exactly the A, B, C, D and A–D lines below, group by group and together.

| Variant | Labels | Included | Scored | Mean CRPS | Coverage | Mean z | CRPS skill (SE) | Log skill | Signed TQ |
|---|---|---|---|---|---|---|---|---|---|
| Sheet as it is | 115 | 373 | 338 | .0926 | .962 | −.234 | −.0240 (.0030) | −.304 | 22.99 |
| A (injunctive norm into SN) | 113 | 375 | 340 | .0927 | .962 | −.225 | −.0243 (.0029) | −.315 | 23.07 |
| B (Xiao & Wong set apart) | 118 | 370 | 335 | .0922 | .964 | −.254 | −.0238 (.0030) | −.303 | 22.67 |
| B, row 487 only | 116 | 372 | 337 | .0923 | .961 | −.243 | −.0240 (.0030) | −.304 | 22.82 |
| C (`PBC_to_SN` into `SN_to_PBC`) | 114 | 374 | 339 | .0925 | .965 | −.246 | −.0235 (.0030) | −.294 | 22.99 |
| C, row 445 left under `PBC_to_SN` | 115 | 373 | 338 | .0925 | .962 | −.224 | −.0248 (.0030) | −.311 | 23.01 |
| D (names) | 115 | 373 | 338 | .0926 | .962 | −.234 | −.0240 (.0030) | −.304 | 22.99 |
| **A to D: all groups that hold (the draft file)** | 115 | 373 | 338 | .0922 | .964 | −.253 | −.0238 (.0030) | −.307 | 22.76 |
| A to D, row 445 left under `PBC_to_SN` | 116 | 372 | 337 | .0921 | .961 | −.235 | −.0250 (.0030) | −.319 | 22.77 |
| A to D and row 476 moved | 115 | 373 | 338 | .0922 | .964 | −.261 | −.0237 (.0030) | −.304 | 22.75 |
| A to D and Rivis rows to `_TPB` | 118 | 370 | 335 | .0920 | .964 | −.284 | −.0233 (.0031) | −.313 | 22.72 |
| A to D and Rivis rows to `_TPB`, row 445 left | 119 | 369 | 334 | .0904 | .964 | −.279 | −.0233 (.0031) | −.312 | 22.80 |
| Row 476 moved, alone | 115 | 373 | 338 | .0926 | .962 | −.242 | −.0240 (.0030) | −.302 | 22.98 |
| Rivis rows to `_TPB`, alone | 118 | 370 | 335 | .0915 | .964 | −.267 | −.0229 (.0031) | −.299 | 22.93 |
| Sensitivity: 14 mixed or not-stated rows set apart | 129 | 359 | 327 | .0934 | .963 | −.260 | −.0239 (.0031) | −.296 | 22.33 |
| Sensitivity: A to D and the same 14 rows | 129 | 359 | 327 | .0930 | .966 | −.279 | −.0238 (.0031) | −.299 | 22.10 |
| Sensitivity: row 12 not the benchmark | 116 | 372 | 337 | .0888 | .979 | −.353 | −.0203 (.0033) | −.237 | 23.21 |
| Sensitivity: A to D and row 12 not the benchmark | 116 | 372 | 337 | .0881 | .982 | −.389 | −.0198 (.0034) | −.230 | 23.00 |
| Context: 20 SN moderator-level rows unscored | 137 | 351 | 318 | .0940 | .965 | −.283 | −.0235 (.0031) | −.284 | 22.03 |

**Rows whose benchmark or scored status changes under A to D:**
- 142 Manning .39: not scored before; now against Van den Putte .423, z −0.27. 206 McEachan (2016) .389: −0.04 against Manning .39; now −0.28 against .423.
- 144 Manning .20: not scored before; now against Hausenblas .09, z +1.23. 212 McEachan (2016) .22: +0.78 against Manning .20; now +1.44 against .09.
- 43 Bamberg & Möser .29: the `PBC_to_SN` benchmark; now against Rivis & Sheeran .09, z +0.53. 445 Topa & Moriano −.13: −0.99 against .29; now −0.59 against .09. 494 Zaremohzzabieh .412: +0.27 against .29; now +0.80 against .09.
- 483, 485 and 487 Xiao & Wong (z +0.81, +1.42, +1.33): no longer scored.

**Scored rows whose benchmark is unchanged but whose z moves by more than .25 under A to D.** `SN_to_PBC`, all because row 445 joins the label: 110 Han & Stoel +1.20 to +0.56; 125 Li +1.82 to +0.86; 237 Nguyen +2.07 to +0.99; 321 Sandberg & Conner +0.76 to +0.37; 324 Scalco +0.83 to +0.40; 422 Starfelt Sutton +1.52 to +0.72; 469 White +1.46 to +0.69. `SN_to_Int`: 437 Topa & Moriano −1.59 to −1.86, because row 487 (.61) leaves the label.

No choice changes the sign or the size class of the CRPS skill.

## Found along the way

These are not label questions; nothing follows from them here.

- **Moderator levels under plain labels.** McEachan et al. (2011), 12 rows; Somoray et al. (2024), 8; Ouellette & Wood (1998), 2. This is the design decision that issue 19 left open. The overall means these papers print are not in the sheet (McEachan et al., 2011, Table 1: SN with intention .40 and with behavior .21, true-score correlations; Somoray et al., Table 2: SN with intention .41, k 76, and with behavior .31, k 16).
- **Kind of quantity.** Row 101 (Hagger & Hamilton, 2024) is a covariate-adjusted pooled correlation. Row 329 (Scalco et al., 2017) is mostly past behavior (1 of 6 studies prospective). Row 362 (Sheeran et al., 1999) is half cross-sectional (Table 9, p. 121: longitudinal .16, cross-sectional .28). Row 425 (Tang & Li, 2025) may pool intention with behavior and should be decided with the Tang rows of issue 19. Rows 226 and 232 (Nardi et al., 2019) and 132 (Limbu et al., 2022) include converted regression coefficients or odds ratios. For Manning (2009), rows 142 and 144, the paper does not explain whether the attenuated column of Table 7 includes the point-biserial step of its method (pp. 659–660).
- **Values.** Row 354 (Sheeran & Taylor, 1999): the SE of .026 does not match the printed 95% CI of .15 to .69. Row 237 (Nguyen et al., 2019): the printed SN–PBC row duplicates the attitude–PBC row. Rows 235–242 (Nguyen et al.) and 246 (Notani) hold the hyperbolic tangent of the printed value. Lin & Roberts (2020) print two CIs for row 136. Rows 333 and 339 (Schlaegel & Koenig, 2013) are in the pending fifth corrections file (value changes, no label change); the draft touches neither.
- **Printed estimates the sheet does not hold.** Albarracín et al. (2001, Table 3): norm with attitude .4372 (k 59) and norm with PBC .2691 (k 40). Both are earlier than Rivis & Sheeran (2003) and would become the `Att_to_SN` and `SN_to_PBC` benchmarks if added. Notani (1998) prints SN with attitude, PBC and behavior. Others that would not move a benchmark: Trafimow et al. (2002) SN–behavior .27; Hagger & Hamilton (2024) SN–behavior .378; Conner et al. (2015) SN with instrumental attitude .310 and with PBC .259; Manning (2009) injunctive norm with attitude .35 and with PBC .23.

## What was not checked

- **Rows no one re-read.** The proposer re-read the evidence for 33 rows. The two refuting readers opened, in addition, the sources of S3 and S5 to S8 and a keyword scan of the remaining inferred-injunctive sources. Rows that rest on one reader's record alone include Downs & Hausenblas (5), Andrew et al. (21), Armitage & Conner (28, 31), Godin & Kok (96), Hagger & Hamilton (101), Han & Stoel (106–110), Li et al. (121–127), Limbu et al. (132), Nardi et al. (226, 232), Rich et al. (269), Rise et al. (281–287), Sandberg & Conner (313–321), Tang & Li (425), Trafimow et al. (447), Van den Putte's `NB_to_SN` (455), Albarracín et al. (15, 17), Ouellette & Wood (253, 259) and the `PartnerNorm` rows.
- **Not available to anyone:** Widman et al. (2025), Supplement 1 (per-study norm measures); White et al. (2023), S1 and S2 tables; McDermott et al. (2015), Supplementary File 3; McEachan et al. (2016), code book; McEachan et al. (2011), study list; Hagger & Hamilton (2024), unadjusted matrix; Rich et al. (2015), Tables 1–3 (the copy is the accepted manuscript without tables). McDermott et al. and Starfelt Sutton et al. were read in manuscript versions, so their page numbers are manuscript pages. Every source PDF in scope was found.
- **Not settled by any paper:** how Topa & Moriano (2010) scored PBC; whether Cooke et al. (2016) averaged a descriptive norm into SN; per-study SN items of Hausenblas et al. (1997), Van den Putte (1993), Rivis & Sheeran (2003), Leong et al. (2023) and Schlaegel & Koenig (2013).
- **Read in the text layer only, not on a page image:** Manning's tables; the Bamberg & Möser cell by the second checker (the proposer read it on the page image); the White et al. SN–moral norm cell (matched by the order of the N and k columns); Zaremohzzabieh et al., Table 3, whose text layer is misaligned (this page did not see Table 4, through which the second checker confirmed the value); Riebl et al., Table 1, whose columns are scrambled in the text layer.
- **Pages this page did not open itself.** It checked in the papers the passages behind A, B, C, row 476, the Rivis subset, the S3 table (except Conner et al., Lin & Roberts, Notani and Nguyen et al.), the repeated-measures caveat (Hausenblas et al., p. 40) and the class corrections. The other page references come from the readers, the proposer or the checkers, among them Hausenblas et al., pp. 38, 41–43 and 45; Van den Putte, pp. 17–18; McDermott et al., ms p. 3; Conner et al., p. 642; Sandberg & Conner, pp. 592 and 597; Manning, Table 1 and pp. 659–660; and Sheeran et al. (1999), Table 9.
- **Settings.** All figures use the package defaults (holdout by source, heterogeneity by relation, cumulative reference). No other setting was run.

## What the checks changed

- **A (L2).** The proposal said that both papers state the TPB subjective norm to be injunctive and that eight sources say so outright. The papers treat the injunctive norm as one type of a wider norm; what they state is that the TPB norm was originally injunctive (Manning) or is called injunctive by Cialdini et al. (McEachan et al., 2016). The merge is therefore presented as a choice under rule 1, and the McEachan caveat is added. The makeup of the `SN` label is reported with the 39 inferred rows apart from the 22 where the paper states it.
- **B.** The line between setting apart and flagging is now a stated rule.
- **S3.** The flag records each paper's share instead of one "mixed" class; Starfelt Sutton et al.'s count of 13 of 23, which the proposer had not repeated, was confirmed by the first checker and on this page, both on the page images. The sensitivity drops 11 scored rows, not 14, because three of the 14 have no SE. Riebl et al.'s evidence is the subjective-norm entry of one study in Table 1. Cooke et al. (2016) and Leong et al. (2023) were added as possible cases.
- **Row 476 (S4).** The proposal recommended the move with medium confidence. The first checker showed that the papers cannot settle it (one category of Widman et al. covers two of Sheeran et al.), and this page confirmed both tables. It is withdrawn as a recommendation and presented as a choice; it is not in the draft file.
- **C (S5).** The proposal attributed the halved z values of eight `SN_to_PBC` rows to re-estimating the heterogeneity in general. The second checker showed, and this page's run confirms, that row 445 alone causes them. Row 445 now carries a flag, and the option of leaving it apart is given with its figures. Zaremohzzabieh et al.'s direction, which the proposer had not checked, was confirmed by the second checker.
- **D (S6).** The list of sibling labels lacked `DN_to_Int_TPB` and `MN_to_Int_TPB`; both are added.
- **Rivis & Sheeran (S7).** The proposal said that no rule warrants the move. Rule 3 and the `_TPB` definition do; the comparison with Rise et al. and Sandberg & Conner does not hold. The proposal also called the 17 rows that move by more than .25 "all `Att_to_SN` and `SN_to_PBC` tests"; two tests, rows 419 and 492, move by less, and row 419 was the proposal's own example. The subset caveat on the two benchmarks is added.
- **Benchmarks (S8).** The repeated-measures caveat for Hausenblas et al. (1997) is added.
- **Numbers.** Every figure of the proposal was reproduced independently. Two cells were misrounded: the coverage of the proposal's recommended set (0.964497, printed .965) and the mean z of that set with the row-12 sensitivity (−0.39048, printed −.391). The recommended set itself changed: it was A, B, C and the move of row 476; it is now A to D without that move.
- **Tally.** Schlaegel & Koenig (2013), rows 333 and 339, define the subjective norm by normative beliefs and related social pressure (pp. 292–293), a generic definition; they move between the two inferred classes (`SN_to_Int` should-or-approval 18 to 17, generic 11 to 12). The proposal named Rise et al. (2010) as an example of the generic class, but the record places their rows in the should-or-approval class. It said Van den Putte and Bamberg & Möser were checked on the readers' page images and Riebl et al. on its own; the record says the reverse. It said every sheet estimate matched the paper; for Nguyen et al. (rows 235–242) the sheet holds the hyperbolic tangent of the printed value.

## How it would be applied

*As proposed on 2026-12-18; for what was done, see "Decisions and what was applied".*

`data-raw/tpb-corrections-6-draft.csv` follows the layout of `data-raw/tpb-corrections-4.csv`: one line per changed cell, with the row number in the 494-row sheet, the label before the change, the old and new value, the reason and the evidence, and an empty `decision` column. It sets labels and the four benchmark columns only (`anchor_source`, `anchor_year`, `delta`, `delta_se`); no estimate or SE changes. Groups: A, 21 cells in 5 rows; B, 15 cells in 3 rows; C, 15 cells in 3 rows; D, 13 cells in 13 rows. Each group is independent of the others: applied alone or together, the result equals the matching line of the options table. All cells of one row are in one group, as the script requires. No touched row is in `data-raw/tpb-se-checked.csv`, and none is in the pending fifth file, so the step can run after the fourth file, in either order with the fifth, and before the checked rows. If accepted, rename the file to `tpb-corrections-6.csv`, mark each line, and run `Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-6.csv`; then update the README figures, the regression fixture and the printed counts of the tests, as for the fourth file. Copy `tpb-label-audit-21.csv` to `data-raw/` with the flags of S3, S7 and S8 in its `proposal` column.
