--!nonstrict
-- Ticks made by hand, compared with the game while Manual Ticks is off. Added for Leonida Collectibles.
-- Only for entries the game surely answers for. A tick goes when the game says no twice, in two rounds. In plain Lua, for tests/test_check.py.
local check = {}
local host = nil
-- Lists that also go by what the character who is played now carries: a no is not certain there.
local LEAVE = { variant = true, gym = true }
local FIRST, AGAIN = 10, 300 -- seconds between the first two rounds, and between the others

local PART = 100 -- entries asked for in one tick: a list with hundreds of ticks by hand would be too much at once
local WHOLE = { missables = true, book = true } -- read in one go anyway
local at, wait, suspects, new, gone = nil, FIRST, {}, {}, 0
local rest = nil -- the entries of this list that are still to be asked for
local LOOK = 300 -- entries of a list gone through in one tick
local scan = nil -- a list that is longer: how far it is

-- with: lists(): the lists, ready(): is everything read and may ticks be compared, ticked, certain(s), group(s): the ids that count as one,
-- still(list, spots): asks the game again, returns true by id for those it has, remove(ids, list)
function check.use(with)
    host = with
end

function check.reset() -- another save
    at, wait, suspects, new, gone, rest, scan = nil, FIRST, {}, {}, 0, nil, nil
end

-- Those with a tick by hand the game can be asked about: one of each group. Nil: not through the list yet.
local function mine(list)
    if LEAVE[list.id] then
        return {}
    end
    scan = scan or { from = 1, out = {}, had = {} }
    local out, had, upto = scan.out, scan.had, WHOLE[list.id] and #list.spots or math.min(#list.spots, scan.from + LOOK - 1)
    for i = scan.from, upto do
        local s = list.spots[i]
        if host.ticked[s[1] or s.id] and not had[s.id] and host.certain(s) then
            for _, id in ipairs(host.group(s)) do
                had[id] = true
            end
            table.insert(out, s)
        end
    end
    scan.from = upto + 1
    if upto < #list.spots then
        return nil
    end
    scan = nil
    return out
end

-- One list a tick. Returns how many ticks went when a round is over in which some did.
function check.tick(dt)
    wait = wait - dt
    if wait > 0 then
        return nil
    elseif not host.ready() then
        at, wait, suspects, new, rest, scan = nil, FIRST, {}, {}, nil, nil -- from the start: what was asked before may be from another save
        return nil
    end
    if rest == nil and scan == nil then
        at = (at or 0) + 1
    end
    local list = host.lists()[at]
    if list == nil then
        local n, open = gone, false
        for _ in pairs(new) do
            open = true
        end
        at, suspects, new, gone = nil, new, {}, 0
        wait = open and FIRST or AGAIN
        return n > 0 and n or nil
    end
    if rest == nil then
        rest = mine(list)
        if rest == nil or #rest > PART and not WHOLE[list.id] then
            return nil -- going through them was enough for this tick
        end
    end
    local spots = {}
    for i = #rest, math.max(1, WHOLE[list.id] and 1 or #rest - PART + 1), -1 do
        if host.ticked[rest[i][1] or rest[i].id] then -- not taken away by the player meanwhile
            table.insert(spots, rest[i])
        end
        rest[i] = nil
    end
    if #rest == 0 then
        rest = nil
    end
    if #spots == 0 then
        return nil
    end
    local has, out = host.still(list, spots), {}
    for _, s in ipairs(spots) do
        if not has[s.id] then
            if suspects[s.id] then
                for _, id in ipairs(host.group(s)) do
                    table.insert(out, id)
                end
                gone = gone + 1
            else
                new[s.id] = true
            end
        end
    end
    if #out > 0 then
        host.remove(out, list)
    end
    return nil
end

return check
