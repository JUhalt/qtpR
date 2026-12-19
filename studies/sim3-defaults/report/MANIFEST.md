# Manifest of the sim3-defaults runs (2026-12-18 and 2026-12-19)

This file lists every output file of the six full runs and every log, with its size, line count and md5, and the hashes that were checked before each run. All values in the tables of sections 1 and 2 were computed for this report on 2026-12-19 from the files on disk (bytes; lines = number of newline characters; md5 of the bytes). "binary" marks an R data file (`.rds`), for which a line count has no meaning.

## Where the outputs are

The run outputs stay outside the repository. They are on the machine that ran them, under `C:/qtpR-sim/out-sim3/` (the `--out` folder of every run; `FREEZE.md`, "Conventions"), with the logs under `C:/qtpR-sim/out-sim3/logs/`. They hold 10,167 files. This folder keeps only:

- `logs/`: copies of the driver record `run-all.out`, its summary `run-all-summary.txt`, `FREEZE-COMMIT.txt`, the six first verdict logs `<ID>-verdict.log`, `REV-056-crosscheck.log`, SIM-028's final verdict log `SIM-028-verdict-2.log` and the follow-up driver log `SIM-028-followup-driver.log`. Before copying, every log and driver record was searched for personal folder paths and e-mail addresses; none occurred, so no file was withheld. The run logs (`<ID>-run.log`, `SIM-028-stage2.log`) are not copied; their md5 and line counts are in section 2.
- `manifest/out-sim3-files.tsv`: one line per file of `C:/qtpR-sim/out-sim3/` (10,167 files, including the per-cell files in the subfolders `cells/`, `tables/` and `logs/`), with path relative to that folder, bytes, lines and md5.

The recompute scripts of the report sections read `C:/qtpR-sim/out-sim3/<ID>/` by that absolute path. That path is an output location, quoted as FREEZE.md quotes it; it is not in the repository.

## 1. Output files of each test

Top-level files of `C:/qtpR-sim/out-sim3/<ID>/`. The `cells.csv` md5s agree with the values each section reports (CHB-016 a5ab28f0..., CHA-044 8e58a1e2..., REV-056 6fe576cf..., SIM-012 fd86bb79..., SCO-016 e0212b5a..., SIM-028 b56edb07... and `cells-stage2.csv` a2833e25...), and CHB-016's `verdict.csv` md5 agrees with its verdict log, line 576.

#### CHB-016

| File | Bytes | Lines | md5 |
|---|---|---|---|
| `MODE.txt` | 6 | 1 | 9c9c4ecda8a459ac111b8d1144e9cec2 |
| `cells.csv` | 130,139 | 16 | a5ab28f0ff9a205881f3c44ae02e5f83 |
| `failures.csv` | 45 | 1 | e557ff577351958a6c2cede29d28bd8f |
| `manifest.txt` | 3,585 | 48 | 087f2c0990b029329f8cecf100e3ca4a |
| `run_log.txt` | 2,186 | 17 | 2ee70a202a581f418d59edf699620cb5 |
| `sessionInfo.txt` | 841 | 28 | 6dd5cb779cb1b40f24271274609ae4fb |
| `timing.csv` | 1,114 | 16 | 318f08742e876e8a2a06460984f06240 |
| `truth_tpb.csv` | 7,093 | 132 | 23ea9f6ac01f9739d8628cdacae24a93 |
| `verdict.csv` | 46,568 | 643 | 7785059592ecd8565df579131b464eae |

#### CHA-044

| File | Bytes | Lines | md5 |
|---|---|---|---|
| `cells.csv` | 2,658,405 | 3,045 | 8e58a1e29076584a4a68d617481308e5 |
| `manifest.txt` | 2,306 | 32 | 8da274fe70a8f6d7c921c1aefc4103d3 |
| `package_md5.txt` | 960 | 20 | a5c0bfccb4679c5994df2e8ec30d7f81 |
| `sessionInfo.txt` | 922 | 33 | 516b5b13b4f0fcbfbe9948db63fb05a3 |
| `tables_timing.csv` | 22,715 | 501 | 971de299fffa6c6d64a4c215957f47d3 |
| `timing.csv` | 185,952 | 3,045 | 49d06a83f2853f879cf8abd18400e0ef |

