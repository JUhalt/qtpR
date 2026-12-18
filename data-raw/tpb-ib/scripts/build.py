"""Build the TPB intention -> behaviour study-level checkpoint example.

Run:  python -I build.py   (from this scripts folder; writes to ../)
All inputs are the reconciled extraction folders (read-only).
"""
import csv, math, os, re, sys, unicodedata
from collections import defaultdict, OrderedDict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from load_rows import load, rd, EX, strip_acc

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
REL = 'Int_to_Beh'
LOG = []          # matching / decision log


def log(kind, subject, decision, detail='', source=''):
    LOG.append(OrderedDict(step=len(LOG) + 1, kind=kind, subject=subject, decision=decision,
                           detail=detail, source=source))


def atanh(r):
    return 0.5 * math.log((1 + r) / (1 - r))


def fmt(x, d=4):
    if x is None or (isinstance(x, float) and math.isnan(x)):
        return ''
    return f'{x:.{d}f}'


def fr(x):
    """Printed-value formatter: shortest form of a printed correlation."""
    s = f'{x:.3f}'.rstrip('0')
    if s.endswith('.'):
        s += '0'
    if len(s.split('.')[1]) < 2:
        s += '0'
    return s


SRC_YEAR = OrderedDict([('shep', 1988), ('kh', 1993), ('rw', 1994), ('so98', 1998), ('cf08', 2008),
                        ('scalco17', 2017), ('sur22', 2022)])
SRC_LABEL = {'shep': 'Sheppard et al. 1988 Table 1', 'kh': 'Kim & Hunter 1993b Table 2 (r_bbi)',
             'rw': 'Randall & Wolff 1994 Table 1', 'so98': 'Sheeran & Orbell 1998 Table 1',
             'cf08': 'Cooke & French 2008 Table 2', 'scalco17': 'Scalco et al. 2017 Table 2 (INT-BEH)',
             'sur22': 'Sur et al. 2022 Table 2 (IN-PA)'}
CHECKPOINT_OF_SRC = {'shep': 'Sheppard1988', 'kh': 'KimHunter1993b', 'rw': 'RandallWolff1994'}
DOMAIN_REVIEW_OF_SRC = {'so98': 'SheeranOrbell1998', 'cf08': 'CookeFrench2008', 'scalco17': 'Scalco2017',
                        'sur22': 'Sur2022'}
SOURCE_SET = {'shep': 'broad_TRA', 'kh': 'broad_TRA', 'rw': 'broad_TRA', 'so98': 'condom_use',
              'cf08': 'screening', 'scalco17': 'organic_food', 'sur22': 'PA_physical_disability'}

# ---------------------------------------------------------------- 1. rows
rows = load()
for r in rows:
    r['year'] = r['year_printed']
    r['truncated'] = ('et al' in r['study']) or r['src'] == 'sur22' or (r['src'] == 'kh' and len(r['authors']) == 1
                                                                       and re.search(r'\b\d\b', r['study']) is not None)
    r['flags'] = []

# year corrections
for r in rows:
    if r['src'] == 'shep' and r['src_row'] == 38:
        r['year'] = 1986
        log('year_correction', 'shep row 38 Warshaw, Calantone & Joyce', 'year 1968 -> 1986',
            'Table 1 prints (1968); Sheppard reference list (journal p. 343) gives 1986, J Soc Psych 126, 135-136; '
            'KH93b and RW94 print 1986 with N 758. Sheppard cutoff therefore 1986.', 'shep')
    if r['src'] == 'cf08' and r['src_row'] == 14:
        r['year'] = 2001
        log('year_correction', 'cf08 row 14 Sheeran, Conner & Norman', 'year 2000 -> 2001',
            'CF08 Table 2 prints (2000); CF08 reference list prints Sheeran, Conner & Norman (2001), Health Psychology 20, '
            '12-19; McEachan 2011 lists the same paper as 2001.', 'cf08')

