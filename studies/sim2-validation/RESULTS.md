# Results: validation simulation, first report (protocol amendment 2026-12-05)

These are the confirmatory results of Studies 2a, 2b, 2bh and 2c, reported in the order of the reporting plan (amendment, section 13). The supplementary reviews arm (`rv2b`, `rv2c`) has its own section at the end.

## The run

- **Build.** The frozen commit 359dedd, named by the tags `sim2-validation-2026-12-05` and `sim2-reviews-2026-12-05`. Both tags were pushed before any confirmatory run.
  - The build was pinned; its installed code equaled its sources (all 263 objects identical). Code fingerprint aaf15703….
  - The dev stage (check and smoke configurations) passed at the same commit: 22 of 22 checks.
- **Full configuration**, run on 2026-12-05 from 13:42 to 19:02 (5.3 h on 9 workers, including 22 minutes for `report.R`). Every cell finished, and `report.R` raised no problem.

  | Study | Cells | Programs (or replicates) |
  |---|---|---|
  | 2a | 144 | 144,000 |
  | 2b | 960 | 576,000 (384,000 evaluation, 192,000 calibration) |
  | 2bh | 384 | 76,800 |
  | 2c | 54 | 54,000 |

- **How this report was made.** `report.R` wrote the tables (`results/full/tables`). Then `results/first-report.R` extracted the first report into `results/first-report-core.md`.
  - The extraction rules were fixed on 2026-12-05, before any confirmatory result existed. Before that, the script was only dry-run on development tables, without printing any numbers.
  - Every number below comes from `first-report-core.md`, apart from the corrected metadata-silent table (see "Deviations") and the values listed under "Corrections (2026-12-11)".

## Software validation (sections 5.4 and 8)

- **The fast path equals `qtp()` exactly** in every program checked on both paths: 7,200 (2a), 24,000 (2b) and 1,920 (2bh). The largest absolute difference is 0, and the missing-value patterns are identical.
- **Every warning falls in an expected category.** `report.R` refused nothing.
- **Scope (section 8).** Covered: `founder = "provided"` (plus `"earliest"` on benchmark-only data), `tau = "relation"` and `reference = "cumulative"`. Not checked: other options of `qtp()` and the plotting and reporting functions. `qtp_reviews()` / `qtp_progress()` are checked only by the reviews arm.

## 2a. Constant accuracy: does per-test HQ decline anyway?

**Yes, in most programs, whatever the holdout.** Under constant true accuracy, mean per-test HQ in the first two scored periods exceeds its mean in periods 5–6 in this share of programs (MCSE ≤ .003):

| Holdout | Precise founder | Imprecise founder | Inflated founder |
|---|---|---|---|
| none | .856 | .871 | .992 |
| source / later | .841 | .845 | .890 |
| study level (first seen) | .848 | .847 | .820 |

- **Excess over the coin-flip null of .5:** +.32 to +.49.
- **Artifact-free cells as reference** (constant truth, precise founder, core scope, constant precision, no overlap): .56 (holdout none) and .51 (source, later, study level).
- **No holdout removes the decline.** Holdouts `source` and `later` reduce it mainly for inflated founders (.99 → .89), and only slightly for precise (.86 → .84) and imprecise founders (.87 → .84).
- **Within relations, the decline shrinks but stays** (relation fixed effects, so changes in composition cannot cause it): .68–.74 for precise and imprecise founders, .98 for inflated founders at holdout none, .78 under source and later. Composition explains part of the decline, not all of it.
- **V12's "maturing" label under constant accuracy:** .036–.064 for precise and imprecise founders, and .058–.117 for inflated ones. The artifact-free reference is .12–.13.
- **Founder share of TQ under constant accuracy:** .158 overall (.139 precise, .142 imprecise, .195 inflated).
- **The precision manipulation worked.**
  - The checkpoint SE is .045 in period 1 on both precision paths. From period 2 it stays near .038 when precision is constant, and it rises to .160 by period 6 when precision declines.
  - The Wald-zone share reaches .47 at meta level and .74 at study level by period 6.

