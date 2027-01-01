"""Give every primary paper in lists/*.csv one key, so that the lists of the
meta-analyses of planned behavior can be compared.

Run from the top folder of the repository:
    python -I data-raw/tpb-overlap/match.py

Reads   lists/*.csv (one file per meta-analysis, one line per listed study)
Writes  studies.csv       every line with its study_key
        matching_log.csv  every decision that is not an exact match
        uncertain.csv     the lines whose match is uncertain, with the key they
                          get when the uncertain match is read as "different"

The column relations is copied from the lists, with one addition: "not
Int_to_Beh" where the list notes that the sample had no measure of behavior.

The unit is the paper, not the sample: several samples of one paper share a
key. Keys follow data-raw/tpb-ib: Ajzen1971, AjzenMadden1986, AjzenEtAl1982.
When two papers would get the same "EtAl" key, further surnames are added. A
letter (1999a) is a letter of this file where PAPERS below defines it, and
otherwise the letter that the list prints.

Two lines are the same paper without a log entry when first author, all listed
co-authors and year agree. The letters a, b, ... are never compared between
lists, because each meta-analysis assigns its own. Where a letter or a second
paper by the same authors in the same year exists, the paper was identified
from the journal printed in the reference list of that meta-analysis.

Check made by hand on 2027-01-01: for every author-year key found in two or
more lists, the references in the PDFs were compared. That check separated
four papers that authors and year alone would have merged (Brickell 2006,
Rhodes & Courneya 2003, Richard 1996, Courneya & McAuley 1994). Keys that
occur in one list only were not checked, and a few references could not be
read because of the text layer of the PDF.
"""
import csv
import glob
import itertools
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.relpath(os.path.abspath(__file__)))
ANY = "*"

# ---- Decisions made by hand ------------------------------------------------

# (source, authors as printed, year, authors used for matching, step, reason)
ALIASES = [
    ("Albarracin2001", "Basen-Enquist; Parcel", "1992", "Basen-Engquist; Parcel", "spelling", "misprint of Basen-Engquist"),
    ("Albarracin2001", "Breakwell; Millward; Fife-Schaw", "1994", "Breakwell; Millward; Fife-Shaw", "spelling", "two spellings of Fife-Schaw; N = 63 in both reviews"),
    ("Albarracin2001", "Corby; Schneider-Jamner; Welwitschia", "1996", "Corby; Schneider Jamner; Wolitski", "spelling", "third author misprinted; first two authors and year agree"),
    ("Albarracin2001", "Richard; Van der Plight; de Vries", "1995", "Richard; van der Pligt; de Vries", "spelling", "misprint of van der Pligt; same journal and pages"),
    ("GodinKok1996", "Richard; Van des Pligt; De Vries", "1995", "Richard; van der Pligt; de Vries", "spelling", "misprint of van der Pligt; same journal"),
    ("Bamberg2007", "Bossinnette; Contento", "2001", "Bissonnette; Contento", "spelling", "misprint of Bissonnette"),
    ("ArmitageConner2001", "Boissoneault; Godin", "1990", "Boissonneault; Godin", "spelling", "one n missing"),
    ("Kim1993b", "Chassin; et al.", "1981", "Chassin; Corty; Presson; et al.", "truncated authors", "only the first author in the table; the reference list names the same co-authors, and no other Chassin paper of 1981 is listed"),
    ("Cooke2016", "Cooke; Sniehotta; Schuez", "2007", "Cooke; Sniehotta; Schuz", "spelling", "umlaut written as ue"),
    ("Hausenblas1997", "Dzewaltoski", "1989", "Dzewaltowski", "spelling", "misprint of Dzewaltowski"),
    ("Hausenblas1997", "Dzewaltoski; Noble; Shaw", "1990", "Dzewaltowski; Noble; Shaw", "spelling", "misprint of Dzewaltowski"),
    ("Cooke2016", "Elliot; Ainsworth", "2012", "Elliott; Ainsworth", "spelling", "one t missing"),
    ("McEachan2016", "Elliott; Thomson", "2010", "Elliott; Thompson", "spelling", "two spellings of the second author; N = 1,403 in both reviews"),
    ("Manning2009", "Gardner; Hausenblas", "2004", "Ellis Gardner; Hausenblas", "spelling", "double surname shortened; same title and journal"),
    ("Kim1993b", "Fredericks; Dossett", "1983", "Fredricks; Dossett", "spelling", "same alias as in data-raw/tpb-ib"),
    ("Bamberg2007", "Gärling; Fuji; Gärling; et al.", "2003", "Gärling; Fujii; Gärling; et al.", "spelling", "one i missing"),
    ("DownsHausenblas2005", "Godin; Valois; Shepard; et al.", "1987", "Godin; Valois; Shephard; et al.", "spelling", "misprint of Shephard"),
    ("Kim1993b", "Hoostraten; Haan; Horst", "1985", "Hoogstraten; De Haan; Ter Horst", "spelling", "same alias as in data-raw/tpb-ib"),
    ("Notani1998", "Kimiciek", "1992", "Kimiecik", "spelling", "two letters exchanged"),
    ("OuelletteWood1998", "Macy; Brown", "1983", "Macey; Brown", "spelling", "one e missing"),
    ("ArmitageConner2001", "Morrison; Rogers-Gillmore; Baker", "1995", "Morrison; Gillmore; Baker", "spelling", "double surname of the second author shortened in other lists"),
    ("Sheeran1998", "Morrison; Rogers Gillmore; Baker", "1995", "Morrison; Gillmore; Baker", "spelling", "double surname of the second author shortened in other lists"),
    ("GodinKok1996", "Sparks; Hedderly; Shepherd", "1992", "Sparks; Hedderley; Shepherd", "spelling", "one e missing"),
    ("ArmitageConner2001", "Træn; Nordlund", "1993", "Træen; Nordlund", "spelling", "one e missing"),
    ("Hausenblas1997", "Wankel; Mummery; Stephans; et al.", "1994", "Wankel; Mummery; Stephens; et al.", "spelling", "misprint of Stephens"),
    ("Kim1993b", "Wilson; Matthews; Harvey", "1975", "Wilson; Mathews; Harvey", "spelling", "two spellings of Mathews"),
    ("Cooke2016", "Woolfsen; Maguire", "2010", "Woolfson; Maguire", "spelling", "misprint of Woolfson"),
    ("VanDenPutte1993", "Echebarria Echabe; Paez Rovira; Valencia Garate", "1988", "Echebarria; Paez; Valencia", "spelling", "both Spanish surnames printed; same title and journal"),
    ("Bamberg2007", "Tanner; Wölfing Kast", "2003", "Tanner; Kast", "spelling", "double surname shortened; same title and journal"),
    ("Tang2025", "Tylus; Quick", "2017", "Reynolds-Tylus; Quick", "spelling", "double surname of the first author shortened; same title, journal and pages"),
    ("Conner2015", "McMillan; Conner; Higgins", "2005", "McMillan; Higgins; Conner", "author order", "second and third author exchanged; same authors, year and behavior (smoking)"),
    ("McEachan2016", "Schutz; Godin; Vezina-Im; et al.", "2011", "Schutz; Godin; Kok; et al.", "author order", "the third author (Kok) is left out in this list; same title, journal and pages"),
]

