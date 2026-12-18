# Relation labels of the TPB sheet: audit against the papers, and a proposal

*Status, 2026-12-18: a proposal. Nothing in `inst/extdata/tpb.csv` has been changed. The maintainer decides each group below. Issue #19.*

## Why

`qtp()` groups the rows of the sheet by their `relation` label. The earliest row of a label that has a standard error becomes that relation's benchmark, and later rows from other sources are scored against it. The labels were coined when the data were coded, not taken from the papers. If one relation is spread over two labels, it has two benchmarks and some of its tests are never scored. If one label holds two different things, estimates are scored against the wrong benchmark.

A check on 2026-12-11 found several constructs under more than one label. This page reports an audit of those labels against the source papers.

## What was done

- **Seven families of labels** were audited: descriptive norm, moral norm, past behavior, anticipated regret and affect, self-efficacy and control, self-identity, and the components of attitude. Together they cover 115 source-by-label records.
- **Two independent readings.** For each family one reader went through every source paper and recorded what the paper calls the predictor, how it defines and measures it, where the sheet's value is printed, and what kind of estimate it is. A second reader, who was asked to refute the first, then checked every proposed merge and non-merge in the papers.
- **Evidence standard.** A claim counts only if it rests on what the paper says, with page or table. Where a paper does not settle a case, the case is listed as unsettled and left alone.
- **Record.** `data-raw/tpb-label-audit.csv` has one line per source and label: the paper's term, where the value is printed, the kind of estimate and the reader's confidence.

### When two labels denote the same relation

1. **Same predictor.** The papers name and define the construct the same way, or measure it with the same kind of items, or the later paper cites the earlier one as a meta-analysis of the same relation.
2. **Same outcome:** intention, or behavior.
3. **Same kind of quantity:** a mean bivariate correlation over the review's main set of studies. A subgroup or moderator level, a partial coefficient, or a re-estimate on a subset is a different thing. A correction for unreliability or a fixed- instead of a random-effects mean is not (the sheet already mixes those within labels), but it is recorded.

### What could not be read

Several papers keep their coding rules or study lists in supplements that are not with the PDFs (Bednall et al., 2013; Cooke et al., 2016; McEachan et al., 2011, 2016; White et al., 2023; Widman et al., 2025). The copy of Brewer et al. (2016) is the accepted manuscript, without its tables. Tang and Li (2025) define none of their added constructs. Item wording was therefore often unavailable, and several judgments rest on the construct's name and definition only. Those are marked below.

## The proposal

z values below are for each merge applied on its own, with the package's default settings. A z of exactly ±1.00 is what the default gives when a relation has one benchmark and one test, because the heterogeneity is then estimated from those two rows.

### L1. Eighteen merges that both readers support. Recommended: accept

