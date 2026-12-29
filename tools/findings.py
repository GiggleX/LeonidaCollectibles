"""For build_mod.py: the switch for the missables, the Misc page, what the search looks through, the ways out of the menu,
and places that are only kept for what was really just collected."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    # Missables: off takes the page and its messages away. What was found or missed is still followed.
    put('    { id = "warn", name = "Missables: Warning"', '''    { id = "missables", name = "Missables", start = true, choices = { { true, "On", "The Missables page, and messages before something closes for good." },
        { false, "Off", "No page and no messages. The mod still follows them, so all is up to date when you turn this on again." } } },
    { id = "warn", name = "Missables: Warning"''')
    put('or s.id == "complete" or s.id == "hide_extras"\n', 'or s.id == "complete" or s.id == "hide_extras" or s.id == "missables"\n')
    put('''        parts.pages.story = set.story == true
    elseif parts.pages.story ~= (set.story == true) then
        parts.pages_changed(function()
            parts.pages.show_story(set.story == true)
''', '''        parts.pages.story, parts.pages.missables = set.story == true, set.missables ~= false
    elseif parts.pages.story ~= (set.story == true) or parts.pages.missables ~= (set.missables ~= false) then
        parts.pages_changed(function()
            parts.pages.show_story(set.story == true, set.missables ~= false)
''')
    put('        parts.missed.warn(0.5)\n', '''        if set.missables == false then
            parts.missed.hush()
        else
            parts.missed.warn(0.5)
        end
''')
    put('parts.whole.use({ ', 'parts.whole.use({ set = set, ')
    # Misc
    put('Collectibles = "card", Activities', 'Collectibles = "card", Misc = "map", Activities')
    # the search looks through the clothes, the stores and the missables too
    put('return cat.missions == true and (set.story ~= true or s ~= nil and not parts.missions.open(s))\nend\n', '''if s ~= nil and s.what ~= nil then
        return set.missables == false or parts.missed.hidden(s) or parts.missed.gone(s)
    end
    return cat.missions == true and (set.story ~= true or s ~= nil and not parts.missions.open(s))
end
parts.menu.clothes = parts.clothes
parts.menu.lists = table.clone(cats)
for _, more in ipairs({ parts.clothes.cats, parts.missed.cats }) do
    for _, cat in ipairs(more :: { any }) do
        table.insert(parts.menu.lists, cat)
    end
end
''')
    put('function screen._closed(self: any)\n', 'function screen._closed(self: any)\n    parts.search.leave()\n')
    # The game's pause menu or VISE's own opens: this menu closes. It would keep the mouse and the keys otherwise.
    put('''    if not PS5 and Input.combo("leonidacollectibles-" .. set.key, set.key, nil) then
        UI.toggle_open(screen)
    end
''', '''    if not PS5 and Input.combo("leonidacollectibles-" .. set.key, set.key, nil) then
        UI.toggle_open(screen)
    elseif not PS5 and screen.is_open and (vise.input.is_down("ESCAPE") or vise.input.is_down("F4") or vise.input.pad_is_down("START")) then
        UI.toggle_open(screen)
    end
''')
    # VISE's own window shows no pictures (GitHub issue 2): said once, with the way out
    put('        parts.safe("cards", parts.hover.frame, parts.with)\n', '''        parts.safe("pictures", function()
            if parts.notice.no_pictures(vise.ui, vise.perf.now_ms()) then
                parts.picture_hint = true
                log("no picture can be drawn: VISE draws in its own window (frame_gen_compat in vise.ini)")
            end
        end)
        parts.safe("cards", parts.hover.frame, parts.with)
''')
    put('    parts.notice.tick(dt)\n', '''    if parts.picture_hint and parts.load.done == true then -- after the message about the loading
        parts.picture_hint = nil
        UI.notify(L("Pictures can't be shown with your current VISE setting. Set frame_gen_compat = off in vise.ini and restart the game. This may turn off frame generation."), { title = "Leonida Collectibles" })
    end
    parts.notice.tick(dt)
''')
    # A place is where something was just collected. What a loaded save brings along was not: nothing is kept for a minute then,
    # and a place that three things or more share came from such a load.
    put('local function keep_place(s: Spot)\n', '''parts.keep_from = 0
local function keep_place(s: Spot)
    if parts.keep_from == 0 or vise.perf.now_ms() < parts.keep_from then
        return
    end
''')
    put('    parts.load = { since = 0, step = 0, redraw = true }', '    parts.keep_from = vise.perf.now_ms() + 60000\n    parts.load = { since = 0, step = 0, redraw = true }')
    put('''            places[id] = x .. "," .. y
        end
    end
''', '''            places[id] = x .. "," .. y
        end
    end
    local at: { [string]: number } = {}
    for _, p in pairs(places) do
        at[p] = (at[p] or 0) + 1
    end
    for id, p in pairs(table.clone(places)) do
        if at[p] >= 3 then
            places[id] = nil
        end
    end
''')
    return x


def tabs(x):
    """The last step: a tab for each four spaces a line begins with. The game's Luau reads both, and the file has to stay small."""
    assert '[[' not in x and '[=' not in x and '--[' not in x
    out = []
    for l in x.split('\n'):
        n = len(l) - len(l.lstrip(' ')); out.append('\t' * (n // 4) + ' ' * (n % 4) + l[n:])
    return '\n'.join(out)
