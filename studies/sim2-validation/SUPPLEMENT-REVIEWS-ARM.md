# Supplementary analysis: the reviews arm (rv2b, rv2c) · 2026-12-05

This note fixes the plan of the reviews arm before its full run. The arm is a **supplementary analysis** of the validation simulation. It is not part of the confirmatory results of [PROTOCOL-AMENDMENT.md](PROTOCOL-AMENDMENT.md) (amendment, section 4.6, "Reporting").

## 1. Status and timing

- **One freeze, two tags.** The amendment and this note were frozen together, on 2026-12-05, at one commit that carries two tags: `sim2-validation-2026-12-05` (core run) and `sim2-reviews-2026-12-05` (this arm). The tags were pushed before any confirmatory run. Nothing was frozen or deposited before them.
- **Before the freeze the arm could not run.** In development commit a8b5eb3 its pre-dispatch check stopped every run (section 5). The arm was made to work on 2026-12-05, before the freeze. That work changed:
  - in this folder: the arm's code (`R/reviews.R`); its section of `report.R`, plus four shared parts of `report.R` that serve only the arm (sourcing `R/reviews.R`, checks of rv2b/rv2c cell files, four expected-warning categories that only `qtp_reviews()` emits, and the arm's timing rows); its tests (`tests/check-extension.R`: section 8, and sourcing `R/reviews.R`); `config/smoke.R` (200 null draws; section 5) and a comment in `config/full.R`; and the runner (`run-sim.ps1`; `run-all.R`, which now passes `--study` on; and `run.R`, which now runs the arm only when it is named in `--study` with `--reviews yes`, replacing the run condition worded in amendment section 4.6); and the arm's documentation in `README.md` and this note;
  - in qtpR: `qtp_progress()` (`NA` for a statistic whose null draws do not vary; section 5), `qtp_reviews()` (the fit keeps the effect rows of its samples sheet as `fit$sheet`), `qtp_check()` (checks of review fits), `qtp_diagnostics()` (a source counts as repeated only when it contributes several distinct estimates, or the same estimate twice under one commitment) and the new `qtp_versions()`.
- **The core studies.** Their code in this folder (2a, 2b, 2bh, 2c) was not changed. The qtpR functions they call (`qtp()`, `qtp_compare()`, `qtp_tau()`, `qtp_trajectory()`, `qtp_accuracy()`, `qtp_score()`) were not changed either, except that `qtp()` takes its "repeated sources" warning from `qtp_diagnostics()`. The development runs raised that warning in no core program. `PROTOCOL-AMENDMENT.md` was changed only in names (folders, runner, tags) and in wording that named no study outcome.
- **Order.** The supplementary run is made after the core run, with `run-sim.ps1 -Stage reviews -Frozen`, into its own folders (`C:\qtpR-sim\out-reviews`).
- No core outcome table (2a, 2b, 2bh, 2c) was looked at while this arm was developed.
- The development runs used development seeds only. Their results are disclosed in section 6. The decision rules in section 4 were written after those runs.

## 2. What the arm validates

qtpR's checkpoint mode, on programs whose truth is known:

- `qtp_reviews()`: it scores every sample against every review (checkpoint) of its relation, with a cumulative reference forecaster;
- `qtp_progress()`: it tests whether later checkpoints forecast new samples better than earlier ones, and better than the reference, beyond what their precision explains.

The questions:

1. **Software.** Does `qtp_reviews()` compute what its documentation says, on every simulated program? (The invariants of section 3.3.)
2. **Validity.** When the effect is stable, do `qtp_progress()`'s stable-effect test and change test reject at their nominal rate? Does its conditional gain test hold its size when the two values compared are fixed?
3. **Power.** When the effect drifts, when the founding samples are biased, or when a revision really improves, do these tests detect it?

## 3. Design

### 3.1 rv2b: the first programs of every 2b cell

- **Programs.** The first 10 evaluation programs of each of the 960 cells of study 2b (9,600 programs), regenerated from the 2b evaluation streams. The arm consumes no extra random numbers, so these are the same programs that the core run scores.
- **Review sheets.** Every checkpoint meta-analysis becomes a review (published DL estimate, SE, tau and k; its members listed in `pooled_in`). Every D2 accommodation becomes a review: its members are the samples it pooled, and its k and tau are recomputed from them. Every theory commitment becomes a theory row. Each sample is its own paper.
- **Fit.** `qtp_reviews(holdout = "after_cutoff", tau = "relation", reference = "cumulative", paper_cor = 0)`.
- **Tests.** `qtp_progress(pairs = "successive", draws = 200)`, with seed b for program b.

