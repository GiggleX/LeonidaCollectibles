--!nonstrict
-- Standout vehicles the game counts by a code nobody has put a name to. The game's lists say which set a code belongs to, so when
-- one of a set is counted while you play, it is the closest vehicle of that set. Once a whole set is counted, all of it is found.
local sets = { seen = {}, list = {} }

-- list: codes, spots (ids in the set), maybe (ids that may be in it). known: codes that have a spot of their own already.
function sets.use(list, known)
    sets.list = {}
    for _, g in ipairs(list) do
        local codes = {}
        for _, c in ipairs(g.codes) do
            if not known[c] then
                table.insert(codes, c)
            end
        end
        table.insert(sets.list, { codes = codes, spots = g.spots, maybe = g.maybe, whole = #g.maybe == 0 and #g.codes == #g.spots })
    end
end

function sets.reset()
    sets.seen = {}
end

-- has(code): the game counts it. found: ids found so far. closest(ids): the closest of these if you are there, or nil.
-- tick(id): found here. sure(id): found, wherever you are.
function sets.sync(has, found, closest, tick, sure)
    for _, g in ipairs(sets.list) do
        local done, new = 0, 0
        for _, c in ipairs(g.codes) do
            local on = has(c) == true
            if on then
                done += 1
                if sets.seen[c] == false then
                    new += 1
                end
            end
            sets.seen[c] = on
        end
        if g.whole and #g.codes > 0 and done == #g.codes then
            for _, id in ipairs(g.spots) do
                if not found[id] then
                    sure(id)
                end
            end
        elseif new == 1 then -- two at once: no telling which is which
            local open = {}
            for _, ids in ipairs({ g.spots, g.maybe }) do
                for _, id in ipairs(ids) do
                    if not found[id] then
                        table.insert(open, id)
                    end
                end
            end
            local id = closest(open)
            if id ~= nil then
                tick(id)
            end
        end
    end
end

return sets