# (source, authors as printed, year, year used for matching, decision, reason)
YEARS = [
    ("DownsHausenblas2005", "Ellis Gardner; Hausenblas", "in press", "2004", "same", "in press, then published in 2004; same title and journal"),
    ("GodinKok1996", "Brug; Lechner; De Vries", "in press", "1995", "same", "in press, then published in 1995; same title and journal (Appetite)"),
    ("McEachan2016", "Conner; Godin; Sheeran; et al.", "2012", "2013", "same", "the reference list of this review prints 2013 (Health Psychology 32), as Conner2015 does; N differs (1,070 and 1,108)"),
    ("DownsHausenblas2005", "Miller; Wikoff; McMahon; et al.", "1984", "1985", "same", "same title, journal, volume and pages (Nursing Research 34, which is 1985)"),
    ("McEachan2011", "Molla; Astrom; Berhane", "2008", "2007", "same", "the 2008 entry is the corrigendum (AIDS Care 20) to the 2007 article (AIDS Care 19): one study"),
    ("Albarracin2001", "Tashakkori; Thompson", "1990", "1992", "same", "conference paper of 1990 with the title of the 1992 article; N 144 and 143"),
    ("Morren2021", "Teng; Wu; Liu", "2013", "2015", "same", "online first in 2013; same title, journal, issue and pages"),
    ("OuelletteWood1998", "Towler; Shepherd", "1992", "1991", "same", "same title, journal, volume and pages"),
    ("Rivis2003", "McMillan; Conner", "2001", "2003", "same", "manuscript under review, published in 2003 with the same title (illicit drug use)"),
    ("White2023", "Jun", "1993", "1994", "same", "one doctoral dissertation (same title); the sample sizes of the two lists differ"),
    ("Trafimow2002", "Povey; et al.", "in press", "2000", "same", "N 144 and 143 are the two samples that McEachan2016 prints for the article in Br J Health Psychol 5; same two diets"),
]

