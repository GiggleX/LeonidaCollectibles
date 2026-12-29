"""For build_mod.py: ticks what was found before the mod was there, where the game says which one it is."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('near = require("leonidacollectibles_near"),', 'near = require("leonidacollectibles_near"), world = require("leonidacollectibles_world"), proof = require("leonidacollectibles_proof"),')
    # tables only needed while the entries are made: out of the module's box, or VISE keeps them for good
    put('local Draw, Input = UI.draw, UI.input\n', '''for _, name in ipairs({ "codes", "marks", "places" }) do
    local box = parts[name]
    parts[name], box[1] = box[1], nil
end
local Draw, Input = UI.draw, UI.input
''')
    put('        if key ~= nil then own.key = key end\n', '''        if key ~= nil then own.key = key end
        if by == nil then -- most of the 4,300 spots: a script has few steps at its start
        elseif by == "group" then
            own.group = parts.folds.group(s[5])
        elseif by == "set" then
            own.group = s.set
        elseif by == "codes" then
            own.codes = parts.world.codes(id)
        elseif by == "place" then
            own.place = parts.world.places[id]
        elseif parts.world.items[id] ~= nil then
            own.item = vise.joaat("document_membership_gym_" .. parts.world.items[id])
        end
''')
    put('    for i, s in ipairs(c.spots) do\n        local a = s.areas\n', '''    local by = ({ waink = "group", race = "set", challenge = "set", gym = "item", garage = "place", dive = "codes", wyman = "codes" } :: any)[cat.id]
    if by ~= nil and by ~= "group" and by ~= "set" then
        cat.items = parts.world.trust[cat.id]
        cat.sure = cat.items and cat.id ~= "wyman" -- only a whole car is certain
    end
    for i, s in ipairs(c.spots) do
        local a = s.areas
''')
    # the codes are with the entries now
    put('-- The stores: lists for the map and the menu, but nothing that counts for a percentage.\n', '''parts.codes, parts.marks, parts.places = nil, nil, nil -- all of it is with the entries now
-- Its codes are only used while they agree with the game's total. These are the ones without a certain place: asked, never ticked.
by_id.meteorite.prove = { 0xf141533c, 0xd6e3c981, 0xbb9f12f8, 0xe7996c30, 0xd2c8c38b, 0x159e8adc }
for id in pairs(parts.proof.groups) do
    by_id[id].proved = true
end
for _, id in ipairs({ "bank", "payday", "smash", "stickup", "drivethru" }) do
    by_id[id].sure = parts.world.trust.robbed
end

-- The stores: lists for the map and the menu, but nothing that counts for a percentage.
''')
    put('l.cat == "flamingo" or l.cat == "standout" then', 'l.cat == "flamingo" or l.cat == "standout" or l.cat == "book" or l.cat == "bottle" then')
    put('"meteorite", "sit", "egg", "scoop" }) do', '"meteorite", "sit", "egg", "scoop", "bottle" }) do')
    put('"art", "kirk", "wyman" }\n', '"art", "kirk", "wyman", "bottle" }\n')
    put('booksandmagazines = { "book" }', 'booksandmagazines = { "bookswap" }')
    put('for _, s in ipairs(cat.spots) do\n            more -= if found[s.id] then 1 else 0\n', 'for _, s in ipairs(cat.spots) do\n            more -= if parts.linked.counts(s.id, found) then 1 else 0\n')
    put('local function one_more(cat: any, near: number)\n    local s = nearest(cat, true)\n', '''local function one_more(cat: any, near: number)
    local s = if cat.prove or cat.id == "flamingo" then parts.without_code(cat) else nearest(cat, true)
''')
    put('-- The game counted one more: it is the closest spot, if you are there.\n', '''-- Before the codes of a list are used: they have to say as many as the game's total.
function parts.prove(cat: any)
    local n, all = 0, 0
    for _, h in ipairs(cat.live) do
        local f = ask("_COLLECTABLE_CATEGORY_GET_NUM_FOUND", "u32,u32->i32", h, 0)
        if f == nil then
            return
        end
        all += f
    end
    for _, s in ipairs(cat.spots) do
        if s.key ~= nil and (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key) or 0) > 0 then
            n += 1
        end
    end
    local placed = n
    for _, code in ipairs(cat.prove) do
        if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", code) or 0) > 0 then
            n += 1
        end
    end
    cat.proof = n == all
    log(string.format("check: %s: %d by code (%d with a certain place), the game's total %d%s", cat.id, n, placed, all, if cat.proof then "" else ": the codes are left out"))
end
-- The closest one the game has no code for: the others say it themselves.
function parts.without_code(cat: any): Spot?
    local best, best_d = nil :: Spot?, math.huge
    for _, s in ipairs(cat.spots) do
        if not found[s.id] and ((s :: any).key == nil or cat.proof == false) then
            local d = distance(s, true)
            if d < best_d then
                best, best_d = s, d
            end
        end
    end
    return best
end

-- The game counted one more: it is the closest spot, if you are there.
''')
    put('    if cat.seen ~= nil and n == cat.seen + 1 then\n        one_more(cat, 120) -- gyms are big\n', '    if cat.seen ~= nil and n == cat.seen + 1 and not cat.fresh then\n        one_more(cat, 120) -- gyms are big\n')
    put('function parts.met(cat: any, code: number): boolean\n', '''-- Gym memberships: an item in the player's inventory. Garages: a flag of their place. Wrecks and cars: all of their codes.
function parts.has_item(s: any, bag: any): (boolean, number?)
    if s.place ~= nil then
        local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", s.place)
        return ok and type(flags) == "number" and bit32.band(flags, 0x80) ~= 0, if ok then flags else nil
    elseif s.codes ~= nil then
        local n = 0
        for _, code in ipairs(s.codes) do
            n += if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", code) or 0) > 0 then 1 else 0
        end
        return n == #s.codes, n
    elseif s.item ~= nil and bag ~= nil then
        local ok, n = pcall(vise.native.call, "0x0368842118780FA2", "u64,u64,u64->i32", bag, s.item, 0)
        return ok and type(n) == "number" and n > 0
    end
    return false
end
function parts.sync_items(cat: any)
    local bag = if cat.id == "gym" then parts.carried() else nil
    local cars: { [any]: any } = {} -- the places of a car share their codes: asked once
    for _, s in ipairs(cat.spots) do
        if not found[s.id] then
            local has, n = cars[s.codes or 0], nil
            if has == nil then
                has, n = parts.has_item(s, bag)
                if cat.id == "wyman" then
                    cars[s.codes] = has
                end
            end
            if has then
                found[s.id], s.left = true, nil
                cat.fresh = true
            elseif cat.id == "dive" then
                s.left = if n > 0 then string.format("%d of %d done.", n, #s.codes) else nil
            end
        end
    end
end
-- Is this challenge of the game done? The game's own scripts ask like this, but with other sets: leonidacollectibles_proof only believes it
-- when the answers add up to the game's total. One failure, and it is not asked again.
function parts.goal(set: number, goal: number): boolean?
    if parts.no_goals then
        return nil
    end
    local ok, on = pcall(vise.native.call, "0x964F8E147088502A", "u32,u32->b", set, goal)
    if not ok then
        parts.no_goals = true
        log("check: challenge: the game can't be asked: " .. string.sub(tostring(on), 1, 120))
        return nil
    end
    return on == true
end
-- Lists whose marks are only believed while they agree with the game's total (leonidacollectibles_proof). Its lines wait for the log's turn.
function parts.sync_proved(cat: any)
    local n = parts.proof.sync(cat, parts.mark_value, parts.goal, found, function(text: string)
        table.insert(parts.says, text)
    end)
    parts.fell = parts.fell or cat.seen ~= nil and n < cat.seen
    cat.seen = n
end
function parts.met(cat: any, code: number): boolean
''')
    # magazines and books: each title by its code, and there are 27 of them (the game's own list has 45)
    put('    local before = cat.seen\n    cat.seen, cat.total = n, all\n', '''    if cat.id == "book" then
        all, cat.fresh = #parts.linked.titles, parts.linked.read(parts.read_title, found)
    end
    local before = cat.seen
    cat.seen, cat.total = n, all
''')
    put('-- The game counted one more: it is the closest spot, if you are there.\n', '''-- A magazine, book or comic. A magazine has up to three issues, and the running game only knows their codes, not its own: any of them will do.
function parts.read_title(code: number, issues: { number }?): boolean
    for _, c in ipairs(issues or { code }) do
        if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", c) or 0) > 0 then
            return true
        end
    end
    return false
end
-- The game counted one more: it is the closest spot, if you are there.
''')
    # robberies: the place itself says when everything was taken
    put('''            if robbed and n > 0 then
                table.insert(begun, s)
''', '''            if robbed and parts.world.trust.robbed and parts.robbed_all(s.marks[1][2]) then
                table.insert(begun, s)
                found[s.id] = true
            elseif robbed and n > 0 then
                table.insert(begun, s)
''')
    put('all > 0 and all == #begun then', 'all > 0 and all == #begun and not cat.sure then') # an equal total is no proof
    put('parts.robberies = {', '''-- 0x80000: something was taken here. 0x80: everything the game asks for. Places that were never robbed can have the second one alone.
function parts.robbed_all(place: number): boolean
    local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", place)
    return ok and type(flags) == "number" and bit32.band(flags, 0x80080) == 0x80080
end
parts.robberies = {''')
    put('    if cat.marked or cat.keyed or cat.live ~= nil', '    if cat.proved or cat.items or cat.marked or cat.keyed or cat.live ~= nil')
    put('''function parts.sync_list(cat: any)
    if cat.marked then
''', '''function parts.sync_list(cat: any)
    if cat.proved then
        parts.safe("marks: " .. cat.id, parts.sync_proved, cat)
    elseif cat.items then
        cat.fresh, cat.fresh_near = cat.fresh_near == true, nil
        parts.sync_items(cat)
    end
    if cat.prove and cat.proof == nil then
        parts.prove(cat)
    end
    if cat.marked then
''')
    put('''cat.fresh_near == true, nil -- found by its own code since the last count: not "one more"
        sync_keyed(cat)
''', '''cat.fresh_near == true, nil -- found by its own code since the last count: not "one more"
        if not cat.prove or cat.proof then
            sync_keyed(cat)
        end
''')
    put('''    few.spots = spots
    if cat.marked then
''', '''    few.spots = spots
    if cat.proved then
        parts.sync_list(cat) -- a few marks, and they only count together
    elseif cat.items then
        few.fresh = nil
        parts.sync_items(few)
        cat.fresh_near = cat.fresh_near or few.fresh
    elseif cat.prove and not cat.proof then
        return
    elseif cat.marked then
''')
    put('        cat.seen, cat.waiting = nil, true\n', '        cat.seen, cat.proof, cat.waiting = nil, nil, true\n')
    put('    parts.needs.forget()\n    parts.sets.reset()\n', '    parts.needs.forget()\n    parts.ask_at, parts.gang_at = nil, nil\n    parts.world.reset()\n    parts.proof.reset()\n    parts.sets.reset()\n')
    put(' or own.marks ~= nil and own.marks[1][1] ~= "robbed"\nend\n', ' or own.marks ~= nil and (own.marks[1][1] ~= "robbed" or own.cat.sure == true) or (own.item ~= nil or own.place ~= nil or own.codes ~= nil) and own.cat.sure == true\nend\n')
    put('function parts.recorded(s: Spot): boolean\n    local own: any = s\n', '''function parts.recorded(s: Spot): boolean
    local own: any = s
    if own.cat.id == "book" then
        return true
    elseif own.key ~= nil and own.cat.proof == false or parts.linked.loose[s.id] ~= nil then
        return false
    elseif own.cat.proved then
        return parts.proof.ticks(s)
    end
''')
    put('local note = s.note or parts.linked.notes[id]', 'local note = parts.linked.loose[id] or s.note or parts.linked.notes[id]')
    # places that count for nothing: no tick
    put('    if own.shop or own.garment or own.mission then\n        return "auto"\n', '    if own.shop or own.garment or own.mission then\n        return "auto"\n    elseif parts.linked.loose[s.id] ~= nil then\n        return "none"\n')
    put('    local c, on = s.cat, not parts.linked.got(s.id, found)\n', """    local c, on = s.cat, not parts.linked.got(s.id, found)
    if parts.linked.loose[s.id] ~= nil then
        UI.notify(L(parts.linked.loose[s.id]), { title = s.name })
        return
    end
