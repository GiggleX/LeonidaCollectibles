"""For build_mod.py, last: the texts come from leonidacollectibles_speak, which asks the small script for them, instead of from a table in this one.
The language files (scripts/lib/leonidacollectibles_lang_*.luau) are written by hand and by translators. The build never touches them; translations.py makes them from translations/."""

def cut(x, a, b, new=''):   # from one line up to another
    assert x.count(a) == 1 and b in x[x.index(a):], (x.count(a), a, b)
    i = x.index(a); return x[:i] + new + x[x.index(b, i):]

def main_script(x, once):
    x = cut(x, "-- Letters the menu's font lacks are written plainly", 'type Spot = {', '''-- L: a text in the language picked, F: the same with something put in. fold: for the UI kit and the map, whose fonts lack some letters.
local SPEAK: any = require("leonidacollectibles_speak")
local L, F, fold, use_language = SPEAK.L, SPEAK.F, SPEAK.fold, SPEAK.use
local capitals = (require("leonidacollectibles_letters") :: any).up

''')
    i = x.index('{ id = "lang", name = "Language"'); j = x.index('choices = {', i); k = x.index('\n', j)
    x = x[:j] + 'choices = SPEAK.choices({ { "auto", "Automatic (game language)" }, { "en", "English" } }) },' + x[k:]
    x = once(x, 'parts.game_lang = if known then (({ [2] = "de", [4] = "es", [5] = "pt", [11] = "es" }) :: any)[n] or "en" else "en"', 'parts.game_lang = if known then SPEAK.of_game(n) else "en"')
    x = once(x, 'log("the game\'s language: " .. tostring(n) .. ", texts in " .. parts.game_lang)', 'log("the game\'s language: " .. tostring(n) .. ", for the menu: " .. parts.game_lang)')
    x = once(x, 'local one, w = L(c.one), words or {}', 'local one = c.one')
    x = once(x, ' or (w[(if short then s[2] else s[5]) or ""] ~= nil and L((if short then s[2] else s[5]) or "")) or ', ' or ')
    x = once(x, "	return PINS.add(cat.id, if on then name .. \" (\" .. L(\"Found\") .. \")\" else name,", "	name = SPEAK.on_map(name, parts.english[spot])\n	return PINS.add(cat.id, if on then name .. \" (\" .. SPEAK.map(\"Found\") .. \")\" else name,")
    x = once(x, 'return spot[4] or one .. " " .. spot[2] // 12 + 1', 'return spot[4] or L(one) .. " " .. spot[2] // 12 + 1')
    x = once(x, 'local function choice(s: any): number\n', 'parts.speak = SPEAK\nlocal function choice(s: any): number\n')
    x = once(x, 'share.UI, share.LOOK, share.PAGES, share.parts,', '''-- On every tick: once a language is read, all that was kept in the last one is old.
function parts.new_language(dt: number)
	if parts.lang_test == nil then -- a translator's file to try: leonidacollectibles_lang_test.luau
		local there = SPEAK.test()
		if there ~= nil then
			parts.lang_test = there
			for _, s in ipairs(SETTINGS) do
				if s.id == "lang" and there then
					table.insert(s.choices, { "test", "Test file" })
				end
			end
		end
	end
	if SPEAK.tick(dt) then
		parts.new_words = true
		for id, cat in pairs(by_id) do
			PINS.names[id] = SPEAK.map(cat.name)
		end
		parts.clothes.words()
		parts.names_anew()
	elseif SPEAK.names(dt) then -- the game told its own names
		parts.clothes.words()
		parts.names_anew()
	elseif parts.name_lists ~= nil then
		parts.names_next()
	end
end
-- The names of the entries, those that have a translation. What they are in English is kept: folds, the map and another language need it.
parts.english = {} :: { [any]: string }
parts.folds.english = parts.english
function parts.names_anew()
	parts.name_at, parts.name_lists = 1, {}
	for _, cat in ipairs(cats) do
		table.insert(parts.name_lists, cat.spots)
	end
	table.insert(parts.name_lists, parts.missed.spots)
end
function parts.names_next()
	local at, list, of, ids = parts.name_at, {}, {}, {}
	while #list < 120 do -- in one tick
		local spots = parts.name_lists[1]
		if spots == nil then
			break
		end
		local s = spots[at]
		if s == nil then
			table.remove(parts.name_lists, 1)
			at = 1
		else
			at += 1
			local own = if s.what ~= nil then s.real else rawget(s, 4)
			if own ~= nil and (parts.linked.names[s.id] == nil or string.sub(s.id, 1, 6) == "watch-") then -- the game knows the watches, not the playlists
				table.insert(list, parts.english[s] or own)
				table.insert(of, s)
				table.insert(ids, s.id)
			end
		end
	end
	parts.name_at = at
	if #list == 0 then
		parts.name_lists, parts.new_words = nil, true
		parts.missions.words(SPEAK.many, SPEAK.told)
		return
	end
	local said = SPEAK.many(list, ids)
	for i, s in ipairs(of) do
		if s.what ~= nil then
			parts.missed.said[s] = if said ~= nil and said[i] ~= list[i] then said[i] else nil
		elseif said ~= nil and said[i] ~= list[i] then
			parts.english[s], s.name = list[i], said[i]
		elseif said ~= nil and parts.english[s] ~= nil then
			parts.english[s], s.name = nil, list[i]
		end
	end
end
share.UI, share.LOOK, share.PAGES, share.parts,''')
    assert x.count('PINS.names[cat.id] = L(cat.name)') == 3
    x = x.replace('PINS.names[cat.id] = L(cat.name)', 'PINS.names[cat.id] = SPEAK.map(cat.name)')
    x = once(x, '\t\tparts.find_language()\n', '\t\tparts.find_language()\n\t\tparts.new_language(dt)\n')
    x = once(x, 'Set frame_gen_compat = off in vise.ini', 'Set frame_gen_compat to off in vise.ini')
    x = once(x, 'L = L, F = F, language = parts.language, stat', 'L = L, F = F, language = function(): string\n\treturn SPEAK.id .. SPEAK.rev\nend, stat')
    x = once(x, 'parts.box.draw(set.box, share.overall, L)', 'parts.box.draw(set.box, share.overall, parts.speak.short)')
    x = once(x, 'parts.notice.hidden = parts.box.is_hidden\n', 'parts.notice.hidden = parts.box.is_hidden\nparts.notice.fold = fold\n')
    return x

