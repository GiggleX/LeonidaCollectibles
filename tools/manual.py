"""For build_mod.py: no ticks by hand where the game surely ticks an entry itself, unless a setting allows it,
the missables' own records, and the report that report.bat packs."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('    { id = "missables", name = "Missables", start = true,', '''    { id = "manual", name = "Manual Ticks", start = false, choices = { { false, "Where needed", "Entries that surely tick themselves can't be ticked by hand: a wrong tick would hide what is still missing. If one of them doesn't tick, please send a report: Report a Problem, further down. Ticks you already made stay." },
        { true, "Everything", "Every entry can be ticked by hand, also those that tick themselves." } } },
    { id = "missables", name = "Missables", start = true,''')
    put('function parts.tick(s: any, all: any)\n    local c, on = s.cat, not parts.linked.got(s.id, found)\n', '''function parts.tick(s: any, all: any)
    local c, on = s.cat, not parts.linked.got(s.id, found)
    if parts.locked(s) then
        log("manual: no tick by hand, the game ticks it: " .. s.id .. (if on then ", not found" else ", found")) -- for a report
        local text = L("The game ticks this one itself. Is it wrong? Please send a report: Settings, Report a Problem.")
        if parts.wide.on() then
            parts.wide.say(text)
        else
            UI.notify(text, { title = s.name })
        end
        return
    end
''')
    put('    return if found[s.id] then "auto" else nil\nend\n', '''    return if found[s.id] or parts.locked(s) then "auto" else nil
end
-- Lists whose ticks were compared with the game's own count, or name by name, in a running game: what they say is certain.
parts.SURE = {}
for id in string.gmatch("card flamingo hoop meteorite smash bank payday gang style waink underwater jump race challenge gym garage watch animal fish weapon variant standout dive", "%a+") do
    parts.SURE[id] = true
end
function parts.certain(s: any): boolean
    if s.what ~= nil then
        return parts.missed.certain(s)
    elseif s.shop or s.garment or s.mission or s.cat == nil then
        return false
    end
    return parts.SURE[s.cat.id] == true and not s.cat.waiting and not parts.unsure[s.id] and parts.is_read(s.cat.id) and parts.recorded(s)
end
function parts.locked(s: any): boolean -- a tick made by hand can always be taken away
    if set.manual == true or not parts.certain(s) then
        return false
    end
    for _, id in ipairs(parts.linked.group(s.id) or { s.id }) do
        if ticked[id] then
            return false
        end
    end
    return true
end
''')
    put('end, recorded = function(s: any): boolean\n            return parts.recorded(s)\n', 'end, sure_list = function(id: string): boolean\n            return set.manual ~= true and parts.SURE[id] == true\n        end, locked = function(s: any): boolean\n            return parts.locked(s)\n        end, recorded = function(s: any): boolean\n            return parts.recorded(s)\n')
    put('    parts.missed.use({ set = set,', '''    parts.missed.use({ worn = parts.clothes.has, certain = function(s: any): boolean
        return parts.certain(s)
    end, set = set,''')
    put('hint = "Adds what a bug report needs to the log file. Then send that file with your report.", action = "report" }', '''hint = "Writes what a report needs to vise.log. Then run report.bat from the mod's download.", action = "report", notes = {
        { "i", "How it works", "Press the button here, then run report.bat. It puts copies into one zip, shows you what is in it, and opens the mod's page on GitHub. Nothing is sent by itself: you add the zip to your report there, or you don't." },
        { "!", "What becomes public", "Your newest save, vise.log, and the mod's own file with your ticks and settings, if you leave them in. Your Windows name is taken out of the log.",
            "Anyone can download the zip from GitHub and keep it, even if the report is deleted later. report.bat explains each file and lets you leave any of them out." } } }''')
    put('else "Details were added to vise.log in your game folder. Send that file with your report.")', 'else "Details were added to vise.log. Now run report.bat from the mod\'s download: it shows what it packs before anything becomes public.")')
    put('ticked[id] = found[id]\n        parts.version += 1\n        parts.unsure[id] = nil\n    end\n', 'ticked[id] = found[id]\n        parts.version += 1\n        parts.unsure[id] = nil\n    end\n    if (s :: any).what ~= nil then\n        parts.missed.by_hand(s, on, ticked)\n    end\n')
    put('    parts.missed.use({ worn =', '    parts.missed.use({ ticked = ticked, worn =')
    put('    elseif ticked[s.id] then\n        return "hand"\n', '    elseif ticked[s.id] or own.what ~= nil and parts.missed.unsure(own) then\n        return "hand"\n')
    return x
