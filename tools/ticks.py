"""For build_mod.py, last: what is found and what is ticked by hand is a byte for each entry (lib/leonidacollectibles_ticks.luau) and not two tables with every id.
found[id] and ticked[id] stay as they are; pairs() and table.clear() do not work on them."""
import re
MAIN = [
("""
-- found: everything. ticked: what the game cannot tell us again, so it is saved (as one
-- text: VISE only takes tables of up to 1,024 entries).
local found: { [string]: boolean } = {}
local ticked: { [string]: boolean } = {}
do
	local old = vise.storage.get("found") -- before 0.2
	if type(old) == "table" then
		for id, v in pairs(old) do
			if v == true then
				ticked[id] = true
			end
		end
	end
	for id in pairs(ticked) do
		found[id] = true
	end
	local n, text = 1, vise.storage.get("ticked")
	while type(text) == "string" do -- nothing more in here: VISE counts the steps of a start, and there can be 4,000
		for id in string.gmatch(text, "[^\\n]+") do
			ticked[id], found[id] = true, true
		end
		n += 1
		text = vise.storage.get("ticked" .. n)
	end
""",
"""
-- found: everything. ticked: what the game cannot tell us again, so it is saved (as one
-- text: VISE only takes tables of up to 1,024 entries).
-- Both are a byte for each entry and not tables: no pairs() and no table.clear(), see lib/leonidacollectibles_ticks.luau.
parts.ticks = require("leonidacollectibles_ticks") :: any
parts.ticks.use(cats)
vise.wait(0)
local found: { [string]: boolean } = parts.ticks.found
local ticked: { [string]: boolean } = parts.ticks.ticked
do
	local old = vise.storage.get("found") -- before 0.2
	if type(old) == "table" then
		for id, v in pairs(old) do
			if v == true then
				parts.ticks.add(id)
			end
		end
	end
	local n, text = 1, vise.storage.get("ticked")
	while type(text) == "string" do -- nothing more in here: VISE counts the steps of a start, and there can be 4,000
		for id in string.gmatch(text, "[^\\n]+") do
			parts.ticks.add(id)
		end
		vise.wait(0)
		n += 1
		text = vise.storage.get("ticked" .. n)
	end
"""),
("""		return
	end
	local ids = {}
	for id in pairs(ticked) do
		table.insert(ids, id)
	end
	table.sort(ids)
""",
"""		return
	end
	local ids = {}
	for id in parts.ticks.each(ticked) do
		table.insert(ids, id)
	end
	table.sort(ids)
"""),
("""local CLOSEST = 60
local near_cat: any = { id = "near", name = "Closest To You", one = "Spot", spots = {}, found = 0, total = 0, mixed = true }
do
	local seen: { [string]: boolean } = {}
	for _, cat in ipairs(cats) do
		for _, s in ipairs(cat.spots) do
			if not cat.more and not seen[s.id] then
				seen[s.id] = true
				table.insert(near_cat.spots, s)
			end
		end
	end
	vise.wait(0)
	for _, cat in ipairs(cats) do
		for _, s in ipairs(cat.spots) do
			if cat.more and seen[s.id] then
				(s :: any).twin = true -- counted already, in another list
			end
			seen[s.id] = true
		end
	end
	for _, s in ipairs(near_cat.spots) do
		near_cat.total += if parts.linked.extra(s.id) then 0 else 1
	end
""",
"""local CLOSEST = 60
local near_cat: any = { id = "near", name = "Closest To You", one = "Spot", spots = {}, found = 0, total = 0, mixed = true }
do
	for _, cat in ipairs(cats) do
		local _, same, from = parts.ticks.raw(cat)
		for i, s in ipairs(cat.spots) do
			if buffer.readu16(same, (from + i) * 2) ~= from + i then
				(s :: any).twin = cat.more or nil -- counted already, in another list
			elseif not cat.more then
				table.insert(near_cat.spots, s)
			end
		end
	end
	vise.wait(0)
	for _, s in ipairs(near_cat.spots) do
		near_cat.total += if parts.linked.extra(s.id) then 0 else 1
	end
"""),
("""	local all = near_cat.found
	if (step or 1) == 1 then
		all = 0
		for _, s: any in ipairs(near_cat.spots) do
			local id = s[1]
			if found[id] and (special[id] == nil or counts(id, found)) then
				all += 1
			end
		end
		near_cat.found = all
""",
"""	local all = near_cat.found
	if (step or 1) == 1 then
		all = 0
		for _, cat in ipairs(cats) do
			if not cat.more then
				local state, same, from = parts.ticks.raw(cat)
				for i, s: any in ipairs(cat.spots) do
					local n = buffer.readu16(same, (from + i) * 2)
					if buffer.readu8(state, n) % 2 == 1 and n == from + i then
						local id = s[1]
						if special[id] == nil or counts(id, found) then
							all += 1
						end
					end
				end
			end
		end
		near_cat.found = all
"""),
("""	for at = if step == 3 then half + 1 else 1, if step == 2 then half else #cats do
		local cat = cats[at]
		local n, more = 0, cat.more
		for _, s: any in ipairs(cat.spots) do
			local id = s[1]
			if found[id] and (special[id] == nil or counts(id, found)) then
				n += 1
				if more and not rawget(s, "twin") then
					all += 1
				end
			end
		end
""",
"""	for at = if step == 3 then half + 1 else 1, if step == 2 then half else #cats do
		local cat = cats[at]
		local n, more = 0, cat.more
		local state, same, from = parts.ticks.raw(cat)
		for i, s: any in ipairs(cat.spots) do
			if buffer.readu8(state, buffer.readu16(same, (from + i) * 2)) % 2 == 1 then
				local id = s[1]
				if special[id] == nil or counts(id, found) then
					n += 1
					if more and not rawget(s, "twin") then
						all += 1
					end
				end
			end
		end
"""),
("""			ticks[id] = true
		end
	end
	table.clear(found)
	table.clear(ticked)
	table.clear(parts.unsure)
	parts.needs.forget()
	parts.ask_at, parts.gang_at = nil, nil
""",
"""			ticks[id] = true
		end
	end
	parts.ticks.clear()
	table.clear(parts.unsure)
	parts.needs.forget()
	parts.ask_at, parts.gang_at = nil, nil
"""),
("""	parts.sets.reset()
	parts.clothes.reset()
	for id in pairs(ticks) do
		ticked[id], found[id] = true, true
	end
	for _, cat in ipairs(synced) do
		cat.seen, cat.proof, cat.waiting = nil, nil, true
""",
"""	parts.sets.reset()
	parts.clothes.reset()
	for id in pairs(ticks) do
		parts.ticks.add(id)
	end
	for _, cat in ipairs(synced) do
		cat.seen, cat.proof, cat.waiting = nil, nil, true
"""),
("""	parts.saves.use({ log = log, keep_lines = parts.keep_lines, get = parts.lines_of, load = parts.load_ticks, progress = function()
			return stat("totalprogressmade", nil)
		end,
		ticks = function()
			return ticked
		end,
		unsure = function()
			return parts.unsure
		end,
""",
"""	parts.saves.use({ log = log, keep_lines = parts.keep_lines, get = parts.lines_of, load = parts.load_ticks, progress = function()
			return stat("totalprogressmade", nil)
		end,
		known = parts.ticks.known, pack = parts.ticks.pack,
		unsure = function()
			return parts.unsure
		end,
"""),
("""	local slot = "ticks_before" .. tostring(parts.saves.cur or "")
	if vise.storage.get(slot) == nil then -- how they were before the first one was taken away
		local all = {}
		for id in pairs(ticked) do
			table.insert(all, id)
		end
		table.sort(all)
""",
"""	local slot = "ticks_before" .. tostring(parts.saves.cur or "")
	if vise.storage.get(slot) == nil then -- how they were before the first one was taken away
		local all = {}
		for id in parts.ticks.each(ticked) do
			table.insert(all, id)
		end
		table.sort(all)
"""),
]
MENU = [
("\tparts.counts.use(with)\n", "\twith.raw = parts.ticks.raw\n\tparts.counts.use(with)\n"),
("""		parts.search.count()
	end
	local skip = if share.open_cat == near_cat then parts.extras.skip else nil
	for _, s in ipairs(share.open_cat.spots) do
		local got = parts.linked.got((s :: any)[1] or s.id, found)
		if (filter == 3 or got == (filter == 2)) and (skip == nil or not skip[s.cat.id]) then
			local d = distance(s)
			d = if rank ~= nil then math.min(d, 9e6) + (rank[s.id] or 0) * 1e7 else d
""",
"""		parts.search.count()
	end
	local skip = if share.open_cat == near_cat then parts.extras.skip else nil
	local special: any = parts.linked.special -- only these need a call: that saves thousands of them
	for _, s in ipairs(share.open_cat.spots) do
		local id = (s :: any)[1] or s.id
		local got = if special[id] == nil then found[id] == true else parts.linked.got(id, found)
		if (filter == 3 or got == (filter == 2)) and (skip == nil or not skip[s.cat.id]) then
			local d = distance(s)
			d = if rank ~= nil then math.min(d, 9e6) + (rank[s.id] or 0) * 1e7 else d
"""),
("""-- Report a problem: what a bug report needs, written to the log.
local function report(quiet: boolean?)
	local mine = 0
	for _ in pairs(ticked) do
		mine += 1
	end
	local waiting = 0
""",
"""-- Report a problem: what a bug report needs, written to the log.
local function report(quiet: boolean?)
	local mine = 0
	for _ in parts.ticks.each(ticked) do
		mine += 1
	end
	local waiting = 0
"""),
]
def changed(x, rows, once):
    for a, b in rows: x = once(x, a, b)
    return x
# s.id is looked up through a function for each entry, and so is found[...] now: with the id from the row there is one call as before, not two.
def quick(x): return re.sub(r'\b(found|ticked)\[(s|p|o|spot)\.id\]', r'\1[(\2 :: any)[1] or \2.id]', x)
def main_script(x, once): return quick(changed(x, MAIN, once))
def menu(x, once): return quick(changed(x, MENU, once))