#### REV-056

| File | Bytes | Lines | md5 |
|---|---|---|---|
| `cells.csv` | 6,004,539 | 2,485 | 6fe576cfd6d933c5677bfa119886a3e9 |
| `crosscheck.txt` | 223 | 6 | 35168f8e056cce7440772926cb29159f |
| `design.csv` | 346,950 | 2,485 | 15a5686a2768124abe1e26be58c080b8 |
| `manifest.txt` | 2,562 | 32 | 0399332b55d60a6106445fe30bf11f6f |
| `run-state.rds` | 582 | binary | 93f54e7ff7b8f39f2ff62aefcfe815b2 |
| `sessionInfo.txt` | 842 | 28 | 25a33952c3ad4d4bc2e55430d3d8866c |
| `timing.csv` | 370,060 | 2,485 | 8daedb10be0e23185954168ef3f16d55 |

#### SIM-012

| File | Bytes | Lines | md5 |
|---|---|---|---|
| `cell-01.rds` | 5,216,833 | binary | 7390aaa1913bb3b1113f00c216e0f639 |
| `cell-02.rds` | 5,173,514 | binary | 6f19737c9943839d347245d42c283f82 |
| `cell-03.rds` | 5,225,801 | binary | 2ce43552010841bbb13745929ccbbc4c |
| `cell-04.rds` | 5,199,978 | binary | 0161b8ef50ab43a1cfcc0da56bcf5149 |
| `cell-05.rds` | 5,225,035 | binary | 7cc6321e83df4f3304b1f724f9e72cdb |
| `cell-06.rds` | 5,221,792 | binary | 08a9ce61bbdb6a9c3a5333ae1edb344b |
| `cell-07.rds` | 5,240,546 | binary | f943d0c5abd46680d8b3655c1654a075 |
| `cell-08.rds` | 5,208,887 | binary | cd17a7a8ef45386d446c641e10a9bb65 |
| `cell-09.rds` | 5,241,673 | binary | 7b190c5941e7b6350e53f5cf3eb3f6af |
| `cell-10.rds` | 5,235,030 | binary | adff709cb7d9d7141756c95f208d72a6 |
| `cell-11.rds` | 5,168,178 | binary | b781900dc65c0cba8cb62770ad5a516f |
| `cell-12.rds` | 5,190,199 | binary | 13552a819f9d2fad49ce75b233da3c0e |
| `cell-13.rds` | 5,192,005 | binary | a7037b671db3952ceaae4f70136ed09d |
| `cell-14.rds` | 5,226,498 | binary | f52f694014d26810e1a1edf96c0c93cd |
| `cells.csv` | 88,112 | 15 | fd86bb7936f7600046e0d10b2dc75aeb |
| `checks.txt` | 10,133 | 84 | 3ae83332107c26b71b1aed1a82ea66ef |
| `invocations.txt` | 193 | 1 | d859a5c8cdebd24ad4ca5fb30bfa6056 |
| `manifest.txt` | 7,047 | 59 | ba5851a31b043745ecb2d28ab82e0cd9 |
| `sessionInfo.txt` | 928 | 29 | 327730639e8dd43cd2c30bd535a1e638 |
| `timing.csv` | 1,887 | 15 | 3dfc400a7d6ed6f189fad18463794896 |

#### SCO-016

| File | Bytes | Lines | md5 |
|---|---|---|---|
| `cells.csv` | 7,910,425 | 3,841 | e0212b5aa1776b4a703348ec4331cd60 |
| `manifest.txt` | 2,101 | 24 | 24e9dba50628137d62a5cbc198be64d5 |
| `progress.log` | 71,111 | 960 | 6f72b8e56ad7c64fff043a74ab8f17fc |
| `run-state.rds` | 507 | binary | 3d44eed6b63561a2e89fc367e418efd0 |
| `sessionInfo.txt` | 783 | 24 | a47ee10be1c4dbf2affce079271fe403 |
| `timing.csv` | 488,230 | 3,841 | 0a4fda91362a4004399eb9574b7a2e37 |
| `warnings.csv` | 1,053 | 8 | e704ac6f3885878624c95eba6173a120 |

