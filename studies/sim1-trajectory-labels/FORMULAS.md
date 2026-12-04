# Formula audit

Write y for the evaluation estimate, s for its standard error, d for the founding prediction, and u for its standard error. The manuscript and original OSF code compare a normal point prediction at d to a point null at zero. The log likelihood ratio is L = [y² − (y − d)²]/(2s²). At alpha = beta = .05 the Wald cutoffs are ±log(19).

| Score | Operation |
|---|---|
| Original HQ | Keep L at or above the upper cutoff. Assign zero otherwise. |
| Signed HQ | Keep L at or outside either cutoff. Assign zero in the middle. |
| Normalized HQ | Multiply the selected original or signed HQ by s² after thresholding. The cutoff still depends on precision. |
| Informed log Bayes factor | Subtract the log density of N(0,s²) from the log density of N(d,s²+u²), both evaluated at y. This is continuous. |
| Normalized Bayesian score | Multiply the log Bayes factor by s². The scaled result is a descriptive score and should not be exponentiated as an ordinary Bayes factor. |

The exploratory Python source implements strict cutoffs. OSF and qtpR include exact Wald boundary values. Continuous simulations assign probability zero to the exact mathematical boundary. OSF assigns a missing Bayesian score when prior width is zero. qtpR and the pilot use the point-prior limit, L. qtpR rejects nonpositive evaluation SE, whereas OSF marks those rows missing. Neither a prior learned from a founding observation nor a self-score supplies independent confirmation of that observation. A positive BF compares the specified alternative to zero, even when both predictions fit poorly.

The audit script parses the two scoring function definitions from the original OSF script, compares six outputs on the archived TPB table and on a signed synthetic grid, and checks the point-prior limit and both sides of the cutoffs. Run `Rscript studies/sim1-trajectory-labels/audit.R "path/to/original/Data"` from the repository root. The separate `tools/reproduce.R` checks archived exported scores. Source documents used were the V12 manuscript, `Main Analysis OSF.R`, and `tpb_meta_processed_v5.csv`. The primary simulation and pilot reproduction run without these private source documents.

V12's proportion of nondecreasing transitions is directly executable. Its descriptive Table 1 uses qualitative terms. The translation and tolerances in PROTOCOL.md are study choices. The two rules answer different questions. Neither a successful replication of the arithmetic nor a large number of simulations establishes the taxonomy's construct validity.

Direct execution matched all six outputs on 519 archived rows (478 scorable) and 108 synthetic cases (90 scorable), including the missing-value pattern. OSF script MD5: 96cad8f0a8fd01a8dd1662013b41b4c5.
