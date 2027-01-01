-- Ticks for each savegame. Added to CompletionistVI for Leonida Collectibles.
-- Which save is loaded comes from the game's memory, only read: the name of the active save (SARC0000 to SARC0014 by hand,
-- SARC0015 the autosave) and a header of each save, which tells two saves in one slot apart. Nothing goes into a save.
-- When the game writes a save, the ticks of that moment are kept for it in our own file. When it loads one, they come back.
-- A new game does not load a save and does not tell anyone: the name of the save played before stays. What gives it away is the
-- game's total progress, which never goes down within one playthrough. Each save's progress is kept next to its ticks, and
-- ticks from further on than the game is now belong to another playthrough.
-- Addresses: VISE's docs/re/save-slots.md, build 1.0.2.1. In plain Lua, for tests/test_saves.py.

local saves = { cur = nil, active = false, fresh = false } -- fresh: a new game that was not saved yet

local ACTIVE, HEADERS, ONE, SLOTS = 0x78B4880, 0x78B4AD0, 0x138, 16
local SETTLE = 6 -- seconds after a write before its header counts as final

local host = nil -- log, keep_lines, get (all lines of a key), pack(ids, skip): the ticks there are now as text, known(ids): the list pack() goes by, unsure (ticked since the last save), load, picked(slot, own), saved(slot)
local ids = {} -- every id ever ticked; only grows, so the saves can name them by number
local kept = {} -- slot -> { print, ticks, at: the progress when it was saved, in percent, or nil }
local seen, writes, changed = nil, nil, {}
local since_write, name_was, loading, calm = nil, nil, false, 0
local LESS = 0.02 -- percent: progress is kept with two decimals
local DOUBT = 5 -- seconds a reading that would drop ticks has to stay the same
local doubt, asked_for, was_at, tidy = 0, false, nil, false -- asked_for: the game said it is loading a save
local came, came_at = nil, nil -- the slot that was loaded, until its ticks are there, and the count of writes then

-- The ticks there are now, without those in skip, as text: a bit for each id in ids, four of them in a character.
local function pack(skip)
    return host.pack(ids, skip)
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
    local lines, ats = {}, {}
    for slot = 0, SLOTS - 1 do
        local k = kept[slot]
        if k ~= nil then
            table.insert(lines, slot .. "|" .. k.print .. "|" .. k.ticks)
            if k.at ~= nil then -- a text of its own, so that an older version of the mod still reads the ticks
                table.insert(ats, slot .. "|" .. string.format("%.2f", k.at))
            end
        end
    end
    return host.keep_lines("save_ids", ids) and host.keep_lines("saves", lines) and host.keep_lines("save_at", ats)
end

local function put(slot, print, ticks, at) -- ticks: as text, from pack()
    kept[slot] = { print = print, ticks = ticks, at = at }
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
    if saves.fresh then
        return true -- a new game that was not saved yet: its ticks are kept with its first save
    elseif not saves.active or saves.cur == nil then
        return false
    end
    local k = kept[saves.cur]
    return put(saves.cur, k ~= nil and k.print or print_of(saves.cur) or "?", pack(host.unsure()), k ~= nil and k.at or was_at)
end

-- Do the ticks kept for this slot belong to another playthrough? now: the game's progress, nil when it gives none.
local function other(slot, now)
    local k = kept[slot]
    if now == nil then -- a new game may have no number yet; but if there never was one, nothing can be said
        return k ~= nil and (k.at or 0) > LESS
    elseif k ~= nil and k.at ~= nil then
        return now < k.at - LESS
    end
    return now <= LESS
end

local function loaded(slot, why, now)
    local print = print_of(slot) or "?"
    local k = kept[slot]
    saves.cur, saves.active, saves.fresh = slot, true, false
    if other(slot, now) then
        -- Not a load: a new game, which has no save yet. What is kept for the slot stays with the save in it.
        saves.fresh = not asked_for or (now or 0) < 1
        host.load({})
        host.log("save " .. slot .. " (" .. why .. ", " .. print .. "): progress " .. string.format("%.2f", now or 0) .. ", the ticks kept for it are from "
            .. (k ~= nil and k.at ~= nil and string.format("%.2f", k.at) or "an earlier game") .. ": " .. (saves.fresh and "a new game" or "another playthrough") .. ", it starts without ticks")
        if saves.fresh then
            saves.cur = nil
        else
            put(slot, print, "", now)
            host.picked(slot, false)
        end
        return
    end
    if k == nil then
        host.load(nil) -- the shared list, as from before this save was known
        host.log("save " .. slot .. " (" .. why .. ", " .. print .. ") is new here: it starts with the shared ticks")
        saves.changed()
        host.picked(slot, true)
        return
    end
    k.at = k.at or now
    local ticks = unpack_ticks(k.ticks)
    local n = 0
    for _ in pairs(ticks) do
        n = n + 1
    end
    host.load(ticks)
    host.log("save " .. slot .. " (" .. why .. ", " .. print .. ")" .. (k.print == print and "" or ", saved again without the mod or seen differently, was " .. k.print) .. ": " .. n .. " ticks")
    host.picked(slot, true)
