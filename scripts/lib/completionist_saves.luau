-- Ticks for each savegame. Added to CompletionistVI for Leonida Collectibles.
-- Which save is loaded comes from the game's memory, only read: the name of the active save (SARC0000 to SARC0014 by hand,
-- SARC0015 the autosave) and a header of each save, which tells two saves in one slot apart. Nothing goes into a save.
-- When the game writes a save, the ticks of that moment are kept for it in our own file. When it loads one, they come back.
-- Addresses: VISE's docs/re/save-slots.md, build 1.0.2.1. In plain Lua, for tests/test_saves.py.

local saves = { cur = nil, active = false }

local ACTIVE, HEADERS, ONE, SLOTS = 0x78B4880, 0x78B4AD0, 0x138, 16
local SETTLE = 6 -- seconds after a write before its header counts as final

local host = nil -- log, keep_lines, get (all lines of a key), ticks (now), unsure (ticked since the last save), load
local ids, index = {}, {} -- every id ever ticked; only grows, so the saves can name them by number
local kept = {} -- slot -> { print, ticks }
local seen, writes, changed = nil, nil, {}
local since_write, name_was, loading, calm = nil, nil, false, 0

local HEX = "0123456789abcdef"
local function pack(ticks)
    local high, on = 0, {}
    for id in pairs(ticks) do
        if index[id] == nil then
            table.insert(ids, id)
            index[id] = #ids
        end
        on[index[id]] = true
        high = math.max(high, index[id])
    end
    local out = {}
    for from = 1, high, 4 do
        local n = (on[from] and 1 or 0) + (on[from + 1] and 2 or 0) + (on[from + 2] and 4 or 0) + (on[from + 3] and 8 or 0)
        out[(from + 3) / 4] = string.sub(HEX, n + 1, n + 1)
    end
    return table.concat(out)
end
local function unpack_ticks(text)
    local ticks = {}
    for i = 1, #text do
        local n = tonumber(string.sub(text, i, i), 16)
        for bit = 0, 3 do
            if n % 2 == 1 then
                local id = ids[(i - 1) * 4 + bit + 1]
                if id ~= nil then
                    ticks[id] = true
                end
            end
            n = math.floor(n / 2)
        end
    end
    return ticks
end

local function store()
    local lines = {}
    for slot = 0, SLOTS - 1 do
        local k = kept[slot]
        if k ~= nil then
            table.insert(lines, slot .. "|" .. k.print .. "|" .. k.ticks)
        end
    end
    return host.keep_lines("save_ids", ids) and host.keep_lines("saves", lines)
end

local function put(slot, print, ticks)
    kept[slot] = { print = print, ticks = pack(ticks) }
    return store()
end

-- The header of a slot as a short text, or nil when the slot is empty.
local function print_of(slot)
    local text = seen ~= nil and seen[slot] or nil
    if text == nil then
        return nil
    end
    local a, b, any = 7, 11, false
    for i = 1, #text do
        local c = string.byte(text, i)
        any = any or c ~= 0
        a, b = (a * 31 + c) % 4294967291, (b * 131 + c) % 2147483647
    end
    return any and string.format("%.0f.%.0f", a, b) or nil
end

local function active_slot(base)
    local b = vise.memory.read(base + ACTIVE, 16)
    local name = b ~= nil and buffer.readstring(b, 0, 8) or ""
    local n = string.match(name, "^SARC(%d%d%d%d)$")
    n = n ~= nil and tonumber(n) or nil
    return n ~= nil and n < SLOTS and n or nil
end

local function look(base)
    local all = {}
    for slot = 0, SLOTS - 1 do -- one at a time: VISE reads at most 4096 bytes in one go
        local b = vise.memory.read(base + HEADERS + slot * ONE + 8, 128)
        if b == nil then
            return nil
        end
        all[slot] = buffer.readstring(b, 0, 128)
    end
    return all
end

local function call(name, sig)
    local ok, v = pcall(vise.native.call, name, sig)
    if not ok then
        return nil
    end
    return v
end