ALIAS = {'Hoostraten': 'Hoogstraten', 'Fredericks': 'Fredricks'}
for r in rows:
    a0 = r['authors'][0]
    if a0 in ALIAS:
        log('surname_alias', f"{r['src']} row {r['src_row']} {r['study']}", f"first author {a0} -> {ALIAS[a0]}",
            'spelling in the review differs from the other reviews / the reference lists of VdP93 and OW98', r['src'])
        r['authors'][0] = ALIAS[a0]


def norm_name(s):
    s = strip_acc(s).lower()
    return re.sub(r'[^a-z]', '', s)


# ---------------------------------------------------------------- 2. paper ids
groups = defaultdict(list)
for r in rows:
    groups[(norm_name(r['authors'][0]), r['year'])].append(r)

FIRSTONLY_SPLIT = {('fishbein', 1974)}   # Fishbein & Ajzen 1974 (KH) vs Fishbein & Coombs 1974 (Shep, RW)


def pid_from(authors, year):
    a = []
    for x in authors:
        x = re.sub(r'[^A-Za-z]', '', strip_acc(x))
        if x:
            a.append(x[0].upper() + x[1:])
    if len(a) == 1:
        return f'{a[0]}{year}'
    if len(a) == 2:
        return f'{a[0]}{a[1]}{year}'
    return f'{a[0]}EtAl{year}'


for key, rs in groups.items():
    full = [tuple(r['authors']) for r in rs if not r['truncated']]
    multi = sorted(set(t for t in full if len(t) >= 2), key=len, reverse=True)
    for r in rs:
        if key in FIRSTONLY_SPLIT:
            r['paper_id'] = pid_from(r['authors'], r['year'])
            continue
        if r['truncated'] or len(r['authors']) == 1:
            if len(multi) == 1:
                r['paper_id'] = pid_from(multi[0], r['year'])
                if tuple(r['authors']) != multi[0]:
                    log('paper_id', f"{r['src']} row {r['src_row']} '{r['study']}'", f"assigned to {r['paper_id']}",
                        'author string truncated (et al. / sub-study number) in this source; exactly one fuller author '
                        'list with the same first author and year exists in the tables', r['src'])
            elif len(multi) == 0:
                if r['truncated'] and 'et al' in r['study']:
                    r['paper_id'] = pid_from([r['authors'][0], 'x', 'y'], r['year'])
                else:
                    r['paper_id'] = pid_from(r['authors'][:1] if r['truncated'] else r['authors'], r['year'])
            else:
                raise SystemExit(f'ambiguous paper for {r}')
        else:
            r['paper_id'] = pid_from(r['authors'], r['year'])

paper_authors = {}
for r in rows:
    paper_authors.setdefault(r['paper_id'], [])
    paper_authors[r['paper_id']].append(r)
for pid_, rs in list(paper_authors.items()):
    fulls = [tuple(x['authors']) for x in rs if not x['truncated']]
    best = max(fulls, key=len) if fulls else tuple(rs[0]['authors'])
    paper_authors[pid_] = {'authors': best, 'full': bool(fulls), 'year': rs[0]['year']}

# ---------------------------------------------------------------- 3. samples
# own-sample labels for multi-sample papers: (src, row) -> suffix
S = {}
def lab(src, rws, suffix):
    for x in rws:
        S[(src, x)] = suffix

lab('shep', [14, 16], 'husbands'); lab('shep', [15, 17], 'wives'); lab('rw', [88], 'husbands'); lab('rw', [89], 'wives')
lab('shep', [29], 'n469'); lab('shep', [30], 'n323'); lab('rw', [51], 'n469'); lab('rw', [52], 'n323')
lab('shep', range(50, 68), 'BIgroup'); lab('shep', range(68, 86), 'BEgroup')
lab('kh', [15], 'study1'); lab('rw', [58], 'study1'); lab('kh', [16], 'study2'); lab('rw', [39, 59], 'study2')
lab('rw', [61], 'n204'); lab('rw', [62], 'n59'); lab('rw', [76], 'n45'); lab('rw', [95], 'n254')
lab('so98', [1], 'women'); lab('so98', [2], 'men'); lab('so98', [3], 'women'); lab('so98', [4], 'men')
lab('so98', [9, 10], 'gaymen'); lab('so98', [11], 'women84'); lab('so98', [12], 'men70'); lab('so98', [13], 'women34')
lab('so98', [14], 'men29'); lab('so98', [18], 'women'); lab('so98', [19], 'men'); lab('so98', [20, 21], 'women')
lab('so98', [22, 23], 'men'); lab('so98', [24, 25], 'women'); lab('so98', [26, 27], 'men')
lab('so98', [32], 'private'); lab('so98', [33], 'prostitution')
lab('cf08', [4], 'highrisk'); lab('cf08', [5], 'lowrisk'); lab('cf08', [7], 'routine'); lab('cf08', [8], 'separate')
lab('cf08', [17], 'individual'); lab('cf08', [18], 'modal')
lab('scalco17', [9], 'studya'); lab('scalco17', [10], 'studyb')
lab('sur22', [2], 'paraplegia'); lab('sur22', [3], 'tetraplegia')

