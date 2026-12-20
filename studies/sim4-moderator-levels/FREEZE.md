# Freeze record, sim4-moderator-levels (2026-12-19, third freeze)

This record freezes the test of `protocol.md`: its scripts, the package source it runs on, the commands, and the one follow-up the protocol allows. It is in force from the commit that enters this record and `pins.txt` in the repository, and replaces the first freeze (commit 368cbb1) and the second (commit cfbed6b). No full run was made before that commit.

**Why a second freeze.** Before the full run, the session lead made seven rulings (R1 to R7, protocol section 18) under the maintainer's go-ahead. No simulated performance number of a compared procedure had been printed or read; the real sheet's own figures for L and A were known, and R1 cites them. The rulings make the default easier to keep than the first frozen draft, so rule 3 was considered: it speaks of amendments made after trial numbers were visible, and none were, so it does not apply. `verdict.R` prints the record of the first frozen draft (the "strict first draft") beside the record. The rulings are for the maintainer to confirm; if the maintainer changes one before the full run starts, that makes a new freeze, with a new `pins.txt` and a new record.

**Why a third freeze.** Two reviewers then checked the rulings as applied. Their findings changed text and printing only (protocol section 18, last part): the account of what can be foreseen (section 8) now says that a C through M6, and through M5s, is the likeliest record, because the stated skill SE under L is likely too small; "no performance number" now reads "no simulated performance number"; the W scope names the overlaps actually drawn; and `verdict.R` prints, beside M5s, L's mean skill minus the shadow's in units of L's SE and within-block SD, and "AF" or "no AF" for the K1 family. The rule, the tiers, the deciding cells, the bands, `run.R` and `crosscheck.R` did not change. `protocol.md`, `verdict.R`, `README.md` and `pins.txt` did.

## 1. How the hashes were obtained

Every hash below was computed on 2026-12-19 from the files on disk in the worktree of branch `sim4-moderator-levels`, after the last edit of each file: md5 with `md5sum` and with `run.R --mode=pins` (the two agree), sha256 with `sha256sum`. `verdict.R` was run once from this folder on a hand-set fixture to confirm that it accepts this `pins.txt` (it did; protocol section 11). Every file of this folder is stored byte for byte (`.gitattributes`: `* -text`), so a checkout on any system gives the same bytes. This record cannot hold its own hash.

## 2. Package source and data

