"""Build the ITT worked example (qtpR study-level checkpoint format).

Reads the reconciled extraction folders (read-only) and writes
samples.csv, reviews.csv, membership.csv, matching_log.csv,
unmatched_membership.csv and work/derived.json into build/itt/.
Run with: python -I -X utf8 build.py
"""
import os
import csv, json, math, re, unicodedata, statistics

ROOT = os.environ.get("QTP_ITT_ROOT", "chain/")  # folder holding extract/ and build/ (set QTP_ITT_ROOT)
EX = ROOT + "extract/"
OUT = ROOT + "build/itt/"

REL = {"RT": "RealisticThreat_to_Attitudes", "ST": "SymbolicThreat_to_Attitudes"}


def num(s):
    return float(str(s).replace(",", "").strip())


def norm_label(s):
    return s.replace("\u2013", "-").replace("\u2014", "-").strip()


def fold(s):
    s = unicodedata.normalize("NFKD", s)
    s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"[^a-z]", "", s.lower())


# ---------------------------------------------------------------- Knez papers
# paper_id -> (first-author surname, year in reference list, short author list,
#              title start, report type)
KP = {
    "akiyama2003": ("Akiyama", "2003", "Akiyama", "Explaining contemporary anti-immigration attitudes in Germany and the Netherlands", "dissertation"),
    "alexseev2011": ("Alexseev", "2011", "Alexseev", "Societal security, the security dilemma, and extreme anti-migrant hostility in Russia", "journal_article"),
    "alfarobeltran2018": ("Alfaro Beltran", "2018", "Alfaro Beltran", "Latino citizens' attitudes towards undocumented Latino immigrants", "dissertation"),
    "amit2015": ("Amit", "2015", "Amit, Achdut & Achdut", "Public attitudes toward policies related to labor migrants in Israel", "journal_article"),
    "awale2018": ("Awale", "2019", "Awale, Chan & Ho", "The influence of perceived warmth and competence on realistic threat and willingness for intergroup contact", "journal_article"),
    "badea2018": ("Badea", "2018", "Badea, Iyer & Aebischer", "National identification, endorsement of acculturation ideologies and prejudice", "journal_article"),
    "berg2010": ("Berg", "2010", "Berg", "Attitudes toward immigrants and immigration policy", "dissertation"),
    "berndsen2018": ("Berndsen", "2018", "Berndsen, Thomas & Pedersen", "Resisting perspective-taking", "journal_article"),
    "bizman2001": ("Bizman", "2001", "Bizman & Yinon", "Intergroup and interpersonal threats as determinants of prejudice", "journal_article"),
    "brylka2015": ("Brylka", "2015", "Brylka, Mahonen & Jasinskaja-Lahti", "National identification and attitudes towards Russian immigrants in Finland", "journal_article"),
    "canettinisim2008": ("Canetti-Nisim", "2008", "Canetti-Nisim, Ariely & Halperin", "Life, pocketbook, or culture", "journal_article"),
    "captari2019": ("Captari", "2019", "Captari et al.", "Prejudicial and welcoming attitudes toward Syrian refugees", "journal_article"),
    "caricati2017": ("Caricati", "2017", "Caricati, Mancini & Marletta", "The role of ingroup threat and conservative ideologies on prejudice against immigrants in two samples of Italian adults", "journal_article"),
    "ceadancona2018": ("Cea D'Ancona", "2018", "Cea D'Ancona", "What determines the rejection of immigrants through an integrative model", "journal_article"),
    "charlestoussaint2010": ("Charles-Toussaint", "2010", "Charles-Toussaint & Crowson", "Prejudice against international students", "journal_article"),
    "chrysanthaki2007": ("Chrysanthaki", "2007", "Chrysanthaki", "When the relationship between nationality and religion matters", "dissertation"),
    "constantin2019": ("Constantin", "2019", "Constantin & Cuadrado", "Perceived intergroup competition and adolescents' behavioural intentions toward minorities", "journal_article"),
    "cook2018": ("Cook", "2018", "Cook, Li, Newell, Cottrell & Neel", "The world is a scary place", "journal_article"),
    "croucher2013": ("Croucher", "2013", "Croucher", "Integrated threat theory and acceptance of immigrant assimilation", "journal_article"),
    "curseu2007": ("Curseu", "2007", "Curseu, Stoop & Schalk", "Prejudice toward immigrant workers among Dutch employees", "journal_article"),
    "doosje2009": ("Doosje", "2009", "Doosje, Zimmermann, Kupper, Zick & Meertens", "Terrorist threat and perceived Islamic support for terrorist attacks", "journal_article"),
    "ess_via_knez2020": ("ESS", "2002-2018", "European Social Survey Rounds 1-9 [Data set]", "ESS Round 1-9 data files", "public_dataset"),
    "dpes_via_knez2020": ("DPES", "1994-2012", "Thomassen (1994); Kamp et al. (1998); SKON et al. (2010, 2012) [Data sets]", "Dutch Parliamentary Election Studies", "public_dataset"),
    "gonzalez2010": ("Gonzalez", "2010", "Gonzalez, Sirlopu & Kessler", "Prejudice among Peruvians and Chileans", "journal_article"),
    "hitlan2007": ("Hitlan", "2007", "Hitlan, Carrillo, Zarate & Aikman", "Attitudes toward immigrant groups and the September 11 terrorist attacks", "journal_article"),
    "kang2017": ("Kang", "2017", "Kang", "Religious fundamentalism and attitudes toward immigrants and Syrian refugees", "dissertation"),
    "kauff2013": ("Kauff", "2013", "Kauff, Asbrock, Thorner & Wagner", "Side effects of multiculturalism", "journal_article"),
    "kauffwagner2012": ("Kauff", "2012", "Kauff & Wagner", "Valuable therefore not threatening", "journal_article"),
    "landmann2019": ("Landmann", "2019", "Landmann, Gaschler & Rohmann", "What is threatening about refugees?", "journal_article"),
    "leighton2012": ("Leighton", "2012", "Leighton", "The effects of symbolic and realistic threats on moral exclusion from the scope of justice", "dissertation"),
    "leongward2011": ("Leong", "2011", "Leong & Ward", "Intergroup perceptions and attitudes toward immigrants in a culturally plural society", "journal_article"),
    "lightbourn2000": ("Lightbourn", "2000", "Lightbourn", "When diasporas discriminate", "dissertation"),
    "lopezrodriguez2017": ("Lopez-Rodriguez", "2017", "Lopez-Rodriguez, Cuadrado & Navas", "I will help you because we are similar", "journal_article"),
    "madeira2018": ("Madeira", "2018", "Madeira, Pereira, Gama & Dias", "Justifying treatment bias", "journal_article"),
    "maher2017": ("Maher", "2017", "Maher, Aljafari & Maher", "The perceived threats from migrants and their effects on government service equality", "journal_article"),
    "mancini2018": ("Mancini", "2018", "Mancini, Bottura & Caricati", "The role of perception of threats, conservative beliefs and prejudice on prosocial behavioural intention in favour of asylum seekers", "journal_article"),
    "nshom2016": ("Nshom", "2016", "Nshom", "Predictors of Finnish adolescent's prejudice towards Russian immigrants", "journal_article"),
    "nshomcroucher2017": ("Nshom", "2017", "Nshom & Croucher", "Perceived threat and prejudice towards immigrants in Finland", "journal_article"),
    "pattison2019": ("Pattison", "2019", "Pattison & Davidson", "The role of perceived threat in Australians' endorsement of asylum-seeker policies", "journal_article"),
    "pearson2010": ("Pearson", "2010", "Pearson", "How 'undocumented workers' and 'illegal aliens' affect prejudice toward Mexican immigrants", "journal_article"),
    "raijman2004": ("Raijman", "2004", "Raijman & Semyonov", "Perceived threat and exclusionary attitudes towards foreign workers in Israel", "journal_article"),
    "ramsaypang2017": ("Ramsay", "2017", "Ramsay & Pang", "Anti-immigrant prejudice in rising East Asia", "journal_article"),
    "ridgemontoya2013": ("Ridge", "2013", "Ridge & Montoya", "Favorable contact during volunteer service", "journal_article"),
    "rossrouse2015": ("Ross", "2015", "Ross & Rouse", "Economic uncertainty, job threat, and the resiliency of the Millennial Generation's attitudes toward immigration", "journal_article"),
    "scheibner2009": ("Scheibner", "2009", "Scheibner & Morrison", "Attitudes towards Polish immigrants to the Republic of Ireland", "journal_article"),
    "schweitzer2005": ("Schweitzer", "2005", "Schweitzer, Perkoulidis, Krome, Ludlow & Ryan", "Attitudes towards refugees: The dark side of prejudice in Australia", "journal_article"),
    "spencerrodgers2002": ("Spencer-Rodgers", "2002", "Spencer-Rodgers & McGovern", "Attitudes toward the culturally different", "journal_article"),
    "stephan1998": ("Stephan", "1998", "Stephan, Ybarra, Martinez, Schwarzwald & Tur-Kaspa", "Prejudice toward immigrants to Spain and Israel", "journal_article"),
    "stephan1999": ("Stephan", "1999", "Stephan, Ybarra & Bachman", "Prejudice toward immigrants", "journal_article"),
    "sturmer2019": ("Sturmer", "2019", "Sturmer, Rohmann, Froehlich & van der Noll", "Muslim immigration, critical events, and the seeds of majority members' support for radical responses", "journal_article"),
    "thomsen2012": ("Thomsen", "2012", "Thomsen", "How does intergroup contact generate ethnic tolerance?", "journal_article"),
    "vedder2016": ("Vedder", "2016", "Vedder, Wenink & van Geel", "Explaining negative outgroup attitudes between native Dutch and Muslim youth", "journal_article"),
    "white2012": ("White", "2012", "White, Duck & Newcombe", "The impact of media reliance on the role of perceived threat", "journal_article"),
    "willisesqueda2017": ("Willis-Esqueda", "2017", "Willis-Esqueda, Delgado & Pedroza", "Patriotism and the impact on perceived threat and immigration attitudes", "journal_article"),
    "wirtz2016": ("Wirtz", "2016", "Wirtz, van der Pligt & Doosje", "Negative attitudes toward Muslims in The Netherlands", "journal_article"),
    "zagefka2013": ("Zagefka", "2013", "Zagefka, Nigbur, Gonzalez & Tip", "Why does ingroup essentialism increase prejudice against minority members?", "journal_article"),
    "zuhlkevanhulzen2016": ("Zuhlke van Hulzen", "2016", "Zuhlke van Hulzen", "Prejudice and negative behavioural intentions towards refugees", "unpublished_manuscript"),
}

