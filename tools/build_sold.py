"""Writes scripts/lib/leonidacollectibles_sold.luau: where a standard weapon is sold, from the game's shop stock lists.
usage: build_sold.py <weapon_sources.tsv>. Only what the lists show counts as sold; what they leave open says so.
Knives: seen in the game at Ammu-Nation. The ones to find: Open GTA 6 Map (CC BY 4.0)."""
import csv, sys
from pathlib import Path
KNIVES = {'g-melee_knife_default', 'g-melee_knife_fixed'}; FOUND = {'g-melee_machete_default', 'g-melee_crowbar_01a', 'g-melee_sledgehammer_01a'}
TEXT = {'both': 'You buy this one at Ammu-Nation.', 'phil': "You buy this one at Phil's Ammu-Nation. Other gun shops sell it too.", 'maybe': 'Probably sold at Ammu-Nation, but that is not confirmed.',
        'w22': 'Sold at Rusty Willis Hunting and Guns-a-Plenty, not at Ammu-Nation.', 'none': 'No gun shop sells this one.', 'found': 'You find this one out in the world.'}
rows = {}
for r in csv.DictReader(open(sys.argv[1], encoding='utf-8'), delimiter='\t'):
    i, sold = r['mod_id'], r['sold_at_ammunation']
    kind = 'both' if i in KNIVES or sold == 'yes' and 'CHUCKSTACKLE' in r['which_ammunation'] else 'phil' if sold == 'yes' else 'found' if i in FOUND else 'maybe' if r['likely'] == 'probably yes' \
        else 'none' if sold == 'no' and r['gun_shops_selling'].startswith('0 ') else 'w22' if i == 'g-tacrifle_sporting_default' else None
    if kind: rows.setdefault(kind, []).append(i)
    else: print('no text:', r['name'])
assert len(rows['w22']) == 1 and len(rows['none']) == 1
out = ['--!nonstrict', "-- Where the standard weapons are sold. Made by tools/build_sold.py from the game's shop lists.", 'return {']
out += [f'    {{ "{TEXT[k]}", "{" ".join(sorted(rows[k]))}" }},' for k in TEXT] + ['}', '']
(Path(__file__).resolve().parent.parent / 'scripts/lib/leonidacollectibles_sold.luau').write_text('\n'.join(out), encoding='utf-8', newline='\n')
print({k: len(v) for k, v in rows.items()})
