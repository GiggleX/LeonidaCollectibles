--!nonstrict
-- The Vehicles list as a place to look things up: categories, orders, the panel to pick them in, and the game's own descriptions.
-- Only for the wide menu. The descriptions are taken out of the player's game by install.bat (completionist_about_<language>.luau);
-- without them the menu leaves them out.
local cars = { panel = nil }

local KINDS = require("completionist_kinds")
local STATS = require("completionist_stats")
local TEXTS = require("completionist_texts")
-- by: which number of completionist_stats, short: how it stands below a tile
cars.orders = {
    { name = "Name" }, { name = "Category" },
    { name = "Speed", by = 1 }, { name = "Acceleration", by = 2 }, { name = "Asphalt Handling", by = 3 }, { name = "Off-Road Handling", by = 4 }, { name = "Strength", by = 5 },
    { name = "Off-road number", by = 6, short = "Off-road" }, { name = "Street number", by = 7, short = "Street" },
}
local COLS = 3
local host = nil -- { set, found, linked, L, keep, by_name }

function cars.use(with)
    host = with
end

function cars.on(cat)
    return cat ~= nil and cat.id == "vehicle"
end

-- What was picked, whatever stands in the settings file.
local function whole(v, low, high, start)
    return type(v) == "number" and v % 1 == 0 and v >= low and v <= high and v or start
end
function cars.load(saved, set)
    saved = type(saved) == "table" and saved or {}
    set.car_kind = whole(saved.car_kind, 0, #KINDS.names, 0) -- 0: all vehicles
    set.car_order = whole(saved.car_order, 1, #cars.orders, 1)
    set.car_up = type(saved.car_up) ~= "boolean" and set.car_order <= 2 or saved.car_up == true -- the lowest first, or A to Z
    set.car_filter = whole(saved.car_filter, 1, 3, 3)
end

function cars.kind(s)
    return KINDS.of[s.id] or #KINDS.names -- without one: Other
end
function cars.kind_name(s)
    return host.L(KINDS.names[cars.kind(s)])
end

-- list: what the filter let through. The category stays, in the order that was picked.
function cars.rows(list, cat)
    local set = host.set
    local out = {}
    for _, s in ipairs(list) do
        if set.car_kind == 0 or cars.kind(s) == set.car_kind then
            table.insert(out, s)
        end
    end
    host.by_name(out, cat)
    local rank, value, by, up = {}, {}, cars.orders[set.car_order].by, set.car_up
    for i, s in ipairs(out) do
        rank[s] = i
        if by ~= nil then
            value[s] = STATS[s.id] ~= nil and STATS[s.id][by] or nil
        else
            value[s] = set.car_order == 1 and i or cars.kind(s)
        end
    end
    table.sort(out, function(a, b)
        local x, y = value[a], value[b]
        if x == y then
            return rank[a] < rank[b]
        elseif x == nil or y == nil then -- without numbers: at the end, either way
            return y == nil
        elseif up then
            return x < y
        end
        return x > y
    end)
    table.clear(list)
    for i, s in ipairs(out) do
        list[i] = s
    end
end

-- The line below a tile's name.
function cars.value(s)
    local o = cars.orders[host.set.car_order]
    if o.by == nil then
        return cars.kind_name(s)
    end
    local v = STATS[s.id]
    if v == nil then
        return host.L("No stats")
    end
    return host.L(o.short or o.name) .. " " .. (o.by > 5 and tostring(v[o.by]) or string.format("%.1f", v[o.by] / 10))
end

-- The game's own description, in the menu's language if the game has it.
function cars.about(id)
    local lang = host.lang ~= nil and host.lang() or host.set.lang or "en"
    return TEXTS.get("about", id, lang) or lang ~= "en" and TEXTS.get("about", id, "en") or nil
end

-- The panel ---------------------------------------------------------------------------------

-- What can be picked: the categories that have a vehicle, then the orders.
local function cells(cat)
    local n, of, got, all = {}, {}, 0, 0
    for _, s in ipairs(cat.spots) do
        local k = cars.kind(s)
        of[k] = (of[k] or 0) + 1
        all = all + 1
        if host.linked.got(s.id, host.found) then
            n[k] = (n[k] or 0) + 1
            got = got + 1
        end
    end
    local kinds, orders = { { id = 0, name = "All vehicles", value = got .. "/" .. all } }, {}
    for k, name in ipairs(KINDS.names) do
        if of[k] ~= nil then
            table.insert(kinds, { id = k, name = name, value = (n[k] or 0) .. "/" .. of[k] })
        end
    end
    for k, o in ipairs(cars.orders) do
        orders[k] = { id = k, name = o.name }
    end
    return { kinds, orders }
end

function cars.open(cat)
    local p = { parts = cells(cat), part = 1, i = 1 }
    for i, c in ipairs(p.parts[1]) do
        if c.id == host.set.car_kind then
            p.i = i
        end
    end
    cars.panel = p
end
function cars.shut()
    cars.panel = nil
end

function cars.move(way)
    local p = cars.panel
    local n, col = #p.parts[p.part], (p.i - 1) % COLS
    if way == "left" then
        p.i = col > 0 and p.i - 1 or p.i
    elseif way == "right" then
        p.i = col < COLS - 1 and p.i < n and p.i + 1 or p.i
    elseif way == "down" then
        if p.i + COLS <= n then
            p.i = p.i + COLS
        elseif math.floor((p.i - 1) / COLS) < math.floor((n - 1) / COLS) then -- the last row is shorter
            p.i = n
        elseif p.part == 1 then
            p.part, p.i = 2, col + 1
        end
    elseif p.i > COLS then
        p.i = p.i - COLS
    elseif p.part == 2 then
        p.part, n = 1, #p.parts[1]
        p.i = math.min(n, math.floor((n - 1) / COLS) * COLS + col + 1)
    end
end

-- Takes what the player is on. The active order again: the other way around.
function cars.choose()
    local p, set = cars.panel, host.set
    local id = p.parts[p.part][p.i].id
    if p.part == 1 then
        set.car_kind = id
    elseif set.car_order == id then
        set.car_up = not set.car_up
    else
        set.car_order, set.car_up = id, id <= 2
    end
    cars.panel = nil
    host.keep()
end

function cars.filter(i)
    host.set.car_filter = i
    host.keep()
end

-- What the two buttons and the panel show.
function cars.model()
    local set, p, L = host.set, cars.panel, host.L
    local m = { up = set.car_up, open = p ~= nil,
        kind = L("Category") .. ": " .. L(set.car_kind == 0 and "All vehicles" or KINDS.names[set.car_kind]),
        order = L("Sort") .. ": " .. L(cars.orders[set.car_order].name) }
    if p ~= nil then
        m.parts = {}
        for n, part in ipairs(p.parts) do
            local out = { title = L(n == 1 and "Category" or "Sort by"), cells = {} }
            for i, c in ipairs(part) do
                local active = c.id == (n == 1 and set.car_kind or n == 2 and set.car_order)
                out.cells[i] = { name = L(c.name), value = c.value, on = p.part == n and p.i == i, active = active, arrow = n == 2 and active }
            end
            m.parts[n] = out
        end
    end
    return m
end

return cars
