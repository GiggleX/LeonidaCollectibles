-- The card of the icon under the map's cursor: picture, name, clue. Added to CompletionistVI for Leonida Collectibles.
-- The game holds every script while its map is open, so all of this runs in VISE's drawing callback, without natives.
-- Written in the part of Luau that plain Lua shares, so tests/run_tests.py can run it without the game.


local VIEW = require("leonidacollectibles_mapview")
local LOOK = require("leonidacollectibles_mapcard")
local TEXTS = require("leonidacollectibles_texts")
local LAYER = require("leonidacollectibles_layer")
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
        if helped ~= here then
            log(here and "the map is read by leonidacollectibles_map" or "leonidacollectibles_map stopped: the map is read here")
        end
        helped, V.open = here, 0
    end)
end

-- On the tick, where natives work: where the game is, and that it is the build we know.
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
    return V.open == 1 and V or nil
end

-- The marker the game has selected: 0 for none.
-- The controller's buttons as the game sees them: one bit a button.
local BITS = { Y = 0x10, X = 0x80, LS = 0x200, RS = 0x400 } -- seen in the game. The others: what VISE says
local function pad_down(bit)
    return math.floor(V.buttons / bit) % 2 == 1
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
        if not (BITS[name] ~= nil and pad_down(BITS[name]) or BITS[name] == nil and with.pad_down ~= nil and with.pad_down(name)) then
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
    for _, p in pairs(pins) do
        local px, py = p.x, p.y
        local deep = wx * px + wy * py + w0
        local ax = xx * px + xy * py + x0
        if deep > 0.0001 and ax > left * deep and ax < right * deep then
            local ay = yx * px + yy * py + y0
            local bx, by = nil, nil
            if ay > top * deep and ay < low * deep and p.words ~= nil then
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
                    names[p.words] = true
                end
            end
        end
    end
end

-- The card ----------------------------------------------------------------------------------

function hover.about(id)
    return own(id), TEXTS.get("clue", (string.gsub(id, "^vault%-", "r-"))) or ""
end

local card = nil -- { pin, k, asks, pad, ready, look }
local kept = {} -- the last few cards, finished: back on an icon, nothing is made again
local MOST_KEPT = 4
local asking = nil -- the pin whose tick waits for a second press
local by_pad = nil -- what was pressed last on the open map: the controller or not. nil: what the menu knew before
local over, shown = nil, 0
local pictures, drawn, tries = 0, {}, {}

-- Animals share their places: the others that live where this one does.
local function also(p, pins)
    local names, more, seen = {}, 0, { [p.name] = true }
    for _, o in pairs(pins) do
        if not seen[o.name] and o.cat == p.cat and math.abs(o.x - p.x) < 40 and math.abs(o.y - p.y) < 40 then
            seen[o.name] = true
            if #names < 8 then
                table.insert(names, o.name)
            else
                more = more + 1
            end
        end
    end
    if #names == 0 then
        return nil
    end
    return names, more
end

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

-- One of the two in a clothing store.
local function wardrobe(info, with)
    local one = { name = info.name, count = (info.known and not info.gap and info.have or "?") .. "/" .. info.all, part = 0 }
    if info.gap then
        one.count, one.state = "?", L(with, "Could not be read")
    elseif info.all == 0 then
        one.count, one.state = "0/0", L(with, "Nothing here")
    elseif not info.known and info.early then
        one.state = L(with, "From chapter 2 on")
    elseif not info.known then
        one.state = string.format(L(with, "Play as %s once"), info.name)
    else
        one.part = info.have / info.all
        if info.have >= info.all then
            one.state, one.full = L(with, "Has it all"), true
        elseif #info.names > 0 then
            one.names = info.names
        else
            one.kinds = {}
            local rest = 0
            for i, kind in ipairs(info.kinds) do
                if i <= 4 or #info.kinds == 5 then
                    table.insert(one.kinds, { name = L(with, kind.name), icon = kind.icon, n = kind.n })
                else
                    rest = rest + kind.n
                end
            end
            if rest > 0 then
                table.insert(one.kinds, { name = L(with, "Other kinds"), n = rest })
            end
        end
    end
    return one
end

-- The key that ticks: its name, and whether it is the controller's. The one of what was pressed last, if it has one.
local function tick_key(with, pad)
    local key = (with.keys or with.set).mark_key
    key = key ~= "off" and key or nil
    if pad_held("map_pad", with) ~= nil and with.button ~= nil and (pad or key == nil) then
        return "Y", true
    end
    return key ~= nil and with.key_name ~= nil and with.key_name("mark_key") or key, false
end

-- The teleport of the card: only while it is turned on, and for a place that is known.
local jump = nil -- the icon it was asked for
local function can_jump(with, s)
    return with.set.teleport == true and s ~= nil and s.nowhere ~= true and s.mission == nil and type(s.x) == "number"
