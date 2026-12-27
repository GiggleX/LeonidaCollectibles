--!nonstrict
-- The two counts of every list: green, what 100% needs, and gold, everything there is (Completionist). Added for Leonida Collectibles.
-- A page's percentage is the average of its lists, and so is the one for everything. In plain Lua, for tests/test_whole.py.
local whole = {}
local host = nil

-- with: lists by id, clothes, missed, trophies, found, read(id): does the mod read this list from the game?
function whole.use(with)
    host = with
end

local function count(n, of, known)
    n = known and math.min(n, of) or 0
    return { n = n, of = of, part = of > 0 and n / of or 0, known = known }
end

-- For one line of a page, after the menu has read it. l.raw: the game's count, l.share: its percentage of what 100% needs.
function whole.line(l)
    l.green, l.gold = nil, nil
    if l.first or l.action ~= nil or l.set ~= nil or l.fixed then
        return
    end
    local cat = l.cat ~= nil and host.lists[l.cat] or nil
    if l.pct ~= nil then
        local of = l.of or cat ~= nil and cat.total or 100
        local n = l.of == nil and cat ~= nil and cat.found or l.raw or 0
        l.green = count(n, of, l.raw ~= nil or l.share ~= nil or l.of == nil and cat ~= nil and not cat.waiting)
        if l.share ~= nil then
            l.green.part = math.max(0, math.min(1, l.share / 100))
        end
        if l.green.part >= 0.9999 then
            l.green.n = of
        elseif l.green.n >= of then -- the game does not call it done yet
            l.green.part = math.min(l.green.part, 0.999)
        end
    end
    if l.sum ~= nil then -- several lists together, counted by the game
        local of = 0
        for _, id in ipairs(l.sum) do
            of = of + host.lists[id].total
        end
        l.gold = count(l.raw or 0, of, l.raw ~= nil)
    elseif cat == nil or l.same then
        l.gold = l.green
    else
        local readable = l.green == nil and l.stat == nil or host.read(l.cat) -- else only the game's own count is right
        if not readable or l.green ~= nil and l.units == nil and cat.total < l.green.of then
            l.gold = l.green or count(l.raw or 0, l.of, l.raw ~= nil)
        else
            local n = cat.found
            if l.units == nil and l.raw ~= nil then
                n = math.max(n, l.raw)
            end
            l.gold = count(n, cat.total, not cat.waiting)
        end
    end
end

local function average(sum, n)
    return n > 0 and sum / n or nil
end

-- How much of a page is done, 0 to 1: for 100% and for everything. nil: it has nothing for it.
function whole.page(page)
    if page.name == "Missables" then
        local n, all = 0, 0
        for _, s in ipairs(host.missed.spots) do
            if not host.missed.gone(s) then
                all = all + 1
                n = n + (host.found[s.id] and 1 or 0)
            end
        end
        return nil, average(n, all)
    elseif page.name == "Trophies" then
        return nil, average(host.trophies.done or 0, #host.trophies.page.lines)
    elseif page.name == "Clothing" then
        local sum = 0
        for _, who in ipairs({ "L", "J" }) do
            local n, of, known = host.clothes.sum(who)
            sum = sum + (known and of > 0 and math.min(n / of, 1) or 0)
        end
        return nil, sum / 2
    end
    local a, an, b, bn = 0, 0, 0, 0
    for _, l in ipairs(page.lines) do
        if not l.kind then -- the kinds of stunts: the line for all of them has them already
            if l.green ~= nil then
                a, an = a + l.green.part, an + 1
            end
            if l.gold ~= nil then
                b, bn = b + l.gold.part, bn + 1
            end
        end
    end
    return average(a, an), average(b, bn)
end

-- Everything: every list once, and the clothes of both, the missables and the trophies as one list each.
function whole.part(pages)
    local sum, n = 0, 0
    for _, page in ipairs(pages) do
        if page.name == "Missables" or page.name == "Trophies" or page.name == "Clothing" then
            local _, part = whole.page(page)
            local times = page.name == "Clothing" and 2 or 1
            sum, n = sum + (part or 0) * times, n + times
        elseif page.tab then
            for _, l in ipairs(page.lines) do
                if l.gold ~= nil and not l.kind then
                    sum, n = sum + l.gold.part, n + 1
                end
            end
        end
    end
    return average(sum, n) or 0
end

return whole
