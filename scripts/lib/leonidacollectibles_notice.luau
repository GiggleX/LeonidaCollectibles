--!nonstrict
-- The mod's messages. The game's own message card cuts a long text off, so these have a box of their own that grows
-- with the text. While the menu is open they are at its foot, until another row is picked.
local LAYER = require("leonidacollectibles_layer")
local LETTERS = require("leonidacollectibles_letters")
local notice = { L = nil, open = nil, hidden = nil } -- fold: for the letters its font lacks

local waiting = {}
local drawn = false
local WIDTH, PAD = 460, 18
-- All messages have the same two sizes: this one for every heading, bold, and that one for every other text. Both begin at the same left edge.
-- Only a note under the text is smaller (o.small).
local HEAD, TEXT, SMALL = 22, 20, 16
notice.HEAD, notice.TEXT = HEAD, TEXT

-- VISE can draw in a window of its own (frame_gen_compat = auto or safe). Text and boxes are there then, but no picture ever.
-- Tried with the mod's own drawing, one pixel nobody can see. Called on every frame that is drawn, until one is there.
-- Returns true once, when it is certain: 120 frames and 5 seconds without one.
local ART = "lib/leonidacollectibles_art.png"
local frames, since, settled = 0, nil, false
function notice.no_pictures(ui, now)
    if settled then
        return false
    end
    local w, h = ui.viewport_size()
    if w < 100 or h < 100 then
        return false
    end
    if LAYER.image(ART, 1, 1, 1, 1, 1, 1, 1, 0.01) == true then
        settled = true
        return false
    end
    since = since or now
    frames = frames + 1
    settled = frames >= 120 and now - since >= 5000
    return settled
end

