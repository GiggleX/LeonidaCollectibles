"""For build_mod.py: what the settings page of the wide menu (leonidacollectibles_options) needs from the menu. The same code as before, but it can be called for any line, and with any choice."""

def menu(x, once):   # the menu has tabs by now
    a = x.index('\t\tif line.action ~= nil and Input.pressed("accept") then\n'); b = x.index('\t\telseif Input.pressed("accept") and line.trophy ~= nil then\n', a); part = x[a:b]
    c = part.index('\t\telseif line.set ~= nil and (Input.pressed("accept")'); act, change = part[:c], part[c:]
    act = act.split('\n', 1)[1]; body = change.split('\n', 1)[1]
    i = body.index('\t\t\tif Input.pressed("accept") and parts.binds.own'); j = body.index('\t\t\tread_line(line)\n'); after = body[j:]
    less = lambda t, n: ''.join(l[n:] if l.startswith('\t' * n) else l for l in t.splitlines(True))
    new = 'function parts.line_action(line: any)\n' + less(act, 2) + 'end\n-- by: so many choices further.\nfunction parts.line_set(line: any, by: number)\n\tchange(line.set, by)\n' + less(after, 2) + 'end\n\n'
    x = x[:a] + '\t\tif line.action ~= nil and Input.pressed("accept") then\n\t\t\tparts.line_action(line)\n' + change.split('\n', 1)[0] + '\n' + '''\t\t\tif Input.pressed("accept") and parts.binds.own(line.set.id) then
\t\t\t\tparts.binds.listen_to(line.set.id)
\t\t\t\tread_line(line)
\t\t\telse
\t\t\t\tparts.line_set(line, if Input.pressed("left") then -1 else 1)
\t\t\tend
''' + x[b:]
    # An entry's distance is read many thousand times while a list is put in order: from its row, not through the function behind it.
    x = once(x, '\t\tparts.search.step()\n\t\tif parts.search.done then\n', '\t\tif not parts.search.done then\n\t\t\tparts.listed = true -- looking is work enough for a tick, the checks wait\n\t\tend\n\t\tparts.search.step()\n\t\tif parts.search.done then\n')
    x = once(x, '\t\treturn if a.dist == b.dist then a.name < b.name else a.dist < b.dist\n', '\t\tlocal p, q = (a :: any)[3] or a.dist, (b :: any)[3] or b.dist\n\t\treturn if p == q then (a[4] or a.name) < (b[4] or b.name) else p < q\n')
    how = """\tparts.sorts = parts.sort.choices(share.open_cat)
\tparts.how = if table.find(parts.sorts, set.sort) ~= nil then set.sort else parts.sorts[1]
"""
    x = once(x, how, '')
    i = x.index('\ttable.sort(list, function(a: Spot, b: Spot)\n'); j = x.index('\tend)\n', i) + 6
    x = x[:i] + how + '\tif cars or rank ~= nil or parts.how == "near" or share.open_cat == near_cat then -- the other orders are made below\n' + less(x[i:j], 0).replace('\t', '\t\t', 1).replace('\n\t\t', '\n\t\t\t').replace('\n\tend)', '\n\t\tend)') + '\tend\n' + x[j:]
    x = once(x, 'local got = parts.linked.got(s.id, found)\n', 'local got = parts.linked.got((s :: any)[1] or s.id, found)\n')
    x = once(x, 's.dist = if rank ~= nil then math.min(distance(s), 9e6) + (rank[s.id] or 0) * 1e7 else distance(s)\n', '''local d = distance(s)
\t\t\td = if rank ~= nil then math.min(d, 9e6) + (rank[s.id] or 0) * 1e7 else d
\t\t\tif (s :: any)[1] ~= nil then
\t\t\t\t(s :: any)[3] = d
\t\t\telse
\t\t\t\ts.dist = d
\t\t\tend
''')
    x = once(x, 'function screen.update(_self: any, dt: number): boolean\n', new + 'function screen.update(_self: any, dt: number): boolean\n')
    return once(x, 'binds = parts.binds, pad_name', '''binds = parts.binds, action = parts.line_action, set_to = parts.line_set, rgb = function(name: any): any
\t\t\treturn parts.colours.rgb[name]
\t\tend, pad_name''')


