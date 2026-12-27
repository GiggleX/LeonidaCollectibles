--!nonstrict
-- How each list is counted: the game's number, the mod's ticks, and why they differ. Added for Leonida Collectibles.
-- A cause is only named when the numbers prove it; else it says that it isn't known. In plain Lua, for tests/test_counts.py.
local counts = {}
local host = nil

-- with: lists by id, found, ticked, linked, L, F, key(): the button that ticks, gangs(): cleared places that are not among the 39
function counts.use(with)
    host = with
end

local TOTAL = "The game only gives a total here, not which ones. When it goes up, the mod ticks the closest one, so those from before the mod can be missing."
local PLAIN = "The game only gives a total here, not which ones, so this list doesn't tick itself."
local EACH = "The game says for each one whether you have it."
local ALONE = "The game keeps no total here, but it says for each one whether you have it."
local HAND = "The mod can't read these from the game."
local ROBBED = "A robbery only counts for the game when everything was taken. It gives the total, but not the places, so the mod can't tick them."
local TICK = "Tick the ones you have by hand: %s on an entry."
local LOOK = "Look through Found and remove what you don't have."

-- total: the game has only a number. units: it counts something else than the list has.
local RULES = {
    flamingo = { total = TOTAL }, meteorite = { total = TOTAL }, gym = { total = TOTAL },
    race = { total = PLAIN }, golf = { total = PLAIN },
    stickup = { total = ROBBED }, smash = { total = ROBBED }, bank = { total = ROBBED }, payday = { total = ROBBED },
    range = { sum = 1 }, trial = { sum = 1 }, drone = { sum = 1 }, sit = { sum = 2 },
    pool = { units = { "opponents", "tables" }, why = "The game counts the opponents you beat. This list shows the tables.", hand = true },
    arcade = { units = { "games", "machines" }, why = "The game counts the games. This list shows the machines.", hand = true },
    deck = { units = { "decks", "animals" }, why = "The game counts full decks. The animals on them tick themselves." },
    card = { units = { "sets", "cards" }, why = "The game counts complete sets. The cards tick themselves, one by one." },
    task = { units = { "tasks", "tasks with a name" }, why = "The game counts every task. This list only has the ones with a name." },
}
local LINES = { -- lines that share a list with another one
    ["Styles"] = { units = { "styles", "magazines" }, why = "The game counts styles. This list shows the magazines that teach them, and those tick themselves." },
    ["Magazines & Books"] = { units = { "magazines and books", "magazines" }, why = "The game counts books too. The magazines in this list tick themselves." },
}

