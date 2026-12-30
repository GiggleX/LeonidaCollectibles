"""The notice of the first start (leonidacollectibles_first), and the warnings for missables: off in a new installation, on for who had the mod before."""
def main_script(x, once):
    for a, b in [
        ('{ id = "warn", name = "Missables: Warning", start = 3,', '{ id = "warn", name = "Missables: Warning", start = 0,'),
        ('function parts.read_settings(saved: any)\n', 'function parts.read_settings(saved: any, known: boolean?) -- known: not a new installation\n'),
        ('	set.quiet = 1\n', '''	if known and set.warn == 0 and (type(saved) ~= "table" or saved.warn ~= 0) then -- they were on before 1.4.0, and only what the player picked turns them off
		set.warn = 3
	end
	set.quiet = 1
'''),
        ('parts.read_settings(vise.storage.get("settings"))\n', 'parts.read_settings(vise.storage.get("settings"), not parts.new_player)\n'),
        ('	parts.keep("hello", 1)\n', '	parts.keep("first", 1)\n'),
        ('free = require("leonidacollectibles_free"),', 'free = require("leonidacollectibles_free"), first = require("leonidacollectibles_first"),'),
        ('parts.notice.fold = fold\n', '''parts.notice.fold = fold
log("missables: the warning comes " .. tostring(set.warn) .. " missions before")
parts.first.use({ L = function(text: string): string
	return fold(L(text))
end, key = function(): (string, boolean)
	return parts.open_button(), Input.device() == "pad"
end, hidden = parts.box.is_hidden, none = function(): boolean
	return parts.no_layer == true
end, log = log, storage = vise.storage, card = if PS5 then function(text: string, title: string)
	UI.notify(text, { title = title })
end else nil })
'''),
        ('	parts.notice.tick(dt)\n', '	parts.notice.tick(dt)\n	parts.first.tick(dt, screen.is_open == true, parts.load.done == true)\n'),
        ('	if not PS5 then\n		parts.notice.draw(Draw, C, if set.box == "top_right" then 152 else 102)\n', '''	local top = if set.box == "top_right" then 152 else 102
	local below, short = nil, nil
	if not PS5 then
		below, short = parts.first.draw(Draw, C, SPEAK.id .. SPEAK.rev, top)
	end
	if short then
		return -- the game takes only so many letters in a frame: the others wait
	end
	if not PS5 then
		parts.notice.draw(Draw, C, if below ~= nil then below + 10 else top)
'''),
        # with shared markers, FIT.first knows no count: a list is on when it is in the list of them, and ours are counted where they are made
        ('	elseif icons == 0 then\n		text = L("Ready. No list', '	elseif #shades == 0 then\n		text = L("Ready. No list'),
        ('	local text\n	if lost > 0', '	if FIT.on() then\n		icons = math.max(icons, PINS.live.n)\n	end\n	local text\n	if lost > 0'),
        # and "Ready." waits for the shared markers, too: FIT.loading ends by itself when nothing moves any more
        ('			busy = busy or s.next ~= nil\n		end\n		if not busy then\n', '			busy = busy or s.next ~= nil\n		end\n		if not busy and not (FIT.on() and FIT.loading()) then\n'),
        # the start: nothing when all was there before the player could play
        ('		text = L("Ready.")\n		if set.icons == false then\n', '		text = if l.waited or PS5 or set.icons == false then L("Ready.") else ""\n		if set.icons == false then\n'),
        ('	if set.story ~= true then\n		text ..= " " .. F("Missions are hidden', '	if set.story ~= true and text ~= "" then\n		text ..= " " .. F("Missions are hidden'),
        ('		text ..= " " .. L("Your VISE lacks', '		text ..= (if text ~= "" then " " else "") .. L("Your VISE lacks'),
        ('	UI.notify(text, { title = "Leonida Collectibles" })\n	if vise', '	if text ~= "" then\n		UI.notify(text, { title = "Leonida Collectibles" })\n	end\n	if vise'),
        ('			l.done = true\n			parts.say_loaded(l, false)\n', '			l.done = true\n			parts.notice.wait(nil)\n			parts.say_loaded(l, false)\n'),
        ('	if l.since > 90 then\n		l.done = true\n', '	if not PS5 and not parts.box.is_hidden() then -- the player plays already\n		l.seen = (l.seen or 0) + math.min(dt, 0.25)\n		if l.seen > 0.5 then\n			l.waited = true\n			parts.notice.wait(L("Loading, please wait"))\n		end\n	end\n	if l.since > 90 then\n		l.done = true\n		parts.notice.wait(nil)\n'),
    ]:
        x = once(x, a, b)
    a = x.index('	if vise.storage.get("hello") ~= nil then'); b = x.index('	if parts.moved ~= nil then', a)
    return x[:a] + x[b:]
