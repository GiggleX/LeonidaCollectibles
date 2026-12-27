--!nonstrict
-- Lists that fold: their entries lie under headings (the set of a trading card) that open and close.
-- Which list folds by what is all in BY; a list that is not in it stays as it is.

local folds = {}

local BY = {
    card = function(s)
        return string.match(s.note or "", "^Set: ([^.]+)")
    end,
}
local groups = {} -- by list: { order, by name }
folds.last = nil -- the entry the player is on: it stays picked when the list is made again
folds.off = {} -- lists the player wants without sets

function folds.on(cat)
    return cat ~= nil and BY[cat.id] ~= nil and not folds.off[cat.id]
end

local function of(cat)
    local g = groups[cat.id]
    if g == nil then
        g = { order = {}, by = {} }
        for _, s in ipairs(cat.spots) do
            local name = BY[cat.id](s) or "?"
            local head = g.by[name]
            if head == nil then
                head = { id = "x-fold-" .. name, head = true, fold = true, open = false, name = name, cat = cat, nowhere = true, spots = {} }
                g.by[name] = head
                table.insert(g.order, head)
            end
            table.insert(head.spots, s)
        end
        groups[cat.id] = g
    end
    return g
end

-- Puts the headings into a list that is filtered and sorted already. The counts are of the whole set, whatever the filter;
-- a set without an entry to show is left out, and only an open one shows its entries. The fewest missing come first, full sets last.
-- Gives back where the entry that was picked is now; if it is gone, the one that took its place in the set.
function folds.rows(cat, list, found)
    local g, mine = of(cat), {}
    for _, s in ipairs(list) do
        local head = g.by[BY[cat.id](s) or "?"]
        mine[head] = mine[head] or {}
        table.insert(mine[head], s)
    end
    table.clear(list)
    for _, head in ipairs(g.order) do
        head.n, head.all, head.next = 0, #head.spots, nil
        for _, s in ipairs(head.spots) do
            head.n = head.n + (found[s.id] == true and 1 or 0)
        end
        head.part, head.value = head.n / head.all, head.n .. "/" .. head.all
    end
    table.sort(g.order, function(a, b)
        local p, q = a.all - a.n, b.all - b.n
        if (p == 0) ~= (q == 0) then
            return q == 0
        elseif p ~= q then
            return p < q
        end
        return a.name < b.name
    end)
    local last, pick = folds.last, nil
    for _, head in ipairs(g.order) do
        if mine[head] ~= nil then
            table.insert(list, head)
            local top = #list
            pick = last == head and top or pick
            if head.open then
                for _, s in ipairs(mine[head]) do
                    table.insert(list, s)
                    pick = s == last and #list or pick
                end
            end
            if pick == nil and last ~= nil and not last.fold and last.cat == cat and g.by[BY[cat.id](last) or "?"] == head then
                pick = math.min(top + math.max(1, folds.rank or 1), #list)
            end
        end
    end
    return pick
end

-- Remembers the entry the player is on. i: where it is in the list.
function folds.keep(list, i)
    local s = list[i]
    folds.last, folds.rank = s, 1
    while s ~= nil and not s.fold and list[i - 1] ~= nil and not list[i - 1].fold do
        i, folds.rank = i - 1, folds.rank + 1
    end
end

-- Can this list have sets, wanted or not?
function folds.can(cat)
    return cat ~= nil and BY[cat.id] ~= nil
end

-- The set an entry belongs to, also while the list shows none.
function folds.set(s)
    return folds.can(s.cat) and BY[s.cat.id](s) or nil
end

-- How far the set of an entry is, for its card on the map: name, found, all. nil: its list has no sets.
function folds.count(s, found)
    local name = folds.set(s)
    if name == nil then
        return nil
    end
    local spots, n = of(s.cat).by[name].spots, 0
    for _, o in ipairs(spots) do
        n = n + (found[o.id] == true and 1 or 0)
    end
    return name, n, #spots
end

-- The heading an entry is under.
function folds.head(s)
    return folds.on(s.cat) and of(s.cat).by[BY[s.cat.id](s) or "?"] or nil
end

return folds
