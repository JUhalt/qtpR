# sim3-defaults: decisions of 2026-12-19

This file records what the maintainer decided on 2026-12-19 on the options of REPORT.md, section (e) ("Decisions for the maintainer"), and on the cross-test points X-1 to X-5, and what stays open. It was added after the report; REPORT.md and the sections are not changed. The decision log is `tools/decisions-v0.1.0.md` (entry of 2026-12-19), and the six rows of `tools/decision-register.md` and `.csv` give the records as entered.

**The question and the answer.** Asked "Do you accept recommendations 1 to 8 from my previous message, so that I implement the six default changes on a new branch and open a pull request?", the maintainer answered "Accept 1 to 8". The eight recommendations:

1. CHB-016: show the two checks' figures as a note, not a warning.
2. CHA-044: the joint test within a group (J), and the Holm cap across groups, documenting where the cap cannot warn. Not chosen: an adjusted p-value printed with nothing switched off.
3. REV-056: `tau` of `qtp_compare()` has no default; a call without it stops and points to `qtp_tau()`; `tau = 0` stays available when stated.
4. SIM-012: document the limit and prioritize issue #12; no new simulator arguments before v0.1.0.
5. SCO-016: a blank commitment SE stops with an error that names the rows; a stated 0 stays allowed; theory-derived commitments stay as they are.
6. SIM-028: the help-page statement that the sheets are idealized, the two documented limits, a warrant for the 21 paths that earned one, and "not shown fit for use" for the 19 unresolved paths.
7. Ruling: PROTOCOL.md, section 5, governs over the "as its warrant" sentences of three test protocols; the run is cited as evidence for the record, not as a warrant for the default.
8. Ruling: in the rerun on the release sheet, CHB-016's pinned row counts are updated together with the checksum.

The implementation choices that the recommendations left open are listed in the decision log, under "For the maintainer to confirm".

## Per test (REPORT.md, section (e))

### CHB-016

