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
local share: any = {} -- what this file and its parts both use (tools/split.py)
local UI = require("leonidacollectibles_ui")
local GameUI = require("leonidacollectibles_gameui")
vise.wait(0)
vise.wait(0)
vise.wait(0)
local PINS: any = require("leonidacollectibles_pins")
local LOOK: any = require("leonidacollectibles_look")
local PAGES: { any } = require("leonidacollectibles_lines")
-- Luau allows 200 names at the top of a file: what came later shares this one.
vise.wait(0)
local parts: any = { trophies = require("leonidacollectibles_trophies"), session = require("leonidacollectibles_session"),
	search = require("leonidacollectibles_search"), box = require("leonidacollectibles_box"),
	sort = require("leonidacollectibles_sort"), hover = require("leonidacollectibles_hover"), free = require("leonidacollectibles_free"), first = require("leonidacollectibles_first"), alert = require("leonidacollectibles_alert"), warning = require("leonidacollectibles_warning"), sets = require("leonidacollectibles_sets"), saves = require("leonidacollectibles_saves"), mapsets = require("leonidacollectibles_mapsets"),
	units = require("leonidacollectibles_units"), colours = require("leonidacollectibles_colours"), hex = require("leonidacollectibles_hex"), added = require("leonidacollectibles_added"), missed = require("leonidacollectibles_missed"), notice = require("leonidacollectibles_notice"),
	clothes = require("leonidacollectibles_clothes"), pages = require("leonidacollectibles_pages"),
	linked = require("leonidacollectibles_linked"), whole = require("leonidacollectibles_whole"), pack = require("leonidacollectibles_pack"), missions = require("leonidacollectibles_missions"),
	wide = require("leonidacollectibles_wide"), extras = require("leonidacollectibles_extras"), buttons = require("leonidacollectibles_buttons"), mouse = require("leonidacollectibles_mouse"), counts = require("leonidacollectibles_counts"), binds = require("leonidacollectibles_binds"), near = require("leonidacollectibles_near"), world = require("leonidacollectibles_world"), emptied = require("leonidacollectibles_emptied"), proof = require("leonidacollectibles_proof"), check = require("leonidacollectibles_check"), needs = require("leonidacollectibles_jobs"), veil = require("leonidacollectibles_veil"), teleport = require("leonidacollectibles_teleport"), folds = require("leonidacollectibles_folds"), cars = require("leonidacollectibles_vehicles"), stats = require("leonidacollectibles_stats"), art = require("leonidacollectibles_art") }
vise.wait(0)
local Draw, Input = UI.draw, UI.input

local ARRIVE = 12 -- metres
local VERSION = "1.6.0"

-- Other languages -------------------------------------------------------------------
-- L: a text in the language picked, F: the same with something put in. fold: for the UI kit and the map, whose fonts lack some letters.
local SPEAK: any = require("leonidacollectibles_speak")
local L, F, fold, use_language = SPEAK.L, SPEAK.F, SPEAK.fold, SPEAK.use
local capitals = (require("leonidacollectibles_letters") :: any).up

type Spot = { cat: any, id: string, x: number, y: number, z: number, name: string, dist: number,
	key: number?, stat: { number }?, both: boolean?, burnt: string?, note: string?, left: string?,
	code: string?, areas: { number }?,
	names: { number }?, nowhere: boolean?, kept: boolean? } -- names: what the game calls it; nowhere: no known place; areas: x, y, z, radius for each place an animal lives

local function log(s: string)
	vise.log("leonidacollectibles: " .. s)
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
	{ id = "near_key", name = "Nearest: Keyboard", start = "off", hint = "A key that sends you to the closest entry still to collect or do: of your subcategories on the map, or else of all that counts for 100%. Press it again for the next one.",
		choices = { { "off", "Off" }, { "F3", "F3" }, { "F7", "F7" }, { "HOME", "Home" }, { "END", "End" } } },
	{ id = "near_pad", name = "Nearest: Controller", start = "up", hint = "Sends you to the closest entry still to collect or do, with this menu closed: of your subcategories on the map, or else of all that counts for 100%. Press it again for the next one.",
		choices = { { "off", "Off" }, { "down", "R3 + Down" }, { "up", "R3 + Up" }, { "left", "R3 + Left" }, { "right", "R3 + Right" }, { "sticks", "L3 + R3" } } },
	{ id = "reach", name = "Nearby on Minimap", start = 300, hint = "Entries you have not collected yet show on the minimap, and on the map, when you are this close. Short: you still do the searching.",
		choices = { { 0, "Off" }, { 10, "10 m" }, { 25, "25 m" }, { 50, "50 m" }, { 100, "100 m" }, { 200, "200 m" }, { 300, "300 m" } } },
	{ id = "say", name = "Nearby Messages", start = false, choices = { { true, "On", "A message too, when one of them comes on the minimap." }, { false, "Off", "Only the minimap, no messages." } } },
	{ id = "also", name = "Also Nearby", start = false, choices = { { true, "On", "In the menu, the page of an entry also lists the entries closest to it." }, { false, "Off", "In the menu, the page of an entry only shows that entry." } } },
	{ id = "manual", name = "Manually Mark as Collected", start = false, choices = { { false, "Where needed", "Entries that are surely marked automatically can't be marked by you: a wrong one would hide what is still missing. If one of them isn't marked, please send a report: Report a Problem, further down. What you already marked stays." },
		{ true, "Everything", "You can mark every entry yourself, also those that are marked automatically." } } },
	{ id = "ask", name = "Ask Before Marking", start = true, choices = { { true, "On", "Marking by hand asks \"Mark as collected?\" once more, in the menu and on the map." },
		{ false, "Off", "One press marks the entry. Removing a mark still asks." } } },
	{ id = "missables", name = "Missables", start = true, choices = { { true, "On", "The Missables category, and messages before something closes for good." },
		{ false, "Off", "No category and no messages. The mod still follows them, so all is up to date when you turn this on again." } } },
	{ id = "warn", name = "Missables: Warning", short = "Warning", start = 0, hint = "Warns you when something you do not have yet is about to close for good: this many story missions ahead, and again when that mission is next. The warning stays until you close it. It can come too early or too late, and we are working on making it more accurate.",
		choices = { { 0, "Off" }, { 1, "1 mission" }, { 2, "2 missions" }, { 3, "3 missions" }, { 5, "5 missions" }, { 8, "8 missions" } } },
	{ id = "warn_style", name = "Missables: Warning Style", short = "Warning Style", start = "detailed", choices = { { "detailed", "Detailed", "One entry at a time, with picture and guide." }, { "compact", "Compact", "A small strip. The menu key opens the details." } } },
	{ id = "later", name = "Later Missables", start = false, choices = { { false, "Hidden", "The Missables category only shows chapters you have reached." },
		{ true, "Shown", "The Missables category shows every chapter. This gives away parts of the story." } } },
	{ id = "complete", name = "Completionist Mode", start = true, hint = "Counts everything there is, in gold. Off: only what 100% needs, in green.", choices = { { true, "On" }, { false, "Off" } } },
	{ id = "hide_extras", name = "Hide Completionist", start = false, hint = "Hides the subcategories that only count for completionists. Extras stay. Only works with Completionist Mode off.", choices = { { false, "Off" }, { true, "On" } } },
	{ id = "meteorites", name = "Count Meteorites", start = false, choices = { { false, "Off", "Meteorites are an Extra and count for nothing. They come back after a while." },
		{ true, "On", "Meteorites count for Completionist." } } },
	{ id = "others", name = "Content You Don't Have", start = false, choices = { { false, "Hidden", "Entries of the *Ultimate Edition*, the *Vintage Vice City Pack* and *GTA+* only show while they are active in your game." },
		{ true, "Shown", "Shows the entries of the *Ultimate Edition*, the *Vintage Vice City Pack* and *GTA+* even if they aren't active in your game. You can't collect those entries: they are Extras and count for nothing until the edition or pack is active." } } },
	{ id = "story", name = "Story & Tasks", start = false, choices = { { false, "Hidden", "Nothing about story missions and optional tasks is shown, not even how many there are." },
		{ true, "Shown", "Story missions and optional tasks have their own subcategories and count in the categories." } } },
	{ id = "updates", name = "Update Notice", start = true, choices = { { true, "On", "The mod's add-on looks on GitHub for a newer version when the game starts and every 30 minutes, and a message tells you. Nothing about you is sent." },
		{ false, "Off", "Nothing looks for newer versions." } } },
	{ id = "titles", name = "Mission Spoilers", start = false, choices = { { false, "Hidden", "Missions you have not done yet show no name and no description, and descriptions of other entries don't name them or their rewards. You can still show the missions one at a time." },
		{ true, "Shown", "Every mission shows its name and description. This gives away parts of the story." } } },
	{ id = "gear", name = "Equipment Spoilers", start = false, choices = { { false, "Hidden", "A tool shows once you have it. Until then, other texts don't name it either." },
		{ true, "Shown", "Shows every tool, also the tools you don't have yet." } } },
	{ id = "cheats", name = "Cheat Spoilers", start = false, choices = { { false, "Hidden", "A cheat shows once you have finished the story and unlocked it." },
		{ true, "Shown", "Shows every cheat and how to unlock it." } } },
	{ id = "scale", name = "UI Scale", start = 100, hint = "How large the menu and the marker cards are. Never larger than the screen.",
		choices = { { 75, "75%" }, { 100, "100%" }, { 125, "125%" } } },
	{ id = "sort", name = "Sort Entries", start = "near", hint = "The order of the entries in a subcategory. By group: sets and decks, where a subcategory has them.",
		choices = { { "near", "Closest" }, { "name", "Name" }, { "group", "Group" } } },
	{ id = "teleport", name = "Teleport", start = false, choices = { { false, "Off", "No teleport anywhere in this menu." },
		{ true, "On", "A key in the subcategories takes you to the picked entry at once. Not during missions." } } },
	{ id = "go_on", name = "Auto Next Waypoint", start = true, choices = {
		{ true, "On", "When the entry at your waypoint is collected, the closest one of the same kind becomes your new waypoint." },
		{ false, "Off", "When the entry at your waypoint is collected, the route ends. You pick the next one yourself." } } },
	{ id = "tour", name = "Tour Length", start = 10, hint = "A tour leads you past the closest entries of one kind, one after the other. This is how many stops it has.",
		choices = { { 5, "5 stops" }, { 10, "10 stops" }, { 15, "15 stops" }, { 20, "20 stops" } } },
	{ id = "shown", name = "Entries per Subcategory", start = 999, hint = "\"Show on map\" puts the entries of a subcategory on the game's map. This is how many of those still to collect, the closest first. Collected and All show every one.",
		choices = { { 12, "12 entries" }, { 24, "24 entries" }, { 48, "48 entries" }, { 999, "All of them" } } },
	{ id = "rows", name = "Map Rows", start = "both", choices = {
		{ "story", "Story row", "Your subcategories show on the map as it opens, in the game's Story row." },
		{ "both", "Story + own row", "A Collectibles row too, with a line for each subcategory. If the map flickers, go back to Story row." },
		{ "own", "Own row only", "On trial: your subcategories only show in a Collectibles row of the map. If the map flickers, go back to Story row." } } },
	{ id = "limit", name = "Higher Map Marker Limit", start = false, risk = "Experimental: tested in short sessions only, and a crash is possible. This switch is separate for each launcher.", choices = {
		{ false, "Off", "The game takes up to 2,350 map markers. Where they would run out, markers combine from further apart." },
		{ true, "On", "The game takes up to 3,100 map markers, so fewer of them have to combine. The mod's add-on changes the game's limit in memory while the game starts." } } },
	{ id = "icons", name = "Markers on Map", start = true, hint = "The markers of your subcategories on the map. A key turns them on and off there. The minimap keeps them.",
		choices = { { true, "On" }, { false, "Off" } } },
	{ id = "icons_key", name = "Markers on Map: Key", start = "J", hint = "Hides and shows your markers while the map is open.",
		choices = { { "J", "J" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "off", "Off" } } },
	{ id = "hover", name = "Marker Cards", start = true, hint = "On the map, the marker under the cursor shows its picture and clue.",
		choices = { { true, "On" }, { false, "Off" } } },
	{ id = "hover_key", name = "Marker Cards: Keyboard", start = "H", hint = "Turns the marker cards on and off while the map is open.",
		choices = { { "H", "H" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "F7", "F7" }, { "off", "Off" } } },
	{ id = "mark_key", name = "Marker Cards: Mark as Collected Key", start = "Y", hint = "Marks what the card shows as collected, or removes it from Collected. It asks once more.",
		choices = { { "Y", "Y" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "T", "T" }, { "off", "Off" } } },
	{ id = "hover_pad", name = "Marker Cards: Controller", start = "right", hint = "Turns the marker cards on and off while the map is closed.",
		choices = { { "right", "R3 + Right" }, { "left", "R3 + Left" }, { "off", "Off" } } },
	{ id = "map_pad", name = "Mark as Collected on the Map: Controller", start = true, hint = "On the map: press it to mark what the card shows as collected, press again to confirm. Hold it: marker cards on and off.",
		choices = { { true, "Y" }, { "X", "X" }, { "LS", "LS" }, { "RS", "RS" }, { false, "Off" } } },
	{ id = "icons_pad", name = "Markers on Map: Controller", start = "sticks", hint = "Hides and shows your markers while the map is open. The game's own markers stay.",
		choices = { { "sticks", "L3 + R3" }, { "LS", "LS" }, { "RS", "RS" }, { "off", "Off" } } },
	{ id = "size", name = "Circle Size", start = 60, hint = "How far the circles of tours and \"Show on map\" reach around an entry. Whole subcategories have markers only.",
		choices = { { 0, "Off", "Only the markers, no circles around them." }, { 30, "30 m" }, { 60, "60 m" }, { 100, "100 m" }, { 150, "150 m" } } },
	{ id = "box", name = "Progress Box", start = "off", hint = "A small box on the screen: your percentage, and the count of the subcategory you are busy with. It hides in cutscenes.",
		choices = { { "off", "Off" }, { "top", "Top" }, { "top_left", "Top left" }, { "top_right", "Top right" }, { "bottom_right", "Bottom right" } } },
	{ id = "order", name = "Sort Subcategories", start = "plain", hint = "The order of the subcategories in a category. Finished ones go last when the closest to done come first.",
		choices = { { "plain", "Standard" }, { "done", "Closest to done" }, { "name", "Name" } } },
	{ id = "theme", name = "Theme", start = "vice", hint = "The colors of this menu.", choices = LOOK.choices },
	{ id = "glyphs", name = "Button Names", start = "auto", hint = "The names of the controller buttons in this menu.",
		choices = { { "auto", "Automatic", "It follows the controller you use." },
			{ "ps", "PlayStation" }, { "xbox", "Xbox" } } },
	{ id = "units", name = "Distance Units", start = "auto", hint = "The units of every distance the mod shows: in the menu, on marker cards, in messages and in the Progress Box.",
		choices = { { "auto", "Automatic", "As set in the game's own settings." }, { "metric", "Metric", "Metres and kilometres." }, { "imperial", "Imperial", "Feet and miles." } } },
	{ id = "note_at", name = "Message Position", start = "top_right", hint = "Where the mod's messages appear on the screen. The missables warning has its own place.",
		choices = { { "top_right", "Top right" }, { "top_left", "Top left" }, { "top", "Top" }, { "bottom_right", "Bottom right" }, { "bottom_left", "Bottom left" } } },
	{ id = "lang", name = "Language", start = "auto", hint = "The language of this menu. Names are the game's own, if it has this language and its files could be read. Otherwise many stay in English. They change with the next start of the game.",
		choices = SPEAK.choices({ { "auto", "Automatic (game language)" }, { "en", "English" } }) },
}
do
	local ids = {}
	for id in pairs(parts.colours.start) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		table.insert(SETTINGS, { id = "colour_" .. id, name = id, start = parts.colours.start[id], list = id, choices = parts.colours.choices,
			hint = "The color of this subcategory's icons on the map. Collected ones stay grey." })
	end
end
parts.merge = require("leonidacollectibles_merge") :: any
parts.merge.add(SETTINGS)
parts.binds.add(SETTINGS)
local PS5 = (vise :: any).platform == "ps5"
if PS5 then
	for i = #SETTINGS, 1, -1 do -- what the PS5 version can not do
		if SETTINGS[i].id == "scale" or SETTINGS[i].id == "teleport" or SETTINGS[i].id == "limit" then
			table.remove(SETTINGS, i)
		end
	end
	table.remove(SETTINGS, 3) -- no keyboard
	table.remove(SETTINGS, 1)
	Input.set_device("pad")
end
local set: { [string]: any } = {}
parts.keys_there, parts.keys_file = pcall(require, "leonidacollectibles_keys")
if not parts.keys_there then -- copied by hand: the keybind file of before
	local there, file = pcall(require, "completionist_keys")
	if there then
		parts.keys_there, parts.keys_file = there, file
	end
end
function parts.read_settings(saved: any, known: boolean?) -- known: not a new installation
	for _, s in ipairs(SETTINGS) do
		set[s.id] = s.start
		local v = if type(saved) == "table" then saved[s.id] else nil
		for _, c in ipairs(s.choices) do
			if c[1] == v and v ~= "hex" then
				set[s.id] = v
			end
		end
		if s.list ~= nil and parts.hex.is(v) then
			set[s.id] = v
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
	if type(saved) == "table" and saved.sort_pad == nil then -- before 1.5
		parts.binds.make_sort(set)
	end
	if not PS5 then -- lib/leonidacollectibles_keys.luau: what is new in it counts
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
	if type(saved) == "table" and saved.reach == nil then -- not new: as it was
		set.reach = 100
	end
	if type(saved) == "table" and saved.quiet ~= 1 and set.say then -- once: they were on for everyone before 1.3.0, and that was saved as if it had been picked
		set.say = false
		log("nearby messages: off now, as for new players")
	end
	if known and set.warn == 0 and (type(saved) ~= "table" or saved.warn ~= 0) then -- they were on before 1.4.0, and only what the player picked turns them off
		set.warn = 3
	end
	set.quiet = 1
	set.circles = 1
	set.limit = nil -- the add-on keeps this one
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
		PINS.colour(id, parts.colours.of(set["colour_" .. id]))
	end
