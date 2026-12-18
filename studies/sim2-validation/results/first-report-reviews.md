# Reviews arm (supplementary analysis): decision rules R0-R5 and E1

Supplementary analysis under `SUPPLEMENT-REVIEWS-ARM.md` (frozen 2026-12-05). It is not part of the first report of results (amendment, section 4.6). The rules of the supplement's section 4 are evaluated mechanically, as written, by `first-report.R` (fixed 2026-12-05, before any confirmatory result existed).

Tables: `C:/qtpR-sim/out-reviews/full/tables`. Evaluated: 2026-12-05 21:27.

Conventions: two-sided at alpha = .05; liberal band [.025, .075], ends included; attainable size of `p_stable_* <= .05` with 200 draws = 10/201 = .0498. Null scenarios of rv2b: M, M_scope, P1, P2, S2, D3; non-null: S1, P3, D1, D2. Rates and MC SEs are report.R's (tests pooled, MC SE clustered by program in rv2b and by replicate in rv2c). A pooled rate is report.R's pooled row, a rate over all tests of the null scenarios (rv2b) or of the lateral or improving cells (rv2c): the supplement's section 3.4 defines the pooled rates so (about 300,000 tests from 5,760 programs; 25,200 rv2c tests), and R1 and R4 name the tables that hold these rows. The equal-weight mean of the scenario (rv2b) or cell (rv2c) rates, with MC SE sqrt(sum se^2)/n, is shown as a sensitivity figure only; it enters no verdict and no interpretation. "3 combined MC SEs" is 3 sqrt(se1^2 + se2^2).

## Verdicts

