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
