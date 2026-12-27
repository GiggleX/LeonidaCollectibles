--!nonstrict
-- The mod's messages. The game's own message card cuts a long text off, so these have a box of their own that grows
-- with the text. While the menu is open they are at its foot, until another row is picked.
local notice = { L = nil, open = nil, hidden = nil }

local waiting = {}
local drawn = false
local WIDTH, PAD = 460, 18

-- Like UI.notify.
function notice.show(text, o)
    local words = tostring(text)
    local item = { text = words, title = if o ~= nil and o.title ~= nil then tostring(o.title) else "", left = 5 + #words / 25, age = 0 }
    if notice.open() then
        waiting = { item } -- the answer to what was just pressed
        return
    end
    for _, w in ipairs(waiting) do
        if w.text == item.text and w.title == item.title then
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
        item.left = item.left - dt
        item.age = item.age + dt
        if item.left <= 0 then
            table.remove(waiting, 1)
        end
    end
    drawn = false
end

-- The message for the foot of the menu, or nil. row: the one picked now.
function notice.foot(row)
    local item = waiting[1]
    if item == nil then
        return nil
    end
    if item.row == nil then
        item.row = row
    elseif item.row ~= row then
        table.remove(waiting, 1)
        return nil
    end
    drawn = true
    return item.text
end

-- While the menu is closed.
function notice.draw(Draw, C, top)
    local item = waiting[1]
    if item == nil or notice.hidden() then
        return
    end
    drawn = true
    local wide = WIDTH - PAD * 2
    local _, h1 = 0, 0
    if item.title ~= "" then
        _, h1 = Draw.text(item.title, 0, 0, { size = 23, face = "bold", wrap = wide, measure = true })
        h1 = h1 + 5
    end
    local _, h2 = Draw.text(item.text, 0, 0, { size = 20, wrap = wide, measure = true })
    local x, y = Draw.width() - 48 - WIDTH, top
    Draw.set_alpha(math.max(0, math.min(1, item.age / 0.2, item.left / 0.3)))
    Draw.rect(x, y, WIDTH, h1 + h2 + PAD * 2 - 6, { C.panel[1], C.panel[2], C.panel[3], 0.9 })
    Draw.rect(x, y, 4, h1 + h2 + PAD * 2 - 6, C.accent)
    if item.title ~= "" then
        Draw.text(item.title, x + PAD, y + PAD - 4, { size = 23, color = C.accent, face = "bold", wrap = wide })
    end
    Draw.text(item.text, x + PAD, y + PAD - 4 + h1, { size = 20, color = C.text, wrap = wide })
    Draw.set_alpha(1)
end

return notice