- R0 (invariants and errors; `rv2b-agreement.csv`, `rv2c-agreement.csv`): PASS. rv2b: 9,600 programs; failed invariants in 0 (report.R's `failed`) and 0 (recomputed); qtp_progress() errors 0; max |difference| fallback reference 2.04e-14, brute force 2.04e-14, theory rows 0. rv2c: 5,400 replicates; conditional test vs direct recomputation max 0, over 1e-9 in 0 and without a value in 0; qtp_progress() errors 0. p_stable_crps NA check on SE-0 theory pairs: largest p_stable_crps test count in any row of `rv2c-rejection.csv` 0 (must be 0).
- NOTE (missing p-values): every rate below is over the non-missing p-values. report.R's `rv_rate()` drops NA p-values before it computes a rate and its MC SE, and `tests` counts only the non-missing ones. The tables do not count the NA p-values, so a rate with a missing p-value counted as a non-rejection cannot be computed from them.
- R1 (rv2b stable-effect test `p_stable_crps`, successive review pairs, pooled over the null scenarios; primary): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0481 (MC SE 0.0005; 296,831 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0498: -0.0017 (-3.4 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0484 (0.0005), inside [.025, .075].
- R2 (rv2b `p_stable_crps`, review pairs, per non-null scenario): REPORTED. Pooled null rate 0.0481 (0.0005) (report.R's pooled row). S1 0.1292 (0.0026): excess 0.0811 vs 3 x 0.0027 = 0.0080 -> detects; P3 0.3005 (0.0036): excess 0.2524 vs 3 x 0.0036 = 0.0108 -> detects; D1 0.3004 (0.0037): excess 0.2523 vs 3 x 0.0037 = 0.0110 -> detects; D2 0.4603 (0.0052): excess 0.4122 vs 3 x 0.0053 = 0.0158 -> detects.
- R3a validity (rv2b `p_stable_log`, review pairs): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0459 (MC SE 0.0005; 296,831 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0498: -0.0038 (-8.1 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0462 (0.0005), inside [.025, .075].
- R3a detection (rv2b `p_stable_log`, review pairs): REPORTED. Pooled null rate 0.0459 (0.0005) (report.R's pooled row). S1 0.1237 (0.0025): excess 0.0778 vs 3 x 0.0026 = 0.0077 -> detects; P3 0.2980 (0.0035): excess 0.2521 vs 3 x 0.0035 = 0.0106 -> detects; D1 0.3005 (0.0035): excess 0.2546 vs 3 x 0.0036 = 0.0107 -> detects; D2 0.4668 (0.0051): excess 0.4209 vs 3 x 0.0052 = 0.0155 -> detects.
- R3b validity (rv2b change test `change_p`, review pairs (normal test; size .05)): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0477 (MC SE 0.0004; 356,995 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0500: -0.0023 (-6.0 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0478 (0.0004), inside [.025, .075].
- R3b detection (rv2b change test `change_p`, review pairs (normal test; size .05)): REPORTED. Pooled null rate 0.0477 (0.0004) (report.R's pooled row). S1 0.0878 (0.0016): excess 0.0401 vs 3 x 0.0016 = 0.0049 -> detects; P3 0.0428 (0.0010): excess -0.0049 vs 3 x 0.0011 = 0.0033 -> does not detect; D1 0.0416 (0.0010): excess -0.0061 vs 3 x 0.0010 = 0.0031 -> does not detect; D2 0.1576 (0.0032): excess 0.1099 vs 3 x 0.0032 = 0.0096 -> detects.
- R3c validity (rv2b checkpoint vs reference (`$reviews`), `p_stable_crps`): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0461 (MC SE 0.0004; 348,653 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0498: -0.0037 (-8.6 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0461 (0.0004), inside [.025, .075].
- R3c detection (rv2b checkpoint vs reference (`$reviews`), `p_stable_crps`): REPORTED. Pooled null rate 0.0461 (0.0004) (report.R's pooled row). S1 0.1603 (0.0036): excess 0.1143 vs 3 x 0.0036 = 0.0109 -> detects; P3 0.4892 (0.0064): excess 0.4432 vs 3 x 0.0064 = 0.0192 -> detects; D1 0.4882 (0.0064): excess 0.4422 vs 3 x 0.0064 = 0.0193 -> detects; D2 0.5766 (0.0061): excess 0.5305 vs 3 x 0.0061 = 0.0183 -> detects.
- R3d validity (rv2b checkpoint vs reference (`$reviews`), `p_stable_log`): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0397 (MC SE 0.0004; 348,653 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0498: -0.0100 (-25.2 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0397 (0.0004), inside [.025, .075]. AMBIGUOUS: whether R3 covers this statistic. R3 names the checkpoint-vs-reference comparison, not its statistic. Reading A: only `p_stable_crps` (the primary statistic of R1), so this row is not a rule outcome. Reading B: every statistic report.R tabulates for the comparison, so the verdict here is a rule outcome.
- R3d detection (rv2b checkpoint vs reference (`$reviews`), `p_stable_log`): REPORTED. Pooled null rate 0.0397 (0.0004) (report.R's pooled row). S1 0.1428 (0.0032): excess 0.1030 vs 3 x 0.0033 = 0.0098 -> detects; P3 0.4803 (0.0063): excess 0.4406 vs 3 x 0.0063 = 0.0190 -> detects; D1 0.4789 (0.0064): excess 0.4391 vs 3 x 0.0064 = 0.0191 -> detects; D2 0.5695 (0.0061): excess 0.5297 vs 3 x 0.0061 = 0.0183 -> detects. AMBIGUOUS: whether R3 covers this statistic. R3 names the checkpoint-vs-reference comparison, not its statistic. Reading A: only `p_stable_crps` (the primary statistic of R1), so this row is not a rule outcome. Reading B: every statistic report.R tabulates for the comparison, so the verdict here is a rule outcome.
- R3e validity (rv2b relation-level pooled test (`$relations`), `p_stable_crps`): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0460 (MC SE 0.0010; 48,964 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0498: -0.0037 (-3.9 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0458 (0.0010), inside [.025, .075].
- R3e detection (rv2b relation-level pooled test (`$relations`), `p_stable_crps`): REPORTED. Pooled null rate 0.0460 (0.0010) (report.R's pooled row). S1 0.4938 (0.0105): excess 0.4477 vs 3 x 0.0106 = 0.0317 -> detects; P3 0.6108 (0.0108): excess 0.5647 vs 3 x 0.0108 = 0.0324 -> detects; D1 0.6102 (0.0107): excess 0.5642 vs 3 x 0.0108 = 0.0323 -> detects; D2 0.6915 (0.0097): excess 0.6455 vs 3 x 0.0097 = 0.0292 -> detects.
- R3f validity (rv2b relation-level pooled test (`$relations`), `p_stable_log`): PASS. Pooled null rate (report.R's pooled row: all tests of the null scenarios, MC SE clustered by program) 0.0419 (MC SE 0.0009; 48,964 tests in 5,760 programs), inside [.025, .075]. Against its attainable size 0.0498: -0.0078 (-8.6 MC SEs). Null scenarios outside the band: none of 6. Factor levels outside the band (limitations): none of 13. Sensitivity only (equal weight over the 6 null scenarios, MC SE sqrt(sum se^2)/6; not a reading of the rule, it cannot change the verdict): 0.0417 (0.0009), inside [.025, .075]. AMBIGUOUS: whether R3 covers this statistic. R3 names the relation-level pooled test, not its statistic. Reading A: only `p_stable_crps`, so this row is not a rule outcome. Reading B: every statistic report.R tabulates for it, so the verdict here is a rule outcome.
- R3f detection (rv2b relation-level pooled test (`$relations`), `p_stable_log`): REPORTED. Pooled null rate 0.0419 (0.0009) (report.R's pooled row). S1 0.4885 (0.0107): excess 0.4466 vs 3 x 0.0107 = 0.0321 -> detects; P3 0.6097 (0.0109): excess 0.5678 vs 3 x 0.0110 = 0.0329 -> detects; D1 0.6095 (0.0109): excess 0.5676 vs 3 x 0.0109 = 0.0327 -> detects; D2 0.6993 (0.0096): excess 0.6574 vs 3 x 0.0097 = 0.0290 -> detects. AMBIGUOUS: whether R3 covers this statistic. R3 names the relation-level pooled test, not its statistic. Reading A: only `p_stable_crps`, so this row is not a rule outcome. Reading B: every statistic report.R tabulates for it, so the verdict here is a rule outcome.
- R4 (rv2c conditional gain test `crps_gain_p`, lateral cells pooled; primary for rv2c): PASS. Lateral pooled rate (report.R's pooled row: all lateral tests, MC SE clustered by replicate) 0.0496 (MC SE 0.0014; 25,200 tests in 2,700 replicates), inside [.025, .075]. Reported (no rule attached): margins outside the band: none; cells outside the band: 0 of 27. Sensitivity only (equal weight over the 27 lateral cells, MC SE sqrt(sum se^2)/27; not a reading of the rule, it cannot change the verdict): 0.0502 (0.0016), inside [.025, .075].
- R4 secondary (rv2c `log_gain_p`, lateral cells pooled; the same rule, secondary): PASS. Lateral pooled rate (report.R's pooled row: all lateral tests, MC SE clustered by replicate) 0.0500 (MC SE 0.0014; 25,200 tests in 2,700 replicates), inside [.025, .075]. Reported (no rule attached): margins outside the band: none; cells outside the band: 0 of 27. Sensitivity only (equal weight over the 27 lateral cells, MC SE sqrt(sum se^2)/27; not a reading of the rule, it cannot change the verdict): 0.0491 (0.0016), inside [.025, .075].
- R5 (rv2c improving cells, `crps_gain_p`, against the lateral rate): PASS. Improving 0.8879 (0.0033) vs lateral 0.0496 (0.0014) (report.R's pooled rows): excess 0.8383 vs 3 x 0.0036 = 0.0107 -> has power. By relations and by checkpoints per relation (reported): relations 4: has power; relations 8: has power; relations 16: has power; mas 3: has power; mas 6: has power; mas 12: has power. Sensitivity only (equal cell weights; it cannot change the verdict): improving 0.8884 (0.0020) vs lateral 0.0502 (0.0016): excess 0.8382 vs 3 x 0.0026 = 0.0077 -> has power.
- R5 secondary (rv2c improving cells, `log_gain_p`, against the lateral rate (R5 names no statistic; shown as the secondary reading)): PASS. Improving 0.8949 (0.0032) vs lateral 0.0500 (0.0014) (report.R's pooled rows): excess 0.8448 vs 3 x 0.0035 = 0.0105 -> has power. By relations and by checkpoints per relation (reported): relations 4: has power; relations 8: has power; relations 16: has power; mas 3: has power; mas 6: has power; mas 12: has power. Sensitivity only (equal cell weights; it cannot change the verdict): improving 0.8943 (0.0020) vs lateral 0.0491 (0.0016): excess 0.8453 vs 3 x 0.0025 = 0.0076 -> has power.
- E1 (rv2b conditional gain test `crps_gain_p`, review pairs, null scenarios; descriptive): REPORTED. Pooled null rate (report.R's pooled row) 0.1898 (0.0012) (285,285 tests in 5,760 programs); per null scenario: M 0.1957 (0.0033); M_scope 0.1879 (0.0028); P1 0.1953 (0.0033); P2 0.1846 (0.0027); S2 0.1934 (0.0031); D3 0.1867 (0.0028). Sensitivity only (equal weight over the null scenarios): 0.1906 (0.0012).

## Interpretation (supplement, section 4, "Interpretation")

- Selected (R0, R1 and R4 pass): "If R0, R1 and R4 pass, the checkpoint-mode procedure is fit for use in qtpR's worked examples and documented procedure: the stable-effect test for review sequences, and the conditional gain test for fixed (theory) values."

## Details

### R0. Invariants and errors

Rule (supplement, section 4): software validated only if no invariant of section 3.3 fails and `qtp_progress()` raises no error, in any program. Otherwise the failure is reported as a qtpR defect, with the program's cell and seed, and R1-R5 are not interpreted.

rv2b:

| quantity | value |
|---|---|
| programs | 9,600 |
| rows compared with the fallback (rv_both) | 3,282,132 |
| fallback-only rows (must be 0) | 0 |
| reviews-only rows | 7,318 |
| status: outside window / missing / extra (must be 0) | 0 / 0 / 0 |
| anchor-year mismatches (must be 0) | 0 |
| max \|reference - fallback\| | 2.04e-14 |
| reference NA mismatches | 0 |
| brute-force reference rows | 16,771,478 |
| max \|reference - brute force\| | 2.04e-14 |
| brute-force NA mismatches | 0 |
| theory rows | 1,272,364 |
| max \|theory row - fallback\| | 0 |
| invariant failed: fallback_reference / brute_force_reference / theory_rows / statuses (recomputed) | 0 / 0 / 0 / 0 |
| qtp_progress() errors | 0 |

rv2c:

| quantity | value |
|---|---|
| replicates | 5,400 |
| max \|qtp_progress() - direct recomputation\| | 0 |
| replicates over 1e-9 | 0 |
| replicates without a value (no qtp_progress() error) | 0 |
| qtp_progress() errors | 0 |
| p_stable_crps NA check on SE-0 theory pairs | largest p_stable_crps test count in any row of `rv2c-rejection.csv` 0 (must be 0) |

Run counts (`validation.csv`):

| study | cells | programs | package_programs | max_abs_package_minus_fast | warnings | warnings_per_program | worker_hours | ns_fingerprint | git_sha | pinned |
|---|---|---|---|---|---|---|---|---|---|---|
| rv2b | 960 | 9,600 | 0 | NA | 18,953 | 1.97 | 16.9 | aaf157037668bb7675a2d58583591104 | 359deddda3e1a10e2cb5fd4599b3735180d8e102 | TRUE |
| rv2c | 54 | 5,400 | 0 | NA | 5,400 | 1 | 1.99 | aaf157037668bb7675a2d58583591104 | 359deddda3e1a10e2cb5fd4599b3735180d8e102 | TRUE |

Warning categories outside report.R's expected list (warnings are not errors and do not enter R0): none.

| study | category | count | expected |
|---|---|---|---|
| rv2b | * N review(s) have no sample that can be scored with holdout = 'after_cutoff': 'MAN_N' (RN), 'MAN_N' (RN), 'MAN_N' (RN), 'MAN_N' (RN), 'MAN_N' (RN) and N more | 9,600 | TRUE |
| rv2b | * N row(s) published before their commitment were excluded as retrodictions | 7,680 | TRUE |
| rv2b | * N scored row(s) have a Bayes factor favouring delta although the estimate is closer to zero (column bf_misleading) | 7,611 | TRUE |
| rv2b | * N scored row(s) have no comparable cumulative reference, so their skill is NA: N no_earlier_sample | 3,840 | TRUE |
| rv2b | * tau was estimated as N for N scored row(s) (RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 733 | TRUE |
| rv2b | * N row(s) not published after their commitment's anchor_year (or with none) were excluded by holdout = 'later' | 479 | TRUE |
| rv2b | * tau was estimated as N for N scored row(s) (RN, RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 440 | TRUE |
| rv2b | * tau was estimated as N for N scored row(s) (RN, RN, RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 296 | TRUE |
| rv2b | * tau was estimated as N for N scored row(s) (RN, RN, RN, RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 178 | TRUE |
| rv2b | * N relation(s) are scored on fewer than N papers (RN: N, RN: N), so their conditional standard errors are unreliable (qtp_progress() uses t with G - N df) | 116 | TRUE |
| rv2b | * tau was estimated as N for N scored row(s) (RN, RN, RN, RN, RN and N more), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 102 | TRUE |
| rv2b | * N relation(s) are scored on fewer than N papers (RN: N), so their conditional standard errors are unreliable (qtp_progress() uses t with G - N df) | 90 | TRUE |
| rv2b | * N relation(s) are scored on fewer than N papers (RN: N, RN: N, RN: N, RN: N, RN: N and N more), so their conditional standard errors are unreliable (qtp_progress() uses t with G - N df) | 89 | TRUE |
| rv2b | * tau was estimated as N for N scored row(s) (RN, RN, RN, RN, RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 88 | TRUE |
| rv2b | * N relation(s) are scored on fewer than N papers (RN: N, RN: N, RN: N), so their conditional standard errors are unreliable (qtp_progress() uses t with G - N df) | 83 | TRUE |
| rv2b | * N relation(s) are scored on fewer than N papers (RN: N, RN: N, RN: N, RN: N), so their conditional standard errors are unreliable (qtp_progress() uses t with G - N df) | 51 | TRUE |
| rv2b | * N relation(s) are scored on fewer than N papers (RN: N, RN: N, RN: N, RN: N, RN: N), so their conditional standard errors are unreliable (qtp_progress() uses t with G - N df) | 11 | TRUE |
| rv2c | * N scored row(s) have no comparable cumulative reference, so their skill is NA: N no_earlier_sample | 5,400 | TRUE |
| rv2c | * tau was estimated as N for N scored row(s) (RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 94 | TRUE |
| rv2c | * tau was estimated as N for N scored row(s) (RN, RN), so their forecasts ignore heterogeneity and log scores are fragile; supply tau or rely on CRPS | 4 | TRUE |


### R1

#### R1: rv2b stable-effect test `p_stable_crps`, successive review pairs, pooled over the null scenarios; primary, validity

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0481 (0.0005) | 296,831 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0484 (0.0005) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0504 (0.0013) | 39,400 | 960 | yes |  |
| M_scope | 0.0468 (0.0011) | 59,321 | 960 | yes |  |
| P1 | 0.0488 (0.0014) | 39,391 | 960 | yes |  |
| P2 | 0.0478 (0.0011) | 59,555 | 960 | yes |  |
| S2 | 0.0500 (0.0014) | 39,398 | 960 | yes |  |
| D3 | 0.0464 (0.0010) | 59,766 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0478 (0.0007) | 148,495 | 2,880 | yes |  |
| founder | precise | 0.0484 (0.0007) | 148,336 | 2,880 | yes |  |
| magnitude | large | 0.0477 (0.0007) | 148,484 | 2,880 | yes |  |
| magnitude | small | 0.0485 (0.0007) | 148,347 | 2,880 | yes |  |
| precision | high | 0.0475 (0.0007) | 148,396 | 2,880 | yes |  |
| precision | low | 0.0487 (0.0007) | 148,435 | 2,880 | yes |  |
| tau | 0.05 | 0.0476 (0.0007) | 148,347 | 2,880 | yes |  |
| tau | 0.15 | 0.0486 (0.0007) | 148,484 | 2,880 | yes |  |
| late_freq | 1 | 0.0469 (0.0009) | 77,756 | 2,880 | yes |  |
| late_freq | 3 | 0.0485 (0.0006) | 219,075 | 2,880 | yes |  |
| overlap | 0 | 0.0493 (0.0008) | 101,143 | 1,920 | yes |  |
| overlap | 0.5 | 0.0486 (0.0008) | 99,709 | 1,920 | yes |  |
| overlap | 0.8 | 0.0463 (0.0008) | 95,979 | 1,920 | yes |  |

### R2

#### R2: rv2b `p_stable_crps`, review pairs, per non-null scenario, detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.1292 (0.0026) | 39,431 | 960 | 0.0811 | 0.0080 | yes | 0.0808 | 0.0080 | yes |
| P3 | 0.3005 (0.0036) | 39,393 | 960 | 0.2524 | 0.0108 | yes | 0.2522 | 0.0108 | yes |
| D1 | 0.3004 (0.0037) | 39,370 | 960 | 0.2523 | 0.0110 | yes | 0.2520 | 0.0111 | yes |
| D2 | 0.4603 (0.0052) | 75,592 | 960 | 0.4122 | 0.0158 | yes | 0.4120 | 0.0158 | yes |

### R3 (the rules of R1 and R2, each secondary test on its own)

#### R3a: rv2b `p_stable_log`, review pairs, validity

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0459 (0.0005) | 296,831 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0462 (0.0005) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0469 (0.0012) | 39,400 | 960 | yes |  |
| M_scope | 0.0452 (0.0011) | 59,321 | 960 | yes |  |
| P1 | 0.0473 (0.0013) | 39,391 | 960 | yes |  |
| P2 | 0.0456 (0.0010) | 59,555 | 960 | yes |  |
| S2 | 0.0478 (0.0013) | 39,398 | 960 | yes |  |
| D3 | 0.0444 (0.0010) | 59,766 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0453 (0.0007) | 148,495 | 2,880 | yes |  |
| founder | precise | 0.0466 (0.0007) | 148,336 | 2,880 | yes |  |
| magnitude | large | 0.0451 (0.0007) | 148,484 | 2,880 | yes |  |
| magnitude | small | 0.0468 (0.0007) | 148,347 | 2,880 | yes |  |
| precision | high | 0.0454 (0.0007) | 148,396 | 2,880 | yes |  |
| precision | low | 0.0465 (0.0007) | 148,435 | 2,880 | yes |  |
| tau | 0.05 | 0.0453 (0.0007) | 148,347 | 2,880 | yes |  |
| tau | 0.15 | 0.0465 (0.0007) | 148,484 | 2,880 | yes |  |
| late_freq | 1 | 0.0434 (0.0009) | 77,756 | 2,880 | yes |  |
| late_freq | 3 | 0.0468 (0.0006) | 219,075 | 2,880 | yes |  |
| overlap | 0 | 0.0478 (0.0008) | 101,143 | 1,920 | yes |  |
| overlap | 0.5 | 0.0471 (0.0008) | 99,709 | 1,920 | yes |  |
| overlap | 0.8 | 0.0428 (0.0008) | 95,979 | 1,920 | yes |  |

#### R3a: rv2b `p_stable_log`, review pairs, detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.1237 (0.0025) | 39,431 | 960 | 0.0778 | 0.0077 | yes | 0.0776 | 0.0077 | yes |
| P3 | 0.2980 (0.0035) | 39,393 | 960 | 0.2521 | 0.0106 | yes | 0.2519 | 0.0106 | yes |
| D1 | 0.3005 (0.0035) | 39,370 | 960 | 0.2546 | 0.0107 | yes | 0.2544 | 0.0107 | yes |
| D2 | 0.4668 (0.0051) | 75,592 | 960 | 0.4209 | 0.0155 | yes | 0.4206 | 0.0155 | yes |

#### R3b: rv2b change test `change_p`, review pairs (normal test; size .05), validity

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0477 (0.0004) | 356,995 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0478 (0.0004) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0478 (0.0011) | 46,080 | 960 | yes |  |
| M_scope | 0.0476 (0.0008) | 72,656 | 960 | yes |  |
| P1 | 0.0485 (0.0011) | 46,080 | 960 | yes |  |
| P2 | 0.0478 (0.0009) | 72,930 | 960 | yes |  |
| S2 | 0.0485 (0.0011) | 46,080 | 960 | yes |  |
| D3 | 0.0467 (0.0008) | 73,169 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0466 (0.0005) | 178,580 | 2,880 | yes |  |
| founder | precise | 0.0488 (0.0005) | 178,415 | 2,880 | yes |  |
| magnitude | large | 0.0473 (0.0005) | 178,541 | 2,880 | yes |  |
| magnitude | small | 0.0481 (0.0006) | 178,454 | 2,880 | yes |  |
| precision | high | 0.0480 (0.0005) | 178,474 | 2,880 | yes |  |
| precision | low | 0.0474 (0.0006) | 178,521 | 2,880 | yes |  |
| tau | 0.05 | 0.0468 (0.0005) | 178,497 | 2,880 | yes |  |
| tau | 0.15 | 0.0486 (0.0005) | 178,498 | 2,880 | yes |  |
| late_freq | 1 | 0.0466 (0.0007) | 103,676 | 2,880 | yes |  |
| late_freq | 3 | 0.0481 (0.0005) | 253,319 | 2,880 | yes |  |
| overlap | 0 | 0.0492 (0.0007) | 118,918 | 1,920 | yes |  |
| overlap | 0.5 | 0.0480 (0.0007) | 119,089 | 1,920 | yes |  |
| overlap | 0.8 | 0.0459 (0.0007) | 118,988 | 1,920 | yes |  |

#### R3b: rv2b change test `change_p`, review pairs (normal test; size .05), detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.0878 (0.0016) | 46,080 | 960 | 0.0401 | 0.0049 | yes | 0.0400 | 0.0049 | yes |
| P3 | 0.0428 (0.0010) | 46,080 | 960 | -0.0049 | 0.0033 | no | -0.0050 | 0.0033 | no |
| D1 | 0.0416 (0.0010) | 46,080 | 960 | -0.0061 | 0.0031 | no | -0.0062 | 0.0031 | no |
| D2 | 0.1576 (0.0032) | 85,436 | 960 | 0.1099 | 0.0096 | yes | 0.1098 | 0.0096 | yes |

#### R3c: rv2b checkpoint vs reference (`$reviews`), `p_stable_crps`, validity

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0461 (0.0004) | 348,653 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0461 (0.0004) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0459 (0.0012) | 45,160 | 960 | yes |  |
| M_scope | 0.0458 (0.0009) | 70,832 | 960 | yes |  |
| P1 | 0.0462 (0.0012) | 45,151 | 960 | yes |  |
| P2 | 0.0462 (0.0010) | 71,071 | 960 | yes |  |
| S2 | 0.0469 (0.0012) | 45,158 | 960 | yes |  |
| D3 | 0.0456 (0.0009) | 71,281 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0450 (0.0006) | 174,407 | 2,880 | yes |  |
| founder | precise | 0.0471 (0.0006) | 174,246 | 2,880 | yes |  |
| magnitude | large | 0.0456 (0.0006) | 174,396 | 2,880 | yes |  |
| magnitude | small | 0.0465 (0.0006) | 174,257 | 2,880 | yes |  |
| precision | high | 0.0459 (0.0006) | 174,308 | 2,880 | yes |  |
| precision | low | 0.0462 (0.0006) | 174,345 | 2,880 | yes |  |
| tau | 0.05 | 0.0455 (0.0006) | 174,249 | 2,880 | yes |  |
| tau | 0.15 | 0.0466 (0.0006) | 174,404 | 2,880 | yes |  |
| late_freq | 1 | 0.0436 (0.0007) | 103,658 | 2,880 | yes |  |
| late_freq | 3 | 0.0471 (0.0005) | 244,995 | 2,880 | yes |  |
| overlap | 0 | 0.0474 (0.0008) | 118,423 | 1,920 | yes |  |
| overlap | 0.5 | 0.0461 (0.0008) | 116,989 | 1,920 | yes |  |
| overlap | 0.8 | 0.0446 (0.0007) | 113,241 | 1,920 | yes |  |

#### R3c: rv2b checkpoint vs reference (`$reviews`), `p_stable_crps`, detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.1603 (0.0036) | 45,191 | 960 | 0.1143 | 0.0109 | yes | 0.1142 | 0.0109 | yes |
| P3 | 0.4892 (0.0064) | 45,153 | 960 | 0.4432 | 0.0192 | yes | 0.4431 | 0.0192 | yes |
| D1 | 0.4882 (0.0064) | 45,130 | 960 | 0.4422 | 0.0193 | yes | 0.4421 | 0.0193 | yes |
| D2 | 0.5766 (0.0061) | 62,443 | 960 | 0.5305 | 0.0183 | yes | 0.5304 | 0.0183 | yes |

#### R3d: rv2b checkpoint vs reference (`$reviews`), `p_stable_log`, validity

AMBIGUOUS: whether R3 covers this statistic. R3 names the checkpoint-vs-reference comparison, not its statistic. Reading A: only `p_stable_crps` (the primary statistic of R1), so this row is not a rule outcome. Reading B: every statistic report.R tabulates for the comparison, so the verdict here is a rule outcome.

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0397 (0.0004) | 348,653 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0397 (0.0004) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0397 (0.0011) | 45,160 | 960 | yes |  |
| M_scope | 0.0403 (0.0009) | 70,832 | 960 | yes |  |
| P1 | 0.0390 (0.0011) | 45,151 | 960 | yes |  |
| P2 | 0.0396 (0.0009) | 71,071 | 960 | yes |  |
| S2 | 0.0401 (0.0011) | 45,158 | 960 | yes |  |
| D3 | 0.0395 (0.0008) | 71,281 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0383 (0.0005) | 174,407 | 2,880 | yes |  |
| founder | precise | 0.0411 (0.0006) | 174,246 | 2,880 | yes |  |
| magnitude | large | 0.0395 (0.0006) | 174,396 | 2,880 | yes |  |
| magnitude | small | 0.0399 (0.0006) | 174,257 | 2,880 | yes |  |
| precision | high | 0.0398 (0.0006) | 174,308 | 2,880 | yes |  |
| precision | low | 0.0397 (0.0006) | 174,345 | 2,880 | yes |  |
| tau | 0.05 | 0.0387 (0.0006) | 174,249 | 2,880 | yes |  |
| tau | 0.15 | 0.0407 (0.0006) | 174,404 | 2,880 | yes |  |
| late_freq | 1 | 0.0359 (0.0006) | 103,658 | 2,880 | yes |  |
| late_freq | 3 | 0.0414 (0.0005) | 244,995 | 2,880 | yes |  |
| overlap | 0 | 0.0413 (0.0007) | 118,423 | 1,920 | yes |  |
| overlap | 0.5 | 0.0402 (0.0007) | 116,989 | 1,920 | yes |  |
| overlap | 0.8 | 0.0376 (0.0007) | 113,241 | 1,920 | yes |  |

#### R3d: rv2b checkpoint vs reference (`$reviews`), `p_stable_log`, detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.1428 (0.0032) | 45,191 | 960 | 0.1030 | 0.0098 | yes | 0.1031 | 0.0098 | yes |
| P3 | 0.4803 (0.0063) | 45,153 | 960 | 0.4406 | 0.0190 | yes | 0.4406 | 0.0190 | yes |
| D1 | 0.4789 (0.0064) | 45,130 | 960 | 0.4391 | 0.0191 | yes | 0.4392 | 0.0191 | yes |
| D2 | 0.5695 (0.0061) | 62,443 | 960 | 0.5297 | 0.0183 | yes | 0.5298 | 0.0183 | yes |

#### R3e: rv2b relation-level pooled test (`$relations`), `p_stable_crps`, validity

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0460 (0.0010) | 48,964 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0458 (0.0010) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0450 (0.0028) | 5,760 | 960 | yes |  |
| M_scope | 0.0445 (0.0021) | 10,548 | 960 | yes |  |
| P1 | 0.0450 (0.0028) | 5,760 | 960 | yes |  |
| P2 | 0.0484 (0.0021) | 10,557 | 960 | yes |  |
| S2 | 0.0446 (0.0028) | 5,760 | 960 | yes |  |
| D3 | 0.0472 (0.0020) | 10,579 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0430 (0.0013) | 24,489 | 2,880 | yes |  |
| founder | precise | 0.0490 (0.0014) | 24,475 | 2,880 | yes |  |
| magnitude | large | 0.0445 (0.0013) | 24,480 | 2,880 | yes |  |
| magnitude | small | 0.0475 (0.0014) | 24,484 | 2,880 | yes |  |
| precision | high | 0.0454 (0.0013) | 24,490 | 2,880 | yes |  |
| precision | low | 0.0467 (0.0014) | 24,474 | 2,880 | yes |  |
| tau | 0.05 | 0.0451 (0.0013) | 24,477 | 2,880 | yes |  |
| tau | 0.15 | 0.0469 (0.0014) | 24,487 | 2,880 | yes |  |
| late_freq | 1 | 0.0437 (0.0014) | 23,044 | 2,880 | yes |  |
| late_freq | 3 | 0.0481 (0.0014) | 25,920 | 2,880 | yes |  |
| overlap | 0 | 0.0483 (0.0017) | 16,314 | 1,920 | yes |  |
| overlap | 0.5 | 0.0449 (0.0016) | 16,333 | 1,920 | yes |  |
| overlap | 0.8 | 0.0449 (0.0017) | 16,317 | 1,920 | yes |  |

#### R3e: rv2b relation-level pooled test (`$relations`), `p_stable_crps`, detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.4938 (0.0105) | 5,760 | 960 | 0.4477 | 0.0317 | yes | 0.4480 | 0.0317 | yes |
| P3 | 0.6108 (0.0108) | 5,760 | 960 | 0.5647 | 0.0324 | yes | 0.5650 | 0.0325 | yes |
| D1 | 0.6102 (0.0107) | 5,760 | 960 | 0.5642 | 0.0323 | yes | 0.5645 | 0.0323 | yes |
| D2 | 0.6915 (0.0097) | 5,760 | 960 | 0.6455 | 0.0292 | yes | 0.6457 | 0.0292 | yes |

#### R3f: rv2b relation-level pooled test (`$relations`), `p_stable_log`, validity

AMBIGUOUS: whether R3 covers this statistic. R3 names the relation-level pooled test, not its statistic. Reading A: only `p_stable_crps`, so this row is not a rule outcome. Reading B: every statistic report.R tabulates for it, so the verdict here is a rule outcome.

| rate | rate (MC SE) | tests | programs | inside band |
|---|---|---|---|---|
| pooled null rate: report.R's pooled row (tests pooled; MC SE clustered by program); the rule's rate | 0.0419 (0.0009) | 48,964 | 5,760 | yes |
| sensitivity only: equal weight over the null scenarios (enters no verdict) | 0.0417 (0.0009) | - | - | yes |

Per null scenario:

| scenario | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|
| M | 0.0418 (0.0027) | 5,760 | 960 | yes |  |
| M_scope | 0.0418 (0.0020) | 10,548 | 960 | yes |  |
| P1 | 0.0398 (0.0026) | 5,760 | 960 | yes |  |
| P2 | 0.0436 (0.0020) | 10,557 | 960 | yes |  |
| S2 | 0.0408 (0.0027) | 5,760 | 960 | yes |  |
| D3 | 0.0423 (0.0019) | 10,579 | 960 | yes |  |

Per factor level (null scenarios; `rv2b-rejection-null-by-factor.csv`):

| factor | level | rate (MC SE) | tests | programs | inside band | flag |
|---|---|---|---|---|---|---|
| founder | imprecise | 0.0371 (0.0012) | 24,489 | 2,880 | yes |  |
| founder | precise | 0.0468 (0.0013) | 24,475 | 2,880 | yes |  |
| magnitude | large | 0.0417 (0.0013) | 24,480 | 2,880 | yes |  |
| magnitude | small | 0.0422 (0.0013) | 24,484 | 2,880 | yes |  |
| precision | high | 0.0423 (0.0013) | 24,490 | 2,880 | yes |  |
| precision | low | 0.0415 (0.0013) | 24,474 | 2,880 | yes |  |
| tau | 0.05 | 0.0403 (0.0012) | 24,477 | 2,880 | yes |  |
| tau | 0.15 | 0.0436 (0.0013) | 24,487 | 2,880 | yes |  |
| late_freq | 1 | 0.0395 (0.0013) | 23,044 | 2,880 | yes |  |
| late_freq | 3 | 0.0441 (0.0013) | 25,920 | 2,880 | yes |  |
| overlap | 0 | 0.0455 (0.0016) | 16,314 | 1,920 | yes |  |
| overlap | 0.5 | 0.0402 (0.0015) | 16,333 | 1,920 | yes |  |
| overlap | 0.8 | 0.0400 (0.0016) | 16,317 | 1,920 | yes |  |

#### R3f: rv2b relation-level pooled test (`$relations`), `p_stable_log`, detection

Detects the departure if the rate exceeds the pooled null rate (report.R's pooled row) by more than 3 combined MC SEs, sqrt(se_scenario^2 + se_null^2). The last three columns use the equal-weight null rate as a sensitivity check only; they enter no verdict.

| scenario | rate (MC SE) | tests | programs | excess over pooled null | 3 x combined MC SE | detects | sensitivity: excess over equal-weight null | sensitivity: 3 x combined MC SE | sensitivity: detects |
|---|---|---|---|---|---|---|---|---|---|
| S1 | 0.4885 (0.0107) | 5,760 | 960 | 0.4466 | 0.0321 | yes | 0.4469 | 0.0321 | yes |
| P3 | 0.6097 (0.0109) | 5,760 | 960 | 0.5678 | 0.0329 | yes | 0.5681 | 0.0329 | yes |
| D1 | 0.6095 (0.0109) | 5,760 | 960 | 0.5676 | 0.0327 | yes | 0.5679 | 0.0327 | yes |
| D2 | 0.6993 (0.0096) | 5,760 | 960 | 0.6574 | 0.0290 | yes | 0.6576 | 0.0291 | yes |

### R4

#### R4: rv2c conditional gain test `crps_gain_p`, lateral cells pooled; primary for rv2c

| rate | rate (MC SE) | tests | replicates | inside band |
|---|---|---|---|---|
| lateral pooled rate: report.R's pooled row (tests pooled; MC SE clustered by replicate); the rule's rate | 0.0496 (0.0014) | 25,200 | 2,700 | yes |
| sensitivity only: equal weight over the lateral cells (enters no verdict) | 0.0502 (0.0016) | - | - | yes |

By overlap, number of relations and checkpoints per relation (`rv2c-rejection.csv`; reported):

| margin | level | rate (MC SE) | tests | replicates | inside band |
|---|---|---|---|---|---|
| overlap | 0 | 0.0487 (0.0024) | 8,400 | 900 | yes |
| overlap | 0.5 | 0.0494 (0.0024) | 8,400 | 900 | yes |
| overlap | 0.8 | 0.0507 (0.0023) | 8,400 | 900 | yes |
| relations | 4 | 0.0517 (0.0036) | 3,600 | 900 | yes |
| relations | 8 | 0.0501 (0.0025) | 7,200 | 900 | yes |
| relations | 16 | 0.0488 (0.0018) | 14,400 | 900 | yes |
| mas | 3 | 0.0498 (0.0025) | 8,400 | 900 | yes |
| mas | 6 | 0.0471 (0.0021) | 8,400 | 900 | yes |
| mas | 12 | 0.0519 (0.0024) | 8,400 | 900 | yes |

By cell (`rv2c-rejection-by-cell.csv`; reported):

| cell | overlap | relations | mas | rate (MC SE) | tests | replicates | inside band |
|---|---|---|---|---|---|---|---|
| 1 | 0 | 4 | 3 | 0.0525 (0.0114) | 400 | 100 | yes |
| 19 | 0 | 4 | 6 | 0.0325 (0.0084) | 400 | 100 | yes |
| 37 | 0 | 4 | 12 | 0.0625 (0.0125) | 400 | 100 | yes |
| 7 | 0 | 8 | 3 | 0.0462 (0.0079) | 800 | 100 | yes |
| 25 | 0 | 8 | 6 | 0.0525 (0.0080) | 800 | 100 | yes |
| 43 | 0 | 8 | 12 | 0.0512 (0.0076) | 800 | 100 | yes |
| 13 | 0 | 16 | 3 | 0.0500 (0.0058) | 1,600 | 100 | yes |
| 31 | 0 | 16 | 6 | 0.0456 (0.0049) | 1,600 | 100 | yes |
| 49 | 0 | 16 | 12 | 0.0481 (0.0056) | 1,600 | 100 | yes |
| 3 | 0.5 | 4 | 3 | 0.0650 (0.0126) | 400 | 100 | yes |
| 21 | 0.5 | 4 | 6 | 0.0550 (0.0110) | 400 | 100 | yes |
| 39 | 0.5 | 4 | 12 | 0.0500 (0.0107) | 400 | 100 | yes |
| 9 | 0.5 | 8 | 3 | 0.0500 (0.0075) | 800 | 100 | yes |
| 27 | 0.5 | 8 | 6 | 0.0387 (0.0063) | 800 | 100 | yes |
| 45 | 0.5 | 8 | 12 | 0.0663 (0.0086) | 800 | 100 | yes |
| 15 | 0.5 | 16 | 3 | 0.0500 (0.0060) | 1,600 | 100 | yes |
| 33 | 0.5 | 16 | 6 | 0.0444 (0.0050) | 1,600 | 100 | yes |
| 51 | 0.5 | 16 | 12 | 0.0450 (0.0053) | 1,600 | 100 | yes |
| 5 | 0.8 | 4 | 3 | 0.0450 (0.0103) | 400 | 100 | yes |
| 23 | 0.8 | 4 | 6 | 0.0650 (0.0110) | 400 | 100 | yes |
| 41 | 0.8 | 4 | 12 | 0.0375 (0.0096) | 400 | 100 | yes |
| 11 | 0.8 | 8 | 3 | 0.0413 (0.0073) | 800 | 100 | yes |
| 29 | 0.8 | 8 | 6 | 0.0475 (0.0068) | 800 | 100 | yes |
| 47 | 0.8 | 8 | 12 | 0.0575 (0.0082) | 800 | 100 | yes |
| 17 | 0.8 | 16 | 3 | 0.0519 (0.0055) | 1,600 | 100 | yes |
| 35 | 0.8 | 16 | 6 | 0.0500 (0.0045) | 1,600 | 100 | yes |
| 53 | 0.8 | 16 | 12 | 0.0544 (0.0053) | 1,600 | 100 | yes |

#### R4 secondary: rv2c `log_gain_p`, lateral cells pooled; the same rule, secondary

| rate | rate (MC SE) | tests | replicates | inside band |
|---|---|---|---|---|
| lateral pooled rate: report.R's pooled row (tests pooled; MC SE clustered by replicate); the rule's rate | 0.0500 (0.0014) | 25,200 | 2,700 | yes |
| sensitivity only: equal weight over the lateral cells (enters no verdict) | 0.0491 (0.0016) | - | - | yes |

By overlap, number of relations and checkpoints per relation (`rv2c-rejection.csv`; reported):

| margin | level | rate (MC SE) | tests | replicates | inside band |
|---|---|---|---|---|---|
| overlap | 0 | 0.0507 (0.0024) | 8,400 | 900 | yes |
| overlap | 0.5 | 0.0513 (0.0024) | 8,400 | 900 | yes |
| overlap | 0.8 | 0.0481 (0.0023) | 8,400 | 900 | yes |
| relations | 4 | 0.0469 (0.0035) | 3,600 | 900 | yes |
| relations | 8 | 0.0489 (0.0026) | 7,200 | 900 | yes |
| relations | 16 | 0.0514 (0.0018) | 14,400 | 900 | yes |
| mas | 3 | 0.0500 (0.0025) | 8,400 | 900 | yes |
| mas | 6 | 0.0475 (0.0022) | 8,400 | 900 | yes |
| mas | 12 | 0.0526 (0.0024) | 8,400 | 900 | yes |

By cell (`rv2c-rejection-by-cell.csv`; reported):

| cell | overlap | relations | mas | rate (MC SE) | tests | replicates | inside band |
|---|---|---|---|---|---|---|---|
| 1 | 0 | 4 | 3 | 0.0600 (0.0118) | 400 | 100 | yes |
| 19 | 0 | 4 | 6 | 0.0350 (0.0087) | 400 | 100 | yes |
| 37 | 0 | 4 | 12 | 0.0550 (0.0126) | 400 | 100 | yes |
| 7 | 0 | 8 | 3 | 0.0450 (0.0074) | 800 | 100 | yes |
| 25 | 0 | 8 | 6 | 0.0475 (0.0073) | 800 | 100 | yes |
| 43 | 0 | 8 | 12 | 0.0488 (0.0073) | 800 | 100 | yes |
| 13 | 0 | 16 | 3 | 0.0563 (0.0062) | 1,600 | 100 | yes |
| 31 | 0 | 16 | 6 | 0.0494 (0.0054) | 1,600 | 100 | yes |
| 49 | 0 | 16 | 12 | 0.0525 (0.0057) | 1,600 | 100 | yes |
| 3 | 0.5 | 4 | 3 | 0.0525 (0.0114) | 400 | 100 | yes |
| 21 | 0.5 | 4 | 6 | 0.0525 (0.0108) | 400 | 100 | yes |
| 39 | 0.5 | 4 | 12 | 0.0475 (0.0105) | 400 | 100 | yes |
| 9 | 0.5 | 8 | 3 | 0.0500 (0.0085) | 800 | 100 | yes |
| 27 | 0.5 | 8 | 6 | 0.0387 (0.0063) | 800 | 100 | yes |
| 45 | 0.5 | 8 | 12 | 0.0650 (0.0086) | 800 | 100 | yes |
| 15 | 0.5 | 16 | 3 | 0.0525 (0.0063) | 1,600 | 100 | yes |
| 33 | 0.5 | 16 | 6 | 0.0506 (0.0048) | 1,600 | 100 | yes |
| 51 | 0.5 | 16 | 12 | 0.0512 (0.0056) | 1,600 | 100 | yes |
| 5 | 0.8 | 4 | 3 | 0.0375 (0.0096) | 400 | 100 | yes |
| 23 | 0.8 | 4 | 6 | 0.0500 (0.0101) | 400 | 100 | yes |
| 41 | 0.8 | 4 | 12 | 0.0325 (0.0084) | 400 | 100 | yes |
| 11 | 0.8 | 8 | 3 | 0.0413 (0.0075) | 800 | 100 | yes |
| 29 | 0.8 | 8 | 6 | 0.0488 (0.0073) | 800 | 100 | yes |
| 47 | 0.8 | 8 | 12 | 0.0550 (0.0086) | 800 | 100 | yes |
| 17 | 0.8 | 16 | 3 | 0.0481 (0.0052) | 1,600 | 100 | yes |
| 35 | 0.8 | 16 | 6 | 0.0475 (0.0047) | 1,600 | 100 | yes |
| 53 | 0.8 | 16 | 12 | 0.0544 (0.0055) | 1,600 | 100 | yes |

### R5

#### R5: rv2c improving cells, `crps_gain_p`, against the lateral rate

| rate | improving (MC SE) | lateral (MC SE) | excess | 3 x combined MC SE | has power |
|---|---|---|---|---|---|
| report.R's pooled rows; the rule's rates | 0.8879 (0.0033) | 0.0496 (0.0014) | 0.8383 | 0.0107 | yes |
| sensitivity only: equal cell weights (enters no verdict) | 0.8884 (0.0020) | 0.0502 (0.0016) | 0.8382 | 0.0077 | yes |

By relations and by checkpoints per relation (`mas`). Reading A compares each improving margin with the lateral rate at the same margin level; reading B compares it with the pooled lateral rate (first row above). The rule does not say which; AMBIGUOUS where they disagree.

| margin | level | improving (MC SE) | lateral, same level (MC SE) | excess (same level) | 3 x combined MC SE (same level) | has power (same level) | excess (pooled lateral) | 3 x combined MC SE (pooled lateral) | has power (pooled lateral) | summary |
|---|---|---|---|---|---|---|---|---|---|---|
| relations | 4 | 0.8886 (0.0064) | 0.0517 (0.0036) | 0.8369 | 0.0222 | yes | 0.8390 | 0.0197 | yes | has power |
| relations | 8 | 0.8896 (0.0052) | 0.0501 (0.0025) | 0.8394 | 0.0174 | yes | 0.8400 | 0.0162 | yes | has power |
| relations | 16 | 0.8869 (0.0049) | 0.0488 (0.0018) | 0.8381 | 0.0155 | yes | 0.8373 | 0.0152 | yes | has power |
| mas | 3 | 0.7696 (0.0065) | 0.0498 (0.0025) | 0.7199 | 0.0207 | yes | 0.7200 | 0.0198 | yes | has power |
| mas | 6 | 0.9138 (0.0044) | 0.0471 (0.0021) | 0.8667 | 0.0147 | yes | 0.8642 | 0.0138 | yes | has power |
| mas | 12 | 0.9804 (0.0017) | 0.0519 (0.0024) | 0.9285 | 0.0089 | yes | 0.9308 | 0.0066 | yes | has power |

#### R5 secondary: rv2c improving cells, `log_gain_p`, against the lateral rate (R5 names no statistic; shown as the secondary reading)

| rate | improving (MC SE) | lateral (MC SE) | excess | 3 x combined MC SE | has power |
|---|---|---|---|---|---|
| report.R's pooled rows; the rule's rates | 0.8949 (0.0032) | 0.0500 (0.0014) | 0.8448 | 0.0105 | yes |
| sensitivity only: equal cell weights (enters no verdict) | 0.8943 (0.0020) | 0.0491 (0.0016) | 0.8453 | 0.0076 | yes |

By relations and by checkpoints per relation (`mas`). Reading A compares each improving margin with the lateral rate at the same margin level; reading B compares it with the pooled lateral rate (first row above). The rule does not say which; AMBIGUOUS where they disagree.

| margin | level | improving (MC SE) | lateral, same level (MC SE) | excess (same level) | 3 x combined MC SE (same level) | has power (same level) | excess (pooled lateral) | 3 x combined MC SE (pooled lateral) | has power (pooled lateral) | summary |
|---|---|---|---|---|---|---|---|---|---|---|
| relations | 4 | 0.8922 (0.0063) | 0.0469 (0.0035) | 0.8453 | 0.0216 | yes | 0.8422 | 0.0193 | yes | has power |
| relations | 8 | 0.8956 (0.0051) | 0.0489 (0.0026) | 0.8467 | 0.0172 | yes | 0.8455 | 0.0160 | yes | has power |
| relations | 16 | 0.8952 (0.0048) | 0.0514 (0.0018) | 0.8438 | 0.0153 | yes | 0.8452 | 0.0149 | yes | has power |
| mas | 3 | 0.7811 (0.0066) | 0.0500 (0.0025) | 0.7311 | 0.0212 | yes | 0.7310 | 0.0202 | yes | has power |
| mas | 6 | 0.9190 (0.0041) | 0.0475 (0.0022) | 0.8715 | 0.0139 | yes | 0.8690 | 0.0130 | yes | has power |
| mas | 12 | 0.9845 (0.0015) | 0.0526 (0.0024) | 0.9319 | 0.0086 | yes | 0.9345 | 0.0061 | yes | has power |

### E1

#### E1: rv2b `crps_gain_p` under the null scenarios (descriptive)

qtpR's documentation says this test "rejects often under a stable effect when the later checkpoint is more precise"; the arm measures how often. No rule is attached.

| scenario | rate (MC SE) | tests | programs |
|---|---|---|---|
| all null scenarios | 0.1898 (0.0012) | 285,285 | 5,760 |
| sensitivity only: equal weight over null scenarios | 0.1906 (0.0012) | - | - |
| M | 0.1957 (0.0033) | 38,127 | 960 |
| M_scope | 0.1879 (0.0028) | 56,740 | 960 |
| P1 | 0.1953 (0.0033) | 38,105 | 960 |
| P2 | 0.1846 (0.0027) | 56,985 | 960 |
| S2 | 0.1934 (0.0031) | 38,141 | 960 |
| D3 | 0.1867 (0.0028) | 57,187 | 960 |

| factor | level | rate (MC SE) | tests | programs |
|---|---|---|---|---|
| founder | imprecise | 0.1993 (0.0017) | 142,731 | 2,880 |
| founder | precise | 0.1802 (0.0017) | 142,554 | 2,880 |
| magnitude | large | 0.1906 (0.0017) | 142,676 | 2,880 |
| magnitude | small | 0.1890 (0.0017) | 142,609 | 2,880 |
| precision | high | 0.1904 (0.0017) | 142,625 | 2,880 |
| precision | low | 0.1891 (0.0017) | 142,660 | 2,880 |
| tau | 0.05 | 0.1888 (0.0017) | 142,647 | 2,880 |
| tau | 0.15 | 0.1907 (0.0017) | 142,638 | 2,880 |
| late_freq | 1 | 0.1485 (0.0016) | 77,756 | 2,880 |
| late_freq | 3 | 0.2052 (0.0015) | 207,529 | 2,880 |
| overlap | 0 | 0.2395 (0.0017) | 99,533 | 1,920 |
| overlap | 0.5 | 0.1886 (0.0018) | 96,019 | 1,920 |
| overlap | 0.8 | 0.1358 (0.0019) | 89,733 | 1,920 |

