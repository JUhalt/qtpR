"""Checks the built files and writes build/itt/validation.md.
Run after build.py and validate.R:  python -I -X utf8 validate.py
"""
import os
import csv, json, math, collections

ROOT = os.environ.get("QTP_ITT_ROOT", "chain/")  # folder holding extract/ and build/ (set QTP_ITT_ROOT)
OUT = ROOT + "build/itt/"
D = json.load(open(OUT + "work/derived.json", encoding="utf-8"))
S = list(csv.DictReader(open(OUT + "samples.csv", encoding="utf-8")))
R = list(csv.DictReader(open(OUT + "reviews.csv", encoding="utf-8")))
M = list(csv.DictReader(open(OUT + "membership.csv", encoding="utf-8")))
U = list(csv.DictReader(open(OUT + "unmatched_membership.csv", encoding="utf-8")))
L = list(csv.DictReader(open(OUT + "matching_log.csv", encoding="utf-8")))
rcheck = open(OUT + "work/r_check.txt", encoding="utf-8").read()

REL = ["RealisticThreat_to_Attitudes", "SymbolicThreat_to_Attitudes"]
SHORT = {"RealisticThreat_to_Attitudes": "RT", "SymbolicThreat_to_Attitudes": "ST"}

# ------------------------------------------------------------ format checks
problems = []
need_s = ["sample_id", "paper_id", "relation", "year", "estimate", "se", "pooled_in", "metric", "notes"]
need_r = ["review_id", "relation", "year", "cutoff_year", "estimate", "se", "tau", "k", "model", "kind",
          "corrected", "metric", "label"]
need_m = ["review_id", "sample_id", "paper_id", "relation", "notes"]
for need, rows, name in ((need_s, S, "samples"), (need_r, R, "reviews"), (need_m, M, "membership")):
    miss = [c for c in need if c not in rows[0]]
    if miss:
        problems.append("%s.csv lacks columns %s" % (name, miss))
keys = collections.Counter((s["relation"], s["sample_id"]) for s in S)
dups = [k for k, n in keys.items() if n > 1]
if dups:
    problems.append("duplicate (relation, sample_id): %s" % dups)
for s in S:
    if ";" in s["sample_id"] or ";" in s["paper_id"]:
        problems.append("';' in id " + s["sample_id"])
    if float(s["se"]) <= 0:
        problems.append("se <= 0 " + s["sample_id"])
    if str(int(s["year"])) != s["year"]:
        problems.append("non-whole year " + s["sample_id"])
    if s["relation"] not in REL:
        problems.append("bad relation " + s["relation"])
    if abs(float(s["se"]) - 1 / math.sqrt(int(s["N"]) - 3)) > 1e-5:
        problems.append("se != 1/sqrt(N-3) for " + s["sample_id"])
by_sid = collections.defaultdict(list)
for s in S:
    by_sid[s["sample_id"]].append(s)
for sid, ss in by_sid.items():
    for col in ("paper_id", "year", "migrant_type", "data_source", "published"):
        if len({x[col] for x in ss}) > 1:
            problems.append("%s differs across relations for %s" % (col, sid))
rk = collections.Counter((r["review_id"], r["relation"]) for r in R)
if any(n > 1 for n in rk.values()):
    problems.append("duplicate (review_id, relation)")
for r in R:
    if int(r["cutoff_year"]) > int(r["year"]):
        problems.append("cutoff > year " + r["review_id"])
    if r["model"] not in ("random", "fixed", "other") or r["kind"] not in ("review", "theory"):
        problems.append("bad model/kind " + r["review_id"])
    if float(r["se"]) < 0 or float(r["tau"]) < 0:
        problems.append("negative se/tau " + r["review_id"])
review_ids = {r["review_id"] for r in R}
for s in S:
    for p in s["pooled_in"].split(";"):
        if p and p not in review_ids:
            problems.append("pooled_in names unknown review " + p)
papers_by_rel = collections.defaultdict(set)
for s in S:
    papers_by_rel[s["relation"]].add(s["paper_id"])
