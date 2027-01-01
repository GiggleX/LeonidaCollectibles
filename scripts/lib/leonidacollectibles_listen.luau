-- Any key or button for a shortcut: which there are, what they are called, and the waiting for one to be pressed.
-- Also the player's own file for them, lib/leonidacollectibles_keys.luau. In plain Lua, for tests/test_listen.py.
local listen = { on = nil, trouble = {}, VODKA = { F5 = true, F6 = true, F8 = true, F9 = true, F10 = true, F11 = true } } -- VODKA: the keys the launcher keeps for itself

-- Keyboard: what VISE calls it, and what is on the key if that is another word.
local KEYS, LABEL, KNOWN = {}, {}, {}
for one in string.gmatch("A B C D E F G H I J K L M N O P Q R S T U V W X Y Z 0 1 2 3 4 5 6 7 8 9", "%S+") do
    table.insert(KEYS, one)
end
for n = 1, 24 do
    table.insert(KEYS, "F" .. string.format("%d", n))
end
for name, label in string.gmatch("SPACE=Space LSHIFT=Left_Shift RSHIFT=Right_Shift LCTRL=Left_Ctrl RCTRL=Right_Ctrl LALT=Left_Alt RALT=Right_Alt TAB=Tab CAPSLOCK=Caps_Lock PAUSE=Pause UP=Up DOWN=Down LEFT=Left RIGHT=Right RETURN=Enter BACK=Backspace HOME=Home END=End PAGEUP=Page_Up PAGEDOWN=Page_Down INSERT=Insert MULTIPLY=Num_* ADD=Num_+ SUBTRACT=Num_- DECIMAL=Num_. DIVIDE=Num_/ MOUSE3=Mouse_3 MOUSE4=Mouse_4 MOUSE5=Mouse_5 SEMICOLON=; EQUALS== COMMA=, MINUS=- PERIOD=. SLASH=/ GRAVE=` LBRACKET=[ BACKSLASH=\\ RBRACKET=] APOSTROPHE='", "(%w+)=(%S+)") do
    table.insert(KEYS, name)
    LABEL[name] = string.gsub(label, "_", " ") .. ""
end
for n = 0, 9 do
    local name = "NUMPAD" .. string.format("%d", n)
    table.insert(KEYS, name)
    LABEL[name] = "Num " .. string.format("%d", n)
end
-- How it may be written in the file: without spaces, in capitals.
local function plain(text)
    return string.upper((string.gsub(tostring(text), "[%s_]", "")))
end
for _, name in ipairs(KEYS) do
    KNOWN[name] = name
    if LABEL[name] ~= nil then
        KNOWN[plain(LABEL[name])] = name
    end
end
KNOWN.SHIFT, KNOWN.CTRL, KNOWN.ALT, KNOWN.ENTER = "LSHIFT", "LCTRL", "LALT", "RETURN"
local MENU = { UP = true, DOWN = true, LEFT = true, RIGHT = true, RETURN = true, BACK = true } -- the menu can't do without them

-- Controller. Two at once are written "LT + X": the first is held, the second pressed.
local BUTTONS = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "View", "LS", "RS", "Up", "Down", "Left", "Right" }
local PADS = { View = "BACK", Up = "DPAD_UP", Down = "DPAD_DOWN", Left = "DPAD_LEFT", Right = "DPAD_RIGHT" } -- VISE's names
local ONES = { X = true, Y = true, LT = true, RT = true, View = true, LS = true, RS = true } -- what the menu and the map leave free
local NOT = { flip_pad = { LT = true, RT = true }, card_code_pad = { LT = true, RT = true } } -- the open map zooms with them, and its left bar has the D-pad
local SAME = { down = "RS + Down", up = "RS + Up", left = "RS + Left", right = "RS + Right", sticks = "LS + RS" } -- as saved by the versions before
local ALIAS = { R3 = "RS", L3 = "LS", BACK = "View", SHARE = "View", SELECT = "View", CREATE = "View", L2 = "LT", R2 = "RT", L1 = "LB", R1 = "RB", SQUARE = "X", TRIANGLE = "Y", CROSS = "A", CIRCLE = "B" }
for _, name in ipairs(BUTTONS) do
    ALIAS[string.upper(name)] = name
end
for _, way in ipairs({ "Up", "Down", "Left", "Right" }) do
    ALIAS["DPAD" .. string.upper(way)], ALIAS["D-PAD" .. string.upper(way)] = way, way
end
function listen.button(name) -- for vise.input.pad_is_down
    return PADS[name] or name
end

