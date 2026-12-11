# data-raw: provenance of the bundled data

The study-level examples (`tpb-ib/`, `itt/`) and their per-table transcriptions (`extractions/`) were built on 2026-12-05 from the meta-analysis PDFs in the project's original data folder. Every table was transcribed independently by two coders (A and B), and their versions were reconciled against page images. A third agent then audited 25 randomly drawn samples per example against the page images. No transcription errors were found. The fixes the audit made are logged in each `verification_fixes.csv`.

- `tpb-ib/`: the full build of the TPB intention -> behavior example. `inst/extdata/tpb-ib-*.csv` are trimmed copies of its `samples.csv`, `reviews.csv` and `membership.csv`. Start with `README.md`, then `derivations.md` and `validation.md`.
- `itt/`: integrated threat theory, realistic and symbolic threat -> attitudes. It holds 159 samples from Knez (2020) and checkpoints from Riek et al. (2006), Cowling et al. (2019) and Knez (2020). `inst/extdata/itt-*.csv` are byte-for-byte copies of its `samples.csv`, `reviews.csv` and `membership.csv`, and `vignette("itt")` analyses them.
- `review-level/`: the review-level extractions for integrated threat (`itt_meta.csv`) and intergroup contact (`ch_meta.csv`), in the layout of the original analysis. They are not in qtpR's format, and `itt_meta.csv` has known CI problems (issue #8), so they are kept for provenance and not installed. They come from the original manuscript analysis (copied by `tools/prepare-data.R`) and were not part of the dual-coded build or its audit.
- `tpb-corrections.csv`: the corrections to `inst/extdata/tpb.csv` (issue #8), checked against the source PDFs. All 113 were accepted on 2026-12-11 and applied with `tools/apply-tpb-corrections.R`, which also updated the commitments copied from corrected founding estimates; see `tools/data-corrections-8.md`. `tools/prepare-data.R` rebuilds `tpb.csv` without them, so rerun `tools/apply-tpb-corrections.R apply` after it.
- `extractions/<table>/`: the reconciled per-table transcriptions, with coder discrepancies and the comparison scripts. Full-text extracts of the articles were removed for copyright reasons; the PDFs remain in the original data folder.

The Python scripts were run from a scratch folder, so their paths must be adjusted before they will run again. Run them with `python -I`. The TPB `build.py` predates the audit's N-weighting fix for six Sheeran & Orbell composites: rerunning it reverts that fix (see `tpb-ib/verification_fixes.csv`).

## License

The effect-size extractions installed with the package (`inst/extdata/`) and kept here (`data-raw/`) are released under CC BY 4.0 (<https://creativecommons.org/licenses/by/4.0/>). When you use them, cite qtpR and the original meta-analyses. The package code is GPL-3.
