# TPB intention -> behavior: a real checkpoint example for qtpR

> **In qtpR:** the package bundles `tpb-ib-samples.csv` (the first 14 columns only), `tpb-ib-reviews.csv` and `tpb-ib-membership.csv` in `inst/extdata/`, and these three notes. The other files and scripts listed below (audit columns, `domain_reviews.csv`, `unmatched_membership.csv`, `matching_log.csv`, `scripts/`, `work/`) are kept with the project materials, not in the package.

This folder holds a study-level data set for the "reviews as checkpoints" design in the qtpR final specification (wf3/final-spec.md, sections 3.1-3.4). The relation is intention -> behavior (`relation = Int_to_Beh`). This link is shared by the theory of reasoned action and the theory of planned behavior, so the example tests that family, not the perceived-behavioral-control paths.

Every sample value comes from a per-study table printed in a published review. No value is invented or simulated. The only quantities not printed by a source are listed in "What is derived rather than printed" below.

## Files

| file | content |
|---|---|
| `tpb-ib-samples.csv` | 140 samples (one row each) from 119 papers, dated 1956-2016. Spec columns first (`sample_id, paper_id, relation, year, estimate, se, pooled_in, metric`), then moderators (`intention_measure`, `domain`, `source_set`, `published`), then audit columns, then `notes`. |
| `tpb-ib-reviews.csv` | 8 checkpoint rows in the exact spec 3.2 header. |
| `tpb-ib-membership.csv` | 77 paper-level entries (spec 3.3) for the five reviews that print only a reference list. |
| `domain_reviews.csv` | 4 domain-specific reviews whose samples are in `tpb-ib-samples.csv`. Their pooled values are in tpb-ib-reviews.csv layout plus extra columns. They are not checkpoints. |
| `unmatched_membership.csv` | 500 reference-list entries of the five list-only reviews that match no paper in the register, each with a note on near candidates. |
| `matching_log.csv` | 529 logged decisions: year corrections, aliases, paper IDs, the sample each printed row went to, combined rows, N overrides, canonical r and N, intention-measure coding, list matches and non-matches. |
| `derivations.md` | Formulas and per-review computation of `estimate`, `se`, `tau`, `k` and `cutoff_year` in tpb-ib-reviews.csv, with sensitivity values. |
| `validation.md` | Each per-study review re-pooled from its printed rows and compared with its printed pooled values, plus register self-checks. |
| `scripts/` | `load_rows.py` (reads the seven per-study tables), `build.py` (samples, membership, unmatched, log), `reviews.py` (reviews, domain reviews, derivations, counts), `validation.py`. To rebuild, run `python -I build.py`, then `python -I reviews.py`, then `python -I validation.py`, all from `scripts/`. |
| `work/` | Intermediate files: pdftotext extracts used to settle matching questions, `register.json`, `log_part1.json`, `numbers.json` (validation and count numbers). |

The inputs are the reconciled double-coded extractions in `scratchpad/chain/extract/<item>/final/`.

## Sources

Checkpoints (rows of tpb-ib-reviews.csv):