end
if vise.storage.get("saves") == nil and vise.storage.get("ticked") == nil then -- nothing kept yet. Copied by hand over a version whose files were called completionist: that one's ticks (completionist.luau)
	local was: { [string]: any } = {}
	local hear = vise.events.on("leonidacollectibles_old_one", function(p: any)
		local into, at = was, p.key
		if p.sub ~= nil then
			was[p.key] = was[p.key] or {}
			into, at = was[p.key], p.sub
		end
		into[at] = if p.more then into[at] .. p.value else p.value -- long texts come in pieces
	end)
	vise.events.emit("leonidacollectibles_old")
	vise.events.off(hear)
	for key, value in pairs(was) do
		vise.storage.set(key, value)
	end
end
parts.new_player = true
for _, key in ipairs({ "settings", "saves", "ticked", "found", "on_map", "last" }) do
	parts.new_player = parts.new_player and vise.storage.get(key) == nil
end
parts.read_settings(vise.storage.get("settings"), not parts.new_player)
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
		parts.game_lang = if known then SPEAK.of_game(n) else "en"
		log("the game's language: " .. tostring(n) .. ", for the menu: " .. parts.game_lang)
		if set.lang == "auto" then
			use_language(parts.game_lang)
		end
	end
end

parts.speak = SPEAK
local function choice(s: any): number
	local now = if s.now ~= nil then s.now() else set[s.id]
	for i, c in ipairs(s.choices) do
		if c[1] == now or c[1] == "hex" and parts.hex.is(now) then
			return i
		end
	end
	return 1
end

-- PlayStation or Xbox names for the buttons (the PS5 version always has PlayStation ones).
local PS_NAMES = { accept = "\u{D7}", back = "O", alt = "Square", extra = "L3", sort = "Triangle", tab_left = "L1", tab_right = "R1",
	map = "L2", show = "Share", next = "R3", sets = "R3", reveal = "R3", code = "L3", teleport = "R2" }
local XBOX_NAMES = { accept = "A", back = "B", alt = "X", extra = "LS", sort = "Y", tab_left = "LB", tab_right = "RB",
	map = "LT", show = "View", next = "RS", sets = "RS", reveal = "RS", code = "LS", teleport = "RT" }
-- The wide menu's own keys. Their controller buttons are read further down, with the others.
parts.more_keys = { sort = "Y", sets = "G", map = "M", show = "V", next = "N", reveal = "R", code = "C", copy = "L", teleport = "T" }
for action, key in pairs(parts.more_keys) do
	Input.bind(action, { key }, {}, key, "")
end
share.glyphs_now = nil
-- "ps" or "xbox": the controller that is connected now. Nil: VISE sees none.
function parts.pad_family(): string?
	local input: any = vise.input
	local ok, kind, from = pcall(function(): (any, any)
		if input.pad_type == nil then -- an old VISE: it only sees Xbox ones
			return if input.pad_connected() then "xbox" else "none", nil
		end
		return input.pad_type(), input.pad_backend()
	end)
	if not ok or kind == "none" then
		return nil
	end
	-- A kind that is not known, from the game itself: VISE finds Xbox ones before it asks there (its cookbook, "Gamepad").
	return if kind == "dualsense" or kind == "dualshock" or kind == "generic" and from == "gameinput" then "ps" else "xbox"
end
local function use_glyphs()
	local want = set.glyphs or "auto"
	if PS5 then
		want = "ps"
	elseif want == "auto" then
		parts.pad_was = parts.pad_family() or parts.pad_was -- without one: as it was
		want = parts.pad_was or "xbox"
	end
	if want ~= share.glyphs_now then
		share.glyphs_now = want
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

local function change(s: any, by: number, value: any?) -- value: a colour that is none of the choices
	if s.id == "hide_extras" and parts.extras.all(set) then
		return -- grey: it means nothing now
	end
	if s.flip ~= nil then
		if by ~= 0 then
			s.flip()
		end
		return
	end
	parts.pages_due = parts.pages_due or s.id == "complete" or s.id == "hide_extras" or s.id == "missables" or s.id == "meteorites"
	parts.veil_due = parts.veil_due or s.id == "others" or s.id == "gear" or s.id == "cheats"
	if value ~= nil then
		set[s.id] = value
	elseif by ~= 0 then
		local to = (choice(s) - 1 + by) % #s.choices + 1
		if s.choices[to][1] == "hex" then -- that one asks for its code first
			to = (to - 1 + (if by > 0 then 1 else -1)) % #s.choices + 1
		end
		set[s.id] = s.choices[to][1]
	end
	parts.binds.refresh()
	parts.use_keys()
	if s.id == "rows" then
		PINS.rows(set.rows)
	elseif s.list ~= nil then
		PINS.colour(s.list, parts.colours.of(set[s.id]))
	end
	parts.keep_settings()
	log("settings: " .. s.id .. " " .. tostring(set[s.id]))
	if s.id == "lang" then
		use_language(parts.language())
		parts.sort.forget()
		parts.new_words = true
	end
	if s.id == "glyphs" then
		use_glyphs()
	elseif s.id == "theme" then
		LOOK.use(set.theme)
	elseif s.id == "units" then
		parts.ask_units()
		parts.version += 1 -- the distances in an open list are old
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
	if share.glyphs_now ~= "ps" then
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

local cats: { any } = {}
local total = 0
vise.wait(0)
local by_id: { [string]: any } = {}
parts.rows = require("leonidacollectibles_rows") :: any -- what an entry is, and where its fields are
parts.rows.translate(L)
cats = parts.rows.read(vise.wait, { dive = parts.world.codes, wyman = parts.world.codes })
for _, cat in ipairs(cats) do
	PINS.names[cat.id] = SPEAK.map(cat.name)
	total += #cat.spots
	by_id[cat.id] = cat
end
-- lib/leonidacollectibles_own.luau, if you have one: codes of your own for spots, kept when the mod is updated. Ours go first.
function parts.added.own_codes(own: any): { [number]: boolean }
	local known = {}
	for _, cat in ipairs(cats) do
		for _, s in ipairs(cat.spots) do
			local code, list = (own.codes or {})[s.id], (own.keys or {})[s.id]
			if code ~= nil and s.key == nil then
				s.key, cat.keyed = code, true
			end
			if list ~= nil and parts.added.spots[cat.id] ~= nil and parts.added.keys[s.id] == nil then
				local all = {}
				for _, k in ipairs(parts.pack.each(s.names)) do
					table.insert(all, k)
				end
				for _, k in ipairs(list) do
					table.insert(all, k)
				end
				s.names = parts.pack.keys(all)
			end
		end
	end
	for id, list in pairs(own.keys or {}) do
		for _, code in ipairs(list) do
			known[code] = true
		end
	end
	return known
end
do
	local ok, own = pcall(require, "leonidacollectibles_own")
	parts.sets.use(parts.added.sets, if ok and type(own) == "table" then parts.added.own_codes(own) else {})
end
parts.added.places, parts.added.keys, parts.added.drop = nil, nil, nil -- the entries have them
-- Its codes are only used while they add up to the game's total (seen in the game, 2026-12-31).
by_id.meteorite.prove = true
by_id.meteorite.pair = 0xd6e3c981 -- two meteorites with one code: the game says how many of them, 0 to 2
by_id.meteorite.twice = { [0xbb37d528] = true } -- in the game's list twice: finding it raised the total by two (2026-12-31)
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
	PINS.names[cat.id] = SPEAK.map(cat.name)
end
for _, cat in ipairs(parts.missions.cats) do
	by_id[cat.id] = cat
	PINS.names[cat.id] = SPEAK.map(cat.name)
end
for _, cat in ipairs(parts.clothes.lists) do
	by_id[cat.id] = cat
end
by_id[parts.pages.cat.id] = parts.pages.cat

-- found: everything. ticked: what the game cannot tell us again, so it is saved (as one
-- text: VISE only takes tables of up to 1,024 entries).
-- Both are a byte for each entry and not tables: no pairs() and no table.clear(), see lib/leonidacollectibles_ticks.luau.
parts.ticks = require("leonidacollectibles_ticks") :: any
parts.ticks.use(cats)
parts.odd = parts.ticks.odd(parts.linked.special) -- the entries that need a call to count: that saves thousands of them
-- The eighth vault was at the wrong bank before 1.5: a mark made there goes along.
parts.new_ids = { ["vault-1dcac6d7"] = "vault-03aa7058" }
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
		for id in string.gmatch(text, "[^\n]+") do
			parts.ticks.add(parts.new_ids[id] or id)
		end
		vise.wait(0)
		n += 1
		text = vise.storage.get("ticked" .. n)
	end
end

-- An error in one part gives only that one a rest, not the whole mod: it is tried again after a while, each time later.
parts.off, parts.falls = {}, {} -- name -> when it is tried again (ms); how often it fell
function parts.rest(what: string, why: any, ended: boolean?) -- ended: it was too much work for one call
	local n = (parts.falls[what] or 0) + 1
	parts.falls[what] = n
	local wait = if ended then 60 * n else ({ 5, 30, 120 })[n] or 300
	parts.off[what] = vise.perf.now_ms() + wait * 1000
	if n <= 5 then
		log(string.format("%s stopped, tried again in %d s: %s", what, wait, tostring(why)))
	end
	if n == 2 then
		parts.fell_news = true -- once may be chance
	end
end
function parts.safe(what: string, f: any, ...: any): any
	local off = parts.off[what]
	if off then
		if vise.perf.now_ms() < off then
			return nil
		end
		parts.off[what] = nil
	end
	local ok, got = pcall(f, ...)
	if ok then
		return got
	end
	host.fell = host.fell or what -- before any call: after VISE's limit the next one ends all of this, and host.mend goes on from here
	if string.find(tostring(got), "not enough memory", 1, true) ~= nil then
		if parts.short_of == nil then
			parts.short_of = what
			log(what .. ": not enough memory for a moment")
		end
	else -- without memory the next tick makes room: it goes on then
		parts.rest(what, got)
	end
	host.fell = nil
	return nil
end
-- What the handlers at the end of this file tell: an error that no part took care of, or the work was too much for one call.
host.mend = function(why: any, left: number?)
	local what = host.fell or "the mod's work"
	host.fell = nil
	if left ~= nil then
		log(string.format("too much work at once, %d more times possible", left))
		parts.rest(what, why, true)
	elseif parts.falls[what] == nil or string.find(tostring(why), "not enough memory", 1, true) == nil then
		parts.falls[what] = (parts.falls[what] or 0) + 1
		if parts.falls[what] <= 5 then
			log(what .. ": " .. tostring(why))
		end
		parts.fell_news = parts.fell_news or parts.falls[what] == 2
	end
end
parts.unsure = {} -- ticked by the game's count since the last save: gone when that save is loaded again
local function save_ticks()
	if parts.safe("marks of this save", parts.saves.changed) == true then
		parts.unsaved, parts.late_marks = nil, nil
		return
	end
	parts.late_marks = parts.off["marks of this save"] ~= nil -- they go to the shared list meanwhile, and to their save afterwards
	local ids = {}
	for id in parts.ticks.each(ticked) do
		table.insert(ids, id)
	end
	table.sort(ids)
	if not parts.keep_lines("ticked", ids) then
		parts.unsaved = (parts.unsaved or 0) + 1 -- tried again every 5 seconds, for a while
		if parts.unsaved > 1 and not parts.told_full then
			parts.told_full = true
			UI.notify(L("What you marked could not be saved."), { title = "Leonida Collectibles" })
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
local near_cat: any = { id = "near", name = "Closest To You", one = "Entry", spots = {}, found = 0, total = 0, mixed = true }
do
	for _, cat in ipairs(cats) do
		local _, same = parts.ticks.raw(cat)
		for _, s in ipairs(cat.spots) do
			local e = (s :: any)[1] // 16
			if not cat.more and buffer.readu16(same, e * 2) == e then -- else it is counted in another list
				near_cat.spots[1] = near_cat.spots[1] or s -- only the first: it says what kind of list this is
				near_cat.total += if parts.linked.extra(s.id) then 0 else 1
			end
		end
	end
	vise.wait(0)
	by_id.near = near_cat
	parts.extras.stunts(by_id, parts.folds)
end

local function recount()
	parts.linked.spread(found)
	local all, near = 0, 0 -- of every list, each entry once
	local function counts(id: string): boolean
		return parts.linked.counts(id, found)
	end
	for _, cat in ipairs(cats) do
		local own, n = parts.ticks.count(cat, parts.odd, counts)
		all += own
		if not cat.more then
			near += own
		end
		-- the game's own count wins where it has one
		cat.found = cat.seen or n
	end
	near_cat.found, parts.all_found = near, all
end
vise.wait(0)
recount()

-- Asks before a tick by hand. Closing the question any other way than Yes changes nothing.
-- The question stands at the foot of the menu, in place of the hint.
parts.words = require("leonidacollectibles_said") :: any
function parts.ask(name: string, on: boolean, list: string, yes: () -> ())
	local of = parts.ask_cat
	parts.ask_cat = nil
	parts.asking = { cat = of, name = name, on = on, list = list, yes = yes, age = 0 }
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
parts.fishing = require("leonidacollectibles_fishing") :: any
local function set_found(s: Spot, on: boolean)
	for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do -- the same thing at other places too
		found[id] = if on then true else nil
		ticked[id] = found[id]
		parts.version += 1
		parts.unsure[id] = nil
	end
	if (s :: any).what ~= nil then
		parts.missed.by_hand(s, on, ticked)
	elseif s.cat.met then
		parts.family.by_hand(s.id, on, found, ticked)
	end
	save_ticks()
	recount()
end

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

share.px, share.py, share.has_pos = 0, 0, false
local function read_player()
	if UI.hooks.player_pos == nil then
		return
	end
	local ok, x, y, z = pcall(UI.hooks.player_pos)
	if ok and type(x) == "number" and type(y) == "number" then
		share.px, share.py, share.has_pos = x, y, true
		share.pz = if type(z) == "number" then z else nil
	end
end

parts.sold = (function()
	local by: { [string]: any } = {}
	for _, s in ipairs(by_id.weapon.spots) do
		by[s.id] = s
	end
	for _, r in ipairs(require("leonidacollectibles_sold") :: any) do
		for id in string.gmatch(r[2], "%S+") do
			if by[id] ~= nil then
				by[id].note = r[1]
			end
		end
	end
end)()
local revealed: { [string]: boolean } = {} -- codes the player asked for

local function place(s: Spot): (number, number)
	return s.x, s.y
end

share.target = nil
local function distance(s: Spot): number
	local n: any = (s :: any)[1]
	n = if type(n) == "number" then parts.rows.far(n, share.px, share.py) else nil
	if n ~= nil then
		return n
	end
	if s.nowhere then
		return math.huge
	end
	local a: any = s.areas
	if a ~= nil then
		-- to the middle of the closest area, which becomes the spot's place
		local best, at = math.huge, 0
		for i = 0, buffer.len(a :: any) - 1, 8 do
			local d = math.sqrt((buffer.readi16(a, i) - share.px) ^ 2 + (buffer.readi16(a, i + 2) - share.py) ^ 2)
			if d < best then
				best, at = d, i
			end
		end
		if s ~= share.target then
			s.x, s.y, s.z = buffer.readi16(a, at), buffer.readi16(a, at + 2), buffer.readi16(a, at + 4)
		end
		return best
	end
	return math.sqrt((s.x - share.px) ^ 2 + (s.y - share.py) ^ 2)
end

-- How much higher or lower than the player it is, in words. nil: about the same, too far away to matter, or a height that is not certain.
function parts.above(s: Spot): string?
	if not share.has_pos or share.pz == nil or (s :: any).rough or s.nowhere or s.kept or s.cat.id == "bottle" or s.z == 0 or (s :: any).areas ~= nil or distance(s) >= 1000 then
		return nil
	end
	local up = math.floor(s.z - share.pz + 0.5)
	if math.abs(up) < 5 then
		return nil
	end
	local text, n = parts.units.height(up)
	return F(text, n)
end

local COMPASS = { "E", "NE", "N", "NW", "W", "SW", "S", "SE" }
local function where(s: Spot, at_x: number?, at_y: number?): string -- at: one of an animal's places, else the closest one
	if not share.has_pos or s.nowhere then
		return (s :: any).tag or ""
	end
	local d = distance(s)
	local x, y = place(s)
	if at_x ~= nil and at_y ~= nil then
		x, y = at_x, at_y
		d = math.sqrt((x - share.px) ^ 2 + (y - share.py) ^ 2)
	end
	if d < 5 then
		return L("here")
	end
	local turn = math.floor(math.atan2(y - share.py, x - share.px) / (math.pi / 4) + 0.5) % 8
	return parts.units.far(d) .. " " .. L(COMPASS[turn + 1])
end

local function nearest(cat: any): Spot?
	local best, best_d = nil :: Spot?, math.huge
	local skip = if cat.id == "near" then parts.extras.skip else nil
	for _, s in ipairs(cat.spots) do
		if not found[(s :: any)[1] or s.id] and (skip == nil or not skip[s.cat.id]) then
			local d = distance(s)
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

