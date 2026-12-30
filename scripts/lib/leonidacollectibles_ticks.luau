-- What is found and what was ticked by hand, in one byte for each entry instead of two tables with every id in them.
-- Such a table takes 128 KB for up to 4,096 ids and 256 KB above that, and while it grows, the old and the new one are both there.
-- ticks.found and ticks.ticked still read and write like tables: found[id]. What is not among the entries of the lists
-- (missables, trophies, clothes, "not-" marks, ids of an older version) is in an ordinary table: it is few.
-- In the saved file everything stays as it was: ids as text. The numbers used here are never saved.
-- pairs() and table.clear() can't see into them: ticks.each(ticks.ticked) and ticks.clear().

local ticks = {}
local FOUND, HAND = 1, 2
local SLOTS = 8192 -- a power of two, above the number of entries

local lists = {} -- the entries of each list, in the order of their numbers
local before = {} -- the same order: how many entries come before the list
local first = {} -- list -> the number of its first entry
local size = 0
local state = buffer.create(0) -- number of an entry -> FOUND + HAND
local whose = buffer.create(0) -- number of an entry -> the place of its list in lists
local same = buffer.create(0) -- number of an entry -> the first entry with that id: itself, but for the few in two lists
local slots = buffer.create(SLOTS * 2) -- by the hash of an id: number + 1, or 0
local rest = { {}, {} } -- the ids that are no entries: FOUND, HAND
local joaat = vise.joaat

local function id_at(n)
    local k = buffer.readu8(whose, n)
    return lists[k][n - before[k] + 1][1]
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
            if type(id) ~= "string" then -- nil too: nothing, as in a table
                return id ~= nil and others[id] or nil
            end
            local at = joaat(id) % SLOTS
            local n = buffer.readu16(slots, at * 2)
            if n > 0 then
                local k = buffer.readu8(whose, n - 1)
                if lists[k][n - before[k]][1] ~= id then
                    n = (number(id) or -1) + 1
                end
            end
            if n == 0 then
                return others[id]
            end
            return buffer.readu8(state, n - 1) // bit % 2 == 1 or nil
        end,
        __newindex = function(_, id, on)
            local n = type(id) == "string" and number(id) or nil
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

-- all: every list with entries of the usual kind ({ id, ... }), once.
function ticks.use(all)
    size = 0
    for k, cat in ipairs(all) do
        first[cat], lists[k], before[k] = size, cat.spots, size
        size = size + #cat.spots
    end
    assert(size < SLOTS and #all < 256, "leonidacollectibles_ticks: more entries than it has room for")
    state, whose, same = buffer.create(size), buffer.create(size), buffer.create(size * 2)
    for k, cat in ipairs(all) do
        buffer.fill(whose, first[cat], k, #cat.spots)
    end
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
                for i, s in ipairs(cat.spots) do
                    local n, at = number(s[1])
                    if n == nil then
                        n = from + i
                        buffer.writeu16(slots, at * 2, n + 1)
                    end
                    buffer.writeu16(same, (from + i) * 2, n)
                end
            end
        end
    end
end

-- For loops over a whole list: is its entry i found? The same as found[id], without looking the id up.
function ticks.at(cat, i)
    return buffer.readu8(state, buffer.readu16(same, (first[cat] + i - 1) * 2)) % 2 == 1
end
-- The same without a call for each entry: state[same[from + i]] % 2 == 1. Only good until ticks.use(). nil: a list made of others.
function ticks.raw(cat)
    if first[cat] == nil then
        return nil
    end
    return state, same, first[cat] - 1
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
