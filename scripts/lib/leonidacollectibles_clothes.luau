-- Clothing: which pieces Lucia and Jason own, what each store sells, and what is still missing there. Added for Leonida Collectibles.
-- What a character owns comes from the game's own wardrobe (vise.wardrobe, only read), and only for the one who is played:
-- what was last seen of the other one is kept for each save. In plain Lua, for tests/test_clothes.py.

local DATA = require("leonidacollectibles_stores")
local TEXTS = require("leonidacollectibles_texts") -- the names of the pieces

local clothes = { page = { name = "Clothing", lines = {} }, cats = {}, lists = {}, spots = {}, ready = false, now = nil }

local WHO = { "L", "J" }
local CALLED = { L = "Lucia", J = "Jason" }
local STORES = { { "clothes", "Clothing Stores", "Clothing Store" }, { "shoes", "Shoe Stores", "Shoe Store" }, { "guns", "Gun Stores", "Gun Store" },
    { "stalls", "Small Shops", "Shop" } }
local HINTS = { clothes = "A store leaves the map once Lucia and Jason own everything it sells.", shoes = "A store leaves the map once Lucia and Jason own everything it sells.",
    guns = "They sell caps, shirts, neck gaiters, bandanas and body armor too.", stalls = "Gas stations, gyms and stands: sunglasses, and often a shirt or two of their own." }

-- The kinds of clothing: a short name and the icon for the cards on the map.
local KINDS = { ["Tops"] = { "Tops", "clothes" }, ["Jackets"] = { "Jackets", "jacket" }, ["Pants, Shorts and Skirts"] = { "Pants", "pants" },
    ["Dresses and One-Pieces"] = { "Dresses", "dress" }, ["Swimwear and Underwear"] = { "Swimwear", "swim" }, ["Shoes"] = { "Shoes", "shoes" },
    ["Hats and Helmets"] = { "Hats", "hat" }, ["Masks and Bandanas"] = { "Masks", "mask" }, ["Glasses"] = { "Glasses", "stalls" },
    ["Jewelry and Watches"] = { "Jewelry", "watch" } }
local OTHER = { "Other", "hanger" }

-- What is owned in chapter 1 may be gone from the wardrobe after it, so nothing is read before chapter 2, and what an
-- older version read there is dropped. host.early() says where the story is: true, false, or nil when that is not known yet.
-- It covers every group of this page. The luxury watches are a list of their own (Extras) and count from the start.
local EARLY = "Clothes are tracked from chapter 2 on. Luxury watches count from the start."

clothes.page.about = EARLY -- said once, at the category

local host = nil -- log, found, keep, get, slot, distance
local groups, first = DATA.groups, {} -- first: the number before the first piece of each group
local group_of_piece = "" -- the number of its group, a letter for each of the 4,700. Their codes and names are in the small script
local pieces = 0
local own = { L = nil, J = nil } -- who -> { piece = true }, nil: never seen
-- By number, one flat table each: how many owned, how many there are, how many names of missing ones follow, then a name and the number
-- of its group for each, and after them for each group with missing ones its number and how many. There are 166 of them.
local rules = {}
local using = {} -- the stores of each rule
local queue, dirty = {}, false

for g, group in ipairs(groups) do
    first[g] = pieces
    pieces = pieces + group[4]
    group_of_piece = group_of_piece .. string.rep(string.char(g), group[4])
end

-- The number of the piece with this code of the game, or nil. Second value: true when nobody could be asked yet.
local function number(hash)
    local found = TEXTS.ask("code", hash)
    if found == nil then
        return nil, true
    end
    return found and first[math.floor(found / 10000)] + found % 10000 or nil
end
local function name_of(i)
    local g = string.byte(group_of_piece, i)
    return g ~= nil and TEXTS.get("piece", i - first[g], g) or nil
end

-- Two letters a piece, 91 letters without the backslash.
local function digit(text, i)
    local v = string.byte(text, i) - 35
    return v > 57 and v - 1 or v
end
local function each(rule) -- the pieces of a rule
    local text, out = DATA.rules[rule], {}
    for i = 2, #text - 1, 2 do
        out[i / 2] = digit(text, i) * 91 + digit(text, i + 1) + 1
    end
    return out
