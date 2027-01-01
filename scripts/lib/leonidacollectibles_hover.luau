-- The card of the icon under the map's cursor: picture, name, clue. Added to CompletionistVI for Leonida Collectibles.
-- The game holds every script while its map is open, so all of this runs in VISE's drawing callback, without natives.
-- Written in the part of Luau that plain Lua shares, so tests/run_tests.py can run it without the game.


local VIEW = require("leonidacollectibles_mapview")
local LOOK = require("leonidacollectibles_mapcard")
local TEXTS = require("leonidacollectibles_texts")
local LAYER = require("leonidacollectibles_layer")
local GROUP_ICONS = require("leonidacollectibles_groupicons")
local function own(id) -- the game's own picture of a spot: file, width, height
    return TEXTS.get("picture", (string.gsub(id, "^vault%-", "r-"))) -- a vault has its bank's
end

local hover = { base = nil, sees = false, checked = false, dirty = false, hidden = false, later = false }

local NEAR = 160 -- pixels on a screen 1080 high: names this close to the cursor are blank before it snaps onto them
local MOST_PICTURES = 700 -- VISE's overlay keeps each picture it has drawn, and has 1,024 places for everybody

local function log(text)
    vise.log("leonidacollectibles: hover: " .. text)
end
local said = {}
local function say_once(what, why)
    if not said[what] then
        said[what] = true
        log(what .. ": " .. tostring(why))
    end
end

-- What the game's map shows now, a number each: read by VIEW. That happens in a small script of its own (leonidacollectibles_map),
-- because reading leaves something behind on every frame, and this script has no room for that while its tick stands still.
-- It tells each number that changed; without it, this script reads for itself.
local NONE, V, names = {}, { m = {} }, {}
V.open, V.pick, V.buttons = 0, 0, 0
for i, name in ipairs(VIEW.names) do
    local of_m = VIEW.of_m[i]
    VIEW.take[i] = function(value)
        if of_m ~= nil then
            V.m[of_m] = value
        else
            V[name] = value
        end
    end
end
local helped = false
if vise.events ~= nil then
    for i in ipairs(VIEW.names) do
        vise.events.on(VIEW.events[i], VIEW.take[i])
    end
    vise.events.on("leonidacollectibles_map_here", function(here)
        if type(here) == "string" then -- "Left 32768": which bit a button is. In the same event, because a script can only listen to 64
            local name, bit = string.match(here, "^(%a+) (%d+)$")
            if name ~= nil and VIEW.bits[name] ~= nil then
                VIEW.bits[name], VIEW.proven[name] = tonumber(bit), true
            end
            return
        end
        if helped ~= here then
            log(here and "the map is read by leonidacollectibles_map" or "leonidacollectibles_map stopped: the map is read here")
        end
        helped, V.open = here, 0
    end)
end

-- On the tick, where natives work: where the game is, and that it is the build we know.
function hover.used()
    return VIEW.used()
end
function hover.find_game()
    if hover.checked then
        return
    end
    VIEW.find_game()
    hover.base, hover.sees, hover.checked = VIEW.base, VIEW.sees, VIEW.checked
    if hover.checked and vise.events ~= nil then
        vise.events.emit("leonidacollectibles_map_ask") -- if it runs already, it tells everything again
    end
end

local function project(v, x, y, up)
    local m, z = v.m, v.z + (up or 0)
    local w = m[4] * x + m[8] * y + m[12] * z + m[16]
    if not (w > 0.0001) then
        return nil
    end
    return (m[1] * x + m[5] * y + m[9] * z + m[13]) / w / v.w, (m[2] * x + m[6] * y + m[10] * z + m[14]) / w / v.h
end

local function look(w, h)
    if not helped then
        VIEW.frame(w, h, VIEW.tell_here)
    end
    return V.open ~= 0 and V or nil -- 1, or 2 while the left stick moves, 3 while the mouse does
end

-- The marker the game has selected: 0 for none.
-- The controller's buttons as the game sees them: one bit a button.
local BITS = { Y = 0x10, X = 0x80, LS = 0x200, RS = 0x400 } -- seen in the game. The others: what VISE says
local function pad_down(bit)
    return math.floor(V.buttons / bit) % 2 == 1
end
-- The bit of a button. Of the four that are not proven yet, only the one that goes on to the next place may count: it marks nothing and moves nobody.
local function bit_of(name, id)
    return BITS[name] or (id == "flip_pad" or id == "card_code_pad" or VIEW.proven[name]) and VIEW.bits[name] or nil
end

-- Are the button, or both buttons, of this setting down? nil: it has none.
local held_by, held_as = {}, {}
local function pad_held(id, with)
    local pick = (with.keys or with.set)[id]
    if held_as[id] ~= pick or held_by[id] == nil then
        held_as[id], held_by[id] = pick, with.buttons_of ~= nil and with.buttons_of(pick) or {}
    end
    if #held_by[id] == 0 then
        return nil
    end
    for _, name in ipairs(held_by[id]) do
        local bit = bit_of(name, id)
        if not (bit ~= nil and pad_down(bit) or bit == nil and with.pad_down ~= nil and with.pad_down(name)) then
            return false
        end
    end
    return true
end

-- A short press of Y ticks, a long one turns the cards on and off. "short", "long" or nil.
local HOLD = 0.6
local pad_since, pad_ready = nil, false
local function pad_press(now, with)
    local down = pad_held("map_pad", with)
    if down == nil then
        return nil
    end
    if not down then
        local short = pad_since ~= nil and now - pad_since < HOLD
        pad_since, pad_ready = nil, true
        return short and "short" or nil
    end
    if not pad_ready then
        return nil -- it was down when the map opened, or was a long press already
    end
    if pad_since == nil then
        pad_since = now
        say_once("the controller's button for ticks on the open map", "seen")
    elseif now - pad_since >= HOLD then
        pad_since, pad_ready = nil, false
        return "long"
    end
    return nil
end

-- The names of the icons around the cursor. The game's map is 3D: it lifts an icon to the height of what stands there, so an
-- icon is somewhere on the line from below its place to well above it (Leonida-Map-Tracker, pickRaisedSpot).
local DOWN, UP, LIFT = 30, 150, 28 -- metres, metres, and what an icon itself is high, in pixels at 1080
local function names_near(v, pins, w, h)
    local k = h / 1080
    local x, y, near = v.x * w, v.y * h, NEAR * k
    table.clear(names)
    -- Every icon on every frame: project() is written out here for its foot, and what is far away goes without a division.
    local m, z = v.m, v.z - DOWN
    local wx, wy, w0 = m[4], m[8], m[12] * z + m[16]
    local left, right = v.x - 500 * k / w, v.x + 500 * k / w
    local top, low = v.y - 500 * k / h, v.y + 500 * k / h
    local xx, xy, x0 = m[1] / v.w, m[5] / v.w, (m[9] * z + m[13]) / v.w
    local yx, yy, y0 = m[2] / v.h, m[6] / v.h, (m[10] * z + m[14]) / v.h
    local spots, name_at = pins.xy, pins.name
    for i = 1, pins.n do
        local px, py = buffer.readf32(spots, i * 8 - 8), buffer.readf32(spots, i * 8 - 4)
        local deep = wx * px + wy * py + w0
        local ax = xx * px + xy * py + x0
        if deep > 0.0001 and ax > left * deep and ax < right * deep then
            local ay = yx * px + yy * py + y0
            local bx, by = nil, nil
            if ay > top * deep and ay < low * deep and name_at(i) then
                bx, by = project(v, px, py, UP)
            end
            if bx ~= nil then
                ax, ay = ax / deep, ay / deep
                ax, ay, bx, by = ax * w, ay * h, bx * w, by * h - LIFT * k
                local dx, dy = bx - ax, by - ay
                local long = dx * dx + dy * dy
                local u = long > 0.001 and ((x - ax) * dx + (y - ay) * dy) / long or 0
                u = math.max(0, math.min(1, u))
                local far = (x - ax - u * dx) ^ 2 + (y - ay - u * dy) ^ 2
                if far < near * near then
                    names[name_at(i)] = true
                end
            end
        end
    end
