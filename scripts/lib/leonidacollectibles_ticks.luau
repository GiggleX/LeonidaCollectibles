-- What is found and what was ticked by hand, in one byte for each entry instead of two tables with every id in them.
-- Such a table takes 128 KB for up to 4,096 ids and 256 KB above that, and while it grows, the old and the new one are both there.
-- ticks.found and ticks.ticked still read and write like tables: found[id]. What is not among the entries of the lists
-- (missables, trophies, clothes, "not-" marks, ids of an older version) is in an ordinary table: it is few.
-- In the saved file everything stays as it was: ids as text. The numbers used here are never saved.
-- pairs() and table.clear() can't see into them: ticks.each(ticks.ticked) and ticks.clear().

local ticks = {}
local FOUND, HAND = 1, 2
local ROWS = require("leonidacollectibles_rows")
local STEP = ROWS.STEP
local SLOTS = 16384 -- a power of two, above the number of entries

local first = {} -- list -> the number of its first entry
local size = 0
local state = buffer.create(0) -- number of an entry -> FOUND + HAND
local text, ends = "", buffer.create(0) -- all ids after each other, and where each one ends
local same = buffer.create(0) -- number of an entry -> the first entry with that id: itself, but for the few in two lists
local slots = buffer.create(SLOTS * 2) -- by the hash of an id: number + 1, or 0
local rest = { {}, {} } -- the ids that are no entries: FOUND, HAND
local twins, odds = {}, {} -- list -> its entries that another list has as well; those that need more than a look
local joaat = vise.joaat

local function id_at(n)
    return string.sub(text, buffer.readu32(ends, n * 4) + 1, buffer.readu32(ends, n * 4 + 4) - 1)
end

-- The number of an id (from 0), or nil and the free slot it would have.
local function number(id)
    local at = joaat(id) % SLOTS
    while true do
        local n = buffer.readu16(slots, at * 2)
        if n == 0 then
            return nil, at
        elseif id_at(n - 1) == id then
            return n - 1
        end
        at = (at + 1) % SLOTS
    end
end
ticks.number = number

