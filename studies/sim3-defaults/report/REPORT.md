# sim3-defaults: joint report on six default tests (runs of 2026-12-18 and 2026-12-19)

This report gives, for the six pre-registered tests of `studies/sim3-defaults/` (PROTOCOL.md), what each frozen rule printed and the record that PROTOCOL.md, section 5, maps it to. It contains what PROTOCOL.md, section 12, lists. It chooses no remedy: every change to a package default, to the API or to the register's wording is the maintainer's decision.

Layout of this folder: `sections/<ID>.md` holds the full section of each test (written by one agent, then corrected by an independent checker who recomputed every number; `sections/EDITS.md` lists the only edits made for this report); `scripts/<ID>/` holds the recompute scripts and their outputs, and `scripts/<ID>/check/` the checker's; `scripts/followups/` holds the wrapper that ran SIM-028's stage 2; `logs/` holds the verdict logs and the driver records; `MANIFEST.md` gives size, line count and md5 of every output file and log, and the hashes checked before each run. `check/` holds the copy of this report as it stood before the adversarial check (`check/REPORT-before-check.md`). Paths below are relative to this folder unless they start with `C:/qtpR-sim/`, which marks a location on the machine that ran the tests; the run outputs stay there, outside the repository. The copied scripts read the run outputs by their absolute machine paths under `C:/qtpR-sim/out-sim3/`, written in their first lines (`scripts/SIM-012/recompute.R` takes the two file paths as arguments, as its header says; the header of `scripts/followups/sim028-stage2.sh` names the machine folder it expects for itself and `hashlib.sh`). They do not depend on this folder's layout, and they run only on a machine that holds those outputs.

Every number below is taken from a section or a log and agrees with it. Where a statement comes from a reading or a table that does not decide, it is marked *indication, not deciding*.

## (a) Summary

- All six tests ran in full from the frozen package copy, one after another, in the frozen order. Before every run and every verdict, the md5 of every frozen test file and package file matched FREEZE.md (`logs/run-all.out`; `logs/SIM-028-followup-driver.log`). For the six stage-1 verdicts the record of the second check is the absence of a mismatch line in `run-all.out` (section (g), item 4). Each run's package fingerprint agrees with FREEZE.md, section 7.
- One follow-up was prescribed and made: SIM-028's stage 2, run by hand with the command of FREEZE.md, section 6. No other test asked for one.
- Five tests printed outcomes that the mapping records as C (the default is to change): CHB-016 (both checks), CHA-044, REV-056, SIM-012 and SCO-016. None of these five defaults gets a warrant from this run.
- CHB-016 printed UNRESOLVED (layout-dependent) for both checks. The current thresholds are recorded C. None of the candidate replacements is warranted by this run: the candidate rule RB keeps the false-warning rate at or below .075 in the deciding cells but not in transfer cell 11. Section 5 names a replacement to propose only when reading A's branch is MOVE, and gives a procedure for STAY; for UNRESOLVED it says nothing, so the section and this report name no replacement. What section 5 intends for this branch is cross-test point X-4.
- CHA-044 printed 1-EITHER, with 2-CAP-BLIND for both remedies. The choice between the two per-group remedies, and between reporting and capping across groups, is the maintainer's.
- REV-056 printed outcome A: 841 confirmed triggers, 730 of them clear. Under the frozen standard of its protocol, section 8, the remedy proposal is that `tau` has no default; that standard is itself the maintainer's to keep or not.
- SIM-012 printed RULE FIRES, through one deciding cell (cell 6). SCO-016 printed TRIGGERED at its first look, on the label-change share at all three levels of unstated uncertainty.
- SIM-028 has a record per path: 21 W (warrant), 44 C and 19 U (unresolved, no warrant) of 84 paths. How these combine into the one register row is not stated by PROTOCOL.md and needs a ruling.
- The TPB cells of CHB-016 and CHA-044 describe the bundled sheet with md5 712943f1407979d6cf5dc97d5f955787. Their rerun on the release sheet (rule 5) is not made, and what may change in it (RULINGS.md, N1) is open.
- Four cross-test points need a ruling (section (e)): the "as its warrant" sentences of three test protocols against the section-5 mapping; N1; the combination of SIM-028's per-path records and the record of its path 22; and what section 5 leaves unstated for CHB-016's UNRESOLVED branch.

## (b) Terms

