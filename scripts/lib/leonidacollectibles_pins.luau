--!strict
-- The pins of CompletionistVI on the game's map: a circle, the icon of its list (grey when found) and its name.
-- Where the game can't take icons or names of our own, the pin is the game's plain search area.

local GameUI: any = require("leonidacollectibles_gameui")
local ICONS: { [string]: string } = require("leonidacollectibles_icons") :: any

local AREA_STYLE = 0xDE4F6F5C -- the game's own purple search area
local FADED = 0x3E96B5A9 -- the game's own look for a pin: 0.75 of the size, 0.45 of the alpha, nothing else
local FAR = 0xEECD11C8 -- the game's own range for shops: on the minimap up to 300 m away. A search area only shows up to 35 m
local N, SIZE = 48, 64 -- an icon, and the pin around it, in pixels
local AB = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-"
local LOOKS = {
    to_find = { pin = { 255, 121, 210 }, ink = { 30, 20, 50 } },
    found = { pin = { 160, 160, 168 }, ink = { 84, 84, 92 } },
}

local pins = { live = require("leonidacollectibles_live") :: any, names = {}, trouble = nil } -- live: what is on the map, by pin, for the hover cards; names: of the lists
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

-- The picture of a pin: the frame with the icon in it, as RGBA bytes. VISE stops a script that takes too many
-- steps in one tick, so the pixels are turned into colours by gsub, not one at a time.
function pins.picture(icon: string, found: boolean, colour: { number }?): string
    local look: any = if found then LOOKS.found elseif colour ~= nil then { pin = colour, ink = LOOKS.to_find.ink } else LOOKS.to_find
    local inks: { [number]: string } = {}
    for v = 0, 3 do
        local c = {}
        for i = 1, 3 do
            c[i] = math.round(look.pin[i] + (look.ink[i] - look.pin[i]) * v / 3)
        end
        inks[v] = string.char(c[1], c[2], c[3])
    end
    local one, three = {}, {} -- the pixel of a frame's character, the three of an icon's
    for i = 0, #AB - 1 do
        local c = string.sub(AB, i + 1, i + 1)
        one[c] = inks[i % 4] .. string.char(math.min(i // 4, 3) * 85)
        three[c] = inks[i // 16] .. "\255" .. inks[i // 4 % 4] .. "\255" .. inks[i % 4] .. "\255"
    end
    local frame = string.gsub(ICONS.frame, ".", one)
    local inner = string.gsub(icon, ".", three)
    local edge, row, wide = (SIZE - N) // 2, SIZE * 4, N * 4
    local out = { string.sub(frame, 1, edge * row) }
    for y = 0, N - 1 do
        local at = (edge + y) * row
        table.insert(out, string.sub(frame, at + 1, at + edge * 4))
        table.insert(out, string.sub(inner, y * wide + 1, (y + 1) * wide))
        table.insert(out, string.sub(frame, at + edge * 4 + wide + 1, at + row))
    end
    table.insert(out, string.sub(frame, (edge + N) * row + 1))
    return table.concat(out)
end

-- A new icon takes memory for its picture, and VISE only frees memory between ticks (16 MB for a script, which stops
-- when it wants more): one new icon a tick, and only with room to spare.
local FULL = 13312 -- KB: VISE cleans up after the tick from here on
local fresh = false -- an icon was made in this tick
-- VISE has room for 64 pictures and 64 styles on the map. When they run out, every list keeps the icon of what is still to find, and what is
-- found shares one grey check mark from then on. crowded: the pins have to be drawn again for it.
local shared = false
pins.crowded = false
pins.refused, pins.top, pins.changed = false, nil :: number?, 0

local function name_of(list: string, found: boolean): string
    return "leonidacollectibles_" .. (if not found then list elseif shared then "found" else list .. "_found")
end

-- True: there is room again.
local function share_found(why: any): boolean
    if shared or not string.find(tostring(why), "out_of_memory", 1, true) then
        return false
    end
    shared, pins.crowded = true, true
    local n = 0
    for name in pairs(table.clone(sprites)) do
        if string.sub(name, -6) == "_found" then
            pcall(pins.api.remove_style, name)
            pcall(pins.api.remove_sprite, name)
            styles[name], sprites[name], looks[name], up[name] = nil, nil, nil, nil
            n += 1
        end
    end
    table.clear(refused)
    vise.log("leonidacollectibles: no room for more map icons: what is found shares one from now on, " .. n .. " taken away")
    return true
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
    local name = name_of(list, found)
    if styles[name] ~= nil or refused[name] or ICONS[list] == nil then
        return styles[name]
    end
    if pins.api.direct() then -- PS5: it takes no pictures of ours
        say_once("no map icons of our own", "PS5")
        return nil
    end
    refused[name], fresh = true, true
    local colour = if found then LOOKS.found.pin else colours[list] or LOOKS.to_find.pin
    local ok, sprite, why = true, sprites[name], nil
    if sprite == nil then
        ok, sprite, why = pcall(pins.api.sprite, name, { rgba = pins.picture(if found and shared then ICONS.found else ICONS[list], found, colours[list]), width = SIZE, height = SIZE })
    end
    if (not ok or type(sprite) ~= "number") and share_found(why or sprite) then
        return nil
    elseif not ok or type(sprite) ~= "number" then
        say_once("no map icons of our own", why or sprite)
        pins.trouble = "icons"
        return nil
    end
    sprites[name] = sprite
    -- A style shows where its parent does: the search area is in the Story row. Without a parent, only in our own row.
    -- The plate around the icon has the parent's colour, purple, unless the style has one of its own.
    local group = group_of(if found and shared then nil else list)
    local how = { parent = if mode ~= "own" or group == nil then AREA_STYLE else nil, sprite = sprite, sprite_color = 0xFFFFFF,
        frame_color = colour[1] * 65536 + colour[2] * 256 + colour[3], category = group }
    local ok2, style, why2 = pcall(pins.api.style, name, how)
    if (not ok2 or type(style) ~= "number") and share_found(why2 or style) then
        return nil
    end
    if not ok2 or type(style) ~= "number" then
        pins.trouble = "styles"
    end
    if not ok2 or type(style) ~= "number" then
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
    local name = name_of(list, found)
    if styles[name] ~= nil or refused[name] or ICONS[list] == nil or pins.api.direct() then
        return true
    elseif fresh or pins.full() then
        return false
    end
    local was = shared
    style_of(list, found)
    return was == shared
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
    table.clear(styles)
    table.clear(looks)
    table.clear(refused)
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
        local name = "leonidacollectibles_" .. list
        styles[name], sprites[name], refused[name], looks[name] = nil, nil, nil, nil
    end
end

-- Do found pins of this list get a grey icon of their own?
function pins.has_icons(list: string): boolean
    return styles[name_of(list, true)] ~= nil or ICONS[list] ~= nil and pins.trouble == nil and not pins.api.direct() -- made when the first one is found
end

-- Puts a pin on the map. Its id, or nil when the game takes no more.
function pins.add(list: string, name: string, found: boolean, x: number, y: number, z: number, r: number, about: any): number?
    local function point(style: number): number?
        local ok, id = pcall(vise.native.call, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style, x, y, z)
        return if ok and type(id) == "number" and id ~= 0 then id else nil
    end
    local function area(style: number): number?
        local ok, id = pcall(vise.native.call, "MAP::BLIP_ADD_FOR_RADIUS", "u32,v3,f32,b->i32", style, x, y, z, if found then 1 else math.max(r, 1), false)
        return if ok and type(id) == "number" and id ~= 0 then id else nil
    end
    if pins.top ~= nil and pins.live.n >= pins.top then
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
        id = if found or r <= 1 then point(style) else area(style)
    elseif style ~= nil then -- without the search area as its parent it is a plain marker
        id = point(style)
    end
    local many = pins.live.n >= 1000
    if id == nil and not (many and style ~= nil and up[kind] ~= false) then
        id = area(AREA_STYLE)
    end
    if id == nil and many then
        pins.refused, pins.top = true, pins.live.n - 50
        vise.log("leonidacollectibles: the game takes no more markers, at " .. pins.live.n .. " of ours")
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
-- To another place. False: the marker is gone.
function pins.move(id: number, about: any, x: number, y: number, z: number): boolean
    local ok, done = pcall(vise.native.call, "MAP::SET_BLIP_COORDS", "i32,v3->b", id, x, y, z)
    if not ok or done ~= true then
        return false
    end
    pins.live.put(id, about, x, y)
    pins.live.word(id, " ")
    return true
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

function pins.remove(id: number)
    pins.changed += 1
    pins.live.drop(id)
    GameUI.remove_blip(id)
    if there(id) then
        staying[id] = true
    end
    if keys[id] ~= nil then
        pcall(pins.api.release, keys[id])
        keys[id] = nil
    end
end

return pins