| | Labels joined | Label kept | Benchmark after the merge | Rows that change | What decides it |
|---|---|---|---|---|---|
| 1 | `PBC_to_int` (row 274) | `PBC_to_Int` | Hausenblas et al. (1997), .44 (unchanged) | Riebl et al. (2015), .46, is now scored (z +0.06). | A typing error in the label. |
| 2 | `DN_to_Int` | `DescNorm_to_Int` | Sheeran & Taylor (1999), .37 (row 355). It was Manning (2009), .30, for the `DescNorm` rows. | Manning (2009), .30, becomes a test (z −0.54). Bednall .17 (−1.55), McEachan (2016) .35 (−0.15) and Tang .51 (+0.98) are scored against .37 instead of .30. | Sheeran & Taylor (p. 1628) and Rivis & Sheeran (2003, p. 219) define the descriptive norm in the same words. Manning (pp. 651, 681) and McEachan et al. (2016, p. 594) cite Rivis & Sheeran as a meta-analysis of this relation. |
| 3 | `DN_to_Beh` | `DescNorm_to_Beh` | Sheeran et al. (1999), .37 (row 363). It was Manning (2009), .26. | Manning .26 becomes a test (−0.56). Bednall .03 (−1.77), McEachan (2016) .27 (−0.55) and Geiger .33 (−0.20) are scored against .37. | Same definition as in the two papers above (Sheeran et al., Table 1, p. 92). The later reviews define it as what others do. No citation link, so confidence is medium. |
| 4 | `PartnerAtt_to_Beh` | `PartnerNorm_to_Beh` | Sheeran et al. (1999), .30 (row 364) | Widman et al. (2025), .25, is now scored (−0.73). | Widman et al. (Table 1, p. 275) define the variable as Sheeran et al. do and say their definitions are adapted from that review. |
| 5 | `MN_to_Int`, `PN_to_Int` | `MoralNorm_to_Int` | Bamberg & Möser (2007), .59 (row 40). `MN_to_Int` had Rivis et al. (2009), .47. | Rivis .47 becomes a test (−1.21). White et al. (2023), .54, is scored against .59 instead of .47 (−0.51). Morren & Grinstein (2021) has no SE and enters the absolute error only. | Rivis et al. (p. 2986) treat moral norm, perceived moral obligation and personal norm as one construct and searched on all three. Bamberg & Möser (p. 15), Morren & Grinstein (p. 3) and White et al. (pp. 3, 15) say the same or cite the others. |
| 6 | `MN_to_Beh`, `PN_to_Beh` | `MoralNorm_to_Beh` | Bednall et al. (2013), .19 (row 51; unchanged) | White et al. (2023), .24, is now scored (+0.33). Morren & Grinstein has no SE. | Same construct evidence. Medium confidence: Geiger's row 93, already under this label, has a pooled outcome (see below). |
| 7 | `PB_to_Int` | `PastBeh_to_Int` | Sheeran & Taylor (1999), .37 (row 358). `PastBeh_to_Int` had Nardi et al. (2019), .29. | Nardi .29 becomes a test (−0.39). | All sources mean earlier performance of the same behavior (Sheeran & Taylor, p. 1629; McEachan et al., 2011, Table 2; Ouellette & Wood, pp. 59–60; Nardi et al., Table II). By name and kind of measure, not by citation. |
| 8 | `PB_to_Beh` | `PastBeh_to_Beh` | Sheeran et al. (1999), .36 (row 366). `PastBeh_to_Beh` had Geiger et al. (2019), .41. | Geiger .41 becomes a test (+0.32). Nardi .34 is scored against .36 instead of .41 (−0.11). | As for intention (Sheeran et al., Table 1, p. 92; McEachan et al., 2011, Table 2). |
| 9 | `AR_to_Int`, `Regret_to_Int` | `AnticRegret_to_Int` | Sandberg & Conner (2008), .47 (row 307) | Bednall .55 (+1.11) and Brewer et al. (2016) .50 (+0.88) are now scored. Before, each of the three labels had one row and none was scored. | All three papers call the construct anticipated regret and pool measures built on a regret item (Sandberg & Conner, p. 592; Brewer et al. name the 2008 review as their predecessor; Bednall et al., p. 87). |
| 10 | `AR_to_Beh`, `Regret_to_Beh` | `AnticRegret_to_Beh` | Sandberg & Conner (2008), .28 (row 308) | Bednall .25 (−0.33) and Brewer .29 (+0.19) are now scored. | Same predictor. Medium: Brewer's behavior pool mixes cross-sectional and prospective designs. |
| 11 | `Autonomy_to_Int` | `PC_to_Int` | Trafimow et al. (2002), .27 (row 450) | McEachan et al. (2016), .27, is now scored (−0.01). | McEachan et al. (2016, p. 594) define autonomy as control over the behavior, say earlier work called it perceived control, and cite Trafimow et al. for it. |
| 12 | `Autonomy_to_Beh` | `PC_to_Beh` | Trafimow et al. (2002), .27 (row 452) | McEachan .19 is now scored (−0.28). | Same passages. |
| 13 | `SelfEff_to_Beh` | `SE_to_Beh` | Sheeran et al. (1999), .25 (row 365) | McAnally & Hagger (2023), .24, is now scored (−0.13). | Same name and definition: confidence in being able to perform the behavior. |
| 14 | `Capacity_to_Int` | `SE_to_Int` | Bednall et al. (2013), .63 (row 56) | McEachan (2016) .60 is now scored (−0.31). | McEachan et al. (2016, pp. 594, 608) say capacity is what earlier reviews called self-efficacy and cite earlier self-efficacy estimates as estimates of it. Medium: capacity also takes in ease-or-difficulty items. |
| 15 | `Capacity_to_Beh` | `SE_to_Beh` | Sheeran et al. (1999), .25 (row 365) | McEachan (2016) .39 is now scored (+1.04). | Same passages. The benchmark itself pools confidence and ease-or-difficulty measures (Sheeran et al., footnote 3, p. 94). |
| 16 | `RoleIdentity_to_Int` | `SI_to_Int` | Rise et al. (2010), .47 (row 279) | Bednall .50 is now scored (+0.71). | Both define the construct as the place of the behavior in the person's self-concept (Rise et al., p. 1087, with blood donors as an example; Bednall et al., pp. 86–87). Medium: neither cites the other. |
| 17 | `ExpAtt_to_Int` | `AffAtt_to_Int` | Conner et al. (2015), .40 (row 65) | McEachan (2016) .55 is now scored (+1.00). | McEachan et al. (2016, p. 593) use experiential and affective as two names for one component and cite Conner et al. as an earlier meta-analysis of it. |
| 18 | `ExpAtt_to_Beh` | `AffAtt_to_Beh` | Conner et al. (2015), .27 (row 70) | McEachan (2016) .30 is now scored (+1.00). | Same passages. |

