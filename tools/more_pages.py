"""For build_mod.py: linked spots, the 100% Checklist and Completionist pages, missions (leonidacollectibles_linked, _whole, _missions)."""
import re

def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('pages = require("leonidacollectibles_pages") }', 'pages = require("leonidacollectibles_pages"),\n    linked = require("leonidacollectibles_linked"), whole = require("leonidacollectibles_whole"), missions = require("leonidacollectibles_missions") }')
    # linked spots
    put('key = s.key or parts.codes[s[1]], stat = s.stat', 'key = s.key or parts.linked.codes[s[1]] or parts.codes[s[1]], stat = s.stat')
    put('burnt = s.burnt, note = s.note })', 'burnt = s.burnt, note = s.note or parts.linked.notes[s[1]] })')
    put('name = w[(if short then s[2] else s[5]) or ""] or', 'name = parts.linked.names[s[1]] or w[(if short then s[2] else s[5]) or ""] or')
    put('        table.insert(cat.spots, spot)\n        cat.keyed', '        table.insert(cat.spots, spot)\n        cat.total -= if parts.linked.extra(spot.id) then 1 else 0\n        cat.keyed')
    put('    near_cat.total = #near_cat.spots\n', '    for _, s in ipairs(near_cat.spots) do\n        near_cat.total += if parts.linked.extra(s.id) then 0 else 1\n    end\n')
    put('local function recount()\n    local all = 0\n    for _, s in ipairs(near_cat.spots) do\n        if found[s.id] then',
        'local function recount()\n    parts.linked.spread(found)\n    local all = 0\n    for _, s in ipairs(near_cat.spots) do\n        if parts.linked.counts(s.id, found) then')
    put('        for _, s in ipairs(cat.spots) do\n            if found[s.id] then\n                n += 1\n', '        for _, s in ipairs(cat.spots) do\n            if parts.linked.counts(s.id, found) then\n                n += 1\n')
    put('local function set_found(s: Spot, on: boolean)\n    found[s.id] = if on then true else nil\n    ticked[s.id] = found[s.id]\n    parts.unsure[s.id] = nil\n',
        'local function set_found(s: Spot, on: boolean)\n    for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do -- the same thing at other places too\n        found[id] = if on then true else nil\n        ticked[id] = found[id]\n        parts.unsure[id] = nil\n    end\n')
    put('    table.sort(list, function(a: Spot, b: Spot)\n        return if a.dist == b.dist then a.name < b.name else a.dist < b.dist',
        '    parts.linked.once(list)\n    table.sort(list, function(a: Spot, b: Spot)\n        return if a.dist == b.dist then a.name < b.name else a.dist < b.dist')
    # the pages
    put('local function read_line(l: any)\n', 'local function read_one(l: any)\n')
    # Tasks: the game's own number, also past the 100, and how many of the named ones are done
    put('    if n == nil or of == nil then\n        l.value = if pct ~= nil', """    if l.cat == "task" and n ~= nil and cat ~= nil then
        l.value = string.format("%d/%d", n, of)
        l.own_hint = l.own_hint or l.hint
        l.hint = L(l.own_hint) .. " " .. F("The list has %d with a name, %d of them done.", cat.total, cat.found) .. " " .. L("At least 273 different ones are known. The game does not show a total.")
    elseif n == nil or of == nil then
        l.value = if pct ~= nil""")
    put('local revealed: { [string]: boolean } = {} -- codes', """parts.sold = (function()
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
local revealed: { [string]: boolean } = {} -- codes""")
    put('    l.n = if real and of ~= nil and not l.money then n else nil -- for "since last time"\n', '    l.n = if real and of ~= nil and not l.money then n else nil -- for "since last time"\n    l.raw, l.share = if real then n else nil, pct\n')
    put('-- The first page: what still counts for 100%, the closest to done first.\n', '''local function read_line(l: any)
    read_one(l)
    parts.whole.line(l)
end

-- The first page: what still counts for 100%, the closest to done first.
''')
    # Counts that are on no page any more, but still go up "since last time" and in a session.
    put('    table.insert(PAGES, 1, next_page)\n', '''    parts.unlisted = { name = "", lines = { { name = "Trading Cards", cat = "card", hint = "Every single card." } } } :: any
    table.insert(PAGES, 1, next_page)
''')
    put('    table.insert(PAGES, parts.trophies.page)\n', '')
    put('    table.insert(PAGES, parts.sessions)\n    table.insert(PAGES, { name = "Map", lines = map })\n    table.insert(PAGES, { name = "Icon Colours", lines = parts.colour_lines })\n', '''    table.insert(PAGES, parts.trophies.page)
    -- These have no tab: a line in the settings leads there.
    for _, sub in ipairs({ { "Icon Colours", "art", "The colour of each list's icons on the map.", parts.colour_lines }, { "Sessions", "clock", "What you found in this session and in the ones before.", parts.sessions.lines },
        { "Map", "map", "What shows on the game's map, and its keys.", map } } :: { any }) do
        table.insert(PAGES, { name = sub[1], lines = sub[4], sub = true } :: any)
        table.insert(lines, 1, { name = sub[1], page = sub[1], icon = sub[2], hint = sub[3], fixed = true, value = "" })
    end
''')
    put('    overall = stat("totalprogressmade", nil)\n', '    overall = stat("totalprogressmade", nil)\n    for _, l in ipairs(parts.unlisted.lines) do\n        read_line(l)\n    end\n')
    put('    local seen: { [string]: boolean } = {}\n    for _, page in ipairs(PAGES) do\n        if page ~= next_page and page.name ~= "More"', '    local seen: { [string]: boolean } = {}\n    local from: { any } = table.clone(PAGES)\n    table.insert(from, parts.unlisted)\n    for _, page in ipairs(from) do\n        if page ~= next_page and page.name ~= "More"')
    put('                if l.page == nil and l.cat ~= "near" and not l.money and not seen[key] then', '                if l.page == nil and l.cat ~= "near" and not l.money and not l.more and not l.action and not seen[key] then')
    put('        if page.name == "More" then\n            for _, l in ipairs(page.lines) do\n                table.insert(parts.counted, { key = "c:" .. l.cat, line = l })\n            end\n        end\n', '''        for _, l in ipairs(page.lines :: { any }) do
            if l.more then
                table.insert(parts.counted, { key = "c:" .. l.cat, line = l })
            end
        end
''')
    put('table.insert(ups, { by = n - was, name = t.line.name })', 'table.insert(ups, { by = n - was, name = t.line.since or t.line.name })')
    put('if page ~= next_page and page.name ~= "More" and', 'if page ~= next_page and page.sub ~= true and')
    put('Exploration = "explore", Activities', 'Crime = "gang", ["Vehicles & Weapons"] = "vehicle", ["Nature & Sea"] = "animal", Collectibles = "card", Activities')
    put('["What Next"] = "nextup"', '["What Next"] = "race"')
    put('    parts.clothes.fill()\n    parts.session.use(', '''    parts.clothes.fill()
    function parts.is_read(id: string): boolean
        return by_id[id].missions or table.find(synced, by_id[id]) ~= nil
    end
    parts.whole.use({ lists = by_id, clothes = parts.clothes, missed = parts.missed, trophies = parts.trophies, found = found, read = parts.is_read })
    parts.session.use(''')
    # the narrow menu's head: the page's own two percentages, and the game's for What Next
    put('    local right, part = if overall ~= nil then string.format("%.1f%%", overall) else "-", (overall or 0) / 100\n', '''    local right, part = if overall ~= nil then string.format("%.1f%%", overall) else "-", (overall or 0) / 100
    if PAGES[page_i].tab or PAGES[page_i] == parts.missed.page or PAGES[page_i] == parts.clothes.page then
        local green, gold = parts.whole.page(PAGES[page_i])
        right = (if green ~= nil then math.floor(green * 100) .. "% / " else "") .. math.floor((gold or 0) * 100) .. "%"
        part = green or gold or 0
    end
''')
    # the missions
    put('for _, cat in ipairs(parts.clothes.lists) do\n    by_id[cat.id] = cat\n', 'for _, cat in ipairs(parts.missions.cats) do\n    by_id[cat.id] = cat\n    PINS.names[cat.id] = L(cat.name)\nend\nfor _, cat in ipairs(parts.clothes.lists) do\n    by_id[cat.id] = cat\n')
    put('        elseif open_cat.wear ~= nil then\n            parts.clothes.rows(', '        elseif open_cat.missions then\n            parts.missions.rows(open_cat, filter, list)\n        elseif open_cat.wear ~= nil then\n            parts.clothes.rows(')
    put('    parts.missed.use({ set = set, found = found, log = log, F = F, spot = parts.spot_of, task = function', '''    parts.missions.use({ found = found, set = set, F = F, L = L, task = function(id: number): boolean
        local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", id)
        return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0
    end, read = function(base: any, qualifier: any, owner: any): number
        return math.max(parts.mark_value({ base, hash(qualifier), hash(owner), 1 }), stat(base, qualifier, owner) or 0)
    end })
    parts.missed.use({ set = set, found = found, log = log, F = F, L = L, spot = parts.spot_of, name = parts.missions.name, mask = parts.missions.say, task = function''')
    put('    parts.story_age += 1\n    if parts.story_age >= 10 then\n', '''    parts.story_age += 1
    if parts.story_age == 9 or parts.story_age > 10 then -- the missions in a tick of their own, but for the first time
        parts.safe("missions", parts.missions.look)
    end
    if parts.story_age >= 10 then
''')
    put('    elseif s ~= nil and ((s :: any).shop or (s :: any).garment) and (Input.pressed("alt")', '''    elseif s ~= nil and (s :: any).mission then
        if (Input.pressed("accept") or Input.pressed("right")) and not found[s.id] and set.titles ~= true then
            parts.missions.reveal(s)
            build_list()
        end
    elseif s ~= nil and ((s :: any).shop or (s :: any).garment) and (Input.pressed("alt")''')
    put('    elseif s ~= nil and ((s :: any).shop or (s :: any).garment) then\n        local h = {', '''    elseif s ~= nil and (s :: any).mission then
        if found[s.id] or set.titles == true then
            hints({ { "back", "Back" } })
        else
            hints({ { "accept", if parts.missions.open(s) then "Hide" elseif parts.missions.asked(s) then "Press again to reveal" else "Reveal" }, { "back", "Back" } })
        end
        rows(shown)
        return
    elseif s ~= nil and ((s :: any).shop or (s :: any).garment) then\n        local h = {''')
    put('    { id = "go_on", name = "Auto Next Destination"', '''    { id = "titles", name = "Mission Spoilers", start = false, choices = { { false, "Hidden", "Missions you have not done yet show no name and no description. You can still show them one at a time." },
        { true, "Shown", "Every mission shows its name and description. This gives away parts of the story." } } },
    { id = "go_on", name = "Auto Next Destination"''')
    put('function parts.loading(dt: number)\n', '''-- What the mod uses and this VISE does not have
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
''')
    # story and tasks are off until the player wants them
    put('    { id = "titles", name = "Mission Spoilers"', '''    { id = "story", name = "Story & Tasks", start = false, choices = { { false, "Hidden", "Nothing about the story's missions and the optional tasks is shown, not even how many there are." },
        { true, "Shown", "The story's missions and the optional tasks have their own lists and count on the pages." } } },
    { id = "titles", name = "Mission Spoilers"''')
    put('    for _, l in ipairs(pct_lines) do\n        if not l.done then\n            table.insert(a, l)', '    for _, l in ipairs(pct_lines) do\n        if not l.done and (set.story == true or l.cat ~= "mission" and l.cat ~= "task") then\n            table.insert(a, l)')
    put('local function read_pages()\n', '''local function read_pages()
    if parts.pages.n == 0 then
        parts.pages.story = set.story == true
    elseif parts.pages.story ~= (set.story == true) then
        parts.pages_changed(function()
            parts.pages.show_story(set.story == true)
        end)
    end
    parts.missions.lines(PAGES)
''')
    put('    UI.notify(text, { title = "Leonida Collectibles" })\n    log(string.format("loading:', '''    if set.story ~= true then
        local how = if Input.device() == "pad" then "R3 + D-pad down" else set.key
        text ..= " " .. F("Missions are hidden and not tracked, to avoid spoilers. To track them, open the menu (%s) and turn on Story & Tasks in Settings.", how)
    end
    -- An older VISE. It can't be asked for its version (vise.version() says 0.2.0 in all of them), so this looks for what the mod uses
    local lacks = parts.lacks(vise)
    if #lacks > 0 then
        text ..= " " .. L("Your VISE lacks something this mod needs. Please update VISE to 1.0.1 or newer: until then, parts of the mod may be missing or not work.")
    end
    log("needs: " .. (if #lacks > 0 then "missing " .. table.concat(lacks, ", ") else "all there"))
    UI.notify(text, { title = "Leonida Collectibles" })
    log(string.format("loading:''')
    put('text = string.format("Ready: %d icons are on the map.", icons)', 'text = F("Ready: %d icons are on the map.", icons)')
    put('next_page.lines[1] = { name = "Everything Is Done", hint = "Nothing left that counts for 100%.", part = 1, value = "" }\n    end\n', '''next_page.lines[1] = { name = "Everything Is Done", hint = "Nothing left that counts for 100%.", part = 1, value = "" }
    end
    if set.story ~= true then
        table.insert(next_page.lines, parts.story_line)
    end
''')
    put('local function sort_next()\n', '''parts.story_line = { name = "Story & Tasks", fixed = true, icon = "gear", value = "Hidden", note = true, hint = "Story & Tasks is hidden to avoid spoilers. You can turn it on in Settings." }
local function sort_next()
''')
    put('parts.trophies.use({ stat = stat,', 'parts.trophies.use({ hidden = function(): boolean\n        return set.story ~= true\n    end, stat = stat,')
    put('elseif Input.pressed("extra") and cat ~= nil then', 'elseif Input.pressed("extra") and cat ~= nil and not cat.missions then')
    put('elseif cat ~= nil and not cat.areas and cat ~= near_cat then', 'elseif cat ~= nil and not cat.areas and not cat.missions and cat ~= near_cat then')
    return x

