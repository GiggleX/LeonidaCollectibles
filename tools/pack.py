"""For build_mod.py: the 4,300 entries in less memory. An entry is { id, where its place is, distance, name } and only the fields it needs.
The places of a list are in one buffer, cat.at: x, y and z in 12 bytes, not 48. An entry without a name of its own has none ("Flamingo 17"
is put together when it is read). One code is kept as it is, without a table around it, and the places of an animal are a buffer too
(lib/leonidacollectibles_pack.luau). VISE gives scripts Luau's buffers, but not its vectors."""

import re

def main_script(main, once):
    for a, b in (
        ('local ROW: any = parts.ROW or { id = 1, x = 2, y = 3, z = 4, name = 5, dist = 6 }', 'local ROW: any = parts.ROW or { id = 1, dist = 3, name = 4 } -- 2: where its place starts in cat.at\n    local AXIS: any = { x = 0, y = 4, z = 8 }\n    local places = buffer.create(#c.spots * 12); (cat :: any).at = places'),
        ('''            local i = ROW[field]
            if i ~= nil then
                return rawget(spot, i)
            end
''', '''            local axis = AXIS[field]
            if axis ~= nil then
                return buffer.readf32(places, spot[2] + axis)
            elseif field == "name" then -- most have one of their own
                return spot[4] or one .. " " .. spot[2] // 12 + 1
            end
            local i = ROW[field]
            if i ~= nil then
                return rawget(spot, i)
            end
'''),
        ('''            rawset(spot, ROW[field] or field, value)
''', '''            local axis = AXIS[field]
            if axis ~= nil then
                buffer.writef32(places, spot[2] + axis, value)
                return
            end
            rawset(spot, ROW[field] or field, value)
'''),
        ('''        local spot: Spot = setmetatable({ s[1], if a then a[1] elseif short then 0 else s[2], if a then a[2] elseif short then 0 else s[3],
            if a then a[3] elseif short then 0 else s[4], parts.linked''', '''        local from = i * 12 - 12
        if a ~= nil or not short then
            buffer.writef32(places, from, if a then a[1] else s[2])
            buffer.writef32(places, from + 4, if a then a[2] else s[3])
            buffer.writef32(places, from + 8, if a then a[3] else s[4])
        end
        local named: string? = parts.linked'''),
        (' or (one .. " " .. i), 0 }, its_cat) :: any', '\n        local spot: Spot = setmetatable(if named ~= nil then { s[1], from, 0, named } else { s[1], from, 0 }, its_cat) :: any'),
        ('if a ~= nil then own.areas = a end', 'if a ~= nil then own.areas = parts.pack.areas(a) end'),
        ('if s.keys ~= nil then own.names = s.keys end', 'if s.keys ~= nil then own.names = parts.pack.keys(s.keys) end'),
        ('''        local best, at = math.huge, 1
        for i = 1, #a, 4 do
            local d = math.sqrt((a[i] - px) ^ 2 + (a[i + 1] - py) ^ 2) - a[i + 3]
''', '''        local best, at = math.huge, 0
        for i = 0, buffer.len(a :: any) - 1, 8 do
            local d = math.sqrt((buffer.readi16(a, i) - px) ^ 2 + (buffer.readi16(a, i + 2) - py) ^ 2) - buffer.readi16(a, i + 6)
'''),
        ('s.x, s.y, s.z = a[at], a[at + 1], a[at + 2]', 's.x, s.y, s.z = buffer.readi16(a, at), buffer.readi16(a, at + 2), buffer.readi16(a, at + 4)'),
        ('for _, name in ipairs(s.names or {}) do', 'for _, name in ipairs(parts.pack.each(s.names)) do'),
        ('own.names ~= nil and #own.names > 0 or', 'own.names ~= nil or'),
        ('local c = s.names ~= nil and s.names[1]', 'local c = parts.pack.each(s.names)[1]'),
        ('local a = s.areas :: { number }', 'local a = unpacked[i] or parts.pack.list(s.areas)\n            unpacked[i] = a'),
        ('local i = if parts.in_place then shade_index(key) or 1 else nil\n', 'local i = if parts.in_place then shade_index(key) or 1 else nil\n    at = parts.pack.list(at)\n'),
    ): main = once(main, a, b)
    a = '(row[2] or s.x) - px, (row[3] or s.y) - py'; assert main.count(a) == 2   # these go through every entry
    main = main.replace(a, '(if places then buffer.readf32(places, row[2]) else s.x) - px, (if places then buffer.readf32(places, row[2] + 4) else s.y) - py')
    at = [m.start() for m in re.finditer(re.escape('local row: any = s\n'), main)]; assert len(at) == 2
    for x in reversed(at):
        y = main.rindex('for _, s in ipairs(cat.spots) do', 0, x); line = main.rindex('\n', 0, y) + 1; assert x - y < 90
        main = main[:line] + main[line:y] + 'local places: any = cat.at\n' + main[line:]
    main = once(main, 'whole = require("leonidacollectibles_whole"),', 'whole = require("leonidacollectibles_whole"), pack = require("leonidacollectibles_pack"),')
    a = '(s[6] or s.dist) // 100'; assert main.count(a) == 2; return main.replace(a, '(s[3] or s.dist) // 100')
