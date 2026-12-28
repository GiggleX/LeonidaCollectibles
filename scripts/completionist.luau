--!nonstrict
-- Leonida Collectibles: CompletionistVI 1.6.0 by bigFloofster (MIT) with hover cards on the map, a filter row of its own
-- and item by item ticks for hoops and doubloons. Made by tools/build_mod.py.
-- CompletionistVI: the game's Progress pages in one menu. Pick a spot and the
-- game sets it as your destination, with its own pin and route. Needs VISE 0.6.0 or newer.
--
-- Open: F3, or R3 + D-pad down. Both can be changed on the Settings page.
-- The PS5 version runs this same file (ps5/mod).

-- The start is spread over many ticks: VISE allows 120,000 steps in one go (tools/stages.py).
local host: any = {}
local function start()
local UI = require("ui_kit")
local GameUI = require("game_ui")
vise.wait(0)
local DATA = require("completionist_data")
local EXTRA = require("completionist_extra")
local ACTIVITIES = require("completionist_activities")
local MORE = require("completionist_more")
vise.wait(0)
local ANIMALS = require("completionist_animals")
local LISTS = require("completionist_lists")
vise.wait(0)
local PINS: any = require("completionist_pins")
local LOOK: any = require("completionist_look")
local PAGES: { any } = require("completionist_lines")
-- Luau allows 200 names at the top of a file: what came later shares this one.
vise.wait(0)
local parts: any = { trophies = require("completionist_trophies"), session = require("completionist_session"),
	search = require("completionist_search"), box = require("completionist_box"),
	sort = require("completionist_sort"), hover = require("completionist_hover"), free = require("completionist_free"), codes = require("completionist_codes"), marks = require("completionist_marks"), sets = require("completionist_sets"), saves = require("completionist_saves"),
	colours = require("completionist_colours"), places = require("completionist_places"), added = require("completionist_added"), missed = require("completionist_missed"), notice = require("completionist_notice"),
	clothes = require("completionist_clothes"), pages = require("completionist_pages"),
	linked = require("completionist_linked"), whole = require("completionist_whole"), missions = require("completionist_missions"),
	wide = require("completionist_wide"), extras = require("completionist_extras"), buttons = require("completionist_buttons"), mouse = require("completionist_mouse"), counts = require("completionist_counts"), binds = require("completionist_binds"), near = require("completionist_near"), world = require("completionist_world"), proof = require("completionist_proof"), check = require("completionist_check"), needs = require("completionist_jobs"), teleport = require("completionist_teleport"), folds = require("completionist_folds"), cars = require("completionist_vehicles"), stats = require("completionist_stats"), art = require("completionist_art") }
vise.wait(0)
for _, name in ipairs({ "codes", "marks", "places" }) do
	local box = parts[name]
	parts[name], box[1] = box[1], nil
end
local Draw, Input = UI.draw, UI.input

local ARRIVE = 12 -- metres
local VERSION = "1.6.0"

-- Other languages -------------------------------------------------------------------
-- Letters the menu's font lacks are written plainly (the font has é, ñ, ü but not á, ș, ț...).
local PLAIN: { [string]: string } = { ["á"] = "a", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["Á"] = "A", ["É"] = "E", ["Í"] = "I",
	["Ó"] = "O", ["Ú"] = "U", ["Ñ"] = "N", ["¿"] = "", ["¡"] = "", ["ă"] = "a", ["â"] = "a", ["î"] = "i", ["ș"] = "s", ["ț"] = "t",
	["ß"] = "ss", ["Ä"] = "Ae", ["Ö"] = "Oe", ["Ü"] = "Ue",
	["ã"] = "a", ["õ"] = "o", ["ê"] = "e", ["ô"] = "o", ["Ã"] = "A", ["Õ"] = "O", ["Ê"] = "E", ["Ô"] = "O",
	["ş"] = "s", ["ţ"] = "t", ["Ă"] = "A", ["Â"] = "A", ["Î"] = "I", ["Ș"] = "S", ["Ț"] = "T", ["Ş"] = "S", ["Ţ"] = "T" }
local function fold(s: string): string
	return (string.gsub(s, "[\xC2-\xDF][\x80-\xBF]", PLAIN)) -- a letter that is not in PLAIN stays
end
-- The same for a title in capitals: string.upper leaves ä, ö, ü and ç small, and the font has no big ones.
local function capitals(s: string): string
	return string.upper((string.gsub(s, "\xC3[\xA4\xA7\xB6\xBC]", { ["ä"] = "ae", ["ç"] = "c", ["ö"] = "oe", ["ü"] = "ue" })))
end
local words: { [string]: string }? = nil
local function use_language(id: string)
	-- Only the language in use is loaded, and folded where it is.
	local t: { [string]: string }? = if id == "es" then require("completionist_lang_es")
		elseif id == "ro" then require("completionist_lang_ro")
		elseif id == "de" then require("completionist_lang_de")
		elseif id == "pt" then require("completionist_lang_pt") else nil
	if t ~= nil then
		local done = 0
		for k, v in pairs(t) do
			done += 1
			if host.tick == nil and done % 400 == 0 then -- at the start: a language is up to 2,500 texts
				vise.wait(0)
			end
			t[k] = fold(v)
		end
	end
	words = t
end
-- The menu's text in the language picked. English text that has no translation stays.
local function L(s: string): string
	local w = words
	if w == nil then
		return s
	end
	local found = w[s]
	if found ~= nil then
		return found
	end
	local head, rest = string.match(s, "^(%a+: )(.+)$") -- "Set: ...", "Challenge: ..."
	if head ~= nil and w[head] ~= nil then
		return w[head] .. rest
	end
	return s
end
local function F(text: string, ...: any): string
	return string.format(L(text), ...)
end

type Spot = { cat: any, id: string, x: number, y: number, z: number, name: string, dist: number,
	key: number?, stat: { number }?, both: boolean?, burnt: string?, note: string?, left: string?,
	code: string?, areas: { number }?,
	names: { number }?, nowhere: boolean?, kept: boolean? } -- names: what the game calls it; nowhere: no known place; areas: x, y, z, radius for each place an animal lives

local function log(s: string)
	vise.log("completionist: " .. s)
end

-- Settings ----------------------------------------------------------------------
-- Each: what it is called, its choices (value, text) and what it does.

local PADS: { [string]: { string } } = {
	down = { "R3", "DPAD_DOWN" }, up = { "R3", "DPAD_UP" }, left = { "R3", "DPAD_LEFT" }, right = { "R3", "DPAD_RIGHT" }, sticks = { "L3", "R3" },
}
local SETTINGS: { any } = {
	{ id = "key", name = "Keyboard Shortcut", start = "F3", hint = "The key that opens and closes this menu.",
		choices = { { "F3", "F3" }, { "F7", "F7" }, { "HOME", "Home" }, { "END", "End" } } },
	{ id = "pad", name = "Controller Shortcut", start = "down", hint = "Opens and closes this menu. Hold the stick in, then press the second button.",
		choices = { { "down", "R3 + Down" }, { "up", "R3 + Up" }, { "left", "R3 + Left" }, { "right", "R3 + Right" }, { "sticks", "L3 + R3" } } },
	{ id = "near_key", name = "Nearest: Keyboard", start = "off", hint = "A key that sends you to the closest spot still to find: of your lists on the map, or else of all that counts for 100%. Press it again for the next one.",
		choices = { { "off", "Off" }, { "F3", "F3" }, { "F7", "F7" }, { "HOME", "Home" }, { "END", "End" } } },
	{ id = "near_pad", name = "Nearest: Controller", start = "up", hint = "Sends you to the closest spot still to find, with this menu closed: of your lists on the map, or else of all that counts for 100%. Press it again for the next one.",
		choices = { { "off", "Off" }, { "down", "R3 + Down" }, { "up", "R3 + Up" }, { "left", "R3 + Left" }, { "right", "R3 + Right" }, { "sticks", "L3 + R3" } } },
	{ id = "hint", name = "Hint Area", start = 0, choices = { -- how far the circle reaches; 0: none
		{ 150, "150 m", "Hidden things only get a wide circle to search. Stuck? Press right on a spot in its list to see exactly where it is." },
		{ 100, "100 m", "Hidden things only get a circle to search. Stuck? Press right on a spot in its list to see exactly where it is." },
		{ 50, "50 m", "Hidden things only get a small circle to search. Stuck? Press right on a spot in its list to see exactly where it is." },
		{ 25, "25 m", "Hidden things only get a small circle to search. Stuck? Press right on a spot in its list to see exactly where it is." },
		{ 10, "10 m", "Hidden things only get a small circle to search. Stuck? Press right on a spot in its list to see exactly where it is." },
		{ 5, "5 m", "Hidden things only get a small circle to search. Stuck? Press right on a spot in its list to see exactly where it is." },
		{ 0, "Exact spot", "Routes and distances lead to the exact spot." } } },
	{ id = "reach", name = "Nearby on Minimap", start = 100, hint = "Collectibles you have not found yet show on the minimap, and on the map, when you are this close. Short: you still do the searching.",
		choices = { { 0, "Off" }, { 10, "10 m" }, { 25, "25 m" }, { 50, "50 m" }, { 100, "100 m" }, { 200, "200 m" }, { 300, "300 m" } } },
	{ id = "say", name = "Nearby Messages", start = true, choices = { { true, "On", "A message too, when one of them comes on the minimap." }, { false, "Off", "Only the minimap, no messages." } } },
	{ id = "manual", name = "Manual Ticks", start = false, choices = { { false, "Where needed", "Entries that surely tick themselves can't be ticked by hand: a wrong tick would hide what is still missing. If one of them doesn't tick, please send a report: Report a Problem, further down. Ticks you already made stay." },
		{ true, "Everything", "Every entry can be ticked by hand, also those that tick themselves." } } },
	{ id = "missables", name = "Missables", start = true, choices = { { true, "On", "The Missables page, and messages before something closes for good." },
		{ false, "Off", "No page and no messages. The mod still follows them, so all is up to date when you turn this on again." } } },
	{ id = "warn", name = "Missables: Warning", start = 3, hint = "A message when something you do not have yet is about to close for good: this many story missions ahead, and again when that mission is next.",
		choices = { { 0, "Off" }, { 1, "1 mission" }, { 2, "2 missions" }, { 3, "3 missions" }, { 5, "5 missions" }, { 8, "8 missions" } } },
	{ id = "later", name = "Missables: Later Chapters", start = false, choices = { { false, "Hidden", "The Missables page only shows chapters you have reached." },
		{ true, "Shown", "The Missables page shows every chapter. This gives away parts of the story." } } },
	{ id = "complete", name = "Completionist Mode", start = true, hint = "Counts everything there is, in gold. Off: only what 100% needs, in green.", choices = { { true, "On" }, { false, "Off" } } },
	{ id = "hide_extras", name = "Hide Extras", start = false, hint = "Hides the lists that 100% doesn't need. Only works with Completionist Mode off.", choices = { { false, "Off" }, { true, "On" } } },
	{ id = "story", name = "Story & Tasks", start = false, choices = { { false, "Hidden", "Nothing about the story's missions and the optional tasks is shown, not even how many there are." },
		{ true, "Shown", "The story's missions and the optional tasks have their own lists and count on the pages." } } },
	{ id = "updates", name = "Update Notice", start = true, choices = { { true, "On", "The mouse add-on looks on GitHub for a newer version when the game starts and every 30 minutes, and a message tells you. Nothing about you is sent." },
		{ false, "Off", "Nothing looks for newer versions." } } },
	{ id = "titles", name = "Mission Spoilers", start = false, choices = { { false, "Hidden", "Missions you have not done yet show no name and no description. You can still show them one at a time." },
		{ true, "Shown", "Every mission shows its name and description. This gives away parts of the story." } } },
	{ id = "scale", name = "UI Scale", start = 100, hint = "How large the wide menu and the hover cards are. Never larger than the screen.",
		choices = { { 75, "75%" }, { 100, "100%" }, { 125, "125%" } } },
	{ id = "sort", name = "Sort Lists", start = "near", hint = "The order of the entries in a list. By group: sets and decks, where a list has them.",
		choices = { { "near", "Closest" }, { "name", "Name" }, { "group", "Group" } } },
	{ id = "teleport", name = "Teleport", start = false, choices = { { false, "Off", "No teleport anywhere in this menu." },
		{ true, "On", "A key in the lists takes you to the picked entry at once. Not during missions." } } },
	{ id = "go_on", name = "Auto Next Destination", start = true, choices = {
		{ true, "On", "When you find the spot you were sent to, the closest one of the same kind becomes your new destination." },
		{ false, "Off", "When you find the spot you were sent to, the route ends. You pick the next one yourself." } } },
	{ id = "tour", name = "Tour Length", start = 10, hint = "A tour leads you past the closest spots of one kind, one after the other. This is how many stops it has.",
		choices = { { 5, "5 stops" }, { 10, "10 stops" }, { 15, "15 stops" }, { 20, "20 stops" } } },
	{ id = "shown", name = "Spots on the Map", start = 999, hint = "\"Show on map\" in a list draws its spots on the game's map. This is how many of those still to find, the closest first. Found and All show every one.",
		choices = { { 12, "12 spots" }, { 24, "24 spots" }, { 48, "48 spots" }, { 999, "All of them" } } },
	{ id = "rows", name = "Lists Show In", start = "both", choices = {
		{ "story", "Story row", "Your lists show on the map as it opens, in the game's Story row." },
		{ "both", "Story + own row", "A Collectibles row too, with an entry for each list. If the map flickers, go back to Story row." },
		{ "own", "Own row only", "On trial: your lists only show in a Collectibles row of the map. If the map flickers, go back to Story row." } } },
	{ id = "icons", name = "Collectibles on Map", start = true, hint = "Your lists on the big map. A key turns them on and off there. The minimap keeps them.",
		choices = { { true, "On" }, { false, "Off" } } },
	{ id = "icons_key", name = "Collectibles on Map: Key", start = "J", hint = "Hides and shows your lists while the map is open.",
		choices = { { "J", "J" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "off", "Off" } } },
	{ id = "hover", name = "Hover Cards", start = true, hint = "On the map, the icon under the cursor shows its picture and clue.",
		choices = { { true, "On" }, { false, "Off" } } },
	{ id = "hover_key", name = "Hover Cards: Keyboard", start = "H", hint = "Turns the hover cards on and off while the map is open.",
		choices = { { "H", "H" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "F7", "F7" }, { "off", "Off" } } },
	{ id = "mark_key", name = "Hover Cards: Tick Key", start = "Y", hint = "Ticks what the card shows, or takes the tick away. It asks once more.",
		choices = { { "Y", "Y" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "T", "T" }, { "off", "Off" } } },
	{ id = "hover_pad", name = "Hover Cards: Controller", start = "right", hint = "Turns the hover cards on and off while the map is closed.",
		choices = { { "right", "R3 + Right" }, { "left", "R3 + Left" }, { "off", "Off" } } },
	{ id = "map_pad", name = "Tick on the Map: Controller", start = true, hint = "On the open map: press it to tick what the card shows, press again to confirm. Hold it: hover cards on and off.",
		choices = { { true, "Y" }, { "X", "X" }, { "LS", "LS" }, { "RS", "RS" }, { false, "Off" } } },
	{ id = "icons_pad", name = "Collectibles on Map: Controller", start = "sticks", hint = "Hides and shows your lists while the map is open. The game's own icons stay.",
		choices = { { "sticks", "L3 + R3" }, { "LS", "LS" }, { "RS", "RS" }, { "off", "Off" } } },
	{ id = "size", name = "Circle Size", start = 60, hint = "How far the circles of tours and \"Show on map\" reach around a spot. The hint area has its own size.",
		choices = { { 0, "Off", "Only the icons, no circles around them. The hint area has its own size." }, { 30, "30 m" }, { 60, "60 m" }, { 100, "100 m" }, { 150, "150 m" } } },
	{ id = "box", name = "Progress Box", start = "off", hint = "A small box on the screen: your percentage, and the count of the list you are busy with. It hides in cutscenes.",
		choices = { { "off", "Off" }, { "top", "Top" }, { "top_left", "Top left" }, { "top_right", "Top right" }, { "bottom_right", "Bottom right" } } },
	{ id = "order", name = "Sort Pages", start = "plain", hint = "The order of the lines on a page. Finished ones go last when the closest to done come first.",
		choices = { { "plain", "Standard" }, { "done", "Closest to done" }, { "name", "Name" } } },
	{ id = "theme", name = "Theme", start = "vice", hint = "The colours of this menu.", choices = LOOK.choices },
	{ id = "glyphs", name = "Button Names", start = "auto", hint = "The names of the controller buttons in this menu.",
		choices = { { "auto", "Automatic", "PlayStation names when the controller is not an Xbox one (VISE only sees Xbox ones)." },
			{ "ps", "PlayStation" }, { "xbox", "Xbox" } } },
	{ id = "lang", name = "Language", start = "auto", hint = "The language of this menu. Names from the game stay in English.",
		choices = { { "auto", "Automatic (game language)" }, { "en", "English" }, { "es", "Español" }, { "ro", fold("Română") }, { "de", "Deutsch" }, { "pt", fold("Português (BR)") } } },
}
do
	local ids = {}
	for id in pairs(parts.colours.start) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		table.insert(SETTINGS, { id = "colour_" .. id, name = id, start = parts.colours.start[id], list = id, choices = parts.colours.choices,
			hint = "The colour of this list's icons on the map. Found ones stay grey." })
	end
end
parts.binds.add(SETTINGS)
local PS5 = (vise :: any).platform == "ps5"
if PS5 then
	for i = #SETTINGS, 1, -1 do -- what the PS5 version can not do
		if SETTINGS[i].id == "scale" or SETTINGS[i].id == "teleport" then
			table.remove(SETTINGS, i)
		end
	end
	table.remove(SETTINGS, 3) -- no keyboard
	table.remove(SETTINGS, 1)
	Input.set_device("pad")
end
local set: { [string]: any } = {}
parts.keys_there, parts.keys_file = pcall(require, "completionist_keys")
function parts.read_settings(saved: any)
	for _, s in ipairs(SETTINGS) do
		set[s.id] = s.start
		local v = if type(saved) == "table" then saved[s.id] else nil
		for _, c in ipairs(s.choices) do
			if c[1] == v then
				set[s.id] = v
			end
		end
		if v ~= nil and set[s.id] ~= v and parts.binds.own(s.id) then
			local own = parts.binds.listen.read(s.id, v, parts.binds.in_menu(s.id))
			if own ~= nil then
				set[s.id] = own
			elseif parts.binds.listen.VODKA[v] then -- it was allowed before: back to the start, and the player is told
				parts.moved = parts.moved or {}
				table.insert(parts.moved, v)
				log("keybinds: " .. s.id .. " was " .. v .. ", which VODKA uses itself: " .. tostring(s.start) .. " again")
			end
		end
	end
	if not PS5 then -- lib/completionist_keys.luau: what is new in it counts
		local new, now = parts.binds.listen.file(parts.keys_there, parts.keys_file, parts.binds.names(), if type(saved) == "table" then saved.file_keys else nil, parts.binds.in_menu)
		set.file_keys = now
		for id, value in pairs(new) do
			set[id] = value
			log("keybinds: from the file: " .. id .. " " .. tostring(value))
		end
		for _, what in ipairs(parts.binds.listen.trouble) do
			log("keybinds: not used from the file: " .. what)
		end
	end
	if type(saved) ~= "table" or saved.circles ~= 1 then
		set.size = 0
	end
	set.circles = 1
	set.pages = if type(saved) == "table" and type(saved.pages) == "string" then saved.pages else nil
	set.stores = if type(saved) == "table" then saved.stores else nil
	if type(saved) ~= "table" or saved.row_back ~= 1 then
		set.rows = "both"
	end
	set.row_back = 1
	set.card_sets = not (type(saved) == "table" and saved.card_sets == false) -- trading cards under their sets
	for _, id in ipairs(parts.folds.ids) do
		set[id .. "_sets"] = not (type(saved) == "table" and saved[id .. "_sets"] == false)
	end
	parts.cars.load(saved, set)
	set.sort = if type(saved) == "table" and type(saved.sort) == "string" then saved.sort else "near" -- of the open list
	if type(saved) == "table" and saved.alert == 0 then -- before 1.3.0: no messages
		set.say = false
	end
end
function parts.apply_settings()
	use_language(if set.lang ~= "auto" then set.lang else parts.game_lang or "en") -- the game is asked on the first ticks
	LOOK.use(set.theme)
	PINS.rows(set.rows)
	for id in pairs(parts.colours.start) do
		PINS.colour(id, parts.colours.rgb[set["colour_" .. id]])
	end
end
parts.read_settings(vise.storage.get("settings"))
parts.apply_settings()

-- The language of the menu. auto: the game's, if there are texts in it, else English.
function parts.language(): string
	return if set.lang ~= "auto" then set.lang else parts.game_lang or "en"
end
parts.lang_tries = 0
function parts.find_language()
	if parts.game_lang ~= nil then
		return
	end
	parts.lang_tries += 1
	local ok, n = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
	local known = ok and type(n) == "number"
	if known or parts.lang_tries > 60 then
		parts.game_lang = if known then (({ [2] = "de", [4] = "es", [5] = "pt", [11] = "es" }) :: any)[n] or "en" else "en"
		log("the game's language: " .. tostring(n) .. ", texts in " .. parts.game_lang)
		if set.lang == "auto" then
			use_language(parts.game_lang)
		end
	end
end

local function choice(s: any): number
	for i, c in ipairs(s.choices) do
		if c[1] == set[s.id] then
			return i
		end
	end
	return 1
end

-- PlayStation or Xbox names for the buttons (the PS5 version always has PlayStation ones).
local PS_NAMES = { accept = "\u{D7}", back = "O", alt = "Square", extra = "Triangle", tab_left = "L1", tab_right = "R1",
	map = "L2", show = "Share", next = "R3", sets = "R3", reveal = "R3", code = "L3", teleport = "R2" }
local XBOX_NAMES = { accept = "A", back = "B", alt = "X", extra = "Y", tab_left = "LB", tab_right = "RB",
	map = "LT", show = "View", next = "RS", sets = "RS", reveal = "RS", code = "LS", teleport = "RT" }
-- The wide menu's own keys. Their controller buttons are read further down, with the others.
parts.more_keys = { sets = "G", map = "M", show = "V", next = "N", reveal = "R", code = "C", copy = "L", teleport = "T" }
for action, key in pairs(parts.more_keys) do
	Input.bind(action, { key }, {}, key, "")
end
local glyphs_now: string? = nil
local function use_glyphs()
	local want = set.glyphs or "auto"
	if PS5 then
		want = "ps"
	elseif want == "auto" then
		local ok, xbox = pcall(function()
			return (vise.input :: any).pad_connected()
		end)
		want = if ok and xbox == true then "xbox" else "ps"
	end
	if want ~= glyphs_now then
		glyphs_now = want
		for action, name in pairs(if want == "ps" then PS_NAMES else XBOX_NAMES) do
			Input.bind(action, nil, nil, nil, name)
		end
		if parts.use_keys ~= nil then
			parts.use_keys()
		end
	end
end
use_glyphs()

-- What is saved. On PC VISE stops a script that saves a text of more than 16 KB: a long one is cut into pieces (key, key2,
-- key3 ...), and what it refuses is only logged.
function parts.keep(key: string, value: any): boolean
	local ok, done = pcall(vise.storage.set, key, value)
	if ok and done == true then
		return true
	end
	log("could not save " .. key .. (if ok then "" else ": " .. tostring(done)))
	return false
end
function parts.keep_lines(key: string, lines: { string }): boolean
	local pieces: { string }, from, size = {}, 1, 0
	for i, l in ipairs(lines) do
		if size + #l + 1 > 16000 then
			table.insert(pieces, table.concat(lines, "\n", from, i - 1))
			from, size = i, 0
		end
		size += #l + 1
	end
	table.insert(pieces, table.concat(lines, "\n", from))
	local function name(n: number): string
		return if n == 1 then key else key .. n
	end
	local had, before, now = 0, 0, 0
	local old = vise.storage.get(key)
	while type(old) == "string" do
		had += 1
		before += #old
		old = vise.storage.get(name(had + 1))
	end
	for _, piece in ipairs(pieces) do
		now += #piece
	end
	-- More lines than before only move on to the next piece, fewer only move back. So with the last piece first, or the
	-- first one first, every line is in the file at any moment, also when VISE takes no more half-way.
	local from, to, by = #pieces, 1, -1
	if now < before then
		from, to, by = 1, #pieces, 1
	end
	for i = from, to, by do
		if vise.storage.get(name(i)) ~= pieces[i] and not parts.keep(name(i), pieces[i]) then
			return false -- full, or another program has the file open: what is in it stays
		end
	end
	for n = had, #pieces + 1, -1 do
		if vise.storage.remove(name(n)) ~= true then
			return false
		end
	end
	return true
end

function parts.keep_settings()
	parts.keep("settings", set)
end