# Knez asterisked papers that have no RT/ST rows (IA/NS only); used in matching log
KNEZ_OTHER = {
    ("voci", "2003"): "Voci & Hewstone (2003), asterisked in Knez's reference list but with no RT or ST row in Table 2 (Knez rows for it are in the IA/NS blocks only)",
    ("turoysmith", "2013"): "Turoy-Smith, Kane & Pedersen (2013), asterisked in Knez's reference list but with no RT or ST row in Table 2",
    ("koc", "2018"): "Koc & Anderson (2018), asterisked in Knez's reference list but with no RT or ST row in Table 2",
}

# printed label -> (paper_id, sample_id)
def map_label(lab, year):
    L = norm_label(lab)
    fixed = {
        "Akiyama (Dutch sample)": ("akiyama2003", "akiyama2003_nl"),
        "Akiyama (German sample)": ("akiyama2003", "akiyama2003_de"),
        "Alfaro Beltran": ("alfarobeltran2018", "alfarobeltran2018"),
        "Amit et al.": ("amit2015", "amit2015"),
        "Awale et al. (Study 1)": ("awale2018", "awale2018_s1"),
        "Badea et al.": ("badea2018", "badea2018"),
        "Berg (1994 survey data)": ("berg2010", "berg2010_1994survey"),
        "Berndsen et al. (Study 1)": ("berndsen2018", "berndsen2018_s1"),
        "Berndsen et al. (Study 2)": ("berndsen2018", "berndsen2018_s2"),
        "Bizman & Yinon": ("bizman2001", "bizman2001"),
        "Brylka et al.": ("brylka2015", "brylka2015"),
        "Canetti-Nisim et al.": ("canettinisim2008", "canettinisim2008"),
        "Captari et al.": ("captari2019", "captari2019"),
        "Caricati et al. (Sample 1)": ("caricati2017", "caricati2017_s1"),
        "Caricati et al. (Sample 2)": ("caricati2017", "caricati2017_s2"),
        "Cea D'Ancona (2008 sample)": ("ceadancona2018", "ceadancona2018_w2008"),
        "Cea D'Ancona (2010 sample)": ("ceadancona2018", "ceadancona2018_w2010"),
        "Cea D'Ancona (2012 sample)": ("ceadancona2018", "ceadancona2018_w2012"),
        "Charles-Toussaint & Crowson": ("charlestoussaint2010", "charlestoussaint2010"),
        "Constantin & Cuadrado (Ecuadorian targets)": ("constantin2019", "constantin2019_ecuadorian"),
        "Constantin & Cuadrado (Moroccan targets)": ("constantin2019", "constantin2019_moroccan"),
        "Cook et al. (Study 2)": ("cook2018", "cook2018_s2"),
        "Croucher (British sample)": ("croucher2013", "croucher2013_uk"),
        "Croucher (French sample)": ("croucher2013", "croucher2013_fr"),
        "Croucher (German sample)": ("croucher2013", "croucher2013_de"),
        "Curseu et al.": ("curseu2007", "curseu2007"),
        "Gonzalez et al. (Natives sample)": ("gonzalez2010", "gonzalez2010_natives"),
        "Hitlan et al. (Sample 1 - Mexican targets)": ("hitlan2007", "hitlan2007_s1"),
        "Kang (Study 1)": ("kang2017", "kang2017_s1"),
        "Kang (Study 2)": ("kang2017", "kang2017_s2"),
        "Kauff & Wagner (Study 1)": ("kauffwagner2012", "kauffwagner2012_s1"),
        "Kauff et al. (Study 3 - control group)": ("kauff2013", "kauff2013_s3control"),
        "Leighton (Study 1 - Mexican immigrants)": ("leighton2012", "leighton2012_s1"),
        "Leong & Ward": ("leongward2011", "leongward2011"),
        "Lightbourn": ("lightbourn2000", "lightbourn2000"),
        "Lopez-Rodriguez et al. (Study 2)": ("lopezrodriguez2017", "lopezrodriguez2017_s2"),
        "Madeira et al.": ("madeira2018", "madeira2018"),
        "Maher et al.": ("maher2017", "maher2017"),
        "Mancini et al.": ("mancini2018", "mancini2018"),
        "Nshom": ("nshom2016", "nshom2016"),
        "Nshom & Croucher": ("nshomcroucher2017", "nshomcroucher2017"),
        "Pattison & Davidson": ("pattison2019", "pattison2019"),
        "Pearson M.S": ("pearson2010", "pearson2010"),
        "Raijman & Semyonov": ("raijman2004", "raijman2004"),
        "Ridge & Montoya (Time 1)": ("ridgemontoya2013", "ridgemontoya2013_t1"),
        "Ross & Rouse": ("rossrouse2015", "rossrouse2015"),
        "Scheibner & Morrison (Sample 1)": ("scheibner2009", "scheibner2009_s1"),
        "Scheibner & Morrison (Sample 2)": ("scheibner2009", "scheibner2009_s2"),
        "Schweitzer et al.": ("schweitzer2005", "schweitzer2005"),
        "Spencer-Rodgers & McGovern": ("spencerrodgers2002", "spencerrodgers2002"),
        "St\u00fcrmer et al. (Study 2)": ("sturmer2019", "sturmer2019_s2"),
        "Thomsen": ("thomsen2012", "thomsen2012"),
        "Vedder et al. (Dutch sample)": ("vedder2016", "vedder2016_dutch"),
        "White et al. (Study 1)": ("white2012", "white2012_s1"),
        "White et al. (Study 2)": ("white2012", "white2012_s2"),
        "Willis-Esqueda et al. (Hipanic/Latino American sample)": ("willisesqueda2017", "willisesqueda2017_latino"),
        "Willis-Esqueda et al. (White American sample)": ("willisesqueda2017", "willisesqueda2017_white"),
        "Wirtz et al.": ("wirtz2016", "wirtz2016"),
        "Zagefka et al.": ("zagefka2013", "zagefka2013"),
        "Zuhlke van Hulzen": ("zuhlkevanhulzen2016", "zuhlkevanhulzen2016"),
        "Kamp et al. (DPES 1998)": ("dpes_via_knez2020", "dpes1998"),
        "Stichting Kiezersonderzoek Nederland (SKON) et al. (DPES 2010)": ("dpes_via_knez2020", "dpes2010"),
        "Stichting Kiezersonderzoek Nederland (SKON) et al. (DPES 2012)": ("dpes_via_knez2020", "dpes2012"),
        "Thomassen (DPES 1994)": ("dpes_via_knez2020", "dpes1994"),
    }
    if L in fixed:
        return fixed[L]
    m = re.match(r"ESS \(Round (\d)\)", L)
    if m:
        return ("ess_via_knez2020", "ess_r" + m.group(1))
    if L.startswith("Alexseev ("):
        return ("alexseev2011", "alexseev2011")
    if L.startswith("Chrysanthaki (Study 3"):
        return ("chrysanthaki2007", "chrysanthaki2007_s3")
    if L.startswith("Doosje et al."):
        return ("doosje2009", "doosje2009")
    m = re.match(r"Hitlan et al\. \(Sample (\d) - (Arab|Mexican) targets\)", L)
    if m:
        return ("hitlan2007", "hitlan2007_s" + m.group(1))
    m = re.match(r"Landmann et al\. \(Study (\d)\)", L)
    if m:
        return ("landmann2019", "landmann2019_s" + m.group(1))
    m = re.match(r"Ramsay & Pang \(Study (\d) - ", L)
    if m:
        return ("ramsaypang2017", "ramsaypang2017_s" + m.group(1))
    m = re.match(r"Stephan et al\. \((\w+) immigrants\)", L)
    if m:
        return ("stephan" + year, "stephan" + year + "_" + m.group(1).lower())
    raise KeyError(L)


