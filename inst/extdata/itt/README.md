# ITT worked example: intergroup threat and attitudes, three reviews as checkpoints

> **In qtpR:** the package bundles `itt-samples.csv`, `itt-reviews.csv` and `itt-membership.csv` in `inst/extdata/`, and these two notes. The three CSV files are byte-for-byte copies of `samples.csv`, `reviews.csv` and `membership.csv` in `data-raw/itt/` of the source repository; only the file names gained the `itt-` prefix. Unlike the TPB example, no column was dropped: the audit columns and `notes` are kept, so every sample can be traced to its row in Knez's Table 2. `validation.md` is copied unchanged and uses the short file names (`samples.csv` is `itt-samples.csv`, and so on). The other files listed below (`unmatched_membership.csv`, `matching_log.csv`, `verification_fixes.csv` and the scripts) are in `data-raw/itt/`, not in the package. The scripts and their two output files are in `data-raw/itt/scripts/`; `validation.md` calls that folder `work/`. The extraction folders named under "Provenance" (`extract/<item>/final/`) are in `data-raw/extractions/<item>/`. `vignette("itt", package = "qtpR")` runs the analysis.

This folder holds a study-level checkpoint data set for qtpR (spec v1, sections 3.1-3.4). It covers two relations of integrated threat theory (ITT):

- `RealisticThreat_to_Attitudes`
- `SymbolicThreat_to_Attitudes`

Three meta-analyses serve as checkpoints:

| review_id | Review | Year | Search cutoff | Target population | Per-study data |
|---|---|---|---|---|---|
| Riek2006 | Riek, Mania & Gaertner, *PSPR* 10:336-353 | 2006 | 2005 (inferred) | all outgroups | none in the PDF (online appendix only) |
| Cowling2019 | Cowling, Anderson & Ferguson, *J Refugee Studies* 32(3):502-524 | 2019 | 2017 (stated: April 2017) | refugees and asylum seekers | none (3 threat studies, identified indirectly) |
| Knez2020 | Knez, unpublished honours thesis, Australian Catholic University | 2020 | 2020 (stated: 1 April 2020) | migrants (immigrants and refugees) | Table 2, one row per effect |

**Status: an illustration, not a definitive test.** Only Knez prints per-study effects. Every sample comes from Knez's Table 2, and Riek and Cowling contribute pooled values and paper-level membership only. See "Caveats".

## Sources

| review_id | Reference |
|---|---|
| Riek2006 | Riek, B. M., Mania, E. W., & Gaertner, S. L. (2006). Intergroup threat and outgroup attitudes: A meta-analytic review. *Personality and Social Psychology Review, 10*(4), 336-353. https://doi.org/10.1207/s15327957pspr1004_4 |
| Cowling2019 | Cowling, M. M., Anderson, J. R., & Ferguson, R. (2019). Prejudice-relevant correlates of attitudes towards refugees: A meta-analysis. *Journal of Refugee Studies, 32*(3), 502-524. https://doi.org/10.1093/jrs/fey062 (pages cited below are those of the accepted manuscript) |
| Knez2020 | Knez, M. (2020). *A meta-analytic review of the threat-attitudes relationship for migrants targets: Evidence from integrated threat theory* (Thesis Part A) [Unpublished honours thesis]. Australian Catholic University. |

## Files