# Papers of the same authors and year. letter -> (journal, members); a member
# is (source, printed suffix, text in the label). Letter "" adds nothing to
# the key. ANY in the suffix or label matches everything.
PAPERS = {
    ("Ajzen; Driver", "1992"): {
        "a": ("J Leisure Research 24", [("Notani1998", "a", ANY), ("ArmitageConner2001", "", ANY), ("GodinKok1996", "", ANY), ("Hausenblas1997", "", ANY), ("RandallWolff1994", "", ANY)]),
        "b": ("J Consumer Psychology 1", [("Notani1998", "b", ANY)])},
    ("Armitage", "2007"): {
        "a": ("Psychol Health 22", [("McEachan2011", "a", ANY)]),
        "b": ("J Occup Health Psychol 12", [("McEachan2011", "b", ANY), ("Hagger2024", "", ANY)])},
    ("Hyde; White", "2009"): {
        "a": ("Health Educ Res", [("White2023", "a", ANY)]),
        "b": ("J Appl Soc Psychol, to be a donor", [("White2023", "b", ANY), ("Tang2025", "", ANY)]),
        "c": ("J Health Psychol", [("Tang2025", "a", ANY)])},
    ("Hyde; White", "2013"): {
        "a": ("Psychol Health", [("White2023", "a", ANY)]),
        "b": ("J Appl Soc Psychol, bone marrow", [("White2023", "b", ANY), ("Tang2025", "", ANY)])},
    ("Armitage; Conner", "1999"): {
        "a": ("J Appl Soc Psychol 29", [("Manning2009", "", ANY), ("McDermott2015", "", ANY), ("McEachan2011", "a", ANY), ("McEachan2016", "a", ANY), ("Rise2010", "a", ANY)]),
        "b": ("Br J Soc Psychol 38", [("McEachan2011", "b", ANY), ("McEachan2016", "b", ANY), ("Rise2010", "c", ANY), ("Hagger2024", "", ANY)]),
        "c": ("J Community Appl Soc Psychol 9", [("Rise2010", "b", ANY)])},
    ("Armitage; Conner", "2001"): {
        "b": ("J Appl Soc Psychol 31, blood donation", [("Rise2010", "b", ANY), ("Tang2025", "", ANY), ("White2023", "", ANY), ("Bednall2013", "", ANY)])},
    ("Bagozzi", "1981"): {
        "a": ("J Pers Soc Psychol 41", [("OuelletteWood1998", "a", ANY), ("VanDenPutte1993", "a", ANY), ("RandallWolff1994", "", ANY), ("Sheppard1988", "", ANY)]),
        "b": ("Multivariate Behav Res", [("OuelletteWood1998", "b", ANY)])},
    ("Bearden; Woodside", "1978"): {
        "a": ("J Health Soc Behav 19", [("VanDenPutte1993", "a", ANY)]),
        "b": ("J Soc Psychol 106", [("VanDenPutte1993", "b", ANY), ("Kim1993b", "", ANY)])},
    ("Blanchard; Courneya; Rodgers; et al.", "2002"): {
        "a": ("Rehabil Psychol 47", [("DownsHausenblas2005", "", "Rehabil"), ("Manning2009", "", ANY), ("McEachan2011", "", ANY)]),
        "b": ("Cancer Nurs 25", [("DownsHausenblas2005", "", "Cancer")])},
    ("Blanchard; Fisher; Sparling; et al.", "2008"): {"": ("J Am Coll Health 56", [("McEachan2011", "", ANY), ("McEachan2016", "a", ANY)])},
    ("Blanchard; Kupperman; Sparling; et al.", "2008"): {"": ("Psychol Sport Exerc 9", [("McEachan2011", "", ANY), ("McEachan2016", "b", ANY)])},
    ("Blanchard; Fisher; Sparling; et al.", "2009"): {"": ("J Nutr Educ Behav 41", [("McEachan2011", "", ANY), ("McEachan2016", "a", ANY)])},
    ("Blanchard; Kupperman; Sparling; et al.", "2009"): {"": ("Appetite 52", [("McEachan2011", "", ANY), ("McEachan2016", "b", ANY)])},
    ("Brickell; Chatzisarantis; Pretty", "2006"): {
        "a": ("J Health Psychol 11", [("McEachan2011", "", ANY)]),
        "b": ("Br J Health Psychol", [("Manning2009", "", ANY)])},
    ("Brinberg", "1979"): {
        "a": ("doctoral dissertation, blood donation", [("OuelletteWood1998", "a", ANY)]),
        "b": ("J Appl Soc Psychol 9", [("OuelletteWood1998", "b", ANY), ("Kim1993b", "", ANY), ("VanDenPutte1993", "", ANY)])},
    ("Courneya; McAuley", "1994"): {
        "a": ("Res Q Exerc Sport 65", [("DownsHausenblas2005", "", "Res Q"), ("Hausenblas1997", "", ANY)]),
        "b": ("Behav Med 20", [("DownsHausenblas2005", "", "Behav Med"), ("ArmitageConner2001", "", ANY)])},
    ("Daltroy; Godin", "1989"): {
        "a": ("Am J Health Promot 4", [("DownsHausenblas2005", "", "Am J")]),
        "b": ("J Cardiopulm Rehabil 9", [("DownsHausenblas2005", "", "J Cardio"), ("Hausenblas1997", "", ANY)])},
    ("France; France; Himawan", "2008"): {
        "a": ("Transfus Apher Sci 38; the letters in the table of Bednall2013 are those of its reference list exchanged, N = 464", [("Tang2025", "", ANY), ("White2023", "", ANY), ("Bednall2013", "a", ANY)]),
        "b": ("conference paper on donors and nondonors; N = 282 nondonors", [("Bednall2013", "b", ANY)])},
    ("Godin; Shephard", "1986"): {
        "a": ("Psychol Rep 58", [("DownsHausenblas2005", "", "Psychol Rep"), ("Hausenblas1997", "a", ANY), ("OuelletteWood1998", "a", ANY)]),
        "b": ("Res Q Exerc Sport 57", [("DownsHausenblas2005", "", "Res Q"), ("Hausenblas1997", "b", ANY), ("OuelletteWood1998", "b", ANY)])},
    ("Hagger; Chatzisarantis; Harris", "2006"): {
        "a": ("Pers Soc Psychol Bull 32", [("McDermott2015", "a", ANY), ("Manning2009", "", ANY), ("McEachan2011", "", ANY)]),
        "b": ("Motiv Emot 30", [("McDermott2015", "b", ANY)])},
    ("Kidwell; Jewell", "2003"): {
        "a": ("J Consumer Psychol 13, blood donation", [("White2023", "", ANY)]),
        "b": ("Psychol Market 20, sunscreen", [("StarfeltSutton2016", "", ANY)])},
    ("McMillan; Conner", "2003"): {
        "a": ("J Appl Soc Psychol 33, illicit drugs", [("McEachan2011", "a", ANY), ("McEachan2016", "", ANY), ("Manning2009", "", "LSD"), ("Rivis2003", "", ANY)]),
        "b": ("Psychol Health Med 8, alcohol and tobacco", [("McEachan2011", "b", ANY), ("TopaMoriano2010", "", ANY), ("Manning2009", "", "Alcohol")])},
    ("Orbell; Hagger", "2006"): {
        "a": ("Health Psychol 25, 537-548", [("CookeFrench2008", "a", ANY)]),
        "b": ("Health Psychol 25, 586-594", [("CookeFrench2008", "b", ANY), ("McEachan2011", "", ANY)])},
    ("Povey; Conner; Sparks; et al.", "2000"): {
        "a": ("Br J Health Psychol 5, two diets", [("McEachan2011", "a", ANY), ("McEachan2016", "b", ANY), ("Trafimow2002", "", ANY)]),
        "b": ("Psychol Health 14, healthy eating", [("McEachan2011", "b", ANY), ("McEachan2016", "a", ANY), ("Manning2009", "", ANY), ("Rivis2003", "", ANY)])},
    ("Rhodes; Courneya", "2003"): {
        "a": ("Br J Health Psychol 8", [("DownsHausenblas2005", "", ANY)]),
        "b": ("Psychol Health Med 8", [("McEachan2011", "", ANY), ("McEachan2016", "", ANY)])},
    ("Rhodes; de Bruijn; Matheson", "2010"): {"": ("J Sport Exerc Psychol 32", [("McEachan2011", "", ANY), ("McEachan2016", "a", ANY)])},
    ("Richard; van der Pligt; de Vries", "1996"): {
        "a": ("Basic Appl Soc Psychol 18", [("ArmitageConner2001", "", ANY)]),
        "b": ("J Behav Decis Mak 9", [("Sheeran1999", "", ANY)])},
    ("Rivis; Sheeran", "2003"): {"": ("Psychol Health 18, exercise", [("Manning2009", "a", ANY), ("McEachan2011", "b", ANY), ("McEachan2016", "b", ANY)])},
    ("Sheeran; Orbell", "1999"): {"": ("J Appl Soc Psychol 29", [("Manning2009", "a", ANY), ("Rivis2003", "", ANY), ("SandbergConner2008", "", ANY)])},
    ("Sheeran; Orbell", "2000"): {
        "a": ("Eur J Soc Psychol 30", [("McEachan2011", "a", ANY), ("DownsHausenblas2005", "", ANY), ("Manning2009", "", ANY)]),
        "b": ("Health Psychol 19, cervical screening", [("McEachan2011", "b", ANY), ("CookeFrench2008", "", ANY)])},
    ("Wang", "2020"): {
        "a": ("table row with N 472", [("Tang2025", "", "472")]),
        "b": ("table row with N 352", [("Tang2025", "", "352")])},
    ("Warshaw", "1980"): {
        "a": ("the other article of 1980", [("VanDenPutte1993", "a", ANY)]),
        "b": ("J Marketing Res 17", [("VanDenPutte1993", "b", ANY), ("Kim1993b", "", ANY)])},
    ("Warshaw; Davis", "1985"): {
        "a": ("J Psychol 119", [("VanDenPutte1993", "a", ANY)]),
        "b": ("J Exp Soc Psychol 21", [("VanDenPutte1993", "b", ANY), ("DownsHausenblas2005", "", ANY), ("Hausenblas1997", "", ANY), ("RandallWolff1994", "", ANY), ("Sheppard1988", "", ANY)])},
    ("White; Starfelt; Young; et al.", "2015"): {
        "a": ("paper with Cleary", [("StarfeltSutton2016", "", "Cleary")]),
        "b": ("paper with Leske", [("StarfeltSutton2016", "", "Leske")])},
}
PAPER_NOTES = {
    ("Armitage; Conner", "1999"): "Rise2010 letters follow its reference list; by N its 1999b (413) looks like the Br J Soc Psychol article in McEachan2016 (413). Rise2010 lists all three papers, so no count depends on this",
    ("Wang", "2020"): "the review prints both as Wang (2020) with different N; only one such paper is in its reference list",
}

