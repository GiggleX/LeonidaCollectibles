--!nonstrict
-- Puts the lists on the map when they have more places than the game takes markers: works through what leonidacollectibles_crowd decided,
-- a few markers a tick, and keeps an eye on how many the game and other mods use. While everything fits, the main script does it alone.
local CROWD: any = require("leonidacollectibles_crowd")
local SPLIT: any = require("leonidacollectibles_split") -- moves markers while the map is open, if that is switched on
local fit = { told = false }
local host: any = nil
local PER_TICK, LOOK = 16, 400 -- markers made or taken away, and places looked at, in a tick
local dirty, stage, row_i, at_i, tight = false, 0, 1, 1, 0
local quiet, last_change, read_in, look_in, most_others, most_ours = 0, -1, 0, 0, -1, -1
local stale, stale_in = false, 0 -- the add-on needs a new set of places, and how long until it gets one
local spare: { [number]: { number } } = {} -- markers on their way to another place, by their group
local need: { [number]: number } = {} -- how many a group can still use: any more of its spare ones go before new markers are made
local removed_any, was_split = false, false
local planned = 0 -- how many lists there were when the plan was made
local seen_lists, plan_x, plan_y, told_short = "", 0, 0, ""

function fit.use(h: any)
    host = h
end
function fit.on(): boolean
    return CROWD.on
end
function fit.busy(): boolean
    return CROWD.on and (dirty or stage > 0 or CROWD.busy() or SPLIT.busy())
end
local function again()
    dirty, stale, stale_in = true, true, 1
end
fit.dirty = again
local function drop_spares() -- the way to their new places was cut short
    for _, ids in pairs(spare) do
        for _, id in ipairs(ids) do
            table.insert(host.leaving, id)
            stale = true
        end
    end
    table.clear(spare)
    table.clear(need)
end
-- Lists that get fewer markers than before have some left over. With those still on the map, the new ones went over the limit.
local function drop_extra()
    for g, ids in pairs(spare) do
        while #ids > (need[g] or 0) do
            table.insert(host.leaving, table.remove(ids) :: number)
            removed_any = true
        end
    end
end

local function whole(): (number, string) -- places of whole lists, and which lists
    local n, names = 0, {}
    for _, s in ipairs(host.shades) do
        if s.all ~= nil then
            local many = buffer.len(s.at) // 16
            n += many
            table.insert(names, s.key .. many .. tostring(s.view))
        end
    end
    return n, table.concat(names, " ")
end
local extra = 0
function fit.room(): number
    return CROWD.room(extra)
end
-- How many markers the game takes in all, from the add-on.
function fit.limit(all: number)
    if all ~= CROWD.all then
        CROWD.all = all
        if CROWD.on then
            again()
        end
    end
end
-- "Loading, please wait" beside the count: while markers are made or taken away, and a moment longer, as one step follows another. When
-- nothing moves for STILL seconds (something holds the work up), or it goes on for MOST seconds, it goes: it never says so for good.
local STILL, MOST, AFTER = 3, 60, 0.5
local still, busy_for, rest, was_at, waits, known_lists = 0, 0, 0, "", false, 0
local function working(): boolean
    if waits or #host.leaving > 0 or fit.busy() then
        return true
    end
    for _, s in ipairs(host.shades) do
        if s.next ~= nil then
            return true
        end
    end
    return false
end
local function watch(dt: number, waiting: boolean)
    waits = waiting
    if not working() then
        rest -= dt
        still = 0
        if rest <= 0 then
            busy_for = 0
        end
        return
    end
    rest = AFTER
    busy_for += dt
    local now = host.pins.live.n .. " " .. #host.leaving .. " " .. stage .. " " .. row_i .. " " .. at_i .. " " .. SPLIT.far()
    still = if now ~= was_at or CROWD.busy() then 0 else still + dt
    was_at = now
end
function fit.loading(): boolean
    return still < STILL and busy_for < MOST and (rest > 0 or working())
