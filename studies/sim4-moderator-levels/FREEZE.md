# Freeze record, sim4-moderator-levels (2026-12-19)

This record freezes the test of `protocol.md`: its scripts, the package source it runs on, the commands, and the one follow-up the protocol allows. It is in force from the commit that enters this record and `pins.txt` in the repository. No full run was made before that commit. Before the full run starts, the maintainer may still rule on a point of the protocol (protocol section 2, rule 3; section 17 lists the points on which a ruling would make keeping the default easier); any such ruling makes a new freeze, with a new `pins.txt` and a new record.

## 1. How the hashes were obtained

Every hash below was computed on 2026-12-19 from the files on disk in the worktree of branch `sim4-moderator-levels`, after the last edit of each file: md5 with `md5sum` and with `run.R --mode=pins` (the two agree), sha256 with `sha256sum`. Every file of this folder is stored byte for byte (`.gitattributes`: `* -text`), so a checkout on any system gives the same bytes. This record cannot hold its own hash.

## 2. Package source and data

- **Commit.** The package code is that of main at d49a65a1c1d4c84a5c5f8e69750e2d5a88948ce0 (merge of pull request #29). The freeze commit adds only this folder and an entry in `tools/decisions-v0.1.0.md`; `git diff d49a65a <freeze commit> -- R DESCRIPTION NAMESPACE inst data-raw` is empty.
- **Package fingerprint** (md5 over the "name md5" lines of DESCRIPTION, NAMESPACE and R/*.R, each with carriage returns removed; `pkg_fingerprint()` in run.R): 991db59c51722e556e7da77843cc4a8e. Enforced through `pins.txt`.
- **Sheet.** `inst/extdata/tpb.csv`, md5 5862b108056e5f70d1bdf864b62d001f (as `run.R` reads it in this checkout; 501 rows; 345 scored rows in 35 labels). Under rule 5 the record describes this sheet only.
- **Levels file.** `data-raw/tpb-moderator-levels.csv`, md5 c3d70b799e5132697767898618130dbe (93 rows).
- **R.** R 4.6.2 at `C:/Program Files/R/R-4.6.2/bin/Rscript.exe`, with the packages installed on 2026-12-19 (pkgload among them). Nothing is installed or updated for the run. Each run writes `sessionInfo.txt`.

## 3. Files and hashes

`pins.txt` was printed by `run.R --repo=<repo> --mode=pins > pins.txt`. `run.R` (full mode) and `verdict.R` refuse to run unless every line of it matches.

| File | md5 | sha256 | Enforced |
|---|---|---|---|
| protocol.md | f8595cfe5a777b9c180ff85c7fc225e7 | e03ee2e8af152ef6888b23416f846ef95009e689f5a782cf0f5b6d025f974212 | pins.txt |
| run.R | 08a101321dcd60d561b728b6beee7bfc | b1eb55d87c07af05063184be25abb8c5afbdc759937542192960124d3a1a206d | pins.txt |
| verdict.R | ff97a1ef081eedb3afae0ef38e7586da | 60d24944be83ce0d633b1349007dbd2debbec3d9259e30115539e718c566c902 | pins.txt |
| crosscheck.R | 7c89a08056a74c2c09e9e3af14b8e32a | 9f39acd938f2dc58b758f18be2eebf9de7b1601c045317b355ffe9ed296d623c | pins.txt; its md5 is also written into every row of crosscheck.csv |
| pins.txt | 29d5b9b33c43f3a1c898935df21b5b5b | 984971c7d1818774f7dc598926a1602bb3a1dc91d27f823cb46bcaee0ab53183 | record |
| README.md | f17a69ef8f9ad69a67f234c289fa4ee2 | b201bd283e2ff243445ae17a41e7cefa1648fbb788ffde82b82102fe8410b67c | record |
| .gitattributes | c2c234a0bc007f93742cf8fd2387f1f6 | 81797fd15d9588308755181ca39822cd2c6a97437f87021ba9d39290f48b32bd | record |
| pkg_fingerprint | 991db59c51722e556e7da77843cc4a8e | | pins.txt |
| tpb_md5 | 5862b108056e5f70d1bdf864b62d001f | | pins.txt and run.R |
| levels_md5 | c3d70b799e5132697767898618130dbe | | pins.txt and run.R |

`run.R` and `crosscheck.R` are byte for byte the files that ran smoke test 2 (protocol section 13; the smoke manifest records their md5). `verdict.R` changed after that smoke test only to report one more measure (the reference forecaster's coverage of the other rows of the level labels); the dry verdict and the eight known-answer cases were then run again with the frozen file and gave the same structure and the expected records.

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
| exit 0, RECORD W | W, for the sheet with md5 5862b108056e5f70d1bdf864b62d001f only (rule 5), within the scope of protocol section 14 |
| exit 0, RECORD U | U: unresolved, no warrant (rule 4); the source of the U is printed |

The readings printed beside the record (per-family records, the record without M5, restricted spreads, point estimates, t readings, options A, B, d1, d2 and the shadow Lsh) never change it. Under rule 3 as read in protocol section 2, an amendment made after any number of the full run is visible that would make keeping the default easier can never change a C into U or W, nor a U into W; the record of the frozen rule stands and the other reading is printed beside it.

## 7. Not allowed after the freeze

- Changing any file of this folder, the package code under `R/`, `DESCRIPTION`, `NAMESPACE`, or the two data files, between the freeze and the last `verdict.R` (except through a new freeze before the full run starts, section intro).
- Running the full run with any seed base other than 220000000, or 260000000 for the one reseed of section 5; writing the full run anywhere but `C:/qtpR-sim/out-sim4/full/`.
- Running fewer or more programs, more cells, or another follow-up than section 5 names; changing the size because the run is slow.
- Reading any output of the full run before `verdict.R` has printed its record, except the run log's structural lines. `crosscheck.csv` is run output.
- Moving a deciding cell or measure to "reported only", changing a band, bound, multiple of the Monte Carlo SE or tie-break, or deciding on a reading that `verdict.R` prints as reported only.
- Repairing a script after the full run and keeping the run's record: a code error found after the run means no record and a new freeze (protocol section 10).
- Using smoke-test output for anything but time and structure.

## 8. Rule 5

This test uses the TPB layout. Its record describes the sheet with md5 5862b108056e5f70d1bdf864b62d001f and does not carry to any other sheet. It is rerun once on the release sheet when the data are final, with the frozen scripts. Following the sim3 ruling on N1 (studies/sim3-defaults/report/DECISIONS.md, recommendation 8, option b), only the block "sheet constants" at the top of `run.R` changes in that rerun: the sheet's md5, the levels file's md5, the number of levels, the scored counts of gate G7 and the real-sheet figures of gate G1. They are printed for the release sheet by `run.R --repo=<release checkout> --mode=constants`. The sheet spreads that `run.R` checks against protocol section 5 are also printed by that command; whether they may change with the layout is part of the same ruling and is recorded as open here. A release sheet that sets every level apart makes the rerun moot.
