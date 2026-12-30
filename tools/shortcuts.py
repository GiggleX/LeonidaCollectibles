"""For build_mod.py: the shortcuts with their clashes (leonidacollectibles_binds), the language of the game, and quicker finds (leonidacollectibles_near)."""
SETTINGS = '''    { id = "icons_pad", name = "Collectibles on Map: Controller", start = "sticks", hint = "Hides and shows your lists while the map is open. The game's own icons stay.",
        choices = { { "sticks", "L3 + R3" }, { "LS", "LS" }, { "RS", "RS" }, { "off", "Off" } } },
    { id = "extra_key", name = "Nearest", start = "F", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "extra_pad", name = "Nearest", start = "Y", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "alt_key", name = "Mark as found", start = "SPACE", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "alt_pad", name = "Mark as found", start = "X", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "map_key", name = "List on map", start = "M", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "map_list_pad", name = "List on map", start = "LT", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "show_key", name = "To find / Found / All", start = "V", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "show_pad", name = "To find / Found / All", start = "View", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "sets_key", name = "By set, categories and sorting", start = "G", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "sets_pad", name = "By set, categories and sorting", start = "RS", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "next_key", name = "Next place", start = "N", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "next_pad", name = "Next place", start = "RS", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "reveal_key", name = "Reveal a mission", start = "R", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "reveal_pad", name = "Reveal a mission", start = "RS", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "code_key", name = "Show the code", start = "C", hint = "The key for this in the menu.", choices = parts.menu_choices.key },
    { id = "code_pad", name = "Show the code", start = "LS", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad },
    { id = "teleport_key", name = "Teleport", start = "T", hint = "The key for this in the menu.", choices = parts.menu_choices.key, spoils = true },
    { id = "teleport_pad", name = "Teleport", start = "RT", hint = "The controller button for this in the menu.", choices = parts.menu_choices.pad, spoils = true },
'''
MENU_KEYS = '''-- The keys and buttons of the actions in the menu, as picked in the settings.
parts.ps_names = {}
function parts.pad_name(name: string): string
    if glyphs_now ~= "ps" then
        return name
    elseif parts.ps_names[name] ~= nil then
        return parts.ps_names[name]
    end
    return (({ X = "Square", Y = "Triangle", LT = "L2", RT = "R2", View = "Share", LS = "L3", RS = "R3" }) :: any)[name] or name
end
function parts.use_keys()
    for action, ids in pairs(parts.binds.menu) do
        local key, button = parts.binds.live[ids[1]], parts.binds.live[ids[2]]
        Input.bind(action, if key == "off" then {} else { key }, {}, if key == "off" then "-" elseif key == "SPACE" then "Space" else key, if button == "off" then "-" else parts.pad_name(button))
        if parts.menu_keys ~= nil then
            parts.menu_keys[action] = if key ~= "off" then key else nil
        end
    end
end
function parts.icons_button(): string -- what hides and shows the lists on the open map
    local live = parts.binds.live
    return if Input.device() == "pad" and live.icons_pad ~= "off" then (parts.binds.text("icons_pad")) else live.icons_key
end
parts.use_keys()
'''
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('counts = require("leonidacollectibles_counts"),', 'counts = require("leonidacollectibles_counts"), binds = require("leonidacollectibles_binds"), near = require("leonidacollectibles_near"), needs = require("leonidacollectibles_jobs"),')
    put('local SETTINGS: { any } = {\n', '''parts.menu_choices = { key = { { "F", "F" }, { "SPACE", "Space" }, { "G", "G" }, { "M", "M" }, { "V", "V" }, { "N", "N" }, { "R", "R" }, { "C", "C" }, { "T", "T" }, { "X", "X" }, { "Z", "Z" }, { "B", "B" }, { "K", "K" }, { "L", "L" }, { "off", "Off" } }, pad = { { "X", "X" }, { "Y", "Y" }, { "LT", "LT" }, { "RT", "RT" }, { "View", "View" }, { "LS", "LS" }, { "RS", "RS" }, { "off", "Off" } } }
local SETTINGS: { any } = {
''')
    # language
    put('{ id = "lang", name = "Language", start = "en", hint = "The language of this menu. Names from the game stay in English.",\n        choices = { { "en", "English" },',
        '{ id = "lang", name = "Language", start = "auto", hint = "The language of this menu. Names are the game\'s own, if it has this language and its files could be read. Otherwise many stay in English. They change with the next start of the game.",\n        choices = { { "auto", "Automatic (game language)" }, { "en", "English" },')
    put('local function choice(s: any): number\n', '''-- The language of the menu. auto: the game's, if there are texts in it, else English.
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
''')
    put('use_language(set.lang)\nLOOK.use(set.theme)', 'use_language(if set.lang ~= "auto" then set.lang else "en") -- the game is asked on the first ticks\nLOOK.use(set.theme)')
    put('        use_language(set.lang)\n    end\n    if s.id == "glyphs"', '        use_language(parts.language())\n        parts.new_words = true\n    end\n    if s.id == "glyphs"')
    put('    if vise.native.available() then\n        parts.work()\n', '    if vise.native.available() then\n        parts.find_language()\n        parts.work()\n')
    # shortcuts
    a = x.index('-- The keys on the open map: one for one thing.\nfunction parts.same_key'); b = x.index('use_language(if set.lang ~= "auto"')
    x = x[:a] + x[b:]
    put('    repeat\n        set[s.id] = s.choices[(choice(s) - 1 + by) % #s.choices + 1][1]\n    until not parts.clash(s.id)\n', '    set[s.id] = s.choices[(choice(s) - 1 + by) % #s.choices + 1][1]\n    parts.binds.refresh()\n    parts.use_keys()\n')
    put('-- Data ------------------------------------------------------------------------\n', 'parts.binds.use({ set = set, settings = SETTINGS, change = change })\n' + MENU_KEYS + '\n-- Data ------------------------------------------------------------------------\n')
    put('        l.value, l.hint = c[2], c[3] or l.set.hint\n', '''        local by = parts.binds.taken(l.set.id)
        l.value, l.hint = c[2], if by ~= nil then F("Already used by \\"%s\\". This one stays off until you pick another.", L(by)) else c[3] or l.set.hint
''')
    put('local cards = set.hover_pad ~= "off" and set.hover_pad ~= set.pad and set.hover_pad ~= set.near_pad and not down and both(set.hover_pad, false)', 'local live = parts.binds.live\n    local cards = live.hover_pad ~= "off" and not down and both(live.hover_pad, false)')
    put('UI.notify(if set.hover then "Hover cards on the map are on." else "Hover cards on the map are off."', 'UI.notify(L(if set.hover then "Hover cards on the map are on." else "Hover cards on the map are off.")')
    put('local closest = set.near_pad ~= "off" and not down and both(set.near_pad, false)\n    if set.near_pad ~= "off" and set.near_pad ~= "sticks" then', 'local closest = live.near_pad ~= "off" and not down and both(live.near_pad, false)\n    if live.near_pad ~= "off" and live.near_pad ~= "sticks" then')
    put('local pair = PADS[set.near_pad]\n        if not state', 'local pair = PADS[live.near_pad]\n        if not state')
    put('for _, id in ipairs({ set.pad, set.near_pad }) do', 'for _, id in ipairs({ set.pad, live.near_pad }) do')
    put('if driving and PADS[set.near_pad][2] ==', 'if driving and PADS[live.near_pad][2] ==')
    put('if not PS5 and set.near_key ~= "off" and Input.combo("leonidacollectibles-near-" .. set.near_key, set.near_key, nil)', 'if not PS5 and parts.binds.live.near_key ~= "off" and Input.combo("leonidacollectibles-near-" .. parts.binds.live.near_key, parts.binds.live.near_key, nil)')
    put('text ..= if set.icons_key ~= "off" then " They are hidden now: press " .. set.icons_key .. " on the open map." else " They are hidden now, see the settings."',
        'text ..= " " .. (if parts.icons_button() ~= "off" then F("They are hidden now: press %s on the open map.", parts.icons_button()) else L("They are hidden now, see the settings."))')
    put('text = "Ready. No list is switched on for the map."', 'text = L("Ready. No list is switched on for the map.")')
    put('if Input.device() == "pad" then "R3 + D-pad down" else set.key', 'if Input.device() == "pad" then L((parts.binds.text("pad"))) else set.key')
    put('icons_key = true, hover = true, hover_key = true, mark_key = true, hover_pad = true, map_pad = true,', 'hover = true,')
    put('    local lines, map = {}, {\n', '    local lines, keys, map = {}, {}, {\n')
    put('table.insert(if on_map_page[s.id] then map else lines, {', 'table.insert(if s.spoils and set.teleport ~= true then {} elseif parts.binds.own(s.id) then keys elseif on_map_page[s.id] then map else lines, {')
    put('{ "Map", "map", "What shows on the game\'s map, and its keys.", map } }', '{ "Map", "map", "What shows on the game\'s map.", map }, { "Keybinds", "gear", "The shortcuts of this mod, for keyboard and controller.", keys } }')
    put('    table.insert(PAGES, { name = "Settings", lines = lines })\n', '''    for i, l in ipairs(lines) do
        if l.set ~= nil and l.set.id == "lang" then -- the first one
            table.insert(lines, 1, table.remove(lines, i))
            break
        end
    end
    table.insert(PAGES, { name = "Settings", lines = lines, binds = true } :: any)
''')
    # the wide menu and the cards
    put('        end, gangs = function(): number\n', '''        end, binds = parts.binds, pad_name = parts.pad_name, others = function(s: any): any
            return parts.near.others(s, 9)
        end, here = function(): (number?, number?)
            if not share.has_pos then
                return nil, nil
            end
            return share.px, share.py
        end, close = function(cat: any, again: any): (any, any, any) -- what is close by in a list that is open
            if cat ~= near_cat then
                return parts.near.close(cat, 9, distance), nil, true
            end
            local best, around, done = parts.near.around(parts.extras.skip or {}, distance, vague, again)
            if not done then
                return best, around, false
            end
            local out = {}
            for n = 1, math.min(12, #around) do
                local c = around[n].cat
                out[n] = { name = L(c.short or c.name), icon = c.id, tint = parts.colours.rgb[set["colour_" .. c.id]], n = around[n].n }
            end
            return best, out
        end, version = function(): number
            return parts.version
        end, gangs = function(): number
''')
    put('key = function(): string\n            return Input.name("alt")\n', 'key = function(): string -- between two `: the wide menu draws the button itself\n            return if Input.device() == "pad" then "`" .. Input.name("alt") .. "`" else Input.name("alt")\n')
    put('parts.with = { set = set, found = found,', '''-- Both counts of the list an entry is in, for its card: the numbers of the menu. A trading card shows its set instead.
parts.card_lines = {} :: { [string]: any }
function parts.card_count(s: any): any
    local cat = s.cat
    if cat == nil or cat.missions and set.story ~= true then
        return nil
    end
    local of_set, n, all = parts.folds.count(s, found)
    if of_set ~= nil then
        return { name = L(of_set), gold = { text = n .. "/" .. all, part = n / all } }
    end
    if parts.card_lines[cat.id] == nil then
        parts.card_lines[cat.id] = false
        for _, page in ipairs(PAGES) do
            for _, l: any in ipairs(page.lines) do
                if l.cat == cat.id and l.set == nil and not l.kind and not parts.card_lines[cat.id] then
                    parts.card_lines[cat.id] = l
                end
            end
        end
    end
    local l = parts.card_lines[cat.id]
    if not l or l.gold == nil then
        return nil
    end
    parts.whole.line(l) -- with what was ticked on the map just now
    local out: any = { name = L(l.name) }
    for _, which in ipairs({ "green", "gold" }) do
        if l[which] ~= nil and l[which].known then
            out[which] = { text = parts.wide.short(l, l[which]), part = l[which].part }
        end
    end
    return if out.gold ~= nil then out else nil
end
parts.needs.use({ lists = by_id, found = found, L = L, F = F, language = parts.language, stat = function(base: number, owner: number, slot: number): number
    return parts.mark_value({ base, slot, owner })
end, flags = function(place: number): number?
    local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", place)
    return if ok and type(flags) == "number" then flags else nil
end })
parts.with = { needs = parts.needs.of, set = set, keys = parts.binds.live, L = L, C = parts.wide.colours, icon = parts.wide.icon, facts = parts.wide.facts, clothes = parts.clothes.info, count = parts.card_count, pad = function(): boolean
    return Input.device() == "pad"
end, button = function(x: number, y: number, h: number, k: number): number
    return parts.wide.button(parts.pad_name((parts.binds.text("map_pad"))), x, y, h, k)
end, icons_name = function(): string?
    return parts.icons_button()
end, found = found,''')
    put('pins = PINS.live, L = L, where = where,', 'pins = PINS.live, where = where,')
    put('parts.cars.use({ set = set,', 'parts.cars.use({ lang = parts.language, set = set,')
    # quicker finds
    put('        found[id] = if on then true else nil\n        ticked[id] = found[id]\n', '        found[id] = if on then true else nil\n        ticked[id] = found[id]\n        parts.version += 1\n')
    put('local function set_found(s: Spot, on: boolean)\n', 'parts.version = 0 -- goes up with each tick by hand\nlocal function set_found(s: Spot, on: boolean)\n')
    put('local function sync_next(after: any)\n', '''function parts.sync_list(cat: any)
    if cat.marked then
        parts.sync_marks(cat)
    elseif cat.keyed then
        cat.fresh, cat.fresh_near = cat.fresh_near == true, nil -- found by its own code since the last count: not "one more"
        sync_keyed(cat)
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
    if cat.marked then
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
''')
    a = x.index('    if cat.marked then\n        parts.sync_marks(cat)\n    elseif cat.keyed then\n        cat.fresh = false\n'); b = x.index('    recount()\n', a)
    x = x[:a] + '    parts.sync_list(cat)\n' + x[b:]
    put('function parts.after_marks()\n', '''-- Found since the last look: off the map now, not with the next look every 5 seconds.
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
parts.near.use({ lists = synced, all = cats, found = found, spots = parts.sync_some, list = parts.sync_list, at = function(): (number?, number?)
    if not has_pos then
        return nil, nil
    end
    return px, py
end, done = function()
    parts.count_due, parts.count_step = true, nil -- counting goes over every entry there is: on the next tick, not on top of the look itself
end })
parts.near_check = 0.25 -- between two of the other looks

function parts.after_marks()
''')
    put('    check += dt\n    parts.time += math.min(dt, 0.25)\n', '''    parts.near_check += dt
    if parts.near_check >= 0.5 then
        parts.near_check = 0
        if parts.load.done == true then
            parts.safe("near", parts.near.tick)
        end
    end
    check += dt
    parts.time += math.min(dt, 0.25)
''')
    put('elseif here ~= nil then here.cat else nil)\n    go_on()\n', 'elseif here ~= nil then here.cat else nil)\n    parts.clear_found()\n    go_on()\n')
    # every action of the menu has settings of its own
    put('    { id = "size", name = "Circle Size"', SETTINGS + '    { id = "size", name = "Circle Size"')
    a = x.index('    { id = "map_pad", name = "Controller Y on the Map"'); b = x.index('\n', x.index('choices = ', a)) + 1
    x = x[:a] + '''    { id = "map_pad", name = "Tick on the Map: Controller", start = true, hint = "On the open map: press it to tick what the card shows, press again to confirm. Hold it: hover cards on and off.",
        choices = { { true, "Y" }, { "X", "X" }, { "LS", "LS" }, { "RS", "RS" }, { false, "Off" } } },
''' + x[b:]
    put('            Input.bind(action, nil, nil, nil, name)\n        end\n    end\nend\nuse_glyphs()\n', '            Input.bind(action, nil, nil, nil, name)\n        end\n        if parts.use_keys ~= nil then\n            parts.use_keys()\n        end\n    end\nend\nuse_glyphs()\n')
    put('    for action, key in pairs(parts.more_keys) do\n        MENU_KEYS[action] = key\n    end\n', '    parts.menu_keys = MENU_KEYS\n    parts.use_keys()\n')
    put('        if PS5 then\n            for action, read in pairs(table.clone(readers)) do\n', '''        local real: { [string]: any } = { X = readers.alt, Y = readers.extra, LT = readers.map, RT = readers.teleport, View = readers.show, LS = readers.code, RS = readers.next }
        for action, ids in pairs(parts.binds.menu) do
            readers[action] = function(): boolean
                local button = parts.binds.live[ids[2]]
                if real[button] ~= nil and real[button]() then
                    return true
                end
                return (button == "X" or button == "Y") and vise.input.pad_is_down(button :: any) == true
            end
        end
        if PS5 then
            for action, read in pairs(table.clone(readers)) do
''')
    # all pages at once are long work: in a tick of their own, and the trophies and missables in the one after
    put('    parts.trophies.read()\n    parts.safe("missables page", parts.missed.fill)\n', '    parts.pages_rest = true\n')
    put('        bring_lists_back()\n        read_pages()\n', '        bring_lists_back()\n        parts.pages_due = true\n')
    put('    if screen.is_open then\n        read_pages()\n        if not was_open then\n            since_last()\n        end\n    end\n', '    if screen.is_open then\n        parts.pages_due, parts.pages_new = true, not was_open or parts.pages_new\n    end\n')
    put('    if check < 0.5 then\n        return\n    end\n    check = 0\n', '''    if parts.pages_due then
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
''')
    # memory: 16 MB for the whole script, and VISE only clears up on the tick (see BUILDING.md)
    # VISE stops a tick for good after 120,000 steps: the big pieces of work each get a tick of their own (tests: tools burn.sh, BUILDING.md)
    a = x.index('    parts.near_check += dt\n    if parts.near_check >= 0.5 then\n'); b = x.index('    check += dt\n    parts.time += math.min(dt, 0.25)\n', a); assert b - a < 300
    x = x[:a] + '''    parts.near_check += dt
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
''' + x[b + len('    check += dt\n    parts.time += math.min(dt, 0.25)\n'):]
    put('    parts.safe("missables", parts.follow_story)\n    near_line = nil\n', '    parts.story_due = true\n    near_line = nil\n')
    put('\nlocal function build_list()\n', '\nlocal function build_list()\n    parts.listed = true\n')
    # what a job needs, and what of it is taken (leonidacollectibles_jobs)
    put('    buffer.writeu32(id_buf, 0, vise.joaat(m[1]))\n', '    buffer.writeu32(id_buf, 0, if type(m[1]) == "number" then m[1] else vise.joaat(m[1]))\n')
    put('            s.left, s.marks_n = nil, n\n', '            s.left, s.marks_n = nil, n\n            parts.safe("job needs", parts.needs.look, s, s.marks[1], n)\n')
    put('    table.clear(parts.unsure)\n    parts.sets.reset()\n', '    table.clear(parts.unsure)\n    parts.needs.forget()\n    parts.sets.reset()\n')
    put('stats = parts.stats, revealed = revealed,', 'stats = parts.stats, needs = parts.needs, revealed = revealed,')
    # an entry is a row of six and only gets fields for what is special about it: 176 bytes in place of 304, and there are 4,300.
    # Everything that is not a field costs a step of VISE's 120,000 per tick: loops over all entries read the row itself, and rawget the rest
    a = x.index('        local spot: Spot = { cat = cat, id = s[1],'); b = x.index('dist = 0 }\n', a) + 11; row = x[a:b]; assert len(row) < 700
    for name in ('cat = cat, id = ', ' x = ', ' y = ', '            z = ', ' name = ', ' dist = '):
        assert row.count(name) == 1, name; row = row.replace(name, name[:len(name) - len(name.lstrip())] if name[0] == ' ' else '')
    x = x[:a] + row.replace('local spot: Spot = {', 'local spot: Spot = setmetatable({').replace(' }\n', ' }, its_cat) :: any\n') + x[b:]
    put('    parts.sync_list(cat)\n    recount()\n', '    parts.sync_list(cat)\n    parts.count_due, parts.count_step = true, nil -- in the next ticks: both together can be too much for one\n')
    put('local function recount()\n', '-- step: 1 to 3 for a third of it, nothing for all of it\nlocal function recount(step: number?)\n')
    a = x.index('    local all = 0\n', x.index('local function recount(step: number?)\n')); b = x.index('    parts.all_found = all', a); assert b - a < 700
    x = x[:a] + '''    -- after every find, over every entry there is: as few steps as possible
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
''' + x[b:]
    # the closest of thousands: sorting them all takes more steps than there are, so the far ones go first
    put('    parts.linked.once(list)\n    table.sort(list, function(a: Spot, b: Spot)\n', '''    if open_cat == near_cat and #list > 400 then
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
''')
    put('''                local dx, dy = s.x - px, s.y - py
                local d = dx * dx + dy * dy
                if d < best_d and not found[s.id]''', '''                local row: any = s
                local dx, dy = (row[2] or s.x) - px, (row[3] or s.y) - py
                local d = dx * dx + dy * dy
                if d < best_d and not found[s.id]''')
    put('''            if not found[s.id] and not s.nowhere then
                local dx, dy = s.x - px, s.y - py
''', '''            local row: any = s
            if not found[row[1] or s.id] and not s.nowhere then
                local dx, dy = (row[2] or s.x) - px, (row[3] or s.y) - py
''')
    put('    for i, s in ipairs(c.spots) do\n        local a = s.areas\n', '''    local ROW: any = parts.ROW or { id = 1, x = 2, y = 3, z = 4, name = 5, dist = 6 }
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
    for i, s in ipairs(c.spots) do
        local a = s.areas
''')
    put('    local ok, got = pcall(f, ...)\n    if not ok then\n        parts.off[what] = true\n', '''    local ok, got = pcall(f, ...)
    if not ok and string.find(tostring(got), "not enough memory", 1, true) ~= nil then
        if parts.short_of == nil then
            parts.short_of = what
            log(what .. ": not enough memory for a moment")
        end
        return nil -- the next tick makes room: it goes on then
    elseif not ok then
        parts.off[what] = true
''')
    a = x.index('        for field, v in pairs({ areas = a,'); b = x.index('        end\n', a) + 12; assert b - a < 700
    x = x[:a] + '''        local own: any, id = spot, s[1] -- one by one: a table made for each of 4,300 spots leaves holes between those that stay
        if a ~= nil then own.areas = a end
        if s.keys ~= nil then own.names = s.keys end
        if s.code ~= nil then own.code = s.code end
        local key = s.key or parts.linked.codes[id] or parts.codes[id]
        if key ~= nil then own.key = key end
        if s.stat ~= nil then own.stat = s.stat end
        local marks = parts.marks[id]
        if marks ~= nil then own.marks = marks end
        if s.both ~= nil then own.both = s.both end
        if s.burnt ~= nil then own.burnt = s.burnt end
        local note = s.note or parts.linked.notes[id]
        if note ~= nil then own.note = note end
''' + x[b:]
    return x
