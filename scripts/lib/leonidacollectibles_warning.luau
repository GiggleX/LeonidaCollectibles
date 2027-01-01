--!nonstrict
-- What F3 shows when the menu itself can't be drawn: why, what helps, how to report it, and the button that closes it.
-- It is drawn with VISE's UI kit, straight into the game: that needs neither the mod's add-on nor VISE's own drawing layer.
-- The game takes 360 pieces in a frame and every letter is one: tests/test_warning.py counts them in every language.
local UI = require("leonidacollectibles_ui")
local NOTICE = require("leonidacollectibles_notice")
local LOOK = require("leonidacollectibles_look")
local Draw, Input = UI.draw, UI.input
local C = LOOK.colours
local warning = { why = nil }

local WAIT = 0.7 -- seconds: a menu that is only late needs no warning
local W, PAD = 640, 22
local HEAD, TEXT, BAND = NOTICE.HEAD, NOTICE.TEXT, NOTICE.BIG -- as all messages
local WORDS = {
    layer = "The mod's add-on is missing or blocked, and VISE's own drawing layer is off. Close the game and start install.bat again.",
    old = "Your VISE is too old for this menu. Close the game, update VISE and start the game again.",
    gone = "Nothing draws the menu at the moment. Restart the game. If that doesn't help, start install.bat again.",
    error = "The menu stopped because of an error. Close this and open the menu again, or restart the game.",
}
warning.WORDS = WORDS
local since, told = 0, {}

function warning.reset() -- the menu opened
    warning.why, since = nil, 0
end

-- On every tick while the menu is open. why: nil when the menu can be drawn. True once, when a warning comes up for the first time.
function warning.tick(dt, why)
    if why == nil then
        warning.reset()
        return false
    end
    since = since + dt
    if since < WAIT and why ~= "error" then
        return false
    end
    warning.why = why
    if told[why] then
        return false
    end
    told[why] = true
    return true
end

-- Where each line goes, worked out once: to wrap the texts again on every frame made megabytes of garbage a minute.
local page = nil -- { key, x, y, h, lines, name, w }
local function lay(L, key)
    local wide = W - PAD * 2
    local parts = { L(WORDS[warning.why]), L("Still not working? Please report it:"), L("1. Close the game and run report.bat. It makes a zip file."),
        L("2. Open a bug report on GitHub and add the zip file:") .. " GiggleX/LeonidaCollectibles" }
    local lines, at, high = {}, BAND + 14, 25
    for i, text in ipairs(parts) do
        for _, line in ipairs(NOTICE.wrap(Draw, text, TEXT, "plain", wide)) do
            table.insert(lines, { line, at, i == 2 })
            at = at + high
        end
        at = at + (i == 1 and 16 or 6)
    end
    local name = Input.name("back")
    return { key = key, h = at + 54, lines = lines, name = name, w = Draw.measure(name, TEXT, "bold") + 24 }
end

function warning.draw(L)
    if warning.why == nil then
        return
    end
    local key = warning.why .. "|" .. L("Close") .. "|" .. Input.name("back") .. "|" .. Draw.font_source() -- the game's own font comes a little later
    if page == nil or page.key ~= key then
        page = lay(L, key)
    end
    local x, y, h = (Draw.width() - W) / 2, (Draw.height() - page.h) / 2, page.h
    Draw.set_alpha(1)
    LOOK.panel(x, y, W, h, BAND)
    Draw.text(L("The menu can't be shown"), x + PAD, y + BAND / 2 - HEAD * 0.548, { size = HEAD, color = C.text, face = "bold", max_width = W - PAD * 2 })
    for _, line in ipairs(page.lines) do
        Draw.text(line[1], x + PAD, y + line[2], { size = TEXT, color = line[3] and C.accent or C.text })
    end
    -- the button that closes it, like a key
    LOOK.pill(x + PAD, y + h - 46, page.w, 32, C.accent)
    Draw.text(page.name, x + PAD + 12, y + h - 30 - TEXT * 0.548, { size = TEXT, color = C.ink, face = "bold" })
    Draw.text(L("Close"), x + PAD + page.w + 12, y + h - 30 - TEXT * 0.548, { size = TEXT, color = C.text })
end

return warning