### 3.2 rv2c: replicates of every 2c cell

- **Replicates.** The first 100 replicates of each of the 54 cells of study 2c (5,400 replicates), from the 2c streams.
- **Sheets.** Per relation, the old and the new theory value are theory rows with SE 0, dated 1988 and 1989. The samples are dated 1990 and later.
- **Tests.** The same fit and `qtp_progress()` call as rv2b.
- **Which test.** For two fixed values, equal expected loss is the null of the conditional gain test (`crps_gain_p`, `log_gain_p`). Lateral revisions satisfy that null; improving ones are its alternative.
- **Why not the stable-effect test.** The stable-effect test (`p_stable_*`) has a different null: both values equal the stable effect. With SE 0, its null distribution is a point mass at a gain of 0, so it is not a test of anything. Development builds returned its minimum, 2/201, whenever the observed gain was not 0. The pinned build returns `NA` for such statistics, and its print says why (section 5). Its rate in `rv2c-rejection.csv` therefore has 0 tests. It is not used in rv2c.

### 3.3 Invariants checked on every program

These are computed by `R/reviews.R`. `run.R` stops before dispatch if one fails on its check programs. `report.R` refuses to tabulate an arm if one fails in any of its programs, and a failure in either arm stops the report (exit status 1). The tolerance is 1e-9.

1. **Fallback agreement.** On the samples scored by both methods, the reference (`ref_delta`, `ref_delta_se`, `ref_crps`, `ref_log_score`) and tau equal those of the study-level `qtp()` fallback. The fallback is `qtp()` on sample rows, scored against the commitment in force, with holdout "later".
   - In this design every sample is its own paper and `paper_cor = 0`. `qtp_reviews()`' reference pools earlier samples of other papers, so it is then the same pool as `qtp()`'s, with the same tau.
   - When papers contribute several samples, or `paper_cor > 0`, the two references differ by design. Exact equality is then not expected.
2. **Brute force.** `qtp_reviews()`' cumulative reference is recomputed by a direct loop over its own samples table: its mean, its SD, and the normal CRPS and log score of every row with `ref_status == "ok"`.
3. **Theory rows.** Their `crps`, `log_score` and `z` equal the fallback's.
4. **Statuses.**
   - Every sample the fallback scores is scored by `qtp_reviews()`.
   - The samples only `qtp_reviews()` scores are exactly the samples dated L_c < t ≤ T_c of the review in force that it did not pool: none outside that window, none missing, none extra.
   - Shared rows have the same anchor year.
5. **rv2c.** `qtp_progress()`' conditional gain test equals a direct recomputation: closed-form scores, SE clustered by paper, t on G − 1 df.

On benchmark rows the commitment SD differs by design (published-SE variance against stated SE). That difference is reported (`rv_benchmark_sd_meandiff`), not tested.

### 3.4 Sizes, MC SEs and run time

- **Sizes.** Those of the amendment, section 7: 10 programs per 2b cell, 100 replicates per 2c cell, with 200 null draws (`config/full.R`).
- **Size of the draw-based tests.** With 200 draws, the attainable size of `p_stable_* ≤ .05` is 10/201 = .0498.
- **Projected MC SEs.** Rejection rates are clustered by program (rv2b) or replicate (rv2c). From the development runs:

| Rate | Projected MC SE |
|---|---|
| rv2b, review pairs, pooled over the six null scenarios (≈ 300,000 tests from 5,760 programs) | ≈ .0005 |
| rv2b, review pairs, one scenario (960 programs) | .0010–.0016 under the null; .003–.005 under drift |
| rv2c, lateral, pooled (27 cells × 100 replicates × 4–16 relations = 25,200 tests) | ≈ .0013 |
| rv2c, lateral, one cell (400–1,600 tests) | .005–.011 |

- **Run time.** Per rv2b program: 5.7 s in one idle process, and 8.6 s in the smoke run on 10 workers of a fully loaded machine. Per rv2c replicate: 1.5–1.6 s. Projected supplementary run on 10 workers: **1.5–2.3 h (rv2b) + 0.2 h (rv2c)**, within the 6 h budget. The sizes are therefore not reduced.

