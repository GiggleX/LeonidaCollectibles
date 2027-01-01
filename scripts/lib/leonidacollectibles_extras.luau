--!nonstrict
-- Completionist Mode and Hide Completionist (hide_extras: its name up to 1.4), the first page's lines, and the four kinds of stunts as one list.
-- Added for Leonida Collectibles. In plain Lua, for tests/test_extras.py.
local extras = { skip = nil } -- skip: the lists that are hidden now, by id; nil: none

-- On unless it was turned off. What only completionists need is only hidden without it. The Extras (group 3) count for nothing and stay.
function extras.all(set)
    return set.complete ~= false
end
function extras.hidden(set)
    return set.complete == false and set.hide_extras == true
end

-- Lines whose part depends: Wyman's cars are only in the Ultimate Edition, and meteorites come back, so the player says.
-- owns: does the player have that edition (leonidacollectibles_veil)?
function extras.counts(kind, set, owns)
    if kind == "wyman" then
        return owns == true
    end
    return set.meteorites == true
end
-- True: one has changed.
function extras.kinds(pages, set, owns)
    local changed = false
    local function look(l)
        if l.kind ~= nil then
            local on = extras.counts(l.kind, set, owns)
            if on ~= (l.group == 2) then
                l.group, l.misc, changed = on and 2 or 3, not on, true
            end
        end
    end
    for _, page in ipairs(pages) do
        for _, l in ipairs(page.tab and page.lines or {}) do
            look(l)
        end
    end
    extras.each(look)
    return changed
end

-- Takes the lines that 100% does not need off their pages, or puts them back. True: something changed.
-- Those that also count toward a 100% list stay until that one is full. Ticks and counts go on. The map follows with extras.map().
local taken, last = {}, nil -- last: which ones were taken, as a text
local function give_back()
    for i = #taken, 1, -1 do
        table.insert(taken[i][1], math.min(taken[i][2], #taken[i][1] + 1), taken[i][3])
    end
    taken = {}
end
extras.veiled = {} -- lists of an edition the player does not have: off whatever the settings are, by id
local function any_veiled()
    for _, on in pairs(extras.veiled) do
        if on == true then
            return true
        end
    end
    return false
end
local function gone(l, full, hidden)
    return l.cat ~= nil and extras.veiled[l.cat] == true or hidden and l.group == 2 and (l.toward == nil or full[l.toward] == true)
end
function extras.lines(pages, set)
    local hidden = extras.hidden(set)
    if not hidden and not any_veiled() then
        if extras.skip == nil then
            return false
        end
        give_back()
        extras.skip, last = nil, nil
        return true
    end
    local full, names = {}, {}
    for _, page in ipairs(pages) do
        for _, l in ipairs(page.tab and page.lines or {}) do
            if l.with ~= nil then
                full[l.cat] = l.green ~= nil and l.green.known == true and l.green.part >= 0.9999
            end
        end
    end
    local function name(l)
        if gone(l, full, hidden) then
            table.insert(names, l.cat or l.name)
        end
    end
    for _, page in ipairs(pages) do
        for _, l in ipairs(page.tab and page.lines or {}) do
            name(l)
        end
    end
    extras.each(name)
    table.sort(names)
    local now = table.concat(names, " ")
    if now == last then
        return false
    end
    give_back()
    last = now
    local skip, needed = {}, {}
    for _, page in ipairs(pages) do
        for i = page.tab and #page.lines or 0, 1, -1 do
            local l = page.lines[i]
            if gone(l, full, hidden) then
                l.n = nil -- nothing to say about it since last time
                skip[l.cat or l.name] = true
                table.insert(taken, { page.lines, i, l })
                table.remove(page.lines, i)
            elseif l.cat ~= nil then
                needed[l.cat] = true
            end
        end
    end
    for id in pairs(needed) do
        skip[id] = nil
    end
    extras.skip = skip
    return true
end

-- The hidden lines are still counted, for the cards on the map.
function extras.each(read)
    for _, t in ipairs(taken) do
        read(t[3])
    end
end
function extras.line_of(id)
    for _, t in ipairs(taken) do
        if t[3].cat == id then
            return t[3]
        end
    end
    return false
end

-- The first page: the closest spots, the search, and the lists that are almost done: all of them, or only those 100% needs.
local MOST = 11
extras.first = {
    { first = true, name = "Closest To You", cat = "near", hint = "Everything still to collect or do, the closest first." },
    { first = true, name = "Search", hint = "Find any entry by its name, or by the name of its subcategory.", action = "search" },
}
function extras.next(lines, pages, needed, set, note)
    local a, part = {}, {}
    if extras.all(set) then
        for _, page in ipairs(pages) do
            for _, l in ipairs(page.tab and page.lines or {}) do
                if l.gold ~= nil and l.gold.known and l.gold.part < 0.9999 then
                    table.insert(a, l)
                    part[l] = l.gold.part
                end
            end
        end
    else
        for _, l in ipairs(needed) do
            if not l.done and (set.story == true or l.cat ~= "mission" and l.cat ~= "task") then
                table.insert(a, l)
                part[l] = l.part or 0
            end
        end
    end
    table.sort(a, function(p, q)
        if part[p] == part[q] then
            return p.name < q.name
        end
        return part[p] > part[q]
    end)
    for i = #lines, 1, -1 do
        lines[i] = nil
    end
    for _, l in ipairs(extras.first) do
        if l.action ~= "search" or not extras.no_search then -- the wide menu has it above its categories
            table.insert(lines, l)
        end
    end
    if set.story ~= true then
        table.insert(lines, note)
    end
    for i = 1, math.min(MOST, #a) do
        table.insert(lines, a[i])
    end
    if #a == 0 then
        table.insert(lines, { name = "Everything Is Done", hint = "Nothing left that counts for 100%.", part = 1, value = "" })
    end
end

-- One list for all kinds of stunts: 100% wants any 300 of them.
-- The hidden lists leave the map and the minimap too. Which ones were on it is remembered, with their views, for later.
extras.aside = {}
local with = nil -- shades: what is on the map; off, back: takes a list off, brings lines back; mini: the minimap picks anew
function extras.use(host)
    with = host
end
function extras.away(id)
    return extras.skip ~= nil and id ~= nil and extras.skip[id] == true
end
function extras.map()
    if with == nil then
        return
    end
    if extras.skip == nil then
        local lines = extras.aside
        extras.aside = {}
        with.back(lines)
    else
        local back = {}
        for i = #extras.aside, 1, -1 do -- one that is not hidden any more
            if not extras.away(string.match(extras.aside[i], "^[^:]+")) then
                table.insert(back, 1, table.remove(extras.aside, i))
            end
        end
        if #back > 0 then
            with.back(back)
        end
        for i = #with.shades, 1, -1 do
            local s = with.shades[i]
            if string.sub(s.key, 1, 5) == "list-" and extras.away(s.cat.id) then
                table.insert(extras.aside, 1, s.cat.id .. ":" .. (s.view or 1))
                with.off(s.key)
            end
        end
    end
    with.mini()
end

extras.KINDS = { "jump", "base", "bridge", "knife" }
function extras.stunts(lists, folds)
    local cat = { id = "stunt", name = "Stunts", one = "Stunt", spots = {}, found = 0, total = 0, mixed = true, kinds = {} } -- kinds: the lists it is made of; each goes on the map by itself
    for _, id in ipairs(extras.KINDS) do
        folds.parents[id] = cat
        table.insert(cat.kinds, lists[id])
        for _, s in ipairs(lists[id].spots) do
            table.insert(cat.spots, s)
        end
    end
    lists.stunt = cat
end

return extras
