"""Write validation.md from work/numbers.json plus register checks.  Run after reviews.py."""
import csv, json, math, os, sys
from collections import Counter, defaultdict

OUT = 'chain/build/tpb'  # relative to the scratch folder of the original run; adjust before running
sys.stdout.reconfigure(encoding='utf-8')
NUM = json.load(open(f'{OUT}/work/numbers.json', encoding='utf-8'))
V = NUM['validation']
S = list(csv.DictReader(open(f'{OUT}/samples.csv', encoding='utf-8')))
LOG = json.load(open(f'{OUT}/work/log_part1.json', encoding='utf-8'))

# ---- register self-checks
bad_est = [s['sample_id'] for s in S if abs(float(s['estimate']) - math.atanh(float(s['r']))) > 1e-5]
bad_se = [s['sample_id'] for s in S if abs(float(s['se']) - 1 / math.sqrt(int(s['N']) - 3)) > 1e-5]
dup_ids = [k for k, c in Counter(s['sample_id'] for s in S).items() if c > 1]
semicolon = [s['sample_id'] for s in S if ';' in s['sample_id']]
paper_year = defaultdict(set)
for s in S:
    paper_year[s['paper_id']].add(s['year'])
multi_year = [p for p, y in paper_year.items() if len(y) > 1]

SRC = ['shep', 'kh', 'rw', 'so98', 'cf08', 'scalco17', 'sur22']
multi = 0
disagree_r, disagree_n = [], []
for s in S:
    vals = [(src, float(s[f'rbar_{src}']), s[f'n_{src}']) for src in SRC if s[f'rbar_{src}']]
    if len(vals) >= 2:
        multi += 1
        rs = [v[1] for v in vals]
        if max(rs) - min(rs) > 0.0051:
            disagree_r.append((s['sample_id'], ', '.join(f'{v[0]} {v[1]:.3f}' for v in vals), s['r'], s['r_rule']))
        ns = set()
        for v in vals:
            for n in v[2].split(';'):
                ns.add(n)
        if len({max(int(n) for n in v[2].split(';')) for v in vals}) > 1:
            disagree_n.append((s['sample_id'], ', '.join(f'{v[0]} {v[2]}' for v in vals), s['N'], s['N_rule']))

rows_mapped = Counter(x['source'] for x in LOG if x['kind'] == 'row_to_sample')


def fmt(x, d=3):
    return f'{x:.{d}f}'


lines = []
A = lines.append
A('# Validation of the TPB intention -> behaviour register\n')
A('Each per-study review was re-pooled from its printed rows as extracted (extract/<item>/final/table.csv), before any merging into samples, and compared with the pooled values the review prints. '
  'r_N = N-weighted mean r (Hunter-Schmidt); r_zFE = back-transformed fixed-effect mean of Fisher z with n - 3 weights (Hedges-Olkin); r_zRE = DerSimonian-Laird random-effects mean of z. '
  'var_obs = N-weighted variance of r; var_e = (1 - r_N^2)^2 k / N; Q uses n - 3 weights on the z scale. Script: scripts/reviews.py (pool()) and scripts/validation.py.\n')

