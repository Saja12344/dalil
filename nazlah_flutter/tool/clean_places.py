"""Classify and prune places for the Dalil Flutter app.

Input : ../Nazlah/Resources/SampleData/places.json (source of truth)
Output: assets/data/places.json (slim, app-ready) + a summary on stdout.
Run   : python3 tool/clean_places.py   (from nazlah_flutter/)
"""
import json, math, re, collections, pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT.parent / "Nazlah/Resources/SampleData/places.json"
CAT = ROOT.parent / "Nazlah/Resources/SampleData/metro_catalog.json"
OUT = ROOT / "assets/data/places.json"

MAX_WALK_MIN = 20          # Dalil is last-mile: farther than this is not a "get off and walk" place
STREET_FACTOR = 1.25       # straight line -> street distance
METERS_PER_MIN = 80

# Editorial entries carrying ratings were never sourced (looked invented).
SUSPECT_EDITORIAL = {"سطر كافد", "صحن العليا", "ضوء البطحاء", "قطرة STC", "كiosk الرواق", "تمرات قصر الحكم", "ساحة الاتصالات"}

RULES = [  # (new category | None=drop, reason, keywords)
    (None, "bank/ATM", ["بنك", "مصرف", "bank", "الراجحي", "al rajhi", "الإنماء", "الانماء", "الأهلي", "snb", "صراف", "atm", "ساب"]),
    (None, "office/utility", ["شركة", "مؤسسة", "foundation", "headquarters", "وقف", "laundry", "لاندري", "مشغل", "بوابة القطار"]),
    (None, "temporary event", ["معرض الكتاب"]),
    ("health", "", ["مستشفى", "hospital", "الحبيب", "لصحة", "اخصائي", "عيون", "عيادة", "عيادات", "clinic", "طب", "medical", "صحي", "مجمع طب"]),
    ("shopping", "", ["مول", "mall", "بلازا", "plaza", "سوق", "souq", "الفيصلية", "مخازن", "معرض الأقمشة", "هوم سنتر", "جاليرى"]),
    ("grocery", "", ["أسواق", "اسواق", "بنده", "panda", "spar", "سبار", "العثيم", "othaim", "تموينات", "markets", "الطازج", "الدانوب", "سوبر ماركت", "supermarket", "market", "سبينس", "نيستو", "تمیمي", "mini market", "ترولي", "carrefour", "كارفور", "lulu", "لولو", "التميمي"]),
]
KEEP = {"restaurant", "cafe", "pharmacy", "gym", "park", "dessert", "cowork", "viewpoint"}

def meters(a, b):
    r = 6371000.0
    p1, p2 = math.radians(a[0]), math.radians(b[0])
    dp, dl = p2 - p1, math.radians(b[1] - a[1])
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(min(1, math.sqrt(h)))

def classify(p):
    if p["category"] in KEEP:
        return p["category"], ""
    blob = f'{p["nameAr"]} {p["nameEn"]} {p.get("shortDescriptionAr", "")}'.lower()
    for cat, reason, keys in RULES:
        if any(k.lower() in blob for k in keys):
            return cat, reason
    return None, "unclassified"

def main():
    places = json.loads(SRC.read_text())["places"]
    stations = {s["id"]: s for s in json.loads(CAT.read_text())["stations"]}
    dropped, kept, seen = collections.Counter(), [], set()
    recat = collections.Counter()
    for p in places:
        if p["source"] == "sample" or p["nameAr"] in SUSPECT_EDITORIAL:
            dropped["fake/sample"] += 1; continue
        desc = p.get("shortDescriptionAr", "")
        if "حافلة" in desc:
            dropped["needs a bus"] += 1; continue
        cat, reason = classify(p)
        if cat is None:
            dropped[reason] += 1; continue
        if cat != p["category"]:
            recat[f'{p["category"]}->{cat}'] += 1
        st = stations.get(p["stationId"])
        if not st:
            dropped["unknown station"] += 1; continue
        m = meters((st["latitude"], st["longitude"]), (p["latitude"], p["longitude"])) * STREET_FACTOR
        walk = max(1, round(m / METERS_PER_MIN))
        if walk > MAX_WALK_MIN:
            dropped[f"walk > {MAX_WALK_MIN} min"] += 1; continue
        key = (p["nameAr"].strip(), p["stationId"])
        if key in seen:
            dropped["duplicate"] += 1; continue
        seen.add(key)
        exit_match = re.search(r"مخرج\s*(\d+)", desc)
        generated = bool(re.match(r"^من مخرج \d+ في .+، حوالي", desc))
        item = {
            "id": p["id"],
            "nameAr": p["nameAr"].strip(),
            "nameEn": p["nameEn"].strip(),
            "category": cat,
            "stationId": p["stationId"],
            "relation": p["stationRelation"],
            "lat": round(p["latitude"], 6),
            "lng": round(p["longitude"], 6),
        }
        if exit_match:
            item["exit"] = exit_match.group(1)
        if desc and not generated:
            item["noteAr"] = desc
            en = p.get("shortDescriptionEn", "")
            if en and en != desc:
                item["noteEn"] = en
        tags = [t for t in (p.get("editorialTags") or []) if t != "worthTheStop"]
        if tags:
            item["tags"] = tags
        if p["source"] == "editorial":
            item["editorial"] = True
        if p.get("mapsURL"):
            item["maps"] = p["mapsURL"]
        kept.append(item)
    OUT.write_text(json.dumps({"places": kept}, ensure_ascii=False, separators=(",", ":")))
    print(f"in: {len(places)}  kept: {len(kept)}  dropped: {sum(dropped.values())}")
    print("dropped:", dict(dropped.most_common()))
    print("recategorized:", dict(recat.most_common()))
    print("kept by category:", dict(collections.Counter(p["category"] for p in kept).most_common()))
    print(f"size: {SRC.stat().st_size // 1024} KB -> {OUT.stat().st_size // 1024} KB")

if __name__ == "__main__":
    main()
