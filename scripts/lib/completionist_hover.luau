-- The card of the icon under the map's cursor: picture, name, clue. Added to CompletionistVI for Leonida Collectibles.
-- The game holds every script while its map is open, so all of this runs in VISE's drawing callback, without natives.
-- It only reads the game's memory. How the map's camera and cursor are read: Leonida-Map-Tracker (MIT), native_map_cam.cpp.
-- Written in the part of Luau that plain Lua shares, so tests/run_tests.py can run it without the game.

local CARDS = { require("completionist_cards3"), require("completionist_cards1"), require("completionist_cards2") } -- 3 has the newer ones

local OWN = require("completionist_pictures") -- the game's own pictures: spot -> file, width, height

local hover = { base = nil, sees = false, checked = false, dirty = false, hidden = false, later = false }

-- Build 1.0.2.1. Offsets in the game image and in its map objects.
local MAP_MANAGER, EVENT_HUB, CHECK_AT = 0x74FC260, 0x7F00518, 0x22DA8C0
local CHECK = { 0x56, 0x48, 0x83, 0xEC, 0x30, 0x48, 0x89, 0xCE }
local CHANNEL = 0x23
local MARKERS, MARKERS_CODE = 0x999ABD0, 0xC1A840 -- the game's markers, and the code that gets them
local MARKERS_CHECK = { 0x48, 0x8B, 0x05, 0x89, 0x03, 0xD8, 0x08, 0xC3 }
local SELECTED = 0x650 -- in there: the marker the map's cursor has snapped onto, 0 for none. The game shows its name then
local NEAR = 160 -- pixels on a screen 1080 high: names this close to the cursor are blank before it snaps onto them
local MOST_PICTURES = 700 -- VISE's overlay keeps each picture it has drawn, and has 1,024 places for everybody

local function log(text)
    vise.log("completionist: hover: " .. text)
end
local said = {}
local function say_once(what, why)
    if not said[what] then
        said[what] = true
        log(what .. ": " .. tostring(why))
    end
end

-- Reading ---------------------------------------------------------------------------------

local function read(at, size)
    return vise.memory.read(at, size)
end
local function pointer_in(b, at)
    if b == nil then
        return nil
    end
    local p = buffer.readu32(b, at) + buffer.readu32(b, at + 4) * 4294967296
    if p < 65536 or p >= 140737488355328 or p % 4 ~= 0 then
        return nil
    end
    return p
end
local function pointer(at)
    return pointer_in(read(at, 8), 0)
end
local function byte(at)
    local b = read(at, 1)
    return b ~= nil and buffer.readu8(b, 0) or nil
end

-- On the tick, where natives work: where the game is, and that it is the build we know.
function hover.find_game()
    if hover.checked then
        return
    end
    local ok, base = pcall(vise.native.call, "VISE::_GAME_IMAGE_BASE", "->u64")
    base = ok and tonumber(base) or nil
    if base == nil or base == 0 then
        say_once("waiting for the game's address", base)
        return
    end
    hover.checked = true
    local b = read(base + CHECK_AT, 8)
    for i = 1, 8 do
        if b == nil or buffer.readu8(b, i - 1) ~= CHECK[i] then
            log("this is not the game build it knows: no cards on the map")
            return
        end
    end
    hover.base = base -- the keys on the map work from here on, whatever comes next
    b = read(base + MARKERS_CODE, 8)
    for i = 1, 8 do
        if b == nil or buffer.readu8(b, i - 1) ~= MARKERS_CHECK[i] then
            log("it can not tell which marker is selected: no cards on the map, only its keys")
            return
        end
    end
    hover.sees = true
    log("ready")
end

