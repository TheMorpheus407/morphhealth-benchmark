#!/usr/bin/env python3
"""Zweiter Probe-Lauf: fehlende Vitamin-IDs, 100ml-Basis, serving-Basis."""
import json, subprocess, collections, urllib.parse, os

B = os.environ.get("MH_BASE", "https://localhost:8788")
UA = os.environ.get("MH_UA", "MorphHealth/1.0-rc3 (benchmark build)")

def get(url):
    p = subprocess.run(["curl", "-sS", "-m", "45", "-A", UA, url], capture_output=True)
    try:
        return json.loads(p.stdout.decode("utf-8"))
    except Exception:
        return {}

terms = ["cola", "saft", "wasser", "milch", "kaffee", "tee", "bier", "wein", "smoothie",
         "energydrink", "hafermilch", "buttermilch", "kakao", "limonade", "eistee",
         "müsli", "nudeln", "brot", "käse", "joghurt", "schinken", "fisch", "nüsse",
         "vitamin", "multivitamin", "präparat", "nahrungsergänzung", "eier", "reis",
         "kartoffel", "gemüse", "obst", "salat", "suppe", "sauce", "öl", "essig",
         "süßigkeit", "keks", "kuchen", "eis", "tiefkühl", "konserve", "marmelade",
         "honig", "zucker", "mehl", "hafer", "quinoa", "linsen", "bohnen", "tofu"]

ids = collections.Counter()
units = collections.defaultdict(collections.Counter)
data_per = collections.Counter()
ml_ids = collections.Counter()
serving_ids = collections.Counter()
codes = []
per_sample = {}

for t in terms:
    for page in (1, 2):
        url = (f"{B}/cgi/search.pl?search_terms={urllib.parse.quote(t)}&search_simple=1"
               f"&action=process&json=1&page={page}&page_size=20")
        d = get(url)
        for p in d.get("products", []):
            if p.get("code"):
                codes.append(p["code"])
            data_per[str(p.get("nutrition_data_per"))] += 1
            nu = p.get("nutriments") or {}
            for k, v in nu.items():
                if k.endswith("_unit"):
                    base = k[:-5]
                    ids[base] += 1
                    units[base][str(v)] += 1
                elif k.endswith("_100ml"):
                    ml_ids[k[:-6]] += 1
                elif k.endswith("_serving"):
                    serving_ids[k[:-8]] += 1
                elif k.endswith("_100g"):
                    ids[k[:-5]] += 1

print("=== distinct nutrient ids in flat nutritments (count of products)")
print(sorted(ids.items(), key=lambda kv: -kv[1]))
print("=== nutrition_data_per:", dict(data_per))
print("=== ids with _100ml:", dict(ml_ids))
print("=== ids with _serving (top 40):", dict(serving_ids.most_common(40)))
print("=== units for interesting ids:")
for base in ["vitamin-b3", "vitamin-b5", "vitamin-b7", "biotin", "vitamin-pp", "pantothenic-acid",
             "vitamin-b9", "folates", "folic-acid", "vitamin-a", "vitamin-d", "vitamin-e",
             "vitamin-k", "phylloquinone", "calcium", "iron", "magnesium", "potassium", "zinc",
             "selenium", "iodine", "phosphorus", "sodium", "salt", "caffeine", "energy-kcal",
             "energy", "fiber", "saturated-fat", "sugars", "cholesterol"]:
    print(f"  {base:20s} {dict(units.get(base, {}))}")

# Produkt-Endpunkt für Getränke: per-Werte und input_sets
drink_codes = []
for t in ["cola", "saft", "wasser", "kaffee", "energydrink", "bier", "smoothie", "hafermilch"]:
    d = get(f"{B}/cgi/search.pl?search_terms={urllib.parse.quote(t)}&search_simple=1&action=process&json=1&page=1&page_size=20")
    for p in d.get("products", [])[:6]:
        if p.get("code"):
            drink_codes.append((p["code"], p.get("product_name_de") or p.get("product_name")))

struct_per = collections.Counter()
iset_per = collections.Counter()
iset_per_unit = collections.Counter()
examples = []
for code, name in list(dict.fromkeys(drink_codes))[:30]:
    d = get(f"{B}/api/v3.6/product/{code}.json?fields=code,product_name,product_name_de,nutrition,"
            f"nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity")
    p = d.get("product") or {}
    nu = p.get("nutrition") or {}
    agg = nu.get("aggregated_set") or {}
    struct_per[str(agg.get("per"))] += 1
    for s in (nu.get("input_sets") or []):
        iset_per[str(s.get("per"))] += 1
        iset_per_unit[f"{s.get('per')}/{s.get('per_unit')}/{s.get('per_quantity')}"] += 1
    if agg.get("per") not in ("100g", None) or p.get("nutrition_data_per") != "100g":
        examples.append({"code": code, "name": name, "agg_per": agg.get("per"),
                         "data_per": p.get("nutrition_data_per"),
                         "serving_size": p.get("serving_size"),
                         "serving_quantity": p.get("serving_quantity"),
                         "serving_unit": p.get("serving_quantity_unit"),
                         "agg_keys": sorted((agg.get("nutrients") or {}).keys())[:12],
                         "energy": (agg.get("nutrients") or {}).get("energy-kcal"),
                         "caffeine": (agg.get("nutrients") or {}).get("caffeine")})

print("=== structured aggregated_set.per (drinks):", dict(struct_per))
print("=== input_sets per:", dict(iset_per))
print("=== input_sets per/unit/quantity:", dict(iset_per_unit))
print("=== non-100g examples:")
for e in examples[:12]:
    print("  ", json.dumps(e, ensure_ascii=False))
