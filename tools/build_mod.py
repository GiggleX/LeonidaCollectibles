"""Makes scripts/ from CompletionistVI (MIT) with our changes. Stops when a place to change is not there exactly once.
usage: build_mod.py <CompletionistVI folder>"""
import re, shutil, sys
from pathlib import Path
src = Path(sys.argv[1]) / 'scripts'; out = Path(__file__).resolve().parent.parent / 'scripts'
import tempfile; named = Path(tempfile.mkdtemp()) / 'scripts'   # its files under the names they have in this mod
for f in src.rglob('*'):
    if f.is_file():
        to = named / str(f.relative_to(src)).replace('completionist', 'leonidacollectibles'); to.parent.mkdir(parents=True, exist_ok=True); b = f.read_bytes()
        to.write_bytes(re.sub(rb'completionist(?![a-zA-Z])', b'leonidacollectibles', b) if f.suffix == '.luau' else b)
src = named
(out / 'lib').mkdir(parents=True, exist_ok=True)
for f in (src / 'lib').iterdir(): shutil.copy2(f, out / 'lib' / f.name)
# Two cards the original has no code for; the codes are from Save Garage by NotHGM (GPL-3.0). With them the game ticks these itself.
data = (out / 'lib/leonidacollectibles_data.luau').read_text(encoding='utf-8')
for name, code in (('Lucky', '0x3ff90023'), ('Cleo', '0x800d7c8a')):
    was = f'"{name}", note = "Set: Delights. Tick this one yourself."'; assert data.count(was) == 1, name
    data = data.replace(was, f'"{name}", key = {code}, note = "Set: Delights"')
data = data.replace('hint = "Opens after Credit Check in chapter 3."', 'hint = "Opens later in the story."')
(out / 'lib/leonidacollectibles_data.luau').write_text(data, encoding='utf-8', newline='\n')
def change(path, edits):
    t = path.read_text(encoding='utf-8').replace('\r\n', '\n')
    for old, new in edits:
        assert t.count(old) == 1, (path.name, t.count(old), old)
        t = t.replace(old, new)
    return t
OURS = (out.parent / 'version.txt').read_text(encoding='utf-8').strip()   # the only place to change it
assert OURS.count('.') == 2 and OURS.replace('.', '').isdigit(), OURS
T = lambda p, t: p.write_text(t, encoding='utf-8', newline='\n')