## 4. Outcomes and decision rules (fixed before the full run)

All rates are two-sided at α = .05. Liberal band: [.025, .075] (Bradley, 1978). Null scenarios of rv2b: M, M_scope, P1, P2, S2, D3, whose mean effects are constant and whose samples are unbiased. Non-null: S1 (inflated founding samples) and P3, D1, D2 (drift).

| # | Outcome (table in `tables/`) | Decision rule |
|---|---|---|
| R0 | Invariants and errors (`rv2b-agreement.csv`, `rv2c-agreement.csv`) | **Software validated** only if no invariant of section 3.3 fails and `qtp_progress()` raises no error, in any program. Otherwise the failure is reported as a qtpR defect, with the program's cell and seed, and R1–R5 are not interpreted. |
| R1 | rv2b stable-effect test, successive review pairs, pooled over the null scenarios (`p_stable_crps`; `rv2b-rejection.csv`). **Primary.** | **Valid** if the rate lies in [.025, .075]. It is also reported against its attainable size .0498, with its MC SE. Per null scenario and per factor level (`rv2b-rejection-null-by-factor.csv`): reported. A level outside the band is reported as a limitation. |
| R2 | rv2b, same test, per non-null scenario | **Detects** the departure if the rate exceeds the pooled null rate by more than 3 combined MC SEs. Reported per scenario. |
| R3 | rv2b secondary tests: `p_stable_log`, change test `change_p`, checkpoint vs reference (`$reviews`), relation-level pooled test (`$relations`) | The same rules as R1 and R2, each on its own. |
| R4 | rv2c conditional gain test, lateral cells pooled (`crps_gain_p`; `rv2c-rejection.csv`). **Primary for rv2c.** | **Valid** if the rate lies in [.025, .075]. By overlap, number of relations and cell: reported (`rv2c-rejection-by-cell.csv`). `log_gain_p`: the same rule, secondary. |
| R5 | rv2c, improving cells | **Has power** if the rate exceeds the lateral rate by more than 3 combined MC SEs. Reported by relations and by checkpoints per relation. |
| E1 | rv2b conditional gain test (`crps_gain_p`) under the null scenarios | Descriptive. qtpR's documentation says this test "rejects often under a stable effect when the later checkpoint is more precise", and the arm measures how often. |

**Interpretation.**
- If R0, R1 and R4 pass, the checkpoint-mode procedure is fit for use in qtpR's worked examples and documented procedure: the stable-effect test for review sequences, and the conditional gain test for fixed (theory) values.
- If R1 or R4 fails, the results report the failure, and qtpR's documentation stops presenting that test as a test of progress.

## 5. Development history (what was wrong in commit a8b5eb3)

1. **The pre-dispatch check compared the wrong quantity.** In commit a8b5eb3 it stopped every run with "qtp_reviews() disagrees with the fallback on shared rows (reference 0.0906, theory 0)".
   - The cause was an arithmetic error in the extension, not in qtpR. The fallback's reference CRPS was reconstructed as `crps − skill_crps`. Since `skill_crps = ref_crps − crps`, it is `crps + skill_crps`.
   - With the fallback's own `ref_*` columns compared directly, the two references agree to 1e-15 on every shared row.
   - The hypothesis that they differ by design (paper exclusion, `paper_cor`) does not apply here, because each sample is its own paper and `paper_cor = 0`. The check now compares the columns directly and adds invariants 2–5.
2. **Accommodation membership was lost.** In D2, a sample pooled by several accommodations kept only its first checkpoint and its last accommodation in `pooled_in`. `qtp_reviews()` then saw partial membership, and the warnings showed "N review(s) have no members in the data" and "Partial coverage".
   - Fixed: memberships now accumulate.
   - Accommodations now carry the k and tau of the DL pool they are.
   - `as_review_sheets()` now stops if any checkpoint's members disagree with `pooled_in`.
3. **Cell files.** They stored whole `qtp_progress()` objects, including the per-sample gains (about 2,000 rows per program). They now store the `pairs`, `reviews`, `relations` and `settings` tables.
4. **`report.R`.** It now tabulates the rejection rates of section 4 with clustered MC SEs and refuses on invariant failures. The smoke configuration now uses 200 draws: with 50, `p_stable ≤ .05` has size .039, and with the check configuration's 20 draws it cannot reject at all.
5. **The package (qtpR).** `qtp_progress()` returned the minimum p-value, 2/(draws + 1), for the stable-effect test of two SE-0 theory values whenever their gain was not 0, because its null distribution is then a single point. It now returns `NA` for any statistic whose null draws do not vary (with more than one draw), and its print says why. `report.R` stops if an rv2c theory pair has a stable-effect p-value.

