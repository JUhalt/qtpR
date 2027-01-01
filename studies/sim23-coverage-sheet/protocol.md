# sim23-coverage-sheet. Do the coverage checks hold for the present planned-behavior sheet? Protocol

Written 2027-01-01, before the run. It asks the question of [`sim7-coverage-release`](../sim7-coverage-release/protocol.md) again, because that study asks for a rerun when the bundled sheet changes. The sheet has changed: rows were corrected and added, and relations got other starting values.

**There is no new method here.** The model, the scenarios, the decision rule, the gates, the seeds and the number of programs are those of sim7. `run.R` takes the two frozen scripts of sim7, replaces the values that describe the sheet, and runs them. It lists every replacement.

## What is asked

`qtp_check()` warns if too few or too many results lie inside the predictive intervals. Two promises stand behind these warnings, if the SDs are right and tau is known:

1. Within a relation, chance gives a finding in at most .025 per direction.
2. Over all relations of a program, chance gives a *warning* in at most .025 per direction (Holm's correction).

Do both still hold with the relations of the present sheet? In which layouts can the check not warn at all? And which numbers about the sheet belong in `?qtp_check`?

## What changed in the sheet

| | sim7 | now |
|---|---|---|
| md5 of `inst/extdata/tpb.csv` (Windows line ends) | 7b26e1ad2c1bf1606216d6fd38805517 | 94be68bc5b42324cbd7b5469c9ea28d3 |
| Scored rows: commitments, reference | 267, 266 | 323, 322 |
| Relations with scored rows | 35 | 46 |
| Tested relations (5 or more rows): commitments | 12: 35, 35, 33, 31, 19, 16, 15, 13, 12, 12, 5, 5 | 15: 37, 36, 35, 34, 22, 20, 20, 16, 16, 16, 5, 5, 5, 5, 5 |
| Tested relations: reference | 12 | 14: the same without one of 5 |
| Largest r^2 of a row in a tested relation | .603 and .500 | .598 and .500 |

r^2 is the part of the variance of an error that the rows of a relation share, because they share the commitment.

## What has to be computed again

The design of sim7 has 3,044 cells. Only 119 of them depend on the sheet: cells 2926 to 3044, the layouts `tpbsizes`, `tpb_commitment` and `tpb_reference`. They are computed again, with 50,000 programs each and the seeds of sim7.

The other 2,925 cells are taken from the run of sim7 (`cells.csv`, md5 0312b3ac5fd094f97af4d6412ab75a09). They stand for the present code only if that code is the same. So `run.R` compares every function of `R/check.R` that lies behind these cells with its text at the commit of that run. If one has changed, there is no verdict.

## The rule

Sections 7 and 11 of the protocol of sim7, unchanged, with two points to note:

- The list of layouts in which the check cannot warn is compared with the list of sim7, and not with the older one of CHA-044. The list of sim7 is the one in `?qtp_check`. (Where the printout of this comparison says "CHA-044", read "sim7".)
- The gate "one version of the code" now asks for one version in cells 1 to 2925 and one in cells 2926 to 3044.

Outcomes: **COVERED** (the same verdict line and the same list), **COVERED, BLIND LIST CHANGED**, or **NOT COVERED**. If a gate fails, there is no outcome.

## What can be foreseen

Nearly everything, by the argument in section 14 of the protocol of sim7. The smallest p-value that a relation can reach falls with more rows and rises with a larger shared part.

- **The verdict line will be the same,** unless there is an error. The cells that do not depend on the sheet already give it, and both promises are proved for known SDs: the first by the construction of the test, the second by Holm's bound.
- **The check can warn in both layouts of the sheet.** They have fewer than 20 tested relations, one of them with 37 rows, and no r^2 above .64. The layout `equal` with 20 relations of 20 rows and r^2 = .64 can warn.
- **The list of blind layouts can only lose entries.** The largest relation now has 37 rows and had 35. "Too narrow" at r^2 = .80 with 20 and 50 relations stays blind, because it was so with sizes up to 45 (CHA-044).
- **One entry is open:** "too wide" at r^2 = .80 with 50 relations. It was blind with sizes up to 35. The layout `equal` with 50 rows is not blind.

So this run is a check of the computation, and it gives the numbers for `?qtp_check`: the rates in the two layouts of the sheet, and what the correction costs there.

**Seen before the run:** everything in the record of sim7, and the layout of the present sheet (sizes, groups, r^2). No rate of a cell that depends on the present sheet.

## Limits

Those of sim7. The promises are about right SDs with a known tau. With an estimated tau the checks for intervals that are too narrow give at most a note, because of [`sim9-coverage-uneven`](../sim9-coverage-uneven/report/RECORD.md). `coverage_wide` gives at most a note in every case, because of effects that are not normal ([`sim17-distributions`](../sim17-distributions/report/RECORD.md)).
