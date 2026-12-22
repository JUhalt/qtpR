# sim7-coverage-release

Does the record of the frozen test CHA-044 (`studies/sim3-defaults/CHA-044/`) cover the bundled sheet? Issue #37.

CHA-044 tested the coverage verdict rule of `qtp_check()` on the TPB sheet of 2026-12-18 (10 tested groups). The bundled sheet has 12. This study runs CHA-044's design and decision rule again with the bundled sheet's groups and the current package code, and compares the outcome with CHA-044's record. `protocol.md` has the design, the rule, and the table "Differences from CHA-044" (section 13).

Most of the outcome can be foreseen from CHA-044's published results. Section 14 of `protocol.md` says what is open: four entries of the list of layouts in which the capped rule cannot warn, none of them a layout of the bundled sheet, and the reported numbers of the two TPB layouts. COVERED carries CHA-044's record C to the bundled sheet. It is not a warrant (section 15).

## Files

| File | What it does |
|---|---|
| `protocol.md` | The question, the rule in the current code (section 1), the design, the decision rule (section 7), the coverage reading (section 11), the differences from CHA-044 (section 13), what is foreseeable (section 14), the five rules (section 15), the changes after the reviews (section 16) |
| `run.R` | Computes the cells. A copy of CHA-044's `run.R`; pins the sheet, the package files and the groups of the fit |
| `verdict.R` | Applies the rule to a full run and prints `VERDICT:` and `COVERAGE:`. A copy of CHA-044's `verdict.R` |
| `.gitattributes` | Keeps the files byte for byte, so their md5 sums do not depend on the checkout |

## Commands

Run from any folder. `--repo` defaults to this repository. Output goes to a folder outside the repository.

```sh
# 1. Check the pins against the checkout (writes nothing; exit 0 when all match)
Rscript --vanilla studies/sim7-coverage-release/run.R --mode=pins

# 2. Pilot: 26 cells, 2,000 programs each; exact values left blank
Rscript --vanilla studies/sim7-coverage-release/run.R --out=<pilot folder> --mode=pilot --cores=6

# 3. Full run: 3,044 cells, 50,000 programs per simulated cell (plan 2 hours on 10 cores, 2.5 hours on 8).
#    After an interruption, give the same command again: finished cells are kept
Rscript --vanilla studies/sim7-coverage-release/run.R --out=<out> --mode=full --cores=10

# 4. Verdict. Always give --cha044: the cells that do not depend on the sheet are compared with that run
Rscript --vanilla studies/sim7-coverage-release/verdict.R --out=<out> --cha044=<cells.csv of the CHA-044 full run>
```

`--out` may be given by the environment variable `QTPR_SIM7_OUT`, and `--cha044` by `QTPR_CHA044_CELLS`. `verdict.R` refuses pilot output (exit 2) and an invalid run (exit 3).

The package stamp pin is the value for a Windows checkout with `core.autocrlf = true`. On a checkout with LF line endings `run.R` stops before computing anything (`protocol.md`, section 10).

## Status (2026-12-21)

- Written, revised after two reviews (`protocol.md`, section 16), and frozen (`FREEZE.md`). The result will be in `report/`.
- Base: commit 1d9a567 (qtpR 0.2.0). `--mode=pins`: every value equals its pin.

## Pilot of 2026-12-21

Only its structure, checks, timing and counts of differing values were read. The exact values are blank in its `cells.csv`.

- 26 cells, 62 group types, 0 failures. Code stamp `run:2c79ce1c3f4847973aaaa263adc6aead pkg:24290368ebc596cc54d53ed6ef371a7e`.
- Checks: 1,316 group verdicts through the package's own functions, 0 programs with a mismatch; 42,716 count pairs through `chk_verdict()` and `chk_verdict_joint()`; largest quadrature error 2.3e-12, largest marginal error 3.0e-14. Both TPB layouts have 12 tested groups, and their inputs reproduced the `coverage` table of `qtp_check()`.
- Resuming: the run was stopped by ending its processes after 145 s, with 23 cells finished. The same command then computed the other 3 in 78 s. A second pilot without interruption (144.5 s) gave the same `cells.csv` (md5 ef84e8f8ddabfd39b53cb864b0163b33).
- The 21 cells that do not depend on the sheet equal those of CHA-044's last pilot in all 284 columns (the code stamp aside).
- `verdict.R` refused the pilot output (exit 2), as the protocol requires.
- These runs used 6 cores, beside about ten other R processes.

After the two reviews `verdict.R` and the text were changed, and `run.R` was not. The pilot was run once more, with 6 cores:

- 26 cells, 62 group types, 0 failures. `cells.csv` has the same md5 (ef84e8f8ddabfd39b53cb864b0163b33), and the 26 cell files equal the earlier ones, times aside. It took 322 s because other jobs were running.
- `verdict.R` refused the pilot output (exit 2). On made-up files (CHA-044's `cells.csv` with the TPB cells relabelled to 12 groups and single values changed) it gave each of the three outcomes and both kinds of changed list with exit 0, and exit 3 when a gate failed.
