# Derivation of reviews.csv (estimate, se, tau) for the TPB intention -> behavior checkpoints

All values are on the Fisher z scale. estimate = atanh(printed uncorrected pooled r), except Notani (1998), which prints the mean z itself, and McEachan et al. (2011), which prints no uncorrected overall value (reconstructed below). None of the eight values is artifact-corrected (corrected = FALSE).

## General formulas

Hunter-Schmidt bare-bones reviews (Sheppard 1988, Kim & Hunter 1993b, Randall & Wolff 1994; spec section 3.4 field guide):

- r-bar = sum(N_i r_i) / sum(N_i); observed variance s2_r = sum(N_i (r_i - r-bar)^2) / sum(N_i)
- sampling-error variance s2_e = (1 - r-bar^2)^2 k / sum(N_i) = (1 - r-bar^2)^2 / (N-bar - 1) approximately
- residual SD  SD_res = sqrt(s2_r - s2_e)
- SE_z = (SD_obs / sqrt(k)) / (1 - r-bar^2), with SD_obs = sqrt(s2_r)  (delta method: dz/dr = 1/(1 - r^2))
- tau_z = SD_res / (1 - r-bar^2)
- Kim & Hunter's homogeneity statistic: chi2 = sum(N_i) s2_r / (1 - r-bar^2)^2

Hedges-Olkin fixed-effect reviews that print Q but no N or interval (Ouellette & Wood 1998, Armitage & Conner 2001): equal-n approximation with a proxy n-bar,

- v = 1/(n-bar - 3); tau_z^2 = v (Q/df - 1); SE_z = sqrt(v Q/df / k) = sqrt((v + tau_z^2) / k)

model = "random" for seven rows: their se and tau are random-effects-equivalent values derived here. Notani (1998) is model = "fixed" with a blank tau, because nothing it prints measures the spread of its studies. None of the eight reviews prints an SE.

## Sheppard1988

reviews.csv: estimate 0.590145, se 0.030656, tau 0.272469, k 34, year 1988, cutoff_year 1986

Inputs (journal p. 336): r-bar = .53, k = 87 Table 1 rows, total N = 11,566, "only 9.2 percent" of the observed variance is sampling error, "95 percent confidence limits" .15 to .92.

- sampling-error variance  s2_e = (1 - r^2)^2 k / N = 0.003890
- observed variance  s2_r = s2_e / .092 = 0.042279  (SD_obs = 0.2056)
- residual variance  s2_rho = s2_r - s2_e = 0.038390  (SD_rho = 0.1959; the printed limits imply (.92 - .15)/3.92 = .1964, so the "confidence limits" are r-bar +/- 1.96 SD_rho, a credibility interval)
- estimate z = atanh(.53) = 0.590145
- SE_z = (SD_obs / sqrt(87)) / (1 - r^2) = 0.030656
- tau_z = SD_rho / (1 - r^2) = 0.272469
- k (reviews.csv) = 34: independent samples in this register that Sheppard pooled. The SE uses the review's own k = 87 rows; with k = 34 it would be 0.049038 (rows from one sample are not independent, so the printed analysis understates the SE).
- cutoff_year 1986: no search period is stated; latest included study is Warshaw, Calantone & Joyce, printed (1968) in Table 1 row 38 but 1986 in the reference list (journal p. 343), and 1986 in KH93b and RW94. Without the correction the cutoff would be 1985.

## KimHunter1993b

reviews.csv: estimate 0.497311, se 0.040682, tau 0.266362, k 42, year 1993, cutoff_year 1986

Inputs (Table 3, journal p. 346, BI-B, column "sampling error only"): r-bar = .46, k = 47, N = 10,203, 95% CI .40-.53, corrected SD = .21, homogeneity chi2 = 793.67 (df 46). The artifact-corrected values (.54 and .82) are not used.

