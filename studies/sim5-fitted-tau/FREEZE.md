# Freeze record

Frozen 2026-12-21, before the full run. Git blob hashes (`git hash-object`), which do not depend on line endings:

- `protocol.md`: d4c987b378e01f1181b4a7c297c7565c21371af3
- `run.R`: 2c88687ea07783f471e7207c3e51d8625e6dea74
- `verdict.R`: 17e596e6ddbbf21886948e354f52a7ba48289e0d

Seen before the freeze: the check of the engine against `qtp()` (passed, 76 cells, largest difference 7e-15); a smoke run of 60 programs per cell, read only for its size, its missing values and its running time; and the verdict script on made-up numbers. No result of a compared procedure was printed or read.

Full run: `Rscript studies/sim5-fitted-tau/run.R full OUT 10000 8`, then `Rscript studies/sim5-fitted-tau/verdict.R OUT`.
