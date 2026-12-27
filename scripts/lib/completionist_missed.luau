--!nonstrict
-- The Missables page: follows the story, says what closes soon, and ticks what the game records.
-- What can be missed is in completionist_missables, the order of the story in completionist_story.

local STORY = require("completionist_story")
local DATA = require("completionist_missables")

local missed = {}

local KINDS = { "Mission", "Stat", "Weapon", "Vehicle", "Clothing", "Animal", "Other" }
local NAMES = { Mission = "Missions", Stat = "Stat Upgrades", Weapon = "Weapons", Vehicle = "Vehicles", Clothing = "Clothing", Animal = "Animals", Other = "Other" }
local ICONS = { Mission = "story", Stat = "stunts", Weapon = "weapon", Vehicle = "vehicle", Clothing = "style", Animal = "animal", Other = "discover" }
local ANY = 6 -- the row after the five chapters

local host: any = nil
local done = {} -- by the number of the mission in STORY
local at = {} -- the number of a mission, by its name
for i, m in ipairs(STORY) do
    at[m[2]] = at[m[2]] or i
end

missed.page = { name = "Missables", lines = {} }
missed.reached = 1 -- the chapter the player is in
missed.known = false -- the story could be read
missed.count = 0 -- missions done
missed.cats = {}
missed.spots = {}
missed.trouble = {} -- lines of the data file that are not used, and why

local soon = { id = "x-soon", name = "Closing Soon", one = "Missable", spots = {}, found = 0, total = 0, placed = false, fixed = true, icon = "clock" }

-- Reads the data file. A line with a mistake in it is left out, the rest stays.
local function build()
    for c = 1, ANY do
        local name = if c == ANY then "Any Chapter" else "Chapter " .. c
        missed.cats[c] = { id = "x-" .. c, name = name, one = "Missable", spots = {}, found = 0, total = 0, placed = false, fixed = true, icon = "clock" }
    end
    local seen = {}
    for i, e in ipairs(DATA.list) do
        local id, chapter, kind, name = e[1], e[2], e[3], e[4]
        local closes = e.before or e.during
        local why = nil
        if type(id) ~= "string" or type(name) ~= "string" or type(chapter) ~= "number" or missed.cats[chapter] == nil or chapter == ANY then
            why = "it needs an id, a chapter from 1 to 5, a kind and a name"
        elseif seen[id] then
            why = "its id is there twice"
        elseif closes ~= nil and at[closes] == nil and (e.before ~= nil or DATA.side[closes] == nil) then
            why = "no mission is called " .. tostring(closes)
        end
        if why ~= nil then
            table.insert(missed.trouble, "missables, entry " .. i .. " (" .. tostring(id) .. ") left out: " .. why)
        else
            seen[id] = true
            local n = if closes ~= nil then at[closes] else nil
            local cat = missed.cats[if n ~= nil then chapter else ANY]
            local s = { id = id, name = name, cat = cat, x = 0, y = 0, z = 0, dist = 0, nowhere = true, note = e[5] or "", tag = "", state = "open", far = 900, from = chapter,
                kind = if NAMES[kind] ~= nil then kind else "Other", what = e[5] or "", closes = closes, n = n, inside = e.during ~= nil, till = e.till,
                side = if n == nil and closes ~= nil then DATA.side[closes] else nil,
                real = name, plain = e.plain, who = e.who, glitch = e.glitch, unsure = e.unsure, item = e.item, done = e.done, task = e.task, all = e.all, eaten = e.eaten, order = i }
            s.icon = ICONS[s.kind]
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

-- How many missions are still ahead of mission n: those not done, or fewer when a later one is done already
-- (the story is not played strictly in order).
-- The second value: the two ways to count differ, so it is only about that many.
local open_before = {} -- for each mission: how many before it are not done. Counted once for all entries.
local function ahead(n: number)
    local open = open_before[n]
    local least = math.max(0, math.min(open, n - missed.last - 1))
    return least, least ~= open
end

-- A mission not done yet keeps its name to itself.
local function called(name: string): string
    return if host.name ~= nil then host.name(name) else name
end
-- Story and tasks are hidden: no names of missions, and none on the list.
local function off(): boolean
    return host.set.story == false
end
local function about(s: any): string
    local out = ""
    if off() then
        out = if s.state == "closed" then "Closed. Have it? Tick it. " elseif s.closes ~= nil then "Closes later in the story. " else ""
    elseif s.state == "closed" then
        return "Closed with " .. called(s.closes) .. ". Have it? Tick it. " .. s.what
    elseif s.closes ~= nil then
        -- the row says in how many missions it closes, this says with which
        out = (if s.inside then "In " else "Before ") .. (if s.till ~= nil then s.till else called(s.closes)) .. ". "
    elseif s.from > 1 then
        out = "From chapter " .. s.from .. ". "
    end
    if s.who ~= nil then
        out ..= (if s.who == "both" then "Jason and Lucia" else s.who) .. ". "
    end
    if s.glitch then
        out ..= "Needs a glitch. "
    end
    return out .. (if host.mask ~= nil then host.mask(s.what) else s.what) .. (if s.unsure then " (Not certain.)" else "")
