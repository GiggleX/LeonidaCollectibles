-- What has to be taken at a gang operation, bank or shop for the game to count it, and what of it the game's own marks say is taken.
-- What is needed comes from leonidacollectibles_needs (facts from guides and the game files). An item only counts as taken when the game says so.
-- The marks: Save Garage's notes (GPL-3.0). In plain Lua, for tests/test_jobs.py.

local jobs = {}
local host = nil
local TEXTS = require("leonidacollectibles_texts")
local SAFES = require("leonidacollectibles_safes") -- place -> its safes, where that is certain
local GOES = require("leonidacollectibles_goes") -- gang operation -> the entries of its weapon, vehicle and watch

-- Banks and shops: the flags of a place. The other lists' needs are in leonidacollectibles_needs.
-- HIT: something was taken here; without it the other flags mean something else. ALL: the game counts the place as completed.
-- That says nothing about a vault: three banks completed in a save, with the game's own count of vaults at 0.
local HIT, ALL, TILLS, SAFE, VAULT = 0x80000, 0x80, 0x200, 0x400, 0x800
local EACH = { payday = "c |s ", smash = "d |k " }
-- kind: icon, name of the thing (nil: its own), what it is, the flag of it, more than one of it, the subcategory whose colour it has (nil: that of the icon)
local KINDS = {
    w = { "variant", nil, "Weapon variant" }, v = { "standout", nil, "Standout vehicle" }, t = { "watch", nil, "Luxury watch" },
    s = { "safeb", "Safe", "Cash", SAFE, "%d safes" }, c = { "payday", "Cash drawer", "Cash", TILLS }, b = { "bank", "Vault", "Cash", VAULT, nil, "vault" },
    k = { "safeb", "Back room safe", "Cash", SAFE }, d = { "smash", "What is on display", "Jewelry and goods" },
    r = { "stickup", "Cash register", "Cash", TILLS, "%d cash registers" }, l = { "safeb", "Lockbox", "Cash", nil, "%d lockboxes" },
}
-- The safes of an operation that leonidacollectibles_safes leaves out. The Weed Grow needs two and has two: the last two ids are one safe,
-- in two states of the trailer.
local ALSO = { ["g--1401-7123"] = "vd4e08e9fc8ab50fd v07ba1656ed174270 v7dcd239b5a61ebbe" }
-- Gangs: four slots a place. A slot gets its label once the player has seen the thing, and "taken" is a mark of its own.
local SLOTS = { 0x1a4b1e08, 0x28c1baf5, 0x76fb5767, 0x8544f3fa }
local TAKEN, LABEL = 0x0e3a164e, 0x6112a557
local LABELS = "111243eew 15c91700w 35c2bad6w 8081672cw 883fe265w b28b2416w daeefb4ew e5b9646bw f86189e0w fd6b9053w "
    .. "06986915v 207afff4v 214f74f7v 37704fa0v 39a9bae8v dd720568v f9b9ccb4v "
    .. "0368ccbet 415c4713t 6a3946aet 7966aa6at 9654ebf3t b0f0574at b92fdddbt cf04c5b9t ee789964t f68c21a0t "
    .. "03e1b604s 07f7d07as 128d726es 14992deds 15475845s 216552c8s 2ac63ae1s 3486022es 3825210as 39929752s 4397cd0ds 4f219949s 55ae97e0s 5a21ff87s 62594b3es 691bceb2s 6cec4eads 709d847as 71611173s 75bdc074s 7655311fs 81ea3213s 83e256d7s 9ba583f2s 9ca9a3d6s 9d77d30cs 9e0d9d1cs a0cc8099s a19135fbs a39646d3s af92fd7cs b394172fs b6fb4e0fs c0e4c7bas c7887cc1s c8134591s f01ba75cs"

local function has(flags, bit)
    return math.floor(flags / bit) % 2 == 1
end
local function nothing(flags)
    return not has(flags, ALL) and not has(flags, TILLS) and not has(flags, SAFE) and not has(flags, VAULT)
end

jobs.needs = {} -- for tests: what a place needs, before the list
local state = {} -- id -> what the game says: a letter for each slot of a gang, large when taken; or the flags of a place, as a number
local open_n = {} -- id -> how often in a row its safes were seen as taken. Just after loading it could still be the save before
local mine = {} -- id -> how many safes of a gang operation are marked. The game itself does not always count one that was emptied
local short = {} -- id -> { taken, all } for the row of the entry

-- with: stat(base, owner, slot) -> number, flags(place) -> number or nil, lists by id, found, L, F, language() -> its id, all from the big script
function jobs.use(with)
    host = with
    for _, id in ipairs({ "gang", "bank", "payday", "smash", "stickup", "drivethru" }) do
        host.lists[id].needs = true
    end
end
-- Another save.
function jobs.forget()
    state, short, open_n, mine = {}, {}, {}, {}
end

local function letter(hash)
    local at = hash ~= 0 and string.find(LABELS, string.format("%08x", hash), 1, true) or nil
    return at ~= nil and string.sub(LABELS, at + 8, at + 8) or "x"
