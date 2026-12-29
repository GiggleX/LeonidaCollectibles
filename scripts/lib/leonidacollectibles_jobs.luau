-- What has to be taken at a gang operation, bank or shop for the game to count it, and what of it the game's own marks say is taken.
-- What is needed comes from leonidacollectibles_needs (facts from guides). An item only counts as taken when the game says so.
-- The marks: Save Garage's notes (GPL-3.0). In plain Lua, for tests/test_jobs.py.

local jobs = {}
local host = nil
local TEXTS = require("leonidacollectibles_texts")

-- Banks and shops: the flags of a place. The other lists' needs are in leonidacollectibles_needs.
-- HIT: something was taken here; without it the other flags mean something else. ALL: the game counts the place as completed.
-- That says nothing about a vault: three banks completed in a save, with the game's own count of vaults at 0.
local HIT, ALL, TILLS, SAFE, VAULT = 0x80000, 0x80, 0x200, 0x400, 0x800
local EACH = { payday = "c |s ", smash = "d |k " }
-- kind: icon, name of the thing (nil: its own), what it is, the flag of it
local KINDS = {
    w = { "weapon", nil, "Weapon variant" }, v = { "vehicle", nil, "Standout vehicle" }, t = { "watch", nil, "Luxury watch" },
    s = { "safe", "Safe", "Cash", SAFE }, c = { "payday", "Cash drawer", "Cash", TILLS }, b = { "bank", "Vault", "Cash", VAULT },
    k = { "safe", "Back room safe", "Cash", SAFE }, d = { "smash", "What is on display", "Jewelry and goods" },
}
-- Gangs: four slots a place. A slot gets its label once the player has seen the thing, and "taken" is a mark of its own.
local SLOTS = { 0x1a4b1e08, 0x28c1baf5, 0x76fb5767, 0x8544f3fa }
local TAKEN, LABEL = 0x0e3a164e, 0x6112a557
local LABELS = "6a3946aet 0368ccbet b0f0574at 9654ebf3t cf04c5b9t b92fdddbt 415c4713t ee789964t f68c21a0t 7966aa6at "
    .. "15c91700w e5b9646bw 883fe265w 06986915v f9b9ccb4v 214f74f7v "
    .. "c8134591s 3825210as 15475845s 4397cd0ds 83e256d7s 5a21ff87s 128d726es 39929752s 691bceb2s 81ea3213s f01ba75cs 14992deds 6cec4eads "
    .. "af92fd7cs a39646d3s 03e1b604s b394172fs 4f219949s 216552c8s"

local function has(flags, bit)
    return math.floor(flags / bit) % 2 == 1
end
local function nothing(flags)
    return not has(flags, ALL) and not has(flags, TILLS) and not has(flags, SAFE) and not has(flags, VAULT)
end

local state = {} -- id -> what the game says: a letter for each slot of a gang, large when taken; or the flags of a place, as a number
local known = false -- did any gang's slot ever say something? Before that, silence means nothing
local short = {} -- id -> { taken, all } for the row of the entry

-- with: stat(base, owner, slot) -> number, flags(place) -> number or nil, lists by id, found, L, F, language() -> its id, all from the big script
function jobs.use(with)
    host = with
    for _, id in ipairs({ "gang", "bank", "payday", "smash" }) do
        host.lists[id].needs = true
    end
end
-- Another save.
function jobs.forget()
    state, short, known = {}, {}, false
end

local function letter(hash)
    local at = hash ~= 0 and string.find(LABELS, string.format("%08x", hash), 1, true) or nil
    return at ~= nil and string.sub(LABELS, at + 8, at + 8) or "x"
end
local function items_of(s)
    return TEXTS.get("need", s.id) or EACH[s.cat.id]
end

