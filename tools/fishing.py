"""Fishing Spots: a list of its own under Misc instead of a second name for Fish Species. Called by build_mod.py.
The places are the game's fishing hotspots, one for each kind of fish: GTAVIMap by jeanropke, from Save Garage's map (GPL-3.0).
Its names belonged to other places. Since 31 December 2026 the names are those of the game's own list (discovery.zmt), checked against the outlines of
its fishing areas (americascommon.rpf): 28 places lie in the area of their fish, seven did not and are now in its middle. Check: ../stats-research/fishing_check.py."""
import re
SPOTS = """Bluegill|-5642|-375|0|fishing--4915--543
Redfin Pickerel|-3358|464|0
Bluestriped Grunt|-3893|-7559|0
Hogfish|-1164|-5624|0
Candy Fish|-2088|4516|20
Redbreast Sunfish|-4373|2486|5
Northern Red Snapper|-7005|-3932|0|fishing--7134--4228
Lake Chubsucker|-1682|7079|0
Yellowtail Snapper|-6002|-7407|0|fishing--4968--7340
Common Snook|384|820|0|fishing-459-591
Atlantic Spadefish|-2277|-8316|0
Tiger Grouper|-9059|4410|0
Littlehead Porgy|-8494|1478|0
Atlantic Thread Herring|2444|2819|0
Leonida Gar|-3728|-2952|0|fishing--3474--2886
Cobia|2790|1355|0
Mahi-Mahi|-8257|-6907|0
Channel Catfish|-3972|1542|0
Salt Fish|-1781|4829|20|fishing--2234-4606
Stoplight Parrotfish|-3845|-5813|0
Rock Sea Bass|-6045|-3176|0
Black Grouper|-7480|-4682|0
American Eel|-3483|-4750|0
Permit|540|-2448|0
Spotted Moray Eel|1111|5552|0
Largemouth Bass|-4216|-3805|0
Atlantic Tarpon|-6622|4623|0
Atlantic Spanish Mackerel|-2518|-6803|0
Black Drum|-4933|8231|0
Striped Bass|-2017|8855|0
Red Lionfish|-7221|-1735|0
Yellowfin Tuna|-8529|-1382|0
Great Barracuda|-1720|-6214|0
Greater Amberjack|2535|-1945|0|fishing-2587--2305
Green Moray Eel|-357|7332|0"""   # with an id: its first place was outside the fishing area, and the id is still that one, for the marks
ROWS = [(r[0], int(r[1]), int(r[2]), int(r[3])) for r in (l.split('|') for l in SPOTS.split('\n'))]
IDS = {(int(r[1]), int(r[2])): r[4] for r in (l.split('|') for l in SPOTS.split('\n')) if len(r) > 4}
key = lambda x, y: IDS.get((x, y), f'fishing-{x}-{y}')
LINE = '{ more = true, name = "Fishing Spots", cat = "fishing", hint = "The game has a spot for each kind of fish. From now on, one gets ticked when you catch something there. Past fishing can\'t be filled in: tick those yourself." }'

def data(t, once):
    rows = ''.join(f'{{ "{key(x, y)}", {x}, {y}, {z}, "{n}" }},\n' for n, x, y, z in ROWS); at = '    { id = "bookswap", name = '
    return once(t, at, '    { id = "fishing", name = "Fishing Spots", one = "Fishing spot", hint = "Where the game puts each kind of fish.", more = true, spots = {\n' + rows + '    } },\n' + at)

def also(animals, lib, once):   # which other kinds live within the spot's 100 metres
    t = animals[animals.index('id = "fish"'):]
    fish = [(m[1], [float(v) for v in m[2].split(',')]) for m in re.finditer(r'\{ "[^"]+", "([^"]+)".*?areas = \{([^}]*)\}', t)]; assert len(fish) == 35 and {n for n, _ in fish} == {r[0] for r in ROWS}
    out = ''
    for n, x, y, _ in ROWS:
        near = sorted(f for f, a in fish if f != n and any((a[i] - x) ** 2 + (a[i + 1] - y) ** 2 < (a[i + 3] + 100) ** 2 for i in range(0, len(a), 4)))
        if near: out += f'    ["{key(x, y)}"] = "{",".join(near)}",\n'
    return re.sub(r'(?s)local ALSO: \{ \[string\]: string \} = \{.*?\} -- made', lambda m: 'local ALSO: { [string]: string } = {\n' + out + '} -- made', lib, count=1)

def main_script(x, once):
    return once(x, '\t\tkeep_shades()\n\t\tbring_lists_back()\n', '''\t\tkeep_shades()
\t\tif by_id.fishing ~= nil and parts.load.done == true then
\t\t\tparts.safe("fishing", parts.fishing.tick, parts.fishing_with)
\t\tend
\t\tbring_lists_back()
''').replace('\nlocal function set_found(s: Spot, on: boolean)\n', '\nparts.fishing = require("leonidacollectibles_fishing") :: any\nlocal function set_found(s: Spot, on: boolean)\n', 1).replace('\n-- The player ----------------------------------------------------------------------\n', '''
parts.fishing_with = { spots = by_id.fishing.spots, fish = by_id.fish.spots, found = found, log = log, keys = function(s: any): { any }
	return parts.pack.each(s.names)
end, count = function(code: number): number
	return parts.mark_value({ "totalcaught", code, vise.joaat("story000") })
end, pos = function(): (number?, number?)
	if not share.has_pos then
		return nil, nil
	end
	return share.px, share.py
end, tick = function(s: any)
	set_found(s, true)
end }

-- The player ----------------------------------------------------------------------
''', 1)
