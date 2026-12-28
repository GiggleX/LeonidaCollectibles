"""The last changes to files that come from CompletionistVI. build_mod.py writes those anew each time, so an edit in scripts/ would be lost."""


def _all(x, once, *pairs):
    for a, b in pairs:
        x = once(x, a, b)
    return x


def sort(x, once):
    """A list is put in order several times in a row: letter by letter only once."""
    return _all(x, once, ('''local function plain(s: string): string
    s = search.plain(s)
''', '''local kept: { [string]: string }, n_kept = {}, 0 -- a list is put in order several times in a row: letter by letter only once
function sort.rest() -- the menu closed
    kept, n_kept = {}, 0
end
local function plain(name: string): string
    local s = kept[name]
    if s ~= nil then
        return s
    end
    s = search.plain(name)
'''), ('''        end)
    end
    return s
end

-- What a spot''', '''        end)
    end
    if n_kept >= 700 then
        kept, n_kept = {}, 0
    end
    kept[name], n_kept = s, n_kept + 1
    return s
end

-- What a spot'''))


def trophies(x, once):
    """The set of a card is read out of its text only once."""
    return _all(x, once, ('''local function sets(): number
''', '''local set_of = {}
local function sets(): number
'''), ('''        local name = string.match(s.note or "", "^Set: ([^.]+)")
''', '''        local name = set_of[s] or string.match(s.note or "", "^Set: ([^.]+)")
        set_of[s] = name
'''))


def lines(x, once):
    """How a list is ticked is said in one place for all lists, not in some of their descriptions."""
    return _all(x, once, ('hint = "New ones tick themselves. Tick the ones you had before."', 'hint = "The gyms you are a member of."'),
        ('hint = "Each place counts once for Jason and once for Lucia."', 'hint = "Each place counts once for Jason and once for Lucia. Learn to Meditate is for Jason alone and counts once, Ascent counts once too."'),
        ('hint = "Tick these yourself."', 'hint = "Oddities, hidden references and jokes."'))


def search(x, once):
    """The first matches show before the clothes were looked through; rest: the menu closed."""
    x = _all(x, once,
        ('function search.finish()\n    local cat = search.cat\n', 'function search.finish(part: boolean?) -- part: the clothes are still to come, but what is there shows already\n    if part and seen_all == 0 then\n        return\n    end\n    local cat = search.cat\n'),
        ('        seen_all -= by_note\n', '        seen_all, by_note = seen_all - by_note, 0\n'),
        ('    search.done, search.rev = true, search.rev + 1\n    host.log(', '    search.done, search.some, search.rev = not part, part == true, search.rev + 1\n    if part then\n        return\n    end\n    host.log('),
        ('    search.done, search.rev = false, search.rev + 1\n', '    search.done, search.some, search.rev = false, false, search.rev + 1\n'),
        ('search.done = true\n\n', 'search.done, search.some = true, false\n\n'),
        ('            list_i, wear = 0, 1\n            return\n', '            list_i, wear = 0, 1\n            search.finish(true)\n            return\n'),
        ('function search.leave()\n', 'function search.rest() -- the menu closed\n    if search.done then\n        table.clear(met)\n        table.clear(kinds)\n    end\nend\nfunction search.leave()\n'))
    # no lists and groups among the matches: only what can be found
    i, j = x.index('search.groups, search.rev ='), x.index('function search.start(text: string)')
    x = x[:i] + '''search.rev = 0 -- another one, another list of matches
-- What the wide menu shows: the entries, those to find before the others.
function search.rows(list: { any })
    table.clear(list)
    for _, s in ipairs(search.cat.spots) do
        table.insert(list, s)
    end
end

''' + x[j:]
    return _all(x, once,
        ('local groups: { any } = {} -- lists and groups with such a name, at most MOST of them\nlocal MOST = 3\n', ''),
        ('    groups, search.groups = {}, {}\n', ''),
        ('    if not host.hidden(host.lists[1]) then\n        name_it(host.lists[1])\n    end\n', ''),
        ('''            if host.lists[list_i] ~= nil and not host.hidden(host.lists[list_i]) and name_it(host.lists[list_i]) then
                return -- putting its groups together was enough for one tick
            end
''', ''),
        ('    search.matches, search.groups = seen_all, groups\n', '    search.matches = seen_all\n'),
        ('function search.enter(pad: boolean?)\n', 'function search.enter(pad: boolean?, back: boolean?) -- back: from the matches, so they are still right\n'),
        ('    if search.query ~= "" then\n        search.start(search.query) -- what is found may have changed\n', '    if search.query ~= "" and not (back and search.done) then\n        search.start(search.query) -- what is found may have changed\n'),
        ('if k.id == "done" then "Search" else', 'if k.id == "done" then "Show" else'))
