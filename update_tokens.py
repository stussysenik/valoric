import json

with open('ds/tokens.json', 'r') as f:
    data = json.load(f)

data['workbench']['rail'] = {"default": 56, "icon-only": 40}
data['workbench']['page'] = {
    "design": {"toolbar": 40, "panel1": 240, "panel2": 240},
    "logic": {"toolbar": 40, "panel1": 240, "panel2": 240},
    "motion": {"toolbar": 40, "panel1": 240, "panel2": 240}
}
data['workbench']['frame'] = {
    "desktop": {"h": 900, "w": 1440},
    "phone": {"h": 812, "w": 375},
    "tablet": {"h": 1194, "w": 834}
}
data['workbench']['timeline'] = {"max": 320, "min": 96}
data['workbench']['modes'] = ["design", "logic", "motion"]

with open('ds/tokens.json', 'w') as f:
    f.write(json.dumps(data, sort_keys=True, separators=(',', ':')))
