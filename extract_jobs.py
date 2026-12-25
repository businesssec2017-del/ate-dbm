import json, re, openpyxl

SRC = r"C:\Users\ATE\Downloads\Order received - Job List updated list - ERP (1) (1).XLSX"
wb = openpyxl.load_workbook(SRC, data_only=False)
wbv = openpyxl.load_workbook(SRC, data_only=True)

GREEN = {"92D050"}
YELLOW = {"FFFF00"}


def fill(cell):
    f = cell.fill
    if f.patternType == "solid":
        try:
            return str(f.fgColor.rgb)[-6:]
        except Exception:
            return ""
    return ""


def txt(v):
    if v is None:
        return ""
    return re.sub(r"\s+", " ", str(v)).strip()


# ---------- Overall: project code + status ----------
ws = wb["Overall"]
overall = []
for r in range(3, ws.max_row + 1):
    name = txt(ws.cell(r, 4).value)
    if not name:
        continue
    overall.append({
        "row": r,
        "client": txt(ws.cell(r, 2).value),
        "year": txt(ws.cell(r, 3).value),
        "job": name,
        "sheet": txt(ws.cell(r, 5).value),
        "lead": txt(ws.cell(r, 6).value),
        "status": txt(ws.cell(r, 7).value),
        "code": txt(ws.cell(r, 8).value),
    })

# ---------- Active Jobs: billing milestones ----------
ws = wb["Active Jobs "]
wv = wbv["Active Jobs "]
rows = []
for r in range(4, ws.max_row + 1):
    job = txt(ws.cell(r, 3).value)
    if not job:
        continue
    billed = wv.cell(r, 11).value
    total = wv.cell(r, 10).value
    if not isinstance(billed, (int, float)) and not isinstance(total, (int, float)):
        continue
    ms = []
    for c in range(13, ws.max_column + 1, 2):
        cell = ws.cell(r, c)
        v = cell.value
        if not isinstance(v, (int, float)):
            continue
        desc = txt(ws.cell(r, c + 1).value)
        k = fill(cell)
        if k in GREEN:
            st = "billed"
        elif k in YELLOW:
            st = "pending"
        else:
            st = "not_started"
        ms.append({"pct": float(v), "desc": desc, "status": st, "colour": k})
    rows.append({
        "row": r,
        "sno": txt(ws.cell(r, 1).value),
        "client": txt(ws.cell(r, 2).value),
        "job": job,
        "status_billed": wv.cell(r, 4).value,
        "sheet": txt(ws.cell(r, 5).value),
        "lead": txt(ws.cell(r, 6).value),
        "order_date": txt(wv.cell(r, 8).value),
        "last_bill": txt(wv.cell(r, 9).value),
        "total_pct": float(total) if isinstance(total, (int, float)) else None,
        "billed_pct": float(billed) if isinstance(billed, (int, float)) else None,
        "to_bill_pct": float(wv.cell(r, 12).value) if isinstance(wv.cell(r, 12).value, (int, float)) else None,
        "milestones": ms,
    })

out = {"overall": overall, "active": rows}
with open(r"C:\Users\ATE\Downloads\ate-dbm\jobs.json", "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=1)

print("overall rows:", len(overall))
print("active rows:", len(rows))
print("with milestones:", sum(1 for x in rows if x["milestones"]))
print("total milestones:", sum(len(x["milestones"]) for x in rows))
for x in rows[:3]:
    print(x["job"], x["billed_pct"], x["total_pct"], [(m["pct"], m["status"]) for m in x["milestones"]][:4])
