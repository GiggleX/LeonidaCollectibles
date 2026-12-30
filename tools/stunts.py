"""For build_mod.py, after menu_map: a line that stands for several lists (cat.kinds: the stunts) can go on the map: all of them, each with its own icon.
Before, only a kind that was picked inside the list could, and nothing in the menu said so."""
def menu(x, once):
    x = once(x, '\treturn not cat.mixed and placed(cat)\nend\n', '''	return (not cat.mixed or cat.kinds ~= nil) and placed(cat)
end
-- The lists a line stands for: one, or the kinds of stunts.
function parts.kinds_of(cat: any): { any }
	return cat.kinds or { cat }
end
''')
    x = once(x, 'local function on_map(cat: any): boolean\n', '''-- Several lists as one: true: all that have something left are on the map, "some", or false: none.
function parts.group_on(cat: any): any
	local on, off = false, false
	for _, kind in ipairs(cat.kinds) do
		if shade_index("list-" .. kind.id) ~= nil then
			on = true
		elseif kind.found < #kind.spots then
			off = true
		end
	end
	return if not on then false elseif off then "some" else true
end
local function on_map(cat: any): boolean
	if cat.kinds ~= nil then
		return parts.group_on(cat) == true
	end
''')
    # the wide menu
    a = x.index('\t\tmap_all = function(page: any)'); b = x.index('\t\tmapped = function(id: string)'); body = x[a:b]
    body = once(body, '''		map_all = function(page: any) -- one off: all go on. None off: all go off. One list a tick, in the order of the page.
			local off = {}
			local cats = parts.mappable(page)
''', '''function parts.map_all(name: string, cats: { any }) -- one off: all go on. None off: all go off. One list a tick, in their order.
			local off = {}
'''); body = body.replace('log(page.name', 'log(name'); assert body.rstrip().endswith('end,') and body.count('log(name') == 2
    body = body.rstrip()[:-1] + '\n'; body = '\n'.join(l[2:] if l.startswith('\t\t') else l for l in body.split('\n'))
    x = x[:a] + '\t\tmap_all = function(page: any)\n\t\t\tparts.map_all(page.name, parts.mappable(page))\n\t\tend,\n' + x[b:]
    x = once(x, '-- The wide menu (leonidacollectibles_wide): what it needs from here.', body + '''-- The same for a line that stands for several lists. Those that are complete, but on the map with what was found, leave with the others.
function parts.map_kinds(cat: any)
	local cats = parts.mappable({ lines = { { cat = cat.id } } })
	parts.map_all(cat.name, cats)
	for _, kind in ipairs(cats) do
		if parts.due[kind.id] or shade_index("list-" .. kind.id) ~= nil then
			return
		end
	end
	for _, kind in ipairs(cat.kinds) do
		unshade("list-" .. kind.id)
		remember(kind.id)
	end
end
-- The wide menu (leonidacollectibles_wide): what it needs from here.''')
    x = once(x, '\t\tmap = function(cat: any, view: number)\n', '\t\tmap = function(cat: any, view: number)\n\t\t\tif cat.kinds ~= nil then\n\t\t\t\tparts.map_kinds(cat)\n\t\t\t\treturn\n\t\t\tend\n')
    x = once(x, '\t\t\t\treturn nil\n\t\t\tend\n\t\t\treturn shade_index("list-" .. id) ~= nil\n', '\t\t\t\treturn nil\n\t\t\tend\n\t\t\tif cat.kinds ~= nil then\n\t\t\t\treturn parts.group_on(cat)\n\t\t\tend\n\t\t\treturn shade_index("list-" .. id) ~= nil\n')
    x = once(x, 'mapped = function(id: string): boolean? -- is this list on the map? nil: it can\'t be', 'mapped = function(id: string): any -- is this list on the map? "some": a part of its kinds. nil: it can\'t be')
    # a category
    x = once(x, '''				local cat = by_id[l.cat or ""]
				if cat ~= nil and can_map(cat) then
					can = true
					if there[cat] then
						on = true
					elseif cat.found < #cat.spots then
						off = true
					end
				end
''', '''				local line = by_id[l.cat or ""]
				for _, cat in ipairs(if line ~= nil and can_map(line) then parts.kinds_of(line) else {}) do
					can = true
					if there[cat] then
						on = true
					elseif cat.found < #cat.spots then
						off = true
					end
				end
''')
    x = once(x, '''		local cat = by_id[l.cat or ""]
		if cat ~= nil and not seen[cat.id] and can_map(cat) then
			seen[cat.id] = true
			for _, s in ipairs(if cat.found < #cat.spots then cat.spots else {}) do
				if not found[(s :: any)[1] or s.id] and not s.nowhere then -- this way round: only the first one asked is quick
					table.insert(out, cat)
					break
				end
			end
		end
''', '''		local line = by_id[l.cat or ""]
		for _, cat in ipairs(if line ~= nil and can_map(line) then parts.kinds_of(line) else {}) do
			for _, s in ipairs(if cat.found < #cat.spots and not seen[cat.id] then cat.spots else {}) do
				if not found[(s :: any)[1] or s.id] and not s.nowhere then -- this way round: only the first one asked is quick
					table.insert(out, cat)
					break
				end
			end
			seen[cat.id] = true
		end
''')
    # the keys of the list that is open or picked
    x = once(x, 'elseif cat ~= nil and can_map(cat) and switched("map") then\n', 'elseif cat ~= nil and cat.kinds ~= nil and can_map(cat) and switched("map") then\n\t\t\tparts.map_kinds(cat)\n\t\telseif cat ~= nil and can_map(cat) and switched("map") then\n')
    x = once(x, 'elseif can_map(share.open_cat) and switched("map") then\n', 'elseif share.open_cat.kinds ~= nil and can_map(share.open_cat) and switched("map") then\n\t\tparts.map_kinds(share.open_cat)\n\telseif can_map(share.open_cat) and switched("map") then\n')
    return x
