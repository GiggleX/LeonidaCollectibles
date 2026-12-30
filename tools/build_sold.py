"""Writes scripts/lib/leonidacollectibles_sold.luau: where a standard weapon is sold, from the game's shop stock lists.
usage: build_sold.py <weapon_sources.tsv> <shoplists.json> <stores.json>. All 26 gun shops use one common list (15812a9b); stores.json has what each
of them adds and leaves out. Seven weapons are in none of these: for those it is what the author knows from playing (30 December 2026), SEEN.
The ones to find: Open GTA 6 Map (CC BY 4.0)."""
import csv, json, sys
from pathlib import Path
POOL, PHIL, CHUCK, TWO = '15812a9b', '1b137a77', '27aa8f35', {'5d0879f0', 'bc85bd5d'}   # the gun shops' list; Phil's, Chuck's Tackle; Guns-a-Plenty and Rusty Willis
FOUND = {'g-melee_machete_default', 'g-melee_crowbar_01a', 'g-melee_sledgehammer_01a'}; SEEN = {'g-melee_bat_default': 'pick', 'g-melee_bat_metal': 'pick', 'g-thrown_molotov_default': 'pick', 'g-special_flaregun_default': 'pick',
        'g-thrown_grenade_default': 'more', 'g-thrown_flashbang_default': 'more', 'g-thrown_bomb_default': 'more'}
TEXT = {'all': 'Every gun shop sells this one.', 'both': 'You buy this one at Ammu-Nation.', 'phil': "You buy this one at Phil's Ammu-Nation. Other gun shops sell it too.",
        'more': 'Sold at Ammu-Nation and other gun shops.', 'pick': "A random pickup. It can't be bought.", 'w22': 'Sold at Rusty Willis Hunting and Guns-a-Plenty, not at Ammu-Nation.', 'none': 'No gun shop sells this one.', 'found': 'You find this one out in the world.'}
lists = json.load(open(sys.argv[2], encoding='utf-8')); rules = json.load(open(sys.argv[3], encoding='utf-8'))['rules']
common = {e[0] for e in lists['lists'][POOL]}; shops = {}
for r in lists['rules']:
    if r[1] == POOL and r[0] != 'bb9fd779':   # that one belongs to no shop
        own = rules[r[0]]; shops[r[0]] = (common | {e[0] for e in own.get('IN', [])}) - {e[0] for e in own.get('OUT', [])}
assert len(shops) == 26 and {PHIL, CHUCK} | TWO <= set(shops)
rows = {}
for r in csv.DictReader(open(sys.argv[1], encoding='utf-8'), delimiter='\t'):
    i = r['mod_id']; at = {s for s, stock in shops.items() if r['hash'] in stock}
    assert r['sold_at_ammunation'] != 'yes' or at & {PHIL, CHUCK}, r; assert r['sold_at_ammunation'] != 'no' or not at & {PHIL, CHUCK}, r
    kind = 'all' if len(at) == 26 else 'both' if {PHIL, CHUCK} <= at else 'phil' if PHIL in at else 'w22' if at == TWO else 'found' if i in FOUND else 'none' if r['hash'] in common and not at else SEEN.get(i)
    assert not (at and i in SEEN), r
    if kind: rows.setdefault(kind, []).append(i)
    else: print('no text:', r['name'], len(at))
out = ['--!nonstrict', "-- Where the standard weapons are sold. Made by tools/build_sold.py from the game's shop lists.", 'return {']
out += [f'    {{ "{TEXT[k]}", "{" ".join(sorted(rows[k]))}" }},' for k in TEXT] + ['}', '']
(Path(__file__).resolve().parent.parent / 'scripts/lib/leonidacollectibles_sold.luau').write_text('\n'.join(out), encoding='utf-8', newline='\n')
print({k: len(v) for k, v in rows.items()})
