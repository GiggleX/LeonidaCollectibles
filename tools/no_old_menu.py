"""For build_mod.py, on the finished menu file: takes away how CompletionistVI's own menu was drawn. The wide menu (leonidacollectibles_wide) is the
only one; its lists, keys and rows still use what is left here. When it can't be drawn, leonidacollectibles_warning says why and how to report it."""

def main_script(x, once):
    x = once(x, 'free = require("leonidacollectibles_free"),', 'free = require("leonidacollectibles_free"), warning = require("leonidacollectibles_warning"),')
    return x

def menu(x, once):
    def cut(a, b):   # from one line up to another
        nonlocal x
        assert x.count(a) == 1 and x.count(b) == 1 and x.index(a) < x.index(b), (x.count(a), x.count(b), a, b)
        x = x[:x.index(a)] + x[x.index(b):]
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    # the drawing
    cut('local function bar(x: number, y: number, w: number, part: number)\n', '-- The icon of a line: its list\'s, or one for what it is.\n')
    cut('-- The top: the pages, then the title, a percentage and its bar.\nlocal function head()\n', '-- A line of the page as a row.\n')
    cut('function screen.draw(_self: any, _top: boolean)\n', '-- The wide menu (leonidacollectibles_wide): what it needs from here.')
    put('The menu above stays: for VISE without its layer, and for who wants it.\n', 'What it can\'t draw, leonidacollectibles_warning explains.\n')
    x = x.replace('): Row\n', '): any\n')
    # where its rows were on the screen
    put('local X, Y, W = 48, 44, 640\n', '')
    cut('local ROW_H = 54\n', 'local C = LOOK.colours\n')
    cut('local function keep_in_view()\n', 'function parts.fold_in()\n')
    x = '\n'.join(l for l in x.split('\n') if l.strip() not in ('keep_in_view()', 'parts.page_top = top_row', 'age += dt', 'age = 0', 'parts.fold_age += dt', 'local age = 0', 'parts.fold_age = 0')
        and not l.startswith(('local near_line: any, near_text', 'share.near_line = near_line', 'parts.page_top = 1')))
    put('\tif parts.at ~= "line" then\n\t\ttop_row = parts.page_top\n\tend\n', '')
    put('parts.open_line, parts.at, parts.fold_age = cat, line, "spot", 0\n', 'parts.open_line, parts.at = cat, line, "spot"\n')
    put('\tlocal fold, n = parts.fold()\n\ttop_row = math.max(top_row, fold + math.min(n, 8) + 1 - ROWS) -- more than its first row can be seen\n', '')
    put('page_i, line_i, top_row = to, 1, 1\n', 'page_i, line_i = to, 1\n')
    put('page_i, line_i, top_row = (to - 1) % parts.pages.n + 1, 1, 1\n', 'page_i, line_i = (to - 1) % parts.pages.n + 1, 1\n')
    put('local page_i, line_i, spot_i, top_row = 1, 1, 1, 1\n', 'local page_i, line_i, spot_i = 1, 1, 1\n')
    # there is no other menu that its lists could be made for
    cut('-- Does the wide menu show? And is its list of vehicles open', 'function parts.is_cars(): boolean\n')
    put('function parts.is_cars(): boolean\n', '-- Is its list of vehicles open, with categories and orders of its own?\nfunction parts.is_cars(): boolean\n')
    x = x.replace(' and parts.wide_there()', '')
    cut('function parts.menu.wide(): boolean\n', 'function parts.menu.hidden(cat: any, s: any): boolean')
    put('box = { x = X, y = Y, w = W, h = H }, screen = screen, ', '')
    put('\telseif line.action == "search" then\n\t\tparts.search.open()\n', '')
    # the report, without its message when the warning writes it
    put('local function report()\n', 'local function report(quiet: boolean?)\n')
    put('\tUI.notify(L(if PS5 then "Details were added', '\tif quiet then\n\t\treturn\n\tend\n\tUI.notify(L(if PS5 then "Details were added')
    # the warning
    put('\tlocal update, draw, opened = screen.update, screen.draw, screen._opened\n', '\tparts.free.Draw = Draw\n\tlocal update, opened = screen.update, screen._opened\n')
    a = x.index('\tfunction screen.update(self: any, dt: number): boolean\n\t\tif not wide.on()'); b = x.index('-- The pad shortcut is read through the game\'s own controls first, so every pad\n')
    x = x[:a] + '''	-- Why the menu can't be drawn, or nil.
	local function trouble(): string?
		if parts.off["wide keys"] or parts.off["wide page"] then
			return "error"
		elseif wide.on() then
			return nil
		elseif not parts.drawn_once then
			return "layer"
		end
		return if not wide.ready and #parts.lacks(vise) > 0 then "old" else "gone"
	end
	function screen.update(_self: any, dt: number): boolean
		share.news_age += dt
		local why = trouble()
		if parts.warning.tick(dt, why) then
			log("the menu can't be shown: " .. tostring(why))
			parts.no_layer = parts.no_layer or why == "layer" -- no message about the same
			report(true)
		end
		if why ~= nil then
			if parts.binds.listen.on ~= nil then
				parts.binds.listen.stop()
			end
			if Input.pressed("back") then
				parts.off["wide keys"], parts.off["wide page"] = nil, nil -- the menu gets another try
				return false
			end
			return true
		end
		return parts.safe("wide keys", wide.update, dt) ~= false
	end
	function screen.draw(_self: any, _top: boolean)
		if parts.new_words then -- all words are new: drawing them too is too much for one tick
			return
		elseif trouble() ~= nil then
			parts.warning.draw(L)
		else
			parts.safe("wide page", wide.show)
		end
	end
end

''' + x[b:]
    put('\t\topened(self)\n\t\twide.reset()\n', '\t\topened(self)\n\t\twide.reset()\n\t\tparts.warning.reset()\n')
    return x

def search(x, once):   # its own keyboard over the old menu
    a = x.index('local KEY_W, KEY_H, GAP = '); b = x.index('local open_kb: any = nil\n'); x = x[:a] + x[b:]
    x = once(x, 'local open_kb: any = nil\n', '')
    x = once(x, 'local kb = open_kb or if search.here then field else nil\n', 'local kb = if search.here then field else nil\n')
    a = x.index('-- Opens the keyboard over the menu.\n'); b = x.index('function search.use(menu: any)\n'); x = x[:a] + x[b:]
    a = x.index('-- The matches to show while typing: the best ones'); b = x.index('local field: any = nil'); x = x[:a] + x[b:]
    x = once(x, 'search.typing = false\n', '')
    x = once(x, 'local LOOK: any = require("leonidacollectibles_look")\n', ''); x = once(x, 'local C = LOOK.colours\n', ''); x = once(x, 'local Draw, Input = UI.draw, UI.input\n', 'local Input = UI.input\n')
    x = once(x, 'vague, distance, where, fold, capitals, hints, box\n-- (x, y, w, h of the menu), screen, show (opens the list of matches).\n', 'vague, distance, where, fold, capitals and\n-- show (opens the list of matches).\n')
    return once(x, '-- picks letters, a real keyboard just types); it is drawn here, in the menu\'s own look, with the first matches under it.\n', '-- picks letters, a real keyboard just types); leonidacollectibles_wide draws it.\n')
