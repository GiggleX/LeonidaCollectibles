"""For build_mod.py: the menu's three columns: Completionist Mode, Hide Extras, the first page's lines and the stunts as one list (leonidacollectibles_extras)."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('wide = require("leonidacollectibles_wide"),', 'wide = require("leonidacollectibles_wide"), extras = require("leonidacollectibles_extras"),')
    put('    { id = "story", name = "Story & Tasks"', '''    { id = "complete", name = "Completionist Mode", start = true, hint = "Counts everything there is, in gold. Off: only what 100% needs, in green.", choices = { { true, "On" }, { false, "Off" } } },
    { id = "hide_extras", name = "Hide Extras", start = false, hint = "Hides the lists that 100% doesn't need. Only works with Completionist Mode off.", choices = { { false, "Off" }, { true, "On" } } },
    { id = "story", name = "Story & Tasks"''')
    put('local function change(s: any, by: number)\n', '''local function change(s: any, by: number)
    if s.id == "hide_extras" and parts.extras.all(set) then
        return -- grey: it means nothing now
    end
    parts.pages_due = parts.pages_due or s.id == "complete" or s.id == "hide_extras"
''')
    put('        l.value, l.hint = c[2], if by', '        l.dim = l.set.id == "hide_extras" and parts.extras.all(set)\n        l.value, l.hint = c[2], if by')
    put('    parts.missions.lines(PAGES)\n', '''    parts.missions.lines(PAGES)
    if parts.extras.lines(PAGES, set) then
        parts.card_lines = {}
    end
''')
    # what is hidden is not the closest either
    put('    by_id.near = near_cat\n', '    by_id.near = near_cat\n    parts.extras.stunts(by_id, parts.folds)\n')
    put('    local best, best_d = nil :: Spot?, math.huge\n    for _, s in ipairs(cat.spots) do\n        if not found[s.id] then', '''    local best, best_d = nil :: Spot?, math.huge
    local skip = if cat.id == "near" then parts.extras.skip else nil
    for _, s in ipairs(cat.spots) do
        if not found[s.id] and (skip == nil or not skip[s.cat.id]) then''')
    put('    for _, s in ipairs(open_cat.spots) do\n        local got = parts.linked.got(s.id, found)\n        if filter == 3 or got == (filter == 2) then',
        '''    local skip = if open_cat == near_cat then parts.extras.skip else nil
    for _, s in ipairs(open_cat.spots) do
        local got = parts.linked.got(s.id, found)
        if (filter == 3 or got == (filter == 2)) and (skip == nil or not skip[s.cat.id]) then''')
    put('if cat ~= nil and not cat.areas and not seen[cat.id] then', 'if cat ~= nil and not cat.areas and not cat.kinds and not seen[cat.id] then')
    x = x.replace('not cat.missions and cat ~= near_cat then', 'not cat.missions and not cat.mixed then')
    # the search, in the wide menu's own look
    put('parts.search.use(parts.menu)\n', '''function parts.menu.wide(): boolean
    return parts.wide_there()
end
function parts.menu.hidden(cat: any, s: any): boolean -- nothing the player does not want to know yet
    return cat.missions == true and (set.story ~= true or s ~= nil and not parts.missions.open(s))
end
parts.menu.folds = parts.folds
parts.search.use(parts.menu)
''')
    put('    table.clear(list)\n    local rank = open_cat.rank', '''    if open_cat == parts.search.cat and parts.wide_there() then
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
    local rank = open_cat.rank''')
    put('        if parts.search.typing or not wide.on()', '        if not wide.on()')
    put('        parts.cars.rows(list, open_cat)\n    elseif parts.folds.on', '        parts.cars.rows(list, open_cat)\n    end\n    if parts.folds.on')
    put('    overall = stat("totalprogressmade", nil)\n    for _, l in ipairs(parts.unlisted', '    overall = stat("totalprogressmade", nil)\n    parts.extras.each(read_line)\n    for _, l in ipairs(parts.unlisted')
    put('        parts.card_lines[cat.id] = false\n', '        parts.card_lines[cat.id] = parts.extras.line_of(cat.id)\n')
    # the first page
    a = x.index('local function sort_next()\n'); b = x.index('\nend\n', a) + 5
    x = x[:a] + '''local function sort_next()
    parts.extras.next(next_page.lines, PAGES, pct_lines, set, parts.story_line)
end
''' + x[b:]
    a = x.index('local NEXT_LINES = '); x = x[:a] + x[x.index('\n', a) + 1:]
    put('    next_page.first = true\n', '    next_page.next = true\n')
    put('''        overall = function(): (number?, number)''', '''        avg = parts.whole.avg, all = function(): boolean
            return parts.extras.all(set)
        end,
        overall = function(): (number?, number)''')
    return x


def search_file(x, once):
    """leonidacollectibles_search: lists and groups among the matches, a type finds its entries, the look is the wide menu's."""
    for a, b in (
('local best: { { any } }','local groups: { any } = {} -- lists and groups with such a name, at most MOST of them\nlocal MOST = 3\nlocal best: { { any } }'),
('    name ..= " " .. kind\n','''    name ..= " " .. kind
    local group = host.folds.kind(s)
    if group ~= nil then
        kinds[group] = kinds[group] or search.plain(host.L(group))
        name ..= " " .. kinds[group]
    end
'''),
('    table.clear(met)\n    search.done = false\n','    table.clear(met)\n    groups, search.groups = {}, {}\n    search.done, search.rev = false, search.rev + 1\n'),
('function search.start(text: string)','''search.groups, search.rev = {} :: { any }, 0 -- rev: another one, another list of matches
-- A list whose name was typed, and its groups.
local function name_it(cat: any): boolean
    local heads = host.folds.heads(cat)
    local list = search.plain(host.L(cat.name))
    if has_all(list) then
        table.insert(groups, 1, { cat = cat, name = host.L(cat.name) })
    end
    for _, head in ipairs(heads) do
        if #groups < MOST * 2 and has_all(search.plain(host.L(head.name))) and head.cat == cat then
            table.insert(groups, { cat = cat, head = head, name = host.L(head.name) .. ", " .. host.L(cat.name) })
        end
    end
    return #heads > 0
end

-- What the wide menu shows: lists and groups with that name first, then the entries, those to find before the others.
-- reach: is this list on one of the pages now?
function search.rows(list: { any }, reach: (any) -> boolean)
    table.clear(list)
    for _, g in ipairs(search.groups) do
        if #list < MOST and reach(g.cat) then
            local spots, n = if g.head ~= nil then g.head.spots else g.cat.spots, 0
            for _, s in ipairs(spots) do
                n += if host.found[s.id] then 1 else 0
            end
            table.insert(list, { id = "x-go-" .. #list, head = true, fold = true, go = g, name = g.name, cat = g.cat, nowhere = true, spots = spots, n = n, all = #spots,
                part = n / math.max(1, #spots), value = n .. "/" .. #spots })
        end
    end
    for _, s in ipairs(search.cat.spots) do
        table.insert(list, s)
    end
end

function search.start(text: string)'''),
('            list_i, at = list_i + 1, 1\n        end\n','''            list_i, at = list_i + 1, 1
            if host.lists[list_i] ~= nil and not host.hidden(host.lists[list_i]) and name_it(host.lists[list_i]) then
                return -- putting its groups together was enough for one tick
            end
        end
'''),
('        local rank = rank_of(s)\n','        local rank = if host.hidden(s.cat, s) then nil else rank_of(s)\n'),
('    list_i, at = 1, 1\nend\nsearch.done = true','    list_i, at = 1, 1\n    if not host.hidden(host.lists[1]) then\n        name_it(host.lists[1])\n    end\nend\nsearch.done = true'),
('    search.matches = seen_all\n    search.done = true\n','    search.matches, search.groups = seen_all, groups\n    search.done, search.rev = true, search.rev + 1\n'),
('''-- Opens the keyboard over the menu.''','''-- The keyboard, while something is typed.
function search.keys(): any
    return open_kb
end

-- Opens the keyboard over the menu.'''),
('        local keep = update(self, dt)\n','''        -- The wide menu shows no letters to somebody with a real keyboard: there the arrow down goes to the matches.
        if host.wide() and Input.device() ~= "pad" and self.quiet <= 0 then
            local p = Input.state.pressed
            if p.down and #string.gsub(self.value, "%s", "") >= LEAST then
                self.on_done(self.value)
                return false
            end
            p.up, p.down, p.left, p.right = nil, nil, nil, nil
        end
        local keep = update(self, dt)
'''),
('    kb.draw = draw\n','''    kb.draw = function(self: any)
        if not host.wide() then -- it draws this itself
            draw(self)
        end
    end
'''),
("function search.open()\n", "function search.open()\n    table.clear(kinds) -- the language may be another one\n"),
("    return string.lower(s)\n", '    return (string.gsub(string.lower(s), "%-", " ")) -- "T-Shirt" is found with a space as well\n'),
# only where a word begins, for numbers and short words; the clothes and the missables are looked through as well
('        if string.find(text, w, 1, true) == nil then\n', '        if not TEXTS.fits(text, w) then\n'),
('local Draw, Input = UI.draw, UI.input\n', 'local TEXTS: any = require("leonidacollectibles_texts")\nlocal Draw, Input = UI.draw, UI.input\n'),
('local groups: { any } = {} --', 'local wear = 0 -- the next group of clothes to look at, 0: none\nlocal by_note = 0 -- how many only match with the note about them\nlocal groups: { any } = {} --'),
('    best, ranks, seen_all = { {}, {} }, { {}, {} }, 0\n', '    best, ranks, seen_all, by_note, wear = { {}, {} }, { {}, {} }, 0, 0, 0\n'),
('-- The next few spots. The matches', """-- A match: with those to find or with the found ones, the best first.
local function add(s: any, rank: number, got: boolean)
    if met[s.id] then
        return
    end
    met[s.id] = true
    seen_all += 1
    by_note += if rank == 4 then 1 else 0
    local which = if got then 2 else 1
    local a, r = best[which], ranks[which]
    local d = rank * 1e7 + math.min(if s.garment then s.dist else host.distance(s), 9e6)
    local n = #a
    if n < KEEP or d < r[n] then
        local k = n + 1
        while k > 1 and r[k - 1] > d do
            k -= 1
        end
        table.insert(a, k, s)
        table.insert(r, k, d)
        a[KEEP + 1], r[KEEP + 1] = nil, nil
    end
end
local function add_piece(s: any, got: boolean)
    add(s, if string.sub(search.plain(s.name), 1, #whole) == whole then 1 else 2, got)
end

-- The next few spots. The matches"""),
("""        if rank ~= nil and not met[s.id] then
            met[s.id] = true
            seen_all += 1
            local which = if found[s.id] then 2 else 1
            local a, r = best[which], ranks[which]
            local d = rank * 1e7 + math.min(host.distance(s), 9e6)
            local n = #a
            if n < KEEP or d < r[n] then
                local k = n + 1
                while k > 1 and r[k - 1] > d do
                    k -= 1
                end
                table.insert(a, k, s)
                table.insert(r, k, d)
                a[KEEP + 1], r[KEEP + 1] = nil, nil
            end
        end
""", """        if rank ~= nil then
            add(s, rank, found[s.id] == true)
        end
"""),
("""function search.step()
    if list_i == 0 then
        return
    end
""", """function search.step()
    if wear > 0 then -- a group of clothes a tick
        host.clothes.find(whole, wear, add_piece)
        wear += 1
        if wear <= host.clothes.groups then
            return
        end
        wear = 0
        search.finish()
        return
    elseif list_i == 0 then
        return
    end
"""),
("""        if host.lists[list_i] == nil then
            list_i = 0
            break
        end
""", """        if host.lists[list_i] == nil then
            list_i, wear = 0, 1
            return
        end
"""),
("""    if list_i ~= 0 then
        return
    end
    local cat = search.cat
""", """end
-- What only matches with the note about it counts when nothing matches by its name.
function search.finish()
    local cat = search.cat
    if by_note < seen_all then
        for which = 1, 2 do
            for k = #best[which], 1, -1 do
                if ranks[which][k] >= 4e7 then
                    table.remove(best[which], k)
                    table.remove(ranks[which], k)
                end
            end
        end
        seen_all -= by_note
    end
"""),
('        list_i, search.done = 0, true\n        search.cat.spots', '        list_i, search.done, search.matches = 0, true, 0\n        search.cat.spots'),
('            list_i, search.done = 0, true\n        end\n        if closed', '            list_i, wear, search.done = 0, 0, true\n        end\n        if closed'),
# the letters: the same for the narrow menu, which opens them over itself, and for the wide one, where they are part of the page
('    local kb = UI.keyboard({ title = "Search", value = search.query, max = 24, on_done = function(text: string)\n', '    local kb = letters(function(text: string)\n'),
("""        finished = search.wanted
    end })
    kb.parent = host.screen -- the menu's shortcut closes both
    for _, row in ipairs(kb.rows) do
        for i = #row, 1, -1 do
            local k = row[i]
            if k.id == "shift" then
                table.remove(row, i) -- big and small letters are the same here
            elseif #k.id > 1 then
                k.text = host.L(k.text)
                k.u = if k.id == "space" then 6 else 2
            end
        end
    end
    local last = kb.rows[#kb.rows]
    local u0 = 0
    for _, k in ipairs(last) do
        k.u0 = u0
        u0 += k.u
    end
""", """        finished = search.wanted
    end)
    kb.parent = host.screen -- the menu's shortcut closes both
"""),
("""        local inp = vise.input :: any
        if not (self.quiet > 0) and inp.just_pressed ~= nil then -- Shift and such are controller buttons for the game too
            for _, k in ipairs({ "SHIFT", "CTRL", "ALT", "TAB", "CAPS" }) do
                local ok, down = pcall(inp.is_down, k)
                if ok and down == true then
                    self.quiet = 0.3
                end
            end
        end
""", """        local inp = vise.input :: any
        shifts(self)
"""),
("""        -- The wide menu shows no letters to somebody with a real keyboard: there the arrow down goes to the matches.
        if host.wide() and Input.device() ~= "pad" and self.quiet <= 0 then
            local p = Input.state.pressed
            if p.down and #string.gsub(self.value, "%s", "") >= LEAST then
                self.on_done(self.value)
                return false
            end
            p.up, p.down, p.left, p.right = nil, nil, nil, nil
        end
""", ""),
("""    kb.draw = function(self: any)
        if not host.wide() then -- it draws this itself
            draw(self)
        end
    end
""", "    kb.draw = draw\n"),
("""local open_kb: any = nil
-- Is the player typing on a real keyboard right now?
function search.by_keyboard(): boolean
    return open_kb ~= nil and open_kb.quiet > 0
end

-- The keyboard, while something is typed.
function search.keys(): any
    return open_kb
end
""", """local open_kb: any = nil
local field: any = nil -- the wide menu's
-- Is the player typing on a real keyboard right now?
function search.by_keyboard(): boolean
    local kb = open_kb or if search.here then field else nil
    return kb ~= nil and kb.quiet > 0
end

local function letters(on_done: (string) -> ()): any
    local kb = UI.keyboard({ title = "Search", value = search.query, max = 24, on_done = on_done })
    for _, row in ipairs(kb.rows) do
        for i = #row, 1, -1 do
            local k = row[i]
            if k.id == "shift" then
                table.remove(row, i) -- big and small letters are the same here
            elseif #k.id > 1 then
                k.text = host.L(if k.id == "done" then "Search" else k.text)
                k.u = if k.id == "space" then 6 else 2
            end
        end
    end
    local u0 = 0
    for _, k in ipairs(kb.rows[#kb.rows]) do
        k.u0 = u0
        u0 += k.u
    end
    return kb
end
local function shifts(kb: any) -- Shift and such are controller buttons for the game too
    for _, k in ipairs(if kb.quiet > 0 then {} else { "SHIFT", "CTRL", "ALT", "TAB", "CAPS" }) do
        local ok, down = pcall((vise.input :: any).is_down, k)
        if ok and down == true then
            kb.quiet = 0.3
        end
    end
end

-- In the wide menu the search is a page like the others: what is typed goes into its field as soon as the search is picked,
-- and the matches follow each letter. here: the keys are on it. letters: a controller picks letters.
search.here, search.letters = false, false
local say: string? = nil
function search.enter(pad: boolean?)
    table.clear(kinds) -- the language may be another one
    field = letters(function()
        say = "go"
    end)
    field.on_cancel = function()
        say = "out"
    end
    field.marked = search.query ~= "" -- like marked text: the first letter begins anew
    field.max = if field.marked then 25 else 24
    search.here, search.letters = true, pad == true
    if search.query ~= "" then
        search.start(search.query) -- what is found may have changed
    end
end
function search.leave()
    search.here, search.letters = false, false
end
function search.field(): any
    return field
end

-- On every tick while the keys are on the search: "go" to the matches, "out" of the letters, or nil. Keys that typed something are no
-- keys of the menu then: only the arrows are left in Input.state.pressed.
function search.type(dt: number): string?
    local p, kb = Input.state.pressed, field
    say = nil
    shifts(kb)
    local was, keep = kb.value, table.clone(p)
    if not search.letters then
        table.clear(p) -- the kit's keyboard would pick letters with them
    end
    kb:update(dt)
    if kb.marked and kb.value ~= was then
        kb.marked, kb.max = false, 24
        if #kb.value > #was then
            kb.value = string.sub(kb.value, #was + 1)
        end
    end
    if not search.letters then
        for action, on in pairs(keep) do
            p[action] = on
        end
    end
    if kb.quiet > 0 then
        for action in pairs(table.clone(p)) do
            local key = ({ up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT" } :: any)[action]
            local ok, down = pcall((vise.input :: any).is_down, key or "UP")
            if key == nil or not ok or down ~= true then
                p[action] = nil
            end
        end
    end
    if kb.value ~= search.query then
        search.start(kb.value)
    end
    search.step()
    return say
end
""")):
        x = once(x, a, b)
    return x
