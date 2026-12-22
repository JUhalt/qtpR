"""Step 3-5: reviews.csv, domain_reviews.csv, derivations.md, validation.md, matching_log.csv, counts.

Run after build.py:  python -I reviews.py
"""
import csv, json, math, os, sys, statistics
from collections import OrderedDict, defaultdict, Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from load_rows import load, rd, EX  # noqa: E402

OUT = 'chain/build/tpb'  # relative to the scratch folder of the original run; adjust before running
REL = 'Int_to_Beh'
sys.stdout.reconfigure(encoding='utf-8')

S = rd(f'{OUT}/samples.csv')
M = rd(f'{OUT}/membership.csv')
by_id = {s['sample_id']: s for s in S}
by_paper = defaultdict(list)
for s in S:
    by_paper[s['paper_id']].append(s)

members = defaultdict(set)          # review_id -> sample_ids (pooled_in + membership expansion)
for s in S:
    for p in s['pooled_in'].split(';'):
        if p:
            members[p].add(s['sample_id'])
for m in M:
    if m['sample_id']:
        members[m['review_id']].add(m['sample_id'])
    else:
        for s in by_paper[m['paper_id']]:
            members[m['review_id']].add(s['sample_id'])


def f4(x, d=4):
    return '' if x is None else f'{x:.{d}f}'


def z(r):
    return math.atanh(r)


def se_from_ci_z(lo, hi, scale='r'):
    if scale == 'r':
        return (z(hi) - z(lo)) / (2 * 1.959964)
    return (hi - lo) / (2 * 1.959964)


DER = []   # (review_id, markdown block)


# ------------------------------------------------------------------ checkpoint derivations
def hs(rbar, k, sum_n, var_obs, sd_res_printed=None):
    """Hunter-Schmidt bare-bones -> (se_z, tau_z, details)."""
    a = 1 - rbar ** 2
    var_e = a ** 2 * k / sum_n
    var_res = max(var_obs - var_e, 0.0)
    se_z = math.sqrt(var_obs / k) / a
    sd_res = sd_res_printed if sd_res_printed is not None else math.sqrt(var_res)
    tau_z = sd_res / a
    return se_z, tau_z, dict(a=a, var_e=var_e, var_obs=var_obs, var_res=var_res,
                             sd_obs=math.sqrt(var_obs), sd_res_computed=math.sqrt(var_res), sd_res_used=sd_res)


def fe_q_to_re(k, Q, nbar, df=None):
    """Fixed-effect z review with Q but no N: approximate equal-n random-effects SE and tau."""
    df = df or (k - 1)
    v = 1.0 / (nbar - 3)
    H2 = Q / df
    tau2 = max(v * (H2 - 1), 0.0)
    se = math.sqrt(v * H2 / k)
    return se, math.sqrt(tau2), dict(v=v, H2=H2, tau2=tau2, se_fe=math.sqrt(v / k))


reviews = []

# Sheppard 1988 ---------------------------------------------------------------------------
r, k, N = 0.53, 87, 11566
a = 1 - r * r
var_e = a ** 2 * k / N
var_obs = var_e / 0.092
se, tau, d = hs(r, k, N, var_obs)
k_ind = len(members['Sheppard1988'])
reviews.append(OrderedDict(review_id='Sheppard1988', relation=REL, year=1988, cutoff_year=1986, estimate=z(r), se=se, tau=tau,
                           k=k_ind, model='random', kind='review', corrected='FALSE', metric='fisher_z',
                           label=f'Sheppard, Hartwick & Warshaw (1988) JCR 15:325-343, p.336: HS bare-bones r=.53 (87 Table 1 rows, N 11,566; 9.2% sampling error; limits .15-.92). '
                                 f'SE/tau derived (see derivations.md). k = {k_ind} independent samples in samples.csv (review counts 87 rows). '
                                 'No search date; cutoff = latest included study (Warshaw, Calantone & Joyce 1986, printed 1968 in Table 1).'))
DER.append(('Sheppard1988', f"""Inputs (journal p. 336): r-bar = .53, k = 87 Table 1 rows, total N = 11,566, "only 9.2 percent" of the observed variance is sampling error, "95 percent confidence limits" .15 to .92.

- sampling-error variance  s2_e = (1 - r^2)^2 k / N = {var_e:.6f}
- observed variance  s2_r = s2_e / .092 = {var_obs:.6f}  (SD_obs = {d['sd_obs']:.4f})
- residual variance  s2_rho = s2_r - s2_e = {d['var_res']:.6f}  (SD_rho = {d['sd_res_computed']:.4f}; the printed limits imply (.92 - .15)/3.92 = .1964, so the "confidence limits" are r-bar +/- 1.96 SD_rho, a credibility interval)
- estimate z = atanh(.53) = {z(r):.6f}
- SE_z = (SD_obs / sqrt(87)) / (1 - r^2) = {se:.6f}
- tau_z = SD_rho / (1 - r^2) = {tau:.6f}
- k (reviews.csv) = {k_ind}: independent samples in this register that Sheppard pooled. The SE uses the review's own k = 87 rows; with k = {k_ind} it would be {math.sqrt(var_obs / k_ind) / a:.6f} (rows from one sample are not independent, so the printed analysis understates the SE).
- cutoff_year 1986: no search period is stated; latest included study is Warshaw, Calantone & Joyce, printed (1968) in Table 1 row 38 but 1986 in the reference list (journal p. 343), and 1986 in KH93b and RW94. Without the correction the cutoff would be 1985.
"""))