main = change(src / 'leonidacollectibles.luau', [
('--!strict\n-- CompletionistVI:', '--!nonstrict\n-- Leonida Collectibles: CompletionistVI 1.6.0 by bigFloofster (MIT) with hover cards on the map, a filter row of its own\n-- and item by item ticks for hoops and doubloons. Made by tools/build_mod.py.\n-- CompletionistVI:'),
('    sort = require("leonidacollectibles_sort") }\n', '    sort = require("leonidacollectibles_sort"), hover = require("leonidacollectibles_hover"), free = require("leonidacollectibles_free"), codes = require("leonidacollectibles_codes"), sets = require("leonidacollectibles_sets"), saves = require("leonidacollectibles_saves"),\n    colours = require("leonidacollectibles_colours"), places = require("leonidacollectibles_places"), added = require("leonidacollectibles_added"), missed = require("leonidacollectibles_missed"), notice = require("leonidacollectibles_notice") }\n'),
# settings
('{ id = "shown", name = "Spots on the Map", start = 24,', '{ id = "shown", name = "Spots on the Map", start = 999,'),
('{ 48, "48 spots" } } },', '{ 48, "48 spots" }, { 999, "All of them" } } },'),
('    { id = "size", name = "Circle Size", start = 60,', '    { id = "rows", name = "Lists Show In", start = "both", choices = {\n'
 '        { "story", "Story row", "Your lists show on the map as it opens, in the game\'s Story row." },\n'
 '        { "both", "Story + own row", "A Collectibles row too, with an entry for each list. If the map flickers, go back to Story row." },\n'
 '        { "own", "Own row only", "On trial: your lists only show in a Collectibles row of the map. If the map flickers, go back to Story row." } } },\n'
 '    { id = "icons", name = "Collectibles on Map", start = true, hint = "Your lists on the big map. A key turns them on and off there. The minimap keeps them.",\n'
 '        choices = { { true, "On" }, { false, "Off" } } },\n'
 '    { id = "icons_key", name = "Collectibles on Map: Key", start = "J", hint = "Hides and shows your lists while the map is open.",\n'
 '        choices = { { "J", "J" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "off", "Off" } } },\n'
 '    { id = "hover", name = "Hover Cards", start = true, hint = "On the map, the icon under the cursor shows its picture and clue.",\n'
 '        choices = { { true, "On" }, { false, "Off" } } },\n'
 '    { id = "hover_key", name = "Hover Cards: Keyboard", start = "H", hint = "Turns the hover cards on and off while the map is open.",\n'
 '        choices = { { "H", "H" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "F9", "F9" }, { "off", "Off" } } },\n'
 '    { id = "mark_key", name = "Hover Cards: Tick Key", start = "Y", hint = "Ticks what the card shows, or takes the tick away. It asks once more.",\n'
 '        choices = { { "Y", "Y" }, { "K", "K" }, { "B", "B" }, { "N", "N" }, { "T", "T" }, { "off", "Off" } } },\n'
 '    { id = "hover_pad", name = "Hover Cards: Controller", start = "right", hint = "Turns the hover cards on and off while the map is closed.",\n'
 '        choices = { { "right", "R3 + Right" }, { "left", "R3 + Left" }, { "off", "Off" } } },\n'
 '    { id = "map_pad", name = "Controller Y on the Map", start = true, hint = "On the open map: press Y to tick what the card shows, press again to confirm. Hold Y: hover cards on and off.",\n'
 '        choices = { { true, "On" }, { false, "Off" } } },\n'
 '    { id = "size", name = "Circle Size", start = 60,'),
('local on_map_page = { reach = true,', 'local on_map_page = { rows = true, icons = true, icons_key = true, hover = true, hover_key = true, mark_key = true, hover_pad = true, map_pad = true, reach = true,'),
('    parts.keep_settings()\n    log("settings: "', '    if s.id == "rows" then\n        PINS.rows(set.rows)\n    elseif s.list ~= nil then\n        PINS.colour(s.list, parts.colours.rgb[set[s.id]])\n    end\n    parts.keep_settings()\n    log("settings: "'),
('use_language(set.lang)\nLOOK.use(set.theme)\n', 'use_language(set.lang)\nLOOK.use(set.theme)\nPINS.rows(set.rows)\nfor id in pairs(parts.colours.start) do\n    PINS.colour(id, parts.colours.rgb[set["colour_" .. id]])\nend\n'),
('line.set.id == "shown" or line.set.id == "size" then', 'line.set.id == "shown" or line.set.id == "size" or line.set.id == "rows" or line.set.list ~= nil then'),
('parts.redraw_hint = parts.redraw_hint or line.set.id == "hint"', 'parts.redraw_hint = parts.redraw_hint or line.set.id == "hint" or line.set.id == "rows"\n                if line.set.id == "rows" or line.set.list ~= nil then\n                    mini_clear()\n                end'),
# three keys on the map
('set.key ~= nil and set.key == set.near_key\n', 'set.key ~= nil and set.key == set.near_key\n        or parts.same_key(id)\n'),
('-- Two shortcuts on the same buttons: the menu\'s stays.\n', '''-- The keys on the open map: one for one thing.
function parts.same_key(id: string): boolean
    local mine: any = set
    for _, other in ipairs({ "hover_key", "icons_key", "mark_key" }) do
        if id ~= other and (id == "hover_key" or id == "icons_key" or id == "mark_key") and mine[id] ~= "off" and mine[id] == mine[other] then
            return true
        end
    end
    return false
end
-- Two shortcuts on the same buttons: the menu's stays.
'''),
('ipairs({ "near_pad", "near_key" })', 'ipairs({ "near_pad", "near_key", "icons_key", "mark_key" })'),
# a colour for each list
('local PS5 = (vise :: any).platform == "ps5"\n', """do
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
local PS5 = (vise :: any).platform == "ps5"
"""),
('        table.insert(if on_map_page[s.id] then map else lines, { name = s.name, hint = s.hint, set = s })\n', """        if s.list == nil then
            table.insert(if on_map_page[s.id] then map else lines, { name = s.name, hint = s.hint, set = s })
        elseif by_id[s.list] ~= nil then
            s.name = by_id[s.list].name
            table.insert(parts.colour_lines, { name = s.name, hint = s.hint, set = s, icon = s.list })
        end
"""),
('    parts.sessions = { name = "Sessions"', """    table.sort(parts.colour_lines, function(a: any, b: any)
        return a.name < b.name
    end)
    parts.sessions = { name = "Sessions\""""),
('    local lines, map = {}, {\n', '    parts.colour_lines = {}\n    local lines, map = {}, {\n'),
('    table.insert(PAGES, { name = "Settings", lines = lines })\n', '    table.insert(PAGES, { name = "Icon Colours", lines = parts.colour_lines })\n    table.insert(PAGES, { name = "Settings", lines = lines })\n'),
('Map = "map", Settings = "gear" }', 'Map = "map", Settings = "gear", ["Icon Colours"] = "art" }'),
('parts.trophies.tint(l.grade, C.panel[1] > 128) else nil,', 'parts.trophies.tint(l.grade, C.panel[1] > 128) elseif l.set ~= nil and l.set.list ~= nil then parts.colours.rgb[set[l.set.id]] else nil,'),
# weapon variants get a place
('        local short = type(s[2]) == "string" -- no place of its own\n', """        local at = parts.places[s[1]]
        if at ~= nil and type(s[2]) == "string" then
            s[5], s[2], s[3], s[4] = s[2], at[1], at[2], at[3]
        end
        local short = type(s[2]) == "string" -- no place of its own
"""),
('    c.spots = nil\n    total += #cat.spots\n', '    c.spots = nil\n    PINS.names[cat.id] = L(cat.name)\n    total += #cat.spots\n'),
# animals and fish: whole lists on the map, a pin for each place they live
('    return not cat.areas and not cat.mixed and placed(cat)', '    return not cat.mixed and placed(cat)'),
('            elseif cat ~= nil and not cat.areas and shade_index("list-" .. cat.id) == nil then', '            elseif cat ~= nil and shade_index("list-" .. cat.id) == nil then'),
('sub(s.key, 1, 5) == "list-" and s.view ~= 2 then\n            table.insert(out, s.cat.spots)', 'sub(s.key, 1, 5) == "list-" and s.view ~= 2 and not s.cat.areas then\n            table.insert(out, s.cat.spots)'),
# circles can be off, and are until they are picked again
('        choices = { { 30, "30 m" }, { 60, "60 m" }, { 100, "100 m" }', '        choices = { { 0, "Off", "Only the icons, no circles around them. The hint area has its own size." }, { 30, "30 m" }, { 60, "60 m" }, { 100, "100 m" }'),
('    set.sort = if type(saved)', '    if type(saved) ~= "table" or saved.circles ~= 1 then\n        set.size = 0\n    end\n    set.circles = 1\n    if type(saved) ~= "table" or saved.row_back ~= 1 then\n        set.rows = "both"\n    end\n    set.row_back = 1\n    set.sort = if type(saved)'),
('    local x, y = place(p)\n    local on = found[p.id] == true\n', """    local x, y = place(p)
    local z = p.z
    if p.areas ~= nil then -- the same animal has a pin for each of its places
        x, y, z = s.at[i * 4 - 3], s.at[i * 4 - 2], s.at[i * 4 - 1]
    end
    local on = found[p.id] == true
"""),
('-- Every found spot of a list, or all of them:', """-- Animals and fish: the closest place of each, then the next closest of each, while there is room.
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

-- Every found spot of a list, or all of them:"""),
('local function shade_all(cat: any, view: number)\n', 'local function shade_all(cat: any, view: number)\n    if cat.areas then\n        parts.shade_areas(cat, view)\n        return\n    end\n'),
('            shade_everything()\n        elseif s.ids[1] ~= nil then', """            shade_everything()
        elseif (s :: any).from ~= nil and s.next == nil and math.abs(px - (s :: any).from[1]) + math.abs(py - (s :: any).from[2]) > parts.area_moved then
            parts.in_place = true
            shade_list(s.cat, s.view or 1)
            parts.in_place = false
        elseif s.ids[1] ~= nil then"""),
# the missables
('    { id = "go_on", name = "Auto Next Destination",', '''    { id = "warn", name = "Missables: Warning", start = 3, hint = "A message when something you do not have yet is about to close for good: this many story missions ahead, and again when that mission is next.",
        choices = { { 0, "Off" }, { 1, "1 mission" }, { 2, "2 missions" }, { 3, "3 missions" }, { 5, "5 missions" }, { 8, "8 missions" } } },
    { id = "later", name = "Missables: Later Chapters", start = false, choices = { { false, "Hidden", "The Missables page only shows chapters you have reached." },
        { true, "Shown", "The Missables page shows every chapter. This gives away parts of the story." } } },
    { id = "go_on", name = "Auto Next Destination",'''),
('    table.insert(PAGES, parts.sessions)\n', '    table.insert(PAGES, parts.missed.page)\n    table.insert(PAGES, parts.sessions)\n'),
('and page ~= parts.trophies.page and page.name ~= "Map"', 'and page ~= parts.trophies.page and page ~= parts.missed.page and page.name ~= "Map"'),
('Trophies = "trophy",', 'Trophies = "trophy", Missables = "watch",'),
('page.name ~= "Sessions" and page.name ~= "Map"', 'page.name ~= "Sessions" and page ~= parts.missed.page and page.name ~= "Map"'),
('    if not has_pos or s.nowhere then\n        return ""\n', '    if not has_pos or s.nowhere then\n        return (s :: any).tag or ""\n'),
('local function build_list()\n    table.clear(list)\n', '''local function build_list()
    if open_cat.fixed then -- the missables have their own order, under headings
        parts.sorts, parts.how, parts.tops = { "name" }, "name", 1
        parts.missed.rows(open_cat, filter, list)
        spot_i = math.clamp(spot_i, 1, math.max(1, #list))
        parts.past_head(1)
        return
    end
    table.clear(list)
'''),
('-- The page as rows: its lines, with the open list', '''-- The headings between the missables are passed over. by: the way the player goes.
function parts.past_head(by: number)
    if parts.at ~= "spot" or list[spot_i] == nil or not (list[spot_i] :: any).head then
        return
    elseif by < 0 and spot_i == 1 then
        parts.at = "show"
    elseif list[spot_i + by] ~= nil then
        spot_i += by
    end
end

-- The page as rows: its lines, with the open list'''),
('    parts.go_to(step(parts.row(), #lines + more))\n', '''    local from = parts.row()
    parts.go_to(step(from, #lines + more))
    parts.past_head(if parts.row() == from - 1 then -1 else 1)
'''),
('    return { label = fold(s.name), value = where(s), icon =', '''    local own: any = s
    if own.head then
        return { label = string.upper(L(s.name)), value = own.value, icon = own.icon, on = false, dim = true, inside = true, split = i > 1 }
    elseif own.icon ~= nil then
        return { label = fold(s.name), value = if found[s.id] then "" else own.tag, icon = if found[s.id] then "check" else own.icon, on = on, dim = found[s.id] == true or own.state == "closed", inside = true }
    end
    return { label = fold(s.name), value = where(s), icon ='''),
('        local at, all = F("%d of %d", spot_i, #list), ', '''        if cat.fixed then
            return -- the headings would be counted too
        end
        local at, all = F("%d of %d", spot_i, #list), '''),
('    parts.session.use({ L = L, F = F, log = log,', '''    local known = {} -- those asked for before: the menu asks again and again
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
    parts.missed.use({ set = set, found = found, log = log, F = F, spot = parts.spot_of, task = function(id: number): boolean -- only asked: is the job marked as done?
        local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", id)
        return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0
    end, notify = function(text: string, title: string)
        UI.notify(text, { title = title })
    end, read = function(base: any, qualifier: any, owner: any): number
        return math.max(parts.mark_value({ base, hash(qualifier), hash(owner), 1 }), stat(base, qualifier, owner) or 0)
    end })
    for _, cat in ipairs(parts.missed.cats) do
        by_id[cat.id] = cat
    end
    by_id[parts.missed.soon.id] = parts.missed.soon
    parts.session.use({ L = L, F = F, log = log,'''),
('    parts.trophies.read()\n    parts.session.fill(', '    parts.trophies.read()\n    parts.safe("missables page", parts.missed.fill)\n    parts.session.fill('),
('    go_on()\n    near_line = nil\n', '''    go_on()
    parts.safe("missables", parts.follow_story)
    near_line = nil
'''),
('local check, shade_check = 0, 0\n', '''-- Every 5 seconds: where the story is. Once the lists are read, the warnings.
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
    if parts.story_age >= 10 then
        parts.story_age = 0
        parts.missed.look()
        if open_cat ~= nil and open_cat.fixed and parts.asking == nil then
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
        parts.missed.warn(0.5)
    end
end
local check, shade_check = 0, 0
'''),
# item by item codes
('key = s.key, stat = s.stat,', 'key = s.key or parts.codes[s[1]], stat = s.stat,'),
('cat.keyed = cat.keyed or s.key ~= nil', 'cat.keyed = cat.keyed or (spot :: any).key ~= nil'),
('            if n ~= nil and n > 0 then\n                found[s.id] = true\n            end\n', '            if n ~= nil and n > 0 then\n                found[s.id] = true\n                cat.fresh = true\n            end\n'),
('    if before ~= nil and n == before + 1 then\n        one_more(cat, NEAR)', '    if before ~= nil and n == before + 1 and not cat.fresh then -- fresh: its own code said which one\n        one_more(cat, NEAR)'),
('    if cat.keyed then\n        sync_keyed(cat)\n', '    if cat.keyed then\n        cat.fresh = false\n        sync_keyed(cat)\n        if cat.live ~= nil then\n            sync_count(cat)\n        end\n'),
# ticks for each savegame
('local function save_ticks()\n', '-- Our additions: an error in one turns only that one off, not the whole mod.\nparts.off = {}\nfunction parts.safe(what: string, f: any, ...: any): any\n    if parts.off[what] then\n        return nil\n    end\n    local ok, got = pcall(f, ...)\n    if not ok then\n        parts.off[what] = true\n        log(what .. " turned off: " .. tostring(got))\n        return nil\n    end\n    return got\nend\nparts.unsure = {} -- ticked by the game\'s count since the last save: gone when that save is loaded again\nlocal function save_ticks()\n    if parts.safe("saves", parts.saves.changed) == true then\n        parts.unsaved = nil\n        return\n    end\n'),
('        ticked[s.id] = true -- the game only says how many, not which\n', '        ticked[s.id] = true -- the game only says how many, not which\n        parts.unsure[s.id] = true\n'),
('    ticked[s.id] = found[s.id]\n', '    ticked[s.id] = found[s.id]\n    parts.unsure[s.id] = nil\n'),
('    local before = cat.seen\n    cat.seen, cat.total = n, all\n', '    local before = cat.seen\n    cat.seen, cat.total = n, all\n    parts.fell = parts.fell or before ~= nil and n < before\n'),
('-- The Progress pages ------------------------------------------------------------------------\n', """-- Another save: what was found in the last one is forgotten and read again. ticks nil: the shared list.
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
    for id in pairs(ticks) do
        ticked[id], found[id] = true, true
    end
    for _, cat in ipairs(synced) do
        cat.seen, cat.waiting = nil, true
    end
    parts.fell = false
    recount()
    parts.load = { since = 0, step = 0, redraw = true } -- its lists are drawn again when its counts are in
end
function parts.lines_of(key: string): { string }
    local out = {}
    local n, text = 1, vise.storage.get(key)
    while type(text) == "string" do
        for id in string.gmatch(text, "[^\\n]+") do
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
"""),
# no F4: VISE's own menu opens with it. A saved F4 falls back to F3.
('        choices = { { "F3", "F3" }, { "F4", "F4" }, { "F6", "F6" }', '        choices = { { "F3", "F3" }, { "F6", "F6" }'),
('        choices = { { "off", "Off" }, { "F3", "F3" }, { "F4", "F4" }, ', '        choices = { { "off", "Off" }, { "F3", "F3" }, '),
('{ id = "box", name = "Progress Box", start = "top"', '{ id = "box", name = "Progress Box", start = "off"'),
# ticks by hand ask first
('local told_own: {', """-- Asks before a tick by hand. Closing the question any other way than Yes changes nothing.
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

local told_own: {"""),
("""                found[line.trophy] = if found[line.trophy] then nil else true
                ticked[line.trophy] = found[line.trophy]
                log("trophy by hand, " .. (if found[line.trophy] then "done: " else "not done: ") .. line.trophy)
                save_ticks()
                parts.trophies.read()
""", """                local on = not found[line.trophy]
                parts.ask(L(line.name), on, "Trophies", function()
                    found[line.trophy] = if on then true else nil
                    ticked[line.trophy] = found[line.trophy]
                    log("trophy by hand, " .. (if on then "done: " else "not done: ") .. line.trophy)
                    save_ticks()
                    parts.trophies.read()
                end)
"""),
("""        log((if found[s.id] then "by hand, not found: " else "by hand, found: ") .. s.id)
        set_found(s, not found[s.id])
        local c = s.cat
        if found[s.id] and (c.kind ~= nil or c.base ~= nil) and not told_own[c.id] then
            told_own[c.id] = true
            UI.notify(L("Ticked in this list. The count on the page is the game's own: it goes up when the game ticks it."), { title = L(c.name) })
        end
        if going(s) then
            drop_target()
        end
        if here == s then
            here = nil
        end
        build_list()
""", """        local c, on = s.cat, not found[s.id]
        parts.ask(s.name, on, L(c.name), function()
            log((if on then "by hand, found: " else "by hand, not found: ") .. s.id)
            set_found(s, on)
            if on and (c.kind ~= nil or c.base ~= nil) and not told_own[c.id] then
                told_own[c.id] = true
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
"""),
('    parts.fold_age += dt\n    local lines = PAGES[page_i].lines\n', '    parts.fold_age += dt\n    if parts.answer(dt) then\n        return true\n    end\n    local lines = PAGES[page_i].lines\n'),
('    parts.search.wanted = false\n    self.is_open = false\n', '    parts.search.wanted = false\n    parts.asking = nil\n    parts.wide.rest()\n    parts.sort.rest()\n    self.is_open = false\n'),
('    scroll_bar(all)\n    if parts.at == "line" then\n', """    scroll_bar(all)
    local ask = parts.asking
    if ask ~= nil then
        Draw.rect(X + 12, foot - 2, W - 24, Y + H - 50 - foot, C.fold)
        Draw.rect(X + 12, foot - 2, 4, Y + H - 50 - foot, C.accent)
        Draw.text(L(if ask.on then "Tick as found?" else "Remove this tick?"), X + PAD, foot + 6, { size = 26, color = C.accent, face = "bold" })
        Draw.text(fold(ask.name), X + PAD, foot + 40, { size = 22, color = C.text, max_width = W - PAD * 2 })
        hints({ { "accept", if ask.on then "Tick" else "Remove" }, { "back", "Cancel" } })
        rows(shown)
        return
    end
    if parts.at == "line" then
"""),
# pins know their spot
('local function pin(cat: any, name: string, on: boolean, x: number, y: number, z: number, r: number): number?', 'local function pin(cat: any, name: string, on: boolean, x: number, y: number, z: number, r: number, spot: any): number?'),
('else name, on, x, y, z, r)\nend', 'else name, on, x, y, z, r, { spot = spot, cat = cat, name = name, x = x, y = y })\nend'),
('s.at[i], s.at[i + 1], s.at[i + 2], s.at[i + 3])', 's.at[i], s.at[i + 1], s.at[i + 2], s.at[i + 3], p)'),
('on, x, y, p.z, if vague(p) then set.hint else set.size)\n    if id == nil', 'on, x, y, p.z, if vague(p) then set.hint else set.size, p)\n    if id == nil'),
('false, x, y, s.z, if vague(s) then set.hint else 1)', 'false, x, y, s.z, if vague(s) then set.hint else 1, s)'),
# a whole list without its found ones
('local MOST_AREAS = 600', 'local MOST_AREAS = 900'),
('and (want or view == 3) then', 'and (if want then view ~= 1 else view ~= 2) then'),
('    if view ~= 1 then\n        shade_all(cat, view)', '    if view ~= 1 or cat.areas or set.shown >= 999 then\n        shade_all(cat, view)'),
('            elseif s.ids[i] ~= nil and all[i] ~=', '            elseif s.view == 1 and s.ids[i] ~= nil and found[p.id] == true then\n                redo = true -- this view leaves out what is found\n            elseif s.ids[i] ~= nil and all[i] ~='),
# the first time: the lists of the test version
('if type(saved) == "string" then saved else "", "[^\\n]+")', 'if type(saved) == "string" then saved else "flamingo:1\\nstyle:1\\ncard:1", "[^\\n]+")'),
('    combo_was = down or combo_was and driving', '    local cards = set.hover_pad ~= "off" and set.hover_pad ~= set.pad and set.hover_pad ~= set.near_pad and not down and both(set.hover_pad, false)\n'
 '    if cards and not parts.cards_was and not UI.busy() then\n        set.hover = not set.hover\n        parts.keep_settings()\n        UI.notify(if set.hover then "Hover cards on the map are on." else "Hover cards on the map are off.", { title = "CompletionistVI" })\n    end\n    parts.cards_was = cards\n    combo_was = down or combo_was and driving'),
('-- The tick --------------------------------------------------------------------------------\n', '''-- Loading: first the save and the game's counts, quickly, then the lists of last time go on the map, then a message.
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
        text = if icons > 0 then string.format("Not everything loaded: %d icons are on the map, but some lists are missing. Load your save again or restart the game.", icons)
            else "The icons did not load. Load your save again or restart the game."
    elseif PINS.trouble ~= nil then
        text = string.format("%d places are on the map, but without their own icons. A restart of the game may help.", icons)
    elseif icons == 0 then
        text = "Ready. No list is switched on for the map."
    else
        text = string.format("Ready: %d icons are on the map.", icons)
        if set.icons == false then
            text ..= if set.icons_key ~= "off" then " They are hidden now: press " .. set.icons_key .. " on the open map." else " They are hidden now, see the settings."
        end
    end
    UI.notify(text, { title = "Collectibles" })
    log(string.format("loading: %.0f s, %d icons, %d lists without theirs, late %s: %s", l.since, icons, lost, tostring(late), text))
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
                if page ~= PAGES[1] and line.cat == cat.id and (line.stat ~= nil or line.pct ~= nil) and line.n ~= nil then
                    own = string.format("%s %d of %d", line.name, line.n, line.of or 0)
                end
            end
        end
        for _, s in ipairs(cat.spots) do
            all += if found[s.id] then 1 else 0
            hand += if ticked[s.id] then 1 else 0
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
    elseif ticked[s.id] then
        return "hand"
    end
    return if found[s.id] then "auto" else nil
end
-- Whether the game has a record of this very one, so that it ticks itself. It can be ticked by hand all the same.
function parts.recorded(s: Spot): boolean
    local own: any = s
    return own.shop == true or own.key ~= nil or own.stat ~= nil or own.burnt ~= nil or own.names ~= nil and #own.names > 0 or own.marks ~= nil and own.marks[1][1] ~= "robbed"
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
parts.with = { set = set, found = found, pins = PINS.live, L = L, where = where, vague = vague, show = PINS.show, quiet = PINS.quiet, mark = parts.mark, tick = parts.tick_here, colour = function(id: string): any
    return parts.colours.rgb[set["colour_" .. id]]
end }
if not PS5 then
    vise.ui.on_hud(function()
        parts.safe("cards", parts.hover.frame, parts.with)
    end)
    -- No UI.register: VISE's shared Mods page would open with LB + RB then, which is the game's own way through the loadout wheel.
end

-- The tick --------------------------------------------------------------------------------
'''),
('        PINS.tick()\n    end\n    UI.tick(dt)', '        PINS.tick()\n        if not PS5 and parts.hover.base ~= nil then\n            parts.safe("saves", parts.saves.wait_load)\n        end\n        parts.safe("loading", parts.loading, dt)\n    end\n    if parts.hover.dirty then\n        parts.hover.dirty = false\n        parts.keep_settings()\n    end\n    if vise.native.available() then\n        parts.safe("marks", parts.after_marks)\n    end\n    UI.tick(dt)'),
# robberies, gang operations, race challenges, ranges, drones: the game's own statistics for each place
('codes = require("leonidacollectibles_codes"),', 'codes = require("leonidacollectibles_codes"), marks = require("leonidacollectibles_marks"),'),
('stat = s.stat, both = s.both,', 'stat = s.stat, marks = parts.marks[s[1]], both = s.both,'),
('        cat.burns = cat.burns or s.burnt ~= nil\n', '        cat.burns = cat.burns or s.burnt ~= nil\n        cat.marked = cat.marked or (spot :: any).marks ~= nil\n'),
('    if cat.keyed or cat.live ~= nil or', '    if cat.marked or cat.keyed or cat.live ~= nil or'),
('local synced: { any } = {}\n', '''-- Places with statistics of their own (leonidacollectibles_marks). A robbery only counts for the game when everything was taken:
-- its statistic says that you were there, not that. So those only get a word on their card, unless the numbers agree.
function parts.mark_value(m: any): number
    buffer.writeu32(id_buf, 0, vise.joaat(m[1]))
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
            if robbed and n > 0 then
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
    if all ~= nil and all > 0 and all == #begun then
        for _, s in ipairs(begun) do
            found[s.id], s.left = true, nil
        end
    end
end

local synced: { any } = {}
'''),
('    if cat.keyed then\n        cat.fresh = false', '    if cat.marked then\n        parts.sync_marks(cat)\n    elseif cat.keyed then\n        cat.fresh = false'),
# the menu's keys: what turns keys into controller buttons presses Q as RB too, and that is one page to the right
('-- The kit hands its readers and its switch-off over once,', '''-- A key of the menu is only that key: a controller button that comes with it, or just after it, does not count.
do
    local MENU_KEYS: { [string]: string } = { up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT", accept = "RETURN", back = "BACK", alt = "SPACE",
        extra = "F", tab_left = "Q", tab_right = "E" }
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
        poll(dt)
        if since < 0.3 and Input.state.keyboard_on and Input.state.test == nil then
            for action in pairs(table.clone(Input.state.pressed)) do
                if not down[action] then
                    Input.state.pressed[action] = nil
                end
            end
        end
    end
end
-- The kit hands its readers and its switch-off over once,'''),
# weapon variants: the game's statistic misses many that the player carries, so the weapons themselves are asked too
('local function sync_names(cat: any)\n', '''-- The weapons of the character who is played now. 0xC0000002 and the like: its own number.
function parts.carried(): number?
    local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or ped == nil then
        return nil
    end
    local ok2, inv = pcall(vise.native.call, "0x5C09919CEC2DCB5D", "h->u32", ped)
    return if ok2 and type(inv) == "number" and inv ~= 0 and inv ~= 0xFFFFFFFF then inv else nil
end
local function sync_names(cat: any)
    local bag = if cat.id == "variant" then parts.carried() else nil
'''),
('                if ok and on == true then\n                    found[s.id] = true\n                    if s.nowhere', '''                local has = false
                if bag ~= nil and not (ok and on == true) then
                    local ok2, n = pcall(vise.native.call, "0x0368842118780FA2", "u64,u64,u64->i32", bag, name, 0)
                    has = ok2 and type(n) == "number" and n > 0
                end
                if has then
                    found[s.id] = true
                    break
                elseif ok and on == true then
                    found[s.id] = true
                    if s.nowhere'''),
('    check = 0\n    read_player()\n', '    check = 0\n    read_player()\n    if not PS5 and has_pos then\n        parts.safe("map", parts.hover.find_game)\n        parts.safe("icons", parts.hover.icons_on_tick, parts.with)\n        parts.safe("saves", parts.saves.look, 0.5, parts.hover.base, parts.fell)\n        parts.fell = false\n    end\n'),
])
# The menu's writing goes through leonidacollectibles_free: every letter was one of the 360 pieces of a frame, so names were
# shortened and bars left out, depending on how long the text of the row picked was.
def once(s, a, b):
    assert s.count(a) == 1, (s.count(a), a[:80])
    return s.replace(a, b)