| review_id | citation | used | pages |
|---|---|---|---|
| Sheppard1988 | Sheppard, B. H., Hartwick, J., & Warshaw, P. R. (1988). The theory of reasoned action: A meta-analysis of past research with recommendations for modifications and future research. *Journal of Consumer Research, 15*(3), 325-343. | Table 1, I-B, 87 rows (samples, `pooled_in`); pooled r p. 336 | Table 1: journal pp. 332-333 (PDF 9-10); pooled values p. 336; references p. 343 |
| KimHunter1993b | Kim, M.-S., & Hunter, J. E. (1993b). Relationships among attitudes, behavioral intentions, and behavior: A meta-analysis of past research, part 2. *Communication Research, 20*(3), 331-364. | Table 2, BI-B column, 47 rows with a value; Table 3 uncorrected ("sampling error only") BI-B | Table 2: journal pp. 343-345 (PDF 13-15); Table 3: p. 346; search statements pp. 338, 356 |
| VanDenPutte1993 | Van den Putte, B. (1993). *On the theory of reasoned action* (Unpublished doctoral dissertation). University of Amsterdam, chapter 2. | Table 3 pooled values; asterisked references (113) for paper-level membership | Table 3: PDF p. 10 (book p. 18); references PDF pp. 15-22 (book pp. 117-131) |
| RandallWolff1994 | Randall, D. M., & Wolff, J. A. (1994). The time interval in the intention-behaviour relationship: Meta-analysis. *British Journal of Social Psychology, 33*, 405-418. | Table 1, 98 rows (samples, `pooled_in`, intention type, behavior type); Table 2 overall | Table 1: journal pp. 409-410 (PDF 5-6); Table 2: p. 412; search p. 407 |
| OuelletteWood1998 | Ouellette, J. A., & Wood, W. (1998). Habit and intention in everyday life: The multiple processes by which past behavior predicts future behavior. *Psychological Bulletin, 124*(1), 54-74. | Table 1 intention -> future behavior; 60 asterisked references | Table 1: p. 61; search p. 59; references pp. 71-74 |
| Notani1998 | Notani, A. S. (1998). Moderators of perceived behavioral control's predictiveness in the theory of planned behavior: A meta-analysis. *Journal of Consumer Psychology, 7*(3), 247-271. | Table 2 BI-B; Table 1 study list (36 articles) | Table 1: journal pp. 251-253 (PDF 5-7); Table 2: p. 259 (PDF 13) |
| ArmitageConner2001 | Armitage, C. J., & Conner, M. (2001). Efficacy of the theory of planned behaviour: A meta-analytic review. *British Journal of Social Psychology, 40*, 471-499. | Table 1 BI-behavior; 160 asterisked references | Table 1: p. 481; search p. 479; references pp. 489-499 |
| McEachan2011 | McEachan, R. R. C., Conner, M., Taylor, N. J., & Lawton, R. J. (2011). Prospective prediction of health-related behaviours with the theory of planned behaviour: A meta-analysis. *Health Psychology Review, 5*(2), 97-144 (pages here are those of the iFirst PDF, 1-48). | Table 2 behavior-type r_c (uncorrected) to reconstruct the overall value; Table 1 SD_rho; 208 asterisked references | Search p. 6; Table 1 p. 11; Table 2 p. 13; references pp. 34-48 |

Domain reviews (samples only; pooled values in domain_reviews.csv):

| review_id | citation | used | pages |
|---|---|---|---|
| SheeranOrbell1998 | Sheeran, P., & Orbell, S. (1998). Do intentions predict condom use? Meta-analysis and examination of six moderator variables. *British Journal of Social Psychology, 37*, 231-250. | Table 1, 34 rows -> 28 samples | Table 1: journal pp. 237-240; results p. 241; search p. 236 |
| CookeFrench2008 | Cooke, R., & French, D. P. (2008). How well do the theory of reasoned action and theory of planned behaviour predict intentions and attendance at screening programmes? A meta-analysis. *Psychology & Health, 23*(7), 745-765. | Table 2, 19 rows (author manuscript PDF) | Table 2: PDF pp. 34-35; Table 3: p. 36; search p. 6 |
| Scalco2017 | Scalco, A., Noventa, S., Sartori, R., & Ceschi, A. (2017). Predicting organic food consumption: A meta-analytic structural equation model based on the theory of planned behavior. *Appetite, 112*, 235-248. | Table 2, 6 rows with an INT-BEH value; Table 4 | Table 2: journal p. 241 (PDF 7); Table 4: p. 243 (PDF 9); search p. 238 |
| Sur2022 | Sur, M. H., Jung, J., & Shapiro, D. R. (2022). Theory of planned behavior to promote physical activity of adults with physical disabilities: Meta-analytic structural equation modeling. *Disability and Health Journal, 15*, 101199. | Table 2, 7 rows with an IN-PA value; Table 3 | Tables 2-3: p. 5; search p. 2 |

