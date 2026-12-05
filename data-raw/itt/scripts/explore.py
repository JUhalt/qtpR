import os
import csv, math, sys
EX = os.environ.get("QTP_ITT_ROOT", "chain/") + "extract/"  # folder holding extract/ and build/ (set QTP_ITT_ROOT)

def num(s):
    return float(str(s).replace(",", "").strip())

def load(rel):
    f = EX + ("knez_rt" if rel == "RT" else "knez_st") + "/final/table.csv"
    rows = [r for r in csv.DictReader(open(f, encoding="utf-8")) if r["row_type"] == "study"]
    out = []
    for r in rows:
        N = num(r["N"]); z = num(r["Z"]); lo = num(r["ci_lower"]); hi = num(r["ci_upper"])
        out.append(dict(label=r["study_as_printed"], year=r["year"], N=N, z=z, lo=lo, hi=hi,
                        zs=num(r["z_stat"]), mt=r["migrant_type"], pub=r["public_dataset"]))
    return out

def dl(y, v):
    w = [1 / x for x in v]
    sw = sum(w)
    yf = sum(a * b for a, b in zip(w, y)) / sw
    Q = sum(a * (b - yf) ** 2 for a, b in zip(w, y))
    k = len(y)
    c = sw - sum(a * a for a in w) / sw
    t2 = max(0.0, (Q - (k - 1)) / c)
    ws = [1 / (x + t2) for x in v]
    yr = sum(a * b for a, b in zip(ws, y)) / sum(ws)
    se = 1 / math.sqrt(sum(ws))
    I2 = max(0, (Q - (k - 1)) / Q) * 100
    return dict(k=k, fe=yf, se_fe=1 / math.sqrt(sw), Q=Q, tau2=t2, tau=math.sqrt(t2), re=yr, se=se,
                lo=yr - 1.96 * se, hi=yr + 1.96 * se, I2=I2)

for rel in ["RT", "ST"]:
    d = load(rel)
    print(rel, "rows", len(d), "sumN", sum(x["N"] for x in d))
    # se checks
    for x in d:
        se_n = 1 / math.sqrt(x["N"] - 3)
        se_ci = (x["hi"] - x["lo"]) / 3.92
        se_z = x["z"] / x["zs"] if x["zs"] != 0 else float("nan")
        Nci = 1 / se_ci ** 2 + 3 if se_ci > 0 else float("nan")
        Nz = 1 / se_z ** 2 + 3 if se_z == se_z and se_z > 0 else float("nan")
        flag = ""
        if abs(se_ci - se_n) > 0.0026 + 0.15 * se_n:
            flag = "CI!"
        if se_z == se_z and abs(se_z - se_n) / se_n > 0.1:
            flag += " z!"
        if flag:
            print("  ", rel, x["label"], x["N"], "se_n %.4f se_ci %.4f se_z %.4f Nci %.0f Nz %.0f" % (se_n, se_ci, se_z, Nci, Nz), flag)
    y = [x["z"] for x in d]
    v = [1 / (x["N"] - 3) for x in d]
    r = dl(y, v)
    print("  DL printed N:", {k: round(val, 4) for k, val in r.items()})
    # using z-stat implied variances
    v2 = [(x["z"] / x["zs"]) ** 2 if x["zs"] != 0 else 1 / (x["N"] - 3) for x in d]
    r2 = dl(y, v2)
    print("  DL z-implied var:", {k: round(val, 4) for k, val in r2.items()})
    for mt in ["Immigrant", "Refugee"]:
        dd = [x for x in d if x["mt"] == mt]
        r3 = dl([x["z"] for x in dd], [1 / (x["N"] - 3) for x in dd])
        print("  ", mt, {k: round(val, 4) for k, val in r3.items()})
