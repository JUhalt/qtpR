# REV-056: one open point of the checker, resolved

The checker noted that cells.csv gives the same mean DL estimate for the arms `dl` and `dle` to four decimals at every J and true tau (0.0136, 0.0967, 0.1963), and asked whether `dle_tau_mean` is computed correctly.

Resolved, no error. In the frozen run.R (lines 286-291) the two arms estimate tau from different samples: `dl` from the scored samples (`y`, `s`), `dle` from the K earlier samples (`YE`, `SE`). Lines 319-323 average each arm's own estimates. Both are the same estimator applied to independent samples of the same size from the same distribution, so their expectations are equal; the grand means agree to four decimals because each averages over many cells of 4,000 replications. Cell by cell they differ: of 2,484 cells none has identical `dl_tau_mean` and `dle_tau_mean`; the largest absolute difference is .0044 (correlation .99998).

For the joint report: state this in the REV-056 section's "What this run does not show" or drop the open point.
