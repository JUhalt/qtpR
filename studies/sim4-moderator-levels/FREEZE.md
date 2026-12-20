# Freeze record, sim4-moderator-levels (2026-12-19, second freeze)

This record freezes the test of `protocol.md`: its scripts, the package source it runs on, the commands, and the one follow-up the protocol allows. It is in force from the commit that enters this record and `pins.txt` in the repository, and replaces the first freeze (commit 368cbb1). No full run was made before that commit.

**Why a second freeze.** Before the full run, the session lead made seven rulings (R1 to R7, protocol section 18) under the maintainer's go-ahead. No performance number of a compared procedure had been printed or read. The rulings make the default easier to keep than the first frozen draft, so rule 3 was considered: it speaks of amendments made after trial numbers were visible, and none were, so it does not apply. `verdict.R` prints the record of the first frozen draft (the "strict first draft") beside the record. The rulings are for the maintainer to confirm; if the maintainer changes one before the full run starts, that makes a third freeze, with a new `pins.txt` and a new record.

## 1. How the hashes were obtained

Every hash below was computed on 2026-12-19 from the files on disk in the worktree of branch `sim4-moderator-levels`, after the last edit of each file: md5 with `md5sum` and with `run.R --mode=pins` (the two agree), sha256 with `sha256sum`. `verdict.R` was run once from this folder on a hand-set fixture to confirm that it accepts this `pins.txt` (it did; protocol section 11). Every file of this folder is stored byte for byte (`.gitattributes`: `* -text`), so a checkout on any system gives the same bytes. This record cannot hold its own hash.

## 2. Package source and data

- **Commit.** The package code is that of main at d49a65a1c1d4c84a5c5f8e69750e2d5a88948ce0 (merge of pull request #29). The two freeze commits change only this folder and add entries to `tools/decisions-v0.1.0.md`; `git diff d49a65a <freeze commit> -- R DESCRIPTION NAMESPACE inst data-raw` is empty.
- **Package fingerprint** (md5 over the "name md5" lines of DESCRIPTION, NAMESPACE and R/*.R, each with carriage returns removed; `pkg_fingerprint()` in run.R): 991db59c51722e556e7da77843cc4a8e. Enforced through `pins.txt`.
- **Sheet.** `inst/extdata/tpb.csv`, md5 5862b108056e5f70d1bdf864b62d001f (as `run.R` reads it in this checkout; 501 rows; 345 scored rows in 35 labels). Under rule 5 the record describes this sheet only.
- **Levels file.** `data-raw/tpb-moderator-levels.csv`, md5 c3d70b799e5132697767898618130dbe (93 rows).
- **R.** R 4.6.2 at `C:/Program Files/R/R-4.6.2/bin/Rscript.exe`, with the packages installed on 2026-12-19 (pkgload among them). Nothing is installed or updated for the run. Each run writes `sessionInfo.txt`.

## 3. Files and hashes

`pins.txt` was printed by `run.R --repo=<repo> --mode=pins > pins.txt`. `run.R` (full mode) and `verdict.R` refuse to run unless every line of it matches.

| File | md5 | sha256 | Enforced |
|---|---|---|---|
| protocol.md | 8bf74ad0d414fb0a1dda6d20d7761e20 | 2106275e2a56fe0f192b3d389e9818e453c304de860003dd1ea6a53dd8d0eb1c | pins.txt |
| run.R | 0f714a170c7a96188f8e6158687a976a | 677f271bc611a33d6a09eaf902bf292c161358f63c258cc7d23ac3964ed6e2c1 | pins.txt |
| verdict.R | 9cf7c18bde01a5e73fd04ed2ccd40dca | fe6d0866225dba7d98a512408150e8e09bbf165094d5357217a19ca2391ec3d6 | pins.txt |
| crosscheck.R | e7fa2a6ba3240e34e0575ad1e5c20e41 | 11526688c3fd66c575a1e75f4d67de57822f084f0049f254a85032a8a685b9c0 | pins.txt; its md5 is also written into every row of crosscheck.csv |
| spread-interval.R | eca5d4f2b3f8e7c6e468686c0a959be2 | a6acee9cf0c076d8b7d83b8d243b2dde0048b9f27f78dae6194644f3176b3278 | record (it reads only the sheet; its result is written into protocol section 5 and `verdict.R`) |
| pins.txt | 8e82dbcd00f76dfc7d446c069476f937 | 128b784313c598828046d8234c0217e60fcd4a387a66324f8ca17f3ac0b1e4c3 | record |
| README.md | 24bda0d336a6efd3927190cd4da46ffc | a9543196f6d8df4a4b2389503f6faf5647b4bc2d6826d03ce68272ef3d0f4fc8 | record |
| .gitattributes | c2c234a0bc007f93742cf8fd2387f1f6 | 81797fd15d9588308755181ca39822cd2c6a97437f87021ba9d39290f48b32bd | record |
| pkg_fingerprint | 991db59c51722e556e7da77843cc4a8e | | pins.txt |
| tpb_md5 | 5862b108056e5f70d1bdf864b62d001f | | pins.txt and run.R |
| levels_md5 | c3d70b799e5132697767898618130dbe | | pins.txt and run.R |

`run.R`, `crosscheck.R` and `verdict.R` are byte for byte the files that ran smoke test 3 (protocol section 13; the identity line of `C:/qtpR-sim/out-sim4/smoke-amend/smoke.log` and its manifest record their md5) and the 13 known-answer fixtures of protocol section 11 (their copies under the fixture folder have the same md5).

**Smoke test 3, shapes only** (2026-12-19, `C:/qtpR-sim/out-sim4/smoke-amend/`, seed base 990000000, 2 blocks of 3 programs, 4 workers): 62 units in 31 cells, no failed program; G1 PASS for L and A; template counts L 345, O 282, A 264, B 363, d1 325, d2 275; G2 PASS (largest difference 0, no inclusion mismatch); 9 to 24 measure rows per unit, 4 check rows per check unit; `crosscheck.R --dry`: Part A 122 rows over 31 cells, agreement at 1e-9 TRUE, Part B 24 rows; `verdict.R --dry`: gates G1, G2, G6, G7 TRUE, 4,565 classification rows, 833 paired rows, 31 G4 cells (at most 11 parts each), 19 deciding cells, rows of L 185 tier 1, 582 screen, 200 reported. Elapsed 138.8 s. No value of any measure, class or record was printed.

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
