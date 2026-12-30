"""For build_mod.py, last: lists with more places than the game takes markers (leonidacollectibles_fit and _crowd) instead of a fixed 2,000."""
def main_script(x, once):
    for a, b in [
        ('local MOST_AREAS = 2000 -- on the map at once; the oldest go first\n', 'local FIT: any = require("leonidacollectibles_fit") -- when there are more places than the game takes markers\n'),
        ('\tfor _, id in ipairs(s.ids) do\n\t\tif s.all ~= nil then\n', '\tfor _, id in ipairs(s.ids) do\n\t\tif id == 0 then\n\t\t\tcontinue -- shares the marker of another\n\t\tend\n\t\tif s.all ~= nil then\n'),
        ('local function pin(cat: any, name: string, on: boolean, x: number, y: number, z: number, r: number, spot: any): number?\n', 'local function pin(cat: any, name: string, on: boolean, x: number, y: number, z: number, r: number, spot: any, n: number?): number? -- n: how many places it stands for\n'),
        ('\tname = SPEAK.on_map(name, parts.english[spot])\n', '\tif n == 0 then -- one that the add-on moves: its name comes when the cursor is on it\n\t\treturn PINS.add(cat.id, " ", on, x, y, z, r, about)\n\tend\n\tname = parts.map_name(name, spot, n)\n'),
        ('\treturn PINS.add(cat.id, if on then name .. " (" .. SPEAK.map("Found") .. ")" else name, on, x, y, z, r, about)\n', '''	local id = PINS.add(cat.id, if on then name .. " (" .. SPEAK.map("Found") .. ")" else name, on, x, y, z, r, about)
	if id ~= nil and n ~= nil and n > 1 then
		PINS.only_big(id)
	end
	return id
'''),
        ('-- One pin: the icon of its list, with the name of what is there.\n', '''function parts.map_name(name: string, spot: any, n: number?): string
	local latin = SPEAK.latin()
	name = SPEAK.on_map(name, parts.english[spot])
	if n ~= nil and n > 1 then
		name ..= " " .. if latin then fold(F("and %d more", n - 1)) else string.format("and %d more", n - 1)
	end
	return name
end
-- One pin: the icon of its list, with the name of what is there.
'''),
        ('\t{ id = "icons", name = "Collectibles on Map", start', '''\t{ id = "crowd", name = "Too Many Markers", start = "near", hint = "What happens when your lists have more places than the game can hold markers.", choices = {
		{ "near", "Combine close ones", "Places of the same list that are at most 100 m apart share a marker, and its card lists them. Within 2 km of you, and on the minimap, every marker stays a single one. What still doesn't fit is left out, the farthest first, and a message tells you." },
		{ "single", "Single ones and a warning", "Every marker is one place. The farthest are left out and a message tells you." } } },
	{ id = "split", name = "Split Markers (experimental)", start = false, choices = { { false, "Off", "The markers on the open map stay as they are." },
		{ true, "On", "While the big map is open, your markers move to the places in view: zoom in and combined ones split up, zoom out and they join again. Experimental: this has not been tested over longer periods. A crash is unlikely, but possible. It needs the mod's add-on, and Circle Size and Hint Area without circles." } } },
\t{ id = "icons", name = "Collectibles on Map", start'''),
        ('\tif s.all ~= nil then\n\t\ts.next = 1 -- paint_more does it\n\t\treturn\n', '\tif s.all ~= nil then\n\t\tif FIT.on() then\n\t\t\tFIT.dirty()\n\t\telse\n\t\t\ts.next = 1 -- paint_more does it\n\t\tend\n\t\treturn\n'),
        ('local function paint_spot(s: Shade, i: number): boolean\n', 'local function paint_spot(s: Shade, i: number, n: number?): boolean\n'),
        ('''	local p = (s.spots :: any)[i] :: Spot
	local x, y = place(p)
	local z = p.z
	if p.areas ~= nil then -- the same animal has a pin for each of its places
		x, y, z = s.at[i * 4 - 3], s.at[i * 4 - 2], s.at[i * 4 - 1]
	end
''', '''	local p = (s.spots :: any)[i] :: Spot
	local x, y = parts.spot_at(s, i)
'''),
        ('-- One spot of a whole list, grey when it is found.', '''function parts.spot_at(s: any, i: number): (number, number, number, number) -- where its marker goes, and how far its circle reaches
	local p = s.spots[i]
	local x, y = place(p)
	if p.areas ~= nil then -- the same animal has a pin for each of its places
		x, y = s.at[i * 4 - 3], s.at[i * 4 - 2]
	end
	return x, y, p.z, if vague(p) then set.hint else set.size
end
-- One spot of a whole list, grey when it is found.'''),
        ('if vague(p) then set.hint else set.size, p)\n\tif id == nil then\n\t\treturn false', 'if vague(p) then set.hint else set.size, p, n)\n\tif id == nil then\n\t\treturn false'),
        ('function parts.drawing(): boolean\n', 'function parts.drawing(): boolean\n\tif FIT.busy() then\n\t\treturn true\n\tend\n'),
        ('local function paint_more()\n', '''FIT.use({ shades = shades, leaving = leaving, found = found, pins = PINS, log = log, make = paint_spot, wipe = wipe, no_memory = parts.no_memory,
	used = function(): number?
		return parts.hover.used()
	end,
	minis = function(): number
		local n = 0
		for _ in pairs(share.minis or {}) do
			n += 1
		end
		return n
	end,
	player = function(): (number, number)
		return share.px, share.py
	end,
	waste = function(n: number?)
		parts.waste = if n ~= nil then string.rep(" ", 80000 + n) else nil -- on to the 14 MB
	end,
	tell = function()
		UI.notify(L("Too many places for the map. Neighbouring ones more than 2 km from you share an icon."), { title = L("The map is full") })
	end,
	short = function(which: { [string]: boolean })
		for _, s in ipairs(shades) do
			if s.all ~= nil and which[s.key] then
				parts.is_short(s.name, "no room, the farthest are left out")
			end
		end
	end,
	combine = function(): boolean
		return set.crowd ~= "single"
	end,
	off = function(spot: any) -- on the minimap
		local m = (share.minis or {})[spot.id]
		if m ~= nil then
			PINS.remove(m.id)
			share.minis[spot.id] = nil
		end
	end,
	move = function(s: any, i: number, id: number): boolean
		local x, y, z = parts.spot_at(s, i)
		local p = s.spots[i]
		return PINS.move(id, p, x, y, z)
	end })
-- Markers that split up on the open map: only with the add-on, and only where the marker under the cursor can be read.
parts.split = require("leonidacollectibles_split") :: any
parts.split.use({ log = log, events = vise.events, found = found, pins = PINS, where = parts.spot_at, say = PINS.say, wanted = function(): boolean
	return set.split == true and parts.mouse.pins == true and parts.hover.sees == true and not PS5
end, read = function(at: number, size: number): buffer?
	return vise.memory.read(at, size)
end, goal = function(): (number?, number?)
	local d = GameUI.map.destination.get()
	if d == nil then
		return nil, nil
	end
	return d.x, d.y
end, told = function()
	UI.notify(L("Splitting markers stopped and stays off until you restart the game. The markers work as without it."), { title = L("Split Markers (experimental)"), keep = true })
end, words = function(of: any, n: number): string
	local spot = of.spot
	return parts.map_name(of.name, spot, n) .. if spot ~= nil and found[spot.id] then " (" .. SPEAK.map("Found") .. ")" else ""
end })
function parts.pin_at(id: number): any
	local of = if parts.split.on() then parts.split.at(id) else false
	if of == false then
		return PINS.live.at(id)
	end
	return of
end
local function paint_more(dt: number)
'''),
        ('\tfor _, s in ipairs(shades) do\n\t\tif s.next ~= nil then\n\t\t\tlocal n = #(s.spots :: any)\n', '\tif FIT.tick(dt, #parts.jobs > 0) then\n\t\treturn\n\tend\n\tfor _, s in ipairs(shades) do\n\t\tif s.next ~= nil then\n\t\t\tlocal n = #(s.spots :: any)\n'),
        ('''					i = n + 1
				elseif i % PER_TICK == 1 then
''', '''					parts.tight, parts.waste = nil, nil
					FIT.full("no memory for more")
					return
				elseif i % PER_TICK == 1 then
'''),
        ('''				if i > n or not paint_spot(s, i) then
''', '''				if i <= n and not paint_spot(s, i) then
					FIT.full("the game takes no more")
					return
				elseif i > n then
'''),
        ('''					if #s.ids < n then
						parts.is_short(s.name, string.format("%d of %d, %s", #s.ids, n, if parts.tight ~= nil then "no memory" else "the game takes no more"))
					end
''', ''),
        ('''	while n > MOST_AREAS and #shades > 0 do
		if i == 1 then -- all the others are newer
			log(key .. ": no room on the map")
			parts.is_short(name, "more than " .. MOST_AREAS)
			return nil
		end
		n -= #shades[1].at / 4
		parts.is_short(shades[1].name, "more than " .. MOST_AREAS)
		unshade(shades[1].key)
		i = if i ~= nil then i - 1 else nil
	end
''', '''	FIT.more(#at / 4, all == true)
'''),
        ('''		local redo = false
		for i, p in ipairs(s.spots or {}) do
''', '''		local redo = false
		local shared = FIT.on() and s.all ~= nil
		if shared then
			redo = FIT.keep(s)
		end
		for i, p in ipairs(if shared then {} else s.spots or {}) do
'''),
        ('''		elseif s.ids[1] ~= nil then
			local ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", s.ids[1])
			if ok and x == 0''', '''		elseif shared then
			FIT.lost(s)
		elseif s.ids[1] ~= nil then
			local ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", s.ids[1])
			if ok and x == 0'''),
        ('''		icons += #s.ids
		local ok, x, y = true, 0, 0
		if s.ids[1] ~= nil then
			ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", s.ids[1])
		end
		if #s.at > 0 and (s.ids[1] == nil or not''', '''		local first, n = FIT.first(s)
		icons += n
		local ok, x, y = true, 0, 0
		if first ~= nil then
			ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", first)
		end
		if #s.at > 0 and (first == nil and not FIT.on() or not'''),
        ('or x == 0 and y == 0) then\n\t\t\tlost += 1', 'or first ~= nil and x == 0 and y == 0) then\n\t\t\tlost += 1'),
        ('\t\tif s.view == 1 and s.next == nil and s.all ~= nil and s.spots ~= nil and', '\t\tif FIT.on() and s.all ~= nil then\n\t\t\tcontinue -- done above\n\t\telseif s.view == 1 and s.next == nil and s.all ~= nil and s.spots ~= nil and'),
        ('''	local gone: { any }, seen: { [string]: boolean } = {}, {}
	for _, s in ipairs(shades) do
		if s.view == 1 and s.next == nil then
			for _, spot in ipairs(s.spots or {}) do
				if found[spot.id] and not seen[spot.id] then
					seen[spot.id] = true
					table.insert(gone, spot)
				end
			end
		end
	end
	parts.clear_more = #gone > 3 -- a few at a time, the closest first
''', '''	local gone: { any }, seen: { [string]: boolean } = {}, {}
	if more then
		parts.clear_row, parts.clear_at = 1, 1
	end
	local row, at, left = parts.clear_row or 1, parts.clear_at or 1, 400 -- places in a tick: with every list on, all of them are too many
	while shades[row] ~= nil and left > 0 do
		local s = shades[row]
		local spots: { Spot } = if s.view == 1 and s.next == nil and not (FIT.on() and s.all ~= nil) then s.spots or {} else {} -- FIT looks through its own
		for i = at, math.min(#spots, at + left - 1) do
			local spot = spots[i]
			if found[spot.id] and not seen[spot.id] then
				seen[spot.id] = true
				table.insert(gone, spot)
			end
		end
		left -= #spots - at + 6
		if left > 0 then
			row, at = row + 1, 1
		else
			at = math.max(at, #spots + left + 1)
		end
	end
	parts.clear_more = #gone > 3 or shades[row] ~= nil -- a few at a time, the closest first
	if #gone <= 3 then
		parts.clear_row, parts.clear_at = row, at
	end
'''),
        ('function parts.take_off(spot: Spot)\n', 'function parts.take_off(spot: Spot)\n	if FIT.on() then\n		FIT.gone(spot)\n	end\n'),
        ('	parts.pages_due = parts.pages_due or s.id == "complete"', '''	if s.id == "split" and set.split ~= true and by ~= 0 and (parts.mouse.pins ~= true or parts.hover.sees ~= true) then
		UI.notify(L("Splitting markers needs the newest version of the mod's add-on. It is missing or blocked, or the game has another version."), { title = L("Split Markers (experimental)"), keep = true })
		return
	end
	parts.pages_due = parts.pages_due or s.id == "complete"'''),
        ('	pcall(parts.mouse.stop)\n', '	pcall(parts.mouse.stop)\n	pcall(parts.split.off)\n'),
        ('''			parts.in_place = true
			shade_list(s.cat, s.view or 1)
			parts.in_place = false
		elseif''', '''			(s :: any).from = nil -- once
			table.insert(parts.jobs, function() -- a tick for each: choosing its places takes long
				if shade_index(s.key) ~= nil then
					parts.in_place = true
					shade_list(s.cat, s.view or 1)
					parts.in_place = false
				end
			end)
		elseif'''),
        ('= {} -- by spot\n', '= {} -- by spot\nshare.minis = mini\n'),
        ('\t\tpaint_more()\n', '\t\tpaint_more(dt)\n'),
        ('pins = PINS.live, where = where,', 'pins = PINS.live, at = parts.pin_at, split = parts.split, shared = FIT.shared, also = parts.fishing.also, where = where,'),
    ]:
        x = once(x, a, b)
    # What is due every half second takes four ticks now, and the closest ones are read right from the lists.
    head, tail = "	if check < 0.5 then\n		return\n	end\n	check = 0\n	read_player()\n", "	parts.clear_found()\n	go_on()\n	parts.story_due = true\n	share.near_line = nil\n	mini_tick()\n	near_say(screen.is_open)\n	shade_check += 1\n"
    assert x.count(head) == 1 and x.count(tail) == 1
    a, b = x.index(head), x.index(tail)
    assert a < b
    first = "".join("		" + l if l.strip() else l for l in ("	read_player()\n" + x[a + len(head):b]).splitlines(True))
    x = x[:a] + """	-- What is due every half second takes four ticks: with every list on the map, one is too short for all of it.
	if parts.stage == 2 then
		parts.stage = 3
		parts.clear_found()
		go_on()
		return
	elseif parts.stage == 3 then
		parts.stage = 4
		parts.story_due = true
		share.near_line = nil
		mini_tick()
		near_say(screen.is_open)
		return
	elseif parts.stage ~= 4 then
		if check >= 0.5 then
			check = 0
			parts.stage = 2
""" + first + """		end
		return
	end
	parts.stage = nil
	shade_check += 1
""" + x[b + len(tail):]
    x = once(x, """		for _, s in ipairs(from) do
			local dx, dy = s.x - share.px, s.y - share.py
			local d = dx * dx + dy * dy
			local n = #best
			if d <= reach and""", """		local one = if from[1] ~= nil and from[1].cat.spots == from then (from[1].cat :: any).at else nil
		for _, s in ipairs(from) do
			local at, row = one or (s.cat :: any).at, (s :: any)[2] -- not through the entry: with 4,000 of them that takes too long
			local dx, dy = buffer.readf32(at, row) - share.px, buffer.readf32(at, row + 4) - share.py
			local d = dx * dx + dy * dy
			if d > reach then
				continue
			end
			local n = #best
			if""")
    return x