# Uncertain: (source, authors as printed, year, suffix, label text, key when
# the same, key when different, other entry, reason)
UNCERTAIN = [
    ("Sheeran1999", "Agnew", "1998", "", ANY, "Agnew1998", "Agnew1998",
     "Agnew (1995) in Albarracin2001", "both on condom use by undergraduates of both sexes, N = 84 (conference paper) and 83; the titles differ, so they are counted as two papers in both readings"),
    ("Trafimow2002", "Conner; et al.", "in press", "", ANY, "ConnerEtAl2002", "ConnerEtAlInPress",
     "Conner; Norman; Bell (2002) in Manning2009 and McEachan2011", "only the first author is known and the entry is not in the reference list; healthy eating (N 235) fits this paper, but Conner; Povey; Sparks et al. (2003) is also about healthy eating"),
    ("Albarracin2001", "Rye", "1996", "", ANY, "Rye1995", "Rye1996",
     "Rye (1995) in Sheeran1998 and Sheeran1999", "dissertation of 1996 and unpublished data of 1995 from the same university; women, N = 56 in Albarracin2001 and Sheeran1998, but N = 165 in Sheeran1999"),
    ("Rivis2003", "Rivis; Sheeran", "2001", "a", "Study 1", "RivisSheeran2003", "RivisSheeran2001a",
     "Rivis; Sheeran (2003) in Manning2009, McEachan2011 and McEachan2016", "the row covers 2001a (binge drinking) and 2001b (exercise, same sample); 2001b is probably the exercise article published in 2003, because N = 333 in both, but the review does not say so"),
    ("Tang2025", "Shepherd; Kardzhieva; Walker; et al.", "2020", "", "556", "ShepherdEtAl2020", "ShepherdEtAl2020x",
     "the row with N = 138 in the same table", "one name, two rows with different N; one reference: two samples of one paper, or a second paper"),
    ("Morren2021", "Tenkasi; Zhang", "2018", "", ANY, "ZhangTenkasi2017", "TenkasiZhang2018",
     "Zhang; Tenkasi (2017) in the same list", "same title start with the authors exchanged: possibly one study listed twice"),
    ("Hagger2024", "Plies; Schmidt", "1996", "", ANY, "ReineckeEtAl1996", "PliesSchmidt1996",
     "Reinecke; Schmidt; Ajzen (1996) in Sheeran1999 and three other lists", "the reference mixes two papers: authors and title of Plies and Schmidt (1996), journal and pages of Reinecke, Schmidt and Ajzen (1996, J Appl Soc Psychol 26); N = 650 is that of the second in Sheeran1999"),
]