local KIND = { pad = "two", near_pad = "two", hover_pad = "two", icons_pad = "both" } -- the others: one button
local function kind(id)
    return string.find(id, "_?pad$") ~= nil and (KIND[id] or "one") or "key"
end
-- The buttons of a choice, the first one first.
function listen.parts(value)
    local out = {}
    if value == true then
        return { "Y" }
    elseif type(value) ~= "string" or value == "off" then
        return out
    end
    for one in string.gmatch(SAME[value] or value, "[^%s+]+") do
        table.insert(out, one)
    end
    return out
end

local split = {} -- of each choice only once: this is asked for every pair of shortcuts
local function parts_of(value)
    local out = split[value]
    if out == nil then
        out = listen.parts(value)
        split[value] = out
    end
    return out
end

local function pair(a, b)
    for id, two in pairs(SAME) do
        if two == a .. " + " .. b then
            return id
        end
    end
    if a == "RS" and b == "LS" then
        return "sticks"
    end
    return a .. " + " .. b
end
-- The setting for buttons that were pressed or written. nil and why, if they can't be it.
local function buttons(id, list)
    local how = kind(id)
    if #list == 1 and how ~= "two" then
        if not ONES[list[1]] or NOT[id] ~= nil and NOT[id][list[1]] then
            return nil, "The menu and the map need that button themselves. Pick another one."
        end
        return id == "map_pad" and list[1] == "Y" and true or list[1]
    elseif #list == 2 and how ~= "one" and list[1] ~= list[2] then
        if (list[1] == "LB" or list[1] == "RB") and (list[2] == "LB" or list[2] == "RB") then
            return nil, "The game needs LB + RB itself. Pick something else."
        end
        return pair(list[1], list[2])
    end
    return nil, how == "one" and "Only one button here." or "Hold one button and press a second one."
end
local function key(id, name, menu)
    if name == "F4" then
        return nil, "VISE needs F4 itself. Pick another one."
    elseif listen.VODKA[name] then
        return nil, "VODKA uses that key itself. Pick another one."
    elseif MENU[name] and (menu or id == "key") then
        return nil, "The menu needs that key itself. Pick another one."
    end
    return name
end
-- What is written in the file, or was saved: the setting it means, or nil and why not. menu: an action of the menu.
function listen.read(id, value, menu)
    if value == false or type(value) == "string" and plain(value) == "OFF" then
        if id == "key" or id == "pad" then
            return nil, "The menu needs a way to open it."
        end
        return id ~= "map_pad" and "off"
    elseif value == true and id == "map_pad" then
        return true
    elseif type(value) ~= "string" then
        return nil, "?"
    elseif kind(id) == "key" then
        local name = KNOWN[plain(value)]
        if name == nil then
            return nil, "?"
        end
        return key(id, name, menu)
    elseif SAME[value] ~= nil then
        return kind(id) ~= "one" and value or nil, "?"
    end
    local list = {}
    for one in string.gmatch(string.gsub(plain(value), "PLUS", "+") .. "", "[^+]+") do
        if ALIAS[one] == nil then
            return nil, "?"
        end
        table.insert(list, ALIAS[one])
    end
    return buttons(id, list)
end

-- What a setting is called. Two buttons keep the names the choices always had.
local labels = {} -- a map card asks on every frame
function listen.label(id, value)
    if value == "off" or value == false or value == nil then
        return "Off"
    elseif kind(id) == "key" then
        return LABEL[value] or value
    end
    if labels[value] ~= nil then
        return labels[value]
    end
    local list = listen.parts(value)
    if #list == 2 then
        for n, one in ipairs(list) do
            list[n] = one == "RS" and "R3" or one == "LS" and "L3" or one
        end
    end
    labels[value] = table.concat(list, " + ")
    return labels[value]
end
-- Would this key write something while the search is typed in?
function listen.types(name)
    return #name == 1 or name == "SPACE" or LABEL[name] ~= nil and (#LABEL[name] == 1 or string.sub(LABEL[name], 1, 4) == "Num ")