| Option | Decided 2026-12-19 | Open |
|---|---|---|
| 1. Change the current thresholds | Yes: the thresholds no longer decide anything (recommendation 1) | |
| 2. Replacement sign rule, with rates and power in the help | Not implemented: with an always-note check it would decide nothing (a choice to confirm) | Whether to add it if a tested statistic later makes the check a warning again |
| 3. Note, not a warning, until another statistic is tested | Yes (recommendation 1) | A test of another statistic (secondary rules S and G, CHA-062's paired cluster bootstrap), each with its own pre-specified test |
| 4. Readings B, C, D | Already ruled before the run (RULINGS.md B2, B3); no change | |
| 5. Help text for layouts where a candidate warns often | Not needed: no candidate rule was adopted (an implementation reading, to confirm) | |
| 6. Inclusive sign wording | Not decided | Yes |
| 7. CHA-063: record only the printed line | No warrant for CHA-062 or CHA-063 follows (register row) | Their own tests |
| 8. The rule-5 rerun | Ruling on N1 (recommendation 8; X-2 below) | The rerun itself, when the data are final |

### CHA-044

| Option | Decided 2026-12-19 | Open |
|---|---|---|
| Within a group: B or J | J (recommendation 2), as the tie-break of 2026-12-11 picks | |
| Across groups: report the Holm-adjusted p, or cap | The cap, with the blind layouts documented in `?qtp_check` (recommendation 2). The adjusted p is also printed | A cap with another family or level (needs its own register entry); a minimum of retained power (RULINGS.md C3) |
| Fitted programs | Not decided: the help says they were not tested | PRG-019, or a new test with a fitted-program arm |
| Per direction or either verdict | Not decided; the record is C under either reading | Yes |
| The rule-5 rerun | CHA-044's pins move with the sheet's md5 through its stamp; no ruling was needed for it | The rerun itself, when the data are final |

### REV-056

| Option | Decided 2026-12-19 | Open |
|---|---|---|
| 1. `tau` without a default; stop and point to `qtp_tau()` | Yes (recommendation 3) | |
| 2. `tau = NULL`: one DL estimate from all rows | Not chosen (486 shortfalls) | |
| 3. `tau = NULL` with a relation argument | Not chosen (122 shortfalls) | |
| 4. What the help can promise for a tau fixed in advance | The help gives the 329 shortfalls and says that the run warrants no value or method for tau | |
| 5. Help, unit test, NEWS, register row | Done as part of recommendation 3 (an implementation reading, to confirm) | `summary()`'s cluster default at J > 1, outside the row |

The standard of the section-8 proposal (one shortfall decides) and counting by direction or by J (X-5) were not put to the maintainer on their own; accepting recommendation 3 applies the proposal as the report gives it.

### SIM-012

| Option | Decided 2026-12-19 | Open |
|---|---|---|
| A. Documentation | Yes (recommendation 4): limitation 10 of `?qtp_progress` and the README, with the rates of cell 6 and the single tests above .075 in cells 9 and 14 | |
| B. A reading rule from the base-SE strata | Not decided; not added | Yes |
| C. `pub_weight` and `n_growth` arguments | No, not before v0.1.0 (recommendation 4) | After v0.1.0 |
| D. Priority for issue #12, with the note | Yes (recommendation 4): recorded in the register and the decision log; the issue itself was not edited | How much priority |
| E. Register entry | C, citing the run as evidence for the record (recommendations 4 and 7) | |

### SCO-016

| Option | Decided 2026-12-19 | Open |
|---|---|---|
| 1. Error (a) or dedicated warning (b) in `qtp()` | The error (recommendation 5) | |
| 2. `qtp_accuracy()`: NA scores or a warning | NA scores for a missing value on a scored element (a choice to confirm) | |
| 3. Same policy in `score_rows()`, the founder table and `qtp_compare()` | `score_rows()` and the founder table stop as `qtp()` does; `qtp_compare()` gives NA gains as `qtp_accuracy()` does (a choice to confirm) | |
| 4. Register: whether this run can be cited as the warrant of the changed behavior | No: it is cited as evidence for the record (recommendation 7) | A test of the new behavior, if a warrant is wanted |
| 5. Theory-derived commitments | They stay as they are (recommendation 5) | Whether to extend the requirement |
| 6. Imputation | Not adopted | |
| 7. A second arm for commitments copied from the data | Not decided | A new test (RULINGS.md S6) |

### SIM-028

| Option | Decided 2026-12-19 | Open |
|---|---|---|
| 1. Help page "Idealized sheets" | Yes (recommendation 6): a section of `?qtp_simulate_reviews` | |
| 2. Register entry | Own simulation for the 21 W paths, each at its design point; limits for the 44 C paths; "not shown fit for use" for the 19 U paths; no combined warrant for the row (recommendation 6) | |
| 3. Liberal limits | The published-value error is documented with its rates in `?qtp_simulate_reviews` and limitation 10 of `?qtp_progress`. Paths 76 and 84 are named in `?qtp_simulate_reviews` only | Wording in the Data table and the Commitments section of `?qtp_reviews` |
| 4. Conservative limits | Members missing from `pooled_in` are documented with their rates in the same two places | Wording next to the "Partial coverage" and "no members in the data" issues |
| 5. U paths | All 19 are described as "not shown fit for use" (recommendation 6) | Further tests of any U path (RULINGS.md T3) |
| 6. Design point B | Every B verdict is cited with its design point | |
| 7. Perturbation arguments in `qtp_simulate_reviews()` | Not added (no new simulator arguments before v0.1.0, recommendation 4) | After v0.1.0 |

## Cross-test points

**X-1. "As its warrant" against the section-5 mapping.** Decided (recommendation 7): section 5 governs. The register cites each run as evidence for its record, not as a warrant for the former default or for the new behavior, and the warrant type of the six rows stays "none". For SIM-028 a warrant is recorded only for the 21 W paths. Open: whether a later run may be cited as the warrant of a replacement, which section 5 does not say; that would need its own pre-specified test.

**X-2. N1: what may change in the rule-5 rerun.** Decided (recommendation 8): option (b). In the rerun on the release sheet, CHB-016's pinned row counts (`tpb_scored = 324L`, `tpb_skill = 322L` in run.R, and 324 and 322 in verdict.R for cells 1, 9 and 15) are updated together with the sheet's checksum. Open: the rerun itself, which waits until the data are final; the counts are read off the release sheet then.

**X-3. SIM-028: one row from 84 records, and path 22.** Decided (recommendation 6): no combined record for the row; the register gives the per-path counts. Path 22 is recorded U, as the report records it, and described as not shown fit for use. Open: whether path 22 should be C by its deciding test; either record withholds a warrant.

**X-4. CHB-016: the UNRESOLVED branch.** Decided (recommendation 1): the test protocol's UNRESOLVED proposal, a note with the figures, is what was implemented; C means that the former thresholds no longer decide. No replacement is named or warranted.

**X-5. Other open points.**

- REV-056: the standard of the section-8 proposal and counting by direction or by J were not decided on their own (see REV-056 above); `summary()`'s cluster default at J > 1 stays open.
- CHA-044: per direction or on either verdict, and fitted programs under PRG-019, stay open.
- SCO-016: theory-derived commitments stay as they are (recommendation 5); whether to extend the requirement, and a second arm for the TPB layout, stay open.
- SIM-028: FIT units flagged "near edge" are described as "not shown fit for use" (recommendation 6), although section 5 names that wording only for flagged LIMIT units.
- CHB-016: readings A to D had been ruled before the run (RULINGS.md B1-B3); nothing new.
