# The direct test when the commitment is a review

`studies/sim18-direct-test` tested commitments with a stated SD that is right. The stated SE of a fixed-effect review, or of one sample, leaves out the differences between studies. So for reviews the t test of `commitment_off` needs another SD. `qtp_reviews()` already scores with one: `commitment_sd`, which adds the missing part (`?qtp_reviews`).

**Question.** Does the test keep its level with `commitment_sd`, also when tau is estimated from the same data?

**Design, fixed before the run.** One relation, a right review (true mean .30) and later papers with one sample each. The review pools 1, 3, 10 or 30 samples by a fixed-effect model, by a random-effects model with its own DerSimonian-Laird tau, or is recomputed from its members. True tau 0, .05, .15 or .25; 3, 5, 10 or 40 later papers; SEs all .10, or spread from .03 to .30. The scoring tau is the true one or estimated from all samples, as in the default of `qtp_reviews()`. 10,000 programs per cell.

**Rule, fixed before the run.** A kind of review (fixed, random, recomputed; 1 or more samples) gets a p-value if the test with `commitment_sd` rejects in at most .06 of programs in each of its cells, with both kinds of tau. Otherwise its p-value stays blank.

## Result (2027-01-01)

**Yes. Every kind of review gets a p-value.** Largest share of programs in which a right review was rejected, over all cells (Monte Carlo SE at most .005; for `commitment_sd` at most .0023):

| Review | Samples pooled | With the stated SE | With `commitment_sd`, tau estimated | With `commitment_sd`, true tau |
|---|---:|---:|---:|---:|
| One sample | 1 | .421 | .047 | .046 |
| Fixed-effect | 3 | .509 | .044 | .044 |
| | 10 | .426 | .044 | .046 |
| | 30 | .268 | .049 | .048 |
| Random-effects | 3 | .154 | .047 | .052 |
| | 10 | .075 | .045 | .046 |
| | 30 | .051 | .050 | .049 |
| Recomputed | 3 | .045 | .045 | .045 |
| | 10 | .047 | .047 | .047 |
| | 30 | .047 | .046 | .047 |

With few later papers the test is cautious: at most .020 with 3 and .032 with 5.

**What was changed between the first commit of this plan and the run.** One line of the comparison with the package, which read a table under a wrong name and stopped the script before any result.

**Limits.** Normal effects, right SEs, all members of a review in the data, one sample per paper, and one review at a time. A review whose SE could only be taken as stated (`tau_star_source` in `qtp_reviews()`) was not studied. With a prequential tau the SD differs between samples, and the package takes the largest. That choice is cautious and was not studied either.

Files: `run.R` and `rates.csv` (1,280 rates).