local function change(s: any, by: number)
	if s.id == "hide_extras" and parts.extras.all(set) then
		return -- grey: it means nothing now
	end
	parts.pages_due = parts.pages_due or s.id == "complete" or s.id == "hide_extras" or s.id == "missables"
	if by ~= 0 then
		set[s.id] = s.choices[(choice(s) - 1 + by) % #s.choices + 1][1]
	end
	parts.binds.refresh()
	parts.use_keys()
	if s.id == "rows" then
		PINS.rows(set.rows)
	elseif s.list ~= nil then
		PINS.colour(s.list, parts.colours.rgb[set[s.id]])
	end
	parts.keep_settings()
	log("settings: " .. s.id .. " " .. tostring(set[s.id]))
	if s.id == "lang" then
		use_language(parts.language())
		parts.new_words = true
	end
	if s.id == "glyphs" then
		use_glyphs()
	elseif s.id == "theme" then
		LOOK.use(set.theme)
	end
end

function parts.pick_key(id: string, value: any)
	set[id] = value
	for _, s in ipairs(SETTINGS) do
		if s.id == id then
			change(s, 0)
		end
	end
end
parts.binds.use({ set = set, pick = if PS5 then nil else parts.pick_key, settings = SETTINGS, change = change, keys = { L = function(text: string): string
	return L(text)
end, F = function(...: any): string
	return F(...)
end, key = function(name: string): boolean
	local ok, on = pcall(vise.input.is_down, name :: any)
	return ok and on == true
end, pad = function(name: string): boolean
	return parts.pad_down(name)
end, name = function(id: string, value: any): string
	local name = parts.binds.listen.label(id, value)
	return if string.find(id, "pad$") ~= nil then parts.pad_name(name) else name
end, say = function(text: string)
	if parts.wide.on() then
		parts.wide.say(text)
	else
		UI.notify(text, { title = L("Keybinds") })
	end
end } })
-- The keys and buttons of the actions in the menu, as picked in the settings.
parts.ps_names = {}
function parts.pad_name(name: string): string
	if glyphs_now ~= "ps" then
		return name
	elseif parts.ps_names[name] ~= nil then
		return parts.ps_names[name]
	end
	local own: any = { A = "\u{D7}", B = "O", X = "Square", Y = "Triangle", LB = "L1", RB = "R1", LT = "L2", RT = "R2", View = "Share", LS = "L3", RS = "R3" }
	parts.ps_names[name] = string.gsub(name, "%S+", function(one: string): string
		return own[one] or one
	end)
	return parts.ps_names[name]
end
function parts.use_keys()
	for action, ids in pairs(parts.binds.menu) do
		local key, button = parts.binds.live[ids[1]], parts.binds.live[ids[2]]
		Input.bind(action, if key == "off" then {} else { key }, if button == nil then nil else {}, if key == "off" then "-" else parts.binds.listen.label(ids[1], key), if button == nil then nil elseif button == "off" then "-" else parts.pad_name(button))
		if parts.menu_keys ~= nil then
			parts.menu_keys[action] = if key ~= "off" then key else nil
		end
	end
end
function parts.open_button(): string -- what opens the menu
	return if Input.device() == "pad" then parts.pad_name((parts.binds.text("pad"))) else (parts.binds.text("key"))
end
function parts.icons_button(): string -- what hides and shows the lists on the open map
	local live = parts.binds.live
	if Input.device() == "pad" and live.icons_pad ~= "off" then
		return parts.pad_name((parts.binds.text("icons_pad")))
	end
	return if live.icons_key == "off" then "off" else (parts.binds.text("icons_key"))
end
parts.use_keys()

-- Data ------------------------------------------------------------------------

function parts.added.all_keys(id: string, own: any): any
	local more = parts.added.keys[id]
	if more == nil then
		return own
	end
	local out = table.clone(own or {})
	for _, k in ipairs(more) do
		table.insert(out, k)
	end
	return out
end
local cats: { any } = {}
local total = 0
local all_data: { any } = {}
for _, set in ipairs({ DATA, EXTRA, ACTIVITIES, MORE, ANIMALS, LISTS }) do
	for _, c in ipairs(set) do
		table.insert(all_data, c)
	end
end
-- lib/completionist_own.luau, if you have one: codes of your own for spots, kept when the mod is updated.
do
	local ok, own = pcall(require, "completionist_own")
	local known = {}
	if ok and type(own) == "table" then
		for id, code in pairs(own.codes or {}) do
			parts.codes[id] = parts.codes[id] or code
		end
		for id, list in pairs(own.keys or {}) do
			parts.added.keys[id] = parts.added.keys[id] or list
			for _, code in ipairs(list) do
				known[code] = true
			end
		end
	end
	parts.sets.use(parts.added.sets, known)
end
for _, c in ipairs(all_data) do
	if parts.added.spots[c.id] ~= nil then
		for i = #c.spots, 1, -1 do
			local s = c.spots[i]
			if parts.added.drop[s[1]] then
				table.remove(c.spots, i)
			else
				s.keys = parts.added.all_keys(s[1], s.keys)
			end
		end
		for _, s in ipairs(parts.added.spots[c.id]) do
			s.keys = parts.added.all_keys(s[1], s.keys)
			table.insert(c.spots, s)
		end
	end
end
for id, at in pairs(parts.added.places) do
	parts.places[id] = at
end
parts.added.places, parts.added.keys = nil, nil -- not needed any more
vise.wait(0)
local by_id: { [string]: any } = {}
;(require("completionist_icons") :: any).vault = (require("completionist_icons") :: any).safe
;(require("completionist_icons") :: any).drivethru = (require("completionist_icons") :: any).stickup
for nth, c in ipairs(all_data) do
	if nth % 12 == 0 then
		vise.wait(0)
	end
	-- VISE stops a script that does too much at its start, so no L() for each of the 4,000 spots.
	local one, w = L(c.one), words or {}
	local cat = { id = c.id, name = c.name, one = c.one, hint = c.hint, spots = {} :: { Spot }, found = 0,
		live = c.live, done = c.done, more = c.more == true, areas = c.areas == true, kind = c.kind, base = c.base, keyed = false, burns = false, total = #c.spots, seen = nil :: number? }
	local ROW: any = parts.ROW or { id = 1, x = 2, y = 3, z = 4, name = 5, dist = 6 }
	parts.ROW = ROW
	local its_cat = { -- the fields of an entry: found in its row, and its list here
		__index = function(spot: any, field: any): any
			local i = ROW[field]
			if i ~= nil then
				return rawget(spot, i)
			end
			return if field == "cat" then cat else nil
		end,
		__newindex = function(spot: any, field: any, value: any)
			rawset(spot, ROW[field] or field, value)
		end,
	}
	local by = ({ waink = "group", race = "set", challenge = "set", gym = "item", garage = "place", dive = "codes", wyman = "codes" } :: any)[cat.id]
	if by ~= nil and by ~= "group" and by ~= "set" then
		cat.items = parts.world.trust[cat.id]
		cat.sure = cat.items and cat.id ~= "wyman" -- only a whole car is certain
	end
	for i, s in ipairs(c.spots) do
		local a = s.areas
		local at = parts.places[s[1]]
		if at ~= nil and type(s[2]) == "string" then
			s[5], s[2], s[3], s[4] = s[2], at[1], at[2], at[3]
		end
		local short = type(s[2]) == "string" -- no place of its own
		-- VISE allows 8 MB in all: a spot only gets the fields it needs, and its row goes.
		local spot: Spot = setmetatable({ s[1], if a then a[1] elseif short then 0 else s[2], if a then a[2] elseif short then 0 else s[3],
			if a then a[3] elseif short then 0 else s[4], parts.linked.names[s[1]] or w[(if short then s[2] else s[5]) or ""] or (if short then s[2] else s[5]) or (one .. " " .. i), 0 }, its_cat) :: any
		if short and a == nil then
			spot.nowhere = true
		end
		local own: any, id = spot, s[1] -- one by one: a table made for each of 4,300 spots leaves holes between those that stay
		if a ~= nil then own.areas = a end
		if s.keys ~= nil then own.names = s.keys end
		if s.code ~= nil then own.code = s.code end
		local key = s.key or parts.linked.codes[id] or parts.codes[id]
		if key ~= nil then own.key = key end
		if by == nil then -- most of the 4,300 spots: a script has few steps at its start
		elseif by == "group" then
			own.group = parts.folds.group(s[5])
		elseif by == "set" then
			own.group = s.set
		elseif by == "codes" then
			own.codes = parts.world.codes(id)
		elseif by == "place" then
			own.place = parts.world.places[id]
		elseif parts.world.items[id] ~= nil then
			own.item = vise.joaat("document_membership_gym_" .. parts.world.items[id])
		end
		if s.stat ~= nil then own.stat = s.stat end
		local marks = parts.marks[id] or s.marks
		if marks ~= nil then own.marks = marks end
		if s.both ~= nil then own.both = s.both end
		if s.burnt ~= nil then own.burnt = s.burnt end
		local note = parts.linked.loose[id] or s.note or parts.linked.notes[id]
		if note ~= nil then own.note = note end
		c.spots[i] = false
		table.insert(cat.spots, spot)
		cat.total -= if parts.linked.extra(spot.id) then 1 else 0
		cat.keyed = cat.keyed or (spot :: any).key ~= nil
		cat.burns = cat.burns or s.burnt ~= nil
		cat.marked = cat.marked or (spot :: any).marks ~= nil
	end
	c.spots = nil
	PINS.names[cat.id] = L(cat.name)
	total += #cat.spots
	table.insert(cats, cat)
	by_id[cat.id] = cat
end

parts.codes, parts.marks, parts.places = nil, nil, nil -- all of it is with the entries now
-- Its codes are only used while they agree with the game's total. These are the ones without a certain place: asked, never ticked.
by_id.meteorite.prove = { 0xf141533c, 0xd6e3c981, 0xbb9f12f8, 0xe7996c30, 0xd2c8c38b, 0x159e8adc }
vise.wait(0)
for id in pairs(parts.proof.groups) do
	by_id[id].proved = true
end
for _, id in ipairs({ "bank", "payday", "smash", "stickup", "drivethru" }) do
	by_id[id].sure = parts.world.trust.robbed
end

-- The stores: lists for the map and the menu, but nothing that counts for a percentage.
for _, cat in ipairs(parts.clothes.cats) do
	by_id[cat.id] = cat
	PINS.names[cat.id] = L(cat.name)
end
for _, cat in ipairs(parts.missions.cats) do
	by_id[cat.id] = cat
	PINS.names[cat.id] = L(cat.name)
end
for _, cat in ipairs(parts.clothes.lists) do
	by_id[cat.id] = cat
end
by_id[parts.pages.cat.id] = parts.pages.cat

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
		for id in string.gmatch(text, "[^\n]+") do
			ticked[id], found[id] = true, true
		end
		n += 1
		text = vise.storage.get("ticked" .. n)
	end
end

-- Our additions: an error in one turns only that one off, not the whole mod.
parts.off = {}
function parts.safe(what: string, f: any, ...: any): any
	if parts.off[what] then
		return nil
	end
	local ok, got = pcall(f, ...)
	if not ok and string.find(tostring(got), "not enough memory", 1, true) ~= nil then
		if parts.short_of == nil then
			parts.short_of = what
			log(what .. ": not enough memory for a moment")
		end
		return nil -- the next tick makes room: it goes on then
	elseif not ok then
		parts.off[what] = true
		log(what .. " turned off: " .. tostring(got))
		return nil
	end
	return got
end
parts.unsure = {} -- ticked by the game's count since the last save: gone when that save is loaded again
local function save_ticks()
	if parts.safe("saves", parts.saves.changed) == true then
		parts.unsaved = nil
		return
	end
	local ids = {}
	for id in pairs(ticked) do
		table.insert(ids, id)
	end
	table.sort(ids)
	if not parts.keep_lines("ticked", ids) then
		parts.unsaved = (parts.unsaved or 0) + 1 -- tried again every 5 seconds, for a while
		if parts.unsaved > 1 and not parts.told_full then
			parts.told_full = true
			UI.notify(L("Your ticks could not be saved."), { title = "Leonida Collectibles" })
		end
		return
	end
	parts.unsaved = nil
	if vise.storage.get("found") ~= nil then
		vise.storage.remove("found")
	end
end
if #((vise.storage.get("ticked") :: any) or "") > 16000 then
	save_ticks() -- a PS5 file from before 1.6.0: VISE on PC only reads it in pieces
end

-- Where you got a special version that has no known place: kept when the game ticks it,
-- as "id=x,y" lines. Only those the game ticks while the mod runs, never the ones it read at start.
local places: { [string]: string } = {}
do
	local kept_n = 0
	local saved = vise.storage.get("places")
	if type(saved) == "string" then
		for id, x, y in string.gmatch(saved, "([^\n=]+)=(-?[%d.]+),(-?[%d.]+)") do
			places[id] = x .. "," .. y
		end
	end
	local at: { [string]: number } = {}
	for _, p in pairs(places) do
		at[p] = (at[p] or 0) + 1
	end
	for id, p in pairs(table.clone(places)) do
		if at[p] >= 3 then
			places[id] = nil
		end
	end
	for _, cat in ipairs(cats) do
		if cat.base == "kitcollected" then
			for _, s in ipairs(cat.spots) do
				local p = places[s.id]
				if p ~= nil and s.nowhere then
					local x, y = string.match(p, "(.+),(.+)")
					s.x, s.y, s.nowhere, s.kept = tonumber(x) or 0, tonumber(y) or 0, nil, true
					kept_n += 1
				end
			end
		end
	end
	if kept_n > 0 then
		log(string.format("%d places you kept", kept_n))
	end
end

-- Everything in one list, the closest first.
local CLOSEST = 60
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
	by_id.near = near_cat
	parts.extras.stunts(by_id, parts.folds)
end

-- step: 1 to 3 for a third of it, nothing for all of it
local function recount(step: number?)
	parts.linked.spread(found)
	-- after every find, over every entry there is: as few steps as possible
	local special: any, counts = parts.linked.special, parts.linked.counts
	local all = near_cat.found
	if (step or 1) == 1 then
		all = 0
		for _, s: any in ipairs(near_cat.spots) do
			local id = s[1]
			if found[id] and (special[id] == nil or counts(id, found)) then
				all += 1
			end
		end
		near_cat.found = all
		if step == 1 then
			return
		end
	end
	if step == 3 then
		all = parts.count_half
	end
	local half = #cats // 2
	for at = if step == 3 then half + 1 else 1, if step == 2 then half else #cats do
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
		-- the game's own count wins where it has one
		cat.found = cat.seen or n
	end
	if step == 2 then
		parts.count_half = all
		return
	end
	parts.all_found = all -- of every list, each spot once
end
vise.wait(0)
recount()

-- Asks before a tick by hand. Closing the question any other way than Yes changes nothing.
-- The question stands at the foot of the menu, in place of the hint.
function parts.ask(name: string, on: boolean, list: string, yes: () -> ())
	parts.asking = { name = name, on = on, list = list, yes = yes, age = 0 }
end

-- True while there is a question: the menu itself waits.
function parts.answer(dt: number): boolean
	local a = parts.asking
	if a == nil then
		return false
	end
	a.age += dt
	if Input.pressed("back") then
		parts.asking = nil
	elseif Input.pressed("accept") and (Input.state.held.accept or 0) == 0 and a.age > 0.3 then -- a new press, not the one that asked
		parts.asking = nil
		a.yes()
	end
	return true
end

parts.told_own = {} -- the note on lists the game keeps, once each
parts.version = 0 -- goes up with each tick by hand
local function set_found(s: Spot, on: boolean)
	for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do -- the same thing at other places too
		found[id] = if on then true else nil
		ticked[id] = found[id]
		parts.version += 1
		parts.unsure[id] = nil
	end
	if (s :: any).what ~= nil then
		parts.missed.by_hand(s, on, ticked)
	end
	save_ticks()
	recount()
end

-- The player ----------------------------------------------------------------------

local px, py, has_pos = 0, 0, false
local function read_player()
	if UI.hooks.player_pos == nil then
		return
	end
	local ok, x, y = pcall(UI.hooks.player_pos)
	if ok and type(x) == "number" and type(y) == "number" then
		px, py, has_pos = x, y, true
	end
end

-- With a hint area, the menu works with a circle (set.hint metres) for hidden things. The spot is somewhere in it, never in the middle.
for _, id in ipairs({ "waink", "card", "doubloon", "ocio", "watch", "playlist", "style", "book", "flamingo", "underwater", "tag", "mural", "art",
	"kirk", "wyman", "meteorite", "sit", "egg", "scoop", "bottle" }) do
	by_id[id].hidden = true
end
parts.sold = (function()
	local by: { [string]: any } = {}
	for _, s in ipairs(by_id.weapon.spots) do
		by[s.id] = s
	end
	for _, r in ipairs(require("completionist_sold") :: any) do
		for id in string.gmatch(r[2], "%S+") do
			if by[id] ~= nil then
				by[id].note = r[1]
			end
		end
	end
end)()
local revealed: { [string]: boolean } = {} -- codes and exact spots the player asked for

local function vague(s: Spot): boolean
	return set.hint > 0 and s.cat.hidden == true and not revealed[s.id] and not found[s.id]
end

-- Where the menu says it is. The same circle every time, or a few looks would give the spot away.
local function place(s: Spot): (number, number)
	if not vague(s) then
		return s.x, s.y
	end
	local turn = (s.x * 12.9898 + s.y * 78.233) % (math.pi * 2)
	local off = set.hint * (0.2 + (s.x * 7.31 + s.y * 3.17) % 90 / 150)
	return s.x + math.cos(turn) * off, s.y + math.sin(turn) * off
end

local target: Spot? = nil
-- exact: to the real spot, also with low hints.
local function distance(s: Spot, exact: boolean?): number
	if s.nowhere then
		return math.huge
	end
	local a = s.areas
	if a ~= nil then
		-- to the edge of the closest area, which becomes the spot's place
		local best, at = math.huge, 1
		for i = 1, #a, 4 do
			local d = math.sqrt((a[i] - px) ^ 2 + (a[i + 1] - py) ^ 2) - a[i + 3]
			if d < best then
				best, at = d, i
			end
		end
		if s ~= target then
			s.x, s.y, s.z = a[at], a[at + 1], a[at + 2]
		end
		return math.max(0, best)
	end
	local x, y = s.x, s.y
	if not exact then
		x, y = place(s)
	end
	return math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
end

local COMPASS = { "E", "NE", "N", "NW", "W", "SW", "S", "SE" }
local function where(s: Spot): string
	if not has_pos or s.nowhere then
		return (s :: any).tag or ""
	end
	local d = distance(s)
	if d == 0 then
		return L("here")
	elseif vague(s) then
		if d < set.hint then
			return L("around here")
		end
		d = math.floor(d / 50 + 0.5) * 50
	end
	local far = if d < 1000 then string.format("%d m", math.floor(d + 0.5)) else string.format("%.1f km", d / 1000)
	local x, y = place(s)
	local turn = math.floor(math.atan2(y - py, x - px) / (math.pi / 4) + 0.5) % 8
	return far .. " " .. L(COMPASS[turn + 1])
end

local function nearest(cat: any, exact: boolean?): Spot?
	local best, best_d = nil :: Spot?, math.huge
	local skip = if cat.id == "near" then parts.extras.skip else nil
	for _, s in ipairs(cat.spots) do
		if not found[s.id] and (skip == nil or not skip[s.cat.id]) then
			local d = distance(s, exact)
			if d < best_d then
				best, best_d = s, d
			end
		end
	end
	return best
end

-- What the game itself has counted ---------------------------------------------------------
-- Cards and the Ocio coins: each item. The others: how many, so when a count goes up
-- beside one of our spots, that spot is the one.

local NEAR = 60 -- metres

local function ask(name: string, sig: string, ...): number?
	local ok, v = pcall(vise.native.call, "COLLECTABLE::" .. name, sig, ...)
	return if ok and v ~= nil and type(v) ~= "boolean" then tonumber(v) else nil
end

local STORY = vise.joaat("story000")
local id_buf, out_buf = buffer.create(64), buffer.create(64)

local function hash(v: any): number
	return if v == nil then 0 elseif type(v) == "number" then v else vise.joaat(v)
end

local function stat(base: any, qualifier: any, owner: any): number?
	buffer.writeu32(id_buf, 0, hash(base))
	buffer.writeu32(id_buf, 4, hash(qualifier))
	buffer.writeu32(id_buf, 8, if owner == nil then STORY else hash(owner))
	buffer.fill(out_buf, 0, 0)
	local ok, got = pcall(vise.native.call, "STATS::STAT_ID_GET_FLOAT", "buf,buf->b", id_buf, out_buf)
	if not ok or got ~= true then
		return nil
	end
	local v = buffer.readf32(out_buf, 0)
	return if v == v and math.abs(v) < 1e12 then v else nil
end

-- A yes or no the game keeps for one spot. Some are stored as a count, some as a flag.
local function is_done(base: string, qualifier: number): boolean
	buffer.writeu32(id_buf, 0, vise.joaat(base))
	buffer.writeu32(id_buf, 4, qualifier)
	buffer.writeu32(id_buf, 8, STORY)
	for _, kind in ipairs({ "INT", "BOOL" }) do
		buffer.fill(out_buf, 0, 0)
		local ok, got = pcall(vise.native.call, "STATS::STAT_ID_GET_" .. kind, "buf,buf->b", id_buf, out_buf)
		if ok and got == true then
			return (if kind == "INT" then buffer.readi32(out_buf, 0) else buffer.readu8(out_buf, 0)) > 0
		end
	end
	return false
end

local function sync_keyed(cat: any)
	for _, s in ipairs(cat.spots) do
		if s.key ~= nil and not found[s.id] then
			local n = ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key)
			if n ~= nil and n > 0 then
				found[s.id] = true
				cat.fresh = true
			end
		end
	end
end

-- Before the codes of a list are used: they have to say as many as the game's total.
function parts.prove(cat: any)
	local n, all = 0, 0
	for _, h in ipairs(cat.live) do
		local f = ask("_COLLECTABLE_CATEGORY_GET_NUM_FOUND", "u32,u32->i32", h, 0)
		if f == nil then
			return
		end
		all += f
	end
	for _, s in ipairs(cat.spots) do
		if s.key ~= nil and (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key) or 0) > 0 then
			n += 1
		end
	end
	local placed = n
	for _, code in ipairs(cat.prove) do
		if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", code) or 0) > 0 then
			n += 1
		end
	end
	cat.proof = n == all
	log(string.format("check: %s: %d by code (%d with a certain place), the game's total %d%s", cat.id, n, placed, all, if cat.proof then "" else ": the codes are left out"))
end
-- The closest one the game has no code for: the others say it themselves.
function parts.without_code(cat: any): Spot?
	local best, best_d = nil :: Spot?, math.huge
	for _, s in ipairs(cat.spots) do
		if not found[s.id] and ((s :: any).key == nil or cat.proof == false) then
			local d = distance(s, true)
			if d < best_d then
				best, best_d = s, d
			end
		end
	end
	return best
end

-- A magazine, book or comic. A magazine has up to three issues, and the running game only knows their codes, not its own: any of them will do.
function parts.read_title(code: number, issues: { number }?): boolean
	for _, c in ipairs(issues or { code }) do
		if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", c) or 0) > 0 then
			return true
		end
	end
	return false
end
-- The game counted one more: it is the closest spot, if you are there.
local function one_more(cat: any, near: number)
	local s = if cat.prove or cat.id == "flamingo" then parts.without_code(cat) else nearest(cat, true)
	if s ~= nil and has_pos and distance(s, true) <= near then
		found[s.id] = true
		ticked[s.id] = true -- the game only says how many, not which
		parts.unsure[s.id] = true
		save_ticks()
		log(s.id .. " ticked: the game counted one more here")
	end
end

local function sync_count(cat: any)
	local n, all = 0, 0
	for _, h in ipairs(cat.live) do
		local f = ask("_COLLECTABLE_CATEGORY_GET_NUM_FOUND", "u32,u32->i32", h, 0)
		local t = ask("_COLLECTABLE_CATEGORY_GET_COUNT", "u32,u32->i32", h, 0)
		if f == nil or t == nil or t <= 0 then
			return
		end
		n += f
		all += t
	end
	if cat.id == "book" then
		all, cat.fresh = #parts.linked.titles, parts.linked.read(parts.read_title, found)
		local says = 0
		for _, t in ipairs(parts.linked.titles) do
			says += if parts.read_title(t[1], t.issues) then 1 else 0
		end
		parts.SURE.book = says == n
		if cat.says ~= says then
			cat.says = says
			log(string.format("check: book: %d titles by name, the game counts %d", says, n))
		end
	end
	local before = cat.seen
	cat.seen, cat.total = n, all
	parts.fell = parts.fell or before ~= nil and n < before
	if before ~= nil and n == before + 1 and not cat.fresh then -- fresh: its own code said which one
		one_more(cat, NEAR)
	end
end

