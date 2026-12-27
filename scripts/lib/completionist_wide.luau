--!nonstrict
-- The wide menu: lists on the left, their entries in the middle, the picked one with picture and details on the right.
-- Added for Leonida Collectibles. The menu itself (lists, ticks, routes, settings) stays completionist.luau's:
-- this only says what the keys do here (wide.update), writes down what is to be seen (wide.build, on the tick) and draws it
-- (wide.frame, on every frame of VISE's layer, where no natives work and the writing can be measured).
-- Which lists are on which page comes from completionist_lines.luau and is not known here.
local wide = { layer = 0, model = nil, focus = "lists" }

local X, Y, W, H = 210, 130, 1500, 820 -- on a screen 1920 x 1080
local WIDEST = 1600 -- the panel gets this wide when the tabs need it (another language, more tabs)
local TOP, FOOT = 64, 46
local LEFT = 384 -- how wide the lists are
local RIGHT = 456 -- how wide the details are
local MID, SIDE = X + LEFT, X + W - RIGHT -- where the entries and the details begin
local HIGH = Y + H - FOOT -- the end of the lists and entries
local LIST_TOP, FROM_TOP = TOP + 110, TOP + 100
local LIST_Y, LIST_H, GROUP_H = Y + LIST_TOP, 54, 28
local FROM_X, FROM_Y, ROOM = MID + 12, Y + FROM_TOP, W - LEFT - RIGHT - 32
local SET_H, BIND_H, NOTE_H = 48, 74, 66 -- the settings, their keybinds and the box below both
local more = 0 -- a list's line of text may need a second line: then its entries begin lower
local GROUPS = { "Needed for 100%", "Completionist only", "Stunts by kind" } -- the parts of a page
local KIND = { -- how entries look: how many in a row, their picture, the gap
    tiles = { n = 3, w = 512, h = 288, gap = 8 },
    cards = { n = 4, w = 286, h = 400, gap = 8 },
    rows = { n = 1, gap = 5 },
    pairs = { n = 2, gap = 5 }, -- rows, two side by side
}
local CARS_H = 50 -- the two buttons above the vehicles
local CAPTION = 58 -- the two lines below a picture
local ROW_H, NAME_ROOM = 56, 243 -- an entry without a picture, and how long its name may be with two side by side
-- Every surface is solid: with any alpha the game shines through, also with one close to 1.
-- head, tab: the top bar and its closed tabs. side: the lists, the details, the bottom bar. mid: the entries.
-- s1: every row and box. s2: the open list, the picked row without focus, the keys. bar: the empty part of a bar.
local SOLID = {
    vice = "3e1a58 4f2d67 0f0b1a 1b1628 2b2638 3d3849 4f4a5a ff5c9e 1e0e28 f6f0fa b2a6c2 ffce54 5fd38a",
    tide = "0a3a52 1e4b61 07121d 101f2c 202e3b 32404c 44525d 3ecde2 051c2a ecf7fa 96b4c2 ffd666 5fd38a",
    dusk = "70262e 7d383f 1b0e15 2b1922 3a2931 4b3b41 5d4d52 ff924a 301212 fff3ea d0aca4 ffce54 5fd38a",
    paper = "ffdeaa ffedd0 fcedd5 faf4e8 fefcf9 fde9c9 d9d2cb c92c5c fffaf4 2c2034 685a6c 8f5c00 1d7a3e",
    night = "1a1a1e 2e2e31 060608 0f0f11 202022 323234 454547 f4f4f6 0e0e12 f4f4f6 a2a2aa ffce54 5fd38a",
    ember = "24130c 372720 080809 111113 212122 343334 464646 ff6a1a 0c0c0e f2f0ec 9d9ba2 ffc53d 5fd38a",
}
local PARTS = { "head", "tab", "side", "mid", "s1", "s2", "bar", "accent", "ink", "text", "soft", "gold", "green" }
-- The second colours of what runs from one to another: the accent's and the top bar's.
local SECOND = { vice = "ff9a4d 8a2060", tide = "6ff0b4 0f7a86", dusk = "ffd05c a8482c", paper = "b8421f ffc98f", night = "c4c4d0 3a3a42", ember = "ffb02e 6b2a0e" }
local PER_FRAME = 4 -- pictures that are asked for at once

local host, M = nil, nil -- M: the mouse, where the add-on is (completionist_mouse)
local solid, solid_of = nil, nil
local function rgb(hex)
    return { tonumber(string.sub(hex, 1, 2), 16), tonumber(string.sub(hex, 3, 4), 16), tonumber(string.sub(hex, 5, 6), 16) }
end
local function mix(a, b, part)
    return { a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part }
end
local function colours()
    local id = SOLID[host.set.theme] ~= nil and host.set.theme or "vice"
    if solid_of ~= id then
        solid, solid_of = {}, id
        local n = 0
        for hex in string.gmatch(SOLID[id], "[0-9a-f]+") do
            n = n + 1
            solid[PARTS[n]] = rgb(hex)
        end
        local a, b = string.match(SECOND[id], "(%S+) (%S+)")
        solid.accent2, solid.head2 = rgb(a), rgb(b)
        solid.side1, solid.mid1 = mix(solid.side, solid.head, 0.5), mix(solid.mid, solid.head, 0.3)
        solid.card0, solid.box = mix(solid.head, { 255, 255, 255 }, 0.1), mix(solid.s1, solid.head, 0.4) -- the top of a card, and the boxes on it
        solid.card1, solid.card2 = mix(solid.side, solid.head, 0.88), mix(solid.side, solid.mid, 0.25)
        solid.shut = id == "paper" and { 255, 255, 255, 0.4 } or { 0, 0, 0, 0.24 } -- a closed tab, on the top bar
    end
    solid.good = host.C.good
    return solid
end
local art = nil -- icon name -> its cell
local place, place_of = 1, nil -- which of its places an entry shows
local settle, moved = 0, 99 -- how long the list of the picked row still waits, and since when the last row was picked
local scroll, line_top = 0, 0
local armed = {} -- R3 and L3 count when they are let go, and only alone
local sure, sure_age = nil, 0 -- the entry teleport was pressed on once, and for how long that counts
local taps = {} -- the stick buttons let go now
local toast, toast_age = nil, 0
local kinds = {} -- list -> how its entries look

function wide.use(with)
    host, M = with, with.mouse
    art = {}
    for i, name in ipairs(with.art.names) do
        art[name] = i - 1
    end
    art.vault = art.safe
end

-- Is VISE's layer there and able to draw this? If not, the narrow menu shows.
function wide.on()
    return host ~= nil and host.set.wide ~= false and wide.ready == true and wide.layer < 30
end

function wide.say(text)
    toast, toast_age = text, 0
end

-- What the entries are ----------------------------------------------------------------------

-- Tiles when a list has pictures. Lists of lists stay rows: their entries are of all kinds.
local function kind_of(cat)
    if cat.mixed or cat.missions or cat.shop then
        return "rows"
    end
    if kinds[cat.id] == nil then
        local how = "rows"
        for _, s in ipairs(cat.spots) do
            local file, w, h = host.picture(s.item or s.id)
            if file ~= nil then
                how = h > w and "cards" or "tiles"
                break
            end
        end
        kinds[cat.id] = how
    end
    return kinds[cat.id]
end
-- Two rows side by side, if every name has room there. Nothing can be measured on the tick: this guesses rather too wide,
-- and what turns out to be cut all the same when it is drawn (tight) goes back to one.
local WIDE_LETTERS, SLIM_LETTERS = "[mwMW%%@]", "[iljtfrI'%.,:;!%-%(%) |]"
local tight = {}
local function long(name)
    local n = #(string.gsub(name, "[\xC2-\xDF][\x80-\xBF]", "a"))
    local _, big = string.gsub(name, WIDE_LETTERS, "")
    local _, caps = string.gsub(name, "[A-Z0-9]", "")
    local _, slim = string.gsub(name, SLIM_LETTERS, "")
    return n * 11.6 + big * 6 + caps * 1.6 - slim * 5.6
end
local looked = {} -- the answer for the list as it is: asked on every tick
local function look_of(cat, list)
    local how = kind_of(cat)
    if how ~= "rows" or tight[cat.id] then
        return how
    end
    local n, lang = #list, host.set.language
    if looked.cat ~= cat or looked.n ~= n or looked.first ~= list[1] or looked.last ~= list[n] or looked.lang ~= lang then
        looked.cat, looked.n, looked.first, looked.last, looked.lang = cat, n, list[1], list[n], lang
        looked.how = "pairs"
        for _, s in ipairs(list) do
            if not s.head and (host.linked.special[s.id] ~= nil and host.linked.places(s.id) ~= nil or long(host.linked.title(s.name)) > NAME_ROOM) then
                looked.how = "rows"
                break
            end
        end
    end
    return looked.how
end
wide.kind_of = kind_of

-- Where each entry goes: headings take a line of their own. Returns the whole height.
local at = {}
local function lay(list, how)
    local k = KIND[how]
    local w = (ROOM - (k.n - 1) * k.gap) / k.n
    local h = (how == "rows" or how == "pairs") and ROW_H or math.floor(w * k.h / k.w) + CAPTION
    local col, y = 0, 0
    for i, s in ipairs(list) do
        local a = at[i] or {}
        at[i] = a
        if s.head then
            if col > 0 then
                y, col = y + h + k.gap, 0
            end
            a.x, a.y, a.w, a.h = 0, y, ROOM, s.fold and 54 or 34
            y = y + (s.fold and 59 or 38)
        else
            a.x, a.y, a.w, a.h = col * (w + k.gap), y, w, h
            col = col + 1
            if col == k.n then
                y, col = y + h + k.gap, 0
            end
        end
    end
    for i = #at, #list + 1, -1 do
        at[i] = nil
    end
    return col > 0 and y + h or math.max(0, y - k.gap)
end
wide.lay, wide.at = lay, at

-- The entry one step away from i: "up" and "down" keep the column as far as they can. nil: there is none.
local function step(list, i, way)
    local now = at[i]
    if now == nil then
        return nil
    end
    local by = (way == "right" or way == "down") and 1 or -1
    local k = i + by
    if way == "left" or way == "right" then
        return list[k] ~= nil and not list[k].head and at[k].y == now.y and k or nil
    end
    while list[k] ~= nil and (list[k].head and not list[k].fold or at[k].y == now.y) do
        k = k + by
    end
    if list[k] == nil then
        return nil
    end
    local row, best = at[k].y, k
    while list[k] ~= nil and not list[k].head and at[k].y == row do
        if math.abs(at[k].x - now.x) < math.abs(at[best].x - now.x) then
            best = k
        end
        k = k + by
    end
    return best
end
wide.step = step

-- The places of an entry, the closest first, and the one it shows.
local function places(s)
    local ids = host.linked.places(s.id)
    if ids == nil then
        place, place_of = 1, s
        return nil, s
    end
    if place_of ~= s then
        place, place_of = 1, s
        s.places = {}
        for _, o in ipairs(s.cat.spots) do
            for _, id in ipairs(ids) do
                if o.id == id then
                    table.insert(s.places, o)
                    o.far_now = host.distance(o)
                end
            end
        end
        table.sort(s.places, function(a, b)
            return a.far_now < b.far_now
        end)
    end
    return s.places, s.places[place] or s
end

-- The keys ----------------------------------------------------------------------------------

-- A stick's button is also part of shortcuts such as R3 with the D-pad: it counts once it is let go, and only on its own.
local function tap(action)
    local I = host.Input
    if I.device() ~= "pad" then
        return I.pressed(action)
    end
    if I.pressed(action) then
        armed[action] = true
    end
    if I.held("up") or I.held("down") or I.held("left") or I.held("right") or I.held(action == "code" and "next" or "code") then
        armed[action] = nil
    end
    if armed[action] and not I.held(action) then
        armed[action] = nil
        return true
    end
    return false
end

-- The narrow menu's own code does the rest: it gets this one key.
local function hand_over(action, dt)
    local p = host.Input.state.pressed
    table.clear(p)
    p[action] = true
    return host.old(dt)
end

-- Pages without lists (settings, trophies, the map): rows from the left to the details, worked by the narrow menu's code.
local function plain(page)
    if page.tab then
        return false
    end
    local n = 0
    for _, l in ipairs(page.lines) do
        n = n + (l.cat ~= nil and not l.set and 1 or -1)
    end
    return n < 0
end
wide.plain = plain

-- To the closest entry that is still to find. A closed set opens for it.
local function go_near(cat)
    local near, k = host.nearest(cat), nil
    if near == nil then
        return
    end
    host.set_target(near)
    wide.say(host.F("Route set to %s", host.linked.title(near.name)))
    local head = host.folds.head(near)
    if head ~= nil then
        head.open, host.folds.last = true, near
        host.build()
    end
    local _, _, _, list = host.state()
    for n, o in ipairs(list) do
        k = o == near and n or k
    end
    if k ~= nil then
        host.pick(k)
    end
end

-- Trading cards under their sets, or all in one list.
local function switch_sets(cat, s)
    local folds, on = host.folds, not host.folds.on(cat)
    host.by_set(on)
    folds.off[cat.id] = not on or nil
    if s ~= nil and s.fold then
        s = nil
    elseif s ~= nil and on then
        folds.head(s).open = true
    end
    folds.last, scroll = s, 0
    host.build()
    local _, _, _, list = host.state()
    local k = 1
    for n, o in ipairs(list) do
        k = o == s and n or k
    end
    if host.at() ~= "line" then
        host.pick(k)
    end
end

-- The keybinds beside the settings: which cell is picked, nil while the settings are.
local cell = nil
local function board(dt, page, line)
    local I, B = host.Input, host.binds
    if cell == nil then
        if I.pressed("right") or I.pressed("accept") and line ~= nil and line.page == "Keybinds" then
            cell = { row = 1, col = I.device() == "pad" and "pad" or "key" }
            return true
        end
        return host.old(dt)
    end
    if I.pressed("up") or I.pressed("down") then
        cell.row = (cell.row - 1 + (I.pressed("down") and 1 or -1)) % B.count() + 1
    elseif I.pressed("right") then
        cell.col = "pad"
    elseif I.pressed("left") and cell.col == "pad" and B.rows[cell.row].pad ~= nil then
        cell.col = "key"
    elseif I.pressed("left") or I.pressed("back") then
        cell = nil
        return true
    elseif I.pressed("accept") then
        B.next(B.rows[cell.row][cell.col] or B.rows[cell.row].key)
    end
    return true
end

-- The mouse, before the keys. What it can say with a key it only presses; true: the tick is done.
local BOARD = 584 -- where the keybinds begin beside the settings
local function mouse_turn()
    local I = host.Input
    for _ in pairs(I.state.pressed) do
        M.shown = false -- keys or a controller again
        break
    end
    local l, r, notch = M.take()
    if not l and not r and notch == 0 then
        return false
    end
    local press = I.state.pressed
    if r then
        press.back = true
        return false
    end
    local page_i, line_i, cat, list, i = host.state()
    local page = host.PAGES[page_i]
    if notch ~= 0 and not l then
        local way, x = notch > 0 and "up" or "down", M.place() - X
        if host.asking() ~= nil or host.search.wanted then
            return false
        elseif page.binds and cat == nil then
            cell = x >= BOARD and (cell or { row = 1, col = "key" }) or nil
        elseif not page.first and not plain(page) and host.cars.panel == nil then
            if x < LEFT and host.at() == "spot" then
                host.to("line")
                return true
            elseif x >= LEFT and host.at() == "line" and cat ~= nil and #list > 0 then
                host.to("spot")
                host.pick(1)
                return true
            end
        end
        press[way] = true
        return false
    end
    local what, one, two = M.on()
    if what == "key" then
        press[one] = true
    elseif what == "tab" and one ~= page_i and host.PAGES[one] ~= nil then
        wide.reset()
        host.go(host.PAGES[one], nil)
        return true
    elseif what == "home" then
        host.home.col, host.home.row = one, two
        press.accept = true
    elseif what == "row" then
        cell = nil
        if one == host.row() then
            press.accept = true
            return false
        end
        host.row_to(one)
        return true
    elseif what == "bind" then
        if cell ~= nil and cell.row == one and cell.col == two then
            press.accept = true
            return false
        end
        cell = { row = one, col = two }
        return true
    elseif what == "line" and page.lines[one] ~= nil then
        if one == line_i then
            if host.at() == "line" then
                press.accept = true
                return false
            end
            host.to("line")
            return true
        end
        host.to("line")
        host.shut()
        host.line(one)
        settle, scroll, sure = 0, 0, nil
        return true
    elseif what == "entry" and list[one] ~= nil then
        local again = host.at() == "spot" and one == i
        host.to("spot")
        host.pick(one)
        if again or list[one].fold then
            press.accept = true
            return false
        end
        sure = nil
        host.missions.forget()
        return true
    elseif what == "filter" then
        host.filter(one)
        scroll = 0
        return true
    elseif what == "cell" and host.cars.panel ~= nil then
        host.cars.panel.part, host.cars.panel.i = one, two
        press.accept = true
    end
    return false
end

function wide.reset() -- another page, or the menu opened
    cell = nil
    settle, scroll, line_top, sure, place_of = 0, 0, 0, nil, nil
    armed = {}
    host.missions.forget()
    host.cars.shut()
end

function wide.update(dt)
    local I = host.Input
    if M ~= nil and M.live and wide.on() and mouse_turn() then
        return true
    end
    for _, action in ipairs({ "next", "sets", "reveal", "code" }) do
        taps[action] = tap(action)
    end
    sure_age = sure_age + dt
    if sure_age > 4 then
        sure = nil
    end
    toast_age = toast_age + dt
    local page_i, line_i, cat, list, i, filter = host.state()
    if host.asking() ~= nil or host.search.wanted then
        return host.old(dt)
    end
    if I.pressed("tab_left") or I.pressed("tab_right") then
        wide.reset()
        return host.old(dt)
    end
    local page = host.PAGES[page_i]
    local lines = page.lines
    if page.binds and cat == nil then
        return board(dt, page, lines[line_i])
    end
    if not page.first and plain(page) and (cat == nil or cat ~= host.search.cat) then
        return host.old(dt)
    end
    if page.first then
        for _, way in ipairs({ "up", "down", "left", "right" }) do
            if I.pressed(way) then
                host.home.move(way)
                return true
            end
        end
        if I.pressed("back") then
            return false
        elseif I.pressed("accept") then
            local to = host.home.picked()
            if to ~= nil then
                wide.reset()
                host.go(to.page, to.line)
            end
        end
        return true
    end
    local line = lines[line_i]
    local cars = host.cars
    if cars.panel ~= nil and cars.on(cat) then -- nothing else counts while it is open
        if taps.sets or I.pressed("back") then
            cars.shut()
        elseif I.pressed("accept") then
            local was = list[i]
            cars.choose()
            host.build()
            local k = 1
            for n, o in ipairs(host.list()) do
                k = o == was and n or k
            end
            scroll = 0
            host.pick(k)
        else
            for _, way in ipairs({ "up", "down", "left", "right" }) do
                if I.pressed(way) then
                    cars.move(way)
                    break
                end
            end
        end
        return true
    end
    if host.at() == "line" then
        local own = line ~= nil and host.lists[line.cat or ""] or nil
        if I.pressed("up") or I.pressed("down") then
            host.shut()
            host.line((line_i - 1 + (I.pressed("down") and 1 or -1)) % #lines + 1)
            settle, scroll = moved < 0.25 and 0.09 or 0, 0 -- a single step opens its list at once, a quick run waits
            moved = 0
            return true
        end
        settle, moved = settle - dt, moved + dt
        local enter = I.pressed("accept") or I.pressed("right") and not line.set
        if own ~= nil and (cat ~= own or host.open_line() ~= line) and (settle <= 0 or enter) then
            host.open(own, line)
            host.to("line")
            local _, _, c, l, n, f = host.state()
            cat, list, i, filter = c, l, n, f
        end
        if enter and own ~= nil then
            if #list > 0 then
                host.to("spot")
                host.pick(1)
            end
        elseif I.pressed("back") then
            return false
        elseif taps.sets and cars.on(own) then
            if cat ~= own then
                host.open(own, line)
            end
            host.to("spot")
            cars.open(own)
        elseif cars.on(own) and (I.pressed("extra") or I.pressed("map") or I.pressed("alt") and not host.touring()) then
            return true -- they have no place
        elseif taps.sets and host.folds.can(own) and cat == own then
            switch_sets(own, nil)
        elseif I.pressed("extra") and host.folds.on(own) then
            if cat ~= own then
                host.open(own, line)
            end
            host.to("spot")
            go_near(own)
        elseif I.pressed("show") and own ~= nil and not own.bare then
            host.filter(filter % 3 + 1)
            scroll = 0
        elseif I.pressed("map") and own ~= nil and host.can_map(own) then
            host.map(own, 1)
        elseif line ~= nil and line.set ~= nil and (I.pressed("left") or I.pressed("right")) then
            return hand_over(I.pressed("left") and "left" or "right", dt)
        elseif enter or I.pressed("extra") or I.pressed("alt") then -- left and right only move here
            return hand_over(enter and "accept" or I.pressed("extra") and "extra" or "alt", dt)
        end
        return true
    end
    -- the entries
    local s = list[i]
    host.folds.keep(list, i)
    local set = s ~= nil and not s.fold and host.folds.on(cat) and host.folds.head(s) or nil
    if set ~= nil and I.pressed("back") then
        set.open, host.folds.last = false, set
        host.build()
        return true
    end
    if cat == nil or I.pressed("back") or s == nil then
        if cat ~= nil and cat == host.search.cat then
            host.shut()
        end
        host.to("line")
        wide.reset()
        return true
    end
    lay(list, look_of(cat, list))
    if s.fold and not s.open and I.pressed("right") then
        s.open = true
        host.build()
        return true
    end
    for _, way in ipairs({ "up", "down", "left", "right" }) do
        if I.pressed(way) then
            local k = step(list, i, way)
            sure = nil
            if k ~= nil then
                host.pick(k)
                host.missions.forget()
            elseif way == "left" and (I.state.held.left or 0) == 0 and at[i].x == 0 then
                host.to("line")
            end
            return true
        end
    end
    if cars.on(cat) then
        if taps.sets then
            cars.open(cat)
            return true
        elseif I.pressed("extra") or I.pressed("map") or I.pressed("accept") then
            return true -- they have no place
        end
    end
    if I.pressed("extra") then
        go_near(cat)
        return true
    end
    if taps.sets and host.folds.can(cat) then
        switch_sets(cat, s)
        return true
    end
    if s.head then
        if I.pressed("show") then
            host.filter(filter % 3 + 1)
            scroll = 0
        elseif I.pressed("map") and host.can_map(cat) then
            host.map(cat, filter)
        elseif I.pressed("accept") and s.fold then
            s.open = not s.open
            host.build()
        end
        return true
    end
    local all, here = places(s)
    if I.pressed("show") then
        host.filter(filter % 3 + 1)
        scroll = 0
    elseif I.pressed("map") and host.can_map(cat) then
        host.map(cat, filter)
    elseif all ~= nil and taps.next then
        place = place % #all + 1
        sure = nil
    elseif s.mission and not host.linked.got(s.id, host.found) and host.set.titles ~= true and taps.reveal then
        host.missions.reveal(s)
        host.build()
    elseif here.code ~= nil and taps.code then
        host.show_code(here)
    elseif host.set.teleport == true and I.pressed("teleport") and not here.nowhere then
        if sure == here then
            sure = nil
            local why = host.teleport(here)
            if why == nil then
                return false -- the menu closes, so that the arrival can be seen
            end
            wide.say(host.L(why))
        else
            sure, sure_age = here, 0
            wide.say(host.L("Press again to teleport"))
        end
    elseif I.pressed("accept") and s.mission then
        return true
    elseif I.pressed("accept") and s.areas == nil and not s.nowhere then
        if host.going(here) then
            host.drop_target()
            wide.say(host.L("Route removed"))
        else
            host.set_target(here)
            wide.say(host.F("Route set to %s", host.linked.title(here.name)))
        end
    elseif I.pressed("alt") and not s.shop and not s.garment then
        host.tick(s, all)
    elseif I.pressed("accept") and s.nowhere and not s.shop and not s.garment then
        return true -- no place to go to; ticking has its own key
    elseif I.pressed("accept") or I.pressed("alt") then
        return hand_over(I.pressed("accept") and "accept" or "alt", dt)
    end
    return true
end

-- What is to be seen ------------------------------------------------------------------------

local home_page = nil
local function hint(to, action, text, dim)
    table.insert(to, { key = host.Input.name(action), text = host.L(text), dim = dim, act = action })
end

local function value_of(s)
    if s.head then
        return s.value or ""
    elseif s.mission then
        local chapter = s.chapter <= 5 and host.F("Chapter %d", s.chapter) or host.L("Any Chapter")
        return host.missions.open(s) and chapter or chapter .. ", " .. host.L("hidden")
    elseif host.cars.on(s.cat) then
        return host.cars.value(s)
    end
    local far = s.nowhere and host.L(s.tag or "") or host.where(s)
    if s.shop and s.count ~= "" then
        return s.count .. "   " .. far
    end
    local ids = host.linked.places(s.id)
    local taken = s.cat.needs and host.needs.short(s) or nil
    if taken ~= nil then
        return far .. ", " .. taken
    end
    return ids ~= nil and host.F("%d places, closest %s", #ids, far) or far
end

local function icon_of(s)
    return s.icon or s.cat.id
end

-- The right side for a line of the page.
local counts = nil
local function about_line(l, cat)
    local d = { name = host.L(l.name), check = host.counts.of(l), icon = host.icon(l), text = host.mask(host.L(l.hint or "")), count = l.value ~= nil and host.L(l.value) or nil, part = l.part, done = l.done }
    if l.set ~= nil or l.fixed and cat == nil then
        d.part = nil
    else
        d.counts = counts(l)
    end
    return d
end

-- "Security: Low; Take value: $100" in the texts: each of them gets a box of its own. Returns them and what is left.
local FACTS = { Gang = true, Security = true, ["Take value"] = true, ["Key valuables"] = true }
local function facts_of(text)
    local out, rest = nil, {}
    for part in string.gmatch((text or "") .. ";", "%s*([^;]*);") do
        local label, value = string.match(part, "^([A-Z][%a ]+): (.+)$")
        if label ~= nil and FACTS[label] then
            out = out or {}
            table.insert(out, { label, (string.gsub(value, "%.$", "")) })
        elseif part ~= "" then
            table.insert(rest, part)
        end
    end
    return out, out ~= nil and (string.gsub(table.concat(rest, "; "), "%.; ", ". ")) or text
end

-- A standout is tuned, so the numbers of its base model are not its own. Until they are known: to be done.
local TBD = { title = "Standout Stats", tbd = true }
local near_of = {}
-- The right side for an entry.
local function about(s, cat)
    if s.fold then
        local d = { name = s.name, icon = s.cat.id, tint = host.colour(s.cat.id), under = host.F("Card set, %d of %d found", s.n, s.all) }
        if s.n < s.all then
            local near = nil
            for _, o in ipairs(s.spots) do
                if not host.found[o.id] then
                    o.far_now = host.distance(o)
                    near = (near == nil or o.far_now < near.far_now) and o or near
                end
            end
            d.text = host.F("%d missing", s.all - s.n) .. ". " .. host.F("The closest: %s, %s", near.name, host.where(near))
        end
        d.extra = host.L("100% needs any 15 of the 18 sets.")
        return d
    end
    local set = host.folds.set(s)
    local all, here = places(s)
    local found = host.linked.got(s.id, host.found)
    local d = { name = host.linked.title(s.name), icon = icon_of(s), tint = host.colour(s.cat.id) }
    local under = { set or host.L(s.cat.name) }
    if host.cars.on(s.cat) then
        under[1] = host.cars.kind_name(s)
    end
    local far = s.mission and value_of(s) or here.nowhere and "" or host.where(here)
    if far ~= "" then
        table.insert(under, far)
    end
    if all ~= nil then
        table.insert(under, host.F("place %d of %d", place, #all))
    end
    if found or host.found[here.id] then
        table.insert(under, host.L("Found"))
    end
    d.under = table.concat(under, ", ")
    local hidden = s.mission and not host.missions.open(s)
    if not hidden and not s.mission then
        d.picture, d.pw, d.ph = host.picture(s.item or here.id)
        d.text = host.cars.on(s.cat) and (host.cars.about(s.id) or "") or host.clue(here.id)
    end
    local note = host.L(here.note or "")
    if set ~= nil then -- the line below the name has it
        note = string.gsub(note, "^[^:]+: [^.]+%.?%s*", "")
    end
    if host.vague(here) then
        d.text, note = host.F("It is somewhere in a circle of %d m.", host.set.hint), ""
    elseif d.text == nil or d.text == "" then
        d.text, note = note, ""
    elseif note ~= "" and string.find(d.text, note, 1, true) ~= nil then
        note = ""
    end
    if s.shop and s.card ~= nil then
        d.text, note = table.concat(s.card, "\n"), ""
    end
    if here.left ~= nil and not found then
        note = note .. (note ~= "" and " " or "") .. host.L(here.left)
    end
    if not found and not s.mission and host.recorded(s) then
        note = note .. (note ~= "" and " " or "") .. host.L("The game ticks this one itself.")
    end
    d.needs = not host.vague(here) and host.needs.of(here) or nil
    if d.needs ~= nil then
        d.text = string.gsub(d.text, "%s*Robbery: %a+;?", "")
    end
    d.facts, d.text = facts_of(d.text)
    for n = #(d.needs ~= nil and d.facts or {}), 1, -1 do
        if d.facts[n][1] == "Key valuables" then
            table.remove(d.facts, n) -- the list has them
        end
    end
    d.extra = note
    if here.code ~= nil and host.revealed[here.id] then
        d.code = host.L(string.find(here.code, ",") and "Codes: " or "Code: ") .. here.code
    end
    d.stats = s.cat.id == "standout" and TBD or host.stats[s.id]
    if d.picture == nil and d.stats == nil and (d.needs == nil or #d.needs.rows < 2) and not s.mission and not here.nowhere and here.areas == nil and not host.vague(here) then
        local v = host.version()
        local old = near_of.spot == here and near_of.version == v
        for _, o in ipairs(old and near_of.list or {}) do
            old = old and not host.found[o.spot.id]
        end
        if not old then
            near_of = { spot = here, version = v, list = host.others(here) }
        end
        d.near = {}
        for n, o in ipairs(near_of.list) do
            d.near[n] = { name = host.linked.title(o.spot.name), icon = icon_of(o.spot), tint = host.colour(o.spot.cat.id),
                far = o.far < 995 and string.format("%d m", math.floor(o.far / 10 + 0.5) * 10) or string.format("%.1f km", o.far / 1000) }
        end
    end
    return d
end

-- The keys at the bottom: moving about on the left, what can be done with the entry on the right.
local function keys(m, cat, s, line, filter)
    local left, right = {}, {}
    local entries = m.focus == "entries"
    hint(left, "up", "Browse")
    local cars = host.cars.on(cat)
    if cars and host.cars.panel ~= nil then
        hint(left, "accept", "Choose")
        hint(left, "back", "Close without a change")
        m.left, m.right = left, right
        return
    end
    if cat ~= nil and not cat.fixed and not cat.areas and not cars then
        hint(left, "extra", "Nearest")
    end
    if cat ~= nil and host.can_map(cat) and not cars then
        hint(left, "map", host.on_map(cat) and "Off the map" or "List on map", host.rolling()) -- the brake
    end
    if cat ~= nil then
        table.insert(left, { act = "show", key = host.Input.name("show"), text = cat.missions and host.L("To do") .. " / " .. host.L("Done") .. " / " .. host.L("All") or host.L("To find / Found / All") })
    end
    if cars then
        hint(left, "sets", "Categories and sorting")
    elseif host.folds.can(cat) then
        hint(left, "sets", host.folds.on(cat) and "All cards" or "By set")
    end
    if not entries then
        if line.cat ~= nil or line.page ~= nil then
            hint(left, "accept", "Open")
        end
        if host.touring() then
            hint(left, "alt", "Clear")
        elseif cat ~= nil and not cat.areas and not cat.missions and not cat.fixed and not cars then
            hint(left, "alt", "Tour")
        end
    end
    hint(left, "back", entries and s ~= nil and not s.fold and host.folds.on(cat) and "Close set" or entries and "Back to lists" or "Close")
    if entries and s ~= nil and s.fold then
        hint(right, "accept", s.open and "Close set" or "Open set")
    elseif entries and s ~= nil and not s.head then
        local all, here = places(s)
        local found = host.linked.got(s.id, host.found)
        if s.areas ~= nil then
            hint(right, "accept", host.shaded(s) and "Hide areas" or "Show areas")
        elseif not s.mission and not s.garment and not cars then
            hint(right, "accept", host.going(here) and "Remove route" or "Set route", s.nowhere)
        end
        if s.mission and not found and host.set.titles ~= true then
            hint(right, "reveal", host.missions.open(s) and "Hide" or host.missions.asked(s) and "Press again to reveal" or "Reveal this one")
        end
        if not s.shop and not s.garment then
            hint(right, "alt", s.mission and (found and "Mark as not done" or "Mark as done") or found and "Mark as not found" or "Mark as found")
        end
        if all ~= nil then
            hint(right, "next", "Next place")
        end
        if here.code ~= nil then
            hint(right, "code", host.revealed[here.id] and "Hide the code" or "Show the code")
        end
        if host.set.teleport == true and not here.nowhere and not cars then
            hint(right, "teleport", sure == here and "Press again to teleport" or "Teleport", host.rolling()) -- the accelerator
        end
    end
    m.left, m.right = left, right
end

local function follow(top, bottom, now, room, all) -- the scroll that shows top to bottom
    if top < now then
        now = top
    elseif bottom > now + room then
        now = bottom - room
    end
    return math.max(0, math.min(now, math.max(0, all - room)))
end

-- A count in words: "4 of 15 sets", "$52k of $100k".
local UNITS = { sets = "%s of %s sets", cards = "%s of %s cards", doubloons = "%s of %s doubloons" }
local function amount(line, c, unit)
    if not c.known then
        return "-"
    elseif line.money then
        return host.F("%s of %s", "$" .. math.floor(c.n / 1000) .. "k", "$" .. math.floor(c.of / 1000) .. "k")
    elseif line.share ~= nil and line.of == nil and line.raw == nil and line.cat == nil then
        return math.floor(c.part * 100) .. "%"
    end
    return host.F(unit and UNITS[unit] or "%s of %s", tostring(c.n), tostring(c.of))
end
local function short(line, c)
    if not c.known then
        return "-"
    elseif line.money then
        return math.floor(c.part * 100) .. "%"
    end
    return c.n .. "/" .. c.of
end
-- Both counts of a line: green for 100%, gold for everything.
function counts(l)
    local out = {}
    if l.green ~= nil then
        out.green = { text = host.F("For 100%%: %s", amount(l, l.green, l.units and l.units[1])), part = l.green.part }
    elseif l.gold ~= nil then
        out.none = host.L(l.kind and "Part of the 300 stunts for 100%" or "Not needed for 100%")
    end
    if l.gold ~= nil then
        out.gold = { text = host.F("Completionist: %s", amount(l, l.gold, l.units and l.units[2])), part = l.gold.part }
    end
    return l.gold ~= nil and out or nil
end

-- What Next: how far everything is, then the tabs and what is almost done.
function home_page(m)
    local columns = host.home.look()
    local a, b = host.overall()
    local hidden = host.set.story ~= true
    m.home = { cards = { { name = host.L("100% Checklist"), part = a, note = host.L("As the game counts it.") },
        { name = host.L("Completionist"), part = b, gold = true, note = host.L(hidden and "Without missions while they are hidden." or "Everything this mod can track.") } }, columns = {} }
    for i, title in ipairs({ "All tabs", "Almost done for 100%", "Almost done for Completionist" }) do
        local c = { title = host.L(title), rows = {} }
        for n, o in ipairs(columns[i]) do
            local on = host.home.col == i and host.home.row == n
            if i == 1 then
                c.rows[n] = { name = host.title(o.page), icon = host.page_icon(o.page), green = o.green, gold = o.gold, on = on }
            else
                local count = i == 2 and o.line.green or o.line.gold
                c.rows[n] = { name = host.L(o.line.name), icon = host.icon(o.line), value = short(o.line, count), under = host.title(o.page), on = on }
                c.rows[n][i == 2 and "green" or "gold"] = count.part
            end
        end
        if #c.rows == 0 then
            c.empty = host.L(i == 2 and "Nothing left that counts for 100%." or "Everything Is Done")
        end
        m.home.columns[i] = c
    end
    m.home.note = hidden and host.L("Story & Tasks is hidden to avoid spoilers. You can turn it on in Settings.") or nil
    m.left, m.right = {}, {}
    hint(m.left, "up", "Browse")
    hint(m.left, "accept", "Open")
    hint(m.left, "back", "Close")
end

function wide.build()
    local page_i, line_i, cat, list, i, filter = host.state()
    local page = host.PAGES[page_i]
    local m = { tabs = {}, page = host.title(page), C = colours(), cat = cat ~= nil and cat.id or nil, pad = host.Input.device() == "pad", prev = host.Input.name("tab_left"), next = host.Input.name("tab_right") }
    if not page.first then
        m.green, m.gold = host.parts(page)
    end
    for k = 1, host.pages_n() do
        m.tabs[k] = { name = host.title(host.PAGES[k], true), icon = host.page_icon(host.PAGES[k]), on = k == page_i }
    end
    m.focus = host.at() == "line" and "lists" or "entries"
    wide.focus = m.focus
    local ask = host.asking()
    if ask ~= nil then
        m.ask = { title = host.L(ask.on and "Tick as found?" or "Remove this tick?"), name = ask.name, yes = { host.Input.name("accept"), host.L(ask.on and "Tick" or "Remove") }, no = { host.Input.name("back"), host.L("Cancel") } }
    end
    if toast ~= nil and toast_age < 3.5 then
        m.toast = toast
    end
    m.toast = host.said(line_i * 1000 + i) or m.toast
    if page.first then
        home_page(m)
        wide.model = m
        return m
    end
    if plain(page) and (cat == nil or cat ~= host.search.cat) then
        -- rows across, as the narrow menu has them
        m.plain, m.rows = true, {}
        local fold, inner = host.fold()
        local set = page.binds and cat == nil
        local all, now, room = #page.lines + inner, host.row(), math.floor((HIGH - LIST_Y - 4 - (set and NOTE_H + 8 or 0)) / SET_H)
        line_top = math.floor(follow(now - 1, now, line_top, room, all))
        for k = line_top + 1, math.min(all, line_top + room) do
            local inside = fold > 0 and k > fold and k <= fold + inner
            local l = not inside and page.lines[k <= fold and k or fold == 0 and k or k - inner] or nil
            local row = inside and host.inner_row(k - fold, k == now) or host.line_row(l, k == now)
            row.nth = k
            table.insert(m.rows, row)
        end
        m.bar = { line_top, room, all }
        local l = page.lines[line_i]
        local s = m.focus == "entries" and list[i] or nil
        m.detail = s ~= nil and not s.page and not s.head and s.cat ~= nil and about(s, cat) or l ~= nil and about_line(l, nil) or nil
        m.left, m.right = {}, {}
        hint(m.left, "up", "Browse")
        if set then -- two columns, and what the picked one does below them
            m.note, m.detail = m.detail ~= nil and m.detail.text or "", nil
            m.binds = {}
            local all_binds, fit_binds = host.binds.count(), math.floor((HIGH - LIST_Y - NOTE_H - 8) / BIND_H)
            local from = cell ~= nil and math.max(0, math.min(cell.row - math.ceil(fit_binds / 2), all_binds - fit_binds)) or 0
            m.binds_bar = { from * BIND_H, fit_binds * BIND_H, all_binds * BIND_H }
            for i = 1, math.min(fit_binds, all_binds) do
                local n = from + i
                local r = host.binds.rows[n]
                local one = { nth = n, name = host.L(r.name), when = host.L(r.when) }
                for _, col in ipairs({ "key", "pad" }) do
                    if r[col] ~= nil then
                        local by = host.binds.taken(r[col])
                        local text, off = host.binds.text(r[col])
                        if col == "pad" and not off then
                            text = host.pad_name(text)
                        end
                        one[col] = { text = off and host.L(text) or text, off = off, taken = by ~= nil, on = cell ~= nil and cell.row == n and (cell.col == col or cell.col == "pad" and r.pad == nil) }
                        if one[col].on then
                            m.note = host.L(host.binds.hint(r[col]))
                        end
                        if by ~= nil then
                            one.warn = host.F("Already used by \"%s\". This one stays off until you pick another.", host.L(by))
                        end
                    end
                end
                m.binds[i] = one
            end
            if cell ~= nil then
                for _, r in ipairs(m.rows) do
                    r.on = false
                end
            else
                hint(m.left, "right", "Keybinds")
            end
        end
        if set and cell ~= nil then
            hint(m.left, "accept", "Change")
        elseif cat ~= nil and cat.bare then
            hint(m.left, "accept", "Show")
            hint(m.left, "left", "Move")
            hint(m.left, "extra", "Reset")
        elseif l ~= nil and not (l.fixed and l.cat == nil) then
            hint(m.left, "accept", l.set and "Change" or l.trophy and (l.done and "Not done" or "Done") or l.action and "Change" or "Open")
        end
        hint(m.left, "back", (cat ~= nil or set and cell ~= nil) and "Back" or "Close")
        wide.model = m
        return m
    end
    -- the lists
    m.lines = {}
    local high, group, tall = 0, nil, HIGH - LIST_Y - 8
    local tops = {}
    for k, l in ipairs(page.lines) do
        if l.group ~= nil and l.group ~= group then
            group = l.group
            tops[k] = high
            high = high + GROUP_H
        end
        if k == line_i then
            line_top = follow(tops[k] or high, high + LIST_H, line_top, tall, math.huge)
        end
        l.top_at = high
        high = high + LIST_H
    end
    line_top = math.max(0, math.min(line_top, high - tall))
    for k, l in ipairs(page.lines) do
        if tops[k] ~= nil then
            table.insert(m.lines, { head = host.L(GROUPS[l.group]), y = tops[k] - line_top, second = l.group ~= 1 })
        end
        local y = l.top_at - line_top
        if y > -LIST_H and y < tall then
            local r = host.line_row(l, k == line_i)
            local check = host.counts.of(l)
            local one = { nth = k, name = r.label, odd = check ~= nil and check.odd, icon = r.icon, tint = r.tint, on = r.on, y = y, map = l.cat ~= nil and host.shown(l.cat) }
            if l.gold == nil then
                one.value = r.value
            else
                one.gold = { short(l, l.gold), l.gold.part }
                one.green = l.green ~= nil and { short(l, l.green), l.green.part } or nil
            end
            table.insert(m.lines, one)
        end
    end
    m.bar = { line_top, tall, high }
    local line = page.lines[line_i]
    if line == nil then
        wide.model = m
        return m
    end
    -- the entries
    local s = nil
    local check = host.counts.of(line)
    m.name, m.hint = host.L(line.name), host.mask(host.L(check ~= nil and line.own_hint or line.hint or ""))
    m.odd = check ~= nil and check.odd
    m.counts = counts(line)
    -- The list of a row that was only just picked opens a moment later. What belongs to the list and not to its entries
    -- is shown right away, or the buttons would come and go with every row.
    local own = cat
    if own == nil and m.focus == "lists" and line.cat ~= nil then
        own = host.lists[line.cat]
        filter = own ~= nil and host.cars.on(own) and host.set.car_filter or filter
    end
    if own ~= nil then
        m.filter, m.filters = filter, own.missions and { host.L("To do"), host.L("Done"), host.L("All") } or { host.L("To find"), host.L("Found"), host.L("All") }
        m.show = host.Input.name("show")
        m.switch = host.folds.can(own) and { host.L("By set"), host.L("All cards"), on = host.folds.on(own) and 1 or 2 } or nil
        m.cars = host.cars.on(own) and host.cars.model() or nil
        if m.cars ~= nil then
            m.cars.key, m.cars.pad = host.Input.name("sets"), m.pad
        end
    end
    if cat ~= nil then
        local how = look_of(cat, list)
        local all = lay(list, how)
        local cars = host.cars.on(cat)
        local tall = HIGH - FROM_Y - 10 - (cars and CARS_H or 0)
        s = list[i]
        if s ~= nil and at[i] ~= nil then
            local top = at[i].y
            if i > 1 and list[i - 1].head then
                top = at[i - 1].y
            end
            scroll = follow(top, at[i].y + at[i].h, scroll, tall, all)
        end
        if cat == host.search.cat then
            m.name, m.counts, m.odd = host.L("Search") .. ": " .. host.search.query, nil, nil
        end
        m.kind = how
        m.entries, m.scroll = {}, { scroll, tall, all }
        for k, o in ipairs(list) do
            local a = at[k]
            if a.y + a.h > scroll - 200 and a.y < scroll + HIGH - FROM_Y + 200 then -- a row more on both sides, so its pictures are there in time
                local e = { nth = k, x = a.x, y = a.y - scroll, w = a.w, h = a.h, head = o.head, fold = o.fold, open = o.open, part = o.part, name = host.linked.title(o.name), value = o.fold and o.value or value_of(o), icon = not o.fold and icon_of(o) or nil, on = k == i, found = host.linked.got(o.id, host.found), bright = cars }
                if how ~= "rows" and how ~= "pairs" and not o.head then
                    e.picture = host.picture(o.item or o.id)
                end
                if not o.head then
                    e.tint = host.colour(o.cat.id)
                end
                if e.picture == nil and not o.head and not cars and not o.mission then
                    local first = facts_of(host.clue(o.id))
                    e.more = first ~= nil and not (o.cat.needs and host.needs.short(o) ~= nil) and first[1][2] or nil
                end
                table.insert(m.entries, e)
            end
        end
        if #list == 0 then
            m.empty = host.L(filter == 1 and "All found." or "Nothing here yet.")
        end
    end
    if line.cat == nil and cat == nil then
        m.empty = host.L(line.note and "Hidden to avoid spoilers." or "The game only keeps a count here.")
    end
    if m.focus == "entries" and s ~= nil and (s.fold or not s.head) then
        m.detail = about(s, cat)
    else
        m.detail = about_line(line, own)
    end
    keys(m, own, s, line, filter)
    wide.model = m
    return m
end

-- Drawing -----------------------------------------------------------------------------------

local ui, k, fade = nil, 1, 1
local cut, cuts, wraps, wrapped = {}, 0, {}, 0 -- what was measured before
local born, loaded, left_now = nil, {}, 0

local function rect(x, y, w, h, c, round, alpha)
    ui.draw_rect(x * k, y * k, w * k, h * k, c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade, (round or 0) * k)
end
-- From one colour to another: across, or down. VISE's has no round corners: a round box gets an end of each colour.
local function zone(what, x, y, w, h, one, two)
    if M ~= nil and M.live then
        M.zone(what, x, y, w, h, one, two)
    end
end
local function shade(x, y, w, h, a, b, down, round)
    if round ~= nil then
        local d = round * 2
        if ui.draw_rect_gradient == nil or w < d or h < d then
            return rect(x, y, w, h, a, round)
        elseif down then
            rect(x, y, w, d, a, round)
            rect(x, y + h - d, w, d, b, round)
            y, h = y + round, h - d
        else
            rect(x, y, d, h, a, round)
            rect(x + w - d, y, d, h, b, round)
            x, w = x + round, w - d
        end
    end
    if ui.draw_rect_gradient == nil or ui.draw_rect_gradient(x * k, y * k, w * k, h * k, a[1] / 255, a[2] / 255, a[3] / 255, fade, b[1] / 255, b[2] / 255, b[3] / 255, fade, down and 1 or 0) ~= true then
        rect(x, y, w, h, a)
    end
end
local function picked(x, y, w, h, C, round) -- what is open or picked
    shade(x, y, w, h, C.accent, C.accent2, false, round)
end
local function width(text, size, weight)
    return (ui.measure_text_px(text, size * k, weight or 0)) / k
end
-- As much of a text as there is room for. Never half a letter.
local function fit(text, size, weight, room)
    local id = size .. "|" .. (weight or 0) .. "|" .. math.floor(room) .. "|" .. text
    if cut[id] == nil then
        if cuts > 1500 then
            cut, cuts = {}, 0
        end
        local out = text
        if width(text, size, weight) > room then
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
                low = low - 1
            end
            out = string.gsub(string.sub(text, 1, low), "[%s,]+$", "") .. "..."
        end
        cut[id], cuts = out, cuts + 1
    end
    return cut[id]
end
local function write(text, x, y, size, c, weight, align, room, alpha)
    if text == nil or text == "" then
        return 0
    end
    if room ~= nil then
        text = fit(text, size, weight, room)
    end
    ui.draw_text_px(x * k, y * k, text, size * k, c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade, weight or 0, align or 0)
    return width(text, size, weight)
end
-- An icon is a piece of the mod's one picture: that picture, with all but the piece cut off.
local function icon(name, x, y, size, c, alpha)
    local cell, a = art[name], host.art
    if cell == nil then
        return
    end
    local s = size / (a.cell - 2)
    ui.push_clip_rect(x * k, y * k, size * k, size * k)
    ui.draw_image("lib/completionist_art.png", (x - (cell % a.cols * a.cell + 1) * s) * k, (y - (math.floor(cell / a.cols) * a.cell + 1) * s) * k, a.w * s * k, a.h * s * k,
        c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade)
    ui.pop_clip_rect()
end
-- A picture, once it is loaded. Only a few new ones a frame, so that scrolling stays smooth.
local function picture(file, x, y, w, h, alpha)
    if file == nil then
        return false
    end
    if not loaded[file] then
        if left_now <= 0 then
            return false
        end
        left_now = left_now - 1
        local ready = host.ready(file, x * k, y * k)
        if ready == false then
            return false
        end
        loaded[file] = ready and "yes" or "never"
    end
    if loaded[file] == "never" then
        return false
    end
    return ui.draw_image(file, x * k, y * k, w * k, h * k, 1, 1, 1, (alpha or 1) * fade) == true
end
local function bar(x, y, w, h, part, C, done)
    rect(x, y, w, h, C.bar, h / 2)
    if (part or 0) > 0 then
        rect(x, y, math.max(h, w * math.min(1, part)), h, done and C.good or C.accent, h / 2)
    end
end
local function both(x, y, w, h, gap, green, gold, C) -- green for 100%, gold for everything
    for n, part in ipairs({ green or -1, gold or -1 }) do
        if part >= 0 then
            rect(x, y, w, h, C.bar, h / 2)
            if part > 0 then
                rect(x, y, math.max(h, w * math.min(1, part)), h, n == 1 and C.green or C.gold, h / 2)
            end
            y = y + h + gap
        end
    end
end
local function percent(part)
    return math.floor(part * 100 + 0.0001) .. "%"
end
-- A list, a tab of What Next: solid, with a ring inside while the keys are there.
local function box(x, y, w, h, C, on, lit)
    if lit then
        rect(x, y, w, h, C.accent, 12)
        rect(x + 3, y + 3, w - 6, h - 6, C.s2, 10)
    else
        rect(x, y, w, h, on and C.s2 or C.s1, 12)
    end
end
-- The buttons of a controller. First the game's own pictures, from the sheet VISE makes of the player's game files: those
-- are the Xbox ones. For PlayStation names, and while that sheet cannot be drawn, our own drawings.
-- VISE hands its layer the sheet only once, when it is made: asked for before the layer is up, it can never be drawn.
local GAME = { A = "btn_a", B = "btn_b", X = "btn_x", Y = "btn_y", LB = "btn_lb", RB = "btn_rb", LT = "btn_lt", RT = "btn_rt", LS = "btn_l3", RS = "btn_r3", L3 = "btn_l3", R3 = "btn_r3",
    View = "btn_view", Menu = "btn_menu", ["D-pad"] = "btn_dpad", Up = "btn_dpad_up", Down = "btn_dpad_down", Left = "btn_dpad_left", Right = "btn_dpad_right" }
local sheet, sheet_asked, sheet_drawn, layer_up = nil, 99, false, false
local function ask_sheet(dt) -- on the tick, once a second until it is there
    sheet_asked = sheet_asked + dt
    if sheet ~= nil or not layer_up or sheet_asked < 1 or vise.gameui == nil or vise.gameui.game_atlas == nil then
        return
    end
    sheet_asked = 0
    local ok, got = pcall(vise.gameui.game_atlas)
    if ok and type(got) == "table" and type(got.icons) == "table" and got.icons.btn_a ~= nil and (got.width or 0) > 0 and (got.height or 0) > 0 then
        sheet = got
    end
end
local function own_picture(name)
    if not sheet_drawn or GAME[name] == nil or not host.xbox() then
        return nil
    end
    return sheet.icons[GAME[name]]
end
local EDGE, DARK, WHITE, DIM = { 138, 138, 150 }, { 28, 28, 34 }, { 255, 255, 255 }, { 110, 110, 122 }
local LETTERS = { A = { 125, 220, 90 }, B = { 255, 116, 104 }, X = { 116, 182, 255 }, Y = { 255, 210, 63 } }
local SHAPES = { ["×"] = { "ps_cross", { 143, 184, 255 } }, O = { "circle", { 255, 127, 127 } }, Square = { "square", { 242, 154, 208 } }, Triangle = { "ps_triangle", { 111, 224, 184 } } }
local STICKS = { LS = "L", RS = "R", L3 = "L", R3 = "R" }
local WAYS = { ["D-pad"] = "all", Up = "up", Down = "down", Left = "left", Right = "right" }
local TRIGGERS = { LT = true, RT = true, L2 = true, R2 = true }
local function try_sheet() -- on every frame until it can be drawn: a point nobody sees
    if sheet ~= nil and not sheet_drawn and vise.ui.draw_game_atlas ~= nil then
        sheet_drawn = vise.ui.draw_game_atlas(0, 0, 1, 1, 0, 0, 0.001, 0.001, 1, 1, 1, 0) == true
        if sheet_drawn then
            vise.log("completionist: menu: the buttons are the game's own pictures")
        end
    end
end
local CAPS = 0.729 -- the middle of a capital letter, from the top of its line: the line itself reaches further down
local ROUND = { View = true, Menu = true }
for _, names in ipairs({ LETTERS, SHAPES, STICKS, WAYS }) do
    for name in pairs(names) do
        ROUND[name] = true
    end
end
local function button_width(name, h)
    local r = own_picture(name)
    if r ~= nil then
        return r[3] * h / sheet.icons.btn_a[4]
    end
    if ROUND[name] then
        return h
    elseif TRIGGERS[name] then
        return h * 40 / 34
    end
    return math.max(h * 46 / 34, width(name, h * 0.44, 2) + h * 0.5) -- LB, RB, L1, R1, Share
end
local function button(name, x, y, h, alpha)
    local w = button_width(name, h)
    local u = h / 34
    local r = own_picture(name)
    if r ~= nil then
        local high = r[4] * h / sheet.icons.btn_a[4]
        if ui.draw_game_atlas(x * k, (y + (h - high) / 2) * k, w * k, high * k, r[1] / sheet.width, r[2] / sheet.height, (r[1] + r[3]) / sheet.width, (r[2] + r[4]) / sheet.height, 1, 1, 1, (alpha or 1) * fade) == true then
            return w
        end
        sheet_drawn = false -- all of them are our own again, with their own widths
        w = button_width(name, h)
    end
    if not ROUND[name] then
        local top, high = TRIGGERS[name] and 3 * u or 5 * u, TRIGGERS[name] and 28 * u or 24 * u
        rect(x, y + top, w, high, EDGE, 8 * u, alpha)
        rect(x + 1.5 * u, y + top + 1.5 * u, w - 3 * u, high - 3 * u, DARK, 6.5 * u, alpha)
        write(name, x + w / 2, y + top + high / 2 - h * 0.44 * CAPS, h * 0.44, WHITE, 2, 1, nil, alpha)
        return w
    end
    rect(x, y, h, h, EDGE, h / 2, alpha)
    rect(x + 1.5 * u, y + 1.5 * u, h - 3 * u, h - 3 * u, DARK, h / 2 - 1.5 * u, alpha)
    if LETTERS[name] then
        write(name, x + h / 2, y + h / 2 - h * 0.6 * CAPS, h * 0.6, LETTERS[name], 2, 1, nil, alpha)
    elseif STICKS[name] then
        write(STICKS[name], x + h / 2, y + 2.5 * u, h * 0.46, WHITE, 2, 1, nil, alpha)
        icon("press", x + h / 2 - 6 * u, y + 21 * u, 12 * u, WHITE, alpha)
    elseif SHAPES[name] then
        local shape, c = SHAPES[name][1], SHAPES[name][2]
        local a, b = shape == "square" and 9.5 * u or 8.5 * u, 2.8 * u
        if shape == "circle" or shape == "square" then
            local size, round = h - a * 2, shape == "circle" and (h - a * 2) / 2 or 1.5 * u
            rect(x + a, y + a, size, size, c, round, alpha)
            rect(x + a + b, y + a + b, size - b * 2, size - b * 2, DARK, shape == "circle" and size / 2 - b or 0, alpha)
        else
            icon(shape, x + 7 * u, y + 7 * u, 20 * u, c, alpha)
        end
    elseif WAYS[name] then
        local way, long, thick = WAYS[name], 20 * u, 7 * u
        local cx, cy = x + h / 2, y + h / 2
        local c = way == "all" and WHITE or DIM
        rect(cx - thick / 2, cy - long / 2, thick, long, c, 1.5 * u, alpha)
        rect(cx - long / 2, cy - thick / 2, long, thick, c, 1.5 * u, alpha)
        local arm = (long - thick) / 2
        if way == "up" or way == "down" then
            rect(cx - thick / 2, way == "up" and cy - long / 2 or cy + thick / 2, thick, arm, WHITE, 1.5 * u, alpha)
        elseif way ~= "all" then
            rect(way == "left" and cx - long / 2 or cx + thick / 2, cy - thick / 2, arm, thick, WHITE, 1.5 * u, alpha)
        end
    elseif name == "Menu" then -- three lines
        for n = -1, 1 do
            rect(x + 9 * u, y + (15.7 + n * 5.5) * u, 16 * u, 2.6 * u, WHITE, 1.3 * u, alpha)
        end
    else -- View: two windows
        for n = 0, 1 do
            rect(x + (8 + n * 5) * u, y + (9 + n * 5) * u, 13 * u, 11 * u, WHITE, 2 * u, alpha)
            rect(x + (10 + n * 5) * u, y + (11 + n * 5) * u, 9 * u, 7 * u, DARK, 0.5 * u, alpha)
        end
    end
    return w
end
-- For the cards on the map, in their own scale: x, y and h in pixels. Returns the width.
function wide.button(name, x, y, h, scale)
    local was_ui, was_k, was_fade = ui, k, fade
    ui, k, fade = vise.ui, scale, 1
    local w = button(name, x / k, y / k, h / k) * k
    ui, k, fade = was_ui, was_k, was_fade
    return w
end
function wide.icon(name, x, y, size, c, scale)
    local was_ui, was_k, was_fade = ui, k, fade
    ui, k, fade = vise.ui, scale, 1
    icon(name, x / k, y / k, size / k, c)
    ui, k, fade = was_ui, was_k, was_fade
end
wide.colours, wide.facts, wide.short = colours, facts_of, short
-- A text with buttons in it, each between two `: "press `X` on each one".
local function rich_width(text, size, weight)
    if string.find(text, "`", 1, true) == nil then
        return width(text, size, weight)
    end
    local w, inside = 0, false
    for part in string.gmatch(text .. "`", "([^`]*)`") do
        w = w + (part == "" and 0 or inside and button_width(part, size + 7) or width(part, size, weight))
        inside = not inside
    end
    return w
end
local function rich(text, x, y, size, c, weight)
    if string.find(text, "`", 1, true) == nil then
        return write(text, x, y, size, c, weight)
    end
    local inside = false
    for part in string.gmatch(text .. "`", "([^`]*)`") do
        if part ~= "" and inside then
            x = x + button(part, x, y + size * 0.67 - (size + 7) / 2, size + 7)
        elseif part ~= "" then
            write(part, x, y, size, c, weight)
            x = x + width(part, size, weight)
        end
        inside = not inside
    end
end
local function lines_of(text, size, room, weight)
    local id = size .. "|" .. (weight or 0) .. "|" .. room .. "|" .. text
    if wraps[id] == nil then
        if wrapped > 60 then
            wraps, wrapped = {}, 0
        end
        local out = {}
        for part in string.gmatch(text .. "\n", "([^\n]*)\n") do
            local line = ""
            for word in string.gmatch(part, "%S+") do
                local try = line == "" and word or line .. " " .. word
                if line ~= "" and rich_width(try, size, weight) > room then
                    table.insert(out, line)
                    line = word
                else
                    line = try
                end
            end
            if line ~= "" then
                table.insert(out, line)
            end
        end
        wraps[id], wrapped = out, wrapped + 1
    end
    return wraps[id]
end
-- A key: a button on a controller, a box with its name on a keyboard. "LB RB" are two. x is its left side. Returns the width.
local function key_width(name, pad, h)
    if not pad then
        return width(name, 18, 1) + 20
    end
    local w = -8
    for one in string.gmatch(name, "%S+") do
        w = w + (one == "+" and 12 or button_width(one, h)) + 8
    end
    return w
end
local function key(name, x, y, h, C, pad, strong, alpha)
    if not pad then
        local w = key_width(name, pad, h)
        if strong and (alpha or 1) == 1 then
            picked(x, y, w, h, C, 7)
        else
            rect(x, y, w, h, strong and C.accent or C.s2, 7, alpha)
        end
        write(name, x + 10, y + h / 2 - 12, 18, strong and C.ink or C.text, 1, 0, nil, alpha)
        return w
    end
    local from = x
    for one in string.gmatch(name, "%S+") do
        if one == "+" then
            write("+", x + 6, y + h / 2 - 13, 19, strong and C.ink or C.text, 1, 1, nil, alpha)
            x = x + 20
        else
            x = x + button(one, x, y, h, alpha) + 8
        end
    end
    return x - 8 - from
end
local function scroller(x, y, h, s, C) -- s: where, room, all
    if s ~= nil and s[3] > s[2] then
        rect(x, y, 5, h, C.s1, 2.5)
        rect(x, y + h * s[1] / s[3], 5, h * s[2] / s[3], C.soft, 2.5)
    end
end

local PAGE_KEY = 40 -- the room for a key beside the tabs
local names_of, names_w = nil, 0 -- the tabs measured last, and how much room their names need
local function tabs_need(m)
    local id = tostring(k)
    for _, t in ipairs(m.tabs) do
        id = id .. t.name
    end
    if id ~= names_of then
        names_of, names_w = id, 0
        for _, t in ipairs(m.tabs) do
            t.need = width(t.name, 20, 1) + 14
            names_w = names_w + t.need
        end
    end
    return names_w + 5 * (#m.tabs - 1) + 2 * (PAGE_KEY + 16)
end
local function head(m, C)
    rect(X, Y, W, H, C.side, 16)
    rect(X, Y, 32, TOP + 16, C.head, 16) -- the columns cover what is too long
    rect(X + W - 32, Y, 32, TOP + 16, C.head2, 16)
    shade(X + 16, Y, W - 32, TOP, C.head, C.head2)
    for n, name in ipairs({ m.prev, m.next }) do
        local x = n == 1 and X + 10 or X + W - 10 - PAGE_KEY
        zone("key", x, Y + 12, PAGE_KEY, 40, n == 1 and "tab_left" or "tab_right")
        if m.pad then
            button(name, x + PAGE_KEY / 2 - button_width(name, 34) / 2, Y + 15, 34)
        else
            rect(x, Y + 12, PAGE_KEY, 40, C.shut, 10)
            write(name, x + PAGE_KEY / 2, Y + 20, 18, C.text, 1, 1)
        end
    end
    local room = W - 2 * (PAGE_KEY + 16) - 5 * (#m.tabs - 1)
    local size, all = 20, 0
    while true do -- smaller only where even the widest panel has no room for the names
        all = 0
        for _, t in ipairs(m.tabs) do
            t.need = width(t.name, size, 1) + 14
            all = all + t.need
        end
        if all <= room or size <= 15 then
            break
        end
        size = size - 1
    end
    local extra = math.max(0, room - all) / #m.tabs
    local x = X + PAGE_KEY + 16
    for n, t in ipairs(m.tabs) do
        local w = t.need + extra
        zone("tab", x, Y + 5, w, 54, n)
        if t.on then
            picked(x, Y + 5, w, 54, C, 10)
        else
            rect(x, Y + 5, w, 54, C.shut, 10)
        end
        icon(t.icon, x + w / 2 - 12, Y + 7, 24, t.on and C.ink or C.text)
        write(t.name, x + w / 2, Y + 44 - size * 0.67, size, t.on and C.ink or C.text, 1, 1, w - 4)
        x = x + w + 5
    end
end

local function hints(m, C)
    local high = m.pad and 34 or 30
    local y = HIGH + (FOOT - high) / 2
    local function all(list, size, gap)
        local w = 0
        for _, h in ipairs(list) do
            w = w + key_width(h.key, m.pad, high) + 8 + width(h.text, size) + gap
        end
        return w
    end
    local size, gap = 18, 20
    while size > 13 and all(m.left or {}, size, gap) + all(m.right or {}, size, gap) > W - 28 do
        if gap > 12 then
            gap = gap - 2
        else
            size = size - 1
        end
    end
    local function row(list, x, strong)
        for _, h in ipairs(list) do
            local alpha, from = h.dim and 0.45 or 1, x
            x = x + key(h.key, x, y, high, C, m.pad, strong, alpha) + 8
            x = x + write(h.text, x, y + high / 2 - size * 0.67, size, C.text, 0, 0, nil, alpha) + gap
            if h.act ~= nil and h.act ~= "up" and not h.dim then
                zone("key", from - 4, y - 2, x - gap - from + 8, high + 4, h.act)
            end
        end
    end
    row(m.left or {}, X + 14, false)
    row(m.right or {}, X + W - 14 + gap - all(m.right or {}, size, gap), true)
end

-- The mark of a list whose two counts differ.
local function odd(x, y, C)
    rect(x, y, 22, 22, C.text, 11)
    write("!", x + 11, y + 0.5, 16, C.side, 2, 1)
end

local function lists(m, C)
    local x, w = X + 12, LEFT - 12 - 18
    ui.push_clip_rect((X + 8) * k, LIST_Y * k, (LEFT - 14) * k, (HIGH - LIST_Y) * k)
    for _, l in ipairs(m.lines) do
        local y = LIST_Y + l.y
        if l.head ~= nil then
            write(l.head, x + 2, y + 1, 17, l.second and C.gold or C.green, 1, 0, w - 4)
        else
            box(x, y, w, 50, C, l.on, l.on and m.focus == "lists")
            local from = math.max(y, LIST_Y)
            zone("line", x, from, w, math.min(y + 50, HIGH) - from, l.nth)
            icon(l.icon, x + 12, y + 13, 24, l.tint or C.accent)
            local right, from = x + w - 12, x + 46
            local top = l.gold ~= nil and y + 4 or y + 12
            if l.gold ~= nil then
                local same = l.green ~= nil and l.green[1] == l.gold[1]
                right = right - write(l.gold[1], right, top + 1, 17, same and C.text or C.gold, 1, 2)
                if l.green ~= nil and not same then
                    right = right - 10
                    right = right - write(l.green[1], right, top + 1, 17, C.green, 1, 2)
                end
                both(from, y + (l.green ~= nil and 32 or 36), w - 58, 5, 3, l.green and l.green[2], l.gold[2], C)
            else
                right = right - write(l.value, right, top + 1, 17, C.soft, 0, 2, 130)
            end
            if l.map then
                icon("map", right - 28, top + 1, 22, C.good)
                right = right - 28
            end
            local named = write(l.name, from, top, 19, C.text, 1, 0, right - 8 - (l.odd and 28 or 0) - from)
            if l.odd then
                odd(from + named + 6, top + 3, C)
            end
        end
    end
    ui.pop_clip_rect()
end

-- The two buttons above the vehicles, and what opens in place of the tiles.
local function arrow(up, x, y, size, c)
    for n = 1, 5 do
        local w = size * 0.13 + size * 0.17 * (up and n - 1 or 5 - n)
        rect(x + (size - w) / 2, y + size * (0.2 + 0.12 * (n - 1)), w, size * 0.13, c)
    end
end
local function cars_draw(m, C)
    local y, w = FROM_Y, (ROOM - 8) / 2
    for n, text in ipairs({ m.kind, m.order }) do
        local x = FROM_X + (n - 1) * (w + 8)
        box(x, y, w, 42, C, m.open, m.open)
        zone("key", x, y, w, 42, "sets")
        local right = x + w - 10 - key_width(m.key, m.pad, 28)
        key(m.key, right, y + 7, 28, C, m.pad)
        right = right - 10
        if n == 2 then
            arrow(m.up, right - 20, y + 11, 20, C.soft)
            right = right - 28
        end
        write(text, x + 14, y + 9, 17, C.text, 1, 0, right - x - 14)
    end
    if m.parts == nil then
        return
    end
    y = y + 42 + 8
    w = (ROOM - 12) / 3
    for p, part in ipairs(m.parts) do
        write(part.title, FROM_X, y, 17, C.soft, 1, 0, ROOM)
        y = y + 27
        for i, c in ipairs(part.cells) do
            local x, cy = FROM_X + (i - 1) % 3 * (w + 6), y + math.floor((i - 1) / 3) * 47
            zone("cell", x, cy, w, 42, p, i)
            if c.active and not c.on then
                box(x, cy, w, 42, C, true, true)
            else
                rect(x, cy, w, 42, c.on and C.accent or C.s1, 10)
            end
            local right = x + w - 12
            if c.arrow then
                arrow(m.up, right - 18, cy + 12, 18, c.on and C.ink or C.accent)
                right = right - 24
            elseif c.value ~= nil then
                right = right - write(c.value, right, cy + 11, 15, c.on and C.ink or C.soft, 0, 2) - 6
            end
            local size = 16
            while size > 13 and width(c.name, size, 1) > right - x - 12 do
                size = size - 1
            end
            write(c.name, x + 12, cy + 21 - size * 0.68, size, c.on and C.ink or C.text, 1, 0, right - x - 12)
        end
        y = y + math.ceil(#part.cells / 3) * 47 + 6
    end
end

local function entries(m, C)
    local all, pad = 0, 24
    local side = m.filters ~= nil and key_width(m.show, m.pad, 30) + 8 or 0 -- the button that switches, before the three words
    local size, mark = 26, m.odd and 32 or 0
    if m.filters ~= nil then
        for n = 1, 3 do
            all = all + width(m.filters[n], 17, 1)
        end
        while pad > 14 and width(m.name, size, 1) > ROOM - all - pad * 3 - side - 14 - mark do
            pad = pad - 2
        end
        all = all + pad * 3
    end
    local free = ROOM - all - side - (all > 0 and 14 or 0) - mark
    while size > 18 and width(m.name, size, 1) > free do
        size = size - 1
    end
    local y = Y + TOP + 10
    local named = write(m.name, FROM_X, y + 17 - size * 0.66, size, C.text, 1, 0, free)
    if m.odd then
        odd(FROM_X + named + 10, y + 6, C)
    end
    for n, line in ipairs(lines_of(m.hint, 17, ROOM)) do
        if n <= 2 then
            write(line, FROM_X, y + 14 + n * 23, 17, C.soft)
        end
    end
    local under = y + 62 + more
    if m.counts ~= nil then
        local c, size, x = m.counts, 17, FROM_X
        local first, second = c.green ~= nil and c.green.text or c.none, c.gold.text
        local room = ROOM - (m.switch ~= nil and width(m.switch[1], 15, 1) + width(m.switch[2], 15, 1) + 60 or 0)
        while size > 12 and width(first, size, 1) + 20 + width(second, size, 1) > room do
            size = size - 1
        end
        x = x + write(first, x, under, size, c.green ~= nil and C.green or C.soft, 1) + 20
        write(second, x, under, size, C.gold, 1)
    end
    if m.filters ~= nil then
        local x = FROM_X + ROOM
        rect(x - all, y, all, 34, C.s1, 10)
        key(m.show, x - all - side, y + 2, 30, C, m.pad, false)
        for n = 3, 1, -1 do
            local w = width(m.filters[n], 17, 1) + pad
            x = x - w
            if n == m.filter then
                picked(x, y, w, 34, C, 10)
            else
                zone("filter", x, y, w, 34, n)
            end
            write(m.filters[n], x + pad / 2, y + 5, 17, n == m.filter and C.ink or C.text, 1)
        end
    end
    if m.switch ~= nil then
        local x = FROM_X + ROOM
        for n = 2, 1, -1 do
            local w = width(m.switch[n], 15, 1) + 24
            x = x - w
            rect(x, under, w, 24, n == m.switch.on and C.accent or C.s1, 8)
            if n ~= m.switch.on then
                zone("key", x, under, w, 24, "sets")
            end
            write(m.switch[n], x + 12, under + 2, 15, n == m.switch.on and C.ink or C.text, 1)
        end
    end
    local FROM_Y = FROM_Y
    if m.cars ~= nil then
        cars_draw(m.cars, C)
        FROM_Y = FROM_Y + CARS_H
        if m.cars.open then
            return
        end
    end
    if m.empty ~= nil then
        write(m.empty, FROM_X + ROOM / 2, FROM_Y + 120, 20, C.soft, 0, 1)
    end
    if m.entries == nil then
        return
    end
    ui.push_clip_rect((FROM_X - 5) * k, (FROM_Y - 5) * k, (ROOM + 10) * k, (HIGH - FROM_Y + 4) * k)
    local how = KIND[m.kind]
    for _, e in ipairs(m.entries) do
        local x, y = FROM_X + e.x, FROM_Y + e.y
        local lit = e.on and m.focus == "entries"
        local dim = e.found and not lit and not e.bright and 0.55 or 1
        if not e.head or e.fold then
            if lit then
                picked(x, y, e.w, e.h, C, 10)
            else
                rect(x, y, e.w, e.h, e.on and C.s2 or C.s1, 10)
            end
            local from = math.max(y, FROM_Y)
            zone("entry", x, from, e.w, math.min(y + e.h, HIGH) - from, e.nth)
        end
        if e.fold then
            local ink = lit and C.ink or C.text
            icon(e.open and "fold" or "forth", x + 14, y + 10, 24, lit and C.ink or C.soft)
            local right = x + e.w - 18
            if e.part >= 1 then
                icon("check", right - 22, y + 11, 22, lit and C.ink or C.good)
                right = right - 32
            end
            local w = write(e.value, right, y + 11, 17, lit and C.ink or C.soft, 0, 2)
            write(e.name, x + 50, y + 8, 20, ink, 1, 0, right - w - 14 - (x + 50))
            bar(x + 14, y + 42, e.w - 28, 5, e.part, lit and { bar = { C.ink[1], C.ink[2], C.ink[3], 0.25 }, accent = C.ink, good = C.ink } or { bar = C.bar, accent = C.gold, good = C.good }, e.part >= 1)
        elseif e.head then
            write(host.capitals(e.name), x + 4, y + 6, 16, C.soft, 2, 0, e.w - 60)
            write(e.value, x + e.w - 8, y + 6, 16, C.soft, 0, 2)
        elseif m.kind == "rows" or m.kind == "pairs" then
            icon(e.icon, x + 12, y + 16, 24, lit and C.ink or e.tint or C.accent, dim)
            local right = x + e.w - 12
            if e.found then
                icon("check", right - 22, y + 17, 22, lit and C.ink or C.good)
                right = right - 28
            end
            local room = right - (x + 46)
            if m.kind == "pairs" and width(e.name, 20, 1) > room and m.cat ~= nil then
                tight[m.cat] = true -- one below the other from the next tick on
            end
            write(e.name, x + 46, y + 4, 20, lit and C.ink or C.text, 1, 0, room, dim)
            write(e.more ~= nil and e.value .. (e.value ~= "" and ", " or "") .. e.more or e.value, x + 46, y + 29, 17, lit and C.ink or C.soft, 0, 0, room, dim)
        else
            local high = e.h - CAPTION
            if y + e.h > FROM_Y - 160 and y < HIGH + 160 then
                local there = picture(e.picture, x, y, e.w, high, dim)
                if not there then
                    icon(e.icon, x + e.w / 2 - 36, y + high / 2 - 36, 72, lit and C.ink or e.tint or C.accent, dim * 0.9)
                end
            end
            if e.found then
                rect(x + e.w - 40, y + 8, 32, 32, C.side, 16)
                icon("check", x + e.w - 35, y + 13, 22, C.good)
            end
            local size, left = 18, m.kind == "cards" and 8 or 12
            while size > 14 and width(e.name, size, 1) > e.w - left * 2 do
                size = size - 1
            end
            write(e.name, x + left, y + high + 17 - size * 0.67, size, lit and C.ink or C.text, 1, 0, e.w - left * 2, dim)
            write(e.value, x + left, y + high + 30, 16, lit and C.ink or C.soft, 0, 0, e.w - left * 2, dim)
        end
    end
    ui.pop_clip_rect()
    scroller(FROM_X + ROOM + 8, FROM_Y, HIGH - FROM_Y - 10, m.scroll, C)
end

-- What a job needs, and what of it is taken (completionist_jobs).
local function needs_high(n, w)
    return 38 + #n.rows * 51 + (n.note ~= nil and #lines_of(n.note, 17, w - 28) * 23 + 8 or 0) + 8
end
local function needs_draw(n, x, y, w, C)
    rect(x, y, w, needs_high(n, w) - 8, C.s1, 12)
    local right = x + w - 14
    if n.head ~= nil then
        right = right - write(n.head, right, y + 8, 17, n.done and C.good or n.got ~= nil and C.gold or C.soft, 1, 2) - 12
    end
    write(host.L("Needed to complete"), x + 14, y + 5, 20, C.text, 1, 0, right - x - 14)
    y = y + 38
    for _, o in ipairs(n.rows) do
        rect(x + 6, y, w - 12, 46, C.mid, 10)
        icon(o.icon, x + 18, y + 11, 24, o.taken and C.good or C.accent)
        local room = w - 12 - 46 - 12
        if o.taken ~= nil then
            local word = host.L(o.taken and "Taken" or "Not taken")
            local far = write(word, x + w - 18, y + 11, 17, o.taken and C.good or C.gold, 1, 2) + 12
            if o.taken then
                icon("check", x + w - 18 - far - 14, y + 12, 22, C.good)
                far = far + 28
            end
            room = room - far
        end
        local size = 19
        while size > 16 and width(o.name, size, 1) > room do
            size = size - 1
        end
        write(o.name, x + 52, y + 12 - size * 0.5, size, C.text, 1, 0, room)
        write(o.kind, x + 52, y + 23, 16, C.soft, 0, 0, room)
        y = y + 51
    end
    if n.note ~= nil then
        for _, line in ipairs(lines_of(n.note, 17, w - 28)) do
            write(line, x + 14, y, 17, C.soft)
            y = y + 23
        end
        y = y + 8
    end
    return y + 8
end

local STATS = { "Speed", "Acceleration", "Asphalt Handling", "Off-Road Handling", "Strength" }
-- A text in a box of its own, as high as it needs. Returns where the next one begins.
local function boxed(parts, x, y, w, bottom, C)
    local high, step = 16, 0
    for _, part in ipairs(parts) do
        part.lines = lines_of(part.text or "", part.size, w - 28, part.weight)
        step = part.size + 7
        for n = #part.lines, 1, -1 do
            if y + high + n * step > bottom then
                part.most = n - 1
            end
        end
        part.most = math.max(0, part.most or #part.lines)
        high = high + part.most * step + (part.most > 0 and part.gap or 0)
    end
    if high <= 16 then
        return y
    end
    rect(x, y, w, high, C.s1, 12)
    local at_y = y + 7
    for _, part in ipairs(parts) do
        for n = 1, part.most do
            rich(part.lines[n], x + 14, at_y, part.size, part.c, part.weight or 0)
            at_y = at_y + part.size + 7
        end
        at_y = at_y + (part.most > 0 and part.gap or 0)
    end
    return y + high + 8
end
-- How a list is counted, while it is picked on the left.
local function explain(d, C)
    local c = d.check
    local x, y, w = SIDE + 12, Y + TOP + 12, RIGHT - 24
    write(d.name, x, y, 31, C.text, 1, 0, w)
    y = y + 42
    write(host.L("How this list is counted"), x, y, 18, C.accent, 0, 0, w)
    y = y + 36
    local half = (w - 10) / 2
    for n, part in ipairs({ { "The game says", c.game }, { "Ticked in the mod", c.mod } }) do
        local bx = x + (n - 1) * (half + 10)
        rect(bx, y, half, c.units ~= nil and 122 or 96, C.s1, 12)
        write(host.L(part[1]), bx + 14, y + 8, 18, C.soft, 0, 0, half - 28)
        local size = 44
        while size > 22 and width(part[2], size, 1) > half - 28 do
            size = size - 2
        end
        write(part[2], bx + 14, y + 32 + (44 - size) / 2, size, C.text, 1)
        if c.units ~= nil then
            write(c.units[n], bx + 14, y + 90, 17, C.soft, 0, 0, half - 28)
        end
    end
    y = y + (c.units ~= nil and 122 or 96) + 18
    if c.same then
        icon("check", x, y + 1, 28, C.good)
    elseif c.odd then
        odd(x + 3, y + 4, C)
    end
    local from = (c.same or c.odd) and 38 or 0
    for _, line in ipairs(lines_of(c.line, 24, w - from, 1)) do
        write(line, x + from, y, 24, c.same and C.good or C.text, 1)
        y = y + 32
    end
    y = y + 14
    for _, part in ipairs({ { "Why", c.why }, { "What you can do", c.todo } }) do
        if part[2] ~= nil then
            y = boxed({ { text = host.L(part[1]), size = 18, c = C.accent, weight = 1, gap = 4 }, { text = part[2], size = 21, c = C.text, gap = 0 } }, x, y, w, HIGH - 12, C)
        end
    end
end

local function detail(d, C)
    if d.check ~= nil then
        return explain(d, C)
    end
    local x, y, w = SIDE + 12, Y + TOP + 12, RIGHT - 24
    local bottom = HIGH - 8
    if d.picture == nil then -- icon, name and the line below it in one box
        local names, room = {}, w - 14 - 56 - 14 - 12
        for n, line in ipairs(lines_of(d.name, 31, room, 1)) do
            names[n] = n <= 3 and line or nil
        end
        local under = lines_of(d.under or "", 18, room)
        local tall = #names * 38 + math.min(3, #under) * 25
        local high = math.max(56, tall) + 20
        rect(x, y, w, high, C.s1, 12)
        if d.icon ~= nil then
            icon(d.icon, x + 14, y + (high - 56) / 2, 56, d.tint or C.accent)
        end
        local ty = y + (high - tall) / 2 - 2
        for _, line in ipairs(names) do
            write(line, x + 84, ty, 31, C.text, 1, 0, room)
            ty = ty + 38
        end
        for n, line in ipairs(under) do
            if n <= 3 then
                write(line, x + 84, ty + 1, 18, C.accent)
                ty = ty + 25
            end
        end
        y = y + high + 8
    else
        local tall = d.ph > d.pw
        local high = tall and 340 or 243
        local s = math.min(w / d.pw, (high - (tall and 24 or 0)) / d.ph)
        local pw, ph = d.pw * s, d.ph * s
        shade(x, y, w, high, C.card0, C.s1, true, 12)
        if not picture(d.picture, x + (w - pw) / 2, y + (high - ph) / 2, pw, ph) and d.icon ~= nil then
            icon(d.icon, x + w / 2 - 44, y + high / 2 - 44, 88, d.tint or C.accent)
        end
        y = y + high + 6
        for n, line in ipairs(lines_of(d.name, 31, w, 1)) do
            if n <= 2 then
                write(line, x, y, 31, C.text, 1)
                y = y + 38
            end
        end
        for n, line in ipairs(lines_of(d.under or "", 18, w)) do
            if n <= 2 then
                write(line, x, y + 1, 18, C.accent)
                y = y + 25
            end
        end
        y = y + 8
    end
    if d.counts ~= nil then
        local all = { d.counts.green or { text = d.counts.none, none = true }, d.counts.gold }
        rect(x, y, w, all[1].none and 104 or 140, C.s1, 12)
        y = y + 8
        for _, c in ipairs(all) do
            local size = c.none and 19 or 24
            while size > 17 and width(c.text, size, 1) > w - 28 do
                size = size - 1
            end
            write(c.text, x + 14, y, size, c.none and C.soft or c == d.counts.gold and C.gold or C.green, 1, 0, w - 28)
            y = y + (c.none and 30 or 37)
            if not c.none then
                both(x + 14, y, w - 28, 8, 0, c == d.counts.green and c.part or nil, c == d.counts.gold and c.part or nil, C)
                y = y + 26
            end
        end
        y = y + 14
    elseif d.count ~= nil and d.count ~= "" and d.part ~= nil then
        rect(x, y, w, 84, C.s1, 12)
        write(d.count, x + 14, y + 4, 40, d.done and C.good or C.text, 1, 0, w - 28)
        bar(x + 14, y + 64, w - 28, 8, d.part, C, d.done)
        y = y + 92
    elseif d.count ~= nil and d.count ~= "" then
        write(d.count, x, y, 26, C.accent, 1, 0, w)
        y = y + 44
    end
    local s = d.stats
    if s ~= nil then
        bottom = bottom - 184
    end
    y = boxed({ { text = d.text, size = 21, c = C.text, gap = 6 }, { text = d.extra, size = 19, c = C.soft, gap = 4 }, { text = d.code, size = 24, c = C.gold, weight = 1, gap = 0 } }, x, y, w, bottom - (d.needs ~= nil and needs_high(d.needs, w) or 0), C)
    if d.needs ~= nil then
        y = needs_draw(d.needs, x, y, w, C)
    end
    if d.facts ~= nil then
        local half, col = (w - 8) / 2, 0
        for _, f in ipairs(d.facts) do
            local whole = #f[2] > 24
            if whole and col == 1 then
                y, col = y + 64, 0
            end
            if y + 58 > bottom then
                break
            end
            local fx, fw = x + col * (half + 8), whole and w or half
            rect(fx, y, fw, 58, C.s1, 12)
            write(host.L(f[1]), fx + 14, y + 4, 17, C.soft, 0, 0, fw - 28)
            write(f[2], fx + 14, y + 26, 20, C.text, 1, 0, fw - 28)
            col = whole and 0 or 1 - col
            if col == 0 then
                y = y + 64
            end
        end
    end
    local odd_one = d.facts ~= nil and #d.facts % 2 == 1 and 64 or 0
    if d.near ~= nil and #d.near > 0 and y + odd_one + 72 <= HIGH - 8 then
        y = y + odd_one + 2
        write(host.L("Also near this place"), x + 2, y, 17, C.accent, 1, 0, w - 4)
        y = y + 26
        for _, o in ipairs(d.near) do
            if y + 42 <= HIGH - 8 then
                rect(x, y, w, 42, C.s1, 10)
                icon(o.icon, x + 12, y + 10, 22, o.tint or C.accent)
                local far = write(o.far, x + w - 14, y + 10, 17, C.soft, 0, 2)
                write(o.name, x + 44, y + 8, 19, C.text, 1, 0, w - 44 - 14 - far - 12)
                y = y + 47
            end
        end
    end
    if s ~= nil then
        y = HIGH - 8 - 176
        rect(x, y, w, 176, C.s1, 12)
        local right = x + w - 14
        right = right - write(s.tbd and "TBD" or tostring(s[7]), right, y + 4, 22, C.text, 2, 2) - 6
        right = right - write(host.L("Street"), right, y + 9, 17, C.soft, 0, 2) - 14
        right = right - write(s.tbd and "TBD" or tostring(s[6]), right, y + 4, 22, C.text, 2, 2) - 6
        right = right - write(host.L("Off-road"), right, y + 9, 17, C.soft, 0, 2) - 12
        write(host.L(s.title or "Base Model Stats"), x + 14, y + 9, 17, C.accent, 1, 0, right - x - 14)
        y = y + 40
        local half = (w - 28 - 20) / 2
        for n, name in ipairs(STATS) do
            local sx, sy = x + 14 + (n - 1) % 2 * (half + 20), y + math.floor((n - 1) / 2) * 44
            local value = write(s.tbd and "TBD" or string.format("%.1f", s[n] / 10), sx + half, sy, 17, s.tbd and C.soft or C.text, 1, 2)
            write(host.L(name), sx, sy, 17, C.text, 0, 0, half - value - 8)
            bar(sx, sy + 26, half, 8, s.tbd and 0 or s[n] / 100, C, true)
        end
    end
end

local function rows(m, C)
    local wide_ones = m.binds == nil and SIDE - X - 36 or 560
    shade(X, Y + TOP, m.binds == nil and SIDE - X or W, H - TOP - FOOT, C.mid1, C.mid, true)
    for n, r in ipairs(m.rows) do
        local x, y, w = X + 12, LIST_Y + (n - 1) * SET_H, wide_ones
        local own = r.inside and 34 or 0
        zone("row", x + own, y, w - own, SET_H - 4, r.nth)
        if r.on then
            picked(x + own, y, w - own, SET_H - 4, C, 10)
        else
            rect(x + own, y, w - own, SET_H - 4, C.s1, 10)
        end
        if r.icon ~= nil then
            icon(r.icon, x + 12 + own, y + 10, 24, r.on and C.ink or r.tint or r.dim and C.soft or C.accent)
        end
        local right = x + w - 14
        local vw = 0
        if r.done and not r.on then
            icon("check", right - 22, y + 11, 22, C.good)
            vw = 22
        else
            vw = write(r.value, right, y + 9, 19, r.on and C.ink or r.set and C.accent or C.soft, r.set and 1 or 0, 2, 360)
        end
        write(r.label, x + 46 + own, y + 8, 20, r.on and C.ink or r.dim and C.soft or C.text, 1, 0, right - vw - 16 - (x + 46 + own))
    end
    if m.bar[3] > m.bar[2] then
        scroller(X + 12 + wide_ones + 6, LIST_Y, HIGH - LIST_Y - (m.binds == nil and 10 or 90), m.bar, C)
    end
    if m.binds == nil then
        return
    end
    local x, right = X + 12 + 560 + 24, X + W - 14
    local kx, px = right - 10 - 220 - 8 - 170, right - 10 - 220
    write(host.L("General"), X + 12, LIST_Y - 38, 23, C.text, 1)
    write(host.L("Keybinds"), x, LIST_Y - 38, 23, C.text, 1, 0, kx - x - 10)
    write(host.L("Keyboard"), kx + 85, LIST_Y - 31, 17, C.soft, 0, 1, 170)
    write(host.L("Controller"), px + 110, LIST_Y - 31, 17, C.soft, 0, 1, 220)
    for n, b in ipairs(m.binds) do
        local y = LIST_Y + (n - 1) * BIND_H
        rect(x, y, right - x, BIND_H - 5, C.s1, 10)
        write(b.name, x + 14, y + (b.warn ~= nil and 1 or 7), 20, C.text, 1, 0, kx - x - 24)
        local size, ty = 17, y + 35
        if b.warn ~= nil then
            for i, line in ipairs(lines_of(b.warn, 17, kx - x - 24)) do
                if i <= 2 then
                    write(line, x + 14, y + 26 + (i - 1) * 20, size, C.gold)
                end
            end
        else
            write(b.when, x + 14, ty, size, C.soft, 0, 0, kx - x - 24)
        end
        for _, c in ipairs({ { b.key, kx, 170 }, { b.pad, px, 220, true } }) do
            local v, cx, cw = c[1], c[2], c[3]
            if v == nil then
                write("-", cx + cw / 2, y + 22, 18, C.soft, 1, 1)
            else
                zone("bind", cx, y + 12, cw, 45, b.nth, c[4] and "pad" or "key")
                if v.taken then
                    rect(cx, y + 12, cw, 45, C.gold, 10)
                end
                local edge = v.taken and 3 or 0
                rect(cx + edge, y + 12 + edge, cw - edge * 2, 45 - edge * 2, v.on and C.accent or C.s2, 10 - edge)
                local ink = v.on and C.ink or (v.off or v.taken) and C.soft or C.text
                if c[4] and not v.off then
                    key(v.text, cx + cw / 2 - key_width(v.text, true, 34) / 2, y + 17, 34, C, true, v.on, v.taken and 0.45 or 1)
                else
                    write(v.text, cx + cw / 2, y + 22, 18, ink, 1, 1, cw - 16)
                end
            end
        end
    end
    if m.binds_bar[3] > m.binds_bar[2] then
        scroller(right + 4, LIST_Y, m.binds_bar[2] - 5, m.binds_bar, C)
    end
    local lines = lines_of(m.note, 18, W - 26 - 28)
    rect(X + 12, HIGH - NOTE_H - 6, W - 26, NOTE_H, C.s1, 12)
    for n, line in ipairs(lines) do
        if n <= 2 then
            write(line, X + 26, HIGH - NOTE_H - 6 + (#lines > 1 and 7 or 20) + (n - 1) * 25, 18, C.text)
        end
    end
end

local function home_draw(h, C)
    local gap = 14
    local x, w = X + 14, (W - 28 - gap) / 2
    for _, c in ipairs(h.cards) do
        local ink = c.gold and C.gold or C.green
        rect(x, Y + TOP + 12, w, 104, C.s1, 12)
        write(c.name, x + 18, Y + TOP + 19, 24, C.text, 1, 0, w - 200)
        write(c.note, x + 18, Y + TOP + 53, 17, C.soft, 0, 0, w - 200)
        write(c.part ~= nil and string.format("%.1f%%", c.part * 100) or "-", x + w - 18, Y + TOP + 18, 44, ink, 1, 2)
        both(x + 18, Y + TOP + 92, w - 36, 10, 0, not c.gold and (c.part or 0) or nil, c.gold and (c.part or 0) or nil, C)
        x = x + w + gap
    end
    local top, most = Y + TOP + 126, 5
    for _, c in ipairs(h.columns) do
        most = math.max(most, #c.rows)
    end
    x, w = X + 14, (W - 28 - gap * 2) / 3
    local step_h = math.min(98, math.floor((HIGH - (h.note ~= nil and 30 or 4) - top - 32) / most))
    local high = step_h - 6
    for i, c in ipairs(h.columns) do
        write(c.title, x, top, 20, i == 2 and C.green or i == 3 and C.gold or C.text, 1, 0, w)
        if c.empty ~= nil then
            write(c.empty, x, top + 36, 18, C.soft, 0, 0, w)
        end
        for n, o in ipairs(c.rows) do
            local y = top + 32 + (n - 1) * step_h
            box(x, y, w, high, C, o.on, o.on)
            zone("home", x, y, w, high, i, n)
            icon(o.icon, x + 14, y + 10, 28, C.accent)
            local right = x + w - 14
            if o.under ~= nil then
                right = right - write(o.value, right, y + 8, 20, o.green ~= nil and C.green or C.gold, 1, 2) - 14
                write(o.name, x + 54, y + 6, 21, C.text, 1, 0, right - x - 54)
                write(o.under, x + 54, y + 34, 16, C.soft, 0, 0, w - 68)
                both(x + 14, y + high - 17, w - 28, 8, 0, o.green, o.gold, C)
            else
                if o.gold ~= nil then
                    right = right - write(percent(o.gold), right, y + 8, 20, C.gold, 1, 2) - 14
                end
                if o.green ~= nil then
                    right = right - write(percent(o.green), right, y + 8, 20, C.green, 1, 2) - 14
                end
                write(o.name, x + 54, y + 7, 21, C.text, 1, 0, right - x - 54)
                both(x + 14, y + high - 29, w - 28, 8, 4, o.green, o.gold, C)
            end
        end
        x = x + w + gap
    end
    if h.note ~= nil then
        write(h.note, X + 14, HIGH - 26, 17, C.soft, 0, 0, W - 28)
    end
end

local function draw(m)
    local C = m.C
    head(m, C)
    if m.home ~= nil then
        shade(X, Y + TOP, W, H - TOP - FOOT, C.side1, C.side, true)
        home_draw(m.home, C)
        hints(m, C)
        return
    end
    if not m.plain then
        shade(X, Y + TOP, LEFT, H - TOP - FOOT, C.side1, C.side, true)
    end
    if m.binds == nil then
        shade(SIDE, Y + TOP, RIGHT, H - TOP - FOOT, C.side1, C.side, true)
    end
    if m.detail ~= nil then -- first: its picture goes before those of the entries
        detail(m.detail, C)
    end
    if m.plain then
        rows(m, C)
    else
        shade(MID, Y + TOP, SIDE - MID, H - TOP - FOOT, C.mid1, C.mid, true)
    end
    local w = (m.plain and SIDE - X or LEFT) - 24 - (m.plain and 10 or 6)
    local big = 30
    while big > 17 and width(host.capitals(m.page), big, 2) > w do
        big = big - 1
    end
    write(host.capitals(m.page), X + 14, Y + TOP + 26 - big * 0.67, big, C.text, 2, 0, w)
    local y = Y + TOP + 48
    local names = { host.L("100% Checklist"), host.L("Completionist") }
    local label = math.max(126, width(names[1], 18, 1), width(names[2], 18, 1)) + 10
    for n, part in ipairs({ m.green or -1, m.gold or -1 }) do
        if part >= 0 then
            local c = n == 1 and C.green or C.gold
            write(names[n], X + 14, y, 18, c, 1)
            write(percent(part), X + 14 + w - 4, y, 18, c, 1, 2)
            both(X + 14 + label, y + 8, w - label - 58, 10, 0, n == 1 and part or nil, n == 2 and part or nil, C)
            y = y + 28
        end
    end
    if not m.plain then
        lists(m, C)
        entries(m, C)
        if m.bar ~= nil and m.bar[3] > m.bar[2] then
            scroller(MID - 12, LIST_Y, HIGH - LIST_Y - 10, m.bar, C)
        end
    end
    hints(m, C)
    if m.toast ~= nil and m.ask == nil then
        local tw = math.min(640, width(m.toast, 19, 1))
        rect(X + W - 14 - tw - 36, HIGH - 54, tw + 36, 46, C.head, 12)
        write(m.toast, X + W - 32 - tw, HIGH - 43, 19, C.text, 1, 0, 640)
    end
    if m.ask ~= nil then
        rect(X, Y, W, H, { 0, 0, 0, 0.5 }, 16)
        local bx, by = X + W / 2 - 330, Y + H / 2 - 90
        if M ~= nil then
            M.clear()
        end
        rect(bx, by, 660, 180, C.accent, 16)
        rect(bx + 3, by + 3, 654, 174, C.s1, 14)
        write(m.ask.title, bx + 28, by + 22, 26, C.accent, 1)
        write(m.ask.name, bx + 28, by + 66, 21, C.text, 0, 0, 604)
        local at_x = bx + 28
        for n, one in ipairs({ m.ask.yes, m.ask.no }) do
            local from = at_x
            at_x = at_x + key(one[1], at_x, by + 122, 34, C, m.pad, n == 1) + 8
            at_x = at_x + write(one[2], at_x, by + 126, 19, C.text) + 32
            zone("key", from - 4, by + 118, at_x - 32 - from + 8, 42, n == 1 and "accept" or "back")
        end
    end
end

-- The pointer, and a light over what it is on: a white arrow with a black edge. The point that clicks is its tip.
local ARROW = { { 0, 0 }, { 0, 26 }, { 7, 19 }, { 19, 18 } }
local function pointer(C, w, h)
    local what, _, _, zx, zy, zw, zh = M.on()
    if what ~= nil then
        rect(zx, zy, zw, zh, C.text, 8, 0.12)
    end
    if ui.draw_line == nil then
        return
    end
    local x, y = M.place()
    for pass = 1, 2 do
        local wide, c = pass == 1 and 6 or 2.5, pass - 1
        for i, a in ipairs(ARROW) do
            local b = ARROW[i % #ARROW + 1]
            ui.draw_line((x + a[1]) * k, (y + a[2]) * k, (x + b[1]) * k, (y + b[2]) * k, c, c, c, fade, wide * k)
        end
        for _, a in ipairs(ARROW) do -- round corners, as wide as the lines: no gaps where two of them meet
            ui.draw_rect((x + a[1] - wide / 2) * k, (y + a[2] - wide / 2) * k, wide * k, wide * k, c, c, c, fade, wide / 2 * k)
        end
    end
end

-- Around the menu's own drawing on the tick: a closed menu leaves nothing behind.
local seen = false
function wide.show()
    seen = true
    wide.layer = wide.layer + 1
    wide.build()
end
function wide.tick(dt)
    ask_sheet(dt)
    if not seen then
        wide.model, born = nil, nil
        wide.layer = 0
    end
    seen = false
end

-- On every frame of VISE's layer.
function wide.frame()
    ui = vise.ui
    layer_up = true
    try_sheet()
    wide.ready = ui.draw_text_px ~= nil and ui.measure_text_px ~= nil and ui.draw_image ~= nil and ui.push_clip_rect ~= nil
    local m = wide.model
    if m == nil or not wide.ready then
        wide.layer = 0
        return
    end
    local w, h = ui.viewport_size()
    if w < 100 or h < 100 then
        wide.layer = 0
        return
    end
    k = math.min(w / 1920, h / 1080)
    if ui.measure_text_px("A", 20 * k, 0) <= 0 then
        return -- it has no letters: soon the narrow menu
    end
    W = math.max(1500, math.min(WIDEST, math.ceil(tabs_need(m))))
    X = (w / k - W) / 2 -- in the middle, also on a wider screen
    MID, SIDE = X + LEFT, X + W - RIGHT
    FROM_X, ROOM = MID + 12, W - LEFT - RIGHT - 32
    Y = (h / k - H) / 2
    more = m.hint ~= nil and #lines_of(m.hint, 17, ROOM) > 1 and 22 or 0
    HIGH, LIST_Y, FROM_Y = Y + H - FOOT, Y + LIST_TOP, Y + FROM_TOP + more
    local now = vise.perf.now_ms()
    born = born or now
    fade = math.min(1, (now - born) / 120)
    left_now = PER_FRAME
    if M ~= nil then
        M.begin(w / k, h / k)
    end
    draw(m)
    if M ~= nil and M.live and M.shown then
        pointer(m.C, w / k, h / k)
    end
    wide.layer = 0
end

return wide
