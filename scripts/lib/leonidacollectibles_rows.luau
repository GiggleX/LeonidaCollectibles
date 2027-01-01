-- The entries of the lists. An entry is a table with only where its place starts: { at }. All its other fields are in
-- columns: one buffer or one table for each field, for all entries together. s.id, s.name, s.note = "..." and so on work as ever.
-- A table for each entry with its fields in it took more than 200 bytes each; now it is 64 and about 45 in the columns.
-- Ids, names and notes are three long texts, and a buffer says where each one ends: a text of its own takes 40 bytes more than its letters.
-- at: STEP bytes for each entry in rows.places: x, y, z and the distance (f32), so loops can read them without a call:
-- buffer.readf32(rows.places, s[1]) is s.x, buffer.readf32(rows.places, s[1] + rows.DIST) is s.dist. found[s[1]] is found[s.id], and quicker.

local rows = { DIST = 12, STEP = 16 }
local STEP, DIST = rows.STEP, rows.DIST

local cats, first = {}, {} -- the lists; how many entries come before each
local whose = nil -- number of an entry (from 0) -> the number of its list
local places = nil
-- A long text with a line for each value, and where each line ends. More of them, added later, are in a table.
local function lines(text)
    local n = 0
    for _ in string.gmatch(text, "[^\n]+") do
        n = n + 1
    end
    local ends, i = buffer.create(n * 4 + 4), 0
    for at in string.gmatch(text, "[^\n]+()") do
        i = i + 1
        buffer.writeu32(ends, i * 4, at)
    end
    return { text = text, ends = ends, n = n, all = n, more = {}, free = {} }
end
local function line(of, i) -- nil: 0, none
    if i > of.n then
        return of.more[i - of.n]
    end
    return if i > 0 then string.sub(of.text, buffer.readu32(of.ends, i * 4 - 4) + 1, buffer.readu32(of.ends, i * 4) - 1) else nil
end
local function put(of, at, was, value) -- at: the number an entry has now, was: the one it began with. Returns its new one.
    local own = at > of.n -- it had another one already: that place is used again
    if value == nil or value == line(of, was) then
        if own then
            of.more[at - of.n] = false
            table.insert(of.free, at)
        end
        return if value == nil then 0 else was
    end
    if not own then
        at = table.remove(of.free)
        if at == nil then
            of.all = of.all + 1
            at = of.all
            assert(at < 65536, "leonidacollectibles_rows: too many values")
        end
    end
    of.more[at - of.n] = value
    return at
