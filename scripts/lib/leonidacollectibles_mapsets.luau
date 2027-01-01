--!nonstrict
-- Which subcategories are on the map, for each savegame. In plain Lua, for tests/test_mapsets.py.
-- What is switched belongs to the save that is played at once, as with the marks. A save takes it along into its slot, a load brings it back.
-- Kept under "maps": a line with the ids, then one for each slot, "3|0120": a character for each id, 0: off, else its view.
local mapsets = { early = false } -- early: something was switched before it was known which save is played

local SLOTS = 16
local host = nil -- get (the lines of a key), keep_lines, log, now(): the lines "book:1" there are now, apply(lines)
local ids, at = {}, {}
local slots = {} -- slot -> text
local all = "all-100" -- everything for 100%: the one line without a view

local function pack(lines)
    local view = {}
    for _, line in ipairs(lines) do
        local id, v = string.match(line, "^(%a+):([123])$")
        if line == all then
            id, v = all, "1"
        end
        if id ~= nil then
            if at[id] == nil then
                table.insert(ids, id)
                at[id] = #ids
            end
            view[id] = v
        end
    end
    local out = {}
    for _, id in ipairs(ids) do
        table.insert(out, view[id] or "0")
    end
    return table.concat(out)
end
local function unpack_lines(text)
    local lines = {}
    for i = 1, #text do
        local v, id = string.sub(text, i, i), ids[i]
        if v ~= "0" and id ~= nil then
            table.insert(lines, id == all and all or id .. ":" .. v)
        end
    end
    return lines
end
-- The same subcategories in both texts? One is shorter when it is from before an id was added.
local function same(a, b)
    for i = 1, math.max(#a, #b) do
        if (i <= #a and string.sub(a, i, i) or "0") ~= (i <= #b and string.sub(b, i, i) or "0") then
            return false
        end
    end
    return true
end
local function store()
    local lines = { table.concat(ids, " ") }
    for slot = 0, SLOTS - 1 do
        if slots[slot] ~= nil then
            table.insert(lines, slot .. "|" .. slots[slot])
        end
    end
    return host.keep_lines("maps", lines)
end

-- Something was switched: it is the selection of this slot. Nil: no save is known, or a new game that was not saved yet.
function mapsets.changed(slot, known)
    if slot == nil then
        mapsets.early = mapsets.early or not known
        return
    end
    local text = pack(host.now())
    if slots[slot] == nil or not same(slots[slot], text) then
        slots[slot] = text
        store()
    end
end
-- The game saved to this slot.
function mapsets.written(slot)
    mapsets.early = false
    mapsets.changed(slot, true)
end
-- The game loaded this slot. own: what is kept for it is from the game in it.
function mapsets.loaded(slot, own)
    local text = slots[slot]
    if text == nil or not own or mapsets.early then
        mapsets.written(slot)
        return
    end
    if not same(text, pack(host.now())) then
        local lines = unpack_lines(text)
        host.log("save " .. slot .. ": its own subcategories go on the map, " .. #lines)
        host.apply(lines)
    end
end

function mapsets.use(h)
    host = h
    local lines = host.get("maps")
    if #lines == 0 then -- from before 1.5.1 there was one selection for all saves: each starts with it
        local text = pack(host.now())
        for slot = 0, SLOTS - 1 do
            slots[slot] = text
        end
        store()
        return
    end
    for id in string.gmatch(lines[1], "%S+") do
        table.insert(ids, id)
        at[id] = #ids
    end
    for i = 2, #lines do
        local slot, text = string.match(lines[i], "^(%d+)|([0123]*)$")
        if slot ~= nil then
            slots[tonumber(slot)] = text
        end
    end
end

return mapsets
