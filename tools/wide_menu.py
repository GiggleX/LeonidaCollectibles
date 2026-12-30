"""For build_mod.py: hooks the wide menu (leonidacollectibles_wide), teleport (leonidacollectibles_teleport) and their keys into the main script."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('missions = require("leonidacollectibles_missions") }', 'missions = require("leonidacollectibles_missions"),\n    wide = require("leonidacollectibles_wide"), counts = require("leonidacollectibles_counts"), teleport = require("leonidacollectibles_teleport"), folds = require("leonidacollectibles_folds"), cars = require("leonidacollectibles_vehicles"), stats = require("leonidacollectibles_stats"), art = require("leonidacollectibles_art") }')
    # settings
    put('    { id = "go_on", name = "Auto Next Destination"', '''    { id = "sort", name = "Sort Lists", start = "near", hint = "The order of the entries in a list. By group: sets and decks, where a list has them.",
        choices = { { "near", "Closest" }, { "name", "Name" }, { "group", "Group" } } },
    { id = "teleport", name = "Teleport", start = false, choices = { { false, "Off", "No teleport anywhere in this menu." },
        { true, "On", "A key in the lists takes you to the picked entry at once. Not during missions." } } },
    { id = "go_on", name = "Auto Next Destination"''')
    put('    table.remove(SETTINGS, 3) -- no keyboard\n', '''    for i = #SETTINGS, 1, -1 do -- what the PS5 version can not do
        if SETTINGS[i].id == "teleport" then
            table.remove(SETTINGS, i)
        end
    end
    table.remove(SETTINGS, 3) -- no keyboard
''')
    # keys
    put('local PS_NAMES = { accept = "\\u{D7}", back = "O", alt = "Square", extra = "Triangle", tab_left = "L1", tab_right = "R1" }',
        '''local PS_NAMES = { accept = "\\u{D7}", back = "O", alt = "Square", extra = "Triangle", tab_left = "L1", tab_right = "R1",
    map = "L2", show = "Share", next = "R3", sets = "R3", reveal = "R3", code = "L3", teleport = "R2" }''')
    put('local XBOX_NAMES = { accept = "A", back = "B", alt = "X", extra = "Y", tab_left = "LB", tab_right = "RB" }',
        '''local XBOX_NAMES = { accept = "A", back = "B", alt = "X", extra = "Y", tab_left = "LB", tab_right = "RB",
    map = "LT", show = "View", next = "RS", sets = "RS", reveal = "RS", code = "LS", teleport = "RT" }
-- The wide menu's own keys. Their controller buttons are read further down, with the others.
parts.more_keys = { sets = "G", map = "M", show = "V", next = "N", reveal = "R", code = "C", copy = "L", teleport = "T" }
for action, key in pairs(parts.more_keys) do
    Input.bind(action, { key }, {}, key, "")
end''')
    put('    local poll, since = Input.poll, 1\n', '    for action, key in pairs(parts.more_keys) do\n        MENU_KEYS[action] = key\n    end\n    local poll, since = Input.poll, 1\n')
    put('        for action, name in pairs(CAR_READ) do\n            local own', '''        for action, button in pairs({ map = "LT", teleport = "RT", show = "BACK", next = "RS", sets = "RS", reveal = "RS", code = "LS" }) do
            local read = function(): boolean
                if (button == "LT" or button == "RT") and parts.rolling then -- the brake and the accelerator
                    return false
                end
                local ok, on = pcall(vise.input.pad_is_down, button :: any)
                return ok and on == true
            end
            readers[action] = read
        end
        for action, name in pairs(CAR_READ) do
            local own''')
    # Only the triggers that mean something here are taken from the car, and only while it stands.
    put('            block_list(if driving then CAR_BLOCK else FOOT_BLOCK)\n', '''            block_list(if driving then CAR_BLOCK else FOOT_BLOCK)
            if parts.wide.on() then
                block_list(parts.wide_block)
                if driving then
                    block_list({ "INPUT_VEH_HORN" })
                    if not parts.rolling then
                        block_list({ "INPUT_VEH_ACCELERATE", "INPUT_VEH_BRAKE" })
                    end
                end
            end
''')
    put('local driving = false\n', '''parts.wide_block = { "INPUT_NEXT_CAMERA", "INPUT_VEH_CIN_CAM", "INPUT_INTERACTION_MENU", "INPUT_MULTIPLAYER_INFO", "INPUT_CHARACTER_WHEEL", "INPUT_MAP_POI",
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
''')
    # what the page has done, for both menus
    a = x.index('    local right, part = if overall ~= nil then'); b = x.index('    local w = parts.free.text(right, X + W - PAD, Y + 70'); body = x[a:b]
    x = x[:a] + '    local right, part = parts.page_part(PAGES[page_i])\n' + x[b:]
    put('-- The top: the pages, then the title, a percentage and its bar.\n', '-- What a page has done: in words, and as a part of 1.\nfunction parts.page_part(page: any): (string, number)\n' + body.replace('PAGES[page_i]', 'page') + '    return right, part\nend\n\n-- The top: the pages, then the title, a percentage and its bar.\n')
    # both filters
    put('        local got = found[s.id] == true\n        if filter == 3', '        local got = parts.linked.got(s.id, found)\n        if filter == 3')
    # ticking, for both menus
    put('''            set_found(s, on)
            if on and (c.kind''', '''            for _, one in ipairs(parts.tick_all or { s }) do
                set_found(one, on)
            end
            parts.tick_all = nil
            if on and (c.kind''')
    a = x.index('        local c, on = s.cat, not found[s.id]\n        parts.ask('); b = x.index('    end\n    keep_in_view()\n    return true\nend\n\nlocal function bar('); body = x[a:b]
    x = x[:a] + '        parts.tick(s, nil)\n' + x[b:]
    lines = [l[4:] if l.startswith('    ') else l for l in body.splitlines(True)]
    put('function screen.update(_self: any, dt: number): boolean\n', '-- Asks, then ticks a spot or takes its tick away. all: the parts of a thing that has several.\nfunction parts.tick(s: any, all: any)\n'
        + ''.join(lines).replace('not found[s.id]', 'not parts.linked.got(s.id, found)', 1).replace('parts.ask(s.name', 'parts.ask(if all ~= nil then parts.linked.title(s.name) else s.name', 1).replace('parts.tick_all or { s }', 'all or { s }').replace('        parts.tick_all = nil\n', '')
        + 'end\n\nfunction screen.update(_self: any, dt: number): boolean\n')
    put('    set.row_back = 1\n', '    set.row_back = 1\n    set.card_sets = not (type(saved) == "table" and saved.card_sets == false) -- trading cards under their sets\n    set.waink_sets = not (type(saved) == "table" and saved.waink_sets == false)\n    parts.cars.load(saved, set)\n')
    # lists that fold: only the wide menu shows their headings
    put('    parts.sort.list(list, open_cat, parts.how, L)\n', '''    if not cars then
        parts.sort.list(list, open_cat, parts.how, L)
    end
    if cars then
        parts.cars.rows(list, open_cat)
    elseif parts.folds.on(open_cat) and parts.wide_there() then
        spot_i = parts.folds.rows(open_cat, list, found) or spot_i
    end
''')
    put('local function build_list()\n', '''-- Does the wide menu show? And is its list of vehicles open, with categories and orders of its own?
function parts.wide_there(): boolean
    return parts.wide.on() and not parts.off["wide keys"] and not parts.off["wide page"]
end
function parts.is_cars(): boolean
    return parts.cars.on(open_cat) and parts.wide_there()
end

local function build_list()
''')
    put('local function build_list()\n', 'local function build_list()\n    local cars = parts.is_cars()\n    local filter = if cars then set.car_filter else filter -- the vehicles have their own\n    parts.folds.off.card, parts.folds.off.waink = set.card_sets == false or nil, set.waink_sets == false or nil\n')
    put('or not (list[spot_i] :: any).head then', 'or not (list[spot_i] :: any).head or (list[spot_i] :: any).fold then')
    # no names of hidden missions
    put('parts.with = { set = set, found = found,', 'parts.with = { set = set, found = found, mask = parts.missions.say, neutral = parts.missions.neutral,')
    put('parts.free.text(L(l.hint), tx, foot', 'parts.free.text(parts.missions.say(l.hint), tx, foot')
    put('UI.notify(L(line.hint), { title', 'UI.notify(parts.missions.say(line.hint), { title')
    # the wide menu itself
    put('-- The pad shortcut is read through the game\'s own controls first, so every pad\n', HOOK + '-- The pad shortcut is read through the game\'s own controls first, so every pad\n')
    put('        parts.safe("menu text", parts.free.frame)\n', '        parts.safe("menu text", parts.free.frame)\n        parts.safe("wide menu", parts.wide.frame)\n')
    put('    UI.tick(dt)\n    if not PS5 and', '    if screen.is_open then\n        parts.roll(dt)\n    end\n    UI.tick(dt)\n    parts.counts.tick(dt)\n    parts.wide.tick(dt)\n    if parts.new_words then -- the rest of this tick can wait\n        parts.new_words = nil\n        return\n    end\n    if vise.native.available() then\n        parts.safe("teleport", parts.teleport.tick, dt)\n    end\n    if not PS5 and')
    put('vise.on_unload(function()\n', 'vise.on_unload(function()\n    pcall(parts.teleport.stop) -- nobody stays frozen\n')
    return x

HOOK = '''-- The wide menu (leonidacollectibles_wide): what it needs from here. The menu above stays: for VISE without its layer, and for who wants it.
do
    local update, draw, opened = screen.update, screen.draw, screen._opened
    local seen: { [string]: any } = {} -- the pictures by spot
    local wide: any = parts.wide
    local with: any = { set = set, art = parts.art, linked = parts.linked, Input = Input, missions = parts.missions, missed = parts.missed, search = parts.search, PAGES = PAGES, lists = by_id,
        found = found, ticked = ticked, counts = parts.counts, read = parts.is_read, key = function(): string
            return Input.name("alt")
        end, gangs = function(): number
            return #parts.other_gangs()
        end, stats = parts.stats, revealed = revealed, C = C, L = L, F = F, mask = parts.missions.say, folds = parts.folds, capitals = capitals, distance = distance, where = where, vague = vague, nearest = nearest,
        can_map = can_map, on_map = on_map, by_set = function(on: boolean, cat: any)
            set[cat.id .. "_sets"] = on
            parts.keep_settings()
        end, going = going, set_target = set_target, drop_target = drop_target, build = build_list, mark = function(s: any): string? -- it is only made further down
            return parts.mark(s)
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
        teleport = function(s: any): string?
            return parts.teleport.go(s.x, s.y, s.z, function(there: boolean)
                log((if there then "teleported to " else "no teleport, the place did not load: ") .. s.id)
                if not there then
                    UI.notify(L("The place did not load, so you stay where you are."), { title = L("Teleport") })
                end
            end)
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
        unique = parts.hover.unique, also = parts.fishing.also,
        clue = function(id: string): (string, string)
            local _, clue, english = parts.hover.about(id)
            local hidden = parts.missions.neutral(id)
            if hidden ~= nil then
                return hidden, hidden
            end
            return parts.missions.say(english, clue), english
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
            return PAGE_ICONS[page.name]
        end,
        pages_n = function(): number
            return parts.pages.n
        end }
    parts.cars.use({ set = set, found = found, linked = parts.linked, L = L, keep = parts.keep_settings, by_name = function(rows: any, cat: any)
        parts.sort.list(rows, cat, "name", L)
    end })
    with.odd = parts.proof.odd
    parts.counts.use(with)
    wide.use(with)
    next_page.first = true
    function screen._opened(self: any)
        opened(self)
        wide.reset()
    end
    function screen.update(self: any, dt: number): boolean
        if not wide.on() or parts.off["wide keys"] then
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
        if parts.search.typing or not wide.on() or parts.off["wide keys"] or parts.off["wide page"] then
            draw(self, top)
        else
            parts.safe("wide page", wide.show)
        end
    end
end

'''
