--!nonstrict
-- The notice of the first start: how to open the menu. It stays until the player has opened it once, however many starts that takes, and only a
-- new installation gets it. It rests while nothing should be on the screen, and while another menu or the map is open.
-- With the layer it has all its texts. Where nothing draws the menu it has others, as the key only shows why then. The game itself draws those: it
-- takes 360 pieces a frame, and every letter is one. tests/test_first.py counts them in every language.
local NOTICE = require("leonidacollectibles_notice")
local first = { due = false }

local KEPT = "first" -- in the storage, until the menu was opened
local ADDRESS = "github.com/GiggleX/LeonidaCollectibles"
local TEXT = {
    open = "Open the menu",
    what = "Pick the subcategories for your map and see what is left to collect.",
    hold = "Hold the first button, then press the second.",
    guide = "The user guide on GitHub shows all features and how to use them:",
    tip = "It begins with a short setup",
    why = "One page: what you want to track, and a warning before something closes for good. You can open it again here:",
    stays = "You see this once, on your first start. It stays until you open the menu.",
}
local SHORT = {
    open = "The menu can't be shown yet",
    what = "Press this key to see why and what helps.",
    what_pad = "Press these buttons to see why and what helps.",
    guide = "User guide on GitHub:",
    stays = "Shown once. It stays until you press the key.",
    stays_pad = "Shown once. It stays until you press them.",
}
local PATH = { "Settings", "Help & About", "Setup" }
first.TEXT, first.SHORT, first.PATH = TEXT, SHORT, PATH
local EDGE, PAD = 48, 22
local HEAD, TEXTS = NOTICE.HEAD, NOTICE.TEXT -- the sizes of all messages
local CAPS = 0.548 -- where the middle of a capital is
local host = nil
local age, told = 0, false

-- with: L, key (a function: what opens the menu on the device in use, and whether that is a controller), hidden, none (does nothing draw the menu?), log, storage; card: another way to show it.
function first.use(with)
    host = with
    first.due = with.storage.get(KEPT) ~= nil
    if with.storage.get("hello") ~= nil then -- of 1.3.0, whose first start was never finished
        with.storage.remove("hello")
    end
end

-- On every tick. open: the menu is open, or the warning in its place; loaded: the lists are there.
function first.tick(dt, open, loaded)
    if not first.due then
        return
    end
    if open then
        first.due = false
        host.storage.remove(KEPT)
        host.log("first start: the menu was opened, the notice is gone for good")
    elseif loaded and host.card ~= nil and not told then
        told = true
        host.card(host.L(TEXT.guide) .. " " .. ADDRESS, host.L(TEXT.open) .. ": " .. host.key())
    end
end

local function mix(a, b, t)
    return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