#### SIM-028

| File | Bytes | Lines | md5 |
|---|---|---|---|
| `cells-stage2.csv` | 50,550 | 27 | a2833e253416b0a92cc44c11e4e3ea37 |
| `cells.csv` | 293,912 | 169 | b56edb07192dd114fa50b89ade3a0de5 |
| `manifest.txt` | 2,758 | 35 | 6baa7e057bc048b0f33ba0fd36714890 |
| `progress.log` | 31,816 | 194 | 2df2e28101311698c0920f36492b7e56 |
| `run-state.rds` | 800 | binary | c850c5c9b07712729c4052acaadff6da |
| `sessionInfo-01.txt` | 981 | 35 | 59e5d2ab0454c729421f27376bfd7174 |
| `sessionInfo-02.txt` | 981 | 35 | 75302f47a922ae266b90e648cfa1c172 |
| `sessionInfo.txt` | 981 | 35 | 75302f47a922ae266b90e648cfa1c172 |
| `timing-stage2.csv` | 3,524 | 27 | 897cf810eb608cfaa6f01d7c304d1921 |
| `timing.csv` | 22,911 | 169 | bab428b59c8c9c9e88483b879f2db15f |
| `warnings-stage2.csv` | 3,398 | 26 | a6ae7ca9b08e62fe4b6ce4bf1a865611 |
| `warnings.csv` | 21,213 | 161 | 139e32203f23741276d5aa28645b7d0c |


#### Subfolders (per-cell files)

Each row gives the number of files, their total bytes, and a digest: the md5 of the lines "md5, two spaces, file name" of the folder's files in name order. Every file is listed one by one in `manifest/out-sim3-files.tsv`.

| Subfolder of `C:/qtpR-sim/out-sim3/` | Files | Bytes | Digest |
|---|---|---|---|
| `CHB-016/cells` | 15 | 9,765,984 | 99ffb845a2db99e51de3a68ddd159d8d |
| `CHA-044/cells` | 3,044 | 5,345,541 | c633b878d69357520e111e82035c2f92 |
| `CHA-044/tables/f8fb7041_a5c0bfcc` | 500 | 15,330,260 | 230cd597a19c306975265171d44a79cc |
| `REV-056/cells` | 2,484 | 6,465,389 | 96034cf95d5febf06169034f0fce1421 |
| `REV-056/logs` | 10 | 95,200 | 843373682ba1e0973a1bd38341cc4b91 |
| `SCO-016/cells` | 3,840 | 47,552,869 | a99af9680f0320dd65062bb412f2327b |
| `SIM-028/cells` | 194 | 70,677,013 | f275c621a9a76dd8a4b8ab178f89594c |

SIM-012 has no subfolder; its 14 `cell-*.rds` files are listed above.

## 2. Logs and driver records

All files of `C:/qtpR-sim/out-sim3/logs/`, and the two driver records in `C:/qtpR-sim/out-sim3/`. The copies in `logs/` of this folder are byte-identical (same md5).

