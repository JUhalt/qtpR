# TPB data corrections, round 5: full re-reading of ten papers (issue 16)

**Decided and applied 2027-01-01, the remaining entries of `tools/data-open-decisions.md`.** Of this page: every open question is settled or decided, except how perceived control was scored in Topa & Moriano (2010) (TM-P). The answers of the maintainer are quoted in those entries and in `tools/decisions-v0.1.0.md`. The sheet now has 556 rows, 211 labels (46 with scored rows) and 319 scored rows; figures on this page belong to the sheet of their date.

**Decided and applied 2026-12-19, Part 1 of `tools/data-open-decisions.md`.** Asked "Do you accept the twelve Part 1 recommendations, and want me to merge pull request 28 into main once its CI checks pass?", the maintainer answered "Yes" (`tools/decisions-v0.1.0.md`; the entries are those of Part 1 of `tools/data-open-decisions.md`). Of this page, that decided: Sheeran (2002) row 360 and Manning (2009) rows 141, 144 and 145 stay as documented exceptions with their caveats (Li et al., 2019, was not part of the question and is not decided); the N note of question 11 (rows 307 and 308) and the notes of question 13 on the Q degrees of freedom and Figure 2 (Topa & Moriano) are recorded as notes, with no value change. The records are in `data-raw/tpb-reextraction-2026-12-18.csv` (rows 307, 308, 360, 436 to 445) and, for Manning, `data-raw/tpb-reextraction-2026-12-11.csv`. No value and no score changed. Not decided: the wording of row 360's caveat; whether Manning's attenuated column includes the point-biserial step; whether a value should change once Figure 2 or pp. 592 and 596 are read; D3; row 337's SE; Li et al. (2019); questions 3, 9, 12, 14, 18 (row 359) and 19.

**Re-based 2026-12-19 on the 501-row sheet.** Nothing on this page has been decided since the decision recorded below (D1 and D2). The additions of issue 22 (groups C, D and E, `data-raw/tpb-additions-22.csv`) appended rows 495 to 501 to the sheet and added a column `moderator_level`; no existing row changed its number. The sheet now has 501 rows, 380 included and 345 scored, 35 labels with scored rows, CRPS skill −.023070 (SE .003156), coverage .959420 and signed TQ 23.079815, all with the default holdout. The figures further down the page were computed on the 494-row sheet and are kept as the record of that state; this note gives the figures of the present sheet for what is still open. None of the seven new rows belongs to a relation of the Schlaegel & Koenig (2013) rows, so no statement about those rows changed.

*How the figures below were computed.* A scratch script, not in the repository, applies each option to a copy of `inst/extdata/tpb.csv`, re-anchors every label by the sheet's benchmark rule (the earliest row of a label with an SE is the benchmark, the first in data order on a tie; this rule reproduces every anchor of the present sheet) and runs `qtp(tpb, commitment = "provided")`. For the drafted lines, `tools/apply-tpb-corrections.R` accepts every line in `preview`, and its `apply` step, run on a copy of the sheet with the lines marked in a copy of the file, gives exactly the same sheet as the script. The sheet itself was not changed.

*What is still not decided, on the 501-row sheet.* "Effect" gives rows; scored rows; labels with scored rows; CRPS skill (SE); coverage; signed TQ; and the rows whose z (the standardized distance of a row from its commitment) changes by more than .25 or that enter or leave the scored set.

| Point | Option | Effect on the 501-row sheet | Draft line |
|---|---|---|---|
| D3, row 336 (perceived feasibility with intention) | Keep rc .41, SE .03 | 501; 345; 35; −.023070 (.003156); .959420; 23.079815 (the sheet) | none needed |
| | Table 6, observed r .33, SE .024146 | identical to the sheet; no row's z changes | `data-raw/tpb-corrections-5-deferred.csv`, two lines, decision empty; `preview` accepts both |
| | Table 9, observed r .37, SE .024667 (rule ii) or .023352 (rule ii-b) | identical to the sheet; no row's z changes | not drafted: it is an alternative to the deferred lines for the same two cells |
| Row 337, SE (question 1) | Keep .023333 (from the .03 of Table 5; applied with D2) | the sheet | none needed |
| | .015556 (from the .02 of Table 7) | identical to the sheet; no row's z changes | `data-raw/tpb-corrections-8-draft.csv`, group B, one line, decision empty |
| All of the above together with row 476 of issue 21 (`tools/data-labels-21.md`) | D3 Table 6, row 337 .015556, row 476 moved | 501; 345; 35; −.023023 (.003156); .959420; 23.077063; row 476 +1.39 to −0.81; no other row moves by more than .25 | the deferred file and `data-raw/tpb-corrections-8-draft.csv` |

Both D3 and the SE of row 337 still change no score, because each row is its own commitment and the only row of its relation, so `qtp()` excludes it as a founding source. On the warrant: the page records none for D3 (see D3 below), and for row 337 it records only that both printed intervals fit .03 better than .02 (notes on the 12 rows). No rule of the repository and no simulation of this project says which of two printed models or two printed SEs to take. A stated rule of the sheet for that case would give a warrant; a simulation cannot, because neither row is scored.

*The question about other sources that hold corrected estimates* (Sheeran (2002) row 360; Manning (2009) rows 141, 144 and 145; Li et al. (2019) rows 117 to 120) is still not decided. The page gives no replacement value for any of these rows, so nothing is drafted. Keeping them as documented exceptions changes nothing. For scale only, and not as a proposal, the rows were also set apart (given labels of their own, so that they are not scored):

*Decided later on 2026-12-19 (Part 1 of `tools/data-open-decisions.md`, entries 16-360 and 16-MAN): row 360 and rows 141, 144 and 145 stay as documented exceptions. The wording of row 360's caveat, the point-biserial question and Li et al. (2019) are not decided.*

| Sensitivity, not proposed | Effect on the 501-row sheet |
|---|---|
| Row 360 set apart | 501; 344; 35; −.023177 (.003185); .959302; 22.939365; row 360 leaves the scored set (z 0.00); no row moves by more than .25 |
| Rows 141, 144, 145 set apart | 501; 342; 35; −.022867 (.003180); .959064; 22.934805; rows 141 (−0.63), 144 (+1.23) and 145 (−0.53) leave; no other row moves by more than .25 |
| Rows 117 to 120 set apart | 501; 341; 35; −.022737 (.003180); .961877; 22.941258; rows 117 (−0.89), 118 (−0.38), 119 (−2.19) and 120 (−0.64) leave; no other row moves by more than .25 |
| All eight set apart | 501; 337; 35; −.022636 (.003236); .961424; 22.655798; the eight rows leave; no other row moves by more than .25 |

