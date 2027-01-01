--!nonstrict
-- The subcategories on the map: keeps the supply of markers as large as it has to be, hands every change over to the add-on, and keeps an eye on
-- how many markers the game and other mods use. Without the add-on no subcategory goes on the map, and the player is told why.
local CROWD: any = require("leonidacollectibles_crowd") -- the markers
local SPLIT: any = require("leonidacollectibles_split") -- the entries, and what the add-on makes of them on the open map
local fit = {}
local host: any = nil
local PER_TICK, LEAST, LONG = 48, 4, 1.5 -- markers made or taken away in a tick: up to so many, after the first few only for so many ms
local RESERVE = 50 -- so many stay free: the game's own markers come and go, and one more of them must not take away one of ours
local tight, target = 0, 0
local quiet, last_change, read_in, look_in, most_others, most_ours = 0, -1, 0, 0, -1, -1
local unused = 0 -- how long far more markers have been there than entries
local extra = 0 -- ours that are not for whole subcategories

-- One more marker in this tick? done: how many there were, since: when it began.
local function more(done: number, since: number): boolean
    return done < LEAST or done < PER_TICK and host.now() - since < LONG
end
function fit.use(h: any)
    host = h
    CROWD.use({ pins = h.pins, more = more, now = h.now, log = h.log, player = h.player, no_memory = h.no_memory, make = h.make, mini = h.mini, emit = function(name: string, p: any)
        h.events.emit("leonida_collectibles:" .. name, p)
    end })
end
local function whole(): number -- entries of whole subcategories
    local n = 0
    for _, s in ipairs(host.shades) do
        n += if s.all ~= nil then buffer.len(s.at) // 16 else 0
    end
    return n
end
local function growing(): boolean
    return CROWD.n < target
end
function fit.busy(): boolean
    return SPLIT.on() and (SPLIT.busy() or growing())
end
function fit.room(): number
    return CROWD.room(extra)
end
-- How many markers the game takes in all, from the add-on.
function fit.limit(all: number)
    CROWD.all = all
end
-- "Loading, please wait": while markers are made or taken away, and a moment longer, as one step follows another. When
-- nothing moves for STILL seconds (something holds the work up), or it goes on for MOST seconds, it goes: it never says so for good.
local STILL, MOST, AFTER = 3, 60, 0.2
local far = 0 -- of 100: how far it is, never less than before
local still, busy_for, rest, was_at, waits, known_lists = 0, 0, 0, "", false, 0
local function working(): boolean
    return waits or fit.busy()
end
-- What the menu says about it is calmer than the work itself: one message for all lists that are switched one after the other.
-- It comes when the work takes longer than `late`, stays until nothing was done for `stay`, and only counts once no more lists are switched.
local note = { late = 0.8, stay = 1, shown = false, age = 0, quiet = 0, calm = 0, wait = 0.5, part = 0 }
local function tell(dt: number, on: boolean)
    if waits or #host.shades ~= known_lists then -- a list was switched
        note.wait = if note.shown and note.calm > 0 then 2.5 elseif note.shown then note.wait else 0.5
        note.calm, note.part, far = 0, 0, 0
    else
        note.calm += dt
    end
    if on then
        note.age += dt
        if note.quiet > 0 and not note.shown then
            note.part = 0
        end
        note.quiet = 0
        note.shown = note.shown or note.age >= note.late
        note.part = math.max(note.part, if far < 100 then far else 0) -- 100 is what the last work ended with
    elseif note.shown or note.age > 0 then
        note.quiet += dt
        note.part = if note.quiet >= note.stay / 2 then 100 else 99
        if note.quiet >= note.stay then
            note.shown, note.age = false, 0
        end
    end
end
-- Is there a message, and its percentage, or nil while lists are still being switched.
function fit.note(): (boolean, number?)
    return note.shown, if note.calm >= note.wait then math.floor(note.part) else nil