-- Gym memberships: only a number too, in the statistics.
by_id.gym.counter = "gymmembershipowned"
local function sync_counter(cat: any)
	local n = stat(cat.counter, nil, nil) or 0
	if cat.seen ~= nil and n == cat.seen + 1 and not cat.fresh then
		one_more(cat, 120) -- gyms are big
	end
	cat.seen = n
end

-- Jumps, flights and meditation spots: the game's own mark for each.
local function sync_done(cat: any)
	for _, s in ipairs(cat.spots) do
		if s.stat ~= nil and not found[s.id] then
			local first = is_done(cat.done, s.stat[1])
			local all = first and (s.stat[2] == nil or is_done(cat.done, s.stat[2]))
			if s.both then
				s.left = if first and not all then "Jason still has to." elseif not first and is_done(cat.done, s.stat[2]) then "Lucia still has to." else nil
			end
			if all then
				found[s.id] = true
			end
		end
	end
end

-- Labs: the game swaps a destroyed one for its burnt building.
local function sync_burnt(cat: any)
	for _, s in ipairs(cat.spots) do
		if s.burnt ~= nil and not found[s.id] then
			local ok, on = pcall(vise.native.call, "STREAMING::IS_IPL_ACTIVE_HASH", "u64->b", s.burnt)
			if ok and on == true then
				found[s.id] = true
			end
		end
	end
end

-- Just ticked by the game, with no known place: keep where the player is.
parts.keep_from = 0
local function keep_place(s: Spot)
	if parts.keep_from == 0 or vise.perf.now_ms() < parts.keep_from then
		return
	end
	s.x, s.y, s.nowhere, s.kept = px, py, nil, true
	s.cat.placed = nil
	places[s.id] = string.format("%.1f,%.1f", px, py)
	local out = {}
	for id, p in pairs(places) do
		table.insert(out, id .. "=" .. p)
	end
	table.sort(out)
	parts.keep("places", table.concat(out, "\n"))
	log(string.format("place kept: %s at %.1f %.1f", s.id, px, py))
end

-- Animals, vehicles and weapons: the game's lists of the ones studied (cat.kind).
-- Fish, special versions, deck animals: a statistic for each (cat.base).
-- The weapons of the character who is played now. 0xC0000002 and the like: its own number.
function parts.carried(): number?
	local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or ped == nil then
		return nil
	end
	local ok2, inv = pcall(vise.native.call, "0x5C09919CEC2DCB5D", "h->u32", ped)
	return if ok2 and type(inv) == "number" and inv ~= 0 and inv ~= 0xFFFFFFFF then inv else nil
end
function parts.in_its_list(kind: number, code: number): boolean
	local ok, on = pcall(vise.native.call, "PLAYER::_GET_HAS_PLAYER_DISCOVERED_CHARACTER_NAME_SP", "i32,i32,u32->b", 0, kind, code)
	return ok and on == true
end
-- Gym memberships: an item in the player's inventory. Garages: a flag of their place. Wrecks and cars: all of their codes.
function parts.has_item(s: any, bag: any): (boolean, number?)
	if s.place ~= nil then
		local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", s.place)
		return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0, if ok then flags else nil
	elseif s.codes ~= nil then
		local n = 0
		for _, code in ipairs(s.codes) do
			n += if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", code) or 0) > 0 then 1 else 0
		end
		return n == #s.codes, n
	elseif s.item ~= nil and bag ~= nil then
		local ok, n = pcall(vise.native.call, "0x0368842118780FA2", "u64,u64,u64->i32", bag, s.item, 0)
		return ok and type(n) == "number" and n > 0
	end
	return false
