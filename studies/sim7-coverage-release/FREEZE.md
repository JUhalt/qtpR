# Freeze record

Frozen 2026-12-21 (22 December, 01:35 UTC), before the full run. Git blob hashes (`git hash-object`), which do not depend on line endings:

- `protocol.md`: 46dcb0bc9c7872a57f82d14ac645315af9a2ac44
- `run.R`: cda23878bc36243db4ad887df5da754027b537b3
- `verdict.R`: 54ced49de1b306f2f6c9d1184f21e29ec6f5d91e

Package: commit 1d9a567 (qtpR 0.2.0). `run.R --mode=pins` gave every pinned value again just before the freeze.

Seen before the freeze: the list is in `protocol.md`, section 14. In short: CHA-044's published results; the layout of the bundled sheet's fit; pilots, read for their structure, checks and timing only; and `verdict.R` on made-up files. No simulated or exact value of a cell that depends on the bundled sheet was printed, except one yes/no answer of a review: the upper bounds of the two capped procedures in those cells are at most .025.

Why the full run is made although most of the verdict can be foreseen (`protocol.md`, section 14): it replaces the numbers in `?qtp_check` that describe the earlier sheet, settles the four open entries, and checks that the current code repeats CHA-044.

Full run: `Rscript --vanilla studies/sim7-coverage-release/run.R --out=OUT --mode=full --cores=8`, then `verdict.R` with `--cha044`, as in `README.md`.