## How the register was built

**Samples (step 1).**
- Every intention-behavior row of the seven per-study tables was read: Sheppard 87, Kim & Hunter 47, Randall & Wolff 98, Sheeran & Orbell 34, Cooke & French 19, Scalco 6, Sur 7 (298 rows).
- Rows were matched across reviews by normalized first-author surname and year, then N (within +/-10), then activity text. Kim & Hunter's numbered sub-studies and truncated "et al." lists were mapped to the fuller author list.
- Two years were corrected, both logged. Sheppard row 38 prints Warshaw, Calantone & Joyce as 1968; its reference list, KH and RW give 1986. Cooke & French row 14 prints Sheeran, Conner & Norman as 2000; CF08's reference list and McE11 give 2001.
- A sample is an independent group of participants. Rows from one sample (several activities, measures or time points) were averaged on the z scale, and the composite takes the sample's own N (the largest row N), not the sum. Exception (verification pass, see verification_fixes.csv): the six Sheeran & Orbell merged pairs use the N-weighted z average that SO98 states (p. 236; footnotes d, e). build.py still produces the equal-weight values for these six samples. Examples: Warshaw & Davis 1984 has 11 rows and n 83; Sejwacz et al. 1980 has 3 behaviors and n 88.
- Independent subgroups got their own sample_id, for example `DavidsonMorrison1983_husbands` and `_wives`, or Sheeran & Orbell's sex and partner splits. In Sheeran & Orbell, rows the review marks as non-independent (footnotes d and e) were merged, which reproduces its k = 28 and N = 2,532.
- **Warshaw & Davis 1985 is two samples**, a BI group (n 84, Sheppard rows 50-67) and a BE group (n 113, rows 68-85). Sheppard (journal p. 330) describes "another two samples", and RW's single row (N 197 = 84 + 113) equals the N-weighted average of the two. This departs from the synthesis note, which treated the 36 rows as one sample.
- Rows that pool two of a paper's samples are attached to both samples for `pooled_in` only and do not enter either value. These are KH Davidson & Morrison (N 351), KH Oliver & Berger (N 792) and RW Warshaw & Davis 1985 (N 197).
- Multiple R values were excluded. They appear only in tables and columns not used here (Sheppard Table 2, some KH A-BI values).
- **Canonical value** (applied separately to r and N, logged as `canonical_r` / `canonical_N`): (1) the primary paper; (2) a value two reviews agree on (|difference| <= .005 for r, exact for N); (3) the latest review's value.
  - No primary paper was consulted, so rule 1 was never used.
  - Result for r: 102 samples have a single source, 23 agree across all sources, 6 are settled by rule 2 and 9 by rule 3. Result for N: 102, 29, 7 and 2.
  - Every printed value is kept in the audit columns `r_<src>`, `n_<src>`, `rows_<src>` and `rbar_<src>` (src = shep, kh, rw, so98, cf08, scalco17, sur22). These allow a sensitivity analysis that uses each review's own values.
- Five single-sample N disagreements larger than 10 were kept as one sample and logged as `N_mismatch_override`: Brinberg & Durand 1983, Fishbein & Coombs 1974, Fisher 1984, Hom & Hulin 1981, Smetana & Adler 1980.
- `estimate = atanh(r)` and `se = 1/sqrt(N - 3)`, with `metric = fisher_z`.
- `year` is the publication year of the sample's first report. Three samples are unpublished (Morrison 1993 men and women; Rye 1995) and are flagged `published = FALSE`.
- Moderators:
  - `intention_measure`: BI 43, BE 40, mixed 3, unknown 54. Sources are Sheppard's Measure column, RW's intention type and Sheeran & Orbell's intention vs expectation. KH, CF08, Scalco and Sur do not code it.
  - `domain`: from RW's behavior-type codes where available (1 food/beverage, 2 sexual/reproductive, 3 alcohol/drug, 4 political/voting, 5 leisure/exercise, 6 school/work/career, 7 other; several codes give "mixed"). Otherwise it was coded from the activity text or set from the domain review.
  - `source_set`: broad_TRA, condom_use, screening, organic_food or PA_physical_disability.