# Kim & Hunter 1993b ----------------------------------------------------------------------
r, k, N, chi2, sd_p = 0.46, 47, 10203, 793.67, 0.21
a = 1 - r * r
var_obs = chi2 * a ** 2 / N
se, tau, d = hs(r, k, N, var_obs, sd_res_printed=sd_p)
k_ind = len(members['KimHunter1993b'])
tau_alt = d['sd_res_computed'] / a
reviews.append(OrderedDict(review_id='KimHunter1993b', relation=REL, year=1993, cutoff_year=1986, estimate=z(r), se=se, tau=tau,
                           k=k_ind, model='random', kind='review', corrected='FALSE', metric='fisher_z',
                           label=f'Kim & Hunter (1993b) Communication Research 20:331-364, Table 3 p.346, BI-B "sampling error only" column: r=.46, k=47, N 10,203, CI .40-.53, SD .21, chi2 793.67 (df 46). '
                                 f'Uncorrected value used (corrected .54/.82 not used). SE/tau derived. k = {k_ind} samples in samples.csv. Cutoff: text says latest included article 1986.'))
DER.append(('KimHunter1993b', f"""Inputs (Table 3, journal p. 346, BI-B, column "sampling error only"): r-bar = .46, k = 47, N = 10,203, 95% CI .40-.53, corrected SD = .21, homogeneity chi2 = 793.67 (df 46). The artefact-corrected values (.54 and .82) are not used.

- HS homogeneity statistic chi2 = N s2_r / (1 - r^2)^2, so s2_r = chi2 (1 - r^2)^2 / N = {var_obs:.6f} (SD_obs = {d['sd_obs']:.4f})
- s2_e = (1 - r^2)^2 k / N = {d['var_e']:.6f}; SD_res from chi2 = {d['sd_res_computed']:.4f} (printed .21)
- estimate z = atanh(.46) = {z(r):.6f}
- SE_z = (SD_obs / sqrt(47)) / (1 - r^2) = {se:.6f}  (check: the printed CI .40-.53 implies SE_r of about .033; SD_obs/sqrt(47) = {d['sd_obs'] / math.sqrt(47):.4f})
- tau_z = printed SD .21 / (1 - r^2) = {tau:.6f}  (from the chi2-derived SD_res: {tau_alt:.6f})
- k (reviews.csv) = {k_ind}: samples in this register with pooled_in KimHunter1993b. KH's combined rows for Davidson & Morrison (husbands + wives, N 351) and Oliver & Berger (N 792) are attached to both samples of each paper, so this count is 2 higher than KH's own count of these groups.
- cutoff_year 1986: no search dates; text pp. 338 and 356 say "the latest article included was dated 1986". Table 2 row 85 (Shepherd 1987) is dated 1987 but has no BI-B value, so no pooled intention-behaviour sample lies after the cutoff.
"""))

# Van den Putte 1993 ----------------------------------------------------------------------
r, k, N, sd_obs, popvar, Q = 0.620, 58, 9740, 0.214, 0.044, 1318.0
a = 1 - r * r
se = (sd_obs / math.sqrt(k)) / a
tau = math.sqrt(popvar) / a
nbar = N / k
se_q, tau_q, dq = fe_q_to_re(k, Q, nbar)
reviews.append(OrderedDict(review_id='VanDenPutte1993', relation=REL, year=1993, cutoff_year=1988, estimate=z(r), se=se, tau=tau,
                           k=58, model='random', kind='review', corrected='FALSE', metric='fisher_z',
                           label='Van den Putte (1993) PhD thesis, Univ. of Amsterdam, ch. 2, Table 3 p.10 (book p.18): Hedges-Olkin fixed-effect z mean r=.620, 58 groups, N 9,740, s.d. .214, population variance .044, Q 1318. '
                                 'No per-study effects: membership is paper level from the asterisked references. SE/tau derived (r-scale s.d. and population variance; see derivations.md). Cutoff 1988 (abstract: published 1969-1988; method text says 1989).'))