| File | Bytes | Lines | md5 | Copied to `logs/` |
|---|---|---|---|---|
| `FREEZE-COMMIT.txt` | 317 | 2 | 5b14d872790a19a6002a1ffe59b25b56 | yes |
| `logs/CHA-044-run.log` | 266 | 4 | fcaa8b920a100059bb0fbe8cf31acb3d | no (run log; listed here only) |
| `logs/CHA-044-verdict.log` | 19,211 | 184 | 733a68bc542ef44a67d11671958793ea | yes |
| `logs/CHB-016-run.log` | 2,186 | 17 | 2ee70a202a581f418d59edf699620cb5 | no (run log; listed here only) |
| `logs/CHB-016-verdict.log` | 80,210 | 576 | 1d60e83c26d10730b4c216683f47ac9d | yes |
| `logs/REV-056-crosscheck.log` | 5,645 | 56 | 0b6067461b4b1af4620b7cd017eb54de | yes |
| `logs/REV-056-run.log` | 2,693 | 33 | 8a1d659f44d9a686d08056636af48688 | no (run log; listed here only) |
| `logs/REV-056-verdict.log` | 9,536 | 115 | 581bdb0ceab4565cc99c9d73c08631c0 | yes |
| `logs/SCO-016-run.log` | 1,295 | 11 | 4c889735fcc2383f9282be46521c9d84 | no (run log; listed here only) |
| `logs/SCO-016-verdict.log` | 35,894 | 433 | 8d08c3e05236208a58a6d1108eb1550e | yes |
| `logs/SIM-012-run.log` | 14,669 | 150 | e397eee76b9751082fe1d1e033e7dbf3 | no (run log; listed here only) |
| `logs/SIM-012-verdict.log` | 8,635 | 89 | a007ac88eded3a353d0066834cc325d7 | yes |
| `logs/SIM-028-followup-driver.log` | 237 | 5 | def6f5427db17cee2a6e0f80b72fbdb7 | yes |
| `logs/SIM-028-run.log` | 28,153 | 175 | 0cbc0368e4506eb10a236b0587fd5517 | no (run log; listed here only) |
| `logs/SIM-028-stage2.log` | 5,038 | 33 | 0266c4e49059c0a54caa2071f2228ad7 | no (run log; listed here only) |
| `logs/SIM-028-verdict-2.log` | 70,391 | 504 | c197d21387a3d327a3ceff79d9d3544d | yes |
| `logs/SIM-028-verdict.log` | 15,388 | 104 | a2c12bb8a2f2f455478ce04d20a9b258 | yes |
| `logs/run-all-summary.txt` | 514 | 8 | ed9888b75853eacd039c76519660fd64 | yes |
| `run-all.out` | 1,839 | 45 | 04d75b8282845feedd4094124336b7b0 | yes |

## 3. Hashes checked before each run, and the fingerprints the runs recorded

**What is checked** (PROTOCOL.md section 11; FREEZE.md, "Common check"). Before each full run, each follow-up and each verdict.R call: the md5 of the test's `protocol.md`, `run.R`, `verdict.R` and `crosscheck.R` in `C:/qtpR-sim/work/2026-12-11/defaults/<ID>/` (with SCO-016's `FREEZE.txt` and REV-056's `reversal-table.R`), and the md5 of `DESCRIPTION`, `NAMESPACE`, `R/*.R` and `inst/extdata/tpb.csv` of the frozen copy `C:/qtpR-sim/freeze/sim3-2026-12-18/pkg`, compared with FREEZE.md. The driver also requires that `R/` holds exactly the 17 listed files.

**Where each check is recorded.**

| Run | Check before the run | Check before verdict.R | Record |
|---|---|---|---|
| Stage 1 of all six tests (2026-12-18 19:54 to 2026-12-19 05:43) | `run-all.sh` (md5 fc9e47cd78b6c248e1aa23cdae52c1ce, the file of the freeze commit, `FREEZE-COMMIT.txt`) | `run-all.sh`, again after run.R and before crosscheck.R (REV-056) and verdict.R | `run-all.out`: the line "hashes match FREEZE.md (test files and package)" under each test. The second check writes a line only on a mismatch ("a frozen file changed during the run ... verdict.R is NOT run"); no such line occurs, and every verdict.R ran |
| SIM-028 stage 2 (2026-12-19 05:52 to 07:33) | `scripts/followups/sim028-stage2.sh`, with the hash lists and check functions of `run-all.sh` (`scripts/followups/hashlib.sh`) | the same wrapper | `SIM-028-followup-driver.log`, line 2 "hashes match FREEZE.md (test files and package)" and line 4 "hashes match FREEZE.md before the verdict" |

The freeze commit is 0c991dc0fdb2dcc715eef5dcb2d5cb52f9218466 (branch sim3-freeze, committed 2026-12-18T19:53:48-05:00, pushed before the first full run; `FREEZE-COMMIT.txt`).

**Frozen test files** (FREEZE.md, sections 1-6; checked by the driver and the wrapper unless marked).