def menu(x, once):
    x = once(x, '{ title = fold(s.name) }', '{ title = s.name }')
    assert x.count('label = fold(s.name)') == 2; x = x.replace('label = fold(s.name)', 'label = s.name')
    x = once(x, 'string.upper(L(s.name))', 'capitals(L(s.name))')
    x = once(x, 'parts.warning.draw(L)', 'parts.warning.draw(parts.speak.short)')
    x = once(x, 'waiting, { title = title, body = body,', 'waiting, { title = fold(title), body = fold(body),')
    x = once(x, 'parts.menu = { L = L,', 'parts.menu = { L = L, peek = parts.speak.peek, english = parts.english,')
    return x

def search(x, once):
    x = cut(x, '-- Letters as they are typed: small, without their marks.\n', 'local list_i, at = 0, 1', '''-- Letters as they are typed: small, without their marks.
local LETTERS: any = require("leonidacollectibles_letters")
function search.plain(s: string): string
    return (string.gsub(LETTERS.plain(s), "%-", " ")) -- "T-Shirt" is found with a space as well
end

''')
    x = once(x, 'search.plain(host.fold(host.L(s.note)))', 'search.plain(host.peek(s.note))')
    x = once(x, 'local LEAST = 2 -- letters, before it looks', 'local LEAST = 2 -- letters, before it looks; one is enough where it is half a word')
    x = once(x, 'local A_TICK = 150 -- spots', 'local A_TICK = 100 -- spots')
    x = once(x, '''    if string.sub(name, 1, #whole) == whole then
        return 1
    elseif has_all(name) then
        return 2
    end
    local kind = kinds[s.cat]
''', '''    local english = host.english[s] -- it has another name in this language: both are looked for
    if english ~= nil then
        english = search.plain(english)
    end
    if string.sub(name, 1, #whole) == whole or english ~= nil and string.sub(english, 1, #whole) == whole then
        return 1
    elseif has_all(name) or english ~= nil and has_all(english) then
        return 2
    elseif english ~= nil then
        name ..= " " .. english
    end
    local kind = kinds[s.cat]
''')
    x = once(x, 'if #cleaned < LEAST then', 'if LETTERS.count(cleaned) < LEAST and (string.byte(cleaned) or 0) < 224 then')
    return x
