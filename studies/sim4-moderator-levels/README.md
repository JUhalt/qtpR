# sim4-moderator-levels

This folder pre-registers one simulation test: may moderator levels count as tests of an overall benchmark (entry 22-1 of `tools/data-open-decisions.md`, item 1 of `tools/data-design-22.md`)? `protocol.md` states the question, the design, the decision rule and its warrants. `FREEZE.md` holds the hashes, the exact commands and what may not change; `pins.txt` holds the md5 sums that the scripts check.

No full run has been made. The smoke tests (protocol section 13) printed only run times, shapes and structural assertions.

The decision rule is the first frozen draft (commit 368cbb1) as amended by seven rulings made before the full run (protocol section 18): M5 and the K2 and K3 checks are reported only; the deciding spreads are 0, .04 and "sheet" (.08 and .16 are printed as a sensitivity map); McEachan's overlap is 0 in every cell; L's measures are split into tier 1 (W and C rest on them) and screens (they can give C). The rulings make the default easier to keep than the first draft, so `verdict.R` prints the first draft's record (the "strict first draft") beside the record. They are for the maintainer to confirm. Two reviews of the rulings then corrected the protocol's account of what can be foreseen (section 8): a C through M6, and through M5s, is the likeliest record, because the stated skill SE under L is likely too small; only the coverage family's class cannot be foreseen. The rule was not changed for this (section 18, last part).

`spread-interval.R` computes, from the sheet's printed levels only, the pooled common level spread and its Q-profile interval that decide which uniform spreads decide (protocol section 5): `R spread-interval.R --repo=<package source>`.

Every file of this folder is stored byte for byte (`.gitattributes`), so the checksums in `pins.txt` and `FREEZE.md` can be compared with a checkout on any system.

## How to run, in order

`R` below is `"C:/Program Files/R/R-4.6.2/bin/Rscript.exe"`. Run every command from this folder, with `--repo` the package source at the frozen commit (FREEZE.md), and with the environment variables TMPDIR, TMP and TEMP set to `C:/qtpR-sim/tmp` (the scripts refuse to run if R's session folder lies under the Windows user profiles). The scripts load the package with `pkgload::load_all()` and install nothing. FREEZE.md section 5 gives the exact commands.

1. **Smoke test** (optional; it never decides): `R run.R --repo=<package source> --out=<new empty folder> --mode=smoke --cores=4`, then `R crosscheck.R --repo=<package source> --out=<same folder> --dry` and `R verdict.R --out=<same folder> --dry`. Smoke test 3 used `C:/qtpR-sim/out-sim4/smoke-amend/` and smoke test 4 (final) `C:/qtpR-sim/out-sim4/smoke-amend/final/`; a folder with units of an earlier `run.R` is refused. They print only times, shapes and assertions.
2. **Full run**: `R run.R --repo=<package source> --out=C:/qtpR-sim/out-sim4/full/ --mode=full --cores=12`. About 6.8 hours on 12 workers (5.6 to 9.1). It resumes: run the same command again after an interruption, and finished units are skipped. It is completed at full size whatever time it takes.
3. **Cross-check** (gate G5): `R crosscheck.R --repo=<package source> --out=C:/qtpR-sim/out-sim4/full/`. It writes `crosscheck.csv` and prints only whether Part A agrees.
4. **Verdict**: `R verdict.R --out=C:/qtpR-sim/out-sim4/full/`. It prints the record (W, C or U), the strict first draft's record and the other readings beside it, and writes `verdict.csv` and `verdict-paired.csv`.
5. **Only if `verdict.R` exits 3** (gate G4 failed, protocol section 10): it writes `g4-failed.txt`. Rerun those cells once with `--seedset=2 --cells=<ids>` (same command as step 2), then steps 3 and 4 with `--reseeded=<ids>`. There is no second reseed.

Exit status of `verdict.R`: 0 record printed (a failed control is printed beside it); 1 refusal (pins, identity, usage); 2 INVALID (a gate failed; no record); 3 gate G4 failed in cells that may still be reseeded once.

`R run.R --repo=<package source> --mode=pins` prints the lines of `pins.txt`; `--mode=constants` prints the sheet constants that the rule-5 rerun on the release sheet puts into `run.R` (protocol section 2).

Outputs and logs go to `C:/qtpR-sim/out-sim4/`, outside the repository.
