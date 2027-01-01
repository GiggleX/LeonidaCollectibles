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
-- A line with bold names in it (LETTERS.bold).
local function rich_width(text, size, weight)
    if string.find(text, "[\1\2]") == nil then
        return width(text, size, weight)
    end
    local w = 0
    LETTERS.parts(text, function(part, how)
        w = w + width(part, size, how == "bold" and 2 or weight)
    end)
    return w
end
local function fit(text, size, weight, room)
    if string.find(text, "[\1\2]") ~= nil then
        if rich_width(text, size, weight) <= room then
            return text
        end
        text = string.gsub(text, "[\1\2]", "") -- it is cut: without bold names
    end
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
    local out, line, all = {}, "", LETTERS.pieces(LETTERS.bold(text))
    for i = 2, #all, 2 do
        local word = all[i]
        local try = line == "" and word or line .. all[i - 1] .. word
        if line ~= "" and rich_width(try, size, weight) > room then
            line, word = LETTERS.broken(line, word)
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

-- One size for all texts, as on the page of an entry: what is too long is cut, never smaller.
local BODY, LINE, LABEL, LESS = 20, 22, 17, 18
-- d: name, list, far (where it is), high (above or below), found (the word) or nil, colour, icon, text (the game's description), hint, info { { text, all of it } }, facts { { label, value, what = its English label, level } }, bars { name, text, part, gold, done, enough },
-- say(text): in the language, caps(text): in capitals,
-- needs: leonidacollectibles_jobs.of, with the words needed, open ("Not taken"), taken, dark ("Not known") and rest ("and %d more"),
-- parts: leonidacollectibles_hover.unique "card", looks { names, about replacing them }, shop: leonidacollectibles_wide.wears, foot { how, text, key, pad }, flip { count, text, key, pad, id, wide, at, marks = { true: found, false } }, picture { file, w, h }, shape: "wide", "tall" or nil for an entry whose subcategory has pictures.
function card.make(d, k, C)
    local c = card.sized(d, k, C, 3)
    if c.high > 600 and (d.picture ~= nil or d.shape ~= nil) then -- less of the texts, never smaller ones
        c = card.sized(d, k, C, 2)
    end
    if c.high > 1000 then -- else it is higher than the screen
        c = card.sized(d, k, C, 1)
    end
    return c
end
-- The frame and the ground. Returns the place of the last of them in ops: its height, and the frame's, are known at the end.
-- top: the colour the frame starts with, down to that of the theme.
local function ground(ops, w, C, top)
    local edge = C.edge or C.s2
    ops[1] = { "run", 0, 0, w, 0, top or edge, ROUND, edge, 1 }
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
-- shops say that sentence once. Returns where it ends.
local function parts_box(parts, y, ops, C, title, rect, text)
    local left, room = PAD + 12, INNER - 24
    local same = #parts > 1
    for _, p in ipairs(parts) do
        same = same and not p.own and p.below == parts[1].below
    end
    rect(PAD, y, INNER, 0, C.s1, BOX)
    local back, from = #ops, y
    y = y + 8
    text(fit(title, LABEL, 2, room), left, y, LABEL, C.accent, 2)
    y = y + 22
    local function pairs_at(list, wide, right)
        local x = right and left + room - wide or left
        for _, one in ipairs(list) do
            if x > left and x + one.w > left + room + 0.5 then
                x, y = left, y + LINE
            end
            text(one[1], x, y + 1, LESS, C.text)
            text(one[2], x + one.name, y + 1, LESS, one[3] and C.gold or C.loss, 2)
            x = x + one.w + 14
        end
        y = y + LINE
    end
    local function below(what)
        for _, line in ipairs(wrap(what, LESS, 0, room, 2)) do
            text(line, left, y, LESS, C.soft)
            y = y + LESS + 2
        end
    end
    for i, p in ipairs(parts) do
        y = y + (i == 1 and 0 or same and 2 or 6)
        local wide = -14
        for _, one in ipairs(p.pairs) do
            one.name = width(one[1] .. " " .. one[2], LESS, 0) - width(one[2], LESS, 0)
            one.w = one.name + width(one[2], LESS, 2)
            wide = wide + one.w + 14
        end
        text(fit(p.name, 19, 2, room), left, y, 19, C.text, 2)
        local beside = width(p.name, 19, 2) + 14 + wide <= room
        if not beside then
            y = y + LINE
        end
        pairs_at(p.pairs, wide, beside)
        if not same then
            below(p.below)
        end
    end
    if same then
        below(parts[1].below)
    end
    ops[back][5] = y + 8 - from
    return y + 8
end
-- most: how many lines the description, the hint and each part of the info get.
function card.sized(d, k, C, most)
    scale = k
    local c = { k = k, wide = W, ops = {} }
    local ops, y = c.ops, 0
    local say, caps = d.say or tostring, d.caps or string.upper
    local less = BODY
    local function rect(x, top, w, h, colour, round)
        table.insert(ops, { "rect", x, top, w, h, colour, round or 0 })
    end
    local function text(what, x, top, size, colour, weight, align, after)
        if type(what) == "string" and string.find(what, "[\1\2]") ~= nil then -- lines of a longer text: always from the left
            LETTERS.parts(what, function(part, how)
                local w = how == "bold" and 2 or weight or 0
                table.insert(ops, { "text", part, x, top, size, colour, w, 0 })
                x = x + width(part, size, w)
            end)
            return
        end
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
    ground(ops, W, C, mix(C.edge or C.s2, d.colour, 0.75))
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
    ops[#ops + 1] = { "run", EDGE + ROUND, EDGE, W - 2 * EDGE - ROUND, high - EDGE, from, 0, from, 0, 0 } -- up to the edge, where nothing is left of it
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

    if d.picture ~= nil or d.shape ~= nil then
        local p = d.picture
        if p ~= nil and p.h > p.w or p == nil and d.shape == "tall" then -- upright: all of it
            local tall = 246
            local wide = p ~= nil and tall * p.w / p.h or 176
            if p ~= nil then
                table.insert(ops, { "picture", p.file, (W - wide) / 2, y + GAP, wide, tall })
            else
                rect((W - wide) / 2, y + GAP, wide, tall, C.s1)
                icon(d.icon, (W - tall * 0.4) / 2, y + GAP + tall * 0.24, tall * 0.4, C.bar)
            end
            y = y + GAP + tall
        else -- from edge to edge
            local x, wide, tall = EDGE, W - 2 * EDGE, 200
            if p ~= nil then
                local s = math.max(wide / p.w, tall / p.h)
                table.insert(ops, { "picture", p.file, x + (wide - p.w * s) / 2, y + (tall - p.h * s) / 2, p.w * s, p.h * s, x, y, wide, tall })
            else -- as high without one, so that the texts of all entries begin at the same place
                rect(x, y, wide, tall, C.s1)
                icon(d.icon, (W - 80) / 2, y + 42, 80, C.bar)
            end
            y = y + tall
        end
        if p == nil and d.no_picture ~= nil then
            local tall = d.shape == "tall"
            text(fit(d.no_picture, LESS, 0, tall and 168 or INNER), W / 2, tall and y - 72 or y - 64, LESS, C.soft, 0, 1)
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

    -- what is known about it: the same parts in the same order as on the page of an entry
    local function title(what, x, top, colour, room, size)
        text(fit(caps(say(what)), size or LABEL, 2, room), x, top, size or LABEL, colour, 2)
    end
    if d.shop == nil then
        local none = d.text == nil or d.text == ""
        local lines = wrap(none and say("No description available.") or d.text, BODY, 0, INNER - 24, most)
        y = y + GAP
        rect(PAD, y, INNER, 7 + 21 + #lines * LINE + 8, box, BOX)
        title("Description", PAD + 12, y + 7, C.soft, INNER - 24)
        y = y + 28
        for _, line in ipairs(lines) do
            text(line, PAD + 12, y, BODY, none and C.soft or C.text)
            y = y + LINE
        end
        y = y + 8
    end
    local function note(sign, name, all, colour, ground_c) -- a box with a bar and a sign in its colour
        local lines, left = {}, PAD + 41
        for i, one in ipairs(all) do
            for n, line in ipairs(wrap(one[1], BODY, 0, W - PAD - 12 - left, one[2] and 12 or most)) do
                table.insert(lines, { line, i > 1 and n == 1 and 4 or 0 })
            end
        end
        if #lines == 0 then
            return
        end
        local high = 7 + 23 + 8
        for _, line in ipairs(lines) do
            high = high + LINE + line[2]
        end
        y = y + 10
        rect(PAD, y, INNER, high, ground_c, BOX)
        rect(PAD, y, BOX * 2, high, colour, BOX)
        rect(PAD + 4, y, BOX * 2, high, ground_c)
        rect(PAD + 14, y + 9, 17, 17, colour, 8.5)
        text(sign, PAD + 22.5, y + 10, 14, on(colour), 2, 1)
        text(fit(say(name), BODY, 1, W - PAD - 12 - left), left, y + 7, BODY, colour, 1)
        local at = y + 30
        for _, line in ipairs(lines) do
            at = at + line[2]
            text(line[1], left, at, BODY, C.text)
            at = at + LINE
        end
        y = y + high
    end
    if d.hint ~= nil and d.hint ~= "" then
        note("!", "Hint", { { d.hint } }, C.gold, C.warn or box)
    end
    note("i", "Info", d.info or {}, C.accent, box)
    if d.parts ~= nil and #d.parts > 0 then -- what its parts do for the ratings
        y = parts_box(d.parts, y + 10, ops, C, caps(say("Unique parts")), rect, text)
    end
    if d.looks ~= nil then
        y = y + 10
        local room, label = INNER - 24, say("Only for the looks") .. ":"
        local all = width(label .. " " .. d.looks[1], 19, 1)
        local names = all > room and wrap(d.looks[1], 19, 1, room, 2) or {}
        local under = wrap(d.looks[2], LABEL, 0, room, 2)
        local high = 7 + (1 + #names) * 21 + #under * 19 + 7
        rect(PAD, y, INNER, high, mix(box, d.colour, 0.12), BOX)
        text(fit(label, 19, 1, room), PAD + 12, y + 7, 19, bright, 1)
        if #names == 0 then
            text(d.looks[1], PAD + 12 + all - width(d.looks[1], 19, 1), y + 7, 19, C.text, 1)
        end
        local at = y + 28
        for _, line in ipairs(names) do
            text(line, PAD + 12, at, 19, C.text, 1)
            at = at + 21
        end
        for _, line in ipairs(under) do
            text(line, PAD + 12, at, LABEL, C.soft)
            at = at + 19
        end
        y = y + high
    end
    -- what has to be taken here: one line for each thing
    if d.needs ~= nil then
        local n, top = d.needs, 6
        local shown = math.min(#n.rows, top)
        local lines = n.note ~= nil and wrap(n.note, LESS, 0, INNER - 24, 3) or {}
        y = y + 10
        rect(PAD, y, INNER, 35 + shown * 30 + (#n.rows > top and 24 or 0) + #lines * 20 + (#lines > 0 and 5 or 0) + 3, box, BOX)
        local right = W - PAD - 12
        if n.head ~= nil then
            text(n.head, right, y + 8, LESS, n.done and C.good or n.got ~= nil and C.gold or C.soft, 1, 2)
            right = right - width(n.head, LESS, 1) - 10
        end
        title("Needed to complete", PAD + 12, y + 9, C.accent, right - PAD - 12)
        y = y + 35
        for i = 1, shown do
            local o = n.rows[i]
            right = W - PAD - 12
            if i > 1 then
                rect(PAD + 12, y, INNER - 24, 1, C.rule or C.bar)
            end
            local tint = o.tint or C.accent
            rect(PAD + 12, y + 4, 22, 22, tint, 5)
            icon(o.icon, PAD + 15, y + 7, 16, on(tint))
            local state = o.taken and d.taken or o.taken == false and d.open or n.partly and d.dark or nil
            if state ~= nil then
                text(state, right, y + 5, LESS, o.taken and C.good or o.taken == false and C.gold or C.soft, 1, 2)
                right = right - width(state, LESS, 1) - 6
                if o.taken then
                    icon("check", right - 15, y + 8, 15, C.good)
                    right = right - 21
                end
            end
            local what = o.unsure and not o.taken and o.name .. " (?)" or o.name
            text(fit(what, 19, 1, right - PAD - 52), PAD + 44, y + 4, 19, C.text, 1)
            y = y + 30
        end
        if #n.rows > top then
            text(string.format(d.rest, #n.rows - top), PAD + 44, y, LESS, C.soft)
            y = y + 24
        end
        y = y + (#lines > 0 and 5 or 0)
        for _, line in ipairs(lines) do
            text(line, PAD + 12, y, LESS, C.soft)
            y = y + 20
        end
        y = y + 3
    end
    if d.code ~= nil then -- of a safe: hidden until its key is pressed
        local o, right = d.code, W - PAD - 10
        local lines = wrap(o.value, 22, 2, INNER - 24, 2)
        y = y + 10
        rect(PAD, y, INNER, 38 + #lines * 24 + 6, box, BOX)
        if o.pad or o.key ~= nil then
            local wide = o.pad and o.wide or width(o.key, 18, 1) + 20
            local word = fit(o.text, LESS, 0, INNER - 20 - wide - 8 - width(caps(say("Code")), LABEL, 2) - 14)
            right = right - width(word, LESS, 0)
            text(word, right, y + 10, LESS, C.soft)
            right = right - 8 - wide
            if o.pad then
                table.insert(ops, { "button", right, y + 6, 26, o.id })
            else
                rect(right, y + 6, wide, 28, C.bar, KEY)
                text(o.key, right + 10, y + 8, 18, C.text, 1)
            end
        end
        text(caps(say("Code")), PAD + 12, y + 11, LABEL, C.soft, 2)
        for i, line in ipairs(lines) do
            text(line, PAD + 12, y + 37 + (i - 1) * 24, 22, o.on and C.gold or C.soft, 2)
        end
        y = y + 38 + #lines * 24 + 6
    end
    if d.facts ~= nil and #d.facts > 0 then -- always the same ones for all entries of its subcategory
        y = y + 10
        local half = (INNER - 6) / 2
        for i, f in ipairs(d.facts) do
            local w = i == #d.facts and i % 2 == 1 and INNER or half
            local x = PAD + (i % 2 == 1 and 0 or half + 6)
            rect(x, y, w, 56, box, BOX)
            text(fit(caps(f[1]), LABEL, 2, w - 24), x + 12, y + 6, LABEL, C.soft, 2)
            local size = 22
            while size > 17 and width(f[2], size, 2) > w - 24 do
                size = size - 1
            end
            local colour = f[2] == "-" and C.soft or f.what == "Security" and (f.level == "Low" and C.green or f.level == "High" and C.loss or C.gold) or string.sub(f[2], 1, 1) == "$" and C.green or C.text
            text(fit(f[2], size, 2, w - 24), x + 12, y + 26, size, colour, 2)
            y = y + ((i % 2 == 0 or i == #d.facts) and 56 + (i < #d.facts and 6 or 0) or 0)
        end
    end

    -- a clothing store: what each of the two still misses
    if d.shop ~= nil then
        y = y + GAP
        local w, low = (INNER - 14) / 2, y
        for i, one in ipairs(d.shop) do
            local x, at = PAD + (i - 1) * (w + 14), y
            text(one.count, x + w, at, 21, not one.known and C.soft or one.full and C.good or C.gold, 1, 2)
            text(fit(one.name, 21, 1, w - 10 - width(one.count, 21, 1)), x, at, 21, C.text, 1)
            bar(x, at + 26, w, 5, one.part, one.full and C.good or C.gold)
            at = at + 36
            if one.state ~= nil then
                for _, line in ipairs(wrap(one.state, LESS, 0, w, 4)) do
                    text(line, x, at + 3, LESS, C.soft)
                    at = at + 21
                end
            elseif #one.rows > 0 then
                local missing = fit(caps(say("Missing")), 16, 2, w * 0.6)
                text(missing, x + w, at, 16, C.soft, 2, 2)
                title("Kind", x, at, C.soft, w - 8 - width(missing, 16, 2), 16)
                at = at + 20
                for _, o in ipairs(one.rows) do
                    rect(x, at, w, 1, C.rule or C.bar)
                    icon(o.icon, x, at + 3, 17, o.n > 0 and C.soft or C.bar)
                    local far = 15
                    if o.n > 0 then
                        text(string.format("%d", o.n), x + w, at + 2, LESS, C.text, 1, 2)
                        far = width(string.format("%d", o.n), LESS, 1)
                    else
                        icon("check", x + w - 15, at + 4, 15, C.good)
                    end
                    text(fit(o.name, LESS, 0, w - 24 - 8 - far), x + 24, at + 2, LESS, o.n > 0 and C.text or C.soft)
                    at = at + 23
                end
            end
            low = math.max(low, at)
        end
        y = low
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
        if what == "run" then -- from one colour to another: down (1) or across (0), o[10]: how solid the second one is. Round corners: an end of each colour, and VISE's own in between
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
            if ui.draw_rect_gradient == nil or ui.draw_rect_gradient(px, py, w, h, a[1] / 255, a[2] / 255, a[3] / 255, 1, b[1] / 255, b[2] / 255, b[3] / 255, o[10] or 1, o[9]) ~= true then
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