# rows that are combinations of two samples: attached to both, never used for canonical values
ATTACH = {('kh', 36): ['husbands', 'wives'], ('kh', 71): ['n469', 'n323'],
          **{('rw', x): ['BIgroup', 'BEgroup'] for x in range(21, 39)}}

SAMPLE_REASON = {
    'DavidsonMorrison1983': 'husbands (n 203) and wives (n 198) are separate groups (Shep and RW print them as separate rows; RW p. 408 footnote: different samples); KH93b row 36 (N 351, r .92, "Contraceptive use") cannot be assigned to one group and is attached to both as a paper-level row',
    'OliverBerger1979': 'two samples (n 469, n 323) printed separately by Shep and RW (RW p. 408: different samples); KH93b row 71 (N 792 = 469 + 323, r .34) pools both and is attached to both',
    'WarshawDavis1985': 'Sheppard p. 330: Warshaw & Davis (1984, 1985) used "one sample" (1984) and "another two samples" (1985): the 18 Intention rows (n 84) and the 18 Estimate rows (n 113) are two independent groups. RW94 prints the same 18 activities with N 197 (= 84 + 113) and r equal to the N-weighted average of the two groups (checked: e.g. Go to a party (84 x .65 + 113 x .56)/197 = .60), so the RW rows are attached to both groups. This departs from the synthesis example that treats W&D 1985 as one sample.',
    'AjzenMadden1986': 'two studies: class attendance (N 169) and getting an A (N 90); RW prints the "A" study at two time lags (cat. 3 r .39, cat. 4 r .26), averaged within the sample',
    'AlbrechtCarpenter1976': 'RW prints two rows with different N (204 vote/petition; 59 marijuana use): kept as two samples of one paper (possibly nested; flagged)',
    'PierceGeyer1991': 'RW prints two rows with different N (45 ROTC; 254 withdrawal): two samples of one paper',
    'AbrahamEtAl1996': 'women and men reported separately by SO98 (independent groups)',
    'BolderoEtAl1992': 'women and men reported separately by SO98',
    'FisherEtAl1995': 'SO98 footnote c: three independent samples; rows 9-10 are the same gay-men sample (footnote d: insertive/receptive not independent, largest N 29 used); the four sex-specific rows 11-14 are independent groups',
    'GalliganTerry1993': 'SO98 footnote e: regular and casual partner rows are the same respondents: one sample, N = largest (50)',
    'GalloisEtAl1994': 'women and men separately (SO98)',
    'Morrison1993': 'SO98 footnote e: casual and steady partner rows not independent: one sample per sex, N = largest',
    'MorrisonEtAl1995': 'SO98: casual/steady rows not independent: one sample per sex, N = largest',
    'VanDerVeldeEtAl1996': 'SO98 footnote h: private and prostitution partner samples are independent',
    'DeVellisEtAl1990': 'CF08 sub-rows high-risk (96) and low-risk (144) samples',
    'MichieEtAl2004': 'CF08 sub-rows routine (446) and separate (597) testing groups',
    'SteadmanEtAl2002': 'CF08 sub-rows individual (228) and modal (270) conditions',
    'DeanEtAl2012': 'Scalco lists study a (501) and study b (499)',
    'Latimer2004': 'Sur lists paraplegia (54) and tetraplegia (70) subsamples (54 + 70 = Table 1 N 124)',
}

