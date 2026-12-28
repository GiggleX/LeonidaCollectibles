-- What is found close by leaves the map at once: entries near the player are asked for twice a second, on top of the
-- round through all lists (one list each half second). Also which entries are the closest to another one.

local pack = require("completionist_pack")
local near = {}
local host = nil
local FAR = 250 -- metres; some things are shot from far away
local MOST = 40 -- entries in one go
local PARTS = 4 -- so many looks until every list was gone through once
local part, turn, full = 0, 0, 0
local close = {} -- by the place in host.lists: the entries of that list that are near

-- with: lists (those the game keeps), all (every list), found, at (the player's place or nil), spots (asks for some
-- entries of a list), list (asks for all of a list), done (after them), shown (is this list on the map?)
function near.use(with)
    host, close = with, {}
end

local function apart(s, x, y)
    if s.areas ~= nil then
        return pack.edge(s.areas, x, y)
    elseif s.nowhere or s.x == nil then
        return math.huge
    end
    return math.sqrt((s.x - x) ^ 2 + (s.y - y) ^ 2)
end

local with_areas = {} -- by list: does it have entries that are somewhere in an area?
local function areas_in(cat)
    if with_areas[cat] == nil then
        with_areas[cat] = false
        for _, s in ipairs(cat.spots) do
            with_areas[cat] = with_areas[cat] or s.areas ~= nil
        end
    end
    return with_areas[cat]
end

local function look(x, y)
    part = part % PARTS + 1
    for n, cat in ipairs(host.lists) do
        if n % PARTS + 1 == part then
            local few = {}
            if not cat.waiting then
                local areas, found = areas_in(cat), host.found
                local at = cat.at -- the places, in a list the game keeps (tools/pack.py)
                for _, s in ipairs(cat.spots) do
                    if not areas and at ~= nil and (math.abs(buffer.readf32(at, s[2]) - x) > FAR or math.abs(buffer.readf32(at, s[2] + 4) - y) > FAR) then
                        -- far away: most of them
                    elseif not found[s[1] or s.id] and apart(s, x, y) <= FAR then
                        table.insert(few, s)
                    end
                end
            end
            close[n] = #few > 0 and few or nil
        end
    end
end

-- Twice a second.
function near.tick()
    local x, y = host.at()
    if x == nil then
        return
    end
    look(x, y)
    turn = turn + 1
    local left, some = MOST, {}
    for n, cat in ipairs(host.lists) do
        local few = close[n]
        if few ~= nil and not cat.waiting then
            table.insert(some, cat)
            local now = {}
            for _, s in ipairs(few) do
                if not host.found[s.id] and #now < left then
                    table.insert(now, s)
                end
            end
            left = left - #now
            if #now > 0 then
                host.spots(cat, now)
            end
        end
    end
    -- Lists where the game only has a number, and those that belong together: the whole list, one of them each second.
    if turn % 2 == 0 and #some > 0 then
        full = full % #some + 1
        host.list(some[full])
    end
    host.done()
end

-- The closest entries of the other lists on the map that are not found yet. Nothing hidden, nothing without a place.
local WIDE = 3000 -- metres: further away is not close
function near.others(s, most)
    local best = {}
    local sx, sy = s.x, s.y
    if s.nowhere or sx == nil then
        return best
    end
    local found, lim = host.found, WIDE -- lim: as far as an entry may be to get into the list
    for _, cat in ipairs(host.all) do
        if cat ~= s.cat and not cat.missions and not cat.shop and (host.shown == nil or host.shown(cat)) then
            local at = cat.at
            for _, o in ipairs(cat.spots) do
                -- This looks at every entry there is, so the cheap questions come first: a field that is not there costs a step (BUILDING.md)
                local dx, dy
                if at ~= nil then
                    dx, dy = buffer.readf32(at, o[2]) - sx, buffer.readf32(at, o[2] + 4) - sy
                else
                    dx, dy = (o.x or 1e9) - sx, (o.y or 1e9) - sy
                end
                if dx < lim and dx > -lim and dy < lim and dy > -lim and not found[o[1] or o.id] and dx * dx + dy * dy < lim * lim
                    and not o.nowhere and o.areas == nil and not o.mission and not o.shop and not o.garment then
                    local d = math.sqrt(dx * dx + dy * dy)
                    local again = nil -- the same thing at several places: only the closest of them
                    for n, b in ipairs(best) do
                        if b.spot.cat == cat and b.spot.name == o.name then
                            again = n
                        end
                    end
                    if again ~= nil and best[again].far > d then
                        table.remove(best, again)
                        again = nil
                    end
                    if again == nil then
                        local at = #best + 1
                        while at > 1 and best[at - 1].far > d do
                            at = at - 1
                        end
                        table.insert(best, at, { spot = o, far = d })
                        best[most + 1] = nil
                    end
                    lim = #best == most and best[most].far or WIDE
                end
            end
        end
    end
    return best
end

return near
