--!nonstrict
-- How each list is counted: the game's number, the mod's ticks, and why they differ. Added for Leonida Collectibles.
-- A cause is only named when the numbers prove it; else it says that it isn't known. In plain Lua, for tests/test_counts.py.
local counts = {}
local host = nil
local of = nil -- the list it is about now
local function say(text) -- "collected", or "done" for things to do
    return host.words ~= nil and host.words(of, text) or text
end

-- with: lists by id, found, ticked, linked, L, F, key(): the button that ticks, gangs(): cleared places that are not among the 39
function counts.use(with)
    host = with
end

local TOTAL = "The game only gives a total here, not which ones. When it goes up, the mod marks the closest one, so those from before the mod can be missing."
local ODD = "The mod only marks these while the single ones add up to the game's total. For some of them they don't."
local EACH = "The game says for each one whether you have it."
local ALONE = "The game keeps no total here. This is how many it says you have, one by one."
local ROBBED = "A robbery only counts for the game when everything was taken. It gives the total, but not the locations, so the mod can't mark them."
local BLIND = "The mod can't read %d of these one by one yet."
local FROM_NOW = "The mod sees when you open one, and marks those from before that the game still has in its list. Some may be missing there."
local CARS = "The game counts the locations of a car, but doesn't say which ones. All of them are marked automatically once the car is complete."
local TICK = "Mark the ones you have as collected: %s on an entry."
local REPORT = "Please send a report: *Settings, Report a Problem*."
local LOOK = "Look through Collected and remove what you don't have."