_a, _b = main.index('local function rows(a: { Row })'), main.index('-- The pad shortcut is read through')
_m = main[_a:_b].replace('Draw.text(', 'parts.free.text(')
_m = once(_m, '    while long > 8 do\n', '    while long > 8 and not parts.free.open do\n')
_m = once(_m, ' + (if l.split then 1 else 0)\n', ' + (if l.split then 1 else 0) + (if l.part ~= nil then 1 else 0) + #(l.marks or {})\n')
_m = once(_m, '    for _, l in ipairs(a) do\n        if not l.on and letters(l.label) > long then\n', '    if not parts.free.open then\n        long = parts.free.steady(PAGES[page_i].name .. top_row .. (if open_cat ~= nil then open_cat.id else ""), long)\n    end\n    for _, l in ipairs(a) do\n        if not l.on and letters(l.label) > long then\n')
# Long names: the letters were counted again for every letter taken off, which could go over VISE's step limit.
_m = once(_m, '            while letters(s) > long - 2 do\n                s = string.sub(s, 1, -2)\n            end\n', '            local over = letters(s) - (long - 2)\n            while over > 0 do -- so many at once; more rounds only for the spaces between them\n                s = string.sub(s, 1, -1 - over)\n                over = letters(s) - (long - 2)\n            end\n')
_m = once(_m, '    local long = 0\n', '    local long, n_of = 0, {} :: { [any]: number }\n    for _, l in ipairs(a) do\n        n_of[l] = letters(l.label)\n    end\n')
assert _m.count('letters(l.label)') == 5, _m.count('letters(l.label)')
_i = _m.index('        n_of[l] = letters(l.label)\n') + 36
_m = _m[:_i] + _m[_i:].replace('letters(l.label)', 'n_of[l]')
# Messages: a box of their own, or the foot of the open menu (leonidacollectibles_notice).
_m = once(_m, '        if news ~= "" and news_age < 8 then\n', '        local said = parts.notice.foot(now)\n        if said ~= nil then\n            parts.free.text(fold(said), X + PAD, foot, { size = 20, color = C.good, wrap = W - PAD * 2 })\n        elseif news ~= "" and news_age < 8 then\n')
_m = once(_m, '        if note ~= "" then\n            local _, h =', '        note = parts.notice.foot(now) or note\n        if note ~= "" then\n            local _, h =')
_m += '''do
    local draw = screen.draw
    parts.free.Draw = Draw
    function screen.draw(self: any, top: boolean)
        parts.free.begin()
        draw(self, top)
        parts.free.finish()
    end
end

'''
main = main[:_a] + _m + main[_b:]
main = once(main, '        parts.safe("cards", parts.hover.frame, parts.with)\n', '        parts.safe("cards", parts.hover.frame, parts.with)\n        parts.safe("menu text", parts.free.frame)\n')
# The game's Standout page goes by what you have discovered; only a part of those also count as collected.
main = once(main, 'local function sync_names(cat: any)\n', '''function parts.in_its_list(kind: number, code: number): boolean
    local ok, on = pcall(vise.native.call, "PLAYER::_GET_HAS_PLAYER_DISCOVERED_CHARACTER_NAME_SP", "i32,i32,u32->b", 0, kind, code)
    return ok and on == true
end
function parts.met(cat: any, code: number): boolean
    return cat.id == "standout" and parts.in_its_list(3, code)
end

local function sync_names(cat: any)
''')
main = once(main, 'ok, on = true, is_done(cat.base, name)', 'ok, on = true, is_done(cat.base, name) or parts.met(cat, name)')
main = once(main, 'local synced: { any } = {}\n', '''-- Standout vehicles without a code of their own (leonidacollectibles_sets).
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
''')
main = once(main, '        sync_names(cat)\n    elseif', '        sync_names(cat)\n        if cat.id == "standout" then\n            parts.sync_sets(cat)\n        end\n    elseif')
main = once(main, 'vise.on_tick(function(dt: number)\n    since_switch += dt\n', 'vise.on_tick(function(dt: number)\n    since_switch += dt\n    parts.free.tick(dt)\n    parts.notice.tick(dt)\n')
main = once(main, 'UI.hud(function()\n    if set.box ~= "off" and', 'UI.hud(function()\n    if not PS5 and not UI.busy() then\n        parts.notice.draw(Draw, C, if set.box == "top_right" then 152 else 102)\n    end\n    if set.box ~= "off" and')
main = once(main, 'parts.with = { set = set,', 'parts.notice.hidden = parts.box.is_hidden\nparts.notice.open = function(): boolean\n    return screen.is_open == true\nend\nif not PS5 then\n    UI.notify = parts.notice.show\nend\nparts.with = { set = set,')
# What the lists lack (leonidacollectibles_added): entries the game counts, places, codes.
main = once(main, 'local by_id: { [string]: any } = {}\nfor _, c in ipairs(all_data) do\n', '''-- lib/leonidacollectibles_own.luau, if you have one: codes of your own for spots, kept when the mod is updated.
do
    local ok, own = pcall(require, "leonidacollectibles_own")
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
local by_id: { [string]: any } = {}
for _, c in ipairs(all_data) do
''')
main = once(main, '''local cats: { any } = {}
local total = 0
''', '''function parts.added.all_keys(id: string, own: any): any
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
''')
main = once(main, '''        elseif s ~= nil then
            distance(s)
            set_target(s)
''', '''        elseif s ~= nil and not s.nowhere then
            distance(s)
            set_target(s)
''')
main = once(main, '    if cat.areas or (s ~= nil and s.areas ~= nil) then -- an animal', '    if (cat.areas and not (s ~= nil and s.nowhere)) or (s ~= nil and s.areas ~= nil) then -- an animal')
main = once(main, '''        log(string.format("check: %s: %d of %d, by hand''', '''        if parts.added.spots[cat.id] ~= nil then -- which of the new entries the game knows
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
        log(string.format("check: %s: %d of %d, by hand''')
