-- The mod's own shortcuts: which there are, and which of them is off because a row further up has the same button.
-- Two rows only clash where both count: inside the menu, on the open map, or (at: nil) with both of them closed.
-- The first row always wins, so the menu can always be opened. LB + RB is never one of them: the game needs it.

local binds = { live = {}, rows = {
    { name = "Open and close the menu", when = "Works at any time", key = "key", pad = "pad" },
    { name = "Go to the nearest one", when = "With the menu closed", key = "near_key", pad = "near_pad" },
    { name = "Hover cards on and off", when = "Keyboard: on the open map. Controller: with it closed", key = "hover_key", pad = "hover_pad", key_at = "map" },
    { name = "Tick what the card shows", when = "On the open map. Hold the controller button for the cards", key = "mark_key", pad = "map_pad", at = "map" },
    { name = "Collectibles on and off", when = "On the open map", key = "icons_key", pad = "icons_pad", at = "map" },
    { name = "Nearest", when = "In the menu", key = "extra_key", pad = "extra_pad", at = "menu" },
    { name = "Mark as found", when = "In the menu. On the lists: start a tour", key = "alt_key", pad = "alt_pad", at = "menu" },
    { name = "List on map", when = "In the menu", key = "map_key", pad = "map_list_pad", at = "menu" },
    { name = "To find / Found / All", when = "In the menu", key = "show_key", pad = "show_pad", at = "menu" },
    { name = "By set, categories and sorting", when = "In the menu", key = "sets_key", pad = "sets_pad", at = "menu", share = true },
    { name = "Next place", when = "In the menu", key = "next_key", pad = "next_pad", at = "menu", share = true },
    { name = "Reveal a mission", when = "In the menu", key = "reveal_key", pad = "reveal_pad", at = "menu", share = true },
    { name = "Show the code", when = "In the menu", key = "code_key", pad = "code_pad", at = "menu" },
    { name = "Teleport", when = "In the menu", key = "teleport_key", pad = "teleport_pad", at = "menu" }, -- the last one: only there while it is on
} }
-- What the menu calls these actions, and their settings.
binds.menu = { extra = { "extra_key", "extra_pad" }, alt = { "alt_key", "alt_pad" }, map = { "map_key", "map_list_pad" }, show = { "show_key", "show_pad" },
    sets = { "sets_key", "sets_pad" }, next = { "next_key", "next_pad" }, reveal = { "reveal_key", "reveal_pad" }, code = { "code_key", "code_pad" },
    teleport = { "teleport_key", "teleport_pad" } }
local set, settings, change = nil, {}, nil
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
    return set ~= nil and set.teleport == true and #binds.rows or #binds.rows - 1
end

-- Do both choices need the same button?
local function same(a, b)
    a, b = a == true and "Y" or a, b == true and "Y" or b
    return a == b or a == "sticks" and (b == "LS" or b == "RS") or b == "sticks" and (a == "LS" or a == "RS")
end
local function clash(one, other, col)
    local a, b = col == "key" and one.key_at or one.at, col == "key" and other.key_at or other.at
    if a == b then
        return not (col == "pad" and one.share and other.share) -- never of use at the same time
    end
    return col == "key" and (a == nil or b == nil) -- a key that opens the menu works everywhere
end

-- The name of the shortcut that has this one's button, or nil.
function binds.taken(id)
    local at = where[id]
    if at == nil or set == nil or set[id] == nil or set[id] == false or set[id] == "off" then
        return nil
    end
    for n = 1, at[1] - 1 do
        local other = binds.rows[n][at[2]]
        if other ~= nil and clash(binds.rows[at[1]], binds.rows[n], at[2]) and set[other] and set[other] ~= "off" and same(set[other], set[id]) and binds.taken(other) == nil then
            return binds.rows[n].name
        end
    end
    return nil
end

-- What counts now: live[id] is the choice, or "off".
function binds.refresh()
    for id in pairs(where) do
        binds.live[id] = binds.taken(id) ~= nil and "off" or set[id]
    end
end

-- with: set, settings (the list of all), change (a setting, by)
function binds.use(with)
    set, change = with.set, with.change
    for _, s in ipairs(with.settings) do
        settings[s.id] = s
    end
    binds.refresh()
end

-- What the cell says, and whether it is off.
function binds.text(id)
    local s = settings[id]
    for _, c in ipairs(s ~= nil and s.choices or {}) do
        if c[1] == set[id] then
            return c[2], set[id] == "off" or set[id] == false
        end
    end
    return "-", true
end
function binds.hint(id)
    return settings[id] ~= nil and settings[id].hint or ""
end
function binds.next(id)
    if settings[id] ~= nil then
        change(settings[id], 1)
    end
end

return binds