end
local function items_of(s)
    return jobs.needs[s.id] or TEXTS.get("need", s.id) or EACH[s.cat.id]
end

-- Its safes are taken when the game counts the place as completed, or says so for the safe itself. Then they are ticked in the lists of the safes.
local function safes(s, mark, n)
    local ids = SAFES[s.id]
    if ids == nil or open_n[s.id] == false then
        return
    end
    local all = false
    if mark[1] == "ganglocationcleared" then
        all = n >= 1
        if not all and type(state[s.id]) == "string" then
            local _, got = string.gsub(state[s.id], "S", "")
            local _, need = string.gsub(ids, "%S+", "")
            all = got >= need
        end
    elseif mark[1] == "robbed" then
        local flags = host.flags(mark[2]) or 0
        all = has(flags, HIT) and (has(flags, ALL) or has(flags, SAFE) and string.find(ids, " ", 1, true) == nil) -- with two safes the flag may be for one of them
    end
    open_n[s.id] = all and (open_n[s.id] or 0) + 1 or 0
    if open_n[s.id] >= 3 then
        open_n[s.id] = false -- once: what the player takes away again stays away
        local list = {}
        for id in string.gmatch(ids, "%S+") do
            table.insert(list, id)
        end
        host.open(list, s.id)
    end
end

-- On the tick, with the list's own marks. mark: { base, qualifier, owner, at least }. robbed: how often it was robbed.
local function look(s, mark, robbed)
    if s.cat == nil or host.found[s[1] or s.id] and s.cat.id ~= "bank" then
        return
    end
    local now
    if mark[1] == "ganglocationcleared" then
        now = ""
        for _, slot in ipairs(SLOTS) do
            local taken, label = host.stat(TAKEN, mark[3], slot) >= 1, host.stat(LABEL, mark[3], slot) % 4294967296
            if taken or label ~= 0 then
                local one = letter(label)
                now = now .. (taken and string.upper(one) or one)
            end
        end
    elseif mark[1] == "robbed" then
        now = host.flags(mark[2]) or 0
        now = has(now, HIT) and now or 0
        if robbed >= 1 and nothing(now) then
            now = -1 -- it was robbed, but the game doesn't say what is gone
        end
    end
    local own = nil
    if mark[1] == "ganglocationcleared" then
        own = 0
        for id in string.gmatch(SAFES[s.id] or ALSO[s.id] or "", "%S+") do
            own = own + (host.found[id] and 1 or 0)
        end
    end
    if now ~= nil and (now ~= state[s.id] or own ~= mine[s.id]) then
        state[s.id], mine[s.id], short[s.id] = now, own, nil
    end
end
function jobs.look(s, mark, robbed)
    look(s, mark, robbed)
    safes(s, mark, robbed)
end

-- Taken (true), not taken (false), or not known (nil), for each of the things. And whether a safe only counts because it is marked.
local function marks(s, things)
    local out, now, ahead = {}, state[s.id], false
    if type(now) == "number" and now >= 0 then
        for i, o in ipairs(things) do
            local bit = KINDS[o.kind][4]
            if has(now, ALL) and o.kind ~= "b" then
                out[i] = true
            elseif bit ~= nil then
                out[i] = has(now, bit)
                if out[i] and o.n > 1 then
                    out[i] = nil -- some of them, and nothing says how many
                end
            elseif o.kind == "l" then -- the game has no flag for a lockbox: it is what is left when the rest is taken
                local rest = now ~= 0
                for j, other in ipairs(things) do
                    rest = rest and (j == i or KINDS[other.kind][4] ~= nil and other.n == 1 and has(now, KINDS[other.kind][4]))
                end
                if now == 0 or rest and o.n == 1 then
                    out[i] = false
                end
            elseif nothing(now) then
                out[i] = false -- nothing at all was taken here
            end
        end
    elseif type(now) == "string" and not s.cat.waiting then -- a slot without a label: the player has not even seen the thing
        local odd = string.find(now, "X", 1, true) ~= nil -- something is taken that has no known name
        for i, o in ipairs(things) do
            local n, nth, alike = 0, 0, true
            for j, other in ipairs(things) do
                if other.kind == o.kind then
                    n = n + 1
                    nth = nth + (j <= i and 1 or 0)
                    alike = alike and other.name == o.name and other.unsure == o.unsure
                end
            end
            local _, got = string.gsub(now, string.upper(o.kind), "")
            if o.kind == "s" and not odd and (mine[s.id] or 0) > got and got < n then
                got, ahead = math.min(mine[s.id], n), true
            end
            if got >= n then
                out[i] = true
            elseif alike and nth <= got then
                out[i] = true -- one of two safes: which one makes no difference
            elseif (got == 0 or alike) and not odd then
                out[i] = false
            end -- else: one of two weapons, and nothing says which
        end
        if odd then -- as many without a known name as there are things left: it is these
            local _, n = string.gsub(now, "X", "")
            local left, sure = {}, true
            for i, o in ipairs(things) do
                if out[i] == nil then
                    table.insert(left, i)
                    sure = sure and not o.unsure
                end
            end
            if sure and n == #left then
                for _, i in ipairs(left) do
                    out[i] = true
                end
            end
        end
    end
    if host.found[s[1] or s.id] then -- it counts as completed: everything that is needed for that was taken. A vault only has its own mark
        for i, o in ipairs(things) do
            if o.kind == "b" then
                out[i] = type(now) == "number" and now > 0 and out[i] or nil
                if out[i] == nil and type(now) == "number" and now > 0 then
                    out[i] = false
                end
            elseif not o.unsure then
                out[i] = true
            end
        end
        ahead = false
    end
    return out, ahead
