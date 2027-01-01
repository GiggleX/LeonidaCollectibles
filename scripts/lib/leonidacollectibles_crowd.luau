--!nonstrict
-- The mod's own markers for its subcategories. The game takes about 2,450 markers in all, its own and those of other mods too (measured on
-- 29 December 2026; after that it says no, and every no still uses up a place in its store until it restarts), so we stay below that.
-- Two kinds: a supply that is parked far outside the map and that the add-on gives entries to while the map is open (leonidacollectibles_split),
-- and one marker for each entry close to the player, for the minimap.
local crowd: any = {
    all = 2350, -- markers in all, ours and the others': the game takes about 2,450. More when the add-on raised the limit (leonidacollectibles_limit)
    unknown = 350, -- taken as others' when the game's count can't be read
    spare = 40, -- for those on the minimap, a tour and such
    others = nil, -- markers that are not ours, as last read
    top = nil, -- ours, after the game or the memory said no: no more than this until the game restarts
    n = 0, -- how many the supply has
    near_n = 0, -- and how many are close to the player
}
local host: any = nil -- pins, more (one more in this tick?), emit, make, mini, player
local ids: { number }, style_of: { number } = {}, {} -- style 0: it goes
local have: { [number]: number } = {} -- by style, without those that go
local told, going, serial = 0, 0, 0 -- how many of the first ones the add-on knows; how many go; where the next one is parked
local PER_EVENT = 180

function crowd.use(h: any)
    host = h
end
-- How many markers the subcategories may have. extra: ours that are something else.
function crowd.room(extra: number): number
    local room = if crowd.others ~= nil then crowd.all - crowd.others else crowd.all - crowd.unknown
    if crowd.top ~= nil then
        room = math.min(room, crowd.top)
    end
    return math.max(room - math.max(extra, crowd.spare), 100)
end
-- How many the game's count leaves for others. used: the count, ours: all our markers. Only asked when nothing changed for a while.
function crowd.count(used: number?, ours: number)
    if used == nil or used < ours then
        return false -- not to be trusted
    end
    crowd.others = used - ours
    return true
end

-- The supply ------------------------------------------------------------------------------------
-- Which row of the add-on's table a marker has.
function crowd.row(id: number): number?
    return table.find(ids, id)
end
function crowd.id(i: number): number?
    return ids[i]
end
-- Is there one with the look of this style, and does the add-on know it?
function crowd.has(style: number): boolean
    return (have[style] or 0) > 0 and told == crowd.n
end
local function goes(i: number)
    local style = style_of[i]
    if style ~= 0 then
        have[style] -= 1
        style_of[i] = 0
        going += 1
    end
end
function crowd.forgot() -- the add-on knows none of them any more
    told = 0