end
local how_was: string?, n_was, of_was = nil, 0, 0 -- as of the last final count
-- For the menu: our markers, how many there may be, and "near" when some really share one, "full" when some are left out, and whether they still change.
-- While they do, all of it is as before: on the way there are more for a moment than may stay, and the bar would fill up and go down again.
function fit.use_now(): (number, number, string?, boolean)
    local how, p = nil, if CROWD.on then CROWD.plan() else nil
    if p ~= nil and SPLIT.on() then
        how = if CROWD.combine or (whole()) <= fit.room() then nil else "full" -- the add-on pulls them apart on the open map: nothing to say
    elseif p ~= nil then
        how = if (p.cut or 0) > 0 then "full" elseif p.made < p.left then "near" else nil
    end
    local loading = fit.loading()
    if loading then
        return n_was, of_was, how_was, true -- the box keeps its height, too
    end
    n_was, of_was, how_was = host.pins.live.n, CROWD.most(), how
    return n_was, of_was, how, false
end
-- Ours that are not from whole lists: those on the minimap, a tour, a list of the closest ones.
local function count_extra()
    extra = 5 + host.minis() -- counted, not taken from the total: to go through thousands of markers costs too much in one go
    for _, s in ipairs(host.shades) do
        extra += if s.all == nil then #s.ids else 0
    end
end
-- One more goes on the map: does everything still fit, one marker each? n: its places, all: it is a whole list.
function fit.more(n: number, all: boolean)
    count_extra()
    local places = (whole())
    places += if all then n else 0
    extra += if all then 0 else n
    if not CROWD.on and places > fit.room() then
        fit.start("the lists have " .. places .. " places, room for " .. fit.room())
    end
    if CROWD.on then
        again()
    end
end
function fit.start(why: string)
    if not CROWD.on then
        host.log("map: " .. (if CROWD.combine then "close places share a marker" else "the farthest places are left out") .. " from now on: " .. why)
        CROWD.on = true
        for _, s in ipairs(host.shades) do
            s.next = nil
        end
    end
    again()
end
-- No more than now, until the game restarts: memory, or the game said no.
function fit.full(why: string)
    CROWD.top = math.min(CROWD.top or math.huge, math.max(host.pins.live.n - 50, 150))
    fit.start(why)
    drop_spares()
    stage, tight = 0, 0
end

local function state_of(s: any): (number) -> number
    local spots, found = s.spots, host.found
    return function(i: number): number
        local on = found[spots[i].id] == true
        buffer.writeu8(s.all, i - 1, if on then 2 else 1)
        if on and s.view == 1 then
            return 0 -- this view leaves out what is found
        end
        return if on then 2 else 1
    end
end
local kinds: { [string]: number }, kinds_n = {}, 0
local function kind_of(s: any): (number) -> number
    return function(i: number): number
        local id = s.spots[i].cat.id
        if kinds[id] == nil then
            kinds_n += 1
            kinds[id] = kinds_n
        end
        return kinds[id]
    end
end
local function one(): number
    return 1
end
local function plan()
    local lists, rows, first = {}, {}, 0
    local splitting = SPLIT.ready()
    for _, s in ipairs(host.shades) do
        if s.all ~= nil and s.spots ~= nil then
            local n = buffer.len(s.at) // 16
            if s.sig == nil or buffer.len(s.sig) ~= n * 2 then
                s.sig = buffer.create(n * 2)
                for i = 1, n do
                    if s.ids[i] == nil then
                        s.ids[i] = 0
                    elseif s.ids[i] ~= 0 then
                        buffer.writeu16(s.sig, i * 2 - 2, if buffer.readu8(s.all, i - 1) == 2 then 4 else 3)
                    end
                end
            end
            table.insert(lists, { key = s.key, at = s.at, n = n, state = if splitting then one else state_of(s), kind = kind_of(s) })
            table.insert(rows, { s = s, first = first, n = n })
            first += n
        end
    end
    local _, names = whole()
    seen_lists = names
    plan_x, plan_y = host.player()
    count_extra()
    dirty, stage, planned = false, 0, #host.shades
    if SPLIT.on() and stale then
        stale = false
        SPLIT.begin(rows, first, fit.room(), CROWD.combine)
        return
    end
    CROWD.start(lists, fit.room(), plan_x, plan_y, if splitting then SPLIT.quota else nil, if splitting then SPLIT.group else nil)
