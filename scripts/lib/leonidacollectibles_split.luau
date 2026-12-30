--!nonstrict
-- Splitting markers while the big map is open (experimental, off by default). Scripts stand still then, so the mod's add-on does it: it moves
-- our own markers to the places in view and puts them back when the map closes. This is the script's half: it tells the add-on which places there
-- are, gives each list as many markers as the add-on says, on the places closest to the player, and reads from the add-on's table which place
-- a marker shows. Events and table: PROTOCOL.md of the add-on, "Markers of the open map".
local split = { failed = nil, retry = false, quota = nil, group = nil } -- quota, group: for leonidacollectibles_crowd
local host: any = nil
local NAME, HIDDEN, TWIN = "leonida_collectibles:", 255, 254
local LISTS, A_TICK = 150, 400 -- the add-on takes 160 lists; places looked at in a tick
local phase, number, waited = "off", 0, 0 -- "sort", "icons", "order", "send", "wait", "place", "made", "on"
local new: any, now: any = nil, nil -- the set that is being made, and the one the add-on works with
local shares: any, state: any = nil, nil -- what the add-on answered
local fixed_d, fixed_at = "", ""

function split.use(h: any)
    host = h
    host.events.on(NAME .. "pins_shares", function(p)
        shares = p
    end)
    host.events.on(NAME .. "pins_state", function(p)
        state = p
    end)
end
-- Is it switched on, and can it work?
function split.can(): boolean
    return split.failed == nil and host ~= nil and host.wanted()
end
function split.on(): boolean
    return phase ~= "off"
end
-- The markers have places to go to now.
function split.ready(): boolean
    return phase == "place" or phase == "on"
end
function split.busy(): boolean
    return phase ~= "off" and phase ~= "on"
end
function split.off()
    if phase ~= "off" then
        host.events.emit(NAME .. "pins_off", {})
        host.log("splitting markers: off")
    end
    phase, new, now, split.quota, split.group, split.groups, shares, state = "off", nil, nil, nil, nil, nil, nil, nil
    host.say(" ")
end
local function fail(why: string)
    split.off()
    split.failed = why
    host.log("splitting markers: stopped until the next start: " .. why)
    host.told()
end

-- The map was opened while the markers were being changed: the add-on finds markers of the old set gone, and what it says about that holds
-- for the new set too. A new set clears it. Only when that keeps happening, it stays off.
local GONE = { ["a marker is gone or its place has a new one"] = true, ["a marker is not the script's any more"] = true, ["a marker is on none of its list's places"] = true, ["a marker is not a point"] = true }
local fails, calm = 0, 0
local function once_more(why: string): boolean
    fails += 1
    if GONE[why] ~= true or fails > 3 then
        return false
    end
    host.log("splitting markers: once more: " .. why)
    state, calm, split.retry = nil, 0, true
    return true
end

-- A new set of places. rows: { s (the list on the map), first, n } as leonidacollectibles_crowd counts them. room: markers there may be.
function split.begin(rows: { any }, n: number, room: number, combine: boolean)
    number += 1
    new = { set = number, rows = rows, n = n, room = room, combine = combine, group = buffer.create(n + 1), groups = {}, by = {}, row = 1, k = 0, wide = 0 }
    phase, shares = "sort", nil
end

local function spot_of(g: any, k: number): (any, number) -- the list on the map, and which place in it
    return g.s, k - g.base
end
local function group_for(set: any, row: any, cat: any, on: boolean): number -- 0: these stay where they are
    local key = row.s.key .. " " .. cat.id .. (if on then " found" else "")
    local g = set.by[key]
    if g == nil then
        g = 0
        if #set.groups < LISTS then
            table.insert(set.groups, { cat = cat, found = on, n = 0, s = row.s, base = row.first - 1 })
            g = #set.groups
        end
        set.by[key] = g
    end
    return g
end

-- How far the new set is: another text as long as it goes on.
function split.far(): string
    return if new ~= nil then tostring(phase) .. new.row .. "/" .. new.k else ""
