"""Writes scripts/lib/leonidacollectibles_linked.luau from tools/linked.tsv: codes and names, and the spots that are one and the same thing. usage: build_linked.py"""
import collections, json, re, sys
from pathlib import Path
here = Path(__file__).resolve().parent; sys.path.insert(0, str(here)); from build_proof import POOL; lib = here.parent / 'scripts/lib'
rows = [l.split('\t') for l in (here / 'linked.tsv').read_text(encoding='utf-8').splitlines() if l and l[0] != '#']
known = set(re.findall(r'^\{ "((?:watch|playlist)-[^"]+)"', (lib / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8'), re.M))
assert {r[0] for r in rows} == known and len(rows) == len(known), {r[0] for r in rows} ^ known
same = collections.defaultdict(list)
for spot, code, name, _ in rows: same['vault' if name.startswith('The Vault Radio') else int(code, 16)].append(spot)   # any one of the Vault's three posters is enough
assert len([1 for r in {(r[1], r[0][:5]) for r in rows} if r[1] == 'watch']) == 34
books = collections.defaultdict(list)   # the same magazine, book or comic at several places
for i, n in re.findall(r'(?m)^\{ "(book-[^"]+)", [^"]*"([^"]+)"', (lib / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8')): books[n].append(i)
assert len(books) == 27
CODES = [l.split('\t') for l in (Path(__file__).resolve().parent / 'book_codes.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#' and l[:4] != 'code']; assert {c[2] for c in CODES} == set(books)
BILLBOARDS = ('k2b73a5e4', 'k1889000f', 'k998181d6', 'k3d39c970')   # Peewees, from the WAiNK locations
ACT = (lib / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8')
LOOSE = {i: 'This range has no medals, so it does not count.' for i in ('range--5968-4545', 'range--2321-1246', 'range--2301-1241', 'range--2397-1396')}
LOOSE['golf--4510-3830'] = 'Only a golf challenge: this course does not count.'
LOOSE |= {i: 'No opponent plays at this table, so it does not count.' for i in re.findall(r'(?m)^\{ "(pool-[^"]+)"', ACT) if i not in POOL}
LOOSE |= {i: 'No membership is sold here, so it does not count.' for i in ('gym-2017-405', 'gym--4--964')}
assert len(LOOSE) == 17 and all('"%s"' % i in ACT for i in LOOSE)
notes = {'The Sniper': 'Scan all 4 posters of this playlist.', 'The Vault R': 'Scan any 1 of the 3 posters in The Vault nightclub.'}
q = lambda s: json.dumps(s, ensure_ascii=False)
out = ['--!nonstrict', '-- Spots that are one and the same thing: the same watch at several places, or posters of which one is enough, or a book. Made by tools/build_linked.py.',
    '-- One found, all found; counted once. Names of the watches: game text, from Save Garage by NotHGM (GPL-3.0); playlists: Open GTA 6 Map (CC BY 4.0).', 'local linked = {', '    codes = {']
out += [f'        [{q(s)}] = {code},' for s, code, _, _ in rows] + ['    },', '    names = {'] + [f'        [{q(s)}] = {q(n)},' for s, _, n, _ in rows] + ['    },', '    notes = {']
out += [f'        [{q(s)}] = {q(t)},' for s, _, n, _ in rows for k, t in notes.items() if n.startswith(k)]
out += [f'        [{q(s)}] = "The hunt starts with Mr. Enigma\'s sponsored post on Snapmatic. If a billboard can\'t be scanned, open that post first.",' for s in BILLBOARDS] + ['    },', '    groups = {']
out += ['        { ' + ', '.join(q(s) for s in g) + ' },' for g in [*same.values(), *books.values()] if len(g) > 1] + ['    },', '    -- One thing in several parts: found once every part is.', '    whole = {', '        { ' + ', '.join(q(r[0]) for r in rows if r[2].startswith('The Sniper')) + ' },', '    },',
    '    -- On the map, but the game counts nothing here: nothing to tick, and out of the way once the ones to find are asked for.', '    loose = {'] + [f'        [{q(i)}] = {q(n)},' for i, n in LOOSE.items()] + ['    },', '    -- Each magazine, book and comic: the game\'s code, one of its places, and whether only what is left over pairs the two.', '    titles = {'] + [f'        {{ 0x{c}, {q(books[t][0])}{", true" if b == "rest" else ""}{", issues = { " + ", ".join("0x" + x for x in more[0].split()) + " }" if more else ""} }},' for c, _, t, b, *more in CODES] + ['    },', '}', '''
local of, extra, parts = {}, {}, {}
linked.special = {} -- the ones linked.counts has to be asked about; the others count once they are found
for k, groups in ipairs({ linked.groups, linked.whole }) do
    for _, g in ipairs(groups) do
        for i, id in ipairs(g) do
            of[id] = g
            extra[id] = i > 1 or nil
            parts[id] = k == 2 or nil
            linked.special[id] = extra[id] or parts[id]
        end
    end
end
for id in pairs(linked.loose) do
    extra[id], linked.special[id] = true, true
end

-- Not the first of its group: it is on the map, but it counts for nothing.
function linked.extra(id)
    return extra[id] == true
end

-- The spots that are found with this one, or nil.
function linked.group(id)
    return not parts[id] and of[id] or nil
end

-- All places of an entry: the same thing at several, or the parts of one. Or nil.
function linked.places(id)
    return of[id]
end

-- The name without its place or part.
function linked.title(name)
    return (string.gsub(name, " %(poster %d of %d%)$", ""))
end

-- Is the thing this spot belongs to found?
function linked.got(id, found)
    local g = of[id]
    return linked.counts(g ~= nil and g[1] or id, found)
end

-- Does this spot count as found? Of a thing in parts only the first one counts, and only with all the others.
function linked.counts(id, found)
    if extra[id] or not found[id] then
        return false
    elseif parts[id] then
        for _, other in ipairs(of[id]) do
            if not found[other] then
                return false
            end
        end
    end
    return true
end

-- One of a group is found: the others are too.
function linked.spread(found)
    for _, g in ipairs(linked.groups) do
        local any = false
        for _, id in ipairs(g) do
            any = any or found[id] == true
        end
        if any then
            for _, id in ipairs(g) do
                found[id] = true
            end
        end
    end
    for id in pairs(linked.loose) do -- never among those to find; linked.got still says no
        found[id] = true
    end
end

-- Marks the titles the game says yes to; true: one is new. ask(code, issues): its answer. Those paired by what was left over only count once all of them are found.
function linked.read(ask, found)
    local fresh, rest, whole = false, {}, true
    for _, t in ipairs(linked.titles) do
        local yes = ask(t[1], t.issues)
        if t[3] then
            whole = whole and yes
            table.insert(rest, t[2])
        elseif yes and not found[t[2]] then
            found[t[2]], fresh = true, true
        end
    end
    for _, id in ipairs(whole and rest or {}) do
        fresh = fresh or not found[id]
        found[id] = true
    end
    return fresh
end

-- A list to look through shows a group once: at its closest place. Changes the list.
function linked.once(list)
    local best = {}
    for _, s in ipairs(list) do
        local g = of[s[1] or s.id]
        if g ~= nil and (best[g] == nil or s.dist < best[g].dist) then -- with a filter on, only what passed it is here
            best[g] = s
        end
    end
    for i = #list, 1, -1 do
        local g = of[list[i].id]
        if g ~= nil and best[g] ~= list[i] then
            table.remove(list, i)
        end
    end
end

return linked''']
(lib / 'leonidacollectibles_linked.luau').write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
print(len(rows), 'spots,', [len(g) for g in same.values() if len(g) > 1], 'in groups')
