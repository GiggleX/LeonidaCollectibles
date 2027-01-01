--!nonstrict
-- Spots that are one and the same thing: the same watch at several places, or posters of which one is enough, or a book. Made by tools/build_linked.py.
-- One found, all found; counted once. Names of the watches: game text, from Save Garage by NotHGM (GPL-3.0); playlists: Open GTA 6 Map (CC BY 4.0).
local linked = {
    codes = {
        ["watch--8354--327"] = 0x552974c7,
        ["watch--1563-600"] = 0x5866552d,
        ["watch-2111-1397"] = 0x567a773d,
        ["watch--1714--2156"] = 0x02a4a9ab,
        ["watch-1911--1646"] = 0x567a773d,
        ["watch--6657--246"] = 0x7937bce7,
        ["watch-652-1151"] = 0xe82f9aa9,
        ["watch--2340--804"] = 0x42fbd06c,
        ["watch--7362-287"] = 0xf7d839fa,
        ["watch--12-3513"] = 0x20600b35,
        ["watch-879-2394"] = 0x3292af9a,
        ["watch--2591-4100"] = 0x44bcd3c2,
        ["watch--6632-67"] = 0x44bcd3c2,
        ["watch--1937--5433"] = 0x44bcd3c2,
        ["watch--6742-22"] = 0x44bcd3c2,
        ["watch--4578--2927"] = 0x751a8e9d,
        ["watch--644-659"] = 0xe3e1fae3,
        ["watch--1134-400"] = 0xd5795e0e,
        ["watch-424-1409"] = 0xc01a3354,
        ["watch--7433-441"] = 0x59736bd0,
        ["watch-241--323"] = 0xd5b05e80,
        ["watch--1919-6997"] = 0xf760a1dc,
        ["watch--2313-693"] = 0x13495f7d,
        ["watch--6378-3204"] = 0xe3ac8044,
        ["watch--6847-176"] = 0xb24d97bb,
        ["watch--5388--3113"] = 0xb24d97bb,
        ["watch-802-1411"] = 0xe3cafab1,
        ["watch--1640--581"] = 0xf4d8229b,
        ["watch--1748-338"] = 0x0cceccb8,
        ["watch-1446-110"] = 0xe8f60507,
        ["watch--1208--40"] = 0x03f119c2,
        ["watch--1058-761"] = 0x2cfdebdb,
        ["watch--1862--5334"] = 0x5d61cca2,
        ["watch--447--2788"] = 0x39df059d,
        ["watch--1692--1968"] = 0x1d3b4c56,
        ["watch--7077-454"] = 0x6b28682f,
        ["watch--918-7115"] = 0xf4dc7b95,
        ["watch-1586--183"] = 0x103f325e,
        ["watch--1097--836"] = 0x4798a110,
        ["playlist--683-1199"] = 0x6b7782d1,
        ["playlist--942-1312"] = 0x6b0a8203,
        ["playlist--1057-1395"] = 0xe04d6c7b,
        ["playlist--1011-1491"] = 0x7d35264c,
        ["playlist--789-476"] = 0x9d1f8143,
        ["playlist--795-482"] = 0x03b2ce68,
        ["playlist--759-482"] = 0x0e91e426,
    },
    names = {
        ["watch--8354--327"] = "B&G Ark Royal Ashore (Steel Blue)",
        ["watch--1563-600"] = "B&G Ark Royal Ashore (White Gold & Sapphire Pavé)",
        ["watch-2111-1397"] = "B&G Ark Royal Ashore Chrono (Platinum & White)",
        ["watch--1714--2156"] = "B&G Ark Royal Ashore (Rose Gold & Blue)",
        ["watch-1911--1646"] = "B&G Ark Royal Ashore Chrono (Platinum & White)",
        ["watch--6657--246"] = "B&G Ark Royal Ashore Chrono (Platinum & Blue)",
        ["watch-652-1151"] = "B&G Ark Royal Ashore Chrono (Rose Gold & Blue)",
        ["watch--2340--804"] = "B&G Ark Royal Ashore (Black Ceramic)",
        ["watch--7362-287"] = "B&G Ark Royal Ashore (White Gold & Emerald Pavé)",
        ["watch--12-3513"] = "B&G Ark Royal Ashore (Rose Gold & Black)",
        ["watch-879-2394"] = "B&G Ark Royal Quantum (Titanium & Blue)",
        ["watch--2591-4100"] = "B&G Ark Royal Quantum (Titanium & Gray)",
        ["watch--6632-67"] = "B&G Ark Royal Quantum (Titanium & Gray)",
        ["watch--1937--5433"] = "B&G Ark Royal Quantum (Titanium & Gray)",
        ["watch--6742-22"] = "B&G Ark Royal Quantum (Titanium & Gray)",
        ["watch--4578--2927"] = "B&G Ark Royal Quantum (Titanium & Black)",
        ["watch--644-659"] = "Crowex Ambassador 'Breakfast' (Platinum & Icy Blue)",
        ["watch--1134-400"] = "Crowex Ambassador (Gold & White)",
        ["watch-424-1409"] = "Crowex Ambassador (Gold & Diamond)",
        ["watch--7433-441"] = "Crowex Ambassador (Platinum & Diamond)",
        ["watch-241--323"] = "Crowex Ambassador (Rose Gold & Turquoise Stone)",
        ["watch--1919-6997"] = "Crowex Ambassador 'Sprunk' (White Gold & Green)",
        ["watch--2313-693"] = "Crowex Octane 'Midas' (Gold & Diamond)",
        ["watch--6378-3204"] = "Crowex Octane 'Orca' (Steel & Black)",
        ["watch--6847-176"] = "Crowex Octane 'Elite' (Gold & Black)",
        ["watch--5388--3113"] = "Crowex Octane 'Elite' (Gold & Black)",
        ["watch-802-1411"] = "Crowex Octane 'Kaleidoscope' (Gold & Sapphire)",
        ["watch--1640--581"] = "Crowex Octane 'Plutus' (Platinum & Icy Blue)",
        ["watch--1748-338"] = "Crowex Submerge (Yellow Gold & Green)",
        ["watch-1446-110"] = "Crowex Submerge 'Ratface' (Steel & Black)",
        ["watch--1208--40"] = "Novak Laurent Haute Grandeur (Yellow Gold & Opaline White)",
        ["watch--1058-761"] = "Novak Laurent Argonaut (Rose Gold & Blue)",
        ["watch--1862--5334"] = "Novak Laurent Alcázar (Steel & Opaline Salmon)",
        ["watch--447--2788"] = "Novak Laurent Argonaut (Platinum & Diamond)",
        ["watch--1692--1968"] = "Novak Laurent Argonaut (Platinum & Sapphire)",
        ["watch--7077-454"] = "Novak Laurent Argonaut",
        ["watch--918-7115"] = "Novak Laurent Haute Grandeur (Platinum & Lacquered Blue)",
        ["watch-1586--183"] = "Novak Laurent Haute Grandeur (Platinum & Lacquered Green)",
        ["watch--1097--836"] = "Novak Laurent Haute Grandeur (Platinum & Lacquered Red)",
        ["playlist--683-1199"] = "The Sniper of La Perle (poster 1 of 4)",
        ["playlist--942-1312"] = "The Sniper of La Perle (poster 2 of 4)",
        ["playlist--1057-1395"] = "The Sniper of La Perle (poster 3 of 4)",
        ["playlist--1011-1491"] = "The Sniper of La Perle (poster 4 of 4)",
        ["playlist--789-476"] = "The Vault Radio (poster 1 of 3)",
        ["playlist--795-482"] = "The Vault Radio (poster 2 of 3)",
        ["playlist--759-482"] = "The Vault Radio (poster 3 of 3)",
    },
    notes = {
        ["playlist--683-1199"] = "Scan all 4 posters of this playlist.",
        ["playlist--942-1312"] = "Scan all 4 posters of this playlist.",
        ["playlist--1057-1395"] = "Scan all 4 posters of this playlist.",
        ["playlist--1011-1491"] = "Scan all 4 posters of this playlist.",
        ["playlist--789-476"] = "Scan any 1 of the 3 posters in The Vault nightclub.",
        ["playlist--795-482"] = "Scan any 1 of the 3 posters in The Vault nightclub.",
        ["playlist--759-482"] = "Scan any 1 of the 3 posters in The Vault nightclub.",
        ["k2b73a5e4"] = "The hunt starts with Mr. Enigma's sponsored post on *Snapmatic*. If a billboard can't be scanned, open that post first.",
        ["k1889000f"] = "The hunt starts with Mr. Enigma's sponsored post on *Snapmatic*. If a billboard can't be scanned, open that post first.",
        ["k998181d6"] = "The hunt starts with Mr. Enigma's sponsored post on *Snapmatic*. If a billboard can't be scanned, open that post first.",
        ["k3d39c970"] = "The hunt starts with Mr. Enigma's sponsored post on *Snapmatic*. If a billboard can't be scanned, open that post first.",
    },
    groups = {
        { "watch-2111-1397", "watch-1911--1646" },
        { "watch--2591-4100", "watch--6632-67", "watch--1937--5433", "watch--6742-22" },
        { "watch--6847-176", "watch--5388--3113" },
        { "playlist--789-476", "playlist--795-482", "playlist--759-482" },
        { "book--2619-6790", "book--1238--2600" },
        { "book--2354--5533", "book--3023-3874", "book--5300-1089", "book--6246-3474", "book--874-1570", "book-342-4437" },
        { "book-1428-1747", "book--2351--5518", "book--826--558" },
        { "book--1300--767", "book--385-1819", "book--5329-3445", "book--576-1104" },
        { "book--1039-110", "book--1519--642", "book--2945--6524", "book--6758-3810", "book-1816-38" },
        { "book--1416-2520", "book--770-886", "book-612-1220", "book--7302-5185" },
        { "book-534-2878", "book-429-1411", "book--7-3506" },
        { "book--1504-2989", "book--4237--3698" },
        { "book--1394-2793", "book--1416-2992", "book--1660--2050", "book--5126--3075", "book--5342-3509", "book--6798-3737", "book-1669-1864", "book-1993-1574" },
        { "book--699-1209", "book--281--806", "book-349--274" },
        { "book--2695--3176", "book-1840-1878" },
        { "book--2349--5526", "book--893-314", "book-1503-1174", "book-1680-1130", "book-1911-1579" },
        { "book--1249--1606", "book--2724-478", "book--362--2633", "book--471-1802", "book--6--939", "book--677-1202" },
        { "book--2349--5521", "book--2268--5917", "book--6379-4201" },
        { "book--2347--5528", "book--888--134", "book--9--920", "book-120-5014" },
        { "book--1126-240", "book--2475--5653", "book--477-1236", "book-648-1152" },
        { "book--1415-2520", "book--3331-856", "book--1863--5335", "book--1103--2774" },
        { "book--15--962", "book--1717-420", "book--1905-7060", "book-1430-1747" },
        { "book--1107-6489", "book--1951-7047", "book--2551--5862", "book--4236-7349", "book--5622-6300" },
        { "book--6859-3883", "book--1425-6805", "book--2826--6219" },
        { "book--1419--1956", "book--168-2184", "book--469-1242", "book--7426-547" },
        { "book--728-1567", "book--2725--3168", "book--1163--202" },
    },
    -- One thing in several parts: found once every part is.
    whole = {
        { "playlist--683-1199", "playlist--942-1312", "playlist--1057-1395", "playlist--1011-1491" },
    },
    -- On the map, but the game counts nothing here: nothing to tick, and out of the way once the ones to find are asked for.
    loose = {
        ["range--5968-4545"] = "This range has no medals, so it does not count.",
        ["range--2321-1246"] = "This range has no medals, so it does not count.",
        ["range--2301-1241"] = "This range has no medals, so it does not count.",
        ["range--2397-1396"] = "This range has no medals, so it does not count.",
        ["golf--4510-3830"] = "Only a golf challenge: this course does not count.",
        ["pool-2023--1266"] = "No opponent plays at this table, so it does not count.",
        ["pool--1036--1278"] = "No opponent plays at this table, so it does not count.",
        ["pool--3240--6526"] = "No opponent plays at this table, so it does not count.",
        ["pool-3--938"] = "No opponent plays at this table, so it does not count.",
        ["pool--6324--6440"] = "No opponent plays at this table, so it does not count.",
        ["pool-345-4418"] = "No opponent plays at this table, so it does not count.",
        ["pool--274-898"] = "No opponent plays at this table, so it does not count.",
        ["pool--5290--2957"] = "No opponent plays at this table, so it does not count.",
        ["pool--2489--5657"] = "No opponent plays at this table, so it does not count.",
        ["pool--2795-747"] = "No opponent plays at this table, so it does not count.",
        ["gym-2017-405"] = "No membership is sold here, so it does not count.",
        ["gym--4--964"] = "No membership is sold here, so it does not count.",
    },
    -- Each magazine, book and comic: the game's code, one of its places, and whether only what is left over pairs the two.
    titles = {
        { 0xf23c4e7e, "book--2349--5526" },
        { 0x01832c64, "book--2354--5533" },
        { 0x970debe3, "book--2347--5528" },
        { 0xdbbb16b1, "book--699-1209", issues = { 0x18e781c6, 0x2aa2253b, 0xf747be87 } },
        { 0x34c31cda, "book-534-2878", issues = { 0xae66b8c6, 0x0011dc23, 0x83f8e3eb } },
        { 0x366ba856, "book--1107-6489" },
        { 0x71722012, "book--1039-110" },
        { 0x73cf7b3a, "book--2695--3176" },
        { 0x6e69f5f0, "book--15--962" },
        { 0xf117fc1a, "book--1126-240" },
        { 0xbddb04f2, "book--1394-2793" },
        { 0xb472752c, "book--1300--767" },
        { 0x5ff750e5, "book--1249--1606" },
        { 0xdcda07aa, "book--1419--1956" },
        { 0x4354f2a1, "book--628-1921" },
        { 0x5de029f9, "book--628-1920" },
        { 0xb62aeacf, "book--5287-3587" },
        { 0x224543af, "book--1999--5345" },
        { 0x1740a366, "book--1416-2520", issues = { 0xc994e301, 0xb862409c, 0xa5321a3c } },
        { 0x4b05caad, "book--2349--5521", issues = { 0xf4b87d75, 0xc6062011, 0x93cabb9b } },
        { 0x9bc2e95d, "book-1428-1747", issues = { 0xd4b6f9a5, 0xe67c9d30, 0x1cb18999 } },
        { 0xb99ae042, "book--6859-3883", issues = { 0x88f0cac1, 0x9739e753, 0xf8fcaad3 } },
        { 0x05063356, "book--1504-2989", issues = { 0xb6640127, 0x2ad86a0a } },
        { 0x082aef7e, "book--2619-6790", issues = { 0xccc6c25e, 0xeb6effae } },
        { 0x84c90081, "book--728-1567", issues = { 0x8bebf003, 0x7da9537e, 0xd878091a } },
        { 0x8bfd8fef, "book--1415-2520", issues = { 0x62c89449, 0x743e3734, 0x87735d9e } },
        { 0xf0fad292, "book--5831-5260", issues = { 0xc6d2af85 } },
    },
}