def main_script(x, once):   # a language is folded text by text, when it is first shown: all of it at once took more steps than VISE allows in a tick
    a = x.index('\tif t ~= nil then\n\t\tlocal done = 0\n'); b = x.index('\twords = t\n', a)
    x = x[:a] + '\tfolded = {}\n' + x[b:]
    x = once(x, 'local words: { [string]: string }? = nil\n', 'local words: { [string]: string }? = nil\nlocal folded: { [string]: string } = {} -- what was shown of it\n')
    x = once(x, '-- Only the language in use is loaded, and folded where it is.', '-- Only the language in use is loaded. L folds what is shown.')
    x = once(x, """\tlocal found = w[s]
\tif found ~= nil then
\t\treturn found
\tend
""", """\tlocal found = folded[s]
\tif found ~= nil then
\t\treturn found
\tend
\tfound = w[s]
\tif found ~= nil then
\t\tfound = fold(found)
\t\tfolded[s] = found
\t\treturn found
\tend
""")
    a = x.index('\tlocal known = {} -- those asked for before'); b = x.index('\tparts.missions.use({ found = found', a)
    x = x[:a] + '''\tlocal known: { [string]: any }, home: { [string]: any } = {}, {} -- those asked for before, and the list others with this beginning are in
\tfunction parts.spot_of(id: string): any -- an entry of any list, by its id
\t\tif known[id] ~= nil then
\t\t\treturn known[id] or nil
\t\tend
\t\tlocal start = string.match(id, "^%a+") or id
\t\tlocal first = home[start]
\t\tfor pass = if first ~= nil then 1 else 2, 2 do
\t\t\tfor _, cat in pairs(if pass == 1 then { first } else by_id :: any) do
\t\t\t\tfor _, s in ipairs(if cat.mixed or cat.fixed or pass == 2 and cat == first then {} else cat.spots) do
\t\t\t\t\tif (s[1] or s.id) == id then
\t\t\t\t\t\tknown[id], home[start] = s, cat
\t\t\t\t\t\treturn s
\t\t\t\t\tend
\t\t\t\tend
\t\t\tend
\t\tend
\t\tif parts.load.done == true then
\t\t\tknown[id] = false -- all of them were looked through: not again
\t\tend
\t\treturn nil
\tend
''' + x[b:]
    # Ticks by hand compared with the game: the places of one thing are in the same list, and never in a tick with the menu's work.
    x = once(x, 'table.insert(all, if id == s.id then s else parts.spot_of(id))', '''local one = if id == s.id then s else nil
\t\t\tfor _, o: any in ipairs(if one == nil then list.spots else {}) do
\t\t\t\tif (o[1] or o.id) == id then
\t\t\t\t\tone = o
\t\t\t\t\tbreak
\t\t\t\tend
\t\t\tend
\t\t\ttable.insert(all, one or parts.spot_of(id))''')
    x = once(x, 'and not parts.count_due then -- never in a tick with other work', 'and not parts.count_due and not screen.is_open then -- never in a tick with other work')
    old = '\t\treturn if a.dist == b.dist then a.id < b.id else a.dist < b.dist\n'; assert x.count(old) == 3
    x = x.replace(old, '\t\tlocal p, q = (a :: any)[3] or a.dist, (b :: any)[3] or b.dist\n\t\treturn if p == q then ((a :: any)[1] or a.id) < ((b :: any)[1] or b.id) else p < q\n')
    x = once(x, '''\tif s.nowhere then
\t\treturn math.huge
\tend
\tlocal a = s.areas
''', '''\tif rawget(s :: any, "nowhere") then -- these two are in the entry itself: no call of the function behind it
\t\treturn math.huge
\tend
\tlocal a: any = rawget(s :: any, "areas")
''')
    x = once(x, '\tif not exact then\n\t\tx, y = place(s)\n', '\tif not exact and vague(s) then\n\t\tx, y = place(s)\n')
    x = once(x, 'parts.read_settings(vise.storage.get("settings"))\n', '''if vise.storage.get("saves") == nil and vise.storage.get("ticked") == nil then -- nothing kept yet. Copied by hand over a version whose files were called completionist: that one's ticks (completionist.luau)
\tlocal was: { [string]: any } = {}
\tlocal hear = vise.events.on("leonidacollectibles_old_one", function(p: any)
\t\tlocal into, at = was, p.key
\t\tif p.sub ~= nil then
\t\t\twas[p.key] = was[p.key] or {}
\t\t\tinto, at = was[p.key], p.sub
\t\tend
\t\tinto[at] = if p.more then into[at] .. p.value else p.value -- long texts come in pieces
\tend)
\tvise.events.emit("leonidacollectibles_old")
\tvise.events.off(hear)
\tfor key, value in pairs(was) do
\t\tvise.storage.set(key, value)
\tend
end
parts.read_settings(vise.storage.get("settings"))
''')
    x = once(x, 'pcall(require, "leonidacollectibles_keys")\n', '''pcall(require, "leonidacollectibles_keys")
if not parts.keys_there then -- copied by hand: the keybind file of before
\tlocal there, file = pcall(require, "completionist_keys")
\tif there then
\t\tparts.keys_there, parts.keys_file = there, file
\tend
end
''')
    x = once(x, '''\tfor _, page in ipairs(PAGES) do
\t\tfor _, l in ipairs(page.lines) do
\t\t\tread_line(l)
\t\tend
\tend
\tparts.pages_rest = true
''', '''\tfor _, page in ipairs(PAGES) do
\t\tif page.binds == nil or parts.pages.read ~= true then -- the settings: in the tick after, except the first time
\t\t\tfor _, l in ipairs(page.lines) do
\t\t\t\tread_line(l)
\t\t\tend
\t\tend
\tend
\tparts.pages.read, parts.pages_rest = true, true
''')
    x = once(x, '''\t\tparts.pages_rest = false
\t\tparts.trophies.read()
''', '''\t\tparts.pages_rest = false
\t\tfor _, page in ipairs(PAGES) do
\t\t\tfor _, l in ipairs(if page.binds then page.lines else {}) do
\t\t\t\tread_line(l)
\t\t\tend
\t\tend
\t\tparts.trophies.read()
''')
    x = once(x, '''\t\t\tparts.pages.show_story(set.story == true, set.missables ~= false)
\t\tend)
\tend
''', '''\t\t\tparts.pages.show_story(set.story == true, set.missables ~= false)
\t\tend)
\t\tparts.pages_due = true -- making them anew was enough for this tick
\t\treturn
\tend
''')
    x = once(x, '\t\tread_pages()\n\t\tif parts.pages_new then\n', '\t\tread_pages()\n\t\tif parts.pages_new and not parts.pages_due then\n')
    x = once(x, '\tparts.pages_changed(parts.pages.reset) -- saves them too\n', '\tparts.pages_changed(parts.pages.reset) -- saves them too\n\tparts.listed = true -- enough for this tick\n')
    x = once(x, 'local by = parts.binds.taken(l.set.id)', 'local by = parts.binds.by[l.set.id]')
    old = 'or w[(if short then s[2] else s[5]) or ""] or'; assert old in x
    x = x.replace(old, 'or (w[(if short then s[2] else s[5]) or ""] ~= nil and L((if short then s[2] else s[5]) or "")) or')
    # A new player: every list of the Collectibles page is on the map, the minimap shows what is within 300 m, and one message says where to find help.
    x = once(x, '{ id = "reach", name = "Nearby on Minimap", start = 100,', '{ id = "reach", name = "Nearby on Minimap", start = 300,')
    x = once(x, '\tset.circles = 1\n', '\tif type(saved) == "table" and saved.reach == nil then -- not new: as it was\n\t\tset.reach = 100\n\tend\n\tif type(saved) == "table" and saved.quiet ~= 1 and set.say then -- once: they were on for everyone before 1.3.0, and that was saved as if it had been picked\n\t\tset.say = false\n\t\tlog("nearby messages: off now, as for new players")\n\tend\n\tset.quiet = 1\n\tset.circles = 1\n')
    x = once(x, 'parts.read_settings(vise.storage.get("settings"))\n', """parts.new_player = true
for _, key in ipairs({ "settings", "saves", "ticked", "found", "on_map", "last" }) do
\tparts.new_player = parts.new_player and vise.storage.get(key) == nil
end
parts.read_settings(vise.storage.get("settings"))
""")
    x = once(x, 'if type(saved) == "string" then saved else "flamingo:1\\nstyle:1\\ncard:1", "[^\\n]+")', """if type(saved) == "string" then saved
\t\telseif parts.new_player then "card:1\\nart:1\\nbook:1\\nwaink:1\\nflamingo:1\\nstyle:1\\nwatch:1\\ntag:1\\nbookswap:1\\nplaylist:1\\nmural:1"
\t\telse "flamingo:1\\nstyle:1\\ncard:1", "[^\\n]+")""")
    x = once(x, '\ttable.insert(parts.last_time, "shoes:1")\n\tparts.keep_settings()\nend\n', """\ttable.insert(parts.last_time, "shoes:1")
\tparts.keep_settings()
end
if parts.new_player then
\tparts.keep("on_map", table.concat(parts.last_time, "\\n")) -- so that it is the same the next time
\tparts.keep("hello", 1)
\tlog("a new player: the lists of Collectibles go on the map")
end
""")
    x = once(x, '{ id = "say", name = "Nearby Messages", start = true,', '{ id = "say", name = "Nearby Messages", start = false,')
    x = once(x, '\t\tPINS.tick()\n', '\t\tif parts.keep_on then\n\t\t\tkeep_shades()\n\t\tend\n\t\tPINS.tick()\n\t\tif PINS.crowded then -- the found ones share an icon now\n\t\t\tPINS.crowded, parts.redraw, parts.redraw_hint = false, 0.3, true\n\t\tend\n')
    x = once(x, 'parts.with = { needs = parts.needs.of,', 'parts.with = { room = function(): boolean\n\treturn gcinfo() < 11000 or not parts.no_memory(14600) -- VISE counts about 2,300 more than gcinfo, but asking VISE costs memory itself\nend, needs = parts.needs.of,')
    x = once(x, '''	return PINS.add(cat.id, if on then name .. " (" .. L("Found") .. ")" else name, on, x, y, z, r, { spot = spot, cat = cat, name = name, x = x, y = y })
''', '''	local about: any = setmetatable({ spot = spot, x = x, y = y, words = "" }, parts.of_spot) -- small: there can be 2,000 of them
	if spot == nil or spot.cat ~= cat then
		about.cat = cat
	end
	if spot == nil or spot.name ~= name then
		about.name = name
	end
	return PINS.add(cat.id, if on then name .. " (" .. L("Found") .. ")" else name, on, x, y, z, r, about)
''')
    x = once(x, "-- One pin: the icon of its list, with the name of what is there.\n", '''parts.of_spot = { __index = function(about: any, key: string): any
	local s = if key == "name" or key == "cat" then rawget(about, "spot") else nil
	return if s ~= nil then s[key] else nil
end }
-- One pin: the icon of its list, with the name of what is there.
''')
    x = once(x, 'local MOST_AREAS = 900', """-- Markers that find no room on the map: a message says which lists they are of, once they are all known.
parts.short = {} :: { string }
function parts.is_short(name: string, why: string)
	if table.find(parts.short, name) == nil then
		table.insert(parts.short, name)
		log("short of room: " .. name .. ": " .. why)
	end
	parts.was_short, parts.warn_in, parts.full_at = true, 3, vise.perf.now_ms()
end
function parts.warn_short(dt: number)
	if parts.warn_in == nil or #parts.jobs > 0 or parts.load.done ~= true or parts.drawing() then
		return
	end
	parts.warn_in -= dt
	if parts.warn_in > 0 then
		return
	end
	local names = parts.short
	parts.short, parts.warn_in = {}, nil
	local now = vise.perf.now_ms()
	if parts.warned ~= nil and now - parts.warned < 600000 then -- again after 10 minutes, or when a list is switched (remember)
		return
	end
	parts.warned = now
	local text = L(names[1])
	for i = 2, math.min(3, #names) do
		text ..= ", " .. L(names[i])
	end
	if #names > 3 then
		text ..= " " .. F("and %d more", #names - 3)
	end
	UI.notify(F("The map is full. Not all markers are shown for: %s. Turn off lists you don't need in the menu (%s), then turn the missing ones on again.", text, parts.open_button()), { title = L("Some markers are missing") })
	log("told: markers are missing for " .. #names .. " lists")
end
-- A script that takes more than 16 MB is stopped by VISE, and could not say anything any more. With the map open there are no ticks
-- and nothing is cleaned up (hover cards stop at 14.6 MB then), so no more markers from here on. What it keeps only shows once VISE has cleaned up, which it does from 14 MB on.
local MOST_KB = 14000
function parts.no_memory(most: number?): boolean
	local ok, all = pcall(vise.perf.stats)
	for _, s in ipairs(if ok and type(all) == "table" and type(all.scripts) == "table" then all.scripts else {}) do
		if string.gsub(s.name, "%.luau$", "") == "leonidacollectibles" then
			return s.memory_kb > (most or MOST_KB)
		end
	end
	return false
end

local MOST_AREAS = 2000""")
    x = once(x, """				if i > n or not paint_spot(s, i) then
""", """				if i <= n and i % PER_TICK == 1 and #leaving > 0 and parts.no_memory() then
					return -- the old ones go first
				elseif i <= n and i % PER_TICK == 1 and parts.no_memory() then
					parts.tight = (parts.tight or 0) + 1
					if parts.tight < 30 then
						parts.waste = string.rep(" ", 80000 + parts.tight) -- on to the 14 MB
						return
					end
					i = n + 1
				elseif i % PER_TICK == 1 then
					parts.tight, parts.waste = nil, nil
				end
				if i > n or not paint_spot(s, i) then
""")
    x = once(x, """					if #s.ids < n and not s.told then
						s.told = true
						UI.notify(F("The game's map only took %d of %d.", #s.ids, n), { title = L(s.name) })
					end
""", """					if #s.ids < n then
						parts.is_short(s.name, string.format("%d of %d, %s", #s.ids, n, if parts.tight ~= nil then "no memory" else "the game takes no more"))
					end
					parts.tight, parts.waste = nil, nil
""")
    x = once(x, """			log(key .. ": no room on the map")
""", """			log(key .. ": no room on the map")
			parts.is_short(name, "more than " .. MOST_AREAS)
""")
    x = once(x, """		n -= #shades[1].at / 4
		unshade(shades[1].key)
""", """		n -= #shades[1].at / 4
		parts.is_short(shades[1].name, "more than " .. MOST_AREAS)
		unshade(shades[1].key)
""")
    x = once(x, """local function remember(off: string?) -- off: the list that was just switched
""", """local function remember(off: string?) -- off: the list that was just switched
	parts.warned, parts.full_at = nil, nil
""")
    x = once(x, '\t\telseif s.next == nil then\n\t\t\tpaint(s)\n', '\t\telseif s.next == nil and (parts.full_at == nil or vise.perf.now_ms() - parts.full_at > 60000) then -- no room: not again and again\n\t\t\tpaint(s)\n')
    x = once(x, "local function keep_shades()\n", "local function keep_shades()\n	local room = 48 -- new icons in one go: another save can change hundreds, and VISE stops a script that does too much in a tick\n	parts.keep_on = nil\n")
    x = once(x, "				local old = s.ids[i]\n				if paint_spot(s, i) then\n", "				local old = s.ids[i]\n				room -= 1\n				if room < 0 or not PINS.ready(s.cat.id, found[p.id] == true) then\n					parts.keep_on = true -- the others in the next tick\n				elseif paint_spot(s, i) then\n")
    x = once(x, '-- Every tick: the next few circles of whole lists.\n', """function parts.drawing(): boolean
	for _, s in ipairs(shades) do
		if s.next ~= nil then
			return true
		end
	end
	return false
end

-- Every tick: the next few circles of whole lists.
""")
    x = once(x, "	if lost > 0 or late then\n", "	if lost > 0 and not parts.was_short or late then\n")
    x = once(x, "	parts.notice.tick(dt)\n", "	parts.notice.tick(dt)\n	parts.warn_short(dt)\n")
    x = once(x, '\tUI.notify(text, { title = "Leonida Collectibles" })\n\tif parts.moved ~= nil then\n', """\tUI.notify(text, { title = "Leonida Collectibles" })
\tif vise.storage.get("hello") ~= nil then -- once, on the first start
\t\tUI.notify(F("Press %s to open the menu. Guide and bug reports: GitHub, GiggleX/LeonidaCollectibles. Feedback is welcome!", parts.open_button()), { title = L("Welcome") })
\t\tvise.storage.remove("hello")
\t\tlog("first start: said hello")
\tend
\tif parts.moved ~= nil then
""")
    return once(x, 'return w[head] .. rest', 'return L(head) .. rest')