What would settle it: for row 360, the version of record of Sheeran (2002), Table 1, which no check has seen (question 18); for rows 141, 144 and 145, a passage of Manning (2009) saying whether the point-biserial step is in the stored values; for Li et al. (2019), a passage of its methods on any correction. Row 144 is also one of the injunctive-norm rows that issue 21 joined to subjective norm; rows 117 to 120 are marked in the `moderator_level` column since the decision of 2026-12-19 on issue 22 (item 5 of the maintainer's answer, which applied the flags of item 1 of `tools/data-design-22.md`). *2027-01-01:* the published chapter (Table 1.1, p. 4) was read and prints the same line; the caveat of row 360 stands (`tools/data-open-decisions.md`, 16-360-W). Manning's text does not settle the point-biserial step (16-MAN-PB, closed). Li et al. describe zero-order correlations only (16-LI).

*The questions of the table "The 19 questions and their status" that are still open*: 3 (label part), 9, 11 (N note), 12, 13 (Q degrees of freedom and Figure 2), 14 (N 2,692), 18 (row 359, and the observation on row 360) and 19. None gives a definite value, so nothing is drafted for them. On the 501-row sheet: setting row 359 apart changes nothing (it is the only row of its label); setting Hausenblas et al. (1997) row 6 apart (question 12) gives 344 scored, CRPS skill −.023085 (.003171), coverage .959302, signed TQ 22.966637, with no other row moving by more than .25; setting Kim & Hunter (1993a) row 111 apart (question 19), the `Att_to_Beh` benchmark, makes row 11 (Hausenblas et al., 1997, .387) the benchmark and gives 344 scored, −.020732 (.002745), .959302, 23.242956, with 22 rows moving by more than .25. These are sensitivities, not proposals. For question 3, issue 22 (`tools/data-design-22.md`, item 4) now also records the missing self-efficacy–intention estimate as a test that was not drafted.

**Status, 2026-12-19: D1 and D2 decided and applied; D3 deferred.** The maintainer accepted D1 and D2 as recommended on 2026-12-19. The eleven rows of group A are applied through `data-raw/tpb-corrections-5.csv`; row 336 (D3) is not, and keeps its stored values. See "Decisions and what was applied" below. The rest of the page is the proposal as it was put to the maintainer.

- 111 rows of ten papers were re-read in full from the papers by two independent readers and an adjudicator.
- 99 rows are confirmed as stored. No value in them changes.
- The 12 rows of one paper, Schlaegel & Koenig (2013), store a mean correlation corrected for unreliability. A change to the observed mean correlation that the paper also prints is proposed (24 cells).
- The effect is small. Only three of the 12 rows are scored. Their z scores fall by .33 to .49. The signed theory-quality total falls from 22.986 to 22.852. Coverage and the direction of every headline result stay the same.
- Asked of the maintainer: D1, whether to make the change; D2, which standard-error rule to use if so; D3, which table to use for row 336.

"Current" on this page means the sheet as it stood when the page was written: 494 rows, 373 of them included and 338 scored. Since the additions of issue 22 the sheet has 501 rows, 380 included and 345 scored (see the re-based note at the top). Row numbers count data rows without the header, as `tools/apply-tpb-corrections.R` does.

## Decisions and what was applied

The question put to the maintainer on 2026-12-19 was: "Do you accept D1 and D2 for issue 16 and groups A to D for issue 21, as recommended?" The answer was: "Accept as recommended". Recorded in `tools/decisions-v0.1.0.md`.

- **D1: yes.** Rows 332–335 and 337–343 of Schlaegel & Koenig (2013) now store the observed mean correlation that the paper prints in Tables 4, 6 and 9 instead of rc.
- **D2: rule (ii).** Their SE is the printed SE times r / rc, the values in the table of the 12 rows above. The values in the file were checked against this rule before applying. Row 337's SE is computed from the .03 that Table 5 prints, as the file proposed; Table 7 prints .02 (question 1), and that choice was not put to the maintainer on its own.
- **D3: deferred.** It was not part of the question. Row 336 keeps rc .41 and SE .03, so this one row of the paper still stores a corrected value and its SE follows the old convention. Its two lines (group B) are kept, with the `decision` column empty, in `data-raw/tpb-corrections-5-deferred.csv`, and are not part of the rebuild. Applying it later changes no headline number, because the row is excluded as a founding source.
- **How it was applied.** `data-raw/tpb-corrections-5.csv` holds the 22 cells of group A, each marked `accept`, and was applied with `Rscript tools/apply-tpb-corrections.R apply --file=data-raw/tpb-corrections-5.csv`. Rows 335 and 337–343 are their own commitment, so their `delta` and `delta_se` took the new values (16 more cells). No other cell changed. The step runs after the fourth file; the sixth file (issue #21) follows it, and either order gives the same sheet. Rebuilt from `tests/testthat/fixtures/tpb-original.csv` through all eight recorded steps, the sheet is identical to the committed one. `data-raw/tpb-reextraction-2026-12-18.csv` marks the eleven rows `applied` and row 336 `deferred`.
- **Effect.** As the D1 table says: on the sheet as it was, signed TQ 22.986 to 22.852, mean z −.234 to −.237, mean z² .862 to .867; scored rows (338), coverage (.962) and CRPS skill (−.024) unchanged at three decimals. With the subjective-norm changes of the same day (issue #21) as well, the sheet gives 338 scored rows, mean CRPS .0924, coverage .964, mean z −.257, CRPS skill −.0239 (SE .0030), log skill −.307 and signed TQ 22.623.
- **Still open.** D3 (row 336). The question in "Other sources holding corrected estimates" (whether Sheeran (2002) row 360, Manning (2009) rows 141, 144 and 145, and Li et al. (2019) stay as documented exceptions) was not put to the maintainer. The new questions in "The 19 questions and their status" (3, 9, 12, 19, and the new parts of 11, 13, 14 and 18) are not decided.
- *Later on 2026-12-19 (Part 1 of `tools/data-open-decisions.md`): rows 360, 141, 144 and 145 stay as documented exceptions, and the new parts of questions 11 and 13 are recorded as notes; see the note at the top. The rest of this bullet is still open.*

## Terms

- **rc**: the paper's *corrected mean correlation*. It is weighted by sample size and corrected for the unreliability of both measures (notes to its Tables 2, 5 and 7).
- **Observed r**: the sample-size-weighted mean correlation before that correction. The paper prints it below the diagonal of its correlation matrices (Tables 4, 6 and 9). It has no SE or interval.
- **SE**: the standard error of a pooled estimate.
- **Commitment**: the value and SE that a row is tested against (`delta`, `delta_se`), taken from an earlier paper (`anchor_source`).
- **Scored**: the row has a commitment from another paper with an SE, and `qtp()` compares it with that commitment. A row whose commitment is its own value is *excluded* as a founding source and is not scored.
- **z**: the standardized difference between a row's estimate and its commitment.
- **Signed TQ**: the variance-scaled signed theory quality. It is the sum, over included rows, of each row's signed and variance-scaled hypothesis quality.
- **CRPS**: the continuous ranked probability score of the commitment's predictive distribution (lower is better). **Coverage** is the share of scored estimates inside the 95% predictive interval. **Skill** compares the commitment with the running meta-analysis of the earlier estimates. A positive value means the commitment predicts better. Its SE is clustered by source.
- **Q** and **I²**: the paper's heterogeneity statistics. I² is the share of variation between studies that is not due to sampling error.

## What is to be decided

All numbers in this section come from `qtp(tpb, commitment = "provided")`. They were computed with the package loaded from a scratch copy of the repository and with the changes applied in memory to the current sheet. The proposal's run and an independent run of the numbers check agree exactly. The SE rules in D2 were scored by `data-raw/tpb-corrections-5-se-rules.R` (output in `data-raw/tpb-corrections-5-se-rules.txt`).

### D1. Should the 12 Schlaegel & Koenig (2013) rows move from rc to the observed r?

| Option | Included | Scored | Mean CRPS | Coverage | Mean z | Mean z² | CRPS skill (SE) | Log skill (SE) | Signed TQ | z of rows 332 / 333 / 334 |
|---|---|---|---|---|---|---|---|---|---|---|
| No: keep rc (current sheet) | 373 | 338 | .092615 | .961538 | −.233703 | .862263 | −.024001 (.002995) | −.304438 (.037218) | 22.985994 | −1.204 / −.439 / .344 |
| Yes: observed r, SE as proposed (rule ii in D2) | 373 | 338 | .092814 | .961538 | −.237352 | .867396 | −.024082 (.003013) | −.304598 (.037399) | 22.852018 | −1.647 / −.933 / .010 |
| Change | 0 | 0 | +.000199 | 0 | −.003648 | +.005133 | −.000081 | −.000160 | −.133976 | −.443 / −.493 / −.334 |

Where the change comes from:

- **Rows 332–334 are scored.** They are attitude, subjective norm and perceived behavioral control with intention. Their commitments come from Kim & Hunter (1993b), Van den Putte (1993) and Hausenblas et al. (1997). The whole change in signed TQ (−.134) comes from these three rows. Their signed contributions go from .0682 to .0162, from .0628 to .0332 and from .1492 to .0968.
- **Rows 335–343 are not scored.** Each is its own commitment and is excluded as a founding source. Each is also the only row of its relation in the sheet, and no row takes its commitment from any of them. Their new values carry into their own `delta` and `delta_se` but change no headline number. Changing only these nine rows, or only row 336, gives exactly the current values.
- The z of 129 other scored rows of the same three relations moves by .0128 or less, because the change enters the running meta-analysis of those relations. No row changes whether it is included or scored.

**What the sheet shows about consistency.** The convention is stated in `tools/data-corrections-2.md` and was accepted on 2026-12-11. Under it, an estimate in `tpb.csv` is a pooled correlation on the r scale, not corrected for unreliability or range restriction. On the record of rounds 1 and 2 and this round's readers, Schlaegel & Koenig (2013) is the only source still storing a corrected value where the same paper prints the observed one. The other rows in that situation were changed: Kim & Hunter (1993a, b) in round 1, group C, and Bednall et al. (2013), Li et al. (2025), Manning (2009) and Tang & Li (2025), 46 rows, in round 2, group F. Three exceptions remain, and none has a printed observed alternative: Sheeran (2002) row 360, Manning (2009) rows 141, 144 and 145, and possibly Li et al. (2019) rows 117–120. They are listed under "Other sources holding corrected estimates" below.

**Recommendation: yes.** *Warrant:* the stated convention (`tools/data-corrections-2.md`, "The convention these proposals apply", accepted 2026-12-11) and the earlier decisions that applied it (round 1, group C; round 2, group F). *Limits of that warrant:* the convention itself rests on the precedent of round 1, group C: a corrected value scored against observed correlations overpredicts by construction. The round-2 page says plainly that no simulation of ours tests the convention. `data-raw/README.md` does not state it. If the maintainer keeps rc instead, the 12 rows need a recorded caveat, as for Sheeran (2002) row 360.

### D2. If D1 is yes: which SE rule?

The paper prints an SE only for rc. No SE or interval is printed for the observed r, so any SE for it is derived. The rules:

| Rule | What it needs; is it printed? | SE of row 332 / 333 / 334 | Mean CRPS | Coverage | Mean z² | CRPS skill (SE) | Log skill (SE) | z of rows 332 / 333 / 334 |
|---|---|---|---|---|---|---|---|---|
| (ii) SE × r / rc, **proposed** | SE, r, rc: all printed | .024419 / .024167 / .015714 | .092814 | .961538 | .867396 | −.024082 (.003013) | −.304598 (.037399) | −1.647 / −.933 / .010 |
| (ii-b) SE × √(rxx ryy), the reliability form | the matrix diagonals: printed | .024298 / .024146 / .015892 | .092815 | .961538 | .867392 | −.024083 (.003013) | −.304602 (.037399) | −1.647 / −.933 / .010 |
| (iv) (1 − r²) √(Q / (N k)), Q-based (round 1, group D) | Q, k, N, r: printed, but Q, k and N belong to the rc pool | .025748 / .021637 / .023310 | .092851 | .961538 | .867252 | −.024096 (.003013) | −.304663 (.037397) | −1.645 / −.935 / .010 |
| (v) (1 − r²) / √(N − 3), the N rule (round 2's proposal) | N, r: printed | .004488 / .005003 / .005873 | .092458 | .958580 | .870225 | −.023934 (.003012) | −.303524 (.037533) | −1.663 / −.954 / .011 |
| For comparison: (i) printed rc SE kept unchanged | printed, but it belongs to rc | .03 / .03 / .02 | .092839 | .961538 | .867155 | −.024094 (.003012) | −.304650 (.037387) | −1.639 / −.925 / .010 |

Signed TQ is 22.852018 and included/scored are 373/338 under every rule: the SE does not enter the signed total. A further rule, (iii), takes the SE from an interval. It is not available as specified, because the paper prints no interval of the observed r. Rescaling the rc interval gives SEs of .032 / .024 / .024 (if read as 90%) or .027 / .021 / .020 (if read as 95%) for rows 332–334. Its stated 90% level is doubtful (question 4). This rule was not scored. The SEs of all 12 rows under every rule are in `data-raw/tpb-corrections-5.csv` (rule ii) and in the numbers check.

How the rules differ:

- Rules (ii), (ii-b) and (iv) give nearly the same headline numbers. They differ by at most .00004 in mean CRPS and .003 in any z.
- The N rule (v) gives SEs 2.7 to 9.6 times smaller than rule (ii), because it ignores the heterogeneity (I² 86 to 100 across the 12 rows). Under it one more scored row falls outside its 95% interval (coverage .9586). Round 2's checkers refuted this rule on every one of the seven rows they saw.
- Rule (iv) is 1.3 to 1.65 times rule (ii) in rows 340, 341 and 343 (.129, .087 and .088 against .078, .055 and .067). Those rows have k of 5, 2 and 3, and row 340 has I² 100. None of the three is scored.
- Rows 335 and 336 take the observed r from a matrix that pools one effect fewer than the rc table (Table 6: 31 and 37 effects; Table 5: k 32 and 38). For them r/rc is not purely the reliability ratio, so (ii) and (ii-b) differ a little (.032941 against .032360, and .024146 against .023793). Neither row is scored.

**Recommendation: rule (ii), SE × r / rc.** *Warrant:* earlier decisions.

- Round 1, group A2 (McEachan et al., 2011) rescaled an SE from the corrected scale to the scale of the stored estimate.
- Round 2, group F (accepted 2026-12-11) used the same ratio rescale for Tang & Li (2025) and Manning (2009). It is the closest precedent: a corrected value stored, the observed one printed beside it.
- Round 2's checkers asked for this rescale on these rows. They gave Q-based SEs as a cross-check: .0257, .0216, .0233, .0221, .052 and .088 for rows 332, 333, 334, 337, 342 and 343, against the rescaled .0244, .0242, .0157, .0233, .0403 and .0670.

*Limits:*

- The precedent is mixed. Group F recorded the ratio rescale as "likely a lower bound", and for Li et al. (2025) it used the N rule.
- Both McEachan readers and the adjudicator note that McEachan p. 9 defines the SE of mean ρ as SD rc / √k. Read literally, the printed interval there may already be on the rc scale. This qualifies A2 as a precedent but does not touch Schlaegel, whose printed SE is that of rc.
- No literature we have cited and no simulation of ours compares rules (ii), (ii-b) and (iv). The choice among them barely moves the numbers. The rejection of rule (v) rests on its ignoring I² of 86 to 100, which round 2's checkers judged disqualifying.

### D3. Row 336, perceived feasibility → intention: which table? (low confidence)

The paper prints two models for this relation:

| Option | Estimate | SE (rule ii) | Basis | Effect on headline numbers |
|---|---|---|---|---|
| Keep rc (no change) | .41 | .03 | Table 5 (entrepreneurial-event model), rc .41, SE .03, k 38, N 47,633 | none |
| **Proposed:** Table 6 observed r | .33 | .024146 | Table 6 (the matrix of the same model), .33 (36 studies / 37 effects, N 30,850). .33 / √(.85 × .74) = .416 reproduces the stored rc. | none |
| Table 9 observed r (round 2's proposal) | .37 | .03 × .37/.45 = .024667 by rule ii; .03 × √(.83 × .73) = .023352 by rule ii-b | Table 9 (integrated model), .37 (29/29, N 24,285). Table 7 prints rc .45 (k 30, N 41,068). .37 / √(.83 × .73) = .475 does not reproduce .45. Table 10 (p. 314) compares the integrated-model .45. | none |

Row 336 is the only `PF_to_Int` row and is excluded as a founding source, so no option changes any headline number. This still holds on the 501-row sheet (re-based note at the top).

**Recommendation: Table 6, .33, with low confidence.** *Warrant:* none on record. No stated convention or earlier decision says which model to take when a paper prints two. The reasons given are these: it keeps the model of the stored value, and it reproduces the stored rc through the printed reliabilities. One round-2 checker judged it the firmer basis for that reason. Against it: rows 338–343 come from the integrated model (Tables 7 and 9), and the paper's own comparison (Table 10) uses that model. Because nothing changes in the numbers, the maintainer may also defer this row.

## The 12 rows

All values are from Schlaegel & Koenig (2013). Both readers read every value in these rows on the same pages. Only reader A proposed the change. Reader B marked the 12 rows confirmed and flagged the corrected statistic, proposing no change because no decision had settled it. The adjudicator upheld A. Neither reader proposed an SE: the rescaled SEs are the adjudicator's, following round 2's checkers. Every value was verified on the page in the proposal check and again in the numbers check.

| Row | Relation | rc (SE), source | New estimate (observed r), source | New SE (rule ii) | Status in `qtp()` |
|---|---|---|---|---|---|
| 332 | Att_to_Int | .43 (.03), Table 2, p. 305 (PDF p. 15), ATB–EI; k 70, N 38,228 | .35, Table 4, p. 307 (PDF p. 17), row 2, column 1 (46/70, 38,228); Table 9 also .35 | .024419 | **Scored** (z −1.204 → −1.647) |
| 333 | SN_to_Int | .36 (.03), Table 2, SN–EI; k 69, N 33,519 | .29, Table 4, row 3, column 1 (48/69, 33,519); Table 9 also .29 | .024167 | **Scored** (z −.439 → −.933) |
| 334 | PBC_to_Int | .56 (.02), Table 2, PBC–EI; k 32, N 18,859 | .44, Table 4, row 4, column 1 (30/32, 18,859); Table 9 also .44 | .015714 | **Scored** (z .344 → .010) |
| 335 | PDes_to_Int | .51 (.04), Table 5, p. 308 (PDF p. 18), PD–EI; k 32, N 47,633 | .42, Table 6, p. 309 (PDF p. 19), row 2, column 1 (31/31, 24,500); Table 9 also .42 | .032941 | Excluded (own commitment; only row of its relation) |
| 336 | PF_to_Int | .41 (.03), Table 5, PF–EI; k 38, N 47,633 | .33, Table 6, row 3, column 1 (36/37, 30,850); see D3 | .024146 | Excluded (as 335) |
| 337 | PA_to_Int | .18 (.03), Table 5, PA–EI; k 28, N 13,587 | .14, Table 6, row 4, column 1 (25/28, 13,587); Table 9 also .14 | .023333 | Excluded (as 335) |
| 338 | Att_to_PDes | .26 (.11), Table 7, p. 310 (PDF p. 20), ATB–PD; k 5, N 11,793 | .20, Table 9, p. 313 (PDF p. 23), row 6, column 2 (5/5, 11,793) | .084615 | Excluded (as 335) |
| 339 | SN_to_PDes | .29 (.06), Table 7, SN–PD; k 11, N 5,071 | .22, Table 9, row 6, column 3 (11/11, 5,071) | .045517 | Excluded (as 335) |
| 340 | ESE_to_PDes | .37 (.10), Table 7, ESE–PD; k 5, N 9,728 | .29, Table 9, row 6, column 5 (5/5, 9,728) | .078378 | Excluded (as 335) |
| 341 | PBC_to_PDes | .59 (.07), Table 7, PBC–PD; k 2, N 1,800 | .46, Table 9, row 6, column 4 (2/2, 1,800) | .054576 | Excluded (as 335) |
| 342 | ESE_to_PF | .31 (.05), Table 7, ESE–PF; k 5, N 10,141 | .25, Table 9, row 7, column 5 (5/5, 10,141) | .040323 | Excluded (as 335) |
| 343 | PBC_to_PF | .82 (.09), Table 7, PBC–PF; k 3, N 1,992 | .61, Table 9, row 7, column 4 (3/3, 1,992) | .066951 | Excluded (as 335) |

The numbers in parentheses after an observed r are studies / effects and N, printed above the diagonal. The proposed changes are in `data-raw/tpb-corrections-5.csv` (24 cells, layout of `data-raw/tpb-corrections-4.csv`, decision column empty). Group A holds rows 332–335 and 337–343, at medium confidence. Group B holds row 336, at low confidence. A row's estimate and SE change together: the apply script refuses mixed decisions within one data row.

Notes on the rows:

- **Matrix matched to model.** For each row the matrix chosen for the observed r matches the model of the stored rc: Table 4 (planned behavior) for rows 332–334, Table 6 (entrepreneurial event) for rows 335–337, and Table 9 (integrated) for rows 338–343. Where two matrices print the value they agree, except for row 336 (D3).
- **Every rc is reproduced** by r / √(rxx ryy) from the printed diagonals, to within rounding. For example, .35 / √(.82 × .80) = .432 for row 332, using Table 4.
- **Row 335, N.** Table 5 prints N 47,633 for both PD–EI and PF–EI. The PF value is consistent across Tables 5, 6, 7 and 9: each time one sample of N 16,783 is outside the matrices (47,633 − 30,850 = 41,068 − 24,285 = 16,783). The PD–EI value is probably the misprint, since Table 7 prints 41,283 for it, and 41,283 − 24,500 = 16,783. N enters no proposed value.
- **Row 337, SE.** Table 5 prints SE .03 and Table 7 prints SE .02 for the same rc, k, N and Q. The proposal uses .03, which gives .023333; .02 would give .015556. Both printed intervals (half-widths .05 and .055) fit .03 better: they are about 1.7 to 1.8 times .03, against 2.5 to 2.75 times .02. The row is not scored.
- **Precision.** The rescaled SE is an approximation, because the printed SE has two decimals.

### History: why this was not decided before

- **Round 2** proposed the observed r for seven of these rows (now 332–334, 336, 337, 342 and 343). It came with the N-rule SE (1 − r²) / √(N − 3), for example .00449 for row 332.
- **The checkers.** Both checkers confirmed every observed value. They refuted only that SE, 0 votes of 2 on all 14 estimate and SE items, because it ignores I² of 86 to 98 in those rows and is about 3 to 5 times smaller than the rescaled SE and the Q-based SE in those rows. They asked for the A2 rescaling instead.
- **Where the votes are.** The checkers' votes are in round 2's working record (`with-status.json`), not in the repository. `data-raw/tpb-reextraction-2026-12-11.csv` keeps only the status "refuted" and 0 votes, and its reason column is the proposer's.
- **Not put to the maintainer.** Refuted items were not proposed, so the question never reached the maintainer. `tools/data-corrections-2.md` lists "15 for Schlaegel & Koenig (2013)" among the refuted items without a reason. The group F list of exceptions to the convention in `tools/data-corrections-2-details.md` leaves Schlaegel out.
- **Earlier rounds.** Rows 335 and 338–341 were relabeled in round 1, group E, with no check of the statistic. The label audit of 2026-12-18 records the Schlaegel rows as corrected for unreliability (`data-raw/tpb-label-audit.csv`) without proposing a change.
- No decision in `tools/decisions-v0.1.0.md` covers these rows. This page is the first to put the question to the maintainer.

## Other sources holding corrected estimates (a question, not a proposal)

Does any other source need the same treatment? This survey rests on the records of rounds 1 and 2 and this round's readers, not on a fresh reading of all 58 sources.

| Source | Rows today | What is corrected | Observed value printed? | On record | Same change due? |
|---|---|---|---|---|---|
| Schlaegel & Koenig (2013) | 12 (332–343) | rc, for unreliability of both measures | Yes (Tables 4, 6, 9), without SE | No decision (see History) | This page |
| Sheeran (2002) | 1 (360) | The pooled .53 includes one corrected input (Kim & Hunter, .82) | No | Kept with a caveat, decision of 2026-12-11. New observation in question 18. | No printed replacement |
| Manning (2009) | 3 of 7 (141, 144, 145) | Possibly still the ×1.253 point-biserial step for dichotomous behavior | No | Caveat recorded (`tpb-corrections-2.csv`, R2-F058, F064, F066), accepted 2026-12-11 | No |
| Li et al. (2019) | 4 (117–120) | The abstract says corrected; the methods describe no reliability correction | Not applicable (read as uncorrected) | Open contingency in round 2 (details, group E). No decision recorded. | Only if read as corrected, and then no observed value is printed |
| McEachan et al. (2011) | 50 (153–202) | rc corrected for sampling error only (conforms); the SE is rescaled (A2) | Not applicable | Round 1, A2, accepted | No |
| Hagger & Hamilton (2024) | 5 | "Bias-corrected" in the title; only sampling error per the note | Not applicable | Round 2 details: conforms | No |
| Zaremohzzabieh et al. (2019) | 6 | "True score correlation" wording | Not applicable | Round 2 details: loose wording | No |
| Guo et al. (2016); Zhuang et al. (2021) | 0 (removed) | Corrected, no observed value printed | No | Removed 2026-12-11 (round 2, group K) | Not applicable |
| Kim & Hunter (1993a, b) | 3, now observed | Was corrected | Yes | Replaced in round 1, group C | Done |
| Bednall et al. (2013), Li et al. (2025), Manning (2009), Tang & Li (2025) | 46, now observed (17, 10, 7, 12) | Were corrected | Yes | Replaced in round 2, group F | Done |

On the record, no other source is due the same change. The question for the maintainer is whether the remaining exceptions should stay as they are: Sheeran 360 and Manning 141, 144 and 145 with caveats, and Li 2019 as read. Rows that keep a corrected value would then be the documented exceptions to the convention.

## How the ten papers were re-read

The record of this round is `data-raw/tpb-reextraction-2026-12-18.csv`. It has one line per row: each reader's verdict, whether the adjudicator settled the row on the page, the state (confirmed or proposal) and a note.

Round 1 ([issue #8](data-corrections-8.md)) examined 102 flagged rows of ten papers without reading those papers in full. Round 2 ([data-corrections-2.md](data-corrections-2.md)) re-extracted the other 417 rows. This round re-read every row of the ten papers, 111 rows, from the source PDFs.

- **Two independent readers** read each paper and recorded every cell of every row: estimate, SE, label, year and the commitment columns.
- **An adjudicator** for each group of papers joined the two records and settled every disagreement on the page. The adjudicator also checked a sample of agreed rows on the page.
- **The proposal check** verified on the page all 24 proposed cells, and question 15. It also checked that every old value equals the current cell and that no two proposals address the same cell. The values it read are recorded in a working script that is not in the repository (rc, printed SE and observed r for each row). Its readings for questions 3 and 15 are not recorded in a file. The check of this page re-read the question-3 values from the text layer of the PDF (Table 2, ESE–EI .28, SE .02, k 33; Table 7, .28, SE .01, k 45).

| Paper | Rows | Confirmed | With proposed changes | Cannot be verified |
|---|---|---|---|---|
| McEachan et al. (2011) | 50 | 50 | 0 | 0 |
| Sandberg & Conner (2008) | 15 | 15 | 0 | 0 |
| Schlaegel & Koenig (2013) | 12 | 0 | 12 (24 cells) | 0 |
| Topa & Moriano (2010) | 10 | 10 | 0 | 0 |
| Hausenblas et al. (1997) | 7 | 7 | 0 | 0 |
| Trafimow et al. (2002) | 7 | 7 | 0 | 0 |
| Downs & Hausenblas (2005) | 5 | 5 | 0 | 0 |
| Kim & Hunter (1993b) | 2 | 2 | 0 | 0 |
| Sheeran (2002) | 2 | 2* | 0 | 0 |
| Kim & Hunter (1993a) | 1 | 1 | 0 | 0 |
| **Total** | **111** | **99** | **12 (24 cells)** | **0** |

A row is *confirmed* when both readers found every stored value on the page and agreed with each other. The adjudicator also settled these rows on the page: all 50 McEachan rows; the 24 rows of Hausenblas, Topa & Moriano and Trafimow (five spot rows, with the other rows on the same pages and every SE recomputed); 3 of the 15 Sandberg rows (307, 312, 317); and rows 3, 112 and 113. The other confirmed rows rest on the two readers alone. *Cannot be verified* means that no page shows the value.

\*Confirmed by both readers against an accepted manuscript only, not the version of record. The adjudicator did not open it.

Round 1's corrections to these papers are right on the page wherever they were checked:

- the 48 McEachan rows;
- the Sandberg chi-square SEs;
- the Hausenblas SEs from the converted interval bounds (C079–C085);
- the Trafimow chi-square SEs (C107–C113);
- the Kim & Hunter rows;
- the Schlaegel relabeling of `PD` to `PDes` (perceived desirability).

The commitment columns (`delta`, `delta_se`, `anchor_source`, `anchor_year`) of rows that take their commitment from another paper were checked only against that relation's founding row in the sheet. A *founding row* is the earliest row of a relation, and it sets the commitment of the later rows.

## The 19 questions and their status

These need a decision or a note, not a new value. They come from the readers and adjudicators. Unless marked, they were not re-checked on the page.

| # | Question | Status |
|---|---|---|
| 1 | Schlaegel row 336: which model? Also row 337: Table 5 prints SE .03 and Table 7 prints .02. | **Decision D3** above. Raised in round 2, undecided. |
| 2 | Schlaegel: keep rc with a caveat, or use the observed r, and if so with which SE rule? | **Decisions D1 and D2** above. Raised in round 2, never put to the maintainer. |
| 3 | Schlaegel prints entrepreneurial self-efficacy → intention, which the sheet lacks (Table 2: rc .28, SE .02, k 33; Table 7: rc .28, SE .01, k 45; observed .23 in Tables 4 and 9). It is also unsettled whether `ESE` and the `SE_to_*` labels denote one construct. | Missing estimate: covered by `tools/data-labels-19.md`, "Found along the way" (estimates the sources print that the sheet lacks). Label question: **new**. The label audit has no merge for `ESE`. Since 2026-12-19 the missing estimate is also recorded in `tools/data-design-22.md`, item 4, as a test that was not drafted. |
| 4 | The Schlaegel intervals are labeled 90%, but most fit rc ± 1.96 SE (9 of 12). Rows 333 and 337 fit 1.645 SE; row 334 fits 2.5 SE. | No decision needed: no effect under rules (i), (ii), (ii-b) or (iv). |
| 5 | McEachan: all 50 rows (153–202) are levels of the behavior-type moderator, and the sheet has no column for the level. *Re-based 2026-12-19: since the decision of 2026-12-19 on issue 22 the sheet has a `moderator_level` column, and all 50 rows are marked in it.* | Covered: `tools/data-labels-19.md`, "Found along the way" (rows that are levels of a moderator). |
| 6 | McEachan Table 1 prints only mean ρ; the overall rc is in a supplement that is not in the PDF. | Covered: detail of question 5. |
| 7 | McEachan: some primary studies count under two behavior types (p. 8), so the domain rows are not independent. | Covered: `tools/decisions-v0.1.0.md` (the map of shared primary studies is not required for the package). |
| 8 | McEachan Tables 6–8 hold further moderator splits the sheet lacks. | Covered: same records as question 5 and 3 (moderator levels; estimates the sheet lacks). |
| 9 | Rows 176 and 202 store their SE unrounded. | **New**, cosmetic. |
| 10 | Sandberg Table 2 prints six past-behavior relations the sheet lacks. | Covered: `tools/data-corrections-8.md`, "Not proposed, for a later decision". |
| 11 | Sandberg rows 307–308 (`AnticRegret`) pool a single regret item with composite measures (p. 592). The p. 596 text gives N 1,879 for intention → behavior, where Table 2 prints 2,035 (the SE uses 2,035). | Label: covered by merge 9 of `tools/data-labels-19.md` (decided 2026-12-18). N note: **new**, no value change. A reader's remark that round 1 noted it was not found in the round-1 files. *2027-01-01:* correction of this line: round 1 had recorded the N (line C100 of `data-raw/tpb-corrections.csv`). 2,035 stands; 1,879 leaves out study 20 (16-Q11-P). |
| 12 | Hausenblas row 6 (`Int_to_Beh`) pools 24 intention and 8 behavioral-expectation effect sizes (p. 44). | **New**. |
| 13 | Topa & Moriano rows 436–445: SEs come from fixed-effect intervals on pools with Q up to 3,880. The Q degrees of freedom are not k − 1 for two relations. Figure 2 may print PBC–SN as −.14, against −.13 in Table 1. | SEs: covered, kept in round 1 (`tools/data-corrections-8.md`). Q degrees of freedom and Figure 2: **new**, no effect. |
| 14 | Trafimow rows 446, 447, 449 and 450: the SE uses N 1,810 from the Table 1 note. The appendix Ns sum to 1,948, and p. 113 gives N 2,692. Table 1 also prints eight relations the sheet lacks. | Mostly covered: round 1 noted the appendix total of 1,948 and an implied N of about 1,950 (`tpb-corrections.csv`, C107), and listed the missing relations for a later decision. p. 113's N 2,692: **new**. |
| 15 | Hausenblas row 10 (`PBC_to_Beh`) stores the same value as Downs row 1 (`Int_to_Beh`), .4508. | **Closed** in the proposal check. Hausenblas Table 2, p. 42 (PDF p. 7), prints the PBC → behavior effect size as 1.01, which converts to .4508. The two papers print the same value for different relations. |
| 16 | Downs rows 1–5: the printed interval half-width is about 1.96 × SD / √(number of effect sizes). | Covered: kept in round 1 (`tools/data-corrections-8.md`). |
| 17 | Downs and Kim & Hunter print subgroup estimates the sheet lacks. So do Hausenblas (intention-only and expectation-only; proximal and distal; published and unpublished) and Topa & Moriano (Tables 2–4 and the Figure 2 paths). | Covered: same records as questions 5 and 3. |
| 18 | Sheeran row 359 (`ImplInt_to_Beh`) is an experimental contrast (d .70 converted to r .33), not a correlation between measured constructs. Its interval (.29–.38) looks fixed-effect beside χ²(14) = 36.59. Row 360 is kept by the decision of 2026-12-11. Reader B observes that Sheeran's Table 1 enters Kim & Hunter (1993) as N 5,216, k 18, r .82. In Kim & Hunter (1993b), N 5,216 and k 18 belong to the moderate-match attitude–intention subgroup (Table 4, p. 348, PDF p. 18), whose fully corrected r is .82. The intention–behavior pool is 47 correlations, N 10,203 (abstract, p. 331; p. 342). The recorded caveat (a recomputed pool of about .49–.50) may rest on that input line. | Row 359: **new**. Row 360: covered by the decision of 2026-12-11, plus a **new** observation. The check of this page confirmed the Kim & Hunter side from the text layer of that PDF. It did not see Sheeran's Table 1, which is not in the manuscript's text layer. *2027-01-01:* Sheeran's side was read in the published chapter. The line N 5,216, k 18, r .82 is there, and the interval of row 359 is a fixed-effect interval (16-359, 16-360-W). |
| 19 | Kim & Hunter (1993a) row 111: for the reasoned-action studies, "attitude" includes a multiple correlation of attitude and normative belief with behavior. | **New**. |

**Count:** 2 are the decisions on this page (questions 1 and 2), 7 are covered by an earlier record, 5 are partly covered and partly new (3, 11, 13, 14 and 18), 3 are new (9, 12 and 19), 1 is closed (15), and 1 needs no decision (4).

Decisions already taken were not reopened:

- the McEachan rc/ρ rescaling (round 1, A2). Both McEachan readers and the adjudicator note that p. 9 defines the SE of mean ρ as SD rc / √k. Read literally, the printed interval may already be on the rc scale, and A2 would then be unnecessary there. This does not affect Schlaegel, but it qualifies A2 as a precedent.
- the negative Topa & Moriano PBC correlations;
- the Hausenblas conversion of g to r;
- the Downs interval;
- Sheeran (2002).

## What was not checked

- **The confirmed rows.** In the nine papers without proposals, the rows not listed under "How the ten papers were re-read" rest on the two readers' agreement with the sheet. That includes 12 of the 15 Sandberg rows, Downs rows 1, 2, 4 and 5, Kim & Hunter (1993a) row 111 and both Sheeran rows. Neither later check re-read those rows' values.
- **Sheeran (2002).** It was read only from an accepted manuscript, not the version of record. The adjudicator did not open it. The commitment of row 360 was checked only against its founding row in the sheet. Sheeran's Table 1 entry for Kim & Hunter (question 18) was not seen by any check. *2027-01-01:* the published chapter is now at hand and was read for both rows.
- **Commitment columns.** The commitment columns of rows that take their commitment from another paper were checked only against the founding row in the sheet, not against the founder's paper. `anchor_type` cannot be verified from any page.
- **Pages not viewed by an adjudicator or a check.** McEachan pp. 8–9 and Tables 6–8; Sandberg pp. 592 and 596; Topa & Moriano Figure 2; the Trafimow appendix and p. 113.
- **Schlaegel.** The numbers check read Tables 2, 4, 5, 6, 7 and 9 and the method passages (pp. 303–304). Tables 3, 8 and 10 were not opened as images. The check of this page read Table 10's .45 for perceived feasibility from the text layer only. The observed .23 for self-efficacy → intention (question 3) was not re-read in the check of this page.
- **SE rules.** Rule (iii) was not scored. No variant was scored for the Table 9 option of row 336, or for the SE .02 of row 337, because neither row is scored.
- **The survey.** The survey of other sources rests on the records of rounds 1 and 2 and this round's readers, not on a fresh reading of the 58 sources. Of `tools/data-corrections-2-details.md`, only the convention statements and groups E, F and K were read.
- **Questions not re-checked.** Questions 5–14, 16, 17 and 19 were not re-checked on the page. Their status rests on a search of the records named in the table.
- **The repository.** The effect numbers were computed on a scratch copy. No figure, fixture, test or document of the repository was regenerated.
- **The working files.** The adjudication's own list of proposals for Sandberg & Conner and Schlaegel & Koenig, which is not in the repository, still says that both readers proposed the Schlaegel changes. This page, `data-raw/tpb-corrections-5.csv` and the record `data-raw/tpb-reextraction-2026-12-18.csv` give the corrected account.

## What the check of this page changed

Two independent checks were run, one of the numbers and one of the page's fidelity to the records. Each finding was verified against the source it names before it was applied. The 24 cells of `data-raw/tpb-corrections-5.csv` are unchanged: same rows, columns, old and new values, and confidence, and the decision column is empty. Only the reason and evidence texts changed. The earlier versions are in `before-check/`.

**Applied:**

1. **Signed TQ and the nine excluded rows.** The page had said rows 335–343 change signed TQ "a little". They do not enter it. Each is its own commitment and is excluded as a founding source, and `summary()` sums over included rows only. All of the −.134 comes from rows 332–334.
2. **"Founder" was misleading.** Each of rows 335–343 is the only row of its relation, and no row takes its commitment from any of them. The status column now says "Excluded", and the CSV reason says the row is not scored and changes no headline number.
3. **Who proposed what.** The page had said both readers found every proposal. Reader A proposed the 12 estimates. Reader B confirmed the stored rc with a flag and proposed nothing. Neither proposed an SE; the SEs are the adjudicator's. Corrected on the page and in all 12 estimate lines of the CSV.
4. **Group A and group B alone.** The page had said they give the same values "at three decimals". The equality is exact.
5. **"Confirmed" was defined too strongly.** It had said the adjudicator found every stored value. The adjudicator checked a sample, so the definition now says what each row rests on.
6. **Sheeran.** Its two rows are marked as confirmed against an accepted manuscript only.
7. **The convention.** It is now stated with its warrant, its untested status and its known exceptions, and its source is named.
8. **Round 2 history.** It now names the refuted N rule, (1 − r²)/√(N − 3); where the votes are kept; and why the question never reached the maintainer. The I² range for round 2's seven rows is now given as 86–98. It is 86–100 over all 12 rows: row 340 has I² 100 (Table 7).
9. **The SE precedent.** Round 2, group F (ratio rescale for Tang and Manning, recorded as a likely lower bound; the N rule for Li 2025) and the round-2 checkers' Q-based SEs were added.
10. **The A2 caveat** from the McEachan readers and adjudicator was added.
11. **Row 336.** Question 1 now adds Table 10's use of .45 and the round-2 checker's preference for Table 6.
12. **Row 337.** The choice between SE .03 and .02 is back in the questions, with the value .02 would give.
13. **The N 47,633 remark** was reversed: PF–EI's N is consistent, and PD–EI's is the probable misprint. It was moved to row 335.
14. **Rows 335 and 336, SE.** Their CSV reasons now say the r and rc pools differ by one effect, and give the reliability-form SE.
15. **Question 2's Q-based SE** is now named and its size given.
16. **Round 1's Hausenblas and Trafimow SE corrections** were added to the list of round-1 corrections found right.
17. **Questions 13, 14 and 17** now cite the earlier records and add the Hausenblas and Topa & Moriano moderator levels.
18. **Question 18** now carries reader B's observation on row 360's input line. Its Kim & Hunter side was confirmed in this check from the text layer of Kim & Hunter (1993b) (Table 4, the abstract and p. 342).
19. **Where the proposal check's readings are recorded** is now stated.
20. **The page was reorganized** around the decisions. The SE rules (ii-b), (iv) and (v) were scored (`data-raw/tpb-corrections-5-se-rules.R`, `data-raw/tpb-corrections-5-se-rules.txt`), and the survey and the question statuses were added.

**Changed in part:**

- **Table 10's page.** A finding cited Table 10 on p. 315. The running header of the PDF puts it on p. 314, so p. 314 is used.
- **"Up to about 20%" (A2 caveat).** This size was not verified and is not repeated.
- **Open topics.** The question statuses cite the records that hold each topic (`tools/data-labels-19.md`, `tools/decisions-v0.1.0.md`, `tools/data-corrections-8.md`). A separate list of open topics was not found in the repository.

**Rejected:** none. The g2 adjudication's own proposals file, which also says "readers: both", is outside the folder of this proposal and was left as it is (see "What was not checked").