local of, extra, parts = {}, {}, {}
linked.special = {} -- the ones linked.counts has to be asked about; the others count once they are found
for k, groups in ipairs({ linked.groups, linked.whole }) do
    for _, g in ipairs(groups) do
        for i, id in ipairs(g) do
            of[id] = g
            extra[id] = i > 1 or nil
            parts[id] = k == 2 or nil
            linked.special[id] = extra[id] or parts[id]
        end
    end
end
for id in pairs(linked.loose) do
    extra[id], linked.special[id] = true, true
end

-- Not the first of its group: it is on the map, but it counts for nothing.
function linked.extra(id)
    return extra[id] == true
end

-- The spots that are found with this one, or nil.
function linked.group(id)
    return not parts[id] and of[id] or nil
end

-- All places of an entry: the same thing at several, or the parts of one. Or nil.
function linked.places(id)
    return of[id]
end

-- The name without its place or part.
function linked.title(name)
    return (string.gsub(name, " %(poster %d of %d%)$", ""))
end

-- Is the thing this spot belongs to found?
function linked.got(id, found)
    local g = of[id]
    return linked.counts(g ~= nil and g[1] or id, found)
end

-- Does this spot count as found? Of a thing in parts only the first one counts, and only with all the others.
function linked.counts(id, found)
    if extra[id] or not found[id] then
        return false
    elseif parts[id] then
        for _, other in ipairs(of[id]) do
            if not found[other] then
                return false
            end
        end
    end
    return true
