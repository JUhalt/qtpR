# sim13: the tests of `qtp_progress()` when samples share papers and the reviews state right SEs

Written on 2026-12-23, after `sim12-few-samples` and before `run.R` ran. The rules below are fixed.

## Why a second study

`sim12-few-samples` tested the repair that lets the tests of `qtp_progress()` allow for the uncertainty of an estimated tau. Its rule 2 was not met: 23 of 588 tests rejected a stable effect in more than .075 of cases. All 23 are in one kind of layout: three samples per paper, and reviews that pooled samples that are not in the data.

In that layout the study's reviews stated a wrong SE. Each pooled three samples per paper as if they were independent. This error does not concern tau, and it can be calculated. Let every sample have the SE s, let the true effects of two samples of a paper correlate .5, and let tau be known. The squared SE that a review of k samples states is (s² + tau²) / k, while its true variance is (s² + 2 tau²) / k. The change test at .05 then rejects with probability 2 Phi(-1.96 √((s² + tau²) / (s² + 2 tau²))): .110 with tau = .05 and .155 with tau = .15 (s = .05). These numbers do not depend on the samples in the data. So no treatment of tau could have met rule 2 in these cells, and they cannot judge the repair.

This study runs the same layout with reviews whose SE is right.

## Design

As the arm `papers` of sim12 with members `none`: one relation, reviews in 2000, 2008 and 2016 whose members are not in the data, three samples per paper in the data, SEs of .05, true mean .30, 400 null draws.

- n = 9, 18, 36 samples in the data (3, 6, 12 papers); tau = .05, .15; correlation of the true effects within a paper .5 or .9.
- Reviews: `one per paper`, 10, 20 and 30 samples from as many papers, SE from the usual random-effects formula; `allowed for`, 10, 20 and 30 papers with three samples each, and an SE that allows for the dependence, √((s² + tau²(1 + 2 correlation)) / k) with the review's own DerSimonian-Laird tau.
- Each program is tested twice: as the package does it (`estimated`: tau and `paper_cor` from the data, the repaired tests), and with the true tau and the true `paper_cor` supplied (`true`).
- The same seven tests, rejection at .05, and Monte Carlo SEs as in sim12. 1,200 programs per cell. A cell in which a test of the version `estimated` is not clearly below .075 (rate plus two Monte Carlo SEs) gets 4,800 more, and all 6,000 count.
- `ignored`, the reviews of sim12 (three samples per paper taken as independent), with correlation .5 and the true tau and `paper_cor` supplied: the change test only, 4,800 programs for each tau.

## Rules

1. The repair is adopted if no test of the version `estimated` exceeds .075 (rate minus two Monte Carlo SEs) in any cell with right SEs. If it fails only with 9 samples (3 papers), it is adopted and the help page says so. If it fails with 18 or more, it is not adopted as it stands.
2. If the version `true` exceeds .075 (rate minus two Monte Carlo SEs) in a cell, that cell cannot judge the treatment of tau. The report then says why, and the cell does not count for rule 1.

The power loss was settled by rule 3 of sim12 and is not studied again.

## Gates

1. No program stops with an error.
2. The arm `ignored` meets .110 and .155 within three Monte Carlo SEs.