end
-- A part of the way to a new set. True: the markers can be made now.
function split.step(dt: number): boolean
    local set = new
    if phase == "sort" then -- which list each place belongs to
        local left = A_TICK
        while left > 0 do
            local row = set.rows[set.row]
            if row == nil then
                phase, set.row = "icons", 1
                break
            end
            local i = set.k - row.first + 1
            if i > row.n then
                set.row += 1
            else
                local s = row.s
                local p = s.spots[i]
                local on = host.found[p[1] or p.id] == true
                buffer.writeu8(s.all, i - 1, if on then 2 else 1)
                local g = HIDDEN
                if not (on and s.view == 1) then
                    local _, _, _, r = host.where(s, i)
                    g = if r > 1 and not on then 0 else group_for(set, row, p.cat, on) -- a circle can not be moved
                end
                buffer.writeu8(set.group, set.k, g)
                if g > 0 and g ~= HIDDEN then
                    set.groups[g].n += 1
                elseif g == 0 then
                    set.wide += 1
                end
                set.k += 1
                left -= 1
            end
        end
    elseif phase == "icons" then
        local g = set.groups[set.row]
        if g ~= nil then
            waited += dt
            if host.pins.ready(g.cat.id, g.found) or waited > 5 then
                g.style = host.pins.style(g.cat.id, g.found) -- nil: no icon of its own, and then it is an area
                set.row += 1
                waited = 0
            end
        else
            local first, no = 0, 0
            for _, g in ipairs(set.groups) do
                g.first, g.at = first, first
                if g.style ~= nil then
                    no += 1
                    g.no = no
                    first += g.n
                else
                    set.wide += g.n
                end
            end
            set.lists, set.order, set.k, phase = no, buffer.create(first * 2 + 2), 0, "order"
        end
    elseif phase == "order" then -- one list after the other
        for k = set.k, math.min(set.k + A_TICK * 3, set.n) - 1 do
            local g = buffer.readu8(set.group, k)
            if g > 0 and g ~= HIDDEN then
                local of = set.groups[g]
                if of.no == nil then
                    buffer.writeu8(set.group, k, 0)
                else
                    buffer.writeu16(set.order, of.at * 2, k)
                    of.at += 1
                end
            end
        end
        set.k += A_TICK * 3
        if set.k >= set.n then
            set.room -= set.wide
            if set.lists == 0 or set.room < 100 then
                split.quota, split.group = nil, nil
                fail(string.format("no markers left that can be moved (%d lists, room %d, %d that stay)", set.lists, set.room, set.wide))
                return false
            end
            host.events.emit(NAME .. "pins_begin", { set = set.set, lists = set.lists, room = set.room, combine = set.combine })
            set.row, set.k, set.seen, set.twins, phase = 1, 0, {}, {}, "send"
        end
    elseif phase == "send" then -- 150 places at a time
        local g = set.groups[set.row]
        if g == nil then
            host.events.emit(NAME .. "pins_end", { set = set.set })
            set.seen, phase, waited = nil, "wait", 0
        elseif g.no == nil or set.k >= g.n then
            if g.no ~= nil then
                g.n = g.kept or 0
            end
            set.row, set.k, set.seen = set.row + 1, 0, {}
        else
            local d = {}
            g.kept = g.kept or 0
            for i = set.k, math.min(set.k + 150, g.n) - 1 do
                local k = buffer.readu16(set.order, (g.first + i) * 2)
                local x, y, z = host.where(spot_of(g, k))
                local xy = string.format("%08x%08x", (string.unpack("<I4", string.pack("<f", x))), (string.unpack("<I4", string.pack("<f", y))))
                if set.seen[xy] ~= nil then -- two at one place: the first one's marker is for both
                    buffer.writeu8(set.group, k, TWIN)
                    table.insert(set.twins, { set.seen[xy], k })
                else
                    set.seen[xy] = k
                    buffer.writeu16(set.order, (g.first + g.kept) * 2, k)
                    g.kept += 1
                    table.insert(d, xy .. string.format("%08x", (string.unpack("<I4", string.pack("<f", z)))))
                end
            end
            if #d > 0 then
                host.events.emit(NAME .. "pins_places", { set = set.set, list = g.no, d = table.concat(d, " ") })
            end
            set.k += 150
        end
    elseif phase == "wait" then
        waited += dt
        if state ~= nil and state.on ~= true and state.why ~= nil then
            fail(tostring(state.why))
        elseif type(shares) == "table" and shares.set == set.set then
            local at, no, quota = tonumber(shares.table), 0, { [0] = set.wide }
            local many = {}
            for n in string.gmatch(tostring(shares.d), "%d+") do
                table.insert(many, tonumber(n))
            end
            for i, g in ipairs(set.groups) do
                if g.no ~= nil then
                    no += 1
                    quota[i] = math.min(many[no] or 0, g.n)
                end
            end
            if at == nil or #many ~= set.lists then
                fail("the add-on's answer can't be read")
                return false
            end
            for k = 0, set.n - 1 do -- those that share a place have no marker of their own
                if buffer.readu8(set.group, k) == TWIN then
                    buffer.writeu8(set.group, k, HIDDEN)
                end
            end
            set.table, split.quota, split.group, split.groups, phase = at, quota, set.group, set.groups, "place"
            return true
        elseif waited > 10 then
            fail("no answer from the add-on")
        end
    end
    return false