end

-- One of a group is found: the others are too.
function linked.spread(found)
    for _, g in ipairs(linked.groups) do
        local any = false
        for _, id in ipairs(g) do
            any = any or found[id] == true
        end
        if any then
            for _, id in ipairs(g) do
                found[id] = true
            end
        end
    end
    for id in pairs(linked.loose) do -- never among those to find; linked.got still says no
        found[id] = true
    end
end

-- Marks the titles the game says yes to; true: one is new. ask(code, issues): its answer. Those paired by what was left over only count once all of them are found.
function linked.read(ask, found)
    local fresh, rest, whole = false, {}, true
    for _, t in ipairs(linked.titles) do
        local yes = ask(t[1], t.issues)
        if t[3] then
            whole = whole and yes
            table.insert(rest, t[2])
        elseif yes and not found[t[2]] then
            found[t[2]], fresh = true, true
        end
    end
    for _, id in ipairs(whole and rest or {}) do
        fresh = fresh or not found[id]
        found[id] = true
    end
    return fresh
end

-- A list to look through shows a group once: at its closest place. Changes the list.
function linked.once(list)
    local best = {}
    for _, s in ipairs(list) do
        local g = of[s.id]
        if g ~= nil and (best[g] == nil or s.dist < best[g].dist) then -- with a filter on, only what passed it is here
            best[g] = s
        end
    end
    for i = #list, 1, -1 do
        local g = of[list[i][1] or list[i].id]
        if g ~= nil and best[g] ~= list[i] then
            table.remove(list, i)
        end
    end
end

return linked