DER.append(('VanDenPutte1993', f"""Inputs (Table 3, PDF p. 10 = book p. 18): mean r = .620 (Hedges & Olkin z-average with n - 3 weights, back-transformed), 58 groups, N = 9,740, s.d. = .214, population variance = .044, Q = 1318 (critical chi2 75.6).

Reading of s.d. and population variance: both are on the r scale. With r = .62 and mean n = {nbar:.1f}, the sampling variance of r is (1 - .62^2)^2/(n - 1) = {(a ** 2) / (nbar - 1):.5f}, and .214^2 - that = {sd_obs ** 2 - (a ** 2) / (nbar - 1):.4f}, which reproduces the printed .044. So .214 is the observed SD of r and .044 the estimated variance of population correlations (H&O eq. 29).

- estimate z = atanh(.620) = {z(r):.6f}
- SE_z = (.214 / sqrt(58)) / (1 - .62^2) = {se:.6f}
- tau_z = sqrt(.044) / (1 - .62^2) = {tau:.6f}
- Alternative from Q with equal n = N/k = {nbar:.1f}: v = 1/(n - 3) = {dq['v']:.6f}, Q/df = {dq['H2']:.3f}, tau_z = sqrt(v (Q/df - 1)) = {tau_q:.4f}, SE_z = sqrt(v Q/df / k) = {se_q:.4f}. The fixed-effect SE would be {dq['se_fe']:.4f}.
- The synthesis table gave SE ~.029 and tau .21; those are the r-scale values (.214/sqrt(58) = {sd_obs / math.sqrt(58):.4f}; sqrt(.044) = {math.sqrt(popvar):.4f}) without the (1 - r^2) conversion to z.
- k = 58 as printed ("N of groups"; the thesis counts 150 independent samples over all relations).
- cutoff_year 1988: no search date; the abstract says the samples were "published between 1969 and 1988", the method text says "between 1969 and 1989", and the latest asterisked reference is 1988 (five studies). Use 1989 as a sensitivity value.
"""))

# Randall & Wolff 1994 --------------------------------------------------------------------
r, k, N, var_obs, var_e_p, sd_p = 0.45, 98, 26906, 0.040, 0.0023, 0.19
se, tau, d = hs(r, k, N, var_obs, sd_res_printed=sd_p)
k_ind = len(members['RandallWolff1994'])
reviews.append(OrderedDict(review_id='RandallWolff1994', relation=REL, year=1994, cutoff_year=1992, estimate=z(r), se=se, tau=tau,
                           k=k_ind, model='random', kind='review', corrected='FALSE', metric='fisher_z',
                           label=f'Randall & Wolff (1994) BJSP 33:405-418, Table 2 p.412: HS bare-bones r=.45, k=98 rows, N 26,906, total variance .040, sampling variance .0023, SD .19, 90% credibility .14-.76. '
                                 f'SE/tau derived. k = {k_ind} samples in samples.csv. Cutoff: computer search 1983-1992.'))
DER.append(('RandallWolff1994', f"""Inputs (Table 2, journal p. 412): r-bar = .45, k = 98 rows, N = 26,906 (the Methods text misprints 226 906), total variance = .040, sampling-error variance = .0023, SD = .19, 90% credibility interval .14-.76.

- s2_e computed = (1 - r^2)^2 k / N = {d['var_e']:.6f} (printed .0023)
- estimate z = atanh(.45) = {z(r):.6f}
- SE_z = (sqrt(.040) / sqrt(98)) / (1 - r^2) = {se:.6f}
- tau_z = printed SD .19 / (1 - r^2) = {tau:.6f}  (sqrt(.040 - .0023) = {math.sqrt(.040 - .0023):.4f} would give {math.sqrt(.040 - .0023) / d['a']:.6f})
- Re-pooling Table 1 gives total variance .034 rather than .040 (validation.md); with .034 the SE would be {math.sqrt(.034 / 98) / d['a']:.6f}.
- k (reviews.csv) = {k_ind}: samples in this register with pooled_in RandallWolff1994 (98 rows collapse to {k_ind} samples; Warshaw & Davis 1985 rows are attached to both of that paper's samples).
- cutoff_year 1992: computer search "for the years 1983 to 1992" (journal p. 407); latest included study 1992; received September 1992.
"""))


# Fixed-effect list reviews without N: proxy n from matched members ------------------------
def member_ns(rid):
    return sorted(int(by_id[s]['N']) for s in members[rid])


def fe_review(rid, r, k, Q, df, pub, cutoff, label, inputs, cutnote):
    ns = member_ns(rid)
    nbar = statistics.mean(ns)
    nmed = statistics.median(ns)
    se, tau, dd = fe_q_to_re(k, Q, nbar, df)
    sens = []
    for lab, nb in [('median member N', nmed), ('mean member N', nbar), ('n = 100', 100.0), ('n = 300', 300.0)]:
        s2, t2, _ = fe_q_to_re(k, Q, nb, df)
        sens.append(f'| {lab} | {nb:.1f} | {s2:.4f} | {t2:.4f} |')
    reviews.append(OrderedDict(review_id=rid, relation=REL, year=pub, cutoff_year=cutoff, estimate=z(r), se=se, tau=tau,
                               k=k, model='random', kind='review', corrected='FALSE', metric='fisher_z', label=label))
    DER.append((rid, f"""{inputs}

The review is a fixed-effect (n - 3 weighted) z-average and prints neither N nor an interval, so a random-effects-equivalent SE and tau are approximated with an equal-n proxy: n-bar = mean N of the {len(ns)} register samples matched to this review's reference list ({nbar:.1f}; median {nmed:.0f}; range {ns[0]}-{ns[-1]}).

- v = 1/(n-bar - 3) = {dd['v']:.6f}; Q/df = {Q}/{df} = {dd['H2']:.3f}
- tau_z = sqrt(v (Q/df - 1)) = {tau:.6f}
- SE_z = sqrt(v Q/df / k) = {se:.6f}  (= sqrt((v + tau^2)/k); the fixed-effect SE would be {dd['se_fe']:.4f})
- estimate z = atanh({r}) = {z(r):.6f} (the printed fixed-effect mean; not re-weighted)
- These values are approximate. Sensitivity to the proxy:

| proxy | n | SE_z | tau_z |
|---|---|---|---|
""" + '\n'.join(sens) + f"""

- {cutnote}
"""))
    return nbar


