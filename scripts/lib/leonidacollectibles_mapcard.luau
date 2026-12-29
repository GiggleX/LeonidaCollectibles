-- How a card on the map looks. make() does all the measuring, wrapping and counting once and gives a finished list of
-- pieces; draw() only walks through them. Sizes are for a screen 1080 high. In plain Lua, for tests/test_mapcard.py.
local LAYER = require("leonidacollectibles_layer")
local card = {}

local W, PAD, GAP = 460, 16, 12
local INNER = W - PAD * 2
local DARK, LIGHT = { 24, 16, 32 }, { 250, 247, 252 }
local LINE = { 178, 140, 214 } -- between the picture and the name

-- Dark or light, whatever can be read on this colour.
local function on(c)
    return c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11 > 105 and DARK or LIGHT
end

local scale = 1
local function width(text, size, weight)
    return (vise.ui.measure_text_px(text, size * scale, weight or 0)) / scale
end
local function fit(text, size, weight, room)
    if width(text, size, weight) <= room then
        return text
    end
    local low, high = 0, #text
    while low < high do
        local mid = math.floor((low + high + 1) / 2)
        if width(string.sub(text, 1, mid) .. "...", size, weight) <= room then
            low = mid
        else
            high = mid - 1
        end
    end
    while low > 0 and string.byte(text, low + 1) ~= nil and string.byte(text, low + 1) >= 128 and string.byte(text, low + 1) < 192 do
        low = low - 1 -- never half a letter
    end
    return string.sub(text, 1, low) .. "..."
end
-- The lines of a text, at most `most`; what is cut ends in "...".
local function wrap(text, size, weight, room, most)
    local out, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        local try = line == "" and word or line .. " " .. word
        if line ~= "" and width(try, size, weight) > room then
            table.insert(out, line)
            line = word
            if #out == most then
                out[most] = fit(out[most] .. " " .. word .. "...", size, weight, room)
                return out
            end
        else
            line = try
        end
    end
    if line ~= "" then
        table.insert(out, fit(line, size, weight, room))
    end
    return out
end

