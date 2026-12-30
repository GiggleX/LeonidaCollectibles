"""For build_mod.py, the very last step on leonidacollectibles.luau: the mod starts over many ticks.
VISE stops a script that does more than 120,000 steps in one go, and the whole start used to be one go. Now the file only defines
the function `start`; the first tick calls it, and it lets go of the tick at every STAGE. What VISE only takes while a script loads
(on_tick and on_hud) stands at the end of the file and passes on to what `start` made."""
import re
STAGE = 'vise.wait(0)'
def main_script(x):
    def put(a, b):
        nonlocal x
        assert x.count(a) == 1, (x.count(a), a[:90]); x = x.replace(a, b)
    put('\nlocal UI = require("ui_kit")\n', '''
-- The start is spread over many ticks: VISE allows 120,000 steps in one go (tools/stages.py).
local host: any = {}
local function start()
local UI = require("ui_kit")
''')
    put('\nvise.on_tick(function(dt: number)\n', '\nhost.tick = (function(dt: number)\n')
    put('\tvise.ui.on_hud(function()\n', '\thost.hud = (function()\n')
    # the stages: before what takes long
    x, n = re.subn(r'(?m)^(?=local (?:DATA|ANIMALS|PINS|parts)\b.* = )', STAGE + '\n', x); assert n == 4, n
    put('\nfor _, name in ipairs({ "codes", "marks", "places" }) do', '\n' + STAGE + '\nfor _, name in ipairs({ "codes", "marks", "places" }) do')
    for a in ('local by_id: { [string]: any } = {}\n', 'for id in pairs(parts.proof.groups) do', 'recount()\n'): put('\n' + a, '\n' + STAGE + '\n' + a)
    put('for _, c in ipairs(all_data) do\n\t-- VISE stops', 'for nth, c in ipairs(all_data) do\n\tif nth % 12 == 0 then\n\t\t' + STAGE + '\n\tend\n\t-- VISE stops')
    put('\tfor _, cat in ipairs(cats) do\n\t\tfor _, s in ipairs(cat.spots) do\n\t\t\tif cat.more and seen', '\t' + STAGE + '\n\tfor _, cat in ipairs(cats) do\n\t\tfor _, s in ipairs(cat.spots) do\n\t\t\tif cat.more and seen')
    put('\t\tfor k, v in pairs(t) do\n\t\t\tt[k] = fold(v)\n', '''\t\tlocal done = 0
\t\tfor k, v in pairs(t) do
\t\t\tdone += 1
\t\t\tif host.tick == nil and done % 400 == 0 then -- at the start: a language is up to 2,500 texts
\t\t\t\t''' + STAGE + '''
\t\t\tend
\t\t\tt[k] = fold(v)
''')
    return x.rstrip('\n') + '''
end

vise.on_tick(function(dt: number)
	if host.tick ~= nil then
		host.tick(dt)
	elseif not host.started then
		host.started = true
		start()
		start = nil :: any -- it only runs once: its code goes, what it made stays
	end
end)
vise.ui.on_hud(function()
	if host.hud ~= nil then
		host.hud()
	end
end)
'''