nb_ow = fe_review('OuelletteWood1998', 0.54, 19, 307.90, 18, 1998, 1994,
                  'Ouellette & Wood (1998) Psychol Bull 124:54-74, Table 1 p.61: fixed-effect z mean r=.54 (intention -> future behaviour), k=19 study outcomes, Q=307.90; N not printed. '
                  'Membership paper level from asterisked references. SE/tau approximate (equal-n proxy from matched members; see derivations.md). Cutoff: databases searched to 1994.',
                  'Inputs (Table 1, journal p. 61): r = .54 (intention -> future behaviour, bivariate), k = 19 "study outcomes", Q = 307.90 (df 18 assumed = k - 1), N not reported. Method: Fisher z with n - 3 weights, fixed effect.',
                  'cutoff_year 1994: PsycLIT, Sociofile and Dissertation Abstracts searched to 1994; "articles and manuscripts that appeared in the literature prior to 1995 were included" (journal p. 59); latest asterisked reference 1993. k = 19 as printed (study outcomes, not necessarily independent samples).')
nb_ac = fe_review('ArmitageConner2001', 0.47, 48, 396.0, 47, 2001, 1997,
                  'Armitage & Conner (2001) BJSP 40:471-499, Table 1 p.481: fixed-effect (N-3 weighted) z mean r=.47, k=48 independent tests, chi2=396 (df not printed); N not printed. '
                  'Membership paper level from asterisked references. SE/tau approximate (equal-n proxy; see derivations.md). Cutoff: published up to end of 1997.',
                  'Inputs (Table 1, journal p. 481): r = .47 (BI-behaviour), k = 48 "N of tests" (independent tests), chi2 = 396 (df not printed; 47 assumed), N not reported. Method: Fisher z weighted by N - 3, fixed effect.',
                  'cutoff_year 1997: "testing the TPB (up to the end of 1997)" (journal p. 479); latest asterisked reference 1997. k = 48 as printed.')

# Notani 1998 -----------------------------------------------------------------------------
zbar, lo, hi, k, nmed = 0.47, 0.17, 0.77, 45, 136
v_med = 1 / (nmed - 3)
se = math.sqrt(v_med / k)          # fixed-effect SE at the median n (approximate); no tau is derivable
sd_old = (hi - lo) / 2 / 1.959964  # the reading used until 2026-12-11, kept for the record below
reviews.append(OrderedDict(review_id='Notani1998', relation=REL, year=1998, cutoff_year=1995, estimate=zbar, se=se, tau=None,
                           k=45, model='fixed', kind='review', corrected='FALSE', metric='fisher_z',
                           label='Notani (1998) J Consumer Psychol 7:247-271, Table 2 p.259: inverse-variance weighted mean z=.47 for BI-B, "95% CI" .17-.77, k=45 tests (mean observed r .41); median n 136. '
                                 'The printed interval equals z +/- 1.96/sqrt(k-3), which depends on k alone, so it gives neither an SE nor a tau. Entered as a fixed-effect mean: SE approximate, 1/sqrt(k(n-3)) at the median n (see derivations.md); tau blank. Membership paper level. No search date; cutoff = latest included study 1995.'))