end

-- Is place k with splitting on the map at all, and is it found? Nil: this one stays where it is.
function split.kind(k: number): (number?, any)
    local g = buffer.readu8(split.group, k)
    if g == HIDDEN then
        return HIDDEN, nil
    end
    return if g > 0 then g else nil, split.groups[g]
end

-- All markers are there: the add-on hears which, one list after the other. True: done.
function split.tell(): boolean
    local set = new
    if set.ids == nil then
        set.ids, set.made, set.row, set.k, set.d = {}, 0, 1, 0, {}
    end
    local g, left = set.groups[set.row], A_TICK
    while g ~= nil and left > 0 do
        if g.no == nil or set.k >= g.n or #set.d >= 300 then
            if #set.d > 0 then
                host.events.emit(NAME .. "pins_made", { set = set.set, list = g.no, style = g.style, d = table.concat(set.d, " ") })
                set.d = {}
                return false
            end
            set.row += 1
            set.k = 0
            g = set.groups[set.row]
        else
            local s, i = spot_of(g, buffer.readu16(set.order, (g.first + set.k) * 2))
            local id = s.ids[i] or 0
            if id ~= 0 then
                table.insert(set.ids, id)
                table.insert(set.d, string.format("%x", id))
            end
            set.k += 1
            left -= 1
        end
    end
    if g ~= nil then
        return false
    end
    if #set.ids == 0 then
        fail("no markers were made")
        return true
    end
    fixed_d = ""
    host.events.emit(NAME .. "pins_go", { set = set.set, d = "" })
    host.log(string.format("splitting markers: %d places in %d lists, %d markers that move, %d that stay", set.n, set.lists, #set.ids, set.wide))
    set.by = nil
    now, new, phase, state, fixed_at = set, nil, "on", nil, ""
    return true
end

-- Every tick while it works: what the add-on says, and the destination, whose marker has to stay.
function split.tick()
    if state ~= nil and state.on == false and phase == "on" then
        local why = tostring(state.why or "the add-on stopped")
        if not once_more(why) then
            fail(why)
        end
        return
    end
    host.say(" ") -- the map is closed: no name is needed
    if phase ~= "on" then
        return
    end
    calm += 1
    if calm > 1800 then -- about half a minute
        fails = 0
    end
    local x, y = host.goal()
    local at = if x ~= nil then string.format("%.0f %.0f", x, y) else ""
    if at ~= fixed_at then
        fixed_at = at
        local d, live = {}, host.pins.live
        if x ~= nil then
            for i = 1, live.n do
                if math.abs(buffer.readf32(live.xy, i * 8 - 8) - x) < 5 and math.abs(buffer.readf32(live.xy, i * 8 - 4) - y) < 5 and #d < 60 then
                    table.insert(d, string.format("%x", live.id(i)))
                end
            end
        end
        local text = table.concat(d, " ")
        if text ~= fixed_d then
            fixed_d = text
            host.events.emit(NAME .. "pins_fixed", { d = text })
        end
    end
end

-- On the open map ---------------------------------------------------------------------------

local MAGIC, ENTRIES, STARTS, ORDER = 0x3150434C, 32, 64032, 64672
local head_v, left_out = -1, 0
local function table_at(): number? -- where the table is, while the add-on moves markers
    if now == nil then
        return nil
    end
    local b = host.read(now.table, 32)
    if b == nil or buffer.readu32(b, 0) ~= MAGIC or buffer.readu32(b, 8) ~= now.set or buffer.readu32(b, 12) ~= 1 then
        left_out = 0
        return nil
    end
    head_v, left_out = buffer.readu32(b, 4), buffer.readu32(b, 16)
    return now.table
end
-- How many places in view have no marker.
function split.missing(): number
    return if table_at() ~= nil then left_out else 0
end

local last: any = nil -- the same table as long as the marker shows the same
-- What a marker shows now, as pins.live.at does. False: not one that moves.
function split.at(id: number): any
    if now == nil then
        return false
    end
    if last == nil or last.id ~= id or last.set ~= now then
        last = { id = id, set = now, row = table.find(now.ids, id) }
    end
    if last.row == nil or table_at() == nil then
        return false
    end
    if head_v == last.v then
        return last.of
    elseif head_v % 2 == 1 then
        return last.of -- it is being written: as before
    end
    local e = host.read(now.table + ENTRIES + (last.row - 1) * 20, 20)
    local again = host.read(now.table + 4, 4)
    if e == nil or again == nil or buffer.readu32(again, 0) ~= head_v or buffer.readu32(e, 0) ~= id then
        return last.of
    end
    last.v = head_v
    local list, p, first, n = buffer.readi32(e, 4), buffer.readi32(e, 8), buffer.readi32(e, 12), buffer.readi32(e, 16)
    if last.p == p and last.n == n and last.first == first and last.list == list then
        return last.of
    end
    last.list, last.p, last.first, last.n, last.of = list, p, first, n, nil
    for _, g in ipairs(now.groups) do
        if g.no == list + 1 and p >= 0 and p < g.n then
            local s, i = spot_of(g, buffer.readu16(now.order, (g.first + p) * 2))
            local x, y = host.where(s, i)
            last.of = { id = id, spot = s.spots[i], cat = s.spots[i].cat, name = s.spots[i].name, x = x, y = y, words = " " }
            last.g = g
            break
        end
    end
    return last.of
end

-- The others behind a marker go into `out`, at most 300. None: it is not one that moves now, or it stands for one.
function split.others(id: number, out: { any })
    if split.at(id) == false then
        return
    end
    local g = last.g
    local function add(k: number)
        local s, i = spot_of(g, k)
        table.insert(out, s.spots[i])
    end
    if last.of ~= nil then
        local own = buffer.readu16(now.order, (g.first + last.p) * 2)
        for _, t in ipairs(now.twins) do
            if t[1] == own then
                add(t[2])
            end
        end
        local from = host.read(now.table + STARTS + last.list * 4, 4)
        local n = math.min(last.n, 300)
        local b = if from ~= nil and n > 1 then host.read(now.table + ORDER + (buffer.readi32(from, 0) + last.first) * 4, n * 4) else nil
        for j = 0, if b ~= nil then n - 1 else -1 do
            local p = buffer.readi32(b, j * 4)
            if p ~= last.p and p >= 0 and p < g.n then
                add(buffer.readu16(now.order, (g.first + p) * 2))
            end
        end
    end
end

-- The game's own name of the marker under the cursor, while no card shows. All markers that move have the same, blank one: only the one under
-- the cursor is ever seen.
function split.name(id: number?)
    local of = if id ~= nil and id ~= 0 then split.at(id) else false
    local n = if of then last.n else 1
    if of == false and id ~= nil and now ~= nil and last ~= nil and last.id == id and last.row ~= nil then
        of = host.pins.live.at(id) -- nothing is moved: its own place
    end
    host.say(if of then host.words(of, n) else " ")
end

return split
