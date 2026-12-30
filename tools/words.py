"""The last step of the build: "collected" in the texts players see, "done" for lists of things to do (leonidacollectibles_said). words_new.tsv: old text, new text and its translations.
Also "above or below you". Names in the code, saved keys and log lines stay as they are."""
import csv, re
from pathlib import Path
ROWS = list(csv.DictReader(open(Path(__file__).with_name('words_new.tsv'), encoding='utf-8'), delimiter='\t', quoting=csv.QUOTE_NONE))
Q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
def texts(x):   # only whole strings; "found" alone is also a name in the code
    for r in ROWS:
        if r['old'] in ('found', 'Ticks'): continue
        x = x.replace(Q(r['old']), Q(r['new']))
    return x
def main_script(x, once):
    for a, b in [
        ('function parts.ask(name: string', 'parts.words = require("leonidacollectibles_said") :: any\nfunction parts.ask(name: string'),
        ('	parts.asking = { name = name, on = on,', '	local of = parts.ask_cat\n	parts.ask_cat = nil\n	parts.asking = { cat = of, name = name, on = on,'),
        ('SPEAK.map("Collected") .. ")" else name, on, x', 'SPEAK.map(parts.words.of(cat.id, "Collected")) .. ")" else name, on, x'),
        ('then " (" .. SPEAK.map("Collected") .. ")" else ""', 'then " (" .. SPEAK.map(parts.words.of(of.cat.id, "Collected")) .. ")" else ""'),
        ('UI.notify(F(if PINS.has_icons(cat.id) then "%d of %d collected. The collected ones are grey." else "%d of %d collected. The collected ones are small and faded.", done', 'UI.notify(F(parts.words.of(cat.id, if PINS.has_icons(cat.id) then "%d of %d collected. The collected ones are grey." else "%d of %d collected. The collected ones are small and faded."), done'),
        ('F("%d more were collected before, and the game doesn\'t say which ones. Mark those yourself.", more)', 'F(parts.words.of(cat.id, "%d more were collected before, and the game doesn\'t say which ones. Mark those yourself."), more)'),
        ('else { "i", "Automatically marks as collected",', 'else { "i", parts.words.of(id, "Automatically marks as collected"),'),
        # above or below: only where the height is known
        ('local COMPASS = { "E",', '''-- Where the player is, and whether no mission runs, for the cards on the map. An answer the game can't give counts as a mission.
function parts.me(): (number?, number?, boolean)
	local ok, flag = pcall(function()
		return (vise :: any).gameui.mission_flag()
	end)
	return if share.has_pos then share.px else nil, share.py, ok and flag == false
end
-- How much higher or lower than the player it is, in words. nil: about the same, too far away to matter, or a height that is not certain.
function parts.above(s: Spot): string?
	if not share.has_pos or share.pz == nil or (s :: any).rough or s.nowhere or s.kept or s.cat.id == "bottle" or s.z == 0 or (s :: any).areas ~= nil or vague(s) or distance(s) >= 1000 then
		return nil
	end
	local up = math.floor(s.z - share.pz + 0.5)
	if math.abs(up) < 5 then
		return nil
	end
	return F(if up > 0 then "%d m above you" else "%d m below you", math.abs(up))
end

local COMPASS = { "E",'''),
        ('	local ok, x, y = pcall(UI.hooks.player_pos)\n	if ok and type(x) == "number" and type(y) == "number" then\n		share.px, share.py, share.has_pos = x, y, true\n',
         '	local ok, x, y, z = pcall(UI.hooks.player_pos)\n	if ok and type(x) == "number" and type(y) == "number" then\n		share.px, share.py, share.has_pos = x, y, true\n		share.pz = if type(z) == "number" then z else nil\n'),
        ('else s.name .. ", " .. where(s), { title = L(s.cat.name) })\n			log("nearby: ', 'else s.name .. ", " .. where(s) .. (if parts.above(s) ~= nil then ", " .. parts.above(s) else ""), { title = L(s.cat.name) })\n			log("nearby: '),
        ('where = where, vague = vague, show = PINS.show', 'where = where, above = parts.above, me = parts.me, words = parts.words.of, vague = vague, show = PINS.show'),
    ]:
        x = once(x, a, b)
    return x
def menu(x, once):
    for a, b in [
        ('parts.ask(if all ~= nil then parts.linked.title', 'parts.ask_cat = c.id\n	parts.ask(if all ~= nil then parts.linked.title'),
        ('				parts.ask(L(line.name), on, "Trophies"', '				parts.ask_cat = "trophy"\n				parts.ask(L(line.name), on, "Trophies"'),
        ('L(if filter == 1 then "All collected." else "Nothing here yet.")', 'L(if filter == 1 then parts.words.of(share.open_cat ~= nil and share.open_cat.id or nil, "All collected.") else "Nothing here yet.")'),
        ('value = L(parts.FILTERS[filter]), icon', 'value = L(parts.words.of(share.open_cat ~= nil and share.open_cat.id or nil, parts.FILTERS[filter])), icon'),
        ('		asking = function(): any', '		words = parts.words.of, asking = function(): any'),
    ]:
        x = once(x, a, b)
    return x
def finish(out, once):
    for p in [out / 'leonidacollectibles.luau', *sorted((out / 'lib').glob('leonidacollectibles_*.luau'))]:
        if '_lang_' in p.name or p.stem.endswith('_said'): continue
        x = p.read_text(encoding='utf-8'); y = texts(x)
        if p.stem == 'leonidacollectibles': y = main_script(y, once)
        if p.stem.endswith('_menu'): y = menu(y, once)
        if y != x: p.write_text(y, encoding='utf-8', newline='\n')
def languages(lib):   # once: the old lines of the language files
    for p in sorted(lib.glob('leonidacollectibles_lang_*.luau')):
        code = p.stem.split('_')[2]; lines = p.read_text(encoding='utf-8').split('\n'); new = {r['old']: r for r in ROWS}; seen = {l.split(' = ', 1)[0] for l in lines if ' = ' in l} - set(new); out = []
        for l in lines:
            k = l.split(' = ', 1)[0]
            if ' = ' in l and k in new and '_about' not in p.name:
                r = new[k]
                if r['new'] in seen: continue
                seen.add(r['new']); l = r['new'] + ' = ' + r[code]
            out.append(l)
        p.write_text('\n'.join(out), encoding='utf-8', newline='\n')
