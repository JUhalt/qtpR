# sim8-check-severity. Which checks of `qtp_check()` may warn again? Protocol

Written 2026-12-21, before any run with the study's seeds. Issue 47. Register rows CHA-011 (thresholds that a user can override), CHA-013 (the severity scale) and CHB-051 (how findings become verdicts), and the rows of the seven checks in section 3. This is the third design. It asks the questions of the second one, but settles by proof or exact calculation what can be settled that way (section 3.2) and computes the rest with a faster engine (section 5). Section 10 says what was seen before and what changed.

**In short.** The run decides two open cases, `pit_commitment` and `icc_z`. The other five checks are expected to stay notes: calculations point to it for two of them, small runs for three (section 6.6). For all five the run measures how often chance passes the cut-off, so that the help can say so. No record changes what users of `qtp_reviews()` see.

## 1. The question

Since issue 45, a check whose cut-off has no support reports at most a note, "past an untested cut-off". For the main checks that lost their warning, this study asks:

1. How often does the check pass its cut-off when nothing is wrong?
2. How often does it find the problem it is for?
3. Does that problem change what a user reports?
4. If the checks that pass may warn again, how often does a sound program get a warning on an assumption?

## 2. One definition of severity

The help page and the printed legend now describe the levels differently (CHA-013). This study takes the wording of `?qtp_check` and gives each part a test.

| Level | Meaning | What it takes |
|---|---|---|
| NOTE | Worth reading | Everything else: a description, a known limit, or a finding that misses one of the conditions below |
| WARN | An assumption is probably violated, and a reported number or its uncertainty is affected | **C1, rare by chance**: at most 5% of sound programs pass the cut-off, all findings of the check together. **C2, found when present**: at least 80% of programs with the violation the check is for pass it. **C3, it matters**: that violation changes a reported number, or how often a printed test is wrong |
| FAIL | The result cannot be read as reported | A contradiction in the data, or a condition under which published work shows that the method fails. Never a figure that chance can produce |

A **sound program** follows the model that `qtp()` assumes and is fitted as the package fits it, with tau estimated. A warning caused by the noise in that tau is a false warning (reading A of `studies/sim3-defaults`, RULINGS.md, B2).

So none of the seven checks can give FAIL. `pit_commitment` could before issue 45. A miscalibrated commitment does not make the result unreadable: it is what the coverage reports.

## 3. Scope

### 3.1 In and out

**In: seven checks of `qtp()` fits.** They are on the list "Checks that change to a note" of `tools/check-warrants.md`, chance can move them, and they test the model behind the scores. On the bundled TPB sheet, a `qtp()` fit, four are past their cut-off: `icc_z` and the three tau checks. The other three are past it only in the two bundled `qtp_reviews()` examples (section 12).

| Check | Current rule (CUR) | Alternative rule (ALT) | Its violation | Register |
|---|---|---|---|---|
| `pit_commitment` | median one-row-per-source Anderson-Darling p < .05 | twice the median p < .05 | commitments too optimistic | CHA-070, CHA-071, CHB-024 |
| `icc_z` | design effect of z > 2 | F test of source after relation, p < .025 | dependence within a source | CHA-065, CHB-018 |
| `pit_reference` | as `pit_commitment`, for the reference forecaster | twice the median p < .05 | heavy tails | CHB-024 |
| `tails` | more than 5% of rows, and at least 5, beyond one 95% limit, for either forecaster | none | commitments too narrow | CHA-072, CHA-073, CHB-026 |
| `tau_dl_outside_ci` | tau outside its 95% Q-profile interval, in any relation | none | a wrong row | CHB-010 |
| `tau_estimator_ratio` | Paule-Mandel tau over the fit's tau outside [2/3, 3/2], in any relation | none | a wrong row | CHA-059, CHB-011 |
| `tau_influential_row` | leaving out one row changes tau by a factor outside [2/3, 3/2], in any relation of 5 or more rows | none | a wrong row | CHA-059, CHB-012 |

"None" does not mean that nobody proposed one. Section 10 lists the alternatives that are not carried forward, and why.

**Out, and why.**

| Left out | Reason |
|---|---|
| `scale_bounds` | It describes the forecasts, not a departure of the data from the model. A chance rate is not defined. It needs a comparison of the r and Fisher z scales |
| `cluster_df` from 4 to 10 | Fixed by how rows fall into sources, so chance does not move it. It needs a test of interval coverage |
| `founder_deviation`, `influence_*`, `sign_suspect`, `outliers` | Issue 47 allows it |
| Data-entry checks (`duplicate_values`, `ci_consistency`, `se_rounding`, `implied_n`, `labels_*`), `published_vs_recomputed` | Their chance rate depends on how people type or on how reviews pool, not on this model |
| `hq_*` | Legacy indices that the package tells users not to lead with |
| `qtp_reviews()` fits | Another model for the commitments, and scored pairs that depend by design. In review fits these checks stay notes whatever the record. A test for them would be the follow-up |