end

-- 0: no marker. Otherwise found or not, and how many it stands for: another number, another name on the map. 1 and 2, and a group: one that the add-on moves.
local function wanted(s: any, row: any, i: number): (number, number, number?)
    local n = CROWD.at(row, i)
    if n == 0 then
        return 0, 0
    end
    if SPLIT.ready() then
        local g, group = SPLIT.kind(row.first + i - 1)
        if g ~= nil then
            return if group ~= nil and group.found then 2 else 1, 0, g
        end
    end
    return n * 2 + (if buffer.readu8(s.all, i - 1) == 2 then 2 else 1), n
end
-- First away with what goes, then the new ones: so there are never more than fit.
local function apply()
    local looked, done = 0, 0
    if #host.shades ~= planned then -- a list was taken off meanwhile: the others moved up, one of them would be left out
        again()
        return
    end
    if stage == 2 and #host.leaving > 0 then
        return
    end
    while looked < LOOK and done < PER_TICK do
        local s = host.shades[row_i]
        if s == nil then
            row_i, at_i, stage = 1, 1, stage + 1
            if stage == 2 then
                drop_extra()
                return
            end
            if stage > 2 then
                stage = 0
                local p = CROWD.plan()
                if SPLIT.ready() then
                    drop_spares()
                    if SPLIT.busy() then
                        stage = 3 -- the add-on hears which markers there are
                    elseif removed_any then
                        again()
                    end
                    removed_any = false
                    return
                end
                host.log(string.format("map: %d places on %d markers, room for %d, those that share are up to %d m apart (at most %d), %d places left out", p.left, p.made, p.room, CROWD.apart, CROWD.far, p.cut))
                if p.made == p.left and p.cut == 0 and whole() <= fit.room() then
                    for _, o in ipairs(host.shades) do
                        o.sig = nil
                    end
                    CROWD.leave()
                    host.log("map: each place has its own marker again")
                elseif p.cut > 0 then
                    local which = {}
                    for key in pairs(p.short) do
                        table.insert(which, key)
                    end
                    table.sort(which)
                    local now = seen_lists .. "/" .. table.concat(which, " ")
                    if now ~= told_short then -- not again on every way through the state
                        told_short = now
                        host.short(p.short)
                    end
                elseif p.made < p.left and not fit.told then
                    fit.told = true
                    host.tell()
                end
            end
            return
        end
        local row = if s.all ~= nil then CROWD.row(s.key) else nil
        if row == nil or at_i > row.n or s.sig == nil then
            row_i += 1
            at_i = 1
            looked += 5
        else
            local i = at_i
            local want, n, g = wanted(s, row, i)
            local id = s.ids[i] or 0
            looked += 1
            if buffer.readu16(s.sig, i * 2 - 2) ~= want then
                if stage == 1 then
                    if id ~= 0 then
                        local sig = buffer.readu16(s.sig, i * 2 - 2)
                        local from = if sig <= 2 and SPLIT.ready() then (SPLIT.kind(row.first + i - 1)) else nil
                        if from ~= nil and SPLIT.groups[from] ~= nil and SPLIT.groups[from].found == (sig == 2) then
                            spare[from] = spare[from] or {}
                            table.insert(spare[from], id) -- it goes to another place of its list
                        else
                            host.pins.remove(id)
                            removed_any = true
                            done += 1
                        end
                        s.ids[i] = 0
                    end
                    buffer.writeu16(s.sig, i * 2 - 2, 0)
                    if g ~= nil then
                        need[g] = (need[g] or 0) + 1
                    end
                elseif id ~= 0 then -- still its old marker: never written over, nothing would take that one away
                    again()
                    return
                elseif g ~= nil and spare[g] ~= nil and #spare[g] > 0 then
                    local moved = table.remove(spare[g]) :: number
                    if host.move(s, i, moved) then
                        s.ids[i] = moved
                        buffer.writeu16(s.sig, i * 2 - 2, want)
                    else
                        table.insert(host.leaving, moved) -- it is gone: made anew
                        removed_any = true
                    end
                    done += 1
                elseif buffer.readu8(s.all, i - 1) ~= (if host.found[s.spots[i][1] or s.spots[i].id] == true then 2 else 1) then -- found since the plan was made: made now, its marker would stay
                    buffer.writeu8(s.all, i - 1, if host.found[s.spots[i][1] or s.spots[i].id] == true then 2 else 1)
                    again()
                    return
                elseif not host.pins.ready(s.spots[i].cat.id, buffer.readu8(s.all, i - 1) == 2) then
                    return -- its icon is made in a later tick
                else
                    if done == 0 and host.no_memory() then
                        tight += 1
                        host.waste(tight)
                        if tight >= 30 then
                            host.waste(nil)
                            fit.full("no memory for more")
                        end
                        return
                    end
                    if done == 0 then
                        tight = 0
                        host.waste(nil)
                    end
                    if not host.make(s, i, n) then
                        s.ids[i] = 0
                        fit.full("the game takes no more")
                        return
                    end
                    buffer.writeu16(s.sig, i * 2 - 2, want)
                    removed_any = true
                    done += 1
                end
            end
            at_i += 1
        end
    end