end
local ids, names, notes = nil, nil, nil
local nth, first_nth = nil, nil -- number of an entry -> its own name in names, or 0; the same before the menu's language changed any
local keys = nil -- its code, or 0
local bits = nil
local BIT = { nowhere = 1, both = 2, twin = 4, kept = 8, rough = 16 } -- true or nil. rough: its height is only that of the closest place we know
-- Many entries, few or bigger values: a number of 2 bytes for the place in a table of the values.
local POOL = {}
for _, field in ipairs({ "names", "stat", "areas", "marks", "group" }) do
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
        return buffer.readf32(places, s[1] + axis)
    end
    local n = s[1] // STEP
    if field == "id" then
        return string.sub(ids.text, buffer.readu32(ids.ends, n * 4) + 1, buffer.readu32(ids.ends, n * 4 + 4) - 1)
    elseif field == "dist" then
        return buffer.readf32(places, s[1] + DIST)
    end
    if field == "cat" then
        return cats[buffer.readu8(whose, n)]
    elseif field == "name" then
        local own = line(names, buffer.readu16(nth, n * 2))
        if own then -- most have one of their own
            return own
        end
        local k = buffer.readu8(whose, n)
        return L(cats[k].one) .. " " .. n - first[k] + 1
    elseif field == "note" then
        return line(notes, buffer.readu16(notes.at, n * 2))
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
        buffer.writef32(places, s[1] + axis, value)
        return
    elseif field == "dist" then
        buffer.writef32(places, s[1] + DIST, value)
        return
    end
    local n = s[1] // STEP
    if field == "name" then
        buffer.writeu16(nth, n * 2, put(names, buffer.readu16(nth, n * 2), buffer.readu16(first_nth, n * 2), value))
        return
    elseif field == "note" then
        buffer.writeu16(notes.at, n * 2, put(notes, buffer.readu16(notes.at, n * 2), 0, value))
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
    whose, places = buffer.create(total), buffer.create(total * STEP)
    rows.places, rows.total = places, total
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
    local note_at = buffer.fromstring(t.at.note)
    t.at = nil
    t = file(7)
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
    t.few, t.areas = nil, nil
    wait(0)
    t = file(6)
    notes = lines(t.note)
    notes.at, note_at, t.note = note_at, nil, nil
    for field, values in pairs(t) do
        POOL[field].values = values
    end
    for _, pool in pairs(POOL) do
        pool.n = #pool.values
    end
    table.clear(t)
    wait(0)
    t = file(8)
    names = lines(t.names)
    nth, first_nth = buffer.fromstring(t.nth), buffer.fromstring(t.nth)
    t.names, t.nth = nil, nil
    wait(0)
    ids = lines(text.ids)
    text.ids = nil
    wait(0)
    local all, done, n = text.cats, 0, 0
    for k, cat in ipairs(all) do
        cats[k], first[k], cat.at = cat, n, places
        buffer.fill(whose, n, k, cat.n)
        cat.spots = table.create(cat.n)
        local by = codes[cat.id]
        for i = 1, cat.n do
            local s = setmetatable({ n * STEP }, entry)
            n = n + 1
            cat.spots[i] = s
            if by ~= nil then
                s.codes = by(s.id)
            end
        end
        done = done + cat.n
        cat.n = nil
        if done > 700 then
            done = 0
            wait(0)
        end
    end
    text.cats = nil
    rows.text, rows.ends = ids.text, ids.ends -- the id of entry number n (s[1] // STEP), without asking the entry: see leonidacollectibles_ticks
    return all
end

function rows.entry(n) -- number n, from 0
    local k = buffer.readu8(whose, n)
    return (cats[k].every or cats[k].spots)[n - first[k] + 1]
end

-- Its own name, or nil when it is called after its list and its number.
function rows.own_name(s)
    return line(names, buffer.readu16(nth, s[1] // STEP * 2)) or nil
end
-- rows.english[s]: its English name, when it has another one now. For entries with a name of their own. Nothing to write: it is kept anyway.
rows.english = setmetatable({}, {
    __index = function(_, s)
        if getmetatable(s) ~= entry then
            return nil
        end
        local was = buffer.readu16(first_nth, s[1] // STEP * 2)
        return if was ~= buffer.readu16(nth, s[1] // STEP * 2) then line(names, was) else nil
    end,
    __newindex = function() end,
})

-- How far a plain entry is from x, y, without a call for each of its fields: thousands are asked in one tick.
-- Nil: it has areas, no place, or (with hide) its list hides the places, so the usual way has to look.
function rows.far(at, x, y)
    local n = at // STEP
    if buffer.readu8(bits, n) % 2 == 1 or buffer.readu16(POOL.areas.at, n * 2) ~= 0 then
        return nil
    end
    return math.sqrt((buffer.readf32(places, at) - x) ^ 2 + (buffer.readf32(places, at + 4) - y) ^ 2)
end
-- Its distance as last written.
function rows.dist(s)
    return if type(s[1]) == "number" then buffer.readf32(places, s[1] + DIST) else s.dist
end
-- The closest first; the same distance by name, or by id. In a sort every field costs a call for each comparison, so straight from the column.
function rows.sort(list, by_name)
    local plain = true
    for _, s in ipairs(list) do
        plain = plain and type(s[1]) == "number"
    end
    local function tie(a, b)
        if by_name then
            return a.name < b.name
        end
        return a.id < b.id
    end
    table.sort(list, if plain then function(a, b)
        local p, q = buffer.readf32(places, a[1] + DIST), buffer.readf32(places, b[1] + DIST)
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
