--!strict
-- The pins of CompletionistVI on the game's map: a circle, the icon of its list (grey when found) and its name.
-- Where the game can't take icons or names of our own, the pin is the game's plain search area.

local GameUI: any = require("leonidacollectibles_gameui")
local TEXTS: any = require("leonidacollectibles_texts") -- the drawings of the icons: 160 KB, so they are in the small script
local GROUPS: any = require("leonidacollectibles_groupicons")
local AS: { [string]: string } = { vault = "bank", drivethru = "stickup", fishing = "fish", videogame = "arcade", guns = "weapon", decor = "scenery" } -- these have the icon of another list
local drawn: { [string]: boolean } = {} -- does it have one?
local function base_of(list: string): string -- "food_bar" is a group of the list "food" with an icon of its own (leonidacollectibles_groupicons)
    return string.match(list, "^(%a+)_") or list
end
local function icon_for(list: string): any -- false: it has none. nil: not known yet, the small script has not started
    list = string.match(list, "_(%a+)$") or list
    return TEXTS.ask("icon", AS[list] or list)
end
local function has_icon(list: string): boolean?
    if drawn[list] == nil then
        local is = icon_for(list)
        if is == nil then
            return nil
        end
        drawn[list] = is ~= false
    end
    return drawn[list]
end

local AREA_STYLE = 0xDE4F6F5C -- the game's own purple search area
local FADED = 0x3E96B5A9 -- the game's own look for a pin: 0.75 of the size, 0.45 of the alpha, nothing else
local FAR = 0xEECD11C8 -- the game's own range for shops: on the minimap up to 300 m away. A search area only shows up to 35 m
local SIZE = 64 -- the picture of a pin, in pixels
local LEFT, TOP, WIDE, HIGH = 5, 7, 54, 50 -- where the drawing of a list's icon is in those 64
local OWN = WIDE * HIGH // 3 -- its characters; those behind them are the one for several places
local AB = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-"
local LOOKS = {
    to_find = { pin = { 255, 121, 210 }, ink = { 30, 20, 50 } },
    found = { pin = { 160, 160, 168 }, ink = { 84, 84, 92 } },
}

local pins = { live = require("leonidacollectibles_live") :: any, names = {}, trouble = nil, list = GROUPS.list } -- live: what is on the map, by pin, for the hover cards; names: of the lists
local mode, row, sprites, colours = "story", nil, {}, {} -- the rows of the map they show in; our own row; icons made so far; a colour for each list
local groups: { [string]: number } = {} -- the groups in our own row
local NAMES: any = require("leonidacollectibles_mapnames") -- the text of each name on the map
local quiet: { [string]: boolean }, claimed = {}, 0 -- which are blank now
local function code_of(name: string): number?
    local n = NAMES.find(name)
    return if n ~= nil then NAMES.code(n) else nil
end
local blanks = 0
local looks: { [string]: any }, up: { [string]: boolean } = {}, {} -- how each style was made, and whether the game has it: without it, its pins do not show

-- What the game gives us to make them with (the tests put their own here).
pins.api = {
    sprite = GameUI.map.sprite,
    style = GameUI.map.style,
    remove_style = GameUI.map.remove_style,
    remove_sprite = GameUI.map.remove_sprite,
    text_set = function(key: number, text: string): any
        return (vise :: any).gameui.text_set(key, text)
    end,
    row = GameUI.map.row,
    remove_row = GameUI.map.remove_row,
    direct = function(): boolean
        local g: any = (vise :: any).gameui
        return g ~= nil and g.own_text == true
    end,
    text = function(words: string): any
        local g: any = (vise :: any).gameui
        return g ~= nil and g.text_key ~= nil and g.text_key(words)
    end,
    release = function(key: number)
        (vise :: any).gameui.text_key_release(key)
    end,
}

local styles: { [string]: number } = {}
local refused: { [string]: boolean } = {} -- asked for and not given: not again for this list
local keys: { [number]: number } = {} -- the name of each pin that has one
local said: { [string]: boolean } = {}

local function say_once(what: string, why: any)
    if not said[what] then
        said[what] = true
        vise.log("leonidacollectibles: " .. what .. ": " .. tostring(why))
    end
end