### 3.2 What needs no simulation

`calculate.R` computes the figures of this section. "Known tau" means that the model behind the scores is right and only the commitment's and the row's own errors play a part.

**1. Twice the median p keeps its level, whatever the layout (known tau).** Each draw takes one row per source, so its Monte Carlo p-value p(b) is valid, on average over the draws: P(p(b) <= a) <= a. (Where no two rows share a forecast's error, the package uses the asymptotic p-value, which is only close to valid: P(p <= .025) is about .027 with 4 sources and .025 to .026 with 48. This concerns the commitments in the theory layout, with 48 sources, and the reference forecaster in the synthetic layouts.) Let N be the share of the draws with p(b) <= a/2. Its expected value is at most a/2. If twice the median is at most a, at least half of the draws have p(b) <= a/2, so N >= 1/2. By Markov's inequality this has probability at most (a/2)/(1/2) = a. (Meinshausen et al. 2009 prove the general form.) This is an upper limit, not a pass of C1, which asks for a rate far enough below .05 to be resolved. The simulation shows how far below .05 the rate lies, and whether **estimating** tau breaks the limit.

**2. The current PIT rule cannot be shown to stay below .05 (known tau).** When every source has one row, all draws are the same, and the median is one ordinary p-value. The rule then has the level of the test, .04998. Twice the median has .02499. So, but for luck (.03 per layout), the current rule can only pass C1 if estimating tau makes the test conservative.

**3. `tails` passes its cut-off by chance too often (known tau).** The number of rows beyond a limit has an exact distribution: given the error of each commitment it is a sum of independent events, and that error is integrated out. The low tail of the commitments alone is past the cut-off in .098 of sound programs in the TPB layout, .117 with 16 relations of 12 rows and .17 with 4 relations of 25 rows. The check looks at four such tails. So for a known tau C1 fails.

**4. `pit_reference` will hardly find heavy tails often enough.** One draw of the TPB layout has 47 rows. With t(3) errors of the same variance and nothing else, one Anderson-Darling test on 47 rows rejects in .24 (20,000 samples). By the argument of point 1, the median is below .05 in at most twice that share, .48. C2 asks for .80. A row's own error is only part of its total here, and the other part, the error of the reference mean, is closer to normal, which makes heavy tails harder to see. This last step and the use of an estimated tau are arguments, not proofs, so the cell is run.

**5. The effect on coverage (known tau).** Commitments off by one predictive SD have .830 of later results inside their 95% interval. With a stated SD of .8 times the true one it is .883, with t(3) errors .957. The first two differ from .95 by far more than .025, the third by less.

**What is left for the simulation:** the effect of estimating tau on the level of `pit_commitment` and of the F test, their power, the all-row tests under dependence, and the three tau checks, for which no closed form exists when SEs differ between rows.

## 4. Programs

### 4.1 Sound programs

Estimate = mean of the relation + tau x N(0, 1) + SE x N(0, 1), all independent. The commitment of a relation is the estimate of its first row, with that row's SE, as in the TPB sheet. One program is one sheet, fitted with `qtp(data, commitment = "provided")` and given to `qtp_check()` with B = 1000 and the default cut-offs.

| Layout | Relations | Rows per relation | Tau | What it adds |
|---|---|---|---|---|
| TPB | 35 | the 302 evidence rows of the scored relations of `inst/extdata/tpb.csv` (md5 7b26e1ad2c1bf1606216d6fd38805517): 267 scored rows, 47 sources | Paule-Mandel tau of each relation on the sheet; means at that tau | a real sheet |
| 12 regular layouts | 4 or 16 | 5, 12 or 25 | .05 or .15 | size and heterogeneity |
| Theory | 16 | 12 | .15 | commitments stated exactly, from outside the data |
| One large source | 16 | 12 | .15 | one source reports rows 2 to 4 of every relation (48 of 176 scored rows) |
| Uneven SEs | 16 | 12 | .15 | SEs from .005 to .10 |
| Single rows, large and small | 16, 4 | 12 | .15 | every source reports one row. The median p is then one ordinary p-value, so the current PIT rule has its full level of .05 |

In the synthetic layouts the mean is .3 and row j is dated 2000 + j. SEs are spread evenly from .04 to .12, in an order that differs by relation. Outside the single-row layouts, a source reports one row in each of 4 neighboring relations.

### 4.2 Violations

| Violation | What changes | Size | Register |
|---|---|---|---|
| Too optimistic | every commitment moves up. All means are positive, so up is away from zero | 1 predictive SD (median over the relation's scored rows) | CHB-051 |
| Mixed bias (second reading) | the same, but up or down at random by relation | 1 predictive SD | CHB-051 |
| Too narrow | each commitment gets further error, so that its stated predictive SD is .8 of the true one | ratio .8 | CHB-026 |
| Heavy tails | the total error of every row follows a t distribution with 3 df, scaled to the same variance | t(3) | CHB-051 |
| Dependence | total errors of rows of one source correlate; each row keeps its distribution | .3 | CHA-011, CHB-051 |
| Wrong row | one later row, drawn at random from the relations with 10 or more rows, gets a value 3.4 SDs off (up or down) and an SE ten times too small | the register's own case, below | CHB-010, CHB-012, CHA-059 |

**Direction of the bias.** The register gives a size and no direction. The deciding direction is the one the literature supports: later estimates tend to fall short of founding ones (`tools/literature-2026-12-11.md`, section 4: Ioannidis 2008; Jennions and Moller 2002; Kvarven et al. 2020). The other reading is run and printed.

**The wrong row.** CHB-010 and CHB-012 name one real error that the tau checks should catch: Kim1993a in the first TPB sheet, r .79 with SE .00125 instead of .473 with SE .0123 (`data-raw/tpb-corrections.csv`, C086 and C087). That is 3.4 SDs of the row, sqrt(tau^2 + SE^2), and an SE 9.9 times too small. The size lies within the 3 to 5 SDs of CHA-059. With those values put back, `tau_dl_outside_ci` and `tau_influential_row` flag that relation on the sheet of today.

The TPB layout decides. A small program (4 relations of 12 rows, tau .15) is run beside it and only reported: it shows what a PASS is worth in a small program. Each program with a violation has a sound twin made from the same draws.

### 4.3 Numbers of programs

| Part | Cells | Programs per cell | Monte Carlo SE |
|---|---|---|---|
| Sound layouts: `pit_commitment`, `icc_z`, `tails` | 18 | 3,000 | .0040 at .05; .0055 at .10 |
| Sound layouts: the other four checks and the coverage checks | 18 | the first 500 of the 3,000 | .0097 at .05 |
| Violations, TPB | 6 | 500 | .0179 at .80 |
| Violations, small program | 6 | 500 | same |

60,000 programs. The two open checks get 3,000 because everything depends on whether their rate lies below .05. A sound layout meets the bound when at most 127 of its 3,000 programs (.042) pass. A rule whose true rate is .03 in every layout meets it in all 18 with probability .999; at .035 this is .77, at .04 .007. A rule with a true rate of .05 in one layout meets it there with probability .03. `tails` gets them too, because its figures come at no cost. The other four fail C1 or C2 by a wide margin, so 500 programs settle them. With 500 programs a layout meets the bound with at most 16 (.032), which makes a warrant harder for them, not easier. In the TPB layout, the bound .80 is met from 417 of 500 (.834) on. There are no interim looks and no extension.

The PIT tests on all rows are stored only where C3 needs them: in the first 500 sound programs of the TPB layout and of the small program, and under dependence. The coverage checks are stored in the first 500 sound programs of every layout and under dependence.

Seeds are fixed by layout and program: the base is 610000000, plus 100000 times the layout number, plus the program number. `qtp_check()` has its own offset, because the check must not reuse the draws that made the data. The pilot has another base (690000000). The first design, its pilot and one review used 470000000, and the small runs of section 10 used 910000000. **No program of this study has been drawn before the freeze.**

## 5. How the rules are computed

- **Engine.** `qtp_check()` is called as it is, but `run.R` replaces two of its internal functions. `chk_pit()` is replaced by the same calculation in a faster form, without the Kolmogorov-Smirnov figures that this study does not use. It draws the same random numbers in the same order, so its p-values are the same numbers and not approximations. `chk_coverage()` is skipped where its verdicts are not used. Gate G1 compares the results with those of the package's own functions in every cell and accepts no difference.
- **CUR** is read from the package's own findings (`untested_cutoff = TRUE`). No copy of the check is used.
- **PIT, ALT.** From the stored median p.
- **F test.** z on relation, then on relation and source. Relation effects absorb most of the error that rows of one commitment share. When no source has two scored rows there is nothing to test, and p is 1.

**What C3 compares with the sound twins:**

| Violation | Number | "Changed" means | Bound from |
|---|---|---|---|
| All but dependence | Share of later results inside the commitments' 95% intervals | mean size of the change per program, sign ignored, above .025 | half the width of Bradley's (1978) liberal band for a nominal .05, as in sim3 to sim6 |
| All but dependence | Mean CRPS skill | mean change above .4 of its SD between sound programs | none that was checked (section 11) |
| Dependence | The two printed PIT tests on all rows, one per forecaster | share of programs with p < .05 rises by more than .025. A fall does not count | Bradley (1978), as above |

- The first two are the numbers of "In plain words" in `summary()`. All scored rows are used. For the wrong row it is the other rows of its relation: the wrong row falls outside its own interval and would hide what it does to the rest.
- The size of the change is used for coverage because a user has one program, and changes of opposite sign do not cancel for that user.
- Dependence leaves the mean of every score as it is. It makes tests that treat rows as independent wrong, and that is what the message of `icc_z` says. CHB-018 asks for this figure. Within a relation no source of the TPB sheet has two scored rows, so the coverage tests, which work by relation, cannot show it.
- **Printed without effect:** the signed change of coverage, the change in coverage warnings under dependence, the size of the change in skill, log-score skill, coverage of the 50% intervals, and mean z^2. Users see these scores too, but no source gives a bound for the last two, and the plain-words sentence rests on CRPS skill.
- **Not measured:** whether the printed interval of the mean skill is right. It answers for the commitments of one program, so its target differs between programs. Measured against the average over sound TPB programs it missed in .39 (41 programs), which says nothing about a violation.

## 6. Decision rule

Fixed before any run with the study's seeds. "Resolved" means that the estimate lies at least two Monte Carlo SEs on the stated side of the bound, as in sim5 and sim6.

### 6.1 The three conditions

- The simulation decides, also where section 3.2 gives a calculation. A calculation for a known tau is no result for an estimated one. If the two disagree, both are reported.
- **C1** holds when the share of programs with any finding of the check is resolved at or below .05 in every sound layout. It fails when the share is resolved above .05 in one of them.
- **C2** holds when the violation is found in a share of TPB programs resolved at or above .80. It fails when the share is resolved below .80. Found means: the finding on the commitments for `tails`; the finding on the relation with the wrong row for the tau checks.
- **C3** holds when one of the numbers above is resolved beyond its bound in the TPB layout. It fails when all are resolved within.

### 6.2 The record of a check

CUR is tried before ALT. The first rule that meets C1, C2 and C3 gives the record.

| Record | Meaning |
|---|---|
| **W** | the current cut-off may warn |
| **W-ALT** | the alternative may warn |
| **N** | every rule fails a condition; the check stays a note |
| **U** | some rule is only unresolved; the check stays a note. An unresolved comparison is never a warrant (rule 4 of `studies/sim3-defaults/PROTOCOL.md`, section 2) |

**Where a W or W-ALT holds:** `qtp()` fits with the default tau of each relation (DerSimonian-Laird, `tau = "relation"`) and B > 0. Not for `qtp_reviews()`, a supplied or prequential tau, or another estimator. Those cases have no test, so under issue 45 they stay notes.

### 6.3 What keeps a check a note

Failing any one condition is enough. `verdict.R` prints which: chance passes it too often (C1), it misses its violation (C2), or the violation does not change the numbers of section 5 (C3).

### 6.4 The roll-up (CHB-051)

An assumption gets the verdict of its worst finding. So the checks with a W record are added one at a time, in the order of the table in section 3. A check is kept when the share of sound programs with a WARN from the kept checks of its assumption, itself included, is resolved at or below .10 in every layout. Otherwise it is **held back**, and the next one is tried. A share that involves a figure stored for the first 500 programs only is taken over those 500.

The four coverage checks can warn now. They are left out of this sum, because a new check is not the cause of their warnings. This is easier on the new checks than CHB-051, which counts all warnings of an assumption. The strict reading is printed, with the checks it would hold back. The share of each coverage check in every sound layout is printed as well: `sim3-defaults/CHA-044` tested them with a known tau only.

`cluster_df` below 4 is left out, because the layout alone decides it. The roll-up for the other assumptions is not tested: no check in scope belongs to them.

### 6.5 Printed beside the records, without effect

The records without C2 and without C3; `pit_commitment` judged by the mixed bias; the strict roll-up, and the roll-up by CHA-013's own figure (.20); the shares before issue 45; every check under every violation, which shows how often a warning would point at the wrong assumption; the median p below .01 (the former FAIL); and, for CHA-011, the share of sound programs past a range of cut-offs with the cut-off that 5% pass in each layout.

### 6.6 What can be foreseen

From small runs before the freeze (section 10). "n" is the number of programs.

| Check | Foreseen | Why |
|---|---|---|
| `pit_commitment`, CUR | not W | Section 3.2, point 2: with one row per source its rate is the level of the test (seen .051, n 1,820) |
| `pit_commitment`, ALT | **open** | C2 and C3 will hold: found in .99 (n 158) and .95 (n 43) of too optimistic programs, coverage falls to about .77. For a known tau the rate is at most .05 (section 3.2, point 1). C1 is open, most of all where the default tau is worst: twice the median was past .05 in 3 of 38 sound TPB programs and in 1 of 45 with uneven SEs |
| `icc_z`, CUR | N | C1 fails: past 2 in 5 of 44 sound programs with one large source and 5 of 43 with 4 relations of 5 rows |
| `icc_z`, ALT | W-ALT is likely | Rate .017 (n 1,000) in the TPB layout, dependence found in .985 (n 1,000). C3 through the reference forecaster: its test on all rows rejected in 4 of 38 sound programs and 12 of 42 with dependence. The commitments' test did not change |
| `pit_reference` | N | C2 fails: about .48 at most in the simplified case of section 3.2, point 4, and found in none of 142 programs. C3 is open: point 5 gives the signed change of coverage, C3 its size, and skill counts too |
| `tails` | N | C1 fails: section 3.2, point 3, and past the cut-off in .35 (n 304) and .36 (n 250) of sound TPB programs |
| `tau_dl_outside_ci` | N | C1 fails: past it in .83 (n 250) of sound TPB programs |
| `tau_estimator_ratio` | N | C1 fails: past it in about .6 of TPB programs in which all relations but one were sound (n 122) |
| `tau_influential_row` | N | C1 fails: past it in all of the same 122 programs. It does find the wrong row (.93, n 41) |
| Coverage checks | perhaps above .05 | One of the four warned in .19 of sound TPB programs (n 79), `ref_coverage_narrow` alone in .13. One review saw this. In the pilot `ref_coverage_narrow` warned in 2 of 4 |

The five N are run all the same, with 500 programs per sound layout (`tails` with 3,000). They turn "we do not know how often chance alone does this" into a figure, as in the foreseen cases of sim3 (RULINGS.md, C2).

## 7. Gates

A failed gate gives the record VOID.

- **G1, code.** `run.R check`, run before the pilot and the full run. In one program per cell (not used in the study), the fast refit equals `qtp()` on the same sheet, and `qtp_check()` gives the same findings on both. The fast engine gives identical findings, p-values and tables to the package's own functions, with B = 1000 (no tolerance), and leaving figures out does not change the others. One of the four ways to call the engine, the reference forecaster without the tests on all rows, is not among the comparisons; a review compared it in 66 other programs, with no difference. `verdict.R` checks that G1 passed for the code of the run. The F test equals `anova()` of two linear models. The wrong row is the only difference from its twin. The violations have the size they should.
- **G2, completeness.** All 60,000 programs are there once, with the figures of section 4.3 and no others. A program that stops with an error is stored as failed and the run goes on. It counts against the check: past the cut-off in a sound cell, not found in a violation cell. It is left out of C3. More than .005 of the programs of a cell (15 of 3,000, 2 of 500) gives VOID. If all 15 fell among the first 500, they would be .03 of the programs of the checks with 500; that counts against those checks.
- **G3, reading.** In every program, the package's findings agree with the stored figures and the current cut-offs.
- **G4, truth.** In every sound layout, scoring with the true tau gives coverage within 4 Monte Carlo SEs of .95 and mean z^2 within 4 of 1.

## 8. What each outcome would lead the maintainer to consider

No outcome changes the package by itself.

| Outcome | Change to consider |
|---|---|
| W | Let the check warn where section 6.2 says it holds: pass `tested = ` to `flag()` from the class of the fit, the tau mode, the tau estimator and B, not from the check's name alone. Put the measured shares and the tested layouts in the help |
| W or W-ALT, PIT checks | In the same change remove `pit_serious`. Otherwise FAIL returns with the warning |
| W-ALT, PIT checks | Compare twice the median p with `pit_warning` |
| W-ALT, `icc_z` | Decide by the F test. Keep the design effect as a description |
| Held back | The check stays a note. The order of section 6.4 leaves no choice after the results |
| N by C1 | Keep the note. Say in the help how often chance passes the cut-off, instead of "we do not know" |
| N by C2 | The same, with how often the tested violation is found. For the tau checks name it: a value 3.4 SDs off with an SE ten times too small |
| N by C3 | Keep the note. Say which numbers were tested: 95% coverage and mean CRPS skill (for `icc_z`, the PIT tests on all rows). Do not say that nothing changed |
| N, `tau_estimator_ratio` | Consider dropping it in favor of `tau_sensitivity` (CHB-011) |
| U | No change. More programs would be a new study with its own protocol |
| VOID | Repair the code and freeze again |
| A coverage check resolved above .05 in a layout | Its warrant holds for a known tau only. Consider what issue 45 asks of a check without a warrant, for fits with an estimated tau. This does not touch the records here |
| Strict roll-up not met, while the check is kept | Decide the coverage checks first, then let the new check warn |
| Whatever the records | Use section 2 as the one wording in `?qtp_check` and in the printed legend (CHA-013). When a user sets a cut-off less strict than a tested one, report a note "past your own cut-off"; a stricter one keeps the warning, since it cannot raise the chance rate (CHA-011) |

## 9. Run

`run.R` takes the output folder as an option and writes nothing into the repository. It stores one file per 50 programs (2 in the pilot), so the same command continues an interrupted run. An interruption loses at most the file each worker was on. It stops if the folder holds a run made with other code.

- `run.R check OUT [workers]`: gate G1 only.
- `run.R pilot OUT [workers]`: 4 programs per cell, with seeds of their own.
- `run.R full OUT [workers]`: the study.
- `verdict.R OUT`: applies sections 6 and 7 and writes `OUT/verdict/`.
- `calculate.R`: the figures of section 3.2, in about a minute.

**Outputs.** `verdict.txt` (gates, records with reasons, roll-up, second readings), `records.csv`, `chance.csv` (C1), `detection.csv` (C2), `effects.csv` (C3), `rollup.csv`, `curves.csv`, `truth-check.csv`. The run adds `cells.csv`, `truth-tpb.csv`, `times.txt`, `session.txt` and the raw `chunks/`. After the full run everything but `chunks/` goes into `report/`, with a `RECORD.md`.

**Time.** From the CPU time per program in the pilot, the 60,000 programs need about 13 CPU hours: 5 for the short programs and 8 for those with every figure. On 10 workers this is about an hour and a half when the computer does nothing else; that was not measured. Beside other work it is longer: in the pilot, with some 25 other R processes, programs took 5 times their CPU time. The check (G1) took 9 minutes on 4 workers under that load, because it also runs the package's own functions.

**The pilot.** It ran on 2026-12-21 with 4 programs per cell (120 in all: 84 with every figure and 36 short ones), after sections 2 to 6 were written, and took 3.5 minutes on 4 workers. No program failed. It was used for the run time and to see that `run.R` and `verdict.R` run to the end. Its printout was read. Two gates, full size and G4, are waived in the pilot. To test the resume, two finished files of a copy were removed and the command was given again: it computed those two, with the same figures. The second design had a pilot with the same programs, which was read as well (section 10).

Its numbers must not be used to choose a cut-off, a size or a rule, and were not. With 4 programs per cell they say almost nothing.

`verdict.R` was also run on made-up data with planted outcomes. It returned W, W-ALT, N, U, a held-back check and VOID (too many failed programs) where they were planted, counted a few failed programs against the check, did not count a fall in false rejections as a change, and did count changes of coverage with opposite signs.

## 10. What was seen before the freeze

Nothing below comes from the seeds of this study.

**The first design** had 16 sound layouts, a bias of mixed direction, an outlier of 4 SDs in any relation with 5 or more rows, six alternatives and other numbers for C3. A pilot (104 programs), two reviews and small runs of our own (799 programs, 492 of them in the TPB layout) showed that nearly every check would have got N, partly for reasons that lay in the design.

| Changed | Why | Makes a warning |
|---|---|---|
| The bias has one direction; the mixed one is a second reading | Section 4.2. Found by the current rule in .42 to .67 when mixed, in .95 to .99 when in one direction | easier |
| The wrong row replaces the outlier, in relations with 10 or more rows | The register's own case. With an outlier in any relation of 5 or more rows, .80 could not be reached: 3 of the 13 relations have 5 or 6 rows, where nothing is found. sim5 showed that the default tau needs about 10 rows | easier for C2, without effect on the records: the tau checks fail C1 whatever the violation |
| Coverage: size of the change, without the wrong row | Section 5. Section 2 promises it | easier; the signed change is printed |
| Dependence: tests on all rows instead of coverage warnings | Section 5. The earlier number could not move in the deciding layout, and a fall counted as a change by mistake | easier; the earlier number is printed |
| Two layouts with one row per source | Section 4.1. CHA-070 names 1 to 10 rows per source | harder |
| C1 in all layouts; no special record for programs with few small relations | One rule less | harder |
| The roll-up counts the checks that are added; fixed order | Section 6.4. Today's coverage checks alone may exceed the bound | easier; the strict reading is printed |
| A W holds for `qtp()` fits with the default tau only | Nothing else is tested | narrower |
| Three alternatives dropped | Below. They failed, so dropping them cannot give a warning | no effect |
| 33,000 programs instead of 42,000; new seeds; failed programs | Time; section 4.3; G2 | none |

No bound was changed, and no layout was dropped.

**The second design** was never run with the study's seeds. Its pilot (120 programs, 4 per cell) was read. It would have taken 46 hours of processor time, nearly all of it for figures that a calculation gives or that the PIT code computed slowly. What changed:

| Changed | Why | Makes a warning |
|---|---|---|
| Section 3.2: proofs and exact calculations | They settle more than a simulation, for a known tau | no effect: the simulation decides |
| The fast engine | The calibration checks took 1 to 12 s of CPU per program, the median p of the commitments alone .01 to 1.1 s (13 programs in 5 layouts) | no effect: the results are identical (G1) |
| 3,000 sound programs instead of 1,500 for the open checks | A true rate of .035 passed in all layouts with probability .04, now .77 | easier for a rule whose rate lies below .05, harder for none; the chance to pass at .05 stays .03 |
| 500 sound programs instead of 1,500 for `pit_reference` and the tau checks; 3,000 for `tails` | They fail by a wide margin; the figures of `tails` come at no cost | harder; for `tails` as in the row above |

**One review of this design** found no error in the code and six places where the text claimed more than the calculations show or left out a rule of the code. They were corrected, and `verdict.R` got two gates that can only give VOID (G1 passed for the code of the run; the relation with the wrong row is recorded). `run.R` did not change after its check and pilot.

Cells, layouts, violations, bounds and rules are those of the second design. Timing runs and comparisons of the engine used other seeds (80,001 to 82,000 and 90,001 to 90,030 in the check, 950000000, 990000000 in a review, which compared 66 programs and printed only whether they agreed, and 95001 to 95003 with the study's base, which lie outside its 3,000 programs).

**Alternatives that are not carried forward.** They come from the register, or apply a standard method to its request.

| Check | Alternative | Seen |
|---|---|---|
| `tails` | exact test of each tail count with the shared error (CHB-026) | past it in .22 (n 45, commitments only), .36 (n about 250) and .44 (n 225) of sound programs with uneven SEs. Too narrow commitments found in .40 (n 75) and .46 (n 304) |
| `tau_dl_outside_ci` | interval of level 1 - .025/m for m relations | past it in .26 (n 250) of sound TPB programs and .41 (n 225) with uneven SEs. Wrong row found in .24 (n 41) |
| `tau_influential_row` | parametric bootstrap of the largest leave-one-out change (CHB-012) | wrong row found in .24 (n 41), an outlier of 4 SDs in .02 to .15 (n 40 to 600) |
| `tau_estimator_ratio` | band from the null distribution by size and weight spread (CHB-011) | not tried. The rule only looks at relations where tau lies inside its interval, and the wrong row mostly puts it outside: found in .17 (n 41) |
| `icc_z` | cut-offs from the size of naive tests (1.45), a lower bound of the design effect, or the ratio of CR2 to naive SE (CHB-018, CHA-065) | not tried. A cut-off below 2 is passed more often by chance than 2, which already fails |

**Severity, as first drafted in three ways.** By chance alone, by the effect on reported numbers, or by both. Both was chosen, because the help page promises both. Whether a check must find its violation was also open; the register asks for .80 per assumption (CHB-051), and per check is stricter. The records without each condition are printed.

## 11. Choices and their warrants

| Choice | Warrant |
|---|---|
| Sound means the normal random-effects model with an estimated tau | Reading A of `studies/sim3-defaults` |
| At most 5% false warnings per check and program | Register, CHA-011; .05 itself is a convention |
| At least 80% found | Register, CHB-051 and CHB-026; a convention there |
| At most 10% per assumption | Register, CHB-051; none beyond it |
| Changes of .025 in coverage and in false rejections | Bradley (1978); sim3 to sim6 |
| Change of .4 SD in mean skill | **none that was checked.** The drafts took it from Collins, Schafer and Kam (2001), who write about the bias of an estimate. It should decide nothing here: in the small runs only violations that also change coverage were past it |
| Size of the change for coverage, mean change for skill | **none: a choice**, argued in section 5. Both are printed for both |
| One changed number is enough for C3 | **none: a choice** |
| C3 of dependence by the all-row PIT tests | The message of `icc_z`; CHB-018 asks for the size of all-row tests, of mean z and coverage. Taking the PIT tests is **our choice**: they are the ones that `qtp_check()` prints with a p-value |
| FAIL is never given by a figure that chance can produce | **none: a choice**, argued in section 2 |
| Twice the median p | Meinshausen, Meier and Buhlmann (2009) |
| F test for `icc_z` | Standard for a random effect with normal errors. Here only close to exact, so C1 measures it. The register does not name it |
| Level .025 for the F test | The level of the coverage checks. Otherwise **a choice**: a rule at exactly .05 could never be shown to lie below .05 |
| Bias in one direction | `tools/literature-2026-12-11.md`, section 4, for founding estimates. For commitments from a theory: none |
| Only the commitment moves under bias | **none: a choice.** When the first study itself is off, tau grows and hides part of the miss (sim5), so detection would be lower |
| Sizes of the violations | Register (section 4.2). The wrong row has the size of Kim1993a |
| Wrong row only in relations with 10 or more rows | sim5: the default tau needs about 10 rows. Smaller relations are not covered |
| 4 or 16 relations; 5, 12 or 25 rows; tau .05 or .15 | Register, CHB-051, without its middle value of 8 relations |
| Theory commitments, one large source, uneven SEs, single rows | Register, CHA-070, CHA-065 and CHB-010 |
| SEs around .08, mean .3, 4 relations per source, 48 rows in the large source | **none: choices.** SEs and mean as in sim5 |
| TPB truth from the Paule-Mandel tau | As in `sim3-defaults/CHB-016` |
| TPB layout decides C2 and C3 | **none: a choice.** It is the only real sheet of this kind in the package |
| Two Monte Carlo SEs; unresolved is no warrant | sim5, sim6; rule 4 of sim3 |
| 3,000 and 500 programs | Register asks for at least 1,000 sound ones (CHA-011), which `pit_reference` and the tau checks do not get: 500 suffice to show a failure, and a W for them would have to pass a harder test. Otherwise **a choice**, from the chances in section 4.3 |
| At most .005 failed programs per cell | **none: a choice**, a tenth of the bound .05 |
| Order of the rules and of the checks; coverage checks left out of the roll-up; holding back | **none: choices**, fixed here |

**References.** Bradley and Meinshausen et al. are cited as the register and earlier studies cite them. The papers on direction are cited as `tools/literature-2026-12-11.md` cites them. Collins et al. appears only in the drafts of this study. None of the papers was checked for this protocol.

**Departures from the register.**

| Row | It asks | Here | Direction |
|---|---|---|---|
| CHA-070, CHB-024 | rate up to .05 plus 2 SEs | rate plus 2 SEs at most .05 | harder |
| CHA-011 | move a failing cut-off to the null quantile | the quantile is printed, not proposed | harder |
| CHB-051 | .80 and .10 per assumption, all warnings counted | .80 per check; .10 for the added checks, strict reading printed | harder; easier |
| CHB-010 | warn only when rescoring changes the scores beyond a threshold | not tried: `sim3-defaults/CHB-016` removed those thresholds | none, stays a note |
| CHB-010, CHB-012 | Kim1993a is still flagged on the original sheet | its values as the violation in 500 programs, and once on the sheet (section 4.2) | harder |
| CHB-012 | at most .05 per relation from 5 to 50 rows | at most .05 per program, 5 to 36 rows | harder |
| CHB-011 | a calibrated band; keep the check only if it finds what `tau_sensitivity` misses | not tried (section 10) | none, stays a note |
| CHB-018, CHA-065 | thresholds from naive tests or an SE ratio | F test (section 10) | neutral |
| CHB-051 | overlap between sources as a factor | left to `sim2-validation` | none |

## 12. Limits known in advance

- Review fits, supplied or prequential tau, other estimators, B other than 1000, and other cut-offs than those tested are not covered. In the bundled `qtp_reviews()` examples, `icc_z` is past its cut-off in both, `pit_commitment` and `pit_reference` in the intention-behavior one, and `tails` in the integrated threat one. The README and both vignettes print checks of such fits. Those outputs would not change.
- One violation at a time, one size each. Sampling errors are normal with known SEs, except under heavy tails.
- A record W says that the warning is rare by chance and finds the tested violation in a sheet like the TPB sheet. In a small program a PASS may mean little; the reported cells show how little.
- `pit_commitment` is judged by a bias in one direction. It finds biases of mixed direction less often.
- A warning of `icc_z` would say that tests on all rows are wrong, not that coverage or skill is.
- With 500 programs, "no change" in the tests on all rows cannot be resolved. If the foreseen rise is absent, `icc_z` gets U rather than N. Both keep it a note.

## 13. Files

`protocol.md`, `run.R`, `verdict.R`, `calculate.R`, `README.md`. `FREEZE.md` holds the blob hashes and what had been seen (section 10). After the freeze these files do not change; results and any deviation go to `report/`.

## References

- Bradley, J. V. (1978). Robustness?
- Collins, L. M., Schafer, J. L., and Kam, C.-M. (2001). A comparison of inclusive and restrictive strategies in modern missing data procedures.
- Ioannidis, J. P. A. (2008). Why most discovered true associations are inflated.
- Jennions, M. D., and Moller, A. P. (2002). Relationships fade with time.
- Kvarven, A., Stromland, E., and Johannesson, M. (2020). Comparing meta-analyses and preregistered multiple-laboratory replication projects.
- Meinshausen, N., Meier, L., and Buhlmann, P. (2009). P-values for high-dimensional regression.