### L2. Injunctive norm into subjective norm. Recommended: accept, with the note

| Labels joined | Label kept | Benchmark after | Rows that change |
|---|---|---|---|
| `InjNorm_to_Int` | `SN_to_Int` | Van den Putte (1993), .42 (unchanged) | Manning (2009), .39, becomes a test (z −0.24). McEachan et al. (2016), .39, is scored against .42 instead of .39 (−0.24). |
| `InjNorm_to_Beh` | `SN_to_Beh` | Hausenblas et al. (1997), .09 (unchanged) | Manning .20 becomes a test (+1.18). McEachan (2016) .22 (+1.38) and Geiger .33 (+2.49) are scored against .09 instead of .20. |

- **For.** Manning (p. 651) and McEachan et al. (2016, pp. 593–594) both say that the subjective norm of the theory is an injunctive norm. Manning's injunctive estimate rests on 160 of his 172 TPB samples, that is, on the ordinary norm measure of those studies. His attitude and perceived-control rows are already in the sheet under the plain labels. Both readers support the merge.
- **Note.** It rests on the definitions only. The first reader also argued from a list of earlier meta-analyses in Manning (p. 681); the second reader showed that the list uses "subjective norm" for both kinds of norm, so it does not count. The merge adds rows to two core relations, and Geiger's pooled-outcome row then meets an exercise-only benchmark of .09.

### L3. One row under another construct's label. Recommended: relabel

- **Row 477, Widman et al. (2025), `PBC_to_Beh`, .22.** The paper calls the variable safer-sex self-efficacy and presents itself as an update of Sheeran et al. (1999), whose matching row (365) is `SE_to_Beh`. As `SE_to_Beh` it would be scored against .25 (z −0.29 with the other changes applied) instead of the perceived-control benchmark of .45 (z −0.66).

### L4. Leave apart: the papers do not settle these

| Labels | Why unsettled |
|---|---|
| `PastBehavior_to_Int`, `AnticipatedRegret_to_Int`, `SelfEfficacy_to_Int`, `SelfIdentity_to_Int` (Tang & Li, 2025; rows 430–433) | The spelling differs from the label of the other sources and nothing else in the name does. But the paper defines none of the four constructs, and its Table 1 may pool intention with behavior (see "Tang and Li" below). The same doubt holds for the Tang rows that are already scored, so these four should be decided with them, not before. |
| `SelfId_to_Int` (Nardi et al., 2019; row 229) with `SI_to_Int` | The name is all there is: no definition, items or study list, and the estimate may include converted regression coefficients. |
| `AAR_to_Int` (Conner et al., 2015) with `AA_to_Int` (Rivis et al., 2009), or with the regret labels | Conner et al. define a broad construct, anticipated affective reactions, but say that most of their studies measured regret. The paper does not list the measure of each test. |
| `PD_to_Int`, `PD_to_Beh` (Trafimow et al., 2002) with the self-efficacy labels | Perceived difficulty is defined like capacity, but measured with easy-or-difficult items that other reviews class under perceived control. For intention the merge would move the benchmark from 2013 to 2002. |
| Row 476, Widman et al. (2025), `SN_to_Beh` ("safer sex norms") | Defined as peers' attitudes and peers' condom use, which is the descriptive norm of the review it updates. Whether the samples measured what peers do, what they approve, or both is in a supplement that could not be read. |
| Row 357, Sheeran & Taylor (1999), `PBC_to_Int` | The paper names the category self-efficacy and declares perceived control a synonym. Whether it belongs under `SE` or `PBC` is a choice, not a fact in the paper. |