end

-- Just found: a marker of its own leaves the map at once. For one that others share, the lists are looked at again.
local function gone_at(s: any, i: number, spot: any)
    local id, sig = s.ids[i] or 0, if s.sig ~= nil then buffer.readu16(s.sig, i * 2 - 2) else 0
    buffer.writeu8(s.all, i - 1, 2)
    if s.view == 1 and id ~= 0 and sig <= 4 then
        host.pins.remove(id)
        s.ids[i] = 0
        if s.sig ~= nil then
            buffer.writeu16(s.sig, i * 2 - 2, 0)
        end
        host.log(s.key .. ": " .. spot.id .. " off the map")
    end
    host.off(spot)
    again()
end
function fit.gone(spot: any)
    for _, s in ipairs(host.shades) do
        local i = if s.all ~= nil and s.spots ~= nil then table.find(s.spots, spot) else nil
        if i ~= nil then
            gone_at(s, i, spot)
        end
    end
end
-- Found, or not after all? A few places on every tick: all of them in one go are too many for one.
local look_row, look_at, look_left, look_mark = 1, 1, false, nil :: number?
local function look_through()
    local steps, now = 300, 3 -- how many go at once: a whole save is left to the plan
    while steps > 0 do
        local s = host.shades[look_row]
        if s == nil then
            look_row, look_at, look_left = 1, 1, false
            return
        end
        local p = if s.all ~= nil and s.spots ~= nil then s.spots[look_at] else nil
        if p ~= nil then
            local on = host.found[p[1] or p.id] == true
            local was = if look_at <= buffer.len(s.all) then buffer.readu8(s.all, look_at - 1) else 0
            if was ~= 0 and (was == 2) ~= on then
                if on and now > 0 then
                    now -= 1
                    gone_at(s, look_at, p)
                else
                    buffer.writeu8(s.all, look_at - 1, if on then 2 else 1)
                    again()
                end
            end
            look_left = look_left or not on
            if look_mark == nil and (s.ids[look_at] or 0) ~= 0 then
                look_mark = look_at
            end
            look_at += 1
            steps -= 1
        else
            if s.all ~= nil then
                s.empty = not look_left and look_at > 1
                s.mark = look_mark
            end
            look_row += 1
            look_at, look_left, look_mark = 1, false, nil
            steps -= 5
        end
    end
