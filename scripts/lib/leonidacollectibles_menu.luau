--!nonstrict
-- The menu: a part of leonidacollectibles.luau, which runs it once at its start. Made by tools/split.py.
local once = {}
once[1] = function(share: any)
local UI, LOOK, PAGES, parts, Draw, Input, VERSION, fold = share.UI, share.LOOK, share.PAGES, share.parts, share.Draw, share.Input, share.VERSION, share.fold
local capitals, L, F, log, PADS, SETTINGS, PS5, set = share.capitals, share.L, share.F, share.log, share.PADS, share.SETTINGS, share.PS5, share.set
local change, cats, by_id, found, ticked, save_ticks, CLOSEST, near_cat = share.change, share.cats, share.by_id, share.found, share.ticked, share.save_ticks, share.CLOSEST, share.near_cat
local recount, set_found, read_player, revealed, distance, where, nearest = share.recount, share.set_found, share.read_player, share.revealed, share.distance, share.where, share.nearest
local synced, shades, shade_index, read_line, next_page, sort_next, read_pages, unshade = share.synced, share.shades, share.shade_index, share.read_line, share.next_page, share.sort_next, share.read_pages, share.unshade
local shade, going, clear_target, drop_target, set_target, shade_list, ALL = share.shade, share.going, share.clear_target, share.drop_target, share.set_target, share.shade_list, share.ALL
local shade_everything, clear_map, remember, end_tour, start_tour, mini_clear = share.shade_everything, share.clear_map, share.remember, share.end_tour, share.start_tour, share.mini_clear

-- The menu -------------------------------------------------------------------------------

local C = LOOK.colours
-- The icon of each page, and of the lines that are not a list.
parts.PAGE_ICONS = { ["What Next"] = "race", ["Story & Tasks"] = "story", Crime = "gang", ["Events & Secrets"] = "secrets", ["Shops & Services"] = "shops", ["Vehicles & Weapons"] = "vehicle", ["Nature & Sea"] = "animal", Collectibles = "card", Activities = "activities", Discovery = "discover",
	Stunts = "stunts", Extras = "extras", More = "more", Trophies = "trophy", Missables = "watch", Clothing = "clothes", Sessions = "clock", Map = "map", Settings = "gear", ["Icon Colors"] = "art" }

parts.page_icons = parts.PAGE_ICONS

