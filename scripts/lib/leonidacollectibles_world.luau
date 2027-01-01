-- What was opened in the world, what the player owns, and what is complete. Added for Leonida Collectibles.
-- The game keeps a list of the containers that were opened: which model, and where. A SCOOP container that turns up in it while
-- the player stands beside it, or did since the last look, was opened just now, so it is ticked. To ask for the list takes up to
-- 3 ms of one frame, so it is only read while a container is close, once more after the player has left, and after loading. Those that were in it from the start are ticked once they
-- were in it three times in a row: right after loading it could still be the list of the save before. It isn't proven that the
-- game keeps every one of them for good, so one that is missing says nothing, and no tick is ever taken away.
-- The same list has the safes that were opened: a row at the place of the safe with the lowest flag set. That was seen in two saves, for two safes.
-- It only reads, at an address of build 1.0.2.1. use() gets the game's address only when the build is the right one.
-- In plain Lua, for tests/test_world.py.
local world = {}
local host = nil

-- Lists the game says one by one: checked with a player, name by name. false: ticked by hand again, and the log says what would
-- have been ticked. robbed: banks, payday loans, smash 'n' grabs and stick ups.
world.trust = { robbed = true, garage = true, gym = true, dive = true, wyman = true, hunting = true, egg = true }

-- Gym memberships: an item in the inventory, document_membership_gym_<name>. Names: Save Garage by NotHGM, GPL-3.0.
world.items = {
    ["gym-1408-1765"] = "ajax", ["gym--355-1513"] = "bayside", ["gym-1479-2641"] = "aichi", ["gym--1045--1273"] = "majestic_hotel",
    ["gym-1601-373"] = "ocean_beach", ["gym--1018--996"] = "vice7", ["gym--825--558"] = "zenith", ["gym-1906-1594"] = "zenith_y_hotel",
}
-- Garages: the game's own place, which has the flag 0x80 once it is yours.
world.places = {
    ["garage--1407--698"] = 0x1a31c7f5, ["garage-1825-1021"] = 0xb1d2df11, ["garage-1511-2053"] = 0x9eb155fe, ["garage--671-1386"] = 0x5eebe2fe,
    ["garage--978-1382"] = 0x6edea84d, ["garage--1365--378"] = 0x299521c5, ["garage--1820-442"] = 0x85091ad9, ["garage--2349--3426"] = 0x0c91daf5,
    ["garage--5450-3594"] = 0x0f5c8469, ["garage--343-1709"] = 0x42185437, ["garage--3989--3006"] = 0xf9a969e8, ["garage--3--1002"] = 0x48312f2f,
    ["garage--1709-2634"] = 0x95d1720a, ["garage--6626-3655"] = 0x70ddcd20, ["garage--2327--5702"] = 0xf4b14cd5, ["garage-1951-862"] = 0xdb6118b4,
    ["garage--1411--1281"] = 0xd831fcbc, ["garage--2920-4216"] = 0xc00677c7, ["garage-1655-443"] = 0x05ed16a9, ["garage--6836-17"] = 0x614fd9e8,
    ["garage--2681-4033"] = 0x9ba1aefe,
}
-- Hunting areas: the game's own place, which it knows as discovered or not. That record was not seen in a save yet.
world.hunting = {
    ["hunting-pelican-valley-hunting-spot"] = 0xdd135c71,
    ["hunting-bobcat-key-hunting-spot"] = 0xea4976dd,
    ["hunting-grassrivers-hunting-spot"] = 0xb96f952a,
    ["hunting-big-pine-hunting-spot"] = 0xc3dcaa04,
    ["hunting-gellhorn-hunting-spot"] = 0x9671cf2f,
    ["hunting-grayson-hunting-spot"] = 0xa043e2d3,
    ["hunting-moreau-hunting-spot"] = 0x71f40634,
}
-- Secrets with a place of their own that has the flag 0x80 once they are solved: both of Peewees Letters are one. The others have no record the mod can use.
world.eggs = { ["egg-peewees-letters"] = 0xd6626766, ["egg-peewees-letters-2"] = 0xd6626766 }
-- The unlock a garage waits for: the game's own id of the property (Save Garage by NotHGM, GPL-3.0). Those without a line have no known id.
world.sale = {
    ["garage--1407--698"] = 0xd11302f8, ["garage-1825-1021"] = 0x25797657, ["garage-1511-2053"] = 0x1d2920c4, ["garage--671-1386"] = 0xa5e222d4,
    ["garage--978-1382"] = 0x03a8c82a, ["garage--5450-3594"] = 0x3ce76600, ["garage--3989--3006"] = 0x3a65e599, ["garage--1709-2634"] = 0x846ae545,
    ["garage--6626-3655"] = 0x6b73f22b, ["garage-1951-862"] = 0x82398b06, ["garage--1411--1281"] = 0x6a1e2fa5, ["garage-1655-443"] = 0x72254fb4,
    ["garage--6836-17"] = 0x4035403b, ["garage--2681-4033"] = 0x7223969a,
}
-- Things with several codes, ticked once the game has all of them. Kenton's wrecks: their treasures. Wyman's cars: which car a
-- code belongs to is certain, but not which of its places, so all the places of a car are ticked together.
local whole = {
    ["r-nuestra_senora_de_la_etica_laxa"] = "52b83662 74265e93 a2f04a0d a539f30a ee45df9f",
    ["r-nuestra_senora_de_la_noche"] = "2b67b3f1 5e98f6be 6582624d ab4a4eeb ad2576d1 d6057100 df7ca845",
    ["r-urca_de_cinco_torres"] = "28b6d5cb 4254a188 52ca3266 6c8870a3 82c98b2b eed658e3",
    ["r-nuestra_senora_lujuriosa"] = "2e399177 653a219b 691fe532 6dab17f2 97b48f8b cb19ec97",
    ["r-urca_de_santa_sierra"] = "0f8ac5dd 2708959b 2b02365a 521b7e54 68e510ef c138c2c1",
    ["r-belpoint_strait"] = "3a2885ac 7be487ae 9d0dbea0 b2c303c7 e2e7de31",
    ["r-bobcat_dive_site"] = "23fa401d 4c26fa50 742f68c2 a437d1c4 ea7cbef6 fbb85986",
    ["r-nuestra_senora_del_ocio"] = "398596a0 4753323b 62d8e946 cd743e73",
    ["w-kit_car"] = "0860b7b9 19bdda73 50c8c888 abd9fea9 f6181328", ["w-mamba_gt"] = "33c441b0 a0159a4d d2637ee8 e821aa64",
    ["w-riata"] = "572e80f9 6c6cab75 cefaf090", ["w-transgressor"] = "459290fb 53c7ad65 b02ce62e",
}
-- The codes of a spot's wreck or car, and its name; the same table for all places of a car. nil: it has none.
function world.codes(id)
    local name = string.match(id, "^(w%-.+)_%d+$") or id
    local t = whole[name]
    if type(t) == "string" then
        local out = {}
        for code in string.gmatch(t, "%S+") do
            table.insert(out, tonumber(code, 16))
        end
        t = out
        whole[name] = t
    end
    return t, name