effects = []   # (row, sample_id, own: bool)
for r in rows:
    key = (r['src'], r['src_row'])
    if key in ATTACH:
        for suf in ATTACH[key]:
            effects.append((r, f"{r['paper_id']}_{suf}", False))
    else:
        suf = S.get(key, '')
        effects.append((r, f"{r['paper_id']}_{suf}" if suf else r['paper_id'], True))

samples = OrderedDict()
for r, sid, own in effects:
    s = samples.setdefault(sid, {'sample_id': sid, 'paper_id': r['paper_id'], 'own': defaultdict(list),
                                 'att': defaultdict(list), 'years': set()})
    (s['own'] if own else s['att'])[r['src']].append(r)
    s['years'].add(r['year'])

for sid, s in samples.items():
    if len(s['years']) != 1:
        raise SystemExit(f'year conflict {sid} {s["years"]}')
    s['year'] = s['years'].pop()
    pid = s['paper_id']
    for src, rs in s['own'].items():
        for r in rs:
            log('row_to_sample', f"{src} row {r['src_row']}: {r['study']} | {r['activity'][:60]} | N {r['N']} r {fr(r['r'])}",
                f'-> {sid}', SAMPLE_REASON.get(pid, 'first-author surname + year (+ N within 10 and activity) match'), src)
    for src, rs in s['att'].items():
        for r in rs:
            log('row_attached_combined', f"{src} row {r['src_row']}: {r['study']} | N {r['N']} r {fr(r['r'])}",
                f'attached to {sid} (pooled_in only; value not used for canonical estimate)', SAMPLE_REASON.get(pid, ''), src)
    # N agreement check across sources (own rows)
    nmax = {src: max(r['N'] for r in rs) for src, rs in s['own'].items()}
    if nmax and max(nmax.values()) - min(nmax.values()) > 10:
        log('N_mismatch_override', sid, 'kept as one sample although N differs by more than 10 across reviews',
            '; '.join(f'{k} N {v}' for k, v in nmax.items()) +
            '. Same paper, same activity, each review prints a single sample for this paper and r agrees or is close; '
            'treated as one sample with an N discrepancy (canonical N by the discrepancy rule).', ','.join(nmax))

# ---------------------------------------------------------------- 4. canonical values
def agree_pick(vals, tol, kind, sid):
    """vals: OrderedDict src -> value (chronological). Rule: (1) primary paper (never in hand);
    (2) a value that >=2 reviews agree on (largest group; ties -> group containing the latest review);
    (3) otherwise the latest review's value."""
    srcs = list(vals)
    groups_ = []
    for s_ in srcs:
        for g in groups_:
            if abs(vals[g[0]] - vals[s_]) <= tol:
                g.append(s_)
                break
        else:
            groups_.append([s_])
    multi = [g for g in groups_ if len(g) >= 2]
    if len(srcs) == 1:
        return vals[srcs[0]], 'single source', srcs[0]
    if multi:
        best = sorted(multi, key=lambda g: (len(g), max(SRC_YEAR[x] for x in g)), reverse=True)[0]
        val = vals[best[-1]]
        if len(groups_) == 1:
            return val, 'all reviews agree', '+'.join(best)
        return val, f'rule 2: {"+".join(best)} agree', '+'.join(best)
    latest = srcs[-1]
    return vals[latest], f'rule 3: no agreement, latest review ({latest})', latest


def comp_r(rs):
    return math.tanh(sum(atanh(r['r']) for r in rs) / len(rs))


MEAS_ORDER = ['shep', 'kh', 'rw', 'so98', 'cf08', 'scalco17', 'sur22']

RW_BTYPE = {'1': 'food_beverage', '2': 'sexual_reproductive', '3': 'alcohol_drug', '4': 'political_voting',
            '5': 'leisure_exercise', '6': 'school_work_career', '7': 'other'}