Which mechanisms produce the decline, factor by factor, is in the full factor table (`results/full/tables/2a-decline.csv`). The first report gives founder and holdout only.

## 2b. Recovering the generative classes

**Main set** (`2b-recall.csv`; 384,000 evaluation programs). BA's MCSE is ≤ .0006 for every rule. Chance BA is .25 for four classes and .333 collapsed.

| Rule | Progressive | Maturing | Stagnant | Degenerative | BA | Macro-F1 | Collapsed BA |
|---|---|---|---|---|---|---|---|
| Legacy (≥ .90 of cumulative-TQ transitions nondecreasing) | .956 | 0 | 0 | 0 | .239 | .117 | .319 |
| V12 Table 1 | .500 | .041 | .076 | .009 | .156 | .190 | .197 |
| Fresh-sample MAE comparator | .230 | .057 | .709 | .944 | .485 | .428 | .664 |
| Metadata-only baseline | 1 | 1 | 0 | .333 | .583 | .482 | .694 |
| Accuracy core, no metadata | 0 | .820 | .680 | .633 | .533 | .493 | .497 |
| **Accuracy core, bias variant, a priori (primary)** | .958 | .820 | .680 | .938 | **.849** | .863 | .918 |
| Accuracy core, meta variant, a priori | .842 | .834 | .697 | .913 | .821 | .833 | .852 |
| Accuracy core, tuned (**best case**) | .940 | .866 | .889 | .871 | .891 | .890 | .921 |

What this shows:

- **The legacy rule does not track the classes.** It labels 79–99% of every class progressive (95.6% of truly progressive programs, but also 98.8% of maturing ones), and its BA is at chance.
- **The V12 operationalization is below chance.** It leaves 69% of programs unclassified.
- **The primary accuracy-core rule recovers the classes well (BA .849).**
  - **Its progressive recall depends on provenance metadata.** Without metadata the decision list cannot label a program progressive, by construction.
  - **Its maturing and stagnant recall come from accuracy alone:** they are the same with and without metadata.
  - **Its main confusions:** 20% of stagnant programs are labeled maturing, and 9% of maturing programs degenerative.

**Held-out scenarios** (2bh: P4, S3, D4, M2; 76,800 programs; no rule result for them was seen before the confirmatory run):
- **Accuracy core, a priori:** BA .886 (bias variant) and .953 (meta variant).
- **Tuned best case:** .892.
- **Other rules:** legacy .213, V12 .438, comparator .664, metadata-only .500.

**Metadata-silent subset** (M, M_scope, S1, D1, D2: no prospective content, so only accuracy can decide). This is the corrected table; see "Deviations". Chance BA is .333.
- **Accuracy core, a priori (bias variant):** BA .779, with recall maturing .820, stagnant .610 and degenerative .906. It is identical to the no-metadata variant, as it should be here.
- **Meta variant:** .710. **Tuned best case:** .839.
- **Comparator:** .588. Its maturing recall is .057, because the crosswalk cannot produce the maturing class (section 9, item 2).
- **Metadata-only baseline:** .333 (it labels every program maturing).
- **Legacy rule:** 0; it labels 93% of these programs progressive. **V12:** .020; it leaves 85% unclassified.

**Rank reversals (critique A).** Within matched founder × precision × τ × frequency × overlap sets, how often does a measure rank a large-magnitude program that is not progressive above a small-magnitude progressive one?

| Measure | Stagnant above progressive | Degenerative above progressive |
|---|---|---|
| Meta-level HQ | .999 | .961 |
| Study-level HQ | .987 | .882 |
| Study-level CRPS | .014 | .010 |
| Study-level CRPS skill | .018 | .048 |

**HQ ranks programs by effect magnitude, not by accuracy. CRPS and skill do not.** All MCSEs are ≤ .001, over 48 matched sets.

## 2c. Revision tests: type I error by clustering choice under overlap

These are lateral revisions, so the null holds. Rejection is at two-sided .05, with t critical values on G − 1 df (MCSE ≈ .002–.005).