AGG_NOTE = {
    "alexseev2011": "dependent rows aggregated: Knez prints separate threat measures of one survey (RT: economic threat N=262, territorial threat from the Chinese N=222, threat to state capacity N=245; ST: threat to national identity N=253); treated as one sample with listwise Ns; RT composite = mean of the 3 Z values, N set to the median row N (245) (assumption: one survey, because the labels name measures, not subsamples; counter-evidence: Knez's Table 3 RT N = 441,854 equals the row sum minus duplicates only if the three Alexseev rows are counted as distinct participants; not verifiable without the primary paper)",
    "doosje2009": "dependent rows aggregated: 3 outcomes (blatant prejudice, policy endorsement, subtle prejudice) of one sample with identical N = 1,409; composite = mean Z, se from the sample's own N",
    "hitlan2007_s2": "dependent rows aggregated: same participants rated Arab and Mexican targets (identical N = 140); composite = mean Z, se from the sample's own N",
    "hitlan2007_s3": "dependent rows aggregated: same participants rated Arab and Mexican targets (identical N = 180); composite = mean Z, se from the sample's own N",
    "ramsaypang2017_s1": "dependent rows aggregated: same participants rated Chinese, Filipino, South Asian and Western immigrants (identical N = 141); composite = mean Z, se from the sample's own N",
    "ramsaypang2017_s2": "dependent rows aggregated: same participants rated Chinese, Filipino, South Asian and Western immigrants (identical N = 299); composite = mean Z, se from the sample's own N",
    "chrysanthaki2007_s3": "dependent rows aggregated: same participants rated Albanian and Russian immigrants (identical N = 316); composite = mean Z, se from the sample's own N",
}

INDEP_NOTE = {
    "constantin2019": "Ecuadorian (N=117) and Moroccan (N=114) target rows treated as independent subsamples because their Ns differ (assumed between-subjects target assignment; not verifiable without the primary paper)",
    "stephan1998": "Ethiopian (N=114), Moroccan (N=97) and Russian (N=121) target rows treated as independent samples (different Ns; Spanish vs Israeli respondents)",
    "stephan1999": "Asian (N=117), Cuban (N=124) and Mexican (N=91) target rows treated as independent samples (different Ns)",
    "willisesqueda2017": "Latino and White American samples are distinct respondent groups",
    "hitlan2007": "Samples 1, 2 and 3 are distinct studies; target rows within Samples 2 and 3 are aggregated",
}


def load_knez(rel):
    f = EX + ("knez_rt" if rel == "RT" else "knez_st") + "/final/table.csv"
    out = []
    for r in csv.DictReader(open(f, encoding="utf-8")):
        if r["row_type"] != "study":
            continue
        out.append(dict(rel=rel, row=r["row"], page=r["page"], label=norm_label(r["study_as_printed"]),
                        year=r["year"], N=int(num(r["N"])), Z=num(r["Z"]), lo=num(r["ci_lower"]),
                        hi=num(r["ci_upper"]), zs=num(r["z_stat"]), mt=r["migrant_type"],
                        pub=r["public_dataset"], src_note=r["notes"]))
    return out


knez = {rel: load_knez(rel) for rel in ("RT", "ST")}