-- The picture of a pin: the icon, as RGBA bytes. VISE stops a script that takes too many
-- steps in one tick, so the pixels are turned into colours by gsub, not one at a time.
-- A list's icon is only the drawing: around it the game's plate shows through, which has the list's colour. Painted over it, the
-- edge of our picture was a thin line that came and went with the zoom.
function pins.picture(icon: string, found: boolean, colour: { number }?): string
    local look: any = if found then LOOKS.found elseif colour ~= nil then { pin = colour, ink = LOOKS.to_find.ink } else LOOKS.to_find
    local three, ink = {}, string.char(look.ink[1], look.ink[2], look.ink[3]) -- the three pixels of a character
    for i = 0, #AB - 1 do
        three[string.sub(AB, i + 1, i + 1)] = ink .. string.char(i // 16 * 85) .. ink .. string.char(i // 4 % 4 * 85) .. ink .. string.char(i % 4 * 85)
    end
    local clear, wide = ink .. "\0", WIDE // 3
    local none = string.rep(clear, SIZE - WIDE)
    local out = { string.rep(clear, TOP * SIZE + LEFT) }
    for y = 0, HIGH - 1 do
        table.insert(out, (string.gsub(string.sub(icon, y * wide + 1, (y + 1) * wide), ".", three)))
        table.insert(out, none)
    end
    table.insert(out, string.rep(clear, (SIZE - TOP - HIGH) * SIZE - LEFT))
    return table.concat(out)
end

-- A new icon takes memory for its picture, and VISE only frees memory between ticks (16 MB for a script, which stops
-- when it wants more): one new icon a tick, and only with room to spare.
local FULL = 13312 -- KB: VISE cleans up after the tick from here on
local fresh = false -- an icon was made in this tick
pins.refused, pins.top, pins.changed = false, nil :: number?, 0
pins.parked = 0 -- markers without an entry of their own: the supply for the open map (leonidacollectibles_crowd)
pins.old = {} :: { [number]: boolean } -- styles that are made anew: their markers have to be, too
function pins.count(): number -- all that are ours
    return pins.live.n + pins.parked
end

-- VISE has room for 64 names of icons on the map, and never frees one until the game restarts. So not every subcategory has a style of its own:
-- the others have the style of another one, and on the open map a face: their own picture and colour, which the add-on gives their markers. On the
-- minimap they look like the one whose style they have. The names go to what the player puts on the map first: what is collected, groups and
-- subcategories close to another one only while there are plenty left.
local PLENTY, MOST = 40, 61 -- names: up to here for all, and up to here for subcategories. The last three are for STAND_IN
local STAND_IN = { found = "found", shops = "shops", rest = "secrets" } -- what those without a style have: when collected, in Shops & Services, all others
local KIN: { [string]: string } = { base = "jump", bridge = "jump", knife = "jump", safeb = "safe", shoes = "clothes", bookswap = "book", decor = "scenery", golfcourse = "golf", drivethru = "stickup" }
local SHOPS = { salon = true, food = true, store = true, fuel = true, money = true, leisure = true }
local claims: { [string]: boolean }, claims_n = {}, 0 -- the names we have
local closed = false -- VISE takes no new ones
type Look = { name: string, icon: string, base: string, found: boolean, own: boolean }
local as: { [string]: Look } = {} -- by subcategory and "_found": the style it has, for the rest of the session
local faces: { [string]: any }, faces_n = {}, 0
local PRE = "leonidacollectibles_"
pins.chosen = nil :: any -- what the player has on the map, as lines "book:1", for the count below
-- How many subcategories that are on the map still need a name of their own: those of groups and of what is collected wait for them.
local function waiting(): number
    local n = 0
    for _, line in ipairs(if pins.chosen ~= nil then pins.chosen() else {}) do
        local id = string.match(line, "^(%a+):")
        if id ~= nil and KIN[id] == nil and not claims[PRE .. id] and has_icon(id) ~= false then
            n += 1
        end
    end
    return n
end
local function claim(name: string)
    if not claims[name] then
        claims[name] = true
        claims_n += 1
    end
end
local function stand_in(list: string, found: boolean): Look
    local base = base_of(list)
    if not found then
        for _, other in ipairs({ base, KIN[base] or base }) do -- the one it belongs to, also when that one is not on the map yet
            if other ~= list and (claims[PRE .. other] or not closed and claims_n < MOST and KIN[other] == nil and has_icon(other)) then
                return { name = PRE .. other, icon = other, base = other, found = false, own = false }
            end
        end
    end
    local icon = if found then STAND_IN.found elseif SHOPS[base] then STAND_IN.shops else STAND_IN.rest
    local name = PRE .. if found then "found" else "any_" .. icon
    if closed and not claims[name] then -- another mod was faster: any that is there
        for _, look in pairs(as) do
            if look.own and styles[look.name] ~= nil then
                return { name = look.name, icon = look.icon, base = look.base, found = look.found, own = false }
            end
        end
    end
    return { name = name, icon = icon, base = if found then "found" else icon, found = found, own = false }
end
local function look_of(list: string, found: boolean): Look
    local key = if found then list .. "_found" else list
    if as[key] == nil then
        local name = PRE .. key
        local room = if found or base_of(list) ~= list or KIN[list] ~= nil then math.min(PLENTY, MOST - waiting()) else MOST
        if claims[name] or not closed and claims_n < room then
            claim(name)
            as[key] = { name = name, icon = list, base = base_of(list), found = found, own = true }
        else
            as[key] = stand_in(list, found)
            if room == MOST then
                vise.log("leonidacollectibles: no map icon of its own is left for " .. list .. ", the minimap shows " .. as[key].icon)
            end
            claim(as[key].name)
        end
    end
    return as[key]
end
local function name_of(list: string, found: boolean): string
    return look_of(list, found).name
end
-- VISE is full sooner than expected, as other mods have icons too. True: another try, with what is there.
local function was_full(why: any, name: string): boolean
    if not string.find(tostring(why), "out_of_memory", 1, true) then
        return false
    end
    if not closed then
        vise.log("leonidacollectibles: no room for more map icons after " .. claims_n - 1 .. ": the others are made by the add-on from now on")
    end
    closed, claims[name] = true, nil
    claims_n -= 1
    for key, look in pairs(table.clone(as)) do
        if look.name == name then
            as[key] = nil
        end
    end
    return next(styles) ~= nil
end
-- Everything that has a face gets a new one: a colour is another one, or a style is made anew.
local function forget_faces()
    if next(faces) ~= nil then
        table.clear(faces)
        pins.old[-1] = true
    end
end

function pins.full(): boolean
    return gcinfo() > FULL
end

-- Our own row on the map, with a group for each list: with hundreds of pins straight in the row, the game kept putting
-- its own list back and the map flickered. Nil: only in the Story row.
local function group_of(list: string?): number? -- nil: the row itself
    if mode == "story" or row == false then
        return nil
    end
    if row == nil then
        local got, id, no = pcall(pins.api.row, "collectibles", { label = "Collectibles", image = "leonidacollectibles_game/row.png", glyph = true })
        row = if got and type(id) == "number" then id else false
        if row == false then
            say_once("no row of our own on the map", no or id)
            return nil
        end
    end
    if list == nil then
        return row
    end
    if groups[list] == nil then
        local got, id, no = pcall(pins.api.row, "collectibles_" .. list, { label = pins.names[list] or list, parent = row })
        if not got or type(id) ~= "number" then
            say_once("no group of our own on the map", no or id)
            return row
        end
        groups[list] = id
    end
    return groups[list]
end

local function style_of(list: string, found: boolean): number?
    if not has_icon(list) then
        return nil
    end
    local look = look_of(list, found)
    local name, base = look.name, look.base
    if styles[name] ~= nil or refused[name] then
        return styles[name]
    end
    if pins.api.direct() then -- PS5: it takes no pictures of ours
        say_once("no map icons of our own", "PS5")
        return nil
    end
    local icon = icon_for(look.icon)
    if not icon then
        return nil
    end
    refused[name], fresh = true, true
    local colour = if found then LOOKS.found.pin else colours[base] or LOOKS.to_find.pin
    local ok, sprite, why = true, sprites[name], nil
    if sprite == nil then
        ok, sprite, why = pcall(pins.api.sprite, name, { rgba = pins.picture(icon, found, colours[base]), width = SIZE, height = SIZE })
    end
    if not ok or type(sprite) ~= "number" then
        if was_full(why or sprite, name) then
            return nil
        end
        say_once("no map icons of our own", why or sprite)
        pins.trouble = "icons"
        return nil
    end
    sprites[name] = sprite
    -- A style shows where its parent does: the search area is in the Story row. Without a parent, only in our own row.
    -- The plate around the icon has the parent's colour, purple, unless the style has one of its own.
    local group = group_of(if look.own or not look.found and name == PRE .. base then base else nil)
    local how = { parent = if mode ~= "own" or group == nil then AREA_STYLE else nil, sprite = sprite, sprite_color = 0xFFFFFF,
        frame_color = colour[1] * 65536 + colour[2] * 256 + colour[3], category = group }
    local ok2, style, why2 = pcall(pins.api.style, name, how)
    if not ok2 or type(style) ~= "number" then
        if was_full(why2 or style, name) then
            return nil
        end
        pins.trouble = "styles"
        say_once("no map styles of our own", why2 or style)
        return nil
    end
    styles[name], refused[name] = style, nil
    looks[name], up[name] = how, true
    vise.log("leonidacollectibles: map icon " .. name)
    return style
end

-- Makes the icon of a pin. False: the pin has to wait for the next tick.
function pins.ready(list: string, found: boolean): boolean
    local has = has_icon(list)
    if has == false or pins.api.direct() then
        return true
    end
    local name = if has ~= nil then name_of(list, found) else ""
    if styles[name] ~= nil or refused[name] and claims[name] then
        return true
    elseif fresh or pins.full() or has == nil then
        return false
    end
    style_of(list, found)
    return as[if found then list .. "_found" else list] ~= nil -- not when VISE was full: it gets another one
end

-- A new list goes on the map: what the game refused before may work now.
function pins.again()
    table.clear(refused)
end

-- Where they show: "story", "both" or "own". The styles are made again, and the pins have to be drawn again.
function pins.rows(to: string)
    if to == mode then
        return
    end
    mode = to
    for _, style in pairs(styles) do
        pins.old[style] = true
    end
    table.clear(styles)
    table.clear(looks)
    table.clear(refused)
    forget_faces()
    if to == "story" and row ~= nil then
        for list in pairs(groups) do
            pcall(pins.api.remove_row, "collectibles_" .. list)
        end
        table.clear(groups)
        pcall(pins.api.remove_row, "collectibles")
        row = nil
    end
end

-- The text of a name, under a number of our own: VISE lets its words change while the map is open. Nil: it has no room.
function pins.word(name: string): number?
    local n = NAMES.number(name)
    if NAMES.code(n) == nil and not refused.words then
        for _ = 1, 3 do -- a number may be the game's own
            claimed += 1
            local ok, got, why = pcall(pins.api.text_set, 0x6C430000 + claimed, name)
            if ok and got == true then
                NAMES.set_code(n, 0x6C430000 + claimed)
                return 0x6C430000 + claimed
            end
            say_once("a name that can not be hidden", why or got)
        end
        refused.words = true
    end
    return NAMES.code(n)
end

-- These names are blank on the map, all others are not: where a card shows, the game's own text would be under it.
function pins.quiet(now: { [string]: boolean })
    for name in pairs(quiet) do
        if not now[name] then
            local ok, got, why = pcall(pins.api.text_set, code_of(name), name)
            quiet[name] = nil
            if not ok or got ~= true then
                say_once("a name stays hidden", why or got)
            end
        end
    end
    for name in pairs(now) do
        if code_of(name) ~= nil and not quiet[name] then
            -- The game keeps its empty box: no text at all (text_clear) and only a mark ("~s~") did not take it away either.
            -- It may only place that box anew when the text is another one, so the next name gets one space more (up to three).
            blanks = blanks % 3 + 1
            local ok, got, why = pcall(pins.api.text_set, code_of(name), string.rep(" ", blanks))
            if ok and got == true then
                quiet[name] = true
            else
                say_once("a name can not be hidden now", why or got)
            end
        end
    end
end

-- Hides or shows all pins at once: a pin whose style is taken away does not show, and shows again when it is back.
-- True when the game took it.
function pins.show(on: boolean): boolean
    local all = true
    for name, how in pairs(looks) do
        if up[name] ~= on then
            local ok, got, why = pcall(if on then pins.api.style else pins.api.remove_style, name, if on then how else nil)
            if ok and got ~= nil and got ~= false then
                up[name] = on
            else
                all = false
                say_once(if on then "a hidden icon stays hidden" else "an icon can not be hidden now", why or got)
            end
        end
    end
    return all
end

-- The colour of a list's icons. Its pins have to be drawn again.
function pins.colour(list: string, rgb: { number })
    if colours[list] ~= rgb then
        colours[list] = rgb
        local name = PRE .. list
        if list == "store" then
            pins.colour("shops", rgb)
        end
        forget_faces()
        local function forget(name: string)
            if styles[name] ~= nil then
                pins.old[styles[name]] = true
            end
            styles[name], sprites[name], refused[name], looks[name] = nil, nil, nil, nil
        end
        forget(name)
        forget(PRE .. "any_" .. list)
        for _, icon in pairs(GROUPS.of[list] or {}) do
            forget(name .. "_" .. icon)
        end
    end
end

-- Do found pins of this list get a grey icon of their own?
function pins.has_icons(list: string): boolean
    return styles[name_of(list, true)] ~= nil or has_icon(list) == true and pins.trouble == nil and not pins.api.direct() -- made when the first one is found
end

local function point(style: number, x: number, y: number, z: number): number?
    local ok, id = pcall(vise.native.call, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style, x, y, z)
    return if ok and type(id) == "number" and id ~= 0 then id else nil
end
function pins.round(r: number): boolean -- does a pin with this radius have a circle? add decides the same way
    return r > 1 and (mode ~= "own" or not row)
end
-- Puts a pin on the map. Its id, or nil when the game takes no more.
function pins.add(list: string, name: string, found: boolean, x: number, y: number, z: number, r: number, about: any): number?
    local function area(style: number): number?
        local ok, id = pcall(vise.native.call, "MAP::BLIP_ADD_FOR_RADIUS", "u32,v3,f32,b->i32", style, x, y, z, if found then 1 else math.max(r, 1), false)
        return if ok and type(id) == "number" and id ~= 0 then id else nil
    end
    if pins.top ~= nil and pins.count() >= pins.top then
        return nil -- the game said no before: every no uses up a place in its store until it restarts
    end
    local style = style_of(list, found)
    local id = nil
    local kind = name_of(list, found)
    if style ~= nil and up[kind] == false then -- hidden: the game takes no pin of it
        local ok = pcall(pins.api.style, kind, looks[kind])
        up[kind] = ok
    end
    if style ~= nil and (mode ~= "own" or not row) then
        id = if found or r <= 1 then point(style, x, y, z) else area(style)
    elseif style ~= nil then -- without the search area as its parent it is a plain marker
        id = point(style, x, y, z)
    end
    local many = pins.count() >= 1000
    if id == nil and not (many and style ~= nil and up[kind] ~= false) then
        id = area(AREA_STYLE)
    end
    if id == nil and many then
        pins.refused, pins.top = true, pins.count() - 50
        vise.log("leonidacollectibles: the game takes no more markers, at " .. pins.count() .. " of ours")
    end
    if id == nil then
        return nil
    end
    GameUI.made(id)
    pins.changed += 1
    pins.live.put(id, about, x, y)
    if found and style == nil then -- no grey icon: small and faded
        local ok, done = pcall(vise.native.call, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, FADED)
        if not ok or done ~= true then
            say_once("found pins look like the others", done)
        end
    end
    if pins.api.direct() then -- PS5
        pcall(vise.native.call, "MAP::_BLIP_SET_TEXT", "i32,text->", id, name)
        return id
    end
    local own = pins.word(name)
    if own ~= nil then
        pins.live.word(id, name)
        pcall(vise.native.call, "MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, own)
        return id
    end
    local ok, key, why = pcall(pins.api.text, name)
    if ok and type(key) == "number" and key ~= 0 then
        if keys[id] ~= nil then
            pcall(pins.api.release, keys[id])
        end
        keys[id] = key
        pcall(vise.native.call, "MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, key)
    else
        say_once("no names on the map", why or key)
    end
    return id
end

-- The game only removes a pin while the script that made it runs. GameUI tries the others again on every tick;
-- these are the ones that were still there.
local staying: { [number]: boolean } = {}

local function there(id: number): boolean
    local ok, x, y = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", id)
    return ok and type(x) == "number" and (x ~= 0 or y ~= 0)
end

-- This pin shows on the minimap from further away.
function pins.far(id: number)
    local ok, done = pcall(vise.native.call, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, FAR)
    if not ok or done ~= true then
        say_once("pins only show on the minimap up close", done)
    end
end

-- This one never shows on the minimap: it stands for several places. (The game's own way, as VISE's game_ui names it.)
function pins.only_big(id: number)
    local ok, done = pcall(vise.native.call, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, 0xB170E8AF)
    if not ok or done ~= true then
        say_once("a combined marker may show on the minimap", done)
    end
end
function pins.style(list: string, found: boolean): number? -- as the game knows it. Nil: it has no icon of its own
    return styles[name_of(list, found)]
end
-- For the add-on: the picture of a marker that stands for several places, in the list's colour. Nil: this list has none.
local ME = "@leonidacollectibles.luau" -- VISE knows the icons of a script by its file and their name
function pins.merged(list: string, found: boolean): any
    local of = look_of(list, found)
    local name, no = of.name, pins.face(list, found)
    if styles[name] == nil or sprites[name] == nil then
        return nil
    end
    local icon = icon_for(list)
    if not icon or #icon <= OWN then
        return nil
    end
    local look = if found then LOOKS.found else { pin = colours[base_of(list)] or LOOKS.to_find.pin, ink = LOOKS.to_find.ink }
    local function rgb(c: { number }): number
        return c[1] * 65536 + c[2] * 256 + c[3]
    end
    return { style = styles[name], name = #ME .. ":" .. ME .. name, pin = rgb(look.pin), ink = rgb(look.ink), d = string.sub(icon, OWN + 1),
        face = if no ~= 0 then no else nil, one = if no ~= 0 then string.sub(icon, 1, OWN) else nil,
        was = if no ~= 0 then looks[name].frame_color else nil }
end
-- The number of the picture this subcategory has on the open map instead of its style's. 0: it has a style of its own.
function pins.face(list: string, found: boolean): number
    if not has_icon(list) or pins.api.direct() or look_of(list, found).own then
        return 0
    end
    local key = if found then list .. "_found" else list
    if faces[key] == nil then
        faces_n += 1
        faces[key] = faces_n
    end
    return faces[key]
end
-- One for the supply, far outside the map. The add-on gives it entries; its name is blank until the cursor is on it. Nil: the game takes no more.
function pins.park(style: number, x: number, y: number): number?
    local name = nil
    for kind, of in pairs(styles) do
        name = if of == style then kind else name
    end
    if name ~= nil and up[name] == false then -- hidden: the game takes no pin of it
        up[name] = pcall(pins.api.style, name, looks[name])
    end
    local id = if pins.top ~= nil and pins.count() >= pins.top then nil else point(style, x, y, 0)
    if id == nil then
        return nil
    end
    GameUI.made(id)
    pins.changed += 1
    pins.parked += 1
    local own = pins.word(" ")
    if own ~= nil then
        pcall(vise.native.call, "MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, own)
    end
    return id
end
local says = " "
function pins.saying(): string
    return says
end
function pins.say(text: string) -- the one name
    if text ~= says and code_of(" ") ~= nil then
        local ok, got = pcall(pins.api.text_set, code_of(" "), text)
        if ok and got == true then
            says = text
        end
    end
end

-- Loading a save takes all pins away.
function pins.gone(id: number): boolean
    return not there(id)
end

-- Every tick: forget those that are gone, as the game may give their numbers to its own pins.
function pins.tick()
    fresh = false
    for id in pairs(staying) do
        if not there(id) then
            staying[id] = nil
        end
    end
end

-- When the mod goes: removes what is left. True when nothing is; until then, call it under another script.
function pins.sweep(): boolean
    pins.tick()
    for id in pairs(staying) do
        local b = buffer.create(4)
        buffer.writei32(b, 0, id)
        if pcall(vise.native.call, "MAP::REMOVE_BLIP", "buf->", b) and buffer.readi32(b, 0) == 0 then
            staying[id] = nil
        end
    end
    return next(staying) == nil
end

-- Those the game has not taken away yet.
function pins.staying(): number
    local n = 0
    for _ in pairs(staying) do
        n += 1
    end
    return n
end

local function away(id: number)
    pins.changed += 1
    GameUI.remove_blip(id)
    if there(id) then
        staying[id] = true
    end
end
function pins.unpark(id: number)
    pins.parked -= 1
    away(id)
end
function pins.remove(id: number)
    pins.live.drop(id)
    away(id)
    if keys[id] ~= nil then
        pcall(pins.api.release, keys[id])
        keys[id] = nil
    end
end

return pins