DER.append(('Notani1998', f"""Inputs (Table 2, journal p. 259, BI-B): mean weighted z = .47 (Fisher z, inverse-variance weights), printed "95% confidence interval" .17-.77 on the z scale, k = 45 tests; mean observed r = .41 (weighting not stated); median sample size 136 (Table 5 note). N not printed; no heterogeneity statistic for BI-B.

Reading of the interval: it equals .47 +/- 1.96/sqrt(k - 3) = .47 +/- {1.959964 / math.sqrt(k - 3):.3f}. A re-extraction of the paper on 2026-12-11 found the same rule in 9 of the 10 relations of Table 2. The interval therefore depends on the number of tests alone. It is not a confidence interval of the mean (which would be about +/- .03 wide with k = 45 and n of about 136), and it does not measure the spread of the studies. It gives no SE and no tau.

The review is an inverse-variance weighted z-average, so the row is entered as a fixed-effect mean: model = "fixed", tau blank. qtp_reviews() then adds the heterogeneity it estimates from the samples to the commitment's uncertainty.

- sampling variance at the median n: 1/(136 - 3) = {v_med:.6f}
- SE_z = sqrt(1/(n - 3) / 45) = 1/sqrt(45 x 133) = {se:.6f}
- This value is approximate: N is not printed, and the median n stands in for all 45 tests. Sensitivity to the proxy:
  - n = 100: SE {math.sqrt(1 / 97 / k):.4f}
  - n = 200: SE {math.sqrt(1 / 197 / k):.4f}
  - n = 300: SE {math.sqrt(1 / 297 / k):.4f}
- estimate = .47 (already on the z scale; tanh(.47) = {math.tanh(zbar):.3f}). The alternative printed mean observed r = .41 gives z = {z(0.41):.4f}.
- Until 2026-12-11 this row read the interval as mean +/- 1.96 SD of the study z values and derived se {sd_old / math.sqrt(k):.6f} and tau {math.sqrt(max(sd_old ** 2 - v_med, 0)):.6f} from it (model "random"). Because the interval is a function of k, those two values were functions of k and the median n, not of the studies.
- k = 45 as printed (tests; 36 articles).
- cutoff_year 1995: no search date; latest included study is Sahni (1995).
"""))

# McEachan 2011 ---------------------------------------------------------------------------
types = [('Risk', .37, .38, 29, 13710), ('Detection', .37, .38, 17, 8370), ('Physical activity', .45, .48, 103, 23376),
         ('Dietary', .38, .44, 30, 9047), ('Safe sex', .34, .37, 15, 2605), ('Abstinence', .35, .37, 13, 4406)]
sN = sum(t[4] for t in types)
sk = sum(t[3] for t in types)
rc = sum(t[1] * t[4] for t in types) / sN
rho_w = sum(t[2] * t[4] for t in types) / sN
ratio = rc / rho_w
sd_rho = 0.19
tau_r = sd_rho * ratio
nbar = sN / sk
a = 1 - rc * rc
var_e = a ** 2 / (nbar - 1)
var_obs = tau_r ** 2 + var_e
k_all = 237
se = math.sqrt(var_obs / k_all) / a
tau = tau_r / a
between = sum(t[4] * (t[1] - rc) ** 2 for t in types) / sN
reviews.append(OrderedDict(review_id='McEachan2011', relation=REL, year=2011, cutoff_year=2010, estimate=z(rc), se=se, tau=tau,
                           k=237, model='random', kind='review', corrected='FALSE', metric='fisher_z',
                           label=f'McEachan, Conner, Taylor & Lawton (2011) Health Psychol Rev 5:97-144: overall uncorrected r_c for INT-BR is NOT printed (supplementary table); estimate reconstructed = N-weighted mean of the six Table 2 behaviour-type r_c values (r={rc:.3f}, k 207 of 237 tests, N 61,514). '
                                 'tau from printed SD_rho .19 scaled by r_c/rho; SE derived (see derivations.md). Corrected rho .43 not used. Membership paper level. Search to 10 May 2010.'))
DER.append(('McEachan2011', f"""Inputs: Table 1 (p. 11) prints only the artefact-corrected overall value for INT-BR (mean rho .43, SD_rho .19, k = 237 prospective tests, 6.77% of variance due to artefacts). The overall r_c (corrected for sampling error only) is said to be in Supplementary Table 2, which is not in the article. Table 2 (p. 13) prints r_c, rho, k and N for six behaviour types:

| type | r_c | rho | k | N |
|---|---|---|---|---|
""" + '\n'.join(f'| {t[0]} | {t[1]:.2f} | {t[2]:.2f} | {t[3]} | {t[4]} |' for t in types) + f"""

- reconstructed uncorrected estimate: r_c = sum(N r_c)/sum(N) = {rc:.4f} over k = {sk} tests and N = {sN}; z = {z(rc):.6f}. (The same weighting of the type rho values gives {rho_w:.4f}, which reproduces the printed overall rho .43, so the six types are a fair basis.)
- attenuation ratio r_c/rho = {ratio:.4f}; tau_r = SD_rho x ratio = .19 x {ratio:.4f} = {tau_r:.4f}
- mean n = {sN}/{sk} = {nbar:.1f}; s2_e = (1 - r^2)^2/(n - 1) = {var_e:.6f}; s2_obs = tau_r^2 + s2_e = {var_obs:.6f}
- SE_z = sqrt(s2_obs / 237) / (1 - r^2) = {se:.6f}
- tau_z = tau_r / (1 - r^2) = {tau:.6f}
- check: the N-weighted variance of the six type means is {between:.5f} (SD {math.sqrt(between):.3f}), a small part of tau_r^2 = {tau_r ** 2:.4f}.
- k = 237 as printed (tests; 206 papers per p. 7).
- cutoff_year 2010: databases searched to 10 May 2010 (p. 6).
"""))

for rv in reviews:
    for c in ('estimate', 'se', 'tau'):
        if rv[c] is not None:          # Notani (1998) has no tau
            rv[c] = round(rv[c], 6)