**Membership (step 2).**
- `pooled_in` lists Sheppard1988, KimHunter1993b and RandallWolff1994, the three checkpoints with per-study tables, for every sample that has a row in that review's table.
- The five list-only reviews get paper-level rows in `tpb-ib-membership.csv`. A listed reference is matched to a register paper if the first author and year agree and the full author lists agree; when the register only has a truncated author list, first author and year must agree.
- Seven cases were settled by hand after checking titles (marked `manual:` in the log):
  - VdP Warshaw & Davis 1985a: no match. VdP 1985b matches WarshawDavis1985.
  - VdP's Dutch De Haan et al. 1985 report: no match. Its English version is matched.
  - OW98 Bagozzi 1981b: no match. The register paper is 1981a.
  - Notani's Ajzen & Driver 1992b (the contingent-valuation article): no match.
  - McE11 Sheeran & Orbell 2000a (self-schemas): no match. McE11 2000b, the implementation-intentions article in CF08, matches SheeranOrbell2000.
- Entries that do not match are in `unmatched_membership.csv`. Almost all are papers with no per-study row in any of the seven tables, so they cannot be in the register.
- The four domain reviews are named in `in_domain_review`, not in `pooled_in`, so `pooled_in` refers only to reviews in tpb-ib-reviews.csv.

**Reviews (step 3).**
- `estimate` is the z value of the printed uncorrected pooled r.
- `se` and `tau` are random-effects-equivalent values derived in derivations.md, so `model = random`, for seven reviews. Notani (1998) is entered as a fixed-effect mean with a blank `tau` (see below). None of the eight reviews prints an SE.
- `corrected = FALSE` and `kind = review`.
- `cutoff_year` is the end of the search where one is stated (RW 1992, OW98 1994, AC01 1997, McE11 2010). Otherwise it is the stated or observed latest included study (Sheppard 1986, KH 1986, VdP 1988, Notani 1995).
- `k` is the number of independent samples in this register for the three per-study checkpoints (34, 42, 63; the printed row counts 87, 47, 98 are in the label). For the list-only reviews it is the printed count (58 groups, 19 outcomes, 45 tests, 48 tests, 237 tests).

| review_id | year | cutoff | printed r | estimate (z) | se | tau | k |
|---|---|---|---|---|---|---|---|
| Sheppard1988 | 1988 | 1986 | .53 | 0.5901 | 0.0307 | 0.2725 | 34 |
| KimHunter1993b | 1993 | 1986 | .46 | 0.4973 | 0.0407 | 0.2664 | 42 |
| VanDenPutte1993 | 1993 | 1988 | .620 | 0.7250 | 0.0456 | 0.3407 | 58 |
| RandallWolff1994 | 1994 | 1992 | .45 | 0.4847 | 0.0253 | 0.2382 | 63 |
| OuelletteWood1998 | 1998 | 1994 | .54 | 0.6042 | 0.0645 (approx.) | 0.2729 (approx.) | 19 |
| Notani1998 | 1998 | 1995 | z .47 | 0.4700 | 0.0129 (approx.) | blank (fixed effect) | 45 |
| ArmitageConner2001 | 2001 | 1997 | .47 | 0.5101 | 0.0320 (approx.) | 0.2083 (approx.) | 48 |
| McEachan2011 | 2011 | 2010 | not printed (.399 reconstructed) | 0.4227 | 0.0143 | 0.2119 | 237 |

## Counts

The register has 140 samples from 119 papers; 18 papers have more than one sample. By source set: broad TRA/TPB (Sheppard, KH, RW) 82, condom use 28, screening 19, organic food 6, physical activity with disability 7. Two samples are in two sets: Fisher 1984 is in broad TRA and condom use, and Godin et al. 1986 is in broad TRA and physical activity.

