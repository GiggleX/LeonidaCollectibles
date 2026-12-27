-- Which pages the menu shows, and in what order. Added for Leonida Collectibles. A hidden page only leaves the menu:
-- its ticks, map icons and warnings go on. In plain Lua, for tests/test_pages.py.

local pages = { n = 0, cat = { id = "x-pages", name = "Menu Pages", one = "Page", spots = {}, found = 0, total = 0, placed = false, fixed = true, bare = true } }

local ALWAYS = "Settings" -- the way back to all others
local host, all, start = nil, nil, {} -- keep; the menu's own list, sorted here; its first order
local order, off = {}, {}

-- As one text: the names in order, with a "-" in front of those that are hidden.
function pages.text()
    local out = {}
    for i, name in ipairs(order) do
        out[i] = (off[name] and "-" or "") .. name
    end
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
            if (off[name] == true) == (pass == 2) then
                k = k + 1
                all[k] = by[name]
            end
        end
        if pass == 1 then
            pages.n = k
        end
    end
end

function pages.use(list, saved, keep)
    all, host = list, keep
    local known, seen = {}, {}
    for i, p in ipairs(list) do
        start[i], known[p.name] = p.name, true
    end
    for sign, name in string.gmatch(type(saved) == "string" and saved or "", "(%-?)([^\n]+)") do
        if known[name] and not seen[name] then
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
    for i, other in ipairs(order) do
        if other == name then
            if order[i + by] == nil then
                return i
            end
            order[i], order[i + by] = order[i + by], name
            changed()
            return i + by
        end
    end
    return 1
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
    return pages.n .. " of " .. #order
end

function pages.rows(list, icons)
    table.clear(list)
    for i, name in ipairs(order) do
        local hint = name == ALWAYS and "This page always stays, so that you can bring the others back." or off[name] and "Hidden. Its ticks, map icons and warnings go on."
            or "Shown."
        list[i] = { id = "x-page" .. i, name = name, cat = pages.cat, x = 0, y = 0, z = 0, dist = 0, nowhere = true, page = name, icon = icons[name] or "check",
            tag = name == ALWAYS and "Always" or off[name] and "Hidden" or "Shown", state = off[name] and "closed" or "open", note = hint }
    end
end

return pages
