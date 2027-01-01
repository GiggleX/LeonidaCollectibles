--!nonstrict
-- The story's missions and the optional tasks as lists: done or not, as the game has it. Added for Leonida Collectibles.
-- What is not done yet has no name and no description until the player asks for it. In plain Lua, for tests/test_missions.py.
local STORY = require("leonidacollectibles_story")
local TASKS = require("leonidacollectibles_tasks")
local TEXT = require("leonidacollectibles_mission_text")
local NEUTRAL = require("leonidacollectibles_neutral")
local DETAILS = require("leonidacollectibles_details")
local LETTERS = require("leonidacollectibles_letters")
local entry = require("leonidacollectibles_slim").kind({ name = "", note = "", x = 0, y = 0, z = 0, dist = 0, nowhere = true, tag = "", mission = true },
    { "cat", "nth", "chapter", "real", "owners", "name" }, #STORY + #TASKS)

local host = nil
local shown = {} -- the ones the player asked for, until the game is closed
local asked = nil -- the one Reveal was pressed on once
local PLACES = { ["Ocean Beach"] = true, ["Island Dreams"] = true } -- a district and a shop have these names too
local names = {} -- the names to look for in other texts, the longest first
local words = {} -- the names of one word: only a mission after one of these
local BEFORE = { "mission ", "After ", "after ", "Before ", "before ", "During ", "during ", "with ", "do " }

local starts = {} -- by id: the place where it starts is known
local function list(id, name, one, rows, details)
    local cat = { id = id, name = name, one = one, spots = {}, found = 0, total = #rows, placed = false, fixed = true, missions = true, waiting = true }
    local number = 0 -- ticks are saved under it, so a mission added later has one of its own
    for i, r in ipairs(rows) do
        number = number + (r.id == nil and 1 or 0)
        local owners = {}
        for k = 3, #r do
            table.insert(owners, r[k])
        end
        cat.spots[i] = entry({ id = id .. "-" .. (r.id or number), cat = cat, mission = true, nth = i, chapter = r[1], real = r[2], owners = owners, name = "", note = "",
            x = 0, y = 0, z = 0, dist = 0, nowhere = true, tag = "" })
        local more = details(r[2])
        local at = more ~= nil and more.at
        if at then
            starts[cat.spots[i].id] = true
            cat.spots[i].x, cat.spots[i].y, cat.spots[i].z = at[1], at[2], at[3]
        end
    end
    return cat
end

local missions = { story = list("mission", "Story Missions", "Mission", STORY, DETAILS.story), tasks = list("task", "Optional Tasks", "Task", TASKS, DETAILS.task) }
missions.cats = { missions.story, missions.tasks }
local by_name = {}
for _, cat in ipairs(missions.cats) do
    for _, s in ipairs(cat.spots) do
        if by_name[s.real] == nil then
            by_name[s.real] = s
            if not string.find(s.real, " ", 1, true) then
                table.insert(words, s.real)
            elseif not PLACES[s.real] then
                table.insert(names, s.real)
            end
        end
    end
end
table.sort(names, function(a, b)
    return #a > #b
end)

-- with: found, read (a statistic), task (the game's own mark), set, F, L.
function missions.use(with)
    host = with
end

-- Only what is not done yet is asked again. After another save was loaded, found is empty and everything is.
function missions.look()
    for _, cat in ipairs(missions.cats) do
        cat.found = 0
        for _, s in ipairs(cat.spots) do
            if not host.found[s.id] then
                for _, code in ipairs(s.owners) do
                    if host.read("highestmedal", 0, code) >= 1 or cat == missions.tasks and host.task(code) then
                        host.found[s.id] = true
                        break
                    end
                end
            end
            cat.found = cat.found + (host.found[s.id] and 1 or 0)
        end
        cat.waiting = nil
    end
end

function missions.open(s)
    return host.found[s.id] == true or host.set.story == true and (host.set.titles == true or shown[s.id] == true)
end

-- Reveals one: true once it shows. The first press only asks. Pressed on one that shows, it is hidden again.
function missions.reveal(s)
    if shown[s.id] then
        shown[s.id], asked = nil, nil
        return false
    elseif asked ~= s.id then
        asked = s.id
        return false
    end
    shown[s.id], asked = true, nil
    return true
end
function missions.asked(s)
    return asked == s.id
end
function missions.forget() -- another entry was picked
    asked = nil
end

local function called(s)
    if host.set.story ~= true then -- story and tasks are off: not even which number it is
        return host.F("(hidden mission)")
    end
    return host.F(s.cat == missions.story and "Story mission %d" or "Optional task %d", s.nth)
end

-- A mission's name for other pages and messages: its number while it is hidden.
local function L(text)
    return host.L ~= nil and host.L(text) or text
end
local own = {} -- id = { the game's name, its description }, in the game's language
local function title(s)
    return own[s.id] ~= nil and own[s.id][1] or L(s.real)
end
function missions.name(real)
    local s = by_name[real]
    if s == nil or missions.open(s) then
        return s ~= nil and title(s) or L(real)
    end
    return called(s)
end
-- many, told: leonidacollectibles_speak. When the game told its names, or another language was picked.
function missions.words(many, told)
    own = {}
    for _, cat in ipairs(missions.cats) do
        local list, ids = {}, {}
        for i, s in ipairs(cat.spots) do
            list[i], ids[i] = s.real, string.format("%08x", s.owners[1] or 0)
        end
        local got, says = many(list, ids) or {}, told(ids) or {}
        for i, s in ipairs(cat.spots) do
            local name, about = got[i] ~= L(s.real) and got[i], says[i]
            if name or about then
                own[s.id] = { name or nil, about or nil }
            end
        end
    end
end

local function swap(text, from, new)
    local a, b = string.find(text, from, 1, true)
    while a ~= nil do
        text = string.sub(text, 1, a - 1) .. new .. string.sub(text, b + 1)
        a, b = string.find(text, from, a + #new, true)
    end
    return text
end

-- What an entry says instead while the names of missions are hidden. nil: its own text gives nothing away.
function missions.neutral(id)
    local text = (host.set.story ~= true or host.set.titles ~= true) and NEUTRAL[id] or nil
    return text ~= nil and L(host.tools ~= nil and host.tools(text) or text) or nil -- tools: no names of those the player does not have
end

-- The names by their first word, so a text is only searched for those that can be in it: VISE stops a script that does too much in one tick.
local first = {} -- word = { place in names or words, ... }; words come after all names
local function start(text)
    return string.match(text, "[^%s%p]+") or text
end
for i, n in ipairs(names) do
    local w = start(n)
    first[w] = first[w] or {}
    table.insert(first[w], i)
end
for i, n in ipairs(words) do
    local w = start(n)
    first[w] = first[w] or {}
    table.insert(first[w], #names + i)
end
local inside, texts = {}, 0 -- text = the names in it, the longest first; false: none
local function names_in(text)
    local got = inside[text]
    if got ~= nil then
        return got
    end
    local seen
    got = false
    for w in string.gmatch(text, "[^%s%p]+") do
        for _, i in ipairs(first[w] or {}) do
            if string.find(text, names[i] or words[i - #names], 1, true) ~= nil then
                got, seen = got or {}, seen or {}
                if not seen[i] then
                    seen[i] = true
                    table.insert(got, i)
                end
            end
        end
    end
    if got then
        table.sort(got)
    end
    if texts >= 400 then
        inside, texts = {}, 0
    end
    inside[text] = got
    texts = texts + 1
    return got
end

-- A text of another page without the names of hidden missions.
function missions.mask(whole)
    local text = LETTERS.plainly(whole) -- without bold names: a name that is swapped must not leave a star behind
    local got = names_in(text)
    if not got then
        return whole
    end
    local before = text
    for _, i in ipairs(got) do
        local n = names[i] or words[i - #names]
        if missions.open(by_name[n]) then
            -- it may be read
        elseif i <= #names then
            text = swap(text, n, called(by_name[n]))
        else
            for _, w in ipairs(BEFORE) do
                text = swap(text, w .. n, w .. called(by_name[n]))
            end
        end
    end
    return text == before and whole or text
end

-- The same in the player's language. A text with a hidden name in it stays in English: in a translation nobody could find the name.
-- known: the translation, if the caller has it.
function missions.say(text, known)
    local safe = missions.mask(text)
    return safe ~= text and safe or known or L(text)
end

-- What is known about one, as lines: { label, text }. nil while its name is hidden.
function missions.about(s)
    local m = (s.cat == missions.story and DETAILS.story or DETAILS.task)(s.real)
    if m == nil or not missions.open(s) then
        return nil
    end
    local out = {}
    local function line(label, text)
        if text ~= nil then
            table.insert(out, { label, missions.mask(text) })
        end
    end
    line("Where", m.place)
    line("Plays", m.who)
    line("For", m.by)
    if m.after ~= nil then
        local all = {}
        for i, n in ipairs(m.after) do
            all[i] = missions.name(n)
        end
        table.insert(out, { "After", table.concat(all, ", ") })
    end
    line("Start", m.how)
    line("Time", m.time)
    line("Tip", m.tip)
    if m.unsure then
        table.insert(out, { "", "Sources disagree on some of this." })
    end
    return out
end
-- Can a route be set to where it starts?
function missions.way(s)
    return missions.open(s) and not host.found[s.id] and starts[s.id] == true
end

local function dress(s, cat)
    if missions.open(s) then
        s.name, s.note, s.tag = title(s), own[s.id] ~= nil and own[s.id][2] or TEXT[s.real] or "", "not done"
    else
        s.name, s.tag = called(s), "hidden"
        s.note = asked == s.id and "Press again to reveal the name and description." or "Not done yet, so its name and description are hidden."
    end
end

-- The rows of the open list, under a heading for each chapter. view: 1 to find, 2 found, 3 all.
function missions.rows(cat, view, rows)
    table.clear(rows)
    local chapter, head = nil, nil
    for _, s in ipairs(cat.spots) do
        if s.chapter ~= chapter then
            chapter = s.chapter
            head = { id = "x-head", head = true, name = chapter > 5 and "Any Chapter" or "Chapter " .. chapter, cat = cat, nowhere = true, icon = "clock", n = 0, all = 0 }
        end
        local got = host.found[s.id] == true
        head.all = head.all + 1
        head.n = head.n + (got and 1 or 0)
        head.value = head.n .. "/" .. head.all
        if view == 3 or got == (view == 2) then
            if not head.on then
                head.on = true
                table.insert(rows, head)
            end
            dress(s, cat)
            table.insert(rows, s)
        end
    end
    if cat == missions.tasks and view ~= 2 and #rows > 0 then
        table.insert(rows, { id = "x-head", head = true, name = "More without a name yet: they only show in the count", cat = cat, nowhere = true, icon = "story", value = "" })
    end
end

-- The lines of the menu for the story and the tasks. They are only there while the player wants them. pages: the menu's.
local taken, was = {}, true
function missions.lines(pages)
    local on = host.set.story == true
    if on == was then
        return
    end
    was = on
    if on then
        for i = #taken, 1, -1 do
            table.insert(taken[i][1], math.min(taken[i][2], #taken[i][1] + 1), taken[i][3])
        end
        taken = {}
        return
    end
    for _, page in ipairs(pages) do
        for i = #page.lines, 1, -1 do
            local l = page.lines[i]
            if page.tab and (l.cat == "mission" or l.cat == "task") or l.set ~= nil and l.set.id == "titles" then
                l.n = nil -- nothing to say about it since last time
                table.insert(taken, { page.lines, i, l })
                table.remove(page.lines, i)
            end
        end
    end
end

return missions