## 6. Development runs (development seeds; disclosed)

All runs below used the pinned build of development commit a8b5eb3 (qtpR 0.0.1.9006, installed code verified equal to the commit), on 2026-12-05. The logs of the check and smoke runs record that commit as 7cb45e2: the repository history was reworded on 2026-12-05 without changing any package code (`R/` is identical in every commit), and that changed every commit ID. The rv2c-only run records no commit. The `run-sim.ps1` run was made from a local snapshot commit, 66e2f13, a child of 7cb45e2 that is not in this repository and differs from it only under `studies/` (the same `R/` tree and code fingerprint, af7050bc); its logs record that commit. Where the development logs name this folder, they use its earlier name; the runner's earlier name appears in none of them. The runs used the arm's code as fixed in section 5 items 1–4. They are development evidence only: the frozen commit also contains the qtpR changes of section 1. Before the full run, `run-sim.ps1 -Stage reviews-dev` is run again on the frozen build, and its results are reported with the full run.

| Run | Seeds | Result |
|---|---|---|
| check (rv2b 10 cells × 1, rv2c 2 cells × 2) | offset 50000 | invariants hold; no errors |
| smoke (rv2b 960 × 1, rv2c 54 × 3) | offset 20000 | 960 programs: 328,704 rows agree with the fallback, 1,680,066 reference rows agree with brute force, 127,897 theory rows agree (max difference 1.6e-14); no invariant failure; no `qtp_progress()` error |
| rv2c only (54 × 20, outside `run.R`) | offset 60000 | conditional test equal to the direct recomputation in all 1,080 replicates |
| `run-sim.ps1 -Stage reviews-dev`, from a clean clone of a tagged snapshot of this folder | offsets 50000 and 20000 | the same results as the check and smoke rows above, identical to the last digit; 0.2 h in all |

Rejection rates observed in these development runs (MC SE in parentheses):

| Test | Null | Non-null |
|---|---|---|
| rv2b `p_stable_crps`, review pairs | pooled null scenarios .0479 (.0015) | S1 .130 (.008); P3 .294 (.011); D1 .293 (.011); D2 .455 (.016) |
| rv2b `change_p` | .0465 (.0012) | S1 .090; D2 .159; D1 .042 and P3 .041 (the change test has little power under smooth drift, as documented) |
| rv2b checkpoint vs reference `p_stable_crps` | .0467 (.0014) | S1 .157; P3 .484; D1 .482; D2 .583 |
| rv2b relation-level `p_stable_crps` | .0461 (.0031) | S1 .517; P3 .601; D1 .599; D2 .712 |
| rv2b `crps_gain_p` (descriptive outcome E1) | pooled null scenarios .189 (.004) | D1 .764; D2 .780; P3 .755; S1 .333 |
| rv2c `crps_gain_p` | lateral .0516 (.0076) in smoke; .0472 (.0030) in the 20-replicate run | improving .869 (.021) in smoke; .883 (.008) in the 20-replicate run |
| rv2c `log_gain_p` | lateral .0569 (.0079); .0446 (.0029) | improving .876; .890 |

The null rate of the rv2b stable-effect test stayed within .043–.051 in every null scenario and every level of every factor (founder, magnitude, precision, tau, late_freq, overlap).

## 7. Known limitations (stated before the full run)

- **The stable-effect test and SE-0 theory values.** `p_stable_*` cannot distinguish lateral from improving theory revisions with SE 0, because its null distribution is then a single point. The development runs showed it returning p = 2/(draws + 1) whenever the gain was not 0. The package now returns `NA` when the null draws of a statistic do not vary, documents why, and points to the conditional test. rv2c checks that `p_stable_crps` is `NA` for every SE-0 theory pair.
- **Plug-in tau.** Each sample is its own paper with `paper_cor = 0`, so the paper-clustering parts of `qtp_reviews()` (same-paper status, `paper_cor` estimation) are not exercised by this arm. They are covered by qtpR's own tests.
- **No retuning.** The arm adds no rule and tunes nothing. Its outcomes are not inputs to any 2b rule.
