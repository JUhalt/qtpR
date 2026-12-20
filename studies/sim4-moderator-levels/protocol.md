# sim4-moderator-levels. Are moderator levels valid tests? Protocol

Written 2026-12-19, before any run at a size that shows how the compared procedures perform. Three reviewers then examined the first version (validity, decision rule, code and reproducibility), and it was revised the same day, still before any such run. Section 17 lists each change and says whether it makes keeping the default harder, easier or neither. Two smoke tests were run, only to show that the code runs and to time it (section 13). They printed only run times, object shapes and structural assertions.

Later the same day, after the freeze of commit 368cbb1 and before the full run, the session lead made seven rulings under the maintainer's go-ahead (R1 to R7, section 18). No simulated performance number of any compared procedure had been printed or read; the real sheet's own figures for L and A (P16) were known, and R1 cites them. The rulings make the default easier to keep than the first frozen draft. Section 18 gives the reason for each and says why rule 3 does not apply; `verdict.R` prints the record of the first frozen draft (the "strict first draft") beside the record, so that a reader sees both. A third smoke test, run after the rulings, again printed shapes only (section 13).

This protocol answers one question of the decision page `tools/data-open-decisions.md`: entry 22-1, with the detail in item 1 of `tools/data-design-22.md`. It follows the form of `studies/sim3-defaults/` (joint protocol, rulings, freeze record, one folder per test with `protocol.md`, `run.R`, `verdict.R`, `crosscheck.R`) and uses its records W, C and U (section 8).

Files in this folder:

- `protocol.md`: this file. Sections are cited as P1, P2, and so on.
- `run.R`: the simulation. It is resumable and writes to the output root given as an argument.
- `crosscheck.R`: an independent recomputation of the key measures (gate G5).
- `verdict.R`: applies the decision rule of P8 mechanically and prints the record.
- `spread-interval.R`: computes from the sheet's printed levels the pooled common level spread and its Q-profile interval, which decide which uniform spreads decide (P5, ruling R2). It reads no simulation output.
- `README.md`: how to run, in order.
- `FREEZE.md`: the freeze record: hashes, commands, and what may not change.
- `pins.txt`: the md5 sums that `run.R` (full mode) and `verdict.R` check before they run.

## 1. The question and the default

**Terms.**

- A **row** of the bundled sheet `inst/extdata/tpb.csv` (md5 5862b108056e5f70d1bdf864b62d001f, 501 rows) is one printed estimate: a correlation for one relation label (for example `Int_to_Beh`) from one source, with its year and its standard error (SE).
- The **benchmark** of a label is its earliest row with an SE. Its estimate is the **commitment** (column `delta`) that every later row of the label is scored against, and its SE is `delta_se`.
- A row is **scored** when `qtp(sheet, commitment = "provided")` includes it as a test (holdout `"source"`: another source, not published before the benchmark) and it has an SE. The real sheet has 345 scored rows in 35 labels, from 49 sources.
- A **moderator level** is an estimate that a review prints for one level of a moderator (a behavior type, a time interval, a sub-block), not the review's **overall estimate** over its main set of studies. The sheet marks 93 rows in column `moderator_level`; `data-raw/tpb-moderator-levels.csv` lists them. McEachan et al. (2011) has 50 levels in 9 labels, Somoray et al. (2024) 27 in 7 labels, Li et al. (2019) 4 in 2 labels, and Ouellette & Wood (1998) 12 without an SE. 81 levels are scored today; none is a benchmark.
- A **program** is one simulated sheet, scored as the package scores the real one.
- The **reference forecaster** is the package's cumulative random-effects mean of a label's earlier rows (`reference = "cumulative"`); CRPS skill compares the commitment with it.

**The question** (entry 22-1). Does scoring moderator levels as tests keep the package's accuracy measures and their stated uncertainty valid, compared with scoring only overall estimates, across conditions that cover the sheet's actual layout? The measures are the coverage of the 95% predictive interval, the mean CRPS skill (continuous ranked probability score of the reference forecaster minus that of the commitment; positive means the commitment forecast better) with its SE clustered by source, and the checks of `qtp_check()` that bear on them.

**The default** is the present behavior: moderator levels are scored as tests of their label's benchmark. On the real sheet, setting all 93 levels apart (option c2) would take the scored rows from 345 to 264, CRPS skill from -.0231 (SE .0032) to -.0207 (.0024), coverage from .959 to .962 and signed TQ from 23.08 to 17.36 (entry 22-1). Item 1 of data-design-22 records the warrant for counting levels or not as **none**.

