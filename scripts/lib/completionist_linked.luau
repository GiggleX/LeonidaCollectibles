--!nonstrict
-- Spots that are one and the same thing: the same watch at several places, or posters of which one is enough. Made by tools/build_linked.py.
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
    },
    groups = {
        { "watch-2111-1397", "watch-1911--1646" },
        { "watch--2591-4100", "watch--6632-67", "watch--1937--5433", "watch--6742-22" },
        { "watch--6847-176", "watch--5388--3113" },
        { "playlist--789-476", "playlist--795-482", "playlist--759-482" },
        { "vault-6f955edd", "vault-1566072a" },
    },
    -- One thing in several parts: found once every part is.
    whole = {
        { "playlist--683-1199", "playlist--942-1312", "playlist--1057-1395", "playlist--1011-1491" },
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
        local g = of[list[i].id]
        if g ~= nil and best[g] ~= list[i] then
            table.remove(list, i)
        end
    end
end

return linked