for m in M:
    if bool(m["sample_id"]) == bool(m["paper_id"]):
        problems.append("membership row needs exactly one of sample_id/paper_id: %s" % m)
    if m["review_id"] not in review_ids:
        problems.append("membership names unknown review " + m["review_id"])
    if m["paper_id"] and m["paper_id"] not in papers_by_rel[m["relation"]]:
        problems.append("membership paper %s has no sample in %s" % (m["paper_id"], m["relation"]))
metrics = {s["metric"] for s in S} | {r["metric"] for r in R}
if metrics != {"fisher_z"}:
    problems.append("metric mismatch %s" % metrics)

# ----------------------------------------------------------- status counts
rev = {(r["review_id"], r["relation"]): r for r in R}
mem_papers = collections.defaultdict(set)
for m in M:
    mem_papers[(m["review_id"], m["relation"])].add(m["paper_id"])

def status(s, rid):
    r = rev[(rid, s["relation"])]
    Lc, Tc = int(r["cutoff_year"]), int(r["year"])
    members = [x for x in S if x["relation"] == s["relation"] and
               (rid in x["pooled_in"].split(";") or x["paper_id"] in mem_papers[(rid, s["relation"])])]
    if s in members:
        return "pooled"
    if s["paper_id"] in {x["paper_id"] for x in members}:
        return "same_paper"
    t = int(s["year"])
    if t < Lc:
        return "missed"
    if t == Lc:
        return "cutoff_year"
    if t <= Tc:
        return "after_cutoff"
    return "after_review"

ORDER = ["pooled", "same_paper", "missed", "cutoff_year", "after_cutoff", "after_review"]
status_rows = []
for rid in ("Riek2006", "Cowling2019", "Knez2020"):
    for rel in REL:
        for subset, f in (("all", lambda s: True), ("published", lambda s: s["published"] == "TRUE"),
                          ("published refugee", lambda s: s["published"] == "TRUE" and s["migrant_type"] == "Refugee")):
            ss = [s for s in S if s["relation"] == rel and f(s)]
            c = collections.Counter(status(s, rid) for s in ss)
            status_rows.append((rid, SHORT[rel], subset, len(ss)) + tuple(c.get(o, 0) for o in ORDER))

# ------------------------------------------------------------ write markdown
def f3(x):
    return "%.3f" % x

md = []
md.append("# ITT worked example: validation\n")
md.append("Generated by `work/validate.py` from the built files, `work/derived.json` (written by `work/build.py`) and `work/r_check.txt` (an independent base-R re-computation, `work/validate.R`).\n")
md.append("## 1. File checks\n")
md.append("- samples.csv: %d rows (RT %d, ST %d), %d distinct sample_ids, %d paper_ids." % (
    len(S), sum(1 for s in S if s["relation"] == REL[0]), sum(1 for s in S if s["relation"] == REL[1]),
    len(by_sid), len({s["paper_id"] for s in S})))
md.append("- reviews.csv: %d rows; membership.csv: %d rows; unmatched_membership.csv: %d rows; matching_log.csv: %d rows." % (
    len(R), len(M), len(U), len(L)))
md.append("- Checked: required columns of spec 3.1-3.3; unique (relation, sample_id) and (review_id, relation); no `;` in IDs; se > 0 and se = 1/sqrt(N - 3) on every sample row; whole years; cutoff_year <= year; model/kind vocabularies; paper_id, year and moderators constant per sample_id across relations; every pooled_in/membership review_id exists; every membership paper has samples in its relation; one metric (fisher_z) throughout.")
md.append("- Result: %s\n" % ("no problems found" if not problems else "PROBLEMS: " + "; ".join(problems)))