DOMAIN_MANUAL = {
    'Bonfield1974': 'food_beverage', 'WernerMiddlestadt1979': 'sexual_reproductive',
    'BentlerSpeckart1981': 'mixed', 'DeVriesAjzen1971': 'school_work_career', 'FishbeinAjzen1974': 'other',
    'FishbeinEtAl1986': 'political_voting', 'FredricksDossett1983': 'school_work_career', 'HarrellBennett1974': 'other',
    'Herman1973': 'political_voting', 'Holman1956': 'other', 'HoogstratenEtAl1985': 'other', 'Jackman1976': 'other',
    'Kothandapani1971': 'sexual_reproductive', 'McGuinnessEtAl1977': 'other', 'Ostrom1969': 'other',
    'RyanBonfield1980': 'other', 'SeligmanEtAl1979': 'other', 'Speare1974': 'other', 'StutzmanGreen1982': 'other',
}
UNPUBLISHED = {'Morrison1993': 'SO98 p. 236: unpublished study', 'Rye1995': 'SO98 p. 236: unpublished study'}

out_samples = []
for sid, s in samples.items():
    own = OrderedDict((k, s['own'][k]) for k in MEAS_ORDER if k in s['own'])
    att = OrderedDict((k, s['att'][k]) for k in MEAS_ORDER if k in s['att'])
    rbar = OrderedDict((k, comp_r(v)) for k, v in own.items())
    nown = OrderedDict((k, max(r['N'] for r in v)) for k, v in own.items())
    r_can, r_rule, r_from = agree_pick(rbar, 0.0051, 'r', sid)
    n_can, n_rule, n_from = agree_pick(OrderedDict((k, float(v)) for k, v in nown.items()), 0.0, 'N', sid)
    n_can = int(n_can)
    if len(own) > 1 or att:
        log('canonical_r', sid, f'r = {r_can:.4f} ({r_rule})',
            '; '.join(f'{k}: composite r {v:.4f} from {len(own[k])} row(s)' for k, v in rbar.items()) +
            (('; combined rows not used: ' + '; '.join(f'{k} ' + ','.join(fr(r['r']) for r in v) for k, v in att.items())) if att else ''),
            ','.join(own))
        log('canonical_N', sid, f'N = {n_can} ({n_rule})', '; '.join(f'{k}: {v}' for k, v in nown.items()), ','.join(own))
    # rows used for the canonical composite = rows of the chosen source(s) (they are identical sets when agreeing)
    use_src = r_from.split('+')[-1]
    # intention measure
    codes = OrderedDict()
    for k, v in own.items():
        cs = set(r['imeas'] for r in v if r['imeas'])
        if not cs:
            continue
        cs.discard('unknown')
        if not cs:
            codes[k] = 'unknown'
        elif cs == {'BI'} or cs == {'BE'} or cs == {'mixed'}:
            codes[k] = cs.pop()
        else:
            codes[k] = 'mixed'
    inform = OrderedDict((k, v) for k, v in codes.items() if v != 'unknown')
    if not inform:
        imeas = 'unknown'
    else:
        vals = list(inform.values())
        if len(set(vals)) == 1:
            imeas = vals[0]
        else:
            cnt = {v: vals.count(v) for v in set(vals)}
            top = [v for v, c in cnt.items() if c >= 2]
            imeas = top[0] if len(top) == 1 else list(inform.values())[-1]
            log('intention_measure', sid, f'coded {imeas}',
                'reviews disagree: ' + '; '.join(f'{k} {v}' for k, v in codes.items()) +
                ' (rule: value two reviews agree on, else latest review)', ','.join(codes))
    # domain
    pid = s['paper_id']
    btypes = [r['rw_btype'] for v in list(own.values()) + list(att.values()) for r in v if r['src'] == 'rw']
    if btypes:
        u = sorted(set(btypes))
        domain = RW_BTYPE[u[0]] if len(u) == 1 else 'mixed'
        dom_src = 'RW94 behaviour-type code(s) ' + ','.join(u)
    elif pid in DOMAIN_MANUAL:
        domain, dom_src = DOMAIN_MANUAL[pid], 'coded here from the activity text'
    else:
        first = list(own)[0]
        domain = {'so98': 'sexual_reproductive', 'cf08': 'health_screening', 'scalco17': 'food_beverage',
                  'sur22': 'leisure_exercise'}.get(first)
        if domain is None:
            raise SystemExit(f'no domain for {sid}: {[r["activity"] for v in own.values() for r in v]}')
        dom_src = f'review domain ({first})'
    srcs_all = list(OrderedDict.fromkeys(list(own) + list(att)))
    pooled = [CHECKPOINT_OF_SRC[k] for k in srcs_all if k in CHECKPOINT_OF_SRC]
    domrev = [DOMAIN_REVIEW_OF_SRC[k] for k in srcs_all if k in DOMAIN_REVIEW_OF_SRC]
    sset = sorted(set(SOURCE_SET[k] for k in srcs_all))
    rec = OrderedDict()
    rec['sample_id'] = sid
    rec['paper_id'] = pid
    rec['relation'] = REL
    rec['year'] = s['year']
    rec['estimate'] = round(atanh(r_can), 6)
    rec['se'] = round(1 / math.sqrt(n_can - 3), 6)
    rec['pooled_in'] = ';'.join(pooled)
    rec['metric'] = 'fisher_z'
    rec['intention_measure'] = imeas
    rec['domain'] = domain
    rec['source_set'] = ';'.join(sset)
    rec['published'] = 'FALSE' if pid in UNPUBLISHED else 'TRUE'
    rec['r'] = round(r_can, 6)
    rec['N'] = n_can
    rec['n_effects'] = len(own[use_src])
    rec['r_rule'] = r_rule
    rec['N_rule'] = n_rule
    rec['in_domain_review'] = ';'.join(domrev)
    rec['sources'] = ';'.join(srcs_all)
    for k in MEAS_ORDER:
        v = own.get(k, []) or att.get(k, [])
        rec[f'r_{k}'] = ';'.join(fr(r['r']) for r in v)
        rec[f'n_{k}'] = ';'.join(str(r['N']) for r in v)
        rec[f'rows_{k}'] = ';'.join(str(r['src_row']) for r in v)
        rec[f'rbar_{k}'] = fmt(rbar.get(k), 4)
    rec['combined_rows_from'] = ';'.join(att)
    acts = []
    for r in own[use_src]:
        a = r['activity']
        if a not in acts:
            acts.append(a)
    rec['activities'] = ' | '.join(acts)[:400]
    notes = []
    if att:
        notes.append('audit values from ' + ','.join(att) + ' are rows that combine this sample with another sample of the same paper (attached for pooled_in only)')
    if pid in SAMPLE_REASON:
        notes.append(SAMPLE_REASON[pid])
    if pid in UNPUBLISHED:
        notes.append(UNPUBLISHED[pid] + ' (not a published sample)')
    if len(own[use_src]) > 1:
        notes.append(f'{len(own[use_src])} effects of one sample averaged on the z scale (source {use_src}); se uses the sample N')
    rec['domain_source'] = dom_src
    rec['notes'] = ' / '.join(notes)
    out_samples.append(rec)

