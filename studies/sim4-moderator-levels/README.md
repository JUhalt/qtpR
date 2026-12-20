# sim4-moderator-levels

This folder pre-registers one simulation test: may moderator levels count as tests of an overall benchmark (entry 22-1 of `tools/data-open-decisions.md`, item 1 of `tools/data-design-22.md`)? `protocol.md` states the question, the design, the decision rule and its warrants. `FREEZE.md` holds the hashes, the exact commands and what may not change; `pins.txt` holds the md5 sums that the scripts check.

No full run has been made. The smoke tests (protocol section 13) printed only run times, shapes and structural assertions.

Every file of this folder is stored byte for byte (`.gitattributes`), so the checksums in `pins.txt` and `FREEZE.md` can be compared with a checkout on any system.

## How to run, in order

`R` below is `"C:/Program Files/R/R-4.6.2/bin/Rscript.exe"`. Run every command from this folder, with `--repo` the package source at the frozen commit (FREEZE.md), and with the environment variables TMPDIR, TMP and TEMP set to `C:/qtpR-sim/tmp` (the scripts refuse to run if R's session folder lies under the Windows user profiles). The scripts load the package with `pkgload::load_all()` and install nothing. FREEZE.md section 5 gives the exact commands.

1. **Smoke test** (optional; it never decides): `R run.R --repo=<package source> --out=C:/qtpR-sim/out-sim4/smoke/ --mode=smoke --cores=4`, then `R crosscheck.R --repo=<package source> --out=C:/qtpR-sim/out-sim4/smoke/ --dry` and `R verdict.R --out=C:/qtpR-sim/out-sim4/smoke/ --dry`. They print only times, shapes and assertions.
2. **Full run**: `R run.R --repo=<package source> --out=C:/qtpR-sim/out-sim4/full/ --mode=full --cores=12`. About 6.8 hours on 12 workers (5.6 to 9.1). It resumes: run the same command again after an interruption, and finished units are skipped. It is completed at full size whatever time it takes.
3. **Cross-check** (gate G5): `R crosscheck.R --repo=<package source> --out=C:/qtpR-sim/out-sim4/full/`. It writes `crosscheck.csv` and prints only whether Part A agrees.
4. **Verdict**: `R verdict.R --out=C:/qtpR-sim/out-sim4/full/`. It prints the record (W, C or U) and writes `verdict.csv` and `verdict-paired.csv`.
5. **Only if `verdict.R` exits 3** (gate G4 failed, protocol section 10): it writes `g4-failed.txt`. Rerun those cells once with `--seedset=2 --cells=<ids>` (same command as step 2), then steps 3 and 4 with `--reseeded=<ids>`. There is no second reseed.

Exit status of `verdict.R`: 0 record printed (a failed control is printed beside it); 1 refusal (pins, identity, usage); 2 INVALID (a gate failed; no record); 3 gate G4 failed in cells that may still be reseeded once.

`R run.R --repo=<package source> --mode=pins` prints the lines of `pins.txt`; `--mode=constants` prints the sheet constants that the rule-5 rerun on the release sheet puts into `run.R` (protocol section 2).

Outputs and logs go to `C:/qtpR-sim/out-sim4/`, outside the repository.
