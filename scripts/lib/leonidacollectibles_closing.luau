--!nonstrict
-- "Closing soon": the timeline of the missables as picture cards, two in a row. The compact warning opens it (leonidacollectibles_alert).
-- It is another look at the list that is open anyway: what the keys do with an entry stays leonidacollectibles_wide's. In plain Lua, for the tests.
local closing = {}
local GAP, HEAD = 10, 40 -- between the cards, and how high the line above a part is
local SMALL = 58 -- the picture of what closes later
local from = 0 -- how far it is scrolled

-- Where the cards are. The first part has large pictures. wide: the room. Returns the cards and heads, and how high all of it is.
local function lay(list, wide)
    local out, y, col, part, tall = {}, 0, 0, 0, 0
    local w = math.floor((wide - GAP) / 2)
    for i, s in ipairs(list) do
        if s.head then
            y = y + (col > 0 and tall + GAP or 0)
            col, part = 0, part + 1
            table.insert(out, { i = i, head = true, y = y, h = HEAD, row = -1 })
            y = y + HEAD
        else
            local pic = part <= 1 and math.floor((w - 12) * 9 / 16) or SMALL
            tall = pic + 68
            table.insert(out, { i = i, x = col * (w + GAP), y = y, w = w, h = tall, pic = pic, col = col })
            col = col + 1
            if col == 2 then
                col, y = 0, y + tall + GAP
            end
        end
    end
    return out, y + (col > 0 and tall or 0)
end
closing.lay = lay

-- The card in that direction, by its place in the list. nil: there is none.
function closing.step(list, i, way)
    local all = lay(list, 800)
    local here = nil
    for _, c in ipairs(all) do
        here = c.i == i and not c.head and c or here
    end
    if here == nil then
        return nil
    end
    local best = nil
    for _, c in ipairs(all) do
        if not c.head then
            if way == "left" or way == "right" then
                if c.y == here.y and c.col == here.col + (way == "left" and -1 or 1) then
                    return c.i
                end
            elseif way == "down" and c.y > here.y and (best == nil or c.y < best.y or c.y == best.y and c.col == here.col) then
                best = c
            elseif way == "up" and c.y < here.y and (best == nil or c.y > best.y or c.y == best.y and c.col == here.col) then
                best = c
            end
        end
    end
    return best ~= nil and best.i or nil
end

function closing.rest()
    from = 0
end

-- What is to be seen. host: the wide menu's.
function closing.build(list, i, host)
    local out = { at = i }
    for n, s in ipairs(list) do
        if s.head then
            out[n] = { head = true, name = s.name, value = s.value, near = s.near }
        else
            local file, w, h = host.picture(host.missed.picture(s) or s.id)
            out[n] = { name = s.name, icon = s.icon, words = host.L(host.missed.kind(s)) .. " · " .. host.missed.now(s), unsure = s.unsure == true, picture = file, pw = w, ph = h }
        end
    end
    return out
end

-- K: the drawing tools of the wide menu; x, y, w, h: the room.
function closing.draw(m, K, C, x, y, w, h)
    local o = m.closing
    local all, high = lay(o, w)
    for n, c in ipairs(all) do
        if c.i == o.at then
            local top = c.y
            for q = n - 1, 1, -1 do -- with the line above its part
                if all[q].head then
                    top = c.y - all[q].y <= HEAD and all[q].y or top
                    break
                end
            end
            from = K.follow(top, c.y + c.h, from, h, high)
        end
    end
    K.clip(x, y, w, h)
    for _, c in ipairs(all) do
        local one, cy = o[c.i], y + c.y - from
        if cy + c.h < y or cy > y + h then
            -- not in view
        elseif c.head then
            local vw = K.write(one.value, x + w - 4, cy + 22 - K.SMALL * K.CAPS, K.SMALL, one.near and C.gold or C.soft, 1, 2)
            K.write(one.name, x + 4, cy + 22 - K.ROW * K.CAPS, K.ROW, C.text, 1, 0, w - vw - 24)
        else
            local lit = o.at == c.i
            local cx = x + c.x
            if lit then
                K.picked(cx, cy, c.w, c.h, C, K.LOOK.box)
            else
                K.rect(cx, cy, c.w, c.h, C.s1, K.LOOK.box)
            end
            if cy >= y - 1 and cy + c.h <= y + h + 1 then
                K.zone("entry", cx, cy, c.w, c.h, c.i)
            end
            local pw = c.w - 12
            K.rect(cx + 6, cy + 6, pw, c.pic, C.mid)
            local seen = false
            if one.picture ~= nil and c.pic > SMALL then
                local z = math.max(pw / one.pw, c.pic / one.ph)
                if one.pw < one.ph then -- an upright one: all of it
                    z = math.min(pw / one.pw, c.pic / one.ph)
                end
                local top, low = math.max(y, cy + 6), math.min(y + h, cy + 6 + c.pic)
                if low > top then
                    K.clip(cx + 6, top, pw, low - top)
                    seen = K.picture(one.picture, cx + 6 + (pw - one.pw * z) / 2, cy + 6 + (c.pic - one.ph * z) / 2, one.pw * z, one.ph * z)
                    K.unclip()
                end
            end
            if not seen then
                local size = c.pic > SMALL and 72 or 38
                K.icon(one.icon, cx + c.w / 2 - size / 2, cy + 6 + c.pic / 2 - size / 2, size, C.accent)
            end
            local ty = cy + c.pic + 12
            K.write(one.name, cx + 12, ty, K.ENTRY, lit and C.ink or C.text, 1, 0, c.w - 24)
            local room = c.w - 24
            if one.unsure then
                local text = "! " .. m.unsure
                local tw = K.width(text, 18, 1) + 12
                room = room - tw - 8
                K.rect(cx + c.w - 12 - tw, ty + 26, tw, 22, lit and C.ink or C.gold, 2)
                K.rect(cx + c.w - 11 - tw, ty + 27, tw - 2, 20, lit and C.accent2 or C.s1, 1)
                K.write(text, cx + c.w - 6 - tw, ty + 37 - 18 * K.CAPS, 18, lit and C.ink or C.gold, 1)
            end
            K.write(one.words, cx + 12, ty + 26, K.SMALL, lit and C.ink or C.accent, 1, 0, room)
        end
    end
    K.unclip()
    K.scroller(x + w + 3, y, h, { from, h, high }, C)
end

return closing