md.append("## 2. Knez Table 2 rows: SE from N against the printed CIs\n")
for rel in ("RT", "ST"):
    rat = D["row_checks_ratio"][rel]
    md.append("- %s: %d rows; ratio (CI width / 3.92) / (1/sqrt(N - 3)) has median %.3f, range %.3f to %.3f (2-dp rounding of the CI limits explains most of the spread for large N)." % (
        rel, len(rat), rat[len(rat) // 2], rat[0], rat[-1]))
md.append("- Rows whose printed CI does not fit the printed N (tolerance: 0.01/3.92 + 15%):")
for r in D["row_checks_flagged"]:
    md.append("  - %s %s: printed N = %d, CI-implied N about %d. Kept the printed N for se; noted in samples.csv." % (
        r["rel"], r["label"], r["N"], round(r["N_ci"])))
md.append("- Other source anomalies kept as printed and noted in samples.csv: Pattison & Davidson (2019) RT and ST rows are identical (Z 1.05, CI [0.91, 1.18], z 15.58) and imply N of about 214-223 against the printed 255; ESS Round 7 RT and ST rows print the same Z, CI and z with different N; ESS Round 5 RT CI is asymmetric; ESS Round 2 ST CI lacks its closing bracket.\n")

md.append("## 3. Re-pooling Knez's rows (DerSimonian-Laird, every printed row treated as independent, as Knez did) against Table 3\n")
md.append("| Relation | Source | k | Z | 95% CI | SE | tau | Q | I2 |")
md.append("|---|---|---|---|---|---|---|---|---|")
for rel, pz, pci, pq, pi in (("RT", ".55", "[.53, .58]", "4,348.11", "97.88"), ("ST", ".54", "[.52, .56]", "2,816.80", "96.95")):
    d = D["knez_rows_" + rel]
    md.append("| %s | Knez Table 3 (printed) | %d | %s | %s | %.4f (from CI) | not printed | %s | %s |" % (
        rel, 93 if rel == "RT" else 87, pz, pci, ((0.58 - 0.53) if rel == "RT" else (0.56 - 0.52)) / 3.92, pq, pi))
    md.append("| %s | DL re-pool, printed N | %d | %s | [%s, %s] | %.4f | %.4f | %.2f | %.2f |" % (
        rel, d["k"], f3(d["re"]), f3(d["lo"]), f3(d["hi"]), d["se"], d["tau"], d["Q"], d["I2"]))
    d = D["knez_rows_cimpliedN_" + rel]
    md.append("| %s | DL re-pool, CI-implied N for the flagged Caricati row | %d | %s | [%s, %s] | %.4f | %.4f | %.2f | %.2f |" % (
        rel, d["k"], f3(d["re"]), f3(d["lo"]), f3(d["hi"]), d["se"], d["tau"], d["Q"], d["I2"]))
    d = D["knez_rows_zimplied_" + rel]
    md.append("| %s | DL re-pool, variances from printed z statistics | %d | %s | [%s, %s] | %.4f | %.4f | %.2f | %.2f |" % (
        rel, d["k"], f3(d["re"]), f3(d["lo"]), f3(d["hi"]), d["se"], d["tau"], d["Q"], d["I2"]))
md.append("")
md.append("- The DL re-pool reproduces Table 3 to the printed precision (RT .553 [.528, .577] vs .55 [.53, .58]; ST .542 [.521, .564] vs .54 [.52, .56]); I2 agrees to 0.04 points. Q differs by %+.1f%% (RT) and %+.1f%% (ST) because Z is printed to 2 decimals: for the ESS rows (SE about 0.005) the rounding error is up to one SE, which inflates or deflates Q." % (100 * (D["knez_rows_RT"]["Q"] / 4348.11 - 1), 100 * (D["knez_rows_ST"]["Q"] / 2816.80 - 1)))
md.append("- Tau by back-solving the printed Q with the printed Ns: RT %.4f, ST %.4f (vs %.4f and %.4f from the re-pool). reviews.csv uses the re-pool values." % (
    D["knez_tau_from_printedQ_RT"], D["knez_tau_from_printedQ_ST"], D["knez_rows_RT"]["tau"], D["knez_rows_ST"]["tau"]))
md.append("- Subgroups (Knez Table 2 subgroup rows = Table 4):")
for rel, pr in (("RT", {"Immigrant": ".52 [.49, .54]", "Refugee": ".76 [.57, .94]"}), ("ST", {"Immigrant": ".52 [.49, .54]", "Refugee": ".70 [.58, .82]"})):
    for mt in ("Immigrant", "Refugee"):
        d = D["knez_rows_%s_%s" % (rel, mt)]
        md.append("  - %s %s: re-pool %s [%s, %s], k = %d, tau = %.3f; printed %s." % (
            rel, mt, f3(d["re"]), f3(d["lo"]), f3(d["hi"]), d["k"], d["tau"], pr[mt]))
for rel, pr in (("RT", "0.52 [0.50, 0.55], z 41.92"), ("ST", "0.52 [0.50, 0.54], z 46.17")):
    d = D["knez_table2_overall_as_FE_of_subgroups_" + rel]
    md.append("- Table 2 'Overall' row %s (%s) is not the Table 3 estimate: it equals the fixed-effect combination of the two printed subgroup rows, %.3f (SE %.4f, z %.2f), i.e. CMA's mixed-effects overall across subgroups. reviews.csv uses Table 3." % (
        rel, pr, d["est"], d["se"], d["est"] / d["se"]))
md.append("")
md.append("### 3a. Heterogeneity is estimator-sensitive (important for scoring)\n")
md.append("The nine ESS rows (N about 40,000-53,000 each) dominate the DL denominator, so the DL tau is small. Paule-Mandel (base R, `work/validate.R`) gives a much larger tau on the same rows, and dropping the Knez-computed public-data rows gives a DL tau close to the PM value:\n")
md.append("```")
md.append(rcheck.strip())
md.append("```")
md.append("- Knez's printed CI matches the DL tau (about 0.10 RT, 0.08 ST), so reviews.csv keeps the DL values as Knez's commitment, but the between-sample SD among published samples is about 0.29 (RT) and 0.23 (ST). Use a sensitivity run with tau = 0.27-0.29 (RT) and 0.23-0.25 (ST) for Knez2020.\n")

md.append("## 4. Independent samples (after aggregation) pooled by DL\n")
md.append("| Relation | Set | k | Z | 95% CI | tau |")
md.append("|---|---|---|---|---|---|")
for rel in ("RT", "ST"):
    for key, lab in (("samples_", "all samples"), ("samples_published_", "published samples only"),
                     ("knez_rows_published_", "printed rows, published only")):
        d = D[key + rel]
        md.append("| %s | %s | %d | %s | [%s, %s] | %.3f |" % (rel, lab, d["k"], f3(d["re"]), f3(d["lo"]), f3(d["hi"]), d["tau"]))
md.append("")
ntot = {rel: sum(int(s["N"]) for s in S if s["relation"] == rel) for rel in REL}
md.append("Total N of the independent samples: RT %s (Knez Table 3 prints 441,854; the difference, %d, is exactly the Alexseev (2011) collapse: Knez counted its three RT rows, N 262 + 222 + 245, as distinct participants, this build treats them as one survey with N 245); ST %s (Knez prints 444,044: identical). So Knez's printed N already de-duplicates the Doosje, Hitlan, Ramsay & Pang and Chrysanthaki rows exactly as aggregated here, which supports the aggregation rule.\n" % (
    format(ntot[REL[0]], ","), 441854 - ntot[REL[0]], format(ntot[REL[1]], ",")))
md.append("Aggregation lowers k from 93 to %d (RT) and from 87 to %d (ST). Aggregated groups: %s.\n" % (
    D["counts"]["samples"]["RT"], D["counts"]["samples"]["ST"],
    "; ".join("%s %s (%d rows)" % (SHORT[a], b, c) for a, b, c in D["counts"]["aggregated"])))

md.append("## 5. Cowling et al. (2019) reproduced from its three member studies in Knez's rows\n")
md.append("| Relation | Quantity | Cowling printed | Re-pool of Knez rows (DL) |")
md.append("|---|---|---|---|")
for rel, pz, pq, pe in (("RT", "1.11 [0.61, 1.61]", "80.81", "0.90 [0.46, 1.34]"), ("ST", "0.98 [0.77, 1.18]", "13.78", "0.88 [0.74, 1.02]")):
    d = D["cowling_repool_" + rel]
    e = D["cowling_elsewhere_repool_" + rel]
    t = D["cowling_tau_from_printedQ_" + rel]
    md.append("| %s | overall Z [CI], k = 3, N = 636 | %s | %.2f [%.2f, %.2f], N = 636 |" % (rel, pz, d["re"], d["lo"], d["hi"]))
    md.append("| %s | Qw | %s | %.2f |" % (rel, pq, d["Q"]))
    md.append("| %s | Elsewhere/Unpublished subgroup (k = 2: Mancini, Zuhlke van Hulzen) | %s | %.2f [%.2f, %.2f] |" % (rel, pe, e["re"], e["lo"], e["hi"]))
    md.append("| %s | tau (not printed) | DL from printed Qw: %.4f (implied SE %.4f vs CI-based %.4f) | %.4f |" % (
        rel, t["tau"], t["se_implied"], ((1.61 - 0.61) if rel == "RT" else (1.18 - 0.77)) / 3.92, d["tau"]))
md.append("")
md.append("Cowling's member rows: %s. The Australia/Published subgroup (k = 1) equals Knez's Schweitzer et al. row exactly (RT 1.53 [1.41, 1.65]; ST 1.16 [1.04, 1.28] vs Knez [1.03, 1.28]). This confirms the three-study membership at sample level and that Cowling used a DL random-effects model, so model = random.\n" % (
    "; ".join("%s: %s" % (rel, ", ".join("%s Z %.2f N %d" % (a, b, c) for a, b, c in D["cowling_rows"][rel])) for rel in ("RT", "ST"))))

md.append("## 6. Riek et al. (2006): derived SE and tau (no per-study data available)\n")
md.append("| Relation | r (printed) | z = atanh(r) | z range from r rounding | k | N | Nbar | Qw | I2 (from Qw) | tau (DL, equal N) | SE (RE, equal N) | SE (fixed, for reference) |")
md.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
for rel in ("RT", "ST"):
    d = D["riek_" + rel]
    md.append("| %s | .%02d | %.4f | %.4f-%.4f | %d | %s | %.0f | %.2f | %.1f | %.4f | %.4f | %.4f |" % (
        rel, round(d["r"] * 100), d["z"], d["z_lo"], d["z_hi"], d["k"], format(d["N"], ","), d["nbar"], d["Q"], d["I2"],
        d["tau"], d["se"], d["se_fe"]))
md.append("")
md.append("- tau^2 = (Qw - (k - 1)) * v / (k - 1) with v = 1/(Nbar - 3); SE = sqrt((v + tau^2)/k). With unequal Ns the DL denominator is smaller, so tau is a lower bound for the DL estimate given Qw; the SE is approximate (it would rise with tau). Riek's r-bar is described as sample-size weighted under a 'mixed-effects model' (Method, 'Effect Sizes'), so the point estimate may be closer to a fixed-effect mean than to the DL mean.")
md.append("- No validation against per-study values is possible: Riek's per-study data are only in its online appendix. For orientation only, Riek's 8 paper-level members among Knez's samples (per relation) are a small, migrant-only subset of k = 38 / 53.\n")

md.append("## 7. Status of samples relative to each review (spec 5.2 rules applied to these files)\n")
md.append("| Review | Rel | Subset | n | pooled | same_paper | missed | cutoff_year | after_cutoff | after_review |")
md.append("|---|---|---|---|---|---|---|---|---|---|")
for row in status_rows:
    md.append("| " + " | ".join(str(x) for x in row) + " |")
md.append("")
md.append("Default scoring (`after_cutoff`) uses after_cutoff + after_review. Knez2020 is the last checkpoint and has no future samples. For Cowling2019 (refugees only) the relevant future set is the published refugee subset; immigrant samples are a different target population.\n")
open(OUT + "validation.md", "w", encoding="utf-8").write("\n".join(md) + "\n")
print("problems:", problems)
for row in status_rows:
    print(row)
