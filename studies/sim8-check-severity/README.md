# sim8-check-severity

This folder pre-registers one simulation: which checks of `qtp_check()` may give a warning again (issue 47)? `protocol.md` holds the question, the definition of severity, the design, the decision rule, the gates, what was seen beforehand and the warrant of each choice.

**Frozen on 2026-12-21, before the full run** (`FREEZE.md`). Only the code check and a pilot of 4 programs per cell, with seeds of their own, had been run then (protocol, section 9). The result goes into `report/`.

| File | What it is |
|---|---|
| `protocol.md` | the protocol |
| `calculate.R` | the figures that need no simulation (protocol, section 3.2), in about a minute |
| `run.R` | simulates the programs and runs `qtp_check()` on them, with a faster form of its PIT calculation that gives the same numbers |
| `verdict.R` | applies the gates and the decision rule |

## How to run

From the repository root, with OUT a folder outside the repository. The scripts load the package from the source with pkgload and install nothing.

1. `Rscript --vanilla studies/sim8-check-severity/run.R check OUT 6` (`pilot` and `full` do it themselves when needed)
2. `Rscript --vanilla studies/sim8-check-severity/run.R full OUT 10`
3. `Rscript --vanilla studies/sim8-check-severity/verdict.R OUT`

Step 2 takes about an hour and a half on 10 workers when the computer does nothing else, and several hours beside other work. The computer must not go to sleep. After an interruption, give the same command again: finished chunks are kept. The run refuses to continue when the package, the sheet or `run.R` has changed, so give a new OUT after any change. Use another OUT for the pilot (`run.R pilot OUT 6`).

`verdict.R` ends with status 0 when it prints records and 2 when a gate failed (record VOID).
