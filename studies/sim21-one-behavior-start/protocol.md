<!-- Written by fill.R from protocol-template.md. Edit the template, not this file. -->

# sim21-one-behavior-start: is a first estimate from a review of one behavior a fair start?

Written on 2027-01-01 and revised twice on the same day after two independent reviews. Fixed by a commit before the full run. Results go into `report/`.

Much was known before the rule was fixed. The section [What was seen before](#what-was-seen-before-the-rule-was-fixed) lists all of it. **Read this study as a calculation with a check by simulation, not as a blind test.**

**In short.** A first estimate is a fair start if it is about as far from the later estimates as these are from each other. Most later reviews in this sheet are of one behavior, too. So by calculation a start of one behavior raises the miss rate of .05 by .015 at most, on average over all rows. Single relations can be much worse. The simulation checks both with the τ that the package estimates.

## Question

The bundled sheet (`inst/extdata/tpb.csv`) holds estimates from meta-analyses on the theory of planned behavior. The package scores them per relation, for example attitude with intention (`Att_to_Int`). The earliest estimate of a relation is its **start**. It serves as the commitment: a forecast of every later estimate.

In 27 of 46 relations the start comes from a review of one behavior, such as condom use. Should such a start stay the commitment? There are three ways to choose a start:

- **earliest**: the first estimate. This is the present rule.
- **broad**: the first review that covers several behaviors, if the first estimate is of one behavior.
- **matched**: for each later estimate, the first earlier review of the same behavior.

A start is **fair** if it gets the results that the forecast promises when nothing is wrong with it. Fair does not mean that it predicts well.

## Words

- *Relation*: two variables of the theory and the estimates of their correlation, for example `Att_to_Int`. *Row*: one estimate.
- *Test*: a later estimate that is scored against the start.
- *Miss*: a test outside the 95% interval of the forecast. The miss rate should be .05.
- *z²*: the squared error of a test divided by the variance that the forecast states. Its mean should be 1.
- *SE*: the standard error of an estimate, here written s.
- *Tau* (τ): the SD of the true effects of the reviews of one relation. The package estimates τ² by the method of DerSimonian and Laird (DL).
- *CRPS*: a score for a whole forecast, its center and its width together; lower is better. *Skill*: how much better the CRPS is than that of a running meta-analysis of the earlier estimates.
- *Monte Carlo SE*: the error of a simulated rate that comes from a limited number of simulated sheets.
- *Closed form*: a result by formula, without simulation.
- *Cell*: one setting of the simulation. *Twin*: the same setting without any difference between behaviors (see *Design*).
- *Broad review*: a review of several behaviors. *Field*: one behavior in a wide sense, such as diet or pro-environmental behavior. A field counts as one behavior.

## What the sheet looks like

These numbers come from `numbers.csv`, which `run.R` writes from the sheet.

Each source was classed by its title (`source-classes.csv`): one behavior or several, the behavior, and its domain (health, buying, work, giving, environment). For 15 of 50 sources the file notes a doubt. Most doubts are about how wide a field is, or about reviews that cover health behaviors only.

| Start | Relations | Tests | Tests from a review of one behavior | Tests of the same behavior as the start |
|---|---|---|---|---|
| one behavior | 27 | 174 | 121 (.70) | 11 |
| several behaviors | 19 | 145 | 103 (.71) | - |

**Most later reviews are of one behavior too.** The worry was that one behavior is tested against reviews that pool many. That holds for 53 of 174 tests.

The 27 starts come from 7 reviews of 5 behaviors (blood donation, condom use, exercise, pro-environmental behavior and starting a business). So there are at most 7 independent draws, not 27.

**Where the misses are.** The starts of one behavior have 9 misses: 5 from Hausenblas et al. (1997) (exercise; `SN_to_Beh`), 3 from Bamberg & Moser (2007) (pro-environmental behavior; `Att_to_MoralNorm`, `MoralNorm_to_Int`) and 1 from Bednall et al. (2013) (blood donation; `SE_to_Int`). The 5 misses in `SN_to_Beh` have one cause. The start is .09 and the later values that miss it are .31 to .41. The pro-environmental review is a field of many acts. It gives 5 starts with 10 tests, and 3 of these miss. This says more than "27 of 46".

## Model

The true effect of review i is θ_i = μ + D_i + u_i.

- μ is the mean of the relation.
- D_i is what the behaviors of the review add. Behavior j deviates from μ by d_j, with mean 0 and variance o². D_i is the mean of the d_j in the review.
- u_i is everything else that makes reviews differ. It has mean 0 and variance w².

The estimate is y_i = θ_i + e_i, where e_i is the sampling error with SE s_i.

Two numbers describe the scope of reviews. c_i is the share of o² that stays in D_i: the variance of D_i is c_i·o². A review of one behavior has c = 1. A review that pools m behaviors equally has c = 1/m. c_il is the same for a pair: the covariance of D_i and D_l is c_il·o². Two reviews of the same behavior have c_il = 1. Reviews without a common behavior have c_il = 0.

The start is row 1, and k is the number of estimates with the start. For later row i the package states the variance s_i² + s_1² + 2τ² for the error y_i - y_1 (`R/accuracy.R`, `R/program.R`). Its τ² is the DL estimate from all rows of the relation, the start and the test included.

The **distance** of two reviews is γ_il, half the mean squared difference of their true effects: γ_il = w² + o²(c_i + c_l - 2c_il)/2.

## What is known by proof

Assumptions of statements 1 and 2: all reviews of a relation have one common mean μ, and the SEs are known and unrelated to the estimates.

### 1. What DL estimates when reviews differ in scope

**The mean of the DL estimate, before it is cut at 0, is the average distance over all pairs of rows. Pair i, l has the weight 1/(s_i² s_l²).**

*Proof.* Write g_i = 1/s_i² for the weights, G for their sum, and Q for the weighted sum of squares around the weighted mean. Then Q = Σ g_i g_l (y_i - y_l)²/G over all pairs. The mean of (y_i - y_l)² is 2γ_il + s_i² + s_l². The SE part adds Σ (g_i + g_l)/G = k - 1. DL subtracts k - 1 from Q and divides by G - Σg_i²/G = 2Σ g_i g_l/G. What is left is Σ g_i g_l γ_il/Σ g_i g_l. No normal distribution is needed. If two reviews share primary studies, their sampling errors have a covariance κ_il, and γ_il - κ_il takes the place of γ_il.

### 2. When a start is fair

**With τ² at that mean, test i has mean z² = (s_i² + s_1² + 2γ_1i)/(s_i² + s_1² + 2τ²). This is 1 exactly when the distance of the test from the start equals the average distance of all pairs.** For normal effects the miss rate is 2 - 2Φ(1.96/√(mean z²)), with Φ the normal distribution function. This is .05 if the mean z² is 1.

*Proof.* y_i - y_1 has mean 0 and variance s_i² + s_1² + 2γ_1i. Divide by the stated variance.

So a start need not be broad. It must be typical: as far from the later reviews as they are from each other.

*Limit of this statement.* It uses τ² at its mean. The package uses an estimate. The simulation covers that.

### 3. One behavior or several: which start is nearer to fair?

Let p be the share of one-behavior reviews among the tests of a relation. Assume equal SEs (s), no two reviews with a common behavior, and broad reviews of m behaviors each.

| Start | Its mean distance minus the average distance | Result |
|---|---|---|
| one behavior | + ½ o² (1 - 2/k)(1 - 1/m)(1 - p) | too many misses |
| several behaviors | - ½ o² (1 - 2/k)(1 - 1/m) p | too few misses, intervals too wide |

*Proof.* Let A be the mean distance of the start from the tests and B the mean distance among the tests. A share 2/k of all pairs holds the start. So the average is (2/k)A + (1 - 2/k)B, and A minus the average is (1 - 2/k)(A - B). With c_T = p + (1 - p)/m, the mean of c over the tests, A = w² + o²(c_1 + c_T)/2 and B = w² + o²c_T. So A - B = ½o²(c_1 - c_T). Insert c_1 = 1 or c_1 = 1/m.

- **With τ² at its mean, the mean z² of the one-behavior start is nearer to 1 if more than half of the tests are of one behavior (p > .5), for every o², w², m and k.** *Proof.* Mean z² minus 1 is the difference in the table divided by s² plus the average distance. This divisor is larger for the one-behavior start, by o²(1 - 1/m)/k. And 1 - p < p.
- **The table compares two relations with the same k and p, one with each kind of start.** Here both starts come from one relation. Then τ is the same for both, and p is the share among the rows that both score. The differences are ½o²(1 - 1/m)[(1 - p) + (2/k)(2p - 1)] for the one-behavior start and -½o²(1 - 1/m)[p - (2/k)(2p - 1)] for the broad one. For p > .5 the one-behavior start is nearer to 1 if k is above 4. With k = 4 both are equally far off. With k = 3 the broad start is nearer.
- **For the miss rate this is sure only from about p = .64 on.** Below that the broad start can be nearer to .05 (found by search over whole numbers of reviews, `nearer.csv`). With an estimated τ the order can turn round at any p. τ alone already gives too many misses, and a broad start takes some of them away.
- **The mean z² of a one-behavior start is at most (1 + p)/(2p).** *Proof.* Let k grow without limit; a finite k only raises the average distance. Let a = (s² + w²)/o². Mean z² is then (a + ½ + ½c_T)/(a + c_T). It falls in a and in c_T, so it is largest at a = 0 and c_T = p.
- The largest miss rate lies at the same place (checked by search, not proved): .108 for p = .50, .075 for p = .72, .071 for p = .75.
- **p belongs to a relation, because τ does.** Over all tests it is .70. By relation it runs from 0 to 1.00. It is below .65 in `PastBeh_to_SN` (0), `PastBeh_to_Att` (0), `PastBeh_to_PBC` (0), `DescNorm_to_Beh` (.33), `DescNorm_to_Int` (.40), `Att_to_MoralNorm` (.50), `PastBeh_to_Beh` (.60), `SE_to_Beh` (.60), `PastBeh_to_Int` (.60), `Att_to_SN` (.62) and `SN_to_PBC` (.62).

**A matched start** has the distance w², the smallest there is. With the τ of the whole relation its intervals are too wide. They are right only if the relation is split by behavior, so that τ is too.

### 4. What skill and a single check can say

**Skill cannot decide.** On the same rows two starts have the same reference forecast and the same τ. So their expected skill differs only by the size of their errors. With equal SEs and no common behaviors the broad start always has the better expected skill, whether or not the one-behavior start is fair. The CRPS on the sheet is no argument either, in any direction.

**The check of one start** compares it with the pooled later estimates (`dev_z` of `qtp_check()`). With equal SEs and many estimates its mean square is off by twice as much as that of a single test. The package prints no p-value for a start of this kind. `checks.csv` reports how often the check is above 1.96.

**All tests of a start share its error.** This does not change the mean of the miss rate. It makes the rate vary more between sheets. For known τ the SD between sheets is calculated exactly, and a gate compares it with the simulation.

### 5. Some rows cannot miss

**No z² can be larger than the larger of k - 1 and C(s_i² + s_1²)/2, with C = G - Σg_i²/G from statement 1.**

*Proof.* Let v = s_i² + s_1² and x = (y_i - y_1)²/v. Q is at least x, whatever the other rows are. If x ≤ k - 1, then z² ≤ x ≤ k - 1. If not, τ² is at least (x - k + 1)/C, so z² ≤ x/(1 + 2(x - k + 1)/(Cv)). This runs from k - 1 to Cv/2 as x grows.

A miss needs z² > 3.84. With equal SEs both limits are k - 1, so a relation with fewer than five estimates cannot miss. **The SEs here are not equal.** In relations with a one-behavior start and fewer than five estimates, 8 of 22 rows can miss, and 2 did (`Att_to_MoralNorm`). That is 2 of the 9 misses of all these starts. The rule therefore uses every row whose own limit is above 3.84, in relations of any size: 160 of 174 rows.

## How much behaviors differ in this sheet

*The share of behaviors* is o²/(o² + w²): how much of the difference between two reviews of two behaviors comes from the behaviors. *The total* is o² + w².

**Direct estimate from pairs of reviews** (`pairs-of-reviews.csv`, `share-of-behaviors.csv`). Take half the squared difference of two estimates and subtract the mean of their squared SEs. Pairs of two behaviors estimate the total. Pairs of the same behavior estimate w². One review, on smoking, has correlations that are partly negative. So everything is done with and without it.

| | Total (as an SD) | Same behavior | Share | Share if one more source is left out | Share by restricted maximum likelihood (95% interval) |
|---|---|---|---|---|---|
| without the smoking review | .0057 (.075) | .0035 | .39 | .26 to .65 | .18 (0 to .48) |
| with it | .0128 (.113) | .0035 | .73 | .39 to .86 | .72 (.50 to .84) |

The intervals in the last column are too narrow, because one source gives estimates for several relations.

**From levels within one review** (`levels-between-behaviors.csv`). McEachan et al. (2011) give estimates for six types of health behavior. Their SD is .025 (.014 to .040) without past behavior and .135 (.079 to .314) for past behavior. For five driving behaviors in Somoray et al. (2024) it is .036 (0 to .087). The first value is a share of .11. This is low, perhaps because it covers health behaviors within one review only.

**Domains.** Two behaviors from two domains differ by .0057, two behaviors from the same domain by .0057 (without the smoking review). So the sheet gives no sign that whole domains differ. The design includes this case all the same.

**What the design uses.** Three pairs: a share of .10 (near the value from the levels) with the total .0057, .39 with the total .0057, and .73 with the total .0128. The smoking review is in the sheet and is scored, so the third pair counts as much as the others. `run.R` derives the last two pairs from the sheet by this recipe. It stops if a share is not between .1 and 1.

### The calculated result

The table uses statement 2 with the real SEs, years and classes, for the rows that can miss. Broad reviews pool five behaviors of their own. Each entry is coverage (1 minus the miss rate), then mean z².

| Share of behaviors | Starts of several behaviors | One behavior, earliest | The same, rows of both starts | Broad start, rows of both |
|---|---|---|---|---|
| 0 | .950, 1.00 | .950, 1.00 | .950, 1.00 | .950, 1.00 |
| .10 | .952, .98 | .949, 1.01 | .949, 1.01 | .953, .98 |
| .39 | .958, .92 | .947, 1.02 | .947, 1.03 | .960, .91 |
| .73, larger total | .966, .84 | .941, 1.07 | .940, 1.08 | .970, .79 |
| all; no sampling error; broad reviews of very many behaviors (*extreme A*) | .969, .68 | .920, 1.27 | .919, 1.29 | .980, .56 |
| all, and only whole domains differ; no sampling error (*extreme B*) | .946, .93 | .885, 1.80 | .898, 1.44 | .921, 1.22 |

If fields are as broad as the broad reviews, the third line gives .948 for the earliest start.

**How low can the earliest start fall?** Averaged over all these rows its coverage is .920 in extreme A and .885 in extreme B. In both the rule below would not keep it. Both extremes leave out sampling error, which the sheet has, and nothing in the sheet speaks for B (see *Domains* above). Single relations fall lower. In extreme A these are below .925: `SE_to_Int` (.632), `DescNorm_to_Int` (.776), `MoralNorm_to_Int` (.867), `PastBeh_to_Beh` (.887), `SE_to_Beh` (.892), `Att_to_MoralNorm` (.893) and `PastBeh_to_Int` (.923).

**Where the verdict would turn.** Take the hardest world of the design: all differences between behaviors are differences between domains, with the larger total. There the calculated added miss rate reaches the limit of .025 when the share of behaviors is .88. The direct estimate is .73, and .39 to .86 if one more source is left out. The rule judges the simulated rate. In a reviewer's runs that rate reached the limit only at a share near 1. So on this sheet the verdict depends mostly on p, the share of later reviews that are of one behavior, and little on how much behaviors differ.

**By relation** (`by-relation.csv`). *Added* is the largest calculated miss rate that the behaviors add in a deciding cell of the design below (cells with normal effects). *A* and *B* are the coverages in the two extremes of the table above.

| Relation | Start | Tests that can miss | p | Added | A | B | Above .025 |
|---|---|---|---|---|---|---|---|
| `SE_to_Int` | blood donation | 5 of 5 | .80 | .097 | .632 | .717 | yes |
| `MoralNorm_to_Beh` | pro-environmental behavior | 2 of 2 | 1.00 | .072 | .950 | .540 | yes |
| `DescNorm_to_Int` | condom use | 5 of 5 | .40 | .067 | .776 | .885 | yes |
| `PastBeh_to_SN` | condom use | 1 of 2 | 0 | .066 | .947 | .629 | yes |
| `PastBeh_to_Att` | condom use | 1 of 2 | 0 | .062 | .947 | .679 | yes |
| `PastBeh_to_PBC` | condom use | 1 of 2 | 0 | .054 | .949 | .409 | yes |
| `MoralNorm_to_Int` | pro-environmental behavior | 4 of 4 | .75 | .051 | .867 | .826 | yes |
| `PBC_to_Beh` | exercise | 21 of 21 | .81 | .037 | .944 | .816 | yes |
| `Att_to_MoralNorm` | pro-environmental behavior | 2 of 2 | .50 | .026 | .893 | .869 | yes |
| `PastBeh_to_Beh` | condom use | 5 of 5 | .60 | .022 | .887 | .892 |  |
| `SE_to_Beh` | condom use | 5 of 5 | .60 | .020 | .892 | .855 |  |
| `SN_to_Beh` | exercise | 20 of 20 | .70 | .018 | .927 | .884 |  |
| `PastBeh_to_Int` | condom use | 5 of 5 | .60 | .017 | .923 | .876 |  |
| `Att_to_SN` | condom use | 16 of 16 | .62 | .005 | .942 | .933 |  |
| `SN_to_PBC` | condom use | 16 of 16 | .62 | .005 | .943 | .937 |  |
| `Att_to_PBC` | condom use | 16 of 16 | .69 | .002 | .946 | .934 |  |
| `PBC_to_Int` | exercise | 34 of 34 | .82 | .002 | .944 | .940 |  |
| `DescNorm_to_Beh` | condom use | 1 of 3 | .33 | 0 | .967 | .957 |  |

Added is above .025 in 9 of 18 relations. 3 of them start from the pro-environmental review. Most of them depend on the smoking review. In the cells with the smaller total, only these are above .025: `SE_to_Int`. Many depend on the worlds of domains. Without these worlds 3 relations are above .025. These are calculated values. The simulation decides which relations get a warning.

**The gap between the two groups of relations.** On the sheet, coverage is .948 for starts of one behavior and .979 for the others. The gap of .031 is no evidence against the first group. Before the sheet was completed the gap was .044. In the pilot a gap of that size came up in .16 of the simulated sheets without any difference between behaviors. `gap.csv` gives this rate for the present gap.

**The sheet under the other starts** (`sheet-now.csv`). On the 135 rows that both starts score, the earliest start has coverage .948 and mean z² .82, the broad start .993 and .59. The broad start loses 39 of 174 rows, and it scores nothing in 10 of 27 relations. A start matched by behavior can score 22 of the 174 rows. A start matched by domain can score 98, but in 78 of these it is the earliest start itself. So matching is not simulated. These results of the sheet do not enter the rule.

## What is left for the simulation

Statement 2 uses the mean of DL. In the package τ comes from few rows, is cut at 0 and depends on the test itself. Effects may not be normal. So: how much do behaviors add to the miss rate when τ is estimated as the package does it, and in worlds beyond the model?

## Design

**Layout.** The 46 relations with their SEs, years, sources and classes. Only the estimates are drawn. One draw of all estimates is a *simulated sheet*. There are 10,000 of them per cell.

**Worlds.** A *cell* is a world with one of the three pairs of share and total. Broad reviews pool five behaviors of their own unless the table says otherwise. With normal effects, the effects of one source and of one behavior correlate .5 between relations. This is a convention and changes SDs only.

| World | What is different | Decides |
|---|---|---|
| broad reviews pool 3; very many | m | yes |
| long tails | the d_j have a t distribution with 3 df | yes |
| one in ten odd | one behavior in ten is off by 3 SDs in one direction | yes |
| broad reviews share behaviors | all broad reviews draw on the same 8 behaviors, none of them the behavior of a start | yes |
| fields pool 3 acts | a review of a field pools 3 acts of its own | yes |
| domains, half or all of the differences | Whole domains deviate too and hold half or all of o². A review of health behaviors keeps the health part. A review of all behaviors averages the five domains | yes |
| primary studies shared as in the lists | true effects and sampling errors correlate as `data-raw/tpb-overlap` shows | yes |
| spread of each relation | each relation has its own total, its DL τ² in the sheet (without or with the smoking review) | yes |
| many primary studies shared | correlations of .5 for the same behavior, .2 for two broad reviews, .1 for one of each | no: the lists show less |
| means drift over the years | μ is a random walk with an SD of .05 in ten years | no, see below |
| equal SEs | all SEs of a relation are set to their median; shares 0 and .39 only | no: for the finding on τ |
| odd start | the behavior of the start is 2 SDs too high | no: one given start, not an average over starts |
| largest possible share | all differences come from whole domains (share 1); the larger total, and a total of .03 | no: shows where the rule fails |

**Twins.** Every cell with a difference between behaviors has a *twin*. In the twin behaviors do not differ (share 0). All else is the same: SEs, years, shared studies and drift. The total of each relation is set so that the DL estimate has the same mean as in the cell (statement 1). So the package states the same variance on average in both. Only the place of the start differs: in the twin it is as far from the tests as the average pair. What is wrong in the twin comes from τ and not from the behavior of the start.

**Drift.** A drift hurts the earliest start because it is the oldest one, not because it is of one behavior. The twin drifts too, so this part cancels. The cells do not decide, because the size of the drift is made up. They could hardly change the verdict: by calculation the behaviors add at most .009 there, and .015 in the deciding cells.

**Map.** 80 cells with made-up relations, each with its twin (k = 5, 10, 20 or 40; p = 0 to 1; both kinds of start). They show users with other data where statement 3 holds with an estimated τ. They decide nothing.

**Measures.** Miss rate, mean z², CRPS and skill, for the rows that can miss, for all rows, and for relations with five or more estimates.

There are 53 cells in the layout of the sheet, and 30 of them decide.

## Rule

*What is judged.* The **added miss rate** of a start is its miss rate in the cell minus its miss rate in the twin. It is taken over all relations with a one-behavior start together, and each row counts once.

*Limit.* A start **holds** in a cell if its added miss rate plus two Monte Carlo SEs of the difference is at most .025. This must be so on all rows that can miss, and on the rows that both starts score and that can miss with both.

| Verdict | When | What follows |
|---|---|---|
| **Keep the earliest start** | It holds in all deciding cells | The rule of the package stays. The caveat names the misses and the relations with a warning |
| **Use a broader start** | The earliest start fails in a deciding cell, and the broad start holds in all | The first review of several behaviors becomes the commitment. Relations without one have none |
| **Split the relations by behavior** | Both fail | Relations are split where the sheet has the rows. The others are not scored or carry a warning |

By calculation a broad start adds no misses in any deciding cell with normal effects. So the third verdict is unlikely.

*Single relations.* A relation gets a **warning** of its own, whatever the verdict is, if its simulated added miss rate minus two SEs is above .025 in a deciding cell. It is taken over its rows that can miss. The calculated value stands beside it. If only the calculated value is above .025, the table says "above by formula only", and there is no warning.

*Reported, and decides nothing:* the largest added miss rate if every relation counts once; the added miss rate at the largest possible share; the miss rates of the twins, as a finding on τ; the verdict under the first version of the rule, which judged the level (at most .075).

`verdict.txt` prints every deciding cell with its added miss rates, their SEs and "holds" or "FAILS", then the verdict and the warnings.

*Warrant of each bound.*

| Bound | Warrant |
|---|---|
| added miss rate, not its level | The level also holds the error of τ. A rule on the level can blame the start for something else |
| a twin with the same mean of τ² | A twin with the same total instead has larger differences between its reviews than the cell, and so a larger error from τ. That hides part of what the behaviors add |
| .025 | Half the width of the liberal band of Bradley (1978), .025 to .075 for a rate of .05. The earlier studies of this package use this band |
| only too many misses count | Intervals that are too wide do not blame a right commitment. The price: the rule cannot see that a broad start makes them wider |
| two Monte Carlo SEs | A cell must pass clearly. The SE is taken between sheets, so it allows for dependent rows. With 10,000 sheets it is .0005 to .0008 |
| rows that can miss | Statement 5. Other rows are never missed and would dilute the rate |
| two sets of rows | The broad start scores fewer and later rows. On its own rows alone it could look better because of the rows |
| each row counts once | The package reports coverage over rows. This choice matters: if every relation counts once, the largest calculated added miss rate is .030 and not .015. So the verdict speaks for the sheet as a whole and not for a typical relation |
| three pairs of share and total | The value from the levels, and the direct estimates without and with the smoking review |
| worlds of domains decide | Nothing in the sheet speaks for them. They are the hardest case for the earliest start, and no source rules them out |
| the earliest start goes first | It was fixed before the scores were seen. The broad start came up after they were seen |
| minus two SEs for a warning | The start as a whole must pass clearly. A single relation must fail clearly, because 18 relations in 30 cells give many values, and some are high by chance. The simulation decides and not the formula, because the formula takes τ² at its mean and effects as normal |

*If the verdict is "keep"*, the reasons are these. Behaviors add little to the miss rate on average. The earliest start was fixed before the scores were seen. A broad start loses 39 of 174 rows and 10 of 27 relations. The worse CRPS of the broad start on the sheet is not a reason, and neither are its wider intervals.

*On the broad start.* With the τ of the package every start misses too often, also without any difference between behaviors. In the reviewer's runs the rate was .063, and .043 with equal SEs within each relation. So the excess comes from the DL estimate with very unequal SEs. A broad start has a miss rate nearer to .05 because two errors cancel, not because it is the fairer start.

## Gates

No verdict counts unless all pass. If one fails, the cause is named, the code is corrected and the study is run again with the same rule and the same seeds. If no fault is found, it is run once more with new seeds. All outputs are kept and reported. No gate holds a fixed count of this sheet.

1. The fast scoring of `run.R` equals `qtp()`: on the sheet (the same scored rows, z, CRPS, skill, τ) and on six drawn sheets with both starts (to 1e-8).
2. The formula for equal SEs equals the general one. The search finds the largest miss rate where statement 3 puts it. Mean z² is nearer to 1 for every p above .5.
3. In every cell the mean of the uncut DL equals statement 1. For long tails the draws themselves are tested, because the mean of DL has no usable SE there.
4. With τ² at its mean, miss rate, mean z² and their SDs between sheets equal the closed forms.
5. No z² is above the limit of statement 5.
6. Every cell is complete.
7. Every cell has a twin, and the DL estimate has the same mean in both.

`run.R` also stops if a source has no class, or if a relation does not have exactly one start. `fill.R` stops if a sentence of this text no longer fits the sheet (entries `claim_` in `numbers.csv`).

## What was seen before the rule was fixed

Before this version was fixed, all of this had been seen:

1. The calculations of this text, and the scores of the sheet under all starts.
2. A pilot of the first version, 400 sheets per cell. **Its line under the first version of the rule was "broader start"**: the largest miss rate plus two SEs was .0757 for the earliest start and .0708 for the broad one, with a limit of .075 (.0767 and .0708 on the rows that both starts score). The pilot also printed the line for relations of every size: "keep the earliest start".
3. The reviewer's own runs, 10,000 sheets in 20 cells. Without any difference between behaviors the earliest start missed .063. Behaviors added .000 to .008. With means that drift the earliest start missed .074 and the broad one .059, with and without differences between behaviors.
4. Two tests of the reviewer's repaired code, 400 and 200 sheets per cell. Both lines were "keep the earliest start". The largest added miss rates plus two SEs were .018 and .021.
5. Tests of the second version of the code: 300 sheets per cell, on the sheet before its completion (501 rows) and on the completed one (556 rows). Both lines were "keep the earliest start". The largest added miss rates plus two SEs were .022 and .020 for the earliest start, and .010 and .011 for the broad one. Without any difference between behaviors the earliest start missed .059 to .068. The first version of the rule gave "keep the earliest start" in both, and "match behaviors" when the largest share was added. A run with 1,000 sheets per cell measured the time; only its time and its gates were read. Two runs with 200 sheets per cell and a planted error each checked that the rule and the gates react. In one of them the largest added miss rate plus two SEs of the earliest start was .027, above the limit of .025: with 200 sheets one SE is about .005.
6. The runs of a second reviewer. The reviewer's own code (10,000 sheets in nine cells) and the second version of `run.R` (4,000 sheets in the same cells) gave the same added miss rates, with differences up to .0014. The twins had the same total variance as the cell until then, and the earliest start added at most .008. With the present twins it added at most .011 in the design (.013 on the rows of both starts, and .023 if every relation counts once), .022 at a share of .95 and .026 at a share of 1 (whole domains, larger total). A broad start added nothing. By relation, these were clearly above .025: `SE_to_Int`, `MoralNorm_to_Int`, `MoralNorm_to_Beh`, `DescNorm_to_Int`, `PBC_to_Beh`, `PastBeh_to_SN`, `PastBeh_to_PBC` and `SN_to_Beh`. A test of the present code with 1,000 sheets per cell gave "keep the earliest start". The largest added miss rate plus two SEs was .016 for the earliest start and .007 for the broad one. With 400 sheets it was .019 and .010, and the line was the same. In a changed sheet, in which all reviews that give no such start count as reviews of several behaviors, the line was "use a broader start".

**After item 6 the twin was changed, because it hid part of what the behaviors add, and the simulation now decides on the warnings.** These changes make the rule stricter. **After items 2 and 3 the rule was changed, because it judged the level and not what behaviors add.** The change turns the printed line of the pilot from "broader" to "keep". A reader should know that it came after results were seen.

By calculation the added miss rate over all relations is at most .015 in the deciding cells with normal effects. So the verdict was known with near certainty before the full run. What the full run adds is the size of the added miss rate with the τ of the package, and the warnings by relation.

The sheet was completed on the same day (new estimates, mostly from reviews that it already held). The rule was not changed for it.

## Limits

- The verdict is an average over relations. Relations with many tests dominate it. By calculation the largest added miss rate is .030 if every relation counts once, and .015 if every row does. Single relations can be worse; that is what the warnings are for.
- The calculated values have τ² at its mean. With an estimated τ the added part of a relation can be smaller or larger.
- A share of behaviors above .73, and a total above .0128, are covered by the two extremes of the calculated table only.
- Other classes of the sources. The class rests on titles in most cases. Three other classings of doubtful sources were tried by calculation on the completed sheet. The largest added miss rate over all relations was .013 if the pro-environmental reviews count as broad, .016 if the driving review counts as broad, and .020 if driving is put outside health and Hagger & Hamilton (2024) counts as a review of all domains. All are below .025.
- Selective publication, and SEs that are wrong.
- Whether the two kinds of start mean the same to a reader. A commitment from condom use that is scored on exercise answers the question "does the value carry over?". The caveat has to say this, whatever the verdict is.

## To run it

```sh
# calculate the numbers of the sheet and write them into this text (1 minute)
PART=A QTPR_PKG=<package folder> Rscript --vanilla run.R sheet
Rscript --vanilla fill.R sheet
# the full run
QTPR_PKG=<package folder> WORKERS=6 Rscript --vanilla run.R report
```

With 6 processes the full run takes about 10 to 15 minutes. `TRY=300` makes a test with other seeds and 300 sheets per cell. The text is edited in `protocol-template.md`; `fill.R` writes `protocol.md`.

## Sources

- Bradley, J. V. (1978). Robustness? *British Journal of Mathematical and Statistical Psychology, 31*, 144-152. Known from other texts only.
- DerSimonian, R., & Laird, N. (1986). Meta-analysis in clinical trials. *Controlled Clinical Trials, 7*, 177-188. Known from other texts only.
- IntHout, J., et al. (2016). Plea for routinely presenting prediction intervals in meta-analysis. *BMJ Open, 6*, e010247 (PMC4947751). Search excerpts only: a prediction interval holds only for settings that are exchangeable with those of the meta-analysis.
- Nagashima, K., Noma, H., & Furukawa, T. A. (2018). arXiv 1804.01054. Opened: prediction intervals that treat τ as known cover too little with few studies.

Statements 1 to 5 are elementary. No source was found that gives statement 1 in this form, or statements 3 and 5. We do not claim that they are new.