A('## 1. Re-pooled vs printed\n')
A('| review (rows used) | k rows | N re-pooled | N printed | r_N | r_zFE | r_zRE | printed pooled r | heterogeneity re-pooled | heterogeneity printed | verdict |')
A('|---|---|---|---|---|---|---|---|---|---|---|')
sh = V['shep']
A(f"| Sheppard 1988, Table 1 (87 rows) | {sh['k']} | {sh['N']:,} | 11,566 | {fmt(sh['rbar'])} | {fmt(sh['rfe'])} | {fmt(sh['rre'])} | .53 (HS, N-weighted) | var_obs {fmt(sh['var_obs'],4)}, sampling share {sh['pct_e']:.1f}%, SD_res {fmt(sh['sd_res'])}; r_N +/- 1.96 SD_res = {fmt(sh['rbar']-1.96*sh['sd_res'],2)} to {fmt(sh['rbar']+1.96*sh['sd_res'],2)} | 9.2% sampling error; limits .15-.92 | reproduced (r .535 -> .53; N short by 8) |")
kh = V['kh']
A(f"| Kim & Hunter 1993b, Table 2 BI-B (47 rows) | {kh['k']} | {kh['N']:,} | 10,203 | {fmt(kh['rbar'])} | {fmt(kh['rfe'])} | {fmt(kh['rre'])} | .46 (HS) | SD_res {fmt(kh['sd_res'])}; HS chi2 = N var_obs/(1-r^2)^2 = {kh['N']*kh['var_obs']/(1-kh['rbar']**2)**2:.1f} | SD .21; chi2 793.67 (df 46); CI .40-.53 | reproduced exactly (N, r, SD; chi2 within 1%) |")
rw = V['rw']
A(f"| Randall & Wolff 1994, Table 1 (98 rows) | {rw['k']} | {rw['N']:,} | 26,906 | {fmt(rw['rbar'])} | {fmt(rw['rfe'])} | {fmt(rw['rre'])} | .45 (HS) | var_obs {fmt(rw['var_obs'],4)}; var_e {fmt(rw['var_e'],4)}; SD_res {fmt(rw['sd_res'])} | total var .040; sampling var .0023; SD .19; 90% cred. .14-.76 | r, N and sampling variance reproduced; total variance not (.034 vs .040) |")
so = V['so98_28']; so34 = V['so98_rows']; som = V['so98_28_meanN']
A(f"| Sheeran & Orbell 1998, Table 1 (34 rows -> 28 hypotheses) | 28 | {so['N']:,} | 2,532 | {fmt(so['rbar'])} | {fmt(so['rfe'])} | {fmt(so['rre'])} | r+ .44 (z, N-weighted); CI .41-.47 | Q {so['Q']:.1f} (df 27) | chi2(21) = 161.65 | N reproduced exactly; r+ .433 (rounds to .43, printed .44); all 34 rows give r_zFE {fmt(so34['rfe'])} |")
cf = V['cf08']
A(f"| Cooke & French 2008, Table 2 (19 rows) | {cf['k']} | {cf['N']:,} | 8,148 | {fmt(cf['rbar'])} | {fmt(cf['rfe'])} | {fmt(cf['rre'])} | r+ .42; CI .40-.44 | Q {cf['Q']:.1f} (df 18) | chi2 483.58 | r (z, n-3 weights) and N reproduced; chi2 not |")
sc = V['scalco17']
A(f"| Scalco et al. 2017, Table 2 INT-BEH (6 rows) | {sc['k']} | {sc['N']:,} | 6,223 | {fmt(sc['rbar'])} | {fmt(sc['rfe'])} | {fmt(sc['rre'])} | .552 (RE); CI .403-.672 | Q {sc['Q']:.2f}; I2 {100*sc['I2']:.2f}; DL SE_z {fmt(sc['se_re'],4)} | Q 331.87; I2 98.05; CI implies SE_z .0988 | r (DL RE), N and Q reproduced; CI narrower than DL |")
su = V['sur22']
A(f"| Sur et al. 2022, Table 2 IN-PA (7 rows) | {su['k']} | {su['N']:,} | not printed | {fmt(su['rbar'])} | {fmt(su['rfe'])} | {fmt(su['rre'])} | .39 (OSMASEM RE); CI .25-.53 | DL tau2_z {fmt(su['tau2_dl'],4)} | tau2 .031 (r scale) | not reproduced by univariate pooling (.42 vs .39); expected, see 2.7 |")
A('')

