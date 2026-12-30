"""The mod's own small layer (leonidacollectibles_ui, leonidacollectibles_gameui) in place of VISE's ui_kit and game_ui: 850 KB less memory."""
OWN = ('leonidacollectibles_ui.luau', 'leonidacollectibles_gameui.luau')
OVER = '''-- While the menu is closed: a message, and the progress box. In VISE's layer, with ui_kit_draw only where there is none.
function parts.over(Draw: any)
	if UI.busy() then
		return
	end
	if not PS5 then
		parts.notice.draw(Draw, C, if set.box == "top_right" then 152 else 102)
	end
	if set.box ~= "off" and share.has_pos and share.overall ~= nil then
		parts.box.draw(set.box, share.overall, parts.speak.short, Draw, C)
	end
end
UI.hud(function()
	if PS5 or not parts.wide.over(parts.over) then
		parts.over(UI.draw)
	end
end)

'''
def apply(out):
    for p in sorted(out.rglob('leonidacollectibles*.luau')):
        if p.name in OWN: continue
        x = s = p.read_text(encoding='utf-8')
        s = s.replace('require("ui_kit")', 'require("leonidacollectibles_ui")').replace('require("game_ui")', 'require("leonidacollectibles_gameui")')
        if p.name == 'leonidacollectibles_pins.luau':
            for a, b in [('id = GameUI.map.blip({ x = x, y = y, z = z }, { style = style })', 'id = point(style)'),
                         ('    pins.changed += 1\n    pins.live.put(id, about, x, y)\n', '    GameUI.made(id)\n    pins.changed += 1\n    pins.live.put(id, about, x, y)\n')]:
                assert s.count(a) == 1, a; s = s.replace(a, b)
        if p.name == 'leonidacollectibles_sort.luau':   # each look at a field of an entry is a call: too many for a comparison
            for a, b in [('    local of: { [string]: string } = {}\n    for _, s in ipairs(list) do\n', '    local of: { [string]: string } = {}\n    local pos: { [any]: number } = {}\n    for i, s in ipairs(list) do\n        pos[s] = i\n'),
                         ("""        p, q = a.dist, b.dist
        if p ~= q then
            return p < q
        end
        return (a[1] or a.id) < (b[1] or b.id)
""", '        return pos[a] < pos[b] -- the closest first, as they came\n')]:
                assert s.count(a) == 1, a; s = s.replace(a, b)
        if p.name == 'leonidacollectibles_linked.luau':
            s = s.replace('        local g = of[list[i].id]\n', '        local g = of[list[i][1] or list[i].id]\n')
        if p.name == 'leonidacollectibles_box.luau':   # its drawing is only loaded once there is something to draw
            for a, b in [('local UI = require("leonidacollectibles_ui")\n', ''), ('local Draw: any = UI.draw\nlocal C = LOOK.colours\n', ''),
                         ('function box.draw(where: string, pct: number, L: (string) -> string)\n', '-- Draw: VISE\'s layer (leonidacollectibles_wide), or ui_kit_draw where there is none.\nfunction box.draw(where: string, pct: number, L: (string) -> string, Draw: any, C: any)\n    local pill, icon = Draw.pill or LOOK.pill, Draw.icon or LOOK.icon\n')]:
                assert s.count(a) == 1, a; s = s.replace(a, b)
            s = s.replace('    LOOK.pill(', '    pill(').replace('    LOOK.icon(', '    icon(')
        if p.name == 'leonidacollectibles.luau':
            for a, b in [('revealed[s.id] and not found[(s :: any)[1] or s.id]', 'revealed[(s :: any)[1] or s.id] and not found[(s :: any)[1] or s.id]'),
                         ("""	if not vague(s) then
		return s.x, s.y
	end
	local turn = (s.x * 12.9898 + s.y * 78.233) % (math.pi * 2)
	local off = set.hint * (0.2 + (s.x * 7.31 + s.y * 3.17) % 90 / 150)
	return s.x + math.cos(turn) * off, s.y + math.sin(turn) * off
""", """	local x, y = s.x, s.y -- once: each look at a field is a call
	return if vague(s) then away(x, y) else (x, y)
""".replace('return if vague(s) then away(x, y) else (x, y)', """if not vague(s) then
		return x, y
	end
	return away(x, y)""")),
                         ('-- Where the menu says it is. The same circle every time, or a few looks would give the spot away.\n', """-- Where the menu says it is. The same circle every time, or a few looks would give the spot away.
local function away(x: number, y: number): (number, number)
	local turn = (x * 12.9898 + y * 78.233) % (math.pi * 2)
	local off = set.hint * (0.2 + (x * 7.31 + y * 3.17) % 90 / 150)
	return x + math.cos(turn) * off, y + math.sin(turn) * off
end
"""),
                         ('	if not exact and vague(s) then\n		x, y = place(s)\n	end\n	return math.sqrt((x', '	if not exact and vague(s) then\n		x, y = away(x, y)\n	end\n	return math.sqrt((x')]:
                assert s.count(a) == 1, a; s = s.replace(a, b)
            a, b = s.index('UI.hud(function()\n'), s.index('-- Loading: first the save and')
            s = s[:a] + OVER + s[b:]
        if s != x: p.write_text(s, encoding='utf-8', newline='\n')
