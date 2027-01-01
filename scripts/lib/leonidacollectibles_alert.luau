--!nonstrict
-- The warning before something can no longer be collected. It stays on the screen until the player closes it, by holding what opens the menu; a short
-- press opens the menu at what the warning is about. It also goes once the menu showed one of its entries and is closed again. What it says comes from leonidacollectibles_missed (missed.alert). Two styles, the player picks one:
-- "detailed", one entry at a time with picture and guide, and "compact", a small strip whose details are in the menu.
-- It rests in missions and cutscenes, and while the menu or the map is open. In plain Lua, for tests/test_alert.py.
local NOTICE, LETTERS = require("leonidacollectibles_notice"), require("leonidacollectibles_letters")
local alert = { may = false, bare = false } -- may: is this a good moment? bare: no picture and no icon can be drawn
local EDGE, PAD, WIDE, SMALL_W = 48, 18, 640, 460
local HEAD, TEXT, CHIP, STEP = 24, 25, 20, 25 -- the sizes, and how far the lines are apart
local EVERY = 8 -- seconds for each entry
local HOLD = 0.6 -- seconds until a press counts as a long one
local PIC_W, PIC_H = 248, 140
local MOST = 9 -- lines of a guide: the rest is in the menu
local CAPS = 0.548 -- where the middle of a capital is
alert.EVERY, alert.HOLD = EVERY, HOLD
local host, missed = nil, nil
local shown_at = -1e9 -- when it was last drawn
local press, held = nil, 0
local LOOK = 0.3 -- seconds an entry has to be there to count as seen, so that passing it in a list does not
local looked = 0

-- with: missed, set, L and F (for letters the font has), key (what opens the menu, and is that a controller), now (milliseconds), hidden,
-- picture (id -> file, width, height), toggle (opens or closes the menu), open (is it open?), say (a word in the open menu), log.
function alert.use(with)
    host, missed = with, with.missed
end

-- Is it on the screen now?
function alert.on()
    return missed.alert ~= nil and host.now() - shown_at < 400
end

-- Which of its entries is shown.
local function at_of(a)
    return math.floor(a.age / EVERY) % #a.spots + 1
end

-- What the menu opens on: the entry, and whether as picture cards. nil: nothing is on the screen.
function alert.about()
    local a = missed.alert
    if a == nil or not alert.on() then
        return nil
    end
    local compact = host.set.warn_style == "compact"
    return a.spots[compact and 1 or at_of(a)], compact
end

function alert.close()
    if missed.alert ~= nil then
        host.log("missables: the player closed the warning about " .. missed.alert.name)
        missed.unwarn()
        if host.open() then
            host.say("Warning closed")
        end
    end
end

-- On every tick of the open menu. s: the entry it shows, or nil. all: it is the page with everything that closes soon.
function alert.look(dt, s, all)
    local a = missed.alert
    if a == nil or a.seen then
        return
    end
    looked = (all or s ~= nil and table.find(a.spots, s) ~= nil) and looked + dt or 0
    a.seen = looked >= LOOK
end
-- The menu closes: a warning whose entry was seen in it goes too.
function alert.left()
    looked = 0
    if missed.alert ~= nil and missed.alert.seen then
        host.log("missables: seen in the menu, the warning about " .. missed.alert.name .. " is closed")
        missed.unwarn()
    end
end

-- What opens the menu was pressed. True: this waits for how long it is held.
function alert.pressed(how)
    if missed.alert == nil or not (host.open() or alert.on()) then
        return false
    end
    press, held = how, 0
    return true
end
-- On every tick. down: is it still held?
function alert.tick(dt, down)
    if press == nil then
        return
    end
    held = held + dt
    if not down then
        press = nil
        host.toggle()
    elseif held >= HOLD then
        press = nil
        alert.close()
    end
end
function alert.press() -- "key", "pad" or nil
    return press
end

-- Drawing -----------------------------------------------------------------------------------

local function wrap(Draw, text, size, room, face) -- names of missions stay bold where there is a layer
    if Draw.lines ~= nil then
        return Draw.lines(text, size, room)
    end
    return NOTICE.wrap(Draw, LETTERS.plainly(text), size, face or "plain", room)
end
local function names(a, but) -- of the others
    local out = {}
    for i, s in ipairs(a.spots) do
        if i ~= but then
            table.insert(out, host.fold(s.name))
        end
    end
    return table.concat(out, ", ")
end