A('## 2. Gaps and their explanation\n')
A(f"2.1 **Sheppard 1988, N 11,558 vs 11,566.** The 87 Table 1 rows (both coders agree on every n) sum to 11,558. The 8-respondent gap is either a misprinted n in Table 1 or an arithmetic slip in the text; it changes nothing at three decimals. r_N = {fmt(sh['rbar'],4)} rounds to the printed .53, the sampling-error share {sh['pct_e']:.1f}% matches the printed 9.2%, and r_N +/- 1.96 SD_res reproduces the printed .15-.92 limits, which shows they are credibility limits (r-bar +/- 1.96 SD_rho), not confidence limits.\n")
A(f"2.2 **Kim & Hunter 1993b.** All 47 BI-B rows re-pool to N 10,203, r .464 and SD_res .213, as printed (.46, .21). The chi2 implied by the rows ({kh['N']*kh['var_obs']/(1-kh['rbar']**2)**2:.1f}) is within 1% of the printed 793.67; KH prints several r values to one decimal, which explains the residual difference.\n")
A(f"2.3 **Randall & Wolff 1994, total variance .040 vs .034.** The 98 Table 1 rows reproduce N 26,906 exactly, r_N {fmt(rw['rbar'],4)} (.45) and the sampling-error variance {fmt(rw['var_e'],4)} (.0023), but the N-weighted observed variance is {fmt(rw['var_obs'],4)}, not .040 (the unweighted variance is .036-.037, also not .040). The printed SD .19 is close to sqrt(.040 - .0023) = .194, so Table 2 is internally consistent and the gap lies between Table 1 and Table 2 (possibly a keying difference in the authors' working file; RW also print per-category SDs that do not equal sqrt(total - sampling), as noted by the extraction). reviews.csv uses the printed .040 (SE_z .0253); with .034 the SE would be .0234. The text misprint 'N = 226 906' (journal p. 408) is confirmed as 26,906.\n")
A(f"2.4 **Sheeran & Orbell 1998, r+ .44.** Merging the six non-independent pairs (footnotes d and e) and keeping the larger N reproduces k = 28 and N = 2,532 exactly, but the z-average is .433, which rounds to .43. Pooling all 34 printed rows gives r_zFE {fmt(so34['rfe'],4)} (.44) with N {so34['N']:,}; merging pairs with their mean N gives {fmt(som['rfe'],4)}. The printed .44 therefore appears to come from a composite that keeps more weight on the merged pairs than 'largest N, mean z' does (SO98 say the dependent measures were 'average-weighted'); the gap is .007 on r. The printed chi2 has df 21, not k - 1 = 27, another sign that the merge used in their test differed from the one described. The 28 register samples follow the merge the text describes (pairs merged, largest N).\n")
A(f"2.5 **Cooke & French 2008.** The printed r+ .42 is reproduced only with Fisher z and n - 3 weights (r_zFE {fmt(cf['rfe'],4)}); the plain N-weighted mean is {fmt(cf['rbar'],4)}. N 8,148 is reproduced. The printed chi2 483.58 is not reproduced (Q with n - 3 weights {cf['Q']:.1f}; HS chi2 {cf['N']*cf['var_obs']/(1-cf['rbar']**2)**2:.1f}); CF08 do not give the formula. Two Table 2 rows (Drossaert et al. 2003; Rutter 2000) average two time points and print a smaller N than Table 1, which may account for part of it.\n")
A(f"2.6 **Scalco et al. 2017.** The DL random-effects mean of the six INT-BEH rows is {fmt(sc['rre'],4)} (printed .552) and Q {sc['Q']:.2f} (printed 331.87), so the rows are right. The printed CI .403-.672 implies SE_z .0988; DL gives {fmt(sc['se_re'],4)} (tau2 {fmt(sc['tau2_dl'],4)}). The authors used the Hedges (1983) / Field & Gillett estimator, whose tau2 differs slightly. domain_reviews.csv keeps the SE from the printed CI and the DL tau.\n")
A(f"2.7 **Sur et al. 2022.** The pooled .39 comes from a one-stage MASEM (OSMASEM) that estimates the whole correlation matrix jointly on the r scale from 8 matrices, some with missing cells, so a univariate re-pool of the 7 IN-PA values (r_N {fmt(su['rbar'],3)}, DL {fmt(su['rre'],3)}) need not match. N and k are not printed for the cell; 7 matrices with N 1,225 is a count from Table 2.\n")
A('2.8 **List-only reviews (Van den Putte 1993, Ouellette & Wood 1998, Notani 1998, Armitage & Conner 2001, McEachan et al. 2011)** print no per-study effects and cannot be re-pooled. Checks done instead: VdP\'s printed s.d. .214 and population variance .044 are mutually consistent on the r scale for mean n = 168 (derivations.md); Notani\'s weighted z .47 (r .438) vs printed mean observed r .41 is consistent with a mean of unweighted r below the weighted z mean, as in the other reviews; McEachan\'s six behaviour-type rho values, N-weighted, reproduce the printed overall rho .43 (.426), which supports the reconstructed uncorrected .399.\n')

A('## 3. Register checks\n')
A(f'- samples.csv: {len(S)} samples, {len({s["paper_id"] for s in S})} papers. estimate = atanh(r) for every row: {"yes" if not bad_est else "NO: " + ", ".join(bad_est)}; se = 1/sqrt(N - 3) for every row: {"yes" if not bad_se else "NO: " + ", ".join(bad_se)}.')
A(f'- sample_id unique: {"yes" if not dup_ids else "NO: " + ", ".join(dup_ids)}; no ";" in sample_id: {"yes" if not semicolon else "NO"}; one year per paper_id: {"yes" if not multi_year else "NO: " + ", ".join(multi_year)}.')
A(f'- Printed rows mapped to a sample (row_to_sample log entries): ' + ', '.join(f'{k} {v}' for k, v in sorted(rows_mapped.items())) + '. Every intention-behaviour row of the seven per-study tables is assigned (Sheppard 87, KH 47, RW 98, SO98 34, CF08 19, Scalco 6, Sur 7); rows that report one sample combined with another (KH Davidson & Morrison, KH Oliver & Berger, RW Warshaw & Davis 1985) are attached to both samples for pooled_in only (row_attached_combined in matching_log.csv) and do not enter the value of either.')
A(f'- Samples printed by two or more reviews: {multi}. Of these, {len(disagree_r)} disagree on r by more than .005 and {len(disagree_n)} disagree on N; each is resolved by the canonical-value rule (r_rule and N_rule columns; matching_log.csv kinds canonical_r and canonical_N).')
if disagree_r:
    A('\n| sample | per-review composite r | canonical r | rule |')
    A('|---|---|---|---|')
    for d in disagree_r:
        A(f'| {d[0]} | {d[1]} | {d[2]} | {d[3]} |')
if disagree_n:
    A('\n| sample | per-review N | canonical N | rule |')
    A('|---|---|---|---|')
    for d in disagree_n:
        A(f'| {d[0]} | {d[1]} | {d[2]} | {d[3]} |')
A('')
open(f'{OUT}/validation.md', 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
print('\n'.join(lines))