-- Two entries with one code. The game only says how many of them it has: both, or one, and then it is the one the player was beside when the number went up.
function parts.sync_pair(cat: any)
	local n = ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", cat.pair)
	if n == nil then
		return
	end
	if parts.pair_of == nil then
		parts.pair_of = {}
		for _, s in ipairs(by_id[cat.id].spots) do
			if s.key == cat.pair then
				table.insert(parts.pair_of, s)
			end
		end
	end
	local before, near, any = parts.pair_n, nil :: any, false
	parts.pair_n = n
	for _, s in ipairs(parts.pair_of) do
		s.left = nil
		if n >= 2 and not found[(s :: any)[1] or s.id] then
			found[(s :: any)[1] or s.id] = true
			cat.fresh = true
		end
		any = any or found[(s :: any)[1] or s.id] == true
		if share.has_pos and distance(s) <= NEAR and (near == nil or distance(s) < distance(near)) then
			near = s
		end
	end
	if n ~= 1 or any then
		return
	elseif before == 0 and near ~= nil then
		found[(near :: any)[1] or near.id], ticked[(near :: any)[1] or near.id], parts.unsure[near.id] = true, true, true -- kept as a mark: later the game can't say which
		cat.fresh = true
		save_ticks()
		log(near.id .. " ticked: the game counted one of the two here")
		return
	end
	for _, s in ipairs(parts.pair_of) do
		s.left = "You have collected this meteorite or the one about 115 m away. The game doesn't say which, so mark the right one yourself."
	end
end
local function sync_keyed(cat: any)
	local pair = false
	for _, s in ipairs(cat.spots) do
		if s.key ~= nil and s.key == cat.pair then
			pair = true
		elseif s.key ~= nil and not found[(s :: any)[1] or s.id] then
			local n = ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key)
			if n ~= nil and n > 0 then
				found[(s :: any)[1] or s.id] = true
				cat.fresh = true
			end
		end
	end
	if pair then
		parts.sync_pair(cat)
	end
end

-- Before the codes of a list are used: they have to add up to the game's total. That also counts lines of the game's list without a known code,
-- so it can be higher by as many as those are, but never lower.
function parts.prove(cat: any)
	local n, all, unknown = 0, 0, 0
	for _, h in ipairs(cat.live) do
		local f = ask("_COLLECTABLE_CATEGORY_GET_NUM_FOUND", "u32,u32->i32", h, 0)
		local t = ask("_COLLECTABLE_CATEGORY_GET_COUNT", "u32,u32->i32", h, 0)
		if f == nil or t == nil then
			return
		end
		all += f
		unknown += t
	end
	local pair = 0
	for _, s in ipairs(cat.spots) do
		local shared = s.key ~= nil and s.key == cat.pair
		pair += if shared then 1 else 0
		if s.key ~= nil and pair < 2 or s.key ~= nil and not shared then -- the two with one code are asked about once
			local got = ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key) or 0
			local two = shared or cat.twice[s.key] == true
			unknown -= if two then 2 else 1
			n += if shared then math.min(got, 2) elseif got <= 0 then 0 elseif two then 2 else 1
		end
	end
	unknown = math.max(0, unknown)
	cat.proof = n <= all and all - n <= unknown
	cat.apart = unknown -- the total can have these, but no entry can say so
	log(string.format("check: %s: %d by code, the game's total %d, %d without a known code%s", cat.id, n, all, unknown, if cat.proof then "" else ": the codes are left out"))
end
-- The closest one the game has no code for: the others say it themselves.
function parts.without_code(cat: any): Spot?
	local best, best_d = nil :: Spot?, math.huge
	for _, s in ipairs(cat.spots) do
		if not found[(s :: any)[1] or s.id] and ((s :: any).key == nil or cat.proof == false) then
			local d = distance(s)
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
	local s = if cat.prove or cat.id == "flamingo" then parts.without_code(cat) else nearest(cat)
	if s ~= nil and share.has_pos and distance(s) <= near then
		found[(s :: any)[1] or s.id] = true
		ticked[(s :: any)[1] or s.id] = true -- the game only says how many, not which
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
		if s.stat ~= nil and not found[(s :: any)[1] or s.id] then
			local first = is_done(cat.done, s.stat[1])
			local all = first and (s.stat[2] == nil or is_done(cat.done, s.stat[2]))
			if s.both then
				s.left = if first and not all then "Jason still has to." elseif not first and is_done(cat.done, s.stat[2]) then "Lucia still has to." else nil
			end
			if all then
				found[(s :: any)[1] or s.id] = true
			end
		end
	end
end

