# Validation simulation (Studies 2a, 2b, 2c)

This folder runs the extension of `studies/sim1-trajectory-labels` defined in
[PROTOCOL-AMENDMENT.md](PROTOCOL-AMENDMENT.md) (dated 2026-12-05):

- **Study 2a.** Can per-test HQ "decline" (V12's "maturation") at constant accuracy, through founder self-scores, imprecise or inflated founders, scope expansion into smaller effects, falling checkpoint precision, sample reuse or publication volume? Which holdout removes it?
- **Study 2b.** Which rules recover four generatively defined classes (progressive, maturing, stagnant, degenerative)? Ten scenarios × 96 factor cells, plus four held-out scenarios that only the confirmatory run generates.
- **Study 2c.** Type I error and power of revision tests under sample overlap, by clustering choice.

Every score comes from qtpR, so the run also checks the software (amendment, section 8).

## Status

- **Confirmatory results (2026-12-05): [RESULTS.md](RESULTS.md).** The run of the frozen build is in `results/full/` (tables, figures, run log and provenance). The pre-specified extraction is `results/first-report.R`, and one corrected table is in [deviations/](deviations/). The reviews arm (all decision rules pass) is in `results/reviews/` and RESULTS.md.
- **Tested on 2026-12-05.** A clean copy of this folder was tested from a path with spaces against a pinned build of commit 83e05d3 (qtpR 0.0.1.9005; its installed code was verified to equal that commit's `R/` sources). The check configuration, then the smoke configuration, then `report.R` were run with the commands below, and all of them ran clean. Measured times are in "Run time".
- **The confirmatory run uses the frozen build:** the commit tagged `sim2-validation-2026-12-05`, which contains the checkpoint-mode functions (`qtp_reviews()`, `qtp_progress()`) and the study-level mode. `run-sim.ps1` clones and installs that tag ("Pin the build" describes the same steps by hand), and its `dev` stage repeats the check and smoke configurations with it before the full run.
- **The reviews arm (`rv2b`, `rv2c`) is a supplementary analysis, run after the core run.** It validates qtpR's checkpoint mode (`qtp_reviews()`, `qtp_progress()`) on the simulated programs. It was made to work after the amendment was written, and before both were frozen, so its plan, sizes and decision rules are in [SUPPLEMENT-REVIEWS-ARM.md](SUPPLEMENT-REVIEWS-ARM.md), not in the amendment. Its tag (`sim2-reviews-2026-12-05`) names the same frozen commit as the core tag, and it runs into its own output folders. The core run keeps `--reviews no`. See "The reviews arm" below.
- **Exploratory figures (post hoc, not preregistered).** [`exploratory/`](exploratory/README.md) summarizes the evaluation programs of the frozen full run over the six periods, by scenario and by true type, for the 10 main and the 4 held-out scenarios. It covers the legacy cumulative TQ, the CRPS and CRPS skill of the core commitments, and the true RMS bias of the core and of the novel relations. It reads only the cell files, changes no table of `report.R`, and tests nothing. The figures were made after the confirmatory results were seen; agreement with the designed types in simulation is not evidence that the scores classify real research programs.

## Quick start (Windows, one script)

`run-sim.ps1` does everything below in two commands (four with the supplementary reviews arm), from PowerShell in this folder:

```
.\run-sim.ps1 -Stage dev              # pinned build, tests and smoke run: about 10 minutes
.\run-sim.ps1 -Stage full -Frozen     # after the amendment is frozen: about 5 hours on 10 cores
.\run-sim.ps1 -Stage reviews-dev      # supplementary reviews arm, after the core run: tests, check, smoke
.\run-sim.ps1 -Stage reviews -Frozen  # supplementary reviews arm, full sizes (SUPPLEMENT-REVIEWS-ARM.md)
```

It clones tag `sim2-validation-2026-12-05` into `C:\qtpR-sim\src` and installs it into `C:\qtpR-sim\lib`. Output goes to `C:\qtpR-sim\out`. When the run finishes, the script zips the report tables, figures and log into `C:\qtpR-sim\sim2-validation-<stage>-results.zip`. An interrupted run resumes when the same command is repeated. Options: `-Base` (another local folder), `-Workers N`, `-RBin` (R's bin folder).

## Requirements

- R ≥ 4.1 with its base packages (`parallel`, `stats`, `tools`, `utils`). No compiler, and no package besides qtpR.
- A qtpR build installed from a committed checkout (see "Pin the build").
- For the full run:
  - about 2 GB of free disk in a **local, non-synced** folder;
  - about 2–3 GB of RAM for `report.R` (an estimate: `report.R` keeps only compact per-program data; not measured at full size);
  - about 4.5 hours on 10 workers, as projected on this laptop (budget: 6 hours; see "Run time").

### Why R and not MATLAB

You offered to run MATLAB. It is not used, for two reasons:

1. **It cannot run here.** MATLAB's batch mode fails on this machine with licence error 5201, so no MATLAB code could have been tested.
2. **It would validate the wrong code.** The extension exists to check qtpR's R implementation, the code readers will use. A MATLAB version would test MATLAB code, and it would have to re-implement `qtp()`'s founder, holdout, τ and reference logic by hand.

An independent MATLAB re-implementation of the generator could later serve as a cross-language check, like the existing Python-versus-R pilot comparison. Each step below is one `Rscript` command.

## Files

| File | Contents |
|---|---|
| `PROTOCOL-AMENDMENT.md` | Aims, design, rules, outcomes, disclosure of development runs, freeze procedure |
| `run.R` | Driver: provenance and pinning checks, tests (check config), pre-dispatch engine check, one load-balanced `parLapplyLB` over cells; each worker saves its own cell file |
| `report.R` | Validates every cell file, tunes the accuracy-core thresholds on calibration programs, writes `tables/*.csv` and `figures/*.png` |
| `run-all.R` | One-command runner: `--stage dev` (check → report → smoke → report) or `--stage full` |
| `config/check.R`, `config/smoke.R`, `config/full.R` | Sizes, cells and seed offsets |
| `R/design.R` | Grids, seed bases, per-cell L'Ecuyer streams |
| `R/generators.R` | Program generator (2a, 2b, held-out) and revision generator (2c) |
| `R/engine-fast.R` | Fast path: `qtp()` re-expressed with vectorized preparation and qtpR's scoring primitives |
| `R/metrics.R` | Features through `qtp()` (package path) or the fast path |
| `R/rules.R` | Legacy, V12, comparator, metadata-only, accuracy-core rules; realized latent classes; confusion metrics |
| `R/reviews.R` | Supplementary reviews arm: review sheets of a program, `qtp_reviews()` and `qtp_progress()`, and the invariants checked on every program |
| `SUPPLEMENT-REVIEWS-ARM.md` | Plan, sizes, outcomes and decision rules of the supplementary reviews arm (written after the amendment, and frozen with it) |
| `R/cell.R` | `run_cell()`: one cell on a worker, atomic save, warning counts |
| `R/provenance.R` | Commit SHA, source md5, installed-code fingerprint, non-synced output folder |
| `R/report-lib.R` | Summaries, tuning, bootstrap MCSEs, per-study extraction |
| `exploratory/` | Post hoc summaries and figures, not part of the preregistered analysis (see its README) |
| `tests/check-extension.R` | Standalone checks (closed forms, analytic expectations, engines, generator specification, seeds, rules) |

## Pin the build

The run records, and `report.R` checks, three things in every cell file:

- the commit SHA of the qtpR checkout;
- an md5 of its `R/*.R` sources;
- a fingerprint of the installed qtpR code.

`run.R` also checks that the installed code is identical, object by object, to the `R/` sources of `--pkg-src`. For `--config full` it stops unless that checkout is a clean commit (override: `--allow-unpinned`, recorded).

1. Commit the qtpR state to be used, tag it, and push it.
2. Clone the tag into a local, non-synced folder. Install it into its own library:

   ```
   git clone --branch <TAG> <REPO-URL or local path> "<SRC>"
   mkdir "<LIB>"
   R CMD INSTALL --library="<LIB>" "<SRC>"
   ```

   - `<SRC>`, for example `C:\Users\<you>\AppData\Local\qtpR-pinned\src`.
   - `<LIB>`, for example `C:\Users\<you>\AppData\Local\qtpR-pinned\lib`.
   - On Windows, if `R` is not on PATH, use `"C:\Program Files\R\R-4.6.2\bin\R.exe" CMD INSTALL ...`.
   - qtpR needs no compiler.
3. Run the commands below from `<SRC>/studies/sim2-validation`. The extension code is then part of the same commit.

## Run

On Windows, use the full path to Rscript if it is not on PATH, for example `"C:\Program Files\R\R-4.6.2\bin\Rscript.exe"`. Replace `<LIB>`, `<SRC>` and `<OUT>` with your folders:

- `<OUT>` must be local and not synced by OneDrive, Dropbox or a similar service.
- If you leave out `--out`, the default is `%LOCALAPPDATA%\qtpR-sim2-validation\<config>` (Windows) or the R user data folder.

```
cd "<SRC>/studies/sim2-validation"

Rscript --vanilla run.R --config check --lib "<LIB>" --pkg-src "<SRC>" --out "<OUT>/check"
Rscript --vanilla report.R --out "<OUT>/check"
Rscript --vanilla run.R --config smoke --lib "<LIB>" --pkg-src "<SRC>" --out "<OUT>/smoke"
Rscript --vanilla report.R --out "<OUT>/smoke"
```

Before the full run:

1. Look at the smoke output: `tables/validation.csv`, `tables/warnings.csv` and `tables/timing-projection.csv`.
2. Freeze the amendment (next section).

Then run:

```
Rscript --vanilla run.R --config full --lib "<LIB>" --pkg-src "<SRC>" --out "<OUT>/full"
Rscript --vanilla report.R --out "<OUT>/full"
```

The same in one command each: `Rscript --vanilla run-all.R --stage dev --lib "<LIB>" --pkg-src "<SRC>" --out-root "<OUT>"`, and later `--stage full`.

Options of `run.R`:

| Option | Effect |
|---|---|
| `--workers N` | Number of workers. Default: physical cores − 1 (9 on a 10-core laptop; the test below used this default). |
| `--study 2a,2c` | Run some studies only. Each study is resumable; the full run can be split as 2a, 2c, 2b, 2bh. |
| `--cells 1:20` | Run some cells only (rerun one cell with `--cells 17`) |
| `--reviews yes` | Run the supplementary reviews arm. It must be named in `--study` (`--study rv2b,rv2c --reviews yes`), and it is never added to `--study all`. The default, `no`, never runs it, so the core run cannot pick it up by accident. |
| `--allow-unpinned` | Full run with a build that does not match a clean commit. The override is recorded, and the run is then not confirmatory. |
| `--allow-synced-out` | Accept an `--out` inside OneDrive, Dropbox or a similar folder (not recommended) |

**The reviews arm (supplementary; [SUPPLEMENT-REVIEWS-ARM.md](SUPPLEMENT-REVIEWS-ARM.md)).**

- **What it does.**
  - It rescores the first 10 programs of every 2b cell (`rv2b`) and 100 replicates of every 2c cell (`rv2c`) with `qtp_reviews()` and `qtp_progress()`.
  - It checks invariants on every program: agreement with the `qtp()` fallback, a brute-force reference, theory rows and statuses.
  - It tabulates the rejection rates of `qtp_progress()`'s tests under stable and changing effects.
- **Where it is not.** It is not part of the core run or of its 4.5 h projection.
- **How to run it.** After the core run, from the reviews tag, into a separate output root. `run.R` refuses to mix builds or extension code in one `--out`.

```
.\run-sim.ps1 -Stage reviews-dev        # tests, check and smoke of rv2b, rv2c (C:\qtpR-sim\out-reviews\check, \smoke)
.\run-sim.ps1 -Stage reviews -Frozen    # full sizes (C:\qtpR-sim\out-reviews\full)
```

or by hand: `Rscript --vanilla run-all.R --stage dev|full --study rv2b,rv2c --reviews yes --lib "<LIB>" --pkg-src "<SRC>" --out-root "<OUT-REVIEWS>"`.

- **Run time, measured 2026-12-05.**
  - The whole `reviews-dev` stage took 12–20 minutes on 10 workers (tests, check, smoke and both reports).
  - The full run is projected at 1.5–2.3 h for `rv2b` plus 0.2 h for `rv2c` on 10 workers.
- **What `report.R` writes.**
  - `rv2b-agreement.csv`, `rv2b-rejection.csv`, `rv2b-rejection-null-by-factor.csv`, `rv2c-agreement.csv`, `rv2c-rejection.csv` and `rv2c-rejection-by-cell.csv`.
  - It refuses to tabulate an arm if an invariant fails or `qtp_progress()` raised an error in any of its programs, and a failure in either arm stops the report (exit status 1).
  - `rv2b-rejection-null-by-factor.csv` gives the null rates per factor level for every comparison of R1 and R3 (column `comparison`).

Resuming:

- Repeating a command skips the cell files that already exist, so an interrupted run continues where it stopped.
- An `--out` folder holds one configuration and one build. `run.R` refuses to mix them, through `run-manifest.rds`.
- Progress is appended to `<OUT>/<config>/progress.log` (one line per finished cell).
- `run.R` exits with status 1 if any cell failed. It lists the failed cells; the same command then reruns only those.

## Freeze (before `--config full`)

The amendment becomes binding only when it is frozen before the confirmatory run:

1. Commit this folder.
2. Tag the commit, e.g. `sim2-validation-amendment-2026-12-05`.
3. Push both to GitHub, or deposit `PROTOCOL-AMENDMENT.md` with an OSF timestamp.

The full run must use that commit, or a later one that changes nothing in this folder and nothing in qtpR's `R/`. `report.R` writes the commit and fingerprints into `tables/provenance-and-session.txt`.

## Outputs

`<OUT>/<config>/`:

- `2a/`, `2b/`, `2bh/`, `2c/`, `rv2b/`, `rv2c/`: one `cell_NNNN.rds` per cell. Each holds the cell definition, seeds, configuration, seed offset, provenance, features, timing and warning counts.
- `tables/`, `figures/`: written by `report.R`.
- `run-manifest.rds` and `.txt`, `run-log-*.csv`, `progress.log`, `sessionInfo.txt`.

`report.R` refuses to tabulate (exit status 1, reasons in `report-problems.txt`) when any of the following holds:

- a cell is missing;
- cell files differ in configuration, seed offset, seeds, commit, source md5, code fingerprint or extension code;
- the fast path differs from `qtp()` by more than 1e-9 in any cell, or their missing-value patterns differ.

For check and smoke runs, `report.R` writes every table but prints no rule results. Only `validation.csv`, `warnings.csv` and `timing-projection.csv` are meant to be read before the confirmatory run (amendment, section 11).

**Send back after the full run:**

- `<OUT>/full/tables/` and `<OUT>/full/figures/`;
- the console output of `run.R` and `report.R`;
- `<OUT>/full/run-log-*.csv`.

Keep the cell files (about 2 GB) for archiving (OSF). Send one or two of them only if a table looks wrong.

## Run time

### Test of 2026-12-05

The commands above were run verbatim, with no `--workers`, so the default of 9 workers applied.

**Machine.** The development laptop: Intel i5-1334U, 10 cores / 12 threads, Windows 11, R 4.6.2. Other jobs were running.

**Setup.**
- This folder was copied clean into `<SRC>/studies/sim2-validation`.
- `<SRC>` is a clone of commit 83e05d3 in a scratch folder whose path contains spaces (`...\qtpR pinned`).
- `<LIB>` holds the 83e05d3 build. Its installed code equals the clone's `R/`, object by object (59 objects).
- Repository folder and script names in this section are given as they are after the renaming of 2026-12-05. The test ran at commit 83e05d3, under the folder's earlier name. Its logs record that commit as 4ad8502: the repository history was reworded on 2026-12-05 without changing any package code (`R/` is identical in every commit), and that changed every commit ID.

**Results.** Every step exited with status 0.

| Step | Wall time | Result |
|---|---|---|
| `run.R --config check` | 1 min 7 s | 19/19 tests passed (about 50 s); pre-dispatch check max \|package − fast\| = 0; 24/24 cells; max \|package − fast\| = 0 over 54 package-path programs |
| `report.R` on check | 13 s | validation passed |
| `run.R --config smoke` | 6 min 24 s | 1,158/1,158 cells, 5,538 programs; max \|package − fast\| = 0 over 2,208 package-path programs; 5,896 warnings, all in expected categories |
| `report.R` on smoke | 1 min 1 s | validation passed |

**Full run, projected** from the smoke run's measured per-program times (`tables/timing-projection.csv`):

| Part | Size | Wall time on 10 workers |
|---|---|---|
| 2a | 144 cells × (1,000 + 50 on both engines) | 0.66 h |
| 2b | 960 cells × (400 evaluation + 200 calibration + 25 on both engines) | 3.14 h |
| 2bh | 384 cells × (200 + 5) | 0.40 h |
| 2c | 54 cells × 1,000 replicates | 0.35 h |
| **Total** | | **≈ 4.5 h** |

- **The one-command runner.** It was then tested from a fresh clean copy with an output root containing a space: `run-all.R --stage dev --out-root ".../run-test/run all"`.
  - It ran check → report → smoke → report in 10 min 14 s, exit status 0.
  - Its smoke run, on a busier machine, projected 4.9 h.
- **With 800 evaluation programs per 2b cell** the projections were 6.3 h and 6.7 h. A development smoke run earlier the same day also gave 6.7 h. All are above the 6 h budget, so `config/full.R` uses 400 (amendment, section 7).
- **The reviews arm is not included.** It is a separate supplementary run of about 1.7–2.5 h on 10 workers (see "The reviews arm" above).
- **How reliable the projection is.** The per-program times were measured under 9-worker load on a shared machine. They agree with an independent measurement of about 59 programs per second on 10 workers. A machine with fewer or slower cores scales the projection proportionally.
- **Output size.** The full run writes about 2 GB of cell files.

To shorten the full run:
- run the studies separately, each with the same command plus `--study` (for example `--study 2a,2c`, then `--study 2b`, then `--study 2bh`);
- or use more workers on a desktop.