Samples per checkpoint, and samples of the register by status relative to each review. Statuses follow spec 5.2 (same_paper ignored): missed means t < cutoff and not a member; cutoff_year means t = cutoff and not a member; after_cutoff means cutoff < t <= publication year; after_review means t > publication year. "After cutoff, not pooled" = after_cutoff + after_review; no member of any review is dated after its cutoff.

| review | member samples (papers) | via | missed | cutoff_year | after_cutoff | after_review | after cutoff, not pooled | of which broad TRA |
|---|---|---|---|---|---|---|---|---|
| Sheppard1988 | 34 (31) | pooled_in | 27 | 6 | 3 | 70 | 73 | 15 |
| KimHunter1993b | 42 (39) | pooled_in | 22 | 3 | 25 | 48 | 73 | 15 |
| VanDenPutte1993 | 38 (35) | membership | 30 | 2 | 22 | 48 | 70 | 12 |
| RandallWolff1994 | 63 (57) | pooled_in | 22 | 3 | 8 | 44 | 52 | 0 |
| OuelletteWood1998 | 12 (12) | membership | 80 | 4 | 17 | 27 | 44 | 0 |
| Notani1998 | 7 (5) | membership | 89 | 8 | 9 | 27 | 36 | 0 |
| ArmitageConner2001 | 14 (11) | membership | 99 | 0 | 6 | 21 | 27 | 0 |
| McEachan2011 | 18 (14) | membership | 116 | 1 | 0 | 5 | 5 | 0 |

Reference lists: VdP 113 entries, 35 matched; OW98 60, 12 matched; Notani 36 articles, 5 matched; AC01 160, 11 matched; McE11 208, 14 matched.

## What is derived rather than printed

- tpb-ib-reviews.csv `se` (all eight rows) and `tau` (seven rows). They come from printed SDs, variances, chi2/Q, credibility limits or intervals, using the Hunter-Schmidt and Hedges-Olkin relations in derivations.md.
- OW98 and AC01 `se`/`tau` are approximate. Neither review prints N, so the mean N of the matched member samples is used as an equal-n proxy (219 and 174). derivations.md gives values for other proxies (n = 100 to 300: SE .055-.096 for OW98 and .024-.043 for AC01).
- The McE11 `estimate` is reconstructed. Its overall uncorrected r is in a supplementary table that was not available. The N-weighted mean of the six Table 2 behavior-type r_c values is .399; the same weighting of the type rho values reproduces the printed overall rho .43. tau scales the printed SD_rho .19 by r_c/rho.
- Notani's printed interval .17-.77 is not used. It equals z +/- 1.96/sqrt(k - 3), which depends on the number of tests alone, so it gives neither an SE nor a tau. The row is entered as a fixed-effect mean (`model = fixed`, blank `tau`) with an approximate SE: 1/sqrt(k(n - 3)) at the median n of 136, which is .0129 (n = 100 to 300: .0151 to .0086). Until 2026-12-11 the interval was read as +/- 1.96 SD of the study z values, which gave se .0228 and tau .126; derivations.md has the details.
- VdP's s.d. .214 and population variance .044 are read on the r scale. This gives tau_z .341 and SE_z .046. The synthesis table's ~.21/.029 are the same numbers before the z conversion.
- Canonical r and N for 15 discrepant samples follow the rule above, not the primary papers.
- Domain classifications and the BI/BE coding for Sheppard/RW-absent samples were coded here.

## Known problems and open issues