end

-- The entry of each thing, for the menu to go to: ids by row, false where a thing has none. Of several safes in one row: all of them.
function jobs.goes(s)
    local text, out, safe = s.cat ~= nil and s.cat.needs and items_of(s) or nil, {}, 0
    local ids = {}
    for id in string.gmatch(text ~= nil and SAFES[s.id] or "", "%S+") do
        table.insert(ids, id)
    end
    for kind, name in string.gmatch((text or "") .. "|", "(%a)[ ?] ?([^|]*)|") do
        local to = false
        if kind == "s" or kind == "k" then
            local all = {}
            for _ = 1, tonumber(name) or 1 do
                safe = safe + 1
                table.insert(all, ids[safe])
            end
            to = #all > 0 and all or false
        elseif kind == "b" then
            to = { "vault" .. string.sub(s.id, 2) }
        elseif GOES[s.id] ~= nil and GOES[s.id][kind] ~= nil then
            to = { GOES[s.id][kind] }
        end
        table.insert(out, to)
    end
    return out
end

-- For the menu and the cards: rows { icon, name, kind, taken, unsure }, head ("2 of 4 taken"), done, note. nil: nothing is known.
function jobs.of(s)
    if s.cat == nil then
        return nil
    end
    local text = s.cat.needs and items_of(s) or nil
    if text == nil then
        return nil
    end
    local things = {}
    for kind, unsure, name in string.gmatch(text .. "|", "(%a)([ ?]) ?([^|]*)|") do
        local n = tonumber(name) -- a number: that many of them
        table.insert(things, { kind = kind, unsure = unsure == "?", name = n ~= nil and host.F(KINDS[kind][5], n) or name, n = n or 1 })
    end
    local out = { rows = {}, done = false }
    local got, all, open, maybe = 0, 0, false, false
    local taken, ahead = marks(s, things)
    for i, o in ipairs(things) do
        local k = KINDS[o.kind]
        -- a thing that may not be there at all only counts once it is taken
        if not o.unsure or taken[i] then
            all = all + o.n
            got = got + (taken[i] and o.n or 0)
            open = open or taken[i] == nil
        else
            maybe = true
        end
        local what = host.L(k[3])
        out.rows[i] = { icon = k[1], tint = host.tint and host.tint(k[6] or k[1]) or nil, name = o.name ~= "" and o.name or host.L(k[2] or k[3]), kind = o.unsure and not taken[i] and what .. ", " .. host.L("not certain") or what,
            taken = taken[i], unsure = o.unsure }
        out.partly = out.partly or taken[i] ~= nil -- something is known: the others say that they are not
    end
    if host.found[s[1] or s.id] then
        out.head, out.done, out.got = host.F("%d of %d taken", got, all), true, got -- the game counts it, whatever a vault says
    elseif open or all == 0 then
        out.head = all <= 1 and #things == 1 and host.L("1 thing") or host.F("%d things", math.max(all, #things))
        out.note = host.L("The game doesn't say which of these you have already taken.")
        local now = state[s.id]
        if type(now) == "string" and string.find(now, "X", 1, true) ~= nil and all > 0 then -- the game says how many
            local _, n = string.gsub(now, "[A-Z]", "")
            out.got = math.min(n, all)
            out.head, out.note = host.F("%d of %d taken", out.got, all), host.L("The game doesn't say which ones.")
        end
    else
        out.head, out.done = host.F("%d of %d taken", got, all), got >= all and not maybe and not ahead
        out.got = got
    end
    if ahead and out.note == nil then
        out.note = host.L("A safe is marked here that the game has not counted for the operation yet.")
    end
    if maybe and out.note == nil then
        out.note = host.L("The sources disagree on whether the things marked as not certain are needed.")
    end
    return out
end

-- "2 of 4 taken" for the row of an entry, once something is taken. Kept until the game says something else.
function jobs.short(s)
    if state[s.id] == nil or host.found[s[1] or s.id] then
        return nil
    end
    if short.lang ~= host.language() then
        short = { lang = host.language() }
    end
    if short[s.id] == nil then
        local o = jobs.of(s)
        short[s.id] = o ~= nil and (o.got or 0) > 0 and o.head or ""
    end
    return short[s.id] ~= "" and short[s.id] or nil
end
return jobs