# ---- Clothing (leonidacollectibles_clothes), the pages of the menu (leonidacollectibles_pages) and the mod's own name ----
def more(edits):
    global main
    for a, b in edits: main = once(main, a, b)
# the buttons at the foot of the menu stay inside it: first closer together, then smaller
more([
('    return parts.free.text(name, x, y, { size = 20, color = C.accent, face = "bold" })\nend\n\nlocal function hints(a: { { string } })\n    local x = X + PAD\n    local y = Y + H - 40\n',
 """    return parts.free.text(name, x, y, { size = parts.hint_size, color = C.accent, face = "bold" })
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
"""),
('        local w2 = parts.free.text(L(h[2]), x + w + 7, y, { size = 20, color = C.text })\n        x += w + w2 + 26\n',
 '        local w2 = parts.free.text(L(h[2]), x + w + 7, y, { size = parts.hint_size, color = C.text })\n        x += w + w2 + 7 + gap\n'),
])
more([
('notice = require("leonidacollectibles_notice") }', 'notice = require("leonidacollectibles_notice"),\n    clothes = require("leonidacollectibles_clothes"), pages = require("leonidacollectibles_pages") }'),
('-- found: everything. ticked: what the game cannot tell us again', """-- The stores: lists for the map and the menu, but nothing that counts for a percentage.
for _, cat in ipairs(parts.clothes.cats) do
    by_id[cat.id] = cat
    PINS.names[cat.id] = L(cat.name)
end
for _, cat in ipairs(parts.clothes.lists) do
    by_id[cat.id] = cat
end
by_id[parts.pages.cat.id] = parts.pages.cat

-- found: everything. ticked: what the game cannot tell us again"""),
# what was picked is kept beside the other settings
('    set.circles = 1\n', '    set.circles = 1\n    set.pages = if type(saved) == "table" and type(saved.pages) == "string" then saved.pages else nil\n    set.stores = if type(saved) == "table" then saved.stores else nil\n'),
('    table.insert(PAGES, parts.missed.page)\n', '    table.insert(PAGES, parts.missed.page)\n    table.insert(PAGES, parts.clothes.page)\n'),
('    table.insert(PAGES, { name = "Settings", lines = lines })\n', '    table.insert(lines, 1, { name = "Menu Pages", hint = "Which pages this menu has, and in what order.", cat = parts.pages.cat.id, fixed = true, icon = "card", value = "" })\n    table.insert(PAGES, { name = "Settings", lines = lines })\n'),
('and page ~= parts.trophies.page and page ~= parts.missed.page and', 'and page ~= parts.trophies.page and page ~= parts.missed.page and page ~= parts.clothes.page and'),
('page.name ~= "Sessions" and page ~= parts.missed.page and', 'page.name ~= "Sessions" and page ~= parts.missed.page and page ~= parts.clothes.page and'),
('Missables = "watch",', 'Missables = "watch", Clothing = "clothes",'),
('    parts.session.use({ L = L, F = F, log = log,', """    parts.clothes.use({ log = log, found = found, keep = parts.keep, distance = distance, get = function(key: string): any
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
    parts.session.use({ L = L, F = F, log = log,"""),
('    table.clear(parts.unsure)\n    for id in pairs(ticks) do\n', '    table.clear(parts.unsure)\n    parts.clothes.reset()\n    for id in pairs(ticks) do\n'),
# the first time, the two that matter are on the map
('local function remember(off: string?)', """if set.stores ~= 1 then
    set.stores = 1
    table.insert(parts.last_time, "clothes:1")
    table.insert(parts.last_time, "shoes:1")
    parts.keep_settings()
end
local function remember(off: string?)"""),
# what the licences ask the mod itself to say
('    table.insert(lines, { name = "Report a Problem"', f"""    table.insert(lines, {{ name = "Leonida Collectibles", fixed = true, icon = "book", value = "{OURS}", hint = "The version of this mod. Newer ones are at github.com/GiggleX/LeonidaCollectibles/releases, and update.bat gets them." }})
""" + """    table.insert(lines, { name = "Based on Save Garage", fixed = true, icon = "book", value = "",
        hint = "Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). A modified version, not the official one, and not made, checked or supported by NotHGM." })
    table.insert(lines, { name = "Based on CompletionistVI", fixed = true, icon = "book", value = "", hint = "The menu and most lists: CompletionistVI by bigFloofster (MIT). Everyone else is in CREDITS.md. No warranty; you may share it under the GPL-3.0." })
    table.insert(lines, { name = "Report a Problem\""""),
# the menu's rows
("""        parts.sorts, parts.how, parts.tops = { "name" }, "name", 1
        parts.missed.rows(open_cat, filter, list)
""", """        parts.sorts, parts.how, parts.tops = { "name" }, "name", if open_cat.bare then 0 else 1
        if open_cat.bare then
            parts.pages.rows(list, parts.page_icons)
        elseif open_cat.wear ~= nil then
            parts.clothes.rows(open_cat, filter, list)
        else
            parts.missed.rows(open_cat, filter, list)
        end
"""),
('-- PS5 has no game notices for us, so', 'parts.page_icons = PAGE_ICONS\n\n-- PS5 has no game notices for us, so'),
('if open_cat ~= nil and open_cat.fixed and parts.asking == nil then', 'if open_cat ~= nil and open_cat.fixed and open_cat.wear == nil and not open_cat.bare and parts.asking == nil then'),
('    return { label = fold(s.name), value = where(s), icon = if going(s)', '    return { label = fold(s.name), value = (if own.shop and own.count ~= "" then own.count .. "   " else "") .. where(s), icon = if going(s)'),
# only the pages that are shown can be turned to
('    page_i, line_i, top_row = (to - 1) % #PAGES + 1, 1, 1\n', """    if to > parts.pages.n and hidden then -- a line that leads to a hidden page still does
        page_i, line_i, top_row = to, 1, 1
    else
        page_i, line_i, top_row = (to - 1) % parts.pages.n + 1, 1, 1
    end
"""),
('function parts.turn(to: number)\n', """-- What was picked for the pages: the same page stays open, wherever it is now.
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
"""),
('                    parts.turn(i)\n', '                    parts.turn(i, true)\n'),
("""    if parts.at == "line" then
        local line = lines[line_i]
""", """    if open_cat ~= nil and open_cat.bare and parts.at == "spot" then -- the pages: shown or not, and where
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
"""),
# a store and a piece of clothing are the game's to tick
("""    elseif s ~= nil and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
""", """    elseif s ~= nil and ((s :: any).shop or (s :: any).garment) and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
        UI.notify(L("The game keeps this itself: it is ticked once you own it."), { title = fold(s.name) })
    elseif s ~= nil and (Input.pressed("alt") or (s.nowhere and Input.pressed("accept"))) then
"""),
("""    if s ~= nil and s.nowhere then
        hints({""", """    if cat.bare and s ~= nil then
        hints({ { "accept", if parts.pages.is_off((s :: any).page) then "Show" else "Hide" }, { "left", "Up" }, { "right", "Down" }, { "extra", "Reset" }, { "back", "Back" } })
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
        hints({"""),
('    if action == "left" then -- an arrow: the same on keys and pads\n        LOOK.icon("back", x, y + 3, 18, C.accent)\n', '    if action == "left" or action == "right" then -- an arrow: the same on keys and pads\n        LOOK.icon(if action == "left" then "back" else "forth", x, y + 3, 18, C.accent)\n'),

("""    local step_w = (to - from) / #PAGES
    for i = 1, #PAGES do
        local x, on = from + (i - 1) * step_w, i == page_i
        if on then
            LOOK.pill(x + 2, ty, step_w - 4, 34, C.accent)
        end
        LOOK.icon(PAGE_ICONS[PAGES[i].name], x + step_w / 2 - 12, ty + 5, 24, if on then C.ink else C.soft)
    end
""", """    local n = parts.pages.n
    local step_w = (to - from) / n
    for i = 1, n do
        local x, on = from + (i - 1) * step_w, i == page_i
        if on then
            LOOK.pill(x + 2, ty, step_w - 4, 34, C.accent)
        end
        LOOK.icon(PAGE_ICONS[PAGES[i].name], x + step_w / 2 - 12, ty + 5, 24, if on then C.ink else C.soft)
    end
"""),
# the map
('elseif string.sub(s.key, 1, 5) == "list-" and s.view ~= 2 and not s.cat.areas then', 'elseif string.sub(s.key, 1, 5) == "list-" and s.view ~= 2 and not s.cat.areas and not s.cat.shop then -- stores are on the minimap already'),
('                if page ~= PAGES[1] and line.cat', '                if page ~= next_page and line.cat'),
('        parts.safe("loading", parts.loading, dt)\n    end\n', """        parts.safe("loading", parts.loading, dt)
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
"""),
('local check, shade_check = 0, 0\n', """-- Every page is there now: the order and the hidden ones that were picked.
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

local check, shade_check = 0, 0
"""),
('{ title = "Collectibles" })', '{ title = "Leonida Collectibles" })'),
('report: CompletionistVI %s', f'report: Leonida Collectibles {OURS} (CompletionistVI %s)'),
])
main = main.replace('title = "CompletionistVI"', 'title = "Leonida Collectibles"').replace('else "CompletionistVI" })', 'else "Leonida Collectibles" })')
main = once(main, '    parts.clothes.reset()\n', '    parts.sets.reset()\n    parts.clothes.reset()\n')
# What the game counted before the mod was there, and can't be told apart: said at the foot of the menu.
main = once(main, '-- line.part: 0 to 1 for the bar. line.value', '''function parts.untold(l: any, cat: any, n: number?)
    l.own_hint = l.own_hint or l.hint
    local more = 0
    if not cat.waiting and (cat.seen or n) ~= nil then
        more = cat.seen or n
        for _, s in ipairs(cat.spots) do
            more -= if found[s.id] then 1 else 0
        end
    end
    l.hint = if more >= 1 then F("%d more were found before, and the game doesn't say which ones. Tick those by hand.", more) else l.own_hint
end

-- line.part: 0 to 1 for the bar. line.value''')
main = once(main, "    l.done = part >= 0.9999\n    if n == nil or of == nil then\n", "    l.done = part >= 0.9999\n    if l.cat == \"flamingo\" or l.cat == \"standout\" then\n        parts.untold(l, cat, n)\n    end\n    if n == nil or of == nil then\n")
# The Standout page's own count: the vehicles you have studied without the base models. The game's "kits collected" can be lower.
main = once(main, 'function parts.untold(l: any, cat: any, n: number?)\n', '''function parts.studied(): number?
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
''')
main = once(main, 'local n = if l.stat ~= nil then stat(l.stat[1], l.stat[2], l.stat[3]) else nil\n', 'local n = if l.stat ~= nil then stat(l.stat[1], l.stat[2], l.stat[3]) else nil\n    if l.cat == "standout" then\n        n = parts.studied() or n\n    end\n')
# "Exploration" is shown as "100% Checklist" and "Extras" as "Exploration" (leonidacollectibles_pages)
main = once(main, 'capitals(L(PAGES[page_i].name))', 'capitals(L(parts.pages.title(PAGES[page_i].name)))')
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True
import more_lists, more_pages, wide_menu, shortcuts, mouse_side, vaults, buttons, from_before, columns, settings, findings, keys, manual, legend
main = legend.main_script(manual.main_script(keys.main_script(findings.main_script(settings.main_script(columns.main_script(from_before.main_script(buttons.main_script(vaults.main_script(mouse_side.main_script(shortcuts.main_script(wide_menu.main_script(more_pages.main_script(main, once), once), once), once), once), once), once), once), once), once), once), once), once)
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True
import fewer_locals, after_25, after_26, stages, split, pack, pads, layer, options
main = pads.main_script(pack.main_script(after_26.main_script(after_25.main_script(main, once), once), once), once)
main, part = split.menu(layer.main_script(stages.main_script(findings.tabs(fewer_locals.fewer(main))), once))   # last: nothing may change the main script after this
T(out / 'leonidacollectibles.luau', options.main_script(main, once)); T(out / 'lib/leonidacollectibles_menu.luau', options.menu(part, once))
p = out / 'lib/leonidacollectibles_lines.luau'; T(p, more_pages.lines(p.read_text(encoding='utf-8'), once))
for f in ('lines', 'trophies'): p = out / f'lib/leonidacollectibles_{f}.luau'; T(p, getattr(vaults, f)(p.read_text(encoding='utf-8'), once))
p = out / 'lib/leonidacollectibles_data.luau'; T(p, more_lists.data(vaults.data(p.read_text(encoding='utf-8'))))
p = out / 'lib/leonidacollectibles_activities.luau'; T(p, more_lists.activities(p.read_text(encoding='utf-8')))
p = out / 'lib/leonidacollectibles_search.luau'; T(p, columns.search_file(p.read_text(encoding='utf-8'), once))
for f in ('trophies', 'sort'): p = out / f'lib/leonidacollectibles_{f}.luau'; T(p, getattr(more_pages, f)(p.read_text(encoding='utf-8'), once))
import late
for f in ('sort', 'trophies', 'search', 'lines'): p = out / f'lib/leonidacollectibles_{f}.luau'; T(p, getattr(late, f)(p.read_text(encoding='utf-8'), once))
p = out / 'lib/leonidacollectibles_search.luau'; T(p, options.search_file(p.read_text(encoding='utf-8'), once))
p = out / 'lib/leonidacollectibles_sort.luau'; T(p, options.sort(p.read_text(encoding='utf-8'), once))
for f in ('lines', 'lang_de', 'lang_es', 'lang_pt', 'lang_ro'):   # nearly all of them have a place now
    p = out / f'lib/leonidacollectibles_{f}.luau'; x = p.read_text(encoding='utf-8')
    lines = x.split('\n'); hits = [i for i, l in enumerate(lines) if 'Special versions out in the world. 28 of them have a known place.' in l]; assert len(hits) == 1, f
    l = lines[hits[0]].replace('Special versions out in the world. 28 of them have a known place.', 'Special versions out in the world.')
    assert l.count('of = 280') <= 1; l = l.replace('of = 280', 'of = 281')   # as many as the game's own Standout page lists
    if f != 'lines':
        a, b = l.split('"] = "'); l = a + '"] = "' + b[:b.index('. ') + 1] + '",'
    lines[hits[0]] = l; T(p, '\n'.join(lines))