**Scope.** Only entry 22-1 and the options it bears on: (c2) set all levels apart; (d1) put the overall estimate in place of the levels where one is printed (Somoray; Ouellette's has no SE) and keep the McEachan and Li levels; (d2) as d1, with the McEachan levels set apart. The questions of entries 22-3 (benchmark SEs that look too small) and 22-7 (benchmarks from one behavior domain) are not part of this test (P14 says whether a later study could reuse the design for them).

## 2. The five rules

The maintainer accepted these rules for the earlier default tests (studies/sim3-defaults/PROTOCOL.md, section 2). Rules 1 to 4 apply here as they stand. They are quoted verbatim:

1. "Where the register's wording settles a point, it binds."
2. "An amendment that makes it harder to keep a default stands."
3. "An amendment that makes it easier to keep a default, made after trial numbers were visible, does not decide alone. Both readings are reported, and the default gets a warrant only if both agree."
4. "A comparison that the simulation cannot resolve is never recorded as a warrant."
5. "The two tests that use the TPB layout describe the sheet before the label changes. They are rerun once on the release sheet when the data are final, with the frozen scripts and only the sheet's checksum changed."

How they apply here:

- **Rule 1.** The register and the decision page have no wording on whether levels count as tests, so rule 1 settles nothing here. Where the package's own documentation states a level or a convention (the bound `cov_p` of the coverage checks, the SE "conditional on the commitments" of `?qtp`), the design uses it.
- **Rule 2.** Every design value without a warrant is set on the side that makes it harder to keep the default, except where a ruling of P18 sets it otherwise and gives its reason. P15 says which for each.
- **Rule 3.** No trial numbers of the compared procedures were visible when this protocol was written or revised (P16). Rule 3 is read here as follows. An amendment that makes it easier to keep the default, made after any number of the full run is visible, can never change a C into U or W, nor a U into W. The record of the frozen rule stands, and the other reading is printed beside it. Before the full run starts, the maintainer may still rule on any point of this protocol; such a ruling makes a new freeze (new `pins.txt`, new `FREEZE.md`), and P17 lists the points on which a ruling would make keeping the default easier. Such rulings were made (R1 to R7, P18). They were made before the full run and before any simulated performance number of a compared procedure was printed or read (the real sheet's own figures for L and A, P16, were known, and R1 cites them), so they are not amendments "made after trial numbers were visible", and rule 3 does not apply to them. They do make keeping the default easier than the first frozen draft; the record of that draft is therefore printed beside the record (P8), so that a reader sees both.
- **Rule 4.** Built into the decision rule (P8, ruling R6). A tier-1 measure of L that is unresolved gives U. A screen does not have to be resolved for W, but the W text states its scope and lists every screen of L that is UNRESOLVED, or FAILs without an attributable failure, under the words "no warrant for this measure". So no comparison that the run cannot resolve is recorded as a warrant. The paired check comparisons K2 and K3 are reported only (ruling R4).
- **Rule 5.** Rule 5 names the two sim3 tests. This test also uses the TPB layout, so the same course is taken: the record describes the sheet with md5 5862b108056e5f70d1bdf864b62d001f only, and does not carry to any other sheet. The test is rerun once on the release sheet when the data are final, with the frozen scripts. Following the sim3 ruling on N1 (studies/sim3-defaults/report/DECISIONS.md, recommendation 8, option b), the rerun changes only the block "sheet constants" at the top of `run.R`: the sheet's md5, the levels file's md5, the number of levels, the scored counts of gate G7 and the real-sheet figures of gate G1. These values are read off the release sheet by `run.R --mode=constants`, which is frozen now. A release sheet that sets every level apart makes the rerun moot. Until the rerun, entry 22-1 has no record for the release sheet.

## 3. What "valid" means: the estimands

Every estimand is an expectation over programs within one cell (P5), for one procedure (P6).

- **E1. Coverage.** The expected share of rows that lie inside their 95% predictive interval (delta plus or minus 1.96 predictive SDs). It is taken for these classes of rows: all scored rows (the headline figure); the scored rows of each of the 9 labels that hold levels, one label at a time; level rows, pooled and per label; the overall rows that procedure O puts in place of the levels, pooled and per label; the other scored rows of the 9 labels, which levels can affect only through the label's tau and the reference forecaster; and, for the reference forecaster, all rows with skill. A forecast that is calibrated in the package's own model has coverage .95. **Valid** means inside Bradley's band [.925, .975].
- **E2. Two skill targets.** The package states that its skill SEs are "conditional on the commitments" (`?qtp`). Both targets are therefore conditional on one draw of the benchmarks (one block, P4.5):
  - theta_O, the expected mean CRPS skill of procedure O, which scores each review's overall estimate and no level. It is what the package would report if every review printed only its overall estimate.
  - theta_sh, the expected mean CRPS skill of the **shadow** of L: the same 345 rows, the same benchmarks, with each level row drawn instead as an independent review of its own (P4.6). It holds the set of scored rows fixed, so a miss against it comes from what levels share (their review's value, their spread and their shared studies), not from a change in which rows are averaged.
- **E3. Honesty of the stated uncertainty.** The nominal 95% interval for mean skill, S plus or minus 1.96 SE (SE clustered by source, as `summary()` and `qtp_aggregate()` print it, with no degrees of freedom), is read three ways:
  - (M5, overall-only reading) the rate at which the interval of L misses theta_O. This joins bias and SE in one number: does scoring levels report the overall-only skill within its stated uncertainty? Because L averages other rows than O, this reading can fail even when every level is a valid test. It is reported only (ruling R1, P18).
  - (M5s, shadow reading) the rate at which the interval of L misses theta_sh.
  - (M6, own reading) the rate at which it misses the procedure's own conditional expectation. This tests the clustered SE alone, under the reading in which every printed row is a test.
  **Valid** means a miss rate inside [.025, .075]. None of the three readings has a warrant as the right estimand for test eligibility (item 1: "Warrant: none"). The first frozen draft let all three decide. M5s and M6 decide; M5 is reported only (ruling R1): L and O average different rows, so their expected skills differ even when every level is an exact test (spread 0, overlap 0). A miss of M5 says that the two procedures report different quantities, not that L's coverage or stated uncertainty is wrong. M5s (same rows) and M6 carry that question.
- **E4. The coverage checks of `qtp_check()`.** The probability that a program gets a warning (severity "warning" or "serious") from `coverage_narrow`, `coverage_wide`, `ref_coverage_narrow` or `ref_coverage_wide`. Each family (one forecaster, one direction) is Holm-capped at `cov_p` = .025 (`?qtp_check`). It is a screen of L (P8) in the cells where levels do not differ (spread 0). For O there, the package's model holds apart from estimating tau, so a warning is false. For L it need not be: the levels of one review share their review's value, so a warning under L may be a correct detection. Both are judged against .025. A K1 failure of L counts against the default only in a cell where L's M1 is not FAIL (ruling R5): where L's coverage really fails, a warning about it is a correct warning.
- **E5. The tau checks** (K2). In the same cells, the probability that `tau_dl_outside_ci`, `tau_estimator_ratio` or `tau_influential_row` warns in a label that holds levels, compared between L and O on the same programs.
- **E6. The tail and scale checks** (K3). In the same cells, the probability that `tails` warns for the commitments or for the reference forecaster, or that `scale_bounds` warns, compared between L and O on the same programs.

For E5 and E6 no error rate is stated in the package or recorded in the repository. The paired difference L - O is printed with its Monte Carlo SE and never decides (ruling R4). The tau checks are notes by decision, and a check that cannot run on the 2 or 3 rows a label has under O can run on the rows it has under L, so a rise is expected by construction.

## 4. Data-generating process

### 4.1 Skeleton

The sheet itself, read at run time and pinned by md5. Every row keeps its source, label, year, SE, benchmark, anchor columns and `moderator_level` mark. Only the estimates are simulated, for the 380 rows with an SE in the 35 labels that have scored rows. Rows of other labels and rows without an SE keep their printed values; they are never scored and do not enter the tau or the reference forecast of a scored label. `run.R` checks at start that each of the 35 labels has exactly one benchmark row, that no level row is a benchmark, and that every scored row's commitment equals its benchmark's estimate and SE with `anchor_tau_share` 1. `crosscheck.R` checks that this benchmark is the label's earliest row with an SE.

### 4.2 Truth per label, and ordinary rows

For each of the 35 labels r, the truth is taken from the label's **ordinary rows** (rows with an SE that are not levels): tau_r is their Paule-Mandel (PM) estimate of the between-review SD and mu_r their random-effects mean at tau_r. Each label has at least two ordinary rows. The values are written to `truth.csv`; for example Int_to_Beh tau .0599 (k 32), PBC_to_Beh .1447 (20), Att_to_Beh .0933 (16), SN_to_Beh .0735 (17), Att_to_Int .1055 (35), SN_to_Int .0796 (35), PBC_to_Int .1472 (33), PastBeh_to_Beh 0 (2), PastBeh_to_Int .0362 (2). mu_r does not affect any score (every score is a difference).

A review's true value for label r is theta = mu_r + tau_r b, with b standard normal. An ordinary row's estimate is y = theta + se e, with e standard normal and se the sheet's SE.

**Dependence across labels (factor D).** Under D = "independent", every ordinary row and every level group has its own b. Under D = "complete", one b per source is shared by all its rows in all labels (with the conditioning of P4.5 for sources that supply a benchmark).

### 4.3 Level reviews

McEachan (9 labels), Somoray (7) and Li (2) form 18 level groups, one per (review, label), with 2 to 6 levels each. Ouellette & Wood's levels have no SE and stay inert. In group g with review value theta_g (drawn as in 4.2), level l has estimate

y_l = theta_g + gamma_l + e_l,

where

- **Level deviation.** g_l = sigma_g (sqrt(rho_X) G + sqrt(1 - rho_X) H_l), with G and H standard normal. G is indexed by the review and the level's name in `data-raw/tpb-moderator-levels.csv`, so under D = "complete" (rho_X = 1) one behavior type shifts every label of the review; under D = "independent" rho_X = 0. The deviations are centered with the inverse-variance weights w_l = se_l^-2 / sum(se^-2): gamma_l = g_l - sum(w g). The review's overall value is then exactly theta_g. sigma_g is the **level spread** (factor of P5).
- **Shared studies.** e_l = se_l (sqrt(omega) C + sqrt(1 - omega) U_l), with C and U standard normal. Two levels of one group then have sampling-error correlation omega, the **overlap**: the share of a level's studies that count in every level of its review. omega is the factor of P5 for Somoray. It is 0 in every cell for Li, whose two categories share no articles (item 1), and for McEachan, whose levels are behaviour types that split the studies into separate sets (ruling R3; P5).

### 4.4 The overall estimate of a level review

y_O = sum_l w_l y_l = theta_g + sum_l w_l e_l, with SE_O = sqrt(w' Sigma w), where Sigma has se_l^2 on the diagonal and omega se_l se_m off it. It has the source, year, label and benchmark of the group's levels. More overlap gives a larger SE_O, because shared studies add no information. Procedure O therefore meets the package's model exactly, apart from estimating tau.

### 4.5 Blocks: conditioning on the commitments

A cell has 200 **blocks** of 100 programs. The block (outer) draw fixes the benchmark estimates: the b and the sampling error of every benchmark row (under D = "complete", the b of every benchmark source, which then fixes its benchmark rows). The program (inner) draw makes everything else. Within a block the programs are independent given the commitments, which is the conditioning that `?qtp` states for the skill SE. The targets of a program are estimated by the mean of the target procedure's skill over the other 99 programs of its block (P7).

Under D = "complete", 14 sources supply a benchmark, and some of them also supply scored rows in other labels. Their review effect for those other rows is not fixed by the block. In each program it is drawn from its distribution given the source's benchmark estimates: with prior b ~ N(0, 1) and each benchmark row r of the source giving (y_r - mu_r) = tau_r b + se_r e_r, the posterior has precision P = 1 + sum tau_r^2 / se_r^2 and mean sum tau_r (y_r - mu_r) / se_r^2 / P. So the block conditions on the commitments and on nothing else. (The first version fixed the source's b itself, which conditioned on part of the tests; a reviewer found this.)

### 4.6 Control cell K, and the shadow of L

In **cell K**, each level row is drawn as an ordinary row of its own: its own b, its own independent error, no level deviation, no overlap. The levels keep their places, sources, years and SEs. There is no overall estimate in this cell.

In every level cell, each program also draws the **shadow** values of the 81 level rows in the same way (own b, own error; separate draws appended after all others). Procedure Lsh is L scored with these shadow values in place of the level rows, on the same benchmarks and the same ordinary rows. Its mean skill per block gives the target theta_sh of M5s.

### 4.7 Random numbers

Every draw uses `set.seed(base + cell x 10^6 + block x 1000 + i)` (Mersenne-Twister, inversion), with i = 0 for the block draw and i = 1 to 100 for the programs. Base 220000000 for the full run; 260000000 only for the one reseed that P10 allows; 990000000 for the smoke test, a stream the full run never uses. Every draw is made in the same order in every cell, whether a cell uses it or not. Consecutive seeds under Mersenne-Twister are common practice, and R scrambles the seed; separate L'Ecuyer streams would be easier to defend, but no overlap has been seen and the scheme was kept (a reviewer's note). The seed ranges of the full run (about 220.0 to 251.2 million), the reseed (260.0 to 291.2 million) and the smoke test (990 million and up) do not overlap.

## 5. Cells

**Level cells (30)**: the full cross of three factors, on the sheet's own layout (the number of levels per review and label, and which reviews print levels, are fixed by the sheet).

1. **Level spread sigma_g** (in correlation units): 0, .04, .08, .16, and "sheet". In "sheet", each group takes the spread that makes the expected Cochran Q of its printed levels, under the centered and correlated model of P4.3 at the group's overlap, equal to the Q that the sheet shows. At overlap 0 this is the DerSimonian-Laird (DL) tau of the printed levels. At higher overlap the same observed scatter implies a larger spread, because correlated errors scatter less. McEachan and Li always take their overlap-0 value, because their overlap is 0 in every cell (factor 2). `run.R` recomputes the values from the sheet, stops if those at overlap 0 differ from this table by more than .00005, and stops if a group with a fixed overlap has another value at overlap .5 or .9:

   | Group | overlap 0 | .5 | .9 |
   |---|---|---|---|
   | McEachan Att_to_Beh | .0202 | .0202 | .0202 |
   | McEachan Att_to_Int | 0 | 0 | 0 |
   | McEachan Int_to_Beh | .0442 | .0442 | .0442 |
   | McEachan PastBeh_to_Beh | .1132 | .1132 | .1132 |
   | McEachan PastBeh_to_Int | .1591 | .1591 | .1591 |
   | McEachan PBC_to_Beh | .0491 | .0491 | .0491 |
   | McEachan PBC_to_Int | 0 | 0 | 0 |
   | McEachan SN_to_Beh | .0222 | .0222 | .0222 |
   | McEachan SN_to_Int | .0373 | .0373 | .0373 |
   | Somoray Att_to_Beh | .0727 | .0908 | .1030 |
   | Somoray Att_to_Int | .0490 | .0605 | .0683 |
   | Somoray Int_to_Beh | 0 | 0 | .0302 |
   | Somoray PBC_to_Beh | .0368 | .0651 | .0809 |
   | Somoray PBC_to_Int | 0 | .0299 | .0513 |
   | Somoray SN_to_Beh | .0995 | .1093 | .1165 |
   | Somoray SN_to_Int | 0 | 0 | .0328 |
   | Li Int_to_Beh | .0995 | .0995 | .0995 |
   | Li PBC_to_Beh | .0584 | .0584 | .0584 |

   (The McEachan values at overlap .5 and .9 of the first frozen draft were larger, from .0152 to .1615; they are no longer used.)

   **Which spreads decide (ruling R2).** The question is about this sheet. A uniform spread decides only if it is 0 or lies inside the 95% Q-profile interval of a pooled common spread of the sheet's printed levels. "Sheet" cells always decide: they give every group the spread its own printed levels show (up to .1591). Spread 0 is the condition in which levels are exact tests, and the check arm runs there. The interval is a fact about the real sheet, not an outcome of the simulation. `spread-interval.R` computes it from the 81 printed levels with an SE in the 18 groups. The model is y = mu_g + u + e, with a free mean mu_g per group, u normal with SD s common to all groups, and e normal with the row's SE. The generalized Q, the sum over all levels of (y - mu_g(s))^2 / (se^2 + s^2) with mu_g(s) the inverse-variance mean of the group at s, has a chi-square distribution with 81 - 18 = 63 degrees of freedom. The Paule-Mandel (PM) estimate solves Q = 63; the Q-profile interval (Viechtbauer, 2007) solves Q = the .975 and .025 quantiles of chi-square(63). Shared studies are ignored (overlap 0), as in the DL values above. Result: Q(0) = 177.3; PM s = .0490; interval .0354 to .0670 (the decision-first designer had found .049 and .036 to .067). By the stated rule, .04 lies inside the interval and decides; .08 and .16 lie above it and do not decide. The cells with spread .08 and .16 are run and classified exactly as the deciding cells and printed as a sensitivity map; with the record, `verdict.R` prints the record that the rule would give with the .08 cells added and with the .08 and .16 cells added (P8).
2. **Overlap omega** of Somoray: 0, .5, .9. McEachan's overlap is 0 in every cell, as Li's is (ruling R3). All 50 McEachan level rows are behaviour types (`data-raw/tpb-moderator-levels.csv`, column `moderator`: "behaviour type"), and behaviour types split the studies into separate sets. The repository records the extent of sharing in item 1 of `tools/data-design-22.md` (McEachan et al., 2011): "The levels cover 207 of 237 tests and five papers count under two types (p. 8)". The first frozen draft applied .5 and .9 to McEachan as the harder choice; R3 sets it at 0. In cells that differ only in overlap, the McEachan and Li groups are therefore drawn the same way; the factor acts on Somoray's 7 groups only.
3. **Cross-label dependence D**: "independent" or "complete".

Cell numbers: spread varies fastest, then omega, then D (cells 1-15 independent, 16-30 complete). **Deciding level cells** (18): those with spread 0, .04 or "sheet": cells 1, 2, 5, 6, 7, 10, 11, 12, 15, 16, 17, 20, 21, 22, 25, 26, 27, 30. **Sensitivity cells** (12, never deciding): those with spread .08 or .16: cells 3, 4, 8, 9, 13, 14, 18, 19, 23, 24, 28, 29. **Check cells** (6): the cells with spread 0 (cells 1, 6, 11, 16, 21, 26), where the `qtp_check()` arm also runs. **Control C0** is cell 1 (spread 0, omega 0, independent); it also decides.

**Cell K** (cell 31): P4.6. It decides, with procedure A as the comparator of L (P8). A failure of L there, where A passes, is the cost of the layout itself (many rows from one source inside tau and the reference pools) and counts against the default. A failure of A there is a control failure (P10).

**Left out, with the reason.** The designers proposed bracket cells (more levels per review, more level reviews, McEachan alone), detection cells, and cells at an upper warranted spread per group. They describe sheets other than this one or values that the sensitivity cells already exceed for all but a few groups; they were dropped to keep the run inside its time (P13). The PIT checks with a simulated null (`B` > 0) are not run.

## 6. Procedures compared

All procedures are built from the same simulated values in each program (paired) and scored by the same code, at the package defaults (holdout "source", tau "relation", reference "cumulative").

| Code | Procedure | Scored rows | Role |
|---|---|---|---|
| L | The default: the sheet as laid out; levels scored against their label's benchmark and part of its tau and reference forecast | 345 | decides |
| O | Overall only: each level group replaced by its overall estimate (18 rows: McEachan 9, Somoray 7, Li 2); Ouellette's levels left out (inert) | 282 | comparator in the level cells; control C0 |
| A | Option c2: all 93 levels set apart (dropped; the same scores as one label per row with no commitment, item 1) | 264 | comparator in cell K; reported in the level cells |
| B | Levels and overall estimates both scored | 363 | reported |
| d1 | Option d1: Somoray's levels replaced by its overall estimates; McEachan and Li levels kept | 325 | reported |
| d2 | Option d2: as d1, McEachan levels set apart | 275 | reported |
| Lsh | The shadow of L (P4.6) | 345 | target of M5s; its own measures reported |
| oracle | O scored with the true tau of every label | 282 | generator gate G4 (in K: L with the true tau, 345) |

In cell K only L, A and the oracle L are scored. In this process the overall estimates of McEachan and Li are constructed; neither review prints one that the sheet could hold (item 1). O, d1 and d2 are therefore idealized (P14).

## 7. Measures and how they are computed

**Scoring path.** Every program and procedure is scored by a fast path made of the package's own internal functions, composed exactly as `qtp()` composes them (`evidence_rows()`, `resolve_tau("relation")`, `qtp_accuracy()`, `reference_forecast()`, `cluster_se()`), on templates whose inclusion flags and `anchor_tau_share` come from `qtp()` on each procedure's sheet. Gate G2 checks it against `qtp()` and `qtp_aggregate()`.

**Check arm.** In the 6 check cells, the first 10 programs of every block (2,000 per cell) are also fitted with `qtp()` for L and O and checked with `qtp_check(fit, checks = c("calibration", "heterogeneity", "dependence"), B = 0)`, the package as users run it, at its default thresholds. For each program the run records whether each of these checks warns: the four coverage checks (K1); `tails` for the commitments and for the reference forecaster, and `scale_bounds` (K3); `tau_dl_outside_ci`, `tau_estimator_ratio` and `tau_influential_row` anywhere and in one of the 9 level labels (K2 uses the latter); `tau_k_small`, `icc_z` and `cluster_df` (reported); and whether `few_clusters_relation`, `icc_skill`, `pit_commitment` or `pit_reference` give a note or worse (reported; with `B` = 0 they never warn). A dependence warning under L is a true detection (levels of one review are dependent), so the dependence checks are reported only.

**Per program and procedure** (`units/`): scored count; coverage of all scored rows, of level rows, of overall rows, of the other rows of the 9 level labels, of the rows of the other 26 labels, of all scored rows of each level label, and of the level or overall rows of each level label; the reference forecaster's coverage of all rows with skill and of the other rows of the 9 level labels; mean z and mean z^2; mean CRPS skill S and its clustered SE; mean log-score skill and its SE (reported); the number of scored sources; the fitted tau of the 9 level labels.

**Failed programs.** The fast path, the `qtp()` fits of gate G2 and of the check arm, and `qtp_check()` run in separate error handlers, so a failure of one keeps the others' values. A failed program keeps its block, number and procedure in the output, with its values missing.

**Per cell** (`verdict.R`), with m the Monte Carlo SE: the SD of the 200 block means divided by sqrt(200), for every estimate. This respects the dependence of programs within a block.

- **M1** coverage of all scored rows (L, O; L, A in K).
- **M2[label]** coverage of all scored rows of one level label, for each of the 9 (L, O; L, A in K).
- **M3** coverage of level rows (L), pooled and **M3[label]** per label; **M3'** coverage of the overall rows (O), pooled and **M3'[label]** per label.
- **M4** coverage of the other rows of the level labels (L, O; L, A in K).
- **M5**, overall-only reading (L, A, B, d1, d2; all reported, ruling R1): |S_i - T_O(-i)| > 1.96 sqrt(SE_i^2 + v_O(-i) / (R - 1)), with T_O(-i) and v_O(-i) the mean and variance of O's skill over the other programs of the block. O's own analogue is its M6.
- **M5s**, shadow reading (L): the same with Lsh's skill in place of O's.
- **M6**, own reading: program i of block b misses when |S_i - T_(-i)| > 1.96 SE_i sqrt(R / (R - 1)), with T_(-i) the mean of the procedure's S over the other R - 1 programs of the block. The factor sqrt(R / (R - 1)) accounts for the Monte Carlo error of T_(-i), so a correct SE gives a miss rate of .05.
- **M7** the reference forecaster's coverage of all rows with skill (L, O; L, A in K).
- **K1** (check cells, L and O): the share of programs with a warning, for each of the four coverage checks. A screen for L (P8).
- **K2** (check cells): the share of programs with a warning in a level label, for each of the three tau checks; paired difference L - O with its Monte Carlo SE. Reported only (ruling R4).
- **K3** (check cells): the share of programs with a `tails` warning (commitments; reference forecaster) or a `scale_bounds` warning; paired difference L - O with its Monte Carlo SE. Reported only (ruling R4).
- **Reported only**: the same measures for A, B, d1, d2 and Lsh; M5 and M6 with the critical value t(G - 1), G the number of scored sources; the reference forecaster's coverage of the other rows of the level labels; the oracle's M6; the SE ratio (mean stated SE over the within-block SD of S); the bias of mean skill against O in units of the mean SE; L's mean skill minus Lsh's, in units of L's mean SE and of the within-block SD of L's skill (beside M5s: it tells a shift of L's expected skill from an understated SE, P8); mean z^2; log-score skill; tau of the level labels; the reported checks. Signed TQ is not an accuracy measure and has no truth in this process; it is not reported.

## 8. Decision rule

Fixed before any run. It is the rule of the first frozen draft (commit 368cbb1) as amended by rulings R1 to R7, made before the full run (P18). The default is "levels are scored as tests" (procedure L). The records are those of studies/sim3-defaults/PROTOCOL.md, section 5: **W** (the default has a warrant from this pre-specified simulation), **C** (the default is to change; which change is the maintainer's decision), **U** (unresolved, no warrant).

**Deciding cells** (ruling R2, P5): the 18 level cells with spread 0, .04 or "sheet", and cell K. The 12 cells with spread .08 or .16 are run and classified in the same way and printed as a sensitivity map; they never decide.

**Tiers** (ruling R5).

- **Tier 1** (W and C rest on these): for L, in each deciding level cell, M1, M3 (pooled level rows), M4, M5s, M6 and M7; in cell K, M1, M3, M4, M6 and M7.
- **Screens** (they can give C; W does not rest on them): L's per-label measures M2[label] and M3[label] (9 labels each) in the deciding level cells and in cell K, and L's K1 (four checks) in the 6 check cells.
- **Reported only**: every other measure. Among them are M5 (ruling R1), K2 and K3 (ruling R4), the measures of O and A outside the controls (they still serve as comparators in step 2), and every measure of B, d1, d2, Lsh and the oracle.

**Step 1. Classify** every measure of every cell and procedure, with m its Monte Carlo SE:

- Bands [.925, .975] (coverage) and [.025, .075] (miss rates): PASS if a + 3m < estimate < b - 3m; FAIL if estimate < a - 3m or estimate > b + 3m; otherwise UNRESOLVED.
- K1 (bound .025): PASS if rate + 3m < .025; FAIL if rate - 3m > .025; otherwise UNRESOLVED.
- A value exactly on a classification edge is UNRESOLVED (strict inequalities).
- Failed programs (P7) are counted both ways, as in SIM-012: once with the value 0 for them (not covered, no miss, no warning) and once with the value 1 (covered, a miss, a warning). If the two classes differ, the class is UNRESOLVED. The estimate printed leaves them out.

**Step 2. Attributable failures (AF)** of L. The comparator is O in the level cells and A in cell K, on the same programs. The analogues: in the level cells M1 to M1, M2[label] to M2[label], M3 to M3', M3[label] to M3'[label], M4 to M4, M5s and M6 to O's M6, M7 to M7, K1 to K1 (same check); in cell K M1 to M1, M2[label] to M2[label], M3 to A's M4, M3[label] to A's M2[label], M4 to M4, M6 to M6, M7 to M7. On a tier-1 measure or a screen, in a deciding cell, either of these is an AF:

- (i) L FAILS a measure whose analogue the comparator PASSES in the same cell;
- (ii) L FAILS a measure whose analogue the comparator does not pass, and L's distance from the band exceeds the comparator's by more than 3 Monte Carlo SEs. The distance is computed per block (L's block mean's distance from the band minus the comparator's; 0 inside the band; for K1, the excess over .025), and its mean is compared with 3 times the SD of the 200 block values over sqrt(200). Failed programs (of either procedure) are left out of this per-block distance; they are not counted both ways there. (ii) applies only where L's class is already FAIL, and step 1 gives FAIL only if both ways of counting give it; gate G6 bounds the share of failed programs.

A K1 failure of L counts as an AF only in a cell where L's M1 is not FAIL (ruling R5): a warning about a real coverage failure is a correct warning. The paired rises of K2 and K3 (step (iii) of the first frozen draft) are no longer AFs (ruling R4); they are printed with their Monte Carlo SEs.

**Step 3. Record**, in this order of precedence:

1. **No record** (INVALID) if a gate (P11) fails. Gate G4 alone allows one reseed (P10).
2. **C** if there is at least one AF in a deciding cell. C takes precedence over every other outcome. `verdict.R` lists each AF with its cell, measure, tier and family (coverage, M5s, M6, K1), and prints the families that gave the C.
3. **W** if all of these hold: no AF; every tier-1 measure of L PASSES in every deciding cell (including cell K); and no control failed (C0 and K_A, P10). W does not need the measures of O or A to pass outside the controls, nor the screens to be resolved. The W text states its scope (the tier-1 measures, the deciding cells, and that M5, K2, K3 and the spreads .08 and .16 do not enter it) and lists every screen of L that is UNRESOLVED, or FAILs without an AF, under the words "no warrant for this measure" (rule 4). `verdict.R` prints that list whatever the record.
4. **U** otherwise. `verdict.R` says which of these gave it: a tier-1 measure of L UNRESOLVED; a tier-1 measure of L failing where the comparator fails as much (no AF: a limit of the package that the levels do not cause); or a failed control.

Tie-breaks: C before U before W. One AF in a deciding cell gives C, even if every other cell passes.

**Printed beside the record, never deciding** (ruling R7): the record of the **strict first draft** (commit 368cbb1: all 30 level cells and cell K deciding; M5, K2 and K3 as attributable failures; W needing every deciding measure of L, O and A to pass and a resolved absence of any K2 or K3 rise); the record of the present rule from each family alone (coverage, M5s, M6, K1); the record of the present rule with the .08 cells added, and with the .08 and .16 cells added; the sensitivity map of the .08 and .16 cells with their AFs; M5, K2 and K3 with their Monte Carlo SEs; the table of every deciding measure of the strict first draft; the point-estimate reading (how many tier-1 values of L lie inside their band, with no Monte Carlo SE); the t(G - 1) readings; the SE ratios and biases; the oracle's M6; the reported checks; and the tables of A, B, d1, d2 and Lsh under the same classification. Under rule 3 as read in P2, none of these can replace the record.

**Foreseeable?** Written before the run, for each family that decides. "Known numbers of the real sheet" are the descriptive figures listed in P16 (the real fit's coverage, mean z^2, check flags, and the sheet-derived spreads) and the figures of gate G1 (P11: scored rows, skill, SE and coverage of L and A on the real sheet). This account was corrected after two reviews of the rulings (P18, last part): the first version called M6 and M5s not predictable, which was wrong.

- **Tier-1 coverage (M1, M3, M4, M7).** Not predictable. On the real fit, coverage is .959 for all scored rows and .963 for the level rows against .962 for the other rows of the 9 labels; mean z^2 is .904 against .872. These are one draw. P9 puts the between-block SD of such coverages at .01 to .04, so one realized value is compatible with true values on either side of a band edge. They suggest that any coverage failure of L at the sheet's own spread is not large, which leans toward PASS, but they fix no class. At spread 0 the level rows have the marginal distribution that the model assumes; what differs is their dependence (a shared review value, and at spread above 0 a shared level deviation across labels), which acts through the label's fitted tau and the reference pool. The design gives that effect no known sign.
- **M6.** A C through M6 is the likeliest record of this family in the deciding level cells, and it can be reasoned before the run. The skill SE is clustered by source (`cluster_se()` in R/accuracy.R, a cluster-robust estimator with the factor G/(G - 1), G the number of sources). Under L, McEachan supplies 50 of the 345 scored rows and Somoray 27; under O each level review supplies one overall row per label (18 overall rows in all). The level rows of one review and label share that review's true value, so at spread 0 they are strongly correlated: about tau^2/(tau^2 + se^2), which a reviewer put at .7 to .9 in 7 of McEachan's 9 labels from the sheet's SEs and the truth tau. Most of L's clustered variance then sits in two or three sources. A reviewer's Satterthwaite count of effective clusters gives about 4 to 9 under L, about 22 if the level rows were independent, and about 30 under O; and a cluster that is a large share of the mean it is centred on has its residual shrunk, which lowers the stated variance further. A clustered SE with few effective clusters is too small, so an interval of 1.96 SE misses more often than .05 (the reviewer's reasoning gives about .09 to .11 for L, about .06 for O). The real sheet shows the concentration: L's SE .003156 on 345 rows against A's .002436 on 264 (gate G1) means that the 81 level rows, in 3 sources, multiply the clustered sum of squares by (.003156 x 345 / (.002436 x 264))^2, about 2.9. A record of the package shows how far a clustered test with about 10 clusters can miss: in REV-056 (studies/sim3-defaults/REV-056/protocol.md, section 9) the oracle rejected above .075 in 13 of 21 log-score null cells (.117 to .148 in 12 of them) and in 3 of 21 CRPS cells (largest .093). The same section records a counterweight: with tau estimated from the scored samples, the clustered test there was conservative. So C through M6 is likely, not certain. If L's M6 FAILs and O's PASSes, that is an AF (i) and gives C. Such a C would be a real finding, not an artefact of the design: when the levels are scored, the package's stated skill uncertainty is too small, because the levels put many correlated rows into few sources. M6 bears directly on the question (is the stated uncertainty honest when levels are scored?), so it stays deciding. If O's M6 fails as well and the gap is not resolved, the result is U.
- **M5s.** It inherits the same risk. M5s puts L's own SE into its interval, so an understated SE makes it miss even when L's and the shadow's expected skills agree; its "about half an SE" condition (a miss rate above .075 needs a shift of about .5 SE, since P(|Z + .5| > 1.96) is about .079; below .068 needs less than about .43 SE) holds only if the SE is right. A C through M5s is therefore about as likely as one through M6, and M5s alone does not separate a shift of L's expected skill from an understated SE. `verdict.R` prints, beside it (reported only), L's mean skill minus Lsh's in units of L's mean SE and of the within-block SD of L's skill, and L's SE ratio; from these a reader can tell which of the two caused a FAIL. The real sheet has no shadow, so no known number bears on the shift itself.
- **Screens M2[label] and M3[label].** Many will be UNRESOLVED (P9); that no longer blocks W, and each is listed. A FAIL can go either way. In the two PastBeh labels (2 ordinary rows each, truth tau 0 and .036), McEachan's spreads at "sheet" are .1132 and .1591. Under L the label's fitted tau is then dominated by the levels themselves, so the level rows may be over-covered (above .975) rather than under-covered. O has 2 or 3 rows there and a small-k tau, so its class is often unresolved, and an AF then needs L to be worse by 3 Monte Carlo SEs (step 2, ii). These labels are the likeliest source of a C through a screen; neither its direction nor its size can be computed before the run.
- **K1 (screen).** Not predictable. The real fit, which is L on the real sheet, gave `coverage_wide` warnings (one for the commitments, three for the reference forecaster), so that one program would count as warned. It is one draw at the sheet's own spread, while K1 is judged at spread 0, and one warned program neither shows nor excludes a rate above .036. O meets the model in the check cells, and its rate is unknown too (the coverage checks on fitted programs were left untested by CHA-044).
- **Controls.** C0 and K_A meet the model apart from estimating tau; PASS is expected but not certain, because their M6 depends on the clustered SE (O and A have about 30 effective clusters, by the reasoning above). In cell K, L's level rows are independent, so its M6 has about 22 effective clusters: PASS is plausible but near the edge. A failed control gives U, unless an AF gives C.
- **Reachability.** C is reachable and, through M6 and M5s, likely. U is reachable (a tier-1 measure unresolved, or failing where the comparator fails as much, or a failed control). W needs 113 tier-1 measures of L to PASS (6 in each of the 18 deciding level cells, 5 in cell K), among them M6 and M5s in all 18 deciding level cells; by the reasoning above W is practically unreachable, though not impossible at every plausible true value: each tier-1 measure can PASS at a true value inside about [.93, .97] (coverage; [.929, .971] for M1 and M7) or [.032, .068] (miss rate) at the run's size (P9). The family whose class cannot be foreseen is coverage (M1, M3, M4, M7, and the coverage screens M2[label] and M3[label]); `verdict.R` prints its record alone, beside the record. The rule was not changed for this (P18, last part): demoting M6 or M5s would hide a harm that bears directly on the question.

## 9. Precision

Programs: 30 level cells and cell K x 200 blocks x 100 programs = 20,000 programs per cell (620,000 in all); check arm 2,000 programs per check cell (12,000), paired L and O.

The Monte Carlo SE m of each measure is printed beside it. Before the run, its size can only be reasoned from the structure; the figures below are approximate.

- **M1** (345 or 282 rows). The block means vary with the benchmark draw; with a between-block SD of .01 to .02, m is .0007 to .0014, so a coverage is classified unless it lies within about .002 to .004 of .925 or .975.
- **M3, M3', M4** (81, 18 and about 120 rows, tied to 9 benchmarks). A benchmark error moves the coverage of every row of its label together, so the between-block SD is larger, perhaps .02 to .04; m is then .0014 to .003 and PASS needs a true coverage within about [.93, .97].
- **M2[label], M3[label], M3'[label]** (one label: 2 to 40 rows, one benchmark). The between-block SD may reach .05 to .10; m is then .004 to .007 and PASS needs a true coverage within about [.946, .954] at worst. These measures will often be UNRESOLVED. They are screens of L (P8): an unresolved screen does not block W, but the W text lists it under "no warrant for this measure". If a label's between-block SD exceeds about .118, m exceeds .025/3 and its screen cannot PASS at any true value; it can then still FAIL and give C. O has only 2 or 3 scored rows in the PastBeh labels, and the DerSimonian-Laird tau of so few rows is biased low, so O may fail or stay unresolved there for a reason that has nothing to do with levels; that is a finding about the package's small-k tau.
- **M7** as M1.
- **Miss rates (M5, M5s, M6).** At .05 the binomial SE with 20,000 programs is .0015; with a design effect of 1 to 2 within blocks, m is .0015 to .0022 and 3m is .0046 to .0065. PASS is then certain for a true rate inside about [.032, .068] and FAIL for a rate outside about [.018, .082]; between, the result is UNRESOLVED, and for M5s and M6 of L (tier 1) the record cannot be W. M5 is reported only.
- **The targets T_O(-i) and T_sh(-i)** are means of 99 programs; their error is carried in the interval through v(-i)/(R - 1) (P7), not ignored.
- **K1.** With 2,000 programs, m at .025 is .0035: PASS needs an observed rate below about .0145 (for a rate near .005, m is .0016 and PASS needs the rate below .020); FAIL needs a rate above about .036. A check whose rate equals its stated level .025 can therefore never PASS. K1 is a screen of L (P8), so W does not need it to PASS; the first frozen draft needed every coverage-check family to be strictly conservative for L and O in all 6 check cells. The coverage checks on fitted programs were left untested by CHA-044 (PRG-019), so O's K1 results are reported as evidence for that open point.
- **K2 and K3** (reported only, ruling R4). With a discordance of 5% to 10% of programs, the paired SE is .005 to .007, so rises above about .015 to .021 would be resolved.
- **Tier 1: can every measure PASS?** Yes, unless its between-block SD is far larger than reasoned above. A coverage or miss rate cannot PASS at any true value only if 3m exceeds half the band's width (.025), that is m above .0083, a between-block SD above about .118 over 200 blocks. P9 reasons .01 to .04 for the pooled coverages (M1, M3, M4, M7) and about .02 to .03 for the miss rates (M5s, M6: a binomial SD of about .022 for 100 programs, times a design effect), so each tier-1 measure can PASS at a true value near the band's middle. This is reasoned from the structure, not measured; `verdict.R` prints m beside every measure.
- **Multiplicity.** In the deciding cells, 113 tier-1 measures and 366 screens of L (18 per deciding level cell, 18 in cell K, and 24 K1 classifications) are compared with their analogues at 3 Monte Carlo SEs. A measure whose true value sits exactly on an edge is misclassified with probability about .00135 each way. This leans toward C (one spurious AF among 479 suffices) and away from W (all 113 tier-1 measures must PASS); both are conservative for the default and are stated here. The first frozen draft made about 1,500 deciding classifications and 833 paired comparisons.

## 10. Controls

Controls have a known right answer, PASS. A failed control never removes a record (the precedent of SIM-012, whose CONTROL FAILED is recorded as U in sim3 PROTOCOL.md section 5). If a control does not PASS, W becomes impossible, C stays reachable through any AF, and otherwise the record is U; `verdict.R` prints "CONTROL FAILED" beside the record and exits 0. A failed control is also a finding about the package, to be raised with the maintainer.

- **Control C0** (cell 1). Levels that do not differ and share no studies (spread 0, overlap 0, independent labels). O must PASS M1, M3', M4, M6 and M7: in O the package's model holds exactly apart from estimating tau. (L in C0 is not a control: its levels share their review's value, so its validity is what the test measures.)
- **Control K_A** (cell 31). A must PASS M1, M4, M6 and M7: A scores only ordinary rows, which meet the model apart from estimating tau. L in cell K decides (P8); it is not a control, because the clustered SE has no known right answer with one cluster of 50 rows among 49.
- **O in every level cell** is the in-cell comparator of step 2: a measure that O also fails cannot give an AF unless L is resolvedly worse.

**Gate G4 (generator)** in every cell, each part within 4 Monte Carlo SEs of its exact expectation: the oracle procedure (true tau) has mean coverage .95 and mean z^2 1; and, in level cells, the standardized overall error (y_O - theta)/SE_O of the McEachan Int_to_Beh group has mean 0 and mean square 1; the product of the standardized errors of the first two levels has mean 0 for McEachan Int_to_Beh (its overlap is fixed at 0, ruling R3; `verdict.R` takes the expectation from the group's fixed overlap in `setup.rds` and refuses a setup that does not fix it at 0), omega for Somoray Att_to_Beh, and 0 for Li Int_to_Beh; the realized sum of squared centered deviations over all groups, divided by its exact expectation sum_g sigma_g^2 sum_l (1 - 2 w_l + sum w^2), has mean 1 (where the spread is not 0); the product of the review effects of McEachan Att_to_Beh and Att_to_Int has mean 1 under D = "complete" (and the two are identical) and 0 under "independent"; the product of the standardized deviations of the level "Risk" in those two labels has mean rho_X; and the weighted mean of the centered deviations is 0 to 1e-12 in every program. The oracle's M6 miss rate is printed beside it and is not a gate, because the clustered SE has no known right answer even with the true tau.

If G4 fails and no code error is found, `verdict.R` exits 3 and writes the failing cells to `g4-failed.txt`. Those cells are rerun once with seed set 2 (`--seedset=2`). `crosscheck.R` and `verdict.R` then accept `--reseeded` only if it equals that list, `verdict.R` refuses unless G4 failed on the seed-set-1 units of every listed cell, and it refuses seed-set-2 units of any cell not listed. A second failure makes the run INVALID.

**A code error found after the full run.** Then the run gives no record. A repaired script is a new freeze. Every change is listed with its direction, and changes that make it easier to keep the default fall under rule 3 as read in P2, as made after numbers were visible.

## 11. Validity gates and identity

Any failed gate gives INVALID (exit 2) and no record.

- **G1. Constructors reproduce the real sheet.** On the real sheet, L gives 345 scored rows, CRPS skill -.023070, SE .003156 and coverage .959420; A gives 264, -.020717, .002436 and .962121 (entry 22-1, line c2, and data-design-22), by the fast path and by `qtp()`, within 5e-7. `run.R` stops at start if not.
- **G2. The fast path equals the package.** For every procedure except the oracle and Lsh on programs 1 and 2 of block 1 of every cell, and for L and O on every check-arm program: scored count, coverage, skill, skill SE (from `qtp_aggregate()`) and every row's z within 1e-10, and identical inclusion flags and `anchor_tau_share`. A program where `qtp()` fails and the fast path does not also fails G2.
- **G4.** P10.
- **G5. Independent cross-check.** `crosscheck.R`, written apart from `run.R` and `verdict.R` and calling no function of the package, (A) rebuilds L, O, A and Lsh from the saved simulated values of blocks 1 and 2 of every cell (L and A in cell K) with its own reading of the scoring rules, and must reproduce `run.R`'s scored count, coverage, skill and SE within 1e-9 for every program; (B) recomputes M1, M3, M3', M4, M5, M5s, M6 and M7 of L and O in cell 1 (C0) and cell 23 (spread .08, overlap .5, complete; a sensitivity cell since ruling R2, kept because Part B checks the computation, not the decision) from the per-program output, which must equal `verdict.R`'s within 1e-9. `verdict.R` requires all 122 Part A rows with the expected number of programs, all 24 Part B rows, and the md5 of `crosscheck.R` from `pins.txt` in every row. `crosscheck.R` prints only whether Part A agrees; `crosscheck.csv` is run output (FREEZE.md section 7).
- **G6. Completeness.** Every unit present once; more than 0.5% of programs failed in the fast path, or of check programs failed in the check arm, in any cell gives INVALID; every failure is listed. Each output file is written to a temporary name and then moved into place, the raw file before the unit file, so an interrupted run leaves no partial file.
- **G7. Structure.** Scored counts of exactly 345 (L, Lsh), 282 (O), 264 (A), 363 (B), 325 (d1), 275 (d2) in every program. A program with another count stops with a "gate G7" message, and any such message makes the run INVALID.
- **Identity.** `pins.txt` (written at the freeze) holds the md5 of `protocol.md`, `run.R`, `verdict.R` and `crosscheck.R`, the package fingerprint (md5 over the per-file md5s of DESCRIPTION, NAMESPACE and R/*.R with carriage returns removed), and the md5 of `tpb.csv` and of the levels file. `run.R` in full mode and `verdict.R` refuse to run unless all match; `verdict.R` also refuses a unit or setup written by another `run.R` or other package code. All hashes are computed in memory. Every script stops if R's session folder lies under C:/Users (TMPDIR, TMP and TEMP are set in the commands of FREEZE.md), and `run.R` writes in full mode only under `C:/qtpR-sim/out-sim4/full`. The package is loaded from the worktree with `pkgload::load_all()`; the commit is recorded (d49a65a). Nothing is installed.

**Known-answer test of the rule.** Before the first freeze, `verdict.R` (with `crosscheck.R --part=B`) was run on eight fixtures whose per-program values were set by hand, not simulated; they gave the expected outcomes of the first frozen draft (among them one failed program giving W with both scripts completing, and the reseed checks refusing a wrong list and giving INVALID on a second failure). After the rulings of P18 it was run again on 13 hand-set fixtures (4 blocks of 100 programs per cell, every value set by hand; cell 7 has spread .04 and decides, cell 4 has spread .16 and does not). Each gave the expected outcome:

| Fixture | Record | Strict first draft (printed beside) |
|---|---|---|
| All values ideal | W | W |
| L's pooled level-row coverage (M3, tier 1) .90 in cell 7, O passes | C (coverage) | C |
| L's level-row coverage of one label (M3[label], screen) .90 in cell 7, O passes | C (coverage) | C |
| L's coverage of one label (M2[label], screen) UNRESOLVED in cell 7, tier 1 passes | W; the measure is listed under "no warrant for this measure" | U |
| L's M1 (tier 1) UNRESOLVED in cell 7 | U (a tier-1 measure of L unresolved) | U |
| L and O failing M6 equally in cell 7 (L's M5s fails as much) | U (fails as much as the comparator; no AF) | U |
| A raised tau check (K2) under L in cell 1 | W | C |
| L's M5 miss rate .11 in cell 7, M5s and M6 at .05 | W | C |
| L's M3 .90 in cell 4 (spread .16) only | W (with .08 and .16 added: C) | C |
| A fails M1 in cell K (control K_A) | U, CONTROL FAILED | U |
| O's M1 UNRESOLVED in cell 8 | W | U |
| A "gate G7" failure | INVALID (exit 2) | |
| A generator failure in cell 12 (Somoray error product) | exit 3, g4-failed.txt written | |

In every fixture McEachan's error product was set to mean 0 in every cell, so gate G4 also checked the expectation of ruling R3.

## 12. What each record would mean

What follows for the sheet stays the maintainer's decision. The records say only whether scoring levels as tests has a warrant on this layout.

- **W.** The default has a warrant from this pre-specified simulation, for the sheet with md5 5862b108056e5f70d1bdf864b62d001f only. Its scope: scoring the levels kept every tier-1 measure of L (coverage of all rows, of the level rows and of the other rows of the level labels, the reference forecaster's coverage, and the honesty of the skill interval against the shadow and against its own expectation) valid in every deciding condition (spreads 0, .04 and "sheet"; every overlap of Somoray, with McEachan and Li at overlap 0; both dependences; and cell K); no screen gave an attributable failure; and no control failed. It holds within the scope of P14 and at the resolution printed beside each measure. It says nothing about the overall-only reading M5, the tau, tail and scale checks (K2, K3) or the spreads .08 and .16, which are printed beside it; and every screen that stayed unresolved or failed without an attributable failure is listed under "no warrant for this measure". A screen listed there as FAIL is a known failure of L that the run does not attribute to the levels (the comparator fails as well, or the gap is not resolved); it is not merely unresolved, and W gives no warrant for it. Whether a level is a test in concept (item 1, rule 3 of data-labels-19) is not settled by the run.
- **C.** The default is to change. `verdict.R` names the cells, measures, tiers and families (coverage, M5s, M6, K1) that gave it. A C from a screen alone means that levels break the coverage of one label, or raise a coverage-check warning rate where L's own coverage does not fail. Whether and how the sheet changes is the maintainer's decision.
- **U.** Unresolved, no warrant (rule 4). `verdict.R` says whether the U comes from a tier-1 measure of L that is unresolved, from one that FAILs without an attributable failure (the comparator also fails or is unresolved, and the gap is not resolved: a limit that the run does not attribute to the levels), or from a failed control. Any action is the maintainer's decision.
- **INVALID.** No record (P10, P11).

**Options for the maintainer (not part of the record).** The tables of A (c2), d1 and d2, printed under the same classification, show which option keeps its measures valid in the same cells; d1 keeps the McEachan and Li levels, so if the failures come with those levels, d1 does not remove them. After a U, item 1 suggests that the README's statement of the sheet could say that levels are scored without a warrant, with (c2) or (d2) as a sensitivity line.

The record describes the sheet with md5 5862b108056e5f70d1bdf864b62d001f and does not carry to any other sheet (P2, rule 5). A release sheet that sets the levels apart makes the question moot for that sheet; one that adds the Somoray overall rows (22-I) changes the layout and needs the rerun.

## 13. Smoke tests, run time and what was traded

**Smoke test 1 (synthesizer, first version).** 2 blocks of 3 programs in all 31 cells with 4 workers, seed base 990000000. It printed only structure and times. It ran without TMPDIR set, so R's session folders were written under C:/Users (disclosed by a reviewer; P16).

**Smoke test 2 (this version, 2026-12-19).** With TMPDIR, TMP and TEMP set to `C:/qtpR-sim/tmp`: first `run.R --mode=smoke --cells=1,5,31` in one process (a debugging run, output deleted), then `run.R --mode=smoke --cores=4` on all 31 cells into `C:/qtpR-sim/out-sim4/smoke/`, then `crosscheck.R --dry` and `verdict.R --dry` on that output. Results: setup 9.9 s; the sheet spreads at overlap 0 equal those of P5; G1 PASS for L and A; template counts L 345, O 282, A 264, B 363, d1 325, d2 275; 62 units, no failed program; G2 PASS (largest difference 0, no inclusion mismatch); measure rows 9 to 24 per unit and 4 check rows per check unit; Part A of the cross-check agreed at 1e-9 in all 122 rows (L, O, A and Lsh in 30 cells; L and A in cell K) and Part B computed its 24 rows; `verdict.R --dry` reported gates G1, G2, G6 and G7 TRUE and computed 4,353 classification rows, 833 paired rows and 31 G4 cells, and printed none of them. No performance summary of any procedure was printed or read.

**Smoke test 3 (after the rulings of P18, 2026-12-19).** The same commands on all 31 cells with 4 workers, into `C:/qtpR-sim/out-sim4/smoke-amend/`, with the scripts as they stood after the rulings. Results: setup 8.2 s; the sheet spreads at overlap 0 equal those of P5, and the McEachan and Li spreads are the same at every overlap; G1 PASS for L and A; template counts L 345, O 282, A 264, B 363, d1 325, d2 275; 62 units, no failed program; G2 PASS (largest difference 0, no inclusion mismatch); measure rows 9 to 24 per unit and 4 check rows per check unit; Part A of the cross-check agreed at 1e-9 in all 122 rows, which checks the overall SE of McEachan at overlap 0 independently, and Part B computed its 24 rows; `verdict.R --dry` reported gates G1, G2, G6 and G7 TRUE, computed 4,565 classification rows, 833 paired rows and 31 G4 cells, 19 deciding cells (1, 2, 5, 6, 7, 10, 11, 12, 15, 16, 17, 20, 21, 22, 25, 26, 27, 30, 31), and 185 tier-1, 582 screen and 200 reported rows of L, and printed none of their values. Fast path .128 s per program and check arm 9.2 s per program with 4 workers, in line with smoke test 2. No performance summary of any procedure was printed or read.

**Smoke test 4 (final, after the settler's corrections of P18, 2026-12-19).** The same commands on all 31 cells with 4 workers, into `C:/qtpR-sim/out-sim4/smoke-amend/final/`, with `run.R`, `crosscheck.R` and `verdict.R` as frozen now and this protocol in its frozen text, followed by the hand-set known-answer fixtures of P11. Its results, shapes only, are in FREEZE.md section 3.

**Timings** (smoke test 2). Fast path, all eight procedures of one program: .108 s in one process, .133 s with 4 workers. Check arm per program: `qtp_check()` on L and O 8.75 s in one process (9.7 s with 4 workers), plus the two `qtp()` fits, about 2.2 s. Setup per worker about 10 s.

**Full run on 12 workers.** Single-process work: 30 cells x 20,000 x .108 s (64,800 s); cell K about 800 s; check arm 12,000 x about 10.8 s (129,600 s); G2 about 400 s; about 195,600 s in all, or 4.5 hours on 12 workers with no slowdown. The slowdown of 12 busy workers on this machine (12 logical cores) was not measured; 1.23 was measured with 4 workers. At 1.23 the run takes about 5.6 h, at 1.5 about 6.8 h, and at 2.0 about 9.1 h. The run resumes by unit, so it may span more than one session. **It is completed at full size whatever time it takes; a long run never justifies changing its size** (FREEZE.md).

**Traded.** The check arm has 2,000 programs per check cell, not the 8,000 one designer proposed (the edge for PASS of K1 moves from about .020 to about .015). The bracket, detection and upper-spread cells were dropped (P5). The PIT checks with `B` = 1000 and the `tau_sensitivity` and `tau_hindsight` triggers are not run (their thresholds already have records C or open in sim3). In return every deciding cell has 20,000 programs in 200 blocks.

## 14. What the run cannot answer

- Whether a moderator level is, in concept, a test of an overall benchmark. That is a definition; the run shows the consequences under three readings.
- The true spread and overlap of the sheet's levels. McEachan's Supplementary Table 2 and Somoray's sample sharing were not read. The grid brackets Somoray's overlap. McEachan's is set at 0 from the record that five papers count under two behaviour types (ruling R3), so a larger true overlap among McEachan's levels lies outside the run. Uniform spreads above the sheet's pooled interval (.08, .16) are printed but do not decide (ruling R2).
- Whether d1 or d2 with the printed overall values are valid: the process's overall estimate is the pool of its own levels, not a separately printed estimate (Somoray's Table 2 pooled r is not the mean of its Table 3 levels).
- Fits with tau "prequential" or supplied, holdout "later" or "none", the `qtp_reviews()` path, and PIT checks with a simulated null.
- Sheets with another layout, including the release sheet until the rule-5 rerun.
- Misspecified literatures: heavy tails, selection, benchmark SEs that are too small, single-domain benchmarks.
- Sampling errors of different labels from the same samples are independent here; dependence between labels enters only through the review value (factor D).
- The truth of the two PastBeh labels rests on 2 ordinary rows each (tau 0 and .036), and those labels hold the sheet's largest level spreads. Their per-label results reflect a noisy truth as much as the levels; `verdict.R` prints them per label.
- Whether a change in a tau-check or tail-check rate is useful detection or noise; no bound is warranted for those checks.
- Signed TQ and the other legacy HQ measures.

**Reuse for 22-3 and 22-7.** A later study could reuse this design's skeleton (the sheet's own layout with simulated values), the blocks that condition on the commitments, the oracle gate, the fast path with gate G2, and the rule of attributable failures against an in-cell comparator that meets the model. It would replace the level-review module: for 22-3, benchmark rows whose printed SE understates their true SD (fixed-effect against random-effects SEs, with known heterogeneity), comparing the printed SE with a heterogeneity-aware one; for 22-7, labels with between-domain heterogeneity in which the earliest benchmark comes from one domain, comparing earliest-overall with domain-matched benchmarks. Neither question is answered here.

## 15. Warrants

Rows marked "R1" to "R7" were set by the rulings of P18; there the reason of the ruling replaces the conservative side, and the ruling makes keeping the default easier than the first frozen draft.

| Choice | Value | Warrant, or "no warrant" with the conservative side |
|---|---|---|
| Coverage band | [.925, .975] | Bradley's (1978) liberal band, as the repository records it (studies/sim2-validation/SUPPLEMENT-REVIEWS-ARM.md section 4; sim3 SIM-012, SIM-028) |
| Miss-rate band | [.025, .075], two-sided | Bradley's band for a nominal .05 (SIM-028, REV-056). Two edges: no warrant for one; two is harder (SIM-028) |
| K1 bound | .025 per check | The package's stated level `cov_p` of each Holm-capped family (`?qtp_check`; CHA-044, whose amendment 8 made 1.5 x cov_p an indication only) |
| K2 and K3 | reported, with the paired difference and its Monte Carlo SE | R4: the repository holds no bound with a warrant for them; the tau checks are notes by decision; a check that cannot run on the 2 or 3 rows of a label under O can run on its rows under L, so a rise is expected by construction |
| K1 failure of L | a screen; an AF only where L's M1 is not FAIL | R5: a warning about a real coverage failure is a correct warning |
| Per-label coverage | M2[label], M3[label] of L as screens (they can give C; W does not need them resolved); M3'[label] of O as their comparator | R5: a failure in one label cannot be averaged away (it gives C), but a per-label measure that the run cannot resolve is not made a condition of W; it is listed under "no warrant for this measure" (rule 4) |
| Tier 1 | L's M1, M3, M4, M5s, M6, M7 (cell K: M1, M3, M4, M6, M7) | R5: these bear directly on the question (coverage and the honesty of the stated uncertainty when levels are scored) and can be resolved at the run's size (P9) |
| Reference forecaster coverage deciding | M7 | No warrant to leave it out; harder |
| Classification | 3 Monte Carlo SEs, strict | sim3 PROTOCOL.md section 4 (SCO-016, SIM-012, SIM-028). Ties unresolved: no warrant; conservative |
| Failed programs counted both ways | | SIM-012 (sim3 PROTOCOL.md) |
| Generator gate | 4 Monte Carlo SEs | CHB-016, step 0 |
| Truth tau and mu | PM of each label's ordinary rows | CHB-016 amendment 10 (PM tau of the evidence rows), adapted to leave out the levels so that O meets the model |
| Spread grid | 0, .04, .08, .16, sheet; deciding 0, .04, sheet | The sheet's 18 within-review spreads at overlap 0: median about .04, next values .073 and .0995 on either side of .08, maximum .159. "Sheet" gives each group its own, matched to the sheet's Q at the group's overlap. R2: a uniform spread decides only if it is 0 or lies inside the Q-profile interval of the pooled common spread of the printed levels (.0354 to .0670, `spread-interval.R`); .08 and .16 lie above it and are printed as a sensitivity map |
| Overlap | 0, .5, .9 for Somoray; McEachan and Li 0 | Li: no shared articles (pp. 9-10, item 1). R3, McEachan: all 50 levels are behaviour types, which split the studies into separate sets; `tools/data-design-22.md`, item 1: "The levels cover 207 of 237 tests and five papers count under two types (p. 8)". Somoray: coefficients of several behaviors of one study treated as independent (p. 5); .5 and .9 no warrant, conservative bracket |
| Dependence D | independent, complete | No warrant; both ends decide (harder) |
| Layout of levels | the sheet's | `data-raw/tpb-moderator-levels.csv` and the sheet (81 scored levels in 18 groups) |
| Benchmark rule, holdout, tau, reference | package defaults | `?qtp` and the sheet's benchmark rule (data-design-22, Terms) |
| Conditional target | blocks of 100 sharing the commitments; benchmark sources' other rows drawn given the benchmarks | `?qtp`: the skill SEs "are conditional on the commitments" |
| Estimands of M5, M5s, M6 | overall-only skill (reported), shadow skill, own expectation | No warrant for any one as the estimand of test eligibility (item 1). R1: M5 is reported, because L and O average different rows and so differ in expected skill even when every level is an exact test; M5s (same rows) and M6 decide |
| Interval | 1.96 x clustered SE | `summary()` prints no degrees of freedom (register SCO-035); t(G - 1) reported only |
| One AF suffices for C | | No warrant; conservative |
| W needs no comparator measure to PASS outside the controls | | R6: an AF already compares L with its comparator; a comparator that fails or stays unresolved where L passes says something about the package, not about the levels. Rule 4 is kept by the scope statement and the list "no warrant for this measure" |
| A failed control gives U, not INVALID | | SIM-012: CONTROL FAILED is recorded as U (sim3 PROTOCOL.md section 5); C stays reachable (harder than no record) |
| Cell K deciding with comparator A | | No warrant that the layout itself is harmless; deciding is harder |
| Failed programs | at most 0.5% per cell | No warrant; stricter than SIM-012's 1% |
| Programs and blocks | 200 x 100 per cell; 2,000 check programs | Chosen for the precision of P9; not a rule |
| Seeds | 220000000, 260000000, 990000000 | Arbitrary, unused before, disjoint |
| Records W, C, U | | studies/sim3-defaults/PROTOCOL.md section 5; rule 4 |
| Rule-5 rerun | sheet constants re-derived by `--mode=constants` | sim3 DECISIONS.md, recommendation 8 (N1, option b) |

## 16. How this design was put together, and disclosure

Three designers worked independently from three angles (estimand first, faithful to the layout, decision first). A synthesizer combined them:

- **From the estimand-first design** (the base): the estimands, the sheet skeleton, the level module (centered level deviations, equicorrelated level errors as the overlap, a cross-label factor), the overall estimate as the pool of its levels with its true SE, the spread grid with the "sheet" cell, the comparison with O as the in-cell comparator, the fast path with gate G2, the attributable-failure rule, and the readings of the skill interval as deciding.
- **From the layout-faithful design**: the conditioning on the commitments by blocks, with the leave-one-out target and the correction of its Monte Carlo error, which follows `?qtp`; the control cell K with the levels as independent valid tests; the moment-matched spread (now the "sheet" cell at each overlap); PM truth after CHB-016; Monte Carlo SEs clustered by block.
- **From the decision-first design**: the reported analogues of options d1 and d2, the exact reproduction of the real-sheet figures as a gate, and the multiplicity statement.

**Rejected, and why.** An unconditional target (estimand-first) would count the benchmark's own sampling error against an SE that the package states as conditional. An unprinted block of the overall pool (h = 30/237) has a warrant for McEachan only and was not used. A margin of .025 on paired differences (decision-first) has no warrant and would make keeping the default easier. The `qtp_check()` internals path (estimand-first) was replaced by calling `qtp_check()` itself. Bracket, detection and upper-spread cells, PIT checks with `B` = 1000 and the tau-sensitivity triggers were dropped for time (P13).

Three reviewers (validity; decision rule; code and reproducibility) then examined the synthesizer's version. A finalizer verified their findings and revised the files (P17).

**Disclosure.** No simulated performance number of any compared procedure was seen by anyone writing or revising this protocol. The designers, the synthesizer and the finalizer printed descriptive figures of the real sheet: the recorded headline figures (reproduced by gate G1), the real sheet's `qtp_check()` flag counts (coverage_wide 1 commitment warning and 3 reference warnings; tau_dl_outside_ci 4, tau_estimator_ratio 4, tau_influential_row 7 warnings; scale_bounds 1), the z of some level rows, coverage and mean z^2 of level rows against other rows on the real fit, the truth tau per label, and the sheet-derived spreads of P5. To test the non-dry path of `verdict.R` and `crosscheck.R`, the synthesizer ran them once on a fixture of random values in the shapes of the smoke output, and the finalizer ran `verdict.R` on the eight hand-set fixtures of P11; none of these values came from the simulation, and their printouts carry no information about the procedures. The first smoke test and two reviewers' small checks ran without TMPDIR set, so R wrote its usual short-lived session folders under C:/Users; the scripts now refuse to run that way. After the rulings of P18, the amender of this protocol computed the pooled common spread of the sheet's printed levels and its Q-profile interval (`spread-interval.R`; a fact about the real sheet), ran smoke test 3 (shapes only, P13), and ran `verdict.R` on 13 new hand-set fixtures (P11). No simulated performance number of any compared procedure was printed or read. The settler who answered two reviews of the rulings (P18, last part) changed only text and what `verdict.R` prints beside the record, ran smoke test 4 (shapes only) and reran the hand-set fixtures; no simulated performance number of any compared procedure was printed or read.

## 17. Changes after the three reviews

Each change is marked **harder** (it makes keeping the default harder), **neutral** (a correction or a clarification with no fixed direction), or **easier**. No change is easier. This table records the first frozen draft; the rulings of P18, made later the same day before the full run, change several of its rows (M5, the spread .16, K2 and K3, McEachan's overlap, K1) in the easier direction. Where reviewers disagreed, the reading harder on the default was taken and the other is recorded here. Findings are cited by reviewer (validity, decision rule, code) and by their order in that reviewer's list.

| Finding | Change | Direction |
|---|---|---|
| M5 judges L against a target built from other rows (validity #1; decision rule #4) | M5 (overall-only) kept deciding; M5s (shadow target, same rows) added as deciding; per-family records and the record without M5 printed; foreseeable C through M5 stated in P8. The reviewers' alternatives (M5 report-only, or replaced by M5s) would be easier and need a maintainer ruling | harder |
| Uniform spread .16 is not warranted by the sheet (validity #2) | Kept deciding; the forecast of C stated in P8. The alternative (decide at sheet-warranted upper limits, .16 report-only) would be easier and needs a ruling | none (unchanged) |
| A failed control gives no record (validity #3; decision rule #1) | Failed control gives U with C still reachable (SIM-012); cell K decides with comparator A; L in K is no longer a control | harder |
| K2 counts a correct tau detection as harm (validity #4; decision rule #5 and #11) | Kept as AF (any resolved rise); W now also needs a resolved absence of rise (rule 4). The alternatives (report-only, or a scope reading of W) would be easier | harder |
| McEachan overlap .5 and .9 contradict the source (validity #5) | Kept deciding. Fixing it at 0 would be easier and needs a ruling | none (unchanged) |
| "Sheet" spread understated at overlap .5 and .9 (validity #6) | Spread per group matched to the sheet's Q at each overlap (P5) | harder |
| Pooled coverage can hide one label (validity #7) | Per-label coverage of all rows and of level or overall rows deciding (M2[label], M3[label], M3'[label]) | harder |
| E4 claims every warning at spread 0 is false; K1 W reachability (validity #8; decision rule #9) | Text corrected (P3, P9); W's reachability stated. The proposal to count an L failure on K1 as AF only where its coverage passes would be easier; not adopted | neutral |
| Generator not independently checked (validity #9; code #7) | Gate G4 extended: spread, Somoray and Li overlap, review effect shared under "complete", level type shared, Li overlap 0; `run.R` checks the sheet spreads against P5. An independent regeneration in `crosscheck.R` was not added | neutral |
| Cheap `qtp_check()` flags left out (validity #10) | Dependence family added and reported; tails and scale_bounds decide as K3 (paired rise); every calibration and tau flag recorded | harder |
| Reference forecaster not measured (validity #11) | M7 (reference coverage of rows with skill) deciding; coverage of other rows of level labels reported | harder |
| Rule-5 rerun would stop at gates (validity #12; decision rule #14) | Sheet constants block in `run.R`, `--mode=constants`, following sim3 N1 option b; scope sentence in P2, P12 and the W line | neutral |
| Precision not given per measure (validity #13) | P9 per measure, with the bands where PASS is attainable | neutral |
| W practically unreachable (validity #14; decision rule #9; code #13) | Stated in P8 and P9 | neutral |
| PastBeh truth rests on k = 2 (validity #15) | Stated in P14; per-label results printed | neutral |
| No frozen fallback size (validity #16; code #8) | The run is completed at full size whatever time it takes (P13, FREEZE.md) | neutral |
| crosscheck.R stops on one failed program (decision rule #2; code #2) | Failed programs keep block, number and procedure; both scripts drop or align them; known-answer case F | neutral |
| Rule 3 silent on C to U; FREEZE sections contradict (decision rule #3) | Rule 3 read in P2: an easier amendment after numbers can never change C to U or W, nor U to W; FREEZE.md rewritten | harder |
| P12 prescribes action on the sheet; C claims too much (decision rule #6; decision rule #15) | P12 rewritten: records only; options moved to a note; W and C texts given their scope | neutral |
| Reseed not checked (decision rule #7) | `verdict.R` and `crosscheck.R` check `--reseeded` against `g4-failed.txt`, G4 on seed set 1, and unlisted seed-set-2 units | neutral |
| Code error after the run; crosscheck output before the verdict (decision rule #8) | P10: no record, new freeze, rule 3; `crosscheck.csv` counted as run output | neutral |
| U not attributed (decision rule #9) | `verdict.R` says whether U comes from L, the comparators, K2 or K3, or a control | neutral |
| Failed programs dropped silently (decision rule #10; code #5) | Counted both ways (SIM-012); separate error handlers for fast path, fits and checks | harder |
| AF (ii) uses the SE of the raw difference (decision rule #12) | Distance computed per block, with its own Monte Carlo SE | neutral |
| Complete dependence conditions on part of the tests (decision rule #13; code #1) | Benchmark sources' other rows drawn given the benchmark estimates (P4.5). The proposed oracle-M6 gate was not added (reported instead), because a gate that the clustered SE itself could fail would turn a finding into no record | neutral |
| Temporary files under C:/Users (code #3) | Hashes in memory; every script refuses a session folder under C:/Users; TMPDIR, TMP and TEMP set in every command | neutral |
| G7 failure counted as an ordinary failure (code #4) | Any "gate G7" message makes the run INVALID | neutral |
| Non-atomic writes; G5 completeness (code #6) | Temporary name then rename, raw before unit; G5 requires all Part A and Part B rows, program counts and the crosscheck md5 | neutral |
| Run time omitted the `qtp()` fits (code #8) | Restated in P13 | neutral |
| No known-answer test of the rule (code #9) | Eight hand-set fixtures (P11) | neutral |
| crosscheck benchmark rule and scope (code #10) | Earliest-row rule asserted; A and Lsh added to Part A | neutral |
| `--out` unchecked in full mode (code #12) | Full mode writes only under `C:/qtpR-sim/out-sim4/full` | neutral |
| Seeds are consecutive integers under Mersenne-Twister (code #11) | Kept; the reason is stated in P4.7 | neutral |

## 18. Rulings before the run

**When and by whom.** On 2026-12-19, after the freeze of commit 368cbb1 and its decision-log entry (commit cae408d), and before the full run, the session lead made the rulings R1 to R7 under the maintainer's go-ahead ("Let's kkep pushing. I'll follow your defaults or recommendations"; `tools/decisions-v0.1.0.md`, entry of 2026-12-19). At that time no simulated performance number of any compared procedure had been printed or read: the smoke tests print shapes only, and the known-answer fixtures use values set by hand. The real sheet's own figures for L and A (P16: skill, SE, coverage, mean z^2, check flags) were known, and R1 cites two of them. The rulings go to the maintainer for confirmation.

**Why.** The finalizer took every reviewer proposal that made the default harder to keep and refused every one that made it easier, on the ground that easier amendments need a ruling. By its own section 8 ("Foreseeable?"), the result was a rule whose record could be predicted before the run: C through M5 in every cell, and W practically unreachable. A test whose record is known in advance is not a test. The aim of the rulings is a rule under which each of W, C and U is reachable, none can be foreseen from the design or from known numbers of the real sheet, and every deciding measure bears on the question asked (P8 says, family by family, how far this holds). It holds only in part: a C through M6, and through M5s, can be reasoned before the run, because the stated skill SE under L is likely too small (P8). Such a C would be a real finding about scoring levels, so those measures stay deciding; the maintainer confirms the rulings knowing this.

**Direction, and rule 3.** Every ruling except R7 makes the default easier to keep than the first frozen draft; R7 only adds what is printed. Rule 3 speaks of amendments "made after trial numbers were visible", that is, numbers from the simulation. No simulated performance number of a compared procedure had been printed or read when these rulings were made (the real sheet's own figures were known, as above), so rule 3 does not apply to them. To let a reader see both readings, `verdict.R` prints the record of the first frozen draft (the "strict first draft") beside the record.

| Ruling | Change | Reason | Direction |
|---|---|---|---|
| R1 | M5 (L's skill interval against the overall-only skill theta_O) is reported, not deciding. M5s and M6 stay deciding | L and O average different rows, so their expected skills differ even when every level is an exact test (spread 0, overlap 0). On the real sheet, L and option c2 (A) already differ (-.0231 against -.0207; O itself cannot be computed on the real sheet, because McEachan and Li print no overall estimate that the sheet could hold). A miss says that the two procedures report different quantities; it does not say that L's coverage or stated uncertainty is wrong. M5s (shadow target, same rows) and M6 carry that question | easier |
| R2 | Deciding spreads are 0, .04 and "sheet". The uniform spreads .08 and .16 are run and classified as before and printed as a sensitivity map, never deciding | The question is about this sheet. "Sheet" cells give every group the spread its own printed levels show (up to .1591). The stated rule: a uniform spread decides only if it is 0 (the condition in which levels are exact tests, where the check arm runs) or lies inside the Q-profile 95% interval of the pooled common spread of the sheet's printed levels. Recomputed by `spread-interval.R` (P5): PM .0490, interval .0354 to .0670. .04 lies inside; .08 and .16, applied to all 18 groups, lie above | easier |
| R3 | McEachan's overlap is 0 in every cell, as Li's already is; the overlap factor (0, .5, .9) applies to Somoray only. `run.R` (generator and the check of the sheet spreads), `crosscheck.R` (the overall SE of Part A), the "sheet" spread table, gate G4's expectation for the McEachan pair (`verdict.R`) and the text changed accordingly; cell numbering and count did not | All 50 McEachan level rows are behaviour types (`data-raw/tpb-moderator-levels.csv`), which split the studies into separate sets. The repository records the sharing in `tools/data-design-22.md`, item 1, McEachan et al. (2011): "The levels cover 207 of 237 tests and five papers count under two types (p. 8)". No PDF was opened for this ruling | easier |
| R4 | K2 and K3 (paired rises in the tau, tails and scale_bounds warnings) are reported with their Monte Carlo SEs, not deciding | The repository holds no bound with a warrant for them; the tau checks are notes by decision; and a check that cannot run on the 2 or 3 rows a label has under O can run on the rows it has under L, so a rise is expected by construction | easier |
| R5 | Two tiers. Tier 1 (W and C rest on them): L's M1, M3 (pooled), M4, M5s, M6, M7 in each deciding level cell; M1, M3, M4, M6, M7 in cell K. Screens (can give C; W does not rest on them): L's M2[label] and M3[label] in the deciding cells and cell K, and K1 in the check cells. K1 of L is an AF only where L's M1 is not FAIL | The tier-1 measures bear directly on the question and can be resolved at the run's size (P9); the per-label measures often cannot. A failure in one label still gives C. A warning about a real coverage failure is a correct warning | easier |
| R6 | AF: (i) or (ii) of step 2 on tier 1 or a screen, in a deciding cell; (iii) dropped. C: at least one AF. W: no AF, every tier-1 measure of L PASSes in every deciding cell and cell K, and no control failed; W no longer needs O's or A's measures to pass outside the controls, nor the screens to be resolved. U: otherwise, with its source named (tier 1 unresolved; tier 1 failing as much as the comparator; a failed control). Rule 4 is kept by the scope statement of W and the list "no warrant for this measure". Gates, controls, the classification at 3 Monte Carlo SEs, the both-ways counting of failed programs and INVALID are unchanged | Makes W reachable without making it a statement about measures that the run cannot resolve: those are named, not hidden | easier |
| R7 | Printed beside the record, never deciding: the strict first draft's record; the per-family records; the record with spread .08 added, and with .08 and .16 added; and everything printed before | So that a reader sees both readings and what the easier rule changed | neither |

Section 17 lists the reviewers' proposals and the finalizer's choices before these rulings. Four of the choices recorded there as "not adopted without a ruling" (M5 report-only; .16 report-only; K2 report-only; McEachan's overlap at 0) and one recorded as "not adopted" (K1 of L as AF only where its coverage passes) are now taken by R1 to R5.

**After two reviews of the rulings (settler, 2026-12-19, before the full run).** Two reviewers checked the rulings as applied. No ruling was undone and none was added; the rule, the tiers, the deciding cells and the bands are as above. The changes:

| Change | Reason | Direction |
|---|---|---|
| P8 "Foreseeable?" rewritten for M6, M5s, the controls and reachability: a C through M6, and through M5s, is the likeliest record of those families, and W is practically unreachable; the family whose class cannot be foreseen is coverage | A reviewer showed from the design (few effective clusters under L), from the real sheet's G1 figures and from REV-056 section 9 that the first account ("not predictable") was wrong. The rule was not changed: M6 and M5s bear directly on the question (is the stated uncertainty honest when levels are scored?), and a C through them would be a real finding about scoring levels, not an artefact. Demoting them would hide that harm | neutral (text) |
| "No performance number" corrected to "no simulated performance number" in the header, P2 rule 3, this section, FREEZE.md and the decision log; the real sheet's figures for L and A were known and are cited by R1 | The earlier sentence was false as written; rule 3 speaks of simulation numbers, so its conclusion stands | neutral (text) |
| P8 step 2 states that failed programs are left out of the per-block distance of (ii) | The code did this and the text did not say so | neutral (text) |
| P12: the W scope reads "every overlap of Somoray, with McEachan and Li at overlap 0"; a screen listed as FAIL is named as a known failure not attributed to the levels; the U source reads "FAILs without an attributable failure (the comparator also fails or is unresolved, and the gap is not resolved)" | After R3 the run draws no McEachan overlap above 0 (rule 4); the old U wording claimed "fails as much" where that is not shown | neutral (text and printing) |
| `verdict.R` prints, beside M5s, L's mean skill minus Lsh's in units of L's mean SE and of its within-block SD; the per-family line for K1 prints "AF" or "no AF" instead of W, C or U; comments mark the lists kept only for the strict first draft | Reported only; lets a reader tell a shift from an understated SE, and stops a screen family's line reading as a warrant | neutral (printing) |

Not adopted: moving Part B of the cross-check from cell 23 (spread .08) to a deciding cell. Part B checks the computation, not the decision, and `crosscheck.R` may change only where a ruling requires it.

For the maintainer, in confirming R1 to R7: under the present rule the likeliest record is C, through M6 and M5s, because the stated skill SE under L is likely too small; the coverage family alone is the part whose class cannot be foreseen. `verdict.R` prints each family's record and the SE ratios beside the record.
