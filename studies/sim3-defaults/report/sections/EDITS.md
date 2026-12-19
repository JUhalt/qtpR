# Edits made to the six report sections

Each file in this folder is a copy of the section that one agent wrote and an independent checker corrected, with only the edits listed here. No number and no finding of the corrected sections was changed; the one addition is the REV-056 bullet of item 3 below, which states the resolution of a point the checker raised. Line numbers are those of the corrected section before the edit. Paths in the sections that start with `scripts/` are relative to the report folder (`studies/sim3-defaults/report/`). Paths of the form `C:/qtpR-sim/out-sim3/...` and `C:/qtpR-sim/freeze/...` are the machine locations of the run outputs and of the frozen package copy; they are quoted as FREEZE.md quotes them and were left unchanged. In the quotations below, `<working folder>` stands for the machine folder in which the sections were written and checked, and `<follow-up folder>` for the one that held the SIM-028 stage-2 wrapper; both are left out because they are not part of the repository.

## CHB-016.md

1. Line 3. "(script `recompute.R`, output `recompute-output.txt`, both in this folder; an independent check in `check/check.R`, output `check/check-output.txt`)" became "(script `scripts/CHB-016/recompute.R`, output `scripts/CHB-016/recompute-output.txt`; an independent check in `scripts/CHB-016/check/check.R`, output `scripts/CHB-016/check/check-output.txt`)".
2. Line 100. "recomputed in `check/check-output.txt`" became "recomputed in `scripts/CHB-016/check/check-output.txt`".

## CHA-044.md

1. Line 8. "`<working folder>/CHA-044/recompute.R` and its output `recompute.out` in the same folder," became "`scripts/CHA-044/recompute.R` and its output `scripts/CHA-044/recompute.out`,".
2. Line 8. "`check/check-recompute.R` and `check/check-recompute.out` in the same folder," became "`scripts/CHA-044/check/check-recompute.R` and `scripts/CHA-044/check/check-recompute.out`,".
3. Line 98, three places. "`check/check-recompute.out`" became "`scripts/CHA-044/check/check-recompute.out`".

## REV-056.md

1. Line 3. "(script `recompute.R`, output `recompute-output.txt`, both in this folder)" became "(script `scripts/REV-056/recompute.R`, output `scripts/REV-056/recompute-output.txt`)".
2. Line 3. "(`check/check.R`, output `check/check-output.txt`)" became "(`scripts/REV-056/check/check.R`, output `scripts/REV-056/check/check-output.txt`)".
3. After line 133 (section 5, "What this run does not show"), one bullet was added: "Equal mean estimates of `dl` and `dle`." It states the resolution of the checker's open point, from `scripts/REV-056/resolved-after-check.md`: the mean DL estimates of the arms `dl` and `dle` agree to four decimals at every J and true tau (0.0136, 0.0967, 0.1963) because both arms apply the same estimator to independent samples of the same size from the same distribution (frozen run.R lines 286-291 and 319-323); cell by cell they differ (no cell identical; largest absolute difference .0044; correlation .99998). The corrected section did not state this open point in its text; the checker raised it in its output (`scripts/REV-056/check/check-output.txt`, the table "mean DL estimates over cells"), and `resolved-after-check.md` names section 5 as the place for the resolution. Its three cell-level figures were confirmed for this report from `C:/qtpR-sim/out-sim3/REV-056/cells.csv` (2,484 rows; 0 cells identical; largest difference 0.00444; correlation 0.99998), and the two line ranges of run.R were read in the frozen copy of the checkout.

## SIM-012.md

1. Line 8. "`<working folder>/SIM-012/recompute.R` and its output `recompute.out` in the same folder," became "`scripts/SIM-012/recompute.R` and its output `scripts/SIM-012/recompute.out`,".
2. Line 9. "`check/recheck.R` and `check/recheck.out` in the same folder recompute" became "`scripts/SIM-012/check/recheck.R` and `scripts/SIM-012/check/recheck.out` recompute".

## SCO-016.md

1. Line 3. "(script `recompute.R`, output `recompute-output.txt`, both in this folder; a check of one rounding in `rounding-check.R` and `rounding-check-output.txt`; an independent recomputation of the deciding table, the validity columns and table S5 in `check/check.R` and `check/check-output.txt`)" became the same text with each file given as `scripts/SCO-016/...` (and `scripts/SCO-016/check/...` for the checker's files), and "both in this folder" removed.

## SIM-028.md

1. Line 3. "(script `recompute.R`, output `recompute-output.txt`, both in this folder)" became "(script `scripts/SIM-028/recompute.R`, output `scripts/SIM-028/recompute-output.txt`)".
2. Line 23. "the wrapper `<follow-up folder>/sim028-stage2.sh`" became "the wrapper `scripts/followups/sim028-stage2.sh`".
3. Line 113. "`check/check-output.txt`" became "`scripts/SIM-028/check/check-output.txt`".

## Not edited

- Bare file names such as `recompute-output.txt` or `recompute.out` later in a section were left as they are; the first mention in each section now gives their folder.
- The phrase "in the same folder" in SIM-028.md, line 3, refers to `C:/qtpR-sim/out-sim3/logs/` (the run logs) and was left as it is.
- No section contained a personal folder path, an e-mail address or a name of a person.
