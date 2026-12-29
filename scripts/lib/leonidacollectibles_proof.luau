--!nonstrict
-- Lists with a mark for each entry that nobody has seen in a running game yet. Made by tools/build_proof.py.
-- A group is only ticked while its marks say as many as the game's own total; else the total is all there is. In plain Lua, for tests/test_proof.py.
-- total: { base, qualifier, owner }. base: the statistic of an entry, its code is the qualifier, or the owner (owner = true). set: a set of challenges.
local proof = { groups = {
    race = {
        { name = "Hit 'n' Run VC", total = { 0xd70bb3fc, 0x5d32a699, 0x5b5eeffe }, base = 0x2984a514,
            ids = { "race-ba1e9b50", "race-c84cb7ac", "race-1cd960c4", "race-45ed32eb", "race-62fc6d09", "race-3cb1207f", "race-35dfe3cc", "race-d88ca927", "race-c85c8052" },
            codes = { 0xba1e9b50, 0xc84cb7ac, 0x1cd960c4, 0x45ed32eb, 0x62fc6d09, 0x3cb1207f, 0x35dfe3cc, 0xd88ca927, 0xc85c8052 } },
        { name = "Animal Crackers", total = { 0xd70bb3fc, 0x3dd1f261, 0x5b5eeffe }, base = 0x2984a514,
            ids = { "race-a9710164", "race-dc4de70d", "race-063f3aef", "race-f2f6f630", "race-3a97b294", "race-2df90ee6", "race-959544ac", "race-520f3da1" },
            codes = { 0xa9710164, 0xdc4de70d, 0x063f3aef, 0xf2f6f630, 0x3a97b294, 0x2df90ee6, 0x959544ac, 0x520f3da1 } },
        { name = "Gellhorn International Raceway", total = { 0xd70bb3fc, 0xfeb8ff99, 0x5b5eeffe }, base = 0x2984a514,
            ids = { "race-e2b74c00", "race-cd8a21a6", "race-bf54853b", "race-40500734", "race-b9dffa52", "race-aad55c3d", "race-968b33a9", "race-39ef7a77", "race-2c40df1a", "race-1759b54c", "race-8a528867" },
            codes = { 0xe2b74c00, 0xcd8a21a6, 0xbf54853b, 0x40500734, 0xb9dffa52, 0xaad55c3d, 0x968b33a9, 0x39ef7a77, 0x2c40df1a, 0x1759b54c, 0x8a528867 } },
        { name = "Thrillbilly Mud Club", total = { 0xd70bb3fc, 0xf45d9cda, 0x5b5eeffe }, base = 0x2984a514,
            ids = { "race-3bc1fa0e", "race-ff7f818a", "race-1545ad16", "race-933828f9", "race-7a88f79b", "race-4849131c", "race-138ed13e", "race-e9bf7da0" },
            codes = { 0x3bc1fa0e, 0xff7f818a, 0x1545ad16, 0x933828f9, 0x7a88f79b, 0x4849131c, 0x138ed13e, 0xe9bf7da0 } },
        { name = "Boone Speedway", total = { 0xd70bb3fc, 0x688c41e4, 0x5b5eeffe }, base = 0x2984a514,
            ids = { "race-f600aec8", "race-bc6ebba5" },
            codes = { 0xf600aec8, 0xbc6ebba5 } },
        { name = "Ambrosia Raceway Park", total = { 0xd70bb3fc, 0xafacab5, 0x5b5eeffe }, base = 0x2984a514,
            ids = { "race-ecd5c9f9", "race-fc237a04" },
            codes = { 0xecd5c9f9, 0xfc237a04 } },
    },
    challenge = {
        { name = "Combat", total = { 0xa1a4b648, 0xf5d004cf, 0x5b5eeffe }, set = 0xf5d004cf,
            ids = { "challenge-624b005d", "challenge-726a4cf5", "challenge-5f886578", "challenge-a6abcdba", "challenge-b929673a", "challenge-43854504", "challenge-b2e700a1", "challenge-f8dcbde9", "challenge-b64b6fce", "challenge-64931d58" },
            codes = { 0x624b005d, 0x726a4cf5, 0x5f886578, 0xa6abcdba, 0xb929673a, 0x43854504, 0xb2e700a1, 0xf8dcbde9, 0xb64b6fce, 0x64931d58 } },
        { name = "Criminal", total = { 0xa1a4b648, 0x73d2400, 0x5b5eeffe }, set = 0x073d2400,
            ids = { "challenge-9cc2329b", "challenge-341ae274", "challenge-f3b67054", "challenge-0066eb23", "challenge-80d469b2", "challenge-0a14d084", "challenge-91cbb130", "challenge-87336139", "challenge-1ff400b2", "challenge-78548c10" },
            codes = { 0x9cc2329b, 0x341ae274, 0xf3b67054, 0x0066eb23, 0x80d469b2, 0x0a14d084, 0x91cbb130, 0x87336139, 0x1ff400b2, 0x78548c10 } },
        { name = "Exploration", total = { 0xa1a4b648, 0x8d42de3f, 0x5b5eeffe }, set = 0x8d42de3f,
            ids = { "challenge-8244cf1e", "challenge-51084c2d", "challenge-8de0c3a5", "challenge-0147271e", "challenge-e64060c8", "challenge-b16dd145", "challenge-8def09a8", "challenge-50c27cf9", "challenge-c9a86291", "challenge-9c598532" },
            codes = { 0x8244cf1e, 0x51084c2d, 0x8de0c3a5, 0x0147271e, 0xe64060c8, 0xb16dd145, 0x8def09a8, 0x50c27cf9, 0xc9a86291, 0x9c598532 } },
        { name = "Fitness", total = { 0xa1a4b648, 0xb246908b, 0x5b5eeffe }, set = 0xb246908b,
            ids = { "challenge-d5dae49d", "challenge-59608f0f", "challenge-e81c5dc9", "challenge-6083a6d9", "challenge-070eb8fb", "challenge-d23b086d", "challenge-9bdb2031", "challenge-7ff7fb02", "challenge-a793efe7", "challenge-fa52daca" },
            codes = { 0xd5dae49d, 0x59608f0f, 0xe81c5dc9, 0x6083a6d9, 0x070eb8fb, 0xd23b086d, 0x9bdb2031, 0x7ff7fb02, 0xa793efe7, 0xfa52daca } },
        { name = "Shopping", total = { 0xa1a4b648, 0x10ee1f26, 0x5b5eeffe }, set = 0x10ee1f26,
            ids = { "challenge-c58c59c7", "challenge-941836cd", "challenge-393bf588", "challenge-550fb604", "challenge-3bdf17a0", "challenge-170d6062", "challenge-7a352a80", "challenge-74a66fa1", "challenge-2903af4e", "challenge-dc60d2e9" },
            codes = { 0xc58c59c7, 0x941836cd, 0x393bf588, 0x550fb604, 0x3bdf17a0, 0x170d6062, 0x7a352a80, 0x74a66fa1, 0x2903af4e, 0xdc60d2e9 } },
        { name = "Sports", total = { 0xa1a4b648, 0xc7cd04f0, 0x5b5eeffe }, set = 0xc7cd04f0,
            ids = { "challenge-a3649639", "challenge-1e06cdf5", "challenge-2364960b", "challenge-c553eeb4", "challenge-9f75f7b8", "challenge-839ce7f5", "challenge-bb624e8f", "challenge-d63524c0", "challenge-2bc7eeb2", "challenge-0075d078" },
            codes = { 0xa3649639, 0x1e06cdf5, 0x2364960b, 0xc553eeb4, 0x9f75f7b8, 0x839ce7f5, 0xbb624e8f, 0xd63524c0, 0x2bc7eeb2, 0x0075d078 } },
        { name = "Survival", total = { 0xa1a4b648, 0xafab26e8, 0x5b5eeffe }, set = 0xafab26e8,
            ids = { "challenge-2621d002", "challenge-42a0430b", "challenge-db113ef9", "challenge-52484a84", "challenge-1862fa69", "challenge-54ba88c9", "challenge-0588acf9", "challenge-1d8a2302", "challenge-5559283c", "challenge-64f04359" },
            codes = { 0x2621d002, 0x42a0430b, 0xdb113ef9, 0x52484a84, 0x1862fa69, 0x54ba88c9, 0x0588acf9, 0x1d8a2302, 0x5559283c, 0x64f04359 } },
        { name = "Vehicle", total = { 0xa1a4b648, 0xfa3d2fd7, 0x5b5eeffe }, set = 0xfa3d2fd7,
            ids = { "challenge-450d7231", "challenge-7c793100", "challenge-9ca97a70", "challenge-93abfedb", "challenge-7229b536", "challenge-3421d80f", "challenge-c923cbcc", "challenge-572fd17e", "challenge-4f076ffa", "challenge-02cabaef" },
            codes = { 0x450d7231, 0x7c793100, 0x9ca97a70, 0x93abfedb, 0x7229b536, 0x3421d80f, 0xc923cbcc, 0x572fd17e, 0x4f076ffa, 0x02cabaef } },
    },
    videogame = {
        { name = "all", total = { 0x40af8eca, 0x0, 0xe92206e3 }, base = 0xd7a1767d, owner = true,
            ids = { "videogame-c8a2cac4", "videogame-8186e29e", "videogame-898af4d3", "videogame-7143df04" },
            codes = { 0xc8a2cac4, 0x8186e29e, 0x898af4d3, 0x7143df04 } },
    },
    golf = {
        { name = "all", total = { 0xef2d00a2, 0x0, 0x5b5eeffe }, base = 0x1a10279d, owner = true,
            ids = { "golf--279-3736", "golf--3881-706" },
            codes = { 0x0dfcae47, 0xd4ccf765 } },
    },
    pool = {
        { name = "all", total = { 0xe63546fd, 0xda956bab, 0x5b5eeffe }, base = 0x68ea5b9f,
            ids = { "pool--6372-3572", "pool--4148-1014", "pool--2255--5280", "pool--2587--3894", "pool--2021-3912", "pool--2835-834", "pool--1106-6495" },
            codes = { 0xb7b737ec, 0xd1fa6148, 0x0e97d8b9, 0xc2f6715e, 0xebaf2acb, 0x2219eac0, 0x02ee1e5a } },
    },
    bottle = {
        { name = "all", total = { 0x61f97681, 0x0, 0x5b5eeffe }, base = 0x66593d26,
            ids = { "bottle-1", "bottle-2", "bottle-3", "bottle-4", "bottle-5", "bottle-6" },
            codes = { 0x04845f87, 0xa506a081, 0xb6c94406, 0x61e99a44, 0x74533f17, 0x8370dd52 } },
    },
} }

