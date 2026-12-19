# Decisions that block v0.1.0 (status 2026-12-11)

**Decided 2026-12-10:** all recommendations accepted, except D4, which is American English (`Language: en-US`) instead of British. D9 is tested by an explicit CI job for the minimum version rather than `oldrel`, because `oldrel-1` is R 4.5 and would not test the declared minimum. *Changed 2026-12-11:* the minimum is now R 4.2.0. The R 4.1 job failed on every run while its installer set up, before any package code ran, and two attempts to repair it did not help; the maintainer chose to raise the minimum instead.

- **Done:**
  - D3: the data license is stated in the README, in `data-raw/README.md` and in `?qtpR`.
  - D4: the documentation and messages are converted to American spelling.
  - D5: review mode is included.
  - D6: renames (a)–(e).
  - D7: the legacy functions are kept.
  - D8: the raw files moved to `data-raw/review-level/`.
  - D9: `R (>= 4.2.0)`, with an R 4.2 CI job (first `R (>= 4.1.0)`; changed on 2026-12-11, see above).
  - D12: no logo.
- **#8:** the corrections were checked a second time, independently, against the PDFs. All six groups were accepted on 2026-12-11 and applied (`tools/data-corrections-8.md`).
- **Second round of TPB corrections:** the 417 rows that #8 did not check were re-extracted. All nine groups of changes and the recommendations on the rows without a printed replacement were accepted on 2026-12-11 and applied: 187 values corrected in 104 rows, 25 rows removed, 10 kept with a caveat (`tools/data-corrections-2.md`).
- **Decided 2026-12-11:**
  - D1: the repository stays private until the project is accurate: the checks of the data against the original papers, the maintainer's own use of the package, and the simulation studies that show which criteria make sense.
  - `AUDIT.md` was reread and revised (dated preamble, corrected-data figures, a status table, and a plainer description of the source materials). Before going public, note that earlier versions stay in the git history, which the frozen sim2 tags depend on, and check whether GitHub still shows the commit from before the 2026-12-05 history rewrite.
  - D11: no Zenodo. The maintainer's other packages do not use it; a tagged release and `citation("qtpR")` are enough.
  - D2: DESCRIPTION uses the same personal address as the maintainer's other packages.
- **Decided 2026-12-11, after the second round:**
  - Both review-level tables (`itt_meta.csv`, `ch_meta.csv`) are retired.
  - Two spellings of the descriptive-norm label (`DescriptiveNorm_*`, `DescNorm_*`) are merged, the converted SEs that were checked are marked as checked, and Notani's SE in the intention–behavior example is replaced by a flagged approximation.
  - The release waits for simulation verdicts on the six high-priority defaults that have no warrant yet (`tools/decision-register.md`).
  - The 102 TPB rows that the first round examined are to be re-read in full before the repository goes public. The map of shared primary studies is not required for the package.
  - A precision-based start rule is approved for testing by simulation (`tools/literature-app-2026-12-11.md`) and is aimed at v1.0, if the simulation supports it.
  - The benchmark figure is to be revised for the corrected data and added for v0.1.0 (done the same day).
- **Decided 2026-12-18, after the label audit** (`tools/data-labels-19.md`; all through `data-raw/tpb-corrections-4.csv`):
  - The eighteen merges that both readers support (L1) and the move of one row to the self-efficacy label (L3) are applied.
  - The merge of injunctive norm into subjective norm (L2) was accepted at first and is held back until the subjective-norm labels have been audited, which is the condition the second reader set.
  - The seven rows of Geiger et al. (2019), whose outcome pools intention with behavior, are set apart under labels ending in `_PooledOutcome`. Both readers asked for this. It replaces the decision of 2026-12-11 to keep six of them with a caveat (five were scored as tests).
  - The cases the papers do not settle (L4) stay apart.
