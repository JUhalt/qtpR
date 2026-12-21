# sim5-fitted-tau: record

Run 2026-12-21 at commit 63f28f0 (the frozen protocol), 574 cells of 10,000 programs, 40 minutes. `cells.csv` holds every cell, `verdict.txt` the printout of the frozen rule.

## Record: C-ALT, one tau shared by all relations (POOL)

**The default tau is not calibrated in relations with few rows.** It works from about 10 rows. Sharing one tau across relations does better in small relations, in programs like the ones simulated here.

Share of the 56 deciding cells passed at each size:

| Rows per relation | 2 | 3 | 5 | 10 | 20 |
|---|---|---|---|---|---|
| Default (REL) | 0 | 0 | .41 | .98 | 1 |
| Shared tau (POOL) | .39 | .80 | .93 | 1 | 1 |
| Default from 10 rows, shared below (P10) | .39 | .80 | .93 | .98 | 1 |
| Default from 5 rows, shared below (P5) | .39 | .80 | .41 | .98 | 1 |
| Median of the larger relations below 5 rows (M5) | 0 | 0 | .41 | .98 | 1 |
| Strictly earlier rows (`"prequential"`) | .14 | .14 | .14 | .20 | .29 |

By the frozen rule the smallest size at which a procedure can be trusted is 20 rows for the default and 10 for the shared tau. The default misses 10 by one cell of 56, where coverage was .9746 against a limit of .975, too close to resolve. The shared tau misses 5 by four cells, with coverage of .923 to .926.

Both procedures pass all 7 deciding cells with the layout of the TPB sheet. There, most scored rows sit in large relations.

## What goes wrong in small relations

Range of the coverage of the 95% interval over the deciding cells (should be .95):

| Rows per relation | 2 | 3 | 5 | 10 | 20 |
|---|---|---|---|---|---|
| Default, benchmark from the data | 1.000 | 1.000 | .946–.990 | .950–.975 | .949–.967 |
| Default, value from a theory | .766–.985 | .866–.989 | .920–.981 | .942–.971 | .947–.965 |
| Shared, benchmark from the data | .927–.999 | .926–.975 | .924–.965 | .930–.961 | .932–.959 |
| Shared, value from a theory | .884–.976 | .913–.970 | .923–.965 | .929–.960 | .932–.957 |

- **A benchmark from the relation's own first row cannot fail** at 2 or 3 rows: the later rows that miss it also widen its interval. With a benchmark that was .10 too high (tau .05), the default still covered 100% of the later estimates in every cell; with the true tau it was 79% on average (63 to 90%). Coverage in such relations says nothing about the commitment.
- **A value from a theory** can go wrong either way. Its coverage fell to .77 at 2 rows.
- **`tau = "prequential"`** is poor nearly everywhere, because the first forecasts rest on a tau from two or three rows, or on 0.

## Skill, reading and detection

**Skill error** (mean absolute difference from the CRPS skill under the true tau, over all even cells) was .0030 with the default and .0020 with the shared tau. It depends on size:

| Rows per relation | 2 | 3 | 5 | 10 | 20 |
|---|---|---|---|---|---|
| Default | .0063 | .0039 | .0025 | .0014 | .0010 |
| Shared tau | .0024 | .0022 | .0020 | .0017 | .0015 |

At 2 rows with a benchmark from the data, skill is 0 by construction, so the error there comes from the theory cells alone. On the TPB layout without a shift it was at most .0013 with the default and .0026 with the shared tau.

**Reading.** How often the 95% interval of the skill lay on another side of zero than with the true tau, in % of programs (mean over cells / worst cell):

| Rows per relation | 2 | 3 | 5 | 10 | 20 |
|---|---|---|---|---|---|
| Default | 5 / 24 | 7 / 34 | 6 / 15 | 4 / 10 | 2 / 6 |
| Shared tau | 3 / 11 | 4 / 35 | 5 / 27 | 4 / 36 | 3 / 37 |

Nearly all of these gain or lose a clear result. A clear result with the opposite sign came up in at most .03% of the programs of any cell with the default.

**Detection.** Coverage of a benchmark from the data that is .10 too high (lower is better, the true tau shows what is possible):

| Rows per relation | 2 | 3 | 5 | 10 | 20 |
|---|---|---|---|---|---|
| Tau 0, default | 1.00 | 1.00 | .89 | .76 | .60 |
| Tau 0, true tau | .50 | .48 | .48 | .45 | .43 |
| Tau .05, default | 1.00 | 1.00 | .93 | .88 | .84 |
| Tau .05, true tau | .79 | .78 | .79 | .78 | .77 |
| Tau .15, default | 1.00 | 1.00 | .95 | .93 | .92 |
| Tau .15, true tau | .90 | .90 | .90 | .90 | .90 |

So a calibrated interval does not make coverage a sharp test. Even with 20 rows, a wrong benchmark from the same relation widens the estimated spread and hides part of its own miss. Skill keeps more of the signal: with 10 rows and such a benchmark its mean was −.033 with the default and −.035 with the true tau.

## The register's older criterion gives the same answer

Row PRG-019 named its criterion on 2026-12-11: keep the default if z^2 is within .9 to 1.1 from 5 rows up, otherwise "add a minimum-k rule or the prior, and flag calibration as uninformative". At 5 rows the default met that for the commitment in 38% of the cells, at 10 rows in 79%, at 20 rows in 86% (shared tau: 89%, 100%, 100%). The default is not kept under either reading.

## What this record does not settle

In these programs tau has nothing to do with the size of a relation. In the TPB sheet it does: the pooled estimate is .066 in the 25 relations with fewer than 10 rows and .179 in the 10 larger ones. A tau shared by all is dominated by the large relations. On the sheet it makes the intervals too wide (mean z^2 .41, against .83 with the default). This was noticed after the run, so it changes nothing in the record, but it is a reason not to act on it alone. `studies/sim6-tau-by-size` tests that case.

Also not covered: relations with a single usable row, other tau estimators, estimates that are not normal, and `qtp_reviews()`.