end
local function watch(dt: number, waiting: boolean)
    waits = waiting
    if not working() then
        rest -= dt
        still = 0
        if rest <= 0 then
            busy_for, far = 0, 0
        else
            far = 100
        end
        return
    end
    rest = AFTER
    busy_for += dt
    local handed = SPLIT.part()
    local now = CROWD.n .. " " .. handed
    still = if now ~= was_at then 0 else still + dt
    was_at = now
    if not waits then -- while subcategories still come and go there is nothing to count yet
        far = math.max(far, math.min(99, 50 * handed + 50 * math.min(1, CROWD.n / math.max(1, math.min(fit.room() - RESERVE, whole())))))
    end
end
-- How far it is, 0 to 100.
function fit.far(): number
    return math.floor(far)
end
function fit.loading(): boolean
    return still < STILL and busy_for < MOST and (rest > 0 or working())
end
-- For the open map: are there subcategories that the add-on has nothing of until it closes? With fewer markers than usual nothing is missing, it
-- only combines more of them.
function fit.lacking(): boolean
    return fit.loading() and (waits or SPLIT.on() and SPLIT.lacks(host.shades))
end
-- The same entries as before, on other ones of their places: those of an animal closest to the player. The old ones stay on the map until the
-- add-on has the new ones.
function fit.shift(s: any, at: buffer)
    if buffer.tostring(at) ~= buffer.tostring(s.at) then
        s.at = at
        CROWD.look()
    end
end
local how_was: string? = nil
-- For the menu: why the lists are not on the map ("none": no add-on, "failed": it stopped), and whether markers still change.
function fit.use_now(): (string?, boolean)
    if fit.loading() then
        return how_was, note.shown -- as before, so that the box doesn't come and go
    end
    local state = host.state()
    how_was = if state ~= "yes" and state ~= "wait" and (whole()) > 0 then state else nil
    return how_was, note.shown
end
-- Ours that are not for whole subcategories: those close to the player, a tour, one that only shows the closest ones. Those close by come and go
-- all the time, so there is always room for all of them.
local function count_extra()
    extra = 90
    for _, s in ipairs(host.shades) do
        extra += if s.all == nil then #s.ids else 0
    end
end
-- One more goes on the map. all: it is a whole subcategory.
function fit.more(all: boolean)
    count_extra()
    if all then
        if host.state() ~= "yes" then
            host.tell()
        end
        CROWD.look()
    end
end
function fit.dirty()
    CROWD.look()
end
-- No more than now, until the game restarts: memory, or the game said no.
function fit.full(why: string, most: number?)
    CROWD.top = math.min(CROWD.top or math.huge, math.max(most or host.pins.count() - RESERVE, 150))
    host.log("map: no more than " .. CROWD.top .. " markers from now on: " .. why)
    tight = 0
end

-- Collected, or not after all: the add-on hears it, and the marker close to the player goes.
local function turned(s: any, i: number, on: boolean)
    buffer.writeu8(s.all, i - 1, if on then 2 else 1)
    SPLIT.touch(s)
    CROWD.near_gone(s, i)
    CROWD.look()
end
function fit.gone(spot: any)
    for _, s in ipairs(host.shades) do
        local i = if s.all ~= nil and s.spots ~= nil then table.find(s.spots, spot) else nil
        if i ~= nil then
            turned(s, i, true)
            if s.view == 1 then
                host.log(s.key .. ": " .. spot.id .. " off the map")
            end
        end
    end
    host.off(spot)
end
-- A few entries on every tick: all of them in one go are too many for one.
local look_row, look_at, look_left = 1, 1, false
local function look_through()
    local steps = 300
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
                turned(s, look_at, on)
                if on and s.view == 1 then
                    host.log(s.key .. ": " .. p.id .. " off the map")
                    host.off(p)
                end
                steps -= 40
            end
            look_left = look_left or not on
            look_at += 1
            steps -= 1
        else
            if s.all ~= nil then
                s.empty = not look_left and look_at > 1
            end
            look_row += 1
            look_at, look_left = 1, false
            steps -= 5
        end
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
    local used, ours = host.used(), host.pins.count()
    local now = string.format("map state: %s in use, %d ours, grouping %s", if used ~= nil then tostring(used) else "unknown", ours, if SPLIT.on() then "on" else host.state())
    if now ~= state_was then
        state_was = now
        host.log(now)
    end
