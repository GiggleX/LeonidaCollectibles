--!strict
-- The order of an open list and of the lines of a page.

local search = require("leonidacollectibles_search")

local sort = {}
local ready: any = nil -- the names of one subcategory, for sort.prepare: { cat, at: the next entry, key, rank, n }
function sort.forget() -- also when the language changes
    ready = nil
end

-- A name as it is compared: "É" next to "e", and 2 before 10.
local kept: { [string]: string }, n_kept = {}, 0 -- a list is put in order several times in a row: letter by letter only once
function sort.rest() -- the menu closed
    kept, n_kept = {}, 0
    sort.forget()
end
local function plain(name: string): string
    local s = kept[name]
    if s ~= nil then
        return s
    end
    s = search.plain(name)
    if string.find(s, "%d") ~= nil then
        s = string.gsub(s, "%d+", function(d)
            return string.rep("0", 6 - #d) .. d
        end)
    end
    if n_kept >= 700 then
        kept, n_kept = {}, 0
    end
    kept[name], n_kept = s, n_kept + 1
    return s
end

-- What a spot belongs to: its set or deck, or its list where the spots come from several.
local function group(s: any, cat: any): string?
    if cat.mixed then
        return s.cat.name
    end
    local note = s.note or ""
    return string.match(note, "^Set: ([^.]+)") or string.match(note, "^Deck: ([^.]+)")
end
sort.group = group

-- The orders that make sense for a list.
function sort.choices(cat: any): { string }
    local out = {}
    for _, s in ipairs(cat.spots) do
        if not s.nowhere then
            out[1] = "near"
            break
        end
    end
    table.insert(out, "name")
    if cat.spots[1] ~= nil and group(cat.spots[1], cat) ~= nil then
        table.insert(out, "group")
    end
    return out
end

-- What an order is called.
function sort.name(how: string, cat: any, L: (string) -> string): string
    if how == "near" then
        return L("Closest")
    elseif how == "name" then
        return L("Name")
    elseif cat.mixed then
        return L("Subcategory")
    end
    local head = string.match(cat.spots[1] ~= nil and cat.spots[1].note or "", "^%a+: ") or ""
    return (string.gsub(L(head), ":%s*$", "")) -- "Set: " and "Deck: " have their translations already
end

-- Puts a list in the order of these keys. What has the same key stays as it came. The keys are sorted without a function of ours, and then
-- each entry goes straight to its place: comparing hundreds of entries one by one is too much for one tick.
local function arrange(list: { any }, key: { [any]: string }, rank: { [string]: number }, n: number)
    local at: { number } = {}
    for r = 1, n do
        at[r] = 0
    end
    for _, s in ipairs(list) do
        at[rank[key[s]]] += 1
    end
    local from = 1
    for r = 1, n do
        local many = at[r]
        at[r] = from
        from += many
    end
    local out: { any } = {}
    for i = 1, #list do
        out[i] = false
    end
    for _, s in ipairs(list) do
        local r = rank[key[s]]
        out[at[r]] = s
        at[r] += 1
    end
    for i, s in ipairs(out) do
        list[i] = s
    end
end
local function ranks(key: { [any]: string }): ({ [string]: number }, number)
    local rank: { [string]: number }, all: { string } = {}, {}
    for _, k in pairs(key) do
        if rank[k] == nil then
            rank[k] = 0
            table.insert(all, k)
        end
    end
    table.sort(all)
    for r, k in ipairs(all) do
        rank[k] = r
    end
    return rank, #all
end

-- By name, for a whole subcategory: its names are made ready over several ticks.
local PIECE = 50 -- entries in a tick
function sort.prepare(cat: any): boolean -- a piece more. True: all are in
    if ready == nil or ready.cat ~= cat then
        ready = { cat = cat, at = 1, key = {} }
    end
    if ready.rank ~= nil then
        return true
    end
    local spots = cat.spots
    for i = ready.at, math.min(#spots, ready.at + PIECE - 1) do
        ready.key[spots[i]] = plain(spots[i].name)
    end
    ready.at += PIECE
    if ready.at > #spots then
        ready.rank, ready.n = ranks(ready.key)
    end
    return false -- putting the list in order is for the next tick
end
function sort.named(list: { any }, cat: any): boolean -- false: not ready, and the list stays as it is
    if ready == nil or ready.cat ~= cat or ready.rank == nil then
        return false
    end
    for _, s in ipairs(list) do
        if ready.key[s] == nil then -- there are others by now
            ready = nil
            return false
        end
    end
    arrange(list, ready.key, ready.rank, ready.n)
    return true
end

-- At once, for a short list, or by set. list: the closest first, as it stays when names or groups are the same.
function sort.list(list: { any }, cat: any, how: string, L: (string) -> string)
    if how == "near" then
        return
    end
    local key: { [any]: string } = {}
    local of: { [string]: string } = {}
    for _, s in ipairs(list) do
        if how == "name" then
            key[s] = plain(s.name)
        else
            local g = group(s, cat) or ""
            of[g] = of[g] or plain(L(g))
            key[s] = of[g]
        end
    end
    local rank, n = ranks(key)
    arrange(list, key, rank, n)
end

-- The lines of a page. What leads somewhere else (search, the closest ones) and the trophy that counts the others stay on top.
function sort.page(page: any, how: string, L: (string) -> string)
    local key: { [any]: string } = {}
    for i, l in ipairs(page.lines) do
        l.nth = l.nth or i -- where it is in the standard order
        l.first = l.action ~= nil or l.cat == "near" or l.count == "others"
        if how == "name" then
            key[l] = plain(L(l.name))
        end
    end
    table.sort(page.lines, function(a: any, b: any)
        if a.first ~= b.first then
            return a.first
        elseif (a.group or 0) ~= (b.group or 0) then
            return (a.group or 0) < (b.group or 0)
        elseif not a.first then
            if how == "name" and key[a] ~= key[b] then
                return key[a] < key[b]
            elseif how == "done" then
                if (a.done == true) ~= (b.done == true) then
                    return b.done == true -- nothing left to do: last
                elseif (a.part or 0) ~= (b.part or 0) then
                    return (a.part or 0) > (b.part or 0)
                end
            end
        end
        return a.nth < b.nth
    end)
end

return sort
