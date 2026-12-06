# First report (protocol amendment 2026-12-05)

Validation simulation, studies 2a, 2b, 2bh and 2c. Extracted by `first-report.R` from the tables that `report.R` wrote, without new analysis, in the order of the reporting plan (amendment, section 13). The extraction rules were fixed on 2026-12-05, before any confirmatory result existed.

Tables: `C:/qtpR-sim/out/full/tables`. Extracted: 2026-12-05 20:40.

Run: commit 359deddda3e1a10e2cb5fd4599b3735180d8e102; code fingerprint aaf157037668bb7675a2d58583591104; pinned build TRUE.

## 2a. Constant accuracy (amendment, section 5.2)

### 2a.1 False maturation under constant accuracy, by founder and holdout

Source: `2a-decline.csv`, rows truth = constant, factor = founder; measures `decline`, `diff`, `v12_maturing`. report.R labels these rows "false maturation (constant accuracy)". The decline indicator (mean per-test HQ in the first two scored periods > mean in periods 5-6) is a coin flip under the null; `excess over .5` is report.R's `excess_over_null`. The reference rate is report.R's empirical null (constant truth, precise founder, core scope, constant precision, no overlap), computed over all such cells of the holdout level, not by founder. `first_seen` is the study level; V12 is not computed there. MCSE: equal cell weights, sqrt(sum var_c / n_c) / cells.

| holdout | founder | decline rate (MCSE) | excess over .5 | artefact-free reference rate (MCSE) | diff early-late (MCSE) | V12 maturing rate (MCSE) | V12 reference rate (MCSE) | cells |
|---|---|---|---|---|---|---|---|---|
| none | precise | 0.8559 (0.0023) | +0.3559 | 0.5645 (0.0111) | 0.0293 (0.0001) | 0.0359 (0.0013) | 0.1255 (0.0069) | 16 |
| none | imprecise | 0.8712 (0.0023) | +0.3713 | 0.5645 (0.0111) | 0.0311 (0.0001) | 0.0377 (0.0014) | 0.1255 (0.0069) | 16 |
| none | inflated | 0.9923 (0.0007) | +0.4923 | 0.5645 (0.0111) | 0.0542 (0.0001) | 0.0583 (0.0017) | 0.1255 (0.0069) | 16 |
| source | precise | 0.8410 (0.0024) | +0.3410 | 0.5135 (0.0112) | 0.0272 (0.0001) | 0.0591 (0.0017) | 0.1215 (0.0068) | 16 |
| source | imprecise | 0.8447 (0.0024) | +0.3447 | 0.5135 (0.0112) | 0.0277 (0.0001) | 0.0638 (0.0018) | 0.1215 (0.0068) | 16 |
| source | inflated | 0.8896 (0.0021) | +0.3896 | 0.5135 (0.0112) | 0.0317 (0.0001) | 0.1174 (0.0021) | 0.1215 (0.0068) | 16 |
| later | precise | 0.8410 (0.0024) | +0.3410 | 0.5135 (0.0112) | 0.0272 (0.0001) | 0.0591 (0.0017) | 0.1215 (0.0068) | 16 |
| later | imprecise | 0.8447 (0.0024) | +0.3447 | 0.5135 (0.0112) | 0.0277 (0.0001) | 0.0638 (0.0018) | 0.1215 (0.0068) | 16 |
| later | inflated | 0.8896 (0.0021) | +0.3896 | 0.5135 (0.0112) | 0.0317 (0.0001) | 0.1174 (0.0021) | 0.1215 (0.0068) | 16 |
| first_seen | precise | 0.8476 (0.0023) | +0.3476 | 0.5080 (0.0112) | 0.0300 (0.0001) | not computed | not computed | 16 |
| first_seen | imprecise | 0.8474 (0.0023) | +0.3474 | 0.5080 (0.0112) | 0.0298 (0.0001) | not computed | not computed | 16 |
| first_seen | inflated | 0.8198 (0.0026) | +0.3198 | 0.5080 (0.0112) | 0.0261 (0.0002) | not computed | not computed | 16 |

### 2a.2 Within-relation and per-checkpoint declines

Source: `2a-decline.csv`, factor = founder. `decline_within`: relation fixed effects (the mean over relations of the within-relation early - late difference > 0); composition changes cannot produce it. `decline_checkpoint`: each checkpoint's mean, averaged per period. `diff_*`: the continuous early - late difference.

Constant truth ("false maturation"):

| holdout | founder | decline_within (MCSE) | excess over .5 | reference (MCSE) | diff_within (MCSE) | decline_checkpoint (MCSE) | excess over .5  | reference (MCSE)  | diff_checkpoint (MCSE) |
|---|---|---|---|---|---|---|---|---|---|
| none | precise | 0.7109 (0.0033) | +0.2109 | 0.5645 (0.0111) | 0.0107 (0.0001) | 0.8559 (0.0023) | +0.3559 | 0.5645 (0.0111) | 0.0293 (0.0001) |
| none | imprecise | 0.7385 (0.0033) | +0.2385 | 0.5645 (0.0111) | 0.0127 (0.0001) | 0.8712 (0.0023) | +0.3713 | 0.5645 (0.0111) | 0.0311 (0.0001) |
| none | inflated | 0.9842 (0.0010) | +0.4842 | 0.5645 (0.0111) | 0.0356 (0.0001) | 0.9923 (0.0007) | +0.4923 | 0.5645 (0.0111) | 0.0542 (0.0001) |
| source | precise | 0.6830 (0.0034) | +0.1830 | 0.5135 (0.0112) | 0.0098 (0.0001) | 0.8410 (0.0024) | +0.3410 | 0.5135 (0.0112) | 0.0271 (0.0001) |
| source | imprecise | 0.6923 (0.0034) | +0.1923 | 0.5135 (0.0112) | 0.0105 (0.0001) | 0.8447 (0.0024) | +0.3447 | 0.5135 (0.0112) | 0.0276 (0.0001) |
| source | inflated | 0.7778 (0.0029) | +0.2778 | 0.5135 (0.0112) | 0.0139 (0.0001) | 0.8896 (0.0021) | +0.3896 | 0.5135 (0.0112) | 0.0316 (0.0001) |
| later | precise | 0.6830 (0.0034) | +0.1830 | 0.5135 (0.0112) | 0.0098 (0.0001) | 0.8410 (0.0024) | +0.3410 | 0.5135 (0.0112) | 0.0271 (0.0001) |
| later | imprecise | 0.6923 (0.0034) | +0.1923 | 0.5135 (0.0112) | 0.0105 (0.0001) | 0.8447 (0.0024) | +0.3447 | 0.5135 (0.0112) | 0.0276 (0.0001) |
| later | inflated | 0.7778 (0.0029) | +0.2778 | 0.5135 (0.0112) | 0.0139 (0.0001) | 0.8896 (0.0021) | +0.3896 | 0.5135 (0.0112) | 0.0316 (0.0001) |
| first_seen | precise | 0.7026 (0.0032) | +0.2026 | 0.5080 (0.0112) | 0.0145 (0.0001) | 0.8476 (0.0023) | +0.3476 | 0.5080 (0.0112) | 0.0299 (0.0001) |
| first_seen | imprecise | 0.6964 (0.0033) | +0.1964 | 0.5080 (0.0112) | 0.0143 (0.0001) | 0.8474 (0.0023) | +0.3474 | 0.5080 (0.0112) | 0.0298 (0.0001) |
| first_seen | inflated | 0.6465 (0.0036) | +0.1465 | 0.5080 (0.0112) | 0.0103 (0.0002) | 0.8198 (0.0026) | +0.3198 | 0.5080 (0.0112) | 0.0261 (0.0002) |

Drift cells, as labelled by report.R (a direction check, not false maturation):

