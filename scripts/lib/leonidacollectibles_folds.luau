--!nonstrict
-- Lists that fold: their entries lie under headings (the set of a trading card) that open and close.
-- Which list folds by what is all in BY; a list that is not in it stays as it is.

local folds = {}
local STEP = 16 -- as in leonidacollectibles_rows, which the tests in plain Lua cannot read

folds.parents = {} -- lists that are shown inside another one, by id (the kinds of stunts)
local function list_of(s)
    return folds.parents[s.cat.id] or s.cat
end
local KIND = { jump = { "Stunt Jumps", "Land the jump. The unique challenge of the jump is optional." }, base = { "Base Jumps", "Equip a parachute and jump from the marked location." },
    bridge = { "Under the Bridge", "Fly a plane or helicopter under each bridge." }, knife = { "Knife Flights", "Fly a plane on its side through the gap between the buildings." } }

-- The long lists: by type. The entries of a type are read out of one text when the list is opened first.
local GROUPS, KINDS = require("leonidacollectibles_groups"), require("leonidacollectibles_kinds")
local types = {}
local function type_of(s)
    local id = s.cat.id
    if types[id] == nil then
        types[id] = {}
        for one, n in string.gmatch(GROUPS[id].of, "(%S+):(%d+)") do
            types[id][one] = tonumber(n)
        end
        GROUPS[id].of = nil
    end
    local names = GROUPS[id].names
    return names[types[id][s.id] or #names]
end
local FIXED = { vehicle = KINDS.names, standout = GROUPS.standout.names, weapon = GROUPS.weapon.names, variant = GROUPS.variant.names, animal = GROUPS.animal.names }

folds.ids = { "waink", "race", "challenge", "stunt", "vehicle", "standout", "weapon", "variant", "animal", "watch",
    "cheat", "event", "armor", "package", "salon", "food", "store", "fuel", "money", "leisure", "scenery", "decor" } -- each with its switch in the settings, as "card"
local BY = {
    vehicle = function(s)
        return KINDS.names[KINDS.of[s.id] or #KINDS.names]
    end,
    standout = type_of, weapon = type_of, variant = type_of, animal = type_of,
    watch = function(s) -- the brand
        return string.match(folds.english[s] or s.name, "^(%S+)")
    end,
    stunt = function(s)
        return KIND[s.cat.id][1]
    end,
    card = function(s)
        return string.match(s.note or "", "^Set: ([^.]+)")
    end,
    waink = function(s)
        return s.group or folds.group(folds.english[s] or s.name)
    end,
    race = function(s)
        return s.group
    end,
    challenge = function(s)
        return s.group
    end,
}
for i = 11, #folds.ids do -- since 1.5: the entries say it themselves
    BY[folds.ids[i]] = BY.race
end
-- WAiNK locations: the game's groups, by the English name of a spot (its shown name can be in another language).
local WAINK = { Landmark = "Landmarks", Sign = "Curiosities", Statue = "Sculptures", Billboard = "Peewees Billboards", No = "No Flusher Tags" }
function folds.group(name)
    return WAINK[string.match(name or "", "^%a+")]
end
-- Words of a list that has groups, not sets.
local GROUP = { ["Open set"] = "Open group", ["Close set"] = "Close group", ["By set"] = "By group", ["All cards"] = "All entries", ["Card set, %d of %d collected"] = "Group, %d of %d done" }
local TYPE = { ["Open set"] = "Open group", ["Close set"] = "Close group", ["By set"] = "By type", ["All cards"] = "All", ["Card set, %d of %d collected"] = "Group, %d of %d collected" }
local WORDS = { vehicle = TYPE, standout = TYPE, weapon = TYPE, variant = TYPE, animal = TYPE, watch = TYPE, waink = { ["Open set"] = "Open group", ["Close set"] = "Close group", ["By set"] = "By group", ["All cards"] = "All entries",
    ["Card set, %d of %d collected"] = "Group, %d of %d done" }, race = GROUP, challenge = GROUP, stunt = GROUP }
for i = 11, #folds.ids do
    WORDS[folds.ids[i]] = TYPE
end
function folds.say(cat, text)
    return cat ~= nil and WORDS[cat.id] ~= nil and WORDS[cat.id][text] or text
end
-- A line about a heading.
function folds.about(head)
    if head.cat.id == "card" then
        return "Find all cards of any 15 of the 18 sets for 100%."
    elseif head.kind ~= nil then
        return KIND[head.kind.id][2]
    end
    return head.name == "Peewees Billboards" and "Open Mr. Enigma's sponsored post on *Snapmatic*, then scan the 4 billboards. If a billboard can't be scanned, open the post again." or nil
end
folds.english = {} -- the English names of entries that are shown in another language
local groups = {} -- by list: { order, by name }
local opened = {} -- by list, for those that are not in groups: the names of the headings that are open
folds.last = nil -- the entry the player is on: it stays picked when the list is made again
folds.off = {} -- lists the player wants without sets

function folds.on(cat)
    return cat ~= nil and BY[cat.id] ~= nil and not folds.off[cat.id]
end

local function of(cat)
    local g = groups[cat.id]
    if g == nil then
        g = { order = {}, by = {} }
        local low, high = math.huge, 0
        for _, s in ipairs(cat.spots) do
            local name = BY[cat.id](s) or "?"
            local head = g.by[name]
            if head == nil then
                head = { id = "x-fold-" .. name, head = true, fold = true, open = opened[cat.id] ~= nil and opened[cat.id][name] == true, name = name, cat = cat, nowhere = true, spots = {}, kind = cat.kinds and s.cat or nil }
                g.by[name] = head
                table.insert(g.order, head)
                head.no = #g.order
            end
            table.insert(head.spots, s)
            low, high = math.min(low, type(s[1]) == "number" and s[1] or -1), math.max(high, type(s[1]) == "number" and s[1] or 0)
        end
        if low >= 0 and high >= low and #g.order < 256 then -- which heading each entry has, by where its place starts: to work it out again costs too much for hundreds
            g.low, g.no, g.all = low, buffer.create((high - low) / STEP + 1), table.clone(g.order)
            for _, head in ipairs(g.order) do
                for _, s in ipairs(head.spots) do
                    buffer.writeu8(g.no, (s[1] - low) / STEP, head.no)
                end
            end
        end
        if FIXED[cat.id] ~= nil then
            g.order = {}
            for _, name in ipairs(FIXED[cat.id]) do
                if g.by[name] ~= nil then
                    table.insert(g.order, g.by[name])
                end
            end
        end
        groups[cat.id] = g
    end
    return g
end

-- The menu closed: the headings of all lists but this one (or nil) go, and are made again when they are needed.
function folds.rest(cat)
    for id, g in pairs(groups) do
        if cat == nil or id ~= cat.id then
            opened[id] = {}
            for name, head in pairs(g.by) do
                opened[id][name] = head.open or nil
            end
            if folds.last ~= nil and folds.last.fold and folds.last.cat.id == id then
                folds.last = nil
            end
            groups[id] = nil
        end
    end
end

-- Puts the headings into a list that is filtered and sorted already. The counts are of the whole set, whatever the filter;
-- a set without an entry to show is left out, and only an open one shows its entries. Card sets: the fewest missing come first, full ones last. The others stay where they are.
-- Gives back where the entry that was picked is now; if it is gone, the one that took its place in the set.
function folds.rows(cat, list, found)
    local g, mine = of(cat), {}
    for _, s in ipairs(list) do
        local head = if g.no ~= nil then g.all[buffer.readu8(g.no, (s[1] - g.low) / STEP)] else g.by[BY[cat.id](s) or "?"]
        local own = mine[head]
        if own == nil then
            own = {}
            mine[head] = own
        end
        own[#own + 1] = s
    end
    table.clear(list)
    for _, head in ipairs(g.order) do
        head.n, head.all, head.next = 0, #head.spots, nil
        for _, s in ipairs(head.spots) do
            if s.cat.needs_too ~= nil and s.cat.needs_too[s.id] ~= nil then
                head.all = head.all - 1 -- not available: it counts for nothing
            else
                head.n = head.n + (found[s[1] or s.id] == true and 1 or 0)
            end
        end
        head.part, head.value = head.n / math.max(head.all, 1), head.n .. "/" .. head.all
    end
    table.sort(cat.id == "card" and g.order or {}, function(a, b)
        local p, q = a.all - a.n, b.all - b.n
        if (p == 0) ~= (q == 0) then
            return q == 0
        elseif p ~= q then
            return p < q
        end
        return a.name < b.name
    end)
    local last, pick = folds.last, nil
    for _, head in ipairs(g.order) do
        if mine[head] ~= nil then
            table.insert(list, head)
            local top = #list
            pick = last == head and top or pick
            if head.open then
                for _, s in ipairs(mine[head]) do
                    table.insert(list, s)
                    pick = s == last and #list or pick
                end
            end
            if pick == nil and last ~= nil and not last.fold and list_of(last) == cat and g.by[BY[cat.id](last) or "?"] == head then
                pick = math.min(top + math.max(1, folds.rank or 1), #list)
            end
        end
    end
    return pick
end

-- Remembers the entry the player is on. i: where it is in the list.
function folds.keep(list, i)
    local s = list[i]
    folds.last, folds.rank = s, 1
    while s ~= nil and not s.fold and list[i - 1] ~= nil and not list[i - 1].fold do
        i, folds.rank = i - 1, folds.rank + 1
    end
end

-- Can this list have sets, wanted or not?
function folds.can(cat)
    return cat ~= nil and BY[cat.id] ~= nil
end

-- The set an entry belongs to, also while the list shows none.
function folds.set(s)
    local cat = list_of(s)
    return folds.can(cat) and WORDS[cat.id] ~= TYPE and BY[cat.id](s) or nil
end

-- How far the set of an entry is, for its card on the map: name, found, all. nil: its list has no sets.
function folds.count(s, found)
    local name = folds.set(s)
    if name == nil then
        return nil
    end
    local spots, n = of(list_of(s)).by[name].spots, 0
    for _, o in ipairs(spots) do
        n = n + (found[o[1] or o.id] == true and 1 or 0)
    end
    return name, n, #spots
end

-- For the search: the headings of a list, and the name of the one an entry is under, whether they are shown or not.
function folds.heads(cat)
    cat = folds.parents[cat.id] or cat
    return folds.can(cat) and of(cat).order or {}
end
function folds.kind(s)
    local cat = list_of(s)
    return folds.can(cat) and BY[cat.id](s) or nil
end

-- The heading an entry is under.
function folds.head(s)
    local cat = list_of(s)
    return folds.on(cat) and of(cat).by[BY[cat.id](s) or "?"] or nil
end

return folds
