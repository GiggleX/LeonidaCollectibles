-- The entries in little memory (tools/pack.py says how). What is kept in another form is read through here.
local pack = {}

-- { x, y, z, how far, x, ... } of an animal, all whole numbers: 2 bytes each instead of 16.
function pack.areas(a)
    local b = buffer.create(#a * 2)
    for i, v in ipairs(a) do
        buffer.writei16(b, i * 2 - 2, v)
    end
    return b
end

-- The same as a table again. What is one already stays.
function pack.list(a)
    if type(a) ~= "buffer" then
        return a
    end
    local out = table.create(buffer.len(a) / 2, 0)
    for i = 1, buffer.len(a) / 2 do
        out[i] = buffer.readi16(a, i * 2 - 2)
    end
    return out
end

-- How far it is to the edge of the closest area. Asked twice a second for each animal, so it makes no table.
function pack.edge(a, x, y)
    local best = math.huge
    if type(a) == "buffer" then
        for i = 0, buffer.len(a) - 1, 8 do
            best = math.min(best, math.sqrt((buffer.readi16(a, i) - x) ^ 2 + (buffer.readi16(a, i + 2) - y) ^ 2) - buffer.readi16(a, i + 6))
        end
        return best
    end
    for i = 1, #a, 4 do
        best = math.min(best, math.sqrt((a[i] - x) ^ 2 + (a[i + 1] - y) ^ 2) - a[i + 3])
    end
    return best
end

-- The codes of an entry: none, one (nearly all of them: as it is), or a table.
function pack.keys(keys)
    if #keys > 1 then
        return keys
    end
    return keys[1]
end

local one = { false }
local none = {}
-- To go through them. Read it at once: the table for one code is used again.
function pack.each(keys)
    if keys == nil then
        return none
    elseif type(keys) == "table" then
        return keys
    end
    one[1] = keys
    return one
end

return pack