1. **Estimand drift in the future sets.** Every sample after 1992 comes from a domain review: condom use (to 1996), screening (to 2006), organic food (2002-2016) and physical activity with disability (1986, 2004-2010). Randall & Wolff and every later checkpoint therefore have no broad-TRA samples to forecast. For Sheppard, KH and VdP only 12-15 broad-TRA samples (1987-1992) lie after the cutoff. A forecast test of the broad checkpoints is mostly scored on domain-specific samples. Use the `source_set` or `domain` moderators for `by =` strata, or restrict the data, and say so.
2. **Sparse membership for list-only reviews.** The register contains only samples printed in the seven per-study tables. McE11, AC01, Notani and OW98 each list 36-208 references, but only 5-14 of their papers are in the register. Many register samples dated before their cutoffs are therefore status "missed" (e.g. 116 for McE11, 99 for AC01). Most fall outside those reviews' scope (health behaviors, prospective TPB tests, habit studies, PBC-measuring studies), so their missed counts reflect scope, not omission.
3. **Derived SEs.** k counts rows, not independent samples, in Sheppard and RW. The SEs follow each review's own analysis (87 and 98 rows); with the register's 34 and 63 samples the Sheppard SE would rise from .031 to .049. OW98, AC01 and Notani are approximate (items above). KH tau uses the printed SD .21; the chi2-derived SD gives tau .271 instead of .266.
4. **Cutoffs inferred.**
   - Sheppard 1986 depends on the 1968 -> 1986 correction (otherwise 1985).
   - VdP gives 1988 (abstract) and 1989 (method).
   - KH states 1986.
   - Notani gives none (1995 = latest study).
   - Run the +/- 1 year sensitivity of the spec.
5. **Validation gaps** (validation.md):
   - Sheppard's rows sum to N 11,558, not 11,566.
   - RW's rows give total variance .034, not the printed .040. tpb-ib-reviews.csv uses the printed value; with .034 the SE would be .0234.
   - Sheeran & Orbell's 28-sample merge gave r+ .433 with equal-weight composites; with the N-weighted composites SO98 describes (applied in the verification pass) it gives .441, matching the printed .44.
   - Cooke & French's chi2 483.58 is not reproduced.
   - Scalco's CI is narrower than DerSimonian-Laird gives.
   - Sur's OSMASEM .39 is not reproducible from the univariate rows (.42).
6. **Sample-definition judgments.**
   - Warshaw & Davis 1985 is split into two samples.
   - Albrecht & Carpenter's N 59 sample may be nested in its N 204 sample.
   - Armitage et al. 2002 and Conner et al. 2000 may share participants (both N 201, UK health-check attenders); CF08 treats them as independent.
   - Fisher 1984 is r .44 in Sheppard, KH and RW but .55 in Sheeran & Orbell; .44 is kept by rule 2.
   - Godin et al. 1986: Sur prints N 57 in Table 2 and N 62 in Table 1.
   - Sheeran & Orbell 2000 enters as CF08's control group only (N 55 of 114).
   - Drossaert et al. 2003 and Rutter 2000 are CF08 two-time-point averages with smaller N than CF08 Table 1.
   - All of these are in `notes`.
7. **Same data in more than one article.** Bagozzi 1981a/1981b and Ajzen & Driver 1992a/1992b are treated as different articles; 1981b may reuse the 1981a blood-donation data. Only the article cited by a per-study review is in the register.
8. **Artifact correction.** All checkpoint values are uncorrected (KH's .54/.82 and McE11's rho .43 are not used), so `corrected = FALSE` throughout.
9. **Scale of the checkpoints differs.** VdP (.62) and OW98 (.54) pool more favorable subsets and use z-averaging, against .45-.53 for the HS reviews. This is a real difference between the commitments, not an extraction error.

## Using it with qtpR (spec section 4)

```r
s  <- read.csv("tpb-ib-samples.csv", colClasses = c(pooled_in = "character"))
rv <- read.csv("tpb-ib-reviews.csv")
mb <- read.csv("tpb-ib-membership.csv", colClasses = c(sample_id = "character"))
fit <- qtp_reviews(s, rv, membership = mb, moderators = c("source_set", "intention_measure"))
```

Paper-level membership entries raise the spec's "paper entries expand" issue by design. domain_reviews.csv can be appended to tpb-ib-reviews.csv if wanted. If so, add its review IDs to membership through `in_domain_review` (e.g. one membership row per sample).
