--!nonstrict
-- The Missables page: follows the story, says what closes soon, and ticks what the game records.
-- What can be missed is in leonidacollectibles_missables, the order of the story in leonidacollectibles_story.

local STORY = require("leonidacollectibles_story")
local DATA = require("leonidacollectibles_missables")
local DETAILS = require("leonidacollectibles_details").story
local JOBS = require("leonidacollectibles_details").task
local TASKS = require("leonidacollectibles_tasks")
local AUTO = require("leonidacollectibles_autos")
local OFF = "not-" -- before the id, among the ticks of a save: the player took back what the mod ticked

local missed = {}

local KINDS = { "Mission", "Stat", "Weapon", "Vehicle", "Clothing", "Animal", "Other" }
local NAMES = { Mission = "Missions", Stat = "Stat Upgrades", Weapon = "Weapons", Vehicle = "Vehicles", Clothing = "Clothing", Animal = "Animals", Other = "Other" }
local KIND = { Mission = "Mission", Stat = "Stat Upgrade", Weapon = "Weapon", Vehicle = "Vehicle", Clothing = "Clothing", Animal = "Animal", Other = "Other" } -- of one entry
local ICONS = { Mission = "story", Stat = "stunts", Weapon = "weapon", Vehicle = "vehicle", Clothing = "style", Animal = "animal", Other = "discover" }
local ANY = 6 -- the row after the five chapters

local host: any = nil
local done = {} -- by the number of the mission in STORY
local at = {} -- the number of a mission, by its name
for i, m in ipairs(STORY) do
    at[m[2]] = at[m[2]] or i
end
-- What must be done before a mission: numbers in STORY. alone: it starts by itself after those, without free roam in between.
local after, alone = {}, {}
for i, m in ipairs(STORY) do
    local d = DETAILS(m[2]) or {}
    after[i] = {}
    for _, name in ipairs(d.after or {}) do
        table.insert(after[i], at[name])
    end
    alone[i] = d.auto == true
end
local tasks = {} -- the codes of a side job that opens an entry, by its name
for _, t in ipairs(TASKS) do
    tasks[t[2]] = t
end
-- The last mission the player starts themself before mission n, or n.
local function gate(n: number): number
    while alone[n] and #after[n] == 1 do
        n = after[n][1]
    end
    return n
end

missed.page = { name = "Missables", lines = {}, lists = true } -- lists: always with its chapters on the left
missed.reached = 1 -- the chapter the player is in
missed.said = {} -- the names in the player's language, by entry
missed.seen = false -- the story of this save was read, not of the last one
missed.known = false -- the story could be read
missed.count = 0 -- missions done
missed.alert = nil -- the warning on the screen: { gate, name, n = missions left, about, spots, rev = another one after each change, age }
missed.cats = {}
missed.spots = {}
missed.trouble = {} -- lines of the data file that are not used, and why

-- steps: drawn as a timeline, in the order in which things are gone. Only what is still open and not ticked.
local soon = { id = "x-soon", name = "Timeline", one = "Missable", spots = {}, found = 0, total = 0, placed = false, fixed = true, steps = true, icon = "clock" }

