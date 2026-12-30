--!nonstrict
-- More places than markers: the game takes about 2,450 markers in all, its own and those of other mods too (measured on
-- 29 December 2026; after that it says no, and every no still uses up a place in its store until it restarts). So we stay below that, and
-- once the lists on the map have more places than fit, places of the same list that are close together share a marker. Only as far as needed,
-- never close to the player, and never further apart than crowd.far (or none at all: a setting). What still doesn't fit is left out, the farthest first. This file only decides who shares; the main script makes the markers.
local crowd = {
    on = false, -- some share now
    all = 2350, -- markers in all, ours and the others': the game takes about 2,450. More when the add-on raised the limit (leonidacollectibles_limit)
    unknown = 350, -- taken as others' when the game's count can't be read
    spare = 40, -- for those on the minimap, a tour and such
    moved = 300, -- metres: decide again
    far = 100, -- metres: no two places in one marker are further apart than this. Easy to change
    near = 2000, -- metres around the player: all single, as the minimap only ever shows single ones
    combine = true, -- false: every marker stays a single one, and what doesn't fit is left out
    others = nil, -- markers that are not ours, as last read
    top = nil, -- ours, after the game or the memory said no: no more than this until the game restarts
    try = 1, -- of APART
    apart = 0, -- metres: how far those that share are apart now
}
-- What is tried, one after the other: how far apart those that share may be.
local STEPS, APART = { 5, 10, 20, 30, 40, 50, 75, 100, 150, 200, 300 }, {}
local function tries()
    table.clear(APART)
    for _, far in ipairs(STEPS) do
        if far < crowd.far then
            table.insert(APART, far)
        end
    end
    table.insert(APART, crowd.far)
end
local NONE = 65535

-- How many markers the lists may have. extra: ours that are not from lists.
function crowd.room(extra: number): number
    local room = if crowd.others ~= nil then crowd.all - crowd.others else crowd.all - crowd.unknown
    if crowd.top ~= nil then
        room = math.min(room, crowd.top)
    end
    return math.max(room - math.max(extra, crowd.spare), 100)
end

-- The same without what is kept free, for the player to see: all that ours may be.
function crowd.most(): number
    local room = crowd.all - (crowd.others or crowd.unknown)
    return math.max(if crowd.top ~= nil then math.min(room, crowd.top) else room, 100)
end

-- How many the game's count leaves for others. used: the count, ours: all our markers. Only asked when nothing changed for a while.
function crowd.count(used: number?, ours: number)
    if used == nil or used < ours then
        return false -- not to be trusted
    end
    crowd.others = used - ours
    return true
end

-- The first place in each cell of the map, by a number made of the cell's: two cells can share one, then the places of both are looked at.
-- Buffers, used again for every try: a table took 64 KB, and new ones each time leave a megabyte behind.
local HEADS = 16384
local cells, chain = buffer.create(HEADS * 2), buffer.create(0)
local function cell(gx: number, gy: number): number
    return (gx * 73 + gy * 1021) % HEADS * 2
end
local plan: any = nil -- { rows = { { list, first } }, n, x, y (buffers), lead, next, num (buffers), made }
local job: any = nil

-- lists: { at = { x, y, z, r, ... }, skip = function(i) or nil, done = function(i), kind = function(i) } each with its places in order.
-- quota: only with splitting on the open map (leonidacollectibles_split). How many markers each group of places has, by its number; group: which
-- group each place is in (255: none). Then nobody shares, and each group's markers go to its places closest to the player.
function crowd.start(lists: { any }, room: number, px: number, py: number, quota: { [number]: number }?, group: buffer?)
    tries()
    local n, rows = 0, {}
    for _, l in ipairs(lists) do
        table.insert(rows, { list = l.key, first = n, n = l.n, from = l })
        n += l.n
    end
    job = { rows = rows, n = n, room = room, px = px, py = py, x = buffer.create(n * 4 + 4), y = buffer.create(n * 4 + 4), kind = buffer.create(n + 1),
        flag = buffer.create(n + 1), lead = buffer.create(n * 2 + 2), next = buffer.create(n * 2 + 2), num = buffer.create(n * 2 + 2),
        step = "read", row = 1, k = 0, left = 0, close = 0, try = 0, quota = quota, group = group }
end

function crowd.busy(): boolean
    return job ~= nil
end
function crowd.stop()
    job = nil
end

