-- Entries of a list that is not one of leonidacollectibles_rows, but still has many entries of the same kind: missables, missions, stores.
-- Such an entry is { id, false, number }: a number in second place would be taken for a place in leonidacollectibles_rows.
-- A field is a column for all of them. A table of its own with 15 fields takes 600 bytes,
-- with 17 it takes 1,100. s.name, s.note = "..." and so on work as ever, but pairs(s) and # do not.
-- In plain Lua, for the tests.

local slim = {}
local room_for = table.create or function() -- plain Lua has no such thing
    return {}
end
local NIL = {} -- nil was written over a field that has a usual value

-- usual: the values nearly all entries have, which take no room. filled: the fields that have a value in most entries.
-- many: about how many entries. made: fields that are worked out when they are asked for, field = function(entry).
-- Returns a function that makes an entry of a table with its fields.
function slim.kind(usual, filled, many, made)
    local columns, n = {}, 0
    made = made or {}
    for _, field in ipairs(filled) do
        columns[field] = room_for(many)
    end
    local function put(at, field, value)
        if value == usual[field] then
            value = nil
        elseif value == nil then
            value = NIL
        end
        local column = columns[field]
        if column == nil then
            if value == nil then
                return
            end
            column = {}
            columns[field] = column
        end
        column[at] = value
    end
    local entry = {}
    function entry.__index(s, field)
        if field == "id" then
            return s[1]
        end
        local column = columns[field]
        local value = column and column[s[3]]
        if value == nil then
            local make = made[field]
            if make ~= nil then
                return make(s)
            end
            return usual[field]
        elseif value == NIL then
            return nil
        end
        return value
    end
    function entry.__newindex(s, field, value)
        put(s[3], field, value)
    end
    return function(fields)
        n = n + 1
        for field, value in pairs(fields) do
            if field ~= "id" then
                put(n, field, value)
            end
        end
        return setmetatable({ fields.id, false, n }, entry)
    end
end

return slim