-- cat: the list. value(mark): a statistic. goal(set, code): is this challenge done? nil: the game can't be asked. found: gets the ids. log(text).
-- Gives back the game's total of all groups.
function proof.sync(cat, value, goal, found, log)
    local sum = 0
    for _, g in ipairs(proof.groups[cat.id]) do
        local all, n, on = value(g.total), 0, {}
        if g.set == nil or all > 0 then -- no challenge done: nothing to ask for
            for i, id in ipairs(g.ids) do
                local got = false
                if g.set ~= nil then
                    got = goal(g.set, g.codes[i]) == true
                elseif g.owner then
                    got = value({ g.base, 0, g.codes[i] }) >= 1
                else
                    got = value({ g.base, g.codes[i], 0x5b5eeffe }) >= 1
                end
                if got then
                    n = n + 1
                    on[n] = id
                end
            end
        end
        g.ok = n == all
        if g.ok then
            for _, id in ipairs(on) do
                found[id] = true
            end
        end
        if g.n ~= n or g.all ~= all then
            g.n, g.all = n, all
            log(string.format("check: %s: %s: %d by entry, the game's total %d%s", cat.id, g.name, n, all, g.ok and "" or ": they don't agree, so nothing is ticked"))
            if n > 0 then
                log(string.format("check: %s: %s: %s", cat.id, g.name, table.concat(on, " ")))
            end
        end
        sum = sum + all
    end
    return sum
end

-- Another save was loaded.
function proof.reset()
    for _, groups in pairs(proof.groups) do
        for _, g in ipairs(groups) do
            g.ok, g.n, g.all = nil, nil, nil
        end
    end
end

-- Does the game tick this entry? Only once its group was read and agrees.
function proof.ticks(s)
    for _, g in ipairs(proof.groups[s.cat.id] or {}) do
        for _, id in ipairs(g.ids) do
            if id == s.id then
                return g.ok == true
            end
        end
    end
    return false
end

-- The names of the groups that don't agree, or nil.
function proof.odd(id)
    local out = {}
    for _, g in ipairs(proof.groups[id] or {}) do
        if g.ok == false then
            table.insert(out, g.name)
        end
    end
    return #out > 0 and out or nil
end

return proof
