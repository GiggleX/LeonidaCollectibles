--!strict
-- Search for CompletionistVI: finds any spot by its name. What is typed goes through the UI kit's keyboard (a controller
-- picks letters, a real keyboard just types); leonidacollectibles_wide draws it.

local UI: any = require("leonidacollectibles_ui")
local TEXTS: any = require("leonidacollectibles_texts")
local HEX: any = require("leonidacollectibles_hex")
local Input = UI.input

local search = {}

local LEAST = 2 -- letters, before it looks; one is enough where it is half a word
local KEEP = 60 -- matches kept of those to find, and of the found ones
local A_TICK = 100 -- spots looked at in one tick, one like the entry before it is a quarter: VISE stops a script that does too much at once
local spent = 0 -- of these
-- The entry before: many in a row have the same name, such as the ATMs, and what was found out about it goes for them too.
local was: { cat: any, name: string?, english: string?, group: string?, rank: number?, text: string, note: string?, note_rank: number? } = { text = "" }

-- The menu's side (set by search.use): L, F, log, lists (all of them), found, distance, where, fold, capitals and
-- show (opens the list of matches).
local host: any = nil

search.cat = { id = "search", name = "Search", one = "Entry", spots = {}, found = 0, total = 0, mixed = true, more = true, rank = {} } :: any
search.query = ""
search.wanted = false -- the matches are to be shown as soon as the search is through

-- Letters as they are typed: small, without their marks.
local LETTERS: any = require("leonidacollectibles_letters")
function search.plain(s: string): string
    return (string.gsub(LETTERS.plain(LETTERS.plainly(s)), "%-", " ")) -- "T-Shirt" is found with a space as well
end

local list_i, at = 0, 1 -- the next spot to look at: its list (0: not looking) and where it is in there
local words: { string } = {}
local whole = ""
local kinds: { [any]: string } = {} -- a list's own name, as it is searched
local met: { [string]: boolean } = {} -- matches: some spots are in two lists
local wear = 0 -- the next group of clothes to look at, 0: none
local by_note = 0 -- how many only match with the note about them
local best: { { any } }, ranks: { { number } } = { {}, {} }, { {}, {} } -- to find, found: KEEP of each, so that neither pushes the other out
local seen_all = 0

local function has_all(text: string): boolean
    for _, w in ipairs(words) do
        if not TEXTS.fits(text, w) then
            return false
        end
    end
    return true
end