PAGES = [   # what is on which page. +: 100% needs it, -: it does not
    ("Story & Tasks", "+Story +Optional Tasks"),
    ("Crime", "+Gang Operations +Bank Jobs +Payday Loan Jobs +Smash 'n' Grabs +Stick Ups +Vaults Hit +Narcotics Fenced +Jewelry Fenced +Marked Bills +Vehicles Fenced -Drug Labs -Kitty Litter Labs"),
    ("Activities", "+Races Won +Race Challenges +Drone Trials +Stunts +Shooting Ranges +Video Games +Pool +Mini Golf +Hoops +Challenges +Meditation Spots -Gym Memberships"),
    ("Vehicles & Weapons", "+Vehicles +Weapons -Standout Vehicles -Weapon Variants -Wyman's Cars -Garages"),
    ("Nature & Sea", "+Animals +Bret's Decks +Underwater Finds +Kenton's Treasures -Fish Species -Kenton's Dive Sites -Ocio Wreck -Messages in a Bottle -Gold Doubloons"),
    ("Collectibles", "+Card Sets +Magazines & Books +Styles +Flamingos +Playlists +WAiNK Locations -Luxury Watches -Book Swaps -Ahol Street Art -1010 Murals -No Flusher Tags"),
    ("Misc", "*Arcade Machines *SCOOP Containers *Safes With a Code *Other Safes *Towable ATMs *Drive-Throughs *Fishing Spots *Kirk's Effigies *Meteorites *Secrets & Easter Eggs"),   # *: counts for nothing
]
def lines(x, once):
    x = once(x, 'hint = "Opens after Credit Check in chapter 3."', 'hint = "Opens later in the story."')   # no mission names
    x = once(x, '{ name = "Story", pct = "story", hint', '{ name = "Story", pct = "story", cat = "mission", hint')
    x = once(x, 'stat = { "sidetaskscompleted" }, hint = "Side tasks from friends and strangers." }', 'stat = { "sidetaskscompleted" }, cat = "task", hint = "Side tasks from friends and strangers. The game counts every kind, also deliveries, labs and meditations without a name. It wants any 100; its own percentage is full at 102." }')
    x = once(x, 'pct = "musicmixsets", cat = "playlist", hint = "Unique playlists to pick up." }',
        'pct = "musicmixsets", of = 2, cat = "playlist", hint = "The Sniper of La Perle: scan all 4 posters. The Vault Radio: scan any 1 of the 3 posters in The Vault nightclub." }')
    x = once(x, '{ name = "Vaults Hit", ', '{ name = "Vaults Hit", same = true, ')
    x = once(x, 'hint = "Read magazines, books and comics. Books are on the Extras page."', 'hint = "The 27 magazines, books and comics. For 100% the game wants any 30 of these and the 7 book swaps."')
    x = once(x, 'hint = "None of this page counts for 100%. Tick it yourself."', 'hint = "Tick these yourself."')
    x = once(x, 'page = "Stunts", hint = "Jumps, flights and base jumps. Open for the lists."', 'sum = { "jump", "base", "bridge", "knife" }, cat = "stunt", hint = "Any 300 of the 397, of four kinds."')
    head, rest = x[:x.index('return {')], x[x.index('return {'):]; more = rest[rest.index('{ name = "More", lines = {'):]
    all_ = {}
    for l in re.findall(r'^        (\{ name = "(?:[^"]+)".*\}),$', rest, re.M): all_[re.match(r'\{ name = "([^"]+)"', l)[1]] = l
    for k in ('Secrets & Easter Eggs', 'Safes With a Code', 'Other Safes', 'SCOOP Containers', 'Fishing Spots', 'Book Swaps', 'Towable ATMs', 'Garages', "Kenton's Dive Sites", "Wyman's Cars", "Kirk's Effigies", "Meteorites"):
        assert k in more or k == "Meteorites"; all_[k] = once(all_[k], '{ name', '{ more = true, name')   # a session counts them, "since last time" does not
    all_['Card Sets'] = once(all_['Card Sets'], '"Card Sets",', '"Trading Cards", since = "Card Sets", units = { "sets", "cards" },').replace('Complete sets of trading cards.', 'Every single card.')
    all_["Kenton's Treasures"] = once(all_["Kenton's Treasures"], 'cat = "doubloon"', 'cat = "dive"')
    import fishing; all_['Fishing Spots'] = fishing.LINE
    all_['Gold Doubloons'] = '{ name = "Gold Doubloons", of = 99, cat = "doubloon", hint = "Most of them are under water." }'
    all_["Kirk's Effigies"] = '{ more = true, name = "Kirk\'s Effigies", of = 3, cat = "kirk", hint = "Nine carvings in Pelican Valley. Any three are enough to finish Kirk\'s search." }'
    all_['Secrets & Easter Eggs'] = once(all_['Secrets & Easter Eggs'], '"Secrets & Easter Eggs",', '"Secrets & Easter Eggs", short = "Secrets",')
    all_['WAiNK Locations'] = once(all_['WAiNK Locations'], '"WAiNK Locations",', '"WAiNK Locations", short = "WAiNK",')
    all_['Video Games'] = once(once(all_['Video Games'], 'cat = "arcade"', 'cat = "videogame"'), 'Play each arcade game.', 'Play each arcade game once.')
    all_['Arcade Machines'] = '{ more = true, name = "Arcade Machines", cat = "arcade", hint = "Only to find the way: where the arcade games are. What counts is under Video Games." }'
    all_['Challenges'] = once(once(all_['Challenges'], 'hint = ', 'cat = "challenge", hint = '), 'The game keeps no list of these that the mod can read. Pause the game: Progress, Challenges.', 'Any 70 of the 80, in 8 groups.')
    all_['Pool'] = once(all_['Pool'], 'Beat different opponents.', 'Beat 5 of the 7 opponents. Each has a table of their own.')
    all_['Races Won'] = once(all_['Races Won'], 'Win different races.', 'Win any 30 of the 40 races.')
    all_['Mini Golf'] = once(all_['Mini Golf'], 'Finish each course.', 'Finish both courses.')
    all_['Shooting Ranges'] = once(all_['Shooting Ranges'], 'Three gold medals at most ranges.', 'All 42 gold medals, at 12 ranges.')
    all_['Weapon Variants'] = once(all_['Weapon Variants'], 'stat = { "kitscollected", "weapon" }, ', '')   # that total is not the number under Collections, Variants: 20 there, 56 here (checked by a player)
    all_['Drive-Throughs'] = '{ more = true, name = "Drive-Throughs", cat = "drivethru", hint = "Fast food places with a drive-through. You can rob them, but they are not on the game\'s Stick Ups list." }'
    all_['Messages in a Bottle'] = '{ name = "Messages in a Bottle", cat = "bottle", hint = "Bottles washed up on the shore. The places are approximate." }'
    all_['Magazines & Books'] = once(once(all_['Magazines & Books'], '"Magazines & Books",', '"Magazines & Books", units = { "titles and book swaps", "titles" },'), 'cat = "style"', 'cat = "book"')
    all_['Styles'] = once(once(all_['Styles'], '"Styles",', '"Styles", units = { "styles and watches", "magazines" },'), 'Style magazines show new looks.', 'Style magazines show new looks. For 100% the game adds your watches; they have a list of their own.')
    out, used = ['return {'], set()
    for page, what in PAGES:
        out.append(f'    {{ name = "{page}", tab = true, lines = {{')
        for mark, name in re.findall(r'([-+*])(.+?)(?= [-+*][A-Z0-9]|$)', what):
            l = all_[name]; used.add(name); g = {'+': 'group = 1', '-': 'group = 2', '*': 'misc = true'}[mark]
            assert ('pct = ' in l) == (mark == '+'), name
            out.append('        ' + l.replace('{ ', '{ ' + g + ', ', 1) + ',')
        out.append('    } },')
    left = set(all_) - used; assert left == {'Closest To You', 'Stunt Jumps', 'Base Jumps', 'Under the Bridge', 'Knife Flights', 'All Stunts', 'Trading Cards', 'Books & Comics'}, left
    return head + '\n'.join(out) + '\n} :: { any }\n'