-- total: the game has only a number. blind: some of them have no code the mod knows. units: it counts something else than the list has.
local RULES = {
    meteorite = { total = TOTAL }, gym = { total = TOTAL },
    stickup = { total = ROBBED }, smash = { total = ROBBED }, bank = { total = ROBBED }, payday = { total = ROBBED },
    scoop = { line = "New ones are marked automatically", why = FROM_NOW },
    wyman = { line = "Some are marked automatically", why = CARS },
    variant = { line = "Automatically marked as collected", why = "The same as Variants under Collections in the game. The number under Progress, Weapons is a different count.", auto = true },
    drivethru = { line = "Automatically marked as done", why = "The game has these under Fast Food Joints, and they count toward Stick Ups too.", auto = true },
    range = { sum = 1 }, trial = { sum = 1 }, drone = { sum = 1 }, sit = { sum = 2 },
    deck = { units = { "decks", "animals" }, why = "The game counts full decks. The animals on them are marked automatically." },
    card = { units = { "sets", "cards" }, why = "The game counts complete sets. The cards are marked as collected automatically, one by one." },
    task = { units = { "tasks", "tasks with a name" }, why = "The game also counts tasks without a name, such as deliveries, drug labs and meditation. This subcategory only lists the tasks with a name." },
}
-- Lists whose codes are used (cat.sure, from leonidacollectibles_world's trust; cat.proof for the meteorites).
local SURE = {
    meteorite = { blind = true }, gym = { blind = true }, stickup = { blind = true }, garage = { blind = true },
    egg = { blind = true, part = true }, event = { blind = true, part = true }, -- part: some are marked by hand, so a difference says nothing
}
local LINES = { -- lines that share a list with another one
    ["Styles"] = { units = { "styles and watches", "magazines" }, why = "The game adds the watches you collected to the style magazines. The magazines in this subcategory are marked as collected automatically." },
}

-- What the mod has, in the game's own unit. by_hand: how many of the ticks are the player's; blind: open ones the game can't be asked about.
local function mine(cat, rule)
    local n, hand, blind = 0, 0, 0
    local linked, found, ticked = host.linked, host.found, host.ticked
    local state, same, needs = nil, nil, cat.needs_too -- needs: those that count for nothing (leonidacollectibles_veil)
    if host.raw ~= nil then -- in the mod: read where the ticks are kept, without a call for each entry
        state, same = host.raw(cat)
    end
    for _, s in ipairs(cat.spots) do
        local id = s.id
        local is = state ~= nil and buffer.readu8(state, buffer.readu16(same, s[1] / 16 * 2)) or nil -- 1: found, 2 more: by hand
        local odd = linked.special[id] ~= nil -- one of several that count together
        if (needs == nil or needs[id] == nil) and (not odd or not linked.extra(id)) then
            local got = is == nil and found[id] == true or is ~= nil and is % 2 == 1
            if odd then
                got = linked.got(id, found)
            end
            if rule.sum == 1 then
                local all = s.marks ~= nil and #s.marks or 0
                n = n + (got and all or s.marks_n or 0)
            elseif rule.sum == 2 then
                n = n + (got and (s.both and 2 or 1) or s.left ~= nil and 1 or 0) -- both: once for Jason and once for Lucia
            else
                n = n + (not (not odd and got or odd and linked.counts(id, found)) and 0 or cat.twice ~= nil and cat.twice[s.key] and 2 or 1) -- twice: the game counts it as two
            end
            if got and (is == nil and ticked[id] or is ~= nil and is >= 2) then
                hand = hand + 1
            elseif not got and (rule.blind and not host.recorded(s) or not rule.blind and s.names == nil) then
                blind = blind + 1
            end
        end
    end
    return n, hand, blind
end

-- What the player can do: tick them, or, where the game surely ticks them itself, tell us.
local function todo(cat)
    if cat ~= nil and host.sure_list ~= nil and host.sure_list(cat.id) then
        return host.L(REPORT)
    end
    return host.F(say(TICK), host.key())
end

-- Why the numbers differ, if they say so themselves. diff: how many more the game has.
local function cause(cat, rule, diff, hand, blind)
    if diff < 0 then
        if hand > 0 then
            return host.F("You marked %d of them yourself. One of those may be wrong.", hand), host.L(say(LOOK))
        end
    elseif host.odd ~= nil and host.odd(cat.id) then
        return host.L(ODD), todo(cat)
    elseif cat.pair ~= nil and host.pair ~= nil and host.pair() then
        return host.L("The game has one of two meteorites with the same record, but doesn't say which."), host.F(say(TICK), host.key())
    elseif rule.total ~= nil then
        return host.L(rule.total), todo(cat)
    elseif cat.id == "gang" then
        local extra = host.gangs()
        if extra == diff then
            return host.F("The game also counts locations that are not among the 39 for 100%%: %d of yours.", extra), nil
        end
    elseif rule.blind and blind > 0 and blind + (cat.apart or 0) >= diff then
        return host.F(BLIND, blind), todo(cat)
    elseif cat.id == "standout" and blind >= diff then
        return host.F("The mod can't tell %d of the standouts apart for certain yet.", blind), todo(cat)
    end
    return host.L("The cause isn't known yet."), diff > 0 and todo(cat) or nil
end

local function look(l, cat)
    of = cat ~= nil and cat.id or l.cat
    if l.money then
        return { game = l.raw ~= nil and "$" .. math.floor(l.raw / 1000) .. "k" or host.L("Not read yet"), mod = host.L("No entries"),
            line = host.L("Only a total"), why = host.L("The game only keeps the amount you have earned.") }
    elseif cat == nil and l.sum == nil then
        return nil
    end
    local rule = LINES[l.name] or cat ~= nil and (cat.sure or cat.proof or cat.met) and (SURE[cat.id] or RULES[cat.id] ~= nil and RULES[cat.id].auto and RULES[cat.id] or {}) or cat ~= nil and RULES[cat.id] or {}
    local n, hand, blind, waiting, read = 0, 0, 0, false, true
    for _, id in ipairs(l.sum or { l.cat }) do
        local c = host.lists[id]
        local a, b, d = mine(c, rule)
        n, hand, blind = n + a, hand + b, blind + d
        waiting, read = waiting or c.waiting == true, read and host.read(id)
    end
    local game, fish = l.raw, cat ~= nil and cat.id == "animal" and host.lists.fish or nil
    if fish ~= nil then -- the game's number has the kinds of fish in it, and they have a list of their own
        waiting, n = waiting or fish.waiting == true, n + fish.found
    end
    if cat ~= nil and (cat.live ~= nil or cat.id == "bottle") then
        game = cat.seen -- the game's list of the things themselves
    end
    local drive = cat ~= nil and cat.id == "stickup" and host.lists.drivethru or nil
    if drive ~= nil and drive.found > 0 and game ~= nil and game - n >= drive.found then -- they are in the game's number
        waiting, n = waiting or drive.waiting == true, n + drive.found
    else
        drive = nil
    end
    local counted = cat == nil or cat.live ~= nil or cat.id == "bottle" or l.pct ~= nil and l.of ~= nil or l.stat ~= nil -- does the game have a number at all?
    local c = { game = tostring(game), mod = tostring(n), said = say("Collected in the mod") }
    if waiting or counted and game == nil then
        c.game, c.mod = counted and (game ~= nil and c.game or host.L("Not read yet")) or host.L("No count"), waiting and host.L("Not read yet") or c.mod
        c.line = host.L("Not read yet")
        return c
    elseif not counted then
        c.game = host.L("No count")
        -- What it says about the single ones, added up. cat.parts: the places of the cars.
        local says = cat.parts or cat.id ~= "scoop" and not rule.part and (read or rule.blind and cat.sure) and n - hand or nil
        if says ~= nil then
            c.game = tostring(says)
            if cat.parts ~= nil and says ~= n then
                c.line, c.why = host.L(rule.line), host.L(rule.why)
            elseif says < n then
                c.line, c.why = host.L("You marked some yourself"), host.F("You marked %d of them yourself. One of those may be wrong.", n - says)
            else
                c.same, c.line, c.why = true, host.L("Both counts match"), host.L(cat.id == "variant" and rule.why or ALONE)
            end
        elseif rule.line ~= nil then
            c.line, c.why, c.todo = host.L(rule.line), host.L(rule.why), not rule.auto and todo(cat) or nil
        elseif rule.blind and blind > 0 then
            c.line, c.why, c.todo = host.L("Some are marked automatically"), host.F(BLIND, blind), todo(cat)
        else
            c.line = host.L("You mark these entries yourself")
        end
        return c
    end
    game = math.floor(game + 0.5)
    c.game = tostring(game)
    if rule.units ~= nil then
        c.units = { host.L(rule.units[1]), host.L(rule.units[2]) }
        c.line, c.why = host.L("Two different counts"), host.L(rule.why)
        c.todo = rule.hand and todo(cat) or nil
        return c
    end
    local diff = game - n
    if diff == 0 then
        c.same, c.line = true, host.L("Both counts match")
        if fish ~= nil then
            c.why = host.F("The game's number has the kinds of fish in it: %d animals and %d fish.", n - fish.found, fish.found)
            return c
        end
        if drive ~= nil then
            c.why = host.F("The game's number has drive-throughs in it: %d stick ups and %d drive-throughs.", n - drive.found, drive.found)
            return c
        end
        c.why = host.L(rule.total ~= nil and "The totals match, but the game doesn't say which ones you have." or EACH)
        return c
    end
    c.odd = true
    if diff > 0 then
        c.line = diff == 1 and host.L(say("1 not marked as collected yet")) or host.F(say("%d not marked as collected yet"), diff)
    else
        c.line = diff == -1 and host.L(say("1 too many marked as collected")) or host.F(say("%d too many marked as collected"), -diff)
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
function counts.rest() -- nothing more in this tick
    busy = 1e6
end
function counts.of(l)
    if l.first or l.set ~= nil or l.fixed or l.action ~= nil or l.trophy ~= nil or l.cat == "near" or l.name == "Fishing Spots" then -- the last: the same list as Fish Species
        return nil
    end
    local k = kept[l]
    local cat = l.cat ~= nil and host.lists[l.cat] or nil
    local size = cat ~= nil and #cat.spots or 1000
    if (busy == 0 or busy + size <= 400) and (k == nil or now - k.at > 1 or k.raw ~= l.raw or k.found ~= (cat and cat.found)) then
        busy = busy + size
        k = { at = now, raw = l.raw, found = cat and cat.found, is = look(l, cat) }
        kept[l] = k
    end
    return k ~= nil and k.is or nil
end

return counts