-- PS5 has no game notices for us, so the messages are drawn here: one at a time, under the money. They wait while the
-- menu is open, because the game shows only so many pieces in a frame.
local screen: any = { is_open = false }
if PS5 then
	local waiting: { { title: string, body: string, age: number, time: number } } = {}
	UI.hooks.notice = function(_kind: string, title: string, body: string): (any, any)
		if #waiting >= 4 then
			table.remove(waiting, 2) -- the newest ones matter
		end
		table.insert(waiting, { title = fold(title), body = fold((string.gsub(body, "%*([^%s%*][^%*]*)%*", "%1"))), age = 0, time = 4 + #body / 15 })
		return true
	end
	UI.hud(function(dt: number)
		local m = waiting[1]
		if m == nil or screen.is_open then
			return
		end
		m.age += dt
		if m.age >= m.time then
			table.remove(waiting, 1)
			return
		end
		local w = 440
		local _, h = Draw.text(m.body, 0, 0, { size = 24, wrap = w - 48, measure = true })
		local top = if m.title ~= "" then 48 else 16
		local x, y = Draw.width() - w - 48, 150
		Draw.set_alpha(math.clamp(math.min(m.age, m.time - m.age) / 0.25, 0, 1))
		LOOK.pill(x, y, w, top + h + 16, C.panel)
		if m.title ~= "" then
			Draw.text(m.title, x + 26, y + 14, { size = 22, color = C.accent, face = "bold", max_width = w - 48 })
		end
		Draw.text(m.body, x + 26, y + top, { size = 24, color = C.text, wrap = w - 48 })
		Draw.set_alpha(1)
	end)
end
parts.FILTERS = { "To collect", "Collected", "All" }

-- A list folds out under its line, one at a time: open_cat is the list, parts.open_line its line, and parts.at where the
-- player is: "line", "sort" or "show" (the rows on top of the list: its order and its view) or "spot". line_i is then still its line.
-- parts.how: the order of the list, parts.sorts: the ones it can have, parts.tops: how many rows are on top of it.
share.open_cat = nil
parts.at = "line"
parts.how, parts.sorts, parts.tops = "near", {}, 1
local filter = 1
local page_i, line_i, spot_i = 1, 1, 1
local list: { Spot } = {}

-- Is its list of vehicles open, with categories and orders of its own?
function parts.is_cars(): boolean
	return parts.cars.on(share.open_cat)
end

function parts.orders(cat: any): { string } -- that a subcategory can be sorted by
	local out = parts.sort.choices(cat)
	if parts.folds.on(cat) and out[#out] == "group" then -- they are under their headings already
		table.remove(out)
	end
	return out
end
local function build_list()
	parts.listed = true
	local cars = parts.is_cars()
	local filter = if cars then set.car_filter else filter -- the vehicles have their own
	parts.folds.off.card = set.card_sets == false or nil
	for _, id in ipairs(parts.folds.ids) do
		parts.folds.off[id] = set[id .. "_sets"] == false or nil
	end
	if share.open_cat.fixed then -- the missables have their own order, under headings
		parts.sorts, parts.how, parts.tops = { "name" }, "name", if share.open_cat.bare then 0 else 1
		if share.open_cat.bare then
			parts.pages.rows(list, parts.page_icons)
		elseif share.open_cat.missions then
			parts.missions.rows(share.open_cat, filter, list)
		elseif share.open_cat.wear ~= nil then
			parts.clothes.rows(share.open_cat, filter, list)
		else
			parts.missed.rows(share.open_cat, filter, list)
		end
		spot_i = math.clamp(spot_i, 1, math.max(1, #list))
		parts.past_head(1)
		return
	end
	if share.open_cat == parts.search.cat then
		parts.search.count()
		parts.search.rows(list, parts.wide.reach)
		parts.linked.once(list)
		for _, s in ipairs(parts.search.cat.spots) do
			s.dist = distance(s)
		end
		spot_i = math.clamp(spot_i, 1, math.max(1, #list))
		return
	end
	table.clear(list)
	local rank = share.open_cat.rank -- a search: how well each one matches
	if rank ~= nil then
		parts.search.count()
	end
	local skip = if share.open_cat == near_cat then parts.extras.skip else nil
	local special: any, odd: any = parts.linked.special, parts.odd
	-- The closest ones of all: there is no list with every entry in it, so it goes through the lists.
	local every = share.open_cat == near_cat
	for _, cat in ipairs(if every then cats else { share.open_cat }) do
		if every and (cat.more or skip ~= nil and skip[cat.id]) then
			continue
		end
		local state: any, same: any = parts.ticks.raw(cat)
		for _, s: any in ipairs(cat.spots) do
			local e = if same ~= nil then buffer.readu16(same, s[1] // 16 * 2) else nil
			if every and e ~= s[1] // 16 then
				continue -- in another list too
			end
			local got = if e ~= nil and buffer.readu8(odd, e) == 0 then buffer.readu8(state, e) % 2 == 1 elseif e == nil and special[s.id] == nil then found[(s :: any)[1] or s.id] == true else parts.linked.got(s.id, found)
			if filter == 3 or got == (filter == 2) then
				local d = distance(s)
				d = if rank ~= nil then math.min(d, 9e6) + (rank[s.id] or 0) * 1e7 else d
				s.dist = d
				table.insert(list, s)
			end
		end
	end
	if share.open_cat == near_cat and #list > 400 then
		local rings: { number }, last, kept = {}, 1, 0
		for _, s: any in ipairs(list) do
			local ring = math.min(parts.rows.dist(s) // 100, 400) + 1
			rings[ring] = (rings[ring] or 0) + 1
		end
		while last < 401 and kept < CLOSEST * 3 do -- some of them go again below: the same thing at two places
			kept += rings[last] or 0
			last += 1
		end
		local few: { Spot } = {}
		for _, s: any in ipairs(list) do
			if math.min(parts.rows.dist(s) // 100, 400) + 1 < last or last > 400 then
				table.insert(few, s)
			end
		end
		table.clear(list)
		table.move(few :: any, 1, #few, 1, list :: any)
	end
	parts.linked.once(list)
	parts.sorts = parts.orders(share.open_cat)
	parts.how = if table.find(parts.sorts, set.sort) ~= nil then set.sort else parts.sorts[1]
	if not cars then -- the closest first, also among equal names
		parts.rows.sort(list, true)
	end
	if share.open_cat == near_cat then
		for i = #list, CLOSEST + 1, -1 do
			list[i] = nil
		end
	end
	parts.tops = if #parts.sorts > 1 then 2 else 1
	parts.sort_wait = nil
	if not cars and parts.how == "name" and share.open_cat ~= near_cat then
		if not parts.sort.named(list, share.open_cat) then
			parts.sort_wait = share.open_cat -- its names are made ready in the next ticks
		end
	elseif not cars then
		parts.sort.list(list, share.open_cat, parts.how, L)
	end
	if cars then
		parts.cars.rows(list, share.open_cat)
	end
	if parts.folds.on(share.open_cat) then
		spot_i = parts.folds.rows(share.open_cat, list, found) or spot_i
	end
	spot_i = math.clamp(spot_i, 1, math.max(1, #list))
end

-- The headings between the missables are passed over. by: the way the player goes.
function parts.past_head(by: number)
	if parts.at ~= "spot" or list[spot_i] == nil or not (list[spot_i] :: any).head or (list[spot_i] :: any).fold then
		return
	elseif by < 0 and spot_i == 1 then
		parts.at = "show"
	elseif list[spot_i + by] ~= nil then
		spot_i += by
	end
end

-- The page as rows: its lines, with the open list after its own line. Where that line is, and how many rows the list has.
function parts.fold(): (number, number)
	local i = if share.open_cat ~= nil then table.find(PAGES[page_i].lines, parts.open_line) else nil
	return i or 0, if i ~= nil then parts.tops + math.max(1, #list) else 0
end

-- The row the player is on.
function parts.row(): number
	local fold, n = parts.fold()
	if parts.at == "sort" then
		return fold + 1
	elseif parts.at == "show" then
		return fold + parts.tops
	elseif parts.at == "spot" then
		return fold + parts.tops + spot_i
	end
	return if fold > 0 and line_i > fold then line_i + n else line_i
end

function parts.go_to(row: number)
	local fold, n = parts.fold()
	if fold == 0 or row <= fold then
		parts.at, line_i = "line", row
	elseif row > fold + n then
		parts.at, line_i = "line", row - n
	else
		line_i = fold
		local k = row - fold - parts.tops
		parts.at = if k > 0 then "spot" elseif k == 0 then "show" else "sort"
		spot_i = math.max(1, k)
	end
end

function parts.fold_in()
	if share.open_cat == nil then
		return
	end
	if share.open_cat == parts.search.cat then
		filter = parts.filter
	end
	share.open_cat, parts.open_line, parts.at = nil, nil, "line"
end

function parts.fold_out(cat: any, line: any)
	parts.fold_in()
	share.open_cat, parts.open_line, parts.at = cat, line, "spot"
	spot_i = 1
	build_list()
end

-- The lines of the page in the order that was picked. What Next has its own, and the last pages have no lists.
function parts.order_page()
	local page = PAGES[page_i]
	if page == next_page then
		sort_next()
	elseif page.name ~= "Sessions" and page ~= parts.missed.page and page ~= parts.clothes.page and page.name ~= "Map" and page.name ~= "Settings" then
		parts.sort.page(page, set.order, L)
	end
end

-- To another page.
-- What was picked for the pages: the same page stays open, wherever it is now.
function parts.pages_changed(change: () -> any): any
	local now = PAGES[page_i]
	local got = change()
	page_i = table.find(PAGES, now) or 1
	parts.pages.line.value = parts.pages.value()
	if share.open_cat ~= nil then -- it can also change with the menu closed
		build_list()
	end
	return got
end
function parts.turn(to: number, hidden: boolean?)
	parts.fold_in()
	if to > parts.pages.n and hidden then -- a line that leads to a hidden page still does
		page_i, line_i = to, 1
	else
		page_i, line_i = (to - 1) % parts.pages.n + 1, 1
	end
	parts.order_page()
end

-- To an entry of the missables: on the timeline, or in the list of its chapter.
function parts.show_missable(s: any, cards: boolean?) -- cards: the timeline as picture cards
	local page = table.find(PAGES, parts.missed.page)
	if page == nil or set.missables == false then
		return
	end
	parts.turn(page, true)
	filter = 1
	for _, cat in ipairs({ parts.missed.soon, s.cat }) do
		local line = nil
		for i, l in ipairs(PAGES[page_i].lines) do
			if l.cat == cat.id then
				line, line_i = l, i
			end
		end
		if line ~= nil then
			parts.fold_out(cat, line)
			local i = table.find(list, s)
			if i ~= nil then
				spot_i, parts.at = i, "spot"
				parts.wide.to_entry(cards)
				return
			end
		end
	end
end

-- The line an entry's list is in, and its page. Nil: it is in none that can be seen.
function parts.line_of(cat: any): (any, any)
	for _, page in ipairs(PAGES) do
		for _, l in ipairs(if page.tab then page.lines else {}) do
			local own = by_id[l.cat or ""]
			if own ~= nil and (own == cat or own.kinds ~= nil and table.find(own.kinds, cat) ~= nil) then
				return page, l
			end
		end
	end
	return nil, nil
end
-- To an entry, in this list of this line. view: to collect, collected or all. False: it isn't there.
function parts.show_in(page: any, line: any, cat: any, view: number, s: any): boolean
	local i, k = table.find(PAGES, page), table.find(page.lines, line)
	if i == nil or k == nil then
		return false
	end
	parts.turn(i, true)
	line_i, filter = table.find(PAGES[page_i].lines, line) or k, view
	parts.fold_out(cat, line)
	local head = if s.head or not parts.folds.can(cat) or not parts.folds.on(cat) then nil else parts.folds.head(s)
	if head ~= nil then
		head.open, parts.folds.last = true, s
		build_list()
	end
	local same = parts.linked.places(s.id)
	for n, o in ipairs(list) do
		if o == s or not o.head and same ~= nil and table.find(same, o.id) ~= nil then -- a thing at several places is there once
			spot_i, parts.at = n, "spot"
			parts.wide.to_entry()
			return true
		end
	end
	return false
end
-- To an entry, wherever it is.
function parts.show_entry(s: any): boolean
	local page, line = parts.line_of(s.cat)
	if page == nil then
		return false
	end
	local got, view = parts.linked.got(s.id, found), parts.view()
	return parts.show_in(page, line, by_id[line.cat], if got and view == 1 then 3 elseif not got and view == 2 then 1 else view, s)
end
-- What the lists show: to collect, collected or all. The search shows all, and what it was before comes back after it.
function parts.view(to: number?): number
	filter = to or filter
	return if to == nil and share.open_cat ~= nil and share.open_cat == parts.search.cat then parts.filter else filter
end

function screen._opened(self: any)
	self.is_open = true
	read_player()
	read_pages()
	if share.open_cat == nil then
		local line = PAGES[page_i].lines[line_i]
		parts.order_page()
		line_i = if PAGES[page_i] == next_page then line_i else table.find(PAGES[page_i].lines, line) or line_i
	else
		build_list()
		if parts.fold() == 0 then
			parts.fold_in()
		end
	end
	line_i = math.min(line_i, #PAGES[page_i].lines)
end

function screen._closed(self: any)
	parts.binds.listen.stop()
	parts.hex.stop()
	parts.search.leave()
	parts.search.wanted = false
	parts.asking = nil
	parts.wide.rest()
	parts.alert.rest()
	parts.alert.left()
	if parts.setup ~= nil then
		parts.setup.on = false -- closed without an answer: it comes again
	end
	parts.missed.renew()
	parts.sort.rest()
	parts.folds.rest(share.open_cat)
	parts.forget_pictures()
	list = {} -- made again when the menu opens
	self.is_open = false
end

local function step(i: number, n: number): number
	if n == 0 then
		return 1
	elseif Input.pressed("down") then
		return i % n + 1
	elseif Input.pressed("up") then
		return (i - 2) % n + 1
	end
	return i
end

local function go_nearest(cat: any)
	local s = nearest(cat)
	if s ~= nil then
		set_target(s)
	end
end

-- Report a problem: what a bug report needs, written to the log.
local function report(quiet: boolean?)
	local mine = 0
	for _ in parts.ticks.each(ticked) do
		mine += 1
	end
	local waiting = 0
	for _, c in ipairs(synced) do
		waiting += if c.waiting then 1 else 0
	end
	local parts = {}
	for _, s in ipairs(SETTINGS) do
		table.insert(parts, s.id .. "=" .. tostring(set[s.id]))
	end
	log(string.format("report: Leonida Collectibles 1.5.2 (CompletionistVI %s) on %s, text from the %s font, natives %s", VERSION, if PS5 then "PS5" else "PC",
		Draw.font_source(), tostring(vise.native.available())))
	log("report: settings " .. table.concat(parts, " ") .. " sort=" .. set.sort)
	log(string.format("report: %s%% done, %d of %d spots found, %d ticked by hand, %d of %d lists read, position %s",
		if share.overall ~= nil then string.format("%.1f", share.overall) else "?", near_cat.found, near_cat.total, mine, #synced - waiting, #synced,
		if share.has_pos then string.format("%.0f %.0f", share.px, share.py) else "unknown"))
	log(string.format("report: destination %s, tour %s, %d areas on the map", if share.target ~= nil then share.target.id else "none",
		if share.tour ~= nil then share.tour.cat.id else "none", #shades))
	if quiet then
		return
	end
	UI.notify(L(if PS5 then "Details were added to /data/leonidacollectibles/log.txt. Send that file with your report."
		else "Details were added to vise.log. Now run report.bat from the mod's download: it shows what it packs before anything becomes public."), { title = "Leonida Collectibles" })
end

-- Ticks from your other copy of the mod (PC <-> PS5). On PS5 the loader puts them in "import";
-- on PC the small leonidacollectibles_import.luau script sends them.
local brought, brought_told = 0, true
local function take_ticks(text: any): number
	local n = 0
	if type(text) == "string" then
		for id in string.gmatch(text, "[^\n]+") do
			if not ticked[id] and string.sub(id, 1, 7) ~= "trophy:" and string.sub(id, 1, 4) ~= "met:" then -- trophies are not shared between the two
				ticked[id], found[id] = true, true
				n += 1
			end
		end
	end
	if n > 0 then
		save_ticks()
		recount()
		parts.session.imported()
		brought, brought_told, parts.quiet = brought + n, false, 0
		log(n .. " ticks brought over from the other copy")
	end
	return n
end
do
	local text = vise.storage.get("import")
	if text ~= nil then
		take_ticks(text)
		vise.storage.remove("import")
	end
end
parts.imports = {}
vise.events.on("leonidacollectibles_import", function(text: any)
	if type(text) == "string" then
		table.insert(parts.imports, text) -- taken on our own tick
	end
end)
local function take_imports()
	while #parts.imports > 0 do
		parts.owed = (parts.owed or 0) + take_ticks(table.remove(parts.imports, 1))
		if parts.unsaved == nil then -- only what is saved: the other file is emptied then. Else it asks again
			vise.events.emit("leonidacollectibles_import_done", parts.owed)
			parts.owed = 0
		end
	end
	if not brought_told and parts.quiet < 4 then
		parts.quiet += 1 -- more may come: they are sent a few hundred at a time
	elseif not brought_told then
		brought_told = true
		UI.notify(F("%d collected entries were brought over from your other copy of the mod.", brought), { title = "Leonida Collectibles" })
	end
end

-- Is this list on the map, the way it is shown now?
-- Left and right repeat while they are held. What they put on and off must not: one press, one time. The short
-- wait is for a button that the game reads as let go for a moment.
parts.since_switch = 1
local function switched(action: string): boolean
	if not Input.pressed(action) or (Input.state.held[action] or 0) > 0 or parts.since_switch < 0.25 then
		return false
	end
	parts.since_switch = 0
	return true
end

-- Several lists as one: true: all that have something left are on the map, "some", or false: none.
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
	local i = shade_index("list-" .. cat.id)
	return i ~= nil and shades[i].view == filter
end

-- Does any spot of the list have a place?
local function placed(cat: any): boolean
	if cat.placed == nil then
		cat.placed = false
		for _, s in ipairs(cat.spots) do
			cat.placed = cat.placed or not s.nowhere
		end
	end
	return cat.placed
end

-- Can this list go on the map as a whole?
local function can_map(cat: any): boolean
	return (not cat.mixed or cat.kinds ~= nil) and placed(cat)
end
-- The lists a line stands for: one, or the kinds of stunts.
function parts.kinds_of(cat: any): { any }
	return cat.kinds or { cat }
end

-- Search: what its module needs from the menu.
parts.menu = { L = L, peek = parts.speak.peek, english = parts.english, F = F, log = log, fold = fold, capitals = capitals, where = where, distance = distance, found = found,
	lists = cats, show = function()
		parts.fold_in()
		parts.filter = filter
		filter = 3 -- found or not, it is what was asked for
		parts.fold_out(parts.search.cat, PAGES[page_i].lines[line_i])
	end } :: any
function parts.menu.hidden(cat: any, s: any): boolean -- nothing the player does not want to know yet
	if s ~= nil and s.what ~= nil then
		return set.missables == false or parts.missed.hidden(s) or parts.missed.gone(s)
	end
	return cat.missions == true and (set.story ~= true or s ~= nil and not parts.missions.open(s))
end
parts.menu.clothes = parts.clothes
parts.menu.lists = table.clone(cats)
for _, more in ipairs({ parts.clothes.cats, parts.missed.cats }) do
	for _, cat in ipairs(more :: { any }) do
		table.insert(parts.menu.lists, cat)
	end
end
parts.menu.folds = parts.folds
parts.search.use(parts.menu)

-- Asks, then ticks a spot or takes its tick away. all: the parts of a thing that has several.
function parts.tick(s: any, all: any)
	local c, on = s.cat, not parts.linked.got(s.id, found)
	if parts.locked(s) then
		log("manual: no tick by hand, the game ticks it: " .. s.id .. (if on then ", not found" else ", found")) -- for a report
		local text = L("The game marks this one itself. Is it wrong? Please send a report: *Settings, Report a Problem*.")
		if parts.wide.on() then
			parts.wide.say(text)
		else
			UI.notify(text, { title = s.name })
		end
		return
	end
	if parts.linked.loose[s.id] ~= nil then
		UI.notify(L(parts.linked.loose[s.id]), { title = s.name })
		return
	end
	parts.ask_cat = c.id
	parts.ask(if all ~= nil then parts.linked.title(s.name) else s.name, on, L(c.name), function()
		log((if on then "by hand, found: " else "by hand, not found: ") .. s.id)
		for _, one in ipairs(all or { s }) do
			set_found(one, on)
		end
		if on and (c.kind ~= nil or c.base ~= nil) and not parts.told_own[c.id] then
			parts.told_own[c.id] = true
			UI.notify(L("Marked in this subcategory. The count in the category is the game's own: it goes up when the game counts it."), { title = L(c.name) })
		end
		if going(s) then
			drop_target()
		end
		if share.here == s then
			share.here = nil
		end
		if share.open_cat ~= nil then
			build_list()
		end
	end)
	if on and set.ask == false then -- Ask Before Marking is off
		local yes = parts.asking.yes
		parts.asking = nil
		yes()
	end
end

function parts.line_action(line: any)
	if line.action == "report" then
		report()
	elseif line.action == "setup" then
		parts.safe("setup", parts.open_setup, "again")
		return
	elseif line.action == "fluxer" then
		if parts.mouse.can_copy then
			parts.mouse.copy(line.link, function(ok: boolean)
				parts.wide.say(L(if ok then "Link copied" else "The link could not be copied"))
			end)
		end
		return
	elseif line.action == "reset" then
		parts.ask(L("What is marked as collected stays as it is."), true, "Settings", parts.reset_settings)
		parts.asking.title, parts.asking.verb = "Reset all settings?", "Reset"
	elseif line.action == "reset_keys" or line.action == "reset_colors" then
		local keys = line.action == "reset_keys"
		parts.ask(L("Your other settings stay as they are."), true, "Settings", function()
			parts.reset_some(keys)
		end)
		parts.asking.title, parts.asking.verb = if keys then "Reset all keybinds?" else "Reset all icon colors?", "Reset"
	elseif line.action == "newest" and line.state ~= nil then -- asked already: the add-on takes one question in 10 seconds
		line.state = line.state
	elseif line.action == "newest" then
		line.state = L("Looking for a newer version...")
		parts.mouse.check(function(ok: boolean, version: string?, newer: boolean?)
			log("asked for the newest version: " .. (if ok then tostring(version) else "no answer"))
			line.state = if not ok then L("Couldn't check for updates. Try again later.") elseif newer then F("Version %s is out: run update.bat.", version) else L("You have the newest version.")
			parts.mouse.told_at = vise.perf.now_ms()
		end)
	elseif line.action == "restore" then
		parts.wide.say(L(if parts.restore_map() then "The last selection is back on the map." else "There is nothing to put back."))
	elseif line.action == "clear" then
		parts.keep_selection()
		table.clear(parts.due)
		clear_map()
		table.clear(parts.last_time) -- not those of last time either
		table.clear(parts.extras.aside)
		table.clear(parts.blank)
		table.clear(parts.jobs)
		remember()
	else
		if not unshade(ALL) then
			shade_everything()
		end
		remember(ALL)
	end
	read_line(line)
end
-- by: so many choices further.
function parts.line_set(line: any, by: number, value: any?)
	change(line.set, by, value)
	read_line(line)
	if line.set.id == "shown" or line.set.id == "size" or line.set.id == "rows" or line.set.list ~= nil then
		parts.redraw = 0.3 -- once it stands still: drawing many lists at every step of a held button takes too much memory
		parts.redraw_hint = parts.redraw_hint or line.set.id == "rows"
		if line.set.list == nil then
			parts.redraw_lists = "all"
		elseif parts.redraw_lists ~= "all" then -- a colour: only that list
			parts.redraw_lists = parts.redraw_lists or {}
			parts.redraw_lists[line.set.list] = true
		end
		if line.set.id == "rows" or line.set.list ~= nil then
			mini_clear()
		end
	end
end

function screen.update(_self: any, dt: number): boolean
	share.news_age += dt
	if parts.answer(dt) then
		return true
	end
	local lines = PAGES[page_i].lines
	if parts.search.wanted then -- Enter came before the search was through: a moment more
		if not parts.search.done then
			parts.listed = true -- looking is work enough for a tick, the checks wait
		end
		parts.search.step()
		if parts.search.done then
			parts.search.wanted = false
			parts.menu.show()
		end
		return true
	end
	if share.open_cat ~= nil and parts.fold() == 0 then
		parts.fold_in() -- its line is gone: Sessions only has what went up
	end
	line_i = math.min(line_i, #lines)
	local _, more = parts.fold()
	local from = parts.row()
	parts.go_to(step(from, #lines + more))
	parts.past_head(if parts.row() == from - 1 then -1 else 1)
	if Input.pressed("tab_left") or Input.pressed("tab_right") then
		parts.turn(page_i + (if Input.pressed("tab_right") then 1 else -1))
		return true
	end
	if share.open_cat ~= nil and share.open_cat.bare and parts.at == "spot" then -- the pages: shown or not, and where
		local name = if list[spot_i] ~= nil then (list[spot_i] :: any).page else nil
		if name == nil or Input.pressed("back") then
			parts.fold_in()
		elseif Input.pressed("accept") then
			if parts.pages_changed(function(): any
				return parts.pages.toggle(name)
			end) == false then
				UI.notify(L("This category always stays, so that you can bring the others back."), { title = L("Menu Categories") })
			end
		elseif Input.pressed("left") or Input.pressed("right") then
			spot_i = parts.pages_changed(function(): any
				return parts.pages.move(name, if Input.pressed("left") then -1 else 1)
			end)
		elseif Input.pressed("extra") then
			parts.pages_changed(parts.pages.reset)
		end
		return true
	end
	if parts.at == "line" then
		local line = lines[line_i]
		local cat = by_id[line.cat or ""]
		if line.action ~= nil and Input.pressed("accept") then
			parts.line_action(line)
		elseif line.set ~= nil and (Input.pressed("accept") or Input.pressed("right") or Input.pressed("left")) then
			if Input.pressed("accept") and parts.binds.own(line.set.id) then
				parts.binds.listen_to(line.set.id)
				read_line(line)
			else
				parts.line_set(line, if Input.pressed("left") then -1 else 1)
			end
		elseif Input.pressed("accept") and line.trophy ~= nil then
			if line.auto then
				UI.notify(L(if line.count == "others" or line.count == "sets" then "This one is counted from what is collected in your subcategories."
					else "The game says that this one is done."), { title = line.name })
			else
				local on = not line.done
				parts.ask_cat = "trophy"
				parts.ask(L(line.name), on, "Trophies", function()
					parts.trophies.by_hand(line, on, ticked)
					log("trophy by hand, " .. (if on then "done: " else "not done: ") .. line.trophy)
					save_ticks()
					parts.trophies.read()
				end)
			end
		elseif Input.pressed("accept") and line.page ~= nil then
			for i, p in ipairs(PAGES) do
				if p.name == line.page then
					parts.turn(i, true)
					break
				end
			end
		elseif Input.pressed("accept") and cat ~= nil then
			if parts.open_line == line then
				parts.fold_in()
			else
				parts.fold_out(cat, line)
			end
		elseif Input.pressed("accept") and line.cat == nil and line.hint ~= nil then
			UI.notify(parts.say(line.hint), { title = L(line.name) }) -- a count with no list behind it
		elseif cat ~= nil and cat.kinds ~= nil and can_map(cat) and switched("map") then
			parts.map_kinds(cat)
		elseif cat ~= nil and can_map(cat) and switched("map") then
			if not unshade("list-" .. cat.id) then
				unshade(ALL) -- only what is picked
				shade_list(cat, 1)
			end
			remember(cat.id)
		elseif Input.pressed("extra") and cat ~= nil and not cat.missions then
			go_nearest(cat)
		elseif Input.pressed("alt") then
			if share.target ~= nil or share.tour ~= nil then
				end_tour()
				drop_target()
			elseif cat ~= nil and not cat.areas and not cat.missions and not cat.mixed then
				start_tour(cat)
			end
		elseif Input.pressed("back") then
			if share.open_cat == nil then
				return false
			end
			parts.fold_in()
		end
		return true
	end
	local s = if parts.at == "spot" then list[spot_i] else nil
	if Input.pressed("back") then
		parts.fold_in()
		return true
	elseif parts.at == "show" and (Input.pressed("accept") or Input.pressed("left") or Input.pressed("right")) then
		filter = (filter - 1 + (if Input.pressed("left") then -1 else 1)) % #parts.FILTERS + 1
		spot_i = 1
		build_list()
	elseif parts.at == "sort" and (Input.pressed("accept") or Input.pressed("left") or Input.pressed("right")) then
		local i = table.find(parts.sorts, parts.how) or 1
		set.sort = parts.sorts[(i - 1 + (if Input.pressed("left") then -1 else 1)) % #parts.sorts + 1]
		parts.keep_settings()
		log("sorted by " .. set.sort)
		spot_i = 1
		build_list()
	elseif Input.pressed("extra") then
		if not share.open_cat.areas and (s == nil or s.areas == nil) then
			go_nearest(share.open_cat)
		elseif s ~= nil and share.target == s then
			drop_target()
		elseif s ~= nil and not s.nowhere then
			distance(s)
			set_target(s)
		end
	elseif share.open_cat.kinds ~= nil and can_map(share.open_cat) and switched("map") then
		parts.map_kinds(share.open_cat)
	elseif can_map(share.open_cat) and switched("map") then
		if on_map(share.open_cat) then
			unshade("list-" .. share.open_cat.id)
		else
			unshade(ALL)
			shade_list(share.open_cat, filter)
		end
		remember(share.open_cat.id)
	elseif s ~= nil and switched("code") and s.code ~= nil then
		revealed[s.id] = if revealed[s.id] then nil else true
	elseif s ~= nil and s.areas ~= nil and Input.pressed("accept") then
		if not unshade(s.id) then
			parts.circles(s)
		end
	elseif s ~= nil and Input.pressed("accept") and not s.nowhere then
		if going(s) then
			drop_target()
		else
			set_target(s)
		end
	elseif s ~= nil and (s :: any).mission then
		if (Input.pressed("accept") or Input.pressed("right")) and not found[(s :: any)[1] or s.id] and set.titles ~= true then
			parts.missions.reveal(s)
			build_list()
		end
	elseif s ~= nil and ((s :: any).shop or (s :: any).garment) and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
		UI.notify(L("The game keeps this itself: it is marked as collected once you own it."), { title = s.name })
	elseif s ~= nil and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
		parts.tick(s, nil)
	end
	return true
end

-- The icon of a line: its list's, or one for what it is.
parts.LINE_ICONS = { Story = "story", ["Optional Tasks"] = "story", ["Narcotics Fenced"] = "drug", ["Jewelry Fenced"] = "watch", ["Marked Bills"] = "payday",
	["Vehicles Fenced"] = "vehicle", Stunts = "stunts", ["All Stunts"] = "stunts", Challenges = "activities", ["Vaults Hit"] = "bank",
	Search = "search", ["Everything for 100%"] = "nextup", ["Clear the Map"] = "map", ["Restore Last Selection"] = "map", ["Report a Problem"] = "egg",
	pad = "arcade", near_pad = "near", near_key = "near", box = "nextup", order = "sort", go_on = "race", tour = "explore", theme = "art", lang = "book", reach = "near", say = "range", also = "near", shown = "card", size = "golf" }
local function line_icon(l: any): string
	if l.icon ~= nil then
		return l.icon
	elseif l.trophy ~= nil then
		return "trophy"
	end
	return parts.LINE_ICONS[if l.set ~= nil then l.set.id else l.name] or (if l.cat == "near" then "near" elseif l.cat ~= nil then l.cat elseif l.set ~= nil then "gear" else "check")
end

-- What a page has done: in words, and as a part of 1.
function parts.page_part(page: any): (string, number)
	local right, part = if share.overall ~= nil then string.format("%.1f%%", share.overall) else "-", (share.overall or 0) / 100
	if page.tab or page == parts.missed.page or page == parts.clothes.page then
		local green, gold = parts.whole.page(page)
		right = (if green ~= nil then math.floor(green * 100) .. "% / " else "") .. math.floor((gold or 0) * 100) .. "%"
		part = green or gold or 0
	end
	if page == parts.trophies.page then
		right, part = string.format("%d/%d", parts.trophies.done, #parts.trophies.page.lines), parts.trophies.done / #parts.trophies.page.lines
	end
	return right, part
end

-- A line of the page as a row.
function parts.line_row(l: any, on: boolean): any
	local plain = l.set ~= nil or l.action ~= nil or l.fixed or (l.trophy ~= nil and l.of == nil)
	local marks = {}
	if l.pct ~= nil and PAGES[page_i] ~= next_page then
		table.insert(marks, { "nextup", C.gold })
	end
	if l.cat ~= nil and (shade_index("list-" .. l.cat) ~= nil) then
		table.insert(marks, { "map", C.good })
	end
	if share.target ~= nil and share.target.cat.id == l.cat then
		table.insert(marks, { "near", C.good })
	end
	local open = share.open_cat ~= nil and l == parts.open_line
	return { label = L(l.name), value = if open and l.action == "search" then "\"" .. parts.search.query .. "\"" else L(l.value or "-"), icon = line_icon(l),
		on = on, dim = not open and (l.done == true or l.dim == true), done = l.done == true,
		tint = if l.trophy ~= nil then parts.trophies.tint(l.grade, C.panel[1] > 128) elseif l.set ~= nil and l.set.list ~= nil then parts.colours.of(set[l.set.id]) elseif l.cat ~= nil then parts.colours.of(set["colour_" .. l.cat]) else nil,
		own = l.trophy == nil and (l.cat ~= nil or l.set ~= nil and l.set.list ~= nil), -- the icon and the colour it has on the map
		part = if plain then nil else l.part or 0, marks = marks, set = l.set ~= nil,
		fold = if open then "fold" elseif l.cat ~= nil and l.trophy == nil then "unfold" else nil }
end

-- A row of the open list: its order (if there is a choice) and its view, then come the spots.
function parts.inner_row(row: number, on: boolean): any
	local i = row - parts.tops
	if i < 0 then
		return { label = L("Sort"), value = parts.sort.name(parts.how, share.open_cat, L), icon = "sort", on = on, set = true, inside = true }
	elseif i == 0 then
		return { label = L("Show"), value = L(parts.words.of(share.open_cat ~= nil and share.open_cat.id or nil, parts.FILTERS[filter])), icon = "discover", on = on, set = true, inside = true }
	end
	local s, above = list[i], list[i - 1]
	if s == nil then
		return { label = L(if filter == 1 then parts.words.of(share.open_cat ~= nil and share.open_cat.id or nil, "All collected.") else "Nothing here yet."), value = "", on = on, dim = true, inside = true }
	end
	local own: any = s
	if own.head then
		return { label = capitals(L(s.name)), value = own.value, icon = own.icon, on = false, dim = true, inside = true, split = i > 1 }
	elseif own.icon ~= nil then
		return { label = s.name, value = if found[(s :: any)[1] or s.id] then "" else own.tag, icon = if found[(s :: any)[1] or s.id] then "check" else own.icon, on = on, dim = found[(s :: any)[1] or s.id] == true or own.state == "closed", inside = true }
	end
	return { label = s.name, value = (if own.shop and own.count ~= "" then own.count .. "   " else "") .. where(s), icon = if going(s) then "near" elseif s.areas ~= nil and shade_index(s.id) ~= nil then "map"
		elseif filter == 3 and found[(s :: any)[1] or s.id] then "check" else s.cat.id, on = on, dim = found[(s :: any)[1] or s.id] == true, inside = true,
		split = parts.how == "group" and above ~= nil and parts.sort.group(s, share.open_cat) ~= parts.sort.group(above, share.open_cat) }
end

-- The lists of a page that can go on the map now: those with a place still to find.
parts.due = {} :: { [string]: boolean } -- they go on the map in one of the next ticks
-- cat.quiet: so many places that "Show all on map" leaves it out, but not on a page of its own (page.own_all). One: it was asked for by itself. When it is on the map, "All off the map" takes it off.
function parts.mappable(page: any, one: boolean?): { any }
	local out, seen = {}, {}
	for _, l in ipairs(page.lines) do
		local line = by_id[l.cat or ""]
		for _, cat in ipairs(if line ~= nil and can_map(line) then parts.kinds_of(line) else {}) do
			for _, s in ipairs(if cat.found < #cat.spots and not seen[cat.id] and (one or page.own_all or not cat.quiet or parts.due[cat.id] or shade_index("list-" .. cat.id) ~= nil) then cat.spots else {}) do
				if not found[(s :: any)[1] or s.id] and not s.nowhere then -- this way round: only the first one asked is quick
					table.insert(out, cat)
					break
				end
			end
			seen[cat.id] = true
		end
	end
	return out
end
function parts.map_all(name: string, cats: { any }) -- one off: all go on. None off: all go off. One list a tick, in their order.
	local off = {}
	for _, cat in ipairs(cats) do
		if not parts.due[cat.id] and shade_index("list-" .. cat.id) == nil then
			table.insert(off, cat)
		end
	end
	if #off == 0 then
		parts.keep_selection()
		for _, cat in ipairs(cats) do
			parts.due[cat.id] = nil
			unshade("list-" .. cat.id)
			remember(cat.id)
		end
		log(name .. ": " .. #cats .. " lists off the map")
		return
	end
	unshade(ALL)
	log(name .. ": " .. #off .. " more lists on the map, of " .. #cats)
	for _, cat in ipairs(off) do
		parts.due[cat.id] = true
		table.insert(parts.jobs, function()
			if parts.due[cat.id] then
				parts.due[cat.id] = nil
				if shade_index("list-" .. cat.id) == nil then
					shade_list(cat, 1)
				end
				remember(cat.id)
			end
		end)
	end
end
-- The same for a line that stands for several lists. Those that are complete, but on the map with what was found, leave with the others.
function parts.map_kinds(cat: any)
	local cats = parts.mappable({ lines = { { cat = cat.id } } }, true)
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
-- The wide menu (leonidacollectibles_wide): what it needs from here. What it can't draw, leonidacollectibles_warning explains.
do
	parts.free.Draw = Draw
	local update, opened = screen.update, screen._opened
	local seen: { [string]: any } = {} -- the pictures by spot
	function parts.forget_pictures()
		seen = {}
	end
	local wide: any = parts.wide
	-- The setup (leonidacollectibles_setup) lies over the menu while it is on. It is only loaded when it is needed.
	function parts.open_setup(how: string)
		if parts.setup == nil then
			local settings = {}
			for _, s in ipairs(SETTINGS) do
				settings[s.id] = s
			end
			parts.setup_lines = settings
			parts.setup = require("leonidacollectibles_setup")
			parts.setup.use({ set = set, settings = settings, L = L, F = F, Input = Input, alert = parts.alert, mouse = parts.mouse, say = wide.say, now = parts.preset_now, leave = function()
				parts.setup_over()
				log("setup: skipped")
			end, done = function(out: any, map: any, preset: string)
				local said, settings = {}, parts.setup_lines
				for id, v in pairs(out) do
					set[id] = v -- all of them first: some only mean something together
				end
				for id, v in pairs(out) do
					change(settings[id], 0, v)
					table.insert(said, id .. " " .. tostring(v))
				end
				table.sort(said)
				log("setup: " .. preset .. ", " .. table.concat(said, ", "))
				parts.setup_over()
				parts.pages_due, parts.veil_due = true, true
				parts.keep_settings()
				if map ~= nil then
					parts.only_on_map(map)
				end
			end })
		end
		parts.setup.open(how)
	end
	-- Which preset the mod is set to: what it stands for, and its subcategories on the map and no others. Nil: none, or something was changed since.
	function parts.preset_now(presets: { any }): number?
		for n, p in ipairs(presets) do
			local same, there = true, {}
			for id, v in pairs(p.set) do
				same = same and set[id] == v
			end
			for _, s in ipairs(shades) do
				if s.key == ALL then
					same = false
				elseif string.sub(s.key, 1, 5) == "list-" then
					there[s.cat.id] = true
				end
			end
			for _, line in ipairs(parts.last_time) do -- still to come back
				there[string.match(line, "^(%a+):") or ""] = true
			end
			for id in pairs(there) do
				same = same and table.find(p.map, id) ~= nil
			end
			for _, id in ipairs(p.map) do
				for _, s in ipairs(if same and not there[id] and by_id[id] ~= nil then by_id[id].spots else {}) do
					same = same and (s.nowhere or found[s[1] or s.id] == true) -- all collected: nothing of it is on the map
				end
			end
			if same then
				return n
			end
		end
		return nil
	end
	function parts.setup_over()
		if parts.setup_due ~= nil then
			parts.setup_due = nil
			parts.keep("setup", parts.SETUP)
		end
	end
	-- These subcategories are on the map, and no others.
	function parts.only_on_map(ids: { string })
		for i = #parts.last_time, 1, -1 do -- those that are still to come back
			if table.find(ids, (string.match(parts.last_time[i], "^(%a+):"))) == nil then
				table.remove(parts.last_time, i)
			end
		end
		for id in pairs(table.clone(parts.blank)) do
			parts.blank[id] = if table.find(ids, id) ~= nil then parts.blank[id] else nil
		end
		for _, s in ipairs(table.clone(shades)) do
			if string.sub(s.key, 1, 5) == "list-" and table.find(ids, s.cat.id) == nil then
				unshade(s.key)
			end
		end
		for _, id in ipairs(ids) do -- and those that were not there yet
			local cat, coming = by_id[id], false
			for _, line in ipairs(parts.last_time) do
				coming = coming or string.match(line, "^(%a+):") == id
			end
			if cat ~= nil and not coming and shade_index("list-" .. id) == nil then
				shade_list(cat, 1)
			end
		end
		remember()
	end
	-- An animal: its places on the map, and a route to one of them, or to the closest one. False: both taken away
	function parts.route_area(s: any, to: any): boolean
		if going(s) and (to == nil or to.x == s.x and to.y == s.y) then
			drop_target()
			unshade(s.id)
			return false
		end
		if to ~= nil and going(s) then
			drop_target() -- with its circle
		end
		parts.circles(s, to) -- to one of them: only its circle
		if to ~= nil then
			s.x, s.y, s.z = to.x, to.y, to.z
		else
			distance(s) -- its place is the closest one now
		end
		set_target(s)
		if not going(s) then -- the game did not take it
			unshade(s.id)
		end
		return true
	end
	local with: any = { setup = function(): any
			return if parts.setup ~= nil and parts.setup.on then parts.setup else nil
		end, setup_draw = function(...)
			parts.setup.draw(...)
		end, unwarn = parts.alert.close, menu_key = function(): string
			return parts.open_button()
		end, show_in = parts.show_in, show_entry = parts.show_entry, view = parts.view, goes = function(s: any): any -- the entries its page leads to: one for each row, false where there is none
			local out: { any } = {}
			for i, ids in ipairs(parts.needs.goes(s)) do
				local to: any = false
				for _, id in ipairs(ids or {}) do -- of several safes the first one that is left
					local o = parts.spot_of(id)
					if o ~= nil and (not to or found[to[1] or to.id] and not found[o[1] or o.id]) then
						to = o
					end
				end
				out[i] = if to and parts.line_of(to.cat) ~= nil then to else false
			end
			return out
		end, lives = function(s: any, job: any): boolean -- the animals with an area that reaches this place, some of them in a tick. True: all are in job.out
			local all = by_id.animal.spots
			for i = job.at, math.min(#all, job.at + 39) do
				local o: any = all[i]
				if o.areas ~= nil and parts.pack.edge(o.areas, s.x, s.y) <= 0 then
					table.insert(job.out, o)
				end
			end
			job.at += 40
			if job.at <= #all then
				return false
			end
			table.sort(job.out, function(a, b)
				return a.name < b.name
			end)
			return true
		end, mouse = parts.mouse, row_to = function(row: number)
			parts.go_to(row)
			parts.past_head(1)
		end, set = set, art = parts.art, linked = parts.linked, Input = Input, missions = parts.missions, missed = parts.missed, search = parts.search, PAGES = PAGES, lists = by_id,
		found = found, ticked = ticked, counts = parts.counts, read = parts.is_read, key = function(): string -- between two `: the wide menu draws the button itself
			return if Input.device() == "pad" then "`" .. Input.name("alt") .. "`" else Input.name("alt")
		end, binds = parts.binds, action = parts.line_action, set_to = parts.line_set, rgb = function(name: any): any
			return parts.colours.of(name)
		end, pad_name = parts.pad_name, others = function(s: any, again: any): (any, any)
			return parts.near.others(s, 9, again)
		end, here = function(): (number?, number?)
			if not share.has_pos then
				return nil, nil
			end
			return share.px, share.py
		end, close = function(cat: any, again: any): (any, any, any) -- what is close by in a list that is open
			if cat ~= near_cat then
				return parts.near.close(cat, 9, distance), nil, true
			end
			local best, around, done = parts.near.around(parts.extras.skip or {}, again)
			if not done then
				return best, around, false
			end
			local out = {}
			for n = 1, math.min(12, #around) do
				local c = around[n].cat
				out[n] = { name = L(c.short or c.name), icon = c.id, tint = parts.colours.of(set["colour_" .. c.id]), n = around[n].n }
			end
			return best, out
		end, version = function(): number -- another one after a tick by hand, and when other lists are on the map
			local n = parts.version
			for _, s in ipairs(shades) do
				n += 10000 * (if s.cat ~= nil then s.cat.total + 1 else 1)
			end
			return n
		end, gangs = function(): number
			return #parts.other_gangs()
		end, stats = parts.stats, needs = parts.needs, revealed = revealed, C = C, L = L, F = F, mask = parts.say, need = parts.need, warn = function(id: string): string?
			local why = parts.veil.warn(id)
			return if why ~= nil then L(why) else nil
		end, folds = parts.folds, capitals = capitals, distance = distance, where = where, nearest = nearest,
		can_map = can_map, on_map = on_map, by_set = function(on: boolean, cat: any)
			set[cat.id .. "_sets"] = on
			parts.keep_settings()
		end, going = going, set_target = set_target, drop_target = drop_target, build = build_list, mark = function(s: any): string? -- it is only made further down
			return parts.mark(s)
		end, sure_list = function(id: string): boolean
			return set.manual ~= true and (parts.SURE[id] or parts.SHUT[id]) == true
		end, locked = function(s: any): boolean
			return parts.locked(s)
		end, tracking = function(id: string): any
			return parts.tracking(id)
		end, pair = function(): boolean -- one of the two with the same code is collected, and neither is marked
			return parts.pair_n == 1 and parts.pair_of[1].left ~= nil
		end, doubt = function(s: any): any -- a note for its page, where the mod's mark is not certain
			return if s.cat.met and parts.family.unsure(s.id, found, ticked) then parts.family.NOTE else nil
		end, recorded = function(s: any): boolean
			return parts.recorded(s)
		end, icon = line_icon,
		ready = parts.hover.ready, line_row = parts.line_row, inner_row = parts.inner_row, fold = parts.fold, row = parts.row, tick = parts.tick,
		tried = function(): { string }? -- what the brake or the accelerator would do in the menu, when it was only tapped on the move
			local button, out = parts.tapped, {}
			parts.tapped = nil
			for _, action in ipairs(if button ~= nil then { "map", "teleport" } else {}) do
				if parts.binds.live[parts.binds.menu[action][2]] == button then
					table.insert(out, action)
				end
			end
			return if #out > 0 then out else nil
		end,
		rolling = function(): boolean
			return Input.device() == "pad" and parts.rolling == true
		end,
		parts = function(page: any): (number?, number?)
			return parts.whole.page(page)
		end,
		avg = parts.whole.avg, all = function(): boolean
			return parts.extras.all(set)
		end,
		overall = function(): (number?, number)
			return if share.overall ~= nil then share.overall / 100 else nil, parts.whole.part(PAGES)
		end,
		go = function(page: any, line: any)
			parts.turn(table.find(PAGES, page) or 1, true)
			line_i = if line ~= nil then table.find(PAGES[page_i].lines, line) or 1 else 1
		end,
		old = function(dt: number): boolean
			return update(screen, dt)
		end,
		state = function(): (number, number, any, any, number, number)
			return page_i, line_i, share.open_cat, list, spot_i, if parts.is_cars() then set.car_filter else filter
		end,
		words = parts.words.of, asking = function(): any
			return parts.asking
		end,
		cars = parts.cars, list = function(): any
			return list
		end,
		at = function(): string
			return parts.at
		end,
		to = function(where_to: string)
			parts.at = where_to
		end,
		open_line = function(): any
			return parts.open_line
		end,
		open = parts.fold_out,
		shut = parts.fold_in,
		line = function(i: number)
			line_i = i
		end,
		pick = function(i: number)
			spot_i = i
			parts.past_head(1)
		end,
		order = function(cat: any): string? -- what this subcategory is sorted by, or nil where there is nothing to choose
			if cat == nil or cat.fixed or cat == parts.search.cat or parts.cars.on(cat) then
				return nil
			end
			local all = parts.orders(cat)
			return if #all > 1 then parts.sort.name(if table.find(all, set.sort) ~= nil then set.sort else all[1], cat, L) else nil
		end,
		sort = function() -- the next order
			set.sort = parts.sorts[(table.find(parts.sorts, parts.how) or 1) % #parts.sorts + 1]
			parts.keep_settings()
			log("sorted by " .. set.sort)
			spot_i, parts.folds.last = 1, nil
			build_list()
			parts.sort_top = parts.sort_wait ~= nil
		end,
		sorting = function(pressed: boolean): boolean -- true: the list was put in order, and that is enough for this tick. A press goes first
			local cat = parts.sort_wait
			if cat == nil or cat ~= share.open_cat then
				parts.sort_wait, parts.sort_top = nil, nil
				return false
			end
			parts.listed = true -- the checks wait
			if not parts.sort.prepare(cat) or pressed then
				return false
			end
			local s: any, top = list[spot_i], parts.sort_top
			if top then
				spot_i, parts.folds.last = 1, nil
			end
			build_list()
			if not top and s ~= nil then
				spot_i = table.find(list, s) or spot_i
			end
			parts.sort_top = nil
			return true
		end,
		filter = function(i: number)
			if parts.is_cars() then
				parts.cars.filter(i)
			else
				filter = i
			end
			spot_i, parts.folds.last = 1, nil
			build_list()
		end,
		map = function(cat: any, view: number)
			if cat.kinds ~= nil then
				parts.map_kinds(cat)
				return
			end
			if not unshade("list-" .. cat.id) then
				unshade(ALL)
				shade_list(cat, view)
			end
			remember(cat.id)
		end,
		shown = function(id: string): boolean
			return shade_index("list-" .. id) ~= nil
		end,
		map_all = function(page: any)
			parts.map_all(page.name, parts.mappable(page))
		end,
		map_use = parts.map_use, clothes = parts.clothes, loading_text = function(): string
			return parts.loading_text()
		end, mapped = function(id: string): any -- is this list on the map? "some": a part of its kinds. nil: it can't be
			local cat = by_id[id]
			if cat == nil or not can_map(cat) then
				return nil
			end
			if cat.kinds ~= nil then
				return parts.group_on(cat)
			end
			return shade_index("list-" .. id) ~= nil
		end,
		page_mapped = function(page: any): any -- the same for a category: true: all that have something left, "some", false: none. nil: no list there can be
			local can, on, off = false, false, false
			local there: { [any]: boolean } = {} -- each list only once through those on the map
			for _, s in ipairs(shades) do
				if s.key == "list-" .. s.cat.id then
					there[s.cat] = true
				end
			end
			for _, l in ipairs(page.lines) do
				local line = by_id[l.cat or ""]
				for _, cat in ipairs(if line ~= nil and can_map(line) then parts.kinds_of(line) else {}) do
					can = true
					if there[cat] then
						on = true
					elseif cat.found < #cat.spots and (page.own_all or not cat.quiet) then
						off = true
					end
				end
			end
			if not can then
				return nil
			end
			return if not on then false elseif off then "some" else true
		end,
		all_mapped = function(page: any): boolean? -- nil: no list there that can be shown
			local cats = parts.mappable(page)
			for _, cat in ipairs(cats) do
				if not parts.due[cat.id] and shade_index("list-" .. cat.id) == nil then
					return false
				end
			end
			return if #cats > 0 then true else nil
		end,
		area = parts.route_area,
		areas = function(s: any): { any } -- the places of an animal, the closest first
			local out: { any } = {}
			local all = parts.pack.list(s.areas)
			for i = 1, #all, 4 do
				local one: any = { id = s.id, cat = s.cat, x = all[i], y = all[i + 1], z = all[i + 2], round = all[i + 3] }
				one.far_now = distance(one)
				out[#out + 1] = one
			end
			table.sort(out, function(a, b)
				return a.far_now < b.far_now
			end)
			return out
		end,
		touring = function(): boolean
			return share.target ~= nil or share.tour ~= nil
		end,
		show_code = function(s: any)
			revealed[s.id] = if revealed[s.id] then nil else true
		end,
		teleport = function(s: any): string? -- it is only made further down
			return parts.go_there(s)
		end,
		said = function(row: number): string?
			return parts.notice.foot(row)
		end,
		picture = function(id: string): (string?, number?, number?)
			local p = seen[id]
			if p == nil then
				local about = if PS5 then nil else parts.hover.own(id)
				local name, w, h = string.match(about or "", "^(%S+) (%d+) (%d+)$")
				p = if name ~= nil then { "leonidacollectibles_game/" .. name .. ".jpg", tonumber(w), tonumber(h) } else {}
				seen[id] = p
			end
			return p[1], p[2], p[3]
		end,
		split = parts.hover.split, no_set = parts.hover.no_set, unique = parts.hover.unique, also = parts.fishing.also,
		clue = function(id: string): (string, string)
			local _, clue, english = parts.hover.about(id)
			local hidden = parts.missions.neutral(id)
			if hidden ~= nil then
				return hidden, hidden
			end
			return parts.say(english, clue), english
		end,
		colour = function(id: string): any
			return parts.colours.of(set["colour_" .. id])
		end,
		title = function(page: any, short: boolean?): string
			local name = parts.pages.title(page.name)
			local tab = "Tab: " .. name -- a shorter word, where the language needs one
			return if short and L(tab) ~= tab then L(tab) else L(name)
		end,
		xbox = function(): boolean
			return share.glyphs_now == "xbox"
		end,
		page_icon = function(page: any): string
			return parts.PAGE_ICONS[page.name]
		end,
		pages_n = function(): number
			return parts.pages.n
		end }
	parts.cars.use({ lang = parts.language, set = set, found = found, linked = parts.linked, L = L, keep = parts.keep_settings, by_name = function(rows: any, cat: any)
		parts.sort.list(rows, cat, "name", L)
	end })
	with.odd = parts.proof.odd
	with.raw = parts.ticks.raw
	parts.counts.use(with)
	wide.use(with)
	next_page.next = true
	function screen._opened(self: any)
		local s, cards = parts.alert.about()
		s = s or parts.notice.about()
		opened(self)
		wide.reset()
		parts.warning.reset()
		if s ~= nil then
			parts.safe("show the entry", if s.what ~= nil then parts.show_missable else parts.show_entry, s, cards)
		elseif parts.setup_due ~= nil and wide.on() then
			parts.safe("setup", parts.open_setup, parts.setup_due)
		end
	end
	-- Why the menu can't be drawn, or nil.
	local function trouble(): string?
		if parts.off["wide keys"] or parts.off["wide page"] then
			return "error"
		elseif wide.on() then
			return nil
		elseif not parts.drawn_once then
			return "layer"
		end
		return if not wide.ready and #parts.lacks(vise) > 0 then "old" else "gone"
	end
	function screen.update(_self: any, dt: number): boolean
		share.news_age += dt
		local why = trouble()
		if parts.warning.tick(dt, why) then
			log("the menu can't be shown: " .. tostring(why))
			parts.no_layer = parts.no_layer or why == "layer" -- no message about the same
			report(true)
		end
		if why ~= nil then
			if parts.binds.listen.on ~= nil then
				parts.binds.listen.stop()
			end
			parts.hex.stop()
			if Input.pressed("back") then
				parts.off["wide keys"], parts.off["wide page"] = nil, nil -- the menu gets another try
				return false
			end
			return true
		end
		parts.alert.look(dt, if parts.at == "spot" then list[spot_i] else nil, wide.cards == true)
		return parts.safe("wide keys", wide.update, dt) ~= false
	end
	function screen.draw(_self: any, _top: boolean)
		if parts.new_words then -- all words are new: drawing them too is too much for one tick
			return
		elseif trouble() ~= nil then
			parts.warning.draw(parts.speak.short)
		else
			parts.safe("wide page", wide.show)
		end
	end
end

-- The pad shortcut is read through the game's own controls first, so every pad
-- the game sees works (DualSense and streamed pads too), then through VISE.
parts.GAME_BUTTONS = {
	R3 = { "INPUT_FRONTEND_RS", "INPUT_SCRIPT_RS", "INPUT_LOOK_BEHIND" },
	L3 = { "INPUT_FRONTEND_LS", "INPUT_SCRIPT_LS" },
	DPAD_UP = { "INPUT_SCRIPT_PAD_UP", "INPUT_FRONTEND_UP" },
	DPAD_LEFT = { "INPUT_SCRIPT_PAD_LEFT", "INPUT_FRONTEND_LEFT" },
	DPAD_RIGHT = { "INPUT_SCRIPT_PAD_RIGHT", "INPUT_FRONTEND_RIGHT" },
	DPAD_DOWN = { "INPUT_SCRIPT_PAD_DOWN", "INPUT_FRONTEND_DOWN" },
}
-- In a vehicle the game turns its menu controls off, so the D-pad is not "pressed" there.
-- The raw value of the same controls still moves, and the vehicle's own controls are tried too.
parts.VEHICLE_BUTTONS = {
	R3 = { "INPUT_VEH_LOOK_BEHIND" },
	L3 = { "INPUT_VEH_HORN" },
	-- the D-pad in a vehicle (found in game, build 1.0.2.1)
	DPAD_UP = { "INPUT_INTERACT_OPTION1" },
	DPAD_DOWN = { "INPUT_REVEAL_HUD", "INPUT_INTERACT_OPTION2" },
	DPAD_LEFT = { "INPUT_PLAYER_MENU" },
	DPAD_RIGHT = { "INPUT_DETONATE" },
}
-- Pressed while R3 is held but the second button is not seen: logged once each, to learn the names.
parts.PROBE = { "INPUT_VEH_SELECT_NEXT_WEAPON", "INPUT_VEH_SELECT_PREV_WEAPON", "INPUT_VEH_RADIO_WHEEL", "INPUT_VEH_NEXT_RADIO",
	"INPUT_VEH_PREV_RADIO", "INPUT_VEH_HEADLIGHT", "INPUT_VEH_CIN_CAM", "INPUT_VEH_DUCK", "INPUT_VEH_ROOF", "INPUT_VEH_HORN",
	"INPUT_VEH_HYDRAULICS_CONTROL_TOGGLE", "INPUT_VEH_TRANSFORM", "INPUT_VEH_SPECIAL", "INPUT_VEH_EXIT", "INPUT_PHONE",
	"INPUT_CELLPHONE_DOWN", "INPUT_CELLPHONE_UP", "INPUT_SELECT_WEAPON", "INPUT_WEAPON_WHEEL_NEXT", "INPUT_WEAPON_WHEEL_PREV",
	"INPUT_SELECT_NEXT_WEAPON", "INPUT_SELECT_PREV_WEAPON", "INPUT_CHARACTER_WHEEL", "INPUT_INTERACTION_MENU", "INPUT_DETONATE",
	"INPUT_CONTEXT", "INPUT_CONTEXT_SECONDARY", "INPUT_FRONTEND_DOWN", "INPUT_SCRIPT_PAD_DOWN" , "INPUT_VEH_ACCELERATE", "INPUT_VEH_BRAKE", "INPUT_VEH_HANDBRAKE", "INPUT_VEH_LOOK_LEFT", "INPUT_VEH_LOOK_RIGHT",
	"INPUT_VEH_AIM", "INPUT_VEH_ATTACK", "INPUT_VEH_ATTACK2", "INPUT_VEH_PASSENGER_AIM", "INPUT_VEH_PASSENGER_ATTACK", "INPUT_VEH_DROP_PROJECTILE",
	"INPUT_VEH_GRAPPLING_HOOK", "INPUT_VEH_SHUFFLE", "INPUT_VEH_PUSHBIKE_SPRINT", "INPUT_VEH_SUB_ASCEND", "INPUT_VEH_SUB_DESCEND",
	"INPUT_VEH_FLY_UNDERCARRIAGE", "INPUT_VEH_FLY_COUNTER", "INPUT_VEH_CAR_JUMP", "INPUT_VEH_ROCKET_BOOST", "INPUT_VEH_PARACHUTE",
	"INPUT_VEH_BIKE_WINGS", "INPUT_VEH_TRACTION_TOGGLE", "INPUT_VEH_MOUSE_CONTROL_OVERRIDE", "INPUT_VEH_SLOWMO_UP_ONLY",
	"INPUT_VEH_HOTWIRE_LEFT", "INPUT_VEH_HOTWIRE_RIGHT", "INPUT_VEH_STUNT_UD", "INPUT_VEH_CINEMATIC_UP_ONLY", "INPUT_VEH_CINEMATIC_DOWN_ONLY",
	"INPUT_VEH_SPECIAL_ABILITY_FRANKLIN", "INPUT_VEH_LOOK_BEHIND", "INPUT_LOOK_BEHIND", "INPUT_SCRIPT_RS", "INPUT_FRONTEND_RS",
	"INPUT_SCRIPT_PAD_UP", "INPUT_SCRIPT_PAD_LEFT", "INPUT_SCRIPT_PAD_RIGHT", "INPUT_FRONTEND_UP", "INPUT_FRONTEND_LEFT", "INPUT_FRONTEND_RIGHT",
	"INPUT_FRONTEND_ACCEPT", "INPUT_FRONTEND_CANCEL", "INPUT_FRONTEND_X", "INPUT_FRONTEND_Y", "INPUT_FRONTEND_PAUSE", "INPUT_FRONTEND_SELECT",
	"INPUT_SCRIPT_RUP", "INPUT_SCRIPT_RDOWN", "INPUT_SCRIPT_RLEFT", "INPUT_SCRIPT_RRIGHT", "INPUT_SCRIPT_LB", "INPUT_SCRIPT_RB", "INPUT_SCRIPT_SELECT",
	"INPUT_MAP_POI", "INPUT_MULTIPLAYER_INFO", "INPUT_SPECIAL_ABILITY", "INPUT_RADIO_WHEEL", "INPUT_ENTER", "INPUT_COVER", "INPUT_RELOAD" }
function parts.pair(id: any): { string }
	local two = PADS[id]
	if two == nil then
		two = parts.binds.listen.parts(id)
		for i, name in ipairs(two) do
			two[i] = if name == "RS" then "R3" elseif name == "LS" then "L3" else parts.binds.listen.button(name)
		end
		PADS[id] = two
	end
	return two
end
parts.VISE_NAME = { R3 = "RS", L3 = "LS" } -- what VISE calls the stick buttons
local said: { [string]: boolean } = {}
-- The PS5 version reads the controller itself, and only that: the game's own names for the buttons come a little
-- later there, so one press would count twice, and the stick you walk and steer with presses them too.
local function own_pad(): boolean
	return PS5 and (vise.input :: any).pad_connected()
end
local function pressed(name: string): boolean
	local ok, on = pcall(Draw.native_call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, vise.joaat(name))
	if ok and on == true then
		return true
	end
	if own_pad() then
		return false
	end
	local ok2, v = pcall(Draw.native_call, "PAD::GET_CONTROL_UNBOUND_NORMAL", "i32,u32->f32", 0, vise.joaat(name))
	return ok2 and type(v) == "number" and math.abs(v) > 0.5
end
local function held(button: string): boolean
	for _, list in ipairs(if own_pad() then {} else { parts.GAME_BUTTONS[button] or {}, parts.VEHICLE_BUTTONS[button] or {} }) do
		for _, name in ipairs(list) do
			if pressed(name) then
				if not said[name] then
					said[name] = true
					log(button .. " is read as " .. name)
				end
				return true
			end
		end
	end
	return vise.input.pad_is_down((parts.VISE_NAME[button] or button) :: any)
end
function parts.pad_down(name: string): boolean -- by the names of the settings
	if parts.buttons.sees then
		return vise.input.pad_is_down(parts.binds.listen.button(name) :: any) == true
	end
	return held(if name == "RS" then "R3" elseif name == "LS" then "L3" else parts.binds.listen.button(name))
end
local function probe()
	for _, name in ipairs(parts.PROBE) do
		if not said["probe " .. name] and pressed(name) then
			said["probe " .. name] = true
			log("with the stick held, the game also sees " .. name)
		end
	end
end

-- In a vehicle the game passes the D-pad on under other names (found in game, build 1.0.2.1). The menu
-- reads one name of each button and switches the others off; on foot it switches off all but walking.
parts.CAR_READ = { up = "INPUT_INTERACT_OPTION1", down = "INPUT_REVEAL_HUD",
	right = "INPUT_DETONATE", left = "INPUT_PLAYER_MENU", tab_left = "INPUT_VEH_AIM", tab_right = "INPUT_VEH_ATTACK",
	extra = "INPUT_LOOT" }
parts.CAR_BLOCK = { "INPUT_INTERACT_OPTION2", "INPUT_VEH_ROOF", "INPUT_VEH_GRAPPLING_HOOK", "INPUT_QUICK_USE_ITEM",
	"INPUT_VEH_SHUFFLE", "INPUT_VEH_DROP_PROJECTILE", "INPUT_PICKUP",
	"INPUT_VEH_HEADLIGHT", "INPUT_CONTEXT", "INPUT_TALK", "INPUT_VEH_PASSENGER_AIM", "INPUT_VEH_PASSENGER_ATTACK" }
parts.FOOT_BLOCK = { "INPUT_TOGGLE_HOLSTER", "INPUT_OPEN_WHEEL_MENU", "INPUT_OPEN_SATCHEL_MENU", "INPUT_SELECT_WEAPON",
	"INPUT_SELECT_NEXT_WEAPON", "INPUT_SELECT_PREV_WEAPON", "INPUT_WEAPON_WHEEL_NEXT", "INPUT_WEAPON_WHEEL_PREV",
	"INPUT_WEAPON_SPECIAL", "INPUT_WEAPON_SPECIAL_TWO", "INPUT_ATTACK", "INPUT_ATTACK2", "INPUT_AIM", "INPUT_MELEE_ATTACK",
	"INPUT_MELEE_ATTACK_LIGHT", "INPUT_MELEE_ATTACK_HEAVY", "INPUT_MELEE_ATTACK_ALTERNATE", "INPUT_MELEE_BLOCK", "INPUT_JUMP",
	"INPUT_SPRINT", "INPUT_DUCK", "INPUT_DIVE", "INPUT_COVER", "INPUT_RELOAD", "INPUT_ENTER", "INPUT_CONTEXT",
	"INPUT_CONTEXT_SECONDARY", "INPUT_TALK", "INPUT_PHONE", "INPUT_DETONATE", "INPUT_THROW_GRENADE", "INPUT_INTERACTION_MENU",
	"INPUT_CHARACTER_WHEEL", "INPUT_SPECIAL_ABILITY", "INPUT_LOOK_BEHIND", "INPUT_HUD_SPECIAL", "INPUT_MAP_POI",
	"INPUT_INTERACT_LOCKON", "INPUT_INTERACT_OPTION1", "INPUT_INTERACT_OPTION2", "INPUT_LOOT", "INPUT_PICKUP",
	"INPUT_QUICK_USE_ITEM", "INPUT_REVEAL_HUD", "INPUT_PLAYER_MENU", "INPUT_EMOTE_ACTION", "INPUT_EMOTE_GREET", "INPUT_WHISTLE",
	"INPUT_CAMERA_SWITCH", "INPUT_SWITCH_SHOULDER", "INPUT_NEXT_CAMERA", "INPUT_PHOTO_MODE" }
-- Off while letters are typed, because they are also W, A, S, D and the car's keys.
parts.walking = { "INPUT_MOVE_LR", "INPUT_MOVE_UD", "INPUT_MOVE_UP_ONLY", "INPUT_MOVE_DOWN_ONLY", "INPUT_MOVE_LEFT_ONLY", "INPUT_MOVE_RIGHT_ONLY",
	"INPUT_VEH_MOVE_LR", "INPUT_VEH_MOVE_UD", "INPUT_VEH_ACCELERATE", "INPUT_VEH_BRAKE", "INPUT_VEH_HANDBRAKE", "INPUT_VEH_EXIT", "INPUT_VEH_HORN" }
parts.wide_block = { "INPUT_NEXT_CAMERA", "INPUT_VEH_CIN_CAM", "INPUT_INTERACTION_MENU", "INPUT_MULTIPLAYER_INFO", "INPUT_CHARACTER_WHEEL", "INPUT_MAP_POI",
	"INPUT_MAP", "INPUT_FRONTEND_PAUSE_ALTERNATE", "INPUT_FRONTEND_SELECT", "INPUT_SCRIPT_SELECT", "INPUT_RELOAD", "INPUT_VEH_RADIO_WHEEL", "INPUT_VEH_DUCK" }
local driving = false
function parts.ask_units()
	local ok, metric = true, set.units == "metric"
	if set.units ~= "metric" and set.units ~= "imperial" then
		ok, metric = pcall(vise.native.call, "MISC::SHOULD_USE_METRIC_MEASUREMENTS", "->b")
	end
	if not parts.units_said then
		parts.units_said = true
		log("units: " .. (if set.units ~= "auto" then set.units elseif ok then "the game says " .. tostring(metric) else "the game says nothing, " .. tostring(metric)))
	end
	if ok and type(metric) == "boolean" and parts.units.set(metric) then
		log("distances in " .. (if metric then "metres" else "feet"))
	end
end
-- Does the vehicle move? From where the player is, a few times a second.
parts.rolling = false
function parts.roll(dt: number)
	parts.roll_age = (parts.roll_age or 0) + dt
	if not driving then
		parts.rolling, parts.roll_x = false, nil
	elseif parts.roll_age >= 0.2 then
		local ok, x, y = pcall(UI.hooks.player_pos)
		if ok and type(x) == "number" and type(y) == "number" then
			if parts.roll_x ~= nil then
				parts.rolling = math.sqrt((x - parts.roll_x) ^ 2 + (y - parts.roll_y) ^ 2) / parts.roll_age > 1.5
			end
			parts.roll_x, parts.roll_y = x, y
		end
		parts.roll_age = 0
	end
end
-- No shooting and no weapon taken out while the menu is open (the game also acts on buttons by names we
-- do not know). Weapon selection goes back on when the menu closes.
local weapons_held, weapons_said = false, false
share.weapons_held = weapons_held
local function hold_weapons(on: boolean)
	local ok_p, player = pcall(Draw.native_call, "PLAYER::PLAYER_ID", "->i32")
	if on and not driving and ok_p and type(player) == "number" then -- in a vehicle L1 is read, and the game would not let it through
		pcall(Draw.native_call, "PLAYER::DISABLE_PLAYER_FIRING", "i32,b->", player, true)
	end
	if on == share.weapons_held then
		return
	end
	share.weapons_held = on
	local ok, ped = pcall(Draw.native_call, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok then
		return
	end
	local done = pcall(Draw.native_call, if on then "WEAPON::_DISABLE_WEAPON_SELECTION_FOR_PED" else "WEAPON::_ENABLE_WEAPON_SELECTION_FOR_PED", "h->", ped)
	if not weapons_said then
		weapons_said = true
		local ok2, now = pcall(Draw.native_call, "WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED", "h->b", ped)
		log(string.format("weapons held while the menu is open: call %s, the game says %s", tostring(done), if ok2 then tostring(now) else "?"))
	end
end
local function block_list(list: { string })
	for _, name in ipairs(list) do
		pcall(Draw.native_call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, vise.joaat(name), false)
	end
end
-- A key of the menu is only that key: a controller button that comes with it, or just after it, does not count.
do
	local MENU_KEYS: { [string]: string } = { up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT", accept = "RETURN", back = "BACK", alt = "SPACE",
		extra = "F", tab_left = "Q", tab_right = "E" }
	parts.menu_keys = MENU_KEYS
	parts.buttons.use({ busy = UI.busy, Input = Input, call = vise.native.call, log = log, foot = parts.FOOT_BLOCK, car = parts.CAR_BLOCK, read = parts.CAR_READ, wide = parts.wide_block, probe = parts.PROBE })
	parts.use_keys()
	local poll, since = Input.poll, 1
	Input.poll = function(dt: number)
		since += dt
		local down: { [string]: boolean } = {}
		for action, key in pairs(MENU_KEYS) do
			local ok, on = pcall(vise.input.is_down, key)
			if ok and on == true then
				down[action], since = true, 0
			end
		end
		parts.buttons.typing = since < 0.3
		parts.buttons.poll(poll, dt)
		if parts.binds.listen.on ~= nil then
			table.clear(Input.state.pressed)
		end
		if since < 0.3 and Input.state.keyboard_on and Input.state.test == nil then
			for action in pairs(table.clone(Input.state.pressed)) do
				if not down[action] then
					Input.state.pressed[action] = nil
				end
			end
		end
	end
end
-- The kit hands its readers and its switch-off over once, on its first tick with the game: add to both.
do
	local hand_over = Input.use_game_controls
	local pushed: { [string]: number? } = {} -- since when
	Input.use_game_controls = function(readers: { [string]: () -> boolean }, block: (() -> ())?)
		for action, button in pairs({ map = "LT", teleport = "RT", show = "BACK", next = "RS", sets = "RS", reveal = "RS", code = "LS" }) do
			local read = function(): boolean
				local ok, on = pcall(vise.input.pad_is_down, button :: any)
				if button == "LT" or button == "RT" then
					local since, now = pushed[button], vise.perf.now_ms()
					pushed[button] = if not (ok and on == true) then nil elseif parts.rolling then since or now else 0
					if parts.rolling then -- the brake and the accelerator. Only a tap is meant for the menu: who drives holds them longer
						if pushed[button] == nil and since ~= nil and now - since < 350 then
							parts.tapped = button
						end
						return false
					end
				end
				return ok and on == true
			end
			readers[action] = read
		end
		for action, name in pairs(parts.CAR_READ) do
			local own = readers[action]
			if own ~= nil then
				local both = function(): boolean
					if own() then
						return true
					end
					if not driving or own_pad() or action == "down" and parts.same_press then
						return false
					end
					local on = pressed(name)
					if on and not said["car " .. action] then
						said["car " .. action] = true
						log("in a vehicle, " .. action .. " is read as " .. name)
					end
					return on
				end
				readers[action] = both
				for raw, a in pairs({ DPAD_UP = "up", DPAD_DOWN = "down", DPAD_LEFT = "left", DPAD_RIGHT = "right" }) do
					if a == action then
						readers["raw:" .. raw] = both
					end
				end
			end
		end
		local real: { [string]: any } = { X = readers.alt, Y = readers.extra, LT = readers.map, RT = readers.teleport, View = readers.show, LS = readers.code, RS = readers.next }
		for action, ids in pairs(parts.binds.menu) do
			readers[action] = function(): boolean
				local button = parts.binds.live[ids[2]]
				if real[button] ~= nil and real[button]() then
					return true
				end
				return (button == "X" or button == "Y") and vise.input.pad_is_down(button :: any) == true
			end
		end
		if not PS5 then
			parts.buttons.gate(readers, function(action: string): string?
				local ids = parts.binds.menu[action]
				return if ids ~= nil then parts.binds.live[ids[2]] else nil
			end)
		end
		if PS5 then
			for action, read in pairs(table.clone(readers)) do
				readers[action] = function(): boolean
					return not own_pad() and read()
				end
			end
		end
		log("controls: the D-pad in vehicles and the on-foot switch-off are in")
		hand_over(readers, function()
			if block ~= nil then
				block()
			end
			if PS5 then
				block_list(if driving then parts.CAR_BLOCK else parts.FOOT_BLOCK)
			else
				parts.buttons.block() -- all of them, in every group
			end
			if parts.wide.on() then
				if PS5 then
					block_list(parts.wide_block)
				end
				if parts.mouse.live then
					for _, name in ipairs({ "INPUT_LOOK_LR", "INPUT_LOOK_UD", "INPUT_ATTACK", "INPUT_AIM" }) do
						for _, group in ipairs({ 0, 2 }) do
							pcall(Draw.native_call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", group, vise.joaat(name), false)
						end
					end
				end
				if driving then
					block_list({ "INPUT_VEH_HORN" })
					if not parts.rolling then
						block_list({ "INPUT_VEH_ACCELERATE", "INPUT_VEH_BRAKE" })
					end
				end
			end
			if parts.search.by_keyboard() then
				block_list(parts.walking)
			end
			hold_weapons(true)
			if driving and not parts.buttons.sees then -- R3 reaches the game as "look behind" there: the shortcut must still close the menu
				pcall(Draw.native_call, "PAD::ENABLE_CONTROL_ACTION", "i32,u32,b->", 0, vise.joaat("INPUT_LOOK_BEHIND"), true)
				if held("R3") or parts.same_press then -- and so must the second button of the shortcut
					local name = if set.pad == "sticks" then "INPUT_VEH_HORN" else "INPUT_INTERACT_OPTION2"
					pcall(Draw.native_call, "PAD::ENABLE_CONTROL_ACTION", "i32,u32,b->", 0, vise.joaat(name), true)
				end
			end
		end)
	end
end

local combo_was = false
-- A handle is a 16-byte string in VISE (a number in the PS5 version); all zero means none.
local function real_handle(h: any): boolean
	if type(h) == "number" then
		return h > 0
	end
	return type(h) == "string" and #h == 16 and h ~= string.rep("\0", 16)
end
local function in_vehicle(): boolean
	local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not real_handle(ped) then
		return false
	end
	local ok2, veh = pcall(vise.native.call, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
	if not ok2 and not said["car check"] then
		said["car check"] = true
		log("the vehicle check failed: " .. tostring(veh))
	end
	return ok2 and real_handle(veh)
end
parts.drive_check = 0
local function pad_shortcut(dt: number)
	if parts.search.by_keyboard() or parts.binds.listen.on ~= nil then
		return -- letters are buttons for the game: C is R3, S is down
	end
	parts.drive_check -= dt
	if parts.drive_check <= 0 then
		parts.drive_check = 0.5
		local now = in_vehicle()
		if now ~= driving then
			driving = now
			log(if now then "in a vehicle" .. (if (vise.input :: any).pad_connected ~= nil and (vise.input :: any).pad_connected() then ", the controller is seen by VISE" else ", VISE sees no controller") else "on foot")
		end
	end
	local state: { [string]: boolean } = {} -- each button is read once
	if not PS5 then
		parts.buttons.after(UI.busy(), parts.menu_keys)
	end
	local function both(id: string, learn: boolean): boolean
		for i, b in ipairs(parts.pair(id)) do
			if state[b] == nil then
				state[b] = held(b)
			end
			if not state[b] then
				if i > 1 and learn then
					probe()
				end
				return false
			end
		end
		return true
	end
	local down = both(set.pad, true)
	if down and not combo_was then
		Input.set_device("pad")
		if PS5 or not parts.alert.pressed("pad") then
			UI.toggle_open(screen)
		end
	end
	if parts.alert.press() == "pad" then
		parts.alert.tick(dt, down)
	end
	-- In a vehicle the game passes D-pad down on under one name when it is pressed, and under another for a moment when
	-- it is let go: until the stick is let go as well, that is the same press.
	local live = parts.binds.live
	local cards = live.hover_pad ~= "off" and not down and both(live.hover_pad, false)
	if cards and not parts.cards_was and not UI.busy() then
		set.hover = not set.hover
		parts.keep_settings()
		UI.notify(L(if set.hover then "Marker cards on the map are on." else "Marker cards on the map are off."), { title = "Leonida Collectibles" })
	end
	parts.cards_was = cards
	combo_was = down or combo_was and driving and state[parts.pair(set.pad)[1]] == true
	parts.same_press = combo_was or parts.same_press and driving and held("DPAD_DOWN") -- nor does it move the selection
	local closest = live.near_pad ~= "off" and not down and both(live.near_pad, false)
	if live.near_pad ~= "off" and live.near_pad ~= "sticks" then
		-- The game can take running forward for "up", and the stick is pressed to look behind: up has to come second.
		local pair = parts.pair(live.near_pad)
		if not state[pair[1]] then
			parts.armed = false
		elseif down then
			parts.armed = nil -- this press was for the menu: the stick has to be let go first
		elseif parts.armed == false and state[pair[2]] == false then
			parts.armed = true
		end
		closest = closest and parts.armed == true
	end
	for _, id in ipairs({ set.pad, live.near_pad, live.hover_pad }) do
		local two = parts.pair(id)
		if parts.buttons.sees and not screen.is_open and two[2] ~= nil and string.sub(two[2], 1, 4) == "DPAD" and state[two[1]] then
			parts.buttons.block_cross()
			break
		end
	end
	-- D-pad up is also the game's phone button: off from the stick's press until both are let go.
	for _, id in ipairs({ set.pad, live.near_pad }) do
		local pair = parts.pair(id)
		if pair ~= nil and pair[2] == "DPAD_UP" then
			if state[pair[1]] then
				parts.no_phone = true
			elseif parts.no_phone and not held(pair[2]) then
				parts.no_phone = false
			end
			if parts.no_phone then
				block_list({ "INPUT_PHONE" })
			end
			break
		end
	end
	if closest and not parts.combo_was and not UI.busy() then
		parts.go_closest()
		if driving and parts.pair(live.near_pad)[2] == "DPAD_DOWN" then
			parts.armed = nil -- see above
		end
	end
	parts.combo_was = closest
end
share.C, share.screen, share.build_list, share.take_imports, share.hold_weapons, share.pad_shortcut = C, screen, build_list, take_imports, hold_weapons, pad_shortcut
end
return once