end
-- Do two settings of the controller get in each other's way? One button does with a pair it is in.
function listen.same(a, b)
    if a == b then
        return true
    end
    local one, two = parts_of(a), parts_of(b)
    local both = 0
    for _, x in ipairs(one) do
        for _, y in ipairs(two) do
            both = both + (x == y and 1 or 0)
        end
    end
    return both > 0 and both >= math.min(#one, #two)
end

-- Waiting ------------------------------------------------------------------------------------
-- with: key(name) and pad(name) are down?, pick(id, value), say(text), L, F
local with = nil
local WAIT, AGAIN = 10, 10 -- seconds
function listen.use(w)
    with = w
end
function listen.start(id, menu)
    listen.on = { id = id, menu = menu, how = kind(id), free = false, age = 0, down = {} }
end
function listen.stop()
    listen.on = nil
end
local function stay(text)
    listen.stop()
    with.say(text)
end
-- What the cell says meanwhile, and what is told about it.
function listen.prompt()
    local o = listen.on
    if o.again ~= nil then
        return with.F("Again: %s", o.name)
    end
    return with.L(o.how == "key" and "Press a key" or o.how == "two" and "Hold, then press" or "Press a button")
end
function listen.hint()
    local o = listen.on
    if o.again ~= nil then
        return with.F("Press %s once more to use it from now on. If nothing happens, the old one stays.", o.name)
    elseif o.id == "key" or o.id == "pad" then
        return with.L("Backspace or B: leave it as it is.")
    end
    return with.L("Backspace or B: leave it as it is. Delete, or LB alone: off.")
end

local function done(o)
    local value, why
    if o.how == "key" then
        value, why = key(o.id, o.down[1], o.menu)
    else
        value, why = buttons(o.id, o.down)
    end
    o.down, o.free, o.age = {}, false, 0
    if value == nil then
        with.say(with.L(why))
        return
    end
    if o.again ~= nil then
        if listen.same(o.again, value) or o.again == value then
            listen.stop()
            with.pick(o.id, o.again)
        else
            stay(with.L("That was another one. The old one stays."))
        end
    elseif o.id == "key" or o.id == "pad" then -- nobody locks themselves out
        o.again, o.name = value, with.name(o.id, value)
    else
        listen.stop()
        with.pick(o.id, value)
    end
end

function listen.tick(dt)
    local o = listen.on
    if o == nil then
        return
    end
    o.age = o.age + dt
    local now, off, leave = {}, with.key("DELETE"), with.key("BACK")
    if o.how == "key" then
        for _, name in ipairs(KEYS) do
            if name ~= "BACK" and with.key(name) then
                table.insert(now, name)
            end
        end
        leave = leave or with.pad("B")
    else
        for _, name in ipairs(BUTTONS) do
            if with.pad(name) then
                table.insert(now, name)
            end
        end
        leave = leave or now[1] == "B" and #o.down == 0
    end
    if not o.free then -- what opened this, or the last one, has to be let go first
        o.free = #now == 0 and not off and not leave
    elseif leave then
        stay(with.L("Nothing was changed."))
    elseif off then
        if o.id == "key" or o.id == "pad" then
            stay(with.L("Nothing was changed."))
        else
            listen.stop()
            with.pick(o.id, o.id ~= "map_pad" and "off")
        end
    elseif #now > 0 then
        o.age = 0
        for _, name in ipairs(now) do
            local new = #o.down < (o.how == "key" and 1 or 2)
            for _, old in ipairs(o.down) do
                new = new and old ~= name
            end
            if new then
                table.insert(o.down, name)
            end
        end
    elseif #o.down > 0 then
        if o.how ~= "key" and #o.down == 1 and o.down[1] == "LB" and o.id ~= "pad" then
            listen.stop()
            with.pick(o.id, o.id ~= "map_pad" and "off")
        else
            done(o)
        end
    elseif o.age > (o.again ~= nil and AGAIN or WAIT) then
        stay(with.L(o.again ~= nil and "It was not pressed again. The old one stays." or "Nothing was changed."))
    end
end

-- The player's own file ----------------------------------------------------------------------
-- It can't be written by the mod. So the newer change counts: a line of the file only when it is not what it said last time,
-- else what was picked in the menu. names: setting by its name in the file. seen: what the file said last time.
-- Returns what changes, and what it says now.
function listen.file(ok, file, names, seen, menu)
    local out, now = {}, {}
    listen.trouble = {}
    if not ok or type(file) ~= "table" then
        local at = type(file) == "string" and string.match(file, "leonidacollectibles_keys[^:]*:(%d+)") or nil
        if ok or at ~= nil then -- else there is none, which is fine
            table.insert(listen.trouble, at ~= nil and "line " .. at or "return { ... }")
            return out, seen or now
        end
        return out, now
    end
    for name, value in pairs(file) do
        local id = names[name]
        local got = nil
        if id ~= nil then
            got = listen.read(id, value, menu(id))
        end
        if got == nil then
            table.insert(listen.trouble, tostring(name) .. " = " .. (type(value) == "string" and "\"" .. value .. "\"" .. (listen.VODKA[plain(value)] and " (VODKA)" or "") or tostring(value)))
        else
            now[id] = got
            if seen == nil or seen[id] ~= got then
                out[id] = got
            end
        end
    end
    table.sort(listen.trouble)
    return out, now
end

return listen