| truth | holdout | founder | label | decline (MCSE) | excess | decline_within (MCSE) | excess  | decline_checkpoint (MCSE) | excess   |
|---|---|---|---|---|---|---|---|---|---|
| away | none | precise | direction check (drift) | 0.3348 (0.0020) | -0.1652 | 0.0440 (0.0015) | -0.4560 | 0.3348 (0.0020) | -0.1652 |
| away | none | imprecise | direction check (drift) | 0.3336 (0.0021) | -0.1664 | 0.0244 (0.0011) | -0.4756 | 0.3336 (0.0021) | -0.1664 |
| away | none | inflated | direction check (drift) | 0.4413 (0.0020) | -0.0587 | 0.0513 (0.0016) | -0.4487 | 0.4413 (0.0020) | -0.0587 |
| away | source | precise | direction check (drift) | 0.5069 (0.0020) | +0.0069 | 0.0992 (0.0020) | -0.4008 | 0.5057 (0.0020) | +0.0057 |
| away | source | imprecise | direction check (drift) | 0.4890 (0.0018) | -0.0110 | 0.0597 (0.0017) | -0.4402 | 0.4881 (0.0018) | -0.0119 |
| away | source | inflated | direction check (drift) | 0.4333 (0.0021) | -0.0668 | 0.0560 (0.0016) | -0.4440 | 0.4310 (0.0021) | -0.0690 |
| away | later | precise | direction check (drift) | 0.5069 (0.0020) | +0.0069 | 0.0992 (0.0020) | -0.4008 | 0.5057 (0.0020) | +0.0057 |
| away | later | imprecise | direction check (drift) | 0.4890 (0.0018) | -0.0110 | 0.0597 (0.0017) | -0.4402 | 0.4881 (0.0018) | -0.0119 |
| away | later | inflated | direction check (drift) | 0.4333 (0.0021) | -0.0668 | 0.0560 (0.0016) | -0.4440 | 0.4310 (0.0021) | -0.0690 |
| away | first_seen | precise | direction check (drift) | 0.4329 (0.0023) | -0.0671 | 0.0421 (0.0015) | -0.4579 | 0.4323 (0.0023) | -0.0678 |
| away | first_seen | imprecise | direction check (drift) | 0.4472 (0.0023) | -0.0528 | 0.0458 (0.0016) | -0.4542 | 0.4466 (0.0023) | -0.0534 |
| away | first_seen | inflated | direction check (drift) | 0.2844 (0.0025) | -0.2156 | 0.0143 (0.0009) | -0.4857 | 0.2843 (0.0025) | -0.2157 |
| toward | none | precise | direction check (drift) | 0.9999 (0.0001) | +0.4999 | 0.9998 (0.0001) | +0.4998 | 0.9999 (0.0001) | +0.4999 |
| toward | none | imprecise | direction check (drift) | 1.0000 (0.0000) | +0.5000 | 1.0000 (0.0000) | +0.5000 | 1.0000 (0.0000) | +0.5000 |
| toward | none | inflated | direction check (drift) | 1.0000 (0.0000) | +0.5000 | 1.0000 (0.0000) | +0.5000 | 1.0000 (0.0000) | +0.5000 |
| toward | source | precise | direction check (drift) | 0.9993 (0.0002) | +0.4993 | 0.9982 (0.0003) | +0.4983 | 0.9993 (0.0002) | +0.4993 |
| toward | source | imprecise | direction check (drift) | 0.9998 (0.0001) | +0.4998 | 0.9993 (0.0002) | +0.4993 | 0.9998 (0.0001) | +0.4998 |
| toward | source | inflated | direction check (drift) | 0.9992 (0.0002) | +0.4992 | 0.9984 (0.0003) | +0.4984 | 0.9992 (0.0002) | +0.4992 |
| toward | later | precise | direction check (drift) | 0.9993 (0.0002) | +0.4993 | 0.9982 (0.0003) | +0.4983 | 0.9993 (0.0002) | +0.4993 |
| toward | later | imprecise | direction check (drift) | 0.9998 (0.0001) | +0.4998 | 0.9993 (0.0002) | +0.4993 | 0.9998 (0.0001) | +0.4998 |
| toward | later | inflated | direction check (drift) | 0.9992 (0.0002) | +0.4992 | 0.9984 (0.0003) | +0.4984 | 0.9992 (0.0002) | +0.4992 |
| toward | first_seen | precise | direction check (drift) | 0.9996 (0.0002) | +0.4996 | 0.9992 (0.0002) | +0.4992 | 0.9996 (0.0002) | +0.4996 |
| toward | first_seen | imprecise | direction check (drift) | 0.9990 (0.0002) | +0.4990 | 0.9990 (0.0002) | +0.4990 | 0.9990 (0.0002) | +0.4990 |
| toward | first_seen | inflated | direction check (drift) | 0.9984 (0.0003) | +0.4984 | 0.9981 (0.0003) | +0.4981 | 0.9984 (0.0003) | +0.4984 |

### 2a.3 Founder share of TQ

Source: `2a-decline.csv`, measure `founder_share` (computed at holdout `none`), factor = all and founder, every truth.

| truth | holdout | founder | founder share (MCSE) | cells |
|---|---|---|---|---|
| constant | none | all | 0.1585 (0.0001) | 48 |
| constant | none | precise | 0.1390 (0.0001) | 16 |
| constant | none | imprecise | 0.1418 (0.0002) | 16 |
| constant | none | inflated | 0.1946 (0.0002) | 16 |
| away | none | all | 0.0965 (0.0000) | 48 |
| away | none | precise | 0.0880 (0.0001) | 16 |
| away | none | imprecise | 0.0863 (0.0001) | 16 |
| away | none | inflated | 0.1152 (0.0001) | 16 |
| toward | none | all | 0.4403 (0.1032) | 48 |
| toward | none | precise | 0.5688 (0.0901) | 16 |
| toward | none | imprecise | 0.2987 (0.0729) | 16 |
| toward | none | inflated | 0.4533 (0.2870) | 16 |

### 2a.4 Precision manipulation check

Source: `2a-manipulation-check.csv`: constant truth, per-period means of the checkpoint SE (`checkpoint_se`, holdout `none`) and of the Wald-zone share (`zone`), by precision path. report.R averages the per-scope means with equal weight and computes no MCSE for this table (per-scope MCSEs are in `2a-periods.csv`, full report). "no value": report.R's `aggregate()` drops a period without a value (for example, a period with no scored row under that holdout).

| measure | holdout | precision | period 1 | period 2 | period 3 | period 4 | period 5 | period 6 |
|---|---|---|---|---|---|---|---|---|
| checkpoint_se | none | constant | 0.0453 | 0.0380 | 0.0383 | 0.0380 | 0.0379 | 0.0377 |
| checkpoint_se | none | declining | 0.0454 | 0.0512 | 0.0665 | 0.0875 | 0.1304 | 0.1599 |
| zone | none | constant | 0.0072 | 0.0004 | 0.0005 | 0.0004 | 0.0006 | 0.0006 |
| zone | none | declining | 0.0076 | 0.0052 | 0.0430 | 0.1393 | 0.3657 | 0.4651 |
| zone | source | constant | no value | 0.0004 | 0.0005 | 0.0004 | 0.0006 | 0.0006 |
| zone | source | declining | no value | 0.0052 | 0.0430 | 0.1393 | 0.3657 | 0.4651 |
| zone | later | constant | no value | 0.0004 | 0.0005 | 0.0004 | 0.0006 | 0.0006 |
| zone | later | declining | no value | 0.0052 | 0.0430 | 0.1393 | 0.3657 | 0.4651 |
| zone | first_seen | constant | no value | 0.0839 | 0.0841 | 0.0843 | 0.0843 | 0.0842 |
| zone | first_seen | declining | no value | 0.1534 | 0.2624 | 0.4241 | 0.5902 | 0.7408 |

## 2b. Recovery of the generative classes (amendment, sections 5.1 and 4.7)

### 2b.1 Main set: recall, balanced accuracy and macro-F1, with MCSEs

Source: `2b-recall.csv`, set = main. Recall: per class, the mean over its scenarios' cells (equal cell weights), MCSE sqrt(sum p(1-p)/n) / cells. BA and macro-F1 over the four classes; their MCSE is the SD over report.R's bootstrap resamples of programs within cells. Chance BA .25. The `role` column labels the tuned rule as a best case.

