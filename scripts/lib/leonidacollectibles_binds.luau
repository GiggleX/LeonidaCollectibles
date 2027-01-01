-- The mod's own shortcuts: which there are, and which of them is off because a row further up has the same button.
-- Two rows only clash where both count: inside the menu, on the open map, or (at: nil) with both of them closed.
-- head: the part of the page it stands in; note: what else to know.
-- The first row always wins, so the menu can always be opened. LB + RB is never one of them: the game needs it.

local listen = require("leonidacollectibles_listen")
local binds = { live = {}, listen = listen, rows = {
    { name = "Open and close the menu", head = 1, file = "open_menu", key = "key", pad = "pad" },
    { name = "Go to the nearest one", head = 2, file = "nearest", key = "near_key", pad = "near_pad" },
    { name = "Marker cards on and off", head = 3, note = "Controller: with the map closed", file = "cards", key = "hover_key", pad = "hover_pad", key_at = "map" },
    { name = "Mark what the card shows", head = 3, note = "Controller: hold for the marker cards", file = "tick", key = "mark_key", pad = "map_pad", at = "map" },
    { name = "Markers on and off", head = 3, file = "collectibles", key = "icons_key", pad = "icons_pad", at = "map" },
    { name = "Next entry on a combined marker", head = 3, note = "Controller: a short press", file = "next_shared", key = "flip_key", pad = "flip_pad", at = "map", short = true },
    { name = "Show the code on the card", head = 3, note = "Controller: a short press", file = "card_code", key = "card_code_key", pad = "card_code_pad", at = "map", short = true },
    { name = "Nearest", head = 4, file = "menu_nearest", key = "extra_key", pad = "extra_pad", at = "menu", share = "code" },
    { name = "Sort entries", head = 4, file = "menu_sort", key = "sort_key", pad = "sort_pad", at = "menu" },
    { name = "Mark as collected", head = 4, note = "On subcategories: start a tour", file = "menu_mark", key = "alt_key", pad = "alt_pad", at = "menu" },
    { name = "Show on map", head = 4, file = "menu_list_on_map", key = "map_key", pad = "map_list_pad", at = "menu" },
    { name = "To collect / Collected / All", head = 4, file = "menu_filter", key = "show_key", pad = "show_pad", at = "menu" },
    { name = "Groups on and off", head = 4, file = "menu_sets", key = "sets_key", pad = "sets_pad", at = "menu", share = "sets" },
    { name = "Reveal a mission", head = 4, file = "menu_reveal", key = "reveal_key", pad = "reveal_pad", at = "menu", share = "sets" },
    { name = "Show the code", head = 4, file = "menu_code", key = "code_key", pad = "code_pad", at = "menu", share = "code" },
    { name = "Copy the guide's link", head = 4, note = "Needs the mod's add-on", file = "menu_copy", key = "copy_key", pad = "copy_pad", at = "menu", share = "sets" },
    { name = "Category to the left", head = 4, note = "Controller: always LB", file = "menu_left", key = "left_key", at = "menu" },
    { name = "Category to the right", head = 4, note = "Controller: always RB", file = "menu_right", key = "right_key", at = "menu" },
    { name = "Teleport to what the card shows", head = 3, note = "Controller: hold it. It asks once more", file = "teleport", key = "tele_key", pad = "tele_pad", at = "map", long = true },
    { name = "Teleport", head = 4, file = "menu_teleport", key = "teleport_key", pad = "teleport_pad", at = "menu" }, -- the last two: only there while it is on
} }
-- What the menu calls these actions, and their settings.
binds.menu = { extra = { "extra_key", "extra_pad" }, sort = { "sort_key", "sort_pad" }, alt = { "alt_key", "alt_pad" }, map = { "map_key", "map_list_pad" }, show = { "show_key", "show_pad" },
    sets = { "sets_key", "sets_pad" }, reveal = { "reveal_key", "reveal_pad" }, code = { "code_key", "code_pad" }, copy = { "copy_key", "copy_pad" },
    teleport = { "teleport_key", "teleport_pad" }, tab_left = { "left_key" }, tab_right = { "right_key" } }
-- The settings of the keys in the menu, behind the others of the keybinds: name, key and button at the start.
local KEYS = { extra = { "Nearest", "F", "LS" }, sort = { "Sort entries", "Y", "Y" }, alt = { "Mark as collected", "SPACE", "X" }, map = { "Show on map", "M", "LT" }, show = { "To collect / Collected / All", "V", "View" },
    sets = { "Groups on and off", "G", "RS" }, reveal = { "Reveal a mission", "R", "RS" }, code = { "Show the code", "C", "LS" }, copy = { "Copy the guide's link", "L", "RS" },
    teleport = { "Teleport", "T", "RT" }, tab_left = { "Category to the left", "Q" }, tab_right = { "Category to the right", "E" } }