- HS homogeneity statistic chi2 = N s2_r / (1 - r^2)^2, so s2_r = chi2 (1 - r^2)^2 / N = 0.048351 (SD_obs = 0.2199)
- s2_e = (1 - r^2)^2 k / N = 0.002863; SD_res from chi2 = 0.2133 (printed .21)
- estimate z = atanh(.46) = 0.497311
- SE_z = (SD_obs / sqrt(47)) / (1 - r^2) = 0.040682  (check: the printed CI .40-.53 implies SE_r of about .033; SD_obs/sqrt(47) = 0.0321)
- tau_z = printed SD .21 / (1 - r^2) = 0.266362  (from the chi2-derived SD_res: 0.270521)
- k (reviews.csv) = 42: samples in this register with pooled_in KimHunter1993b. KH's combined rows for Davidson & Morrison (husbands + wives, N 351) and Oliver & Berger (N 792) are attached to both samples of each paper, so this count is 2 higher than KH's own count of these groups.
- cutoff_year 1986: no search dates; text pp. 338 and 356 say "the latest article included was dated 1986". Table 2 row 85 (Shepherd 1987) is dated 1987 but has no BI-B value, so no pooled intention-behavior sample lies after the cutoff.

## VanDenPutte1993

reviews.csv: estimate 0.725005, se 0.045646, tau 0.340744, k 58, year 1993, cutoff_year 1988

Inputs (Table 3, PDF p. 10 = book p. 18): mean r = .620 (Hedges & Olkin z-average with n - 3 weights, back-transformed), 58 groups, N = 9,740, s.d. = .214, population variance = .044, Q = 1318 (critical chi2 75.6).

Reading of s.d. and population variance: both are on the r scale. With r = .62 and mean n = 167.9, the sampling variance of r is (1 - .62^2)^2/(n - 1) = 0.00227, and .214^2 - that = 0.0435, which reproduces the printed .044. So .214 is the observed SD of r and .044 the estimated variance of population correlations (H&O eq. 29).

- estimate z = atanh(.620) = 0.725005
- SE_z = (.214 / sqrt(58)) / (1 - .62^2) = 0.045646
- tau_z = sqrt(.044) / (1 - .62^2) = 0.340744
- Alternative from Q with equal n = N/k = 167.9: v = 1/(n - 3) = 0.006063, Q/df = 23.123, tau_z = sqrt(v (Q/df - 1)) = 0.3662, SE_z = sqrt(v Q/df / k) = 0.0492. The fixed-effect SE would be 0.0102.
- The synthesis table gave SE ~.029 and tau .21; those are the r-scale values (.214/sqrt(58) = 0.0281; sqrt(.044) = 0.2098) without the (1 - r^2) conversion to z.
- k = 58 as printed ("N of groups"; the thesis counts 150 independent samples over all relations).
- cutoff_year 1988: no search date; the abstract says the samples were "published between 1969 and 1988", the method text says "between 1969 and 1989", and the latest asterisked reference is 1988 (five studies). Use 1989 as a sensitivity value.

## RandallWolff1994

reviews.csv: estimate 0.484700, se 0.025333, tau 0.238245, k 63, year 1994, cutoff_year 1992

Inputs (Table 2, journal p. 412): r-bar = .45, k = 98 rows, N = 26,906 (the Methods text misprints 226 906), total variance = .040, sampling-error variance = .0023, SD = .19, 90% credibility interval .14-.76.

