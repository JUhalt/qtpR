# ADEMP protocol amendment · Validation simulation (Studies 2a, 2b, 2c)

**Dated 2026-12-05.** This amendment extends `studies/sim1-trajectory-labels/PROTOCOL.md`, which remains in force for the original pilot and factorial.

**It is a draft until it is frozen** (section 12): committed, tagged and pushed, or deposited with an OSF timestamp, before the confirmatory run (`run.R --config full`).

**It was written after development runs whose outputs were seen.** Section 11 lists them, together with every change made after output had been seen.

**What it does not disclose: the confirmatory seed streams.** These were used by no run before this text: bases 371000–375000, seed offset 0.

---

## 1. Relation to PROTOCOL.md

| Item | Status | Detail |
|---|---|---|
| Original pilot and 256-cell factorial, their seeds (270000 + cell) and rules | **unchanged** | Not rerun here |
| Experimental unit = program; cell means, SD/√B, label rates, binomial MCSE; equal cell weights; MCSE of summaries √(Σ p(1−p)/B)/n_cells | **unchanged** | Section 7 |
| Rules compared on the same program draws | **unchanged** | Every rule sees the same evaluation programs |
| Results conditional on the designs; no claim of real-world construct validity | **unchanged** | Section 9 |
| Archive of configurations, seed mapping, output tables, session information | **unchanged, extended** | Every cell file also stores: configuration, seed offset, seeds, commit SHA, md5 of qtpR's `R/` sources, a fingerprint of the installed code, and an md5 of the extension code |
| Signed HQ, scaled scores, log BF, MAE | **unchanged** | As computed by qtpR (`qtp_score()`) |
| Legacy rule: share of nondecreasing cumulative-TQ transitions between periods (5 transitions, zero = flat), ≥ .90 indicator | **unchanged** | Primary legacy rule (4.1), applied under holdout "none" (primary) and "source" and "later" (secondary) |
| Legacy variant: year-to-year transitions of `qtp_trajectory()` with "< .50 → degenerative" | **new (secondary)** | 4.1 |
| V12 Table 1 operationalization (`validation.R::v12_rule()`), h ∈ {.0025, .005, .01}, crosswalk to the four names | **unchanged** | 4.2 |
| V12: annual TQ divided by the baseline relations | **modified** | Divided by the 6 core relations (the extension has 6, the factorial 8) |
| V12: early window periods 1–2 | **modified** | The first two periods with scored rows. This is identical to `v12_rule()` when they are periods 1–2 (tested). Under "source" and "later", benchmark programs lose period 1, so their window is periods 2–3, while theory programs keep periods 1–2. |
| Comparator thresholds .03 / .025 and crosswalk | **unchanged** | 4.3 |
| Comparator input | **modified** | Absolute error \|fresh DL estimate − δ\| of each non-founding checkpoint's newly pooled samples: membership is observable, so no oracle is needed. Founding checkpoints have no fresh comparison, so the early window is period 2 alone, not 1–2. |
| "No tuning on study outcomes" | **modified (carve-out)** | One family of rules is tuned: the accuracy-core rules. They are tuned on separate calibration streams only. They are reported only as a labelled **best case**, next to the untuned baselines (4.4, 4.5). No other rule or threshold is tuned. |
| Truth defined by prescribed error trajectories (improving / tapering / stable / worsening) | **replaced, for the extension only** | Generative classes (3.4). The original trajectories stay the truth of the original factorial. |
| CRPS, log score, z, coverage, skill against a running meta-analysis | **new** | qtpR's `qtp_accuracy()` and `qtp()` |
| Studies 2a, 2b (including the held-out scenarios 2bh) and 2c | **new** | Sections 3–6 |
| Metadata-only baseline, accuracy core without metadata, provenance-gated historical rules, meta-level accuracy core | **new** | 4.5, 4.4 |
| Collapsed comparison ({maturing ∪ stagnant} vs progressive vs degenerative) | **new** | 5.1 |
| Software validation of qtpR | **new** | Section 8 |
| Supplementary forecast-calibration analysis of PROTOCOL.md | **unchanged** | Not repeated; calibration in the extension is reported in 5.1 |

## 2. Aims

The original factorial showed that cumulative TQ and the ≥ .90 rule do not track improving predictions. The extension tests three critiques of the V12 manuscript with qtpR's own functions:

- **(A) Evidential support is not accuracy.**
  - Outside the Wald zone, E[scaled HQ] = μ²/2 − b²/2, so per-test HQ depends on effect magnitude at identical accuracy.
  - How often does HQ rank a large-magnitude stagnant or degenerative program above a small-magnitude progressive one? Do CRPS and skill avoid this?
