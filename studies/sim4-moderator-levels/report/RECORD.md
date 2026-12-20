# Record of the full run (entry 22-1)

**Record: C.** The default, that moderator levels are scored as tests of their label's benchmark (procedure L), is to change. Whether and how the sheet changes is the maintainer's decision (protocol section 12).

The run: 2026-12-20, 03:29 to 12:39 UTC, from commit ca5280f with the commands of `FREEZE.md`; 31 cells of 20,000 programs and the check arm of 12,000 programs; no failed program. Every gate (G1, G2, G4, G5, G6, G7) passed, and both controls (C0, cell 1; K_A, cell 31) passed. The files in this folder are copies of the run's output, unchanged; `logs/verdict.log` is the full printout of `verdict.R`.

## Every reading gives C

| Reading | Record |
|---|---|
| The present rule (deciding spreads 0, .04 and "sheet"; cell K) | C |
| With the cells of spread .08 added; with .08 and .16 added | C; C |
| The strict first draft (commit 368cbb1) | C |
| Each family alone: coverage; M5s; M6 | C; C; C |
| The coverage checks of `qtp_check()` (K1, a screen) | attributable failures |

So the rulings R1 to R7 (protocol section 18) do not change the record.

## What failed, in the deciding cells

- **The stated uncertainty of skill.** L's skill interval missed its own expectation (M6) in 7.4% to 8.8% of programs, against the band .025 to .075: FAIL in 7 of the 9 cells with complete dependence across labels, unresolved in the other 11. The stated SE was smaller than the spread of skill across programs: the SE ratio was .90 to .92 with independent labels and .84 to .86 with complete dependence. O and A missed in 4.7% to 5.5%, PASS in every cell. Against the shadow target, in which the same rows are independent reviews (M5s), L missed in 8.1% to 9.3%: FAIL in 16 of 18 cells.
- **Coverage, pooled.** No FAIL: L's coverage of all rows, of level rows, of the other rows of the level labels and the reference forecaster's coverage PASS or are unresolved in every deciding cell.
- **Coverage, one label.** At the spread the sheet's own levels show, the level rows of Int_to_Beh were covered in .901 to .908 of cases (FAIL in all 6 such cells), where O's overall rows of that label were unresolved (.926 to .933).
- **The coverage checks of `qtp_check()`.** On fitted programs at spread 0, the wide coverage check warned in 4.6% to 7.4% of programs under L (bound .025), against 1.8% to 2.8% under O; the wide check of the reference forecaster in 5.3% to 9.4%, against 2.0% to 3.3%; the narrow check of the reference forecaster in 17.6% to 31.0%, against 9.2% to 13.0% (O fails that one too).
- **Sensitivity map** (never deciding): at spreads .08 and .16 applied to every group, L's coverage of level rows fell to about .90 and .84.

## The options under the same classification (printed, not part of the record)

| Option | In the deciding cells | Can it be applied to the sheet? |
|---|---|---|
| A (c2): all 93 level rows set apart | M1, M6 and M7 PASS in every cell and in cell K; M4 PASS or unresolved (.928 to .936) | Yes |
| O: overall estimates only | PASS or unresolved throughout | No: McEachan et al. (2011) and Li et al. (2019) print no overall estimate that the sheet could hold; O is idealized |
| d1: Somoray's levels replaced by its overall estimates | M6 FAIL or unresolved (McEachan's levels remain) | Yes |
| d2: as d1, and McEachan's levels set apart | M6 PASS; Li's level rows covered in .869 to .880 at the sheet spread (FAIL) | Yes |
| B: levels and overall estimates both scored | M6 FAIL in 16 of 18 cells | Partly |

On the real sheet, option A gives 264 scored rows, CRPS skill -.020717 (SE .002436), coverage .962121 and signed TQ 17.361333, against 345, -.023070 (SE .003156), .959420 and 23.079815 with the levels scored (`tools/data-open-decisions.md`, entry 22-1).

## Scope

The record describes the sheet with md5 5862b108056e5f70d1bdf864b62d001f (protocol section 14). It says nothing about whether a level is a test in concept.