-- d: name, under, found, colour, icon, texts, facts { { label, value } }, bars { name, text, part, gold, done, enough },
-- needs: leonidacollectibles_jobs.of, with the words needed, open ("Not taken"), dark ("Not known") and rest ("and %d more"),
-- shop { { name, count, part, state, kinds, names } }, foot { how, text, key, pad }, picture { file, w, h }.
function card.make(d, k, C)
    scale = k
    local c = { k = k, wide = W, ops = {} }
    local ops, y = c.ops, 0
    local function rect(x, top, w, h, colour, round)
        table.insert(ops, { "rect", x, top, w, h, colour, round or 0 })
    end
    local function text(what, x, top, size, colour, weight, align, after)
        table.insert(ops, { "text", what, x, top, size, colour, weight or 0, align or 0, after })
    end
    local function icon(name, x, top, size, colour)
        table.insert(ops, { "icon", name, x, top, size, colour })
    end
    local function bar(x, top, w, h, part, colour)
        rect(x, top, w, h, C.bar, h / 2)
        if part > 0 then
            rect(x, top, math.max(h, w * math.min(1, part)), h, colour, h / 2)
        end
    end
    -- The card itself, in one run from top to bottom; its height is known at the end. A picture lies on it without a plate
    -- of its own, so there is no edge: the top is only somewhat lighter then.
    local first, box = d.picture ~= nil and C.card0 or C.card1 or C.side, C.box or C.s1
    ops[1] = { "shade", 0, 0, W, 0, first, 14, C.card2 or C.side }

    if d.picture ~= nil then
        local p = d.picture
        if p.h > p.w then -- upright: all of it
            local high = 246
            table.insert(ops, { "picture", p.file, (W - high * p.w / p.h) / 2, 12, high * p.w / p.h, high })
            -- a thin line under it, as far from the picture as from the name. A filled picture has an edge of its own
            table.insert(ops, { "line", PAD, 273, INNER, 2, LINE })
            y = 278
        else -- filled. A picture has no round corners: a little further in, it stays inside the card's
            local x, wide, high = 5, W - 10, 220
            local s = math.max(wide / p.w, high / p.h)
            table.insert(ops, { "picture", p.file, x + (wide - p.w * s) / 2, x + (high - p.h * s) / 2, p.w * s, p.h * s, x, x, wide, high })
            y = 225
        end
    end

    -- the head
    y = y + (d.picture ~= nil and GAP or PAD)
    local names = wrap(d.name, 24, 2, INNER - 64, 2)
    local high = #names * 29 + 24
    local off = math.max(0, (52 - high) / 2)
    rect(PAD, y, 52, 52, d.colour, 12)
    icon(d.icon, PAD + 9, y + 9, 34, on(d.colour))
    if d.found then
        rect(PAD + 38, y - 10, 24, 24, C.good, 12)
        icon("check", PAD + 42, y - 6, 16, on(C.good))
    end
    for i, line in ipairs(names) do
        text(line, PAD + 64, y + off + (i - 1) * 29 - 2, 24, C.text, 2)
    end
    text(fit(d.under, 18, 0, INNER - 64), PAD + 64, y + off + #names * 29, 18, d.found and C.good or C.accent)
    y = y + math.max(52, high)

    -- what is known about it
    local most, lines = d.needs ~= nil and #d.needs.rows > 2 and 2 or (d.picture ~= nil or d.needs ~= nil) and 3 or 5, {}
    for i, one in ipairs(d.texts or {}) do
        for n, line in ipairs(wrap(one, 18, 0, INNER - 24, i == 1 and most or 2)) do
            table.insert(lines, { line, n == 1 and #lines > 0 })
        end
    end
    if #lines > 0 then
        y = y + GAP
        local top, at = y, #ops + 1
        rect(PAD, top, INNER, 0, box, 10)
        y = y + 9
        for _, line in ipairs(lines) do
            y = y + (line[2] and 6 or 0)
            text(line[1], PAD + 12, y, 18, C.text)
            y = y + 24
        end
        y = y + 9
        ops[at][5] = y - top
    end
    -- what has to be taken here: one line for each thing
    if d.needs ~= nil then
        local n, most = d.needs, 6
        local shown = math.min(#n.rows, most)
        local note = n.note ~= nil and wrap(n.note, 16, 0, INNER - 24, 3) or {}
        y = y + GAP
        rect(PAD, y, INNER, (#n.rows > 0 and 40 + shown * 30 or 32) + (#n.rows > most and 24 or 0) + #note * 21 + 6, box, 10)
        local right = W - PAD - 12
        if n.head ~= nil then
            text(n.head, right, y + 8, 17, n.done and C.good or n.got ~= nil and C.gold or C.soft, 1, 2)
            right = right - width(n.head, 17, 1) - 10
        end
        text(fit(d.needed, 18, 2, right - PAD - 12), PAD + 12, y + 7, 18, C.text, 2)
        y = y + (#n.rows > 0 and 38 or 32)
        for i = 1, shown do
            local o = n.rows[i]
            right = W - PAD - 12
            icon(o.icon, PAD + 12, y + 3, 22, o.taken and C.good or C.accent)
            if o.taken then
                icon("check", right - 20, y + 4, 20, C.good)
                right = right - 30
            elseif o.taken == false then
                text(d.open, right, y + 2, 16, C.gold, 0, 2)
                right = right - width(d.open, 16, 0) - 10
            elseif n.partly then
                text(d.dark, right, y + 2, 16, C.soft, 0, 2)
                right = right - width(d.dark, 16, 0) - 10
            end
            local size = 17
            local what = o.unsure and not o.taken and o.name .. " (?)" or o.name
            while size > 14 and width(what, size, 0) > right - PAD - 44 do
                size = size - 1
            end
            text(fit(what, size, 0, right - PAD - 44), PAD + 44, y + 13 - size * 0.68, size, C.text)
            y = y + 30
        end
        if #n.rows > most then
            text(string.format(d.rest, #n.rows - most), PAD + 44, y, 16, C.soft)
            y = y + 24
        end
        for _, line in ipairs(note) do
            text(line, PAD + 12, y, 16, C.soft)
            y = y + 21
        end
        y = y + 8
    end
    if d.facts ~= nil and #d.facts > 0 then
        y = y + GAP
        local w = (INNER - (#d.facts - 1) * 8) / #d.facts
        for i, f in ipairs(d.facts) do
            local x = PAD + (i - 1) * (w + 8)
            rect(x, y, w, 60, box, 10)
            text(fit(f[1], 16, 0, w - 24), x + 12, y + 7, 16, C.soft)
            text(fit(f[2], 18, 2, w - 24), x + 12, y + 29, 18, C.text, 2)
        end
        y = y + 60
    end

    -- a clothing store: what each of the two still misses
    if d.shop ~= nil then
        y = y + GAP
        local w, tall, boxes = (INNER - 8) / 2, 0, {}
        for i, one in ipairs(d.shop) do
            local x, at = PAD + (i - 1) * (w + 8), y
            table.insert(boxes, #ops + 1)
            rect(x, y, w, 0, box, 10)
            local count = width(one.count, 18, 1)
            text(one.count, x + w - 12, at + 11, 18, C.gold, 1, 2)
            text(fit(one.name, 20, 2, w - 32 - count), x + 12, at + 9, 20, C.text, 2)
            bar(x + 12, at + 42, w - 24, 6, one.part, C.gold)
            at = at + 58
            if one.state ~= nil then
                local from = x + 12
                if one.full then
                    icon("check", from, at + 1, 20, C.good)
                    from = from + 28
                end
                for _, line in ipairs(wrap(one.state, 17, 0, x + w - 12 - from, 3)) do
                    text(line, from, at, 17, one.full and C.text or C.soft)
                    at = at + 22
                end
            else
                text(d.missing, x + 12, at, 16, C.soft)
                at = at + 26
                for _, o in ipairs(one.names or {}) do
                    icon(o.icon, x + 12, at, 22, C.accent)
                    for _, line in ipairs(wrap(o.name, 17, 0, w - 54, 3)) do
                        text(line, x + 42, at, 17, C.text)
                        at = at + 22
                    end
                    at = at + 4
                end
                for _, o in ipairs(one.kinds or {}) do
                    if o.icon ~= nil then
                        icon(o.icon, x + 12, at, 22, C.accent)
                    end
                    local left = o.icon ~= nil and 42 or 12
                    text(fit(o.name, 17, 0, w - left - 20 - width(tostring(o.n), 17, 0)), x + left, at, 17, o.icon ~= nil and C.text or C.soft)
                    text(tostring(o.n), x + w - 12, at, 17, C.soft, 0, 2)
                    at = at + 27
                end
            end
            tall = math.max(tall, at + 8 - y)
        end
        for _, at in ipairs(boxes) do
            ops[at][5] = tall
        end
        y = y + tall
    end

    if d.bars ~= nil then
        y = y + GAP
        local b, right = d.bars, W - PAD
        local colour = b.gold and C.gold or C.green
        text(b.text, right, y, 17, colour, 1, 2)
        right = right - width(b.text, 17, 1) - 8
        if b.done or b.enough then -- all of it, or enough for 100%: as in the menu
            icon("check", right - 18, y + 2, 18, b.done and C.good or C.green)
            right = right - 26
        end
        text(fit(b.name, 17, 0, right - PAD - 8), PAD, y, 17, C.soft)
        y = y + 26
        bar(PAD, y, INNER, 5, b.part, colour)
        y = y + 8
        y = y - 3
    end

    local foot = d.foot
    if foot ~= nil then
        y = y + GAP
        local x, high, colour, right = PAD, 30, C.text, W - PAD
        local t = foot.more -- the teleport, on the right
        if t ~= nil then
            local w = (t.pad and t.wide or width(t.key, 18, 1) + 20) + 10
            local said = fit(t.text, 17, 0, INNER - w) -- measured once: it is never cut to the room it was measured for
            local all = w + width(said, 17, 0)
            local mine = foot.text == nil and 0 or foot.how == "auto" and 30 + width(foot.text, 17, 0) or (foot.pad and 46 or width(foot.key, 18, 1) + 30) + width(foot.text, 18, 0)
            local top = y
            if mine > 0 and mine + 18 + all > INNER then -- no room beside it: a line of its own
                top, high = y + 36, 66
            else
                right = right - all - 18
            end
            local at = W - PAD - all
            if t.pad then
                table.insert(ops, { "button", at, top, 30, t.id })
            else
                rect(at, top, w - 10, 30, C.s2, 7)
                text(t.key, at + 10, top + 3, 18, C.text, 1)
            end
            text(said, at + w, top + 3, 17, C.text)
        end
        if foot.text == nil then
            colour = nil
        elseif foot.how == "auto" then
            icon("check", x, y + 4, 20, C.good)
            text(fit(foot.text, 17, 0, right - x - 30), x + 30, y + 3, 17, C.soft)
        else
            local size, weight = 18, 0
            if foot.how == "ask" then
                high, colour, x, weight = 46, C.ink, x + 10, 2
                rect(PAD, y, INNER, 46, C.accent, 10)
            end
            local mid, room = y + (high == 66 and 30 or high) / 2, right - x
            if foot.pad then
                table.insert(ops, { "button", x, mid - 15, 30, foot.id })
                text(fit(foot.text, size, weight, room - 44), x + 10, mid - 12, size, colour, weight, 0, true)
            else
                local w = width(foot.key, 18, 1) + 20
                rect(x, mid - 15, w, 30, C.s2, 7)
                text(foot.key, x + 10, mid - 12, 18, C.text, 1)
                text(fit(foot.text, size, weight, room - w - 10), x + w + 10, mid - 12, size, colour, weight)
            end
        end
        y = y + high
    end
    c.high = y + PAD
    ops[1][5] = c.high
    return c
end

-- x, y: the card's corner in pixels. with: icon(name, x, y, size, colour, scale), button(x, y, h, scale) -> its width.
function card.draw(c, x, y, with)
    local ui, k, shift = vise.ui, c.k, 0
    for _, o in ipairs(c.ops) do
        local what = o[1]
        if what == "shade" then -- round corners: an end of each colour, and VISE's own from one to the other in between
            local a, b, r, w, h = o[6], o[8], o[7], o[4] * k, o[5] * k
            local on = ui.draw_rect_gradient ~= nil
            ui.draw_rect(x, y, w, on and r * 2 * k or h, a[1] / 255, a[2] / 255, a[3] / 255, 1, r * k)
            if on then
                ui.draw_rect(x, y + h - r * 2 * k, w, r * 2 * k, b[1] / 255, b[2] / 255, b[3] / 255, 1, r * k)
                if ui.draw_rect_gradient(x, y + r * k, w, h - r * 2 * k, a[1] / 255, a[2] / 255, a[3] / 255, 1, b[1] / 255, b[2] / 255, b[3] / 255, 1, 1) ~= true then
                    ui.draw_rect(x, y + r * k, w, h - r * 2 * k, a[1] / 255, a[2] / 255, a[3] / 255, 1, 0)
                end
            end
        elseif what == "line" then -- fades out towards both ends
            local p, half, h = o[6], o[4] * k / 2, math.max(1, o[5] * k)
            local r, g, b = p[1] / 255, p[2] / 255, p[3] / 255
            if ui.draw_rect_gradient == nil or ui.draw_rect_gradient(x + o[2] * k, y + o[3] * k, half, h, r, g, b, 0, r, g, b, 0.75, 0) ~= true then
                ui.draw_rect(x + o[2] * k, y + o[3] * k, half * 2, h, r, g, b, 0.4, 0)
            else
                ui.draw_rect_gradient(x + o[2] * k + half, y + o[3] * k, half, h, r, g, b, 0.75, r, g, b, 0, 0)
            end
        elseif what == "rect" then
            local p = o[6]
            ui.draw_rect(x + o[2] * k, y + o[3] * k, o[4] * k, o[5] * k, p[1] / 255, p[2] / 255, p[3] / 255, 1, o[7] * k)
        elseif what == "text" then
            local p = o[6]
            ui.draw_text_px(x + (o[3] + (o[9] and shift or 0)) * k, y + o[4] * k, o[2], o[5] * k, p[1] / 255, p[2] / 255, p[3] / 255, 1, o[7], o[8])
        elseif what == "icon" then
            with.icon(o[2], x + o[3] * k, y + o[4] * k, o[5] * k, o[6], k)
        elseif what == "picture" then
            if o[7] ~= nil then
                ui.push_clip_rect(x + o[7] * k, y + o[8] * k, o[9] * k, o[10] * k)
            end
            LAYER.image(o[2], x + o[3] * k, y + o[4] * k, o[5] * k, o[6] * k, 1, 1, 1, 1)
            if o[7] ~= nil then
                ui.pop_clip_rect()
            end
        else
            shift = with.button(x + o[2] * k, y + o[3] * k, o[4] * k, k, o[5]) / k
        end
    end
end

return card