-- One place joins a marker of its list close by, or gets its own.
local function place(j: any, k: number): number
    local x, y = buffer.readf32(j.x, k * 4), buffer.readf32(j.y, k * 4)
    local far = APART[j.try]
    local cx, cy = x // far, y // far
    local kind, most = buffer.readu8(j.kind, k), far * far
    local best, best_d, steps = nil, math.huge, 9
    for gx = cx - 1, cx + 1 do
        for gy = cy - 1, cy + 1 do
            local o = buffer.readu16(j.cells, cell(gx, gy))
            while o ~= NONE do
                steps += 1
                if buffer.readu8(j.kind, o) == kind then
                    local d = (buffer.readf32(j.x, o * 4) - x) ^ 2 + (buffer.readf32(j.y, o * 4) - y) ^ 2
                    if d <= most and d < best_d then
                        local with = buffer.readu16(j.next, o * 2) -- not too far from any of the others in it either
                        while with ~= NONE and (buffer.readf32(j.x, with * 4) - x) ^ 2 + (buffer.readf32(j.y, with * 4) - y) ^ 2 <= most do
                            with = buffer.readu16(j.next, with * 2)
                            steps += 1
                        end
                        if with == NONE then
                            best, best_d = o, d
                        end
                    end
                end
                o = buffer.readu16(j.chain, o * 2)
            end
        end
    end
    if best ~= nil then
        buffer.writeu16(j.lead, k * 2, best)
        buffer.writeu16(j.next, k * 2, buffer.readu16(j.next, best * 2)) -- behind the first one
        buffer.writeu16(j.next, best * 2, k)
        local n = buffer.readu16(j.num, best * 2)
        buffer.writeu16(j.num, best * 2, n + 1)
        j.mixed += if n == 1 then 1 else 0
    else
        local key = cell(cx, cy)
        buffer.writeu16(j.chain, k * 2, buffer.readu16(j.cells, key))
        buffer.writeu16(j.cells, key, k)
        j.made += 1
    end
    return steps
end

