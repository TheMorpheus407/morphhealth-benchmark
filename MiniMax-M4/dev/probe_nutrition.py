import json, sys
d = json.load(open(sys.argv[1]))
p = d['product']
n = p.get('nutrition')
print('type:', type(n).__name__)
if isinstance(n, dict):
    ks = sorted(n.keys())
    print('n keys:', len(ks))
    print(ks)
    print(json.dumps(n, ensure_ascii=False)[:3000])
else:
    print(repr(n)[:2000])
print('nutrition_data_per:', p.get('nutrition_data_per'))
print('serving_quantity:', p.get('serving_quantity'), p.get('serving_quantity_unit'))
print('product_quantity:', p.get('product_quantity'), p.get('product_quantity_unit'))
print('serving_size:', p.get('serving_size'))
print('nutrient_levels:', p.get('nutrient_levels'))
print('vitamins_tags:', p.get('vitamins_tags'))
print('minerals_tags:', p.get('minerals_tags'))
print('unknown_nutrients_tags:', p.get('unknown_nutrients_tags'))