end
-- Loading a save takes all markers away. fit.lost sees that by one marker of a list, and that one may have been made just after: the
-- others of its list would stay away. So all of them are looked at, a few on every tick, while nothing else goes on.
local live_row, live_at, live_lost = 1, 1, 0
local function look_alive()
    local calls, steps = 30, 300
    while calls > 0 and steps > 0 do
        local s = host.shades[live_row]
        if s == nil then
            if live_lost > 0 then
                host.log("map: " .. live_lost .. " markers were gone, they are made again")
                again()
            end
            live_row, live_at, live_lost = 1, 1, 0
            return
        end
        local id = if s.all ~= nil and s.sig ~= nil then s.ids[live_at] else nil
        if id == nil then
            live_row, live_at = live_row + 1, 1
        else
            if id ~= 0 then
                calls -= 1
                if host.pins.gone(id) then
                    host.pins.remove(id)
                    s.ids[live_at] = 0
                    buffer.writeu16(s.sig, live_at * 2 - 2, 0)
                    live_lost += 1
                end
            end
            live_at += 1
        end
        steps -= 1
    end
end
-- For the log, at most every 5 seconds and only when it changed: what is on the map. The live test reads this line.
local state_in, state_was = 0, ""
local function say_state(dt: number)
    state_in -= dt
    if state_in > 0 or fit.busy() or quiet <= 2 then
        return
    end
    state_in = 5
    local used, p = host.used(), if CROWD.on then CROWD.plan() else nil
    local ours, mixed = host.pins.live.n, if p ~= nil then p.mixed or 0 else 0
    local now = string.format("map state: %s in use, %d ours, %d single, %d combined, %d places left out, splitting %s",
        if used ~= nil then tostring(used) else "unknown", ours, ours - mixed, mixed, if p ~= nil then p.cut or 0 else 0, if SPLIT.on() then "on" else "off")
    if now ~= state_was then
        state_was = now
        host.log(now)
    end