# extra flags
EXTRA_NOTES = {
    'ArmitageEtAl2002': 'possible participant overlap with ConnerEtAl2000 (both N 201, UK health-check attenders aged 31-42); CF08 treats them as independent',
    'ConnerEtAl2000': 'possible participant overlap with ArmitageEtAl2002 (both N 201, UK health-check attenders aged 31-42); CF08 treats them as independent',
    'AlbrechtCarpenter1976': 'the N 59 marijuana-use sample may be a subset of the N 204 sample (not checkable without the paper)',
    'DrossaertEtAl2003': 'CF08 Table 2 N 2039 (r averaged over two time points); CF08 Table 1 prints N 2657',
    'Rutter2000': 'CF08 Table 2 N 600 (r averaged over two time points); CF08 Table 1 prints N 1108',
    'NormanConner1996': 'CF08 Table 1 prints N 262 (Table 2: 268)',
    'SheeranOrbell2000': 'control group only (CF08 Table 2); CF08 Table 1 prints N 114',
}
for rec in out_samples:
    n = EXTRA_NOTES.get(rec['paper_id'])
    if n:
        rec['notes'] = (rec['notes'] + ' / ' if rec['notes'] else '') + n
    if rec['paper_id'] == 'GodinEtAl1986':
        rec['notes'] = (rec['notes'] + ' / ' if rec['notes'] else '') + 'Sur 2022 prints N 57 in Table 2 and N 62 (Godin et al. 1986) in Table 1'

