# Results: validation simulation, first report (protocol amendment 2026-12-05)

These are the confirmatory results of Studies 2a, 2b, 2bh and 2c, reported in the order of the reporting plan (amendment, section 13). The supplementary reviews arm (`rv2b`, `rv2c`) has its own section at the end.

## The run

- **Build.** The frozen commit 359dedd, named by the tags `sim2-validation-2026-12-05` and `sim2-reviews-2026-12-05`. Both tags were pushed before any confirmatory run.
  - The build was pinned; its installed code equalled its sources (all 263 objects identical). Code fingerprint aaf15703….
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
  - Every number below comes from `first-report-core.md`, apart from the corrected metadata-silent table (see "Deviations").

## Software validation (sections 5.4 and 8)

- **The fast path equals `qtp()` exactly** in every program checked on both paths: 7,200 (2a), 24,000 (2b) and 1,920 (2bh). The largest absolute difference is 0, and the missing-value patterns are identical.
- **Every warning falls in an expected category.** `report.R` refused nothing.
- **Scope (section 8).** Covered: `founder = "provided"` (plus `"earliest"` on benchmark-only data), `tau = "relation"` and `reference = "cumulative"`. Other options of `qtp()`, the plotting and reporting functions, and `qtp_reviews()` / `qtp_progress()` are covered only by the reviews arm.

## 2a. Constant accuracy: does per-test HQ decline anyway?

**Yes, in most programs, whatever the holdout.** Under constant true accuracy, mean per-test HQ in the first two scored periods exceeds its mean in periods 5–6 in this share of programs (MCSE ≤ .003):

| Holdout | Precise founder | Imprecise founder | Inflated founder |
|---|---|---|---|
| none | .856 | .871 | .992 |
| source / later | .841 | .845 | .890 |
| study level (first seen) | .848 | .847 | .820 |

- **Excess over the coin-flip null of .5:** +.32 to +.49.
- **Artefact-free cells as reference** (constant truth, precise founder, core scope, constant precision, no overlap): .56 (holdout none) and .51 (source, later, study level).
- **No holdout removes the decline.** Holdouts `source` and `later` reduce it only for inflated founders (.99 → .89).
- **Within relations, the decline shrinks but stays** (relation fixed effects, so changes in composition cannot cause it): .68–.74 for precise and imprecise founders, .98 for inflated founders at holdout none, .78 under source and later. Composition explains part of the decline, not all of it.
- **V12's "maturing" label under constant accuracy:** .036–.064 for precise and imprecise founders, and .058–.117 for inflated ones. The artefact-free reference is .12–.13.
- **Founder share of TQ under constant accuracy:** .159 overall (.139 precise, .142 imprecise, .195 inflated).
- **The precision manipulation worked.**
  - The checkpoint SE stays near .038 when precision is constant, and rises from .045 to .160 by period 6 when it declines.
  - The Wald-zone share reaches .47 at meta level and .74 at study level by period 6.

Which mechanisms produce the decline, factor by factor, is in the full factor table (`results/full/tables/2a-decline.csv`). The first report gives founder and holdout only.

## 2b. Recovering the generative classes

**Main set** (`2b-recall.csv`; 384,000 evaluation programs). BA's MCSE is ≤ .0005 for every rule. Chance BA is .25 for four classes and .333 collapsed.

| Rule | Progressive | Maturing | Stagnant | Degenerative | BA | Macro-F1 | Collapsed BA |
|---|---|---|---|---|---|---|---|
| Legacy (cumulative TQ ≥ .90) | .956 | 0 | 0 | 0 | .239 | .117 | .319 |
| V12 Table 1 | .500 | .041 | .076 | .010 | .157 | .190 | .197 |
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
  - **Its main confusions:** 20% of stagnant programs are labelled maturing, and 9% of maturing programs degenerative.

**Held-out scenarios** (2bh: P4, S3, D4, M2; 76,800 programs; never seen during development):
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
| Study-level CRPS skill | .018 | .049 |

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

## Limits (amendment, section 9)

The eight interpretation limits are quoted in full at the end of `results/first-report-core.md`. Two matter most here:
- **TPB and ITT re-analyses cannot show "progressive" under these definitions**, so a "not progressive" result for them is not evidence against them.
- **Agreement with generatively defined classes in simulation does not establish construct validity in real research programs.**

## Supplementary reviews arm

Pending: the frozen reviews run (`run-sim.ps1 -Stage reviews -Frozen`) is in progress. Its decision rules (R0–R5, E1; SUPPLEMENT-REVIEWS-ARM.md, section 4) will be evaluated by `results/first-report.R --only reviews` and added here.
