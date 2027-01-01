# The direct test when the commitment is a review

`studies/sim18-direct-test` tested commitments with a stated SD that is right. The stated SE of a fixed-effect review, or of one sample, leaves out the differences between studies. So for reviews the t test of `commitment_off` needs another SD. `qtp_reviews()` already scores with one: `commitment_sd`, which adds the missing part (`?qtp_reviews`).

**Question.** Does the test keep its level with `commitment_sd`, also when tau is estimated from the same data?

**Design, fixed before the run.** One relation, a right review (true mean .30) and later papers with one sample each. The review pools 1, 3, 10 or 30 samples by a fixed-effect model, by a random-effects model with its own DerSimonian-Laird tau, or is recomputed from its members. True tau 0, .05, .15 or .25; 3, 5, 10 or 40 later papers; SEs all .10, or spread from .03 to .30. The scoring tau is the true one or estimated from all samples, as in the default of `qtp_reviews()`. 10,000 programs per cell.

**Rule, fixed before the run.** A kind of review (fixed, random, recomputed; 1 or more samples) gets a p-value if the test with `commitment_sd` rejects in at most .06 of programs in each of its cells, with both kinds of tau. Otherwise its p-value stays blank.