# ------------------------------------------------------------- row-level checks
row_checks = []
for rel, rows in knez.items():
    for x in rows:
        se_n = 1 / math.sqrt(x["N"] - 3)
        se_ci = (x["hi"] - x["lo"]) / 3.92
        se_z = x["Z"] / x["zs"] if x["zs"] != 0 else float("nan")
        x["se_n"], x["se_ci"], x["se_z"] = se_n, se_ci, se_z
        x["N_ci"] = 1 / se_ci ** 2 + 3
        # printed CI rounded to 2 dp: allow 0.01 / 3.92 of rounding plus 15 %
        bad = abs(se_ci - se_n) > 0.01 / 3.92 + 0.15 * se_n
        mid = (x["lo"] + x["hi"]) / 2
        x["ci_flag"] = bad
        row_checks.append(dict(rel=rel, label=x["label"], N=x["N"], se_n=se_n, se_ci=se_ci, se_z=se_z,
                               N_ci=x["N_ci"], ci_flag=bad, mid_off=abs(mid - x["Z"])))

# --------------------------------------------------------------- build samples
groups = {}
for rel, rows in knez.items():
    for x in rows:
        pid, sid = map_label(x["label"], x["year"])
        x["paper_id"], x["sample_id"] = pid, sid
        groups.setdefault((rel, sid), []).append(x)

RIEK_PAPERS = {"bizman2001": 7, "spencerrodgers2002": 60, "stephan1998": 67, "stephan1999": 66}
COWLING_PAPERS = {"schweitzer2005": 46, "mancini2018": 34, "zuhlkevanhulzen2016": 55}

ANOM = {
    ("RT", "Caricati et al. (Sample 2)"): "SOURCE ANOMALY: printed N = 679 but printed CI [0.66, 0.92] and z = 11.76 imply N of about 225-230 (Knez's CMA input apparently used Sample 1's N); se here uses the printed N",
    ("ST", "Caricati et al. (Sample 1)"): "SOURCE ANOMALY: printed N = 223 but printed CI [0.68, 0.83] and z = 19.71 imply N of about 680-690 (Knez's CMA input apparently used Sample 2's N); se here uses the printed N",
    ("RT", "Pattison & Davidson"): "SOURCE ANOMALY: RT and ST rows are identical (Z 1.05, CI [0.91, 1.18], z 15.58), possibly a duplicated row in the thesis; printed CI/z imply N of about 214-223 vs printed 255",
    ("ST", "Pattison & Davidson"): "SOURCE ANOMALY: RT and ST rows are identical (Z 1.05, CI [0.91, 1.18], z 15.58), possibly a duplicated row in the thesis; printed CI/z imply N of about 214-223 vs printed 255",
    ("RT", "ESS (Round 7)"): "SOURCE ANOMALY: RT and ST rows print the same Z (0.60), CI [0.59, 0.61] and z (118.33) with different N (39,034 vs 38,907); possible duplication",
    ("ST", "ESS (Round 7)"): "SOURCE ANOMALY: RT and ST rows print the same Z (0.60), CI [0.59, 0.61] and z (118.33) with different N (39,034 vs 38,907); possible duplication",
    ("RT", "ESS (Round 5)"): "printed CI [0.58, 0.59] is asymmetric around Z = 0.59 (rounding of an unrounded Z near 0.585)",
    ("ST", "ESS (Round 2)"): "CI printed without closing bracket ([0.62, 0.64)",
}

samples = []
for (rel, sid), xs in sorted(groups.items(), key=lambda kv: (kv[0][0], kv[0][1])):
    pid = xs[0]["paper_id"]
    years = {x["year"] for x in xs}
    mts = {x["mt"] for x in xs}
    assert len(years) == 1 and len(mts) == 1, (rel, sid, years, mts)
    year = int(years.pop())
    mt = mts.pop()
    Ns = [x["N"] for x in xs]
    if len(xs) == 1:
        N = Ns[0]
    elif len(set(Ns)) == 1:
        N = Ns[0]
    else:
        N = int(statistics.median(Ns))
    est = sum(x["Z"] for x in xs) / len(xs)
    se = 1 / math.sqrt(N - 3)
    rtype = KP[pid][4]
    if pid == "ess_via_knez2020":
        ds = "ESS_computed_by_Knez"
    elif pid == "dpes_via_knez2020":
        ds = "DPES_computed_by_Knez"
    else:
        ds = rtype
    published = ds not in ("ESS_computed_by_Knez", "DPES_computed_by_Knez")
    notes = []
    pages = sorted({x["page"] for x in xs})
    notes.append("Knez (2020) Table 2, %s block, p.%s, row%s %s" % (
        rel, "/".join(pages), "s" if len(xs) > 1 else "", ",".join(x["row"] for x in xs)))
    if sid in AGG_NOTE:
        notes.append(AGG_NOTE[sid])
    if pid in INDEP_NOTE and sid not in AGG_NOTE:
        notes.append(INDEP_NOTE[pid])
    for x in xs:
        a = ANOM.get((rel, x["label"]))
        if a:
            notes.append(a)
    if not published:
        notes.append("NOT A PUBLISHED SAMPLE: correlation computed by Knez (2020) from a public raw data set (%s; Knez p.17 and [Data set] reference); method not described; year = data-release year printed by Knez, the effect itself was first reported in 2020" % ("European Social Survey" if ds.startswith("ESS") else "Dutch Parliamentary Election Study"))
    if pid == "awale2018":
        notes.append("year 2018 as printed in Knez Table 2; Knez's reference list dates the article 2019")
    if pid == "berg2010":
        notes.append("1994 survey data first reported in a 2010 dissertation; year = 2010")
    if pid == "ceadancona2018":
        notes.append("survey wave analysed in a 2018 article; year = 2018")
    if pid == "mancini2018":
        notes.append("Cowling et al. (2019) list this study as Mancini (2017), manuscript under review; year = 2018 (Knez, published version)")
    if pid == "zuhlkevanhulzen2016":
        notes.append("unpublished manuscript (Knez and Cowling both cite it as unpublished)")
    if rtype == "dissertation":
        notes.append("doctoral dissertation (ProQuest)")
    member = []
    if pid in RIEK_PAPERS:
        member.append("Riek2006")
    if pid in COWLING_PAPERS:
        member.append("Cowling2019")
    samples.append(dict(
        sample_id=sid, paper_id=pid, relation=REL[rel], year=year,
        estimate="%.4f" % est, se="%.5f" % se, pooled_in="Knez2020", metric="fisher_z",
        notes="; ".join(notes), migrant_type=mt, data_source=ds,
        published="TRUE" if published else "FALSE", N=N, n_rows=len(xs),
        knez_labels=" | ".join(x["label"] for x in xs),
        knez_Z=" | ".join("%.2f" % x["Z"] for x in xs),
        knez_CI=" | ".join("[%.2f, %.2f]" % (x["lo"], x["hi"]) for x in xs),
        knez_N=" | ".join(str(x["N"]) for x in xs),
        year_effect_first_reported=year if published else 2020,
        paper_member_of=";".join(member),
    ))

# sort as qtp_samples would: relation, year, sample_id
samples.sort(key=lambda s: (s["relation"], s["year"], s["sample_id"]))