end
-- Every tick. True: the lists are drawn here.
function fit.tick(dt: number, waiting: boolean): boolean
    local pins = host.pins
    watch(math.min(dt, 0.25), waiting) -- the first tick after the map was open is a long one
    if #host.shades ~= known_lists then -- a list came or went: not only at the next look
        known_lists, look_in = #host.shades, 0
    end
    if pins.changed ~= last_change or #host.leaving > 0 then
        last_change, quiet = pins.changed, 0
    else
        quiet += dt
    end
    read_in -= dt
    if quiet > 2 and read_in <= 0 then
        read_in = 2
        local ours = pins.live.n + pins.staying()
        local used = host.used()
        if CROWD.count(used, ours) and (CROWD.others > most_others or ours > most_ours) then
            most_others, most_ours = math.max(CROWD.others, most_others), math.max(ours, most_ours)
            host.log(string.format("map: %d markers in use, %d ours, %d others", used, ours, CROWD.others))
        end
    end
    say_state(dt)
    if CROWD.combine ~= host.combine() then
        CROWD.combine, CROWD.try = host.combine(), 1
        if CROWD.on then
            again()
        end
    end
    if pins.refused then
        pins.refused = false
        fit.full("the game takes no more")
    end
    look_in -= dt
    if CROWD.on and not fit.busy() and look_in > 0 then -- after a jump at once: no shared marker may be close
        local x, y = host.player()
        if (x - plan_x) ^ 2 + (y - plan_y) ^ 2 > CROWD.moved * CROWD.moved then
            look_in = 0
        end
    end
    if look_in <= 0 then
        look_in = 1
        count_extra()
        local n, names = whole()
        local room = fit.room()
        local splits = SPLIT.can() and n > 0 and (CROWD.combine or n > room)
        if splits ~= SPLIT.on() and (splits or SPLIT.on()) then
            drop_spares()
            if splits then
                fit.start("splitting")
                SPLIT.begin({}, 0, 0, true) -- only so that it is on: the real one follows
            else
                SPLIT.off()
            end
            again()
        end
        if not CROWD.on then
            if n > room and quiet > 2 then
                fit.start("others use " .. tostring(CROWD.others) .. " now")
            end
        elseif not fit.busy() and SPLIT.on() then
            local x, y = host.player()
            local p = CROWD.plan()
            if names ~= seen_lists or p == nil or p.made > room or room > p.room + 150 then
                again()
            elseif (x - plan_x) ^ 2 + (y - plan_y) ^ 2 > CROWD.moved * CROWD.moved then
                dirty = true
            end
        elseif not fit.busy() then
            local p, x, y = CROWD.plan(), host.player()
            dirty = p == nil or names ~= seen_lists or p.made > room or p.made < p.left and room > p.room + 150 or p.made == p.left and n <= room
                or p.made < p.left and (x - plan_x) ^ 2 + (y - plan_y) ^ 2 > CROWD.moved * CROWD.moved
        end
    end
    if not CROWD.on then
        return false
    end
    look_through()
    if fit.busy() then
        live_row, live_at = 1, 1
    else
        look_alive()
    end
    if was_split and not SPLIT.on() then -- it stopped by itself: all markers are made anew, with their names
        again()
    end
    was_split = SPLIT.on()
    if dirty then
        CROWD.stop()
        stage = 0
        drop_spares()
        stale_in -= dt
        if not waiting and #host.leaving == 0 and (not SPLIT.on() or not stale or stale_in <= 0) then
            plan()
        end
    elseif SPLIT.busy() and not SPLIT.ready() then
        if SPLIT.step(dt) then
            removed_any = false
            plan()
        end
    elseif CROWD.busy() then
        if CROWD.step(15000) then
            stage, row_i, at_i = 1, 1, 1
            table.clear(need)
        end
    elseif stage == 3 then
        if SPLIT.tell() then
            stage = 0
        end
    elseif stage > 0 then
        apply()
    end
    if SPLIT.on() then
        SPLIT.tick()
        if SPLIT.retry then
            SPLIT.retry = false
            again()
        end
    end
    return true
end

-- Every 5 seconds. True: a list that only shows what is left has nothing left.
function fit.keep(s: any): boolean
    return s.view == 1 and s.empty == true
end
function fit.first(s: any): (number?, number) -- one of its markers, and about how many it has
    if not CROWD.on or s.all == nil then
        return s.ids[1], #s.ids
    end
    local id = if s.mark ~= nil then s.ids[s.mark] else nil -- as last looked through: all of them in one go are too many
    return if id ~= 0 then id else nil, if id ~= nil and id ~= 0 then 1 else 0
end
-- A save was loaded: the game took them all away.
function fit.lost(s: any)
    local first = fit.first(s)
    if first ~= nil and host.pins.gone(first) then
        host.wipe(s)
        s.sig = nil
        again()
    end
end
-- For the card of a marker: the other places it stands for, at most 300. Nil: none, it stands for one.
function fit.shared(id: number): { any }?
    if not CROWD.on then
        return nil
    end
    local out: { any } = {}
    if SPLIT.on() then
        SPLIT.others(id, out)
        return if #out > 0 then out else nil
    end
    if dirty then
        return nil
    end
    for _, s in ipairs(host.shades) do
        local i = if s.all ~= nil then table.find(s.ids, id) else nil
        if i ~= nil then
            local of: any = s -- the list of the last one: no table of all lists for every card
            CROWD.with(s.key, i, 300, function(key, k)
                if of == nil or of.key ~= key then
                    of = nil
                    for _, o in ipairs(host.shades) do
                        of = if o.key == key then o else of
                    end
                end
                local p = of ~= nil and of.spots[k] or nil
                if p ~= nil then
                    table.insert(out, p)
                end
            end)
            return if #out > 0 then out else nil
        end
    end
    return nil
end

return fit