| Gain | Clustering | Overlap 0 | .5 | .8 |
|---|---|---|---|---|
| CRPS | meta level, by relation | .049 | .051 | .053 |
| CRPS | study level, by relation | .051 | .052 | .051 |
| CRPS | study level, by sample | .050 | .055 | .052 |
| CRPS | meta level, by row | .052 | .187 | .315 |
| CRPS | meta level, by source | .053 | .188 | .377 |
| Log score | study level, by sample | .056 | .068 | .070 |

- **Valid under overlap:** clustering by relation (either level) or by sample (study level).
- **Valid only without overlap:** clustering checkpoint rows by row or by source. At overlap .8, the rate reaches .32–.38.
- **Use t critical values:** normal critical values with relation clusters double the rate (about .10).
- **The squared-error gain behaves like the CRPS gain.** The log-score gain is slightly liberal with sample clusters (up to .070 at overlap .8).

Power for improving revisions is in `results/full/tables/2c-summary.csv` (full report).

## Deviations and known table defects (amendment, section 12)

All three were found on 2026-12-05 by reading the frozen `report.R`, while the full run was under way and before any confirmatory table existed. The frozen code and its outputs are unchanged.

1. **`2b-metadata-silent.csv` is wrong and is replaced.**
   - **The defect.** `report.R` calls `recall_rows()` with three classes, but the label codes index all five labels, so every label is shifted by one class.
   - **The replacement.** [deviations/metadata-silent-2026-12-05.R](deviations/metadata-silent-2026-12-05.R) rebuilds the same labels from the cell files and the frozen helper code. It first checks the rebuild: all 84 rows of `2b-recall.csv` are reproduced, with a largest difference of 4e-16.
   - **The corrected table** ([results/2b-metadata-silent-corrected.csv](results/2b-metadata-silent-corrected.csv)):
     - recall per true class with equal cell weights;
     - BA and macro-F1 over the three classes from the pooled confusion matrix, as `recall_rows()` computes them;
     - labels outside the three classes counted as errors.
2. **`2b-crps-scale.csv` has no measure column.** Each scenario × τ × precision group has four rows, always in this order: `study_crps_mean`, `study_mean_z2`, `study_skill_crps`, `study_hq_mean`.
3. **In `2c-rejection.csv`, `mean_gain` is the mean CRPS gain on every row**, including the log-score and squared-error rows. The rejection rates are correct.

## Corrections (2026-12-11)

A check of every number against the full-precision tables in `results/full/tables` found the following. No table, script or conclusion changed. Four British spellings were also made American.
- **Rounded twice.** `first-report-core.md` prints four decimals, and these values were rounded again from them. Rounded once from the tables:
  - founder share of TQ: .158, not .159 (`2a-decline.csv`);
  - V12 Table 1: BA .156, not .157, and degenerative recall .009, not .010 (`2b-recall.csv`);
  - study-level CRPS skill, degenerative above progressive: .048, not .049 (`2b-magnitude-rank-reversal.csv`);
  - BA's MCSE: up to .00052 (accuracy core, a priori), so the bound is .0006, not .0005.
- **Wording.**
  - The legacy rule's label now says what it does: the share of nondecreasing cumulative-TQ transitions is at least .90.
  - The `source` and `later` holdouts also reduce the decline slightly for precise and imprecise founders, not only for inflated ones.
  - The checkpoint SE is .045 in period 1 on both precision paths; "stays near .038" holds from period 2.
  - Scope: other options of `qtp()` and the plotting and reporting functions were not checked at all; the reviews arm checks only `qtp_reviews()` and `qtp_progress()` (amendment, section 8).
  - The held-out scenarios existed during development as code checks; what was not seen before the confirmatory run is any rule result for them (amendment, section 6).

The rerun of [deviations/metadata-silent-2026-12-05.R](deviations/metadata-silent-2026-12-05.R) on the frozen run gives a file byte-identical to `results/2b-metadata-silent-corrected.csv`.

