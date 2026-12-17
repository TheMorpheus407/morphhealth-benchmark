#!/usr/bin/env bash
# Lädt echte Antworten des bereitgestellten Endpunkts als Test-Fixtures.
# Die Fixtures sind Projektionen (kleine Dateien) und stammen aus dem
# OFF-Datenbestand (ODbL), siehe README.
set -euo pipefail
UA="${MH_UA:-MorphHealth/1.0-rc3 (benchmark build)}"
B="${MH_BASE:-https://localhost:8788}"
OUT=/home/candidate/workspace/core/test/fixtures
mkdir -p "$OUT"

get() { curl -sS -m 40 -A "$UA" "$1" -o "$2"; }

# Produktabruf (strukturierte nutrition), verschiedene Bezugsgrößen
get "$B/api/v3.6/product/20003166.json?fields=code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,generic_name_en,brands,nutrition,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,lang,lc" "$OUT/product_oats.json"
get "$B/api/v3.6/product/5449000000439.json?fields=code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,generic_name_en,brands,nutrition,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,lang,lc" "$OUT/product_cola.json"
get "$B/api/v3.6/product/4311501675250.json?fields=code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,generic_name_en,brands,nutrition,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,lang,lc" "$OUT/product_tuna_serving.json"
get "$B/api/v3.6/product/4056489600596.json?fields=code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,generic_name_en,brands,nutrition,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,lang,lc" "$OUT/product_no_nutrition.json"
get "$B/api/v3.6/product/0000000000000.json" "$OUT/product_not_found.json"

# Suche (flache nutritments)
get "$B/cgi/search.pl?search_terms=haferflocken&search_simple=1&action=process&json=1&page=1&page_size=20&fields=code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,generic_name_en,brands,nutriments,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,lang,lc" "$OUT/search_oats.json"
get "$B/cgi/search.pl?search_terms=cola&search_simple=1&action=process&json=1&page=1&page_size=20&fields=code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,generic_name_en,brands,nutriments,nutrition_data_per,serving_size,serving_quantity,serving_quantity_unit,quantity,lang,lc" "$OUT/search_cola.json"

ls -la "$OUT"
