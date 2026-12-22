# sim9-coverage-uneven: protocol

Frozen on 2026-12-22, before the run. It settles one comparison that `studies/sim8-check-severity` left open.

## Question

With an estimated tau and very uneven SEs, how often do `coverage_narrow` and `ref_coverage_narrow` warn in sound programs? In sim8 the shares were .060 (SE .011) and .050 (SE .010) in 500 programs. Neither is resolved from .05, the most that sim8 allows a check that warns.

## Design

- **Layout:** `uneven-se` of sim8. 16 relations of 12 rows, SEs from .005 to .10, true tau .15, tau estimated by `qtp()` in each relation (DerSimonian-Laird).
- **Programs:** 6,000 sound ones, numbers 10,001 to 16,000 of sim8's generator (`run.R` there, `simulate()` with arm "none"). sim8 used 1 to 3,000, so these are new.
- **Check:** `qtp_check(fit, checks = "calibration", B = 0)`, with the thresholds of the package. The coverage checks draw no random numbers.
- **Figure:** for each of the four coverage checks, the share of programs with at least one warning. The Monte Carlo SE at .06 is .0031.

## Gate

Programs 1 to 500 are made again. For each of the four checks, the programs with a warning must be the same as in sim8's output. If not, the run is void.

## Rule

The rule is C1 of sim8, for each of the two checks:

| Result | Record |
|---|---|
| share + 2 SE at or below .05 | Passes. With sim8, the check then keeps to .05 in this layout |
| share - 2 SE above .05 | Fails |
| otherwise | Unresolved, which is no support for a warning |

A program that stops with an error counts as one with a warning. The two "wide" checks are reported and decide nothing.

## What would follow

- **A check that fails here or in sim8** has no support for a warning when tau is estimated. By the rule of issue 45 it would then give a note for such fits. `ref_coverage_narrow` has already failed in sim8 (.088 in the TPB layout), so this run cannot rescue it.
- **`coverage_narrow`, if it passes,** has kept to .05 in all layouts of sim8 and can go on warning.
- Nothing changes in the package until the maintainer decides.

## Expected

`coverage_narrow` fails: its share in sim8 was .060, and tau is often estimated too small when SEs are very uneven.

## Limits

One layout, one size of tau, normal errors, known SEs. The programs of sim8's 500 are not pooled with the new ones.