-- 1: its name starts with what was typed. 2: all the words are in its name. 3: ... or in the name of its list.
-- 4: ... or in the note about it, unless the hint area hides that.
local function name_rank(s: any, own: string, english: string?, group: string?): any
    local name = search.plain(own)
    if english ~= nil then
        english = search.plain(english)
    end
    if string.sub(name, 1, #whole) == whole or english ~= nil and string.sub(english, 1, #whole) == whole then
        return 1, name
    elseif has_all(name) or english ~= nil and has_all(english) then
        return 2, name
    elseif english ~= nil then
        name ..= " " .. english
    end
    local kind = kinds[s.cat]
    if kind == nil then
        kind = search.plain(host.L(s.cat.name) .. " " .. host.L(s.cat.one))
        kinds[s.cat] = kind
    end
    name ..= " " .. kind
    if group ~= nil then
        kinds[group] = kinds[group] or search.plain(host.L(group))
        name ..= " " .. kinds[group]
    end
    return if has_all(name) then 3 else nil, name :: any
end
local function rank_of(s: any): number?
    local name, note = s.name, s.note
    local english, group = host.english[s], host.folds.kind(s) -- english: it has another name in this language, and both are looked for
    if name ~= was.name or s.cat ~= was.cat or english ~= was.english or group ~= was.group then
        was.name, was.cat, was.english, was.group, was.note = name, s.cat, english, group, nil
        was.rank, was.text = name_rank(s, name, english, group)
        spent += 0.75
    end
    if was.rank ~= nil or type(note) ~= "string" then
        return was.rank
    elseif note ~= was.note then
        was.note, was.note_rank = note, if has_all(was.text .. " " .. search.plain(host.peek(note))) then 4 else nil
        spent += 0.25
    end
    return was.note_rank
end

search.rev = 0 -- another one, another list of matches
-- What the wide menu shows: the entries, the best matches first. Of those that match equally well, the ones to find come before the found ones.
function search.rows(list: { any })
    table.clear(list)
    for _, s in ipairs(search.cat.spots) do
        table.insert(list, s)
    end
end

function search.start(text: string)
    local cleaned = string.gsub(string.gsub(search.plain(text), "^%s+", ""), "%s+$", "")
    search.query, whole = text, cleaned
    table.clear(words)
    for w in string.gmatch(cleaned, "%S+") do
        table.insert(words, w)
    end
    best, ranks, seen_all, by_note, wear = { {}, {} }, { {}, {} }, 0, 0, 0
    table.clear(met)
    search.done, search.some, search.rev = false, false, search.rev + 1
    if LETTERS.count(cleaned) < LEAST and (string.byte(cleaned) or 0) < 224 then
        list_i, search.done, search.matches = 0, true, 0
        search.cat.spots, search.cat.rank = {}, {}
        search.cat.found, search.cat.total = 0, 0
        return
    end
    list_i, at = 1, 1
end
search.done, search.some = true, false

-- The ones of the matches that are found by now.
function search.count()
    local n = 0
    for _, s in ipairs(search.cat.spots) do
        n += if host.found[s[1] or s.id] then 1 else 0
    end
    search.cat.found = n
end

-- A match: with those to find or with the found ones, the best first.
local function add(s: any, rank: number, got: boolean)
    if met[s.id] then
        return
    end
    met[s.id] = true
    seen_all += 1
    by_note += if rank == 4 then 1 else 0
    local which = if got then 2 else 1
    local a, r = best[which], ranks[which]
    local d = rank * 1e7 + math.min(if s.garment then s.dist else host.distance(s), 9e6)
    local n = #a
    if n < KEEP or d < r[n] then
        local k = n + 1
        while k > 1 and r[k - 1] > d do
            k -= 1
        end
        table.insert(a, k, s)
        table.insert(r, k, d)
        a[KEEP + 1], r[KEEP + 1] = nil, nil
    end
end
local function add_piece(s: any, got: boolean)
    add(s, if string.sub(search.plain(s.name), 1, #whole) == whole then 1 else 2, got)
end

-- The next few spots. The matches are put together when the last one was looked at.
function search.step()
    if wear > 0 then -- a group of clothes a tick
        host.clothes.find(whole, wear, add_piece)
        wear += 1
        if wear <= host.clothes.groups then
            return
        end
        wear = 0
        search.finish()
        return
    elseif list_i == 0 then
        return
    end
    local found = host.found
    spent, was.name = 0, nil -- the language can be another one by now
    while spent < A_TICK do
        spent += 0.25
        while host.lists[list_i] ~= nil and at > #host.lists[list_i].spots do
            list_i, at = list_i + 1, 1
        end
        if host.lists[list_i] == nil then
            list_i, wear = 0, 1
            search.finish(true)
            return
        end
        local s = host.lists[list_i].spots[at]
        at += 1
        local rank = if host.hidden(s.cat, s) then nil else rank_of(s)
        if rank ~= nil then
            add(s, rank, found[s[1] or s.id] == true)
        end
    end
end
-- What only matches with the note about it counts when nothing matches by its name.
function search.finish(part: boolean?) -- part: the clothes are still to come, but what is there shows already
    if part and seen_all == 0 then
        return
    end
    local cat = search.cat
    if by_note < seen_all then
        for which = 1, 2 do
            for k = #best[which], 1, -1 do
                if ranks[which][k] >= 4e7 then
                    table.remove(best[which], k)
                    table.remove(ranks[which], k)
                end
            end
        end
        seen_all, by_note = seen_all - by_note, 0
    end
    local all, rank = {}, {}
    for r = 1, 4 do
        for which = 1, 2 do
            for k, s in ipairs(best[which]) do
                if ranks[which][k] // 1e7 == r then
                    table.insert(all, s)
                    rank[s.id] = r
                end
            end
        end
    end
    cat.spots, cat.rank, cat.found, cat.total = all, rank, #best[2], #all
    cat.placed = nil -- do any of these have a place? Asked anew
    search.matches = seen_all
    search.done, search.some, search.rev = not part, part == true, search.rev + 1
    if part then
        return
    end
    host.log(string.format("search \"%s\": %d match", whole, seen_all))
end
search.matches = 0

local field: any = nil -- the wide menu's
-- Is the player typing on a real keyboard right now?
function search.by_keyboard(): boolean
    if HEX.typing() then -- or a colour code
        return true
    end
    local kb = if search.here then field else nil
    return kb ~= nil and kb.quiet > 0
end

local function letters(on_done: (string) -> ()): any
    local kb = UI.keyboard({ title = "Search", value = search.query, max = 24, on_done = on_done })
    for _, row in ipairs(kb.rows) do
        for i = #row, 1, -1 do
            local k = row[i]
            if k.id == "shift" then
                table.remove(row, i) -- big and small letters are the same here
            elseif #k.id > 1 then
                k.text = host.L(if k.id == "done" then "Show" else k.text)
                k.u = if k.id == "space" then 6 else 2
            end
        end
    end
    local u0 = 0
    for _, k in ipairs(kb.rows[#kb.rows]) do
        k.u0 = u0
        u0 += k.u
    end
    return kb
end
local function shifts(kb: any) -- Shift and such are controller buttons for the game too
    for _, k in ipairs(if kb.quiet > 0 then {} else { "SHIFT", "CTRL", "ALT", "TAB", "CAPS" }) do
        local ok, down = pcall((vise.input :: any).is_down, k)
        if ok and down == true then
            kb.quiet = 0.3
        end
    end
end

-- In the wide menu the search is a page like the others: what is typed goes into its field as soon as the search is picked,
-- and the matches follow each letter. here: the keys are on it. letters: a controller picks letters.
search.here, search.letters = false, false
local say: string? = nil
function search.enter(pad: boolean?, back: boolean?) -- back: from the matches, so they are still right
    table.clear(kinds) -- the language may be another one
    field = letters(function()
        say = "go"
    end)
    field.on_cancel = function()
        say = "out"
    end
    field.marked = search.query ~= "" -- like marked text: the first letter begins anew
    field.max = if field.marked then 25 else 24
    search.here, search.letters = true, pad == true
    if search.query ~= "" and not (back and search.done) then
        search.start(search.query) -- what is found may have changed
    end
end
function search.rest() -- the menu closed
    if search.done then
        table.clear(met)
        table.clear(kinds)
    end
end
function search.leave()
    search.here, search.letters = false, false
end
function search.field(): any
    return field
end

-- On every tick while the keys are on the search: "go" to the matches, "out" of the letters, or nil. Keys that typed something are no
-- keys of the menu then: only the arrows are left in Input.state.pressed.
function search.type(dt: number): string?
    local p, kb = Input.state.pressed, field
    say = nil
    shifts(kb)
    local was, keep = kb.value, table.clone(p)
    if not search.letters then
        table.clear(p) -- the kit's keyboard would pick letters with them
    end
    kb:update(dt)
    if kb.marked and kb.value ~= was then
        kb.marked, kb.max = false, 24
        if #kb.value > #was then
            kb.value = string.sub(kb.value, #was + 1)
        end
    end
    if not search.letters then
        for action, on in pairs(keep) do
            p[action] = on
        end
    end
    if kb.quiet > 0 then
        for action in pairs(table.clone(p)) do
            local key = ({ up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT" } :: any)[action]
            local ok, down = pcall((vise.input :: any).is_down, key or "UP")
            local ok2, hit = pcall((vise.input :: any).just_pressed, key or "UP") -- a short press can be over already
            if key == nil or not (ok and down == true or ok2 and hit == true) then
                p[action] = nil
            end
        end
    end
    if kb.value ~= search.query then
        search.start(kb.value)
    end
    search.step()
    return say
end

function search.use(menu: any)
    host = menu
end

return search