| Test | protocol.md | run.R | verdict.R | crosscheck.R | Other |
|---|---|---|---|---|---|
| CHB-016 | 580d5d7a5147a8fc73fd9bc3e832fcac | 36f78def8763f81385b7d5f18bbbc2b8 | 974a5bbfeb676e8b3a727b8f0130558f | 01e0f1ab46551b0f9523a7d50076e9a0 | NOTES.md 8f4a7167a8950f760728a1556669f59b (record only; not checked by the driver) |
| CHA-044 | a81657d602579eef51ef5ece5e19bd9d | f8fb704194160d4891e28ef806397e58 | 9e4edacc9c8df9996f43f9b9917589ab | checks/crosscheck.R 84c29af49c95f6d91e03d3682f1e6587 | NOTES.md b9b53910971c33150ea60c49c26c9fb2 (record only) |
| REV-056 | 9c2ba000c5528e43a1d210e7def80071 | 07489930e8d731d0bd37a6235610fd45 | dc6af9690f761fa4b7f51c5a9febf7a7 | f3aac61393193b28cf95a1862412e605 | reversal-table.R e4ef0275c6cbacf349ee6a013e230d5a; FREEZE-sha256.txt 1cec803589467d5cbe5217a91f3c4445 and NOTES.md 357551f2702cab596d88a65262b2a00a (record only) |
| SIM-012 | dfc5710b02fc2d93abca0eddef3f0373 | ba5e981c039ee762a279d3fde419fd61 | fbbe0a7ccc852dc568c66346ee5fe2e9 | a65889614766584b74319442274b078e | NOTES.md 86ea4423aefa3037f2fa9ee73d21c25c (record only) |
| SCO-016 | 275e5ed2a5cb2d24fe2649954e6fff55 | b8e77f78fba21363d135cd8fdb5aea7e | 68fb7ea55a3103d63e9a70f03680715b | aa93b2604a078566630a341145637a63 | FREEZE.txt 0e687d9c0e1bb7c4ed55ab1e3022cdfe; freeze.R 569e7004b3671ca8a038c6a2dd5b869a and NOTES.md c0cefd549eecaac75569d2863acc633a (record only) |
| SIM-028 | 8ebff93b7c935cb81f34851253a38cd8 | bb391e0473d87a91589d3a96d9a83f9b | 62f982c076446050f2f0ab9b55fcd2d3 | 7ce5f44434c4b31acf8f4f4b5100e60f | FREEZE.txt 76f6f1f4b3d016757ab8b08d82353186 and NOTES.md de71b97917f2a590e893bbda19e5ff85 (record only) |

The "record only" files are not in the driver's lists. Each report section states that it recomputed them and found them equal to FREEZE.md.

**Package files of the frozen copy** (FREEZE.md, section 7; checked by the driver and the wrapper).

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

**Package fingerprints.** Each test fingerprints the code by its own method, so the values are not comparable with one another (FREEZE.md, section 7). The value each run recorded was compared with FREEZE.md, section 7; all agree.

| Test | Fingerprint pinned or recorded (FREEZE.md section 7) | Enforced by | Recorded by the run in | Compared in |
|---|---|---|---|---|
| CHB-016 | code_hash 3d5437feb034eb179f6e151854a8afdc; tpb.csv 712943f1407979d6cf5dc97d5f955787 | run.R and verdict.R | `manifest.txt`; verdict log | sections/CHB-016.md, section 2 |
| CHA-044 | stamp `run:f8fb704194160d4891e28ef806397e58 pkg:a5c0bfccb4679c5994df2e8ec30d7f81` (pkg part = md5 of `package_md5.txt`, which the run wrote; md5 in section 1 above); tpb.csv 712943f1407979d6cf5dc97d5f955787 | run.R only (verdict.R reports, does not refuse) | `manifest.txt`; every row of `cells.csv`; verdict log | sections/CHA-044.md, section 2 (by hand, as PROTOCOL.md section 11 requires) |
| REV-056 | sha256:f072ffbe0eee72242905851b6a0b3acfaf8e1e6dc408f72939566f7cd1864c35 | record only | `manifest.txt`; every row of `cells.csv` | sections/REV-056.md, section 2 (by hand) |
| SIM-012 | e1aaef2710d7cae1fd12c9c11de36fae, version 0.0.1.9006 | run.R and verdict.R | run log line 2; `manifest.txt`; every row of `cells.csv` | sections/SIM-012.md, section 2 |
| SCO-016 | package_r_md5 87068dff677c124b48f2df42c2307fe0 | run.R and verdict.R (FREEZE.txt) | `manifest.txt`; every row of `cells.csv` | sections/SCO-016.md, section 2 (also recomputed from the 17 file md5s) |
| SIM-028 | 40bf29354f6e570879d7b34a1ee43fe0 | record only | `manifest.txt` (both stages); every row of `cells.csv` and `cells-stage2.csv` | sections/SIM-028.md, section 2 (by hand; RULINGS.md T4) |