def trophies(x, once):   # story trophies and hints without what the story gives away, while it is hidden
    x = once(x, 'function trophies.read()\n    local lines = trophies.page.lines\n', """local NEUTRAL = {
    strangers = "Finish the missions of 8 different strangers. Not every stranger counts, and some of them run out.",
    payday = "As Lucia and alone, rob the Payday Loans in Little Cuba again and get away on foot. Some guides are not sure about this one.",
    meditate = "Meditate at every spot, as Jason and as Lucia. Stuck at 17? You missed one early on: tick this by hand.",
    showroom = "Drive the blue Banshee out through the showroom window in the south of Vice City. You need the Key Cloner, which comes later in the story.",
}
local function dress(l: any)
    local id = string.sub(l.trophy, 8)
    l.real = l.real or { l.name, l.hint }
    local off = host.hidden() and not l.done
    if string.find(id, "^s%d%d$") ~= nil then
        l.name, l.hint = if off then "Story trophy" else l.real[1], if off then "Comes with the story." else l.real[2]
    elseif NEUTRAL[id] ~= nil then
        l.hint = if off then NEUTRAL[id] else l.real[2]
    end
end

function trophies.read()
    local lines = trophies.page.lines
""")
    return once(x, '        l.done = l.auto or host.found[l.trophy] == true\n', '        l.done = l.auto or host.found[l.trophy] == true\n        dress(l)\n')

def sort(x, once):   # the parts of a page stay together
    return once(x, '        elseif not a.first then\n            if how', '        elseif (a.group or 0) ~= (b.group or 0) then\n            return (a.group or 0) < (b.group or 0)\n        elseif not a.first then\n            if how')
