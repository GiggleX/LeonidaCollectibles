--!nonstrict
-- The wide menu: the categories, the lists of the open one, the entries of the open list, and the picked one with picture and details.
-- Added for Leonida Collectibles. The menu itself (lists, ticks, routes, settings) stays leonidacollectibles.luau's:
-- this only says what the keys do here (wide.update), writes down what is to be seen (wide.build, on the tick) and draws it
-- (wide.frame, on every frame of VISE's layer, where no natives work and the writing can be measured).
-- Which lists are on which page comes from leonidacollectibles_lines.luau and is not known here.
local LAYER = require("leonidacollectibles_layer")
local LETTERS_OF = require("leonidacollectibles_letters")
local OPTIONS = require("leonidacollectibles_options") -- the settings
local CLOSING = require("leonidacollectibles_closing") -- the picture cards
local wide = { units = require("leonidacollectibles_units"), layer = 0, model = nil, focus = "lists" } -- focus: "cats", "lists" or "entries"

local BASE = 1487 -- the panel gets wider when names need it (another language), up to what the screen has
local X, Y, W, H = 216, 122, BASE, 836 -- on a screen 1920 x 1080
local FOOT = 40
local EDGE_GAP = 26 -- pixels that stay free around the panel, left and right together: 10 of them are its outer edge
local CATS, LISTS = 224, 290 -- how wide the categories and the lists are. Each column is a panel in a frame, 4 apart
local RIGHT = 462 -- how wide the details are
-- The sizes of all texts. A size is the height of the line, so its letters are about 0.75 of it. Only smaller where a text would be cut.
local NAME, TITLE, ENTRY, ROW, FAR, SMALL = 30, 26, 23, 22, 21, 20 -- TITLE: the details, where a name has no room
local LOOK = { -- how the menu looks, in one place. round: corners (menu, column, everything else), bar: the ends of bars as a part of their height,
    -- edge: the frame of a column, title and name: texts of the columns' titles, and of the categories and groups, stat: the bars of the ratings.
    -- Rounder, as an alternative: menu 14, col 14, box 9, bar 0.5, edge 1.5, title 32, name 26, stat 8, inset 8
    menu = 3, col = 2, box = 2, bar = 0, edge = 1, title = 24, name = 21, stat = 6, inset = 0,
    cats = 224, lists = 290, -- how wide the first two columns are at least
    mid = 21, line = 38, -- of the band with the title: its middle and the line below it, from the top of the menu
    label = 19, body = 21, small = 19, -- the details: the capitals above a part, all texts, and the second line of a needed item
    top = 84, gap = 13, -- the details: how high the part with the name is, and the room between two parts
    picture = 220, tall = 300, band = 52, band2 = 64, -- a picture, an upright one, and the name below it, also with a line under the name
}
local CAPS = 0.548 -- the middle of a capital letter, from the top of its line (1.33 em in Segoe UI)
local LIST_X, MID, SIDE = X + CATS, X + CATS + LISTS, X + W - RIGHT -- where the lists, the entries and the details begin
local HIGH = Y + H - FOOT -- the end of all columns
local LIST_TOP = 44 -- where the rows of all columns begin, below the band with the title
local LIST_Y, LIST_H, GROUP_H = Y + LIST_TOP, 37, 26
local ROOM = BASE - CATS - LISTS - RIGHT - 20 -- for an entry
local FROM_X, FROM_Y = MID + 8, Y + LIST_TOP
local BOTH = 122 -- the box with both numbers on What Next
local SET_H = 42 -- the rows of a page without lists
local GROUPS = { "Needed for 100%", "Completionist", "Extras", "Almost done" } -- the parts of a page, and the one of What Next
local KIND = { -- how entries look: how high a row is, and its picture
    tiles = { high = 34, w = 46, h = 26 },
    cards = { high = 34, w = 26, h = 26 },
    rows = { high = 34, w = 26, h = 26 },
}
local GAP = 3 -- between the rows
local CARS_H = 42 -- the two buttons above the vehicles
-- Every surface is solid: with any alpha the game shines through, also with one close to 1.
-- head, tab: the top bar and its closed tabs. side: the lists, the details, the bottom bar. mid: the entries.
-- s1: every row and box. s2: the headings of sets, the keys. open: the open row of a column. bar: the empty part of a bar.
local SOLID = {
    vice = "3e1a58 4f2d67 0f0b1a 1b1628 3a2058 532c74 614080 ff5c9e 1e0e28 f6f0fa cdb8e2 ffce54 5fd38a 6a2f78",
    tide = "0a3a52 1e4b61 07121d 101f2c 0f3a50 154a62 285f78 3ecde2 051c2a ecf7fa a9cede ffd666 5fd38a 17506a",
    dusk = "70262e 7d383f 1b0e15 2b1922 4c2230 6b2f3a 7a4650 ff924a 301212 fff3ea e2beb4 ffce54 5fd38a 7c3a3c",
    paper = "ffdeaa ffedd0 fcedd5 faf4e8 fefcf9 fde9c9 e8cfaa c92c5c fffaf4 2c2034 685a6c 8f5c00 1d7a3e fde9c9",
    night = "1a1a1e 2e2e31 060608 0f0f11 202022 28282b 454547 f4f4f6 0e0e12 f4f4f6 a2a2aa ffce54 5fd38a 323234",
    ember = "24130c 372720 080809 111113 33201a 4a2b1e 5e4034 ff6a1a 0c0c0e f2f0ec c2b0a6 ffc53d 5fd38a 5c3420",
}
local BOLD = { night = 0.35, ember = 0.15 } -- where the rows would hardly show
local PARTS = { "head", "tab", "side", "mid", "s1", "s2", "bar", "accent", "ink", "text", "soft", "gold", "green", "open" }
-- The second colours of what runs from one to another: the accent's and the top bar's.
local SECOND = { vice = "ff9a4d 8a2060", tide = "6ff0b4 0f7a86", dusk = "ffd05c a8482c", paper = "b8421f ffc98f", night = "c4c4d0 3a3a42", ember = "ffb02e 6b2a0e" }
local PER_FRAME = 4 -- pictures that are asked for at once

local host, M = nil, nil -- M: the mouse, where the add-on is (leonidacollectibles_mouse)
local solid, solid_of = nil, nil
local tones, toned = {}, 0 -- what a colour becomes behind an icon, as a chip and at the top of the details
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
        tones, toned = {}, 0
        local a, b = string.match(SECOND[id], "(%S+) (%S+)")
        solid.accent2, solid.head2 = rgb(a), rgb(b)
        -- The menu's own surfaces come from the theme's by one rule. Light themes need more of a difference for the rows.
        local light = solid.text[1] < 128
        local track, dark = solid.bar, solid.side
        solid.s1 = light and mix(solid.mid, solid.s2, 0.75) or mix(solid.mid, solid.s1, 0.5 + (BOLD[id] or 0))
        solid.s2, solid.open = solid.s1, solid.s1
        solid.bar = mix(solid.mid, track, light and 0.75 or 0.5)
        solid.edge = mix(solid.mid, track, 0.9) -- the frames
        solid.ground = mix(dark, { 0, 0, 0 }, light and 0.06 or 0.15)
        solid.col1, solid.col2 = mix(solid.mid, solid.s1, light and 0 or 0.26), mix(dark, solid.mid, 0.35)
        solid.under = mix(solid.col1, solid.col2, 0.18) -- the details where the colour of a list ends
        solid.rule = mix(solid.s1, solid.edge, 0.33) -- lines: below a title, and between parts
        solid.dim = mix(solid.soft, solid.mid, 0.4)
        solid.loss = light and { 184, 40, 30 } or { 255, 122, 107 }
        solid.lost = mix(solid.mid, solid.loss, 0.35) -- the part of a rating that is gone
        solid.warn = mix(solid.mid, solid.gold, 0.14)
        solid.lists1 = solid.col1 -- the settings use it
    end
    solid.good = host.C.good
    return solid
end
local function tone(c, C)
    local id = c[1] * 65536 + c[2] * 256 + c[3]
    local t = tones[id]
    if t == nil then
        if toned > 80 then
            tones, toned = {}, 0
        end
        t = { tile = mix(C.s1, c, 0.26), chip = mix(C.col2, c, 0.26), ink = mix(c, C.text, C.text[1] > 128 and 0.35 or 0.6), top = mix(C.col1, c, 0.35) }
        tones[id], toned = t, toned + 1
    end
    return t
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

-- Icons of subcategories that share a picture with another one.
wide.AS = { vault = "bank", videogame = "arcade", challenge = "activities", stunt = "stunts", drivethru = "stickup", decor = "scenery", fishing = "fish" }
wide.group_icon = require("leonidacollectibles_groupicons").icon -- of a group of shops
function wide.use(with)
    host, M = with, with.mouse
    for _, n in ipairs({ "build", "open" }) do
        local f = with[n]
        with[n] = function(one, two)
            wide.worked = true
            return f(one, two)
        end
    end
    OPTIONS.use(with, wide.kit)
    art = {}
    for i, name in ipairs(with.art.names) do
        art[name] = i - 1
    end
    for name, as in pairs(wide.AS) do
        art[name] = art[as]
    end
end

-- Is there a layer that can draw this? If not, leonidacollectibles_warning says why. While the game is not in front, the add-on hides its window and
-- does not ask for drawings: as long as it still sends the pointer, that is no reason for the warning.
function wide.on()
    return host ~= nil and wide.ready == true and (wide.layer < 30 or LAYER.mine and M ~= nil and M.live == true)
end

function wide.say(text)
    toast, toast_age = text, 0
end

-- What the entries are ----------------------------------------------------------------------

-- Tiles when a list has pictures. Lists of lists stay rows: their entries are of all kinds.
local function kind_of(cat)
    if cat.missions or cat.shop then
        return "rows"
    elseif cat.mixed and not cat.kinds then
        return "cards" -- entries of all kinds: all with the same tile
    end
    if kinds[cat.id] == nil then
        local how = "rows"
        local n = #cat.spots
        for k = 1, math.min(n, 40) do -- the first 20 and 20 more from all over the list: to ask for 300 takes too long
            local s = cat.spots[(k <= 20 or n <= 40) and k or math.floor((k - 20) * n / 20)]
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
local function look_of(cat)
    return cat.steps and "rows" or kind_of(cat)
end

-- Where each entry goes: one below the other. inset: the entries lie under the headings of sets. Returns the whole height.
local at = {}
local RAIL = 34 -- the timeline is drawn on the left of its entries
local function lay(list, how, rail, room)
    local y = 0
    for i, s in ipairs(list) do
        local a = at[i] or {}
        at[i] = a
        local h = s.fold and 34 or s.head and 28 or KIND[how].high
        a.x, a.y, a.w, a.h = rail, y, (room or ROOM) - rail, h
        y = y + h + GAP
    end
    for i = #at, #list + 1, -1 do
        at[i] = nil
    end
    return math.max(0, y - GAP)
end
wide.lay, wide.at = lay, at

-- The entry after i or before it. Headings are passed over, but for those that open. nil: there is none.
local function step(list, i, by)
    local k = i + by
    while list[k] ~= nil and list[k].head and not list[k].fold do
        k = k + by
    end
    return list[k] ~= nil and k or nil
end
wide.step = step
local function index(list, x)
    for i, o in ipairs(list) do
        if o == x then
            return i
        end
    end
    return nil
end

-- What "Copy link" copies: the guide of an entry. For scenery, where to tell what somebody found out: these addresses in turn.
do
    local tell, told = { { "https://fluxer.gg/SzqBWJoo", "Fluxer" }, { "https://github.com/GiggleX/LeonidaCollectibles/issues", "GitHub" } }, 0
    function wide.link_of(s, take)
        if s.link ~= nil or s.cat == nil or s.cat.id ~= "scenery" then
            return s.link, nil
        end
        local one = tell[told % #tell + 1]
        told = told + (take and 1 or 0)
        return one[1], one[2]
    end
end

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
            local own = o.id -- worked out each time it is asked for
            for _, id in ipairs(ids) do
                if own == id then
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
-- All locations of an entry, for the list on its page: an animal's or an event's areas, or the places of a watch, a book or a poster. nil: it has only the one of its marker.
-- on: the keys are in that list, at: where. The order stays while the entry is open, the distances follow the player.
wide.loc = { s = nil, on = false, at = 1, list = nil }
function wide.locations(s)
    local v = wide.loc
    if v.s ~= s then
        v.s, v.on, v.at, v.list, v.x = s, false, 1, nil, nil
        if s ~= nil and not s.fold and not s.head then
            v.list = s.areas ~= nil and host.areas(s) or s.areas == nil and not s.mission and s.what == nil and places(s) or nil
        end
    end
    if v.list ~= nil then
        local x, y = host.here()
        if v.x ~= x or v.y ~= y or v.x == nil then
            v.x, v.y = x, y
            for i, o in ipairs(v.list) do
                v[i] = host.where(o)
            end
        end
    end
    return v.list
end
-- What an entry's page leads to: the entries of what a job needs, or the animals of a hunting area. on, at: the keys, as for the locations.
-- list: an entry for each row, false where it has none. want: where the keys are once this entry is open again. back: where the player came from.
wide.ref = { s = nil, on = false, at = 1, list = nil, job = nil, want = nil }
function wide.refs(s)
    local v = wide.ref
    if v.s ~= s then
        v.s, v.on, v.at, v.list, v.job = s, false, 1, nil, nil
        if s ~= nil and not s.fold and not s.head and s.cat ~= nil then
            if s.cat.id == "hunting" then
                v.job = { at = 1, out = {} }
            elseif s.cat.needs and host.goes ~= nil then
                v.list = host.goes(s)
            end
        end
        local some = false
        for _, o in ipairs(v.list or {}) do
            some = some or o ~= false
        end
        v.list = some and v.list or nil
    end
    if v.job ~= nil and host.lives ~= nil and host.lives(s, v.job) then
        v.list, v.job = #v.job.out > 0 and v.job.out or nil, nil
    end
    if v.want ~= nil and v.want.s == s and v.list ~= nil then
        v.on, v.at, v.want = true, math.min(v.want.at, #v.list), nil
    end
    return v.list
end
function wide.routed(s, o) -- does the route lead to this location of it?
    if s.areas == nil then
        return host.going(o)
    end
    return host.going(s) and s.x == o.x and s.y == o.y
end

-- The keys ----------------------------------------------------------------------------------

-- A stick's button is also part of shortcuts such as R3 with the D-pad: it counts once it is let go, and only on its own.
local function pad_of(action) -- its button on the controller, or nil
    local ids = host.binds.menu[action]
    return ids ~= nil and host.binds.live[ids[2]] or nil
end
local function tap(action)
    local I, own = host.Input, pad_of(action)
    if I.device() ~= "pad" or (action == "extra" or action == "sort") and own ~= "LS" and own ~= "RS" then
        return I.pressed(action)
    end
    if I.pressed(action) then
        armed[action] = true
    end
    if I.held("up") or I.held("down") or I.held("left") or I.held("right") or pad_of("code") ~= own and I.held("code") or pad_of("sets") ~= own and I.held("sets") then
        armed[action] = nil
    end
    if armed[action] and not I.held(action) then
        armed[action] = nil
        return true
    end
    return false
end

-- The menu file's own code does the rest: it gets this one key.
local function hand_over(action, dt)
    local p = host.Input.state.pressed
    table.clear(p)
    p[action] = true
    return host.old(dt)
end

-- Pages without lists (settings, trophies, the map): rows from the left to the details, worked by the menu file's code.
local function plain(page)
    if page.tab or page.next or page.lists then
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
    sure = nil
    local near, k = host.nearest(cat), nil
    if near == nil then
        return
    end
    host.set_target(near)
    wide.say(host.F("Route set to %s", host.linked.title(near.name)))
    local head = host.folds.can(cat) and host.folds.head(near) or nil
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

-- The next order of the open list: by distance, by name, by set.
local function sort_on(cat)
    if host.order(cat) ~= nil then
        host.sort()
        scroll, sure = 0, nil
        wide.say(host.F("Sorted by: %s", host.order(cat)))
    end
end
-- Nearest and the code of a safe can have the same button: on an entry with a code it is the code's.
local function near_here(s)
    local _, here = places(s or {})
    return s == nil or s.head or here.code == nil or host.Input.device() ~= "pad" or pad_of("extra") ~= pad_of("code")
end

-- Trading cards under their sets, or all in one list.
local function switch_sets(cat, s)
    local folds, on = host.folds, not host.folds.on(cat)
    host.by_set(on, cat)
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

-- Moving about: from the entries to the lists to the categories. Each page keeps its list and each list its entry.
local on_cats, on_search = false, false -- the keys are in the first column, and there on the search
local typed_on = false -- the letters were on the screen a tick ago
local last_line, last_spot = {}, {}
local function fresh(way) -- a press, not a held button: one column at a time
    return host.Input.pressed(way) and (host.Input.state.held[way] or 0) == 0
end
local function clear()
    settle, scroll, line_top, sure, place_of = 0, 0, 0, nil, nil
    armed = {}
    wide.loc.s, wide.loc.on, wide.ref.s, wide.ref.on, wide.ref.want = nil, false, nil, false, nil
    host.missions.forget()
    host.cars.shut()
end
local function turn(to)
    on_search = false
    host.search.leave()
    local page_i, line_i = host.state()
    local page = host.PAGES[page_i]
    last_line[page] = page.lines[line_i]
    wide.leave()
    host.go(host.PAGES[to], last_line[host.PAGES[to]])
    settle, moved = moved < 0.25 and 0.12 or 0, 0
end
-- The page beside this one, around the ends. A page of the settings counts as the settings.
local function beside(by)
    local page_i, n = host.state(), host.pages_n()
    if page_i > n then
        for i = 1, n do
            page_i = host.PAGES[i].binds and i or page_i
        end
    end
    return (page_i - 1 + by) % n + 1
end
-- Out of a page without lists: to the categories, or from a page of the settings back to these.
local function out_of(page)
    if page.sub then
        local to = beside(0)
        turn(to)
        for i, l in ipairs(host.PAGES[to].lines) do
            if l.page == page.name then
                host.line(i)
            end
        end
    else
        on_cats = true
    end
    return true
end
-- Into the entries, to the one the player was on last.
local function enter_list(cat, list)
    local s = last_spot[cat.id]
    local k = s ~= nil and (index(list, s) or index(list, host.folds.head(s))) or 1
    host.to("spot")
    host.pick(k)
end

local click, pick_next = nil, nil -- a key at the bottom that was clicked, and a match that was
local inside = false -- in the search field, not only passing by in the first column
local function type_on(letters, into) -- to the search. letters: a controller picks them right away. into: down leads to the matches
    host.shut()
    host.to("line")
    on_cats, on_search, scroll = true, true, 0
    host.search.enter(letters and host.Input.device() == "pad", letters and into)
    inside = letters or into or false
    if letters and into then -- back from the matches: what is typed goes on
        host.search.field().marked, host.search.field().max = false, 24
    end
end
-- While the keys are on the search: what is typed goes in, down and right go on to the matches. Left, Back and Escape always lead to the category
-- that was open, with one press. Up and down without anything typed: the search is the first row of its column, and they go on in it.
local hits, hits_rev = {}, nil
local function to_hits()
    if #string.gsub(host.search.query, "%s", "") >= 2 and not (host.search.done and #hits == 0) then
        host.search.letters, host.search.wanted = false, true -- the menu opens their list once all are in
    end
end
local function searching(dt)
    local I, S = host.Input, host.search
    if not S.here then
        S.enter()
    end
    if S.letters and (I.device() ~= "pad" or M ~= nil and M.live and M.shown) then
        S.letters = false -- keyboard or mouse: no letters on the screen
    end
    local was, clicked = S.letters, click
    click = nil
    local some = #hits > 0 and #string.gsub(S.query, "%s", "") >= 2
    if was and some and I.pressed("down") and S.field().row >= #S.field().rows then -- past the letters
        to_hits()
        return true
    end
    local function out() -- to the category that is open
        S.leave()
        on_search, inside = false, false
        return true
    end
    if was and fresh("left") and S.field().col <= 1 then
        return out()
    end
    local go = I.device() == "pad" and (I.pressed("tab_left") and -1 or I.pressed("tab_right") and 1) or nil -- the letters take all keys
    local say = S.type(dt)
    if hits_rev ~= S.rev then
        hits_rev = S.rev
        if S.done or S.some or #hits == 0 then -- those of the word before stay until the new ones are in
            S.rows(hits)
        end
    end
    local pad = I.device() == "pad"
    inside = inside or S.letters or S.query ~= "" and not S.field().marked
    if say == "go" then
        to_hits()
    elseif was and go ~= nil then -- LB and RB from anywhere
        S.leave()
        turn(beside(go))
    elseif say == "out" or clicked == "back" or pad and I.pressed("back") or not was and fresh("left") then
        return out()
    elseif was then
        return true
    elseif I.pressed("down") and inside and some then
        to_hits()
    elseif inside and (I.pressed("up") or I.pressed("down")) then
        return out()
    elseif I.pressed("up") or I.pressed("down") then
        local now, down = beside(0), I.pressed("down")
        S.leave()
        on_search = false
        local to = down and 1 or host.pages_n()
        if to ~= now then
            turn(to)
        end
    elseif clicked == "tab_right" or pad and (I.pressed("tab_left") or I.pressed("tab_right")) then
        S.leave()
        turn(beside(I.pressed("tab_left") and -1 or 1))
    elseif pad and (I.pressed("accept") or I.pressed("alt")) or pad and fresh("right") and #hits == 0 then
        S.letters = true
    elseif fresh("right") or clicked == "accept" then
        to_hits()
    end
    return true
end

-- The mouse, before the keys. What it can say with a key it only presses; true: the tick is done.
local STIR = 20 -- so far a mouse has to go to count as used, on a screen 1920 wide
local function mouse_turn()
    local I = host.Input
    for _ in pairs(I.state.pressed) do
        M.shown = false -- keys or a controller again
        break
    end
    -- A controller was used last and now the mouse is moved: the keys at the bottom become those of the keyboard. Only a
    -- real movement counts, not the tremble of a mouse beside somebody who plays with a controller.
    if not M.shown or I.device() ~= "pad" then
        wide.rested = nil
    else
        local x, y = M.place()
        wide.rested = wide.rested or { x, y }
        if math.abs(x - wide.rested[1]) + math.abs(y - wide.rested[2]) > STIR then
            I.set_device("keyboard")
        end
    end
    local l, r, notch = M.take()
    if not l and not r and notch == 0 then
        return false
    end
    I.set_device("keyboard")
    local press = I.state.pressed
    local seeking = on_cats and on_search and host.asking() == nil and not host.search.wanted
    if r then
        press.back, click = true, seeking and "back" or nil
        return false
    end
    local page_i, line_i, cat, list, i = host.state()
    local page = host.PAGES[page_i]
    if notch ~= 0 and not l then
        local way, x = notch > 0 and "up" or "down", M.place() - X
        if host.asking() ~= nil or host.search.wanted then
            return false
        elseif seeking then
            if x >= CATS then
                to_hits()
                return true
            end
        elseif host.cars.panel == nil then
            if x >= W - RIGHT and wide.slide(notch > 0 and -66 or 66) then
                return true
            elseif x < CATS then
                if host.at() == "line" and not (page.binds and OPTIONS.at() ~= "groups") then
                    on_cats = true
                end
            elseif page.binds then
                on_cats = false
                if cat == nil or x < CATS + LISTS then
                    OPTIONS.wheel(x < CATS + LISTS and "groups" or x < CATS + LISTS + W - CATS - LISTS - RIGHT and "rows" or "details")
                end
            else
                on_cats = false
                if not plain(page) then
                    if x < CATS + LISTS and host.at() == "spot" then
                        host.to("line")
                        return true
                    elseif x >= CATS + LISTS and host.at() == "line" and cat ~= nil and #list > 0 then
                        enter_list(cat, list)
                        return true
                    end
                end
            end
        end
        press[way] = true
        return false
    end
    local what, one, two = M.on()
    if seeking and (what == "key" or what == "entry" or what == "find") then
        if what == "key" then
            click = one
        else
            pick_next = what == "entry" and one or nil
            to_hits()
        end
        return false
    end
    host.search.leave()
    if what == "find" then
        type_on(false, true)
        return true
    elseif what == "key" then
        press[one] = true
    elseif what == "tab" and host.PAGES[one] ~= nil then
        if one ~= page_i then
            turn(one)
        end
        on_cats, on_search = true, false
        host.to("line")
        return true
    elseif what == "search" then
        type_on()
        return true
    elseif what == "row" then
        on_cats = false
        if one == host.row() then
            press.accept = true
            return false
        end
        host.row_to(one)
        return true
    elseif page.binds and OPTIONS.click(what, one, two) then
        on_cats = false
        return true
    elseif what == "line" and page.lines[one] ~= nil then
        local here = not on_cats and host.at() == "line"
        on_cats = false
        if one == line_i then
            if here then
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
        on_cats = false
        host.to("spot")
        host.pick(one)
        if again or list[one].fold then
            press.accept = true
            return false
        end
        sure = nil
        host.missions.forget()
        return true
    elseif what == "place" and wide.loc.list ~= nil and wide.loc.list[one] ~= nil then
        local again = wide.loc.on and wide.loc.at == one
        on_cats, wide.loc.on, wide.loc.at = false, true, one
        place = list[i] ~= nil and list[i].areas == nil and one or place
        sure = nil
        if again then
            press.accept = true
            return false
        end
        return true
    elseif what == "ref" and wide.ref.list ~= nil and wide.ref.list[one] then
        wide.ref.at, on_cats = one, false
        if host.at() == "spot" then
            wide.jump(wide.ref.list[one])
        end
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

function wide.to_entry(cards) -- straight to an entry: nothing of the first column is picked. cards: the timeline as picture cards
    on_cats, on_search, scroll = false, false, 0
    wide.cards = cards == true
    CLOSING.rest()
end
function wide.on_cards(cat)
    wide.cards = wide.cards == true and cat ~= nil and cat == host.missed.soon and host.at() == "spot" and not on_cats
    return wide.cards
end
function wide.leave() -- another page
    OPTIONS.rest()
    wide.forget()
    clear()
end
function wide.forget() -- the way back. What the lists show is again what it was, where an entry that is collected already needed them to show all
    local b = wide.back
    wide.back = nil
    if b ~= nil and b.was ~= b.shows and host.view() == b.shows then
        host.view(b.was)
    end
end
-- To the entry a row leads to, and from there back to where the player was.
function wide.jump(to)
    local page_i, line_i, cat, list, i, view = host.state()
    local page = host.PAGES[page_i]
    local back = { page = page, line = page.lines[line_i], cat = cat, view = view, s = list[i], at = wide.ref.at, entry = to }
    last_line[page], last_spot[cat.id], back.was = back.line, back.s, host.view()
    wide.leave()
    if host.show_entry(to) then
        page_i, line_i = host.state()
        back.shows = host.view()
        back.to, back.name = host.PAGES[page_i].lines[line_i], host.linked.title(back.s.name)
        wide.back = back
    end
end
function wide.go_back()
    local b = wide.back
    wide.leave() -- also what the lists show
    wide.ref.want = { s = b.s, at = b.at }
    if b.cat == host.search.cat then -- the matches: they are opened again, as from the field
        host.go(b.page, b.line)
        type_on(false, true)
        for n, o in ipairs(hits) do
            pick_next = o == b.s and n or pick_next
        end
        host.search.wanted = true
    elseif not host.show_in(b.page, b.line, b.cat, b.view, b.s) then
        host.show_entry(b.s)
    end
end
function wide.reset() -- the menu opened
    last_line, last_spot = {}, {}
    wide.leave()
    OPTIONS.reset()
    host.search.leave()
end

-- Are all lists of the page on the map? nil: none can be. Looked up twice a second.
local all_page, all_on, all_age = nil, nil, nil
local function all_mapped(page)
    local now = vise.perf.now_ms()
    if all_page ~= page or all_age == nil or now - all_age > 500 then
        all_page, all_age, all_on = page, now, host.all_mapped(page)
    end
    return all_on
end

-- How much of each category is on the map, for the icon next to it. One is looked up each time the menu is made, and the open one: all at once take too long.
wide.maps = { at = 0 }
function wide.maps.look(open)
    local maps = wide.maps
    local n = host.pages_n()
    maps.at = maps.at % n + 1
    for i = 1, n do
        local own = host.PAGES[i]
        if i == maps.at or i == open or maps[own] == nil then
            local how = not own.next and host.page_mapped(own)
            maps[own] = how == nil and "no" or own.next and "no" or how
        end
    end
end

function wide.update(dt)
    local I = host.Input
    local any = false
    for _ in pairs(I.state.pressed) do
        any = true
        break
    end
    if host.sorting(any) then
        toast_age = toast_age + dt
        return true
    end
    local L = host.binds.listen
    if L.on ~= nil then -- all that is pressed now is for that
        local _, away = nil, nil
        if M ~= nil and M.live then
            _, away = M.take()
        end
        if away then
            L.stop()
        else
            L.tick(dt)
        end
        toast_age = toast_age + dt
        return true
    end
    if host.setup() ~= nil then -- the setup lies over everything
        toast_age = toast_age + dt
        host.setup().update(M ~= nil and M.live and wide.on() and M or nil)
        return true
    end
    if OPTIONS.hex.on then -- a colour code is written
        toast_age = toast_age + dt
        OPTIONS.writing(M ~= nil and M.live and wide.on() and M or nil)
        return true
    end
    if M ~= nil and M.live and wide.on() and mouse_turn() then
        return true
    end
    local tried = host.tried ~= nil and host.tried() or nil
    for _, side in ipairs(tried ~= nil and wide.model ~= nil and { "left", "right" } or {}) do
        for _, h in ipairs(wide.model[side] or {}) do
            if h.dim and table.find(tried, h.act) ~= nil then -- its button is the brake or the accelerator now
                wide.say(host.L("Stop the vehicle first."))
            end
        end
    end
    for _, action in ipairs({ "sets", "reveal", "code", "copy", "extra", "sort" }) do
        taps[action] = tap(action)
    end
    I.state.pressed.extra, I.state.pressed.sort = taps.extra or nil, taps.sort or nil
    sure_age = sure_age + dt
    if sure_age > 4 then
        sure = nil
    end
    toast_age = toast_age + dt
    if I.state.pressed.unwarn then
        host.unwarn()
        return true
    end
    if wide.mid.all > wide.mid.room + 1 then -- the details: Page Up and Page Down, or the right stick
        local by = 0
        pcall(function()
            by = (vise.input.is_down("PAGEDOWN") and 1 or 0) - (vise.input.is_down("PAGEUP") and 1 or 0)
            local v = vise.input.pad_axis ~= nil and vise.input.pad_axis("RY") or 0
            by = by == 0 and type(v) == "number" and math.abs(v) > 0.3 and -v or by
        end)
        if by ~= 0 then
            wide.slide(by * 700 * math.min(dt, 0.1))
        end
    end
    local page_i, line_i, cat, list, i, filter = host.state()
    if host.asking() ~= nil or host.search.wanted then
        local wanted = host.search.wanted
        local keep = host.old(dt)
        if wanted and not host.search.wanted then
            on_cats, on_search, scroll = false, false, 0 -- the matches are there
            host.search.leave()
            if pick_next ~= nil and host.list()[pick_next] ~= nil then
                host.pick(pick_next)
            end
            pick_next = nil
        end
        return keep
    end
    if on_cats and on_search then
        return searching(dt)
    end
    local page = host.PAGES[page_i]
    if I.pressed("tab_left") or I.pressed("tab_right") then
        if host.at() == "spot" and cat ~= nil then
            last_spot[cat.id] = list[i]
        end
        turn(beside(I.pressed("tab_right") and 1 or -1))
        return true
    end
    local lines = page.lines
    if wide.back ~= nil and lines[line_i] ~= wide.back.to then -- another subcategory: the way back is forgotten
        wide.forget()
    end
    local open = host.open_line()
    if open ~= nil and cat ~= host.search.cat and index(lines, open) == nil then -- its line is hidden now
        host.shut()
        host.line(1)
        return true
    elseif line_i > #lines and #lines > 0 then
        line_i = #lines
        host.line(line_i)
    end
    local show = false
    if on_cats then
        if I.pressed("up") or I.pressed("down") then -- the search is the first row
            local down, now, n = I.pressed("down"), beside(0), host.pages_n()
            if now == (down and n or 1) then
                type_on()
            else
                turn(now + (down and 1 or -1))
            end
            return true
        elseif I.pressed("alt") then
            type_on(true)
            return true
        elseif I.pressed("back") then
            return false
        elseif (I.pressed("accept") or fresh("right")) and #lines > 0 then
            on_cats = false
            return true
        end
        if I.pressed("map") and page_i <= host.pages_n() and all_mapped(page) ~= nil then
            host.map_all(page)
            all_age = nil
            return true
        end
        show = I.pressed("show") -- which entries show can be changed from here as well
        table.clear(I.state.pressed)
    end
    if page.binds and (cat == nil or cat ~= host.search.cat) then
        if cat ~= nil and (on_cats or host.at() ~= "spot") then
            host.shut()
        elseif cat ~= nil then
            return OPTIONS.pages(dt, list, i)
        elseif not on_cats and not OPTIONS.update(fresh) then
            on_cats = true
        end
        return true
    end
    if plain(page) and (cat == nil or cat ~= host.search.cat) then
        if on_cats then
            return true
        elseif cat == nil and (I.pressed("back") or fresh("left")) then
            return out_of(page)
        elseif cat ~= nil and fresh("left") and not cat.bare then
            host.shut()
            return true
        end
        return host.old(dt)
    end
    local line = lines[line_i]
    local cars = host.cars
    if cars.panel ~= nil and cars.on(cat) then -- nothing else counts while it is open
        if taps.sets or taps.sort or I.pressed("back") then
            cars.shut()
        elseif I.pressed("accept") then
            local was = list[i]
            cars.choose()
            host.build()
            local head = was ~= nil and not was.fold and host.folds.head(was) or nil
            if head ~= nil then
                head.open, host.folds.last = true, was
            end
            host.build()
            scroll = 0
            host.pick(was ~= nil and (index(host.list(), was) or not was.fold and index(host.list(), host.folds.head(was))) or 1)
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
        local enter = I.pressed("accept") or fresh("right") and not line.set
        if own ~= nil and (cat ~= own or host.open_line() ~= line) and (settle <= 0 or enter or show) then
            host.open(own, line)
            host.to("line")
            local _, _, c, l, n, f = host.state()
            cat, list, i, filter = c, l, n, f
        end
        if show and own ~= nil and cat == own and not own.bare and not own.steps then
            host.filter(filter % 3 + 1)
            scroll = 0
        end
        if on_cats then
            return true
        elseif enter and line.action == "search" then
            type_on(true)
        elseif enter and own ~= nil then
            if #list > 0 then
                enter_list(own, list)
            end
        elseif I.pressed("back") or fresh("left") and not line.set then
            on_cats = true
        elseif (taps.sets or taps.sort) and cars.on(own) then
            if cat ~= own then
                host.open(own, line)
            end
            host.to("spot")
            cars.open(own)
        elseif cars.on(own) and (I.pressed("extra") or I.pressed("map")) or own ~= nil and (cars.on(own) or own.mixed) and I.pressed("alt") and not host.touring() then
            return true -- no place, or a list of lists
        elseif taps.sort then
            if own ~= nil and cat ~= own then
                host.open(own, line)
                host.to("line")
            end
            sort_on(own)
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
        elseif enter or I.pressed("extra") or I.pressed("alt") then -- left and right only move here
            return hand_over(enter and "accept" or I.pressed("extra") and "extra" or "alt", dt)
        end
        return true
    end
    -- the entries
    local s = list[i]
    host.folds.keep(list, i)
    if cat ~= nil then
        last_spot[cat.id] = s
    end
    if wide.on_cards(cat) then
        for _, way in ipairs({ "up", "down", "left", "right" }) do
            if I.pressed(way) then
                local to = CLOSING.step(list, i, way)
                if to ~= nil then
                    host.pick(to)
                elseif way == "left" and fresh("left") then
                    wide.cards = false -- the same list as rows
                end
                return true
            end
        end
    end
    if cat ~= nil and cat == host.search.cat and (I.pressed("back") or s == nil or fresh("left")) then
        clear()
        type_on(false, true) -- what was typed is still there
        return true
    end
    local spots = s ~= nil and wide.locations(s) or nil
    local loc = wide.loc
    if loc.on and spots ~= nil then -- in the list of its locations
        if I.pressed("back") or fresh("left") then
            loc.on = false
            return true
        elseif I.pressed("up") or I.pressed("down") then
            loc.at = (loc.at - 1 + (I.pressed("down") and 1 or -1)) % #spots + 1
            if s.areas == nil then
                place = loc.at
            end
            sure = nil
            return true
        elseif I.pressed("accept") then
            local to = spots[loc.at]
            local off = wide.routed(s, to)
            if s.areas ~= nil then
                host.area(s, to)
            elseif off then
                host.drop_target()
            else
                host.set_target(to)
            end
            wide.say(off and host.L("Route removed") or host.F("Route set to %s", host.linked.title(s.name) .. ", " .. host.F("Location %d", loc.at)))
            return true
        elseif s.areas ~= nil and I.pressed("teleport") then
            return true -- it would lead to the closest one
        end
    end
    local refs, ref = wide.refs(s), wide.ref
    if ref.on and refs ~= nil then -- in what it needs, or the animals that live there
        if I.pressed("back") or fresh("left") then
            ref.on = false
            return true
        elseif I.pressed("up") or I.pressed("down") then
            ref.at = (ref.at - 1 + (I.pressed("down") and 1 or -1)) % #refs + 1
            return true
        elseif I.pressed("accept") or fresh("right") then -- as its arrow says
            if refs[ref.at] then
                wide.jump(refs[ref.at])
            end
            return true
        end
    end
    if wide.back ~= nil and (I.pressed("back") or s ~= nil and s == wide.back.entry and fresh("left")) then -- right led here, so left leads back
        wide.go_back()
        return true
    end
    if cat == nil or I.pressed("back") or s == nil or fresh("left") then
        host.to("line")
        clear()
        return true
    end
    if s.fold and not s.open and I.pressed("right") then
        s.open = true
        host.build()
        return true
    end
    if spots ~= nil and not loc.on and fresh("right") then
        loc.on = true
        return true
    elseif refs ~= nil and not ref.on and fresh("right") then
        ref.on = true
        return true
    end
    if I.pressed("up") or I.pressed("down") then
        local k = step(list, i, I.pressed("down") and 1 or -1)
        sure = nil
        if k ~= nil then
            host.pick(k)
            host.missions.forget()
        elseif cat == host.search.cat and I.pressed("up") and fresh("up") then -- the field is above the first one
            clear()
            type_on(true, true)
        end
        return true
    end
    if cars.on(cat) and not s.fold or cars.on(cat) and (taps.sets or taps.sort or I.pressed("extra") or I.pressed("map")) then
        if taps.sets or taps.sort then
            cars.open(cat)
            return true
        elseif I.pressed("extra") or I.pressed("map") or I.pressed("accept") then
            return true -- they have no place
        end
    end
    if taps.sort then
        sort_on(cat)
        return true
    elseif I.pressed("extra") and near_here(s) then
        if not cat.fixed and not cat.areas then -- as the keys at the bottom say
            go_near(cat)
        end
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
        elseif I.pressed("map") and host.can_map(s.kind or cat) then
            host.map(s.kind or cat, filter)
        elseif I.pressed("accept") and s.fold then
            s.open = not s.open
            host.build()
        end
        return true
    end
    local all, here = places(s)
    if I.pressed("show") then
        if not cat.steps and cat ~= host.search.cat then
            host.filter(filter % 3 + 1)
            scroll = 0
        end
    elseif I.pressed("map") and host.can_map(cat.kinds and s.cat or cat) then
        host.map(cat.kinds and s.cat or cat, filter)
    elseif s.mission and not host.linked.got(s.id, host.found) and host.set.titles ~= true and taps.reveal then
        host.missions.reveal(s)
        host.build()
    elseif here.code ~= nil and taps.code then
        host.show_code(here)
    elseif wide.link_of(s) ~= nil and M ~= nil and M.can_copy and taps.copy then
        local link, to = wide.link_of(s, true)
        M.copy(link, function(ok)
            wide.say(host.L(ok and "Link copied" or "The link could not be copied") .. (to ~= nil and ": " .. to or ""))
        end)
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
        if host.missions.way(s) then
            if host.going(s) then
                host.drop_target()
                wide.say(host.L("Route removed"))
            else
                host.set_target(s)
                wide.say(host.F("Route set to %s", s.name))
            end
        end
    elseif I.pressed("accept") and s.what ~= nil and host.missed.way(s) ~= nil then
        local to = host.missed.way(s)
        if host.going(to) then
            host.drop_target()
            wide.say(host.L("Route removed"))
        else
            host.set_target(to)
            wide.say(host.F("Route set to %s", host.linked.title(to.name)))
        end
    elseif I.pressed("accept") and s.areas ~= nil then
        wide.say(host.L(host.area(s) and "Locations shown on the map, route to the closest one" or "Route removed"))
    elseif I.pressed("accept") and not s.nowhere then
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

local function hint(to, action, text, dim)
    table.insert(to, { key = host.Input.name(action), text = host.L(text), dim = dim, act = action })
end

local facts_of
local function value_of(s, cat)
    if s.head then
        return s.value or ""
    elseif cat ~= nil and cat.steps then
        return (host.missed.now(s))
    elseif s.mission then
        local chapter = s.chapter <= 5 and host.F("Chapter %d", s.chapter) or host.L("Any Chapter")
        return host.missions.open(s) and chapter or chapter .. ", " .. host.L("hidden")
    elseif host.cars.on(s.cat) and not (cat ~= nil and cat.mixed) then
        return host.cars.value(s)
    end
    return s.nowhere and host.L(s.tag or "") or host.where(s)
end
-- The facts in its clue. Finding them is work, so only a few new ones in a tick: the others follow in the next ones.
local facts = { n = 0, new = 0, of = {} }
local function fact_of(id)
    local v = host.version() .. tostring(host.set.lang) .. tostring(host.set.titles)
    if facts.version ~= v or facts.n > 300 then
        facts.version, facts.n, facts.of = v, 0, {}
    end
    local f = facts.of[id]
    if f == nil and facts.new < 4 then
        facts.new = facts.new + 1
        f = facts_of(host.clue(id)) or false
        facts.of[id], facts.n = f, facts.n + 1
    end
    return f or nil
end
-- An entry in its list: what stands below its name, and how far away it is.
local function sides_of(s, cat)
    if cat.steps or s.mission or host.cars.on(s.cat) and not cat.mixed then
        return value_of(s, cat), ""
    end
    local far = s.nowhere and "" or host.where(s)
    local sub = s.nowhere and host.L(s.tag or "") or ""
    if cat.mixed and not cat.kinds then
        sub = host.L(s.cat.name) .. (s.garment and sub ~= "" and ", " .. sub or "")
    end
    local more = s.shop and s.count ~= "" and s.count or s.cat.needs and host.needs.short(s) or nil
    if more == nil and not s.mission and not host.cars.on(s.cat) then
        local ids = host.linked.places(s.id)
        local first = fact_of(s.id)
        if ids == nil and first == nil and not cat.mixed and host.folds.can(cat) and not host.folds.on(cat) then
            more = host.L(host.folds.set(s) or "") -- its set, when there are no headings that say it
        end
        more = ids ~= nil and host.F("%d locations", #ids) or first ~= nil and (cat.mixed and first[1][2] or host.L(first[1][1]) .. ": " .. first[1][2]) or more
    end
    return more ~= nil and sub .. (sub ~= "" and ", " or "") .. more or sub, far
end

local function icon_of(s)
    return s.icon or s.mission and "story" or wide.group_icon(s) or s.cat.id
end

-- The right side for a line of the page.
local close_of, looking = {}, nil
local MOVED = 50 -- metres: then what is close by is looked up again
-- What is close by in a list that is open: the closest entry and the next ones, or how many of each list are within 500 m.
local function close_by(cat)
    if wide.opening then
        return nil -- in the next tick
    end
    if host.close == nil or cat.missions or cat.shop or cat.wear or cat.steps or cat.fixed or cat.bare or cat.mixed and cat.id ~= "near" or host.cars.on(cat) then
        return nil
    end
    local v, x, y = host.version(), host.here()
    if x == nil then
        return nil
    end
    local c = close_of
    local old = c.cat == cat and c.version == v and c.all == host.all() and math.abs(x - c.x) < MOVED and math.abs(y - c.y) < MOVED
    for _, o in ipairs(old and c.list or {}) do
        old = old and not host.found[o.spot[1] or o.spot.id]
    end
    if not old then
        local going = looking ~= nil and looking.cat == cat and looking.version == v and looking.all == host.all()
        local new = going and looking or { cat = cat, version = v, all = host.all(), x = x, y = y }
        local list, around, done = host.close(cat, going)
        looking = new
        if done == false then -- it takes some ticks: what was there stays until then
            return c.cat == cat and c or nil
        end
        new.list, new.around, looking = list, around, nil
        c, close_of = new, new
    end
    return c
end
local function far_of(d)
    return wide.units.far(d, true)
end
local amount
local function join(a, b)
    return a .. (a ~= "" and b ~= "" and " " or "") .. b
end
local function about_line(l, cat, open)
    local d = { list = true, name = host.L(l.name), check = host.counts.of(l), icon = host.icon(l), text = host.mask(l.hint or "") }
    local row = host.line_row(l, false)
    d.tint, d.own = row.own and row.tint or nil, row.own and row.tint ~= nil
    if l.value ~= nil and l.part == nil and l.gold == nil and l.bar == nil and not l.set then
        d.count = host.L(l.value) -- nothing else says it
    end
    d.legend = l.legend and l or nil
    if l.notes ~= nil then
        d.notes = l.notes
    elseif l.info ~= nil or l.about ~= nil then
        d.info = host.L(l.info or l.about)
    end
    if l.cat ~= nil and not l.set then
        d.track = host.tracking(l.cat) -- how its entries get their ticks: said here, once for all of them
    end
    -- What it counts for, below its name.
    if l.bar ~= nil and l.kind then
        d.words = { host.L("Part of the 300 stunts for 100%"), "soft" }
    elseif l.green ~= nil then
        d.words = { host.F("For 100%%: %s", amount(l, l.green, l.units and l.units[1])), "green" }
        if l.gold ~= nil and (l.units ~= nil or l.gold.of ~= l.green.of) then
            d.more = host.F("Completionist: %s", amount(l, l.gold, l.units and l.units[2]))
        end
    elseif l.gold ~= nil and not l.misc then
        d.words = { host.F("Completionist: %s", amount(l, l.gold, l.units and l.units[2])), "gold" }
    elseif (l.bar ~= nil or l.gold ~= nil or l.misc) and not l.set then
        d.words = { host.L("Not needed for 100%"), "soft" }
    end
    if l.cat ~= nil and not l.set then
        local info = nil
        d.text, info = wide.infos(d.text, l.hint)
        info = join(info, l.off and host.L("Off at first. Turn the subcategory on here, or all of them with \"Show all on map\".") or "")
        info = join(info, host.warn(l.cat) or "")
        if info ~= "" then
            d.info = info
        end
    end
    local c = open and d.check == nil and cat ~= nil and close_by(cat) or nil
    if c ~= nil and c.list[1] ~= nil then
        local s = c.list[1].spot
        local chips = { { host.where(s), "accent" } }
        if cat.mixed then
            table.insert(chips, 1, { host.L(s.cat.name), host.colour(s.cat.id) })
        end
        local facts, clue = facts_of(host.clue(s.id))
        d.closest = { name = host.linked.title(s.name), icon = icon_of(s), tint = host.colour(s.cat.id), chips = chips, text = clue ~= "" and clue or host.mask(s.note or "") }
        d.closest.picture, d.closest.pw, d.closest.ph = host.picture(s.item or s.id)
        if c.around ~= nil then
            d.around = c.around
        else
            d.near = { title = "Also close" }
            for n = 2, #c.list do
                local o = c.list[n].spot
                d.near[n - 1] = { name = host.linked.title(o.name), icon = icon_of(o), tint = host.colour(o.cat.id), far = far_of(host.distance(o)) }
            end
        end
    end
    return d
end

-- "Security: Low; Take value: $100" in the texts: each of them gets a box of its own. Returns them and what is left.
local FACTS = { Gang = true, Security = true, ["Take value"] = true, ["Key valuables"] = true }
function facts_of(text, apart) -- apart: a hint behind a description stays behind "; ", for host.split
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
    text = out ~= nil and table.concat(rest, "; ") or text
    return out, text ~= nil and not apart and (string.gsub(text, "%.; ", ". ")) or text
end

-- Sentences about when something is there, out of a hint: they get a box of their own. english: the same text in English, whose words are known here.
do
    local TELLS = { "^Opens ", "^It opens ", "^Only available ", "^Available until " }
    local function sentences(text)
        local out, from = {}, 1
        while true do
            local a, b = string.find(text, "[%.!]%s+", from)
            if a == nil then
                break
            end
            table.insert(out, string.sub(text, from, a))
            from = b + 1
        end
        table.insert(out, string.sub(text, from))
        return out
    end
    function wide.infos(text, english) -- returns the rest and what it took
        local all, words, rest, info = sentences(text), sentences(english or text), {}, {}
        for i, one in ipairs(all) do
            local tells = false
            for _, way in ipairs(TELLS) do
                tells = tells or string.find((#words == #all and words or all)[i], way) ~= nil
            end
            table.insert(tells and info or rest, one)
        end
        return table.concat(rest, " "), table.concat(info, " ")
    end
end
-- The facts an entry of these always shows, "-" where it has none.
wide.PICTURES = { card = "tall", vehicle = "wide", standout = "wide", weapon = "wide", variant = "wide", animal = "wide", fish = "wide", deck = "wide", waink = "wide", billboard = "wide", tag = "wide", dive = "wide" } -- all their entries have room for one, at the top
wide.PLACES = { animal = true, fish = true, deck = true, event = true, watch = true, book = true, playlist = true } -- their entries say how many locations they have
wide.SETS = { safe = { "Code" }, gang = { "Gang", "Security", "Take value" }, bank = { "Security", "Take value" }, payday = { "Security", "Take value" }, smash = { "Security", "Take value" }, stickup = { "Security", "Take value" } }
function wide.tiles(cat, facts)
    local out, has = {}, {}
    for _, f in ipairs(facts) do
        has[f[1]] = f[2]
    end
    for _, name in ipairs(wide.SETS[cat] or {}) do
        table.insert(out, { name, has[name] or "-" })
        has[name] = nil
    end
    local rest = {} -- only a few entries have these: a line of text, or the page would look different for them
    for _, f in ipairs(facts) do
        if has[f[1]] ~= nil then
            table.insert(rest, host.L(f[1]) .. ": " .. host.L(f[2]) .. ".")
        end
    end
    return #out > 0 and out or nil, table.concat(rest, " ")
end
local near_of = {}
-- The right side for an entry.
-- What one of the two owns of a store, and what is missing there, for P.wears_draw. info: from leonidacollectibles_clothes.
wide.KINDS = { { "Tops", "clothes" }, { "Jackets", "jacket" }, { "Pants", "pants" }, { "Dresses", "dress" }, { "Swimwear", "swim" }, { "Shoes", "shoes" }, { "Hats", "hat" }, { "Masks", "mask" }, { "Glasses", "stalls" }, { "Jewelry", "watch" }, { "Other", "hanger" } }
function wide.wears(info, L, F)
    local one = { name = info.name, part = 0, rows = {} }
    if info.gap then
        one.count, one.state = "?", L("Could not be read")
    elseif info.all == 0 then
        one.count, one.state = "0/0", L("Nothing here")
    elseif not info.known then
        one.count = "?/" .. info.all
        one.early = info.early
        one.state = not info.early and F("Play as %s once", info.name) or nil -- else a note says it for both
    else
        one.count, one.part, one.known = info.have .. "/" .. info.all, info.have / info.all, true
        one.full = info.have >= info.all
        local n = {}
        for _, kind in ipairs(info.kinds) do
            n[kind.name] = (n[kind.name] or 0) + kind.n
        end
        for i, kind in ipairs(wide.KINDS) do
            one.rows[i] = { name = L(kind[1]), icon = kind[2], n = one.full and 0 or n[kind[1]] or 0 }
        end
    end
    return one
end
local function about(s, cat)
    if s.fold then
        local d = { name = host.L(s.name), icon = s.cat.id, tint = host.colour(s.cat.id), words = { host.F(host.folds.say(s.cat, "Card set, %d of %d collected"), s.n, s.all), s.n >= s.all and "good" or "gold" } }
        if s.n < s.all then
            local near = nil
            for _, o in ipairs(s.spots) do
                if not host.found[o[1] or o.id] then
                    o.far_now = host.distance(o)
                    near = (near == nil or near.nowhere and not o.nowhere or o.far_now < near.far_now and near.nowhere == o.nowhere) and o or near
                end
            end
            d.text = host.F("%d missing", s.all - s.n) .. (near.nowhere and "" or ". " .. host.F("The closest: %s, %s", near.name, host.where(near)))
        end
        d.text = join(d.text or "", host.L(host.folds.about(s) or ""))
        return d
    end
    local _, here = places(s)
    local found, info = host.linked.got(s.id, host.found), ""
    local d = { name = host.linked.title(s.name), icon = icon_of(s), tint = host.colour(s.cat.id) }
    local spots = wide.locations(s) -- its subcategory, how far away it is and whether it is collected are in the other columns
    if spots ~= nil or wide.PLACES[s.cat.id] then
        local n = spots ~= nil and #spots or s.nowhere and 0 or 1
        d.words = { n == 0 and "-" or n == 1 and host.L("1 location") or host.F("%d locations", n), "soft" }
    elseif s.cat.id == "card" then
        local set = host.folds.set(s)
        d.words = { set ~= nil and host.F("Set: %s", host.L(set)) or "-", "soft" }
    end
    if spots ~= nil then
        d.places = { on = wide.loc.on, at = wide.loc.at, now = s.areas == nil and place or 1 }
        for i, o in ipairs(spots) do
            d.places[i] = { host.F("Location %d", i), wide.loc[i] }
            if wide.routed(s, o) then
                d.places.now = i
            end
        end
    end
    d.shape = wide.PICTURES[s.cat.id]
    local hidden, english = s.mission and not host.missions.open(s), nil
    if not hidden and not s.mission then
        d.picture, d.pw, d.ph = host.picture(s.item or here.id)
        if host.cars.on(s.cat) then
            d.text = host.cars.about(s.id) or ""
        else
            d.text, english = host.clue(here.id)
        end
    end
    local note = s.what ~= nil and host.L(host.missed.text(s)) or host.mask(here.note or "")
    local english_note = here.note or ""
    if string.sub(english_note, 1, 5) == "Set: " then -- a trading card: only what else its note says
        note, english_note = host.no_set(note), host.no_set(english_note)
    end
    local is_note = english == "\2"
    if d.text == nil or d.text == "" then
        d.text, note, is_note = note, "", true
    elseif note ~= "" and (english == "\2" or string.find(d.text, note, 1, true) ~= nil or english ~= nil and string.find(english, english_note, 1, true) ~= nil) then
        note = ""
    end
    if s.shop and s.card ~= nil then
        d.text, note = "", ""
        if #s.card > 0 then -- counted by now
            d.wears = { wide.wears(host.clothes.info(s, "L"), host.L, host.F), wide.wears(host.clothes.info(s, "J"), host.L, host.F) }
            d.early = d.wears[1].early or d.wears[2].early
        end
    end
    info = join(host.need(s) or "", here.left ~= nil and not found and host.L(here.left) or "")
    d.needs = host.needs.of(here)
    local refs = wide.refs(s)
    if refs ~= nil then
        d.refs = { on = wide.ref.on, at = wide.ref.at, list = refs }
        if d.needs ~= nil then
            d.needs.refs = d.refs
        else
            d.lives = d.refs
            local n = 0
            for i, o in ipairs(refs) do
                local got = host.linked.got(o.id, host.found)
                n = n + (got and 1 or 0)
                d.lives[i] = { name = host.linked.title(o.name), icon = icon_of(o), tint = host.colour(o.cat.id), got = got }
            end
            d.lives.head = n .. "/" .. #refs
        end
    end
    if d.needs ~= nil then
        d.text = string.gsub(d.text, "%s*Robbery: [^;]*;?", "")
    end
    d.facts, d.text = facts_of(d.text, true)
    for n = #(d.needs ~= nil and d.facts or {}), 1, -1 do
        if d.facts[n][1] == "Key valuables" then
            table.remove(d.facts, n) -- the list has them
        end
    end
    d.text = string.gsub(d.text or "", "Robbery: ", host.L("Robbery") .. ": ")
    local code = here.code ~= nil and (host.revealed[here.id] and here.code or host.L("Hidden")) or nil
    if s.cat.id == "safe" then
        d.facts = { { "Code", code or "-", lines = 2 } } -- with room for all the codes the game picks from
    else
        local more = nil
        d.facts, more = wide.tiles(s.cat.id, d.facts or {})
        info = join(info, more)
        if code ~= nil and host.revealed[here.id] then
            info = join(info, host.L(string.find(code, ",") and "Codes: " or "Code: ") .. code)
        end
    end
    if s.mission or s.what ~= nil or s.shop or host.cars.on(s.cat) then
        d.hint = note
    else
        local own = english_note
        local _, words = facts_of(is_note and own or english, true)
        local _, hint = host.split(here.id, words or "", note ~= "" and own or "", is_note)
        d.text, d.hint = host.split(here.id, d.text, note, is_note) -- the game's own description, and what we say
        local when = nil
        d.hint, when = wide.infos(d.hint, hint)
        info = join(info, when)
    end
    d.text, d.hint = string.gsub(d.text, "%.; ", ". "), string.gsub(d.hint, "%.; ", ". ")
    if s.cat.id == "standout" or s.cat.id == "variant" then
        local only, names, gun = host.unique(s.id, host.L, "looks")
        d.gain, d.keep = host.unique(s.id, host.L, "gain"), host.unique(s.id, host.L, "keep")
        if s.cat.id == "variant" then -- none of them can be changed
            d.keep = { { "i", "Can't be modified", d.gain ~= nil and d.gain.said ~= "" and d.gain.said or nil } }
        elseif d.gain ~= nil and d.gain.said ~= "" then
            d.best = d.gain.said
        end
        d.looks = only ~= nil and { names, gun } or nil
    elseif s.cat.id == "fishing" then
        local also = host.also(s.id, host.L)
        if also ~= nil then
            d.hint, info = "", join(also, info)
        end
    end
    d.info = d.early and host.L("Clothes are tracked from chapter 2 on.") or info
    d.steps = s.mission and host.missions.about(s) or s.what ~= nil and host.missed.about(s) or nil
    if s.what ~= nil and not s.mission then
        d.notes, d.todo = host.missed.notes(s), host.missed.steps(s)
    elseif host.doubt ~= nil then
        d.notes = host.doubt(s)
    end
    d.stats = wide.stats_of(s)
    if host.set.also == true and not s.mission and not here.nowhere and here.areas == nil then
        local v = host.version()
        local old = near_of.spot == here and near_of.version == v
        for _, o in ipairs(old and near_of.list or {}) do
            old = old and not host.found[o.spot[1] or o.spot.id]
        end
        if not old then
            near_of = { spot = here, version = v, done = near_of.spot == here and near_of.done or nil }
        end
        if not old or near_of.go ~= nil then -- a part of it in a tick
            near_of.list, near_of.go = host.others(here, near_of.go)
        end
        if near_of.go == nil then
            near_of.done = near_of.list
        end
        d.near = { wait = near_of.done == nil } -- nothing before all of it is sorted: else the lines change places
        for n, o in ipairs(near_of.done or {}) do
            d.near[n] = { name = host.linked.title(o.spot.name), icon = icon_of(o.spot), tint = host.colour(o.spot.cat.id),
                far = far_of(o.far) }
        end
    end
    return d
end

local function both_tabs()
    return { key = host.Input.name("tab_left") .. " " .. host.Input.name("tab_right"), text = host.L("Category"), act = "tab_right" }
end
-- The keys at the bottom: moving about on the left, what can be done with the entry on the right.
local function keys(m, cat, s, line)
    local left, right = {}, {}
    local entries = m.focus == "entries"
    table.insert(left, both_tabs())
    hint(left, "up", "Navigate")
    if m.focus == "cats" then
        hint(left, "accept", "Open")
        hint(left, "alt", "Search")
        local all = all_mapped(host.PAGES[(host.state())])
        if all ~= nil then
            hint(left, "map", all and "All off the map" or "Show all on map", host.rolling())
        end
        hint(left, "back", "Close")
        m.left, m.right = left, right
        return
    end
    local cars = host.cars.on(cat)
    if cars and host.cars.panel ~= nil then
        hint(left, "accept", "Choose")
        hint(left, "back", "Close without a change")
        m.left, m.right = left, right
        return
    end
    if cat ~= nil and not cat.fixed and not cat.areas and not cars and not (entries and not near_here(s)) then
        hint(left, "extra", "Nearest")
    end
    if cat ~= nil and host.order(cat) ~= nil then
        table.insert(left, { key = host.Input.name("sort"), text = host.F("Sort: %s", host.order(cat)), act = "sort" })
    end
    local to = cat ~= nil and cat.kinds and entries and s ~= nil and (s.kind or s.cat) or cat -- a kind of stunt, or all of them
    if to ~= nil and host.can_map(to) and not cars then
        hint(left, "map", host.on_map(to) and "Off the map" or "Show on map", host.rolling()) -- the brake
    end
    if cars then
        hint(left, "sort", "Sort")
    elseif host.folds.can(cat) then
        hint(left, "sets", host.folds.say(cat, host.folds.on(cat) and "All cards" or "By set"))
    end
    if not entries then
        if line.cat ~= nil or line.page ~= nil then
            hint(left, "accept", "Open")
        end
        if host.touring() then
            hint(left, "alt", "Clear")
        elseif cat ~= nil and not cat.areas and not cat.missions and not cat.fixed and not cat.mixed and not cars then
            hint(left, "alt", "Tour")
        end
    end
    if entries and wide.ref.on then
        hint(left, "left", "Back to entries")
    elseif entries and wide.back ~= nil then
        table.insert(left, { key = host.Input.name("back"), text = host.F("Back to %s", wide.back.name), act = "back", strong = true })
    else
        hint(left, "back", "Back")
    end
    if host.missed.alert ~= nil and cat ~= nil and cat == host.missed.soon then
        table.insert(left, { key = host.menu_key(), text = host.L("Hold: close the warning"), act = "unwarn" })
    end
    if entries and s ~= nil and s.fold then
        hint(right, "accept", host.folds.say(cat, s.open and "Close set" or "Open set"))
    elseif entries and s ~= nil and not s.head then
        local _, here = places(s)
        local found = host.linked.got(s.id, host.found)
        local spots, refs = wide.locations(s), wide.refs(s)
        if wide.ref.on and refs ~= nil then
            hint(right, "accept", "Go to entry", not refs[wide.ref.at])
        elseif wide.loc.on and spots ~= nil then
            hint(right, "accept", wide.routed(s, spots[wide.loc.at]) and "Remove route" or "Set route")
        elseif s.areas ~= nil then
            hint(right, "accept", host.going(s) and "Remove route" or "Set route")
        elseif s.mission and host.missions.way(s) then
            hint(right, "accept", host.going(s) and "Remove route" or "Set route")
        elseif s.what ~= nil and host.missed.way(s) ~= nil then
            hint(right, "accept", host.going(host.missed.way(s)) and "Remove route" or "Set route")
        elseif not s.mission and not s.garment and not cars then
            hint(right, "accept", host.going(here) and "Remove route" or "Set route", s.nowhere)
        end
        if s.mission and not found and host.set.titles ~= true then
            hint(right, "reveal", host.missions.open(s) and "Hide" or host.missions.asked(s) and "Press again to reveal" or "Reveal this one")
        end
        if not s.shop and not s.garment then
            hint(right, "alt", s.mission and (found and "Mark as not done" or "Mark as done") or host.words(s.cat ~= nil and s.cat.id or nil, found and "Remove from Collected" or "Mark as collected"), not s.mission and host.locked ~= nil and host.locked(s))
        end
        if wide.locations(s) ~= nil and not wide.loc.on then
            hint(right, "right", "Locations")
        elseif refs ~= nil and not wide.ref.on then
            hint(right, "right", s.cat.id == "hunting" and "Animals" or "Needed to complete")
        end
        if here.code ~= nil then
            hint(right, "code", host.revealed[here.id] and "Hide the code" or "Show the code")
        end
        if wide.link_of(s) ~= nil and M ~= nil and M.can_copy then
            hint(right, "copy", "Copy link")
        end
        if host.set.teleport == true and not here.nowhere and not cars and not (s.areas ~= nil and wide.loc.on) then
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
function amount(line, c, unit)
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
-- The right side for a category.
local function share(text, part)
    return { text = host.F(text, string.format(part ~= nil and "%.1f%%" or "-", (part or 0) * 100)), part = part or 0 }
end
local function about_page(page)
    local d = { list = true, name = host.title(page), icon = host.page_icon(page) }
    local a, b
    if page.next then
        a, b = host.overall()
        d.text = host.L(host.set.story ~= true and "Without missions while they are hidden." or "Everything this mod can track.")
    else
        a, b = host.parts(page)
        d.text = page.about_it ~= nil and host.L(page.about_it) or nil
    end
    if b ~= nil then
        d.counts = { gold = share("Completionist: %s", b) }
        if a ~= nil or page.next then
            d.counts.green = share("For 100%%: %s", a)
        else
            d.counts.none = host.L("Not needed for 100%")
        end
    end
    if page.about ~= nil then
        d.info = host.L(page.about)
    end
    return d
end
-- The names of all lists and how much room their counts take: the columns are as wide for one page as for the next.
local names, names_lang = nil, nil
local function all_names()
    local lang = host.L("Everything")
    if names == nil or names_lang ~= lang then
        names, names_lang = { id = lang .. #host.PAGES }, lang
        for _, page in ipairs(host.PAGES) do
            for _, l in ipairs(page.tab and page.lines or {}) do
                if l.gold ~= nil then
                    table.insert(names, { host.L(l.short or l.name), short(l, l.gold), l.cat ~= nil and host.mapped(l.cat) ~= nil })
                end
            end
        end
    end
    return names
end

-- The rows of the entries that can be seen.
local function fill(m, cat, list, i, how, tall, all)
    local cars = host.cars.on(cat)
    m.entries, m.scroll = {}, { scroll, tall, all }
    facts.new = 0
    for k, o in ipairs(list) do
        local a = at[k]
        if a.y + a.h > scroll - 200 and a.y < scroll + HIGH - FROM_Y + 200 then -- a row more on both sides, so its pictures are there in time
            local e = { nth = k, x = a.x, y = a.y - scroll, w = a.w, h = a.h, head = o.head, fold = o.fold, open = o.open, part = o.part, name = o.fold and host.L(o.name) or host.linked.title(o.name), value = o.fold and o.value or o.head and value_of(o, cat) or nil, step = o.head and o.step, near = o.near, late = cat.steps and not o.head and host.missed.late(o), icon = not o.fold and icon_of(o) or nil, on = k == i, found = host.linked.got(o.id, host.found), bright = cars }
            if how ~= "rows" and not o.head then
                e.picture, e.pw, e.ph = host.picture(o.item or o.id)
            end
            if not o.head then
                e.tint = host.colour(o.cat.id)
            end
            if not o.head then
                e.sub, e.far = sides_of(o, cat)
            end
            e.map = if type(o.kind) == "table" then host.mapped(o.kind.id) else "no" -- a mission's step has a word there
            table.insert(m.entries, e)
        end
    end
end

-- The search: what is typed on top, a controller's letters under it, then the matches. It takes the room of the lists and the entries.
local SEEK, SEEK_ROWS = 94, 262 -- where the matches begin, and how much the letters take
local TYPING = { "!", "Typing is experimental", "Other mods also react to the keys you press here. To avoid that, give their shortcuts keys that aren't letters, or search with a controller." }
local function seek_page(m, cat, list, i)
    local S, live = host.search, m.focus == "cats"
    local field = live and S.here and S.field() or nil
    m.seek = { text = field ~= nil and field.value or S.query, marked = field ~= nil and field.marked, typing = field ~= nil, top = SEEK, room = ROOM + LISTS }
    if field ~= nil and S.letters then
        m.focus = "typing"
        m.seek.rows, m.seek.at, m.seek.col, m.seek.top = field.rows, field.row, field.col, SEEK + SEEK_ROWS
    end
    if live then
        cat, list, i, scroll = S.cat, hits, 0, 0 -- the keys are on the field: no entry is picked
    end
    m.name, m.lines, m.bar, m.kind = host.L("Search"), {}, { 0, 1, 1 }, "cards"
    local s, letters = list[i], #string.gsub(m.seek.text, "%s", "")
    if letters < 2 then
        s = nil
        m.seek.note = host.L("Type at least two letters.")
    elseif #list > 0 then
        m.seek.note = host.F("%d matches", S.matches)
        local all = lay(list, "cards", 0, m.seek.room)
        local tall = HIGH - Y - m.seek.top - 6
        scroll = s ~= nil and follow(at[i].y, at[i].y + at[i].h, scroll, tall, all) or 0
        fill(m, cat, list, i, "cards", tall, all)
    elseif S.done then
        m.seek.note = host.L("Nothing found.")
    end
    m.detail = s ~= nil and about(s, cat) or { list = true, name = host.L("Search"), icon = "search", text = host.L("Finds any entry by its name, or by the name of its subcategory or group."),
        notes = live and { TYPING } or nil }
    m.left, m.right = {}, {}
    if m.focus == "typing" then
        hint(m.left, "accept", "Type")
        hint(m.left, "alt", "Delete")
        hint(m.left, "sort", "Go to the matches")
        hint(m.left, "back", "Back to the categories")
    elseif live then
        hint(m.left, "up", "Navigate")
        if m.pad then
            hint(m.left, "accept", "Type")
            if #list > 0 then
                hint(m.left, "right", "Go to the matches")
            end
            hint(m.left, "back", "Back to the categories")
        else
            table.insert(m.left, { key = "Enter", text = host.L("Go to the matches"), act = "accept" })
            hint(m.left, "left", "Back to the categories")
        end
    else
        keys(m, cat, s, { cat = "search" })
    end
end

-- Why no icons are on the map, for the box below the lists, only on pages with lists that can go there, and whether markers still change. The box
-- is as high as its text needs, and that can only be measured while drawing.
wide.use_high = { none = 144, failed = 102 } -- as it was drawn last
function wide.use_of(page)
    if host.map_use == nil then
        return nil, false
    end
    local how, loading = host.map_use()
    for _, l in ipairs(page.lines) do
        if l.cat ~= nil and host.mapped(l.cat) ~= nil then
            return how ~= nil and { how = how, h = wide.use_high[how] or 102, say = how == "none" and host.L("The map markers need the mod's add-on, and it is missing or blocked. Close the game and run install.bat again.") or host.L("The map markers stopped working. Restart the game to bring them back.") } or nil, loading
        end
    end
    return nil, loading -- the message stays when the last list of the page goes off the map
end

function wide.build()
    local page_i, line_i, cat, list, i, filter = host.state()
    local page = host.PAGES[page_i]
    local m = { cats = {}, page = host.title(page), C = colours(), cat = cat ~= nil and cat.id or nil, pad = host.Input.device() == "pad", names = all_names() }
    local all_of = host.all() -- everything counts, in gold
    local which = all_of and "gold" or "green"
    local open_page = beside(0)
    wide.maps.look(open_page)
    for n = 1, host.pages_n() do
        local own = host.PAGES[n]
        local one = { name = host.title(own), icon = host.page_icon(own), on = n == open_page and not on_search, gap = n > 1 and not own.tab and host.PAGES[n - 1].tab == true }
        local green, gold = nil, nil
        if not own.next then
            green, gold = host.parts(own)
        end
        if gold ~= nil or green ~= nil then
            one.gold = (all_of or green == nil)
            one.part = one.gold and gold or green or 0
        end
        one.map = wide.maps[own]
        m.cats[n] = one
    end
    local for_100, for_all
    if page.next then
        for_100, for_all = host.overall()
    else
        for_100, for_all = host.parts(page)
    end
    if page.next or for_100 ~= nil or for_all ~= nil then
        local gold = all_of or for_100 == nil and not page.next
        m.total = { part = gold and for_all or for_100 or 0, gold = gold }
    end
    if host.setup() ~= nil then
        m.cats, m.left, m.right = {}, {}, {}
        host.setup().build(m, hint)
        m.toast = host.said(0) or toast ~= nil and toast_age < 3.5 and toast or nil
        wide.model = m
        return m
    end
    m.search_on = on_search
    m.focus = on_cats and "cats" or host.at() == "line" and "lists" or "entries"
    wide.focus = m.focus
    local ask = host.asking()
    if ask ~= nil then
        m.ask = { title = host.L(ask.title or host.words(ask.cat, ask.on and "Mark as collected?" or "Remove from Collected?")), name = ask.name, yes = { host.Input.name("accept"), host.L(ask.verb or ask.on and "Mark" or "Remove") }, no = { host.Input.name("back"), host.L("Cancel") } }
    end
    if toast ~= nil and toast_age < 3.5 then
        m.toast = toast
    end
    m.toast = host.said(line_i * 1000 + i) or m.toast
    if cat ~= nil and cat == host.search.cat or on_cats and on_search then
        seek_page(m, cat, list, i)
        wide.model = m
        return m
    end
    if page.binds and (cat == nil or cat ~= host.search.cat) then
        m.left = { both_tabs() }
        hint(m.left, "up", "Navigate")
        OPTIONS.build(m, not on_cats, cat, list, i, about_line, hint)
        m.focus = on_cats and "cats" or OPTIONS.at() == "groups" and "lists" or "entries"
        wide.focus = m.focus
        if on_cats then
            m.detail, m.options.about = about_page(page), nil
            hint(m.left, "accept", "Open")
            hint(m.left, "alt", "Search")
        end
        hint(m.left, "back", on_cats and "Close" or "Back")
        wide.model = m
        return m
    end
    if plain(page) and (cat == nil or cat ~= host.search.cat) then
        -- rows across
        m.plain, m.rows = true, {}
        local fold, inner = host.fold()
        local all, now, room = #page.lines + inner, host.row(), math.floor((HIGH - LIST_Y - 4) / SET_H)
        line_top = math.floor(follow(now - 1, now, line_top, room, all))
        for k = line_top + 1, math.min(all, line_top + room) do
            local inside = fold > 0 and k > fold and k <= fold + inner
            local l = not inside and page.lines[k <= fold and k or fold == 0 and k or k - inner] or nil
            local row = inside and host.inner_row(k - fold, k == now) or host.line_row(l, k == now)
            row.nth = k
            row.bar = l ~= nil and l.bar ~= nil and l.bar.n / math.max(1, l.bar.of) or nil
            if on_cats and row.on then
                row.on, row.open = false, true
            end
            table.insert(m.rows, row)
        end
        m.bar = { line_top, room, all }
        local l = page.lines[line_i]
        local s = m.focus == "entries" and list[i] or nil
        m.detail = s ~= nil and not s.page and not s.head and s.cat ~= nil and about(s, cat) or l ~= nil and about_line(l, nil) or nil
        if on_cats then
            m.detail = about_page(page)
        end
        m.left, m.right = {}, {}
        table.insert(m.left, both_tabs())
        hint(m.left, "up", "Navigate")
        if on_cats then
            hint(m.left, "accept", "Open")
            hint(m.left, "alt", "Search")
        elseif l ~= nil and (not (l.fixed and l.cat == nil) or l.page ~= nil or l.action ~= nil) then
            hint(m.left, "accept", l.set and "Change" or l.trophy and (l.done and "Not done" or "Done") or l.action and (l.action == "reset" and "Reset" or l.action == "newest" and "Check for updates" or "Change") or "Open")
        end
        hint(m.left, "back", on_cats and "Close" or "Back")
        wide.model = m
        return m
    end
    if wide.on_cards(cat) then
        m.plain, m.page, m.total, m.closing = true, host.L("Closing soon"), nil, CLOSING.build(list, i, host)
        m.unsure = host.L("Not certain")
        m.detail = list[i] ~= nil and not list[i].head and about(list[i], cat) or nil
        keys(m, cat, list[i], page.lines[line_i])
        wide.model = m
        return m
    end
    -- the lists
    m.lines = {}
    local both = page.next and { for_100, for_all } or nil
    m.both = both
    local use, loading = wide.use_of(page)
    m.use = use
    if loading and m.toast == nil then
        m.toast = host.loading_text ~= nil and host.loading_text() or host.L("Loading, please wait")
    end
    local high, group, tall = 0, nil, HIGH - LIST_Y - 8 - (use ~= nil and use.h + 6 or 0) - (both ~= nil and BOTH or 0)
    local tops = {}
    for k, l in ipairs(page.lines) do
        local own = l.group
        if page.next then -- all that is almost done, whatever part of its page it is in
            own = not l.first and l.gold ~= nil and 4 or nil
        end
        if own ~= nil and own ~= group then
            group = own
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
            local head = { head = host.L(GROUPS[page.next and 4 or l.group]), y = tops[k] - line_top, second = l.group == 2, third = not page.next and l.group == 3 }
            if not page.next then
                head.gold = all_of or l.group == 2 -- Extras have no percentage
                head.part = host.avg(page, head.gold and "gold" or "green", l.group)
            elseif all_of then
                head.second = true
            else
                head.second = false
            end
            table.insert(m.lines, head)
        end
        local y = l.top_at - line_top
        if y > -LIST_H and y < tall then
            local r = host.line_row(l, k == line_i)
            local check = host.counts.of(l)
            local one = { nth = k, name = l.short ~= nil and host.L(l.short) or r.label, odd = check ~= nil and check.odd or l.info ~= nil and "i", icon = r.icon, tint = r.tint, own = r.own, on = r.on, y = y, map = l.cat == nil and "no" or host.mapped(l.cat) }
            if page.about ~= nil then -- clothes: their own count, for completionists only
                one.count, one.gold, one.done = r.value, true, l.done
                one.part = l.bar ~= nil and l.bar.n / math.max(1, l.bar.of) or nil
            elseif l.gold == nil then
                one.value = l.tag ~= nil and host.L(l.tag) .. "  " .. r.value or r.value -- an extra among those that 100% needs says so
            else
                one.gold = all_of or l.green == nil
                local c = one.gold and l.gold or l.green
                one.count, one.part = short(l, c), c.part
                one.done = c.known and c.part >= 0.9999
                one.enough = one.gold and not one.done and l.green ~= nil and l.green.part >= 0.9999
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
    m.name, m.map = host.L(line.name), line.cat == nil and "no" or host.mapped(line.cat)
    local shown = host.line_row(line, false)
    m.icon, m.tint, m.own = shown.icon, shown.tint, shown.own
    m.odd = check ~= nil and check.odd
    -- The list of a row that was only just picked opens a moment later. What belongs to the list and not to its entries
    -- is shown right away, or the buttons would come and go with every row.
    local own = cat
    if own == nil and m.focus == "lists" and line.cat ~= nil then
        own = host.lists[line.cat]
        filter = own ~= nil and host.cars.on(own) and host.set.car_filter or filter
    end
    if own ~= nil and not own.steps then
        m.filter, m.filters = filter, own.missions and { host.L("To do"), host.L("Done"), host.L("All") } or { host.L(host.words(own.id, "To collect")), host.L(host.words(own.id, "Collected")), host.L("All") }
        m.show = host.Input.name("show")
        m.cars = host.cars.on(own) and host.cars.model() or nil
        if m.cars ~= nil then
            m.cars.key, m.cars.pad = host.Input.name("sort"), m.pad
        end
    end
    if cat ~= nil then
        local how = look_of(cat)
        local all = lay(list, how, cat.steps and RAIL or 0)
        local cars = host.cars.on(cat)
        m.back = m.focus == "entries" and wide.back ~= nil and wide.back.name or nil
        local tall = HIGH - FROM_Y - 6 - (cars and CARS_H or 0) - (m.back ~= nil and 34 + GAP or 0)
        s = list[i]
        m.fold_c = (all_of or line.green == nil) and "gold" or "green"
        if s ~= nil and at[i] ~= nil then
            local top = at[i].y
            if i > 1 and list[i - 1].head then
                top = at[i - 1].y
            end
            scroll = follow(top, at[i].y + at[i].h, scroll, tall, all)
        end
        m.kind = how
        m.rail = cat.steps and #list > 0 and all or nil
        fill(m, cat, list, i, how, tall, all)
        if #list == 0 then
            m.empty = host.L(cat.hides and filter ~= 2 and "Hidden to avoid spoilers." or filter == 1 and host.words(cat.id, "All collected.") or "Nothing here yet.")
        end
    end
    if line.cat == nil and cat == nil then
        m.empty = host.L((line.note or line.value == "hidden") and "Hidden to avoid spoilers." or "The game only keeps a count here.")
    end
    if on_cats then
        m.detail = about_page(page)
    elseif m.focus == "entries" and s ~= nil and (s.fold or not s.head) then
        m.detail = about(s, cat)
    else
        m.detail = about_line(line, own, cat ~= nil and cat == own)
    end
    keys(m, own, s, line)
    wide.model = m
    return m
end

-- Drawing -----------------------------------------------------------------------------------

local ui, k, fade = nil, 1, 1
local dry = false -- only finding out where everything ends, nothing is drawn
local cut, cuts, wraps, wrapped = {}, 0, {}, 0 -- what was measured before
function wide.rest() -- the menu closed: what was measured and looked up goes, the open map needs the room
    cut, cuts, wraps, wrapped = {}, 0, {}, 0
    close_of = {}
    for i = #at, 1, -1 do
        at[i] = nil
    end
    if host ~= nil then
        host.search.rest()
    end
end
local born, loaded, left_now = nil, {}, 0

local function rect(x, y, w, h, c, round, alpha)
    if dry then
        return
    end
    ui.draw_rect(x * k, y * k, w * k, h * k, c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade, (round or 0) * k)
end
-- From one colour to another: across, or down. VISE's has no round corners: a round box gets an end of each colour.
local function zone(what, x, y, w, h, one, two)
    if M ~= nil and M.live and not dry then
        M.zone(what, x, y, w, h, one, two)
    end
end
local function shade(x, y, w, h, a, b, down, round)
    if dry then
        return
    end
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
local rich
local function write(text, x, y, size, c, weight, align, room, alpha)
    if text == nil or text == "" then
        return 0
    end
    if string.find(text, "[\1*]") ~= nil then
        if string.find(text, "\1", 1, true) ~= nil then
            return rich(text, x, y, size, c, weight, alpha)
        end
        text = LETTERS_OF.plainly(text)
    end
    if room ~= nil then
        text = fit(text, size, weight, room)
    end
    if dry then
        return width(text, size, weight)
    end
    ui.draw_text_px(x * k, y * k, text, size * k, c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade, weight or 0, align or 0)
    return width(text, size, weight)
end
-- An icon is a piece of the mod's one picture: that picture, with all but the piece cut off. One that covers more pixels than it has there
-- comes from a larger picture of its own (tools/build_big_icons.py), which is only loaded then.
wide.small = {}
for name in string.gmatch("c00 c10 c01 c11 ps_cross ps_triangle press back forth left right check fold unfold sort map_off", "%S+") do
    wide.small[name] = true -- these have none
end
local function icon(name, x, y, size, c, alpha)
    local cell, a = art[name], host.art
    if cell == nil or dry then
        return
    end
    if size * k > 50 and not wide.small[name] and LAYER.image("lib/leonidacollectibles_big_" .. (wide.AS[name] or name) .. ".png", x * k, y * k, size * k, size * k,
        c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade) == true then
        return
    end -- until it is there: the small one
    local s = size / (a.cell - 2)
    ui.push_clip_rect(x * k, y * k, size * k, size * k)
    LAYER.image("lib/leonidacollectibles_art.png", (x - (cell % a.cols * a.cell + 1) * s) * k, (y - (math.floor(cell / a.cols) * a.cell + 1) * s) * k, a.w * s * k, a.h * s * k,
        c[1] / 255, c[2] / 255, c[3] / 255, (c[4] or 1) * (alpha or 1) * fade)
    ui.pop_clip_rect()
end
-- A picture, once it is loaded. Only a few new ones a frame, so that scrolling stays smooth.
local function picture(file, x, y, w, h, alpha)
    if file == nil or dry then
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
    return LAYER.image(file, x * k, y * k, w * k, h * k, 1, 1, 1, (alpha or 1) * fade) == true
end
local function percent(part)
    return math.floor(part * 100 + 0.0001) .. "%"
end
-- A box in a frame, a column, and a line of one pixel.
local function frame(x, y, w, h, C, c, round, edge, wide_edge)
    local e = wide_edge or 1.5
    rect(x, y, w, h, edge or C.edge, round)
    rect(x + e, y + e, w - 2 * e, h - 2 * e, c, round - e)
end
local function panel(x, y, w, h, C, titled) -- a column. titled: with the line below its title
    local e = LOOK.edge
    rect(x, y, w, h, C.edge, LOOK.col)
    shade(x + e, y + e, w - 2 * e, h - 2 * e, C.col1, C.col2, true, math.max(1, LOOK.col - e))
    if titled then
        rect(x + e, Y + LOOK.line, w - 2 * e, 1, C.rule)
    end
end
local function rule(x, y, w, c)
    if not dry then
        ui.draw_rect(x * k, math.floor(y * k + 0.5), w * k, math.max(1, math.floor(k + 0.5)), c[1] / 255, c[2] / 255, c[3] / 255, fade, 0)
    end
end
-- A row of any column. lit: the keys are on it, the only one in the menu. on: the open one of a column without the keys.
-- The others have no box and no line.
local function row_box(x, y, w, h, C, on, lit)
    if lit then
        picked(x, y, w, h, C, LOOK.box)
    elseif on then
        rect(x, y, w, h, C.s1, LOOK.box)
        rect(x, y + LOOK.inset, 4, h - 2 * LOOK.inset, C.accent, LOOK.inset > 0 and 2 or 0)
    end
end
-- What can be pressed and is no row: always a box.
local function box(x, y, w, h, C, on, lit)
    if lit or on then
        row_box(x, y, w, h, C, on, lit)
    else
        rect(x, y, w, h, C.s1, LOOK.box)
    end
end
-- A title above a column. The line below it belongs to the column. Returns how much room the title took.
local function heading(text, x, w, C, room)
    local size = LOOK.title
    while size > 20 and width(text, size, 2) > room do
        size = size - 1
    end
    return write(text, x + 4, Y + LOOK.mid - size * CAPS, size, C.text, 2, 0, room)
end
local BLACK = { 0, 0, 0, 0.25 }
local function line_bar(x, y, w, h, part, c, C, lit)
    local round = h * LOOK.bar
    rect(x, y, w, h, lit and BLACK or C.bar, round)
    if (part or 0) > 0 then
        rect(x, y, math.max(h, w * math.min(1, part)), h, lit and C.ink or c, round)
    end
end
-- The icon of a list as on the map: black, on its colour, but without the black line around it.
local INK = { 30, 20, 50 }
local function plate(name, x, y, w, s, c, dim)
    rect(x, y, w, s, c, LOOK.box, dim)
    local size = math.floor(s * 0.72 + 0.5)
    icon(name, x + (w - size) / 2, y + (s - size) / 2, size, INK, dim)
end
-- An icon on a tile in its colour, or the picture that goes there. w: a picture may be wider than the tile is high.
local function tile(name, x, y, s, c, C, lit, dim, file, pw, ph, w, plain)
    w = w or s
    local own = c ~= nil and not plain
    c = c or C.accent
    local at = nil
    if file ~= nil then
        local z = math.min(w / pw, s / ph)
        at = { x + (w - pw * z) / 2, y + (s - ph * z) / 2, pw * z, ph * z }
        if at[3] > w - 2 and at[4] > s - 2 and picture(file, at[1], at[2], at[3], at[4], dim) then
            return -- it covers the tile
        end
    end
    if own and at == nil then
        return plate(name, x, y, w, s, c, dim)
    end
    rect(x, y, w, s, lit and BLACK or tone(c, C).tile, LOOK.box, lit and (dim or 1) * 0.76 or dim)
    if at == nil or not picture(file, at[1], at[2], at[3], at[4], dim) then
        local size = math.floor(s * 0.62 + 0.5)
        if own then
            return plate(name, x, y, w, s, c, dim) -- its picture is not there yet
        end
        icon(name, x + (w - size) / 2, y + (s - size) / 2, size, lit and C.ink or c, dim)
    end
end
-- Small boxes with a word each: { text, colour or the name of one }. Returns where they end.
local function chips_draw(chips, x, y, w, C)
    local at = x
    for _, chip in ipairs(chips) do
        if chip[1] ~= "" then
            local t = tone(type(chip[2]) == "string" and C[chip[2]] or chip[2] or C.accent, C)
            local far = math.min(w, width(chip[1], SMALL, 1) + 24)
            if at > x and at + far > x + w then
                at, y = x, y + 30
            end
            rect(at, y, far, 25, t.chip, LOOK.box)
            write(chip[1], at + 12, y + 12.5 - SMALL * CAPS, SMALL, t.ink, 1, 0, w - 23)
            at = at + far + 7
        end
    end
    return y + 25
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
        sheet = { icons = {}, width = got.width, height = got.height } -- not the letters: they are most of it
        for _, icon in pairs(GAME) do
            sheet.icons[icon] = got.icons[icon]
        end
    end
end
-- The add-on has no way to draw them: VISE would say yes, but only in its own window (it can change to that in the middle of a session).
local function own_picture(name)
    if LAYER.own or not sheet_drawn or GAME[name] == nil or not host.xbox() then
        return nil
    end
    return sheet.icons[GAME[name]]
end
local EDGE, DARK, WHITE, DIM = { 138, 138, 150 }, { 28, 28, 34 }, { 255, 255, 255 }, { 110, 110, 122 }
local LETTERS = { A = { 125, 220, 90 }, B = { 255, 116, 104 }, X = { 116, 182, 255 }, Y = { 255, 210, 63 } }
local SHAPES = { ["×"] = { "ps_cross", { 143, 184, 255 } }, O = { "circle", { 255, 127, 127 } }, Square = { "square", { 242, 154, 208 } }, Triangle = { "ps_triangle", { 111, 224, 184 } } }
local PADS = {}
PADS.STICKS = { LS = "L", RS = "R", L3 = "L", R3 = "R" }
PADS.WAYS = { ["D-pad"] = "all", Up = "up", Down = "down", Left = "left", Right = "right" }
PADS.TRIGGERS = { LT = true, RT = true, L2 = true, R2 = true }
local function try_sheet() -- on every frame until it can be drawn: a point nobody sees
    if sheet ~= nil and not sheet_drawn and not LAYER.own and vise.ui.draw_game_atlas ~= nil then
        sheet_drawn = vise.ui.draw_game_atlas(0, 0, 1, 1, 0, 0, 0.001, 0.001, 1, 1, 1, 0) == true
        if sheet_drawn then
            vise.log("leonidacollectibles: menu: the buttons are the game's own pictures")
        end
    end
end
local ROUND = { View = true, Menu = true }
for _, names in ipairs({ LETTERS, SHAPES, PADS.STICKS, PADS.WAYS }) do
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
    elseif PADS.TRIGGERS[name] then
        return h * 40 / 34
    end
    return math.max(h * 46 / 34, width(name, h * 0.44, 2) + h * 0.5) -- LB, RB, L1, R1, Share
end
local function button(name, x, y, h, alpha)
    local w = button_width(name, h)
    local u = h / 34
    if dry then
        return w
    end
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
        local top, high = PADS.TRIGGERS[name] and 3 * u or 5 * u, PADS.TRIGGERS[name] and 28 * u or 24 * u
        rect(x, y + top, w, high, EDGE, 8 * u, alpha)
        rect(x + 1.5 * u, y + top + 1.5 * u, w - 3 * u, high - 3 * u, DARK, 6.5 * u, alpha)
        write(name, x + w / 2, y + top + high / 2 - h * 0.44 * CAPS, h * 0.44, WHITE, 2, 1, nil, alpha)
        return w
    end
    rect(x, y, h, h, EDGE, h / 2, alpha)
    rect(x + 1.5 * u, y + 1.5 * u, h - 3 * u, h - 3 * u, DARK, h / 2 - 1.5 * u, alpha)
    if LETTERS[name] then
        write(name, x + h / 2, y + h / 2 - h * 0.6 * CAPS, h * 0.6, LETTERS[name], 2, 1, nil, alpha)
    elseif PADS.STICKS[name] then
        write(PADS.STICKS[name], x + h / 2, y + 13.4 * u - h * 0.46 * CAPS, h * 0.46, WHITE, 2, 1, nil, alpha)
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
    elseif PADS.WAYS[name] then
        local way, long, thick = PADS.WAYS[name], 20 * u, 7 * u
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
function wide.button_width(name, h) -- of all its buttons
    local w = -8
    for one in string.gmatch(name, "%S+") do
        w = w + (one == "+" and 20 or button_width(one, h) + 8)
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
    if string.find(text, "[`\1\2]") == nil then
        return width(text, size, weight)
    end
    local w = 0
    LETTERS_OF.parts(text, function(part, how)
        w = w + (how == "key" and button_width(part, size + 7) or width(part, size, how == "bold" and 2 or weight))
    end)
    return w
end
-- Names between \1 and \2 are bold (LETTERS_OF.bold). Returns the width.
function rich(text, x, y, size, c, weight, alpha)
    if string.find(text, "[`\1\2]") == nil then
        return write(text, x, y, size, c, weight, 0, nil, alpha)
    end
    local from = x
    LETTERS_OF.parts(text, function(part, how)
        if how == "key" then
            x = x + button(part, x, y + size * 0.67 - (size + 7) / 2, size + 7)
        else
            x = x + write(part, x, y, size, c, how == "bold" and 2 or weight, 0, nil, alpha)
        end
    end)
    return x - from
end
local function lines_of(text, size, room, weight)
    local id = size .. "|" .. (weight or 0) .. "|" .. room .. "|" .. text
    if wraps[id] == nil then
        if wrapped > 90 then
            wraps, wrapped = {}, 0
        end
        local out = {}
        for part in string.gmatch(LETTERS_OF.bold(text) .. "\n", "([^\n]*)\n") do
            local line, all = "", LETTERS_OF.pieces(part)
            for i = 2, #all, 2 do
                local word = all[i]
                local try = line == "" and word or line .. all[i - 1] .. word
                if line ~= "" and rich_width(try, size, weight) > room then
                    line, word = LETTERS_OF.broken(line, word)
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
local key_size = SMALL -- smaller while the keys at the bottom need the room
local function key_width(name, pad, h)
    if not pad then
        return width(name, key_size, 1) + 18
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
            picked(x, y, w, h, C, LOOK.box)
        else
            rect(x, y, w, h, strong and C.accent or C.s2, LOOK.box, alpha)
        end
        write(name, x + 9, y + h / 2 - key_size * CAPS, key_size, strong and C.ink or C.text, 1, 0, nil, alpha)
        return w
    end
    local from = x
    for one in string.gmatch(name, "%S+") do
        if one == "+" then
            write("+", x + 6, y + h / 2 - ROW * CAPS, ROW, strong and C.ink or C.text, 1, 1, nil, alpha)
            x = x + 20
        else
            x = x + button(one, x, y, h, alpha) + 8
        end
    end
    return x - 8 - from
end
local function scroller(x, y, h, s, C) -- s: where, room, all
    if s ~= nil and s[3] > s[2] then
        rect(x, y, 4, h, C.s2)
        rect(x, y + h * s[1] / s[3], 4, h * s[2] / s[3], C.soft)
    end
end

local P = {} -- the parts of the picture: in a table, since a file may only have 200 locals of its own
-- How wide the first two columns have to be for all their names.
-- free: how wide the menu may be on this screen, at this scale. Measured once for each language and scale. Returns the categories, the lists and how
-- much more the entries get, for the line with their title and the filter.
local needs_of, cats_w, lists_w, mid_w = nil, 0, 0, 0
local row_size = LOOK.name -- of the names of the lists: a little smaller where they still have no room
function P.columns(m, free)
    local more = math.max(0, math.floor(free) - BASE)
    local id = k .. "|" .. more .. m.names.id .. #m.cats
    if id ~= needs_of then
        needs_of, cats_w, lists_w, mid_w, row_size = id, 0, 0, 0, LOOK.name
        for _, c in ipairs(m.cats) do
            cats_w = math.max(cats_w, width(c.name, LOOK.name, 1) + 12 + 42 + 10 + (c.map ~= nil and c.map ~= "no" and 26 or 0))
        end
        for try = LOOK.name, LOOK.name - 1, -1 do
            row_size, lists_w = try, 0
            for _, l in ipairs(m.names) do
                lists_w = math.max(lists_w, width(l[1], try, 1) + 10 + 39 + 10 + width(l[2], try, 1) + 10 + 7 + 24)
            end
            if lists_w - LOOK.lists <= more - math.max(0, cats_w - LOOK.cats) then
                break
            end
        end
        for _, name in ipairs({ "To collect", "Collected", "All" }) do
            mid_w = mid_w + width(host.L(name), SMALL, 1) + 18
        end
        local title = 0
        for _, l in ipairs(m.names) do
            title = math.max(title, width(l[1], 20, 2))
        end
        mid_w = mid_w + title + 4 + 8 + 22 + 42 + 14
    end
    local a = math.min(more, math.max(0, math.ceil(cats_w) - LOOK.cats))
    local b = math.min(more - a, math.max(0, math.ceil(lists_w) - LOOK.lists))
    return LOOK.cats + a, LOOK.lists + b, math.min(more - a - b, 90, math.max(0, math.ceil(mid_w) - (BASE - LOOK.cats - LOOK.lists - RIGHT - 20)))
end
-- Next to what can go on the map: filled when it is there, a pale outline when it is not, and a bright outline when some of it is there. Never green: that is what is collected.
function P.map(how, x, y, size, C, lit)
    if how == nil or how == "no" then
        return false
    end
    icon(how == true and "map" or "map_off", x, y, size, lit and C.ink or how and C.text or C.dim)
    return true
end
-- The icon of a category, or of a list on its colour. Always the same: only the sign says what is on the map.
function P.bare(name, x, y, size, c, C, lit, own)
    if own then
        return plate(name, x, y, size, size, c)
    end
    local s = size * 0.8
    icon(name, x + (size - s) / 2, y + (size - s) / 2, s, lit and C.ink or c)
end
local function readable(c) -- dark or light, on this colour
    return c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11 > 105 and P.ink or P.paper
end
P.ink, P.paper = { 24, 16, 32 }, { 250, 247, 252 }
-- The name of the mod above the first column, as on its messages.
function P.logo(x, room, C, y)
    P.pen = P.pen or P.painter()
    local size = 18
    while size > 12 and width("LEONIDA", size, 2) + 16 + 8 + width("COLLECTIBLES", size, 2) > room do
        size = size - 1
    end
    P.notice.logo(P.pen, C, x, y or Y + LOOK.mid - 12, 24, size, 7)
end
function P.categories(m, C)
    local x, y, w = X + 8, Y + LIST_TOP, CATS - 12
    P.logo(x + 4, w - 8, C)
    local size = LOOK.name
    local lit = m.search_on and m.focus == "cats"
    local low, tall, gap = 32, 42, 3 -- a little lower when there are many
    while true do
        local all = low
        for _, c in ipairs(m.cats) do
            all = all + (c.gap and 6 or 0) + (c.part ~= nil and tall or low) + gap
        end
        if all <= HIGH - 6 - y or tall <= 38 then
            break
        end
        low, tall, gap = math.max(28, low - 1), tall - 1, 2
    end
    row_box(x, y, w, low, C, m.search_on, lit)
    zone("search", x, y, w, low)
    icon("search", x + 12, y + (low - 20) / 2, 20, lit and C.ink or m.search_on and C.accent or C.soft)
    write(host.L("Search"), x + 42, y + low / 2 - size * CAPS, size, lit and C.ink or C.text, 1, 0, w - 48)
    y = y + low + gap
    for n, c in ipairs(m.cats) do
        y = y + (c.gap and 6 or 0)
        local h, lit = c.part ~= nil and tall or low, c.on and m.focus == "cats"
        row_box(x, y, w, h, C, c.on, lit, n == #m.cats)
        zone("tab", x, y, w, h, n)
        local ink = lit and C.ink or C.text
        if c.part ~= nil then
            local mid = y + h / 2 - 7
            P.bare(c.icon, x + 9, y + (h - 26) / 2, 26, c.on and C.text or C.soft, C, lit)
            write(c.name, x + 42, mid - size * CAPS, size, ink, 1, 0, w - 50 - (P.map(c.map, x + w - 25, mid - 8, 17, C, lit) and 23 or 0))
            line_bar(x + 42, y + h - 10, w - 42 - 54, 3, c.part, c.gold and C.gold or C.green, C, lit)
            write(percent(c.part), x + w - 8, y + h - 9 - SMALL * CAPS, SMALL, lit and C.ink or c.gold and C.gold or C.green, 1, 2)
        else
            P.bare(c.icon, x + 9, y + (h - 26) / 2, 26, c.on and C.text or C.soft, C, lit)
            write(c.name, x + 42, y + h / 2 - size * CAPS, size, ink, 1, 0, w - 50 - (P.map(c.map, x + w - 25, y + h / 2 - 8, 17, C, lit) and 23 or 0))
        end
        y = y + h + gap
    end
end

function P.hints(m, C)
    local high = m.pad and 30 or 26
    local y = HIGH + (FOOT - high) / 2
    key_size = SMALL
    local function all(list, size, gap)
        local w = 0
        for _, h in ipairs(list) do
            w = w + key_width(h.key, m.pad, high) + 8 + width(h.text, size) + gap
        end
        return w
    end
    local size, gap = SMALL, 18
    while size > 15 and all(m.left or {}, size, gap) + all(m.right or {}, size, gap) > W - 28 do
        if gap > 12 then
            gap = gap - 2
        else
            size = size - 1
            key_size = math.min(SMALL, size)
        end
    end
    local function row(list, x, all_strong)
        for _, h in ipairs(list) do
            local alpha, from, strong = h.dim and 0.45 or 1, x, all_strong or h.strong == true
            x = x + key(h.key, x, y, high, C, m.pad, strong, alpha) + 8
            x = x + write(h.text, x, y + high / 2 - size * CAPS, size, strong and C.text or C.soft, 0, 0, nil, alpha) + gap
            if h.act ~= nil and h.act ~= "up" and not h.dim then
                zone("key", from - 4, y - 2, x - gap - from + 8, high + 4, h.act)
            end
        end
    end
    row(m.left or {}, X + 14, false)
    row(m.right or {}, X + W - 14 + gap - all(m.right or {}, size, gap), true)
    key_size = SMALL
end

-- The mark of a list whose two counts differ.
function P.odd(x, y, C, mark, c)
    rect(x, y, 20, 20, c or C.text, 10)
    write(mark or "!", x + 10, y + 10 - 19 * CAPS, 19, C.side, 2, 1)
end

-- What is typed, and the letters for a controller.
function P.seek(m, C)
    local q = m.seek
    local x, y, w = LIST_X + 8, Y + 10, q.room
    local on = m.focus == "cats" or m.focus == "typing"
    zone("find", x, y, w, 46)
    box(x, y, w, 46, C, on, false)
    icon("search", x + 12, y + 11, 24, C.accent)
    local empty, from = q.text == "", x + 48
    if q.marked and not empty then
        rect(from - 4, y + 8, math.min(width(q.text, ENTRY), w - 64) + 8, 30, C.accent, LOOK.box, 0.4)
    end
    local far = write(empty and host.L("A name, or part of it") or q.text, from, y + 23 - ENTRY * CAPS, ENTRY, empty and C.soft or C.text, 0, 0, w - 64)
    if q.typing and vise.perf.now_ms() % 1000 < 600 then
        rect(from + (empty and 0 or far + 3), y + 10, 2, 26, C.accent)
    end
    write(q.note, x + 4, y + 52, SMALL, C.soft, 1, 0, q.room - 8)
    if q.rows == nil then
        return
    end
    y = Y + SEEK
    local gap = 5
    local unit = (q.room - gap * 9) / 10
    for r, row in ipairs(q.rows) do
        for c, one in ipairs(row) do
            local kx, kw = x + one.u0 * (unit + gap), one.u * unit + (one.u - 1) * gap
            local lit, letter = r == q.at and c == q.col, #one.id == 1
            box(kx, y, kw, 45, C, false, lit)
            local size = letter and ENTRY or SMALL
            write(letter and string.upper(one.text) or one.text, kx + kw / 2, y + 22.5 - size * CAPS, size, lit and C.ink or letter and C.text or C.soft, 1, 1, kw - 8)
        end
        y = y + 45 + gap
    end
end

-- What Next: what the game needs, and everything.
function P.both(both, C)
    local x, w = LIST_X + 8, LISTS - 12
    box(x, LIST_Y, w, BOTH - 8, C)
    for n, part in ipairs({ { "100% Checklist", both[1], C.green }, { "Completionist", both[2], C.gold } }) do
        local y = LIST_Y + 6 + (n - 1) * 54
        local far = write(part[2] ~= nil and string.format("%.1f%%", part[2] * 100) or "-", x + w - 14, y, TITLE + 2, part[3], 2, 2)
        write(host.L(part[1]), x + 14, y + 16 - SMALL * CAPS, SMALL, C.soft, 0, 0, w - 38 - far)
        line_bar(x + 14, y + 36, w - 28, LOOK.stat, part[2], part[3], C)
    end
    return BOTH
end
function P.lists(m, C)
    local LIST_Y = LIST_Y + (m.both ~= nil and P.both(m.both, C) or 0)
    local x, w = LIST_X + 8, LISTS - 10 - (m.bar[3] > m.bar[2] + 5 and 7 or 0)
    ui.push_clip_rect((LIST_X + 5) * k, (LIST_Y - 7) * k, (LISTS - 6) * k, (HIGH - LIST_Y + 1 - (m.use ~= nil and m.use.h + 8 or 0)) * k)
    for _, l in ipairs(m.lines) do
        local y = LIST_Y + l.y
        if l.head ~= nil then
            local far = l.part ~= nil and write(percent(l.part), x + w - 12, y, SMALL, l.gold and C.gold or C.green, 1, 2) + 10 or 0
            write(l.head, x + 4, y, SMALL, l.third and C.soft or l.second and C.gold or C.green, 1, 0, w - 16 - far)
        else
            local lit = l.on and m.focus == "lists"
            row_box(x, y, w, LIST_H - 3, C, l.on, lit)
            local from = math.max(y, LIST_Y)
            zone("line", x, from, w, math.min(y + LIST_H - 3, HIGH - 6 - (m.use ~= nil and m.use.h + 6 or 0)) - from, l.nth)
            P.bare(l.icon, x + 7, y + 4, 26, l.tint or C.accent, C, lit, l.own and l.tint ~= nil)
            local mid = l.part ~= nil and y + 15 or y + 17
            P.map(l.map, x + w - 26, mid - 8, 17, C, lit) -- in a column of its own: the counts end before it in every row
            local right, c, size = x + w - 33, l.gold and C.gold or C.green, row_size
            from = x + 39
            if l.done then
                icon("check", right - 19, mid - 9, 19, lit and C.ink or C.good)
                right = right - 19
            elseif l.count ~= nil then
                right = right - write(l.count, right, mid - size * CAPS, size, lit and C.ink or c, 1, 2)
                if l.enough then
                    icon("check", right - 20, mid - 8, 16, lit and C.ink or C.green)
                    right = right - 20
                end
            else
                right = right - write(l.value, right, mid - SMALL * CAPS, SMALL, lit and C.ink or C.soft, 0, 2, 120)
            end
            local named = write(l.name, from, mid - size * CAPS, size, lit and C.ink or C.text, 1, 0, right - 8 - (l.odd and 26 or 0) - from)
            if l.odd then
                P.odd(from + named + 5, mid - 10, C, l.odd == "i" and "i" or "!", l.odd == "i" and C.soft or nil)
            end
            if l.part ~= nil then
                line_bar(x + 39, y + 29, w - 50, 2, l.part, c, C, lit)
            end
        end
    end
    ui.pop_clip_rect()
    P.use(m.use, C)
end

function P.use(u, C)
    if u == nil then
        return
    end
    local x, w = LIST_X + 8, LISTS - 12
    local rows = lines_of(u.say, 19, w - 24)
    local n = math.min(#rows, 5)
    local h = 37 + n * 21 + 2
    wide.use_high[u.how] = h
    local y = HIGH - 8 - h
    box(x, y, w, h, C)
    icon("map", x + 10, y + 8, 22, C.loss)
    write(host.L("Map markers"), x + 40, y + 19 - SMALL * CAPS, SMALL, C.text, 0, 0, w - 52)
    for i = 1, n do
        write(rows[i], x + 12, y + 34 + (i - 1) * 21, 19, C.text, 0, 0, w - 24)
    end
end

-- The two buttons above the vehicles, and what opens in place of the tiles.
function P.arrow(up, x, y, size, c)
    for n = 1, 5 do
        local w = size * 0.13 + size * 0.17 * (up and n - 1 or 5 - n)
        rect(x + (size - w) / 2, y + size * (0.2 + 0.12 * (n - 1)), w, size * 0.13, c)
    end
end
function P.cars_draw(m, C)
    local y, w = FROM_Y, (ROOM - 8) / 2
    for n, text in ipairs({ m.kind, m.order }) do
        local x = FROM_X + (n - 1) * (w + 8)
        box(x, y, w, 35, C, m.open, m.open)
        zone("key", x, y, w, 35, "sort")
        local right = x + w - 8 - key_width(m.key, m.pad, 26)
        key(m.key, right, y + 4.5, 26, C, m.pad)
        right = right - 10
        if n == 2 then
            P.arrow(m.up, right - 18, y + 8.5, 18, C.soft)
            right = right - 28
        end
        write(text, x + 14, y + 17.5 - SMALL * CAPS, SMALL, C.text, 1, 0, right - x - 14)
    end
    if m.parts == nil then
        return
    end
    y = y + 42 + 8
    local ROOM = X + W - 12 - FROM_X -- over the details too
    w = (ROOM - 12) / 3
    for p, part in ipairs(m.parts) do
        write(part.title, FROM_X + 4, y, SMALL, C.accent, 1, 0, ROOM)
        y = y + 27
        for i, c in ipairs(part.cells) do
            local x, cy = FROM_X + (i - 1) % 3 * (w + 6), y + math.floor((i - 1) / 3) * 47
            zone("cell", x, cy, w, 42, p, i)
            box(x, cy, w, 42, C, c.on, c.active)
            local right = x + w - 12
            if c.arrow then
                P.arrow(m.up, right - 18, cy + 12, 18, c.active and C.ink or C.accent)
                right = right - 24
            elseif c.value ~= nil then
                right = right - write(c.value, right, cy + 21 - 20 * CAPS, 20, c.active and C.ink or C.soft, 0, 2) - 6
            end
            local size = SMALL
            while size > 16 and width(c.name, size, 1) > right - x - 12 do
                size = size - 1
            end
            write(c.name, x + 12, cy + 21 - size * CAPS, size, c.active and C.ink or C.text, 1, 0, right - x - 12)
        end
        y = y + math.ceil(#part.cells / 3) * 47 + 6
    end
end

function P.entries(m, C)
    local FROM_X, FROM_Y, ROOM = FROM_X, FROM_Y, ROOM
    if m.seek ~= nil then -- over the lists too
        FROM_X, FROM_Y, ROOM = LIST_X + 8, Y + m.seek.top, m.seek.room
    else
        local free, over = ROOM - 8, m.cars ~= nil and m.cars.open
        if m.filters ~= nil and not over then -- in the band of the title, at its right end
            local x, all = FROM_X + ROOM - 1, 0
            for n = 1, 3 do
                all = all + width(m.filters[n], SMALL, 1) + 18
            end
            local side = key_width(m.show, m.pad, 26) + 8
            key(m.show, x - all - side, Y + LOOK.mid - 13, 26, C, m.pad, false)
            free = ROOM - all - side - 14
            for n = 3, 1, -1 do
                local w = width(m.filters[n], SMALL, 1) + 18
                x = x - w
                if n == m.filter then
                    rect(x, Y + LOOK.mid - 13, w, 26, C.bar, LOOK.box)
                else
                    zone("filter", x, Y + LOOK.mid - 13, w, 26, n)
                end
                write(m.filters[n], x + w / 2, Y + LOOK.mid - SMALL * CAPS, SMALL, n == m.filter and C.text or C.soft, 1, 1)
            end
        end
        local marks = (m.odd and 28 or 0) + (m.icon ~= nil and 32 or 0)
        local at = FROM_X + 4 + heading(m.name or "", FROM_X, over and X + W - 12 - FROM_X or ROOM, C, free - marks) + 8
        if m.icon ~= nil then
            P.bare(m.icon, at, Y + LOOK.mid - 12, 24, m.tint or C.accent, C, false, m.own and m.tint ~= nil)
            at = at + 32
        end
        if m.odd then
            P.odd(at, Y + LOOK.mid - 10, C)
        end
    end
    if m.cars ~= nil then
        P.cars_draw(m.cars, C)
        FROM_Y = FROM_Y + CARS_H
        if m.cars.open then
            return
        end
    end
    if m.back ~= nil then -- the way back to the entry that led here
        rect(FROM_X, FROM_Y, ROOM, 34, C.s1, LOOK.box)
        rect(FROM_X, FROM_Y, 4, 34, C.gold)
        zone("key", FROM_X, FROM_Y, ROOM, 34, "back")
        local x = FROM_X + 14
        x = x + key(host.Input.name("back"), x, FROM_Y + 4, 26, C, m.pad, true) + 10
        x = x + write(host.L("Back to"), x, FROM_Y + 17 - SMALL * CAPS, SMALL, C.soft) + 7
        write(m.back, x, FROM_Y + 17 - LOOK.name * CAPS, LOOK.name, C.gold, 1, 0, FROM_X + ROOM - 12 - x)
        FROM_Y = FROM_Y + 34 + GAP
    end
    if m.empty ~= nil then
        write(m.empty, FROM_X + ROOM / 2, FROM_Y + 120, ENTRY, C.soft, 0, 1, ROOM - 20)
    end
    if m.entries == nil then
        return
    end
    ui.push_clip_rect((FROM_X - 3) * k, (FROM_Y - 6) * k, (ROOM + 6) * k, (HIGH - FROM_Y) * k)
    local how = KIND[m.kind]
    if m.rail ~= nil then
        rect(FROM_X + 13, FROM_Y + math.max(-5, 14 - m.scroll[1]), 2, math.max(0, math.min(m.rail - m.scroll[1], HIGH - FROM_Y) - math.max(-5, 14 - m.scroll[1])), C.s2)
    end
    for _, e in ipairs(m.entries) do
        local x, y = FROM_X + e.x, FROM_Y + e.y
        local inside = wide.loc.on or wide.ref.on -- the keys are in a list on its page
        local lit = e.on and m.focus == "entries" and not inside
        local dim = (e.found and not e.bright or e.late) and not lit and 0.55 or 1
        local seen = y + e.h > FROM_Y - 6 and y < HIGH - 6 -- the row before and after only get their pictures ready
        if not e.head or e.fold then
            if seen and e.fold and not lit then
                rect(x, y, e.w, e.h, C.s1, LOOK.box)
            elseif seen then
                row_box(x, y, e.w, e.h, C, e.on and inside, lit)
            end
            local from = math.max(y, FROM_Y)
            zone("entry", x, from, e.w, math.min(y + e.h, HIGH - 6) - from, e.nth)
        end
        if not seen then
            if e.picture ~= nil and y + e.h > FROM_Y - 160 and y < HIGH + 160 then
                picture(e.picture, x + 4, y + (e.h - how.h) / 2, how.w, how.h, 0)
            end
        elseif e.fold then
            local ink, mid = lit and C.ink or C.text, y + 15
            icon(e.open and "fold" or "forth", x + 9, mid - 9, 18, lit and C.ink or C.soft)
            local right = x + e.w - 14
            if e.part >= 1 then
                icon("check", right - 19, mid - 9, 19, lit and C.ink or C.good)
                right = right - 26
            end
            if P.map(e.map, right - 17, mid - 8, 17, C, lit) then
                right = right - 24
            end
            local c = m.fold_c == "green" and C.green or C.gold
            local w = write(e.value, right, mid - SMALL * CAPS, SMALL, lit and C.ink or c, 1, 2)
            write(e.name, x + 36, mid - LOOK.name * CAPS, LOOK.name, ink, 1, 0, right - w - 12 - (x + 36))
            line_bar(x + 12, y + 30, e.w - 24, 2, e.part, e.part >= 1 and C.good or c, C, lit)
        elseif e.step then -- a step of the timeline: its dot, and the line down to the next one
            local c, mid = e.near and C.accent or C.soft, y + e.h / 2
            rect(FROM_X + 7, mid - 7, 14, 14, c, 7)
            local w = write(e.value, x + e.w - 8, mid - SMALL * CAPS, SMALL, c, 1, 2)
            write(e.name, x + 2, mid - ENTRY * CAPS, ENTRY, C.text, 1, 0, e.w - w - 24)
        elseif e.head then
            local mid = y + e.h / 2
            write(host.capitals(e.name), x + 4, mid - SMALL * CAPS, SMALL, C.accent, 1, 0, e.w - 60)
            write(e.value, x + e.w - 8, mid - SMALL * CAPS, SMALL, C.soft, 0, 2)
        else -- all on one line: the name, what stands behind it, and how far away it is
            local mid = y + e.h / 2
            tile(e.icon, x + 4, mid - how.h / 2, how.h, e.tint, C, lit, dim, e.picture, e.pw, e.ph, how.w)
            local from, right = x + how.w + 14, x + e.w - 14
            if e.found then
                icon("check", right - 19, mid - 9, 19, lit and C.ink or C.good)
                right = right - 26
            end
            local quiet = lit and C.ink or dim < 1 and C.soft or C.text
            if e.far ~= "" then
                right = right - write(e.far, right, mid - FAR * CAPS, FAR, quiet, 1, 2) - 12
            end
            from = from + write(e.name, from, mid - ENTRY * CAPS, ENTRY, quiet, 1, 0, right - from) + 12
            if right - from > 40 then -- less would only be a letter or two
                write(e.sub, from, mid - SMALL * CAPS, SMALL, lit and C.ink or C.soft, 0, 0, right - from)
            end
        end
    end
    ui.pop_clip_rect()
    scroller(FROM_X + ROOM + 2, FROM_Y, HIGH - FROM_Y - 14, m.scroll, C)
end

-- The details: the name at the top and the facts at the bottom stand still, all between them scrolls when it is more than there is room for.
local drawn = false -- a part is there: the next one begins with a gap
function P.begin(x, y, w, C)
    if drawn then
        y = y + LOOK.gap
    end
    drawn = true
    return y
end
function P.label(text, x, y, c, room) -- above a part
    return write(host.capitals(host.L(text)), x, y, LOOK.label, c, 2, 0, room)
end
-- What a job needs, and what of it is taken (leonidacollectibles_jobs).
function P.needs_draw(n, x, y, w, C)
    y = P.begin(x, y, w, C)
    local right = x + w - 14
    if n.head ~= nil then
        right = right - write(n.head, right, y, SMALL, n.done and C.good or n.got ~= nil and C.gold or C.soft, 1, 2) - 12
    end
    P.label("Needed to complete", x + 14, y, C.accent, right - x - 14)
    y = y + 25
    local size, small = 22, LOOK.small
    local high = size + small
    local refs = n.refs
    for i, o in ipairs(n.rows) do
        local lit, leads = refs ~= nil and refs.on and i == refs.at, refs ~= nil and refs.list[i]
        if dry and lit then
            wide.mid.mark = y
        end
        if lit then
            row_box(x + 6, y - 3, w - 12, high + 6, C, false, true)
        end
        if leads then
            zone("ref", x + 6, y - 3, w - 12, high + 6, i)
        end
        tile(o.icon, x + 14, y + (high - 30) / 2, 30, o.tint or C.accent, C)
        local room, w = w - 54 - 14, w
        if lit and leads then
            icon("forth", x + w - 28, y + high / 2 - 9, 18, C.ink)
            room, w = room - 22, w - 22
        end
        if o.taken ~= nil or n.partly then
            local word = host.L(o.taken and "Taken" or o.taken == false and "Not taken" or "Not known")
            local far = write(word, x + w - 14, y + high / 2 - SMALL * CAPS, SMALL, lit and C.ink or o.taken and C.good or o.taken == false and C.gold or C.soft, 1, 2) + 10
            if o.taken then
                icon("check", x + w - 14 - far - 10, y + high / 2 - 9, 18, lit and C.ink or C.good)
                far = far + 22
            end
            room = room - far
        end
        write(o.name, x + 54, y - 1, size, lit and C.ink or C.text, 1, 0, room)
        write(o.kind, x + 54, y + size - 2, small, lit and C.ink or C.soft, 0, 0, room)
        if i < #n.rows and not lit and not (refs ~= nil and refs.on and i + 1 == refs.at) then
            rule(x + 14, y + high + 3, w - 28, C.rule)
        end
        y = y + high + (i < #n.rows and 7 or 0)
    end
    if n.note ~= nil then
        y = y + 7
        for _, line in ipairs(lines_of(n.note, SMALL, w - 28)) do
            write(line, x + 14, y, SMALL, C.soft)
            y = y + SMALL + 1
        end
    end
    return y
end

-- The animals of a hunting area, as the locations: a row leads to the entry.
function P.lives_draw(l, x, y, w, C, top, bottom)
    y = P.begin(x, y, w, C)
    local far = write(l.head, x + w - 14, y, SMALL, C.gold, 1, 2)
    P.label("Animals that live here", x + 14, y, C.accent, w - 40 - far)
    y = y + 25
    for i, o in ipairs(l) do
        local at = y + (i - 1) * 32
        if dry and i == l.at then
            wide.mid.mark = at
        end
        if not dry and at > top - 32 and at < bottom then
            local on, right = l.on and i == l.at, x + w - 24
            row_box(x + 14, at, w - 28, 31, C, false, on)
            zone("ref", x + 14, at, w - 28, 31, i)
            if i > 1 and not on and not (l.on and i - 1 == l.at) then
                rule(x + 14, at - 1, w - 28, C.rule)
            end
            tile(o.icon, x + 20, at + 3, 25, o.tint, C, on, o.got and not on and 0.55 or 1)
            if on then
                icon("forth", right - 14, at + 7, 18, C.ink)
                right = right - 22
            end
            if o.got then
                icon("check", right - 16, at + 6, 19, on and C.ink or C.good)
                right = right - 24
            end
            write(o.name, x + 54, at + 15.5 - LOOK.body * CAPS, LOOK.body, on and C.ink or o.got and C.soft or C.text, 1, 0, right - x - 62)
        end
    end
    return y + #l * 32
end

P.STATS = { "Speed", "Acceleration", "Asphalt Handling", "Off-Road Handling", "Strength" }
function P.gun_stats() -- "Range" alone is a shooting range, in other languages another word
    return { host.L("Damage"), host.L("Accuracy"), host.L("Handling"), (string.gsub(host.L("Range (gun)"), " %(gun%)$", "")) }
end
P.notice = require("leonidacollectibles_notice") -- it draws the logo
P.ratings = require("leonidacollectibles_ratings")
-- The numbers of its own card (leonidacollectibles_ratings). Without a line there the game shows none: planes, boats and bicycles among the standouts, melee weapons.
function wide.stats_of(s)
    local cat = s.cat.id
    if cat == "standout" then
        return { title = "Standout Stats", own = P.ratings.car(s.id) or {}, none = P.ratings.car(s.id) == nil, car = true }
    elseif cat == "weapon" or cat == "variant" then
        local own, base, gun = P.ratings.gun(s.id)
        local of = nil
        for _, g in ipairs(gun ~= nil and host.lists.weapon.spots or {}) do
            if g.id == gun then
                of = g.name
                break
            end
        end
        return { title = host.L("Weapon Stats"), names = P.gun_stats(), own = own or {}, none = own == nil, base = of ~= nil and base or nil, of = of }
    end
    local all = host.stats[s.id]
    return (all ~= nil or cat == "vehicle") and { own = all or {}, none = all == nil, car = true } or nil
end
-- Texts, as high as they need. Returns where the next section begins.
function P.boxed(parts, x, y, w, C)
    for _, part in ipairs(parts) do
        if part.text ~= nil and part.text ~= "" then
            y = P.begin(x, y, w, C)
            for _, line in ipairs(lines_of(part.text, part.size, w - 28, part.weight)) do
                rich(line, x + 14, y, part.size, part.c, part.weight or 0)
                y = y + part.size + 1
            end
        end
    end
    return y
end
-- What one should know first: a mark, a heading in its colour, and the text. notes: { mark, heading, text, text }.
function P.notes_draw(notes, x, y, w, C)
    local size = LOOK.body
    x, w = x + 14, w - 28
    for _, n in ipairs(notes) do
        local sure = n[1] == "i"
        local left = 43 -- the mark stands beside all of it
        local high, all = (n[2] and 25 or 0) + 15, {}
        for i = 3, #n do
            all[i] = lines_of(host.L(n[i]), size, w - left - 14) -- some are in the language already: those stay as they are
            high = high + #all[i] * (size + 1) + (i > 3 and 5 or 0)
        end
        y = P.begin(x, y, w, C)
        local c = n.tells and C.accent or sure and C.good or C.gold
        rect(x, y, w, high, sure and C.s1 or C.warn, LOOK.box)
        rect(x, y, 4, high, c)
        P.odd(x + 14, y + 8, C, n[1], c)
        local from = y
        y = y + 7
        if n[2] then
            write(host.L(n[2]), x + left, y, size, c, 1, 0, w - 14 - left)
            y = y + 25
        end
        for i = 3, #n do
            y = y + (i > 3 and 5 or 0)
            for _, line in ipairs(all[i]) do
                rich(line, x + left, y, size, C.text)
                y = y + size + 1
            end
        end
        y = from + high
    end
    return y
end
-- A clothing store: a table for Lucia and one for Jason, both always as high, with how much of each kind is missing.
P.WEARS = 332
function P.wears_draw(all, x, y, w, C)
    x, w = x + 14, w - 28
    for n, one in ipairs(all) do
        y = P.begin(x, y, w, C)
        local top, right = y, x + w
        local far = write(one.count, right, y, 24, not one.known and C.soft or one.full and C.good or C.gold, 1, 2) + 10
        local label = host.capitals(host.L("Collected"))
        write(label, right - far, y + 4, LOOK.label, C.soft, 2, 2)
        write(one.name, x, y, 24, C.text, 1, 0, w - far - width(label, LOOK.label, 2) - 10)
        line_bar(x, y + 29, w, 5, one.part, one.full and C.good or C.gold, C)
        y = y + 37
        if one.state ~= nil then
            write(one.state, x, y, LOOK.body, C.soft, 0, 0, w)
        elseif #one.rows > 0 then
            local head = host.capitals(host.L("Missing"))
            write(head, right - 2, y, LOOK.label, C.soft, 2, 2)
            P.label("Kind", x + 2, y, C.soft, w - 14 - width(head, LOOK.label, 2))
            y = y + 20
            for _, r in ipairs(one.rows) do
                rule(x, y, w, C.rule)
                icon(r.icon, x + 2, y + 3, 19, r.n > 0 and C.soft or C.bar)
                local wide_as = 18
                if r.n > 0 then
                    wide_as = write(tostring(r.n), right - 2, y + 12.5 - LOOK.body * CAPS, LOOK.body, C.text, 1, 2)
                else
                    icon("check", right - 19, y + 4, 17, C.good)
                end
                write(r.name, x + 30, y + 12.5 - LOOK.body * CAPS, LOOK.body, r.n > 0 and C.text or C.soft, 0, 0, w - 42 - wide_as)
                y = y + 25
            end
        end
        y = one.early and top + 45 or top + P.WEARS
    end
    return y
end
-- The locations of an entry, the closest first. Where the keys are, or the one of the route, stands out.
function P.places_draw(l, x, y, w, C, top, bottom)
    y = P.begin(x, y, w, C)
    local far = write(tostring(#l), x + w - 14, y, SMALL, C.gold, 1, 2)
    P.label("Locations", x + 14, y, C.accent, w - 40 - far)
    y = y + 25
    for i, o in ipairs(l) do
        local at = y + (i - 1) * 32
        if dry and i == l.at then
            wide.mid.mark = at
        end
        if not dry and at > top - 32 and at < bottom then -- an event can start at 90 of them
            local on, now = l.on and i == l.at, i == l.now
            row_box(x + 14, at, w - 28, 31, C, now, on)
            zone("place", x + 14, at, w - 28, 31, i)
            if i > 1 and not on and not now then
                rule(x + 14, at - 1, w - 28, C.rule)
            end
            icon("map", x + 26, at + 7, 18, on and C.ink or now and C.text or C.soft)
            local wide_as = write(o[2], x + w - 24, at + 15.5 - SMALL * CAPS, SMALL, on and C.ink or C.text, 1, 2)
            write(o[1], x + 54, at + 15.5 - LOOK.body * CAPS, LOOK.body, on and C.ink or now and C.text or C.soft, 1, 0, w - 92 - wide_as)
        end
    end
    return y + #l * 32
end
-- What only changes the looks, on a plate in the colour of its list. looks: { the names of the parts, a gun: nothing on it can be replaced }.
function P.looks_draw(looks, x, y, w, c, C, size)
    x, w = x + 14, w - 28
    local label, room = host.L("Only for the looks") .. ":", w - 28
    local all = width(label .. " " .. looks[1], size, 1)
    local names = all > room and lines_of(looks[1], size, room, 1) or nil
    local under = lines_of(host.L("Not sold in any shop.") .. (looks[2] and "" or " " .. host.L("If you replace that, the look is gone.")), size - 2, room)
    local high = 8 + (1 + (names ~= nil and #names or 0)) * (size + 1) + 2 + #under * (size - 1) + 8
    y = P.begin(x, y, w, C)
    rect(x, y, w, high, mix(C.s1, c, 0.12), LOOK.box)
    x, y = x + 14, y + 8
    write(label, x, y, size, tone(c, C).ink, 1)
    if names == nil then
        write(looks[1], x + all - width(looks[1], size, 1), y, size, C.text, 1)
    end
    y = y + size + 1
    for _, line in ipairs(names or {}) do
        write(line, x, y, size, C.text, 1)
        y = y + size + 1
    end
    y = y + 2
    for _, line in ipairs(under) do
        write(line, x, y, size - 2, C.soft)
        y = y + size - 1
    end
    return y + 8
end
-- How a list is counted, while it is picked on the left.
function P.explain(d, C, top)
    local c = d.check
    local x, y, w = SIDE + 16, top, RIGHT - 36
    y = P.begin(x - 14, y, w + 28, C)
    P.label("How this subcategory is counted", x, y, C.accent, w)
    y = y + 27
    local half = (w - 10) / 2
    for n, part in ipairs({ { "The game says", c.game }, { c.said or "Collected in the mod", c.mod } }) do
        local bx = x + (n - 1) * (half + 10)
        rect(bx, y, half, c.units ~= nil and 112 or 86, C.s1, LOOK.box)
        local size = SMALL
        while size > 14 and width(host.L(part[1]), size) > half - 28 do
            size = size - 1
        end
        write(host.L(part[1]), bx + 14, y + 8, size, C.soft, 0, 0, half - 28)
        size = 48
        while size > 22 and width(part[2], size, 1) > half - 28 do
            size = size - 2
        end
        write(part[2], bx + 14, y + 56 - size * CAPS, size, C.text, 1)
        if c.units ~= nil then
            write(c.units[n], bx + 14, y + 80, SMALL, C.soft, 0, 0, half - 28)
        end
    end
    y = y + (c.units ~= nil and 112 or 86) + 10
    if c.same then
        icon("check", x, y + 1, 28, C.good)
    elseif c.odd then
        P.odd(x + 3, y + 4, C)
    end
    local from = (c.same or c.odd) and 38 or 0
    for _, line in ipairs(lines_of(c.line, LOOK.body, w - from, 1)) do
        write(line, x + from, y + 2, LOOK.body, c.same and C.good or C.text, 1)
        y = y + LOOK.body + 1
    end
    for _, part in ipairs({ { "Why", c.why }, { "What you can do", c.todo } }) do
        if part[2] ~= nil then
            y = P.begin(x, y, w, C)
            P.label(part[1], x, y, C.accent, w)
            drawn = false
            y = P.boxed({ { text = part[2], size = LOOK.body, c = C.text } }, x - 14, y + 22, w + 28, C)
        end
    end
    return y
end

-- Lines with a label on the left.
function P.steps_draw(steps, x, y, w, C)
    y = P.begin(x, y, w, C)
    P.label("Details", x + 14, y, C.accent, w - 28)
    y = y + 23
    local left, size, small = 0, LOOK.body, SMALL
    for _, s in ipairs(steps) do
        left = math.max(left, width(host.L(s[1]), small, 1))
    end
    left = left + 12
    for _, s in ipairs(steps) do
        local bare = s[1] == ""
        for n, line in ipairs(lines_of(host.L(s[2]), size, bare and w - 28 or w - 28 - left)) do
            if n == 1 and not bare then
                write(host.L(s[1]), x + 14, y + (size - small) * CAPS, small, C.accent, 1)
            end
            write(line, x + 14 + (bare and 0 or left), y, size, bare and C.soft or C.text)
            y = y + size + 1
        end
        y = y + 4
    end
    return y - 4
end
-- What to do, one after the other: a row for each.
function P.todo_draw(steps, x, y, w, C)
    y = P.begin(x, y, w, C)
    P.label("Steps", x + 14, y, C.accent, w - 28)
    y = y + 21
    for i, s in ipairs(steps) do
        if i > 1 then
            rule(x + 14, y, w - 28, C.rule)
        end
        local lines = lines_of(host.L(s[2]), LOOK.body, w - 28 - 36)
        local high = math.max(38, #lines * (LOOK.body + 1) + 12)
        local mid = y + high / 2 -- the number stands in the middle of its text
        rect(x + 14, mid - 13, 26, 26, C.s1, LOOK.box)
        write(s[1], x + 27, mid - SMALL * CAPS, SMALL, C.accent, 1, 1)
        for n, line in ipairs(lines) do
            rich(line, x + 50, mid + (n - 1 - #lines / 2) * (LOOK.body + 1), LOOK.body, C.text)
        end
        y = y + high
    end
    return y
end
-- What the signs and colours mean, with the version below it, and the button that looks for a newer one.
local SIGNS = {
    { "count", "green", "Green numbers and bars", "What the game needs for 100%." },
    { "count", "gold", "Gold numbers and bars", "Everything there is: what 100% needs, and all the rest." },
    { "check", "green", "Green check beside a gold number", "Enough for 100% already. Only completionists need the rest." },
    { "check", "good", "Check at the end", "Collected, or a subcategory with nothing left." },
    { "map", "text", "Map sign", "This subcategory shows on the game's map right now." },
    { "i", "soft", "Good to know", "The numbers are right, and something about them is explained." },
    { "!", "text", "Look here", "The game and the mod count differently, or something can go wrong. Open it to read why." },
    { "book", "soft", "Pale entries", "Collected already, or no longer possible." },
}
function P.legend_draw(d, C)
    local l = d.legend
    local x, y, w = SIDE + 8, Y + LIST_TOP, RIGHT - 20
    heading(d.name, x, w, C, w - 8)
    local foot = l.added and 44 or 78 -- the box with the version
    local size, all = SMALL, HIGH -- smaller letters where a language needs more room
    while size > 14 and y + all > HIGH - 10 - foot - 4 do
        size, all = size - 1, 0
        for _, s in ipairs(SIGNS) do
            all = all + 27 + math.min(2, #lines_of(host.L(s[4]), size, w - 66)) * size + 7
        end
    end
    for _, s in ipairs(SIGNS) do
        local c = C[s[2]]
        local lines = lines_of(host.L(s[4]), size, w - 66)
        local high = 27 + math.min(2, #lines) * size
        rule(x + 4, y + high + 3, w - 8, C.rule)
        local mid = y + high / 2
        if s[1] == "count" then
            write("7/10", x + 30, mid - 18, SMALL, c, 1, 1)
            rect(x + 10, mid + 9, 40, 5, C.bar)
            rect(x + 10, mid + 9, 28, 5, c)
        elseif s[1] == "i" or s[1] == "!" then
            P.odd(x + 19, mid - 11, C, s[1], c)
        else
            icon(s[1], x + 18, mid - 12, 24, c)
        end
        write(host.L(s[3]), x + 60, y, SMALL + 2, C.text, 1, 0, w - 66)
        for n = 1, math.min(2, #lines) do
            write(lines[n], x + 60, y + 26 + (n - 1) * size, size, C.soft)
        end
        y = y + high + 7
    end
    local high = foot
    y = HIGH - 10 - high
    rect(x, y, w, high, C.s1, LOOK.box)
    local far = write(host.F("Version %s", l.version), x + w - 14, y + 8, SMALL, C.gold, 1, 2) + 12
    P.logo(x + 10, w - 24 - far, C, y + (l.added and 10 or 6))
    if l.added then
        return
    end
    local at, said = x + 14, host.L("Looking for updates needs the mod's add-on.")
    size = SMALL
    while size > 17 and width(said, size) > x + w - 14 - at do
        size = size - 1
    end
    write(said, at, y + 54 - size * CAPS, size, C.soft, 0, 0, x + w - 14 - at)
end
-- The rows of what is close by, as many as fit whole.
function P.near_draw(d, x, y, w, bottom, C)
    if d.near == nil or #d.near == 0 and not d.near.wait or d.near.title == nil and host.set.also ~= true then
        return y
    end
    local all = d.near.wait and 9 or #d.near
    local most = math.min(all, math.floor((bottom - y - LOOK.gap - 25 + 4) / 34))
    if d.near.title == nil then -- a setting asks for these: some of them always
        most = math.min(all, math.max(3, most))
    elseif most < 1 then
        return y
    end
    y = P.begin(x, y, w, C)
    P.label(d.near.title or "Also nearby", x + 14, y, C.accent, w - 28)
    y = y + 25
    for n = 1, most do
        local o = d.near[n]
        if o ~= nil then
            tile(o.icon, x + 14, y + 2, 26, o.tint, C)
            local far = write(o.far, x + w - 14, y + 15 - SMALL * CAPS, SMALL, C.text, 1, 2)
            write(o.name, x + 50, y + 15 - LOOK.body * CAPS, LOOK.body, C.text, 1, 0, w - 50 - 14 - far - 12)
        end
        y = y + 34
    end
    return y - 4
end
-- The closest entry of a list, and what else is around, as much of it as there is room for.
function P.closest_draw(d, x, y, w, bottom, C)
    local c = d.closest
    if y + LOOK.gap + 25 + 58 > bottom then
        return y
    end
    y = P.begin(x, y, w, C)
    P.label("The closest one", x + 14, y, C.accent, w - 28)
    y = y + 27
    tile(c.icon, x + 14, y, 44, c.tint, C, false, 1, c.picture, c.pw, c.ph)
    local ty, names = y - 3, lines_of(c.name, 22, w - 84, 1)
    for n = 1, math.min(2, #names) do
        write(names[n], x + 70, ty, 22, C.text, 1, 0, w - 84)
        ty = ty + 21
    end
    y = chips_draw(c.chips, x + 70, ty + 3, w - 84, C) + 6
    for n, line in ipairs(lines_of(c.text or "", LOOK.body, w - 28)) do
        if n <= 3 and y + LOOK.body <= bottom then
            rich(line, x + 14, y, LOOK.body, C.text)
            y = y + LOOK.body + 1
        end
    end
    if d.around ~= nil and #d.around > 0 then
        if y + LOOK.gap + 25 + 30 > bottom then
            return y
        end
        y = P.begin(x, y, w, C)
        P.label(wide.units.text(host.L("Within 500 m")), x + 14, y, C.accent, w - 28)
        y = y + 25
        local half, lines = (w - 28 - 12) / 2, math.floor((bottom - y + 4) / 34)
        local most = math.min(#d.around, lines * 2, 16)
        for n = 1, most do
            local o = d.around[n]
            local ax, ay = x + 14 + (n - 1) % 2 * (half + 12), y + math.floor((n - 1) / 2) * 34
            tile(o.icon, ax, ay + 2, 26, o.tint, C)
            local far = write(tostring(o.n), ax + half, ay + 15 - LOOK.body * CAPS, LOOK.body, C.gold, 1, 2)
            local size, room = LOOK.body, half - 34 - far - 8
            while size > 17 and width(o.name, size, 1) > room do
                size = size - 1
            end
            write(o.name, ax + 34, ay + 15 - size * CAPS, size, C.text, 1, 0, room)
        end
        return y + math.ceil(most / 2) * 34 - 4
    end
    return P.near_draw(d, x, y, w, bottom, C)
end
-- The ratings: a bar each. gain: what the parts of its own add (gold) or take (the dark red behind the bar), and where the best one from a shop
-- would end (the white line).
local function signed(n, long)
    return (n < 0 and "−" or "+") .. string.format(long and "%.2f" or "%.1f", math.abs(n))
end
P.RATED = { car = 25 + 47 + 5 * 30 + 47, gun = 25 + 4 * 30 + 47 } -- how high the block is, whatever is known
function P.stats_draw(s, gain, x, y, w, C)
    local own, left, right = s.own, x + 14, x + w - 14
    local against = s.base -- a variant: the difference to the weapon it is made of. A standout: what its own parts add
    if s.names ~= nil and against == nil then
        gain = nil
    end
    write(host.capitals(s.names ~= nil and s.title or host.L(s.title or "Base Model Stats")), left, y, LOOK.label, C.accent, 2, 0, w - 28)
    y = y + 25
    if s.car then
        local half = (w - 28 - 6) / 2
        for n, one in ipairs({ { "Off-road", own[6] }, { "Street", own[7] } }) do
            local bx = left + (n - 1) * (half + 6)
            rect(bx, y, half, 40, C.s1, LOOK.box)
            local far = write(one[2] and tostring(one[2]) or "-", bx + half - 12, y + 20 - TITLE * CAPS, TITLE, one[2] and C.text or C.soft, 2, 2)
            P.label(one[1], bx + 12, y + 20 - LOOK.label * CAPS, C.soft, half - 34 - far)
        end
        y = y + 47
    end
    local differ, marks = false, false
    for n, name in ipairs(s.names or P.STATS) do
        local v, was = own[n], against ~= nil and against[n]
        local about = v and v > 127 -- only calculated
        v = about and v - 128 or v
        was = was and was % 128
        local part = gain ~= nil and gain.own[n] or 0
        local more = against ~= nil and (v and was and (v - was) / 10 or 0) or part
        write(v and (about and "~" or "") .. string.format("%.1f", v / 10) or "-", right, y, LOOK.body, v and C.text or C.soft, 2, 2)
        if v and math.abs(more) > 0.001 then
            differ = true
            local long = math.abs(more * 10 - math.floor(more * 10 + 0.5)) > 0.01
            write((against == nil and gain.about and "~" or "") .. signed(more, long), right - (about and 50 or 42), y + 1, LOOK.label, more > 0 and C.gold or C.loss, 1, 2)
        end
        write(s.names ~= nil and name or host.L(name), left, y, LOOK.body, C.text, 0, 0, w - 28 - 100)
        local bar, long = y + 23, w - 28
        line_bar(left, bar, long, 5, v and v / 100 or 0, C.accent, C)
        if v and math.abs(more) > 0.001 then
            local base = math.max(0, math.min(100, v - more * 10))
            local from, to = math.min(v, base), math.max(v, base)
            rect(left + long * from / 100, bar, long * (to - from) / 100, 5, more > 0 and C.gold or C.lost)
        end
        if v and gain ~= nil and gain.shop ~= nil and (gain.shop[n] ~= nil or gain.own[n] ~= nil) then
            local at = math.max(0, math.min(100, v - part * 10 + (gain.shop[n] or 0) * 10))
            rect(left + long * at / 100 - 1, bar - 4, 2, 13, C.text)
            marks = true
        end
        y = y + 30
    end
    -- What the colours stand for: two lines, also when there is nothing to say.
    y = y + 5
    if s.none then
        write(host.L("No ratings in the game"), left, y, LOOK.label, C.soft, 0, 0, w - 28)
        return y + 42
    end
    local at = left
    local function sign(text, c, line)
        if at >= right - 40 then
            return
        end
        rect(at, y + (line and 4 or 7), line and 2 or 14, line and 13 or 7, c)
        at = at + (line and 8 or 20)
        at = at + write(text, at, y, LOOK.label, C.soft, 0, 0, right - at) + 14
    end
    local best = marks and host.F("best in shops: %s", gain.sold or gain.parts[1][1]) or nil
    if against ~= nil then
        write(host.F(differ and "Compared with its base weapon, the %s:" or "Same ratings as its base weapon, the %s.", s.of), left, y, LOOK.label, C.soft, 0, 0, w - 28)
        y = y + 21
        if differ then
            sign(host.L("higher"), C.gold)
            sign(host.L("lower"), C.lost)
        end
        if best ~= nil then
            sign(best, C.text, true)
        end
        return y + 21
    end
    if gain ~= nil and differ then
        sign(host.L("only on this car"), C.gold)
        if best ~= nil and at + 8 + width(best, LOOK.label) > right then
            at, y = left, y + 21
            sign(best, C.text, true)
            return y + 21
        end
    end
    if best ~= nil then
        sign(best, C.text, true)
    end
    return y + 42
end
-- The name in the details, always as high: the colour of the list, its icon on a plate, the name, and a line (text, colour or the name of one).
-- from: where it begins, below a picture. Returns where it ends.
function P.top(d, C, line, from)
    if from ~= nil then -- below a picture: only the name, on one line
        local high, room = line ~= nil and LOOK.band2 or LOOK.band, RIGHT - 32
        local size = width(d.name, NAME, 1) > room and TITLE or NAME
        local y = from + (high - size - (line ~= nil and SMALL + 1 or 0)) / 2
        write(d.name, SIDE + 16, y, size, C.text, 1, 0, room)
        if line ~= nil then
            write(line[1], SIDE + 16, y + size + 1, SMALL, type(line[2]) == "string" and C[line[2]] or line[2], 1, 0, room)
        end
        return from + high
    end
    from = Y + 4 + LOOK.edge
    local x, high, e = SIDE + 14, LOOK.top, LOOK.edge
    local tx = x + 65
    local room = SIDE + RIGHT - 16 - tx
    local size, most = NAME, line ~= nil and 2 or 3
    local names = lines_of(d.name, size, room, 1)
    if #names > 1 then
        size = TITLE
        names = lines_of(d.name, size, room, 1)
        while #names > 2 and size > 21 do
            size = size - 1
            names = lines_of(d.name, size, room, 1)
        end
    end
    local n, c = math.min(most, #names), d.tint or C.accent
    shade(SIDE + e, from, RIGHT - 4 - 2 * e, high, tone(c, C).top, C.under, true)
    local top = from + (high - 52) / 2
    if d.tint ~= nil then
        plate(d.icon, x, top, 52, 52, c)
    else
        rect(x, top, 52, 52, c, LOOK.box)
        icon(d.icon, x + 8, top + 8, 36, readable(c))
    end
    local y = from + (high - n * (size - 1) - (line ~= nil and LOOK.body + 1 or 0)) / 2 - 2
    for i = 1, n do
        if d.logo then
            P.logo(tx, room, C, y + 3)
        else
            write(names[i], tx, y, size, C.text, 1, 0, room)
        end
        y = y + size - 1
    end
    if line ~= nil then
        write(line[1], tx, y + 1, LOOK.body, type(line[2]) == "string" and C[line[2]] or line[2], 1, 0, room)
    end
    return from + high
end
-- What stands at the bottom: the facts of an entry in tiles, or how a list is tracked. Returns how high it is, with y nil nothing is drawn.
P.SAFE = { Low = "green", Medium = "gold", High = "loss" }
function P.bottom(d, C, y)
    local x, w, was = SIDE + 2, RIGHT - 8, dry
    if d.track ~= nil then
        dry, drawn = y == nil, false
        local ends = P.notes_draw({ d.track }, x, y or 0, w, C) - (y or 0)
        dry = was
        return ends
    end
    if d.stats ~= nil then
        if y ~= nil then
            P.stats_draw(d.stats, d.gain, x, y, w, C)
        end
        return d.stats.car and P.RATED.car or P.RATED.gun
    end
    local facts = d.facts or {}
    local two = facts[1] ~= nil and facts[1].lines == 2
    local half, gap, high = (w - 28 - 6) / 2, 6, two and 87 or 60
    local rows = math.ceil(#facts / 2)
    if y ~= nil then
        for n, f in ipairs(facts) do
            local whole = n == #facts and n % 2 == 1
            local bx, by, bw = x + 14 + (n - 1) % 2 * (half + gap), y + math.floor((n - 1) / 2) * (high + gap), whole and w - 28 or half
            rect(bx, by, bw, high, C.s1, LOOK.box)
            P.label(f[1], bx + 12, by + 7, C.soft, bw - 24)
            local c = f[2] == "-" and C.soft or f[1] == "Security" and C[P.SAFE[f[2]]] or string.sub(f[2], 1, 1) == "$" and C.green or C.text
            local says, size = host.L(f[2]), TITLE
            local all = two and lines_of(says, size, bw - 24, 2) or {}
            while #all > 2 and size > 18 do
                size = size - 1
                all = lines_of(says, size, bw - 24, 2)
            end
            if #all > 1 then
                write(all[1], bx + 12, by + 40 - size * CAPS, size, C.gold, 2, 0, bw - 24)
                says, by = all[2], by + 27
            end
            c = f[1] == "Code" and says ~= host.L("Hidden") and says ~= "-" and C.gold or f[1] == "Code" and C.soft or c
            while size > 18 and width(says, size, 2) > bw - 24 do
                size = size - 1
            end
            write(says, bx + 12, by + 40 - size * CAPS, size, c, 2, 0, bw - 24)
        end
    end
    return rows > 0 and rows * (high + gap) - gap or 0
end
-- All between the top and the bottom, always in this order. bottom: up to where something is seen. Returns where it ends.
function P.middle(d, C, y, bottom, top, to)
    local x, w = SIDE + 2, RIGHT - 8 -- the texts begin 14 further in
    drawn = false
    if d.wears ~= nil then -- a store has no texts
        if d.early then
            y = P.notes_draw({ { "i", "Info", d.info, tells = true } }, x, y, w, C)
        end
        return P.wears_draw(d.wears, x, y, w, C)
    end
    local text = d.text or ""
    if text ~= "" or not d.list then
        local from = P.begin(x, y, w, C)
        local lines = lines_of(text ~= "" and text or host.L("No description available."), LOOK.body, w - 52)
        local high = 6 + 22 + #lines * (LOOK.body + 1) + 7
        high = d.list and high or math.max(high, d.shape ~= nil and 82 or 101) -- with room for two or three lines: what follows begins at the same place for most entries
        rect(x + 14, from, w - 28, high, C.s1, LOOK.box)
        P.label("Description", x + 26, from + 6, C.soft, w - 52)
        y = from + 28
        for _, line in ipairs(lines) do
            rich(line, x + 26, y, LOOK.body, text ~= "" and C.text or C.soft, 0)
            y = y + LOOK.body + 1
        end
        y = from + high
    end
    if d.more ~= nil then
        y = P.boxed({ { text = d.more, size = LOOK.body, c = C.gold, weight = 1 } }, x, y, w, C)
    end
    if d.shape == nil and d.picture ~= nil and not d.list then -- only a few entries of its subcategory have one
        y = P.begin(x, y, w, C)
        local high = (w - 28) * d.ph / d.pw
        rect(x + 14, y, w - 28, high, C.s1, LOOK.box)
        picture(d.picture, x + 14, y, w - 28, high)
        y = y + high
    end
    if d.places ~= nil then
        y = P.places_draw(d.places, x, y, w, C, top or y, to or bottom)
    end
    if d.hint ~= nil and d.hint ~= "" then
        y = P.notes_draw({ { "!", "Hint", d.hint } }, x, y, w, C)
    end
    if d.info ~= nil and d.info ~= "" then
        y = P.notes_draw({ { "i", "Info", d.info, tells = true } }, x, y, w, C)
    end
    if d.check ~= nil then
        return P.explain(d, C, y)
    end
    if d.counts ~= nil then -- of a category: both of its numbers
        y = P.begin(x, y, w, C)
        for n, c in ipairs({ d.counts.green or { text = d.counts.none, none = true }, d.counts.gold }) do
            local ink = c.none and C.soft or c == d.counts.gold and C.gold or C.green
            write(c.text, x + 14, y, ROW, ink, 1, 0, w - 28)
            y = y + 25
            if not c.none then
                line_bar(x + 14, y, w - 28, 6, c.part, ink, C)
                y = y + 6 + (n == 1 and 9 or 0)
            end
        end
    elseif d.count ~= nil and d.count ~= "" then
        y = chips_draw({ { d.count, "accent" } }, x + 14, P.begin(x, y, w, C), w - 28, C)
    end
    if d.keep ~= nil then -- what not to replace
        y = P.notes_draw(d.keep, x, y, w, C)
    end
    y = P.boxed({ { text = d.best, size = LOOK.body, c = C.text } }, x, y, w, C)
    if d.notes ~= nil then
        y = P.notes_draw(d.notes, x, y, w, C)
    end
    if d.looks ~= nil then
        y = P.looks_draw(d.looks, x, y, w, d.tint or C.accent, C, LOOK.body)
    end
    if d.needs ~= nil then
        y = P.needs_draw(d.needs, x, y, w, C)
    end
    if d.lives ~= nil then
        y = P.lives_draw(d.lives, x, y, w, C, top or y, to or bottom)
    end
    if d.steps ~= nil and #d.steps > 0 then
        y = P.steps_draw(d.steps, x, y, w, C)
    end
    if d.todo ~= nil and #d.todo > 0 then
        y = P.todo_draw(d.todo, x, y, w, C)
    end
    if d.closest ~= nil then
        return P.closest_draw(d, x, y, w, bottom, C)
    end
    return P.near_draw(d, x, y, w, bottom, C)
end
-- wide.mid: how far the part between is scrolled, and how much of it there is. what: whose it is.
wide.mid = { what = nil, at = 0, room = 0, all = 0 }
function wide.slide(by) -- false: all of it is in view
    local v = wide.mid
    if v.all <= v.room + 1 then
        return false
    end
    v.at = math.max(0, math.min(v.all - v.room, v.at + by))
    return true
end
function P.detail(d, C)
    if d.legend ~= nil then
        wide.mid.all = 0
        return P.legend_draw(d, C)
    end
    local from, e = nil, LOOK.edge
    if d.shape ~= nil and not d.list then -- as high for every entry, also without one: from edge to edge its middle shows, an upright one whole
        local tall, pw, px, py = d.shape == "tall", RIGHT - 4 - 2 * e, SIDE + e, Y + 4 + e
        local high = tall and LOOK.tall or LOOK.picture
        local bw, bh = tall and 200 or pw, tall and 280 or high -- the picture's own box
        local bx, by = px + (pw - bw) / 2, py + (high - bh) / 2
        shade(px, py, pw, high, tone(d.tint or C.accent, C).top, C.under, true)
        rect(bx, by, bw, bh, C.s1)
        ui.push_clip_rect(px * k, py * k, pw * k, high * k)
        local seen = false
        if d.picture ~= nil then
            local z = tall and math.min(bw / d.pw, bh / d.ph) or bw / d.pw
            seen = picture(d.picture, bx + (bw - d.pw * z) / 2, by + (bh - d.ph * z) / 2, d.pw * z, d.ph * z)
        end
        if not seen then
            local size = high * 0.4
            icon(d.icon, bx + (bw - size) / 2, by + (bh - size - 28) / 2, size, C.bar)
            if d.picture == nil then
                write(host.L("No picture in the game"), bx + bw / 2, by + (bh + size - 28) / 2 + 8, LOOK.label, C.soft, 0, 1, bw - 8)
            end
        end
        ui.pop_clip_rect()
        from = py + high
    end
    local top = P.top(d, C, d.words, from)
    local foot = P.bottom(d, C)
    local bottom = HIGH - 4 - 14
    if foot > 0 then
        P.bottom(d, C, bottom - foot)
        bottom = bottom - foot - 10
    end
    -- How high all of it is, and how far it is scrolled: from the start again for another entry.
    local pad = d.shape ~= nil and not d.list and 4 or 12 -- the band with the name has room of its own
    local v, room, id = wide.mid, bottom - top - pad, d.name .. "|" .. (d.words ~= nil and d.words[1] or "")
    if v.what ~= id then
        v.what, v.at = id, 0
    end
    dry, v.mark = true, nil
    v.all, v.room = P.middle(d, C, top + pad, bottom) - top - pad, room
    dry = false
    local inner = d.places or d.refs
    if inner ~= nil and inner.on and v.mark ~= nil and v.seen ~= inner.at then -- where the keys are in the list of locations
        local at = v.mark - top - pad
        v.at = math.max(math.min(v.at, inner.at == 1 and 0 or at - 32), at + 64 - room)
    end
    v.seen = inner ~= nil and inner.on and inner.at or nil
    v.at = math.max(0, math.min(v.at, v.all - room))
    ui.push_clip_rect((SIDE + e) * k, top * k, (RIGHT - 4 - 2 * e) * k, (bottom + 4 - top) * k)
    P.middle(d, C, top + pad - v.at, bottom - v.at, top, bottom + 4)
    ui.pop_clip_rect()
    if v.all > room + 1 then
        scroller(SIDE + RIGHT - 11, top + pad, room, { v.at, room, v.all }, C)
    end
end

function P.rows(m, C)
    local wide_ones = SIDE - LIST_X - 20
    for n, r in ipairs(m.rows) do
        local x, y, w = LIST_X + 8, LIST_Y + (n - 1) * SET_H, wide_ones
        local own = r.inside and 34 or 0
        zone("row", x + own, y, w - own, SET_H - 3, r.nth)
        row_box(x + own, y, w - own, SET_H - 4, C, r.open, r.on)
        if r.icon ~= nil then
            if r.own and r.tint ~= nil then
                plate(r.icon, x + 9 + own, y + 6, 26, 26, r.tint)
            else
                icon(r.icon, x + 11 + own, y + 8, 22, r.on and C.ink or r.tint or r.dim and C.soft or C.accent)
            end
        end
        local right = x + w - 14
        local vw = 0
        if r.done and not r.on then
            icon("check", right - 19, y + (r.bar ~= nil and 6 or 9.5), 19, C.good)
            vw = 22
        else
            vw = write(r.value, right, y + (r.bar ~= nil and 16 or 19) - ROW * CAPS, ROW, r.on and C.ink or r.bar ~= nil and C.gold or r.set and C.accent or C.soft, r.set and 1 or 0, 2, 330)
        end
        if r.bar ~= nil then
            line_bar(x + 46, y + SET_H - 10, w - 60, 3, r.bar, C.gold, C, r.on)
        end
        write(r.label, x + 46 + own, y + (r.bar ~= nil and 16 or 19) - ENTRY * CAPS, ENTRY, r.on and C.ink or r.dim and C.soft or C.text, 1, 0, right - vw - 16 - (x + 46 + own))
    end
    if m.bar[3] > m.bar[2] then
        scroller(LIST_X + 8 + wide_ones + 2, LIST_Y, HIGH - LIST_Y - 14, m.bar, C)
    end
end

-- What every page ends with: the keys, a message, a question.
function P.finish(m, C)
    P.hints(m, C)
    if m.toast ~= nil and m.ask == nil then
        local rows, tw = lines_of(m.toast, ROW, 700, 1), 0 -- the whole text: the box grows upwards
        for _, line in ipairs(rows) do
            tw = math.max(tw, math.min(700, width(line, ROW, 1)))
        end
        local up = (#rows - 1) * 28
        frame(X + W - 14 - tw - 36, HIGH - 58 - up, tw + 36, 46 + up, C, C.s1, LOOK.box, C.accent, 1)
        for i, line in ipairs(rows) do
            write(line, X + W - 32 - tw, HIGH - 35 - up + (i - 1) * 28 - ROW * CAPS, ROW, C.text, 1, 0, 700)
        end
    end
    if m.ask ~= nil then
        rect(X - 5, Y - 5, W + 10, H + 10, { 0, 0, 0, 0.5 }, LOOK.menu + 3)
        local bx, by = X + W / 2 - 330, Y + H / 2 - 90
        if M ~= nil then
            M.clear()
        end
        rect(bx, by, 660, 180, C.accent, LOOK.menu)
        rect(bx + 2, by + 2, 656, 176, C.s1, LOOK.box)
        write(m.ask.title, bx + 28, by + 20, TITLE, C.accent, 1, 0, 604)
        write(m.ask.name, bx + 28, by + 66, ENTRY, C.text, 0, 0, 604)
        local at_x = bx + 28
        for n, one in ipairs({ m.ask.yes, m.ask.no }) do
            local from = at_x
            at_x = at_x + key(one[1], at_x, by + 122, 34, C, m.pad, n == 1) + 8
            at_x = at_x + write(one[2], at_x, by + 139 - ROW * CAPS, ROW, C.text) + 32
            zone("key", from - 4, by + 118, at_x - 32 - from + 8, 42, n == 1 and "accept" or "back")
        end
    end
end

P.at = {} -- where the columns are, for the settings
function P.draw(m)
    local C = m.C
    local over = m.over or m.cars ~= nil and m.cars.open -- over the details too
    rect(X - 5, Y - 5, W + 10, H + 10, C.edge, LOOK.menu + 3) -- the outer edge: a line, and a little ground around the columns
    rect(X - 2, Y - 2, W + 4, H + 4, C.ground, LOOK.menu)
    if m.setup ~= nil then
        host.setup_draw(m, wide.kit, C, { x = X, y = Y, w = W, side = SIDE, right = RIGHT, bottom = HIGH })
        return P.finish(m, C)
    end
    panel(X + 4, Y + 4, CATS - 4, HIGH - Y - 8, C, true)
    if m.plain or m.seek ~= nil then
        panel(LIST_X + 4, Y + 4, (over and X + W or SIDE) - LIST_X - 8, HIGH - Y - 8, C, m.seek == nil)
    else
        panel(LIST_X + 4, Y + 4, LISTS - 4, HIGH - Y - 8, C, true)
        panel(MID + 4, Y + 4, (over and X + W or SIDE) - MID - 8, HIGH - Y - 8, C, true)
    end
    if not over then
        panel(SIDE, Y + 4, RIGHT - 4, HIGH - Y - 8, C, m.detail ~= nil and m.detail.legend ~= nil)
        if m.detail ~= nil then -- first: its picture goes before those of the entries
            P.detail(m.detail, C)
        end
    end
    P.categories(m, C)
    if m.options ~= nil then
        heading(m.page, LIST_X + 8, LISTS - 10, C, LISTS - 18)
        P.at.lists, P.at.mid, P.at.side, P.at.right, P.at.y, P.at.bottom = LIST_X, MID, SIDE, X + W, LIST_Y, HIGH
        OPTIONS.draw(m, P.at)
        return P.finish(m, C)
    end
    if m.seek ~= nil then
        P.seek(m, C)
        P.entries(m, C)
        return P.finish(m, C)
    end
    local x, w = LIST_X + 8, (m.plain and SIDE or MID + 2) - LIST_X - 12
    local room = w - 8
    if m.total ~= nil and m.both == nil then
        room = room - write(string.format("%.1f%%", (m.total.part or 0) * 100), x + w - 4, Y + LOOK.mid - SMALL * CAPS, SMALL, m.total.gold and C.gold or C.green, 1, 2) - 10
    end
    heading(m.page, x, w, C, room)
    if m.closing ~= nil then
        CLOSING.draw(m, wide.kit, C, LIST_X + 12, LIST_Y, SIDE - LIST_X - 32, HIGH - LIST_Y - 12)
    elseif m.plain then
        P.rows(m, C)
    else
        P.lists(m, C)
        P.entries(m, C)
        if m.bar[3] > m.bar[2] + 5 then
            scroller(MID - 7, LIST_Y + (m.both ~= nil and BOTH or 0), HIGH - LIST_Y - 14 - (m.both ~= nil and BOTH or 0) - (m.use ~= nil and m.use.h + 6 or 0), m.bar, C)
        end
    end
    P.finish(m, C)
end

-- The pointer, and a light over what it is on: a white arrow with a black edge. The point that clicks is its tip.
local ARROW = { { 0, 0 }, { 0, 26 }, { 7, 19 }, { 19, 18 } }
function P.pointer(C, w, h)
    local what, _, _, zx, zy, zw, zh = M.on()
    if what ~= nil then
        rect(zx, zy, zw, zh, C.text, LOOK.box, 0.12)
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
    if wide.model == nil and not wide.held then -- just opened, on top of everything else in this tick: the page is there one tick later
        wide.held, wide.worked = true, false
        return
    end
    wide.held = false
    if wide.worked and wide.model ~= nil then -- a list was put together in this tick, that is enough for one: the page follows in the next
        wide.worked = false
        return
    end
    wide.worked = false
    wide.opening = wide.model == nil -- making the page for the first time is enough for one tick: counts and what is close by follow
    if wide.opening and host.counts.rest ~= nil then
        host.counts.rest()
    end
    local m = wide.build()
    if m.detail ~= nil and m.left ~= nil and wide.mid.all > wide.mid.room + 1 then
        table.insert(m.left, math.max(1, #m.left), { key = m.pad and "RS" or "PgUp PgDn", text = host.L("Scroll details") })
    end
    wide.opening = false
end
function wide.tick(dt)
    ask_sheet(dt)
    if not seen then
        wide.model, born = nil, nil
        if wide.layer < 30 then
            wide.layer = 0 -- else the warning is there, until something draws again (wide.frame): no going back and forth
        end
    end
    seen = false
end

-- What the mod shows while the menu is closed (a message, the progress box), with the same calls as VISE's ui_kit_draw has them:
-- that one takes 600 KB, so it is only loaded where there is no layer. what: draws it, called with the calls below.
P.weight = { bold = 1, condensed = 2, heavy = 2 } -- there is none above 2: 3 would come out thin
P.last = { at = -1e9 } -- what, at: asked for; from: the first time; frame: the last one that could draw; paint: the calls
function P.painter()
    local alpha, p = 1, {}
    function p.set_alpha(a) alpha = a end
    function p.width() return ui.viewport_size() / k end
    function p.height() local _, h = ui.viewport_size(); return h / k end
    function p.measure(text, size, face) return width(text, size, P.weight[face]) end
    function p.line_height(size) return size * 1.25 end
    function p.font_source() return width("The map is full", 100, 0) end -- how wide its letters are: the add-on's window has others than VISE's layer, and lines are broken anew then
    function p.text(text, x, y, o) write(text, x, y, o.size, o.color, P.weight[o.face], 0, o.max_width, alpha) end
    function p.rect(x, y, w, h, c, round) rect(x, y, w, h, c, round, alpha) end
    function p.shade(x, y, w, h, a, b, round) -- only here: who asks for it knows by that whether there is a layer
        local was = fade
        fade = was * alpha
        shade(x, y, w, h, a, b, false, round)
        fade = was
    end
    function p.colours() return colours() end
    function p.button_width(name, h) return wide.button_width(name, h) end
    function p.buttons(name, x, y, h, C)
        for one in string.gmatch(name, "%S+") do
            if one == "+" then
                write("+", x + 6, y + h / 2 - 28 * CAPS, 28, C.text, 1, 1, nil, alpha)
                x = x + 20
            else
                x = x + button(one, x, y, h, alpha) + 8
            end
        end
    end
    function p.pill(x, y, w, h, c) rect(x, y, w, h, c, LOOK.box, alpha) end
    function p.icon(name, x, y, size, c) icon(name, x, y, size, c, alpha) end
    function p.lines(text, size, room) return lines_of(text, size, room) end
    function p.picture(file, pw, ph, x, y, w, h) -- so large that it covers the box. False: not there yet
        local z = math.max(w / pw, h / ph)
        ui.push_clip_rect(x * k, y * k, w * k, h * k)
        local seen = picture(file, x + (w - pw * z) / 2, y + (h - ph * z) / 2, pw * z, ph * z, alpha)
        ui.pop_clip_rect()
        return seen
    end
    return p
end
-- On every tick it should be there. False: this layer draws nothing, so it has to be done another way.
function wide.over(what)
    local now = vise.perf.now_ms()
    local last = P.last
    last.what, last.at, last.from = what, now, last.from or now
    return now - (last.frame or last.from) < 5000 or LAYER.mine and M ~= nil and M.live == true
end
function P.over()
    local w, h = ui.viewport_size()
    if not wide.ready or w < 100 or h < 100 then
        return
    end
    local now = vise.perf.now_ms()
    k, fade = math.min(w / 1920, h / 1080), 1
    if ui.measure_text_px("A", 20 * k, 0) <= 0 then
        return
    end
    local last = P.last
    last.frame = now
    if last.what ~= nil and now - last.at < 250 then -- no ticks: the map or the pause menu is open
        last.paint = last.paint or P.painter()
        left_now = 1 -- the warning has a picture
        last.what(last.paint)
    end
end

-- On every frame of VISE's layer.
function wide.frame()
    ui = vise.ui
    layer_up = true
    try_sheet()
    wide.ready = ui.draw_text_px ~= nil and ui.measure_text_px ~= nil and ui.draw_image ~= nil and ui.push_clip_rect ~= nil
    P.over()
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
        return -- it has no letters: soon the warning
    end
    local scale, extra = (tonumber(host.set.scale) or 100) / 100, 0
    CATS, LISTS, extra = P.columns(m, (w - EDGE_GAP) / math.min(k * scale, (h - EDGE_GAP) / H))
    W = BASE + CATS - LOOK.cats + LISTS - LOOK.lists + extra
    ROOM = W - CATS - LISTS - RIGHT - 20 -- the rows get it on the next tick
    k = math.min(k * scale, (w - EDGE_GAP) / W, (h - EDGE_GAP) / H) -- as large as asked for, never off the screen
    X = (w / k - W) / 2 -- in the middle, also on a wider screen
    LIST_X, MID, SIDE = X + CATS, X + CATS + LISTS, X + W - RIGHT
    FROM_X = MID + 8
    Y = (h / k - H) / 2
    HIGH, LIST_Y, FROM_Y = Y + H - FOOT, Y + LIST_TOP, Y + LIST_TOP
    local now = vise.perf.now_ms()
    born = born or now
    fade = math.min(1, (now - born) / 120)
    left_now = PER_FRAME
    if M ~= nil then
        M.begin(w / k, h / k)
    end
    P.draw(m)
    if M ~= nil and M.live and M.shown then
        P.pointer(m.C, w / k, h / k)
    end
    wide.layer = 0
end

wide.kit = { shade = shade, panel = panel, mix = mix, picture = picture, notice = P.notice, clip = function(x, y, w, h)
    ui.push_clip_rect(x * k, y * k, w * k, h * k)
end, unclip = function()
    ui.pop_clip_rect()
end, pen = function()
    P.pen = P.pen or P.painter()
    return P.pen
end, scaled = function(z, f) -- smaller, for a preview
    local was = k
    k = k * z
    f()
    k = was
end, LOOK = LOOK, top = P.top, label = P.label, logo = P.logo, notes = function(notes, x, y, w, C)
    drawn = false
    return P.notes_draw(notes, x, y, w, C)
end, rect = rect, width = width, write = write, icon = icon, tile = tile, frame = frame, picked = picked, row_box = row_box, rule = rule, heading = heading, zone = zone, lines_of = lines_of,
    chips = chips_draw, scroller = scroller, follow = follow, key = key, key_width = key_width, NAME = NAME, TITLE = TITLE, ENTRY = ENTRY, ROW = ROW, FAR = FAR, SMALL = SMALL, CAPS = CAPS }
local swatches = {}
function wide.kit.theme(name) -- three colours of it
    if swatches[name] == nil and SOLID[name] ~= nil then
        swatches[name] = { rgb(string.sub(SOLID[name], 1, 6)), rgb(string.sub(SOLID[name], 50, 55)), rgb(string.sub(SECOND[name], 1, 6)) }
    end
    return swatches[name]
end
return wide
