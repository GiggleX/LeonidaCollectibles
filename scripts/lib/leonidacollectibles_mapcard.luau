-- How a card on the map looks. make() does all the measuring, wrapping and counting once and gives a finished list of
-- pieces; draw() only walks through them. Sizes are for a screen 1080 high. In plain Lua, for tests/test_mapcard.py.
local LAYER = require("leonidacollectibles_layer")
local LETTERS = require("leonidacollectibles_letters")
local card = {}

local W, PAD, GAP = 460, 16, 12
local INNER = W - PAD * 2
local DARK, LIGHT = { 24, 16, 32 }, { 250, 247, 252 }
-- How round a card is: itself, the boxes in it, the keys. The menu is sharp (LOOK in leonidacollectibles_wide), the cards are not.
local ROUND, BOX, KEY = 14, 9, 7
local EDGE = 1.5 -- its frame
local function mix(a, b, part)
    return { a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part }
end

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
    local out, line, all = {}, "", LETTERS.pieces(text)
    for i = 2, #all, 2 do
        local word = all[i]
        local try = line == "" and word or line .. all[i - 1] .. word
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

-- d: name, list, far (where it is), high (above or below), found (the word) or nil, colour, icon, texts, facts { { label, value } }, bars { name, text, part, gold, done, enough },
-- needs: leonidacollectibles_jobs.of, with the words needed, open ("Not taken"), dark ("Not known") and rest ("and %d more"),
-- parts, looks: leonidacollectibles_hover.unique, "card" and "looks", shop { { name, count, part, state, kinds, names } }, foot { how, text, key, pad }, flip { count, text, key, pad, id, wide, at, marks = { true: found, false } }, picture { file, w, h }.
function card.make(d, k, C)
    local c = card.sized(d, k, C, 23)
    for size = 21, 17, -2 do -- smaller letters where it gets too high
        if c.high <= 600 then
            break
        end
        c = card.sized(d, k, C, size)
    end
    return c
end
-- The frame and the ground. Returns the place of the last of them in ops: its height, and the frame's, are known at the end.
local function ground(ops, w, C)
    ops[1] = { "rect", 0, 0, w, 0, C.edge or C.s2, ROUND }
    ops[2] = { "run", EDGE, EDGE, w - 2 * EDGE, 0, C.col1 or C.side, ROUND - EDGE, C.col2 or C.side, 1 }
end
-- Only two lines, for when there is no memory left for a whole card: no wrapping, no picture. The open map never cleans up.
function card.small(name, under, k, C)
    scale = k
    local c = { k = k, ops = {} }
    name, under = fit(name, 25, 2, W - PAD * 2), fit(under, 21, 0, W - PAD * 2)
    c.wide, c.high = math.max(width(name, 25, 2), width(under, 21, 0)) + PAD * 2, 74
    ground(c.ops, c.wide, C)
    c.ops[1][5], c.ops[2][5] = c.high, c.high - 2 * EDGE
    c.ops[3] = { "text", name, PAD, 10, 25, C.text, 2, 0 }
    c.ops[4] = { "text", under, PAD, 39, 21, C.soft, 0, 0 }
    return c
end
-- The parts of a standout or a weapon variant: the name, what it changes, and what shops have. Those that all say the same about
-- shops get one line each, and that sentence once. Returns where it ends.
local function parts_box(parts, y, ops, C, size, rect, text)
    local left, room, big, less = PAD + 12, INNER - 24, size - 1, size - 3
    local same = #parts > 1
    for _, p in ipairs(parts) do
        same = same and not p.own and p.below == parts[1].below
    end
    rect(PAD, y, INNER, 0, C.s1, BOX)
    local back, from = #ops, y
    y = y + 9
    local function pairs_at(list, wide, right)
        local x = right and left + room - wide or left
        for _, one in ipairs(list) do
            if x > left and x + one.w > left + room + 0.5 then
                x, y = left, y + big + 3
            end
            text(one[1], x, y, big, C.text)
            text(one[2], x + one.name, y, big, one[3] and C.gold or C.loss, 2)
            x = x + one.w + 14
        end
        y = y + big + 3
    end
    local function below(what)
        for _, line in ipairs(wrap(what, less, 0, room, 2)) do
            text(line, left, y, less, C.soft)
            y = y + less + 2
        end
    end
    for i, p in ipairs(parts) do
        y = y + (i == 1 and 0 or same and 4 or 8)
        local wide = -14
        for _, one in ipairs(p.pairs) do
            one.name = width(one[1] .. " " .. one[2], big, 0) - width(one[2], big, 0)
            one.w = one.name + width(one[2], big, 2)
            wide = wide + one.w + 14
        end
        text(fit(p.name, big, 2, room), left, y, big, C.text, 2)
        local beside = same and width(p.name, big, 2) + 14 + wide <= room
        if not beside then
            y = y + big + 3
        end
        pairs_at(p.pairs, wide, beside)
        if not same then
            below(p.below)
        end
    end
    if same then
        below(parts[1].below)
    end
    ops[back][5] = y + 10 - from
    return y + 10