-- Where everything goes, worked out once for each entry: on every frame that would be megabytes of garbage a minute.
local page = nil
local function lay(Draw, a, at, key, pad, bare)
    local L, F = host.L, host.F
    local c = a.cards ~= nil and a.cards[at] or missed.card(a.spots[at])
    local p = { texts = {}, chips = {}, boxes = {}, rules = {}, key = key, pad = pad, last = a.n == 0, bare = bare, n = #a.spots, at = at }
    local function put(text, x, y, size, face, colour, room)
        table.insert(p.texts, { text, x, y, size, face, colour, room })
    end
    p.title, p.badge = L(p.last and "Last chance" or "Closing soon"), p.last and L(a.about and "may be next" or "next mission") or F(a.n == 1 and "%d mission left" or "%d missions left", a.n)
    local y = 52
    for _, line in ipairs(wrap(Draw, host.fold(a.lead or missed.lead(a)), TEXT, WIDE - PAD * 2)) do
        put(line, PAD, y, TEXT, "plain", "text")
        y = y + STEP
    end
    y = y + 12
    local x, room, top = PAD, WIDE - PAD * 2, y
    if not bare then
        x, room = PAD + PIC_W + 18, WIDE - PAD * 2 - PIC_W - 18
        p.icon, p.top = c.icon, y
        if c.picture ~= nil then
            p.picture, p.pw, p.ph = host.picture(c.picture)
        end
    end
    for _, line in ipairs(wrap(Draw, host.fold(c.name), HEAD, room)) do
        put(line, x, y, HEAD, "bold", "text", room)
        y = y + HEAD + 1
    end
    y = y + 5
    local cx = x
    for _, chip in ipairs(c.chips) do
        local w = math.min(room, Draw.measure(host.fold(chip), CHIP, "bold") + 18)
        if cx > x and cx + w > x + room then
            cx, y = x, y + 30
        end
        table.insert(p.chips, { host.fold(chip), cx, y, w })
        cx = cx + w + 6
    end
    y = y + 33
    local lines, left = 0, 0
    for n, step in ipairs(c.steps or { { "", c.text } }) do
        local own = c.steps ~= nil and 20 or 0
        local all = wrap(Draw, host.fold(step[2]), TEXT, room - own)
        if left > 0 or n > 1 and lines + #all > MOST then
            left = left + 1
        else
            if own > 0 then
                put(step[1], x, y, TEXT, "bold", "accent")
            end
            for _, line in ipairs(all) do
                put(line, x + own, y, TEXT, "plain", "text")
                y = y + STEP
            end
            lines = lines + #all
            y = y + (own > 0 and 3 or 0)
        end
    end
    if left > 0 then
        put(F(left == 1 and "%d more step in the menu" or "%d more steps in the menu", left), x, y, TEXT, "plain", "soft", room)
        y = y + STEP
    end
    if c.doubt ~= "" then
        local all = wrap(Draw, host.fold(c.doubt), TEXT, room - 24)
        y = y + 7
        table.insert(p.boxes, { x, y, room, #all * STEP + 38 })
        put("! " .. L("Not certain"), x + 14, y + 6, TEXT, "bold", "gold", room - 24)
        for i, line in ipairs(all) do
            put(line, x + 14, y + 6 + i * STEP, TEXT, "plain", "text")
        end
        y = y + #all * STEP + 38
    end
    if p.n > 1 then
        local text = F("%d of %d, changes every %d seconds", at, p.n, EVERY)
        local size, wide = CHIP, bare and room or PIC_W
        local dots = p.n <= 5 and p.n * 14 + 6 or 0 -- with more of them only the numbers
        while size > 15 and dots + Draw.measure(text, size, "plain") > wide do
            size = size - 1
        end
        local py = bare and y + 8 or top + PIC_H + 8
        p.dots = dots > 0 and { PAD, py + 8 } or nil
        put(text, PAD + dots, py + (CHIP - size) / 2, size, "plain", "soft", wide - dots)
        y = bare and py + 24 or y
    end
    y = math.max(y, bare and y or top + PIC_H + (p.n > 1 and 32 or 0)) + 12
    if p.n > 1 then
        table.insert(p.rules, y)
        local label = L("Also closing:")
        local w = Draw.measure(label, TEXT, "plain") + 7
        put(label, PAD, y + 8, TEXT, "plain", "soft")
        put(names(a, at), PAD + w, y + 8, TEXT, "bold", "text", WIDE - PAD * 2 - w)
        y = y + 8 + STEP + 8
    end
    p.foot, p.w, p.h = y, WIDE, y + 46
    p.open, p.hold, p.close = L("Open in the menu"), L("hold"), L("Close")
    return p
end
local function lay_small(Draw, a, key, pad, bare)
    local L, F, n = host.L, host.F, #a.spots
    local p = { small = true, texts = {}, key = key, pad = pad, last = a.n == 0, bare = bare, w = SMALL_W, open = L("Show") }
    p.keys = (pad and Draw.button_width ~= nil and Draw.button_width(key, 26) or Draw.measure(key, CHIP, "bold") + 20) + 9 + Draw.measure(p.open, CHIP, "plain")
    local x = bare and 20 or 62
    local room, y = SMALL_W - 16 - p.keys - 14 - x, 10
    if room < 170 then -- long words: the key goes below
        room, p.below = SMALL_W - 16 - x, true
    end
    local title = p.last and F(n == 1 and "%d missable closes with your next mission" or "%d missables close with your next mission", n) or F(n == 1 and "%d missable closes soon" or "%d missables close soon", n)
    for _, line in ipairs(wrap(Draw, title, HEAD, room, "bold")) do
        table.insert(p.texts, { line, x, y, HEAD, "bold", "text", room })
        y = y + HEAD + 1
    end
    for _, line in ipairs(wrap(Draw, host.fold(a.lead or missed.lead(a)), 22, room)) do
        table.insert(p.texts, { line, x, y + 1, 22, "plain", "soft", room })
        y = y + 23
    end
    p.key_y = p.below and y + 8 or (y + 10) / 2 - 13
    p.key_x = p.below and x or SMALL_W - 16 - p.keys
    p.h = (p.below and y + 34 or y) + 11
    return p
end

-- The key and what it does. Returns where it ends.
local function prompt(Draw, C, p, x, y, word, hold)
    if hold ~= nil then
        local w = Draw.measure(hold, 18, "plain") + 12
        Draw.rect(x, y, w, 26, C.bar, 2)
        Draw.rect(x + 1, y + 1, w - 2, 24, C.mid, 1)
        Draw.text(hold, x + 6, y + 13 - 18 * CAPS, { size = 18, color = C.soft })
        x = x + w + 9
    end
    if p.pad and Draw.buttons ~= nil then
        Draw.buttons(p.key, x, y, 26, C)
        x = x + Draw.button_width(p.key, 26) + 9
    else
        local w = Draw.measure(p.key, CHIP, "bold") + 20
        Draw.rect(x, y, w, 26, C.s2, 2)
        Draw.text(p.key, x + 10, y + 13 - CHIP * CAPS, { size = CHIP, color = C.text, face = "bold" })
        x = x + w + 9
    end
    Draw.text(word, x, y + 13 - CHIP * CAPS, { size = CHIP, color = C.soft })
    return x + Draw.measure(word, CHIP, "plain")
end
local function prompt_width(Draw, p, word, hold)
    return (hold ~= nil and Draw.measure(hold, 18, "plain") + 21 or 0) + (p.pad and Draw.buttons ~= nil and Draw.button_width(p.key, 26) or Draw.measure(p.key, CHIP, "bold") + 20) + 9 + Draw.measure(word, CHIP, "plain")
end

local function paint(Draw, C, p, x, y)
    local layer = Draw.shade ~= nil
    local colour = p.last and (C.loss or C.gold) or C.gold
    if p.small then
        Draw.rect(x, y, p.w, p.h, layer and { C.side[1], C.side[2], C.side[3], 0.94 } or { C.panel[1], C.panel[2], C.panel[3], 0.9 }, layer and 3 or 0)
        Draw.rect(x, y, 5, p.h, colour)
        if not p.bare then
            Draw.icon("clock", x + 20, y + p.h / 2 - 15, 30, colour)
        end
        prompt(Draw, layer and C or { s2 = C.accent, text = C.ink, soft = C.text }, p, x + p.key_x, y + p.key_y, p.open)
    else
        Draw.rect(x, y, p.w, p.h, { C.side[1], C.side[2], C.side[3], 0.94 }, 3)
        Draw.shade(x, y, p.w, 40, C.head, C.head2, 3)
        Draw.shade(x, y + 6, p.w, 34, C.head, C.head2)
        if not p.bare then
            Draw.icon("clock", x + PAD, y + 8, 24, colour)
        end
        local w = Draw.measure(p.badge, CHIP, "bold") + 20
        Draw.text(p.title, x + PAD + (p.bare and 0 or 34), y + 20 - HEAD * CAPS, { size = HEAD, color = C.text, face = "bold", max_width = p.w - w - PAD * 2 - 50 })
        Draw.rect(x + p.w - PAD - w, y + 8, w, 24, colour, 2)
        Draw.text(p.badge, x + p.w - PAD - w + 10, y + 20 - CHIP * CAPS, { size = CHIP, color = C.text[1] < 128 and C.ink or C.side, face = "bold" })
        if p.top ~= nil then
            if p.picture == nil or not Draw.picture(p.picture, p.pw, p.ph, x + PAD, y + p.top, PIC_W, PIC_H) then
                Draw.shade(x + PAD, y + p.top, PIC_W, PIC_H, C.s1, C.head, 2)
                Draw.icon(p.icon, x + PAD + PIC_W / 2 - 36, y + p.top + PIC_H / 2 - 36, 72, C.accent)
            end
        end
        for _, c in ipairs(p.chips) do
            Draw.rect(x + c[2], y + c[3], c[4], 25, C.s2, 2)
            Draw.text(c[1], x + c[2] + 9, y + c[3] + 12.5 - CHIP * CAPS, { size = CHIP, color = C.text, face = "bold", max_width = c[4] - 17 })
        end
        for _, b in ipairs(p.boxes) do
            Draw.rect(x + b[1], y + b[2], b[3], b[4], C.warn)
            Draw.rect(x + b[1], y + b[2], 4, b[4], C.gold)
        end
        for i = 1, p.dots ~= nil and p.n or 0 do
            Draw.rect(x + p.dots[1] + (i - 1) * 14, y + p.dots[2], 8, 8, i == p.at and C.accent or C.bar, 4)
        end
        for _, r in ipairs(p.rules) do
            Draw.rect(x + PAD, y + r, p.w - PAD * 2, 1, C.rule)
        end
        Draw.rect(x, y + p.foot, p.w, p.h - p.foot, C.mid, 3)
        Draw.rect(x, y + p.foot, p.w, 1, C.rule)
        prompt(Draw, C, p, x + PAD, y + p.foot + 10, p.open)
        prompt(Draw, C, p, x + p.w - PAD - prompt_width(Draw, p, p.close, p.hold), y + p.foot + 10, p.close, p.hold)
    end
    for _, t in ipairs(p.texts) do
        Draw.text(t[1], x + t[2], y + t[3], { size = t[4], face = t[5], color = C[t[6]], max_width = t[7] })
    end
end


-- While the menu is closed, at the top right, from `top` on. Returns where it ends, or nil.
-- Without the layer (no Draw.shade) nothing can be drawn but a few letters: the compact style then, whatever was picked.
function alert.draw(Draw, C, id, top)
    local a = missed.alert
    if a == nil or not alert.may or host.hidden() then
        return nil
    end
    local layer = Draw.shade ~= nil
    local small, bare = not layer or host.set.warn_style == "compact", not layer or alert.bare
    local key, pad = host.key()
    local at = small and 1 or at_of(a)
    local now = host.now()
    local was = shown_at
    shown_at = now
    a.age = a.age + math.min(0.1, math.max(0, (now - was) / 1000))
    a.fade = now - was > 400 and 0 or math.min(1, (a.fade or 0) + 0.1)
    local what = a.gate .. "|" .. a.rev .. "|" .. a.n .. "|" .. at .. "|" .. tostring(small) .. tostring(bare) .. "|" .. key .. tostring(pad) .. id .. Draw.font_source()
    if page == nil or page.id ~= what then
        page = small and lay_small(Draw, a, key, pad, bare) or lay(Draw, a, at, key, pad, bare)
        page.id = what
    end
    local p = page
    C = layer and Draw.colours() or C
    local x, y = Draw.width() - EDGE - p.w, top
    Draw.set_alpha(a.fade)
    paint(Draw, C, p, x, y)
    if layer and press ~= nil and held > 0.15 then -- how much longer it has to be held
        Draw.rect(x, y + p.h - 4, p.w * math.min(1, held / HOLD), 4, C.accent)
    end
    Draw.set_alpha(1)
    return y + p.h
end

-- For the setup screen: how a style looks, with an example. Returns its size.
local samples = {}
function alert.sample(Draw, C, style, x, y)
    local key, pad = host.key()
    local id = key .. tostring(pad) .. host.L("Close") .. Draw.font_source()
    if samples.id ~= id then
        samples = { id = id }
    end
    if samples[style] == nil then
        local a = { n = 2, spots = { { name = "Donnie's H&L .38" }, { name = "Donnie's Aviators" } }, lead = host.F("Something closes in %d missions.", 2), cards = { {
            name = "Donnie's H&L .38", icon = "weapon", picture = "k-d6587a06", chips = { host.F("Chapter %d", 1), host.L("Weapon"), host.L("inside the mission") },
            text = host.L("In the trunk of Donnie's car. Take it before you destroy the car."), doubt = "" } } }
        samples[style] = style == "compact" and lay_small(Draw, a, key, pad, alert.bare) or lay(Draw, a, 1, key, pad, alert.bare)
    end
    local p = samples[style]
    if x ~= nil then
        paint(Draw, C, p, x, y)
    end
    return p.w, p.h
end
function alert.rest() -- the menu closed
    samples = {}
end

return alert