-- The map's camera while the map is open, or nil.
local function find_camera()
    local hub = pointer(hover.base + EVENT_HUB)
    if hub == nil then
        return nil
    end
    local h = read(hub + 0x20, 12)
    local buckets = pointer_in(h, 0)
    local count = h ~= nil and buffer.readu32(h, 8) or 0
    if buckets == nil or count == 0 or count > 65536 then
        return nil
    end
    local entry, list = pointer(buckets + CHANNEL % count * 8), nil
    for _ = 1, 32 do
        local e = entry ~= nil and read(entry, 0x30) or nil
        if e == nil then
            return nil
        end
        if buffer.readu32(e, 0) == CHANNEL then
            list = pointer_in(e, 8)
            break
        end
        entry = pointer_in(e, 0x28)
    end
    for _ = 1, 16 do
        if list == nil then
            return nil
        end
        local cam = list - 0x2B0
        local c = cam % 16 == 0 and read(cam, 0x320) or nil
        if c ~= nil and pointer_in(c, 0) ~= nil and buffer.readu32(c, 0x148) % 2048 < 1024
            and buffer.readu8(c, 0x153) == 1 and buffer.readu8(c, 0x155) == 1 then
            local view = pointer_in(c, 0x1C0)
            if view ~= nil and byte(view + 0x1ABF4) == 1 then
                return c, view
            end
        end
        list = pointer(list + 0x10)
    end
    return nil
end

-- 4 columns of 4, as the game keeps them.
local function matrix(b, at)
    local m = {}
    for i = 0, 15 do
        m[i + 1] = buffer.readf32(b, at + i * 4)
    end
    return m
end
local function times(a, b)
    local r = {}
    for c = 0, 3 do
        for i = 1, 4 do
            r[c * 4 + i] = a[i] * b[c * 4 + 1] + a[4 + i] * b[c * 4 + 2] + a[8 + i] * b[c * 4 + 3] + a[12 + i] * b[c * 4 + 4]
        end
    end
    return r
end

local function project(v, x, y, up)
    local m, z = v.m, v.z + (up or 0)
    local w = m[4] * x + m[8] * y + m[12] * z + m[16]
    if not (w > 0.0001) then
        return nil
    end
    return (m[1] * x + m[5] * y + m[9] * z + m[13]) / w / v.w, (m[2] * x + m[6] * y + m[10] * z + m[14]) / w / v.h
end

-- The open map: its projection, and where its cursor is (0 to 1 over the screen).
local function look(screen_w, screen_h)
    local manager = pointer(hover.base + MAP_MANAGER)
    if manager == nil or byte(manager + 0x40D) ~= 1 then
        return nil
    end
    local cam, view = find_camera()
    if cam == nil then
        return nil
    end
    local size, port, aim = read(view + 0x19A44, 28), read(view + 0x1A4E0, 0x240), read(manager + 0x430, 8)
    if size == nil or port == nil or aim == nil then
        return nil
    end
    local v = { w = buffer.readf32(size, 0), h = buffer.readf32(size, 4), z = buffer.readf32(cam, 0x308) }
    if not (v.w >= 100 and v.w <= 16384 and v.h >= 100 and v.h <= 16384) then
        return nil
    end
    v.m = times(matrix(port, 0x200), times(times(matrix(port, 0x80), matrix(port, 0x40)), matrix(port, 0)))
    local cx, cy = buffer.readf32(size, 20) / v.w, buffer.readf32(size, 24) / v.h
    -- The camera's centre is the middle of the screen: when it is not, the map was projected for another size.
    local mx, my = project(v, buffer.readf32(cam, 0x300), buffer.readf32(cam, 0x304))
    if mx == nil then
        return nil
    end
    local pw, ph = mx * 2 * v.w, my * 2 * v.h
    if math.abs(pw - v.w) > 8 or math.abs(ph - v.h) > 8 then
        for _, s in ipairs({ { screen_w, screen_h }, { 3840, 2160 }, { 2560, 1440 }, { 1920, 1080 }, { 1664, 936 }, { 1280, 720 } }) do
            if math.abs(pw - s[1]) <= 8 and math.abs(ph - s[2]) <= 8 then
                v.w, v.h = s[1], s[2]
                break
            end
        end
    end
    -- With a controller the cursor stays in the middle, and what the map moves to is under it.
    local steered = (cx ~= 0 or cy ~= 0) and cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1
        and (math.abs(cx - 0.5) >= 0.002 or math.abs(cy - 0.5) >= 0.002)
    if steered then
        v.x, v.y = cx, cy
    else
        v.x, v.y = project(v, buffer.readf32(aim, 0), buffer.readf32(aim, 4))
        if v.x == nil then
            v.x, v.y = 0.5, 0.5
        end
    end
    if not said.open then
        said.open = true
        log(string.format("the map is open: view %.0f x %.0f, screen %.0f x %.0f, middle %.3f %.3f, cursor %.3f %.3f, aim %.3f %.3f",
            v.w, v.h, screen_w, screen_h, mx, my, cx, cy, v.x, v.y))
    end
    if steered and not said.steered then
        said.steered = true
        log(string.format("the map's cursor is moved: %.3f %.3f", cx, cy))
    end
    return v
