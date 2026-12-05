# Validation of the TPB intention -> behaviour register

Each per-study review was re-pooled from its printed rows as extracted (extract/<item>/final/table.csv), before any merging into samples, and compared with the pooled values the review prints. r_N = N-weighted mean r (Hunter-Schmidt); r_zFE = back-transformed fixed-effect mean of Fisher z with n - 3 weights (Hedges-Olkin); r_zRE = DerSimonian-Laird random-effects mean of z. var_obs = N-weighted variance of r; var_e = (1 - r_N^2)^2 k / N; Q uses n - 3 weights on the z scale. Script: scripts/reviews.py (pool()) and scripts/validation.py.

## 1. Re-pooled vs printed

| review (rows used) | k rows | N re-pooled | N printed | r_N | r_zFE | r_zRE | printed pooled r | heterogeneity re-pooled | heterogeneity printed | verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| Sheppard 1988, Table 1 (87 rows) | 87 | 11,558 | 11,566 | 0.535 | 0.582 | 0.582 | .53 (HS, N-weighted) | var_obs 0.0422, sampling share 9.1%, SD_res 0.196; r_N +/- 1.96 SD_res = 0.15 to 0.92 | 9.2% sampling error; limits .15-.92 | reproduced (r .535 -> .53; N short by 8) |
| Kim & Hunter 1993b, Table 2 BI-B (47 rows) | 47 | 10,203 | 10,203 | 0.464 | 0.511 | 0.591 | .46 (HS) | SD_res 0.213; HS chi2 = N var_obs/(1-r^2)^2 = 797.3 | SD .21; chi2 793.67 (df 46); CI .40-.53 | reproduced exactly (N, r, SD; chi2 within 1%) |
| Randall & Wolff 1994, Table 1 (98 rows) | 98 | 26,906 | 26,906 | 0.449 | 0.476 | 0.545 | .45 (HS) | var_obs 0.0338; var_e 0.0023; SD_res 0.177 | total var .040; sampling var .0023; SD .19; 90% cred. .14-.76 | r, N and sampling variance reproduced; total variance not (.034 vs .040) |
| Sheeran & Orbell 1998, Table 1 (34 rows -> 28 hypotheses) | 28 | 2,532 | 2,532 | 0.409 | 0.433 | 0.433 | r+ .44 (z, N-weighted); CI .41-.47 | Q 172.8 (df 27) | chi2(21) = 161.65 | N reproduced exactly; r+ .433 (rounds to .43, printed .44); all 34 rows give r_zFE 0.441 |
| Cooke & French 2008, Table 2 (19 rows) | 19 | 8,148 | 8,148 | 0.391 | 0.422 | 0.440 | r+ .42; CI .40-.44 | Q 709.8 (df 18) | chi2 483.58 | r (z, n-3 weights) and N reproduced; chi2 not |
| Scalco et al. 2017, Table 2 INT-BEH (6 rows) | 6 | 6,223 | 6,223 | 0.606 | 0.626 | 0.552 | .552 (RE); CI .403-.672 | Q 331.70; I2 98.49; DL SE_z 0.1120 | Q 331.87; I2 98.05; CI implies SE_z .0988 | r (DL RE), N and Q reproduced; CI narrower than DL |
| Sur et al. 2022, Table 2 IN-PA (7 rows) | 7 | 1,225 | not printed | 0.424 | 0.459 | 0.424 | .39 (OSMASEM RE); CI .25-.53 | DL tau2_z 0.1290 | tau2 .031 (r scale) | not reproduced by univariate pooling (.42 vs .39); expected, see 2.7 |

## 2. Gaps and their explanation

2.1 **Sheppard 1988, N 11,558 vs 11,566.** The 87 Table 1 rows (both coders agree on every n) sum to 11,558. The 8-respondent gap is either a misprinted n in Table 1 or an arithmetic slip in the text; it changes nothing at three decimals. r_N = 0.5351 rounds to the printed .53, the sampling-error share 9.1% matches the printed 9.2%, and r_N +/- 1.96 SD_res reproduces the printed .15-.92 limits, which shows they are credibility limits (r-bar +/- 1.96 SD_rho), not confidence limits.

