"""Makes completionist_needs.luau: what has to be taken at each gang operation and bank for the game to count it.
Gang operations: read together from several guides, facts only, not checked in the game. "?": the guides disagree. Which banks have a vault:
the clues the mod has (Open GTA 6 Map, CC BY 4.0) and Save Garage's notes (GPL-3.0). That gives 7 of the game's 8. usage: build_needs.py"""
import re
from pathlib import Path
LIB = Path(__file__).resolve().parent.parent / 'scripts/lib'
# Three were settled by a save where the place is cleared and the game names what was taken there.
# w a weapon variant, v a standout vehicle, t a watch, s a safe
GANGS = '''
Fishing Shacks: w Kingfishers W-22 Small Game Rifle
Sunrise RV Park: w Kingfishers Akulus | s | s
Manatee Motel: w Kingfishers Laird 350 | s?
Kingpin Bowling: w Gutterball Moreland 850 | s | t Crowex Octane 'Orca'
June Warehouse: w Kolt & Associates Vatra SMG | v Vapid Truth & Justice Caracara | s?
La Cascara Motel: w Scrapper VF5C | v Vapid Firebug Dominator | s
Brooks Boatworks: w Clunker 556 | v Vapid Smuggler Caracara | s | s
Stash House: w Kolt & Associates 556 | s
M7 Compound: w Marabunta Grande KZ-59 | v Albany Teniente Manana | s
Weed Grow: w Marabunta Grande Type 9 | v Albany Verdant Buccaneer | s | s?
Palmer Fishing Warehouse: w La Polilla Negra KZ-59 | t Crowex Octane 'Elite' | s
Watson Bay Safehouse: w La Polilla Negra VF-G1 | v Canis Black Moth Kamacho | t B&G Ark Royal Quantum | s
Farm Fix Meth Lab: w Throttler Verro | v Western Searing Zombie Bobber | s
Biker Hideout: w Ride Free H&L .38 | v LCC Monarch Avarus | s
Irons Building Supply: w Final Chapter KVGA-12 | s
Hog Stars Garage: w Final Chapter Shortstraw | v Bravado Devil's Rope Gauntlet | s?
Sound4Sound Studio: w San4San K17 | v Buckingham Bourbon Windsor | s?
La Perle Trap House: w Chromium W-10 | v Pegassi Charred Toros
Illegal Sneaker Trade: s
JanJak's Garage: w San4San KZ-59 | v Declasse Pink Gin Tulip | s
Parlor Apartments: w San4San Gorse 425 | s
Southside Trap House: t B&G Ark Royal Ashore
Kamar Devon Community Center: w PTT Youngin$ K17 | t Novak Laurent Argonaut
Saber Shipping Yard: w? ES9 or ES18 Pistol | v Dundreary Cherry Bomb Chino | s
Casa Guardia: w Guardia Brothers FRA | v Benefactor Nightlight Schafter | t Crowex Ambassador | s
Saber Shipping Facility: w Guardia Brothers VF5 | t B&G Ark Royal Ashore | s
Exotic Animals Front: s
Mill Station Radar Base: w Hostile Super400 | s?
Industrial Weed Grow: w Chronic Vatra SMG | v Vapid Cultivator Sandking | s?
Slator Towing Inc: v Imponte Bloodbath Phoenix | s?
Leonida Carrier Warehouse: w GRX 556 | v Canis Gunrunner Kamacho | t Crowex Octane 'Midas' | s
Cigar Import: s
Chatfield Storage & Logistics: w Quarter Mile ES9 | v Progen Purple Drank Emerus | s
Ocean Beach Lab: w Zodiac Nipper .38 | s?
Vespucci Mansion: w Kingpin Heathen | v Progen Royal Ruby Emerus | s | s?
Gas Station Meth Front: s
Walker Farm: s
Carter Mining Boathouse: s
Illegal Goods Store: w Eris Fresh DSG9 | v Maibatsu Tropical Manchez | s?
'''   # Backroom Weed Front: a safe, but the mod has no place of that name
data = (LIB / 'completionist_data.luau').read_text(encoding='utf-8')
def spots(cat): return re.findall(r'\{ "([^"]+)", [-\d.]+, [-\d.]+, [-\d.]+, "([^"]+)" \}', re.search(r'\{ id = "%s", name.*?\n    \} \}' % cat, data, re.S)[0])
want = dict(l.split(': ', 1) for l in GANGS.strip().splitlines()); out = {}
for i, name in spots('gang'):
    out[i] = '|'.join(re.sub(r'^([wvts])(\??) ?', lambda m: m[1] + (m[2] or ' '), p.strip()) for p in want.pop(name).split(' | '))
assert not want, want
clues = ''.join((LIB / f'completionist_cards{n}.luau').read_text(encoding='utf-8') for n in (1, 2, 3)).replace('\\n', '\n')
told = {i: 'Robbery: Vault' in m[0] for i, name in spots('bank') for m in [re.search(rf'^{i} .*Robbery: \w+', clues, re.M)] if m}
SAVES = {'r-f11a988d', 'r-22c7ce5a', 'r-b23735cd', 'r-4e0ef11d', 'r-e9f95df9'}   # Save Garage: taken vaults in saves
vaults = SAVES | {i for i, v in told.items() if v}; open_ = {i for i, name in spots('bank')} - vaults - set(told)
assert not [i for i in SAVES if told.get(i) is False] and len(vaults) == 7 and len(open_) == 2, (vaults, open_)   # the game has 8: one of the two
for i, name in spots('bank'): out[i] = 'c |s |b ' if i in vaults else 'c |s |b?' if i in open_ else 'c |s '
text = '\\n' + ''.join(f'{i} {t}\\n' for i, t in out.items()); assert '"' not in text
(LIB / 'completionist_needs.luau').write_text('-- Made by tools/build_needs.py. What has to be taken at a place, by kind; "?": not certain. Banks and stores without a line: completionist_jobs.\nreturn { text = "' + text + '" }\n', encoding='utf-8', newline='\n')
print(len(out), 'places')
