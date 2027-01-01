# sim18-direct-test: record

Run 2027-01-01 at commit 706d3e1 (the frozen protocol): 374 cells with 10,000 programs each, in two minutes with 5 workers. All gates passed. No rule was changed.

**Record: `qtp_check()` can test whether a commitment is off with a plain *t* test of the later estimates, one mean per source, from 3 sources on. It also works for commitments with a stated SD and for several relations at once. The Knapp-Hartung test of a random-effects meta-analysis does not hold: it rejected right commitments in up to .24 of programs where .05 is meant.**

## What a user should know

1. **The printed test is safe.** With a right commitment and normal or *t* effects it rejected in at most .054 of programs in 136 cells, whatever the SEs, tau and number of estimates per source. A published theorem says the same (protocol, statement 1).
2. **Do not replace it by the *t* test of a random-effects meta-analysis when SEs differ much and sources are few.** With one precise source (SE .02) among imprecise ones (.15), the test of Knapp and Hartung rejected a right commitment in up to .24 of programs with 3 sources, up to .19 with 10 and up to .13 with 40. With SEs from .03 to .30 it was up to .16, .08 and .06. These are the largest rates over tau 0 to .25. With tau 0 the test holds its level.
3. **Few sources find little.** A bias of .10 is found in .35 to .71 of programs with 10 sources of equal SEs (.10), and in .09 to .15 with 3. "Not rejected" is no support for the commitment. Look at the interval.
4. **Strong skew is the weak point.** With skewness 2, SE .03 and tau .25 the test rejected a right commitment in up to .113 of programs (5 sources), in .097 with 10, .080 with 20 and .063 with 40. With SE .10 it was up to .085 (5 sources). Only with 40 sources were all cells within the limit. A tenth of the studies from a second population did no harm (at most .057).
5. **A stated SD makes the test cautious when sources are few.** With a stated SD of .10 and 3 to 5 sources it rejected a right commitment in at most .010 of programs. It can then miss large errors too. How often was not part of this study.

## The rules

**Rule 1, single test: `t_mean`, from 3 sources on.**

| Test | Holds its level from | Mean power, unequal SEs |
|---|---|---|
| `t_mean`, every source the same | 3 sources (proof) | .446 |
| `t_z`, scaled by the predictive SD | 3 sources | .445 |
| `cr2`, meta-analysis with a robust variance | 5 sources | .475 |
| `kh_pm`, usual meta-analysis | nowhere in the range | .585, not comparable: its level is wrong |

`cr2` wins .029 on average, and the rule asked for more than .05. The average hides a difference: with SEs from .03 to .30, tau .05 and 10 sources `cr2` finds .75 and `t_mean` .50. With one precise source and 10 sources it finds .39 and `t_mean` .47. So neither is better for all patterns of SEs. Choose one before looking at the results: the level of using both was not studied.

**Rule 2, several relations: the smallest p times the number of relations.** Right commitments were rejected in at most .048, also when relations share their sources.

**Rule 3, stated SD: printed, and part of the joint test, from 3 sources on.** At most .047 for one relation and .030 for 6 or 12.

**Rule 4, effects that are not normal.** 12 of the 40 cells with skewness 2 or a second population are not within the limit, all with skewness 2. The largest is .113 (5 sources, SE .03, tau .25). The help page says so.

**Rule 5, the price.** Share of programs in which a bias of .10 is found (`kh_pm` is not comparable, because its level is wrong). With equal SEs all four are the same test: .15, .34, .71, .97 and 1.00 for 3, 5, 10, 20 and 40 sources with tau .05, and .09, .17, .35, .64 and .93 with tau .15.

| SEs | tau | Sources | `t_mean` | `t_z` | `cr2` | `kh_pm` |
|---|---|---|---|---|---|---|
| .03 to .30 | .05 | 3 | .09 | .04 | .15 | .37 |
| | | 5 | .22 | .21 | .20 | .50 |
| | | 10 | .50 | .70 | .75 | .82 |
| | | 20 | .80 | .96 | .99 | .99 |
| | | 40 | .98 | 1.00 | 1.00 | 1.00 |
| .03 to .30 | .15 | 3 | .07 | .02 | .09 | .22 |
| | | 5 | .12 | .10 | .10 | .21 |
| | | 10 | .28 | .32 | .31 | .35 |
| | | 20 | .53 | .60 | .61 | .62 |
| | | 40 | .84 | .90 | .91 | .91 |
| one of .02, others .15 | .05 | 3 | .13 | .04 | .24 | .47 |
| | | 5 | .25 | .10 | .23 | .52 |
| | | 10 | .47 | .39 | .39 | .67 |
| | | 20 | .79 | .80 | .72 | .87 |
| | | 40 | .98 | .98 | .94 | .98 |
| one of .02, others .15 | .15 | 3 | .09 | .03 | .14 | .26 |
| | | 5 | .13 | .06 | .12 | .24 |
| | | 10 | .28 | .26 | .25 | .32 |
| | | 20 | .53 | .54 | .53 | .55 |
| | | 40 | .83 | .84 | .84 | .84 |

`cr2` holds its level only from 5 sources on. The largest level of `kh_pm` by pattern and number of sources is the first table of `verdict.txt`.

**Rule 6, severity.** The finding is at most a note: it is a result.

**What the package does.** The table `founder` of `qtp_check()` has the columns `sources`, `source_mean`, `source_lo`, `source_hi`, `commitment_sd`, `p_off` and `p_holm`. The check `commitment_off` gives a note if a p-value is below .05 after Holm's correction. Its first step is the rule above, and the later steps name further relations at the same level. The p-value is blank for a commitment that was copied from an estimate of the data (`commitment = "earliest"`): it does not claim to be the mean, and was not part of this study. For a review the SD is `commitment_sd` of `qtp_reviews()`, not the stated SE: see `studies/direct-test-reviews`.

**A slip in the protocol.** In the proof of statement 4, sigma^2 is the variance of the source errors around the error of the commitment, which they share. The protocol calls it their variance. The proof holds.

## Limits

Those of the protocol: known SEs, no selective publication, a bias that does not depend on the study, and sources that are independent of each other. Sources that share primary studies are not independent. The commitment's error is normal and its stated SD is right. The test is about the mean of the sources, each counted once.

## Files

`verdict.txt` is the printed output of the run, `rates.csv` has every cell.