- **Decided 2026-12-19, on the re-reading of the ten first-round papers (issue #16, `tools/data-corrections-16.md`) and the subjective-norm label audit (issue #21, `tools/data-labels-21.md`).** Asked "Do you accept D1 and D2 for issue 16 and groups A to D for issue 21, as recommended?", the maintainer answered "Accept as recommended". Applied through `data-raw/tpb-corrections-5.csv` and `data-raw/tpb-corrections-6.csv`:
  - Issue 16, D1: the eleven rows of Schlaegel & Koenig (2013) other than row 336 store the observed mean correlation that the paper prints instead of the one corrected for unreliability.
  - Issue 16, D2: their SE is the printed SE times r / rc (rule (ii) of the page).
  - Issue 16, D3 (row 336, which table) was not part of the question and was not decided: the row keeps its stored values, and its two lines are kept undecided in `data-raw/tpb-corrections-5-deferred.csv`.
  - Issue 21, groups A to D as the page recommends: injunctive norm joins subjective norm (A), as a choice under rule 1 of the issue-19 page, not as a statement of the papers; the three rows of Xiao & Wong (2020) are set apart under labels ending in `_PooledNorm` (B); `PBC_to_SN` joins `SN_to_PBC` for all three rows, with the flag on row 445 recorded (C); names left over from earlier merges are aligned (D). The flags of S3, S7 and S8 are recorded in `data-raw/tpb-label-audit-21.csv`; no label changes for them.
  - Row 337's SE is computed from the .03 that Table 5 prints, as the accepted file proposed; Table 7 prints .02 (question 1 of the issue-16 page). That choice was not put to the maintainer on its own.
  - Not decided and open: row 336 (D3); row 476 (Widman et al., 2025); the Rivis & Sheeran (2003) subset rows; the polarity of row 445 (Topa & Moriano, 2010); on the issue-16 page, the question whether Sheeran (2002) row 360, Manning (2009) rows 141, 144 and 145 and Li et al. (2019) stay as documented exceptions, and the new questions 3, 9, 12 and 19 and the new parts of 11, 13, 14 and 18; everything in issue #22.
  - The full re-reading of the first-round papers asked for on 2026-12-11 was done on 2026-12-18 (`tools/data-corrections-16.md`). Of the values it proposed to change, row 336 is the one left undecided; the questions listed above are open as well.
- **Decided 2026-12-19, on the six default tests of `studies/sim3-defaults/`** (joint report `studies/sim3-defaults/report/REPORT.md`; what was decided and what stays open, per decision of the report: `studies/sim3-defaults/report/DECISIONS.md`). Asked "Do you accept recommendations 1 to 8 from my previous message, so that I implement the six default changes on a new branch and open a pull request?", the maintainer answered "Accept 1 to 8". All eight are accepted and implemented on one branch:
  - 1, tau checks (CHB-016): `tau_sensitivity` and `tau_hindsight` of `qtp_check()` always give a note with their figures and say that no threshold is warranted. The former triggers warned on correct models in .33 (Paule-Mandel) and .17 (leave-one-out) of programs in the TPB layout, and no tested replacement held in every layout. `sens_coverage` and `sens_skill_se` stay in `qtp_check_thresholds()` and have no effect.
  - 2, coverage warning (CHA-044): within a group, "too narrow" is the joint test of the two counts (procedure J of the frozen run); across groups, a finding is a warning only when its Holm-adjusted p, within its forecaster and direction, is below `cov_p` (the cap). `?qtp_check` names the 18 of 92 layouts in which the cap cannot warn in some direction. Cost: in the TPB commitment layout, correct warnings fall from .19 to .04. Not chosen: reporting the adjusted p without the cap. Not tested: programs with a fitted tau.
  - 3, `qtp_compare()` (REV-056): `tau` has no default. A call without it stops and points to `qtp_tau()`; a stated `tau = 0` works as before. The default lost in 841 confirmed comparisons, and both estimated defaults had shortfalls of their own (122 and 486).
  - 4, simulator SEs (SIM-012): the limit is documented in limitation 10 of `?qtp_progress` and in the README, with the rates of the exceeding cell (.085 against .075) and the single tests above .075 in other cells. Issue #12 is to be given priority. No new simulator arguments before v0.1.0.
  - 5, blank commitment SE (SCO-016): in `qtp()`, a blank `delta_se` on a scored row that is neither theory-derived nor copied from the data (`anchor_tau_share` 0) stops with an error that names the rows; a stated 0 is allowed. The rescoring and founder table of `qtp_check()` follow. `qtp_accuracy()` and `qtp_compare()`, which have no anchor information, give `NA` scores for a missing commitment SD of a scored element, one of the two forms that the test protocol's section 8 names for them. Theory-derived commitments keep the former reading.
  - 6, simulated review sheets (SIM-028): `?qtp_simulate_reviews` has a section "Idealized sheets" with the statement, the two limits with their rates and design points (a published value off by .5 or 1 SE makes the tests reject too often; 25% or more of the members missing make the change test reject too rarely), the 21 paths shown fit for use, 44 limits, and 19 paths "not shown fit for use". The register records a warrant only for the 21 paths.
  - 7, ruling across tests: PROTOCOL.md, section 5, governs over the sentence in the protocols of SIM-012, CHB-016 and SIM-028 that records the run "as its warrant". The register cites each run as evidence for its record, not as a warrant for a default; the warrant type of the six rows stays "none".
  - 8, ruling on N1: in the rule-5 rerun on the release sheet, CHB-016's pinned row counts (324 and 322) are updated together with the checksum. The rerun waits until the data are final.
  - Records, NEWS and README: the six rows of `tools/decision-register.md` and `.csv` give the record, the behavior now, the evidence, the scope and what stays untested; NEWS has one section for the six changes.
  - For the maintainer to confirm (choices made where the recommendations left a detail open):
    - CHB-016, what "note" means. Taken: always a note with its figures, so `sens_coverage` and `sens_skill_se` lose their effect. Not taken: a note only when the former triggers fire, and ok otherwise (the smaller code change, but the thresholds would still decide between ok and note).
    - CHB-016, sign rule. The test protocol's replacement sign rule was not implemented: recommendation 1 asks only for the note, recommendation 7 makes the run no warrant, and with an always-note check the rule would decide nothing.
    - Arguments without effect: `sens_coverage` and `sens_skill_se` (in `qtp_check_thresholds()`, passed through `qtp_check(thresholds = )`) keep their values and say in the help that they have no effect. No exported function or argument was removed or renamed.
    - CHA-044, blind layouts: the condition is documented and the 18 layouts are named in `?qtp_check`; `qtp_check()` does not detect at run time that a program is blind (section 8 asks only to name them).
    - CHA-044, family and messages: the Holm family is all tested groups (n >= `cov_min_n`) of one forecaster in one direction, as in run.R; "too wide" still requires "not narrow" by the unadjusted joint test, as in run.R; a capped finding keeps its verdict in `x$coverage` and becomes a note; the messages and the coverage table give the adjusted p.
    - CHA-044: `chk_verdict()` keeps the former rule and the new rule is in `chk_verdict_joint()`, because CHA-044's run.R calls `chk_verdict()` and checks its verdicts.
    - The README check block is printed at width 90 (every width from 90 to 95 gives the same output).
    - ITT vignette: the sentence about the running meta-analysis's 95% intervals stays conditional on a warning, so it now disappears rather than being widened to notes.
    - SCO-016, condition: the frozen condition (scored row, `anchor_type` not "theory_derived", `anchor_tau_share` 0). Not taken: every non-theory commitment, including those copied from the data (the TPB layout), which the run did not simulate; those rows keep the issue line.
    - SCO-016, form: the error, as recommendation 5 says; no dedicated warning.
    - `qtp_accuracy()`: section 8 of SCO-016 names two forms for it, `NA` scores or the replacement kept with a warning. Taken: `NA` scores (every column of that element), for every missing value on a scored element, including theory values (it has no anchor information); this never reads an unstated SD as 0, the reason recommendation 5 gives. Not taken: the warning, which keeps reading it as 0; and the error that a first implementation used, which is not one of the named forms.
    - `qtp_accuracy()`, scope of "missing": only elements with estimate, SE and commitment get `NA` scores; other elements keep their former `pred_sd`. Not taken: `NA` for any missing value, which would change `pred_sd` for rows without a commitment in every `qtp()` fit.
    - `qtp_compare()` follows `qtp_accuracy()`: an NA in `predecessor_se` or `revised_se` on a scored observation gives `NA` for `log_score_gain` and `crps_gain`, and `summary()` leaves it out of those two measures; the other gains are unchanged. Their defaults of 0 are unchanged (no recommendation names them).
    - Scripts under `studies/` that the changes break: `studies/sim1-trajectory-labels/run.R` (it sources `R/checkpoints.R` from the working tree) and `validation.R` call `qtp_compare()` without `tau`; SCO-016's run.R calls `qtp_accuracy()` and `qtp_compare()` with a missing commitment SD and checks that it equals 0, and REV-056's run.R calls `qtp_compare()` without `tau`. The frozen runs of SCO-016 and REV-056 used their pinned package copies and are unaffected; rerunning any of these scripts needs the package as of commit 98c2d27 or earlier. Recommendations 3 and 5 make this unavoidable; the scripts were not changed.
    - Founder table and `score_rows()`: for `qtp()` fits these checks cannot fire, because `qtp()` already stops; they fire only for older or edited fits. Review fits carry no `anchor_tau_share` and keep the former reading (path not tested).
    - REV-056, message and help: step 3 of the section-8 proposal; the help gives the three shortfall counts (122, 486, 329) and the reversal table at the bundled-data SDs, and says that the run warrants no value or method for tau.
    - `tau = .05` in the `?qtp_compare` example, the README and the getting-started vignette: kept, with a sentence that it is assumed for illustration. Alternative: compute it with `qtp_tau()`, which those examples have too few samples for.
    - `tau` of `qtp_compare()` lost only its default; nothing was removed or renamed.
    - Commit trailers: the workflow asked for one co-author line; the session's attribution rule gave another, which the commits use.
    - Register: the warrant type of the six rows stays "none" and the counts are unchanged; the record is written into the warrant field of the CSV (and a "Record" line in the summary page), without a new column. Not taken: changing the warrant type to "own simulation" for new behavior (recommendation 7) or for SIM-028's 21 paths (no combined warrant).
    - SIM-028, the limits: recommendation 6 speaks of "coding-error rates of .05 and .10"; the run's factor is a published-value error of .5 and 1 SE, and the help gives that. "25% or more of the rows removed" is read as members removed from `pooled_in` with correct published values; with an error of .5 SE, 25% removed was fit for use (paths 23, 28, 33).
    - SIM-028, where: the statement and the counts are in `?qtp_simulate_reviews`; the two limits are also in limitation 10 of `?qtp_progress`, which the test protocol names. Two further liberal limits (a fixed-effect review with no members and a blank `k`; a Hartung-Knapp result entered as "other" at design point B) are named in `?qtp_simulate_reviews` only; the Data table of `?qtp_reviews` and the issue texts are unchanged.
    - SIM-028, "not shown fit for use": used for all 19 unresolved paths, as recommendation 6 says, although PROTOCOL.md, section 5, names this wording only for the 11 that are a LIMIT near the edge.
    - SIM-012: the reading rule from the base-SE strata (option B) was not added; the README text is a paragraph after the table of rival explanations, not a new row, and a short note under "Status and validation" says that the validation rates come from idealized sheets. The procedure vignette's paragraph on the tests of progress is unchanged.
    - Path 22 of SIM-028 stays U, as the report records it (X-3 is not decided).
- **Decided 2026-12-19, on the merges and on issue #22 (`tools/data-design-22.md`).** Asked "Do you accept items 1 to 5: merging pull requests 25, 23 and 24 into main, adding the seven rows of groups C, D and E to the TPB sheet, and adding the issue 22 flags and caveats?", the maintainer answered "Accept 1 to 5". Items 1 to 3 were the merges of pull requests 25, 23 and 24. Item 4 was put as "issue 22, earlier estimates: add the seven rows of groups C, D and E (pooled correlations printed with an SE in Albarracin et al. (2001) and Bamberg & Moser (2007), which predate the present benchmarks; under the sheet's existing rule, the earliest row with an SE is the benchmark)". Item 5 was put as "issue 22 flags and caveats only (no score changes): record the 93 moderator-level rows in a column and correct the README's "99" to 93; flag the Tang & Li rows, the 18 benchmarks with a small SE, and the four Topa & Moriano rows; state in the README and help that 13 of 33 scored labels have a benchmark from a single domain."
  - Item 4 is applied through `data-raw/tpb-additions-22.csv` with the new `add` step of `tools/apply-tpb-corrections.R`: the seven rows are appended as rows 495 to 501 and become the benchmarks of their relations, and 44 existing rows are re-anchored on them. The caveats that the page's recommendation names (one behavior domain for each new benchmark; fixed-effect intervals for group C) are recorded in the file's `reason` column. The other 33 lines of the additions draft (groups F to J) stay in `data-raw/tpb-additions-22-draft.csv` with empty decisions.
  - Item 5 is not part of the change that applies item 4; this entry does not record how it is applied.
  - Not decided and open: corrections groups A and B of `data-raw/tpb-corrections-7-draft.csv` (the Rivis & Sheeran (2003) rows); additions groups F, G, H, I and J of `data-raw/tpb-additions-22-draft.csv`; whether moderator levels may count as tests; a rule about behavior domains; row 336; row 476; the polarity of row 445.
- **Waiting on the maintainer:**
  - D1: merge PR #1.
  - D10: the coverage gate is added with the workflows, once the repository is public.

The package works. R CMD check --as-cran gives 0 errors and 0 warnings, and the preregistered validation simulation passes every decision rule. Most of what is left for v0.1.0 needs the maintainer to decide; the code then takes about a session. Each item gives a recommendation. Reply with the item's number and "yes", or with a change.

| # | Decision | Recommendation | Blocks v0.1.0? |
|---|---|---|---|
| D1 | Make `JUhalt/qtpR` public | Yes, when PR #1 is merged. First reread `AUDIT.md`, which mentions submitted drafts and a review (no names). R-universe, GitHub Pages, free CI, and the links in DESCRIPTION and CITATION all need a public repository. | Yes |
| D2 | Maintainer email | Use the address CRAN already has for your other packages. It avoids a new-maintainer confirmation and survives a job change. | Only for CRAN |
| D3 | License | Keep GPL-3 for the code. State CC BY 4.0 for the bundled effect-size extractions. | No |
| D4 | Documentation language | Set `Language: en-GB`. The text is consistently British: favour, behaviour, programme, labelled, artefact. The spell check found no real typos. | No |
| D5 | Scope | Include the review mode (`qtp_reviews()`, `qtp_progress()`): the supplementary simulation validated it (R0–R5 pass). Document that the conditional gain test on review pairs over-rejects under a stable effect (.19 at a nominal .05), so `p_stable_crps` is the test to use. | Yes |
| D6 | API names. Renames are free before the first release and need a deprecation cycle after it. | (a) `qtp_score()` → `qtp_hq()`, which makes the legacy status visible. (b) Drop `qtp_calibration()`, which returns errors, not calibration, and duplicates `qtp_score()` columns. (c) `qtp_checkpoint()` → `qtp_overlap()`, since "checkpoint" now means a review. (d) `qtp(framework = )` → `evidence = c("both", "signed", "bayes")`. (e) `qtp(founder = )` → `commitment =`, to match `qtp_reviews(commitment = )`. | Yes |
| D7 | Legacy HQ/TQ functions | Keep them exported, labeled superseded, in their own reference section (already set up in `_pkgdown.yml`). | No |
| D8 | Bundled data | Keep TPB and the new ITT study-level example. Move `ch_meta.csv` and `itt_meta.csv` (raw layout, undocumented, known CI problems) to `data-raw/`. | Yes |
| D9 | Minimum R version | `R (>= 4.1.0)`, which ggplot2 needs, tested by an `oldrel` CI job. | No |
| D10 | Coverage target | Report coverage at 0.1.0 and fail CI below 85%. Aim for full line coverage at 1.0. | No |
| D11 | Zenodo DOI | Turn on the GitHub–Zenodo integration before the v0.1.0 release, so each release can be cited by DOI. | No |
| D12 | Logo | Skip for 0.1.0. | No |

## Data corrections (issue #8)

*Decided 2026-12-11: all six groups accepted and applied; see `tools/data-corrections-8.md`.*

One decision covers all of them: approve that the corrections are prepared on a branch. Each changed row would show the old value, the new value, the source and the page. You then approve or reject each row. The original values stay reproducible (`tests/testthat/fixtures/tpb-original.csv`). The items:

- **McEachan et al. (2011):** in all six behavior domains, the rows repeat across relations (Att_to_Beh = SN_to_Int, PBC_to_Beh = Att_to_Int; 44 rows). Re-extract them from the paper's tables.
- **27 estimates lie outside their own CI.** Check each against its source, then correct either the CI or the estimate.
- **TopaMoriano2010:** negative PBC correlations with an SE of .005. Check the source for reverse coding and for the right SE.
- **Kim & Hunter (1993):** the founders are disattenuated correlations, while the later rows are observed ones. Either flag them in a column, or replace them with the observed values where the paper reports those.
- **Trafimow et al. (2002):** the implied N is 7.4. The SEs from Sandberg & Conner are implausible. Check both against the sources.
- **`itt_meta.csv`:** a CI column shift in 7 of 15 rows, plus Riek CIs that Riek does not print. Moving the file out (D8) settles both.

Correcting TPB rows changes the README's headline numbers. The README, the figures and the regression snapshot are regenerated in the same change.

## After the decisions

1. Apply D4, D6, D8 and D9, plus the approved data corrections. Rerun the tests, the check and the README figures.
2. The maintainer merges PR #1 into `main` and makes the repository public (D1).
3. Add the pkgdown and test-coverage workflows. They need the public repository.
4. Bump to 0.1.0, finish NEWS, tag the release, and register the package with R-universe (a `packages.json` in the maintainer's `JUhalt.r-universe.dev` repository).
