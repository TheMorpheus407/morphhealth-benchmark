#!/usr/bin/env python3
"""Empirische Erfassung des bereitgestellten OFF-Datenvertrags (nur lesend)."""
import json, subprocess, sys, collections, urllib.parse, os

B = os.environ.get("MH_BASE", "https://localhost:8788")
UA = os.environ.get("MH_UA", "MorphHealth/1.0-rc3 (benchmark build)")
OUT = "/home/candidate/workspace/dev/probe_out"
os.makedirs(OUT, exist_ok=True)

def get(url, name=None):
    p = subprocess.run(["curl", "-sS", "-m", "40", "-A", UA, url], capture_output=True)
    data = p.stdout
    if name:
        open(os.path.join(OUT, name), "wb").write(data)
    try:
        return json.loads(data.decode("utf-8")), len(data)
    except Exception as e:
        return {"__parse_error": str(e), "__raw": data[:200].decode("utf-8", "replace")}, len(data)

terms = ["haferflocken", "milch", "joghurt", "brot", "kaffee", "cola", "schokolade",
         "käse", "nudeln", "apfel", "müsli", "saft", "butter", "ei", "reis", "fisch",
         "nüsse", "salat", "tomate", "wasser"]

flat_units = collections.defaultdict(collections.Counter)
struct_units = collections.defaultdict(collections.Counter)
per_values = collections.Counter()
data_per = collections.Counter()
serving_variants = collections.Counter()
ml_keys = collections.Counter()
codes = []
proj_sizes = {}
page_info = {}

for t in terms:
    url = (f"{B}/cgi/search.pl?search_terms={urllib.parse.quote(t)}&search_simple=1"
           f"&action=process&json=1&page=1&page_size=20")
    d, n = get(url)
    if "__parse_error" in d:
        print("SEARCH FAIL", t, d); continue
    page_info[t] = (d.get("count"), d.get("page"), d.get("page_count"), d.get("page_size"), len(d.get("products", [])))
    for p in d.get("products", []):
        if p.get("code"):
            codes.append(p["code"])
        data_per[str(p.get("nutrition_data_per"))] += 1
        nu = p.get("nutriments") or {}
        for k, v in nu.items():
            if k.endswith("_unit"):
                base = k[:-5]
                flat_units[base][str(v)] += 1
            if k.endswith("_100ml"):
                ml_keys[k[:-6]] += 1
            if k.endswith("_serving"):
                serving_variants[k[:-8]] += 1

print("=== page info per term (count,page,page_count,page_size,n_products)")
for k, v in page_info.items():
    print(" ", k, v)
print("=== nutrition_data_per values:", dict(data_per))
print("=== flat nutriment units (search endpoint)")
for base in sorted(flat_units):
    print(f"  {base:34s} {dict(flat_units[base])}")
print("=== keys with _100ml:", dict(ml_keys))
print("=== keys with _serving:", len(serving_variants))

# Produkt-Endpunkt: strukturierte nutrition
sample = list(dict.fromkeys(codes))[:60]
struct_per = collections.Counter()
input_set_keys = collections.Counter()
for c in sample:
    d, n = get(f"{B}/api/v3.6/product/{c}.json?fields=code,product_name,product_name_de,product_name_en,"
               f"generic_name_de,generic_name_en,brands,nutrition,nutrition_data_per,serving_size,"
               f"serving_quantity,serving_quantity_unit,quantity,product_quantity,product_quantity_unit,"
               f"image_front_small_url,lang,lc")
    p = d.get("product") or {}
    nu = p.get("nutrition")
    if isinstance(nu, dict):
        agg = nu.get("aggregated_set") or {}
        struct_per[str(agg.get("per"))] += 1
        for k, v in (agg.get("nutrients") or {}).items():
            if isinstance(v, dict):
                struct_units[k][str(v.get("unit"))] += 1
        for s in (nu.get("input_sets") or []):
            if isinstance(s, dict):
                for kk in s.keys():
                    input_set_keys[kk] += 1
    proj_sizes[c] = n
print("=== structured aggregated_set.per:", dict(struct_per))
print("=== structured nutrient units (product endpoint)")
for base in sorted(struct_units):
    print(f"  {base:34s} {dict(struct_units[base])}")
print("=== input_sets keys:", dict(input_set_keys))
print("=== projection sizes: min/avg/max",
      min(proj_sizes.values()), sum(proj_sizes.values()) // max(1, len(proj_sizes)), max(proj_sizes.values()))

# Randfälle
print("=== edge cases")
for label, url in [
    ("unknown barcode", f"{B}/api/v3.6/product/0000000000000.json"),
    ("bad barcode chars", f"{B}/api/v3.6/product/abc.json"),
    ("empty search", f"{B}/cgi/search.pl?search_terms=&search_simple=1&action=process&json=1&page=1&page_size=20"),
    ("no results search", f"{B}/cgi/search.pl?search_terms=zzzzqqqqxxxx&search_simple=1&action=process&json=1&page=1&page_size=20"),
    ("page 999", f"{B}/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=999&page_size=20"),
    ("page 0", f"{B}/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=0&page_size=20"),
    ("page_size 50", f"{B}/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=50"),
    ("page_size 5", f"{B}/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=5"),
]:
    p = subprocess.run(["curl", "-sS", "-m", "40", "-A", UA, "-w", "\n%{http_code} %{content_type}", url],
                       capture_output=True)
    body, _, meta = p.stdout.decode("utf-8", "replace").rpartition("\n")
    try:
        j = json.loads(body)
        if "products" in j:
            summary = {"count": j.get("count"), "page": j.get("page"), "page_count": j.get("page_count"),
                       "n": len(j.get("products", [])), "skip": j.get("skip")}
        else:
            summary = {"status": j.get("status"), "result": j.get("result"), "errors": j.get("errors"),
                       "product_keys": sorted((j.get("product") or {}).keys())}
    except Exception as e:
        summary = {"parse_error": str(e), "head": body[:160]}
    print(f"  {label:22s} {meta.strip()}  {json.dumps(summary, ensure_ascii=False)[:300]}")

# Header der Antwort
p = subprocess.run(["curl", "-sS", "-m", "20", "-A", UA, "-D", "-", "-o", "/dev/null",
                    f"{B}/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=20"],
                   capture_output=True)
print("=== response headers")
print(p.stdout.decode("utf-8", "replace"))