end

-- Where the story is, and what that means for each entry. Every few seconds.
function missed.look()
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
    missed.known = missed.count > 0
    local open = 0
    for i = 1, #STORY + 1 do
        open_before[i] = open
        open += if done[i] then 0 else 1
    end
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
            if got then
                host.found[s.id] = true
            end
        end
        s.left = nil
        s.state, s.tag, s.far = "open", "any time", 900
        if s.n ~= nil then
            if done[s.n] then
                s.state, s.tag, s.far = "closed", "closed", 999
            else
                s.far, s.about = ahead(s.n)
                s.tag = if s.far == 0 then (if s.about then "may be next" else "closes next") else "closes in " .. (if s.about then "~" else "") .. s.far
            end
        elseif s.side ~= nil and host.read("highestmedal", 0, s.side) >= 1 then
            s.state, s.tag, s.far = "closed", "closed", 999
        end
        s.note = about(s)
        s.name = if off() and s.plain ~= nil then s.plain else s.real
    end
    missed.fill()
end

-- Not on the page at all: the missions, while story and tasks are hidden.
function missed.gone(s: any): boolean
    return s.kind == "Mission" and off()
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
    local lead = if host.set.warn > 0 then host.set.warn else 3
    for _, s in ipairs(missed.spots) do
        if s.n ~= nil and s.state == "open" and s.far <= lead and not host.found[s.id] and not missed.gone(s) and s.from <= missed.reached then
            table.insert(soon.spots, s)
        end
    end
    table.sort(soon.spots, before)
    soon.total = #soon.spots
    row(1, soon.name, "nextup", soon.id, if #soon.spots > 0 then tostring(#soon.spots) else "none", if not missed.known then "The story could not be read yet."
        else "What you do not have yet and what closes within the next " .. lead .. " story missions.", #soon.spots == 0)
    for c, cat in ipairs(missed.cats) do
        local n, all, later, gone = 0, 0, 0, 0
        for _, s in ipairs(cat.spots) do
            if missed.gone(s) then
                -- not even counted
            elseif missed.hidden(s) then
                later += 1
            else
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
            row(c + 1, cat.name, "clock", nil, "hidden", later .. " missables. They show once you are in this chapter, or now with Later Chapters on the Settings page.", true)
        else
            local hint = if c == ANY then "One chance each, but no closing point." else "What closes in this chapter, the soonest first. The number is how many story missions you have left."
            if gone > 0 then
                hint ..= " " .. gone .. " closed without a tick: tick those you have."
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

-- Warnings: once when a closing point is a few missions away, once more when it is next. One message at a time.
local told, pause = {}, 0
function missed.reset() -- another save
    table.clear(told)
    pause = 0
end
function missed.warn(dt: number)
    pause -= dt
    if host.set.warn <= 0 or not missed.known or pause > 0 then
        return
    end
    local first = nil
    for _, s in ipairs(missed.spots) do
        if s.n ~= nil and s.state == "open" and not host.found[s.id] and not missed.gone(s) and s.far <= host.set.warn and s.from <= missed.reached
            and not told[s.closes .. (if s.far == 0 then "!" else "")] and (first == nil or s.far < first.far or s.far == first.far and s.n < first.n) then
            first = s
        end
    end
    if first == nil then
        return
    end
    local names, more = {}, 0
    for _, s in ipairs(missed.spots) do
        if s.n == first.n and s.state == "open" and not host.found[s.id] and not missed.gone(s) and s.from <= missed.reached then
            if #names < 3 then
                table.insert(names, s.name)
            else
                more += 1
            end
        end
    end
    told[first.closes] = true
    if first.far == 0 then
        told[first.closes .. "!"] = true
    end
    pause = 20
    local list = table.concat(names, ", ") .. (if more > 0 then " and " .. more .. " more" else "")
    host.notify((if off() then "Something " .. (if first.far == 0 then (if first.about then "may close" else "closes") .. " with your next mission. "
        else "closes in " .. (if first.about then "about " else "") .. first.far .. (if first.far == 1 then " mission. " else " missions. ")) elseif first.far == 0 then called(first.closes) .. (if first.about then " may be" else " is") .. " your next mission. " else called(first.closes) .. " is " .. (if first.about then "about " else "") .. first.far .. (if first.far == 1 then " mission" else " missions") .. " away. ")
        .. "Still open: " .. list .. ".", if first.far == 0 then "Last chance" else "Closing soon")
    host.log("missables: " .. first.closes .. ", " .. first.far .. " missions away: " .. list)
end

return missed