end

local function written(slot, how, now)
    saves.cur, saves.active, saves.fresh = slot, true, false
    host.sure()
    local print = print_of(slot) or "?"
    host.log("saved to " .. slot .. " (" .. how .. ", " .. print .. "): ticks kept " .. tostring(put(slot, print, pack({}), now)))
    host.saved(slot)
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
    if not tidy then
        tidy = true
        saves.tidy()
    end
    local at = host.progress ~= nil and host.progress() or nil
    -- It went down: a new game, or another save. Or it was only late: nobody gets that far in half a second.
    -- was_at waits meanwhile, so a number that was only missing for a moment changes nothing.
    local jumped = was_at ~= nil and ((at or 0) < was_at - LESS or saves.fresh and (at or 0) > was_at + 5)
    if not jumped then
        was_at = at or was_at
    end
    for slot = 0, SLOTS - 1 do
        if now[slot] ~= seen[slot] then
            changed[slot] = 0
        end
    end
    seen = now
    -- The game may count a write while it loads a save. The ticks are still those of the save before then: first the ticks of the loaded
    -- one come, and only a write after that is one of its own. An autosave right after the load changes the name, so the first one counts.
    local held = asked_for and loading and name ~= nil
    if held then
        if came_at == nil then
            writes, came_at, changed = count, count, {}
        end
        came = count == came_at and name or came or name
    elseif count > writes then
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
                written(one, "header", at)
            elseif name ~= nil then
                written(name, "name", at)
            else
                host.log("a save was written, but which one is not known")
            end
            changed, name_was, loading, was_at = {}, name, false, at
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
    elseif name ~= nil and (loading or jumped) then
        why = "loaded"
    end
    if why ~= nil then
        local slot = held and came or name
        calm = calm + dt -- a write tells itself a moment later than the name
        doubt = other(slot, at) and doubt + dt or 0
        if calm >= 2 and (doubt == 0 or doubt >= DOUBT) then
            calm, doubt, loading, name_was, was_at = 0, 0, false, name, at
            loaded(slot, why, at)
            asked_for, was_at = false, at or saves.fresh and 0 or nil
        end
    else
        calm, doubt = 0, 0
    end
end

-- Every tick, also while the game loads.
function saves.wait_load()
    if call("SCRIPT::_SAVEGAME_IS_LOAD_PENDING", "->b") == true then
        if not loading then
            host.log("the game is loading a save")
        end
        loading, since_write, changed, asked_for, came, came_at = true, nil, {}, true, nil, nil
        return true
    end
    return false
end

function saves.loads()
    return loading == true
end

-- Once the slots were read: ticks for a slot that holds no save came there by an old mistake, and would wait for the next game in it.
function saves.tidy()
    local any, gone = false, false
    for slot = 0, SLOTS - 1 do
        any = any or print_of(slot) ~= nil
    end
    for slot = 0, SLOTS - 1 do
        if any and kept[slot] ~= nil and kept[slot].print == "?" and print_of(slot) == nil then
            kept[slot], gone = nil, true
        end
    end
    if gone then
        host.log("ticks kept for empty slots were taken out")
        store()
    end
end

function saves.use(h)
    host = h
    ids = host.get("save_ids")
    host.known(ids)
    for _, line in ipairs(host.get("saves")) do
        local slot, print, ticks = string.match(line, "^(%d+)|([^|]*)|(%x*)$")
        if slot ~= nil then
            kept[tonumber(slot)] = { print = print, ticks = ticks }
        end
    end
    for _, line in ipairs(host.get("save_at")) do
        local slot, at = string.match(line, "^(%d+)|([%d.]+)$")
        local k = slot ~= nil and kept[tonumber(slot)] or nil
        if k ~= nil then
            k.at = tonumber(at)
        end
    end
end

return saves
