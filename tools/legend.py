"""For build_mod.py: the entry at the top of the settings that explains the signs, with the version and the check for a newer
one."""
import re
from pathlib import Path
OURS = (Path(__file__).resolve().parent.parent / 'version.txt').read_text(encoding='utf-8').strip()


def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    i = x.index(f'    table.insert(lines, {{ name = "Leonida Collectibles", fixed = true, icon = "book", value = "{OURS}"'); j = x.index('\n', i) + 1
    v = re.search(r'value = "(\d+\.\d+\.\d+)"', x[i:j])[1]   # update.bat, also the one of 1.1.0, finds the version by these very words
    x = x[:i] + f'    -- Read by install.ps1 -Update, leave it like this: name = "Leonida Collectibles", fixed = true, icon = "book", value = "{v}"\n' + x[j:]
    put('    parts.mouse.lines = lines\n', '''    parts.mouse.about = { name = "Menu Guide", fixed = true, legend = true, icon = "discover", value = "", version = "%s", hint = "What the signs and colours in this menu mean, and which version this is." }
    table.insert(lines, 1, parts.mouse.about)
    parts.mouse.lines = lines
''' % OURS)
    put('        if l.fixed then\n            table.insert(parts.mouse.lines, i, parts.mouse.line)', '        if l.fixed and not l.legend then\n            table.insert(parts.mouse.lines, i, parts.mouse.line)')
    put('end, notice = function(version: string)\n    log("a newer version is out: "', '''end, can_check = function(on: boolean)
    parts.mouse.about.action = if on then "newest" else nil
end, notice = function(version: string)
    log("a newer version is out: "''')
    put('            elseif line.action == "search" then\n', '''            elseif line.action == "newest" and line.state ~= nil then -- asked already: the add-on takes one question in 10 seconds
                line.state = line.state
            elseif line.action == "newest" then
                line.state = L("Looking for a newer version...")
                parts.mouse.check(function(ok: boolean, version: string?, newer: boolean?)
                    log("asked for the newest version: " .. (if ok then tostring(version) else "no answer"))
                    line.state = if not ok then L("Couldn't check for updates. Try again later.") elseif newer then F("Version %s is out: run update.bat.", version) else L("You have the newest version.")
                    parts.mouse.told_at = vise.perf.now_ms()
                end)
            elseif line.action == "search" then
''')
    put('parts.safe("icons", parts.hover.icons_on_tick, parts.with)\n', '''parts.safe("icons", parts.hover.icons_on_tick, parts.with)
        if parts.mouse.told_at ~= nil and vise.perf.now_ms() - parts.mouse.told_at > 15000 then -- the button is there again
            parts.mouse.told_at, parts.mouse.about.state = nil, nil
        end
''')
    return x