local record = require("leonidacollectibles_slim").kind({ x = 0, y = 0, z = 0, dist = 0, nowhere = true, tag = "any time", state = "open", far = 900, name = "" },
    { "cat", "name", "real", "kind", "what", "from", "icon", "n", "gate", "last", "closes", "tag", "far" }, #DATA.list)
local entry = {} -- the id of a line, by its name
-- Reads the data file. A line with a mistake in it is left out, the rest stays.
local function build()
    for c = 1, ANY do
        local name = if c == ANY then "Any Chapter" else "Chapter " .. c
        missed.cats[c] = { id = "x-" .. c, name = name, one = "Missable", spots = {}, found = 0, total = 0, placed = false, fixed = true, icon = "clock" }
    end
    local seen = {}
    for _, e in ipairs(DATA.list) do
        if type(e[4]) == "string" then
            entry[e[4]] = e[1]
        end
    end
    for i, e in ipairs(DATA.list) do
        local id, chapter, kind, name = e[1], e[2], e[3], e[4]
        local closes = e.before or e.during
        local why = nil
        if type(id) ~= "string" or type(name) ~= "string" or type(chapter) ~= "number" or missed.cats[chapter] == nil or chapter == ANY then
            why = "it needs an id, a chapter from 1 to 5, a kind and a name"
        elseif e.unsure and type(e.doubt) ~= "string" then
            why = "it is unsure, but not why (doubt)"
        elseif seen[id] then
            why = "its id is there twice"
        elseif closes ~= nil and at[closes] == nil and (e.before ~= nil or DATA.side[closes] == nil) then
            why = "no mission is called " .. tostring(closes)
        elseif e.door ~= nil and at[e.door] == nil then
            why = "no mission is called " .. tostring(e.door)
        elseif e.opens ~= nil and at[e.opens] == nil and tasks[e.opens] == nil and entry[e.opens] == nil then
            why = "no mission is called " .. tostring(e.opens)
        end
        if why ~= nil then
            table.insert(missed.trouble, "missables, entry " .. i .. " (" .. tostring(id) .. ") left out: " .. why)
        else
            seen[id] = true
            local n = if closes ~= nil then at[closes] else nil
            local cat = missed.cats[if n ~= nil then chapter else ANY]
            local s = { id = id, name = name, cat = cat, x = 0, y = 0, z = 0, dist = 0, nowhere = true, tag = "", state = "open", far = 900, from = chapter,
                kind = if NAMES[kind] ~= nil then kind else "Other", what = e[5] or "", closes = closes, n = n, gate = if n ~= nil then gate(n) else nil, door = if n ~= nil and e.door ~= nil then gate(at[e.door]) else nil, last = if n ~= nil then gate(n) else nil, opens = e.opens, clock = e.clock, spot = e.spot, inside = e.during ~= nil, till = e.till,
                side = if n == nil and closes ~= nil then DATA.side[closes] else nil,
                real = name, plain = e.plain, who = e.who, glitch = e.glitch, unsure = e.unsure, doubt = e.doubt, worn = e.worn, wait = e.wait, link = e.link, post = e.post, part = e.part, steps = DATA.steps[id], item = e.item, done = e.done, task = e.task, all = e.all, eaten = e.eaten, order = i }
            s.icon = ICONS[s.kind]
            s = record(s)
            table.insert(cat.spots, s)
            table.insert(missed.spots, s)
        end
        DATA.list[i] = false
    end
end
build()

-- read(base, qualifier, owner): a number of the game's. task(id): has the game recorded this side job as done? found: what is ticked. set: the settings.
function missed.use(menu: any)
    host = menu
    for _, why in ipairs(missed.trouble) do
        host.log(why)
    end
end

-- How many missions the player still has to do before the free roam ahead of mission n ends: all that lead to it and are not done.
-- The second value: others can be played in between, so it is the least.
local past = {} -- done, or something that needs it is done
local open_before = {} -- for each mission: how many before it in the list are not past
local seen_in, count_in, walk = {}, {}, 0
local function lead(n: number): number
    local all = 0
    for _, a in ipairs(after[n]) do
        if not past[a] and seen_in[a] ~= walk then
            seen_in[a] = walk
            all += 1 + lead(a)
        end
    end
    return all
end
local function ahead(n: number)
    if past[n] then
        return 0, false
    end
    local got = count_in[n]
    if got == nil then
        walk += 1
        got = lead(n)
        count_in[n] = got
    end
    return math.max(0, got - (if alone[n] then 1 else 0)), open_before[n] > got
end

local function is_done(name: string): boolean
    local i = at[name]
    if i ~= nil then
        return past[i] == true
    end
    if entry[name] ~= nil and host.found[entry[name]] then
        return true
    end
    local t = tasks[name] or {}
    for k = 3, #t do
        if host.read("highestmedal", 0, t[k]) >= 1 or host.task ~= nil and host.task(t[k]) then
            return true
        end
    end
    return false
end

-- In the player's language.
local function say(text, a)
    return host.F(text, a)
end

-- A mission not done yet keeps its name to itself.
local function called(name: string): string
    return if host.name ~= nil then host.name(name) else name
end
-- Story and tasks are hidden: no names of missions, and none on the list.
local function off(): boolean
    return host.set.story == false
end
-- In the player's language too.
local function masked(text: string): string
    return if host.mask ~= nil then host.mask(text) else text
end
local function english(text: string): string
    return text
end
-- The words around an entry's own text: in the player's language only if that text is. Half a sentence in each helps nobody.
local function words_of(s: any)
    local L = host.L
    return if L ~= nil and L(s.what) ~= s.what then L else english
end
-- All of it; short: without what the menu shows in boxes of its own (the steps, what is uncertain).
local function about(s: any, short: any): string
    local out, L = "", words_of(s)
    if off() then
        out = if s.state == "closed" then L("Closed.") .. " " elseif s.closes ~= nil then L("Closes later in the story.") .. " " else ""
    elseif s.state == "closed" then
        out = string.format(L("Closed with %s."), called(s.closes)) .. " " .. (if s.wait ~= nil then L("If you have it, mark it as collected.") .. " " else "")
        return out .. (if short and s.steps ~= nil then "" else masked(s.what))
    elseif s.closes ~= nil then
        -- the row says in how many missions it closes, this says with which
        out = string.format(L(if s.inside then "In %s." else "Before %s."), if s.till ~= nil then L(s.till) else called(s.closes)) .. " "
    elseif s.from > 1 then
        out = string.format(L("From chapter %d."), s.from) .. " "
    end
    if s.who ~= nil then
        out ..= L(if s.who == "both" then "Jason and Lucia" else s.who) .. ". "
    end
    if s.glitch then
        out ..= L("Needs a glitch.") .. " "
    end
    if short then
        return out .. (if s.steps ~= nil then "" else masked(s.what))
    end
    out ..= masked(s.what)
    local doubt = if s.unsure then " " .. L("Not certain:") .. " " .. masked(s.doubt) else ""
    return out .. (if #out + #doubt > 200 then " " .. L("(Not certain.)") else doubt)
end
function missed.text(s: any): string
    return about(s, true)
end
missed.whole = about

-- Does the game have a record of it?
local function every(list, ok): boolean
    for _, one in ipairs(list) do
        if not ok(one) then
            return false
        end
    end
    return true
end
local function job_done(id): boolean
    return host.task ~= nil and host.task(id) == true
end
local function mission_done(id): boolean
    return host.read("highestmedal", 0, id) >= 1
end
local function have(id): boolean
    return host.found[id] == true
end
local function worn(id): boolean
    return host.worn ~= nil and host.worn(id) == true
end
local function recorded(a): boolean
    if a.task ~= nil then
        return job_done(a.task)
    elseif a.tasks ~= nil then
        return every(a.tasks, job_done)
    elseif a.done ~= nil then
        return mission_done(a.done)
    elseif a.item ~= nil then
        return have(a.item)
    elseif a.items ~= nil then
        return every(a.items, have)
    elseif a.stat ~= nil then
        return host.read(a.stat.base, a.stat.qualifier, a.stat.owner) >= a.stat.min
    elseif a.eaten_any ~= nil then
        for _, one in ipairs(a.eaten_any) do
            if host.read("numconsumed", one[1], one[2]) >= 1 then
                return true
            end
        end
    elseif a.wear ~= nil then
        for _, who in ipairs({ "lucia", "jason" }) do
            local list = a.wear[who]
            if list ~= nil then
                if a.wear.need == "all" then
                    if every(list, worn) then
                        return true
                    end
                else
                    for _, code in ipairs(list) do
                        if worn(code) then
                            return true
                        end
                    end
                end
            end
        end
    end
    return false
end
-- Ticked by the mod from a record that fits, but that nobody saw working yet?
function missed.unsure(s: any): boolean
    local a = AUTO[s.id]
    return a ~= nil and a.likely == true and host.found[s.id] == true and not (host.ticked ~= nil and host.ticked[s.id])
end
-- The player ticked or took back: what the mod must not do again.
function missed.by_hand(s: any, on: boolean, ticked: any)
    local a = AUTO[s.id]
    if a ~= nil and a.likely then
        ticked[OFF .. s.id] = if on then nil else true
        host.found[OFF .. s.id] = ticked[OFF .. s.id]
    end
end
-- Does it surely tick itself, now? Clothes of chapter 1 don't before chapter 2.
function missed.certain(s: any): boolean
    if not missed.known or s.wait ~= nil and missed.reached < s.wait then
        return false
    end
    if s.done ~= nil or s.task ~= nil or s.all ~= nil or s.eaten ~= nil or AUTO[s.id] ~= nil and not AUTO[s.id].likely then
        return true
    end
    local there = if s.item ~= nil and host.spot ~= nil then host.spot(s.item) else nil
    return there ~= nil and host.certain ~= nil and host.certain(there) == true
end

-- Where the story is, and what that means for each entry. Every few seconds.
function missed.look()
    local before_now = missed.count
    missed.last, missed.count = 0, 0
    for i, m in ipairs(STORY) do
        local on = false
        for k = 3, #m do
            on = on or host.read("highestmedal", 0, m[k]) >= 1
        end
        done[i] = on
        if on then
            missed.last = i
            missed.count += 1
        end
    end
    missed.known, missed.seen = missed.count > 0, true
    local open = 0
    for i = 1, #STORY do
        past[i] = done[i]
    end
    for _ = 1, 2 do -- what leads to a mission comes before it in the list, all but one (Fresh Evidence), so twice
        for i = #STORY, 1, -1 do
            if past[i] then
                for _, a in ipairs(after[i]) do
                    past[a] = true
                end
            end
        end
    end
    for i = 1, #STORY do
        open_before[i] = open
        open += if past[i] then 0 else 1
    end
    table.clear(count_in)
    local calm = missed.count - before_now <= 2 -- more at once: another save, nothing the player just did
    local now = 1
    if missed.last > 0 then
        now = STORY[missed.last][1]
        local after = STORY[missed.last + 1]
        now = if after ~= nil then math.max(now, after[1]) else now
    end
    missed.reached = now
    for _, s in ipairs(missed.spots) do
        if not host.found[s.id] then
            local got = s.item ~= nil and host.found[s.item] == true
            got = got or s.done ~= nil and host.read("highestmedal", 0, s.done) >= 1
            got = got or s.task ~= nil and host.task ~= nil and host.task(s.task)
            if not got and s.all ~= nil then -- a job in several parts: every one of them
                got = true
                for _, part in ipairs(s.all) do
                    got = got and host.read("highestmedal", 0, part) >= 1
                end
            end
            got = got or s.eaten ~= nil and host.read("numconsumed", s.eaten[1], s.eaten[2]) >= 1
            local auto, looks = AUTO[s.id], false
            if not got and auto ~= nil then
                looks = recorded(auto)
                got = looks and not (auto.likely and host.found[OFF .. s.id]) -- the player took this one back: it stays off
            end
            if got and (s.wait == nil or missed.reached >= s.wait) then
                if looks and AUTO[s.id].likely then
                    host.log("missables: ticked, but not certain: " .. s.id)
                end
                host.found[s.id] = true
            end
        end
        s.left = nil
        s.state, s.tag, s.far = "open", "any time", 900
        if s.n ~= nil then
            if s.part ~= nil and host.read("highestmedal", 0, s.part) >= 1 or s.part == nil and done[s.n] then
                s.state, s.tag, s.far = "closed", if s.wait ~= nil then "not marked" else "closed", 999
            else
                s.gate = if s.door ~= nil and not past[s.door] then s.door else s.last -- the door is shut, and it is still open: until it closes
                s.far, s.about = ahead(s.gate)
                s.tag = if s.far == 0 then (if s.about then "may be next" else "closes next") else "closes in " .. (if s.about then "~" else "") .. s.far
            end
        elseif s.side ~= nil and host.read("highestmedal", 0, s.side) >= 1 then
            s.state, s.tag, s.far = "closed", if s.wait ~= nil then "not marked" else "closed", 999
        end
        if s.opens ~= nil then
            local now_open = is_done(s.opens)
            s.fresh = now_open and (s.fresh == true or s.ready == false and calm)
            s.since = s.since or s.fresh -- it opened while playing, so a limit in game time still counts
            s.ready = now_open
        end
        s.name = if off() and s.plain ~= nil then (if host.L ~= nil then host.L(s.plain) else s.plain) else missed.said[s] or s.real
    end
    missed.fill()
    missed.renew()
end

-- Not on the page at all: the missions, while story and tasks are hidden.
function missed.gone(s: any): boolean
    return s.kind == "Mission" and off() or host.veil ~= nil and host.veil.gone(s.id)
end

function missed.hidden(s: any): boolean
    return s.from > missed.reached and host.set.later ~= true
end

local function before(a: any, b: any): boolean
    return if a.far == b.far then a.order < b.order else a.far < b.far
end

-- The rows of the page and their counts. The rows stay the same tables: the menu knows an open list by its row.
for i = 1, ANY + 1 do
    missed.page.lines[i] = { fixed = true, value = "" }
end
local function row(i: number, name: string, icon: string, cat: any, value: string, hint: string, dim: any, full: any)
    local l = missed.page.lines[i]
    l.name, l.icon, l.cat, l.value, l.hint, l.dim, l.done = name, icon, cat, value, hint, dim, full
end
function missed.fill()
    table.clear(soon.spots)
    local now = 0
    missed.near = 0 -- how many close within the warning
    local lead = if host.set.warn > 0 then host.set.warn else 3
    for _, s in ipairs(missed.spots) do
        s.step = nil
        if s.state == "open" and not host.found[s.id] and not missed.gone(s) and s.from <= missed.reached and (s.n ~= nil or s.clock ~= nil and s.since) then
            s.step = if s.clock ~= nil and s.since then -2 elseif s.far == 0 then -1 else s.gate
            now += if s.step < 0 then 1 else 0
            missed.near += if s.n ~= nil and s.far <= lead then 1 else 0
            table.insert(soon.spots, s)
        end
    end
    table.sort(soon.spots, function(a: any, b: any): boolean
        if a.step == b.step then
            return a.order < b.order
        elseif a.step < 0 or b.step < 0 or a.far == b.far then
            return a.step < b.step
        end
        return a.far < b.far
    end)
    soon.total = #soon.spots
    row(1, soon.name, "nextup", soon.id, if now > 0 then say("%d now", now) elseif #soon.spots > 0 then tostring(#soon.spots) else say("none"), if not missed.known then "The story could not be read yet."
        else "What is still open, and before which mission it is gone. What you have or missed is left out.", #soon.spots == 0)
    for c, cat in ipairs(missed.cats) do
        local n, all, later, gone = 0, 0, 0, 0
        for _, s in ipairs(cat.spots) do
            if missed.gone(s) then
                -- not even counted
            elseif missed.hidden(s) then
                later += 1
            elseif host.veil == nil or host.veil.need(s.id) == nil then -- one that is only shown counts for nothing
                all += 1
                if host.found[s.id] then
                    n += 1
                elseif s.state == "closed" then
                    gone += 1
                end
            end
        end
        cat.found, cat.total = n, all
        if all == 0 and later > 0 then
            row(c + 1, cat.name, "clock", nil, "hidden", later .. " missables. They show once you are in this chapter, or now with Later Missables in Settings.", true)
        else
            local hint = if c == ANY then "One chance each, but no closing point." else "What closes in this chapter, the soonest first. The number is how many story missions you have left, at the least."
            if gone > 0 then
                hint ..= " " .. gone .. " closed and not marked: mark those you have."
            end
            if later > 0 then
                hint ..= " " .. later .. " more in later chapters."
            end
            row(c + 1, cat.name, "clock", cat.id, n .. "/" .. all, hint, false, n == all)
        end
    end
end
missed.soon = soon

-- The rows of an open list, under a heading for each kind. view: 1 to find, 2 found, 3 all.
function missed.rows(cat: any, view: number, list: any)
    table.clear(list)
    if cat == soon then
        local last = nil
        for _, s in ipairs(soon.spots) do
            if s.step ~= last then
                last = s.step
                local name = if last == -2 then say("Do it now: the clock is running") elseif last == -1 then say("Before your next mission")
                    elseif off() then say("Before a later mission") else say("Before %s", called(STORY[last][2]))
                local value = if last == -2 then say("time limit") elseif last == -1 then (if s.about then say("may be the last chance") else say("last chance"))
                    elseif s.far == 1 then say("1 mission left") else say("%d missions left", s.far)
                table.insert(list, { id = "x-head", head = true, step = true, near = last < 0, name = name, cat = cat, value = value, nowhere = true, icon = "clock" })
            end
            table.insert(list, s)
        end
        return
    end
    local groups = {}
    for _, s in ipairs(cat.spots) do
        local got = host.found[s.id] == true
        if (view == 3 or got == (view == 2)) and not missed.hidden(s) and not missed.gone(s) then
            groups[s.kind] = groups[s.kind] or {}
            table.insert(groups[s.kind], s)
        end
    end
    for _, kind in ipairs(KINDS) do
        local g = groups[kind]
        if g ~= nil then
            table.sort(g, before)
            table.insert(list, { id = "x-head", head = true, name = NAMES[kind], cat = cat, value = tostring(#g), nowhere = true, icon = ICONS[kind] })
            for _, s in ipairs(g) do
                table.insert(list, s)
            end
        end
    end
end

-- Warnings: once when a closing point is a few missions away, once more when it is next. One at a time, and each stays on the screen until the
-- player closes it (leonidacollectibles_alert draws it).
local told, pause = {}, 0
function missed.reset() -- another save
    table.clear(told)
    pause, missed.seen, missed.alert = 0, false, nil
    for _, s in ipairs(missed.spots) do
        s.ready, s.fresh, s.since = nil, nil, nil
    end
end
-- What has just become possible: one message for each with a time limit, one for all the others.
local function stop(text) -- a name can end in ! or ?
    local last = string.sub(text, -1)
    return if last == "!" or last == "?" then text else text .. "."
end
-- For a message: what kind of thing it is, for whom, and what to do, in at most two sentences.
local function brief(s: any): string
    local what = masked(s.what)
    local out, n = "", 0
    for one in string.gmatch(what .. " ", "(.-[%.!%?])%s+") do
        if n < 2 and (n == 0 or #out + #one < 200) then
            out ..= (if n > 0 then " " else "") .. one
            n += 1
        else
            break
        end
    end
    out = if out ~= "" then out else what
    return if s.unsure and #out + #s.doubt < 260 then out .. " " .. words_of(s)("Not certain:") .. " " .. masked(s.doubt) else out
end
local function now_possible(): boolean
    local names, about = {}, nil
    for _, s in ipairs(missed.spots) do
        if s.fresh and (host.found[s.id] or s.state ~= "open" or missed.gone(s) or s.from > missed.reached and s.n ~= nil) then
            s.fresh = nil
        elseif s.fresh and s.clock ~= nil then
            s.fresh = nil
            host.notify(stop(s.name) .. " " .. masked(s.clock), "Now possible", s)
            host.log("missables: now possible: " .. s.id)
            return true
        end
    end
    for _, s in ipairs(missed.spots) do
        if s.fresh then
            s.fresh, about = nil, about or s
            table.insert(names, s.name)
        end
    end
    if #names > 0 then
        local list = table.concat(names, ", ", 1, math.min(4, #names)) .. (if #names > 4 then string.format(if host.L ~= nil then host.L(" and %d more") else " and %d more", #names - 4) else "")
        host.notify(stop(list) .. (if #names == 1 then " " .. brief(about) else ""), "Now possible", about)
        host.log("missables: now possible: " .. list)
    end
    return #names > 0
end

-- What else is known, as lines for the menu: { label, text }.
function missed.about(s: any)
    local out = {}
    local job = if off() or s.kind ~= "Mission" then nil else JOBS(s.real)
    for _, l in ipairs(if job ~= nil then { { "Where", job.place }, { "Start", job.how }, { "Time", job.time } } else {}) do
        if l[2] ~= nil then
            table.insert(out, { l[1], masked(l[2]) })
        end
    end
    if s.opens ~= nil and not s.ready and not off() then
        table.insert(out, { "After", called(s.opens) })
    end
    if s.clock ~= nil then
        table.insert(out, { "Time limit", masked(s.clock) })
    end
    if s.link ~= nil then
        local short = missed.short(s.link)
        table.insert(out, { "Guide", if s.post then say("General list on Reddit: %s", short) else short })
    end
    return out
end
-- A link as short as it can be typed: Reddit's posts have a short address of their own.
function missed.short(link: string): string
    local post = string.match(link, "/comments/(%w+)")
    return if post ~= nil then "redd.it/" .. post else (string.gsub(link, "^https://w*%.?", ""))
end
-- What to do, one after the other.
function missed.steps(s: any)
    if s.steps == nil then
        return nil
    end
    local out = {}
    for n, one in ipairs(s.steps) do
        out[n] = { tostring(n), masked(one) }
    end
    return out
end
-- What the menu warns about: { mark, heading, text, text }.
function missed.notes(s: any)
    local out = {}
    if s.unsure or s.worn then
        local one = { "!", "Not certain" }
        if s.unsure then
            table.insert(one, masked(s.doubt))
        end
        if s.worn then
            table.insert(one, masked(DATA.worn))
        end
        table.insert(out, one)
    end
    if missed.unsure(s) then
        table.insert(out, { "!", "Marked as collected, but not certain", "The mod marked this entry as collected from the game's records. If that is wrong, remove the entry from *Collected*. The mod won't mark it again. Please also send a report (*Settings, Report a Problem*)." })
    end
    if s.wait ~= nil and missed.reached < s.wait and not host.found[s.id] then
        table.insert(out, { "i", false, "Not marked automatically before chapter 2. You can mark it as collected yourself." })
    end
    return out
end

-- On the timeline: can it be done now?
function missed.late(s: any)
    return s.opens ~= nil and not s.ready
end
function missed.now(s: any)
    if missed.late(s) then
        return if off() then say("not yet") else say("after %s", called(s.opens))
    end
    return if s.inside then say("inside the mission") else say("open now")
end

-- Where a route can lead to: the thing itself on another list, or the start of the job. nil: no place known.
function missed.way(s: any)
    if host.found[s.id] or s.state == "closed" then
        return nil
    end
    local id = s.spot or s.item
    local there = if id ~= nil and host.spot ~= nil then host.spot(id) else nil
    if there ~= nil and not there.nowhere then
        return there
    end
    local job = if off() or s.kind ~= "Mission" then nil else JOBS(s.real)
    if job == nil or job.at == nil then
        return nil
    end
    s.x, s.y, s.z = job.at[1], job.at[2], job.at[3]
    return s
end

function missed.hush() -- turned off: what has become possible meanwhile is no news later
    for _, s in ipairs(missed.spots) do
        s.fresh = nil
    end
end
function missed.warn(dt: number)
    pause -= dt
    if host.set.warn <= 0 or not missed.known or pause > 0 then
        return
    end
    if now_possible() then
        pause = 20
        return
    end
    local first, open = nil, missed.alert
    for _, s in ipairs(missed.spots) do
        if s.n ~= nil and not past[s.gate] and s.state == "open" and not host.found[s.id] and not missed.gone(s) and s.far <= host.set.warn and s.from <= missed.reached
            and not told[s.gate .. (if s.far == 0 then "!" else "")] and (first == nil or s.far < first.far or s.far == first.far and s.gate < first.gate) then
            first = s
        end
    end
    if first == nil or open ~= nil and first.far >= open.n then
        return -- the open one stays, the next one waits until the player has closed it
    end
    if open ~= nil then
        told[tostring(open.gate)] = nil -- what is closer goes first, this one comes back
    end
    told[tostring(first.gate)] = true
    missed.alert = { gate = first.gate, name = STORY[first.gate][2], rev = 0, age = 0 }
    missed.renew()
    host.log("missables: " .. missed.alert.name .. ", " .. first.far .. " missions away, " .. #missed.alert.spots .. " still open")
end
-- The warning that is on the screen follows the game: what is collected goes, and with the last one the warning.
function missed.renew()
    local a = missed.alert
    if a == nil then
        return
    end
    local spots = {}
    for _, s in ipairs(missed.spots) do
        if s.n ~= nil and s.gate == a.gate and s.state == "open" and not host.found[s.id] and not missed.gone(s) and s.from <= missed.reached then
            table.insert(spots, s)
        end
    end
    if #spots == 0 or past[a.gate] or host.set.warn <= 0 or host.set.missables == false then
        missed.alert = nil
        return
    end
    if a.spots == nil or #a.spots ~= #spots or a.n ~= spots[1].far or a.about ~= spots[1].about then
        a.rev += 1
    end
    a.spots, a.n, a.about = spots, spots[1].far, spots[1].about
    if a.n == 0 then
        told[a.gate .. "!"] = true
    end
end
function missed.unwarn() -- the player closed it
    missed.alert, pause = nil, 20
end
-- When it closes: in the player's language only if the entry's own text is.
function missed.lead(a: any): string
    local L, n = words_of(a.spots[1]), a.n
    if off() then
        return if n == 0 then L(if a.about then "Something may close with your next mission." else "Something closes with your next mission.")
            else string.format(L(if n == 1 then (if a.about then "Something closes in about %d mission." else "Something closes in %d mission.")
                elseif a.about then "Something closes in about %d missions." else "Something closes in %d missions."), n)
    end
    return if n == 0 then string.format(L(if a.about then "%s may be your next mission." else "%s is your next mission."), called(a.name))
        else string.format(L(if n == 1 then (if a.about then "%s is about %d mission away." else "%s is %d mission away.")
            elseif a.about then "%s is about %d missions away." else "%s is %d missions away."), called(a.name), n)
end
-- One entry of it: its name, icon and picture (the id it is known by), three words, and its guide: steps, or a text. doubt: what is not certain.
function missed.card(s: any)
    local L, doubt = words_of(s), {}
    if s.unsure then
        table.insert(doubt, masked(s.doubt))
    end
    if s.worn then
        table.insert(doubt, masked(DATA.worn))
    end
    local steps = missed.steps(s)
    return { name = s.name, icon = s.icon, picture = missed.picture(s), text = if steps == nil then masked(s.what) else nil, steps = steps, doubt = table.concat(doubt, " "),
        chips = { string.format(L("Chapter %d"), s.from), L(KIND[s.kind]), missed.now(s) } }
end
function missed.kind(s: any): string
    return KIND[s.kind]
end
function missed.picture(s: any): string?
    return DATA.shown[s.id] or s.item
end

return missed