# ------------------------------------------------------------------ domain reviews (not checkpoints)
rows_all = load()
src_rows = defaultdict(list)
for x in rows_all:
    src_rows[x['src']].append(x)


def pool(rs):
    """rs: list of (r, N). Returns dict with HS and z-scale fixed/DL random summaries."""
    k = len(rs)
    sN = sum(n for _, n in rs)
    rbar = sum(r * n for r, n in rs) / sN
    var_obs = sum(n * (r - rbar) ** 2 for r, n in rs) / sN
    a = 1 - rbar ** 2
    var_e = a ** 2 * k / sN
    zs = [(z(r), n - 3) for r, n in rs]
    W = sum(w for _, w in zs)
    zfe = sum(zz * w for zz, w in zs) / W
    Q = sum(w * (zz - zfe) ** 2 for zz, w in zs)
    C = W - sum(w * w for _, w in zs) / W
    tau2 = max((Q - (k - 1)) / C, 0) if k > 1 else 0
    wr = [(zz, 1 / (1 / w + tau2)) for zz, w in zs]
    Wr = sum(w for _, w in wr)
    zre = sum(zz * w for zz, w in wr) / Wr
    I2 = max((Q - (k - 1)) / Q, 0) if Q > 0 else 0
    rN = sum(z(r) * n for r, n in rs) / sN
    return dict(k=k, N=sN, rbar=rbar, var_obs=var_obs, var_e=var_e, pct_e=100 * var_e / var_obs if var_obs > 0 else None,
                sd_res=math.sqrt(max(var_obs - var_e, 0)), zfe=zfe, rfe=math.tanh(zfe), se_fe=1 / math.sqrt(W), Q=Q, I2=I2,
                tau2_dl=tau2, zre=zre, rre=math.tanh(zre), se_re=1 / math.sqrt(Wr), zN=rN, rzN=math.tanh(rN),
                runw=sum(r for r, _ in rs) / k)


# SO98: 28 hypotheses (non-independent pairs merged: z-average r, largest N)
so = sorted(src_rows['so98'], key=lambda x: x['src_row'])
merge_groups = [(9, 10), (15, 16), (20, 21), (22, 23), (24, 25), (26, 27)]
inpair = {i for g in merge_groups for i in g}
so28 = [(x['r'], x['N']) for x in so if x['src_row'] not in inpair]
so28_mean = list(so28)
for g in merge_groups:
    xs = [x for x in so if x['src_row'] in g]
    zr = math.tanh(sum(z(x['r']) for x in xs) / len(xs))
    so28.append((zr, max(x['N'] for x in xs)))
    so28_mean.append((zr, round(statistics.mean(x['N'] for x in xs))))
VAL = OrderedDict()
VAL['shep'] = pool([(x['r'], x['N']) for x in src_rows['shep']])
VAL['kh'] = pool([(x['r'], x['N']) for x in src_rows['kh']])
VAL['rw'] = pool([(x['r'], x['N']) for x in src_rows['rw']])
VAL['so98_rows'] = pool([(x['r'], x['N']) for x in so])
VAL['so98_28'] = pool(so28)
VAL['so98_28_meanN'] = pool(so28_mean)
VAL['cf08'] = pool([(x['r'], x['N']) for x in src_rows['cf08']])
VAL['scalco17'] = pool([(x['r'], x['N']) for x in src_rows['scalco17']])
VAL['sur22'] = pool([(x['r'], x['N']) for x in src_rows['sur22']])

dom = []
# SO98
r, k, N, lo, hi, Q = 0.44, 28, 2532, 0.41, 0.47, 161.65
v = k / (N - 3 * k)
se_ci = se_from_ci_z(lo, hi)
se_re, tau_re, dd = fe_q_to_re(k, Q, N / k, df=k - 1)
se_re21, tau_re21, _ = fe_q_to_re(k, Q, N / k, df=21)
dom.append(OrderedDict(review_id='SheeranOrbell1998', relation=REL, year=1998, cutoff_year=1997, estimate=round(z(r), 6), se=round(se_re, 6), tau=round(tau_re, 6), k=28,
                       model='random', kind='review', corrected='FALSE', metric='fisher_z',
                       label='Sheeran & Orbell (1998) BJSP 37:231-250, p.241: r+=.44, k=28 hypotheses, N 2532, 95% CI .41-.47, chi2(21)=161.65. Condom use only.',
                       domain='sexual_reproductive (condom use)', r_printed='.44', N_printed='2532', ci_printed='.41-.47 (95% CI, fixed effect)', se_from_ci=round(se_ci, 6),
                       se_fixed_from_N=round(1 / math.sqrt(N - 3 * k), 6),
                       derivation=f'Fixed-effect review. se/tau = equal-n random-effects approximation from chi2 with df = k-1 = 27 and n = N/k = {N / k:.1f}: v = 1/(n-3), tau = sqrt(v(Q/df-1)), se = sqrt(v Q/df / k). With the printed df 21: se {se_re21:.4f}, tau {tau_re21:.4f}. se_from_ci is the stated (fixed-effect) SE.',
                       n_samples_in_register=len([s for s in S if 'SheeranOrbell1998' in s['in_domain_review']]),
                       search='January 1981 to May 1997 (time of writing); latest included study 1996',
                       notes='Printed df 21 although k = 28. Two unpublished samples (Morrison 1993; Rye 1995) are included (published = FALSE in samples.csv).'))