-- Labs: the game swaps a destroyed one for its burnt building.
local function sync_burnt(cat: any)
	for _, s in ipairs(cat.spots) do
		if s.burnt ~= nil and not found[(s :: any)[1] or s.id] then
			local ok, on = pcall(vise.native.call, "STREAMING::IS_IPL_ACTIVE_HASH", "u64->b", s.burnt)
			if ok and on == true then
				found[(s :: any)[1] or s.id] = true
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
	s.x, s.y, s.nowhere, s.kept = share.px, share.py, nil, true
	s.cat.placed = nil
	places[s.id] = string.format("%.1f,%.1f", share.px, share.py)
	local out = {}
	for id, p in pairs(places) do
		table.insert(out, id .. "=" .. p)
	end
	table.sort(out)
	parts.keep("places", table.concat(out, "\n"))
	log(string.format("place kept: %s at %.1f %.1f", s.id, share.px, share.py))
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
-- Gym memberships: an item in the player's inventory. Garages and some secrets: a flag of their place. Hunting areas: discovered or not. Wrecks and cars: all of their codes.
function parts.has_item(s: any, bag: any): (boolean, number?)
	if s.cat ~= nil and s.cat.id == "hunting" and s.place ~= nil then -- MISC::_IS_DISCOVERED_CONTENT_LOCATION
		local ok, on = pcall(vise.native.call, "0xABB2FEE2751F2952", "u32->b", s.place)
		return ok and on == true, if ok then (if on == true then 1 else 0) else nil
	elseif s.place ~= nil then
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
	for _, s in ipairs(if cat.id == "wyman" then cat.every or cat.spots else {}) do
		if places_of[s.codes] == nil then
			local _, n = parts.has_item(s, nil)
			places_of[s.codes] = n or 0
			sum += n or 0
		end
		s.left = if places_of[s.codes] > 0 and not found[(s :: any)[1] or s.id] then F("%d of %d done.", places_of[s.codes], #s.codes) else nil
		cat.parts = sum
	end
	for _, s in ipairs(cat.every or cat.spots) do
		if not found[(s :: any)[1] or s.id] then
			local has, n = cars[s.codes or 0], nil
			if has == nil then
				has, n = parts.has_item(s, bag)
				if cat.id == "wyman" then
					cars[s.codes] = has
				end
			end
			if has then
				found[(s :: any)[1] or s.id], s.left = true, nil
				cat.fresh = true
			elseif cat.id == "garage" then
				local sale = parts.world.sale[s.id]
				s.left = if sale ~= nil and parts.unlocked(sale) == false and parts.veil.need(s.id, "garage") == nil then "Not available yet." else nil
			elseif cat.id == "dive" then
				s.left = if n > 0 then string.format("%d of %d done.", n, #s.codes) else nil
			end
		end
	end
end
-- Is this challenge of the game done? The game's own scripts ask like this, but with other sets: leonidacollectibles_proof only believes it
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
-- Lists whose marks are only believed while they agree with the game's total (leonidacollectibles_proof). Its lines wait for the log's turn.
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
	for _, s in ipairs(cat.every or cat.spots) do
		if not found[(s :: any)[1] or s.id] then
			for _, name in ipairs(parts.pack.each(s.names)) do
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
					found[(s :: any)[1] or s.id] = true
					break
				elseif ok and on == true then
					found[(s :: any)[1] or s.id] = true
					if s.nowhere and not cat.waiting and cat.base == "kitcollected" and share.has_pos then
						keep_place(s)
					end
					break
				end
			end
		end
	end
end

-- Places with statistics of their own (leonidacollectibles_marks). A robbery only counts for the game when everything was taken:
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
	for _, s in ipairs(cat.every or cat.spots) do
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
				found[(s :: any)[1] or s.id] = true
			elseif robbed and n > 0 then
				table.insert(begun, s)
				s.left = if found[(s :: any)[1] or s.id] then nil else "You robbed this location before, but left some of the loot. The location counts once you have taken all of it."
			elseif n >= #s.marks then
				found[(s :: any)[1] or s.id] = true
			elseif n > 0 and not found[(s :: any)[1] or s.id] then
				s.left = string.format("%d of %d done.", n, #s.marks)
			end
		end
	end
	local all = if every and parts.robberies[cat.id] ~= nil then stat(0x85209C63, parts.robberies[cat.id]) else nil
	if all ~= nil and all > 0 and all == #begun and not cat.sure then
		for _, s in ipairs(begun) do
			found[(s :: any)[1] or s.id], s.left = true, nil
		end
	end
end

-- Standout vehicles without a code of their own (leonidacollectibles_sets).
function parts.sync_sets(cat: any)
	if cat.of_id == nil then
		cat.of_id = {}
		for _, s in ipairs(cat.every or cat.spots) do
			cat.of_id[s.id] = s
		end
	end
	parts.sets.sync(function(code)
		return is_done(cat.base, code) or parts.met(cat, code)
	end, found, function(ids)
		local best, best_d = nil, NEAR
		for _, id in ipairs(ids) do
			local s = cat.of_id[id]
			if share.has_pos and s ~= nil and not s.nowhere then
				local d = distance(s)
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
function parts.unlocked(id: number): boolean? -- only asked. nil: the game can't say
	if not share.has_pos or not vise.native.available() then
		return nil
	end
	local ok, on = pcall(vise.native.call, "UNLOCK::UNLOCK_IS_UNLOCKED", "u32,i32->b", id, 0)
	return if ok then on == true else nil
end
-- Random events and 15 secrets, from a table in the game's memory (leonidacollectibles_met). Set MET to false to mark all of
-- them by hand: everything else follows from it, also what the menu says about these entries.
parts.MET = true
if parts.MET then
	parts.family = require("leonidacollectibles_met")
end
function parts.sync_met(cat: any)
	local joined = parts.family.read(vise.memory.read, parts.hover.base, log)
	local new = parts.family.sync(cat, joined, found)
	if new ~= nil and new > 0 then
		cat.fresh = true
		log(string.format("met: %s: %d more, from the families that were joined", cat.id, new))
	end
end
for _, cat in ipairs(cats) do
	cat.met = parts.MET and (cat.id == "event" or cat.id == "egg") or nil
	if cat.id == "kirk" then
		cat.quest = { place = 0xD5836920 } -- ft_css_mmges: his search, done
	end
	if cat.quest ~= nil or cat.met or cat.proved or cat.items or cat.marked or cat.keyed or cat.live ~= nil or cat.done ~= nil or cat.burns or cat.kind ~= nil or cat.base ~= nil or cat.counter ~= nil or cat.id == "cheat" then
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
	if cat.met then
		parts.safe("met", parts.sync_met, cat)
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
	elseif cat.id == "cheat" then
		parts.veil.cheats(parts.unlocked)
	elseif cat.quest ~= nil then
		cat.over = parts.has_item(cat.quest, nil)
		if cat.over then -- the search is finished: nothing left to find
			for _, s in ipairs(cat.spots) do
				found[(s :: any)[1] or s.id] = true
			end
		end
	end
	cat.waiting = nil
end
-- Only a few entries of a list, those close to the player.
function parts.sync_some(cat: any, spots: { any })
	local few = table.clone(cat)
	few.spots, few.every = spots, nil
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
	parts.ticks.clear()
	parts.trophies.reset()
	parts.look_veil(nil) -- until this one is read
	table.clear(parts.unsure)
	parts.needs.forget()
	parts.ask_at, parts.gang_at = nil, nil
	parts.world.reset()
	parts.emptied.reset()
	parts.check.reset()
	parts.proof.reset()
	parts.sets.reset()
	parts.clothes.reset()
	for id in pairs(ticks) do
		parts.ticks.add(id)
	end
	for _, cat in ipairs(synced) do
		cat.seen, cat.proof, cat.waiting = nil, nil, true
		parts.pair_n = nil
	end
	parts.fell = false
	recount()
	parts.keep_from = vise.perf.now_ms() + 60000
	parts.load = { since = 0, redraw = true } -- its lists are drawn again when its counts are in
end
function parts.lines_of(key: string): { string }
	local out = {}
	local n, text = 1, vise.storage.get(key)
	while type(text) == "string" do
		for id in string.gmatch(text, "[^\n]+") do
			table.insert(out, parts.new_ids[id] or id)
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
		known = parts.ticks.known, pack = parts.ticks.pack,
		unsure = function()
			return parts.unsure
		end,
		sure = function()
			table.clear(parts.unsure)
		end,
		picked = function(slot: number, own: boolean)
			parts.safe("subcategories of this save", parts.mapsets.loaded, slot, own)
		end,
		saved = function(slot: number)
			parts.safe("subcategories of this save", parts.mapsets.written, slot)
		end })
end

-- The Progress pages ------------------------------------------------------------------------
-- Every count and percentage comes from the game's own statistics (read only).

share.overall = nil

-- What is on the game's map (more below).
type Shade = { key: string, name: string, at: buffer, ids: { number }, cat: any, spots: { Spot }?,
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

-- What counts for two lists: the line of the 100% list says where its number comes from, the other one what it counts toward.
parts.toward = {} :: { [string]: string }
for _, page in ipairs(PAGES) do
	for _, l: any in ipairs(page.lines) do
		if l.with ~= nil then
			parts.toward[l.cat] = l.name
		end
	end
end
function parts.both(l: any, cat: any)
	l.own_hint = l.own_hint or l.hint
	if l.toward ~= nil then
		l.hint = F("Also counts toward %s (100%%).", L(parts.toward[l.toward])) .. " " .. L(l.own_hint)
		return
	end
	local sum, here, of_all = parts.whole.others(l), cat.found, l.raw or -1
	here -= if l.inside then sum else 0
	local base = if l.cat == "book" then l.hint else l.own_hint -- that one can say how many are not marked yet
	l.hint = L(base)
	if not cat.waiting and sum > 0 and (here + sum == of_all or l.of ~= nil and of_all >= l.of and here + sum >= of_all) then
		local a, b = by_id[l.with[1]], by_id[l.with[2] or ""]
		l.hint ..= " " .. if b ~= nil then F("%d here, %d from %s and %d from %s.", here, a.found, L(a.name), b.found, L(b.name)) else F("%d here, %d from %s.", here, sum, L(a.name))
	end
end
function parts.untold(l: any, cat: any, n: number?)
	l.own_hint = l.own_hint or l.hint
	local more = 0
	if not cat.waiting and (cat.seen or n) ~= nil then
		more = cat.seen or n
		for _, s in ipairs(cat.every or cat.spots) do
			more -= if not parts.linked.counts(s.id, found) then 0 elseif cat.twice ~= nil and cat.twice[s.key] then 2 else 1
		end
	end
	l.hint = if more >= 1 then F(parts.words.of(cat.id, "%d more were collected before, and the game doesn't say which ones. Mark those yourself."), more) else l.own_hint
end

-- line.part: 0 to 1 for the bar. line.value: the text. line.done: nothing left to do.
local function read_one(l: any)
	if l.fixed or l.trophy ~= nil then
		return -- their modules fill these in
	end
	if l.set ~= nil then
		local c = l.set.choices[choice(l.set)]
		local by = parts.binds.by[l.set.id]
		l.dim = l.set.id == "hide_extras" and parts.extras.all(set)
		if parts.binds.own(l.set.id) then
			c = { 0, (parts.binds.text(l.set.id)), (parts.binds.hint(l.set.id)) }
		end
		l.value, l.hint = if c[1] == "hex" then set[l.set.id] else c[2], if by ~= nil then F("Already used by \"%s\". This one stays off until you pick another.", L(by)) else c[3] or l.set.hint
		if l.set.risk ~= nil then -- the wide menu has a box for it
			l.hint = L(l.hint) .. " " .. L(l.set.risk)
		end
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
		if cat.quest ~= nil then -- three are enough, and which ones the game does not say
			of = l.of
			n = if cat.over then of else math.min(n, of)
		end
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
	if cat ~= nil and (l.with ~= nil or l.toward ~= nil) then
		parts.both(l, cat)
	end
	if l.cat == "payday" or l.cat == "bank" then
		local warn = parts.veil.warn(l.cat)
		l.own_hint = l.own_hint or l.hint
		l.hint = if warn ~= nil then L(l.own_hint) .. " " .. L(warn) else l.own_hint
	end
	if l.cat == "task" and n ~= nil and cat ~= nil then
		l.value = string.format("%d/%d", n, of)
		l.own_hint = l.own_hint or l.hint
		l.hint = L(l.own_hint) .. " " .. F("This subcategory has %d with a name, %d of them done.", cat.total, cat.found) .. " " .. L("At least 273 different ones are known. The game does not show a total.")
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

function parts.sort_colours() -- by name, and last what puts them all back
	table.sort(parts.colour_lines, function(a: any, b: any)
		if (a.action ~= nil) ~= (b.action ~= nil) then
			return b.action ~= nil
		end
		return a.name < b.name
	end)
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
	parts.unlisted = { name = "", lines = { { name = "Trading Cards", cat = "card", hint = "Every single card." } } } :: any
	table.insert(PAGES, 1, next_page)
	for _, page in ipairs(PAGES) do
		if page.name == "Extras" then
			table.insert(page.lines, 2, { name = "Search", hint = "Find any entry by its name, or by the name of its subcategory.", action = "search" })
		end
	end
	parts.colour_lines, parts.merge.lines = {}, {}
	local lines, keys, map = {}, {}, {
		{ name = "Everything for 100%", hint = "The 200 closest entries that still count for 100%, from every subcategory, on the game's map.", action = "all" },
		{ name = "Clear the Map", hint = "Takes every subcategory off the game's map. Your route stays.", action = "clear" },
		{ name = "Restore Last Selection", hint = "Puts the subcategories back on the map that \"Clear the Map\" or \"All off the map\" took off last. What is on the map now stays.", action = "restore" },
	}
	local on_map_page = { rows = true, icons = true, hover = true, reach = true, say = true, shown = true, size = true }
	for _, s in ipairs(SETTINGS) do
		if s.id == "updates" then
			parts.mouse.line = { name = s.name, hint = s.hint, set = s }
		elseif s.merged then
			table.insert(parts.merge.lines, { name = s.name, hint = s.hint, set = s, icon = s.icon })
		elseif s.list == nil then
			table.insert(if s.spoils and set.teleport ~= true then {} elseif parts.binds.own(s.id) then keys elseif on_map_page[s.id] then map else lines, { name = s.name, hint = s.hint, set = s })
		elseif by_id[s.list] ~= nil then
			s.name = by_id[s.list].name
			table.insert(parts.colour_lines, { name = s.name, hint = s.hint, set = s, icon = s.list })
		end
	end
	table.insert(lines, { name = "Reset Settings", hint = "Puts every setting and keybind back to default. What is marked as collected stays.", action = "reset" })
	-- install.ps1 -Update reads the version from the next line: leave its beginning like this
	table.insert(lines, { name = "Leonida Collectibles", fixed = true, icon = "book", value = "1.5.1", hint = "The version of the mod you have installed." })
	table.insert(lines, { name = "Based on Save Garage", fixed = true, icon = "book", value = "",
		hint = "Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). A modified version, not the official one, and not made, checked or supported by NotHGM." })
	table.insert(lines, { name = "Based on CompletionistVI", fixed = true, icon = "book", value = "", hint = "The menu and most of the data: CompletionistVI by bigFloofster (MIT). Everyone else is in CREDITS.md. No warranty; you may share it under the GPL-3.0." })
	table.insert(lines, { name = "Fluxer", icon = "discover", action = "fluxer", link = "https://fluxer.gg/SzqBWJoo", hint = "Questions, ideas and news about the mod, on Fluxer: fluxer.gg/SzqBWJoo" })
	table.insert(lines, { name = "Setup", icon = "check", action = "setup", hint = "The page from your first start: what the mod shows, and helpers such as the missables warning." })
	table.insert(lines, { name = "Report a Problem", hint = "Writes what a report needs to vise.log. Then run report.bat from the mod's download.", action = "report", notes = {
		{ "i", "How it works", "Press the button here, then run report.bat. It puts copies into one zip, shows you what is in it, and opens the mod's page on GitHub. Nothing is sent by itself: you add the zip to your report there, or you don't." },
		{ "!", "What becomes public", "Your newest save, vise.log, and the mod's own file with what you collected and your settings, if you leave them in. Your Windows name is taken out of the log.",
			"Anyone can download the zip from GitHub and keep it, even if the report is deleted later. report.bat explains each file and lets you leave any of them out." } } })
	table.insert(keys, { name = "Reset Keybinds", hint = "Puts every keybind back to default. Your other settings stay.", action = "reset_keys" })
	table.insert(parts.colour_lines, { name = "Reset Icon Colors", hint = "Puts every icon color back to default. Your other settings stay.", action = "reset_colors" })
	parts.sort_colours()
	parts.sessions = { name = "Sessions", lines = {} :: { any } }
	parts.missed.page.about_it = "Missions, vehicles, weapons and clothing that you can only get for a limited time."
	parts.trophies.page.about_it = "The game's trophies, and how far you are with each."
	table.insert(PAGES, parts.missed.page)
	table.insert(PAGES, parts.clothes.page)
	table.insert(PAGES, parts.trophies.page)
	-- These have no tab: a line in the settings leads there.
	for _, sub in ipairs({ { "Icon Colors", "art", "The color of each subcategory's icons on the map.", parts.colour_lines },
		{ "Combined Subcategories", "map", "Which subcategories combine their markers with each other when the map is zoomed out. Markers of one subcategory always do. Where the markers run out, related subcategories combine even if they are off here, and the marker card then says so.", parts.merge.lines }, { "Sessions", "clock", "What you collected and did in this session and in the ones before.", parts.sessions.lines },
		{ "Map", "map", "What shows on the game's map.", map }, { "Keybinds", "gear", "The shortcuts of this mod, for keyboard and controller.", keys } } :: { any }) do
		table.insert(PAGES, { name = sub[1], lines = sub[4], sub = true } :: any)
		table.insert(lines, 1, { name = sub[1], page = sub[1], icon = sub[2], hint = sub[3], fixed = true, value = "" })
	end
	table.insert(lines, 1, { name = "Menu Categories", hint = "Which categories this menu has, and in what order.", cat = parts.pages.cat.id, fixed = true, icon = "card", value = "" })
	for i, l in ipairs(lines) do
		if l.set ~= nil and l.set.id == "lang" then -- the first one
			table.insert(lines, 1, table.remove(lines, i))
			break
		end
	end
	parts.mouse.about = { name = "Menu Guide", fixed = true, legend = true, icon = "discover", value = "", version = "1.5.1", hint = "What the signs and colors in this menu mean, and which version this is." }
	table.insert(lines, 1, parts.mouse.about)
	parts.mouse.lines = lines
	parts.mouse.ask = { name = "Check for Updates", hint = "Asks the mod's add-on to look on GitHub for a newer version now.", action = "newest" } -- only while the add-on is there
	table.insert(PAGES, { name = "Settings", about_it = "How the mod looks, what it counts, and its keybinds.", lines = lines, binds = true } :: any)
end

parts.story_line = { name = "Story & Tasks", fixed = true, icon = "gear", value = "Hidden", note = true, hint = "Story missions and optional tasks are hidden to avoid spoilers. You can turn them on in Settings." }
local function sort_next()
	parts.extras.no_search = parts.wide.on()
	parts.extras.next(next_page.lines, PAGES, pct_lines, set, parts.story_line)
end

local function read_pages()
	local story = set.story == true or not parts.extras.hidden(set) -- without its missions the category still has what completionists want
	if parts.pages.n == 0 then
		parts.pages.story, parts.pages.missables = story, set.missables ~= false
	elseif parts.pages.story ~= story or parts.pages.missables ~= (set.missables ~= false) then
		parts.pages_changed(function()
			parts.pages.show_story(story, set.missables ~= false)
		end)
		parts.pages_due = true -- making them anew was enough for this tick
		return
	end
	parts.missions.lines(PAGES)
	local other = parts.extras.kinds(PAGES, set, parts.veil.owns("wyman"))
	if parts.extras.lines(PAGES, set) or other then
		parts.card_lines = {}
		parts.extras.map()
	end
	share.overall = stat("totalprogressmade", nil)
	parts.extras.each(read_line)
	for _, l in ipairs(parts.unlisted.lines) do
		read_line(l)
	end
	for _, page in ipairs(PAGES) do
		if page.binds == nil or parts.pages.read ~= true then -- the settings: in the tick after, except the first time
			for _, l in ipairs(page.lines) do
				read_line(l)
			end
		end
	end
	parts.pages.read, parts.pages_rest = true, true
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
	local known: { [string]: any }, home: { [string]: any } = {}, {} -- those asked for before, and the list others with this beginning are in
	function parts.spot_of(id: string): any -- an entry of any list, by its id
		if known[id] ~= nil then
			return known[id] or nil
		end
		local n = parts.ticks.number(id)
		if n ~= nil then
			known[id] = parts.rows.entry(n)
			return known[id]
		end
		local start = string.match(id, "^%a+") or id
		local first = home[start]
		for pass = if first ~= nil then 1 else 2, 2 do
			for _, cat in pairs(if pass == 1 then { first } else by_id :: any) do
				for _, s in ipairs(if cat.mixed or cat.fixed or cat.at ~= nil or pass == 2 and cat == first then {} else cat.spots) do
					if s.id == id then
						known[id], home[start] = s, cat
						return s
					end
				end
			end
		end
		if parts.load.done == true then
			known[id] = false -- all of them were looked through: not again
		end
		return nil
	end
	parts.veil.use({ set = set, found = found, lists = by_id })
	parts.missions.use({ tools = parts.veil.mask, found = found, set = set, F = F, L = L, task = function(id: number): boolean
		local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", id)
		return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0
	end, read = function(base: any, qualifier: any, owner: any): number
		return math.max(parts.mark_value({ base, hash(qualifier), hash(owner), 1 }), stat(base, qualifier, owner) or 0)
	end })
	parts.missed.use({ ticked = ticked, worn = parts.clothes.has, certain = function(s: any): boolean
		return parts.certain(s)
	end, set = set, found = found, log = log, F = F, L = L, spot = parts.spot_of, name = parts.missions.name, mask = parts.say, veil = parts.veil, task = function(id: number): boolean -- only asked: is the job marked as done?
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
	parts.whole.use({ veil = parts.veil, set = set, lists = by_id, clothes = parts.clothes, missed = parts.missed, trophies = parts.trophies, found = found, read = parts.is_read })
	parts.session.use({ L = L, F = F, log = log, now = parts.box.now, keep = parts.keep, tracked = lines })
	parts.trophies.use({ hidden = function(): boolean
		return set.story ~= true
	end, goal = parts.goal, log = log, stat = stat, found = found, cards = by_id.card.spots, overall = function()
		return share.overall
	end })
end
-- Every 5 seconds. The session starts when every list was read from the game once: what that finds is not new.
parts.time = 0
-- What is hidden (lib/leonidacollectibles_veil): looked at when a save is loaded, every 5 seconds, and when its settings change.
parts.near_all = near_cat.total
function parts.look_veil(ask: any)
	local changed = parts.veil.look(ask)
	if changed == nil then
		return
	end
	local less = 0
	for id in pairs(changed) do
		local cat = by_id[id]
		log(string.format("%s: %d of %d shown", id, #cat.spots, #cat.every))
	end
	for _, id in ipairs({ "standout", "variant", "garage" }) do
		less += if by_id[id].more then 0 else by_id[id].less or 0
	end
	near_cat.total = parts.near_all - less
	parts.extras.veiled.wyman = parts.veil.away("wyman") or nil
	for i = #parts.colour_lines, 1, -1 do
		if parts.colour_lines[i].icon == "wyman" then
			parts.wyman_colour = table.remove(parts.colour_lines, i)
		end
	end
	if not parts.veil.away("wyman") and parts.wyman_colour ~= nil then
		table.insert(parts.colour_lines, parts.wyman_colour)
		parts.sort_colours()
	end
	parts.folds.rest(nil)
	recount()
	parts.version += 1 -- an open list is made anew
	parts.pages_due = true
	if next(changed) ~= nil and ask ~= nil and parts.shade_again ~= nil then
		parts.shade_again(changed)
	end
end
parts.look_veil(nil)
-- Why an entry can't be collected or done yet: it needs an edition, or a tool. nil: it can.
function parts.need(s: any): string?
	if found[s[1] or s.id] then
		return nil
	end
	local id = if s.cat ~= nil then s.cat.id else nil
	local why = parts.veil.need(s.id, id) or parts.veil.warn(id)
	return if why ~= nil then L(why) else nil
end
-- A text of the mod for the player: no names of hidden missions, and none of tools they do not have yet.
function parts.say(text: string, known: string?): string
	local safe = parts.veil.mask(text)
	return parts.missions.say(safe, if safe == text then known else nil)
end
function parts.keep_session()
	if not share.has_pos or share.overall == nil then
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
	parts.session.look(parts.time, share.overall, parts.all_found, counts)
	parts.time = 0
end

share.news, share.news_age = "", 0 -- shown at the foot of the menu for a while after it opens

local function since_last()
	if not share.has_pos then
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
	local now = share.overall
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
		share.news, share.news_age = F("Since last time: %s", text) .. ".", 0
		log("since last time: " .. text)
	end
end

-- Shaded areas on the game's map ------------------------------------------------------------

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

local FIT: any = require("leonidacollectibles_fit") -- the lists on the map, grouped by the add-on

local function wipe(s: Shade)
	for _, id in ipairs(s.ids) do
		PINS.remove(id)
	end
	table.clear(s.ids)
end
-- A whole list knows what each marker shows, in a byte: 0 nothing yet, 1 not found, 2 found.

function parts.map_name(name: string, spot: any, n: number?): string
	local latin = SPEAK.latin()
	name = SPEAK.on_map(name, parts.english[spot])
	if n ~= nil and n > 1 then
		name ..= " " .. if latin then fold(F("and %d more", n - 1)) else string.format("and %d more", n - 1)
	end
	return name
end
-- One pin: the icon of its list, with the name of what is there.
local function pin(cat: any, name: string, on: boolean, x: number, y: number, z: number, r: number, spot: any, n: number?, circle: string?): number? -- n: how many places it stands for, circle: of which entry's circles it is
	local about: any = spot
	if circle ~= nil or spot == nil or spot.cat ~= cat or spot.name ~= name then
		about = { plain = true, spot = spot, cat = cat, name = name, circle = circle }
	end
	local list = if spot ~= nil and spot.cat == cat then PINS.list(spot) else cat.id
	if n == 0 then -- it is away while the map is open: it needs no name
		return PINS.add(list, " ", on, x, y, z, r, about)
	end
	name = parts.map_name(name, spot, n)
	local id = PINS.add(list, if on then name .. " (" .. SPEAK.map(parts.words.of(cat.id, "Collected")) .. ")" else name, on, x, y, z, r, about)
	if id ~= nil and n ~= nil and n > 1 then
		PINS.only_big(id)
	end
	return id
end

local function paint(s: Shade)
	if s.all ~= nil then
		FIT.dirty()
		return
	end
	for i = 1, buffer.len(s.at) // 16 do
		local p = ((s.ahead or s.spots or {}) :: any)[i]
		local x, y, z, r = buffer.readf32(s.at, i * 16 - 16), buffer.readf32(s.at, i * 16 - 12), buffer.readf32(s.at, i * 16 - 8), buffer.readf32(s.at, i * 16 - 4)
		local circle = if p ~= nil and p.areas ~= nil and s.key == p.id and PINS.round(r) then s.key else nil -- many events have only a location, no circle
		for part = 1, if circle ~= nil then 2 else 1 do -- a circle has a marker in its middle: its card says what the circle is for
			local id = pin(s.cat, if p ~= nil then p.name else s.name, false, x, y, z, if part == 1 then r else 0, p, nil, circle)
			if id ~= nil then
				table.insert(s.ids, id)
			end
		end
	end
end

function parts.spot_at(s: any, i: number): (number, number, number) -- where its marker goes
	local p = s.spots[i]
	local x, y = place(p)
	if p.areas ~= nil then -- the same animal has a pin for each of its places
		x, y = buffer.readf32(s.at, i * 16 - 16), buffer.readf32(s.at, i * 16 - 12)
	end
	return x, y, if p.areas ~= nil then buffer.readf32(s.at, i * 16 - 8) else p.z
end
-- The marker of one entry of a whole subcategory close to the player, for the minimap, and its style. Grey when it is collected, and never with a circle.
local function paint_spot(s: Shade, i: number, on: boolean): (number?, number?)
	local p = (s.spots :: any)[i] :: Spot
	local x, y, z = parts.spot_at(s, i)
	return pin(p.cat, p.name, on, x, y, z, 0, p, 0), PINS.style(PINS.list(p), on)
end

-- Can the lists be on the map? They need the mod's add-on. "wait": it has not answered yet, "none": it is missing or blocked, "failed": something else is wrong.
function parts.map_state(): string
	if parts.split.broken or parts.hover.checked and not parts.hover.sees then
		return "failed"
	elseif PS5 or parts.mouse.missing() then
		return "none"
	end
	return if parts.mouse.zoom and parts.hover.sees then "yes" else "wait"
end
function parts.map_trouble(): string? -- why not, for the player
	local state = parts.map_state()
	return if state == "none" then L("The map markers need the mod's add-on, and it is missing or blocked. Close the game and run install.bat again.") .. " " .. L("If your antivirus removed it, restore it there first. The menu and your progress work without it.")
		elseif state == "failed" then L("The map markers stopped working. Restart the game to bring them back.") else nil
end
function parts.tell_map()
	local why, now = parts.map_trouble(), vise.perf.now_ms()
	if why ~= nil and parts.load.done and (parts.map_told == nil or now - parts.map_told > 10000) then -- once for many lists at a time
		parts.map_told = now
		UI.notify(why, { title = L("Map markers"), keep = true })
	end
end
FIT.use({ now = vise.perf.now_ms, menu = function(): boolean
	return parts.menu_open ~= nil and parts.menu_open()
end, shades = shades, found = found, pins = PINS, log = log, events = vise.events, make = paint_spot, no_memory = function(): boolean
	return parts.no_memory()
end,
	used = function(): number?
		return parts.hover.used()
	end,
	mini = function(spot: any): boolean -- has the minimap a marker for it already?
		return share.minis ~= nil and share.minis[spot.id] ~= nil and spot.areas == nil
	end,
	player = function(): (number, number)
		return share.px, share.py
	end,
	waste = function(n: number?)
		parts.waste = if n ~= nil then string.rep(" ", 80000 + n) else nil -- on to the 14 MB
	end,
	tell = parts.tell_map,
	state = parts.map_state,
	off = function(spot: any) -- on the minimap
		local m = (share.minis or {})[spot.id]
		if m ~= nil then
			PINS.remove(m.id)
			share.minis[spot.id] = nil
		end
	end })
parts.limit = require("leonidacollectibles_limit") :: any
do
	local row: any = nil
	for _, s in ipairs(SETTINGS) do
		row = if s.id == "limit" then s else row
	end
	parts.limit.use({ events = vise.events, log = log, L = L, row = row, all = FIT.limit, tell = function(text: string)
		UI.notify(text, { title = L("Higher Map Marker Limit"), keep = true })
	end })
end
parts.load_now = function(): number? -- for the open map: how far it was when the map opened, nil when all is there
	return if parts.load.done ~= true and share.has_pos or FIT.lacking() then parts.load_far() else nil
end
parts.map_use = FIT.use_now -- do the icons work, for the menu
-- The markers of the open map, grouped by zoom.
parts.split = require("leonidacollectibles_split") :: any
parts.split.use({ log = log, events = vise.events, found = found, pins = PINS, where = parts.spot_at, say = PINS.say, merge = function(): any
	return parts.merge.now(set)
end, wanted = function(): boolean
	return parts.map_state() == "yes"
end, read = function(at: number, size: number): buffer?
	return vise.memory.read(at, size)
end, extra = function(): { { number } }
	local out = {}
	for _, m in pairs(share.minis or {}) do
		if m.style ~= nil then
			table.insert(out, { m.id, m.style })
		end
	end
	FIT.extra(out)
	return out
end, goal = function(): (number?, number?)
	local d = GameUI.map.destination.get()
	if d == nil then
		return nil, nil
	end
	return d.x, d.y
end, told = function()
	parts.tell_map()
end, words = function(of: any, n: number): string
	local spot = of.spot
	return parts.map_name(of.name, spot, n) .. if spot ~= nil and found[(spot :: any)[1] or spot.id] then " (" .. SPEAK.map(parts.words.of(of.cat.id, "Collected")) .. ")" else ""
end })
-- The destination on places of the mod: the one the card showed, and gone once that is collected.
parts.way = require("leonidacollectibles_way") :: any
parts.way.use({ log = log, found = found, goal = GameUI.map.destination.get, set = GameUI.map.destination.set_coords, clear = GameUI.map.destination.clear,
	send = parts.split.send, where = parts.split.place_of })
function parts.pin_at(id: number): any
	local of = if parts.split.on() then parts.split.at(id) else false
	if of == false then
		return PINS.live.at(id)
	end
	return of
end
local function paint_more(dt: number)
	FIT.tick(dt, #parts.jobs > 0)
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

local function shade(key: string, name: string, places: { number }, cat: any, spots: { Spot }?, all: boolean?, ahead: { Spot }?): Shade?
	-- What a setting draws again keeps its place in the row, and what comes back from last time counts as the oldest.
	local i = if parts.in_place then shade_index(key) or 1 else nil
	places = parts.pack.list(places)
	local at = buffer.create(#places // 4 * 16)
	for k = 1, #places // 4 * 4 do
		buffer.writef32(at, k * 4 - 4, places[k])
	end
	unshade(key)
	local s: Shade = { key = key, name = name, at = at, ids = {}, cat = cat, spots = spots, all = if all then buffer.create(#places // 4) else nil, ahead = ahead }
	if all and spots ~= nil and cat.spots ~= nil and #spots == #cat.spots then -- all of its list: no second table of them
		local same = true
		for k, p in ipairs(cat.spots) do
			same = same and rawequal(spots[k], p)
		end
		s.spots = if same then cat.spots else spots
	end
	if all and spots ~= nil then -- one that grew by itself has room for up to twice as many
		s.spots = if s.spots ~= spots then s.spots else table.move(spots, 1, #spots, 1, table.create(#spots) :: any)
	end
	FIT.more(all == true)
	if all then
		log(string.format("%s: going on the map, %d", key, #places // 4))
	end
	PINS.again()
	paint(s)
	table.insert(shades, i or #shades + 1, s)
	if not all then
		log(string.format("%s: %d of %d areas on the map", key, #places // 4, #places // 4))
	end
	return s
end
-- The areas of an animal or an event as circles: all of them, or only the one at to.
function parts.circles(s: any, to: any)
	local places: { number } = if to ~= nil then { to.x, to.y, to.z, to.round } else parts.pack.list(s.areas)
	shade(s.id, s.name, places, s.cat, nil, nil, table.create(#places // 4, s))
end

-- The circles that came with a route. keep: the entry whose circles stay. True: some were taken away.
function parts.rings_off(keep: any): boolean
	local any = false
	for _, s in ipairs(table.clone(shades)) do
		local p = s.ahead ~= nil and s.ahead[1] or nil
		if p ~= nil and p.areas ~= nil and s.key == p.id and p ~= keep then
			unshade(s.key)
			any = true
		end
	end
	return any
end
-- For the card of a marker: whose circle is around this place, if there is one.
function parts.ring_at(s: any, x: number, y: number): string?
	local i = if s.areas ~= nil then shade_index(s.id) else nil
	local at = if i ~= nil then shades[i].at else nil
	for k = 0, if at ~= nil then buffer.len(at) - 1 else -1, 16 do
		if math.abs(buffer.readf32(at :: any, k) - x) < 5 and math.abs(buffer.readf32(at :: any, k + 4) - y) < 5 and PINS.round(buffer.readf32(at :: any, k + 12)) then
			return s.id
		end
	end
	return nil
end

-- Destination -----------------------------------------------------------------------------
-- The game's own destination marker: its pin on the map and its route on the radar.

local target_age = 0
local target_x, target_y = 0, 0 -- where its pin is
share.here = nil -- the spot we sent the player to, until the game counts it

-- A tour: the closest spots of a list, one after the other.
type Tour = { cat: any, stops: { Spot }, i: number, there: boolean }
share.tour = nil

local function at_target(): boolean
	local d = GameUI.map.destination.get()
	return d ~= nil and math.abs(d.x - target_x) < 5 and math.abs(d.y - target_y) < 5
end

local function going(s: Spot?): boolean
	return s ~= nil and share.target == s
end

local function clear_target()
	local s = share.target
	share.target = nil
	-- a destination the player has set since then is theirs: leave it
	if s ~= nil and at_target() then
		GameUI.map.destination.clear()
		log("destination cleared")
	end
end

-- How far it still is to the destination. An area: to its edge, or to its middle for a player who was in it already. Not to the closest area, which can be another one.
function parts.still(s: any): number
	if s.areas == nil then
		return distance(s)
	end
	local all, d, r = parts.pack.list(s.areas), math.sqrt((s.x - share.px) ^ 2 + (s.y - share.py) ^ 2), 0
	for i = 1, #all, 4 do
		if all[i] == s.x and all[i + 1] == s.y then
			r = all[i + 3]
		end
	end
	return if parts.inside then d else math.max(0, d - r)
end
local function drop_target()
	clear_target()
	parts.rings_off(nil)
end
-- The route can also change without the menu: another waypoint on the map, or none any more. Its circles go then. At the place they stay, until
-- there is a route to somewhere else. Three looks in a row: after the map closes, a waypoint can be away for a moment.
parts.routed = nil :: string? -- "on the way" or "there"
parts.ring_lost = 0
function parts.rings_look()
	if parts.routed == nil then
		return
	end
	local d = GameUI.map.destination.get()
	local lost = if d == nil then parts.routed ~= "there" and share.target == nil else not at_target()
	parts.ring_lost = if lost then parts.ring_lost + 1 else 0
	if parts.ring_lost >= 3 then
		parts.routed, parts.ring_lost = nil, 0
		if parts.rings_off(nil) then
			log("the route is another one: its circles are off the map")
		end
	end
end

local function set_target(s: Spot)
	local x, y = place(s)
	local ok, why = GameUI.map.destination.set_coords({ x = x, y = y, z = s.z })
	if not ok then
		log("no destination: " .. tostring(why))
		UI.notify(L("The game did not accept the waypoint."), { title = "Leonida Collectibles" })
		return
	end
	share.target, target_age, parts.inside = s, 0, false
	parts.rings_off(s)
	parts.routed, parts.ring_lost = "on the way", 0
	parts.inside = s.areas ~= nil and share.has_pos and parts.still(s) < ARRIVE
	share.here = if found[(s :: any)[1] or s.id] then nil else s -- one that is collected already is no spot to wait for: its route stays
	parts.way.set(s, x, y)
	target_x, target_y = x, y
	log(string.format("destination %s (%.1f, %.1f)", s.id, x, y))
end

-- The game has counted the spot the player was sent to: on to the next one.
local function go_on()
	local s = share.here
	if s == nil or not found[(s :: any)[1] or s.id] then
		return
	end
	share.here = nil
	local was = share.target
	if was ~= nil and was ~= s then
		return
	end
	drop_target()
	local n = if set.go_on and share.tour == nil then nearest(s.cat) else nil
	if n ~= nil and GameUI.map.destination.get() == nil then
		set_target(n)
		UI.notify(F("Next: %s, %s.", n.name, where(n)), { title = F("%s done", s.name) })
	end
end

-- A subcategory with nothing to show in this view. Was it just picked in the menu, the player is told. One that was on the map before, or comes
-- back with a save, stays chosen without a word: in another save there may be something left of it.
parts.blank = {} :: { [string]: number } -- these, with their view
function parts.nothing(cat: any, view: number)
	local i = shade_index("list-" .. cat.id)
	local was = parts.in_place or i ~= nil and shades[i].view == view
	unshade("list-" .. cat.id)
	parts.blank[cat.id] = if was then view else nil
	if not was then
		UI.notify(L("Nothing here yet."), { title = L(cat.name) })
	end
end

-- Animals and fish: the closest place of each, then the next closest of each, while there is room.
parts.area_pins, parts.area_moved = 200, 2500
function parts.shade_areas(cat: any, view: number)
	local key = "list-" .. cat.id
	local left: { Spot } = {}
	for _, want in ipairs({ false, true }) do
		for _, s in ipairs(cat.spots) do
			if s.areas ~= nil and (found[(s :: any)[1] or s.id] == true) == want and (if want then view ~= 1 else view ~= 2) then
				table.insert(left, s)
			end
		end
	end
	if #left == 0 then
		parts.nothing(cat, view)
		return
	end
	local spots: { Spot }, more, round = {}, true, 0
	while more and (#spots == 0 or #spots + #left <= parts.area_pins) do
		more, round = false, round + 1
		for _, s in ipairs(left) do
			if round * 4 <= #parts.pack.list(s.areas) then
				table.insert(spots, s)
				more = true
			end
		end
	end
	local on = shade(key, cat.name, parts.area_at(spots), cat, spots, true)
	if on ~= nil then
		on.view = view;
		(on :: any).from = if more then { share.px, share.py } else nil -- not every place fits: others are chosen when the player is far from here
	end
end
-- The closest place for each of these, the next closest for one that is there again.
function parts.area_at(spots: { any }): { number }
	local at, places, used = {}, {}, {}
	for _, s in ipairs(spots) do
		local a = places[s] or parts.pack.list(s.areas)
		local took = used[s] or {}
		places[s], used[s] = a, took
		local best, near = 1, math.huge
		for j = 1, #a, 4 do
			local dx, dy = a[j] - share.px, a[j + 1] - share.py
			local d = dx * dx + dy * dy
			if d < near and not took[j] then
				best, near = j, d
			end
		end
		took[best] = true
		for k = best, best + 2 do
			table.insert(at, a[k])
		end
		table.insert(at, 0)
	end
	return at
end
-- The player is far from where they were chosen. The markers stay until the add-on has the new places, so the open map shows all of it meanwhile.
function parts.areas_again(s: any)
	if s.from == nil then
		return
	end
	s.from = { share.px, share.py }
	local places = parts.area_at(s.spots)
	local at = buffer.create(#places * 4)
	for k = 1, #places do
		buffer.writef32(at, k * 4 - 4, places[k])
	end
	FIT.shift(s, at)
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
	local places, n = cat.at, 0 -- a list can have more than a thousand entries: as few steps for each as it takes
	local one = view == 3 and parts.split.can() -- the add-on shows all of them: in the order of the list, `shade` needs no second table of them
	for _, want in ipairs(if one then { true } else { false, true }) do
		for _, s in ipairs(if want and view == 1 or not want and view == 2 then {} else cat.spots) do
			local is = found[(s :: any)[1] or s.id] == true
			if (one or is == want) and not s.nowhere and (cat.id ~= "race" or not parts.same_place(spots, s)) then
				table.insert(spots, s)
				done += if is then 1 else 0
				if places ~= nil then
					local p = (s :: any)[1]
					at[n + 1], at[n + 2], at[n + 3] = buffer.readf32(places, p), buffer.readf32(places, p + 4), buffer.readf32(places, p + 8)
				else
					at[n + 1], at[n + 2], at[n + 3] = s.x, s.y, s.z
				end
				at[n + 4] = 0
				n += 4
			end
		end
	end
	if #spots == 0 then
		parts.nothing(cat, view)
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
		UI.notify(F(parts.words.of(cat.id, if PINS.has_icons(cat.id) then "%d of %d collected. The collected ones are grey." else "%d of %d collected. The collected ones are small and faded."), done, #spots), { title = L(cat.name) })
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
		if not found[(s :: any)[1] or s.id] and not s.nowhere then
			s.dist = distance(s)
			table.insert(left, s)
		end
	end
	parts.rows.sort(left)
	parts.one_icon(left)
	local at, spots = {}, {}
	for i = 1, math.min(set.shown, #left) do
		local s = left[i]
		table.insert(spots, s)
		local x, y = place(s)
		for _, v in ipairs({ x, y, s.z, set.size }) do
			table.insert(at, v)
		end
	end
	if #at > 0 then
		local on = shade("list-" .. cat.id, cat.name, at, cat, spots)
		if on ~= nil then
			on.view = 1
		end
	else
		parts.nothing(cat, view)
	end
end

-- Everything that still counts for 100%: the closest spots of all those lists together.
local ALL, ALL_MOST, ALL_MOVED = "all-100", 200, 1500
local all_x, all_y, all_fit = 0, 0, false -- where the player was; every one is on the map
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
			for _, id in ipairs(l.sum or not l.inside and l.with or {}) do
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
		local places: any = cat.at
		for _, s in ipairs(cat.spots) do
			local row: any = s
			if not found[row[1] or s.id] and not s.nowhere then
				local dx, dy = (if places then buffer.readf32(places, row[1]) else s.x) - share.px, (if places then buffer.readf32(places, row[1] + 4) else s.y) - share.py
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
	parts.rows.sort(left)
	parts.one_icon(left)
	local at, spots = {}, {}
	for i = 1, math.min(ALL_MOST, #left) do
		spots[i] = left[i]
		for _, v in ipairs({ left[i].x, left[i].y, left[i].z, 0 }) do
			table.insert(at, v)
		end
	end
	all_x, all_y, all_fit = share.px, share.py, #all <= ALL_MOST
	if #spots > 0 then
		shade(ALL, "Everything for 100%", at, spots[1].cat, spots, true)
	else
		unshade(ALL)
		UI.notify(L("All collected."), { title = L("Everything for 100%") })
	end
end

local function clear_map()
	for _, s in ipairs(table.clone(shades)) do
		if s.key ~= "tour" then
			unshade(s.key)
		end
	end
end

-- Whole lists are drawn one a tick: VISE only frees memory between ticks, and stops a script that takes too much in one.
parts.jobs = {} :: { () -> () }
parts.far_areas = {} :: { any }
function parts.work()
	if #parts.jobs == 0 and #parts.far_areas > 0 then -- a tick for each: choosing its places takes long
		local s = table.remove(parts.far_areas, 1)
		if table.find(shades, s) ~= nil then
			parts.areas_again(s)
		end
		return
	end
	if #parts.jobs > 0 and (PINS.api.direct() or not PINS.full()) then
		table.remove(parts.jobs, 1)()
	end
end

-- The lists on the map are kept for the next time the game starts.
local bring_back = 4 -- looks, 5 seconds apart, until those of last time are put back: the game's own counts come in first
parts.last_time = {} :: { string } -- the ones still to be put back, the oldest first
do
	local saved = vise.storage.get("on_map")
	for line in string.gmatch(if type(saved) == "string" then saved
		elseif parts.new_player then "card:1\nart:1\nbook:1\nwaink:1\nflamingo:1\nstyle:1\nwatch:1\ntag:1\nbookswap:1\nplaylist:1\nmural:1"
		else "flamingo:1\nstyle:1\ncard:1", "[^\n]+") do
		table.insert(parts.last_time, line)
	end
end
if set.stores ~= 1 then
	set.stores = 1
	table.insert(parts.last_time, "clothes:1")
	table.insert(parts.last_time, "shoes:1")
	parts.keep_settings()
end
if parts.new_player then
	parts.keep("on_map", table.concat(parts.last_time, "\n")) -- so that it is the same the next time
	parts.keep("first", 1)
	-- A file that VISE can't read looks like none at all, but takes nothing either: VISE leaves it as it is then, for as long as the game runs.
	parts.unread = not PS5 and vise.storage.get("first") == nil
	if parts.unread then
		parts.new_player, parts.told_full = false, true
		log("the stored file can't be read: nothing of it shows, nothing is saved, and it stays as it is")
	else
		log("a new player: the lists of Collectibles go on the map")
	end
end
-- What is chosen for the map, in lines as "book:1", without what is still to come back.
function parts.chosen(out: { string }): { string }
	table.move(parts.extras.aside, 1, #parts.extras.aside, #out + 1, out)
	for id, view in pairs(parts.blank) do
		if shade_index("list-" .. id) == nil then
			table.insert(out, id .. ":" .. view)
		end
	end
	for _, s in ipairs(shades) do
		if s.key == ALL then
			table.insert(out, ALL)
		elseif string.sub(s.key, 1, 5) == "list-" then
			table.insert(out, s.cat.id .. ":" .. (s.view or 1))
		end
	end
	return out
end
local function remember(off: string?) -- off: the list that was just switched
	parts.full_at = nil
	if off ~= nil then
		parts.blank[off] = nil
	end
	local out: { string } = {}
	for _, line in ipairs(parts.last_time) do
		if line ~= ALL and (string.match(line, "^(%a+):") or line) ~= off then -- a list takes ALL off the map, also before it is back
			table.insert(out, line)
		end
	end
	parts.last_time = table.clone(out)
	parts.keep("on_map", table.concat(parts.chosen(out), "\n"))
	if not PS5 then
		parts.safe("subcategories of this save", parts.mapsets.changed, parts.saves.cur, parts.saves.active)
	end
end

-- What was on the map before all of it, or all of a category, was taken off: kept to be put back.
parts.before = {} :: { string }
for line in string.gmatch(tostring(vise.storage.get("map_before") or ""), "[^\n]+") do
	table.insert(parts.before, line)
end
function parts.keep_selection()
	local out = parts.chosen(table.clone(parts.last_time))
	for id in pairs(parts.due) do
		table.insert(out, id .. ":1")
	end
	if #out > 0 then
		parts.before = out
		parts.keep("map_before", table.concat(out, "\n"))
	end
end
function parts.restore_map(): boolean -- false: nothing of it is missing
	local n = 0
	for _, line in ipairs(parts.before) do
		local id = string.match(line, "^(%a+):")
		local there = shade_index(if id ~= nil and line ~= ALL then "list-" .. id else line) ~= nil or id ~= nil and parts.due[id] == true
		for _, other in ipairs(parts.last_time) do
			there = there or other == line or id ~= nil and string.match(other, "^(%a+):") == id
		end
		if not there then
			table.insert(parts.last_time, line)
			n += 1
		end
	end
	parts.before = {}
	parts.keep("map_before", "")
	if n > 0 then
		remember()
		parts.bring(n)
	end
	return n > 0
end

local function bring_lists_back()
	if bring_back < 1 or not share.has_pos then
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

PINS.chosen = function(): { string }
	return parts.chosen(table.clone(parts.last_time))
end

-- Another save is loaded: its own subcategories, and no others. They come once the mod knows what is collected in it.
function parts.map_of_save(lines: { string })
	table.clear(parts.due)
	table.clear(parts.extras.aside)
	table.clear(parts.blank)
	table.clear(parts.last_time)
	if #parts.before > 0 then -- it was the selection of another save
		parts.before = {}
		parts.keep("map_before", "")
	end
	local want: { [string]: boolean } = {}
	for _, line in ipairs(lines) do
		want[line] = true
	end
	for _, s in ipairs(table.clone(shades)) do
		local line = if s.key == ALL then ALL elseif string.sub(s.key, 1, 5) == "list-" then s.cat.id .. ":" .. (s.view or 1) else nil
		if line ~= nil then
			if want[line] then
				want[line] = nil
			else
				unshade(s.key)
			end
		end
	end
	for _, line in ipairs(lines) do
		if want[line] then
			table.insert(parts.last_time, line)
		end
	end
	parts.keep("on_map", table.concat(lines, "\n"))
	bring_back = math.max(bring_back, 2)
end
if not PS5 then
	parts.mapsets.use({ log = log, get = parts.lines_of, keep_lines = parts.keep_lines, apply = parts.map_of_save, now = function(): { string }
		return parts.chosen(table.clone(parts.last_time))
	end })
end

-- Draws again what the settings change: all of them, or those with icons of these lists. The newest first: they may take more room now,
-- and it is the oldest that have to go.
local function shade_again(only: { [string]: boolean }?)
	for at = #shades, 1, -1 do
		local key, cat = shades[at].key, shades[at].cat
		local mine = only == nil or only[cat.id] == true
		for _, p in ipairs(if mine then {} else shades[at].spots or {}) do
			if (only :: any)[p.cat.id] then
				mine = true
				break
			end
		end
		if key == ALL or (string.sub(key, 1, 5) == "list-" and mine) then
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

parts.shade_again = shade_again

-- Loading a save takes our areas away: put them back. Found spots lose theirs.
local function keep_shades()
	for _, s in ipairs(table.clone(shades)) do
		local redo = false
		local whole = s.all ~= nil
		if whole then
			redo = FIT.keep(s)
		end
		for _, p in ipairs(if whole then {} else s.spots or {}) do
			redo = redo or found[(p :: any)[1] or p.id] == true
		end
		if redo then
			shade_list(s.cat, s.view or 1)
		elseif s.key == ALL and not all_fit and math.abs(share.px - all_x) + math.abs(share.py - all_y) > ALL_MOVED then
			shade_everything()
		elseif (s :: any).from ~= nil and math.abs(share.px - (s :: any).from[1]) + math.abs(share.py - (s :: any).from[2]) > parts.area_moved then
			if table.find(parts.far_areas, s) == nil then
				table.insert(parts.far_areas, s)
			end
		elseif s.ids[1] ~= nil then
			local ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", s.ids[1])
			if ok and x == 0 and y == 0 then
				local p = s.ahead ~= nil and s.ahead[1] or nil
				if p ~= nil and p.areas ~= nil and share.target ~= p then -- circles of a route that is over
					unshade(s.key)
				else
					wipe(s)
					paint(s)
				end
			end
		elseif not whole and (parts.full_at == nil or vise.perf.now_ms() - parts.full_at > 60000) then -- no room: not again and again
			paint(s)
			parts.full_at = if #s.ids == 0 then vise.perf.now_ms() else nil
		end
	end
end

-- Tours -----------------------------------------------------------------------------------

local LEFT_BEHIND = 60 -- metres from a stop, after reaching it: on to the next one

local function end_tour()
	share.tour = nil
	unshade("tour")
end

local function tour_length(a: { Spot }): number
	local n, x, y = 0, share.px, share.py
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
		if not found[(s :: any)[1] or s.id] and not s.nowhere then
			s.dist = distance(s)
			table.insert(left, s)
		end
	end
	parts.rows.sort(left)
	for i = #left, set.tour + 1, -1 do
		left[i] = nil
	end
	local stops: { Spot } = {}
	local x, y = share.px, share.py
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
	local t = share.tour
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
		for _, v in ipairs({ x, y, p.z, set.size }) do
			table.insert(at, v)
		end
	end
	shade("tour", t.cat.name, at, t.cat, nil, nil, ahead)
	set_target(s)
	if share.target ~= s then
		end_tour()
		return
	end
	UI.notify(F("Stop %d of %d: %s", t.i, #t.stops, s.name), { title = L(t.cat.name) })
end

local function start_tour(cat: any)
	local stops = plan_tour(cat)
	if #stops == 0 then
		UI.notify(L("Nothing here has a location to go to."), { title = L(cat.name) })
		return
	end
	share.tour = { cat = cat, stops = stops, i = 1, there = false }
	log(string.format("tour of %s: %d stops, %.1f km", cat.id, #stops, tour_length(stops) / 1000))
	go_to_stop()
end

local function follow_tour()
	local t = share.tour
	if t == nil then
		return
	end
	local s = t.stops[t.i]
	if found[(s :: any)[1] or s.id] then
		if share.target == s then
			clear_target()
		end
		go_to_stop()
	elseif t.there then
		if share.has_pos and distance(s) > LEFT_BEHIND then
			t.i += 1
			go_to_stop()
		end
	elseif share.target ~= s then
		log("tour left") -- the player chose something else
		end_tour()
	end
end

-- Everything on the map anew, with the destination.
local function all_again()
	shade_again(nil)
	local t = share.tour
	if t ~= nil then
		go_to_stop()
		return
	end
	local now = share.target
	if now ~= nil then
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
	if not share.has_pos then
		return
	end
	local passed = parts.passed
	local sent: Spot? = parts.sent
	if sent ~= nil and (share.target == sent or (share.target == nil and distance(sent) < LEFT_BEHIND)) then -- on the way, or there already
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
			local places: any = cat.at
			for _, s in ipairs(cat.spots) do
				local row: any = s
				local dx, dy = (if places then buffer.readf32(places, row[1]) else s.x) - share.px, (if places then buffer.readf32(places, row[1] + 4) else s.y) - share.py
				local d = dx * dx + dy * dy
				if d < best_d and not found[(s :: any)[1] or s.id] and not s.nowhere and not passed[s.id] then
					best, best_d = s, d
				end
			end
		end
		if best == nil or best ~= share.target then
			break
		end
		passed[best.id] = true -- a tour or the menu leads there already: the next one
	end
	if best == nil then
		local again = next(passed) ~= nil
		table.clear(passed)
		parts.sent = nil
		UI.notify(L(if again then "That was the last one. Press again to start over." else "All collected."),
			{ title = if listed and #from == 1 then L(from[1].name) else "Leonida Collectibles" })
		return
	end
	if share.tour ~= nil then
		end_tour()
	end
	set_target(best)
	if share.target == best then
		parts.sent = best
		told[best.id] = true -- no "nearby" message for it as well
		UI.notify(best.name .. ", " .. where(best), { title = L(best.cat.name) })
		log("closest: " .. best.id)
	end
end

-- Minimap ---------------------------------------------------------------------------------
-- The closest collectibles still to find, as small pins that follow the player, and a message about each.

local NEAR_CATS = { "billboard", "waink", "card", "doubloon", "ocio", "watch", "playlist", "style", "book", "flamingo", "underwater", "tag", "mural", "art", "kirk", "wyman", "bottle" }
local MINI_MOST = 20 -- pins at once
local SAY_PAUSE = 15 -- seconds between two messages
local say_age = 0
local mini: { [string]: { id: number, x: number, y: number, z: number, style: number? } } = {} -- by spot
share.minis = mini
local mini_best: { Spot } = {} -- what is on the minimap, the closest first
local mini_wait, mini_n = 0, -1

local function near_say(menu_open: boolean)
	say_age += 1 -- called twice a second
	if not set.say or menu_open or not share.has_pos or say_age < SAY_PAUSE * 2 then
		return
	end
	for _, s in ipairs(mini_best) do
		if not told[s.id] and not found[(s :: any)[1] or s.id] and s ~= share.target then
			told[s.id] = true
			say_age = 0
			UI.notify(s.name .. ", " .. where(s) .. (if parts.above(s) ~= nil then ", " .. parts.above(s) else ""), { title = L(s.cat.name) })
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
	parts.listed = true -- enough for this tick
	parts.ask_units()
	mini_clear()
	parts.pages_due, parts.redraw, parts.redraw_hint = true, 0.3, true
	log("settings: all back to default")
	UI.notify(L("All settings are back to default."), { title = L("Reset Settings") })
end

-- Only the keybinds, or only the colors of the icons. The other settings stay.
function parts.reset_some(keys: boolean)
	for _, s in ipairs(SETTINGS) do
		if keys and parts.binds.own(s.id) then
			set[s.id] = s.start
		elseif not keys and s.list ~= nil then
			set[s.id] = s.start
			PINS.colour(s.list, parts.colours.of(s.start))
		end
	end
	if keys then
		parts.binds.refresh()
		parts.use_keys()
	else
		mini_clear()
		parts.redraw, parts.redraw_lists = 0.3, "all"
	end
	parts.keep_settings()
	parts.pages_due = true
	log("settings: " .. (if keys then "keybinds" else "icon colors") .. " back to default")
	UI.notify(L(if keys then "All keybinds are back to default." else "All icon colors are back to default."), { title = L(if keys then "Reset Keybinds" else "Reset Icon Colors") })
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
	if #parts.last_time > 0 then
		return
	end
	mini_wait = 0
	local most = MINI_MOST
	if set.reach == 0 or not share.has_pos then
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
		local one = if from[1] ~= nil and from[1].cat.spots == from then (from[1].cat :: any).at else nil
		for _, s in ipairs(from) do
			local at, row = one or (s.cat :: any).at, (s :: any)[1] -- not through the entry: with 4,000 of them that takes too long
			local dx, dy = buffer.readf32(at, row) - share.px, buffer.readf32(at, row + 4) - share.py
			local d = dx * dx + dy * dy
			if d > reach then
				continue
			end
			local n = #best
			if (n < most or d < far[n]) and not found[(s :: any)[1] or s.id] and not s.nowhere and not parts.same_place(best, s) then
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
		if was ~= nil and (was.x ~= x or was.y ~= y or PINS.gone(was.id)) then -- a save was loaded
			PINS.remove(was.id)
			mini[s.id], was = nil, nil
		end
		if was == nil and not PINS.ready(PINS.list(s), false) then
			mini_wait = 4 -- its icon is made the next time, half a second from now
		elseif was == nil then
			local id = pin(s.cat, s.name, false, x, y, s.z, 1, s)
			if id ~= nil then
				PINS.far(id)
				mini[s.id] = { id = id, x = x, y = y, z = s.z, style = PINS.style(PINS.list(s), false) }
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
-- On every tick: once a language is read, all that was kept in the last one is old.
function parts.new_language(dt: number)
	if parts.lang_test == nil then -- a translator's file to try: leonidacollectibles_lang_test.luau
		local there = SPEAK.test()
		if there ~= nil then
			parts.lang_test = there
			for _, s in ipairs(SETTINGS) do
				if s.id == "lang" and there then
					table.insert(s.choices, { "test", "Test file" })
				end
			end
		end
	end
	if SPEAK.tick(dt) then
		parts.new_words = true
		for id, cat in pairs(by_id) do
			PINS.names[id] = SPEAK.map(cat.name)
		end
		parts.clothes.words()
		parts.names_anew()
	elseif SPEAK.names(dt) then -- the game told its own names
		parts.clothes.words()
		parts.names_anew()
	elseif parts.name_lists ~= nil then
		parts.names_next()
	end
end
-- The names of the entries, those that have a translation. What they are in English is kept: folds, the map and another language need it.
parts.english = parts.rows.english
parts.folds.english = parts.english
function parts.names_anew()
	parts.name_at, parts.name_lists = 1, {}
	for _, cat in ipairs(cats) do
		table.insert(parts.name_lists, cat.every or cat.spots) -- also the hidden ones: they can show later
	end
	table.insert(parts.name_lists, parts.missed.spots)
end
function parts.names_next()
	local at, list, of, ids = parts.name_at, {}, {}, {}
	while #list < 120 do -- in one tick
		local spots = parts.name_lists[1]
		if spots == nil then
			break
		end
		local s = spots[at]
		if s == nil then
			table.remove(parts.name_lists, 1)
			at = 1
		else
			at += 1
			local own = if s.what ~= nil then s.real else parts.rows.own_name(s)
			if own ~= nil and (parts.linked.names[s.id] == nil or string.sub(s.id, 1, 6) == "watch-") then -- the game knows the watches, not the playlists
				table.insert(list, parts.english[s] or own)
				table.insert(of, s)
				table.insert(ids, s.id)
			end
		end
	end
	parts.name_at = at
	if #list == 0 then
		parts.name_lists, parts.new_words = nil, true
		parts.missions.words(SPEAK.many, SPEAK.told)
		return
	end
	local said = SPEAK.many(list, ids)
	for i, s in ipairs(of) do
		if s.what ~= nil then
			parts.missed.said[s] = if said ~= nil and said[i] ~= list[i] then said[i] else nil
		elseif said ~= nil and said[i] ~= list[i] then
			parts.english[s], s.name = list[i], said[i]
		elseif said ~= nil and parts.english[s] ~= nil then
			parts.english[s], s.name = nil, list[i]
		end
	end
end
share.UI, share.LOOK, share.PAGES, share.parts, share.Draw, share.Input, share.VERSION, share.fold = UI, LOOK, PAGES, parts, Draw, Input, VERSION, fold
share.capitals, share.L, share.F, share.log, share.PADS, share.SETTINGS, share.PS5, share.set = capitals, L, F, log, PADS, SETTINGS, PS5, set
share.change, share.cats, share.by_id, share.found, share.ticked, share.save_ticks, share.CLOSEST, share.near_cat = change, cats, by_id, found, ticked, save_ticks, CLOSEST, near_cat
share.recount, share.set_found, share.read_player, share.revealed, share.distance, share.where, share.nearest = recount, set_found, read_player, revealed, distance, where, nearest
share.synced, share.shades, share.shade_index, share.read_line, share.next_page, share.sort_next, share.read_pages, share.unshade = synced, shades, shade_index, read_line, next_page, sort_next, read_pages, unshade
share.shade, share.going, share.clear_target, share.drop_target, share.set_target, share.shade_list, share.ALL = shade, going, clear_target, drop_target, set_target, shade_list, ALL
share.shade_everything, share.clear_map, share.remember, share.end_tour, share.start_tour, share.mini_clear = shade_everything, clear_map, remember, end_tour, start_tour, mini_clear
vise.wait(0)
do -- The menu: it only runs once, and then its code goes
	local box: any = require("leonidacollectibles_menu")
	local run = box[1]
	box[1] = nil
	run(share)
end
local C, screen, build_list, take_imports, hold_weapons, pad_shortcut = share.C, share.screen, share.build_list, share.take_imports, share.hold_weapons, share.pad_shortcut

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
-- While the menu is closed: a message, and the progress box. In VISE's layer, with ui_kit_draw only where there is none.
function parts.over(Draw: any)
	if UI.busy() then
		return
	end
	local top = if set.box == "top_right" then 152 else 102
	local below, short = nil, nil
	if not PS5 then
		below, short = parts.first.draw(Draw, C, SPEAK.id .. SPEAK.rev, top)
		if below == nil then
			below = parts.alert.draw(Draw, C, SPEAK.id .. SPEAK.rev, top)
		end
	end
	if short then
		return -- the game takes only so many letters in a frame: the others wait
	end
	if not PS5 then
		parts.notice.draw(Draw, C, if below ~= nil then below + 10 else top, set.note_at, set.box)
	end
	if set.box ~= "off" and share.has_pos and share.overall ~= nil then
		parts.box.draw(set.box, share.overall, parts.speak.short, Draw, C)
	end
end
UI.hud(function()
	if PS5 or not parts.wide.over(parts.over) then
		parts.over(UI.draw)
	end
end)

-- Loading: first the save and the game's counts, quickly, then the lists of last time go on the map, then a message.
parts.load = { since = 0, redraw = false }
function parts.say_loaded(l: any, late: boolean)
	local icons, lost = 0, 0
	for _, s in ipairs(shades) do
		local first, n = FIT.first(s)
		icons += n
		local ok, x, y = true, 0, 0
		if first ~= nil then
			ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", first)
		end
		if buffer.len(s.at) > 0 and (first == nil and s.all == nil or not ok or first ~= nil and x == 0 and y == 0) then
			lost += 1
		end
	end
	icons = math.max(icons, PINS.count())
	local text
	if #shades > 0 and parts.map_trouble() ~= nil then
		text = parts.map_trouble() :: string
	elseif lost > 0 or late then
		text = if icons > 0 then ("Some subcategories did not load and are missing on the map. Load your save again or restart the game.")
			else "The markers did not load. Load your save again or restart the game."
	elseif PINS.trouble ~= nil then
		text = "The subcategories are on the map, but without their own icons. A restart of the game may help."
	elseif #shades == 0 then
		text = L("Ready. No subcategory is switched on for the map.")
	else
		text = if l.waited or PS5 or set.icons == false then L("Ready.") else ""
		if set.icons == false then
			text ..= " " .. (if parts.icons_button() ~= "off" then F("They are hidden now: press %s on the map.", parts.icons_button()) else L("They are hidden now, see the settings."))
		end
	end
	if set.story ~= true and text ~= "" then
		text ..= " " .. F("Missions are hidden and not tracked, to avoid spoilers. To track them, open the menu (%s) and turn on Story & Tasks in Settings.", parts.open_button())
	end
	-- An older VISE. It can't be asked for its version (vise.version() says 0.2.0 in all of them), so this looks for what the mod uses
	local lacks = parts.lacks(vise)
	if #lacks > 0 then
		text ..= (if text ~= "" then " " else "") .. L("Your VISE lacks something this mod needs. Please update VISE to 1.0.1 or newer: until then, parts of the mod may be missing or not work.")
	end
	log("needs: " .. (if #lacks > 0 then "missing " .. table.concat(lacks, ", ") else "all there"))
	if text ~= "" then
		UI.notify(text, { title = "Leonida Collectibles" })
	end
	if parts.moved ~= nil then
		UI.notify(F("VODKA uses %s itself, so your shortcut on it is back to its first key. The menu opens with %s. You can pick other keys in the settings.", table.concat(parts.moved, ", "), parts.open_button()), { title = L("Keybinds") })
		parts.moved = nil
		parts.keep_settings()
	end
	if #parts.binds.listen.trouble > 0 then
		UI.notify(F("Not used from your keybind file, leonidacollectibles_keys.luau: %s. The keybinds in the menu's settings still work.", table.concat(parts.binds.listen.trouble, ", ")), { title = L("Keybinds") })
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
-- How far the loading is: at the start the lists are read and handed over first, after that only markers are made.
function parts.load_far(): number
	local l = parts.load
	if l.done then
		return FIT.far()
	end
	local far = 0
	if l.drawn then
		l.jobs = math.max(l.jobs or 1, #parts.jobs)
		far = 15 + 10 * (1 - #parts.jobs / l.jobs) + 75 * (if #parts.jobs > 0 then 0 else FIT.far()) / 100
	elseif parts.saves.active or l.since > 8 then
		local left = 0
		for _, cat in ipairs(synced) do
			left += if cat.waiting == true then 1 else 0
		end
		far = 15 * (1 - left / math.max(1, #synced))
	end
	l.far = math.max(l.far or 0, far)
	return math.floor(l.far)
end
function parts.loading_text(): string
	local _, far = FIT.note()
	if not parts.load.done then
		far = parts.load_far()
	end
	if far == nil then -- lists are still being switched: it counts from the last one on
		return L("Loading, please wait")
	end
	return L("Loading, please wait") .. " · " .. far .. "%"
end
function parts.loading(dt: number)
	local l = parts.load
	if l.done then
		parts.check_counts()
		return
	elseif not share.has_pos then
		return
	end
	l.since += math.min(dt, 0.25)
	local known = parts.saves.active or l.since > 8 -- which save it is
	local left = false
	for _, cat in ipairs(synced) do
		left = left or cat.waiting == true
	end
	if known and left then
		sync_next(nil)
	elseif known and not l.drawn then
		l.drawn = true
		parts.look_veil(parts.unlocked)
		if bring_back > 0 then
			bring_back = 1
			bring_lists_back()
		end
		if l.redraw then
			all_again()
		end
	elseif l.drawn then
		local busy = #parts.jobs > 0 or bring_back > 0 or parts.redraw ~= nil
		busy = busy or #shades > 0 and parts.map_state() == "wait"
		if not busy and not FIT.loading() then
			l.done = true
			parts.notice.wait(nil)
			parts.say_loaded(l, false)
			return
		end
	end
	if not PS5 and not parts.box.is_hidden() then -- the player plays already
		l.seen = (l.seen or 0) + math.min(dt, 0.25)
		if l.seen > 0.5 then
			l.waited = true
			parts.notice.wait(parts.loading_text())
		end
	end
	if l.since > 90 then
		l.done = true
		parts.notice.wait(nil)
		parts.say_loaded(l, true)
	end
end
-- Once a game, in the log: what was read, beside the game's own numbers. A few lines a tick, as VISE takes no more.
parts.checked = 0
function parts.check_counts()
	if parts.checked >= #cats or share.overall == nil then
		return
	end
	for _ = 1, 4 do
		parts.checked += 1
		local cat = cats[parts.checked]
		if cat == nil then
			return
		end
		local own, all, hand, of = "-", 0, 0, 0
		for _, page in ipairs(PAGES) do
			for _, line in ipairs(page.lines) do
				if page ~= next_page and line.cat == cat.id and (line.stat ~= nil or line.pct ~= nil) and line.n ~= nil then
					own = string.format("%s %d of %d", line.name, line.n, line.of or 0)
				end
			end
		end
		for _, s in ipairs(cat.spots) do
			if parts.linked.loose[s.id] == nil then -- nothing to win there
				of += 1
				all += if found[(s :: any)[1] or s.id] then 1 else 0
				hand += if ticked[(s :: any)[1] or s.id] then 1 else 0
			end
		end
		if parts.added.spots[cat.id] ~= nil then -- which of the new entries the game knows
			local names = {}
			for _, s in ipairs(parts.added.spots[cat.id]) do
				if found[s[1]] then
					table.insert(names, s.id)
				end
			end
			log(string.format("check: %s: %d of the %d new ones: %s", cat.id, #names, #parts.added.spots[cat.id], string.sub(table.concat(names, " "), 1, 180)))
		elseif cat.id == "gang" then -- places of gangs that are not among the 39
			local names = parts.other_gangs()
			log("check: gang: cleared and not among the 39: " .. table.concat(names, " "))
		end
		log(string.format("check: %s: %d of %d, by hand %d%s. The game: %s%s", cat.id, all, of, hand,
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
	elseif ticked[(s :: any)[1] or s.id] or own.what ~= nil and parts.missed.unsure(own) or found[s.id] and own.cat.met and parts.family.knows(s.id) then
		return "hand"
	end
	return if found[(s :: any)[1] or s.id] or parts.locked(s) then "auto" else nil
end
-- Lists whose ticks were compared with the game's own count, or name by name, in a running game: what they say is certain.
parts.SURE = {}
for id in string.gmatch("sit bookswap card flamingo hoop meteorite smash bank payday gang style waink underwater jump race challenge gym garage watch animal fish weapon variant standout dive", "%a+") do
	parts.SURE[id] = true
end
-- Lists that are marked automatically and can't be marked by hand either. Nobody compared all of them, so a mark from before stays: they are not
-- in SURE. OPEN: entries of theirs that can be marked by hand all the same.
parts.SHUT, parts.OPEN = {}, {}
for id in string.gmatch("doubloon ocio vehicle stickup trial range drone videogame art tag deck kitty playlist billboard", "%a+") do
	parts.SHUT[id] = true
end
for id in string.gmatch("r--6190-4528 r-1942-1311", "%S+") do
	parts.OPEN[id] = true
end
-- Read from records that were only seen in save files, not yet in a running game.
parts.UNTESTED = { region = true, equipment = true, unique = true, cheat = true }
-- Only some of these are marked, and only from the time the mod is there.
parts.PARTLY = {
	scoop = "A container is marked when you open it. If you opened some before you installed the mod, a few may not be marked. Mark those yourself.",
	safe = "A safe should be marked when you take the money from it, and when the game shows that you emptied the safe of a gang operation, bank or store. Some may not be marked, above all those you opened before you installed the mod. Mark those yourself.",
	fishing = "A fishing spot is marked when you catch a fish there. If you caught fish at a spot before you installed the mod, mark it yourself.",
	kirk = "The mod can't read which effigies you have found, so mark them yourself. All 9 are marked once the search is finished.",
}
parts.PARTLY.safeb = parts.PARTLY.safe
function parts.certain(s: any): boolean
	if s.what ~= nil then
		return parts.missed.certain(s)
	elseif s.shop or s.garment or s.mission or s.cat == nil then
		return false
	end
	if s.key ~= nil and s.key == s.cat.pair and parts.pair_n == 1 then
		return false -- the game has one of the two, but not which
	end
	return parts.SURE[s.cat.id] == true and parts.read_well(s)
end
function parts.read_well(s: any): boolean
	return not s.cat.waiting and not parts.unsure[s.id] and parts.is_read(s.cat.id) and parts.recorded(s)
end
function parts.locked(s: any): boolean -- a tick made by hand can always be taken away
	local shut = s.cat ~= nil and parts.SHUT[s.cat.id] == true and not parts.OPEN[s.id] and parts.read_well(s)
	if set.manual == true or not (shut or parts.certain(s)) then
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
		return { "i", "Partly automatic", "Most of these are marked automatically. An entry says so when that is not certain. Mark the others yourself." }
	elseif parts.PARTLY[id] ~= nil then
		return { "i", "Partly automatic", parts.PARTLY[id] }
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
	local note = if n > 0 and id == "equipment" then { "i", "Automatically marks as collected", "Tools should be marked automatically. If a tool isn't marked, mark it yourself and please send a report (*Settings, Report a Problem*)." }
		elseif n > 0 and id == "hunting" then { "i", "Automatically marks as visited", "Hunting areas should be marked automatically once you have discovered them. If one isn't marked, mark it yourself and please send a report (*Settings, Report a Problem*)." }
		elseif n > 0 and parts.UNTESTED[id] then { "i", "Automatically marks as collected", "Entries in this subcategory are marked automatically, and automated tests of the tracking were successful. If an entry isn't marked, mark it yourself and please send a report (*Settings, Report a Problem*)." }
		elseif n == 0 then { "i", "Mark as collected", "The mod can't read the entries of this subcategory from the game, so mark collected entries yourself." }
		elseif n < all then { "i", "Partly automatic", F("%d of %d entries are marked automatically. The mod can't read the others from the game, so mark those yourself.", n, all) }
		else { "i", parts.words.of(id, "Automatically marks as collected"), "The game says for each entry whether you have it, also from before the mod. Something is missing or wrong? That is a bug: please send a report (*Settings, Report a Problem*)." }
	tracked[id] = { at = now, manual = set.manual, note = note }
	return note
end
-- Whether the game has a record of this very one, so that it ticks itself. It can be ticked by hand all the same.
function parts.recorded(s: Spot): boolean
	local own: any = s
	if own.cat.id == "book" or own.cat.id == "cheat" then
		return true
	elseif own.key ~= nil and own.cat.proof == false or parts.linked.loose[s.id] ~= nil then
		return false
	elseif own.cat.proved then
		return parts.proof.ticks(s)
	elseif own.cat.met and not parts.family.stopped() and parts.family.knows(s.id) then
		return true
	end
	return own.shop == true or own.key ~= nil or own.stat ~= nil or own.burnt ~= nil or own.names ~= nil or own.marks ~= nil and (own.marks[1][1] ~= "robbed" or own.cat.sure == true) or (own.item ~= nil or own.place ~= nil or own.codes ~= nil) and own.cat.sure == true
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
	FIT.gone(spot)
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
	if more then
		parts.clear_row, parts.clear_at = 1, 1
	end
	local row, at, left = parts.clear_row or 1, parts.clear_at or 1, 400 -- places in a tick: with every list on, all of them are too many
	while shades[row] ~= nil and left > 0 do
		local s = shades[row]
		local spots: { Spot } = if s.view == 1 and s.all == nil then s.spots or {} else {} -- FIT looks through its own
		for i = at, math.min(#spots, at + left - 1) do
			local spot = spots[i]
			if found[(spot :: any)[1] or spot.id] and not seen[spot.id] then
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
	for _ = 1, math.min(3, #gone) do
		local best, far = 1, math.huge
		for i, spot in ipairs(gone) do
			local d = distance(spot)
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
	if not share.has_pos then
		return nil, nil
	end
	return share.px, share.py
end, done = function()
	parts.count_due, parts.count_step = true, nil -- counting goes over every entry there is: on the next tick, not on top of the look itself
end })
parts.near_check = 0.25 -- between two of the other looks

function parts.after_marks()
	for _, s in ipairs(parts.marked) do
		if found[(s :: any)[1] or s.id] then
			parts.take_off(s)
		end
	end
	if #parts.marked > 0 then
		keep_shades() -- the views with grey icons
		for _, s in ipairs(parts.marked) do
			if not found[(s :: any)[1] or s.id] then
				shade_again({ [s.cat.id] = true }) -- to be found again: back on the map
			end
		end
	end
	for _, s in ipairs(parts.marked) do
		if going(s) then
			drop_target()
		end
		if share.here == s then
			share.here = nil
		end
	end
	if #parts.marked > 0 then
		table.clear(parts.marked)
		if share.open_cat ~= nil then
			build_list()
		end
	end
end
function parts.go_there(s: any): string?
	local land = parts.teleport.land[s.id] or { s.x, s.y, if s.z == 0 then parts.added.heights[s.id] or 0 else s.z }
	return parts.teleport.go(land[1], land[2], land[3], function(there: boolean, how: any) -- 0: its height is not known
		if there and how then
			log("teleport: back where it started, from " .. s.id)
		elseif not there and how then
			log(string.format("teleport: no ground at %s, fell %.1f m, going back", s.id, how))
			UI.notify(L("There is no ground at this location, so you go back to where you were."), { title = L("Teleport") })
			return
		else
			log((if there then "teleported to " else "no teleport, the place did not load: ") .. s.id)
		end
		if not there then
			UI.notify(L("The location did not load, so you stay where you are."), { title = L("Teleport") })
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
parts.notice.fold = fold
log("missables: the warning comes " .. tostring(set.warn) .. " missions before")
parts.first.use({ L = function(text: string): string
	return fold(L(text))
end, key = function(): (string, boolean)
	return parts.open_button(), Input.device() == "pad"
end, hidden = parts.box.is_hidden, none = function(): boolean
	return parts.no_layer == true
end, log = log, storage = vise.storage, card = if PS5 then function(text: string, title: string)
	UI.notify(text, { title = title })
end else nil })
parts.alert.use({ missed = parts.missed, set = set, L = function(text: string): string
	return fold(L(text))
end, F = function(...): string
	return fold(F(...))
end, fold = fold, log = log, now = vise.perf.now_ms, key = function(): (string, boolean)
	return parts.open_button(), Input.device() == "pad"
end, hidden = parts.box.is_hidden, open = function(): boolean
	return screen.is_open == true
end, toggle = function()
	UI.toggle_open(screen)
end, say = function(text: string)
	parts.wide.say(L(text))
end, picture = function(id: string): (string?, number?, number?)
	local name, w, h = string.match(parts.hover.own(id) or "", "^(%S+) (%d+) (%d+)$")
	return if name ~= nil then "leonidacollectibles_game/" .. name .. ".jpg" else nil, tonumber(w), tonumber(h)
end })
parts.SETUP = 1 -- another number once an update brings something new to choose
if not PS5 and not parts.unread then
	if parts.first.due and vise.storage.get("setup") == nil then
		parts.keep("setup", 0) -- a new installation: it stays one until the setup had its answer
	end
	local had = vise.storage.get("setup")
	parts.setup_due = if had == 0 then "first" elseif had ~= parts.SETUP then "news" else nil
end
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
function parts.open_safes(ids: { string }, from: string) -- safes the game shows as taken
	local n = 0
	for _, id in ipairs(ids) do
		if not found[id] then
			found[id], ticked[id], parts.unsure[id], n = true, true, true, n + 1
		end
	end
	if n > 0 then
		parts.unsaved = parts.unsaved or 0 -- saved within 5 seconds: many places can come in one tick, too much for its work limit
		parts.count_due, parts.count_step = true, nil
		log(n .. " safe(s) ticked: the game shows them as taken at " .. from)
	end
end
parts.needs.use({ lists = by_id, found = found, L = L, F = F, language = function(): string
	return SPEAK.id .. SPEAK.rev
end, stat = function(base: number, owner: number, slot: number): number
	return parts.mark_value({ base, slot, owner })
end, tint = function(list: string): any
	return parts.colours.of(set["colour_" .. list])
end, flags = function(place: number): number?
	local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", place)
	return if ok and type(flags) == "number" then flags else nil
end, open = function(ids: { string }, from: string)
	parts.open_safes(ids, from)
end })
parts.with = { room = function(): boolean
	return gcinfo() < 11000 or not parts.no_memory(14600) -- VISE counts about 2,300 more than gcinfo, but asking VISE costs memory itself
end, needs = parts.needs.of, revealed = revealed, set = set, keys = parts.binds.live, L = L, C = parts.wide.colours, icon = parts.wide.icon, facts = parts.wide.facts, infos = parts.wide.infos, tiles = parts.wide.tiles, wears = parts.wide.wears, pictures = parts.wide.PICTURES, capitals = capitals, clothes = parts.clothes.info, count = parts.card_count, pad = function(): boolean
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
end, found = found, mask = parts.say, need = parts.need, neutral = parts.missions.neutral, pins = PINS.live, at = parts.pin_at, split = parts.split, loading = parts.load_now, shared = FIT.shared, also = parts.fishing.also, where = where, above = parts.above, words = parts.words.of, show = PINS.show, quiet = PINS.quiet, mark = parts.mark, tick = parts.tick_here, way = parts.way, ring = parts.ring_at, colour = function(id: string): any
	return parts.colours.of(set["colour_" .. id])
end }
if not PS5 then
	host.hud = (function()
		parts.drawn_once = true
		parts.safe("pictures", function()
			if parts.notice.no_pictures(vise.ui, vise.perf.now_ms()) then
				parts.picture_hint, parts.alert.bare = true, true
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
		if share.open_cat ~= nil and share.open_cat.fixed and share.open_cat.wear == nil and not share.open_cat.bare and parts.asking == nil then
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
	elseif parts.story_ready > 20 and not screen.is_open and not UI.busy() then
		parts.alert.may = parts.calm() -- a warning that is there rests in missions and cutscenes
		if set.missables == false then
			parts.missed.hush()
		elseif parts.alert.may then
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
			if parts.fresh[s.id] and found[(s :: any)[1] or s.id] and not ticked[(s :: any)[1] or s.id] then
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
			local c = parts.pack.each(s.names)[1]
			if found[(s :: any)[1] or s.id] and c then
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
		elseif id == "hunting" then
			local _, n = parts.has_item(s, nil)
			table.insert(out, s.id .. "=" .. tostring(n))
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
			local one = if id == s.id then s else nil
			table.insert(all, one or parts.spot_of(id))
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
		yes = yes or has[s.id] == true or found[(s :: any)[1] or s.id] == true and not ticked[(s :: any)[1] or s.id]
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
	return set.manual ~= true and share.overall ~= nil and share.has_pos and parts.load.done == true and (parts.story_ready or 0) > 20
end, remove = function(ids: { string }, list: any)
	local slot = "ticks_before" .. tostring(parts.saves.cur or "")
	if vise.storage.get(slot) == nil then -- how they were before the first one was taken away
		local all = {}
		for id in parts.ticks.each(ticked) do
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
		UI.notify(F("Removed from Collected because the game says no: %d. vise.log names them.", n), { title = "Leonida Collectibles" })
	end
end
parts.world.use({ spots = by_id.scoop.spots, safes = { by_id.safe.spots, by_id.safeb.spots }, found = found, log = log, base = function(): number?
	return parts.hover.base -- only set when the game is the build the addresses are from
end, player = function(): (number?, number?)
	return share.px, share.py
end, loading = parts.saves.loads, tick = function(new: { any }, old: boolean)
	for _, s in ipairs(new) do
		found[(s :: any)[1] or s.id], ticked[(s :: any)[1] or s.id], parts.unsure[s.id] = true, true, true
	end
	save_ticks()
	recount()
	log(if old then #new .. " opened containers and safes from before ticked: they are in the game's list" else new[1].id .. " ticked: the game says that it was opened, and you are beside it")
end })

parts.emptied.use({ safes = { by_id.safe.spots, by_id.safeb.spots }, found = found, log = log, open = parts.open_safes, money = function(): number?
	return stat("lifetimemoneyearned", "safe") -- of all the safes ever emptied, by both
end, player = function(): (number?, number?, number?)
	return if share.has_pos then share.px else nil, share.py, share.pz
end, loading = parts.saves.loads })

local check, shade_check = 0, 0
local was_open = false
parts.token = tostring(vise.perf.now_ms()) .. tostring({})
vise.events.on("leonidacollectibles_here", function(token: any)
	if token ~= parts.token and parts.twice == nil then
		parts.twice = true
	end
end)
parts.menu_open = function(): boolean
	return screen.is_open == true
end
host.tick = (function(dt: number)
	parts.since_switch += dt
	parts.safe("menu text", parts.free.tick, dt)
	if parts.twice ~= false and parts.load.done == true then
		parts.twice_for = (parts.twice_for or 0) + dt
		if parts.twice_for == dt then
			vise.events.emit("vise.ui_kit.mods", { kind = "hello", owner = "leonidacollectibles_look" }) -- those on the list answer
			vise.events.emit("leonidacollectibles_here", parts.token)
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
	if parts.load.done == true and not parts.drawn_once and not PS5 and parts.no_layer ~= true then
		parts.undrawn = (parts.undrawn or 0) + math.min(dt, 0.1)
		if parts.undrawn > 20 then -- the add-on had its time to answer
			parts.no_layer = true
			log("nothing draws the wide menu and the map cards: no add-on, and VISE's layer is off (frame_gen_compat in vise.ini)")
			UI.notify(L("The full menu and the marker cards can't be shown: the mod's add-on is missing or blocked, and VISE's own drawing layer is off. Close the game and start install.bat again. The readme says what to do if an antivirus removes the add-on."), { title = "Leonida Collectibles" })
		end
	end
	if parts.picture_hint and parts.load.done == true then -- after the message about the loading
		parts.picture_hint = nil
		UI.notify(L("Pictures can't be shown with your current VISE setting. Set frame_gen_compat to off in vise.ini and restart the game. This may turn off frame generation."), { title = "Leonida Collectibles" })
	end
	parts.safe("messages", parts.notice.tick, dt)
	parts.safe("first start", parts.first.tick, dt, screen.is_open == true, parts.load.done == true)
	if parts.unread and parts.load.done == true then
		parts.unread = nil
		UI.notify(L("The file with everything you marked can't be read. It was left as it is, but new marks are not saved now. Close the game and start install.bat again: it looks for a good copy."), { title = "Leonida Collectibles", keep = true })
	end
	if parts.fell_news and parts.load.done == true then
		parts.fell_news = nil
		if not parts.fell_told then
			parts.fell_told = true
			UI.notify(L("A part of the mod had an error and is tried again from time to time. Please close the game, run report.bat and send the report."), { title = "Leonida Collectibles" })
		end
	end
	if parts.load.done == true then
		parts.safe("marker limit", parts.limit.tell)
	end
	if parts.redraw ~= nil then
		parts.redraw -= dt
		if parts.redraw <= 0 then
			local all = parts.redraw_hint
			local lists = parts.redraw_lists
			parts.redraw, parts.redraw_hint, parts.redraw_lists = nil, nil, nil
			if all then
				all_again()
			else
				shade_again(if type(lists) == "table" then lists else nil)
			end
		end
	end
	if vise.native.available() then
		parts.safe("language", parts.find_language)
		parts.safe("language", parts.new_language, dt)
		parts.safe("work", parts.work)
		parts.safe("controller shortcut", pad_shortcut, dt)
		parts.safe("markers", paint_more, dt)
		parts.safe("pins", PINS.tick)
		parts.safe("destination", parts.way.tick)
		if not PS5 and parts.hover.base ~= nil then
			parts.safe("saves", parts.saves.wait_load)
		end
		parts.safe("loading", parts.loading, dt)
		if not PS5 then
			parts.safe("clothing", parts.clothes.tick, dt, parts.load.done == true)
			if parts.clothes.fresh and parts.asking == nil then
				parts.clothes.fresh = false
				if share.open_cat ~= nil and (share.open_cat.shop or share.open_cat.wear ~= nil) then
					build_list()
				end
			end
		end
	end
	if not PS5 and parts.load.done == true and share.has_pos and vise.native.available() then
		parts.safe("opened containers", parts.world.tick, dt)
		parts.safe("emptied safes", parts.emptied.tick, dt)
		if parts.near_check + dt < 0.45 and check + dt < 0.45 and not parts.count_due and not screen.is_open then -- never in a tick with other work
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
		parts.unit_look = (parts.unit_look or 2) + dt
		if parts.unit_look >= 2 then -- it can be changed in the game's settings at any time
			parts.unit_look = 0
			parts.safe("units", parts.ask_units)
		end
	end
	if screen.is_open then
		parts.safe("menu lists", parts.roll, dt)
	end
	if not PS5 and not screen.is_open then
		parts.safe("buttons", parts.buttons.device, dt)
	end
	parts.pad_look = (parts.pad_look or 0) + dt
	if parts.pad_look >= 1 and not PS5 and (set.glyphs or "auto") == "auto" then -- a controller can come later, or be another one
		parts.pad_unseen = if parts.pad_was == nil and Input.device() == "pad" then (parts.pad_unseen or 0) + parts.pad_look else 0
		parts.pad_look = 0
		if parts.pad_unseen > 5 then -- it is used, but VISE sees none: not an Xbox one
			parts.pad_was = "ps"
		end
		local was = share.glyphs_now
		use_glyphs()
		if share.glyphs_now ~= was then
			log("controller: " .. tostring(share.glyphs_now) .. " names")
		end
	end
	parts.safe("menu", UI.tick, dt)
	parts.safe("counts", parts.counts.tick, dt)
	parts.safe("menu pictures", parts.wide.tick, dt)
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
		if not parts.hover.open and next(parts.hover.off) ~= nil then -- circles that were taken off on the map
			for key in pairs(parts.hover.off) do
				unshade(key)
				parts.way.drop(key) -- with the circle goes its route
				if share.target ~= nil and share.target.id == key then
					clear_target()
				end
			end
			table.clear(parts.hover.off)
		end
		parts.safe("teleport", parts.teleport.tick, dt)
	end
	if parts.binds.listen.on == nil and not PS5 and Input.combo("leonidacollectibles-" .. set.key, set.key, nil) and not (parts.search.by_keyboard() and parts.binds.listen.types(set.key)) then
		if not parts.alert.pressed("key") then
			UI.toggle_open(screen)
		end
	elseif not PS5 and screen.is_open and (parts.mouse.leaves() or vise.input.is_down("ESCAPE") or vise.input.is_down("F4") or vise.input.pad_is_down("START")) then
		UI.toggle_open(screen)
	end
	if parts.alert.press() == "key" then
		local ok, down = pcall(vise.input.is_down, set.key)
		parts.alert.tick(dt, ok and down == true)
	end
	if not vise.native.available() then
		return
	end
	if not PS5 and parts.binds.listen.on == nil and parts.binds.live.near_key ~= "off" and Input.combo("leonidacollectibles-near-" .. parts.binds.live.near_key, parts.binds.live.near_key, nil) and not UI.busy() then
		parts.safe("closest entry", parts.go_closest)
	end
	parts.safe("game menus", GameUI.update)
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
		parts.count_step = if parts.count_step == nil then 2 else nil
		if parts.count_step ~= nil then
			parts.safe("counts of the lists", recount)
		else -- in the tick after
			parts.count_due = nil
			parts.safe("found markers", parts.clear_found)
		end
		return
	end
	if parts.story_due then
		parts.story_due = nil
		parts.safe("missables", parts.follow_story)
		return
	end
	if parts.veil_due then
		parts.veil_due = nil
		if parts.load.done == true or not share.has_pos then
			parts.safe("hidden entries", parts.look_veil, parts.unlocked)
		end
		return
	end
	if parts.pages_due then
		parts.pages_due = false
		parts.safe("menu pages", read_pages)
		if parts.pages_new and not parts.pages_due then
			parts.pages_new = false
			parts.safe("news", since_last)
		end
		return
	elseif parts.pages_rest then
		parts.pages_rest = false
		for _, page in ipairs(PAGES) do
			for _, l in ipairs(if page.binds then page.lines else {}) do
				read_line(l)
			end
		end
		parts.safe("trophies", parts.trophies.read)
		parts.safe("missables page", parts.missed.fill)
		return
	end
	-- What is due every half second takes four ticks: with every list on the map, one is too short for all of it.
	if parts.stage == 2 then
		parts.stage = 3
		parts.safe("found markers", parts.clear_found)
		parts.safe("next entry", go_on)
		return
	elseif parts.stage == 3 then
		parts.stage = 4
		parts.story_due = true
		share.near_line = nil
		parts.safe("minimap", mini_tick)
		parts.safe("nearby", near_say, screen.is_open)
		return
	elseif parts.stage ~= 4 then
		if check >= 0.5 then
			check = 0
			parts.stage = 2
			parts.safe("player", read_player)
			if not PS5 and share.has_pos then
				parts.safe("map", parts.hover.find_game)
				parts.safe("icons", parts.hover.icons_on_tick, parts.with)
				if parts.mouse.told_at ~= nil and vise.perf.now_ms() - parts.mouse.told_at > 15000 then -- the button is there again
					parts.mouse.told_at, parts.mouse.ask.state = nil, nil
				end
				parts.safe("saves", parts.saves.look, 0.5, parts.hover.base, parts.fell)
				parts.fell = false
			end
			parts.safe("lists", sync_next, if share.target ~= nil then share.target.cat elseif share.tour ~= nil then share.tour.cat elseif share.here ~= nil then share.here.cat else nil)
		end
		return
	end
	parts.stage = nil
	shade_check += 1
	if shade_check >= 10 then
		shade_check = 0
		if parts.unsaved ~= nil and parts.unsaved < 20 or parts.late_marks and parts.off["marks of this save"] == nil then
			parts.safe("marks kept", save_ticks)
		end
		parts.safe("lists on the map", keep_shades)
		if by_id.fishing ~= nil and parts.load.done == true then
			parts.safe("fishing", parts.fishing.tick, parts.fishing_with)
		end
		parts.safe("lists from before", bring_lists_back)
		parts.veil_due = true
		parts.pages_due = true
		parts.safe("session", parts.keep_session)
	end
	parts.safe("progress box", parts.box.look, if share.target ~= nil then share.target.cat elseif share.tour ~= nil then share.tour.cat elseif share.here ~= nil then share.here.cat else parts.on_map())
	if screen.is_open then
		parts.pages_due, parts.pages_new = true, not was_open or parts.pages_new
	end
	if not screen.is_open and share.weapons_held then
		hold_weapons(false)
	end
	was_open = screen.is_open
	parts.safe("import", take_imports)
	local t = share.target
	if t ~= nil then
		target_age += 1
		if share.has_pos and not parts.redraw_hint and parts.still(t) < ARRIVE then
			clear_target()
			parts.routed = "there"
			told[t.id] = true -- no "nearby" message for it as well
			if share.tour ~= nil and share.tour.stops[share.tour.i] == t then
				share.tour.there = true
			end
			UI.notify(if t.areas ~= nil then L(if t.cat.id == "event" then "It can start around here." else "It lives around here.") .. (if t.note ~= nil then " " .. parts.say(t.note) else "")
				elseif t.code ~= nil then L("It needs a code.") .. " " .. F("Press %s now to see it in the menu.", parts.open_button())
				elseif t.note ~= nil then parts.say(t.note) else F("%s is right here.", t.name), { title = t.name, about = if t.code ~= nil then t else nil })
		elseif target_age == 4 then
			log("the game shows the destination: " .. tostring(at_target()))
		elseif target_age > 4 and not at_target() then
			share.target = nil -- reached, or changed on the map
			local reached = share.has_pos and parts.still(t) < LEFT_BEHIND
			parts.routed = if reached then "there" else parts.routed
			if reached and share.tour ~= nil and share.tour.stops[share.tour.i] == t then
				share.tour.there = true
			end
		end
	end
	parts.safe("tour", follow_tour)
	parts.safe("rings", parts.rings_look)
end)

-- The add-on. Without it nobody answers, and nothing here happens.
parts.mouse.use({ log = log, events = vise.events, set = set, version = "1.5.1", known = function(version: string)
	log("the add-on " .. version .. " is there")
	for i, l: any in ipairs(parts.mouse.lines) do
		if l.fixed and not l.legend then
			table.insert(parts.mouse.lines, i, parts.mouse.line)
			break
		end
	end
end, can_check = function(on: boolean)
	local lines = parts.mouse.lines
	local at = table.find(lines, parts.mouse.ask)
	parts.mouse.about.added = on
	if at ~= nil and not on then
		table.remove(lines, at)
	elseif at == nil and on then
		table.insert(lines, (table.find(lines, parts.mouse.line) or 1) + 1, parts.mouse.ask)
	end
end, notice = function(version: string, news: { [string]: string })
	log("a newer version is out: " .. version)
	local new = news[parts.language()] or news.en
	UI.notify(new or "", { title = "Leonida Collectibles", beside = F("Version %s available", version),
		small = L("To turn this notification off: Settings > Help & About > Update Notice") })
end })

vise.on_unload(function()
	pcall(parts.mouse.stop)
	pcall(parts.split.off)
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
		pcall(FIT.clear)
		pcall(mini_clear)
	end
	return PINS.sweep -- the PS5 version calls it until nothing is left
end)

log(string.format("loaded: %d spots in %d categories", total, #cats))
end

vise.on_tick(function(dt: number)
	host.step(1, dt)
end)
for n = 2, 6 do -- see leonidacollectibles_stay
	vise.on_tick(function(dt: number)
		host.step(n, dt)
	end)
end
for n = 1, 4 do
	vise.ui.on_hud(function()
		host.show(n)
	end)
end

local STAY: any = require("leonidacollectibles_stay")
local function told(why: any, left: number?) -- an error that ended the work of one call
	if host.mend ~= nil and host.tick ~= nil then
		host.mend(why, left)
	elseif not host.failed then -- the start itself: it can't be done twice, and nothing of the mod is there to say it nicely
		host.failed = true
		vise.log("leonidacollectibles: the start failed: " .. tostring(why))
		pcall(function()
			vise.gameui.notice("card", "Leonida Collectibles", "The mod could not start. Close the game and start install.bat again. If that doesn't help, run report.bat and send the report.")
		end)
	end
end
host.step = STAY.over(6, function(dt: number)
	if host.tick ~= nil then
		host.tick(dt)
	elseif not host.started then
		host.started = true
		start()
		start = nil :: any -- it only runs once: its code goes, what it made stays
	end
end, told)
host.show = STAY.over(4, function()
	if host.hud ~= nil then
		(require("leonidacollectibles_layer") :: any).run(host.hud)
	end
end, told)
