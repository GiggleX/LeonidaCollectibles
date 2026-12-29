"""For build_mod.py, last of all: what build 25 showed in the game."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    # A 64 bit answer comes as a text ("0x..."): the time of a magazine did, and was taken for no answer
    put('    return if ok and type(v) == "number" then v else nil\nend\n', '    return if ok and v ~= nil and type(v) ~= "boolean" then tonumber(v) else nil\nend\n')
    put('    parts.extras.next(next_page.lines', '    parts.extras.no_search = parts.wide.on()\n    parts.extras.next(next_page.lines')
    # Misc is the last page above the settings
    put('    table.insert(PAGES, parts.trophies.page)\n', '''    table.insert(PAGES, parts.trophies.page)
    for i, page in ipairs(PAGES) do
        if page.name == "Misc" then
            table.insert(PAGES, table.remove(PAGES, i) :: any)
            break
        end
    end
''')
    put('screen.is_open and (vise.input.is_down("ESCAPE")', 'screen.is_open and (parts.mouse.leaves() or vise.input.is_down("ESCAPE")')
    # Wyman's cars: how many places the game counts, all together and by car
    put('    local cars: { [any]: any } = {} -- the places of a car share their codes: asked once\n    for _, s in ipairs(cat.spots) do\n        if not found[s.id] then\n',
        '''    local cars: { [any]: any } = {} -- the places of a car share their codes: asked once
    local places_of: { [any]: number }, sum = {}, 0
    for _, s in ipairs(if cat.id == "wyman" then cat.spots else {}) do
        if places_of[s.codes] == nil then
            local _, n = parts.has_item(s, nil)
            places_of[s.codes] = n or 0
            sum += n or 0
        end
        s.left = if places_of[s.codes] > 0 and not found[s.id] then F("%d of %d done.", places_of[s.codes], #s.codes) else nil
        cat.parts = sum
    end
    for _, s in ipairs(cat.spots) do
        if not found[s.id] then
''')
    put('-- Whether the game has a record of this very one', '''-- How the entries of a list get their ticks: one text for the whole list, the same words for all of them.
local tracked: { [string]: any } = {}
function parts.tracking(id: string): any
    local cat = by_id[id]
    if cat == nil or cat.bare or cat.fixed or cat.shop or cat.wear ~= nil or id == "near" or cat == parts.search.cat then
        return nil
    elseif cat.steps then
        return { "i", "Partly automatic", "Most of these tick themselves. An entry says so when its tick is not certain. Tick the others by hand." }
    end
    local old, now = tracked[id], vise.perf.now_ms()
    if old ~= nil and now - old.at < 3000 and old.manual == set.manual then
        return old.note
    end
    local n, all, sure = 0, 0, 0
    for _, s: any in ipairs(cat.spots) do
        if parts.linked.loose[s.id] == nil then
            all += 1
            n += if s.mission or parts.recorded(s) then 1 else 0
            sure += if parts.certain(s) then 1 else 0
        end
    end
    local note = if n == 0 then { "i", "Tick by hand", "The mod can't read these from the game, so tick the ones you have yourself." }
        elseif n < all then { "i", "Partly automatic", F("%d of %d entries tick themselves. The mod can't read the others from the game, so tick those by hand.", n, all) }
        else { "i", "Ticks itself", "The game says for each entry whether you have it, also from before the mod. Something is missing or wrong? That is a bug: please send a report (Settings, Report a Problem)." }
    if sure > 0 and n == all and set.manual ~= true then
        table.insert(note, "Manual Ticks in Settings allows ticks by hand anyway.")
    end
    tracked[id] = { at = now, manual = set.manual, note = note }
    return note
end
-- Whether the game has a record of this very one''')
    put('end, recorded = function(s: any): boolean\n            return parts.recorded(s)\n', 'end, tracking = function(id: string): any\n            return parts.tracking(id)\n        end, recorded = function(s: any): boolean\n            return parts.recorded(s)\n')
    # A second copy of the mod: version 1.0.0 and CompletionistVI are on VISE's shared list of mods, later ones say so themselves
    put('    if parts.picture_hint and parts.load.done == true then', '''    if parts.twice ~= false and parts.load.done == true then
        parts.twice_for = (parts.twice_for or 0) + dt
        if parts.twice_for == dt then
            vise.events.emit("vise.ui_kit.mods", { kind = "hello", owner = "leonidacollectibles_look" }) -- those on the list answer
            vise.events.emit("leonidacollectibles_here", parts.token)
        elseif parts.twice_for > 3 then
            for _, name in ipairs(UI.mods()) do
                parts.twice = parts.twice or name == "Leonida Collectibles" or string.find(name, "^Completionist") ~= nil
            end
            if parts.twice then
                log("a second copy of this mod is running")
                UI.notify(L("This mod runs twice: another copy of it is installed too. Close the game and start install.bat again. It finds the copy and moves it away."), { title = "Leonida Collectibles" })
            end
            parts.twice = false
        end
    end
    if parts.picture_hint and parts.load.done == true then''')
    put('vise.on_tick(function(dt: number)\n', '''parts.token = tostring(vise.perf.now_ms()) .. tostring({})
vise.events.on("leonidacollectibles_here", function(token: any)
    if token ~= parts.token and parts.twice == nil then
        parts.twice = true
    end
end)
vise.on_tick(function(dt: number)
''')
    put('        if not wide.on() or parts.off["wide keys"] then\n            if parts.binds', '        if not wide.on() or parts.off["wide keys"] or parts.off["wide page"] then\n            if parts.binds')
    return x