- **(B) Benchmark establishment versus benchmark evaluation.**
  - When true accuracy is constant, which mechanisms produce a declining per-test HQ (V12's "maturation")? Candidates:
    - founder self-scores;
    - imprecise or inflated founders;
    - reuse of founding samples;
    - scope expansion into smaller effects;
    - falling checkpoint precision;
    - publication volume.
  - Which holdout, weighting or within-relation comparison removes the decline?
- **(C) The four-class taxonomy is unvalidated.**
  - Programs are generated from four classes defined without reference to HQ, TQ, CRPS or MAE. Which rules recover them?
  - How much of any recovery comes from provenance metadata rather than accuracy?

Study 2c adds a fourth aim: the type I error and power of revision tests when checkpoints share samples. Because every score comes from qtpR, the run also checks part of the software (section 8).

## 3. Data-generating mechanisms

### 3.1 Program

- **Relations and periods.** 6 core relations over 6 periods of 5 years (1990–2019).
- **Scope expansion** (where the scenario or factor says so) adds 6 relations. Each enters at period 3, 4 or 5 (uniform).
- **Checkpoints.** Each checkpoint (meta-analysis) reports every active relation under one source ID.
  - With late frequency 1, each period has one checkpoint, dated in the period's last year.
  - With late frequency 3, periods 4–6 have three checkpoints, dated in years 3, 4 and 5 of the period.

### 3.2 Primary samples and checkpoints

- **Primary samples.**
  - n is uniform on a range set by precision, and s = 1/√(n − 3).
  - The true effect is θ = μ_j(t) + u, with u ~ N(0, τ²). The estimate is y = θ + e, with e ~ N(0, s²).
  - A sample is published in the period of the first checkpoint that pools it, no later than that checkpoint's cutoff (its year − 1).
- **Founding checkpoint** of a relation: it pools k_f new samples, 10 (precise) or 3 (imprecise). In 2a, "inflated" means k_f = 10 with every founding sample's true effect raised by .10.
- **Later checkpoints** pool k samples:
  - k = 10, except under 2a declining precision (3.7);
  - round(k × overlap) of them are drawn from the relation's earlier published samples, founding samples included;
  - the rest are new.
- **Pooling.** Estimates and SEs come from DerSimonian–Laird random effects. Each checkpoint also stores the DL estimate of its newly pooled samples (the "fresh" estimate).

### 3.3 Commitments

- **Benchmark** (`anchor_type = "historical"`): the founding checkpoint's estimate and SE, dated at that checkpoint, with `anchor_id` = the checkpoint.
- **Theory commitment** (`anchor_type = "theory_derived"`, prospective):
  - value μ0 + b + N(0, .02²), with stated SD .05;
  - dated the year before the relation's first data (1989 for core relations).
- **Revision.** A revision made at the end of period t is dated at that period's last checkpoint and applies to later rows. The commitment in force for a row is the latest version dated strictly before the row's year (tested).

### 3.4 Class definitions and truth

Notation:
- b_j(t) = δ_j(t) − μ_j(t) is the bias of the commitment in force.
- B(t) is the root mean square of b_j(t) over core relations, from period 2 to period 6.

Constants: ε = .03, κ = .10, F = .05, D = .30; stagnant bias .15; failed-novel bias .20; naive-forecast gap .15; calibration bound z_max = 2.

| Class | Definition (systematic bias paths; nothing scored) |
|---|---|
| Progressive | Either prospective revisions remove at least κ of RMS bias relative to keeping the first commitment, or prospective commitments for new relations have RMS bias ≤ F while the naive domain forecast (mean core commitment) is off by ≥ .15. In both cases B does not grow by ≥ κ. |
| Maturing | Benchmarks with no systematic bias (\|E b\| ≤ ε) **whose stated SEs are honest** (calibration clause: a commitment's error is within its stated uncertainty); no prospective revisions or novel commitments; new relations, if any, receive benchmarks from their own first data; accuracy constant. |
| Stagnant | Systematic \|b\| ≥ κ, constant (change < ε); no revisions, or only lateral ones (\|b\| unchanged); no novel content. |
| Degenerative | Either B grows by ≥ κ from period 2 to period 6, or prospective novel commitments have RMS bias ≥ κ. |

**The calibration clause is part of the definition of maturing.** The random estimation error of a benchmark, stated honestly in its SE, is not a defect. So an imprecise founder from three heterogeneous studies is maturing if its SE says so.

Truth is reported in three versions:

1. **Primary truth: the scenario's intended class.**
2. **Realized truth, absolute version.** The definitions are applied to each program's realized bias paths. Maturing then requires no prospective content, \|ΔB\| < ε and realized B ≤ F in every period. Programs that fit no class are "indeterminate".
3. **Realized truth, calibrated version.** As the absolute version, except that maturing requires the RMS over core relations of each first commitment's realized error, in units of its stated SE, to be ≤ 2. This replaces B ≤ F.

Imprecise-founder maturing programs are mostly not maturing under the absolute version. The critique's development estimate was 30% stagnant, 48% indeterminate and 21% maturing. Every 2b headline metric is therefore reported:
- under the primary truth;
- under both realized truths, with indeterminate programs excluded and the share of determinate programs stated;
- by founder level.

Imprecise-founder M against S1 is pre-specified as the weakly identified contrast (`2b-weak-contrast-M-S1.csv`).

### 3.5 Study 2b scenarios and factors

| Scenario | Class | Commitment process | μ | Intended \|b\|, periods 2–6 |
|---|---|---|---|---|
| M | maturing | precise or imprecise benchmark, never revised | constant | 0 (founder error only) |
| M_scope | maturing | as M; 6 new relations get benchmarks from their own first checkpoint | constant | 0 |
| P1 | progressive | theory, b = ±.15; prospective revisions at the end of periods 2 and 4 to ±.08, then ±.02 | constant | .15, .08, .08, .02, .02 |
| P2 | progressive | core as M; 6 new relations get prospective theory commitments with b = 0 | constant | core 0, new 0 |
| P3 | progressive | benchmark; prospective revisions at the end of every period to the next period's μ (anticipation) | drifts D | ≈ 0 |
| S1 | stagnant | benchmark from a founding checkpoint whose samples are inflated by .15; never revised | constant | .15 |
| S2 | stagnant | theory, b = ±.15; lateral revisions at the end of periods 2 and 4 flip the sign | constant | .15 |
| D1 | degenerative | benchmark, never revised | drifts D | .06, .12, .18, .24, .30 |
| D2 | degenerative | benchmark; lagging accommodation at the end of periods **3, 4 and 5**: the commitment becomes the cumulative DL pool of the samples published up to the end of period t − 1, anchored on those checkpoints | drifts D | .06, .12, .15, .18, .21 |
| D3 | degenerative | core as M; new relations get prospective theory commitments biased .20 toward the core mean | constant | core 0, new .20 |

- **Drift.** μ_j(t) = μ0_j + dir_j × D × (t − e_j)/5, where e_j is the entry period and the direction is random per relation.
- **Effect magnitudes:**

| Level | Core μ0 | New μ0 |
|---|---|---|
| small | U(.10, .25) | U(.35, .50) |
| large | U(.30, .55) | U(.05, .20) |

**Factors** (96 cells per scenario; 960 cells in all):

| Factor | Levels |
|---|---|
| founder | precise (k_f = 10), imprecise (k_f = 3) |
| magnitude | small, large |
| precision | high, n ∈ [80, 600]; low, n ∈ [20, 120] |
| τ | .05, .15 |
| late frequency | 1 or 3 checkpoints per period in periods 4–6 |
| overlap | 0, .5, .8 |

**Matched sets** use the same μ process and differ in the commitment process:
- {M, S1};
- {P1, S2};
- {D1, D2, P3};
- {M_scope, P2, D3}.

They are matched **in distribution only**: no common random numbers are used. Differences between their metrics are therefore caused by the commitment process only in expectation, not program by program.

### 3.6 Drift that crosses zero

- **Study 2a.** "Toward" drift stops at zero; it does not overshoot.
- **Study 2b.** Drift is not capped. The class definitions are bias paths, and capping would change the D1, D2 and P3 bias paths that define them. In small-magnitude drifting scenarios, about half of the relations cross zero by period 6 (critique estimate). The share is reported by scenario and magnitude (`2b-zero-crossing.csv`, and `latent_cross_share` in `2b-calibration.csv`). Sign changes affect HQ, which rewards distance from zero, but not the bias-defined truth.

### 3.7 Study 2a (claims A and B; 144 cells)

| Factor | Levels |
|---|---|
| truth | constant accuracy (μ constant); "toward" (μ drifts D toward zero, stopping at zero); "away" (drifts D away from zero) |
| founder | precise, imprecise, inflated (+.10) |
| scope | core only; core plus 6 smaller relations (μ0 ~ U(.05, .25), entering at periods 3–5) |
| precision | **constant**: n ∈ [60, 400], k = 10 per later checkpoint. **Declining**: later checkpoints in periods 1–6 pool k_t = 10, 6, 4, 3, 2, 2 samples, and the n range shrinks by a factor .6 per period, to [max(10, 60 × .6^(t−1)), max(20, 400 × .6^(t−1))] |
| overlap | 0, .5 |
| late frequency | 1, 3 |

- **Commitments and τ.** All commitments are never-revised benchmarks, as in V12; τ = .10; core μ0 ~ U(.30, .55).
- **Constant truth.** Under constant truth any change of per-test HQ is an artefact.
- **Drift truths.** The drift truths are **direction checks**, not tests of power: 2a has no true-maturation condition.

**Precision manipulation check.**
- The original "declining" factor (n bounds × (1 − .14(t − 1)), k = 10) moved the median checkpoint SE only from .038 to .051, which leaves meta-level HQ unaffected (critique, item 6).
- Development check of the new factor (150 programs per condition; precise founder, core scope, no overlap; development seed 990001):

| Measure | Constant precision | Declining precision |
|---|---|---|
| Median checkpoint SE, periods 1–6 | .037–.038 in every period | .037, .05, .07, .10, .15–.16, .18–.19 |
| Wald-zone share of non-founding rows, period 5 | ≤ .001 | .45–.48 |
| Wald-zone share of non-founding rows, period 6 | ≤ .001 | .60–.62 |

- The full run reports the same check over all 2a cells: `2a-manipulation-check.csv`, with checkpoint SE and zone share by period and precision level.

### 3.8 Study 2c (revision inference; 54 cells)

- **Revisions.** Lateral, δ = μ + .10 → μ − .10 (the null of equal expected loss), or improving, .10 → .06.
- **Factors.** Overlap 0, .5 or .8; 4, 8 or 16 relations; 3, 6 or 12 later checkpoints.
- **Checkpoints.** Each pools 10 samples, with n ∈ [60, 400], τ = .10 and μ_j ~ U(.2, .5).
- **Timing.** Both commitments are fixed before all checkpoints.

## 4. Analysis and rules

### Levels of analysis

All rules are applied to the same programs, and every score comes from qtpR.

- **Meta level (V12 practice).**
  - Rows are checkpoints. There is one `qtp(meta, founder = "provided", holdout = "none")` fit per program.
  - Holdouts "none", "source" and "later" are the fit's own row flags, which is equivalent to refitting (tested).
  - Settings: `tau = "relation"`, `reference = "cumulative"`.
- **Study level, first seen.**
  - Each primary sample is scored once, against the commitment in force when it was first published.
  - Until `qtp_reviews()` is available, this is `qtp(samples, founder = "provided", holdout = "later")`, with sample rows and `anchor_id = "external_<checkpoint>"`.
- **Meta-level accuracy core** (no membership needed). Checkpoint rows under holdout "later".

### 4.1 Legacy rule

- **Primary.** The PROTOCOL.md rule on the 5 period transitions (periods 2–6) of cumulative signed TQ: ≥ .90 → progressive, otherwise unclassified.
  - Primary holdout: "none" (V12 practice).
  - Secondary holdouts: "source" and "later".
- **Secondary variant.** Year-to-year transitions of the `qtp_trajectory()` series: ≥ .90 → progressive, < .50 → degenerative, otherwise unclassified.

### 4.2 V12 Table 1 operationalization

The frozen `v12_rule()`:
- annual TQ divided by the 6 core relations;
- early window = the first two periods with scored rows;
- crosswalk improving / tapering / stable / worsening → progressive / maturing / stagnant / degenerative.

Primary: holdout "none", h = .005. Secondary: h = .0025 and .01; holdouts "source" and "later".

### 4.3 Fresh-sample MAE comparator

The PROTOCOL.md thresholds (.03, .025) and crosswalk, applied to the absolute error of the fresh DL estimates. The early window is period 2.

### 4.4 Accuracy-core rules

**Features**, from the study-level first-seen rows:

- **ΔB̂**, the change in noise-corrected RMS bias, B̂(periods 5–6) − B̂(periods 2–3).
  - B̂²(t) is the mean over core relations of ē² − Var(ē).
  - ē is the precision-weighted mean of y − δ, with weights 1/(s² + τ² + commitment SD²).
- **Excess z².** Late mean z² − 1, and the change Δ mean z².
- **Late `skill_crps`.**
- **Revisions.** The share of revisions that are prospective, and the t statistic of the CRPS gain of revisions over their predecessors (`qtp_compare()`, clustered by relation).
- **Novel predictions.** For prospective new relations: B̂_new, and the CRPS skill against the naive domain forecast.

**Ordered decision list** (the first matching line assigns the label):

1. novel and B̂_new ≥ b_N → degenerative;
2. novel and skill ≥ s_N → progressive;
3. ΔB̂ ≥ g → degenerative;
4. ΔB̂ ≤ −g with prospective revisions and gain t ≥ r → progressive;
5. prospective revisions and late skill ≥ s_A → progressive;
6. \|ΔB̂\| < g and excess z² ≤ c → maturing;
7. \|ΔB̂\| < g and excess z² > c → stagnant;
8. otherwise unclassified.

**Variants:**

- **bias** (primary): uses ΔB̂.
- **calibration** (secondary): replaces ΔB̂ with Δ mean z², and multiplies g by 10.
- **meta** (main set): the same features from meta-level rows under holdout "later". It needs no primary-sample IDs or dates. It answers critique item 13: the study-level variant cannot be applied to TPB, which has no membership.

**Thresholds:**

- **A priori** thresholds, as in the design document of 2026-12-05: g = .05, c = .5, b_N = .10, s_N = 0, s_A = .01, r = 1.96.
  - Section 11 explains why it cannot be shown that they preceded all pilot output.
- **Tuned** thresholds (labelled best case):
  - **Grid:**
    - g ∈ {.02, .03, .04, .05, .06, .08, .10};
    - c ∈ {.1, .25, .5, 1, 2};
    - b_N ∈ {.05, .10, .15};
    - s_N ∈ {0, .005, .01};
    - s_A ∈ {0, .005, .01, .02};
    - r ∈ {0, 1, 1.645, 1.96};
    - 5,040 combinations in all.
  - **Objective:** balanced accuracy on the calibration programs (stream base 372000; 200 per cell). Ties go to higher macro-F1, then to fewer unclassified.
  - **Evaluation:** on the evaluation streams (373000) and on the held-out scenarios only.
  - **Leave-one-level-out check.** The thresholds are also tuned on τ = .05 and evaluated on τ = .15, and vice versa (`2b-lofo-tau.csv`).

**These rules are near-circular.** They use the estimand that defines the classes. The tuned version is therefore shown only as a best case, labelled as such in every table (`role` column), never as a neutral competitor.

### 4.5 Baselines and provenance gate (pre-specified)

- **Metadata-only baseline.** It uses anchor types and dates, plus one bias number for novel relations; no accuracy trend:
  - novel relations → degenerative if B̂_new ≥ .10, else progressive;
  - otherwise, prospective revisions → progressive;
  - anything else → maturing.
- **Accuracy core without metadata.** The a priori bias variant, with every program treated as having no prospective revisions and no novel commitments.
- **Provenance-gated historical rules** (secondary). Legacy, V12 and the comparator receive the same provenance information as the accuracy core:
  - programs whose metadata show prospective content get the metadata-only label;
  - all others keep the rule's own label.
- **Metadata-silent subset.** Every rule is also reported on the scenarios without prospective content (M, M_scope, S1, D1, D2), where only accuracy can decide (`2b-metadata-silent.csv`).

### 4.6 Reviews arm (optional)

The arm runs only if the installed qtpR exports both `qtp_reviews()` and `qtp_progress()`, and `--reviews` is not `no`.

- **2b.** The first 10 evaluation programs per cell are rescored with:
  - `qtp_reviews(holdout = "after_cutoff", tau = "relation", reference = "cumulative", paper_cor = 0)`;
  - `qtp_progress(pairs = "successive")`, with 200 draws.
- **2c.** 100 replicates per cell are run through `qtp_progress()`.
- **Agreement with the fallback.** Exact agreement is required **only on rows both include**:
  - quantities: `ref_crps`, `ref_log_score`, and `crps`, `log_score` and `z` of theory rows;
  - rows not compared: `after_cutoff` also scores samples dated L_c < t ≤ T_c, which the fallback does not, so rows only one method includes are counted, not compared;
  - benchmark rows: their SD difference is reported, not tested.
- **If the arm fails.** A failure or disagreement in the pre-dispatch check stops the run. The arm can then be skipped with `--reviews no`.
- **Reporting.** The arm is not part of the first report of results (section 13).

### 4.7 Main and secondary rule sets

- **Main set**, reported first in every 2b table:
  - legacy (none);
  - V12 (none, h = .005);
  - comparator;
  - metadata-only;
  - accuracy core without metadata (a priori);
  - accuracy core, bias variant (a priori);
  - accuracy core, meta variant (a priori);
  - accuracy core, bias variant (tuned, **best case**).
- **Secondary set:** every other variant above.

## 5. Outcomes

### 5.1 Study 2b (evaluation programs) and 2bh (held-out scenarios)

- **Classification:**
  - per-class recall, with class recall the mean over its scenarios' cells, equal cell weights;
  - confusion matrices including "unclassified";
  - balanced accuracy and macro-F1, with bootstrap MCSEs (programs resampled within cells); chance BA is .25.
- **Collapsed comparison**, {maturing ∪ stagnant} = "no change" vs progressive vs degenerative (chance .333). This is the fair test of change-based rules, which cannot produce the maturing class (section 9).
- **Subsets and contrasts:**
  - metadata-silent subset;
  - by founder level;
  - the imprecise-founder M vs S1 contrast.
- **False positives.** False progress, maturation, stagnation and degeneration rates (label k when the truth is not k), by scenario and by every factor level.
- **Realized truths.** Latent-class agreement under both realized truths, and recall against them.
- **Revision tests**, clustered by relation and by sample, at overlap 0 / .5 / .8:
  - type I error for S2 (lateral);
  - power for P1;
  - D2 accommodations and P3 anticipations, descriptively.
- **Calibration and skill by scenario:** coverage, mean z, mean z², skill.
- **Critique A, as rank reversals** (replacing the regression on μ²/2 and B²/2, which is an algebraic identity outside the Wald zone).
  - The quantity is P(measure ranks a large-magnitude stagnant, respectively degenerative, program above a small-magnitude progressive one), within matched founder × precision × τ × frequency × overlap combinations. It is reported for meta-level HQ, study-level HQ, CRPS and skill, with Hanley–McNeil MCSEs.
  - CRPS's own scale dependence on τ² + s² at equal bias is reported by scenario × τ × precision.

### 5.2 Study 2a

The headline is constant truth, by founder and holdout.

**Decline indicators**, computed under holdouts none, source and later and at study level (first seen):

| Indicator | Definition |
|---|---|
| decline | mean per-test HQ in the first two scored periods > mean in periods 5–6 |
| decline_within | relation fixed effects: the mean over relations of the within-relation early − late difference. Composition changes cannot produce it. |
| decline_checkpoint | per-checkpoint weighting: each checkpoint's mean, averaged per period |

**Reporting of each indicator:**

- **Rate and excess over null.** The rate is reported with its **excess over .5**, because the indicator is a coin flip under the null.
- **Empirical reference null.** The artefact-free cells give an empirical reference null: constant truth, precise founder, core scope, constant precision, no overlap.
- **Continuous difference.** The mean early − late difference (`diff`, `diff_within`, `diff_checkpoint`) with its MCSE.

**Other outcomes:**

- **V12 "maturing" label rate under constant truth** ("false maturation").
- **Founder share of TQ.**
- **Per-period measures** (HQ, magnitude term δ²/2, error term, CRPS, skill, Wald-zone share, checkpoint SE).
- **Calibration and skill:** skill, coverage and z.
- **Labels of every rule**, including the accuracy core with thresholds transferred from 2b.
- **Labelling of the drift cells:** "false maturation" for constant truth and "direction check" for the drift cells.

### 5.3 Study 2c

- **Rejection rates** at two-sided .05, with normal critical values and with t on G − 1 df.
- **Clustering choices:**
  - meta level: row, source, relation;
  - study level: sample, relation.
- **Gains tested:** CRPS, log-score and squared-error.
- **Interpretation:** lateral = type I error; improving = power.
- **Mean gains** are also reported.

### 5.4 Software validation outcomes

See section 8. They are reported in `validation.csv` and `warnings.csv`, as warnings counted per cell by category.

## 6. Held-out scenarios (Study 2bh)

There is one scenario per class.

- **The confirmatory run is the only run that generates them for analysis.** `run.R` refuses study 2bh for any configuration except `full`.
- **Code checks only, before that.** They were generated only for the code checks listed in 11.3:
  - one program per scenario, for the specification and engine checks;
  - a code-path test whose tables and console output were deleted unread.
- **No rule result for them has been seen.**

| Scenario | Class | Process | Intended \|b\| by period |
|---|---|---|---|
| P4 | progressive | theory, b = ±.20, revised prospectively after **every** period | .20, .16, .12, .08, .04, 0 |
| S3 | stagnant | theory commitment δ = 0 (+ jitter), never revised: no better than predicting zero | \|μ0\| |
| D4 | degenerative | theory, b = ±.05, revised prospectively **away** from μ after periods 2 and 4 | .05, .05, .12, .12, .20, .20 |
| M2 | maturing | benchmarks, never revised, with **staggered founding** of the core relations (entry periods 1, 1, 2, 2, 3, 3) | 0 |

- **Grid.** The same 96 factor cells as 2b; 384 cells.
- **Size.** 200 evaluation programs per cell, from stream base 375000.
- **Thresholds.** The tuned thresholds come from the 2b calibration programs only.
- **Outputs.** `2bh-recall.csv`, `2bh-confusion.csv`, `2bh-collapsed-recall.csv`, `2bh-latent-agreement.csv`.

The held-out scenarios protect against design overfitting only partly. Their form was proposed by the critique (item 12) after it had seen development output from the 10 main scenarios.

## 7. Programs, seeds, sizes and MCSE

| Study | Programs per cell | Package-path subsample per cell | Cells | Stream base |
|---|---|---|---|---|
| 2a | 1,000 | 50 | 144 | 371000 |
| 2b | **400** evaluation + 200 calibration | 25 | 960 | 373000 / 372000 |
| 2bh | 200 | 5 | 384 | 375000 |
| 2c | 1,000 replicates | – | 54 | 374000 |
| reviews arm (optional) | 10 (2b) / 100 (2c) | – | 960 / 54 | as 2b / 2c |

**Streams.**
- There is one L'Ecuyer-CMRG stream per (set, cell): `set.seed(base + offset)`, then `nextRNGStream()` applied cell by cell.
- Results therefore do not depend on the worker or the execution order, and a cell can be rerun alone.
- Development configurations add an offset: check +50000, smoke +20000, pre-dispatch check +90000.
- `run.R` refuses offset 0 for any configuration except `full`.

**Why 400 evaluation programs per 2b cell.**
- The rule fixed before measuring was: 400 unless 800 fits in about 6 h on 10 workers.
- Projections of the full run on 10 workers, from three smoke runs on 2026-12-05 (machine shared):

| 2b evaluation programs per cell | Development smoke run (10 workers) | Final test (9 workers) | `run-all.R` test (9 workers) |
|---|---|---|---|
| 800 | 6.7 h | 6.3 h | 6.7 h |
| 400 | 4.8 h | **4.5 h** | 4.9 h |

- The choice used timing only.

| Quantity | Target MCSE |
|---|---|
| 2a, per cell (1,000) | ≤ .0158 |
| 2a headline, constant truth × founder (16 cells) | ≤ .004 |
| 2a, factor margins (≥ 48 cells) | ≤ .0023 |
| 2b, per cell (400) | ≤ .025 |
| 2b, per scenario (96 cells) | ≤ .0026 |
| 2b, per-class recall (192–288 cells) | ≤ .0018 |
| 2b, scenario × factor level (≥ 32 cells) | ≤ .0045 |
| 2bh, per scenario = per class (96 cells × 200) | ≤ .0037 |
| 2c, per cell, type I error at .05 | ≈ .0069 |
| 2c, per cell, power | ≤ .0158 |
| Balanced accuracy, macro-F1 | bootstrap SD over 200 resamples of programs within cells |

## 8. Software validation: what is and is not checked

**What is checked.**

1. **Orchestration.**
   - The fast path re-implements `qtp()`'s orchestration:
     - founder handling;
     - holdout flags;
     - evidence deduplication;
     - `resolve_tau("relation")`;
     - the cumulative reference.
   - It calls the same exported primitives (`qtp_score()`, `qtp_accuracy()`, `qtp_tau()`).
   - Its equality with `qtp()` checks the orchestration only: an error common to both engines in a primitive would pass.
   - Where it is checked:
     - in every full-run cell, on the package-path subsample, for all 480 features;
     - the rule: maximum difference ≤ 1e-9 with identical missing-value patterns;
     - `report.R` refuses to tabulate otherwise.
2. **Primitives against independent formulas** (`tests/check-extension.R`):
   - an independent DerSimonian–Laird pool;
   - closed-form CRPS, log score, z, PIT and coverage;
   - closed-form signed scaled HQ and log BF.
3. **Analytic expectations within 4 MCSE:**
   - mean CRPS, log score, z, z² and coverage for commitments with known bias and oracle τ;
   - theory rows of P1 programs;
   - mean CRPS and log-score gain 0 under the 2c lateral null;
   - the expected CRPS gain of an improving revision.
4. **`check = TRUE` on the first package program of every cell:**
   - `qtp(holdout = h)` equals the row flags;
   - per-year totals equal `qtp_trajectory()`;
   - for benchmark-only programs, `founder = "provided"` equals `founder = "earliest"`.
5. **Generator specification and reproducibility:**
   - commitment paths of every scenario;
   - D2 timing, the 2a drift cap and the precision path;
   - commitments dated before rows;
   - stream reproducibility; the package path consumes no randomness;
   - an exact rerun of a cell file;
   - `v12_window()` equals the frozen `v12_rule()`.
6. **Provenance.** The installed qtpR code equals, object by object, the `R/` sources of the pinned commit.
7. **Warnings.** `qtp()` warnings are counted per cell and by category (no `suppressWarnings`). Categories outside the expected list are flagged.

**What is not checked.**
- Only `founder = "provided"` (plus `"earliest"` on benchmark-only data), `tau = "relation"` and `reference = "cumulative"` are covered.
- Other options of `qtp()`, the plotting and reporting functions, and `qtp_reviews()` / `qtp_progress()` are not checked, apart from the optional arm.

The claim is limited to this scope.

## 9. Interpretation limits (stated in every report)

1. **TPB and ITT cannot show "progressive" under these definitions.** Their re-analyses use historical benchmarks only, with no prospective revisions and no novel theory-derived commitments. By construction, such programs can be at best maturing, under the generative truth and under every rule that uses provenance. A "not progressive" result for TPB or ITT is not evidence against them.
2. **The crosswalk rules cannot produce the new maturing class.** Maturing means constant accuracy at the floor.
   - The comparator maps \|Δ fresh MAE\| ≤ .03 to "stable", which becomes stagnant.
   - V12's maturing label needs declining TQ, which the maturing class produces only through artefacts (study 2a).
   - Near-zero maturing recall for these rules is true by construction. The collapsed comparison is their fair test.
3. **Some class assignments are definitions, not findings.**
   - Calling D1 (a fixed benchmark in a drifting world) degenerative is a definition, not Lakatos's heuristic sense.
   - "Progressive" for P3 is defined counterfactually, relative to not revising. P3 and M cannot be told apart by accuracy alone.
4. **Metadata identifies several scenarios.** Prospective content marks P1, P2, P3, S2 and D3. The metadata-only baseline and the metadata-silent subset show how much of any rule's success is provenance rather than accuracy.
5. **The accuracy-core rules are near-circular**, and the tuned version is a best case.
6. **The study-level accuracy core needs primary-sample IDs and dates**, which TPB lacks. The meta-level variant does not.
7. **Matched sets are matched in distribution only** (3.5).
8. **No real-world construct validity.** Agreement with generatively defined classes in simulation does not establish construct validity in real research programs.

## 10. Resolved decisions

| Decision | Resolution |
|---|---|
| Class constants | As in the design: ε .03, κ .10, F .05, D .30, stagnant bias .15, failed-novel bias .20, naive gap .15. New: calibration bound 2 (3.4). |
| Maturing with imprecise founders | Maturing under the primary truth (calibration clause). Reported under both realized truths and by founder level. |
| Primary accuracy-core variant | Bias variant, a priori thresholds |
| Tuned accuracy core | Shown only as a labelled best case, next to the metadata-only and no-metadata baselines |
| Legacy rule | PROTOCOL.md period-transition rule, holdout "none". The year-to-year variant is secondary. |
| V12 primary | Holdout "none", h = .005 |
| 2b evaluation programs per cell | 400 (section 7) |
| Held-out scenarios | P4, S3, D4, M2; 200 programs per cell; confirmatory run only |
| 2a precision manipulation | Direct (fewer and smaller samples per later checkpoint), with a manipulation check |
| 2a drift | "Toward" capped at zero; drift cells are direction checks |
| 2b drift crossing zero | Documented and reported, not capped |
| D2 | First accommodation at the end of period 3 |
| Reviews arm | Optional; agreement required on shared rows only; not part of the first report |
| Build | The confirmatory run uses a committed, tagged qtpR build that includes the checkpoint mode. Its installed code must equal its sources (checked by `run.R`). |

## 11. Development runs seen before this amendment (disclosure)

### 11.1 Design phase (2026-12-04/05), recorded in the design document

1. **Runs and outputs.**
   - **Equivalence and timing checks:** 48 programs.
   - **Development pilot:** 2,400 2b programs (seed 281000).
     - Its console output showed every rule's confusion matrix and balanced accuracy, the accuracy core with the a priori thresholds included.
     - It also showed realized-truth agreement by scenario.
   - **Two smoke runs** of every cell (bases 271000–274000). Their report tables, including every rule's balanced accuracy and the tuned thresholds, were inspected.
   - **A full-size timing run of three cells** (bases + 30,000).
2. **The development numbers seen** are listed in Appendix A. They are not results.
3. **Changes made with output on screen.**
   - The D2 generator was changed from contemporaneous to lagging accommodation while D2's realized growth and rule recall were on screen.
   - The realized criterion for progressive revisions, a classification rule of the secondary truth, was changed after the pilot.
4. **Status of the "a priori" accuracy-core thresholds.** They and the rule's structure were developed on output from the same 10 scenarios. The design document's statement that they were "fixed before any run" cannot be verified: `rules.R` was modified after `pilot.R` ran. They should be read as chosen with knowledge of the pilot.

### 11.2 Adversarial review (2026-12-05)

The review reported, from development data:
- metadata-only balanced accuracy .583;
- accuracy core without metadata .542, with progressive recall 0 for P1–P3;
- imprecise-founder M realized as 30% stagnant, 48% indeterminate and 21% maturing, of which the accuracy core labelled 85% maturing;
- comparator labelling M 82%, M_scope 80%, P2 77% and P3 79% stagnant;
- the 2a manipulation numbers of 3.7;
- a 2a decline indicator null rate of .45–.53;
- a scope-composition decline of per-test HQ from .094 to .053 under "source";
- zero crossing of 33% (2a, toward) and 50% (2b, small-magnitude drift);
- D2's first accommodation equal to the founder in 100% of relations.

These numbers were read before this amendment was written.

### 11.3 Implementation phase (2026-12-05)

**Changes made after reading 11.1 and 11.2:**

1. **Legacy rule.** Restored to the PROTOCOL.md period transitions. The year-to-year variant with "< .50 → degenerative" is demoted to secondary.
2. **Baselines and variants.** Added: the metadata-only baseline, the accuracy core without metadata, the provenance-gated historical rules, the meta-level accuracy core, the collapsed comparison and the metadata-silent subset.
3. **Realized truth.** Maturing now also requires no prospective content. The calibrated version, with its bound of 2, was added after the critique's realized-class shares for imprecise founders had been read. The bound was set without computing agreement under it.
4. **2a precision manipulation.** Replaced. Its parameters (k_t and the factor .6) were chosen with a development script (seed 990001) that printed only checkpoint SEs and Wald-zone shares (3.7), never HQ, a decline indicator or a label.
5. **Drift.** "Toward" drift in 2a is capped at zero.
6. **D2.** Its first accommodation moved to the end of period 3.
7. **2a outcomes.** The within-relation and per-checkpoint decline indicators, the excess over .5 and the empirical null were added.
8. **Held-out scenarios.** P4, S3, D4 and M2 were specified.
9. **2b size.** 400 evaluation programs per cell, from timing only.

**Runs of this implementation, and what was looked at:**

- **Development scripts.**
  - Equivalence and timing (seed 990002): 19 programs, one per held-out scenario among them. They printed differences, timings and warnings.
  - Profiling (seed 990003).
  - The manipulation script above.
  - No rule was applied in any of them.
- **`tests/check-extension.R`, run repeatedly.** It prints pass or fail with the compared values, for example:
  - the 2c lateral-null mean gain against 0;
  - expected CRPS against the closed form.
- **Check configuration, development offset 50000** (24 cells).
  - Before printing was restricted to the full run, the tail of `report.R`'s console output showed two tables:
    - part of the 2a headline table (decline and within-relation decline by founder under "none" and "source"; 24 programs per row);
    - the 2c lateral-revision rejection table (18 replicates per overlap level).
  - A 2b recall table was printed above that tail and was not displayed.
  - Nothing was changed in response.
- **Smoke configuration, offset 20000** (1,158 cells), and the final test from a path with spaces (Appendix B).
  - The check configuration was also rerun in that test, at offset 50000; the check and smoke programs are the same as in the development runs.
  - Only `validation.csv`, `warnings.csv` and `timing-projection.csv` were read. The rule tables were written but not opened.
- **Code-path test of the full configuration** (a scratch copy with offset 60000 and 2 programs per cell, including the 384 held-out cells).
  - Only exit statuses were checked.
  - Its tables and console output were deleted unread.

**Protected by this record:**
- the confirmatory streams (371000–375000);
- the held-out scenarios' rule results;
- the separation of calibration and evaluation streams.

**Not protected:**
- the structure of the rules, the a priori thresholds and the 10 main scenarios, which were all shaped with development output in view.

**From now until the confirmatory run:** only `validation.csv`, `warnings.csv` and `timing-projection.csv` of any run may be read. `report.R` prints rule results only for the full configuration (or with `--print`).

## 12. Freeze

**Before `run.R --config full`, the user must:**

1. **Commit** this amendment, the extension code and the qtpR version to be used.
2. **Tag** that commit, for example `sim2-validation-amendment-2026-12-05`.
3. **Push** the commit and the tag to GitHub. Alternatively, deposit this file on OSF to obtain a timestamp.

**Requirements for the confirmatory run.**
- It must use a build installed from that commit (README, "Pin the build"). That build must contain the study-level checkpoint mode.
- Before the full run, the check and smoke configurations must be repeated with that build. The tests reported here used the earlier build 83e05d3.
- `run.R` refuses the full configuration unless:
  - the installed code equals the sources of `--pkg-src`;
  - that checkout has no uncommitted changes in `R/`.
- Every cell file records the commit, the source md5 and the extension md5. `report.R` refuses mixed values.

**Deviations after the freeze** are reported as deviations, with the reason and the date.

## 13. Reporting plan

**First report** (labelled "protocol amendment 2026-12-05"):

- **2a:**
  - false maturation under constant accuracy by founder and holdout, as the excess over the null;
  - within-relation and per-checkpoint declines;
  - the founder share of TQ;
  - the precision manipulation check.
- **2b:**
  - main-set confusion matrices and recall, with BA and macro-F1 and their MCSEs;
  - the collapsed comparison;
  - the metadata-silent subset;
  - held-out scenario recall;
  - the tuned accuracy core only as a labelled best case;
  - rank reversals (critique A).
- **2c:** type I error by clustering choice under overlap.
- **Software:** the validation counts, with the scope of section 8.
- **Limits:** the interpretation limits of section 9, the TPB/ITT statement included.

**Full report** (with supplementary tables):
- full factor tables;
- threshold-sensitivity and leave-one-level-out tables;
- realized-truth analyses;
- the reviews arm;
- links to the TPB and ITT re-analyses.

The Study 1 numbers stay as they are. Extension results are reported as new work under this amendment.

---

## Appendix A. Development numbers seen before this amendment (not results)

**Development pilot** (seed 281000; 2,400 2b programs; before the D2 change). Balanced accuracy:

| Rule | Balanced accuracy |
|---|---|
| Legacy (none) | .25 (it labelled about 97% of progressive, 100% of maturing, 84% of stagnant and 98% of degenerative programs progressive) |
| V12 (none, h = .005) | .16 |
| V12 (source) | .24 |
| Comparator | .47–.48 |
| Accuracy core, a priori, bias variant | .83 |
| Accuracy core, a priori, calibration variant | .81–.82 |

**Realized-truth agreement** after the D2 change:
- ≥ .98 for D1, D3, P1, P2, P3, S1 and S2;
- D2: .74 (imprecise founders) and .92 (precise);
- M and M_scope: .78–.86 with precise founders and .03–.13 with imprecise founders.

**Second design smoke run** (bases 271000–274000; 2,880 evaluation programs):

| Rule | Balanced accuracy | Macro-F1 |
|---|---|---|
| Legacy (none) | .246 | .127 |
| V12 (none, h = .005) | .153 | .187 |
| Comparator | .481 | .426 |
| Accuracy core, a priori, bias | .856 | .868 |
| Accuracy core, tuned (bias) | .884 | .882 |

**Tuned smoke thresholds:**

| Variant | g | c | b_N | s_N | s_A | r |
|---|---|---|---|---|---|---|
| bias | .08 | .25 | .10 | 0 | 0 | 1 |
| calibration | .8 | .25 | .10 | 0 | 0 | 1.645 |

The critique's numbers are listed in 11.2.

## Appendix B. Test record (2026-12-05)

**Setup.**
- A clean copy of this folder was placed in a clone of qtpR commit 83e05d3, at a path containing spaces.
- The commands of README.md were run verbatim against a build of that commit. Its installed code equals the commit's `R/` sources (59 objects).
- The confirmatory run must use the committed checkpoint-mode build instead (section 12).

**Results.** Every step exited with status 0.

| Step | Wall time | Result |
|---|---|---|
| `run.R --config check` | 1 min 7 s | 19/19 checks passed; 24/24 cells; fast path = `qtp()` (max difference 0) on 54 programs |
| `report.R` on check | 13 s | validation passed |
| `run.R --config smoke` (9 workers) | 6 min 24 s | 1,158/1,158 cells; fast path = `qtp()` on 2,208 programs; all 5,896 warnings in expected categories |
| `report.R` on smoke | 1 min 1 s | validation passed |

**Projected full run on 10 workers:** 4.5 h. Of this, 2b takes 3.1 h; 2a, 2bh and 2c take 0.66, 0.40 and 0.35 h.

**One-command runner.** `run-all.R --stage dev` was run from a fresh clean copy, with an output root containing a space:
- it ran check → report → smoke → report in 10 min 14 s, exit status 0;
- it projected 4.9 h for 400 evaluation programs per 2b cell and 6.7 h for 800.

**The reviews arm** was not tested, because the build has no `qtp_progress()`.
