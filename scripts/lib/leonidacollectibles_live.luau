--!nonstrict
-- What is on the map now, for the hover cards. There can be 2,000 icons, so each one takes little: its number, its place, what it
-- stands for and the name the map shows for it, each in a row of its own. A table for every icon took 200 bytes more.
local NAMES: any = require("leonidacollectibles_mapnames")
local live = { n = 0, xy = buffer.create(64 * 8) }
local words = buffer.create(64 * 2) -- the number of its name in NAMES, or 0
local ids: { number }, what: { any } = {}, {} -- what: the entry, or { plain = true, spot, cat, name, circle = of which entry's circles } where that says something else

local picked: any, picked_id, picked_what = nil, nil, nil

function live.put(id: number, of: any, x: number, y: number)
    local i = table.find(ids, id)
    if i == nil then
        i = live.n + 1
        live.n = i
        if i * 8 > buffer.len(live.xy) then
            local more = buffer.create(buffer.len(live.xy) * 2)
            buffer.copy(more, 0, live.xy)
            live.xy = more
            more = buffer.create(buffer.len(words) * 2)
            buffer.copy(more, 0, words)
            words = more
        end
    end
    ids[i], what[i] = id, of
    buffer.writeu16(words, i * 2 - 2, 0)
    buffer.writef32(live.xy, i * 8 - 8, x)
    buffer.writef32(live.xy, i * 8 - 4, y)
end

-- The name on the map that can be taken away while a card shows.
function live.word(id: number, name: string)
    local i = if ids[live.n] == id then live.n else table.find(ids, id)
    if i ~= nil then
        buffer.writeu16(words, i * 2 - 2, NAMES.number(name))
    end
end

function live.drop(id: number)
    local i, n = table.find(ids, id), live.n
    if i == nil then
        return
    end
    ids[i], what[i] = ids[n], what[n] -- the last one takes its row
    buffer.copy(live.xy, i * 8 - 8, live.xy, n * 8 - 8, 8)
    buffer.copy(words, i * 2 - 2, words, n * 2 - 2, 2)
    ids[n], what[n] = nil, nil
    live.n = n - 1
end

-- The list and the name of the icon in a row.
function live.who(i: number): (any, string)
    return what[i].cat, what[i].name
end

-- All about one icon. The same table as long as it is the same icon.
function live.at(id: number): any
    local i = table.find(ids, id)
    if i == nil then
        return nil
    end
    local of = what[i]
    if picked_id ~= id or picked_what ~= of then
        picked_id, picked_what = id, of
        picked = { id = id, spot = if of.plain then of.spot else of, cat = of.cat, name = of.name, circle = of.circle,
            x = buffer.readf32(live.xy, i * 8 - 8), y = buffer.readf32(live.xy, i * 8 - 4) }
    end
    picked.words = NAMES.of(buffer.readu16(words, i * 2 - 2))
    return picked
end

-- The name the map shows for the icon in a row. Nil: none that can be taken away.
function live.name(i: number): string?
    return NAMES.of(buffer.readu16(words, i * 2 - 2))
end

function live.id(i: number): number
    return ids[i]
end

-- For the tests: every number.
function live.all(): { number }
    return table.clone(ids)
end

return live