-- What the mod has, in the game's own unit. by_hand: how many of the ticks are the player's; blind: open ones the game can't be asked about.
local function mine(cat, rule)
    local n, hand, blind = 0, 0, 0
    local linked, found, ticked = host.linked, host.found, host.ticked
    for _, s in ipairs(cat.spots) do
        local id = s[1] or s.id
        local odd = linked.special[id] ~= nil -- one of several that count together
        if not odd or not linked.extra(id) then
            local got = found[id] == true
            if odd then
                got = linked.got(id, found)
            end
            if rule.sum == 1 then
                local all = s.marks ~= nil and #s.marks or 0
                n = n + (got and all or s.marks_n or 0)
            elseif rule.sum == 2 then
                n = n + (got and 2 or s.left ~= nil and 1 or 0)
            else
                n = n + ((not odd and got or odd and linked.counts(id, found)) and 1 or 0)
            end
            if got and ticked[id] then
                hand = hand + 1
            elseif not got and (s.names == nil or #s.names == 0) then
                blind = blind + 1
            end
        end
    end
    return n, hand, blind
end

-- Why the numbers differ, if they say so themselves. diff: how many more the game has.
local function cause(cat, rule, diff, hand, blind)
    if diff < 0 then
        if cat.id == "variant" then
            return host.L("The mod also ticks the variants you carry. The game's number leaves some of them out."), nil
        elseif hand > 0 then
            return host.F("%d of the ticks were made by hand. One of them may be wrong.", hand), host.L(LOOK)
        end
    elseif rule.total ~= nil then
        return host.L(rule.total), host.F(TICK, host.key())
    elseif cat.id == "gang" then
        local extra = host.gangs()
        if extra == diff then
            return host.F("The game also counts places that are not among the 39 for 100%%: %d of yours.", extra), nil
        end
    elseif cat.id == "animal" then
        local fish = host.lists.fish
        if fish ~= nil and not fish.waiting and fish.found == diff then
            return host.F("The game also counts the kinds of fish you caught: %d. They have a list of their own.", diff), nil
        end
    elseif cat.id == "standout" and blind >= diff then
        return host.F("The mod can't tell %d of the standouts apart for certain yet.", blind), host.F(TICK, host.key())
    end
    return host.L("The cause isn't known yet."), diff > 0 and host.F(TICK, host.key()) or nil
end

local function look(l, cat)
    if l.money then
        return { game = l.raw ~= nil and "$" .. math.floor(l.raw / 1000) .. "k" or host.L("Not read yet"), mod = host.L("No list"),
            line = host.L("Only a total"), why = host.L("The game only keeps the amount you have earned.") }
    elseif cat == nil and l.sum == nil then
        return nil
    end
    local rule = LINES[l.name] or cat ~= nil and RULES[cat.id] or {}
    local n, hand, blind, waiting, read = 0, 0, 0, false, true
    for _, id in ipairs(l.sum or { l.cat }) do
        local c = host.lists[id]
        local a, b, d = mine(c, rule)
        n, hand, blind = n + a, hand + b, blind + d
        waiting, read = waiting or c.waiting == true, read and host.read(id)
    end
    local game = l.raw
    if cat ~= nil and cat.live ~= nil then
        game = cat.seen -- the game's list of the things themselves
    end
    local counted = cat == nil or cat.live ~= nil or l.pct ~= nil and l.of ~= nil or l.stat ~= nil -- does the game have a number at all?
    local c = { game = tostring(game), mod = tostring(n) }
    if waiting or counted and game == nil then
        c.game, c.mod = counted and (game ~= nil and c.game or host.L("Not read yet")) or host.L("No count"), waiting and host.L("Not read yet") or c.mod
        c.line = host.L("Not read yet")
        return c
    elseif not counted then
        c.game = host.L("No count")
        if read then
            c.line, c.why = host.L("These tick themselves"), host.L(ALONE)
        else
            c.line, c.why, c.todo = host.L("You tick this list yourself"), host.L(HAND), host.F(TICK, host.key())
        end
        return c
    end
    game = math.floor(game + 0.5)
    c.game = tostring(game)
    if rule.units ~= nil then
        c.units = { host.L(rule.units[1]), host.L(rule.units[2]) }
        c.line, c.why = host.L("Two different counts"), host.L(rule.why)
        c.todo = rule.hand and host.F(TICK, host.key()) or nil
        return c
    end
    local diff = game - n
    if diff == 0 then
        c.same, c.line = true, host.L("Both counts match")
        c.why = host.L(rule.total ~= nil and "The totals match, but the game doesn't say which ones you have." or EACH)
        return c
    end
    c.odd = true
    if diff > 0 then
        c.line = diff == 1 and host.L("1 tick is missing") or host.F("%d ticks are missing", diff)
    else
        c.line = diff == -1 and host.L("1 tick too many") or host.F("%d ticks too many", -diff)
    end
    c.why, c.todo = cause(cat or {}, rule, diff, hand, blind)
    return c
end

-- For a line of the page: game, mod, units?, line, why, todo?, odd: they differ, same: they match. nil: nothing to say.
-- Looked up again when a number has changed, or after a second.
local kept, now, busy = {}, 0, 0 -- busy: entries gone through in this tick, or a thousand for lists of lists
function counts.tick(dt)
    now, busy = now + dt, 0
end
function counts.of(l)
    if l.first or l.set ~= nil or l.fixed or l.action ~= nil or l.trophy ~= nil or l.cat == "near" or l.name == "Fishing Spots" then -- the last: the same list as Fish Species
        return nil
    end
    local k = kept[l]
    local cat = l.cat ~= nil and host.lists[l.cat] or nil
    if busy < 600 and (k == nil or now - k.at > 1 or k.raw ~= l.raw or k.found ~= (cat and cat.found)) then
        busy = busy + (cat ~= nil and #cat.spots or 1000)
        k = { at = now, raw = l.raw, found = cat and cat.found, is = look(l, cat) }
        kept[l] = k
    end
    return k ~= nil and k.is or nil
end

return counts
