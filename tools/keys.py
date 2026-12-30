"""For build_mod.py: any key or button for every action, the player's own file for them, the teleport on the map's cards,
and messages about missables that lead to their entry when the menu is opened."""
import re
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    # what may be saved: the choices of the settings, and any other key or button
    put('''                set[s.id] = v
            end
        end
    end
''', '''                set[s.id] = v
            end
        end
        if v ~= nil and set[s.id] ~= v and parts.binds.own(s.id) then
            local own = parts.binds.listen.read(s.id, v, parts.binds.in_menu(s.id))
            if own ~= nil then
                set[s.id] = own
            end
        end
    end
    if not PS5 then -- lib/leonidacollectibles_keys.luau: what is new in it counts
        local new, now = parts.binds.listen.file(parts.keys_there, parts.keys_file, parts.binds.names(), if type(saved) == "table" then saved.file_keys else nil, parts.binds.in_menu)
        set.file_keys = now
        for id, value in pairs(new) do
            set[id] = value
            log("keybinds: from the file: " .. id .. " " .. tostring(value))
        end
        for _, what in ipairs(parts.binds.listen.trouble) do
            log("keybinds: not used from the file: " .. what)
        end
    end
''')
    put('function parts.read_settings(saved: any)\n', '''parts.keys_there, parts.keys_file = pcall(require, "leonidacollectibles_keys")
function parts.read_settings(saved: any)
''')
    # a picked key: like a choice, without the list
    put('    set[s.id] = s.choices[(choice(s) - 1 + by) % #s.choices + 1][1]\n', '''    if by ~= 0 then
        set[s.id] = s.choices[(choice(s) - 1 + by) % #s.choices + 1][1]
    end
''')
    put('parts.binds.use({ set = set, settings = SETTINGS, change = change })\n', '''function parts.pick_key(id: string, value: any)
    set[id] = value
    for _, s in ipairs(SETTINGS) do
        if s.id == id then
            change(s, 0)
        end
    end
end
parts.binds.use({ set = set, pick = if PS5 then nil else parts.pick_key, settings = SETTINGS, change = change, keys = { L = function(text: string): string
    return L(text)
end, F = function(...: any): string
    return F(...)
end, key = function(name: string): boolean
    local ok, on = pcall(vise.input.is_down, name :: any)
    return ok and on == true
end, pad = function(name: string): boolean
    return parts.pad_down(name)
end, name = function(id: string, value: any): string
    local name = parts.binds.listen.label(id, value)
    return if string.find(id, "pad$") ~= nil then parts.pad_name(name) else name
end, say = function(text: string)
    if parts.wide.on() then
        parts.wide.say(text)
    else
        UI.notify(text, { title = L("Keybinds") })
    end
end } })
''')
    put('''    return (({ X = "Square", Y = "Triangle", LT = "L2", RT = "R2", View = "Share", LS = "L3", RS = "R3" }) :: any)[name] or name
''', '''    local own: any = { A = "\\u{D7}", B = "O", X = "Square", Y = "Triangle", LB = "L1", RB = "R1", LT = "L2", RT = "R2", View = "Share", LS = "L3", RS = "R3" }
    parts.ps_names[name] = string.gsub(name, "%S+", function(one: string): string
        return own[one] or one
    end)
    return parts.ps_names[name]
''')
    put('Input.bind(action, if key == "off" then {} else { key }, {}, if key == "off" then "-" elseif key == "SPACE" then "Space" else key, if button == "off" then "-" else parts.pad_name(button))',
        'Input.bind(action, if key == "off" then {} else { key }, if button == nil then nil else {}, if key == "off" then "-" else parts.binds.listen.label(ids[1], key), if button == nil then nil elseif button == "off" then "-" else parts.pad_name(button))')
    put('return if Input.device() == "pad" and live.icons_pad ~= "off" then (parts.binds.text("icons_pad")) else live.icons_key',
        '''if Input.device() == "pad" and live.icons_pad ~= "off" then
        return parts.pad_name((parts.binds.text("icons_pad")))
    end
    return if live.icons_key == "off" then "off" else (parts.binds.text("icons_key"))''')
    put('''function parts.icons_button(): string -- what''', '''function parts.open_button(): string -- what opens the menu
    return if Input.device() == "pad" then parts.pad_name((parts.binds.text("pad"))) else (parts.binds.text("key"))
end
function parts.icons_button(): string -- what''')
    put('local how = if Input.device() == "pad" then L((parts.binds.text("pad"))) else set.key\n        text ..=', 'text ..=')
    put('turn on Story & Tasks in Settings.", how)', 'turn on Story & Tasks in Settings.", parts.open_button())')
    # the narrow menu
    put('        l.value, l.hint = c[2], if by ~=', '''        if parts.binds.own(l.set.id) then
            c = { 0, (parts.binds.text(l.set.id)), (parts.binds.hint(l.set.id)) }
        end
        l.value, l.hint = c[2], if by ~=''')
    put('            change(line.set, if Input.pressed("left") then -1 else 1)\n', '''            if Input.pressed("accept") and parts.binds.own(line.set.id) then
                parts.binds.listen_to(line.set.id)
            else
                change(line.set, if Input.pressed("left") then -1 else 1)
            end
''')
    put('''        if not wide.on() or parts.off["wide keys"] then
            return update(self, dt)
''', '''        if not wide.on() or parts.off["wide keys"] then
            if parts.binds.listen.on ~= nil then
                parts.binds.listen.tick(dt)
                read_line(PAGES[page_i].lines[line_i])
                return true
            end
            return update(self, dt)
''')
    put('function screen._closed(self: any)\n', 'function screen._closed(self: any)\n    parts.binds.listen.stop()\n')
    # while a key is waited for, it does nothing else
    put('''        parts.buttons.poll(poll, dt)
''', '''        parts.buttons.poll(poll, dt)
        if parts.binds.listen.on ~= nil then
            table.clear(Input.state.pressed)
        end
''')
    put('    if parts.search.by_keyboard() then\n        return -- letters', '    if parts.search.by_keyboard() or parts.binds.listen.on ~= nil then\n        return -- letters')
    put('    if not PS5 and Input.combo("leonidacollectibles-" .. set.key, set.key, nil) then\n', '''    if parts.binds.listen.on == nil and not PS5 and Input.combo("leonidacollectibles-" .. set.key, set.key, nil) and not (parts.search.by_keyboard() and parts.binds.listen.types(set.key)) then
''')
    put('    if not PS5 and parts.binds.live.near_key ~= "off" and', '    if not PS5 and parts.binds.listen.on == nil and parts.binds.live.near_key ~= "off" and')
    # the controller's shortcuts: any two buttons
    put('local VISE_NAME: { [string]: string } = {', '''function parts.pair(id: any): { string }
    local two = PADS[id]
    if two == nil then
        two = parts.binds.listen.parts(id)
        for i, name in ipairs(two) do
            two[i] = if name == "RS" then "R3" elseif name == "LS" then "L3" else parts.binds.listen.button(name)
        end
        PADS[id] = two
    end
    return two
end
local VISE_NAME: { [string]: string } = {''')
    at = x.index('local function pad_shortcut('); x = x[:at] + re.sub(r'\bPADS\[((?:[^\[\]])+)\]', r'parts.pair(\1)', x[at:])
    put('local function probe()\n', '''function parts.pad_down(name: string): boolean -- by the names of the settings
    if parts.buttons.sees then
        return vise.input.pad_is_down(parts.binds.listen.button(name) :: any) == true
    end
    return held(if name == "RS" then "R3" elseif name == "LS" then "L3" else parts.binds.listen.button(name))
end
local function probe()
''')
    put('''    if parts.buttons.sees and state[parts.pair(set.pad)[1]] and not screen.is_open then
        parts.buttons.block_cross()
    end
''', '''    for _, id in ipairs({ set.pad, live.near_pad, live.hover_pad }) do
        local two = parts.pair(id)
        if parts.buttons.sees and not screen.is_open and two[2] ~= nil and string.sub(two[2], 1, 4) == "DPAD" and state[two[1]] then
            parts.buttons.block_cross()
            break
        end
    end
''')
    # the cards on the map: any button, and the teleport
    a = x.index('end, any_key = parts.buttons.any_key, button = function(x: number'); b = x.index('end, icons_name = function', a)
    x = x[:a] + '''end, any_key = parts.buttons.any_key, pad_down = function(name: string): boolean
    return vise.input.pad_is_down(parts.binds.listen.button(name) :: any) == true
end, buttons_of = parts.binds.listen.parts, key_name = function(id: string): string
    return (parts.binds.text(id))
end, button = function(x: number, y: number, h: number, k: number, id: string): number
    return parts.wide.button(parts.pad_name((parts.binds.text(id))), x, y, h, k)
end, button_width = function(h: number, id: string): number
    return parts.wide.button_width(parts.pad_name((parts.binds.text(id))), h)
''' + x[b:]
    put('''    if vise.native.available() then
        parts.safe("teleport", parts.teleport.tick, dt)
''', '''    if vise.native.available() then
        if parts.hover.to ~= nil and not parts.hover.open and not PS5 then
            parts.safe("teleport from the map", parts.leave_map, dt)
        end
        parts.safe("teleport", parts.teleport.tick, dt)
''')
    a = x.index('        teleport = function(s: any): string?\n'); b = x.index('        end,\n', a) + len('        end,\n')
    x = x[:a] + '        teleport = function(s: any): string? -- it is only made further down\n            return parts.go_there(s)\n        end,\n' + x[b:]
    put('parts.notice.hidden = parts.box.is_hidden\n', '''function parts.go_there(s: any): string?
    return parts.teleport.go(s.x, s.y, if s.z == 0 then parts.added.heights[s.id] or 0 else s.z, function(there: boolean, how: any) -- 0: its height is not known
        if there and how then
            log("teleport: back where it started, from " .. s.id)
        elseif not there and how then
            log(string.format("teleport: no ground at %s, fell %.1f m, going back", s.id, how))
            UI.notify(L("There is no ground at this place, so you go back to where you were."), { title = L("Teleport") })
            return
        else
            log((if there then "teleported to " else "no teleport, the place did not load: ") .. s.id)
        end
        if not there then
            UI.notify(L("The place did not load, so you stay where you are."), { title = L("Teleport") })
        end
    end)
end
-- Asked for on a card of the open map. The game fades a moment when the map closes: up to 4 seconds are waited for that.
parts.leaving = 0
function parts.leave_map(dt: number)
    parts.leaving += dt
    local why = if set.teleport == true then parts.go_there(parts.hover.to) else nil
    if why == "Not right now." and parts.leaving < 4 then
        return
    end
    parts.hover.to, parts.leaving = nil, 0
    if why ~= nil then
        UI.notify(L(why), { title = L("Teleport") })
    end
end
parts.notice.hidden = parts.box.is_hidden
''')
    # the message after loading: no numbers
    put('"Not everything loaded: %d icons are on the map, but some lists are missing. Load your save again or restart the game."', '"Some lists did not load and are missing on the map. Load your save again or restart the game."')
    put('text = if icons > 0 then string.format("Some lists', 'text = if icons > 0 then ("Some lists')
    put('restart the game.", icons)\n', 'restart the game.")\n')
    put('string.format("%d places are on the map, but without their own icons. A restart of the game may help.", icons)', '"The lists are on the map, but without their own icons. A restart of the game may help."')
    put('F("Ready: %d icons are on the map.", icons)', 'L("Ready.")')
    put('''    log(string.format("loading: %.0f s,''', '''    if #parts.binds.listen.trouble > 0 then
        UI.notify(F("Not used from your keybind file, leonidacollectibles_keys.luau: %s. The keybinds in the menu's settings still work.", table.concat(parts.binds.listen.trouble, ", ")), { title = L("Keybinds") })
    end
    log(string.format("loading: %.0f s,''')
    # missables: the message says what to press, and opening the menu meanwhile leads to the entry
    put('''    end, notify = function(text: string, title: string)
        UI.notify(text, { title = title })
''', '''    end, notify = function(text: string, title: string, s: any)
        UI.notify(text .. " " .. F("Press %s now to read more.", parts.open_button()), { title = title, about = s })
''')
    put('''        opened(self)
        wide.reset()
''', '''        local s = parts.notice.about()
        opened(self)
        wide.reset()
        if s ~= nil then
            parts.safe("show the missable", parts.show_missable, s)
        end
''')
    put('function screen._opened(self: any)\n    self.is_open = true\n', '''-- To an entry of the missables: on the timeline, or in the list of its chapter.
function parts.show_missable(s: any)
    local page = table.find(PAGES, parts.missed.page)
    if page == nil or set.missables == false then
        return
    end
    parts.turn(page, true)
    filter = 1
    for _, cat in ipairs({ parts.missed.soon, s.cat }) do
        local line = nil
        for i, l in ipairs(PAGES[page_i].lines) do
            if l.cat == cat.id then
                line, line_i = l, i
            end
        end
        if line ~= nil then
            parts.fold_out(cat, line)
            local i = table.find(list, s)
            if i ~= nil then
                spot_i, parts.at = i, "spot"
                parts.wide.to_entry()
                return
            end
        end
    end
end

function screen._opened(self: any)
    self.is_open = true
''')
    return x
