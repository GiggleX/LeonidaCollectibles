"""The higher limit for map markers (the add-on raises it) and the count of the markers under the lists."""
def main_script(x, once):
    row = '''	{ id = "limit", name = "Higher Map Marker Limit (experimental)", start = false, choices = {
		{ false, "Off", "The game takes up to 2,350 map markers. What doesn't fit is combined or left out, as set above." },
		{ true, "On", "The game takes up to 3,100 map markers, so fewer are combined or left out. The mod's add-on changes the game's limit in memory while the game starts. Experimental: tested in short sessions only, and a crash is possible. This switch is separate for each launcher." } } },
'''
    for a, b in [
        ('\t{ id = "icons", name = "Collectibles on Map", start', row + '\t{ id = "icons", name = "Collectibles on Map", start'),
        ('SETTINGS[i].id == "scale" or SETTINGS[i].id == "teleport"', 'SETTINGS[i].id == "scale" or SETTINGS[i].id == "teleport" or SETTINGS[i].id == "limit"'),
        ('	set.circles = 1\n', '	set.circles = 1\n	set.limit = nil -- the add-on keeps this one\n'),
        ('	for i, c in ipairs(s.choices) do\n		if c[1] == set[s.id] then\n', '	local now = if s.now ~= nil then s.now() else set[s.id]\n	for i, c in ipairs(s.choices) do\n		if c[1] == now then\n'),
        ('	if s.id == "split" and set.split ~= true and by', '	if s.flip ~= nil then\n		if by ~= 0 then\n			s.flip()\n		end\n		return\n	end\n	if s.id == "split" and set.split ~= true and by'),
        ('-- Markers that split up on the open map: only with', '''parts.limit = require("leonidacollectibles_limit") :: any
do
	local row: any = nil
	for _, s in ipairs(SETTINGS) do
		row = if s.id == "limit" then s else row
	end
	parts.limit.use({ events = vise.events, log = log, L = L, row = row, all = FIT.limit, tell = function(text: string)
		UI.notify(text, { title = L("Higher Map Marker Limit (experimental)"), keep = true })
	end })
end
parts.map_use = FIT.use_now -- how many markers, for the menu
-- Markers that split up on the open map: only with'''),
        ('	parts.warn_short(dt)\n', '	parts.warn_short(dt)\n	if parts.load.done == true then\n		parts.limit.tell()\n	end\n'),
    ]:
        x = once(x, a, b)
    return x
def menu(x, once):
    return once(x, '		mapped = function(id: string): any -- is this list', '		map_use = parts.map_use, mapped = function(id: string): any -- is this list')
