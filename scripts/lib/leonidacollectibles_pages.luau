-- Which pages the menu shows, and in what order. Added for Leonida Collectibles. A hidden page only leaves the menu:
-- its ticks, map icons and warnings go on. In plain Lua, for tests/test_pages.py.

local pages = { n = 0, cat = { id = "x-pages", name = "Menu Pages", one = "Page", spots = {}, found = 0, total = 0, placed = false, fixed = true, bare = true } }

local ALWAYS = "Settings" -- the way back to all others
local LAST = "= Misc is last"
-- What a page is called on the screen, where that differs. The settings keep the names on the left, so that the pages someone
-- has hidden or moved stay the same pages.
local TITLES = {}
local NOW = { Jobs = "Crime" } -- pages that have another name since then

function pages.title(name)
    return TITLES[name] or name
end
local subs = {}
local host, all, start = nil, nil, {} -- keep; the menu's own list, sorted here; its first order
local order, off = {}, {}
pages.story, pages.missables = false, true -- are these shown?
local function gone(name) -- not hidden by the player, but not there either
    return name == "Story & Tasks" and not pages.story or name == "Missables" and not pages.missables
end

-- As one text: the names in order, with a "-" in front of those that are hidden.
function pages.text()
    local out = {}
    for i, name in ipairs(order) do
        out[i] = (off[name] and "-" or "") .. name
    end
    table.insert(out, LAST) -- saved after Misc went down to the settings
    return table.concat(out, "\n")
end

-- The shown ones come first in the menu's list, the hidden ones after them: it can only turn to the first n.
local function apply()
    local by, k = {}, 0
    for _, p in ipairs(all) do
        by[p.name] = p
    end
    for pass = 1, 2 do
        for _, name in ipairs(order) do
            if (off[name] == true or gone(name)) == (pass == 2) then
                k = k + 1
                all[k] = by[name]
            end
        end
        if pass == 1 then
            pages.n = k
        end
    end
    for _, p in ipairs(subs) do -- no tab: a line of the settings leads there
        k = k + 1
        all[k] = p
    end
end

function pages.show_story(on, missables)
    pages.story, pages.missables = on, missables ~= false
    apply()
end

function pages.use(list, saved, keep)
    all, host = list, keep
    local known, seen = {}, {}
    for _, p in ipairs(list) do
        if p.sub then
            table.insert(subs, p)
        else
            table.insert(start, p.name)
            known[p.name] = true
        end
    end
    saved = type(saved) == "string" and saved or ""
    -- Saved before the pages were put together anew: only which ones were hidden still says something.
    local old = false
    for name in string.gmatch(saved, "([^\n]+)") do
        old = old or name == "More" or name == "-More"
    end
    if old then
        for sign, name in string.gmatch(saved, "(%-?)([^\n]+)") do
            name = NOW[name] or name
            if sign == "-" and known[name] and name ~= ALWAYS then
                off[name] = true
            end
        end
        saved = ""
    end
    local moved = string.find(saved, LAST, 1, true) ~= nil
    for sign, name in string.gmatch(saved, "(%-?)([^\n]+)") do
        name = NOW[name] or name
        if name == "Misc" and not moved then -- it had its first place further up: only hidden stays hidden
            off[name] = sign == "-" or nil
        elseif known[name] and not seen[name] then
            seen[name] = true
            table.insert(order, name)
            off[name] = sign == "-" and name ~= ALWAYS or nil
        end
    end
    -- A page that is new since then goes behind the one it follows at first.
    for i, name in ipairs(start) do
        if not seen[name] then
            local at = 1
            for k, other in ipairs(order) do
                if other == start[i - 1] then
                    at = k + 1
                elseif name == "Misc" and other == ALWAYS then
                    at = k
                    break
                end
            end
            table.insert(order, at, name)
            seen[name] = true
        end
    end
    apply()
end

local function changed()
    apply()
    host(pages.text())
end

function pages.toggle(name)
    if name == ALWAYS then
        return false
    end
    off[name] = not off[name] or nil
    changed()
    return true
end

-- by: -1 to the front, 1 to the back.
function pages.move(name, by)
    local shown = {} -- without the one that is not there now
    for _, other in ipairs(order) do
        if not gone(other) then
            table.insert(shown, other)
        end
    end
    local i = table.find(shown, name)
    if i == nil then
        return 1
    elseif shown[i + by] == nil then
        return i
    end
    local a, b = table.find(order, name), table.find(order, shown[i + by])
    order[a], order[b] = order[b], order[a]
    changed()
    return i + by
end

function pages.reset()
    order, off = {}, {}
    for i, name in ipairs(start) do
        order[i] = name
    end
    changed()
end

function pages.is_off(name)
    return off[name] == true
end

function pages.value()
    local all = 0
    for _, name in ipairs(order) do
        all = all + (gone(name) and 0 or 1)
    end
    return pages.n .. " of " .. all
end

function pages.rows(list, icons)
    table.clear(list)
    for _, name in ipairs(order) do
        local i = #list + 1
        local hint = name == ALWAYS and "This page always stays, so that you can bring the others back." or off[name] and "Hidden. Its marking, map icons and warnings go on."
            or "Shown."
        list[i] = not gone(name) and { id = "x-page" .. i, name = pages.title(name), cat = pages.cat, x = 0, y = 0, z = 0, dist = 0, nowhere = true, page = name, icon = icons[name] or "check",
            tag = name == ALWAYS and "Always" or off[name] and "Hidden" or "Shown", state = off[name] and "closed" or "open", note = hint } or nil
    end
end

return pages