local function side(bit)
    local others = rest[bit]
    return setmetatable({}, {
        __index = function(_, id) -- number(id) written out: VISE counts every call, and this one comes for every entry
            if type(id) == "number" then -- an entry's s[1]: its place in leonidacollectibles_rows
                return buffer.readu8(state, buffer.readu16(same, id // STEP * 2)) // bit % 2 == 1 or nil
            elseif type(id) ~= "string" then -- nil too: nothing, as in a table
                return id ~= nil and others[id] or nil
            end
            local at = joaat(id) % SLOTS
            local n = buffer.readu16(slots, at * 2)
            if n > 0 then
                if string.sub(text, buffer.readu32(ends, n * 4 - 4) + 1, buffer.readu32(ends, n * 4) - 1) ~= id then
                    n = (number(id) or -1) + 1
                end
            end
            if n == 0 then
                return others[id]
            end
            return buffer.readu8(state, n - 1) // bit % 2 == 1 or nil
        end,
        __newindex = function(_, id, on)
            local n = type(id) == "number" and buffer.readu16(same, id // STEP * 2) or type(id) == "string" and number(id) or nil
            if n == nil then
                others[id] = on or nil
                return
            end
            local now = buffer.readu8(state, n)
            if (now // bit % 2 == 1) ~= (on == true) then
                buffer.writeu8(state, n, now + (if on then bit else -bit))
            end
        end,
    })
end
ticks.found, ticks.ticked = side(FOUND), side(HAND)

-- For lib/leonidacollectibles_saves.luau: its list of every id that was ever ticked, and the ticks as the text it keeps for a save,
-- a bit for each place in that list. ids: the list, which gets those it does not have yet at its end; what is in it stays where it is.
local place, more = nil, {} -- number of an entry -> its place in the list, or 0; the same for other ids, by id
function ticks.known(ids)
    place, more = buffer.create(size * 2), {}
    for i, id in ipairs(ids) do
        local n = number(id)
        if n ~= nil then
            buffer.writeu16(place, n * 2, i)
        else
            more[id] = i
        end
    end
end
local HEX = "0123456789abcdef"
function ticks.pack(ids, skip)
    local any, high = next(skip) ~= nil, 0
    local others = 0
    for _ in pairs(rest[HAND]) do
        others = others + 1
    end
    local on = buffer.create((#ids + size + others) // 4 + 1) -- 4 bits in each
    local function add(id, at)
        if at == 0 then
            table.insert(ids, id)
            at = #ids
        end
        local b = (at - 1) // 4
        buffer.writeu8(on, b, buffer.readu8(on, b) + 2 ^ ((at - 1) % 4))
        high = math.max(high, b + 1)
        return at
    end
    for n = 0, size - 1 do
        if buffer.readu8(state, n) >= HAND and not (any and skip[id_at(n)]) then
            local at = buffer.readu16(place, n * 2)
            at = add(at == 0 and id_at(n) or nil, at)
            buffer.writeu16(place, n * 2, at)
        end
    end
    for id in pairs(rest[HAND]) do
        if not skip[id] then
            more[id] = add(id, more[id] or 0)
        end
    end
    for b = 0, high - 1 do
        buffer.writeu8(on, b, string.byte(HEX, buffer.readu8(on, b) + 1))
    end
    return buffer.readstring(on, 0, high)
end

-- Ticked by hand, so found as well: one look at the id instead of two.
function ticks.add(id)
    local at = joaat(id) % SLOTS
    local n = buffer.readu16(slots, at * 2) - 1
    if n >= 0 and id_at(n) ~= id then
        n = number(id) or -1
    end
    if n >= 0 then
        buffer.writeu8(state, n, FOUND + HAND)
    else
        rest[FOUND][id], rest[HAND][id] = true, true
    end
end

-- all: every list with entries of leonidacollectibles_rows, once.
function ticks.use(all)
    size = 0
    for _, cat in ipairs(all) do
        local s = cat.spots[1] -- all of them: nothing is hidden yet
        assert(s == nil or s[1] == size * STEP, "leonidacollectibles_ticks: not in the order of leonidacollectibles_rows")
        first[cat] = size
        size = size + #cat.spots
    end
    assert(size < SLOTS and size == ROWS.total, "leonidacollectibles_ticks: more entries than it has room for")
    text, ends = ROWS.text, ROWS.ends
    state, same = buffer.create(size), buffer.create(size * 2)
    vise.wait(0) -- VISE stops a script that does too much at its start
    for round = 1, 2 do -- first the lists that count, then those that show some of them again
        local done = 0
        for _, cat in ipairs(all) do
            done = done + #cat.spots
            if done > 1500 then
                done = 0
                vise.wait(0)
            end
            if (cat.more == true) == (round == 2) then
                local from = first[cat] - 1
                for i = 1, #cat.spots do
                    local n, at = number(id_at(from + i))
                    if n == nil then
                        n = from + i
                        buffer.writeu16(slots, at * 2, n + 1)
                    else
                        twins[cat] = twins[cat] or {}
                        table.insert(twins[cat], from + i)
                    end
                    buffer.writeu16(same, (from + i) * 2, n)
                end
            end
        end
    end
end

-- How many of a list are found: without those that another list has as well, and with them. After every find this is asked for all lists,
-- so it looks at four entries at once. odd: from ticks.odd. counts(id): does one of these count?
function ticks.count(cat, odd, counts)
    if first[cat] == nil then
        return 0, 0
    end
    local at, last, n = first[cat], first[cat] + #(cat.every or cat.spots), 0
    while at + 4 <= last do
        n = n + bit32.band(buffer.readu32(state, at), 0x01010101) % 255 -- the sum of its four bytes
        at = at + 4
    end
    while at < last do
        n = n + buffer.readu8(state, at) % 2
        at = at + 1
    end
    for _, e in ipairs(odds[cat] or {}) do
        if buffer.readu8(state, e) % 2 == 1 and not counts(id_at(e)) then
            n = n - 1
        end
    end
    for _, e in ipairs(cat.off or {}) do -- hidden, or not available: they count for nothing (leonidacollectibles_veil)
        if buffer.readu8(state, e) % 2 == 1 then
            n = n - 1
        end
    end
    local own = n
    for _, i in ipairs(twins[cat] or {}) do -- their own byte stays 0
        local e = buffer.readu16(same, i * 2)
        if buffer.readu8(state, e) % 2 == 1 and (buffer.readu8(odd, e) == 0 or counts(id_at(e))) then
            n = n + 1
        end
    end
    return own, n
end

-- odd: ids that need more than a look (leonidacollectibles_linked). A byte for each entry, 1 for these, for loops over all: ticks.odd(ids)
function ticks.odd(ids)
    local is = buffer.create(size)
    for id in pairs(ids) do
        local n = number(id)
        if n ~= nil then
            buffer.writeu8(is, n, 1)
            for cat, from in pairs(first) do
                if n >= from and n < from + #(cat.every or cat.spots) then
                    odds[cat] = odds[cat] or {}
                    table.insert(odds[cat], n)
                end
            end
        end
    end
    return is
end

-- For loops over a whole list, without a call for each entry: state[same[s[1] // 16]] % 2 == 1. Only good until ticks.use().
-- nil: a list made of others.
function ticks.raw(cat)
    if first[cat] == nil then
        return nil
    end
    return state, same
end

-- Every id in it: for id in ticks.each(ticks.ticked) do
function ticks.each(of)
    local bit = if of == ticks.found then FOUND else HAND
    local n, id = -1, nil
    return function()
        while n < size - 1 do
            n = n + 1
            if buffer.readu8(state, n) // bit % 2 == 1 then
                return id_at(n)
            end
        end
        id = next(rest[bit], id)
        return id
    end
end

function ticks.clear()
    buffer.fill(state, 0, 0)
    table.clear(rest[FOUND])
    table.clear(rest[HAND])
end

return ticks