# consistency checks across relations for the same sample_id
by_sid = {}
for s in samples:
    by_sid.setdefault(s["sample_id"], []).append(s)
for sid, ss in by_sid.items():
    for key in ("paper_id", "year", "migrant_type", "data_source", "published"):
        assert len({str(s[key]) for s in ss}) == 1, (sid, key)
    assert ";" not in sid

cols = ["sample_id", "paper_id", "relation", "year", "estimate", "se", "pooled_in", "metric", "notes",
        "migrant_type", "data_source", "published", "N", "n_rows", "knez_labels", "knez_Z", "knez_CI",
        "knez_N", "year_effect_first_reported", "paper_member_of"]
with open(OUT + "samples.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=cols)
    w.writeheader()
    for s in samples:
        w.writerow(s)

# ------------------------------------------------------------------ DL helper
def dl(y, v):
    w = [1 / a for a in v]
    sw = sum(w)
    yf = sum(a * b for a, b in zip(w, y)) / sw
    Q = sum(a * (b - yf) ** 2 for a, b in zip(w, y))
    k = len(y)
    c = sw - sum(a * a for a in w) / sw
    t2 = max(0.0, (Q - (k - 1)) / c) if k > 1 else 0.0
    ws = [1 / (a + t2) for a in v]
    yr = sum(a * b for a, b in zip(ws, y)) / sum(ws)
    se = 1 / math.sqrt(sum(ws))
    I2 = max(0.0, (Q - (k - 1)) / Q) * 100 if Q > 0 else 0.0
    return dict(k=k, fe=yf, se_fe=1 / math.sqrt(sw), Q=Q, c=c, tau2=t2, tau=math.sqrt(t2), re=yr,
                se=se, lo=yr - 1.96 * se, hi=yr + 1.96 * se, I2=I2, zstat=yr / se)


derived = {}
# Knez: re-pool every printed row as Knez did (each row an independent effect)
for rel in ("RT", "ST"):
    xs = knez[rel]
    derived["knez_rows_" + rel] = dl([x["Z"] for x in xs], [1 / (x["N"] - 3) for x in xs])
    derived["knez_rows_cimpliedN_" + rel] = dl([x["Z"] for x in xs],
                                               [(1 / (x["N_ci"] - 3)) if x["ci_flag"] else 1 / (x["N"] - 3) for x in xs])
    derived["knez_rows_zimplied_" + rel] = dl([x["Z"] for x in xs], [x["se_z"] ** 2 for x in xs])
    for mt in ("Immigrant", "Refugee"):
        sub = [x for x in xs if x["mt"] == mt]
        derived["knez_rows_%s_%s" % (rel, mt)] = dl([x["Z"] for x in sub], [1 / (x["N"] - 3) for x in sub])
    pub = [x for x in xs if not x["pub"]]
    derived["knez_rows_published_" + rel] = dl([x["Z"] for x in pub], [1 / (x["N"] - 3) for x in pub])
    # back-solve tau from printed Q with the printed Ns
    w = [x["N"] - 3 for x in xs]
    c = sum(w) - sum(a * a for a in w) / sum(w)
    Qp = {"RT": 4348.11, "ST": 2816.80}[rel]
    derived["knez_tau_from_printedQ_" + rel] = math.sqrt((Qp - (len(xs) - 1)) / c)
    # pool aggregated independent samples
    ss = [s for s in samples if s["relation"] == REL[rel]]
    derived["samples_" + rel] = dl([float(s["estimate"]) for s in ss], [float(s["se"]) ** 2 for s in ss])
    ssp = [s for s in ss if s["published"] == "TRUE"]
    derived["samples_published_" + rel] = dl([float(s["estimate"]) for s in ssp], [float(s["se"]) ** 2 for s in ssp])
    # subgroup FE combination of the two printed subgroup rows -> Table 2 "Overall"
    sub_print = {"RT": [(0.52, 41.25), (0.76, 7.88)], "ST": [(0.52, 44.91), (0.70, 11.06)]}[rel]
    ws_ = [(zst / est) ** 2 for est, zst in sub_print]
    m = sum(a * e for a, (e, _) in zip(ws_, sub_print)) / sum(ws_)
    derived["knez_table2_overall_as_FE_of_subgroups_" + rel] = dict(est=m, se=1 / math.sqrt(sum(ws_)))

# Cowling: re-pool its three member studies from Knez's rows
cow_rows = {}
for rel in ("RT", "ST"):
    xs = [x for x in knez[rel] if x["paper_id"] in COWLING_PAPERS]
    cow_rows[rel] = [(x["label"], x["Z"], x["N"]) for x in xs]
    derived["cowling_repool_" + rel] = dl([x["Z"] for x in xs], [1 / (x["N"] - 3) for x in xs])
    else_ = [x for x in xs if x["paper_id"] != "schweitzer2005"]
    derived["cowling_elsewhere_repool_" + rel] = dl([x["Z"] for x in else_], [1 / (x["N"] - 3) for x in else_])
    w = [x["N"] - 3 for x in xs]
    c = sum(w) - sum(a * a for a in w) / sum(w)
    Qp = {"RT": 80.81, "ST": 13.78}[rel]
    t2 = (Qp - 2) / c
    vs = [1 / a for a in w]
    se_t = 1 / math.sqrt(sum(1 / (v + t2) for v in vs))
    derived["cowling_tau_from_printedQ_" + rel] = dict(c=c, tau2=t2, tau=math.sqrt(t2), se_implied=se_t)
derived["cowling_rows"] = cow_rows

# Riek: DL approximation assuming equal N per sample
riek = {"RT": dict(r=0.42, k=38, N=37516, Q=794.72), "ST": dict(r=0.45, k=53, N=30004, Q=916.73)}
for rel, d in riek.items():
    nbar = d["N"] / d["k"]
    v = 1 / (nbar - 3)
    t2 = max(0.0, (d["Q"] - (d["k"] - 1)) * v / (d["k"] - 1))
    se = math.sqrt((v + t2) / d["k"])
    se_fe = 1 / math.sqrt(d["N"] - 3 * d["k"])
    derived["riek_" + rel] = dict(z=math.atanh(d["r"]), z_lo=math.atanh(d["r"] - 0.005), z_hi=math.atanh(d["r"] + 0.005),
                                  nbar=nbar, v=v, tau2=t2, tau=math.sqrt(t2), se=se, se_fe=se_fe,
                                  I2=(d["Q"] - (d["k"] - 1)) / d["Q"] * 100, **d)

# ----------------------------------------------------------------- reviews
cow_se = {"RT": (1.61 - 0.61) / 3.92, "ST": (1.18 - 0.77) / 3.92}
knez_se = {"RT": (0.58 - 0.53) / 3.92, "ST": (0.56 - 0.52) / 3.92}
reviews = []
for rel in ("RT", "ST"):
    d = derived["riek_" + rel]
    reviews.append(dict(
        review_id="Riek2006", relation=REL[rel], year=2006, cutoff_year=2005,
        estimate="%.4f" % d["z"], se="%.4f" % d["se"], tau="%.4f" % d["tau"], k=d["k"], model="random",
        kind="review", corrected="FALSE", metric="fisher_z",
        label=("Riek, Mania & Gaertner (2006) PSPR 10:336, Table 1 p.8 (printed p.342): %s threat -> outgroup attitudes, "
               "all outgroups; average weighted r = .%02d (k = %d samples, N = %s, Qw = %.2f); estimate = atanh(r). "
               "No SE/CI/tau printed: se and tau are DerSimonian-Laird approximations assuming equal N per sample "
               "(Nbar = %.0f): tau^2 = (Qw - (k-1))/((k-1)/v), se = sqrt((v + tau^2)/k); tau is approximate and a lower "
               "bound under that assumption. Cutoff 2005 INFERRED (no search dates printed; latest asterisked reference 2005)."
               % ("realistic" if rel == "RT" else "symbolic", round(d["r"] * 100), d["k"], format(d["N"], ","), d["Q"], d["nbar"]))))
for rel in ("RT", "ST"):
    t = derived["cowling_tau_from_printedQ_" + rel]
    est = {"RT": 1.11, "ST": 0.98}[rel]
    ci = {"RT": "[0.61, 1.61]", "ST": "[0.77, 1.18]"}[rel]
    Qp = {"RT": 80.81, "ST": 13.78}[rel]
    I2 = {"RT": 97.53, "ST": 85.48}[rel]
    reviews.append(dict(
        review_id="Cowling2019", relation=REL[rel], year=2019, cutoff_year=2017,
        estimate="%.4f" % est, se="%.4f" % cow_se[rel], tau="%.4f" % t["tau"], k=3, model="random",
        kind="review", corrected="FALSE", metric="fisher_z",
        label=("Cowling, Anderson & Ferguson (2019) J Refugee Studies 32:502, Table 1 p.33: %s threat, refugees and asylum "
               "seekers only; Fisher's Z = %.2f %s (k = 3, N = 636, Qw = %.2f, I2 = %.2f); se = CI width/3.92. tau not "
               "printed: DL tau from the printed Qw and the three members' Ns (261, 200, 175 from Knez Table 2), "
               "tau^2 = (Qw - 2)/c with c = %.1f. Cutoff 2017 STATED (database search April 2017). Year 2019 = volume year "
               "(accepted manuscript, DOI 10.1093/jrs/fey062; advance access probably 2018)."
               % ("realistic" if rel == "RT" else "symbolic", est, ci, Qp, I2, t["c"]))))
for rel in ("RT", "ST"):
    d = derived["knez_rows_" + rel]
    est = {"RT": 0.55, "ST": 0.54}[rel]
    ci = {"RT": "[.53, .58]", "ST": "[.52, .56]"}[rel]
    reviews.append(dict(
        review_id="Knez2020", relation=REL[rel], year=2020, cutoff_year=2020,
        estimate="%.4f" % est, se="%.4f" % knez_se[rel], tau="%.4f" % d["tau"], k=sum(1 for s in samples if s["relation"] == REL[rel]),  # independent samples (verification fix V1)
        model="random", kind="review", corrected="FALSE", metric="fisher_z",
        label=("Knez (2020) unpublished honours thesis, Table 3 p.31: %s threat -> negative attitudes toward migrant "
               "groups (immigrants and refugees); random-effects Fisher's Z = .%02d %s; se = CI width/3.92. k = %d "
               "independent samples in samples.csv, all of them members (Knez prints k = %d effect rows, counting "
               "dependent rows of one sample separately; same convention as the TPB example). tau not printed: DL "
               "re-pool of all printed Table 2 rows gives tau = %.4f (re-pooled Z = %.3f). "
               "Cutoff 2020 STATED (search 1 April 2020)."
               % ("realistic" if rel == "RT" else "symbolic", round(est * 100), ci,
                  sum(1 for s in samples if s["relation"] == REL[rel]), {"RT": 93, "ST": 87}[rel], d["tau"], d["re"]))))

rcols = ["review_id", "relation", "year", "cutoff_year", "estimate", "se", "tau", "k", "model", "kind",
         "corrected", "metric", "label"]
with open(OUT + "reviews.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=rcols)
    w.writeheader()
    for r in reviews:
        w.writerow(r)

# ------------------------------------------------------- review lists / matching
def read_list(name):
    f = EX + name + "/final/studies.csv"
    return list(csv.DictReader(open(f, encoding="utf-8", errors="replace")))

riek_list = read_list("riek06_list")
cow_list = read_list("cowling19_list")

# target domain of each Riek entry, coded from the printed title only (plus Knez inclusion)
RIEK_DOMAIN = {
    1: "unclear from title", 2: "race/affirmative action", 3: "gender/affirmative action", 4: "gender",
    5: "illness stigma (cancer/AIDS)", 6: "unclear from title", 7: "migrants (per Knez inclusion)",
    8: "race", 9: "unclear from title", 10: "unclear from title", 11: "unclear from title",
    12: "unclear from title", 13: "unclear from title", 14: "ethnicity (Native/White Canadians)",
    15: "migrants (illegal Latino immigrants)", 16: "unclear from title", 17: "unclear from title",
    18: "nationality (Mexico)", 19: "unclear from title", 20: "nationality (Britain)",
    21: "migrants (asylum seekers)", 22: "migrants (immigrants)", 23: "migrants (immigrants)",
    24: "unclear from title", 25: "unclear from title", 26: "unclear from title", 27: "unclear from title",
    28: "unclear from title", 29: "unclear from title", 30: "unclear from title", 31: "organisational groups",
    32: "ethnicity (Asian Americans)", 33: "sexual orientation", 34: "religion", 35: "ethnicity (Aboriginals, Asians, Arabs)",
    36: "unclear from title", 37: "migrants (immigration policy)", 38: "unclear from title", 39: "religion",
    40: "race/affirmative action", 41: "unclear from title", 42: "gender and sexual orientation",
    43: "ethnicity (ethnic attitudes)", 44: "unclear from title", 45: "unclear from title", 46: "gender",
    47: "sexual orientation", 48: "migrants (anti-immigrant prejudice)", 49: "race", 50: "illness/sexuality (AIDS)",
    51: "sexual orientation", 52: "migrants (Proposition 187, illegal immigrants)", 53: "unclear from title",
    54: "gender", 55: "migrants (foreign workers)", 56: "unclear from title", 57: "unclear from title",
    58: "unclear from title", 59: "migrants (international students)", 60: "migrants (international students, per Knez)",
    61: "unclear from title (no title printed; journal is Psychology of Women Quarterly)", 62: "race", 63: "migrants (immigrants)", 64: "unclear from title",
    65: "ethnicity (Asian- and Hispanic-Americans)", 66: "migrants (immigrants)", 67: "migrants (immigrants)",
    68: "gender", 69: "unclear from title", 70: "migrants (immigrants)", 71: "migrants (xenophobia)",
    72: "race", 73: "unclear from title", 74: "migrants (immigration policy)", 75: "sexual orientation",
    76: "unclear from title",
}

RIEK_MIGRANT_REASON = {
    15: "migrant study not in Knez (reason not stated by Knez)",
    21: "migrant study (unpublished data) not in Knez",
    22: "migrant book chapter not in Knez (Knez required original empirical data; chapters may not qualify)",
    23: "migrant study not in Knez (possibly an experimental competition manipulation, Knez exclusion (f))",
    37: "migrant study not in Knez (reason not stated by Knez)",
    48: "migrant study not in Knez (reason not stated by Knez)",
    52: "migrant study not in Knez (reason not stated by Knez)",
    55: "migrant study not in Knez (Hebrew-language journal Megamot; Knez required English)",
    59: "migrant study (international students) not in Knez",
    63: "migrant study (manuscript in preparation in 2004) not in Knez",
    70: "Knez paper (asterisked) but with no RT/ST row in Knez Table 2",
    71: "migrant study not in Knez (reason not stated by Knez)",
    74: "migrant study not in Knez (reason not stated by Knez)",
}

knez_key = {}
for pid, meta in KP.items():
    if meta[4] == "public_dataset":
        continue
    knez_key.setdefault((fold(meta[0]), meta[1]), []).append(pid)
knez_surname = {}
for pid, meta in KP.items():
    if meta[4] == "public_dataset":
        continue
    knez_surname.setdefault(fold(meta[0]), []).append(pid)

log = []
unmatched = []
membership = []

knez_rel = {}
for s in samples:
    knez_rel.setdefault(s["paper_id"], set()).add(s["relation"])

def add_membership(rid, pid, note):
    for rel in sorted(knez_rel[pid]):
        membership.append(dict(review_id=rid, sample_id="", paper_id=pid, relation=rel, notes=note))

for e in riek_list:
    row = int(e["row"])
    sur = fold(e["first_author_surname"])
    yr = re.sub(r"[ab]$", "", e["year"])
    entry = "%s (%s). %s" % (e["authors_as_printed"], e["year"], e["title_start"])
    cand = knez_key.get((sur, yr), [])
    # Stephan entries need co-author check: only 66 (Ybarra & Bachman 1999) and 67 (Ybarra, Martinez ... 1998)
    if row in (7, 60, 66, 67):
        pid = {7: "bizman2001", 60: "spencerrodgers2002", 66: "stephan1999", 67: "stephan1998"}[row]
        assert pid in cand, (row, cand)
        basis = "first-author surname + year + co-authors + title agree with Knez reference list"
        if row == 67:
            basis += " (Riek title 'Prejudice toward immigrants in Spain and Israel'; Knez 'Prejudice toward immigrants to Spain and Israel: An integrated threat theory analysis')"
        nsam = {"RT": sum(1 for s in samples if s["paper_id"] == pid and s["relation"] == REL["RT"]),
                "ST": sum(1 for s in samples if s["paper_id"] == pid and s["relation"] == REL["ST"])}
        log.append(dict(direction="review_list_to_knez", review_id="Riek2006", list_row=row, list_entry=entry,
                        knez_paper_id=pid, decision="match", confidence="high", basis=basis,
                        notes="paper-level membership; Riek's list does not say which threat types each paper contributed to, so the paper is assumed pooled for both RT and ST (Knez samples: RT %d, ST %d); N cannot be checked without Riek's online appendix" % (nsam["RT"], nsam["ST"])))
        add_membership("Riek2006", pid, "Riek asterisked reference list row %d (PDF p.%s); paper-level match on author + year + title; relation assumed (Riek's list is not relation-specific); N not checkable (per-study data only in Riek's online appendix)" % (row, e["page"]))
        continue
    dom = RIEK_DOMAIN[row]
    near = [p for p in knez_surname.get(sur, []) if p not in cand]
    if cand:
        dec, reason = "no_match", "surname + year agree with Knez %s but co-authors/title differ" % ",".join(cand)
    elif (sur, yr) in KNEZ_OTHER:
        dec, reason = "no_match", KNEZ_OTHER[(sur, yr)]
    elif near:
        dec, reason = "no_match", "same first-author surname as Knez paper(s) %s but different year/title" % ",".join(near)
    else:
        dec, reason = "no_match", "no Knez paper with this first author"
    if row in RIEK_MIGRANT_REASON:
        why = RIEK_MIGRANT_REASON[row]
    elif dom.startswith("unclear"):
        why = "not a Knez paper; target outgroup not identifiable from the title (not checked further)"
    else:
        why = "not a Knez paper; target outgroup (%s) is outside Knez's migrant scope" % dom
    log.append(dict(direction="review_list_to_knez", review_id="Riek2006", list_row=row, list_entry=entry,
                    knez_paper_id="", decision=dec, confidence="high", basis=reason,
                    notes="target domain coded from title: %s; %s" % (dom, why)))
    unmatched.append(dict(review_id="Riek2006", list_row=row, first_author=e["first_author_surname"], year=e["year"],
                          authors_as_printed=e["authors_as_printed"], title_start=e["title_start"], relation="",
                          target_domain_from_title=dom, in_knez_reference_list="yes" if (sur, yr) in KNEZ_OTHER else "no",
                          reason=why))

COW_MEMBER = {
    46: ("schweitzer2005", "match", "high",
         "surname + year + title agree with Knez; Cowling Table 2 Australia/Published subgroup (k = 1) prints RT 1.53 [1.41, 1.65] and ST 1.16 [1.04, 1.28], identical to Knez's Schweitzer et al. rows (ST lower bound 1.03 in Knez); Cowling p.7 cites Schweitzer et al. (2005) for symbolic and realistic threat"),
    34: ("mancini2018", "match_year_differs", "high",
         "Cowling lists MANCINI, T. (2017), manuscript under review; Knez lists Mancini, Bottura & Caricati (2018), Current Psychology, with the same title; Cowling's Elsewhere/Unpublished subgroup (k = 2) RT 0.90 [0.46, 1.34] and ST 0.88 [0.74, 1.02] are reproduced by DL-pooling Knez's Mancini and Zuhlke van Hulzen rows (see validation.md)"),
    55: ("zuhlkevanhulzen2016", "match", "high",
         "surname + year + title agree (unpublished manuscript in both); second member of the Elsewhere/Unpublished subgroup (k = 2) reproduced from Knez rows"),
}
COW_REJECT = {
    15: "alternative candidate for the single published threat study rejected: Cowling p.21 reports 1 published + 2 unpublished threat studies, the Australian/published k = 1 subgroup values equal Knez's Schweitzer et al. row exactly, and the three-study N (261 + 200 + 175 = 636) equals Cowling's N",
    32: "alternative candidate rejected (same evidence as row 15)",
    48: "alternative candidate rejected (same evidence as row 15)",
}
for e in cow_list:
    row = int(e["row"])
    entry = "%s (%s). %s" % (e["authors_as_printed"], e["year"], e["title_start"])
    sur = fold(e["first_author_surname"])
    yr = re.sub(r"[ab]$", "", e["year"])
    if row in COW_MEMBER:
        pid, dec, conf, basis = COW_MEMBER[row]
        log.append(dict(direction="review_list_to_knez", review_id="Cowling2019", list_row=row, list_entry=entry,
                        knez_paper_id=pid, decision=dec, confidence=conf, basis=basis,
                        notes="member of Cowling's threat analyses (k = 3, N = 636 for both RT and ST, Table 1 p.33); sample-level identity confirmed by N and by reproducing Cowling's pooled values and Qw from Knez's rows"))
        add_membership("Cowling2019", pid, "Cowling reference row %d; one of the k = 3 threat studies (Table 1 p.33: k = 3, N = 636); identity inferred from Table 2 subgroups and confirmed numerically (N sum 636; DL re-pool reproduces Z, CI and Qw)" % row)
        continue
    if row in COW_REJECT:
        log.append(dict(direction="review_list_to_knez", review_id="Cowling2019", list_row=row, list_entry=entry,
                        knez_paper_id="", decision="rejected_candidate", confidence="high", basis=COW_REJECT[row],
                        notes="not in Knez's RT/ST rows either"))
        continue
    extra = ""
    if (sur, yr) in KNEZ_OTHER:
        extra = "; " + KNEZ_OTHER[(sur, yr)]
    if sur == "koc":
        extra = "; Knez cites Koc & Anderson (2018) with a different title; no RT/ST rows in Knez either way"
    log.append(dict(direction="review_list_to_knez", review_id="Cowling2019", list_row=row, list_entry=entry,
                    knez_paper_id="", decision="not_a_threat_study", confidence="high",
                    basis="on Cowling's asterisked list (all correlates) but not one of the k = 3 threat studies",
                    notes="not a member for RT/ST" + extra))

# Knez side: every Knez RT/ST paper against each review
riek_matched = set(RIEK_PAPERS)
for pid, meta in sorted(KP.items()):
    if pid not in knez_rel:
        continue
    yrs = sorted({s["year"] for s in samples if s["paper_id"] == pid})
    ylab = "%d" % yrs[0] if len(yrs) == 1 else "%d-%d" % (yrs[0], yrs[-1])
    mts = sorted({s["migrant_type"] for s in samples if s["paper_id"] == pid})
    rels = ";".join(sorted(knez_rel[pid]))
    entry = "%s (%s). %s [%s; %s; %s]" % (meta[2], meta[1], meta[3], meta[4], "/".join(mts), rels)
    # Riek
    if pid in riek_matched:
        dec, basis = "match", "see review_list_to_knez row %d" % RIEK_PAPERS[pid]
    elif meta[4] == "public_dataset":
        dec = "no_match"
        basis = "computed by Knez from public data; samples dated %s; Riek lists no ESS/DPES analysis" % ylab
    elif yrs[0] > 2005:
        dec, basis = "no_match", "published %s, after Riek's inferred cutoff (2005)" % ylab
    else:
        cands = knez_surname.get(fold(meta[0]), [])
        rs = [int(e["row"]) for e in riek_list if fold(e["first_author_surname"]) == fold(meta[0])]
        dec = "no_match"
        basis = "dated %s (on or before Riek's cutoff) but not on Riek's asterisked list%s; qtpR status relative to Riek: %s" % (
            ylab, (" (same-surname Riek rows %s rejected: different year/co-authors)" % rs) if rs else "",
            "missed" if yrs[-1] < 2005 else "cutoff_year")
    log.append(dict(direction="knez_to_review_list", review_id="Riek2006", list_row="", list_entry=entry,
                    knez_paper_id=pid, decision=dec, confidence="high", basis=basis, notes=""))
    # Cowling
    if pid in COWLING_PAPERS:
        dec, basis = ("match_year_differs" if pid == "mancini2018" else "match"), "see review_list_to_knez row %d" % COWLING_PAPERS[pid]
    elif "Refugee" not in mts:
        dec, basis = "no_match", "immigrant targets only: outside Cowling's refugee/asylum-seeker scope"
    elif meta[4] == "public_dataset":
        dec, basis = "no_match", "refugee rows computed by Knez from DPES public data (samples dated %s); not in Cowling" % ylab
    elif yrs[0] > 2017:
        dec, basis = "no_match", "refugee study dated %s, after Cowling's stated cutoff (April 2017)" % ylab
    else:
        dec, basis = "no_match", "refugee study dated %s (Cowling cutoff 2017) not among Cowling's k = 3 threat studies and not on its list" % ylab
    log.append(dict(direction="knez_to_review_list", review_id="Cowling2019", list_row="", list_entry=entry,
                    knez_paper_id=pid, decision=dec, confidence="high", basis=basis, notes=""))

lcols = ["direction", "review_id", "list_row", "list_entry", "knez_paper_id", "decision", "confidence", "basis", "notes"]
with open(OUT + "matching_log.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=lcols)
    w.writeheader()
    for r in log:
        w.writerow(r)

mcols = ["review_id", "sample_id", "paper_id", "relation", "notes"]
with open(OUT + "membership.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=mcols)
    w.writeheader()
    for r in membership:
        w.writerow(r)

ucols = ["review_id", "list_row", "first_author", "year", "authors_as_printed", "title_start", "relation",
         "target_domain_from_title", "in_knez_reference_list", "reason"]
with open(OUT + "unmatched_membership.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=ucols)
    w.writeheader()
    for r in unmatched:
        w.writerow(r)

derived["row_checks_flagged"] = [r for r in row_checks if r["ci_flag"]]
derived["row_checks_ratio"] = {rel: sorted(r["se_ci"] / r["se_n"] for r in row_checks if r["rel"] == rel) for rel in ("RT", "ST")}
derived["counts"] = dict(
    knez_rows={rel: len(knez[rel]) for rel in knez},
    samples={rel: sum(1 for s in samples if s["relation"] == REL[rel]) for rel in ("RT", "ST")},
    samples_unpublished={rel: sum(1 for s in samples if s["relation"] == REL[rel] and s["published"] == "FALSE") for rel in ("RT", "ST")},
    samples_refugee={rel: sum(1 for s in samples if s["relation"] == REL[rel] and s["migrant_type"] == "Refugee") for rel in ("RT", "ST")},
    unique_samples=len(by_sid), papers=len({s["paper_id"] for s in samples}),
    membership=len(membership), unmatched=len(unmatched), log=len(log),
    riek_members={rel: sum(1 for s in samples if s["relation"] == REL[rel] and "Riek2006" in s["paper_member_of"]) for rel in ("RT", "ST")},
    cowling_members={rel: sum(1 for s in samples if s["relation"] == REL[rel] and "Cowling2019" in s["paper_member_of"]) for rel in ("RT", "ST")},
    aggregated=[(s["relation"], s["sample_id"], s["n_rows"]) for s in samples if s["n_rows"] > 1],
)
json.dump(derived, open(OUT + "work/derived.json", "w", encoding="utf-8"), indent=1, default=str)
print(json.dumps(derived["counts"], indent=1))
for k in sorted(derived):
    if isinstance(derived[k], dict) and "re" in derived[k]:
        d = derived[k]
        print("%-40s k=%3d re=%.4f se=%.4f [%.4f, %.4f] tau=%.4f Q=%.2f I2=%.2f fe=%.4f" % (
            k, d["k"], d["re"], d["se"], d["lo"], d["hi"], d["tau"], d["Q"], d["I2"], d["fe"]))
for k in ("riek_RT", "riek_ST", "cowling_tau_from_printedQ_RT", "cowling_tau_from_printedQ_ST",
          "knez_tau_from_printedQ_RT", "knez_tau_from_printedQ_ST",
          "knez_table2_overall_as_FE_of_subgroups_RT", "knez_table2_overall_as_FE_of_subgroups_ST"):
    print(k, derived[k])
print("flagged rows:", [(r["rel"], r["label"], round(r["N_ci"])) for r in derived["row_checks_flagged"]])