-- Ticks changed by hand: they belong to the save you play from at once, so they are not lost when you stop without saving.
-- False: no save is known, and the caller keeps its one shared list.
function saves.changed()
    if not saves.active or saves.cur == nil then
        return false
    end
    local ticks, unsure = {}, host.unsure()
    for id in pairs(host.ticks()) do
        if not unsure[id] then
            ticks[id] = true
        end
    end
    local k = kept[saves.cur]
    return put(saves.cur, k ~= nil and k.print or print_of(saves.cur) or "?", ticks)
end

local function loaded(slot, why)
    local print = print_of(slot) or "?"
    local k = kept[slot]
    saves.cur, saves.active = slot, true
    if k == nil then
        host.load(nil) -- the shared list, as from before this save was known
        host.log("save " .. slot .. " (" .. why .. ", " .. print .. ") is new here: it starts with the shared ticks")
        saves.changed()
        return
    end
    local ticks = unpack_ticks(k.ticks)
    local n = 0
    for _ in pairs(ticks) do
        n = n + 1
    end
    host.load(ticks)
    host.log("save " .. slot .. " (" .. why .. ", " .. print .. ")" .. (k.print == print and "" or ", saved again without the mod or seen differently, was " .. k.print) .. ": " .. n .. " ticks")
end

local function written(slot, how)
    saves.cur, saves.active = slot, true
    host.sure()
    local print = print_of(slot) or "?"
    host.log("saved to " .. slot .. " (" .. how .. ", " .. print .. "): ticks kept " .. tostring(put(slot, print, host.ticks())))
end

-- Twice a second on the tick, with the player in the world. fell: the game's own counts went down, so another save is loaded.
function saves.look(dt, base, fell)
    if base == nil then
        return
    end
    local count = tonumber(call("VISE::_STORY_SAVE_WRITE_COUNT", "->u64"))
    local now, name = look(base), active_slot(base)
    if count == nil or now == nil then
        return
    end
    if seen == nil then
        seen, writes = now, count
    end
    if saves.wait_load() then
        return
    end
    for slot = 0, SLOTS - 1 do
        if now[slot] ~= seen[slot] then
            changed[slot] = 0
        end
    end
    seen = now
    if count > writes then
        writes, since_write = count, 0
    end
    if since_write ~= nil then
        since_write = since_write + dt
        if since_write >= SETTLE then
            since_write = nil
            -- The game sometimes makes its whole list of saves anew, and then every slot looks changed. One write is one slot,
            -- and an empty one is none: ticks must never go over those of another save.
            local one, n = nil, 0
            for slot in pairs(changed) do
                if print_of(slot) ~= nil then
                    one, n = slot, n + 1
                end
            end
            if n == 1 then
                written(one, "header")
            elseif name ~= nil then
                written(name, "name")
            else
                host.log("a save was written, but which one is not known")
            end
            changed, name_was, loading = {}, name, false
        end
        return
    end
    for slot, age in pairs(changed) do -- it changed without a write of ours: only looked up again
        changed[slot] = age + dt
        if age > 20 then
            changed[slot] = nil
        end
    end
    loading = loading or fell == true -- told only once
    local why = nil
    if name ~= nil and name ~= name_was then
        why = name_was == nil and "start" or "other name"
    elseif name ~= nil and loading then
        why = "loaded"
    end
    if why ~= nil then
        calm = calm + dt -- a write tells itself a moment later than the name
        if calm >= 2 then
            calm, loading, name_was = 0, false, name
            loaded(name, why)
        end
    else
        calm = 0
    end
end

-- Every tick, also while the game loads.
function saves.wait_load()
    if call("SCRIPT::_SAVEGAME_IS_LOAD_PENDING", "->b") == true then
        if not loading then
            host.log("the game is loading a save")
        end
        loading, since_write, changed = true, nil, {}
        return true
    end
    return false
end

function saves.use(h)
    host = h
    ids = host.get("save_ids")
    for i, id in ipairs(ids) do
        index[id] = i
    end
    for _, line in ipairs(host.get("saves")) do
        local slot, print, ticks = string.match(line, "^(%d+)|([^|]*)|(%x*)$")
        if slot ~= nil then
            kept[tonumber(slot)] = { print = print, ticks = ticks }
        end
    end
end

return saves