end
-- How large the supply has to be, and the markers for it.
local function supply(dt: number, room: number)
    local wants = table.clone(SPLIT.wants)
    for _, w in ipairs(SPLIT.needs()) do
        table.insert(wants, w)
    end
    target = math.min(room, SPLIT.total)
    unused = if CROWD.n > target + 300 then unused + dt else 0
    local most = if unused > 20 then target else room + RESERVE -- subcategories that are switched off and on again find their markers still there
    local why = CROWD.work(target, most, wants, SPLIT.total, SPLIT.holds())
    if why == "memory" then
        tight += 1
        host.waste(tight)
        if tight >= 30 then
            host.waste(nil)
            fit.full("no memory for more", CROWD.n + extra + RESERVE) -- those that are there stay
        end
    elseif tight > 0 then
        tight = 0
        host.waste(nil)
    end
    if why == "full" then
        fit.full("the game takes no more")
    end
end
-- Every tick: the subcategories go on the map here. waiting: more of them are on their way.
function fit.tick(dt: number, waiting: boolean)
    local pins = host.pins
    dt = math.min(dt, 0.25) -- the first tick after the map was open is a long one
    watch(dt, waiting)
    tell(dt, fit.loading())
    SPLIT.rest(dt)
    if #host.shades ~= known_lists then -- one came or went: not only at the next look
        known_lists, look_in = #host.shades, 0
    end
    if pins.changed ~= last_change then
        last_change, quiet = pins.changed, 0
    else
        quiet += dt
    end
    read_in -= dt
    if (quiet > 2 or CROWD.others == nil and CROWD.n == 0) and read_in <= 0 then
        read_in = 2
        local ours = pins.count() + pins.staying()
        local used = host.used()
        if CROWD.count(used, ours) and (CROWD.others > most_others or ours > most_ours) then
            most_others, most_ours = math.max(CROWD.others, most_others), math.max(ours, most_ours)
            host.log(string.format("map: %d markers in use, %d ours, %d others", used, ours, CROWD.others))
        end
    end
    say_state(dt)
    if pins.refused then
        pins.refused = false
        fit.full("the game takes no more")
    end
    local room = math.max(fit.room() - RESERVE, 100)
    look_in -= dt
    if look_in <= 0 then
        look_in = 1
        count_extra()
        local on = SPLIT.can() and whole() > 0
        if on ~= SPLIT.on() then
            if on then
                SPLIT.start()
                unused = 0
            else
                SPLIT.off()
                CROWD.near_off()
            end
        end
        SPLIT.fits(room)
    end
    look_through()
    if next(pins.old) ~= nil then -- icons with another colour, say
        local old = pins.old
        pins.old = {}
        CROWD.old(old)
        SPLIT.old(old)
    end
    if CROWD.alive(dt) then
        return
    end
    if SPLIT.on() then
        SPLIT.step(dt, host.shades, room, if waiting or host.menu() then 0.5 else 1)
        CROWD.near(host.shades, dt)
    end
    supply(dt, room)
end

-- Every 5 seconds. True: a subcategory that only shows what is left has nothing left.
function fit.keep(s: any): boolean
    return s.view == 1 and s.empty == true
end
function fit.first(s: any): (number?, number) -- one of its markers, and about how many it has
    if s.all == nil then
        return s.ids[1], #s.ids
    end
    return CROWD.id(1), if CROWD.n > 0 then 1 else 0
end
function fit.extra(out: { any }) -- the markers close to the player, as { id, style }
    CROWD.extra(out)
end
-- When the mod goes.
function fit.clear()
    SPLIT.off()
    CROWD.clear()
end
-- For the card of a marker: the other entries it stands for, at most 300. Nil: none, it stands for one.
function fit.shared(id: number): { any }?
    local out: { any } = {}
    SPLIT.others(id, out)
    return if #out > 0 then out else nil
end

return fit