local function choices(all)
    local out = {}
    for name in string.gmatch(all, "%S+") do
        table.insert(out, { name, name == "SPACE" and "Space" or name })
    end
    table.insert(out, { "off", "Off" })
    return out
end
function binds.add(list)
    local at = 0
    for i, s in ipairs(list) do
        at = s.id == "icons_pad" and i or at
    end
    local keys, buttons = choices("F SPACE G M V N R C T X Z B K L Q E Y"), choices("X Y LT RT View LS RS")
    for _, action in ipairs({ "extra", "sort", "alt", "map", "show", "sets", "reveal", "code", "copy", "tab_left", "tab_right", "teleport" }) do
        local k, ids = KEYS[action], binds.menu[action]
        local spoils = action == "teleport" or nil
        table.insert(list, at + 1, { id = ids[1], name = k[1], start = k[2], hint = "The key for this in the menu.", choices = keys, spoils = spoils })
        at = at + 1
        if ids[2] ~= nil then
            table.insert(list, at + 1, { id = ids[2], name = k[1], start = k[3], hint = "The controller button for this in the menu.", choices = buttons, spoils = spoils })
            at = at + 1
        end
    end
    local flip = "On the map: when the marker under the cursor is a combined marker, its card goes on to the next entry."
    table.insert(list, at + 1, { id = "flip_key", name = "Next Entry on the Map: Key", start = "N", hint = flip, choices = keys })
    table.insert(list, at + 2, { id = "flip_pad", name = "Next Entry on the Map: Controller", start = "X", hint = flip, choices = choices("X Y View LS RS") })
    at = at + 2
    local code = "On the map: shows the code of a safe on its marker card, and hides it again."
    table.insert(list, at + 1, { id = "card_code_key", name = "Show the Code on the Map: Key", start = "C", hint = code, choices = keys })
    table.insert(list, at + 2, { id = "card_code_pad", name = "Show the Code on the Map: Controller", start = "LS", hint = code, choices = choices("X Y View LS RS") })
    at = at + 2
    local hint = "On the map: takes you to what the card shows, once you close the map. It asks once more. On the controller, hold the button."
    table.insert(list, at + 1, { id = "tele_key", name = "Teleport on the Map: Key", start = "T", hint = hint, choices = keys, spoils = true })
    table.insert(list, at + 2, { id = "tele_pad", name = "Teleport on the Map: Controller", start = "X", hint = hint, choices = buttons, spoils = true })
end
local set, settings, change, pick = nil, {}, nil, nil
local where = {} -- by setting: its row and column
for n, row in ipairs(binds.rows) do
    where[row.key] = { n, "key" }
    if row.pad ~= nil then
        where[row.pad] = { n, "pad" }
    end
end

function binds.own(id)
    return where[id] ~= nil
end

function binds.count()
    return set ~= nil and set.teleport == true and #binds.rows or #binds.rows - 2
end

local function clash(one, other, col)
    local a, b = col == "key" and one.key_at or one.at, col == "key" and other.key_at or other.at
    if a == b then
        return not (col == "pad" and one.share ~= nil and one.share == other.share) -- never of use at the same time: an entry with a code has no Nearest then
    end
    return col == "key" and (a == nil or b == nil) -- a key that opens the menu works everywhere
end

-- It counts when it is let go, and not if a second button came with it: LS does not get in the way of LS + RS.
local function apart(row, id, other)
    return row.short == true and #listen.parts(set[id]) == 1 and #listen.parts(set[other]) > 1
end

-- A short press for one and a long one for the other: the same button does for both.
local function by_length(one, other)
    return one.short == true and other.long == true or one.long == true and other.short == true
end

local TELEPORT = { tele_key = true, tele_pad = true, teleport_key = true, teleport_pad = true } -- they count while it is on
-- The name of the shortcut that has this one's button, or nil.
-- known: the answers so far, as one shortcut's answer may need those of all before it.
function binds.taken(id, known)
    known = known or {}
    if known[id] ~= nil then
        return known[id] or nil
    end
    known[id] = false
    local at = where[id]
    if at == nil or set == nil or set[id] == nil or set[id] == false or set[id] == "off" then
        return nil
    end
    for n = 1, at[1] - 1 do
        local other = binds.rows[n][at[2]]
        if other ~= nil and clash(binds.rows[at[1]], binds.rows[n], at[2]) and set[other] and set[other] ~= "off" and (set.teleport == true or not TELEPORT[other])
            and (at[2] == "key" and set[other] == set[id] or at[2] == "pad" and listen.same(set[other], set[id]) and not apart(binds.rows[at[1]], id, other) and not by_length(binds.rows[at[1]], binds.rows[n])) and binds.taken(other, known) == nil then
            known[id] = binds.rows[n].name
            return binds.rows[n].name
        end
    end
    return nil
