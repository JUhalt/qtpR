# Joint freeze record, six default tests (2026-12-18)

This record freezes the six tests of `PROTOCOL.md`: their scripts, the package source they run on, the commands, and the follow-up commands. It is in force from the commit that enters it in the repository together with the register amendments. No test is run in full mode before that commit.

## How the hashes were obtained

Every md5 below was recomputed with `md5sum` on 2026-12-18 for this record, from the files on disk. Two sets were recomputed: the scripts in `C:/qtpR-sim/work/2026-12-11/defaults/<ID>/`, and the package files of the frozen copy. All of them agree with the draft of 2026-12-18 and with the make-ready reports.

The 35 files under `<ID>/` in this folder were copied with `cp` and checked with md5 against their sources; all 35 are identical. The five sha256 values in REV-056's `FREEZE-sha256.txt` were checked with `sha256sum` and agree.

The package fingerprints in section 7 were not recomputed independently. Each test computes its own by its own method. Each value was read from that test's `pilot-freeze/` output, which the test wrote from the frozen copy.

## Conventions

- `R` is `"C:/Program Files/R/R-4.6.2/bin/Rscript.exe"`.
- Scripts are run from their piloted location, `C:/qtpR-sim/work/2026-12-11/defaults/<ID>/`, not from the copies in this folder. The pilots used the same form: `cd` into the folder, then `Rscript run.R`.
- Every full run uses `--repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`, `--cores=10` and `--out=C:/qtpR-sim/out-sim3/<ID>/`.
- Logs go to `C:/qtpR-sim/out-sim3/logs/`.
- Run one test at a time. Do not edit any file in a test folder between the start of its run and its last verdict.

## Common check

Before each full run, each follow-up and each verdict.R call, recompute and compare with this record:

- the md5 of the test's scripts (sections 1-6);
- the md5 of every package file (section 7).

Three tests do not enforce their freeze in full (CHA-044, CHB-016 for protocol.md, SIM-028), so this check is part of the freeze. `run-all.sh` makes it for the stage-1 runs and their verdicts.

---

## 1. CHB-016 (tau_sensitivity / tau_hindsight trigger)

| File | md5 |
|---|---|
| protocol.md | 580d5d7a5147a8fc73fd9bc3e832fcac |
| run.R | 36f78def8763f81385b7d5f18bbbc2b8 |
| verdict.R | 974a5bbfeb676e8b3a727b8f0130558f |
| crosscheck.R | 01e0f1ab46551b0f9523a7d50076e9a0 |
| NOTES.md (record only) | 8f4a7167a8950f760728a1556669f59b |