out_samples.sort(key=lambda x: (x['year'], x['sample_id']))

# ---------------------------------------------------------------- 5. list-only membership
LISTS = OrderedDict([('VanDenPutte1993', 'vdp93_list'), ('OuelletteWood1998', 'ow98_list'),
                     ('Notani1998', 'notani98_list'), ('ArmitageConner2001', 'ac01_list'),
                     ('McEachan2011', 'mce11_list')])


def list_surnames(s):
    s = strip_acc(s)
    s = re.sub(r'\(.*?\)', '', s)
    s = s.replace('&', ',').replace(' and ', ',')
    toks = [t.strip() for t in s.split(',')]
    out = []
    for t in toks:
        t = re.sub(r'\b(Jr|III|II)\.?$', '', t).strip()
        t = re.sub(r'(\b[A-Z]\.\s*-?)+', '', t).strip()   # initials
        t = re.sub(r'\bet al\.?', '', t).strip()
        if re.search(r'[a-z]{2}', t):
            out.append(t)
    return out


def tol_eq(a, b):
    a, b = norm_name(a), norm_name(b)
    return a == b or a.endswith(b) or b.endswith(a)


reg_papers = OrderedDict()
for rec in out_samples:
    pa = paper_authors[rec['paper_id']]
    reg_papers.setdefault(rec['paper_id'], {'authors': [norm_name(a) for a in pa['authors']], 'full': pa['full'],
                                            'year': rec['year'], 'samples': []})['samples'].append(rec['sample_id'])

MANUAL_LIST = {
    # (review, list row) -> (paper_id or None for an explicit non-match, reason)
    ('VanDenPutte1993', 106): (None, "W&D 1985a 'The accuracy of behavioral intention versus behavioral expectation...' is a different article from the one Sheppard 1988 and RW 1994 cite (1985b 'Disentangling behavioral intention and behavioral expectation')"),
    ('VanDenPutte1993', 107): ('WarshawDavis1985', "1985b 'Disentangling behavioral intention and behavioral expectation' = the article cited by Sheppard 1988 and RW 1994; matched at paper level, so both W&D samples (BI group, BE group) count as listed"),
    ('VanDenPutte1993', 30): (None, "De Haan, Hoogstraten & Ter Horst 1985 is the Dutch-language report; the English article (Hoogstraten, De Haan & Ter Horst 1985, VdP row 56) is the one matched to the register"),
    ('OuelletteWood1998', 2): (None, "Bagozzi 1981b 'An examination of the validity of two models of attitude' (Multivariate Behav. Res.) is a separate article; the register paper Bagozzi1981 is 1981a 'Attitudes, intentions, and behavior' (Sheppard 1988 and RW 1994 reference lists). 1981b may reuse the same blood-donation data"),
    ('Notani1998', 2): (None, "Ajzen & Driver 1992b (Notani: 'intention to pay for leisure activities', i.e. the contingent-valuation article) is a different article from RW 1994's Ajzen & Driver 1992 'Application of the theory of planned behavior to leisure choice' (= Notani 1992a)"),
    ('McEachan2011', 191): (None, "Sheeran & Orbell 2000a 'Self-schemas and the theory of planned behaviour' is not the article in CF08 (CF08 cites 'Using implementation intentions to increase attendance for cervical cancer screening' = McE11 2000b)"),
    ('McEachan2011', 192): ('SheeranOrbell2000', "2000b 'Using implementation intentions to increase attendance for cervical cancer screening' = CF08's Sheeran & Orbell (2000) (CF08 reference list)"),
}