end

local LIST = 0x076D47D8 -- u32 room, u32 rows, u64 where they are
local ROW, SOME = 24, 160 -- a row: u64 model, 3 floats, flags. VISE reads at most 4096 bytes in one go
local MOST = 65536
local NEW = 10 -- places looked up in one tick
local BESIDE = 25 -- metres from the player
local REST = 5 -- seconds between two rounds
local STEP = 0.5 -- seconds between two looks at where the player is

local at, row, rows, wait, first, off, bad = nil, 0, 0, 0, true, false, 0
local known, now, seen, lines = {}, {}, {}, {}
local places, safe = {}, {} -- all containers and safes; which of them are safes
local count = 0
local here, beside, mine, step = {}, {}, {}, 0 -- containers close to the player: at the last look, since the last round began, and in the time before that
local old, rounds, strays = nil, 0, {} -- old: in the list since loading, not ticked yet; strays: opened where we have no place

-- with: spots, base() (the game's address, nil when it is another build), player() (x, y or nil), found, tick(spots, old), log
-- safes: more lists of spots
function world.use(with)
    host = with
    places = {}
    for _, s in ipairs(with.spots) do
        table.insert(places, s)
    end
    for _, list in ipairs(with.safes or {}) do
        for _, s in ipairs(list) do
            table.insert(places, s)
            safe[s.id] = true
        end
    end
    world.reset()
    off, seen = false, {}
end
-- Another save: what is in its list then was there before.
function world.reset()
    at, wait, first, known, now, lines, count = nil, 0, true, {}, {}, {}, 0
    old, rounds, strays = nil, 0, {}
    here, beside, mine, step = {}, {}, {}, 0
end

local function look_beside()
    local x, y = host.player()
    here = {}
    if x == nil then
        return
    end
    for _, s in ipairs(places) do
        local dx, dy = s.x - x, s.y - y
        if dx * dx + dy * dy <= BESIDE * BESIDE then
            table.insert(here, s.id)
            beside[s.id] = true
        end
    end
end
local function any(t)
    for _ in pairs(t) do
        return true
    end
    return false
end

local function is_scoop(b, o)
    local low = buffer.readu32(b, o)
    if low == 0x75b22870 then
        return buffer.readu32(b, o + 4) == 0x30c4edff
    end
    return low == 0x71c02112 and buffer.readu32(b, o + 4) == 0x37a9bc83
end
local function spot_at(x, y, z, is_safe)
    for _, s in ipairs(places) do
        if (safe[s.id] == true) == is_safe and math.abs(s.x - x) < 0.5 and math.abs(s.y - y) < 0.5 and math.abs(s.z - z) < 0.5 then
            return s
        end
    end
    return false
end

local function stop(why)
    off = true
    host.log("scoop: " .. why .. ": opened containers are ticked by hand")
end
local function start(base)
    local head = vise.memory.read(base + LIST, 16)
    if head == nil then
        bad = bad + 1
        if bad >= 5 then
            stop("the game's list can not be read")
        end
        return
    end
    local room = buffer.readu32(head, 0)
    local to = buffer.readu32(head, 8) + buffer.readu32(head, 12) * 4294967296
    rows = buffer.readu32(head, 4)
    -- numbers that can not be right: it is not the list
    if room > MOST or rows > room or rows > 0 and (to < 65536 or to >= 140737488355328 or to % 4 ~= 0) then
        stop("this does not look like the game's list")
        return
    end
    at, row, now, count = to, 0, {}, 0
    mine, beside = beside, {}
    for _, id in ipairs(here) do -- still there: what is opened from now on is for the next round
        beside[id] = true
    end
end

local function done()
    local before, ticked = {}, 0
    for id, s in pairs(now) do
        if first then
            table.insert(before, id)
            ticked = ticked + (host.found[id] and 1 or 0)
        elseif not known[id] then
            if host.found[id] then
                -- ticked already
            elseif mine[id] or beside[id] then
                host.tick({ s }, false)
            else
                table.insert(lines, "check: scoop: later in the list, but not near: " .. id)
            end
        end
        known[id] = true
    end
    if first then
        table.insert(lines, string.format("check: scoop: opened before: %d in the game's list, %d of them at our places, %d of those ticked. The list has %d rows", count, #before, ticked, rows))
        table.sort(before)
        for from = 1, #before, 8 do
            table.insert(lines, "check: scoop: opened before: " .. table.concat(before, " ", from, math.min(from + 7, #before)))
        end
    end
    if first then
        old = {}
        for _, id in ipairs(before) do
            old[id] = now[id]
        end
        for from = 1, #strays, 4 do -- none of our places: ordinary containers, or gaps in our list
            table.insert(lines, "check: scoop: no place of ours (model x y z flags): " .. table.concat(strays, "; ", from, math.min(from + 3, #strays)))
        end
        strays = {}
    elseif old ~= nil then
        rounds = rounds + 1
        local new = {}
        for id, s in pairs(old) do
            if now[id] == nil then
                old[id] = nil
            elseif rounds >= 2 and not host.found[id] then
                table.insert(new, s)
            end
        end
        if rounds >= 2 then
            old = nil
            if #new > 0 then
                host.tick(new, true)
            end
        end
    end
    first, at, wait = false, nil, REST
end

function world.tick(dt)
    if off then
        return
    elseif #lines > 0 then -- one a tick: VISE drops what is too much
        host.log(table.remove(lines, 1))
    end
    step = step - dt
    if step <= 0 then
        step = STEP
        look_beside()
    end
    if host.loading ~= nil and host.loading() then -- another save may come: who was near in this one says nothing about it
        beside, mine = {}, {}
    end
    if at == nil then
        wait = wait - dt
        if wait <= 0 and (first or old ~= nil or any(beside)) then
            wait = REST
            local base = host.base()
            if base ~= nil then
                start(base)
            end
        end
        return
    end
    if row >= rows then
        done()
        return
    end
    local n = math.min(SOME, rows - row)
    local b = vise.memory.read(at + row * ROW, n * ROW)
    if b == nil then -- the list has moved: again from the start
        at, wait, bad = nil, REST, bad + 1
        for id in pairs(mine) do
            beside[id] = true
        end
        if bad >= 5 then
            stop("the game's list can not be read")
        end
        return
    end
    local new = 0
    for i = 0, n - 1 do
        local o = i * ROW
        local scoop = is_scoop(b, o)
        if scoop or buffer.readu32(b, o + 20) % 2 == 1 then
            local x, y, z = buffer.readf32(b, o + 8), buffer.readf32(b, o + 12), buffer.readf32(b, o + 16)
            local key = string.format("%s %.1f %.1f %.1f", scoop and "c" or "s", x, y, z)
            if seen[key] == nil then
                if new >= NEW then
                    row = row + i -- the rest in the next tick
                    return
                end
                new = new + 1
                seen[key] = spot_at(x, y, z, not scoop)
            end
            count = count + (scoop and 1 or 0)
            local s = seen[key]
            if s then
                now[s.id] = s
            elseif first and #strays < 200 and scoop then
                table.insert(strays, string.format("%08x %.2f %.2f %.2f %x", buffer.readu32(b, o + 4), x, y, z, buffer.readu32(b, o + 20) % 256))
            end
        end
    end
    row, bad = row + n, 0
end

return world