- **Fingerprint.** `code_hash` 3d5437feb034eb179f6e151854a8afdc. This is an md5 over per-file md5s of DESCRIPTION, NAMESPACE and R/*.R, with carriage returns removed. The tpb.csv md5 is 712943f1407979d6cf5dc97d5f955787.
- **Enforced.**
  - run.R stops on another code hash or sheet. `--accept-code` can override the code pin, but verdict.R refuses such a run.
  - verdict.R pins the run.R md5, the base seed, `code_hash` and the tpb md5, and refuses a mismatch with exit 2. It also checks the manifest's script md5s and the md5 of cells.csv. It prints the md5 of protocol.md but does not refuse on it.
- **Seeds.** Full run 1601601 (pilot 9901601).
- **Commands.**
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/CHB-016 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/CHB-016/ --mode=full --cores=10 > C:/qtpR-sim/out-sim3/logs/CHB-016-run.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/CHB-016 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/CHB-016/ > C:/qtpR-sim/out-sim3/logs/CHB-016-verdict.log 2>&1
  ```
  verdict.R also writes `C:/qtpR-sim/out-sim3/CHB-016/verdict.csv`.
- **Follow-up.** None. crosscheck.R is optional and not a gate.
- **Exit status of verdict.R.** 0 verdict; 2 refusal (pilot output, pin mismatch, usage); 3 INVALID.
- **Readings.** Settled by RULINGS.md: B1-B4 and B7. No further ruling is needed before the run.
- **Hours on 10 cores.** 1.0-1.3 (9.4-12.8 core-hours); allow 2-2.5.

## 2. CHA-044 (coverage verdict rule)

| File | md5 |
|---|---|
| protocol.md | a81657d602579eef51ef5ece5e19bd9d |
| run.R | f8fb704194160d4891e28ef806397e58 |
| verdict.R | 9e4edacc9c8df9996f43f9b9917589ab |
| checks/crosscheck.R | 84c29af49c95f6d91e03d3682f1e6587 |
| NOTES.md (record only) | b9b53910971c33150ea60c49c26c9fb2 |

- **Fingerprint.** The stamp's `pkg:` part is a5c0bfccb4679c5994df2e8ec30d7f81. It is the md5 of `package_md5.txt` as written by `writeLines()` on Windows (CRLF). It covers DESCRIPTION, NAMESPACE, R/, data/ and inst/extdata/tpb.csv. The tpb.csv md5 is 712943f1407979d6cf5dc97d5f955787. The pilot-freeze stamp was `run:f8fb704194160d4891e28ef806397e58 pkg:a5c0bfccb4679c5994df2e8ec30d7f81`.
- **Enforced.**
  - run.R pins `K$tpb_md5` and `K$pkg_stamp` and stops before loading anything if either differs. No option overrides this.
  - verdict.R reports the stamp and the sheet against its pins, but refuses on neither. It also does not refuse a run.R or protocol.md beside it that differs. Compare the stamp and the manifest's md5 lines in the verdict log with this record before using the verdict.
- **Seeds.** Full run 4404401; reseed 4404402 (pilot 9404401).
- **Commands.**
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/CHA-044 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/CHA-044/ --mode=full --cores=10 > C:/qtpR-sim/out-sim3/logs/CHA-044-run.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/CHA-044 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/CHA-044/ > C:/qtpR-sim/out-sim3/logs/CHA-044-verdict.log 2>&1
  ```
  verdict.R prints to the console only; the log is its record.
- **Follow-up** (protocol section 7, step 0). This applies only when verdict.R exits 3 (INVALID RUN) because G3's consistency comparisons alone failed, and no code error is found. Then recompute the failing cells once with the second seed base, in the same folder; the first results move to `cells/seed1/`. Then run verdict.R again (log `CHA-044-verdict-2.log`). A cell that fails again makes the run invalid. There is no third seed.
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/CHA-044 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/CHA-044/ --mode=full --cores=10 --reseed=<failing cell ids as printed by verdict.R> > C:/qtpR-sim/out-sim3/logs/CHA-044-reseed.log 2>&1
  ```
- **Exit status of verdict.R.** 0 verdict; 2 stop (pilot output, wrong design, usage); 3 INVALID RUN.
- **Hours on 10 cores.** About 2.3 (1.5-2.7). This comes from a projection defined after the timing was seen.

## 3. REV-056 (qtp_compare tau)

| File | md5 | sha256 (FREEZE-sha256.txt) |
|---|---|---|
| protocol.md | 9c2ba000c5528e43a1d210e7def80071 | b27c9959b7a9a65ec0692463a9f73c6714327b507b6200e0a95af69540014425 |
| run.R | 07489930e8d731d0bd37a6235610fd45 | 6745a1772bd6119a4b6c4e227406e61b74315002151e184832dfc82df786c2c3 |
| verdict.R | dc6af9690f761fa4b7f51c5a9febf7a7 | 2693de02ee6f58c47853f0af1073f8e46c0c5c10bf4f22fc3e12889a8dd3b108 |
| crosscheck.R | f3aac61393193b28cf95a1862412e605 | 454c5f7db302b686f9eac9261ec1463dc12c73b578898d6cfbec464d78ddb9e8 |
| reversal-table.R | e4ef0275c6cbacf349ee6a013e230d5a | 82c54722f0656dacd5212dd9b0ec75e65ca00a7d0ce0b539a84788d37585d4a4 |
| FREEZE-sha256.txt (record) | 1cec803589467d5cbe5217a91f3c4445 | |
| NOTES.md (record only) | 357551f2702cab596d88a65262b2a00a | |

- **Fingerprint.** sha256:f072ffbe0eee72242905851b6a0b3acfaf8e1e6dc408f72939566f7cd1864c35, over DESCRIPTION, NAMESPACE and R/ with line endings normalized. This value is recorded, not enforced. run.R stops only if the source changes during a run or differs between invocations into one folder. Check the value in the manifest by hand.
- **Seeds.** Full run 5602026; follow-up 5605001 (pilot 5609001).
- **Commands.** crosscheck.R is validity gate 5 and must run before verdict.R.
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/REV-056 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/REV-056/ --mode=full --cores=10 > C:/qtpR-sim/out-sim3/logs/REV-056-run.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/REV-056 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" crosscheck.R --out=C:/qtpR-sim/out-sim3/REV-056/ > C:/qtpR-sim/out-sim3/logs/REV-056-crosscheck.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/REV-056 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/REV-056/ > C:/qtpR-sim/out-sim3/logs/REV-056-verdict.log 2>&1
  ```
- **Follow-up** (protocol 7.5 and 7.6). Each follow-up runs in a folder of its own, with the follow-up seed and 60,000 replications. There is no second follow-up.
  - **Outcome C** (only unconfirmed triggers). verdict.R exits 0 on outcome C, so read the printed VERDICT line. Use the cell list that verdict.R prints.
    ```
    cd C:/qtpR-sim/work/2026-12-11/defaults/REV-056 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/REV-056-followup/ --mode=followup --cells=<list printed by verdict.R> --cores=10 > C:/qtpR-sim/out-sim3/logs/REV-056-followup.log 2>&1
    cd C:/qtpR-sim/work/2026-12-11/defaults/REV-056 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/REV-056/ --followup=C:/qtpR-sim/out-sim3/REV-056-followup/ > C:/qtpR-sim/out-sim3/logs/REV-056-verdict-2.log 2>&1
    ```
  - **Failed gate 4 (mirror), with no defect found.** Run the same run.R command with the pair list verdict.R prints, into `C:/qtpR-sim/out-sim3/REV-056-mirror/`. Then call verdict.R with `--mirror-followup=C:/qtpR-sim/out-sim3/REV-056-mirror/`.
  - `--cores=10` is the run convention. The protocol's follow-up commands omit it (PROTOCOL.md section 7, erratum 6).
- **Exit status of verdict.R.** 0 for outcomes A, B and C alike; every failure stops with status 1. Read the VERDICT line.
- **Hours on 10 cores.** Main run about 1.9 (3.3 loaded; 5.4 worst case, unmeasured). The follow-up depends on the number of cells; one small cell took 14 s at 60,000 replications in the pilot.

## 4. SIM-012 (SE distribution of the simulator)

| File | md5 |
|---|---|
| protocol.md | dfc5710b02fc2d93abca0eddef3f0373 |
| run.R | ba5e981c039ee762a279d3fde419fd61 |
| verdict.R | fbbe0a7ccc852dc568c66346ee5fe2e9 |
| crosscheck.R | a65889614766584b74319442274b078e |
| NOTES.md (record only) | 86ea4423aefa3037f2fa9ee73d21c25c |

- **Fingerprint.** e1aaef2710d7cae1fd12c9c11de36fae, the md5 of `basename md5` lines of R/*.R and NAMESPACE, with package version 0.0.1.9006. DESCRIPTION is covered only through its Version field.
- **Enforced.**
  - Both scripts hard-code the fingerprint and the version.
  - verdict.R pins the run.R md5 and checks the base seed, draws and alpha.
  - run.R's stop on modified files under git cannot act on the frozen copy, which has no `.git` (PROTOCOL.md section 7, erratum 3).
- **Seeds.** Stage 1: full 512000000 (pilot 912000000). Stage 2: full 612000000 (pilot 962000000). Generator checks use base - 1, base - 11 to - 14 and base - 16 to - 19.
- **Commands.**
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/SIM-012 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-012/ --mode=full --cores=10 > C:/qtpR-sim/out-sim3/logs/SIM-012-run.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/SIM-012 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/SIM-012/ > C:/qtpR-sim/out-sim3/logs/SIM-012-verdict.log 2>&1
  ```
  verdict.R takes one argument and strips `--out=`. The bare folder works as well.
- **Follow-up** (stage 2, protocol section 7, step 2). Run stage 2 only if verdict.R exits 3 ("STAGE 2 REQUIRED"). It runs in the same folder, and the rule chooses the cells. Then run verdict.R again (log `SIM-012-verdict-2.log`). Keep the first verdict log: it holds the stage-1 rates that the rule-3 reading of PROTOCOL.md section 5 uses.
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/SIM-012 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-012/ --mode=full --stage=2 --cores=10 > C:/qtpR-sim/out-sim3/logs/SIM-012-stage2.log 2>&1
  ```
  If a generator check fails at the start (chance about .002), run.R stops before any program. verdict.R refuses any other seed. The test then has no verdict and no warrant (RULINGS.md M1).
- **Exit status of verdict.R.** 0 verdict (FIRES, DOES NOT FIRE, INDETERMINATE); 1 refusal; 2 CONTROL FAILED; 3 stage 2 required.
- **Hours on 10 cores.** Stage 1 about 2.0 (1.5-3.5). Stage 2 takes 0.6-1.0 per flagged cell. The 1.5x factor for 10 workers is assumed.

## 5. SCO-016 (blank delta_se read as 0)

| File | md5 |
|---|---|
| protocol.md | 275e5ed2a5cb2d24fe2649954e6fff55 |
| run.R | b8e77f78fba21363d135cd8fdb5aea7e |
| verdict.R | 68fb7ea55a3103d63e9a70f03680715b |
| crosscheck.R | aa93b2604a078566630a341145637a63 |
| FREEZE.txt (the test's own, 2026-12-18 17:40:50 EST; read by run.R and verdict.R) | 0e687d9c0e1bb7c4ed55ab1e3022cdfe |
| freeze.R (record; do not run) | 569e7004b3671ca8a038c6a2dd5b869a |
| NOTES.md (record only) | c0cefd549eecaac75569d2863acc633a |

- **Fingerprint.** `package_r_md5` 87068dff677c124b48f2df42c2307fe0, the md5 of the concatenated md5s of R/*.R in name order. DESCRIPTION and NAMESPACE are not covered; the common check covers them. FREEZE.txt names commit 5ae7789, but nothing compares the commit.
- **Enforced.**
  - run.R in full mode stops unless the run.R md5, `package_r_md5` and the design match FREEZE.txt.
  - verdict.R requires FREEZE.txt and its own md5. Every row of cells.csv must carry the frozen design, `r_md5`, `script_md5` and the full base seed.
- **Seeds.** Full run 4160160 (pilot 9160160).
- **Do not run freeze.R** (PROTOCOL.md section 7, erratum 4).
- **Commands.**
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/SCO-016 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SCO-016/ --mode=full --cores=10 > C:/qtpR-sim/out-sim3/logs/SCO-016-run.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/SCO-016 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/SCO-016/ > C:/qtpR-sim/out-sim3/logs/SCO-016-verdict.log 2>&1
  ```
  Optional, not a gate: `crosscheck.R --out=C:/qtpR-sim/out-sim3/SCO-016/ --cells=3,2143,2998`.
- **Follow-up** (further blocks, protocol section 7). Add a block only if verdict.R exits 3 ("no verdict yet"). Use the same command with `--blocks=2`, in the same folder, then run verdict.R again (log `SCO-016-verdict-2.log`). If it exits 3 again, do the same with `--blocks=3` (log `SCO-016-verdict-3.log`). The cap is 3 blocks, and nothing else is read from the run in between.
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/SCO-016 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SCO-016/ --mode=full --cores=10 --blocks=2 > C:/qtpR-sim/out-sim3/logs/SCO-016-block2.log 2>&1
  ```
- **Exit status of verdict.R.** 0 verdict; 1 pilot output, no file or no FREEZE.txt; 2 run invalid; 3 no verdict yet.
- **Hours on 10 cores.** Block 1 takes 3.8 (3.2-4.2), or about 2.1 at pilot speed. Each further block takes 1.8-3.3; the worst case is about 10 over three blocks.
- **Readiness.** Its blocking item, the ratification of the amended rule, is settled by RULINGS.md S1 (rule 2) and S5 (rule 3).

## 6. SIM-028 (simulated review sheets complete and error-free)

| File | md5 |
|---|---|
| protocol.md | 8ebff93b7c935cb81f34851253a38cd8 |
| run.R | bb391e0473d87a91589d3a96d9a83f9b |
| verdict.R | 62f982c076446050f2f0ab9b55fcd2d3 |
| crosscheck.R | 7ce5f44434c4b31acf8f4f4b5100e60f |
| FREEZE.txt (record only) | 76f6f1f4b3d016757ab8b08d82353186 |
| NOTES.md (record only) | de71b97917f2a590e893bbda19e5ff85 |

- **Fingerprint.** 40bf29354f6e570879d7b34a1ee43fe0, from run.R's `code_fingerprint` of DESCRIPTION, NAMESPACE and R/*.R. It is recorded, not pinned. Check it in the manifest by hand.
- **Enforced.**
  - run.R writes into every cell signature and csv row the md5 of run.R and verdict.R, the fingerprint, the base seed and the R version. A resume or stage 2 stops on any mismatch.
  - verdict.R stops unless every row carries the md5 of the run.R and verdict.R beside it, the full seed and a single fingerprint.
  - run.R sources verdict.R from its own folder (design and rule).
- **Seeds.** Full run 20261211 (pilot 91120261). Stage 2 continues the cells' own streams.
- **Commands.**
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/SIM-028 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-028/ --mode=full --cores=10 > C:/qtpR-sim/out-sim3/logs/SIM-028-run.log 2>&1
  cd C:/qtpR-sim/work/2026-12-11/defaults/SIM-028 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" verdict.R --out=C:/qtpR-sim/out-sim3/SIM-028/ > C:/qtpR-sim/out-sim3/logs/SIM-028-verdict.log 2>&1
  ```
- **Follow-up** (stage 2). Run stage 2 only if verdict.R prints STAGE 2 REQUIRED (exit 2). It runs in the same folder, and the rule chooses the cells. Then run verdict.R again (log `SIM-028-verdict-2.log`).
  ```
  cd C:/qtpR-sim/work/2026-12-11/defaults/SIM-028 && "C:/Program Files/R/R-4.6.2/bin/Rscript.exe" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-028/ --mode=full --stage=2 --cores=10 > C:/qtpR-sim/out-sim3/logs/SIM-028-stage2.log 2>&1
  ```
- **Exit status of verdict.R.** 0 verdict; 1 NOT INTERPRETABLE or refusal; 2 stage 2 required; 3 CONTROL FAILED. Statuses 2 and 3 have the reverse meanings of SIM-012's.
- **Hours on 10 cores.** Stage 1 has 146,400 programs: 3.6 expected, 4.8 cautious (1.9-2.5 at pilot-freeze speed). Stage 2 takes 0-9.6, about 2.2 for an illustrative 20 cells.

---

## 7. Package source

- **Frozen copy.** `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`. Its `README.txt` states that it is a byte copy of the working tree at commit 5ae7789 (branch label-audit), taken on 2026-12-18. It has no `.git`.
- **Verified for the draft of 2026-12-18.**
  1. All 37 files under R/, DESCRIPTION, NAMESPACE and inst/extdata are byte-identical to the working tree at HEAD 5ae7789 (clean status).
  2. `git diff 89740c6 5ae7789` on those paths is empty.
  3. 30 of the 37 files equal the git blobs at both commits byte for byte, including every file of R/, DESCRIPTION, NAMESPACE and tpb.csv. The other 7 (`itt-membership.csv`, `itt-reviews.csv`, `itt-samples.csv`, `itt/validation.md`, `tpb-ib-membership.csv`, `tpb-ib-reviews.csv`, `tpb-ib-samples.csv`) have CRLF line endings and equal the blobs once carriage returns are removed. The identity with main at 89740c6 therefore holds in git's sense.
  4. "main" means `origin/main` at 89740c6.
  5. `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg-md5.txt` agrees with the table below.
- **Added for this record.**
  - No test script reads the seven CRLF files by name; the package reads them only in examples.
  - tpb.csv has 494 rows and 131 relation labels (counted).
  - The md5 values below were recomputed.

| File | md5 |
|---|---|
| DESCRIPTION | 956e15dd41fb416e2cd1e1fe9826dd84 |
| NAMESPACE | f3cc19568a355fa7dbbee0f275313cbe |
| inst/extdata/tpb.csv | 712943f1407979d6cf5dc97d5f955787 |
| R/accuracy.R | be0d9ebb2fd5c0b2a393ca3165b1be3b |
| R/check-print.R | 3724dffe2e88218940d3ea4cbee7f927 |
| R/check.R | 1789cae8cd67c9bd56203754c11f6476 |
| R/checkpoints.R | ab75b552270538379ebeb46d7b626e85 |
| R/convert.R | 754320e69b2f29146957821cd260c508 |
| R/decompose.R | da2bb377d12b87b24c92998a06f0fa43 |
| R/program.R | 05e421557080515a1dbd69ff24ef2b97 |
| R/progress.R | eebca6ce5f2112d6f05a782f61e66b98 |
| R/qtp.R | f6ba46f696550874a0245a06ebd4e733 |
| R/qtpR-package.R | f13495f2f6b0d69b2d91ec23eed565cd |
| R/review-methods.R | a35679bc231654148a97dca3c6bd1238 |
| R/reviews.R | 56156925710783a84764f1bd3bf6927a |
| R/samples.R | 0df721e18b09ed3d24fa59dceacd4011 |
| R/simulate-reviews.R | 9d0f858380f8eb5caf2c8a353e9e3d39 |
| R/tau-methods.R | 0180ee38ebeee1532bf5a39374b9c0c7 |
| R/versions.R | 3eada543400fd41050216106c5c64e75 |
| R/workflow.R | 45d3c5aadaaab406c99bdfdcfe721722 |

The six tests fingerprint the same code by different methods, so their values are not comparable with one another:

| Test | Fingerprint | Enforced by |
|---|---|---|
| SCO-016 | 87068dff677c124b48f2df42c2307fe0 | run.R and verdict.R (FREEZE.txt) |
| CHA-044 | pkg stamp a5c0bfccb4679c5994df2e8ec30d7f81, with tpb.csv 712943f1407979d6cf5dc97d5f955787 | run.R only |
| CHB-016 | 3d5437feb034eb179f6e151854a8afdc, with tpb.csv 712943f1407979d6cf5dc97d5f955787 | run.R and verdict.R |
| REV-056 | sha256:f072ffbe0eee72242905851b6a0b3acfaf8e1e6dc408f72939566f7cd1864c35 | record only |
| SIM-012 | e1aaef2710d7cae1fd12c9c11de36fae | run.R and verdict.R |
| SIM-028 | 40bf29354f6e570879d7b34a1ee43fe0 | record only |

CHB-016 and REV-056 normalize line endings, and CHA-044's stamp depends on CRLF output. The byte-level values would change on a `git archive` copy or a fresh checkout, so use only the frozen copy. Under rule 5, the TPB cells of CHB-016 and CHA-044 describe tpb.csv md5 712943f1407979d6cf5dc97d5f955787 only.

## 8. Run order

This is the critic's order, with SIM-028 last. All six are frozen together before the first run.

| # | Test | Hours (10 cores) | Follow-up only if |
|---|---|---|---|
| 1 | CHB-016 | 1.0-1.3 (allow 2-2.5) | none |
| 2 | CHA-044 | ~2.3 (1.5-2.7) | exit 3 caused by G3 consistency only: one reseed |
| 3 | REV-056 | ~1.9 (3.3 loaded), then crosscheck.R and verdict.R | outcome C, or a failed gate 4 |
| 4 | SIM-012 | ~2.0 (1.5-3.5) | exit 3: stage 2 |
| 5 | SCO-016 | ~3.8 (2.1 at pilot speed) | exit 3: next block, up to 3 |
| 6 | SIM-028 | 3.6 (4.8 cautious) | exit 2: stage 2 |

The first stages total about 15 h (12-21 h). With the expected follow-ups the total is about 17-20 h, and about 40 h if every test needed all its further stages. `run-all.sh` runs the six stage-1 runs and verdicts; it never runs a follow-up. Follow-ups are run by hand with the commands above, after reading the printed VERDICT line.

## 9. Monte Carlo doubt

See PROTOCOL.md, section 4 (what is compared and how), and section 5 (what the register records under rule 4).
