# data-raw: provenance of the study-level examples

Built on 2026-12-05 from the meta-analysis PDFs in the project's original data folder. Every table was transcribed independently by two coders (A and B), and their versions were reconciled against page images. A third agent then audited 25 randomly drawn samples per example against the page images. No transcription errors were found. The fixes the audit made are logged in each `verification_fixes.csv`.

- `tpb-ib/`: the full build of the TPB intention -> behaviour example. `inst/extdata/tpb-ib-*.csv` are trimmed copies of its `samples.csv`, `reviews.csv` and `membership.csv`. Start with `README.md`, then `derivations.md` and `validation.md`.
- `itt/`: integrated threat theory, realistic and symbolic threat -> attitudes. It holds 159 samples from Knez (2020) and checkpoints from Riek et al. (2006), Cowling et al. (2019) and Knez (2020). `inst/extdata/itt-*.csv` are byte-for-byte copies of its `samples.csv`, `reviews.csv` and `membership.csv`, and `vignette("itt")` analyses them.
- `extractions/<table>/`: the reconciled per-table transcriptions, with coder discrepancies and the comparison scripts. Full-text extracts of the articles were removed for copyright reasons; the PDFs remain in the original data folder.

The Python scripts were run from a scratch folder, so their paths must be adjusted before they will run again. Run them with `python -I`. The TPB `build.py` predates the audit's N-weighting fix for six Sheeran & Orbell composites: rerunning it reverts that fix (see `tpb-ib/verification_fixes.csv`).