# CF08
r, k, N, lo, hi, Q = 0.42, 19, 8148, 0.40, 0.44, 483.58
se_ci = se_from_ci_z(lo, hi)
se_re, tau_re, dd = fe_q_to_re(k, Q, N / k)
dom.append(OrderedDict(review_id='CookeFrench2008', relation=REL, year=2008, cutoff_year=2006, estimate=round(z(r), 6), se=round(se_re, 6), tau=round(tau_re, 6), k=19,
                       model='random', kind='review', corrected='FALSE', metric='fisher_z',
                       label='Cooke & French (2008) Psychology & Health 23:745-765, Table 3: r+=.42, k=19, N 8148, 95% CI .40-.44, chi2=483.58. Screening attendance only.',
                       domain='health_screening', r_printed='.42', N_printed='8148', ci_printed='.40-.44 (95% CI, fixed effect)', se_from_ci=round(se_ci, 6),
                       se_fixed_from_N=round(1 / math.sqrt(N - 3 * k), 6),
                       derivation=f'Fixed-effect review. se/tau = equal-n random-effects approximation from chi2 (df 18) with n = N/k = {N / k:.1f}. se_from_ci is the stated (fixed-effect) SE.',
                       n_samples_in_register=len([s for s in S if 'CookeFrench2008' in s['in_domain_review']]),
                       search='January 1981 to July 2006 (time of writing); latest included study 2006',
                       notes='Printed r+ reproduces with Fisher z and n-3 weights (.422); plain N-weighted r gives .391 (validation.md).'))
# Scalco 2017
r, k, N, lo, hi, Q = 0.552, 6, 6223, 0.403, 0.672, 331.87
se_ci = se_from_ci_z(lo, hi)
pv = VAL['scalco17']
dom.append(OrderedDict(review_id='Scalco2017', relation=REL, year=2017, cutoff_year=2016, estimate=round(z(r), 6), se=round(se_ci, 6), tau=round(math.sqrt(pv['tau2_dl']), 6), k=6,
                       model='random', kind='review', corrected='FALSE', metric='fisher_z',
                       label='Scalco, Noventa, Sartori & Ceschi (2017) Appetite 112:235-248, Table 4 p.9: random-effects r=.552, k=6, N 6223, 95% CI .403-.672, Q=331.87, I2=98.05. Organic food purchase only.',
                       domain='food_beverage (organic food)', r_printed='.552', N_printed='6223', ci_printed='.403-.672 (95% CI, random effects)', se_from_ci=round(se_ci, 6),
                       se_fixed_from_N=round(1 / math.sqrt(N - 3 * k), 6),
                       derivation=f'Random-effects review: se from the printed CI on the z scale; tau = DL tau re-computed from the six Table 2 rows (Q {pv["Q"]:.2f}, tau2 {pv["tau2_dl"]:.4f}); tau not printed.',
                       n_samples_in_register=len([s for s in S if 'Scalco2017' in s['in_domain_review']]),
                       search='databases queried March 2016; latest included study 2016',
                       notes='Only 6 of the 23 studies report behaviour; Vassallo et al. 2016 (N 2905) is an outlier noted by the authors for PBC-behaviour.'))
# Sur 2022
r, lo, hi, tau2r = 0.39, 0.25, 0.53, 0.031
se_r = (hi - lo) / 2 / 1.959964
se_d = se_r / (1 - r * r)
dom.append(OrderedDict(review_id='Sur2022', relation=REL, year=2022, cutoff_year=2021, estimate=round(z(r), 6), se=round(se_d, 6), tau=round(math.sqrt(tau2r) / (1 - r * r), 6), k=7,
                       model='random', kind='review', corrected='FALSE', metric='fisher_z',
                       label='Sur, Jung & Shapiro (2022) Disability and Health Journal 15:101199, Table 3 p.5: OSMASEM random-effects pooled r=.39 (.25, .53), tau2=.031 (r scale); k and N not printed (7 matrices with an IN-PA value, N 1225 by count). Physical activity with physical disability only.',
                       domain='leisure_exercise (physical activity, physical disability)', r_printed='.39', N_printed='not printed (1225 summed from Table 2)', ci_printed='.25-.53 (95% CI on r scale, symmetric)',
                       se_from_ci=round(se_from_ci_z(lo, hi), 6), se_fixed_from_N=round(1 / math.sqrt(1225 - 3 * 7), 6),
                       derivation='OSMASEM works on the correlation scale: SE_r = (.53-.25)/3.92, converted by the delta method se_z = SE_r/(1-r^2); tau_z = sqrt(.031)/(1-r^2). se_from_ci = the z-scale width of the r-scale CI (asymmetric after transformation).',
                       n_samples_in_register=len([s for s in S if 'Sur2022' in s['in_domain_review']]),
                       search='base review 1975-2018; update search 2019-2021 found no new studies; latest included study 2010',
                       notes='Published online 2021 (received February 2021, accepted August 2021); volume year 2022 used. k = 7 by count, not printed.'))

