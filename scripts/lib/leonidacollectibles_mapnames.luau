--!nonstrict
-- The names on the map, each once: a name has a number here, and the game's code for its text, if it has one. A table by name took
-- 128 KB for 2,100 names, and the names of the icons that are on the map another 64 KB: now it is 60 KB for both.
-- names.number(name) -> its number, from 1; names.of(number); names.code(number), names.set_code(number, code)
local names = {}
local SLOTS = 8192 -- a power of two; twice as many when it is three quarters full
local slots, codes = buffer.create(SLOTS * 2), buffer.create(1024 * 4)
local all: { string } = {}

local function slot_of(name: string): number -- where it is, or the free place it would have
    local at = vise.joaat(name) % SLOTS
    while true do
        local n = buffer.readu16(slots, at * 2)
        if n == 0 or all[n] == name then
            return at
        end
        at = (at + 1) % SLOTS
    end
end

function names.find(name: string): number?
    local n = buffer.readu16(slots, slot_of(name) * 2)
    return if n > 0 then n else nil
end
function names.number(name: string): number
    local at = slot_of(name)
    local n = buffer.readu16(slots, at * 2)
    if n > 0 then
        return n
    end
    n = #all + 1
    if n > 65000 then
        return 0 -- never seen: every language of the menu together has a third of it
    end
    all[n] = name
    buffer.writeu16(slots, at * 2, n)
    if n * 4 > buffer.len(codes) then
        local more = buffer.create(buffer.len(codes) + 1024 * 4)
        buffer.copy(more, 0, codes)
        codes = more
    end
    if n > SLOTS * 3 // 4 then
        SLOTS *= 2
        slots = buffer.create(SLOTS * 2)
        for i, one in ipairs(all) do
            buffer.writeu16(slots, slot_of(one) * 2, i)
        end
    end
    return n
end
function names.of(n: number): string?
    return all[n]
end
function names.code(n: number): number? -- the game's
    local code = if n > 0 then buffer.readu32(codes, n * 4 - 4) else 0
    return if code > 0 then code else nil
end
function names.set_code(n: number, code: number)
    if n > 0 then
        buffer.writeu32(codes, n * 4 - 4, code)
    end
end

return names