| rule | set | recall progressive (MCSE) | recall maturing (MCSE) | recall stagnant (MCSE) | recall degenerative (MCSE) | BA (MCSE) | macro-F1 (MCSE) | unclassified share | chance BA | role |
|---|---|---|---|---|---|---|---|---|---|---|
| legacy_none | main | 0.9560 (0.0005) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2390 (0.0001) | 0.1169 (0.0001) | 0.0728 | 0.2500 | historical rule (no provenance metadata) |
| v12_none | main | 0.5001 (0.0008) | 0.0407 (0.0007) | 0.0757 (0.0008) | 0.0095 (0.0003) | 0.1565 (0.0004) | 0.1896 (0.0005) | 0.6864 | 0.2500 | historical rule (no provenance metadata) |
| comparator | main | 0.2297 (0.0008) | 0.0571 (0.0008) | 0.7093 (0.0015) | 0.9436 (0.0006) | 0.4849 (0.0005) | 0.4280 (0.0005) | 0.0000 | 0.2500 | historical rule (no provenance metadata) |
| metadata | main | 1.0000 (0.0000) | 1.0000 (0.0000) | 0.0000 (0.0000) | 0.3333 (0.0000) | 0.5833 (0.0000) | 0.4821 (0.0000) | 0.0000 | 0.2500 | baseline: provenance metadata only |
| ac_nometa_apriori | main | 0.0000 (0.0000) | 0.8197 (0.0013) | 0.6796 (0.0013) | 0.6332 (0.0007) | 0.5331 (0.0005) | 0.4928 (0.0004) | 0.1375 | 0.2500 | baseline: accuracy features only (no metadata) |
| ac_bias_apriori | main | 0.9581 (0.0005) | 0.8197 (0.0013) | 0.6796 (0.0013) | 0.9375 (0.0006) | 0.8487 (0.0005) | 0.8630 (0.0005) | 0.0281 | 0.2500 | accuracy core, a priori thresholds |
| ac_meta_apriori | main | 0.8416 (0.0005) | 0.8337 (0.0011) | 0.6969 (0.0010) | 0.9133 (0.0005) | 0.8214 (0.0004) | 0.8333 (0.0004) | 0.0040 | 0.2500 | accuracy core, a priori thresholds |
| ac_bias_tuned | main | 0.9396 (0.0007) | 0.8661 (0.0012) | 0.8891 (0.0010) | 0.8710 (0.0007) | 0.8914 (0.0004) | 0.8898 (0.0004) | 0.0080 | 0.2500 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |

Programs per class: progressive 115,200; maturing 76,800; stagnant 76,800; degenerative 115,200.

Main-set confusion matrices (`2b-confusion.csv`): row share (count) of each label, by true class.