end

-- The marker the game has selected: 0 for none.
local function selected()
    local markers = hover.sees and pointer(hover.base + MARKERS) or nil
    local b = markers ~= nil and read(markers + SELECTED, 4) or nil
    return b ~= nil and buffer.readu32(b, 0) or 0
end

-- The controller. VISE only looks at it while scripts run, and the game's own named controls stand still on the open map,
-- so this is the game's first look at the controller: one bit a button, 0x10 for the upper one (Y, triangle).
local BUTTON_BITS, UPPER = 0x9AB1D10, 0x10
local function pad_down()
    local b = read(hover.base + BUTTON_BITS, 4)
    return b ~= nil and math.floor(buffer.readu32(b, 0) / UPPER) % 2 == 1
end

-- A short press of Y ticks, a long one turns the cards on and off. "short", "long" or nil.
local HOLD = 0.6
local pad_since, pad_ready = nil, false
local function pad_press(now, with)
    if with.set.map_pad == false then
        return nil
    end
    if not pad_down() then
        local short = pad_since ~= nil and now - pad_since < HOLD
        pad_since, pad_ready = nil, true
        return short and "short" or nil
    end
    if not pad_ready then
        return nil -- it was down when the map opened, or was a long press already
    end
    if pad_since == nil then
        pad_since = now
        say_once("the controller's Y on the open map", "seen")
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
    local names, x, y, near = {}, v.x * w, v.y * h, NEAR * k
    for _, p in pairs(pins) do
        local ax, ay = project(v, p.x, p.y, -DOWN)
        if p.words ~= nil and ax ~= nil and math.abs(ax * w - x) < 500 * k and math.abs(ay * h - y) < 500 * k then
            local bx, by = project(v, p.x, p.y, UP)
            if bx ~= nil then
                ax, ay, bx, by = ax * w, ay * h, bx * w, by * h - LIFT * k
                local dx, dy = bx - ax, by - ay
                local long = dx * dx + dy * dy
                local u = long > 0.001 and ((x - ax) * dx + (y - ay) * dy) / long or 0
                u = math.max(0, math.min(1, u))
                if (x - ax - u * dx) ^ 2 + (y - ay - u * dy) ^ 2 < near * near then
                    names[p.words] = true
                end
            end
        end
    end
    return names
end

-- The card ----------------------------------------------------------------------------------

function hover.about(id)
    for _, part in ipairs(CARDS) do
        local c = part[id]
        if c ~= nil then
            return OWN[id], string.sub(c, 2)
        end
    end
    return OWN[id], ""
end

local W, PAD, PIC_H = 460, 16, 300 -- on a screen 1080 high; no picture is higher than PIC_H
local card = nil -- { pin, k, lines, high, picture, foot, asks }
local asking = nil -- the pin whose tick waits for a second press
local over, shown = nil, 0
local pictures, drawn, tries = 0, {}, {}

local function wrap(text, size, wide)
    local out, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        local try = line == "" and word or line .. " " .. word
        if line ~= "" and vise.ui.measure_text_px(try, size, 0) > wide then
            table.insert(out, line)
            line = word
        else
            line = try
        end
    end
    if line ~= "" then
        table.insert(out, line)
    end
    return out
end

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
    return "Also here: " .. table.concat(names, ", ") .. (more > 0 and " and " .. tostring(more) .. " more" or "")
end

