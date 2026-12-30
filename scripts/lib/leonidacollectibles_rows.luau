-- The entries of the lists. An entry is a table with only its id and where its place starts: { id, at }. All its other fields are in
-- columns: one buffer or one table for each field, for all entries together. s.name, s.note = "..." and so on work as ever.
-- A table for each entry with its fields in it took more than 200 bytes each; now it is 80 and about 45 in the columns.
-- at: STEP bytes for each entry in rows.places: x, y, z (f32) and the distance (f64), so loops can read them without a call:
-- buffer.readf32(rows.places, s[2]) is s.x, buffer.readf64(rows.places, s[2] + rows.DIST) is s.dist.

local rows = { DIST = 12, STEP = 20 }
local STEP, DIST = rows.STEP, rows.DIST

local cats, first = {}, {} -- the lists; how many entries come before each
local whose = nil -- number of an entry (from 0) -> the number of its list
local places = nil
local nth, own_n = nil, 0 -- number of an entry -> the place of its own name in names, or 0
local names, english = {}, {} -- english: the name it had before the menu's language changed it
local keys = nil -- its code, or 0
local bits = nil
local BIT = { nowhere = 1, both = 2, twin = 4, kept = 8, rough = 16 } -- true or nil. rough: its height is only that of the closest place we know
-- Many entries, few or bigger values: a number of 2 bytes for the place in a table of the values.
local POOL = {}
for _, field in ipairs({ "note", "names", "stat", "areas", "marks", "group" }) do
    POOL[field] = { at = nil, values = {}, n = 0, of = {} }
end
-- Few entries: number -> value
local FEW = { key = {} } -- the others come with the first value: code, codes, place, item, burnt, left, marks_n, far_now
local AXIS = { x = 0, y = 4, z = 8 }
local L = nil

function rows.translate(f)
    L = f
end

local entry = {}
function entry.__index(s, field)
    local axis = AXIS[field]
    if axis ~= nil then
        return buffer.readf32(places, s[2] + axis)
    elseif field == "id" then
        return s[1]
    elseif field == "dist" then
        return buffer.readf64(places, s[2] + DIST)
    end
    local n = s[2] // STEP
    if field == "cat" then
        return cats[buffer.readu8(whose, n)]
    elseif field == "name" then
        local own = names[buffer.readu16(nth, n * 2)]
        if own then -- most have one of their own
            return own
        end
        local k = buffer.readu8(whose, n)
        return L(cats[k].one) .. " " .. n - first[k] + 1
    elseif field == "key" then
        local v = buffer.readu32(keys, n * 4)
        return if v > 0 then v else FEW.key[n]
    end
    local pool = POOL[field]
    if pool ~= nil then
        return pool.values[buffer.readu16(pool.at, n * 2)]
    end
    local bit = BIT[field]
    if bit ~= nil then
        return buffer.readu8(bits, n) // bit % 2 == 1 or nil
    end
    local few = FEW[field]
    return if few ~= nil then few[n] else nil