end

for _, s in ipairs(STORES) do
    local cat = { id = s[1], name = s[2], one = s[3], hint = HINTS[s[1]], spots = {}, found = 0, total = 0, placed = true, shop = true }
    clothes.cats[#clothes.cats + 1] = cat
    clothes.cats[s[1]] = cat
end
local describe -- the texts of a store: worked out when somebody looks at it
local entry = require("leonidacollectibles_slim").kind({ x = 0, y = 0, z = 0, dist = 0, shop = true },
    { "cat", "name", "x", "y", "z", "dist", "L", "J" }, #DATA.stores, {
        card = function(spot)
            return describe(spot).card
        end,
        note = function(spot)
            return describe(spot).note
        end,
        count = function(spot)
            return describe(spot).count
        end,
    })
for i, s in ipairs(DATA.stores) do
    local cat = clothes.cats[s[2]]
    local spot = entry({ id = "store-" .. i, name = s[1], cat = cat, x = s[3], y = s[4], z = s[5], dist = 0, shop = true, L = s[6], J = s[7], gap = s[8] })
    cat.spots[#cat.spots + 1] = spot
    clothes.spots[#clothes.spots + 1] = spot
    cat.total = #cat.spots
    for _, who in ipairs(WHO) do
        for _, r in ipairs(spot[who]) do
            using[r] = using[r] or {}
            table.insert(using[r], spot)
        end
    end
end
for g, group in ipairs(groups) do
    clothes.lists[g] = { id = "x-wear" .. g, name = CALLED[group[1]] .. ": " .. group[2], one = "Piece", spots = {}, found = 0, total = group[4], placed = false, fixed = true, wear = g, icon = group[3] }
end
for i = 1, #STORES + #groups do
    clothes.page.lines[i] = { fixed = true, value = "" }
end

function clothes.use(with)
    host = with
end

-- What is kept: a letter for six pieces, for each save and character.
local AB = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-"
local function span(who) -- the numbers of a character's pieces, in one or two runs
    local runs = {}
    for g, group in ipairs(groups) do
        if group[1] == who then
            table.insert(runs, { first[g] + 1, first[g] + group[4] })
        end
    end
    return runs
end
local function pack(who)
    local out, v, bit = {}, 0, 1
    for _, run in ipairs(span(who)) do
        for i = run[1], run[2] do
            if own[who][i] then
                v = v + bit
            end
            bit = bit * 2
            if bit == 64 then
                out[#out + 1] = string.sub(AB, v + 1, v + 1)
                v, bit = 0, 1
            end
        end
    end
    out[#out + 1] = string.sub(AB, v + 1, v + 1)
    return table.concat(out)
end
local value = {}
for i = 1, 64 do
    value[string.sub(AB, i, i)] = i - 1
end
local function unpack_own(who, text)
    local set, at, v, bit = {}, 1, value[string.sub(text, 1, 1)] or 0, 0
    for _, run in ipairs(span(who)) do
        for i = run[1], run[2] do
            if v % 2 == 1 then
                set[i] = true
            end
            v, bit = math.floor(v / 2), bit + 1
            if bit == 6 then
                at, bit = at + 1, 0
                v = value[string.sub(text, at, at)] or 0
            end
        end
    end
    return set
end
local kept_for = nil
local function key()
    return "wear" .. tostring(host.slot() or "")
end
-- The mark of these very lists: what was kept by a version with others means other pieces.
local function mark(who)
    return who .. DATA.mark .. ":"
end
local function save()
    local lines = {}
    for _, who in ipairs(WHO) do
        if own[who] ~= nil then
            lines[#lines + 1] = mark(who) .. pack(who)
        end
    end
    if host.keep(key(), table.concat(lines, "\n")) == false and not clothes.told then
        clothes.told = true
        host.log("clothing: what is owned could not be kept")
    end
end

-- Counting ------------------------------------------------------------------------------

-- Sold by a store's list, but the game does not offer them: they do not keep a store on the map. The game is asked each
-- time, so they count as soon as it does.
local late = false
local hidden, not_offered = {}, nil -- not_offered: code, number, code, number, ... looked up once
local function look_for_hidden()
    hidden = {}
    if not_offered == nil then
        local out = {}
        for hash in string.gmatch(DATA.hidden, "%x%x%x%x%x%x%x%x") do
            local h = tonumber(hash, 16)
            local i, later = number(h)
            if later then
                late = true -- asked again in the next tick
                return
            elseif i ~= nil then
                out[#out + 1] = h
                out[#out + 1] = i
            end
        end
        not_offered = out
    end
    for n = 1, #not_offered, 2 do
        if not host.offered(not_offered[n]) then
            hidden[not_offered[n + 1]] = true
        end
    end
end

-- Every list of these characters is counted again, a few a tick.
local function again(a)
    look_for_hidden()
    for _, who in ipairs(a) do
        for r, text in ipairs(DATA.rules) do
            if string.sub(text, 1, 1) == who then
                queue[r] = true
            end
        end
    end
    dirty = true
end

function clothes.words() -- another language: the names that were kept are old
    if clothes.ready then
        again(WHO)
    end
end

local function count_rule(r)
    local who = string.sub(DATA.rules[r], 1, 1)
    local all = each(r)
    local have, open, miss, by = 0, #all, {}, {} -- by: how many are missing, by group
    for _, i in ipairs(all) do
        if own[who] ~= nil and own[who][i] then
            have = have + 1
        elseif hidden[i] then
            open = open - 1
        else
            local g = string.byte(group_of_piece, i)
            by[g] = (by[g] or 0) + 1
            if #miss < 10 then
                table.insert(miss, name_of(i) or false)
                table.insert(miss, g)
            end
        end
    end
    local rule = { have, open, #miss / 2 }
    for _, v in ipairs(miss) do
        table.insert(rule, v)
    end
    for g, n in pairs(by) do
        table.insert(rule, g)
        table.insert(rule, n)
    end
    rules[r] = table.create and table.move and table.move(rule, 1, #rule, 1, table.create(#rule)) or rule -- one that grew has room for twice as many
end

-- have, available, the first ones missing.
function clothes.count(spot, who)
    local have, all, miss = 0, 0, {}
    for _, r in ipairs(spot[who]) do
        local rule = rules[r]
        have, all = have + rule[1], all + rule[2]
        for i = 1, rule[3] do
            if #miss < 3 and rule[2 + i * 2] then
                table.insert(miss, rule[2 + i * 2])
            end
        end
    end
    return have, all, miss
end

-- For the card on the map: what one of the two has of a store, and what is missing by kind, the most first.
-- known: this character was seen. gap: the store's list could not be read. names: all that is missing, if it is 5 or fewer.
function clothes.info(spot, who)
    local have, all = clothes.count(spot, who)
    local info = { name = CALLED[who], have = have, all = all, known = own[who] ~= nil, early = clothes.early == true, gap = spot.gap == who, kinds = {}, names = {} }
    local by = {}
    for _, r in ipairs(spot[who]) do
        local rule = rules[r]
        for i = 4 + rule[3] * 2, #rule, 2 do
            by[rule[i]] = (by[rule[i]] or 0) + rule[i + 1]
        end
        for i = 1, rule[3] do
            table.insert(info.names, { name = rule[2 + i * 2] or nil, icon = (KINDS[groups[rule[3 + i * 2]][2]] or OTHER)[2] })
        end
    end
    if all - have > 5 then
        info.names = {}
    end
    for g, n in pairs(by) do
        local kind = KINDS[groups[g][2]] or OTHER
        table.insert(info.kinds, { name = kind[1], icon = kind[2], n = n, g = g })
    end
    table.sort(info.kinds, function(a, b)
        if a.n ~= b.n then
            return a.n > b.n
        end
        return a.g < b.g
    end)
    return info
end

local NOTHING = { card = {}, note = "", count = "", done = false }
local told, told_of = nil, nil -- the last store somebody looked at
function describe(spot)
    if told_of == spot then
        return told
    end
    for _, who in ipairs(WHO) do
        for _, r in ipairs(spot[who]) do
            if rules[r] == nil then
                return NOTHING -- not counted yet
            end
        end
    end
    local done, card, note, short = true, {}, {}, {}
    for _, who in ipairs(WHO) do
        local have, all, miss = clothes.count(spot, who)
        local line
        if spot.gap == who then
            done = false
            line = "what this store has could not be read"
        elseif all == 0 then
            line = "nothing here"
        elseif own[who] == nil then
            done = false
            line = clothes.early == true and "? of " .. all .. ", tracked from chapter 2 on" or "? of " .. all .. ", play as " .. CALLED[who] .. " once"
        else
            done = done and have >= all
            line = have .. " of " .. all
            short[#short + 1] = who .. " " .. have .. "/" .. all
        end
        line = CALLED[who] .. ": " .. line
        card[#card + 1], note[#note + 1] = line, line
        if own[who] ~= nil and spot.gap ~= who and have < all then
            local more = all - have - #miss
            card[#card + 1] = "Missing: " .. table.concat(miss, ", ") .. (more > 0 and " and " .. more .. " more" or "")
        end
    end
    told, told_of = { card = card, note = table.concat(note, ". ") .. ".", count = table.concat(short, "  "), done = done }, spot
    return told
end
local function look_at(spot) -- is it done? Without the texts
    local done = true
    for _, who in ipairs(WHO) do
        local have, all = 0, 0
        for _, r in ipairs(spot[who]) do
            have, all = have + rules[r][1], all + rules[r][2]
        end
        done = done and spot.gap ~= who and (all == 0 or own[who] ~= nil and have >= all)
    end
    host.found[spot.id] = done or nil
    return done
end

local function look_at_all()
    told_of = nil
    for _, cat in ipairs(clothes.cats) do
        cat.found = 0
        for _, spot in ipairs(cat.spots) do
            if look_at(spot) then
                cat.found = cat.found + 1
            end
        end
    end
    for g, list in ipairs(clothes.lists) do
        local who, n, all = groups[g][1], 0, groups[g][4]
        for i = first[g] + 1, first[g] + groups[g][4] do
            if own[who] ~= nil and own[who][i] then
                n = n + 1
            elseif hidden[i] then
                all = all - 1
            end
        end
        list.found, list.total = n, all
    end
    clothes.ready = true
    clothes.fill()
end

local function row(i, name, icon, cat, text, hint, dim, full)
    local l = clothes.page.lines[i]
    l.name, l.icon, l.cat, l.value, l.hint, l.dim, l.done = name, icon, cat, text, hint, dim, full
end
function clothes.fill()
    for i, cat in ipairs(clothes.cats) do
        row(i, cat.name, cat.id, cat.id, clothes.ready and cat.found .. "/" .. cat.total or "...", cat.hint .. " The number is how many are done.", false, clothes.ready and cat.found == cat.total)
        clothes.page.lines[i].bar = { n = clothes.ready and cat.found or 0, of = cat.total }
    end
    for g, list in ipairs(clothes.lists) do
        local who, unsold = groups[g][1], groups[g][2] == "Not Sold in Stores"
        local known = own[who] ~= nil
        local hint = "Every piece a store sells, each colour on its own."
        if unsold then
            hint = "Gifts, loot and mission rewards. It is not certain that you can get every one of them. What you can miss is on the Missables page."
        end
        if not known and clothes.early ~= true then
            hint = "Play as " .. CALLED[who] .. " once: the game only shows the wardrobe of the one you play."
        end
        row(#clothes.cats + g, list.name, list.icon, list.id, not known and "?" or unsold and list.found .. " owned" or list.found .. "/" .. list.total, hint, not known, known and not unsold and list.found == list.total)
        clothes.page.lines[#clothes.cats + g].bar = not unsold and { n = known and list.found or 0, of = list.total } or nil
    end
end

-- What one character owns of all that stores sell: how many, of how many, and if it is known. For the counts of the menu.
function clothes.sum(who)
    local n, of = 0, 0
    for g, list in ipairs(clothes.lists) do
        if groups[g][1] == who and groups[g][2] ~= "Not Sold in Stores" then
            n, of = n + list.found, of + list.total
        end
    end
    return n, of, own[who] ~= nil and clothes.ready == true
end

-- By the game's own code, also for pieces that are on no list: was it in the wardrobe since this save was loaded?
local raw = {}
function clothes.has(code)
    return raw[code] == true
end

-- Another save: what is on the way belongs to the last one.
local scan = nil
function clothes.reset()
    kept_for, scan, clothes.age, clothes.early = nil, nil, 100, nil
    told_of = nil
    raw = {}
end

local function load_kept()
    kept_for = key()
    own.L, own.J = nil, nil
    local text = host.get(kept_for)
    for line in string.gmatch(type(text) == "string" and text or "", "[^\n]+") do
        for _, who in ipairs(WHO) do
            local sign = mark(who)
            if string.sub(line, 1, #sign) == sign then
                own[who] = unpack_own(who, string.sub(line, #sign + 1))
            end
        end
    end
    again(WHO)
end

-- The wardrobe ------------------------------------------------------------------------------

local PER_TICK = 40
local function read_some()
    local w = vise.wardrobe
    if scan == nil then
        local ok, n = pcall(w.count)
        if not ok or type(n) ~= "number" or n <= 0 then
            return
        end
        scan = { n = n, at = 0, raw = {}, L = {}, J = {}, l = 0, j = 0, other = 0 }
    end
    for _ = 1, PER_TICK do
        if scan.at >= scan.n then
            break
        end
        local ok, hash = pcall(w.get, scan.at)
        if not ok or type(hash) ~= "number" then
            scan = nil -- it changed meanwhile: from the start, next time
            clothes.age = 0
            return
        end
        local i, later = number(hash)
        if later then
            return -- goes on here in the next tick
        end
        scan.raw[#scan.raw + 1] = hash % 4294967296
        if i == nil then
            scan.other = scan.other + 1
        elseif groups[string.byte(group_of_piece, i)][1] == "L" then
            scan.L[i], scan.l = true, scan.l + 1
        else
            scan.J[i], scan.j = true, scan.j + 1
        end
        scan.at = scan.at + 1
    end
    if scan.at < scan.n then
        return
    end
    local got, ok, n = scan, pcall(w.count)
    scan, clothes.age = nil, 0
    if not ok or n ~= got.n or got.l == got.j then
        return -- someone else is played now, or something was bought: next time
    end
    for _, code in ipairs(got.raw) do
        raw[code] = true
    end
    -- Each piece is made for one of the two, so the clothes say who is played.
    local who = got.l > got.j and "L" or "J"
    local new, old, same = got[who], own[who], true
    for i in pairs(new) do
        same = same and old ~= nil and old[i] == true
    end
    for i in pairs(old or {}) do
        same = same and new[i] == true
    end
    if clothes.now ~= who then
        clothes.now = who
        host.log("clothing: " .. CALLED[who] .. " owns " .. got.n .. ", " .. (who == "L" and got.l or got.j) .. " of them in the lists, " .. (who == "L" and got.j or got.l) .. " made for the other one, " .. got.other .. " not clothes or not known")
    end
    if not same then
        own[who] = new
        save()
        again({ who })
    end
end

-- Every tick, while the game runs. calm: the save is known, so the wardrobe belongs to it.
clothes.age = 100
function clothes.tick(dt, calm)
    if vise.wardrobe == nil or vise.wardrobe.get == nil then
        return
    end
    if not calm then
        return
    end
    if kept_for ~= key() then
        scan = nil
        if kept_for == nil then
            load_kept()
        else -- saved in another slot: what is known goes along
            kept_for = key()
            save()
        end
    end
    if late then
        late = false
        again(WHO)
    end
    local early = false
    if host.early ~= nil then
        early = host.early()
    end
    if early ~= nil and early ~= clothes.early then
        clothes.early, scan, dirty = early, nil, true
        if early and (own.L ~= nil or own.J ~= nil) then
            own.L, own.J, clothes.now = nil, nil, nil
            save()
            again(WHO)
            host.log("clothing: chapter 1, so nothing is counted yet")
        end
    end
    for _ = 1, 3 do
        local r = next(queue)
        if r == nil then
            break
        end
        queue[r] = nil
        count_rule(r)
    end
    if next(queue) ~= nil then
        return
    elseif dirty then
        dirty = false
        look_at_all()
        clothes.fresh = true -- the menu may show an old list
        return
    end
    if early ~= false then
        return
    end
    clothes.age = clothes.age + dt
    if scan ~= nil or clothes.age >= 5 then
        read_some()
    end
end

-- For the search: the clothes of a group with these words in their names. add: called with each entry.
clothes.groups = #groups
function clothes.find(typed, g, add)
    local text = TEXTS.get("pieces", typed, g)
    local who = groups[g][1]
    for n, name in string.gmatch(type(text) == "string" and text or "", "(%d+) ([^\n]+)") do
        local i = first[g] + tonumber(n)
        local v, best, others = i - 1, nil, 0
        local a, b = math.floor(v / 91), v % 91
        local code = string.char(a + 35 + (a >= 57 and 1 or 0)) .. string.char(b + 35 + (b >= 57 and 1 or 0))
        for r, stores in pairs(using) do
            local rule = DATA.rules[r]
            if string.sub(rule, 1, 1) == who then
                local at = string.find(rule, code, 2, true)
                while at ~= nil and at % 2 == 1 do
                    at = string.find(rule, code, at + 1, true)
                end
                for _, s in ipairs(at ~= nil and stores or {}) do
                    s.dist = host.distance(s)
                    others = others + 1
                    best = (best == nil or s.dist < best.dist) and s or best
                end
            end
        end
        local got = own[who] ~= nil and own[who][i] == true
        local s = { id = "x-piece" .. i, name = name, cat = clothes.lists[g], x = 0, y = 0, z = 0, dist = 9e6, garment = true, icon = got and "check" or clothes.lists[g].icon, state = got and "closed" or "open" }
        if best == nil then
            s.nowhere, s.tag, s.note = true, "", "No store sells it. It may come from a mission, a gift or loot."
        else
            s.x, s.y, s.z, s.dist = best.x, best.y, best.z, best.dist
            s.tag = best.name .. (others > 1 and " +" .. others - 1 or "")
            s.note = "Closest store: " .. best.name .. (others > 1 and ", and " .. others - 1 .. " more." or ".")
        end
        s.tag = got and "owned" or hidden[i] and "not offered" or s.tag
        add(s, got)
    end
end

-- The rows of an open list: every piece of its group. view: 1 to find, 2 found, 3 all.
function clothes.rows(cat, view, list)
    table.clear(list)
    local g = cat.wear
    local who, from, to = groups[g][1], first[g] + 1, first[g] + groups[g][4]
    local sold = {} -- the stores of each piece: how many, and the closest
    for r, stores in ipairs(using) do
        if string.sub(DATA.rules[r], 1, 1) == who then
            local best = nil
            for _, s in ipairs(stores) do
                s.dist = host.distance(s)
                if best == nil or s.dist < best.dist then
                    best = s
                end
            end
            for _, i in ipairs(each(r)) do
                if i >= from and i <= to then
                    local o = sold[i]
                    if o == nil then
                        sold[i] = { #stores, best }
                    else
                        o[1] = o[1] + #stores
                        o[2] = best.dist < o[2].dist and best or o[2]
                    end
                end
            end
        end
    end
    for i = from, to do
        local got = own[who] ~= nil and own[who][i] == true
        if view == 3 or got == (view == 2) then
            local o = sold[i]
            local s = { id = "x-piece" .. i, name = name_of(i) or "...", cat = cat, x = 0, y = 0, z = 0, dist = 0, garment = true, icon = got and "check" or cat.icon, state = got and "closed" or "open" }
            if o == nil then
                s.nowhere, s.tag, s.note = true, "", "No store sells it. It may come from a mission, a gift or loot."
            else
                s.x, s.y, s.z = o[2].x, o[2].y, o[2].z
                s.tag = o[2].name .. (o[1] > 1 and " +" .. o[1] - 1 or "")
                s.note = "Closest store: " .. o[2].name .. (o[1] > 1 and ", and " .. o[1] - 1 .. " more." or ".")
            end
            if got then
                s.tag = "owned"
            elseif hidden[i] then
                s.tag, s.note = "not offered", o ~= nil and "It is on a store's list, but the game does not offer it. It does not count." or "The game does not offer it. It may be a leftover that nobody can get."
            end
            table.insert(list, s)
        end
    end
end

return clothes
