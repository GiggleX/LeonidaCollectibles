"""For build_mod.py: joins leonidacollectibles_mouse (the add-on's mouse and its word about a newer release) to the menu."""
from pathlib import Path
OURS = (Path(__file__).resolve().parent.parent / 'version.txt').read_text(encoding='utf-8').strip()
UPDATES = 'true'   # the Update Notice before a player changes it: 'true' on, 'false' off (then nothing goes online by itself)


def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b.replace('"OURS"', f'"{OURS}"'))
    put('wide = require("leonidacollectibles_wide"),', 'wide = require("leonidacollectibles_wide"), mouse = require("leonidacollectibles_mouse"),')
    put('    { id = "titles", name = "Mission Spoilers"', '''    { id = "updates", name = "Update Notice", start = ''' + UPDATES + ''', choices = { { true, "On", "The mod's add-on looks on GitHub for a newer version when the game starts and every 30 minutes, and a message tells you. Nothing about you is sent." },
        { false, "Off", "Nothing looks for newer versions." } } },
    { id = "titles", name = "Mission Spoilers"''')
    # Its line is only there once the add-on has answered.
    put('        if s.list == nil then\n            table.insert(if s.spoils', '''        if s.id == "updates" then
            parts.mouse.line = { name = s.name, hint = s.hint, set = s }
        elseif s.list == nil then
            table.insert(if s.spoils''')
    put('    table.insert(PAGES, { name = "Settings", lines = lines, binds = true } :: any)', '    parts.mouse.lines = lines\n    table.insert(PAGES, { name = "Settings", lines = lines, binds = true } :: any)')
    put('            if parts.wide.on() then\n                block_list(parts.wide_block)\n', '''            if parts.wide.on() then
                block_list(parts.wide_block)
                if parts.mouse.live then
                    for _, name in ipairs({ "INPUT_LOOK_LR", "INPUT_LOOK_UD", "INPUT_ATTACK", "INPUT_AIM" }) do
                        for _, group in ipairs({ 0, 2 }) do
                            pcall(Draw.native_call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", group, vise.joaat(name), false)
                        end
                    end
                end
''')
    put('    local with: any = { set = set, art = parts.art,', '    local with: any = { mouse = parts.mouse, row_to = function(row: number)\n            parts.go_to(row)\n            parts.past_head(1)\n        end, set = set, art = parts.art,')
    put('    parts.wide.tick(dt)\n', '    parts.wide.tick(dt)\n    if vise.native.available() then\n        parts.safe("mouse", parts.mouse.tick, dt, screen.is_open and parts.wide.on())\n    end\n')
    put('vise.on_unload(function()\n', '''-- The add-on. Without it nobody answers, and nothing here happens.
parts.mouse.use({ log = log, events = vise.events, set = set, version = "OURS", known = function(version: string)
    log("the add-on " .. version .. " is there")
    for i, l: any in ipairs(parts.mouse.lines) do
        if l.fixed then
            table.insert(parts.mouse.lines, i, parts.mouse.line)
            break
        end
    end
end, notice = function(version: string)
    log("a newer version is out: " .. version)
    UI.notify(L("Update for Leonida Collectibles available"), { title = "Leonida Collectibles " .. version })
end })

vise.on_unload(function()
    pcall(parts.mouse.stop)
''')
    return x
