# sim9-coverage-uneven: record

Run 2026-12-22 at commit c33c1bc (the frozen protocol): 6,000 new programs, none failed. The gate passed: programs 1 to 500 gave the same warnings as in sim8.

| Check | Share of sound programs with a warning | SE | Record |
|---|---|---|---|
| `coverage_narrow` | .066 | .0032 | **fails** |
| `ref_coverage_narrow` | .064 | .0032 | **fails** |
| `coverage_wide` | .000 | .0000 | reported only |
| `ref_coverage_wide` | .000 | .0002 | reported only |

The rule: at most .05, with two SEs to spare.

**What follows, for the maintainer to decide.** With an estimated tau, neither "narrow" check has support for a warning: `ref_coverage_narrow` failed in the TPB layout of sim8 (.088), and `coverage_narrow` fails here. By the rule of issue 45 they would then give a note for such fits. With a supplied tau their support stands (`sim3-defaults/CHA-044`, `sim7-coverage-release`).

**Limits.** One layout with very uneven SEs (.005 to .10), true tau .15, normal errors.

**Files.** `verdict.txt`: the printout. `programs.csv`: which programs had a warning.