-- A part of the work. True: there is a new answer. steps: about as VISE counts them (rounds, calls and returns), with all the reading that a place needs.
function crowd.step(steps: number): boolean
    local j = job
    while j ~= nil and steps > 0 do
        if j.step == "read" then
            local row = j.rows[j.row]
            if row == nil then
                j.step = "try"
            else
                local l, at = row.from, row.from.at
                while row.done == nil and steps > 0 do
                    local i = j.k - row.first + 1
                    if i > row.n then
                        row.done, row.from = true, nil
                        j.row += 1
                    else
                        steps -= 24
                        local x, y, flag = buffer.readf32(at, i * 16 - 16), buffer.readf32(at, i * 16 - 12), l.state(i) -- 0: not on the map, 1: to find, 2: found
                        buffer.writef32(j.x, j.k * 4, x)
                        buffer.writef32(j.y, j.k * 4, y)
                        buffer.writeu8(j.kind, j.k, l.kind(i))
                        if flag ~= 0 then
                            j.left += 1
                            if (x - j.px) ^ 2 + (y - j.py) ^ 2 < crowd.near * crowd.near then
                                flag += 4
                            end
                        end
                        buffer.writeu8(j.flag, j.k, flag)
                        j.k += 1
                    end
                end
            end
        elseif j.step == "try" then
            if j.try == 0 and j.left > j.room and crowd.combine then
                j.try = math.clamp(crowd.try - 1, 1, #APART) -- most of the time not much has changed
            end
            buffer.fill(j.next, 0, 255)
            for k = 0, j.n - 1 do
                buffer.writeu16(j.lead, k * 2, k)
                buffer.writeu16(j.num, k * 2, 1)
            end
            steps -= j.n * 3
            buffer.fill(cells, 0, 255)
            if buffer.len(chain) < j.n * 2 + 2 then
                chain = buffer.create(j.n * 2 + 2)
            end
            j.cells, j.chain, j.made, j.k, j.pass, j.mixed = cells, chain, 0, 0, 1, 0
            j.step = "join"
            if j.quota ~= nil then
                j.made, j.cut, j.short, j.rings, j.has, j.limit, j.last, j.at = j.left, 0, {}, {}, {}, nil, {}, nil
                j.step = "cut"
            end
        elseif j.step == "cut" then -- first how many are how far away, then those that are too far go
            while steps > 0 and j.k < j.n do
                local k = j.k
                local g = if j.quota ~= nil then buffer.readu8(j.group, k) else 0
                steps -= 8
                if g == 255 then
                    if j.limit == nil then
                        buffer.writeu16(j.lead, k * 2, NONE)
                        j.made -= 1
                        j.left -= 1
                    end
                elseif buffer.readu16(j.lead, k * 2) == k then
                    local x, y = buffer.readf32(j.x, k * 4), buffer.readf32(j.y, k * 4)
                    local ring = math.min(math.sqrt((x - j.px) ^ 2 + (y - j.py) ^ 2) // 50, 399) + 1
                    if j.limit == nil then
                        j.rings[g * 400 + ring] = (j.rings[g * 400 + ring] or 0) + 1
                        j.has[g] = (j.has[g] or 0) + 1
                    elseif j.limit[g] ~= nil and (ring > j.limit[g] or ring == j.limit[g] and j.last[g] <= 0) then
                        buffer.writeu16(j.lead, k * 2, NONE)
                        local n = buffer.readu16(j.num, k * 2)
                        j.cut += n
                        j.mixed -= if n > 1 then 1 else 0
                        j.made -= 1
                        while j.rows[j.of + 1] ~= nil and j.rows[j.of + 1].first <= k do -- they come in order
                            j.of += 1
                        end
                        j.short[j.rows[j.of].list] = true
                    elseif ring == j.limit[g] then
                        j.last[g] -= 1
                    end
                end
                j.k += 1
            end
            if j.k >= j.n and j.limit ~= nil and j.at == nil then
                j.step = "end"
            elseif j.k >= j.n then -- where each group ends
                if j.limit == nil then
                    j.limit, j.at = {}, next(j.has)
                end
                while steps > 0 and j.at ~= nil do
                    local g, left = j.at, if j.quota ~= nil then j.quota[j.at] or 0 else j.room
                    if j.has[g] > left then
                        steps -= 400
                        for ring = 1, 400 do
                            local here = j.rings[g * 400 + ring] or 0
                            if here > left then
                                j.limit[g], j.last[g] = ring, left
                                break
                            end
                            left -= here
                        end
                    end
                    j.at = next(j.has, g)
                end
                if j.at == nil then
                    j.k, j.of = 0, 1
                end
            end
        elseif j.step == "end" then
            if j.quota == nil then
                crowd.apart, crowd.try = if j.try > 0 then APART[j.try] else 0, math.max(j.try, 1)
            end
            plan = { rows = j.rows, n = j.n, lead = j.lead, next = j.next, num = j.num, made = j.made, mixed = j.mixed, left = j.left, room = j.room, px = j.px, py = j.py, cut = j.cut, short = j.short }
            job = nil
            return true
        else
            local over = false
            while steps > 0 and j.pass <= 2 and not over do
                if j.k >= j.n then
                    j.k = 0
                    j.pass += 1
                else
                    local flag = buffer.readu8(j.flag, j.k)
                    local low = bit32.band(flag, 3)
                    steps -= 4
                    if low == j.pass then -- those to find first: a found one never stands for them
                        if j.try == 0 or flag >= 4 then
                            j.made += 1 -- on its own, and nobody joins it
                        else
                            steps -= place(j, j.k) * 5
                        end
                    elseif low == 0 then
                        buffer.writeu16(j.lead, j.k * 2, NONE)
                    end
                    j.k += 1
                    over = j.made > j.room and j.try > 0 and j.try < #APART
                end
            end
            if over then
                j.try += 1
                j.step = "try"
            elseif j.pass > 2 then
                j.k, j.cut, j.short, j.rings, j.has, j.limit, j.last, j.at = 0, 0, {}, {}, {}, nil, {}, nil
                j.step = if j.made > j.room then "cut" else "end"
            end
        end
    end
    return false
end

function crowd.plan(): any
    return plan
end
local by_key: { [string]: any }, by_plan = {}, nil :: any -- the rows of this plan by their list: asked for up to 200 times a tick
local function row_of(key: string): any
    if plan == nil then
        return nil
    end
    if by_plan ~= plan then
        by_key, by_plan = {}, plan
        for _, r in ipairs(plan.rows) do
            by_key[r.list] = by_key[r.list] or r
        end
    end
    return by_key[key]
end
crowd.row = row_of
-- Place i of a list: how many its marker stands for, itself included. 0: it has none.
function crowd.at(row: any, i: number): number
    local k = row.first + i - 1
    if buffer.readu16(plan.lead, k * 2) ~= k then
        return 0
    end
    return buffer.readu16(plan.num, k * 2)
end
-- Who else is in there: calls f(list, i) for each, at most `most` times.
function crowd.with(key: string, i: number, most: number, f: (string, number) -> ())
    local row = row_of(key)
    if row == nil or i > row.n then
        return
    end
    local k = buffer.readu16(plan.next, (row.first + i - 1) * 2)
    while k ~= NONE and most > 0 do
        local at = 1
        while plan.rows[at + 1] ~= nil and plan.rows[at + 1].first <= k do
            at += 1
        end
        f(plan.rows[at].list, k - plan.rows[at].first + 1)
        k = buffer.readu16(plan.next, k * 2)
        most -= 1
    end
end
function crowd.leave()
    crowd.on, plan, job, crowd.apart, crowd.try = false, nil, nil, 0, 1
    chain, by_key, by_plan = buffer.create(0), {}, nil
end

return crowd