BEFORE = {
    'de': '%d weitere wurden vorher gefunden, und das Spiel sagt nicht, welche. Hake sie von Hand ab.',
    'es': 'Otros %d se encontraron antes, y el juego no dice cuáles. Márcalos a mano.',
    'pt': 'Mais %d foram encontrados antes, e o jogo não diz quais. Marque-os à mão.',
    'ro': 'Încă %d au fost găsite înainte, iar jocul nu spune care. Bifează-le manual.'}
CHECKLIST = {'de': '100%-Checkliste', 'es': 'Lista del 100%', 'pt': 'Lista dos 100%', 'ro': 'Lista pentru 100%'}
for f, sure in (('lists', 1), ('lang_de', 2), ('lang_es', 1), ('lang_pt', 2), ('lang_ro', 1)):   # the page they mean is called Exploration now
    p = out / f'lib/leonidacollectibles_{f}.luau'; x = p.read_text(encoding='utf-8'); assert x.count('on the Extras page.') == sure, f
    x = x.replace('on the Extras page.', 'on the Nature & Sea page.')
    if f[:5] == 'lang_':
        new = dict(de='Natur & Meer', es='Naturaleza y mar', pt='Natureza e mar', ro='Natură și mare')[f[5:]]
        x = re.sub(r'(auf der Seite|en la página|na página|pe pagina) Extras?\.', lambda m: f'{m[1]} {new}.', x)
        x = once(x, '["Exploration"] =', f'["%d more were found before, and the game doesn\'t say which ones. Tick those by hand."] = "{BEFORE[f[5:]]}",\n    ["Exploration"] =')
        x = once(x, '["Exploration"] =', f'["100% Checklist"] = "{CHECKLIST[f[5:]]}", ["Exploration"] =')
        x = x.replace('Análise de crédito', 'Credit Check').replace('Spin On This', 'Spin on This')   # by the name the spoiler guard knows
        have = set(re.findall(r'\["((?:[^"\\]|\\.)*)"\] = ', x)); new = []
        for row in (Path(__file__).resolve().parent / 'new_words.tsv').read_text(encoding='utf-8').splitlines()[1:]:   # the texts of 1.1
            w = row.split('\t'); assert len(w) == 5 and all(re.findall('%[ds]', v) == re.findall('%[ds]', w[0]) for v in w), row
            if w[0] not in have: new.append(f'    ["{w[0]}"] = "{w[dict(de=1, es=2, pt=3, ro=4)[f[5:]]]}",')
        x = once(x, '\nreturn {\n', '\nreturn {\n' + '\n'.join(new) + '\n')
    T(p, x)