# Different papers that report the same participants: (entries, reason)
SHARED_PEOPLE = [
    ("HaggerChatzisarantis2006 | HaggerEtAl2006a | HaggerEtAl2006b", "McDermott2015 states that the three papers report one study"),
    ("NejadEtAl2004 | Nejad2005", "McDermott2015 states that both report one study"),
    ("SaccoEtAl1991 | SaccoEtAl1993", "Sheeran1999 states that the samples are the same"),
    ("BergEtAl2000 | ConnerHughJonesEtAl2011", "Riebl2015 states that both report one study"),
    ("BackmanEtAl2002 | DiazEtAl2009", "Riebl2015 states that both report one study"),
    ("BranscumSharma2011 | BranscumSharma2014", "Riebl2015 states that the participants are the same"),
]

# Same authors, years one or two apart, not the same paper, and no list holds
# both: (authors, years) -> reason
J = "different title and journal in the reference lists"
NEAR_YEARS = {
    ("Ajzen; Driver", "1991/1992a"): "Leisure Sciences 13 against J Leisure Research 24",
    ("Ajzen; Driver", "1991/1992b"): "Leisure Sciences 13 against J Consumer Psychology 1",
    ("Armitage", "2003/2004"): J,
    ("Armitage", "2003/2005"): J,
    ("Bamberg", "2002/2003"): J,
    ("Bearden; Woodside", "1977/1978a"): "J Appl Psychol 62 against J Health Soc Behav 19; different behaviors",
    ("Blanchard; Courneya; Rodgers", "2002b/2003"): "cancer survivors against cardiac patients",
    ("Hyde; White", "2013a/2014"): "Psychology and Health against Death Studies 38",
    ("Murnaghan; Blanchard; Rodgers", "2009/2010"): "smoking against nutrition behavior",
    ("Rhodes; Blanchard", "2006/2008"): "Behav Med 31 against Psychol Health 23",
    ("Rhodes; Courneya", "2003a/2005"): "Br J Health Psychol 8 against Psychol Sport Exerc 6",
    ("Rhodes; Courneya; Jones", "2002/2003"): "J Appl Soc Psychol 32 against J Health Psychol 8",
    ("Richard; van der Pligt; de Vries", "1995/1996b"): "Br J Soc Psychol 34 against J Behav Decis Mak 9",
    ("Sandberg; Conner", "2009/2011"): J,
    ("Sheeran; Orbell", "1999/2000b"): "J Appl Soc Psychol 29 against Health Psychol 19; different behaviors",
    ("Warshaw; Davis", "1984/1985a"): "Pers Soc Psychol Bull 10 against J Psychol 119",
}