local function make(p, k, with)
    local s = p.spot
    local has, clue = false, ""
    if s ~= nil then
        has, clue = hover.about(s.id)
    end
    local list = with.L(p.cat.name)
    local found = s ~= nil and with.found[s.id] == true
    local under = found and list .. "  -  " .. with.L("Found") or list
    if s ~= nil and with.where ~= nil then
        local far = with.where(s)
        if far ~= "" then
            under = under .. "  -  " .. far
        end
    end
    local c = { pin = p, k = k, name = p.name, under = under, found = found, lines = {}, picture = nil,
        edge = with.colour ~= nil and with.colour(p.cat.id) or { 255, 120, 209 } }
    local texts = { clue }
    if s ~= nil and s.shop then -- a store: what each of the two has of what it sells
        texts = s.card
    elseif s ~= nil and s.note ~= nil and string.find(clue, s.note, 1, true) == nil and with.vague(s) == false then
        table.insert(texts, with.L(s.note))
    end
    if s ~= nil and s.left ~= nil then
        table.insert(texts, with.L(s.left))
    end
    if s ~= nil and s.code ~= nil then
        table.insert(texts, "The menu can show its code.")
    end
    if p.cat.areas == true then
        local others = also(p, with.pins)
        if others ~= nil then
            table.insert(texts, others)
        end
    end
    for _, text in ipairs(texts) do
        for _, line in ipairs(wrap(text, 18 * k, (W - PAD * 2) * k)) do
            table.insert(c.lines, line)
        end
    end
    for i = #c.lines, 13, -1 do
        c.lines[i] = nil
        c.lines[12] = "..."
    end
    if has then
        local name, pw, ph = string.match(has, "^(%S+) (%d+) (%d+)$")
        local file = "completionist_game/" .. name .. ".jpg"
        pw, ph = tonumber(pw), tonumber(ph)
        local fit = math.min((W - PAD * 2) / pw, PIC_H / ph)
        c.pic_w, c.pic_h = pw * fit, ph * fit
        if (tries[file] or 0) > 60 then
            c.picture = nil -- it does not load: text only
        elseif drawn[file] or pictures < MOST_PICTURES then
            c.picture = file
        else
            say_once("no more new pictures until the game restarts", pictures)
        end
    end
    -- The foot: what the key does here.
    local tick = with.set.mark_key
    local pads = with.set.map_pad ~= false
    if tick == nil or tick == "off" then
        tick = pads and "Y" or nil
    elseif pads and tick ~= "Y" then
        tick = tick .. " / Y"
    end
    if s ~= nil and with.mark ~= nil and tick ~= nil then
        local how = with.mark(s)
        if s.shop then
            c.foot = found and "Lucia and Jason own it all" or nil
        elseif how == "auto" then
            c.foot = found and "The game ticked this one itself" or "The game ticks this one itself"
        elseif asking == p then
            c.foot, c.asks = tick .. (found and "  again: yes, take the tick away" or "  again: yes, I found it"), true
        else
            c.foot = tick .. (found and "  Take the tick away" or "  Tick as found")
        end
    end
    c.high = PAD + 30 + 24 + #c.lines * 23 + (#c.lines > 0 and 8 or 0) + (c.foot ~= nil and 34 or 0) + PAD
    return c
end

-- The card only gets room for a picture that is there: asked with one pixel nobody can see first.
local function there(c, x, y)
    if c.picture == nil then
        return false
    elseif not drawn[c.picture] then
        if vise.ui.draw_image(c.picture, x, y, 1, 1, 1, 1, 1, 0.01) ~= true then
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

local function draw(c, x, y, w, h)
    local ui, k = vise.ui, c.k
    local pic = there(c, x, y)
    local wide, high = W * k, (c.high + (pic and c.pic_h + 12 or 0)) * k
    -- Beside the icon, on the side with more room, so that the map around it stays free.
    local left = x + 48 * k
    if left + wide > w - 24 * k then
        left = x - 48 * k - wide
    end
    local top = math.max(100 * k, math.min(y - high / 2, h - high - 24 * k))
    ui.draw_rect(left, top, wide, high, 0.09, 0.09, 0.14, 1, 8 * k)
    ui.draw_rect(left, top + 8 * k, 4 * k, high - 16 * k, c.edge[1] / 255, c.edge[2] / 255, c.edge[3] / 255, 1)
    local at = top + PAD * k
    if pic then
        ui.draw_image(c.picture, left + (W - c.pic_w) / 2 * k, at, c.pic_w * k, c.pic_h * k, 1, 1, 1, 1)
        at = at + (c.pic_h + 12) * k
    end
    ui.push_clip_rect(left, top, wide - 8 * k, high)
    ui.draw_text_px(left + PAD * k, at, c.name, 23 * k, 1, 1, 1, 1, 2)
    ui.draw_text_px(left + PAD * k, at + 30 * k, c.under, 16 * k, c.found and 0.55 or 1, c.found and 0.9 or 0.6, c.found and 0.6 or 0.86, 1)
    at = at + 62 * k
    for _, line in ipairs(c.lines) do
        ui.draw_text_px(left + PAD * k, at, line, 18 * k, 0.9, 0.9, 0.93, 1)
        at = at + 23 * k
    end
    if c.foot ~= nil then
        at = top + high - 42 * k
        if c.asks then
            ui.draw_rect(left + 12 * k, at - 4 * k, wide - 28 * k, 30 * k, c.edge[1] / 255, c.edge[2] / 255, c.edge[3] / 255, 1, 6 * k)
            ui.draw_text_px(left + 22 * k, at, c.foot, 18 * k, 0.09, 0.09, 0.14, 1, 1)
        else
            ui.draw_text_px(left + PAD * k, at, c.foot, 17 * k, 0.7, 0.7, 0.76, 1, 1)
        end
    end
    ui.pop_clip_rect()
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