""")
    # Races that start at the same place share an icon
    put('local function shade_all(cat: any, view: number)\n', """function parts.same_place(list: { any }, s: any): boolean
    for _, o in ipairs(list) do
        if o.x == s.x and o.y == s.y then
            return true
        end
    end
    return false
end
-- list: by distance, so the same place comes in a row
function parts.one_icon(list: { any })
    for i = #list, 2, -1 do
        if list[i].x == list[i - 1].x and list[i].y == list[i - 1].y then
            table.remove(list, i)
        end
    end
end
local function shade_all(cat: any, view: number)
""")
    put('if not s.nowhere and (found[s.id] == true) == want and (if want then view ~= 1 else view ~= 2) then\n', 'if not s.nowhere and (found[s.id] == true) == want and (if want then view ~= 1 else view ~= 2) and (cat.id ~= "race" or not parts.same_place(spots, s)) then\n')
    put("""            s.dist = distance(s)
            table.insert(left, s)
        end
    end
    table.sort(left, function(a: Spot, b: Spot)
        return if a.dist == b.dist then a.id < b.id else a.dist < b.dist
    end)
    local at, spots = {}, {}
    for i = 1, math.min(set.shown, #left) do
""", """            s.dist = distance(s)
            table.insert(left, s)
        end
    end
    table.sort(left, function(a: Spot, b: Spot)
        return if a.dist == b.dist then a.id < b.id else a.dist < b.dist
    end)
    parts.one_icon(left)
    local at, spots = {}, {}
    for i = 1, math.min(set.shown, #left) do
""")
    put('    local at, spots = {}, {}\n    for i = 1, math.min(ALL_MOST, #left) do\n', '    parts.one_icon(left)\n    local at, spots = {}, {}\n    for i = 1, math.min(ALL_MOST, #left) do\n')
    put('and not s.nowhere and table.find(best, s) == nil then', 'and not s.nowhere and not parts.same_place(best, s) then')
    # lists under headings, each with its own switch
    put('    set.waink_sets = not (type(saved) == "table" and saved.waink_sets == false)\n', """    for _, id in ipairs(parts.folds.ids) do
        set[id .. "_sets"] = not (type(saved) == "table" and saved[id .. "_sets"] == false)
    end
""")
    put('    parts.folds.off.card, parts.folds.off.waink = set.card_sets == false or nil, set.waink_sets == false or nil\n', """    parts.folds.off.card = set.card_sets == false or nil
    for _, id in ipairs(parts.folds.ids) do
        parts.folds.off[id] = set[id .. "_sets"] == false or nil
    end
""")
    put('    if parts.hover.dirty then\n', '''    if not PS5 and parts.load.done == true and has_pos and vise.native.available() then
        parts.safe("opened containers", parts.world.tick, dt)
        if parts.near_check + dt < 0.45 and check + dt < 0.45 and not parts.count_due then -- never in a tick with other work
            parts.safe("codes", parts.would_tick)
        end
    end
    if parts.hover.dirty then
''')
    put('local check, shade_check = 0, 0\n', '''-- For the log, after each load: what the game says about places whose rule was only checked in one save. One list a tick.
parts.asked = { "bank", "payday", "smash", "stickup", "drivethru", "garage", "dive", "wyman", "bookswap", "book", "gang", "standout", "variant", "jump", "base", "bridge", "knife" }
parts.says = {} -- lines for the log
parts.fresh = {}
for id in string.gmatch("s-applesauce-bobcat s-audacity-sanchez s-axanthic-transgressor s-brets-rebel s-class-act-comet s-emancipator-stallion s-final-chapter-avarus s-highwayman-sanchez s-holdout-sungrazer "
    .. "s-memorial-sanchez s-midnight-sun-avarus s-monarch-avarus s-obsidian-sovereign s-preziosa-cheetah s-cheetah-1010", "%S+") do
    parts.fresh[id] = true
end
function parts.would_tick()
    if #parts.says > 0 then
        for _ = 1, math.min(8, #parts.says) do -- VISE drops what is over 16 lines a tick
            log(table.remove(parts.says, 1))
        end
        return
    end
    local id = parts.asked[parts.ask_at or 1]
    if id == nil then
        return
    end
    if id == "gang" then -- all the game keeps of each: four a tick
        local spots, from = by_id.gang.spots, parts.gang_at or 1
        for i = from, math.min(from + 3, #spots) do
            local owner = spots[i].marks[1][3]
            local one = { string.format("check: gang: %08x cleared %d seen %d hits %d items %d, slots", owner, parts.mark_value({ 0x7b9f9321, 0, owner }), parts.mark_value({ 0xc0e2f2f6, 0, owner }), parts.mark_value({ 0x5ed90554, 0, owner }), parts.mark_value({ 0x76e7fda9, 0, owner })) }
            for _, slot in ipairs({ 0x1a4b1e08, 0x28c1baf5, 0x76fb5767, 0x8544f3fa }) do
                table.insert(one, string.format("%d:%08x", parts.mark_value({ 0x0e3a164e, slot, owner }), parts.mark_value({ 0x6112a557, slot, owner }) % 4294967296))
            end
            table.insert(parts.says, table.concat(one, " "))
        end
        parts.gang_at = if from + 4 > #spots then nil else from + 4
        if parts.gang_at ~= nil then
            return
        end
    end
    parts.ask_at = (parts.ask_at or 1) + 1
    if id == "gang" then
        return
    end
    local cat, out, seen = by_id[id], {}, {}
    if id == "standout" then -- those whose codes nobody has seen in a game yet
        for _, s in ipairs(cat.spots) do
            if parts.fresh[s.id] and found[s.id] and not ticked[s.id] then
                table.insert(out, s.id)
            end
        end
    elseif cat.done ~= nil then -- a kind of stunt: as many ticks as the game's total?
        local n = parts.mark_value({ 0x44c9b543, ({ jump = 0x3cd8dd9f, base = 0x28d2173e, bridge = 0x25370910, knife = 0xb3591c66 } :: any)[id], 0x5b5eeffe })
        table.insert(out, string.format("%d ticks, the game's total %d%s", cat.found, n, if n == cat.found then "" else ": they differ"))
    elseif id == "book" then -- the titles the game does not say yes to, and what it says instead: how many, when
        for _, t in ipairs(parts.linked.titles) do
            if not parts.read_title(t[1], t.issues) then
                table.insert(out, string.format("%08x", t[1]))
            end
        end
    elseif id == "variant" then -- which way: the game's own list of weapons (L), its number of collected ones (C), or carried (I)
        for _, s: any in ipairs(cat.spots) do
            local c = s.names ~= nil and s.names[1]
            if found[s.id] and c then
                table.insert(out, string.sub(s.id, 3) .. (if parts.in_its_list(5, c) then "L" else "") .. (if is_done(cat.base, c) then "C" else ""))
            end
        end
    elseif id == "bookswap" then -- as many as the game's total?
        for _, s in ipairs(cat.spots) do
            if (ask("_COLLECTABLE_GET_NUM_FOUND", "u32->i32", s.key) or 0) > 0 then
                table.insert(out, s.id)
            end
        end
    end
    for _, s: any in ipairs(if cat.sure or cat.items or id == "wyman" then cat.spots else {}) do
        if s.codes ~= nil then
            local _, name = parts.world.codes(s.id)
            if not seen[name] then
                seen[name] = true
                local _, n = parts.has_item(s, nil)
                table.insert(out, string.format("%s=%d/%d", name, n or 0, #s.codes))
            end
        elseif s.place ~= nil or s.marks ~= nil and s.marks[1][1] == "robbed" then
            local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", s.place or s.marks[1][2])
            if ok and type(flags) == "number" and (s.place ~= nil or bit32.band(flags, 0x80080) ~= 0) then -- robberies: only those with one of the two marks
                table.insert(out, string.format("%s=%x", s.id, flags))
            end
        end
    end
    local what = if id == "book" then "titles the game says no to" elseif id == "variant" then "L in the game's list, C collected" elseif id == "bookswap" or cat.done ~= nil then "the game says" elseif id == "standout" then "new codes the game says yes to" elseif cat.items or cat.sure then "the game says" else "not used, but the game says"
    for from = 1, math.max(1, #out), 6 do
        table.insert(parts.says, string.format("check: %s: %s: %s", id, what, table.concat(out, " ", from, math.min(from + 5, #out))))
    end
end

parts.world.use({ spots = by_id.scoop.spots, found = found, log = log, base = function(): number?
    return parts.hover.base -- only set when the game is the build the addresses are from
end, player = function(): (number?, number?)
    return px, py
end, tick = function(new: { any }, old: boolean)
    for _, s in ipairs(new) do
        found[s.id], ticked[s.id], parts.unsure[s.id] = true, true, true
    end
    save_ticks()
    recount()
    log(if old then #new .. " opened containers from before ticked: they are in the game's list" else new[1].id .. " ticked: the game says that it was opened, and you are beside it")
end })

local check, shade_check = 0, 0
''')
    return x