end
function entry.__newindex(s, field, value)
    local axis = AXIS[field]
    if axis ~= nil then
        buffer.writef32(places, s[2] + axis, value)
        return
    elseif field == "dist" then
        buffer.writef64(places, s[2] + DIST, value)
        return
    end
    local n = s[2] // STEP
    if field == "name" then
        local at = buffer.readu16(nth, n * 2)
        if at == 0 and value then
            own_n = own_n + 1
            at = own_n
            buffer.writeu16(nth, n * 2, at)
        end
        if at > 0 then
            names[at] = value or false
        end
        return
    elseif field == "key" then
        local plain = type(value) == "number" and value > 0 and value < 4294967296 and value % 1 == 0
        buffer.writeu32(keys, n * 4, if plain then value else 0)
        FEW.key[n] = if plain then nil else value
        return
    end
    local pool = POOL[field]
    if pool ~= nil then
        local i = 0
        if value ~= nil then
            i = pool.of ~= nil and pool.of[value] or 0
            if i == 0 then
                i = pool.n + 1
                assert(i < 65536, "leonidacollectibles_rows: too many values")
                pool.n, pool.values[i] = i, value
                if pool.of ~= nil then
                    pool.of[value] = i
                end
            end
        end
        buffer.writeu16(pool.at, n * 2, i)
        return
    end
    local bit = BIT[field]
    if bit ~= nil then
        assert(value == true or value == nil, field)
        local now = buffer.readu8(bits, n)
        if (now // bit % 2 == 1) ~= (value == true) then
            buffer.writeu8(bits, n, now + (if value then bit else -bit))
        end
        return
    end
    local few = FEW[field]
    if few == nil then
        if value == nil then
            return
        end
        few = {}
        FEW[field] = few
    end
    few[n] = value
end

-- total: how many entries there will be. translate: for the entries without a name of their own.
function rows.start(total, translate)
    L = translate
    whose, places, bits, keys = buffer.create(total), buffer.create(total * STEP), buffer.create(total), buffer.create(total * 4)
    rows.places, rows.total, rows.n = places, total, 0
    nth, names, english, own_n = buffer.create(total * 2), {}, {}, 0
    for _, pool in pairs(POOL) do
        pool.at = buffer.create(total * 2)
    end
end
-- The next list. Its entries are added right after it, one by one: rows.add(id, name or nil)
function rows.list(cat)
    table.insert(cats, cat)
    first[#cats] = rows.n
    cat.at = places
end
function rows.add(id, name)
    local n = rows.n
    rows.n = n + 1
    buffer.writeu8(whose, n, #cats)
    if name then
        own_n = own_n + 1
        names[own_n] = name
        buffer.writeu16(nth, n * 2, own_n)
    end
    return setmetatable({ id, n * STEP }, entry)
end
-- All are there: what was only needed to find the same value again goes.
function rows.done()
    for _, pool in pairs(POOL) do
        pool.of = nil
        pool.values = table.move(pool.values, 1, pool.n, 1, table.create(pool.n))
    end
end

-- All entries at once, made at build time (tools/bake_entries.py). The texts go into the columns as they are: no table is made
-- for anything that does not stay, so the start leaves no holes in the memory. wait: goes on in the next tick.
function rows.read(wait, codes)
    local function file(n)
        return require("leonidacollectibles_entries_" .. n)
    end
    local text = file(3)
    local total = 0
    for _, cat in ipairs(text.cats) do
        total = total + cat.n
    end
    rows.start(total, L)
    local at = 0
    for n = 1, 2 do
        local t = file(n)
        for i = 0, #t.places // 12 - 1 do -- the distance is between them
            buffer.writestring(places, at, string.sub(t.places, i * 12 + 1, i * 12 + 12))
            at = at + STEP
        end
        t.places = nil
        wait(0)
    end
    local t = file(4)
    keys, bits = buffer.fromstring(t.keys), buffer.fromstring(t.bits)
    t.keys, t.bits = nil, nil
    t = file(5)
    for field, pool in pairs(POOL) do
        pool.at = buffer.fromstring(t.at[field])
        pool.of = nil
    end
    for field, list in pairs(t.few) do
        FEW[field] = {}
        for i = 1, #list, 2 do
            FEW[field][list[i]] = list[i + 1]
        end
    end
    POOL.areas.values = {}
    for i, v in ipairs(t.areas) do
        POOL.areas.values[i] = buffer.fromstring(v)
    end
    t.at, t.few, t.areas = nil, nil, nil
    wait(0)
    t = file(6)
    for field, values in pairs(t) do
        POOL[field].values = values
    end
    for _, pool in pairs(POOL) do
        pool.n = #pool.values
    end
    table.clear(t)
    wait(0)
    local _, own_names = string.gsub(text.names, "[^\n]+", "")
    names = table.create(own_names)
    local id, name = string.gmatch(text.ids, "[^\n]+"), string.gmatch(text.names .. "\n", "([^\n]*)\n")
    local all, done = text.cats, 0
    for _, cat in ipairs(all) do
        rows.list(cat)
        cat.spots = table.create(cat.n)
        local by = codes[cat.id]
        for i = 1, cat.n do
            local own = name()
            local s = rows.add(id(), own ~= "" and own or nil)
            cat.spots[i] = s
            if by ~= nil then
                s.codes = by(s[1])
            end
        end
        done = done + cat.n
        cat.n = nil
        if done > 700 then
            done = 0
            wait(0)
        end
    end
    text.ids, text.names, text.cats = nil, nil, nil
    return all
end

-- Its own name, or nil when it is called after its list and its number.
function rows.own_name(s)
    return names[buffer.readu16(nth, s[2] // STEP * 2)] or nil
end
-- rows.english[s]: its English name, when it has another one now. For entries with a name of their own.
rows.english = setmetatable({}, {
    __index = function(_, s)
        return if getmetatable(s) == entry then english[buffer.readu16(nth, s[2] // STEP * 2)] or nil else nil
    end,
    __newindex = function(_, s, name)
        if next(english) == nil then
            english = table.create(own_n)
        end
        english[buffer.readu16(nth, s[2] // STEP * 2)] = name
    end,
})

-- How far a plain entry is from x, y, without a call for each of its fields: thousands are asked in one tick.
-- Nil: it has areas, no place, or (with hide) its list hides the places, so the usual way has to look.
function rows.far(at, x, y, hide)
    local n = at // STEP
    if buffer.readu8(bits, n) % 2 == 1 or buffer.readu16(POOL.areas.at, n * 2) ~= 0 or hide and cats[buffer.readu8(whose, n)].hidden then
        return nil
    end
    return math.sqrt((buffer.readf32(places, at) - x) ^ 2 + (buffer.readf32(places, at + 4) - y) ^ 2)
end
-- Its distance as last written.
function rows.dist(s)
    return if type(s[2]) == "number" then buffer.readf64(places, s[2] + DIST) else s.dist
end
-- The closest first; the same distance by name, or by id. In a sort every field costs a call for each comparison, so straight from the column.
function rows.sort(list, by_name)
    local plain = true
    for _, s in ipairs(list) do
        plain = plain and type(s[2]) == "number"
    end
    local function tie(a, b)
        if by_name then
            return a.name < b.name
        end
        return (a[1] or a.id) < (b[1] or b.id)
    end
    table.sort(list, if plain then function(a, b)
        local p, q = buffer.readf64(places, a[2] + DIST), buffer.readf64(places, b[2] + DIST)
        return if p == q then tie(a, b) else p < q
    end else function(a, b)
        local p, q = a.dist, b.dist
        return if p == q then tie(a, b) else p < q
    end)
end

-- For loops over many: these are the fields themselves.
function rows.bits()
    return bits
end

return rows