end

-- The card ----------------------------------------------------------------------------------

hover.own = own
function hover.no_set(note) -- "Set: Jack of Hearts. In a safe.": only the second part
    return (string.gsub(note, "^[^:]+: [^.]+%.?%s*", ""))
end
function hover.about(id) -- its picture, its clue, and the clue in English
    local clue = TEXTS.get("clue", (string.gsub(id, "^vault%-", "r-"))) or ""
    local at = string.find(clue, "\1", 1, true)
    if at ~= nil then
        return own(id), string.sub(clue, 1, at - 1), string.sub(clue, at + 1)
    end
    return own(id), clue, clue
end
local SPLIT = require("leonidacollectibles_described")
function hover.split(id, text, note, is_note)
    return SPLIT(TEXTS.get("official", (string.gsub(id, "^vault%-", "r-"))), text, note, is_note)
end
-- What is unique about a standout car or a weapon variant, from leonidacollectibles_unique (tools/build_unique.py says how its lines are written).
-- what: "keep" - what not to replace, as notes for the page { mark, heading, text, ... };
-- "gain" - the same as numbers for the bars: { own = { [number of the rating] = what its parts add }, shop = the same for the best from a shop or nil,
-- parts = { { name, number } } (the number only with several), said = what the numbers do not say, about = only an estimate };
-- "card" - its parts for the card on the map: { { name = , pairs = { { rating, value, is it good } }, below = the line about shops, own = its own line } };
-- "looks" - the parts that only change how it looks: as a sentence, only their names, and whether it is a gun. nil: nothing.
local RATED = { ["1"] = "Speed", ["2"] = "Acceleration", ["3"] = "Asphalt Handling", ["4"] = "Off-Road Handling", ["5"] = "Strength", a = "Damage", b = "Accuracy", c = "Handling", d = "Range (gun)" }
local THAN = { a = "No shop sells one for any car.", n = "No shop sells one for this car.", e = "Shops sell none for this car, but some normal Elegys have the same one.",
    ["0"] = "No gun store sells a part for this slot." }