membership, unmatched = [], []
for rid, folder in LISTS.items():
    L = rd(f'{EX}/{folder}/final/studies.csv')
    prev = None
    for e in L:
        auth = e['authors_as_printed'].strip()
        if not auth and prev is not None:       # Notani: second coded line of the same study
            continue
        prev = e
        yr = int(re.match(r'\d{4}', e['year']).group(0))
        sn = list_surnames(auth) or [e['first_author_surname']]
        s1 = norm_name(e['first_author_surname'])
        s1 = norm_name(ALIAS.get(e['first_author_surname'], e['first_author_surname']))
        key = (rid, int(e['row']))
        cands = [p for p, v in reg_papers.items() if v['authors'][0] == s1 and v['year'] == yr]
        chosen, how = None, ''
        if key in MANUAL_LIST:
            chosen, why = MANUAL_LIST[key]
            how = 'manual: ' + why
        else:
            good = []
            for p in cands:
                v = reg_papers[p]
                if v['full'] and len(sn) >= 1:
                    if len(v['authors']) == len(sn) and all(tol_eq(a, b) for a, b in zip(v['authors'], sn)):
                        good.append((p, 'first author, year and full author list match'))
                    elif len(v['authors']) >= 2 and len(sn) >= 2 and tol_eq(v['authors'][1], sn[1]) and \
                            len(v['authors']) != len(sn) and min(len(v['authors']), len(sn)) >= 3:
                        good.append((p, 'first author, year and second author match; author count differs'))
                else:
                    good.append((p, 'first author + year only (author list truncated in the per-study table)'))
            if len(good) == 1:
                chosen, how = good[0]
            elif len(good) > 1:
                raise SystemExit(f'ambiguous list match {rid} {e}')
            elif cands:
                how = 'same first author and year in register but author lists differ: ' + ', '.join(cands)
        if chosen:
            membership.append(OrderedDict(review_id=rid, sample_id='', paper_id=chosen, relation=REL,
                                          notes=f"listed as '{auth} ({e['year']})' [{folder} row {e['row']}]; paper-level entry (review prints no per-study effects)"))
            log('list_match', f"{rid} row {e['row']}: {auth} ({e['year']})", f'-> paper {chosen}', how, folder)
        else:
            near = [p for p, v in reg_papers.items() if v['authors'][0] == s1 and abs(v['year'] - yr) <= 1]
            unmatched.append(OrderedDict(review_id=rid, list_row=e['row'], authors_as_printed=auth, year=e['year'],
                                         first_author_surname=e['first_author_surname'],
                                         title_start=e.get('title_start', e.get('study_context_as_printed', ''))[:120],
                                         note=(how + ('; ' if how and near else '') +
                                               (('register papers with same first author within +-1 year: ' + ', '.join(near)) if near else '')).strip()))
            if near or how:
                log('list_unmatched_checked', f"{rid} row {e['row']}: {auth} ({e['year']})", 'not matched',
                    (how + '; ' if how else '') + 'near candidates: ' + ', '.join(near), folder)

# dedupe membership (same paper listed twice)
seen, mem2 = set(), []
for m in membership:
    k = (m['review_id'], m['paper_id'])
    if k in seen:
        log('list_duplicate', f"{m['review_id']} {m['paper_id']}", 'second listing dropped', m['notes'])
        continue
    seen.add(k)
    mem2.append(m)
membership = mem2

# ---------------------------------------------------------------- write
def wcsv(name, recs, fields=None):
    fields = fields or list(recs[0].keys())
    with open(os.path.join(OUT, name), 'w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, fieldnames=fields, extrasaction='ignore')
        w.writeheader()
        for r in recs:
            w.writerow(r)

if __name__ == '__main__':
    import json
    wcsv('samples.csv', out_samples)
    wcsv('membership.csv', membership, ['review_id', 'sample_id', 'paper_id', 'relation', 'notes'])
    wcsv('unmatched_membership.csv', unmatched)
    with open(os.path.join(OUT, 'work', 'register.json'), 'w', encoding='utf-8') as f:
        json.dump({'samples': out_samples, 'membership': membership}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(OUT, 'work', 'log_part1.json'), 'w', encoding='utf-8') as f:
        json.dump(LOG, f, ensure_ascii=False, indent=1)
    print('samples', len(out_samples), 'papers', len(set(r['paper_id'] for r in out_samples)))
    print('membership', len(membership), 'unmatched', len(unmatched))