- **Default**: a value, threshold or rule the package applies when the user does not choose one. **Warrant**: the evidence on which a default rests. **Register**: `tools/decision-register.md` and `.csv`; each of the six rows had warrant type "none" and high priority.
- **Record W, C, U** (PROTOCOL.md, section 5). **W**: warrant recorded (own simulation, or exact computation for CHA-044), with the scope of PROTOCOL.md, section 3. **C**: the default is to change; which change, and when, is the maintainer's call. **U**: unresolved, no warrant; the default stays without a warrant, and any action is the maintainer's call. A refusal or invalid run gives no record.
- **Rules 1 to 5** (PROTOCOL.md, section 2, accepted 2026-12-18). Rule 1: where the register's wording settles a point, it binds. Rule 2: an amendment that makes it harder to keep a default stands. Rule 3: an amendment that makes it easier to keep a default, made after trial numbers were visible, does not decide alone; both readings are reported, and the default gets a warrant only if both agree. Rule 4: a comparison the simulation cannot resolve is never recorded as a warrant. Rule 5: the two tests that use the TPB layout describe the sheet before the label changes and are rerun once on the release sheet, with the frozen scripts and only the sheet's checksum changed.
- **E1, E2**: the two earlier decisions (RULINGS.md, section 0). E1: the tests run one after another on 10 cores from the frozen copy, SIM-028 last. E2: follow-ups are run exactly as the frozen protocols say, without a new decision.
- **Amendment**: a point where the operational rule departs from the register's wording or from the rule before a change. **Trial numbers**: results of small runs by reviewers or pilots, visible to those who wrote or repaired a test. **Reading**: one way of applying a rule; the **binding** reading decides, others are printed beside it.
- **Program**: one simulated data set (a research program, a literature or a review record). **Cell**: one combination of the design factors, with its programs or replications. **Deciding cell**: a cell that enters the rule; **transfer** or **reported-only** cells are printed beside it.
- **MC SE** (Monte Carlo standard error): the standard error of a simulated quantity that comes from the finite number of programs. **Paired MC SE**: that of a difference between two procedures scored on the same programs. **Joint MC SE** (CHB-016): from a bootstrap that resamples thresholds and rates together. **Edge SE** (SIM-028): the binomial SE a rate would have at .025 or .075, times the design effect for clustering.
- **"Near edge"** (SIM-028): at stage 2, a rate within 3 edge SEs of .025 or .075; the first design's NOT CONFIRMED condition. **"Not separated from .075"** (CHB-016): a rate within 3 joint MC SEs of .075. **Clear trigger** (REV-056): a confirmed trigger in which the oracle passes, the default is beyond its threshold by more than 3 of its own MC SEs, and the DL estimate is inside by more than 3 of its own.
- **Bradley's band**: the interval [.025, .075] for a test of nominal size .05.
- **DL**: DerSimonian-Laird estimate of tau, the between-study standard deviation. **PM**: Paule-Mandel estimate. **LOO**: leave-one-out tau. **CR2**: cluster-robust SE with the CR2 small-sample correction. **CRPS**: continuous ranked probability score. **TPB**: the bundled example sheet `inst/extdata/tpb.csv` and its layout.
- **CS, R95, RB** (CHB-016): the current thresholds; thresholds at the 95th null percentiles; at the 98.33rd. **D, B, J** (CHA-044): the default verdict rule; Bonferroni (cov_p/2 for each narrow test); one test of the joint count. **W and U in CHA-044's step 2** are the program-level false-warning rate without adjustment and the bound under the Holm cap; they are not the records W and U. **L** (SCO-016): the class-weighted share of programs whose label changes, an upper bound of the change in balanced accuracy (BA). **Look**: one interim analysis of SCO-016's sequential design. **Stage 2**: the extension of undecided cells (SIM-012, SIM-028). **Path / unit** (SIM-028): one way of perturbing the sheets / paths that are the same procedure by algebra, judged together. **FIT FOR USE / LIMIT**: SIM-028's verdicts on a unit.
- **Register identifiers** such as CHA-062, CHA-063 and PRG-019 name other rows of the register; **issue #12** is the repository issue on bias-adjusted references. **NOTES.md** is a test's own record of its design and repairs, beside its `protocol.md`.
- **CHB-016 secondary rules**: S scales the coverage change by its paired SE; G clusters the paired SEs by relation; **SB** and **GB** are these rules with thresholds at the 98.33rd null percentiles, as for RB. They are reported only. **Missed flip**: a sign reversal of mean skill that the replacement sign rule does not count.
- **CHA-044**: `cov_p` is the p-value cut (.025). **Holm cap**: Holm's step-down adjustment over all tested groups of one forecaster, within direction; a warning is kept only if the Holm-adjusted p is below `cov_p`. **1-EITHER**: both B and J hold the per-group rate at `cov_p`. **2-CAP-BLIND**: the Holm cap holds the program-level rate, but in some layouts no data can produce a warning under it. **G0-G3**: the validity gates (design, package path, quadrature error, agreement of simulation with exact values).
- **REV-056**: J is the number of relations in a comparison (1 or 8); K is the number of earlier samples per relation that the arm `dle` uses. **Oracle**: scoring with the true tau. Arms of the section-8 proposal: **`dlp`**, one DL estimate from all rows (a DL default as `qtp_compare()` would compute it now); **`dl`**, a DL estimate per relation from the scored samples; **`dle`**, a tau fixed in advance, DL from K earlier samples per relation. **S** is the sign-agreement criterion (at least .95); **R high** is rejection above .075. A **shortfall** of an arm is a failure of a criterion that the oracle passes, by more than 3 paired MC SEs.
- **SIM-012**: w is the probability that a study not significant in the expected direction is published; mu is the true mean effect. **Premise**: the condition of the register's sentence that the published mean falls by a material amount while the true effect is stable.
- **SCO-016**: u is the standard deviation of the commitment error that a blank `delta_se` hides; **set A** holds all scenarios and **set B** the benchmark-only scenarios; **flip share**: the share of programs in which the sign of mean skill changes. `anchor_tau_share` is the share of the relation's heterogeneity that a commitment carries (0 for commitments from outside the data).
- **SIM-028**: c is the published-value error in SEs (0, .5, 1). Path names join the analysis (`pub` published values, `drop50` tau dropped with probability .5, `drop100` tau dropped from every review, `fixed` fixed-effect pool, and the added analyses `ferand`, `hkother`, `dlother`), the membership (`full`, `remNN` with NN% of members removed, `addNN` with NN% added) and the error (`e000`, `e050`, `e100` for c = 0, .5, 1); `kblank` marks a blank k, and the prefix `B.` marks design point B. **Design point A**: tau one median SE, one sample per paper; **B**: tau three median SEs, three samples per paper, paper correlation .5.
- **md5, sha256**: file checksums. **Fingerprint**: a test's own hash of the package code (MANIFEST.md, section 3). **Indication, not deciding**: a number or reading that the frozen documents print but that does not enter the rule.

## (c) The six tests