function hover.unique(id, L, what)
    local rest = TEXTS.get("unique", id)
    if rest == nil then
        return nil
    end
    local first = string.find(rest, "|", 1, true) or #rest + 1
    if what == "looks" then
        local out, gun = {}, string.sub(rest, 1, 1) == "~" -- unique guns can't be modified
        for one in string.gmatch(string.sub(rest, gun and 2 or 1, first - 1), "[^,]+") do
            out[#out + 1] = L(one)
        end
        if out[1] == nil then
            return nil
        end
        local all = table.concat(out, ", ")
        return string.format(L("Only for the looks, not sold in any shop: %s."), all) .. (gun and "" or " " .. L("If you replace that, the look is gone.")), all, gun
    end
    local function rated(k)
        return (string.gsub(L(RATED[k]), " %([^%)]*%)$", ""))
    end
    local function numbers(text)
        local out = {}
        for k, about, n in string.gmatch(text, "([%w])(~?)([^ ]+)") do
            out[#out + 1] = rated(k) .. " " .. (about ~= "" and string.format(L("about %s"), n) or n)
        end
        return table.concat(out, ", ")
    end
    local function names(text)
        local out = {}
        for k in string.gmatch(text, "[%w]") do
            out[#out + 1] = rated(k)
        end
        return table.concat(out, ", ")
    end
    if what == "gain" then
        local g = { own = {}, parts = {}, about = string.find(rest, "~[+-]") ~= nil }
        local said, sums = {}, {}
        local function add(to, text)
            local first = nil
            for k, n in string.gmatch(text, "([%w])~?([^ ]+)") do
                local at = string.find("abcd", k, 1, true) or tonumber(k)
                to[at] = (to[at] or 0) + tonumber(n)
                first = first or n
            end
            return first
        end
        for name, effect, than, shop, better, worse, warn in string.gmatch(string.sub(rest, first), "|([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^|]*)") do
            g.parts[#g.parts + 1] = { L(name), (add(g.own, effect)) }
            local line = nil
            if than == "s" then
                g.shop = g.shop or {}
                add(g.shop, shop)
                g.sold = (g.sold and g.sold .. ", " or "") .. L(name)
                line = worse ~= "" and string.format(L("Better: %s."), names(better)) .. " " .. string.format(L("Worse: %s."), names(worse)) or nil
            elseif than == "e" or than == "0" then
                line = L(THAN[than])
            end
            if line ~= nil and not sums[line] then
                sums[line] = true
                said[#said + 1] = line
            end
        end
        if #g.parts == 0 then
            return nil
        elseif #g.parts == 1 then
            g.parts[1][2] = nil
        end
        g.said = table.concat(said, " ")
        return g
    end
    local out, keep, taste, unsure = {}, {}, {}, false
    local never = true
    for name, effect, than, shop, better, worse, warn in string.gmatch(string.sub(rest, first), "|([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^|]*)") do
        if what == "card" then
            local one = { name = L(name), pairs = {}, own = than == "s", below = than == "s" and string.format(L("Best one from a shop: %s."), numbers(shop)) or L(THAN[than]) }
            for k, about, n in string.gmatch(effect, "([%w])(~?)([^ ]+)") do
                one.pairs[#one.pairs + 1] = { rated(k), about ~= "" and string.format(L("about %s"), n) or n, string.sub(n, 1, 1) == "+" }
            end
            out[#out + 1] = one
        elseif warn == "!" or warn == "!!" then -- !!: maybe a shop sells it for this car
            keep[#keep + 1] = L(name)
            never = never and than == "a"
            unsure = unsure or warn == "!!"
        elseif warn == "?" then
            taste[#taste + 1] = L(name)
        end
    end
    if what == "card" then
        return out[1] ~= nil and out or nil
    end
    local none = "No shop sells this for this car."
    if keep[1] ~= nil then
        out[1] = { "!", "Don't replace", table.concat(keep, ", ") .. ".", not unsure and (never and THAN.a or none) or nil }
    end
    if taste[1] ~= nil then
        out[#out + 1] = { "!", "If you replace it", table.concat(taste, ", ") .. ".", none }
    end
    return out[1] ~= nil and out or nil
end

local card = nil -- { pin, k, asks, pad, ready, look }
local kept = {} -- the last few cards, finished: back on an icon, nothing is made again
local MOST_KEPT = 4
local asking = nil -- the pin whose tick waits for a second press
local by_pad = nil -- what was pressed last on the open map: the controller or not. nil: what the menu knew before
local over, shown = nil, 0
local pictures, drawn, tries = 0, {}, {}

-- Animals share their places: the others that live where this one does.
local function also(p, pins, split)
    local names, more, seen = {}, 0, { [p.name] = true }
    if split ~= nil and split.on() then
        split.around(p.cat, p.x, p.y, 40, function(name)
            if not seen[name] then
                seen[name] = true
                if #names < 8 then
                    table.insert(names, name)
                else
                    more = more + 1
                end
            end
        end)
        if #names == 0 then
            return nil
        end
        return names, more
    end
    for i = 1, pins.n do
        if math.abs(buffer.readf32(pins.xy, i * 8 - 8) - p.x) < 40 and math.abs(buffer.readf32(pins.xy, i * 8 - 4) - p.y) < 40 then
            local cat, name = pins.who(i)
            if not seen[name] and cat == p.cat then
                seen[name] = true
                if #names < 8 then
                    table.insert(names, name)
                else
                    more = more + 1
                end
            end
        end
    end
    if #names == 0 then
        return nil
    end
    return names, more
end

-- A marker for several places: its card shows one, and a key goes on to the next. Those to find come first, and the order stays
-- while the cursor is on it. Only the one that shows gets a table of its own.
local unanswered = 0
local group = nil -- { base, list, at, one }
local told_flips, told_jumps = 0, 0
local function current(with)
    local g = group
    if g.one == nil then
        local s = g.list[g.at]
        g.one = { id = g.base.id, spot = s, cat = s.cat or g.base.cat, name = s == g.base.spot and g.base.name or s.name, x = g.base.x, y = g.base.y, words = g.base.words, group = g, nth = g.at }
        if told_flips < 12 then
            told_flips = told_flips + 1
            log(string.format("shared marker: %.0f of %.0f, %s", g.at, #g.list, tostring(s.id)))
        end
    end
    return g.one
end
local function member(p, with)
    if p == nil then
        return nil
    elseif group ~= nil and group.base == p then
        return group.list ~= nil and current(with) or p
    end
    local inside, many = nil, 0 -- grouped by zoom: which lists
    if p.id ~= nil and with.split ~= nil and with.split.on() then
        inside, many = with.split.inside(p.id)
        unanswered = inside == nil and many > 1 and unanswered + 1 or 0
        if unanswered > 0 and unanswered < 15 then
            return nil -- the add-on says so within a few frames
        end
    end
    local was = group
    group = { base = p, at = 1, inside = inside, many = many }
    local others = with.shared ~= nil and p.id ~= nil and p.spot ~= nil and with.shared(p.id) or nil
    if others == nil then
        return p
    end
    local list, seen = {}, {}
    for round = 1, 2 do -- to find, then found
        for i = 0, #others do
            local s = i == 0 and p.spot or others[i]
            if (with.found[s[1] or s.id] == true) == (round == 2) and not seen[s.id] then
                seen[s.id] = true
                table.insert(list, s)
            end
        end
    end
    if #list < 2 then
        return p
    end
    local same = was ~= nil and was.list ~= nil and was.base.id == p.id and #was.list == #list -- it only went to another of its places: the order stays
    for _, s in ipairs(same and was.list or {}) do
        same = same and seen[s.id] == true
    end
    list = same and was.list or list
    group.list = list
    if was ~= nil and was.list ~= nil and was.base.id == p.id then -- it split up a little under the cursor: the same place still shows
        for i, s in ipairs(list) do
            if s == was.list[was.at] then
                group.at = i
            end
        end
    end
    return current(with)
end
local function go_on(open, with) -- to the next one. open: to one that is still to find, if there is one
    local g = group
    for step = 1, #g.list - 1 do
        local at = (g.at + step - 1) % #g.list + 1
        if not open or with.found[g.list[at].id] ~= true then
            g.at, g.one = at, nil
            return
        end
    end
end

local say
local function L(with, text)
    return with.L ~= nil and with.L(text) or text
end

-- The picture of an entry: file, width, height. nil: none, or it does not load.
local pic_of, pic = nil, nil -- the last one asked for
local function picture_of(p)
    local has = p.spot ~= nil and own(p.spot.id) or nil
    if has == nil then
        return nil
    end
    if pic_of ~= has then
        local name, w, h = string.match(has, "^(%S+) (%d+) (%d+)$")
        pic_of, pic = has, { file = "leonidacollectibles_game/" .. name .. ".jpg", w = tonumber(w), h = tonumber(h) }
    end
    local file = pic.file
    if (tries[file] or 0) > 60 then
        return nil -- it does not load: text only
    elseif not drawn[file] and pictures >= MOST_PICTURES then
        say_once("no more new pictures until the game restarts", pictures)
        return nil
    end
    return pic
end

-- The key that ticks: its name (a button is drawn by its setting instead), and whether it is the controller's. The one of what was pressed last, if it has one.
local function tick_key(with, pad)
    local key = (with.keys or with.set).mark_key
    key = key ~= "off" and key or nil
    if pad_held("map_pad", with) ~= nil and with.button ~= nil and (pad or key == nil) then
        return true, true
    end
    return key ~= nil and with.key_name ~= nil and with.key_name("mark_key") or key, false
end

-- The teleport of the card: only while it is turned on, and for a place that is known.
local jump = nil -- the icon it was asked for
-- Where the entry of a card is: in a combined marker, an animal's own place and not the one of the marker.
local ring_last = {} -- only for the card that was asked for last: { p, x, y, ring }
local function spot_xy(p, with)
    local r = ring_last
    if r.p ~= p then
        r = { p = p, x = p.x, y = p.y }
        ring_last = r
        if p.group ~= nil and p.spot ~= nil and p.spot ~= p.group.base.spot and with.split ~= nil and with.split.on() then
            local _, x, y = with.split.place_of(p.id, p.spot)
            if x ~= nil then
                r.x, r.y = x, y
            end
        end
    end
    return r.x, r.y
end
-- By its key, the circle around the entry of a card. nil: there is none. The marker may be the one of the whole subcategory, with or without the
-- waypoint on it, and not the one in the middle of the circle.
local function ring_of(p, with)
    if p.circle ~= nil then
        return p.circle
    end
    local s = p.spot
    if s == nil or s.areas == nil or with.ring == nil or p.x == nil then
        return nil
    end
    local x, y = spot_xy(p, with)
    local r = ring_last
    if r.ring == nil then
        r.ring = with.ring(s, x, y) or false
    end
    return r.ring or nil
end
local function can_jump(with, s)
    return with.set.teleport == true and s ~= nil and s.nowhere ~= true and s.mission == nil and type(s.x) == "number"
end
local function more(with, p, pad)
    if p.circle ~= nil or not can_jump(with, p.spot) then
        return nil
    end
    local key = (with.keys or with.set).tele_key
    local by = pad_held("tele_pad", with) ~= nil and with.button ~= nil and (pad or key == "off")
    if not by and key == "off" then
        return nil
    end
    return { id = "tele_pad", key = not by and (with.key_name ~= nil and with.key_name("tele_key") or key) or nil, pad = by, text = L(with, by and "Hold: Teleport" or "Teleport"), wide = by and with.button_width(30, "tele_pad") or nil }
end

-- "2 of 4" and the key for the next one.
local function flip_of(with, p, pad)
    if p.group == nil then
        return nil
    end
    local key = (with.keys or with.set).flip_key
    key = key ~= "off" and key or nil
    local by = pad_held("flip_pad", with) ~= nil and with.button ~= nil and (pad or key == nil)
    local marks = {}
    for i, s in ipairs(#p.group.list <= 12 and p.group.list or {}) do
        marks[i] = with.found[s[1] or s.id] == true
    end
    return { count = string.format(L(with, "Entry %s of %s"), tostring(math.floor(p.nth)), tostring(math.floor(#p.group.list))), at = p.nth, marks = marks, id = "flip_pad", pad = by, text = L(with, "Next"),
        key = not by and key ~= nil and (with.key_name ~= nil and with.key_name("flip_key") or key) or nil, wide = by and with.button_width(30, "flip_pad") or nil }
end

-- The code of a safe: hidden until it is asked for, here or in the menu, and the key for that.
local function code_of(with, s, pad)
    if s.code == nil then
        return nil
    end
    local key, on = (with.keys or with.set).card_code_key, with.revealed ~= nil and with.revealed[s.id] == true
    key = key ~= "off" and key or nil
    local by = pad_held("card_code_pad", with) ~= nil and with.button ~= nil and (pad or key == nil)
    return { value = on and s.code or L(with, "Hidden"), on = on, id = "card_code_pad", pad = by, text = L(with, on and "Hide the code" or "Show the code"),
        key = not by and key ~= nil and (with.key_name ~= nil and with.key_name("card_code_key") or key) or nil, wide = by and with.button_width(26, "card_code_pad") or nil }
end

local function make(p, k, with, pad, picture)
    local s = p.spot
    local clue, english = "", ""
    if s ~= nil then
        local _, words, own_words = hover.about(s.id)
        english = own_words or words
        clue = with.neutral ~= nil and with.neutral(s.id) or with.mask ~= nil and with.mask(english, words) or words -- no names of hidden missions
    end
    local found = s ~= nil and with.found[s[1] or s.id] == true
    local far = s ~= nil and with.where ~= nil and (s.areas ~= nil and p.x ~= nil and with.where(s, spot_xy(p, with)) or with.where(s)) or ""
    local d = { name = p.name, list = L(with, p.cat.name), far = far, high = s ~= nil and with.above ~= nil and with.above(s) or nil, found = found and L(with, say(with, p.cat, "collected")) or nil, icon = p.cat.icon or s ~= nil and GROUP_ICONS.icon(s) or p.cat.id or "", info = {}, picture = picture,
        colour = with.colour ~= nil and with.colour(p.cat.id) or { 255, 120, 209 } }
    d.flip = flip_of(with, p, pad)
    d.caps = with.capitals
    d.say = function(text)
        return L(with, text)
    end
    if s ~= nil and with.pictures ~= nil and p.cat.id ~= nil then
        d.shape = with.pictures[p.cat.id] -- with room for one, also while it loads
        d.no_picture = d.shape ~= nil and picture_of(p) == nil and L(with, "No picture in the game") or nil
    end
    if s ~= nil and s.shop and with.clothes ~= nil then
        local function said(text)
            return L(with, text)
        end
        d.shop = {}
        for i, who in ipairs({ "L", "J" }) do
            d.shop[i] = with.wears(with.clothes(s, who), said, function(text, name)
                return string.format(said(text), name)
            end)
            if d.shop[i].early then
                d.info = { { said("Clothes are tracked from chapter 2 on.") } }
            end
        end
    elseif s ~= nil then
        local whole = clue
        local needs = with.needs ~= nil and with.needs(s) or nil
        if needs ~= nil then
            d.needs, d.open, d.taken, d.dark, d.rest = needs, L(with, "Not taken"), L(with, "Taken"), L(with, "Not known"), L(with, "and %d more")
            clue = string.gsub(clue, "%s*Robbery: [^;]*;?", "")
        end
        local facts, rest = nil, clue
        if with.facts ~= nil then
            facts, rest = with.facts(clue, true)
        end
        for n = needs ~= nil and facts ~= nil and #facts or 0, 1, -1 do
            if facts[n][1] == "Key valuables" then
                table.remove(facts, n) -- the list has them
            end
        end
        local function add(text, whole_text)
            if text ~= nil and text ~= "" then
                table.insert(d.info, { text, whole_text })
            end
        end
        local tells = {} -- all that is known in one go
        local function tell(text)
            if text ~= nil and text ~= "" then
                table.insert(tells, text)
            end
        end
        tell(ring_of(p, with) ~= nil and L(with, p.cat.id == "event" and "The circle shows where this event can start." or "The circle shows where this animal lives.") or nil)
        local tiles, more_facts = facts, nil
        if with.tiles ~= nil then
            tiles, more_facts = with.tiles(p.cat.id, facts or {})
        end
        d.code = code_of(with, s, pad)
        for _, f in ipairs(tiles or {}) do
            if f[1] ~= "Code" or d.code == nil then
                d.facts = d.facts or {}
                table.insert(d.facts, { L(with, f[1]), L(with, f[2]), what = f[1], level = f[2] })
            end
        end
        rest = string.gsub(rest, "Robbery: ", L(with, "Robbery") .. ": ")
        -- the game's own description, what we say about it, and what is only a fact: as on the page of an entry
        local own_note = s.note or ""
        local remark, is_note = own_note ~= "" and (with.mask ~= nil and with.mask(own_note) or L(with, own_note)) or "", english == "\2"
        if string.sub(own_note, 1, 5) == "Set: " then -- a trading card: only what else its note says
            own_note, remark = hover.no_set(own_note), hover.no_set(remark)
        end
        if whole == "" then
            rest, remark, is_note = remark, "", true
        elseif is_note or remark ~= "" and (string.find(english, own_note, 1, true) ~= nil or string.find(whole, own_note, 1, true) ~= nil or string.find(rest, remark, 1, true) ~= nil) then
            remark = ""
        end
        if s.mission or s.what ~= nil then
            d.text, d.hint = rest, remark
        else
            local _, words = nil, is_note and own_note or english
            if with.facts ~= nil then
                _, words = with.facts(words, true)
            end
            local _, plain = hover.split(s.id, words or "", remark ~= "" and own_note or "", is_note)
            d.text, d.hint = hover.split(s.id, rest, remark, is_note)
            if with.infos ~= nil then
                local when = nil
                d.hint, when = with.infos(d.hint, plain)
                tell(when)
            end
        end
        d.text, d.hint = string.gsub(d.text, "%.; ", ". "), string.gsub(d.hint, "%.; ", ". ")
        if p.cat.id == "standout" or p.cat.id == "variant" then
            local keep = hover.unique(s.id, d.say, "keep")
            if p.cat.id == "variant" then
                tell(L(with, "Can't be modified") .. ".")
            else -- what not to replace is never cut
                for _, n in ipairs(keep or {}) do
                    add(L(with, n[2]) .. ": " .. n[3] .. (n[4] ~= nil and " " .. L(with, n[4]) or ""), true)
                end
            end
            d.parts = hover.unique(s.id, d.say, "card")
            local _, names, gun = hover.unique(s.id, d.say, "looks")
            d.looks = names ~= nil and { names, L(with, "Not sold in any shop.") .. (gun and "" or " " .. L(with, "If you replace that, the look is gone.")) } or nil
        end
        tell(with.need ~= nil and with.need(s) or nil)
        tell(s.left ~= nil and not found and (needs == nil or #needs.rows == 0) and L(with, s.left) or nil) -- the list of what is needed says more
        tell(more_facts)
        add(table.concat(tells, " "))
        if p.id ~= nil and with.split ~= nil and with.split.on() and with.split.forced(p.id) then -- lists the player keeps apart
            add(L(with, "Different subcategories are combined here because the map has no room for more markers. Zoom in or show fewer subcategories to see single markers."))
        end
        if p.group == nil and p.cat.areas == true then
            local others, rest_n = also(p, with.pins, with.split)
            if others ~= nil then
                add(string.format(L(with, "Also here: %s"), table.concat(others, ", ")) .. (rest_n > 0 and " +" .. tostring(rest_n) or ""))
            end
        end
        d.bars = with.count ~= nil and with.count(s) or nil
        local how = with.mark ~= nil and with.mark(s) or nil
        local key, on_pad = tick_key(with, pad)
        if ring_of(p, with) ~= nil then -- a marker with a circle: what the circle is, and away with it
            if hover.off[ring_of(p, with)] then
                d.foot = { how = "auto", text = L(with, "Removed when you close the map") }
            elseif key ~= nil then
                d.foot = { how = "hand", key = key, pad = on_pad, id = "map_pad", text = L(with, "Remove the circle") }
            end
        elseif how == "none" then
            d.foot = nil -- it counts for nothing: no tick
        elseif with.mark ~= nil and how == "auto" then
            d.foot = nil -- the menu says so once, at its list
        elseif with.mark ~= nil and key ~= nil then
            d.foot = { how = asking == p and "ask" or "hand", key = key, pad = on_pad, id = "map_pad" }
            if asking == p then
                d.foot.text = L(with, found and "Press again: yes, take it away" or say(with, p.cat, "Press again: yes, I collected it"))
            else
                d.foot.text = L(with, say(with, p.cat, found and "Remove from Collected" or "Mark as collected"))
            end
        end
        local far = asking ~= p and more(with, p, pad) or nil
        if far ~= nil and hover.to == s then
            d.foot = { how = "auto", text = L(with, "Close the map: the teleport starts then") }
        elseif far ~= nil and jump == p then
            d.foot = { how = "ask", text = L(with, "Press again to teleport"), key = far.key, pad = far.pad, id = far.id }
        elseif far ~= nil then
            d.foot = d.foot or { how = "hand" }
            d.foot.more = far
        end
    end
    local card = LOOK.make(d, k, with.C())
    return card
end

-- The card only gets room for a picture that is there: asked with one pixel nobody can see first.
local function there(c, x, y)
    if c.picture == nil then
        return false
    elseif not drawn[c.picture] then
        if LAYER.image(c.picture, x, y, 1, 1, 1, 1, 1, 0.01) ~= true then
            tries[c.picture] = (tries[c.picture] or 0) + 1
            if tries[c.picture] > 60 then
                say_once("a picture did not load, the card has text only", c.picture)
                c.picture = nil
            end
            return false
        end
        drawn[c.picture] = true
        pictures = pictures + 1
    end
    return true
end

-- For the menu: true once a picture can be drawn, false while it loads, nil when it never will.
function hover.ready(file, x, y)
    if drawn[file] then
        return true
    elseif (tries[file] or 0) > 60 or pictures >= MOST_PICTURES then
        return nil
    end
    return there({ picture = file }, x, y)
end

hover.make = make -- for the tests
hover.off = {} -- the circles that go once the map closes, by their key

local no_room_at = nil -- when there was too little memory for a new card

-- The finished card for this icon as things are now: one of the last few, or a new one. nil: not now.
local function card_for(p, k, with, x, y)
    local pad = by_pad
    if pad == nil then
        pad = with.pad ~= nil and with.pad() == true
    end
    hover.on_pad = pad
    local picture = picture_of(p)
    if picture ~= nil and not drawn[picture.file] and not there({ picture = picture.file }, x, y) then
        picture = nil -- not loaded yet: no room for it
    end
    local asks, ready = asking == p and 1 or jump == p and 2 or p.spot ~= nil and hover.to == p.spot and 3 or ring_of(p, with) ~= nil and hover.off[ring_of(p, with)] and 4 or 0, picture ~= nil
    local code = p.spot ~= nil and with.revealed ~= nil and with.revealed[p.spot.id] == true -- also by the menu
    for i, c in ipairs(kept) do
        if c.pin == p and c.k == k and c.asks == asks and c.code == code and c.pad == pad and c.ready == ready then
            return c
        elseif c.pin == p and c.ready ~= ready then
            table.remove(kept, i) -- it is here now: the one without it is not needed again
            break
        end
    end
    if with.room ~= nil then -- the map can be open for long without a tick, and VISE only cleans up on a tick: no new card until then
        local now = vise.perf.now_ms()
        if (no_room_at == nil or now - no_room_at > 300) and not with.room() then
            no_room_at = now
            say_once("no new cards for a moment", "little memory")
        elseif no_room_at ~= nil and now - no_room_at > 300 then
            no_room_at = nil
        end
        if no_room_at ~= nil then
            return nil
        end
    end
    local c = { pin = p, k = k, asks = asks, code = code, pad = pad, ready = ready, look = make(p, k, with, pad, picture) }
    hover.made = (hover.made or 0) + 1
    table.insert(kept, c)
    if #kept > MOST_KEPT then
        table.remove(kept, 1)
    end
    return c
end

-- "collected", or "done" for a list of things to do.
function say(with, cat, text)
    return with.words ~= nil and with.words(cat.id, text) or text
end
-- Two lines in its place while there is no memory for a new card: what it is, and its list or what the next press does. Kept until one of them changes.
local lite = nil -- { pin, k, asks, look }
local function lite_for(p, k, with)
    local s = p.spot
    local asks = asking == p and 1 or jump == p and 2 or s ~= nil and hover.to == s and 3 or ring_of(p, with) ~= nil and hover.off[ring_of(p, with)] and 4 or 0
    local found = s ~= nil and with.found[s[1] or s.id] == true
    if lite == nil or lite.pin ~= p or lite.k ~= k or lite.asks ~= asks or lite.found ~= found then
        local under = L(with, p.cat.name)
        if asks == 1 then
            under = L(with, found and "Press again: yes, take it away" or say(with, p.cat, "Press again: yes, I collected it"))
        elseif asks == 2 then
            under = L(with, "Press again to teleport")
        elseif asks == 3 then
            under = L(with, "Close the map: the teleport starts then")
        elseif asks == 4 then
            under = L(with, "Removed when you close the map")
        elseif found then
            under = under .. " · " .. L(with, say(with, p.cat, "collected"))
        end
        lite = { pin = p, k = k, asks = asks, found = found, look = LOOK.small(p.name, under, k, with.C()) }
        hover.small = (hover.small or 0) + 1
    end
    return lite
end

-- Where the card goes. The game draws a box of its own beside the icon. Its name is blank, but the box stays, so the card lies over it, stays with
-- the icon and not with the cursor, and goes when the box goes. Without the add-on's word on the box it stands beside the icon.
local seat = nil -- the icon with a card: { pick, x, y, up, since, box = the box, counted from the icon }
local last = nil -- the card drawn last, for as long as the box stays after the cursor has left: { card, seat, words, at }
local COMES, GOES, BLIND = 0.1, 0.5, 0.2 -- seconds: a new card waits for the box, stays after the cursor at most, and that when nothing is known of the box
local function icon_at(v, w, h, s)
    local x, y = project(v, s.x, s.y, s.up)
    if x == nil then
        return nil
    end
    return x * w, y * h
end
-- How high the game has lifted this icon: the cursor has just snapped onto it.
local function sit(now, v, w, h, p)
    if seat ~= nil and seat.pick == V.pick and seat.x == p.x and seat.y == p.y then
        return
    end
    local same = seat ~= nil and seat.pick == V.pick
    local s = { pick = V.pick, x = p.x, y = p.y, up = 0, since = same and seat.since or now, box = nil }
    local ax, ay = project(v, p.x, p.y, -DOWN)
    local bx, by = project(v, p.x, p.y, UP)
    if ax ~= nil and bx ~= nil then
        local dx, dy = (bx - ax) * w, (by - ay) * h
        local long = dx * dx + dy * dy
        local u = long > 0.001 and ((v.x - ax) * w * dx + (v.y - ay) * h * dy) / long or DOWN / (UP + DOWN)
        s.up = math.max(0, math.min(1, u)) * (UP + DOWN) - DOWN
    end
    seat = s
end
-- The game's box now: true when it is at this icon, false when it is not, nil when nothing is known.
local function box_of(s, x, y, w, h, with)
    if with.split == nil or with.split.label == nil then
        return nil
    end
    local a, b, c, d = with.split.label()
    if not a then
        return a
    end
    a, b, c, d = a * w - x, b * h - y, c * w - x, d * h - y
    local far = 160 * h / 1080
    if a > far or c < -far or b > far or d < -far then
        return false -- still that of another icon
    end
    local box = s.box or {} -- the same table every frame
    box[1], box[2], box[3], box[4] = a, b, c, d
    s.box = box
    return true
end
local beside = 48 -- from the icon to the card on its right: where the game had its own box last, so that every card has the same distance
local function draw(c, s, x, y, w, h, with)
    local k, box = c.k, s.box
    local wide, high = c.look.wide * k, c.look.high * k
    local left = x - 48 * k - wide
    if box ~= nil then
        if box[1] + box[3] < 0 then
            left = math.max(x + box[3] + 8 * k - wide, 8 * k)
        else
            beside = math.max(16, math.min(box[1] / k - 8, 48))
        end
    end
    local right = x + beside * k
    -- Always on the right, unless the card would leave the screen there. The add-on keeps the game's box out of sight.
    local on_left = right + wide > w - 23 * k
    local top = (box ~= nil and y + (box[2] + box[4]) / 2 or y) - high / 2
    top = math.max(100 * k, math.min(top, h - high - 24 * k))
    if box ~= nil then
        top = math.max(8 * k, math.min(top, y + box[2] - 8 * k))
        top = math.max(top, math.min(y + box[4] + 8 * k, h) - high)
    end
    LOOK.draw(c.look, math.max(8 * k, on_left and left or right), top, with)
end
-- The cursor has left the icon: the card stays until the game's box is gone.
local function linger(now, v, w, h, with)
    if last == nil then
        return
    end
    local x, y = nil, nil
    if V.pick == 0 or V.pick == last.seat.pick then
        x, y = icon_at(v, w, h, last.seat)
    end
    local there = nil
    if x ~= nil then
        there = box_of(last.seat, x, y, w, h, with)
    end
    if x == nil or with.split == nil or not with.split.on() or there == false and V.pick == 0 or now - last.at > (there == nil and BLIND or GOES) then
        last = nil
        return
    end
    draw(last.card, last.seat, x, y, w, h, with)
end

-- The icons on the map. later: the game does not take it while its map is open, so it is done on the tick, after the map
-- closes, and the minimap goes along with it.
local function icons(on, with)
    if with.show == nil or hover.later or hover.hidden ~= on then
        return
    end
    if with.show(on) then
        hover.hidden = not on
        say_once("icons on the open map", "can be turned on and off")
    else
        hover.later = true
        say_once("icons on the open map", "only change after it closes")
    end
end
local me_x, me_y, me_free = nil, nil, false -- where the player is and whether no mission runs, as of the last tick
function hover.icons_on_tick(with)
    if with.me ~= nil then
        me_x, me_y, me_free = with.me()
    end
    if hover.later then
        with.show(with.set.icons ~= false)
        hover.hidden = with.set.icons == false
    end
end

-- The game's own names: blank around the cursor while cards show, there again when they do not.
local function quiet(names, with)
    if with.quiet ~= nil then
        with.quiet(names)
    end
end

-- On the open map VISE does not look at the controller: any change of the game's own button bits is the controller, a key
-- is the keyboard. A key can reach the game as a button as well, so the bits only count a moment after the last one.
-- The left stick and the mouse count as soon as they move, without a button (moved() in _mapview). A held key can reach the game as a stick too,
-- so it waits like the buttons.
local bits_was, key_at, told_bits = nil, -1, 0
local OURS = { "flip_key", "card_code_key", "mark_key", "tele_key", "hover_key", "icons_key" }
local function our_key(with)
    for _, id in ipairs(OURS) do
        local key = (with.keys or with.set)[id]
        if key ~= nil and key ~= "off" and vise.input.is_down(key) then
            return true
        end
    end
    return false
end
local function device(now, with)
    if with.any_key ~= nil and with.any_key() or our_key(with) then
        key_at, by_pad = now, false
    elseif bits_was ~= nil and V.buttons ~= bits_was and now - key_at > 0.3 then
        by_pad = true
    elseif V.open == 2 and now - key_at > 0.3 then
        by_pad = true
        say_once("the left stick on the open map", "seen")
    elseif V.open == 3 then
        by_pad = false
        say_once("the mouse on the open map", "seen")
    end
    if V.buttons ~= 0 and bits_was ~= nil and V.buttons ~= bits_was and told_bits < 24 then
        told_bits = told_bits + 1
        log(string.format("buttons on the open map: %d", V.buttons))
    end
    bits_was = V.buttons
end

-- The player's own icon lies over ours, as in a shop: the game selects that one then, and ours would have no card. Ours counts all the same when
-- the selected marker hangs on somebody (no fixed point, as shops and places are), is where the player stands, no mission runs, and ours is on
-- that spot as well. Only the card comes: the name the game shows stays.
local ON_IT, SAME_SPOT = 2, 8 -- metres: between the selected marker and the player, and between the player and ours
local under_id, under_row, told_under = 0, nil, 0
local function under_player(with)
    if V.pick == 0 or me_x == nil or not me_free then
        return nil
    end
    local pins = with.pins
    if under_id ~= V.pick then
        under_id, under_row = V.pick, nil
        local x, y, point, style = VIEW.marker(V.pick)
        local off = x ~= nil and math.sqrt((x - me_x) ^ 2 + (y - me_y) ^ 2) or nil
        if off ~= nil and not point and off <= ON_IT then
            local best = SAME_SPOT
            for i = 1, pins.n do
                local dx, dy = buffer.readf32(pins.xy, i * 8 - 8) - me_x, buffer.readf32(pins.xy, i * 8 - 4) - me_y
                local d = math.sqrt(dx * dx + dy * dy)
                if d <= best then
                    best, under_row = d, pins.id(i)
                end
            end
        end
        if told_under < 6 and (off == nil or off <= 30) then
            told_under = told_under + 1
            log(string.format("a marker of the game is selected: %d, %s, %s m from the player, style %d, ours below: %s", V.pick, off == nil and "can't be read" or point and "a fixed point" or "on somebody",
                off ~= nil and string.format("%.1f", off) or "?", style or 0, tostring(under_row)))
        end
    end
    local p = under_row ~= nil and (with.at or pins.at)(under_row) or nil
    if p and (p.x - me_x) ^ 2 + (p.y - me_y) ^ 2 <= SAME_SPOT ^ 2 then
        return p
    end
    return nil
end

-- Every drawn frame. with: set, found, pins, L, where, show, quiet, colour.
local was_shut, stay = true, 0
local icons_pad_was = true
local key_was, told_at, icons_was, mark_was, told = false, -10, false, false, ""
local jump_was = true
local tele_since, tele_ready = nil, false
-- Its key was pressed, or its button let go after a short press with no other of ours: LS + RS is something else.
local flip = { key = "flip_key", pad = "flip_pad", was = true, since = nil, ready = false }
local codes = { key = "card_code_key", pad = "card_code_pad", was = true, since = nil, ready = false }
local function unpress()
    for _, one in ipairs({ flip, codes }) do
        one.was, one.since, one.ready = true, nil, false
    end
end
-- The controller's button for the teleport counts once it is held, as a short press of the same one goes to the next place. asked: any press says yes.
local function tele_press(now, with, asked)
    if pad_held("tele_pad", with) ~= true then
        tele_since, tele_ready = nil, true
        return false
    elseif not tele_ready then
        return false -- it was down when the map opened, or did its work already
    end
    tele_since = tele_since or now
    if not asked and now - tele_since < HOLD then
        return false
    end
    tele_since, tele_ready = nil, false
    flip.since, flip.ready = nil, false -- letting go of it is not a short press
    codes.since, codes.ready = nil, false
    return true
end
local function short_press(now, with, one)
    local key = (with.keys or with.set)[one.key]
    local down = key ~= nil and key ~= "off" and vise.input.is_down(key)
    local pressed = down and not one.was
    one.was = down
    if pressed then
        by_pad = false
    end
    local held = pad_held(one.pad, with)
    if held == true and one.ready then
        one.since = one.since or now
        local many = 0
        for _, bit in pairs(BITS) do
            many = many + (pad_down(bit) and 1 or 0)
        end
        for name, bit in pairs(VIEW.bits) do
            many = many + (BITS[name] == nil and pad_down(bit) and 1 or 0)
        end
        if many > math.max(1, #held_by[one.pad]) then
            one.ready = false
        end
    elseif held ~= true then
        if one.ready and one.since ~= nil and now - one.since < HOLD then
            pressed, by_pad = true, true
        end
        one.since, one.ready = nil, true
    end
    return pressed
end
-- The button that sets a destination, on a marker of ours: A, Enter, or a click that isn't a drag. What the card shows then is what is meant.
local GOAL_PAD, MOUSE, ENTER, CLICK = 0x40, 1, 13, 0.5
local goal_was, click_was, click_at, click_on = true, true, 0, 0
local function goal_press(now, with, p)
    if with.way == nil then
        return
    end
    local mouse = vise.input.is_down(MOUSE)
    local down = not mouse and (pad_down(GOAL_PAD) or vise.input.is_down(ENTER))
    local pressed = down and not goal_was
    if mouse and not click_was then
        click_at, click_on = now, V.pick
    elseif not mouse and click_was and click_on ~= 0 then
        pressed = pressed or now - click_at < CLICK and click_on == V.pick
        click_on = 0
    end
    goal_was, click_was = down or mouse, mouse
    if pressed and p ~= nil and p.spot ~= nil and p.id == V.pick then
        local base = p.group ~= nil and p.group.base or p
        with.way.pick(p.id, p.spot, base.spot, base.x, base.y)
    end
end
-- The destination has a marker of its own, and it lies over ours: the game selects that one then. Ours counts all the same, or its place alone if
-- none of ours stands there.
local goal_pin, goal_told = nil, false
local function under_goal(with)
    if with.way == nil or V.pick == 0 then
        return nil
    end
    local x, y = VIEW.marker(V.pick)
    if x == nil then
        return nil
    end
    local id = with.split ~= nil and with.split.on() and with.split.goal_id() or nil
    local p = id ~= nil and (with.at or with.pins.at)(id) or nil
    if not p or math.abs(p.x - x) > 5 or math.abs(p.y - y) > 5 then
        for i = 1, with.pins.n do -- the marker in the middle of a circle
            local dx, dy = buffer.readf32(with.pins.xy, i * 8 - 8) - x, buffer.readf32(with.pins.xy, i * 8 - 4) - y
            local one = dx * dx + dy * dy < 25 and with.pins.at(with.pins.id(i)) or nil
            if one and one.circle ~= nil then
                return one
            end
        end
        local o = with.way.at(x, y)
        if o == nil then
            return nil
        end
        if goal_pin == nil or goal_pin.id ~= V.pick or goal_pin.spot ~= o.spot then
            goal_pin = { id = V.pick, spot = o.spot, cat = o.spot.cat, name = o.spot.name, x = o.x, y = o.y, words = " " }
        end
        p = goal_pin
    end
    if not goal_told then
        goal_told = true
        log("the destination lies on one of ours: its card shows")
    end
    return p
end
local function frame(with)
    if hover.base == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w < 100 or h < 100 then
        return
    end
    local v = look(w, h)
    if v == nil then
        over, card, asking, by_pad, jump, group = nil, nil, nil, nil, nil, nil
        seat, last = nil, nil
        told_flips = 0
        unpress()
        hover.open = false
        lite = nil
        ring_last = {}
        kept = {} -- by the next time the map opens, distances and counts are others
        was_shut = true
        mark_was, jump_was = true, true
        tele_since, tele_ready = nil, false
        icons(true, with) -- the minimap keeps them
        quiet(NONE, with)
        icons_was, icons_pad_was = true, true
        pad_since, pad_ready = nil, false
        key_was = true -- a key that is still down when the map opens does nothing
        bits_was, under_id = nil, 0
        goal_was, click_was, click_on = true, true, 0
        return
    end
    hover.open = true
    if with.split ~= nil then
        with.split.heard()
    end
    local now = vise.perf.now_ms() / 1000
    local k = h / 1080
    device(now, with)
    local key = (with.keys or with.set).hover_key
    local down = key ~= nil and key ~= "off" and vise.input.is_down(key)
    local pad = pad_press(now, with)
    if pad ~= nil then
        by_pad = true
    elseif down and not key_was then
        by_pad = false
    end
    if down and not key_was or pad == "long" then
        with.set.hover = not with.set.hover
        hover.dirty = true -- saved on the next tick
        told_at, stay, told = now, 0, L(with, with.set.hover and "Marker cards on" or "Marker cards off")
    end
    key_was = down
    local other = (with.keys or with.set).icons_key
    down = other ~= nil and other ~= "off" and vise.input.is_down(other)
    local by_button = pad_held("icons_pad", with) == true
    local switched = down and not icons_was or by_button and not icons_pad_was
    if by_button and not icons_pad_was then
        by_pad = true
        say_once("the controller's button for the lists on the open map", "seen")
    end
    icons_was, icons_pad_was = down, by_button
    if switched then
        with.set.icons = with.set.icons == false
        hover.dirty = true
    end
    icons(with.set.icons ~= false, with)
    if was_shut then
        was_shut = false
        if with.set.icons == false and not switched and other ~= nil then -- off since last time: that is easy to forget
            told_at, stay = now, 4
            local named = with.icons_name ~= nil and with.icons_name() or nil
            other = named or with.key_name ~= nil and other ~= "off" and with.key_name("icons_key") or other
            told = other ~= "off" and string.format(L(with, "Markers are off. Press %s to show them"), other) or L(with, "Markers are off in the mod's settings")
        end
    end
    if switched then
        told_at, stay, told = now, 0, L(with, hover.later and (with.set.icons and "Markers on once you close the map" or "Markers off once you close the map") or with.set.icons and "Markers on" or "Markers off")
    end
    if now - told_at < 1.5 + stay then
        local text = told
        local ui_w = vise.ui.measure_text_px(text, 20 * k, 1)
        vise.ui.draw_rect((w - ui_w) / 2 - 18 * k, h - 96 * k, ui_w + 36 * k, 40 * k, 0.09, 0.09, 0.14, 0.95, 8 * k)
        vise.ui.draw_text_px(w / 2, h - 87 * k, text, 20 * k, 1, 1, 1, 1, 1, 1)
    end
    local far = nil -- no tick comes while the map is open: what is not there yet waits until it closes
    if with.loading ~= nil and now - told_at >= 1.5 + stay then
        far = with.loading()
    end
    if far ~= nil and far < 100 then
        local text = string.format(L(with, "Still loading: %d%%. Close the map and the rest of the markers will follow."), far)
        local ui_w = vise.ui.measure_text_px(text, 20 * k, 1)
        vise.ui.draw_rect((w - ui_w) / 2 - 18 * k, h - 96 * k, ui_w + 36 * k, 40 * k, 0.09, 0.09, 0.14, 0.95, 8 * k)
        vise.ui.draw_text_px(w / 2, h - 87 * k, text, 20 * k, 1, 1, 1, 1, 1, 1)
    end
    local missing = far == nil and with.split ~= nil and with.split.on() and not hover.hidden and with.split.missing() or 0
    if missing > 0 and now - told_at >= 1.5 + stay then
        local text = string.format(L(with, "Not enough markers: %d entries in view are missing. Zoom in to see them."), missing)
        local ui_w = vise.ui.measure_text_px(text, 20 * k, 1)
        vise.ui.draw_rect((w - ui_w) / 2 - 18 * k, h - 96 * k, ui_w + 36 * k, 40 * k, 0.09, 0.09, 0.14, 0.95, 8 * k)
        vise.ui.draw_text_px(w / 2, h - 87 * k, text, 20 * k, 1, 1, 1, 1, 1, 1)
    end
    if not with.set.hover or hover.hidden then
        over, card, asking, jump = nil, nil, nil, nil
        seat, last = nil, nil
        mark_was, jump_was = true, true
        tele_since, tele_ready = nil, false
        unpress()
        goal_press(now, with, not hover.hidden and hover.sees and V.pick ~= nil and (with.at or with.pins.at)(V.pick) or nil)
        quiet(NONE, with)
        if with.split ~= nil and with.split.on() then
            with.split.name(hover.sees and not hover.hidden and V.pick or nil)
        end
        return
    end
    names_near(v, with.pins, w, h)
    local p = hover.sees and V.pick ~= nil and (with.at or with.pins.at)(V.pick) or nil
    if with.split ~= nil and with.split.on() then
        with.split.name(nil) -- the card says it
    end
    if p ~= nil and p.words ~= nil then
        names[p.words] = true
    end
    local at_goal = p == nil and hover.sees and V.pick ~= nil and under_goal(with) or nil
    p = p or at_goal or hover.sees and under_player(with) or nil
    if last ~= nil and last.words ~= nil then
        names[last.words] = true -- the box may still be there
    end
    quiet(names, with) -- a marker of ours always gets a card, or two lines, so its name is never missing
    p = member(p, with)
    if short_press(now, with, flip) and p ~= nil and p.group ~= nil then
        go_on(false, with)
        p = current(with)
        if with.way ~= nil then
            with.way.turn(p.id, p.spot, p.group.base.spot, p.group.base.x, p.group.base.y, at_goal ~= nil)
        end
    end
    if short_press(now, with, codes) and p ~= nil and p.spot ~= nil and p.spot.code ~= nil and with.revealed ~= nil then
        with.revealed[p.spot.id] = not with.revealed[p.spot.id] or nil
    end
    goal_press(now, with, p)
    local tick = (with.keys or with.set).mark_key
    down = tick ~= nil and tick ~= "off" and vise.input.is_down(tick)
    local pressed = down and not mark_was or pad == "short"
    if down and not mark_was then
        by_pad = false
    end
    mark_was = down
    local jump_key = (with.keys or with.set).tele_key
    local jump_pad = tele_press(now, with, p ~= nil and over == p and jump == p)
    down = jump_key ~= nil and jump_key ~= "off" and vise.input.is_down(jump_key)
    local go = (down and not jump_was or jump_pad) and p ~= nil and p.circle == nil and can_jump(with, p.spot)
    if go then
        by_pad = jump_pad
        if told_jumps < 12 then
            told_jumps = told_jumps + 1
            log(string.format("teleport on the map: %s, %s", jump_pad and "button" or "key", hover.to == p.spot and "taken back" or jump == p and over == p and "yes" or "asks"))
        end
    end
    jump_was = down
    if over ~= p then
        asking, jump = nil, nil -- off the icon: no
    elseif go then
        asking = nil
        if hover.to == p.spot then
            hover.to = nil -- once more: rather not
        elseif jump == p then
            jump, hover.to = nil, p.spot
        else
            jump = p
        end
    elseif pressed and p ~= nil and ring_of(p, with) ~= nil then
        hover.off[ring_of(p, with)] = not hover.off[ring_of(p, with)] or nil -- once more: rather not
    elseif pressed and p ~= nil and p.spot ~= nil and with.mark ~= nil and with.mark(p.spot) ~= "auto" and with.mark(p.spot) ~= "none" then
        if asking == p then
            asking = nil
            local on = not with.found[p.spot[1] or p.spot.id]
            with.tick(p.spot, on)
            kept = {} -- the counts on them are old now
            if on and p.group ~= nil then
                go_on(true, with)
                p = current(with)
            end
        else
            asking, jump = p, nil
        end
    elseif pressed and p ~= nil and p.spot ~= nil and with.mark ~= nil and with.mark(p.spot) == "auto" then
        told_at, stay, told = now, 0, L(with, "Marked automatically")
    end
    if p == nil then
        over, card = nil, nil
        linger(now, v, w, h, with)
        seat = V.pick ~= 0 and seat or nil
        return
    end
    if over ~= p then
        over = p
        if shown < 12 then
            shown = shown + 1
            log(string.format("card %.0f: %s, cursor %.3f %.3f", shown, tostring(p.name), v.x, v.y))
        end
    end
    local size = k * (tonumber(with.set.scale) or 100) / 100
    card = card_for(p, size, with, v.x * w, v.y * h) or lite_for(p, size, with)
    sit(now, v, w, h, p)
    local x, y = icon_at(v, w, h, seat)
    if x == nil then
        x, y = v.x * w, v.y * h
    end
    if box_of(seat, x, y, w, h, with) == false and seat.box == nil and now - seat.since < COMES then
        last = nil
        return -- the box comes in a moment, and says on which side
    end
    draw(card, seat, x, y, w, h, with)
    last = last or {}
    last.card, last.seat, last.words, last.at = card, seat, p.words, now
end
function hover.frame(with)
    if with.split ~= nil then
        with.split.frame(true)
        frame(with)
        with.split.frame(false)
    else
        frame(with)
    end
end

return hover