- s2_e computed = (1 - r^2)^2 k / N = 0.002317 (printed .0023)
- estimate z = atanh(.45) = 0.484700
- SE_z = (sqrt(.040) / sqrt(98)) / (1 - r^2) = 0.025333
- tau_z = printed SD .19 / (1 - r^2) = 0.238245  (sqrt(.040 - .0023) = 0.1942 would give 0.243467)
- Re-pooling Table 1 gives total variance .034 rather than .040 (validation.md); with .034 the SE would be 0.023356.
- k (reviews.csv) = 63: samples in this register with pooled_in RandallWolff1994 (98 rows collapse to 63 samples; Warshaw & Davis 1985 rows are attached to both of that paper's samples).
- cutoff_year 1992: computer search "for the years 1983 to 1992" (journal p. 407); latest included study 1992; received September 1992.

## OuelletteWood1998

reviews.csv: estimate 0.604156, se 0.064523, tau 0.272904, k 19, year 1998, cutoff_year 1994

Inputs (Table 1, journal p. 61): r = .54 (intention -> future behavior, bivariate), k = 19 "study outcomes", Q = 307.90 (df 18 assumed = k - 1), N not reported. Method: Fisher z with n - 3 weights, fixed effect.

The review is a fixed-effect (n - 3 weighted) z-average and prints neither N nor an interval, so a random-effects-equivalent SE and tau are approximated with an equal-n proxy: n-bar = mean N of the 12 register samples matched to this review's reference list (219.2; median 134; range 40-665).

- v = 1/(n-bar - 3) = 0.004624; Q/df = 307.9/18 = 17.106
- tau_z = sqrt(v (Q/df - 1)) = 0.272904
- SE_z = sqrt(v Q/df / k) = 0.064523  (= sqrt((v + tau^2)/k); the fixed-effect SE would be 0.0156)
- estimate z = atanh(0.54) = 0.604156 (the printed fixed-effect mean; not re-weighted)
- These values are approximate. Sensitivity to the proxy:

| proxy | n | SE_z | tau_z |
|---|---|---|---|
| median member N | 133.5 | 0.0831 | 0.3513 |
| mean member N | 219.2 | 0.0645 | 0.2729 |
| n = 100 | 100.0 | 0.0963 | 0.4075 |
| n = 300 | 300.0 | 0.0551 | 0.2329 |

- cutoff_year 1994: PsycLIT, Sociofile and Dissertation Abstracts searched to 1994; "articles and manuscripts that appeared in the literature prior to 1995 were included" (journal p. 59); latest asterisked reference 1993. k = 19 as printed (study outcomes, not necessarily independent samples).

## Notani1998

reviews.csv: estimate 0.470000, se 0.012926, tau blank, k 45, year 1998, cutoff_year 1995

Inputs (Table 2, journal p. 259, BI-B): mean weighted z = .47 (Fisher z, inverse-variance weights), printed "95% confidence interval" .17-.77 on the z scale, k = 45 tests; mean observed r = .41 (weighting not stated); median sample size 136 (Table 5 note). N not printed; no heterogeneity statistic for BI-B.

Reading of the interval: it equals .47 +/- 1.96/sqrt(k - 3) = .47 +/- 0.302. A re-extraction of the paper on 2026-12-11 found the same rule in 9 of the 10 relations of Table 2. The interval therefore depends on the number of tests alone. It is not a confidence interval of the mean (which would be about +/- .03 wide with k = 45 and n of about 136), and it does not measure the spread of the studies. It gives no SE and no tau.

The review is an inverse-variance weighted z-average, so the row is entered as a fixed-effect mean: model = "fixed", tau blank. qtp_reviews() then adds the heterogeneity it estimates from the samples to the commitment's uncertainty.

- sampling variance at the median n: 1/(136 - 3) = 0.007519
- SE_z = sqrt(1/(n - 3) / 45) = 1/sqrt(45 x 133) = 0.012926
- This value is approximate: N is not printed, and the median n stands in for all 45 tests. Sensitivity to the proxy:
  - n = 100: SE 0.0151
  - n = 200: SE 0.0106
  - n = 300: SE 0.0086
- estimate = .47 (already on the z scale; tanh(.47) = 0.438). The alternative printed mean observed r = .41 gives z = 0.4356.
- Until 2026-12-11 this row read the interval as mean +/- 1.96 SD of the study z values and derived se 0.022817 and tau 0.126134 from it (model "random"). Because the interval is a function of k, those two values were functions of k and the median n, not of the studies.
- k = 45 as printed (tests; 36 articles).
- cutoff_year 1995: no search date; latest included study is Sahni (1995).

## ArmitageConner2001

reviews.csv: estimate 0.510070, se 0.032019, tau 0.208254, k 48, year 2001, cutoff_year 1997

Inputs (Table 1, journal p. 481): r = .47 (BI-behavior), k = 48 "N of tests" (independent tests), chi2 = 396 (df not printed; 47 assumed), N not reported. Method: Fisher z weighted by N - 3, fixed effect.

The review is a fixed-effect (n - 3 weighted) z-average and prints neither N nor an interval, so a random-effects-equivalent SE and tau are approximated with an equal-n proxy: n-bar = mean N of the 14 register samples matched to this review's reference list (174.2; median 142; range 75-665).

- v = 1/(n-bar - 3) = 0.005841; Q/df = 396.0/47 = 8.426
- tau_z = sqrt(v (Q/df - 1)) = 0.208254
- SE_z = sqrt(v Q/df / k) = 0.032019  (= sqrt((v + tau^2)/k); the fixed-effect SE would be 0.0110)
- estimate z = atanh(0.47) = 0.510070 (the printed fixed-effect mean; not re-weighted)
- These values are approximate. Sensitivity to the proxy:

| proxy | n | SE_z | tau_z |
|---|---|---|---|
| median member N | 142.5 | 0.0355 | 0.2307 |
| mean member N | 174.2 | 0.0320 | 0.2083 |
| n = 100 | 100.0 | 0.0425 | 0.2767 |
| n = 300 | 300.0 | 0.0243 | 0.1581 |

- cutoff_year 1997: "testing the TPB (up to the end of 1997)" (journal p. 479); latest asterisked reference 1997. k = 48 as printed.

## McEachan2011

reviews.csv: estimate 0.422660, se 0.014275, tau 0.211933, k 237, year 2011, cutoff_year 2010

Inputs: Table 1 (p. 11) prints only the artifact-corrected overall value for INT-BR (mean rho .43, SD_rho .19, k = 237 prospective tests, 6.77% of variance due to artifacts). The overall r_c (corrected for sampling error only) is said to be in Supplementary Table 2, which is not in the article. Table 2 (p. 13) prints r_c, rho, k and N for six behavior types:

| type | r_c | rho | k | N |
|---|---|---|---|---|
| Risk | 0.37 | 0.38 | 29 | 13710 |
| Detection | 0.37 | 0.38 | 17 | 8370 |
| Physical activity | 0.45 | 0.48 | 103 | 23376 |
| Dietary | 0.38 | 0.44 | 30 | 9047 |
| Safe sex | 0.34 | 0.37 | 15 | 2605 |
| Abstinence | 0.35 | 0.37 | 13 | 4406 |

- reconstructed uncorrected estimate: r_c = sum(N r_c)/sum(N) = 0.3992 over k = 207 tests and N = 61514; z = 0.422660. (The same weighting of the type rho values gives 0.4257, which reproduces the printed overall rho .43, so the six types are a fair basis.)
- attenuation ratio r_c/rho = 0.9377; tau_r = SD_rho x ratio = .19 x 0.9377 = 0.1782
- mean n = 61514/207 = 297.2; s2_e = (1 - r^2)^2/(n - 1) = 0.002386; s2_obs = tau_r^2 + s2_e = 0.034129
- SE_z = sqrt(s2_obs / 237) / (1 - r^2) = 0.014275
- tau_z = tau_r / (1 - r^2) = 0.211933
- check: the N-weighted variance of the six type means is 0.00166 (SD 0.041), a small part of tau_r^2 = 0.0317.
- k = 237 as printed (tests; 206 papers per p. 7).
- cutoff_year 2010: databases searched to 10 May 2010 (p. 6).

## Domain reviews (domain_reviews.csv; not checkpoints)

Sheeran & Orbell (1998), Cooke & French (2008), Scalco et al. (2017) and Sur et al. (2022) supply later samples. Their pooled values are given in domain_reviews.csv in the reviews.csv layout plus extra columns (stated SE from the printed CI, fixed-effect SE from N, derivation text). They estimate domain-specific means (condom use, screening, organic food, physical activity with disability), not the broad intention-behavior mean of the checkpoints, so they are not added to reviews.csv. Their samples carry the review name in samples.csv column in_domain_review, not in pooled_in, so that pooled_in names only reviews present in reviews.csv.
