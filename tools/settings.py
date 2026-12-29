"""For build_mod.py: Hide Extras on the map too, Reset Settings and UI Scale."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    # Hide Extras: the lists leave the map as well, and are remembered (leonidacollectibles_extras)
    put('''        parts.card_lines = {}
    end
    overall = stat''', '''        parts.card_lines = {}
        parts.extras.map()
    end
    overall = stat''')
    put('''    parts.last_time = table.clone(out)
''', '''    parts.last_time = table.clone(out)
    table.move(parts.extras.aside, 1, #parts.extras.aside, #out + 1, out)
''')
    put('''    for _ = 1, #parts.last_time do
        table.insert(parts.jobs, function()''', '''    parts.bring(#parts.last_time)
end
function parts.bring(n: number)
    for _ = 1, n do
        table.insert(parts.jobs, function()''')
    put('''            if line == ALL and shade_index(ALL) == nil then
                shade_everything()
''', '''            if line == ALL and shade_index(ALL) == nil then
                shade_everything()
            elseif parts.extras.away(id) then
                table.insert(parts.extras.aside, line)
''')
    put('                table.clear(parts.last_time) -- not those of last time either\n', '                table.clear(parts.last_time) -- not those of last time either\n                table.clear(parts.extras.aside)\n')
    put('            if by_id[id] ~= nil then\n                table.insert(out, by_id[id].spots)', '            if by_id[id] ~= nil and not parts.extras.away(id) then\n                table.insert(out, by_id[id].spots)')
    # Before the lists of last time are back on the map, the minimap would show all kinds, and most of that would go again.
    put('''    mini_wait = 0
    local most = MINI_MOST
''', '''    if #parts.last_time > 0 then
        return
    end
    mini_wait = 0
    local most = MINI_MOST
''')
    put('''-- What they are picked from: the lists''', '''parts.extras.use({ shades = shades, off = unshade, mini = mini_clear, back = function(lines: { string })
    table.move(lines, 1, #lines, #parts.last_time + 1, parts.last_time)
    if bring_back < 1 then -- else they come with those of last time
        parts.bring(#lines)
    end
end })

function parts.reset_settings() -- everything as after the first install. Ticks, revealed missions and the lists on the map stay.
    parts.read_settings(nil)
    set.stores = 1
    parts.apply_settings()
    parts.binds.refresh()
    use_glyphs()
    parts.use_keys()
    parts.pages_changed(parts.pages.reset) -- saves them too
    mini_clear()
    parts.pages_due, parts.redraw, parts.redraw_hint = true, 0.3, true
    log("settings: all back to default")
    UI.notify(L("All settings are back to default."), { title = L("Reset Settings") })
end

-- What they are picked from: the lists''')
    # Reset Settings
    put('do\n    local saved = vise.storage.get("settings")\n', 'function parts.read_settings(saved: any)\n')
    put('''use_language(if set.lang ~= "auto" then set.lang else "en") -- the game is asked on the first ticks
LOOK.use(set.theme)
PINS.rows(set.rows)
for id in pairs(parts.colours.start) do
    PINS.colour(id, parts.colours.rgb[set["colour_" .. id]])
end
''', '''function parts.apply_settings()
    use_language(if set.lang ~= "auto" then set.lang else parts.game_lang or "en") -- the game is asked on the first ticks
    LOOK.use(set.theme)
    PINS.rows(set.rows)
    for id in pairs(parts.colours.start) do
        PINS.colour(id, parts.colours.rgb[set["colour_" .. id]])
    end
end
parts.read_settings(vise.storage.get("settings"))
parts.apply_settings()
''')
    put('    table.insert(lines, { name = "Leonida Collectibles", fixed', '''    table.insert(lines, { name = "Reset Settings", hint = "Puts every setting and keybind back to default. Your ticks stay.", action = "reset" })
    table.insert(lines, { name = "Leonida Collectibles", fixed''')
    put('            elseif line.action == "search" then\n', '''            elseif line.action == "reset" then
                parts.ask(L("Your ticks stay as they are."), true, "Settings", parts.reset_settings)
                parts.asking.title, parts.asking.verb = "Reset all settings?", "Reset"
            elseif line.action == "search" then
''')
    put('L(if ask.on then "Tick as found?" else "Remove this tick?")', 'L(ask.title or if ask.on then "Tick as found?" else "Remove this tick?")')
    put('{ "accept", if ask.on then "Tick" else "Remove" }', '{ "accept", ask.verb or if ask.on then "Tick" else "Remove" }')
    # UI Scale
    put('    { id = "sort", name = "Sort Lists"', '''    { id = "scale", name = "UI Scale", start = 100, hint = "How large the wide menu and the hover cards are. Never larger than the screen.",
        choices = { { 75, "75%" }, { 100, "100%" }, { 125, "125%" } } },
    { id = "sort", name = "Sort Lists"''')
    put('if SETTINGS[i].id == "teleport"', 'if SETTINGS[i].id == "scale" or SETTINGS[i].id == "teleport"')
    # the menu's own keys: their rows are made in leonidacollectibles_binds
    a = x.index('parts.menu_choices = {'); x = x[:a] + x[x.index('\n', a) + 1:]
    a = x.index('    { id = "extra_key", name = "Nearest"'); b = x.index('    { id = "size", name = "Circle Size"', a); x = x[:a] + x[b:]
    put('local PS5 = (vise :: any).platform == "ps5"\n', 'parts.binds.add(SETTINGS)\nlocal PS5 = (vise :: any).platform == "ps5"\n')
    assert 'menu_choices' not in x
    return x
