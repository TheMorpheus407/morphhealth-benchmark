#!/usr/bin/env python3
"""Dritter Probe-Lauf: Basis-Semantik (100g/100ml/serving) flach vs. strukturiert."""
import json, subprocess, os, urllib.parse

B = os.environ.get("MH_BASE", "https://localhost:8788")
UA = os.environ.get("MH_UA", "MorphHealth/1.0-rc3 (benchmark build)")

def get(url):
    p = subprocess.run(["curl", "-sS", "-m", "45", "-A", UA, url], capture_output=True)
    try:
        return json.loads(p.stdout.decode("utf-8")), len(p.stdout)
    except Exception as e:
        return {"__err": str(e)}, len(p.stdout)

# 1) Felder, die in Projektionen funktionieren
print("=== projection support (product endpoint)")
for fields in ["code,nutrition,nutrition_data_per,serving_quantity,serving_quantity_unit,serving_size,quantity,product_quantity,product_quantity_unit",
               "code,nutrition",
               "code,nutrition,product_name_de,brands"]:
    d, n = get(f"{B}/api/v3.6/product/5449000000996.json?fields={fields}")
    p = d.get("product", {})
    print(f"  size={n:6d} keys={sorted(p.keys())}")

print("=== projection support (search endpoint)")
for fields in ["code,product_name,product_name_de,product_name_en,brands,nutriments,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,image_front_small_url",
               "code,product_name,brands,nutriments,nutrition_data_per,serving_quantity,serving_quantity_unit"]:
    d, n = get(f"{B}/cgi/search.pl?search_terms=cola&search_simple=1&action=process&json=1&page=1&page_size=20&fields={fields}")
    ps = d.get("products", [])
    print(f"  size={n:7d} n={len(ps)} keys={sorted(ps[0].keys()) if ps else []}")

# 2) Kandidaten mit ungewöhnlicher Basis sammeln
cands = {}
for term in ["cola", "saft", "wasser", "kaffee", "energydrink", "bier", "milch", "joghurt",
             "müsli", "suppe", "sauce", "konserve", "tiefkühl", "eis", "honig", "zucker"]:
    d, _ = get(f"{B}/cgi/search.pl?search_terms={urllib.parse.quote(term)}&search_simple=1"
               f"&action=process&json=1&page=1&page_size=20"
               f"&fields=code,product_name,product_name_de,brands,nutriments,nutrition_data_per,"
               f"serving_size,serving_quantity,serving_quantity_unit,quantity")
    for p in d.get("products", []):
        c = p.get("code")
        if not c:
            continue
        per = p.get("nutrition_data_per")
        if per in ("100ml", "serving", None) and c not in cands:
            cands[c] = p

print("=== Kandidaten:", len(cands))
rows = []
for c, p in list(cands.items())[:28]:
    d, _ = get(f"{B}/api/v3.6/product/{c}.json?fields=code,product_name,product_name_de,nutrition,"
               f"nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity")
    sp = d.get("product", {})
    nu = p.get("nutriments") or {}
    agg = ((sp.get("nutrition") or {}).get("aggregated_set") or {})
    agg_n = agg.get("nutrients") or {}
    isets = ((sp.get("nutrition") or {}).get("input_sets") or [])
    def f(x):
        return None if x is None else round(float(x), 3)
    rows.append({
        "code": c,
        "name": (sp.get("product_name_de") or p.get("product_name_de") or p.get("product_name") or "")[:28],
        "data_per_flat": p.get("nutrition_data_per"),
        "data_per_prod": sp.get("nutrition_data_per"),
        "agg_per": agg.get("per"),
        "flat_100g_kcal": f(nu.get("energy-kcal_100g")),
        "flat_serv_kcal": f(nu.get("energy-kcal_serving")),
        "flat_100ml_kcal": f(nu.get("energy-kcal_100ml")),
        "agg_kcal": (agg_n.get("energy-kcal") or {}).get("value"),
        "agg_source_per": (agg_n.get("energy-kcal") or {}).get("source_per"),
        "serv_qty": sp.get("serving_quantity"),
        "serv_unit": sp.get("serving_quantity_unit"),
        "serv_size": sp.get("serving_size"),
        "isets": [(s.get("per"), s.get("per_quantity"), s.get("per_unit")) for s in isets][:3],
    })
for r in rows:
    print(" ", json.dumps(r, ensure_ascii=False))

# 3) Vollständiges Beispiel: strukturiertes input_sets für ein serving-Produkt
print("=== detail for one serving-based product")
for c, p in cands.items():
    if p.get("nutrition_data_per") == "serving":
        d, _ = get(f"{B}/api/v3.6/product/{c}.json?fields=code,product_name,nutrition,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit")
        print(json.dumps(d.get("product"), ensure_ascii=False)[:2600])
        break