-- Where everything goes, worked out once for each key, language and font: on every frame that would be megabytes of garbage a minute.
local page = nil
local function lay(Draw, id, key, pad, short)
    local L, W, T = host.L, short and 460 or 640, short and SHORT or TEXT
    local inner = W - PAD * 2
    local p = { id = id, W = W, key = key, pad = pad and not short, texts = {}, chips = {} }
    local function lines(text, x, y, size, face, room, step, colour, alpha)
        local all = NOTICE.wrap(Draw, text, size, face, room)
        for i, line in ipairs(all) do
            table.insert(p.texts, { line, x, y + (i - 1) * step, size, face, colour, alpha })
        end
        return y + #all * step
    end
    local top = NOTICE.BIG + 18
    if p.pad then
        p.high, p.wide = 56, Draw.button_width(key, 56)
    else
        p.face = short and "bold" or "heavy"
        p.size = Draw.measure(key, 40, p.face) <= 128 and 40 or 30
        p.high = 72
        p.wide = math.max(72, Draw.measure(key, p.size, p.face) + 32)
    end
    local x = PAD + p.wide + 20
    if short and W - x - PAD < 150 then -- a long name in the small box: the texts go below it
        x = PAD
        p.below = p.high + 14
    end
    local room, down = W - x - PAD, p.below or 0
    down = lines(L(T.open), x, top + down - 2, HEAD, "bold", room, 27, "text", 1) - top
    local at = lines(L(short and pad and T.what_pad or T.what), x, top + down + 4, TEXTS, "plain", room, 25, "soft", 1)
    if pad and not short and string.find(key, "+", 1, true) ~= nil then
        at = lines(L(TEXT.hold), x, at + 6, TEXTS, "plain", room, 25, "soft", 0.8)
    end
    local high = math.max(p.high + (p.pad and 0 or 6), at - top)
    p.top = p.pad and top + (high - p.high) / 2 or top
    at = lines(L(T.guide), PAD, top + high + 14, TEXTS, "plain", inner, 25, "soft", 1) + 2
    table.insert(p.texts, { ADDRESS, PAD, at, TEXTS, "bold", "text", 1, inner })
    at = at + 28
    if not short then
        p.line = at + 16
        local tip = p.line + 17
        p.tip = tip
        lines(L(TEXT.tip), PAD + 18, tip, HEAD, "bold", inner - 18, 28, "gold", 1)
        at = lines(L(TEXT.why), PAD + 18, tip + 30, TEXTS, "plain", inner - 34, 25, "text", 1) + 6
        local cx = PAD + 18
        for i, name in ipairs(PATH) do
            local text = L(name)
            local w = Draw.measure(text, TEXTS, "bold") + 20
            if cx > PAD + 18 and cx + w > W - PAD then
                cx, at = PAD + 18, at + 36
            end
            table.insert(p.chips, { text, cx, at, w, i < #PATH })
            cx = cx + w + 24
        end
        at = at + 36
        p.tip_end = at - 6
    end
    at = lines(L(short and pad and T.stays_pad or T.stays), PAD, at + (short and 12 or 14), TEXTS, "plain", inner, 25, "soft", 0.75)
    p.h = at + 13
    return p
end

-- While the menu is closed, at the top right, from `top` on. Returns where it ends, or nil when it is not on the screen: the other messages
-- come below it, and with the short texts they wait. id: the language.
function first.draw(Draw, C, id, top)
    local short = Draw.shade == nil
    if not first.due or host.hidden() or short and not host.none() then -- the add-on has some seconds to answer
        age = 0
        return nil
    end
    local key, pad = host.key()
    id = key .. "|" .. tostring(pad) .. "|" .. id .. "|" .. Draw.font_source()
    if page == nil or page.id ~= id then
        page = lay(Draw, id, key, pad, short)
    end
    if age == 0 then
        host.log("first start: the notice shows, " .. (short and "short" or "whole") .. ", " .. key)
    end
    age = math.min(1, age + 0.1)
    local p = page
    local x = Draw.width() - EDGE - p.W
    if not short then
        C = Draw.colours()
    end
    Draw.set_alpha(age)
    NOTICE.box(Draw, C, x, top, p.W, p.h, NOTICE.BIG)
    NOTICE.logo(Draw, C, x + PAD - 8, top + 9, 28, HEAD, 8)
    local ky = top + p.top
    if p.pad then
        Draw.buttons(key, x + PAD, ky, p.high, C)
    else
        if short then
            Draw.rect(x + PAD, ky, p.wide, p.high, C.accent)
        else
            Draw.rect(x + PAD, ky + 6, p.wide, p.high, mix(C.accent, C.ink, 0.55), 4) -- the side of the key
            Draw.shade(x + PAD, ky, p.wide, p.high, C.accent, C.accent2, 4)
        end
        local w = Draw.measure(key, p.size, p.face)
        Draw.text(key, x + PAD + (p.wide - w) / 2, ky + p.high / 2 - p.size * CAPS, { size = p.size, color = C.ink, face = p.face })
    end
    if p.line ~= nil then
        Draw.rect(x + PAD, top + p.line, p.W - PAD * 2, 1, { C.text[1], C.text[2], C.text[3], 0.12 })
        Draw.rect(x + PAD, top + p.tip + 3, 4, p.tip_end - p.tip - 3, C.gold, 2)
    end
    for _, c in ipairs(p.chips) do
        Draw.rect(x + c[2], top + c[3], c[4], 30, C.s2, 2)
        Draw.text(c[1], x + c[2] + 10, top + c[3] + 15 - TEXTS * CAPS, { size = TEXTS, color = C.text, face = "bold" })
        if c[5] then
            Draw.text("›", x + c[2] + c[4] + 8, top + c[3] + 12 - 24 * CAPS, { size = 24, color = C.soft, face = "bold" })
        end
    end
    for _, t in ipairs(p.texts) do
        local c = C[t[6]]
        Draw.text(t[1], x + t[2], top + t[3], { size = t[4], face = t[5], color = t[7] ~= 1 and { c[1], c[2], c[3], t[7] } or c, max_width = t[8] })
    end
    Draw.set_alpha(1)
    return top + p.h, short
end

return first