- **Commit.** The package code is that of main at d49a65a1c1d4c84a5c5f8e69750e2d5a88948ce0 (merge of pull request #29). The freeze commits change only this folder and add entries to `tools/decisions-v0.1.0.md`; `git diff d49a65a <freeze commit> -- R DESCRIPTION NAMESPACE inst data-raw` is empty.
- **Package fingerprint** (md5 over the "name md5" lines of DESCRIPTION, NAMESPACE and R/*.R, each with carriage returns removed; `pkg_fingerprint()` in run.R): 991db59c51722e556e7da77843cc4a8e. Enforced through `pins.txt`.
- **Sheet.** `inst/extdata/tpb.csv`, md5 5862b108056e5f70d1bdf864b62d001f (as `run.R` reads it in this checkout; 501 rows; 345 scored rows in 35 labels). Under rule 5 the record describes this sheet only.
- **Levels file.** `data-raw/tpb-moderator-levels.csv`, md5 c3d70b799e5132697767898618130dbe (93 rows).
- **R.** R 4.6.2 at `C:/Program Files/R/R-4.6.2/bin/Rscript.exe`, with the packages installed on 2026-12-19 (pkgload among them). Nothing is installed or updated for the run. Each run writes `sessionInfo.txt`.

## 3. Files and hashes

`pins.txt` was printed by `run.R --repo=<repo> --mode=pins > pins.txt`. `run.R` (full mode) and `verdict.R` refuse to run unless every line of it matches.

| File | md5 | sha256 | Enforced |
|---|---|---|---|
| protocol.md | 64e890deceb901c497b2d19b39679522 | f53d5d1ae007344189391df785642ea53d4147bfa30ef87a03d2f8badd94af38 | pins.txt |
| run.R | 0f714a170c7a96188f8e6158687a976a | 677f271bc611a33d6a09eaf902bf292c161358f63c258cc7d23ac3964ed6e2c1 | pins.txt |
| verdict.R | 5ac611cb21cf6f6c23711b2bf02bfe55 | 47826c347600e79f3fa1752899f39210447a127361435bddf679c8cf1ddb570e | pins.txt |
| crosscheck.R | e7fa2a6ba3240e34e0575ad1e5c20e41 | 11526688c3fd66c575a1e75f4d67de57822f084f0049f254a85032a8a685b9c0 | pins.txt; its md5 is also written into every row of crosscheck.csv |
| spread-interval.R | eca5d4f2b3f8e7c6e468686c0a959be2 | a6acee9cf0c076d8b7d83b8d243b2dde0048b9f27f78dae6194644f3176b3278 | record (it reads only the sheet; its result is written into protocol section 5 and `verdict.R`) |
| pins.txt | c064bc657858becb151f431635c5b42a | 48be86e57fc81579d9f7bf2f986be76da42e4f4f993bf15b21993fa4a33ce548 | record |
| README.md | 1ddec1c76c086cd308ca09745d6c8e3c | f0998699f17a302b53f0a2b4c9d3ea1cfe12ddadc742532cbda638be2cff3b20 | record |
| .gitattributes | c2c234a0bc007f93742cf8fd2387f1f6 | 81797fd15d9588308755181ca39822cd2c6a97437f87021ba9d39290f48b32bd | record |
| pkg_fingerprint | 991db59c51722e556e7da77843cc4a8e | | pins.txt |
| tpb_md5 | 5862b108056e5f70d1bdf864b62d001f | | pins.txt and run.R |
| levels_md5 | c3d70b799e5132697767898618130dbe | | pins.txt and run.R |

`run.R`, `crosscheck.R`, `verdict.R` and `protocol.md` are byte for byte the files that ran smoke test 4 (protocol section 13; the identity line of `C:/qtpR-sim/out-sim4/smoke-amend/final/smoke.log` records their md5) and the 21 hand-set known-answer fixtures run after it (the 13 of protocol section 11 and 8 added by a reviewer of the rulings; their copies under the fixture folder have the same md5). `verdict.R` was run once from this folder on a copy of the ideal fixture and accepted this `pins.txt` (record W, as set by hand).

**Smoke test 4, shapes only** (2026-12-19, `C:/qtpR-sim/out-sim4/smoke-amend/final/`, seed base 990000000, 2 blocks of 3 programs, 4 workers, TMPDIR, TMP and TEMP set to `C:/qtpR-sim/tmp`): setup 9.5 s; sheet spreads at overlap 0 equal P5 (TRUE); G1 PASS for L and A; template counts L 345, O 282, A 264, B 363, d1 325, d2 275; 62 units in 31 cells, no failed program; G2 PASS (largest difference 0, no inclusion mismatch); 9 to 24 measure rows per unit, 4 check rows per check unit; fast path .129 s per program, check arm 9.38 s per program; `crosscheck.R --dry`: Part A 122 rows over 31 cells, agreement at 1e-9 TRUE, Part B 24 rows; `verdict.R --dry`: gates G1, G2, G6, G7 TRUE, 4,565 classification rows, 833 paired rows, 31 G4 cells (at most 11 checks each), 19 deciding cells (1, 2, 5, 6, 7, 10, 11, 12, 15, 16, 17, 20, 21, 22, 25, 26, 27, 30, 31), rows of L 185 tier 1, 582 screen, 200 reported. Elapsed 143.0 s. No value of any measure, class or record was printed.

**Known-answer fixtures** (hand-set values, not simulation output; record / strict first draft): ideal W / W; L's pooled M3 failing, O passing C / C; a screen failing C / C; a screen unresolved W (listed under "no warrant") / U; L's M1 unresolved U / U; L and O failing M6 equally U / U; K2 raised W / C; M5 missing W / C; a failure only at spread .16 W (C with .08 and .16 added) / C; control K_A failing U / U; gate G7 INVALID, exit 2; gate G4 exit 3 with `g4-failed.txt` naming cell 12; O's M1 unresolved W / U; L's M1 on the edge U / U; two failed programs U / U; an AF only in cell K C / C; a failed control with an AF C / C; K1 warning where L's M1 fails U / C; K1 warning where L's M1 passes C (K1 family "AF") / C; AF through (ii) C / C; a screen failing as much as O W (listed as FAIL under "no warrant") / U. All as the protocol states.

## 4. Seeds

Full run base 220000000. The one reseed after a failure of gate G4: base 260000000 (`--seedset=2`). Smoke test: 990000000, never used by the full run.

## 5. Commands

Run in Git Bash, in this order. `<repo>` is the worktree of the freeze commit, `C:/qtpR-sim/work/2026-12-19/wt-sim4`, with `git status` clean. The full run uses 12 worker processes (`--cores=12`, plus an idle master process); run nothing else on the machine meanwhile.

```
export TMPDIR=C:/qtpR-sim/tmp TMP=C:/qtpR-sim/tmp TEMP=C:/qtpR-sim/tmp
mkdir -p C:/qtpR-sim/tmp C:/qtpR-sim/out-sim4/full/logs
cd C:/qtpR-sim/work/2026-12-19/wt-sim4/studies/sim4-moderator-levels
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/work/2026-12-19/wt-sim4 --out=C:/qtpR-sim/out-sim4/full/ --mode=full --cores=12 > C:/qtpR-sim/out-sim4/full/logs/run.log 2>&1
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" crosscheck.R --repo=C:/qtpR-sim/work/2026-12-19/wt-sim4 --out=C:/qtpR-sim/out-sim4/full/ > C:/qtpR-sim/out-sim4/full/logs/crosscheck.log 2>&1
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim4/full/ > C:/qtpR-sim/out-sim4/full/logs/verdict.log 2>&1; echo "verdict exit $?"
```

If the run is interrupted, the same `run.R` command resumes it (finished units are skipped; a unit or raw file is moved into place only when complete). The run is completed at full size whatever time it takes. Estimated time on 12 workers: about 6.8 hours (5.6 to 9.1; protocol section 13); it may span more than one session.

**Follow-up, only if `verdict.R` exits 3** (gate G4 failed, protocol section 10), and only if no code error is found. `verdict.R` has written the failing cells to `C:/qtpR-sim/out-sim4/full/g4-failed.txt`. Rerun those cells once, then the cross-check and the verdict with the same list (`<ids>` is the content of that file):

```
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/work/2026-12-19/wt-sim4 --out=C:/qtpR-sim/out-sim4/full/ --mode=full --cores=12 --seedset=2 --cells=<ids> > C:/qtpR-sim/out-sim4/full/logs/reseed.log 2>&1
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" crosscheck.R --repo=C:/qtpR-sim/work/2026-12-19/wt-sim4 --out=C:/qtpR-sim/out-sim4/full/ --reseeded=<ids> > C:/qtpR-sim/out-sim4/full/logs/crosscheck-2.log 2>&1
"C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim4/full/ --reseeded=<ids> > C:/qtpR-sim/out-sim4/full/logs/verdict-2.log 2>&1; echo "verdict exit $?"
```

The scripts refuse a `--reseeded` list that differs from `g4-failed.txt`, a listed cell whose seed-set-1 units passed G4, and seed-set-2 units of a cell not listed. There is no second reseed: a second failure of G4 makes the run INVALID.

**Exit status of `verdict.R`.** 0 record printed (read the RECORD line; a failed control is printed beside it); 1 refusal; 2 INVALID (a gate failed; no record); 3 G4 failed, reseed allowed.

## 6. From the printed outcome to the record

| verdict.R | Record for entry 22-1 |
|---|---|
| exit 1 | none yet: the cause (pins, identity, usage) is put right without changing any frozen file, and verdict.R is run again |
| exit 2 | none (INVALID, protocol sections 10 and 11) |
| exit 3 | not final: the follow-up of section 5, then verdict.R again |
| exit 0, RECORD C | C: the default is to change; the families that gave it are printed. Whether and how the sheet changes is the maintainer's decision |
| exit 0, RECORD W | W, for the sheet with md5 5862b108056e5f70d1bdf864b62d001f only (rule 5), within the scope that the W text states (tier-1 measures of L in the deciding cells) and of protocol section 14; the screens listed under "no warrant for this measure" have no warrant |
| exit 0, RECORD U | U: unresolved, no warrant (rule 4); the source of the U is printed (tier 1 unresolved; tier 1 failing as much as the comparator; a failed control) |

The readings printed beside the record (the strict first draft's record, the per-family records, the records with spread .08 added and with .08 and .16 added, the sensitivity map, M5, K2 and K3, point estimates, t readings, options A, B, d1, d2 and the shadow Lsh) never change it. Under rule 3 as read in protocol section 2, an amendment made after any number of the full run is visible that would make keeping the default easier can never change a C into U or W, nor a U into W; the record of the frozen rule stands and the other reading is printed beside it.

## 7. Not allowed after the freeze

- Changing any file of this folder, the package code under `R/`, `DESCRIPTION`, `NAMESPACE`, or the two data files, between the freeze and the last `verdict.R` (except through a new freeze before the full run starts, section intro).
- Running the full run with any seed base other than 220000000, or 260000000 for the one reseed of section 5; writing the full run anywhere but `C:/qtpR-sim/out-sim4/full/`.
- Running fewer or more programs, more cells, or another follow-up than section 5 names; changing the size because the run is slow.
- Reading any output of the full run before `verdict.R` has printed its record, except the run log's structural lines. `crosscheck.csv` is run output.
- Moving a deciding cell or measure to "reported only" or between the tiers, changing a band, bound, multiple of the Monte Carlo SE, tie-break or the deciding spreads, or deciding on a reading that `verdict.R` prints as reported only (among them the strict first draft's record).
- Repairing a script after the full run and keeping the run's record: a code error found after the run means no record and a new freeze (protocol section 10).
- Using smoke-test output for anything but time and structure.

## 8. Rule 5

This test uses the TPB layout. Its record describes the sheet with md5 5862b108056e5f70d1bdf864b62d001f and does not carry to any other sheet. It is rerun once on the release sheet when the data are final, with the frozen scripts. Following the sim3 ruling on N1 (studies/sim3-defaults/report/DECISIONS.md, recommendation 8, option b), only the block "sheet constants" at the top of `run.R` changes in that rerun: the sheet's md5, the levels file's md5, the number of levels, the scored counts of gate G7 and the real-sheet figures of gate G1. They are printed for the release sheet by `run.R --repo=<release checkout> --mode=constants`. The sheet spreads that `run.R` checks against protocol section 5 are also printed by that command; whether they may change with the layout is part of the same ruling and is recorded as open here. A release sheet that sets every level apart makes the rerun moot.