| File | Content |
|---|---|
| `itt-samples.csv` | 159 rows: 81 RT and 78 ST independent samples (89 distinct `sample_id`s, 57 `paper_id`s), built from Knez's 93 RT and 87 ST rows |
| `itt-reviews.csv` | 6 rows: 3 reviews x 2 relations |
| `itt-membership.csv` | 14 paper-level rows: Riek2006 (4 papers x 2 relations) and Cowling2019 (3 papers x 2 relations) |
| `unmatched_membership.csv` | 72 Riek reference-list entries with no sample in these data |
| `matching_log.csv` | 245 logged match decisions, in both directions (review list to Knez, and Knez paper to review list) |
| `validation.md` | Re-pooling checks against Knez Table 3 and Cowling Table 1, derivations for Riek, file checks, status counts |
| `verification_fixes.csv` | Changes made by the independent verification pass (one row per change) |
| `scripts/` | `build.py` (builds every CSV and writes `derived.json`), `validate.R` (independent base-R DL and Paule-Mandel checks, output in `r_check.txt`), `validate.py` (file checks, writes `validation.md` from `derived.json` and `r_check.txt`), `explore.py` (exploratory checks of Knez's printed rows). Called `work/` in `validation.md`. |

To rebuild, run these from the scripts folder in order:

1. `python -I -X utf8 build.py`
2. `Rscript validate.R <extract dir> <build dir>`
3. `python -I -X utf8 validate.py`

The scripts only read the extraction folders. In the source repository they are in `data-raw/itt/scripts/`, with the `derived.json` and `r_check.txt` of the build that made these files. The Python scripts' paths point to the scratch folder they were run from, so they must be adjusted before the scripts will run again.

## Provenance

- **Samples**: Knez (2020) Table 2.
  - RT block: PDF pp.20-24. ST block: pp.24-27.
  - Source: the reconciled double-coded extraction in `chain/extract/knez_rt/final/table.csv` and `knez_st/final/table.csv`.
  - Each sample's `notes` give the Table 2 page and row numbers.
- **Riek**:
  - Pooled values: Table 1, PDF p.8 (printed p.342), from `extract/riek06_list/final/pooled.csv`.
  - Membership: the asterisked reference list, PDF pp.15-19, 76 entries, from `riek06_list/final/studies.csv`.
- **Cowling**:
  - Pooled values: Table 1 p.33 and Table 2 p.35.
  - Membership: inferred from Table 2 subgroups and p.21 ("1 published, 2 unpublished" threat studies), plus the asterisked list (55 entries), from `extract/cowling19_list/final/`.
- **Knez Table 3** (p.31): from `knez_rt/final/pooled.csv` and `knez_st/final/pooled.csv`. Checked against the page image.
- **Source PDFs** (read-only, not distributed): Riek et al. (2006).pdf, Cowling et al. (2019).pdf and Knez (2020) - Thesis.pdf, in the project's original data folder.

## Sign conventions (checked, no flips needed)

- **Riek**: the Method says correlations were recoded so that positive values mean more threat goes with more negative outgroup attitudes.
- **Cowling**: positive Fisher's z means the correlate goes with negative attitudes toward refugees. For example, education is z = -0.16 (Abstract).
- **Knez**: the outcome is negative attitudes toward migrants, and Knez reports "strong, positive" threat-attitude effects.

So positive values mean more threat goes with more negative attitudes in all three sources. One sample is negative as printed and kept: Nshom (2016), ST, Z = -0.05.

## Samples: rules applied

1. **Scale.** `estimate` is Fisher z as printed by Knez (2 dp), and `se = 1/sqrt(N - 3)` from the printed N.
   - The SE matches the printed CIs: (CI width/3.92)/(1/sqrt(N - 3)) has a median of 1.005 (RT) and 1.004 (ST).
   - Two rows do not fit and keep the printed N, with a note (see "Source anomalies").
2. **One row per independent sample and relation.**
   - Dependent rows of one sample were averaged on the z scale, and the SE uses the sample's own N (not the summed N). This affects 11 sample-relation pairs:
     - Doosje 2009: 3 outcomes, N 1,409.
     - Hitlan 2007 Samples 2 and 3: Arab and Mexican targets rated by the same participants.
     - Ramsay & Pang 2017 Studies 1 and 2: 4 targets each.
     - Chrysanthaki 2007 Study 3: 2 targets.
     - Alexseev 2011 RT: 3 threat measures with listwise Ns 262/222/245. N is set to the median, 245.
   - Knez's own Table 3 N agrees with this de-duplication. ST matches exactly (444,044). RT differs only by the Alexseev collapse (484), because Knez counted those three rows as distinct participants (see Open problems).
   - Rows were treated as independent subsamples when their Ns differ and the labels name different respondent groups or targets: Stephan 1998 and 1999 target groups, Constantin & Cuadrado 2019 targets (an assumption), Croucher 2013 countries, Cea D'Ancona 2018 survey waves, Willis-Esqueda 2017, Akiyama 2003.
3. **IDs.**
   - `sample_id` is shared across RT and ST when the same sample appears in both blocks, e.g. `ess_r3` or `bizman2001`.
   - `paper_id` is the report. The nine ESS rounds share `ess_via_knez2020`, and the four DPES studies share `dpes_via_knez2020`: Knez computed all of them in one undocumented analysis with the same items. This clustering is a choice, and the alternative is one paper per data set.
4. **`year`.**
   - `year` is the year printed in Knez Table 2.
   - Exceptions and notes:
     - Awale et al.: Table 2 says 2018, the reference list says 2019.
     - Berg 2010 analyses 1994 survey data.
     - Mancini et al. 2018 is Cowling's "Mancini (2017), manuscript under review".
   - For the Knez-computed rows, `year` is the data-release year. `year_effect_first_reported` = 2020 gives the alternative.
5. **Moderators and flags** (constant within sample):
   - `migrant_type`: Immigrant or Refugee, as Knez coded it.
   - `data_source`: journal_article, dissertation, unpublished_manuscript, ESS_computed_by_Knez or DPES_computed_by_Knez.
   - `published`: FALSE only for the Knez-computed public-data rows (12 RT, 13 ST samples). TRUE means the effect comes from a primary report (journal article, dissertation, or the one unpublished manuscript, Zuhlke van Hulzen 2016). It does not mean peer reviewed.
6. **Audit columns.**
   - `N`, `n_rows`.
   - `knez_labels`, `knez_Z`, `knez_CI`, `knez_N`: the printed rows behind each sample.
   - `paper_member_of`: an informational copy of `itt-membership.csv`. qtpR does not read it.
7. **`pooled_in`** = `Knez2020` on every row, because Knez pooled every Table 2 row.

## Membership (Riek2006, Cowling2019): rules and results

- **Matching rule.** Normalise the first-author surname and year, then confirm with co-authors and title against Knez's reference list. N could not be checked for Riek because its per-study data are only in its online appendix. Every decision is in `matching_log.csv`.
- **Riek2006.** 4 of 76 asterisked papers match Knez RT/ST papers, giving 8 samples per relation:
  - Bizman & Yinon 2001
  - Spencer-Rodgers & McGovern 2002
  - Stephan, Ybarra, Martinez, Schwarzwald & Tur-Kaspa 1998 (3 samples)
  - Stephan, Ybarra & Bachman 1999 (3 samples)

  Riek's list is not relation-specific, so membership is assumed for both RT and ST. The `relation` is filled in explicitly, and the notes say it is assumed.
- **Unmatched Riek entries.** The other 72 entries are in `unmatched_membership.csv`, with the target outgroup coded from the title:
  - 13 are migrant-related but absent from Knez's RT/ST rows (e.g. McLaren 2003, Watts 1996, Wilson 2001, Esses et al. 1998, Schwarzwald & Sabo-Manor 2005 in Hebrew).
  - Voci & Hewstone 2003 is a Knez paper, but with intergroup anxiety and negative stereotype rows only.
  - The rest concern race, gender, sexual orientation, illness, national or lab groups, or are unclear from the title.
- **Cowling2019.** Membership is the k = 3 threat studies:
  - Schweitzer et al. 2005 (published, Australia).
  - Mancini 2017/2018 (unpublished at the time; same title as Knez's Mancini, Bottura & Caricati 2018).
  - Zuhlke van Hulzen 2016 (unpublished).

  This is confirmed at sample level, not just paper level:
  - N 261 + 200 + 175 = 636, Cowling's N.
  - A DL re-pool of Knez's three rows reproduces Cowling's Z, CI, Qw (80.83 vs 80.81) and its k = 2 "Elsewhere" subgroup.

  Three other threat-titled entries (Canetti et al. 2016, Louis et al. 2007, Suhnan et al. 2012) were rejected (logged). The other 49 Cowling entries are not threat studies. The membership file stays at paper level as requested; each Cowling paper has one sample per relation.
- **qtpR issue.** Paper-level entries expand to all samples of the paper in that relation, and qtpR raises an issue saying so.

## Reviews: values and derivations (all Fisher z)

| review_id | rel | estimate | se | tau | k | basis |
|---|---|---|---|---|---|---|
| Riek2006 | RT | 0.4477 = atanh(.42) | 0.0240 | 0.1442 | 38 | no SE/CI/tau printed; DL approximation from k, N = 37,516, Qw = 794.72, assuming equal N (Nbar 987) |
| Riek2006 | ST | 0.4847 = atanh(.45) | 0.0243 | 0.1718 | 53 | same; N = 30,004, Qw = 916.73, Nbar 566 |
| Cowling2019 | RT | 1.11 | 0.2551 | 0.4375 | 3 | SE from printed CI [0.61, 1.61]; tau from printed Qw and the members' Ns |
| Cowling2019 | ST | 0.98 | 0.1046 | 0.1691 | 3 | SE from CI [0.77, 1.18]; tau likewise (Qw 13.78) |
| Knez2020 | RT | 0.55 | 0.0128 | 0.1033 | 81 | SE from CI [.53, .58]; tau from a DL re-pool of all 93 printed rows; k = independent samples (Knez prints 93 rows) |
| Knez2020 | ST | 0.54 | 0.0102 | 0.0815 | 78 | SE from CI [.52, .56]; tau from a DL re-pool of all 87 rows; k = independent samples (Knez prints 87 rows) |

All six rows use:

- `model = random`: Cowling and Knez print random-effects (DL, CMA) Wald CIs, and Riek's SE and tau are random-effects equivalents.
- `corrected = FALSE`: none of the three corrects for attenuation, and Riek says so explicitly.
- `kind = review` and `metric = fisher_z`.

Notes on the derivations:

- **Riek.**
  - tau^2 = (Qw - (k-1)) / ((k-1)(Nbar - 3)) and SE = sqrt((1/(Nbar - 3) + tau^2)/k).
  - With unequal Ns the DL denominator is smaller, so **tau is approximate and a lower bound**. The SE is approximate too.
  - The r-bar is "weighted for differences in sample sizes" under a "mixed-effects model". It is printed to 2 dp, so z lies in 0.442-0.454 (RT) and 0.478-0.491 (ST).
- **Cowling.**
  - The DL tau implied by the printed Qw also reproduces the printed SE (0.2558 vs 0.2551; 0.1057 vs 0.1046).
  - Cowling's "r" column (.82/.76) does not equal tanh(Z) (.804/.753). The Z values are used.
- **Knez.**
  - k is 81 (RT) / 78 (ST): the independent samples in `itt-samples.csv`, all of which Knez pooled. This follows qtpR's definition of `k` (independent samples pooled) and the TPB example (e.g. Sheppard1988 k = 34, not its 87 rows). Knez prints k = 93/87 because it counts dependent rows of one sample separately. With the printed k, qtpR would report Knez's coverage as 81/93 and 78/87 although no member is missing (changed in verification; see `verification_fixes.csv`).
  - The Table 2 "Overall" rows (0.52/0.52) are a fixed-effect combination of the migrant-type subgroups, not the Table 3 estimate.
- **Cutoffs.**
  - Riek: inferred. No dates are printed; the latest asterisked reference is 2005, and 2004 manuscripts were "in preparation". Run sensitivity at 2004 and 2006.
  - Cowling: stated (April 2017). Cowling's `year` is the volume year 2019; the accepted manuscript says "in press" (DOI .../fey062). Crossref (checked 2026-12-06) records online publication on 21 Aug 2019 and print in Sep 2019, but the DOI record was created on 9 Oct 2018, which fits an accepted manuscript online from then. Run sensitivity at year 2018.
  - Knez: stated (1 April 2020). The thesis is dated November 2020.

## Validation (details in validation.md)

- **Knez re-pool.** A DL re-pool of the printed rows reproduces Table 3: RT .553 [.528, .577] vs .55 [.53, .58]; ST .542 [.521, .564] vs .54 [.52, .56]; I2 within 0.04 points. The four subgroup rows are also reproduced.
  - Q is off by about 1.6% because Z is printed to 2 dp, and that rounding is up to one SE for the ESS rows.
  - Using CI-implied N or z-implied variances changes nothing material.
- **Cowling re-pool.** Cowling is reproduced from the three Knez rows; see Membership.
- **Base-R cross-check.** An independent base-R computation (`scripts/validate.R`, output in `scripts/r_check.txt` and quoted in validation.md section 3a) gives the same DL values.
- **File checks.** All schema checks pass.

## Estimand drift between the checkpoints

The three reviews do not estimate the same quantity.

- **Riek2006: all outgroups.** The asterisked papers concern:
  - race (Black/White attitudes, affirmative action), gender, sexual orientation, illness stigma, national and laboratory groups;
  - and, in about 17 of 76 papers by title, migrants.

  Riek also pooled manipulated as well as measured threat, entered non-significant results as r = 0, and counted intergroup-bias (ingroup minus outgroup) measures as attitudes. Scoring Riek on Knez's migrant samples tests whether an all-outgroup estimate (z about .45-.48) forecasts the migrant subdomain. Only 8 of its 38/53 samples per relation are in these data.
- **Cowling2019: refugees and asylum seekers only.** k = 3, of which 2 were unpublished. Its estimates (z 1.11 and 0.98) are about twice Riek's and Knez's. Score it on refugee samples: there are 7 RT and 5 ST published refugee samples after its cutoff. Scoring it on immigrant samples mixes target populations, and Knez's own Table 4 finds refugee effects larger (RT .76 vs .52; ST .70 vs .52).
- **Knez2020: immigrants and refugees.**
  - Refugee rows are 14/93 RT and 13/87 ST.
  - The outcome is a broad "negative attitudes" construct: prejudice, policy endorsement, social distance, behavioural intentions.
  - Knez re-coded threat measures into RT or ST (economic/jobs/safety → RT; culture/identity → ST) and excluded combined RT+ST measures and threat manipulations without a control.
  - Its pooled N is about 92% Knez-computed survey data (below).
- **Shared people.** Knez's supervisor (named in the thesis acknowledgements) is a co-author of Cowling 2019. Two of Cowling's three threat studies are unpublished data sets that reappear in Knez, so the two checkpoints are not independent.

Practical consequences:

- Report results per relation and, for Cowling, within `migrant_type == "Refugee"`.
- Present the Riek-to-Knez comparison as a transfer test from the general to the migrant domain.

## Knez's status and data problems

- **Not peer reviewed.** Knez (2020) is an unpublished BPsychSc (Honours) thesis (Part A, about 4,800 words). It reports 83 records, 93 studies, 237 effects, N = 480,709.
  - The analysis used Comprehensive Meta-Analysis v3 (DL random effects).
  - Knez's extraction sheet recorded correlation coefficients and standardised regression coefficients (pp.15-16), and Table 2 does not mark which was used. Some Z values may come from betas.
  - Z is printed to 2 dp.
- **Knez-computed public data.** 12 RT and 13 ST samples (ESS Rounds 1-9 and DPES 1994/1998/2010/2012) were computed by Knez from public raw data sets (p.17; [Data set] references). The items, weighting and country pooling are not described.
  - These samples carry 91.6% (RT) and 92.9% (ST) of the total N.
  - They are not published samples. They are flagged by `published = FALSE`, `data_source` and `notes`.
  - If they are kept, the ESS rounds released in 2006-2018 count as future samples for Riek (after its cutoff).
- **Heterogeneity depends on the estimator, and this matters for qtpR scoring.**
  - The ESS rows dominate the DL weights, so DL tau is 0.103 (RT) and 0.082 (ST) on all rows.
  - Paule-Mandel on the same rows gives 0.274 and 0.228.
  - DL on published rows only gives 0.291 and 0.228.
  - qtpR's default `tau = "relation"` (DL over all samples) would give about 0.10/0.08, which makes forecasts and the null model far too confident.
  - **Recommended runs:**
    - drop or stratify the computed rows (`subset(samples, published)`);
    - and/or pass `tau = c(RealisticThreat_to_Attitudes = 0.29, SymbolicThreat_to_Attitudes = 0.23)`;
    - with a sensitivity run at the DL values.

  itt-reviews.csv keeps Knez's DL tau because that is what its printed CI reflects.
- **Source anomalies** (kept as printed and noted in `itt-samples.csv`):
  - Caricati et al. 2017: in the RT block, Sample 2's CI implies N ≈ 230 (printed 679); in the ST block, Sample 1's CI implies N ≈ 686 (printed 223). The CMA input apparently reused one N per block.
  - Pattison & Davidson 2019: RT and ST rows are identical, which suggests a duplicated row, and the CI implies N ≈ 214-223 (printed 255).
  - ESS Round 7: RT and ST print the same Z, CI and z with different N.
  - Smaller issues: ESS R5 RT has an asymmetric CI; ESS R2 ST is missing a bracket.

## Using it with qtpR

`vignette("itt", package = "qtpR")` runs the analysis below and explains what it can and cannot show.

```r
ex <- function(f) system.file("extdata", f, package = "qtpR")
s <- qtp_read(ex("itt-samples.csv"), type = "samples")
r <- qtp_read(ex("itt-reviews.csv"), type = "reviews")
m <- qtp_read(ex("itt-membership.csv"), type = "membership")
s$published <- as.logical(s$published)   # qtp_read() keeps non-numeric columns as text
fit <- qtp_reviews(s[s$published, ], r, membership = m,
                   moderators = c("migrant_type", "data_source"))
# Cowling2019: interpret its rows within migrant_type == "Refugee" (by = "migrant_type")
```

On the published samples, the default `tau = "relation"` (DL) gives about 0.29 (RT) and 0.23 (ST), the values recommended above, so `tau` need not be passed. With all samples, pass `tau = c(RealisticThreat_to_Attitudes = 0.29, SymbolicThreat_to_Attitudes = 0.23)`.

Expected holdout sizes under `holdout = "after_cutoff"` (validation.md section 7):

| Review | Relation | All samples | Published only | Published refugee only |
|---|---|---|---|---|
| Riek2006 | RT | 65 | 56 | — |
| Riek2006 | ST | 63 | 54 | — |
| Cowling2019 | RT | 18 | 17 | 7 |
| Cowling2019 | ST | 14 | 13 | 5 |
| Knez2020 | both | 0 (it pooled everything; last checkpoint) | 0 | 0 |

The call above raises five expected issues (checked with the qtpR source on 2026-12-05): the paper-level membership expansion; partial coverage for Riek2006 (8 of 38/53) and, because the computed rows are dropped, for Knez2020 (69 of 81, 65 of 78); Knez2020 differing from the pool of its members by more than 2 published SEs; mancini2018 published after Cowling's cutoff year (it was a manuscript in 2017); and no scorable sample for Knez2020. The Knez discrepancy is expected. Aggregating dependent rows alone moves the DL pool of all samples from 0.553 to 0.580 (RT), because Knez counted the low Doosje, Ramsay & Pang and Alexseev rows several times. Dropping the computed rows moves the published-only pool to 0.608.

## Other caveats

- **Riek membership.** It is paper-level and assumed for both relations, and only 8 of 38 (RT) and 8 of 53 (ST) samples are present. qtpR extrapolates with m/k. Riek's online appendix would give real per-study membership, Ns and values; it was not consulted for this build.
- **Small and noisy future sets.** The future sets for Cowling are small (5-7 refugee samples) and its tau rests on k = 3, so forecast scores will be noisy.
- **Out of scope here.** IA and NS relations exist in Knez (36 and 21 rows) and Riek (k 34 and 31) but were not built.
- **Year conventions.** Year ties at a cutoff (`cutoff_year` status) are excluded by default. Examples: Schweitzer 2005 for Riek; Kang 2017 and Caricati 2017 for Cowling.

## Open problems

1. **Alexseev (2011)**: one survey or three subsamples?
   - Knez's printed N treats the three RT rows as distinct participants.
   - The labels name measures, and this build collapses them (k = 81). Treating them as three samples gives k = 83 RT.
   - Needs the primary paper.
2. **Constantin & Cuadrado (2019) independence** of the target subsamples (Ns 117 and 114) is assumed.
3. **Inclusion of the Knez-computed ESS/DPES rows** and the tau used for scoring. The DL and PM/published-only values differ by a factor of about 3 (point 3 in the Knez section).
4. **Riek's membership** is incomplete and not relation-specific. Its tau and SE are approximations and its cutoff is inferred.
5. **Cowling's year** (2019 vs 2018 advance access), and Mancini's year (2017 manuscript vs 2018 article).
6. **Knez's possible inclusion of standardised betas**, and the Caricati, Pattison and ESS R7 anomalies. These need the primary papers or the thesis data file.
7. **Estimand drift.** Decide whether Riek (all outgroups) should be scored on migrant samples at all, or only reported as a transfer test.