p = out / 'lib/leonidacollectibles_look.luau'   # green: what 100% needs, gold: everything. The same in every theme, darker on paper.
T(p, once(p.read_text(encoding='utf-8'), '    C.fold = ', '    local light = C.panel[1] > 128\n    C.green, C.gold = if light then { 29, 122, 62, 1 } else { 95, 211, 138, 1 }, if light then { 143, 92, 0, 1 } else { 255, 206, 84, 1 }\n    C.fold = '))
T(p, once(p.read_text(encoding='utf-8'), '    cells[name] = i - 1\nend\n', '    cells[name] = i - 1\nend\ncells.vault, cells.videogame, cells.challenge, cells.drivethru = cells.safe, cells.arcade, cells.activities, cells.stickup -- the same pictures\n'))

pins = change(src / 'lib/leonidacollectibles_pins.luau', [
('local pins = {}\n', 'local pins = { live = {}, names = {}, trouble = nil } -- live: what is on the map, by pin, for the hover cards; names: of the lists\n'
 'local mode, row, sprites, colours = "story", nil, {}, {} -- the rows of the map they show in; our own row; icons made so far; a colour for each list\n'
 'local groups: { [string]: number } = {} -- the groups in our own row\n'
 'local words: { [string]: number }, quiet: { [string]: boolean }, claimed = {}, {}, 0 -- the text of each name on the map, and which are blank now\nlocal blanks = 0\n'
 'local looks: { [string]: any }, up: { [string]: boolean } = {}, {} -- how each style was made, and whether the game has it: without it, its pins do not show\n'),
('local FULL = 7168', 'local FULL = 13312'),
('(8 MB for a script', '(16 MB for a script'),
('say_once("no map icons of our own", why or sprite)\n', 'say_once("no map icons of our own", why or sprite)\n        pins.trouble = "icons"\n'),
('function pins.picture(icon: string, found: boolean): string\n    local look = if found then LOOKS.found else LOOKS.to_find\n',
 'function pins.picture(icon: string, found: boolean, colour: { number }?): string\n    local look: any = if found then LOOKS.found elseif colour ~= nil then { pin = colour, ink = LOOKS.to_find.ink } else LOOKS.to_find\n'),
('local function style_of(list: string', """-- Our own row on the map, with a group for each list: with hundreds of pins straight in the row, the game kept putting
-- its own list back and the map flickered. Nil: only in the Story row.
local function group_of(list: string): number?
    if mode == "story" or row == false then
        return nil
    end
    if row == nil then
        local got, id, no = pcall(pins.api.row, "collectibles", { label = "Collectibles", image = "leonidacollectibles_game/row.png", glyph = true })
        row = if got and type(id) == "number" then id else false
        if row == false then
            say_once("no row of our own on the map", no or id)
            return nil
        end
    end
    if groups[list] == nil then
        local got, id, no = pcall(pins.api.row, "collectibles_" .. list, { label = pins.names[list] or list, parent = row })
        if not got or type(id) ~= "number" then
            say_once("no group of our own on the map", no or id)
            return row
        end
        groups[list] = id
    end
    return groups[list]
end

local function style_of(list: string"""),
('    local ok, sprite, why = pcall(pins.api.sprite, name, { rgba = pins.picture(ICONS[list], found), width = SIZE, height = SIZE })\n',
 '    local colour = if found then LOOKS.found.pin else colours[list] or LOOKS.to_find.pin\n'
 '    local ok, sprite, why = true, sprites[name], nil\n    if sprite == nil then\n        ok, sprite, why = pcall(pins.api.sprite, name, { rgba = pins.picture(ICONS[list], found, colours[list]), width = SIZE, height = SIZE })\n    end\n'),
('    local ok2, style, why2 = pcall(pins.api.style, name, { parent = AREA_STYLE, sprite = sprite, sprite_color = 0xFFFFFF })',
 """    sprites[name] = sprite
    -- A style shows where its parent does: the search area is in the Story row. Without a parent, only in our own row.
    -- The plate around the icon has the parent's colour, purple, unless the style has one of its own.
    local group = group_of(list)
    local how = { parent = if mode ~= "own" or group == nil then AREA_STYLE else nil, sprite = sprite, sprite_color = 0xFFFFFF,
        frame_color = colour[1] * 65536 + colour[2] * 256 + colour[3], category = group }
    local ok2, style, why2 = pcall(pins.api.style, name, how)
    if not ok2 or type(style) ~= "number" then
        pins.trouble = "styles"
    end"""),
('    styles[name], refused[name] = style, nil\n', '    styles[name], refused[name] = style, nil\n    looks[name], up[name] = how, true\n'),
('    style = GameUI.map.style,\n', '    style = GameUI.map.style,\n    remove_style = GameUI.map.remove_style,\n    text_set = function(key: number, text: string): any\n        return (vise :: any).gameui.text_set(key, text)\n    end,\n    row = GameUI.map.row,\n    remove_row = GameUI.map.remove_row,\n'),
('-- Do found pins of this list', """-- Where they show: "story", "both" or "own". The styles are made again, and the pins have to be drawn again.
function pins.rows(to: string)
    if to == mode then
        return
    end
    mode = to
    table.clear(styles)
    table.clear(looks)
    table.clear(refused)
    if to == "story" and row ~= nil then
        for list in pairs(groups) do
            pcall(pins.api.remove_row, "collectibles_" .. list)
        end
        table.clear(groups)
        pcall(pins.api.remove_row, "collectibles")
        row = nil
    end
end

-- The text of a name, under a number of our own: VISE lets its words change while the map is open. Nil: it has no room.
function pins.word(name: string): number?
    if words[name] == nil and not refused.words then
        for _ = 1, 3 do -- a number may be the game's own
            claimed += 1
            local ok, got, why = pcall(pins.api.text_set, 0x6C430000 + claimed, name)
            if ok and got == true then
                words[name] = 0x6C430000 + claimed
                return words[name]
            end
            say_once("a name that can not be hidden", why or got)
        end
        refused.words = true
    end
    return words[name]
end

-- These names are blank on the map, all others are not: where a card shows, the game's own text would be under it.
function pins.quiet(now: { [string]: boolean })
    for name in pairs(quiet) do
        if not now[name] then
            local ok, got, why = pcall(pins.api.text_set, words[name], name)
            quiet[name] = nil
            if not ok or got ~= true then
                say_once("a name stays hidden", why or got)
            end
        end
    end
    for name in pairs(now) do
        if words[name] ~= nil and not quiet[name] then
            -- The game keeps its empty box: no text at all (text_clear) and only a mark ("~s~") did not take it away either.
            -- It may only place that box anew when the text is another one, so the next name gets one space more (up to three).
            blanks = blanks % 3 + 1
            local ok, got, why = pcall(pins.api.text_set, words[name], string.rep(" ", blanks))
            if ok and got == true then
                quiet[name] = true
            else
                say_once("a name can not be hidden now", why or got)
            end
        end
    end
end

-- Hides or shows all pins at once: a pin whose style is taken away does not show, and shows again when it is back.
-- True when the game took it.
function pins.show(on: boolean): boolean
    local all = true
    for name, how in pairs(looks) do
        if up[name] ~= on then
            local ok, got, why = pcall(if on then pins.api.style else pins.api.remove_style, name, if on then how else nil)
            if ok and got ~= nil and got ~= false then
                up[name] = on
            else
                all = false
                say_once(if on then "a hidden icon stays hidden" else "an icon can not be hidden now", why or got)
            end
        end
    end
    return all
end

-- The colour of a list's icons. Its pins have to be drawn again.
function pins.colour(list: string, rgb: { number })
    if colours[list] ~= rgb then
        colours[list] = rgb
        local name = "leonidacollectibles_" .. list
        styles[name], sprites[name], refused[name], looks[name] = nil, nil, nil, nil
    end
end

-- Do found pins of this list"""),
('x: number, y: number, z: number, r: number): number?\n    local function area', 'x: number, y: number, z: number, r: number, about: any): number?\n    local function area'),
('    local id = if style ~= nil then area(style) else nil\n    if id == nil then\n        id = area(AREA_STYLE)\n    end\n    if id == nil then\n        return nil\n    end\n',
 '    local id = nil\n    local kind = "leonidacollectibles_" .. list .. (if found then "_found" else "")\n    if style ~= nil and up[kind] == false then -- hidden: the game takes no pin of it\n        local ok = pcall(pins.api.style, kind, looks[kind])\n        up[kind] = ok\n    end\n    if style ~= nil and (mode ~= "own" or not row) then\n        id = area(style)\n    elseif style ~= nil then -- without the search area as its parent it is a plain marker\n        id = GameUI.map.blip({ x = x, y = y, z = z }, { style = style })\n    end\n    if id == nil then\n        id = area(AREA_STYLE)\n    end\n    if id == nil then\n        return nil\n    end\n    pins.live[id] = about\n    about.words = nil\n'),
('    local ok, key, why = pcall(pins.api.text, name)\n', '    local own = pins.word(name)\n    if own ~= nil then\n        about.words = name\n        pcall(vise.native.call, "MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, own)\n        return id\n    end\n    local ok, key, why = pcall(pins.api.text, name)\n'),
('x, y, z, if found then 1 else r, false)', 'x, y, z, if found then 1 else math.max(r, 1), false)'),  # 1: too small to see, only the icon
('function pins.remove(id: number)\n', 'function pins.remove(id: number)\n    pins.live[id] = nil\n'),
])
T(out / 'lib/leonidacollectibles_pins.luau', options.pins(pins, once))
T(out / 'lib/leonidacollectibles_box.luau', change(src / 'lib/leonidacollectibles_box.luau', [('-- where: "top",', '-- Is this no time to show anything?\nfunction box.is_hidden(): boolean\n    return hidden ~= nil\nend\n\n-- where: "top",')]))
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True
import more_icons; more_icons.add(out / 'lib')
for f in pads.WORDS: p = out / f'lib/leonidacollectibles_lang_{f}.luau'; T(p, layer.words(pads.words(p.read_text(encoding='utf-8'), f, once), f, once))
print('made', len(list(out.rglob('*.luau'))), 'scripts')
