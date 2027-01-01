--!nonstrict
-- The setup: one page over the whole menu, shown once in a new installation, once after an update that brings something to choose, and from the
-- settings whenever the player likes. Nothing is changed before the button at the end; "Skip for now" leaves everything as it is.
-- Only loaded when it is needed. In plain Lua, for tests/test_setup.py.
local setup = { on = false }

setup.LINK = "https://fluxer.gg/SzqBWJoo"
-- What to track. set: the settings it stands for. map: these subcategories go on the map and no others, but not after an update.
-- What was collected, the keybinds and the rows below are never touched by it.
setup.PRESETS = {
    { id = "full", name = "100%", icon = "trophy", set = { complete = false, hide_extras = true }, map = { "card", "book", "bookswap", "style", "watch", "flamingo", "playlist", "waink" },
        lines = { "Shows only what 100% requires", "Completionist subcategories are hidden" }, first = "Only collectibles that count for 100% on the map" },
    { id = "all", name = "Completionist", icon = "check", set = { complete = true, hide_extras = false },
        map = { "card", "book", "bookswap", "style", "watch", "flamingo", "playlist", "waink", "tag", "art", "mural", "unique", "clothes", "shoes" }, -- the billboards are in waink
        lines = { "Nothing is hidden, progress in gold" }, first = "All permanent collectibles and clothing stores on the map" },
}
local ABOUT = {
    preset = "A starting point for what the mod shows. You can adjust the tracked subcategories in the menu later. What you have already collected is kept.",
    keep = "What the mod shows stays as it is now. Or pick a preset: it only changes what is shown and hidden. Your map and what you have already collected are kept.",
    none = "Everything stays as it is now. Pick 100% or Completionist to change what the mod shows, and which subcategories are on the map. What you have already collected is kept.",
    warn = "Some things close for good as the story goes on: weapons, clothing, side missions. The mod can warn you this many story missions before, and again when that mission is next. The warning stays until you close it.",
    warn_style = "How the warning looks. Detailed shows one entry at a time, with picture and guide. Compact is a small strip, and the menu key opens the details. Both stay until you close them.",
    meteorites = "Meteorites come back after a while, so there is always one more to find. Should they count for Completionist? They never count for 100%.",
    link = "Questions, ideas and news about the mod, on Fluxer.",
}
local CARE = "A warning can come too early or too late. Entries that are not certain say so. We are working on making the warnings more accurate."
local ICONS = { warn = "clock", warn_style = "clock", story = "story", say = "near", meteorites = "meteorite", preset = "check", link = "discover", go = "check" }

local host = nil
local rows, at, want, preset, mode = {}, 1, {}, 2, "first"
local now = 0 -- the preset the mod is set to already. Choosing it changes nothing

-- with: set, settings (id -> its line: name, hint, choices), L, F, Input, alert, art of the menu (mouse), done (what was chosen -> nothing), leave (skipped), say, now (which
-- of the presets the mod is set to, or nil).
function setup.use(with)
    host = with
end

-- how: "first" (a new installation), "news" (after an update) or "again" (from the settings).
function setup.open(how)
    mode, setup.on, want = how, true, {}
    for _, id in ipairs({ "warn", "warn_style", "story", "say", "meteorites" }) do
        want[id] = host.set[id]
    end
    if how == "first" then
        rows, preset, want.warn = { "preset", "warn", "warn_style", "story", "say", "meteorites", "link", "go" }, 2, 3
    elseif how == "news" then
        rows, preset = { "warn", "warn_style", "meteorites", "preset", "link", "go" }, 0
    else
        rows, preset = { "preset", "warn", "warn_style", "story", "say", "meteorites", "link", "go" }, 0
    end
    now = how == "again" and host.now ~= nil and host.now(setup.PRESETS) or 0
    preset = now ~= 0 and now or preset
    at = how == "news" and 1 or 2
end
function setup.mode()
    return mode
end

-- On the full page the cursor is always on one of the two cards: on the one that is picked, else on the first. That alone picks nothing.
local function under()
    return preset ~= 0 and preset or 1