# ---- Matching ----------------------------------------------------------------


def fold(text):
    """Lower case letters only: no accents, spaces or punctuation."""
    for a, b in (("ø", "o"), ("Ø", "o"), ("æ", "ae"), ("ı", "i"), ("ł", "l")):
        text = text.replace(a, b)
    text = unicodedata.normalize("NFKD", text)
    return re.sub("[^a-z]", "", "".join(c for c in text if not unicodedata.combining(c)).lower())


def names(authors):
    parts = [p.strip() for p in authors.split(";") if p.strip()]
    return [p for p in parts if p != "et al."], "et al." in parts


def identity(authors):
    known, more = names(authors)
    return tuple(fold(p) for p in known), more


def camel(name):
    for a, b in (("ø", "o"), ("Ø", "O"), ("æ", "ae"), ("ı", "i"), ("ł", "l")):
        name = name.replace(a, b)
    name = "".join(c for c in unicodedata.normalize("NFKD", name) if not unicodedata.combining(c))
    return "".join(w[:1].upper() + w[1:] for w in re.split("[^A-Za-z]+", name) if w)


def show(r):
    label = " [" + r["label"] + "]" if r["label"] else ""
    return f'{r["source_id"]}: {r["authors"]} ({r["year"]}{r["suffix"]}){label}'


def one_per_source(rows):
    seen, out = set(), []
    for r in rows:
        k = (r["source_id"], r["authors"], r["year"], r["suffix"])
        if k not in seen:
            seen.add(k)
            out.append(r)
    return out


def joined(rows):
    return " | ".join(show(r) for r in rows)


def fits(r, member):
    source, suffix, text = member
    return r["source_id"] == source and suffix in (ANY, r["suffix"]) and (text == ANY or text in r["label"])