2.2 **Kim & Hunter 1993b.** All 47 BI-B rows re-pool to N 10,203, r .464 and SD_res .213, as printed (.46, .21). The chi2 implied by the rows (797.3) is within 1% of the printed 793.67; KH prints several r values to one decimal, which explains the residual difference.

2.3 **Randall & Wolff 1994, total variance .040 vs .034.** The 98 Table 1 rows reproduce N 26,906 exactly, r_N 0.4492 (.45) and the sampling-error variance 0.0023 (.0023), but the N-weighted observed variance is 0.0338, not .040 (the unweighted variance is .036-.037, also not .040). The printed SD .19 is close to sqrt(.040 - .0023) = .194, so Table 2 is internally consistent and the gap lies between Table 1 and Table 2 (possibly a keying difference in the authors' working file; RW also print per-category SDs that do not equal sqrt(total - sampling), as noted by the extraction). reviews.csv uses the printed .040 (SE_z .0253); with .034 the SE would be .0234. The text misprint 'N = 226 906' (journal p. 408) is confirmed as 26,906.

2.4 **Sheeran & Orbell 1998, r+ .44.** Merging the six non-independent pairs (footnotes d and e) and keeping the larger N reproduces k = 28 and N = 2,532 exactly, but the z-average is .433, which rounds to .43. Pooling all 34 printed rows gives r_zFE 0.4407 (.44) with N 2,747; merging pairs with their mean N gives 0.4385. The printed .44 therefore appears to come from a composite that keeps more weight on the merged pairs than 'largest N, mean z' does (SO98 say the dependent measures were 'average-weighted'); the gap is .007 on r. The printed chi2 has df 21, not k - 1 = 27, another sign that the merge used in their test differed from the one described. The 28 register samples follow the merge the text describes (pairs merged, largest N). **Verification pass:** SO98 p. 236 defines the within-sample composite as the N-weighted average Fisher z (Average Z = sum(N z)/sum(N)). With that weighting the six merged samples change (verification_fixes.csv) and the 28 samples re-pool to r+ .441 (printed .44), so the gap is resolved; the numbers above are the pre-fix equal-weight values.

2.5 **Cooke & French 2008.** The printed r+ .42 is reproduced only with Fisher z and n - 3 weights (r_zFE 0.4220); the plain N-weighted mean is 0.3914. N 8,148 is reproduced. The printed chi2 483.58 is not reproduced (Q with n - 3 weights 709.8; HS chi2 416.1); CF08 do not give the formula. Two Table 2 rows (Drossaert et al. 2003; Rutter 2000) average two time points and print a smaller N than Table 1, which may account for part of it.

2.6 **Scalco et al. 2017.** The DL random-effects mean of the six INT-BEH rows is 0.5518 (printed .552) and Q 331.70 (printed 331.87), so the rows are right. The printed CI .403-.672 implies SE_z .0988; DL gives 0.1120 (tau2 0.0737). The authors used the Hedges (1983) / Field & Gillett estimator, whose tau2 differs slightly. domain_reviews.csv keeps the SE from the printed CI and the DL tau.

2.7 **Sur et al. 2022.** The pooled .39 comes from a one-stage MASEM (OSMASEM) that estimates the whole correlation matrix jointly on the r scale from 8 matrices, some with missing cells, so a univariate re-pool of the 7 IN-PA values (r_N 0.424, DL 0.424) need not match. N and k are not printed for the cell; 7 matrices with N 1,225 is a count from Table 2.

2.8 **List-only reviews (Van den Putte 1993, Ouellette & Wood 1998, Notani 1998, Armitage & Conner 2001, McEachan et al. 2011)** print no per-study effects and cannot be re-pooled. Checks done instead: VdP's printed s.d. .214 and population variance .044 are mutually consistent on the r scale for mean n = 168 (derivations.md); Notani's weighted z .47 (r .438) vs printed mean observed r .41 is consistent with a mean of unweighted r below the weighted z mean, as in the other reviews; McEachan's six behaviour-type rho values, N-weighted, reproduce the printed overall rho .43 (.426), which supports the reconstructed uncorrected .399.

## 3. Register checks

- samples.csv: 140 samples, 119 papers. estimate = atanh(r) for every row: yes; se = 1/sqrt(N - 3) for every row: yes.
- sample_id unique: yes; no ";" in sample_id: yes; one year per paper_id: yes.
- Printed rows mapped to a sample (row_to_sample log entries): cf08 19, kh 45, rw 80, scalco17 6, shep 87, so98 34, sur22 7. Every intention-behaviour row of the seven per-study tables is assigned (Sheppard 87, KH 47, RW 98, SO98 34, CF08 19, Scalco 6, Sur 7); rows that report one sample combined with another (KH Davidson & Morrison, KH Oliver & Berger, RW Warshaw & Davis 1985) are attached to both samples for pooled_in only (row_attached_combined in matching_log.csv) and do not enter the value of either.
- Samples printed by two or more reviews: 38. Of these, 15 disagree on r by more than .005 and 9 disagree on N; each is resolved by the canonical-value rule (r_rule and N_rule columns; matching_log.csv kinds canonical_r and canonical_N).

| sample | per-review composite r | canonical r | rule |
|---|---|---|---|
| AjzenFishbein1970 | shep 0.905, kh 0.840, rw 0.850 | 0.85 | rule 3: no agreement, latest review (rw) |
| Ajzen1971 | shep 0.800, rw 0.820 | 0.82 | rule 3: no agreement, latest review (rw) |
| AjzenFishbein1974 | shep 0.486, kh 0.690, rw 0.486 | 0.485812 | rule 2: shep+rw agree |
| PomazalJaccard1976 | shep 0.460, kh 0.590, rw 0.460 | 0.46 | rule 2: shep+rw agree |
| ZuckermanReis1978 | shep 0.400, kh 0.450, rw 0.400 | 0.4 | rule 2: shep+rw agree |
| DavidsonJaccard1979 | shep 0.610, kh 0.610, rw 0.751 | 0.610445 | rule 2: shep+kh agree |
| OliverBerger1979_n469 | shep 0.320, rw 0.330 | 0.33 | rule 3: no agreement, latest review (rw) |
| SejwaczEtAl1980 | shep 0.431, rw 0.515 | 0.515158 | rule 3: no agreement, latest review (rw) |
| AjzenEtAl1982 | shep 0.710, kh 0.653, rw 0.710 | 0.710143 | rule 2: shep+rw agree |
| DavidsonMorrison1983_husbands | shep 0.816, rw 0.810 | 0.81 | rule 3: no agreement, latest review (rw) |
| DavidsonMorrison1983_wives | shep 0.847, rw 0.890 | 0.89 | rule 3: no agreement, latest review (rw) |
| LaRocco1983 | kh 0.340, rw 0.410 | 0.41 | rule 3: no agreement, latest review (rw) |
| Loken1983 | shep 0.580, kh 0.610, rw 0.570 | 0.57 | rule 3: no agreement, latest review (rw) |
| Fisher1984 | shep 0.440, kh 0.440, rw 0.440, so98 0.550 | 0.44 | rule 2: shep+kh+rw agree |
| AjzenMadden1986_study2 | kh 0.260, rw 0.327 | 0.326543 | rule 3: no agreement, latest review (rw) |

| sample | per-review N | canonical N | rule |
|---|---|---|---|
| FishbeinCoombs1974 | shep 300, rw 318 | 318 | rule 3: no agreement, latest review (rw) |
| BowmanFishbein1978 | shep 72, kh 77, rw 72 | 72 | rule 2: shep+rw agree |
| DavidsonJaccard1979 | shep 242;242, kh 244;244, rw 244;242 | 244 | rule 2: kh+rw agree |
| SmetanaAdler1980 | shep 136, kh 136, rw 50 | 136 | rule 2: shep+kh agree |
| HomHulin1981 | shep 236, rw 249 | 249 | rule 3: no agreement, latest review (rw) |
| BrinbergDurand1983 | shep 104, kh 154, rw 104 | 104 | rule 2: shep+rw agree |
| Loken1983 | shep 56, kh 53, rw 53 | 53 | rule 2: kh+rw agree |
| Fisher1984 | shep 44, kh 96, rw 44, so98 44 | 44 | rule 2: shep+rw+so98 agree |
| WarshawEtAl1986 | shep 750, kh 758, rw 758 | 758 | rule 2: kh+rw agree |