def pins(x, once):   # VISE has room for 64 pictures on the map and as many styles, for all scripts together. A list can need two: to find and found
    x = once(x, "    remove_style = GameUI.map.remove_style,\n", "    remove_style = GameUI.map.remove_style,\n    remove_sprite = GameUI.map.remove_sprite,\n")
    x = once(x, "local fresh = false -- an icon was made in this tick\n", '''local fresh = false -- an icon was made in this tick
-- VISE has room for 64 pictures and 64 styles on the map. When they run out, every list keeps the icon of what is still to find, and what is
-- found shares one grey check mark from then on. crowded: the pins have to be drawn again for it.
local shared = false
pins.crowded = false

local function name_of(list: string, found: boolean): string
    return "leonidacollectibles_" .. (if not found then list elseif shared then "found" else list .. "_found")
end

-- True: there is room again.
local function share_found(why: any): boolean
    if shared or not string.find(tostring(why), "out_of_memory", 1, true) then
        return false
    end
    shared, pins.crowded = true, true
    local n = 0
    for name in pairs(table.clone(sprites)) do
        if string.sub(name, -6) == "_found" then
            pcall(pins.api.remove_style, name)
            pcall(pins.api.remove_sprite, name)
            styles[name], sprites[name], looks[name], up[name] = nil, nil, nil, nil
            n += 1
        end
    end
    table.clear(refused)
    vise.log("leonidacollectibles: no room for more map icons: what is found shares one from now on, " .. n .. " taken away")
    return true
end
''')
    a = x.index("-- False: this pin has to wait for the next tick.\n"); b = x.index("-- Our own row on the map, with a group", a)
    x = x[:a] + x[b:]
    x = once(x, '''    local name = "leonidacollectibles_" .. list .. (if found then "_found" else "")
    if styles[name] ~= nil or refused[name] or ICONS[list] == nil then
        return styles[name]
''', '''    local name = name_of(list, found)
    if styles[name] ~= nil or refused[name] or ICONS[list] == nil then
        return styles[name]
''')
    x = once(x, "rgba = pins.picture(ICONS[list], found, colours[list])", "rgba = pins.picture(if found and shared then ICONS.found else ICONS[list], found, colours[list])")
    x = once(x, '''    if not ok or type(sprite) ~= "number" then
''', '''    if (not ok or type(sprite) ~= "number") and share_found(why or sprite) then
        return nil
    elseif not ok or type(sprite) ~= "number" then
''')
    x = once(x, "    local group = group_of(list)\n", "    local group = group_of(if found and shared then nil else list)\n")
    x = once(x, "local function group_of(list: string): number?\n", "local function group_of(list: string?): number? -- nil: the row itself\n")
    x = once(x, "    if groups[list] == nil then\n", "    if list == nil then\n        return row\n    end\n    if groups[list] == nil then\n")
    x = once(x, '''    if not ok2 or type(style) ~= "number" then
        pins.trouble = "styles"
''', '''    if (not ok2 or type(style) ~= "number") and share_found(why2 or style) then
        return nil
    end
    if not ok2 or type(style) ~= "number" then
        pins.trouble = "styles"
''')
    x = once(x, "-- A new list goes on the map: what the game refused before may work now.\n", '''-- Makes the icon of a pin. False: the pin has to wait for the next tick.
function pins.ready(list: string, found: boolean): boolean
    local name = name_of(list, found)
    if styles[name] ~= nil or refused[name] or ICONS[list] == nil or pins.api.direct() then
        return true
    elseif fresh or pins.full() then
        return false
    end
    local was = shared
    style_of(list, found)
    return was == shared
end

-- A new list goes on the map: what the game refused before may work now.
''')
    x = once(x, "    return style_of(list, true) ~= nil\n", "    return styles[name_of(list, true)] ~= nil or ICONS[list] ~= nil and pins.trouble == nil and not pins.api.direct() -- made when the first one is found\n")
    return once(x, 'local kind = "leonidacollectibles_" .. list .. (if found then "_found" else "")', "local kind = name_of(list, found)")


def sort(x, once):
    return once(x, '''        elseif a.dist ~= b.dist then
            return a.dist < b.dist
        end
        return a.id < b.id
''', '''        end
        p, q = a[3] or a.dist, b[3] or b.dist
        if p ~= q then
            return p < q
        end
        return (a[1] or a.id) < (b[1] or b.id)
''')


def search_file(x, once):
    return once(x, 'local A_TICK = 350 ', 'local A_TICK = 150 ')