All six runs record R 4.6.2 (2026-10-29 ucrt) in `sessionInfo.txt` and the git commit of the frozen copy as unknown or unavailable, as expected for a copy without `.git` (PROTOCOL.md section 9).

## 4. Files of this folder

Every file of this folder except this manifest and `REPORT.md`, with its md5 as it stands here. `sections/EDITS.md` and `manifest/out-sim3-files.tsv` were written for this report. `check/REPORT-before-check.md` is the copy of `REPORT.md` as it stood before the adversarial check. The others are copies: byte-identical, except the six sections (edits listed in `sections/EDITS.md`) and the two follow-up scripts (a header comment), as the paragraph after the table says.

| File | Bytes | md5 |
|---|---|---|
| `check/REPORT-before-check.md` | 43,510 | 97187312e9b64cf939f3ec5a8a0aea0a |
| `logs/CHA-044-verdict.log` | 19,211 | 733a68bc542ef44a67d11671958793ea |
| `logs/CHB-016-verdict.log` | 80,210 | 1d60e83c26d10730b4c216683f47ac9d |
| `logs/FREEZE-COMMIT.txt` | 317 | 5b14d872790a19a6002a1ffe59b25b56 |
| `logs/REV-056-crosscheck.log` | 5,645 | 0b6067461b4b1af4620b7cd017eb54de |
| `logs/REV-056-verdict.log` | 9,536 | 581bdb0ceab4565cc99c9d73c08631c0 |
| `logs/SCO-016-verdict.log` | 35,894 | 8d08c3e05236208a58a6d1108eb1550e |
| `logs/SIM-012-verdict.log` | 8,635 | a007ac88eded3a353d0066834cc325d7 |
| `logs/SIM-028-followup-driver.log` | 237 | def6f5427db17cee2a6e0f80b72fbdb7 |
| `logs/SIM-028-verdict-2.log` | 70,391 | c197d21387a3d327a3ceff79d9d3544d |
| `logs/SIM-028-verdict.log` | 15,388 | a2c12bb8a2f2f455478ce04d20a9b258 |
| `logs/run-all-summary.txt` | 514 | ed9888b75853eacd039c76519660fd64 |
| `logs/run-all.out` | 1,839 | 04d75b8282845feedd4094124336b7b0 |
| `manifest/out-sim3-files.tsv` | 773,683 | f119d64db7701069ae243bfcc58d851a |
| `scripts/CHA-044/check/check-recompute.R` | 3,337 | a006dce45eedd527151d3e6625e235ef |
| `scripts/CHA-044/check/check-recompute.out` | 2,995 | 3a546c5ded4bbdae22e1093e5c5374f7 |
| `scripts/CHA-044/check/tabsecs.R` | 96 | f00a0517967a70d4d389aa7479f34c36 |
| `scripts/CHA-044/recompute.R` | 4,159 | a0c29333794a55162056603765678c1d |
| `scripts/CHA-044/recompute.out` | 3,343 | b775e59862d643a3e939e4a774b5b98f |
| `scripts/CHB-016/check/check-output.txt` | 2,908 | c4638b19e16cd8304271a3146c2a6eea |
| `scripts/CHB-016/check/check.R` | 1,783 | 1af7a66412d4f43386bd95ee6f0342fd |
| `scripts/CHB-016/recompute-output.txt` | 6,314 | 374a958d9acb49a80d5a0617832cfcc8 |
| `scripts/CHB-016/recompute.R` | 5,741 | 1f9b6d67995ed122c5165201a9f6128e |
| `scripts/REV-056/check/check-output.txt` | 4,028 | ad94e5002cf9278b6e9ceb81adff82d4 |
| `scripts/REV-056/check/check.R` | 6,564 | 4b4560f3c85786ed4484995aa1fa3402 |
| `scripts/REV-056/recompute-output.txt` | 6,556 | 4bd4cdf5677b9259804c31f53b9e7b49 |
| `scripts/REV-056/recompute.R` | 9,555 | 6f8106b23f89c52d3746f5a08a7497d0 |
| `scripts/REV-056/resolved-after-check.md` | 1,018 | ef2ef8ad59e1e1cf50b4dd6947f8acc6 |
| `scripts/SCO-016/check/check-output.txt` | 2,078 | 652bd4f05260852f899d0077c42aca6d |
| `scripts/SCO-016/check/check.R` | 2,051 | 46b61acf1800b3747082f46c51978ade |
| `scripts/SCO-016/recompute-output.txt` | 3,511 | b96706744634c667af868abd2ef80fa2 |
| `scripts/SCO-016/recompute.R` | 4,041 | 65c83973e53c863135e7993f6201d443 |
| `scripts/SCO-016/rounding-check-output.txt` | 113 | 14d3eb4a4db29e55e4f0df1911bb1702 |
| `scripts/SCO-016/rounding-check.R` | 256 | 0f306c9545bdb275fb8e28a611db546e |
| `scripts/SIM-012/check/recheck.R` | 3,156 | b2904a0cf82e84573328ed373e307f67 |
| `scripts/SIM-012/check/recheck.out` | 4,409 | 260574263ebfb0ecc970dac298760680 |
| `scripts/SIM-012/recompute.R` | 4,909 | 4f9a6f6bc2ae64625864483b43f04370 |
| `scripts/SIM-012/recompute.out` | 6,161 | 3d4a302c20b8f8170a0beaaff242fed2 |
| `scripts/SIM-028/check/check-output.txt` | 3,100 | 2301d32d7888365354f323677e63327e |
| `scripts/SIM-028/check/check.R` | 1,964 | 0042995d5c78aad6b2d34c7a8a6664e2 |
| `scripts/SIM-028/recompute-output.txt` | 19,226 | cd0a8219b614a20a4731e58dca5f0e60 |
| `scripts/SIM-028/recompute.R` | 7,934 | ea2ba5b7ed1306138d75e06b233aedfe |
| `scripts/followups/hashlib.sh` | 4,372 | 017564b83e3cb5b498e6aaba04bc64fa |
| `scripts/followups/sim028-stage2.sh` | 2,133 | 88a660c6ccf84c5511983d5f312ada5d |
| `sections/CHA-044.md` | 22,912 | 2336415c5d7618306347249af6ee2536 |
| `sections/CHB-016.md` | 28,436 | 59effedc90764b16ed148507400f527c |
| `sections/EDITS.md` | 5,207 | fb0886afa7f85eca83022973c3a0aad9 |
| `sections/REV-056.md` | 28,017 | e96bad0d96f4b4897f7cc2af8d6a5413 |
| `sections/SCO-016.md` | 24,039 | 68b7c008111d58bae3f78cb43bfd536e |
| `sections/SIM-012.md` | 25,434 | 8bcd693c94d48f7a89fefc633a3c5df1 |
| `sections/SIM-028.md` | 26,232 | c678633da8a0d11978f0873cefe966f1 |

The files in `logs/` are byte-identical to their originals in `C:/qtpR-sim/out-sim3/` (section 2). The files in `scripts/<ID>/` are byte-identical to the files the section writers and checkers left (the copies made before the check, `check/section-before-check.md`, are not included); `scripts/REV-056/resolved-after-check.md` settles one point the checker raised. The two files in `scripts/followups/` carry a comment block at the top that names the original md5 (sim028-stage2.sh fa2266e87a06f5a2ed11d224420c56a8; hashlib.sh 18fe18b2d30b5ada264b7e8ef30d1230); nothing else in them was changed. `sections/` holds the six sections with the edits listed in `sections/EDITS.md`. `manifest/out-sim3-files.tsv` was written for this report.
