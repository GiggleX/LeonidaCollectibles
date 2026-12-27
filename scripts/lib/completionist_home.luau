--!nonstrict
-- The first page of the wide menu: how far everything is, how far each tab is and which lists are almost done.
-- Added for Leonida Collectibles. In plain Lua, for tests/test_wide.py.
local home = { col = 1, row = 1 }
local host = nil
local columns = { {}, {}, {} }

function home.use(with)
    host = with
end

-- The unfinished lists, the closest to done first.
local function almost(which)
    local out = {}
    for _, page in ipairs(host.PAGES) do
        if page.tab then
            for _, l in ipairs(page.lines) do
                local c = l[which]
                if c ~= nil and c.known and c.part < 0.9999 and (which == "green" or l.sum == nil) then -- its kinds have lines of their own
                    table.insert(out, { page = page, line = l, part = c.part, nth = #out })
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.part ~= b.part then
            return a.part > b.part
        end
        return a.nth < b.nth
    end)
    for i = #out, 6, -1 do
        out[i] = nil
    end
    return out
end

function home.look()
    local tabs = {}
    for _, page in ipairs(host.PAGES) do
        if page.tab and #page.lines > 0 then
            local green, gold = host.parts(page)
            table.insert(tabs, { page = page, green = green, gold = gold })
        end
    end
    columns = { tabs, almost("green"), almost("gold") }
    if columns[home.col][home.row] == nil then
        home.row = math.max(1, #columns[home.col])
        if #columns[home.col] == 0 then
            home.col, home.row = 1, 1
        end
    end
    return columns
end

function home.move(way)
    if way == "up" or way == "down" then
        local n = #columns[home.col]
        home.row = n > 0 and (home.row - 1 + (way == "down" and 1 or -1)) % n + 1 or 1
        return
    end
    local by = way == "right" and 1 or -1
    local to = home.col + by
    while columns[to] ~= nil and #columns[to] == 0 do
        to = to + by
    end
    if columns[to] ~= nil then
        home.col, home.row = to, math.min(home.row, #columns[to])
    end
end

function home.picked()
    return columns[home.col][home.row]
end

return home