| Test | Default tested | Printed outcome (verbatim) | Record (PROTOCOL.md section 5) | Scope (PROTOCOL.md section 3) | Follow-up | Run time, run to verdict (`run-all.out`) | Section |
|---|---|---|---|---|---|---|---|
| CHB-016 | `qtp_check()` triggers of tau_sensitivity and tau_hindsight: `sens_coverage = .05`, `sens_skill_se = 1`, any sign change | "tau_sensitivity (Paule-Mandel tau): UNRESOLVED (layout-dependent)" and "tau_hindsight (leave-one-out tau): UNRESOLVED (layout-dependent)" | C for the current thresholds in both checks; no replacement named or warranted (section 5 is silent for UNRESOLVED: X-4) | Correctly specified normal random-effects models; not CHA-062, CHA-063; TPB cells: sheet md5 712943f1407979d6cf5dc97d5f955787 until the rule-5 rerun | None prescribed; none run | 1:04:31 | `sections/CHB-016.md` |
| CHA-044 | Coverage verdict rule: "too narrow" if min(p_narrow50, p_narrow95) < cov_p (.025), no adjustment | "VERDICT: 1-EITHER ; B: 2-CAP-BLIND ; J: 2-CAP-BLIND" | C | Known loadings only (fitted programs open under PRG-019); TPB cells: sheet md5 712943f1407979d6cf5dc97d5f955787 until the rule-5 rerun | None (gate G3 passed; no reseed) | 0:58:47 | `sections/CHA-044.md` |
| REV-056 | `qtp_compare(..., tau = 0)` | "VERDICT: outcome A. THE RULE FIRES." | C | Sample level; no checkpoint rows, no overlap; J = 1 and 8 only; at most 4,000 replications per cell | None (outcome A) | 2:08:23 | `sections/REV-056.md` |
| SIM-012 | SEs of the review simulator drawn uniform, independent of effect, year and method | "VERDICT (the register's rule; cells 3, 4, 5, 6, 12, 13): RULE FIRES." | C (document; prioritize issue #12) | Selection inducing a correlation of -.06 to -.19 (not -.45); mu = .30; precision trend 5% a year | None (no stage 2 required) | 2:05:02 | `sections/SIM-012.md` |
| SCO-016 | A blank `delta_se` defaults to 0 (NA read as 0) | "VERDICT: TRIGGERED" (at look 1) | C | Commitments from outside the data (anchor_tau_share = 0); not the TPB layout, not `qtp_reviews()`, not u above .20 | None (decided at look 1) | 1:30:22 | `sections/SCO-016.md` |
| SIM-028 | Simulated review sheets complete and error-free | No VERDICT line. Stage 1: "STAGE 2 REQUIRED. Stage 1 leaves 26 unit(s) undecided ..." Final: "Control: the generator's own sheets are FIT FOR USE ..."; paths by verdict: register FIT FOR USE 21 of 60, LIMIT 39 of 60; added 5 and 11 of 16; pointB 3 and 5 of 8 | Per path: W 21, C 44, U 19 of 84; help-page statement in every outcome; combined row open | Two design points; uncovered conditions of PROTOCOL.md 3.6 | Stage 2 (26 null cells to 6,000 programs), run by hand | Stage 1 2:01:07; stage 2 05:52:40 to 07:33:06 (`SIM-028-followup-driver.log`) | `sections/SIM-028.md` |

## (d) Per test

### CHB-016

- **Printed** (`logs/CHB-016-verdict.log`, lines 540, 548): UNRESOLVED (layout-dependent) for both checks. PM: CS above .075 in cells 1 (0.3330), 10 (0.3120) and 11 (0.9035); RB holds in cells 1-7 and 10 but is 0.6755 (joint MC SE 0.0127) in cell 11, and its cell-10 rate 0.0685 is not separated from .075. LOO: CS above .075 in cells 1, 3, 5, 6, 7, 10, 11; RB holds in the deciding cells (0.0155, 0.0237, 0.0270) but is 0.1090 (0.0070) in cell 11.
- **Printed beside it**: reading B MOVE to RB (both checks); reading C UNRESOLVED (layout-dependent) for PM, MOVE to R95 for LOO; reading D MOVE to R95 (both); the two-sided band UNRESOLVED under all four readings. RULINGS.md B2 and B3 had ruled before the run that reading A binds.
- **Record C** for both checks, from the row "CHB-016 | exit 0, any branch | C for the current thresholds, in both checks (rule 1)". The row names a replacement only if reading A's branch is MOVE (and a procedure for STAY). Reading A's branch is UNRESOLVED (layout-dependent), so the row names none; whether the test protocol's UNRESOLVED proposal is what section 5 intends here is open (X-4). No candidate is warranted: RB, the last candidate, fails in cell 11 for both checks.
- **Rule 3**: the one easier post-review amendment (#5, the one-sided criterion for CS) is moot under rule 1. One-sided and two-sided readings both reject CS; they agree, and neither keeps the current thresholds.
- **Checks**: hashes matched before run and verdict (`run-all.out`); fingerprint `code_hash` 3d5437feb034eb179f6e151854a8afdc as pinned. 0 failed programs.
- **Not shown**: a warrant for any rule of the tested form in every correct-model layout; whether warnings where the DL fit is itself miscalibrated (cells 1, 10, 11) are wrong in substance; misspecified models; the release sheet.

### CHA-044

- **Printed** (`logs/CHA-044-verdict.log`, line 55): "VERDICT: 1-EITHER ; B: 2-CAP-BLIND ; J: 2-CAP-BLIND". Exact deciding values: the largest per-group null rate of "too narrow" is 0.0448839 for D (316 of 482 cells above .025), 0.0235384 for B and 0.0249906 for J. Step 2: W = 0.7155 (B) and 0.7162 (J); U = 0.02385 (B) and 0.02467 (J); 22 (B) and 18 (J) of 92 layouts blind in some direction.
- **Printed beside it** (line 56): "INDICATION, not deciding ...: 1-JOINT ; 2-CAP with procedure J" (the tie-breaks of 2026-12-11).
- **Record C**, from the row "CHA-044 | any other combination | C. Choosing B or J, and reporting or capping, is the maintainer's call. 2-CAP-UNCONFIRMED: the cap is not certified". The last sentence does not apply.
- **Rule 3**: no CHA-044 amendment falls under it. All printed readings deny a warrant; a bound on either verdict (computed from printed numbers, not a frozen reading) would give 1-NONE, also C.
- **Checks**: hashes matched (`run-all.out`); stamp `run:f8fb7041... pkg:a5c0bfcc...` in all 3,044 rows, compared with FREEZE.md by hand; gates G0 to G3 passed.
- **Not shown**: fitted programs, where tau is estimated from the scored rows (open under PRG-019); other Holm families; the release sheet.

### REV-056

- **Printed** (`logs/REV-056-verdict.log`, lines 34-37): "VERDICT: outcome A. THE RULE FIRES." with 841 confirmed triggers and 1 unconfirmed (cell 1933, log score, sign agreement; 1.90 paired MC SEs). 730 confirmed triggers are clear; 0 clear among the 504 comparisons with equal stated SDs.
- **Printed beside it**: point estimates alone, 842 triggers of 3,312 comparisons; the sample-clustered test at J = 8, 443 confirmed; 775 of the 841 in comparisons the oracle passes.
- **Record C**, from the row "REV-056 | outcome A | C (remedy: protocol section 8 proposal, the maintainer's call)".
- **Readings**: not a rule-3 case (amendment #6 is from the first design and matters only for outcome B). Frozen rule (841 confirmed) and literal reading (842) both fire; they agree.
- **Checks**: hashes matched; the five gates passed; fingerprint sha256:f072ffbe... in every cell, as recorded in FREEZE.md (record only, checked by hand).
- **Not shown**: how often the default misleads in real data; checkpoint rows, overlap, J other than 1 and 8; a changed `qtp_compare()` itself.

### SIM-012

- **Printed** (`logs/SIM-012-verdict.log`, line 60): "VERDICT (the register's rule; cells 3, 4, 5, 6, 12, 13): RULE FIRES." Cell 6 (w = .2, growth from anchor 2015) exceeds: review-pair rate .08465 (MC SE .00218), 4.43 MC SEs above .075; relation-level rate .08470 (.00278), 3.48 above. The other five deciding cells do not exceed. Control rates .04790, .04650, .04940, inside the band; no stage 2 required.
- **Printed beside it**: branch D does not hold; the extension (cells 7-10) does not exceed; cell 14 NOT SETTLED.
- **Record C**, from the row "SIM-012 | RULE FIRES | C (document; prioritize issue #12)".
- **Rule 3**: (i) verdict.R's reading, RULE FIRES; (ii) the first design's reading, under which cell 6's stage-1 rates above .075 deny a warrant. They agree (*indication, not deciding* for a C record).
- **Checks**: hashes matched; fingerprint e1aaef2710d7cae1fd12c9c11de36fae and version 0.0.1.9006 in all 14 rows; 80 of 80 generator checks "ok"; 0 failed programs.
- **Not shown**: which explanation holds in real data; firing with anchor 2000 (cell 13 does not exceed); the -.45 correlation the register cites; any bias-adjusted reference.

### SCO-016

- **Printed** (`logs/SCO-016-verdict.log`, line 433): "VERDICT: TRIGGERED", at look 1: 6 of 18 deciding quantities above, all six of them L; 12 below; 0 unresolved. L at u = .05 is 0.0609 (set A) and 0.0806 (set B); the smallest margin is 33.8 MC SEs above .02. Every flip share is below .05.
- **Printed beside it**: the literal reading (point estimates, no MC SE) is also triggered.
- **Record C**, from the row "SCO-016 | TRIGGERED (any look) | C", within the scope anchor_tau_share = 0.
- **Rule 3** (sequential looks): (i) the verdict at the first decisive look and (ii) the fixed-sample reading at look 1 are both TRIGGERED at look 1. They agree.
- **Checks**: hashes matched; fingerprint 87068dff677c124b48f2df42c2307fe0 in every row, also recomputed from the 17 file md5s; validity checks 1-7 passed.
- **Not shown**: the bundled TPB layout (anchor_tau_share = 1); the `qtp_reviews()` path; u above .20; which label is right; that skill is unaffected.

### SIM-028

- **Printed**: no line begins "VERDICT". Stage 1 (`logs/SIM-028-verdict.log`, line 100): 26 units undecided, STAGE 2 REQUIRED (exit 2). Final (`logs/SIM-028-verdict-2.log`, lines 10, 104-109; exit 0): control FIT FOR USE, 0.0488 (0.0020) and 0.0504 (0.0019) on 6,600 programs; at stage 2, 12 of the 26 units FIT FOR USE (8 flagged "near edge") and 14 LIMIT (11 flagged).
- **Records per path** (sections/SIM-028.md, section 4, recomputed): W 21, C 44, U 19; by unit W 19, C 39, U 19. Rows: "exit 0, unit FIT FOR USE, no 'near edge' flag | W ..."; "... FIT FOR USE with 'near edge' | U (rules 3 and 4)"; "... LIMIT, no 'near edge' flag | C ..."; "... LIMIT with 'near edge' | U ..."; and "every outcome with exit 0 | the help page states that the sheets are idealized (rule 1)".
- **Rule 3**: verdict.R's FIT or LIMIT and the "near edge" flag agree for the 15 units FIT at stage 1 and the 4 unflagged FIT units of stage 2 (W), and disagree for the 8 flagged FIT units (U).
- **Path 22**: the change test is a LIMIT 3.60 edge SEs above .075 without a flag; the stable-effect test is flagged. The literal row gives U; a reading by the deciding test alone would give C (section (e)).
- **Checks**: hashes matched before stage 1, before stage 2 and before each verdict; fingerprint 40bf29354f6e570879d7b34a1ee43fe0 in every row (record only, checked by hand).
- **Not shown**: a combined register record; design points other than A and B; the conditions PROTOCOL.md 3.6 lists as not covered.

## (e) Decisions for the maintainer

The options below are those the frozen documents and the sections name. "For" and "against" give what the run says. No option is chosen here.

### CHB-016: thresholds of tau_sensitivity and tau_hindsight

1. **Change the current thresholds** (required by record C; form and timing open). For: CS fails under every reading and both bands; the current "any sign change" rule fires in 0.0403 (PM) and 0.2095 (LOO) of cell 3 programs. Against: none in the run; it does not say what to change to.
2. **Replace the two sign triggers by the register's replacement sign rule and state the measured rates and power in the help text** (test protocol section 8, "in every valid outcome"). For: the replacement rule's rate is at most 0.0010 in the deciding cells. Against: it misses 1 (R95) and 3 (RB) sign reversals for PM, all in cell 11. *Indication, not deciding:* in cell 11 the replacement rule alone fires in 0.0840 (PM) and 0.0900 (LOO) of correct-model programs.
3. **Report the checks' numbers as a note, not a warning, until another statistic is tested** (test protocol section 8, for UNRESOLVED). First candidates named: secondary rules S and G, and CHA-062's paired cluster bootstrap; a new rule needs its own pre-specified test. *Indication, not deciding:* SB is above .075 in cell 11 for both checks, and GB in cells 10 and 11 (PM) and 11 (LOO).
4. **Readings B, C, D.** Already ruled (B2, B3): they do not change the record. *Indication, not deciding:* reading B gives MOVE to RB for both checks, with RB's rates in cells 1-7 separated from .075.
5. **Help text for the layouts where a candidate rule warns often** (cells 10 and 11 for R95 PM; 7, 10, 11 for R95 LOO; 11 for RB).
6. **Inclusive sign wording**, outside the register's rule; named because missed flips occurred for PM.
7. **CHA-063: record only the printed line**; no warrant for CHA-062 or CHA-063 follows.
8. **The rule-5 rerun**: see N1 below.

### CHA-044: coverage verdict rule

- **Within a group (1-EITHER): B or J.** B: for, largest rate 0.0235384, slack below .025; NOTES.md calls it the smaller change (a leaning of the test's notes, not deciding). Against, lower mean power (0.2196 against 0.2665) and fewer correct warnings in the TPB layouts. J: for, mean power higher by 0.0468 (0.0323 in the TPB layouts). Against, largest rate 0.0249906, no slack. *Indication, not deciding:* the 2026-12-11 tie-break picks J; the review's small simulation with an estimated tau (not part of this test) gave .037 for J and .019 for B in one relation.
- **Across groups (2-CAP-BLIND for both).** Report the Holm-adjusted p only: for, no warning is switched off; against, the program-level false-warning rate stays at W, up to 0.7155 (B) and 0.7162 (J). The cap with a documented blind region: for, U = 0.02385 (B) and 0.02467 (J); against, 22 (B) and 18 (J) of 92 layouts blind in some direction, and fewer correct warnings (for example `tpb_commitment` 0.1356 to 0.0271 for B, 0.1947 to 0.0431 for J). A cap with another family or level: not computed; needs its own register entry. *Indication, not deciding:* the 2026-12-11 tie-break picks the cap with J. A minimum of retained power, if wanted, is set after pilot values were visible (RULINGS.md C3).
- **Fitted programs**: wait for PRG-019, or commission a fitted-program arm as a new test.
- **Per direction or either verdict**: the run reads the bound per direction. If a bound on either verdict is intended, neither B (0.0439) nor J (0.0494) meets it, and the entry needs a new rule. The record is C under either reading.
- **The rule-5 rerun**: see N1 below.

### REV-056: `qtp_compare()` tau

Shortfalls (S and R high; clear in parentheses): `dlp` 486 (431), `dl` 122 (89), `dle` 329 (187). Under the frozen section-8 standard (one shortfall decides; RULINGS.md R1 leaves the standard to the maintainer) both DL defaults are passed over.

1. **`tau` without a default; a call without it stops and points to `qtp_tau()`** (what the frozen proposal prints). For: the default fails where DL passes in 841 confirmed comparisons, 730 clear; the package's own pipeline already passes `tau`. Against: it breaks every direct call that omits `tau`, including `tests/testthat/test-checkpoints.R:30`.
2. **`tau = NULL`: one DL estimate from all rows, with a message.** Against: 486 shortfalls. *Indication, not deciding:* 463 of them are at J = 8; at J = 1 `dlp` is the same computation as `dl` (23).
3. **`tau = NULL` with a relation argument: DL per relation, with a message.** Against: 122 shortfalls. *Indication, not deciding:* 107 of the 122 are at true tau = 0, where the default is the oracle; NOTES.md estimated about .29 as the chance of at least one spurious shortfall for `dl`.
4. **What the help page can promise for a tau fixed in advance (`dle`)**: 329 shortfalls (187 clear). *Indication, not deciding:* about as many at K = 100 as at K = 10.
5. **In every case**: help text, the unit test, NEWS, register row. Related, outside the row: `summary()`'s cluster default at J > 1 (*indication, not deciding:* with sample clusters the rule also fires, 443 confirmed).

### SIM-012: SE distribution of the review simulator

- **A. Documentation** (the register's action): the sentence, worded "the mean effect over conducted studies is stable", in `qtp_progress()`'s limitations and the README, with the rates of cell 6; also name the single tests above .075 in non-exceeding cells (cell 9 R2008; cell 14 R2008 and R2015). For: premise met, no qualification applies. Against: one cell of six, anchor 2015 only; cell 13 does not exceed.
- **B. A reading rule from the base-SE strata.** *Indication, not deciding:* in cell 6 the excess gain is concentrated in the low tercile.
- **C. `pub_weight` and `n_growth` arguments in `qtp_simulate_reviews()`**, the option that touches the tested generator; whether its defaults stay is the maintainer's call.
- **D. Priority for issue #12**, with the printed note that the exceeding rates are ones no reference enters, so the run gives no evidence that issue #12 removes them.
- **E. Register entry**: C with the scope above, citing the run (see the cross-test point on "as its warrant").

### SCO-016: blank `delta_se`

1. **In `qtp()`, a blank `delta_se` on a non-theory row with anchor_tau_share 0 is no longer read as 0 silently**, by one of two forms that discharge the verdict: (a) an error that names the rows, or (b) a dedicated warning that marks them. The existing issue line does not discharge it. The simulation cannot choose between (a) and (b). *Indication, not deciding:* a stop would stop 0.7000 of simulated programs at every u; stopped and affected 0.0475, 0.1419, 0.2553 at u = .05, .10, .20.
2. **`qtp_accuracy()`**: return NA scores for a missing `delta_se`, or keep the replacement with a warning.
3. **The other places with the same rule** follow the same policy (`score_rows()`, the founder table of `qtp_check()`, `qtp_compare()`). **Documentation** as listed.
4. **Register**: after the change, own simulation for the new behavior and the scope (test protocol section 8). Section 5 does not say whether this run can be cited as the warrant of a changed behavior (X-1).
5. **Theory-derived commitments**: whether to extend the requirement stays open. *Indication, not deciding:* programs not stopped but affected, 0.0134 to 0.1263.
6. **Imputation** (relation's tau, founding SE): reported only. *Indication, not deciding:* both put L above .02 at every u, including u = 0.
7. **A second arm for commitments copied from the data (the TPB layout)**: a new test (RULINGS.md S6).

### SIM-028: simulated review sheets

1. **Help page "Idealized sheets"**: required in every exit-0 outcome (rule 1). For: baseline analysis component -0.00001 against, for example, +0.00426 at pub-rem75.
2. **Register entry**: own simulation for the 21 W paths, each with its design point; the limit documented for the 44 C paths; "unresolved, no warrant" for the 19 U paths. The combination into one row is open (below).
3. **Document the liberal limits** (published-value error; path 76; path 84). Against a broader statement: `hkother` is W at A with full membership (path 73). `commitment = "recomputed"` is named only as an untested alternative.
4. **Document the conservative limits** (rem25 at c = 0; rem75, rem100; paths 70, 74, 79, 82).
5. **U paths**: for the 11 LIMIT "near edge" paths, section 5 allows "not shown fit for use"; for the 8 FIT "near edge" paths, section 5 names no wording. *Indication, not deciding:* the `ferand` paths with full membership sit just below .075 (path 71: 0.0732, 0.0744; path 83: 0.0747).
6. **Design point B**: path 77 is W, so the case of protocol section 7, step 5, does not arise.
7. **Optional perturbation arguments** in `qtp_simulate_reviews()`: nothing in the run for or against.

### Cross-test points that need a ruling

**X-1. "As its warrant" in the test protocols, against the section-5 mapping.** Three frozen test protocols say, for every outcome or every valid one, that the register records the run as the warrant:

- SIM-012, protocol.md section 8 (line 375): "In every outcome the register row records the run (package version and fingerprint, date, the hashes of `cells.csv` and `stage2.csv`) as its warrant." Section 5 maps RULE FIRES to C.
- CHB-016, protocol.md section 8 (line 268): "In every valid outcome. ... Record the test as the warrant of CHB-016." verdict.R prints "record this test as the warrant of CHB-016" (verdict log, line 559). Section 5 records C.
- SIM-028, protocol.md section 8 (line 349): "After an interpretable run ...: change the register entry SIM-028 from "none" to "own simulation", with the verdict of each path"; the final log prints "'own simulation' for the 84 paths, each with its verdict" (line 115). Section 5 gives C or U to 63 of the 84 paths.

PROTOCOL.md, section 7, lists the statements that section 5 supersedes; it covers CHB-016's STAY, REV-056's outcome-B text, SCO-016's NOT TRIGGERED text, SIM-012's warrant proposal and SIM-028's flagged FIT units, but none of the three sentences above. The SIM-012 and CHB-016 sections read section 5 as governing (the run is the evidence for C, not a warrant for the default) and leave the confirmation to the maintainer. The other three protocols tie a warrant to an outcome that did not occur (REV-056 outcome B; SCO-016 NOT TRIGGERED; CHA-044 1-KEEP), or to the changed behavior after a C (SCO-016: "warrant becomes own_simulation, for the new behavior"; CHA-044: the new bound "certified by derivation and exact computation for known loadings"). Section 5 defines records for the current defaults and, for CHB-016 only, for a replacement; it does not say whether a run can be cited as the warrant of a replacement the maintainer adopts.

**X-2. N1 of RULINGS.md: what may change in the rule-5 rerun.** CHB-016's run.R holds `tpb_scored = 324L` and `tpb_skill = 322L`, and its verdict.R holds 324 and 322 for cells 1, 9 and 15; the sheet on main has 338 scored rows. CHA-044's pins move with the sheet's md5 through its stamp. Options: (a) narrow, only the sheet's md5 and the hashes that follow from it, under which the CHB-016 rerun could not be made; (b) broad, (a) plus the counts 324 and 322 read off the release sheet; (c) the release code as a new test. RULINGS.md states its own recommendation as (b). The choice is the maintainer's, before the rerun.

**X-3. SIM-028: one register row from 84 per-path records, and path 22.** Section 5 records per path (W 21, C 44, U 19) and is silent on the row. The section names the entry of option 2 above as the form that follows the per-path records, and leaves the combination open. Path 22 is a unit LIMIT with "near edge" on its stable-effect test only; its change test is an unflagged LIMIT (0.0841, 3.60 edge SEs above .075). The literal row gives U, which the section records; a reading by the deciding test alone would give C. Neither section 5 nor RULINGS.md T2 addresses this case; either record withholds a warrant.

**X-4. CHB-016: what section 5 leaves unstated for the UNRESOLVED branch.** The row says the replacement proposed is reading A's branch if it is MOVE, and gives a procedure for STAY. It says nothing for UNRESOLVED or UNRESOLVED (layout-dependent). The section reads this as: no replacement proposed, none warranted, record C for the current thresholds. Unstated are whether the test protocol's UNRESOLVED proposal (report the numbers as a note, not a warning; option 3 above) is the proposal section 5 intends, and what C means when the run names no replacement.

**X-5. Other open points the sections list.**

- REV-056: the standard of the section-8 proposal (one shortfall decides; NOTES.md, line 170, put the chance of at least one spurious shortfall at about .23 for `dle`, .26 for `dlp` and .29 for `dl`; RULINGS.md R1 says about one in four) and counting by direction or by J are the maintainer's after the verdict (RULINGS.md R1, R2). Section 8 was rewritten in the repair, knowing the reviewers' numbers (PROTOCOL.md 3.3, amendment #10). `summary()`'s cluster default at J > 1 lies outside the row.
- CHA-044: whether the per-group bound is meant per direction or on either verdict; fitted programs under PRG-019.
- SCO-016: whether the requirement extends to theory-derived commitments; a second arm for the TPB layout.
- SIM-028: no section-5 wording for FIT units flagged "near edge" (option 5).
- CHB-016: verdict.R printed "The maintainer's ruling is needed" because readings A to D differ (lines 545, 553); RULINGS.md B1-B3 had ruled on this before the run.

### Records to enter (PROTOCOL.md, section 5)

The mapping fixes the record and its scope for each row; it does not fix the register's wording, the warrant field or the timing, which are the maintainer's (X-1). The records, with the facts each entry rests on:

- CHB-016: C for the current thresholds in both checks (rule 1); printed UNRESOLVED (layout-dependent) for both checks; no replacement named or warranted (X-4). TPB cells describe tpb.csv md5 712943f1407979d6cf5dc97d5f955787 until the rule-5 rerun (X-2).
- CHA-044: C; printed 1-EITHER, B: 2-CAP-BLIND, J: 2-CAP-BLIND. Known loadings only; fitted programs open under PRG-019. TPB cells as for CHB-016.
- REV-056: C; printed outcome A, 841 confirmed triggers (730 clear). Scope of PROTOCOL.md, section 3.3.
- SIM-012: C (document; prioritize issue #12); printed RULE FIRES through cell 6 (w = .2, growth from anchor 2015). Scope of PROTOCOL.md, section 3.4.
- SCO-016: C for commitments from outside the data (anchor_tau_share = 0); printed TRIGGERED at look 1 (L above .02 at u = .05, .10 and .20, sets A and B).
- SIM-028: per path W 21, C 44, U 19 of 84, each at its design point; the help-page statement that the sheets are idealized. How these form one row is open (X-1, X-3).

The run identifiers an entry can cite: freeze commit 0c991dc (`logs/FREEZE-COMMIT.txt`), the `cells.csv` md5s of MANIFEST.md, section 1, and the run dates of section (h).

## (f) How doubt was resolved

| Test | Point of doubt | Resolved by | Where recorded |
|---|---|---|---|
| All | One convention for Monte Carlo error, or each test's own | Each test's convention; rule 4 applied to every outcome through section 5 | RULINGS.md X2; PROTOCOL.md sections 4, 5 |
| All | Ratify or reject amendments made after trial numbers | By direction: harder stand (rule 2), easier do not decide alone (rule 3) | RULINGS.md X3; PROTOCOL.md section 3 |
| All | Run order, follow-ups, reading the VERDICT line rather than the exit status | E1, E2 | RULINGS.md X1, X5; FREEZE.md section 8 |
| CHB-016 | Does STAY give the current thresholds a warrant? | Rule 1: no; C in every valid outcome. Here the branch is UNRESOLVED | RULINGS.md B7; PROTOCOL.md 3.1 #3, sections 5, 7 |
| CHB-016 | Reading A or B (cells 10, 11 count as false warnings?) | Rule 1: A binds; adding cells 10, 11 is also harder (rule 2) | RULINGS.md B2, X3 |
| CHB-016 | Whole check (A) or per trigger (C) | The protocol as written: A, C reported | RULINGS.md B3 |
| CHB-016 | One-sided or two-sided band | Moot for CS (B7); one-sided for the replacement, two-sided reported | RULINGS.md B1, B6 |
| CHB-016 | A replacement "not separated" from .075 | Rule 4: not warranted; not reached | RULINGS.md X2; PROTOCOL.md section 5 |
| CHA-044 | Known loadings only | The protocol as written; fitted programs open | RULINGS.md C1 |
| CHA-044 | Adjustment whenever W > cov_p (the .0375 limit an indication only) | Rule 2 | RULINGS.md X3; PROTOCOL.md 3.2 #8 |
| CHA-044 | Per-group bound read per direction (easier, first design) | The protocol as written; 1-KEEP excluded by the register's own .0353 | RULINGS.md C5; PROTOCOL.md 3.2 #9 |
| CHA-044 | Minimum power under the cap | The maintainer's call after the verdict | RULINGS.md C3 |
| REV-056 | Outcome B through unconfirmed triggers | Rule 4: U; not reached (outcome A) | RULINGS.md R3 |
| REV-056 | Standard and counting of the section-8 proposal | The maintainer's call after the verdict | RULINGS.md R1, R2 |
| REV-056 | J in {1, 8}, constructed nulls, both scores; 4,000 replications | Rule 2; the cut cannot ease the record | RULINGS.md R5; PROTOCOL.md 3.3 |
| REV-056 | Equal mean tau estimates of `dl` and `dle` (checker's point) | Not an error: same estimator on independent samples of equal size; cells differ by up to .0044 | `scripts/REV-056/resolved-after-check.md`; sections/REV-056.md, section 5 |
| SIM-012 | Demotion of cells 7-10 and stage 2 (easier, after trial numbers) | Rule 3: both readings; they agree | RULINGS.md M4; PROTOCOL.md 3.4 #2, #4 |
| SIM-012 | Branch D against the register's wording | Rule 1: a D that holds is C; D does not hold | RULINGS.md M4; PROTOCOL.md 3.4 #9 |
| SIM-012 | Anchor-2000 cells; cells 2 and 11 below .075 for a warrant | Rule 2 | RULINGS.md M4, X3 |
| SIM-012 | Whether reviewers' numbers were visible | Treated as visible | PROTOCOL.md section 8; RULINGS.md section 0 |
| SCO-016 | L in place of the change in BA | Rule 2 | RULINGS.md S1 |
| SCO-016 | Sequential looks with an unadjusted boundary | Rule 3: W only at look 1; here TRIGGERED at look 1 | RULINGS.md S5 |
| SCO-016 | Sign-flip criterion with almost no power | Rule 1: kept as written | RULINGS.md S3 |
| SCO-016 | Scope anchor_tau_share = 0 | The protocol as written | RULINGS.md S6 |
| SIM-028 | Stage 2 by point estimate | Rules 3 and 4: a "near edge" unit is U | RULINGS.md T2 |
| SIM-028 | Running stage 2 | E2 | RULINGS.md T1 |
| SIM-028 | Component flag | Rule 1: reported, no change of record | PROTOCOL.md 3.6 #11, section 5 |
| SIM-028 | Fingerprint pinned or recorded | Joint freeze record; checked by hand | RULINGS.md T4 |
| SIM-028 | Path 22; one row from per-path records | Not ruled | this report, (e) X-3 |
| CHB-016, CHA-044 | Run on the present sheet, rerun later | Rule 5 | RULINGS.md X4, C6 |
| CHB-016, CHA-044 | What may change in the rerun | Not ruled (N1) | RULINGS.md N1 |

## (g) Errata, disclosure, and what the runs add

PROTOCOL.md, section 7, lists nine errata to the frozen files and five statements that section 5 supersedes; section 8 states what was visible when each test was repaired. Both apply as written. Per test (PROTOCOL.md section 12 asks for both):

| Test | Errata (PROTOCOL.md section 7) | Superseded statement | Disclosure (PROTOCOL.md section 8) |
|---|---|---|---|
| CHB-016 | none | STAY treated as keeping the current thresholds (did not arise) | The statistics reviewer's mini-run of 6,800 programs (null rates and percentiles) was read by the repairer; amendments #5, #6 and #8 came after it (NOTES.md lines 22, 27, 130) |
| CHA-044 | 5, reseed command (no reseed was needed); 9, md5 of the optional `checks/crosscheck.R` (not run) | none | The repairer had read the reviewer's numbers for three TPB relations; two pilots had exposed final exact values of some cells; no pilot value is a threshold (NOTES.md lines 97, 186) |
| REV-056 | 6, `--cores` in follow-up commands (no follow-up); 8, register location line 142 against 143 (not patched) | outcome-B text (did not arise) | The repairer read the two reviews, with numbers from the reviewers' runs and the first pilot; of the second pilot only structure, equality and timing (NOTES.md line 141) |
| SIM-012 | 1, comparison with the control marks only the primary rates; 2, no relation-level null mean; 3, the git check cannot act on the frozen copy (the run records the commit as unavailable) | warrant proposal (did not arise) | NOTES.md does not say whether the reviewers' small-run numbers were visible; PROTOCOL.md treats them as visible |
| SCO-016 | 4, `freeze.R` must not be run (it was not) | NOT TRIGGERED text (did not arise) | The repairer saw the reviewer's small runs (480 and 160 programs) in the review text; no threshold moved (NOTES.md line 18) |
| SIM-028 | 7, register cites `sim_pool()` at lines 212-216; it is at 199-203 (the register patch corrects it) | FIT units flagged "near edge" are not recorded fit for use (applies to 8 paths) | No rejection rate of a perturbed path was seen; a reviewer's script gave the control's two rates on 340 programs (NOTES.md line 13) |

The runs add:

1. **SIM-028's logs print no VERDICT line.** Its verdict.R prints a verdict per path. The driver's and the wrapper's search for a VERDICT line returned nothing: `run-all.out` shows no verdict line under SIM-028, and `SIM-028-followup-driver.log` ends at the exit status.
2. **The driver's echo of the VERDICT line is partial for CHB-016.** It shows only the heading "VERDICT (protocol 7)", because the two verdict lines do not contain the word.
3. **The driver never runs a follow-up.** SIM-028's stage 2 was run by hand through `scripts/followups/sim028-stage2.sh`, which checks the hashes before the run and before the verdict with the lists and functions of `run-all.sh` and logs both checks.
4. **The driver's check before verdict.R is silent when it passes.** `run-all.out` records a mismatch only; its absence, and the fact that every verdict.R ran, are the record of the second check for the stage-1 runs.
5. **Exit statuses not in the logs.** CHB-016's verdict log does not record its exit status (`run-all.out` does: 0). REV-056's verdict log carries no time stamp, and its verdict.R exits 0 for outcomes A, B and C alike and 1 on every failure (FREEZE.md, section 3), so only the printed line tells the outcomes apart.
6. **Printed lines that section 7 does not supersede**: CHB-016's "record this test as the warrant of CHB-016" and SIM-028's "'own simulation' for the 84 paths" (X-1).
7. **Rounding**: SCO-016's log-score flip share at u = .05, set A, is exactly 0.00725; verdict.R prints 0.0072, R's `round()` gives 0.0073. No status changes.
8. **Foreseen outcomes held.** CHB-016's NOTES.md (line 130) expected reading A to end UNRESOLVED (layout-dependent) and reading B MOVE to RB; CHA-044 was foreseen as 1-EITHER and 2-CAP-BLIND; REV-056 as outcome A with no clear trigger at equal stated SDs; SCO-016 as TRIGGERED at u = .10 and .20 (it also triggered at u = .05); SIM-028's control FIT, units 21 and 41 LIMIT, and a stage 2 for the fixed-effect paths at c = .5 (paths 36-40 went to stage 2).

## (h) Run times and order

Order (the order fixed by earlier decision E1, SIM-028 last), from `logs/run-all.out`, `logs/run-all-summary.txt` and `logs/SIM-028-followup-driver.log`. All runs on 10 cores; times are local. "Start" is the driver's stamp before its hash check; "Run to verdict" is the driver's own measure, which starts after that check, so it is a few seconds shorter than the difference of the two stamps.

| # | Test | Start | run.R ended | verdict.R ended | Run to verdict | Projected (FREEZE.md section 8) |
|---|---|---|---|---|---|---|
| 1 | CHB-016 | 2026-12-18 19:54:46 | 20:58:53 | 20:59:27 | 1:04:31 | 1.0-1.3 h (allow 2-2.5) |
| 2 | CHA-044 | 2026-12-18 20:59:27 | 21:58:11 | 21:58:23 | 0:58:47 | about 2.3 h (1.5-2.7) |
| 3 | REV-056 | 2026-12-18 21:58:23 | 2026-12-19 00:06:06 (crosscheck.R 00:06:52) | 00:06:55 | 2:08:23 | about 1.9 h (3.3 loaded) |
| 4 | SIM-012 | 2026-12-19 00:06:56 | 02:11:57 | 02:12:07 | 2:05:02 | about 2.0 h (1.5-3.5) |
| 5 | SCO-016 | 2026-12-19 02:12:08 | 03:42:26 | 03:42:39 | 1:30:22 | about 3.8 h (2.1 at pilot speed) |
| 6 | SIM-028, stage 1 | 2026-12-19 03:42:39 | 05:43:45 | 05:43:56 (exit 2) | 2:01:07 | 3.6 h (4.8 cautious) |
| 7 | SIM-028, stage 2 (by hand) | 2026-12-19 05:52:40 | 07:32:51 | 07:33:06 (exit 0) | 1 h 40 min (run.R, manifest 05:52:57 to 07:32:51) | 0-9.6 h |

The driver ran from 2026-12-18 19:54:46 to 2026-12-19 05:43:56; the last verdict was printed at 07:33:06. Each section gives the run.R time from the run's own manifest (for example CHB-016 63 min 56 s, REV-056 2 h 07 min 12.5 s, SCO-016 5,375.5 s) and the summed compute.

## (i) Rule 5: the TPB sheet

The TPB cells of CHB-016 (cells 1, 9 and 15) and of CHA-044 (the layouts `tpb_commitment`, `tpb_reference` and the group sizes of `tpbsizes`) describe the bundled sheet `inst/extdata/tpb.csv` with md5 712943f1407979d6cf5dc97d5f955787: 494 rows, 131 relation labels, 324 scored rows, the sheet before the label changes. Both tests stop on any other sheet. The rerun on the release sheet, with the frozen scripts and only the sheet's checksum changed, is not made yet. The bundled sheet has since changed. The label changes merged into main on 2026-12-18 (198305a) give a sheet with 115 relation labels and 338 scored rows (PROTOCOL.md, section 9). Further label and value changes were accepted by the maintainer on 2026-12-19 (issues 16 and 21) and are being applied on a branch that is not yet merged into main; more are proposed and undecided (issue 22). The release sheet is therefore not final. The rerun is to be made when the data are final, after the maintainer's ruling on N1 (section (e), X-2). REV-056, SIM-012, SCO-016 and SIM-028 do not use the TPB layout; rule 5 does not apply to them.

## (j) What was not checked

- The rule-5 rerun (not made) and anything about the release sheet.
- The fingerprints of REV-056 and SIM-028 are recorded, not enforced; they were compared with FREEZE.md by hand. FREEZE.md itself states that the six fingerprints were read from each test's pilot output, not recomputed independently; only SCO-016's was recomputed from file md5s, and CHA-044's package stamp from `package_md5.txt`.
- The optional cross-check scripts that are not gates (`crosscheck.R` of CHB-016, SCO-016 and SIM-028, and CHA-044's `checks/crosscheck.R`) were not run, as far as the sections and logs show. SIM-012's cross-check covers pilot programs only; no cross-check of its full run is prescribed.
- run.R, verdict.R and crosscheck.R were not run again for this report. The numbers of the sections rest on each section's recomputation and its checker's independent recomputation. In assembling this report, the md5 of every output file was computed (MANIFEST.md) and agrees with the values the sections report, and the three cell-level figures of the REV-056 resolution were recomputed from `cells.csv`; no other number of the sections was recomputed here.
- The per-cell files under `cells/`, `tables/` and REV-056's `logs/` were hashed but not read.
- An adversarial check of this report (copy before it: `check/REPORT-before-check.md`) compared its outcomes and records with PROTOCOL.md sections 2-12, RULINGS.md and the final verdict logs; traced its numbers, quotations and line references to the logs and sections; recomputed the md5 of 39 output files (every `cells.csv`, `cells-stage2.csv`, CHB-016's `verdict.csv`, CHA-044's `package_md5.txt`, SIM-012's `cell-06.rds`, `run-all.out`, `SIM-028-verdict-2.log`, two per-cell files, and 25 files drawn at random from `manifest/out-sim3-files.tsv`), with no difference; diffed the six sections against their sources (only the edits of `sections/EDITS.md` differ); and compared the copied scripts with their sources (identical, apart from the header comment of the two follow-up scripts).
- The run logs (`<ID>-run.log`, `SIM-028-stage2.log`) were read only as the sections cite them, and searched for personal paths and e-mail addresses (none found).
- The register patch, `tools/decision-register.csv` and the help pages were not checked against the records; no register text was changed.
- Statistical questions the tests leave open by design (misspecified models, fitted programs, other layouts and design points) are listed per test in section (d) and in each section's "What this run does not show".