**legacy_none** (historical rule (no provenance metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.956 (110,126) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.044 (5,074) |
| maturing | 0.988 (75,892) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.012 (908) |
| stagnant | 0.794 (61,003) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.206 (15,797) |
| degenerative | 0.946 (109,005) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.054 (6,195) |

**v12_none** (historical rule (no provenance metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.500 (57,613) | 0.018 (2,112) | 0.004 (419) | 0.000 (2) | 0.478 (55,054) |
| maturing | 0.275 (21,094) | 0.041 (3,127) | 0.003 (259) | 0.000 (10) | 0.681 (52,310) |
| stagnant | 0.301 (23,112) | 0.041 (3,165) | 0.076 (5,810) | 0.004 (314) | 0.578 (44,399) |
| degenerative | 0.008 (947) | 0.005 (583) | 0.007 (777) | 0.009 (1,089) | 0.971 (111,804) |

**comparator** (historical rule (no provenance metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.230 (26,456) | 0.143 (16,497) | 0.551 (63,453) | 0.076 (8,794) | 0.000 (0) |
| maturing | 0.016 (1,238) | 0.057 (4,384) | 0.785 (60,324) | 0.141 (10,854) | 0.000 (0) |
| stagnant | 0.042 (3,236) | 0.087 (6,675) | 0.709 (54,471) | 0.162 (12,418) | 0.000 (0) |
| degenerative | 0.001 (78) | 0.002 (265) | 0.053 (6,153) | 0.944 (108,704) | 0.000 (0) |

**metadata** (baseline: provenance metadata only)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 1.000 (115,198) | 0.000 (0) | 0.000 (0) | 0.000 (2) | 0.000 (0) |
| maturing | 0.000 (0) | 1.000 (76,800) | 0.000 (0) | 0.000 (0) | 0.000 (0) |
| stagnant | 0.500 (38,400) | 0.500 (38,400) | 0.000 (0) | 0.000 (0) | 0.000 (0) |
| degenerative | 0.000 (0) | 0.667 (76,800) | 0.000 (0) | 0.333 (38,400) | 0.000 (0) |

**ac_nometa_apriori** (baseline: accuracy features only (no metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.000 (0) | 0.617 (71,035) | 0.004 (493) | 0.038 (4,434) | 0.341 (39,238) |
| maturing | 0.000 (0) | 0.820 (62,950) | 0.012 (885) | 0.091 (7,008) | 0.078 (5,957) |
| stagnant | 0.000 (0) | 0.204 (15,689) | 0.680 (52,194) | 0.061 (4,663) | 0.055 (4,254) |
| degenerative | 0.000 (0) | 0.300 (34,573) | 0.038 (4,345) | 0.633 (72,939) | 0.029 (3,343) |

**ac_bias_apriori** (accuracy core, a priori thresholds)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.958 (110,376) | 0.028 (3,246) | 0.000 (51) | 0.008 (979) | 0.005 (548) |
| maturing | 0.000 (0) | 0.820 (62,950) | 0.012 (885) | 0.091 (7,008) | 0.078 (5,957) |
| stagnant | 0.004 (276) | 0.204 (15,687) | 0.680 (52,194) | 0.061 (4,663) | 0.052 (3,980) |
| degenerative | 0.000 (0) | 0.026 (2,975) | 0.034 (3,927) | 0.938 (108,005) | 0.003 (293) |

**ac_meta_apriori** (accuracy core, a priori thresholds)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.842 (96,951) | 0.018 (2,121) | 0.003 (335) | 0.136 (15,710) | 0.001 (83) |
| maturing | 0.000 (0) | 0.834 (64,032) | 0.022 (1,708) | 0.138 (10,622) | 0.006 (438) |
| stagnant | 0.001 (77) | 0.050 (3,816) | 0.697 (53,524) | 0.242 (18,579) | 0.010 (804) |
| degenerative | 0.000 (0) | 0.081 (9,331) | 0.004 (441) | 0.913 (105,216) | 0.002 (212) |

**ac_bias_tuned** (BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.940 (108,238) | 0.056 (6,435) | 0.002 (287) | 0.002 (238) | 0.000 (2) |
| maturing | 0.000 (0) | 0.866 (66,514) | 0.080 (6,125) | 0.027 (2,102) | 0.027 (2,059) |
| stagnant | 0.007 (552) | 0.070 (5,408) | 0.889 (68,281) | 0.021 (1,645) | 0.012 (914) |
| degenerative | 0.000 (0) | 0.006 (648) | 0.123 (14,122) | 0.871 (100,344) | 0.001 (86) |

### 2b.2 Collapsed comparison

Source: `2b-collapsed-recall.csv` and `2b-collapsed-confusion.csv`. Classes {maturing, stagnant} = no_change, progressive, degenerative; chance BA .333. This is the fair test of the change-based rules, which cannot produce the maturing class (section 9, item 2). Main set first, then the secondary set.

| rule | set | recall progressive (MCSE) | recall no_change (MCSE) | recall degenerative (MCSE) | BA (MCSE) | macro-F1 (MCSE) | unclassified share | chance BA | role |
|---|---|---|---|---|---|---|---|---|---|
| legacy_none | main | 0.9560 (0.0005) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.3187 (0.0002) | 0.1558 (0.0001) | 0.0728 | 0.3333 | historical rule (no provenance metadata) |
| v12_none | main | 0.5001 (0.0008) | 0.0805 (0.0006) | 0.0095 (0.0003) | 0.1967 (0.0003) | 0.2310 (0.0004) | 0.6864 | 0.3333 | historical rule (no provenance metadata) |
| comparator | main | 0.2297 (0.0008) | 0.8194 (0.0009) | 0.9436 (0.0006) | 0.6642 (0.0005) | 0.6331 (0.0006) | 0.0000 | 0.3333 | historical rule (no provenance metadata) |
| metadata | main | 1.0000 (0.0000) | 0.7500 (0.0000) | 0.3333 (0.0000) | 0.6944 (0.0000) | 0.6746 (0.0000) | 0.0000 | 0.3333 | baseline: provenance metadata only |
| ac_nometa_apriori | main | 0.0000 (0.0000) | 0.8575 (0.0008) | 0.6332 (0.0007) | 0.4969 (0.0004) | 0.4600 (0.0003) | 0.1375 | 0.3333 | baseline: accuracy features only (no metadata) |
| ac_bias_apriori | main | 0.9581 (0.0005) | 0.8575 (0.0008) | 0.9375 (0.0006) | 0.9177 (0.0004) | 0.9282 (0.0004) | 0.0281 | 0.3333 | accuracy core, a priori thresholds |
| ac_meta_apriori | main | 0.8416 (0.0005) | 0.8013 (0.0007) | 0.9133 (0.0005) | 0.8521 (0.0003) | 0.8529 (0.0003) | 0.0040 | 0.3333 | accuracy core, a priori thresholds |
| ac_bias_tuned | main | 0.9396 (0.0007) | 0.9527 (0.0005) | 0.8710 (0.0007) | 0.9211 (0.0004) | 0.9304 (0.0003) | 0.0080 | 0.3333 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| legacy_source | secondary | 0.9560 (0.0005) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.3187 (0.0002) | 0.1559 (0.0001) | 0.0733 | 0.3333 | historical rule (no provenance metadata) |
| legacy_later | secondary | 0.9560 (0.0005) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.3187 (0.0002) | 0.1559 (0.0001) | 0.0733 | 0.3333 | historical rule (no provenance metadata) |
| legacy_years_none | secondary | 0.9702 (0.0005) | 0.0000 (0.0000) | 0.0219 (0.0004) | 0.3307 (0.0002) | 0.1716 (0.0002) | 0.0516 | 0.3333 | historical rule (no provenance metadata) |
| v12_none_h0025 | secondary | 0.5016 (0.0008) | 0.0830 (0.0006) | 0.0122 (0.0003) | 0.1989 (0.0003) | 0.2343 (0.0005) | 0.6830 | 0.3333 | historical rule (no provenance metadata) |
| v12_none_h01 | secondary | 0.4700 (0.0009) | 0.1152 (0.0006) | 0.0058 (0.0002) | 0.1970 (0.0004) | 0.2405 (0.0004) | 0.6806 | 0.3333 | historical rule (no provenance metadata) |
| v12_source | secondary | 0.7701 (0.0007) | 0.1546 (0.0008) | 0.0120 (0.0003) | 0.3122 (0.0003) | 0.2855 (0.0005) | 0.4124 | 0.3333 | historical rule (no provenance metadata) |
| v12_later | secondary | 0.7701 (0.0007) | 0.1546 (0.0008) | 0.0120 (0.0003) | 0.3122 (0.0003) | 0.2855 (0.0005) | 0.4124 | 0.3333 | historical rule (no provenance metadata) |
| legacy_none_gated | secondary | 1.0000 (0.0000) | 0.0000 (0.0000) | 0.3333 (0.0000) | 0.4444 (0.0000) | 0.3384 (0.0000) | 0.0355 | 0.3333 | historical rule + the same provenance gate as the accuracy core |
| v12_none_gated | secondary | 1.0000 (0.0000) | 0.0259 (0.0004) | 0.3428 (0.0003) | 0.4562 (0.0001) | 0.4506 (0.0003) | 0.4250 | 0.3333 | historical rule + the same provenance gate as the accuracy core |
| comparator_gated | secondary | 1.0000 (0.0000) | 0.6243 (0.0008) | 0.9825 (0.0004) | 0.8689 (0.0003) | 0.8450 (0.0004) | 0.0000 | 0.3333 | historical rule + the same provenance gate as the accuracy core |
| ac_calibration_apriori | secondary | 0.8694 (0.0007) | 0.8718 (0.0008) | 0.9266 (0.0006) | 0.8893 (0.0004) | 0.9040 (0.0004) | 0.0260 | 0.3333 | accuracy core, a priori thresholds |
| ac_calibration_tuned | secondary | 0.9199 (0.0007) | 0.9160 (0.0007) | 0.8998 (0.0007) | 0.9119 (0.0004) | 0.9206 (0.0003) | 0.0111 | 0.3333 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| ac_meta_tuned | secondary | 0.8284 (0.0006) | 0.9126 (0.0005) | 0.8311 (0.0006) | 0.8574 (0.0003) | 0.8634 (0.0003) | 0.0007 | 0.3333 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |

Programs per class: progressive 115,200; no_change 153,600; degenerative 115,200.

Main-set collapsed confusion matrices:

**legacy_none** (historical rule (no provenance metadata))

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.956 (110,126) | 0.000 (0) | 0.000 (0) | 0.044 (5,074) |
| no_change | 0.891 (136,895) | 0.000 (0) | 0.000 (0) | 0.109 (16,705) |
| degenerative | 0.946 (109,005) | 0.000 (0) | 0.000 (0) | 0.054 (6,195) |

**v12_none** (historical rule (no provenance metadata))

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.500 (57,613) | 0.022 (2,531) | 0.000 (2) | 0.478 (55,054) |
| no_change | 0.288 (44,206) | 0.080 (12,361) | 0.002 (324) | 0.630 (96,709) |
| degenerative | 0.008 (947) | 0.012 (1,360) | 0.009 (1,089) | 0.971 (111,804) |

**comparator** (historical rule (no provenance metadata))

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.230 (26,456) | 0.694 (79,950) | 0.076 (8,794) | 0.000 (0) |
| no_change | 0.029 (4,474) | 0.819 (125,854) | 0.152 (23,272) | 0.000 (0) |
| degenerative | 0.001 (78) | 0.056 (6,418) | 0.944 (108,704) | 0.000 (0) |

**metadata** (baseline: provenance metadata only)

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 1.000 (115,198) | 0.000 (0) | 0.000 (2) | 0.000 (0) |
| no_change | 0.250 (38,400) | 0.750 (115,200) | 0.000 (0) | 0.000 (0) |
| degenerative | 0.000 (0) | 0.667 (76,800) | 0.333 (38,400) | 0.000 (0) |

**ac_nometa_apriori** (baseline: accuracy features only (no metadata))

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.000 (0) | 0.621 (71,528) | 0.038 (4,434) | 0.341 (39,238) |
| no_change | 0.000 (0) | 0.858 (131,718) | 0.076 (11,671) | 0.066 (10,211) |
| degenerative | 0.000 (0) | 0.338 (38,918) | 0.633 (72,939) | 0.029 (3,343) |

**ac_bias_apriori** (accuracy core, a priori thresholds)

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.958 (110,376) | 0.029 (3,297) | 0.008 (979) | 0.005 (548) |
| no_change | 0.002 (276) | 0.858 (131,716) | 0.076 (11,671) | 0.065 (9,937) |
| degenerative | 0.000 (0) | 0.060 (6,902) | 0.938 (108,005) | 0.003 (293) |

**ac_meta_apriori** (accuracy core, a priori thresholds)

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.842 (96,951) | 0.021 (2,456) | 0.136 (15,710) | 0.001 (83) |
| no_change | 0.001 (77) | 0.801 (123,080) | 0.190 (29,201) | 0.008 (1,242) |
| degenerative | 0.000 (0) | 0.085 (9,772) | 0.913 (105,216) | 0.002 (212) |

**ac_bias_tuned** (BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand)

| truth / label | progressive | no_change | degenerative | unclassified |
|---|---|---|---|---|
| progressive | 0.940 (108,238) | 0.058 (6,722) | 0.002 (238) | 0.000 (2) |
| no_change | 0.004 (552) | 0.953 (146,328) | 0.024 (3,747) | 0.019 (2,973) |
| degenerative | 0.000 (0) | 0.128 (14,770) | 0.871 (100,344) | 0.001 (86) |

### 2b.3 Metadata-silent subset

Source: `2b-metadata-silent.csv` (subset: metadata-silent (M, M_scope, S1, D1, D2)). Scenarios without prospective content, where only accuracy can decide (section 4.5). report.R computes no bootstrap MCSE for BA and macro-F1 in this table. The table has no `role` column; the `role` shown is report.R's `rule_role()` of the rule name, so the tuned rules (`_tuned`) are labelled BEST CASE, as in every other table (sections 4.4 and 13).

**WITHHELD: known defect in report.R.** report.R builds this table with `recall_rows(L[silent, ], truth[silent], cell[silent], c("maturing", "stagnant", "degenerative"))`. The label codes in `L` index the five labels (progressive, maturing, stagnant, degenerative, unclassified), but `recall_rows()` maps them onto `c(classes, "unclassified")`. Every label is therefore shifted by one class: a program labelled progressive counts as maturing, maturing as stagnant, stagnant as degenerative, degenerative as unclassified, and unclassified becomes NA. On a synthetic check, a rule that is always right gets recall 0, and a rule that always says progressive gets maturing recall 1. The table's recall, BA, macro-F1 and unclassified share are therefore not the quantities of section 4.5. Correcting report.R and rerunning it is the author's decision (a deviation after the freeze, to be reported with its reason and date). After that, rerun this script with `--metadata-silent-fixed`.

### 2b.4 Held-out scenarios (2bh): recall

Source: `2bh-recall.csv`, `2bh-collapsed-recall.csv` and `2bh-confusion.csv`. One held-out scenario per class (P4 progressive, S3 stagnant, D4 degenerative, M2 maturing; section 6). Tuned thresholds come from the 2b calibration programs only. report.R computes no bootstrap MCSE for the collapsed BA here. Main set first.

| rule | set | recall progressive (MCSE) | recall maturing (MCSE) | recall stagnant (MCSE) | recall degenerative (MCSE) | BA (MCSE) | macro-F1 (MCSE) | unclassified share | chance BA | role |
|---|---|---|---|---|---|---|---|---|---|---|
| legacy_none | main | 0.8525 (0.0023) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2131 (0.0006) | 0.1120 (0.0003) | 0.2986 | 0.2500 | historical rule (no provenance metadata) |
| v12_none | main | 0.9397 (0.0016) | 0.0001 (0.0001) | 0.7972 (0.0024) | 0.0162 (0.0009) | 0.4383 (0.0008) | 0.4490 (0.0007) | 0.5088 | 0.2500 | historical rule (no provenance metadata) |
| comparator | main | 0.8016 (0.0025) | 0.1415 (0.0025) | 0.7185 (0.0030) | 0.9926 (0.0006) | 0.6635 (0.0011) | 0.6250 (0.0012) | 0.0000 | 0.2500 | historical rule (no provenance metadata) |
| metadata | main | 1.0000 (0.0000) | 1.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.5000 (0.0000) | 0.3333 (0.0000) | 0.0000 | 0.2500 | baseline: provenance metadata only |
| ac_nometa_apriori | main | 0.0000 (0.0000) | 0.7425 (0.0029) | 0.8902 (0.0020) | 0.9649 (0.0013) | 0.6494 (0.0010) | 0.6597 (0.0009) | 0.2765 | 0.2500 | baseline: accuracy features only (no metadata) |
| ac_bias_apriori | main | 0.9479 (0.0015) | 0.7425 (0.0029) | 0.8902 (0.0020) | 0.9649 (0.0013) | 0.8864 (0.0011) | 0.9031 (0.0010) | 0.0397 | 0.2500 | accuracy core, a priori thresholds |
| ac_meta_apriori | main | 0.9922 (0.0006) | 0.8354 (0.0023) | 0.9854 (0.0009) | 0.9985 (0.0003) | 0.9529 (0.0006) | 0.9554 (0.0006) | 0.0065 | 0.2500 | accuracy core, a priori thresholds |
| ac_bias_tuned | main | 0.8996 (0.0021) | 0.8380 (0.0025) | 0.9721 (0.0011) | 0.8578 (0.0024) | 0.8919 (0.0011) | 0.8985 (0.0010) | 0.0136 | 0.2500 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| legacy_source | secondary | 0.8525 (0.0023) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2131 (0.0006) | 0.1122 (0.0003) | 0.3006 | 0.2500 | historical rule (no provenance metadata) |
| legacy_later | secondary | 0.8525 (0.0023) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2131 (0.0006) | 0.1122 (0.0003) | 0.3006 | 0.2500 | historical rule (no provenance metadata) |
| legacy_years_none | secondary | 0.9128 (0.0018) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.1212 (0.0020) | 0.2585 (0.0007) | 0.1579 (0.0007) | 0.1528 | 0.2500 | historical rule (no provenance metadata) |
| v12_none_h0025 | secondary | 0.9723 (0.0011) | 0.0003 (0.0001) | 0.6093 (0.0029) | 0.0354 (0.0013) | 0.4043 (0.0008) | 0.4267 (0.0009) | 0.5306 | 0.2500 | historical rule (no provenance metadata) |
| v12_none_h01 | secondary | 0.8161 (0.0019) | 0.0000 (0.0000) | 0.9308 (0.0016) | 0.0036 (0.0004) | 0.4376 (0.0006) | 0.4199 (0.0006) | 0.4528 | 0.2500 | historical rule (no provenance metadata) |
| v12_source | secondary | 0.9397 (0.0016) | 0.0004 (0.0001) | 0.7972 (0.0024) | 0.0162 (0.0009) | 0.4384 (0.0008) | 0.3965 (0.0007) | 0.3488 | 0.2500 | historical rule (no provenance metadata) |
| v12_later | secondary | 0.9397 (0.0016) | 0.0004 (0.0001) | 0.7972 (0.0024) | 0.0162 (0.0009) | 0.4384 (0.0008) | 0.3965 (0.0007) | 0.3488 | 0.2500 | historical rule (no provenance metadata) |
| legacy_none_gated | secondary | 1.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2500 (0.0000) | 0.1138 (0.0001) | 0.1514 | 0.2500 | historical rule + the same provenance gate as the accuracy core |
| v12_none_gated | secondary | 1.0000 (0.0000) | 0.0001 (0.0001) | 0.7972 (0.0024) | 0.0000 (0.0000) | 0.4493 (0.0006) | 0.3792 (0.0004) | 0.2572 | 0.2500 | historical rule + the same provenance gate as the accuracy core |
| comparator_gated | secondary | 1.0000 (0.0000) | 0.1415 (0.0025) | 0.7185 (0.0030) | 0.0000 (0.0000) | 0.4650 (0.0009) | 0.3768 (0.0010) | 0.0000 | 0.2500 | historical rule + the same provenance gate as the accuracy core |
| ac_calibration_apriori | secondary | 0.7703 (0.0026) | 0.8831 (0.0022) | 0.5430 (0.0032) | 0.9360 (0.0017) | 0.7831 (0.0013) | 0.8060 (0.0013) | 0.0717 | 0.2500 | accuracy core, a priori thresholds |
| ac_calibration_tuned | secondary | 0.8151 (0.0026) | 0.8666 (0.0024) | 0.6287 (0.0031) | 0.9027 (0.0020) | 0.8033 (0.0012) | 0.8245 (0.0012) | 0.0564 | 0.2500 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| ac_meta_tuned | secondary | 0.9486 (0.0015) | 0.9267 (0.0017) | 0.9996 (0.0001) | 0.9647 (0.0013) | 0.9599 (0.0007) | 0.9607 (0.0007) | 0.0017 | 0.2500 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |

Programs per class: progressive 19,200; maturing 19,200; stagnant 19,200; degenerative 19,200.

Collapsed comparison on the held-out scenarios:

| rule | set | recall progressive (MCSE) | recall no_change (MCSE) | recall degenerative (MCSE) | BA (MCSE) | macro-F1 (MCSE) | unclassified share | chance BA | role |
|---|---|---|---|---|---|---|---|---|---|
| legacy_none | main | 0.8525 (0.0023) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2842 (not computed) | 0.1493 (not computed) | 0.2986 | 0.3333 | historical rule (no provenance metadata) |
| v12_none | main | 0.9397 (0.0016) | 0.4027 (0.0012) | 0.0162 (0.0009) | 0.4529 (not computed) | 0.4982 (not computed) | 0.5088 | 0.3333 | historical rule (no provenance metadata) |
| comparator | main | 0.8016 (0.0025) | 0.7618 (0.0020) | 0.9926 (0.0006) | 0.8520 (not computed) | 0.8334 (not computed) | 0.0000 | 0.3333 | historical rule (no provenance metadata) |
| metadata | main | 1.0000 (0.0000) | 1.0000 (0.0000) | 0.0000 (0.0000) | 0.6667 (not computed) | 0.5556 (not computed) | 0.0000 | 0.3333 | baseline: provenance metadata only |
| ac_nometa_apriori | main | 0.0000 (0.0000) | 0.8308 (0.0017) | 0.9649 (0.0013) | 0.5986 (not computed) | 0.5948 (not computed) | 0.2765 | 0.3333 | baseline: accuracy features only (no metadata) |
| ac_bias_apriori | main | 0.9479 (0.0015) | 0.8308 (0.0017) | 0.9649 (0.0013) | 0.9145 (not computed) | 0.9193 (not computed) | 0.0397 | 0.3333 | accuracy core, a priori thresholds |
| ac_meta_apriori | main | 0.9922 (0.0006) | 0.9178 (0.0012) | 0.9985 (0.0003) | 0.9695 (not computed) | 0.9618 (not computed) | 0.0065 | 0.3333 | accuracy core, a priori thresholds |
| ac_bias_tuned | main | 0.8996 (0.0021) | 0.9416 (0.0011) | 0.8578 (0.0024) | 0.8997 (not computed) | 0.9177 (not computed) | 0.0136 | 0.3333 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| legacy_source | secondary | 0.8525 (0.0023) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2842 (not computed) | 0.1497 (not computed) | 0.3006 | 0.3333 | historical rule (no provenance metadata) |
| legacy_later | secondary | 0.8525 (0.0023) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.2842 (not computed) | 0.1497 (not computed) | 0.3006 | 0.3333 | historical rule (no provenance metadata) |
| legacy_years_none | secondary | 0.9128 (0.0018) | 0.0000 (0.0000) | 0.1212 (0.0020) | 0.3447 (not computed) | 0.2105 (not computed) | 0.1528 | 0.3333 | historical rule (no provenance metadata) |
| v12_none_h0025 | secondary | 0.9723 (0.0011) | 0.3057 (0.0015) | 0.0354 (0.0013) | 0.4378 (not computed) | 0.4725 (not computed) | 0.5306 | 0.3333 | historical rule (no provenance metadata) |
| v12_none_h01 | secondary | 0.8161 (0.0019) | 0.4933 (0.0011) | 0.0036 (0.0004) | 0.4377 (not computed) | 0.4865 (not computed) | 0.4528 | 0.3333 | historical rule (no provenance metadata) |
| v12_source | secondary | 0.9397 (0.0016) | 0.4055 (0.0013) | 0.0162 (0.0009) | 0.4538 (not computed) | 0.4297 (not computed) | 0.3488 | 0.3333 | historical rule (no provenance metadata) |
| v12_later | secondary | 0.9397 (0.0016) | 0.4055 (0.0013) | 0.0162 (0.0009) | 0.4538 (not computed) | 0.4297 (not computed) | 0.3488 | 0.3333 | historical rule (no provenance metadata) |
| legacy_none_gated | secondary | 1.0000 (0.0000) | 0.0000 (0.0000) | 0.0000 (0.0000) | 0.3333 (not computed) | 0.1517 (not computed) | 0.1514 | 0.3333 | historical rule + the same provenance gate as the accuracy core |
| v12_none_gated | secondary | 1.0000 (0.0000) | 0.4027 (0.0012) | 0.0000 (0.0000) | 0.4676 (not computed) | 0.4026 (not computed) | 0.2572 | 0.3333 | historical rule + the same provenance gate as the accuracy core |
| comparator_gated | secondary | 1.0000 (0.0000) | 0.7618 (0.0020) | 0.0000 (0.0000) | 0.5873 (not computed) | 0.5051 (not computed) | 0.0000 | 0.3333 | historical rule + the same provenance gate as the accuracy core |
| ac_calibration_apriori | secondary | 0.7703 (0.0026) | 0.7273 (0.0019) | 0.9360 (0.0017) | 0.8112 (not computed) | 0.8328 (not computed) | 0.0717 | 0.3333 | accuracy core, a priori thresholds |
| ac_calibration_tuned | secondary | 0.8151 (0.0026) | 0.7835 (0.0017) | 0.9027 (0.0020) | 0.8337 (not computed) | 0.8558 (not computed) | 0.0564 | 0.3333 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| ac_meta_tuned | secondary | 0.9486 (0.0015) | 0.9739 (0.0007) | 0.9647 (0.0013) | 0.9624 (not computed) | 0.9663 (not computed) | 0.0017 | 0.3333 | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |

Main-set confusion matrices on the held-out scenarios:

**legacy_none** (historical rule (no provenance metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.853 (16,368) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.147 (2,832) |
| maturing | 0.983 (18,883) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.017 (317) |
| stagnant | 0.411 (7,889) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.589 (11,311) |
| degenerative | 0.559 (10,724) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.441 (8,476) |

**v12_none** (historical rule (no provenance metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.940 (18,042) | 0.005 (104) | 0.003 (57) | 0.000 (0) | 0.052 (997) |
| maturing | 0.108 (2,076) | 0.000 (2) | 0.008 (156) | 0.000 (2) | 0.884 (16,964) |
| stagnant | 0.049 (937) | 0.000 (0) | 0.797 (15,307) | 0.009 (168) | 0.145 (2,788) |
| degenerative | 0.000 (0) | 0.000 (3) | 0.029 (558) | 0.016 (311) | 0.955 (18,328) |

**comparator** (historical rule (no provenance metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.802 (15,390) | 0.147 (2,829) | 0.048 (930) | 0.003 (51) | 0.000 (0) |
| maturing | 0.027 (515) | 0.141 (2,716) | 0.575 (11,042) | 0.257 (4,927) | 0.000 (0) |
| stagnant | 0.047 (910) | 0.089 (1,700) | 0.719 (13,796) | 0.146 (2,794) | 0.000 (0) |
| degenerative | 0.000 (3) | 0.001 (10) | 0.007 (129) | 0.993 (19,058) | 0.000 (0) |

**metadata** (baseline: provenance metadata only)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 1.000 (19,200) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.000 (0) |
| maturing | 0.000 (0) | 1.000 (19,200) | 0.000 (0) | 0.000 (0) | 0.000 (0) |
| stagnant | 0.000 (0) | 1.000 (19,200) | 0.000 (0) | 0.000 (0) | 0.000 (0) |
| degenerative | 1.000 (19,200) | 0.000 (0) | 0.000 (0) | 0.000 (0) | 0.000 (0) |

**ac_nometa_apriori** (baseline: accuracy features only (no metadata))

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.000 (0) | 0.043 (824) | 0.001 (27) | 0.002 (45) | 0.953 (18,304) |
| maturing | 0.000 (0) | 0.743 (14,256) | 0.008 (156) | 0.142 (2,725) | 0.107 (2,063) |
| stagnant | 0.000 (0) | 0.021 (398) | 0.890 (17,091) | 0.045 (855) | 0.045 (856) |
| degenerative | 0.000 (0) | 0.006 (116) | 0.028 (542) | 0.965 (18,527) | 0.001 (15) |

**ac_bias_apriori** (accuracy core, a priori thresholds)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.948 (18,200) | 0.042 (811) | 0.001 (27) | 0.002 (45) | 0.006 (117) |
| maturing | 0.000 (0) | 0.743 (14,256) | 0.008 (156) | 0.142 (2,725) | 0.107 (2,063) |
| stagnant | 0.000 (0) | 0.021 (398) | 0.890 (17,091) | 0.045 (855) | 0.045 (856) |
| degenerative | 0.000 (5) | 0.006 (113) | 0.028 (541) | 0.965 (18,527) | 0.001 (14) |

**ac_meta_apriori** (accuracy core, a priori thresholds)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.992 (19,050) | 0.006 (122) | 0.001 (10) | 0.000 (0) | 0.001 (18) |
| maturing | 0.000 (0) | 0.835 (16,040) | 0.015 (284) | 0.130 (2,491) | 0.020 (385) |
| stagnant | 0.000 (0) | 0.000 (1) | 0.985 (18,920) | 0.010 (183) | 0.005 (96) |
| degenerative | 0.000 (0) | 0.000 (0) | 0.001 (28) | 0.999 (19,172) | 0.000 (0) |

**ac_bias_tuned** (BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand)

| truth / label | progressive | maturing | stagnant | degenerative | unclassified |
|---|---|---|---|---|---|
| progressive | 0.900 (17,273) | 0.090 (1,722) | 0.010 (189) | 0.001 (16) | 0.000 (0) |
| maturing | 0.000 (0) | 0.838 (16,089) | 0.069 (1,333) | 0.051 (971) | 0.042 (807) |
| stagnant | 0.000 (0) | 0.004 (73) | 0.972 (18,664) | 0.012 (229) | 0.012 (234) |
| degenerative | 0.001 (16) | 0.002 (37) | 0.139 (2,675) | 0.858 (16,469) | 0.000 (3) |

### 2b.5 Tuned accuracy core: BEST CASE only

**Labelled best case, not a neutral competitor.** The tuned rules use thresholds tuned on the calibration programs (stream base 372000) and the estimand that defines the classes (sections 4.4 and 9, item 5). Source: `2b-ac-thresholds.csv` (a priori and tuned thresholds; `calibration_ba` is the tuning objective on the calibration programs) and the tuned rows of the recall tables.

| thresholds | g | c | b_N | s_N | s_A | r | calibration_ba |
|---|---|---|---|---|---|---|---|
| apriori | 0.05 | 0.5 | 0.1 | 0 | 0.01 | 1.96 | NA |
| tuned_bias | 0.08 | 0.25 | 0.1 | 0 | 0 | 0 | 0.89 |
| tuned_calibration | 0.06 | 0.25 | 0.1 | 0 | 0 | 0 | 0.875 |
| tuned_meta_bias | 0.08 | 0.5 | 0.1 | 0 | 0 | 1 | 0.846 |

| table | rule | set | BA (MCSE) | macro-F1 (MCSE) | role |
|---|---|---|---|---|---|
| 2b-recall.csv | ac_bias_tuned | main | 0.8914 (0.0004) | 0.8898 (0.0004) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2b-recall.csv | ac_calibration_tuned | secondary | 0.8756 (0.0005) | 0.8771 (0.0005) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2b-recall.csv | ac_meta_tuned | secondary | 0.8453 (0.0004) | 0.8419 (0.0004) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2b-collapsed-recall.csv | ac_bias_tuned | main | 0.9211 (0.0004) | 0.9304 (0.0003) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2b-collapsed-recall.csv | ac_calibration_tuned | secondary | 0.9119 (0.0004) | 0.9206 (0.0003) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2b-collapsed-recall.csv | ac_meta_tuned | secondary | 0.8574 (0.0003) | 0.8634 (0.0003) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2bh-recall.csv | ac_bias_tuned | main | 0.8919 (0.0011) | 0.8985 (0.0010) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2bh-recall.csv | ac_calibration_tuned | secondary | 0.8033 (0.0012) | 0.8245 (0.0012) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2bh-recall.csv | ac_meta_tuned | secondary | 0.9599 (0.0007) | 0.9607 (0.0007) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2bh-collapsed-recall.csv | ac_bias_tuned | main | 0.8997 (not computed) | 0.9177 (not computed) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2bh-collapsed-recall.csv | ac_calibration_tuned | secondary | 0.8337 (not computed) | 0.8558 (not computed) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |
| 2bh-collapsed-recall.csv | ac_meta_tuned | secondary | 0.9624 (not computed) | 0.9663 (not computed) | BEST CASE: thresholds tuned on calibration seeds; uses the class-defining estimand |

### 2b.6 Rank reversals (critique A)

Source: `2b-magnitude-rank-reversal.csv`. P(the measure ranks a large-magnitude stagnant, respectively degenerative, program above a small-magnitude progressive one), within matched founder x precision x tau x frequency x overlap combinations, averaged over combinations; MCSE from Hanley-McNeil SEs, sqrt(sum se^2) / combinations. For `study_crps_mean`, lower ranks higher.

| comparison | measure | P(ranks worse program higher) (MCSE) | matched combinations |
|---|---|---|---|
| large-magnitude stagnant vs small-magnitude progressive | meta_none_hq_mean | 0.9988 (0.0001) | 48 |
| large-magnitude stagnant vs small-magnitude progressive | study_hq_mean | 0.9865 (0.0004) | 48 |
| large-magnitude stagnant vs small-magnitude progressive | study_crps_mean | 0.0139 (0.0004) | 48 |
| large-magnitude stagnant vs small-magnitude progressive | study_skill_crps | 0.0177 (0.0004) | 48 |
| large-magnitude degenerative vs small-magnitude progressive | meta_none_hq_mean | 0.9613 (0.0006) | 48 |
| large-magnitude degenerative vs small-magnitude progressive | study_hq_mean | 0.8817 (0.0010) | 48 |
| large-magnitude degenerative vs small-magnitude progressive | study_crps_mean | 0.0095 (0.0003) | 48 |
| large-magnitude degenerative vs small-magnitude progressive | study_skill_crps | 0.0485 (0.0006) | 48 |

## 2c. Revision inference: type I error by clustering choice under overlap (amendment, section 5.3)

Source: `2c-summary.csv`, revision = lateral (role: type I error). Rejection at two-sided .05 with t on G - 1 df (`reject_t`) and with normal critical values (`reject_normal`), averaged over cells with equal weight. report.R's MCSE refers to `reject_t`. Every gain report.R tabulated is shown.

| gain | level | cluster | overlap | reject_t (MCSE) | reject_normal | cells | role |
|---|---|---|---|---|---|---|---|
| crps_gain | meta | relation | 0 | 0.0488 (0.0023) | 0.0998 | 9 | type I error |
| crps_gain | meta | relation | 0.5 | 0.0509 (0.0023) | 0.1008 | 9 | type I error |
| crps_gain | meta | relation | 0.8 | 0.0534 (0.0024) | 0.1064 | 9 | type I error |
| crps_gain | meta | row | 0 | 0.0517 (0.0023) | 0.0582 | 9 | type I error |
| crps_gain | meta | row | 0.5 | 0.1868 (0.0041) | 0.2012 | 9 | type I error |
| crps_gain | meta | row | 0.8 | 0.3153 (0.0049) | 0.3316 | 9 | type I error |
| crps_gain | meta | source | 0 | 0.0533 (0.0024) | 0.1348 | 9 | type I error |
| crps_gain | meta | source | 0.5 | 0.1882 (0.0041) | 0.3209 | 9 | type I error |
| crps_gain | meta | source | 0.8 | 0.3769 (0.0051) | 0.5280 | 9 | type I error |
| crps_gain | study | relation | 0 | 0.0506 (0.0023) | 0.0987 | 9 | type I error |
| crps_gain | study | relation | 0.5 | 0.0519 (0.0023) | 0.1058 | 9 | type I error |
| crps_gain | study | relation | 0.8 | 0.0511 (0.0023) | 0.1058 | 9 | type I error |
| crps_gain | study | sample | 0 | 0.0503 (0.0023) | 0.0514 | 9 | type I error |
| crps_gain | study | sample | 0.5 | 0.0554 (0.0024) | 0.0568 | 9 | type I error |
| crps_gain | study | sample | 0.8 | 0.0519 (0.0023) | 0.0536 | 9 | type I error |
| log_score_gain | meta | relation | 0 | 0.0436 (0.0022) | 0.0922 | 9 | type I error |
| log_score_gain | meta | relation | 0.5 | 0.0430 (0.0021) | 0.0966 | 9 | type I error |
| log_score_gain | meta | relation | 0.8 | 0.0458 (0.0022) | 0.0986 | 9 | type I error |
| log_score_gain | meta | row | 0 | 0.0720 (0.0027) | 0.0864 | 9 | type I error |
| log_score_gain | meta | row | 0.5 | 0.2028 (0.0042) | 0.2186 | 9 | type I error |
| log_score_gain | meta | row | 0.8 | 0.3069 (0.0048) | 0.3231 | 9 | type I error |
| log_score_gain | meta | source | 0 | 0.0742 (0.0028) | 0.1750 | 9 | type I error |
| log_score_gain | meta | source | 0.5 | 0.1944 (0.0041) | 0.3421 | 9 | type I error |
| log_score_gain | meta | source | 0.8 | 0.3527 (0.0050) | 0.5189 | 9 | type I error |
| log_score_gain | study | relation | 0 | 0.0467 (0.0022) | 0.1006 | 9 | type I error |
| log_score_gain | study | relation | 0.5 | 0.0476 (0.0022) | 0.1012 | 9 | type I error |
| log_score_gain | study | relation | 0.8 | 0.0483 (0.0023) | 0.0974 | 9 | type I error |
| log_score_gain | study | sample | 0 | 0.0558 (0.0024) | 0.0568 | 9 | type I error |
| log_score_gain | study | sample | 0.5 | 0.0681 (0.0027) | 0.0699 | 9 | type I error |
| log_score_gain | study | sample | 0.8 | 0.0702 (0.0027) | 0.0737 | 9 | type I error |
| squared_error_gain | meta | relation | 0 | 0.0499 (0.0023) | 0.1002 | 9 | type I error |
| squared_error_gain | meta | relation | 0.5 | 0.0497 (0.0023) | 0.0999 | 9 | type I error |
| squared_error_gain | meta | relation | 0.8 | 0.0534 (0.0024) | 0.1046 | 9 | type I error |
| squared_error_gain | meta | row | 0 | 0.0467 (0.0022) | 0.0551 | 9 | type I error |
| squared_error_gain | meta | row | 0.5 | 0.1844 (0.0041) | 0.1986 | 9 | type I error |
| squared_error_gain | meta | row | 0.8 | 0.3157 (0.0048) | 0.3323 | 9 | type I error |
| squared_error_gain | meta | source | 0 | 0.0480 (0.0023) | 0.1269 | 9 | type I error |
| squared_error_gain | meta | source | 0.5 | 0.1838 (0.0041) | 0.3166 | 9 | type I error |
| squared_error_gain | meta | source | 0.8 | 0.3754 (0.0050) | 0.5251 | 9 | type I error |
| squared_error_gain | study | relation | 0 | 0.0472 (0.0022) | 0.1009 | 9 | type I error |
| squared_error_gain | study | relation | 0.5 | 0.0529 (0.0024) | 0.1044 | 9 | type I error |
| squared_error_gain | study | relation | 0.8 | 0.0497 (0.0023) | 0.1026 | 9 | type I error |
| squared_error_gain | study | sample | 0 | 0.0457 (0.0022) | 0.0461 | 9 | type I error |
| squared_error_gain | study | sample | 0.5 | 0.0516 (0.0023) | 0.0528 | 9 | type I error |
| squared_error_gain | study | sample | 0.8 | 0.0510 (0.0023) | 0.0532 | 9 | type I error |

## Software validation (amendment, sections 5.4 and 8)

Source: `validation.csv` (per study: cells, programs, package-path programs, the largest |package - fast path| difference, warnings, worker hours, code fingerprint, commit, pinned build) and `warnings.csv` (warnings counted per category). report.R refuses to tabulate when the fast path differs from `qtp()` by more than 1e-9 or in its missing-value pattern.

| study | cells | programs | package_programs | max_abs_package_minus_fast | warnings | warnings_per_program | worker_hours | ns_fingerprint | git_sha | pinned |
|---|---|---|---|---|---|---|---|---|---|---|
| 2a | 144 | 144,000 | 7,200 | 0 | 14,698 | 0.102 | 6.21 | aaf157037668bb7675a2d58583591104 | 359deddda3e1a10e2cb5fd4599b3735180d8e102 | TRUE |
| 2b | 960 | 576,000 | 24,000 | 0 | 46,624 | 0.0809 | 32.2 | aaf157037668bb7675a2d58583591104 | 359deddda3e1a10e2cb5fd4599b3735180d8e102 | TRUE |
| 2bh | 384 | 76,800 | 1,920 | 0 | 3,844 | 0.0501 | 3.51 | aaf157037668bb7675a2d58583591104 | 359deddda3e1a10e2cb5fd4599b3735180d8e102 | TRUE |
| 2c | 54 | 54,000 | 0 | NA | 0 | 0 | 2.58 | aaf157037668bb7675a2d58583591104 | 359deddda3e1a10e2cb5fd4599b3735180d8e102 | TRUE |

Warning categories outside report.R's expected list: none.

| study | category | count | expected |
|---|---|---|---|
| 2a | * N row(s) are scored against their own founding source | 7,344 | TRUE |
| 2a | * N scored row(s) have a Bayes factor favouring delta although the estimate is closer to zero (column bf_misleading) | 7,252 | TRUE |
| 2a | * N row(s) published before their commitment were excluded as retrodictions | 7,200 | TRUE |
| 2a | * N row(s) not published after their commitment's anchor_year (or with none) were excluded by holdout = 'later' | 1,748 | TRUE |
| 2a | * N relation(s) are scored on fewer than two independent sources | 474 | TRUE |
| 2b | * N scored row(s) have a Bayes factor favouring delta although the estimate is closer to zero (column bf_misleading) | 32,438 | TRUE |
| 2b | * N row(s) are scored against their own founding source | 19,584 | TRUE |
| 2b | * N row(s) published before their commitment were excluded as retrodictions | 19,200 | TRUE |
| 2b | * N row(s) not published after their commitment's anchor_year (or with none) were excluded by holdout = 'later' | 1,195 | TRUE |
| 2b | * N relation(s) are scored on fewer than two independent sources | 88 | TRUE |
| 2bh | * N scored row(s) have a Bayes factor favouring delta although the estimate is closer to zero (column bf_misleading) | 3,255 | TRUE |
| 2bh | * N row(s) are scored against their own founding source | 576 | TRUE |
| 2bh | * N row(s) published before their commitment were excluded as retrodictions | 480 | TRUE |

No `report-problems.txt` in the run folder.

Scope (amendment, section 8, verbatim):

**What is not checked.**
- Only `founder = "provided"` (plus `"earliest"` on benchmark-only data), `tau = "relation"` and `reference = "cumulative"` are covered.
- Other options of `qtp()`, the plotting and reporting functions, and `qtp_reviews()` / `qtp_progress()` are not checked, apart from the optional arm.

The claim is limited to this scope.


## Limits (amendment, section 9, verbatim; the TPB/ITT statement is item 1)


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