end
local function more(with, p, pad)
    if not can_jump(with, p.spot) then
        return nil
    end
    local key = (with.keys or with.set).tele_key
    local by = pad_held("tele_pad", with) ~= nil and with.button ~= nil and (pad or key == "off")
    if not by and key == "off" then
        return nil
    end
    return { id = "tele_pad", key = not by and (with.key_name ~= nil and with.key_name("tele_key") or key) or nil, pad = by, text = L(with, "Teleport"), wide = by and with.button_width(30, "tele_pad") or nil }
end

local function make(p, k, with, pad, picture)
    local s = p.spot
    local clue = ""
    if s ~= nil then
        local _, words = hover.about(s.id)
        clue = with.neutral ~= nil and with.neutral(s.id) or with.mask ~= nil and with.mask(words) or words -- no names of hidden missions
    end
    local found = s ~= nil and with.found[s.id] == true
    local under = { L(with, p.cat.name) }
    if found then
        table.insert(under, L(with, "found"))
    end
    local far = s ~= nil and with.where ~= nil and with.where(s) or ""
    if far ~= "" then
        table.insert(under, far)
    end
    local d = { name = p.name, under = table.concat(under, ", "), found = found, icon = p.cat.icon or p.cat.id or "", texts = {}, picture = picture,
        colour = with.colour ~= nil and with.colour(p.cat.id) or { 255, 120, 209 } }
    if s ~= nil and s.shop and with.clothes ~= nil then
        d.missing, d.shop = L(with, "Missing"), { wardrobe(with.clothes(s, "L"), with), wardrobe(with.clothes(s, "J"), with) }
    elseif s ~= nil then
        local whole = clue
        local needs = with.needs ~= nil and with.vague(s) == false and with.needs(s) or nil
        if needs ~= nil then
            d.needs, d.needed, d.open, d.dark, d.rest = needs, L(with, "Needed to complete"), L(with, "Not taken"), L(with, "Not known"), L(with, "and %d more")
            clue = string.gsub(clue, "%s*Robbery: %a+;?", "")
        end
        local facts, rest = nil, clue
        if with.facts ~= nil then
            facts, rest = with.facts(clue)
        end
        for _, f in ipairs(facts or {}) do
            if f[1] == "Security" or f[1] == "Take value" then
                d.facts = d.facts or {}
                table.insert(d.facts, { L(with, f[1]), L(with, f[2]) })
            elseif f[1] ~= "Key valuables" or needs == nil then
                rest = L(with, f[1]) .. ": " .. f[2] .. (rest ~= "" and ". " .. rest or "")
            end
        end
        local function add(text)
            if text ~= nil and text ~= "" then
                table.insert(d.texts, text)
            end
        end
        add(rest)
        if s.note ~= nil and string.find(whole, s.note, 1, true) == nil and with.vague(s) == false then
            add(L(with, s.note))
        end
        add(s.left ~= nil and (needs == nil or #needs.rows == 0) and L(with, s.left) or nil) -- the list of what is needed says more
        add(s.code ~= nil and L(with, "The menu can show its code.") or nil)
        if p.cat.areas == true then
            local others, more = also(p, with.pins)
            if others ~= nil then
                add(string.format(L(with, "Also here: %s"), table.concat(others, ", ")) .. (more > 0 and " +" .. tostring(more) or ""))
            end
        end
        d.bars = with.count ~= nil and with.count(s) or nil
        local how = with.mark ~= nil and with.mark(s) or nil
        local key, on_pad = tick_key(with, pad)
        if how == "none" then
            d.foot = nil -- it counts for nothing: no tick
        elseif with.mark ~= nil and how == "auto" then
            d.foot = nil -- the menu says so once, at its list
        elseif with.mark ~= nil and key ~= nil then
            d.foot = { how = asking == p and "ask" or "hand", key = key, pad = on_pad, id = "map_pad" }
            if asking == p then
                d.foot.text = L(with, found and "Press again: yes, take it away" or "Press again: yes, I found it")
            else
                d.foot.text = L(with, found and "Take the tick away" or "Tick as found")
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
    if card.high > 680 and d.needs ~= nil and #d.texts > 0 then -- what has to be taken matters more than the description
        d.texts = {}
        card = LOOK.make(d, k, with.C())
    end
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
    local asks, ready = asking == p and 1 or jump == p and 2 or p.spot ~= nil and hover.to == p.spot and 3 or 0, picture ~= nil
    for i, c in ipairs(kept) do
        if c.pin == p and c.k == k and c.asks == asks and c.pad == pad and c.ready == ready then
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
    local c = { pin = p, k = k, asks = asks, pad = pad, ready = ready, look = make(p, k, with, pad, picture) }
    hover.made = (hover.made or 0) + 1
    table.insert(kept, c)
    if #kept > MOST_KEPT then
        table.remove(kept, 1)
    end
    return c
end

local function draw(c, x, y, w, h, with)
    local k = c.k
    local wide, high = c.look.wide * k, c.look.high * k
    -- Beside the icon, on the side with more room, so that the map around it stays free.
    local left = x + 48 * k
    if left + wide > w - 24 * k then
        left = x - 48 * k - wide
    end
    left = math.max(8 * k, left)
    local top = math.max(100 * k, math.min(y - high / 2, h - high - 24 * k))
    LOOK.draw(c.look, left, top, with)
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
function hover.icons_on_tick(with)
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
local bits_was, key_at = nil, -1
local function device(now, with)
    if with.any_key ~= nil and with.any_key() then
        key_at, by_pad = now, false
    elseif bits_was ~= nil and V.buttons ~= bits_was and now - key_at > 0.3 then
        by_pad = true
    end
    bits_was = V.buttons
end

-- Every drawn frame. with: set, found, pins, L, where, vague, show, quiet, colour.
local was_shut, stay = true, 0
local icons_pad_was = true
local key_was, told_at, icons_was, mark_was, told = false, -10, false, false, ""
local jump_was = true
function hover.frame(with)
    if hover.base == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w < 100 or h < 100 then
        return
    end
    local v = look(w, h)
    if v == nil then
        over, card, asking, by_pad, jump = nil, nil, nil, nil, nil
        hover.open = false
        kept = {} -- by the next time the map opens, distances and counts are others
        was_shut = true
        mark_was, jump_was = true, true
        icons(true, with) -- the minimap keeps them
        quiet(NONE, with)
        icons_was, icons_pad_was = true, true
        pad_since, pad_ready = nil, false
        key_was = true -- a key that is still down when the map opens does nothing
        bits_was = nil
        return
    end
    hover.open = true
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
        told_at, stay, told = now, 0, L(with, with.set.hover and "Hover cards on" or "Hover cards off")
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
            told = other ~= "off" and string.format(L(with, "Collectibles are off. Press %s to show them"), other) or L(with, "Collectibles are off in the mod's settings")
        end
    end
    if switched then
        told_at, stay, told = now, 0, L(with, hover.later and (with.set.icons and "Collectibles on once you close the map" or "Collectibles off once you close the map") or with.set.icons and "Collectibles on" or "Collectibles off")
    end
    if now - told_at < 1.5 + stay then
        local text = told
        local ui_w = vise.ui.measure_text_px(text, 20 * k, 1)
        vise.ui.draw_rect((w - ui_w) / 2 - 18 * k, h - 96 * k, ui_w + 36 * k, 40 * k, 0.09, 0.09, 0.14, 0.95, 8 * k)
        vise.ui.draw_text_px(w / 2, h - 87 * k, text, 20 * k, 1, 1, 1, 1, 1, 1)
    end
    if not with.set.hover or hover.hidden then
        over, card, asking, jump = nil, nil, nil, nil
        mark_was, jump_was = true, true
        quiet(NONE, with)
        return
    end
    names_near(v, with.pins, w, h)
    local p = with.pins[hover.sees and V.pick or 0]
    if p ~= nil and p.words ~= nil then
        names[p.words] = true
    end
    quiet(names, with)
    local tick = (with.keys or with.set).mark_key
    down = tick ~= nil and tick ~= "off" and vise.input.is_down(tick)
    local pressed = down and not mark_was or pad == "short"
    if down and not mark_was then
        by_pad = false
    end
    mark_was = down
    local jump_key = (with.keys or with.set).tele_key
    local jump_pad = pad_held("tele_pad", with) == true
    down = jump_key ~= nil and jump_key ~= "off" and vise.input.is_down(jump_key)
    local go = (down or jump_pad) and not jump_was and p ~= nil and can_jump(with, p.spot)
    if go then
        by_pad = jump_pad
    end
    jump_was = down or jump_pad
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
    elseif pressed and p ~= nil and p.spot ~= nil and with.mark ~= nil and with.mark(p.spot) ~= "auto" and with.mark(p.spot) ~= "none" then
        if asking == p then
            asking = nil
            with.tick(p.spot, not with.found[p.spot.id])
            kept = {} -- the counts on them are old now
        else
            asking, jump = p, nil
        end
    elseif pressed and p ~= nil and p.spot ~= nil and with.mark ~= nil and with.mark(p.spot) == "auto" then
        told_at, stay, told = now, 0, L(with, "This one ticks itself")
    end
    if p == nil then
        over, card = nil, nil
        return
    end
    if over ~= p then
        over = p
        if shown < 12 then
            shown = shown + 1
            log(string.format("card %.0f: %s, cursor %.3f %.3f", shown, tostring(p.name), v.x, v.y))
        end
    end
    card = card_for(p, k * (tonumber(with.set.scale) or 100) / 100, with, v.x * w, v.y * h)
    if card ~= nil then
        draw(card, v.x * w, v.y * h, w, h, with)
    end
end

return hover