def main():
    rows = []
    for path in sorted(glob.glob(os.path.join(HERE, "lists", "*.csv"))):
        with open(path, encoding="utf-8-sig", newline="") as f:
            rows += list(csv.DictReader(f))
    log, problems = [], []

    def note(step, key, entries, decision, reason):
        log.append(dict(step=step, key=key, entries=entries, decision=decision, reason=reason))

    # A list can say of a line that it cannot have given a relation
    for r in rows:
        if r["relations"] == "not stated" and "so no Int_to_Beh" in r["note"]:
            r["relations"] = "not stated; not Int_to_Beh"

    # 1. Spelling, truncated authors, author order
    alias_hits = []
    for r in rows:
        r["m_authors"], r["m_year"], r["m_letter"], r["pinned"] = r["authors"], r["year"], r["suffix"], False
    for source, printed, year, used, step, reason in ALIASES:
        hit = [r for r in rows if (r["source_id"], r["authors"], r["year"]) == (source, printed, year)]
        if not hit:
            problems.append(f"alias without a line: {source} {printed} {year}")
        for r in hit:
            r["m_authors"] = used
        alias_hits.append((step, hit, used, reason))

    # 2. Years
    year_hits = []
    for source, printed, year, used, decision, reason in YEARS:
        hit = [r for r in rows if (r["source_id"], r["authors"], r["year"]) == (source, printed, year)]
        if not hit:
            problems.append(f"year without a line: {source} {printed} {year}")
        for r in hit:
            r["m_year"] = used
            if printed == "Povey; et al.":
                r["m_authors"] = "Povey; Conner; Sparks; et al."
        year_hits.append((hit, used, decision, reason))

    # 3. Papers by the same authors in the same year
    for (authors, year), papers in PAPERS.items():
        group = [r for r in rows if identity(r["m_authors"]) == identity(authors) and r["m_year"] == year]
        for r in group:
            found = [k for k, (_, members) in papers.items() if any(fits(r, m) for m in members)]
            if len(found) != 1:
                problems.append(f"{len(found)} papers for {show(r)}")
                continue
            r["m_letter"], r["pinned"] = found[0], True
        for letter, (_, members) in papers.items():
            for m in members:
                if not any(fits(r, m) for r in group):
                    problems.append(f"member without a line: {authors} {year}{letter} {m}")

    # 4. Keys
    def paper(r):
        return identity(r["m_authors"]), r["m_year"], r["m_letter"]

    clusters = {}
    for r in rows:
        clusters.setdefault(paper(r), []).append(r)

    def key_of(cluster, extra):
        r = clusters[cluster][0]
        known, more = names(r["m_authors"])
        n = len(known) + (1 if more else 0)
        year = r["m_year"].replace(" ", "")
        if n <= 2 and not more:
            stem = "".join(camel(p) for p in known)
        else:
            shown = known[:1 + extra]
            stem = "".join(camel(p) for p in shown) + ("EtAl" if more or len(shown) < len(known) else "")
        return stem + year + r["m_letter"]

    extra = dict.fromkeys(clusters, 0)
    for step in range(3):
        groups = {}
        for c in clusters:
            groups.setdefault(key_of(c, extra[c]), []).append(c)
        for same in groups.values():
            if len(same) > 1:
                for c in same:
                    extra[c] = step + 1
    keys = {c: key_of(c, extra[c]) for c in clusters}
    for k in set(keys.values()):
        if list(keys.values()).count(k) > 1:
            problems.append("two papers with one key: " + k)
    for r in rows:
        r["study_key"] = keys[paper(r)]
    plain = {k: [r for r in rows if r["study_key"] == k] for k in set(keys.values())}

    # 5. Uncertain matches: read as the same paper in studies.csv
    uncertain = []
    for source, printed, year, suffix, text, same, different, other, reason in UNCERTAIN:
        hit = [r for r in rows if (r["source_id"], r["authors"], r["year"], r["suffix"]) == (source, printed, year, suffix) and (text == ANY or text in r["label"])]
        if not hit or same not in plain:
            problems.append(f"uncertain entry not found: {source} {printed} {year} / {same}")
        for r in hit:
            r["study_key"] = same
            uncertain.append(dict(source_id=source, authors=printed, year=year, suffix=suffix, label=r["label"], study_key=same, key_if_different=different, reason=reason))
        note("uncertain", same, joined(hit) + " | " + other, "uncertain", reason)

    by_key = {}
    for r in rows:
        by_key.setdefault(r["study_key"], []).append(r)

    # ---- Log
    def others(hit, key):
        ids = {id(r) for r in hit}
        return one_per_source([r for r in by_key.get(key, []) if id(r) not in ids])

    for step, hit, used, reason in alias_hits:
        if hit:
            key = hit[0]["study_key"]
            note(step, key, joined(one_per_source(hit) + others(hit, key)), "same", reason)
    for key, group in sorted(by_key.items()):
        group = [r for r in group if r["authors"] == r["m_authors"]]
        printed = {}
        for r in group:
            printed.setdefault("; ".join(names(r["authors"])[0]), r)
        if len(printed) > 1 and len({identity(r["authors"]) for r in printed.values()}) == 1:
            note("spelling", key, joined(printed.values()), "same", "differs only in accents, capitals, spaces or apostrophes")
    for hit, used, decision, reason in year_hits:
        if hit:
            key = hit[0]["study_key"]
            note("year", key, joined(one_per_source(hit) + others(hit, key)), decision, reason)
    for (authors, year), papers in PAPERS.items():
        made = []
        for letter, (journal, _) in papers.items():
            group = [r for r in rows if r["pinned"] and identity(r["m_authors"]) == identity(authors) and r["m_year"] == year and r["m_letter"] == letter]
            if not group:
                continue
            made.append((group[0]["study_key"], group))
            shown = {}
            for r in group:
                shown.setdefault((r["source_id"], r["year"], r["suffix"]), r)
            if len(shown) > 1:
                extra_note = "; " + PAPER_NOTES[(authors, year)] if (authors, year) in PAPER_NOTES else ""
                note("suffix", group[0]["study_key"], joined(shown.values()), "same", "same journal in the reference lists: " + journal + extra_note)
        if len(made) > 1:
            note("same authors and year", " | ".join(k for k, _ in made), " | ".join(f"{k}: {papers[l][0]}" for (k, _), l in zip(made, papers)), "different",
                 "different journals or separate entries of one list" + ("; " + PAPER_NOTES[(authors, year)] if (authors, year) in PAPER_NOTES else ""))

    # Papers left apart although names and years are close
    first = {}
    for c, group in clusters.items():
        first.setdefault((c[0][0][0], c[1]), []).append(c)
    for (_, year), same in sorted(first.items()):
        sets = {}
        for c in same:
            sets.setdefault(c[0], []).append(c)
        if len(sets) > 1:
            shown = [clusters[v[0]][0] for v in sets.values()]
            note("same first author and year", " | ".join(r["study_key"] for r in shown), joined(shown), "different", "co-authors differ")
    for a, b in itertools.combinations(sorted(clusters), 2):
        if a[0] != b[0]:
            continue
        ra, rb = clusters[a], clusters[b]
        if ra[0]["study_key"] == rb[0]["study_key"] or (ra[0]["pinned"] and rb[0]["pinned"] and a[1] == b[1]):
            continue
        if any(r["study_key"] != keys[a] for r in ra) or any(r["study_key"] != keys[b] for r in rb):
            continue
        if a[1].isdigit() and b[1].isdigit() and abs(int(a[1]) - int(b[1])) > 2:
            continue
        both = {r["source_id"] for r in ra} & {r["source_id"] for r in rb}
        reason = NEAR_YEARS.get(("; ".join(names(ra[0]["m_authors"])[0]), a[1] + a[2] + "/" + b[1] + b[2]))
        if both:
            reason = "listed as two papers by " + ", ".join(sorted(both))
        if not reason:
            problems.append(f"no reason: {names(ra[0]['m_authors'])[0]} {a[1]}{a[2]}/{b[1]}{b[2]} :: {joined(one_per_source(ra))} :: {joined(one_per_source(rb))}")
            continue
        note("years close" if a[1] != b[1] else "same authors and year", keys[a] + " | " + keys[b], joined(one_per_source(ra)[:1] + one_per_source(rb)[:1]), "different", reason)
    for entries, reason in SHARED_PEOPLE:
        for k in entries.split(" | "):
            if k not in by_key:
                problems.append("shared participants, unknown key: " + k)
        note("shared participants", entries, entries, "different", reason + "; different papers, so they do not count as shared and the overlap is understated")
    for r in rows:
        known, more = names(r["m_authors"])
        if len(known) == 1 and more and r["authors"] == r["m_authors"] and r["source_id"] != "Trafimow2002":
            clash = [c for c in clusters if c[0][0][0] == fold(known[0]) and c != paper(r) and c[1].isdigit() and abs(int(c[1]) - int(r["year"])) <= 2]
            note("truncated authors", r["study_key"], show(r), "uncertain" if clash else "different", "only the first author is known; " + ("possible clash with " + " | ".join(keys[c] for c in clash) if clash else "no other paper of this first author within two years in any list"))

    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(f"{len(problems)} problem(s); nothing written")

    def write(name, fields, data):
        with open(os.path.join(HERE, name), "w", encoding="utf-8", newline="") as f:
            w = csv.DictWriter(f, fields, extrasaction="ignore", lineterminator="\n")
            w.writeheader()
            w.writerows(data)

    write("studies.csv", ["source_id", "study_key", "authors", "year", "suffix", "label", "n", "relations"], rows)
    write("matching_log.csv", ["step", "key", "entries", "decision", "reason"], log)
    write("uncertain.csv", ["source_id", "authors", "year", "suffix", "label", "study_key", "key_if_different", "reason"], uncertain)
    shared = [k for k, g in by_key.items() if len({r["source_id"] for r in g}) > 1]
    counts = {}
    for e in log:
        counts[(e["step"], e["decision"])] = counts.get((e["step"], e["decision"]), 0) + 1
    print(f"{len(rows)} lines, {len(by_key)} papers, {len(shared)} papers in two or more lists, {len({r['source_id'] for r in rows})} lists with entries")
    for k, v in sorted(counts.items()):
        print(f"  {k[0]} / {k[1]}: {v}")


if __name__ == "__main__":
    main()
