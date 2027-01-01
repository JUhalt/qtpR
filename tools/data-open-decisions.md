# Open data points of the TPB sheet, issues 22, 16 and 21

*This page lists, in one place, every point about the sheet's values, labels, rows, flags and rules that is not decided. The detail and the evidence for each entry are on the pages of the three issues: `tools/data-design-22.md`, `tools/data-corrections-16.md` and `tools/data-labels-21.md`. The figures in the options of each entry were recomputed on the 501-row sheet of 2026-12-19 and checked by three independent checks (the figures of issue 22; the figures of issues 16 and 21 and the combined effects; completeness and fidelity). Figures in lines dated 2027-01-01 belong to the 556-row sheet, unless the line says otherwise.*

As the list was put to the maintainer on 2026-12-19, nothing on it was decided. The sheet `inst/extdata/tpb.csv` was not changed (md5 5862b108056e5f70d1bdf864b62d001f), and every decision column of every draft is empty. All figures were computed on copies outside the repository.

**Where this list stands now (2027-01-01): 3 entries are open.** They are TM-P, 22-2-P and 21-476-S (Part 3). They need data or papers that are not at hand. The five new entries of Part 4 are decided. The present sheet has 556 rows, md5 94be68bc5b42324cbd7b5469c9ea28d3 (file with Windows line ends). In the columns used below: 556; 323; 46; −.018400 (.001786); .969040; 20.989194. The dated notes, oldest first:

- *Updated 2026-12-19: Part 1 decided and applied.* The maintainer accepted the twelve recommendations of Part 1 (the question and the answer are quoted at the head of Part 1). They are recorded as each entry's line "Decided and applied 2026-12-19" says; no value, label or row of the sheet changed, and no score changed (the sheet's md5 is still 5862b108056e5f70d1bdf864b62d001f). The five lines of group A of `data-raw/tpb-corrections-8-draft.csv` (the move of row 476) are now marked `reject`; every other decision column of every draft is still empty. **Counts.** Decided: the 12 entries of Part 1. Not decided: the 13 entries of Part 2 and the 26 entries of Part 3, 39 in all on that date. Part 3 holds the 17 entries that were put to the maintainer and 9 added on 2026-12-19: the parts of Part 1 entries that stay open (TM-P, 16-Q13-F, 16-360-W, 16-MAN-PB, 16-Q11-P, 22-2-P, 21-476-S, 22-4X-N) and the implementation choices of the decision (P1-MC). Parts 2 and 3 are otherwise unchanged.
- *Updated 2026-12-20: entry 22-1 decided and applied (option c2, the 93 moderator-level rows set apart; sheet md5 2c77c69f21412861083a8e4d2a231774; 501; 264; 35; −.020717 (.002436); .962121; 17.361333). Part 3 then had 25 undecided entries, 38 in all.*
- *Updated 2026-12-21: entries 16-D3 and 16-337 decided, and the four SEs of Rich et al. (2015) added (sheet md5 7b26e1ad2c1bf1606216d6fd38805517; 501; 267; 35; −.020914 (.002432); .962547; 17.589819). Part 2 then had 11 undecided entries, 36 in all. This count was not corrected on the page at that time.*
- *Updated 2027-01-01: the rest of Part 2 decided, and of the 25 undecided entries of Part 3 all but four decided or settled by reading. Five rows corrected (`data-raw/tpb-corrections-11.csv`) and 55 rows added (`data-raw/tpb-additions-23.csv`). The corrections alone gave 501; 267; 35; −.021822 (.002313); .958801; 17.315464. The maintainer's answers are quoted in the entries and in `tools/decisions-v0.1.0.md`. The sheet then had md5 bc66845aa866f91dac13716a765e278e: 556; 319; 46; −.021882 (.002098); .962382; 20.264829. Nine entries were open, five of them new (Part 4).*
- *Updated 2027-01-01, later on the same day (issue 81): the five entries of Part 4 decided and applied (`data-raw/tpb-corrections-12.csv`, `data-raw/tpb-benchmark-se-basis.csv`). The effects on the scores were known before the decisions; the question about 23-KH gave its effect. The two texts that 22-7 left open were settled then too. Three entries are open.*

## Terms