-- On the tick, with the list's own marks. mark: { base, qualifier, owner, at least }. robbed: how often it was robbed.
function jobs.look(s, mark, robbed)
    if s.cat == nil or host.found[s.id] and s.cat.id ~= "bank" then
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
                known = true
            end
        end
    elseif mark[1] == "robbed" and s.cat.id ~= "stickup" and s.cat.id ~= "drivethru" then
        now = host.flags(mark[2]) or 0
        now = has(now, HIT) and now or 0
        if robbed >= 1 and nothing(now) then
            now = -1 -- it was robbed, but the game doesn't say what is gone
        end
    end
    if now ~= nil and now ~= state[s.id] then
        state[s.id], short[s.id] = now, nil
    end
end

-- Taken (true), not taken (false), or not known (nil), for each of the things.
local function marks(s, things)
    local out, now = {}, state[s.id]
    if type(now) == "number" and now >= 0 then
        for i, o in ipairs(things) do
            local bit = KINDS[o.kind][4]
            if has(now, ALL) and o.kind ~= "b" then
                out[i] = true
            elseif bit ~= nil then
                out[i] = has(now, bit)
            elseif nothing(now) then
                out[i] = false -- nothing at all was taken here
            end
        end
    elseif type(now) == "string" and known then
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
    if host.found[s.id] then -- it counts as completed: everything that is needed for that was taken. A vault only has its own mark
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
    end
    return out
end

-- For the menu and the cards: rows { icon, name, kind, taken, unsure }, head ("2 of 4 taken"), done, note. nil: nothing is known.
function jobs.of(s)
    if s.cat == nil then
        return nil
    elseif s.cat.id == "stickup" or s.cat.id == "drivethru" then
        return { rows = {}, note = host.L("It isn't clear yet what the game wants from a store. To be safe, take the register and the safe, if there is one.") }
    end
    local text = s.cat.needs and items_of(s) or nil
    if text == nil then
        return nil
    end
    local things = {}
    for kind, unsure, name in string.gmatch(text .. "|", "(%a)([ ?]) ?([^|]*)|") do
        table.insert(things, { kind = kind, unsure = unsure == "?", name = name })
    end
    local out = { rows = {}, done = false }
    local got, all, open, maybe = 0, 0, false, false
    local taken = marks(s, things)
    for i, o in ipairs(things) do
        local k = KINDS[o.kind]
        -- a thing that may not be there at all only counts once it is taken
        if not o.unsure or taken[i] then
            all = all + 1
            got = got + (taken[i] and 1 or 0)
            open = open or taken[i] == nil
        else
            maybe = true
        end
        local what = host.L(k[3])
        out.rows[i] = { icon = k[1], name = o.name ~= "" and o.name or host.L(k[2] or k[3]), kind = o.unsure and not taken[i] and what .. ", " .. host.L("not certain") or what,
            taken = taken[i], unsure = o.unsure }
        out.partly = out.partly or taken[i] ~= nil -- something is known: the others say that they are not
    end
    if host.found[s.id] then
        out.head, out.done, out.got = host.F("%d of %d taken", got, all), true, got -- the game counts it, whatever a vault says
    elseif open or all == 0 then
        out.head = #things == 1 and host.L("1 thing") or host.F("%d things", #things)
        out.note = host.L("The mod can't see which of these you have already taken.")
        local now = state[s.id]
        if type(now) == "string" and string.find(now, "X", 1, true) ~= nil and all > 0 then -- the game says how many
            local _, n = string.gsub(now, "[A-Z]", "")
            out.got = math.min(n, all)
            out.head, out.note = host.F("%d of %d taken", out.got, all), host.L("The game doesn't say which ones.")
        end
    else
        out.head, out.done = host.F("%d of %d taken", got, all), got >= all and not maybe
        out.got = got
    end
    if maybe and out.note == nil then
        out.note = host.L("The sources disagree on whether the things marked as not certain are needed.")
    end
    return out
end

-- "2 of 4 taken" for the row of an entry, once something is taken. Kept until the game says something else.
function jobs.short(s)
    if state[s.id] == nil or host.found[s.id] then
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