Labels that both readers say must stay apart: descriptive from injunctive norm; partner norm from the other norms; anticipated affect from affective attitude (the papers abbreviate both as AA); instrumental from affective attitude, and both from overall attitude; perceived control from capacity or self-efficacy; perceived desirability, feasibility and propensity to act (entrepreneurship model) from everything else; and each `_TPB` label from its plain label (rows 293, 302 and 303 are re-estimates on the subset of a review's studies that report every TPB correlation).

### Effect on the results

Computed with `qtp(tpb, commitment = "provided")` after setting each merged relation's benchmark to its earliest row with a standard error.

| | Labels | Rows included | Rows scored | Mean CRPS | Coverage | Mean z | CRPS skill (SE) | Log skill | Signed TQ |
|---|---|---|---|---|---|---|---|---|---|
| Sheet as it is | 131 | 357 | 324 | .095 | .966 | −.229 | −.025 (.003) | −.317 | 21.92 |
| L1 | 109 | 379 | 344 | .093 | .962 | −.230 | −.024 (.003) | −.306 | 23.33 |
| L1 and L2 | 107 | 381 | 346 | .093 | .960 | −.221 | −.025 (.003) | −.319 | 23.39 |
| L1, L2 and L3 | 107 | 381 | 346 | .093 | .960 | −.219 | −.024 (.003) | −.316 | 23.41 |
| Every merge on this page, settled or not | 99 | 389 | 354 | .094 | .961 | −.221 | −.024 (.003) | −.311 | 23.83 |

The conclusion does not depend on any of these choices: the benchmarks still overpredict later effects and still forecast them worse than the running meta-analysis.

## Found along the way

These are not label questions and no change is proposed here. Each is recorded because it bears on how the sheet should be read.

- **Rows that are levels of a moderator sit under plain labels.** The original coding file marks 99 of the present rows as subgroup estimates: McEachan et al. (2011), 50 rows by type of behavior; Somoray et al. (2024), 27; Ouellette & Wood (1998), 12 (the two levels of one moderator; no SEs, so not scored); Han & Stoel (2017), 6; Li et al. (2019), 4. The sheet does not carry that mark, and 87 of these rows are scored, 27% of all scored rows. Other subgroup rows (25 rows under 24 suffixed `Int_to_Beh_*` labels) are kept apart, and all but one of them are unscored, so the treatment is not uniform. Without the 99 rows, 237 rows are scored, the CRPS skill is −.023 (SE .003), coverage is .975 and the signed TQ is 15.72: the conclusion stands either way. Whether to restore the mark as a column, and whether subgroup rows should count as tests, is a design decision for the maintainer.
- **Geiger et al. (2019), rows 88–94.** The outcome in every row is recycling pooled over intention, self-reported and observed behavior, at the paper's "specific" level. Rows 88–93 were kept with a caveat on 2026-12-11. Merges 3 and 8 change what rows 89 and 94 are scored against, and merge 8 turns row 94 from a benchmark into a test.
- **Tang and Li (2025), rows 424–435.** The title of the paper's Table 1 covers intention and behavior together, and the method says one combined correlation was formed when a study had several outcome measures. Table 2 and the text call the same relations "…–intention". The number of effects for attitude (117) exceeds the number of included papers (85). So the outcome of the eleven rows labeled `_to_Int` is not established. Five of them are scored now.
- **Rivis & Sheeran (2003).** Six rows (290–292, 294, 295, 297) come from the same subset table as the suffixed `DN_to_Int_TPB` row but carry plain labels.
- **Perceived control and autonomy.** Three binge-drinking studies enter Cooke et al. (2016) with a negative sign and McEachan et al. (2016) with the sign reversed. After merges 11 and 12 one label holds both.
- **Benchmarks from one domain.** After the merges, the benchmarks for descriptive norm, past behavior and self-efficacy with behavior come from two 1999 reviews of condom use, while the tests come from many domains. This follows the sheet's design (the earliest estimate is the benchmark) but belongs next to the merge.
- **Standard errors that look too small.** Rows 65 and 70 (Conner et al., 2015) carry SEs of about .011 computed from N, where the paper's own intervals for like cells imply .03 to .04. Row 279 (Rise et al., 2010) has .008, where the spread of its 40 tests suggests about .03. All three are benchmarks, and merges 16 to 18 score more rows against them. (Both figures are the second reader's arithmetic, not statements in the papers.)
- **Estimates the sources print that the sheet does not hold.** Among them: past behavior with intention and with behavior in Albarracín et al. (2001, Table 3); moral norm with behavior in Bamberg & Möser (2007); entrepreneurial self-efficacy with intention in Schlaegel & Koenig (2013); perceived desirability and feasibility with intention in Zaremohzzabieh et al. (2019). Adding rows is outside this audit.

## If accepted

The accepted groups would be applied as a fourth recorded step (`data-raw/tpb-corrections-4.csv`, through `tools/apply-tpb-corrections.R`), which sets the label and the benchmark columns of each affected row. The README numbers, the figures, the regression snapshot and the tests would be regenerated, and a second reader would reconcile every changed cell, as for the earlier rounds.