# ------------------------------------------------------------------ counts
CHECK = [rv['review_id'] for rv in reviews]
counts = OrderedDict()
for rv in reviews:
    rid = rv['review_id']
    mem = members[rid]
    cut, pub = rv['cutoff_year'], rv['year']
    after = [s for s in S if int(s['year']) > cut and s['sample_id'] not in mem]
    after_pub = [s for s in S if int(s['year']) > pub and s['sample_id'] not in mem]
    before_not = [s for s in S if int(s['year']) <= cut and s['sample_id'] not in mem]
    mem_after = [s for s in mem if int(by_id[s]['year']) > cut]
    counts[rid] = OrderedDict(
        samples_member=len(mem), papers_member=len({by_id[s]['paper_id'] for s in mem}),
        via='pooled_in' if any(rid in s['pooled_in'].split(';') for s in S) else 'membership (paper level)',
        after_cutoff_not_pooled=len(after), after_pub_not_pooled=len(after_pub),
        upto_cutoff_not_pooled=len(before_not), members_after_cutoff=sorted(mem_after),
        after_cutoff_by_source=dict(Counter(s['source_set'] for s in after)))

# ------------------------------------------------------------------ write
def wcsv(name, recs, fields=None):
    fields = fields or list(recs[0].keys())
    with open(os.path.join(OUT, name), 'w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, fieldnames=fields, extrasaction='ignore')
        w.writeheader()
        for r_ in recs:
            w.writerow(r_)


wcsv('reviews.csv', reviews, ['review_id', 'relation', 'year', 'cutoff_year', 'estimate', 'se', 'tau', 'k', 'model', 'kind',
                              'corrected', 'metric', 'label'])
wcsv('domain_reviews.csv', dom)

LOG = json.load(open(f'{OUT}/work/log_part1.json', encoding='utf-8'))
wcsv('matching_log.csv', LOG, ['step', 'kind', 'subject', 'decision', 'detail', 'source'])

# derivations.md
order = ['Sheppard1988', 'KimHunter1993b', 'VanDenPutte1993', 'RandallWolff1994', 'OuelletteWood1998', 'Notani1998',
         'ArmitageConner2001', 'McEachan2011']
dd_ = dict(DER)
with open(f'{OUT}/derivations.md', 'w', encoding='utf-8') as f:
    f.write("""# Derivation of reviews.csv (estimate, se, tau) for the TPB intention -> behaviour checkpoints

All values are on the Fisher z scale. estimate = atanh(printed uncorrected pooled r), except Notani (1998), which prints the mean z itself, and McEachan et al. (2011), which prints no uncorrected overall value (reconstructed below). None of the eight values is artefact-corrected (corrected = FALSE).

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

""")
    for rid in order:
        rv = next(x for x in reviews if x['review_id'] == rid)
        f.write(f"## {rid}\n\nreviews.csv: estimate {rv['estimate']:.6f}, se {rv['se']:.6f}, tau {'blank' if rv['tau'] is None else format(rv['tau'], '.6f')}, k {rv['k']}, year {rv['year']}, cutoff_year {rv['cutoff_year']}\n\n")
        f.write(dd_[rid].strip() + '\n\n')
    f.write("""## Domain reviews (domain_reviews.csv; not checkpoints)

Sheeran & Orbell (1998), Cooke & French (2008), Scalco et al. (2017) and Sur et al. (2022) supply later samples. Their pooled values are given in domain_reviews.csv in the reviews.csv layout plus extra columns (stated SE from the printed CI, fixed-effect SE from N, derivation text). They estimate domain-specific means (condom use, screening, organic food, physical activity with disability), not the broad intention-behaviour mean of the checkpoints, so they are not added to reviews.csv. Their samples carry the review name in samples.csv column in_domain_review, not in pooled_in, so that pooled_in names only reviews present in reviews.csv.
""")

json.dump(dict(validation=VAL, counts=counts, nbar_ow=nb_ow, nbar_ac=nb_ac), open(f'{OUT}/work/numbers.json', 'w', encoding='utf-8'), indent=1)

# console summary
for rv in reviews:
    print(rv['review_id'], rv['year'], rv['cutoff_year'], rv['estimate'], rv['se'], rv['tau'], rv['k'])
for d_ in dom:
    print(d_['review_id'], d_['estimate'], d_['se'], d_['tau'], d_['se_from_ci'])
for k_, v_ in VAL.items():
    print(k_, {kk: (round(vv, 4) if isinstance(vv, float) else vv) for kk, vv in v_.items()})
for k_, v_ in counts.items():
    print(k_, dict(v_))
print('nbar OW', nb_ow, 'AC', nb_ac)