-- Every drawn frame. with: set, found, pins, L, where, vague, show, quiet, colour.
local was_shut, stay = true, 0
local key_was, told_at, icons_was, mark_was, told = false, -10, false, false, ""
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
        over, card, asking = nil, nil, nil
        was_shut = true
        mark_was = true
        icons(true, with) -- the minimap keeps them
        quiet({}, with)
        icons_was = true
        pad_since, pad_ready = nil, false
        key_was = true -- a key that is still down when the map opens does nothing
        return
    end
    local now = vise.perf.now_ms() / 1000
    local k = h / 1080
    local key = with.set.hover_key
    local down = key ~= nil and key ~= "off" and vise.input.is_down(key)
    local pad = pad_press(now, with)
    if down and not key_was or pad == "long" then
        with.set.hover = not with.set.hover
        hover.dirty = true -- saved on the next tick
        told_at, stay, told = now, 0, with.set.hover and "Hover cards on" or "Hover cards off"
    end
    key_was = down
    local other = with.set.icons_key
    down = other ~= nil and other ~= "off" and vise.input.is_down(other)
    local switched = down and not icons_was
    icons_was = down
    if switched then
        with.set.icons = with.set.icons == false
        hover.dirty = true
    end
    icons(with.set.icons ~= false, with)
    if was_shut then
        was_shut = false
        if with.set.icons == false and not switched and other ~= nil then -- off since last time: that is easy to forget
            told_at, stay = now, 4
            told = other ~= "off" and "Collectibles are off. Press " .. other .. " to show them" or "Collectibles are off in the mod's settings"
        end
    end
    if switched then
        told_at, stay, told = now, 0, (with.set.icons and "Collectibles on" or "Collectibles off") .. (hover.later and " once you close the map" or "")
    end
    if now - told_at < 1.5 + stay then
        local text = told
        local ui_w = vise.ui.measure_text_px(text, 20 * k, 1)
        vise.ui.draw_rect((w - ui_w) / 2 - 18 * k, h - 96 * k, ui_w + 36 * k, 40 * k, 0.09, 0.09, 0.14, 0.95, 8 * k)
        vise.ui.draw_text_px(w / 2, h - 87 * k, text, 20 * k, 1, 1, 1, 1, 1, 1)
    end
    if not with.set.hover or hover.hidden then
        over, card, asking = nil, nil, nil
        mark_was = true
        quiet({}, with)
        return
    end
    local names = names_near(v, with.pins, w, h)
    local p = with.pins[selected()]
    if p ~= nil and p.words ~= nil then
        names[p.words] = true
    end
    quiet(names, with)
    local tick = with.set.mark_key
    down = tick ~= nil and tick ~= "off" and vise.input.is_down(tick)
    local pressed = down and not mark_was or pad == "short"
    mark_was = down
    if over ~= p then
        asking = nil -- off the icon: no
    elseif pressed and p ~= nil and p.spot ~= nil and with.mark ~= nil and with.mark(p.spot) ~= "auto" then
        if asking == p then
            asking = nil
            with.tick(p.spot, not with.found[p.spot.id])
        else
            asking = p
        end
        card = nil -- made again below, with the new words
    end
    if p == nil then
        over, card = nil, nil
        return
    end
    if over ~= p then
        over, card = p, nil
        if shown < 12 then
            shown = shown + 1
            log(string.format("card %.0f: %s, cursor %.3f %.3f", shown, tostring(p.name), v.x, v.y))
        end
    end
    if card == nil then
        card = make(p, k, with)
    end
    draw(card, v.x * w, v.y * h, w, h)
end

return hover
