"""Load every intention-behaviour row from the seven per-study tables into one list."""
import csv, re, unicodedata, os

EX = 'chain/extract'  # relative to the scratch folder of the original run; adjust before running

def rd(path):
    with open(path, encoding='utf-8') as f:
        return list(csv.DictReader(f))

def fnum(s):
    s = (s or '').strip().replace('\u2212', '-').replace(' ', '').replace('\u2009', '')
    if s in ('', '-', 'n.r', 'NA', '—'):
        return None
    return float(s)

def strip_acc(s):
    return ''.join(c for c in unicodedata.normalize('NFKD', s) if not unicodedata.combining(c))

def authors_clean(s):
    s = re.sub(r'\(.*?\)', '', s)          # drop (year) and (Routine Testing)
    s = re.sub(r'\b\d\b', '', s)           # KH sub-study numbers
    s = s.replace(' and ', ' & ').replace('&', ',')
    parts = [p.strip() for p in s.split(',') if p.strip()]
    parts = [p for p in parts if p.lower() not in ('et al.', 'et al')]
    out = []
    for p in parts:
        p = re.sub(r'\bet al\.?', '', p).strip()
        p = re.sub(r'^(D\. T\.|S\. R\.)\s*', '', p)
        if p:
            out.append(p)
    return out

def load():
    rows = []
    # Sheppard 1988 Table 1
    for x in rd(f'{EX}/sheppard_t1/final/table.csv'):
        meas = {'Intention': 'BI', 'Estimate': 'BE', 'Not specified': 'unknown'}[x['measure']]
        yr = int(x['year_as_printed'])
        rows.append(dict(src='shep', src_row=int(x['row']), page=x['page'], study=x['study_as_printed'],
                         authors=authors_clean(x['authors']), year_printed=yr, activity=x['activity'],
                         N=int(x['n']), r=fnum(x['r']), imeas=meas, sub='', note=x['flag'] or ''))
    # Kim & Hunter 1993b Table 2, intention-behaviour column only
    kh = rd(f'{EX}/kh93b_t2/final/table.csv')
    rbcol = [c for c in kh[0] if c.startswith('r_bbi')][0]
    for x in kh:
        r = fnum(x[rbcol])
        if r is None:
            continue
        rows.append(dict(src='kh', src_row=int(x['row']), page=x['page_pdf'], study=x['author_study_as_printed'],
                         authors=authors_clean(x['author_study_as_printed']), year_printed=int(x['year']),
                         activity=x['topic'], N=int(x['N']), r=r, imeas='', sub='', note=x['notes'] or ''))
    # Randall & Wolff 1994 Table 1
    for x in rd(f'{EX}/rw_t1/final/table.csv'):
        it = {'BI': 'BI', 'BE': 'BE', 'Both': 'mixed', 'Unknown': 'unknown'}[x['intention_type']]
        rows.append(dict(src='rw', src_row=int(x['row']), page=x['page'], study=x['study_as_printed'],
                         authors=authors_clean(x['study_as_printed']), year_printed=int(x['year']),
                         activity=x['activity'], N=int(x['N'].replace(' ', '').replace('\u2009', '')),
                         r=fnum(x['r']), imeas=it, sub='', note=x['notes'] or '',
                         rw_time=x['time_category'], rw_selfreport=x['self_report'], rw_btype=x['behaviour_type']))
    # Sheeran & Orbell 1998 Table 1 (condom use)
    for x in rd(f'{EX}/so98_t1/final/table.csv'):
        iv = x['intention_vs_expectation']
        meas = 'BI' if iv.startswith('Intention') else ('BE' if iv.startswith('Expectation') else 'unknown')
        rv = x['r_intention_behaviour'].split('[')[0]
        rows.append(dict(src='so98', src_row=int(x['row']), page=x['page'], study=x['study_as_printed'],
                         authors=authors_clean(x['study_as_printed']), year_printed=int(x['year']),
                         activity='condom use; ' + x['respondent_sex'] + '; partner: ' + x['type_of_partner'],
                         N=int(x['N']), r=fnum(rv), imeas=meas, sub=x['respondent_sex'] + '|' + x['type_of_partner'],
                         note=x['notes'] or ''))
    # Cooke & French 2008 Table 2 (screening)
    for x in rd(f'{EX}/cf08_t2/final/table.csv'):
        rows.append(dict(src='cf08', src_row=int(x['row']), page=x['page'], study=x['study_as_printed'],
                         authors=authors_clean(x['author_heading_as_printed']), year_printed=int(x['year'][:4]),
                         activity='screening attendance: ' + x['screening_type'] + ' ' + x['subsample_as_printed'],
                         N=int(x['N']), r=fnum(x['r_intention_behaviour']), imeas='', sub=x['subsample_as_printed'],
                         note=x['notes'] or ''))
    # Scalco 2017 Table 2 (organic food), INT-BEH only
    for x in rd(f'{EX}/scalco17_t2/final/table.csv'):
        if x['id_printed'] == '-':
            continue
        r = fnum(x['r_int_beh'])
        if r is None:
            continue
        st = x['study_as_printed']
        rows.append(dict(src='scalco17', src_row=int(x['row']), page=x['page'], study=st,
                         authors=authors_clean(re.sub(r',\s*\d{4}.*$', '', st)), year_printed=int(x['year']),
                         activity='organic/sustainable food purchase ' + (re.search(r'\((.*)\)', st).group(1) if '(' in st else ''),
                         N=int(x['N']), r=r, imeas='', sub=(re.search(r'\((.*)\)', st).group(1) if '(' in st else ''),
                         note=x['notes'] or ''))
    # Sur 2022 Table 2 (PA with physical disability), IN-PA only
    for x in rd(f'{EX}/sur22_t2/final/table.csv'):
        r = fnum(x['r_int_beh'])
        if r is None:
            continue
        st = x['study_as_printed']
        rows.append(dict(src='sur22', src_row=int(x['row']), page=x['page'], study=st,
                         authors=[st.split(',')[0].split('(')[0].strip()], year_printed=int(x['year']),
                         activity='physical activity (physical disability) ' + (st.split(',')[1].split('(')[0].strip() if ',' in st else ''),
                         N=int(x['N']), r=r, imeas='', sub=(st.split(',')[1].split('(')[0].strip() if ',' in st else ''),
                         note=x['notes'] or ''))
    for r in rows:
        r['surname1'] = strip_acc(r['authors'][0]).replace(' ', '').replace("'", '').replace('-', '') if r['authors'] else ''
    return rows

if __name__ == '__main__':
    import sys
    sys.stdout.reconfigure(encoding='utf-8')
    rows = load()
    from collections import Counter
    print(Counter(r['src'] for r in rows))
    for r in rows:
        print(r['src'], r['src_row'], '|', r['authors'], r['year_printed'], '|', r['N'], r['r'], '|', r['activity'][:40], '|', r['imeas'])