end
-- size: of its texts, as the height of a line.
function card.sized(d, k, C, size)
    scale = k
    local c = { k = k, wide = W, ops = {} }
    local ops, y = c.ops, 0
    local less, step = size - 2, size + 3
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
    local function pressed(x, top, w, h, round) -- in the colours of the menu's cursor
        table.insert(ops, { "run", x, top, w, h, C.accent, round, C.accent2 or C.accent, 0 })
    end
    ground(ops, W, C)
    local box = C.s1

    -- the head: the colour of the list runs into the ground, on it the marker, the name, the list and where it is
    local name, weight = 28, 2
    local names = wrap(d.name, name, weight, INNER - 64, 2)
    if #names > 1 then
        name = 25
        names = wrap(d.name, name, weight, INNER - 64, 2)
    end
    local bright = mix(d.colour, C.text, C.text[1] > 128 and 0.35 or 0.6)
    local rest = (d.found and " · " .. d.found or "") .. (d.far ~= nil and d.far ~= "" and " · " .. d.far or "")
    local small = 22
    while small > 18 and width(d.list, small, 1) + width(rest, small, 0) > INNER - 64 do
        small = small - 1
    end
    local all = #names * (name + 2) + small + 2 + (d.high ~= nil and 22 or 0)
    local high = math.max(76, all + 16)
    local ground_c = C.col1 or C.side
    local from = mix(ground_c, d.colour, 0.42)
    ops[#ops + 1] = { "rect", EDGE, EDGE, ROUND * 2, ROUND * 2, from, ROUND - EDGE }
    ops[#ops + 1] = { "rect", EDGE, EDGE + ROUND, ROUND, high - ROUND - EDGE, from, 0 }
    ops[#ops + 1] = { "run", EDGE + ROUND, EDGE, W - 2 * (EDGE + ROUND), high - EDGE, from, 0, ground_c, 0 }
    y = (high - 48) / 2
    rect(PAD - 3, y - 3, 54, 54, DARK, 13)
    rect(PAD, y, 48, 48, d.colour, 10)
    icon(d.icon, PAD + 8, y + 8, 32, on(d.colour))
    if d.found then
        rect(PAD + 33, y - 7, 24, 24, C.good, 12)
        icon("check", PAD + 37, y - 3, 16, on(C.good))
    end
    y = (high - all) / 2 - 1
    for _, line in ipairs(names) do
        text(line, PAD + 64, y, name, C.text, weight)
        y = y + name + 2
    end
    local list = fit(d.list, small, 1, INNER - 64)
    local far = width(list, small, 1)
    text(list, PAD + 64, y, small, bright, 1)
    if rest ~= "" and far + 20 < INNER - 64 then
        text(fit(rest, small, 0, INNER - 64 - far), PAD + 64 + far, y, small, C.soft)
    end
    if d.high ~= nil then
        text(fit(d.high, 20, 0, INNER - 64), PAD + 64, y + small + 2, 20, C.soft)
    end
    y = high

    if d.picture ~= nil then
        local p = d.picture
        if p.h > p.w then -- upright: all of it
            local tall = 246
            table.insert(ops, { "picture", p.file, (W - tall * p.w / p.h) / 2, y + GAP, tall * p.w / p.h, tall })
            y = y + GAP + tall
        else -- from edge to edge
            local x, wide, tall = EDGE, W - 2 * EDGE, 200
            local s = math.max(wide / p.w, tall / p.h)
            table.insert(ops, { "picture", p.file, x + (wide - p.w * s) / 2, y + (tall - p.h * s) / 2, p.w * s, p.h * s, x, y, wide, tall })
            y = y + tall
        end
    end

    local flip = d.flip
    if flip ~= nil then -- a marker for several places: which one this is, and the key for the next
        y = y + GAP
        rect(PAD, y, INNER, 42, box, BOX)
        local right, said = W - PAD - 10, flip.key ~= nil or flip.pad
        if said then
            local free = INNER - 20 - width(flip.count, 21, 2) - 16
            local wide = flip.pad and flip.wide or width(flip.key, 18, 1) + 20
            local word = fit(flip.text, 20, 0, free - wide - 8)
            right = right - width(word, 20, 0)
            text(word, right, y + 10, 20, C.soft)
            right = right - 8 - wide
            if flip.pad then
                table.insert(ops, { "button", right, y + 6, 30, flip.id })
            else
                rect(right, y + 6, wide, 30, C.bar, KEY)
                text(flip.key, right + 10, y + 9, 18, C.text, 1)
            end
        end
        text(flip.count, PAD + 12, y + 9, 21, C.text, 2)
        local x, n = PAD + 12 + width(flip.count, 21, 2) + 14, #(flip.marks or {})
        if n > 1 and n <= 12 and x + n * 18 < right then -- a dot each: found, this one, the others
            for i, found in ipairs(flip.marks) do
                local now = i == flip.at
                rect(x, y + (now and 13 or 15), now and 16 or 12, now and 16 or 12, now and C.accent or found and C.good or C.bar, now and 8 or 6)
                if now then
                    rect(x + 5, y + 18, 6, 6, found and C.good or DARK, 3)
                end
                x = x + (now and 22 or 18)
            end
        end
        y = y + 42
    end

    -- what is known about it
    local most, lines = d.needs ~= nil and #d.needs.rows > 2 and 2 or (d.picture ~= nil or d.needs ~= nil) and 3 or 5, {}
    for i, one in ipairs(d.texts or {}) do
        for n, line in ipairs(wrap(one, size, 0, INNER, i == 1 and (d.long and math.max(most, 5) or most) or d.long and 8 or 3)) do
            table.insert(lines, { line, n == 1 and #lines > 0 })
        end
    end
    if #lines > 0 then
        y = y + GAP - 2
        for _, line in ipairs(lines) do
            y = y + (line[2] and 6 or 0)
            text(line[1], PAD, y, size, C.text)
            y = y + step
        end
    end
    if d.parts ~= nil and #d.parts > 0 then -- what its parts do for the ratings
        y = parts_box(d.parts, y + GAP - 2, ops, C, size, rect, text)
    end
    if d.looks ~= nil then
        y = y + GAP - 2
        local note = wrap(d.looks, less, 0, INNER - 24, 4)
        rect(PAD, y, INNER, #note * (less + 1) + 15, box, BOX)
        for n, line in ipairs(note) do
            text(line, PAD + 12, y + 7 + (n - 1) * (less + 1), less, C.soft)
        end
        y = y + #note * (less + 1) + 15
    end
    -- what has to be taken here: one line for each thing
    if d.needs ~= nil then
        local n, most = d.needs, 6
        local shown = math.min(#n.rows, most)
        local note = n.note ~= nil and wrap(n.note, 16, 0, INNER - 24, 3) or {}
        y = y + GAP
        rect(PAD, y, INNER, (#n.rows > 0 and 40 + shown * 30 or 32) + (#n.rows > most and 24 or 0) + #note * 21 + 6, box, BOX)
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
            rect(x, y, w, 60, box, BOX)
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
            rect(x, y, w, 0, box, BOX)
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
        text(b.text, right, y, less, colour, 2, 2)
        right = right - width(b.text, less, 2) - 8
        if b.done or b.enough then -- all of it, or enough for 100%: as in the menu
            icon("check", right - 18, y + 3, 18, b.done and C.good or C.green)
            right = right - 26
        end
        text(fit(b.name, less, 0, right - PAD - 8), PAD, y, less, C.soft)
        y = y + less + 6
        bar(PAD, y, INNER, 5, b.part, colour)
        y = y + 5
    end

    local foot = d.foot
    if foot ~= nil then
        y = y + GAP
        local x, high, colour, right = PAD, 30, C.text, W - PAD
        local t = foot.more -- the teleport, on the right
        if t ~= nil then
            local w = (t.pad and t.wide or width(t.key, 18, 1) + 20) + 10
            local said = fit(t.text, 20, 0, INNER - w) -- measured once: it is never cut to the room it was measured for
            local all = w + width(said, 20, 0)
            local mine = foot.text == nil and 0 or foot.how == "auto" and 30 + width(foot.text, 20, 0) or (foot.pad and 46 or width(foot.key, 18, 1) + 30) + width(foot.text, 21, 0)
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
                rect(at, top, w - 10, 30, C.bar, KEY)
                text(t.key, at + 10, top + 3, 18, C.text, 1)
            end
            text(said, at + w, top + 2, 20, C.text)
        end
        if foot.text == nil then
            colour = nil
        elseif foot.how == "auto" then
            icon("check", x, y + 4, 20, C.good)
            text(fit(foot.text, 20, 0, right - x - 30), x + 30, y + 2, 20, C.soft)
        else
            local size, weight = 21, 0
            if foot.how == "ask" then
                high, colour, x, weight = 46, C.ink, x + 10, 2
                pressed(PAD, y, INNER, 46, BOX)
            end
            local mid, room = y + (high == 66 and 30 or high) / 2, right - x
            if foot.pad then
                table.insert(ops, { "button", x, mid - 15, 30, foot.id })
                text(fit(foot.text, size, weight, room - 44), x + 10, mid - size * 0.67, size, colour, weight, 0, true)
            else
                local w = width(foot.key, 18, 1) + 20
                if foot.how == "ask" then
                    rect(x, mid - 15, w, 30, C.s1, KEY)
                else
                    pressed(x, mid - 15, w, 30, KEY)
                end
                text(foot.key, x + 10, mid - 12, 18, foot.how == "ask" and C.text or C.ink, 1)
                text(fit(foot.text, size, weight, room - w - 10), x + w + 10, mid - size * 0.67, size, colour, weight)
            end
        end
        y = y + high
    end
    c.high = y + PAD
    ops[1][5], ops[2][5] = c.high, c.high - 2 * EDGE
    return c
end

-- x, y: the card's corner in pixels. with: icon(name, x, y, size, colour, scale), button(x, y, h, scale) -> its width.
function card.draw(c, x, y, with)
    local ui, k, shift = vise.ui, c.k, 0
    for _, o in ipairs(c.ops) do
        local what = o[1]
        if what == "run" then -- from one colour to another: down (1) or across (0). Round corners: an end of each colour, and VISE's own in between
            local a, b, r, down = o[6], o[8], o[7] * k, o[9] == 1
            local px, py, w, h = x + o[2] * k, y + o[3] * k, o[4] * k, o[5] * k
            if r > 0 then
                ui.draw_rect(px, py, down and w or r * 2, down and r * 2 or h, a[1] / 255, a[2] / 255, a[3] / 255, 1, r)
                ui.draw_rect(down and px or px + w - r * 2, down and py + h - r * 2 or py, down and w or r * 2, down and r * 2 or h, b[1] / 255, b[2] / 255, b[3] / 255, 1, r)
                if down then
                    py, h = py + r, h - r * 2
                else
                    px, w = px + r, w - r * 2
                end
            end
            if ui.draw_rect_gradient == nil or ui.draw_rect_gradient(px, py, w, h, a[1] / 255, a[2] / 255, a[3] / 255, 1, b[1] / 255, b[2] / 255, b[3] / 255, 1, o[9]) ~= true then
                ui.draw_rect(px, py, w, h, a[1] / 255, a[2] / 255, a[3] / 255, 1, 0)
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