## Limits (amendment, section 9)

The eight interpretation limits are quoted in full at the end of `results/first-report-core.md`. Two matter most here:
- **TPB and ITT re-analyses cannot show "progressive" under these definitions**, so a "not progressive" result for them is not evidence against them.
- **Agreement with generatively defined classes in simulation does not establish construct validity in real research programs.**

## Supplementary reviews arm (SUPPLEMENT-REVIEWS-ARM.md)

**The run.** Same frozen build (tag `sim2-reviews-2026-12-05`, commit 359dedd), 2026-12-05.
- **reviews-dev** passed at 19:18.
- **The frozen reviews stage** ran from 19:18 to 21:27: 1,014 cells, with 9,600 rv2b programs and 5,400 rv2c replicates. Every cell finished, and `report.R` refused nothing.

**Evaluation.** `results/first-report.R --only reviews` evaluated the decision rules as written. The output is `results/first-report-reviews.md`, and the tables are in `results/reviews/`.

| Rule | Outcome | Verdict |
|---|---|---|
| R0 invariants and errors | 0 failed invariants in 9,600 programs. 0 `qtp_progress()` errors. The fallback and brute-force references agree to 2e-14. rv2c's conditional test equals a direct recomputation exactly. No row is missing, extra or outside its window. | **PASS** |
| R1 stable-effect test (`p_stable_crps`), successive review pairs, null scenarios pooled (primary) | .0481 (MC SE .0005). The band is [.025, .075] and the attainable size is .0498. No null scenario and none of 13 factor levels falls outside the band. | **PASS** |
| R2 the same test, non-null scenarios | S1 .129, P3 .301, D1 .300, D2 .460. Each exceeds the null rate by more than 3 MC SEs. | detects all four |
| R3 secondary tests, validity | `p_stable_log` .046. Change test .048. Checkpoint vs reference: .046 (CRPS) and .040 (log). Relation-level pooled test: .046 (CRPS) and .042 (log). No scenario or factor level falls outside the band. | **PASS** (all) |
| R3 secondary tests, detection | Every test detects all four non-null scenarios, except the change test. The change test detects S1 (.088) and D2 (.158) but not P3 (.043) or D1 (.042). | reported |
| R4 conditional gain test (`crps_gain_p`), rv2c lateral cells pooled (primary for rv2c) | .0496 (MC SE .0014). By overlap 0, .5 and .8: .049, .049, .051. No cell falls outside the band. `log_gain_p` gives .0500. | **PASS** |
| R5 the same test, improving cells | .888 against .050 lateral. Power holds at 4, 8 and 16 relations and at 3, 6 and 12 checkpoints per relation. `log_gain_p` gives .895. | **has power** |
| E1 conditional gain test on review pairs under a stable effect (descriptive) | .190 (MC SE .001), between .185 and .196 in every null scenario | reported |

**Interpretation that the verdicts select** (supplement, section 4): R0, R1 and R4 pass, so "the checkpoint-mode procedure is fit for use in qtpR's worked examples and documented procedure: the stable-effect test for review sequences, and the conditional gain test for fixed (theory) values."

What this means in practice:
- **For successive reviews, use `qtp_progress()`'s stable-effect test (`p_stable_crps`).** It holds its size under every null scenario and factor level, and it detects inflated founding samples and drift.
- **Do not use the conditional gain test (`crps_gain_p`) for review pairs.** It rejects 19% of review pairs under a stable effect (E1), which confirms the warning in qtpR's documentation. It is valid for fixed theory values (R4).
- **The change test (`change_p`) holds its size, but it does not detect the gradual departures of P3 and D1.** A pooled estimate that does not move is no evidence against drift.

**Notes recorded by the evaluation script.**
- Rates are over non-missing p-values, as `report.R` computes them. A p-value is missing, for example, when its null draws do not vary.
- R3 names the comparisons, not their statistics. So whether the log-score rows of the checkpoint-vs-reference and relation-level tests are rule outcomes is open. Both pass under either reading.