-- Like UI.notify. o.beside: a few words in the head, behind the logo (or under it, where they have no room). o.small: a note under the text.
function notice.show(text, o)
    local words = LETTERS.plainly(tostring(text)) -- a message has one kind of letters
    local fold = notice.fold or tostring
    local small = if o ~= nil and o.small ~= nil then fold(LETTERS.plainly(tostring(o.small))) else nil
    local item = { small = small, text = fold(words), title = if o ~= nil and o.title ~= nil then fold(tostring(o.title)) else "", left = 5 + #words / 25, age = 0, about = if o ~= nil then o.about else nil, keep = o ~= nil and o.keep == true } -- keep: it stays when another row is picked
    if small ~= nil then
        item.left = item.left + #small / 25
    end
    if o ~= nil and o.beside ~= nil then
        item.beside = fold(tostring(o.beside))
    end
    if notice.open() then
        if item.beside ~= nil then
            item.text, item.beside = item.beside .. (item.text ~= "" and "\n" .. item.text or ""), nil
        end
        if small ~= nil then
            item.text, item.joined = item.text .. "\n" .. small, true
        end
        local kept = nil
        for _, w in ipairs(waiting) do
            kept = if w.keep and w.text ~= item.text then w else kept
        end
        waiting = { item, kept } -- the answer to what was just pressed
        return
    end
    for _, w in ipairs(waiting) do
        if w.text == item.text and w.title == item.title and w.beside == item.beside then
            return
        end
    end
    if #waiting >= 4 then
        table.remove(waiting, 2)
    end
    table.insert(waiting, item)
end

-- On every tick, before anything is drawn. The time of a message only runs while it can be read.
function notice.tick(dt)
    local item = waiting[1]
    if item ~= nil and drawn then
        item.left = item.left - (item.wait and 0 or dt)
        item.age = item.age + dt
        if item.left <= 0 then
            table.remove(waiting, 1)
        end
    end
    drawn = false
end

-- What the message that can be seen now is about, or nil. It is asked for when the menu opens: that shows more, so the message goes.
function notice.about()
    local item = waiting[1]
    if item == nil or item.about == nil or item.age <= 0 then
        return nil
    end
    table.remove(waiting, 1)
    return item.about
end

-- The message for the foot of the menu, or nil. row: the one picked now.
function notice.foot(row)
    local item = waiting[1]
    if item == nil then
        return nil
    end
    if item.row == nil then
        item.row = row
    elseif item.row ~= row and not item.keep then
        table.remove(waiting, 1)
        return nil
    end
    drawn = true
    return item.text
end

-- A text as the lines that fit into the room. To be asked once and kept: on every frame it would make megabytes of garbage a minute.
function notice.wrap(Draw, text, size, face, room)
    local lines = {}
    for part in string.gmatch(text .. "\n", "([^\n]*)\n") do
        local line, all = "", LETTERS.pieces(part)
        for i = 2, #all, 2 do
            local more = line == "" and all[i] or line .. all[i - 1] .. all[i]
            if line ~= "" and Draw.measure(more, size, face) > room then
                table.insert(lines, line)
                line = all[i]
            else
                line = more
            end
        end
        table.insert(lines, line)
    end
    return lines
end

-- The look of all messages: a dark box with the menu's head on it. With the layer: round corners, and from one colour to another. Without: flat.
notice.BIG = 46 -- the head of the notice of the first start
function notice.box(Draw, C, x, y, w, h, band)
    if Draw.shade == nil then
        Draw.rect(x, y, w, h, { C.panel[1], C.panel[2], C.panel[3], 0.9 })
        Draw.rect(x, y, w, band, C.head)
        return
    end
    Draw.rect(x, y, w, h, { C.side[1], C.side[2], C.side[3], 0.94 }, 3)
    Draw.shade(x, y, w, band, C.head, C.head2, 3)
    Draw.shade(x, y + 6, w, band - 6, C.head, C.head2)
end
-- The name of the mod: a plate and a word. h: of the plate; size: of the letters; pad: beside them on the plate. x is where the plate begins:
-- for letters in line with a text below, that is pad further left.
function notice.logo(Draw, C, x, y, h, size, pad)
    local face = Draw.shade == nil and "bold" or "heavy"
    local w = Draw.measure("LEONIDA", size, face)
    if Draw.shade == nil then
        Draw.rect(x, y, w + pad * 2, h, C.accent)
    else
        Draw.shade(x, y, w + pad * 2, h, C.accent, C.accent2, 2)
    end
    y = y + h / 2 - size * 0.548
    Draw.text("LEONIDA", x + pad, y, { size = size, color = C.ink, face = face })
    Draw.text("COLLECTIBLES", x + w + pad * 2 + (pad > 8 and 10 or 8), y, { size = size, color = C.text, face = face })
end

function notice.logo_width(Draw, size, pad)
    local face = Draw.shade == nil and "bold" or "heavy"
    return Draw.measure("LEONIDA", size, face) + pad * 2 + (pad > 8 and 10 or 8) + Draw.measure("COLLECTIBLES", size, face)
end

-- A message that stays for as long as this is called with it, on every tick; nil: it goes. Not over the open menu, which says it in its own way.
function notice.wait(text)
    local at = nil
    for i, w in ipairs(waiting) do
        at = if w.wait then i else at
    end
    if text == nil or notice.open() then
        if at ~= nil then
            table.remove(waiting, at)
        end
    elseif at ~= nil then
        if waiting[at].of ~= text then -- another percentage
            waiting[at].text, waiting[at].of, waiting[at].font = (notice.fold or tostring)(text), text, nil
        end
    else
        table.insert(waiting, 1, { text = (notice.fold or tostring)(text), of = text, title = "", left = 1, age = 0, wait = true })
    end
end

-- While the menu is closed. top: how far down at the top right. where: another corner, or the middle of the top. box: where the progress box is.
function notice.draw(Draw, C, top, where, box)
    local item = waiting[1]
    if item == nil or notice.hidden() then
        return
    end
    drawn = true
    local face = Draw.shade == nil and "bold" or "heavy" -- as the logo
    local font = Draw.font_source() -- the game's own comes a little later
    if item.font ~= font then
        local wide = WIDTH - PAD * 2
        item.font = font
        item.head = if item.title ~= "" and item.title ~= "Leonida Collectibles" then notice.wrap(Draw, item.title, HEAD, face, wide) else {}
        item.lines = if item.text ~= "" then notice.wrap(Draw, item.text, TEXT, "plain", wide) else {}
        if item.beside ~= nil then -- what it has room for behind the logo, smaller if need be
            local room, size = WIDTH - PAD - 10 - notice.logo_width(Draw, HEAD, 8) - 8, TEXT
            while size > SMALL and Draw.measure(item.beside, size, "bold") > room do
                size = size - 1
            end
            item.by = if Draw.measure(item.beside, size, "bold") <= room then size else nil
            if item.by == nil then
                table.insert(item.lines, 1, item.beside)
            end
        end
        item.under = if item.small ~= nil and not item.joined then notice.wrap(Draw, item.small, SMALL, "plain", wide) else {}
    end
    local band = #item.head > 0 and 14 + #item.head * 26 or 40
    if Draw.shade ~= nil then
        C = Draw.colours()
    end
    Draw.set_alpha(math.max(0, math.min(1, item.age / 0.2, item.left / 0.3)))
    local under = #item.under > 0 and 8 + #item.under * 20 or 0
    local high = band + 12 + #item.lines * 25 + under + 13
    local x, y = Draw.width() - 48 - WIDTH, top
    if where == "top_left" or where == "bottom_left" then
        x = 48
    elseif where == "top" then
        x = (Draw.width() - WIDTH) / 2
    end
    if where == "bottom_right" then
        y = Draw.height() - 48 - high - (box == where and 50 or 0)
    elseif where == "bottom_left" then
        y = Draw.height() - 320 - high -- above the minimap
    elseif where == "top_left" or where == "top" then
        y = box == where and (where == "top" and 72 or 94) or 44
    end
    notice.box(Draw, C, x, y, WIDTH, high, band)
    if #item.head == 0 then
        notice.logo(Draw, C, x + PAD - 8, y + 6, 28, HEAD, 8)
        if item.by ~= nil then
            Draw.text(item.beside, x + PAD - 8 + notice.logo_width(Draw, HEAD, 8) + 10, y + 20 - item.by * 0.548, { size = item.by, color = C.text, face = "bold" })
        end
    end
    for i, line in ipairs(item.head) do
        Draw.text(line, x + PAD, y + band / 2 + (i - (#item.head + 1) / 2) * 26 - HEAD * 0.548, { size = HEAD, color = C.text, face = face })
    end
    for i, line in ipairs(item.lines) do
        Draw.text(line, x + PAD, y + band + 12 + (i - 1) * 25, { size = TEXT, color = C.text })
    end
    for i, line in ipairs(item.under) do
        Draw.text(line, x + PAD, y + band + 12 + #item.lines * 25 + 8 + (i - 1) * 20, { size = SMALL, color = C.soft or C.text })
    end
    Draw.set_alpha(1)
end

return notice