end

-- On the open map the game uses the controller too. These were tried there; of the others some move the map, and some can't be read.
binds.SURE = { "X", "Y", "LS", "RS" }
local TRIED = { X = true, Y = true, LS = true, RS = true, View = true }
function binds.unsure(id) -- the button of this shortcut that may not work there, or nil
    local at = where[id]
    if at == nil or at[2] ~= "pad" or binds.rows[at[1]].at ~= "map" or set == nil then
        return nil
    end
    for _, one in ipairs(listen.parts(set[id])) do
        if not TRIED[one] then
            return one
        end
    end
    return nil
end

-- What counts now: live[id] is the choice, or "off".
binds.by = {} -- the shortcut in the way of this one, if any
function binds.refresh()
    local known = {}
    for id in pairs(where) do
        binds.by[id] = binds.taken(id, known)
        binds.live[id] = binds.by[id] ~= nil and "off" or set[id]
    end
end

-- The next place on the map came later than the others: whoever had put something else on X before would have no button for it. So at the start it
-- takes the teleport's button then, which is held, or the first free one.
function binds.make_room()
    local s = settings.flip_pad
    if s == nil or set.flip_pad ~= s.start or binds.taken("flip_pad") == nil then
        return
    end
    for _, name in ipairs({ set.tele_pad or "Y", "Y", "View", "LS", "RS" }) do
        for _, c in ipairs(s.choices) do
            if c[1] == name and name ~= "off" then
                set.flip_pad = name
                if binds.taken("flip_pad") == nil then
                    return
                end
            end
        end
    end
    set.flip_pad = s.start
end
-- Settings from before the button for sorting: it is Y now, where Nearest was. Nearest goes to LS or a free one, and what the player has put on Y stays there.
function binds.make_sort(own)
    local function free(id, value)
        for n = 1, #binds.rows - (own.teleport == true and 0 or 1) do
            local row = binds.rows[n]
            local col = where[id][2]
            if row.at == "menu" and row[col] ~= id and own[row[col]] == value and not (col == "pad" and row.share ~= nil and row.share == binds.rows[where[id][1]].share) then
                return false
            end
        end
        return true
    end
    if own.extra_pad == "Y" then
        own.extra_pad = "off"
        for _, name in ipairs({ "LS", "RS", "View", "X", "LT" }) do
            if own.extra_pad == "off" and free("extra_pad", name) then
                own.extra_pad = name
            end
        end
    end
    for id, start in pairs({ sort_key = "Y", sort_pad = "Y" }) do
        own[id] = free(id, start) and start or "off"
    end
end
-- with: set, settings (the list of all), change (a setting, by)
function binds.use(with)
    set, change, pick = with.set, with.change, with.pick
    if with.keys ~= nil then
        with.keys.pick = with.pick
        listen.use(with.keys)
    end
    for _, s in ipairs(with.settings) do
        settings[s.id] = s
    end
    binds.make_room()
    binds.refresh()
end

-- What the cell says, and whether it is off.
function binds.text(id)
    local s = settings[id]
    if listen.on ~= nil and listen.on.id == id then
        return listen.prompt(), true
    end
    for _, c in ipairs(s ~= nil and s.choices or {}) do
        if c[1] == set[id] then
            return c[2], set[id] == "off" or set[id] == false
        end
    end
    if set[id] ~= nil then -- one of the player's own
        return listen.label(id, set[id]), false
    end
    return "-", true
end
function binds.hint(id)
    if listen.on ~= nil and listen.on.id == id then
        return listen.hint()
    end
    return settings[id] ~= nil and settings[id].hint or ""
end
-- The next press of any key (or button) is the new one. Without that: the next choice.
function binds.listen_to(id)
    if settings[id] == nil then
        return
    elseif pick == nil then
        change(settings[id], 1)
    else
        listen.start(id, binds.in_menu(id))
    end
end
function binds.in_menu(id)
    return where[id] ~= nil and binds.rows[where[id][1]].at == "menu"
end
-- The settings by their names in the player's file.
function binds.names()
    local out = {}
    for _, row in ipairs(binds.rows) do
        out[row.file] = row.key
        if row.pad ~= nil then
            out[row.file .. "_button"] = row.pad
        end
    end
    return out
end

return binds
