# sim18-direct-test: record

Run 2027-01-01 at commit 706d3e1 (the frozen protocol): 374 cells with 10,000 programs each, in two minutes with 5 workers. All gates passed. No rule was changed.

**Record: `qtp_check()` can test whether a commitment is off with a plain *t* test of the later estimates, one mean per source, from 3 sources on. It also works for commitments with a stated SD and for several relations at once. The usual meta-analysis test does not hold: it rejected right commitments in up to .24 of programs where .05 is meant.**

## What a user should know

1. **The printed test is safe.** With a right commitment and normal or *t* effects it rejected in at most .054 of programs in 136 cells, whatever the SEs, tau and number of estimates per source. A published theorem says the same (protocol, statement 1).
2. **Do not replace it by the *t* test of a random-effects meta-analysis when SEs differ much and sources are few.** With one precise source (SE .02) among imprecise ones (.15), the test of Knapp and Hartung rejected a right commitment in .24 of programs with 3 sources, in .19 with 10 and in .13 with 40. With SEs from .03 to .30 it was .16, .08 and .06.
3. **Few sources find little.** A bias of .10 is found in .35 to .71 of programs with 10 sources of equal SEs (.10), and in .09 to .15 with 3. "Not rejected" is no support for the commitment. Look at the interval.
4. **Strong skew is the weak point.** With skewness 2 and precise studies (SE .03, tau .25) the test rejected a right commitment in up to .113 of programs (5 sources), and in .063 with 40. A tenth of the studies from a second population did no harm (at most .057).
5. **A stated SD makes the test cautious when sources are few.** With a stated SD of .10 and 3 to 5 sources it rejected a right commitment in at most .010 of programs.

## The rules

**Rule 1, single test: `t_mean`, from 3 sources on.**

| Test | Holds its level from | Mean power, unequal SEs |
|---|---|---|
| `t_mean`, every source the same | 3 sources (proof) | .446 |
| `t_z`, scaled by the predictive SD | 3 sources | .445 |
| `cr2`, meta-analysis with a robust variance | 5 sources | .475 |
| `kh_pm`, usual meta-analysis | nowhere in the range | .585, not comparable: its level is wrong |

`cr2` wins .029 on average, and the rule asked for more than .05. The average hides a difference: with SEs from .03 to .30, tau .05 and 10 sources `cr2` finds .75 and `t_mean` .50. With one precise source and 10 sources it finds .39 and `t_mean` .47. So a meta-analysis with this robust variance is a fair second look when SEs differ widely and there are 10 or more sources.

**Rule 2, several relations: the smallest p times the number of relations.** Right commitments were rejected in at most .048, also when relations share their sources.

**Rule 3, stated SD: printed, and part of the joint test, from 3 sources on.** At most .047 for one relation and .030 for 6 or 12.

**Rule 4, effects that are not normal.** 12 of the 40 cells with skewness 2 or a second population are not within the limit, all with skewness 2. The largest is .113 (5 sources, SE .03, tau .25). The help page says so.

**Rule 6, severity.** The finding is at most a note: it is a result.

**What the package does.** The table `founder` of `qtp_check()` has the columns `sources`, `source_mean`, `source_lo`, `source_hi` and `p_off`. The check `commitment_off` gives a note if a p-value is below .05 after Holm's correction. Its first step is the rule above, and the later steps name further relations at the same level. The p-value is blank for a commitment that was copied from an estimate of the data (`commitment = "earliest"`): it does not claim to be the mean, and was not part of this study.

## Limits

Those of the protocol: known SEs, no selective publication, a bias that does not depend on the study, and sources that are independent of each other. Sources that share primary studies are not independent. The commitment's error is normal and its stated SD is right. The test is about the mean of the sources, each counted once.

## Files

`verdict.txt` is the printed output of the run, `rates.csv` has every cell.