end
-- Takes away those that go, a few a tick. The others keep their order: the add-on counts them.
local function take(since: number)
    local kept, done, out = 0, 0, {}
    local known = told
    for i = 1, crowd.n do
        local id, style = ids[i], style_of[i]
        if style == 0 and host.more(done, since) then
            host.pins.unpark(id)
            done += 1
            if i <= known then
                told -= 1
                table.insert(out, string.format("%x", id))
            end
        else
            kept += 1
            ids[kept], style_of[kept] = id, style
        end
    end
    for i = kept + 1, crowd.n do
        ids[i], style_of[i] = nil, nil
    end
    crowd.n = kept
    going -= done
    for from = 1, #out, PER_EVENT do
        host.emit("pins_less", { d = table.concat(out, " ", from, math.min(from + PER_EVENT - 1, #out)) })
    end
end
local function add(style: number): boolean
    local id = host.pins.park(style, 24576 + 32 * (serial % 64), 24576 + 32 * (serial // 64))
    if id == nil then
        return false
    end
    serial = (serial + 1) % 3200
    crowd.n += 1
    ids[crowd.n], style_of[crowd.n] = id, style
    have[style] = (have[style] or 0) + 1
    return true
end
local function tell()
    while told < crowd.n do
        local d = {}
        for i = told + 1, math.min(told + PER_EVENT, crowd.n) do
            table.insert(d, string.format("%x %x", ids[i], style_of[i]))
        end
        told += #d
        host.emit("pins_more", { d = table.concat(d, " ") })
    end
end
-- Every tick. target: how many there should be, most: from how many on some have to go. wants: { { style, entries } }, each needs one at least.
-- hold: only those. Returns "full" when the game takes no more, "memory" when there is none for more now.
local at_want = 1
function crowd.work(target: number, most: number, wants: { any }, total: number, hold: boolean): string?
    local since = host.now()
    if crowd.n - going > most then
        local left, used = crowd.n - going - target, {}
        for _, w in ipairs(wants) do
            used[w[1]] = true
        end
        for i = crowd.n, 1, -1 do
            local style = style_of[i]
            if left > 0 and style ~= 0 and (have[style] > 1 or not used[style]) then
                goes(i)
                left -= 1
            end
        end
    end
    if going > 0 then
        take(since)
        return nil -- never more than fit: the new ones come after them
    end
    local done, why = 0, nil
    local function one(style: number, must: boolean): boolean
        if not host.more(done, since) then
            return false
        elseif not must and done == 0 and host.no_memory() then
            why = "memory"
            return false
        elseif not add(style) then
            why = "full"
            return false
        end
        done += 1
        return true
    end
    for _, w in ipairs(wants) do
        if (have[w[1]] or 0) == 0 and not one(w[1], true) then
            break
        end
    end
    if not hold and why == nil and #wants > 0 then
        for _ = 1, #wants + 1 do -- about as many of each look as there are entries: then few have to change it
            local w = wants[at_want]
            if crowd.n >= target then
                break
            elseif w == nil then
                at_want = 1
                w = wants[1]
            end
            local quota = math.ceil(target * w[2] / math.max(1, total))
            while crowd.n < target and (have[w[1]] or 0) < quota and one(w[1], false) do
            end
            if (have[w[1]] or 0) < quota then
                break -- the next tick
            end
            at_want += 1
        end
    end
    tell()
    return why
end
function crowd.clear()
    for i = 1, crowd.n do
        host.pins.unpark(ids[i])
    end
    table.clear(ids)
    table.clear(style_of)
    table.clear(have)
    crowd.n, told, going = 0, 0, 0
    crowd.near_off()
end

-- Close to the player ---------------------------------------------------------------------------
-- A marker shows on the minimap up to about 35 m away. A few entries are looked at on every tick, and those close by have one.
local NEAR, KEEP, MOST, LOOK, MOVED, AGAIN = 120, 150, 60, 500, 10, 5 -- metres to get one and to lose it; markers; entries a tick; metres; seconds
local near: { [string]: any } = {} -- { id, style, x, y }
local scan: any, last_x, last_y, age, due = nil, 0, 0, 0, true
function crowd.look() -- something changed
    due = true
end
local function near_drop(key: string)
    host.pins.remove(near[key].id)
    near[key] = nil
    crowd.near_n -= 1
end
function crowd.near_off()
    for key in pairs(table.clone(near)) do
        near_drop(key)
    end
    scan, due = nil, true
end
function crowd.extra(out: { { number } }) -- those the add-on puts away while the map is open
    for _, m in pairs(near) do
        if m.style ~= nil then
            table.insert(out, { m.id, m.style })
        end
    end
end
function crowd.near_gone(s: any, i: number) -- this entry was found
    for key, m in pairs(near) do
        if m.s == s and m.i == i then
            near_drop(key)
            return
        end
    end
end
local function placed()
    local list, keep = scan.list, {}
    if #list > MOST then
        table.sort(list, function(a, b)
            return a.d < b.d
        end)
    end
    local since, done = host.now(), 0
    scan = nil
    for n, m in ipairs(list) do
        if n <= MOST then
            keep[m.key] = true
        end
    end
    for key in pairs(table.clone(near)) do
        if not keep[key] then
            near_drop(key)
        end
    end
    for n, m in ipairs(list) do
        if n > MOST then
            break
        elseif near[m.key] == nil then
            if not host.more(done, since) or not host.pins.ready(host.pins.list(m.s.spots[m.i]), m.found) then
                due = true -- the others the next time
                return
            end
            local id, style = host.make(m.s, m.i, m.found)
            if id == nil then
                return
            end
            near[m.key] = { id = id, style = style, s = m.s, i = m.i }
            crowd.near_n += 1
            done += 1
        end
    end
end
function crowd.near(shades: { any }, dt: number)
    age += dt
    if scan == nil then
        local x, y = host.player()
        if not due and age < AGAIN and (x - last_x) ^ 2 + (y - last_y) ^ 2 < MOVED * MOVED then
            return
        end
        due, age, last_x, last_y = false, 0, x, y
        scan = { row = 1, at = 1, list = {} }
    end
    local left, px, py = LOOK, last_x, last_y
    while left > 0 do
        local s = shades[scan.row]
        if s == nil then
            placed()
            return
        end
        local n = if s.all ~= nil and s.spots ~= nil then buffer.len(s.all) else 0
        local at, all = s.at, s.all
        local upto = math.min(n, scan.at + left - 1)
        for i = scan.at, upto do
            local dx, dy = buffer.readf32(at, i * 16 - 16) - px, buffer.readf32(at, i * 16 - 12) - py
            local d = dx * dx + dy * dy
            if d < KEEP * KEEP then
                local is = buffer.readu8(all, i - 1)
                if is ~= 0 and not (is == 2 and s.view == 1) and #scan.list < 400 then
                    local x, y = dx + px, dy + py
                    local key = string.format("%s/%d/%d/%.0f/%.0f", s.key, i, is, x, y)
                    if (d < NEAR * NEAR or near[key] ~= nil) and not (is == 1 and host.mini(s.spots[i])) then
                        table.insert(scan.list, { d = d, key = key, s = s, i = i, found = is == 2 })
                    end
                end
            end
        end
        left -= math.max(0, upto - scan.at + 1) + 5
        if upto >= n then
            scan.row, scan.at = scan.row + 1, 1
        else
            scan.at = upto + 1
        end
    end
end

-- Markers that are gone or look old -------------------------------------------------------------
-- The styles of these are made anew: their markers go. True: there were some.
function crowd.old(styles: { [number]: boolean }): boolean
    local any = false
    for i = 1, crowd.n do
        if styles[style_of[i]] then
            goes(i)
            any = true
        end
    end
    for key, m in pairs(table.clone(near)) do
        if m.style ~= nil and styles[m.style] then
            near_drop(key)
            due = true
        end
    end
    return any
end
-- Loading a save takes all markers away. One is looked at now and then; when it is gone, all are looked at, a few on every tick.
local check_at, check_in, lost = 0, 1, 0
function crowd.alive(dt: number): boolean -- true: a check goes on
    if check_at == 0 then
        check_in -= dt
        if check_in > 0 or crowd.n == 0 then
            return false
        end
        check_in = 1
        if style_of[1] == 0 or not host.pins.gone(ids[1]) then
            return false
        end
        check_at, lost = 1, 0
    end
    for _ = 1, 60 do
        if check_at > crowd.n then
            for key, m in pairs(table.clone(near)) do
                if host.pins.gone(m.id) then
                    near_drop(key)
                    due = true
                end
            end
            host.log("map: " .. lost .. " markers were gone, they are made again")
            check_at = 0
            return false
        end
        if style_of[check_at] ~= 0 and host.pins.gone(ids[check_at]) then
            goes(check_at)
            lost += 1
        end
        check_at += 1
    end
    return true
end
function crowd.check() -- the add-on says one is gone: all are looked at
    check_at, lost = if crowd.n > 0 then 1 else 0, 0
end

return crowd
