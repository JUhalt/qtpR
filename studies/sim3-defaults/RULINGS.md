# Rulings on the 42 open questions (2026-12-18)

These rulings settle the 42 questions that the make-ready pass of 2026-12-18 left open. The questions are grouped and numbered as in `open-questions.md`. Each ruling applies the five rules that the maintainer accepted on 2026-12-18 and the two decisions taken before them. No ruling changes a file of any test. Each ruling is one of three kinds:

- the script's own verdict is taken;
- a second reading that the script already prints is reported beside the verdict;
- PROTOCOL.md, section 5, maps the printed outcome to one of three register records: W (warrant recorded), C (the default is to change; which change is the maintainer's call) or U (unresolved: no warrant).

## 0. The rules, and how they are applied

The five rules, accepted 2026-12-18, verbatim:

1. Where the register's wording settles a point, it binds.
2. An amendment that makes it harder to keep a default stands.
3. An amendment that makes it easier to keep a default, made after trial numbers were visible, does not decide alone. Both readings are reported, and the default gets a warrant only if both agree.
4. A comparison that the simulation cannot resolve is never recorded as a warrant.
5. The two tests that use the TPB layout describe the sheet before the label changes. They are rerun once on the release sheet when the data are final, with the frozen scripts and only the sheet's checksum changed.

Earlier decisions:

- **(E1)** The tests run one after another on 10 cores from the frozen copy, in the critic's order with SIM-028 last.
- **(E2)** Follow-up commands (further blocks, stage 2, follow-up) are run exactly as the frozen protocols say, without a new decision.

How the rules combine in these rulings:

- **Direction.** "Easier" or "harder" means more or less likely that the default keeps its place with a warrant, on the same simulated data.
  - A departure made in the first designs (2026-12-11) is judged against the register's wording.
  - A change made in the repairs or the make-ready pass (2026-12-18) is judged against the rule as it stood just before it. The reviews of 2026-12-18 quoted the reviewers' small-run numbers, so every change made after them counts as made after trial numbers were visible. SIM-012's NOTES.md does not say otherwise; its changes are treated the same way.
- **Rule 2 comes before rule 1 for harder amendments.** A harder amendment stands even where it departs from wording the register settles. Example: SCO-016's label-change share L, an upper bound of the change in BA.
- **Rule 1 decides between readings of the register's words.** It also binds against an easier departure from wording that the register settles, whenever that departure was made.
- **Rule 3 applies to easier changes made after trial numbers were visible** where the register does not settle the point. The second reading must be one the frozen `verdict.R` prints, or one computed from what it prints.
- **Rule 4 applies to every outcome, after the others.**
- **Sizes.** A larger number of programs than the register names measures the same quantity with less Monte Carlo error. It is a departure to report, not another reading.
- **Not open now.** A question about what to do after a verdict (which remedy, whether or how to change a default) is the maintainer's call after the run.

"Changes" in each ruling below means changes to the files of the test. It is "nothing in the test's files" throughout. The joint protocol, the joint report and the register text are the only things that carry the rulings.

---

## All six tests

**X1. Should the six operational rules and the joint freeze record be entered in one commit before the first full run, or test by test?**

- **Ruling.** One commit before the first full run. It holds `studies/sim3-defaults/` (PROTOCOL.md, FREEZE.md, RULINGS.md, the six test folders) and the register patch (`register-patch/`). All six are frozen together, including SIM-028, which runs last.
- **Decided by.** Earlier decision E1 together with the register's evidence rule. A simulation warrants a default only if it is pre-specified, so its rule must be recorded before its run.
- **Changes.** Nothing in the test's files; the repository gets the folder and the register patch.

**X2. Should the six Monte Carlo conventions be accepted as written, or one convention set for all six?**

- **Ruling.** Accept the six conventions as the scripts apply them. Rule 4 is then applied to every printed outcome through PROTOCOL.md, section 5: an unresolved comparison never becomes W, whatever the test's convention. The cases where this differs from what verdict.R prints:
  - REV-056: B after unconfirmed triggers.
  - SIM-012: INDETERMINATE.
  - SCO-016: NOT SHOWN HARMLESS.
  - SIM-028: units flagged "near edge".
  - CHB-016: a replacement whose rate is "not separated" from .075.
- **Decided by.** Rule 4.
- **Changes.** Nothing in the test's files.

**X3. Should each amendment made after the reviewers' numbers were seen be ratified or rejected?**

- **Ruling.** Each is ratified or limited by its direction:
  - Harder amendments stand (rule 2): SCO-016's L; CHB-016's transfer cells 10 and 11; CHA-044's adjustment whenever W > cov_p; SIM-012's anchor-2000 cells and the condition on cells 2 and 11.
  - Easier amendments do not decide alone (rule 3): SCO-016's sequential looks; SIM-012's demotion of the mu = .10 cells and its stage 2; SIM-028's stage 2 by point estimate.
  - CHB-016's one-sided criterion for CS is moot, because rule 1 removes STAY from the record (B7).

  PROTOCOL.md, section 3, lists each amendment with its date and direction.
- **Decided by.** Rules 2 and 3.
- **Changes.** Nothing in the test's files.

**X4. Should CHB-016 and CHA-044 run on the present TPB sheet, be rerun after the label merges, or wait for the merges?**

- **Ruling.** Run both now on tpb.csv md5 712943f1407979d6cf5dc97d5f955787. Their results describe the sheet before the label changes. Rerun both once on the release sheet when the data are final, with the frozen scripts and only the sheet's checksum changed. The register's record for the release follows the rerun; the first run is reported as describing the earlier sheet. What exactly may change in the rerun is listed under "Needs the maintainer" (N1), which does not block the stage-1 runs.
- **Decided by.** Rule 5.
- **Changes.** Nothing in the test's files now.

**X5. Is the run plan confirmed: one test at a time on 10 cores, follow-ups exactly as listed, and the printed verdict line read rather than the exit status?**

- **Ruling.** Yes.
  - `run-all.sh` runs the six stage-1 runs and verdicts in the order CHB-016, CHA-044, REV-056, SIM-012, SCO-016, SIM-028. It never runs a follow-up.
  - Follow-ups are run by hand with the commands of FREEZE.md after reading the VERDICT line.
  - The exit statuses are only a guide: 2 and 3 mean opposite things in SIM-012 and SIM-028, and REV-056 exits 0 on outcome C.
- **Decided by.** Earlier decisions E1 and E2.
- **Changes.** Nothing in the test's files.

**X6. Should SCO-016 run fifth once its blocking item is settled, or be held out of the joint freeze?**

- **Ruling.** Run it fifth. Its blocking item, the ratification of the amended rule, is settled by S1 (rule 2) and S5 (rule 3).
- **Decided by.** Earlier decision E1.
- **Changes.** Nothing in the test's files.

## SCO-016

**S1. Should L (the label-change share) and the tightenings (any single u, set B, CRPS skill, unresolved at the cap counts against the default) be ratified?**

- **Ruling.** Ratified. Each makes it harder to keep the default:
  - L >= \|change in BA\|, so L below .02 implies the change in BA is below .02.
  - Any one of 18 quantities can trigger.
  - Unresolved at the cap gives NOT SHOWN HARMLESS.

  L departs from the register's word "BA", but a harder amendment stands. Every NOT TRIGGERED also satisfies the register's literal reading, which verdict.R prints at the deciding look.
- **Decided by.** Rule 2.
- **Changes.** Nothing in the test's files.

**S2. Given that TRIGGERED is foreseeable at u = .10 and .20, should "any one level of u" stand, and is the run wanted?**

- **Ruling.** "Any one level of u" stands (rule 2). The run is made as frozen. It measures the size of the effect at each level of u, above all at u = .05. Not running it is not an option under the decision to run the six tests from the frozen copy.
- **Decided by.** Earlier decision E1 (with rule 2 for the level rule).
- **Changes.** Nothing in the test's files.

**S3. Should the sign-flip criterion, which has almost no power here, be kept as the register writes it?**

- **Ruling.** Keep it. The register writes "flips the sign of mean skill in more than 5% of programs". The joint report repeats verdict.R's warning that a flip share below .05 does not show that skill is unaffected.
- **Decided by.** Rule 1.
- **Changes.** Nothing in the test's files.

**S4. Should the number of programs per cell stay at blocks of 50 with a cap of 150?**

- **Ruling.** Yes, as frozen. The register gives no number. Changing the number would change run.R, verdict.R and FREEZE.txt.
- **Decided by.** The protocol as written: no rule needed. S5 covers the effect of the looks on the record.
- **Changes.** Nothing in the test's files.

**S5. Should the 3-MC-SE boundary, unadjusted over up to three looks, be accepted?**

- **Ruling.** It is accepted for the verdict, and limited for the record.
  - The sequential design was introduced in the repair, after the reviewer's small runs. It replaced a single look of 80 programs at which an unresolved quantity counted against the default.
  - It makes keeping easier: more chances to reach "below", and a false "below" at the threshold rises from about .0013 to at most .004 per quantity.
  - The two readings, both printed by verdict.R: (i) the protocol's verdict at its first decisive look; (ii) the fixed-sample reading at look 1, from the look-1 table that verdict.R always prints first.
  - Combination: NOT TRIGGERED gives W only if reached at look 1, where both readings agree. NOT TRIGGERED at look 2 or 3 gives U, because at look 1 the same rule was unresolved. TRIGGERED at any look and NOT SHOWN HARMLESS give C.
- **Decided by.** Rule 3.
- **Changes.** Nothing in the test's files.

**S6. Is the restriction to commitments from outside the data (anchor_tau_share = 0) acceptable?**

- **Ruling.** Yes, as a scope limit.
  - Any record (W or C) is entered for commitments from outside the data only. It is not a warrant for the bundled TPB layout (anchor_tau_share = 1 in all 324 scored rows) or for the `qtp_reviews()` path (`R/reviews.R:1027`).
  - A second arm would be a new test and is the maintainer's call after this run.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**S7. Should the minor items in run.R be fixed?** The items are: the fingerprint without DESCRIPTION and NAMESPACE; `load_all` sourcing helper.R; the count units of `warnings.csv`; the P3 label; and the commit that nothing compares.

- **Ruling.** Leave them. The common check of FREEZE.md and `run-all.sh` covers DESCRIPTION and NAMESPACE. None of the items enters the decision.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

## CHA-044

**C1. Should the warrant cover known loadings only, or should a fitted-program arm be commissioned?**

- **Ruling.** Known loadings only. Every record states that fitted programs, in which tau is estimated from the scored rows, are not covered and stay open under PRG-019. A fitted-program arm would be a new test and is the maintainer's call later.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**C2. Should a run whose outcome is foreseen (1-EITHER; 2-CAP-BLIND) be made?**

- **Ruling.** Yes, as frozen. The foreseen outcome gives C. The choice between B and J, and between reporting and capping, is the maintainer's after the run.
- **Decided by.** Earlier decision E1.
- **Changes.** Nothing in the test's files.

**C3. Should a minimum of retained power under the Holm cap be set?**

- **Ruling.** Not now.
  - A minimum set now would be set after pilot values were visible, and it would change verdict.R.
  - Whether the cap's printed price in power is acceptable is part of the choice between reporting and capping, which is the maintainer's after the run.
- **Decided by.** After the verdict: the maintainer's call then.
- **Changes.** Nothing in the test's files.

**C4. Should the Holm family stay all tested groups of one forecaster, per direction?**

- **Ruling.** Yes, as fixed on 2026-12-11 before any run. The family affects whether the cap remedy is certified, not whether the default keeps its place.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**C5. Should simulated cells keep 50,000 programs, and should the per-group bound be read per direction?**

- **Ruling.** Both stand.
  - The deciding values are exact, so the number of simulated programs affects only the gates and the power tables.
  - The per-direction reading is from the first design. It would make keeping easier, but the register does not settle the point. 1-KEEP is excluded by the register's own exact value (.0353 at n = 20), so the reading cannot give the default a warrant in practice.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**C6. Should the TPB cells be rerun after the label merges?**

- **Ruling.** Yes, once, as in X4.
- **Decided by.** Rule 5.
- **Changes.** Nothing in the test's files now.

**C7. Is it acceptable that the package-stamp pin depends on CRLF line endings from `writeLines()`?**

- **Ruling.** Yes. All runs are on this machine, from the frozen copy.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

## CHB-016

**B1. Which reading of the band binds: one-sided (at most .075) or two-sided ([.025, .075])?**

- **Ruling.**
  - **For the current thresholds, moot.** By B7 they are recorded C in every valid outcome, so the one-sided criterion for CS cannot give them a warrant. That criterion was added in the repair after the reviewer's mini-run; without B7 it would fall under rule 3.
  - **For the replacement, one-sided binds.** R95 and RB were one-sided already in the first design, before any numbers. The two-sided reading, which verdict.R prints and records, is reported beside the one-sided one.
  - **Adopting a replacement is the maintainer's call after the run.** A replacement counts as warranted by this run only under the rule-4 condition of PROTOCOL.md, section 5.
- **Decided by.** The protocol as written: no rule needed (rule 1 through B7 for CS).
- **Changes.** Nothing in the test's files.

**B2. Is a warning false where the DL fit is itself miscalibrated under the correct model (reading A: transfer cells 4-7, 10, 11; reading B: 4-7)?**

- **Ruling.** Reading A. The register defines the null as "a correctly specified model". Cells 10 and 11 are correctly specified, so a warning there is false by the register's definition. Reading B is reported. Adding cells 10 and 11 to the criterion was a harder amendment (X3), so it stands on rule 2 as well.
- **Decided by.** Rule 1.
- **Changes.** Nothing in the test's files.

**B3. Does the 95th percentile control the whole check (reading A) or each trigger (reading C)?**

- **Ruling.** Reading A, as verdict.R applies it; reading C is reported beside it.
  - The register's two halves conflict. "Set thresholds at the 95th percentile" reads per trigger, while "so that the per-program false-warning rate is .05" reads whole check. So rule 1 does not settle the point.
  - The reading affects only which replacement is proposed, and that is the maintainer's call after the run.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**B4. Under reading B, should TPB cell 1 stay a deciding cell?**

- **Ruling.** The question does not arise. Reading B is not binding (B2) and is printed as pre-specified, with cell 1 deciding.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**B5. Should the amendment, the rulings and the final md5s be entered in the repository before the run?**

- **Ruling.** Yes, in the commit of X1.
- **Decided by.** Earlier decision E1 (as X1).
- **Changes.** Nothing in the test's files.

**B6. Should the amendments made after the reviewer's mini-run be ratified (the one-sided criterion, transfer cells 10 and 11, a 3-SE rather than 2-SE "not separated" mark)?**

- **Ruling.**
  - **Transfer cells 10 and 11.** Ratified: harder to keep the default.
  - **The 3-SE mark.** Ratified. Under PROTOCOL.md, section 5, a "not separated" rate denies a replacement its warrant, so 3 SEs is the harder choice.
  - **The one-sided criterion.** Moot for the current thresholds (B7). For the replacement it is the first design's criterion (B1).
- **Decided by.** Rule 2.
- **Changes.** Nothing in the test's files.

**B7. Should the STAY branch (keep the current thresholds when CS holds by point estimate in every cell) be kept, or dropped because the register always moves?**

- **Ruling.** The register settles the point, and its wording binds: "Set thresholds at the 95th percentile, so that the per-program false-warning rate is .05." The register has no branch that keeps the current thresholds.
  - verdict.R's STAY branch is not recorded as a warrant. In every valid outcome the record for the current thresholds is C.
  - If verdict.R prints STAY, the replacement to propose is found by applying protocol step 3 to the R95 and RB rows that `verdict.csv` records (PROTOCOL.md, section 5).
  - STAY was in the first design, before any numbers, so rule 3 does not apply; rule 1 does.
- **Decided by.** Rule 1.
- **Changes.** Nothing in the test's files.

**B8. Should 4,000 and 6,000 programs, rule RB, cell 3 (external commitments) as a deciding cell, and the tie to the present sheet be accepted?**

- **Ruling.** All four are accepted.
  - **Sizes.** Neutral: the same comparison with less Monte Carlo error.
  - **Cell 3.** A harder amendment: one more cell in which CS must hold.
  - **RB.** A candidate replacement, chosen by the maintainer after the run.
  - **The sheet.** Governed by rule 5 (X4).
- **Decided by.** Rule 2.
- **Changes.** Nothing in the test's files.

## REV-056

**R1. Which standard should the section-8 remedy proposal use, given about a one-in-four chance of a spurious shortfall?**

- **Ruling.** Not open now. Section 8 proposes a remedy under outcome A and does not enter the verdict. The joint report prints the proposal with its clear-shortfall counts, which verdict.R prints, and states the chance of a spurious shortfall. The maintainer chooses the remedy after the run.
- **Decided by.** After the verdict: the maintainer's call then.
- **Changes.** Nothing in the test's files.

**R2. Should section-8 shortfalls be counted by direction (present) or by J?**

- **Ruling.** Not open now, for the same reason as R1. The joint report gives the tables by J that verdict.R prints.
- **Decided by.** After the verdict: the maintainer's call then.
- **Changes.** Nothing in the test's files.

**R3. Should a trigger still unconfirmed at 60,000 replications end in B?**

- **Ruling.** verdict.R's outcome B is reported as printed, and recorded as U, not W.
  - An unconfirmed trigger is a comparison the simulation could not resolve.
  - The register's literal reading, printed as "Point estimates alone: N trigger(s)", is reported beside it.
  - The register's words do not settle how Monte Carlo error is treated, so rule 1 does not apply.
  - An outcome B with no trigger in the full run gives W. Outcome A gives C.
- **Decided by.** Rule 4.
- **Changes.** Nothing in the test's files.

**R4. Should the five sha256 values and the amendment be recorded before `--mode=full`?**

- **Ruling.** Yes, in the commit of X1. FREEZE.md records them. It also states that run.R records the package fingerprint but does not enforce it, and that the value is checked by hand.
- **Decided by.** Earlier decision E1 (as X1).
- **Changes.** Nothing in the test's files.

**R5. Should the carried-over design choices be accepted?** The choices are: 4,000 replications; K earlier samples for dle; J in {1, 8}; and a relation argument as one remedy.

- **Ruling.** All four are accepted.
  - **J in {1, 8}.** Harder to keep the default.
  - **4,000 replications.** More unconfirmed triggers go to the follow-up; still unconfirmed, they give U (R3). So the cut from 6,000 cannot ease the record.
  - **dle and the relation argument.** Remedy questions for after the run.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

## SIM-012

**M1. What happens after a control failure, or after a generator check that fails by chance (probability about .002)?**

- **Ruling.** Keep the refusal of any other seed.
  - A generator-check failure stops run.R before any program. The test then has no verdict and the record is U, with no warrant.
  - CONTROL FAILED is U.
  - A run under a new seed would need new pins in run.R and verdict.R. It would be a new pre-registration, decided by the maintainer if and when it is needed.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**M2. Should protocol section 6 be corrected?** It says rates are compared with the control but marks only the primary rates, and it promises a relation-level null mean that does not exist.

- **Ruling.** Leave the file as it is and list both statements as errata 1 and 2 of PROTOCOL.md, section 7. These quantities are reported only.
- **Decided by.** The protocol as written: no rule needed (erratum).
- **Changes.** Nothing in the test's files.

**M3. Should the R version be added to run.R's cell signature?**

- **Ruling.** No. Every SIM-012 invocation, stage 2 included, runs with R 4.6.2 on this machine. The joint report gives the R version from `sessionInfo.txt`.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

**M4. Should the choices the protocol fixes one way be confirmed?** The choices: cells 3, 4, 5, 6, 12, 13 decide; mu = .10 reported only; branch D has its own action; the anchor-2000 cells count; the INDETERMINATE action; the .01 premise cutoff; and 10,000 programs.

- **Ruling.** Confirmed for the verdict, and limited for the record:
  - **The anchor-2000 cells, and the condition on cells 2 and 11.** Harder amendments: they stand (rule 2).
  - **INDETERMINATE.** U (rule 4).
  - **10,000 programs, and the .01 cutoff.** Neutral, or wording only.
  - **Branch D.** The register's "if rejection exceeds .075" covers every cell of its design, cells 2 and 11 included. A branch D that holds is therefore recorded C, beside the script's own D action (rule 1).
  - **The mu = .10 demotion, and stage 2.** Both were made in the repair and both make keeping easier: cells 7 to 10 could fire the rule in the first design, and stage 2 can turn a stage-1 estimate above .075 into "does not exceed". The two readings:
    - (i) verdict.R's own (RULE DOES NOT FIRE, with cells 2 and 11 below .075 by more than 3 MC SEs);
    - (ii) the first design's, under which every one of the three primary stage-1 rates of cells 3 to 10 is at or below .075 by point estimate.

    verdict.R prints the stage-1 rates of every cell: in the first verdict log when stage 2 is required, otherwise in its cell table. W is recorded only if both readings agree; otherwise U.
- **Decided by.** Rule 3, with rules 1, 2 and 4 for the parts named.
- **Changes.** Nothing in the test's files.

**M5. Is it acceptable that, from the frozen non-git copy, run.R's stop on modified files cannot act?**

- **Ruling.** Yes. The version and fingerprint pins act. The common check of FREEZE.md (all package files) is made before the run and before each verdict.R. PROTOCOL.md, section 7, erratum 3, records that the protocol's statement does not hold here.
- **Decided by.** Earlier decision E1 (run from the frozen copy).
- **Changes.** Nothing in the test's files.

## SIM-028

**T1. Is the stage-2 budget of 0 to 9.6 h at N2 = 6,000 acceptable?**

- **Ruling.** Yes. Stage 2 is run if verdict.R asks for it, exactly as frozen.
- **Decided by.** Earlier decision E2.
- **Changes.** Nothing in the test's files.

**T2. Should stage 2 decide by point estimate (FIT or LIMIT, with a "near edge" flag), unlike SIM-012?**

- **Ruling.** verdict.R's verdict is reported as printed, and the record is limited.
  - Stage 2 by point estimate replaced the first design's NOT CONFIRMED in the repair. It makes it easier to declare a unit fit.
  - The two readings: (i) verdict.R's FIT or LIMIT; (ii) the "near edge" flag, which marks a rate within three edge SEs of an edge, the first design's NOT CONFIRMED condition.
  - A unit flagged "near edge" is also an unresolved comparison.
  - Records: a FIT unit without the flag is W; a FIT unit with the flag is U; a LIMIT without the flag is C; a LIMIT with the flag is U.
- **Decided by.** Rule 4, with rule 3.
- **Changes.** Nothing in the test's files.

**T3. Should any uncovered condition get its own test, and is a LIMIT at path 77 a finding about `qtp_progress()` at design point B?**

- **Ruling.** Not open now.
  - The uncovered conditions are recorded as limits of scope in the register text.
  - A new test for any of them is the maintainer's call later.
  - How to read a LIMIT at path 77 is part of the documentation after the run. The protocol already requires that every verdict be cited with its design point.
- **Decided by.** After the verdict: the maintainer's call then.
- **Changes.** Nothing in the test's files.

**T4. Should the package fingerprint be pinned in the scripts, or covered by the joint freeze record?**

- **Ruling.** Covered by the joint freeze record. `run-all.sh` checks the md5 of every package file before the run and before verdict.R. The joint report compares the fingerprint in the manifest with 40bf29354f6e570879d7b34a1ee43fe0.
- **Decided by.** The protocol as written: no rule needed.
- **Changes.** Nothing in the test's files.

---

## Count by deciding rule

| Decided by | Questions | Count |
|---|---|---|
| Rule 1 | S3, B2, B7 | 3 |
| Rule 2 | S1, B6, B8 | 3 |
| Rule 3 | S5, M4 | 2 |
| Rules 2 and 3 | X3 | 1 |
| Rule 4 | X2, R3, T2 | 3 |
| Rule 5 | X4, C6 | 2 |
| An earlier decision | X1, X5, X6, S2, C2, B5, R4, M5, T1 | 9 |
| The protocol as written: no rule needed | S4, S6, S7, C1, C4, C5, C7, B1, B3, B4, R5, M1, M2, M3, T4 | 15 |
| After the verdict: the maintainer's call then | C3, R1, R2, T3 | 4 |
| **Total** | | **42** |

## Needs the maintainer

**N1. What may change in the rule-5 rerun of CHB-016 and CHA-044?** This is not needed before the stage-1 runs. It is needed before the rerun on the release sheet.

Rule 5 says "with the frozen scripts and only the sheet's checksum changed". The scripts hold more than one value that depends on the sheet:

- **CHA-044.**
  - run.R pins `K$tpb_md5` and `K$pkg_stamp`. The stamp is the md5 of a list that includes the md5 of tpb.csv, so it changes with the sheet.
  - verdict.R holds `TPB_MD5` and `PKG_STAMP`, for reporting only.
  - The stamp's `run:` part changes when run.R is edited.
- **CHB-016.**
  - run.R pins `PC$tpb_md5`. It also holds `tpb_scored = 324L` and `tpb_skill = 322L`, the scored rows and the rows with skill of the TPB layout.
  - verdict.R pins `PIN$tpb_md5` and `PIN$run_md5`, which changes when run.R is edited. Its DESIGN table holds 324 and 322 for cells 1, 9 and 15.
  - If the label merges change the number of rows with skill (for example, by joining a one-row relation to another), the validity check of step 0 fails and the rerun gives INVALID.
- **Both.** Their package fingerprints cover DESCRIPTION, NAMESPACE and R/. A rerun on a release copy with any code or version change would also change those pins.

Options:

- **(a) Narrow.**
  - The rerun copy is the frozen package with only `inst/extdata/tpb.csv` replaced by the release sheet.
  - The script edits are the sheet's md5 and the hashes that follow mechanically from it: CHA-044's `pkg_stamp`; CHB-016's `PIN$run_md5`; and the md5s in the new freeze record.
  - If the release sheet changes CHB-016's 324 or 322, the CHB-016 rerun is not made. Its TPB cells then describe the earlier sheet only, and a new pre-registered test is needed for the release sheet.
- **(b) Broad.** As (a), but the counts 324 and 322 may also be updated to the release sheet's values. This changes a validity check, not the decision rule.
- **(c) Release code.** Rerun on the release package as a whole, with every pin updated.

**Recommendation: (b).** The label changes merged into main on 2026-12-18 (198305a) already move the counts: the sheet on main has 338 scored rows in place of 324, and the number of rows with skill moves with it. Under (a) the CHB-016 rerun could therefore not be made, and the rerun that rule 5 requires would fail for that test. The two counts are facts about the sheet, like its checksum. They are read off the release sheet before the rerun, and the difference between the frozen scripts and the rerun scripts is published with the rerun, so that a reader can see that nothing else moved. (c) is a new test. The maintainer decides this before the rerun. It does not affect the runs frozen here.

No other question is left open by the five rules and the protocols.