- **Label** (`relation`): the relation a row estimates, for example `SN_to_Int` (subjective norm with intention). SN is subjective norm, PBC perceived behavioral control, Att attitude, Int intention, Beh behavior, DescNorm descriptive norm, MoralNorm moral norm, PastBeh past behavior, SE_to_* self-efficacy, ESE entrepreneurial self-efficacy (the spelling of Schlaegel & Koenig, 2013).
- **Benchmark**: the row whose estimate and SE supply the commitment of every other row of its label. By the sheet's benchmark rule it is the earliest row of the label with an SE, the first in data order on a tie. A **test** is any later row of the label; only tests are scored. *z* is a test's standardized distance from its benchmark, in units of the predictive SD, which includes the label's heterogeneity (τ) estimated from all its rows; adding or removing a row can therefore move other rows' z.
- **Set apart**: giving rows a label of their own so that they are no longer scored against the benchmark. `_TPB` labels hold re-estimates over the subset of a review's studies that report every TPB correlation; `_PooledOutcome` labels hold estimates whose outcome pools intention with behavior (both defined in `tools/data-labels-19.md`).
- **Rule 1** and **rule 3** of `tools/data-labels-19.md`: rule 1 asks for the same pair of constructs (more than a shared name) before two labels are joined; rule 3 says that a re-estimate on a subset, a moderator level or another kind of statistic is a different kind of quantity. **L4** there: the cases the papers do not settle, which the decision of 2026-12-18 left apart.
- **CRPS skill (SE)**: how much better (above zero) or worse (below zero) the benchmarks forecast later estimates than the running meta-analysis, by the continuous ranked probability score, with its clustered SE. **Coverage**: the share of scored rows inside their 95% interval. **Signed TQ**: the signed total that `summary()` of `qtp(tpb, commitment = "provided")` reports. **Default holdout**: the package defaults of `qtp()`.
- **Preview**: the `preview` (corrections) and `add-preview` (additions) steps of `tools/apply-tpb-corrections.R`, which compute a draft's effect without writing.
- **rc / r**: a correlation corrected for unreliability / the observed correlation. **Rule D2** (`tools/data-corrections-16.md`, decided 2026-12-19 for the eleven Schlaegel & Koenig rows): SE = printed SE × r / rc. **N rule**: SE = (1 − r²)/sqrt(N − 3). **Chi-square SE**: the SE implied by a printed heterogeneity statistic; **heterogeneity-aware SE**: the SE a random-effects pool would have, as the audit file records it. **Fixed effect / random effects**: a pool that ignores / includes between-study spread. **Q**: the printed heterogeneity statistic.
- **Point-biserial step**: Manning's (2009) multiplication by 1.253 for a dichotomous behavior measure. **sim2**: the project's earlier simulation of review sheets.
- **Warrant** (the project's evidence rule): a passage of the literature that the pages record, a rule the repository states (README, `tools/decisions-v0.1.0.md`), or a simulation of this project.

**Columns of an effect.** rows; scored rows; labels with scored rows; CRPS skill (SE); coverage; signed TQ; then the rows whose z changes by more than .25 or that enter or leave the scored set (row: z before to z after). The 501-row sheet itself: 501; 345; 35; −.023070 (.003156); .959420; 23.079815.

**Order of the list.** Part 1: definite changes (a value, label, flag, note or rule that can be written down as it stands) with a warranted recommendation. Part 2: definite changes without a warrant. Part 3: questions that need a paper, a rule, a simulation or the maintainer's confirmation. The order of deciding is at the end.

---

## Part 1. Definite, with a warranted recommendation

*Decided and applied 2026-12-19.* On 2026-12-19 the maintainer was shown this list and asked: "Do you accept the twelve Part 1 recommendations, and want me to merge pull request 28 into main once its CI checks pass?" The answer was: "Yes". Pull request 28 was merged (merge commit 1cdb8d3) after all seven CI checks had passed. All twelve recommendations below are accepted, as they were put (each entry's "Recommendation"), and recorded as each entry's line "Decided and applied 2026-12-19" says. No value, label or row of the sheet changed, and no score changed: 501; 345; 35; −.023070 (.003156); .959420; 23.079815. Where an entry says that a part stays open, that part is not decided: it is an entry of Part 3 (added on 2026-12-19) or a line marked "Stays open". The rest of each entry is the text that was put to the maintainer. The decision log is `tools/decisions-v0.1.0.md`.

### 21-476. Row 476 (Widman et al., 2025): keep under SN_to_Beh, or move to DescNorm_to_Beh?
- **Decided and applied 2026-12-19:** keep under `SN_to_Beh`, and record a flag. The flag is in the `proposal` column of `data-raw/tpb-label-audit-21.csv` (row 476), and its `verdict` records the decision. The five lines of group A of `data-raw/tpb-corrections-8-draft.csv` (the move) are marked `reject`, with a sentence in their `reason`; the file stays outside the rebuild. **Stays open:** Widman et al.'s per-study norm measures could reopen it (Part 3, 21-476-S). Supplement 1, read on 2027-01-01, does not give them. Whether L4 of the issue-19 page had already settled the row, which this entry leaves open, is not decided.
- **Options and effects.**
  - Keep under `SN_to_Beh` (no flag is recorded for it: the audit record says only that the label is unchanged): the sheet; row 476 at z +1.39 against Hausenblas et al. (1997), .0896.
  - Move (`data-raw/tpb-corrections-8-draft.csv`, group A, R8-A001 to A005; preview accepts it): 501; 345; 35; −.023023 (.003156); .959420; 23.077063; 476: +1.39 to −0.81 against Sheeran et al. (1999), .37 (row 363). No other row moves by more than .25.
- **Recommendation.** Keep under `SN_to_Beh`, and record a flag (not recorded yet). Warrant: L4 of `tools/data-labels-19.md`, which lists row 476, and the decision of 2026-12-18 that the cases the papers do not settle stay apart; also the evidence standard of that page (the warrant of S3 on the issue-21 page). The log of 2026-12-19 nevertheless lists row 476 as open, so whether L4 already settles it is not decided. No warrant for the move.
- **Depends on.** Nothing. The draft touches no row of any other draft.
- **Earlier check.** Widman Table 1 and Sheeran et al. (1999) Table 1 confirmed on the pages by the first checker and the writer of the issue-21 page (2026-12-18).
- **Changed by the 501-row sheet.** z before the move +1.39 (was +1.34); the draft line is new.

### TM. Topa & Moriano (2010), rows 438, 439, 443 and 445 (negative PBC correlations; includes the polarity of row 445): keep as stored with the flag, reverse, or set apart?
- **Decided and applied 2026-12-19:** keep every value as stored, with the flag; reverse nothing; set nothing apart. The flag of item 5 stays as it was and is not repeated; the decision is recorded after it in the `proposal` column of `data-raw/tpb-design-audit-22.csv` (item 6, rows 438, 439, 443 and 445) and in the `verdict` of row 445 in `data-raw/tpb-label-audit-21.csv`. **Stays open:** how PBC was scored in the pooled primary studies, whose items would be the warrant for reversing or setting apart (Part 3, TM-P).

One fact settles the issue-21 question on row 445, the issue-22 question on the four flagged rows and the Topa part of issue-22 item 6: how PBC was scored in the pooled studies.
- **Options and effects.**
  - Keep as stored, flagged (flag applied 2026-12-19): no effect on scores; row 445 at z −1.15 against Albarracín et al. (2001), .2691.
  - Row 445 reversed to +.13: 501; 345; 35; −.022899 (.003175); .959420; 23.149781; 445: −1.15 to −0.72; 125: +0.41 to +0.73; 237: +0.55 to +0.98; 287: −0.37 to −0.67; 297: −0.52 to −0.93.
  - All four reversed: 501; 345; 35; −.022911 (.004111); .924638; 23.832638; 63 rows move by more than .25, among them 439: −1.86 to −2.68; 443: −1.54 to −0.87; 80: −1.33 to −2.97; 87: −0.74 to −2.78; 295: −0.54 to −2.57 (full list in open-data/r16/effects.txt).
  - Row 445 set apart: 501; 344; 35; −.022956 (.003175); .959302; 23.151006; 445 leaves (−1.15); 125: +0.41 to +0.84; 237: +0.55 to +1.13; 287: −0.37 to −0.77; 297: −0.52 to −1.07; 422: +0.26 to +0.53; 494: +0.38 to +0.64.
  - All four set apart: 501; 341; 35; −.022343 (.004104); .920821; 23.782132; 62 rows move by more than .25 (for example 2: −0.58 to −2.11; 87: −0.74 to −2.69); 13 rows leave their interval.
  - All seven negative rows set apart: 501; 338; 35; −.0221 (.0042); .923; 24.04.
- **Recommendation.** Keep every value as stored, with the flag; reverse nothing; keep the set-apart line beside the coverage figure (already applied). Warrant: `tools/data-corrections-8.md` (flipping would be a substantive recoding), the evidence standard of `tools/data-labels-19.md`, and `R/check-print.R` line 29 (report results with and without a `sign_suspect` row). No warrant for reversing or setting apart; the PBC items of the primary studies would give one.
- **Depends on.** Nothing. Decide 16-Q13 with it.
- **Earlier check.** Table 1, p. 27 read by the readers and the second checker; all pages read by the signs reader; no paper settles the scoring.
- **Changed by the 501-row sheet.** The `SN_to_PBC` benchmark is Albarracín .2691 (was Rivis .09); row 445 has z −1.15 (was −0.59). Row 445 still roughly halves the z of all eleven other scored `SN_to_PBC` rows (with it set apart their z is 1.7 to 2.1 times as large); the change exceeds .25 for six of them (eight on the 494-row sheet), because the other five have z near zero. Setting the four rows apart or reversing them now raises CRPS skill (−.0223, −.0229 against −.0231); on the 494-row sheet it lowered it. Coverage of the set-apart line .921 (was .919).

### 16-Q13. Topa & Moriano: Q degrees of freedom not k − 1 for two relations; Figure 2 may print PBC–SN as −.14 against −.13 in Table 1
- **Decided and applied 2026-12-19:** recorded as notes, no value change, in the `note` column of `data-raw/tpb-reextraction-2026-12-18.csv`: both notes on row 445, the note on the degrees of freedom also on rows 436 to 444. **Stays open:** whether a value should change once Figure 2 is read, and which two relations have the odd degrees of freedom (Part 3, 16-Q13-F).
- **Options and effects.** Record as notes: no effect on scores.
- **Recommendation.** Record as notes, no value change. Warrant: the discrepancies are passages the issue-16 page records; no warrant for a value change (a check reading Figure 2 would give one).
- **Depends on.** TM.
- **Earlier check.** None recorded: Figure 2 not viewed by a check.
- **Changed by the 501-row sheet.** Nothing.

### 22-6F. Sign flags on Cooke et al. (2016) rows 78, 80, 82 and McEachan et al. (2016) rows 208, 214
- **Decided and applied 2026-12-19:** keep every value, reverse nothing, flag the five rows. The flags are in the `proposal` column of `data-raw/tpb-design-audit-22.csv` (item 6, rows 78, 80, 82, 208 and 214); the two McEachan flags give the footnote-c values. **Stays open** (not part of the recommendation): storing McEachan's footnote-c values instead, and 16-Q14 (Part 3), on which the SE of the `PC_to_Int` benchmark rests.
- **Options and effects.**
  - Keep values, flag the rows (not yet applied): no effect on scores.
  - Cooke 78 and 82 set apart: 501; 343; 35; −.0232 (.0032); .959; 23.21; 214: −0.28 to −1.00.
  - McEachan 208 and 214 set apart: 501; 343; 35; −.023205 (.003146); .959184; 23.029325; 78 and 82 move to −1.00.
  - McEachan footnote-c values stored instead: 501; 345; 35; −.0231 (.0032); .959; 23.09; 208 and 214 move from −0.01 and −0.28 to +0.07 and −0.26.
  - Cooke 78 and 82 reversed (sensitivity only): 501; 345; 35; −.0231 (.0032); .959; 23.21; 214 moves to −0.96.
- **Recommendation.** Keep every value, reverse nothing, flag the five rows. Warrant: the direction rule of `tools/data-corrections-2.md` group G and `tools/data-corrections-8.md` (see 22-6R).
- **Depends on.** 16-Q14 bears on the benchmark these rows are scored against: row 450 (Trafimow et al., 2002) anchors `PC_to_Int`, and its SE rests on the assumed N 1,810.
- **Earlier check.** Read by the signs reader and checked; `qtp_check()` re-run on the 501-row sheet marks rows 438, 439, 443 and 445; row 80 is in the table but not marked.
- **Changed by the 501-row sheet.** Figures only.

### 22-6R. Write the direction rule down as a rule of the sheet
- **Decided and applied 2026-12-19:** stated as a rule of the sheet in README.md ("Status and validation", the Data paragraph), in the "Bundled data" part of `?qtpR` (`R/qtpR-package.R`, `man/qtpR-package.Rd`) and in `data-raw/README.md` ("Rules of the TPB sheet stated on 2026-12-19"), in the wording of group G and of the issue-22 page, each with one sentence on what it means in practice. Nothing of this entry stays open.
- **Options and effects.** State it in the README or the decision log, or leave it in `tools/data-corrections-2.md` group G: no effect on scores either way.
- **Recommendation.** State it. Group G (accepted 2026-12-11) already states the rule as "positive means more of the predictor goes with more of the behavior", and applied it by reversing signs only where the paper states that its coding runs the other way; the issue-22 page's wording ("a sign is reversed only where the paper states that its coding runs the other way") is that application, supported by `tools/data-corrections-8.md`. Warrant: those two decided records; writing them down changes no value.
- **Depends on.** Nothing.
- **Earlier check.** Listed among the conventions applied on the issue-22 page.
- **Changed by the 501-row sheet.** Nothing.

### 22-2. Tang & Li (2025) _to_Int rows 424–426 and 428–435: keep the flag, or set them apart as pooled outcomes?
- **Decided and applied 2026-12-19:** keep the flag; do not set apart. The flag of item 5 stays as it was and is not repeated; the decision is recorded after it in the `proposal` column of `data-raw/tpb-design-audit-22.csv` (item 2, the eleven rows). **Stays open:** the authors' per-study data would settle it (Part 3, 22-2-P). 22-J, which this entry was to be decided with, is in Part 2 and is not decided.
- **Options and effects.**
  - Flag only (applied): no effect on scores.
  - All eleven set apart: 501; 340; 35; −.0228 (.0032); .962; 22.92; 424, 425, 426, 428 and 429 leave; no other row moves by more than .15.
  - Row 424 set apart: 501; 344; 35; −.0228 (.0032); .959; 23.08; 424 leaves.
- **Recommendation.** Keep the flag, do not set apart. Warrant: the evidence standard of `tools/data-labels-19.md` (a case the paper does not settle is left alone). The authors' per-study data would settle it.
- **Depends on.** Decide together with 22-J (J makes rows 434 and 435 tests).
- **Earlier check.** Table 3 transcribed once; ranks 40–43 viewed by a checker and the writer.
- **Changed by the 501-row sheet.** Figures only.

### 22-V. Value flags of issue 21: rows 354, 245–249, 235–244, 236–237, 136 and 138
- **Decided and applied 2026-12-19:** no correction; the flags and notes are in the `proposal` column of `data-raw/tpb-design-audit-22.csv` (value flags: rows 354; 246, for Notani's rows 245 to 249; 235 to 244, with the flag of a possibly repeated line on 236 and 237; 136; 138), and the line of row 354 in `data-raw/tpb-label-audit-21.csv` records the decision. **Stays open:** which of the two repeated Nguyen lines is right, and the scale of rows 235 to 244, which the paper does not name; the pages name no reading that would settle either.

The values of rows 354 (round 2 group I) and 245–249 (group D) were decided in round 2; only the notes and flags are open.
- **Options and effects.**
  - No value change; flag 236 and 237 (one printed line repeated); note that the scale of 235–244 is inferred; note the two intervals of row 136 and the total of row 138: no effect on scores.
  - Row 237 unscored: 501; 344; 35; −.0232 (.0031); .959; 22.99.
  - Rows 236 and 237 unscored: 501; 343; 35; −.023280 (.003083); .959184; 22.885375.
  - Nguyen values stored as r: 501; 345; 35; −.0225 (.0034); .959; 23.29; rows 235, 238, 239 and 244 move by more than .25.
- **Recommendation.** No correction; record the flags and notes. Warrant: the round-2 decisions of `tools/data-corrections-2.md` (groups D, E, I) and the evidence standard of issue 19 for the repeated line.
- **Depends on.** Nothing.
- **Earlier check.** The four flagged sources re-read, verdict "holds".
- **Changed by the 501-row sheet.** Row 237 z +0.55 (was +0.99).

### 16-360. Sheeran (2002) row 360: keep as a documented exception to the uncorrected-r convention (includes the question-18 observation that its caveat may rest on a mismatched Kim & Hunter input line)
- **Decided and applied 2026-12-19:** kept as a documented exception, with its caveat; recorded in the `note` of row 360 in `data-raw/tpb-reextraction-2026-12-18.csv`. **Stays open:** whether the caveat's wording is right (it may rest on a mismatched Kim & Hunter input line); settled 2027-01-01 from the published chapter: the caveat stands (Part 3, 16-360-W).
- **Options and effects.**
  - Keep with its caveat: no effect on scores.
  - Sensitivity, not a proposal, row 360 set apart: 501; 344; 35; −.023177 (.003185); .959302; 22.939365; 360 leaves (z +0.00); no row moves by more than .25.
- **Recommendation.** Keep with the caveat. Warrant: the maintainer's decision of 2026-12-11, recorded in `tools/data-corrections-2.md`, "Notes that change no value" (where the row has its old number, 374). Whether the caveat's wording is right needs the version of record of Sheeran (2002), Table 1; no check has seen it.
- **Depends on.** Nothing.
- **Earlier check.** Read only from an accepted manuscript; the Kim & Hunter side confirmed from the text layer by the check of the issue-16 page.
- **Changed by the 501-row sheet.** Sensitivity newly computed.

### 16-MAN. Manning (2009) rows 141, 144, 145: keep as documented exceptions
- **Decided and applied 2026-12-19:** kept as documented exceptions; recorded in the `reason` of the three Manning lines of `data-raw/tpb-reextraction-2026-12-11.csv` (rows 152, 155 and 156 of the 519-row sheet), the record of the round that set their values, because the issue-16 record has no line for Manning. **Stays open:** whether the attenuated column includes the point-biserial step (Part 3, 16-MAN-PB, with the Manning part of 21-KQ).
- **Options and effects.**
  - Keep with caveats: no effect on scores.
  - Sensitivity, rows 141, 144, 145 set apart: 501; 342; 35; −.022867 (.003180); .959064; 22.934805; 141 (−0.63), 144 (+1.23), 145 (−0.53) leave; no row moves by more than .25.
- **Recommendation.** Keep with the caveats. Warrant: the round-2 lines R2-F058, R2-F064 and R2-F066 of `data-raw/tpb-corrections-2.csv`, accepted 2026-12-11: they replaced the stored values with Manning's attenuated values (for example .56 to .46) and recorded the point-biserial caveat. What stays open is only whether the attenuated column still includes the point-biserial step.
- **Depends on.** Decide with the Manning part of 21-KQ (rows 142 and 144) and with 22-G, whose Manning attitude–behavior .30 and PBC–behavior .26 come from the same attenuated column.
- **Earlier check.** Manning's tables read in the text layer only.
- **Changed by the 501-row sheet.** Sensitivity newly computed.

### 16-Q11. Sandberg & Conner rows 307–308: the text gives N 1,879 where Table 2 prints 2,035
- **Decided and applied 2026-12-19:** recorded as a note, no value change, on rows 307 and 308 in the `note` column of `data-raw/tpb-reextraction-2026-12-18.csv`. **Stays open:** whether a value should change once pp. 592 and 596 are read (Part 3, 16-Q11-P).
- **Options and effects.** Record a note: no effect on scores.
- **Recommendation.** Record as a note, no value change. Warrant: the passage the issue-16 page records; no warrant for a value change (a check reading pp. 592 and 596 would give one).
- **Depends on.** Nothing.
- **Earlier check.** None recorded: pp. 592 and 596 not viewed by a check.
- **Changed by the 501-row sheet.** Nothing.

### 22-4R. Issue 22, item 4: adopt the general rule that an earlier pooled correlation printed with an SE belongs in the sheet
- **Decided and applied 2026-12-19:** stated as a general rule of the sheet, in the same three places as 22-6R, with one sentence on what it means in practice; it applies to later sweeps of the sources as well. Which further estimates it adds is a matter for those sweeps.

The page asks for one rule: a pooled correlation over a review's main set, printed with an SE under the conventions and earlier than a label's present benchmark, belongs in the sheet. The decision of 2026-12-19 added the seven rows of groups C, D and E "under the sheet's existing rule" but did not adopt the rule for later sweeps.
- **Options and effects.** State the rule, or leave it unstated: no effect on scores (the seven rows it would have added are rows 495 to 501).
- **Recommendation.** State it. Warrant: the benchmark rule (README, "Quick start", and the README line on the benchmark rule; `tools/decisions-v0.1.0.md`, 2026-12-18), which the decision of 2026-12-19 applied to the seven rows.
- **Depends on.** Nothing; 22-4X and the F to J choice follow it.
- **Earlier check.** The rule's text is on the page (item 4, Recommendation); the decision log line was read by the completeness checker.
- **Changed by the 501-row sheet.** Nothing.

### 22-4X. Issue 22, item 4: leave out Notani (1998), Godin & Kok (1996) and Ouellette & Wood (1998) Table 1 as benchmarks
- **Decided and applied 2026-12-19:** left out as benchmarks (no usable SE); recorded in `data-raw/README.md` ("Rules of the TPB sheet stated on 2026-12-19") and README.md, and in the `proposal` column of the item-4 lines of `data-raw/tpb-design-audit-22.csv` (the five Notani cells, Godin & Kok's attitude–PBC cell and the fifteen Ouellette & Wood Table 1 cells). **Stays open:** a summed N from the study tables could change it (Part 3, 22-4X-N; settled 2027-01-01: the study tables print no N). 22-OW was settled on the same day, and the moderator levels stay (22-I).
- **Options and effects.**
  - Leave them out: no effect on scores.
  - Sensitivity, all five Notani cells with the median-n proxy SE of the intention-behavior file: 506; 350; 35; −.026035 (.002993); .940000; 23.128882; Notani anchors `Att_to_SN`, `Att_to_PBC` and `SN_to_PBC` ahead of Albarracín; rows 495 (+2.36), 496 (+0.23) and 497 (+0.41) enter; 24 rows move by more than .25: 42 +0.47 to +2.59; 43 +0.06 to +0.47; 108 +0.04 to +2.39; 110 +0.09 to +0.51; 121 +0.20 to +2.53; 125 +0.41 to +0.83; 235 +0.58 to +2.68; 237 +0.55 to +0.98; 284 −1.22 to +1.36; 287 −0.37 to +0.03; 294 +0.04 to +2.38; 297 −0.52 to −0.12; 319 −0.98 to +1.41; 321 −0.11 to +0.29; 322 −0.07 to +1.98; 324 −0.09 to +0.32; 419 −1.75 to +0.90; 422 +0.26 to +0.68; 444 −1.07 to +1.49; 445 −1.15 to −0.77; 465 −0.91 to +1.56; 469 +0.23 to +0.65; 492 −0.91 to +0.64; 494 +0.38 to +0.77. The two Notani behavior cells score −1.54 and +0.67.
  - Godin & Kok and Ouellette & Wood Table 1 have no N and no CI: without an SE they cannot be scored or anchor a label, so adding them changes no score.
- **Recommendation.** Leave them out. Warrant: round 2 group D (`tools/data-corrections-2.md`, accepted 2026-12-11) left Notani without an SE because its printed interval is not a CI of the mean; the proxy SE is recorded for the study-level intention-behavior file only (`inst/extdata/tpb-ib/derivations.md`). A summed N from the study tables, which no one has read, would be the test that could change this.
- **Depends on.** 22-4R.
- **Earlier check.** Notani Table 2 and the other two read on page images (audit file, verdict "holds").
- **Changed by the 501-row sheet.** On the 494-row sheet the same line gave −.0254 (.0030), coverage .950 and 23 rows moving.

---

## Part 2. Definite, without a warrant

### 22-A. Corrections group A: move nine Rivis & Sheeran (2003) subset rows (290–292, 294–299) to _TPB labels
- **Options and effects.**
  - Keep the labels and record the subset caveat: no effect on scores.
  - Group A as drafted (`data-raw/tpb-corrections-7-draft.csv`, 33 cells in 9 rows; preview accepts it): 501; 339; 35; −.023321 (.003178); .958702; 22.760098; 290 (−0.39), 291 (+0.14), 292 (−0.63), 294 (+0.04), 295 (−0.54), 297 (−0.52) leave; no other row moves by more than .25 (164 rows that stay scored move a little). Moving only the six rows whose labels hold another source gives the same figures.
  - A with B: 501; 338; 35; −.0229 (.0031); .964; 22.70; the six rows and 305 (−1.99) leave; 468: −2.27 to −1.00.
- **Recommendation.** No recommendation; needs a ruling, recorded in the decision log, on whether rule 3 of `tools/data-labels-19.md` governs relabelling. If it does, rule 3 and the `_TPB` definition warrant the move. Under either choice, reconcile the two audit records (row 298; rows 304–306) as subset estimates; that they are subset estimates is what the paper states (p. 225; Table 2, p. 226), as both pages record.
- **Decided 2027-01-01: the labels stay.** The maintainer answered "Keep, with a written exception". Rule 3 of `tools/data-labels-19.md` now says it: a subset average keeps the normal label when the paper prints no average over its full set. The rows are marked as subset estimates in `data-raw/tpb-label-audit-21.csv` and `data-raw/tpb-design-audit-22.csv`, and the two records now agree. The 33 lines of group A are marked `reject`. No score changed by this. For the record: 42 other reviews have rows under these labels, so the move would have split each of them by one source. McEachan et al. (2016) is another paper that prints both kinds of table; the sheet uses its main one. Since the additions of the same day, rows 296, 298 and 299 are benchmarks with scored tests (`Att_to_DescNorm`, `SN_to_DescNorm`, `PBC_to_DescNorm`), so the commitment of these three labels is a subset estimate.
- **Depends on.** Decide with 22-B. If 22-G is also accepted, see 22-AG. 22-3 changes the SEs of rows 495 and 496, which lines R7-A169 and R7-A173 hold as old values.
- **Earlier check.** A checker confirmed in the text layer that every value and SE of rows 290–299 matches Table 2.
- **Changed by the 501-row sheet.** Was 157 cells in 43 rows that re-anchored three labels on Bamberg & Möser (2007) and moved 29 rows. Now rows 495–497 anchor those labels, A re-anchors no other row and adds no single-domain benchmark. The draft previews.

### 22-B. Corrections group B: move three Rivis et al. (2009) subset rows (304–306) to _TPB labels
- **Options and effects.**
  - Keep: no effect on scores.
  - Group B as drafted (7 cells in 3 rows; preview accepts it): 501; 344; 35; −.0227 (.0031); .965; 23.02; 305 (−1.99, outside its interval) leaves; 468: −2.27 to −1.00 (comes inside its interval).
- **Recommendation.** No recommendation; needs the same ruling as 22-A.
- **Decided 2027-01-01: the labels stay,** with 22-A and for the same reason ("Keep, with a written exception"). Rows 304 to 306 are marked as subset estimates in both audit files; the seven lines of group B are marked `reject`.
- **Depends on.** 22-A (decide together).
- **Earlier check.** A checker read Rivis et al. (2009) p. 3000 and footnote 3 in the text layer.
- **Changed by the 501-row sheet.** The lines that re-anchored row 468 fell away (row 499 anchors `Att_to_MoralNorm`); four own-anchor lines for row 305 are new.

### 22-F. Additions group F: Trafimow et al. (2002) attitude–subjective norm as a test
- **Options and effects.**
  - Do not add: no effect on scores.
  - Add F (add-preview accepts it): 502; 346; 35; −.023036 (.0032); .960; 23.13; new row z −1.25; no existing row moves by more than .25.
- **Recommendation.** No recommendation; needs a simulation comparing the scores when every eligible later estimate is scored against when only the estimates the original coding file extracted are scored.
- **Decided and applied 2027-01-01** (`data-raw/tpb-additions-23.csv`, group F, row 502). The maintainer answered "Add all that qualify": every printed full-set pooled correlation that passes a check against the page and fits the label rules. So the simulation named above was not run first. The text on p. 113 gives k 11 for the intercorrelations, and the title of Table 2 (p. 114) gives N 1,810, so the SE is .047445 and not the drafted .045425, which assumed k 12. z −1.23.
- **Depends on.** Decide F, G, H, 22-ND-M, 22-ND-SK and 22-ND-BD together (the page says that if one is added the others should be); 16-Q14 (the SE rests on the assumed N 1,810); 22-3 (F's anchor is row 495's SE).
- **Earlier check.** Cells re-read on the page image; k and N assumed from the table note.
- **Changed by the 501-row sheet.** Group C, which F needed, is in the sheet; F previews alone.

### 22-G. Additions group G: 14 tests of existing labels (Albarracín, Trafimow, Sheeran et al. 1999, Sandberg & Conner, Manning)
- **Options and effects.**
  - Do not add: no effect on scores.
  - Add G (add-preview accepts it): 515; 359; 37; −.023755 (.0032); .961; 23.96; new z −0.62, +1.80, −0.12, +1.13, −0.62, +1.63, −0.93, +0.54, +1.66, −0.16, −1.10, −0.55, −1.00, +1.00; no existing row moves by more than .25.
  - F to H: 522; 363; 40; −.023524 (.0031); .961; 24.11.
- **Recommendation.** No recommendation; needs the simulation named under 22-F.
- **Decided and applied 2027-01-01** ("Add all that qualify"; `data-raw/tpb-additions-23.csv`, group G, rows 503 to 516). z on the 556-row sheet: −0.59, +1.69, −0.09, +1.10, −0.60, +1.57, −0.94, +0.52, +1.27, −0.16, −1.04, −0.53, −1.00, +1.00. The last two are the only tests of their labels, and such a pair gives z of exactly 1 or −1 whenever τ is estimated from the two rows alone. They carry no information.
- **Depends on.** 22-F, 22-H; 22-A through 22-AG; 22-3 (anchors on rows 496, 371 and 366); 16-Q19 (the attitude–behavior line anchors on row 111); 16-Q14 (Trafimow SEs); 16-MAN (Manning's attenuated column); 22-358 (the PastBeh_to_Int lines anchor on row 358); 21-KQ row 362 (Sheeran et al.'s .43 pools 9 cross-sectional tests, as row 362 does).
- **Earlier check.** Cells re-read on page images.
- **Changed by the 501-row sheet.** Manning's attitude–PBC line is anchored on Albarracín (.431), z −0.16 (was +0.37 on Rivis .16); G now previews.

### 22-AG. Corrections A and additions G touch the same two labels (Att_to_DescNorm, PBC_to_DescNorm)
- **Options and effects (checked on scratch copies with the tool).**
  - A first, then G as drafted: the add step stops on the file's line 14 (Manning, `Att_to_DescNorm`: the file states delta .38, the rule gives .30). G's two DescNorm lines must first be regenerated with their own estimate and SE as anchor (Manning 2009, .30 and .16); the two Manning rows then become benchmarks and are not scored.
  - G first, then A as drafted: the corrections step does not stop. It applies all 40 lines and leaves the two Manning rows anchored on Rivis & Sheeran (2003) rows that are now in other labels, so the sheet breaks the benchmark rule. The rows are 514 and 515 when G is appended alone, 515 and 516 when F is appended before G. A would need eight more lines (four anchor cells for each Manning row).
- **Recommendation.** If both are accepted, apply A first and regenerate G's two lines before applying G. Warrant: the benchmark rule (README; `tools/decisions-v0.1.0.md`, entry "Decided 2026-12-19, on the merges and on issue #22") and the add step's check in `tools/apply-tpb-corrections.R`; the corrections step only checks old values, which is why the other order fails without a warning.
- **Fell away 2027-01-01.** Corrections A were not applied (22-A), so the two DescNorm lines of group G kept their drafted anchors.
- **Depends on.** 22-A and 22-G both accepted.
- **Earlier check.** Confirmed in both orders by three independent runs in this round.
- **Changed by the 501-row sheet.** New: on the 494-row sheet A also re-anchored other labels and the interaction was not recorded.

### 22-H. Additions group H: past behavior with attitude, norm and PBC (Albarracín benchmarks, Sandberg & Conner tests)
- **Options and effects.**
  - Do not add: no effect on scores.
  - Add H (add-preview accepts it): 507; 348; 38; −.022871 (.0031); .960; 23.17; new tests z −1.00, −1.00, −0.37; no existing row changes z.
- **Recommendation.** No recommendation; needs the simulation named under 22-F.
- **Decided and applied 2027-01-01** ("Add all that qualify"; `data-raw/tpb-additions-23.csv`, group H, rows 517 to 522). Three new labels, `PastBeh_to_Att`, `PastBeh_to_SN` and `PastBeh_to_PBC`, with Albarracín et al. (2001) as benchmark. Hagger & Hamilton (2024) add a second test to each (22-ND-X). z of the Sandberg & Conner rows: −1.17, −1.83, −0.37.
- **Depends on.** 22-F, 22-G.
- **Earlier check.** A checker found that the pairs form scored tests; confirmed by the writer's run.
- **Changed by the 501-row sheet.** No cell; summary figures only.

### 22-I. Additions group I: ten Somoray et al. (2024) overall estimates (Table 2)
- **Options and effects.**
  - Do not add, keep the 27 Somoray moderator levels: no effect on scores.
  - Add I, keep the levels (add-preview accepts it): 511; 355; 35; −.0228 (.0032); .958; 23.90; new z −0.77, −0.11, −0.02, −0.19, +2.19, +0.79, −0.34, −0.68, −0.18, +0.00; no existing row moves by more than .25.
  - 1(d1): Somoray's overall rows and Ouellette & Wood's Table 1 rows replace the levels: 513; 325; 35; −.0240 (.0031); .960; 21.09; the 27 Somoray levels leave.
  - 1(d2): as d1 with the McEachan levels set apart: 513; 275; 35; −.0210 (.0024); .956; 18.15.
- **Recommendation.** No recommendation; needs the item-1 simulation (22-1).
- **Decided and applied 2027-01-01** ("Add all that qualify"; `data-raw/tpb-additions-23.csv`, group I, rows 523 to 532). The 27 levels of this review stay in the sheet, set apart and never scored (22-1), so no estimate is counted twice. Options 1(d1) and 1(d2) are not needed. z: −0.76, −0.11, −0.02, −0.19, +2.07, +0.80, −0.33, −0.67, −0.18, +0.00. Subjective norm with behavior (+2.07) lies outside its 95% interval.
- **Depends on.** 22-1 (decide 22-1 first); 22-3 (anchors on rows 495, 496, 371 and 457); 16-Q19 (the attitude–behavior line anchors on row 111); 22-OW for the d1 and d2 lines.
- **Earlier check.** Table 2 read by the item-1 reader (verdict "holds"); no separate re-read of the ten values recorded.
- **Changed by the 501-row sheet.** Three anchor columns now name Albarracín (.4372, .431, .2691); I now previews.

### 22-J. Additions group J: Bednall et al. (2013) altruism and knowledge with intention
- **Options and effects.**
  - Do not add: no effect on scores.
  - Add J (add-preview accepts it): 503; 347; 37; −.0229 (.0031); .960; 23.10; 435 (−0.24) and 434 (+1.00) enter the scored set; no other row changes z.
  - Altruism only / knowledge only: 346 scored; −.0230; 23.10 / 23.08.
  - F to J: 534; 375; 42; −.0232 (.0031); .960; 24.94.
- **Recommendation.** No recommendation; needs a reading of the item content of Bednall's and Tang & Li's altruism and knowledge measures under rule 1 of `tools/data-labels-19.md` (the join rests on the name only).
- **Decided and applied 2027-01-01: altruism only** ("Join altruism only"; `data-raw/tpb-additions-23.csv`, group J, row 533). Bednall et al. (.221) become the benchmark of `Altruism_to_Int`, and row 435 (Tang & Li, .20) is now its only test (z −0.24). Knowledge stays apart; its line is marked `reject`. *What the papers say, read 2027-01-01:* Bednall et al. (p. 91) call the altruism measures inconsistent in meaning. Their supplement describes the variable as a motive to increase the welfare of others. 16 of the 18 knowledge studies in Tang & Li's Table 3 are not about blood donation. The two reviews share studies (altruism: Ferguson et al., 2008; Lemmens et al., 2009; Reid & Wood, 2008; knowledge: Lemmens et al., 2005, 2009), so the test is not independent of its benchmark. That both altruism pools mean one construct is our judgment, not a statement of either paper.
- **Depends on.** 22-2 (decide together).
- **Earlier check.** Bednall's lines re-read on the page image.
- **Changed by the 501-row sheet.** No cell; summary figures only.

### 22-ND-M. Never drafted: Manning (2009) injunctive-norm cells (3 tests)
- **Options and effects.**
  - Do not add: no effect on scores.
  - Add the three cells (SEs rounded to four decimals): 504; 348; 36; −.0230 (.0032); .960; 23.25; new z −1.32, −0.11, +0.48; no existing row moves by more than .25.
- **Recommendation.** No recommendation; needs the simulation named under 22-F. Drafting first needs the SEs recorded to full precision.
- **Decided and applied 2027-01-01** ("Add all that qualify"; `data-raw/tpb-additions-23.csv`, group K, rows 534 to 536, SEs at full precision). z −1.33, −0.12, +0.48.
- **Depends on.** 22-F, 22-G, 22-H; 16-MAN (same table).
- **Earlier check.** Cells re-read on page images.
- **Changed by the 501-row sheet.** The SN–PBC cell is tested against Albarracín .2691 (z −0.11; was +0.38).

### 22-ND-SK. Never drafted: Schlaegel & Koenig (2013) self-efficacy with intention, observed .23 (includes the missing-estimate part of issue-16 question 3)
- **Options and effects.**
  - Do not add: no effect on scores.
  - Add as a test, SE .0164 by rule D2: 502; 346; 35; −.0232 (.0032); .962; 23.03; new z −1.15; 77: −0.97 to −0.41; 134: −1.96 to −0.89 (comes inside its interval). With the N-rule SE: same summary, new z −1.11.
  - Placed before row 56, where it anchors the label: 346 scored; −.0235 (.0031); 23.11.
  - F to H with both never-drafted entries: 526; 367; 41; −.0236 (.0031); .965; 24.22.
- **Recommendation.** No recommendation; needs the simulation named under 22-F. For the SE, rule D2 (`tools/data-corrections-16.md`, decided 2026-12-19) gives .0164, but D2 was decided for the eleven Schlaegel & Koenig rows; using it for a new cell extends it, which is not decided.
- **Decided and applied 2027-01-01** ("Same construct"; `data-raw/tpb-additions-23.csv`, group L, row 537). The row enters `SE_to_Int`. Its SE is .008214 (.01 × .23/.28, Table 7), not .0164: the rule of 16-D3 takes the analysis that pools the most studies. z −2.00 (−1.999), just outside the 95% interval. **Do not read this as a clear miss.** Table 7 also prints a 90% interval for the corrected mean (.25 to .30, p. 310) that is wider than an SE of .01 allows. It implies an SE of .0105 to .0125 for this row, and with either the row lies inside its interval (z −1.89 or −1.80). Row 77 moves to −0.66 and row 134 to −1.38, inside its interval.
- **Depends on.** 22-F to 22-H; 16-Q3L (whether `ESE` and `SE_to_*` are one construct decides the label).
- **Earlier check.** Table 4 self-efficacy cell re-read on the page image; rc .28 re-read from the text layer by the issue-16 check; observed .23 not re-read by that check.
- **Changed by the 501-row sheet.** Nothing in its cells.

### 22-ND-BD. Never drafted: Bednall et al. (2013) number of past donations with behavior (.271) and with intention (.279)
Recorded in the audit file with SEs .041071 (k 8, N 3,405) and .044388 (k 11, N 2,553) and the condition that reading donation count as past behavior is inferred.
- **Options and effects** (computed in this round).
  - Do not add: no effect on scores.
  - With behavior (test of `PastBeh_to_Beh`, benchmark Sheeran et al. 1999, .36): 502; 346; 35; −.022890 (.003164); .959538; 23.112575; new z −0.56; no existing row moves by more than .25.
  - With intention (test of `PastBeh_to_Int`, benchmark row 358, .37): 502; 346; 35; −.022987 (.003156); .959538; 23.114595; new z −0.45; no existing row moves by more than .25.
  - Both: 503; 347; 35; −.022808 (.003172); .959654; 23.147355; no existing row moves by more than .25.
- **Recommendation.** No recommendation; needs the simulation named under 22-F, and a rule-1 reading of whether donation count is past behavior.
- **Decided and applied 2027-01-01** ("Add all that qualify"; `data-raw/tpb-additions-23.csv`, group M, rows 538 and 539). The rule-1 reading is done: the supplement of Bednall et al. defines the variable as the number of earlier donations, and the item asks for the donations of a stated period. We read this as past behavior. z −0.39 and −0.49. The sample sizes that the supplement lists do not add up to the printed N; the printed N is not used for these SEs, which come from the intervals.
- **Depends on.** 22-F to 22-H; 22-358 (the intention line is scored against row 358).
- **Earlier check.** Both lines re-read on the page image (audit file, "holds with a condition").
- **Changed by the 501-row sheet.** New; not computed before.

### 16-D3. Row 336 (Schlaegel & Koenig, perceived feasibility with intention): which printed table to store
- **Options and effects.**
  - Keep rc .41, SE .03 (the sheet): no effect.
  - Table 6 observed r .33, SE .024146 (`data-raw/tpb-corrections-5-deferred.csv`, R5-S023, R5-S024; preview accepts them): no effect on scores; no row's z changes (row 336 is the only row of its label).
  - Table 9 observed r .37, SE .024667 (rule ii) or .023352 (rule ii-b), not drafted: no effect on scores.
- **Recommendation.** No recommendation; needs a stated rule of the sheet for which model to take when a paper prints two, recorded in the decision log. A simulation cannot settle it: the row is not scored.
- **Decided and applied 2026-12-21** (`data-raw/tpb-corrections-10.csv`, group A; "Go head with the proposed rule, as long as it is justified"). Precedent for the rule: published umbrella reviews keep the larger of two overlapping datasets (PMC8429329) or the one with more associations (PMC8259334). It is a practice, not a formal standard; others choose by recency or quality. The rule: *when a paper prints the same relation from two analyses, take the analysis that pools the most studies of that relation; if both pool the same studies, keep the table from which the sheet takes the paper's neighboring rows.* It gives Table 6 (36 studies, N 30,850) over Table 9 (29 studies, N 24,285), so r .33 with SE .024146. Reason: the sheet stores a review's overall estimate of a relation, and the analysis with more of its studies is the fuller summary; the smaller one drops studies only because they lack other variables of the integrated model. Rows 335 and 337, the other two rows of this model, already come from Tables 5 and 6. No score changes.
- **Depends on.** Decide with 16-337.
- **Earlier check.** rc .41, SE .03 and r .33 checked on the page in the proposal check of 2026-12-19; Table 9 .37 and Table 7 .45 rest on the readers.
- **Changed by the 501-row sheet.** Nothing; the old values still match.

### 16-337. Row 337 SE: .03 of Table 5 (applied) or .02 of Table 7
- **Options and effects.**
  - Keep .023333: the sheet.
  - .015556 (`data-raw/tpb-corrections-8-draft.csv`, group B, R8-B001; preview accepts it): no effect on scores; no row's z changes.
- **Recommendation.** No recommendation; needs a stated rule for choosing between two SEs one paper prints for the same estimate. The row is not scored, so a simulation cannot settle it.
- **Decided 2026-12-21.** The rule of 16-D3 keeps .023333: the estimate comes from the model of Tables 5 and 6, so its SE does too. No change to the sheet.
- **Depends on.** 16-D3.
- **Earlier check.** .03, rc .18 and r .14 verified on the page; .02 rests on the readers.
- **Changed by the 501-row sheet.** Nothing in figures; the draft line is new.

---

## Part 3. Questions that need a simulation, a paper, a rule or a confirmation

### 22-1. May moderator levels (93 rows, 81 scored) count as tests of an overall benchmark?
- **Decided and applied 2026-12-20: option (c2), all 93 levels set apart.** After the moderator-level simulation (`studies/sim4-moderator-levels/`, record C) the maintainer was asked "Which sheet should 0.1.0 ship with: the present one, or the one with the 93 moderator-level rows set apart?" and answered "Set the 93 apart". Applied through `data-raw/tpb-corrections-9.csv` (each row its own label and its own commitment, as the preview of this entry did); the figures are those of the (c2) line below, exactly. 16-LI (rows 117 to 120) is settled with it; 22-I (d1, d2: rows that would replace levels) stays open.
- **Options and effects.**
  - Column only (applied): no effect on scores.
  - (c2) all 93 levels set apart: 501; 264; 35; −.020717 (.002436); .962121; 17.361333; the 81 scored levels leave; 228: −0.39 to −1.00.
  - McEachan 2011 levels set apart: 501; 295; 35; −.0203 (.0023); .953; 20.14.
  - Han & Stoel set apart: 501; 339; 35; −.0232 (.0032); .962; 22.58; no other row moves more than .13.
  - (d1), (d2): see 22-I.
- **Recommendation.** No recommendation; needs a simulation in the style of sim2 in which reviews print an overall estimate and moderator levels that differ and share studies, comparing coverage, CRPS skill and its clustered SE when levels versus overall estimates are scored.
- **Depends on.** 16-LI (c2 sets apart rows 117–120, the same rows). 22-I depends on it.
- **Earlier check.** Mapping and count reproduced by the number checker; Han & Stoel read in Table 3.
- **Changed by the 501-row sheet.** Figures only (c2 was 257 scored, −.0217).

### 22-3. Seventeen benchmarks with a small SE (flagged): change their SEs, and what else of item 3 is open
- **Options and effects.**
  - (d) flag only (applied): no effect on scores.
  - (b′) heterogeneity-aware SE for all 17: 501; 345; 35; −.0232 (.0031); .959; 23.08; 205: −0.92 to −0.54; 210: +1.00 to +0.75.
  - (c) ratio above 3 only (rows 371, 279, 455, 64, 69, 454, 65, 496): 501; 345; 35; −.0231 (.0031); .959; 23.08; 205 moves to −0.54.
  - Rows 495 and 496 only: 501; 345; 35; −.0231 (.0031); .959; 23.08; no row moves by more than .25.
- **Open parts besides the SEs** (no effect on scores): a written statement that the decided SE rule is the literal rule plus the chi-square exception; recording the SE basis and ratio for every benchmark, not only the 17 (in the audit file, later beside `tpb-se-checked.csv`); and the later statistic-type or SE-method column that `tools/data-corrections-2.md` group K names.
- **Recommendation.** No recommendation on the SEs; needs a simulation with known heterogeneity comparing fixed-effect and random-effects benchmark SEs. The precedents of rounds 1 and 2 replaced intervals that were r ± 1.96 SD misread as CIs; group I also gave heterogeneity as a reason for its choice of the chi-square SE, but no precedent replaced a printed fixed-effect CI, so they are no warrant for (b′). The count of 17 was confirmed by the maintainer on 2026-12-19 with its condition (15 without reading Albarracín's Q as the chi-square); the SEs themselves are not decided.
- **Decided 2027-01-01: the SEs stay.** The maintainer answered "Keep the printed SEs". The 17 benchmarks stay flagged, and the flag in `data-raw/tpb-design-audit-22.csv` now gives the comparison: with the heterogeneity-aware SE for all 17, the 501-row sheet of 2026-12-19 gave CRPS skill −.0232 instead of −.0231, the same coverage (.959) and the same signed TQ (23.08), and only two rows moved by more than .25. The reason the choice hardly matters: τ is estimated separately and enters the predictive SD twice, so a small SE of the benchmark adds little. For tests, not benchmarks, the same gap can be larger: the N-rule SEs of Xiao & Wong (2020, rows 483 to 488) are 4 to 8 times smaller than a random-effects SE would be. The open parts named above moved to 23-SE (Part 4), which is decided.
- **Depends on.** 22-A, 22-F, 22-G and 22-I: (b′), (c) and the "rows 495 and 496" line change SEs of benchmarks that those drafts copy into their anchor cells (rows 495, 496, 371, 457, 366), so applying any of them first would make those drafts stop or go stale. 22-VdP (the Van den Putte ratios).
- **Earlier check.** Ratios recorded in the audit file; SEs of rows 495–496 computed 2026-12-19 outside the page's checks.
- **Changed by the 501-row sheet.** 17 benchmarks, not 18; (c) covers 8 rows, not 10.

### 22-7. A rule about benchmarks from a single behavior domain, and the rest of the accepted caveat
- **Options and effects.**
  - (i) caveat only (applied in README "Choosing a starting point", "Status and validation" and `?qtpR`): no effect on scores.
  - (ii) earliest multi-domain benchmark: not recomputed; on the sheet before rounds 5 and 6, B1: 322 scored, .978, −.0251 (.0034), 21.85; B3: 319 scored, −.0215 (.0032), 22.17. Rows and labels with scored rows not recorded.
- **Open remainder of the caveat.** The clause in the benchmark figure's caption (`tools/benchmark-figure.R`) and the sentence in "Quick start" that the page proposed were not done (decision log, item 5, "Not done"). No effect on scores.
- **Recommendation.** On the rule (2026-12-11, before the simulation): no recommendation; needs a simulation with between-domain heterogeneity comparing earliest-overall and domain-matched benchmarks (`tools/decisions-v0.1.0.md`, 2026-12-11, sends start rules to simulation). On the remainder: whether to add the clause and the sentence is not decided.
- **Settled 2027-01-01, the rule by simulation and the two texts as the next point says. How it went:** the maintainer answered "Simulate first". The simulation is done (`studies/sim21-one-behavior-start`): **keep the earliest estimate as the benchmark, option (i)**. Its rule was fixed before the full run, but it had been changed after a pilot whose line was "broader start" (the protocol says why), and the verdict was nearly certain by calculation. The run compared the earliest estimate with the first review of several behaviors (option ii). Matched benchmarks were not simulated: one matched by behavior can score only 22 of the 174 rows, and one matched by domain 98, of which 78 already start from the earliest estimate. Such a start added at most .012 to the miss rate (limit .025). The README and `?qtpR` name the relations in which it can add more (eight then, seven after 23-GK). On the 556-row sheet 27 of the 46 labels with scored rows have a single-domain benchmark (19 of 35 before): three past-behavior labels (condom use), altruism (blood donation) and four labels of Schlaegel & Koenig (2013, starting a business) came in. They hold 174 of the 319 scored rows. After the last corrections of that day (23-GK) it is 25 of 46 labels with 119 of 323 scored rows: `PBC_to_Int` and `PBC_to_Beh` now start from a review of several health behaviors.
- **The two texts, 2027-01-01.** The sentence stands in "Quick start" of the README. The clause in the caption of the benchmark figure is not needed any more: none of the four starting values in that figure comes from a review of a single behavior domain (Van den Putte, 1993, twice; Sheppard et al., 1988; Godin & Kok, 1996).
- **Depends on.** Nothing.
- **Earlier check.** Domain classing checked; the count 125 corrected to 122. The count 19 of 35 was confirmed by the maintainer on 2026-12-19.
- **Changed by the 501-row sheet.** 19 of 35 labels with scored rows have a single-domain benchmark (was 13 of 33).

### 22-MC. Implementation choices of issue 22, items 4 and 5, still to be confirmed
The decision log lists choices the implementers made where the decision left a detail open. The two counts (19 of 35; 17) are confirmed; these are not: the behavior of the `add` step; moving the seven accepted lines into their own file; caveats in the `reason` column rather than a new column of `tpb.csv`; the order of the steps; which records were left as written; the form of the `moderator_level` column; the `levels` step; the form of the flags in the audit file; where the Topa & Moriano line is stated; where the single-domain caveat is stated; changing "99" to 93 in the README only; the README's wording of the small-SE flag; the wording of the fixed-effect caveat; and the note on the corrections draft (its statement that the draft was not recomputed no longer holds: the draft was recomputed on the 501-row sheet).
- **Options and effects.** Confirm or change each: no effect on scores.
- **Recommendation.** No recommendation; these are the maintainer's to confirm.
- **Confirmed 2027-01-01.** The maintainer answered "Confirm them all".
- **Depends on.** Nothing.
- **Earlier check.** As recorded in `tools/decisions-v0.1.0.md`.
- **Changed by the 501-row sheet.** Nothing.

### 22-358. Row 358 (Sheeran & Taylor, 1999), the PastBeh_to_Int benchmark: the table prints .37, the text .35
- **Options and effects.**
  - Keep .37 with a caveat: no effect on scores.
  - Sensitivity, .35 stored (same SE): 501; 345; 35; −.023064 (.003155); .959420; 23.076395; no row moves by more than .25.
- **Recommendation.** No recommendation; needs Table 2, p. 1657, read on the page image (the text layer misaligns the rows).
- **Settled by reading 2027-01-01: .37 stays.** Table 2 (p. 1657) and the text on p. 1666 both print .37, and the printed interval fits .37 and not .35. The .35 on p. 1659 is a slip.
- **Depends on.** 22-G and 22-ND-BD, whose PastBeh_to_Int lines anchor on this row.
- **Earlier check.** None recorded beyond the page's note.
- **Changed by the 501-row sheet.** Sensitivity newly computed.

### 22-BM. Bamberg & Möser (2007): what "true" correlations means in the title of Table 2
The method describes only Fisher-z back-transformation, so no reliability correction was inferred; a reconstruction of 2027-01-01 confirms this (below). It bears on four benchmarks added on 2026-12-19 (rows 498–501) and on eleven earlier rows of the source (33–43).
- **Options and effects.**
  - Keep as uncorrected: no effect on scores.
  - Sensitivity, rows 498–501 set apart: 501; 341; 33; −.022663 (.003151); .964809; 22.910965; 51 (−1.45), 305 (−1.99), 471 (−1.00), 472 (−0.39) leave; 468: −2.27 to −1.00; 473: −1.05 to +1.00.
  - Sensitivity, all fifteen Bamberg & Möser rows set apart: 501; 330; 33; −.022311 (.003376); .969697; 21.900166; 15 rows leave; 59, 428, 462, 468 and 473 move by more than .25.
- **Recommendation.** No recommendation; needs a passage of the paper that says whether the "true" correlations are corrected.
- **Settled by reading 2027-01-01: no reliability correction.** The method section describes none, and four printed pools were recomputed from the correlations plotted in the paper without a correction. Rows 33 to 43 and 498 to 501 stay as they are. This is a reconstruction, not a statement of the paper.
- **Depends on.** 22-B (row 499 anchors `Att_to_MoralNorm`).
- **Earlier check.** Tables 1–3 read on page images by the reader and a checker.
- **Changed by the 501-row sheet.** New.

### 22-OW. Ouellette & Wood (1998), Table 1: PBC with intention printed +.49 while both moderator levels are negative
- **Options and effects.** No SE, so no effect on scores in any line, including 1(d1) and 1(d2).
- **Recommendation.** No recommendation; needs a reading of the paper's coding for that cell.
- **Settled by reading 2027-01-01: the printed +.49 is a sign error for −.49.** The table notes and a sentence on p. 60 say that control is coded as difficulty there. If the Table 1 rows are ever added, perceived control with intention would be stored as +.49 after reversal, as rows 254 and 260 were, and the other control cells would be reversed too.
- **Depends on.** 22-I and 22-1 (d1, d2).
- **Earlier check.** Table 1 read on the page image (audit file, "holds with a condition").
- **Changed by the 501-row sheet.** Nothing.

### 22-VdP. Van den Putte (1993), Table 3: the scale of the printed SD is not settled
In eight lines s.d.² exceeds the printed population variance by about .002, which suggests an observed SD. This bears on the item-3 ratios of rows 454, 455 and 457.
- **Options and effects.** No definite value: no effect on scores.
- **Recommendation.** No recommendation; needs a reading of the paper's definition of its s.d.
- **Settled by reading 2027-01-01: the printed s.d. is the observed SD.** That was already worked out in `inst/extdata/tpb-ib/derivations.md`. The sentence on p. 17 and the arithmetic of eight lines (not four) support it, and the match is exact for two of the five correlations. The paper prints no formula. The ratios 3.23, 3.65 and 2.97 of item 3 stay.
- **Depends on.** 22-3.
- **Earlier check.** None recorded beyond the reader.
- **Changed by the 501-row sheet.** Nothing.

### 22-ND-X. Other test-only cells with no recorded SE, and one-row labels
- Schlaegel & Koenig Table 4: attitude–SN .27, attitude–PBC .41, SN–PBC .27 (observed). Rule D2 needs the printed SE of the corrected value, which is not recorded.
- Hagger & Hamilton (2024): SN–behavior .378. Conner et al. (2015): SN with instrumental attitude .310 and with PBC .259. Known leads from issue 21; no SE recorded.
- One-row labels that no later source tests (Albarracín's belief composites, Trafimow's difficulty and control intercorrelations, Sandberg & Conner's past behavior with regret; Bednall's other lines): adding them changes no score.
- Bednall's anticipated anxiety and satisfaction: recorded as new labels by choice under the issue-19 rules; as one-row labels they change no score.
- **Options and effects.** Not computed for the first two groups (no SE); no effect on scores for the others.
- **Recommendation.** No recommendation; needs the SEs recorded from the papers, then the simulation named under 22-F.
- **Decided and applied 2027-01-01** ("Add all that qualify"; `data-raw/tpb-additions-23.csv`, groups N and O). *Added:* ten cells of Hagger & Hamilton (2024), rows 540 to 549, from supplement Table E1 and not adjusted ("Plain averages"). Subjective norm with behavior is .268 there (CI .230 to .306, SE .019388); the .378 above is the adjusted value (Table 1, CI .340 to .416). And subjective norm with PBC of Conner et al. (2015), .259, SE .011927 by the N rule, row 550. *Left out:* Conner's .310 for subjective norm with instrumental attitude (SE .011556), because instrumental attitude is kept apart from attitude and no other source has this pair. And the three Schlaegel & Koenig cells (.27 with N 23,752; .41 with N 17,773; .27 with N 18,076): the paper prints no SE, interval or Q for them anywhere, and the decision of 2026-12-19 (D2) set the SE rule for this paper and rejected the N rule. For Zaremohzzabieh et al. (2019) no such decision exists, so their cells entered with the N rule. The two papers are treated differently because of that earlier decision, not because the papers differ; see 23-NR (Part 4). The one-row labels stay out; see 23-NL.
- **Depends on.** 22-F to 22-H.
- **Earlier check.** Values recorded by the readers (issue 22, item 4; issue 21, "Found along the way").
- **Changed by the 501-row sheet.** Nothing.

### 16-Q3L. Are entrepreneurial self-efficacy (ESE) and the SE_to_* labels one construct?
- **Options and effects.** Leave as recorded: no effect on scores.
- **Recommendation.** No recommendation; needs a reading of the definitions of entrepreneurial self-efficacy against the `SE_to_*` sources under rule 1 of `tools/data-labels-19.md`.
- **Decided 2027-01-01: one construct with intention.** The maintainer answered "Same construct". Schlaegel & Koenig (2013, .23) and Zaremohzzabieh et al. (2019, .253) enter `SE_to_Int` (`data-raw/tpb-additions-23.csv`, rows 537 and 556). `ESE_to_PDes` and `ESE_to_PF` keep their names, because no source outside entrepreneurship has these outcomes. This is our choice, not a statement of the papers.
- **Depends on.** Nothing. 22-ND-SK depends on it.
- **Earlier check.** Not re-read by a check.
- **Changed by the 501-row sheet.** Nothing.

### 16-LI. Li et al. (2019) rows 117–120: corrected or uncorrected correlations?
- **Options and effects.**
  - Keep: no effect on scores.
  - Sensitivity, rows 117–120 set apart: 501; 341; 35; −.022737 (.003180); .961877; 22.941258; 117 (−0.89), 118 (−0.38), 119 (−2.19), 120 (−0.64) leave; no row moves by more than .25.
  - Sensitivity, rows 360, 141, 144, 145 and 117–120 set apart: 501; 337; 35; −.022636 (.003236); .961424; 22.655798.
- **Recommendation.** No recommendation; needs a reading of Li et al.'s methods on whether a correction was applied.
- **Settled by reading 2027-01-01, with 22-1.** The abstract mentions a correction for measurement error, but pp. 12 and 13 describe zero-order correlations only. The rows stay as stored. They are moderator levels, set apart and never scored.
- **Depends on.** 22-1 (the same rows are moderator-level rows).
- **Earlier check.** Round 1 and 2 records and this round's readers.
- **Changed by the 501-row sheet.** Sensitivity newly computed.

### 16-Q12. Hausenblas row 6 (Int_to_Beh) pools 24 intention and 8 behavioral-expectation effect sizes
- **Options and effects.**
  - Keep: no effect on scores.
  - Sensitivity, row 6 set apart: 501; 344; 35; −.023085 (.003171); .959302; 22.966637; 6 leaves (−0.47); no row moves by more than .25.
- **Recommendation.** No recommendation; needs a rule-1 reading of whether behavioral expectation counts as intention, or an expectation-free estimate in the paper.
- **Settled by reading 2027-01-01: row 6 stays.** Its benchmark, Sheppard et al. (1988), pools the same two measures, so under rule 1 both mean the same thing. The value for intention alone is g 1.04, r .461, on 24 effects; its SE of about .028 is our inference. It is a moderator level and does not replace the overall value (22-1).
- **Depends on.** Nothing.
- **Earlier check.** None recorded.
- **Changed by the 501-row sheet.** Sensitivity newly computed.

### 16-Q14. Trafimow rows 446, 447, 449, 450: p. 113 gives N 2,692 against the N 1,810 used for the SE
- **Options and effects.** Keep N 1,810: no effect on scores. No definite alternative SE.
- **Recommendation.** No recommendation; needs a reading of the appendix and p. 113 that says which N belongs to the pooled correlations.
- **Settled 2027-01-01: N 1,810 stays.** 2,692 is not the N of Table 1. The appendix and the printed statistics imply about 1,950, but no page prints that total for the correlations. 1,810 is the value printed in the title of Table 2 and was accepted on 2026-12-11. The choice does not change a score in the third decimal.
- **Depends on.** 22-F and 22-G (their Trafimow SEs use the same assumed N); 22-6F (row 450 is the `PC_to_Int` benchmark its options are scored against).
- **Earlier check.** Round 1 recorded the appendix total of 1,948 (C107); p. 113 not viewed by a check.
- **Changed by the 501-row sheet.** Nothing.

### 16-359. Sheeran (2002) row 359 is an experimental contrast; its interval looks fixed-effect beside χ²(14) = 36.59
- **Options and effects.** Keep, or set apart: no effect on scores either way (only row of `ImplInt_to_Beh`).
- **Recommendation.** No recommendation; needs the version of record of Sheeran (2002), Table 1.
- **Settled by reading 2027-01-01** (Table 1.5, p. 13, and p. 14 of the published chapter; the accepted manuscript has it as Table 5). The row is an experimental contrast: d .70 converted to r .33, 15 samples. Its printed interval (.29 to .38) is a fixed-effect interval: recomputed .289 to .377, against .236 to .392 with random effects. The published chapter prints an overall n of 1,611 where the manuscript has 1,609. The row stays, flagged; it is never scored.
- **Depends on.** Nothing.
- **Earlier check.** Sheeran Table 1 not seen by a check.
- **Changed by the 501-row sheet.** Nothing.

### 16-Q19. Kim & Hunter (1993a) row 111, the Att_to_Beh benchmark, includes multiple correlations
- **Options and effects.**
  - Keep: no effect on scores.
  - Sensitivity, row 111 set apart (row 11, Hausenblas 1997, .387, becomes the benchmark): 501; 344; 35; −.020732 (.002745); .959302; 23.242956; 11 leaves (−0.52); 22 rows move by more than .25, among them 34: −0.29 to +0.21; 46: −1.52 to −1.22; 124: −0.26 to +0.31; 146: −1.70 to −1.44; 165: −1.22 to −0.85; 167: −1.05 to −0.65; 241: −0.39 to +0.12; 276: −0.74 to −0.34; 328: −0.21 to +0.35; 361: −0.93 to −0.50; 396: +0.63 to +1.28; 403: −0.51 to −0.05; 410: −0.30 to +0.22; 421: −0.99 to −0.58.
- **Recommendation.** No recommendation; needs a reading of how many pooled correlations are multiple correlations, judged under rule 3 of `tools/data-labels-19.md`.
- **Settled as far as the paper allows, 2027-01-01: row 111 stays.** The paper does not say how many of its inputs are multiple correlations. Most of the pool cannot be, because one survey (Bowers, 1968) holds 58.6% of N. From an assumed list of studies the effect on the mean is about .01. Kim & Hunter (1993b), row 112, has the same rule and probably a larger share; it was set apart on the same day (23-KH, Part 4).
- **Depends on.** 22-G and 22-I (their attitude–behavior lines anchor on row 111).
- **Earlier check.** None recorded: row 111 rests on the two readers.
- **Changed by the 501-row sheet.** Sensitivity newly computed.

### 16-Q9. Rows 176 and 202 (McEachan 2011) store their SE unrounded
- **Options and effects.** Leave as stored: no effect on scores.
- **Recommendation.** No recommendation; needs a stated rule on stored precision (many SEs are stored at full precision, for example rows 436–445).
- **Settled 2027-01-01 by a rule** (`data-raw/README.md`): an SE is stored as computed; an SE set in a correction round is stored to at most six decimals; a stored SE is not rounded again. It describes every SE of the sheet as it is, so no cell changes. It rests on the practice of the sheet, not on a paper.
- **Depends on.** Nothing.
- **Earlier check.** None beyond the readers.
- **Changed by the 501-row sheet.** Nothing.

### 21-KQ. Kind-of-quantity flags of issue 21: rows 101, 329, 362, 226, 232, 132, and Manning rows 142 and 144 (point-biserial step)
Row 101 is a covariate-adjusted pooled correlation; row 329 is mostly past behavior; row 362 is half cross-sectional; rows 226, 232 and 132 include converted regression coefficients or odds ratios; for rows 142 and 144 the paper does not say whether the attenuated column includes the point-biserial step (this one question is named on the issue-22 page, in "Not settled by any paper"; the others are not taken up there). Row 425 is part of 22-2.
- **Options and effects** (sensitivities, not proposals).
  - Flag only: no effect on scores.
  - Row 101 set apart: 501; 344; 35; −.023250 (.003121); .959302; 22.936630; 101 leaves (+1.04).
  - Row 329 set apart: 501; 344; 35; −.022841 (.003238); .962209; 23.049860; 329 leaves (+2.76).
  - Row 362 set apart: 501; 344; 35; −.022877 (.003225); .959302; 23.060527; 362 leaves (+1.90).
  - Rows 226, 232, 132 set apart: 501; 342; 35; −.023129 (.003170); .959064; 22.978008; 132 (−0.11), 226 (−1.60), 232 (+0.82) leave.
  - Rows 142, 144 set apart: 501; 343; 35; −.022983 (.003172); .959184; 22.990400; 142 (−0.27), 144 (+1.23) leave.
  - All eight set apart: 501; 337; 35; −.022769 (.003303); .961424; 22.696163; the eight leave; no other row moves by more than .25.
- **Recommendation.** No recommendation; needs, row by row, a reading under rule 3 of `tools/data-labels-19.md` of the passage each flag names.
- **Row 101 decided and applied 2027-01-01,** together with rows 100, 102, 103 and 104, which hold the same kind of value (`data-raw/tpb-corrections-11.csv`). The maintainer answered "Plain averages": the rows take the correlations of supplement Table E1 that are not adjusted for study characteristics. Att_to_Int .618 to .508, SN_to_Int .55 to .44, PBC_to_Int .586 to .475, Int_to_Beh .52 to .41, PBC_to_Beh .421 to .311. The authors interpret the adjusted model; the sheet takes the plain average, as it does for other reviews.
- **The other rows settled by reading 2027-01-01: no value and no label changes; the flags are reworded** in `data-raw/tpb-label-audit-21.csv`. *Row 329* (Scalco et al., 2017), and with it 328, 330 and 331: 5 of 6 studies, with 95% of the participants, measure past behavior. *Row 362* (Sheeran et al., 1999): 12 of 24 tests, with 82% of the participants, are cross-sectional; the longitudinal value .16 (SE .036) is a moderator level. *Rows 226 and 232* (Nardi et al., 2019), and with them all rows 225 to 234: some inputs were converted from test statistics or from a value called B, and the share is not reported. *Row 132* (Limbu et al., 2022), and with it 131, 133 and 134: some inputs were converted from odds ratios or standardized regression coefficients, and the share is not reported. *Manning:* row 142 does not belong to the question, because its outcome is intention. Rows 141, 144 and 145 are under 16-MAN-PB.
- **Depends on.** 142 and 144 with 16-MAN; 362 with 22-G (Sheeran et al.'s .43 is partly cross-sectional too).
- **Earlier check.** As recorded on the issue-21 page; rows 101, 132, 226 and 232 rest on one reader's record.
- **Changed by the 501-row sheet.** Sensitivities newly computed.

### TM-P. Topa & Moriano (2010): how PBC was scored in the pooled primary studies (open part of TM; added 2026-12-19)
- **Options and effects.** As under TM: row 445 reversed, all four reversed, or rows set apart. The decision of 2026-12-19 keeps the values as stored.
- **Recommendation.** No recommendation; needs a reading of the PBC items of the primary studies that the paper pools, which TM names as the warrant for reversing or setting apart.
- **Still open, 2027-01-01.** No paper read so far settles the scoring. The flag now also records the signs on both sides of the question: the correlations of PBC with intention, behavior, attitude and norm are all negative, as they would be if PBC were scored as difficulty, and the paper does not say so. Three primary studies would help: Guo et al. (2007), McMillan & Conner (2003) and McMillan et al. (2005).
- **Depends on.** Nothing. 16-Q13-F concerns the same row 445.
- **Earlier check.** No paper read so far settles the scoring (TM).
- **Changed by the 501-row sheet.** Nothing.

### 16-Q13-F. Topa & Moriano: Figure 2 and the Q degrees of freedom (open part of 16-Q13; added 2026-12-19)
- **Options and effects.** Keep −.13 as Table 1 prints it: no effect. A value read from Figure 2: not computed, because no check has read one.
- **Recommendation.** No recommendation; needs Figure 2 read by a check, and the two relations whose Q degrees of freedom are not k − 1 named.
- **Settled by reading 2027-01-01: −.13 stays.** Table 1 prints −.13, and its interval fits −.13. Figure 2 rests on other values than Table 1. The two relations whose Q degrees of freedom do not match k − 1 are those of rows 438 and 440; for row 438 the paper gives three counts (20, 21 and 23).
- **Depends on.** TM-P.
- **Earlier check.** None recorded.
- **Changed by the 501-row sheet.** Nothing.

### 16-360-W. Sheeran (2002) row 360: is the wording of its caveat right? (open part of 16-360; added 2026-12-19)
- **Options and effects.** Keep the caveat as recorded on 2026-12-11, or reword it: no effect on scores either way.
- **Recommendation.** No recommendation; needs the version of record of Sheeran (2002), Table 1, which no check has seen.
- **Settled by reading 2027-01-01** (Table 1.1, p. 4, of the published chapter, which prints the same figures as the manuscript). The caveat stands. Sheeran's table enters Kim & Hunter with N 5,216, 18 samples and r .82. Figure for figure this is their attitude–intention line for studies with a moderate match, after full correction (Table 4, p. 348). Their intention–behavior mean is also .82 after full correction, but on 47 samples and N 10,203 (Table 3, p. 346). The pool recomputed from the table is .49 to .50 with either N; the chapter prints .53.
- **Depends on.** 16-359 needs the same table.
- **Earlier check.** The Kim & Hunter side confirmed from the text layer by the check of the issue-16 page.
- **Changed by the 501-row sheet.** Nothing.

### 16-MAN-PB. Manning (2009) rows 141, 144, 145: does the attenuated column still include the point-biserial step? (open part of 16-MAN; added 2026-12-19)
- **Options and effects.** Keep with the caveat: no effect. For scale, the rows set apart: as under 16-MAN. A value without the step is not printed.
- **Recommendation.** No recommendation; needs a passage of Manning (2009) saying whether the step is in the attenuated column.
- **Closed 2027-01-01: the paper does not decide it.** Its wording leans to "not included". The rows keep their values and their caveat. Only the author's own matrices would settle it.
- **Depends on.** 21-KQ (rows 142 and 144, the same question); 22-G and 22-ND-M (cells of the same table).
- **Earlier check.** Manning's tables read in the text layer only.
- **Changed by the 501-row sheet.** Nothing.

### 16-Q11-P. Sandberg & Conner (2008): N 1,879 in the text or 2,035 in Table 2? (open part of 16-Q11; added 2026-12-19)
- **Options and effects.** Keep 2,035: no effect. With 1,879: not computed (the issue-16 page does not say which row's SE would change).
- **Recommendation.** No recommendation; needs pp. 592 and 596 read by a check.
- **Settled by reading 2027-01-01: 2,035 stands.** Page 596 gives 1,879 for intention and behavior. That is 2,035 less the 156 of study 20 (Walsh, 2005), and the printed intervals fit 2,035 only. The note moved from row 307 to row 315, whose relation it is about, with a short form on row 308.
- **Depends on.** Nothing.
- **Earlier check.** None recorded.
- **Changed by the 501-row sheet.** Nothing.

### 22-2-P. Tang & Li (2025): per-study data on the outcome of the _to_Int pools (open part of 22-2; added 2026-12-19)
- **Options and effects.** As under 22-2 (all eleven set apart; row 424 set apart). The decision of 2026-12-19 keeps the flag and sets nothing apart.
- **Recommendation.** No recommendation; needs the authors' per-study data, which 22-2 names as what would settle it.
- **Still open, 2027-01-01.** The paginated version (2026, 41:4, 601-636) changes no number. Table 3 lists the outcome of 85 studies: intention only 63, both 19, behavior only 2, attitude 1. But the two behavior-only lines (ranks 42 and 43) describe intention, and the pools in Table 1 hold about twice as many effects as the listed studies. The data per effect, which the authors offer on request, are still needed.
- **Depends on.** 22-J (Part 2).
- **Earlier check.** As under 22-2.
- **Changed by the 501-row sheet.** Nothing.

### 21-476-S. Widman et al. (2025) row 476: the per-study norm measures (open part of 21-476; added 2026-12-19)
- **Options and effects.** As under 21-476. The decision of 2026-12-19 keeps the row under `SN_to_Beh` with a flag.
- **Recommendation.** No recommendation; needs Widman et al.'s Supplement 1, which was not available to any reader.
- **Still open, 2027-01-01.** Supplement 1 was read. It gives no kind of norm per study (eTable 2, eFigure 17). The primary studies or the authors' coding are needed. Table 3 seems to count Knopp et al. (2023) in its k of 34 and N of 10,216; the pooled r uses 33 samples.
- **Depends on.** Nothing.
- **Earlier check.** As under 21-476.
- **Changed by the 501-row sheet.** Nothing.

### 22-4X-N. Notani (1998), Godin & Kok (1996), Ouellette & Wood (1998) Table 1: a summed N from the study tables (open part of 22-4X; added 2026-12-19)
- **Options and effects.** Leave them out (decided 2026-12-19): no effect. With an SE from a summed N, Notani would anchor `Att_to_SN`, `Att_to_PBC` and `SN_to_PBC` ahead of Albarracín; the nearest computed line is the proxy-SE sensitivity under 22-4X.
- **Recommendation.** No recommendation; needs the study tables read and their N summed.
- **Settled by reading 2027-01-01: they stay left out.** None of the three study tables prints an N. The rule is now written in `data-raw/README.md`: for the N rule, N must be printed in the review itself, as a total for the relation or study by study. One new question came up, whether Godin & Kok (1996) may take SD/√k from their printed study correlations. The answer was yes (23-GK, Part 4), so only Notani and Ouellette & Wood stay out as benchmarks.
- **Depends on.** 22-4R (stated); 22-I and 22-1 for the Ouellette & Wood rows.
- **Earlier check.** None; the study tables were not read.
- **Changed by the 501-row sheet.** Nothing.

### P1-MC. Implementation choices of the Part 1 decision, still to be confirmed (added 2026-12-19)
The implementer made choices where the decision of 2026-12-19 left a detail open; `tools/decisions-v0.1.0.md` lists them under that decision, "For the maintainer to confirm".
- **Options and effects.** Confirm or change each: no effect on scores.
- **Recommendation.** No recommendation; these are the maintainer's to confirm.
- **Confirmed 2027-01-01.** The maintainer answered "Confirm them all".
- **Depends on.** Nothing.
- **Earlier check.** As recorded in `tools/decisions-v0.1.0.md`.
- **Changed by the 501-row sheet.** Nothing.

---

## Part 4. New questions, found 2027-01-01

All five were decided later on the same day, in three questions, each with a recommendation. Together they gave the present sheet: 556; 323; 46; −.018400 (.001786); .969040; 20.989194. The main message stays the same. The line "Decided" of each entry says what was done; the rest of each entry is the text from before the decision, with corrections marked.

The effects of single steps below are those on the sheet with 319 scored rows. With all steps together, 34 scored rows move by more than .25: 29 attitude–intention rows (23-KH) and the five rows named under 23-NR. Two rows that lay outside their 95% interval are now inside (135 and 537).

### 23-KH. Kim & Hunter (1993b) row 112, the Att_to_Int benchmark (.65): an unstated share of multiple correlations
- **Decided and applied 2027-01-01: set apart.** The maintainer answered "Set it apart". Row 112 now has the label `Att_to_Int_PooledMultipleR` and is its own commitment, so it is never scored (`data-raw/tpb-corrections-12.csv`, group A). Van den Putte (1993), .60, row 456, is the benchmark of `Att_to_Int`. Warrant: rule 3 of `tools/data-labels-19.md`, by which another kind of statistic is a different kind of quantity. A multiple correlation is never smaller than the simple correlation from the same data, so it raises the average. *The decision was made when its effect on the scores was known.* Alone it gives 556; 318; 46; −.019403 (.001933); .965409; 20.321989. Row 456 leaves the scored set, and the other 35 scored rows of the label move by +.24 to +.27. The sister row 111 (Kim & Hunter, 1993a) stays: one survey holds 58.6% of its N (16-Q19).
- **What is known, corrected 2027-01-01.** Note 2 (p. 357) says that for studies that test the theory of reasoned action, multiple correlations of attitude toward the act and normative beliefs were chosen as the attitude value. *The 92 inputs are printed* (Table 2; N 16,785; mean .646); an earlier text of this entry called the list assumed. What the paper does not print is which of them are multiple correlations. About half of the inputs (47 in one comparison, 48 in another) can be compared with the multiple correlations in Table 2 of Sheppard et al. (1988). 32 or 33 of them equal one within .01, and these hold 23 or 24% of the total N. An equal value is no proof, and the other inputs cannot be checked, so the true share can be larger. Without the inputs that were found, the mean would be about .63.
- **Options.** Keep .65 with a note (the sheet), or set the row apart. Then Van den Putte (1993, .60) becomes the benchmark: 556; 318; 46; −.019403 (.001933); .965409; 20.321990, and all 35 remaining scored rows of the label move by .24 to .27.
- **Needed.** A decision of the maintainer. The paper cannot settle the share.

### 23-GK. Godin & Kok (1996) rows 95 to 99: may they take SD/√k from the printed study correlations?
- **Decided and applied 2027-01-01: yes, with a narrow rule.** The maintainer answered "Accept both" (this entry and 23-NR). The SEs are .021531, .021860, .027595, .031562 and .033360 for rows 95 to 99 (`data-raw/tpb-corrections-12.csv`, group B). The rule holds only where a review prints no SE, interval, chi-square, SD or N, prints the correlations it pooled, and uses their simple average. Warrant: a proof. For independent studies with a common mean, the expected value of SD²/k equals the variance of the simple mean, whatever the sample sizes and the spread of the true effects (`data-raw/README.md`, "Rules added on 2027-01-01"). Limit: several correlations come from the same publication. SEs that allow for this are 10 to 34% larger and hardly change a score.
- **Effect of this step alone:** 556; 324; 46; −.021041 (.002009); .962963; 20.923784. Five rows enter: 9 (−0.07), 10 (+0.17), 95 (−1.03; −0.77 with 23-KH), 96 (−0.69) and 98 (−0.63). No row moves by more than .25. Rows 97 and 99 are the benchmarks of `PBC_to_Int` and `PBC_to_Beh`, ahead of Hausenblas et al. (1997), so these two relations no longer start from a review of one behavior.
- **Checked.** The study correlations were transcribed twice from the page images, with the same result. Their simple means (.462, .338, .458, .470 and .393) give back four of the five printed averages. For row 98 the mean rounds to .47 where the review prints .46; the printed value stays.
- **What is known.** The review prints no N, no SE and no interval, but the correlations of its studies. SD/√k would be a new rule of the sheet.
- **Effect** (on a copy of the sheet before 2027-01-01): 501; 272; 35; −.020111. The 1996 values would become the benchmarks of `PBC_to_Int` and `PBC_to_Beh`, ahead of Hausenblas et al. (1997).
- **Needed.** A rule, with a source.

### 23-NR. The N rule is used for one entrepreneurship review and not for the other
- **Decided and applied 2027-01-01: three SEs replaced, a flag for eight rows.** The maintainer answered "Accept both" (this entry and 23-GK). Rows 552, 553 and 556 (Zaremohzzabieh et al., 2019) now have the review's own random-effects SE, computed again from its study table: .087266, .080583 and .068463 in place of .016526, .015952 and .010904 (`data-raw/tpb-corrections-12.csv`, group C). It is the width of the 95% interval / 3.92, as for rows 489 to 494 of the same review. Rows 554 and 555 (two studies each) keep their SEs, because both ways agree there. The three cells of Schlaegel & Koenig (2013) stay out.
- **Effect of this step alone:** 556; 319; 46; −.021783 (.002043); .965517; 20.264829. Five rows move by more than .25: 134: −1.38 to −0.89; 537: −2.00 to −1.16; 552: −1.00 to −0.74; 553: +1.00 to +0.74; 556: −1.88 to −1.07. Rows 134 and 537 move because the spread of `SE_to_Int` is now estimated as larger (τ .242, before .137).
- **Flag.** For rows 489 to 493, 552, 553 and 556 the review's averages come back only if the entries marked "p" are read as p-values and counted as positive. This includes two entries with a minus sign. But some of the entries marked "p", such as .585 with three stars, look like coefficients. The flag is in `data-raw/README.md` and in the last lines of `data-raw/tpb-design-audit-22.csv`. The sheet keeps the printed averages.
- **What is known.** Three cells of Schlaegel & Koenig (2013) stay out, because the decision of 2026-12-19 rejected the N rule for this paper. Five cells of Zaremohzzabieh et al. (2019) came in with the N rule, though for three of them (.351, .392, .253) it gives SEs five to six times smaller than our random-effects recomputation. For the other two, both ways agree.
- **Effect of adding the three cells:** 559; 322; −.021752; their z −1.78, −0.05 and +0.00.
- **Options.** One rule for both papers: add the three, or take the five out.
- **Also recorded.** Three of the five values (.351, .392, .253) can be recomputed only if inputs marked p in the paper's Table 2 are read as p-values, although they look like coefficients.

### 23-NL. Pairs of constructs that have no label yet
- **Decided 2027-01-01: no new labels now.** The maintainer answered "Yes, close both" (this entry and 23-SE). Nothing changes in the sheet. The order for later is written down in `tools/data-labels-19.md` and `data-raw/README.md`: first a rule that says which pairs get a label, then a search of all reviews for these pairs.
- **What is known.** "Add all that qualify" was applied to labels that the sheet has, and to the three past-behavior labels that the maintainer had seen in the draft (22-H). Other pairs are printed by two or more reviews but have no label: affective with instrumental attitude (Conner et al., 2015, .510; McEachan et al., 2016, .457); self-efficacy with attitude and with subjective norm (Zaremohzzabieh et al., 2019; McAnally & Hagger, 2023; Schlaegel & Koenig, 2013); desirability with feasibility (Zaremohzzabieh et al.; Schlaegel & Koenig).
- **Why not added.** Reviews before 2015 were not searched for pairs without a label, so adding the pairs that happened to be seen would be a selection without a rule.
- **Effect of the first pair alone:** 558; 320; 47; −.021813 (.002116); .9625; 20.37. It would be the only test of its label, with z −1.00, which carries no information.
- **Needed.** A decision on whether new labels are wanted, and then a search of all reviews.

### 23-SE. What is still open about the SEs (from 22-3), and six rows that hold one level of a review
- **Decided and applied 2027-01-01: all printed SEs stay, and the list is published.** The maintainer answered "Yes, close both" (this entry and 23-NL). `data-raw/tpb-benchmark-se-basis.csv` gives for each of the 46 relations with scored rows on what the SE of its benchmark rests, and marks the 17 for which this is inferred. Every SE in it was computed again from its formula. 27 SEs leave out the spread between studies. With an SE that allows for it in the 25 relations where the paper prints enough, the sheet would give −.018597 (.001768); .969040; 20.989194, and two rows would move by more than .25 (205 and 210). No column for the SE method was added to the sheet; the list takes its place. Rows 88 to 93 stay as they are and are never scored. No score changes.
- Record the basis of the SE for every benchmark, not only for the 17 flagged ones. The eleven labels that gained their first scored rows on 2027-01-01 were not examined this way; the three past-behavior benchmarks of Albarracín et al. (2001) come from the same table as rows 495 to 497, whose intervals have fixed-effect width.
- A column for the type of statistic or the SE method (`tools/data-corrections-2.md`, group K).
- Geiger et al. (2019), rows 88 to 93, hold the values of one level of the review, predictors about recycling itself. Table 4 (p. 90) prints values over both levels, this one and predictors about the environment in general (.30, .34, .32, .36, .40, .40), which might replace them. These rows are `_PooledOutcome` labels and are never scored.

---

## Combined effects (on copies of the 501-row sheet)

*2027-01-01: history. Every draft named here is now decided; the sheet's figures are at the head of the page.*

**(a) Every definite change with a warranted recommendation (Part 1), in list order.** Each keeps the stored values and labels and adds only flags, notes or written rules: the row-476 flag, the 22-6F sign flags, the 22-6R direction rule, the 22-V flags and notes, the 16-Q11 and 16-Q13 notes, the 22-4R rule and the 22-4X record. No score changes: 501; 345; 35; −.023070 (.003156); .959420; 23.079815; no row moves.

*2026-12-19: (a) is what the maintainer accepted; the sheet's figures are unchanged, as this line says.*

**(b) Every drafted change together**, applied with `tools/apply-tpb-corrections.R` on a copy, in this order: `tpb-corrections-7-draft.csv` (A, B), `tpb-corrections-5-deferred.csv` (row 336, Table 6), `tpb-corrections-8-draft.csv` (row 476, row 337 SE), then additions F to J with G's two DescNorm lines given their own anchors (22-AG): 534 rows; 366 scored; 40 labels with scored rows; CRPS skill −.023164 (.003139); coverage .964481; signed TQ 24.506004. The benchmark rule holds for all 534 rows.
- Rows that leave the scored set: 290 (−0.39), 291 (+0.14), 292 (−0.63), 294 (+0.04), 295 (−0.54), 297 (−0.52), 305 (−1.99).
- Rows that enter: 434 (+1.00), 435 (−0.24).
- Rows that move by more than .25: 468: −2.27 to −1.00; 476: +1.39 to −0.81.
- New rows: 26 of the 33 are scored (z from −1.24 to +2.16); 7 are benchmarks (515 and 516 Manning DescNorm; 517–519 Albarracín past behavior; 533–534 Bednall).
- Without row 476 this equals the issue-22 "everything" line (−.023208, 24.508757).
- *2026-12-19: the move of row 476 that (b) includes was not accepted (21-476: the row stays under `SN_to_Beh` with a flag), and its lines are marked `reject`; the line without row 476 is the one that still describes every undecided draft together.*
- Reproduced cell for cell by an independent checker.

**Drafts that cannot be applied together as written.** Only corrections A and additions G (22-AG). The row-336, row-337 and row-476 drafts touch rows no other draft touches and apply in any order. Changing benchmark SEs under 22-3 would make drafts A, F, G and I stale.

## Order in which to decide

*2027-01-01: history. What is left has no order of its own.*

1. Independent, warranted, no score effect: 21-476; TM with 16-Q13; 22-6F and 22-6R; 22-V; 16-360; 16-MAN (with the Manning part of 21-KQ, same tables); 16-Q11; 22-4R, then 22-4X (the second follows the rule).
   *Decided and applied 2026-12-19: every entry of this step. 16-MAN was decided without the Manning part of 21-KQ, which stays in Part 3 with 16-MAN-PB.*
2. 22-2 with 22-J (the same two labels).
   *2026-12-19: 22-2 was decided (keep the flag) as part of Part 1; 22-J is not decided.*
3. A ruling on whether rule 3 governs relabelling, then 22-A with 22-B (same subset question; both move row 468).
4. Before any of F to J: the paper readings that bear on their anchors (16-Q19, 16-Q14, 22-358), because a change there makes the drafted anchors stale. Then the simulation on scoring every eligible later estimate, then 22-F, 22-G, 22-H, 22-ND-M and 22-ND-BD together (the page asks for all or none); 22-ND-SK after 16-Q3L. If 22-A and 22-G are both accepted, 22-AG: apply A first and regenerate G's two lines.
5. The moderator-level simulation (22-1, with 16-LI), then 22-I.
6. A rule on printed alternatives, then 16-D3 with 16-337 (same paper; neither changes a score).
7. 22-3 after the drafts above are settled or regenerated, because its SE options change anchors they copy; with 22-VdP. 22-7 independently (done 2027-01-01).
8. Independently: paper readings 16-LI, 16-Q12, 16-359, 22-BM, 22-OW, 22-ND-X and the rest of 21-KQ; rule 16-Q9; confirmations 22-MC.