end
local function unpicked()
    return rows[at] == "preset" and mode ~= "news" and preset == 0
end
local function choice(id) -- which of its choices is picked
    for i, c in ipairs(host.settings[id].choices) do
        if c[1] == want[id] then
            return i
        end
    end
    return 1
end
local function turn(id, by)
    if id == "preset" then
        local low = mode == "news" and 0 or 1 -- 0: keep what there is
        preset = low + ((low == 1 and under() or preset) - low + by) % (#setup.PRESETS + 1 - low)
    elseif host.settings[id] ~= nil then
        local all = host.settings[id].choices
        want[id] = all[(choice(id) - 1 + by) % #all + 1][1]
    end
end

local function finish()
    setup.on = false
    local p = preset ~= now and setup.PRESETS[preset] or nil
    local out = {}
    for id, v in pairs(want) do
        if host.set[id] ~= v then
            out[id] = v
        end
    end
    for id, v in pairs(p ~= nil and p.set or {}) do
        if host.set[id] ~= v then
            out[id] = v
        end
    end
    host.done(out, mode ~= "news" and p ~= nil and p.map or nil, p ~= nil and p.id or "keep")
end
local function skip()
    setup.on = false
    host.leave()
end
local function copy()
    local M = host.mouse
    if M ~= nil and M.can_copy then
        M.copy(setup.LINK, function(ok)
            host.say(host.L(ok and "Link copied" or "The link could not be copied"))
        end)
    end
end

-- On every tick while it is on. M: the mouse, or nil where it can't be used.
function setup.update(M)
    local I = host.Input
    if M ~= nil then
        local l, r, notch = M.take()
        local what, one, two = M.on()
        if l or r or notch ~= 0 then
            I.set_device("keyboard")
        end
        if r then
            skip()
        elseif notch ~= 0 then
            at = math.max(1, math.min(#rows, at + (notch > 0 and -1 or 1)))
        elseif l and what == "preset" then
            preset, at = mode == "again" and preset == one and now or one, 1 -- again: a second click takes it back
        elseif l and what == "setup" then
            local again = at == one
            at = one
            if rows[one] == "go" then
                finish()
            elseif rows[one] == "link" then
                copy()
            elseif two then -- an arrow. The mouse gives false, not nil, where a zone has no second value
                turn(rows[one], two)
            elseif again then
                turn(rows[one], 1)
            end
        elseif l and what == "style" then
            want.warn_style = one
        elseif l and what == "key" then
            I.state.pressed[one] = true
        end
        if not setup.on then
            return
        end
    end
    if I.pressed("up") or I.pressed("down") then
        at = (at - 1 + (I.pressed("down") and 1 or -1)) % #rows + 1
    elseif I.pressed("left") or I.pressed("right") then
        turn(rows[at], I.pressed("right") and 1 or -1)
    elseif I.pressed("back") then
        skip()
    elseif I.pressed("accept") then
        if rows[at] == "link" then
            copy()
        elseif unpicked() then
            preset = under() -- the next press saves
        else
            finish()
        end
    end
end

-- What is to be seen. hint: puts a key at the bottom.
function setup.build(m, hint)
    local L = host.L
    local o = { rows = {}, first = mode ~= "news", preset = preset, cursor = under(), preset_at = nil, style = want.warn_style }
    m.setup = o
    o.title = L(mode == "news" and "What's new" or "Setup")
    o.once = L(mode == "again" and "Everything here is in Settings too." or "Shown once. Everything here can be changed later in Settings.")
    if mode == "first" then
        o.head, o.under = L("What do you want to track?"), L("A starting point. You can adjust the tracked subcategories in the menu later.")
    elseif mode == "again" then
        o.head, o.under = L("What do you want to track?"), L("Nothing changes unless you pick one. It also changes which subcategories are on the map.")
    else
        o.head, o.under = L("New since your last version"), L("Nothing changes unless you change it here.")
    end
    o.second, o.go = L(mode == "again" and "Helpers" or "Helpers that are off at first"), L(mode == "news" and "Continue" or mode == "first" and "Start playing" or "Save")
    for n, id in ipairs(rows) do
        if id == "preset" and mode ~= "news" then
            o.preset_at, o.preset_on = n, n == at
        elseif id == "go" then
            o.go_at, o.go_on = n, n == at
        else
            local r = { nth = n, id = id, icon = ICONS[id], on = n == at }
            if id == "link" then
                r.name, r.value, r.plain = "Fluxer", (string.gsub(setup.LINK, "^https://", "")), true
                r.button = host.mouse ~= nil and host.mouse.can_copy and L("Copy link") or nil
            elseif id == "preset" then
                r.name, r.value = L("Preset"), L(preset == 0 and "Keep my settings" or setup.PRESETS[preset].name)
            else
                r.name, r.value = L(host.settings[id].name), L(host.settings[id].choices[choice(id)][2])
            end
            if mode == "news" and (id == "warn" or id == "warn_style" or id == "meteorites" or id == "preset") then
                r.tag = L(id == "warn" and "Now stays open, with pictures" or "New")
            end
            table.insert(o.rows, r)
        end
    end
    o.presets = {}
    for n, p in ipairs(mode ~= "news" and setup.PRESETS or {}) do
        local lines = { L(p.first) }
        for _, l in ipairs(p.lines) do
            table.insert(lines, L(l))
        end
        o.presets[n] = { name = L(p.name), icon = p.icon, lines = lines }
    end
    o.selected = L("Selected")
    -- the right side: what the picked row does
    local id = rows[at]
    local s = host.settings[id]
    local d = { icon = ICONS[id], chips = {}, id = id }
    if id == "go" or id == "preset" then
        local p = setup.PRESETS[unpicked() and under() or preset]
        d.name, d.icon, d.text = L(p ~= nil and p.name or "Keep my settings"), p ~= nil and p.icon or "check", L(p ~= nil and ABOUT.preset or mode == "again" and ABOUT.none or ABOUT.keep)
        d.chips = { L("Preset") }
        d.lines = {}
        for _, l in ipairs(p ~= nil and p.lines or {}) do
            table.insert(d.lines, L(l))
        end
        if p ~= nil and mode ~= "news" then
            table.insert(d.lines, 1, L(p.first))
        end
    elseif id == "link" then
        d.name, d.text = "Fluxer", L(ABOUT.link)
        d.lines = {}
        d.big = (string.gsub(setup.LINK, "^https://", ""))
        d.button, d.nth = host.mouse ~= nil and host.mouse.can_copy and L("Copy link") or nil, at
    else
        d.name, d.text = L(s.name), L(ABOUT[id] or s.hint or "")
        d.chips = { (id == "warn" or id == "warn_style") and L("Missables") or nil }
        if id ~= "warn_style" then
            table.insert(d.chips, L("Off by default"))
        end
        if ABOUT[id] == nil then
            d.about = L(s.choices[choice(id)][3] or "")
            d.word = L(s.choices[choice(id)][2])
        end
        if id == "warn" then
            d.care, d.preview = L(CARE), want.warn_style
        elseif id == "warn_style" then
            d.styles = {}
            for n, c in ipairs(s.choices) do
                d.styles[n] = { id = c[1], name = L(c[2]), on = c[1] == want.warn_style }
            end
        end
    end
    d.preview_word = L("Preview")
    o.detail = d
    hint(m.left, "up", "Navigate")
    if id ~= "go" and id ~= "link" then
        hint(m.left, "left", "Change")
    end
    local M = host.mouse
    if id == "link" then
        hint(m.left, "accept", "Copy link", not (M ~= nil and M.can_copy))
    else
        table.insert(m.left, { key = host.Input.name("accept"), text = unpicked() and L("Select") or o.go, act = "accept" })
    end
    hint(m.right, "back", "Skip for now")
end

-- Drawing. K: the tools of the wide menu; p: x, y, w (the menu), side (where the right column begins), right (how wide it is), bottom.
local ROW_H = 46
-- A button. lit: it stands in the picked row, which has the accent's colour itself.
local function button(K, C, text, x, y, w, h, lit)
    if lit then
        K.rect(x, y, w, h, C.ink, K.LOOK.box)
    else
        K.picked(x, y, w, h, C, K.LOOK.box)
    end
    local size = h > 36 and K.ENTRY or K.FAR
    K.write(text, x + w / 2, y + h / 2 - size * K.CAPS, size, lit and C.accent2 or C.ink, 1, 1)
end
function setup.draw(m, K, C, p)
    local o = m.setup
    local pen, e = K.pen(), K.LOOK.edge
    -- the band at the top
    local bx, by, bw, bh = p.x + 4, p.y + 4, p.w - 8, 50
    K.shade(bx, by, bw, bh, C.head, C.head2)
    K.notice.logo(pen, C, bx + 12, by + 11, 28, 21, 8)
    local lx = bx + 12 + K.width("LEONIDA", 21, 2) + 26 + K.width("COLLECTIBLES", 21, 2) + 22
    local once = K.write(o.once, bx + bw - 14, by + 25 - K.SMALL * K.CAPS, K.SMALL, C.soft, 0, 2)
    K.write(o.title, lx, by + 25 - K.TITLE * K.CAPS, K.TITLE, C.text, 1, 0, bx + bw - once - 40 - lx)
    local top = by + bh + 4
    K.panel(p.x + 4, top, p.side - p.x - 8, p.bottom - top - 4, C)
    K.panel(p.side, top, p.right - 4, p.bottom - top - 4, C)
    -- on the left
    local x, w = p.x + 22, p.side - p.x - 44
    local y = top + 14
    K.write(o.head, x, y, K.TITLE, C.text, 1, 0, w)
    y = y + 28
    K.write(o.under, x, y, K.FAR, C.soft, 0, 0, w)
    y = y + 34
    if o.first then
        local cw = (w - 12 * (#o.presets - 1)) / #o.presets
        local wraps, high = {}, 0
        for n, one in ipairs(o.presets) do
            wraps[n] = {}
            local h = 62
            for i, line in ipairs(one.lines) do
                wraps[n][i] = K.lines_of(line, K.FAR, cw - 50)
                h = h + #wraps[n][i] * 24 + 3
            end
            high = math.max(high, h + 12)
        end
        for n, one in ipairs(o.presets) do
            local cx, on = x + (n - 1) * (cw + 12), o.preset == n
            if on then
                K.rect(cx, y, cw, high, o.preset_on and C.text or C.accent, K.LOOK.box)
                K.rect(cx + 2, y + 2, cw - 4, high - 4, K.mix(C.s1, C.accent, 0.16), 1)
            else
                if o.preset_on and o.cursor == n then -- none is picked yet
                    K.rect(cx - 2, y - 2, cw + 4, high + 4, C.accent, K.LOOK.box)
                end
                K.rect(cx, y, cw, high, C.s1, K.LOOK.box)
            end
            K.zone("preset", cx, y, cw, high, n)
            if on then
                K.picked(cx + 14, y + 12, 44, 44, C, K.LOOK.box)
            else
                K.rect(cx + 14, y + 12, 44, 44, C.col1, K.LOOK.box)
            end
            K.icon(one.icon, cx + 21, y + 19, 30, on and C.ink or C.accent)
            local tag = 0
            if on then
                tag = K.width(o.selected, 18, 1) + 16
                K.rect(cx + cw - 12 - tag, y + 23, tag, 22, C.accent, 2)
                K.write(o.selected, cx + cw - 4 - tag, y + 34 - 18 * K.CAPS, 18, C.ink, 1)
            else
                tag = 20
                K.rect(cx + cw - 32, y + 24, 20, 20, C.soft, 10)
                K.rect(cx + cw - 30, y + 26, 16, 16, C.s1, 8)
            end
            K.write(one.name, cx + 70, y + 34 - K.TITLE * K.CAPS, K.TITLE, C.text, 1, 0, cw - 92 - tag)
            local ly = y + 64
            for _, lines in ipairs(wraps[n]) do
                K.icon("check", cx + 14, ly + 4, 17, C.good)
                for i, line in ipairs(lines) do
                    K.write(line, cx + 38, ly + (i - 1) * 24, K.FAR, C.text)
                end
                ly = ly + #lines * 24 + 3
            end
        end
        y = y + high + 14
        K.write(o.second, x, y, K.TITLE, C.text, 1, 0, w)
        y = y + 34
    end
    for _, r in ipairs(o.rows) do
        if r.on then
            K.picked(x, y, w, ROW_H, C, K.LOOK.box)
        else
            K.rect(x, y, w, ROW_H, C.s1, K.LOOK.box)
        end
        K.zone("setup", x, y, w, ROW_H, r.nth)
        local ink, mid = r.on and C.ink or C.text, y + ROW_H / 2
        K.icon(r.icon, x + 14, mid - 13, 26, r.on and C.ink or C.accent)
        local right = x + w - 14
        if r.plain then
            if r.button ~= nil then
                local bw = K.width(r.button, K.FAR, 1) + 32
                button(K, C, r.button, x + w - 8 - bw, y + 7, bw, ROW_H - 14, r.on)
                right = x + w - 8 - bw - 16
            end
            right = right - K.write(r.value, right, mid - K.ROW * K.CAPS, K.ROW, r.on and C.ink or C.accent, 1, 2) - 14
        else
            local vw = math.max(150, K.width(r.value, K.ROW, 1) + 20)
            K.icon("forth", right - 18, mid - 9, 18, r.on and C.ink or C.soft)
            K.write(r.value, right - 24 - vw / 2, mid - K.ROW * K.CAPS, K.ROW, ink, 1, 1)
            K.icon("back", right - 48 - vw, mid - 9, 18, r.on and C.ink or C.soft)
            K.zone("setup", right - 24, y, 38, ROW_H, r.nth, 1)
            K.zone("setup", right - 58 - vw, y, 38, ROW_H, r.nth, -1)
            right = right - 62 - vw
        end
        local tag = r.tag ~= nil and K.width(r.tag, 18, 1) + 16 or 0
        local nw = K.write(r.name, x + 54, mid - K.ENTRY * K.CAPS, K.ENTRY, ink, 1, 0, right - x - 54 - tag - 12)
        if r.tag ~= nil and x + 68 + nw + tag <= right then
            K.rect(x + 68 + nw, mid - 11, tag, 22, r.on and C.ink or C.gold, 2)
            K.write(r.tag, x + 76 + nw, mid - 18 * K.CAPS, 18, r.on and C.accent2 or C.side, 1)
        end
        y = y + ROW_H + 5
    end
    local gw = math.max(170, K.width(o.go, K.ENTRY, 1) + 56)
    y = y + 8
    if o.go_on then
        K.picked(x + w - gw, y, gw, 44, C, K.LOOK.box)
    else
        K.frame(x + w - gw, y, gw, 44, C, C.s1, K.LOOK.box, C.accent, 1)
    end
    K.zone("setup", x + w - gw, y, gw, 44, o.go_at)
    K.write(o.go, x + w - gw / 2, y + 22 - K.ENTRY * K.CAPS, K.ENTRY, o.go_on and C.ink or C.text, 1, 1)
    setup.ends = y + 44 -- for the tests
    -- on the right
    local d = o.detail
    local dx, dw = p.side + 14, p.right - 32
    K.shade(p.side + e, top + e, p.right - 4 - 2 * e, 84, K.mix(C.col1, C.accent, 0.35), C.under, true)
    K.picked(dx, top + 17, 52, 52, C, K.LOOK.box)
    K.icon(d.icon, dx + 8, top + 25, 36, C.ink)
    local names = K.lines_of(d.name, K.TITLE, dw - 66, 1)
    local ny = top + (#d.chips > 0 and 12 or 43 - #names * 13)
    for i = 1, math.min(2, #names) do
        K.write(names[i], dx + 66, ny, K.TITLE, C.text, 1, 0, dw - 66)
        ny = ny + 26
    end
    local cx = dx + 66
    for _, chip in ipairs(#names < 2 and d.chips or {}) do
        local cw = K.width(chip, K.SMALL, 1) + 20
        if cx + cw <= dx + dw then
            K.rect(cx, ny + 6, cw, 25, C.s2, 2)
            K.write(chip, cx + 10, ny + 18.5 - K.SMALL * K.CAPS, K.SMALL, C.text, 1)
            cx = cx + cw + 6
        end
    end
    local dy = top + 96
    local function text(words, c, size)
        for _, line in ipairs(K.lines_of(words, size or K.FAR, dw)) do
            K.write(line, dx, dy, size or K.FAR, c or C.text)
            dy = dy + (size or K.FAR) + 3
        end
    end
    text(d.text)
    for _, line in ipairs(d.lines or {}) do
        dy = dy + 6
        K.icon("check", dx, dy + 4, 17, C.good)
        for _, one in ipairs(K.lines_of(line, K.FAR, dw - 26)) do
            K.write(one, dx + 26, dy, K.FAR, C.text)
            dy = dy + 24
        end
    end
    if d.big ~= nil then
        dy = dy + 14
        K.write(d.big, dx, dy, K.ENTRY, C.accent, 1, 0, dw)
        dy = dy + 38
        if d.button ~= nil then
            local bw = K.width(d.button, K.ENTRY, 1) + 48
            button(K, C, d.button, dx, dy, bw, 42, false)
            K.zone("setup", dx, dy, bw, 42, d.nth)
            dy = dy + 42
        end
    end
    if d.about ~= nil then
        dy = dy + (d.text ~= "" and 12 or 0)
        K.write(d.word, dx, dy, K.FAR, C.accent, 1, 0, dw)
        dy = dy + 26
        text(d.about)
    end
    if d.preview ~= nil then
        local compact = d.preview == "compact"
        dy = dy + 12
        K.write(d.preview_word, dx, dy, K.FAR, C.accent, 1, 0, dw)
        dy = dy + 30
        dy = dy + setup.show(K, C, d.preview, dx, dy, compact and dw / 460 or dw / 640)
    end
    for _, s in ipairs(d.styles or {}) do
        local z = s.id == "compact" and (dw - 24) / 460 or (dw - 24) / 640 * 0.86
        local _, h = host.alert.sample(pen, C, s.id)
        dy = dy + 12
        local high = 36 + h * z + 12
        K.rect(dx, dy, dw, high, s.on and C.accent or C.s1, K.LOOK.box)
        if s.on then
            K.rect(dx + 2, dy + 2, dw - 4, high - 4, K.mix(C.s1, C.accent, 0.14), 1)
        end
        K.zone("style", dx, dy, dw, high, s.id)
        K.rect(dx + 12, dy + 9, 18, 18, s.on and C.accent or C.soft, 9)
        K.rect(dx + 14, dy + 11, 14, 14, C.s1, 7)
        if s.on then
            K.rect(dx + 17, dy + 14, 8, 8, C.accent, 4)
        end
        K.write(s.name, dx + 40, dy + 18 - K.ROW * K.CAPS, K.ROW, C.text, 1, 0, dw - 60)
        setup.show(K, C, s.id, dx + 12, dy + 36, z)
        dy = dy + high
    end
    if d.care ~= nil then
        local all = K.lines_of(d.care, K.SMALL, dw - 28)
        dy = dy + 14
        K.rect(dx, dy, dw, #all * 23 + 16, C.warn)
        K.rect(dx, dy, 4, #all * 23 + 16, C.gold)
        for i, line in ipairs(all) do
            K.write(line, dx + 16, dy + 7 + (i - 1) * 23, K.SMALL, C.text)
        end
        dy = dy + #all * 23 + 16
    end
    setup.ends_right = dy
end
-- An example of the warning, smaller. Returns how high it is.
function setup.show(K, C, style, x, y, z)
    local pen, h = K.pen(), 0
    K.scaled(z, function()
        local _, high = host.alert.sample(pen, C, style, x / z, y / z)
        h = high * z
    end)
    return h
end

return setup
