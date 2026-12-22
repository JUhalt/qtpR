# Freeze

Frozen 2026-12-21 (22 December, 04:20 UTC), before the full run. Git blob hashes (`git hash-object`), which do not depend on line endings:

- `protocol.md` 54549d0d4d37dbac16d36431ba4be4d40eff9553
- `run.R` e9e17a61738abd2ce6e30e434ed3dd738c74044e
- `verdict.R` fc67552c15fea81267abac3a5524f56de083695c
- `calculate.R` a5a2574d87b35275e38122f760544517bb3daa93

Package: commit 1d9a567 (qtpR 0.2.0). TPB sheet: md5 7b26e1ad2c1bf1606216d6fd38805517.

Seen before the freeze (`protocol.md`, sections 6.6 and 10): pilots of 4 programs per cell and small runs, all with other seeds; the calculations of section 3.2; three reviews. No program with the study's seeds (base 610000000, programs 1 to 3,000) had been drawn.

What can be foreseen is in section 6.6. Open are `pit_commitment` with twice the median p and `icc_z` with the F test.

Full run: `Rscript --vanilla studies/sim8-check-severity/run.R full OUT 10`, then `verdict.R OUT`. New files go into `report/` only.