end
function parts.sync_items(cat: any)
	local bag = if cat.id == "gym" then parts.carried() else nil
	local cars: { [any]: any } = {} -- the places of a car share their codes: asked once
	local places_of: { [any]: number }, sum = {}, 0
	for _, s in ipairs(if cat.id == "wyman" then cat.spots else {}) do
		if places_of[s.codes] == nil then
			local _, n = parts.has_item(s, nil)
			places_of[s.codes] = n or 0
			sum += n or 0
		end
		s.left = if places_of[s.codes] > 0 and not found[s.id] then F("%d of %d done.", places_of[s.codes], #s.codes) else nil
		cat.parts = sum
	end
	for _, s in ipairs(cat.spots) do
		if not found[s.id] then
			local has, n = cars[s.codes or 0], nil
			if has == nil then
				has, n = parts.has_item(s, bag)
				if cat.id == "wyman" then
					cars[s.codes] = has
				end
			end
			if has then
				found[s.id], s.left = true, nil
				cat.fresh = true
			elseif cat.id == "dive" then
				s.left = if n > 0 then string.format("%d of %d done.", n, #s.codes) else nil
			end
		end
	end
end
-- Is this challenge of the game done? The game's own scripts ask like this, but with other sets: completionist_proof only believes it
-- when the answers add up to the game's total. One failure, and it is not asked again.
function parts.goal(set: number, goal: number): boolean?
	if parts.no_goals then
		return nil
	end
	local ok, on = pcall(vise.native.call, "0x964F8E147088502A", "u32,u32->b", set, goal)
	if not ok then
		parts.no_goals = true
		log("check: challenge: the game can't be asked: " .. string.sub(tostring(on), 1, 120))
		return nil
	end
	return on == true
end
-- Lists whose marks are only believed while they agree with the game's total (completionist_proof). Its lines wait for the log's turn.
function parts.sync_proved(cat: any)
	local n = parts.proof.sync(cat, parts.mark_value, parts.goal, found, function(text: string)
		table.insert(parts.says, text)
	end)
	parts.fell = parts.fell or cat.seen ~= nil and n < cat.seen
	cat.seen = n
end
function parts.met(cat: any, code: number): boolean
	return cat.id == "standout" and parts.in_its_list(3, code)
end

local function sync_names(cat: any)
	local bag = if cat.id == "variant" then parts.carried() else nil
	for _, s in ipairs(cat.spots) do
		if not found[s.id] then
			for _, name in ipairs(s.names or {}) do
				local ok, on
				if cat.base ~= nil then
					ok, on = true, is_done(cat.base, name) or parts.met(cat, name)
				else
					-- player, kind (1 animals, 3 vehicles, 5 weapons), name
					ok, on = pcall(vise.native.call, "PLAYER::_GET_HAS_PLAYER_DISCOVERED_CHARACTER_NAME_SP", "i32,i32,u32->b", 0, cat.kind, name)
				end
				local has = false
				if bag ~= nil and not (ok and on == true) then
					local ok2, n = pcall(vise.native.call, "0x0368842118780FA2", "u64,u64,u64->i32", bag, name, 0)
					has = ok2 and type(n) == "number" and n > 0
				end
				if has then
					found[s.id] = true
					break
				elseif ok and on == true then
					found[s.id] = true
					if s.nowhere and not cat.waiting and cat.base == "kitcollected" and has_pos then
						keep_place(s)
					end
					break
				end
			end
		end
	end
end

-- Places with statistics of their own (completionist_marks). A robbery only counts for the game when everything was taken:
-- its statistic says that you were there, not that. So those only get a word on their card, unless the numbers agree.
function parts.mark_value(m: any): number
	if m[1] == "vault" then -- a flag of the bank: something was taken here (0x80000), and its vault (0x800)
		local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", m[2])
		return if ok and type(flags) == "number" and bit32.band(flags, 0x80800) == 0x80800 then 1 else 0
	end
	buffer.writeu32(id_buf, 0, if type(m[1]) == "number" then m[1] else vise.joaat(m[1]))
	buffer.writeu32(id_buf, 4, m[2])
	buffer.writeu32(id_buf, 8, m[3])
	for _, kind in ipairs({ "INT", "BOOL" }) do
		buffer.fill(out_buf, 0, 0)
		local ok, got = pcall(vise.native.call, "STATS::STAT_ID_GET_" .. kind, "buf,buf->b", id_buf, out_buf)
		if ok and got == true then
			return if kind == "INT" then buffer.readi32(out_buf, 0) else buffer.readu8(out_buf, 0)
		end
	end
	return 0
end
-- Cleared places of gangs that are not among the 39.
function parts.other_gangs(): { string }
	local names = {}
	for name, id in pairs({ stilthouse = vise.joaat("compoundkingfishersstilthouse"), nameless = 0xe6902700, goodsstore = vise.joaat("compoundpttyillegalgoodsstore"),
		druthers = vise.joaat("bankdruthers"), fleeca = vise.joaat("bankfleecavcia") }) do
		if parts.mark_value({ "ganglocationcleared", 0, id }) >= 1 then
			table.insert(names, name)
		end
	end
	return names
end
-- 0x80000: something was taken here. 0x80: everything the game asks for. Places that were never robbed can have the second one alone.
function parts.robbed_all(place: number): boolean
	local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", place)
	return ok and type(flags) == "number" and bit32.band(flags, 0x80080) == 0x80080
end
parts.robberies = { smash = "smashngrabsrobbery", bank = "bankrobbery", payday = "paydayloanrobbery" }
function parts.sync_marks(cat: any)
	local begun: { any }, every = {}, true
	for _, s in ipairs(cat.spots) do
		every = every and s.marks ~= nil
		if s.marks ~= nil then
			local n, robbed = 0, false
			for _, m in ipairs(s.marks) do
				robbed = m[1] == "robbed"
				n += if parts.mark_value(m) >= m[4] then 1 else 0
			end
			s.left, s.marks_n = nil, n
			parts.safe("job needs", parts.needs.look, s, s.marks[1], n)
			if robbed and parts.world.trust.robbed and parts.robbed_all(s.marks[1][2]) then
				table.insert(begun, s)
				found[s.id] = true
			elseif robbed and n > 0 then
				table.insert(begun, s)
				s.left = if found[s.id] then nil else "You robbed this one before. The game counts it once everything was taken."
			elseif n >= #s.marks then
				found[s.id] = true
			elseif n > 0 and not found[s.id] then
				s.left = string.format("%d of %d done.", n, #s.marks)
			end
		end
	end
	local all = if every and parts.robberies[cat.id] ~= nil then stat(0x85209C63, parts.robberies[cat.id]) else nil
	if all ~= nil and all > 0 and all == #begun and not cat.sure then
		for _, s in ipairs(begun) do
			found[s.id], s.left = true, nil
		end
	end
end

-- Standout vehicles without a code of their own (completionist_sets).
function parts.sync_sets(cat: any)
	if cat.of_id == nil then
		cat.of_id = {}
		for _, s in ipairs(cat.spots) do
			cat.of_id[s.id] = s
		end
	end
	parts.sets.sync(function(code)
		return is_done(cat.base, code) or parts.met(cat, code)
	end, found, function(ids)
		local best, best_d = nil, NEAR
		for _, id in ipairs(ids) do
			local s = cat.of_id[id]
			if has_pos and s ~= nil and not s.nowhere then
				local d = distance(s, true)
				if d <= best_d then
					best, best_d = id, d
				end
			end
		end
		return best
	end, function(id)
		found[id], ticked[id], parts.unsure[id] = true, true, true
		save_ticks()
		log(id .. " ticked: the game counted one of its set here")
	end, function(id)
		found[id] = true
	end)
end

local synced: { any } = {}
for _, cat in ipairs(cats) do
	if cat.proved or cat.items or cat.marked or cat.keyed or cat.live ~= nil or cat.done ~= nil or cat.burns or cat.kind ~= nil or cat.base ~= nil or cat.counter ~= nil then
		table.insert(synced, cat)
		cat.waiting = true -- not read from the game yet
	end
end

-- One category at a time, so no frame has much to do. The kind you are after has
-- every second turn.
local sync_i, sync_turn = 0, false
function parts.sync_list(cat: any)
	if cat.proved then
		parts.safe("marks: " .. cat.id, parts.sync_proved, cat)
	elseif cat.items then
		cat.fresh, cat.fresh_near = cat.fresh_near == true, nil
		parts.sync_items(cat)
	end
	if cat.prove and cat.proof == nil then
		parts.prove(cat)
	end
	if cat.marked then
		parts.sync_marks(cat)
	elseif cat.keyed then
		cat.fresh, cat.fresh_near = cat.fresh_near == true, nil -- found by its own code since the last count: not "one more"
		if not cat.prove or cat.proof then
			sync_keyed(cat)
		end
		if cat.live ~= nil then
			sync_count(cat)
		end
	elseif cat.done ~= nil then
		sync_done(cat)
	elseif cat.burns then
		sync_burnt(cat)
	elseif cat.kind ~= nil or cat.base ~= nil then
		sync_names(cat)
		if cat.id == "standout" then
			parts.sync_sets(cat)
		end
	elseif cat.live ~= nil then
		sync_count(cat)
	elseif cat.counter ~= nil then
		sync_counter(cat)
	end
	cat.waiting = nil
end
-- Only a few entries of a list, those close to the player.
function parts.sync_some(cat: any, spots: { any })
	local few = table.clone(cat)
	few.spots = spots
	if cat.proved then
		parts.sync_list(cat) -- a few marks, and they only count together
	elseif cat.items then
		few.fresh = nil
		parts.sync_items(few)
		cat.fresh_near = cat.fresh_near or few.fresh
	elseif cat.prove and not cat.proof then
		return
	elseif cat.marked then
		few.id = "" -- the game's total is for the whole list
		parts.sync_marks(few)
	elseif cat.keyed then
		few.fresh = nil
		sync_keyed(few)
		cat.fresh_near = cat.fresh_near or few.fresh
	elseif cat.done ~= nil then
		sync_done(few)
	elseif cat.burns then
		sync_burnt(few)
	elseif cat.kind ~= nil or cat.base ~= nil then
		sync_names(few)
	end
end
local function sync_next(after: any)
	sync_turn = not sync_turn
	local cat = after
	if cat == nil or sync_turn or table.find(synced, cat) == nil then
		sync_i = sync_i % #synced + 1
		cat = synced[sync_i]
	end
	parts.sync_list(cat)
	parts.count_due, parts.count_step = true, nil -- in the next ticks: both together can be too much for one
end

-- Another save: what was found in the last one is forgotten and read again. ticks nil: the shared list.
function parts.load_ticks(ticks: any)
	if ticks == nil then
		ticks = {}
		for _, id in ipairs(parts.lines_of("ticked")) do
			ticks[id] = true
		end
	end
	table.clear(found)
	table.clear(ticked)
	table.clear(parts.unsure)
	parts.needs.forget()
	parts.ask_at, parts.gang_at = nil, nil
	parts.world.reset()
	parts.check.reset()
	parts.proof.reset()
	parts.sets.reset()
	parts.clothes.reset()
	for id in pairs(ticks) do
		ticked[id], found[id] = true, true
	end
	for _, cat in ipairs(synced) do
		cat.seen, cat.proof, cat.waiting = nil, nil, true
	end
	parts.fell = false
	recount()
	parts.keep_from = vise.perf.now_ms() + 60000
	parts.load = { since = 0, step = 0, redraw = true } -- its lists are drawn again when its counts are in
end
function parts.lines_of(key: string): { string }
	local out = {}
	local n, text = 1, vise.storage.get(key)
	while type(text) == "string" do
		for id in string.gmatch(text, "[^\n]+") do
			table.insert(out, id)
		end
		n += 1
		text = vise.storage.get(key .. n)
	end
	return out
end
if not PS5 then
	parts.saves.use({ log = log, keep_lines = parts.keep_lines, get = parts.lines_of, load = parts.load_ticks, progress = function()
			return stat("totalprogressmade", nil)
		end,
		ticks = function()
			return ticked
		end,
		unsure = function()
			return parts.unsure
		end,
		sure = function()
			table.clear(parts.unsure)
		end })
end

-- The Progress pages ------------------------------------------------------------------------
-- Every count and percentage comes from the game's own statistics (read only).

local overall: number? = nil

-- What is on the game's map (more below).
type Shade = { key: string, name: string, at: { number }, ids: { number }, cat: any, spots: { Spot }?,
	all: { boolean }?, -- a whole list: which of its spots were drawn as found
	next: number?, -- ... and the next one to draw
	view: number?, -- the view of the list it was drawn from: to find, found, all
	ahead: { Spot }?, -- a tour: its stops, for their names
	told: boolean? } -- the player knows that they did not all fit
local shades: { Shade } = {}

local function shade_index(key: string): number?
	for i, s in ipairs(shades) do
		if s.key == key then
			return i
		end
	end
	return nil
end

function parts.studied(): number?
	local n = {}
	for i, which in ipairs({ vise.joaat("vehicles"), 0x2b12592f }) do
		buffer.writeu32(id_buf, 0, vise.joaat("studied"))
		buffer.writeu32(id_buf, 4, which)
		buffer.writeu32(id_buf, 8, STORY)
		buffer.fill(out_buf, 0, 0)
		local ok, got = pcall(vise.native.call, "STATS::STAT_ID_GET_INT", "buf,buf->b", id_buf, out_buf)
		if not ok or got ~= true then
			return nil
		end
		n[i] = buffer.readi32(out_buf, 0)
	end
	return if n[1] >= n[2] then n[1] - n[2] else nil
end

function parts.untold(l: any, cat: any, n: number?)
	l.own_hint = l.own_hint or l.hint
	local more = 0
	if not cat.waiting and (cat.seen or n) ~= nil then
		more = cat.seen or n
		for _, s in ipairs(cat.spots) do
			more -= if parts.linked.counts(s.id, found) then 1 else 0
		end
	end
	l.hint = if more >= 1 then F("%d more were found before, and the game doesn't say which ones. Tick those by hand.", more) else l.own_hint
end

-- line.part: 0 to 1 for the bar. line.value: the text. line.done: nothing left to do.
local function read_one(l: any)
	if l.fixed or l.trophy ~= nil then
		return -- their modules fill these in
	end
	if l.set ~= nil then
		local c = l.set.choices[choice(l.set)]
		local by = parts.binds.taken(l.set.id)
		l.dim = l.set.id == "hide_extras" and parts.extras.all(set)
		if parts.binds.own(l.set.id) then
			c = { 0, (parts.binds.text(l.set.id)), (parts.binds.hint(l.set.id)) }
		end
		l.value, l.hint = c[2], if by ~= nil then F("Already used by \"%s\". This one stays off until you pick another.", L(by)) else c[3] or l.set.hint
		return
	end
	if l.action ~= nil then
		l.value = if l.action == "all" and shade_index("all-100") ~= nil then "On" elseif l.action == "all" then "Off" else ""
		return
	end
	local pct = if l.pct ~= nil then stat("totalprogressmade", l.pct) else nil
	local n = if l.stat ~= nil then stat(l.stat[1], l.stat[2], l.stat[3]) else nil
	if l.cat == "standout" then
		n = parts.studied() or n
	end
	local cat, of = if l.cat ~= nil then by_id[l.cat] else nil, l.of
	local real = n ~= nil or pct ~= nil -- read from the game, not a stand-in
	if l.pct == nil and l.stat == nil and cat ~= nil then
		n, of = cat.found, cat.total
		real = not cat.waiting
	elseif n == nil and pct ~= nil and of ~= nil then
		n = math.floor(pct * of / 100 + 0.5)
	elseif n == nil and l.pct == nil then
		n = 0 -- a count the game has not started yet
	end
	l.n = if real and of ~= nil and not l.money then n else nil -- for "since last time"
	l.raw, l.share = if real then n else nil, pct
	local part = if pct ~= nil then pct / 100 elseif n ~= nil and of ~= nil then n / of else 0
	l.part = math.clamp(part, 0, 1)
	l.done = part >= 0.9999
	if l.cat == "flamingo" or l.cat == "standout" or l.cat == "book" or l.cat == "bottle" then
		parts.untold(l, cat, n)
	end
	if l.cat == "task" and n ~= nil and cat ~= nil then
		l.value = string.format("%d/%d", n, of)
		l.own_hint = l.own_hint or l.hint
		l.hint = L(l.own_hint) .. " " .. F("The list has %d with a name, %d of them done.", cat.total, cat.found) .. " " .. L("At least 273 different ones are known. The game does not show a total.")
	elseif n == nil or of == nil then
		l.value = if pct ~= nil then string.format("%.0f%%", pct) else "-"
	elseif l.money then
		l.value = if l.done then "Done" else string.format("$%dk / $%dk", math.floor(n / 1000), of / 1000)
	else
		l.value = string.format("%d/%d", math.min(n, of), of) -- the game counts on past what 100% needs
	end
end

local function read_line(l: any)
	read_one(l)
	parts.whole.line(l)
end

-- The first page: what still counts for 100%, the closest to done first.
local next_page = { name = "What Next", lines = {} :: { any } }
local pct_lines: { any } = {}
do
	local seen: { [string]: boolean } = {}
	for _, page in ipairs(PAGES) do
		for _, l in ipairs(page.lines) do
			if l.pct ~= nil and not seen[l.pct] then
				seen[l.pct] = true
				table.insert(pct_lines, l)
			end
		end
	end
	parts.unlisted = { name = "", lines = { { name = "Trading Cards", cat = "card", hint = "Every single card." }, { name = "Gold Doubloons", cat = "doubloon", hint = "Most of them are under water." } } } :: any
	table.insert(PAGES, 1, next_page)
	for _, page in ipairs(PAGES) do
		if page.name == "Extras" then
			table.insert(page.lines, 2, { name = "Search", hint = "Find any spot by its name, or by the name of its list.", action = "search" })
		end
	end
	parts.colour_lines = {}
	local lines, keys, map = {}, {}, {
		{ name = "Everything for 100%", hint = "The 200 closest spots that still count for 100%, from every list, on the game's map.", action = "all" },
		{ name = "Clear the Map", hint = "Takes every list off the game's map. Your route stays.", action = "clear" },
	}
	local on_map_page = { rows = true, icons = true, hover = true, reach = true, say = true, shown = true, size = true, hint = true }
	for _, s in ipairs(SETTINGS) do
		if s.id == "updates" then
			parts.mouse.line = { name = s.name, hint = s.hint, set = s }
		elseif s.list == nil then
			table.insert(if s.spoils and set.teleport ~= true then {} elseif parts.binds.own(s.id) then keys elseif on_map_page[s.id] then map else lines, { name = s.name, hint = s.hint, set = s })
		elseif by_id[s.list] ~= nil then
			s.name = by_id[s.list].name
			table.insert(parts.colour_lines, { name = s.name, hint = s.hint, set = s, icon = s.list })
		end
	end
	table.insert(lines, { name = "Reset Settings", hint = "Puts every setting and keybind back to default. Your ticks stay.", action = "reset" })
	-- Read by install.ps1 -Update, leave it like this: name = "Leonida Collectibles", fixed = true, icon = "book", value = "1.2.1"
	table.insert(lines, { name = "Based on Save Garage", fixed = true, icon = "book", value = "",
		hint = "Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). A modified version, not the official one, and not made, checked or supported by NotHGM." })
	table.insert(lines, { name = "Based on CompletionistVI", fixed = true, icon = "book", value = "", hint = "The menu and most lists: CompletionistVI by bigFloofster (MIT). Everyone else is in CREDITS.md. No warranty; you may share it under the GPL-3.0." })
	table.insert(lines, { name = "Report a Problem", hint = "Writes what a report needs to vise.log. Then run report.bat from the mod's download.", action = "report", notes = {
		{ "i", "How it works", "Press the button here, then run report.bat. It puts copies into one zip, shows you what is in it, and opens the mod's page on GitHub. Nothing is sent by itself: you add the zip to your report there, or you don't." },
		{ "!", "What becomes public", "Your newest save, vise.log, and the mod's own file with your ticks and settings, if you leave them in. Your Windows name is taken out of the log.",
			"Anyone can download the zip from GitHub and keep it, even if the report is deleted later. report.bat explains each file and lets you leave any of them out." } } })
	table.sort(parts.colour_lines, function(a: any, b: any)
		return a.name < b.name
	end)
	parts.sessions = { name = "Sessions", lines = {} :: { any } }
	table.insert(PAGES, parts.missed.page)
	table.insert(PAGES, parts.clothes.page)
	table.insert(PAGES, parts.trophies.page)
	for i, page in ipairs(PAGES) do
		if page.name == "Misc" then
			table.insert(PAGES, table.remove(PAGES, i) :: any)
			break
		end
	end
	-- These have no tab: a line in the settings leads there.
	for _, sub in ipairs({ { "Icon Colours", "art", "The colour of each list's icons on the map.", parts.colour_lines }, { "Sessions", "clock", "What you found in this session and in the ones before.", parts.sessions.lines },
		{ "Map", "map", "What shows on the game's map.", map }, { "Keybinds", "gear", "The shortcuts of this mod, for keyboard and controller.", keys } } :: { any }) do
		table.insert(PAGES, { name = sub[1], lines = sub[4], sub = true } :: any)
		table.insert(lines, 1, { name = sub[1], page = sub[1], icon = sub[2], hint = sub[3], fixed = true, value = "" })
	end
	table.insert(lines, 1, { name = "Menu Pages", hint = "Which pages this menu has, and in what order.", cat = parts.pages.cat.id, fixed = true, icon = "card", value = "" })
	for i, l in ipairs(lines) do
		if l.set ~= nil and l.set.id == "lang" then -- the first one
			table.insert(lines, 1, table.remove(lines, i))
			break
		end
	end
	parts.mouse.about = { name = "Menu Guide", fixed = true, legend = true, icon = "discover", value = "", version = "1.2.1", hint = "What the signs and colours in this menu mean, and which version this is." }
	table.insert(lines, 1, parts.mouse.about)
	parts.mouse.lines = lines
	table.insert(PAGES, { name = "Settings", lines = lines, binds = true } :: any)
end

parts.story_line = { name = "Story & Tasks", fixed = true, icon = "gear", value = "Hidden", note = true, hint = "Story & Tasks is hidden to avoid spoilers. You can turn it on in Settings." }
local function sort_next()
	parts.extras.no_search = parts.wide.on()
	parts.extras.next(next_page.lines, PAGES, pct_lines, set, parts.story_line)
end

local function read_pages()
	if parts.pages.n == 0 then
		parts.pages.story, parts.pages.missables = set.story == true, set.missables ~= false
	elseif parts.pages.story ~= (set.story == true) or parts.pages.missables ~= (set.missables ~= false) then
		parts.pages_changed(function()
			parts.pages.show_story(set.story == true, set.missables ~= false)
		end)
	end
	parts.missions.lines(PAGES)
	if parts.extras.lines(PAGES, set) then
		parts.card_lines = {}
		parts.extras.map()
	end
	overall = stat("totalprogressmade", nil)
	parts.extras.each(read_line)
	for _, l in ipairs(parts.unlisted.lines) do
		read_line(l)
	end
	for _, page in ipairs(PAGES) do
		for _, l in ipairs(page.lines) do
			read_line(l)
		end
	end
	parts.pages_rest = true
	parts.session.fill(parts.sessions.lines)
end

-- Since last time ----------------------------------------------------------------------------
-- When the menu opens, what went up since it was last opened (kept between game sessions).
-- A count only counts once the game has given it.
local tracked: { { key: string, line: any } } = {}
do
	local seen: { [string]: boolean } = {}
	local from: { any } = table.clone(PAGES)
	table.insert(from, parts.unlisted)
	for _, page in ipairs(from) do
		if page ~= next_page and page.sub ~= true and page ~= parts.trophies.page and page ~= parts.missed.page and page ~= parts.clothes.page and page.name ~= "Map" and page.name ~= "Settings" then
			for _, l in ipairs(page.lines) do
				local key = if l.pct ~= nil then "p:" .. l.pct elseif l.cat ~= nil and l.stat == nil then "c:" .. l.cat else "n:" .. l.name
				if l.page == nil and l.cat ~= "near" and not l.money and not l.more and not l.action and not seen[key] then
					seen[key] = true
					table.insert(tracked, { key = key, line = l })
				end
			end
		end
	end
end
local last_n: { [string]: number } = {}
local last_pct: number? = nil
do
	local saved = vise.storage.get("last")
	if type(saved) == "table" then
		last_pct = if type(saved.pct) == "number" then saved.pct else nil
		if type(saved.n) == "string" then
			for k, v in string.gmatch(saved.n, "([^=\n]+)=(%d+)") do
				last_n[k] = tonumber(v) :: number
			end
		end
	end
end

-- Sessions and trophies: what they need from here. A session counts the lists of the More page too.
parts.counted = table.clone(tracked)
do
	local lines: { [string]: any } = {}
	for _, page in ipairs(PAGES) do
		for _, l in ipairs(page.lines :: { any }) do
			if l.more then
				table.insert(parts.counted, { key = "c:" .. l.cat, line = l })
			end
		end
	end
	for _, t in ipairs(parts.counted) do
		lines[t.key] = t.line
	end
	local known = {} -- those asked for before: the menu asks again and again
	function parts.spot_of(id: string): any -- an entry of any list, by its id
		for _, cat in pairs(if known[id] == nil then by_id :: any else {}) do
			for _, s in ipairs(if cat.mixed or cat.fixed then {} else cat.spots) do
				if s.id == id then
					known[id] = s
					return s
				end
			end
		end
		return known[id]
	end
	parts.missions.use({ found = found, set = set, F = F, task = function(id: number): boolean
		local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", id)
		return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0
	end, read = function(base: any, qualifier: any, owner: any): number
		return math.max(parts.mark_value({ base, hash(qualifier), hash(owner), 1 }), stat(base, qualifier, owner) or 0)
	end })
	parts.missed.use({ ticked = ticked, worn = parts.clothes.has, certain = function(s: any): boolean
		return parts.certain(s)
	end, set = set, found = found, log = log, F = F, spot = parts.spot_of, name = parts.missions.name, mask = parts.missions.mask, task = function(id: number): boolean -- only asked: is the job marked as done?
		local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", id)
		return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0
	end, notify = function(text: string, title: string, s: any)
		UI.notify(text .. " " .. F("Press %s now to read more.", parts.open_button()), { title = title, about = s })
	end, read = function(base: any, qualifier: any, owner: any): number
		return math.max(parts.mark_value({ base, hash(qualifier), hash(owner), 1 }), stat(base, qualifier, owner) or 0)
	end })
	for _, cat in ipairs(parts.missed.cats) do
		by_id[cat.id] = cat
	end
	by_id[parts.missed.soon.id] = parts.missed.soon
	parts.clothes.use({ log = log, found = found, keep = parts.keep, distance = distance, get = function(key: string): any
		return vise.storage.get(key)
	end, slot = function(): any
		return parts.saves.cur
	end, offered = function(hash: number): boolean -- only asked: does the game offer it at all?
		local ok, on = pcall(vise.native.call, "UNLOCK::UNLOCK_IS_VISIBLE", "u32,u32->b", hash, 0)
		return not ok or on ~= false
	end, early = function(): any -- chapter 1? nil: not known
		if not parts.missed.seen or not parts.missed.known then
			return nil
		end
		return parts.missed.reached < 2
	end })
	parts.clothes.fill()
	function parts.is_read(id: string): boolean
		return by_id[id].missions or table.find(synced, by_id[id]) ~= nil
	end
	parts.whole.use({ set = set, lists = by_id, clothes = parts.clothes, missed = parts.missed, trophies = parts.trophies, found = found, read = parts.is_read })
	parts.session.use({ L = L, F = F, log = log, now = parts.box.now, keep = parts.keep, tracked = lines })
	parts.trophies.use({ hidden = function(): boolean
		return set.story ~= true
	end, stat = stat, found = found, cards = by_id.card.spots, overall = function()
		return overall
	end })
end
-- Every 5 seconds. The session starts when every list was read from the game once: what that finds is not new.
parts.time = 0
function parts.keep_session()
	if not has_pos or overall == nil then
		parts.time = 0 -- no game loaded: nothing is played
		return
	end
	for _, cat in ipairs(synced) do
		if cat.waiting then
			return
		end
	end
	local counts = {}
	for _, t in ipairs(parts.counted) do
		counts[t.key] = t.line.n
	end
	parts.session.look(parts.time, overall, parts.all_found, counts)
	parts.time = 0
end

local news, news_age = "", 0 -- shown at the foot of the menu for a while after it opens

local function since_last()
	if not has_pos then
		return -- no game to compare yet
	end
	local first = next(last_n) == nil
	local ups: { { by: number, name: string } } = {}
	for _, t in ipairs(tracked) do
		local n = t.line.n
		if n ~= nil then
			local was = last_n[t.key]
			if was ~= nil and n > was then
				table.insert(ups, { by = n - was, name = t.line.since or t.line.name })
			end
			last_n[t.key] = n
		end
	end
	table.sort(ups, function(a, b)
		return if a.by == b.by then a.name < b.name else a.by > b.by
	end)
	local all = {}
	for i = 1, math.min(2, #ups) do -- every letter is one of the 360 pieces of a frame, and the rows need them
		table.insert(all, "+" .. ups[i].by .. " " .. L(ups[i].name))
	end
	if #ups > 2 then
		table.insert(all, F("and %d more", #ups - 2))
	end
	local text = table.concat(all, ", ")
	local now = overall
	if now ~= nil and now > 0 then
		if last_pct ~= nil and now >= last_pct + 0.05 then
			text ..= (if text ~= "" then ". " else "") .. string.format("%.1f%% %s %.1f%%", last_pct, LOOK.arrow, now)
		end
		last_pct = now
	end
	local out = {}
	for k, v in pairs(last_n) do
		table.insert(out, k .. "=" .. v)
	end
	table.sort(out)
	parts.keep("last", { pct = last_pct, n = table.concat(out, "\n") })
	if text ~= "" and not first then
		news, news_age = F("Since last time: %s", text) .. ".", 0
		log("since last time: " .. text)
	end
end

-- Shaded areas on the game's map ------------------------------------------------------------

local MOST_AREAS = 900 -- on the map at once; the oldest go first
local PER_TICK = 16 -- a whole list is drawn and taken away a few at a time
local leaving: { number } = {} -- circles of whole lists on their way off the map

local function wipe(s: Shade)
	for _, id in ipairs(s.ids) do
		if s.all ~= nil then
			table.insert(leaving, id)
		else
			PINS.remove(id)
		end
	end
	table.clear(s.ids)
end

-- One pin: the icon of its list, with the name of what is there.
local function pin(cat: any, name: string, on: boolean, x: number, y: number, z: number, r: number, spot: any): number?
	return PINS.add(cat.id, if on then name .. " (" .. L("Found") .. ")" else name, on, x, y, z, r, { spot = spot, cat = cat, name = name, x = x, y = y })
end

local function paint(s: Shade)
	if s.all ~= nil then
		s.next = 1 -- paint_more does it
		return
	end
	for i = 1, #s.at, 4 do
		local p = ((s.ahead or s.spots or {}) :: any)[(i + 3) // 4]
		local id = pin(s.cat, if p ~= nil then p.name else s.name, false, s.at[i], s.at[i + 1], s.at[i + 2], s.at[i + 3], p)
		if id ~= nil then
			table.insert(s.ids, id)
		end
	end
end

-- One spot of a whole list, grey when it is found. False when the game takes no more.
local function paint_spot(s: Shade, i: number): boolean
	local p = (s.spots :: any)[i] :: Spot
	local x, y = place(p)
	local z = p.z
	if p.areas ~= nil then -- the same animal has a pin for each of its places
		x, y, z = s.at[i * 4 - 3], s.at[i * 4 - 2], s.at[i * 4 - 1]
	end
	local on = found[p.id] == true
	local id = pin(p.cat, p.name, on, x, y, p.z, if vague(p) then set.hint else set.size, p)
	if id == nil then
		return false
	end
	s.ids[i] = id;
	(s.all :: any)[i] = on
	return true
end

-- Every tick: the next few circles of whole lists.
local function paint_more()
	for _ = 1, math.min(PER_TICK, #leaving) do
		PINS.remove(table.remove(leaving) :: number)
	end
	for _, s in ipairs(shades) do
		if s.next ~= nil then
			local n = #(s.spots :: any)
			for _ = 1, PER_TICK do
				local i = s.next :: number
				local p = (s.spots :: any)[i]
				if p ~= nil and not PINS.ready(p.cat.id, found[p.id] == true) then
					return -- its icon is made in a later tick
				end
				if i > n or not paint_spot(s, i) then
					s.next = nil
					local grey = 0
					for _, on in ipairs(s.all :: any) do
						grey += if on then 1 else 0
					end
					log(string.format("%s: the whole list, %d of %d on the map, %d found", s.key, #s.ids, n, grey))
					if #s.ids < n and not s.told then
						s.told = true
						UI.notify(F("The game's map only took %d of %d.", #s.ids, n), { title = L(s.name) })
					end
					break
				end
				s.next = i + 1
			end
			return
		end
	end
end

local function unshade(key: string): boolean
	local i = shade_index(key)
	if i == nil then
		return false
	end
	wipe(shades[i])
	table.remove(shades, i)
	log(key .. ": off the map")
	return true
end

local function shade(key: string, name: string, at: { number }, cat: any, spots: { Spot }?, all: boolean?, ahead: { Spot }?): Shade?
	-- What a setting draws again keeps its place in the row, and what comes back from last time counts as the oldest.
	local i = if parts.in_place then shade_index(key) or 1 else nil
	unshade(key)
	local s: Shade = { key = key, name = name, at = at, ids = {}, cat = cat, spots = spots, all = if all then {} else nil, ahead = ahead }
	local n = #at / 4
	for _, o in ipairs(shades) do
		n += #o.at / 4
	end
	while n > MOST_AREAS and #shades > 0 do
		if i == 1 then -- all the others are newer
			log(key .. ": no room on the map")
			return nil
		end
		n -= #shades[1].at / 4
		unshade(shades[1].key)
		i = if i ~= nil then i - 1 else nil
	end
	if all then
		log(string.format("%s: going on the map, %d", key, #at / 4))
	end
	PINS.again()
	paint(s)
	table.insert(shades, i or #shades + 1, s)
	if not all then
		log(string.format("%s: %d of %d areas on the map", key, #s.ids, #at / 4))
	end
	return s
end

-- Destination -----------------------------------------------------------------------------
-- The game's own destination marker: its pin on the map and its route on the radar.

local target_age = 0
local target_x, target_y = 0, 0 -- where its pin is
local here: Spot? = nil -- the spot we sent the player to, until the game counts it

-- A tour: the closest spots of a list, one after the other.
type Tour = { cat: any, stops: { Spot }, i: number, there: boolean }
local tour: Tour? = nil

local function at_target(): boolean
	local d = GameUI.map.destination.get()
	return d ~= nil and math.abs(d.x - target_x) < 5 and math.abs(d.y - target_y) < 5
end

-- Low hints: the circle around the destination stays after you arrive, until the spot is found.
local function looked_for(): Spot?
	local i = shade_index("look")
	return if i ~= nil then (shades[i].spots :: any)[1] else nil
end

local function going(s: Spot?): boolean
	return s ~= nil and (target == s or looked_for() == s)
end

local function clear_target()
	local s = target
	target = nil
	-- a destination the player has set since then is theirs: leave it
	if s ~= nil and at_target() then
		GameUI.map.destination.clear()
		log("destination cleared")
	end
end

local function drop_target()
	clear_target()
	unshade("look")
end

local function set_target(s: Spot)
	local x, y = place(s)
	local ok, why = GameUI.map.destination.set_coords({ x = x, y = y, z = s.z })
	if not ok then
		log("no destination: " .. tostring(why))
		UI.notify(L("The game did not take the destination."), { title = "Leonida Collectibles" })
		return
	end
	target, target_age, here = s, 0, s
	target_x, target_y = x, y
	if vague(s) and tour == nil then
		shade("look", s.name, { x, y, s.z, set.hint }, s.cat, { s })
	else
		unshade("look")
	end
	log(string.format("destination %s (%.1f, %.1f)", s.id, x, y))
end

-- The game has counted the spot the player was sent to: on to the next one.
local function go_on()
	local s = here
	if s == nil or not found[s.id] then
		return
	end
	here = nil
	local was = target
	if was ~= nil and was ~= s then
		return
	end
	drop_target()
	local n = if set.go_on and tour == nil then nearest(s.cat) else nil
	if n ~= nil and GameUI.map.destination.get() == nil then
		set_target(n)
		UI.notify(F("Next: %s, %s.", n.name, where(n)), { title = F("%s done", s.name) })
	end
end

-- Animals and fish: the closest place of each, then the next closest of each, while there is room.
parts.area_pins, parts.area_moved = 200, 2500
function parts.shade_areas(cat: any, view: number)
	local key = "list-" .. cat.id
	local left: { Spot } = {}
	for _, want in ipairs({ false, true }) do
		for _, s in ipairs(cat.spots) do
			if s.areas ~= nil and (found[s.id] == true) == want and (if want then view ~= 1 else view ~= 2) then
				table.insert(left, s)
			end
		end
	end
	if #left == 0 then
		unshade(key)
		UI.notify(L("Nothing here yet."), { title = L(cat.name) })
		return
	end
	local spots: { Spot }, at, used = {}, {}, {} :: { any }
	local kinds, more = #left, true
	while more and (#spots == 0 or #spots + kinds <= parts.area_pins) do
		more = false
		for i, s in ipairs(left) do
			local a = s.areas :: { number }
			local took = used[i] or {}
			used[i] = took
			local best, near = nil :: number?, math.huge
			for j = 1, #a, 4 do
				local dx, dy = a[j] - px, a[j + 1] - py
				local d = dx * dx + dy * dy
				if d < near and not took[j] then
					best, near = j, d
				end
			end
			if best ~= nil then
				took[best], more = true, true
				table.insert(spots, s)
				for k = best, best + 2 do
					table.insert(at, a[k])
				end
				table.insert(at, set.size)
			end
		end
	end
	local on = shade(key, cat.name, at, cat, spots, true)
	if on ~= nil then
		on.view = view;
		(on :: any).from = if more then { px, py } else nil -- not every place fits: drawn again when the player is far from here
	end
end

-- Every found spot of a list, or all of them: those still to find first, in case the game's map gets full.
function parts.same_place(list: { any }, s: any): boolean
	for _, o in ipairs(list) do
		if o.x == s.x and o.y == s.y then
			return true
		end
	end
	return false
end
-- list: by distance, so the same place comes in a row
function parts.one_icon(list: { any })
	for i = #list, 2, -1 do
		if list[i].x == list[i - 1].x and list[i].y == list[i - 1].y then
			table.remove(list, i)
		end
	end
end
local function shade_all(cat: any, view: number)
	if cat.areas then
		parts.shade_areas(cat, view)
		return
	end
	local key = "list-" .. cat.id
	local spots: { Spot }, at, done = {}, {}, 0
	for _, want in ipairs({ false, true }) do
		for _, s in ipairs(cat.spots) do
			if not s.nowhere and (found[s.id] == true) == want and (if want then view ~= 1 else view ~= 2) and (cat.id ~= "race" or not parts.same_place(spots, s)) then
				table.insert(spots, s)
				done += if want then 1 else 0
				for _, v in ipairs({ s.x, s.y, s.z, set.size }) do
					table.insert(at, v)
				end
			end
		end
	end
	if #spots == 0 then
		unshade(key)
		UI.notify(L("Nothing here yet."), { title = L(cat.name) })
		return
	end
	local i = shade_index(key)
	local again = i ~= nil and shades[i].view == view
	local on = shade(key, cat.name, at, cat, spots, true)
	if on == nil then
		return
	end
	on.view = view
	if not again and view == 3 then
		UI.notify(F(if PINS.has_icons(cat.id) then "%d of %d found. The found ones are grey." else "%d of %d found. The found ones are small and faded.", done, #spots), { title = L(cat.name) })
	end
end

-- A list on the map, as its view shows it: the closest ones still to find (1), the found ones (2) or all (3).
local function shade_list(cat: any, view: number)
	if view ~= 1 or cat.areas or set.shown >= 999 then
		shade_all(cat, view)
		return
	end
	local left: { Spot } = {}
	for _, s in ipairs(cat.spots) do
		if not found[s.id] and not s.nowhere then
			s.dist = distance(s)
			table.insert(left, s)
		end
	end
	table.sort(left, function(a: Spot, b: Spot)
		return if a.dist == b.dist then a.id < b.id else a.dist < b.dist
	end)
	parts.one_icon(left)
	local at, spots = {}, {}
	for i = 1, math.min(set.shown, #left) do
		local s = left[i]
		table.insert(spots, s)
		local x, y = place(s)
		for _, v in ipairs({ x, y, s.z, if vague(s) then set.hint else set.size }) do
			table.insert(at, v)
		end
	end
	if #at > 0 then
		local on = shade("list-" .. cat.id, cat.name, at, cat, spots)
		if on ~= nil then
			on.view = 1
		end
	else
		unshade("list-" .. cat.id)
	end
end

-- Everything that still counts for 100%: the closest spots of all those lists together.
local ALL, ALL_MOST, ALL_MOVED = "all-100", 200, 1500
local all_x, all_y, all_fit = 0, 0, false -- where the player was; every one is on the map
local ALSO = { totalstunts = { "jump", "base", "bridge", "knife" }, booksandmagazines = { "bookswap" } } -- lists on other pages
-- The lists that still count for 100%.
function parts.still_counting(): { any }
	local cats: { any }, seen: { [string]: boolean } = {}, {}
	local function take(id: string?)
		local cat = by_id[id or ""]
		if cat ~= nil and not cat.areas and not cat.kinds and not seen[cat.id] then
			seen[cat.id] = true
			table.insert(cats, cat)
		end
	end
	for _, l in ipairs(pct_lines) do
		if not l.done then
			take(l.cat)
			for _, id in ipairs((ALSO :: any)[l.pct] or {}) do
				take(id)
			end
		end
	end
	return cats
end
local function shade_everything()
	read_player()
	local cats: { any } = parts.still_counting()
	-- Sorting thousands takes more steps than VISE allows in a tick: count them by distance, then sort the close ones.
	local all: { Spot }, rings: { number } = {}, {}
	for _, cat in ipairs(cats) do
		for _, s in ipairs(cat.spots) do
			local row: any = s
			if not found[row[1] or s.id] and not s.nowhere then
				local dx, dy = (row[2] or s.x) - px, (row[3] or s.y) - py
				s.dist = math.sqrt(dx * dx + dy * dy)
				local ring = math.min(s.dist // 100, 400) + 1
				rings[ring] = (rings[ring] or 0) + 1
				table.insert(all, s)
			end
		end
	end
	local sum, last = 0, 0
	while sum < math.min(ALL_MOST, #all) do
		last += 1
		sum += rings[last] or 0
	end
	local left: { Spot } = {}
	for _, s in ipairs(all) do
		if s.dist // 100 + 1 <= last or last > 400 then
			table.insert(left, s)
		end
	end
	table.sort(left, function(a: Spot, b: Spot)
		return if a.dist == b.dist then a.id < b.id else a.dist < b.dist
	end)
	parts.one_icon(left)
	local at, spots = {}, {}
	for i = 1, math.min(ALL_MOST, #left) do
		spots[i] = left[i]
		for _, v in ipairs({ left[i].x, left[i].y, left[i].z, set.size }) do
			table.insert(at, v)
		end
	end
	all_x, all_y, all_fit = px, py, #all <= ALL_MOST
	if #spots > 0 then
		shade(ALL, "Everything for 100%", at, spots[1].cat, spots, true)
	else
		unshade(ALL)
		UI.notify(L("All found."), { title = L("Everything for 100%") })
	end
end

local function clear_map()
	for _, s in ipairs(table.clone(shades)) do
		if s.key ~= "look" and s.key ~= "tour" then
			unshade(s.key)
		end
	end
end

-- Whole lists are drawn one a tick: VISE only frees memory between ticks, and stops a script that takes too much in one.
parts.jobs = {} :: { () -> () }
function parts.work()
	if #parts.jobs > 0 and (PINS.api.direct() or not PINS.full()) then
		table.remove(parts.jobs, 1)()
	end
end

-- The lists on the map are kept for the next time the game starts.
local bring_back = 4 -- looks, 5 seconds apart, until those of last time are put back: the game's own counts come in first
parts.last_time = {} :: { string } -- the ones still to be put back, the oldest first
do
	local saved = vise.storage.get("on_map")
	for line in string.gmatch(if type(saved) == "string" then saved else "flamingo:1\nstyle:1\ncard:1", "[^\n]+") do
		table.insert(parts.last_time, line)
	end
end
if set.stores ~= 1 then
	set.stores = 1
	table.insert(parts.last_time, "clothes:1")
	table.insert(parts.last_time, "shoes:1")
	parts.keep_settings()
end
local function remember(off: string?) -- off: the list that was just switched
	local out: { string } = {}
	for _, line in ipairs(parts.last_time) do
		if line ~= ALL and (string.match(line, "^(%a+):") or line) ~= off then -- a list takes ALL off the map, also before it is back
			table.insert(out, line)
		end
	end
	parts.last_time = table.clone(out)
	table.move(parts.extras.aside, 1, #parts.extras.aside, #out + 1, out)
	for _, s in ipairs(shades) do
		if s.key == ALL then
			table.insert(out, ALL)
		elseif string.sub(s.key, 1, 5) == "list-" then
			table.insert(out, s.cat.id .. ":" .. (s.view or 1))
		end
	end
	parts.keep("on_map", table.concat(out, "\n"))
end

local function bring_lists_back()
	if bring_back < 1 or not has_pos then
		return
	end
	bring_back -= 1
	if bring_back > 0 then
		return
	end
	parts.bring(#parts.last_time)
end
function parts.bring(n: number)
	for _ = 1, n do
		table.insert(parts.jobs, function() -- the newest first, so that the oldest are the ones that do not fit
			local line = table.remove(parts.last_time) or ""
			local id, view = string.match(line, "^(%a+):([123])$")
			local cat = by_id[id or ""]
			parts.in_place = true
			if line == ALL and shade_index(ALL) == nil then
				shade_everything()
			elseif parts.extras.away(id) then
				table.insert(parts.extras.aside, line)
			elseif cat ~= nil and shade_index("list-" .. cat.id) == nil then
				shade_list(cat, tonumber(view) :: number)
			end
			parts.in_place = false
		end)
	end
end

-- Draws again what the settings change: all of them, or the one with this spot. The newest first: they may take more room now,
-- and it is the oldest that have to go.
local function shade_again(only: Spot?)
	for at = #shades, 1, -1 do
		local key, cat = shades[at].key, shades[at].cat
		if key == ALL or (string.sub(key, 1, 5) == "list-" and (only == nil or only.cat == cat)) then
			table.insert(parts.jobs, function()
				local i = shade_index(key) -- it may be off the map by now
				parts.in_place = true
				if i ~= nil and key == ALL then
					shade_everything()
				elseif i ~= nil then
					shade_list(cat, shades[i].view or 1)
				end
				parts.in_place = false
			end)
		end
	end
end

-- Loading a save takes our areas away: put them back. Found spots lose theirs.
local function keep_shades()
	for _, s in ipairs(table.clone(shades)) do
		local redo = false
		for i, p in ipairs(s.spots or {}) do
			local all = s.all
			if all == nil then
				redo = redo or found[p.id] == true
			elseif s.view == 1 and s.ids[i] ~= nil and found[p.id] == true then
				redo = true -- this view leaves out what is found
			elseif s.ids[i] ~= nil and all[i] ~= (found[p.id] == true) then -- found, or not after all: its other icon
				local old = s.ids[i]
				if paint_spot(s, i) then
					table.insert(leaving, old)
					log(string.format("%s: %s drawn again, found: %s", s.key, p.id, tostring(all[i])))
				end
			end
		end
		if redo and s.key == "look" then
			unshade("look")
		elseif redo then
			shade_list(s.cat, s.view or 1)
		elseif s.key == ALL and not all_fit and math.abs(px - all_x) + math.abs(py - all_y) > ALL_MOVED then
			shade_everything()
		elseif (s :: any).from ~= nil and s.next == nil and math.abs(px - (s :: any).from[1]) + math.abs(py - (s :: any).from[2]) > parts.area_moved then
			parts.in_place = true
			shade_list(s.cat, s.view or 1)
			parts.in_place = false
		elseif s.ids[1] ~= nil then
			local ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", s.ids[1])
			if ok and x == 0 and y == 0 then
				wipe(s)
				paint(s)
			end
		elseif s.next == nil then
			paint(s)
		end
	end
end

-- Tours -----------------------------------------------------------------------------------

local LEFT_BEHIND = 60 -- metres from a stop, after reaching it: on to the next one

local function left_behind(s: Spot): number
	return LEFT_BEHIND + (if vague(s) then set.hint else 0)
end

local function end_tour()
	tour = nil
	unshade("tour")
end

local function tour_length(a: { Spot }): number
	local n, x, y = 0, px, py
	for _, s in ipairs(a) do
		local sx, sy = place(s)
		n += math.sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
		x, y = sx, sy
	end
	return n
end

-- The closest spots, in an order without needless back and forth: always the next
-- closest, then any stretch that is shorter the other way round is turned.
local function plan_tour(cat: any): { Spot }
	local left: { Spot } = {}
	for _, s in ipairs(cat.spots) do
		if not found[s.id] and not s.nowhere then
			s.dist = distance(s)
			table.insert(left, s)
		end
	end
	table.sort(left, function(a: Spot, b: Spot)
		return if a.dist == b.dist then a.id < b.id else a.dist < b.dist
	end)
	for i = #left, set.tour + 1, -1 do
		left[i] = nil
	end
	local stops: { Spot } = {}
	local x, y = px, py
	while #left > 0 do
		local best, at = math.huge, 1
		for i, s in ipairs(left) do
			local sx, sy = place(s)
			local d = (sx - x) ^ 2 + (sy - y) ^ 2
			if d < best then
				best, at = d, i
			end
		end
		local s = table.remove(left, at) :: Spot
		table.insert(stops, s)
		x, y = place(s)
	end
	local better = true
	while better do
		better = false
		for i = 1, #stops - 1 do
			for j = i + 1, #stops do
				local try = table.clone(stops)
				for k = 0, j - i do
					try[i + k] = stops[j - k]
				end
				if tour_length(try) < tour_length(stops) - 1 then
					stops = try
					better = true
				end
			end
		end
	end
	return stops
end

local function go_to_stop()
	local t = tour
	if t == nil then
		return
	end
	while t.stops[t.i] ~= nil and found[t.stops[t.i].id] do
		t.i += 1
	end
	local s = t.stops[t.i]
	if s == nil then
		UI.notify(L("That was the last stop."), { title = L(t.cat.name) })
		log("tour finished")
		end_tour()
		return
	end
	t.there = false
	local at, ahead = {}, {}
	for i = t.i, #t.stops do
		local p = t.stops[i]
		table.insert(ahead, p)
		local x, y = place(p)
		for _, v in ipairs({ x, y, p.z, if vague(p) then set.hint else set.size }) do
			table.insert(at, v)
		end
	end
	shade("tour", t.cat.name, at, t.cat, nil, nil, ahead)
	set_target(s)
	if target ~= s then
		end_tour()
		return
	end
	UI.notify(F("Stop %d of %d: %s", t.i, #t.stops, s.name), { title = L(t.cat.name) })
end

local function start_tour(cat: any)
	local stops = plan_tour(cat)
	if #stops == 0 then
		UI.notify(L("Nothing here has a place to go to."), { title = L(cat.name) })
		return
	end
	tour = { cat = cat, stops = stops, i = 1, there = false }
	log(string.format("tour of %s: %d stops, %.1f km", cat.id, #stops, tour_length(stops) / 1000))
	go_to_stop()
end

local function follow_tour()
	local t = tour
	if t == nil then
		return
	end
	local s = t.stops[t.i]
	if found[s.id] then
		if target == s then
			clear_target()
		end
		go_to_stop()
	elseif t.there then
		if has_pos and distance(s) > left_behind(s) then
			t.i += 1
			go_to_stop()
		end
	elseif target ~= s then
		log("tour left") -- the player chose something else
		end_tour()
	end
end

-- The hint area has changed, or one spot (s) was shown or hidden again: everything on the map follows.
local function hints_changed(s: Spot?)
	shade_again(s)
	local t = tour
	if t ~= nil then
		if s == nil or t.stops[t.i] == s then
			go_to_stop()
		end
		return
	end
	local now = target or looked_for()
	if now ~= nil and (s == nil or s == now) then
		set_target(now)
	end
end

local told: { [string]: boolean } = {} -- spots the player got a message about

-- The shortcut to the closest spot -----------------------------------------------------------
-- Of the lists on the map; with none there, of everything that still counts for 100%. Pressed again: the next closest.

parts.passed = {} :: { [string]: boolean } -- the ones the player did not want
parts.sent = nil :: Spot? -- where the shortcut sent the player last
function parts.go_closest()
	read_player()
	if not has_pos then
		return
	end
	local passed = parts.passed
	local sent: Spot? = parts.sent
	if sent ~= nil and (target == sent or (target == nil and distance(sent) < left_behind(sent))) then -- on the way, or there already
		passed[sent.id] = true
	else
		table.clear(passed)
	end
	local from: { any } = {}
	for _, s in ipairs(shades) do
		if string.sub(s.key, 1, 5) == "list-" and s.view ~= 2 then
			table.insert(from, s.cat)
		end
	end
	local listed = #from > 0
	if not listed then
		from = parts.still_counting()
	end
	local best: Spot? = nil
	for _ = 1, 2 do
		local best_d = math.huge
		best = nil
		for _, cat in ipairs(from) do
			for _, s in ipairs(cat.spots) do
				local row: any = s
				local dx, dy = (row[2] or s.x) - px, (row[3] or s.y) - py
				local d = dx * dx + dy * dy
				if d < best_d and not found[s.id] and not s.nowhere and not passed[s.id] then
					best, best_d = s, d
				end
			end
		end
		if best == nil or best ~= target then
			break
		end
		passed[best.id] = true -- a tour or the menu leads there already: the next one
	end
	if best == nil then
		local again = next(passed) ~= nil
		table.clear(passed)
		parts.sent = nil
		UI.notify(L(if again then "That was the last one. Press again to start over." else "All found."),
			{ title = if listed and #from == 1 then L(from[1].name) else "Leonida Collectibles" })
		return
	end
	if tour ~= nil then
		end_tour()
	end
	set_target(best)
	if target == best then
		parts.sent = best
		told[best.id] = true -- no "nearby" message for it as well
		UI.notify(best.name .. ", " .. where(best), { title = L(best.cat.name) })
		log("closest: " .. best.id)
	end
end

-- Minimap ---------------------------------------------------------------------------------
-- The closest collectibles still to find, as small pins that follow the player, and a message about each.

local NEAR_CATS = { "waink", "card", "doubloon", "ocio", "watch", "playlist", "style", "book", "flamingo", "underwater", "tag", "mural", "art", "kirk", "wyman", "bottle" }
local MINI_MOST = 20 -- pins at once
local SAY_PAUSE = 15 -- seconds between two messages
local say_age = 0
local mini: { [string]: { id: number, x: number, y: number, z: number } } = {} -- by spot
local mini_best: { Spot } = {} -- what is on the minimap, the closest first
local mini_wait, mini_n = 0, -1

local function near_say(menu_open: boolean)
	say_age += 1 -- called twice a second
	if not set.say or menu_open or not has_pos or say_age < SAY_PAUSE * 2 then
		return
	end
	for _, s in ipairs(mini_best) do
		if not told[s.id] and not found[s.id] and s ~= target then
			told[s.id] = true
			say_age = 0
			UI.notify(if vague(s) then F("%s is close. Look around.", s.name) else s.name .. ", " .. where(s), { title = L(s.cat.name) })
			log("nearby: " .. s.id)
			return
		end
	end
end

local function mini_clear()
	for _, p in pairs(mini) do
		PINS.remove(p.id)
	end
	table.clear(mini)
	table.clear(mini_best)
end

parts.extras.use({ shades = shades, off = unshade, mini = mini_clear, back = function(lines: { string })
	table.move(lines, 1, #lines, #parts.last_time + 1, parts.last_time)
	if bring_back < 1 then -- else they come with those of last time
		parts.bring(#lines)
	end
end })

function parts.reset_settings() -- everything as after the first install. Ticks, revealed missions and the lists on the map stay.
	parts.read_settings(nil)
	set.stores = 1
	parts.apply_settings()
	parts.binds.refresh()
	use_glyphs()
	parts.use_keys()
	parts.pages_changed(parts.pages.reset) -- saves them too
	mini_clear()
	parts.pages_due, parts.redraw, parts.redraw_hint = true, 0.3, true
	log("settings: all back to default")
	UI.notify(L("All settings are back to default."), { title = L("Reset Settings") })
end

-- What they are picked from: the lists that are on the map, as these pins show there too. With none, every kind.
local function mini_from(): { { Spot } }
	local out = {}
	for _, s in ipairs(shades) do
		if s.key == ALL then
			table.insert(out, s.spots or {})
		elseif string.sub(s.key, 1, 5) == "list-" and s.view ~= 2 and not s.cat.areas and not s.cat.shop then -- stores are on the minimap already
			table.insert(out, s.cat.spots)
		end
	end
	if #out == 0 then
		for _, id in ipairs(NEAR_CATS) do
			if by_id[id] ~= nil and not parts.extras.away(id) then
				table.insert(out, by_id[id].spots)
			end
		end
	end
	return out
end

local function mini_tick() -- twice a second; works on every fourth
	mini_wait += 1
	if mini_wait < 4 then
		return
	end
	mini_wait = 0
	local most = MINI_MOST
	if set.reach == 0 or not has_pos then
		if next(mini) ~= nil then
			mini_clear()
			log("minimap: off")
		end
		mini_n = -1
		return
	end
	-- the closest ones, in order
	local reach = set.reach * set.reach
	local best: { Spot }, far = {}, {} :: { number }
	for _, from in ipairs(mini_from()) do
		for _, s in ipairs(from) do
			local dx, dy = s.x - px, s.y - py
			local d = dx * dx + dy * dy
			local n = #best
			if d <= reach and (n < most or d < far[n]) and not found[s.id] and not s.nowhere and not parts.same_place(best, s) then
				local i = n + 1
				while i > 1 and far[i - 1] > d do
					i -= 1
				end
				table.insert(best, i, s)
				table.insert(far, i, d)
				best[most + 1], far[most + 1] = nil, nil
			end
		end
	end
	mini_best = best
	local keep: { [string]: boolean } = {}
	for _, s in ipairs(best) do
		local x, y = place(s)
		local was = mini[s.id]
		keep[s.id] = true
		if was ~= nil and (was.x ~= x or was.y ~= y or PINS.gone(was.id)) then -- shown exactly now, or a save was loaded
			PINS.remove(was.id)
			mini[s.id], was = nil, nil
		end
		if was == nil and not PINS.ready(s.cat.id, false) then
			mini_wait = 4 -- its icon is made the next time, half a second from now
		elseif was == nil then
			local id = pin(s.cat, s.name, false, x, y, s.z, if vague(s) then set.hint else 1, s)
			if id ~= nil then
				PINS.far(id)
				mini[s.id] = { id = id, x = x, y = y, z = s.z }
			end
		end
	end
	for id, p in pairs(mini) do
		if not keep[id] then
			PINS.remove(p.id)
			mini[id] = nil
		end
	end
	if mini_n ~= set.reach then
		mini_n = set.reach
		log(string.format("minimap: within %d m, %d close", mini_n, #best))
	end
end

-- The menu -------------------------------------------------------------------------------

local X, Y, W = 48, 44, 640
local ROW_H = 54
local HEAD_H = 150
local ROWS = 10 -- at once; longer pages and lists scroll
local H = HEAD_H + ROW_H * ROWS + 140
local PAD = 28
local ENOUGH = 355 -- pieces, of the 360 that fit in a frame: past this, bars and marks are left out

local C = LOOK.colours
-- The icon of each page, and of the lines that are not a list.
parts.PAGE_ICONS = { ["What Next"] = "race", ["Story & Tasks"] = "story", Crime = "gang", ["Vehicles & Weapons"] = "vehicle", ["Nature & Sea"] = "animal", Collectibles = "card", Misc = "map", Activities = "activities", Discovery = "discover",
	Stunts = "stunts", Extras = "extras", More = "more", Trophies = "trophy", Missables = "watch", Clothing = "clothes", Sessions = "clock", Map = "map", Settings = "gear", ["Icon Colours"] = "art" }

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
		table.insert(waiting, { title = title, body = body, age = 0, time = 4 + #body / 15 })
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
parts.FILTERS = { "To find", "Found", "All" }

-- A list folds out under its line, one at a time: open_cat is the list, parts.open_line its line, and parts.at where the
-- player is: "line", "sort" or "show" (the rows on top of the list: its order and its view) or "spot". line_i is then still its line.
-- parts.how: the order of the list, parts.sorts: the ones it can have, parts.tops: how many rows are on top of it.
local open_cat: any = nil
parts.at = "line"
parts.fold_age = 0
parts.how, parts.sorts, parts.tops = "near", {}, 1
local filter = 1
local page_i, line_i, spot_i, top_row = 1, 1, 1, 1
local list: { Spot } = {}
local age = 0
parts.page_top = 1 -- where the page was before a list was opened
local near_line: any, near_text = nil, "" -- the closest spot of the line picked

-- Does the wide menu show? And is its list of vehicles open, with categories and orders of its own?
function parts.wide_there(): boolean
	return parts.wide.on() and not parts.off["wide keys"] and not parts.off["wide page"]
end
function parts.is_cars(): boolean
	return parts.cars.on(open_cat) and parts.wide_there()
end

local function build_list()
	parts.listed = true
	local cars = parts.is_cars()
	local filter = if cars then set.car_filter else filter -- the vehicles have their own
	parts.folds.off.card = set.card_sets == false or nil
	for _, id in ipairs(parts.folds.ids) do
		parts.folds.off[id] = set[id .. "_sets"] == false or nil
	end
	if open_cat.fixed then -- the missables have their own order, under headings
		parts.sorts, parts.how, parts.tops = { "name" }, "name", if open_cat.bare then 0 else 1
		if open_cat.bare then
			parts.pages.rows(list, parts.page_icons)
		elseif open_cat.missions then
			parts.missions.rows(open_cat, filter, list)
		elseif open_cat.wear ~= nil then
			parts.clothes.rows(open_cat, filter, list)
		else
			parts.missed.rows(open_cat, filter, list)
		end
		spot_i = math.clamp(spot_i, 1, math.max(1, #list))
		parts.past_head(1)
		return
	end
	if open_cat == parts.search.cat and parts.wide_there() then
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
	local rank = open_cat.rank -- a search: how well each one matches
	if rank ~= nil then
		parts.search.count()
	end
	local skip = if open_cat == near_cat then parts.extras.skip else nil
	for _, s in ipairs(open_cat.spots) do
		local got = parts.linked.got(s.id, found)
		if (filter == 3 or got == (filter == 2)) and (skip == nil or not skip[s.cat.id]) then
			s.dist = if rank ~= nil then math.min(distance(s), 9e6) + (rank[s.id] or 0) * 1e7 else distance(s)
			table.insert(list, s)
		end
	end
	if open_cat == near_cat and #list > 400 then
		local rings: { number }, last, kept = {}, 1, 0
		for _, s: any in ipairs(list) do
			local ring = math.min((s[6] or s.dist) // 100, 400) + 1
			rings[ring] = (rings[ring] or 0) + 1
		end
		while last < 401 and kept < CLOSEST * 3 do -- some of them go again below: the same thing at two places
			kept += rings[last] or 0
			last += 1
		end
		local few: { Spot } = {}
		for _, s: any in ipairs(list) do
			if math.min((s[6] or s.dist) // 100, 400) + 1 < last or last > 400 then
				table.insert(few, s)
			end
		end
		table.clear(list)
		table.move(few :: any, 1, #few, 1, list :: any)
	end
	parts.linked.once(list)
	table.sort(list, function(a: Spot, b: Spot)
		return if a.dist == b.dist then a.name < b.name else a.dist < b.dist
	end)
	if open_cat == near_cat then
		for i = #list, CLOSEST + 1, -1 do
			list[i] = nil
		end
	end
	parts.sorts = parts.sort.choices(open_cat)
	parts.how = if table.find(parts.sorts, set.sort) ~= nil then set.sort else parts.sorts[1]
	parts.tops = if #parts.sorts > 1 then 2 else 1
	if not cars then
		parts.sort.list(list, open_cat, parts.how, L)
	end
	if cars then
		parts.cars.rows(list, open_cat)
	end
	if parts.folds.on(open_cat) and parts.wide_there() then
		spot_i = parts.folds.rows(open_cat, list, found) or spot_i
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
	local i = if open_cat ~= nil then table.find(PAGES[page_i].lines, parts.open_line) else nil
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

local function keep_in_view()
	local fold, n = parts.fold()
	local i, all = parts.row(), #PAGES[page_i].lines + n
	-- the line of a long list stays on top of it, so a row less is seen there
	top_row = math.clamp(top_row, math.max(1, i - ROWS + 1), if parts.at == "line" then i else math.max(1, i - 1))
	top_row = math.clamp(top_row, 1, math.max(1, all - ROWS + 1))
end

function parts.fold_in()
	if open_cat == nil then
		return
	end
	if open_cat == parts.search.cat then
		filter = parts.filter
	end
	if parts.at ~= "line" then
		top_row = parts.page_top
	end
	open_cat, parts.open_line, parts.at = nil, nil, "line"
	keep_in_view()
end

function parts.fold_out(cat: any, line: any)
	parts.fold_in()
	parts.page_top = top_row
	open_cat, parts.open_line, parts.at, parts.fold_age = cat, line, "spot", 0
	spot_i = 1
	build_list()
	local fold, n = parts.fold()
	top_row = math.max(top_row, fold + math.min(n, 8) + 1 - ROWS) -- more than its first row can be seen
	keep_in_view()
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
	if open_cat ~= nil then -- it can also change with the menu closed
		build_list()
	end
	return got
end
function parts.turn(to: number, hidden: boolean?)
	parts.fold_in()
	if to > parts.pages.n and hidden then -- a line that leads to a hidden page still does
		page_i, line_i, top_row = to, 1, 1
	else
		page_i, line_i, top_row = (to - 1) % parts.pages.n + 1, 1, 1
	end
	parts.order_page()
end

-- To an entry of the missables: on the timeline, or in the list of its chapter.
function parts.show_missable(s: any)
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
				parts.wide.to_entry()
				return
			end
		end
	end
end

function screen._opened(self: any)
	self.is_open = true
	age = 0
	read_player()
	read_pages()
	if open_cat == nil then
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
	keep_in_view()
end

function screen._closed(self: any)
	parts.binds.listen.stop()
	parts.search.leave()
	parts.search.wanted = false
	parts.asking = nil
	parts.wide.rest()
	parts.sort.rest()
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
local function report()
	local mine = 0
	for _ in pairs(ticked) do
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
	log(string.format("report: Leonida Collectibles 1.2.1 (CompletionistVI %s) on %s, text from the %s font, natives %s", VERSION, if PS5 then "PS5" else "PC",
		Draw.font_source(), tostring(vise.native.available())))
	log("report: settings " .. table.concat(parts, " ") .. " sort=" .. set.sort)
	log(string.format("report: %s%% done, %d of %d spots found, %d ticked by hand, %d of %d lists read, position %s",
		if overall ~= nil then string.format("%.1f", overall) else "?", near_cat.found, near_cat.total, mine, #synced - waiting, #synced,
		if has_pos then string.format("%.0f %.0f", px, py) else "unknown"))
	log(string.format("report: destination %s, tour %s, %d areas on the map", if target ~= nil then target.id else "none",
		if tour ~= nil then tour.cat.id else "none", #shades))
	UI.notify(L(if PS5 then "Details were added to /data/completionist/log.txt. Send that file with your report."
		else "Details were added to vise.log. Now run report.bat from the mod's download: it shows what it packs before anything becomes public."), { title = "Leonida Collectibles" })
end

-- Ticks from your other copy of the mod (PC <-> PS5). On PS5 the loader puts them in "import";
-- on PC the small completionist_import.luau script sends them.
local brought, brought_told = 0, true
local function take_ticks(text: any): number
	local n = 0
	if type(text) == "string" then
		for id in string.gmatch(text, "[^\n]+") do
			if not ticked[id] and string.sub(id, 1, 7) ~= "trophy:" then -- trophies are not shared between the two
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
vise.events.on("completionist_import", function(text: any)
	if type(text) == "string" then
		table.insert(parts.imports, text) -- taken on our own tick
	end
end)
local function take_imports()
	while #parts.imports > 0 do
		parts.owed = (parts.owed or 0) + take_ticks(table.remove(parts.imports, 1))
		if parts.unsaved == nil then -- only what is saved: the other file is emptied then. Else it asks again
			vise.events.emit("completionist_import_done", parts.owed)
			parts.owed = 0
		end
	end
	if not brought_told and parts.quiet < 4 then
		parts.quiet += 1 -- more may come: they are sent a few hundred at a time
	elseif not brought_told then
		brought_told = true
		UI.notify(F("%d ticks were brought over from your other copy of the mod.", brought), { title = "Leonida Collectibles" })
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

local function on_map(cat: any): boolean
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
	return not cat.mixed and placed(cat)
end

-- Search: what its module needs from the menu.
parts.menu = { L = L, F = F, log = log, fold = fold, capitals = capitals, where = where, vague = vague, distance = distance, found = found,
	lists = cats, box = { x = X, y = Y, w = W, h = H }, screen = screen, show = function()
		parts.fold_in()
		parts.filter = filter
		filter = 3 -- found or not, it is what was asked for
		parts.fold_out(parts.search.cat, PAGES[page_i].lines[line_i])
	end } :: any
function parts.menu.wide(): boolean
	return parts.wide_there()
end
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
		local text = L("The game ticks this one itself. Is it wrong? Please send a report: Settings, Report a Problem.")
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
	parts.ask(if all ~= nil then parts.linked.title(s.name) else s.name, on, L(c.name), function()
		log((if on then "by hand, found: " else "by hand, not found: ") .. s.id)
		for _, one in ipairs(all or { s }) do
			set_found(one, on)
		end
		if on and (c.kind ~= nil or c.base ~= nil) and not parts.told_own[c.id] then
			parts.told_own[c.id] = true
			UI.notify(L("Ticked in this list. The count on the page is the game's own: it goes up when the game ticks it."), { title = L(c.name) })
		end
		if going(s) then
			drop_target()
		end
		if here == s then
			here = nil
		end
		if open_cat ~= nil then
			build_list()
		end
	end)
end

function screen.update(_self: any, dt: number): boolean
	age += dt
	news_age += dt
	parts.fold_age += dt
	if parts.answer(dt) then
		return true
	end
	local lines = PAGES[page_i].lines
	if parts.search.wanted then -- Enter came before the search was through: a moment more
		parts.search.step()
		if parts.search.done then
			parts.search.wanted = false
			parts.menu.show()
		end
		return true
	end
	if open_cat ~= nil and parts.fold() == 0 then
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
	if open_cat ~= nil and open_cat.bare and parts.at == "spot" then -- the pages: shown or not, and where
		local name = if list[spot_i] ~= nil then (list[spot_i] :: any).page else nil
		if name == nil or Input.pressed("back") then
			parts.fold_in()
		elseif Input.pressed("accept") then
			if parts.pages_changed(function(): any
				return parts.pages.toggle(name)
			end) == false then
				UI.notify(L("This page always stays, so that you can bring the others back."), { title = L("Menu Pages") })
			end
		elseif Input.pressed("left") or Input.pressed("right") then
			spot_i = parts.pages_changed(function(): any
				return parts.pages.move(name, if Input.pressed("left") then -1 else 1)
			end)
		elseif Input.pressed("extra") then
			parts.pages_changed(parts.pages.reset)
		end
		keep_in_view()
		return true
	end
	if parts.at == "line" then
		local line = lines[line_i]
		local cat = by_id[line.cat or ""]
		if line.action ~= nil and Input.pressed("accept") then
			if line.action == "report" then
				report()
			elseif line.action == "reset" then
				parts.ask(L("Your ticks stay as they are."), true, "Settings", parts.reset_settings)
				parts.asking.title, parts.asking.verb = "Reset all settings?", "Reset"
			elseif line.action == "newest" and line.state ~= nil then -- asked already: the add-on takes one question in 10 seconds
				line.state = line.state
			elseif line.action == "newest" then
				line.state = L("Looking for a newer version...")
				parts.mouse.check(function(ok: boolean, version: string?, newer: boolean?)
					log("asked for the newest version: " .. (if ok then tostring(version) else "no answer"))
					line.state = if not ok then L("Couldn't check for updates. Try again later.") elseif newer then F("Version %s is out: run update.bat.", version) else L("You have the newest version.")
					parts.mouse.told_at = vise.perf.now_ms()
				end)
			elseif line.action == "search" then
				parts.search.open()
			elseif line.action == "clear" then
				clear_map()
				table.clear(parts.last_time) -- not those of last time either
				table.clear(parts.extras.aside)
				table.clear(parts.jobs)
				remember()
			else
				if not unshade(ALL) then
					shade_everything()
				end
				remember(ALL)
			end
			read_line(line)
		elseif line.set ~= nil and (Input.pressed("accept") or Input.pressed("right") or Input.pressed("left")) then
			if Input.pressed("accept") and parts.binds.own(line.set.id) then
				parts.binds.listen_to(line.set.id)
			else
				change(line.set, if Input.pressed("left") then -1 else 1)
			end
			read_line(line)
			if line.set.id == "hint" or line.set.id == "shown" or line.set.id == "size" or line.set.id == "rows" or line.set.list ~= nil then
				parts.redraw = 0.3 -- once it stands still: drawing many lists at every step of a held button takes too much memory
				parts.redraw_hint = parts.redraw_hint or line.set.id == "hint" or line.set.id == "rows"
				if line.set.id == "rows" or line.set.list ~= nil then
					mini_clear()
				end
			end
		elseif Input.pressed("accept") and line.trophy ~= nil then
			if line.auto then
				UI.notify(L(if line.count == "others" or line.count == "sets" then "This one is counted from your lists and ticks."
					else "The game's own count says that this one is done."), { title = line.name })
			else
				local on = not found[line.trophy]
				parts.ask(L(line.name), on, "Trophies", function()
					found[line.trophy] = if on then true else nil
					ticked[line.trophy] = found[line.trophy]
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
			UI.notify(parts.missions.mask(L(line.hint)), { title = L(line.name) }) -- a count with no list behind it
		elseif cat ~= nil and can_map(cat) and switched("map") then
			if not unshade("list-" .. cat.id) then
				unshade(ALL) -- only what is picked
				shade_list(cat, 1)
			end
			remember(cat.id)
		elseif Input.pressed("extra") and cat ~= nil and not cat.missions then
			go_nearest(cat)
		elseif Input.pressed("alt") then
			if target ~= nil or tour ~= nil or looked_for() ~= nil then
				end_tour()
				drop_target()
			elseif cat ~= nil and not cat.areas and not cat.missions and not cat.mixed then
				start_tour(cat)
			end
		elseif Input.pressed("back") then
			if open_cat == nil then
				return false
			end
			parts.fold_in()
		end
		keep_in_view()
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
		if not open_cat.areas and (s == nil or s.areas == nil) then
			go_nearest(open_cat)
		elseif s ~= nil and target == s then
			clear_target()
		elseif s ~= nil and not s.nowhere then
			distance(s)
			set_target(s)
		end
	elseif can_map(open_cat) and switched("map") then
		if on_map(open_cat) then
			unshade("list-" .. open_cat.id)
		else
			unshade(ALL)
			shade_list(open_cat, filter)
		end
		remember(open_cat.id)
	elseif s ~= nil and switched("code") and (s.code ~= nil or (set.hint > 0 and s.cat.hidden and not found[s.id])) then
		revealed[s.id] = if revealed[s.id] then nil else true
		hints_changed(s)
	elseif s ~= nil and s.areas ~= nil and Input.pressed("accept") then
		if not unshade(s.id) then
			shade(s.id, s.name, s.areas, s.cat)
		end
	elseif s ~= nil and Input.pressed("accept") and not s.nowhere then
		if going(s) then
			drop_target()
		else
			set_target(s)
		end
	elseif s ~= nil and (s :: any).mission then
		if (Input.pressed("accept") or Input.pressed("right")) and not found[s.id] and set.titles ~= true then
			parts.missions.reveal(s)
			build_list()
		end
	elseif s ~= nil and ((s :: any).shop or (s :: any).garment) and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
		UI.notify(L("The game keeps this itself: it is ticked once you own it."), { title = fold(s.name) })
	elseif s ~= nil and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
		parts.tick(s, nil)
	end
	keep_in_view()
	return true
end

local function bar(x: number, y: number, w: number, part: number)
	Draw.rect(x, y, w, 4, C.track)
	if part > 0 then
		Draw.rect(x, y, math.max(4, w * math.min(1, part)), 4, if part >= 0.9999 then C.good else C.accent)
	end
end

local function star(x: number, y: number, size: number, c: any)
	if not LOOK.icon("nextup", x, y, size, c) then
		Draw.rect(x + size * 0.2, y + size * 0.2, size * 0.6, size * 0.6, c, 45)
	end
end

-- The rows. The writing goes first, then the icons of all rows, then their bars, then the marks: a full frame then
-- misses a mark, not a name.
type Row = { label: string, value: string, icon: string?, tint: { number }?, on: boolean, dim: boolean?, done: boolean?, part: number?, marks: { { any } }?, set: boolean?,
	fold: string?, -- it has a list: the sign at its end ("fold" when that is open)
	inside: boolean?, -- a row of the open list
	split: boolean? } -- the first one of the next set
local function letters(s: string): number
	return #(string.gsub(s, "%s", ""))
end
local function rows(a: { Row })
	-- Every letter is a piece. When they would not all fit, the longest names get shorter, so that none is missing;
	-- the one picked stays whole.
	local room = ENOUGH - Draw.count() - 3 -- the row picked is three
	local long = 0
	for _, l in ipairs(a) do
		room -= (if l.done and not l.on then 1 else letters(l.value)) + 1 + (if l.set and l.on then 2 else 0) + (if (l.part or 0) > 0 then 1 else 0) + (if l.fold ~= nil then 1 else 0) + (if l.split then 1 else 0) + (if l.part ~= nil then 1 else 0) + #(l.marks or {})
		if l.on then
			room -= letters(l.label)
		else
			long = math.max(long, letters(l.label))
		end
	end
	while long > 8 and not parts.free.open do
		local sum = 0
		for _, l in ipairs(a) do
			sum += if l.on then 0 else math.min(letters(l.label), long)
		end
		if sum <= room then
			break
		end
		long -= 1
	end
	if not parts.free.open then
		long = parts.free.steady(PAGES[page_i].name .. top_row .. (if open_cat ~= nil then open_cat.id else ""), long)
	end
	for _, l in ipairs(a) do
		if not l.on and letters(l.label) > long then
			local s = l.label
			while letters(s) > long - 2 do
				s = string.sub(s, 1, -2)
			end
			l.label = (string.gsub(string.gsub(s, "[\xC2-\xDF]$", ""), "[%s%(]+$", "")) .. ".." -- not half a letter
		end
	end
	local later: { { () -> () } } = { {}, {}, {}, {} }
	for n, l in ipairs(a) do
		local y = Y + HEAD_H + (n - 1) * ROW_H
		local on = l.on
		local up = if l.part ~= nil then 5 else 0
		local left, right = X + PAD + (if l.inside then 34 else 0), X + W - PAD
		local tx = left + 44
		if l.fold ~= nil then
			local at = right - 18
			table.insert(later[2], function()
				LOOK.icon(l.fold :: string, at, y + 16 - up, 20, if on then C.ink elseif l.fold == "fold" then C.accent else C.soft)
			end)
			right -= 28
		end
		if l.split then
			table.insert(later[3], function()
				Draw.rect(left, y - 1, right - left, 2, C.line)
			end)
		end
		if on then
			LOOK.pill(X + 12, y + 1, W - 24, ROW_H - 2, C.accent)
		end
		local w = 24
		if l.done and not on then -- a tick says it all
			table.insert(later[1], function()
				LOOK.icon("check", right - 24, y + 13 - up, 24, C.good)
			end)
		elseif l.set and on then
			LOOK.icon("forth", right - 16, y + 18, 18, C.ink)
			w = parts.free.text(l.value, right - 24, y + 15, { size = 22, color = C.ink, align = "right", face = "bold" })
			LOOK.icon("back", right - 24 - w - 24, y + 18, 18, C.ink)
			w += 48
		elseif l.value ~= "" then
			w = parts.free.text(l.value, right, y + 16 - up, { size = 22, color = if on then C.ink elseif l.set then C.accent else C.soft, align = "right" })
		end
		local marks = l.marks or {}
		local lw = parts.free.text(l.label, tx, y + 13 - up, { size = 25, color = if on then C.ink elseif l.dim then C.soft else C.text,
			max_width = right - tx - w - 16 - #marks * 26 })
		if l.icon ~= nil then
			table.insert(later[1], function()
				LOOK.icon(l.icon :: string, left, y + 11, 32, if on then C.ink elseif l.tint ~= nil then l.tint elseif l.dim then C.soft else C.accent)
			end)
		end
		local part, bar_to = l.part, X + W - PAD
		if part ~= nil then
			if part > 0 then
				table.insert(later[2], function()
					Draw.rect(tx, y + ROW_H - 12, math.max(4, (bar_to - tx) * part), 4, if on then C.ink elseif part >= 0.9999 then C.good else C.accent)
				end)
			end
			table.insert(later[4], function()
				Draw.rect(tx + (bar_to - tx) * part, y + ROW_H - 12, (bar_to - tx) * (1 - part), 4, if on then { C.ink[1], C.ink[2], C.ink[3], 0.25 } else C.track)
			end)
		end
		for i, m in ipairs(marks) do
			table.insert(later[3], function()
				LOOK.icon(m[1], tx + lw + 8 + (i - 1) * 26, y + 16 - up, 20, if on then C.ink else m[2])
			end)
		end
	end
	for _, kind in ipairs(later) do
		for _, f in ipairs(kind) do
			if Draw.count() >= ENOUGH then
				return
			end
			f()
		end
	end
end

-- Where the rows shown are in a longer page or list.
local function scroll_bar(n: number) -- n: how many rows there are
	if n > ROWS then
		local track = ROWS * ROW_H
		local h = math.max(30, track * ROWS / n)
		Draw.rect(X + W - 7, Y + HEAD_H + (track - h) * (top_row - 1) / (n - ROWS), 4, h, C.soft)
	end
end

-- A button's name; with PlayStation names its symbol. Returns the width. Outlines are a shape with a smaller one on
-- top: the game draws a limited number of pieces.
local function button_name(action: string, x: number, y: number): number
	if action == "left" or action == "right" then -- an arrow: the same on keys and pads
		LOOK.icon(if action == "left" then "back" else "forth", x, y + 3, 18, C.accent)
		return 18
	end
	local name = Input.name(action)
	local ps = glyphs_now == "ps" and Input.device() == "pad"
	if ps and name == "Square" then
		Draw.rect(x, y + 4, 16, 16, C.accent)
		Draw.rect(x + 2.5, y + 6.5, 11, 11, C.panel)
		return 16
	elseif ps and name == "Triangle" then
		Draw.shape("tri_down", x - 2, y - 3, 22, 30, C.accent, 180)
		Draw.shape("tri_down", x + 3, y + 5, 12, 16, C.panel, 180)
		return 18
	elseif ps and name == "O" then
		Draw.shape("circle", x, y + 3, 18, 18, C.accent)
		Draw.shape("circle", x + 2.5, y + 5.5, 13, 13, C.panel)
		return 18
	end
	if ps and action == "accept" then
		return parts.free.text(name, x, y - 5, { size = 30, color = C.accent, face = "bold" }) -- a small sign in this font
	end
	return parts.free.text(name, x, y, { size = parts.hint_size, color = C.accent, face = "bold" })
end

local function hints(a: { { string } })
	local x = X + PAD
	local y = Y + H - 40
	local gap, wide = 19, 0
	for _, h in ipairs(a) do
		local one = if h[1] == "left" or h[1] == "right" then 18 else parts.free.text(Input.name(h[1]), 0, 0, { size = 20, face = "bold", measure = true })
		wide += one + 7 + parts.free.text(L(h[2]), 0, 0, { size = 20, measure = true })
	end
	parts.hint_size = 20
	if #a > 1 and wide + gap * (#a - 1) > W - PAD * 2 then
		gap = math.max(12, (W - PAD * 2 - wide) / (#a - 1))
		parts.hint_size = math.clamp(math.floor(20 * (W - PAD * 2 - gap * (#a - 1)) / wide), 14, 20)
	end
	for _, h in ipairs(a) do
		local w = button_name(h[1], x, y)
		local w2 = parts.free.text(L(h[2]), x + w + 7, y, { size = parts.hint_size, color = C.text })
		x += w + w2 + 7 + gap
	end
end

parts.menu.hints = hints

-- The icon of a line: its list's, or one for what it is.
parts.LINE_ICONS = { Story = "story", ["Optional Tasks"] = "story", ["Narcotics Fenced"] = "drug", ["Jewelry Fenced"] = "watch", ["Marked Bills"] = "payday",
	["Vehicles Fenced"] = "vehicle", Stunts = "stunts", ["All Stunts"] = "stunts", Challenges = "activities", ["Vaults Hit"] = "safe",
	Search = "search", ["Everything for 100%"] = "nextup", ["Clear the Map"] = "map", ["Report a Problem"] = "egg",
	pad = "arcade", near_pad = "near", near_key = "near", box = "nextup", order = "sort", go_on = "race", tour = "explore", theme = "art", lang = "book", reach = "near", say = "range", hint = "discover", shown = "card", size = "golf" }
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
	local right, part = if overall ~= nil then string.format("%.1f%%", overall) else "-", (overall or 0) / 100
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

-- The top: the pages, then the title, a percentage and its bar.
local function head()
	LOOK.panel(X, Y, W, H, HEAD_H - 8)
	local ty = Y + 14
	local key = { size = 18, color = C.soft, face = "bold" }
	local w1 = parts.free.text(Input.name("tab_left"), X + PAD, ty + 7, key)
	local w2 = parts.free.text(Input.name("tab_right"), X + W - PAD, ty + 7, { size = 18, color = C.soft, face = "bold", align = "right" })
	local from, to = X + PAD + w1 + 12, X + W - PAD - w2 - 12
	local n = parts.pages.n
	local step_w = (to - from) / n
	for i = 1, n do
		local x, on = from + (i - 1) * step_w, i == page_i
		if on then
			LOOK.pill(x + 2, ty, step_w - 4, 34, C.accent)
		end
		LOOK.icon(parts.PAGE_ICONS[PAGES[i].name], x + step_w / 2 - 12, ty + 5, 24, if on then C.ink else C.soft)
	end
	local right, part = parts.page_part(PAGES[page_i])
	local w = parts.free.text(right, X + W - PAD, Y + 70, { size = 30, color = C.good, align = "right", face = "bold" })
	parts.free.text(capitals(L(parts.pages.title(PAGES[page_i].name))), X + PAD, Y + 62, { size = 42, color = C.text, face = "condensed", max_width = W - PAD * 2 - w - 16 })
	bar(X + PAD, Y + 122, W - PAD * 2, part)
end

-- A line of the page as a row.
function parts.line_row(l: any, on: boolean): Row
	local plain = l.set ~= nil or l.action ~= nil or l.fixed or (l.trophy ~= nil and l.of == nil)
	local marks = {}
	if l.pct ~= nil and PAGES[page_i] ~= next_page then
		table.insert(marks, { "nextup", C.gold })
	end
	if l.cat ~= nil and (shade_index("list-" .. l.cat) ~= nil) then
		table.insert(marks, { "map", C.good })
	end
	if target ~= nil and target.cat.id == l.cat then
		table.insert(marks, { "near", C.good })
	end
	local open = open_cat ~= nil and l == parts.open_line
	return { label = L(l.name), value = if open and l.action == "search" then "\"" .. parts.search.query .. "\"" else L(l.value or "-"), icon = line_icon(l),
		on = on, dim = not open and (l.done == true or l.dim == true), done = l.done == true,
		tint = if l.trophy ~= nil then parts.trophies.tint(l.grade, C.panel[1] > 128) elseif l.set ~= nil and l.set.list ~= nil then parts.colours.rgb[set[l.set.id]] else nil,
		part = if plain then nil else l.part or 0, marks = marks, set = l.set ~= nil,
		fold = if open then "fold" elseif l.cat ~= nil and l.trophy == nil then "unfold" else nil }
end

-- A row of the open list: its order (if there is a choice) and its view, then come the spots.
function parts.inner_row(row: number, on: boolean): Row
	local i = row - parts.tops
	if i < 0 then
		return { label = L("Sort"), value = parts.sort.name(parts.how, open_cat, L), icon = "sort", on = on, set = true, inside = true }
	elseif i == 0 then
		return { label = L("Show"), value = L(parts.FILTERS[filter]), icon = "discover", on = on, set = true, inside = true }
	end
	local s, above = list[i], list[i - 1]
	if s == nil then
		return { label = L(if filter == 1 then "All found." else "Nothing here yet."), value = "", on = on, dim = true, inside = true }
	end
	local own: any = s
	if own.head then
		return { label = string.upper(L(s.name)), value = own.value, icon = own.icon, on = false, dim = true, inside = true, split = i > 1 }
	elseif own.icon ~= nil then
		return { label = fold(s.name), value = if found[s.id] then "" else own.tag, icon = if found[s.id] then "check" else own.icon, on = on, dim = found[s.id] == true or own.state == "closed", inside = true }
	end
	return { label = fold(s.name), value = (if own.shop and own.count ~= "" then own.count .. "   " else "") .. where(s), icon = if going(s) then "near" elseif s.areas ~= nil and shade_index(s.id) ~= nil then "map"
		elseif filter == 3 and found[s.id] then "check" else s.cat.id, on = on, dim = found[s.id] == true, inside = true,
		split = parts.how == "group" and above ~= nil and parts.sort.group(s, open_cat) ~= parts.sort.group(above, open_cat) }
end

function screen.draw(_self: any, _top: boolean)
	if parts.search.typing then
		return -- it draws the whole menu: the two together are too many pieces for a frame
	end
	Draw.set_alpha(math.min(1, age / 0.12))
	head()
	local shown: { Row } = {}
	local foot = Y + HEAD_H + ROWS * ROW_H + 12
	Draw.rect(X + PAD, foot - 6, W - PAD * 2, 1, C.line)
	local lines = PAGES[page_i].lines
	local fold_at, inner = parts.fold()
	local all, now = #lines + inner, parts.row()
	local seen = if parts.fold_age >= 0.14 then inner else math.min(inner, math.ceil(parts.fold_age / 0.14 * ROWS)) -- it folds out
	local first, last -- the rows of the open list that can be seen
	for k = 1, ROWS do
		local i = top_row + k - 1
		if fold_at > 0 and i > fold_at + seen then
			i += inner - seen
		end
		if i > all then
			break
		elseif fold_at > 0 and i > fold_at and i <= fold_at + inner and k > 1 then
			first, last = first or k, k
			table.insert(shown, parts.inner_row(i - fold_at, i == now))
		else -- a line; the one of a long list stays on top of it
			local n = if fold_at == 0 or i <= fold_at then i elseif i <= fold_at + inner then fold_at else i - inner
			table.insert(shown, parts.line_row(lines[n], i == now))
		end
	end
	if first ~= nil then
		local y = Y + HEAD_H + (first - 1) * ROW_H
		Draw.rect(X + 12, y, W - 24, (last - first + 1) * ROW_H, C.fold)
		Draw.rect(X + PAD + 15, y + 4, 3, (last - first + 1) * ROW_H - 8, C.accent)
	end
	scroll_bar(all)
	local ask = parts.asking
	if ask ~= nil then
		Draw.rect(X + 12, foot - 2, W - 24, Y + H - 50 - foot, C.fold)
		Draw.rect(X + 12, foot - 2, 4, Y + H - 50 - foot, C.accent)
		parts.free.text(L(ask.title or if ask.on then "Tick as found?" else "Remove this tick?"), X + PAD, foot + 6, { size = 26, color = C.accent, face = "bold" })
		parts.free.text(fold(ask.name), X + PAD, foot + 40, { size = 22, color = C.text, max_width = W - PAD * 2 })
		hints({ { "accept", ask.verb or if ask.on then "Tick" else "Remove" }, { "back", "Cancel" } })
		rows(shown)
		return
	end
	if parts.at == "line" then
		local l = lines[line_i]
		local said = parts.notice.foot(now)
		if said ~= nil then
			parts.free.text(fold(said), X + PAD, foot, { size = 20, color = C.good, wrap = W - PAD * 2 })
		elseif news ~= "" and news_age < 8 then
			parts.free.text(news, X + PAD, foot, { size = 20, color = C.good, wrap = W - PAD * 2 })
		else
			local tx = X + PAD
			if l.pct ~= nil then
				star(tx, foot + 1, 20, C.gold)
				tx += 28
			end
			parts.free.text(parts.missions.mask(L(l.hint)), tx, foot, { size = 20, color = C.soft, wrap = X + W - PAD - tx })
		end
		local c = by_id[l.cat or ""]
		if c ~= nil then
			if near_line ~= l then
				near_line, near_text = l, ""
				local s = nearest(c)
				if s ~= nil and has_pos then
					near_text = fold(F("Closest: %s, %s", s.name, where(s)))
				end
			end
			parts.free.text(near_text, X + PAD, Y + H - 72, { size = 20, color = C.text, max_width = W - PAD * 2 })
		end
		local back = { "back", if open_cat ~= nil then "Back" else "Close" } -- an open list is folded in first
		if l.action ~= nil then
			hints({ { "accept", if l.action == "report" then "Save" elseif l.action == "clear" then "Clear" elseif l.action == "search" then "Open" else "Change" }, back })
		elseif l.set ~= nil then
			hints({ { "accept", "Change" }, back })
		elseif l.page ~= nil then
			hints({ { "accept", "Open" }, back })
		elseif l.cat ~= nil or l.trophy ~= nil then
			local h = { { "accept", if l == parts.open_line then "Close" elseif l.trophy == nil then "Open" elseif l.done then "Not done" else "Done" } }
			if l.auto then
				table.clear(h)
			end
			if c ~= nil and near_text ~= "" then
				table.insert(h, { "extra", "Nearest" })
			end
			if target ~= nil or tour ~= nil or looked_for() ~= nil then
				table.insert(h, { "alt", "Clear" })
			elseif c ~= nil and near_text ~= "" and not c.areas and c ~= near_cat then
				table.insert(h, { "alt", "Tour" })
			end
			if c ~= nil and can_map(c) then
				table.insert(h, { "left", if shade_index("list-" .. c.id) ~= nil then "Remove" else "Map" })
			end
			table.insert(h, back)
			hints(h)
		else
			hints({ back })
		end
		rows(shown)
		return
	end
	local cat = open_cat
	if parts.at ~= "spot" then
		parts.free.text(L(if parts.at == "show" then "Which ones this list shows." else "The order of this list, and of the others you open."), X + PAD, foot, { size = 20, color = C.soft, wrap = W - PAD * 2 })
		hints(if cat.areas or not placed(cat) then { { "accept", "Change" }, { "back", "Back" } } else { { "accept", "Change" }, { "extra", "Nearest" }, { "back", "Back" } })
		rows(shown)
		return
	end
	local free = W - PAD * 2
	if can_map(cat) then
		local on = on_map(cat)
		free -= 20 + parts.free.text(if on then L("On the map") .. "  " .. Input.name("map") .. ": " .. L("Remove") else Input.name("map") .. ": " .. L("Show on map"),
			X + W - PAD, Y + H - 72, { size = 20, color = if on then C.good else C.soft, align = "right" })
	end
	local tall = 0 -- the note; a long one needs the line of the count too
	local function count()
		if #list == 0 or tall > 56 then
			return
		end
		if cat.fixed then
			return -- the headings would be counted too
		end
		local at, all = F("%d of %d", spot_i, #list), L("Found") .. ": " .. cat.found .. "/" .. cat.total -- the line has the game's own count
		local both = at .. "    " .. all
		parts.free.text(if parts.free.text(both, 0, 0, { size = 20, measure = true }) <= free then both else at, X + PAD, Y + H - 72, { size = 20, color = C.soft })
	end
	local s = list[spot_i]
	if s ~= nil then
		local note = L(s.note or (if s.kept then "Where you got it." else ""))
		if s.left ~= nil and not found[s.id] then
			note ..= " " .. L(s.left)
		end
		if s.code ~= nil then
			note ..= (if note ~= "" then " " else "") .. (if revealed[s.id] then L(if string.find(s.code, ",") then "Codes: " else "Code: ") .. s.code else F("Press %s to show the code.", Input.name("code")))
		end
		if cat.mixed then
			note = L(s.cat.name) .. (if note ~= "" then ". " else "") .. note
		end
		if vague(s) then
			note = (if cat.mixed then L(s.cat.name) .. ". " else "") .. F("It is somewhere in a circle of %d m. Press %s to show the exact spot.", set.hint, Input.name("code"))
		end
		note = parts.notice.foot(now) or note
		if note ~= "" then
			local _, h = parts.free.text(fold(note), X + PAD, foot, { size = 20, color = C.text, wrap = W - PAD * 2 })
			tall = h
		end
	end
	count()
	if (cat.areas and not (s ~= nil and s.nowhere)) or (s ~= nil and s.areas ~= nil) then -- an animal, also as a match of a search
		hints({ { "accept", if s ~= nil and shade_index(s.id) ~= nil then "Hide areas" else "Show areas" },
			{ "extra", if s ~= nil and target == s then "Clear" else "Route" }, { "alt", "Found" }, { "back", "Back" } })
		rows(shown)
		return
	end
	if cat.bare and s ~= nil then
		hints({ { "accept", if parts.pages.is_off((s :: any).page) then "Show" else "Hide" }, { "left", "Up" }, { "right", "Down" }, { "extra", "Reset" }, { "back", "Back" } })
		rows(shown)
		return
	elseif s ~= nil and (s :: any).mission then
		if found[s.id] or set.titles == true then
			hints({ { "back", "Back" } })
		else
			hints({ { "accept", if parts.missions.open(s) then "Hide" elseif parts.missions.asked(s) then "Press again to reveal" else "Reveal" }, { "back", "Back" } })
		end
		rows(shown)
		return
	elseif s ~= nil and ((s :: any).shop or (s :: any).garment) then
		local h = { { "back", "Back" } }
		if (s :: any).shop then
			table.insert(h, 1, { "extra", "Nearest" })
		end
		if not s.nowhere then
			table.insert(h, 1, { "accept", if going(s) then "Clear" else "Route" })
		end
		hints(h)
		rows(shown)
		return
	end
	if s ~= nil and s.nowhere then
		hints({ { "accept", if found[s.id] then "Not found" else "Found" }, { "back", "Back" } })
		rows(shown)
		return
	end
	hints({ { "accept", if going(s) then "Clear" else "Route" },
		{ "alt", if s ~= nil and found[s.id] then "Not found" else "Found" }, { "extra", "Nearest" }, { "back", "Back" } })
	rows(shown)
end

do
	local draw = screen.draw
	parts.free.Draw = Draw
	function screen.draw(self: any, top: boolean)
		parts.free.begin()
		draw(self, top)
		parts.free.finish()
	end
end

-- The wide menu (completionist_wide): what it needs from here. The menu above stays: for VISE without its layer, and for who wants it.
do
	local update, draw, opened = screen.update, screen.draw, screen._opened
	local seen: { [string]: any } = {} -- the pictures by spot
	local wide: any = parts.wide
	local with: any = { mouse = parts.mouse, row_to = function(row: number)
			parts.go_to(row)
			parts.past_head(1)
		end, set = set, art = parts.art, linked = parts.linked, Input = Input, missions = parts.missions, missed = parts.missed, search = parts.search, PAGES = PAGES, lists = by_id,
		found = found, ticked = ticked, counts = parts.counts, read = parts.is_read, key = function(): string -- between two `: the wide menu draws the button itself
			return if Input.device() == "pad" then "`" .. Input.name("alt") .. "`" else Input.name("alt")
		end, binds = parts.binds, pad_name = parts.pad_name, others = function(s: any): any
			return parts.near.others(s, 3)
		end, version = function(): number -- another one after a tick by hand, and when other lists are on the map
			local n = parts.version
			for _, s in ipairs(shades) do
				n += 10000 * (if s.cat ~= nil then s.cat.total + 1 else 1)
			end
			return n
		end, gangs = function(): number
			return #parts.other_gangs()
		end, stats = parts.stats, needs = parts.needs, revealed = revealed, C = C, L = L, F = F, mask = parts.missions.mask, folds = parts.folds, capitals = capitals, distance = distance, where = where, vague = vague, nearest = nearest,
		can_map = can_map, on_map = on_map, by_set = function(on: boolean, cat: any)
			set[cat.id .. "_sets"] = on
			parts.keep_settings()
		end, going = going, set_target = set_target, drop_target = drop_target, build = build_list, mark = function(s: any): string? -- it is only made further down
			return parts.mark(s)
		end, sure_list = function(id: string): boolean
			return set.manual ~= true and parts.SURE[id] == true
		end, locked = function(s: any): boolean
			return parts.locked(s)
		end, tracking = function(id: string): any
			return parts.tracking(id)
		end, recorded = function(s: any): boolean
			return parts.recorded(s)
		end, icon = line_icon,
		ready = parts.hover.ready, line_row = parts.line_row, inner_row = parts.inner_row, fold = parts.fold, row = parts.row, tick = parts.tick,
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
			return if overall ~= nil then overall / 100 else nil, parts.whole.part(PAGES)
		end,
		go = function(page: any, line: any)
			parts.turn(table.find(PAGES, page) or 1, true)
			line_i = if line ~= nil then table.find(PAGES[page_i].lines, line) or 1 else 1
		end,
		old = function(dt: number): boolean
			return update(screen, dt)
		end,
		state = function(): (number, number, any, any, number, number)
			return page_i, line_i, open_cat, list, spot_i, if parts.is_cars() then set.car_filter else filter
		end,
		asking = function(): any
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
			if not unshade("list-" .. cat.id) then
				unshade(ALL)
				shade_list(cat, view)
			end
			remember(cat.id)
		end,
		shown = function(id: string): boolean
			return shade_index("list-" .. id) ~= nil
		end,
		area = function(s: any): boolean -- an animal: its places on the map, and a route to the closest one. False: both taken away
			if going(s) then
				drop_target()
				unshade(s.id)
				return false
			end
			shade(s.id, s.name, s.areas, s.cat)
			distance(s) -- its place is the closest one now
			set_target(s)
			return true
		end,
		touring = function(): boolean
			return target ~= nil or tour ~= nil or looked_for() ~= nil
		end,
		show_code = function(s: any)
			revealed[s.id] = if revealed[s.id] then nil else true
			hints_changed(s)
		end,
		teleport = parts.go_there,
		said = function(row: number): string?
			return parts.notice.foot(row)
		end,
		picture = function(id: string): (string?, number?, number?)
			local p = seen[id]
			if p == nil then
				local about = if PS5 then nil else parts.hover.about(id)
				local name, w, h = string.match(about or "", "^(%S+) (%d+) (%d+)$")
				p = if name ~= nil then { "completionist_game/" .. name .. ".jpg", tonumber(w), tonumber(h) } else {}
				seen[id] = p
			end
			return p[1], p[2], p[3]
		end,
		clue = function(id: string): string
			local _, clue = parts.hover.about(id)
			return parts.missions.neutral(id) or parts.missions.mask(clue)
		end,
		colour = function(id: string): any
			return parts.colours.rgb[set["colour_" .. id]]
		end,
		title = function(page: any, short: boolean?): string
			local name = parts.pages.title(page.name)
			local tab = "Tab: " .. name -- a shorter word, where the language needs one
			return if short and L(tab) ~= tab then L(tab) else L(name)
		end,
		xbox = function(): boolean
			return glyphs_now == "xbox"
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
	parts.counts.use(with)
	wide.use(with)
	next_page.next = true
	function screen._opened(self: any)
		local s = parts.notice.about()
		opened(self)
		wide.reset()
		if s ~= nil then
			parts.safe("show the missable", parts.show_missable, s)
		end
	end
	function screen.update(self: any, dt: number): boolean
		if not wide.on() or parts.off["wide keys"] or parts.off["wide page"] then
			if parts.binds.listen.on ~= nil then
				parts.binds.listen.tick(dt)
				read_line(PAGES[page_i].lines[line_i])
				return true
			end
			return update(self, dt)
		end
		age += dt
		news_age += dt
		return parts.safe("wide keys", wide.update, dt) ~= false
	end
	function screen.draw(self: any, top: boolean)
		if parts.new_words then -- all words are new: drawing them too is too much for one tick
			return
		end
		if not wide.on() or parts.off["wide keys"] or parts.off["wide page"] then
			draw(self, top)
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
local function hold_weapons(on: boolean)
	local ok_p, player = pcall(Draw.native_call, "PLAYER::PLAYER_ID", "->i32")
	if on and not driving and ok_p and type(player) == "number" then -- in a vehicle L1 is read, and the game would not let it through
		pcall(Draw.native_call, "PLAYER::DISABLE_PLAYER_FIRING", "i32,b->", player, true)
	end
	if on == weapons_held then
		return
	end
	weapons_held = on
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
	Input.use_game_controls = function(readers: { [string]: () -> boolean }, block: (() -> ())?)
		for action, button in pairs({ map = "LT", teleport = "RT", show = "BACK", next = "RS", sets = "RS", reveal = "RS", code = "LS" }) do
			local read = function(): boolean
				if (button == "LT" or button == "RT") and parts.rolling then -- the brake and the accelerator
					return false
				end
				local ok, on = pcall(vise.input.pad_is_down, button :: any)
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
		UI.toggle_open(screen)
	end
	-- In a vehicle the game passes D-pad down on under one name when it is pressed, and under another for a moment when
	-- it is let go: until the stick is let go as well, that is the same press.
	local live = parts.binds.live
	local cards = live.hover_pad ~= "off" and not down and both(live.hover_pad, false)
	if cards and not parts.cards_was and not UI.busy() then
		set.hover = not set.hover
		parts.keep_settings()
		UI.notify(L(if set.hover then "Hover cards on the map are on." else "Hover cards on the map are off."), { title = "Leonida Collectibles" })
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

-- The progress box ------------------------------------------------------------------------

-- The first list on the map.
function parts.on_map(): any
	for _, s in ipairs(shades) do
		if string.sub(s.key, 1, 5) == "list-" then
			return s.cat
		end
	end
	return nil
end
UI.hud(function()
	if not PS5 and not UI.busy() then
		parts.notice.draw(Draw, C, if set.box == "top_right" then 152 else 102)
	end
	if set.box ~= "off" and has_pos and overall ~= nil and not UI.busy() then
		parts.box.draw(set.box, overall, L)
	end
end)

-- Loading: first the save and the game's counts, quickly, then the lists of last time go on the map, then a message.
parts.load = { since = 0, step = 0, redraw = false }
function parts.say_loaded(l: any, late: boolean)
	local icons, lost = 0, 0
	for _, s in ipairs(shades) do
		icons += #s.ids
		local ok, x, y = true, 0, 0
		if s.ids[1] ~= nil then
			ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", s.ids[1])
		end
		if #s.at > 0 and (s.ids[1] == nil or not ok or x == 0 and y == 0) then
			lost += 1
		end
	end
	local text
	if lost > 0 or late then
		text = if icons > 0 then ("Some lists did not load and are missing on the map. Load your save again or restart the game.")
			else "The icons did not load. Load your save again or restart the game."
	elseif PINS.trouble ~= nil then
		text = "The lists are on the map, but without their own icons. A restart of the game may help."
	elseif icons == 0 then
		text = L("Ready. No list is switched on for the map.")
	else
		text = L("Ready.")
		if set.icons == false then
			text ..= " " .. (if parts.icons_button() ~= "off" then F("They are hidden now: press %s on the open map.", parts.icons_button()) else L("They are hidden now, see the settings."))
		end
	end
	if set.story ~= true then
		text ..= " " .. F("Missions are hidden and not tracked, to avoid spoilers. To track them, open the menu (%s) and turn on Story & Tasks in Settings.", parts.open_button())
	end
	-- An older VISE. It can't be asked for its version (vise.version() says 0.2.0 in all of them), so this looks for what the mod uses
	local lacks = parts.lacks(vise)
	if #lacks > 0 then
		text ..= " " .. L("Your VISE lacks something this mod needs. Please update VISE to 1.0.1 or newer: until then, parts of the mod may be missing or not work.")
	end
	log("needs: " .. (if #lacks > 0 then "missing " .. table.concat(lacks, ", ") else "all there"))
	UI.notify(text, { title = "Leonida Collectibles" })
	if parts.moved ~= nil then
		UI.notify(F("VODKA uses %s itself, so your shortcut on it is back to its first key. The menu opens with %s. You can pick other keys in the settings.", table.concat(parts.moved, ", "), parts.open_button()), { title = L("Keybinds") })
		parts.moved = nil
		parts.keep_settings()
	end
	if #parts.binds.listen.trouble > 0 then
		UI.notify(F("Not used from your keybind file, completionist_keys.luau: %s. The keybinds in the menu's settings still work.", table.concat(parts.binds.listen.trouble, ", ")), { title = L("Keybinds") })
	end
	log(string.format("loading: %.0f s, %d icons, %d lists without theirs, late %s: %s", l.since, icons, lost, tostring(late), text))
end
-- What the mod uses and this VISE does not have
function parts.lacks(v: any): { string }
	local out = {}
	for _, name in ipairs({ "ui.draw_rect", "ui.draw_rect_gradient", "ui.draw_image", "ui.draw_text_px", "ui.measure_text_px", "ui.draw_game_atlas",
		"ui.push_clip_rect", "ui.pop_clip_rect", "ui.viewport_size", "ui.on_hud", "gameui.game_atlas", "gameui.mission_flag",
		"input.is_down", "input.pad_is_down", "input.pad_axis", "native.call", "native.available", "native.handle_valid",
		"memory.read", "storage.get", "storage.set", "events.on", "events.emit", "perf.now_ms" }) do
		local group, item = string.match(name, "(.+)%.(.+)")
		local ok, f = pcall(function() return v[group][item] end)
		if not ok or f == nil then
			table.insert(out, name)
		end
	end
	return out
end
function parts.loading(dt: number)
	local l = parts.load
	if l.done then
		parts.check_counts()
		return
	elseif not has_pos then
		return
	end
	l.since += math.min(dt, 0.25)
	l.step += dt
	local known = parts.saves.active or l.since > 8 -- which save it is
	local left = false
	for _, cat in ipairs(synced) do
		left = left or cat.waiting == true
	end
	if known and left then
		if l.step >= 0.1 then
			l.step = 0
			sync_next(nil)
		end
	elseif known and not l.drawn then
		l.drawn = true
		if bring_back > 0 then
			bring_back = 1
			bring_lists_back()
		end
		if l.redraw then
			hints_changed(nil)
		end
	elseif l.drawn then
		local busy = #parts.jobs > 0 or #leaving > 0 or bring_back > 0 or parts.redraw ~= nil
		for _, s in ipairs(shades) do
			busy = busy or s.next ~= nil
		end
		if not busy then
			l.done = true
			parts.say_loaded(l, false)
			return
		end
	end
	if l.since > 90 then
		l.done = true
		parts.say_loaded(l, true)
	end
end
-- Once a game, in the log: what was read, beside the game's own numbers. A few lines a tick, as VISE takes no more.
parts.checked = 0
function parts.check_counts()
	if parts.checked >= #cats or overall == nil then
		return
	end
	for _ = 1, 4 do
		parts.checked += 1
		local cat = cats[parts.checked]
		if cat == nil then
			return
		end
		local own, all, hand = "-", 0, 0
		for _, page in ipairs(PAGES) do
			for _, line in ipairs(page.lines) do
				if page ~= next_page and line.cat == cat.id and (line.stat ~= nil or line.pct ~= nil) and line.n ~= nil then
					own = string.format("%s %d of %d", line.name, line.n, line.of or 0)
				end
			end
		end
		for _, s in ipairs(cat.spots) do
			all += if found[s.id] then 1 else 0
			hand += if ticked[s.id] then 1 else 0
		end
		if parts.added.spots[cat.id] ~= nil then -- which of the new entries the game knows
			local names = {}
			for _, s in ipairs(parts.added.spots[cat.id]) do
				if found[s[1]] then
					table.insert(names, s[1])
				end
			end
			log(string.format("check: %s: %d of the %d new ones: %s", cat.id, #names, #parts.added.spots[cat.id], string.sub(table.concat(names, " "), 1, 180)))
		elseif cat.id == "gang" then -- places of gangs that are not among the 39
			local names = parts.other_gangs()
			log("check: gang: cleared and not among the 39: " .. table.concat(names, " "))
		end
		log(string.format("check: %s: %d of %d, by hand %d%s. The game: %s%s", cat.id, all, #cat.spots, hand,
			if table.find(synced, cat) == nil then ", not read" else "", own, if cat.live ~= nil then string.format(", its list %d of %d", cat.seen or -1, cat.total or -1) else ""))
	end
end

-- The hover cards: drawn by VISE, as scripts stand still while the map is open.
-- A tick by hand. auto: not possible, as the game said that it is found (or it is a store or a mission). nil: it can be ticked.
function parts.mark(s: Spot): string?
	local own: any = s
	if own.shop or own.garment or own.mission then
		return "auto"
	elseif parts.linked.loose[s.id] ~= nil then
		return "none"
	elseif ticked[s.id] or own.what ~= nil and parts.missed.unsure(own) then
		return "hand"
	end
	return if found[s.id] or parts.locked(s) then "auto" else nil
end
-- Lists whose ticks were compared with the game's own count, or name by name, in a running game: what they say is certain.
parts.SURE = {}
for id in string.gmatch("sit bookswap card flamingo hoop meteorite smash bank payday gang style waink underwater jump race challenge gym garage watch animal fish weapon variant standout dive", "%a+") do
	parts.SURE[id] = true
end
function parts.certain(s: any): boolean
	if s.what ~= nil then
		return parts.missed.certain(s)
	elseif s.shop or s.garment or s.mission or s.cat == nil then
		return false
	end
	return parts.SURE[s.cat.id] == true and not s.cat.waiting and not parts.unsure[s.id] and parts.is_read(s.cat.id) and parts.recorded(s)
end
function parts.locked(s: any): boolean -- a tick made by hand can always be taken away
	if set.manual == true or not parts.certain(s) then
		return false
	end
	for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do
		if ticked[id] then
			return false
		end
	end
	return true
end
-- How the entries of a list get their ticks: one text for the whole list, the same words for all of them.
local tracked: { [string]: any } = {}
function parts.tracking(id: string): any
	local cat = by_id[id]
	if cat == nil or cat.bare or cat.fixed or cat.shop or cat.wear ~= nil or id == "near" or cat == parts.search.cat then
		return nil
	elseif cat.steps then
		return { "i", "Partly automatic", "Most of these tick themselves. An entry says so when its tick is not certain. Tick the others by hand." }
	end
	local old, now = tracked[id], vise.perf.now_ms()
	if old ~= nil and now - old.at < 3000 and old.manual == set.manual then
		return old.note
	end
	local n, all = 0, 0
	for _, s: any in ipairs(cat.spots) do
		if parts.linked.loose[s.id] == nil then
			all += 1
			n += if s.mission or parts.recorded(s) then 1 else 0
		end
	end
	local note = if n == 0 then { "i", "Tick by hand", "The mod can't read these from the game, so tick the ones you have yourself." }
		elseif n < all then { "i", "Partly automatic", F("%d of %d entries tick themselves. The mod can't read the others from the game, so tick those by hand.", n, all) }
		else { "i", "Ticks itself", "The game says for each entry whether you have it, also from before the mod. Something is missing or wrong? That is a bug: please send a report (Settings, Report a Problem)." }
	tracked[id] = { at = now, manual = set.manual, note = note }
	return note
end
-- Whether the game has a record of this very one, so that it ticks itself. It can be ticked by hand all the same.
function parts.recorded(s: Spot): boolean
	local own: any = s
	if own.cat.id == "book" then
		return true
	elseif own.key ~= nil and own.cat.proof == false or parts.linked.loose[s.id] ~= nil then
		return false
	elseif own.cat.proved then
		return parts.proof.ticks(s)
	end
	return own.shop == true or own.key ~= nil or own.stat ~= nil or own.burnt ~= nil or own.names ~= nil and #own.names > 0 or own.marks ~= nil and (own.marks[1][1] ~= "robbed" or own.cat.sure == true) or (own.item ~= nil or own.place ~= nil or own.codes ~= nil) and own.cat.sure == true
end
parts.marked = {}
function parts.tick_here(s: Spot, on: boolean)
	log((if on then "on the map, found: " else "on the map, not found: ") .. s.id)
	set_found(s, on)
	table.insert(parts.marked, s)
end
-- The rest of it, once scripts run again.
-- A tick from the map: its icons go with the first tick after the map closes, not with the next look every 5 seconds.
function parts.take_off(spot: Spot)
	for at = #shades, 1, -1 do
		local s: any = shades[at]
		local n = 0
		if s.view == 1 and s.next == nil and s.all ~= nil and s.spots ~= nil and #s.ids == #s.spots and #s.at == #s.spots * 4 then
			for i = #s.spots, 1, -1 do
				if s.spots[i] == spot then
					PINS.remove(s.ids[i])
					table.remove(s.ids, i)
					table.remove(s.spots, i)
					table.remove(s.all, i)
					for _ = 1, 4 do
						table.remove(s.at, i * 4 - 3)
					end
					n += 1
				end
			end
		end
		if n > 0 then
			log(string.format("%s: %s off the map, %d icons left", s.key, spot.id, #s.ids))
			if #s.ids == 0 then
				unshade(s.key)
			end
		end
	end
	if mini[spot.id] ~= nil then
		PINS.remove(mini[spot.id].id)
		mini[spot.id] = nil
	end
end
-- Found since the last look: off the map now, not with the next look every 5 seconds.
function parts.clear_found()
	local n = 0
	for _, cat in ipairs(cats) do
		n += cat.found
	end
	local more = parts.found_before ~= nil and n > parts.found_before
	parts.found_before = n
	if parts.load.done ~= true or not (more or parts.clear_more) then
		return
	end
	local gone: { any }, seen: { [string]: boolean } = {}, {}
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
	for _ = 1, math.min(3, #gone) do
		local best, far = 1, math.huge
		for i, spot in ipairs(gone) do
			local d = distance(spot, true)
			if d < far then
				best, far = i, d
			end
		end
		parts.take_off(table.remove(gone, best) :: any)
	end
end
function parts.on_the_map(cat: any): boolean
	return shade_index("list-" .. cat.id) ~= nil or shade_index(ALL) ~= nil
end
parts.near.use({ lists = synced, all = cats, found = found, shown = parts.on_the_map, spots = parts.sync_some, list = parts.sync_list, at = function(): (number?, number?)
	if not has_pos then
		return nil, nil
	end
	return px, py
end, done = function()
	parts.count_due, parts.count_step = true, nil -- counting goes over every entry there is: on the next tick, not on top of the look itself
end })
parts.near_check = 0.25 -- between two of the other looks

function parts.after_marks()
	for _, s in ipairs(parts.marked) do
		if found[s.id] then
			parts.take_off(s)
		end
	end
	if #parts.marked > 0 then
		keep_shades() -- the views with grey icons
		for _, s in ipairs(parts.marked) do
			if not found[s.id] then
				shade_again(s) -- to be found again: back on the map
			end
		end
	end
	for _, s in ipairs(parts.marked) do
		if going(s) then
			drop_target()
		end
		if here == s then
			here = nil
		end
	end
	if #parts.marked > 0 then
		table.clear(parts.marked)
		if open_cat ~= nil then
			build_list()
		end
	end
end
function parts.go_there(s: any): string?
	return parts.teleport.go(s.x, s.y, s.z, function(there: boolean)
		log((if there then "teleported to " else "no teleport, the place did not load: ") .. s.id)
		if not there then
			UI.notify(L("The place did not load, so you stay where you are."), { title = L("Teleport") })
		end
	end)
end
-- Asked for on a card of the open map. The game fades a moment when the map closes: up to 4 seconds are waited for that.
parts.leaving = 0
function parts.leave_map(dt: number)
	parts.leaving += dt
	local why = if set.teleport == true then parts.go_there(parts.hover.to) else nil
	if why == "Not right now." and parts.leaving < 4 then
		return
	end
	parts.hover.to, parts.leaving = nil, 0
	if why ~= nil then
		UI.notify(L(why), { title = L("Teleport") })
	end
end
parts.notice.hidden = parts.box.is_hidden
parts.notice.open = function(): boolean
	return screen.is_open == true
end
if not PS5 then
	UI.notify = parts.notice.show
end
-- Both counts of the list an entry is in, for its card: the numbers of the menu. A trading card shows its set instead.
parts.card_lines = {} :: { [string]: any }
function parts.card_count(s: any): any
	local cat = s.cat
	if cat == nil or cat.missions and set.story ~= true then
		return nil
	end
	if parts.card_lines[cat.id] == nil then
		for _, page in ipairs(PAGES) do
			for _, l: any in ipairs(page.lines) do
				if l.cat == cat.id and l.set == nil and not l.kind and not parts.card_lines[cat.id] then
					parts.card_lines[cat.id] = l
				end
			end
		end
		parts.card_lines[cat.id] = parts.card_lines[cat.id] or parts.extras.line_of(cat.id) -- hidden with the extras
	end
	local l = parts.card_lines[cat.id]
	if l then
		parts.whole.line(l) -- with what was ticked on the map just now
	end
	return parts.whole.card(l or nil, parts.extras.all(set), parts.extras.hidden(set), L, parts.wide.short, parts.folds.count(s, found))
end
parts.needs.use({ lists = by_id, found = found, L = L, F = F, language = parts.language, stat = function(base: number, owner: number, slot: number): number
	return parts.mark_value({ base, slot, owner })
end, flags = function(place: number): number?
	local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", place)
	return if ok and type(flags) == "number" then flags else nil
end })
parts.with = { needs = parts.needs.of, set = set, keys = parts.binds.live, L = L, C = parts.wide.colours, icon = parts.wide.icon, facts = parts.wide.facts, clothes = parts.clothes.info, count = parts.card_count, pad = function(): boolean
	return Input.device() == "pad"
end, any_key = parts.buttons.any_key, pad_down = function(name: string): boolean
	return vise.input.pad_is_down(parts.binds.listen.button(name) :: any) == true
end, buttons_of = parts.binds.listen.parts, key_name = function(id: string): string
	return (parts.binds.text(id))
end, button = function(x: number, y: number, h: number, k: number, id: string): number
	return parts.wide.button(parts.pad_name((parts.binds.text(id))), x, y, h, k)
end, button_width = function(h: number, id: string): number
	return parts.wide.button_width(parts.pad_name((parts.binds.text(id))), h)
end, icons_name = function(): string?
	return parts.icons_button()
end, found = found, mask = parts.missions.mask, neutral = parts.missions.neutral, pins = PINS.live, where = where, vague = vague, show = PINS.show, quiet = PINS.quiet, mark = parts.mark, tick = parts.tick_here, colour = function(id: string): any
	return parts.colours.rgb[set["colour_" .. id]]
end }
if not PS5 then
	host.hud = (function()
		parts.safe("pictures", function()
			if parts.notice.no_pictures(vise.ui, vise.perf.now_ms()) then
				parts.picture_hint = true
				log("no picture can be drawn: VISE draws in its own window (frame_gen_compat in vise.ini)")
			end
		end)
		parts.safe("cards", parts.hover.frame, parts.with)
		parts.safe("menu text", parts.free.frame)
		parts.safe("wide menu", parts.wide.frame)
	end)
	-- No UI.register: VISE's shared Mods page would open with LB + RB then, which is the game's own way through the loadout wheel.
end

-- The tick --------------------------------------------------------------------------------

-- Every 5 seconds: where the story is. Once the lists are read, the warnings.
-- No warning in a mission, a cutscene, a fade or while the game loads, and only after 10 quiet seconds.
parts.calm_for = 0
function parts.calm(): boolean
	local ok, flag = pcall(function()
		return (vise :: any).gameui.mission_flag()
	end)
	local busy = ok and flag == true
	for _, name in ipairs({ "ANIMSCENE::_IS_CUTSCENE_PLAYING", "CAMERA::IS_SCREEN_FADED_OUT", "DLC::GET_IS_LOADING_SCREEN_ACTIVE" }) do
		local ok2, on = pcall(vise.native.call, name, "->b")
		busy = busy or ok2 and on == true
	end
	if not parts.told_flag then
		parts.told_flag = true
		log("missables: the game says if a mission runs: " .. tostring(ok and type(flag) == "boolean"))
	end
	parts.calm_for = if busy then 0 else parts.calm_for + 0.5
	return parts.calm_for >= 10
end
parts.story_age = 10
function parts.follow_story()
	parts.story_age += 1
	if parts.story_age == 9 or parts.story_age > 10 then -- the missions in a tick of their own, but for the first time
		parts.safe("missions", parts.missions.look)
	end
	if parts.story_age >= 10 then
		parts.story_age = 0
		parts.missed.look()
		if open_cat ~= nil and open_cat.fixed and open_cat.wear == nil and not open_cat.bare and parts.asking == nil then
			build_list()
		end
	end
	if not parts.load.done then
		parts.story_ready = 0
		return
	end
	parts.story_ready = (parts.story_ready or 0) + 1
	if parts.story_ready == 1 then
		parts.missed.reset()
	elseif parts.story_ready == 20 then -- the loading message had its time
		log(string.format("missables: %d story missions done, chapter %d, %d close soon", parts.missed.count, parts.missed.reached, parts.missed.near))
	elseif parts.story_ready > 20 and not screen.is_open and not UI.busy() and parts.calm() then
		if set.missables == false then
			parts.missed.hush()
		else
			parts.missed.warn(0.5)
		end
	end
end
-- Every page is there now: the order and the hidden ones that were picked.
for _, page in ipairs(PAGES) do
	if page.name == "Settings" then
		parts.pages.line = page.lines[1]
	end
end
parts.pages.use(PAGES, set.pages, function(text: string)
	set.pages = text
	parts.keep_settings()
end)
parts.pages.line.value = parts.pages.value()

-- For the log, after each load: what the game says about places whose rule was only checked in one save. One list a tick.
parts.asked = { "bank", "payday", "smash", "stickup", "drivethru", "garage", "dive", "wyman", "bookswap", "book", "gang", "standout", "variant", "jump", "base", "bridge", "knife" }
parts.says = {} -- lines for the log
parts.fresh = {}
for id in string.gmatch("s-applesauce-bobcat s-audacity-sanchez s-axanthic-transgressor s-brets-rebel s-class-act-comet s-emancipator-stallion s-final-chapter-avarus s-highwayman-sanchez s-holdout-sungrazer "
	.. "s-memorial-sanchez s-midnight-sun-avarus s-monarch-avarus s-obsidian-sovereign s-preziosa-cheetah s-cheetah-1010", "%S+") do
	parts.fresh[id] = true
end
function parts.would_tick()
	if #parts.says > 0 then
		for _ = 1, math.min(8, #parts.says) do -- VISE drops what is over 16 lines a tick
			log(table.remove(parts.says, 1))
		end
		return
	end
	local id = parts.asked[parts.ask_at or 1]
	if id == nil then
		return
	end
	if id == "gang" then -- all the game keeps of each: four a tick
		local spots, from = by_id.gang.spots, parts.gang_at or 1
		for i = from, math.min(from + 3, #spots) do
			local owner = spots[i].marks[1][3]
			local one = { string.format("check: gang: %08x cleared %d seen %d hits %d items %d, slots", owner, parts.mark_value({ 0x7b9f9321, 0, owner }), parts.mark_value({ 0xc0e2f2f6, 0, owner }), parts.mark_value({ 0x5ed90554, 0, owner }), parts.mark_value({ 0x76e7fda9, 0, owner })) }
			for _, slot in ipairs({ 0x1a4b1e08, 0x28c1baf5, 0x76fb5767, 0x8544f3fa }) do
				table.insert(one, string.format("%d:%08x", parts.mark_value({ 0x0e3a164e, slot, owner }), parts.mark_value({ 0x6112a557, slot, owner }) % 4294967296))
			end
			table.insert(parts.says, table.concat(one, " "))
		end
		parts.gang_at = if from + 4 > #spots then nil else from + 4
		if parts.gang_at ~= nil then
			return
		end
	end
	parts.ask_at = (parts.ask_at or 1) + 1
	if id == "gang" then
		return
	end
	local cat, out, seen = by_id[id], {}, {}
	if id == "standout" then -- those whose codes nobody has seen in a game yet
		for _, s in ipairs(cat.spots) do
			if parts.fresh[s.id] and found[s.id] and not ticked[s.id] then
				table.insert(out, s.id)
			end
		end
	elseif cat.done ~= nil then -- a kind of stunt: as many ticks as the game's total?
		local n = parts.mark_value({ 0x44c9b543, ({ jump = 0x3cd8dd9f, base = 0x28d2173e, bridge = 0x25370910, knife = 0xb3591c66 } :: any)[id], 0x5b5eeffe })
		table.insert(out, string.format("%d ticks, the game's total %d%s", cat.found, n, if n == cat.found then "" else ": they differ"))
	elseif id == "book" then -- the titles the game does not say yes to, and what it says instead: how many, when
		for _, t in ipairs(parts.linked.titles) do
			if not parts.read_title(t[1], t.issues) then
				table.insert(out, string.format("%08x", t[1]))
			end
		end
	elseif id == "variant" then -- which way: the game's own list of weapons (L), its number of collected ones (C), or carried (I)
		for _, s: any in ipairs(cat.spots) do
			local c = s.names ~= nil and s.names[1]
			if found[s.id] and c then
				table.insert(out, string.sub(s.id, 3) .. (if parts.in_its_list(5, c) then "L" else "") .. (if is_done(cat.base, c) then "C" else ""))
			end
		end
	elseif id == "bookswap" then -- as many as the game's total?
		for _, s in ipairs(cat.spots) do
			if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key) or 0) > 0 then
				table.insert(out, s.id)
			end
		end
	end
	for _, s: any in ipairs(if cat.sure or cat.items or id == "wyman" then cat.spots else {}) do
		if s.codes ~= nil then
			local _, name = parts.world.codes(s.id)
			if not seen[name] then
				seen[name] = true
				local _, n = parts.has_item(s, nil)
				table.insert(out, string.format("%s=%d/%d", name, n or 0, #s.codes))
			end
		elseif s.place ~= nil or s.marks ~= nil and s.marks[1][1] == "robbed" then
			local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", s.place or s.marks[1][2])
			if ok and type(flags) == "number" and (s.place ~= nil or bit32.band(flags, 0x80080) ~= 0) then -- robberies: only those with one of the two marks
				table.insert(out, string.format("%s=%x", s.id, flags))
			end
		end
	end
	local what = if id == "book" then "titles the game says no to" elseif id == "variant" then "L in the game's list, C collected" elseif id == "bookswap" or cat.done ~= nil then "the game says" elseif id == "standout" then "new codes the game says yes to" elseif cat.items or cat.sure then "the game says" else "not used, but the game says"
	for from = 1, math.max(1, #out), 6 do
		table.insert(parts.says, string.format("check: %s: %s: %s", id, what, table.concat(out, " ", from, math.min(from + 5, #out))))
	end
end

function parts.still_there(list: any, spots: { any }): any -- asks the game again about these: which of them it has
	local has: { [string]: boolean }, all, ids = {}, {}, {}
	if list.prove and not list.proof then -- its codes don't agree with the game's total, or weren't compared yet
		for _, s in ipairs(spots) do
			has[s.id] = true
		end
		return has
	end
	for _, s in ipairs(spots) do
		for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do
			found[id] = nil
			table.insert(ids, id)
			table.insert(all, if id == s.id then s else parts.spot_of(id))
		end
	end
	local keep_from, near = parts.keep_from, list.fresh_near
	parts.keep_from = 0 -- not found just now: no place to keep
	local ok, why = pcall(function()
		if list.id == "missables" then
			parts.missed.look()
		elseif list.id == "book" then
			parts.linked.read(parts.read_title, found)
		else
			parts.sync_some(list, all)
		end
	end)
	parts.keep_from, list.fresh_near = keep_from, near
	if not ok then
		log("ticks: " .. list.id .. " could not be compared: " .. tostring(why))
	end
	for _, s in ipairs(spots) do
		has[s.id] = not ok
		for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do
			has[s.id] = has[s.id] or found[id] == true
		end
	end
	for _, id in ipairs(ids) do
		found[id] = true -- as it was: only a second no takes the tick away
	end
	-- A list the game has not said a single yes for may as well be one it can't be asked about now
	local yes = list.id == "missables"
	for _, s in ipairs(list.spots) do
		yes = yes or has[s.id] == true or found[s.id] == true and not ticked[s.id]
	end
	if not yes then
		for _, s in ipairs(spots) do
			has[s.id] = true
		end
		if not list.mute then
			list.mute = true
			log(string.format("ticks: %s: %d by hand stay, the game says yes to none of the list", list.id, #spots))
		end
	end
	return has
end
parts.check.use({ ticked = ticked, still = parts.still_there, certain = function(s: any): boolean
	return parts.certain(s)
end, group = function(s: any): { string }
	return parts.linked.group(s.id) or { s.id }
end, lists = function(): { any }
	if parts.compared == nil then
		parts.compared = table.clone(synced)
		table.insert(parts.compared, { id = "missables", spots = parts.missed.spots })
	end
	return parts.compared
end, ready = function(): boolean
	return set.manual ~= true and overall ~= nil and has_pos and parts.load.done == true and (parts.story_ready or 0) > 20
end, remove = function(ids: { string }, list: any)
	local slot = "ticks_before" .. tostring(parts.saves.cur or "")
	if vise.storage.get(slot) == nil then -- how they were before the first one was taken away
		local all = {}
		for id in pairs(ticked) do
			table.insert(all, id)
		end
		table.sort(all)
		if not parts.keep_lines(slot, all) then
			return -- no copy, no change
		end
	end
	for _, id in ipairs(ids) do
		found[id], ticked[id] = nil, nil
		table.insert(parts.says, string.format("ticks: %s: %s was ticked by hand, the game says no twice: taken away", list.id, id))
	end
	parts.version += 1
	save_ticks()
	parts.count_due, parts.count_step = true, nil
end })
function parts.compare(dt: number)
	local n = parts.check.tick(dt)
	if n ~= nil then
		UI.notify(F("Ticks taken away because the game says no: %d. vise.log names them.", n), { title = "Leonida Collectibles" })
	end
end
parts.world.use({ spots = by_id.scoop.spots, found = found, log = log, base = function(): number?
	return parts.hover.base -- only set when the game is the build the addresses are from
end, player = function(): (number?, number?)
	return px, py
end, tick = function(new: { any }, old: boolean)
	for _, s in ipairs(new) do
		found[s.id], ticked[s.id], parts.unsure[s.id] = true, true, true
	end
	save_ticks()
	recount()
	log(if old then #new .. " opened containers from before ticked: they are in the game's list" else new[1].id .. " ticked: the game says that it was opened, and you are beside it")
end })

local check, shade_check = 0, 0
local was_open = false
parts.token = tostring(vise.perf.now_ms()) .. tostring({})
vise.events.on("completionist_here", function(token: any)
	if token ~= parts.token and parts.twice == nil then
		parts.twice = true
	end
end)
host.tick = (function(dt: number)
	parts.since_switch += dt
	parts.free.tick(dt)
	if parts.twice ~= false and parts.load.done == true then
		parts.twice_for = (parts.twice_for or 0) + dt
		if parts.twice_for == dt then
			vise.events.emit("vise.ui_kit.mods", { kind = "hello", owner = "completionist_look" }) -- those on the list answer
			vise.events.emit("completionist_here", parts.token)
		elseif parts.twice_for > 3 then
			for _, name in ipairs(UI.mods()) do
				parts.twice = parts.twice or name == "Leonida Collectibles" or string.find(name, "^Completionist") ~= nil
			end
			if parts.twice then
				log("a second copy of this mod is running")
				UI.notify(L("This mod runs twice: another copy of it is installed too. Close the game and start install.bat again. It finds the copy and moves it away."), { title = "Leonida Collectibles" })
			end
			parts.twice = false
		end
	end
	if parts.picture_hint and parts.load.done == true then -- after the message about the loading
		parts.picture_hint = nil
		UI.notify(L("Pictures can't be shown with your current VISE setting. Set frame_gen_compat = off in vise.ini and restart the game. This may turn off frame generation."), { title = "Leonida Collectibles" })
	end
	parts.notice.tick(dt)
	if parts.redraw ~= nil then
		parts.redraw -= dt
		if parts.redraw <= 0 then
			local all = parts.redraw_hint
			parts.redraw, parts.redraw_hint = nil, nil
			if all then
				hints_changed(nil)
			else
				shade_again(nil)
			end
		end
	end
	if vise.native.available() then
		parts.find_language()
		parts.work()
		pad_shortcut(dt)
		paint_more()
		PINS.tick()
		if not PS5 and parts.hover.base ~= nil then
			parts.safe("saves", parts.saves.wait_load)
		end
		parts.safe("loading", parts.loading, dt)
		if not PS5 then
			parts.safe("clothing", parts.clothes.tick, dt, parts.load.done == true)
			if parts.clothes.fresh and parts.asking == nil then
				parts.clothes.fresh = false
				if open_cat ~= nil and (open_cat.shop or open_cat.wear ~= nil) then
					build_list()
				end
			end
		end
	end
	if not PS5 and parts.load.done == true and has_pos and vise.native.available() then
		parts.safe("opened containers", parts.world.tick, dt)
		if parts.near_check + dt < 0.45 and check + dt < 0.45 and not parts.count_due then -- never in a tick with other work
			parts.safe("codes", parts.would_tick)
			parts.safe("compare", parts.compare, dt)
		end
	end
	if parts.hover.dirty then
		parts.hover.dirty = false
		parts.keep_settings()
	end
	if vise.native.available() then
		parts.safe("marks", parts.after_marks)
	end
	if screen.is_open then
		parts.roll(dt)
	end
	if not PS5 and not screen.is_open then
		parts.buttons.device(dt)
	end
	UI.tick(dt)
	parts.counts.tick(dt)
	parts.wide.tick(dt)
	if vise.native.available() then
		parts.safe("mouse", parts.mouse.tick, dt, screen.is_open and parts.wide.on())
	end
	if parts.new_words then -- the rest of this tick can wait
		parts.new_words = nil
		return
	end
	if vise.native.available() then
		if parts.hover.to ~= nil and not parts.hover.open and not PS5 then
			parts.safe("teleport from the map", parts.leave_map, dt)
		end
		parts.safe("teleport", parts.teleport.tick, dt)
	end
	if parts.binds.listen.on == nil and not PS5 and Input.combo("completionist-" .. set.key, set.key, nil) and not (parts.search.by_keyboard() and parts.binds.listen.types(set.key)) then
		UI.toggle_open(screen)
	elseif not PS5 and screen.is_open and (parts.mouse.leaves() or vise.input.is_down("ESCAPE") or vise.input.is_down("F4") or vise.input.pad_is_down("START")) then
		UI.toggle_open(screen)
	end
	if not vise.native.available() then
		return
	end
	if not PS5 and parts.binds.listen.on == nil and parts.binds.live.near_key ~= "off" and Input.combo("completionist-near-" .. parts.binds.live.near_key, parts.binds.live.near_key, nil) and not UI.busy() then
		parts.go_closest()
	end
	GameUI.update()
	parts.near_check += dt
	check += dt
	parts.time += math.min(dt, 0.25)
	parts.heavy = if parts.listed then (parts.heavy or 0) + 1 else 0 -- a list was built just now, or the menu drew something new
	parts.listed = nil
	if parts.heavy > 0 and parts.heavy < 5 then
		return -- the rest waits for the next tick
	end
	if parts.near_check >= 0.5 then
		parts.near_check = 0
		if parts.load.done == true then
			parts.safe("near", parts.near.tick)
			return
		end
	end
	if parts.count_due then
		-- every entry there is, twice: with the menu open that is too much for one tick, so it takes four
		local step = parts.count_step or 1
		parts.count_step = if step < 4 then step + 1 else nil
		if step < 4 then
			recount(step)
		else
			parts.count_due = nil
			parts.clear_found()
		end
		return
	end
	if parts.story_due then
		parts.story_due = nil
		parts.safe("missables", parts.follow_story)
		return
	end
	if parts.pages_due then
		parts.pages_due = false
		read_pages()
		if parts.pages_new then
			parts.pages_new = false
			since_last()
		end
		return
	elseif parts.pages_rest then
		parts.pages_rest = false
		parts.trophies.read()
		parts.safe("missables page", parts.missed.fill)
		return
	end
	if check < 0.5 then
		return
	end
	check = 0
	read_player()
	if not PS5 and has_pos then
		parts.safe("map", parts.hover.find_game)
		parts.safe("icons", parts.hover.icons_on_tick, parts.with)
		if parts.mouse.told_at ~= nil and vise.perf.now_ms() - parts.mouse.told_at > 15000 then -- the button is there again
			parts.mouse.told_at, parts.mouse.about.state = nil, nil
		end
		parts.safe("saves", parts.saves.look, 0.5, parts.hover.base, parts.fell)
		parts.fell = false
	end
	sync_next(if target ~= nil then target.cat elseif tour ~= nil then tour.cat elseif here ~= nil then here.cat else nil)
	parts.clear_found()
	go_on()
	parts.story_due = true
	near_line = nil
	mini_tick()
	near_say(screen.is_open)
	shade_check += 1
	if shade_check >= 10 then
		shade_check = 0
		if parts.unsaved ~= nil and parts.unsaved < 20 then
			save_ticks()
		end
		keep_shades()
		bring_lists_back()
		parts.pages_due = true
		parts.keep_session()
	end
	parts.box.look(if target ~= nil then target.cat elseif tour ~= nil then tour.cat elseif here ~= nil then here.cat else parts.on_map())
	if screen.is_open then
		parts.pages_due, parts.pages_new = true, not was_open or parts.pages_new
	end
	if not screen.is_open and weapons_held then
		hold_weapons(false)
	end
	was_open = screen.is_open
	take_imports()
	local t = target
	if t ~= nil then
		target_age += 1
		if has_pos and not parts.redraw_hint and distance(t) < (if vague(t) then set.hint else ARRIVE) then -- the new hint area is not drawn yet
			clear_target()
			told[t.id] = true -- no "nearby" message for it as well
			if tour ~= nil and tour.stops[tour.i] == t then
				tour.there = true
			end
			UI.notify(if t.areas ~= nil then L("It lives around here.") .. (if t.note ~= nil then " " .. L(t.note) else "")
				elseif vague(t) then L("It is somewhere around here. Look for it.")
				elseif t.code ~= nil then L("It needs a code. The menu can show it.")
				elseif t.note ~= nil then L(t.note) else F("%s is right here.", t.name), { title = t.name })
		elseif target_age == 4 then
			log("the game shows the destination: " .. tostring(at_target()))
		elseif target_age > 4 and not at_target() then
			target = nil -- reached, or changed on the map
			local reached = has_pos and distance(t) < left_behind(t)
			if reached and tour ~= nil and tour.stops[tour.i] == t then
				tour.there = true
			elseif not reached then
				unshade("look")
			end
		end
	end
	follow_tour()
end)

-- The optional add-on. Without it nobody answers, and nothing here happens.
parts.mouse.use({ log = log, events = vise.events, set = set, version = "1.2.1", known = function(version: string)
	log("the mouse add-on " .. version .. " is there")
	for i, l: any in ipairs(parts.mouse.lines) do
		if l.fixed and not l.legend then
			table.insert(parts.mouse.lines, i, parts.mouse.line)
			break
		end
	end
end, can_check = function(on: boolean)
	parts.mouse.about.action = if on then "newest" else nil
end, notice = function(version: string)
	log("a newer version is out: " .. version)
	UI.notify(L("Update for Leonida Collectibles available"), { title = "Leonida Collectibles " .. version })
end })

vise.on_unload(function()
	pcall(parts.mouse.stop)
	pcall(parts.teleport.stop) -- nobody stays frozen
	parts.session.save()
	if parts.unsaved ~= nil then
		save_ticks()
	end
	if vise.native.available() then
		pcall(clear_target)
		for _, s in ipairs(shades) do
			pcall(wipe, s)
		end
		for _, id in ipairs(leaving) do
			pcall(PINS.remove, id)
		end
		pcall(mini_clear)
	end
	return PINS.sweep -- the PS5 version calls it until nothing is left
end)

log(string.format("loaded: %d spots in %d categories", total, #cats))
end

vise.on_tick(function(dt: number)
	if host.tick ~= nil then
		host.tick(dt)
	elseif not host.started then
		host.started = true
		start()
	end
end)
vise.ui.on_hud(function()
	if host.hud ~= nil then
		host.hud()
	end
end)
