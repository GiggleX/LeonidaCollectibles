"""For build_mod.py, last of all: what build 26 showed in the game."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('proof = require("leonidacollectibles_proof"),', 'proof = require("leonidacollectibles_proof"), check = require("leonidacollectibles_check"),')
    # Magazines and books: once every title the game counts was read by name, its answers are certain
    put('parts.linked.read(parts.read_title, found)\n    end\n', '''parts.linked.read(parts.read_title, found)
        local says = 0
        for _, t in ipairs(parts.linked.titles) do
            says += if parts.read_title(t[1], t.issues) then 1 else 0
        end
        parts.SURE.book = says == n
        if cat.says ~= says then
            cat.says = says
            log(string.format("check: book: %d titles by name, the game counts %d", says, n))
        end
    end
''')
    put('string.gmatch("card flamingo hoop meteorite', 'string.gmatch("sit bookswap card flamingo hoop meteorite')
    # The list says how it ticks. That the setting is there is said at the setting.
    put('''    if sure > 0 and n == all and set.manual ~= true then
        table.insert(note, "Manual Ticks in Settings allows ticks by hand anyway.")
    end
''', '')
    put('    local n, all, sure = 0, 0, 0\n', '    local n, all = 0, 0\n')
    put('            sure += if parts.certain(s) then 1 else 0\n', '')
    # Ticks by hand against the game's answers (leonidacollectibles_check)
    put('parts.world.use({ spots = by_id.scoop.spots,', '''function parts.still_there(list: any, spots: { any }): any -- asks the game again about these: which of them it has
    local has: { [string]: boolean }, all, ids = {}, {}, {}
    if list.prove and not list.proof then -- its codes don't agree with the game's total, or weren't compared yet
        for _, s in ipairs(spots) do
            has[s.id] = true
        end
        return has
    end
    for _, s in ipairs(spots) do
        for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do
            found[id] = nil
            table.insert(ids, id)
            table.insert(all, if id == s.id then s else parts.spot_of(id))
        end
    end
    local keep_from, near = parts.keep_from, list.fresh_near
    parts.keep_from = 0 -- not found just now: no place to keep
    local ok, why = pcall(function()
        if list.id == "missables" then
            parts.missed.look()
        elseif list.id == "book" then
            parts.linked.read(parts.read_title, found)
        else
            parts.sync_some(list, all)
        end
    end)
    parts.keep_from, list.fresh_near = keep_from, near
    if not ok then
        log("ticks: " .. list.id .. " could not be compared: " .. tostring(why))
    end
    for _, s in ipairs(spots) do
        has[s.id] = not ok
        for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do
            has[s.id] = has[s.id] or found[id] == true
        end
    end
    for _, id in ipairs(ids) do
        found[id] = true -- as it was: only a second no takes the tick away
    end
    -- A list the game has not said a single yes for may as well be one it can't be asked about now
    local yes = list.id == "missables"
    for _, s in ipairs(list.spots) do
        yes = yes or has[s.id] == true or found[s.id] == true and not ticked[s.id]
    end
    if not yes then
        for _, s in ipairs(spots) do
            has[s.id] = true
        end
        if not list.mute then
            list.mute = true
            log(string.format("ticks: %s: %d by hand stay, the game says yes to none of the list", list.id, #spots))
        end
    end
    return has
end
parts.check.use({ ticked = ticked, still = parts.still_there, certain = function(s: any): boolean
    return parts.certain(s)
end, group = function(s: any): { string }
    return parts.linked.group(s.id) or { s.id }
end, lists = function(): { any }
    if parts.compared == nil then
        parts.compared = table.clone(synced)
        table.insert(parts.compared, { id = "missables", spots = parts.missed.spots })
    end
    return parts.compared
end, ready = function(): boolean
    return set.manual ~= true and overall ~= nil and has_pos and parts.load.done == true and (parts.story_ready or 0) > 20
end, remove = function(ids: { string }, list: any)
    local slot = "ticks_before" .. tostring(parts.saves.cur or "")
    if vise.storage.get(slot) == nil then -- how they were before the first one was taken away
        local all = {}
        for id in pairs(ticked) do
            table.insert(all, id)
        end
        table.sort(all)
        if not parts.keep_lines(slot, all) then
            return -- no copy, no change
        end
    end
    for _, id in ipairs(ids) do
        found[id], ticked[id] = nil, nil
        table.insert(parts.says, string.format("ticks: %s: %s was ticked by hand, the game says no twice: taken away", list.id, id))
    end
    parts.version += 1
    save_ticks()
    parts.count_due, parts.count_step = true, nil
end })
function parts.compare(dt: number)
    local n = parts.check.tick(dt)
    if n ~= nil then
        UI.notify(F("Ticks taken away because the game says no: %d. vise.log names them.", n), { title = "Leonida Collectibles" })
    end
end
parts.world.use({ spots = by_id.scoop.spots,''')
    put('            parts.safe("codes", parts.would_tick)\n', '            parts.safe("codes", parts.would_tick)\n            parts.safe("compare", parts.compare, dt)\n')
    put('    parts.world.reset()\n    parts.proof.reset()\n', '    parts.world.reset()\n    parts.check.reset()\n    parts.proof.reset()\n')
    # "Also near this place": only lists that are on the map
    put('parts.near.use({ lists = synced, all = cats, found = found,', '''function parts.on_the_map(cat: any): boolean
    return shade_index("list-" .. cat.id) ~= nil or shade_index(ALL) ~= nil
end
parts.near.use({ lists = synced, all = cats, found = found, shown = parts.on_the_map,''')
    put('''version = function(): number
            return parts.version
        end''', '''version = function(): number -- another one after a tick by hand, and when other lists are on the map
            local n = parts.version
            for _, s in ipairs(shades) do
                n += 10000 * (if s.cat ~= nil then s.cat.total + 1 else 1)
            end
            return n
        end''')
    # The card counts like the line in the menu: one number and bar in the colour of the mode
    a = x.index('    local of_set, n, all = parts.folds.count(s, found)\n    if of_set ~= nil then\n        return { name = L(of_set)'); b = x.index('parts.needs.use({ lists = by_id,', a)
    x = x[:a] + '''    if parts.card_lines[cat.id] == nil then
        for _, page in ipairs(PAGES) do
            for _, l: any in ipairs(page.lines) do
                if l.cat == cat.id and l.set == nil and not l.kind and not parts.card_lines[cat.id] then
                    parts.card_lines[cat.id] = l
                end
            end
        end
        parts.card_lines[cat.id] = parts.card_lines[cat.id] or parts.extras.line_of(cat.id) -- hidden with the extras
    end
    local l = parts.card_lines[cat.id]
    if l then
        parts.whole.line(l) -- with what was ticked on the map just now
    end
    return parts.whole.card(l or nil, parts.extras.all(set), parts.extras.hidden(set), L, parts.wide.short, parts.folds.count(s, found))
end
''' + x[b:]
    # VODKA's own keys
    for keys in ('{ "F3", "F3" }, { "F6", "F6" }, { "F8", "F8" }, { "F9", "F9" }, { "F11", "F11" }, { "HOME", "Home" }, { "END", "End" } } },\n    { id = "pad"', '{ "F3", "F3" }, { "F6", "F6" }, { "F8", "F8" }, { "F9", "F9" }, { "F11", "F11" }, { "HOME", "Home" }, { "END", "End" } } },\n    { id = "near_pad"'):
        put(keys, keys.replace('{ "F6", "F6" }, { "F8", "F8" }, { "F9", "F9" }, { "F11", "F11" }', '{ "F7", "F7" }'))
    put('{ "N", "N" }, { "F9", "F9" }, { "off", "Off" }', '{ "N", "N" }, { "F7", "F7" }, { "off", "Off" }')
    put('''            if own ~= nil then
                set[s.id] = own
            end
''', '''            if own ~= nil then
                set[s.id] = own
            elseif parts.binds.listen.VODKA[v] then -- it was allowed before: back to the start, and the player is told
                parts.moved = parts.moved or {}
                table.insert(parts.moved, v)
                log("keybinds: " .. s.id .. " was " .. v .. ", which VODKA uses itself: " .. tostring(s.start) .. " again")
            end
''')
    put('    if #parts.binds.listen.trouble > 0 then\n        UI.notify(', '''    if parts.moved ~= nil then
        UI.notify(F("VODKA uses %s itself, so your shortcut on it is back to its first key. The menu opens with %s. You can pick other keys in the settings.", table.concat(parts.moved, ", "), parts.open_button()), { title = L("Keybinds") })
        parts.moved = nil
        parts.keep_settings()
    end
    if #parts.binds.listen.trouble > 0 then
        UI.notify(''')
    return x