def pins(x, once):
    for a, b in [
        ('''        id = area(style)
    elseif style''', '''        id = area(style)
    elseif style'''),
        ('''    local style = style_of(list, found)
    local id = nil
    local kind = name_of(list, found)
''', '''    if pins.top ~= nil and pins.live.n >= pins.top then
        return nil -- the game said no before: every no uses up a place in its store until it restarts
    end
    local style = style_of(list, found)
    local id = nil
    local kind = name_of(list, found)
'''),
        ('''    if id == nil then
        id = area(AREA_STYLE)
    end
    if id == nil then
        return nil
    end
''', '''    local many = pins.live.n >= 1000
    if id == nil and not (many and style ~= nil and up[kind] ~= false) then
        id = area(AREA_STYLE)
    end
    if id == nil and many then
        pins.refused, pins.top = true, pins.live.n - 50
        vise.log("leonidacollectibles: the game takes no more markers, at " .. pins.live.n .. " of ours")
    end
    if id == nil then
        return nil
    end
    pins.changed += 1
'''),
        ('function pins.remove(id: number)\n', '''-- Those the game has not taken away yet.
function pins.staying(): number
    local n = 0
    for _ in pairs(staying) do
        n += 1
    end
    return n
end

function pins.remove(id: number)
    pins.changed += 1
'''),
        ('pins.crowded = false\n', 'pins.crowded = false\npins.refused, pins.top, pins.changed = false, nil :: number?, 0\n'),
    ]:
        x = once(x, a, b)
    # For splitting on the open map: a marker takes another place, all of these have one name (blank, but for the one under the cursor),
    # and markers that stand for several places never show on the minimap.
    x = once(x, "-- Loading a save takes all pins away.\n", """-- This one never shows on the minimap: it stands for several places. (The game's own way, as VISE's game_ui names it.)
function pins.only_big(id: number)
    local ok, done = pcall(vise.native.call, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, 0xB170E8AF)
    if not ok or done ~= true then
        say_once("a combined marker may show on the minimap", done)
    end
end
function pins.style(list: string, found: boolean): number? -- as the game knows it. Nil: it has no icon of its own
    return styles[name_of(list, found)]
end
-- To another place. False: the marker is gone.
function pins.move(id: number, about: any, x: number, y: number, z: number): boolean
    local ok, done = pcall(vise.native.call, "MAP::SET_BLIP_COORDS", "i32,v3->b", id, x, y, z)
    if not ok or done ~= true then
        return false
    end
    pins.live.put(id, about, x, y)
    pins.live.word(id, " ")
    return true
end
local says = " "
function pins.saying(): string
    return says
end
function pins.say(text: string) -- the one name
    if text ~= says and words[" "] ~= nil then
        local ok, got = pcall(pins.api.text_set, words[" "], text)
        if ok and got == true then
            says = text
        end
    end
end

-- Loading a save takes all pins away.
""")
    # A plain point where no circle is wanted: it looks and behaves the same (tried in the game), and can be moved like any other.
    x = once(x, """    local function area(style: number): number?
""", """    local function point(style: number): number?
        local ok, id = pcall(vise.native.call, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style, x, y, z)
        return if ok and type(id) == "number" and id ~= 0 then id else nil
    end
    local function area(style: number): number?
""")
    x = once(x, "        id = area(style)\n", "        id = if found or r <= 1 then point(style) else area(style)\n")
    return x
